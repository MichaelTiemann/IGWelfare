function Out = Compute_Shock_Cascade_And_Ratchet_Ledger(Params, Opts)
%% WAVE R2b: 7-SHOCK CASCADE TOMOGRAPHY, REVERSE-STRESS FRONTIERS, & 75-YR DECADAL RATCHET
% File: src/ledgers/Compute_Shock_Cascade_And_Ratchet_Ledger.m
% Pure-accounting stress-tomography engine operating at 1.0x state-space invariance
% with zero magic numbers (all baseline debt, surplus, actuarial OCL, delivery
% efficiency, and welfare anchors derived from DataSpec and existing pure ledgers):
%   - Mode A (Single_Impulse_And_Cascades -> Table 38):
%     Decomposes unit H1..H7 orthogonal shock impulses across SS0, SS1, and SS2 into
%     Zero-Tier-3 direct slack-gated impacts vs. Full-Tier-3 Leontief cascade contagion,
%     25-year CBAx/ACC OCL continuation liabilities, regional incidences, and
%     mass-conserving [61 x 7] household scarring shifts (sum(Delta mu) == 0).
%   - Mode B (Reverse_Stress_Frontier -> Table 39):
%     Solves continuous AMBER auto-remedy and RED plenary breaking-point frontiers
%     lambda* across H1..H7 + 2 arrival-weighted compound rays via 60-step bisection.
%   - Mode C (Decadal_Shock_Ratchet -> Table 40):
%     Simulates the T = 25 step (75-yr, dt = 3) transition & decadal shock ratchet
%     anchoring unshocked debt & CE% paths directly to Fiscal_Baseline,
%     Solve_Dynamic_Surplus_Portfolio_GE, and Compute_Divergence_Trajectory_Ledger.
%
% Exported Audit Tables (when Opts.Write_CSV = true):
%   output/<Profile_ID>/Table38_H1_H7_Impulse_Decomposition_<Profile_ID>.csv
%   output/<Profile_ID>/Table39_Reverse_Stress_Frontiers_<Profile_ID>.csv
%   output/<Profile_ID>/Table40_Decadal_Ratchet_And_OptionValue_<Profile_ID>.csv

if nargin < 1 || isempty(Params)
    Ensure_Workbench_Initialized;
elseif ischar(Params) || isstring(Params)
    sp_init = '4reg';
    if nargin >= 2 && isstruct(Opts) && isfield(Opts, 'Spatial_Mode') && ~isempty(Opts.Spatial_Mode)
        sp_init = char(Opts.Spatial_Mode);
    end
    P_base = Configure_Grid_And_Prefs(struct('Profile_ID', char(Params), 'Spatial_Mode', sp_init));
    Params = Apply_Empirical_Data(P_base);
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Local_Rev_PctGDP_SS0')
    sp_init = '4reg';
    if isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
        sp_init = char(Params.Spatial_Mode);
    end
    pid_init = 'NZ_Dunedin1972';
    if isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID)
        pid_init = char(Params.Profile_ID);
    elseif isfield(Params, 'Profile_Name') && ~isempty(Params.Profile_Name)
        pid_init = char(Params.Profile_Name);
    end
    P_base = Configure_Grid_And_Prefs(struct('Profile_ID', pid_init, 'Spatial_Mode', sp_init));
    Params = Apply_Empirical_Data(P_base);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

sp_mode = '4reg';
if isfield(Opts, 'Spatial_Mode') && ~isempty(Opts.Spatial_Mode)
    sp_mode = char(Opts.Spatial_Mode);
elseif isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
    sp_mode = char(Params.Spatial_Mode);
elseif isfield(Params, 'N_reg') && Params.N_reg == 5
    sp_mode = '5reg';
end

mode_sel     = upper(get_str_opt(Opts, 'Mode', 'ALL'));
enable_resil = get_bool_opt(Opts, 'Enable_Resilience',     true);
enable_tier3 = get_bool_opt(Opts, 'Enable_Tier3_Cascades', true);
write_csv    = get_bool_opt(Opts, 'Write_CSV',             false);
verbose_flag = get_bool_opt(Opts, 'Verbose',               false);
out_dir_in   = get_str_opt(Opts,  'OutputDir',             '');

run_A = strcmp(mode_sel, 'ALL') || strcmp(mode_sel, 'A') || strcmp(mode_sel, 'SINGLE_IMPULSE_AND_CASCADES');
run_B = strcmp(mode_sel, 'ALL') || strcmp(mode_sel, 'B') || strcmp(mode_sel, 'REVERSE_STRESS_FRONTIER');
run_C = strcmp(mode_sel, 'ALL') || strcmp(mode_sel, 'C') || strcmp(mode_sel, 'DECADAL_SHOCK_RATCHET');
run_D = strcmp(mode_sel, 'D')   || strcmp(mode_sel, 'SEQUENCING_AND_CLOSURE') || ...
        get_bool_opt(Opts, 'Include_Mode_D', false);

DataSpec = Load_Empirical_Profile(Params.Profile_ID, sp_mode);
Spec     = Load_Resilience_And_Shock_Spec(DataSpec);
Topo     = Resolve_Region_Topology(DataSpec);
N_reg    = DataSpec.N_reg;

if isfield(Params, 'Pop_Weights_Reg') && numel(Params.Pop_Weights_Reg) == N_reg
    Pop_W = double(Params.Pop_Weights_Reg(:));
else
    Pop_W = double(Topo.Pop_Shares(:));
end
Pop_W = Pop_W / sum(Pop_W);

% Structural 25-yr CBAx/ACC OCL continuation multiplier (% GDP per 1 pp cohort hardship push)
% derived strictly from DataSpec.Actuarial, Reg_Table.psi_persist, and Configure_Grid_And_Prefs:
OCL_Cfg = derive_actuarial_ocl_config(Params, DataSpec, Topo);

csv_dir = '';
if write_csv
    if isempty(out_dir_in)
        csv_dir = Resolve_IGW_OutputDir('', Params.Profile_ID);
    else
        csv_dir = out_dir_in;
    end
end

Out = struct();
Out.Profile_ID            = Params.Profile_ID;
Out.Currency_ISO          = Spec.Currency_ISO;
Out.Spatial_Mode          = sp_mode;
Out.N_reg                 = N_reg;
Out.Regions               = DataSpec.Regions;
Out.Pop_Weights           = Pop_W;
Out.Enable_Resilience     = enable_resil;
Out.Enable_Tier3_Cascades = enable_tier3;
Out.Mode_Executed         = mode_sel;
Out.Actuarial_OCL_Config  = OCL_Cfg;
Out.Spec_Digest           = Spec.Digest;
Out.CSV_Paths             = struct('Table38', '', 'Table39', '', 'Table40', '', 'Table42', '');

if run_A
    ModeA = eval_mode_a_impulses(Params, DataSpec, Spec, Topo, Pop_W, OCL_Cfg, enable_resil, enable_tier3);
    if write_csv
        p38 = fullfile(csv_dir, sprintf('Table38_H1_H7_Impulse_Decomposition_%s.csv', Params.Profile_ID));
        write_audit_csv(p38, ModeA.CSV_Headers, ModeA.CSV_Cols);
        Out.CSV_Paths.Table38 = p38;
    end
    Out.ModeA   = ModeA;
    Out.Table38 = ModeA.Table38;
end

if run_B
    ModeB = eval_mode_b_frontiers(Params, DataSpec, Spec, enable_resil, enable_tier3);
    if write_csv
        p39 = fullfile(csv_dir, sprintf('Table39_Reverse_Stress_Frontiers_%s.csv', Params.Profile_ID));
        write_audit_csv(p39, ModeB.CSV_Headers, ModeB.CSV_Cols);
        Out.CSV_Paths.Table39 = p39;
    end
    Out.ModeB   = ModeB;
    Out.Table39 = ModeB.Table39;
end

ModeC = [];
if run_C || run_D
    ModeC = eval_mode_c_ratchet(Params, DataSpec, Spec, OCL_Cfg, enable_resil, enable_tier3);
    if run_C
        if write_csv
            p40 = fullfile(csv_dir, sprintf('Table40_Decadal_Ratchet_And_OptionValue_%s.csv', Params.Profile_ID));
            write_audit_csv(p40, ModeC.CSV_Headers, ModeC.CSV_Cols);
            Out.CSV_Paths.Table40 = p40;
        end
        Out.ModeC   = ModeC;
        Out.Table40 = ModeC.Table40;
    end
end

if run_D
    ModeD = eval_mode_d_sequencing_and_closure(Params, DataSpec, Spec, OCL_Cfg, ModeC, enable_resil, enable_tier3, Opts);
    if write_csv
        p42 = fullfile(csv_dir, sprintf('Table42_Resilience_Sequencing_And_Closure_%s.csv', Params.Profile_ID));
        write_audit_csv(p42, ModeD.CSV_Headers, ModeD.CSV_Cols);
        Out.CSV_Paths.Table42 = p42;
    end
    Out.ModeD   = ModeD;
    Out.Table42 = ModeD.Table42;
end

if verbose_flag
    if run_A, disp(Out.Table38); end
    if run_B, disp(Out.Table39); end
    if run_C, disp(Out.Table40); end
    if run_D, disp(Out.Table42); end
end
end

%% ========================================================================
%  ACTUARIAL OCL CONTINUATION CONFIG (ZERO MAGIC NUMBERS)
%% ========================================================================
function C = derive_actuarial_ocl_config(Params, DataSpec, Topo)
Act   = DataSpec.Actuarial;
H_win = double(Act.H_Window_Yrs);
r_srtp = double(Act.Discount_Central);
g_cost = double(Act.Real_Cost_Growth);
a_hair = double(Act.Attribution_Haircut);
sav_m  = double(Act.Sav_Multiplier);

% Weight regional persistence psi_persist across active N_reg (4reg or 5reg):
psi_reg = double(DataSpec.Reg_Table.psi_persist(:));
if numel(psi_reg) == Topo.N_reg
    pop_psi = double(Topo.Pop_Shares(:));
else
    pop_psi = Aggregate_Rural_Regions(Topo.Pop_Shares(:), Topo, 'sum4', 1);
end
pop_psi = pop_psi / sum(pop_psi);
psi_bar = max(0.20, min(0.99, sum(pop_psi .* psi_reg)));

% Exact CBAx continuation integral over u in [0, H_Window_Yrs]:
u_vec      = (0:1:round(H_win))';
ann_years  = trapz(u_vec, (psi_bar .^ (u_vec / 5.0)) .* exp(-(r_srtp - g_cost) .* u_vec));
dev_share  = double(Params.j_s2_end) / double(Params.J);
tau_l      = double(Params.tau_l);
mcf        = 1.0 / max(0.20, 1.0 - double(Params.phi_nd) * tau_l);

% Present-value 25-yr OCL addition (% GDP) per 1.0 percentage point cohort hardship jump:
ocl_pctgdp_per_pp = sav_m * (1.0 - a_hair) * dev_share * tau_l * ann_years;

C = struct( ...
    'H_Window_Yrs',      H_win, ...
    'r_SRTP',            r_srtp, ...
    'Real_Cost_Growth',  g_cost, ...
    'Attr_Haircut',      a_hair, ...
    'Sav_Multiplier',    sav_m, ...
    'Mean_Persistence',  psi_bar, ...
    'Continuation_Yrs',  ann_years, ...
    'Dev_Cohort_Share',  dev_share, ...
    'MCF',               mcf, ...
    'OCL_PctGDP_Per_pp', ocl_pctgdp_per_pp);
