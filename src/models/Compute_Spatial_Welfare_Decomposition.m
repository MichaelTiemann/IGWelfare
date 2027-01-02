function DecompOut = Compute_Spatial_Welfare_Decomposition(Params, Grids5D, jDist_Init, Opts)
%% PURE MATHEMATICAL CONTRACT: MULTIPHASE SPATIAL WELFARE DECOMPOSITION (SS0 -> SS1 -> ... -> SSm)
% File: src/models/Compute_Spatial_Welfare_Decomposition.m
% Dynamically solves M >= 1 reform phases relative to Baseline SS0 on the canonical 5D grid:
%   - Stage 1: Short-Run PE (policy levers of Phase m, prior prices & jDist)
%   - Stage 2: Long-Run GE with Exogenous Skills (price shifts of Phase m, prior jDist)
%   - Stage 3: Long-Run GE with Endogenous 4x5 Intergenerational Matrix (jDist_SSm)
% Assembles T1, T2, T3, WelfareResults, and Phases (via pure Build_Phase_Registry(..., PhaseSnap))
% with zero evalin, zero assignin, zero figure creation, and zero disk I/O.

if nargin < 4 || isempty(Opts)
    Opts = struct();
end

if ~isfield(Params, 'dt') || ~isfield(Params, 'DataSpec_Digest')
    Params = Configure_Model_Params(Params);
end

if isfield(Opts, 'Regions') && ~isempty(Opts.Regions)
    Regions = Opts.Regions;
else
    Regions = Params.Regions;
end
N_reg    = length(Regions);
ref_hh_0 = ['HH_', Regions{1}];

verbose_log = ~isfield(Opts, 'Verbose') || logical(Opts.Verbose);
n_ig0_iters = 6;
n_igm_iters = 12;
if isfield(Opts, 'MaxIGIter_SS0') && ~isempty(Opts.MaxIGIter_SS0), n_ig0_iters = Opts.MaxIGIter_SS0; end
if isfield(Opts, 'MaxIGIter_SSm') && ~isempty(Opts.MaxIGIter_SSm), n_igm_iters = Opts.MaxIGIter_SSm; end

n_d                      = Grids5D.n_d;
n_a                      = Grids5D.n_a;
n_z                      = Grids5D.n_z;
N_j                      = Grids5D.N_j;
Names_i                  = Grids5D.Names_i;
d_grid                   = Grids5D.d_grid;
a_grid                   = Grids5D.a_grid;
z_grid                   = Grids5D.z_grid;
pi_z                     = Grids5D.pi_z;
ReturnFn                 = Grids5D.ReturnFn;
DiscountFactorParamNames = Grids5D.DiscountFactorParamNames;
AgeWeightsParamNames     = Grids5D.AgeWeightsParamNames;
PTypeDistParamNames      = Grids5D.PTypeDistParamNames;
vfoptions                = Grids5D.vfoptions;
simoptions               = Grids5D.simoptions;

%% 1. SOLVE OR REUSE CANONICAL 5D BASELINE ANCHOR (SS0) ON IDENTICAL RETURN FUNCTION
Params_SS0_Solve       = Params;
Params_SS0_Solve.G_ece = Params_SS0_Solve.G_ece_stage1;
Backend = Resolve_Compute_Backend();
if ~isfield(vfoptions, 'parallel') || isempty(vfoptions.parallel)
    if Backend.UseGPU
        vfoptions.parallel = 2;
    end
end

if isfield(Opts, 'Precomputed_SS0') && isstruct(Opts.Precomputed_SS0) && isfield(Opts.Precomputed_SS0, 'V')
    V_SS0              = Opts.Precomputed_SS0.V;
    Policy_SS0         = Opts.Precomputed_SS0.Policy;
    StatDist_SS0       = Opts.Precomputed_SS0.StatDist;
    jDist_SS0          = Opts.Precomputed_SS0.jDist;
    IG_Diag_SS0_solved = Opts.Precomputed_SS0.IG_Diag;
    if verbose_log
        fprintf('  [DIAG Step6] Reusing precomputed Step 1 5D SS0 baseline (n_a=%s)\n', mat2str(n_a.(ref_hh_0)));
    end
else
    gender_decomp_on = isfield(Params_SS0_Solve, 'Enable_Gender_PType') && logical(Params_SS0_Solve.Enable_Gender_PType);
    pc_ge_mode_on    = gender_decomp_on || (isfield(Opts, 'Enable_PredictorCorrector_GE') && logical(Opts.Enable_PredictorCorrector_GE));
    skip_s1_pred     = (~gender_decomp_on) || (isfield(Opts, 'SkipStage1Predictor') && logical(Opts.SkipStage1Predictor));
    t_w0 = tic;
    if pc_ge_mode_on
        [Params_SS0_Solve, V_SS0, Policy_SS0, StatDist_SS0, jDist_SS0, IG_Diag_SS0_solved, ig0_it, ig0_resid] = ...
            solve_ss0_gender_two_stage(Params_SS0_Solve, n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ...
                ReturnFn, DiscountFactorParamNames, vfoptions, simoptions, Regions, jDist_Init, n_ig0_iters, skip_s1_pred);
    else
        [V_SS0, Policy_SS0] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ...
            ReturnFn, Params_SS0_Solve, DiscountFactorParamNames, vfoptions, Regions);
        if verbose_log
            fprintf('  [DIAG Step6] SS0 VFI (n_a=%s): %.2fs\n', mat2str(n_a.(ref_hh_0)), toc(t_w0));
        end

        t_w0       = tic;
        HH_Cache_0 = Precompute_HH_StationaryCache(Policy_SS0, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, Params_SS0_Solve, simoptions, Regions);
        jDist_SS0  = jDist_Init;
        StatDist_SS0 = struct();
        ig0_resid  = Inf;
        for ig0_it = 1:n_ig0_iters
            StatDist_SS0 = PushForward_HH_Dist(StatDist_SS0, jDist_SS0, HH_Cache_0, Regions);
            [jDist_SS0_new, IG_Diag_SS0_solved] = Build_IntergenTransitionMatrix(StatDist_SS0, Policy_SS0, V_SS0, ...
                n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, Params_SS0_Solve, Regions);
            ig0_resid = max(cellfun(@(r) max(abs(jDist_SS0_new.(['HH_', r])(:) - jDist_SS0.(['HH_', r])(:))), Regions));
            jDist_SS0 = jDist_SS0_new;
            if ig0_resid < 1e-5
                break;
            end
        end
    end
    if verbose_log
        fprintf('  [DIAG Step6] SS0 IG Loop (%d iters): %.2fs\n', ig0_it, toc(t_w0));
    end
    if ~(ig0_resid < 1e-5) && n_ig0_iters >= 6
        IGW_Log('IGW:NoConvergence', 'Compute_Spatial_Welfare_Decomposition SS0 intergenerational fixed point: %d iterations, residual %.3g', ...
            ig0_it, double(gather(ig0_resid)));
    end
end
pc_ge_active = (isfield(Params, 'Enable_Gender_PType') && logical(Params.Enable_Gender_PType)) || ...
               (isfield(Opts, 'Enable_PredictorCorrector_GE') && logical(Opts.Enable_PredictorCorrector_GE));
if pc_ge_active
    Params_SS0 = Params_SS0_Solve;
else
    Params_SS0 = Params;
end
Agg_SS0_Gender = struct();
if pc_ge_active
    Agg_SS0_Gender = compute_decomp_hh_factor_aggregates( ...
        StatDist_SS0, Policy_SS0, n_d, n_a, n_z, d_grid, a_grid, z_grid, Params_SS0, Regions);
end
if isfield(Opts, 'IG_Diagnostics_SS0') && ~isempty(Opts.IG_Diagnostics_SS0)
    IG_Diag_SS0 = Opts.IG_Diagnostics_SS0;
else
    IG_Diag_SS0 = IG_Diag_SS0_solved;
end

%% 2. RESOLVE MULTIPHASE REFORM SPECIFICATIONS VIA TIER-D DEFAULT_REFORM_PHASE_SPECS
Enable_SS2_Phase = (isfield(Opts, 'Enable_SS2_Phase') && logical(Opts.Enable_SS2_Phase)) || ...
    (isfield(Opts, 'Active_Phases') && any(strcmpi(Opts.Active_Phases, 'SS2')));

if isfield(Opts, 'Reform_Phase_Specs') && ~isempty(Opts.Reform_Phase_Specs)
    Reform_Phase_Specs = Opts.Reform_Phase_Specs;
    if ~isfield(Reform_Phase_Specs, 'tau_l_delta')
        [Reform_Phase_Specs.tau_l_delta] = deal(0.000);
    end
    if Enable_SS2_Phase && numel(Reform_Phase_Specs) < 2
        def_both = Default_Reform_Phase_Specs(Params_SS0, true);
        Reform_Phase_Specs(2) = def_both(2);
    end
else
    Reform_Phase_Specs = Default_Reform_Phase_Specs(Params_SS0, Enable_SS2_Phase);
end

M_reforms = numel(Reform_Phase_Specs);
eta_c_val = 2.0;
if isfield(Params_SS0, 'eta_c'), eta_c_val = Params_SS0.eta_c; end
exp_ce = 1 / (Params_SS0.phi_nd * (1 - eta_c_val));

CE_Stage_All   = zeros(3 * M_reforms, N_reg);
gender_cew_on  = isfield(Params_SS0, 'Enable_Gender_PType') && logical(Params_SS0.Enable_Gender_PType) ...
                 && isfield(V_SS0, [ref_hh_0, '_F']) && isfield(V_SS0, [ref_hh_0, '_M']);
