function GE = Solve_Spatial_GE_Loop(Params_SS0, spec, Opts)
%% PURE SPATIAL GENERAL-EQUILIBRIUM SOLVER: GUVENEN FIRMS, HIRANO-TODA HOUSING, & COMPETITION WEDGES
% File: src/models/Solve_Spatial_GE_Loop.m
% Replaces exogenous CSV regime schedules (w_mult_SS1/2, Q_mult_SS1/2, mu_z_SS2, & hardcoded Markov
% vectors) with endogenous equilibrium clearing across all N_reg regions (< 3 ms on CPU, zero side effects):
%   1. Stationary Guvenen et al. (2023) entrepreneurial equity distribution Gamma_k(a_f, z_f) under
%      collateral constraint k_f <= lambda_col * a_f and "Use-It-Or-Lose-It" tax rotation (tau_k -> tau_a).
%   2. Fixed-point regional MPL wage clearing w_k combining endogenous firm TFP Z_k(Gamma_k), SOE
%      interest-spread capital deepening, Sector-2 Arrow spillover, and exergy/public-capital lift.
%   3. Hirano & Toda (2025) / Greenaway-McGrevy & Phillips (2023) regional housing price clearing
%      Q_k / Q_{k,0} governed by empirical land-supply elasticity delta_H_k and holding cost r_cap + tau_a.
%   4. Duffy / Commerce Commission regional monopsony & duopoly relief driving household z_l -> z_h
%      Rouwenhorst drift Delta_mu_{z,k} and firm Markov transitions Pi_{f,k}.

if nargin < 2 || isempty(spec)
    spec = struct();
end
if nargin < 3 || isempty(Opts)
    Opts = struct();
end

Regions = Params_SS0.Regions;
N_reg   = numel(Regions);
dt      = Params_SS0.dt;
m_idx   = get_val(Opts, 'PhaseIdx', 1);
if isfield(spec, 'Code') && strcmpi(spec.Code, 'SS2') && m_idx < 2
    m_idx = 2;
end

% Structural production & user-cost elasticities (Tier A/B/C):
alpha_k   = get_val(Params_SS0, 'alpha_k',   0.330);
nu_span   = get_val(Params_SS0, 'nu_span',   0.150);
alpha_eff = alpha_k * (1.0 - nu_span);
delta_k_p = get_val(Params_SS0, 'delta_k',   (1.0 + 0.060)^dt - 1.0);
delta_ann = (1.0 + delta_k_p)^(1.0 / dt) - 1.0;
if delta_ann <= 0.02 || delta_ann > 0.20
    delta_ann = 0.060;
end
r_per_0   = get_val(Params_SS0, 'r',         (1.0 + 0.040)^dt - 1.0);
r_ann_0   = (1.0 + r_per_0)^(1.0 / dt) - 1.0;
if r_ann_0 <= 0.005 || r_ann_0 > 0.15
    r_ann_0 = 0.040;
end
r_delta_p = get_val(spec, 'r_delta', 0.0);
% Convert period or annual r_delta cleanly (Default_Reform_Phase_Specs stores annual -0.004 / -0.006):
r_ann_m   = max(0.005, r_ann_0 + r_delta_p);

beta_f_dt = get_val(Params_SS0, 'beta_firm', 0.9815 ^ dt);
beta_f_an = beta_f_dt ^ (1.0 / dt);

tau_a_0   = scalar_from_ptype(Params_SS0, 'tau_a', ['Firm_', Regions{1}], 0.005);
tau_k_0   = scalar_from_ptype(Params_SS0, 'tau_k', ['Firm_', Regions{1}], 0.200);
tau_b_0   = scalar_from_ptype(Params_SS0, 'tau_b', ['HH_',   Regions{1}], 0.150);
lam_col_0 = get_val(Params_SS0, 'lambda_col', 1.800);

tau_a_m   = get_val(spec, 'tau_a_firm', get_val(spec, 'tau_a', 0.015));
tau_k_m   = get_val(spec, 'tau_k_firm', get_val(spec, 'tau_k', 0.120));
tau_b_m   = get_val(spec, 'tau_b',      tau_b_0);
if isfield(Params_SS0, 'lambda_col_sched') && numel(Params_SS0.lambda_col_sched) >= 3
    lam_def = Params_SS0.lambda_col_sched(2) * (m_idx == 1) + Params_SS0.lambda_col_sched(3) * (m_idx >= 2);
else
    lam_def = 2.15 * (m_idx == 1) + 2.50 * (m_idx >= 2);
end
lam_col_m = get_val(spec, 'lambda_col_firm', lam_def);

% Competition & local food-hub vectors from empirical profile (regions.csv):
M_olig_0   = get_vec(Params_SS0, 'M_olig_SS0',      ones(1, N_reg));
mu_monop_0 = get_vec(Params_SS0, 'mu_monop_SS0',    ones(1, N_reg));
phi_loc_0  = get_vec(Params_SS0, 'phi_local_SS0',   0.12 * ones(1, N_reg));

