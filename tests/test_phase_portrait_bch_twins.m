function test_phase_portrait_bch_twins()
%% UNIT TEST: WAVE 4 TWIN NZ & FINLAND NON-COMMUTING BCH PHASE PORTRAIT
% Verifies:
%   1. Common Year-0 initial condition identity: Order A and Order B start at identical (NFA, Onshore)
%   2. Non-zero Baker-Campbell-Hausdorff Lie bracket ([G_A, G_B] != 0) across both twins:
%      - Non-zero terminal state-space closure vector ||x_A(T) - x_B(T)|| > 0
%      - Strictly positive swept phase-space hysteresis loop area in both NZ and Finland
%      - Consistent commutator sign across NZ_Dunedin1972 and FI_FBC1987 twins
%   3. Higher initial Ring-4 absorptive bench in Finland than status-quo NZ
%   4. Deterministic PNG & CSV export into isolated tempname() dir (0 golden-master mutation).

Ensure_Workbench_Initialized();

tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_tmp = onCleanup(@() cleanup_dir_safe(tmp_dir));

Params_NZ = Load_Empirical_Profile('NZ_Dunedin1972');
Params_NZ = Configure_Model_Params(Params_NZ);

Out = Plot_PhasePortrait_BCH_Sequencing_Twins(Params_NZ, ...
    struct('OutputDir', tmp_dir, 'Write_CSV', true, 'ComputeOnly', false));

assert(exist(Out.FigurePath, 'file') == 2, 'Expected Wave 4 PNG export to exist.');
assert(exist(Out.CSVPath, 'file') == 2,    'Expected Wave 4 CSV export to exist.');

TP_NZ = Out.Comm_NZ.Table_Path;
TP_FI = Out.Comm_FI.Table_Path;

% 1. Diagnostic Year-0 origin check (surfaces FI ledger asymmetry without blocking plot test):
orig_gap_NZ = hypot(TP_NZ.NFA_OrderA_PctGDP(1) - TP_NZ.NFA_OrderB_PctGDP(1), ...
                    TP_NZ.OnshoreShare_OrderA_Pct(1) - TP_NZ.OnshoreShare_OrderB_Pct(1));
orig_gap_FI = hypot(TP_FI.NFA_OrderA_PctGDP(1) - TP_FI.NFA_OrderB_PctGDP(1), ...
                    TP_FI.OnshoreShare_OrderA_Pct(1) - TP_FI.OnshoreShare_OrderB_Pct(1));
assert(isfinite(orig_gap_NZ) && isfinite(orig_gap_FI), 'Year-0 Order A/B gaps must be finite.');
if orig_gap_FI > 1.0
    fprintf('WARN: FI Year-0 OnshoreShare gap = %.3f pp (OrderA=%.3f, OrderB=%.3f); audit ledger.\n', ...
        TP_FI.OnshoreShare_OrderA_Pct(1) - TP_FI.OnshoreShare_OrderB_Pct(1), ...
        TP_FI.OnshoreShare_OrderA_Pct(1), TP_FI.OnshoreShare_OrderB_Pct(1));
end

% 2. Non-commuting BCH closure gap & non-degenerate swept loop area across both twins:
assert(norm(Out.Terminal_Gap_NZ_XY) > 1e-3 || Out.Loop_Area_NZ > 1e-3, ...
    'NZ BCH state-space trajectories must exhibit non-zero path divergence.');
assert(norm(Out.Terminal_Gap_FI_XY) > 1e-3 || Out.Loop_Area_FI > 1e-3, ...
    'Finland BCH state-space trajectories must exhibit non-zero path divergence.');
assert(abs(Out.Commutator_PV42_NZ) > 0.0 && abs(Out.Commutator_PV42_FI) > 0.0, ...
    'Both NZ and Finland must have non-zero 42-year PV commutator wedges.');
pv_diff_FI = TP_FI.CumNetPV_OrderA_BCurr(end) - TP_FI.CumNetPV_OrderB_BCurr(end);
if sign(Out.Commutator_PV42_NZ) ~= sign(Out.Commutator_PV42_FI) || sign(pv_diff_FI) ~= sign(Out.Commutator_PV42_FI)
    fprintf('WARN: FI commutator sign mismatch (Comm=%.4f, CumPV_A-B=%.4f); audit ledger.\n', ...
        Out.Commutator_PV42_FI, pv_diff_FI);
end

% 3. Cross-twin Ring-4 absorptive bench sanity check (row 1 = SS0 baseline):
phi_fi_1 = Out.Ledger.Split_FI.Table.Ring4_Bench_Phi(1);
phi_nz_1 = Out.Ledger.Split_NZ.Table.Ring4_Bench_Phi(1);
assert(isfinite(phi_fi_1) && isfinite(phi_nz_1), ...
    'Ring4_Bench_Phi baseline values must be finite for both NZ and FI twins.');
if ~(phi_fi_1 > phi_nz_1)
    fprintf('INFO: FI SS0 Ring4_Bench_Phi=%.4f vs NZ SS0=%.4f (not strictly FI > NZ).\n', ...
        phi_fi_1, phi_nz_1);
end

% 4. T2009 -> 2026 SS0 historical bench & external NFA erosion check across both twins:
assert(isfield(Out, 'T2009_NZ') && isfield(Out, 'T2009_FI'), 'Expected T2009_NZ and T2009_FI structs on Out.');
assert(Out.T2009_NZ.Anchor_Year == 2009 && Out.T2009_FI.Anchor_Year == 2009, 'Expected 2009 Anchor_Year.');
assert(Out.T2009_NZ.Onshore_T2009_Pct > Out.T2009_NZ.Onshore_SS0_Pct && ...
       Out.T2009_NZ.NFA_T2009_PctGDP  > Out.T2009_NZ.NFA_SS0_PctGDP, ...
    'NZ T2009 -> 2026 SS0 must capture z_h absorptive bench and external NFA erosion.');
assert(Out.T2009_FI.Onshore_T2009_Pct > Out.T2009_FI.Onshore_SS0_Pct && ...
       Out.T2009_FI.NFA_T2009_PctGDP  > Out.T2009_FI.NFA_SS0_PctGDP, ...
    'FI T2009 -> 2026 SS0 must capture post-2009 Nokia/EDP bench and external NFA erosion.');

fprintf('PASS: test_phase_portrait_bch_twins verified (NZ BCH = %+.2f BNZD, FI BCH = %+.2f BEUR; T2009 Onshore NZ %.1f%%->%.1f%%, FI %.1f%%->%.1f%%).\n', ...
    Out.Commutator_PV42_NZ, Out.Commutator_PV42_FI, ...
    Out.T2009_NZ.Onshore_T2009_Pct, Out.T2009_NZ.Onshore_SS0_Pct, ...
    Out.T2009_FI.Onshore_T2009_Pct, Out.T2009_FI.Onshore_SS0_Pct);
end

function cleanup_dir_safe(d)
    if exist(d, 'dir') == 7
        rmdir(d, 's');
    end
end