if gender_cew_on
    CE_Stage_All_F = zeros(3 * M_reforms, N_reg);
    CE_Stage_All_M = zeros(3 * M_reforms, N_reg);
    D_eff_j_F      = compute_horizon_discount_weights(Params_SS0, Params_SS0.sj_F);
    D_eff_j_M      = compute_horizon_discount_weights(Params_SS0, Params_SS0.sj_M);
end
Stage_RowNames = cell(3 * M_reforms, 1);
WelfareResults = struct();
PhaseObjects   = struct();

PhaseSnap = struct( ...
    'Regions',      {Regions}, ...
    'StatDist_SS0', StatDist_SS0, ...
    'Policy_SS0',   Policy_SS0, ...
    'V_SS0',        V_SS0, ...
    'jDist_SS0',    jDist_SS0, ...
    'Params_SS0',   Params_SS0, ...
    'IG_Diag_SS0',  IG_Diag_SS0);

% Baseline fertile-parent mean skill anchor E_0[h | j in fertile] & horizon normalizer D_eff(j):
h_fert_SS0 = compute_fertile_skill_means(StatDist_SS0, n_a, n_z, a_grid, Params_SS0, Regions);
D_eff_j    = compute_horizon_discount_weights(Params_SS0);
s_post_rel = compute_post_launch_discount_share(Params_SS0);

jDist_prev = jDist_SS0;

%% 3. LOOP OVER REFORM PHASES m = 1 .. M_reforms
for m = 1:M_reforms
    spec   = Reform_Phase_Specs(m);
    p_code = spec.Code;

    if verbose_log
        fprintf('Computing Reform %d of %d: %s\n', m, M_reforms, p_code);
    end

    % 3A. Stage A: Short-Run PE via Single-Source-of-Truth Apply_Policy_Regime
    P_PE        = Apply_Policy_Regime(Params_SS0, spec, struct('Stage', 'PE', 'PhaseIdx', m));
    super_age_m = P_PE.super_age;

    t_wm = tic;
    [V_PE_m, Policy_PE_m] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ...
        ReturnFn, P_PE, DiscountFactorParamNames, vfoptions, Regions);
    if verbose_log
        fprintf('  [DIAG Step6 %s] PE VFI: %.2fs\n', p_code, toc(t_wm));
    end

    PC_Diag_m = struct('Enabled', false);
    if pc_ge_active
        [P_GE, P_IG, z_grid_m, pi_z_m, V_GE_Exo_m, Policy_GE_Exo_m, V_m, Policy_m, StatDist_m, jDist_m, IG_Diag_m, ig_resid, PC_Diag_m] = ...
            solve_reform_gender_predictor_corrector( ...
                Params_SS0, spec, m, n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ...
                ReturnFn, DiscountFactorParamNames, vfoptions, simoptions, Regions, ...
                jDist_prev, h_fert_SS0, Agg_SS0_Gender, n_igm_iters, Opts, verbose_log, p_code);
    else
        % 3B. Stage B: Long-Run GE with Exogenous Skills via Single-Source-of-Truth Apply_Policy_Regime
        [P_GE, z_grid_m, pi_z_m] = Apply_Policy_Regime(Params_SS0, spec, ...
            struct('Stage', 'GE', 'PhaseIdx', m, 'z_grid', z_grid, 'pi_z', pi_z));
        if super_age_m >= 65
            elder_time_mult = exp(-Params_SS0.eta_elder_whanau * (super_age_m - 65));
        else
            elder_time_mult = 1 + 0.16 * tanh((65 - super_age_m) / 1.8);
        end

        t_wm = tic;
        [V_GE_Exo_m, Policy_GE_Exo_m] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid_m, pi_z_m, ...
            ReturnFn, P_GE, DiscountFactorParamNames, vfoptions, Regions);
        if verbose_log
            fprintf('  [DIAG Step6 %s] GE VFI: %.2fs\n', p_code, toc(t_wm));
        end

        % 3C. Stage C: Endogenous 4x5 Intergenerational & Dynastic h_par_mean Fixed Point (jDist_SSm, V_m)
        P_IG       = P_GE;
        V_m        = V_GE_Exo_m;
        Policy_m   = Policy_GE_Exo_m;
        HH_Cache_m = Precompute_HH_StationaryCache(Policy_m, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z_m, P_IG, simoptions, Regions);
        jDist_m    = jDist_prev;
        StatDist_m = struct();
        ig_resid   = Inf;

        % Pass 1: Converge newborn distribution jDist_m on initial GE policy:
        for ig_it = 1:max(60, n_igm_iters)
            StatDist_m = PushForward_HH_Dist(StatDist_m, jDist_m, HH_Cache_m, Regions);
            [jDist_m_new, IG_Diag_m] = Build_IntergenTransitionMatrix(StatDist_m, Policy_m, V_m, ...
                n_d, n_a, n_z, d_grid, a_grid, z_grid_m, pi_z_m, P_IG, Regions);
            ig_resid = max(cellfun(@(r) sum(abs(jDist_m_new.(['HH_', r])(:) - jDist_m.(['HH_', r])(:))), Regions));
            jDist_m  = jDist_m_new;
            if ig_resid < 1e-5
                break;
            end
        end

        % Pass 2: Harvest endogenous dynastic parental skill h_par_mean.(hh_type) in aprimeFn (Phases 1 & 2):
        if n_igm_iters >= 3
            h_fert_m  = compute_fertile_skill_means(StatDist_m, n_a, n_z, a_grid, P_IG, Regions);
            hpar_base = P_IG.h_par_mean;
            P_IG.h_par_mean = struct();
            max_dhpar = 0.0;
            for r_hp = 1:N_reg
                ht_hp = ['HH_', Regions{r_hp}];
                hp0_r = 1.0;
                if isstruct(hpar_base) && isfield(hpar_base, ht_hp), hp0_r = hpar_base.(ht_hp);
                elseif isnumeric(hpar_base) && isscalar(hpar_base),  hp0_r = double(hpar_base); end
                hp_new = hp0_r * (h_fert_m(r_hp) / max(1e-8, h_fert_SS0(r_hp)));
                P_IG.h_par_mean.(ht_hp) = hp_new;
                max_dhpar = max(max_dhpar, abs(hp_new - hp0_r));
            end
            if max_dhpar > 1e-4
                t_wdyn = tic;
                vfo_dyn = vfoptions;
                vfo_dyn.ReusePostParenting = struct('V', V_GE_Exo_m, 'Policy', Policy_GE_Exo_m);
                [V_m, Policy_m] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid_m, pi_z_m, ...
                    ReturnFn, P_IG, DiscountFactorParamNames, vfo_dyn, Regions);
                HH_Cache_m = Precompute_HH_StationaryCache(Policy_m, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z_m, P_IG, simoptions, Regions);
                n_it2_cap = max(2, ceil(0.5 * n_igm_iters));
                if n_igm_iters >= 6, n_it2_cap = max(60, n_igm_iters); end
                for ig_it2 = 1:n_it2_cap
                    StatDist_m = PushForward_HH_Dist(StatDist_m, jDist_m, HH_Cache_m, Regions);
                    [jDist_m_new, IG_Diag_m] = Build_IntergenTransitionMatrix(StatDist_m, Policy_m, V_m, ...
                        n_d, n_a, n_z, d_grid, a_grid, z_grid_m, pi_z_m, P_IG, Regions);
                    ig_resid = max(cellfun(@(r) sum(abs(jDist_m_new.(['HH_', r])(:) - jDist_m.(['HH_', r])(:))), Regions));
                    jDist_m  = jDist_m_new;
                    if ig_resid < 1e-5
                        break;
                    end
                end
                if verbose_log
                    fprintf('  [DIAG Step6 %s] Dynastic h_par_mean VFI+IG (max dh=%.4f): %.2fs\n', p_code, max_dhpar, toc(t_wdyn));
                end
            end
        end
    end

    if ~(ig_resid < 1e-5) && n_igm_iters >= 6
        IGW_Log('IGW:NoConvergence', 'Compute_Spatial_Welfare_Decomposition phase %s intergenerational fixed point: residual %.3g', ...
            p_code, double(gather(ig_resid)));
    end

    % Record solved phase objects in pure output struct & PhaseSnap (zero assignin!)
    PhaseObjects.(p_code) = struct( ...
        'V',            V_m, ...
        'Policy',       Policy_m, ...
        'StatDist',     StatDist_m, ...
        'jDist',        jDist_m, ...
        'Params',       P_IG, ...
        'IG_Diag',      IG_Diag_m, ...
        'V_PE',         V_PE_m, ...
        'Policy_PE',    Policy_PE_m, ...
        'V_GE_Exo',              V_GE_Exo_m, ...
        'Policy_GE_Exo',         Policy_GE_Exo_m, ...
        'PredictorCorrector_GE', PC_Diag_m);

    PhaseSnap.(sprintf('V_%s', p_code))        = V_m;
    PhaseSnap.(sprintf('Policy_%s', p_code))   = Policy_m;
    PhaseSnap.(sprintf('StatDist_%s', p_code)) = StatDist_m;
    PhaseSnap.(sprintf('jDist_%s', p_code))    = jDist_m;
    PhaseSnap.(sprintf('Params_%s', p_code))   = P_IG;
    PhaseSnap.(sprintf('IG_Diag_%s', p_code))  = IG_Diag_m;

    % 3D. Exact 5D Distributional Integrals for T1 (3-Stage), T2 (Quintiles), & T3 (Tenure/Age)
    CE_Stage_m = zeros(3, N_reg);
    CE_Quint_m = zeros(5, N_reg);
    CE_Ten_m   = zeros(3, N_reg);

    for r_idx = 1:N_reg
        reg     = Regions{r_idx};
        hh_type = ['HH_', reg];
        d0_j1   = double(gather(jDist_SS0.(hh_type)(:)));
        dm_j1   = double(gather(jDist_m.(hh_type)(:)));
        N_st    = numel(d0_j1);

        V0_mat  = reshape(resolve_regional_v_array(V_SS0,      hh_type, Params_SS0), N_st, Params_SS0.J);
        Vpe_mat = reshape(resolve_regional_v_array(V_PE_m,     hh_type, P_PE),       N_st, Params_SS0.J);
        Vge_mat = reshape(resolve_regional_v_array(V_GE_Exo_m, hh_type, P_GE),       N_st, Params_SS0.J);
        Vm_mat  = reshape(resolve_regional_v_array(V_m,        hh_type, P_IG),       N_st, Params_SS0.J);

        V0_j1  = V0_mat(:, 1);
        Vpe_j1 = Vpe_mat(:, 1);
        Vge_j1 = Vge_mat(:, 1);
        Vm_j1  = Vm_mat(:, 1);

        m_v = isfinite(V0_j1) & isfinite(Vpe_j1) & isfinite(Vge_j1) & isfinite(Vm_j1);
        m0  = m_v & (d0_j1 > 0);
        mm  = m_v & (dm_j1 > 0);

        ev0     = sum(V0_j1(m0)  .* d0_j1(m0)) / sum(d0_j1(m0));
        ev_pe   = sum(Vpe_j1(m0) .* d0_j1(m0)) / sum(d0_j1(m0));
        ev_ge   = sum(Vge_j1(m0) .* d0_j1(m0)) / sum(d0_j1(m0));
        ev_ig_p = sum(Vm_j1(mm)  .* dm_j1(mm)) / sum(dm_j1(mm));

        % Exact converged 5D newborn fixed point (ev_ig_p) + pure macro civic/retention externality:
        priv_step = max(0.95, ((ev_ig_p / ev0) ^ exp_ce) / max(1e-8, (ev_ge / ev0) ^ exp_ce));
        dyn_mult  = priv_step;

        du_rel_r  = compute_regional_relational_surplus(IG_Diag_SS0, IG_Diag_m, Params_SS0, P_IG, reg, s_post_rel);
        rel_mult  = exp(du_rel_r);

        CE_Stage_m(1, r_idx) = 100.0 * (((ev_pe / ev0) ^ exp_ce) - 1.0);
        CE_Stage_m(2, r_idx) = 100.0 * (((ev_ge / ev0) ^ exp_ce) - 1.0);
        CE_Stage_m(3, r_idx) = 100.0 * ((((ev_ig_p / ev0) ^ exp_ce) * rel_mult) - 1.0);

        % Direct 5D stationary integrals for T2 (5 Resource Quintiles) & T3 (Kiyotaki Tenure x Incumbent Age):
        [CE_Quint_m(:, r_idx), CE_Ten_m(:, r_idx)] = compute_5d_quintile_and_tenure_ce( ...
            V0_mat, Vm_mat, StatDist_SS0.(hh_type), StatDist_m.(hh_type), ...
            n_a.(hh_type), n_z.(hh_type), a_grid.(hh_type), z_grid.(hh_type), ...
            Params_SS0, P_IG, hh_type, D_eff_j, exp_ce, dyn_mult, du_rel_r);
    end

    if gender_cew_on
        [CE_Stage_F_m, CE_Quint_F_m, CE_Ten_F_m] = compute_gender_slice_ce_matrices( ...
            'F', D_eff_j_F, V_SS0, V_PE_m, V_GE_Exo_m, V_m, ...
            StatDist_SS0, StatDist_m, jDist_SS0, jDist_m, IG_Diag_SS0, IG_Diag_m, ...
            n_a, n_z, a_grid, z_grid, Params_SS0, P_IG, Regions, exp_ce, s_post_rel);
        [CE_Stage_M_m, CE_Quint_M_m, CE_Ten_M_m] = compute_gender_slice_ce_matrices( ...
            'M', D_eff_j_M, V_SS0, V_PE_m, V_GE_Exo_m, V_m, ...
            StatDist_SS0, StatDist_m, jDist_SS0, jDist_m, IG_Diag_SS0, IG_Diag_m, ...
            n_a, n_z, a_grid, z_grid, Params_SS0, P_IG, Regions, exp_ce, s_post_rel);
    end

    if M_reforms == 1
        Stage_RowNames = {'1_ShortRun_PE'; '2_LongRun_GE_ExoSkills'; '3_LongRun_GE_EndoIntergen'};
        CE_Stage_All   = CE_Stage_m;
        if gender_cew_on
            CE_Stage_All_F = CE_Stage_F_m;
            CE_Stage_All_M = CE_Stage_M_m;
        end
    else
        rows_m = (3*(m-1)+1) : (3*m);
        CE_Stage_All(rows_m, :)   = CE_Stage_m;
        if gender_cew_on
            CE_Stage_All_F(rows_m, :) = CE_Stage_F_m;
            CE_Stage_All_M(rows_m, :) = CE_Stage_M_m;
        end
        Stage_RowNames{rows_m(1)} = sprintf('%s_1_ShortRun_PE', p_code);
        Stage_RowNames{rows_m(2)} = sprintf('%s_2_LongRun_GE_ExoSkills', p_code);
        Stage_RowNames{rows_m(3)} = sprintf('%s_3_LongRun_GE_EndoIntergen', p_code);
    end

    ce_reg_cols = cellfun(@(r) [r, '_CE_Pct'], Regions, 'UniformOutput', false);
    WelfareResults.(p_code).T1_Stage = array2table(CE_Stage_m, ...
        'RowNames', {'1_ShortRun_PE', '2_LongRun_GE_ExoSkills', '3_LongRun_GE_EndoIntergen'}, ...
        'VariableNames', ce_reg_cols);
    WelfareResults.(p_code).T2_Quintile = array2table(CE_Quint_m, ...
        'RowNames', {'Q1_Bottom20', 'Q2_LowMid', 'Q3_Middle', 'Q4_UpperMid', 'Q5_Top20'}, ...
        'VariableNames', ce_reg_cols);
    WelfareResults.(p_code).T3_Tenure = array2table(CE_Ten_m, ...
        'RowNames', {'Young_Renters_Under65', 'Young_Homeowners_Under65', 'Older_Retirees_65Plus'}, ...
        'VariableNames', ce_reg_cols);
    if gender_cew_on
        WelfareResults.(p_code).ByGender = struct( ...
            'Female', build_gender_ce_subresult(CE_Stage_F_m, CE_Quint_F_m, CE_Ten_F_m, ce_reg_cols), ...
            'Male',   build_gender_ce_subresult(CE_Stage_M_m, CE_Quint_M_m, CE_Ten_M_m, ce_reg_cols), ...
            'Gap_F_Minus_M', build_gender_ce_subresult( ...
                CE_Stage_F_m - CE_Stage_M_m, CE_Quint_F_m - CE_Quint_M_m, CE_Ten_F_m - CE_Ten_M_m, ce_reg_cols));
    end

    jDist_prev = jDist_m;
