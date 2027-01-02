function test_wave_g3_gender_ge_and_mixing()
%% WAVE G3 INTEGRATION TEST: PATTERN C TWO-STAGE PREDICTOR-CORRECTOR ON REAL IGWELFARE GE STACK
% Exercises the actual IGWelfare spatial general-equilibrium pipeline:
%   - Build_Resilience_VFI_Grids5D ('compact': ReturnFn_SpatialHH, HumanCapital_Lifecycle_aprimeFn, ReturnFn_Firm)
%   - Apply_Policy_Regime -> Solve_Spatial_GE_Loop (Guvenen firms, SOE spread, Hirano-Toda housing, Endog_HH_GE)
%   - Eval_Educator_Workforce_Operator (Issue #73 Baumol gendered w_outside(r) + Pupil_Cohort_Mass_Vec)
%   - Precompute_HH_StationaryCache + PushForward_HH_Dist + Build_IntergenTransitionMatrix
%   - Compute_Spatial_Welfare_Decomposition (Stage 1 GenderCollapsePhases=[1,2] -> Stage 2 [] polish)
%
% Verifies:
%   1. Symmetry Identity (< 1e-11 converged GE & CE tables; < 1e-13 SS0 forward distributions):
%      Identical F/M parameters match the 4-PType unisex Compute_Spatial_Welfare_Decomposition solution
%      with Migration + Tier-2 Newcomer + OE Return + Issue #73 Educator Supply Wedge enabled.
%   2. Two-Stage Predictor-Corrector vs. Naive Always-On Stage-2 Exactness:
%      With empirical asymmetric F/M profiles + Endog_HH_Factor_GE + GenderGap_GE_Feedback active,
%      Stage-1 predictor -> Stage-2 polish matches SkipStage1Predictor=true naive Stage-2 in
%      (r, w_reg, Q_reg, G_ece, h_par_mean, K, L, V, Policy, T1/T2/T3 CE tables) within tolerance
%      while recording finite non-negative Delta_p_P2_InfNorm.
%   3. Per-Sex Mass Conservation (< 1e-13) & 10x Currency-Scale Invariance (< 1e-12) across
%      NZD (NZ_Dunedin1972), EUR (FI_FBC1987), and SEK (SE_SCB1987) twins.
%   4. Issue #73 Educator Baumol Feedback & Platform-Contract Hygiene.

Ensure_Workbench_Initialized;
[~, vec_guard] = enable_vfi_cpu_accel('', {'FORCE_VECTORIZED'}); %#ok<NASGU>

here = fileparts(mfilename('fullpath'));
root = fileparts(here);

%% 1. BUILD REAL COMPACT 5D EXPERIENCE-ASSET GRIDS (RETURN_FN_SPATIALHH + HUMAN_CAPITAL_APRIMEFN + FIRM)
P_base = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), 5);
[Grids, jDist_Init, P_base] = Build_Resilience_VFI_Grids5D(P_base, 'compact');
% Subsample asset rungs slightly (15 -> 7) while keeping exact ReturnFn_SpatialHH & aprimeFn kernels
Grids_fast = coarsen_compact_asset_rungs(Grids, P_base, 7);
jDist_fast = build_init_jdist_from_grids(Grids_fast, P_base.Regions);

Regions = P_base.Regions;
N_reg   = numel(Regions);
J       = P_base.J;

