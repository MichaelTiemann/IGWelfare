function Report = Build_SDG_Dual_Ledger_Report(ParamsOrBatch, BundleSpecs, Opts)
%% LSE & NZ TREASURY DUAL-LEDGER REPORTING & ACTUARIAL MIRAGE ENGINE
% File: src/models/Build_SDG_Dual_Ledger_Report.m
% Synthesizes the K=16 UN SDG & BODE3 Layer-1 Dual Ledger across any portfolio of
% real statutory bundles (zero ghost policies), producing four publication-ready tables:
%   1. T_Treasury_Mirage_Bridge    : 4-Yr OBEGAL cash headline vs 60-Yr BODE3 health/ACC
%                                    actuarial trajectory (+ 3-stage VFI CE% when BatchOut passed)
%   2. T_LSE_DrezeStern_BlindSpots : K=16 marginal capability shadow prices, Tikhonov 32-bill
%                                    statutory blind spots, & Coalition-Orthogonal gaps
%   3. T_LSE_Policy_Shadow_Pullback: All 32 statutory bills ranked in Constructive Reform
%                                    space by Dreze-Stern shadow value & value per BCurr
%   4. T_Topkis_Supermodular_Pairs & T_Topkis_Congestion_Pairs: Constructive-basis cross-ministry
%                                    supermodular pairs vs within-channel congestion pairs.

if nargin < 3 || isempty(Opts)
    Opts = struct();
end

has_vfi_batch = isstruct(ParamsOrBatch) && isfield(ParamsOrBatch, 'Baseline') && isfield(ParamsOrBatch, 'Bundles');
if has_vfi_batch
    BatchIn = ParamsOrBatch;
    Params  = BatchIn.Baseline.Params;
    if isfield(BatchIn, 'Opts_Used') && isstruct(BatchIn.Opts_Used)
        Opts = merge_default_opts(Opts, BatchIn.Opts_Used);
    end
    if nargin < 2 || isempty(BundleSpecs)
        b_codes = fieldnames(BatchIn.Bundles);
        nB_in   = numel(b_codes);
        BundleSpecs = cell(nB_in, 3);
        for bi = 1:nB_in
            bc = b_codes{bi};
            BundleSpecs{bi, 1} = bc;
            BundleSpecs{bi, 2} = BatchIn.Bundles.(bc).Meta;
            BundleSpecs{bi, 3} = BatchIn.Bundles.(bc).Label;
        end
    end
else
    BatchIn = struct();
    if nargin < 1 || isempty(ParamsOrBatch)
        Params = Configure_Model_Params(struct());
    elseif ~isfield(ParamsOrBatch, 'dt') || ~isfield(ParamsOrBatch, 'Pop_Weights_4')
        Params = Configure_Model_Params(ParamsOrBatch);
    else
        Params = ParamsOrBatch;
    end
    if nargin < 2 || isempty(BundleSpecs)
        BundleSpecs = default_flagship_bundles();
    end
end

if isfield(Params, 'DataSpec') && isstruct(Params.DataSpec)
    prof_ref = Params.DataSpec;
elseif isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID)
    prof_ref = Params.Profile_ID;
else
    prof_ref = 'NZ_Dunedin1972';
end

SDGCat  = Load_SDG_Capability_Catalog(prof_ref);
CIDs    = SDGCat.Commitment_IDs;
K       = SDGCat.K;
M       = SDGCat.M;
dt      = double(Params.dt);
T_60    = max(2, round(60.0 / dt));
lens_nm = char(get_opt(Opts, 'SDG_Lens', get_opt(Opts, 'Lens', 'All_Unified_16')));

[P_Anchor, ~, ~] = Compose_Policy_Bundle(Params, struct(), 'baseline_2023', ...
    struct('Attach_SDG_Ledger', false, 'Enable_SDG_Feedback', false), struct());

% 1. Evaluate all requested bundles (Stationary + 60-Year Lexis Integral + 4-Yr OBEGAL)
nB         = size(BundleSpecs, 1);
row_codes  = BundleSpecs(:, 1);
row_labels = BundleSpecs(:, 3);