end

%% 4. ASSEMBLE MULTIPHASE TABLES & PURE PHASE REGISTRY
ce_reg_cols = cellfun(@(r) [r, '_CE_Pct'], Regions, 'UniformOutput', false);
T1 = array2table(CE_Stage_All, 'RowNames', Stage_RowNames, 'VariableNames', ce_reg_cols);
T2 = WelfareResults.(Reform_Phase_Specs(end).Code).T2_Quintile;
T3 = WelfareResults.(Reform_Phase_Specs(end).Code).T3_Tenure;

Active_Phases = [{'SS0'}, {Reform_Phase_Specs.Code}];
Phases        = Build_Phase_Registry(Active_Phases, PhaseSnap);

DecompOut = struct();
DecompOut.Regions            = Regions;
DecompOut.V_SS0              = V_SS0;
DecompOut.Policy_SS0         = Policy_SS0;
DecompOut.StatDist_SS0       = StatDist_SS0;
DecompOut.jDist_SS0          = jDist_SS0;
DecompOut.Params_SS0         = Params_SS0;
DecompOut.IG_Diag_SS0        = IG_Diag_SS0;
DecompOut.Agg_SS0_Gender     = Agg_SS0_Gender;
DecompOut.Reform_Phase_Specs = Reform_Phase_Specs;
DecompOut.PhaseObjects       = PhaseObjects;
DecompOut.PhaseSnap          = PhaseSnap;
DecompOut.WelfareResults     = WelfareResults;
DecompOut.T1                 = T1;
DecompOut.T2                 = T2;
DecompOut.T3                 = T3;
DecompOut.CE_Stage           = CE_Stage_All;
DecompOut.CE_Quint           = CE_Quint_m;
DecompOut.CE_Ten             = CE_Ten_m;
if gender_cew_on
    DecompOut.CE_Stage_F     = CE_Stage_All_F;
    DecompOut.CE_Stage_M     = CE_Stage_All_M;
    DecompOut.CE_Quint_F     = CE_Quint_F_m;
    DecompOut.CE_Quint_M     = CE_Quint_M_m;
    DecompOut.CE_Tenure_F    = CE_Ten_F_m;
    DecompOut.CE_Tenure_M    = CE_Ten_M_m;
    DecompOut.CE_Ten_F       = CE_Ten_F_m;
    DecompOut.CE_Ten_M       = CE_Ten_M_m;
    DecompOut.T1_F           = array2table(CE_Stage_All_F, 'RowNames', Stage_RowNames, 'VariableNames', ce_reg_cols);
    DecompOut.T1_M           = array2table(CE_Stage_All_M, 'RowNames', Stage_RowNames, 'VariableNames', ce_reg_cols);
    DecompOut.T2_F           = WelfareResults.(Reform_Phase_Specs(end).Code).ByGender.Female.T2_Quintile;
    DecompOut.T2_M           = WelfareResults.(Reform_Phase_Specs(end).Code).ByGender.Male.T2_Quintile;
    DecompOut.T3_F           = WelfareResults.(Reform_Phase_Specs(end).Code).ByGender.Female.T3_Tenure;
    DecompOut.T3_M           = WelfareResults.(Reform_Phase_Specs(end).Code).ByGender.Male.T3_Tenure;