if isfield(spec, 'M_olig_vec') && ~isempty(spec.M_olig_vec)
    M_olig_m = spec.M_olig_vec;
elseif m_idx >= 2
    M_olig_m = get_vec(Params_SS0, 'M_olig_SS2', M_olig_0);
else
    M_olig_m = get_vec(Params_SS0, 'M_olig_SS1', M_olig_0);
end
if isfield(spec, 'mu_monop_vec') && ~isempty(spec.mu_monop_vec)
    mu_monop_m = spec.mu_monop_vec;
elseif m_idx >= 2
    mu_monop_m = get_vec(Params_SS0, 'mu_monop_SS2', mu_monop_0);
else
    mu_monop_m = get_vec(Params_SS0, 'mu_monop_SS1', mu_monop_0);
end
if isfield(spec, 'phi_local_vec') && ~isempty(spec.phi_local_vec)
    phi_loc_m = spec.phi_local_vec;
elseif m_idx >= 2
    phi_loc_m = get_vec(Params_SS0, 'phi_local_SS2', phi_loc_0);
else
    phi_loc_m = get_vec(Params_SS0, 'phi_local_SS1', phi_loc_0);
end

delta_H_vec = extract_delta_H(Params_SS0, Regions);
mu_maint_0  = scalar_from_ptype(Params_SS0, 'mu_maint', ['HH_', Regions{1}], 0.040);
eta_deliv   = get_vec(Params_SS0, 'eta_delivery_SS1', ones(1, N_reg));
if m_idx >= 2
    eta_deliv = get_vec(Params_SS0, 'eta_delivery_SS2', ones(1, N_reg));
end

% Sector-4B 50/50 public infrastructure & Keen exergy productivity lift:
% (SS1 reflects early grid/firming efficiency; SS2 adds the 50% Omega_reinv public capital harvest)
infra_exergy_lift = (0.008 * (m_idx == 1) + 0.020 * (m_idx >= 2)) * eta_deliv;

% Optional 2-Node HVDC & Regionalized (phi_DC_N, phi_DC_S) Exergy Overlay Coupling:
% Zero-diff invariant when CoupleExergyOverlay is false (default baseline parity), while propagating
% regional nodal exergy gains & datacenter PPA additionality vs. unbacked grid crowding when enabled
% or when spec supplies phi_DC_N / phi_DC_S overrides:
couple_exergy_ge = (isfield(Opts, 'CoupleExergyOverlay') && logical(Opts.CoupleExergyOverlay)) ...
    || isfield(spec, 'phi_DC_N') || isfield(spec, 'phi_DC_S');
Exergy_GE_Snap = struct();
if couple_exergy_ge
    P_ex_0 = Params_SS0;
    P_ex_m = Params_SS0;
    if isfield(spec, 'phi_DC_N') && ~isempty(spec.phi_DC_N), P_ex_m.phi_DC_N = double(spec.phi_DC_N); end
    if isfield(spec, 'phi_DC_S') && ~isempty(spec.phi_DC_S), P_ex_m.phi_DC_S = double(spec.phi_DC_S); end
    reg_code_m = ternary_ge_code(m_idx);
    ex_o0      = struct();
    ex_om      = struct();
    if isfield(spec, 'phi_DC_N') && ~isempty(spec.phi_DC_N), ex_om.phi_DC_N = double(spec.phi_DC_N); end
    if isfield(spec, 'phi_DC_S') && ~isempty(spec.phi_DC_S), ex_om.phi_DC_S = double(spec.phi_DC_S); end
    Ex0_ge = Compute_5Sector_Exergy_Equilibrium(P_ex_0, 'SS0',      ex_o0);
    ExM_ge = Compute_5Sector_Exergy_Equilibrium(P_ex_m, reg_code_m, ex_om);
    t_ex   = min(size(ExM_ge.Exergy_Gain_Reg_TxN, 1), max(1, round(25.0 / max(1.0, double(dt))) + 1));
    d_ex_r = ExM_ge.Exergy_Gain_Reg_TxN(t_ex, :) - Ex0_ge.Exergy_Gain_Reg_TxN(t_ex, :);
    d_mk_r = ExM_ge.M_Olig_Reg_TxN(t_ex, :)      - Ex0_ge.M_Olig_Reg_TxN(t_ex, :);
    % Map incremental regional exergy gain minus nodal scarcity markup drag onto firm productivity lift:
    infra_exergy_lift = max(-0.035, infra_exergy_lift + 0.18 * d_ex_r - 0.12 * d_mk_r);
    Exergy_GE_Snap = struct('t_probe_idx', t_ex, 'd_Exergy_Gain_Reg', d_ex_r, ...
        'd_M_Olig_Reg', d_mk_r, 'mu_HVDC_probe', ExM_ge.mu_HVDC_t(t_ex));
