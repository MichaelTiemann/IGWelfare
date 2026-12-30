function test_compute_spatial_transition_ge()
%% END-TO-END INTEGRATION AUDIT: COMPUTE_SPATIAL_TRANSITION_PATH + SOLVE_SPATIAL_GE_TRANSITION
% File: tests/test_compute_spatial_transition_ge.m
% Verifies Sub-Wave 3 coupling inside Compute_Spatial_Transition_Path.m:
%   Gate 1: Enable_Dynamic_Spatial_GE = false reproduces Legacy_Benchmark to 0.00e+00 (0-ULP)
%   Gate 2: Fix #1 — Day-0 Hirano-Toda announcement jump on Q_path(1, :) (< Trans_Q_init)
%   Gate 3: Fix #2 — QuasiStatic vs. Dynamic on identical policy schedule isolates SS1 & SS2 CE% overstatement
%   Gate 4: Two-Key pre-branch causality (0.00e+00 pre-unlock leak across Plans A & B) & credibility ordering

[P0, Regions] = Ensure_Workbench_Initialized(struct(), struct());
enable_vfi_cpu_accel();

N_reg = numel(Regions);

% Construct deterministic, hermetic [6 x N_reg] stage anchor from Solve_Spatial_GE_Loop:
wr_test = struct();
GE1_anc = Solve_Spatial_GE_Loop(P0, struct('Code', 'SS1'), struct('PhaseIdx', 1, 'DynamicGuvenenBellman', true));
GE2_anc = Solve_Spatial_GE_Loop(P0, struct('Code', 'SS2'), struct('PhaseIdx', 2, 'DynamicGuvenenBellman', true));
pe1     = 8.40 + 0.60 * (1:N_reg);
ge1     = pe1  + 18.0 * (GE1_anc.w_mult_vec - 1.0) + 6.0 * (1.0 - GE1_anc.Q_mult_vec);
ig1     = ge1  + 4.10;
pe2     = pe1  + 2.20;
ge2     = pe2  + 18.0 * (GE2_anc.w_mult_vec - 1.0) + 6.0 * (1.0 - GE2_anc.Q_mult_vec) + 2.40;
ig2     = ge2  + 4.60;
t1_test = array2table([pe1; ge1; ig1; pe2; ge2; ig2], 'VariableNames', Regions);

fprintf('\n=== [test_compute_spatial_transition_ge] Regions: [%s] | dt = %g ===\n', ...
    strjoin(Regions, ', '), double(P0.dt));

%% Gate 1: 0-ULP Legacy Fallback Parity (Enable_Dynamic_Spatial_GE = false)
opts_leg = struct('T_phase2_yr', 20, 'Phase2_Announcement_Mode', 'PreAnnounced', ...
                  'Enable_Dynamic_Spatial_GE', false, 'Phases', {{struct('Code','SS0'), struct('Code','SS1'), struct('Code','SS2')}});
t_tic    = tic;
Out_Leg  = Compute_Spatial_Transition_Path(P0, wr_test, t1_test, opts_leg);
leg_ms   = 1000.0 * toc(t_tic);

opts_pre = opts_leg;
opts_pre.Enable_Dynamic_Spatial_GE = true;
t_tic    = tic;
Out_Pre  = Compute_Spatial_Transition_Path(P0, wr_test, t1_test, opts_pre);
dyn_ms   = 1000.0 * toc(t_tic);

assert(max(abs(Out_Leg.Q_path(:)         - Out_Pre.Legacy_Benchmark.Q_path(:)))         == 0.0, 'Legacy Q_path fallback drift');
assert(max(abs(Out_Leg.CE_Cohort(:)      - Out_Pre.Legacy_Benchmark.CE_Cohort(:)))      == 0.0, 'Legacy CE_Cohort fallback drift');
assert(max(abs(Out_Leg.CE_Cohort_MIT(:)  - Out_Pre.Legacy_Benchmark.CE_Cohort_MIT(:)))  == 0.0, 'Legacy CE_Cohort_MIT fallback drift');
assert(max(abs(Out_Leg.Emig_Rate_Path(:) - Out_Pre.Legacy_Benchmark.Emig_Rate_Path(:))) == 0.0, 'Legacy Emig fallback drift');
fprintf('[PASS] Gate 1 (0-ULP Legacy Fallback Parity | Legacy: %.1f ms, Dynamic GE: %.1f ms)\n', leg_ms, dyn_ms);

%% Gate 2: Fix #1 — Day-0 Hirano-Toda Announcement Capitalization on Q_path
dQ_day0_pct = 100.0 * (Out_Pre.Q_path(1, :) - Out_Leg.Q_path(1, :)) ./ Out_Leg.Q_path(1, :);
assert(all(Out_Leg.Q_path(1, :) == P0.Trans_Q_init), 'Expected legacy Q_path(1,:) == Trans_Q_init');
assert(all(dQ_day0_pct < -0.10), 'Expected negative Day-0 LVT capitalization jump across all regions');
fprintf('[PASS] Gate 2 (Day-0 Q_path Capitalization): regional Day-0 jump = [%.2f%% .. %.2f%%]\n', ...
    min(dQ_day0_pct), max(dQ_day0_pct));

