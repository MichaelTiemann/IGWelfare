function Hz = Compute_Insurance_Retreat_Spec_And_Markov( ...
    Spec, S_Sub_Rx5, S_Cmp_Rx5, Alp_Act_R, w_Ray_1x7, Q_Reg_R, Phi5_Val, dt_Yrs)
%% WAVE H2-A: ENDOGENOUS INSURANCE RETREAT MARKOV & COLLATERAL HAIRCUT OPERATOR (100% VECTORIZED)
% File: src/ledgers/Compute_Insurance_Retreat_Spec_And_Markov.m
% Zero-loop declarative YAML adapter computing across all N_reg regions simultaneously:
%   1. Annual and dt-period hazard-zone transition probabilities p_retreat(S_{r,1}, S_{r,2}),
%      strictly equal to 0 at SS0 baseline (since S_{SS0,1:2} > Retreat_S12_Threshold).
%   2. Absorbing [2 x 2 x N_reg] 3D Markov tensor Pi_Haz_2x2xR = [1 - p, p; 0, 1]
%      with exact lower-left absorbing entry Pi_Haz_2x2xR(2, 1, :) == 0.
%   3. Sub-cell parcel collateral haircut dQ_raw_col routed directly from Housing_Q_Haircut_Pct_7
%      and net uncompensated haircut dQ_net_col(Phi_5) after sovereign Category-3 buyout sharing.
%   4. Household flow-wedge and exit-stock-crystallization parameters (UN SNA stock-flow separated).

IR = Spec.Insurance_Retreat;
SG = Spec.Slack;
P7 = Spec.Shocks;

