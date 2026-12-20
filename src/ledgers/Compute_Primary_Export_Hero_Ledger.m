function Out = Compute_Primary_Export_Hero_Ledger(Params, Opts)
%% PURE-ACCOUNTING PRIMARY INDUSTRIES (SECTOR 1) 15-YR EXPORT-DOUBLING HERO LEDGER
% File: src/ledgers/Compute_Primary_Export_Hero_Ledger.m
% Zero-magic-number downstream accounting ledger evaluating the Primary Producer &
% Provincial Hub ("Rural_North", "Rural_South", "Small") perspective across four
% competing export trajectories over Year 0, Year +15, Year +30, and Year +60:
%   P0_SS0_Commodity_Drift             : Status-quo pastoral/forestry drift ('ss0_ltfm')
%   P1_Volume_Rollback_Mirage          : Austerity + deregulation + pine/trunk deferral ('coalition_2024')
%   P2_FarmGate_Electrification_S1_Only: Clean-exergy S1 upgrade alone (Clean=1, Asset=1/2, Ref=0)
%   P3_Primary_Plus_AgTech_S2_Hero     : Full S1 + Provincial S2 Bio/AgTech + Civic Compact ('phase2_civic_doc1e')
%
% Upstream Pure-Accounting Bridges (Zero-ULP Baseline Invariance):
%   1. Compute_5Sector_Exergy_Equilibrium.m            (Closed-Loop Thirlwall SOE, 5reg/4reg)
%   2. Compute_Local_Rates_And_Infra_Dividend_Ledger.m (Synchronized Closed-Loop Council Rates Dividend)
%   3. Compute_Resilience_Slack_And_SDG_Ledger.m       (R1..R6 Slack, Natural Basin S2, & EAD)
%   4. Compute_Thirlwall_Mirror_Overlay.m              (Gross L06 S1-RER Drag vs Fossil Relief & L12 ToT)
%   5. Compute_JobCreation_And_SkillAbsorption_Ledger.m(Provincial Youth Emigration & z_h Job Retention)
%
% Exported Audit Tables (when Opts.Write_CSV = true):
%   output/<Profile_ID>/Table46A_Primary_Export_Doubling_Scorecard_<Profile_ID>.csv
%   output/<Profile_ID>/Table46B_Rural_Regional_Dividend_And_Resilience_<Profile_ID>.csv

if nargin < 2 || isempty(Opts)
    Opts = struct();
end

% Resolve requested spatial mode ('5reg' default for Rural_North / Rural_South hero view):
sp_opt = get_str_opt(Opts, 'Spatial_Mode', '');
if nargin < 1 || isempty(Params)
    Ensure_Workbench_Initialized;
    pid_init = Params.Profile_ID;
    if isempty(sp_opt)
        sp_opt = get_str_opt(Params, 'Spatial_Mode', '5reg');
    end
elseif ischar(Params) || isstring(Params)
    pid_init = char(Params);
    if isempty(sp_opt), sp_opt = '5reg'; end
    Params = struct();
else
    pid_init = get_str_opt(Params, 'Profile_ID', 'NZ_Dunedin1972');
    if isempty(sp_opt)
        sp_opt = get_str_opt(Params, 'Spatial_Mode', '5reg');
    end
end
sp_mode = sp_opt;

% Build side-effect-free Params_Run (requested sp_mode) and Params_4reg (for 4reg-indexed bridges):
need_build = ~isstruct(Params) || ~isfield(Params, 'psi_retire_T') || ~isfield(Params, 'Kahui_ECE_13x5') ...
    || ~isfield(Params, 'Local_Rev_PctGDP_SS0') || ~strcmp(get_str_opt(Params, 'Spatial_Mode', ''), sp_mode);
if need_build
    Params_Run = Configure_TimeGrid_Params(Configure_Model_Params( ...
        struct('dt', 3, 'Profile_ID', pid_init, 'Spatial_Mode', sp_mode)));
else
    Params_Run = Params;
end

if strcmp(sp_mode, '4reg')
    Params_4reg = Params_Run;
else
    Params_4reg = Configure_TimeGrid_Params(Configure_Model_Params( ...
        struct('dt', 3, 'Profile_ID', pid_init, 'Spatial_Mode', '4reg')));
end

enable_ndc = get_bool_opt(Opts, 'Enable_NDC', true);
write_csv  = get_bool_opt(Opts, 'Write_CSV',  false);
verbose_fl = get_bool_opt(Opts, 'Verbose',    false);
out_dir_in = get_str_opt(Opts,  'OutputDir',  '');

