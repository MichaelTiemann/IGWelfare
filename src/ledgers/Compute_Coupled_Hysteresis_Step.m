function Step = Compute_Coupled_Hysteresis_Step(Spec, Params_Base, State_In, Stab_Floor)
%% WAVE H2-C1: VECTORIZED DIXIT-PINDYCK FIRM HYSTERESIS & REGIONAL TAX-BASE DENOMINATOR STEP
% File: src/ledgers/Compute_Coupled_Hysteresis_Step.m
% Zero-loop vectorized evaluation across all N_reg regions simultaneously:
%   1. Convex Sub-Cell S1/S4 Reliability + Skill Density + Dual-Use/Ring-4 Survival Floor -> S14_eff.
%   2. Dixit-Pindyck Sunk-Cost Asymmetric Firm Transitions (p_up, p_dn):
%        - Abandonment surge activates only when S14_eff < S_crit.
%        - Greenfield re-entry requires clearing S_crit + dS_hyst once trough/history abandonment
%          occurs, keeping p_up << p_dn inside the deadband [S_crit, S_crit + dS_hyst).
%   3. Endogenous Regional Tradable Wage Offer w_reg(omega_firm) from upstream (z_firm_low, z_firm_high).
%   4. Shared Commercial + Residential Tax-Base Denominator D_base(w_pop, omega_firm) concentrating
%      fixed trunk network overhead, municipal recovery debt service, and water carve-out surcharges.

CH    = Spec.Coupled_Hysteresis;
SG    = Spec.Slack;
Regs  = Params_Base.Regions;
N_reg = numel(Regs);

if nargin < 4 || isempty(Stab_Floor)
    Stab_Floor = Build_Hysteresis_Stabilization_Floor(Params_Base, Spec, 'none');
end

w_s1     = double(CH.S1_Trunk_Reliability_Weight);
s_crit   = double(CH.Abandonment_S14_Threshold);
ds_hyst  = double(CH.ReEntry_Hysteresis_Deadband);
dp_exit  = double(CH.Exit_Hazard_Surge_Max);
gam_exit = double(CH.Exit_Hazard_Convexity_Gamma);
pdn_cap  = double(CH.Downgrade_Prob_Cap);
rho_sunk = double(CH.Sunk_ReEntry_Suppression_Floor);
pup_flr  = double(CH.Upgrade_Prob_Floor);
pup_cap  = double(CH.Upgrade_Prob_Cap);
eta_up   = double(CH.Stewardship_Upgrade_Elasticity);
nu_skill = double(CH.Skill_Density_Survival_Elasticity);
eta_wage = double(CH.Tradable_Anchor_Wage_PassThrough);
w_floor  = double(CH.Regional_Wage_Floor_Ratio);
th_comm0 = double(CH.Commercial_Rating_Base_Share_SS0);
th_trunk = double(CH.Fixed_Trunk_Overhead_Share_Ebar);
den_flr  = double(CH.TaxBase_Denominator_Floor);

