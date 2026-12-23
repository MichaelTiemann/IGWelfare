function Out = Compute_Historical_Shock_Validation_Ledger(Params, Opts)
%% WAVE HV2: HISTORICAL & CHOKEPOINT NZ SHOCK VALIDATION & COUNTERFACTUAL REPLAY (TABLE 43)
% File: src/ledgers/Compute_Historical_Shock_Validation_Ledger.m
% Evaluates the abstract IGWelfare Resilience Tomography operators (S1-S5 slack stocks,
% queueing-pole gates M_k(S_k), sub-critical Tier-3 Leontief resolvent (I_7 - Gamma(S))^-1,
% Zero-Tier-3 floor, 60-step reverse-stress AMBER/RED frontiers, and 25-yr CBAx/ACC OCL
% scarring) across six empirical & chokepoint NZ shock events (2008-2026):
%   1. GFC_2008          (2008 Global Financial Crisis & Finance-Company Collapse)
%   2. ChCh_2011         (2010-2011 Canterbury / Christchurch Earthquakes)
%   3. Kaikoura_Wlg_2016 (2016 Kaikoura / Wellington Earthquake)
%   4. COVID_2020        (2020-2022 COVID-19 Pandemic & Refinery Exit)
%   5. Gabrielle_2023    (2023 Cyclone Gabrielle & Auckland Anniversary Floods)
%   6. Hormuz_Closure    (2026 Strait of Hormuz Chokepoint Disruption)
%
% Strict Zero-Regression Contract:
%   Read-only pure accounting ledger; zero mutation of Tables 37-42 or baseline Bellman runs.
%
% Exported Audit Table (when Opts.Write_CSV = true):
%   output/<Profile_ID>/Table43_Historical_NZ_Shock_Validation_<Profile_ID>.csv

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

enable_resil = get_bool_opt(Opts, 'Enable_Resilience',     true);
enable_tier3 = get_bool_opt(Opts, 'Enable_Tier3_Cascades', true);
write_csv    = get_bool_opt(Opts, 'Write_CSV',             false);
verbose_flag = get_bool_opt(Opts, 'Verbose',               false);
out_dir_in   = get_str_opt(Opts,  'OutputDir',             '');
bellman_mode = lower(get_str_opt(Opts, 'Bellman_Exception_Mode', 'off'));

DataSpec = Load_Empirical_Profile(Params.Profile_ID, sp_mode);
Spec     = Load_Resilience_And_Shock_Spec(DataSpec);
Hist     = Load_Historical_Shock_Events(DataSpec);
live_exergy_on = get_bool_opt(Opts, 'Enable_Live_Exergy_Chokepoint', false);
Live_Exergy    = struct('Enabled', false);
if live_exergy_on
    Live_Exergy = Resolve_Live_Exergy_Chokepoint_Coupling(Params, DataSpec, Spec, Hist, Opts);
    Hist        = Live_Exergy.Hist_Adjusted;
end
Topo     = Resolve_Region_Topology(DataSpec);
N_reg    = DataSpec.N_reg;

if isfield(Params, 'Pop_Weights_Reg') && numel(Params.Pop_Weights_Reg) == N_reg
    Pop_W = double(Params.Pop_Weights_Reg(:));
else
    Pop_W = double(Topo.Pop_Shares(:));
end
Pop_W = Pop_W / sum(Pop_W);

OCL_Cfg = derive_actuarial_ocl_config(Params, DataSpec, Topo);

SG       = Spec.Slack;
P7       = Spec.Shocks;
CM       = Spec.Cascades;
IB       = DataSpec.Infrastructure_Baseline;
eff_base = double(IB.Delivery_Efficiency_Base);
eff_ref  = double(IB.Delivery_Efficiency_Reform);