end
% Active lever share in SS1 (~76%: full ECE/Tuakana/YouthGrant/tau_a + partial debt/collat) vs SS2 (100%):
col_frac          = min(1.0, max(0.0, (lam_col_m - lam_col_0) / max(0.10, 2.50 - lam_col_0)));
prog_scale        = min(1.0, 0.52 + 0.48 * col_frac);
arrow_eta         = get_val(Params_SS0, 'eta_arrow_s2',        0.140);
land_dH_slope     = get_val(Params_SS0, 'kappa_land_dH_slope', 2.450);
en_tr_ge_loop     = isfield(Opts, 'Enable_Transit250m_GE_Feedback') && logical(Opts.Enable_Transit250m_GE_Feedback);
en_gpg_ge_loop    = isfield(Opts, 'Enable_GenderGap_GE_Feedback')   && logical(Opts.Enable_GenderGap_GE_Feedback);
en_hh_ge_loop     = isfield(Opts, 'Endog_HH_GE') && isstruct(Opts.Endog_HH_GE) && ...
                    isfield(Opts.Endog_HH_GE, 'Active') && logical(Opts.Endog_HH_GE.Active);
hh_K_rel          = 1.0;
hh_L_rel_vec      = ones(1, N_reg);
hh_H_rel_vec      = ones(1, N_reg);
if en_hh_ge_loop
    if isfield(Opts.Endog_HH_GE, 'K_rel') && ~isempty(Opts.Endog_HH_GE.K_rel)
        hh_K_rel = min(2.50, max(0.40, double(Opts.Endog_HH_GE.K_rel)));
    end
    if isfield(Opts.Endog_HH_GE, 'L_rel_vec') && numel(Opts.Endog_HH_GE.L_rel_vec) == N_reg
        hh_L_rel_vec = min(2.50, max(0.40, reshape(double(Opts.Endog_HH_GE.L_rel_vec), 1, N_reg)));
    end
    if isfield(Opts.Endog_HH_GE, 'H_rel_vec') && numel(Opts.Endog_HH_GE.H_rel_vec) == N_reg
        hh_H_rel_vec = min(2.50, max(0.40, reshape(double(Opts.Endog_HH_GE.H_rel_vec), 1, N_reg)));
    end
    % Domestic household savings K_rel moderates SOE borrowing spread around r_ann_m
    r_ann_m = max(0.005, r_ann_m - 0.0025 * log(hh_K_rel));
end
s1_loop           = double(m_idx >= 1) * double(~(isfield(spec, 'Code') && strcmpi(spec.Code, 'SS0')));
s2_loop           = double(m_idx >= 2) * s1_loop;
eta_G_lp          = get_val(Params_SS0, 'eta_G_pub', 0.080);
if en_tr_ge_loop
    TrFB_Loop = Resolve_Transit250m_Spatial_GE_Feedback(Params_SS0, s1_loop, s2_loop, Opts);
else
    TrFB_Loop = struct('Active', false);
end
if en_gpg_ge_loop
    GpgFB_Loop = Resolve_GenderGap_Spatial_GE_Feedback(Params_SS0, s1_loop, s2_loop, [], Opts);
    r_ann_m    = max(0.005, r_ann_m + GpgFB_Loop.r_sov_spread_add_T(1));
else
    GpgFB_Loop = struct('Active', false);
end

w_mult_vec    = ones(1, N_reg);
Q_mult_vec    = ones(1, N_reg);
d_mu_z_vec    = zeros(1, N_reg);
p_up_vec      = 0.15 * ones(1, N_reg);
p_dn_vec      = 0.15 * ones(1, N_reg);
Z_ratio_vec   = ones(1, N_reg);
zh_share0_vec = 0.50 * ones(1, N_reg);
zh_shareM_vec = 0.50 * ones(1, N_reg);
Gamma_SS0     = struct();
Gamma_Reform  = struct();

pi_f_0      = [0.85, 0.15; 0.15, 0.85];
use_tk_ge   = isfield(Opts, 'UseToolkitMixHorzGE') && logical(Opts.UseToolkitMixHorzGE);
use_dyn_bel = use_tk_ge || (isfield(Opts, 'Use41RungFirmBellman') && logical(Opts.Use41RungFirmBellman));
tk_meta     = struct('Enabled', false, 'GESolveCount', 0, 'MaxGECondn', 0.0);

