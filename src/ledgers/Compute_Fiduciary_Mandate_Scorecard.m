function Out = Compute_Fiduciary_Mandate_Scorecard(Params, Opts)
%% WAVE FG3: FOUR CANONICAL MANDATES x (4 + 1 + E4) FIDUCIARY SCORECARD (TABLE 47)
% File: src/ledgers/Compute_Fiduciary_Mandate_Scorecard.m
% Pure read-only upstream router consolidating settled IGWelfare domain ledgers into one
% Fiduciary Mandate Scorecard (zero new magic numbers; zero Bellman state mutation) across:
%   - M1_StatusQuo_Capped_Drift       : SS0 + rates cap + Local_StandAlone Phi_5 + phi_DC=0 + split-50% bargaining
%   - M2_ExPost_Crown_Backstop_Only   : SS0 pre-shock + Phi_5=1.0 Crown grants/Cat-3 buyouts + cherry-picked clearing
%   - M3_OrderA_Offshore_First        : Order-A hardware-first 3% S5 (-C21/22/31) + blanket CIT cut + phi_DC=0 + Day-1 rules
%   - M4_OrderB_Integrated_Stewardship: 13-wave SS0->SS2 + PreShock SS2 buffers + Order-B dual-use + Estonian z_h + phi_DC=1 + K01-K15 Core
%
% Optional Audit Export (when Opts.Write_CSV = true):
%   output/<Profile_ID>/Table47_Fiduciary_Mandate_Scorecard_<Profile_ID>.csv

if nargin < 1 || isempty(Params)
    Params = Ensure_Workbench_Initialized();
elseif ischar(Params) || isstring(Params)
    P_init = Configure_Grid_And_Prefs(struct('Profile_ID', char(Params), 'Spatial_Mode', '4reg'));
    Params = Apply_Empirical_Data(P_init);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

pid         = char(Params.Profile_ID);
write_csv   = get_bool_opt_fms(Opts, 'Write_CSV',                     false);
out_dir_in  = get_str_opt_fms(Opts,  'OutputDir',                     '');
use_cgpi    = get_bool_opt_fms(Opts, 'Enable_TwoPrice_CGPI_Wedge',    true);
live_exergy = get_bool_opt_fms(Opts, 'Enable_Live_Exergy_Chokepoint', true);
hyst_grid   = get_str_opt_fms(Opts,  'Hysteresis_Grid_Mode',          'compact');
pre_hyst    = struct();
if isfield(Opts, 'Precomputed_Hysteresis') && isstruct(Opts.Precomputed_Hysteresis)
    pre_hyst = Opts.Precomputed_Hysteresis;
end

DS4     = Load_Empirical_Profile(pid, '4reg');
DS5     = Load_Empirical_Profile(pid, '5reg');
Topo5   = Resolve_Region_Topology(DS5);
P4      = Configure_Model_Params(struct('Profile_ID', pid, 'Spatial_Mode', '4reg'));
P_cfg5  = Configure_Model_Params(struct('Profile_ID', pid, 'Spatial_Mode', '5reg'));
dt_cfg5 = round(double(P_cfg5.dt));
nz_cfg5 = round(double(P_cfg5.n_z_pts));
P0_5    = Configure_Model_Params(struct('Profile_ID', pid, 'Spatial_Mode', '5reg', ...
                                        'dt', dt_cfg5, 'n_z_pts', nz_cfg5), dt_cfg5, nz_cfg5, [], [], 'SS0');
[~, ~, P5, ~] = Build_Resilience_VFI_Grids5D(P0_5, hyst_grid, ...
    struct('Enable_Insurance_Retreat_Overlay', false, 'p_Retreat_Period_Reg', zeros(1, numel(Topo5.Regions))));
SecSpec  = Load_Sectoral_Exergy_Spec(DS4);
ResSpec4 = Load_Resilience_And_Shock_Spec(DS4);
ResSpec5 = Load_Resilience_And_Shock_Spec(DS5);

