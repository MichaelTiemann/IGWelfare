function SuiteOut = Run_IGW_Spatial_Suite(SuiteOpts)
%% MASTER RUNNER: COUNTRY-AGNOSTIC SPATIAL INTERGENERATIONAL WELFARE SUITE (REENTRANT FUNCTION)
% File: pipelines/Run_IGW_Spatial_Suite.m
% Regions (N_reg = Params.N_reg): Loaded dynamically from Params.Regions + Params.External_Dest_Label
% Supports arbitrary model period length Params.dt (5-yr, 3-yr, or 2-yr periods).
% Orchestrates the unified 5D Two-Experience-Asset (h, theta_c) VFI Toolkit Mixed-Horizon pipeline:
%   Step 1: Baseline Spatial Steady State (Solve_IGW_Baseline_SteadyState.m)
%   Step 2: Multi-Stage Childhood Counterfactuals (Run_LeeSeshadri_Counterfactuals.m)
%   Step 3: Endogenous Fertility & Bargaining Module (FertilityBargaining_Module.m)
%   Step 4: Canonical 5D Workspace Restore for Downstream Modules (Compact4D Retired)
%   Step 5: Optional SMM Calibration & In-Kind Imputation Check (Calibrate_Profile_Moments.m)
%   Step 6: Spatial Welfare Decomposition (Run_Welfare_Decomposition.m)
%   Step 7: 60-Year Non-Linear Transition Path (Solve_IGW_Transition_Path.m) and other trans path plots (Opportunity Index, Actuarial Continuation Valuation)
%
% Reentrancy & Isolation Contract:
%   - Executes strictly in an isolated function workspace (ZERO clearvars, ZERO clc, ZERO global close all).
%   - Safe to compose inside multi-profile loops, test harnesses, and interactive sessions.
%   - Restores DefaultFigureVisible and IGW_OUTPUT_DIR appdata automatically via onCleanup.

if nargin < 1 || isempty(SuiteOpts)
    SuiteOpts = resolve_legacy_caller_opts();
elseif ischar(SuiteOpts) || isstring(SuiteOpts)
    SuiteOpts = struct('Profile_Name', char(SuiteOpts));
end

suite_timer = tic;
figs_before = findall(0, 'Type', 'figure');
old_vis     = get(0, 'DefaultFigureVisible');
had_app_od  = isappdata(0, 'IGW_OUTPUT_DIR');
old_app_od  = '';
if had_app_od, old_app_od = getappdata(0, 'IGW_OUTPUT_DIR'); end

Headless_Batch = get_suite_opt(SuiteOpts, 'Headless_Batch', false);
if Headless_Batch
    set(0, 'DefaultFigureVisible', 'off');
end
c_suite_guard = onCleanup(@() restore_suite_env(old_vis, had_app_od, old_app_od, figs_before, Headless_Batch));

% Initialize modular IGWelfare paths without wiping caller paths (force_reset = false)
this_suite_dir = fileparts(mfilename('fullpath'));
igw_root_cand  = fileparts(this_suite_dir);
if exist('setup_igw_paths', 'file') ~= 2 && exist(fullfile(igw_root_cand, 'setup_igw_paths.m'), 'file') == 2
    addpath(igw_root_cand);
end
igw_root_dir = setup_igw_paths(false);

%% 0. THREE-LAYER DATA/POLICY CONFIGURATION, CACHING, & OUTPUT DIRECTORY SETUP
Params = get_suite_opt(SuiteOpts, 'Params', struct());
Params.Profile_Name       = get_suite_opt(SuiteOpts, 'Profile_Name',       get_suite_opt(Params, 'Profile_Name', 'NZ_Dunedin1972'));
Params.Rollout_Mode       = get_suite_opt(SuiteOpts, 'Rollout_Mode',       get_suite_opt(Params, 'Rollout_Mode', 'TeKahuiWaka'));
Params.Contingency_Policy = get_suite_opt(SuiteOpts, 'Contingency_Policy', get_suite_opt(Params, 'Contingency_Policy', 'fixed_calendar_2050'));
Params.dt                 = get_suite_opt(SuiteOpts, 'dt',                 get_suite_opt(Params, 'dt', 3));
if isfield(SuiteOpts, 'n_workers') && ~isempty(SuiteOpts.n_workers)
    Params.n_workers = SuiteOpts.n_workers;
end
if isfield(SuiteOpts, 'Enable_Duopoly_Kai') && ~isempty(SuiteOpts.Enable_Duopoly_Kai)
    Params.Enable_Duopoly_Kai = SuiteOpts.Enable_Duopoly_Kai;
end
Enable_SDG_Feedback    = logical(get_suite_opt(SuiteOpts, 'Enable_SDG_Feedback',    get_suite_opt(Params, 'Enable_SDG_Feedback', false)));
SDG_Include_Congestion = logical(get_suite_opt(SuiteOpts, 'SDG_Include_Congestion', get_suite_opt(Params, 'SDG_Include_Congestion', true)));
Enable_Resilience            = logical(get_suite_opt(SuiteOpts, 'Enable_Resilience',            get_suite_opt(Params, 'Enable_Resilience', false)));
Enable_Tier3_Cascades        = logical(get_suite_opt(SuiteOpts, 'Enable_Tier3_Cascades',        get_suite_opt(Params, 'Enable_Tier3_Cascades', true)));
Enable_Bellman_Tail_Feedback = logical(get_suite_opt(SuiteOpts, 'Enable_Bellman_Tail_Feedback', get_suite_opt(Params, 'Enable_Bellman_Tail_Feedback', false)));

Use_Saved_Cache       = logical(get_suite_opt(SuiteOpts, 'Use_Saved_Cache',       true));
Force_Recompute_All   = logical(get_suite_opt(SuiteOpts, 'Force_Recompute_All',   false));
Use_ExpAsset_Pipeline = logical(get_suite_opt(SuiteOpts, 'Use_ExpAsset_Pipeline', true));
Run_SMM_Calibration   = logical(get_suite_opt(SuiteOpts, 'Run_SMM_Calibration',   false));
Run_LeeSeshadri_Exp   = logical(get_suite_opt(SuiteOpts, 'Run_LeeSeshadri_Exp',   true));
Run_Fertility_Module  = logical(get_suite_opt(SuiteOpts, 'Run_Fertility_Module',  true));
Run_Transition_Path   = logical(get_suite_opt(SuiteOpts, 'Run_Transition_Path',   true));
Run_Core_Steps        = logical(get_suite_opt(SuiteOpts, 'Run_Core_Steps',        true));
Export_Tables_Figures = logical(get_suite_opt(SuiteOpts, 'Export_Tables_Figures', true));
Save_Complete_Mat     = logical(get_suite_opt(SuiteOpts, 'Save_Complete_Mat',     true));
Export_To_Caller      = logical(get_suite_opt(SuiteOpts, 'Export_To_Caller',      false));

