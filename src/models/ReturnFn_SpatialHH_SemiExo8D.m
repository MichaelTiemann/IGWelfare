function F = ReturnFn_SpatialHH_SemiExo8D(l, Ih, ic, d_bid, d_fert, aprime, hprime, a, h, theta_c, ten_state, hlth_state, fert_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    n_stage1_steps, n_stage2_steps, Q_reg_base, K_whanau, semiz_mode, ...
    fert_mode, vartheta_child, beq_childless_mult, psi_rent_fam, psi_early_fert, Delta_T_KKG)
%% 8D HOUSEHOLD RETURN FUNCTION WITH EXPLICIT [TENURE, HEALTH, FERTILITY] SEMI-EXOGENOUS STATES
% File: src/models/ReturnFn_SpatialHH_SemiExo8D.m
% Replaces calendar-age parenting indicators (j_s1_start..j_s2_end) with explicit fertility phase
% fert_state in {0: Pre-Child, 1: Stage-1 Early Childhood, 2: Stage-2 Schooling/Youth, 3: Launched}.
%
% Exact Mode-0 Isomorphism (Proposition 2, Document 2D Section 4.2):
%   When fert_mode == 0 (with vartheta_child == 0, beq_childless_mult == 1), along f == f_det(agej)
%   every arithmetic operation is bit-for-bit identical to ReturnFn_SpatialHH_SemiExo7D.m!

is_f0 = (fert_state < 0.5);
is_f1 = (fert_state >= 0.5) & (fert_state < 1.5);
is_f2 = (fert_state >= 1.5) & (fert_state < 2.5);
is_f3 = (fert_state >= 2.5);

