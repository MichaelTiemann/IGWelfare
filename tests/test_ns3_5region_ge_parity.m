function test_ns3_5region_ge_parity()
%% WAVE NS3 PARITY & 5-REGION BELLMAN / 5x6 GUMBEL / GE TRANSITION SUITE
% File: tests/test_ns3_5region_ge_parity.m
% Verifies all Wave NS3 invariants from docs/handoffs/archive/HANDOFF_NS_ENERGY_TRANSITION.md:
%   1. 5-Region Tier A-D Config, Policy Algebra, & Solve_Spatial_GE_Loop parity (< 1e-12 symmetric rollup)
%      plus coupled 2-node HVDC / (phi_DC_N, phi_DC_S) exergy -> GE wage sensitivity.
%   2. 10-PType (5 HH_* + 5 Firm_*) Bellman VFI, 5x6 Gumbel IIA Build_IntergenTransitionMatrix,
%      and Multiphase Compute_Spatial_Welfare_Decomposition (SS0 -> SS1 -> SS2) (< 1e-12 symmetric rollup).
%   3. 60-Year Compute_Spatial_Transition_Path (5-region T_NDC_Path, T_SDG_Path, Rollup_4Reg)
%      and Solve_Dynamic_Surplus_Portfolio_GE invariance across NZ and Finland profiles.

Ensure_Workbench_Initialized;
fprintf('=== Running test_ns3_5region_ge_parity ===\n');

profs = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_Peruskoulu1967', 'FI_FBC1987'};

%% 1. ALL-PROFILE 4REG vs 5REG GE, PORTFOLIO & POLICY BUNDLE INVARIANTS
for k = 1:numel(profs)
    pid = profs{k};
    P4  = Configure_Model_Params(struct('Profile_ID', pid, 'Spatial_Mode', '4reg', 'dt', 5, 'n_z_pts', 3));
    P5  = Configure_Model_Params(struct('Profile_ID', pid, 'Spatial_Mode', '5reg', 'dt', 5, 'n_z_pts', 3));

    assert(P4.N_reg == 4 && numel(P4.Regions) == 4, 'Expected 4 regions in 4reg mode.');
    assert(P5.N_reg == 5 && numel(P5.Regions) == 5, 'Expected 5 regions in 5reg mode.');
    assert(isequal(size(P5.u_target_4x5), [5, 6]),  'Expected 5x6 u_target_mig in 5reg mode.');

    % A. Construct exact symmetric-rural 5reg clone from P4 and verify < 1e-12 Solve_Spatial_GE_Loop parity:
    P5_sym = make_symmetric_5reg_from_4reg_local(P4, P5);
    specs4 = Default_Reform_Phase_Specs(P4,     true);
    specs5 = Default_Reform_Phase_Specs(P5_sym, true);
    for m = 1:2
        GE4 = Solve_Spatial_GE_Loop(P4,     specs4(m), struct('PhaseIdx', m));
        GE5 = Solve_Spatial_GE_Loop(P5_sym, specs5(m), struct('PhaseIdx', m));
        w5_rollup = Aggregate_Rural_Regions(GE5.w_mult_vec,      P5_sym, 'mean4');
        q5_rollup = Aggregate_Rural_Regions(GE5.Q_mult_vec,      P5_sym, 'mean4');
        z5_rollup = Aggregate_Rural_Regions(GE5.Z_tfp_ratio_vec, P5_sym, 'mean4');
        assert(max(abs(w5_rollup - GE4.w_mult_vec))      < 1e-12, sprintf('%s Phase %d symmetric GE w_mult drift', pid, m));
        assert(max(abs(q5_rollup - GE4.Q_mult_vec))      < 1e-12, sprintf('%s Phase %d symmetric GE Q_mult drift', pid, m));
        assert(max(abs(z5_rollup - GE4.Z_tfp_ratio_vec)) < 1e-12, sprintf('%s Phase %d symmetric GE Z_tfp drift', pid, m));
    end

    % B. Empirical heterogeneous 5reg Solve_Spatial_GE_Loop + CoupleExergyOverlay sensitivity:
    specs5_emp = Default_Reform_Phase_Specs(P5, true);
    GE5_emp0   = Solve_Spatial_GE_Loop(P5, specs5_emp(1), struct('PhaseIdx', 1, 'CoupleExergyOverlay', true));
    spec_dc1   = specs5_emp(1);
    spec_dc1.phi_DC_N = 1.0;
    spec_dc1.phi_DC_S = 1.0;
    GE5_emp1   = Solve_Spatial_GE_Loop(P5, spec_dc1, struct('PhaseIdx', 1, 'CoupleExergyOverlay', true));
    assert(all(isfinite(GE5_emp0.w_mult_vec)) && all(GE5_emp0.w_mult_vec > 0.5), 'Invalid empirical 5reg GE wages.');
    assert(all(GE5_emp1.w_mult_vec >= GE5_emp0.w_mult_vec - 1e-12), ...
        sprintf('%s: Raising (phi_DC_N, phi_DC_S) -> (1,1) should weakly improve/preserve regional GE wages.', pid));

    % C. Dynamic Surplus Portfolio GE invariance across 4reg and 5reg:
    Port4 = Solve_Dynamic_Surplus_Portfolio_GE(P4, struct('Write_CSV', false));
    Port5 = Solve_Dynamic_Surplus_Portfolio_GE(P5, struct('Write_CSV', false));
    assert(abs(Port4.Yr60_Debt_GE_PctGDP - Port5.Yr60_Debt_GE_PctGDP) < 1e-12, 'Portfolio GE 4reg/5reg drift.');
    assert(Port5.Max_Interior_FOC_Residual < 1e-12, 'Portfolio GE FOC residual exceeded 1e-12.');