N_reg   = size(S_Sub_Rx5, 1);
alp_col = min(1.0, max(0.0, double(Alp_Act_R(:))));
q_col   = double(Q_Reg_R(:));
w_ray   = double(w_Ray_1x7(:)');
w_ray   = w_ray / max(1e-15, sum(w_ray));
dt_val  = max(1.0, double(dt_Yrs));

s_crit   = double(IR.Retreat_S12_Threshold);
kap_ret  = double(IR.Retreat_Annual_Hazard_Scale);
gam_ret  = double(IR.Retreat_Hazard_Convexity_Gamma);
p_cap    = double(IR.Retreat_Annual_Prob_Cap);
nu_q     = double(IR.Haircut_Gate_Amplification_Elasticity);
q_max    = double(IR.Max_Collateral_Haircut_Frac);
eq_frac  = double(IR.Owner_Equity_Exposure_Frac_Q);
lvr_mult = double(IR.LVR_Collateral_Tightening_Mult);
mu_mult  = double(IR.Uninsured_Maint_Surcharge_Mult);
eb_mult  = double(IR.Uninsured_RiskPrem_Flow_Mult);
eta_comp = double(IR.Cat3_Buyout_Compensation_Share);
eta_clr  = double(IR.Cat3_Buyout_Exit_Clearance_Share);
dep_frac = double(IR.LowEquity_LVR_Deposit_Buffer_Frac_Q);
pen_lock = double(IR.Collateral_LockIn_Mobility_Penalty);

phi_loc    = double(SG.Phi5_S5_Local_StandAlone);
phi_nat    = double(SG.Phi5_S5_National_Grant_SS1);
phi_buyout = min(1.0, max(0.0, (double(Phi5_Val) - phi_loc) / max(1e-12, phi_nat - phi_loc)));
eps_min    = min(double(SG.Eps_Pole_5(:)));

% Sub-cell & complement local (S1, S2) protective slack shortfall below Retreat_S12_Threshold:
s12_sub_col = (double(S_Sub_Rx5(:, 1)) + double(S_Sub_Rx5(:, 2))) / 2.0;
s12_cmp_col = (double(S_Cmp_Rx5(:, 1)) + double(S_Cmp_Rx5(:, 2))) / 2.0;

u_sub_col   = max(0.0, (s_crit - s12_sub_col) / max(1e-12, s_crit));
u_cmp_col   = max(0.0, (s_crit - s12_cmp_col) / max(1e-12, s_crit));

p_ann_sub   = min(p_cap, kap_ret * (u_sub_col .^ gam_ret));
p_ann_cmp   = min(p_cap, kap_ret * (u_cmp_col .^ gam_ret));
p_ann_col   = min(p_cap, alp_col .* p_ann_sub + (1.0 - alp_col) .* p_ann_cmp);
p_per_col   = 1.0 - ((1.0 - p_ann_col) .^ dt_val);

% Parcel-level z_haz = 1 haircut concentrated in vulnerable sub-cell alp_col & amplified by sub-cell S1/S2 gate:
q_hair_7     = double(P7.Housing_Q_Haircut_Pct_7(:));
base_q_shock = w_ray * q_hair_7;

M_sub_Rx5    = double(Spec.Eval_Gate_Fn(S_Sub_Rx5));
m12_sub_col  = (M_sub_Rx5(:, 1) + M_sub_Rx5(:, 2)) / 2.0;

has_ret_col  = double(p_per_col > 0.0);
conc_sub_col = base_q_shock ./ max(eps_min, alp_col);
gate_amp_col = max(1.0, m12_sub_col) .^ nu_q;
dQ_raw_col   = has_ret_col .* min(q_max, conc_sub_col .* gate_amp_col);
dQ_net_col   = dQ_raw_col * (1.0 - eta_comp * phi_buyout);

% Flow parameters for ReturnFn_SpatialHH_HazardRetreat & exit stock haircut for relocation/buyout:
mu_add_col   = mu_mult * dQ_raw_col;
chi_mult_col = 1.0 ./ max(eps_min, 1.0 - lvr_mult * dQ_net_col);
ebar_add_col = eb_mult * dQ_net_col .* q_col;
dA_exit_col  = eq_frac * dQ_net_col .* q_col;
dep_req_col  = dep_frac * q_col;

% 3D [2 x 2 x N_reg] absorbing Markov tensor (zero loops):
p_3d         = reshape(p_per_col, [1, 1, N_reg]);
z_3d         = zeros(1, 1, N_reg);
o_3d         = ones(1, 1, N_reg);
Pi_Haz_2x2xR = [1.0 - p_3d, p_3d; z_3d, o_3d];
row_err_max  = max(reshape(abs(sum(Pi_Haz_2x2xR, 2) - 1.0), [], 1));
abs_z21_max  = max(reshape(abs(Pi_Haz_2x2xR(2, 1, :)), [], 1));

Hz = struct( ...
    'Phi5_Value',                    double(Phi5_Val), ...
    'Cat3_Buyout_Intensity_01',      phi_buyout, ...
    'Cat3_Exit_Clearance_Share',     eta_clr * phi_buyout, ...
    'S12_SubCell_Mean_Reg',          s12_sub_col', ...
    'S12_Complement_Mean_Reg',       s12_cmp_col', ...
    'p_Retreat_Annual_Reg',          p_ann_col', ...
    'p_Retreat_Period_Reg',          p_per_col', ...
    'Pi_Haz_2x2xR',                  Pi_Haz_2x2xR, ...
    'Pi_Haz_RowSum_MaxErr',          row_err_max, ...
    'Pi_Haz_LowerLeft_MaxAbs',       abs_z21_max, ...
    'Raw_Collateral_Haircut_Reg',    dQ_raw_col', ...
    'Net_Collateral_Haircut_Reg',    dQ_net_col', ...
    'mu_maint_haz_add_Reg',          mu_add_col', ...
    'chi_bar_haz_mult_Reg',          chi_mult_col', ...
    'ebar_haz_add_Reg',              ebar_add_col', ...
    'Exit_Equity_Haircut_Stock_Reg', dA_exit_col', ...
    'LVR_Deposit_Buffer_Stock_Reg',  dep_req_col', ...
    'SubCell_Active_Footprint_Reg',  alp_col', ...
    'LockIn_Mobility_Penalty',       pen_lock);
end