if semiz_mode <= 0.5
    scale_dt      = dt / 5;
    age_start_yrs = 20 + (agej - 1) * dt;
    age_end_yrs   = age_start_yrs + dt;
    super_age_yrs = 20 + (Jr - 1) * dt;
    is_post_65    = (age_start_yrs >= 65.0 - 1e-4);
    super_share_j = min(1.0, max(0.0, (age_end_yrs - super_age_yrs) / dt));
    is_full_ret   = is_post_65 && (super_share_j >= 0.999);

    %% 1. FULL-LIFECYCLE ADULT BEN-PORATH HUMAN CAPITAL LAW OF MOTION (h -> hprime)
    tol_hc = max(0.21, 0.18 .* h);
    if ~is_post_65
        h_expected = (1 - delta_hc) .* h + double(l > 0) .* (0.14 * scale_dt) .* (Ih .^ alpha_I) .* (h .^ alpha_H);
        valid_hc   = ~((l == 0) & (Ih > 0)) ...
                   & ~((abs(hprime - h_expected) > tol_hc) & (abs(hprime - h) > 0.01) & ~((h > 1.75) & (hprime > 1.75)));
    else
        h_expected = (1 - 0.5 * delta_hc) .* h;
        valid_hc   = ~((Ih > 0) | (ic > 0) | (is_full_ret & (l > 0))) ...
                   & ~((abs(hprime - h_expected) > 0.22) & (abs(hprime - h) > 0.18));
    end

    valid_ic = (is_f1 | is_f2) | (ic <= 0);

    %% 2. STATE-CONTINGENT HOUSING USER COST p_H(a, z, Q_reg) (INDIRECT MODE 0)
    R_ann  = (1 + r) .^ (1 ./ dt);
    rr_reg = max(0.010 * Q_reg, (1 + mu_maint - (G_reg / R_ann)) * Q_reg);
    rh_reg = max(0.008 * Q_reg, (1 + mu_maint - upsilon_h - (G_reg / R_ann)) * Q_reg);
    xi_reg = min(1.0, (1 / chi_bar) * (rr_reg / rh_reg));

    yg_cap_skill     = ((agej == 1) * YouthGrant) * min(1.20, max(0.35, (h ./ 1.00) .^ 0.75));
    lvr_access       = min(1.0, max(0.0, (a + yg_cap_skill) / max(1e-4, 0.20 * Q_reg)));
    xi_hh            = min(1.0, xi_reg * (0.94 + 0.10 * lvr_access));
    is_evict_tail    = double(a < 0.08 .* Q_reg) .* double(z < 0.85);
    transience_wedge = 1.0 + 0.04 * is_evict_tail;

    if ~is_post_65
        p_H = (xi_hh .* rh_reg + (1 - xi_hh) .* (rr_reg / (0.5 * chi_bar))) .* transience_wedge;
    else
        p_H = rh_reg;
    end

    %% 3. WHANAU CARE K_whanau_net & KAIAKO SUPPLY DEFLATOR
    is_super_cut  = double(super_age_yrs > 65.5);
    is_distress_z = double(z < 0.80) .* double(a < 0.12 * Q_reg);
    K_whanau_net  = K_whanau - 0.28 .* is_super_cut .* is_distress_z;
    sandwich_drag = max(0.0, -K_whanau_net) .* 0.035;

    kaiako_prod   = (1.65 ./ max(0.80, Q_reg)) .^ 0.34;
    G_ece1_eff    = G_ece_stage1 .* kaiako_prod;
    G_ece2_eff    = G_ece_stage2 .* kaiako_prod;
    M_mentor      = min(1.0, max(0.0, 0.173 + 20.0 * (G_ece2_eff - 0.065)));
    M_trust_gated = M_mentor .* (0.45 + 0.55 .* min(1.0, max(0.0, K_whanau_net) ./ 0.35));

    %% 4. BUDGET CONSTRAINT & "INCOME x GEOGRAPHY" TRANSFER RULE
    xk_geo             = 2.35 - 0.65 .* K_whanau;
    gross_earn         = w_reg .* h .* z .* l;
    T_geo              = Transfer_Geo .* exp(-xk_geo .* gross_earn);
    ebar_eff           = ebar_energy .* (1.0 + 0.15 .* double(a < 0.12 .* Q_reg));
    wealth_after_tax   = ((1 - tau_a) .^ dt) .* a + r .* (1 - tau_k) .* a;
    youth_endow        = (agej == 1) .* YouthGrant;
    unpensioned_post65 = max(0.0, 1.0 - super_share_j) .* double(is_post_65);
    pension_inc        = (super_share_j + 0.55 .* unpensioned_post65) .* p_super;

    c_budget = wealth_after_tax - aprime + youth_endow ...
        + scale_dt .* ((1 - tau_l) .* gross_earn + T_geo + pension_inc - (1 - s_sub) .* ic - ebar_eff - sandwich_drag);
    c_eff    = max(scale_dt * c_floor, c_budget ./ (1 + tau_c)) ./ scale_dt;

    if ~is_full_ret
        valid_budg = ~((c_budget <= 0) & ((aprime > 0) | (ic > 0)));
    else
        c_floor_gross = scale_dt .* (1 + tau_c) .* c_floor;
        valid_budg    = ~((c_budget <= c_floor_gross) & (aprime > 0));
    end

    %% 5. COMPOSITE CONSUMPTION, WORK WEAR, & FERTILITY-PHASE CHILD ALTRUISM
    cobb_mult        = ((phi_nd .^ phi_nd) .* ((1 - phi_nd) .^ (1 - phi_nd))) .* (p_H .^ (phi_nd - 1));
    u_comp           = c_eff .* cobb_mult;
    early_relief     = 0.38 * super_share_j * double(~is_post_65);
    post65_wear      = 0.35 * double(is_post_65) * double(~is_full_ret) .* max(0.0, (1.00 - h) ./ 0.55);
    manual_wear_mult = max(0.55, 1.0 - early_relief + post65_wear);

    u_flow = scale_dt .* ((-1.0 ./ u_comp) - 0.85 .* manual_wear_mult .* ((l + Ih) .^ 1.6) ./ 1.6);

    I_eff1   = 0.55 + 2.50 .* max(1e-4, ic + G_ece1_eff .* (1 + 0.15 .* M_trust_gated) + 0.025 .* max(0.0, K_whanau_net) + gbar_ece);
    th_2     = (gamma1_self .* (max(1e-4, theta_c) .^ phi1_ces) + gamma1_inv .* (I_eff1 .^ phi1_ces) + gamma1_par .* (h .^ phi1_ces)) .^ (1 / phi1_ces);
    u_ch_f1  = (omega_ic / max(1, n_stage1_steps)) .* log(max(1e-4, th_2));

    I_eff2           = 0.55 + 2.50 .* max(1e-4, ic + G_ece2_eff + 0.020 .* max(0.0, K_whanau_net) + gbar_ece);
    th_3             = (gamma2_self .* (max(1e-4, theta_c) .^ phi2_ces) + gamma2_inv .* (I_eff2 .^ phi2_ces) + gamma2_par .* (h .^ phi2_ces)) .^ (1 / phi2_ces);
    is_corner_stress = double(ic < 0.005) + 0.55 .* double((ic >= 0.005) & (ic < 0.035));
    Psi_perc         = -0.038 .* is_corner_stress .* max(0.0, (1 - 0.55 .* K_whanau_net) .* (1 - 0.80 .* M_trust_gated)) + 0.035 .* max(0.0, M_trust_gated - 0.173);
    u_ch_f2          = (omega_ic / max(1, n_stage2_steps)) .* log(max(1e-4, th_3 .* exp(Psi_perc)));

    u_child = double(is_f1) .* u_ch_f1 + double(is_f2) .* u_ch_f2;

    %% 6. END-OF-LIFE WARM-GLOW BEQUEST
    u_beq = 0;
    if is_post_65 || (super_share_j > 0)
        mort_grad  = exp(0.05 .* (1.05 - h));
        mort_prob  = min(0.99, max(0.01, (1 - sj) .* mort_grad));
        net_estate = (1 - tau_b) .* max(0, aprime);
        beq_mult   = double(~is_f0) + beq_childless_mult .* double(is_f0);
        u_beq      = mort_prob .* (b1_beq .* beq_mult) .* (-1.0 ./ (b2_beq + net_estate));
    end

    valid_all = valid_hc & valid_ic & valid_budg;
    F = (u_flow + u_child + u_beq) + log(double(valid_all));
    F = F - 1e-12 .* double(d_bid > 0.5) - 1e-12 .* double(d_fert > 0.5);
    return;