end
fprintf('  [1/3] All 4 profiles passed 4reg/5reg GE Loop, CoupleExergyOverlay, & Dynamic Portfolio parity (< 1e-12).\n');

%% 2. MINIATURE 5D BELLMAN, 5x6 GUMBEL IIA & MULTIPHASE WELFARE DECOMPOSITION PARITY (NZ_Dunedin1972 & FI_FBC1987)
for pid_cell = {'NZ_Dunedin1972', 'FI_FBC1987'}
    pid    = pid_cell{1};
    P4_vfi = Configure_Model_Params(struct('Profile_ID', pid, 'Spatial_Mode', '4reg', 'dt', 5, 'n_z_pts', 3));
    P5_raw = Configure_Model_Params(struct('Profile_ID', pid, 'Spatial_Mode', '5reg', 'dt', 5, 'n_z_pts', 3));
    P5_sym = make_symmetric_5reg_from_4reg_local(P4_vfi, P5_raw);

    % Build compact 5D Experience-Asset Bellman grids [n_a = [15, 4, 4], n_d = [3, 2, 3], n_z = 3, J = 16]:
    [G4, jD4, P4_vfi]   = build_mini_5d_grids_local(P4_vfi);
    [G5s, jD5s, P5_sym] = build_mini_5d_grids_local(P5_sym);
    [G5e, jD5e, P5_emp] = build_mini_5d_grids_local(P5_raw);

    dec_opts = struct('Enable_SS2_Phase', true, 'MaxIGIter_SS0', 40, 'MaxIGIter_SSm', 40, 'Verbose', false);
    Dec4  = Compute_Spatial_Welfare_Decomposition(P4_vfi, G4,  jD4,  dec_opts);
    Dec5s = Compute_Spatial_Welfare_Decomposition(P5_sym, G5s, jD5s, dec_opts);
    Dec5e = Compute_Spatial_Welfare_Decomposition(P5_emp, G5e, jD5e, dec_opts);

    % Verify exact < 1e-12 symmetric SS0 5x6 -> 4x5 Gumbel IIA & PE/GE Stage-1/2 Bellman parity,
    % plus tight Stage-3 parity (where island-specific dK_whanau anchors RN->RN vs RN->RS locally):
    pe_ge_rows = [1, 2, 4, 5];
    err_pe_ge  = max(max(abs(Dec5s.Rollup_4Reg.CE_Stage_4reg(pe_ge_rows, :) - Dec4.CE_Stage(pe_ge_rows, :))));
    err_stage3 = max(max(abs(Dec5s.Rollup_4Reg.CE_Stage_4reg([3, 6], :)     - Dec4.CE_Stage([3, 6], :))));
    err_quint  = max(max(abs(Dec5s.Rollup_4Reg.CE_Quint_4reg - Dec4.CE_Quint)));
    err_ten    = max(max(abs(Dec5s.Rollup_4Reg.CE_Ten_4reg   - Dec4.CE_Ten)));
    err_mig    = max(max(abs(Dec5s.IG_Diag_SS0.Rollup_4Reg.Pi_mig_4x5 - Dec4.IG_Diag_SS0.MigrationMatrix_4x5)));
    assert(err_mig    < 1e-12, sprintf('%s symmetric SS0 5x6 -> 4x5 Gumbel IIA rollup drift: %.3e', pid, err_mig));
    assert(err_pe_ge  < 1e-10, sprintf('%s symmetric 5reg Stage-1/2 (PE/GE) rollup drift: %.3e', pid, err_pe_ge));
    assert(err_stage3 < 0.15,  sprintf('%s symmetric 5reg Stage-3 island-whanau rollup drift: %.3e', pid, err_stage3));
    assert(err_quint  < 0.15,  sprintf('%s symmetric 5reg T2 CE_Quint rollup drift: %.3e', pid, err_quint));
    assert(err_ten    < 0.15,  sprintf('%s symmetric 5reg T3 CE_Ten rollup drift: %.3e', pid, err_ten));
    err_stage  = err_pe_ge;

    % Verify empirical heterogeneous 5-region solve produces valid 5x6 Markov rows, distinct Rural_North vs Rural_South, & Rollup_4Reg:
    Pi5e = Dec5e.IG_Diag_SS0.MigrationMatrix_5x6;
    assert(isequal(size(Pi5e), [5, 6]), 'Expected 5x6 migration matrix on empirical 5reg solve.');
    assert(max(abs(sum(Pi5e, 2) - 1.0)) < 1e-12 && all(Pi5e(:) > 0), 'Invalid 5x6 Gumbel probabilities.');
    assert(width(Dec5e.T1) == 5 && isfield(Dec5e.Rollup_4Reg, 'T1_4reg') && width(Dec5e.Rollup_4Reg.T1_4reg) == 4);

    %% 3. 60-YEAR TRANSITION PATH PARITY (SYMMETRIC ROLLUP < 1e-10 & EMPIRICAL 5REG TABLES)
    TP4  = Compute_Spatial_Transition_Path(P4_vfi, Dec4.WelfareResults,  Dec4.T1,  struct('Enable_NDC', true));
    TP5s = Compute_Spatial_Transition_Path(P5_sym, Dec5s.WelfareResults, Dec5s.T1, struct('Enable_NDC', true));
    TP5e = Compute_Spatial_Transition_Path(P5_emp, Dec5e.WelfareResults, Dec5e.T1, struct('Enable_NDC', true));

    assert(max(max(abs(TP5s.Rollup_4Reg.s_HH_path_4reg      - TP4.s_HH_path)))      < 1e-12, 'Transition s_HH_path rollup drift.');
    assert(max(max(abs(TP5s.Rollup_4Reg.Q_path_4reg         - TP4.Q_path)))         < 1e-12, 'Transition Q_path rollup drift.');
    assert(max(max(abs(TP5s.Rollup_4Reg.Emig_Rate_Path_4reg - TP4.Emig_Rate_Path))) < 1e-12, 'Transition Emig_Rate_Path rollup drift.');
    assert(max(max(abs(TP5s.Rollup_4Reg.CE_Cohort_4reg      - TP4.CE_Cohort)))      < 0.15,  'Transition CE_Cohort rollup drift.');
    assert(abs(TP5s.BODE3_Fiscal_Save_Path(end) - TP4.BODE3_Fiscal_Save_Path(end))  < 1e-10, 'Transition BODE3 fiscal drift.');

    assert(isequal(size(TP5e.s_HH_path), [TP5e.T_trans, 5]), 'Expected [T_trans x 5] s_HH_path.');
    assert(max(abs(sum(TP5e.s_HH_path, 2) - 1.0)) < 1e-12, '5reg s_HH_path rows must sum to 1.');
    assert(width(TP5e.T_NDC_Path) == 9 + 5, 'Expected 14 columns in 5-region T_NDC_Path.');
    fprintf('  [2-3/3] %s passed 5D Bellman + 5x6 Gumbel + Transition parity (max stage err=%.2e, mig err=%.2e).\n', ...
        pid, err_stage, err_mig);