Active_Phases    = get_suite_opt(SuiteOpts, 'Active_Phases', {'SS0', 'SS1', 'SS2'});
Enable_SS2_Phase = logical(get_suite_opt(SuiteOpts, 'Enable_SS2_Phase', true));

Params = Configure_Model_Params(Params, Params.dt);
sdg_cache_tag = '';
if Enable_SDG_Feedback
    SDGCat_Active                 = Load_SDG_Capability_Catalog(Params.Profile_ID);
    Params.Enable_SDG_Feedback    = true;
    Params.SDG_Include_Congestion = SDG_Include_Congestion;
    Params.SDG_Catalog_Digest     = SDGCat_Active.Digest;
    Params.SDG_VFI_Schema         = 'v2_fixed_sj_annuity';
    sdg_cache_tag                 = '_SDG';
end

%% COMPUTE BACKEND & WORKER POOL PROVISIONING (SINGLE-SOURCE CONTRACT)
req_w = [];
if isfield(Params, 'n_workers'), req_w = Params.n_workers; end
SuiteBackend = Resolve_Compute_Backend(struct('EnsureWorkerPool', true, 'n_workers', req_w));
if SuiteBackend.IsOctave
    Params.n_workers = SuiteBackend.n_workers;
end

OutputDir_Override = get_suite_opt(SuiteOpts, 'OutputDir', '');
if ~isempty(OutputDir_Override)
    OutputDir = char(OutputDir_Override);
else
    OutputDir = fullfile(igw_root_dir, 'output', Params.Profile_ID);
end
if (Export_Tables_Figures || Save_Complete_Mat) && ~exist(OutputDir, 'dir')
    mkdir(OutputDir);
end
setappdata(0, 'IGW_OUTPUT_DIR', OutputDir);

if ~Run_Core_Steps
    SuiteOut = struct('Profile_ID', Params.Profile_ID, 'OutputDir', OutputDir, ...
        'Params', Params, 'Elapsed_Sec', toc(suite_timer), 'DryRun', true);
    if Save_Complete_Mat
        MatPayload = struct('Params', Params, 'Profile_ID', Params.Profile_ID);
        SuiteOut.Complete_Mat_Path = save_atomic_results_mat(OutputDir, MatPayload);
    end
    SuiteOut = maybe_attach_resilience_out(SuiteOut, SuiteOpts, Export_Tables_Figures, ...
        Enable_Resilience, Enable_Tier3_Cascades, Enable_Bellman_Tail_Feedback, suite_timer);
    return;
end

CacheDir = fullfile(igw_root_dir, 'cache', Params.Profile_ID);
Params.Cache_Dir = CacheDir;
if Use_Saved_Cache && ~exist(CacheDir, 'dir')
    mkdir(CacheDir);
end
if Force_Recompute_All && exist(CacheDir, 'dir')
    old_cf = dir(fullfile(CacheDir, '*.mat*'));
    for k_cf = 1:numel(old_cf), delete(fullfile(CacheDir, old_cf(k_cf).name)); end
    fprintf('    [CLEAN STATE] Force_Recompute_All = true: Cleared all cached .mat files in %s\n', CacheDir);
end
Force_Recompute_All = false; % Auto-consume one-shot flag so subsequent/resumed runs never re-wipe cache

fprintf('=========================================================================================\n');

% Three-tier cache validity keys (Get_ModelConfigHash + Validate_CacheConfig):
%   - Cache_CfgHash        (SS0_*)     : Steps 1-4 Baseline SS0 (invariant to Rollout_Mode & Contingency_Policy!)
%   - Cache_ReformCfgHash  (SSReform_*): Step 6 Reform SS1/SS2  (invariant to Contingency_Policy & wave timing!)
%   - Cache_TransCfgHash   (Trans_*)   : Step 7+ Transition/VaR (hashes full 3-layer stack)
Cache_CfgHash       = '';
Cache_ReformCfgHash = '';
Cache_TransCfgHash  = '';
if Use_Saved_Cache
    Cache_CfgHash       = regexp(Get_ModelConfigHash('SS0_RunAll_Params',      Params, [], [], [], []), '[0-9a-f]{32}(?=\.mat$)', 'match', 'once');
    Cache_ReformCfgHash = regexp(Get_ModelConfigHash('SSReform_RunAll_Params', Params, [], [], [], []), '[0-9a-f]{32}(?=\.mat$)', 'match', 'once');
    Cache_TransCfgHash  = regexp(Get_ModelConfigHash('Trans_RunAll_Params',    Params, [], [], [], []), '[0-9a-f]{32}(?=\.mat$)', 'match', 'once');
end

reg_summary_parts = arrayfun(@(i) sprintf('%s (%.1f%%)', Params.Regions{i}, 100*Params.Pop_Weights_4(i)), ...
    1:Params.N_reg, 'UniformOutput', false);
fprintf('=========================================================================================\n');
fprintf('  STARTING INTERGENERATIONAL WELFARE SUITE [%s | %s | %s]\n', ...
    Params.Profile_ID, Params.Rollout_Mode, Params.Contingency_Policy_ID);
fprintf('  Regions: %s + %s\n', strjoin(reg_summary_parts, ' | '), Params.External_Dest_Label);
fprintf('  Time Grid: dt = %d yrs | Horizon J = %d (Ages 20-99) | Retirement Jr = %d (Age %.0f)\n', ...
    Params.dt, Params.J, Params.Jr, Params.Super_Age_Base);
fprintf('=========================================================================================\n');

if SuiteBackend.UseGPU
    fprintf('Compute Backend: %s (%s | Available Memory: %.2f GB)\n\n', ...
        SuiteBackend.Mode, SuiteBackend.DeviceName, SuiteBackend.MemoryGB);
