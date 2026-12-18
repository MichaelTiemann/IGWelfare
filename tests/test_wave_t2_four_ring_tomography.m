function test_wave_t2_four_ring_tomography()
%% WAVE T2 CONTRACT TEST: 4-RING BORDERED TOMOGRAPHY [ASSET, TIME, NATURE, INNOVATION]
% File: tests/test_wave_t2_four_ring_tomography.m
% Verifies:
%   1. Exact SS0 zero-impulse identity & 168.0 hr/wk closure across all 2^3 = 8 ring masks
%   2. Normalized Gate Modularity (principal-submatrix collapse when rings are disabled)
%   3. Thick vs Thin Jensen's Inequality on burnout tail (GUiNZ > Dunedin; Super-70 mirage)
%   4. Within-Time J_tau joint production & Paneke Poneke (+C32) x Joiner Passport (+C29) synergy
%   5. Within-Nature H_NN percolation/hydrology synergy & NIWA (-C31) Sensor-Darkening mirage
%   6. Zero-Cash-Delta Mandate-Shift stress test (-C31 NIWA cut + C08 expensing => OBEGAL=0, Innov<0)
%   7. 3-Ring Supermodularity (Time walk/slack x Intact Nature -> Innovation H_{TN->I} > 0)
%   8. Monotonic 4-Stage Waterfall [A]->[A,T]->[A,T,N]->[A,T,N,I], hash separation, & FI twin parity.

Ensure_Workbench_Initialized;

P_NZ  = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'dt', 3));
P_GUI = Configure_Model_Params(struct('Profile_ID', 'NZ_GUiNZ2009',   'dt', 3));
P_FI  = Configure_Model_Params(struct('Profile_ID', 'FI_FBC1987',     'dt', 3));

% 1. SS0 Baseline Identity & 168.0 hr/wk Closure Across All 8 Boolean States
masks = [0 0 0; 1 0 0; 0 1 0; 0 0 1; 1 1 0; 1 0 1; 0 1 1; 1 1 1];
for m = 1:size(masks, 1)
    o_m = struct('Enable_Time', logical(masks(m,1)), ...
                 'Enable_Nature', logical(masks(m,2)), ...
                 'Enable_Innovation', logical(masks(m,3)));
    T0 = Project_FourRing_Tomography(P_NZ, 'baseline_2023', o_m);
    assert(abs(T0.Time.Delta_Eff_Total_Nat_HrWk) < 1e-13, 'SS0 Time delta must be zero.');
    assert(abs(T0.Nature.Delta_Composite_Nat)    < 1e-13, 'SS0 Nature delta must be zero.');
    assert(abs(T0.Innovation.Delta_Idea_Flow_Nat)< 1e-13, 'SS0 Innovation delta must be zero.');
    assert(T0.Time.Total_168_Closure_Err         < 1e-12, '168 hr/wk physical closure violated.');
    assert(~T0.Mirages.Any_CrossRing_Mirage,              'SS0 must not trigger any mirage flags.');
end

% 2. Normalized Multiplicative Gate Modularity (Principal-Submatrix Collapse)
full_sp = {'ss2_clean_base', '+c29', '+c31', '+c32', '+c51'};
T_Aonly = Project_FourRing_Tomography(P_NZ, full_sp, struct('Enable_Time', false, 'Enable_Nature', false, 'Enable_Innovation', false));
assert(all(reshape(T_Aonly.Coupling_4x4(2:4, :), [], 1) == 0) && all(reshape(T_Aonly.Coupling_4x4(:, 2:4), [], 1) == 0), ...
    '[A]-only coupling matrix must be zero outside (1,1).');

T_AT = Project_FourRing_Tomography(P_NZ, full_sp, struct('Enable_Time', true, 'Enable_Nature', false, 'Enable_Innovation', false));
assert(T_AT.Time.Delta_Eff_Total_Nat_HrWk > 1.0 && abs(T_AT.Nature.Delta_Composite_Nat) < 1e-14 && ...
       abs(T_AT.Innovation.Delta_Idea_Flow_Nat) < 1e-14, ...
       'Waring-only [A,T] mode must light up Time while clamping Nature & Innovation to zero delta.');
assert(all(reshape(T_AT.Coupling_4x4(3:4, :), [], 1) == 0) && all(reshape(T_AT.Coupling_4x4(:, 3:4), [], 1) == 0), ...
    '[A,T] coupling matrix must collapse cleanly to leading 2x2 principal submatrix.');

% 3. Thick vs Thin Jensen's Inequality on Burnout Tail & Super-70 Time-Strip-Mining Mirage
T0_NZ  = Project_FourRing_Tomography(P_NZ,  'baseline_2023');
T0_GUI = Project_FourRing_Tomography(P_GUI, 'baseline_2023');
assert(T0_NZ.Time.Burnout_Thick_Nat_Pct > 1.8 * T0_NZ.Time.Burnout_Thin_Nat_Pct, ...
    'Thick distribution burnout must substantially exceed Thin mean burnout via Jensens Inequality.');