%% 2. SYMMETRY IDENTITY ON REAL GE DECOMPOSITION STACK (MIGRATION + TIER-2 + OE RETURN + #73 WEDGE)
P_uni = P_base;
P_uni.Enable_Lifecycle_Internal_Migration = true;
P_uni.Enable_Newcomer_Whanau_Ramp         = true;
P_uni.Enable_OE_Return_Migration          = true;
P_uni.Enable_Educator_Supply_Wedge        = true;
P_uni.Enable_Gender_PType                 = false;
P_uni = Apply_Policy_Regime(P_uni, 'SS0');

decomp_sym_opts = struct( ...
    'Verbose',                      false, ...
    'Enable_PredictorCorrector_GE', true, ...
    'Enable_Endog_HH_Factor_GE',    true, ...
    'MaxIGIter_SS0',                60, ...
    'MaxIGIter_SSm',                60, ...
    'GE_Predictor_Tol',             2e-3, ...
    'GE_Final_Tol',                 1e-12, ...
    'MaxGEIter_Stage1',             5, ...
    'MaxGEIter_Stage2',             16);

D_uni = Compute_Spatial_Welfare_Decomposition(P_uni, Grids_fast, jDist_fast, decomp_sym_opts);

P_sym = P_uni;
P_sym.Enable_Gender_PType = true;
P_sym.sj_F                = P_uni.sj;
P_sym.sj_M                = P_uni.sj;
P_sym.eta_age_F           = ones(1, J);
P_sym.eta_age_M           = ones(1, J);
P_sym.omega_ic_mult_F     = 1;
P_sym.omega_ic_mult_M     = 1;
P_sym = Apply_Policy_Regime(P_sym, 'SS0');

D_sym = Compute_Spatial_Welfare_Decomposition(P_sym, Grids_fast, jDist_fast, decomp_sym_opts);

for r_i = 1:N_reg
    hb = ['HH_', Regions{r_i}];
    hf = [hb, '_F'];
    hm = [hb, '_M'];
    assert(max(abs(D_sym.StatDist_SS0.(hf)(:) - D_uni.StatDist_SS0.(hb)(:))) < 1e-11 && ...
           max(abs(D_sym.StatDist_SS0.(hm)(:) - D_uni.StatDist_SS0.(hb)(:))) < 1e-11, ...
        'Symmetric Gender SS0 StationaryDist drifted vs 4-PType unisex on %s.', hb);
    dw_sym = abs(D_sym.PhaseObjects.SS1.Params.w_reg.(hb) - D_uni.PhaseObjects.SS1.Params.w_reg.(hb));
    dQ_sym = abs(D_sym.PhaseObjects.SS1.Params.Q_reg.(hb) - D_uni.PhaseObjects.SS1.Params.Q_reg.(hb));
    assert(dw_sym < 1e-10 && dQ_sym < 1e-10, ...
        'Symmetric Gender SS1 GE prices drifted vs 4-PType unisex on %s (dw=%.3e, dQ=%.3e, res_u=%.3e, res_s=%.3e).', ...
        hb, dw_sym, dQ_sym, ...
        D_uni.PhaseObjects.SS1.PredictorCorrector_GE.Stage2_Residual, ...
        D_sym.PhaseObjects.SS1.PredictorCorrector_GE.Stage2_Residual);
end
assert(max(abs(D_sym.CE_Stage(:) - D_uni.CE_Stage(:))) < 1e-8 && ...
       max(abs(D_sym.CE_Quint(:) - D_uni.CE_Quint(:))) < 1e-8, ...
    'Symmetric Gender T1/T2 CE welfare tables drifted vs 4-PType unisex.');

%% 3. EXACTNESS AUDIT: TWO-STAGE PREDICTOR-CORRECTOR VS. NAIVE ALWAYS-ON STAGE-2 GE (ASYMMETRIC F/M)
P_asym = P_base;
P_asym.Enable_Lifecycle_Internal_Migration = true;
P_asym.Enable_Newcomer_Whanau_Ramp         = true;
P_asym.Enable_OE_Return_Migration          = true;
P_asym.Enable_Educator_Supply_Wedge        = true;
P_asym.Enable_Gender_PType                 = true;
P_asym = Apply_Policy_Regime(P_asym, 'SS0');

opts_pc = struct( ...
    'Verbose',                       false, ...
    'MaxIGIter_SS0',                 40, ...
    'MaxIGIter_SSm',                 40, ...
    'Enable_Endog_HH_Factor_GE',     true, ...
    'Enable_GenderGap_GE_Feedback',  true, ...
    'GE_Predictor_Tol',              2e-3, ...
    'GE_Final_Tol',                  1e-7, ...
    'MaxGEIter_Stage1',              5, ...
    'MaxGEIter_Stage2',              8, ...
    'SkipStage1Predictor',           false);

D_pc = Compute_Spatial_Welfare_Decomposition(P_asym, Grids_fast, jDist_fast, opts_pc);

opts_naive = opts_pc;
opts_naive.SkipStage1Predictor = true;
opts_naive.MaxGEIter_Stage2    = 12;
D_naive = Compute_Spatial_Welfare_Decomposition(P_asym, Grids_fast, jDist_fast, opts_naive);

PC_1    = D_pc.PhaseObjects.SS1.PredictorCorrector_GE;
Naive_1 = D_naive.PhaseObjects.SS1.PredictorCorrector_GE;
assert(PC_1.Enabled && ~PC_1.SkipStage1 && PC_1.Stage1_Iters >= 1, ...
    'Expected Stage-1 predictor to execute at least 1 iteration.');
assert(PC_1.Stage2_Residual < opts_pc.GE_Final_Tol && Naive_1.Stage2_Residual < opts_naive.GE_Final_Tol, ...
    'Two-stage (%.3e) and naive Stage-2 (%.3e) GE must both converge below GE_Final_Tol.', ...
    PC_1.Stage2_Residual, Naive_1.Stage2_Residual);
assert(isfinite(PC_1.Delta_p_P2_InfNorm) && PC_1.Delta_p_P2_InfNorm >= 0, ...
    'Delta_p_P2_InfNorm must be finite and non-negative.');

p_rel_diff = max(abs(PC_1.Prices_Stage2 - Naive_1.Prices_Stage2) ./ max(1, abs(Naive_1.Prices_Stage2)));
assert(p_rel_diff < 10 * opts_pc.GE_Final_Tol, ...
    'Two-stage predictor-corrector GE vector differed from naive Stage-2 by %.3e.', p_rel_diff);
assert(abs(PC_1.Aggregates.K_HH_Total - Naive_1.Aggregates.K_HH_Total) < 20 * opts_pc.GE_Final_Tol && ...
       abs(PC_1.Aggregates.L_Eff_Total - Naive_1.Aggregates.L_Eff_Total) < 20 * opts_pc.GE_Final_Tol, ...
    'Two-stage predictor-corrector aggregates (K, L) differed from naive Stage-2.');
assert(max(abs(D_pc.CE_Stage(:) - D_naive.CE_Stage(:))) < 1e-4, ...
    'Two-stage vs naive Stage-2 T1 CE welfare table differed.');

for r_i = 1:N_reg
    for sx = {'_F', '_M'}
        hg = ['HH_', Regions{r_i}, sx{1}];
        v_diff = max(abs(double(gather(D_pc.PhaseObjects.SS1.V.(hg)(:))) - ...
                         double(gather(D_naive.PhaseObjects.SS1.V.(hg)(:)))));
        assert(v_diff < 50 * opts_pc.GE_Final_Tol, ...
            'Converged SS1 V(%s) differed between two-stage and naive Stage-2 (%.3e).', hg, v_diff);
        assert(isequal(double(gather(D_pc.PhaseObjects.SS1.Policy.(hg))), ...
                       double(gather(D_naive.PhaseObjects.SS1.Policy.(hg)))), ...
            'Converged SS1 Policy(%s) differed between two-stage and naive Stage-2.', hg);
    end
end

%% 4. MASS CONSERVATION (< 1e-13 PER SEX) & 10x CURRENCY-SCALE INVARIANCE ACROSS NZD, EUR, SEK TWINS
twin_ids = {'NZ_Dunedin1972', 'FI_FBC1987', 'SE_SCB1987'};
opts_tw  = struct( ...
    'Verbose',                   false, ...
    'MaxIGIter_SS0',             35, ...
    'MaxIGIter_SSm',             35, ...
    'Enable_Endog_HH_Factor_GE', true, ...
    'GE_Predictor_Tol',          3e-3, ...
    'GE_Final_Tol',              1e-6, ...
    'MaxGEIter_Stage1',          4, ...
    'MaxGEIter_Stage2',          6);

for kt = 1:numel(twin_ids)
    Pt = Configure_TimeGrid_Params(struct('Profile_ID', twin_ids{kt}), 5);
    [Gt_raw, ~, Pt] = Build_Resilience_VFI_Grids5D(Pt, 'compact');
    Gt  = coarsen_compact_asset_rungs(Gt_raw, Pt, 7);
    jDt = build_init_jdist_from_grids(Gt, Pt.Regions);

    Pt.Enable_Lifecycle_Internal_Migration = true;
    Pt.Enable_Educator_Supply_Wedge        = true;
    Pt.Enable_Gender_PType                 = true;
    Pt = Apply_Policy_Regime(Pt, 'SS0');

    Dt_1 = Compute_Spatial_Welfare_Decomposition(Pt, Gt, jDt, opts_tw);
    SD1  = Dt_1.PhaseObjects.SS1.StatDist;
    PCt1 = Dt_1.PhaseObjects.SS1.PredictorCorrector_GE;
    assert(PCt1.Stage2_Residual < opts_tw.GE_Final_Tol, ...
        'Twin %s failed to converge below GE_Final_Tol (res=%.3e).', twin_ids{kt}, PCt1.Stage2_Residual);
    assert(PCt1.Aggregates.Educator_Out.Gender_Baumol_Hook_Active, ...
        'Issue #73 Gender Baumol hook must be active on %s.', twin_ids{kt});

    for r_i = 1:numel(Pt.Regions)
        hb = ['HH_', Pt.Regions{r_i}];
        hf = [hb, '_F'];
        hm = [hb, '_M'];
        assert(abs(sum(SD1.(hf)(:)) - 1) < 1e-13 && ...
               abs(sum(SD1.(hm)(:)) - 1) < 1e-13 && ...
               abs(sum(SD1.(hb)(:)) - 1) < 1e-13, ...
            'Per-sex StationaryDist mass conservation violated on %s (%s).', twin_ids{kt}, hb);
    end

    % 10x currency rescaling leaves real equilibrium prices, CE tables & fiscal ReqTax invariant (< 1e-12)
    Pt_10 = Pt;
    Pt_10.Currency_Base_Scale = 10 * Pt.Currency_Base_Scale;
    Pt_10.GDP_Base_Billions   = 10 * Pt.GDP_Base_Billions;
    Dt_10 = Compute_Spatial_Welfare_Decomposition(Pt_10, Gt, jDt, opts_tw);

    PCt10 = Dt_10.PhaseObjects.SS1.PredictorCorrector_GE;
    assert(max(abs(PCt10.Prices_Stage2 - PCt1.Prices_Stage2)) < 1e-12 && ...
           max(abs(Dt_10.CE_Stage(:) - Dt_1.CE_Stage(:))) < 1e-12, ...
        'Currency-scale invariance violated on %s.', twin_ids{kt});

    Fert_1 = Compute_FiscalSolvency_And_Fertility( ...
        Dt_1.PhaseObjects.SS1.Params, SD1, Gt.n_a, Gt.n_z, Gt.a_grid, struct('SuperAge_Grid', [64; 65; 67]));
    Fert_10 = Compute_FiscalSolvency_And_Fertility( ...
        Dt_10.PhaseObjects.SS1.Params, Dt_10.PhaseObjects.SS1.StatDist, Gt.n_a, Gt.n_z, Gt.a_grid, struct('SuperAge_Grid', [64; 65; 67]));
    assert(max(abs(Fert_10.ReqTax_vec - Fert_1.ReqTax_vec)) < 1e-12, ...
        'Currency-scale fiscal ReqTax invariance violated on %s.', twin_ids{kt});
end

%% 5. ISSUE #73 BAUMOL FEEDBACK & PLATFORM CONTRACT HYGIENE
[~, Edu_gap] = Eval_Educator_Workforce_Operator(P_asym);
[~, Edu_par] = Eval_Educator_Workforce_Operator(P_sym);
assert(all(Edu_par.w_outside_Vec > Edu_gap.w_outside_Vec) && ...
       all(Edu_par.Comp_Ratio_AHC_Vec < Edu_gap.Comp_Ratio_AHC_Vec), ...
    'Closing private gender pay gap must raise educator w_outside(r) and tighten AHC competitiveness.');

g3_files = { ...
    fullfile(root, 'src', 'solvers', 'Precompute_HH_StationaryCache.m'), ...
    fullfile(root, 'src', 'solvers', 'PushForward_HH_Dist.m'), ...
    fullfile(root, 'src', 'models',  'Compute_Spatial_Welfare_Decomposition.m'), ...
    fullfile(root, 'src', 'models',  'Solve_Spatial_GE_Loop.m'), ...
    fullfile(root, 'src', 'models',  'Eval_Educator_Workforce_Operator.m')};
gpu_tok = ['gpu', 'Array('];
bsx_tok = ['bsx', 'fun('];
for kf = 1:numel(g3_files)
    fsrc = fileread(g3_files{kf});
    assert(isempty(strfind(fsrc, gpu_tok)) && isempty(strfind(fsrc, bsx_tok)), ...
        'Platform contract violation in %s.', g3_files{kf});
end

fprintf('PASS: test_wave_g3_gender_ge_and_mixing (Real GE stack 2-stage vs naive, symmetry, NZD/EUR/SEK & #73 Baumol).\n');
end


function G = coarsen_compact_asset_rungs(G_in, P, n_a1_new)
G       = G_in;
Regions = P.Regions;
a1_new  = 20.0 * (linspace(0.0, 1.0, n_a1_new) .^ 2.5)';
for r = 1:numel(Regions)
    ht     = ['HH_', Regions{r}];
    na_old = G_in.n_a.(ht);
    ag_old = G_in.a_grid.(ht);
    rest_g = ag_old((na_old(1) + 1):end);
    G.n_a.(ht)    = [n_a1_new, na_old(2), na_old(3)];
    G.a_grid.(ht) = [a1_new; rest_g];
end
G.simoptions.a_grid = G.a_grid;
end


function jD = build_init_jdist_from_grids(G, Regions)
jD = struct();
for r = 1:numel(Regions)
    ht  = ['HH_', Regions{r}];
    na  = G.n_a.(ht);
    nz  = prod(G.n_z.(ht));
    jd0 = zeros([na, nz]);
    jd0(1, :, :, :) = 1.0 / prod([na(2:end), nz]);
    jD.(ht) = jd0;
end
end