else
    fprintf('Compute Backend: %s (%s)\n\n', SuiteBackend.Mode, SuiteBackend.DeviceName);
end

%% STEP 1: SOLVE BASELINE SPATIAL STEADY STATE (SS0) & LIFECYCLE EXPERIENCE ASSET
fprintf('>>> [STEP 1/7] Solving Baseline Spatial Steady State (Solve_IGW_Baseline_SteadyState.m)...\n');
step1_timer = tic;
Cache_Step1 = fullfile(CacheDir, sprintf('Cache_Step1_Baseline5D_dt%d_nz%d.mat', Params.dt, Params.n_z_pts));

if Use_Saved_Cache && ~Force_Recompute_All && exist(Cache_Step1, 'file') && Validate_CacheConfig(Cache_Step1, Cache_CfgHash)
    fprintf('    [CACHE HIT] Loading Step 1 Baseline 5D Steady State from %s...\n', Cache_Step1);
    load(Cache_Step1);
else
    run(which('Solve_IGW_Baseline_SteadyState.m'));
    IGW_Save_Cache(Cache_Step1, 'Regions', 'N_reg', 'Names_i', 'N_j', 'PTypeDistParamNames', ...
        'AgeWeightsParamNames', 'DiscountFactorParamNames', 'Reg_HH_Shares', 'Reg_Firm_Shares', ...
        'Reg_Pop_Shares', 'Params', 'V', 'Policy', 'StationaryDist', 'jequaloneDist', ...
        'n_d', 'n_a', 'n_z', 'd_grid', 'a_grid', 'z_grid', 'pi_z', 'ReturnFn', ...
        'vfoptions', 'simoptions', 'IG_Diagnostics', 'Cache_CfgHash');
    fprintf('    [CACHE SAVED] Saved Step 1 checkpoint to %s\n', Cache_Step1);
end

% Ensure Regional Extended Whanau Network K_whanau(k) and Section 7 structs are synchronized with Single Source of Truth:
Params = Configure_Model_Params(Params, Params.dt);
if Enable_SDG_Feedback
    Params.Enable_SDG_Feedback    = true;
    Params.SDG_Include_Congestion = SDG_Include_Congestion;
    Params.SDG_Catalog_Digest     = SDGCat_Active.Digest;
    Params.SDG_VFI_Schema         = 'v2_fixed_sj_annuity';
end
super_age_eff   = 20 + (Params.Jr - 1) * Params.dt;
elder_time_mult = exp(-Params.eta_elder_whanau * max(0, super_age_eff - Params.Super_Age_Base));
for r_idx = 1:length(Regions)
    hh_type = ['HH_', Regions{r_idx}];
    elder_home_mult = min(1.15, max(0.50, (Params.p_super / Params.p_super_whanau_ref) * ((Params.Q_reg_base.(hh_type) / Params.Q_reg.(hh_type)) ^ 0.35)));
    Params.K_whanau.(hh_type) = Params.K_whanau_base.(hh_type) * elder_time_mult * elder_home_mult;
end

% Store full 5D Baseline objects ([a, h, theta_c, z, j]) across all 4 regions
N_reg                   = length(Regions);
V_5D_BM                 = V;
Policy_5D_BM            = Policy;
StationaryDist_5D_BM    = StationaryDist;
jequaloneDist_5D_BM     = jequaloneDist;
n_d_5D                  = n_d;
n_a_5D                  = n_a;
d_grid_5D               = d_grid;
a_grid_5D               = a_grid;
ReturnFn_5D             = ReturnFn;
vfoptions_5D            = vfoptions;
simoptions_5D           = simoptions;
IG_Diag_5D_BM           = IG_Diagnostics;
fprintf('    Step 1 completed in %.2f seconds.\n\n', toc(step1_timer));

