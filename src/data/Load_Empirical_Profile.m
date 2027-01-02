function DataSpec = Load_Empirical_Profile(Profile_Name, Spatial_Mode)
%% LAYER 1 CONTRACT: PURE, IDEMPOTENT EMPIRICAL DATA & COUNTRY PROFILE LOADER
% File: src/data/Load_Empirical_Profile.m
% Usage:
%   DataSpec = Load_Empirical_Profile('NZ_Dunedin1972');
%   DataSpec = Load_Empirical_Profile('NZ_GUiNZ2009');
%   DataSpec = Load_Empirical_Profile('Dunedin_22');         % Legacy alias supported
%   DataSpec = Load_Empirical_Profile('MetroSqueeze_GUiNZ'); % Legacy alias supported
%
% Supports multi-level profile inheritance via 'Inherits_From' in profile.yaml:
%   - Walks child -> parent -> ... -> root with cycle detection; merges YAML root-to-child.
%   - Resolves CSV assets from child up through ancestors (first local override wins).
%   - Computes deterministic MD5 DataSpec.Digest for steady-state cache validation.

persistent cache_map;
if isempty(cache_map)
    cache_map = struct();
end
if nargin < 2 || isempty(Spatial_Mode)
    if nargin >= 1 && isstruct(Profile_Name) && isfield(Profile_Name, 'Spatial_Mode') && ~isempty(Profile_Name.Spatial_Mode)
        Spatial_Mode = Profile_Name.Spatial_Mode;
    else
        Spatial_Mode = '4reg';
    end
end
Spatial_Mode = lower(strtrim(char(Spatial_Mode)));
if ~ismember(Spatial_Mode, {'4reg', '5reg'})
    error('IGWelfare:InvalidSpatialMode', 'Spatial_Mode must be ''4reg'' or ''5reg'' (got "%s").', Spatial_Mode);
end
if nargin < 1 || isempty(Profile_Name)
    Profile_Name = 'NZ_Dunedin1972';
elseif isstruct(Profile_Name)
    if isfield(Profile_Name, 'Profile_ID') && ~isempty(Profile_Name.Profile_ID)
        Profile_Name = Profile_Name.Profile_ID;
    elseif isfield(Profile_Name, 'Profile_Name') && ~isempty(Profile_Name.Profile_Name)
        Profile_Name = Profile_Name.Profile_Name;
    elseif isfield(Profile_Name, 'Calibration_Anchor') && ~isempty(Profile_Name.Calibration_Anchor)
        Profile_Name = Profile_Name.Calibration_Anchor;
    else
        Profile_Name = 'NZ_Dunedin1972';
    end
end
if isstring(Profile_Name)
    Profile_Name = char(Profile_Name);
end
base_key  = regexprep(strtrim(Profile_Name), '[^a-zA-Z0-9_]', '_');
cache_key = [base_key, '_', Spatial_Mode];
if ~isempty(cache_key) && isvarname(cache_key) && isfield(cache_map, cache_key)
    DataSpec = cache_map.(cache_key);
    return;
end

igw_root     = resolve_igw_root();
profiles_dir = fullfile(igw_root, 'profiles');

% Resolve legacy aliases ('Dunedin_22', 'MetroSqueeze_GUiNZ') or direct directory names
canonical_id = resolve_profile_alias(Profile_Name, profiles_dir);
prof_dir     = fullfile(profiles_dir, canonical_id);
yaml_path    = fullfile(prof_dir, 'profile.yaml');

if exist(yaml_path, 'file') ~= 2
    error('IGWelfare:UnknownProfile', ...
        'Empirical profile "%s" (resolved: "%s") not found at %s.', ...
        Profile_Name, canonical_id, yaml_path);
end

raw_yaml = Read_IGW_YAML(yaml_path);

% Handle multi-level inheritance (e.g., NZ_Ardern2017 -> NZ_GUiNZ2009 -> NZ_Dunedin1972)
id_chain   = {canonical_id};
dir_chain  = {prof_dir};
yaml_chain = {raw_yaml};
cur_yaml   = raw_yaml;
while isfield(cur_yaml, 'Inherits_From') && ~isempty(cur_yaml.Inherits_From)
    next_id = resolve_profile_alias(cur_yaml.Inherits_From, profiles_dir);
    if any(strcmpi(id_chain, next_id))
        error('IGWelfare:CircularProfileInheritance', ...
            'Circular Inherits_From chain detected: %s -> %s.', ...
            strjoin(id_chain, ' -> '), next_id);
    end
    next_dir  = fullfile(profiles_dir, next_id);
    next_path = fullfile(next_dir, 'profile.yaml');
    if exist(next_path, 'file') ~= 2
        error('IGWelfare:UnknownProfile', ...
            'Parent profile "%s" (inherited by "%s") not found at %s.', ...
            next_id, id_chain{end}, next_path);
    end
    cur_yaml = Read_IGW_YAML(next_path);
    id_chain{end + 1}   = next_id;   %#ok<AGROW>
    dir_chain{end + 1}  = next_dir;  %#ok<AGROW>
    yaml_chain{end + 1} = cur_yaml;  %#ok<AGROW>
end

cfg_yaml = yaml_chain{end};
for idx = (numel(yaml_chain) - 1):-1:1
    cfg_yaml = merge_structs(cfg_yaml, yaml_chain{idx});
end
if numel(dir_chain) >= 2
    parent_dir = dir_chain{2};
else
    parent_dir = '';
end

% Load tabular CSVs (child folder takes precedence over ancestor chain; both 4-region & 5-region assets loaded)
files_cfg     = cfg_yaml.Files;
Reg4_CSV      = Read_IGW_CSV(resolve_profile_file(files_cfg.Regions_CSV,            dir_chain));
Mig4_CSV      = Read_IGW_CSV(resolve_profile_file(files_cfg.Migration_CSV,          dir_chain));
Trans4_CSV    = Read_IGW_CSV(resolve_profile_file(files_cfg.Trans_Sorting_CSV,      dir_chain));
Reg5_CSV      = Read_IGW_CSV(resolve_profile_file(files_cfg.Regions_5Reg_CSV,       dir_chain));
Mig5_CSV      = Read_IGW_CSV(resolve_profile_file(files_cfg.Migration_5Reg_CSV,     dir_chain));
Trans5_CSV    = Read_IGW_CSV(resolve_profile_file(files_cfg.Trans_Sorting_5Reg_CSV, dir_chain));
Demo_CSV      = Read_IGW_CSV(resolve_profile_file(files_cfg.Demography_CSV,         dir_chain));
Mom_CSV       = Read_IGW_CSV(resolve_profile_file(files_cfg.Moments_CSV,            dir_chain));

if strcmp(Spatial_Mode, '5reg')
    Reg_CSV   = Reg5_CSV;
    Mig_CSV   = Mig5_CSV;
    Trans_CSV = Trans5_CSV;
else
    Reg_CSV   = Reg4_CSV;
    Mig_CSV   = Mig4_CSV;
    Trans_CSV = Trans4_CSV;
end

% Assemble standardized DataSpec contract
DataSpec                     = struct();
DataSpec.Profile_ID          = cfg_yaml.Profile_ID;
DataSpec.Legacy_Alias        = get_field_def(cfg_yaml, 'Legacy_Alias', cfg_yaml.Profile_ID);
DataSpec.Cohort_Label        = get_field_def(cfg_yaml, 'Cohort_Label', cfg_yaml.Profile_ID);
DataSpec.Country_Name        = get_field_def(cfg_yaml, 'Country_Name', 'Unknown');
DataSpec.External_Dest_Label = get_field_def(cfg_yaml, 'External_Dest_Label', 'Abroad');
DataSpec.Profile_Dir         = prof_dir;
DataSpec.Parent_Profile_Dir  = parent_dir;
DataSpec.Inheritance_Chain   = id_chain;
DataSpec.Profile_Dir_Chain   = dir_chain;

% Spatial topology
Regions               = Reg_CSV.Region_ID(:)'; % 1 x N_reg row cell array of char
N_reg                 = numel(Regions);
DataSpec.Regions      = Regions;
DataSpec.N_reg        = N_reg;
DataSpec.Reg_Names_Plus_Nat = [Regions, {'National'}];
DataSpec.Echelon_Idx  = Reg_CSV.Echelon_Idx(:)';
DataSpec.N_Echelons   = max(DataSpec.Echelon_Idx);

% Identify Primate Metro index (replaces hardcoded HH_Auckland) and Representative Urban index (replaces HH_Urban)
primate_id = get_field_def(cfg_yaml, 'Primate_Region_ID', Regions{end});
primate_ix = find(strcmpi(Regions, primate_id), 1, 'first');
if isempty(primate_ix), primate_ix = N_reg; end
DataSpec.Primate_Region_ID  = Regions{primate_ix};
DataSpec.Primate_Region_Idx = primate_ix;