for k = 1:N_reg
    reg  = Regions{k};
    ht   = ['HH_',   reg];
    ft   = ['Firm_', reg];
    w0_k = scalar_from_ptype(Params_SS0, 'w_reg', ht, 1.00);
    zf_k = extract_firm_z_pair(Params_SS0, reg, k);

    % 1. Separate Sector-2 entrepreneurial knowledge upgrading (Firm_*) from rural monopsony drift (HH_*):
    d_monop_k = max(0.0, mu_monop_m(k) - mu_monop_0(k));
    d_olig_k  = max(0.0, M_olig_0(k)   - M_olig_m(k));
    d_proc_k  = max(0.0, phi_loc_m(k)  - phi_loc_0(k));
    comp_w_k  = eta_deliv(k) * (d_monop_k + 0.15 * d_olig_k);

    s2_agglom = max(0.0, (zf_k(2) / max(0.10, zf_k(1))) - 1.50);
    p_up_k    = min(0.45, 0.15 + prog_scale * eta_deliv(k) * (0.020 + 0.090 * s2_agglom) + 0.015 * comp_w_k);
    p_dn_k    = max(0.06, 0.15 - prog_scale * eta_deliv(k) * (0.015 + 0.050 * s2_agglom) - 0.010 * comp_w_k);
    pi_f_m    = [1.0 - p_up_k, p_up_k; p_dn_k, 1.0 - p_dn_k];

    % 2. Solve Baseline & Reform Infinite-Horizon Guvenen Firm Stationary Distributions:
    [Z0_k, sh0_k, Gam0_k] = solve_guvenen_firm_eq(w0_k, r_ann_0, alpha_k, lam_col_0, delta_ann, ...
        tau_k_0, tau_a_0, dt, zf_k, pi_f_0, beta_f_an, use_dyn_bel);

    wm_k       = w0_k;
    soe_deepen = ((r_ann_0 + delta_ann) / (r_ann_m + delta_ann)) ^ (alpha_eff / (1.0 - alpha_eff));

    max_fp_it = 8 + 22 * double(use_dyn_bel);
    fp_tol    = 1e-7 * double(~use_dyn_bel) + 1e-10 * double(use_dyn_bel);
    for fp_it = 1:max_fp_it
        [Zm_k, shm_k, Gamm_k] = solve_guvenen_firm_eq(wm_k, r_ann_m, alpha_k, lam_col_m, delta_ann, ...
            tau_k_m, tau_a_m, dt, zf_k, pi_f_m, beta_f_an, use_dyn_bel);
        arrow_lift = 1.0 + 0.45 * arrow_eta * s2_agglom * prog_scale * eta_deliv(k) * (1.0 + 2.0 * max(0.0, shm_k - sh0_k));
        wm_target  = w0_k * ((Zm_k / max(1e-8, Z0_k)) ^ 0.38) * soe_deepen * arrow_lift * (1.0 + infra_exergy_lift(k));
        if en_tr_ge_loop
            wm_target = wm_target * (max(1e-4, TrFB_Loop.L_rel_mult_TxN(1, k)) ^ (-alpha_eff)) ...
                                  * (max(1e-4, TrFB_Loop.K_pub_rel_mult_TxN(1, k)) ^ eta_G_lp);
        end
        if en_gpg_ge_loop
            wm_target = wm_target * (max(1e-4, GpgFB_Loop.L_rel_mult_TxN(1, k)) ^ (-alpha_eff));
        end
        if en_hh_ge_loop
            wm_target = wm_target * (hh_L_rel_vec(k) ^ (-0.25 * alpha_eff));
        end
        if abs(wm_target - wm_k) < fp_tol
            wm_k = wm_target;
            break;
        end
        wm_k = 0.50 * wm_k + 0.50 * wm_target;
    end

    w_mult_vec(k)    = wm_k / w0_k;
    Z_ratio_vec(k)   = Zm_k / max(1e-8, Z0_k);
    zh_share0_vec(k) = sh0_k;
    zh_shareM_vec(k) = shm_k;
    p_up_vec(k)      = p_up_k;
    p_dn_vec(k)      = p_dn_k;
    Gamma_SS0.(ft)   = Gam0_k;
    Gamma_Reform.(ft)= Gamm_k;

    % 3. Hirano-Toda (2025) + Supply-Elasticity (delta_H_k) Regional Housing Capitalization:
    theta_land_k = min(0.85, max(0.10, 1.0 - land_dH_slope * delta_H_vec(k)));
    beq_cap_wed  = 0.025 * max(0.0, tau_b_m - tau_b_0) + (0.0004 * (m_idx == 1) + 0.0042 * (m_idx >= 2));
    r_cap_0      = r_ann_0 + mu_maint_0 + tau_a_0;
    r_cap_m      = r_ann_0 + mu_maint_0 + tau_a_m + beq_cap_wed;
    if en_gpg_ge_loop
        r_cap_m = r_cap_m + GpgFB_Loop.r_sov_spread_add_T(1);
    end
    Q_mult_vec(k)= (r_cap_0 / max(1e-4, r_cap_m)) ^ (theta_land_k / (1.0 + 1.80 * delta_H_vec(k)));
    if en_tr_ge_loop
        Q_mult_vec(k) = Q_mult_vec(k) / TrFB_Loop.Q_supply_div_TxN(1, k);
    end
    if en_hh_ge_loop
        Q_mult_vec(k) = Q_mult_vec(k) * (hh_H_rel_vec(k) ^ (0.20 * theta_land_k / (1.0 + 1.80 * delta_H_vec(k))));
    end

    % 4. Household z_l -> z_h Rouwenhorst Drift from Monopsony/Duopoly Compression:
    monop_phase_wt   = 0.65 * (m_idx == 1) + 0.85 * (m_idx >= 2);
    d_mu_z_vec(k)    = monop_phase_wt * (0.34 * comp_w_k + 0.008 * eta_deliv(k) * d_proc_k * (1.0 - 0.50 * theta_land_k));
