function PolicyCatalog = Load_Commitment_Catalog(DataSpec, ForceReload)
%% PURE LOADER FOR CONVENTION-2 INSTITUTIONAL COMMITMENT CATALOG & BUNDLES
% File: src/data/Load_Commitment_Catalog.m
% Loads commitment_catalog.csv and policy_bundles.yaml for DataSpec.Profile_ID,
% automatically falling back to parent profile (Inherits_From) when a derived
% profile such as NZ_GUiNZ2009 shares the canonical policy algebra.
%
% Supports sparse code-indexed commitments across 5 structured namespace blocks
% (C01..C20 Announced, C21..C40 Unannounced/Urgency, C41..C50 Behavioral,
%  C51..C70 Climate/NDC, C71..C90 Constructive SS1/SS2 Pillars) via:
%   - PolicyCatalog.Code_Nums   : [nC x 1] integer code numbers (1..90)
%   - PolicyCatalog.Code_To_Pos : [maxCode x 1] O(1) lookup mapping cnum -> row pos (0 if reserved)

% WAVE_T3C_CATALOG_CACHE: O(1) persistent memoization with ForceReload bypass
persistent CacheMap;
if isempty(CacheMap)
    CacheMap = struct();
end
if nargin < 2 || isempty(ForceReload)
    ForceReload = false;
end

is_struct_in = (nargin >= 1 && isstruct(DataSpec));
if nargin < 1 || isempty(DataSpec)
    req_id    = 'NZ_Dunedin1972';
    parent_in = '';
elseif ischar(DataSpec) || isstring(DataSpec)
    req_id    = strtrim(char(DataSpec));
    parent_in = '';
elseif is_struct_in
    if isfield(DataSpec, 'Profile_ID') && ~isempty(DataSpec.Profile_ID)
        req_id = strtrim(char(DataSpec.Profile_ID));
    else
        req_id = 'NZ_Dunedin1972';
    end
    if isfield(DataSpec, 'Parent_Profile_ID') && ~isempty(DataSpec.Parent_Profile_ID)
        parent_in = strtrim(char(DataSpec.Parent_Profile_ID));
    else
        parent_in = '';
    end
end

if is_struct_in
    fast_key = make_catalog_cache_key([req_id, '__', parent_in]);
else
    fast_key = make_catalog_cache_key(req_id);
end
if ~logical(ForceReload) && isfield(CacheMap, fast_key)
    PolicyCatalog = CacheMap.(fast_key);
    return;
end

if nargin < 1 || isempty(DataSpec)
    DataSpec = Load_Empirical_Profile('NZ_Dunedin1972');
elseif ischar(DataSpec) || isstring(DataSpec)
    DataSpec = Load_Empirical_Profile(char(DataSpec));
end

igw_root = getappdata(0, 'IGW_ROOT_DIR');
if isempty(igw_root)
    igw_root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
end

cand_dirs = {fullfile(igw_root, 'profiles', DataSpec.Profile_ID, 'policies')};
if isfield(DataSpec, 'Parent_Profile_ID') && ~isempty(DataSpec.Parent_Profile_ID)
    cand_dirs{end+1} = fullfile(igw_root, 'profiles', DataSpec.Parent_Profile_ID, 'policies');
end
cand_dirs{end+1} = fullfile(igw_root, 'profiles', 'NZ_Dunedin1972', 'policies');

pol_dir = '';
for k = 1:numel(cand_dirs)
    if exist(fullfile(cand_dirs{k}, 'commitment_catalog.csv'), 'file') == 2
        pol_dir = cand_dirs{k};
        break;
    end
end
if isempty(pol_dir)
    error('IGWelfare:MissingCommitmentCatalog', 'Could not locate commitment_catalog.csv for profile %s.', DataSpec.Profile_ID);
end