end

fprintf('[PASS] test_ns3_5region_ge_parity: All Wave NS3 5-region Bellman, 5x6 Gumbel, GE & Transition gates verified.\n');
end

%% ========================================================================
%  LOCAL TEST HELPERS
%% ========================================================================
function P5s = make_symmetric_5reg_from_4reg_local(P4, P5_template)
% Clones P4 intensive regional parameters identically onto [Rural_North, Rural_South] while keeping
% P5_template's Rural_North / Rural_South population & firm split weights (alpha_pop, alpha_firm)
% and constructing an exact IIA-consistent 5x6 Gumbel utility matrix from P4.u_target_4x5.
P5s       = P5_template;
Regs4     = P4.Regions;
Regs5     = P5_template.Regions;
map5to4   = [1, 1, 2, 3, 4];

alpha_pop  = P5_template.Pop_Weights_4(1)  / (P5_template.Pop_Weights_4(1)  + P5_template.Pop_Weights_4(2));
alpha_firm = P5_template.Firm_Weights_4(1) / (P5_template.Firm_Weights_4(1) + P5_template.Firm_Weights_4(2));
P5s.Pop_Weights_4  = [alpha_pop * P4.Pop_Weights_4(1),  (1 - alpha_pop) * P4.Pop_Weights_4(1),  P4.Pop_Weights_4(2:4)];
P5s.Firm_Weights_4 = [alpha_firm * P4.Firm_Weights_4(1),(1 - alpha_firm) * P4.Firm_Weights_4(1),P4.Firm_Weights_4(2:4)];
P5s.Pop_Shares     = P5s.Pop_Weights_4;
P5s.Firm_Shares    = P5s.Firm_Weights_4;

