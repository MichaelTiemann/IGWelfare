function test_phase_portrait_helm_nmp()
%% UNIT TEST: WAVE 1 HELM NMP & STOP-GO DUAL PHASE-SPACE PORTRAIT
% Verifies:
%   1. Exact phase-space topology & calculus-to-nullcline identities across NZ & FI twins:
%      - Year 3 NMP Stern-Kick sits strictly inside Quadrant II (Radar < 0, True_Heading > 0)
%      - Fire-Sale books a positive early cash mirage (pk_fs > 0) while True_FireSale_t and
%        cumulative societal net worth plunge deeply negative by horizon end
%      - Chronological ordering: Yr_True_Breakeven < Yr_CumTrue_Zero_T0 < Yr_Cash_Breakeven < Yr_CumCash_Zero_T0
%      - Nullcline crossings in t=0 cumulative stock space sit squarely on Y=0 and X=0
%   2. Deterministic PNG & CSV export into isolated tempname() scratch dir (0 golden-master mutation).

Ensure_Workbench_Initialized();

tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_tmp = onCleanup(@() cleanup_dir_safe(tmp_dir));

% --- 1. Full Render & Export Check on Default NZ Profile ---
Params_NZ = Load_Empirical_Profile('NZ_Dunedin1972');
Params_NZ = Configure_Model_Params(Params_NZ);

Out_NZ = Plot_PhasePortrait_Helm_NMP_And_StopGo(Params_NZ, ...
    struct('OutputDir', tmp_dir, 'Write_CSV', true, 'ComputeOnly', false));

assert(exist(Out_NZ.FigurePath, 'file') == 2, 'Expected PNG export file to exist.');
assert(exist(Out_NZ.CSVPath, 'file') == 2,    'Expected CSV table export to exist.');

% Quadrant II Stern-Kick at t = 3 (index 4):
assert(Out_NZ.Ledger.Radar_Reform_t(4) < 0.0, 'Yr 3 Radar_Reform_t must dip negative (NMP stern-kick).');
assert(Out_NZ.Ledger.True_Heading_t(4) > 0.0, 'Yr 3 True_Heading_t must climb positive (Q-II lift).');

% Fire-Sale Mirage -> Monopoly Reef Decay:
pk_fs = max(Out_NZ.Ledger.Radar_FireSale_t(1:6));
assert(pk_fs > 0.0, 'Fire-Sale must book a positive early 1D radar/cash pulse in Years 0-5.');
assert(Out_NZ.Ledger.True_FireSale_t(end) < 0.0, ...
    'Fire-Sale true societal flow must turn strictly negative under monopoly & deferred-renewal drag.');
assert(Out_NZ.Cum_True_Fire_t(end) < 0.0, ...
    'Cumulative Fire-Sale societal net worth must end strictly negative.');

% Exact ordering & nullcline consistency of the 4 breakeven milestones on t=0 stock integral:
ms = Out_NZ.Milestone_Years;
assert(all(diff(ms) > 0), 'Expected strict ordering: True_Flow < CumTrue_T0 < Cash_Flow < CumCash_T0.');
assert(abs(Out_NZ.Milestone_Cum_XY(2, 2)) < 1.0, 'Milestone 2 must lie on horizontal Y=0 nullcline.');
assert(abs(Out_NZ.Milestone_Cum_XY(4, 1)) < 1.0, 'Milestone 4 must lie on vertical X=0 nullcline.');
assert(Out_NZ.Cum_Cash_Reform_t(end) > 0.0 && Out_NZ.Cum_True_Reform_t(end) > 0.0, ...
    'Terminal Year-34 Reform balance sheet must reach Quadrant I net surplus.');

% --- 2. Out-of-Sample Finnish Twin Topology Parity (ComputeOnly fast gate) ---
Params_FI = Load_Empirical_Profile('FI_FBC1987');
Params_FI = Configure_Model_Params(Params_FI);

Out_FI = Plot_PhasePortrait_Helm_NMP_And_StopGo(Params_FI, ...
    struct('OutputDir', tmp_dir, 'Write_CSV', false, 'ComputeOnly', true));

assert(Out_FI.Ledger.Radar_Reform_t(4) < 0.0 && Out_FI.Ledger.True_Heading_t(4) > 0.0, ...
    'Finnish twin must preserve Q-II NMP stern-kick topology.');
assert(max(Out_FI.Ledger.Radar_FireSale_t(1:6)) > 0.0 && Out_FI.Cum_True_Fire_t(end) < 0.0, ...
    'Finnish twin must preserve Fire-Sale upfront cash mirage vs. cumulative wealth loss.');
assert(all(diff(Out_FI.Milestone_Years) > 0), ...
    'Finnish twin must preserve 4-milestone breakeven sequence.');

fprintf('PASS: test_phase_portrait_helm_nmp verified (NZ milestones = [%.1f, %.1f, %.1f, %.1f] yrs).\n', ...
    ms(1), ms(2), ms(3), ms(4));
end

function cleanup_dir_safe(d)
    if exist(d, 'dir') == 7
        rmdir(d, 's');
    end
end