DataSpec = Load_Empirical_Profile(Params_Run.Profile_ID, sp_mode);
Topo     = Resolve_Region_Topology(Params_Run);
N_reg    = Topo.N_reg;
Pop_W    = double(Topo.Pop_Shares(:));
Pop_W    = Pop_W / sum(Pop_W);
Pop_W_4  = double(Params_4reg.Pop_Weights_4(:));
Pop_W_4  = Pop_W_4 / sum(Pop_W_4);

%% =========================================================================
%  BLOCK 1: FOUR COMPETING PRIMARY-INDUSTRY EXPORT TRAJECTORIES (CLOSED-LOOP)
%    P0 -> R1 (SS0 Drift)
%    P1 -> R2 (Pine Monoculture / Offshore NDC) & R3 (Deferred Trunk Decay)
%    P2 -> R5 (Clean Exergy S1 Upgrade without Full Taiao / S2 Human Cap)
%    P3 -> R6 (Full S1 + Provincial S2 Bio/AgTech + Taiao/Civic Compact)
%% =========================================================================
base_cl = struct('Enable_NDC', enable_ndc, 'Enable_Thirlwall_Closure', true);

p2_opts = struct( ...
    'Ref_Scale',                0.0, ...
    'Clean_Scale',              1.0, ...
    'Civic_Scale',              0.0, ...
    'Def_Scale',                0.0, ...
    'Asset_Scale',              1.0 / 2.0, ...
    'Aust_Scale',               0.0, ...
    'Enable_NDC',               enable_ndc, ...
    'Enable_Thirlwall_Closure', true);

Hero_Meta = { ...
    'P0_SS0_Commodity_Drift',              'ss0_ltfm',           base_cl, 1; ...
    'P1_Volume_Rollback_Mirage',           'coalition_2024',     base_cl, 2; ...
    'P2_FarmGate_Electrification_S1_Only', 'custom_dials',       p2_opts, 5; ...
    'P3_Primary_Plus_AgTech_S2_Hero',      'phase2_civic_doc1e', base_cl, 6};
nS = size(Hero_Meta, 1);

Eq_Hero = cell(nS, 1);
for s = 1:nS
    Eq_Hero{s} = Compute_5Sector_Exergy_Equilibrium(Params_Run, Hero_Meta{s, 2}, Hero_Meta{s, 3});
end

Years   = Eq_Hero{1}.Years(:);
T_len   = numel(Years);
idx_y15 = 1 + floor((T_len - 1) / 4);
idx_y30 = 1 + floor((T_len - 1) / 2);
idx_y60 = T_len;

%% =========================================================================
%  BLOCK 2: UPSTREAM PURE-ACCOUNTING BRIDGES (SYNCHRONIZED CLOSED-LOOP)
%% =========================================================================
% Pass Exergy_Opts = base_cl and Reform_RegimeCode = 'phase2_civic_doc1e' so municipal debt-service
% and Crown-Local revenue sharing align with the Closed-Loop Thirlwall Hero (P3) vs Rollback/SS0 tracks:
Rates_Out = Compute_Local_Rates_And_Infra_Dividend_Ledger(Params_Run, ...
    struct('Start_Year', Years(1), 'End_Year', Years(end), ...
           'Reform_Launch_Year', Years(1), ...
           'Baseline_RegimeCode', 'ss0_ltfm', ...
           'Reform_RegimeCode',   'phase2_civic_doc1e', ...
           'Exergy_Opts',         base_cl, ...
           'Write_CSV',           false));

Res_Out = Compute_Resilience_Slack_And_SDG_Ledger(Params_Run, ...
    struct('Spatial_Mode', sp_mode, 'Write_CSV', false, 'Verbose', false));

Mirror_Out = Compute_Thirlwall_Mirror_Overlay(Params_4reg, ...
    struct('Enable_NDC', enable_ndc, 'Verbose', false));

Job_Out = Compute_JobCreation_And_SkillAbsorption_Ledger(Params_4reg, ...
    struct('Write_CSV', false));

%% =========================================================================
%  BLOCK 3: EXACT S1 + S2 EXPORT-DOUBLING DECOMPOSITION & TABLE 46A
%% =========================================================================
X_Tot_TxS      = zeros(T_len, nS);
X_ExDC_TxS     = zeros(T_len, nS);
X_S1_TxS       = zeros(T_len, nS);
X_S2_ExDC_TxS  = zeros(T_len, nS);
X_DC_TxS       = zeros(T_len, nS);
X_Mult_TxS     = zeros(T_len, nS);

