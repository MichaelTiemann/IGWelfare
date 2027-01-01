function SDGCat = Load_SDG_Capability_Catalog(ProfileOrSpec, ForceReload)
%% UNIFIED K=16 UN SDG & BODE3 CAPABILITY LATTICE CATALOG LOADER
% File: src/config/Load_SDG_Capability_Catalog.m
% Loads the secondary Lancaster-Topkis / Dreze-Stern capability & BODE3 lifetable
% ledger for New Zealand ('NZ_*') or Finland ('FI_*') profiles, enforcing:
%   1. Exact 32-bill canonical parity (or exact 26-bill legacy projection for FI_Peruskoulu1967)
%   2. Symmetric Stieltjes M-matrix invariants on Gamma_S (diag < 0, off-diag >= 0, eig < 0)
%   3. Residual-orthogonal feedback guardrails (zero linear VFI feedback on Block 2)
%   4. Precomputed raw & Constructive-Basis pullback Hessians, blind-spot projectors,
%      and 4-year OBEGAL cash-mirage envelopes.

persistent CacheMap;
if isempty(CacheMap)
    CacheMap = struct();
end

if nargin < 1 || isempty(ProfileOrSpec)
    ProfileOrSpec = 'NZ_Dunedin1972';
end
if nargin < 2 || isempty(ForceReload)
    ForceReload = false;
end

if isstruct(ProfileOrSpec)
    if isfield(ProfileOrSpec, 'Profile_ID') && ~isempty(ProfileOrSpec.Profile_ID)
        prof_id = char(ProfileOrSpec.Profile_ID);
    elseif isfield(ProfileOrSpec, 'Country_Code') && strncmpi(ProfileOrSpec.Country_Code, 'FI', 2)
        prof_id = 'FI_FBC1987';
    elseif isfield(ProfileOrSpec, 'Country_Code') && strncmpi(ProfileOrSpec.Country_Code, 'SE', 2)
        prof_id = 'SE_SCB1987';
    else
        prof_id = 'NZ_Dunedin1972';
    end
else
    prof_id = char(ProfileOrSpec);
end

if strncmpi(prof_id, 'FI', 2)
    jur_code = 'FI';
elseif strncmpi(prof_id, 'SE', 2)
    jur_code = 'SE';
else
    jur_code = 'NZ';
end

% Forward ForceReload so both catalog caches stay O(1) & synchronized
CommitCat = Load_Commitment_Catalog(ProfileOrSpec, ForceReload);
cache_key = sprintf('%s_%s', jur_code, regexprep(CommitCat.Digest, '[^a-zA-Z0-9]', ''));
if ~logical(ForceReload) && isfield(CacheMap, cache_key)
    SDGCat = CacheMap.(cache_key);
    return;
end

repo_root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
sdg_dir   = fullfile(repo_root, 'policies', 'sdg');

spec_file  = fullfile(sdg_dir, sprintf('sdg_capability_spec_%s.csv',   jur_code));
inc_file   = fullfile(sdg_dir, sprintf('sdg_incidence_%s.csv',         jur_code));
fisc_file  = fullfile(sdg_dir, sprintf('sdg_commitment_fiscal_%s.csv', jur_code));
gamma_file = fullfile(sdg_dir, 'sdg_topkis_gamma.csv');

[spec_hdr,  spec_cells,  raw_spec]  = read_strict_csv(spec_file);
[inc_hdr,   inc_cells,   raw_inc]   = read_strict_csv(inc_file);
[~,         fisc_cells,  raw_fisc]  = read_strict_csv(fisc_file);
[gamma_hdr, gamma_cells, raw_gamma] = read_strict_csv(gamma_file);

K       = size(spec_cells, 1);
M_canon = numel(inc_hdr) - 1;
M       = numel(CommitCat.Commitment_IDs);

% 1. Validate exact SDG_ID row alignment & canonical CSV self-consistency
sdg_ids   = spec_cells(:, 1);
inc_ids   = inc_cells(:, 1);
gamma_ids = gamma_cells(:, 1);
inc_cids  = inc_hdr(2:end)';
fisc_cids = fisc_cells(:, 1);