end

%% DIRECT [TENURE, HEALTH, FERTILITY] MODE (semiz_mode == 1)
scale_dt      = dt / 5;
age_start_yrs = 20 + (agej - 1) * dt;
age_end_yrs   = age_start_yrs + dt;
super_age_yrs = 20 + (Jr - 1) * dt;
is_post_65    = (age_start_yrs >= 65.0 - 1e-4);
super_share_j = min(1.0, max(0.0, (age_end_yrs - super_age_yrs) / dt));
is_full_ret   = is_post_65 && (super_share_j >= 0.999);

is_owner    = (ten_state > 1.5);
is_impaired = (hlth_state > 1.5);
is_bid      = (d_bid > 0.5);

%% 1. FULL-LIFECYCLE ADULT BEN-PORATH HUMAN CAPITAL LAW OF MOTION
delta_hc_eff = delta_hc .* (0.94 + 0.28 .* double(is_impaired));
tol_hc       = max(0.21, 0.18 .* h);
if ~is_post_65
    h_expected = (1 - delta_hc_eff) .* h + double(l > 0) .* (0.14 * scale_dt) .* (Ih .^ alpha_I) .* (h .^ alpha_H);
    valid_hc   = ~((l == 0) & (Ih > 0)) ...
               & ~((abs(hprime - h_expected) > tol_hc) & (abs(hprime - h) > 0.01) & ~((h > 1.75) & (hprime > 1.75)));
else
    h_expected = (1 - 0.5 * delta_hc_eff) .* h;
    valid_hc   = ~((Ih > 0) | (ic > 0) | (is_full_ret & (l > 0))) ...
               & ~((abs(hprime - h_expected) > 0.22) & (abs(hprime - h) > 0.18));
end

valid_ic = (is_f1 | is_f2) | (ic <= 0);

%% 2. DIRECT [RENTER vs. OWNER] HOUSING USER COST & KIYOTAKI LVR ENTRY GATE
R_ann  = (1 + r) .^ (1 ./ dt);
rr_reg = max(0.010 * Q_reg, (1 + mu_maint - (G_reg / R_ann)) * Q_reg);
rh_reg = max(0.008 * Q_reg, (1 + mu_maint - upsilon_h - (G_reg / R_ann)) * Q_reg);

yg_cap_skill  = ((agej == 1) * YouthGrant) * min(1.20, max(0.35, (h ./ 1.00) .^ 0.75));
rent_fam_mult = 1.0 + double(fert_mode > 0.5) .* psi_rent_fam .* (double(is_f1) + 0.70 .* double(is_f2));
rent_uc       = (rr_reg / (0.5 * chi_bar)) .* (1.0 + 0.04 .* double(a < 0.08 .* Q_reg) .* double(z < 0.85)) .* rent_fam_mult;

lev_share  = max(0.0, 1.0 - (a ./ max(1e-4, 0.45 * Q_reg)));
reval_drag = max(-0.05, min(0.06, 0.18 * ((Q_reg_base / max(0.50, Q_reg)) - 1.0))) .* lev_share;
own_uc     = rh_reg .* (0.92 + 0.06 * lev_share + reval_drag);

p_H = double(is_owner) .* own_uc + double(~is_owner) .* rent_uc;