obegal_4yr_col = zeros(nB, 1);
bode3_prev_col = zeros(nB, 1);
bode3_last_col = zeros(nB, 1);
bode3_tot_col  = zeros(nB, 1);
topkis_syn_col = zeros(nB, 1);
cum60_hlth_col = zeros(nB, 1);
net60_tot_col  = zeros(nB, 1);
dle20_nat_col  = zeros(nB, 1);
phi_pot_col    = zeros(nB, 1);

pe_ce_col      = nan(nB, 1);
ge_ce_col      = nan(nB, 1);
ig_ce_col      = nan(nB, 1);
pe_ig_rev_col  = nan(nB, 1);

BundleLedgers  = struct();
U_Raw_Mat      = zeros(M, nB);
U_Eff_Mat      = zeros(M, nB);

for b = 1:nB
    b_code = row_codes{b};
    b_spec = BundleSpecs{b, 2};

    if has_vfi_batch && isfield(BatchIn.Bundles, b_code)
        B_sol = BatchIn.Bundles.(b_code);
        Meta_b = B_sol.Meta;
        pe_ce_col(b)     = B_sol.CE_Nat_3x1(1);
        ge_ce_col(b)     = B_sol.CE_Nat_3x1(2);
        ig_ce_col(b)     = B_sol.CE_Nat_3x1(3);
        pe_ig_rev_col(b) = B_sol.CE_Nat_3x1(3) - B_sol.CE_Nat_3x1(1);
    elseif isstruct(b_spec) && isfield(b_spec, 'Raw_Dials') && isfield(b_spec, 'Effective_Dials')
        Meta_b = b_spec;
    else
        [~, ~, Meta_b] = Compose_Policy_Bundle(P_Anchor, struct(), b_spec, ...
            set_field(Opts, 'Attach_SDG_Ledger', true), struct());
    end

    u_raw_b = cellfun(@(c) double(Meta_b.Raw_Dials.(c)),       CIDs(:));
    u_eff_b = cellfun(@(c) double(Meta_b.Effective_Dials.(c)), CIDs(:));
    U_Raw_Mat(:, b) = u_raw_b;
    U_Eff_Mat(:, b) = u_eff_b;

    ob4_b = compute_obegal_4yr(u_raw_b, SDGCat);
    if isfield(Meta_b, 'SDG_Ledger') && isstruct(Meta_b.SDG_Ledger) && strcmp(Meta_b.SDG_Ledger.Lens, lens_nm)
        Led_Stat = Meta_b.SDG_Ledger;
    else
        Led_Stat = Project_SDG_Ledger(P_Anchor, u_eff_b, ...
            struct('Mode', 'stationary', 'Label', b_code, 'Lens', lens_nm));
    end

    Led_60 = Project_SDG_Ledger(P_Anchor, u_eff_b, ...
        struct('Mode', 'transition', 'T_trans', T_60, 'Label', b_code, 'Lens', lens_nm));
    cum60_b = sum(Led_60.Full_BODE3.Fiscal_Save_Nat_T(:) * dt);

    obegal_4yr_col(b) = ob4_b;
    bode3_prev_col(b) = Led_Stat.Full_BODE3.Fiscal_Save_Prev_Nat_T(end);
    bode3_last_col(b) = Led_Stat.Full_BODE3.Fiscal_Save_Last_Nat_T(end);
    bode3_tot_col(b)  = Led_Stat.Full_BODE3.Fiscal_Save_Nat_T(end);
    topkis_syn_col(b) = Led_Stat.Topkis_Fiscal_Wedge_BCurr_Yr(end);
    cum60_hlth_col(b) = cum60_b;
    net60_tot_col(b)  = ob4_b + cum60_b;
    dle20_nat_col(b)  = Led_Stat.Full_BODE3.LifeExp20_Delta_Nat_T(end);
    phi_pot_col(b)    = Led_Stat.Dreze_Stern.Potential_Phi_T(end);

    BundleLedgers.(b_code) = struct('Stationary', Led_Stat, 'Horizon60', Led_60, 'Meta', Meta_b);
end

