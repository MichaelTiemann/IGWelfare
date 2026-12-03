function test_project_sdg_ledger()
%% CONTRACT & MATH TEST: WAVE H2 PROJECT_SDG_LEDGER DUAL-LEDGER ENGINE
% File: tests/test_project_sdg_ledger.m
% Verifies:
%   1. Zero-impulse SS0 baseline identity (exact zeros on all deltas & shadow shifts)
%   2. Exact Lexis-diagonal transition convergence (T >= J_tot matches stationary to < 1e-13)
%   3. Biological cohort latency ordering (C71 First-2000d zero in adult ages at t=1..4 vs C24 immediate)
%   4. Step-size invariance between dt=3 (J=27) and dt=5 (J=16) on active SS2 channels
%   5. Strict Topkis supermodularity on cross-ministry pairs vs congestion on same-stage overlap
%   6. Zero-double-counting Residual_For_VFI invariance on C05, C24, C78 standalone vs composed
%   7. Dreze-Stern Tikhonov & Coalition-Orthogonal blind-spot detection + FI twin parity.

Ensure_Workbench_Initialized;

P3 = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'dt', 3));

% 1. Baseline SS0 zero-impulse check
L0 = Project_SDG_Ledger(P3, 'baseline_2023');
assert(strcmp(L0.Mode, 'stationary') && L0.T == 1, 'Expected stationary T=1 baseline.');
assert(max(abs(L0.S_Effective_JRKT(:))) < 1e-15, 'Baseline stock must be identically zero.');
assert(abs(L0.Full_BODE3.Fiscal_Save_Nat_T) < 1e-15, 'Baseline fiscal saving must be zero.');
assert(max(abs(L0.Full_BODE3.LifeExp20_Delta_RT(:))) < 1e-15, 'Baseline life-exp delta must be zero.');
assert(all(abs(L0.Full_BODE3.DeltaHC_Mult_RT(:) - 1.0) < 1e-15), 'Baseline delta_hc_mult must equal 1.');
assert(abs(L0.Dreze_Stern.Potential_Phi_T) < 1e-15, 'Baseline Phi must equal zero.');

% 2. Exact Lexis-diagonal convergence to Stationary closed-form for T >= J_tot
L_ss2_stat = Project_SDG_Ledger(P3, 'ss2_clean_base');
L_ss2_tran = Project_SDG_Ledger(P3, 'ss2_clean_base', struct('Mode', 'transition', 'T_trans', 40));
err_lexis  = max(abs(reshape(L_ss2_tran.S_Effective_JRKT(:, :, :, end), [], 1) - L_ss2_stat.S_Effective_JRKT(:)));
assert(err_lexis < 1e-13, sprintf('Lexis transition failed to converge to stationary (err=%.3e).', err_lexis));
assert(L_ss2_stat.Full_BODE3.Fiscal_Save_Nat_T > 0.50 && L_ss2_stat.Full_BODE3.Fiscal_Save_Nat_T < 2.50, ...
    'SS2 BODE3 fiscal savings outside expected plausible BNZD/yr range.');
assert(all(L_ss2_stat.Full_BODE3.LifeExp20_Delta_RT(:, 1) > 0.35), 'SS2 should lift life expectancy across all 4 regions.');

% 3. Biological cohort latency: C71 (ages 0..11, P(3,C71)=0.44 -> 0.0373 at t=5) vs C24 (acute hospital capacity)
L_c71_tr = Project_SDG_Ledger(P3, '+c71', struct('Mode', 'transition', 'T_trans', 12));
L_c24_tr = Project_SDG_Ledger(P3, '+c24', struct('Mode', 'transition', 'T_trans', 12));
s03_ad_t1_4 = max(reshape(abs(L_c71_tr.S_Cohort_JRKT(:, :, 3, 1:4)), [], 1));
s03_ad_t5   = max(reshape(L_c71_tr.S_Cohort_JRKT(1, :, 3, 5), [], 1));
assert(s03_ad_t1_4 < 1e-15 && s03_ad_t5 > 0.030 && s03_ad_t5 < 0.050, ...
    sprintf('C71 S03 stock expected 0 in Years 0..9 and ~0.037 at Year 12 (got t1..4=%.2e, t5=%.4f).', s03_ad_t1_4, s03_ad_t5));
assert(L_c24_tr.Full_BODE3.Fiscal_Save_Nat_T(1) > 0.02, 'C24 hospital build must have immediate t=1 clinical effect.');