CatTable   = Read_IGW_CSV(fullfile(pol_dir, 'commitment_catalog.csv'));
if isfield(CatTable, 'Claimed_4Yr_BCurr') && ~isfield(CatTable, 'Claimed_4Yr_BNZD')
    CatTable.Claimed_4Yr_BNZD = CatTable.Claimed_4Yr_BCurr;
elseif isfield(CatTable, 'Claimed_4Yr_BNZD') && ~isfield(CatTable, 'Claimed_4Yr_BCurr')
    CatTable.Claimed_4Yr_BCurr = CatTable.Claimed_4Yr_BNZD;
end
if isfield(CatTable, 'Claimed_Pos_4Yr_BCurr') && ~isfield(CatTable, 'Claimed_Pos_4Yr_BNZD')
    CatTable.Claimed_Pos_4Yr_BNZD = CatTable.Claimed_Pos_4Yr_BCurr;
elseif isfield(CatTable, 'Claimed_Pos_4Yr_BNZD') && ~isfield(CatTable, 'Claimed_Pos_4Yr_BCurr')
    CatTable.Claimed_Pos_4Yr_BCurr = CatTable.Claimed_Pos_4Yr_BNZD;
end
BundleSpec = Read_IGW_YAML(fullfile(pol_dir, 'policy_bundles.yaml'));

cids    = CatTable.Commitment_ID(:);
nC      = numel(cids);
tok     = regexp(cids, '^C0*(\d+)', 'tokens', 'once');
c_nums  = cellfun(@(t) str2double(t{1}), tok);
max_num = max([90; c_nums(:)]);
c2pos   = zeros(max_num, 1);
c2pos(c_nums) = (1:nC)';

PolicyCatalog = struct();
PolicyCatalog.Profile_ID       = DataSpec.Profile_ID;
PolicyCatalog.Source_Dir       = pol_dir;
PolicyCatalog.Catalog_Table    = CatTable;
PolicyCatalog.Commitment_IDs   = cids;
PolicyCatalog.Domains          = CatTable.Domain(:);
PolicyCatalog.Code_Nums        = c_nums(:);
PolicyCatalog.Code_To_Pos      = c2pos;
if isfield(CatTable, 'Portfolio_Lane')
    PolicyCatalog.Portfolio_Lanes = CatTable.Portfolio_Lane(:);
end
if isfield(CatTable, 'Is_Positive_Only')
    PolicyCatalog.Is_Positive_Only = logical(CatTable.Is_Positive_Only(:));
else
    PolicyCatalog.Is_Positive_Only = false(nC, 1);
end
if isfield(CatTable, 'PassThrough_Regime')
    PolicyCatalog.PassThrough_Regimes = CatTable.PassThrough_Regime(:);
else
    PolicyCatalog.PassThrough_Regimes = repmat({'direct'}, nC, 1);
end
if isfield(CatTable, 'Skill_Emig_Elast')
    PolicyCatalog.Skill_Emig_Elast = double(CatTable.Skill_Emig_Elast(:));
else
    PolicyCatalog.Skill_Emig_Elast = zeros(nC, 1);
end
if isfield(CatTable, 'Metro_Emig_Elast')
    PolicyCatalog.Metro_Emig_Elast = double(CatTable.Metro_Emig_Elast(:));
else
    PolicyCatalog.Metro_Emig_Elast = zeros(nC, 1);
end
if isfield(CatTable, 'Persistence_Archetype')
    PolicyCatalog.Persistence_Archetypes = cellstr(CatTable.Persistence_Archetype(:));
else
    PolicyCatalog.Persistence_Archetypes = repmat({'OPEX'}, nC, 1);
end
if isfield(CatTable, 'Sustained_Share')
    PolicyCatalog.Sustained_Share = double(CatTable.Sustained_Share(:));
else
    PolicyCatalog.Sustained_Share = ones(nC, 1);
end
if isfield(CatTable, 'Decay_Rate_Yr')
    PolicyCatalog.Decay_Rate_Yr = double(CatTable.Decay_Rate_Yr(:));
else
    PolicyCatalog.Decay_Rate_Yr = 0.14 * ones(nC, 1);