%% STEP 2: MULTI-STAGE CHILDHOOD COUNTERFACTUALS (LEE & SESHADRI 2019 / CUNHA ET AL. 2010)
if Use_ExpAsset_Pipeline && Run_LeeSeshadri_Exp
    fprintf('>>> [STEP 2/7] Running Run_LeeSeshadri_Counterfactuals.m across %d Regions...\n', N_reg);
    step2_timer = tic;
    Cache_Step2   = fullfile(CacheDir, sprintf('Cache_Step2_LeeSeshadri_dt%d%s.mat', Params.dt, sdg_cache_tag));
    hash_step2_in = Cache_CfgHash;
    if Enable_SDG_Feedback, hash_step2_in = Cache_ReformCfgHash; end
    if Use_Saved_Cache && ~Force_Recompute_All && exist(Cache_Step2, 'file') && Validate_CacheConfig(Cache_Step2, hash_step2_in)
        fprintf('    [CACHE HIT] Loading Step 2 Counterfactual Results from %s...\n', Cache_Step2);
        load(Cache_Step2);
        [T_IGE, T_VarExpl, T_Out] = IGW_Restore_Tables(T_IGE, T_VarExpl, T_Out);
        if Export_Tables_Figures
            N_pol_c = size(IGE_LR, 1);
            figE8 = IGW_UI_Style('figure_iso', 'A3_landscape', 'Name', 'Lee & Seshadri 4-Region Counterfactuals');
            tiledlayout(2, 2, 'TileSpacing', 'loose', 'Padding', 'compact');
            CleanLabels_c  = {'BM Baseline'; 'P0 Early (0-5)'; 'P1/P2 Late (6-17)'; 'BN Front-Load'; 'P0 + Grant E'};
            ActiveLabels_c = CleanLabels_c(1:N_pol_c);
            [x_all_c, x_sub_c] = IGW_UI_Style('bar_x', ActiveLabels_c);
            ax1_c = nexttile; b_ige_c = bar(x_all_c, IGE_LR, 'grouped');
            ylim([0, max(0.62, max(IGE_LR(:)) * 1.25)]); ylabel('Long-Run IGE');
            title({'A. Intergenerational Elasticity of Earnings', '(IGE\_LR)'}, 'FontSize', 10.5);
            IGW_UI_Style('bar_xticks', ax1_c, ActiveLabels_c); grid on;
            lgd_c = legend(b_ige_c, Regions, 'Orientation', 'horizontal', 'Location', 'northoutside');
            IGW_UI_Style('dock_north', lgd_c);
            ax2_c = nexttile; bar(x_all_c, VarExpl_LFE, 'grouped');
            ylim([0, max(88, max(VarExpl_LFE(:)) * 1.20)]); ylabel('Variance Explained (%)');
            title({'B. Lifetime Earnings Variance Explained', 'by Parents at Age 30-35'}, 'FontSize', 10.5);
            IGW_UI_Style('bar_xticks', ax2_c, ActiveLabels_c); grid on;
            ax3_c = nexttile; bar(x_sub_c, Ebar_LR(2:end, :), 'grouped');
            ylim([min(0, min(Ebar_LR(:)) * 1.2), max(9.0, max(Ebar_LR(:)) * 1.22)]); ylabel('\Delta Lifetime Earnings (%)');
            title({'C. Long-Run Average Lifetime Earnings Gain', '(Ebar\_LR %)'}, 'FontSize', 10.5);
            IGW_UI_Style('bar_xticks', ax3_c, ActiveLabels_c(2:end)); grid on;
            ax4_c = nexttile; bar(x_sub_c, CE_LR(2:end, :), 'grouped');
            ylim([min(0, min(CE_LR(:)) * 1.2), max(8.0, max(CE_LR(:)) * 1.22)]); ylabel('Consumption Equivalent CE\_LR (%)');
            title({'D. Long-Run Newborn Welfare Gain', '(CE\_LR %)'}, 'FontSize', 10.5);
            IGW_UI_Style('bar_xticks', ax4_c, ActiveLabels_c(2:end)); grid on;
            IGW_UI_Style('export_png', figE8, fullfile(OutputDir, 'FigE8_LeeSeshadri_4Region_Counterfactuals.png'), 300);
            if strcmpi(IGW_UI_Style('headless_vis'), 'off') && ishandle(figE8), close(figE8); end
        end
    else
        run(which('Run_LeeSeshadri_Counterfactuals.m'));
        old_warn = warning('query', 'all');
        warning('off', 'all');
        ss0_h2_keep = Cache_CfgHash; Cache_CfgHash = hash_step2_in;
        IGW_Save_Cache(Cache_Step2, 'T_IGE', 'T_VarExpl', 'T_Out', 'IGE_SR', 'IGE_LR', ...
            'VarExpl_h1', 'VarExpl_LFE', 'VarLogE', 'Ebar_SR', 'Ebar_LR', 'CE_LR', 'PolicyNames', 'Cache_CfgHash');
        Cache_CfgHash = ss0_h2_keep;
        warning(old_warn);
        fprintf('    [CACHE SAVED] Saved Step 2 checkpoint to %s\n', Cache_Step2);
    end
    fprintf('    Step 2 completed in %.2f seconds.\n\n', toc(step2_timer));
end

%% STEP 3: ENDOGENOUS FERTILITY, BARGAINING & DIFFERENTIAL FERTILITY MODULE
if Use_ExpAsset_Pipeline && Run_Fertility_Module && exist('FertilityBargaining_Module.m', 'file')
    fprintf('>>> [STEP 3/7] Running FertilityBargaining_Module.m across 4 Regions...\n');
    step3_timer = tic;
    Cache_Step3   = fullfile(CacheDir, sprintf('Cache_Step3_Fertility_dt%d%s.mat', Params.dt, sdg_cache_tag));
    hash_step3_in = Cache_CfgHash;
    if Enable_SDG_Feedback, hash_step3_in = Cache_ReformCfgHash; end
    if Use_Saved_Cache && ~Force_Recompute_All && exist(Cache_Step3, 'file') && Validate_CacheConfig(Cache_Step3, hash_step3_in) ...
            && ~isempty(whos('-file', Cache_Step3, 'FertOut'))
        fprintf('    [CACHE HIT] Loading Step 3 Fertility Results from %s...\n', Cache_Step3);
        load(Cache_Step3);
        [T_Fert1, T_Fert2, T_UCurve] = IGW_Restore_Tables(T_Fert1, T_Fert2, T_UCurve);
        FertOut.T_Fert1  = T_Fert1;
        FertOut.T_Fert2  = T_Fert2;
        FertOut.T_UCurve = T_UCurve;
        Params.tau_l_SS2_req_pct = FertOut.tau_l_SS2_req_pct;
        Params.tau_l_delta_SS2   = FertOut.tau_l_delta_SS2;
    else
        V                    = V_5D_BM;
        Policy               = Policy_5D_BM;
        StationaryDist       = StationaryDist_5D_BM;
        jequaloneDist        = jequaloneDist_5D_BM;
        Defer_Fertility_Plot = true; % Defer Panel D CE% anchoring & PNG/CSV export until Step 6 solves T1
        run(which('FertilityBargaining_Module.m'));
        Defer_Fertility_Plot = false;
        old_warn = warning('query', 'all');
        warning('off', 'all');
        ss0_h3_keep = Cache_CfgHash; Cache_CfgHash = hash_step3_in;
        IGW_Save_Cache(Cache_Step3, 'FertOut', 'T_Fert1', 'T_Fert2', 'T_UCurve', 'TFR_mat', 'DiffFert_mat', ...
            'Struggling_mat', 'DepRatio_vec', 'ReqTax_vec', 'Cache_CfgHash');
        Cache_CfgHash = ss0_h3_keep;
        warning(old_warn);
        fprintf('    [CACHE SAVED] Saved Step 3 checkpoint to %s\n', Cache_Step3);
    end
    fprintf('    Step 3 completed in %.2f seconds.\n\n', toc(step3_timer));
end

%% STEP 4: RESTORE CANONICAL 5D WORKSPACE FOR DECOMPOSITION & TRANSITION (COMPACT4D RETIRED)
fprintf('>>> [STEP 4/7] Restoring Canonical 5D Experience-Asset State Space across %d Regions...\n\n', N_reg);
V              = V_5D_BM;
Policy         = Policy_5D_BM;
StationaryDist = StationaryDist_5D_BM;
jequaloneDist  = jequaloneDist_5D_BM;
n_d            = n_d_5D;
n_a            = n_a_5D;
d_grid         = d_grid_5D;
a_grid         = a_grid_5D;
ReturnFn       = ReturnFn_5D;
vfoptions      = vfoptions_5D;
simoptions     = simoptions_5D;
IG_Diagnostics = IG_Diag_5D_BM;
Params.G_ece   = Params.G_ece_stage1;