if has_vfi_batch
    T_Treasury_Mirage_Bridge = table( ...
        row_labels, obegal_4yr_col, bode3_tot_col, bode3_prev_col, bode3_last_col, ...
        topkis_syn_col, cum60_hlth_col, net60_tot_col, dle20_nat_col, phi_pot_col, ...
        pe_ce_col, ge_ce_col, ig_ce_col, pe_ig_rev_col, ...
        'RowNames', row_codes, ...
        'VariableNames', {'Bundle_Description', 'OBEGAL_4Yr_BCurr', 'BODE3_Save_BCurr_Yr', ...
        'Prevalent_Save_Yr', 'LastYr_Save_Yr', 'Topkis_Synergy_Yr', ...
        'Cum_60Yr_Health_BCurr', 'Net_60Yr_Plus_OBEGAL_BCurr', 'LifeExp20_Delta_Yrs', ...
        'SDG_Potential_Phi', 'Stage1_PE_CE_Pct', 'Stage2_GE_CE_Pct', ...
        'Stage3_IG_CE_Pct', 'PE_to_IG_Reversal_Pct'});
else
    T_Treasury_Mirage_Bridge = table( ...
        row_labels, obegal_4yr_col, bode3_tot_col, bode3_prev_col, bode3_last_col, ...
        topkis_syn_col, cum60_hlth_col, net60_tot_col, dle20_nat_col, phi_pot_col, ...
        'RowNames', row_codes, ...
        'VariableNames', {'Bundle_Description', 'OBEGAL_4Yr_BCurr', 'BODE3_Save_BCurr_Yr', ...
        'Prevalent_Save_Yr', 'LastYr_Save_Yr', 'Topkis_Synergy_Yr', ...
        'Cum_60Yr_Health_BCurr', 'Net_60Yr_Plus_OBEGAL_BCurr', 'LifeExp20_Delta_Yrs', ...
        'SDG_Potential_Phi'});
end

% 2. LSE STICERD / Turing PPI K=16 Shadow-Price & Blind-Spot Table on Focus Coalition
focus_spec = get_opt(Opts, 'FocusBundle', '');
if isempty(focus_spec)
    if any(strcmp(row_codes, 'SS1_Compact'))
        focus_Led = BundleLedgers.SS1_Compact.Stationary;
        focus_lbl = 'SS1_Compact';
    else
        focus_Led = BundleLedgers.(row_codes{end}).Stationary;
        focus_lbl = row_codes{end};
    end
elseif ischar(focus_spec) && isfield(BundleLedgers, focus_spec)
    focus_Led = BundleLedgers.(focus_spec).Stationary;
    focus_lbl = focus_spec;
else
    focus_Led = Project_SDG_Ledger(P_Anchor, focus_spec, struct('Mode', 'stationary', 'Lens', lens_nm));
    focus_lbl = focus_Led.Label;
end

include_hist = logical(get_opt(Opts, 'Include_Historical_Eras', false));
if include_hist
    stat_idx = (1:M)';
else
    stat_idx = find(SDGCat.Code_Nums <= 90);
end
[best_con_load, rel_m_idx] = max(SDGCat.P_Constructive(:, stat_idx), [], 2);
best_m_idx                 = stat_idx(rel_m_idx);
primary_bills              = CIDs(best_m_idx);

T_LSE_BlindSpots_Raw = table( ...
    SDGCat.SDG_IDs, SDGCat.Blocks, SDGCat.UN_SDG_Targets, SDGCat.Short_Labels, ...
    SDGCat.Span_L2_Norm, ...
    focus_Led.Dreze_Stern.S_Nat_AgeWeighted_KT(:, end), ...
    focus_Led.Full_BODE3.Fiscal_Save_Total_KT(:, end), ...
    focus_Led.Dreze_Stern.Marginal_SDG_Shadow_KT(:, end), ...
    focus_Led.Dreze_Stern.BlindSpot_Tikhonov_KT(:, end), ...
    focus_Led.Dreze_Stern.BlindSpot_Coalition_KT(:, end), ...
    primary_bills(:), best_con_load(:), ...
    'VariableNames', {'SDG_ID', 'Block', 'UN_Targets', 'Label', 'Span_L2_Norm', ...
    'Nat_Capability_Stock', 'Fiscal_Save_BCurr_Yr', 'Marginal_Shadow_dPhi', ...
    'BlindSpot_Tikhonov_32Bill', 'BlindSpot_Coalition_Orth', ...
    'Primary_Statutory_Bill', 'Constructive_Loading'});

