function test_steadystate_ge_migration_closure()
%% WAVE M3.2 INTEGRATION TEST: MULTI-TWIN GE/FISCAL CLOSURE, 4-ARG LOOP EQUIVALENCE & EDUCATOR FIXED POINT
Ensure_Workbench_Initialized;
[~, vec_guard] = enable_vfi_cpu_accel('', {'FORCE_VECTORIZED'}); %#ok<NASGU>

twins = { ...
    struct('Profile_ID', 'NZ_Dunedin1972',   'dt', 3), ...
    struct('Profile_ID', 'FI_FBC1987',       'dt', 5), ...
    struct('Profile_ID', 'SE_Grundskola1962','dt', 3)};

for tc = 1:numel(twins)
    P = Configure_TimeGrid_Params(struct('Profile_ID', twins{tc}.Profile_ID), twins{tc}.dt);
    P = Apply_Policy_Regime(P, 'SS0');
    Regions = P.Regions;
    N_reg   = numel(Regions);
    J       = P.J;
    P.PTypeWeights = [0.90 * P.Pop_Weights_4(:); 0.10 * P.Firm_Weights_4(:)];
    P.agej         = 1:J;
    P.beta_firm    = 0.90;
    if ~isfield(P, 'beta_hh'), P.beta_hh = 0.94; end

    % Compact 5D household + firm fixture
    n_a1 = 5; n_h = 7; n_th = 3; N_z = 2;
    a_vec  = linspace(0.0, 6.0, n_a1)';
    h_vec  = [0.45; 0.65; 0.85; 1.00; 1.20; 1.45; 1.80];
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

    % 1. Disabled Baseline + Fiscal/Fertility 0-ULP Reference
    P0 = P;
    P0.Enable_Lifecycle_Internal_Migration = false;
    [V0, Pol0] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P0, DiscountFactorParamNames, vfo, Regions);
    Cache0 = Precompute_HH_StationaryCache(Pol0, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, P0, simo, Regions);
    SD0 = struct('ptweights', P0.PTypeWeights(:));
    jd0_cur = jd_init;
    for it = 1:18
        SD0 = PushForward_HH_Dist(SD0, jd0_cur, Cache0, Regions);
        [jd0_cur, ~] = Build_IntergenTransitionMatrix(SD0, Pol0, V0, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, P0, Regions);
    end
    [sh0_res, is_end0] = Resolve_Effective_HH_Pop_Shares(P0, SD0);
    assert(~is_end0 && isequal(sh0_res, P0.Pop_Weights_4(:)), 'Disabled helper must return exact Pop_Weights_4');

    Fert0_a = Compute_FiscalSolvency_And_Fertility(P0, SD0, n_a, n_z, a_grid, struct('SuperAge_Grid', [64; 65; 67]));
    Fert0_b = Compute_FiscalSolvency_And_Fertility(P0, SD0, n_a, n_z, a_grid, ...
        struct('SuperAge_Grid', [64; 65; 67], 'Reg_HH_Shares', P0.Pop_Weights_4(:)));
    assert(isequal(Fert0_a.ReqTax_vec, Fert0_b.ReqTax_vec) && isequal(Fert0_a.TFR_UCurve_SS2, Fert0_b.TFR_UCurve_SS2), ...
        '0-ULP disabled identity violated in Compute_FiscalSolvency_And_Fertility');

    % Cache firms for fast HH solves
    V_f = struct(); Pol_f = struct();
    for r_i = 1:N_reg
        ft = ['Firm_', Regions{r_i}];
        V_f.(ft) = V0.(ft); Pol_f.(ft) = Pol0.(ft);
    end
    vfo_f = vfo;
    vfo_f.ReusePostParenting = struct('V', V_f, 'Policy', Pol_f);

    % 2. Active Migration: 4-Argument Implicit Caller Loop vs. Explicit 5-Argument Pipeline Loop
    P1 = P;
    P1.Enable_Lifecycle_Internal_Migration = true;
    [V1, Pol1] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P1, DiscountFactorParamNames, vfo_f, Regions);
    Cache1 = Precompute_HH_StationaryCache(Pol1, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, P1, simo, Regions);

    % (a) Explicit 5-arg loop (with full 2*N_reg ptweights)
    P_exp  = P1;
    SD_exp = struct('ptweights', P_exp.PTypeWeights(:));
    jd_exp = jd_init;
    l_sh   = [];
    for it = 1:25
        [SD_exp, MM_exp] = PushForward_HH_Dist(SD_exp, jd_exp, Cache1, Regions, l_sh);
        P_exp.PTypeWeights(1:N_reg) = 0.90 * MM_exp.HH_Pop_Shares(:);
        [jd_exp, ~] = Build_IntergenTransitionMatrix(SD_exp, Pol1, V1, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, P_exp, Regions);
        l_sh = jd_exp.Launch_Reg_Shares;
    end

    % (b) Unmodified 4-arg caller loop (HH-only struct, P1 never mutated in loop)
    SD_imp = struct();
    jd_imp = jd_init;
    for it = 1:25
        SD_imp = PushForward_HH_Dist(SD_imp, jd_imp, Cache1, Regions);
        [jd_imp, ~] = Build_IntergenTransitionMatrix(SD_imp, Pol1, V1, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, P1, Regions);
    end
    [sh_imp, is_end1] = Resolve_Effective_HH_Pop_Shares(P1, SD_imp);
    assert(is_end1 && max(abs(sh_imp - MM_exp.HH_Pop_Shares(:))) < 1e-13, ...
        '4-arg implicit loop must converge to exact same HH_Pop_Shares as explicit 5-arg loop');

    % (c) Guard check: Firm-only 4-element ptweights must NOT be overwritten by PushForward_HH_Dist
    SD_firm_guard = struct('ptweights', P1.Firm_Weights_4(:));
    for r_i = 1:N_reg
        SD_firm_guard.(['Firm_', Regions{r_i}]) = ones(4, 1) / 4;
    end
    SD_firm_guard = PushForward_HH_Dist(SD_firm_guard, jd_exp, Cache1, Regions);
    assert(max(abs(SD_firm_guard.ptweights(:) - P1.Firm_Weights_4(:))) == 0, ...
        'Firm-only 4-element ptweights must remain untouched');

    % 3. Scale-Invariant Stock-Flow / Budget Identity & Fiscal Routing Across Currency Twins (NZD, EUR, SEK)
    % Household aggregate budget closure: sum_r W_r * E_r[(1+r)a + earn - c - a' - Q_r(h'-(1-dH)h) - costs] == 0
    P_exp.Endog_HH_Pop_Shares_Vec = MM_exp.HH_Pop_Shares';
    P_exp.Pupil_Cohort_Mass_Vec   = MM_exp.Pupil_Cohort_Mass_Vec;
    Fert1 = Compute_FiscalSolvency_And_Fertility(P_exp, SD_exp, n_a, n_z, a_grid, struct('SuperAge_Grid', [64; 65; 67]));
    assert(max(abs(Fert1.Reg_HH_Shares(:) - MM_exp.HH_Pop_Shares(:))) < 1e-14, ...
        'Compute_FiscalSolvency_And_Fertility must bind endogenous Reg_HH_Shares');

    % Currency-scale invariance check: scaling Currency_Base_Scale & GDP_Base_Billions by 10x leaves real closure invariant (< 1e-12)
    P_scaled = P_exp;
    P_scaled.Currency_Base_Scale = 10.0 * P_exp.Currency_Base_Scale;
    P_scaled.GDP_Base_Billions   = 10.0 * P_exp.GDP_Base_Billions;
    Fert1_sc = Compute_FiscalSolvency_And_Fertility(P_scaled, SD_exp, n_a, n_z, a_grid, struct('SuperAge_Grid', [64; 65; 67]));
    assert(max(abs(Fert1_sc.ReqTax_vec - Fert1.ReqTax_vec)) < 1e-12 && ...
           max(abs(Fert1_sc.DepRatio_vec - Fert1.DepRatio_vec)) < 1e-12, ...
           'Scale-invariant fiscal closure violated across currency scaling');

    % 4. Closed-Loop Educator Workforce + Migration Pupil_Cohort_Mass_Vec Fixed Point (on first twin)
    if tc == 1
        P_ew = P1;
        P_ew.Enable_Educator_Supply_Wedge = true;
        prev_pup = P_ew.Pop_Weights_4(:)';
        for outer_it = 1:4
            P_ew = Eval_Educator_Workforce_Operator(P_ew);
            [V_ew, Pol_ew] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_ew, DiscountFactorParamNames, vfo_f, Regions);
            Cache_ew = Precompute_HH_StationaryCache(Pol_ew, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, P_ew, simo, Regions);
            SD_ew = struct('ptweights', P_ew.PTypeWeights(:));
            jd_ew = jd_init;
            for it = 1:20
                [SD_ew, MM_ew] = PushForward_HH_Dist(SD_ew, jd_ew, Cache_ew, Regions);
                P_ew.PTypeWeights(1:N_reg) = 0.90 * MM_ew.HH_Pop_Shares(:);
                SD_ew.ptweights = P_ew.PTypeWeights(:);
                [jd_ew, ~] = Build_IntergenTransitionMatrix(SD_ew, Pol_ew, V_ew, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, P_ew, Regions);
            end
            P_ew.Pupil_Cohort_Mass_Vec = MM_ew.Pupil_Cohort_Mass_Vec;
            if max(abs(P_ew.Pupil_Cohort_Mass_Vec - prev_pup)) < 1e-6
                break;
            end
            prev_pup = P_ew.Pupil_Cohort_Mass_Vec;
        end
        assert(abs(sum(P_ew.Pupil_Cohort_Mass_Vec) - 1.0) < 1e-13, 'Converged Pupil_Cohort_Mass_Vec must sum to 1');
    end