%% Gate 3 & 4: Two-Key Pre-Unlock Causality (Plan B Yr 20 & Plan A Yr 15), Ordering, & QS vs Dynamic Overstatement
opts_mit = opts_pre; opts_mit.Phase2_Announcement_Mode = 'Unannounced_MIT';
opts_ear = opts_pre; opts_ear.Phase2_Announcement_Mode = 'EarnedCred';
opts_qs  = opts_mit; opts_qs.Spatial_GE_Mode           = 'QuasiStatic';
opts_pA  = opts_mit; opts_pA.T_phase2_yr               = 15;

opts_ss1 = struct('Enable_Dynamic_Spatial_GE', true, 'T_phase2_yr', 20, 'Phase2_Announcement_Mode', 'Unannounced_MIT');
t1_ss1   = t1_test(1:3, :);
wr_ss1   = struct();

Out_MIT = Compute_Spatial_Transition_Path(P0, wr_test, t1_test, opts_mit);
Out_Ear = Compute_Spatial_Transition_Path(P0, wr_test, t1_test, opts_ear);
Out_QS  = Compute_Spatial_Transition_Path(P0, wr_test, t1_test, opts_qs);
Out_pA  = Compute_Spatial_Transition_Path(P0, wr_test, t1_test, opts_pA);
Out_SS1 = Compute_Spatial_Transition_Path(P0, wr_ss1,  t1_ss1,  opts_ss1);

pre_t_B = Out_MIT.Trans_Years  < Out_MIT.T_phase2_yr;
pre_c_B = Out_MIT.Cohort_Years < Out_MIT.T_phase2_yr;
leak_QB = max(max(abs(Out_MIT.Q_path(pre_t_B, :)    - Out_SS1.Q_path(pre_t_B, :))));
leak_CB = max(max(abs(Out_MIT.CE_Cohort(pre_c_B, :) - Out_SS1.CE_Cohort(pre_c_B, :))));

pre_t_A = Out_pA.Trans_Years  < Out_pA.T_phase2_yr;
pre_c_A = Out_pA.Cohort_Years < Out_pA.T_phase2_yr;
leak_QA = max(max(abs(Out_pA.Q_path(pre_t_A, :)    - Out_SS1.Q_path(pre_t_A, :))));
leak_CA = max(max(abs(Out_pA.CE_Cohort(pre_c_A, :) - Out_SS1.CE_Cohort(pre_c_A, :))));

assert(max([leak_QB, leak_CB, leak_QA, leak_CA]) < 1e-14, 'Pre-branch SS2 leakage detected');
assert(max(abs(Out_MIT.CE_Cohort(:) - Out_MIT.CE_Cohort_MIT(:))) == 0.0, 'Unannounced_MIT CE_Cohort != CE_Cohort_MIT');
assert(all(Out_Pre.CE_Cohort(:) >= Out_Ear.CE_Cohort(:) - 1e-12), 'Ordering violation: PreAnnounced < EarnedCred');
assert(all(Out_Ear.CE_Cohort(:) >= Out_MIT.CE_Cohort(:) - 1e-12), 'Ordering violation: EarnedCred < Unannounced_MIT');

qs_peak_ss1_ce = max(Out_QS.CE_Cohort_MIT(pre_c_B, :) - Out_MIT.CE_Cohort_MIT(pre_c_B, :), [], 1);
[~, idx_c21]   = min(abs(Out_MIT.Cohort_Years - Out_MIT.T_phase2_yr));
qs_launch_ce   = Out_QS.CE_Cohort_MIT(idx_c21, :)  - Out_MIT.CE_Cohort_MIT(idx_c21, :);
leg_yr20_kink  = Out_Leg.CE_Cohort_MIT(idx_c21, :) - Out_MIT.CE_Cohort_MIT(idx_c21, :);

assert(all(Out_QS.Q_path(1, :) > Out_MIT.Q_path(1, :)), 'Expected QuasiStatic Day-0 Q_path > Dynamic Day-0 Q_path');
assert(all(qs_peak_ss1_ce > 1e-3), 'Expected positive QuasiStatic CE% overstatement during SS1');
assert(all(qs_launch_ce   > 1e-3), 'Expected positive QuasiStatic CE% overstatement at SS2 launch');

fprintf('[PASS] Gate 3 & 4 (Plan A & Plan B Causality + Credibility Ordering): max pre-unlock leak = %.2e\n', ...
    max([leak_QB, leak_CB, leak_QA, leak_CA]));

fprintf('\n--- Error #1 & #2 Impact on Transition Welfare & Housing (Plan B, Launch Yr = %g) ---\n', Out_MIT.T_phase2_yr);
fprintf('%-12s | %13s | %17s | %18s | %18s\n', ...
    'Region', 'Day-0 Q Jump', 'Peak QS SS1 dCE', 'SS2-Launch QS dCE', 'Legacy Yr-21 dCE');
for k = 1:N_reg
    fprintf('%-12s | %+12.2f%% | %+14.3f pp | %+15.3f pp | %+15.3f pp\n', ...
        Regions{k}, ...
        100.0 * (Out_MIT.Q_path(1, k) - Out_QS.Q_path(1, k)) / Out_QS.Q_path(1, k), ...
        qs_peak_ss1_ce(k), qs_launch_ce(k), leg_yr20_kink(k));
end
fprintf('\n');
end
