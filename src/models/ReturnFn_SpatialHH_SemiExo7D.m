function F = ReturnFn_SpatialHH_SemiExo7D(l, Ih, ic, d_semiz, aprime, hprime, a, h, theta_c, ten_state, hlth_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg_base, K_whanau, semiz_mode)
%% 7D HOUSEHOLD RETURN FUNCTION WITH EXPLICIT [TENURE, HEALTH] SEMI-EXOGENOUS STATES

if semiz_mode <= 0.5
    scale_dt      = dt / 5;
    age_start_yrs = 20 + (agej - 1) * dt;
    age_end_yrs   = age_start_yrs + dt;
    super_age_yrs = 20 + (Jr - 1) * dt; % Exact continuous statutory retirement age (e.g. 60, 64, 65, 70, 75)
    is_post_65    = (age_start_yrs >= 65.0 - 1e-4);
    super_share_j = min(1.0, max(0.0, (age_end_yrs - super_age_yrs) / dt));
    is_full_ret   = is_post_65 && (super_share_j >= 0.999);
    
    %% 1. FULL-LIFECYCLE ADULT BEN-PORATH HUMAN CAPITAL LAW OF MOTION (h -> hprime)
    % Grid spacing on a_grid_hc = [0.45, 0.65, 0.85, 1.00, 1.20, 1.45, 1.80] reaches 0.35 at top;
    % setting tol_hc = max(0.21, 0.18 .* h) guarantees at least one feasible hprime even under elevated health delta_hc:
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
    
    is_stage1 = (agej >= j_s1_start) && (agej <= j_s1_end);
    is_stage2 = (agej >= j_s2_start) && (agej <= j_s2_end);
    if ~is_stage1 && ~is_stage2
        valid_ic = (ic <= 0);
    else
        valid_ic = true;
    end
    
    %% 2. STATE-CONTINGENT HOUSING USER COST p_H(a, z, Q_reg) (LVR-GATED ON 61-PT ASSET GRID)
    R_ann  = (1 + r) .^ (1 ./ dt);
    rr_reg = max(0.010 * Q_reg, (1 + mu_maint - (G_reg / R_ann)) * Q_reg);
    rh_reg = max(0.008 * Q_reg, (1 + mu_maint - upsilon_h - (G_reg / R_ann)) * Q_reg);
    xi_reg = min(1.0, (1 / chi_bar) * (rr_reg / rh_reg));
    
    % Skill-readiness capitalization of YouthGrant E into LVR deposit access at agej == 1:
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
    
    %% 3. TAUCHEN- & ASSET-CONDITIONED WHANAU CARE K_whanau_net(z, a, Jr) & KAIAKO SUPPLY DEFLATOR
    is_super_cut  = double(super_age_yrs > 65.5);
    is_distress_z = double(z < 0.80) .* double(a < 0.12 * Q_reg);
    K_whanau_net  = K_whanau - 0.28 .* is_super_cut .* is_distress_z;
    sandwich_drag = max(0.0, -K_whanau_net) .* 0.035;
    
    % Single metropolitan cost-of-living educator deflator (zero double-counted Q_reg_base/Q_reg exponent):
    kaiako_spatial = (1.65 ./ max(0.80, Q_reg)) .^ 0.34;
    kaiako_prod    = kaiako_spatial;
    G_ece1_eff     = G_ece_stage1 .* kaiako_prod;
    G_ece2_eff     = G_ece_stage2 .* kaiako_prod;
    M_mentor       = min(1.0, max(0.0, 0.173 + 20.0 * (G_ece2_eff - 0.065)));
    M_trust_gated  = M_mentor .* (0.45 + 0.55 .* min(1.0, max(0.0, K_whanau_net) ./ 0.35));
    
    %% 4. BUDGET CONSTRAINT & "INCOME x GEOGRAPHY" TRANSFER RULE (FLOWS SCALED BY scale_dt)
    xk_geo           = 2.35 - 0.65 .* K_whanau; % Labrousse-Perdereau spatial phaseout curvature
    gross_earn       = w_reg .* h .* z .* l;
    T_geo            = Transfer_Geo .* exp(-xk_geo .* gross_earn);
    ebar_eff         = ebar_energy .* (1.0 + 0.15 .* double(a < 0.12 .* Q_reg)); % Credit-constrained fossil/exergy lock-in
    wealth_after_tax = ((1 - tau_a) .^ dt) .* a + r .* (1 - tau_k) .* a;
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
    
    %% 5. COMPOSITE CONSUMPTION, LABOR/TRAINING DISUTILITY, & TWO-STAGE CHILD ALTRUISM
    % Factor Cobb-Douglas u_comp = (phi_nd*c_eff)^phi_nd * ((1-phi_nd)*c_eff/p_H)^(1-phi_nd)
    % so fractional powers run only on scalar/1D p_H instead of the full 4D/5D c_eff tensor:
    cobb_mult = ((phi_nd .^ phi_nd) .* ((1 - phi_nd) .^ (1 - phi_nd))) .* (p_H .^ (phi_nd - 1));
    u_comp    = c_eff .* cobb_mult;
    eta_c     = 2.0;
    
    early_relief     = 0.38 * super_share_j * double(~is_post_65);
    post65_wear      = 0.35 * double(is_post_65) * double(~is_full_ret) .* max(0.0, (1.00 - h) ./ 0.55);
    manual_wear_mult = max(0.55, 1.0 - early_relief + post65_wear);
    
    u_flow = scale_dt .* ((-1.0 ./ u_comp) - 0.85 .* manual_wear_mult .* ((l + Ih) .^ 1.6) ./ 1.6);
    
    u_child = 0;
    if is_stage1
        I_eff1  = 0.55 + 2.50 .* max(1e-4, ic + G_ece1_eff .* (1 + 0.15 .* M_trust_gated) + 0.025 .* max(0.0, K_whanau_net) + gbar_ece);
        th_2    = (gamma1_self .* (max(1e-4, theta_c) .^ phi1_ces) + gamma1_inv .* (I_eff1 .^ phi1_ces) + gamma1_par .* (h .^ phi1_ces)) .^ (1 / phi1_ces);
        u_child = (omega_ic / max(1, n_stage1_steps)) .* log(max(1e-4, th_2));
    elseif is_stage2
        I_eff2       = 0.55 + 2.50 .* max(1e-4, ic + G_ece2_eff + 0.020 .* max(0.0, K_whanau_net) + gbar_ece);
        th_3             = (gamma2_self .* (max(1e-4, theta_c) .^ phi2_ces) + gamma2_inv .* (I_eff2 .^ phi2_ces) + gamma2_par .* (h .^ phi2_ces)) .^ (1 / phi2_ces);
        is_corner_stress = double(ic < 0.005) + 0.55 .* double((ic >= 0.005) & (ic < 0.035));
        Psi_perc         = -0.038 .* is_corner_stress .* max(0.0, (1 - 0.55 .* K_whanau_net) .* (1 - 0.80 .* M_trust_gated)) + 0.035 .* max(0.0, M_trust_gated - 0.173);
        u_child          = (omega_ic / max(1, n_stage2_steps)) .* log(max(1e-4, th_3 .* exp(Psi_perc)));
    end
    
    %% 6. END-OF-LIFE WARM-GLOW BEQUEST (WITH SKILL-MANIFOLD MORTALITY GRADIENT sj_eff(h, j))
    u_beq = 0;
    if is_post_65 || (super_share_j > 0)
        mort_grad  = exp(0.05 .* (1.05 - h));
        mort_prob  = min(0.99, max(0.01, (1 - sj) .* mort_grad));
        net_estate = (1 - tau_b) .* max(0, aprime);
        u_beq      = mort_prob .* b1_beq .* (-1.0 ./ (b2_beq + net_estate));
    end
    
    valid_all = valid_hc & valid_ic & valid_budg;
    F = (u_flow + u_child + u_beq) + log(double(valid_all));
    F = F - 1e-12 .* double(d_semiz > 0.5);
    return;