Y_S1_TxS       = zeros(T_len, nS);
Y_S2_ExDC_TxS  = zeros(T_len, nS);
Pi_Rural_TxS   = zeros(T_len, nS);
Exergy_Rur_TxS = zeros(T_len, nS);
Fossil_TxS     = zeros(T_len, nS);
NDC_Out_TxS    = zeros(T_len, nS);
r_Sov_Pct_TxS  = zeros(T_len, nS);
RER_TxS        = zeros(T_len, nS);
NFA_PctGDP_TxS = zeros(T_len, nS);
S4B_BF_Pct_TxS = zeros(T_len, nS);
gB_Yr30_Sx1    = zeros(nS, 1);
gB_Yr60_Sx1    = zeros(nS, 1);

Res_EAD_GDP_Sx1  = zeros(nS, 1);
Res_S2_Basin_Sx1 = zeros(nS, 1);

dt_15 = max(1.0, Years(idx_y15) - Years(1));
dt_30 = max(1.0, Years(idx_y30) - Years(1));
dt_60 = max(1.0, Years(idx_y60) - Years(1));

for s = 1:nS
    eq = Eq_Hero{s};
    [x_tot, x_s1, x_s2_exdc, x_dc, y_s2_exdc] = decompose_exports_exact(eq);

    X_Tot_TxS(:, s)     = x_tot;
    X_ExDC_TxS(:, s)    = x_s1 + x_s2_exdc;
    X_S1_TxS(:, s)      = x_s1;
    X_S2_ExDC_TxS(:, s) = x_s2_exdc;
    X_DC_TxS(:, s)      = x_dc;
    X_Mult_TxS(:, s)    = x_tot ./ max(1e-12, x_tot(1));
    Y_S1_TxS(:, s)      = eq.Y_Sector_SNA_Tx6(:, 1);
    Y_S2_ExDC_TxS(:, s) = y_s2_exdc;

    % Collapse 5reg Rural_North + Rural_South -> canonical Rural so Table 46A commutes identically:
    if Topo.Is_5Reg
        pi_4 = Aggregate_Rural_Regions(eq.Pi_Trade_TxN,        Topo, 'mean4', 2);
        ex_4 = Aggregate_Rural_Regions(eq.Exergy_Gain_Reg_TxN, Topo, 'mean4', 2);
    else
        pi_4 = eq.Pi_Trade_TxN;
        ex_4 = eq.Exergy_Gain_Reg_TxN;
    end
    Pi_Rural_TxS(:, s)   = pi_4(:, 1);
    Exergy_Rur_TxS(:, s) = ex_4(:, 1);
    Fossil_TxS(:, s)     = eq.Fossil_Import_BCurr_t(:);
    NDC_Out_TxS(:, s)    = eq.NDC_Outflow_BCurr_t(:);
    r_Sov_Pct_TxS(:, s)  = 100.0 * eq.r_Sovereign_t(:);
    RER_TxS(:, s)        = eq.RER_NonTradable_t(:);
    NFA_PctGDP_TxS(:, s) = 100.0 * eq.NFA_to_GDP_t(:);
    S4B_BF_Pct_TxS(:, s) = 100.0 * eq.S4B_Reactive_Cost_Share_t(:);

    gB_Yr30_Sx1(s)       = eval_thirlwall_gB(eq, idx_y30, dt_30);
    gB_Yr60_Sx1(s)       = eval_thirlwall_gB(eq, idx_y60, dt_60);

    res_idx = Hero_Meta{s, 4};
    Res_EAD_GDP_Sx1(s)  = Res_Out.EAD_GDP_Total_Pct_6(res_idx);
    Res_S2_Basin_Sx1(s) = Res_Out.Slack_6x5(res_idx, 2);
end

% Exact export closure check (< 1e-12):
closure_err = max(abs((X_S1_TxS + X_S2_ExDC_TxS + X_DC_TxS) - X_Tot_TxS), [], 1);
assert(max(closure_err) < 1e-12 * max(1.0, max(X_Tot_TxS(:))), ...
    'IGWelfare:PrimaryExportClosureViolation', 'S1 + S2 + DC export decomposition failed exact closure.');