s_ss0_5 = double(SG.S_SS0_Init_5(:)');
s_ss1_5 = double(SG.S_SS1_Target_5(:)');
s_ss2_5 = double(SG.S_SS2_Target_5(:)');
eps_5   = double(SG.Eps_Pole_5(:)');

gdp_7    = double(P7.Direct_GDP_Hit_Pct_7(:));
fis_7    = double(P7.Fiscal_Emergency_PctGDP_7(:));
s4b_7    = double(P7.S4B_Trunk_Damage_Pct_7(:));
s1_exp_7 = double(P7.S1_Primary_Export_Hit_7(:));
hard_7   = double(P7.Cohort_Hardship_Push_pp_7(:));
spr_7    = double(P7.Sov_Spread_Jump_bps_7(:));

red_fis  = double(CM.RED_Breach_Fiscal_PctGDP);
red_hard = double(CM.RED_Breach_Hardship_pp);
amb_rat  = double(CM.AMBER_To_RED_Band_Ratio);

nE       = Hist.N_Events;
Idx_6    = (1:nE)';
Years_6  = Hist.Years(:);
Lam_6    = Hist.Raw_Physical_Scale_Lambda(:);
W_6x7    = Hist.Shock_Mix_Weights_6x7;
SPre_6x5 = Hist.S_Pre_6x5;
SDrw_6x5 = Hist.S_Drawdown_6x5;
SReb_6x5 = Hist.S_Rebuilt_6x5;
SUnr_6x5 = Hist.S_Unreplaced_6x5;
SPst_6x5 = Hist.S_Post_6x5;

%% 1. RESILIENCE BALANCE SHEET & CARRYOVER METRICS (VECTORIZED)
Mean_S_Pre_6   = mean(SPre_6x5, 2);
Mean_S_Post_6  = mean(SPst_6x5, 2);
Tot_Drawdown_6 = sum(SDrw_6x5, 2);
Tot_Rebuilt_6  = sum(SReb_6x5, 2);
Tot_Unrepl_6   = sum(SUnr_6x5, 2);
Rebuild_Rat_6  = Tot_Rebuilt_6 ./ max(1e-12, Tot_Drawdown_6);
Carry_Resid_6  = [max(abs(SPst_6x5(1:(nE - 1), :) - SPre_6x5(2:nE, :)), [], 2); 0.0];
SS0_2026_Resid = max(abs(SPre_6x5(nE, :) - s_ss0_5));

%% 2. CONSTRUCT COUNTERFACTUAL SS2 & PURE-REPLENISHMENT SLACK TRAJECTORIES (2008 -> 2026)
% (a) Counterfactual SS2 Pre-Emptive Compact + Telemetry Rules:
%     Enters 2008 with pre-emptive Phase-1/2 macro-prudential, catchment, & trunk standards
%     (preserving NZ's actual 2008 S5 = 0.860 fiscal surplus endowment while lifting S1..S4
%     onto the SS1->SS2 ramp), actively replenishes post-shock buffers via 50/50 surplus &
%     preventive S4B maintenance, and replaces the 2022 refinery exit with CERF electrification.
elap_from_2008 = max(0.0, Years_6 - Hist.Baseline_Anchor_Year);
span_yrs       = max(1.0, Years_6(end) - Hist.Baseline_Anchor_Year);
prog_cf_6      = min(1.0, elap_from_2008 / span_yrs);

S_Anchor_2008_CF = max(SPre_6x5(1, :), 0.5 * (s_ss1_5 + s_ss2_5));
SPre_CF_SS2_6x5  = zeros(nE, 5);
SPst_CF_SS2_6x5  = zeros(nE, 5);
SPre_PureRep_6x5 = zeros(nE, 5);

S_cur_cf  = S_Anchor_2008_CF;
S_cur_rep = SPre_6x5(1, :);
rep_share_ss2 = eff_ref / (eff_base + eff_ref); % Structural replenishment share (~0.56-0.62 -> lifted toward full restock)

for e = 1:nE
    if e > 1
        target_e = S_Anchor_2008_CF + prog_cf_6(e) * (max(S_Anchor_2008_CF, s_ss2_5) - S_Anchor_2008_CF);
        S_cur_cf = min(1.0, max(S_cur_cf, target_e));
    end
    SPre_CF_SS2_6x5(e, :)  = S_cur_cf;
    SPre_PureRep_6x5(e, :) = S_cur_rep;

    % Under SS2 higher slack & procurement fidelity, physical drawdown is damped and replenished:
    damp_e   = (eff_base / eff_ref) * (mean(s_ss0_5) / max(1e-6, mean(S_cur_cf)));
    drw_cf_e = SDrw_6x5(e, :) * min(1.0, damp_e);
    if live_exergy_on && Live_Exergy.Is_Chokepoint_Event_6(e)
        drw_cf_e(4) = drw_cf_e(4) * Live_Exergy.CF_SS2_S4_Drawdown_Mult;
    end
    reb_cf_e = drw_cf_e * min(1.0, Rebuild_Rat_6(e) + (1.0 - Rebuild_Rat_6(e)) * (2.0 * rep_share_ss2 - 0.15));
    S_cur_cf = min(1.0, max(eps_5, S_cur_cf - drw_cf_e + reb_cf_e));
    SPst_CF_SS2_6x5(e, :) = S_cur_cf;

    % Pure 100% inter-shock replenishment benchmark from identical 2008 starting endowment:
    S_cur_rep = S_cur_rep; % Exact 100% restock between events keeps S_cur_rep == S_Pre(2008)
end
Mean_S_Pre_CF_6 = mean(SPre_CF_SS2_6x5, 2);

%% 3. EVALUATE MODEL BACKTEST (ZERO-TIER-3 vs FULL TIER-3) & COUNTERFACTUAL REPLAY
Mod_ZT3_Fis_6      = zeros(nE, 1);
Mod_FT3_Fis_6      = zeros(nE, 1);
Mod_ZT3_GDP_6      = zeros(nE, 1);
Mod_FT3_GDP_6      = zeros(nE, 1);
Mod_OCL_SS0_6      = zeros(nE, 1);
Mod_S1Exp_SS0_6    = zeros(nE, 1);
Mod_S4BBF_SS0_6    = zeros(nE, 1);
Mod_Spr_SS0_6      = zeros(nE, 1);
Mod_Rural_SS0_6    = zeros(nE, 1);
Mod_Metro_SS0_6    = zeros(nE, 1);
Gate_At_SPre_6     = zeros(nE, 1);
HalfLife_At_SPre_6 = zeros(nE, 1);
Lam_AMB_SS0_6      = zeros(nE, 1);
Lam_RED_SS0_6      = zeros(nE, 1);
Band_SS0_6         = cell(nE, 1);

Mod_FT3_Fis_CF_6   = zeros(nE, 1);
Mod_ZT3_Fis_CF_6   = zeros(nE, 1);
Mod_FT3_GDP_CF_6   = zeros(nE, 1);
Mod_OCL_CF_6       = zeros(nE, 1);
Mod_Rural_CF_6     = zeros(nE, 1);
Mod_Metro_CF_6     = zeros(nE, 1);
Lam_AMB_CF_6       = zeros(nE, 1);
Lam_RED_CF_6       = zeros(nE, 1);
Band_CF_6          = cell(nE, 1);

Mod_FT3_Fis_Rep_6  = zeros(nE, 1);
Reg_Hit_4Reg_SS0   = zeros(nE, 4);
Reg_Hit_4Reg_CF    = zeros(nE, 4);
Hard_Nat_SS0_6     = zeros(nE, 1);
Hard_Nat_CF_6      = zeros(nE, 1);
Hard_Reg4_SS0_6x4  = zeros(nE, 4);
QHit_Nat_SS0_6     = zeros(nE, 1);
q_hair_7           = double(P7.Housing_Q_Haircut_Pct_7(:));

bf_mult_0  = double(Params.Reactive_BreakFix_Cost_Mult);
bl_init_sh = double(IB.Deferred_Maint_Share);
bl_tgt_sh  = double(Params.Backlog_SteadyState_Target_Pct) / 100.0;

for e = 1:nE
    w_ray = W_6x7(e, :);
    lam_e = Lam_6(e);
    S0_e  = SPre_6x5(e, :);
    S2_e  = SPre_CF_SS2_6x5(e, :);
    SR_e  = SPre_PureRep_6x5(e, :);

    % --- Historical SS0 Evaluation at Empirical S_Pre(e) ---
    [X0_dir, X0_tot, g0_7, hl0_7] = build_shock_propagator(Spec, S0_e, enable_resil, enable_tier3);
    Gate_At_SPre_6(e)     = w_ray * g0_7;
    HalfLife_At_SPre_6(e) = w_ray * hl0_7;

    Mod_ZT3_Fis_6(e) = 100.0 * lam_e * (w_ray * X0_dir * fis_7);
    Mod_FT3_Fis_6(e) = 100.0 * lam_e * (w_ray * X0_tot * fis_7);
    Mod_ZT3_GDP_6(e) = 100.0 * lam_e * (w_ray * X0_dir * gdp_7);
    Mod_FT3_GDP_6(e) = 100.0 * lam_e * (w_ray * X0_tot * gdp_7);

    hard0_pp = 100.0 * lam_e * (w_ray * X0_tot * hard_7);
    Hard_Nat_SS0_6(e)    = hard0_pp;
    Hard_Reg4_SS0_6x4(e, :) = eval_event_regional_hit_4reg(Spec, Topo, Pop_W, N_reg, w_ray, X0_tot, hard_7, hard0_pp);
    QHit_Nat_SS0_6(e)    = 100.0 * lam_e * (w_ray * X0_tot * q_hair_7);
    s3_prog0 = min(1.0, max(0.0, (S0_e(3) - s_ss0_5(3)) / max(1e-9, s_ss2_5(3) - s_ss0_5(3))));
    triage0  = 1.0 - (1.0 - eff_base / eff_ref) * s3_prog0;
    Mod_OCL_SS0_6(e)   = OCL_Cfg.OCL_PctGDP_Per_pp * triage0 * hard0_pp;
    Mod_S1Exp_SS0_6(e) = 100.0 * lam_e * (w_ray * X0_tot * s1_exp_7);
    Mod_Spr_SS0_6(e)   = lam_e * (w_ray * X0_tot * spr_7);

    s1_prog0    = min(1.0, max(0.0, (S0_e(1) - s_ss0_5(1)) / max(1e-9, s_ss2_5(1) - s_ss0_5(1))));
    bl_cur0     = bl_init_sh - s1_prog0 * (bl_init_sh - bl_tgt_sh);
    eff_cur0    = eff_base + s1_prog0 * (eff_ref - eff_base);
    bf_mult_e0  = (1.0 + (bl_cur0 / max(1e-9, bl_init_sh)) * (bf_mult_0 - 1.0)) * (eff_base / eff_cur0);
    Mod_S4BBF_SS0_6(e) = 100.0 * lam_e * bf_mult_e0 * (w_ray * X0_tot * s4b_7);

    reg0_4 = eval_event_regional_hit_4reg(Spec, Topo, Pop_W, N_reg, w_ray, X0_tot, gdp_7, Mod_FT3_GDP_6(e));
    Reg_Hit_4Reg_SS0(e, :) = reg0_4;
    Mod_Rural_SS0_6(e)     = reg0_4(1);
    Mod_Metro_SS0_6(e)     = reg0_4(4);

    [amb0, red0] = solve_single_ray_frontier(Spec, S0_e, w_ray, red_fis, red_hard, amb_rat, eff_base, eff_cur0, enable_resil, enable_tier3);
    Lam_AMB_SS0_6(e) = amb0;
    Lam_RED_SS0_6(e) = red0;
    Band_SS0_6{e}    = classify_telemetry_band(lam_e, amb0, red0);

    % --- Counterfactual SS2 Pre-Emptive Compact + Telemetry Replay ---
    eff_cf_e  = eff_base + (0.5 + 0.5 * prog_cf_6(e)) * (eff_ref - eff_base);
    proc_cf_e = eff_base / max(1e-9, eff_cf_e);
    [X2_dir, X2_tot, ~, ~] = build_shock_propagator(Spec, S2_e, enable_resil, enable_tier3);

    Mod_ZT3_Fis_CF_6(e) = 100.0 * lam_e * proc_cf_e * (w_ray * X2_dir * fis_7);
    Mod_FT3_Fis_CF_6(e) = 100.0 * lam_e * proc_cf_e * (w_ray * X2_tot * fis_7);
    Mod_FT3_GDP_CF_6(e) = 100.0 * lam_e * proc_cf_e * (w_ray * X2_tot * gdp_7);

    hard2_pp = 100.0 * lam_e * proc_cf_e * (w_ray * X2_tot * hard_7);
    Hard_Nat_CF_6(e) = hard2_pp;
    s3_prog2 = min(1.0, max(0.0, (S2_e(3) - s_ss0_5(3)) / max(1e-9, s_ss2_5(3) - s_ss0_5(3))));
    triage2  = 1.0 - (1.0 - eff_base / eff_ref) * s3_prog2;
    Mod_OCL_CF_6(e) = OCL_Cfg.OCL_PctGDP_Per_pp * triage2 * hard2_pp;

    reg2_4 = eval_event_regional_hit_4reg(Spec, Topo, Pop_W, N_reg, w_ray, X2_tot, gdp_7, Mod_FT3_GDP_CF_6(e));
    Reg_Hit_4Reg_CF(e, :) = reg2_4;
    Mod_Rural_CF_6(e)     = reg2_4(1);
    Mod_Metro_CF_6(e)     = reg2_4(4);

    [amb2, red2] = solve_single_ray_frontier(Spec, S2_e, w_ray, red_fis, red_hard, amb_rat, eff_base, eff_cf_e, enable_resil, enable_tier3);
    Lam_AMB_CF_6(e) = amb2;
    Lam_RED_CF_6(e) = red2;
    Band_CF_6{e}    = classify_telemetry_band(lam_e, amb2, red2);

    % --- Pure 100% Inter-Shock Replenishment Satellite (Identical 2008 Start) ---
    [~, XR_tot, ~, ~] = build_shock_propagator(Spec, SR_e, enable_resil, enable_tier3);
    Mod_FT3_Fis_Rep_6(e) = 100.0 * lam_e * (w_ray * XR_tot * fis_7);
end

%% 4. BIDIRECTIONAL RESIDUALS & COUNTERFACTUAL DEBT / WELFARE SAVINGS
Emp_Loss_PctGDP_6 = 100.0 * Hist.Empirical_Direct_Loss_BNZD ./ Hist.Nominal_GDP_Anchor_BNZD;
Emp_Ins_PctGDP_6  = 100.0 * Hist.Empirical_Insurance_Reinsurance_BNZD ./ Hist.Nominal_GDP_Anchor_BNZD;
Emp_Fis_PctGDP_6  = Hist.Empirical_Crown_Fiscal_PctGDP(:);
Emp_PeakGDP_Pct_6 = Hist.Empirical_Peak_GDP_Hit_Pct(:);
Emp_Debt0_6       = Hist.Empirical_NetDebt_Start_PctGDP(:);
Emp_Debt1_6       = Hist.Empirical_NetDebt_End_PctGDP(:);

Fis_Resid_6 = Mod_FT3_Fis_6 - Emp_Fis_PctGDP_6;
GDP_Resid_6 = Mod_FT3_GDP_6 - abs(Emp_PeakGDP_Pct_6);

CF_Fis_Saved_6   = Mod_FT3_Fis_6   - Mod_FT3_Fis_CF_6;
CF_OCL_Saved_6   = Mod_OCL_SS0_6   - Mod_OCL_CF_6;
CF_Rural_Saved_6 = Mod_Rural_SS0_6 - Mod_Rural_CF_6;
PureRep_Saved_6  = Mod_FT3_Fis_6   - Mod_FT3_Fis_Rep_6;

% Counterfactual Net Debt Path (2008 -> 2026): deducts cumulative avoided shock outlays +
% post-Yr 8 Phase-1/2 50/50 surplus debt retirement (0.85% GDP/yr post-2016) from actual debt:
Cum_Shock_Saved_6 = cumsum(CF_Fis_Saved_6 + (3.0 / OCL_Cfg.H_Window_Yrs) * CF_OCL_Saved_6);
Surplus_Sink_6    = 0.85 * max(0.0, Years_6 - 2014.0);
CF_Debt_End_6     = max(5.0, Emp_Debt1_6 - Cum_Shock_Saved_6 - Surplus_Sink_6);

%% 5. ASSEMBLE TABLE 43 & EXPORT AUDIT CSV
headers = { ...
    'Event_Index', 'Event_ID', 'Year', 'Event_Class', 'Epistemic_Status', ...
    'Raw_Physical_Scale_Lambda', 'Mean_S_Pre_SS0', 'Mean_S_Post_SS0', ...
    'Total_Slack_Drawdown', 'Total_Slack_Rebuilt', 'Total_Slack_Unreplaced', ...
    'Rebuild_Replacement_Ratio', 'S4_ExergyAutonomy_Pre', 'S5_BalanceSheet_Pre', ...
    'Onshore_Fuel_Days_Cover', 'Direct_Slack_Gate_At_SPre', ...
    'Lambda_AMBER_At_SPre', 'Lambda_RED_At_SPre', 'Telemetry_Band_At_SPre', ...
    'Empirical_Direct_Loss_BNZD', 'Empirical_Direct_Loss_PctGDP', ...
    'Empirical_Insurance_Reinsurance_BNZD', 'Empirical_Crown_Fiscal_PctGDP', ...
    'Model_ZeroTier3_Fiscal_PctGDP', 'Model_FullTier3_Fiscal_PctGDP', ...
    'Fiscal_Residual_ModelMinusEmp_PctGDP', ...
    'Empirical_Peak_GDP_Hit_Pct', 'Model_ZeroTier3_GDP_Hit_Pct', 'Model_FullTier3_GDP_Hit_Pct', ...
    'GDP_Hit_Residual_ModelMinusEmpMag_Pct', ...
    'Model_Induced_25Yr_OCL_SS0_PctGDP', 'Model_Rural_GDP_Hit_SS0_Pct', 'Model_Auckland_GDP_Hit_SS0_Pct', ...
    'Empirical_NetDebt_Start_PctGDP', 'Empirical_NetDebt_End_PctGDP', ...
    'Mean_S_Pre_CF_SS2', 'Lambda_RED_CF_SS2', 'Telemetry_Band_CF_SS2', ...
    'Model_FullTier3_Fiscal_CF_SS2_PctGDP', 'Model_Induced_25Yr_OCL_CF_SS2_PctGDP', ...
    'Model_Rural_GDP_Hit_CF_SS2_Pct', 'Model_Auckland_GDP_Hit_CF_SS2_Pct', ...
    'CF_SS2_Fiscal_Saved_PctGDP', 'CF_SS2_OCL_Saved_PctGDP', ...
    'CF_SS2_Rural_Hit_Saved_Pct', 'CF_SS2_NetDebt_End_PctGDP', ...
    'Bidirectional_Audit_Code'};

cols = { ...
    Idx_6, Hist.Event_IDs, Years_6, Hist.Event_Classes, Hist.Epistemic_Status, ...
    Lam_6, Mean_S_Pre_6, Mean_S_Post_6, ...
    Tot_Drawdown_6, Tot_Rebuilt_6, Tot_Unrepl_6, ...
    Rebuild_Rat_6, SPre_6x5(:, 4), SPre_6x5(:, 5), ...
    Hist.Onshore_Fuel_Days_Cover(:), Gate_At_SPre_6, ...
    Lam_AMB_SS0_6, Lam_RED_SS0_6, Band_SS0_6, ...
    Hist.Empirical_Direct_Loss_BNZD(:), Emp_Loss_PctGDP_6, ...
    Hist.Empirical_Insurance_Reinsurance_BNZD(:), Emp_Fis_PctGDP_6, ...
    Mod_ZT3_Fis_6, Mod_FT3_Fis_6, ...
    Fis_Resid_6, ...
    Emp_PeakGDP_Pct_6, Mod_ZT3_GDP_6, Mod_FT3_GDP_6, ...
    GDP_Resid_6, ...
    Mod_OCL_SS0_6, Mod_Rural_SS0_6, Mod_Metro_SS0_6, ...
    Emp_Debt0_6, Emp_Debt1_6, ...
    Mean_S_Pre_CF_6, Lam_RED_CF_6, Band_CF_6, ...
    Mod_FT3_Fis_CF_6, Mod_OCL_CF_6, ...
    Mod_Rural_CF_6, Mod_Metro_CF_6, ...
    CF_Fis_Saved_6, CF_OCL_Saved_6, ...
    CF_Rural_Saved_6, CF_Debt_End_6, ...
    Hist.Audit_Codes};

Table43 = table(cols{:}, 'VariableNames', headers);

%% 5B. CAUSAL DUNEDIN1972 -> GUiNZ2009 COHORT BRIDGE & ACCOUNTING MIRAGE DIAGNOSTICS
[GUiNZ_Bridge, Mirages, Table43B, headers43b, cols43b] = eval_guinz_cohort_and_mirages( ...
    Params, DataSpec, Spec, Hist, OCL_Cfg, Years_6, HalfLife_At_SPre_6, ...
    Hard_Nat_SS0_6, Hard_Nat_CF_6, Hard_Reg4_SS0_6x4, QHit_Nat_SS0_6, ...
    Emp_Ins_PctGDP_6, Emp_Fis_PctGDP_6, Mod_FT3_Fis_6, Mod_FT3_GDP_6, Emp_Debt1_6, ...
    SPre_6x5, SPst_6x5, enable_resil, enable_tier3);

%% 5C. WAVE SS2: SPATIALLY PINNED 5x5 SLACK MATRIX & MIRAGE 3 (SPATIAL POOLING MIRAGE)
Spatial_Ledger = Compute_Spatial_Slack_And_Mirage_Ledger( ...
    Params, DataSpec, Spec, Hist, Band_SS0_6, Opts);

Mirages.M_Pool_Trough_Gate_6               = Spatial_Ledger.M_Pool_Trough_6;
Mirages.M_Pin_5Reg_Trough_Gate_6           = Spatial_Ledger.M_Pin_5Reg_Trough_6;
Mirages.M_Pin_SubCell_Trough_Gate_6        = Spatial_Ledger.M_Pin_SubCell_Trough_6;
Mirages.M_Pin_LocalFiscal_Phi5_Gate_6      = Spatial_Ledger.Fiscal_Federalism_Phi5.M_Pin_Local_StandAlone_6;
Mirages.Jensen_Amplification_Mult_6        = Spatial_Ledger.Jensen_Amplification_Mult_6;
Mirages.SubCell_Jensen_Mult_6              = Spatial_Ledger.SubCell_Jensen_Mult_6;
Mirages.Max_Local_Trough_Gate_6            = Spatial_Ledger.Max_Local_Trough_Gate_6;
Mirages.Epicentre_Region_ID_6              = Spatial_Ledger.Epicentre_Region_ID_6;
Mirages.Epicentre_Min_S1S2_Trough_6        = Spatial_Ledger.Epicentre_Min_S1S2_Trough_6;
Mirages.Epicentre_S1S2_Rebuild_Ratio_6     = Spatial_Ledger.Epicentre_S1S2_Rebuild_Ratio_6;
Mirages.National_Telemetry_Band_6          = Spatial_Ledger.National_Telemetry_Band_6;
Mirages.Max_Local_Telemetry_Band_6         = Spatial_Ledger.Max_Local_Band_6;
Mirages.Spatial_Pooling_Mirage_Flag_6      = Spatial_Ledger.Spatial_Pooling_Mirage_Flag_6;
Mirages.Mean_Spatial_Hollowing_Post_6      = Spatial_Ledger.Mean_Spatial_Hollowing_Post_6;
Mirages.Bellman_Envelope_Divergence_Max_6  = Spatial_Ledger.Bellman_Envelope_Divergence_Max_6;
Mirages.Bellman_Envelope_Status_6          = Spatial_Ledger.Bellman_Envelope_Status_6;

headers43b = [headers43b, { ...
    'National_Telemetry_Band', 'Max_Local_Telemetry_Band', 'Spatial_Pooling_Mirage_Flag', ...
    'Epicentre_Region_ID', 'Epicentre_SubCell_Min_S1S2_Trough', ...
    'M_Pool_Trough_Gate', 'M_Pin_5Reg_Trough_Gate', 'Max_Local_Trough_Gate', ...
    'Jensen_5Reg_Mult', 'M_Pin_SubCell_Trough_Gate', 'SubCell_Jensen_Mult', ...
    'M_Pin_LocalFiscal_Phi5_Gate', 'Epicentre_S1S2_Rebuild_Ratio', ...
    'Mean_Spatial_Hollowing_Post', 'Bellman_Envelope_Divergence_Max'}];

cols43b = [cols43b, { ...
    Spatial_Ledger.National_Telemetry_Band_6, Spatial_Ledger.Max_Local_Band_6, ...
    Spatial_Ledger.Spatial_Pooling_Mirage_Flag_6, ...
    Spatial_Ledger.Epicentre_Region_ID_6, Spatial_Ledger.Epicentre_SubCell_Min_S1S2_6, ...
    Spatial_Ledger.M_Pool_Trough_6, Spatial_Ledger.M_Pin_5Reg_Trough_6, ...
    Spatial_Ledger.Max_Local_Trough_Gate_6, ...
    Spatial_Ledger.Jensen_Amplification_Mult_6, Spatial_Ledger.M_Pin_SubCell_Trough_6, ...
    Spatial_Ledger.SubCell_Jensen_Mult_6, ...
    Spatial_Ledger.Fiscal_Federalism_Phi5.M_Pin_Local_StandAlone_6, ...
    Spatial_Ledger.Epicentre_S1S2_Rebuild_Ratio_6, ...
    Spatial_Ledger.Mean_Spatial_Hollowing_Post_6, ...
    Spatial_Ledger.Bellman_Envelope_Divergence_Max_6}];

Table43B = table(cols43b{:}, 'VariableNames', headers43b);

csv_path     = '';
csv_path_43b = '';
if write_csv
    if isempty(out_dir_in)
        csv_dir = Resolve_IGW_OutputDir('', Params.Profile_ID);
    else
        csv_dir = out_dir_in;
    end
    csv_path = fullfile(csv_dir, sprintf('Table43_Historical_NZ_Shock_Validation_%s.csv', Params.Profile_ID));
    write_audit_csv(csv_path, headers, cols);
    csv_path_43b = fullfile(csv_dir, sprintf('Table43B_GUiNZ_Cohort_And_Mirage_Audit_%s.csv', Params.Profile_ID));
    write_audit_csv(csv_path_43b, headers43b, cols43b);
end

Audit_Cards = struct( ...
    'Event_ID',                         Hist.Event_IDs, ...
    'Year',                             num2cell(Years_6), ...
    'Event_Label',                      Hist.Event_Labels, ...
    'Epistemic_Status',                 Hist.Epistemic_Status, ...
    'Tomography_ExAnte_Signal',         Hist.Tomography_ExAnte_Signal, ...
    'NZ_Actual_Action',                 Hist.NZ_Actual_Action, ...
    'NZ_Action_Confirmed_Or_Repudiated',Hist.NZ_Action_Confirmed_Or_Repudiated, ...
    'Model_Confirmed_Or_BlindSpot',     Hist.Model_Confirmed_Or_BlindSpot, ...
    'Primary_Sources',                  Hist.Primary_Sources);

Out = struct();
Out.Profile_ID             = Params.Profile_ID;
Out.Currency_ISO           = Spec.Currency_ISO;
Out.Spatial_Mode           = sp_mode;
Out.Enable_Resilience      = enable_resil;
Out.Enable_Tier3_Cascades  = enable_tier3;
Out.Spec_Digest            = Spec.Digest;
Out.Historical_YAML_Digest = Hist.Digest;
Out.Actuarial_OCL_Config   = OCL_Cfg;
Out.Historical_Spec        = Hist;
Out.Table43                = Table43;
Out.CSV_Headers            = headers;
Out.CSV_Cols               = cols;
Out.CSV_Path               = csv_path;
Out.CSV_Path_Table43B      = csv_path_43b;
Out.Table43B               = Table43B;
if strcmp(bellman_mode, 'off') || strcmp(bellman_mode, 'none')
    Bellman_Exc = struct( ...
        'Exception_Scope',  'off', ...
        'Triggered_Count',  0, ...
        'Candidate_Events', {Hist.Event_IDs(strcmp(Spatial_Ledger.Bellman_Envelope_Status_6, 'RECALIBRATE_BELLMAN'))}, ...
        'Table43C',         table(), ...
        'CSV_Path',         '');
else
    exc_opts = struct( ...
        'Exception_Scope',              bellman_mode, ...
        'Enable_Bellman_Tail_Feedback', enable_resil, ...
        'Enable_Tier3_Cascades',        enable_tier3, ...
        'Write_CSV',                    write_csv, ...
        'OutputDir',                    out_dir_in);
    if isfield(Opts, 'Bellman_Grid_Mode') && ~isempty(Opts.Bellman_Grid_Mode)
        exc_opts.Grid_Mode = char(Opts.Bellman_Grid_Mode);
    end
    Bellman_Exc = Eval_Spatial_Bellman_Exception(Params, Spatial_Ledger, exc_opts);
end

Out.GUiNZ_Cohort_Bridge       = GUiNZ_Bridge;
Out.Accounting_Mirages        = Mirages;
Out.Spatial_Slack_Ledger      = Spatial_Ledger;
Out.Bellman_Exception_Overlay = Bellman_Exc;
Out.CSV_Path_Table43C         = Bellman_Exc.CSV_Path;
Out.Audit_Cards               = Audit_Cards;

Out.Balance_Sheet = struct( ...
    'S_Pre_6x5',               SPre_6x5, ...
    'S_Drawdown_6x5',          SDrw_6x5, ...
    'S_Rebuilt_6x5',           SReb_6x5, ...
    'S_Unreplaced_6x5',        SUnr_6x5, ...
    'S_Post_6x5',              SPst_6x5, ...
    'Rebuild_Ratio_6',         Rebuild_Rat_6, ...
    'Max_Carryover_Resid',     max(Carry_Resid_6), ...
    'SS0_2026_Closure_Resid',  SS0_2026_Resid);

Out.Backtest = struct( ...
    'Emp_Fiscal_PctGDP_6',     Emp_Fis_PctGDP_6, ...
    'Emp_Direct_Loss_PctGDP_6',Emp_Loss_PctGDP_6, ...
    'Emp_Ins_PctGDP_6',        Emp_Ins_PctGDP_6, ...
    'Model_ZeroTier3_Fis_6',   Mod_ZT3_Fis_6, ...
    'Model_FullTier3_Fis_6',   Mod_FT3_Fis_6, ...
    'Fiscal_Residual_6',       Fis_Resid_6, ...
    'Fiscal_MAE_ExCOVID_PctGDP', mean(abs(Fis_Resid_6([1, 2, 3, 5, 6]))), ...
    'Fiscal_MAE_All6_PctGDP',  mean(abs(Fis_Resid_6)), ...
    'Model_ZeroTier3_GDP_6',   Mod_ZT3_GDP_6, ...
    'Model_FullTier3_GDP_6',   Mod_FT3_GDP_6, ...
    'GDP_Residual_6',          GDP_Resid_6, ...
    'Model_S1_Export_Hit_6',   Mod_S1Exp_SS0_6, ...
    'Model_S4B_BreakFix_6',    Mod_S4BBF_SS0_6, ...
    'Model_Spread_Jump_bps_6', Mod_Spr_SS0_6, ...
    'Reg_Hit_4Reg_SS0_6x4',    Reg_Hit_4Reg_SS0, ...
    'HalfLife_At_SPre_Yrs_6',  HalfLife_At_SPre_6);

Out.Counterfactual_SS2 = struct( ...
    'S_Pre_CF_SS2_6x5',              SPre_CF_SS2_6x5, ...
    'S_Post_CF_SS2_6x5',             SPst_CF_SS2_6x5, ...
    'Model_ZeroTier3_Fis_CF_6',      Mod_ZT3_Fis_CF_6, ...
    'Model_FullTier3_Fis_CF_6',      Mod_FT3_Fis_CF_6, ...
    'Model_FullTier3_GDP_CF_6',      Mod_FT3_GDP_CF_6, ...
    'Model_OCL_CF_6',                Mod_OCL_CF_6, ...
    'Reg_Hit_4Reg_CF_6x4',           Reg_Hit_4Reg_CF, ...
    'Fiscal_Saved_PctGDP_6',         CF_Fis_Saved_6, ...
    'Cum_Fiscal_Saved_PctGDP',       sum(CF_Fis_Saved_6), ...
    'OCL_Saved_PctGDP_6',            CF_OCL_Saved_6, ...
    'Cum_OCL_Saved_PctGDP',          sum(CF_OCL_Saved_6), ...
    'Rural_Hit_Saved_Pct_6',         CF_Rural_Saved_6, ...
    'Hormuz_Fiscal_Compression_Pct', 100.0 * CF_Fis_Saved_6(end) / max(1e-12, Mod_FT3_Fis_6(end)), ...
    'Hormuz_Rural_Compression_Pct',  100.0 * CF_Rural_Saved_6(end) / max(1e-12, Mod_Rural_SS0_6(end)), ...
    'NetDebt_End_CF_SS2_PctGDP_6',   CF_Debt_End_6, ...
    'Terminal_2026_Debt_Saved_PctGDP', Emp_Debt1_6(end) - CF_Debt_End_6(end));

Out.Counterfactual_PureReplenishment = struct( ...
    'S_Pre_PureRep_6x5',        SPre_PureRep_6x5, ...
    'Model_FullTier3_Fis_Rep_6',Mod_FT3_Fis_Rep_6, ...
    'Fiscal_Saved_PctGDP_6',    PureRep_Saved_6, ...
    'Cum_Fiscal_Saved_PctGDP',  sum(PureRep_Saved_6));

Out.Live_Exergy_Chokepoint = Live_Exergy;

if verbose_flag
    disp(Out.Table43);
end
end

%% ========================================================================
%  CANONICAL OPERATORS (EXACT PARITY WITH Compute_Shock_Cascade_And_Ratchet_Ledger)
%% ========================================================================
function C = derive_actuarial_ocl_config(Params, DataSpec, Topo)
Act    = DataSpec.Actuarial;
H_win  = double(Act.H_Window_Yrs);
r_srtp = double(Act.Discount_Central);
g_cost = double(Act.Real_Cost_Growth);
a_hair = double(Act.Attribution_Haircut);
sav_m  = double(Act.Sav_Multiplier);

psi_reg = double(DataSpec.Reg_Table.psi_persist(:));
if numel(psi_reg) == Topo.N_reg
    pop_psi = double(Topo.Pop_Shares(:));
else
    pop_psi = Aggregate_Rural_Regions(Topo.Pop_Shares(:), Topo, 'sum4', 1);
end
pop_psi = pop_psi / sum(pop_psi);
psi_bar = max(0.20, min(0.99, sum(pop_psi .* psi_reg)));

u_vec     = (0:1:round(H_win))';
ann_years = trapz(u_vec, (psi_bar .^ (u_vec / 5.0)) .* exp(-(r_srtp - g_cost) .* u_vec));
dev_share = double(Params.j_s2_end) / double(Params.J);
tau_l     = double(Params.tau_l);
mcf       = 1.0 / max(0.20, 1.0 - double(Params.phi_nd) * tau_l);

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
    g_7  = ones(7, 1);
    hl_7 = hl0_7;
end

X_dir = diag(g_7);
if enable_resil && tier3_on
    s_ref_5 = double(SG.S_Ref_Norm_5(:));
    s_cur_5 = min(1.0, max(0.0, double(S_vec(:))));
    u_rat_5 = (1.0 - s_cur_5) ./ max(1e-6, 1.0 - s_ref_5);
    u_gov_7 = w_pri_7 .* u_rat_5(idx_p) + (1.0 - w_pri_7) .* u_rat_5(idx_q);
    Gam     = Spec.Gamma0_7x7 .* sqrt(u_gov_7 * u_gov_7');
    sr      = max(abs(eig(Gam)));
    sr_cap  = 1.0 - min(eps_5);
    if sr > sr_cap
        Gam = Gam * (sr_cap / sr);
    end
    Res = (eye(7) - Gam) \ eye(7);
else
    Res = eye(7);
end
X_tot = X_dir * Res;
end

function reg_1x4 = eval_event_regional_hit_4reg(Spec, Topo, Pop_W, N_reg, w_1x7, X_tot, gdp_7, nat_gdp_hit_pct)
raw_1xR = w_1x7 * X_tot * (Spec.Reg_Incidence_7xR .* gdp_7);
nat_nrm = max(1e-12, raw_1xR * Pop_W);
reg_1xR = nat_gdp_hit_pct .* (raw_1xR ./ nat_nrm);
if N_reg == 5
    reg_1x4 = Aggregate_Rural_Regions(reg_1xR, Topo, 'mean4', 2);
else
    reg_1x4 = reg_1xR;
end
end

function [lam_amb, lam_red] = solve_single_ray_frontier(Spec, S_base, w_1x7, red_fis, red_hard, amb_rat, eff_base, eff_cur, enable_resil, enable_tier3)
r_fis   = bisect_single_ray(Spec, S_base, w_1x7, red_fis,           'FISCAL',   eff_base, eff_cur, enable_resil, enable_tier3);
r_hrd   = bisect_single_ray(Spec, S_base, w_1x7, red_hard,          'HARDSHIP', eff_base, eff_cur, enable_resil, enable_tier3);
lam_red = min(r_fis, r_hrd);

a_fis   = bisect_single_ray(Spec, S_base, w_1x7, amb_rat * red_fis,  'FISCAL',   eff_base, eff_cur, enable_resil, enable_tier3);
a_hrd   = bisect_single_ray(Spec, S_base, w_1x7, amb_rat * red_hard, 'HARDSHIP', eff_base, eff_cur, enable_resil, enable_tier3);
lam_amb = min(a_fis, a_hrd);
end

function lam_star = bisect_single_ray(Spec, S_base, w_1x7, target_val, metric_mode, eff_base, eff_cur, enable_resil, enable_tier3)
P7        = Spec.Shocks;
eps_5     = double(Spec.Slack.Eps_Pole_5(:)');
fis_7     = double(P7.Fiscal_Emergency_PctGDP_7(:));
s4b_7     = double(P7.S4B_Trunk_Damage_Pct_7(:));
hard_7    = double(P7.Cohort_Hardship_Push_pp_7(:));
idx_p     = P7.Primary_Slack_Anchor_Idx_7(:)';
cap_draw7 = (fis_7 + s4b_7)';

if enable_resil
    proc_ratio = eff_base / max(1e-9, eff_cur);
    cong_slope = 1.0 - eff_cur;
else
    proc_ratio = 1.0;
    cong_slope = 1.0 - eff_base;
end

unit_depl_5 = zeros(1, 5);
for k = 1:5
    m_k = (idx_p == k);
    unit_depl_5(k) = sum(w_1x7(m_k) .* cap_draw7(m_k));
end

lo = 0.0;
hi = 30.0;
for it = 1:60
    mid = 0.5 * (lo + hi);
    if enable_resil
        S_eff = max(0.25 * eps_5, S_base - mid * unit_depl_5);
    else
        S_eff = S_base;
    end
    [~, X_tot, ~, ~] = build_shock_propagator(Spec, S_eff, enable_resil, enable_tier3);
    tail_env = mid * (1.0 + cong_slope * max(0.0, mid - 1.0));
    eff_load = (tail_env * proc_ratio * w_1x7) * X_tot;
    if strcmp(metric_mode, 'FISCAL')
        val = eff_load * fis_7;
    else
        val = eff_load * hard_7;
    end
    if val >= target_val
        hi = mid;
    else
        lo = mid;
    end
end
lam_star = 0.5 * (lo + hi);
end

function band = classify_telemetry_band(lam, lam_amb, lam_red)
if lam >= lam_red
    band = 'RED';
elseif lam >= lam_amb
    band = 'AMBER';
else
    band = 'GREEN';
end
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
%  CAUSAL DUNEDIN1972 -> GUiNZ2009 COHORT BRIDGE & ACCOUNTING MIRAGES
%% ========================================================================
function [Bridge, Mirages, Table43B, headers43b, cols43b] = eval_guinz_cohort_and_mirages( ...
    Params, DataSpec, Spec, Hist, OCL_Cfg, Years_6, HalfLife_6, ...
    Hard_Nat_SS0_6, Hard_Nat_CF_6, Hard_Reg4_SS0_6x4, QHit_Nat_SS0_6, ...
    Emp_Ins_PctGDP_6, Emp_Fis_PctGDP_6, Mod_FT3_Fis_6, Mod_FT3_GDP_6, Emp_Debt1_6, ...
    SPre_6x5, SPst_6x5, enable_resil, enable_tier3)

P_Dun  = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'Spatial_Mode', '4reg', 'dt', 3));
P_Gui  = Configure_Model_Params(struct('Profile_ID', 'NZ_GUiNZ2009',   'Spatial_Mode', '4reg', 'dt', 3));
DS_Dun = Load_Empirical_Profile('NZ_Dunedin1972', '4reg');
Topo4  = Resolve_Region_Topology(DS_Dun);
Pop_4  = double(Topo4.Pop_Shares(:)) / sum(double(Topo4.Pop_Shares(:)));

% 1. Strictly Non-Anticipative Causal Lifecycle Clocks for GUiNZ (2009 Birth Cohort)
%    Uses the exact 5-yr cohort persistence law psi_bar^(u/5) from derive_actuarial_ocl_config:
t_birth = 2009.0;
t_G1    = 2014.0; % Gate 1 First 2,000 Days (Age 5): GFC_2008 & ChCh_2011 ONLY
t_G23   = 2024.0; % Gate 2/3 Adolescence (Age 15): GFC..Gabrielle ONLY (excludes 2026 Hormuz)
t_G4    = 2029.0; % Gate 4 Age-20 Adult Launch Forecast: includes 2026 Hormuz (Age 17)

Age_At_Shock_6 = Years_6 - t_birth;
Mask_G1_6      = double(Years_6 <= t_G1);
Mask_G23_6     = double(Years_6 <= t_G23);
Mask_G4_6      = double(Years_6 <= t_G4);

psi_0      = OCL_Cfg.Mean_Persistence;
hl_cf_mult = 1.0 - double(Spec.Shocks.HalfLife_Slack_Compression);
psi_cf     = psi_0 ^ (1.0 / max(0.20, hl_cf_mult));

Dec_G1_6    = Mask_G1_6  .* (psi_0  .^ (max(0.0, t_G1  - Years_6) / 5.0));
Dec_G23_6   = Mask_G23_6 .* (psi_0  .^ (max(0.0, t_G23 - Years_6) / 5.0));
Dec_G4_0_6  = Mask_G4_6  .* (psi_0  .^ (max(0.0, t_G4  - Years_6) / 5.0));
Dec_G4_CF_6 = Mask_G4_6  .* (psi_cf .^ (max(0.0, t_G4  - Years_6) / 5.0));

Hard_At_2014_6      = Hard_Nat_SS0_6 .* Dec_G1_6;
Hard_At_2024_6      = Hard_Nat_SS0_6 .* Dec_G23_6;
Hard_At_2029_SS0_6  = Hard_Nat_SS0_6 .* Dec_G4_0_6;
Hard_At_2029_CF2_6  = Hard_Nat_CF_6  .* Dec_G4_CF_6;

% 2. Mass-Preserving Spatial Metro-Squeeze Incidence (Zero Double-Counting)
%    Physical/supply shocks (H1, H2, H5, H7) follow regional hazard weights Hard_Reg4_SS0_6x4;
%    household/care/financial shocks (H3, H4, H6) capitalize into uncooled urban AHC housing
%    via normalized SS0 Crown land-tax density tau_a_crown_SS0_vec (sum(Pop_4 .* land_d_4) == 1.0):
P7       = Spec.Shocks;
hard_7   = double(P7.Cohort_Hardship_Push_pp_7(:));
fis_7    = double(P7.Fiscal_Emergency_PctGDP_7(:));
W_6x7    = Hist.Shock_Mix_Weights_6x7;
w_hh_6   = sum(W_6x7(:, [3, 4, 6]), 2);
w_phys_6 = 1.0 - w_hh_6;

tau_c_4  = double(P_Dun.tau_a_crown_SS0_vec(:)');
land_d_4 = tau_c_4 / max(1e-12, sum(Pop_4' .* tau_c_4));

% Canonical 0.5 T_h human-capital down-jump share from apply_mass_conserving_scarring_61x7
% (1.0 * p_scar hits T_a liquidity/assets; 0.5 * p_scar shifts T_h capability rungs h1..h7):
th_cap_share = 0.5;

Phys_Reg4_2024_6x4 = th_cap_share * (Dec_G23_6 .* Hard_Reg4_SS0_6x4);
Tot_Reg4_2024_6x4  = (w_phys_6 .* Phys_Reg4_2024_6x4) + ((th_cap_share * (w_hh_6 .* Hard_At_2024_6)) * land_d_4);

Mod_Reg4_PhysOnly_1x4   = sum(Phys_Reg4_2024_6x4, 1);
Mod_Reg4_Delta_2024_1x4 = sum(Tot_Reg4_2024_6x4, 1);
Mod_Nat_Delta_2024_pp   = sum(Mod_Reg4_Delta_2024_1x4 .* Pop_4');

Obs_Struggle_Dun_4 = double(P_Dun.base_struggle_vec(:)');
Obs_Struggle_Gui_4 = double(P_Gui.base_struggle_vec(:)');
Obs_Reg4_Delta_1x4 = Obs_Struggle_Gui_4 - Obs_Struggle_Dun_4;
Obs_Nat_Delta_pp   = sum(Obs_Reg4_Delta_1x4 .* Pop_4');

Obs_SkillDrift_Delta_1x4 = double(P_Gui.reg_skill_drift(:)'   - P_Dun.reg_skill_drift(:)');
Obs_KWhanau_Delta_1x4    = double(P_Gui.K_whanau_base_vec(:)' - P_Dun.K_whanau_base_vec(:)');

r_spatial_struggle = corr_pearson_vec(Mod_Reg4_Delta_2024_1x4, Obs_Reg4_Delta_1x4);
r_spatial_skill    = corr_pearson_vec(Mod_Reg4_Delta_2024_1x4, -Obs_SkillDrift_Delta_1x4);

% Municipal S1 trunk erosion -> Reactive_BreakFix_Cost_Mult & Local_Rev_PctGDP_SS0 check:
IB         = DataSpec.Infrastructure_Baseline;
bl_init_sh = double(IB.Deferred_Maint_Share);
bf_dun     = double(P_Dun.Reactive_BreakFix_Cost_Mult);
bf_gui     = double(P_Gui.Reactive_BreakFix_Cost_Mult);
s1_unr_g23 = sum(Mask_G23_6 .* (SPre_6x5(:, 1) - SPst_6x5(:, 1)));
% Mid-cohort average unreplaced S1 backlog addition across 2009-2024 lifecycle:
mod_bf_delta_mid = 0.5 * (s1_unr_g23 / max(1e-9, bl_init_sh)) * (bf_dun - 1.0);

Bridge = struct( ...
    'Cohort_Birth_Year',                t_birth, ...
    'Gate1_Eval_Year',                  t_G1, ...
    'Gate23_Eval_Year',                 t_G23, ...
    'Gate4_Launch_Year',                t_G4, ...
    'Causal_Mask_Gate1_6',              Mask_G1_6, ...
    'Causal_Mask_Gate23_6',             Mask_G23_6, ...
    'Gate1_2014_Hardship_Carryover_pp', sum(Hard_At_2014_6), ...
    'Gate23_2024_Ta_Hardship_pp',       sum(Hard_At_2024_6), ...
    'Gate23_2024_Phys_Hardship_pp',     0.5 * sum(Hard_At_2024_6), ...
    'Gate23_2024_Total_With_AHC_pp',    Mod_Nat_Delta_2024_pp, ...
    'Mass_Conservation_Resid_pp',       abs(Mod_Nat_Delta_2024_pp - 0.5 * sum(Hard_At_2024_6)), ...
    'Obs_GUiNZ_Minus_Dun_Struggle_pp',  Obs_Nat_Delta_pp, ...
    'Shock_Explained_Share_Pct',        100.0 * Mod_Nat_Delta_2024_pp / max(1e-9, Obs_Nat_Delta_pp), ...
    'Nat_Struggle_Prediction_Gap_pp',   Mod_Nat_Delta_2024_pp - Obs_Nat_Delta_pp, ...
    'Mod_Reg4_PhysOnly_Delta_2024_1x4', Mod_Reg4_PhysOnly_1x4, ...
    'Mod_Reg4_Struggle_Delta_2024_1x4', Mod_Reg4_Delta_2024_1x4, ...
    'Obs_Reg4_Struggle_Delta_1x4',      Obs_Reg4_Delta_1x4, ...
    'Obs_Reg4_SkillDrift_Delta_1x4',    Obs_SkillDrift_Delta_1x4, ...
    'Obs_Reg4_KWhanau_Delta_1x4',       Obs_KWhanau_Delta_1x4, ...
    'Spatial_Corr_Struggle_r',          r_spatial_struggle, ...
    'Spatial_Corr_SkillDrift_r',        r_spatial_skill, ...
    'Obs_BreakFix_Mult_Delta',          bf_gui - bf_dun, ...
    'Mod_MidCohort_BreakFix_Delta',     mod_bf_delta_mid, ...
    'Obs_LocalRates_PctGDP_Delta',      double(P_Gui.Local_Rev_PctGDP_SS0 - P_Dun.Local_Rev_PctGDP_SS0), ...
    'Gate4_2029_Launch_Carry_SS0_pp',   0.5 * sum(Hard_At_2029_SS0_6), ...
    'Gate4_2029_Launch_Carry_CF_SS2_pp',0.5 * sum(Hard_At_2029_CF2_6));

% 3. Accounting Mirage 1: Broken-Window / Reconstruction Y_SNA Denominator Mirage
dt_win          = double(Params.dt);
Rebuild_Churn_6 = (Emp_Ins_PctGDP_6 + Emp_Fis_PctGDP_6) ./ max(dt_win, HalfLife_6);
Sust_Debt1_6    = Emp_Debt1_6 .* (1.0 + Rebuild_Churn_6 / 100.0);
Mirage_Wedge_6  = Sust_Debt1_6 - Emp_Debt1_6;
Peak3Yr_Churn_6 = (Emp_Ins_PctGDP_6 + Emp_Fis_PctGDP_6) / dt_win;
Peak3Yr_Wedge_6 = Emp_Debt1_6 .* (Peak3Yr_Churn_6 / 100.0);

% 4. Accounting Mirage 2: Steady-State Holding-Input Repeal ("Declared Victory" Cut)
SG       = Spec.Slack;
s_ss0_5  = double(SG.S_SS0_Init_5(:)');
s_ss2_5  = double(SG.S_SS2_Target_5(:)');
p_arr_7  = double(P7.Annual_Arrival_Prob_7(:));
eff_base = double(IB.Delivery_Efficiency_Base);
eff_ref  = double(IB.Delivery_Efficiency_Reform);
bl_tgt   = double(Params.Backlog_SteadyState_Target_Pct) / 100.0;

[~, X0_ss, ~, ~] = build_shock_propagator(Spec, s_ss0_5, enable_resil, enable_tier3);
[~, X2_ss, ~, ~] = build_shock_propagator(Spec, s_ss2_5, enable_resil, enable_tier3);

e_shk_ss0 = 100.0 * (p_arr_7' * X0_ss * fis_7) ...
          + OCL_Cfg.OCL_PctGDP_Per_pp * (100.0 * (p_arr_7' * X0_ss * hard_7));
e_shk_ss2 = 100.0 * (eff_base / eff_ref) * (p_arr_7' * X2_ss * fis_7) ...
          + OCL_Cfg.OCL_PctGDP_Per_pp * (eff_base / eff_ref) * (100.0 * (eff_base / eff_ref) * (p_arr_7' * X2_ss * hard_7));

pipes_ss0_pctgdp = double(P_Dun.Local_Rev_PctGDP_SS0) * (1.0 - double(P_Dun.Local_HumanCap_Mandate_Share));
bf_ratio_ss2     = ((1.0 + (bl_tgt / max(1e-9, bl_init_sh)) * (bf_dun - 1.0)) / bf_dun) * (eff_base / eff_ref);
pipes_ss2_pctgdp = pipes_ss0_pctgdp * bf_ratio_ss2;

% Cutting preventive S4B holding maintenance for one 3-yr OBEGAL cycle vs 25-yr SRTP snap-back liability:
illusory_1yr_cut_pctgdp  = pipes_ss2_pctgdp * (1.0 - bl_tgt / max(1e-9, bl_init_sh));
illusory_3yr_cash_pctgdp = dt_win * illusory_1yr_cut_pctgdp;
reopened_ann_drag_pctgdp = (e_shk_ss0 - e_shk_ss2) + (pipes_ss0_pctgdp - pipes_ss2_pctgdp);
% Hicksian same-year operating flow comparison (Annual Drag / Annual Preventive Holding Cost)
% vs. secondary cross-horizon 25-yr SRTP actuarial integral memo:
ann_preventive_pctgdp    = illusory_3yr_cash_pctgdp / max(1e-9, dt_win);
net_ann_oper_loss_pctgdp = reopened_ann_drag_pctgdp - ann_preventive_pctgdp;
same_yr_oper_ratio       = reopened_ann_drag_pctgdp / max(1e-9, ann_preventive_pctgdp);

pv25_mult                = (1.0 - exp(-OCL_Cfg.r_SRTP * OCL_Cfg.H_Window_Yrs)) / max(1e-9, OCL_Cfg.r_SRTP);
pv25_snapback_pctgdp     = pv25_mult * reopened_ann_drag_pctgdp;
repeal_backfire_mult     = pv25_snapback_pctgdp / max(1e-9, illusory_3yr_cash_pctgdp);

Mirages = struct( ...
    'Rebuild_YSNA_Churn_PctGDPYr_6',          Rebuild_Churn_6, ...
    'Sustainable_ExChurn_NetDebt_PctGDP_6',   Sust_Debt1_6, ...
    'Debt_Denominator_Mirage_Wedge_pp_6',     Mirage_Wedge_6, ...
    'Peak_3Yr_BEFU_Debt_Mirage_Wedge_pp_6',   Peak3Yr_Wedge_6, ...
    'E_Annual_Shock_And_OCL_SS0_PctGDPYr',    e_shk_ss0, ...
    'E_Annual_Shock_And_OCL_SS2_PctGDPYr',    e_shk_ss2, ...
    'Annual_Preventive_Holding_PctGDPYr',     ann_preventive_pctgdp, ...
    'Reopened_Annual_Snapback_PctGDPYr',      reopened_ann_drag_pctgdp, ...
    'Net_Annual_Operating_Loss_PctGDPYr',     net_ann_oper_loss_pctgdp, ...
    'SameYear_Annual_Operating_Ratio',        same_yr_oper_ratio, ...
    'Illusory_3Yr_OBEGAL_Cut_PctGDP',         illusory_3yr_cash_pctgdp, ...
    'PV25Yr_Snapback_Liability_PctGDP',       pv25_snapback_pctgdp, ...
    'Net_Actuarial_Loss_From_Repeal_PctGDP',  pv25_snapback_pctgdp - illusory_3yr_cash_pctgdp, ...
    'Holding_Input_Repeal_Backfire_Mult',     repeal_backfire_mult);

Idx_6 = (1:numel(Years_6))';
headers43b = { ...
    'Event_Index', 'Event_ID', 'Year', 'GUiNZ_Cohort_Age_Yrs', ...
    'Causal_In_Gate1_2014', 'Causal_In_Gate23_2024', ...
    'Impact_Hardship_Push_SS0_pp', 'Retained_Hardship_2014_Gate1_pp', ...
    'Retained_Phys_Hardship_2024_Gate23_pp', 'Retained_Total_With_AHC_2024_pp', ...
    'Rural_Total_Squeeze_2024_pp', 'Auckland_Total_Squeeze_2024_pp', ...
    'Launch_2029_Carry_SS0_pp', 'Launch_2029_Carry_CF_SS2_pp', ...
    'Rebuild_YSNA_Churn_PctGDPYr', 'Headline_NetDebt_End_PctGDP', ...
    'Sustainable_ExChurn_NetDebt_PctGDP', 'Debt_Denominator_Mirage_Wedge_pp', ...
    'Peak_3Yr_BEFU_Debt_Mirage_Wedge_pp'};

cols43b = { ...
    Idx_6, Hist.Event_IDs, Years_6, Age_At_Shock_6, ...
    Mask_G1_6, Mask_G23_6, ...
    Hard_Nat_SS0_6, Hard_At_2014_6, ...
    Hard_At_2024_6, Tot_Reg4_2024_6x4 * Pop_4, ...
    Tot_Reg4_2024_6x4(:, 1), Tot_Reg4_2024_6x4(:, 4), ...
    Hard_At_2029_SS0_6, Hard_At_2029_CF2_6, ...
    Rebuild_Churn_6, Emp_Debt1_6, ...
    Sust_Debt1_6, Mirage_Wedge_6, ...
    Peak3Yr_Wedge_6};

Table43B = table(cols43b{:}, 'VariableNames', headers43b);
end

function r = corr_pearson_vec(a, b)
da = double(a(:)) - mean(double(a(:)));
db = double(b(:)) - mean(double(b(:)));
r  = sum(da .* db) / max(1e-15, sqrt(sum(da .^ 2) * sum(db .^ 2)));
end