assert(T0_GUI.Time.Burnout_Thick_Nat_Pct > T0_NZ.Time.Burnout_Thick_Nat_Pct + 1.0, ...
    'GUiNZ metro rental/commute squeeze must exhibit higher baseline thick burnout than Dunedin.');

T_Sup70 = Project_FourRing_Tomography(P_NZ, 'solve_debt_first_super70');
assert(T_Sup70.Asset.OBEGAL_4Yr_BCurr > 1.0 && T_Sup70.Time.Delta_Burnout_Thick_Pct > 2.5 && ...
       T_Sup70.Mirages.Time_Strip_Mine_Mirage, ...
       'Super-70 austerity trap must be flagged as a Time-Strip-Mining Mirage.');

% 4. Within-Time Joint Production (J_tau) & Paneke Poneke (+C32) Active-Commute Additionalities
assert(T0_NZ.Time.Joint_Prod_Bonus_Nat_HrWk > 4.0, ...
    'J_tau joint production + active commuting must generate >4 hr/wk effective co-benefit over raw hours.');
T_PP = Project_FourRing_Tomography(P_NZ, 'paneke_poneke');
assert(T_PP.Time.Delta_Act_Comm_Nat_HrWk > 0.40 && ...
       T_PP.Time.Delta_Dead_Comm_Nat_HrWk < -0.50 && ...
       T_PP.Time.Chauffeur_Relief_Nat_HrWk > 0.50 && ...
       T_PP.Time.Delta_Burnout_Thick_Pct < -0.35 && ...
       T_PP.Nature.Delta_Composite_Nat > 0.008, ...
       'Paneke Poneke (+C32) must convert dead commute into active health time, release chauffeur hours, cut burnout, and lift urban nature.');

% 5. NIWA (-C31) Sensor-Darkening Mirage & Zero-Cash-Delta Mandate-Shift Stress Test
RepNZ = Build_FourRing_Tomography_Report(P_NZ);
T_Dash = RepNZ.T_FourRing_Native_Dashboard;
T_Mir  = RepNZ.T_CrossRing_Mirage_Audit;
T_Wf   = RepNZ.T_Tomography_4Stage_Waterfall;

assert(T_Mir{'NIWA_Cut_C31m', 'Sensor_Darkening_Mirage'} == 1 && ...
       T_Dash{'NIWA_Cut_C31m', 'Sensor_Noise_Shift_Pct'} > 40.0 && ...
       T_Mir{'NIWA_Cut_C31m', 'Unmonitored_Blind_Gap'} > 0.004, ...
       'NIWA restructuring (-C31) must trigger Sensor-Darkening Mirage with >40% higher observation noise.');

assert(abs(T_Dash{'NIWA_ZeroCash_Swap', 'OBEGAL_4Yr_BCurr'}) < 1e-10 && ...
       T_Dash{'NIWA_ZeroCash_Swap', 'Delta_Innov_Flow_Pct'} < -8.0 && ...
       T_Dash{'NIWA_ZeroCash_Swap', 'Delta_SEEA_Nature_Idx'} < -0.010 && ...
       T_Mir{'NIWA_ZeroCash_Swap', 'Seed_Bank_Raid_Mirage'} == 1, ...
       'Zero-cash mandate swap (-C31 + alpha*C08) must have OBEGAL_4Yr == 0 while triggering Seed-Bank-Raid Mirage.');

% 6. Within-Ring & Cross-Ring Supermodular Synergies (Paneke Poneke x Clubs, NIWA x CERF, 3-Ring Woods->Innov)
Syn = RepNZ.Additionality_Synergies;
assert(Syn.Cycleway_x_Clubs_EffTime_Wedge_HrWk > 0.15 && Syn.Cycleway_x_Clubs_PV25_Wedge_BCurr > 0.25, ...
    'Paneke Poneke (+C32) x Joiner Passport (+C29) must exhibit positive Topkis synergy.');
assert(Syn.NIWA_x_CERF_Nature_Wedge_Idx > 0.008, ...
    'NIWA (+C31) x CERF/Native Sinks (+C51) must exhibit positive within-nature percolation synergy.');
assert(Syn.ThreeRing_TimeNature_Innov_Wedge_Pct > 0.50, ...
    'Time walk/slack (+) Intact Nature -> Innovation must exhibit strictly positive 3-ring supermodularity.');