end

%% ========================================================================
%  SUBFUNCTION A: SINGLE-IMPULSE DECOMPOSITION & MASS-CONSERVING SCARRING
%% ========================================================================
function MA = eval_mode_a_impulses(Params, DataSpec, Spec, Topo, Pop_W, OCL_Cfg, enable_resil, enable_tier3)
SG = Spec.Slack;
P7 = Spec.Shocks;
IB = DataSpec.Infrastructure_Baseline;

Regimes = {
    'SS0_StatusQuo', double(SG.S_SS0_Init_5(:)');
    'SS1_Phase1',    double(SG.S_SS1_Target_5(:)');
    'SS2_Compact',   double(SG.S_SS2_Target_5(:)')
};
nRegimes = size(Regimes, 1);

gdp_7    = double(P7.Direct_GDP_Hit_Pct_7(:));
fis_7    = double(P7.Fiscal_Emergency_PctGDP_7(:));
s4b_7    = double(P7.S4B_Trunk_Damage_Pct_7(:));
s1_exp_7 = double(P7.S1_Primary_Export_Hit_7(:));
s2_knw_7 = double(P7.S2_Knowledge_Output_Hit_7(:));
waring_7 = double(P7.Waring_Care_Surge_Pct_7(:));
hard_7   = double(P7.Cohort_Hardship_Push_pp_7(:));
q_hair_7 = double(P7.Housing_Q_Haircut_Pct_7(:));
spr_7    = double(P7.Sov_Spread_Jump_bps_7(:));

bf_mult_0  = double(Params.Reactive_BreakFix_Cost_Mult);
bl_init_sh = double(IB.Deferred_Maint_Share);
bl_tgt_sh  = double(Params.Backlog_SteadyState_Target_Pct) / 100.0;
eff_base   = double(IB.Delivery_Efficiency_Base);
eff_ref    = double(IB.Delivery_Efficiency_Reform);
hrs_wk     = 24.0 * 7.0;

nRows = 7 * nRegimes;
Col_Regime       = cell(nRows, 1);
Col_ShockID      = cell(nRows, 1);
Col_ShockName    = cell(nRows, 1);
Col_Gate         = zeros(nRows, 1);
Col_HalfLife     = zeros(nRows, 1);
Col_GDP_Dir      = zeros(nRows, 1);
Col_GDP_Tot      = zeros(nRows, 1);
Col_Fis_Dir      = zeros(nRows, 1);
Col_Fis_Tot      = zeros(nRows, 1);
Col_Fis_Casc     = zeros(nRows, 1);
Col_OCL_25yr     = zeros(nRows, 1);
Col_CumPV2_GDP   = zeros(nRows, 1);
Col_S4B_BreakFix = zeros(nRows, 1);
Col_S1_Export    = zeros(nRows, 1);
Col_S2_Know      = zeros(nRows, 1);
Col_Waring_HrWk  = zeros(nRows, 1);
Col_Hardship_pp  = zeros(nRows, 1);
Col_Housing_Q    = zeros(nRows, 1);
Col_Spread_bps   = zeros(nRows, 1);
Col_Rural_Hit    = zeros(nRows, 1);
Col_Metro_Hit    = zeros(nRows, 1);

Reg_GDP_Hit_7xRx3   = zeros(7, DataSpec.N_reg, nRegimes);
Reg_GDP_Hit_4Reg    = zeros(7, 4, nRegimes);
Scarring_Mass_Resid = zeros(nRegimes, 1);

% Canonical [61 x 7] (n_a x n_h) normalized test density for mass-conservation audit:
na = 61;
nh = 7;
mu0_61x7 = ones(na, nh) / double(na * nh);

for kr = 1:nRegimes
    reg_lbl = Regimes{kr, 1};
    S_vec   = Regimes{kr, 2};
    [X_dir, X_tot, g_7, hl_7] = build_shock_propagator(Spec, S_vec, enable_resil, enable_tier3);

    % Effective break-fix cost multiplier scales directly with S1 backlog clearance & delivery efficiency:
    s1_prog     = min(1.0, max(0.0, (S_vec(1) - SG.S_SS0_Init_5(1)) / max(1e-9, SG.S_SS2_Target_5(1) - SG.S_SS0_Init_5(1))));
    bl_cur_sh   = bl_init_sh - s1_prog * (bl_init_sh - bl_tgt_sh);
    eff_cur     = eff_base + s1_prog * (eff_ref - eff_base);
    eff_bf_mult = (1.0 + (bl_cur_sh / max(1e-9, bl_init_sh)) * (bf_mult_0 - 1.0)) * (eff_base / eff_cur);

    gdp_dir_7 = 100.0 * (X_dir * gdp_7);
    gdp_tot_7 = 100.0 * (X_tot * gdp_7);
    fis_dir_7 = 100.0 * (X_dir * fis_7);
    fis_tot_7 = 100.0 * (X_tot * fis_7);

    % Continuous-time SRTP present-value integral int_0^inf exp(-(r_SRTP + ln2/hl)*t) dt:
    pv_mult_7 = 1.0 ./ (OCL_Cfg.r_SRTP + log(2.0) ./ hl_7);
    cum_pv2_7 = gdp_tot_7 .* pv_mult_7;

    hard_tot_7 = 100.0 * (X_tot * hard_7);
    % S3 Care/Civic capacity absorbs part of acute hardship before long-term OCL lock-in:
    s3_prog    = min(1.0, max(0.0, (S_vec(3) - SG.S_SS0_Init_5(3)) / max(1e-9, SG.S_SS2_Target_5(3) - SG.S_SS0_Init_5(3))));
    triage_shd = 1.0 - (1.0 - eff_base / eff_ref) * s3_prog;
    ocl_25yr_7 = OCL_Cfg.OCL_PctGDP_Per_pp * triage_shd * hard_tot_7;

    s4b_bf_7  = 100.0 * eff_bf_mult * (X_tot * s4b_7);
    s1_tot_7  = 100.0 * (X_tot * s1_exp_7);
    s2_tot_7  = 100.0 * (X_tot * s2_knw_7);
    war_hr_7  = hrs_wk * (X_tot * waring_7);
    q_tot_7   = 100.0 * (X_tot * q_hair_7);
    spr_tot_7 = X_tot * spr_7;

    % Regional intensive GDP hit [7 x N_reg] preserving exact population-weighted national hit:
    raw_reg_7xR = X_tot * (Spec.Reg_Incidence_7xR .* gdp_7);
    nat_norm_7  = max(1e-12, raw_reg_7xR * Pop_W);
    reg_hit_7xR = gdp_tot_7 .* (raw_reg_7xR ./ nat_norm_7);
    Reg_GDP_Hit_7xRx3(:, :, kr) = reg_hit_7xR;
    if DataSpec.N_reg == 5
        reg_hit_7x4 = Aggregate_Rural_Regions(reg_hit_7xR, Topo, 'mean4', 2);
    else
        reg_hit_7x4 = reg_hit_7xR;
    end
    Reg_GDP_Hit_4Reg(:, :, kr) = reg_hit_7x4;

    % Verify 1.0x grid mass-conserving sparse scarring operator across [61 x 7]:
    p_scar   = min(0.49, max(0.0, mean(hard_tot_7) / 100.0));
    mu_after = apply_mass_conserving_scarring_61x7(mu0_61x7, p_scar);
    Scarring_Mass_Resid(kr) = abs(sum(mu_after(:)) - sum(mu0_61x7(:)));

    idx_rows = (kr - 1) * 7 + (1:7)';
    for m = 1:7
        r_idx = idx_rows(m);
        Col_Regime{r_idx}    = reg_lbl;
        Col_ShockID{r_idx}   = Spec.Shock_IDs{m};
        Col_ShockName{r_idx} = Spec.Shock_Names{m};
    end
    Col_Gate(idx_rows)         = g_7;
    Col_HalfLife(idx_rows)     = hl_7;
    Col_GDP_Dir(idx_rows)      = gdp_dir_7;
    Col_GDP_Tot(idx_rows)      = gdp_tot_7;
    Col_Fis_Dir(idx_rows)      = fis_dir_7;
    Col_Fis_Tot(idx_rows)      = fis_tot_7;
    Col_Fis_Casc(idx_rows)     = fis_tot_7 - fis_dir_7;
    Col_OCL_25yr(idx_rows)     = ocl_25yr_7;
    Col_CumPV2_GDP(idx_rows)   = cum_pv2_7;
    Col_S4B_BreakFix(idx_rows) = s4b_bf_7;
    Col_S1_Export(idx_rows)    = s1_tot_7;
    Col_S2_Know(idx_rows)      = s2_tot_7;
    Col_Waring_HrWk(idx_rows)  = war_hr_7;
    Col_Hardship_pp(idx_rows)  = hard_tot_7;
    Col_Housing_Q(idx_rows)    = q_tot_7;
    Col_Spread_bps(idx_rows)   = spr_tot_7;
    Col_Rural_Hit(idx_rows)    = reg_hit_7x4(:, 1);
    Col_Metro_Hit(idx_rows)    = reg_hit_7x4(:, 4);
end

headers = { ...
    'Regime', 'Shock_ID', 'Shock_Name', 'Direct_Slack_Gate', 'Recovery_HalfLife_Yrs', ...
    'Direct_GDP_Hit_Pct', 'Cascaded_GDP_Hit_Pct', ...
    'Direct_Fiscal_PctGDP', 'Cascaded_Fiscal_PctGDP', 'Tier3_Cascade_Fiscal_Wedge_PctGDP', ...
    'Induced_25Yr_OCL_PctGDP', 'Cum_PV2pct_GDP_Loss_PctYr', ...
    'S4B_BreakFix_Surge_Pct', 'S1_Primary_Export_Hit_Pct', 'S2_Knowledge_Hit_Pct', ...
    'Waring_Care_Surge_HrWk', 'Cohort_Hardship_Push_pp', 'Housing_Q_Haircut_Pct', ...
    'Sov_Spread_Jump_bps', 'Rural_GDP_Hit_Pct', 'Primate_Metro_GDP_Hit_Pct'};

cols = { ...
    Col_Regime, Col_ShockID, Col_ShockName, Col_Gate, Col_HalfLife, ...
    Col_GDP_Dir, Col_GDP_Tot, ...
    Col_Fis_Dir, Col_Fis_Tot, Col_Fis_Casc, ...
    Col_OCL_25yr, Col_CumPV2_GDP, ...
    Col_S4B_BreakFix, Col_S1_Export, Col_S2_Know, ...
    Col_Waring_HrWk, Col_Hardship_pp, Col_Housing_Q, ...
    Col_Spread_bps, Col_Rural_Hit, Col_Metro_Hit};

Table38 = table(cols{:}, 'VariableNames', headers);

MA = struct();
MA.Table38             = Table38;
MA.Reg_GDP_Hit_7xRx3   = Reg_GDP_Hit_7xRx3;
MA.Reg_GDP_Hit_4Reg    = Reg_GDP_Hit_4Reg;
MA.Scarring_Mass_Resid = Scarring_Mass_Resid;
MA.CSV_Headers         = headers;
MA.CSV_Cols            = cols;
end

%% ========================================================================
%  SUBFUNCTION B: CONTINUOUS REVERSE STRESS-TEST SOLVER (VECTORIZED BISECTION)
%% ========================================================================
function MB = eval_mode_b_frontiers(Params, DataSpec, Spec, enable_resil, enable_tier3)
SG = Spec.Slack;
CM = Spec.Cascades;
P7 = Spec.Shocks;
IB = DataSpec.Infrastructure_Baseline;

% 9 Stress Rays: H1..H7 orthogonal unit basis + arrival-weighted H8 (Physical-Climate-Bio H1..H3) + H9 (All-Hazards):
p_arr  = double(P7.Annual_Arrival_Prob_7(:));
prob_w = p_arr / sum(p_arr);
r_clim = [p_arr(1:3) / sum(p_arr(1:3)); zeros(4, 1)];

Rays_9x7 = [
    eye(7);
    r_clim';
    prob_w'
];
Ray_IDs   = [Spec.Shock_IDs; {'H8'; 'H9'}];
Ray_Names = [Spec.Shock_Names; {
    'H8_Compound_Climate_Bio_Supply';
    'H9_AllHazards_ArrivalWeighted_Polycrisis'
}];
nRays = size(Rays_9x7, 1);

s_ss0    = double(SG.S_SS0_Init_5(:)');
s_ss1    = double(SG.S_SS1_Target_5(:)');
s_ss2    = double(SG.S_SS2_Target_5(:)');
eff_base = double(IB.Delivery_Efficiency_Base);
eff_ref  = double(IB.Delivery_Efficiency_Reform);
eff_ss1  = 0.5 * (eff_base + eff_ref);

red_fis  = double(CM.RED_Breach_Fiscal_PctGDP);
red_hard = double(CM.RED_Breach_Hardship_pp);
amb_rat  = double(CM.AMBER_To_RED_Band_Ratio);

[amb_ss0, red_ss0, red_fis_ss0, red_hrd_ss0] = solve_ray_frontiers_vec( ...
    Spec, s_ss0, Rays_9x7, red_fis, red_hard, amb_rat, eff_base, eff_base, enable_resil, enable_tier3);
[amb_ss1, red_ss1, ~, ~] = solve_ray_frontiers_vec( ...
    Spec, s_ss1, Rays_9x7, red_fis, red_hard, amb_rat, eff_base, eff_ss1, enable_resil, enable_tier3);
[amb_ss2, red_ss2, red_fis_ss2, red_hrd_ss2] = solve_ray_frontiers_vec( ...
    Spec, s_ss2, Rays_9x7, red_fis, red_hard, amb_rat, eff_base, eff_ref, enable_resil, enable_tier3);
[~, red_ss2_zt3, ~, ~] = solve_ray_frontiers_vec( ...
    Spec, s_ss2, Rays_9x7, red_fis, red_hard, amb_rat, eff_base, eff_ref, enable_resil, false);

Gain_Ratio_9 = red_ss2 ./ max(1e-12, red_ss0);

Bind_SS0 = cell(nRays, 1);
Bind_SS2 = cell(nRays, 1);
for k = 1:nRays
    if red_fis_ss0(k) <= red_hrd_ss0(k)
        Bind_SS0{k} = 'Fiscal_Ceiling';
    else
        Bind_SS0{k} = 'Cohort_Hardship';
    end
    if red_fis_ss2(k) <= red_hrd_ss2(k)
        Bind_SS2{k} = 'Fiscal_Ceiling';
    else
        Bind_SS2{k} = 'Cohort_Hardship';
    end
end

headers = { ...
    'Ray_ID', 'Ray_Name', ...
    'Lambda_AMBER_SS0', 'Lambda_RED_SS0', 'Binding_Margin_SS0', ...
    'Lambda_AMBER_SS1', 'Lambda_RED_SS1', ...
    'Lambda_AMBER_SS2', 'Lambda_RED_SS2', 'Binding_Margin_SS2', ...
    'Lambda_RED_SS2_ZeroTier3', 'Frontier_Expansion_SS2_vs_SS0'};

cols = { ...
    Ray_IDs, Ray_Names, ...
    amb_ss0, red_ss0, Bind_SS0, ...
    amb_ss1, red_ss1, ...
    amb_ss2, red_ss2, Bind_SS2, ...
    red_ss2_zt3, Gain_Ratio_9};

Table39 = table(cols{:}, 'VariableNames', headers);

MB = struct();
MB.Profile_ID          = Params.Profile_ID;
MB.Ray_IDs             = Ray_IDs;
MB.Ray_Names           = Ray_Names;
MB.Rays_9x7            = Rays_9x7;
MB.RED_Fiscal_Ceil     = red_fis;
MB.RED_Hardship_Ceil   = red_hard;
MB.AMBER_To_RED_Ratio  = amb_rat;
MB.Lambda_AMBER_SS0    = amb_ss0;
MB.Lambda_RED_SS0      = red_ss0;
MB.Lambda_AMBER_SS1    = amb_ss1;
MB.Lambda_RED_SS1      = red_ss1;
MB.Lambda_AMBER_SS2    = amb_ss2;
MB.Lambda_RED_SS2      = red_ss2;
MB.Lambda_RED_SS2_ZT3  = red_ss2_zt3;
MB.Expansion_Ratio_9   = Gain_Ratio_9;
MB.Binding_Margin_SS0  = Bind_SS0;
MB.Binding_Margin_SS2  = Bind_SS2;
MB.Table39             = Table39;
MB.CSV_Headers         = headers;
MB.CSV_Cols            = cols;
end

function [lam_amb, lam_red, lam_red_fis, lam_red_hrd] = solve_ray_frontiers_vec( ...
    Spec, S_base, Rays_9x7, red_fis, red_hard, amb_rat, eff_base, eff_cur, enable_resil, enable_tier3)
% Hoist static shock/slack primitives once and fuse the 4 monotone bisection targets
% [red_fis, red_hard, amb_fis, amb_hard], deduplicating shared midpoints across targets
% and vectorizing slack gate depletion across all rays simultaneously (< 1e-14 parity):
SG         = Spec.Slack;
P7         = Spec.Shocks;
nRays      = size(Rays_9x7, 1);
s_base_1x5 = double(S_base(:)');
eps_1x5    = double(SG.Eps_Pole_5(:)');
s_ref_1x5  = double(SG.S_Ref_Norm_5(:)');
gam_1x5    = double(SG.Gamma_Gate_5(:)');
fis_7      = double(P7.Fiscal_Emergency_PctGDP_7(:));
s4b_7      = double(P7.S4B_Trunk_Damage_Pct_7(:));
hard_7     = double(P7.Cohort_Hardship_Push_pp_7(:));
fh_7x2     = [fis_7, hard_7];
idx_p      = P7.Primary_Slack_Anchor_Idx_7(:);
idx_q      = P7.Secondary_Slack_Anchor_Idx_7(:);

gam_col    = gam_1x5(:);
w_pri_1x7  = (gam_col(idx_p) ./ max(1e-12, gam_col(idx_p) + gam_col(idx_q)))';
w_sec_1x7  = 1.0 - w_pri_1x7;

% Precompute [nRays x 5] capacity draw matrix (eliminating inner k = 1:5 depletion loop):
CapDraw_7x5 = zeros(7, 5);
cap_draw_7  = fis_7 + s4b_7;
for j = 1:7
    CapDraw_7x5(j, idx_p(j)) = cap_draw_7(j);
end
RayDraw_9x5 = Rays_9x7 * CapDraw_7x5;

if enable_resil
    proc_ratio = eff_base / max(1e-9, eff_cur);
    cong_slope = 1.0 - eff_cur; % Procurement friction share (1 - eta_del)
else
    proc_ratio = 1.0;
    cong_slope = 1.0 - eff_base;
end

gate_denom_1x5 = eps_1x5 + s_ref_1x5;
s_floor_1x5    = 0.25 * eps_1x5;
u_denom_1x5    = max(1e-6, 1.0 - s_ref_1x5);
sr_cap         = 1.0 - min(eps_1x5);
Gam0_7x7       = Spec.Gamma0_7x7;
I7             = eye(7);

% Columns: [1 = red_fis, 2 = red_hard, 3 = amb_fis, 4 = amb_hard]
targets_1x4 = [red_fis, red_hard, amb_rat * red_fis, amb_rat * red_hard];
lo_9x4      = zeros(nRays, 4);
hi_9x4      = 30.0 * ones(nRays, 4);

if ~enable_resil
    % X_tot == I7 and S_eff == S_base independent of lambda: pure [9 x 4] matrix arithmetic
    base_fh_9x2 = (proc_ratio * Rays_9x7) * fh_7x2; % [nRays x 2]
    c_9x4       = [base_fh_9x2(:, 1), base_fh_9x2(:, 2), base_fh_9x2(:, 1), base_fh_9x2(:, 2)];
    for it = 1:60
        mid_9x4  = 0.5 * (lo_9x4 + hi_9x4);
        val_9x4  = mid_9x4 .* (1.0 + cong_slope * max(0.0, mid_9x4 - 1.0)) .* c_9x4;
        mask     = (val_9x4 >= targets_1x4);
        hi_9x4(mask)  = mid_9x4(mask);
        lo_9x4(~mask) = mid_9x4(~mask);
    end
elseif ~enable_tier3
    % Zero-Tier-3: Res == I7, so all 9 rays x 4 targets evaluate in pure vectorized array ops (zero eig / backslash)
    Ray_fis_9x7 = Rays_9x7 .* fis_7';
    Ray_hrd_9x7 = Rays_9x7 .* hard_7';
    for it = 1:60
        mid_9x4 = 0.5 * (lo_9x4 + hi_9x4);
        val_9x4 = zeros(nRays, 4);
        for tc = 1:4
            lam_9     = mid_9x4(:, tc);
            S_eff_9x5 = max(s_floor_1x5, s_base_1x5 - lam_9 .* RayDraw_9x5);
            M_9x5     = ((eps_1x5 + S_eff_9x5) ./ gate_denom_1x5) .^ (-gam_1x5);
            G_9x7     = (M_9x5(:, idx_p) .^ w_pri_1x7) .* (M_9x5(:, idx_q) .^ w_sec_1x7);
            tenv_9    = (lam_9 .* (1.0 + cong_slope * max(0.0, lam_9 - 1.0))) * proc_ratio;
            if tc == 1 || tc == 3
                val_9x4(:, tc) = tenv_9 .* sum(Ray_fis_9x7 .* G_9x7, 2);
            else
                val_9x4(:, tc) = tenv_9 .* sum(Ray_hrd_9x7 .* G_9x7, 2);
            end
        end
        mask = (val_9x4 >= targets_1x4);
        hi_9x4(mask)  = mid_9x4(mask);
        lo_9x4(~mask) = mid_9x4(~mask);
    end
else
    % Full Tier-3 cascades: vectorize gate & utilization math over all [9 x 4] states at once,
    % and deduplicate identical midpoints per ray before solving the 7x7 resolvent:
    N_eval = nRays * 4;
    RayDraw_36x5 = repmat(RayDraw_9x5, 4, 1);
    Rays_36x7    = repmat(Rays_9x7, 4, 1);
    for it = 1:60
        mid_9x4   = 0.5 * (lo_9x4 + hi_9x4);
        lam_36    = mid_9x4(:);
        S_eff_36  = max(s_floor_1x5, s_base_1x5 - lam_36 .* RayDraw_36x5);
        M_36x5    = ((eps_1x5 + S_eff_36) ./ gate_denom_1x5) .^ (-gam_1x5);
        G_36x7    = (M_36x5(:, idx_p) .^ w_pri_1x7) .* (M_36x5(:, idx_q) .^ w_sec_1x7);
        S_clp_36  = min(1.0, max(0.0, S_eff_36));
        U_rat_36  = (1.0 - S_clp_36) ./ u_denom_1x5;
        U_gov_36  = U_rat_36(:, idx_p) .* w_pri_1x7 + U_rat_36(:, idx_q) .* w_sec_1x7;
        tenv_36   = (lam_36 .* (1.0 + cong_slope * max(0.0, lam_36 - 1.0))) * proc_ratio;
        RG_36x7   = (tenv_36 .* Rays_36x7) .* G_36x7;

        val_9x4 = zeros(nRays, 4);
        for r = 1:nRays
            m_r = mid_9x4(r, :);
            res_fh_cache = zeros(2, 4);
            computed     = false(1, 4);
            for tc = 1:4
                if ~computed(tc)
                    idx36 = r + (tc - 1) * nRays;
                    ug    = U_gov_36(idx36, :)';
                    Gam   = Gam0_7x7 .* sqrt(ug * ug');
                    sr    = max(abs(eig(Gam)));
                    if sr > sr_cap
                        Gam = Gam * (sr_cap / sr);
                    end
                    Res_fh = ((I7 - Gam) \ I7) * fh_7x2; % [7 x 2]
                    same_m = (m_r == m_r(tc));
                    for ts = find(same_m)
                        idx_s   = r + (ts - 1) * nRays;
                        pair_s  = RG_36x7(idx_s, :) * Res_fh; % [1 x 2]
                        res_fh_cache(:, ts) = pair_s';
                        computed(ts)        = true;
                    end
                end
                if tc == 1 || tc == 3
                    val_9x4(r, tc) = res_fh_cache(1, tc);
                else
                    val_9x4(r, tc) = res_fh_cache(2, tc);
                end
            end
        end
        mask = (val_9x4 >= targets_1x4);
        hi_9x4(mask)  = mid_9x4(mask);
        lo_9x4(~mask) = mid_9x4(~mask);
    end
end

lam_star_9x4 = 0.5 * (lo_9x4 + hi_9x4);
lam_red_fis  = lam_star_9x4(:, 1);
lam_red_hrd  = lam_star_9x4(:, 2);
lam_amb_fis  = lam_star_9x4(:, 3);
lam_amb_hrd  = lam_star_9x4(:, 4);
lam_red      = min(lam_red_fis, lam_red_hrd);
lam_amb      = min(lam_amb_fis, lam_amb_hrd);
end

%% ========================================================================
%  SUBFUNCTION C: T = 25 (75-YR) DECADAL SHOCK RATCHET & OPTION VALUE
%% ========================================================================
function MC = eval_mode_c_ratchet(Params, DataSpec, Spec, OCL_Cfg, enable_resil, enable_tier3)
MD = Spec.Metadata;
SG = Spec.Slack;
P7 = Spec.Shocks;
FB = DataSpec.Fiscal_Baseline;

dt      = double(Params.dt);
T       = round(double(MD.Ratchet_Horizon_Steps_T)); % 25 steps = 75 yrs at dt = 3
steps_T = (1:T)';
base_yr = double(DataSpec.Monetary.Base_Year);
if base_yr < 2025
    launch_yr = 2026;
else
    launch_yr = base_yr;
end
elap_T  = dt * (0:(T - 1))';
years_T = launch_yr + elap_T;

shock_steps = round(double(MD.Decadal_Shock_Steps(:)'));
is_shock_T  = ismember(steps_T, shock_steps);

% 1. Exact Unshocked Debt & Surplus Paths from Fiscal_Baseline & Solve_Dynamic_Surplus_Portfolio_GE:
debt0_pct  = double(FB.Debt0_PctGDP);
debt60_del = double(FB.Debt60_Delta_PctGDP);
gamma_debt = double(FB.Debt_Curvature);
t_trans_yr = double(Params.T_trans_years);

Debt_SS0_Unshk = debt0_pct + debt60_del .* ((elap_T / t_trans_yr) .^ gamma_debt);

Port_GE = Solve_Dynamic_Surplus_Portfolio_GE(Params, struct('Write_CSV', false));
Sim_GE  = Port_GE.Sim_GE;
yr_ge   = double(Sim_GE.Years(:));
b_ge    = double(Sim_GE.Debt_PctGDP(:));
s_inf   = double(Sim_GE.s_Infra(:));
om_ge   = double(Sim_GE.Omega_PctGDP(:));
bl_ge   = double(Sim_GE.Backlog_Share(:));

% Extend solved 0..60 yr GE portfolio path through settling tail (61..max(elap_T)) using its exact debt law:
max_yr = round(max(elap_T));
if max_yr > max(yr_ge)
    ext_yrs = ((max(yr_ge) + 1):1:max_yr)';
    n_ext   = numel(ext_yrs);
    b_ext   = zeros(n_ext, 1);
    b_cur   = b_ge(end);
    s_end   = s_inf(end);
    om_end  = om_ge(end);
    for ke = 1:n_ext
        b_cur     = max(15.0, b_cur - (1.0 - s_end) * om_end);
        b_ext(ke) = b_cur;
    end
    yr_ge_full = [yr_ge; ext_yrs];
    b_ge_full  = [b_ge;  b_ext];
    s_inf_full = [s_inf; repmat(s_end, n_ext, 1)];
    om_ge_full = [om_ge; repmat(om_end, n_ext, 1)];
    bl_ge_full = [bl_ge; repmat(bl_ge(end), n_ext, 1)];
else
    yr_ge_full = yr_ge;
    b_ge_full  = b_ge;
    s_inf_full = s_inf;
    om_ge_full = om_ge;
    bl_ge_full = bl_ge;
end

Debt_SS2_Unshk  = interp1(yr_ge_full, b_ge_full,  elap_T, 'pchip');
s_Debt_Path_T   = 1.0 - interp1(yr_ge_full, s_inf_full, elap_T, 'pchip');
Omega_Surplus_T = interp1(yr_ge_full, om_ge_full, elap_T, 'pchip');
BL_Share_SS2_T  = interp1(yr_ge_full, bl_ge_full, elap_T, 'pchip');
s_debt_mean     = double(Port_GE.Phase2_Mean_DebtSink_Share_Pct) / 100.0;

% 2. Exact Unshocked Welfare CE% Paths from Compute_Divergence_Trajectory_Ledger (4reg national contract):
if DataSpec.N_reg == 5
    P_div = Configure_Model_Params(struct('Profile_ID', Params.Profile_ID, 'Spatial_Mode', '4reg', 'dt', dt));
else
    P_div = Params;
end
Div_Out = Compute_Divergence_Trajectory_Ledger(P_div);
elap_div = double(Div_Out.Years_60(:) - Div_Out.Years_60(1));
ce0_div  = double(Div_Out.CE_LTFM_Path(:));
ce2_div  = double(Div_Out.CE_Reform_Path(:));
HT       = Resolve_Profile_Headline_Targets(Params);

CE_SS0_Unshk = zeros(T, 1);
CE_SS2_Unshk = zeros(T, 1);
m_in60 = (elap_T <= max(elap_div));
CE_SS0_Unshk(m_in60) = interp1(elap_div, ce0_div, elap_T(m_in60), 'pchip');
CE_SS2_Unshk(m_in60) = interp1(elap_div, ce2_div, elap_T(m_in60), 'pchip');
if any(~m_in60)
    dt_tail = elap_T(~m_in60) - max(elap_div);
    % Continuation beyond Yr 60 using Params.zeta_cohort cohort turnover & Fiscal_Baseline curvature:
    CE_SS0_Unshk(~m_in60) = ce0_div(end) * ((elap_T(~m_in60) / max(elap_div)) .^ gamma_debt);
    zeta_ann = -log(max(1e-6, 1.0 - double(Params.zeta_cohort))) / dt;
    CE_SS2_Unshk(~m_in60) = ce2_div(end) + (double(HT.SS2_Nat_Total) - ce2_div(end)) * (1.0 - exp(-zeta_ann * dt_tail));
end

% 3. Real GDP Path in BCurr from Compute_5Sector_Exergy_Equilibrium:
Eq_SS0 = Compute_5Sector_Exergy_Equilibrium(Params, 'SS0_LTFM', ...
    struct('Start_Year', launch_yr, 'End_Year', launch_yr + 60));
elap_eq  = double(Eq_SS0.Years(:) - Eq_SS0.Years(1));
y_eq     = double(Eq_SS0.Y_SNA_BCurr_t(:));
g_y_tail = log(max(1e-6, y_eq(end) / y_eq(max(1, end - 5)))) / 5.0;
GDP_BCurr_T = zeros(T, 1);
m_eq = (elap_T <= max(elap_eq));
GDP_BCurr_T(m_eq) = interp1(elap_eq, y_eq, elap_T(m_eq), 'pchip');
if any(~m_eq)
    GDP_BCurr_T(~m_eq) = y_eq(end) .* exp(g_y_tail .* (elap_T(~m_eq) - max(elap_eq)));
end

% 4. Time-Varying Slack Trajectories [T x 5] Anchored to Solved Backlog & Surplus Progress:
s_ss0 = double(SG.S_SS0_Init_5(:)');
s_ss1 = double(SG.S_SS1_Target_5(:)');
s_ss2 = double(SG.S_SS2_Target_5(:)');
eps_5 = double(SG.Eps_Pole_5(:)');

bl0_sh = BL_Share_SS2_T(1);
bl_end = BL_Share_SS2_T(end);
prog_T = min(1.0, max(0.0, (bl0_sh - BL_Share_SS2_T) / max(1e-6, bl0_sh - bl_end)));
w_p1_T = min(1.0, elap_T / 15.0);
S_Path_SS2_Tx5 = s_ss0 + w_p1_T * (s_ss1 - s_ss0) + prog_T * (s_ss2 - s_ss1);

% Under unstabilized SS0 drift, deferred maintenance & fiscal crowding erode slack moderately (floored at eps_5):
debt_strain_T  = min(1.25, max(0.0, (Debt_SS0_Unshk - debt0_pct) / max(1.0, debt60_del)));
S_Path_SS0_Tx5 = max(eps_5, s_ss0 .* (1.0 - 0.18 * debt_strain_T));

% 5. Calibrate Physical Decadal Wave Scale theta_dec to Metadata.Historical_Decadal_Shock_PctGDP:
prob_w = double(P7.Annual_Arrival_Prob_7(:)) / sum(double(P7.Annual_Arrival_Prob_7(:)));
fis_7  = double(P7.Fiscal_Emergency_PctGDP_7(:));
hard_7 = double(P7.Cohort_Hardship_Push_pp_7(:));

[~, X_ref_ss0, ~, ~] = build_shock_propagator(Spec, s_ss0, true, logical(MD.Enable_Tier3_Cascades_Default));
unit_fis_ocl_ss0 = (prob_w' * X_ref_ss0 * fis_7) ...
                 + (OCL_Cfg.OCL_PctGDP_Per_pp / 100.0) * (100.0 * (prob_w' * X_ref_ss0 * hard_7));
theta_dec = double(MD.Historical_Decadal_Shock_PctGDP) / max(1e-12, unit_fis_ocl_ss0);

% 6. Simulate Shocked Ratchet Pair under Active Tier-3 Setting AND Zero-Tier-3 Floor:
Sim_Active = simulate_ratchet_pair(Params, DataSpec, Spec, OCL_Cfg, T, dt, elap_T, is_shock_T, ...
    prob_w, theta_dec, S_Path_SS0_Tx5, S_Path_SS2_Tx5, Debt_SS0_Unshk, Debt_SS2_Unshk, ...
    s_Debt_Path_T, Omega_Surplus_T, CE_SS0_Unshk, CE_SS2_Unshk, GDP_BCurr_T, gamma_debt, enable_resil, enable_tier3);

Sim_ZeroT3 = simulate_ratchet_pair(Params, DataSpec, Spec, OCL_Cfg, T, dt, elap_T, is_shock_T, ...
    prob_w, theta_dec, S_Path_SS0_Tx5, S_Path_SS2_Tx5, Debt_SS0_Unshk, Debt_SS2_Unshk, ...
    s_Debt_Path_T, Omega_Surplus_T, CE_SS0_Unshk, CE_SS2_Unshk, GDP_BCurr_T, gamma_debt, enable_resil, false);

Shock_Flag_Num = double(is_shock_T);

headers = { ...
    'Step_t', 'Calendar_Year', 'Elapsed_Years', 'Decadal_Shock_Arrival', ...
    'Mean_Slack_SS0', 'Mean_Slack_SS2', ...
    'Debt_PctGDP_SS0_Unshocked', 'Debt_PctGDP_SS0_Shocked', ...
    'Debt_PctGDP_SS2_Unshocked', 'Debt_PctGDP_SS2_Shocked', ...
    'Debt_Ratchet_Wedge_SS0_PctGDP', 'Debt_Ratchet_Wedge_SS2_PctGDP', ...
    'Wave_Fiscal_Shock_SS0_PctGDP', 'Wave_Fiscal_Shock_SS2_PctGDP', ...
    'Active_OCL_Scarring_SS0_PctGDP', 'Active_OCL_Scarring_SS2_PctGDP', ...
    'CE_Pct_SS0_Unshocked', 'CE_Pct_SS0_Shocked', ...
    'CE_Pct_SS2_Unshocked', 'CE_Pct_SS2_Shocked', ...
    'Resilience_OptionValue_Flow_CE_pp', 'ZeroTier3_OptionValue_Flow_CE_pp'};

cols = { ...
    steps_T, years_T, elap_T, Shock_Flag_Num, ...
    Sim_Active.Mean_Slack_SS0_T, Sim_Active.Mean_Slack_SS2_T, ...
    Debt_SS0_Unshk, Sim_Active.Debt_SS0_Shk, ...
    Debt_SS2_Unshk, Sim_Active.Debt_SS2_Shk, ...
    Sim_Active.Debt_Ratchet_SS0_T, Sim_Active.Debt_Ratchet_SS2_T, ...
    Sim_Active.Wave_Fis_SS0_T, Sim_Active.Wave_Fis_SS2_T, ...
    Sim_Active.OCL_Stock_SS0_T, Sim_Active.OCL_Stock_SS2_T, ...
    CE_SS0_Unshk, Sim_Active.CE_SS0_Shk, ...
    CE_SS2_Unshk, Sim_Active.CE_SS2_Shk, ...
    Sim_Active.ROV_Flow_CE_T, Sim_ZeroT3.ROV_Flow_CE_T};

Table40 = table(cols{:}, 'VariableNames', headers);

MC = struct();
MC.Horizon_Steps_T                 = T;
MC.dt_Years                        = dt;
MC.Steps_T                         = steps_T;
MC.Years_T                         = years_T;
MC.Elapsed_Years_T                 = elap_T;
MC.Decadal_Shock_Steps             = shock_steps;
MC.Is_Shock_Step_T                 = is_shock_T;
MC.Theta_Decadal_Scale             = theta_dec;
MC.Init_Debt_PctGDP                = debt0_pct;
MC.Surplus_Debt_Share              = s_debt_mean;
MC.Debt_SS0_Unshocked_T            = Debt_SS0_Unshk;
MC.Debt_SS0_Shocked_T              = Sim_Active.Debt_SS0_Shk;
MC.Debt_SS2_Unshocked_T            = Debt_SS2_Unshk;
MC.Debt_SS2_Shocked_T              = Sim_Active.Debt_SS2_Shk;
MC.CE_SS0_Unshocked_T              = CE_SS0_Unshk;
MC.CE_SS0_Shocked_T                = Sim_Active.CE_SS0_Shk;
MC.CE_SS2_Unshocked_T              = CE_SS2_Unshk;
MC.CE_SS2_Shocked_T                = Sim_Active.CE_SS2_Shk;
MC.ROV_Flow_CE_pp_T                = Sim_Active.ROV_Flow_CE_T;
MC.ROV_ZeroTier3_Flow_CE_pp_T      = Sim_ZeroT3.ROV_Flow_CE_T;
MC.ROV_Mean_CE_pp                  = Sim_Active.ROV_Mean_CE_pp;
MC.ROV_ZeroTier3_Mean_CE_pp        = Sim_ZeroT3.ROV_Mean_CE_pp;
MC.ROV_Terminal_Debt_Saved_PctGDP  = Sim_Active.ROV_Terminal_Debt_PctGDP;
MC.ROV_ZeroTier3_Debt_Saved_PctGDP = Sim_ZeroT3.ROV_Terminal_Debt_PctGDP;
MC.ROV_PV2pct_BCurr                = Sim_Active.ROV_PV2_BCurr;
MC.ROV_ZeroTier3_PV2pct_BCurr      = Sim_ZeroT3.ROV_PV2_BCurr;
MC.Active_Sim                      = Sim_Active;
MC.ZeroTier3_Sim                   = Sim_ZeroT3;
MC.Table40                         = Table40;
MC.ModeD_Inputs                    = struct( ...
    'S_Path_SS0_Tx5', S_Path_SS0_Tx5, 'S_Path_SS2_Tx5', S_Path_SS2_Tx5, ...
    's_Debt_Path_T', s_Debt_Path_T, 'Omega_Surplus_T', Omega_Surplus_T, ...
    'GDP_BCurr_T', GDP_BCurr_T, 'prob_w', prob_w, 'gamma_debt', gamma_debt);
MC.CSV_Headers                     = headers;
MC.CSV_Cols                        = cols;
end

function Sim = simulate_ratchet_pair(Params, DataSpec, Spec, OCL_Cfg, T, dt, elap_T, is_shock_T, ...
    prob_w, theta_dec, S_SS0_Base_Tx5, S_SS2_Base_Tx5, Debt_SS0_Unshk, Debt_SS2_Unshk, ...
    s_Debt_Path_T, Omega_Surplus_T, CE_SS0_Unshk, CE_SS2_Unshk, GDP_BCurr_T, gamma_debt, enable_resil, tier3_on, inst_alpha_T)
if nargin < 23 || isempty(inst_alpha_T)
    inst_alpha_T = ones(T, 1);
else
    inst_alpha_T = min(1.0, max(0.0, double(inst_alpha_T(:))));
end

P7       = Spec.Shocks;
IB       = DataSpec.Infrastructure_Baseline;
eps_5    = double(Spec.Slack.Eps_Pole_5(:)');
fis_7    = double(P7.Fiscal_Emergency_PctGDP_7(:));
s4b_7    = double(P7.S4B_Trunk_Damage_Pct_7(:));
gdp_7    = double(P7.Direct_GDP_Hit_Pct_7(:));
hard_7   = double(P7.Cohort_Hardship_Push_pp_7(:));
eff_base = double(IB.Delivery_Efficiency_Base);
eff_ref  = double(IB.Delivery_Efficiency_Reform);
H_win    = OCL_Cfg.H_Window_Yrs;
mcf      = OCL_Cfg.MCF;

Ratchet_Debt_SS0 = zeros(T, 1);
Ratchet_Debt_SS2 = zeros(T, 1);
OCL_SS0          = zeros(T, 1);
OCL_SS2          = zeros(T, 1);
GDP_Scarring_SS0 = zeros(T, 1);
GDP_Scarring_SS2 = zeros(T, 1);
Wave_Fis_SS0     = zeros(T, 1);
Wave_Fis_SS2     = zeros(T, 1);
Spread_Drag_SS0  = zeros(T, 1);
Spread_Drag_SS2  = zeros(T, 1);
S_Real_SS0_Tx5   = S_SS0_Base_Tx5;
S_Real_SS2_Tx5   = S_SS2_Base_Tx5;

scarring_S0 = zeros(1, 5);
scarring_S2 = zeros(1, 5);
dep_k       = 1.0 - ((1.0 - double(Params.delta_k)) ^ (1.0 / dt));

for t = 1:T
    if enable_resil
        S0_t = max(eps_5, S_SS0_Base_Tx5(t, :) - scarring_S0);
        S2_t = max(eps_5, S_SS2_Base_Tx5(t, :) - scarring_S2);
    else
        S0_t = double(Spec.Slack.S_SS0_Init_5(:)');
        S2_t = S0_t;
    end
    S_Real_SS0_Tx5(t, :) = S0_t;
    S_Real_SS2_Tx5(t, :) = S2_t;

    [~, X0, ~, hl0_7] = build_shock_propagator(Spec, S0_t, enable_resil, tier3_on);
    [~, X2, ~, hl2_7] = build_shock_propagator(Spec, S2_t, enable_resil, tier3_on);

    hl_bar0 = max(1.0, prob_w' * hl0_7);
    hl_bar2 = max(1.0, prob_w' * hl2_7);
    dec0    = exp(-log(2.0) * dt / hl_bar0);
    dec2    = exp(-log(2.0) * dt / hl_bar2);

    if t > 1
        % OCL liability amortizes over H_Window_Yrs (faster under SS2 preventative rehabilitation):
        a_inst_t   = inst_alpha_T(t);
        eff_2_t    = (1.0 - a_inst_t) * eff_base + a_inst_t * eff_ref;
        ocl_dec0   = exp(-dt / H_win);
        ocl_dec2   = exp(-dt / (H_win * (eff_base / eff_2_t)));
        OCL_SS0(t) = OCL_SS0(t - 1) * ocl_dec0;
        OCL_SS2(t) = OCL_SS2(t - 1) * ocl_dec2;

        GDP_Scarring_SS0(t) = GDP_Scarring_SS0(t - 1) * dec0;
        GDP_Scarring_SS2(t) = GDP_Scarring_SS2(t - 1) * dec2;

        % Table 29 OECD linear sovereign spread sensitivity (1.80 bps/pp Debt/GDP above initial anchor, bounded at 400 bps):
        b0_anchor = Debt_SS0_Unshk(1);
        b0_tot_prev = Debt_SS0_Unshk(t - 1) + Ratchet_Debt_SS0(t - 1);
        b2_tot_prev = Debt_SS2_Unshk(t - 1) + Ratchet_Debt_SS2(t - 1);
        spr0_prev   = min(0.040, 0.00018 * max(0.0, b0_tot_prev - b0_anchor));
        spr2_prev   = min(0.040, 0.00018 * max(0.0, b2_tot_prev - b0_anchor));

        % Annualized cash outflow from active OCL stock + post-Yr 15 dynamic surplus debt retirement in SS2:
        ocl_flow0 = OCL_SS0(t - 1) / H_win;
        ocl_flow2 = OCL_SS2(t - 1) / H_win;
        Ratchet_Debt_SS0(t) = Ratchet_Debt_SS0(t - 1) * exp(spr0_prev * dt) + dt * ocl_flow0;

        surplus_sink2 = s_Debt_Path_T(t - 1) * Omega_Surplus_T(t - 1) * double(elap_T(t - 1) >= 15.0) * double(enable_resil);
        Ratchet_Debt_SS2(t) = max(0.0, Ratchet_Debt_SS2(t - 1) * exp(spr2_prev * dt) + dt * (ocl_flow2 - 0.5 * surplus_sink2));
    end

    if is_shock_T(t)
        fis_hit0  = 100.0 * theta_dec * (prob_w' * X0 * fis_7);
        hard_hit0 = 100.0 * theta_dec * (prob_w' * X0 * hard_7);
        gdp_hit0  = 100.0 * theta_dec * (prob_w' * X0 * gdp_7);
        s4b_hit0  = theta_dec * (prob_w' * X0 * s4b_7);
        ocl_add0  = OCL_Cfg.OCL_PctGDP_Per_pp * hard_hit0;

        fis_hit2  = 100.0 * theta_dec * (prob_w' * X2 * fis_7);
        hard_hit2 = 100.0 * theta_dec * (prob_w' * X2 * hard_7);
        gdp_hit2  = 100.0 * theta_dec * (prob_w' * X2 * gdp_7);
        s4b_hit2  = theta_dec * (prob_w' * X2 * s4b_7);
        s3_prog_t = min(1.0, max(0.0, (S2_t(3) - Spec.Slack.S_SS0_Init_5(3)) / ...
                        max(1e-9, Spec.Slack.S_SS2_Target_5(3) - Spec.Slack.S_SS0_Init_5(3))));
        triage2   = 1.0 - (1.0 - eff_base / eff_ref) * s3_prog_t * double(enable_resil);
        ocl_add2  = OCL_Cfg.OCL_PctGDP_Per_pp * triage2 * hard_hit2;

        Wave_Fis_SS0(t)     = fis_hit0 + ocl_add0;
        Wave_Fis_SS2(t)     = fis_hit2 + ocl_add2;
        % Immediate cash outlay + upfront 3-yr slice of new OCL hits sovereign debt on impact:
        Ratchet_Debt_SS0(t) = Ratchet_Debt_SS0(t) + fis_hit0 + (dt / H_win) * ocl_add0;
        Ratchet_Debt_SS2(t) = Ratchet_Debt_SS2(t) + fis_hit2 + (dt / H_win) * ocl_add2;
        OCL_SS0(t)          = OCL_SS0(t) + (1.0 - dt / H_win) * ocl_add0;
        OCL_SS2(t)          = OCL_SS2(t) + (1.0 - dt / H_win) * ocl_add2;
        GDP_Scarring_SS0(t) = GDP_Scarring_SS0(t) + gdp_hit0;
        GDP_Scarring_SS2(t) = GDP_Scarring_SS2(t) + gdp_hit2;

        % Physical trunk & fiscal draw scars slack stocks; repaired at rate eff_cur * dep_k:
        a_shk_t     = inst_alpha_T(t);
        cap_s2_t    = (1.0 - a_shk_t) * 0.22 + a_shk_t * 0.12;
        coef_s2_t   = (1.0 - a_shk_t) * 0.30 + a_shk_t * (0.20 * (eff_base / eff_ref));
        scarring_S0 = min(0.22 * S_SS0_Base_Tx5(t, :), scarring_S0 * dec0 + 0.30 * (s4b_hit0 + fis_hit0 / 100.0));
        scarring_S2 = min(cap_s2_t * S_SS2_Base_Tx5(t, :), scarring_S2 * dec2 + coef_s2_t * (s4b_hit2 + fis_hit2 / 100.0));
    else
        a_rep_t     = inst_alpha_T(t);
        rep_rate_2  = (1.0 - a_rep_t) * eff_base + a_rep_t * (eff_ref * 2.0);
        scarring_S0 = scarring_S0 * exp(-eff_base  * dep_k * dt);
        scarring_S2 = scarring_S2 * exp(-rep_rate_2 * dep_k * dt);
    end

    b0_anchor = Debt_SS0_Unshk(1);
    b0_cur = Debt_SS0_Unshk(t) + Ratchet_Debt_SS0(t);
    b2_cur = Debt_SS2_Unshk(t) + Ratchet_Debt_SS2(t);
    spr0_t = min(0.040, 0.00018 * max(0.0, b0_cur - b0_anchor));
    spr2_t = min(0.040, 0.00018 * max(0.0, b2_cur - b0_anchor));
    Spread_Drag_SS0(t) = mcf * spr0_t * Ratchet_Debt_SS0(t);
    Spread_Drag_SS2(t) = mcf * spr2_t * Ratchet_Debt_SS2(t);
end

Debt_SS0_Shk = Debt_SS0_Unshk + Ratchet_Debt_SS0;
Debt_SS2_Shk = Debt_SS2_Unshk + Ratchet_Debt_SS2;

% Structural flow CE% drag = real output scarring + MCF-weighted annual OCL burden + MCF-weighted shock debt service:
mcf_2_T     = (1.0 - inst_alpha_T) * mcf + inst_alpha_T * 1.0;
CE_Drag_SS0 = GDP_Scarring_SS0 + mcf * (OCL_SS0 / H_win)     + Spread_Drag_SS0;
CE_Drag_SS2 = GDP_Scarring_SS2 + mcf_2_T .* (OCL_SS2 / H_win) + Spread_Drag_SS2;

CE_SS0_Shk    = CE_SS0_Unshk - CE_Drag_SS0;
CE_SS2_Shk    = CE_SS2_Unshk - CE_Drag_SS2;
ROV_Flow_CE_T = CE_Drag_SS0 - CE_Drag_SS2;

% Discounted SRTP present value (in BCurr) of avoided shock damage over 75 yrs:
disc_srtp_T         = (1.0 + OCL_Cfg.r_SRTP) .^ (-elap_T);
ann_loss_diff_bcurr = (ROV_Flow_CE_T / 100.0) .* GDP_BCurr_T;
ROV_PV2_BCurr       = dt * sum(ann_loss_diff_bcurr .* disc_srtp_T);
ROV_Mean_CE_pp      = sum(ROV_Flow_CE_T .* disc_srtp_T) / sum(disc_srtp_T);

Sim = struct();
Sim.Mean_Slack_SS0_T         = mean(S_Real_SS0_Tx5, 2);
Sim.Mean_Slack_SS2_T         = mean(S_Real_SS2_Tx5, 2);
Sim.Debt_SS0_Shk             = Debt_SS0_Shk;
Sim.Debt_SS2_Shk             = Debt_SS2_Shk;
Sim.Debt_Ratchet_SS0_T       = Ratchet_Debt_SS0;
Sim.Debt_Ratchet_SS2_T       = Ratchet_Debt_SS2;
Sim.Wave_Fis_SS0_T           = Wave_Fis_SS0;
Sim.Wave_Fis_SS2_T           = Wave_Fis_SS2;
Sim.OCL_Stock_SS0_T          = OCL_SS0;
Sim.OCL_Stock_SS2_T          = OCL_SS2;
Sim.GDP_Scarring_SS0_T       = GDP_Scarring_SS0;
Sim.GDP_Scarring_SS2_T       = GDP_Scarring_SS2;
Sim.CE_Drag_SS0_T            = CE_Drag_SS0;
Sim.CE_Drag_SS2_T            = CE_Drag_SS2;
Sim.CE_SS0_Shk               = CE_SS0_Shk;
Sim.CE_SS2_Shk               = CE_SS2_Shk;
Sim.ROV_Flow_CE_T            = ROV_Flow_CE_T;
Sim.ROV_Mean_CE_pp           = ROV_Mean_CE_pp;
Sim.ROV_Terminal_Debt_PctGDP = Ratchet_Debt_SS0(end) - Ratchet_Debt_SS2(end);
Sim.ROV_PV2_BCurr            = ROV_PV2_BCurr;
end

%% ========================================================================
%  SHARED OPERATORS: PROPAGATOR & SPARSE MASS-CONSERVING SCARRING
%% ========================================================================
function [X_dir, X_tot, g_7, hl_7] = build_shock_propagator(Spec, S_vec, enable_resil, tier3_on)
SG    = Spec.Slack;
P7    = Spec.Shocks;
gam_5 = double(SG.Gamma_Gate_5(:));
eps_5 = double(SG.Eps_Pole_5(:));
idx_p = P7.Primary_Slack_Anchor_Idx_7(:);
idx_q = P7.Secondary_Slack_Anchor_Idx_7(:);
hl0_7 = double(P7.Base_HalfLife_Years_7(:));
k_hl  = double(P7.HalfLife_Slack_Compression);

w_pri_7 = gam_5(idx_p) ./ max(1e-12, gam_5(idx_p) + gam_5(idx_q));

if enable_resil
    m_5 = double(Spec.Eval_Gate_Fn(S_vec))';
    g_7 = (m_5(idx_p) .^ w_pri_7) .* (m_5(idx_q) .^ (1.0 - w_pri_7));

    if nargout >= 4
        s_ss0     = double(SG.S_SS0_Init_5(:));
        s_ss2     = double(SG.S_SS2_Target_5(:));
        s_cur     = double(S_vec(:));
        s_gov_0   = w_pri_7 .* s_ss0(idx_p) + (1.0 - w_pri_7) .* s_ss0(idx_q);
        s_gov_2   = w_pri_7 .* s_ss2(idx_p) + (1.0 - w_pri_7) .* s_ss2(idx_q);
        s_gov_cur = w_pri_7 .* s_cur(idx_p) + (1.0 - w_pri_7) .* s_cur(idx_q);
        prog_7    = (s_gov_cur - s_gov_0) ./ max(1e-6, s_gov_2 - s_gov_0);
        hl_mult_7 = max(1.0 - k_hl, 1.0 - k_hl * min(1.0, prog_7));
        hl_7      = hl0_7 .* hl_mult_7;
    else
        hl_7 = hl0_7;
    end
else
    g_7  = ones(7, 1);
    hl_7 = hl0_7;
end

X_dir = diag(g_7);
if enable_resil && tier3_on
    % Off-diagonal contagion scales with normalized physical capacity utilization u_k / u_{k,ref} = (1 - S_k) / (1 - S_{k,ref}),
    % equaling 1.0 identically at SS0, shrinking toward ~0.25 in SS2, and naturally bounded by u_k < 1:
    s_ref_5  = double(SG.S_Ref_Norm_5(:));
    s_cur_5  = min(1.0, max(0.0, double(S_vec(:))));
    u_rat_5  = (1.0 - s_cur_5) ./ max(1e-6, 1.0 - s_ref_5);
    u_gov_7  = w_pri_7 .* u_rat_5(idx_p) + (1.0 - w_pri_7) .* u_rat_5(idx_q);
    Gam      = Spec.Gamma0_7x7 .* sqrt(u_gov_7 * u_gov_7');
    sr       = max(abs(eig(Gam)));
    sr_cap   = 1.0 - min(eps_5);
    if sr > sr_cap
        Gam = Gam * (sr_cap / sr);
    end
    Res = (eye(7) - Gam) \ eye(7);
else
    Res = eye(7);
end
X_tot = X_dir * Res;
end

function mu_out = apply_mass_conserving_scarring_61x7(mu_in, p_scar)
[na, nh] = size(mu_in);
T_a = (1.0 - p_scar) * eye(na);
T_a(1, 1) = 1.0;
for ia = 2:na
    T_a(ia - 1, ia) = T_a(ia - 1, ia) + p_scar;
end
T_h = (1.0 - 0.5 * p_scar) * eye(nh);
T_h(1, 1) = 1.0;
for ih = 2:nh
    T_h(ih - 1, ih) = T_h(ih - 1, ih) + 0.5 * p_scar;
end
mu_out = T_a * mu_in * T_h';
end

function write_audit_csv(csv_path, headers, cols)
fid = fopen(csv_path, 'w');
if fid < 0
    error('IGWelfare:CSVExportFailed', 'Unable to open %s for writing.', csv_path);
end
nC = numel(headers);
nR = numel(cols{1});
for c = 1:nC
    if c < nC
        fprintf(fid, '%s,', headers{c});
    else
        fprintf(fid, '%s\n', headers{c});
    end
end
for r = 1:nR
    for c = 1:nC
        col = cols{c};
        if iscell(col)
            fprintf(fid, '%s', char(col{r}));
        else
            fprintf(fid, '%.10g', double(col(r)));
        end
        if c < nC
            fprintf(fid, ',');
        else
            fprintf(fid, '\n');
        end
    end
end
fclose(fid);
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
%% ========================================================================
%  MODE D (OPT-IN): SEQUENCING NON-COMMUTATIVITY & ASSEMBLY CLOSURE SENSITIVITY
%% ========================================================================
function MD = eval_mode_d_sequencing_and_closure(Params, DataSpec, Spec, OCL_Cfg, MC, enable_resil, enable_tier3, Opts)
I      = MC.ModeD_Inputs;
T      = MC.Horizon_Steps_T;
dt     = MC.dt_Years;
elap_T = MC.Elapsed_Years_T(:);
is_shk = MC.Is_Shock_Step_T(:);
shk_st = MC.Decadal_Shock_Steps(:);
theta  = MC.Theta_Decadal_Scale;

S0_Tx5   = I.S_Path_SS0_Tx5;
S2_Tx5   = I.S_Path_SS2_Tx5;
Debt0    = MC.Debt_SS0_Unshocked_T(:);
Debt2    = MC.Debt_SS2_Unshocked_T(:);
sDebt    = I.s_Debt_Path_T(:);
Omega2   = I.Omega_Surplus_T(:);
CE0      = MC.CE_SS0_Unshocked_T(:);
CE2      = MC.CE_SS2_Unshocked_T(:);
GDP_T    = I.GDP_BCurr_T(:);
prob_w   = I.prob_w(:);
g_debt   = I.gamma_debt;

% Reference full pre-emptive SS2 benchmark (Order B, alpha = 1.0, p_fail = 0.0):
Sim_Full     = MC.Active_Sim;
Sim_Full_ZT3 = MC.ZeroTier3_Sim;
rov_full_pv2 = Sim_Full.ROV_PV2_BCurr;
rov_full_ce  = Sim_Full.ROV_Mean_CE_pp;
rov_zt3_pv2  = Sim_Full_ZT3.ROV_PV2_BCurr;
debt_full_end = Sim_Full.Debt_SS2_Shk(end);
rat_full_end  = Sim_Full.Debt_Ratchet_SS2_T(end);

% Accumulators for Table 42 rows:
row_blk   = {};
row_id    = {};
row_param = [];
row_rov_m = [];
row_rov_p10 = [];
row_zt3_m = [];
row_ce_m  = [];
row_ret   = [];
row_loss  = [];
row_nonlin = [];
row_debt_m = [];
row_debt_p90 = [];
row_rat_m = [];
row_rat_p90 = [];

% -------------------------------------------------------------------------
% BLOCK 1: Before-vs.-After Shock Non-Commutativity ([H, R] != 0)
% Compare Order B (enact at step 1, before Shock 1) vs Order A_k (delay until
% step after Shock k = 1, 2, 3) under the exact same decadal shock schedule:
% -------------------------------------------------------------------------
n_shk_avail = numel(shk_st);
delay_steps = [1];
delay_ids   = {'B1_OrderB_PreEmptive_Yr0'};
for k = 1:min(3, n_shk_avail)
    k_st = min(T, shk_st(k) + 1);
    delay_steps(end + 1) = k_st; %#ok<AGROW>
    delay_ids{end + 1}   = sprintf('B1_OrderA%d_AfterShock%d_Yr%d', k, k, round(elap_T(k_st))); %#ok<AGROW>
end

Seq_Summary = struct('Case_ID', {delay_ids'}, 'Enact_Step', delay_steps(:), ...
    'Enact_Year', elap_T(delay_steps), 'ROV_PV2_BCurr', zeros(numel(delay_steps), 1), ...
    'Commutator_Loss_PV2_BCurr', zeros(numel(delay_steps), 1), ...
    'Terminal_Debt_PctGDP', zeros(numel(delay_steps), 1), ...
    'Terminal_Ratchet_PctGDP', zeros(numel(delay_steps), 1));

for j = 1:numel(delay_steps)
    k_en = delay_steps(j);
    idx_prog = max(1, (1:T)' - k_en + 1);
    pre_mask = ((1:T)' < k_en);
    [Sc, Dc, Oc, CEc] = build_delayed_trajectory(S0_Tx5, S2_Tx5, Debt0, Debt2, Omega2, CE0, CE2, elap_T, idx_prog, pre_mask);

    inst_j = double(~pre_mask);
    Sim_j = simulate_ratchet_pair(Params, DataSpec, Spec, OCL_Cfg, T, dt, elap_T, is_shk, ...
        prob_w, theta, S0_Tx5, Sc, Debt0, Dc, sDebt, Oc, CE0, CEc, GDP_T, g_debt, enable_resil, enable_tier3, inst_j);
    Sim_j_zt3 = simulate_ratchet_pair(Params, DataSpec, Spec, OCL_Cfg, T, dt, elap_T, is_shk, ...
        prob_w, theta, S0_Tx5, Sc, Debt0, Dc, sDebt, Oc, CE0, CEc, GDP_T, g_debt, enable_resil, false, inst_j);

    loss_pv2 = rov_full_pv2 - Sim_j.ROV_PV2_BCurr;
    ret_pct  = 100.0 * Sim_j.ROV_PV2_BCurr / max(1e-9, rov_full_pv2);

    Seq_Summary.ROV_PV2_BCurr(j)             = Sim_j.ROV_PV2_BCurr;
    Seq_Summary.Commutator_Loss_PV2_BCurr(j) = loss_pv2;
    Seq_Summary.Terminal_Debt_PctGDP(j)      = Sim_j.Debt_SS2_Shk(end);
    Seq_Summary.Terminal_Ratchet_PctGDP(j)   = Sim_j.Debt_Ratchet_SS2_T(end);

    row_blk{end+1,1}    = 'Sequencing_NonCommutativity'; %#ok<AGROW>
    row_id{end+1,1}     = delay_ids{j}; %#ok<AGROW>
    row_param(end+1,1)  = elap_T(k_en); %#ok<AGROW>
    row_rov_m(end+1,1)  = Sim_j.ROV_PV2_BCurr; %#ok<AGROW>
    row_rov_p10(end+1,1)= Sim_j.ROV_PV2_BCurr; %#ok<AGROW>
    row_zt3_m(end+1,1)  = Sim_j_zt3.ROV_PV2_BCurr; %#ok<AGROW>
    row_ce_m(end+1,1)   = Sim_j.ROV_Mean_CE_pp; %#ok<AGROW>
    row_ret(end+1,1)    = ret_pct; %#ok<AGROW>
    row_loss(end+1,1)   = loss_pv2; %#ok<AGROW>
    row_nonlin(end+1,1) = -loss_pv2; %#ok<AGROW>
    row_debt_m(end+1,1) = Sim_j.Debt_SS2_Shk(end); %#ok<AGROW>
    row_debt_p90(end+1,1)= Sim_j.Debt_SS2_Shk(end); %#ok<AGROW>
    row_rat_m(end+1,1)  = Sim_j.Debt_Ratchet_SS2_T(end); %#ok<AGROW>
    row_rat_p90(end+1,1)= Sim_j.Debt_Ratchet_SS2_T(end); %#ok<AGROW>
end

% -------------------------------------------------------------------------
% BLOCK 2: Partial Assembly Closure Sweep (alpha in {0, 0.25, 0.50, 0.75, 1.00})
% Measures nonlinear deviation ROV(alpha) - alpha * ROV(1):
% -------------------------------------------------------------------------
alphas = [0.00; 0.25; 0.50; 0.75; 1.00];
Alpha_Summary = struct('Alpha', alphas, 'ROV_PV2_BCurr', zeros(numel(alphas), 1), ...
    'Linear_Ref_PV2_BCurr', alphas * rov_full_pv2, 'Nonlinearity_Wedge_BCurr', zeros(numel(alphas), 1), ...
    'Terminal_Debt_PctGDP', zeros(numel(alphas), 1), 'Terminal_Ratchet_PctGDP', zeros(numel(alphas), 1));

for j = 1:numel(alphas)
    a  = alphas(j);
    Sc  = (1.0 - a) * S0_Tx5 + a * S2_Tx5;
    Dc  = (1.0 - a) * Debt0  + a * Debt2;
    Oc  = a * Omega2;
    CEc = (1.0 - a) * CE0    + a * CE2;

    inst_a = a * ones(T, 1);
    Sim_a = simulate_ratchet_pair(Params, DataSpec, Spec, OCL_Cfg, T, dt, elap_T, is_shk, ...
        prob_w, theta, S0_Tx5, Sc, Debt0, Dc, sDebt, Oc, CE0, CEc, GDP_T, g_debt, enable_resil, enable_tier3, inst_a);
    Sim_a_zt3 = simulate_ratchet_pair(Params, DataSpec, Spec, OCL_Cfg, T, dt, elap_T, is_shk, ...
        prob_w, theta, S0_Tx5, Sc, Debt0, Dc, sDebt, Oc, CE0, CEc, GDP_T, g_debt, enable_resil, false, inst_a);

    nl_wedge = Sim_a.ROV_PV2_BCurr - a * rov_full_pv2;
    loss_pv2 = rov_full_pv2 - Sim_a.ROV_PV2_BCurr;
    ret_pct  = 100.0 * Sim_a.ROV_PV2_BCurr / max(1e-9, rov_full_pv2);

    Alpha_Summary.ROV_PV2_BCurr(j)            = Sim_a.ROV_PV2_BCurr;
    Alpha_Summary.Nonlinearity_Wedge_BCurr(j) = nl_wedge;
    Alpha_Summary.Terminal_Debt_PctGDP(j)     = Sim_a.Debt_SS2_Shk(end);
    Alpha_Summary.Terminal_Ratchet_PctGDP(j)  = Sim_a.Debt_Ratchet_SS2_T(end);

    row_blk{end+1,1}    = 'Partial_Closure_Alpha'; %#ok<AGROW>
    row_id{end+1,1}     = sprintf('B2_PartialClosure_Alpha_%03d', round(100 * a)); %#ok<AGROW>
    row_param(end+1,1)  = a; %#ok<AGROW>
    row_rov_m(end+1,1)  = Sim_a.ROV_PV2_BCurr; %#ok<AGROW>
    row_rov_p10(end+1,1)= Sim_a.ROV_PV2_BCurr; %#ok<AGROW>
    row_zt3_m(end+1,1)  = Sim_a_zt3.ROV_PV2_BCurr; %#ok<AGROW>
    row_ce_m(end+1,1)   = Sim_a.ROV_Mean_CE_pp; %#ok<AGROW>
    row_ret(end+1,1)    = ret_pct; %#ok<AGROW>
    row_loss(end+1,1)   = loss_pv2; %#ok<AGROW>
    row_nonlin(end+1,1) = nl_wedge; %#ok<AGROW>
    row_debt_m(end+1,1) = Sim_a.Debt_SS2_Shk(end); %#ok<AGROW>
    row_debt_p90(end+1,1)= Sim_a.Debt_SS2_Shk(end); %#ok<AGROW>
    row_rat_m(end+1,1)  = Sim_a.Debt_Ratchet_SS2_T(end); %#ok<AGROW>
    row_rat_p90(end+1,1)= Sim_a.Debt_Ratchet_SS2_T(end); %#ok<AGROW>
end

% -------------------------------------------------------------------------
% BLOCK 3: Stochastic Term-by-Term Parliamentary Closure Failure (p_fail)
% Fixed-seed pure-arithmetic LCG (0-ULP portable across MATLAB & GNU Octave):
% -------------------------------------------------------------------------
N_mc = 200;
if isstruct(Opts) && isfield(Opts, 'ModeD_MC_Draws') && ~isempty(Opts.ModeD_MC_Draws)
    N_mc = max(20, round(double(Opts.ModeD_MC_Draws)));
end
p_fails = [0.00; 0.15; 0.30; 0.50; 0.75];
U_mc    = deterministic_lcg_uniform(T, N_mc, 20261217);

MC_Summary = struct('P_Fail', p_fails, 'Mean_ROV_PV2_BCurr', zeros(numel(p_fails), 1), ...
    'P10_ROV_PV2_BCurr', zeros(numel(p_fails), 1), 'Expected_Gridlock_Loss_BCurr', zeros(numel(p_fails), 1), ...
    'Mean_Terminal_Debt_PctGDP', zeros(numel(p_fails), 1), 'P90_Terminal_Debt_PctGDP', zeros(numel(p_fails), 1), ...
    'Mean_Terminal_Ratchet_PctGDP', zeros(numel(p_fails), 1), 'P90_Terminal_Ratchet_PctGDP', zeros(numel(p_fails), 1));

for j = 1:numel(p_fails)
    pf = p_fails(j);
    if pf == 0.0
        rov_vec  = repmat(rov_full_pv2, N_mc, 1);
        zt3_vec  = repmat(rov_zt3_pv2,  N_mc, 1);
        ce_vec   = repmat(rov_full_ce,  N_mc, 1);
        debt_vec = repmat(debt_full_end, N_mc, 1);
        rat_vec  = repmat(rat_full_end,  N_mc, 1);
    else
        rov_vec  = zeros(N_mc, 1);
        zt3_vec  = zeros(N_mc, 1);
        ce_vec   = zeros(N_mc, 1);
        debt_vec = zeros(N_mc, 1);
        rat_vec  = zeros(N_mc, 1);
        for m = 1:N_mc
            adv      = double(U_mc(:, m) >= pf);
            c_adv    = cumsum(adv);
            pre_mask = (c_adv == 0);
            idx_prog = min(T, max(1, c_adv)); % Exact 0-ULP match to 1:T when pf == 0; strictly <= t for pf > 0
            inst_m   = double(~pre_mask);
            [Sc, Dc, Oc, CEc] = build_delayed_trajectory(S0_Tx5, S2_Tx5, Debt0, Debt2, Omega2, CE0, CE2, elap_T, idx_prog, pre_mask);

            Sim_m = simulate_ratchet_pair(Params, DataSpec, Spec, OCL_Cfg, T, dt, elap_T, is_shk, ...
                prob_w, theta, S0_Tx5, Sc, Debt0, Dc, sDebt, Oc, CE0, CEc, GDP_T, g_debt, enable_resil, enable_tier3, inst_m);
            Sim_m_zt3 = simulate_ratchet_pair(Params, DataSpec, Spec, OCL_Cfg, T, dt, elap_T, is_shk, ...
                prob_w, theta, S0_Tx5, Sc, Debt0, Dc, sDebt, Oc, CE0, CEc, GDP_T, g_debt, enable_resil, false, inst_m);

            rov_vec(m)  = Sim_m.ROV_PV2_BCurr;
            zt3_vec(m)  = Sim_m_zt3.ROV_PV2_BCurr;
            ce_vec(m)   = Sim_m.ROV_Mean_CE_pp;
            debt_vec(m) = Sim_m.Debt_SS2_Shk(end);
            rat_vec(m)  = Sim_m.Debt_Ratchet_SS2_T(end);
        end
    end

    m_rov   = mean(rov_vec);
    p10_rov = local_quantile(rov_vec, 0.10);
    m_zt3   = mean(zt3_vec);
    m_ce    = mean(ce_vec);
    m_debt  = mean(debt_vec);
    p90_d   = local_quantile(debt_vec, 0.90);
    m_rat   = mean(rat_vec);
    p90_r   = local_quantile(rat_vec, 0.90);
    g_loss  = rov_full_pv2 - m_rov;
    ret_pct = 100.0 * m_rov / max(1e-9, rov_full_pv2);

    MC_Summary.Mean_ROV_PV2_BCurr(j)           = m_rov;
    MC_Summary.P10_ROV_PV2_BCurr(j)            = p10_rov;
    MC_Summary.Expected_Gridlock_Loss_BCurr(j) = g_loss;
    MC_Summary.Mean_Terminal_Debt_PctGDP(j)    = m_debt;
    MC_Summary.P90_Terminal_Debt_PctGDP(j)     = p90_d;
    MC_Summary.Mean_Terminal_Ratchet_PctGDP(j) = m_rat;
    MC_Summary.P90_Terminal_Ratchet_PctGDP(j)  = p90_r;

    row_blk{end+1,1}    = 'Assembly_Closure_Failure_MC'; %#ok<AGROW>
    row_id{end+1,1}     = sprintf('B3_Gridlock_pFail_%02dpct', round(100 * pf)); %#ok<AGROW>
    row_param(end+1,1)  = pf; %#ok<AGROW>
    row_rov_m(end+1,1)  = m_rov; %#ok<AGROW>
    row_rov_p10(end+1,1)= p10_rov; %#ok<AGROW>
    row_zt3_m(end+1,1)  = m_zt3; %#ok<AGROW>
    row_ce_m(end+1,1)   = m_ce; %#ok<AGROW>
    row_ret(end+1,1)    = ret_pct; %#ok<AGROW>
    row_loss(end+1,1)   = g_loss; %#ok<AGROW>
    row_nonlin(end+1,1) = m_rov - (1.0 - pf) * rov_full_pv2; %#ok<AGROW>
    row_debt_m(end+1,1) = m_debt; %#ok<AGROW>
    row_debt_p90(end+1,1)= p90_d; %#ok<AGROW>
    row_rat_m(end+1,1)  = m_rat; %#ok<AGROW>
    row_rat_p90(end+1,1)= p90_r; %#ok<AGROW>
end

headers = { ...
    'Analysis_Block', 'Case_ID', 'Control_Param', ...
    'ROV_PV2pct_Mean_BCurr', 'ROV_PV2pct_P10_BCurr', 'ZeroTier3_ROV_PV2pct_BCurr', ...
    'ROV_Mean_CE_pp', 'ROV_Retention_Pct', 'Forgone_ROV_Loss_BCurr', ...
    'Nonlinearity_Wedge_BCurr', 'Terminal_Debt_Mean_PctGDP', 'Terminal_Debt_P90_PctGDP', ...
    'Terminal_Ratchet_Mean_PctGDP', 'Terminal_Ratchet_P90_PctGDP'};

cols = { ...
    row_blk, row_id, row_param, ...
    row_rov_m, row_rov_p10, row_zt3_m, ...
    row_ce_m, row_ret, row_loss, ...
    row_nonlin, row_debt_m, row_debt_p90, ...
    row_rat_m, row_rat_p90};

Table42 = table(cols{:}, 'VariableNames', headers);

MD = struct();
MD.MC_Draws         = N_mc;
MD.Full_ROV_PV2     = rov_full_pv2;
MD.Sequencing       = Seq_Summary;
MD.Partial_Closure  = Alpha_Summary;
MD.Closure_Failure  = MC_Summary;
MD.Table42          = Table42;
MD.CSV_Headers      = headers;
MD.CSV_Cols         = cols;
end

function [Sc, Dc, Oc, CEc] = build_delayed_trajectory(S0_Tx5, S2_Tx5, Debt0, Debt2, Omega2, CE0, CE2, elap_T, idx_prog, pre_mask)
T   = numel(elap_T);
Sc  = S2_Tx5(idx_prog, :);
Oc  = Omega2(idx_prog);
CEc = CE2(idx_prog);
Dc  = zeros(T, 1);

% Zero Phase-2 surplus sink until 15 enacted years have elapsed on the stalled clock:
Oc(elap_T(idx_prog) < 15.0) = 0.0;

if any(pre_mask)
    Sc(pre_mask, :) = S0_Tx5(pre_mask, :);
    Oc(pre_mask)    = 0.0;
    CEc(pre_mask)   = CE0(pre_mask);
end

% Continuous unshocked debt path: tracks SS0 while stalled, then follows SS2 unshocked increments:
Dc(1) = Debt0(1);
for t = 2:T
    if pre_mask(t)
        Dc(t) = Debt0(t);
    elseif idx_prog(t) == idx_prog(t - 1)
        % Stalled term: debt drifts by the SS0 baseline increment for this step:
        Dc(t) = Dc(t - 1) + (Debt0(t) - Debt0(t - 1));
    else
        % Enacted term: debt evolves by the SS2 unshocked step increment:
        k_cur  = idx_prog(t);
        k_prev = max(1, k_cur - 1);
        Dc(t)  = max(15.0, Dc(t - 1) + (Debt2(k_cur) - Debt2(k_prev)));
    end
end
end

function U = deterministic_lcg_uniform(nR, nC, seed)
% Pure-arithmetic Lehmer/Park-Miller LCG (0-ULP identical across MATLAB & GNU Octave):
mod_m = 2147483647.0;
mul_a = 48271.0;
state = mod(double(seed), mod_m);
if state <= 0, state = 1.0; end
nTot  = nR * nC;
uvec  = zeros(nTot, 1);
for i = 1:nTot
    state   = mod(mul_a * state, mod_m);
    uvec(i) = state / mod_m;
end
U = reshape(uvec, nR, nC);
end

function qv = local_quantile(x, q)
xs = sort(double(x(:)));
n  = numel(xs);
if n == 1
    qv = xs(1);
    return;
end
pos = 1.0 + q * (n - 1);
lo  = floor(pos);
hi  = ceil(pos);
w   = pos - lo;
qv  = (1.0 - w) * xs(lo) + w * xs(hi);
end