[~, ord_bs] = sort(T_LSE_BlindSpots_Raw.BlindSpot_Tikhonov_32Bill, 'descend');
T_LSE_DrezeStern_BlindSpots = T_LSE_BlindSpots_Raw(ord_bs, :);

% 3. LSE Cotangent Pullback Ranking Across All 32 Real Statutory Commitments (Constructive Basis)
%    Separates pure private capability pullback (Constructive_Shadow_Lambda: >0 on all 29 capability/stewardship
%    bills, <0 deadweight/cash drag on the 3 TaxVisaExp_3 tax-tightening levers -C06, -C07, -C08) from
%    Dreze-Stern (1987) fiscal-augmented social shadow value (DrezeStern_MCPF_Net_Lambda = lambda + mu_F * dOBEGAL_4y).
c_orient      = SDGCat.Constructive_Orient(:);
u_foc_eff     = focus_Led.U_Mat(:, end);
u_foc_con     = c_orient .* u_foc_eff;
lin_val_con   = SDGCat.P_Constructive' * SDGCat.Baseline_Shadow_Val(:);
top_lift_con  = c_orient .* focus_Led.Dreze_Stern.Policy_Topkis_Synergy_MT(:, end);
cng_drag_con  = c_orient .* focus_Led.Dreze_Stern.Policy_Congestion_MT(:, end);
net_lam_con   = c_orient .* focus_Led.Dreze_Stern.Policy_Shadow_Lambda_MT(:, end);
ob4_con_vec   = SDGCat.Claimed_Pos_4Yr_BCurr(:) .* SDGCat.Mirage_Pos_Sign(:);
mu_f_mcpf     = double(get_opt(Opts, 'MCPF_Shadow_Weight', 0.25));
ds_mcpf_lam   = net_lam_con + mu_f_mcpf * ob4_con_vec;
con_4yr_env   = max(0.15, SDGCat.Claimed_Pos_4Yr_BCurr(:));
val_per_bcurr = net_lam_con ./ con_4yr_env;

T_Pull_All = table( ...
    CIDs(:), c_orient, u_foc_con, lin_val_con, top_lift_con, cng_drag_con, ...
    net_lam_con, ob4_con_vec, ds_mcpf_lam, SDGCat.Claimed_Pos_4Yr_BCurr(:), val_per_bcurr, SDGCat.Tau_Onset_Yrs(:), ...
    'VariableNames', {'Commitment_ID', 'Constructive_Sign', 'Active_Constructive_Dial', ...
    'Linear_Base_Value', 'Cross_SDG_Topkis_Lift', 'Within_SDG_Congestion', ...
    'Constructive_Shadow_Lambda', 'Constructive_OBEGAL_4Yr_BCurr', 'DrezeStern_MCPF_Net_Lambda', ...
    'Constructive_4Yr_BCurr', 'Shadow_Value_Per_BCurr', 'Tau_Onset_Yrs'});
T_Pull_Raw   = T_Pull_All(stat_idx, :);
[~, ord_lam] = sort(T_Pull_Raw.Constructive_Shadow_Lambda, 'descend');
T_LSE_Policy_Shadow_Pullback = T_Pull_Raw(ord_lam, :);

% 4. Vectorized Upper-Triangle Pairwise Topkis Supermodularity vs Congestion Extraction (0 loops!)
[T_Topkis_Supermodular_Pairs, T_Topkis_Congestion_Pairs] = extract_topkis_bill_pairs(SDGCat, stat_idx);

% 5. Compositional BODE3 & Topkis Additionality Wedges
SDG_Additionality = compute_sdg_additionality(row_codes, bode3_tot_col, cum60_hlth_col, dle20_nat_col, phi_pot_col);