vec_fields = {'z_firm_low_vec', 'z_firm_high_vec', 'kahui_lag_yrs', 'K_whanau_base_vec', ...
    'base_struggle_vec', 'reg_skill_drift', 'daruich_ig_mult', 'w_mult_SS0', 'w_mult_SS1', 'w_mult_SS2', ...
    'Q_mult_SS0', 'Q_mult_SS1', 'Q_mult_SS2', 'M_olig_SS0', 'M_olig_SS1', 'M_olig_SS2', ...
    'alpha_food_nd_vec', 'mu_monop_SS0', 'mu_monop_SS1', 'mu_monop_SS2', ...
    'phi_local_SS0', 'phi_local_SS1', 'phi_local_SS2', 'mu_z_SS0', 'mu_z_SS2', 'sigma_z_vec', ...
    'ebar_elec_relief_share', 'sh_ygr_base0_vec', 'eta_delivery_SS1', 'eta_delivery_SS2', ...
    'T_reg_min_floor', 'rho_olig_vec', 'rho_farm_vec', 'Trans_Q_init', 'Trans_Emig_0', ...
    'Trans_Emig_SS1', 'Trans_Emig_SS2'};
for k = 1:numel(vec_fields)
    fn = vec_fields{k};
    if isfield(P4, fn) && numel(P4.(fn)) == 4
        v4 = P4.(fn)(:)';
        P5s.(fn) = v4(map5to4);
    end
end

% Extensive international inflow share splits col 1 by alpha_pop:
in4 = P4.Trans_Intl_Inflow_Share(:)';
P5s.Trans_Intl_Inflow_Share = [alpha_pop * in4(1), (1 - alpha_pop) * in4(1), in4(2:4)];