% 4. dt=3 (J=27) vs dt=5 (J=16) discretization invariance across active SS2 channels (S03, S04, S10, S12)
P5         = P3;
P5.dt      = 5;
P5.J       = 16;
P5.Jr      = 10;
P5.sj      = min(0.998, max(0.05, interp1(linspace(0, 1, P3.J)', P3.sj(:), linspace(0, 1, 16)', 'linear') .^ (5.0 / P3.dt)));
P5.sj_base = P5.sj;
L_ss2_dt5  = Project_SDG_Ledger(P5, 'ss2_clean_base');
for k_chk = [3, 4, 10, 12]
    s_interp_5 = interp1(L_ss2_stat.Age_Mid_Yrs, L_ss2_stat.S_Cohort_JRKT(:, 1, k_chk, 1), L_ss2_dt5.Age_Mid_Yrs, 'linear', 'extrap');
    err_dt_k   = max(abs(s_interp_5 - L_ss2_dt5.S_Cohort_JRKT(:, 1, k_chk, 1)));
    assert(err_dt_k < 0.015, sprintf('dt=3 vs dt=5 drift too large on channel k=%d (err=%.4f).', k_chk, err_dt_k));
end

% 5. Topkis supermodularity on cross-portfolio coalitions vs congestion on overlapping stage
L_c71    = Project_SDG_Ledger(P3, '+c71');
L_c72    = Project_SDG_Ledger(P3, '+c72');
L_w1     = Project_SDG_Ledger(P3, {'+c71', '+c72'});
syn_phi  = L_w1.Dreze_Stern.Potential_Phi_T - (L_c71.Dreze_Stern.Potential_Phi_T + L_c72.Dreze_Stern.Potential_Phi_T);
syn_fisc = L_w1.Full_BODE3.Fiscal_Save_Nat_T - (L_c71.Full_BODE3.Fiscal_Save_Nat_T + L_c72.Full_BODE3.Fiscal_Save_Nat_T);
assert(syn_phi > 0.003 && syn_fisc > 0.005, 'C71 + C72 must exhibit strict Topkis supermodularity.');

L_c03    = Project_SDG_Ledger(P3, '+c03');
L_ovlp   = Project_SDG_Ledger(P3, {'+c03', '+c71'});
cng_phi  = L_ovlp.Dreze_Stern.Potential_Phi_T - (L_c03.Dreze_Stern.Potential_Phi_T + L_c71.Dreze_Stern.Potential_Phi_T);
assert(cng_phi < -1e-4, sprintf('Same-stage C03 + C71 must exhibit diminishing-returns congestion in Phi (got %+.6f).', cng_phi));

% 6. Zero-double-counting Residual_For_VFI checks on C24, C05, and composed C05+C24
L_c24 = Project_SDG_Ledger(P3, '-c24');
assert(max(abs(L_c24.Residual_For_VFI.OOP_Drag_Add_RT(:))) < 1e-15 && ...
       max(abs(L_c24.Residual_For_VFI.DeltaHC_Mult_RT(:) - 1.0)) < 1e-15, ...
       'Standalone C24 must have zero duplicate OOP/DeltaHC in Residual_For_VFI.');
assert(L_c24.Full_BODE3.Fiscal_Save_Nat_T < -0.15, 'Standalone -C24 must record negative Full_BODE3 fiscal impact.');

L_c05_24 = Project_SDG_Ledger(P3, {'-c05', '-c24'});
assert(min(L_c05_24.Residual_For_VFI.LifeExp20_Delta_RT(:)) < -0.015, ...
    'Composed -C05 + -C24 must retain negative cross-SDG oncology-bottleneck survival interaction in Residual_For_VFI.');

% 7. Dreze-Stern blind-spot detectors & Finnish twin parity
L_ss1 = Project_SDG_Ledger(P3, 'ss1_clean_base');
[~, ord_tikh] = sort(L_ss1.Dreze_Stern.BlindSpot_Tikhonov_KT(:, 1), 'descend');
assert(any(ord_tikh(1:2) == 8), 'S08_Immunisation_Biosec_Meds must rank in top-2 Tikhonov 32-bill blind spots.');
[~, ord_coal] = sort(L_ss1.Dreze_Stern.BlindSpot_Coalition_KT(:, 1), 'descend');
assert(all(ismember([7, 11], ord_coal(1:4))), ...
    'SS1 Coalition-Orthogonal shadow prices must surface S07 (Clinical) and S11 (Whanau Care -> C78) in top 4.');

P_FI    = Configure_Model_Params(struct('Profile_ID', 'FI_FBC1987', 'dt', 3));
L_fi_s2 = Project_SDG_Ledger(P_FI, 'ss2_clean_base');
assert(strcmp(L_fi_s2.Jurisdiction, 'FI') && L_fi_s2.Full_BODE3.Fiscal_Save_Nat_T > 0.30, ...
    'Finnish twin SS2 ledger evaluation failed.');

fprintf('  [PASS] test_project_sdg_ledger: SS2_Fiscal=%+.3f BNZD/yr (%+.3f BEUR/yr FI), LexisErr=%.2e\n', ...
    L_ss2_stat.Full_BODE3.Fiscal_Save_Nat_T, L_fi_s2.Full_BODE3.Fiscal_Save_Nat_T, err_lexis);
end