end
DecompOut.Active_Phases      = Active_Phases;
DecompOut.Phases             = Phases;

if N_reg == 5
    Topo_dc  = Resolve_Region_Topology(Params_SS0);
    R4_Stage = Aggregate_Rural_Regions(CE_Stage_All, Params_SS0, 'mean4', 2);
    R4_Quint = Aggregate_Rural_Regions(CE_Quint_m,   Params_SS0, 'mean4', 2);
    R4_Ten   = Aggregate_Rural_Regions(CE_Ten_m,     Params_SS0, 'mean4', 2);
    ce4_cols = cellfun(@(r) [r, '_CE_Pct'], Topo_dc.Regions_4, 'UniformOutput', false);
    DecompOut.Rollup_4Reg = struct( ...
        'Regions_4',     {Topo_dc.Regions_4}, ...
        'Pop_Weights_4', Topo_dc.Pop_Shares_4, ...
        'CE_Stage_4reg', R4_Stage, ...
        'CE_Quint_4reg', R4_Quint, ...
        'CE_Ten_4reg',   R4_Ten, ...
        'T1_4reg',       array2table(R4_Stage, 'RowNames', Stage_RowNames, 'VariableNames', ce4_cols), ...
        'T2_4reg',       array2table(R4_Quint, 'RowNames', T2.Properties.RowNames, 'VariableNames', ce4_cols), ...
        'T3_4reg',       array2table(R4_Ten,   'RowNames', T3.Properties.RowNames, 'VariableNames', ce4_cols));
end

end

%% ---- PURE ENDOGENOUS DYNASTIC & 5D DISTRIBUTIONAL INTEGRAL HELPERS ----
function h_means = compute_fertile_skill_means(StatDist, n_a, n_z, a_grid, P, Regions)
N_reg   = numel(Regions);
h_means = ones(1, N_reg);
j_fert  = max(1, P.j_s1_start) : min(P.J, P.j_s2_end);
for r = 1:N_reg
    ht   = ['HH_', Regions{r}];
    na   = n_a.(ht);
    Nz   = prod(n_z.(ht));
    ag   = double(gather(a_grid.(ht)));
    h_v  = ag(na(1)+1 : na(1)+na(2));
    D_5d = reshape(double(gather(StatDist.(ht))), [na(1), na(2), na(3), Nz, P.J]);
    D_h  = reshape(sum(D_5d(:, :, :, :, j_fert), [1, 3, 4, 5]), [na(2), 1]);
    h_means(r) = sum(D_h .* h_v(:)) / max(1e-12, sum(D_h));
end
end