s_ss0_5  = double(SG.S_SS0_Init_5(:)');
s14_ss0  = w_s1 * s_ss0_5(1) + (1.0 - w_s1) * s_ss0_5(4);

% Upstream SS0 firm Markov & productivity vectors [N_reg x 1]:
p_up0_col  = double(Params_Base.p_zh_upgrade_vec(:));
p_dn0_col  = double(Params_Base.p_zl_downgrade_v(:));
omega0_col = p_up0_col ./ max(1e-12, p_up0_col + p_dn0_col);
z_low_col  = double(Params_Base.z_firm_low_vec(:));
z_high_col = double(Params_Base.z_firm_high_vec(:));
zbar0_col  = (1.0 - omega0_col) .* z_low_col + omega0_col .* z_high_col;

w_reg0_col = reshape(cellfun(@(r) double(Params_Base.w_reg.(['HH_', r])), Regs), [N_reg, 1]);
ebar0_col  = reshape(cellfun(@(r) double(Params_Base.ebar_energy.(['HH_', r])), Regs), [N_reg, 1]);

% 1. Convex sub-cell effective S1/S4 reliability + optional Sector 4B preventive renewal closure:
alp_col   = min(1.0, max(0.0, double(State_In.Alp_Act_R(:))));
S_sub_in  = double(State_In.S_Sub_Rx5);
S_cmp_in  = double(State_In.S_Cmp_Rx5);

s4b_cl    = double(Stab_Floor.S4B_Renewal_Closure_01);
if s4b_cl > 0.0
    s_trg_row = repmat(double(Stab_Floor.S_Target_SS1_5(:)'), N_reg, 1);
    S_sub_use = S_sub_in + s4b_cl * max(0.0, s_trg_row - S_sub_in);
    S_cmp_use = S_cmp_in + s4b_cl * max(0.0, s_trg_row - S_cmp_in);
else
    S_sub_use = S_sub_in;
    S_cmp_use = S_cmp_in;
end

M_mix_Rx5   = alp_col .* double(Spec.Eval_Gate_Fn(S_sub_use)) + (1.0 - alp_col) .* double(Spec.Eval_Gate_Fn(S_cmp_use));
S_eff_Rx5   = double(Spec.Eval_Inverse_Gate_Fn(M_mix_Rx5));
s14_raw_col = w_s1 * S_eff_Rx5(:, 1) + (1.0 - w_s1) * S_eff_Rx5(:, 4);

% Optional trough reliability memory for post-shock deadband path dependence:
if isfield(State_In, 'S_Trough_Sub_Rx5') && ~isempty(State_In.S_Trough_Sub_Rx5)
    S_tsub = double(State_In.S_Trough_Sub_Rx5);
    S_tcmp = double(State_In.S_Trough_Cmp_Rx5);
    if s4b_cl > 0.0
        S_tsub = S_tsub + s4b_cl * max(0.0, repmat(double(Stab_Floor.S_Target_SS1_5(:)'), N_reg, 1) - S_tsub);
        S_tcmp = S_tcmp + s4b_cl * max(0.0, repmat(double(Stab_Floor.S_Target_SS1_5(:)'), N_reg, 1) - S_tcmp);
    end
    M_tmix_Rx5  = alp_col .* double(Spec.Eval_Gate_Fn(S_tsub)) + (1.0 - alp_col) .* double(Spec.Eval_Gate_Fn(S_tcmp));
    S_teff_Rx5  = double(Spec.Eval_Inverse_Gate_Fn(M_tmix_Rx5));
    s14_trg_col = w_s1 * S_teff_Rx5(:, 1) + (1.0 - w_s1) * S_teff_Rx5(:, 4);
else
    s14_trg_col = s14_raw_col;
end

L_cur_col    = double(State_In.L_skill_cur(:));
L_base_col   = max(1e-12, double(State_In.L_skill_base(:)));
d_skill_col  = nu_skill * ((L_cur_col ./ L_base_col) - 1.0);
lift_flr_col = double(Stab_Floor.Survival_Floor_Lift_Row(:));

s14_eff_col     = min(1.0, max(0.0, s14_raw_col + d_skill_col + lift_flr_col));
s14_trg_eff_col = min(1.0, max(0.0, s14_trg_col + d_skill_col + lift_flr_col));

% 2. Dixit-Pindyck Asymmetric Abandonment (p_dn) & Sunk-Cost Hysteresis Re-Entry (p_up):
u_exit_col = max(0.0, (s_crit - s14_eff_col) / max(1e-12, s_crit));
u_trou_col = min(1.0, max(0.0, (s_crit - s14_trg_eff_col) / max(1e-12, s_crit)));
p_dn_col   = min(pdn_cap, p_dn0_col + dp_exit * (u_exit_col .^ gam_exit));

if isfield(State_In, 'omega_hist_row') && ~isempty(State_In.omega_hist_row)
    om_hist_col = double(State_In.omega_hist_row(:));
else
    om_hist_col = omega0_col;
end
h_closed_col = min(1.0, max(0.0, 1.0 - (om_hist_col ./ max(1e-12, omega0_col))));
scarring_col = max(u_trou_col, h_closed_col);

s_reentry    = s_crit + ds_hyst;
b_band_col   = min(1.0, max(0.0, (s_reentry - s14_eff_col) / max(1e-12, ds_hyst)));
sunk_sup_col = 1.0 - (1.0 - rho_sunk) * b_band_col .* scarring_col;
stew_lift_col= 1.0 + eta_up * max(0.0, (s14_eff_col - s14_ss0) / max(1e-12, 1.0 - s14_ss0));
p_up_col     = min(pup_cap, max(pup_flr, p_up0_col .* sunk_sup_col .* stew_lift_col));

omega_new_col = p_up_col ./ max(1e-12, p_up_col + p_dn_col);

% 3D [2 x 2 x N_reg] Firm Markov tensor (zero loops):
pup_3d        = reshape(p_up_col, [1, 1, N_reg]);
pdn_3d        = reshape(p_dn_col, [1, 1, N_reg]);
Pi_Firm_2x2xR = [1.0 - pup_3d, pup_3d; pdn_3d, 1.0 - pdn_3d];
firm_row_err  = max(reshape(abs(sum(Pi_Firm_2x2xR, 2) - 1.0), [], 1));

% 3. Regional Tradable Wage Pass-Through:
zbar_new_col = (1.0 - omega_new_col) .* z_low_col + omega_new_col .* z_high_col;
w_mult_col   = max(w_floor, (zbar_new_col ./ max(1e-12, zbar0_col)) .^ eta_wage);
w_reg_new    = w_reg0_col .* w_mult_col;

% 4. Shared Commercial + Residential Fixed-Cost Denominator & Tax-Base Concentration:
w_pop_cur_col  = double(State_In.w_pop_cur(:));
w_pop_base_col = max(1e-12, double(State_In.w_pop_base(:)));
f_comm_col     = omega_new_col ./ max(1e-12, omega0_col);
f_pop_col      = w_pop_cur_col ./ w_pop_base_col;

D_base_col     = max(den_flr, th_comm0 * f_comm_col + (1.0 - th_comm0) * f_pop_col);
inv_D_col      = 1.0 ./ D_base_col;

if isfield(State_In, 'Mun_Debt_Surch_Ebar_Row') && ~isempty(State_In.Mun_Debt_Surch_Ebar_Row)
    eb_mun_col = double(State_In.Mun_Debt_Surch_Ebar_Row(:));
else
    eb_mun_col = zeros(N_reg, 1);
end
if isfield(State_In, 'Water_Carve_Surch_Ebar_Row') && ~isempty(State_In.Water_Carve_Surch_Ebar_Row)
    eb_wat_col = double(State_In.Water_Carve_Surch_Ebar_Row(:));
else
    eb_wat_col = zeros(N_reg, 1);
end

ebar_denom_wedge_col = th_trunk * ebar0_col .* (inv_D_col - 1.0);
ebar_surch_eff_col   = (eb_mun_col + eb_wat_col) .* inv_D_col;
ebar_new_col         = ebar0_col + ebar_denom_wedge_col + ebar_surch_eff_col;

Step = struct( ...
    'S14_Raw_Reg',               s14_raw_col', ...
    'S14_Effective_Reg',         s14_eff_col', ...
    'S14_Trough_Effective_Reg',  s14_trg_eff_col', ...
    'Deadband_Shortfall_01_Reg', b_band_col', ...
    'Scarring_Intensity_01_Reg', scarring_col', ...
    'p_up_Base_Reg',             p_up0_col', ...
    'p_dn_Base_Reg',             p_dn0_col', ...
    'p_up_Eff_Reg',              p_up_col', ...
    'p_dn_Eff_Reg',              p_dn_col', ...
    'omega_Firm_Base_Reg',       omega0_col', ...
    'omega_Firm_Eff_Reg',        omega_new_col', ...
    'Pi_Firm_2x2xR',             Pi_Firm_2x2xR, ...
    'Pi_Firm_RowSum_MaxErr',     firm_row_err, ...
    'w_Mult_Reg',                w_mult_col', ...
    'w_Reg_Eff',                 w_reg_new', ...
    'TaxBase_Denominator_Reg',   D_base_col', ...
    'Ebar_Denom_Wedge_Reg',      ebar_denom_wedge_col', ...
    'Ebar_Surcharge_Eff_Reg',    ebar_surch_eff_col', ...
    'Ebar_Eff_Reg',              ebar_new_col');
end
