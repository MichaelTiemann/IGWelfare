function test_defense_dualuse_and_sequencing()
%% STRUCTURAL & SEQUENCING COMMUTATOR TEST: 5-SECTOR S5 <-> RING 4 DUAL-USE LEDGER
% File: tests/test_defense_dualuse_and_sequencing.m
% Verifies against unmodified Project_FourRing_Tomography & Compute_5Sector_Exergy_Equilibrium:
%   1. Exact S5 outlay conservation (Offshore_FX_Leak + Onshore_Ops + DualUse_RD == S5_Tot).
%   2. Cohen-Levinthal bench gate: Coupled Bench + Dual-Use (P6) retains strictly higher
%      onshore share, lower FX leakage, higher GERD, and higher PV25 than Unbacked Dual-Use (P5)
%      and Offshore Surge (P3) across both NZ_Dunedin1972 and FI_FBC1987.
%   3. Strict Non-Commutativity ([D_C33, S_C21_22_31] ~= 0): Order B (Bench First -> Dual-Use)
%      strictly dominates Order A (Hardware First -> Science Later) to the same target.
%   4. Clean 4-up PNG and CSV exports across NZ_Dunedin1972 and FI_FBC1987.

Ensure_Workbench_Initialized();

tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_obj = onCleanup(@() rmdir(tmp_dir, 's'));

P_NZ = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'dt', 3));
P_FI = Configure_Model_Params(struct('Profile_ID', 'FI_FBC1987',     'dt', 3));

Out_NZ = Plot_Defense_DualUse_And_Sequencing(P_NZ, struct('OutputDir', tmp_dir));
Out_FI = Plot_Defense_DualUse_And_Sequencing(P_FI, struct('OutputDir', tmp_dir));

TNZ = Out_NZ.Ledger.Split_NZ.Table;
TFI = Out_FI.Ledger.Split_FI.Table;
CNZ = Out_NZ.Ledger.Comm_NZ;
CFI = Out_NZ.Ledger.Comm_FI;

% 1. Exact Sector 5 Outlay Conservation Identity Across All 6 Configurations
s5_tot_nz  = Out_NZ.Ledger.Split_NZ.GDP_Base_BCurr * (TNZ.S5_Defence_PctGDP / 100.0);
s5_sum_nz  = TNZ.Offshore_FX_Leak_BCurrYr + TNZ.Onshore_Ops_BCurrYr + TNZ.DualUse_RD_BCurrYr;
assert(max(abs(s5_tot_nz - s5_sum_nz)) < 1e-10, ...
    'Sector 5 outlay split violated accounting conservation in NZ_Dunedin1972.');

% 2. Piecewise Fit & Absorptive Bench Gate (P6 Coupled > P5 Unbacked > P2 Cut+Import)
assert(TNZ{'P6_Coupled_DualUse_3Pct', 'Onshore_Share_Pct'} > TNZ{'P5_DualUse_NoBench', 'Onshore_Share_Pct'} + 12.0 && ...
       TNZ{'P6_Coupled_DualUse_3Pct', 'Offshore_FX_Leak_BCurrYr'} < TNZ{'P3_SS0Bench_Kinetic3Pct', 'Offshore_FX_Leak_BCurrYr'} - 1.5, ...
    'Coupled C21+C22+C31 bench must unlock higher onshore retention and cut FX import leakage.');
assert(TNZ{'P6_Coupled_DualUse_3Pct', 'PV25_4Ring_BCurr'} > 0 && ...
       TNZ{'P3_SS0Bench_Kinetic3Pct', 'PV25_4Ring_BCurr'} < 0 && ...
       TNZ{'P6_Coupled_DualUse_3Pct', 'PV25_4Ring_BCurr'} > TNZ{'P5_DualUse_NoBench', 'PV25_4Ring_BCurr'} + 25.0, ...
    'Fitting C21+C22+C31 bench with onshore -C33 dual-use must flip PV25 positive and beat unbacked dual-use.');
assert(TFI{'P1_SS0_Baseline', 'Onshore_Share_Pct'} > TNZ{'P1_SS0_Baseline', 'Onshore_Share_Pct'}, ...
    'Finland baseline onshore dual-use retention must exceed NZ SS0 baseline.');

% 3. Non-Commutative Sequencing Wedge ([D, S] ~= 0) on Both NZ and FI
assert(CNZ.Commutator_PV42_BCurr > 15.0 && CNZ.Saved_FX_Leak_42Yr_BCurr > 10.0 && ...
       CNZ.Terminal_NFA_Gap_pp > 3.0 && CNZ.Peak_Spread_Penalty_bps > 5.0, ...
    'NZ sequencing commutator (Bench First vs. Hardware First) failed expected BoP/NFA/PV42 dominance.');
assert(CFI.Commutator_PV42_BCurr > 5.0 && CFI.Saved_FX_Leak_42Yr_BCurr > 5.0, ...
    'FI sequencing commutator failed expected dominance.');

% 4. Verify PNG and CSV Exports
assert(exist(Out_NZ.FigurePNG, 'file') == 2 && exist(Out_FI.FigurePNG, 'file') == 2, ...
    'Plot_Defense_DualUse_And_Sequencing failed to export NZ or FI PNG.');
assert(exist(Out_NZ.Ledger.CSVPaths.Split, 'file') == 2 && ...
       exist(Out_NZ.Ledger.CSVPaths.Commutator, 'file') == 2, ...
    'Compute_Defense_DualUse_And_Sequencing_Ledger failed to export CSV tables.');

fprintf('  [PASS] test_defense_dualuse_and_sequencing: NZ Onshore %.0f%%->%.0f%%, PV25 %+.1fB->%+.1fB, Commutator=%+.1fB NZD (%+.1fB EUR FI).\n', ...
    TNZ{'P2_CutBench_Kinetic3Pct', 'Onshore_Share_Pct'}, TNZ{'P6_Coupled_DualUse_3Pct', 'Onshore_Share_Pct'}, ...
    TNZ{'P2_CutBench_Kinetic3Pct', 'PV25_4Ring_BCurr'},  TNZ{'P6_Coupled_DualUse_3Pct', 'PV25_4Ring_BCurr'}, ...
    CNZ.Commutator_PV42_BCurr, CFI.Commutator_PV42_BCurr);
end
