function test_forward_dist_migration_mixing()
%% WAVE M3.1 UNIT TEST: SPARSE FORWARD SEAM MIXING, LAUNCH MASS FLOW & PUPIL COHORT COUPLING
Ensure_Workbench_Initialized;

for cfg_case = 1:3
    if cfg_case == 1
        P_in = struct('Profile_ID', 'NZ_Dunedin1972', 'Spatial_Mode', '4reg');
        dt_c = 3;
    elseif cfg_case == 2
        P_in = struct('Profile_ID', 'FI_FBC1987', 'Spatial_Mode', '4reg');
        dt_c = 5;
    else
        P_in = struct('Profile_ID', 'SE_Grundskola1962', 'Spatial_Mode', '5reg');
        dt_c = 3;
    end

    P = Configure_TimeGrid_Params(P_in, dt_c);
    P = Apply_Policy_Regime(P, '');
    Regions = P.Regions;
    N_reg   = numel(Regions);
    J       = P.J;
    P.PTypeWeights = [0.90 * P.Pop_Weights_4(:); 0.10 * P.Firm_Weights_4(:)];
    P.agej = 1:J;

    n_a1 = 7; n_h = 3; n_th = 3; N_z = 2;
    a_vec  = linspace(0.0, 5.0, n_a1)';
    h_vec  = [0.45; 0.95; 1.60];
    th_vec = [0.70; 1.00; 1.35];
    l_vec  = [0.0; 0.8];
    ih_vec = [0.0; 0.2];
    ic_vec = [0.0; 0.4];
    z_vec  = [0.85; 1.15];
    pi_z_m = [0.85, 0.15; 0.15, 0.85];
    k_vec  = linspace(0.5, 2.5, 4)';

    n_d = struct(); n_a = struct(); n_z = struct(); N_j = struct();
    d_grid = struct(); a_grid = struct(); z_grid = struct(); pi_z = struct();
    ReturnFn = struct(); DiscountFactorParamNames = struct();
    vfo = struct(); vfo.ReturnFn_2d = struct(); simo = struct();
    P.beta_firm = 0.90;
    if ~isfield(P, 'beta_hh'), P.beta_hh = 0.94; end

    apFn = @(ic, theta_c, dt) min(1.35, max(0.70, theta_c + 0.04 * ic * dt));
    ret_hh_5d = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, w_reg, r, Q_reg, p_super, agej, Jr, dt) ...
        log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.10 .* ic + 0.0 .* theta_c + 0.0 .* z)) ...
        + 0.25 .* log(max(0.1, h)) + 0.20 .* log(max(0.5, theta_c)) - 0.35 .* (l .^ 2) ...
        + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.10 .* ic + 0.0 .* theta_c + 0.0 .* z) > 1e-6));
    ret_hh_2d = @(l, Ih, ic, aprime, hprime, a, h, z, w_reg, r, Q_reg, p_super, agej, Jr, dt) ...
        log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.10 .* ic + 0.0 .* z)) ...
        + 0.25 .* log(max(0.1, h)) - 0.35 .* (l .^ 2) ...
        + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.10 .* ic + 0.0 .* z) > 1e-6));
    ret_firm  = @(aprime, a, z, w_reg, r) ...
        (z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) ...
        + log(double((z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) > 1e-6));

    jd_init = struct();
    for r_i = 1:N_reg
        ht = ['HH_',   Regions{r_i}];
        ft = ['Firm_', Regions{r_i}];
        n_d.(ft) = 0; n_a.(ft) = 4; n_z.(ft) = N_z; N_j.(ft) = Inf;
        d_grid.(ft) = []; a_grid.(ft) = k_vec; z_grid.(ft) = z_vec; pi_z.(ft) = pi_z_m;
        ReturnFn.(ft) = ret_firm; DiscountFactorParamNames.(ft) = {'beta_firm'};
        vfo.experienceasset.(ft) = 0; simo.experienceasset.(ft) = 0;

        n_d.(ht) = [2, 2, 2]; n_a.(ht) = [n_a1, n_h, n_th]; n_z.(ht) = N_z; N_j.(ht) = J;
        d_grid.(ht) = [l_vec; ih_vec; ic_vec]; a_grid.(ht) = [a_vec; h_vec; th_vec];
        z_grid.(ht) = z_vec; pi_z.(ht) = pi_z_m;
        ReturnFn.(ht) = ret_hh_5d; vfo.ReturnFn_2d.(ht) = ret_hh_2d;
        DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
        vfo.experienceasset.(ht) = 1; vfo.aprimeFn.(ht) = apFn;
        simo.experienceasset.(ht) = 1; simo.aprimeFn.(ht) = apFn;

        jd0 = zeros(n_a1, n_h, n_th, N_z);
        jd0(1, :, :, :) = 1.0 / (n_h * n_th * N_z);
        jd_init.(ht) = jd0;
    end

    % A. Disabled Baseline
    P0 = P;
    P0.Enable_Lifecycle_Internal_Migration = false;
    [V0, Pol0] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P0, DiscountFactorParamNames, vfo, Regions);
    Cache0 = Precompute_HH_StationaryCache(Pol0, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, P0, simo, Regions);
    assert(~Cache0.Mig_Enabled);

    V_firms = struct(); Pol_firms = struct();
    for r_i = 1:N_reg
        ft = ['Firm_', Regions{r_i}];
        V_firms.(ft) = V0.(ft); Pol_firms.(ft) = Pol0.(ft);
    end
    vfo_f = vfo;
    vfo_f.ReusePostParenting = struct('V', V_firms, 'Policy', Pol_firms);

    SD0 = struct('ptweights', P0.PTypeWeights(:));
    jd0_cur = jd_init;
    for it = 1:15
        SD0 = PushForward_HH_Dist(SD0, jd0_cur, Cache0, Regions);
        [jd0_cur, Diag0] = Build_IntergenTransitionMatrix(SD0, Pol0, V0, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, P0, Regions);
    end
    assert(~isfield(Diag0, 'Launch_Reg_Shares'), 'Disabled Build_IG must not attach Launch_Reg_Shares');

    % B. Zero-Mobility Limit
    if cfg_case == 1
        P_inf = P;
        P_inf.Enable_Lifecycle_Internal_Migration = true;
        P_inf.Enable_Launch_Domestic_Mass_Flow    = false;
        off_r = ~eye(N_reg);
        for s_i = 1:numel(P_inf.Mig_Seam_Order)
            K_s = P_inf.Mig_Pecuniary_Move_Cost_Reg_3D(:, :, s_i);
            D_s = P_inf.Mig_Disruption_Utility_Reg_3D(:, :, s_i);
            K_s(off_r) = 1e6; D_s(off_r) = 1e6;
            P_inf.Mig_Pecuniary_Move_Cost_Reg_3D(:, :, s_i) = K_s;
            P_inf.Mig_Disruption_Utility_Reg_3D(:, :, s_i)  = D_s;
        end
        [V_inf, Pol_inf] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_inf, DiscountFactorParamNames, vfo_f, Regions);
        Cache_inf = Precompute_HH_StationaryCache(Pol_inf, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, P_inf, simo, Regions);
        SD_inf = struct('ptweights', P_inf.PTypeWeights(:));
        jd_inf = jd_init;
        launch_sh = [];
        for it = 1:15
            [SD_inf, MM_inf] = PushForward_HH_Dist(SD_inf, jd_inf, Cache_inf, Regions, launch_sh);
            P_inf.PTypeWeights(1:N_reg) = 0.90 * MM_inf.HH_Pop_Shares;
            [jd_inf, Diag_inf] = Build_IntergenTransitionMatrix(SD_inf, Pol_inf, V_inf, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, P_inf, Regions);
            launch_sh = Diag_inf.Launch_Reg_Shares;
        end
        assert(max(abs(MM_inf.HH_Pop_Shares(:) - P0.Pop_Weights_4(:))) < 1e-13, 'Zero-mobility HH_Pop_Shares drift');
        for r_i = 1:N_reg
            ht = ['HH_', Regions{r_i}];
            assert(max(abs(SD_inf.(ht)(:) - SD0.(ht)(:))) < 1e-13, 'Zero-mobility StationaryDist drift');
            assert(max(abs(jd_inf.(ht)(:) - jd0_cur.(ht)(:))) < 1e-13, 'Zero-mobility jequaloneDist drift');
        end
    end

    % C. Full Active Seams (+EmptyNest on case 1)
    P_act = P;
    P_act.Enable_Lifecycle_Internal_Migration = true;
    P_act.Enable_Launch_Domestic_Mass_Flow    = true;
    if cfg_case == 1
        P_act.Enable_MigSeam_EmptyNest = true;
    end
    [V_act, Pol_act] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_act, DiscountFactorParamNames, vfo_f, Regions);
    Cache_act = Precompute_HH_StationaryCache(Pol_act, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, P_act, simo, Regions);

    SD_act = struct('ptweights', P_act.PTypeWeights(:));
    jd_act = jd_init;
    launch_sh = [];
    for it = 1:20
        [SD_act, MM_act] = PushForward_HH_Dist(SD_act, jd_act, Cache_act, Regions, launch_sh);
        P_act.PTypeWeights(1:N_reg) = 0.90 * MM_act.HH_Pop_Shares;
        [jd_act, Diag_act] = Build_IntergenTransitionMatrix(SD_act, Pol_act, V_act, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, P_act, Regions);
        launch_sh = Diag_act.Launch_Reg_Shares;
    end

    assert(max(abs(sum(MM_act.Age_Reg_Shares, 1) - 1.0)) < 1e-13, 'Age cohort mass conservation violated');
    assert(abs(sum(MM_act.Joint_Age_Reg_Mass(:)) - 1.0) < 1e-13, 'Total joint mass conservation violated');
    assert(abs(sum(MM_act.HH_Pop_Shares) - 1.0) < 1e-13, 'HH_Pop_Shares must sum to 1');
    assert(abs(sum(SD_act.ptweights(1:N_reg)) - 0.90) < 1e-14, 'Household sector ptweights total must stay 0.90');

    for fn_s = fieldnames(MM_act.Seam_Flow_Matrices)'
        F_c = MM_act.Seam_Flow_Matrices.(fn_s{1}).Cohort_Flow_Reg;
        assert(abs(sum(F_c(:)) - 1.0) < 1e-13, 'Seam cohort flow matrix must conserve mass to < 1e-13');
    end

    [A_g, H_g, TH_g, Z_g, J_g] = ndgrid(a_vec, h_vec, th_vec, z_vec, 1:J);
    agg_ptype = 0.0;
    agg_joint = 0.0;
    for r_i = 1:N_reg
        ht = ['HH_', Regions{r_i}];
        D_r = SD_act.(ht);
        assert(abs(sum(D_r(:)) - 1.0) < 1e-13, 'Unit-mass PType StationaryDist contract violated');
        f_obs = (r_i * 0.3) + A_g + P_act.Q_reg.(ht) * H_g + 0.2 * TH_g .* Z_g + 0.05 * J_g;
        agg_ptype = agg_ptype + MM_act.HH_Pop_Shares(r_i) * sum(D_r(:) .* f_obs(:));
        M_r_age   = sum(reshape(D_r, [], J), 1) * MM_act.HH_Pop_Shares(r_i);
        assert(max(abs(M_r_age - MM_act.Joint_Age_Reg_Mass(r_i, :))) < 1e-14, 'Joint age-region mass recovery mismatch');
        agg_joint = agg_joint + sum((MM_act.HH_Pop_Shares(r_i) * D_r(:)) .* f_obs(:));
    end
    assert(abs(agg_ptype - agg_joint) < 1e-14, 'PType aggregation identity mismatch');

    P_edu = P_act;
    P_edu.Pupil_Cohort_Mass_Vec        = MM_act.Pupil_Cohort_Mass_Vec;
    P_edu.Enable_Educator_Supply_Wedge = true;
    [~, EduOut] = Eval_Educator_Workforce_Operator(P_edu);
    pop_base_w  = P_edu.Pop_Weights_4(:) / sum(P_edu.Pop_Weights_4(:));
    assert(max(abs(EduOut.Pupil_Cohort_Mass_Vec(:) - MM_act.Pupil_Cohort_Mass_Vec(:))) < 1e-14);
    assert(abs(sum(pop_base_w .* EduOut.Pupil_Crowding_Ratio_Vec) - 1.0) < 1e-13);
end

allowed_lit = {'0', '0.0', '1', '1.0', '2', '3', '4', '5', '1e-12', '1e-15'};
for fn_chk = {'Precompute_HH_StationaryCache', 'PushForward_HH_Dist'}
    fpath   = which(fn_chk{1});
    raw_src = fileread(fpath);
    lines   = strsplit(raw_src, sprintf('\n'));
    clean_l = cell(size(lines));
    for k = 1:numel(lines)
        ln = regexprep(lines{k}, '''[^'']*''', '''''');
        ln = regexprep(ln, '%.*$', '');
        clean_l{k} = ln;
    end
    code_no_ids = regexprep(strjoin(clean_l, ' '), '(?<![0-9\.])[A-Za-z_][A-Za-z0-9_]*', ' ');
    num_tokens  = regexp(code_no_ids, '(?<![A-Za-z0-9_\.])\d+(\.\d+)?([eE][+-]?\d+)?', 'match');
    unapproved  = setdiff(unique(num_tokens), allowed_lit);
    assert(isempty(unapproved), ...
        'Unapproved numeric literal(s) in %s.m: %s', fn_chk{1}, strjoin(unapproved, ', '));
end

fprintf('PASS: test_forward_dist_migration_mixing.\n');
end