end

scale_dt      = dt / 5;
age_start_yrs = 20 + (agej - 1) * dt;
age_end_yrs   = age_start_yrs + dt;
super_age_yrs = 20 + (Jr - 1) * dt;
is_post_65    = (age_start_yrs >= 65.0 - 1e-4);
super_share_j = min(1.0, max(0.0, (age_end_yrs - super_age_yrs) / dt));
is_full_ret   = is_post_65 && (super_share_j >= 0.999);

is_owner    = (ten_state > 1.5);
is_impaired = (hlth_state > 1.5);
is_bid      = (d_semiz > 0.5);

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

is_stage1 = (agej >= j_s1_start) && (agej <= j_s1_end);
is_stage2 = (agej >= j_s2_start) && (agej <= j_s2_end);
if ~is_stage1 && ~is_stage2
    valid_ic = (ic <= 0);
else
    valid_ic = true;
end

%% 2. DIRECT [RENTER vs. OWNER] HOUSING USER COST & KIYOTAKI LVR ENTRY GATE
R_ann  = (1 + r) .^ (1 ./ dt);
rr_reg = max(0.010 * Q_reg, (1 + mu_maint - (G_reg / R_ann)) * Q_reg);
rh_reg = max(0.008 * Q_reg, (1 + mu_maint - upsilon_h - (G_reg / R_ann)) * Q_reg);