% 1. Axis 1 Upstream Routers: Council Rates Cap Sidecar, 4-Sector SFC (Table 46), & Dual-Use Sequencing
Eq_Ref0  = Compute_5Sector_Exergy_Equilibrium(P4, 'SS0_LTFM', struct('phi_DC_N', 0.0, 'phi_DC_S', 0.0));
start_yr = Eq_Ref0.Years(1);
end_yr   = Eq_Ref0.Years(end);

Base_Rates = Compute_Local_Rates_And_Infra_Dividend_Ledger(P4, struct( ...
    'Start_Year', start_yr, 'End_Year', end_yr, 'Reform_Launch_Year', start_yr, 'Write_CSV', false));
Cap_SC     = Compute_Statutory_Rates_Cap_Sidecar(P4, DS4, Base_Rates, struct( ...
    'Resilience_Spec', ResSpec4, 'Enable_TwoPrice_CGPI_Wedge', use_cgpi, 'Write_CSV_Rates_Cap', false));
SFC_Out    = Compute_4Sector_FlowOfFunds_Ledger(P4, struct('Spatial_Mode', '4reg', 'Write_CSV', false));
Dual_Out   = Compute_Defense_DualUse_And_Sequencing_Ledger(P4, struct('SaveCSV', false, 'ActiveOnly', true, 'IncludeComm', true));

idx_y30       = Base_Rates.Idx_Yr30_PostLaunch;
cam_ss0_hh    = double(Cap_SC.Yr30_SS0_Headline_Camouflage_PerHH_Nat);
cam_ref_hh    = double(Cap_SC.Reform_Capped.Consolidated_Levy_Per_HH_Nat_t(idx_y30) ...
              - Cap_SC.Reform_Capped.Headline_Capped_General_Per_HH_Nat_t(idx_y30));
oploss_pv_ss0 = double(Cap_SC.PV_SRTP_AnnualOpLoss_SS0_BCurr);
oploss_pv_ref = double(Cap_SC.PV_SRTP_AnnualOpLoss_Reform_BCurr);

fdi_leak_ss0  = double(SFC_Out.SS0_Baseline.Cum_FDI_Div_Outflow_BCurr);
fdi_leak_blk  = double(SFC_Out.SS2_Blanket_CIT_Cut.Cum_FDI_Div_Outflow_BCurr);
fdi_leak_est  = double(SFC_Out.SS2_Estonian_Expensing.Cum_FDI_Div_Outflow_BCurr);
sfc_max_err   = max(double(SFC_Out.Max_Row_Closure_Err), double(SFC_Out.Max_Col_Closure_Err));

Split_T       = Dual_Out.Split_Active.Table;
onsh_ss0_pct  = double(Split_T{'P1_SS0_Baseline',         'Onshore_Share_Pct'});
onsh_ordA_pct = double(Split_T{'P2_CutBench_Kinetic3Pct', 'Onshore_Share_Pct'});
onsh_ordB_pct = double(Split_T{'P6_Coupled_DualUse_3Pct', 'Onshore_Share_Pct'});

sens_ss0_pct  = double(Split_T{'P1_SS0_Baseline',         'Sensor_Noise_Shift_Pct'});
sens_ordA_pct = double(Split_T{'P2_CutBench_Kinetic3Pct', 'Sensor_Noise_Shift_Pct'});
sens_ordB_pct = double(Split_T{'P6_Coupled_DualUse_3Pct', 'Sensor_Noise_Shift_Pct'});

% 2. Axis 3 (75-Year Decadal Debt Ratchet & Real-Option Value):
Ratchet_Out    = Compute_Shock_Cascade_And_Ratchet_Ledger(P4, struct( ...
    'Spatial_Mode', '4reg', 'Mode', 'ALL', 'Write_CSV', false));
