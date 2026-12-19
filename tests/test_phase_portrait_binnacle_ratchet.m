function test_phase_portrait_binnacle_ratchet()
%% UNIT TEST: WAVE 3 BINNACLE RATCHET & STOCHASTIC BASINS PHASE PORTRAIT
% Verifies:
%   1. Historical & Chokepoint NZ Binnacle Sawtooth topology (Table 43 + Balance Sheet):
%      - Every shock draws down composite S1-S5 slack (Post < Pre)
%      - Counterfactual SS2 terminal/chokepoint debt sits strictly below SS0 debt
%      - Leontief cascade spectral radius compresses under SS2 (rho_SS2 < rho_SS0)
%   2. 75-Year Stochastic Decadal Ratchet topology (Table 40 Mode C) across NZ & FI twins:
%      - Unreplenished SS0 shocks ratchet terminal debt higher and CE welfare lower
%      - Self-replenishing SS2 stays in the high-welfare, low-debt basin with ROV > 0
%   3. Deterministic PNG & CSV export into isolated tempname() dir (0 golden-master mutation).

Ensure_Workbench_Initialized();

tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_tmp = onCleanup(@() cleanup_dir_safe(tmp_dir));

% --- 1. Full HG2 Render & Invariant Audit on Default NZ Profile ---
Params_NZ = Load_Empirical_Profile('NZ_Dunedin1972');
Params_NZ = Configure_Model_Params(Params_NZ);

Out_NZ = Plot_PhasePortrait_Binnacle_Ratchet_Basins(Params_NZ, ...
    struct('OutputDir', tmp_dir, 'Write_CSV', true, 'ComputeOnly', false));

assert(exist(Out_NZ.FigurePath, 'file') == 2, 'Expected Wave 3 PNG export to exist.');
assert(exist(Out_NZ.CSVPath, 'file') == 2,    'Expected Wave 3 CSV export to exist.');

% Panel A invariants (Historical & Chokepoint Binnacle Sawtooth):
assert(all(Out_NZ.Hist_Slack_Post_Pct < Out_NZ.Hist_Slack_Pre_Pct), ...
    'Every historical/chokepoint shock must draw down composite S1-S5 binnacle slack.');
assert(Out_NZ.Hist_Debt_End_SS2(end) < Out_NZ.Hist_Debt_End_SS0(end), ...
    'Counterfactual SS2 chokepoint end-debt must sit strictly below status-quo SS0 end-debt.');
assert(Out_NZ.Rho_SS2 < Out_NZ.Rho_SS0, ...
    'SS2 binnacle replenishment must compress Leontief cascade spectral radius rho(Gamma).');
assert(Out_NZ.RED_Frontier_Mult > 1.0, ...
    'SS2 reverse-stress RED failure frontier must expand relative to SS0.');

% Panel B invariants (75-Year Stochastic Decadal Ratchet & ROV):
MC_NZ = Out_NZ.ModeC;
assert(MC_NZ.Debt_SS0_Shocked_T(end) > MC_NZ.Debt_SS0_Unshocked_T(end), ...
    'Unreplenished SS0 decadal shocks must ratchet terminal net debt above unshocked SS0.');
assert(MC_NZ.CE_SS0_Shocked_T(end) < MC_NZ.CE_SS0_Unshocked_T(end), ...
    'Unreplenished SS0 decadal shocks must deepen terminal cohort welfare loss.');
assert(MC_NZ.CE_SS2_Shocked_T(end) > 0.0 && MC_NZ.Debt_SS2_Shocked_T(end) < MC_NZ.Debt_SS0_Shocked_T(end), ...
    'Shocked SS2 orbit must remain in the positive-welfare, low-debt solvency basin.');
assert(MC_NZ.ROV_Mean_CE_pp > 0.0 && MC_NZ.ROV_PV2pct_BCurr > 0.0, ...
    'Resilience Option Value (ROV) must be strictly positive.');

% --- 2. Out-of-Sample Finnish Twin Topology Parity (ComputeOnly fast gate) ---
Params_FI = Load_Empirical_Profile('FI_FBC1987');
Params_FI = Configure_Model_Params(Params_FI);

Out_FI = Plot_PhasePortrait_Binnacle_Ratchet_Basins(Params_FI, ...
    struct('OutputDir', tmp_dir, 'Write_CSV', false, 'ComputeOnly', true));

assert(Out_FI.Rho_SS2 < Out_FI.Rho_SS0, ...
    'Finnish twin must preserve Leontief cascade spectral compression under SS2.');
assert(Out_FI.ModeC.Debt_SS0_Shocked_T(end) > Out_FI.ModeC.Debt_SS2_Shocked_T(end), ...
    'Finnish twin must preserve decadal debt-ratchet separation between SS0 and SS2.');
assert(Out_FI.ModeC.ROV_Mean_CE_pp > 0.0, ...
    'Finnish twin must preserve strictly positive Resilience Option Value.');

% T2009 -> 2026 pre-Yr-0 debt & slack ratchet check across NZ and FI twins:
assert(Out_NZ.T2009_Year == 2009 && abs(Out_NZ.T2009_Debt_PctGDP - 9.5) < 1e-12, ...
    'Expected NZ T2009 pre-quake net debt anchor of 9.5% GDP.');
assert(Out_NZ.T2009_Debt_PctGDP < MC_NZ.Debt_SS0_Unshocked_T(1) && ...
       Out_NZ.T2009_Slack_Pct   > Out_NZ.Hist_Slack_Post_Pct(end), ...
    'NZ T2009 must sit at lower debt and higher composite slack than post-ratchet SS0.');
assert(Out_FI.T2009_Year == 2009 && abs(Out_FI.T2009_Debt_PctGDP - 41.7) < 1e-12 && ...
       Out_FI.T2009_Debt_PctGDP < Out_FI.ModeC.Debt_SS0_Unshocked_T(1), ...
    'FI T2009 must sit at 41.7% EDP debt below 2026 84.5% VM S2 starting debt.');

fprintf('PASS: test_phase_portrait_binnacle_ratchet verified (NZ ROV = %+.2f pp CE / %+.1f BNZD, FI ROV = %+.2f pp CE; T2009 Debt NZ %.1f%%, FI %.1f%%).\n', ...
    MC_NZ.ROV_Mean_CE_pp, MC_NZ.ROV_PV2pct_BCurr, Out_FI.ModeC.ROV_Mean_CE_pp, ...
    Out_NZ.T2009_Debt_PctGDP, Out_FI.T2009_Debt_PctGDP);
end

function cleanup_dir_safe(d)
    if exist(d, 'dir') == 7
        rmdir(d, 's');
    end
end