yg_cap_skill = ((agej == 1) * YouthGrant) * min(1.20, max(0.35, (h ./ 1.00) .^ 0.75));

% Renters pay market rental user cost across ALL ages (including age 65+ Retiree Renters!),
% plus 4% transience wedge when low-asset & low-z:
rent_uc = (rr_reg / (0.5 * chi_bar)) .* (1.0 + 0.04 .* double(a < 0.08 .* Q_reg) .* double(z < 0.85));

% Owners pay owner user cost rh_reg, with leveraged mortgage spread & revaluation sensitivity when a < 0.45*Q_reg:
lev_share  = max(0.0, 1.0 - (a ./ max(1e-4, 0.45 * Q_reg)));
reval_drag = max(-0.05, min(0.06, 0.18 * ((Q_reg_base / max(0.50, Q_reg)) - 1.0))) .* lev_share;
own_uc     = rh_reg .* (0.92 + 0.06 * lev_share + reval_drag);

p_H = double(is_owner) .* own_uc + double(~is_owner) .* rent_uc;

% LVR deposit feasibility gate on Renter choosing Bid/Acquire (d_semiz == 1):
% Standard 20% LVR deposit (with KiwiSaver / Kainga Ora First Home 15% low-equity window carrying LEM fee):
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

%% 4. BUDGET CONSTRAINT & HEALTH-CONDITIONED EARNINGS / OOP SUBSISTENCE
xk_geo         = 2.35 - 0.65 .* K_whanau;
hlth_earn_mult = 1.022 .* double(~is_impaired) + 0.865 .* double(is_impaired);
oop_hlth_drag  = 0.010 .* double(is_impaired);
ebar_lockin    = 0.18 .* double(~is_owner) .* double(a < 0.20 .* Q_reg) + 0.04 .* double(is_owner) .* double(a < 0.10 .* Q_reg);

gross_earn         = w_reg .* h .* z .* hlth_earn_mult .* l;
T_geo              = Transfer_Geo .* exp(-xk_geo .* gross_earn);
ebar_eff           = ebar_energy .* (1.0 + ebar_lockin) + oop_hlth_drag;
wealth_after_tax   = ((1 - tau_a) .^ dt) .* a + r .* (1 - tau_k) .* a;
youth_endow        = (agej == 1) .* YouthGrant;
unpensioned_post65 = max(0.0, 1.0 - super_share_j) .* double(is_post_65);
slp_bridge         = 0.42 .* double(~is_impaired) + 0.68 .* double(is_impaired);
pension_inc        = (super_share_j + slp_bridge .* unpensioned_post65) .* p_super;