%% STEP 5: OPTIONAL SMM CALIBRATION & FERRIERE ET AL. IMPUTATION WEIGHTS
if Run_SMM_Calibration
    fprintf('>>> [STEP 5/7] Running Calibrate_Profile_Moments.m...\n');
    step5_timer = tic;
    run(which('Calibrate_Profile_Moments.m'));
    Params = Params_Calibrated;
    fprintf('    Step 5 completed in %.2f seconds.\n\n', toc(step5_timer));
else
    fprintf('>>> [STEP 5/7] Skipping SMM Re-Calibration.\n\n');
end

%% STEP 6: SPATIAL POLICY REFORM STEADY STATE (SS1) & WELFARE DECOMPOSITION TABLES
if true
    fprintf('>>> [STEP 6/7] Running Run_Welfare_Decomposition.m...\n');
    step6_timer = tic;
    Cache_Step6 = fullfile(CacheDir, sprintf('Cache_Step6_Decomposition5D_%s_dt%d%s.mat', Params.Rollout_Mode, Params.dt, sdg_cache_tag));
    if Use_Saved_Cache && ~Force_Recompute_All && exist(Cache_Step6, 'file') && Validate_CacheConfig(Cache_Step6, Cache_ReformCfgHash)
        fprintf('    [CACHE HIT] Loading Step 6 Welfare Decomposition from %s...\n', Cache_Step6);
        load(Cache_Step6);
        Cache_CfgHash = regexp(Get_ModelConfigHash('SS0_RunAll_Params', Params, [], [], [], []), '[0-9a-f]{32}(?=\.mat$)', 'match', 'once');
        [T1, T2, T3, WelfareResults] = IGW_Restore_Tables(T1, T2, T3, WelfareResults);
    else
        run(which('Run_Welfare_Decomposition.m'));
        ss0_hash_keep = Cache_CfgHash;
        Cache_CfgHash = Cache_ReformCfgHash;
        vars_step6 = {'T1', 'T2', 'T3', 'CE_Stage', 'CE_Quint', 'CE_Ten', ...
            'V_SS1', 'Policy_SS1', 'StatDist_SS1', 'jDist_SS1', 'Params_SS1', 'IG_Diag_SS1', ...
            'Phases', 'WelfareResults', 'Reform_Phase_Specs', 'Active_Phases', 'Cache_CfgHash'};
        if exist('V_SS2', 'var')
            vars_step6 = [vars_step6, {'V_SS2', 'Policy_SS2', 'StatDist_SS2', 'jDist_SS2', 'Params_SS2', 'IG_Diag_SS2'}];
        end
        old_warn = warning('query', 'all');
        warning('off', 'all');
        IGW_Save_Cache(Cache_Step6, vars_step6{:});
        Cache_CfgHash = ss0_hash_keep;
        warning(old_warn);
        fprintf('    [CACHE SAVED] Saved Step 6 checkpoint to %s\n', Cache_Step6);
    end
    fprintf('    Step 6 completed in %.2f seconds.\n\n', toc(step6_timer));
end

%% STEP 7: 60-YEAR SPATIAL + EXTERNAL TRANSITION PATH
if Run_Transition_Path
    fprintf('>>> [STEP 7/7] Running Solve_IGW_Transition_Path.m (%d-Year Transition, %d Steps)...\n', ...
        Params.T_trans_years, Params.T_trans);
    step7_timer = tic;
    run(which('Solve_IGW_Transition_Path.m'));
    fprintf('    Step 7 completed in %.2f seconds.\n\n', toc(step7_timer));
end

%% STEP 7B: 4-PANEL & 2-PANEL FERTILITY/SUPER SOLVENCY + 7-FACTOR SS2 STACKED ATTRIBUTION PLOTS
if exist('FertOut', 'var') && isstruct(FertOut)
    reanchor_opts = struct('ReanchorFrom', FertOut, 'Reg_HH_Shares', Reg_HH_Shares);
    if exist('T1', 'var') && istable(T1)
        reanchor_opts.T1 = T1;
    end
    FertOut       = Compute_FiscalSolvency_And_Fertility(Params, [], [], [], [], reanchor_opts);
    CE_UCurve_SS2 = FertOut.CE_UCurve_SS2;
    T_UCurve      = FertOut.T_UCurve;
    figFert       = Plot_FertilityBargaining(FertOut, Params, ...
        struct('Export_Tables_Figures', Export_Tables_Figures, 'OutputDir', OutputDir));
end

Target_Plot_Regions = [{'National'}, fliplr(Regions), {'Urban'}];
if ~exist('Params_SS0', 'var') && exist('Params', 'var'), Params_SS0 = Params; end
Params.Profile_Name           = Params.Profile_ID;
Params_SS0.Profile_Name       = Params.Profile_ID;
Params_SS0.Profile_ID         = Params.Profile_ID;
Params_SS0.Calibration_Anchor = Params.Calibration_Anchor;

if exist('Plot_Fertility_SuperSolvency_2Panel.m', 'file')
    fprintf('>>> [STEP 7B] Generating 2-Panel Fertility & NZ Super Solvency Plots (Age 65 vs 67/70)...\n');
    if ~exist('T_Fert1', 'var')
        if exist('Table7_TFR', 'var'), T_Fert1 = Table7_TFR; else, T_Fert1 = []; end
    end
    if ~exist('T_Fert2', 'var')
        if exist('Table8_Super', 'var'), T_Fert2 = Table8_Super; else, T_Fert2 = []; end
    end
    Out_FertPlot = Plot_Fertility_SuperSolvency_2Panel(Params_SS0, T_Fert1, T_Fert2);
end

%% GENERATE 10-TIER EARN + OWN WEALTH BRACKET PAIN & CELEBRATION FIGURE
if ~exist('Params_SS0', 'var') && exist('Params', 'var')
    Params_SS0 = Params;
elseif ~exist('Params_SS0', 'var')
    Params_SS0 = struct('Calibration_Anchor', 'Dunedin_22');
end
Out_WealthBrackets = Plot_WealthBracket_GiveAndGain(Params_SS0);