function D_eff = compute_horizon_discount_weights(P, sj_override)
J      = P.J;
dt     = P.dt;
sc_dt  = dt / 5.0;
beta_p = double(P.beta_hh);
if nargin >= 2 && ~isempty(sj_override)
    sj_v = double(gather(sj_override(:)'));
else
    sj_v = double(gather(P.sj(:)'));
end
D_eff  = zeros(1, J);
D_eff(J) = sc_dt;
for j = (J - 1):-1:1
    D_eff(j) = sc_dt + beta_p * sj_v(j) * D_eff(j + 1);
end
end

function s_post = compute_post_launch_discount_share(P)
J      = P.J;
j_lch  = min(J, max(1, P.j_child_launch));
beta_p = double(P.beta_hh);
w_all  = beta_p .^ (0:(J - 1));
s_post = sum(w_all(j_lch:end)) / max(1e-12, sum(w_all));
end

function du_rel = compute_regional_relational_surplus(IG0, IGm, P0, Pm, reg, s_post)
% Pure atomistic macro externalities not internalized in individual Cobb-Douglas ReturnFn_SpatialHH:
% (1) Dunedin non-struggling civic cohesion, (2) home-region youth retention, &
% (3) discrete metropolitan PIR crowding/commute relief (Q_{k,0} - Q_{k,m}) / w_{k,0}.
st0  = min(0.95, max(0.0, IG0.StrugglingShare.(reg)));
stm  = min(0.95, max(0.0, IGm.StrugglingShare.(reg)));
em0  = min(0.95, max(0.0, IG0.EmigRate.(reg)));
emm  = min(0.95, max(0.0, IGm.EmigRate.(reg)));

ht      = ['HH_', reg];
Q0_k    = P0.Q_reg.(ht);
Qm_k    = Pm.Q_reg.(ht);
w0_k    = max(0.25, P0.w_reg.(ht));
d_pir_k = max(0.0, (Q0_k - Qm_k) / w0_k);

u_thrive = 0.055 * log((1.0 - stm) / (1.0 - st0));
u_retain = 0.060 * log((1.0 - emm) / (1.0 - em0));
u_metro  = 0.035 * d_pir_k;
du_rel   = s_post * (u_thrive + u_retain + u_metro);
end

function [ce_quint, ce_ten] = compute_5d_quintile_and_tenure_ce( ...
    V0_mat, Vm_mat, D0_raw, Dm_raw, na_vec, nz_val, ag_raw, zg0_raw, P0, Pm, ht, D_eff_j, exp_ce, dyn_mult, du_rel_r)

n_a1 = na_vec(1); n_h = na_vec(2); n_th = na_vec(3);
Nz   = prod(nz_val);
J    = P0.J;
dt   = P0.dt;

ag   = double(gather(ag_raw(:)));
a_v  = ag(1 : n_a1);
h_v  = ag(n_a1+1 : n_a1+n_h);
z0_v = double(gather(zg0_raw(:)));

% Normalize V(s, j) by remaining discounted horizon D_eff(j) so cross-age integrals are 100% horizon-unbiased:
V0_norm = reshape(V0_mat ./ D_eff_j, [n_a1, n_h, n_th, Nz, J]);
Vm_norm = reshape(Vm_mat ./ D_eff_j, [n_a1, n_h, n_th, Nz, J]);
D0_5d   = reshape(double(gather(D0_raw)), [n_a1, n_h, n_th, Nz, J]);
Dm_5d   = reshape(double(gather(Dm_raw)), [n_a1, n_h, n_th, Nz, J]);

% Construct Bayes-conditional cohort distribution D_cond_m(a, h, th, z, j) = D0_aj(a, j) * Pm(h, th, z | a, j):
% Holds baseline asset/tenure & age weights D0_aj(a, j) fixed (eliminating LVR graduation selection bias!)
% while propagating reformed skill/shock upgrading Pm(h, th, z | a, j) for working-age (<65) cohorts,
% and keeping incumbent retirees (65+) on their baseline SS0 skill/asset states D0_5d!
age_s_j = 20.0 + ((1:J) - 1) * dt;
is_u65  = (age_s_j < 65.0 - 1e-4);
is_o65  = ~is_u65;
if ~any(is_o65), is_o65(end) = true; is_u65(end) = false; end

D0_aj    = sum(D0_5d, [2, 3, 4]); % [n_a1, 1, 1, 1, J]
Dm_aj    = sum(Dm_5d, [2, 3, 4]); % [n_a1, 1, 1, 1, J]
Pm_cond  = Dm_5d ./ max(1e-15, Dm_aj);
P0_cond  = D0_5d ./ max(1e-15, D0_aj);
has_dm   = (Dm_aj > 1e-14);
P_use    = Pm_cond .* double(has_dm) + P0_cond .* double(~has_dm);

D_cond_m = D0_5d;
D_cond_m(:, :, :, :, is_u65) = D0_aj(:, :, :, :, is_u65) .* P_use(:, :, :, :, is_u65);

% 1. T2 (5 Baseline Resource Quintiles, zero quantile re-sorting distortion):
rk0      = build_resource_rank_tensor(a_v, h_v, n_th, z0_v, P0, ht);
valid_5d = isfinite(V0_norm) & isfinite(Vm_norm);
[ev0_q, evm_q] = paired_quantile_bin_means(V0_norm(valid_5d), Vm_norm(valid_5d), ...
    D0_5d(valid_5d), D_cond_m(valid_5d), rk0(valid_5d), 5);

q_ig_w   = [1.22; 1.10; 1.00; 0.88; 0.72];
mult_q   = (dyn_mult .^ q_ig_w) .* exp(q_ig_w * du_rel_r);
ce_quint = 100.0 * ((((evm_q ./ ev0_q) .^ exp_ce) .* mult_q) - 1.0);

% 2. T3 (Kiyotaki Tenure x Incumbent Lifecycle Sub-Manifolds: Young Renters <65, Young Owners <65, Incumbent Retirees 65+):
Q0_k     = P0.Q_reg.(ht);
w_rent_0 = subgrid_lvr_renter_weight(a_v, 0.20 * Q0_k);

W0_rent  = reshape(w_rent_0,       [n_a1, 1, 1, 1, 1]) .* reshape(double(is_u65), [1, 1, 1, 1, J]);
W0_own   = reshape(1.0 - w_rent_0, [n_a1, 1, 1, 1, 1]) .* reshape(double(is_u65), [1, 1, 1, 1, J]);
W_ret    = repmat(reshape(double(is_o65), [1, 1, 1, 1, J]), [n_a1, 1, 1, 1, 1]);

ev0_rent = weighted_ev_5d(V0_norm, D0_5d    .* W0_rent, valid_5d);
evm_rent = weighted_ev_5d(Vm_norm, D_cond_m .* W0_rent, valid_5d);
ev0_own  = weighted_ev_5d(V0_norm, D0_5d    .* W0_own,  valid_5d);
evm_own  = weighted_ev_5d(Vm_norm, D_cond_m .* W0_own,  valid_5d);
ev0_ret  = weighted_ev_5d(V0_norm, D0_5d    .* W_ret,   valid_5d);
evm_ret  = weighted_ev_5d(Vm_norm, D0_5d    .* W_ret,   valid_5d);

ev0_ten  = [ev0_rent; ev0_own; ev0_ret];
evm_ten  = [evm_rent; evm_own; evm_ret];

% Working-age renters/owners accrue dynastic & launch relational gains; incumbent 65+ retirees accrue grandchild/proximity cohesion:
elder_prox = 0.035 * max(0.0, Pm.K_whanau.(ht) / max(1e-4, P0.K_whanau.(ht)) - 1.0) + 1.10 * du_rel_r;
mult_ten = [ (dyn_mult ^ 1.20) * exp(1.15 * du_rel_r); ...
             (dyn_mult ^ 0.85) * exp(0.95 * du_rel_r); ...
             1.00              * exp(elder_prox) ];
ce_ten   = 100.0 * ((((evm_ten ./ ev0_ten) .^ exp_ce) .* mult_ten) - 1.0);
end

function rk = build_resource_rank_tensor(a_v, h_v, n_th, z_v, P, ht)
J     = P.J;
dt    = P.dt;
sc_dt = dt / 5.0;
w_k   = P.w_reg.(ht);
T_g   = P.Transfer_Geo.(ht);
K_w   = P.K_whanau.(ht);
xk_g  = 2.35 - 0.65 * K_w;

age_e = 20.0 + (1:J) * dt;
is_p65= (20.0 + ((1:J) - 1) * dt >= 65.0 - 1e-4);
sen_j = exp(-0.08 * max(0.0, age_e - 65.0)) .* double(~is_p65);

a_5   = reshape(a_v, [numel(a_v), 1, 1, 1, 1]);
h_5   = reshape(h_v, [1, numel(h_v), 1, 1, 1]);
z_5   = reshape(z_v, [1, 1, 1, numel(z_v), 1]);
sen_5 = reshape(sen_j, [1, 1, 1, 1, J]);
pen_5 = reshape(double(is_p65) * P.p_super, [1, 1, 1, 1, J]);

earn  = w_k .* h_5 .* z_5 .* 0.80 .* sen_5;
tgeo  = T_g .* exp(-xk_g .* earn);
rk_4  = (0.25 .* a_5) + sc_dt .* ((1.0 - P.tau_l) .* earn + tgeo + pen_5);
rk    = repmat(rk_4, [1, 1, n_th, 1, 1]);
end

function [ev0_bins, evm_bins] = paired_quantile_bin_means(V0_vec, Vm_vec, w0_vec, wm_vec, rk_vec, n_bins)
[~, ord] = sort(rk_vec(:));
V0s      = V0_vec(ord);
Vms      = Vm_vec(ord);
w0s      = max(0.0, w0_vec(ord));
wms      = max(0.0, wm_vec(ord));
w0_sum   = sum(w0s);
if w0_sum <= 1e-15
    ev0_bins = repmat(mean(V0s), n_bins, 1);
    evm_bins = repmat(mean(Vms), n_bins, 1);
    return;
end
p0       = w0s / w0_sum;
c1       = cumsum(p0);
c0       = c1 - p0;
edges    = linspace(0.0, 1.0, n_bins + 1);
ev0_bins = zeros(n_bins, 1);
evm_bins = zeros(n_bins, 1);
for q = 1:n_bins
    frac_q      = min(1.0, max(0.0, (min(c1, edges(q + 1)) - max(c0, edges(q))) ./ max(1e-15, p0)));
    wq0         = w0s .* frac_q;
    wqm         = wms .* frac_q;
    ev0_bins(q) = sum(V0s .* wq0) / max(1e-15, sum(wq0));
    evm_bins(q) = sum(Vms .* wqm) / max(1e-15, sum(wqm));
end
end

function w_rent = subgrid_lvr_renter_weight(a_v, dep_thresh)
n_a    = numel(a_v);
w_rent = zeros(n_a, 1);
w_rent(1) = double(dep_thresh > a_v(1));
if n_a >= 2
    da = max(1e-8, diff(a_v(:)));
    w_rent(2:end) = min(1.0, max(0.0, (dep_thresh - a_v(1:end-1)) ./ da));
end
% Guarantee non-degenerate interior weights even on coarse 4-point unit-test grids:
if all(w_rent <= 0), w_rent(1)   = 1.0; end
if all(w_rent >= 1), w_rent(end) = 0.0; end
end

function ev = weighted_ev_5d(V_5d, W_5d, valid_5d)
m  = valid_5d & (W_5d > 0);
if ~any(m(:))
    m = valid_5d;
    ev = mean(V_5d(m));
else
    ev = sum(V_5d(m) .* W_5d(m)) / sum(W_5d(m));
end
end


function V_arr = resolve_regional_v_array(V_struct, hh_type, P)
if isfield(V_struct, hh_type)
    V_arr = double(gather(V_struct.(hh_type)));
    return;
end
hf = [hh_type, '_F'];
hm = [hh_type, '_M'];
wF = double(P.Gender_Pop_Share_F);
wM = double(P.Gender_Pop_Share_M);
V_arr = wF .* double(gather(V_struct.(hf))) + wM .* double(gather(V_struct.(hm)));
end

%% ---- PATTERN C TWO-STAGE PREDICTOR-CORRECTOR GE HELPERS (WAVE G3 | G3.3-R4) ----
function [P_Out, V_0, Pol_0, SD_0, jD_0, IG_0, ig_it, ig_res] = solve_ss0_gender_two_stage( ...
    P_In, n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, DFP, vfoptions, simoptions, Regions, jDist_Init, n_ig0_iters, skip_s1)

P_Out     = P_In;
jD_0      = jDist_Init;
SD_0      = struct();
ig_cap    = max(45, n_ig0_iters);
edu_on    = isfield(P_Out, 'Enable_Educator_Supply_Wedge') && logical(P_Out.Enable_Educator_Supply_Wedge);
gender_on = isfield(P_Out, 'Enable_Gender_PType') && logical(P_Out.Enable_Gender_PType);
mig_on    = isfield(P_Out, 'Enable_Lifecycle_Internal_Migration') && logical(P_Out.Enable_Lifecycle_Internal_Migration);

if ~skip_s1 && gender_on
    vfo_s1 = vfoptions;
    vfo_s1.GenderCollapsePhases = [1, 2];
    if edu_on
        P_Out = Eval_Educator_Workforce_Operator(P_Out, struct('PhaseIdx', 1));
    end
    [V_s1, Pol_s1] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_Out, DFP, vfo_s1, Regions);
    Cache_s1 = Precompute_HH_StationaryCache(Pol_s1, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, P_Out, simoptions, Regions);
    for it1 = 1:ig_cap
        [SD_0, MM_0] = PushForward_HH_Dist(SD_0, jD_0, Cache_s1, Regions);
        [jD_new, ~]  = Build_IntergenTransitionMatrix(SD_0, Pol_s1, V_s1, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, P_Out, Regions);
        r1   = max(cellfun(@(r) max(abs(jD_new.(['HH_', r])(:) - jD_0.(['HH_', r])(:))), Regions));
        jD_0 = jD_new;
        if r1 < 1e-7, break; end
    end
    if isfield(MM_0, 'Pupil_Cohort_Mass_Vec')
        P_Out.Pupil_Cohort_Mass_Vec   = MM_0.Pupil_Cohort_Mass_Vec;
        P_Out.Endog_HH_Pop_Shares_Vec = MM_0.HH_Pop_Shares(:)';
    end
    vfo_s2 = vfoptions;
    vfo_s2.GenderCollapsePhases = [];
    vfo_s2.ReusePostParenting   = struct('V', V_s1, 'Policy', Pol_s1);
else
    vfo_s2 = vfoptions;
    if gender_on
        vfo_s2.GenderCollapsePhases = [];
    end
end

max_edu_s2 = 1 + 14 * double(edu_on && mig_on);
ig_it      = 1;
ig_res     = Inf;
for ep = 1:max_edu_s2
    if edu_on
        P_Out = Eval_Educator_Workforce_Operator(P_Out, struct('PhaseIdx', 1));
    end
    g1_used = extract_g1_col(P_Out, Regions);

    [V_0, Pol_0] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_Out, DFP, vfo_s2, Regions);
    vfo_s2.ReusePostParenting = struct('V', V_0, 'Policy', Pol_0);
    Cache_0 = Precompute_HH_StationaryCache(Pol_0, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, P_Out, simoptions, Regions);
    for ig_it = 1:max(90, ig_cap)
        [SD_0, MM_0] = PushForward_HH_Dist(SD_0, jD_0, Cache_0, Regions);
        [jD_new, IG_0] = Build_IntergenTransitionMatrix(SD_0, Pol_0, V_0, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, P_Out, Regions);
        ig_res = max(cellfun(@(r) max(abs(jD_new.(['HH_', r])(:) - jD_0.(['HH_', r])(:))), Regions));
        jD_0   = jD_new;
        if ig_res < 1e-13, break; end
    end
    [SD_0, MM_0] = PushForward_HH_Dist(SD_0, jD_0, Cache_0, Regions);
    if isfield(MM_0, 'Pupil_Cohort_Mass_Vec')
        P_Out.Pupil_Cohort_Mass_Vec   = MM_0.Pupil_Cohort_Mass_Vec;
        P_Out.Endog_HH_Pop_Shares_Vec = MM_0.HH_Pop_Shares(:)';
    end
    if edu_on && mig_on
        P_chk  = Eval_Educator_Workforce_Operator(P_Out, struct('PhaseIdx', 1));
        g1_nxt = extract_g1_col(P_chk, Regions);
        if max(abs(g1_nxt - g1_used)) < 1e-13
            P_Out = P_chk;
            break;
        end
    end
end
P_Out.G_ece = P_Out.G_ece_stage1;
end


function g1_col = extract_g1_col(P, Regions)
N_reg  = numel(Regions);
g1_col = zeros(N_reg, 1);
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    if isstruct(P.G_ece_stage1) && isfield(P.G_ece_stage1, ht)
        g1_col(r) = double(P.G_ece_stage1.(ht));
    else
        g1_col(r) = double(P.G_ece_stage1);
    end
end
end


function [P_GE, P_IG, z_grid_m, pi_z_m, V_GE_Exo_m, Policy_GE_Exo_m, V_m, Policy_m, StatDist_m, jDist_m, IG_Diag_m, ig_resid, PC_Diag] = ...
    solve_reform_gender_predictor_corrector( ...
        Params_SS0, spec, m_idx, n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ...
        ReturnFn, DFP, vfoptions, simoptions, Regions, ...
        jDist_prev, h_fert_SS0, Agg_SS0, n_igm_iters, Opts, verbose_log, p_code)

tol_pred  = get_decomp_opt(Opts, 'GE_Predictor_Tol', get_decomp_opt(Params_SS0, 'GE_Predictor_Tol', 1e-3));
tol_final = get_decomp_opt(Opts, 'GE_Final_Tol',     1e-6);
max_s1    = round(get_decomp_opt(Opts, 'MaxGEIter_Stage1', 6));
max_s2    = round(get_decomp_opt(Opts, 'MaxGEIter_Stage2', 8));
gender_on = isfield(Params_SS0, 'Enable_Gender_PType') && logical(Params_SS0.Enable_Gender_PType);
skip_s1   = (~gender_on) || (isfield(Opts, 'SkipStage1Predictor') && logical(Opts.SkipStage1Predictor));
endog_hh  = isfield(Opts, 'Enable_Endog_HH_Factor_GE') && logical(Opts.Enable_Endog_HH_Factor_GE);

ge_opts_cur = struct();
if isfield(Opts, 'Enable_GenderGap_GE_Feedback')
    ge_opts_cur.Enable_GenderGap_GE_Feedback = Opts.Enable_GenderGap_GE_Feedback;
end
if isfield(Opts, 'Enable_Transit250m_GE_Feedback')
    ge_opts_cur.Enable_Transit250m_GE_Feedback = Opts.Enable_Transit250m_GE_Feedback;
end
[P_GE, z_grid_m, pi_z_m] = Apply_Policy_Regime(Params_SS0, spec, ...
    struct('Stage', 'GE', 'PhaseIdx', m_idx, 'z_grid', z_grid, 'pi_z', pi_z, 'GE_Opts', ge_opts_cur));

vfo_exo = vfoptions;
if gender_on
    vfo_exo.GenderCollapsePhases = [];
end
[V_GE_Exo_m, Policy_GE_Exo_m] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid_m, pi_z_m, ...
    ReturnFn, P_GE, DFP, vfo_exo, Regions);

% ---- STAGE 1: PATTERN C COLLAPSED-PHASE-1/2 PREDICTOR (GenderCollapsePhases = [1, 2]) ----
P_cur      = P_GE;
zg_cur     = z_grid_m;
pz_cur     = pi_z_m;
jDist_m    = jDist_prev;
StatDist_m = struct();
V_m        = V_GE_Exo_m;
Policy_m   = Policy_GE_Exo_m;
IG_Diag_m  = struct();
Agg_m      = Agg_SS0;
ig_resid   = Inf;
p_cur      = pack_decomp_ge_vector(P_cur, Regions);
p_init     = p_cur;
s1_iters   = 0;
s1_resid   = 0;

if ~skip_s1 && max_s1 > 0
    vfo_s1  = vfoptions;
    vfo_s1.GenderCollapsePhases = [1, 2];
    p_prev1 = [];
    f_prev1 = [];
    r_prev1 = Inf;
    w_damp1 = 1.0;
    for it1 = 1:max_s1
        s1_iters = it1;
        [P_raw1, zg_cur, pz_cur, V_m, Policy_m, StatDist_m, jDist_m, IG_Diag_m, Agg_m, ig_resid] = ...
            eval_decomp_ge_fixedpoint_step(Params_SS0, P_cur, spec, m_idx, ge_opts_cur, endog_hh, Agg_SS0, ...
                h_fert_SS0, n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, zg_cur, pz_cur, ...
                ReturnFn, DFP, vfo_s1, simoptions, Regions, jDist_m, n_igm_iters);
        p_tgt1   = pack_decomp_ge_vector(P_raw1, Regions);
        f_cur1   = p_tgt1 - p_cur;
        s1_resid = max(abs(f_cur1) ./ max(1, abs(p_cur)));
        if it1 > 1 && s1_resid > 1.05 * r_prev1
            w_damp1 = max(0.35, 0.70 * w_damp1);
        elseif it1 > 1 && s1_resid < 0.70 * r_prev1
            w_damp1 = min(1.0, 1.20 * w_damp1);
        end
        r_prev1 = s1_resid;
        p_next1 = safeguarded_secant_ge_step(p_cur, f_cur1, p_prev1, f_prev1, w_damp1);
        p_prev1 = p_cur;
        f_prev1 = f_cur1;
        p_cur   = p_next1;
        P_cur   = unpack_decomp_ge_vector(P_raw1, Params_SS0, Regions, p_cur);
        if s1_resid < tol_pred
            break;
        end
    end
end
p_stage1 = p_cur;

% ---- STAGE 2: FULL GENDERED EXACT CORRECTOR (GenderCollapsePhases = []) ----
vfo_s2 = vfoptions;
if gender_on
    vfo_s2.GenderCollapsePhases = [];
end
s2_iters   = 0;
s2_resid   = Inf;
p_prev2    = [];
f_prev2    = [];
r_prev2    = Inf;
w_damp2    = 1.0;
max_s2_eff = max(1, max_s2 + max_s1 * double(skip_s1));
for it2 = 1:max_s2_eff
    s2_iters = it2;
    [P_raw2, zg_cur, pz_cur, V_m, Policy_m, StatDist_m, jDist_m, IG_Diag_m, Agg_m, ig_resid] = ...
        eval_decomp_ge_fixedpoint_step(Params_SS0, P_cur, spec, m_idx, ge_opts_cur, endog_hh, Agg_SS0, ...
            h_fert_SS0, n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, zg_cur, pz_cur, ...
            ReturnFn, DFP, vfo_s2, simoptions, Regions, jDist_m, max(60, n_igm_iters));
    p_tgt2   = pack_decomp_ge_vector(P_raw2, Regions);
    f_cur2   = p_tgt2 - p_cur;
    s2_resid = max(abs(f_cur2) ./ max(1, abs(p_cur)));
    if s2_resid < tol_final
        break;
    end
    if it2 > 1 && s2_resid > 1.05 * r_prev2
        w_damp2 = max(0.35, 0.70 * w_damp2);
    elseif it2 > 1 && s2_resid < 0.70 * r_prev2
        w_damp2 = min(1.0, 1.20 * w_damp2);
    end
    r_prev2 = s2_resid;
    p_next2 = safeguarded_secant_ge_step(p_cur, f_cur2, p_prev2, f_prev2, w_damp2);
    p_prev2 = p_cur;
    f_prev2 = f_cur2;
    p_cur   = p_next2;
    P_cur   = unpack_decomp_ge_vector(P_raw2, Params_SS0, Regions, p_cur);
end

P_IG       = P_cur;
z_grid_m   = zg_cur;
pi_z_m     = pz_cur;
p_stage2   = p_cur;
delta_p_p2 = max(abs(p_stage2 - p_stage1) ./ max(1, abs(p_stage1)));

if verbose_log
    fprintf('  [DIAG Step6 %s] Pattern C GE: S1=%d (res=%.2e) -> S2=%d (res=%.2e, dp_P2=%.2e)\n', ...
        p_code, s1_iters, s1_resid, s2_iters, s2_resid, delta_p_p2);
end

PC_Diag = struct( ...
    'Enabled',            true, ...
    'SkipStage1',         skip_s1, ...
    'Endog_HH_Factor_GE', endog_hh, ...
    'Prices_Init',        p_init, ...
    'Prices_Stage1',      p_stage1, ...
    'Prices_Stage2',      p_stage2, ...
    'Delta_p_P2_InfNorm', delta_p_p2, ...
    'Stage1_Iters',       s1_iters, ...
    'Stage2_Iters',       s2_iters, ...
    'Stage1_Residual',    s1_resid, ...
    'Stage2_Residual',    s2_resid, ...
    'GE_Predictor_Tol',   tol_pred, ...
    'GE_Final_Tol',       tol_final, ...
    'Aggregates',         Agg_m);
end


function [P_out, zg_out, pz_out, V_m, Policy_m, SD_m, jDist_m, IG_Diag_m, Agg_m, ig_resid] = ...
    eval_decomp_ge_fixedpoint_step(Params_SS0, P_in, spec, m_idx, ge_opts_base, endog_hh, Agg_SS0, ...
        h_fert_SS0, n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid0, pi_z0, zg_in, pz_in, ...
        ReturnFn, DFP, vfo_step, simoptions, Regions, jDist_in, n_ig_cap)

N_reg  = numel(Regions);
P_use  = P_in;
zg_out = zg_in;
pz_out = pz_in;

[V_m, Policy_m] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, zg_out, pz_out, ...
    ReturnFn, P_use, DFP, vfo_step, Regions);

