function Stab = Build_Hysteresis_Stabilization_Floor(Params_Base, Spec, Regime_Mode)
%% WAVE H2-C1: PURE UPSTREAM DUAL-USE PROCUREMENT & RING-4 CLEAN-EXERGY STABILIZATION ADAPTER
% File: src/ledgers/Build_Hysteresis_Stabilization_Floor.m
% Extracts normalized [1 x N_reg] Dual-Use capability procurement and Ring-4 clean-exergy /
% innovation stabilization signals directly from Apply_Policy_Regime and
% Compute_5Sector_Exergy_Equilibrium (zero magic numbers; zero regional loops; 0-ULP at SS0).

CH    = Spec.Coupled_Hysteresis;
SG    = Spec.Slack;
Regs  = Params_Base.Regions;
N_reg = numel(Regs);
mode_s = lower(strtrim(char(Regime_Mode)));

is_floor_active = strcmp(mode_s, 'integrated_stewardship_floor') || ...
                  strcmp(mode_s, 'stewardship_floor') || ...
                  strcmp(mode_s, 'dualuse_ring4_floor');

if ~is_floor_active
    Stab = struct( ...
        'Regime_Mode',             mode_s, ...
        'Is_Active',               false, ...
        'DualUse_Signal_Row',      zeros(1, N_reg), ...
        'Ring4_Signal_Row',        zeros(1, N_reg), ...
        'S4B_Renewal_Closure_01',  0.0, ...
        'Survival_Floor_Lift_Row', zeros(1, N_reg), ...
        'S_Target_SS1_5',          double(SG.S_SS1_Target_5(:)'));
    return;
end

% 1. Regional Dual-Use local procurement progress from Apply_Policy_Regime ('SS2' vs 'SS0'):
P_SS2         = Apply_Policy_Regime(Params_Base, 'SS2');
phi_loc_0_row = double(Params_Base.phi_local_SS0(:)');
phi_loc_2_row = double(Params_Base.phi_local_SS2(:)');
phi_act_row   = double(P_SS2.active_phi_local_vec(:)');
proc_prog_row = min(1.0, max(0.0, (phi_act_row - phi_loc_0_row) ./ max(1e-12, phi_loc_2_row - phi_loc_0_row)));

% 2. Upstream 5-Sector Dual-Use (Sector 5 + Sector 4B) & Ring-4 (phi_DC = 1 + Sector 2) gains:
Eq_SS0  = Compute_5Sector_Exergy_Equilibrium(Params_Base, 'SS0_LTFM');
Eq_Stab = Compute_5Sector_Exergy_Equilibrium(Params_Base, 'Phase2_Defence_3Pct', ...
    struct('phi_DC_N', 1.0, 'phi_DC_S', 1.0));

hor_yr  = Eq_SS0.Years(1) + round(double(CH.Stabilization_Eval_Horizon_Yrs));
idx_hor = find(Eq_SS0.Years == hor_yr, 1, 'first');
if isempty(idx_hor)
    idx_hor = numel(Eq_SS0.Years);
end

d_exergy_row = max(0.0, (Eq_Stab.Exergy_Gain_Reg_TxN(idx_hor, :) ./ max(1e-12, Eq_SS0.Exergy_Gain_Reg_TxN(idx_hor, :))) - 1.0);
d_s2_innov   = max(0.0, (Eq_Stab.Y_Sector_SNA_Tx6(idx_hor, 2)    /  max(1e-12, Eq_SS0.Y_Sector_SNA_Tx6(idx_hor, 2)))    - 1.0);
d_s5_dual    = max(0.0, (Eq_Stab.Y_Sector_SNA_Tx6(idx_hor, 6)    /  max(1e-12, Eq_SS0.Y_Sector_SNA_Tx6(idx_hor, 6)))    - 1.0);
d_s4b_cap    = max(0.0, (Eq_Stab.Y_S4B_Effective_Cap_BCurr_t(idx_hor) / max(1e-12, Eq_SS0.Y_S4B_Effective_Cap_BCurr_t(idx_hor))) - 1.0);

dual_cap_01  = d_s5_dual  / (1.0 + d_s5_dual);
s2_innov_01  = d_s2_innov / (1.0 + d_s2_innov);
s4b_close_01 = d_s4b_cap  / (1.0 + d_s4b_cap);

iota_row      = double(Params_Base.Regional_Rates_Intensity_Vec(:)');
dual_sig_row  = (proc_prog_row + iota_row * dual_cap_01) / 2.0;
ring4_sig_row = d_exergy_row + s2_innov_01 * ones(1, N_reg);

w_dual   = double(CH.DualUse_Procurement_Survival_Weight);
w_ring4  = double(CH.Ring4_CleanExergy_Survival_Weight);
lift_row = w_dual * dual_sig_row + w_ring4 * ring4_sig_row;

Stab = struct( ...
    'Regime_Mode',             mode_s, ...
    'Is_Active',               true, ...
    'DualUse_Signal_Row',      dual_sig_row, ...
    'Ring4_Signal_Row',        ring4_sig_row, ...
    'S4B_Renewal_Closure_01',  s4b_close_01, ...
    'Survival_Floor_Lift_Row', lift_row, ...
    'S_Target_SS1_5',          double(SG.S_SS1_Target_5(:)'));
end