Report = struct();
Report.Jurisdiction                 = SDGCat.Jurisdiction;
Report.Profile_ID                   = get_def(Params, 'Profile_ID', 'NZ_Dunedin1972');
Report.Catalog_Digest               = SDGCat.Digest;
Report.Focus_Bundle                 = focus_lbl;
Report.Has_VFI_Welfare              = has_vfi_batch;
Report.T_Treasury_Mirage_Bridge     = T_Treasury_Mirage_Bridge;
Report.T_LSE_DrezeStern_BlindSpots  = T_LSE_DrezeStern_BlindSpots;
Report.T_LSE_BlindSpots_Canonical   = T_LSE_BlindSpots_Raw;
Report.T_LSE_Policy_Shadow_Pullback = T_LSE_Policy_Shadow_Pullback;
Report.T_Topkis_Supermodular_Pairs  = T_Topkis_Supermodular_Pairs;
Report.T_Topkis_Congestion_Pairs    = T_Topkis_Congestion_Pairs;
Report.SDG_Additionality            = SDG_Additionality;
Report.BundleLedgers                = BundleLedgers;
end

%% ========================================================================
%  PURE VECTORIZED HELPERS (OBEGAL MIRAGE, PAIRWISE TOPKIS, ADDITIONALITY)
%  ========================================================================
function ob4 = compute_obegal_4yr(u_raw_col, SDGCat)
s_shk = SDGCat.Shock_Orient(:);
w_shk = max(0.0,  u_raw_col(:) .* s_shk);
w_con = max(0.0, -u_raw_col(:) .* s_shk);
ob4   = sum(w_shk .* SDGCat.Claimed_4Yr_BCurr     .* SDGCat.Fiscal_Mirage_Sign ...
          + w_con .* SDGCat.Claimed_Pos_4Yr_BCurr .* SDGCat.Mirage_Pos_Sign);
end

function [T_Syn, T_Cng] = extract_topkis_bill_pairs(SDGCat, sub_idx)
if nargin < 2 || isempty(sub_idx)
    sub_idx = (1:SDGCat.M)';
end
M_sub    = numel(sub_idx);
CIDs     = SDGCat.Commitment_IDs(sub_idx);
mask_ut  = triu(true(M_sub), 1);
[i_v, j_v] = find(mask_ut);

H_Top_Sub = SDGCat.H_Con_Topkis(sub_idx, sub_idx);
H_Cng_Sub = SDGCat.H_Con_Congest(sub_idx, sub_idx);
H_Net_Sub = SDGCat.H_Con_Net(sub_idx, sub_idx);
vt_vec    = H_Top_Sub(mask_ut);
vc_vec    = H_Cng_Sub(mask_ut);
vn_vec    = H_Net_Sub(mask_ut);

syn_keep = find((vn_vec > 0.002) & (vt_vec > 0.002));
[~, o_s] = sort(vn_vec(syn_keep), 'descend');
s_idx    = syn_keep(o_s);
n_syn    = min(15, numel(s_idx));
s_idx    = s_idx(1:n_syn);

T_Syn = table(CIDs(i_v(s_idx)), CIDs(j_v(s_idx)), vt_vec(s_idx), vc_vec(s_idx), vn_vec(s_idx), ...
    'VariableNames', {'Bill_A', 'Bill_B', 'Cross_SDG_Topkis', 'Within_SDG_Congest', 'Net_Constructive_Hessian'});

cng_keep = find((vn_vec < -0.005) & (vc_vec < -0.005));
[~, o_c] = sort(vn_vec(cng_keep), 'ascend');
c_idx    = cng_keep(o_c);
n_cng    = min(15, numel(c_idx));
c_idx    = c_idx(1:n_cng);

T_Cng = table(CIDs(i_v(c_idx)), CIDs(j_v(c_idx)), vt_vec(c_idx), vc_vec(c_idx), vn_vec(c_idx), ...
    'VariableNames', {'Bill_A', 'Bill_B', 'Cross_SDG_Topkis', 'Within_SDG_Congest', 'Net_Constructive_Hessian'});
end

function Add = compute_sdg_additionality(codes, save_yr, cum60, dle20, phi_v)
Add   = struct();
mat_4 = [save_yr(:), cum60(:), dle20(:), phi_v(:)];
v_nms = {'BODE3_Save_BCurr_Yr', 'Cum_60Yr_Health_BCurr', 'LifeExp20_Delta_Yrs', 'SDG_Potential_Phi'};