c_budget = wealth_after_tax - aprime + youth_endow - bid_tx_cost ...
    + scale_dt .* ((1 - tau_l) .* gross_earn + T_geo + pension_inc - (1 - s_sub) .* ic - ebar_eff - sandwich_drag);
c_eff    = max(scale_dt * c_floor, c_budget ./ (1 + tau_c)) ./ scale_dt;

if ~is_full_ret
    valid_budg = ~((c_budget <= 0) & ((aprime > 0) | (ic > 0)));
else
    c_floor_gross = scale_dt .* (1 + tau_c) .* c_floor;
    valid_budg    = ~((c_budget <= c_floor_gross) & (aprime > 0));
end

%% 5. COMPOSITE CONSUMPTION, DE-COMONOTONICIZED WORK WEAR, & CHILD ALTRUISM
cobb_mult    = ((phi_nd .^ phi_nd) .* ((1 - phi_nd) .^ (1 - phi_nd))) .* (p_H .^ (phi_nd - 1));
u_comp       = c_eff .* cobb_mult;
early_relief = 0.38 * super_share_j * double(~is_post_65);

post65_wear = double(is_post_65) * double(~is_full_ret) ...
    .* (0.12 .* max(0.0, (1.00 - h) ./ 0.55) + 0.52 .* double(is_impaired)) ...
    + 0.12 .* double(~is_post_65) .* double(is_impaired);
manual_wear_mult = max(0.55, 1.0 - early_relief + post65_wear);

u_flow = scale_dt .* ((-1.0 ./ u_comp) - 0.85 .* manual_wear_mult .* ((l + Ih) .^ 1.6) ./ 1.6);

u_child = 0;
if is_stage1
    I_eff1  = 0.55 + 2.50 .* max(1e-4, ic + G_ece1_eff .* (1 + 0.15 .* M_trust_gated) + 0.025 .* max(0.0, K_whanau_net) + gbar_ece);
    th_2    = (gamma1_self .* (max(1e-4, theta_c) .^ phi1_ces) + gamma1_inv .* (I_eff1 .^ phi1_ces) + gamma1_par .* (h .^ phi1_ces)) .^ (1 / phi1_ces);
    u_child = (omega_ic / max(1, n_stage1_steps)) .* log(max(1e-4, th_2));
elseif is_stage2
    I_eff2           = 0.55 + 2.50 .* max(1e-4, ic + G_ece2_eff + 0.020 .* max(0.0, K_whanau_net) + gbar_ece);
    th_3             = (gamma2_self .* (max(1e-4, theta_c) .^ phi2_ces) + gamma2_inv .* (I_eff2 .^ phi2_ces) + gamma2_par .* (h .^ phi1_ces)) .^ (1 / phi1_ces);
    is_corner_stress = double(ic < 0.005) + 0.55 .* double((ic >= 0.005) & (ic < 0.035));
    Psi_perc         = -0.038 .* is_corner_stress .* max(0.0, (1 - 0.55 .* K_whanau_net) .* (1 - 0.80 .* M_trust_gated)) + 0.035 .* max(0.0, M_trust_gated - 0.173);
    u_child          = (omega_ic / max(1, n_stage2_steps)) .* log(max(1e-4, th_3 .* exp(Psi_perc)));
end

%% 6. END-OF-LIFE WARM-GLOW BEQUEST (SKILL + DIRECT HEALTH MORTALITY GRADIENT)
u_beq = 0;
if is_post_65 || (super_share_j > 0)
    mort_grad  = exp(0.018 .* (1.05 - h)) .* (0.88 .* double(~is_impaired) + 1.42 .* double(is_impaired));
    mort_prob  = min(0.99, max(0.01, (1 - sj) .* mort_grad));
    net_estate = (1 - tau_b) .* max(0, aprime);
    u_beq      = mort_prob .* b1_beq .* (-1.0 ./ (b2_beq + net_estate));
end

valid_all = valid_hc & valid_ic & valid_budg & valid_bid;
F = (u_flow + u_child + u_beq) + log(double(valid_all));

end