% 7. Monotonic 4-Stage Closed-Loop Waterfall on Constructive Stewardship vs Negative Sinkhole on Coalition_2026
s0 = T_Wf{'SS2_Full_Stewardship', 'Stage0_A_PV25'};
s1 = T_Wf{'SS2_Full_Stewardship', 'Stage1_AT_PV25'};
s2 = T_Wf{'SS2_Full_Stewardship', 'Stage2_ATN_PV25'};
s3 = T_Wf{'SS2_Full_Stewardship', 'Stage3_ATNI_PV25'};
assert(s1 > s0 + 0.5 && s2 > s1 + 0.5 && s3 > s2 + 1.0, ...
    sprintf('Expected strictly increasing 4-stage waterfall on SS2_Full_Stewardship: %.2f -> %.2f -> %.2f -> %.2f', s0, s1, s2, s3));

c0 = T_Wf{'Coalition_2026', 'Stage0_A_PV25'};
c3 = T_Wf{'Coalition_2026', 'Stage3_ATNI_PV25'};
assert(c3 < c0 - 2.0, 'Closing Time, Nature, & Innovation loops on Coalition_2026 must widen long-run PV25 loss.');

% 8. Compose_Policy_Bundle Default Invariance, Tier-2 Feedback, Hash Separation, & Finnish Twin Parity
[P_Base, ~] = Compose_Policy_Bundle(P_NZ, struct(), 'baseline_2023');
[P_Def,  ~] = Compose_Policy_Bundle(P_Base, struct(), full_sp);
[P_FB, ~, M_FB] = Compose_Policy_Bundle(P_Base, struct(), full_sp, struct('Enable_Tomography_Feedback', true));
assert(M_FB.Tomography_Feedback_Enabled && P_FB.delta_hc < P_Def.delta_hc && ...
       P_FB.ebar_energy.HH_Large < P_Def.ebar_energy.HH_Large && ...
       P_FB.w_reg.HH_Large > P_Def.w_reg.HH_Large, ...
       'Compose_Policy_Bundle Enable_Tomography_Feedback failed to propagate 4-ring GE multipliers.');

P_h0 = P_NZ; P_h0.Enable_Tomography_Feedback = false;
P_h1 = P_NZ; P_h1.Enable_Tomography_Feedback = true;
assert(strcmp(Get_ModelConfigHash('SS0_Test', P_h0, [], [], [], []), ...
              Get_ModelConfigHash('SS0_Test', P_h1, [], [], [], [])), ...
       'SS0_* hash must remain invariant to Enable_Tomography_Feedback.');
assert(~strcmp(Get_ModelConfigHash('SSReform_Test', P_h0, [], [], [], []), ...
               Get_ModelConfigHash('SSReform_Test', P_h1, [], [], [], [])), ...
       'SSReform_* hash must separate Enable_Tomography_Feedback false vs true.');

RepFI = Build_FourRing_Tomography_Report(P_FI);
assert(strcmp(RepFI.Jurisdiction, 'FI') && ...
       RepFI.T_Tomography_4Stage_Waterfall{'SS2_Full_Stewardship', 'Total_Schur_Lift_BCurr'} > 2.0, ...
       'Finnish twin 4-ring tomography report parity failed.');

% 9. Bordered Row-34 (C33) Full M = 34 Span Closure (+C33 Import Drag vs. -C33 Onshore Dual-Use)
T_C33p = Project_FourRing_Tomography(P_NZ, '+c33', struct('Enable_Tomography_Feedback', true));
T_C33m = Project_FourRing_Tomography(P_NZ, '-c33', struct('Enable_Tomography_Feedback', true));
assert(T_C33p.Innovation.Rel_Idea_Flow_Pct < -5.0 && T_C33p.Asset.PV25_ClosedLoop_BCurr < T_C33p.Asset.PV25_AssetOnly_BCurr, ...
       'Bordered +C33 offshore import surge must register negative Ring 4 & closed-loop PV25 drag.');
assert(T_C33m.Innovation.Rel_Idea_Flow_Pct > 5.0 && T_C33m.Nature.Sigma_Obs_Rel_Pct < -10.0 && ...
       T_C33m.Asset.PV25_ClosedLoop_BCurr > T_C33m.Asset.PV25_AssetOnly_BCurr, ...
       'Bordered -C33 onshore dual-use resilience must lift Ring 4, cut Sigma_Obs, and add positive Schur lift.');

fprintf('  [PASS] test_wave_t2_four_ring_tomography: SS2+Stewardship PV25 %.1f->%.1f->%.1f->%.1f BNZD, ZeroCash_Innov=%+.1f%%, Paneke_dAct=%+.2f hr/wk.\n', ...
    s0, s1, s2, s3, T_Dash{'NIWA_ZeroCash_Swap', 'Delta_Innov_Flow_Pct'}, T_PP.Time.Delta_Act_Comm_Nat_HrWk);
end