end
if isfield(CatTable, 'Hysteresis_Mult')
    PolicyCatalog.Hysteresis_Mult = double(CatTable.Hysteresis_Mult(:));
else
    PolicyCatalog.Hysteresis_Mult = ones(nC, 1);
end

% Load named structural channel impacts & cross-commitment gate scalars (zero magic numbers):
imp_file = fullfile(pol_dir, 'commitment_channel_impacts.csv');
if exist(imp_file, 'file') ~= 2
    imp_file = fullfile(igw_root, 'profiles', 'NZ_Dunedin1972', 'policies', 'commitment_channel_impacts.csv');
end
gate_file = fullfile(pol_dir, 'commitment_gate_params.csv');
if exist(gate_file, 'file') ~= 2
    gate_file = fullfile(igw_root, 'profiles', 'NZ_Dunedin1972', 'policies', 'commitment_gate_params.csv');
end
ImpTable  = Read_IGW_CSV(imp_file);
GateTable = Read_IGW_CSV(gate_file);

PolicyCatalog.Channel_Impacts = precompile_channel_impacts(ImpTable);
PolicyCatalog.Gate_Params     = parse_gate_params_struct(GateTable);

Meta        = BundleSpec.Metadata;
BundlesOnly = rmfield(BundleSpec, 'Metadata');
PolicyCatalog.Bundles                   = BundlesOnly;
PolicyCatalog.Default_Core13_PassThrough = Meta.Default_Core13_PassThrough;
PolicyCatalog.Digest                    = IGW_MD5_Hex(struct('Catalog', CatTable, 'Bundles', BundleSpec, 'Impacts', ImpTable, 'Gates', GateTable));

res_parent = '';
if isfield(DataSpec, 'Parent_Profile_ID') && ~isempty(DataSpec.Parent_Profile_ID)
    res_parent = strtrim(char(DataSpec.Parent_Profile_ID));
end
CacheMap.(fast_key) = PolicyCatalog;
CacheMap.(make_catalog_cache_key([DataSpec.Profile_ID, '__', res_parent])) = PolicyCatalog;
if ~is_struct_in
    CacheMap.(make_catalog_cache_key(DataSpec.Profile_ID)) = PolicyCatalog;
end

end

function k = make_catalog_cache_key(raw_s)
clean_s = regexprep(char(raw_s), '[^a-zA-Z0-9_]', '_');
if numel(clean_s) > 56
    clean_s = clean_s(1:56);
end
k = ['K_', clean_s];
end

function GP = parse_gate_params_struct(GateTable)
GP = struct();
pnames = cellstr(GateTable.Param_Name(:));
pvals  = double(GateTable.Value(:));
for i = 1:numel(pnames)
    GP.(strtrim(pnames{i})) = pvals(i);
end
end

function CI = precompile_channel_impacts(T)
src_ids = cellstr(T.Source_ID(:));
scopes  = cellstr(T.Engine_Scope(:));
sbranch = cellstr(T.Sign_Branch(:));
chans   = cellstr(T.Target_Channel(:));
ops     = cellstr(T.Op(:));
g_rules = cellstr(T.Gate_Rule(:));
nR      = numel(src_ids);

% Integer source code: 1..90 for C01..C90, 91..94 for Topkis Wedges W1..W4
src_code = zeros(nR, 1);
for i = 1:nR
    s = strtrim(src_ids{i});
    if strncmp(s, 'W1_', 3),     src_code(i) = 91;
    elseif strncmp(s, 'W2_', 3), src_code(i) = 92;
    elseif strncmp(s, 'W3_', 3), src_code(i) = 93;
    elseif strncmp(s, 'W4_', 3), src_code(i) = 94;
    else
        tok = regexp(s, '^C0*(\d+)', 'tokens', 'once');
        src_code(i) = str2double(tok{1});
    end
end