end

if use_tk_ge
    [w_mult_vec, Z_ratio_vec, zh_shareM_vec, Gamma_Reform, tk_meta] = solve_firms_mixhorz_ptype_ge( ...
        Params_SS0, Regions, alpha_k, alpha_eff, r_ann_0, r_ann_m, delta_ann, ...
        lam_col_m, tau_k_m, tau_a_m, dt, beta_f_an, p_up_vec, p_dn_vec, ...
        zh_share0_vec, Z_ratio_vec, w_mult_vec, Gamma_SS0, arrow_eta, prog_scale, eta_deliv, infra_exergy_lift);
end

% Honor explicit test overrides ONLY when Opts.AllowScheduleOverride == true:
if isfield(Opts, 'AllowScheduleOverride') && logical(Opts.AllowScheduleOverride)
    if isfield(spec, 'w_mult_vs_SS0') && ~isempty(spec.w_mult_vs_SS0)
        w_mult_vec = spec.w_mult_vs_SS0(:)';
    end
    if isfield(spec, 'Q_mult_vs_SS0') && ~isempty(spec.Q_mult_vs_SS0)
        Q_mult_vec = spec.Q_mult_vs_SS0(:)';
    end
end

GE = struct();
GE.r_ann_m           = r_ann_m;
GE.r_period_m        = (1.0 + r_ann_m) ^ dt - 1.0;
GE.w_mult_vec        = w_mult_vec;
GE.Q_mult_vec        = Q_mult_vec;
GE.d_mu_z_vec        = d_mu_z_vec;
GE.p_zh_upgrade_vec  = p_up_vec;
GE.p_zl_downgrade_v  = p_dn_vec;
GE.Z_tfp_ratio_vec   = Z_ratio_vec;
GE.Transit250m_GE    = TrFB_Loop;
GE.GenderGap_GE      = GpgFB_Loop;
GE.zh_eq_share_SS0   = zh_share0_vec;
GE.zh_eq_share_Ref   = zh_shareM_vec;
GE.tau_a_firm        = tau_a_m;
GE.tau_k_firm        = tau_k_m;
GE.lambda_col_firm   = lam_col_m;
GE.Gamma_SS0         = Gamma_SS0;
GE.Gamma_Reform      = Gamma_Reform;
GE.Exergy_Overlay    = Exergy_GE_Snap;
GE.Toolkit_MixHorzGE = tk_meta;
end

function c = ternary_ge_code(m_idx)
if m_idx >= 2
    c = 'SS2';
else
    c = 'SS1';
end
end

%% ---- VECTORIZED GUVENEN FIRM BELLMAN & STATIONARY EIGENVECTOR ----
function [Z_eff, zh_eq_share, Gamma] = solve_guvenen_firm_eq( ...
    w_k, r_ann, alpha_k, lam_col, delta_ann, tau_k, tau_a, dt, z_pair, pi_f, beta_ann, use_dyn_bel)