rep_urb_id = get_field_def(cfg_yaml, 'Representative_Urban_ID', Regions{max(1, N_reg - 1)});
rep_urb_ix = find(strcmpi(Regions, rep_urb_id), 1, 'first');
if isempty(rep_urb_ix), rep_urb_ix = max(1, N_reg - 1); end
DataSpec.Representative_Urban_ID  = Regions{rep_urb_ix};
DataSpec.Representative_Urban_Idx = rep_urb_ix;

% Monetary, Institutional, Fiscal_Baseline, Regime, Actuarial, Energy_Grid_Overlay, Local_Government_Overlay, and PAYE_Schedule_Overlay sections (strictly validated; zero silent defaults)
if ~isfield(cfg_yaml, 'Monetary') || ~isfield(cfg_yaml, 'Institutions') || ...
   ~isfield(cfg_yaml, 'Fiscal_Baseline') || ~isfield(cfg_yaml, 'Regime_Schedules') || ...
   ~isfield(cfg_yaml, 'Actuarial') || ~isfield(cfg_yaml, 'Energy_Grid_Overlay') || ...
   ~isfield(cfg_yaml, 'Local_Government_Overlay') || ~isfield(cfg_yaml, 'PAYE_Schedule_Overlay') || ...
   ~isfield(cfg_yaml, 'Educator_Workforce_Overlay') || ~isfield(cfg_yaml, 'Lifecycle_Migration') || ...
   ~isfield(cfg_yaml, 'Gender_PType')
    error('IGWelfare:IncompleteProfileSchema', ...
        'Profile "%s" must define Monetary, Institutions, Fiscal_Baseline, Regime_Schedules, Actuarial, Energy_Grid_Overlay, Local_Government_Overlay, PAYE_Schedule_Overlay, Educator_Workforce_Overlay, Lifecycle_Migration, and Gender_PType sections in profile.yaml.', ...
        DataSpec.Profile_ID);
end
DataSpec.Spatial_Mode             = Spatial_Mode;
DataSpec.Monetary                 = cfg_yaml.Monetary;
DataSpec.Institutions             = cfg_yaml.Institutions;
DataSpec.Fiscal_Baseline          = cfg_yaml.Fiscal_Baseline;
DataSpec.Regime_Schedules         = cfg_yaml.Regime_Schedules;
DataSpec.Actuarial                = cfg_yaml.Actuarial;
DataSpec.Energy_Grid_Overlay      = cfg_yaml.Energy_Grid_Overlay;
DataSpec.Local_Government_Overlay = cfg_yaml.Local_Government_Overlay;
DataSpec.PAYE_Schedule_Overlay       = cfg_yaml.PAYE_Schedule_Overlay;
DataSpec.Educator_Workforce_Overlay  = cfg_yaml.Educator_Workforce_Overlay;
DataSpec.Lifecycle_Migration         = cfg_yaml.Lifecycle_Migration;
DataSpec.Gender_PType                = cfg_yaml.Gender_PType;
DataSpec.Infrastructure_Baseline = get_field_def(cfg_yaml, 'Infrastructure_Baseline', struct());
DataSpec.Headline_Targets        = get_field_def(cfg_yaml, 'Headline_Targets', struct());
DataSpec.Sankey_Priors           = get_field_def(cfg_yaml, 'Sankey_Priors', struct());
DataSpec.Time_Ledger_Baseline       = get_field_def(cfg_yaml, 'Time_Ledger_Baseline', struct());
DataSpec.Nature_Ledger_Baseline     = get_field_def(cfg_yaml, 'Nature_Ledger_Baseline', struct());
DataSpec.Innovation_Ledger_Baseline = get_field_def(cfg_yaml, 'Innovation_Ledger_Baseline', struct());
DataSpec.Historical_T2009           = get_field_def(cfg_yaml, 'Historical_T2009', struct());
validate_dataspec_schema(DataSpec, numel(Demo_CSV.sj));
DataSpec.Lifecycle_Migration         = assemble_lifecycle_migration_matrices(DataSpec.Lifecycle_Migration, DataSpec);
DataSpec.Gender_PType                = normalize_gender_ptype_overlay(DataSpec.Gender_PType);

% Regional cross-section vectors (stored as clean [1 x N_reg] row vectors to match Configure_TimeGrid_Params)
Pop_Shares  = Reg_CSV.Pop_Share(:)'  / sum(Reg_CSV.Pop_Share(:));
Firm_Shares = Reg_CSV.Firm_Share(:)' / sum(Reg_CSV.Firm_Share(:));
DataSpec.Pop_Shares   = Pop_Shares;
DataSpec.Firm_Shares  = Firm_Shares;
DataSpec.Reg_Table    = rmfield(Reg_CSV, {'Headers', 'N_Rows'});

% Build N_reg x (N_reg + 1) Gumbel migration utility matrix dynamically from Migration_CSV
u_mig = zeros(N_reg, N_reg + 1);
for c = 1:N_reg
    col_name = ['To_', Regions{c}];
    if ~isfield(Mig_CSV, col_name)
        error('IGWelfare:MigrationColMissing', 'Migration CSV missing column "%s".', col_name);
    end
    u_mig(:, c) = Mig_CSV.(col_name)(:);
end
u_mig(:, N_reg + 1)    = Mig_CSV.To_External(:);
DataSpec.u_target_mig  = u_mig;

% Build Transition Sorting matrices (Pi_dom_SS1, Pi_dom_SS2, Intl_Inflow_Share, Q_init, Emig_0/SS1/SS2)
Pi_SS1 = zeros(N_reg, N_reg);
Pi_SS2 = zeros(N_reg, N_reg);
for c = 1:N_reg
    Pi_SS1(:, c) = Trans_CSV.(['Pi_SS1_', Regions{c}])(:);
    Pi_SS2(:, c) = Trans_CSV.(['Pi_SS2_', Regions{c}])(:);