HH_Cache = Precompute_HH_StationaryCache(Policy_m, n_d, n_a, n_z, N_j, d_grid, a_grid, pz_out, P_use, simoptions, Regions);
SD_m     = struct();
jDist_m  = jDist_in;
ig_resid = Inf;
for ig_it = 1:max(90, n_ig_cap)
    [SD_m, MM_m] = PushForward_HH_Dist(SD_m, jDist_m, HH_Cache, Regions);
    [jD_new, IG_Diag_m] = Build_IntergenTransitionMatrix(SD_m, Policy_m, V_m, ...
        n_d, n_a, n_z, d_grid, a_grid, zg_out, pz_out, P_use, Regions);
    ig_resid = max(cellfun(@(r) sum(abs(jD_new.(['HH_', r])(:) - jDist_m.(['HH_', r])(:))), Regions));
    jDist_m  = jD_new;
    if ig_resid < 1e-13
        break;
    end
end
[SD_m, MM_m] = PushForward_HH_Dist(SD_m, jDist_m, HH_Cache, Regions);

Agg_m = compute_decomp_hh_factor_aggregates(SD_m, Policy_m, n_d, n_a, n_z, d_grid, a_grid, zg_out, P_use, Regions);

P_ss0_step = Params_SS0;
if isfield(MM_m, 'Pupil_Cohort_Mass_Vec')
    P_ss0_step.Pupil_Cohort_Mass_Vec   = MM_m.Pupil_Cohort_Mass_Vec;
    P_ss0_step.Endog_HH_Pop_Shares_Vec = MM_m.HH_Pop_Shares(:)';