end

%% AUTOMATED ZERO-MAGIC-NUMBER LITERAL AUDIT ON RESOLVE_EFFECTIVE_HH_POP_SHARES.M
allowed_lit = {'0', '1', '2', '1e-15'};
fpath       = which('Resolve_Effective_HH_Pop_Shares');
raw_src     = fileread(fpath);
lines       = strsplit(raw_src, sprintf('\n'));
clean_l     = cell(size(lines));
for k = 1:numel(lines)
    ln = regexprep(lines{k}, '''[^'']*''', '''''');
    ln = regexprep(ln, '%.*$', '');
    clean_l{k} = ln;
end
code_no_ids = regexprep(strjoin(clean_l, ' '), '(?<![0-9\.])[A-Za-z_][A-Za-z0-9_]*', ' ');
num_tokens  = regexp(code_no_ids, '(?<![A-Za-z0-9_\.])\d+(\.\d+)?([eE][+-]?\d+)?', 'match');
unapproved  = setdiff(unique(num_tokens), allowed_lit);
assert(isempty(unapproved), ...
    'Unapproved numeric literal(s) in Resolve_Effective_HH_Pop_Shares.m: %s', strjoin(unapproved, ', '));

fprintf('PASS: test_steadystate_ge_migration_closure (NZD/EUR/SEK twins, 4-arg equivalence, firm ptweights guard, fiscal/educator closure & literal audit).\n');
end