if ~isequal(sdg_ids, inc_ids) || ~isequal(sdg_ids, gamma_ids) || ~isequal(sdg_ids(:), gamma_hdr(2:end)')
    error('IGWelfare:SDGSchemaMismatch', ...
        'SDG_ID ordering mismatch across spec, incidence, and Topkis gamma CSV files.');
end
if ~isequal(inc_cids(:), fisc_cids(:))
    error('IGWelfare:SDGIncidenceMismatch', ...
        'Canonical sdg_incidence_%s.csv and sdg_commitment_fiscal_%s.csv Commitment_IDs mismatch.', jur_code, jur_code);
end

% 2. Vectorized numeric extraction on canonical 32-bill basis
num_spec       = str2double(spec_cells(:, 7:20));
P_Canon        = str2double(inc_cells(:, 2:(M_canon + 1)));
num_fisc_canon = str2double(fisc_cells(:, 2:6));
Gamma_S        = str2double(gamma_cells(:, 2:(K + 1)));

if any(isnan(num_spec(:))) || any(isnan(P_Canon(:))) || any(isnan(num_fisc_canon(:))) || any(isnan(Gamma_S(:)))
    error('IGWelfare:SDGNaNEntry', 'Non-numeric entry detected in policies/sdg CSV tables.');
end

% Resolve exact 32-bill identity or 26-bill legacy projection (e.g. FI_Peruskoulu1967; zero ghost bills!)
[T_Map, canon_codes_32, is_legacy_26] = resolve_commitment_basis(inc_cids, CommitCat.Commitment_IDs, jur_code);
P_Mat = P_Canon * T_Map;

T_Avg    = T_Map ./ max(1.0, sum(T_Map, 1));
num_fisc = zeros(M, 5);
num_fisc(:, 1:2) = T_Map' * num_fisc_canon(:, 1:2);
num_fisc(:, 3:5) = T_Avg' * num_fisc_canon(:, 3:5);

% Prefer live CommitCat fiscal columns when present so profile-specific values propagate automatically:
claimed_4yr     = override_vec_if_present(CommitCat, 'Claimed_4Yr_BCurr',     num_fisc(:, 1), M);
claimed_pos_4yr = override_vec_if_present(CommitCat, 'Claimed_Pos_4Yr_BCurr', num_fisc(:, 2), M);
mirage_sign     = override_vec_if_present(CommitCat, 'Fiscal_Mirage_Sign',    num_fisc(:, 3), M);
mirage_pos_sign = override_vec_if_present(CommitCat, 'Mirage_Pos_Sign',       num_fisc(:, 4), M);
tau_onset_yrs   = override_vec_if_present(CommitCat, 'Tau_Onset_Yrs',         num_fisc(:, 5), M);

% 3. Enforce Symmetric Stieltjes M-Matrix & Residual-Orthogonality Contracts
Gamma_Diag    = diag(diag(Gamma_S));
Gamma_OffDiag = Gamma_S - Gamma_Diag;
eig_gamma     = eig(0.5 * (Gamma_S + Gamma_S'));

if max(max(abs(Gamma_S - Gamma_S'))) > 1e-12
    error('IGWelfare:GammaNotSymmetric', 'sdg_topkis_gamma.csv must be symmetric.');
end
if any(diag(Gamma_S) >= 0) || any(Gamma_OffDiag(:) < -1e-12) || max(real(eig_gamma)) >= -1e-6
    error('IGWelfare:GammaNotStieltjes', ...
        'Gamma_S must be a negative-definite Stieltjes matrix (diag < 0, off-diag >= 0, eig < 0).');
end

is_block1 = strcmp(spec_cells(:, 2), 'Block1_Health_BODE3');
is_block2 = strcmp(spec_cells(:, 2), 'Block2_Macro_LSF_SDG');

idi_shares = num_spec(:, 8);
if abs(sum(idi_shares(is_block1)) - 1.0) > 1e-6 || any(abs(idi_shares(is_block2)) > 1e-12)
    error('IGWelfare:InvalidIDIShares', ...
        'BODE3_IDI_Earn_Share must sum to 1.0 on Block 1 and equal 0.0 on Block 2.');
end

block2_linear_feedback = num_spec(is_block2, 9:13);
if any(abs(block2_linear_feedback(:)) > 1e-12)
    error('IGWelfare:DoubleCountViolation', ...
        'Block2_Macro_LSF_SDG rows must have zero linear VFI/fiscal feedback weights (cross_topkis_only).');
end

% 4. Precompute Raw & Constructive-Basis Pullbacks + Dreze-Stern Blind-Spot Projectors
Leontief_Mult = (-Gamma_S) \ eye(K);
H_U_Congest   = P_Mat' * Gamma_Diag    * P_Mat;
H_U_Topkis    = P_Mat' * Gamma_OffDiag * P_Mat;
H_U_Net       = H_U_Congest + H_U_Topkis;

% Convention-2 2024-26 shock sign (+1 on tax_and_capital_relief rows such as C06..C08, C33, E05, K04, A06; -1 otherwise):
code_nums_col    = CommitCat.Code_Nums(:);
tax_relief_codes = [6; 7; 8; 33];
if isfield(CommitCat, 'Catalog_Table') && isfield(CommitCat.Catalog_Table, 'Orientation_Convention')
    orient_strs      = cellstr(CommitCat.Catalog_Table.Orientation_Convention(:));
    cat_relief_codes = code_nums_col(strcmp(orient_strs, 'tax_and_capital_relief'));
    tax_relief_codes = unique([tax_relief_codes; cat_relief_codes(:)]);
end
shk_canon_32 = -ones(M_canon, 1);
shk_canon_32(ismember(canon_codes_32, tax_relief_codes)) = +1.0;
Shock_Orient = sign(T_Avg' * shk_canon_32);
Shock_Orient(Shock_Orient == 0) = -1.0;
Constructive_Orient = -Shock_Orient;

% Pad Code_To_Pos to >= 90 entries so canonical lookups (e.g. C51, C78) never exceed bounds on 26-row catalogs
raw_c2p    = CommitCat.Code_To_Pos(:)';
c2p_padded = zeros(1, max(90, numel(raw_c2p)));
c2p_padded(1:numel(raw_c2p)) = raw_c2p;

P_Constructive = P_Mat .* (Constructive_Orient');
H_Con_Congest  = P_Constructive' * Gamma_Diag    * P_Constructive;
H_Con_Topkis   = P_Constructive' * Gamma_OffDiag * P_Constructive;
H_Con_Net      = H_Con_Congest + H_Con_Topkis;

Pi_Spanned    = P_Mat * pinv(P_Mat);
Pi_BlindSpot  = eye(K) - Pi_Spanned;

c_stat_mask          = (code_nums_col <= 90);
P_Stat_C             = P_Mat(:, c_stat_mask);
G_Reach              = P_Stat_C * P_Stat_C';
Tikh_Kappa           = trace(G_Reach) / K;
Pi_Tikh_Blind        = Tikh_Kappa * ((G_Reach + Tikh_Kappa * eye(K)) \ eye(K));
Pi_Tikh_Reach        = eye(K) - Pi_Tikh_Blind;
G_Reach_All          = P_Mat * P_Mat';
Tikh_Kappa_All       = trace(G_Reach_All) / K;
Pi_Tikh_Blind_AllEra = Tikh_Kappa_All * ((G_Reach_All + Tikh_Kappa_All * eye(K)) \ eye(K));

sing_vals       = svd(P_Mat);
Half_Life_Yrs   = num_spec(:, 1);
Lambda_Decay_Yr = log(2.0) ./ Half_Life_Yrs;

LensMasks = struct( ...
    'All_Unified_16',    true(K, 1), ...
    'Health_BODE3_8',    is_block1, ...
    'Macro_LSF_8',       is_block2, ...
    'Carcinogenic_Env',  ismember(sdg_ids, {'S01_CleanAir_SmokeFree', 'S02_SafeWater_NitrateWASH'}), ...
    'First_2000_Days',   ismember(sdg_ids, {'S03_Perinatal_EarlyChild', 'S04_Metabolic_Nutrition_Oral', 'S11_Whanau_Care_GenderEq', 'S12_Housing_Tenure_Urban'}), ...
    'Working_Age_IDI',   ismember(sdg_ids, {'S04_Metabolic_Nutrition_Oral', 'S05_Mental_Substance_Guard', 'S06_SafeWork_ActiveMobility'}), ...
    'Climate_Biosphere', ismember(sdg_ids, {'S01_CleanAir_SmokeFree', 'S02_SafeWater_NitrateWASH', 'S13_Clean_Exergy_Grid', 'S15_Biosphere_Land_Sinks'}));

SDGCat = struct();
SDGCat.Jurisdiction           = jur_code;
SDGCat.Profile_Ref            = prof_id;
SDGCat.Is_Legacy_26_Basis     = is_legacy_26;
SDGCat.Digest                 = compute_fnv1a_hex([raw_spec, '|', raw_inc, '|', raw_fisc, '|', raw_gamma, '|', CommitCat.Digest]);
SDGCat.Commitment_Digest      = CommitCat.Digest;
SDGCat.K                      = K;
SDGCat.M                      = M;
SDGCat.Is_Domestic_32         = (code_nums_col ~= 33);
SDGCat.M_Domestic             = sum(code_nums_col ~= 33);
SDGCat.SDG_IDs                = sdg_ids;
SDGCat.Blocks                 = spec_cells(:, 2);
SDGCat.UN_SDG_Targets         = spec_cells(:, 3);
SDGCat.LSF_Domains            = spec_cells(:, 4);
SDGCat.Short_Labels           = spec_cells(:, 5);
SDGCat.Feedback_Rules         = spec_cells(:, 6);
SDGCat.Spec_Headers           = spec_hdr;

SDGCat.Is_Block1_Health       = is_block1;
SDGCat.Is_Block2_Macro        = is_block2;
SDGCat.Half_Life_Yrs          = Half_Life_Yrs;
SDGCat.Lambda_Decay_Yr        = Lambda_Decay_Yr;
SDGCat.Age_Onset_Yrs          = num_spec(:, 2);
SDGCat.Age_Peak_Yrs           = num_spec(:, 3);
SDGCat.Reg_Weights_Kx4        = num_spec(:, 4:7);
SDGCat.BODE3_IDI_Earn_Share   = idi_shares;
SDGCat.Elast_Surv_LogHaz      = num_spec(:, 9);
SDGCat.Elast_HC_Deprec        = num_spec(:, 10);
SDGCat.Elast_OOP_Drag         = num_spec(:, 11);
SDGCat.Fiscal_Prev_BCurr_Yr   = num_spec(:, 12);
SDGCat.Fiscal_LastYr_BCurr_Yr = num_spec(:, 13);
SDGCat.Baseline_Shadow_Val    = num_spec(:, 14);

SDGCat.Commitment_IDs         = CommitCat.Commitment_IDs;
SDGCat.Code_Nums              = code_nums_col;
SDGCat.Code_To_Pos            = c2p_padded;
SDGCat.Basis_Lift_32xM        = T_Map;
SDGCat.Shock_Orient           = Shock_Orient;
SDGCat.Constructive_Orient    = Constructive_Orient;
SDGCat.Claimed_4Yr_BCurr      = claimed_4yr;
SDGCat.Claimed_Pos_4Yr_BCurr  = claimed_pos_4yr;
SDGCat.Fiscal_Mirage_Sign     = mirage_sign;
SDGCat.Mirage_Pos_Sign        = mirage_pos_sign;
SDGCat.Tau_Onset_Yrs          = tau_onset_yrs;

SDGCat.P_Mat                  = P_Mat;
SDGCat.P_Constructive         = P_Constructive;
SDGCat.Span_L1_Norm           = sum(abs(P_Mat), 2);
SDGCat.Span_L2_Norm           = sqrt(sum(P_Mat .^ 2, 2));
SDGCat.Singular_Values        = sing_vals;
SDGCat.Condition_Number       = sing_vals(1) / sing_vals(end);

SDGCat.Gamma_S                = Gamma_S;
SDGCat.Gamma_Diag             = Gamma_Diag;
SDGCat.Gamma_OffDiag          = Gamma_OffDiag;
SDGCat.Gamma_Eigenvalues      = sort(real(eig_gamma), 'ascend');
SDGCat.Leontief_Mult          = Leontief_Mult;

SDGCat.H_U_Congest            = H_U_Congest;
SDGCat.H_U_Topkis             = H_U_Topkis;
SDGCat.H_U_Net                = H_U_Net;
SDGCat.H_Con_Congest          = H_Con_Congest;
SDGCat.H_Con_Topkis           = H_Con_Topkis;
SDGCat.H_Con_Net              = H_Con_Net;
SDGCat.Pi_Spanned             = Pi_Spanned;
SDGCat.Pi_BlindSpot           = Pi_BlindSpot;
SDGCat.Tikh_Kappa             = Tikh_Kappa;
SDGCat.Pi_Tikh_Reach          = Pi_Tikh_Reach;
SDGCat.Pi_Tikh_Blind          = Pi_Tikh_Blind;
SDGCat.Pi_Tikh_Blind_AllEra   = Pi_Tikh_Blind_AllEra;
SDGCat.Is_Statutory_C         = c_stat_mask;
SDGCat.LensMasks              = LensMasks;

CacheMap.(cache_key) = SDGCat;
end

function [T_Map, canon_codes, is_legacy] = resolve_commitment_basis(inc_cids, active_cids, jur_code)
M_canon     = numel(inc_cids);
M_act       = numel(active_cids);
canon_codes = zeros(M_canon, 1);
for i = 1:M_canon
    cn = Parse_Commitment_Code(inc_cids{i});
    if cn <= 0
        error('IGWelfare:SDGIncidenceMismatch', ...
            'Invalid Commitment_ID "%s" in sdg_incidence_%s.csv.', inc_cids{i}, jur_code);
    end
    canon_codes(i) = cn;
end
c32_to_pos = zeros(1, max([94; canon_codes(:)]));
c32_to_pos(canon_codes) = 1:M_canon;

if isequal(inc_cids(:), active_cids(:))
    T_Map     = eye(M_canon);
    is_legacy = false;
    return;
end

% Exact 26-row legacy commitment mapping (matches leg_struct in Compose_Policy_Bundle.m)
leg_struct = { ...
    'C01_tenure_tax_neutrality',                   [1]; ...
    'C02_public_rd_and_science_capacity',          [21, 22]; ...
    'C03_core_public_service_workforce',           [2]; ...
    'C04_interisland_rail_ferry_corridor',         [23]; ...
    'C05_acute_hospital_and_clinical_capacity',    [24]; ...
    'C06_early_years_and_care_pay_equity',         [3, 25]; ...
    'C07_tertiary_access_and_adult_upskilling',    [4]; ...
    'C08_smokefree_public_health_excise',          [5]; ...
    'C09_working_age_tax_threshold_relief',        [6]; ...
    'C10_investor_visa_capital_inflow',            [7]; ...
    'C11_accelerated_business_asset_expensing',    [8]; ...
    'C12_educator_real_remuneration_parity',       [9]; ...
    'C13_retirement_match_and_social_rent_buffer', [27, 28]; ...
    'C14_national_water_balance_sheet_stewardship',[10]; ...
    'C15_grassroots_arts_sport_and_civic_commons', [29]; ...
    'C16_paris_ndc_and_clean_energy_transition',   [11, 51]; ...
    'C17_public_network_asset_stewardship',        [30]; ...
    'C18_sovereign_defence_capability_posture',    [33]; ...
    'C21_ss1_first_2000_days_universal_ece',       [71]; ...
    'C22_ss1_adolescent_tuakana_mentoring',        [72]; ...
    'C23_ss1_land_estate_fiscal_rebalance',        [73]; ...
    'C24_ss1_age20_youth_capital_grant',           [74]; ...
    'C25_ss1_income_geography_bridge',             [75]; ...
    'C26_ss1_productive_zh_firm_and_foodhubs',     [76]; ...
    'C27_ss2_sovereign_debt_sinking_and_infra',    [77]; ...
    'C28_ss2_paye_cut_and_super64_kuia_care',      [78]};

T_Map     = zeros(M_canon, M_act);
is_legacy = true;
for j = 1:M_act
    cid_j = active_cids{j};
    idx32 = find(strcmpi(inc_cids, cid_j), 1);
    if ~isempty(idx32)
        T_Map(idx32, j) = 1.0;
        continue;
    end
    idx_leg = find(strcmpi(leg_struct(:, 1), cid_j), 1);
    if isempty(idx_leg)
        error('IGWelfare:SDGIncidenceMismatch', ...
            'Unrecognized Commitment_ID "%s" in Load_Commitment_Catalog (%s).', cid_j, jur_code);
    end
    cns = leg_struct{idx_leg, 2};
    for k = 1:numel(cns)
        pos32 = c32_to_pos(cns(k));
        if pos32 > 0
            T_Map(pos32, j) = 1.0;
        end
    end
end
end

function v_out = override_vec_if_present(S, fname, v_def, M)
if isstruct(S) && isfield(S, fname) && isnumeric(S.(fname)) && numel(S.(fname)) == M
    v_out = double(S.(fname)(:));
else
    v_out = v_def(:);
end
end

function [hdr, body_cells, raw_txt] = read_strict_csv(fpath)
raw_txt = fileread(fpath);
lines   = regexp(strtrim(raw_txt), '\r?\n', 'split');
non_emp = ~cellfun(@isempty, strtrim(lines));
lines   = lines(non_emp);
rows    = regexp(lines, ',', 'split');
hdr     = strtrim(rows{1});
n_rows  = numel(rows) - 1;
n_cols  = numel(hdr);
body_cells = cell(n_rows, n_cols);
for r = 1:n_rows
    row_r = strtrim(rows{r + 1});
    if numel(row_r) ~= n_cols
        error('IGWelfare:MalformedCSV', 'Row %d of %s has %d columns (expected %d).', ...
            r + 1, fpath, numel(row_r), n_cols);
    end
    body_cells(r, :) = row_r;
end
end

function hex_str = compute_fnv1a_hex(str_in)
bytes = double(uint8(str_in(:)));
h1    = uint64(14695981039346656037);
prime = uint64(1099511628211);
for k = 1:numel(bytes)
    h1 = bitxor(h1, uint64(bytes(k)));
    h1 = uint64(mod(double(h1) * double(prime), 18446744073709551616));
end
hex_str = sprintf('%016x', h1);
end