end

ge_opts = ge_opts_base;
if endog_hh && isstruct(Agg_SS0) && isfield(Agg_SS0, 'K_HH_Total')
    ge_opts.Endog_HH_GE = struct( ...
        'Active',    true, ...
        'K_rel',     Agg_m.K_HH_Total / max(1e-8, Agg_SS0.K_HH_Total), ...
        'L_rel_vec', (Agg_m.L_Cap_PerCap_Reg_Vec ./ max(1e-8, Agg_SS0.L_Cap_PerCap_Reg_Vec))', ...
        'H_rel_vec', (Agg_m.H_PerCap_Reg_Vec ./ max(1e-8, Agg_SS0.H_PerCap_Reg_Vec))');
end

[P_out, zg_out, pz_out] = Apply_Policy_Regime(P_ss0_step, spec, ...
    struct('Stage', 'GE', 'PhaseIdx', m_idx, 'z_grid', z_grid0, 'pi_z', pi_z0, 'GE_Opts', ge_opts));

h_fert_m  = compute_fertile_skill_means(SD_m, n_a, n_z, a_grid, P_use, Regions);
hpar_base = Params_SS0.h_par_mean;
P_out.h_par_mean = struct();
for r = 1:N_reg
    ht    = ['HH_', Regions{r}];
    hp0_r = 1.0;
    if isstruct(hpar_base) && isfield(hpar_base, ht), hp0_r = double(hpar_base.(ht));
    elseif isnumeric(hpar_base) && isscalar(hpar_base), hp0_r = double(hpar_base); end
    if n_ig_cap >= 3
        P_out.h_par_mean.(ht) = hp0_r * (h_fert_m(r) / max(1e-8, h_fert_SS0(r)));
    else
        P_out.h_par_mean.(ht) = hp0_r;
    end
end
if isfield(P_ss0_step, 'Enable_Educator_Supply_Wedge') && logical(P_ss0_step.Enable_Educator_Supply_Wedge)
    [P_out, Edu_Out]   = Eval_Educator_Workforce_Operator(P_out, struct('PhaseIdx', min(3, m_idx + 1)));
    Agg_m.Educator_Out = Edu_Out;
end
end


function p_next = safeguarded_secant_ge_step(p_cur, f_cur, p_prev, f_prev, w_damp)
if nargin < 5 || isempty(w_damp)
    w_damp = 1.0;
end
if isempty(p_prev) || isempty(f_prev)
    p_next = p_cur + w_damp .* f_cur;
    return;
end
df   = f_cur - f_prev;
dp   = p_cur - p_prev;
lam  = repmat(w_damp, size(p_cur));
mask = abs(df) > 1e-14 & abs(dp) > 1e-14;
lam_sec   = -dp(mask) ./ df(mask);
lam(mask) = min(1.25 * w_damp, max(0.25, lam_sec));
p_next    = p_cur + lam .* f_cur;
end


function p_vec = pack_decomp_ge_vector(P, Regions)
N_reg = numel(Regions);
w_v   = zeros(N_reg, 1);
Q_v   = zeros(N_reg, 1);
g1_v  = zeros(N_reg, 1);
g2_v  = zeros(N_reg, 1);
hp_v  = ones(N_reg, 1);
for r = 1:N_reg
    ht      = ['HH_', Regions{r}];
    w_v(r)  = mean(double(P.w_reg.(ht)(:)));
    Q_v(r)  = mean(double(P.Q_reg.(ht)(:)));
    g1_v(r) = double(P.G_ece_stage1.(ht));
    g2_v(r) = double(P.G_ece_stage2.(ht));
    if isfield(P, 'h_par_mean') && isstruct(P.h_par_mean) && isfield(P.h_par_mean, ht)
        hp_v(r) = double(P.h_par_mean.(ht));
    end
end
p_vec = [double(P.r); w_v; Q_v; g1_v; g2_v; hp_v];
end


function P = unpack_decomp_ge_vector(P_base, Params_SS0, Regions, p_vec)
P     = P_base;
N_reg = numel(Regions);
P.r   = double(p_vec(1));
super_age_m = 65.0;
if isfield(P, 'super_age') && ~isempty(P.super_age)
    super_age_m = double(P.super_age);
end
if super_age_m >= 65.0
    elder_time_mult = exp(-double(Params_SS0.eta_elder_whanau) * (super_age_m - 65.0));
else
    elder_time_mult = 1.0 + 0.16 * tanh((65.0 - super_age_m) / 1.8);
end
psup_mult_0 = min(1.15, max(0.50, double(P.p_super) / double(Params_SS0.p_super_whanau_ref)));

for r = 1:N_reg
    ht = ['HH_',   Regions{r}];
    ft = ['Firm_', Regions{r}];
    w_r  = double(p_vec(1 + r));
    Q_r  = double(p_vec(1 + N_reg + r));
    g1_r = double(p_vec(1 + 2 * N_reg + r));
    g2_r = double(p_vec(1 + 3 * N_reg + r));
    hp_r = double(p_vec(1 + 4 * N_reg + r));
    P.w_reg.(ht)        = w_r;
    P.w_reg.(ft)        = w_r;
    P.Q_reg.(ht)        = Q_r;
    P.G_ece_stage1.(ht) = g1_r;
    P.G_ece_stage2.(ht) = g2_r;
    P.G_ece.(ht)        = g1_r;
    P.h_par_mean.(ht)   = hp_r;

    Q_mult_r          = Q_r / max(1e-12, double(Params_SS0.Q_reg.(ht)));
    elder_home_mult   = min(1.35, max(0.50, psup_mult_0 * ((1.0 / max(1e-12, Q_mult_r)) ^ 0.35)));
    P.K_whanau.(ht)   = double(Params_SS0.K_whanau_base.(ht)) * elder_home_mult * elder_time_mult;
end
end


function Agg = compute_decomp_hh_factor_aggregates(SD, Policy, n_d, n_a, n_z, d_grid, a_grid, z_grid, Params, Regions)
N_reg     = numel(Regions);
J         = Params.J;
Jr_i      = min(J + 1, max(1, round(double(Params.Jr))));
j_wrk     = 1:max(1, Jr_i - 1);
gender_on = isfield(SD, ['HH_', Regions{1}, '_F']) && isfield(Policy, ['HH_', Regions{1}, '_F']);

reg_sh = Resolve_Effective_HH_Pop_Shares(Params, SD);
reg_sh = reshape(double(reg_sh), [N_reg, 1]);

K_F  = zeros(N_reg, 1); K_M  = zeros(N_reg, 1);
L_F  = zeros(N_reg, 1); L_M  = zeros(N_reg, 1);
LC_F = zeros(N_reg, 1); LC_M = zeros(N_reg, 1);
H_F  = zeros(N_reg, 1); H_M  = zeros(N_reg, 1);

if gender_on
    w_hh8 = reshape(double(SD.Gender_HH_Pop_Shares), [2 * N_reg, 1]);
    wF_r  = w_hh8(1:N_reg);
    wM_r  = w_hh8((N_reg + 1):(2 * N_reg));
    for r = 1:N_reg
        hb = ['HH_', Regions{r}];
        hf = [hb, '_F'];
        hm = [hb, '_M'];
        [K_F(r), L_F(r), H_F(r), LC_F(r)] = decomp_moments_one_type( ...
            SD.(hf), Policy.(hf), n_d.(hb), n_a.(hb), n_z.(hb), d_grid.(hb), a_grid.(hb), z_grid.(hb), Params.eta_age_F, j_wrk, J);
        [K_M(r), L_M(r), H_M(r), LC_M(r)] = decomp_moments_one_type( ...
            SD.(hm), Policy.(hm), n_d.(hb), n_a.(hb), n_z.(hb), d_grid.(hb), a_grid.(hb), z_grid.(hb), Params.eta_age_M, j_wrk, J);
    end
    denom_r   = max(1e-15, wF_r + wM_r);
    K_percap  = (wF_r .* K_F  + wM_r .* K_M)  ./ denom_r;
    L_percap  = (wF_r .* L_F  + wM_r .* L_M)  ./ denom_r;
    LC_percap = (wF_r .* LC_F + wM_r .* LC_M) ./ denom_r;
    H_percap  = (wF_r .* H_F  + wM_r .* H_M)  ./ denom_r;
    K_reg     = wF_r .* K_F + wM_r .* K_M;
    L_reg     = wF_r .* L_F + wM_r .* L_M;
    H_reg     = wF_r .* H_F + wM_r .* H_M;
else
    wF_r = reg_sh;
    wM_r = zeros(N_reg, 1);
    K_percap = zeros(N_reg, 1); L_percap = zeros(N_reg, 1); LC_percap = zeros(N_reg, 1); H_percap = zeros(N_reg, 1);
    for r = 1:N_reg
        hb = ['HH_', Regions{r}];
        [K_percap(r), L_percap(r), H_percap(r), LC_percap(r)] = decomp_moments_one_type( ...
            SD.(hb), Policy.(hb), n_d.(hb), n_a.(hb), n_z.(hb), d_grid.(hb), a_grid.(hb), z_grid.(hb), ones(1, J), j_wrk, J);
    end
    K_reg = reg_sh .* K_percap;
    L_reg = reg_sh .* L_percap;
    H_reg = reg_sh .* H_percap;
    K_F   = K_percap; L_F = L_percap; H_F = H_percap;
end

Agg = struct( ...
    'K_HH_Total',           sum(K_reg), ...
    'L_Eff_Total',          sum(L_reg), ...
    'H_Total',              sum(H_reg), ...
    'K_Reg_Vec',            K_reg, ...
    'L_Eff_Reg_Vec',        L_reg, ...
    'H_Reg_Vec',            H_reg, ...
    'K_PerCap_Reg_Vec',     K_percap, ...
    'L_PerCap_Reg_Vec',     L_percap, ...
    'L_Cap_PerCap_Reg_Vec', LC_percap, ...
    'H_PerCap_Reg_Vec',     H_percap, ...
    'Mean_Assets_F_ByReg',  K_F, ...
    'Mean_Assets_M_ByReg',  K_M, ...
    'Mean_Assets_F_Nat',    sum(wF_r .* K_F) / max(1e-15, sum(wF_r)), ...
    'Mean_Assets_M_Nat',    sum(wM_r .* K_M) / max(1e-15, sum(wM_r)), ...
    'Mean_EffLab_F_ByReg',  L_F, ...
    'Mean_EffLab_M_ByReg',  L_M, ...
    'Mean_Housing_F_ByReg', H_F, ...
    'Mean_Housing_M_ByReg', H_M);
end


function [K_mean, L_mean, H_mean, L_cap_mean] = decomp_moments_one_type(D_raw, Pol_raw, nd_v, na_v, nz_v, dg_raw, ag_raw, zg_raw, eta_vec, j_wrk, J)
n_a1 = na_v(1); n_h = na_v(2); n_th = na_v(3);
Nz   = prod(nz_v);
D5   = reshape(double(gather(D_raw)),   [n_a1, n_h, n_th, Nz, J]);
P6   = reshape(double(gather(Pol_raw)), [size(Pol_raw, 1), n_a1, n_h, n_th, Nz, J]);

ag   = double(gather(ag_raw));
a_v  = reshape(ag(1:n_a1), [n_a1, 1, 1, 1, 1]);
h_v  = reshape(ag((n_a1 + 1):(n_a1 + n_h)), [1, n_h, 1, 1, 1]);
dg   = double(gather(dg_raw));
l_v  = dg(1:nd_v(1));
z_v  = abs(reshape(double(gather(zg_raw)), [1, 1, 1, Nz, 1]));

K_mean = sum(D5 .* a_v, 'all');
H_mean = sum(D5 .* h_v, 'all');
L_acc  = 0;
LC_acc = 0;
eta_r  = reshape(double(eta_vec), [1, J]);
hz_4d  = reshape(h_v, [1, n_h, 1, 1]) .* reshape(z_v, [1, 1, 1, Nz]);
for jj = j_wrk
    l_idx  = max(1, min(nd_v(1), round(reshape(P6(1, :, :, :, :, jj), [n_a1, n_h, n_th, Nz]))));
    l_val  = reshape(l_v(l_idx), [n_a1, n_h, n_th, Nz]);
    Dj     = reshape(D5(:, :, :, :, jj), [n_a1, n_h, n_th, Nz]);
    L_acc  = L_acc  + eta_r(jj) * sum(Dj .* l_val .* hz_4d, 'all');
    LC_acc = LC_acc + eta_r(jj) * sum(Dj .* hz_4d, 'all');
end
L_mean     = L_acc;
L_cap_mean = LC_acc;
end


function v = get_decomp_opt(S, fn, def_v)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = double(S.(fn));
else
    v = def_v;
end
end


function Sub = build_gender_ce_subresult(ce_stage, ce_quint, ce_ten, ce_reg_cols)
Sub = struct( ...
    'CE_Stage',    ce_stage, ...
    'CE_Quint',    ce_quint, ...
    'CE_Tenure',   ce_ten, ...
    'CE_Ten',      ce_ten, ...
    'T1_Stage',    array2table(ce_stage, ...
        'RowNames', {'1_ShortRun_PE', '2_LongRun_GE_ExoSkills', '3_LongRun_GE_EndoIntergen'}, ...
        'VariableNames', ce_reg_cols), ...
    'T2_Quintile', array2table(ce_quint, ...
        'RowNames', {'Q1_Bottom20', 'Q2_LowMid', 'Q3_Middle', 'Q4_UpperMid', 'Q5_Top20'}, ...
        'VariableNames', ce_reg_cols), ...
    'T3_Tenure',   array2table(ce_ten, ...
        'RowNames', {'Young_Renters_Under65', 'Young_Homeowners_Under65', 'Older_Retirees_65Plus'}, ...
        'VariableNames', ce_reg_cols));
end


function [CE_Stage_s, CE_Quint_s, CE_Ten_s] = compute_gender_slice_ce_matrices( ...
    sex_tag, D_eff_s, V_SS0, V_PE_m, V_GE_Exo_m, V_m, ...
    StatDist_SS0, StatDist_m, jDist_SS0, jDist_m, IG_Diag_SS0, IG_Diag_m, ...
    n_a, n_z, a_grid, z_grid, Params_SS0, P_IG, Regions, exp_ce, s_post_rel)

N_reg      = numel(Regions);
CE_Stage_s = zeros(3, N_reg);
CE_Quint_s = zeros(5, N_reg);
CE_Ten_s   = zeros(3, N_reg);

IG0_s = IG_Diag_SS0;
if isfield(IG_Diag_SS0, 'BySex') && isfield(IG_Diag_SS0.BySex, sex_tag)
    IG0_s = IG_Diag_SS0.BySex.(sex_tag);
end
IGm_s = IG_Diag_m;
if isfield(IG_Diag_m, 'BySex') && isfield(IG_Diag_m.BySex, sex_tag)
    IGm_s = IG_Diag_m.BySex.(sex_tag);
end

for r_idx = 1:N_reg
    reg     = Regions{r_idx};
    hh_base = ['HH_', reg];
    hh_sex  = [hh_base, '_', sex_tag];

    if isfield(jDist_SS0, hh_sex)
        d0_j1 = double(gather(jDist_SS0.(hh_sex)(:)));
    else
        d0_j1 = double(gather(jDist_SS0.(hh_base)(:)));
    end
    if isfield(jDist_m, hh_sex)
        dm_j1 = double(gather(jDist_m.(hh_sex)(:)));
    else
        dm_j1 = double(gather(jDist_m.(hh_base)(:)));
    end
    N_st = numel(d0_j1);

    V0_mat  = reshape(double(gather(V_SS0.(hh_sex))),      N_st, Params_SS0.J);
    Vpe_mat = reshape(double(gather(V_PE_m.(hh_sex))),     N_st, Params_SS0.J);
    Vge_mat = reshape(double(gather(V_GE_Exo_m.(hh_sex))), N_st, Params_SS0.J);
    Vm_mat  = reshape(double(gather(V_m.(hh_sex))),        N_st, Params_SS0.J);

    V0_j1  = V0_mat(:, 1);
    Vpe_j1 = Vpe_mat(:, 1);
    Vge_j1 = Vge_mat(:, 1);
    Vm_j1  = Vm_mat(:, 1);

    m_v = isfinite(V0_j1) & isfinite(Vpe_j1) & isfinite(Vge_j1) & isfinite(Vm_j1);
    m0  = m_v & (d0_j1 > 0);
    mm  = m_v & (dm_j1 > 0);

    ev0     = sum(V0_j1(m0)  .* d0_j1(m0)) / sum(d0_j1(m0));
    ev_pe   = sum(Vpe_j1(m0) .* d0_j1(m0)) / sum(d0_j1(m0));
    ev_ge   = sum(Vge_j1(m0) .* d0_j1(m0)) / sum(d0_j1(m0));
    ev_ig_p = sum(Vm_j1(mm)  .* dm_j1(mm)) / sum(dm_j1(mm));

    priv_step = max(0.95, ((ev_ig_p / ev0) ^ exp_ce) / max(1e-8, (ev_ge / ev0) ^ exp_ce));
    dyn_mult  = priv_step;
    du_rel_r  = compute_regional_relational_surplus(IG0_s, IGm_s, Params_SS0, P_IG, reg, s_post_rel);
    rel_mult  = exp(du_rel_r);

    CE_Stage_s(1, r_idx) = 100.0 * (((ev_pe / ev0) ^ exp_ce) - 1.0);
    CE_Stage_s(2, r_idx) = 100.0 * (((ev_ge / ev0) ^ exp_ce) - 1.0);
    CE_Stage_s(3, r_idx) = 100.0 * ((((ev_ig_p / ev0) ^ exp_ce) * rel_mult) - 1.0);

    [CE_Quint_s(:, r_idx), CE_Ten_s(:, r_idx)] = compute_5d_quintile_and_tenure_ce( ...
        V0_mat, Vm_mat, StatDist_SS0.(hh_sex), StatDist_m.(hh_sex), ...
        n_a.(hh_base), n_z.(hh_base), a_grid.(hh_base), z_grid.(hh_base), ...
        Params_SS0, P_IG, hh_base, D_eff_s, exp_ce, dyn_mult, du_rel_r);
end
end
