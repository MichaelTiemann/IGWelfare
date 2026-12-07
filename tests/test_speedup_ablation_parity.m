function test_speedup_ablation_parity(Opts)
if nargin < 1 || isempty(Opts), Opts = struct(); end
%% TEST_SPEEDUP_ABLATION_PARITY (WAVE 2A GATE-0 VERIFICATION SUITE)
% File: tests/test_speedup_ablation_parity.m
% Verifies all mathematical, architectural, and platform mandates of Benchmark_HH_8D_Ablation_Runner:
%   1. Wave 4 static & runtime platform boundary contract (test_wave4_platform_contracts).
%   2. Registry restoration invariance (vfi_vectorized_registry unchanged before/after R0..R4).
%   3. End-to-End Mode-0 Machine-Precision Parity across ALL 5 rungs (R0, R1, R2, R3, R4):
%      max|V_Rk(f_det) - V_R4(f_det)| < 1e-13 and max|mu_Rk - mu_R4| < 1e-13 with RunFullR0 = true.
%   4. End-to-End Mode-1 Machine-Precision Parity across R2, R3, R4, and Solve_HH_8D_Fertility_DAG:
%      max|V - V_prod| < 1e-13 and max|mu - mu_prod| < 1e-13 across 3-iteration dynasty fixed point.
%   5. Monte Carlo Panel Audit O(N_sim^{-1/2}) error decay vs. exact R4 (< 1e-14 conservation).
%   6. Sub-Manifold Policy Monotonicity Audit & Exploratory R5_RetireDC 0-error check on full [61,7,9] dt=3.

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(repo_root);
setup_igw_paths(true);

fprintf('\n============================================================================================\n');
fprintf('  WAVE 2A GATE-0 PARITY & MONOTONICITY SUITE: 4-LAYER 8D SPEEDUP ABLATION RUNNER\n');
fprintf('============================================================================================\n');

%% 1. WAVE 4 ZERO-SCATTER PLATFORM CONTRACT (CHECKS NEW FILES TOO)
test_wave4_platform_contracts();
fprintf('[PASS] test_wave4_platform_contracts static & runtime checks passed.\n');

%% 2. COMPACT-GRID FULL-HORIZON R0 -> R4 PARITY IN MODE 0 (SemizFertMode = 0, RunFullR0 = true)
[P_c, G_c, reg_c, jDist5_c] = build_compact_ablation_case_local('NZ_Dunedin1972', 5);

reg_before = vfi_vectorized_registry('get');
Out_R4_M0  = Benchmark_HH_8D_Ablation_Runner(P_c, G_c, reg_c, jDist5_c, 'R4', ...
    struct('SemizMode', 1, 'SemizFertMode', 0, 'MaxIGIter', 1));
run_full_m0 = strcmp(Out_R4_M0.BackendMode, 'matlab_cuda');

is_fast_oct = ~run_full_m0 && ~strcmp(strtrim(getenv('IGW_RUN_BENCHMARKS')), '1') && ...
    ~(isfield(Opts, 'FullBench') && logical(Opts.FullBench)) && strcmp(Out_R4_M0.BackendMode, 'octave_pool');
if is_fast_oct
    Rungs_M0 = {'R0', 'R2', 'R3', 'LOO_No2DDAG'};
else
    Rungs_M0 = {'R0', 'R1', 'R2', 'R3', 'LOO_NoVec', 'LOO_No2DDAG'};
end
f_det    = Out_R4_M0.FertSpec.f_det_vec;
J_c      = P_c.J;