can_clear_lvr = ((a + yg_cap_skill) >= 0.15 * Q_reg) & (~is_full_ret);
valid_bid     = (~is_bid) | ((~is_owner) & can_clear_lvr);
lvr_low_eq    = max(0.0, 0.20 * Q_reg - (a + yg_cap_skill));
bid_tx_cost   = scale_dt .* double(is_bid & (~is_owner)) .* (0.0025 * Q_reg + 0.08 * lvr_low_eq);

%% 3. WHANAU CARE K_whanau_net & KAIAKO SUPPLY DEFLATOR
is_super_cut  = double(super_age_yrs > 65.5);
is_distress_z = max(double(z < 0.80) .* double(a < 0.12 * Q_reg), ...
                    0.75 .* double(is_impaired) .* double(~is_owner) .* double(a < 0.25 * Q_reg));
K_whanau_net  = K_whanau - 0.28 .* is_super_cut .* is_distress_z;
sandwich_drag = max(0.0, -K_whanau_net) .* 0.035;

kaiako_prod   = (1.65 ./ max(0.80, Q_reg)) .^ 0.34;
G_ece1_eff    = G_ece_stage1 .* kaiako_prod;
G_ece2_eff    = G_ece_stage2 .* kaiako_prod;
M_mentor      = min(1.0, max(0.0, 0.173 + 20.0 * (G_ece2_eff - 0.065)));
M_trust_gated = M_mentor .* (0.45 + 0.55 .* min(1.0, max(0.0, K_whanau_net) ./ 0.35));

%% 4. BUDGET CONSTRAINT & HEALTH/CHILDCARE TIME-AND-GOODS COSTS
xk_geo         = 2.35 - 0.65 .* K_whanau;
hlth_earn_mult = 1.022 .* double(~is_impaired) + 0.865 .* double(is_impaired);
oop_hlth_drag  = 0.010 .* double(is_impaired);
ebar_lockin    = 0.18 .* double(~is_owner) .* double(a < 0.20 .* Q_reg) + 0.04 .* double(is_owner) .* double(a < 0.10 .* Q_reg);

% In Mode 1, Stage-1 early childhood incurs net childcare / infant subsistence overhead relieved by K_whanau_net & G_ece1:
child_rearing_drag = double(fert_mode > 0.5) .* ( ...
    double(is_f1) .* max(0.0, 0.032 - 0.22 * G_ece1_eff - 0.025 * max(0.0, K_whanau_net)) + ...
    double(is_f2) .* max(0.0, 0.016 - 0.10 * G_ece2_eff - 0.012 * max(0.0, K_whanau_net)));

gross_earn         = w_reg .* h .* z .* hlth_earn_mult .* l;
T_geo              = Transfer_Geo .* exp(-xk_geo .* gross_earn);
ebar_eff           = ebar_energy .* (1.0 + ebar_lockin) + oop_hlth_drag + child_rearing_drag;
wealth_after_tax   = ((1 - tau_a) .^ dt) .* a + r .* (1 - tau_k) .* a;
youth_endow        = (agej == 1) .* YouthGrant;
unpensioned_post65 = max(0.0, 1.0 - super_share_j) .* double(is_post_65);
slp_bridge         = 0.42 .* double(~is_impaired) + 0.68 .* double(is_impaired);
pension_inc        = (super_share_j + slp_bridge .* unpensioned_post65) .* p_super;
T_kkg              = double(fert_mode > 0.5) .* double(is_f1) .* double(l > 0) .* Delta_T_KKG;

c_budget = wealth_after_tax - aprime + youth_endow - bid_tx_cost ...
    + scale_dt .* ((1 - tau_l) .* gross_earn + T_geo + T_kkg + pension_inc - (1 - s_sub) .* ic - ebar_eff - sandwich_drag);
c_eff    = max(scale_dt * c_floor, c_budget ./ (1 + tau_c)) ./ scale_dt;

if ~is_full_ret
    valid_budg = ~((c_budget <= 0) & ((aprime > 0) | (ic > 0)));
else
    c_floor_gross = scale_dt .* (1 + tau_c) .* c_floor;
    valid_budg    = ~((c_budget <= c_floor_gross) & (aprime > 0));
end

%% 5. COMPOSITE CONSUMPTION, DE-COMONOTONICIZED WORK WEAR, & FERTILITY-PHASE CHILD ALTRUISM
cobb_mult    = ((phi_nd .^ phi_nd) .* ((1 - phi_nd) .^ (1 - phi_nd))) .* (p_H .^ (phi_nd - 1));
u_comp       = c_eff .* cobb_mult;
early_relief = 0.38 * super_share_j * double(~is_post_65);