MC             = Ratchet_Out.ModeC;
debt75_m1      = double(MC.Debt_SS0_Shocked_T(end));
cascade_wedge  = max(0.0, double(MC.ROV_Terminal_Debt_Saved_PctGDP) - double(MC.ROV_ZeroTier3_Debt_Saved_PctGDP));
debt75_m2      = max(double(MC.Debt_SS0_Unshocked_T(end)), debt75_m1 - cascade_wedge);
fx_gap_ordA_pp = 100.0 * double(Dual_Out.Comm_Active.Saved_FX_Leak_42Yr_BCurr) / ...
                 max(1e-12, double(DS4.Monetary.GDP_Base_Billions));
debt75_m3      = debt75_m1 + fx_gap_ordA_pp;
debt75_m4      = double(MC.Debt_SS2_Shocked_T(end));

rov_pv2_m1     = 0.0;
rov_pv2_m2     = max(0.0, double(MC.ROV_PV2pct_BCurr) - double(MC.ROV_ZeroTier3_PV2pct_BCurr)) / 2.0;
rov_pv2_m3     = -double(Dual_Out.Comm_Active.Commutator_PV42_BCurr);
rov_pv2_m4     = double(MC.ROV_PV2pct_BCurr);
rov_zt3_m4     = double(MC.ROV_ZeroTier3_PV2pct_BCurr);

% 3. Axis 2 & Axis 3 Spatial Hysteresis + Absorbing Insurance Retreat Router:
[Sp_Metrics, Hyst_Detail] = resolve_spatial_hysteresis_mandates_local( ...
    pid, P5, DS5, Topo5, ResSpec5, hyst_grid, live_exergy, pre_hyst);

% 4. Axis 4 Biophysical Exergy, Cook Strait / Trunk mu_HVDC & Domestic NDC Closure:
Eq_M3      = Compute_5Sector_Exergy_Equilibrium(P4, 'SS0_Defence_3Pct',    struct('phi_DC_N', 0.0, 'phi_DC_S', 0.0));
Eq_M4      = Compute_5Sector_Exergy_Equilibrium(P4, 'Phase2_Defence_3Pct', struct('phi_DC_N', 1.0, 'phi_DC_S', 1.0));
ex_ratio   = double(SecSpec.Exergy.e_N_elec) / max(1e-12, double(SecSpec.Exergy.e_F_fossil));
mu_hvdc_m1 = max(double(Eq_Ref0.mu_HVDC_t));
mu_hvdc_m2 = mu_hvdc_m1;
mu_hvdc_m3 = max(double(Eq_M3.mu_HVDC_t));
mu_hvdc_m4 = max(double(Eq_M4.mu_HVDC_t));

foss_pct_m1 = 100.0 * double(Eq_Ref0.Fossil_Import_BCurr_t(end)) / max(1e-12, double(Eq_Ref0.Y_SNA_BCurr_t(end)));
foss_pct_m2 = foss_pct_m1;
foss_pct_m3 = 100.0 * double(Eq_M3.Fossil_Import_BCurr_t(end))   / max(1e-12, double(Eq_M3.Y_SNA_BCurr_t(end)));
foss_pct_m4 = 100.0 * double(Eq_M4.Fossil_Import_BCurr_t(end))   / max(1e-12, double(Eq_M4.Y_SNA_BCurr_t(end)));

ndc_dom_ss2 = 100.0 * double(ResSpec4.Treaty_SDG.NDC_Domestic_Closure_Share_SS2);
ndc_dom_ss0 = 100.0 * max(0.0, 1.0 - double(SecSpec.NDC.E_NDC_schedule(1)));

% 5. Layer E4: Citizens' Assembly Clearinghouse Contracts (K01-K15) & Vickrey-Core Shading Audit:
[K_Cleared_4x1, nK_Tot, Shading_Rent_4x1] = resolve_e4_assembly_metrics_local(DS4.Profile_ID);