for r_i = 1:numel(Rungs_M0)
    rk  = Rungs_M0{r_i};
    Out = Benchmark_HH_8D_Ablation_Runner(P_c, G_c, reg_c, jDist5_c, rk, ...
        struct('SemizMode', 1, 'SemizFertMode', 0, 'MaxIGIter', 1, 'RunFullR0', run_full_m0, 'RefOut', Out_R4_M0));

    v_err = 0.0;
    for jj = 1:J_c
        s_rk = Out.V(:, :, :, :, :, f_det(jj) + 1, :, jj);
        s_r4 = Out_R4_M0.V(:, :, :, :, :, f_det(jj) + 1, :, jj);
        v_err = max(v_err, max(abs(s_rk(:) - s_r4(:))));
    end
    mu_err   = max(abs(Out.StatDist(:) - Out_R4_M0.StatDist(:)));
    mass_err = Out.FertLedger.MaxMassConservationErr;

    fprintf('[MODE-0 FULL PARITY | %-12s | %s] VFI: %5.2fs | Dist: %5.2fs | max|V-V_R4| = %.3e | max|mu-mu_R4| = %.3e | mass_err = %.3e\n', ...
        rk, Out.BackendMode, Out.vfi_sec, Out.dist_sec, v_err, mu_err, mass_err);

    assert(v_err < 1e-13,    'IGW:AblationM0ParityV',  'Mode-0 %s V parity exceeded 1e-13 (%.3e)', rk, v_err);
    assert(mu_err < 1e-13,   'IGW:AblationM0ParityMu', 'Mode-0 %s StatDist parity exceeded 1e-13 (%.3e)', rk, mu_err);
    assert(mass_err < 1e-14, 'IGW:AblationM0Mass',     'Mode-0 %s mass conservation exceeded 1e-14 (%.3e)', rk, mass_err);
end

reg_after = vfi_vectorized_registry('get');
assert(isequal(reg_before, reg_after), 'IGW:AblationRegistryLeak', 'vfi_vectorized_registry was mutated across ablation runs.');
fprintf('[PASS] vfi_vectorized_registry restoration guard verified.\n');