% Scope bitmasks: VFI | Surrogate | JS
is_vfi  = ismember(scopes, {'all', 'vfi_only', 'vfi_and_surrogate'});
is_surr = ismember(scopes, {'all', 'surrogate_and_js', 'surrogate_only', 'vfi_and_surrogate'});
is_js   = ismember(scopes, {'all', 'surrogate_and_js'});

% Sign branch code: 0 = signed, +1 = pos, -1 = neg
sb_code = zeros(nR, 1);
sb_code(strcmp(sbranch, 'pos')) = +1;
sb_code(strcmp(sbranch, 'neg')) = -1;

% Operation code: 1 = add, 2 = mult, 3 = mult_pow_dt
op_code = ones(nR, 1);
op_code(strcmp(ops, 'mult'))        = 2;
op_code(strcmp(ops, 'mult_pow_dt')) = 3;

% Floor values (-Inf parsed cleanly whether Read_IGW_CSV returns numeric or cellstr)
if isnumeric(T.Floor)
    fl_vec = double(T.Floor(:));
else
    fl_str = cellstr(T.Floor(:));
    fl_vec = -inf(nR, 1);
    for i = 1:nR
        v = str2double(strtrim(fl_str{i}));
        if ~isnan(v), fl_vec(i) = v; end
    end
end

coefs_4 = [double(T.R1_Rural(:)), double(T.R2_Small(:)), double(T.R3_Large(:)), double(T.R4_Primate(:))];

% Canonical channel ID enum (1..37) shared across VFI & Surrogate evaluators
chan_vocab = { ...
    'debt_add', 'tau_l_add', 'tau_k_add', 'lam_add', 'v_abr_s_add', ...
    'ups_h_add', 'coh_add', 'rspr_add', 'ndc_add', 'eps_e_add', ...
    'sj_mult', 'G1_mult', 'G2_mult', 'gbar_mult', 'yg_mult', ...
    'ment_mult', 'alpI_mult', 'dhc_mult', 'hosp_mult', 'morb_add', ...
    'adol_mult', 'zl_sub_add', 'tau_af_add', 'tau_b_add', 'yg_span_add', ...
    'r_add', 'sup_age_add', 'mu_wed_add', 'Q_mult', 'w_mult', ...
    'ebar_mult', 'ebar_add', 'pubsec_haz', 'zfl_mult', 'zfh_mult', ...
    'zh_reg_mult', 'v_abr_r_add', 'lam_psy_mult', 'club_mult', 'tgeo_add'};
[ok_ch, ch_id] = ismember(chans, chan_vocab);
if ~all(ok_ch)
    bad = chans(~ok_ch);
    error('Load_Commitment_Catalog:UnknownChannel', 'Unknown Target_Channel "%s" in commitment_channel_impacts.csv.', bad{1});
end

gate_vocab = { ...
    'none', 'c06_persist', 'c06_debt', 'ndc_pay', 'ndc_def', ...
    'w1_scale', 'c75_retire', 'ss2_stat_gate', 'no_dyn_ss2', ...
    'kuia_scale', 'c78_georet', 'def_fx_pos', 'def_tax_pos'};
[ok_gt, gt_id] = ismember(g_rules, gate_vocab);
if ~all(ok_gt)
    bad = g_rules(~ok_gt);
    error('Load_Commitment_Catalog:UnknownGateRule', 'Unknown Gate_Rule "%s" in commitment_channel_impacts.csv.', bad{1});
end

CI = struct( ...
    'Table',        T, ...
    'Source_Code',  src_code, ...
    'Is_VFI',       is_vfi, ...
    'Is_Surrogate', is_surr, ...
    'Is_JS',        is_js, ...
    'Sign_Code',    sb_code, ...
    'Channel_ID',   ch_id(:), ...
    'Channel_Vocab',{chan_vocab}, ...
    'Op_Code',      op_code, ...
    'Floor',        fl_vec, ...
    'Coefs_4',      coefs_4, ...
    'Gate_ID',      gt_id(:), ...
    'Gate_Vocab',   {gate_vocab});
end