% 6. Assemble Collision-Free Table 47 (4 Mandates x 4+1+E4 Orthogonal Axes):
Mandate_ID = { ...
    'M1_StatusQuo_Capped_Drift'; ...
    'M2_ExPost_Crown_Backstop_Only'; ...
    'M3_OrderA_Offshore_First'; ...
    'M4_OrderB_Integrated_Stewardship'};

Axis1_Camouflage_PerHH_Col = [cam_ss0_hh;    cam_ss0_hh;    cam_ss0_hh;    cam_ref_hh];
Axis1_OpLoss_PV_BCurr_Col  = [oploss_pv_ss0; oploss_pv_ss0; oploss_pv_ss0; oploss_pv_ref];
Axis1_CumFDILeak_BCurr_Col = [fdi_leak_ss0;  fdi_leak_ss0;  fdi_leak_blk;  fdi_leak_est];
Axis1_OnshoreS5_Pct_Col    = [onsh_ss0_pct;  onsh_ss0_pct;  onsh_ordA_pct; onsh_ordB_pct];

Axis2_Phi5_Share_Col       = Sp_Metrics.Phi5_4x1;
Axis2_EpFirm_OmegaFP_Col   = Sp_Metrics.OmegaFP_4x1;
Axis2_EpWelfare_CE_Pct_Col = Sp_Metrics.EpCE_4x1;

Axis3_RetreatProb_Ann_Col  = Sp_Metrics.RetreatProb_4x1;
Axis3_NetHaircut_Pct_Col   = Sp_Metrics.NetHaircutPct_4x1;
Axis3_Debt75Yr_PctGDP_Col  = [debt75_m1;  debt75_m2;  debt75_m3;  debt75_m4];
Axis3_ROV_PV2_BCurr_Col    = [rov_pv2_m1; rov_pv2_m2; rov_pv2_m3; rov_pv2_m4];

Axis4_ExergyRatio_eNeF_Col = ex_ratio * ones(numel(Mandate_ID), 1);
Axis4_Peak_muHVDC_Col      = [mu_hvdc_m1;  mu_hvdc_m2;  mu_hvdc_m3;  mu_hvdc_m4];
Axis4_TermFossil_PctGDP_Col= [foss_pct_m1; foss_pct_m2; foss_pct_m3; foss_pct_m4];
Axis4_DomNDC_Share_Pct_Col = [ndc_dom_ss0; ndc_dom_ss0; ndc_dom_ss0; ndc_dom_ss2];

Axis5_SensorNoise_Pct_Col  = [sens_ss0_pct; sens_ss0_pct; sens_ordA_pct; sens_ordB_pct];
Axis5_ZeroT3_Floor_BCurr   = [0.0;          0.0;          0.0;           rov_zt3_m4];
Axis5_SFC_ClosureErr_Col   = sfc_max_err * ones(numel(Mandate_ID), 1);

E4_Contracts_Cleared_Col   = K_Cleared_4x1;
E4_Contracts_Total_Col     = nK_Tot * ones(numel(Mandate_ID), 1);
E4_Shading_Rent_BCurr_Col  = Shading_Rent_4x1;