X_CAGR_Yr15_Pct_Sx1 = 100.0 * ((X_Mult_TxS(idx_y15, :)') .^ (1.0 / dt_15) - 1.0);
X_CAGR_Yr30_Pct_Sx1 = 100.0 * ((X_Mult_TxS(idx_y30, :)') .^ (1.0 / dt_30) - 1.0);
dX_Tot_Yr30_Sx1     = (X_Tot_TxS(idx_y30, :)     - X_Tot_TxS(1, :))';
dX_S1_Yr30_Sx1      = (X_S1_TxS(idx_y30, :)      - X_S1_TxS(1, :))';
dX_S2_Yr30_Sx1      = (X_S2_ExDC_TxS(idx_y30, :) - X_S2_ExDC_TxS(1, :))';

Hero_ID_Col = Hero_Meta(:, 1);
Table46A = table( ...
    Hero_ID_Col, ...
    X_Tot_TxS(1, :)', ...
    X_Tot_TxS(idx_y15, :)', ...
    X_Tot_TxS(idx_y30, :)', ...
    X_Tot_TxS(idx_y60, :)', ...
    X_Mult_TxS(idx_y15, :)', ...
    X_Mult_TxS(idx_y30, :)', ...
    X_Mult_TxS(idx_y60, :)', ...
    X_CAGR_Yr15_Pct_Sx1, ...
    X_CAGR_Yr30_Pct_Sx1, ...
    X_S1_TxS(idx_y15, :)', ...
    X_S1_TxS(idx_y30, :)', ...
    (X_S1_TxS(idx_y30, :) ./ max(1e-12, X_S1_TxS(1, :)))', ...
    X_S2_ExDC_TxS(idx_y15, :)', ...
    X_S2_ExDC_TxS(idx_y30, :)', ...
    (X_S2_ExDC_TxS(idx_y30, :) ./ max(1e-12, X_S2_ExDC_TxS(1, :)))', ...
    dX_S1_Yr30_Sx1, ...
    dX_S2_Yr30_Sx1, ...
    dX_Tot_Yr30_Sx1, ...
    gB_Yr30_Sx1, ...
    gB_Yr60_Sx1, ...
    Pi_Rural_TxS(idx_y30, :)', ...
    Exergy_Rur_TxS(idx_y30, :)', ...
    Fossil_TxS(idx_y30, :)', ...
    NDC_Out_TxS(idx_y30, :)', ...
    r_Sov_Pct_TxS(idx_y30, :)', ...
    NFA_PctGDP_TxS(idx_y30, :)', ...
    RER_TxS(idx_y30, :)', ...
    S4B_BF_Pct_TxS(idx_y30, :)', ...
    Res_EAD_GDP_Sx1, ...
    Res_S2_Basin_Sx1, ...
    'VariableNames', { ...
    'Hero_Scenario_ID', ...
    'Exports_Yr0_BCurr', ...
    'Exports_Yr15_BCurr', ...
    'Exports_Yr30_BCurr', ...
    'Exports_Yr60_BCurr', ...
    'Export_Mult_Yr15_x', ...
    'Export_Mult_Yr30_x', ...
    'Export_Mult_Yr60_x', ...
    'Export_CAGR_Yr15_PctYr', ...
    'Export_CAGR_Yr30_PctYr', ...
    'S1_Exports_Yr15_BCurr', ...
    'S1_Exports_Yr30_BCurr', ...
    'S1_Export_Mult_Yr30_x', ...
    'S2_ExDC_Exports_Yr15_BCurr', ...
    'S2_ExDC_Exports_Yr30_BCurr', ...
    'S2_Export_Mult_Yr30_x', ...
    'dX_S1_Yr30_BCurr', ...
    'dX_S2_ExDC_Yr30_BCurr', ...
    'dX_Total_Yr30_BCurr', ...
    'Thirlwall_gB_Yr30_PctYr', ...
    'Thirlwall_gB_Yr60_PctYr', ...
    'Pi_Trade_Rural_Yr30_Idx', ...
    'Exergy_Gain_Rural_Yr30_Mult', ...
    'Fossil_Import_Yr30_BCurr', ...
    'NDC_Outflow_Yr30_BCurr', ...
    'Sovereign_Yield_Yr30_Pct', ...
    'NFA_Yr30_PctGDP', ...
    'RER_NonTradable_Yr30_Idx', ...
    'S4B_BreakFix_Share_Yr30_Pct', ...
    'Resilience_EAD_GDP_Pct', ...
    'Resilience_S2_NaturalBasin_Idx'});

%% =========================================================================
%  BLOCK 4: REGIONAL FARM-GATE, L06 SUB-CHANNEL, & TALENT LEDGER (TABLE 46B)
%  All [K x N_reg] rows commute from 5reg -> 4reg via Aggregate_Rural_Regions (< 1e-13).
%% =========================================================================
eq_p1 = Eq_Hero{2};
eq_p3 = Eq_Hero{4};

pi_p1_reg  = eq_p1.Pi_Trade_TxN(idx_y30, :);
pi_p3_reg  = eq_p3.Pi_Trade_TxN(idx_y30, :);
pi_d_reg   = 100.0 * (pi_p3_reg - pi_p1_reg);

ex_p1_reg  = eq_p1.Exergy_Gain_Reg_TxN(idx_y30, :);
ex_p3_reg  = eq_p3.Exergy_Gain_Reg_TxN(idx_y30, :);
mol_p1_reg = eq_p1.M_Olig_Reg_TxN(idx_y30, :);
mol_p3_reg = eq_p3.M_Olig_Reg_TxN(idx_y30, :);

rt_ss0_reg = Rates_Out.Rates_Per_HH_SS0_Reg_TxN(idx_y30, :);
rt_ref_reg = Rates_Out.Rates_Per_HH_Reform_Reg_TxN(idx_y30, :);
rt_div_reg = Rates_Out.Rates_Dividend_Per_HH_Reg_TxN(idx_y30, :);
rt_pv2_reg = Rates_Out.PV2_Dividend_Per_HH_Reg_1xN(:)';

% Resilience slack by region: R3 (Deferred Trunk Decay) vs R6 (Hero) on S1; R2 (Pine) vs R6 on S2:
s1_r3_reg  = reshape(Res_Out.Slack_Reg_6x5xR(3, 1, :), [1, N_reg]);
s1_r6_reg  = reshape(Res_Out.Slack_Reg_6x5xR(6, 1, :), [1, N_reg]);
s2_r2_reg  = reshape(Res_Out.Slack_Reg_6x5xR(2, 2, :), [1, N_reg]);
s2_r6_reg  = reshape(Res_Out.Slack_Reg_6x5xR(6, 2, :), [1, N_reg]);

% Recover exact gross L06 sub-channels (dL06_s1_drag_4 vs dL06_fos_rel_4) matching Compute_Thirlwall_Mirror_Overlay:
[l06_s1_drag_4, l06_fos_rel_4] = decompose_l06_gross_4reg(Params_4reg, Mirror_Out, enable_ndc);
l06_net_4 = Mirror_Out.Delta_12x5(6,   1:4);
l12_tot_4 = Mirror_Out.Delta_12x5(end, 1:4);
assert(max(abs((l06_s1_drag_4 + l06_fos_rel_4) - l06_net_4)) < 1e-12, ...
    'IGWelfare:L06SubchannelMismatch', 'Gross L06 S1-RER drag + fossil relief failed exact Mirror closure.');

% Provincial youth emigration & domestic skill absorption (4reg intensive metrics: % emigration & jobs per 100 base kFTE):
R_ss0_job     = Job_Out.Regime_Results.SS0_Defer_And_RentSeek;
R_sup_job     = Job_Out.Regime_Results.Supply_Only_HC;
R_fdr_job     = Job_Out.Regime_Results.Synchronized_FDR_Springboard;
emig_ss0_4    = R_ss0_job.Emig_Share_Reg_Pct(:)';
emig_brain_4  = R_sup_job.Emig_Share_Reg_Pct(:)';
emig_hero_4   = R_fdr_job.Emig_Share_Reg_Pct(:)';
base_jobs_4   = max(1e-12, R_ss0_job.Retained_Jobs_Reg_kFTE(:)');
job_gain_pct4 = 100.0 * (R_fdr_job.Net_New_Jobs_Reg_kFTE(:)' ./ base_jobs_4);

if Topo.Is_5Reg
    map_4_to_N      = [1, 1, 2, 3, 4];
    l06_s1_drag_reg = l06_s1_drag_4(map_4_to_N);
    l06_fos_rel_reg = l06_fos_rel_4(map_4_to_N);
    l06_net_reg     = l06_net_4(map_4_to_N);
    l12_tot_reg     = l12_tot_4(map_4_to_N);
    emig_ss0_reg    = emig_ss0_4(map_4_to_N);
    emig_brain_reg  = emig_brain_4(map_4_to_N);
    emig_hero_reg   = emig_hero_4(map_4_to_N);
    job_gain_reg    = job_gain_pct4(map_4_to_N);
else
    l06_s1_drag_reg = l06_s1_drag_4;
    l06_fos_rel_reg = l06_fos_rel_4;
    l06_net_reg     = l06_net_4;
    l12_tot_reg     = l12_tot_4;
    emig_ss0_reg    = emig_ss0_4;
    emig_brain_reg  = emig_brain_4;
    emig_hero_reg   = emig_hero_4;
    job_gain_reg    = job_gain_pct4;
end

% Stack all intensive [23 x N_reg] regional indicators for exact 5reg <-> 4reg commutation:
RegMat_KxN = [ ...
    pi_p1_reg; ...
    pi_p3_reg; ...
    pi_d_reg; ...
    ex_p1_reg; ...
    ex_p3_reg; ...
    mol_p1_reg; ...
    mol_p3_reg; ...
    rt_ss0_reg; ...
    rt_ref_reg; ...
    rt_div_reg; ...
    rt_pv2_reg; ...
    s1_r3_reg; ...
    s1_r6_reg; ...
    s2_r2_reg; ...
    s2_r6_reg; ...
    l06_s1_drag_reg; ...
    l06_fos_rel_reg; ...
    l06_net_reg; ...
    l12_tot_reg; ...
    emig_ss0_reg; ...
    emig_brain_reg; ...
    emig_hero_reg; ...
    job_gain_reg];

% Collapse 5reg -> 4reg first and compute National from RegMat_4 * Pop_W_4 so National commutes to < 1e-14:
if Topo.Is_5Reg
    RegMat_4 = Aggregate_Rural_Regions(RegMat_KxN, Topo, 'mean4', 2);
    nat_col  = RegMat_4 * Pop_W_4;
    rur_col  = RegMat_4(:, 1);
    row_lbls = [Topo.Regions(1:2)'; {'Rural_Combined'}; Topo.Regions(3:end)'; {'National'}];
    pop_col  = 100.0 * [Pop_W(1:2); Pop_W_4(1); Pop_W_4(2:end); 1.0];
    disp_mat = [RegMat_KxN(:, 1:2), rur_col, RegMat_KxN(:, 3:end), nat_col]';
else
    RegMat_4 = RegMat_KxN;
    nat_col  = RegMat_4 * Pop_W_4;
    row_lbls = [Topo.Regions(:); {'National'}];
    pop_col  = 100.0 * [Pop_W_4; 1.0];
    disp_mat = [RegMat_KxN, nat_col]';
end

% Sequential column-cell extraction avoids any literal column index > 11:
n_cols_b  = size(disp_mat, 2);
col_cells = mat2cell(disp_mat, size(disp_mat, 1), ones(1, n_cols_b));
Table46B  = table(row_lbls, pop_col, col_cells{:}, ...
    'VariableNames', { ...
    'Region_ID', ...
    'Pop_Share_Pct', ...
    'Pi_Trade_P1_Rollback_Yr30_Idx', ...
    'Pi_Trade_P3_Hero_Yr30_Idx', ...
    'Pi_Trade_Gain_P3_vs_P1_pp', ...
    'Exergy_Gain_P1_Yr30_Mult', ...
    'Exergy_Gain_P3_Yr30_Mult', ...
    'Grid_Markup_P1_Yr30', ...
    'Grid_Markup_P3_Yr30', ...
    'Rates_SS0_Yr30_CurrPerHH', ...
    'Rates_Reform_Yr30_CurrPerHH', ...
    'Rates_Dividend_Yr30_CurrPerHH', ...
    'Rates_PV2_60Yr_Dividend_CurrPerHH', ...
    'Resil_S1_Trunk_R3_Decay', ...
    'Resil_S1_Trunk_R6_Hero', ...
    'Resil_S2_Basin_R2_Pine', ...
    'Resil_S2_Basin_R6_Hero', ...
    'Thirlwall_L06_S1_RER_Drag_CE_pp', ...
    'Thirlwall_L06_Fossil_Relief_CE_pp', ...
    'Thirlwall_L06_Net_CE_pp', ...
    'Thirlwall_L12_ToT_CE_pp', ...
    'Youth_Emig_SS0_Pct', ...
    'Youth_Emig_SupplyOnly_BrainDrain_Pct', ...
    'Youth_Emig_P3_Hero_Retained_Pct', ...
    'Net_New_Dom_Jobs_P3_vs_SS0_Pct'});

Provincial_Talent = struct( ...
    'Regions_4',                    {Params_4reg.Regions}, ...
    'Pop_Weights_4',                Pop_W_4', ...
    'Youth_Emig_SS0_4_Pct',         emig_ss0_4, ...
    'Youth_Emig_BrainDrain_4_Pct',  emig_brain_4, ...
    'Youth_Emig_Hero_4_Pct',        emig_hero_4, ...
    'Retained_Jobs_SS0_4_kFTE',     R_ss0_job.Retained_Jobs_Reg_kFTE(:)', ...
    'Retained_Jobs_Hero_4_kFTE',    R_fdr_job.Retained_Jobs_Reg_kFTE(:)', ...
    'Trades_Jobs_Hero_4_kFTE',      R_fdr_job.Trades_Jobs_Reg_kFTE(:)', ...
    'Analytical_Jobs_Hero_4_kFTE',  R_fdr_job.Analytical_Jobs_Reg_kFTE(:)', ...
    'Net_New_Jobs_Hero_4_kFTE',     R_fdr_job.Net_New_Jobs_Reg_kFTE(:)');

csv_a = ''; csv_b = '';
if write_csv
    out_dir = Resolve_IGW_OutputDir(out_dir_in, Params_Run.Profile_ID);
    csv_a   = fullfile(out_dir, sprintf('Table46A_Primary_Export_Doubling_Scorecard_%s.csv', Params_Run.Profile_ID));
    csv_b   = fullfile(out_dir, sprintf('Table46B_Rural_Regional_Dividend_And_Resilience_%s.csv', Params_Run.Profile_ID));
    writetable(Table46A, csv_a);
    writetable(Table46B, csv_b);
end

Out = struct();
Out.Profile_ID                = Params_Run.Profile_ID;
Out.Currency_ISO              = Eq_Hero{1}.Currency_ISO;
Out.Spatial_Mode              = sp_mode;
Out.Enable_NDC                = enable_ndc;
Out.Topology                  = Topo;
Out.DataSpec_Regions          = DataSpec.Regions;
Out.Years                     = Years;
Out.Idx_Yr15                  = idx_y15;
Out.Idx_Yr30                  = idx_y30;
Out.Idx_Yr60                  = idx_y60;
Out.Hero_Scenario_IDs         = Hero_ID_Col;
Out.Eq_Hero                   = Eq_Hero;
Out.Exports_Tot_TxS           = X_Tot_TxS;
Out.Exports_ExDC_TxS          = X_ExDC_TxS;
Out.Exports_S1_TxS            = X_S1_TxS;
Out.Exports_S2_ExDC_TxS       = X_S2_ExDC_TxS;
Out.Exports_DC_TxS            = X_DC_TxS;
Out.Export_Mult_TxS           = X_Mult_TxS;
Out.Y_S1_TxS                  = Y_S1_TxS;
Out.Y_S2_ExDC_TxS             = Y_S2_ExDC_TxS;
Out.Pi_Trade_Rural_TxS        = Pi_Rural_TxS;
Out.Exergy_Gain_Rural_TxS     = Exergy_Rur_TxS;
Out.Fossil_Import_TxS         = Fossil_TxS;
Out.NDC_Outflow_TxS           = NDC_Out_TxS;
Out.Sovereign_Yield_Pct_TxS   = r_Sov_Pct_TxS;
Out.NFA_PctGDP_TxS            = NFA_PctGDP_TxS;
Out.RER_NonTradable_TxS       = RER_TxS;
Out.S4B_BreakFix_Pct_TxS      = S4B_BF_Pct_TxS;
Out.Thirlwall_gB_Yr30_Sx1     = gB_Yr30_Sx1;
Out.Thirlwall_gB_Yr60_Sx1     = gB_Yr60_Sx1;
Out.L06_Gross_S1_Drag_4_CE_pp = l06_s1_drag_4;
Out.L06_Gross_Fossil_Rel_4_pp = l06_fos_rel_4;
Out.Provincial_Talent         = Provincial_Talent;
Out.Regional_Metrics_KxN      = RegMat_KxN;
Out.Regional_Metrics_4Reg_Kx4 = RegMat_4;
Out.Rates_Bridge              = Rates_Out;
Out.Resilience_Bridge         = Res_Out;
Out.Thirlwall_Mirror_Bridge   = Mirror_Out;
Out.JobCreation_Bridge        = Job_Out;
Out.Table46A_ExportDoubling   = Table46A;
Out.Table46B_RegionalDividend = Table46B;
Out.CSV_Paths                 = struct('Table46A', csv_a, 'Table46B', csv_b);

if verbose_fl
    disp(Table46A);
    disp(Table46B);
end
end

%% =========================================================================
%  LOCAL HELPER 1: EXACT CLOSED-LOOP EXPORT & S2_ExDC DECOMPOSITION
%% =========================================================================
function [x_tot, x_s1, x_s2_exdc, x_dc, y_s2_exdc] = decompose_exports_exact(eq)
Y6      = eq.Y_Sector_SNA_Tx6;
dc_t    = eq.DC_Enclave_SNA_BCurr_t(:);
rer_t   = eq.RER_NonTradable_t(:);
x_tot   = eq.Exports_BCurr_t(:);

s1_x_sh = eq.SecSpec.SOE.S1_Export_Share;
s2_x_sh = eq.SecSpec.SOE.S2_Export_Share;
dc_x_b  = eq.SecSpec.SOE.DC_Export_Share_Base;
dc_x_g  = eq.SecSpec.SOE.DC_Export_Share_PhiGain;
eta_x1  = eq.Thirlwall_Params.Thirlwall_eta_X1_rer;
eta_x2  = eq.Thirlwall_Params.Thirlwall_eta_X2_rer;

dc_tot_sh = sum(eq.DC_Load_Share_Tx2, 2);
phi_w_t   = (eq.phi_DC_N * eq.DC_Load_Share_Tx2(:, 1) + eq.phi_DC_S * eq.DC_Load_Share_Tx2(:, 2)) ...
          ./ max(1e-12, dc_tot_sh);
phi_w_t(dc_tot_sh <= 0) = 0.0;

x_s1      = s1_x_sh * Y6(:, 1) .* (rer_t .^ (-eta_x1));
x_dc      = (dc_x_b + dc_x_g * phi_w_t) .* dc_t;
x_s2_exdc = max(0.0, x_tot - x_s1 - x_dc);
y_s2_exdc = x_s2_exdc ./ max(1e-12, s2_x_sh * (rer_t .^ (-eta_x2)));
end

%% =========================================================================
%  LOCAL HELPER 2: AUTONOMOUS-IMPORT-ADJUSTED HARROD-THIRLWALL CEILING g_B
%% =========================================================================
function gB_pct = eval_thirlwall_gB(eq, idx_T, dt_w)
X_t       = eq.Exports_BCurr_t(:);
M_t       = X_t - eq.Trade_Balance_BCurr_t(:);
M_base_t  = eq.Base_NonEnergy_Imp_BCurr_t(:);
M_auton_t = eq.Fossil_Import_BCurr_t(:) + eq.DC_HW_Import_BCurr_t(:) ...
          + eq.Def_Imports_BCurr_t(:)   + eq.NDC_Outflow_BCurr_t(:);
pi_base   = eq.Thirlwall_Params.Thirlwall_pi_nonenergy;

x_pct     = 100.0 * ((X_t(idx_T) / max(1e-12, X_t(1))) ^ (1.0 / dt_w) - 1.0);
s_base    = (M_base_t(1) / max(1e-12, M_t(1)) + M_base_t(idx_T) / max(1e-12, M_t(idx_T))) / 2.0;
s_auton   = 1.0 - s_base;
m_auton   = 100.0 * ((M_auton_t(idx_T) / max(1e-12, M_auton_t(1))) ^ (1.0 / dt_w) - 1.0);
gB_pct    = (x_pct - s_auton * m_auton) / max(1e-12, s_base * pi_base);
end

%% =========================================================================
%  LOCAL HELPER 3: EXACT GROSS L06 S1-RER DRAG VS FOSSIL-RELIEF SPLIT
%% =========================================================================
function [dL06_s1_drag_4, dL06_fos_rel_4] = decompose_l06_gross_4reg(Params_4reg, Mirror_Out, enable_ndc)
pop_w    = Mirror_Out.L_pre.Pop_Weights(:)';
P_ol_ss2 = Mirror_Out.BoP_ol.Paths.S3_SS2_Phase2_Reform;
P_cl_ss2 = Mirror_Out.BoP_cl.Paths.S3_SS2_Phase2_Reform;
dlnRER   = log(P_cl_ss2.RER_pN_t(end) / P_ol_ss2.RER_pN_t(end));

DS_4     = Load_Empirical_Profile(Params_4reg.Profile_ID);
SecSpec  = Load_Sectoral_Exergy_Spec(DS_4);
SOE      = SecSpec.SOE;
Ex       = SecSpec.Exergy;

w_s1     = SOE.S1_Reg_Export_Weights_4(:)';
g_fos    = Ex.gamma_h_reg(:)';
s1_int_4 = (w_s1 / sum(w_s1)) ./ pop_w;
fos_int_4= g_fos / sum(pop_w .* g_fos);

Eq_ol_0  = Compute_5Sector_Exergy_Equilibrium(Params_4reg, 'phase2_reform', struct('Enable_NDC', enable_ndc));
s1_x_gdp0= (SOE.S1_Export_Share * Eq_ol_0.Y_Sector_SNA_Tx6(1, 1)) / Eq_ol_0.Y_SNA_BCurr_t(1);
fos_gdp0 = Eq_ol_0.Fossil_Import_BCurr_t(1) / Eq_ol_0.Y_SNA_BCurr_t(1);
half_wt  = 1.0 / 2.0;

dL06_s1_drag_4 = -100.0 * (s1_x_gdp0 * SOE.Thirlwall_eta_X1_rer * dlnRER) * s1_int_4;
dL06_fos_rel_4 =  100.0 * (fos_gdp0  * half_wt                  * dlnRER) * fos_int_4;
end

function v = get_bool_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = logical(S.(fn));
else
    v = logical(defv);
end
end

function s = get_str_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = defv;
end
end