i_ret = find(strcmp(codes, 'Retrenchment_10'), 1);
i_tax = find(strcmp(codes, 'TaxVisaExp_3'),    1);
i_c13 = find(strcmp(codes, 'Combined_13'),     1);
i_w14 = find(strcmp(codes, 'WaterShift_C14'),  1);
i_c15 = find(strcmp(codes, 'CivicCut_C15m'),   1);
i_d15 = find(strcmp(codes, 'Domestic_15'),     1);

if ~isempty(i_ret) && ~isempty(i_tax) && ~isempty(i_c13)
    lin_13 = mat_4(i_ret, :) + mat_4(i_tax, :);
    wed_13 = mat_4(i_c13, :) - lin_13;
    Add.Linear_Sum_13        = lin_13;
    Add.Interaction_Wedge_13 = wed_13;
    if ~isempty(i_w14) && ~isempty(i_c15) && ~isempty(i_d15)
        lin_15 = mat_4(i_c13, :) + mat_4(i_w14, :) + mat_4(i_c15, :);
        wed_15 = mat_4(i_d15, :) - lin_15;
        Add.Linear_Sum_15        = lin_15;
        Add.Interaction_Wedge_15 = wed_15;
        Add.WedgeTable = array2table([lin_13; mat_4(i_c13, :); wed_13; lin_15; mat_4(i_d15, :); wed_15], ...
            'RowNames', {'Additive_Sum_13', 'Solved_Composed_13', 'Interaction_Wedge_13', ...
                         'Additive_Sum_15', 'Solved_Composed_15', 'Interaction_Wedge_15'}, ...
            'VariableNames', v_nms);
    end
end
end

function Specs = default_flagship_bundles()
Specs = { ...
    'Smokefree_C05m', '-c05',                                  '0. Smokefree Repeal & Heated-Tobacco Cut Alone (C05 = -1)'; ...
    'Retrenchment_10','retrenchment_and_tenure_10',            '1. Central Retrenchment & Rental Deductibility (10 Commitments)'; ...
    'TaxVisaExp_3',   'tax_visa_expensing_3',                  '2. Personal Tax, Investor Visa & 20% Expensing (3 Commitments)'; ...
    'Combined_13',    {'retrenchment_and_tenure_10', 'tax_visa_expensing_3'}, '3A. Composed 13 Central Commitments (1 (+) 2)'; ...
    'WaterShift_C14', 'water_stewardship_shift',               '4. Municipal Water Debt Shift & Rates Cap Alone (C10 = -1)'; ...
    'CivicCut_C15m',  'civic_commons_contraction',             '5A. Cultural, Sport & Municipal Civic Contraction (C29 = -1)'; ...
    'Domestic_15',    {'retrenchment_and_tenure_10', 'tax_visa_expensing_3', 'water_stewardship_shift', 'civic_commons_contraction'}, '3B. Composed 15 Domestic Commitments'; ...
    'CivicInv_Doc1E', 'civic_commons_expansion_doc1e',         '5B. Document 1E Grassroots Civic Co-Investment Alone (C29 = +1)'; ...
    'Super70_Trap',   'solve_debt_first_super70',              '6. Solve-Debt-First Austerity Trap: Raise Super Age to 70 (C78 = -1)'; ...
    'SS1_Compact',    'ss1_clean_base',                        '7A. Constructive SS1 Generational Compact (C71..C76)'; ...
    'SS2_Compact',    'ss2_clean_base',                        '7B. Constructive SS2 Generational Compact + 50/50 Sink & Kuia Care (C71..C78)'};
end

function OptsOut = merge_default_opts(OptsPrimary, OptsFallback)
OptsOut = OptsPrimary;
flds    = fieldnames(OptsFallback);
for k = 1:numel(flds)
    fn = flds{k};
    if ~isfield(OptsOut, fn) || isempty(OptsOut.(fn))
        OptsOut.(fn) = OptsFallback.(fn);
    end
end
end

function S = set_field(S, fn, v)
S.(fn) = v;
end

function val = get_opt(S, fname, defval)
if isstruct(S) && isfield(S, fname) && ~isempty(S.(fname))
    val = S.(fname);
else
    val = defval;
end
end

function val = get_def(S, fname, defval)
if isstruct(S) && isfield(S, fname) && ~isempty(S.(fname))
    val = S.(fname);
else
    val = defval;
end
end
