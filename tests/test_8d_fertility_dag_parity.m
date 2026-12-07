function test_8d_fertility_dag_parity(Opts)
if nargin < 1 || isempty(Opts), Opts = struct(); end
%% TEST_8D_FERTILITY_DAG_PARITY (WAVE F1 GATE-0 VERIFICATION SUITE)
% Verifies all Wave F1 architectural, mathematical, and platform mandates:
%   1. Wave 4 zero-scatter platform contract (test_wave4_platform_contracts).
%   2. Mode-0 IEEE-754 Parity (Proposition 2, Document 2D Section 4.2):
%      max|V8(f_det(j)) - V7| < 1e-13 and max|mu8_marg - mu7| < 1e-13 across both
%      NZ_Dunedin1972 and FI_FBC1987 at both dt = 5 and dt = 3 (with SemizMode = 1).
%   3. Exact forward Chapman-Kolmogorov probability mass conservation < 1e-14 across all ages.
%   4. Mode-1 Endogenous 8D Fertility DAG smoke & demographic accounting audit (dt = 5):
%      verifies finite V8, mass conservation < 1e-14, and interior Omega_unplan & Omega_childless.

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(repo_root);
setup_igw_paths(true);

fprintf('\n====================================================================================\n');
fprintf('  WAVE F1 GATE-0 VERIFICATION: 8D (j, f) FERTILITY DAG vs. 7D [TENURE, HEALTH]\n');
fprintf('====================================================================================\n');

%% 1. PLATFORM BOUNDARY AUDIT
test_wave4_platform_contracts();
fprintf('[PASS] test_wave4_platform_contracts static & runtime backend checks passed.\n');

%% 2. MODE-0 MACHINE-PRECISION PARITY ACROSS PROFILES (NZ & FINLAND) AND RESOLUTIONS (dt = 5 & dt = 3)
Backend    = Resolve_Compute_Backend();
full_sweep = Backend.UseGPU || strcmp(strtrim(getenv('IGW_RUN_BENCHMARKS')), '1') || ...
    (isfield(Opts, 'FullSweep') && logical(Opts.FullSweep));
Cases = { ...
    'NZ_Dunedin1972', 5; ...
    'FI_FBC1987',     5; ...
    'NZ_Dunedin1972', 3; ...
    'FI_FBC1987',     3};

for c = 1:size(Cases, 1)
    prof_id = Cases{c, 1};
    dt_val  = Cases{c, 2};
    if full_sweep
        [P_c, G_c, reg_c, jDist5_c] = load_single_region_case_local(prof_id, dt_val);
    else
        [P_c, G_c, reg_c, jDist5_c] = load_compact_region_case_local(prof_id, dt_val);
    end

    Out7 = Solve_HH_7D_SemiExo_SteadyState(P_c, G_c, reg_c, jDist5_c, struct('SemizMode', 1, 'MaxIGIter', 1));
    Out8 = Solve_HH_8D_Fertility_DAG(P_c, G_c, reg_c, jDist5_c, struct('SemizMode', 1, 'SemizFertMode', 0, 'MaxIGIter', 1));

    J_c      = P_c.J;
    f_det    = Out8.FertSpec.f_det_vec;
    V8_slice = zeros(size(Out7.V));
    for jj = 1:J_c
        V8_slice(:, :, :, :, :, :, jj) = reshape(Out8.V(:, :, :, :, :, f_det(jj) + 1, :, jj), size(Out7.V(:, :, :, :, :, :, jj)));
    end

    max_v_err    = max(abs(V8_slice(:) - Out7.V(:)));
    mu8_marg7    = reshape(sum(Out8.StatDist, 6), size(Out7.StatDist));
    max_mu_err   = max(abs(mu8_marg7(:) - Out7.StatDist(:)));
    mass_err_max = Out8.FertLedger.MaxMassConservationErr;

    fprintf('[MODE-0 PARITY | %-14s | dt=%d (J=%2d, %-14s)] 7D: %5.2fs | 8D DAG: %5.2fs | max|V8-V7| = %.3e | max|mu8-mu7| = %.3e | mass_err = %.3e\n', ...
        prof_id, dt_val, J_c, reg_c, Out7.vfi_sec, Out8.vfi_sec, max_v_err, max_mu_err, mass_err_max);

    assert(max_v_err < 1e-13, 'IGW:WaveF1ParityV', ...
        'Mode-0 V8 vs V7 parity exceeded 1e-13 on %s dt=%d (%.3e)', prof_id, dt_val, max_v_err);
    assert(max_mu_err < 1e-13, 'IGW:WaveF1ParityMu', ...
        'Mode-0 mu8 vs mu7 parity exceeded 1e-13 on %s dt=%d (%.3e)', prof_id, dt_val, max_mu_err);
    assert(mass_err_max < 1e-14, 'IGW:WaveF1MassConservation', ...
        'Forward Kolmogorov mass conservation exceeded 1e-14 on %s dt=%d (%.3e)', prof_id, dt_val, mass_err_max);
end

%% 3. MODE-1 ENDOGENOUS FERTILITY DAG SMOKE, RETIREMENT MONOTONICITY, & LEDGER INTEGRITY AUDIT
dt_m1 = 3;
if full_sweep
    ig_m1 = 3;
    [P_nz_m1, G_nz_m1, reg_nz_m1, jDist5_nz_m1] = load_single_region_case_local('NZ_Dunedin1972', dt_m1);
else
    ig_m1 = 2;
    [P_nz_m1, G_nz_m1, reg_nz_m1, jDist5_nz_m1] = load_compact_region_case_local('NZ_Dunedin1972', dt_m1);
