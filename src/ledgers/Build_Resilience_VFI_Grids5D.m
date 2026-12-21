function [Grids5D, jDist_Init, Params, Canon_Meta] = Build_Resilience_VFI_Grids5D(Params, Grid_Mode)
%% SHARED 1.0x-KRONECKER 5D EXPERIENCE-ASSET VFI TOOLKIT GRID BUILDER FOR RESILIENCE CHECKS
% File: src/ledgers/Build_Resilience_VFI_Grids5D.m
% Constructs the exact 5D Experience-Asset household & firm VFI Toolkit grids used by
% Eval_Resilience_Bellman_Tail_Check (Table 41) and Eval_Spatial_Bellman_Exception (Table 43C)
% without mutating caller Params or solved steady-state caches.

if nargin < 2 || isempty(Grid_Mode)
    Grid_Mode = 'compact';
end
grid_mode = lower(strtrim(char(Grid_Mode)));

Canon_Dims_4D       = [61, 7, 9, 7];
Canon_States_Age    = prod(Canon_Dims_4D);
Canon_States_Region = Canon_States_Age * Params.J;
Canon_Meta = struct( ...
    'Canonical_Dims_4D',       Canon_Dims_4D, ...
    'Canonical_States_Age',    Canon_States_Age, ...
    'Canonical_States_Region', Canon_States_Region);

Regions = Params.Regions;
N_reg   = numel(Regions);
Names_i = [cellfun(@(r) ['HH_', r], Regions, 'UniformOutput', false), ...
           cellfun(@(r) ['Firm_', r], Regions, 'UniformOutput', false)];

Topo_g = Resolve_Region_Topology(Params);
Params.PTypeWeights = [0.90 * double(Topo_g.Pop_Shares(:)); 0.10 * double(Topo_g.Firm_Shares(:))];
Params = Apply_Policy_Regime(Params, 'SS0');

is_canon = strcmp(grid_mode, 'canonical') || strcmp(grid_mode, 'production') || strcmp(grid_mode, 'full');
Backend  = Resolve_Compute_Backend();

if is_canon
    nd_hh      = [4, 3, 7];
    na_hh      = [61, 7, 9];
    d_grid_vec = [linspace(0.0, 1.0, 4)'; linspace(0.0, 0.25, 3)'; linspace(0.0, 0.35, 7)'];
    h_vec      = [0.45; 0.65; 0.85; 1.00; 1.20; 1.45; 1.80];
    th_vec     = linspace(0.45, 1.75, 9)';
    a_grid_vec = [20.0 * (linspace(0.0, 1.0, 61) .^ 2.5)'; h_vec; th_vec];
    lowmem_val = double(~Backend.UseGPU);
else
    nd_hh      = [3, 2, 3];
    na_hh      = [15, 4, 4];
    d_grid_vec = [[0.0; 0.6; 1.0]; [0.0; 0.20]; [0.0; 0.10; 0.35]];
    a_grid_vec = [20.0 * (linspace(0.0, 1.0, 15) .^ 2.5)'; [0.55; 0.90; 1.25; 1.65]; linspace(0.55, 1.65, 4)'];
    lowmem_val = 0;
end
a_firm_vec = 25.0 * (linspace(0.02, 1.0, 9) .^ 2.5)';

n_d = struct(); n_a = struct(); n_z = struct(); N_j = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct(); pi_z = struct();
ReturnFn = struct(); DiscountFactorParamNames = struct();
vfoptions = struct('verbose', 0); simoptions = struct('verbose', 0);
jDist_Init = struct();

for r_idx = 1:N_reg
    ht = ['HH_', Regions{r_idx}];
    ft = ['Firm_', Regions{r_idx}];
    N_j.(ht) = Params.J;
    N_j.(ft) = Inf;

    vfoptions.experienceasset.(ht)  = 1;
    vfoptions.lowmemory.(ht)        = lowmem_val;
    simoptions.experienceasset.(ht) = 1;
    vfoptions.experienceasset.(ft)  = 0;
    simoptions.experienceasset.(ft) = 0;

    n_d.(ht)    = nd_hh;
    d_grid.(ht) = d_grid_vec;
    n_a.(ht)    = na_hh;
    a_grid.(ht) = a_grid_vec;
    n_z.(ht)    = Params.n_z_pts;

    [zg_log, pz_hh] = discretizeAR1_Rouwenhorst( ...
        Params.mu_z_reg_vec(r_idx) * (1.0 - Params.rho_z), Params.rho_z, Params.sigma_z_vec(r_idx), Params.n_z_pts);
    z_grid.(ht) = exp(zg_log);
    pi_z.(ht)   = pz_hh;

    vfoptions.aprimeFn.(ht) = @(ic, theta_c, agej, ...
        phi1_ces, gamma1_self, gamma1_inv, gamma1_par, G_ece_stage1, ...
        phi2_ces, gamma2_self, gamma2_inv, gamma2_par, G_ece_stage2, ...
        gbar_ece, h_par_mean, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg, Q_reg_base, K_whanau, Jr, dt) ...
        HumanCapital_Lifecycle_aprimeFn(ic, theta_c, agej, ...
        phi1_ces, gamma1_self, gamma1_inv, gamma1_par, G_ece_stage1, ...
        phi2_ces, gamma2_self, gamma2_inv, gamma2_par, G_ece_stage2, ...
        gbar_ece, h_par_mean, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg, Q_reg_base, K_whanau, Jr, dt);
    simoptions.aprimeFn.(ht) = vfoptions.aprimeFn.(ht);

    n_d.(ft)    = 0;
    d_grid.(ft) = [];
    n_a.(ft)    = 9;
    a_grid.(ft) = a_firm_vec;
    n_z.(ft)    = 2;
    z_grid.(ft) = [Params.z_firm_low_vec(r_idx); Params.z_firm_high_vec(r_idx)];
    p_up        = Params.p_zh_upgrade_vec(r_idx);
    p_dn        = Params.p_zl_downgrade_v(r_idx);
    pi_z.(ft)   = [1.0 - p_up, p_up; p_dn, 1.0 - p_dn];

    DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    DiscountFactorParamNames.(ft) = {'beta_firm'};

    ReturnFn.(ht) = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, ...
        w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
        Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
        omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
        gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
        delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
        tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg_base, K_whanau) ...
        ReturnFn_SpatialHH(l, Ih, ic, aprime, hprime, a, h, theta_c, z, ...
        w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
        Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
        omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
        gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
        delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
        tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg_base, K_whanau);

    ReturnFn.(ft) = @(aprime, a, z, w_reg, r, alpha_k, lambda_col, delta_k, tau_k, tau_a, dt) ...
        ReturnFn_Firm(aprime, a, z, w_reg, r, alpha_k, lambda_col, delta_k, tau_k, tau_a, dt);

    jd0 = zeros([n_a.(ht), n_z.(ht)]);
    jd0(1, :, :, :) = 1.0 / prod([n_a.(ht)(2:end), n_z.(ht)]);
    jDist_Init.(ht) = jd0;
end
simoptions.d_grid = d_grid;
simoptions.a_grid = a_grid;

Grids5D = struct('n_d', n_d, 'n_a', n_a, 'n_z', n_z, 'N_j', N_j, 'Names_i', {Names_i}, ...
    'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid, 'pi_z', pi_z, 'ReturnFn', ReturnFn, ...
    'DiscountFactorParamNames', DiscountFactorParamNames, 'AgeWeightsParamNames', {{'mewj'}}, ...
    'PTypeDistParamNames', {{'PTypeWeights'}}, 'vfoptions', vfoptions, 'simoptions', simoptions);
end