% Plot Pre-Employment opportunity index
% Decomposes the pre-employment youth cohort across 4 Regions (Status Quo SS0 vs Reform SS1) into:
%   1. Stay in NZ & Attain >= Parents by Age 30 (%)
%   2. Leave NZ (Australia/OECD) & Attain >= Parents by Age 30 (%)
%   3. Stay in NZ & Do Worse Than Parents by Age 30 (%)
%   4. Leave NZ & Do Worse Than Parents by Age 30 (%) [Residual]
% Calibrates Abroad leaver outcomes using OECD / Trans-Tasman opportunity data:
%   - Real PPP wage premium in Australia/OECD at age 30: +32% (dlog_w_Abr = +0.278)
%   - Positive skill selection + deeper metro job ladders -> ~81% conditional upward attainment.
run(which('Plot_PreEmployment_OpportunityIndex.m'));

% 1. Active Profile Actuarial Continuation Valuation (Primate Metro & National):
Out_Primate_Active  = Plot_ActuarialContinuationValuation([], Params, Params.Primate_Region_ID);
Out_National_Active = Plot_ActuarialContinuationValuation([], Params, 'National');

% 2. Cross-Cohort Sensitivity Comparison (routed cleanly to sibling NZ_GUiNZ2009 dir, restoring OutputDir after):
if strcmpi(Params.Profile_ID, 'NZ_Dunedin1972')
    alt_dir = fullfile(fileparts(OutputDir), 'NZ_GUiNZ2009');
    if ~exist(alt_dir, 'dir'), mkdir(alt_dir); end
    setappdata(0, 'IGW_OUTPUT_DIR', alt_dir);
    alt_prof = struct('Profile_Name', 'NZ_GUiNZ2009');
    Out_Primate_GUiNZ  = Plot_ActuarialContinuationValuation([], alt_prof, Params.Primate_Region_ID);
    Out_National_GUiNZ = Plot_ActuarialContinuationValuation([], alt_prof, 'National');
    setappdata(0, 'IGW_OUTPUT_DIR', OutputDir);
end

DS_active = Load_Empirical_Profile(Params.Profile_ID);
Params.Profile_Name  = Params.Profile_ID;
Params.Super_Age_SS2 = DS_active.Institutions.Super_Age_SS2;
t1_pass = [];  if exist('T1', 'var'), t1_pass = T1; end
rps_pass = []; if exist('Reform_Phase_Specs', 'var'), rps_pass = Reform_Phase_Specs; end
Out_National_Counterfactuals = Plot_Counterfactuals_And_MirrorInvestments(Params, t1_pass, rps_pass);

%% 8. EXPORT ALL 4-REGION + ABROAD TABLES (.CSV), FIGURES (.PNG/.FIG), AND WORKSPACE (.MAT)
if Export_Tables_Figures
    fprintf('=========================================================================================\n');
    fprintf('  EXPORTING 4-REGION + ABROAD TABLES & FIGURES TO: %s\n', OutputDir);
    fprintf('=========================================================================================\n');
    if exist('T1', 'var')
        writetable(T1, fullfile(OutputDir, 'Table1_4Region_Daruich_LeeSeshadri_Decomposition.csv'), 'WriteRowNames', true);
    end
    if exist('TransOut', 'var') && isstruct(TransOut) && isfield(TransOut, 'T_SDG_Path') && istable(TransOut.T_SDG_Path)
        writetable(TransOut.T_SDG_Path, fullfile(OutputDir, sprintf('Table_SDG_Transition_BODE3_%s.csv', Params.Profile_ID)));
    end
    if Enable_SDG_Feedback
        SDG_Rep_Suite = Build_SDG_Dual_Ledger_Report(Params);
        writetable(SDG_Rep_Suite.T_Treasury_Mirage_Bridge,    fullfile(OutputDir, sprintf('Table_SDG_Treasury_Mirage_Bridge_%s.csv', Params.Profile_ID)));
        writetable(SDG_Rep_Suite.T_LSE_DrezeStern_BlindSpots, fullfile(OutputDir, sprintf('Table_SDG_DrezeStern_BlindSpots_%s.csv', Params.Profile_ID)));
        writetable(SDG_Rep_Suite.T_LSE_Policy_Shadow_Pullback,fullfile(OutputDir, sprintf('Table_SDG_Policy_Shadow_Pullback_%s.csv', Params.Profile_ID)));
        writetable(SDG_Rep_Suite.T_Topkis_Supermodular_Pairs, fullfile(OutputDir, sprintf('Table_SDG_Topkis_Supermodular_Pairs_%s.csv', Params.Profile_ID)));
        writetable(SDG_Rep_Suite.T_Topkis_Congestion_Pairs,   fullfile(OutputDir, sprintf('Table_SDG_Topkis_Congestion_Pairs_%s.csv', Params.Profile_ID)));
    end
    if exist('T2', 'var')
        writetable(T2, fullfile(OutputDir, 'Table2_4Region_LabroussePerdereau_SpatialQuintiles.csv'), 'WriteRowNames', true);
    end
    if exist('T3', 'var')
        writetable(T3, fullfile(OutputDir, 'Table3_4Region_Kiyotaki_TenureGenerationalCleavage.csv'), 'WriteRowNames', true);
    end
    if exist('IG_Diag_5D_BM', 'var') && isfield(IG_Diag_5D_BM, 'MigrationMatrix_4x5')
        Pi_4x5       = 100 * IG_Diag_5D_BM.MigrationMatrix_4x5;
        Struggle_vec = 100 * cellfun(@(r) IG_Diag_5D_BM.StrugglingShare.(r), Regions(:));
        Beq_vec      = cellfun(@(r) IG_Diag_5D_BM.MeanBequest.(r), Regions(:));
        to_reg_cols  = cellfun(@(r) ['To_', r, '_Pct'], Regions, 'UniformOutput', false);
        ext_col_name = ['Emig_', Params.External_Dest_Label, '_Pct'];
        T3B = array2table([Pi_4x5, Struggle_vec, Beq_vec], 'RowNames', Regions, ...
            'VariableNames', [to_reg_cols, {ext_col_name, 'Struggling_Cohort_Pct', 'Mean_Net_Bequest'}]);
        writetable(T3B, fullfile(OutputDir, 'Table3B_4Region_Abroad_SteadyState_Summary.csv'), 'WriteRowNames', true);
    end
    if exist('T_IGE', 'var')
        writetable(T_IGE,     fullfile(OutputDir, 'Table4_4Region_LeeSeshadri_IGE.csv'), 'WriteRowNames', true);
        writetable(T_Out,     fullfile(OutputDir, 'Table5_4Region_LeeSeshadri_Output_Welfare.csv'), 'WriteRowNames', true);
        writetable(T_VarExpl, fullfile(OutputDir, 'Table6_4Region_LeeSeshadri_Table12_VarianceExplained.csv'), 'WriteRowNames', true);
    end
    if exist('T_Fert1', 'var')
        writetable(T_Fert1, fullfile(OutputDir, 'Table7_4Region_Fertility_Bargaining_TFR.csv'), 'WriteRowNames', true);
        writetable(T_Fert2, fullfile(OutputDir, 'Table8_4Region_Fertility_Struggling_NZSuperTax.csv'), 'WriteRowNames', true);
    end
    if exist('T_CohortWelfare', 'var')
        writetable(T_CohortWelfare, fullfile(OutputDir, 'Table_Trans1_Daruich_Cohort_Welfare_4Region.csv'));
    end
    if exist('T_PopShares', 'var')
        writetable(T_PopShares, fullfile(OutputDir, 'Table9_4Region_Dynamic_Population_Shares.csv'));
    end
    if exist('Emig_path', 'var') && exist('Years_grid', 'var')
        emig_reg_cols = cellfun(@(r) ['Emig_', r, '_Pct'], Regions, 'UniformOutput', false);
        nat_emig_col  = ['Nat_Emig_', Params.External_Dest_Label, '_Pct'];
        T_BrainDrain  = array2table([Years_grid, Emig_path, Nat_Emig_path, Cohesion_St], ...
            'VariableNames', [{'Year'}, emig_reg_cols, {nat_emig_col, 'Social_Cohesion_Index_St'}]);
        writetable(T_BrainDrain, fullfile(OutputDir, 'Table10_4Region_Abroad_BrainDrain_Cohesion.csv'));
    end
    if Save_Complete_Mat
        % Save ONLY pure data arrays/tables/structs (NEVER live Figure handles or duplicate _5D_BM tensors):
        keep_vars = {'Params', 'Params_SS0', 'Params_SS1', 'Params_SS2', 'Regions', 'N_reg', ...
            'Reg_HH_Shares', 'Reg_Firm_Shares', 'Reg_Pop_Shares', ...
            'n_d', 'n_a', 'n_z', 'd_grid', 'a_grid', 'z_grid', 'pi_z', ...
            'V', 'V_SS1', 'V_SS2', 'Policy', 'Policy_SS1', 'Policy_SS2', ...
            'StationaryDist', 'StatDist_SS1', 'StatDist_SS2', 'jequaloneDist', 'jDist_SS1', 'jDist_SS2', ...
            'Phases', 'Active_Phases', 'Reform_Phase_Specs', 'IG_Diagnostics', 'IG_Diag_5D_BM', ...
            'IG_Diag_SS1', 'IG_Diag_SS2', 'WelfareResults', 'FertOut', ...
            'T1', 'T2', 'T3', 'T_IGE', 'T_Out', 'T_VarExpl', 'T_Fert1', 'T_Fert2', 'T_UCurve', ...
            'T_CohortWelfare', 'T_PopShares', 'Years_grid', 'Emig_path', 'Nat_Emig_path', 'Cohesion_St'};
        MatPayload = struct();
        for kv_i = 1:numel(keep_vars)
            vn = keep_vars{kv_i};
            if exist(vn, 'var')
                MatPayload.(vn) = eval(vn);
            end
        end
        save_atomic_results_mat(OutputDir, MatPayload);
    end