end
Out8_M1 = Solve_HH_8D_Fertility_DAG(P_nz_m1, G_nz_m1, reg_nz_m1, jDist5_nz_m1, struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', ig_m1));
FL = Out8_M1.FertLedger;

% Verify HSZ retirement asset-test monotonicity (zero downward aprime drops across ia = 2..n_a1 in full retirement):
dt_v   = Out8_M1.P_reg.dt;
Jr_v   = Out8_M1.P_reg.Jr;
J_v    = size(Out8_M1.Policy, 9);
sup_yr = 20.0 + (Jr_v - 1.0) * dt_v;
j_ret  = find((20.0 + ((1:J_v) - 1.0) * dt_v >= 65.0 - 1e-4) & (((20.0 + (1:J_v) * dt_v) - sup_yr) / dt_v >= 0.999));
ap_ret = Out8_M1.Policy(6, :, :, 1, :, :, [1, 4], :, j_ret);
daf    = diff(ap_ret, 1, 2);
max_ret_drop = max([0; -daf(:)]);

fprintf('[MODE-1 ENDOGENOUS 8D DAG | NZ_Dunedin1972 | dt=%d (%s)] VFI: %.2fs | Births: %.3f | Unplanned: %5.1f%% | Childless: %5.1f%% | MeanAge: %4.1fy | ret_drop=%d | mass_err=%.3e\n', ...
    dt_m1, reg_nz_m1, Out8_M1.vfi_sec, FL.TotalBirthRateCohort, 100 * FL.Omega_unplan, 100 * FL.Omega_childless, FL.MeanAgeFirstBirth, max_ret_drop, FL.MaxMassConservationErr);

assert(max_ret_drop == 0, 'IGW:RetirementMonotonicity', ...
    'Retirement aprime policy exhibited downward cliff of %d grid points (expected 0 under HSZ asset test)', max_ret_drop);
assert(FL.MaxMassConservationErr < 1e-14, 'IGW:WaveF1Mode1Mass', 'Mode-1 mass conservation failed (%.3e)', FL.MaxMassConservationErr);
assert(abs(sum(FL.M_launch_theta) - 1.0) < 1e-13, 'IGW:WaveF1LaunchMass', 'Launch skill distribution failed to sum to 1');
if full_sweep
    assert(FL.Omega_childless >= 0.15 && FL.Omega_childless <= 0.21, 'IGW:WaveF2ChildlessTarget', ...
        'Mode-1 NZ_Dunedin1972 childlessness outside [15%%, 21%%] calibration band: %.4f', FL.Omega_childless);
    assert(FL.Omega_unplan >= 0.35 && FL.Omega_unplan <= 0.43, 'IGW:WaveF2UnplanTarget', ...
        'Mode-1 NZ_Dunedin1972 unplanned share outside [35%%, 43%%] calibration band: %.4f', FL.Omega_unplan);
    assert(FL.MeanAgeFirstBirth >= 28.5 && FL.MeanAgeFirstBirth <= 30.5, 'IGW:WaveF2MeanAgeTarget', ...
        'Mode-1 NZ_Dunedin1972 mean age at first birth outside [28.5, 30.5] yr band: %.2f', FL.MeanAgeFirstBirth);
else
    assert(FL.Omega_childless > 0.05 && FL.Omega_childless < 0.65, 'IGW:WaveF2ChildlessSmoke', ...
        'Compact-grid Mode-1 childlessness outside interior (0.05, 0.65) smoke band: %.4f', FL.Omega_childless);
    assert(FL.Omega_unplan > 0.10 && FL.Omega_unplan < 0.99, 'IGW:WaveF2UnplanSmoke', ...
        'Compact-grid Mode-1 unplanned share outside interior (0.10, 0.99) smoke band: %.4f', FL.Omega_unplan);
    assert(FL.MeanAgeFirstBirth >= 24.0 && FL.MeanAgeFirstBirth <= 36.0, 'IGW:WaveF2MeanAgeSmoke', ...
        'Compact-grid Mode-1 mean age at first birth outside [24.0, 36.0] yr smoke band: %.2f', FL.MeanAgeFirstBirth);
end

fprintf('====================================================================================\n');
fprintf('  ALL WAVE F1 GATE-0 PARITY, CONSERVATION, & PLATFORM CONTRACT TESTS PASSED.\n');
fprintf('====================================================================================\n');

end

function [Params_out, Grids5D, reg, jDist_init] = load_single_region_case_local(Profile_ID, dt_run)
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

function [P_c, G_c, reg, jDist_c] = load_compact_region_case_local(Profile_ID, dt_run)
[P_c, G_full, reg, jDist_full] = load_single_region_case_local(Profile_ID, dt_run);
hh_type = ['HH_', reg];

na_f = G_full.n_a.(hh_type);
ag_f = double(gather(G_full.a_grid.(hh_type)));
zg_f = double(gather(G_full.z_grid.(hh_type)));
pz_f = double(gather(G_full.pi_z.(hh_type)));

idx_a1 = unique(round(linspace(1, na_f(1), 15)));
idx_h  = unique(round(linspace(1, na_f(2), 5)));
idx_th = unique(round(linspace(1, na_f(3), 5)));
th_f   = ag_f(na_f(1) + na_f(2) + 1 : end);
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

jd5     = double(gather(jDist_full));
jd_sub  = jd5(idx_a1, idx_h, idx_th, idx_z);
jDist_c = jd_sub / sum(jd_sub(:));
end