post65_wear = double(is_post_65) * double(~is_full_ret) ...
    .* (0.12 .* max(0.0, (1.00 - h) ./ 0.55) + 0.52 .* double(is_impaired)) ...
    + 0.12 .* double(~is_post_65) .* double(is_impaired);
% Mode-1 Stage-1 infant care time squeeze on market hours when K_whanau_net is low:
s1_care_wear = double(fert_mode > 0.5) .* double(is_f1) .* max(0.0, 0.16 - 0.25 * max(0.0, K_whanau_net));
manual_wear_mult = max(0.55, 1.0 - early_relief + post65_wear + s1_care_wear);

u_flow = scale_dt .* ((-1.0 ./ u_comp) - 0.85 .* manual_wear_mult .* ((l + Ih) .^ 1.6) ./ 1.6);

I_eff1   = 0.55 + 2.50 .* max(1e-4, ic + G_ece1_eff .* (1 + 0.15 .* M_trust_gated) + 0.025 .* max(0.0, K_whanau_net) + gbar_ece);
th_2     = (gamma1_self .* (max(1e-4, theta_c) .^ phi1_ces) + gamma1_inv .* (I_eff1 .^ phi1_ces) + gamma1_par .* (h .^ phi1_ces)) .^ (1 / phi1_ces);
u_ch_f1  = (omega_ic / max(1, n_stage1_steps)) .* log(max(1e-4, th_2));

% Note: matches exact ReturnFn_SpatialHH_SemiExo7D Mode-1 exponent convention so Mode-0 (fert_mode==0, semiz_mode==1) is 0-ULP identical!
phi_par_s2 = phi1_ces .* double(fert_mode <= 0.5) + phi2_ces .* double(fert_mode > 0.5);
I_eff2           = 0.55 + 2.50 .* max(1e-4, ic + G_ece2_eff + 0.020 .* max(0.0, K_whanau_net) + gbar_ece);
th_3             = (gamma2_self .* (max(1e-4, theta_c) .^ phi2_ces) + gamma2_inv .* (I_eff2 .^ phi2_ces) + gamma2_par .* (h .^ phi_par_s2)) .^ (1 / phi_par_s2);
is_corner_stress = double(ic < 0.005) + 0.55 .* double((ic >= 0.005) & (ic < 0.035));
Psi_perc         = -0.038 .* is_corner_stress .* max(0.0, (1 - 0.55 .* K_whanau_net) .* (1 - 0.80 .* M_trust_gated)) + 0.035 .* max(0.0, M_trust_gated - 0.173);
u_ch_f2          = (omega_ic / max(1, n_stage2_steps)) .* log(max(1e-4, th_3 .* exp(Psi_perc)));

% Mature dynastic / completed-family fulfillment (age >= 32 on parous f in {1,2,3} -> peaks intended entry at ages 26..32)
u_warm_parent = scale_dt .* double(fert_mode > 0.5) .* double(age_start_yrs >= 32.0 - 1e-4) .* vartheta_child .* double(is_f1 | is_f2 | is_f3);

% Young-adult career & tenure settlement readiness wedge on intended d_fert == 1 before age 26:
unsettled_wt  = max(0.0, (26.0 - age_start_yrs) / 6.0) .* (0.35 + 0.65 .* double(~is_owner) + 0.30 .* double((a + yg_cap_skill) < 0.15 * Q_reg));
u_early_plan  = -scale_dt .* double(fert_mode > 0.5) .* psi_early_fert .* double(is_f0 & (d_fert > 0.5)) .* unsettled_wt;

u_child       = double(is_f1) .* u_ch_f1 + double(is_f2) .* u_ch_f2 + u_warm_parent + u_early_plan;

%% 6. END-OF-LIFE WARM-GLOW BEQUEST (PARENT vs. CHILDLESS MOTIVE IN MODE 1)
u_beq = 0;
if is_post_65 || (super_share_j > 0)
    mort_grad  = exp(0.018 .* (1.05 - h)) .* (0.88 .* double(~is_impaired) + 1.42 .* double(is_impaired));
    mort_prob  = min(0.99, max(0.01, (1 - sj) .* mort_grad));
    net_estate = (1 - tau_b) .* max(0, aprime);
    beq_mult   = double(~is_f0) + beq_childless_mult .* double(is_f0);
    u_beq      = mort_prob .* (b1_beq .* beq_mult) .* (-1.0 ./ (b2_beq + net_estate));
end

valid_all = valid_hc & valid_ic & valid_budg & valid_bid;
F = (u_flow + u_child + u_beq) + log(double(valid_all));

end