end
DataSpec.Transition = struct( ...
    'Pi_dom_SS1',        Pi_SS1, ...
    'Pi_dom_SS2',        Pi_SS2, ...
    'Intl_Inflow_Share', Trans_CSV.Intl_Inflow_Share(:)', ...
    'Q_init_trans',      Trans_CSV.Q_init_trans(:)', ...
    'Emig_0',            Trans_CSV.Emig_0(:)', ...
    'Emig_SS1',          Trans_CSV.Emig_SS1(:)', ...
    'Emig_SS2',          Trans_CSV.Emig_SS2(:)');

% 5-year benchmark demographic life table
DataSpec.Demography_5yr = struct( ...
    'Age_Mid',    Demo_CSV.Age_Mid(:)', ...
    'sj',         Demo_CSV.sj(:)', ...
    'fj',         Demo_CSV.fj(:)', ...
    'mig_rate_j', Demo_CSV.mig_rate_j(:)');

% Empirical SMM calibration target moments
DataSpec.TargetMoments = struct( ...
    'Moment_ID',   {Mom_CSV.Moment_ID(:)}, ...
    'Target_Val',  Mom_CSV.Target_Val(:), ...
    'Weight',      Mom_CSV.Weight(:), ...
    'Description', {Mom_CSV.Description(:)});

% Pre-assemble companion 5-region disaggregated bundle (Rural_North, Rural_South, Small, Large, Primate)
Regions5 = Reg5_CSV.Region_ID(:)';
N_reg5   = numel(Regions5);
u_mig5   = zeros(N_reg5, N_reg5 + 1);
Pi5_SS1  = zeros(N_reg5, N_reg5);
Pi5_SS2  = zeros(N_reg5, N_reg5);
for c5 = 1:N_reg5
    u_mig5(:, c5)  = Mig5_CSV.(['To_', Regions5{c5}])(:);
    Pi5_SS1(:, c5) = Trans5_CSV.(['Pi_SS1_', Regions5{c5}])(:);
    Pi5_SS2(:, c5) = Trans5_CSV.(['Pi_SS2_', Regions5{c5}])(:);
end
u_mig5(:, N_reg5 + 1) = Mig5_CSV.To_External(:);
DataSpec.Spatial_5Reg = struct( ...
    'Regions',      {Regions5}, ...
    'N_reg',        N_reg5, ...
    'Echelon_Idx',  Reg5_CSV.Echelon_Idx(:)', ...
    'Pop_Shares',   Reg5_CSV.Pop_Share(:)'  / sum(Reg5_CSV.Pop_Share(:)), ...
    'Firm_Shares',  Reg5_CSV.Firm_Share(:)' / sum(Reg5_CSV.Firm_Share(:)), ...
    'Reg_Table',    rmfield(Reg5_CSV, {'Headers', 'N_Rows'}), ...
    'u_target_mig', u_mig5, ...
    'Transition',   struct( ...
        'Pi_dom_SS1',        Pi5_SS1, ...
        'Pi_dom_SS2',        Pi5_SS2, ...
        'Intl_Inflow_Share', Trans5_CSV.Intl_Inflow_Share(:)', ...
        'Q_init_trans',      Trans5_CSV.Q_init_trans(:)', ...
        'Emig_0',            Trans5_CSV.Emig_0(:)', ...
        'Emig_SS1',          Trans5_CSV.Emig_SS1(:)', ...
        'Emig_SS2',          Trans5_CSV.Emig_SS2(:)'));

% Also attach 4-region reference bundle for fast O(1) bridge verification when Spatial_Mode == '5reg'
Regions4 = Reg4_CSV.Region_ID(:)';
DataSpec.Spatial_4Reg = struct( ...
    'Regions',     {Regions4}, ...
    'N_reg',       numel(Regions4), ...
    'Echelon_Idx', Reg4_CSV.Echelon_Idx(:)', ...
    'Pop_Shares',  Reg4_CSV.Pop_Share(:)'  / sum(Reg4_CSV.Pop_Share(:)), ...
    'Firm_Shares', Reg4_CSV.Firm_Share(:)' / sum(Reg4_CSV.Firm_Share(:)), ...
    'Reg_Table',   rmfield(Reg4_CSV, {'Headers', 'N_Rows'}));

% Compute deterministic MD5 digest over data payload (excluding local filesystem paths & auxiliary overlay structs in 4reg mode)
exclude_hash_fields = {'Profile_Dir', 'Parent_Profile_Dir', 'Inheritance_Chain', 'Profile_Dir_Chain', 'Spatial_Mode', 'Energy_Grid_Overlay', ...
    'Local_Government_Overlay', 'PAYE_Schedule_Overlay', 'Educator_Workforce_Overlay', 'Lifecycle_Migration', 'Gender_PType', 'Spatial_5Reg', 'Spatial_4Reg', 'Infrastructure_Baseline', 'Headline_Targets', ...
    'Sankey_Priors', 'Time_Ledger_Baseline', 'Nature_Ledger_Baseline', 'Innovation_Ledger_Baseline', ...
    'Historical_T2009'};
hash_payload = rmfield(DataSpec, exclude_hash_fields);
DataSpec.Digest = compute_struct_md5(hash_payload);
if ~isempty(cache_key) && isvarname(cache_key)
    cache_map.(cache_key) = DataSpec;
end
canon_cache_key = [canonical_id, '_', Spatial_Mode];
if isvarname(canon_cache_key)
    cache_map.(canon_cache_key) = DataSpec;
end

end

%% --- LOCAL HELPERS ---
function igw_root = resolve_igw_root()
igw_root = getappdata(0, 'IGW_ROOT_DIR');
if isempty(igw_root) || exist(fullfile(igw_root, 'profiles'), 'dir') == 0
    here = fileparts(mfilename('fullpath')); % .../src/data
    igw_root = fileparts(fileparts(here));
end
end

function canonical_id = resolve_profile_alias(name_in, profiles_dir)
clean = strtrim(name_in);
if exist(fullfile(profiles_dir, clean, 'profile.yaml'), 'file') == 2
    canonical_id = clean;
    return;
end
% Built-in fast map for legacy Calibration_Anchor names
switch lower(clean)
    case {'dunedin_22', 'dunedin', 'nz_dunedin', 'nz_dunedin1972'}
        canonical_id = 'NZ_Dunedin1972';
        return;
    case {'metrosqueeze_guinz', 'guinz', 'nz_guinz', 'nz_guinz2009'}
        canonical_id = 'NZ_GUiNZ2009';
        return;
    case {'ardern_2017', 'ardern2017', 'nz_ardern2017'}
        canonical_id = 'NZ_Ardern2017';
        return;
end
% Fallback: scan profiles/*/profile.yaml for matching Legacy_Alias or Profile_ID
listing = dir(profiles_dir);
for k = 1:numel(listing)
    if listing(k).isdir && listing(k).name(1) ~= '.'
        yp = fullfile(profiles_dir, listing(k).name, 'profile.yaml');
        if exist(yp, 'file') == 2
            y = Read_IGW_YAML(yp);
            if (isfield(y, 'Legacy_Alias') && strcmpi(y.Legacy_Alias, clean)) || ...
               (isfield(y, 'Profile_ID')   && strcmpi(y.Profile_ID, clean))
                canonical_id = listing(k).name;
                return;
            end
        end
    end
end
canonical_id = clean;
end

function fpath = resolve_profile_file(rel_name, search_dirs)
for k = 1:numel(search_dirs)
    cand = fullfile(search_dirs{k}, rel_name);
    if exist(cand, 'file') == 2
        fpath = cand;
        return;
    end
end
error('IGWelfare:MissingProfileAsset', ...
    'Profile asset "%s" not found in inheritance chain: %s.', ...
    rel_name, strjoin(search_dirs, ' -> '));
end

function out = merge_structs(base_s, over_s)
out = base_s;
fn  = fieldnames(over_s);
for i = 1:numel(fn)
    k = fn{i};
    if isfield(base_s, k) && isstruct(base_s.(k)) && isstruct(over_s.(k)) && numel(over_s.(k)) == 1
        out.(k) = merge_structs(base_s.(k), over_s.(k));
    else
        out.(k) = over_s.(k);
    end
end
end

function val = get_field_def(S, fname, def_val)
if isstruct(S) && isfield(S, fname) && ~isempty(S.(fname))
    val = S.(fname);
else
    val = def_val;
end
end

function validate_dataspec_schema(DS, n_demo)
req_mon = {'Currency_ISO', 'Currency_Symbol', 'Currency_Unit_Billions', 'Base_Year', ...
           'Currency_Base_Scale', 'CE_Monetary_Scale_Nat', 'GDP_Base_Billions'};
req_ins = {'tau_l', 'tau_c', 'tau_k', 'tau_a', 'tau_b', 'p_super', 'p_super_whanau_ref', 's_sub', ...
           'Super_Age_Base', 'Super_Age_SS1', 'Super_Age_SS2', 'Dep_Ratio_Anchor', ...
           'Estate_Exemption', 'Target_NetMig_Rate', 'w_External', 'Q_External', ...
           'Pension_Label', 'Tax_Labor_Label', 'Reform_Brand_Label'};
req_fsc = {'Debt0_PctGDP', 'Debt60_Delta_PctGDP', 'Debt_Curvature', ...
           'Fiscal_Baseline_Label', 'Actuarial_Framework_Label', 'Joiner_Passport_Label'};
req_reg = {'G_ece1_sched', 'G_ece2_sched', 'YouthGrant_sched'};
req_act = {'H_Window_Yrs', 'Attribution_Haircut', 'Real_Cost_Growth', ...
           'Discount_Central', 'Discount_Sensitivity', 'Sav_Multiplier', 'GDP_Wave_Multiplier'};
req_ego = {'Grid_Node_Labels', 'Primary_Hydro_Export_Direction', ...
           'Rural_North_Pop_Split', 'Rural_North_Firm_Split', 'Large_North_Energy_Share', ...
           'HVDC_Cap_S2N_Share', 'HVDC_Cap_N2S_Share', 'HVDC_Loss_Quad', ...
           'DC_Load_Sched_N', 'DC_Load_Sched_S', 'phi_DC_N', 'phi_DC_S'};
req_lgo = {'Local_Tax_Label', 'Local_Mandate_Label', 'Local_Rev_PctGDP_SS0', ...
           'Local_PropTax_Share_Of_tau_a_SS0', 'UAGC_Fixed_Share_SS0', ...
           'Local_HumanCap_Mandate_Share', 'Reactive_BreakFix_Cost_Mult', ...
           'Backlog_SteadyState_Target_Pct', 'Crown_Local_RevShare_Sched', ...
           'Regional_Rates_Intensity_5x1', 'Commercial_Rates_Share_5x1'};
req_pay = {'Schedule_Label', 'Authority_Label', 'Taxable_Labor_Share_GDP', ...
           'Bracket_Thresholds_Curr', 'Bracket_Marginal_Rates', ...
           'Middle_Target_Max_Bracket_Idx', 'Earner_Levy_Rate', ...
           'Earner_Levy_Cap_Curr', 'Benchmark_Incomes_Curr'};

assert_section_complete(DS.Monetary,                 'Monetary',                 req_mon, DS.Profile_ID);
assert_section_complete(DS.Institutions,             'Institutions',             req_ins, DS.Profile_ID);
assert_section_complete(DS.Fiscal_Baseline,          'Fiscal_Baseline',          req_fsc, DS.Profile_ID);
assert_section_complete(DS.Regime_Schedules,         'Regime_Schedules',         req_reg, DS.Profile_ID);
assert_section_complete(DS.Actuarial,                'Actuarial',                req_act, DS.Profile_ID);
assert_section_complete(DS.Energy_Grid_Overlay,      'Energy_Grid_Overlay',      req_ego, DS.Profile_ID);
assert_section_complete(DS.Local_Government_Overlay, 'Local_Government_Overlay', req_lgo, DS.Profile_ID);
assert_section_complete(DS.PAYE_Schedule_Overlay,    'PAYE_Schedule_Overlay',    req_pay, DS.Profile_ID);

eg = DS.Energy_Grid_Overlay;
if ~(eg.Rural_North_Pop_Split > 0.0 && eg.Rural_North_Pop_Split < 1.0) || ...
   ~(eg.Rural_North_Firm_Split > 0.0 && eg.Rural_North_Firm_Split < 1.0) || ...
   ~(eg.Large_North_Energy_Share >= 0.0 && eg.Large_North_Energy_Share <= 1.0)
    error('IGWelfare:InvalidEnergyOverlay', ...
        'Profile "%s" Energy_Grid_Overlay split shares must lie strictly in (0,1) [Large in [0,1]].', DS.Profile_ID);
end
if numel(eg.DC_Load_Sched_N) ~= 3 || numel(eg.DC_Load_Sched_S) ~= 3
    error('IGWelfare:InvalidEnergyOverlay', ...
        'Profile "%s" DC_Load_Sched_N and DC_Load_Sched_S must be 3-element [SS0_2026, Mid_2056, End_2086] schedules.', DS.Profile_ID);
end

lg = DS.Local_Government_Overlay;
if ~(lg.Local_Rev_PctGDP_SS0 > 0.0 && lg.Local_Rev_PctGDP_SS0 < 40.0) || ...
   ~(lg.Local_PropTax_Share_Of_tau_a_SS0 >= 0.0 && lg.Local_PropTax_Share_Of_tau_a_SS0 <= 1.0) || ...
   ~(lg.UAGC_Fixed_Share_SS0 >= 0.0 && lg.UAGC_Fixed_Share_SS0 < 1.0) || ...
   ~(lg.Local_HumanCap_Mandate_Share >= 0.0 && lg.Local_HumanCap_Mandate_Share <= 1.0) || ...
   ~(lg.Reactive_BreakFix_Cost_Mult >= 1.0) || ...
   ~(lg.Backlog_SteadyState_Target_Pct >= 0.0 && lg.Backlog_SteadyState_Target_Pct <= 100.0)
    error('IGWelfare:InvalidLocalGovOverlay', ...
        'Profile "%s" Local_Government_Overlay scalar shares/multipliers out of valid economic bounds.', DS.Profile_ID);
end
if numel(lg.Crown_Local_RevShare_Sched) ~= 3 || any(lg.Crown_Local_RevShare_Sched < 0.0) || any(lg.Crown_Local_RevShare_Sched > 1.0)
    error('IGWelfare:InvalidLocalGovOverlay', ...
        'Profile "%s" Crown_Local_RevShare_Sched must be a 3-element [SS0, SS1, SS2] schedule in [0, 1].', DS.Profile_ID);
end
if numel(lg.Regional_Rates_Intensity_5x1) ~= 5 || any(lg.Regional_Rates_Intensity_5x1 <= 0.0)
    error('IGWelfare:InvalidLocalGovOverlay', ...
        'Profile "%s" Regional_Rates_Intensity_5x1 must be a strictly positive 5-element [Rural_N, Rural_S, Small, Large, Primate] vector.', DS.Profile_ID);
end
if numel(lg.Commercial_Rates_Share_5x1) ~= 5 || any(lg.Commercial_Rates_Share_5x1 <= 0.0) || any(lg.Commercial_Rates_Share_5x1 >= 1.0)
    error('IGWelfare:InvalidLocalGovOverlay', ...
        'Profile "%s" Commercial_Rates_Share_5x1 must be a 5-element commercial/farm share vector strictly in (0, 1).', DS.Profile_ID);
end

py = DS.PAYE_Schedule_Overlay;
b_thr = double(py.Bracket_Thresholds_Curr(:)');
b_rat = double(py.Bracket_Marginal_Rates(:)');
if numel(b_thr) < 2 || numel(b_thr) ~= numel(b_rat) || abs(b_thr(1)) > 1e-9 || any(diff(b_thr) <= 0.0)
    error('IGWelfare:InvalidPAYEOverlay', ...
        'Profile "%s" Bracket_Thresholds_Curr must start at 0, be strictly increasing, and match Bracket_Marginal_Rates length.', DS.Profile_ID);
end
if any(b_rat < 0.0) || any(b_rat >= 0.95) || ~(py.Taxable_Labor_Share_GDP > 0.10 && py.Taxable_Labor_Share_GDP < 0.90)
    error('IGWelfare:InvalidPAYEOverlay', ...
        'Profile "%s" PAYE_Schedule_Overlay marginal rates or Taxable_Labor_Share_GDP out of valid economic bounds.', DS.Profile_ID);
end
m_idx = round(double(py.Middle_Target_Max_Bracket_Idx));
if m_idx < 1 || m_idx > numel(b_thr)
    error('IGWelfare:InvalidPAYEOverlay', ...
        'Profile "%s" Middle_Target_Max_Bracket_Idx (%d) out of bracket range 1..%d.', DS.Profile_ID, m_idx, numel(b_thr));
end

validate_educator_workforce_overlay(DS);
validate_lifecycle_migration_overlay(DS);
validate_gender_ptype_overlay(DS, n_demo);

if isfield(DS, 'Historical_T2009') && isstruct(DS.Historical_T2009) && ~isempty(fieldnames(DS.Historical_T2009))
    validate_historical_t2009_schema(DS);
end
end

function validate_educator_workforce_overlay(DS)
ew = DS.Educator_Workforce_Overlay;
req_top = {'Source_Anchor', 'Observables', 'Structural_Lock'};
assert_section_complete(ew, 'Educator_Workforce_Overlay', req_top, DS.Profile_ID);
if ~isstruct(ew.Observables) || ~isstruct(ew.Structural_Lock)
    error('IGWelfare:InvalidEducatorOverlay', ...
        'Profile "%s" Educator_Workforce_Overlay must contain nested Observables and Structural_Lock structs.', DS.Profile_ID);
end
req_obs = {'Teacher_Rel_Wage_Sched_3x1', 'Baseline_PTR_Stage1', 'Baseline_PTR_Stage2', ...
           'NonWage_Overhead_Share', 'Metro_COL_Stipend_Slope', 'Masters_Qualified_Share_Sched_3x1', ...
           'Educator_Female_Share', 'Educator_Female_Share_ByStage_2x1', 'Voucher_Overhead_Leak_Default'};
req_lck = {'Enable_Educator_Supply_Wedge_Default', 'Housing_Supply_Exponent', ...
           'Spatial_Housing_Ref_Q', 'Spatial_Housing_Floor_Q', 'Ledger_Supply_Deflator_Cap', ...
           'Pedagogy_Daruich_Gain', 'Pedagogy_Phase_Ramp_3x1', ...
           'Elast_Retention_AHC_Wage', 'Elast_Quality_FTE', 'Elast_Quality_Masters'};
assert_section_complete(ew.Observables,     'Educator_Workforce_Overlay.Observables',     req_obs, DS.Profile_ID);
assert_section_complete(ew.Structural_Lock, 'Educator_Workforce_Overlay.Structural_Lock', req_lck, DS.Profile_ID);

ob = ew.Observables;
lk = ew.Structural_Lock;
if numel(ob.Teacher_Rel_Wage_Sched_3x1) ~= 3 || any(ob.Teacher_Rel_Wage_Sched_3x1 <= 0.40) || any(ob.Teacher_Rel_Wage_Sched_3x1 >= 2.50) || ...
   ~(ob.Baseline_PTR_Stage1 > 2.0 && ob.Baseline_PTR_Stage1 < 40.0) || ...
   ~(ob.Baseline_PTR_Stage2 > 2.0 && ob.Baseline_PTR_Stage2 < 40.0) || ...
   ~(ob.NonWage_Overhead_Share >= 0.02 && ob.NonWage_Overhead_Share < 0.55) || ...
   ~(ob.Metro_COL_Stipend_Slope >= 0.0 && ob.Metro_COL_Stipend_Slope <= 0.50) || ...
   numel(ob.Masters_Qualified_Share_Sched_3x1) ~= 3 || any(ob.Masters_Qualified_Share_Sched_3x1 < 0.0) || any(ob.Masters_Qualified_Share_Sched_3x1 > 1.0) || ...
   ~(ob.Educator_Female_Share > 0.0 && ob.Educator_Female_Share < 1.0) || ...
   numel(ob.Educator_Female_Share_ByStage_2x1) ~= 2 || any(ob.Educator_Female_Share_ByStage_2x1 <= 0.0) || any(ob.Educator_Female_Share_ByStage_2x1 >= 1.0) || ...
   ~(ob.Voucher_Overhead_Leak_Default >= 0.0 && ob.Voucher_Overhead_Leak_Default < 0.50)
    error('IGWelfare:InvalidEducatorOverlay', ...
        'Profile "%s" Educator_Workforce_Overlay.Observables values out of valid OECD economic bounds.', DS.Profile_ID);
end
if ~(lk.Housing_Supply_Exponent >= 0.0 && lk.Housing_Supply_Exponent <= 1.0) || ...
   ~(lk.Spatial_Housing_Ref_Q > 0.0 && lk.Spatial_Housing_Floor_Q > 0.0) || ...
   ~(lk.Ledger_Supply_Deflator_Cap >= 1.0) || ...
   numel(lk.Pedagogy_Phase_Ramp_3x1) ~= 3 || ...
   ~(lk.Elast_Retention_AHC_Wage >= 0.0 && lk.Elast_Retention_AHC_Wage <= 1.0) || ...
   ~(lk.Elast_Quality_FTE >= 0.0 && lk.Elast_Quality_FTE <= 1.0) || ...
   ~(lk.Elast_Quality_Masters >= 0.0 && lk.Elast_Quality_Masters <= 1.0)
    error('IGWelfare:InvalidEducatorOverlay', ...
        'Profile "%s" Educator_Workforce_Overlay.Structural_Lock values out of valid structural bounds.', DS.Profile_ID);
end
end

function validate_historical_t2009_schema(DS)
h09 = DS.Historical_T2009;
req_h09 = {'Anchor_Year', 'T0_Reference_Year', 'Cohort_Birth_Year', ...
           'Cohort_Age_In_2009', 'Cohort_Age_In_2026', 'Source_Anchor', ...
           'T2009_Label', 'T2009_Button_Label', 'NetDebt_T0_PctGDP', 'NetDebt_PctGDP', ...
           'TFR_T0_Nat', 'TFR_T2009_Nat', 'TFR_SS0_Observed_Nat', ...
           'Cohort_Births_Thousands_T2009', 'Q_T2009_Vec', 'w_T2009_Vec', ...
           'Reg_Pop_Share_T2009_4', 'Reg_Struggle_Pct_T0_4', 'Reg_Struggle_Pct_T2009_4', ...
           'tau_l_T2009', 'tau_c_T2009', 'tau_k_T2009', 'tau_a_T2009', 'tau_b_T2009', ...
           'tau_b_Statutory_SS0', 'G_ece_T2009', 'K_whanau_T2009_Mult', ...
           'Base_S1_Cushion_T2009', 'Base_S2_ECE_Lift_T2009', 'Hardship_Scale_T2009', ...
           'Psy_Share_T2009', 'Local_OwnRev_T2009_Mult', 'Renewal_Backlog_Pct_T2009', ...
           'Slack_5_T2009', 'Emig_T2009_3', ...
           'P_Unemp_T2009_Row1', 'P_Unemp_T2009_Row2', 'P_Unemp_T2009_Row3', ...
           'P_Stabl_T2009_Row1', 'P_Stabl_T2009_Row2', 'P_Stabl_T2009_Row3', ...
           'Core_Career_T2009', 'Thriving_Career_T2009'};
assert_section_complete(h09, 'Historical_T2009', req_h09, DS.Profile_ID);

if round(double(h09.Anchor_Year)) ~= 2009
    error('IGWelfare:InvalidHistoricalT2009', ...
        'Profile "%s" Historical_T2009.Anchor_Year must equal 2009.', DS.Profile_ID);
end
q4 = double(h09.Q_T2009_Vec(:)');
w4 = double(h09.w_T2009_Vec(:)');
p4 = double(h09.Reg_Pop_Share_T2009_4(:)');
s0 = double(h09.Reg_Struggle_Pct_T0_4(:)');
s9 = double(h09.Reg_Struggle_Pct_T2009_4(:)');
sl = double(h09.Slack_5_T2009(:)');
e3 = double(h09.Emig_T2009_3(:)');
hs = double(h09.Hardship_Scale_T2009(:)');
b1 = double(h09.Base_S1_Cushion_T2009(:)');
if numel(q4) ~= 4 || any(~isfinite(q4)) || any(q4 <= 0.0) || ...
   numel(w4) ~= 4 || any(~isfinite(w4)) || any(w4 <= 0.0) || ...
   numel(p4) ~= 4 || any(p4 <= 0.0) || abs(sum(p4) - 1.0) > 1e-3 || ...
   numel(s0) ~= 4 || any(s0 < 0.0) || any(s0 > 100.0) || ...
   numel(s9) ~= 4 || any(s9 < 0.0) || any(s9 > 100.0)
    error('IGWelfare:InvalidHistoricalT2009', ...
        'Profile "%s" Historical_T2009 4-region vectors out of bounds.', DS.Profile_ID);
end
taxes = double([h09.tau_l_T2009, h09.tau_c_T2009, h09.tau_k_T2009, ...
                h09.tau_a_T2009, h09.tau_b_T2009, h09.tau_b_Statutory_SS0]);
if any(~isfinite(taxes)) || any(taxes < 0.0) || any(taxes >= 0.95)
    error('IGWelfare:InvalidHistoricalT2009', ...
        'Profile "%s" Historical_T2009 tax rates must lie in [0, 0.95).', DS.Profile_ID);
end
if numel(sl) ~= 5 || any(sl <= 0.0) || any(sl > 1.0) || ...
   numel(e3) ~= 3 || any(e3 < 0.0) || any(e3 >= 1.0) || ...
   numel(hs) ~= 2 || any(hs <= 0.0) || any(hs > 2.0) || ...
   numel(b1) ~= 2 || any(b1 < 0.0) || any(b1 >= 1.0) || ...
   ~(h09.Base_S2_ECE_Lift_T2009 >= 0.0 && h09.Base_S2_ECE_Lift_T2009 < 1.0) || ...
   ~(h09.Psy_Share_T2009 > 0.0 && h09.Psy_Share_T2009 < 1.0)
    error('IGWelfare:InvalidHistoricalT2009', ...
        'Profile "%s" Historical_T2009 slack, cushion, or psyche bounds violated.', DS.Profile_ID);
end
rows_3 = {h09.P_Unemp_T2009_Row1, h09.P_Unemp_T2009_Row2, h09.P_Unemp_T2009_Row3, ...
          h09.P_Stabl_T2009_Row1, h09.P_Stabl_T2009_Row2, h09.P_Stabl_T2009_Row3};
if any(cellfun(@numel, rows_3) ~= 3)
    error('IGWelfare:InvalidHistoricalT2009', ...
        'Profile "%s" Historical_T2009 3-state transition rows must each have 3 elements.', DS.Profile_ID);
end
R_6x3 = cell2mat(cellfun(@(x) reshape(double(x), 1, 3), rows_3(:), 'UniformOutput', false));
if any(R_6x3(:) < 0.0) || max(abs(sum(R_6x3, 2) - 1.0)) > 1e-6
    error('IGWelfare:InvalidHistoricalT2009', ...
        'Profile "%s" Historical_T2009 3-state transition matrix rows must be non-negative and sum to 1.0.', DS.Profile_ID);
end
rows_4 = {h09.Core_Career_T2009, h09.Thriving_Career_T2009};
if any(cellfun(@numel, rows_4) ~= 4)
    error('IGWelfare:InvalidHistoricalT2009', ...
        'Profile "%s" Historical_T2009 4-state career rows must each have 4 elements.', DS.Profile_ID);
end
R_2x4 = cell2mat(cellfun(@(x) reshape(double(x), 1, 4), rows_4(:), 'UniformOutput', false));
if any(R_2x4(:) < 0.0) || max(abs(sum(R_2x4, 2) - 1.0)) > 1e-6
    error('IGWelfare:InvalidHistoricalT2009', ...
        'Profile "%s" Historical_T2009 4-state career rows must be non-negative and sum to 1.0.', DS.Profile_ID);
end
end

function validate_lifecycle_migration_overlay(DS)
lm = DS.Lifecycle_Migration;
req_top = {'Source_Anchor', 'Observables', 'Seam_PreParenting', 'Seam_Midlife', ...
           'Seam_EmptyNest', 'Seam_Retirement', 'Structural_Lock'};
assert_section_complete(lm, 'Lifecycle_Migration', req_top, DS.Profile_ID);
if ~isstruct(lm.Observables) || ~isstruct(lm.Structural_Lock)
    error('IGWelfare:InvalidLifecycleMigration', ...
        'Profile "%s" Lifecycle_Migration must contain nested Observables and Structural_Lock structs.', DS.Profile_ID);
end
req_obs = {'Housing_Tx_Cost_Rate', 'Midlife_Seam_Age', 'EmptyNest_Seam_Age', 'Intra_Echelon_Move_Scale', 'Seam_Order'};
req_lck = {'Enable_Lifecycle_Internal_Migration', 'Enable_Launch_Domestic_Mass_Flow', ...
           'Enable_Newcomer_Whanau_Ramp', 'Newcomer_Whanau_Init_Retention', ...
           'Newcomer_Whanau_Rebuild_HalfLife_Yrs', 'Enable_Seam1_QuasiHyperbolic_Bias', ...
           'Seam1_QuasiHyperbolic_Beta', 'Enable_Hazard_Retreat_Migration', ...
           'Hazard_Buyout_Recovery_Share', 'Enable_OE_Return_Migration', ...
           'OE_Savings_Rate_External', 'OE_Rent_Cost_Rate_External', ...
           'OE_Skill_Upgrade_Prob_5Yr', 'OE_Return_Base_Hazard_PreParenting', ...
           'OE_Return_Base_Hazard_Midlife', 'OE_Return_Pecuniary_Cost', ...
           'OE_Return_Home_Attachment', 'OE_Return_ECE_School_Elasticity', ...
           'OE_Return_Logit_Dispersion'};
assert_section_complete(lm.Observables,     'Lifecycle_Migration.Observables',     req_obs, DS.Profile_ID);
assert_section_complete(lm.Structural_Lock, 'Lifecycle_Migration.Structural_Lock', req_lck, DS.Profile_ID);

ob = lm.Observables;
lk = lm.Structural_Lock;
if ~isscalar(ob.Housing_Tx_Cost_Rate) || ~isfinite(ob.Housing_Tx_Cost_Rate) || ...
   ~(ob.Housing_Tx_Cost_Rate >= 0.0 && ob.Housing_Tx_Cost_Rate <= 0.25) || ...
   ~isscalar(ob.Midlife_Seam_Age) || ~isfinite(ob.Midlife_Seam_Age) || ...
   ~(ob.Midlife_Seam_Age >= 32.0 && ob.Midlife_Seam_Age <= 54.0) || ...
   ~isscalar(ob.EmptyNest_Seam_Age) || ~isfinite(ob.EmptyNest_Seam_Age) || ...
   ~(ob.EmptyNest_Seam_Age >= 45.0 && ob.EmptyNest_Seam_Age <= 62.0) || ...
   ~isscalar(ob.Intra_Echelon_Move_Scale) || ~isfinite(ob.Intra_Echelon_Move_Scale) || ...
   ~(ob.Intra_Echelon_Move_Scale >= 0.0 && ob.Intra_Echelon_Move_Scale <= 1.50)
    error('IGWelfare:InvalidLifecycleMigration', ...
        'Profile "%s" Lifecycle_Migration.Observables scalar parameters out of valid economic bounds.', DS.Profile_ID);
end

if ~(iscell(ob.Seam_Order) || isstring(ob.Seam_Order))
    error('IGWelfare:InvalidLifecycleMigration', ...
        'Profile "%s" Lifecycle_Migration.Observables.Seam_Order must be a string list.', DS.Profile_ID);
end
seam_order = cellstr(ob.Seam_Order);
seam_order = seam_order(:)';
canon_seams = {'PreParenting', 'Midlife', 'EmptyNest', 'Retirement'};
if isempty(seam_order) || numel(unique(seam_order)) ~= numel(seam_order) || ...
   ~all(ismember(canon_seams, seam_order)) || ~strcmp(seam_order{end}, 'Retirement')
    error('IGWelfare:InvalidLifecycleMigration', ...
        'Profile "%s" Seam_Order must list unique canonical seams and terminate with Retirement.', DS.Profile_ID);
end

bool_gates = {lk.Enable_Lifecycle_Internal_Migration, lk.Enable_Launch_Domestic_Mass_Flow, ...
              lk.Enable_Newcomer_Whanau_Ramp, lk.Enable_Seam1_QuasiHyperbolic_Bias, ...
              lk.Enable_Hazard_Retreat_Migration, lk.Enable_OE_Return_Migration};
if ~all(cellfun(@is_bool_scalar, bool_gates)) || ...
   ~isscalar(lk.Newcomer_Whanau_Init_Retention) || ~(lk.Newcomer_Whanau_Init_Retention > 0.0 && lk.Newcomer_Whanau_Init_Retention <= 1.0) || ...
   ~isscalar(lk.Newcomer_Whanau_Rebuild_HalfLife_Yrs) || ~(lk.Newcomer_Whanau_Rebuild_HalfLife_Yrs >= 0.5 && lk.Newcomer_Whanau_Rebuild_HalfLife_Yrs <= 50.0) || ...
   ~isscalar(lk.Seam1_QuasiHyperbolic_Beta) || ~(lk.Seam1_QuasiHyperbolic_Beta > 0.10 && lk.Seam1_QuasiHyperbolic_Beta <= 1.0) || ...
   ~isscalar(lk.Hazard_Buyout_Recovery_Share) || ~(lk.Hazard_Buyout_Recovery_Share >= 0.0 && lk.Hazard_Buyout_Recovery_Share <= 1.0) || ...
   ~isscalar(lk.OE_Savings_Rate_External) || ~isfinite(lk.OE_Savings_Rate_External) || ~(lk.OE_Savings_Rate_External >= 0.0 && lk.OE_Savings_Rate_External <= 1.0) || ...
   ~isscalar(lk.OE_Rent_Cost_Rate_External) || ~isfinite(lk.OE_Rent_Cost_Rate_External) || ~(lk.OE_Rent_Cost_Rate_External >= 0.0 && lk.OE_Rent_Cost_Rate_External <= 0.50) || ...
   ~isscalar(lk.OE_Skill_Upgrade_Prob_5Yr) || ~isfinite(lk.OE_Skill_Upgrade_Prob_5Yr) || ~(lk.OE_Skill_Upgrade_Prob_5Yr >= 0.0 && lk.OE_Skill_Upgrade_Prob_5Yr <= 1.0) || ...
   ~isscalar(lk.OE_Return_Base_Hazard_PreParenting) || ~isfinite(lk.OE_Return_Base_Hazard_PreParenting) || ~(lk.OE_Return_Base_Hazard_PreParenting >= 0.0 && lk.OE_Return_Base_Hazard_PreParenting <= 0.95) || ...
   ~isscalar(lk.OE_Return_Base_Hazard_Midlife) || ~isfinite(lk.OE_Return_Base_Hazard_Midlife) || ~(lk.OE_Return_Base_Hazard_Midlife >= 0.0 && lk.OE_Return_Base_Hazard_Midlife <= 0.95) || ...
   ~isscalar(lk.OE_Return_Pecuniary_Cost) || ~isfinite(lk.OE_Return_Pecuniary_Cost) || ~(lk.OE_Return_Pecuniary_Cost >= 0.0 && lk.OE_Return_Pecuniary_Cost <= 2.0) || ...
   ~isscalar(lk.OE_Return_Home_Attachment) || ~isfinite(lk.OE_Return_Home_Attachment) || ~(lk.OE_Return_Home_Attachment >= 0.0 && lk.OE_Return_Home_Attachment <= 5.0) || ...
   ~isscalar(lk.OE_Return_ECE_School_Elasticity) || ~isfinite(lk.OE_Return_ECE_School_Elasticity) || ~(lk.OE_Return_ECE_School_Elasticity >= 0.0 && lk.OE_Return_ECE_School_Elasticity <= 20.0) || ...
   ~isscalar(lk.OE_Return_Logit_Dispersion) || ~isfinite(lk.OE_Return_Logit_Dispersion) || ~(lk.OE_Return_Logit_Dispersion > 0.0 && lk.OE_Return_Logit_Dispersion <= 5.0)
    error('IGWelfare:InvalidLifecycleMigration', ...
        'Profile "%s" Lifecycle_Migration.Structural_Lock gates or bounds invalid.', DS.Profile_ID);
end

req_seam = {'Enabled', 'Anchor_Binding', 'Target_5Yr_Move_Rate', 'Logit_Dispersion', ...
            'Pecuniary_Move_Cost_Row1', 'Pecuniary_Move_Cost_Row2', ...
            'Pecuniary_Move_Cost_Row3', 'Pecuniary_Move_Cost_Row4', ...
            'Disruption_Utility_Row1', 'Disruption_Utility_Row2', ...
            'Disruption_Utility_Row3', 'Disruption_Utility_Row4'};
valid_bindings = {'j_s1_start', 'Midlife_Seam_Age', 'EmptyNest_Seam_Age', 'j_s2_end_plus_1', 'j_child_launch_plus_1', 'Jr', 'Seam_Age_Yrs'};
for s_idx = 1:numel(seam_order)
    sid = seam_order{s_idx};
    s_field = ['Seam_', sid];
    if ~isfield(lm, s_field) || ~isstruct(lm.(s_field))
        error('IGWelfare:IncompleteProfileSchema', ...
            'Profile "%s" missing Lifecycle_Migration.%s struct.', DS.Profile_ID, s_field);
    end
    sm = lm.(s_field);
    assert_section_complete(sm, ['Lifecycle_Migration.', s_field], req_seam, DS.Profile_ID);
    bind_str = strtrim(char(sm.Anchor_Binding));
    if ~is_bool_scalar(sm.Enabled) || ~ismember(bind_str, valid_bindings) || ...
       (strcmp(sid, 'Retirement') && ~strcmp(bind_str, 'Jr')) || ...
       ~(isscalar(sm.Target_5Yr_Move_Rate) && isfinite(sm.Target_5Yr_Move_Rate) && sm.Target_5Yr_Move_Rate > 0.0 && sm.Target_5Yr_Move_Rate < 0.80) || ...
       ~(isscalar(sm.Logit_Dispersion) && isfinite(sm.Logit_Dispersion) && sm.Logit_Dispersion > 0.0 && sm.Logit_Dispersion <= 5.0)
        error('IGWelfare:InvalidLifecycleMigration', ...
            'Profile "%s" Lifecycle_Migration.%s metadata or dispersion out of bounds.', DS.Profile_ID, s_field);
    end
    k_rows = {sm.Pecuniary_Move_Cost_Row1, sm.Pecuniary_Move_Cost_Row2, ...
              sm.Pecuniary_Move_Cost_Row3, sm.Pecuniary_Move_Cost_Row4};
    d_rows = {sm.Disruption_Utility_Row1, sm.Disruption_Utility_Row2, ...
              sm.Disruption_Utility_Row3, sm.Disruption_Utility_Row4};
    if any(cellfun(@numel, k_rows) ~= 4) || any(cellfun(@numel, d_rows) ~= 4)
        error('IGWelfare:InvalidLifecycleMigration', ...
            'Profile "%s" Lifecycle_Migration.%s 4x4 matrix rows must each have 4 elements.', DS.Profile_ID, s_field);
    end
    K4 = cell2mat(cellfun(@(x) reshape(double(x), 1, 4), k_rows(:), 'UniformOutput', false));
    D4 = cell2mat(cellfun(@(x) reshape(double(x), 1, 4), d_rows(:), 'UniformOutput', false));
    if any(~isfinite(K4(:))) || any(K4(:) < 0.0) || max(abs(diag(K4))) > 1e-12 || ...
       any(~isfinite(D4(:))) || any(D4(:) < 0.0) || max(abs(diag(D4))) > 1e-12
        error('IGWelfare:InvalidLifecycleMigration', ...
            'Profile "%s" Lifecycle_Migration.%s 4x4 matrices must be finite, non-negative, and zero on the diagonal.', DS.Profile_ID, s_field);
    end
end
end

function lm_out = assemble_lifecycle_migration_matrices(lm_in, DS)
lm_out = lm_in;
seam_order = cellstr(lm_in.Observables.Seam_Order);
seam_order = seam_order(:)';
lm_out.Seam_Order = seam_order;
lm_out.Seams = struct();
active_ids = {};
ech = DS.Echelon_Idx(:)';
intra_scale = double(lm_in.Observables.Intra_Echelon_Move_Scale);
same_ech_offdiag = (ech(:) == ech(:)') & ~eye(DS.N_reg);

for s_idx = 1:numel(seam_order)
    sid = seam_order{s_idx};
    sm  = lm_in.(['Seam_', sid]);
    K4  = [reshape(double(sm.Pecuniary_Move_Cost_Row1), 1, 4); ...
           reshape(double(sm.Pecuniary_Move_Cost_Row2), 1, 4); ...
           reshape(double(sm.Pecuniary_Move_Cost_Row3), 1, 4); ...
           reshape(double(sm.Pecuniary_Move_Cost_Row4), 1, 4)];
    D4  = [reshape(double(sm.Disruption_Utility_Row1), 1, 4); ...
           reshape(double(sm.Disruption_Utility_Row2), 1, 4); ...
           reshape(double(sm.Disruption_Utility_Row3), 1, 4); ...
           reshape(double(sm.Disruption_Utility_Row4), 1, 4)];
    K4(1:5:16) = 0.0;
    D4(1:5:16) = 0.0;
    K_reg = K4(ech, ech);
    D_reg = D4(ech, ech);
    if any(same_ech_offdiag(:))
        K_reg(same_ech_offdiag) = intra_scale * K4(1, 2);
        D_reg(same_ech_offdiag) = intra_scale * D4(1, 2);
    end
    K_reg(1:(DS.N_reg + 1):end) = 0.0;
    D_reg(1:(DS.N_reg + 1):end) = 0.0;
    is_en = logical(double(sm.Enabled) ~= 0);
    s_entry = struct( ...
        'Seam_ID',                 sid, ...
        'Enabled',                 is_en, ...
        'Anchor_Binding',          strtrim(char(sm.Anchor_Binding)), ...
        'Target_5Yr_Move_Rate',    double(sm.Target_5Yr_Move_Rate), ...
        'Logit_Dispersion',        double(sm.Logit_Dispersion), ...
        'Pecuniary_Move_Cost_4x4', K4, ...
        'Disruption_Utility_4x4',  D4, ...
        'Pecuniary_Move_Cost_Reg', K_reg, ...
        'Disruption_Utility_Reg',  D_reg);
    if isfield(sm, 'Seam_Age_Yrs') && ~isempty(sm.Seam_Age_Yrs)
        s_entry.Seam_Age_Yrs = double(sm.Seam_Age_Yrs);
    end
    lm_out.Seams.(sid) = s_entry;
    if is_en
        active_ids{end + 1} = sid; %#ok<AGROW>
    end
end
lm_out.Active_Internal_Seams = active_ids;
lm_out.Structural_Lock.Enable_Lifecycle_Internal_Migration = logical(double(lm_in.Structural_Lock.Enable_Lifecycle_Internal_Migration) ~= 0);
lm_out.Structural_Lock.Enable_Launch_Domestic_Mass_Flow    = logical(double(lm_in.Structural_Lock.Enable_Launch_Domestic_Mass_Flow) ~= 0);
lm_out.Structural_Lock.Enable_Newcomer_Whanau_Ramp         = logical(double(lm_in.Structural_Lock.Enable_Newcomer_Whanau_Ramp) ~= 0);
lm_out.Structural_Lock.Enable_Seam1_QuasiHyperbolic_Bias   = logical(double(lm_in.Structural_Lock.Enable_Seam1_QuasiHyperbolic_Bias) ~= 0);
lm_out.Structural_Lock.Enable_Hazard_Retreat_Migration     = logical(double(lm_in.Structural_Lock.Enable_Hazard_Retreat_Migration) ~= 0);
lm_out.Structural_Lock.Enable_OE_Return_Migration          = logical(double(lm_in.Structural_Lock.Enable_OE_Return_Migration) ~= 0);
end

function validate_gender_ptype_overlay(DS, n_demo)
gp = DS.Gender_PType;
req_gp = {'Source_Anchor', 'Enable_Gender_PType', 'Gender_Pop_Share_F', 'Gender_Pop_Share_M', ...
          'GE_Predictor_Tol', 'sj_F', 'sj_M', 'eta_age_F', 'eta_age_M', ...
          'omega_ic_mult_F', 'omega_ic_mult_M', 'Weekly_Hours_Endowment', 'Parenting_Care_Max_HrWk', ...
          'DC_Contribution_Rate', 'Retirement_Asset_Gap_Target_Pct', 'Retirement_Asset_Gap_Bounds_2x1', ...
          'Enable_Phase4_Couples_Widowhood', ...
          'Super_Single_To_Couple_Ratio', 'Share_Coupled_At_Jr_F', 'Share_Coupled_At_Jr_M'};
assert_section_complete(gp, 'Gender_PType', req_gp, DS.Profile_ID);

if ~(ischar(gp.Source_Anchor) || isstring(gp.Source_Anchor)) || isempty(strtrim(char(gp.Source_Anchor)))
    error('IGWelfare:InvalidGenderPType', ...
        'Profile "%s" Gender_PType.Source_Anchor must be a non-empty string.', DS.Profile_ID);
end
if ~is_bool_scalar(gp.Enable_Gender_PType) || ~is_bool_scalar(gp.Enable_Phase4_Couples_Widowhood)
    error('IGWelfare:InvalidGenderPType', ...
        'Profile "%s" Gender_PType boolean gates must be logical or 0/1 scalars.', DS.Profile_ID);
end

w_f   = double(gp.Gender_Pop_Share_F);
w_m   = double(gp.Gender_Pop_Share_M);
tol_p = double(gp.GE_Predictor_Tol);
om_f  = double(gp.omega_ic_mult_F);
om_m  = double(gp.omega_ic_mult_M);
rho_w = double(gp.Super_Single_To_Couple_Ratio);
cpl_f = double(gp.Share_Coupled_At_Jr_F);
cpl_m = double(gp.Share_Coupled_At_Jr_M);

if ~isscalar(w_f) || ~isscalar(w_m) || ~isfinite(w_f) || ~isfinite(w_m) || ...
   ~(w_f > 0 && w_f < 1) || ~(w_m > 0 && w_m < 1) || abs((w_f + w_m) - 1) > 1e-12
    error('IGWelfare:InvalidGenderPType', ...
        'Profile "%s" Gender_Pop_Share_F and Gender_Pop_Share_M must lie in (0, 1) and sum to 1.', DS.Profile_ID);
end
if ~isscalar(tol_p) || ~isfinite(tol_p) || ~(tol_p > 0 && tol_p < 1)
    error('IGWelfare:InvalidGenderPType', ...
        'Profile "%s" GE_Predictor_Tol must be finite and lie strictly in (0, 1).', DS.Profile_ID);
end
if ~isscalar(om_f) || ~isscalar(om_m) || ~isfinite(om_f) || ~isfinite(om_m) || ...
   ~(om_f > 0 && om_f < 10) || ~(om_m > 0 && om_m < 10)
    error('IGWelfare:InvalidGenderPType', ...
        'Profile "%s" omega_ic_mult_F and omega_ic_mult_M must be finite and positive.', DS.Profile_ID);
end
wk_hr   = double(gp.Weekly_Hours_Endowment);
care_mx = double(gp.Parenting_Care_Max_HrWk);
dc_rate = double(gp.DC_Contribution_Rate);
gap_tgt = double(gp.Retirement_Asset_Gap_Target_Pct);
gap_bnd = double(gp.Retirement_Asset_Gap_Bounds_2x1(:)');
if ~isscalar(wk_hr) || ~isfinite(wk_hr) || abs(wk_hr - 168) > 1e-12 || ...
   ~isscalar(care_mx) || ~isfinite(care_mx) || ~(care_mx > 0 && care_mx < (wk_hr / 2)) || ...
   ~isscalar(dc_rate) || ~isfinite(dc_rate) || ~(dc_rate > 0 && dc_rate < 1) || ...
   ~isscalar(gap_tgt) || ~isfinite(gap_tgt) || ~(gap_tgt >= 0 && gap_tgt < 100) || ...
   numel(gap_bnd) ~= 2 || any(~isfinite(gap_bnd)) || ~(gap_bnd(1) >= 0 && gap_bnd(1) < gap_bnd(2) && gap_bnd(2) <= 100)
    error('IGWelfare:InvalidGenderPType', ...
        'Profile "%s" Gender_PType 168-hr care or retirement-asset gap benchmark bounds are invalid.', DS.Profile_ID);
end
if ~isscalar(rho_w) || ~isfinite(rho_w) || ~(rho_w > 0 && rho_w <= 1) || ...
   ~isscalar(cpl_f) || ~isfinite(cpl_f) || ~(cpl_f >= 0 && cpl_f <= 1) || ...
   ~isscalar(cpl_m) || ~isfinite(cpl_m) || ~(cpl_m >= 0 && cpl_m <= 1)
    error('IGWelfare:InvalidGenderPType', ...
        'Profile "%s" Wave G5 survivor ratio or age-Jr coupled shares out of bounds.', DS.Profile_ID);
end

sj_f  = double(gp.sj_F(:)');
sj_m  = double(gp.sj_M(:)');
eta_f = double(gp.eta_age_F(:)');
eta_m = double(gp.eta_age_M(:)');
if numel(sj_f) ~= n_demo || numel(sj_m) ~= n_demo || ...
   any(~isfinite(sj_f)) || any(~isfinite(sj_m)) || ...
   any(sj_f(1:end-1) <= 0) || any(sj_f(1:end-1) >= 1) || ...
   any(sj_m(1:end-1) <= 0) || any(sj_m(1:end-1) >= 1) || ...
   abs(sj_f(end)) > 1e-12 || abs(sj_m(end)) > 1e-12
    error('IGWelfare:InvalidGenderPType', ...
        'Profile "%s" sj_F and sj_M must match Demography_CSV length (%d), lie in (0, 1) on non-terminal bins, and terminate at 0.', ...
        DS.Profile_ID, n_demo);
end
if numel(eta_f) ~= n_demo || numel(eta_m) ~= n_demo || ...
   any(~isfinite(eta_f)) || any(~isfinite(eta_m)) || ...
   any(eta_f <= 0) || any(eta_f >= 2) || any(eta_m <= 0) || any(eta_m >= 2)
    error('IGWelfare:InvalidGenderPType', ...
        'Profile "%s" eta_age_F and eta_age_M must match Demography_CSV length (%d) and lie strictly in (0, 2).', ...
        DS.Profile_ID, n_demo);
end
end

function gp_out = normalize_gender_ptype_overlay(gp_in)
gp_out = gp_in;
gp_out.Source_Anchor                   = strtrim(char(gp_in.Source_Anchor));
gp_out.Enable_Gender_PType             = logical(double(gp_in.Enable_Gender_PType) ~= 0);
gp_out.Gender_Pop_Share_F              = double(gp_in.Gender_Pop_Share_F);
gp_out.Gender_Pop_Share_M              = double(gp_in.Gender_Pop_Share_M);
gp_out.GE_Predictor_Tol                = double(gp_in.GE_Predictor_Tol);
gp_out.sj_F                            = double(gp_in.sj_F(:)');
gp_out.sj_M                            = double(gp_in.sj_M(:)');
gp_out.eta_age_F                       = double(gp_in.eta_age_F(:)');
gp_out.eta_age_M                       = double(gp_in.eta_age_M(:)');
gp_out.omega_ic_mult_F                 = double(gp_in.omega_ic_mult_F);
gp_out.omega_ic_mult_M                 = double(gp_in.omega_ic_mult_M);
gp_out.Weekly_Hours_Endowment          = double(gp_in.Weekly_Hours_Endowment);
gp_out.Parenting_Care_Max_HrWk         = double(gp_in.Parenting_Care_Max_HrWk);
gp_out.DC_Contribution_Rate            = double(gp_in.DC_Contribution_Rate);
gp_out.Retirement_Asset_Gap_Target_Pct = double(gp_in.Retirement_Asset_Gap_Target_Pct);
gp_out.Retirement_Asset_Gap_Bounds_2x1 = double(gp_in.Retirement_Asset_Gap_Bounds_2x1(:)');
gp_out.Enable_Phase4_Couples_Widowhood = logical(double(gp_in.Enable_Phase4_Couples_Widowhood) ~= 0);
gp_out.Super_Single_To_Couple_Ratio    = double(gp_in.Super_Single_To_Couple_Ratio);
gp_out.Share_Coupled_At_Jr_F           = double(gp_in.Share_Coupled_At_Jr_F);
gp_out.Share_Coupled_At_Jr_M           = double(gp_in.Share_Coupled_At_Jr_M);
end

function tf = is_bool_scalar(x)
tf = (islogical(x) && isscalar(x)) || (isnumeric(x) && isscalar(x) && isfinite(x) && (x == 0 || x == 1));
end

function assert_section_complete(S, sec_name, req_fields, prof_id)
for k = 1:numel(req_fields)
    fn = req_fields{k};
    if ~isstruct(S) || ~isfield(S, fn) || isempty(S.(fn))
        error('IGWelfare:IncompleteProfileSchema', ...
            'Profile "%s" is incomplete: missing required key %s.%s in profile.yaml (no silent defaults allowed).', ...
            prof_id, sec_name, fn);
    end
end
end

function digest = compute_struct_md5(S)
digest = IGW_MD5_Hex(S);
end