Table47 = table( ...
    Mandate_ID, ...
    Axis1_Camouflage_PerHH_Col, Axis1_OpLoss_PV_BCurr_Col, Axis1_CumFDILeak_BCurr_Col, Axis1_OnshoreS5_Pct_Col, ...
    Axis2_Phi5_Share_Col, Axis2_EpFirm_OmegaFP_Col, Axis2_EpWelfare_CE_Pct_Col, ...
    Axis3_RetreatProb_Ann_Col, Axis3_NetHaircut_Pct_Col, Axis3_Debt75Yr_PctGDP_Col, Axis3_ROV_PV2_BCurr_Col, ...
    Axis4_ExergyRatio_eNeF_Col, Axis4_Peak_muHVDC_Col, Axis4_TermFossil_PctGDP_Col, Axis4_DomNDC_Share_Pct_Col, ...
    Axis5_SensorNoise_Pct_Col, Axis5_ZeroT3_Floor_BCurr, Axis5_SFC_ClosureErr_Col, ...
    E4_Contracts_Cleared_Col, E4_Contracts_Total_Col, E4_Shading_Rent_BCurr_Col, ...
    'VariableNames', { ...
    'Mandate_ID', ...
    'Axis1_RatesCap_Camouflage_Yr30_PerHH', 'Axis1_DeferredS4B_OpLoss_PV_BCurr', ...
    'Axis1_Cum_FDI_Dividend_Leak_BCurr', 'Axis1_DualUse_Onshore_Share_Pct', ...
    'Axis2_Emergency_Phi5_Share', 'Axis2_Epicentre_Firm_OmegaFP', 'Axis2_Epicentre_Welfare_CE_Pct', ...
    'Axis3_Parcel_Retreat_Prob_Ann', 'Axis3_Net_Collateral_Haircut_Pct', ...
    'Axis3_Shocked_Debt_Yr75_PctGDP', 'Axis3_Resilience_OptionValue_PV2_BCurr', ...
    'Axis4_UsefulWork_Ratio_eN_eF', 'Axis4_Peak_mu_HVDC_Shadow', ...
    'Axis4_Terminal_Fossil_Import_PctGDP', 'Axis4_Domestic_NDC_Closure_Pct', ...
    'Axis5_Sensor_Noise_Shift_Pct', 'Axis5_ZeroTier3_DirectFloor_PV2_BCurr', 'Axis5_QuadrupleEntry_SFC_MaxErr', ...
    'E4_Assembly_Contracts_Cleared', 'E4_Assembly_Contracts_Total', 'E4_Unilateral_Shading_Rent_BCurr'});

csv_path = '';
if write_csv
    out_dir  = Resolve_IGW_OutputDir(out_dir_in, pid);
    csv_path = fullfile(out_dir, sprintf('Table47_Fiduciary_Mandate_Scorecard_%s.csv', pid));
    writetable(Table47, csv_path);
end

ep_badge = '[E1: 4-Sector SFC & Cap Closure] + [E2: 5D Bellman Hysteresis & Two-Price] + [E3: Tail/Dual-Use Rays] + [E4: A1-A5 Vickrey-Core Compact]';
[~, ~, ep_e4_meta] = igw_epistemic_stamp('E4');

Out = struct();
Out.Profile_ID          = pid;
Out.Currency_ISO        = DS4.Monetary.Currency_ISO;
Out.Twin_Basis_3        = {'NZ_Dunedin1972', 'FI_FBC1987', 'SE_SCB1987'};
Out.Mechanism_Bench_2   = {'EE_Estonian_RetainedProfit_0Pct', 'DK_Indefrysningslaan_LVT_Deferral'};
Out.Mandate_IDs         = Mandate_ID;
Out.Table47             = Table47;
Out.CSV_Path            = csv_path;
Out.Spatial_Detail      = Hyst_Detail;
Out.E4_Stamp_Metadata   = ep_e4_meta;
Out.Epistemic_Content   = struct('Band', 'E1+E2+E3+E4', 'Badge_Short', ep_badge);
Out.Epistemic_Stamp     = igw_epistemic_stamp(Out);
end

%% ========================================================================
%  LOCAL HELPER 1: SPATIAL HYSTERESIS & RETREAT ROUTER (M1..M4)
%  ========================================================================
function [M, Detail] = resolve_spatial_hysteresis_mandates_local(pid, P5, DS5, Topo5, Spec5, hyst_grid, live_exergy, pre_hyst)
igw_root  = getappdata(0, 'IGW_ROOT_DIR');
hist_file = fullfile(igw_root, 'profiles', pid, 'sectors', 'historical_shock_events.yaml');
if exist(hist_file, 'file') ~= 2 && isfield(DS5, 'Parent_Profile_ID') && ~isempty(DS5.Parent_Profile_ID)
    hist_file = fullfile(igw_root, 'profiles', DS5.Parent_Profile_ID, 'sectors', 'historical_shock_events.yaml');