end

elapsed_sec = toc(suite_timer);
SuiteOut = struct( ...
    'Profile_ID',  Params.Profile_ID, ...
    'OutputDir',   OutputDir, ...
    'Params',      Params, ...
    'Elapsed_Sec', elapsed_sec);
opt_out_fields = {'T1', 'T2', 'T3', 'T_IGE', 'T_Out', 'T_VarExpl', 'T_Fert1', 'T_Fert2', ...
    'T_UCurve', 'T_CohortWelfare', 'T_PopShares', 'WelfareResults', 'FertOut', ...
    'Phases', 'Reform_Phase_Specs', 'StationaryDist', 'StatDist_SS1', 'StatDist_SS2', ...
    'n_d', 'n_a', 'n_z', 'd_grid', 'a_grid', 'z_grid', 'pi_z'};
for f_i = 1:numel(opt_out_fields)
    fn = opt_out_fields{f_i};
    if exist(fn, 'var')
        SuiteOut.(fn) = eval(fn);
    end
end

SuiteOut = maybe_attach_resilience_out(SuiteOut, SuiteOpts, Export_Tables_Figures, ...
    Enable_Resilience, Enable_Tier3_Cascades, Enable_Bellman_Tail_Feedback, suite_timer);

if Export_To_Caller
    out_fns = fieldnames(SuiteOut);
    for f_i = 1:numel(out_fns)
        assignin('caller', out_fns{f_i}, SuiteOut.(out_fns{f_i}));
    end
end

fprintf('\n=========================================================================================\n');
fprintf('  SPATIAL SUITE EXECUTION COMPLETE [%s]. Total Runtime: %.2f minutes.\n', Params.Profile_ID, elapsed_sec/60);
fprintf('=========================================================================================\n');
end

%% ---- INTERNAL REENTRANCY & ATOMIC CHECKPOINT HELPERS ----
function Opts = resolve_legacy_caller_opts()
Opts = struct();
legacy_keys = {'Force_Recompute_All', 'Use_Saved_Cache', 'Profile_Name', 'Params', 'Enable_SDG_Feedback', 'SDG_Include_Congestion', 'Enable_Resilience', 'Enable_Tier3_Cascades', 'Enable_Bellman_Tail_Feedback'};
for k = 1:numel(legacy_keys)
    lk = legacy_keys{k};
    if evalin('caller', sprintf('exist(''%s'', ''var'')', lk))
        Opts.(lk) = evalin('caller', lk);
    end
end
end

function val = get_suite_opt(S, fn, def_val)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    val = S.(fn);
else
    val = def_val;
end
end

function restore_suite_env(old_vis, had_app_od, old_app_od, figs_before, close_new_figs)
if close_new_figs
    figs_now = findall(0, 'Type', 'figure');
    figs_new = setdiff(figs_now, figs_before);
    if ~isempty(figs_new)
        close(figs_new);
    end