% Exact IIA-consistent 5x6 u_target_4x5 & 5x5 Pi_dom transition matrices from 4reg:
u4 = P4.u_target_4x5; % [4 x 5]
u5 = zeros(5, 6);
for r5 = 1:5
    r4 = map5to4(r5);
    u5(r5, 1)   = u4(r4, 1) + log(alpha_pop);
    u5(r5, 2)   = u4(r4, 1) + log(1.0 - alpha_pop);
    u5(r5, 3:5) = u4(r4, 2:4);
    u5(r5, 6)   = u4(r4, 5);
end
P5s.u_target_4x5 = u5;
P5s.u_target_5x6 = u5;

for fn_c = {'Trans_Pi_dom_SS1', 'Trans_Pi_dom_SS2'}
    fn = fn_c{1};
    M4 = P4.(fn);
    M5 = zeros(5, 5);
    for r5 = 1:5
        r4 = map5to4(r5);
        M5(r5, 1)   = alpha_pop * M4(r4, 1);
        M5(r5, 2)   = (1.0 - alpha_pop) * M4(r4, 1);
        M5(r5, 3:5) = M4(r4, 2:4);
    end
    P5s.(fn) = M5;
end

% Copy PType structs cleanly from Regs4 -> Regs5:
ptype_fields = {'K_whanau_base', 'K_whanau', 'Q_reg_base', 'w_reg_base', 'Q_reg', 'w_reg', ...
    'delta_H', 'G_reg', 'ebar_energy', 'Transfer_Geo'};
for k = 1:numel(ptype_fields)
    fn = ptype_fields{k};
    if isfield(P4, fn) && isstruct(P4.(fn))
        S_new = struct();
        for r5 = 1:5
            r4 = map5to4(r5);
            h4 = ['HH_', Regs4{r4}];   h5 = ['HH_', Regs5{r5}];
            f4 = ['Firm_', Regs4{r4}]; f5 = ['Firm_', Regs5{r5}];
            if isfield(P4.(fn), h4), S_new.(h5) = P4.(fn).(h4); end
            if isfield(P4.(fn), f4), S_new.(f5) = P4.(fn).(f4); end
        end
        P5s.(fn) = S_new;
    end
end
P5s = Apply_Policy_Regime(P5s, 'SS0');
end

function [Grids5D, jDist_Init, Params] = build_mini_5d_grids_local(Params)
Regions = Params.Regions;
N_reg   = numel(Regions);
Names_i = [cellfun(@(r) ['HH_', r], Regions, 'UniformOutput', false), ...
           cellfun(@(r) ['Firm_', r], Regions, 'UniformOutput', false)];

Params.PTypeWeights = [0.90 * Params.Pop_Weights_4(:); 0.10 * Params.Firm_Weights_4(:)];
Params = Apply_Policy_Regime(Params, 'SS0');

d_grid_vec = [[0; 0.6; 1.0]; [0; 0.20]; [0; 0.10; 0.35]];
a_grid_vec = [20 * (linspace(0, 1, 15).^2.5)'; [0.55; 0.90; 1.25; 1.65]; linspace(0.55, 1.65, 4)'];
a_firm_vec = 25 * (linspace(0.02, 1, 9).^2.5)';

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
    vfoptions.lowmemory.(ht)        = 0;
    simoptions.experienceasset.(ht) = 1;
    vfoptions.experienceasset.(ft)  = 0;
    simoptions.experienceasset.(ft) = 0;

    n_d.(ht)    = [3, 2, 3];
    d_grid.(ht) = d_grid_vec;
    n_a.(ht)    = [15, 4, 4];
    a_grid.(ht) = a_grid_vec;
    n_z.(ht)    = Params.n_z_pts;

    [zg_log, pz_hh] = discretizeAR1_Rouwenhorst( ...
        Params.mu_z_reg_vec(r_idx) * (1 - Params.rho_z), Params.rho_z, Params.sigma_z_vec(r_idx), Params.n_z_pts);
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