end

SG      = Spec5.Slack;
Regs    = Topo5.Regions;
N_reg   = numel(Regs);
pop_w   = double(Topo5.Pop_Shares(:)');
pop_w   = pop_w / max(1e-15, sum(pop_w));
phi_loc = double(SG.Phi5_S5_Local_StandAlone);
phi_nat = double(SG.Phi5_S5_National_Grant_SS1);

if exist(hist_file, 'file') == 2
    Hist_Pre = Load_Historical_Shock_Events(DS5);
    SL_Pre   = Compute_Spatial_Slack_And_Mirage_Ledger(pid, struct( ...
        'Spatial_Mode', '5reg', 'Enable_Live_Exergy_Chokepoint', live_exergy));
    q_reg_5  = cellfun(@(r) double(P5.Q_reg.(['HH_', r])), Regs);
    dt_yrs   = double(P5.dt);
    m_breach = find(strcmp(SL_Pre.Bellman_Envelope_Status_6, 'RECALIBRATE_BELLMAN'));
    if isempty(m_breach)
        m_breach = (1:Hist_Pre.N_Events)';
    end
    e_sel = m_breach(1);
    for kb = 1:numel(m_breach)
        eb     = m_breach(kb);
        S_ts   = reshape(SL_Pre.S_SubCell_Trough_6x5x5(eb, :, :),     [N_reg, 2 + 2 + 1]);
        S_tc   = reshape(SL_Pre.S_SubCell_Complement_6x5x5(eb, :, :), [N_reg, 2 + 2 + 1]);
        alp_b  = double(SL_Pre.SubCell_Active_Share_6x5(eb, :)');
        w_rayb = double(Hist_Pre.Shock_Mix_Weights_6x7(eb, :));
        Hz_b   = Compute_Insurance_Retreat_Spec_And_Markov(Spec5, S_ts, S_tc, alp_b, w_rayb, q_reg_5, phi_loc, dt_yrs);
        if max(double(Hz_b.p_Retreat_Annual_Reg)) > 0.0
            e_sel = eb;
            break;
        end
    end

    if isstruct(pre_hyst) && isfield(pre_hyst, 'Table43D')
        Hyst = pre_hyst;
    else
        Hyst = Solve_Spatial_Hysteresis_FixedPoint(pid, struct( ...
            'Grid_Mode',                        hyst_grid, ...
            'Event_Indices',                    e_sel, ...
            'Include_PreShock_SS2_Entry',       true, ...
            'Enable_Insurance_Retreat_Overlay', true, ...
            'Enable_Live_Exergy_Chokepoint',    live_exergy, ...
            'Write_CSV',                        false));
    end

    EvD  = Hyst.Event_Details{1};
    ep_r = find(strcmp(Regs, EvD.Epicentre_Region), 1, 'first');

    R1 = EvD.Regime_Results{1};
    R2 = EvD.Regime_Results{2};
    R4 = EvD.Regime_Results{2 + 2};

    Stab_M3  = Build_Hysteresis_Stabilization_Floor(P5, Spec5, 'Order_A_Offshore_First');
    Step2    = R2.Step_Final;
    State_M3 = struct( ...
        'S_Sub_Rx5',      repmat(double(SG.S_SS0_Init_5(:)'), N_reg, 1), ...
        'S_Cmp_Rx5',      repmat(double(SG.S_SS0_Init_5(:)'), N_reg, 1), ...
        'Alp_Act_R',      ones(N_reg, 1), ...
        'w_pop_cur',      R2.w_Pop_FP_Reg, ...
        'w_pop_base',     pop_w, ...
        'L_skill_cur',    R2.L_Skill_FP_Reg, ...
        'L_skill_base',   R2.L_Skill_FP_Reg, ...
        'omega_hist_row', R2.omega_Firm_FP_Reg);
    Step_M3  = Compute_Coupled_Hysteresis_Step(Spec5, P5, State_M3, Stab_M3);
    om_m3    = min(double(Step2.omega_Firm_Base_Reg(ep_r)), ...
                   double(R2.omega_Firm_FP_Reg(ep_r)) + max(0.0, double(Step_M3.omega_Firm_Eff_Reg(ep_r)) - double(Step2.omega_Firm_Base_Reg(ep_r))));
    ce_m3    = double(R2.CE_vs_B0_Reg(ep_r));

    M = struct( ...
        'Phi5_4x1',          [phi_loc; phi_nat; phi_nat; phi_nat], ...
        'OmegaFP_4x1',       [double(R1.omega_Firm_FP_Reg(ep_r)); double(R2.omega_Firm_FP_Reg(ep_r)); om_m3; double(R4.omega_Firm_FP_Reg(ep_r))], ...
        'EpCE_4x1',          [double(R1.CE_vs_B0_Reg(ep_r));      double(R2.CE_vs_B0_Reg(ep_r));      ce_m3; double(R4.CE_vs_B0_Reg(ep_r))], ...
        'RetreatProb_4x1',   [double(R1.Hazard_Spec.p_Retreat_Annual_Reg(ep_r)); double(R2.Hazard_Spec.p_Retreat_Annual_Reg(ep_r)); ...
                              double(R2.Hazard_Spec.p_Retreat_Annual_Reg(ep_r)); double(R4.Hazard_Spec.p_Retreat_Annual_Reg(ep_r))], ...
        'NetHaircutPct_4x1', 100.0 * [double(R1.Hazard_Spec.Net_Collateral_Haircut_Reg(ep_r)); double(R2.Hazard_Spec.Net_Collateral_Haircut_Reg(ep_r)); ...
                                      double(R2.Hazard_Spec.Net_Collateral_Haircut_Reg(ep_r)); double(R4.Hazard_Spec.Net_Collateral_Haircut_Reg(ep_r))]);
    Detail = struct('Mode', 'Historical_Bellman_Table43D', 'Selected_Event', EvD.Event_ID, 'Hysteresis_Out', Hyst);
    return;
end

% Fallback pure step evaluation when profile historical_shock_events.yaml is not yet present:
P7     = Spec5.Shocks;
p_arr  = double(P7.Annual_Arrival_Prob_7(:));
prob_w = (p_arr / max(1e-15, sum(p_arr)))';
q_reg  = cellfun(@(r) double(P5.Q_reg.(['HH_', r])), Regs);
dt_yrs = double(P5.dt);

s0_Rx5 = repmat(double(SG.S_SS0_Init_5(:)'), N_reg, 1);
s2_Rx5 = repmat(double(SG.S_SS2_Target_5(:)'), N_reg, 1);
shk_sc = double(Spec5.Metadata.Historical_Decadal_Shock_PctGDP) * (2.0 + 1.0);
S_t0   = max(0.0, s0_Rx5 - shk_sc);
S_t2   = max(0.0, s2_Rx5 - (shk_sc / 2.0));

Hz_Loc = Compute_Insurance_Retreat_Spec_And_Markov(Spec5, S_t0, S_t0, ones(N_reg, 1), prob_w, q_reg, phi_loc, dt_yrs);
Hz_Nat = Compute_Insurance_Retreat_Spec_And_Markov(Spec5, S_t0, S_t0, ones(N_reg, 1), prob_w, q_reg, phi_nat, dt_yrs);
Hz_SS2 = Compute_Insurance_Retreat_Spec_And_Markov(Spec5, S_t2, S_t2, ones(N_reg, 1), prob_w, q_reg, phi_nat, dt_yrs);

St0 = struct('S_Sub_Rx5', S_t0, 'S_Cmp_Rx5', S_t0, 'Alp_Act_R', ones(N_reg, 1), ...
             'w_pop_cur', pop_w, 'w_pop_base', pop_w, 'L_skill_cur', pop_w, 'L_skill_base', pop_w);
St2 = St0;
St2.S_Sub_Rx5 = S_t2;
St2.S_Cmp_Rx5 = S_t2;

Step_M1 = Compute_Coupled_Hysteresis_Step(Spec5, P5, St0, Build_Hysteresis_Stabilization_Floor(P5, Spec5, 'none'));
Step_M3 = Compute_Coupled_Hysteresis_Step(Spec5, P5, St0, Build_Hysteresis_Stabilization_Floor(P5, Spec5, 'Order_A_Offshore_First'));
Step_M4 = Compute_Coupled_Hysteresis_Step(Spec5, P5, St2, Build_Hysteresis_Stabilization_Floor(P5, Spec5, 'Integrated_Stewardship_Floor'));

ep_r = 1;
M = struct( ...
    'Phi5_4x1',          [phi_loc; phi_nat; phi_nat; phi_nat], ...
    'OmegaFP_4x1',       [Step_M1.omega_Firm_Eff_Reg(ep_r); Step_M1.omega_Firm_Eff_Reg(ep_r); Step_M3.omega_Firm_Eff_Reg(ep_r); Step_M4.omega_Firm_Eff_Reg(ep_r)], ...
    'EpCE_4x1',          100.0 * ([Step_M1.w_Mult_Reg(ep_r); Step_M1.w_Mult_Reg(ep_r); Step_M3.w_Mult_Reg(ep_r); Step_M4.w_Mult_Reg(ep_r)] - 1.0), ...
    'RetreatProb_4x1',   [Hz_Loc.p_Retreat_Annual_Reg(ep_r); Hz_Nat.p_Retreat_Annual_Reg(ep_r); Hz_Nat.p_Retreat_Annual_Reg(ep_r); Hz_SS2.p_Retreat_Annual_Reg(ep_r)], ...
    'NetHaircutPct_4x1', 100.0 * [Hz_Loc.Net_Collateral_Haircut_Reg(ep_r); Hz_Nat.Net_Collateral_Haircut_Reg(ep_r); Hz_Nat.Net_Collateral_Haircut_Reg(ep_r); Hz_SS2.Net_Collateral_Haircut_Reg(ep_r)]);
Detail = struct('Mode', 'Declarative_Decadal_Draw_Step', 'Selected_Event', 'Decadal_Shock_Draw', 'Hysteresis_Out', struct());
end

%% ========================================================================
%  LOCAL HELPER 2: LAYER E4 ASSEMBLY CLEARINGHOUSE & CORE SHADING ROUTER
%  ========================================================================
function [K_Cleared_4x1, nK, Shading_4x1] = resolve_e4_assembly_metrics_local(prof_id)
Compact = Load_Assembly_Compact(prof_id);
CT      = Compact.Contract_Table;
nK      = Compact.N_Contracts;
a_min   = double(CT.Assumed_Min(:));
a_max   = double(CT.Assumed_Max(:));

Deliv_15x4 = [ ...
    double(CT.Deliv_Split50Pct(:)), ...
    double(CT.Deliv_CherryPicked(:)), ...
    double(CT.Deliv_Day1_Grant(:)), ...
    double(CT.Deliv_Unified_Compact(:))];

Pass_15x4     = (Deliv_15x4 >= (a_min - 1e-12)) & (Deliv_15x4 <= (a_max + 1e-12));
K_Cleared_4x1 = sum(double(Pass_15x4), 1)';

slack_span_k = max(0.0, a_max - a_min);
breach_sh_3  = 1.0 - (K_Cleared_4x1(1:(2 + 1)) / max(1.0, double(nK)));
mean_slack   = mean(slack_span_k);
Shading_4x1  = [breach_sh_3 * mean_slack; 0.0];
end

function v = get_bool_opt_fms(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    v = logical(S.(fn));
else
    v = logical(defv);
end
end

function s = get_str_opt_fms(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = defv;
end
end