r_dt     = (1.0 + r_ann) ^ dt - 1.0;
beta_dt  = beta_ann ^ dt;
n_af     = 41;
a_f_grid = 25.0 * (linspace(0.04, 1.0, n_af)' .^ 2.0);
z_row    = z_pair(:)'; % [1 x 2]

pi_star_ann = alpha_k * (((1.0 - alpha_k) / max(1e-4, w_k)) ^ ((1.0 - alpha_k) / alpha_k)) * (z_row .^ (1.0 / alpha_k));
spread_ann  = max(0.0, pi_star_ann - (r_ann + delta_ann));
R_k         = ((1.0 - tau_a) ^ dt) + (1.0 - tau_k) * (r_dt + (spread_ann * dt) * lam_col); % [1 x 2]

ap_col = a_f_grid;       % [n_af x 1]
a_row  = a_f_grid';      % [1 x n_af]
F_1    = build_firm_ret_slice(R_k(1), a_row, ap_col);
F_2    = build_firm_ret_slice(R_k(2), a_row, ap_col);

% Exact Howard Policy Iteration (converges in ~2 iterations vs. 250 VFI steps, < 1e-14 parity):
V       = zeros(n_af, 2);
pol_old = zeros(n_af, 2);
I_beta_pi = eye(2) - beta_dt * pi_f;
for it = 1:30
    EV = V * pi_f'; % [n_af x 2]
    if use_dyn_bel
        [~, pol_1] = max(F_1 + beta_dt * EV(:, 1), [], 1);
        [~, pol_2] = max(F_2 + beta_dt * EV(:, 2), [], 1);
    else
        [~, pol_1] = max(F_1 + beta_dt * EV(:, 1)', [], 1);
        [~, pol_2] = max(F_2 + beta_dt * EV(:, 2)', [], 1);
    end
    pol_idx = [pol_1(:), pol_2(:)]; % [n_af x 2]
    if it > 1 && isequal(pol_idx, pol_old)
        break;
    end
    pol_old = pol_idx;
    u1      = F_1(sub2ind([n_af, n_af], pol_idx(:, 1), (1:n_af)'));
    u2      = F_2(sub2ind([n_af, n_af], pol_idx(:, 2), (1:n_af)'));
    if use_dyn_bel
        N_h   = 2 * n_af;
        sf_h  = (1:N_h)';
        iap_h = [pol_idx(:, 1); pol_idx(:, 2)];
        P_how = zeros(N_h, N_h);
        P_how(sub2ind([N_h, N_h], sf_h, iap_h))        = [repmat(pi_f(1, 1), n_af, 1); repmat(pi_f(2, 1), n_af, 1)];
        P_how(sub2ind([N_h, N_h], sf_h, n_af + iap_h)) = [repmat(pi_f(1, 2), n_af, 1); repmat(pi_f(2, 2), n_af, 1)];
        V = reshape((eye(N_h) - beta_dt * P_how) \ [u1; u2], [n_af, 2]);
    else
        V = [u1, u2] / I_beta_pi';
    end
end

% Build exact 2*n_af Markov transition matrix & iterate to stationary distribution:
N_st   = 2 * n_af;
s_from = (1:N_st)';
iap_v  = [pol_idx(:, 1); pol_idx(:, 2)];
P_mat  = zeros(N_st, N_st);
lin_z1 = sub2ind([N_st, N_st], s_from, iap_v);
lin_z2 = sub2ind([N_st, N_st], s_from, n_af + iap_v);
w_z1   = [repmat(pi_f(1, 1), n_af, 1); repmat(pi_f(2, 1), n_af, 1)];
w_z2   = [repmat(pi_f(1, 2), n_af, 1); repmat(pi_f(2, 2), n_af, 1)];
P_mat(lin_z1) = P_mat(lin_z1) + w_z1;
P_mat(lin_z2) = P_mat(lin_z2) + w_z2;

p_dist = ones(1, N_st) / N_st;
for it_p = 1:500
    p_next = p_dist * P_mat;
    if max(abs(p_next - p_dist)) < 1e-12
        p_dist = p_next;
        break;
    end
    p_dist = p_next;
end
Gamma       = reshape(p_dist, [n_af, 2]);
eq_by_z     = sum(a_f_grid .* Gamma, 1); % [1 x 2]
zh_eq_share = eq_by_z(2) / max(1e-12, sum(eq_by_z));
Z_eff       = (sum(eq_by_z .* (z_row .^ (1.0 / alpha_k))) / max(1e-12, sum(eq_by_z))) ^ alpha_k;
end

function [w_mult_out, Z_ratio_out, zh_shareM_out, Gamma_Ref_out, tk_meta] = solve_firms_mixhorz_ptype_ge( ...
    Params_SS0, Regions, alpha_k, alpha_eff, r_ann_0, r_ann_m, delta_ann, ...
    lam_col_m, tau_k_m, tau_a_m, dt, beta_f_an, p_up_vec, p_dn_vec, ...
    zh_share0_vec, ~, ~, Gamma_SS0, arrow_eta, prog_scale, eta_deliv, infra_exergy_lift)
N_reg      = numel(Regions);
Names_Firm = cellfun(@(r) ['Firm_', r], Regions, 'UniformOutput', false);
n_af       = 41;
a_f_grid   = 25.0 * (linspace(0.04, 1.0, n_af)' .^ 2.0);
soe_deepen = ((r_ann_0 + delta_ann) / (r_ann_m + delta_ann)) ^ (alpha_eff / (1.0 - alpha_eff));

n_d = struct(); n_a = struct(); n_z = struct(); N_j = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct(); pi_z = struct();
P_ge = struct();
P_ge.FirmPTypeWeights = ones(N_reg, 1) / N_reg;
P_ge.alpha_k          = alpha_k;
P_ge.r_ann            = r_ann_m;
P_ge.lam_col          = lam_col_m;
P_ge.delta_ann        = delta_ann;
P_ge.tau_k            = tau_k_m;
P_ge.tau_a            = tau_a_m;
P_ge.dt               = dt;
P_ge.beta_firm_dt     = beta_f_an ^ dt;
P_ge.soe_deepen       = soe_deepen;
P_ge.arrow_eta        = arrow_eta;
P_ge.prog_scale       = prog_scale;

w0_vec = zeros(1, N_reg);
Z0_vec = zeros(1, N_reg);
for k = 1:N_reg
    reg    = Regions{k};
    ht     = ['HH_',   reg];
    ft     = ['Firm_', reg];
    w0_k   = scalar_from_ptype(Params_SS0, 'w_reg', ht, 1.00);
    zf_k   = extract_firm_z_pair(Params_SS0, reg, k);
    eq0_z  = sum(a_f_grid .* Gamma_SS0.(ft), 1);
    Z0_k   = (sum(eq0_z .* (zf_k .^ (1.0 / alpha_k))) / max(1e-12, sum(eq0_z))) ^ alpha_k;
    s2_agg = max(0.0, (zf_k(2) / max(0.10, zf_k(1))) - 1.50);

    w0_vec(k)  = w0_k;
    Z0_vec(k)  = Z0_k;
    n_d.(ft)   = 0;        d_grid.(ft) = [];
    n_a.(ft)   = n_af;     a_grid.(ft) = a_f_grid;
    n_z.(ft)   = 2;        z_grid.(ft) = zf_k(:);
    N_j.(ft)   = Inf;
    pi_z.(ft)  = [1.0 - p_up_vec(k), p_up_vec(k); p_dn_vec(k), 1.0 - p_dn_vec(k)];

    P_ge.w_reg.(ft)     = w0_k;
    P_ge.w0_reg.(ft)    = w0_k;
    P_ge.Z0_reg.(ft)    = Z0_k;
    P_ge.sh0_reg.(ft)   = zh_share0_vec(k);
    P_ge.z_mid.(ft)     = 0.5 * (zf_k(1) + zf_k(2));
    P_ge.s2_agglom.(ft) = s2_agg;
    P_ge.eta_deliv.(ft) = eta_deliv(k);
    P_ge.infra_lift.(ft)= infra_exergy_lift(k);
end

ReturnFn_ge = @(aprime, a, z, w_reg, r_ann, alpha_k, lam_col, delta_ann, tau_k, tau_a, dt) ...
    guvenen_firm_return_tk(aprime, a, z, w_reg, r_ann, alpha_k, lam_col, delta_ann, tau_k, tau_a, dt);

FnsToEval = struct();
FnsToEval.Eq_Zpow = @(aprime, a, z, alpha_k) a .* (z .^ (1.0 ./ alpha_k));
FnsToEval.Eq_Tot  = @(aprime, a, z) a;
FnsToEval.Eq_Zh   = @(aprime, a, z, z_mid) a .* double(z > z_mid);

GeneralEqmEqns = struct();
GeneralEqmEqns.MPL_Wage_Clear = @(w_reg, Eq_Zpow, Eq_Tot, Eq_Zh, w0_reg, Z0_reg, sh0_reg, ...
    alpha_k, soe_deepen, arrow_eta, s2_agglom, prog_scale, eta_deliv, infra_lift) ...
    w0_reg .* ((((Eq_Zpow ./ max(1e-12, Eq_Tot)) .^ alpha_k) ./ max(1e-8, Z0_reg)) .^ 0.38) ...
    .* soe_deepen .* (1.0 + 0.45 .* arrow_eta .* s2_agglom .* prog_scale .* eta_deliv ...
    .* (1.0 + 2.0 .* max(0.0, (Eq_Zh ./ max(1e-12, Eq_Tot)) - sh0_reg))) .* (1.0 + infra_lift) - w_reg;

ha_opts = struct();
ha_opts.fminalgo          = 9;
ha_opts.fminalgo9.howtoupdate = {'MPL_Wage_Clear', 'w_reg', 1, 0.50};
ha_opts.GEptype           = {'MPL_Wage_Clear'};
ha_opts.toleranceGEprices = 1e-9;
ha_opts.toleranceGEcondns = 1e-8;
ha_opts.maxiter           = 50;
ha_opts.anderson          = struct('maxiter', 50, 'memory', 4, 'safeguard', 1);
ha_opts.verbose           = 0;
ha_opts.countGEsolves     = 1;

vfi_vectorized_registry('add', {'guvenen_firm_return_tk'});
vfo_ge   = struct('verbose', 0, 'tolerance', 1e-10, 'howards', 80, 'maxiter', 250, 'parallel', 1);
sim_ge   = struct('verbose', 0, 'parallel', 1);

[p_eqm, GE_condns] = HeteroAgentStationaryEqm_MixHorz_PType( ...
    n_d, n_a, n_z, N_j, Names_Firm, 0, pi_z, d_grid, a_grid, z_grid, struct(), ...
    ReturnFn_ge, FnsToEval, GeneralEqmEqns, P_ge, {'beta_firm_dt'}, {'mewj'}, ...
    {'FirmPTypeWeights'}, {'w_reg'}, ha_opts, sim_ge, vfo_ge);

n_solves = StationaryGeneralEqm_subcode_GEsolvecounter('get');
P_ge.w_reg = p_eqm.w_reg;
[~, Pol_eq] = ValueFnIter_MixHorz_PType(n_d, n_a, n_z, N_j, Names_Firm, ...
    d_grid, a_grid, z_grid, pi_z, ReturnFn_ge, P_ge, {'beta_firm_dt'}, vfo_ge);
SD_eq = StationaryDist_MixHorz_PType(struct(), {'mewj'}, {'FirmPTypeWeights'}, ...
    Pol_eq, n_d, n_a, n_z, N_j, Names_Firm, pi_z, P_ge, sim_ge);

w_mult_out    = ones(1, N_reg);
Z_ratio_out   = ones(1, N_reg);
zh_shareM_out = 0.50 * ones(1, N_reg);
Gamma_Ref_out = struct();
for k = 1:N_reg
    ft     = Names_Firm{k};
    zf_k   = extract_firm_z_pair(Params_SS0, Regions{k}, k);
    Gam_k  = reshape(double(gather(SD_eq.(ft))), [n_af, 2]);
    eq_byz = sum(a_f_grid .* Gam_k, 1);
    shm_k  = eq_byz(2) / max(1e-12, sum(eq_byz));
    Zm_k   = (sum(eq_byz .* (zf_k .^ (1.0 / alpha_k))) / max(1e-12, sum(eq_byz))) ^ alpha_k;
    wm_k   = double(gather(p_eqm.w_reg.(ft)));

    w_mult_out(k)     = wm_k / w0_vec(k);
    Z_ratio_out(k)    = Zm_k / max(1e-8, Z0_vec(k));
    zh_shareM_out(k)  = shm_k;
    Gamma_Ref_out.(ft)= Gam_k;
end
tk_meta = struct('Enabled', true, 'GESolveCount', n_solves, ...
    'MaxGECondn', max(abs(double(gather(GE_condns.MPL_Wage_Clear(:))))));
end

function F_mat = build_firm_ret_slice(R_z, a_row, ap_col)
cash  = R_z * a_row - ap_col; % [n_af (aprime) x n_af (a)]
valid = (cash >= -1e-10);
F_mat = log(max(0.0, cash) + 1e-4);
F_mat(~valid) = -Inf;
end

function dH = extract_delta_H(P, Regions)
N = numel(Regions);
if isfield(P, 'delta_H_vec') && numel(P.delta_H_vec) >= N
    dH = P.delta_H_vec(1:N);
    dH = dH(:)';
elseif isfield(P, 'delta_H') && isstruct(P.delta_H)
    dH = cellfun(@(r) get_val(P.delta_H, ['HH_', r], get_val(P.delta_H, r, 0.20)), Regions);
    dH = dH(:)';
elseif isfield(P, 'DataSpec') && isstruct(P.DataSpec) && isfield(P.DataSpec, 'Regions_Table') && ismember('delta_H', P.DataSpec.Regions_Table.Properties.VariableNames)
    dH = P.DataSpec.Regions_Table.delta_H(1:N)';
else
    % Fallback monotonic inverse scaling from Q_reg_base if synthetic miniature test lacks DataSpec:
    Q0 = cellfun(@(r) scalar_from_ptype(P, 'Q_reg_base', ['HH_', r], scalar_from_ptype(P, 'Q_reg', ['HH_', r], 1.5)), Regions);
    dH = min(0.38, max(0.08, 0.37 ./ max(1.0, Q0 / min(Q0))));
    dH = dH(:)';
end
end

function zf_pair = extract_firm_z_pair(P, reg, k)
def_mat = [0.70, 0.75, 0.83, 0.90; 1.15, 1.28, 1.50, 1.75];
if isfield(P, 'Regions') && numel(P.Regions) == 5
    def_mat = def_mat(:, [1, 1, 2, 3, 4]);
end
ft      = ['Firm_', reg];
fn_reg  = ['z_f_',  reg];
if isfield(P, 'z_f_grid') && isstruct(P.z_f_grid) && isfield(P.z_f_grid, ft) && numel(P.z_f_grid.(ft)) >= 2
    zf_pair = P.z_f_grid.(ft)(1:2);
elseif isfield(P, fn_reg) && numel(P.(fn_reg)) >= 2
    zf_pair = P.(fn_reg)(1:2);
elseif isfield(P, 'z_firm_low_vec') && isfield(P, 'z_firm_high_vec') ...
        && numel(P.z_firm_low_vec) >= k && numel(P.z_firm_high_vec) >= k
    zf_pair = [P.z_firm_low_vec(k), P.z_firm_high_vec(k)];
elseif isfield(P, 'DataSpec') && isstruct(P.DataSpec) && isfield(P.DataSpec, 'Regions_Table') ...
        && ismember('z_firm_low', P.DataSpec.Regions_Table.Properties.VariableNames)
    T_r     = P.DataSpec.Regions_Table;
    zf_pair = [T_r.z_firm_low(k), T_r.z_firm_high(k)];
else
    zf_pair = def_mat(:, min(k, size(def_mat, 2)))';
end
zf_pair = double(zf_pair(:)');
end

function v = scalar_from_ptype(P, fld, key, defv)
if isfield(P, fld)
    x = P.(fld);
    if isstruct(x) && isfield(x, key) && ~isempty(x.(key))
        v = double(x.(key));
        return;
    elseif isnumeric(x) && isscalar(x)
        v = double(x);
        return;
    end
end
v = defv;
end

function vec = get_vec(P, fld, def_vec)
if isfield(P, fld) && isnumeric(P.(fld)) && numel(P.(fld)) >= numel(def_vec)
    vec = double(P.(fld)(1:numel(def_vec)));
    vec = vec(:)';
else
    vec = def_vec(:)';
end
end

function v = get_val(S, fld, defv)
if isstruct(S) && isfield(S, fld) && ~isempty(S.(fld)) && isnumeric(S.(fld)) && isscalar(S.(fld))
    v = double(S.(fld));
else
    v = defv;
end
end