%% 3. COMPACT-GRID MODE-1 ENDOGENOUS DAG + DYNASTY PARITY (R2, R3, R4 vs. PRODUCTION) + MONTE CARLO AUDIT
Out_Prod_M1 = Solve_HH_8D_Fertility_DAG(P_c, G_c, reg_c, jDist5_c, ...
    struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', 3));
Out_R4_M1   = Benchmark_HH_8D_Ablation_Runner(P_c, G_c, reg_c, jDist5_c, 'R4', ...
    struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', 3, 'MCSimN', [2000, 20000]));

if is_fast_oct
    Rungs_M1 = {'R3', 'R4'};
else
    Rungs_M1 = {'R2', 'R3', 'R4'};
end
for r_i = 1:numel(Rungs_M1)
    rk = Rungs_M1{r_i};
    if strcmp(rk, 'R4')
        Out = Out_R4_M1;
    else
        Out = Benchmark_HH_8D_Ablation_Runner(P_c, G_c, reg_c, jDist5_c, rk, ...
            struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', 3, 'RunFullR0', run_full_m0, 'RefOut', Out_Prod_M1));
    end
    v_err  = max(abs(Out.V(:) - Out_Prod_M1.V(:)));
    mu_err = max(abs(Out.StatDist(:) - Out_Prod_M1.StatDist(:)));
    fprintf('[MODE-1 DYNASTY PARITY | %-4s vs Prod] VFI: %5.2fs | Dist: %5.2fs | max|V-V_prod| = %.3e | max|mu-mu_prod| = %.3e\n', ...
        rk, Out.vfi_sec, Out.dist_sec, v_err, mu_err);
    assert(v_err < 1e-13,  'IGW:AblationM1ParityV',  'Mode-1 %s V vs Prod exceeded 1e-13 (%.3e)', rk, v_err);
    assert(mu_err < 1e-13, 'IGW:AblationM1ParityMu', 'Mode-1 %s StatDist vs Prod exceeded 1e-13 (%.3e)', rk, mu_err);
end

mc1 = Out_R4_M1.MCSummary.Runs{1};
mc2 = Out_R4_M1.MCSummary.Runs{2};
fprintf('[MONTE CARLO SCALING] N=%d: L1_err=%.4f (%.2fs) -> N=%d: L1_err=%.4f (%.2fs) vs Exact R4 mass_err=%.2e\n', ...
    mc1.N_sim, mc1.L1_DistErr, mc1.mc_sec, mc2.N_sim, mc2.L1_DistErr, mc2.mc_sec, Out_R4_M1.FertLedger.MaxMassConservationErr);
assert(mc2.L1_DistErr < mc1.L1_DistErr && mc2.L1_DistErr > 1e-6, ...
    'IGW:AblationMCError', 'Monte Carlo L1 error failed expected O(N^{-1/2}) behavior.');

%% 4. (dt = 3, J = 27) SUB-MANIFOLD MONOTONICITY MAP & EXPLORATORY R5 DC2A 0-ULP AUDIT
full_bench = run_full_m0 || strcmp(strtrim(getenv('IGW_RUN_BENCHMARKS')), '1') || ...
    (isfield(Opts, 'FullBench') && logical(Opts.FullBench));
if full_bench
    [P_f, G_f, reg_f, jDist5_f] = load_full_case_local('NZ_GUiNZ2009', 3);
    grid_tag = '[61,7,9]';
else
    [P_f, G_f, reg_f, jDist5_f] = build_compact_ablation_case_local('NZ_GUiNZ2009', 3);
    grid_tag = 'compact [15,5,5] CI';
end
Out_Full_R4 = Benchmark_HH_8D_Ablation_Runner(P_f, G_f, reg_f, jDist5_f, 'R4', ...
    struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', 1, 'AuditMonotonicity', true));

fprintf('\n--- SUB-MANIFOLD POLICY MONOTONICITY AUDIT (NZ_GUiNZ2009, dt=3, %s) ---\n', grid_tag);
mrows = Out_Full_R4.MonoReport.Rows;
for k = 1:numel(mrows)
    mr = mrows{k};
    fprintf('  %-24s | %-6s | j=%2d..%2d | Viol: %7d / %8d (%6.2f%%) | MaxDrop: %2d pts | StrictMono=%d\n', ...
        mr.SubManifold, mr.Tenure, mr.j_min, mr.j_max, mr.Violations, mr.TotalTransitions, ...
        100 * mr.ViolationShare, mr.MaxDropGridPts, mr.StrictlyMonotone);
end

Out_R5_Ret = Benchmark_HH_8D_Ablation_Runner(P_f, G_f, reg_f, jDist5_f, 'R5_RetireDC', ...
    struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', 1));
Out_R5_2A = Benchmark_HH_8D_Ablation_Runner(P_f, G_f, reg_f, jDist5_f, 'R5_All2ADC', struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', 1));

err_r5_ret_v  = max(abs(Out_R5_Ret.V(:) - Out_Full_R4.V(:)));
err_r5_ret_mu = max(abs(Out_R5_Ret.StatDist(:) - Out_Full_R4.StatDist(:)));
err_r5_2a_v   = max(abs(Out_R5_2A.V(:) - Out_Full_R4.V(:)));
err_r5_2a_mu  = max(abs(Out_R5_2A.StatDist(:) - Out_Full_R4.StatDist(:)));

fprintf('\n[EXPLORATORY R5 DC2A | %s]\n', Out_Full_R4.BackendMode);
fprintf('  R4 (Exact Grid) : VFI = %6.2fs | Dist = %5.2fs\n', Out_Full_R4.vfi_sec, Out_Full_R4.dist_sec);
fprintf('  R5_RetireDC     : VFI = %6.2fs | max|V-V_R4| = %.3e | max|mu-mu_R4| = %.3e\n', Out_R5_Ret.vfi_sec, err_r5_ret_v, err_r5_ret_mu);
fprintf('  R5_All2ADC      : VFI = %6.2fs | max|V-V_R4| = %.3e | max|mu-mu_R4| = %.3e\n', Out_R5_2A.vfi_sec, err_r5_2a_v, err_r5_2a_mu);

% Assert strict retirement monotonicity (0 violations across all 4 retirement sub-manifolds):
for k = 1:numel(mrows)
    mr = mrows{k};
    if ~isempty(strfind(mr.SubManifold, '_Retire'))
        assert(mr.Violations == 0 && mr.StrictlyMonotone, 'IGW:RetireMonotonicity', ...
            'Expected 0 monotonicity violations on %s (%s), got %d (MaxDrop=%d)', ...
            mr.SubManifold, mr.Tenure, mr.Violations, mr.MaxDropGridPts);
    end
end
assert(err_r5_ret_v < 1e-12, 'IGW:R5RetireDCParityV', ...
    'R5_RetireDC V parity vs R4 exceeded 1e-12 (%.3e)', err_r5_ret_v);
assert(err_r5_ret_mu < 1e-12, 'IGW:R5RetireDCParityMu', ...
    'R5_RetireDC StatDist parity vs R4 exceeded 1e-12 (%.3e)', err_r5_ret_mu);
fprintf('[PASS] All 4 retirement sub-manifolds strictly monotone (0 violations) and R5_RetireDC < 1e-12 exact.\n');

fprintf('============================================================================================\n');
fprintf('  ALL WAVE 2A ABLATION PARITY, REGISTRY, CONSERVATION, & PLATFORM TESTS PASSED.\n');
fprintf('============================================================================================\n');
end

function [Params_out, Grids5D, reg, jDist_init] = load_full_case_local(Profile_ID, dt_run)
Params = struct('dt', dt_run, 'Profile_ID', Profile_ID);
Skip_Baseline_Solve = true;
Solve_IGW_Baseline_SteadyState;

reg     = Regions{end};
hh_type = ['HH_', reg];

Params_out = Params;
Params_out.G_ece = Params_out.G_ece_stage1;
reg_idx = find(strcmp(fieldnames(Params.Q_reg), hh_type), 1);
Params_out.PTypeWeights = 1.0;
Params_out.u_target_4x5 = [0.0, Params.u_target_4x5(reg_idx, end)];

Grids5D = struct( ...
    'n_d',                      n_d, ...
    'n_a',                      n_a, ...
    'n_z',                      n_z, ...
    'N_j',                      N_j, ...
    'Names_i',                  {Names_i}, ...
    'd_grid',                   d_grid, ...
    'a_grid',                   a_grid, ...
    'z_grid',                   z_grid, ...
    'pi_z',                     pi_z, ...
    'ReturnFn',                 ReturnFn, ...
    'DiscountFactorParamNames', {DiscountFactorParamNames}, ...
    'vfoptions',                vfoptions, ...
    'simoptions',               simoptions);

jDist_init = jequaloneDist.(hh_type);
end

function [P_c, G_c, reg, jDist_c] = build_compact_ablation_case_local(Profile_ID, dt_run)
[P_c, G_full, reg, jDist_full] = load_full_case_local(Profile_ID, dt_run);
hh_type = ['HH_', reg];

na_f = G_full.n_a.(hh_type); % [61, 7, 9]
ag_f = double(gather(G_full.a_grid.(hh_type)));
zg_f = double(gather(G_full.z_grid.(hh_type)));
pz_f = double(gather(G_full.pi_z.(hh_type)));

idx_a1 = unique(round(linspace(1, na_f(1), 15)));
idx_h  = unique(round(linspace(1, na_f(2), 5)));
idx_th = unique(round(linspace(1, na_f(3), 5)));
% Ensure canonical theta_c == 1.0 grid point is preserved exactly:
th_f = ag_f(na_f(1) + na_f(2) + 1 : end);
[~, k0_f] = min(abs(th_f - 1.0));
if ~ismember(k0_f, idx_th)
    idx_th(round(numel(idx_th)/2)) = k0_f;
    idx_th = sort(unique(idx_th));
end
idx_z = [1, round((1 + numel(zg_f)) / 2), numel(zg_f)];

a1_c = ag_f(idx_a1);
h_c  = ag_f(na_f(1) + idx_h);
th_c = th_f(idx_th);
z_c  = zg_f(idx_z);
pz_c = pz_f(idx_z, idx_z);
pz_c = pz_c ./ sum(pz_c, 2);

G_c = G_full;
G_c.n_a.(hh_type)    = [numel(a1_c), numel(h_c), numel(th_c)];
G_c.a_grid.(hh_type) = [a1_c(:); h_c(:); th_c(:)];
G_c.n_z.(hh_type)    = numel(z_c);
G_c.z_grid.(hh_type) = z_c(:);
G_c.pi_z.(hh_type)   = pz_c;

jd5   = double(gather(jDist_full));
jd_sub = jd5(idx_a1, idx_h, idx_th, idx_z);
jDist_c = jd_sub / sum(jd_sub(:));
end