end
if had_app_od
    setappdata(0, 'IGW_OUTPUT_DIR', old_app_od);
elseif isappdata(0, 'IGW_OUTPUT_DIR')
    rmappdata(0, 'IGW_OUTPUT_DIR');
end
set(0, 'DefaultFigureVisible', old_vis);
end

function mat_target = save_atomic_results_mat(OutputDir, MatPayload)
mat_target = fullfile(OutputDir, 'IGW_Spatial_Complete_Results.mat');
mat_tmp    = [tempname, '.mat'];
B_plat     = Resolve_Compute_Backend();
is_oct     = B_plat.IsOctave;

old_warn = warning('query', 'all');
warning('off', 'all');
c_warn = onCleanup(@() warning(old_warn));

% Strip or serialize MATLAB classdef tables when running under GNU Octave so -v7 stays clean:
if is_oct
    fns = fieldnames(MatPayload);
    for i = 1:numel(fns)
        v = MatPayload.(fns{i});
        if isobject(v)
            MatPayload = rmfield(MatPayload, fns{i});
        end
    end
end

for attempt = 1:3
    try
        if exist(mat_tmp, 'file') == 2
            delete(mat_tmp);
        end
        save(mat_tmp, '-struct', 'MatPayload', '-v7');
        if exist(mat_target, 'file') == 2
            delete(mat_target);
        end
        movefile(mat_tmp, mat_target, 'f');
        info_d = dir(mat_target);
        mb_sz  = 0;
        if ~isempty(info_d), mb_sz = info_d(1).bytes / (1024^2); end
        fprintf('  Saved Handle-Free Workspace Checkpoint: %s (%.2f MB)\n', mat_target, mb_sz);
        return;
    catch ME_save
        if exist(mat_tmp, 'file') == 2
            try %#ok<TRYNC>
                delete(mat_tmp);
            end
        end
        if attempt < 3
            pause(0.5 * attempt);
        else
            warning('IGWelfare:MatSaveFailed', ...
                'Could not finalize %s after %d attempts (%s). Continuing.', ...
                mat_target, attempt, ME_save.message);
        end
    end
end
end

function SuiteOut = maybe_attach_resilience_out(SuiteOut, SuiteOpts, Export_Tables_Figures, ...
    Enable_Resilience, Enable_Tier3_Cascades, Enable_Bellman_Tail_Feedback, suite_timer)
if ~Enable_Resilience
    return;
end
P_use = SuiteOut.Params;
def_od = '';
if isfield(SuiteOut, 'OutputDir') && ~isempty(SuiteOut.OutputDir)
    def_od = SuiteOut.OutputDir;
else
    def_od = Resolve_IGW_OutputDir('', P_use.Profile_ID);
end
resil_out_dir = char(get_suite_opt(SuiteOpts, 'OutputDir', def_od));
resil_grid_m  = char(get_suite_opt(SuiteOpts, 'Bellman_Grid_Mode', 'compact'));

L37_Resil = Compute_Resilience_Slack_And_SDG_Ledger(P_use, struct( ...
    'Enable_Resilience',     true, ...
    'Enable_Tier3_Cascades', Enable_Tier3_Cascades, ...
    'Write_CSV',             Export_Tables_Figures, ...
    'OutputDir',             resil_out_dir));
L38_40_Resil = Compute_Shock_Cascade_And_Ratchet_Ledger(P_use, struct( ...
    'Mode',                  'ALL', ...
    'Enable_Resilience',     true, ...
    'Enable_Tier3_Cascades', Enable_Tier3_Cascades, ...
    'Write_CSV',             Export_Tables_Figures, ...
    'OutputDir',             resil_out_dir));
L41_Resil = [];
if Enable_Bellman_Tail_Feedback
    L41_Resil = Eval_Resilience_Bellman_Tail_Check(P_use.Profile_ID, struct( ...
        'Spatial_Mode',                  get_suite_opt(P_use, 'Spatial_Mode', '4reg'), ...
        'Enable_Bellman_Tail_Feedback', true, ...
        'Enable_Tier3_Cascades',        Enable_Tier3_Cascades, ...
        'Grid_Mode',                    resil_grid_m, ...
        'Write_CSV',                    Export_Tables_Figures, ...
        'OutputDir',                    resil_out_dir));
end
fig1_png = '';
fig2_png = '';
if Export_Tables_Figures
    F1_Resil = Plot_Doc1G_Resilience_Slack_And_Frontiers(P_use, struct( ...
        'OutputDir',             resil_out_dir, ...
        'Enable_Tier3_Cascades', Enable_Tier3_Cascades, ...
        'Write_CSV',             false, ...
        'Ledger37',              L37_Resil, ...
        'Ledger38_40',           L38_40_Resil));
    f2_opts = struct( ...
        'OutputDir',             resil_out_dir, ...
        'Enable_Tier3_Cascades', Enable_Tier3_Cascades, ...
        'Bellman_Grid_Mode',     resil_grid_m, ...
        'Write_CSV',             false, ...
        'Ledger38_40',           L38_40_Resil);
    if isstruct(L41_Resil)
        f2_opts.Ledger41 = L41_Resil;
    end
    F2_Resil = Plot_Doc1G_Decadal_Ratchet_And_OptionValue(P_use, f2_opts);
    fig1_png = F1_Resil.FigurePNG;
    fig2_png = F2_Resil.FigurePNG;
    if ~isstruct(L41_Resil)
        L41_Resil = F2_Resil.Ledger41;
    end
end
SuiteOut.ResilienceOut = struct( ...
    'Enable_Resilience',            true, ...
    'Enable_Tier3_Cascades',        Enable_Tier3_Cascades, ...
    'Enable_Bellman_Tail_Feedback', Enable_Bellman_Tail_Feedback, ...
    'OutputDir',                    resil_out_dir, ...
    'Ledger37',                     L37_Resil, ...
    'Ledger38_40',                  L38_40_Resil, ...
    'Ledger41',                     L41_Resil, ...
    'Fig_Slack_Frontiers_PNG',      fig1_png, ...
    'Fig_Ratchet_OptionValue_PNG',  fig2_png);
SuiteOut.Elapsed_Sec = toc(suite_timer);
end
