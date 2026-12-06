function test_8d_fertility_dag_parity()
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
Cases = { ...
    'NZ_Dunedin1972', 5; ...
    'FI_FBC1987',     5; ...
    'NZ_Dunedin1972', 3; ...
    'FI_FBC1987',     3};

for c = 1:size(Cases, 1)
    prof_id = Cases{c, 1};
    dt_val  = Cases{c, 2};
    [P_c, G_c, reg_c, jDist5_c] = load_single_region_case_local(prof_id, dt_val);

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

%% 3. MODE-1 ENDOGENOUS FERTILITY DAG SMOKE & LEDGER INTEGRITY AUDIT (NZ_Dunedin1972, dt = 3)
[P_nz3, G_nz3, reg_nz3, jDist5_nz3] = load_single_region_case_local('NZ_Dunedin1972', 3);
Out8_M1 = Solve_HH_8D_Fertility_DAG(P_nz3, G_nz3, reg_nz3, jDist5_nz3, struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', 3));
FL = Out8_M1.FertLedger;

fprintf('[MODE-1 ENDOGENOUS 8D DAG | NZ_Dunedin1972 | dt=3 (%s)] VFI: %.2fs | Births/cohort: %.3f | Unplanned: %5.1f%% | Childless: %5.1f%% | MeanAge1st: %4.1fy | mass_err = %.3e\n', ...
    reg_nz3, Out8_M1.vfi_sec, FL.TotalBirthRateCohort, 100 * FL.Omega_unplan, 100 * FL.Omega_childless, FL.MeanAgeFirstBirth, FL.MaxMassConservationErr);

assert(FL.MaxMassConservationErr < 1e-14, 'IGW:WaveF1Mode1Mass', 'Mode-1 mass conservation failed (%.3e)', FL.MaxMassConservationErr);
assert(abs(sum(FL.M_launch_theta) - 1.0) < 1e-13, 'IGW:WaveF1LaunchMass', 'Launch skill distribution failed to sum to 1');
assert(FL.Omega_childless >= 0.15 && FL.Omega_childless <= 0.21, 'IGW:WaveF2ChildlessTarget', ...
    'Mode-1 NZ_Dunedin1972 childlessness outside [15%%, 21%%] calibration band: %.4f', FL.Omega_childless);
assert(FL.Omega_unplan >= 0.36 && FL.Omega_unplan <= 0.43, 'IGW:WaveF2UnplanTarget', ...
    'Mode-1 NZ_Dunedin1972 unplanned share outside [36%%, 43%%] calibration band: %.4f', FL.Omega_unplan);
assert(FL.MeanAgeFirstBirth >= 28.5 && FL.MeanAgeFirstBirth <= 30.5, 'IGW:WaveF2MeanAgeTarget', ...
    'Mode-1 NZ_Dunedin1972 mean age at first birth outside [28.5, 30.5] yr band: %.2f', FL.MeanAgeFirstBirth);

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
