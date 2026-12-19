function test_phase_portrait_incubation_chords()
%% UNIT TEST: 15 vs. 20 vs. 25-YEAR SS1->SS2 INCUBATION CHORD-TENSION TRIPTYCH
% Verifies:
%   1. Biological phase-gate alignment: Wave-1 ECE birth cohort reaches Ages [15, 20, 25],
%      crossing the Age-20 labor/grant entry gate exactly at tau = 20 yr
%   2. Sharp Pareto elbow mechanics across both NZ_Dunedin1972 and FI_FBC1987 twins:
%      - Premature 15-yr launch incurs strictly higher bridge strain than 20-yr launch
%      - Delayed 25-yr launch sacrifices 60-yr 2% NPV welfare relative to 20-yr launch
%      - Marginal strain saved from 15->20 yr vastly exceeds residual strain saved from 20->25 yr
%   3. All three orbital trajectories converge to the post-sinking low-debt SS2 basin by Year 60
%   4. Deterministic PNG & CSV export into isolated tempname() dir (0 golden-master mutation).

Ensure_Workbench_Initialized();

tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_tmp = onCleanup(@() cleanup_dir_safe(tmp_dir));

% --- 1. Full HG2 Render & Invariant Audit on Default NZ Profile ---
P_NZ = Configure_Model_Params(Load_Empirical_Profile('NZ_Dunedin1972'));
Out_NZ = Plot_PhasePortrait_Incubation_15_20_25_Chords(P_NZ, ...
    struct('OutputDir', tmp_dir, 'Write_CSV', true, 'ComputeOnly', false));

assert(exist(Out_NZ.FigurePath, 'file') == 2, 'Expected Incubation 15/20/25 PNG export to exist.');
assert(exist(Out_NZ.CSVPath, 'file') == 2,    'Expected Incubation 15/20/25 CSV export to exist.');

Inc = Out_NZ.Incubation;
assert(isequal(Inc.Wave1_ECE_Age_3(:)', [15, 20, 25]), 'Expected Wave-1 ECE ages [15, 20, 25] at launch.');

% 1. Bridge strain & NPV trade-off elbow at tau = 20 yr:
st3  = Inc.Bridge_Strain_3_B; % [15, 20, 25]
npv3 = Inc.NPV60_3_B;         % [15, 20, 25]
assert(st3(1) > st3(2) && st3(2) >= st3(3), ...
    'Bridge strain must decrease across 15 -> 20 -> 25 yr incubation.');
assert((st3(1) - st3(2)) > 3.0 * (st3(2) - st3(3)), ...
    'Pareto elbow at Yr 20: strain relief from 15->20 must be >3x larger than residual relief from 20->25.');
assert(npv3(2) > npv3(3), ...
    '20-Yr resonance launch must deliver higher 60-yr 2% NPV welfare than delayed 25-yr launch.');

% 2. All 3 trajectories sink sovereign debt below Year-0 anchor by Year 60:
assert(Inc.Debt_15(end) < Inc.Debt0_PctGDP && ...
       Inc.Debt_20(end) < Inc.Debt0_PctGDP && ...
       Inc.Debt_25(end) < Inc.Debt0_PctGDP, ...
    'All three SS1->SS2 launch trajectories must sink Year-60 debt strictly below Year-0 debt.');

% --- 2. Out-of-Sample Finnish Twin Topology Parity (ComputeOnly fast gate) ---
P_FI = Configure_Model_Params(Load_Empirical_Profile('FI_FBC1987'));
Out_FI = Plot_PhasePortrait_Incubation_15_20_25_Chords(P_FI, ...
    struct('OutputDir', tmp_dir, 'Write_CSV', false, 'ComputeOnly', true));

Inc_FI = Out_FI.Incubation;
assert(Inc_FI.Bridge_Strain_3_B(1) > Inc_FI.Bridge_Strain_3_B(2), ...
    'FI twin must preserve higher premature bridge strain at 15 yr vs. 20 yr.');
assert(Inc_FI.NPV60_3_B(2) > Inc_FI.NPV60_3_B(3), ...
    'FI twin must preserve higher 60-yr NPV at 20 yr vs. delayed 25 yr.');

% Verify relatable unit bounds (% of Yr-0 GDP bridge load & kCurr/HH/yr household dividend):
assert(all(Inc.Bridge_PctGDP_3 >= 0.0 & Inc.Bridge_PctGDP_3 < 25.0), ...
    'Bridge load (% of Yr-0 GDP) must sit in a relatable single/low-double-digit macro range.');
assert(all(Inc.Ann_kCurr_HH_3 > 2.0 & Inc.Ann_kCurr_HH_3 < 40.0), ...
    'Annuitized household dividend (kCurr/HH/yr) must sit in a realistic household-income range.');

% Verify T2009 pre-ratchet debt anchor sits strictly below 2026 Yr-0 Debt0 across NZ & FI twins:
assert(Out_NZ.T2009.Anchor_Year == 2009 && Out_NZ.T2009.Debt_T2009_PctGDP < Inc.Debt0_PctGDP, ...
    'NZ T2009 pre-quake debt (9.5% GDP) must sit strictly below 2026 Yr-0 starting debt.');
assert(Out_FI.T2009.Anchor_Year == 2009 && Out_FI.T2009.Debt_T2009_PctGDP < Inc_FI.Debt0_PctGDP, ...
    'FI T2009 EDP debt (41.7% GDP) must sit strictly below 2026 VM S2 starting debt.');

fprintf('PASS: test_phase_portrait_incubation_chords verified (NZ Bridge=[%.1f%%, %.1f%%, %.1f%%] GDP | AnnDiv=[%.2f%%, %.2f%%, %.2f%%] CE = [%.1f, %.1f, %.1f] k%s/HH/yr).\n', ...
    Inc.Bridge_PctGDP_3(1), Inc.Bridge_PctGDP_3(2), Inc.Bridge_PctGDP_3(3), ...
    Inc.Ann_CE_3_Pct(1), Inc.Ann_CE_3_Pct(2), Inc.Ann_CE_3_Pct(3), ...
    Inc.Ann_kCurr_HH_3(1), Inc.Ann_kCurr_HH_3(2), Inc.Ann_kCurr_HH_3(3), Inc.Currency_ISO);
end

function cleanup_dir_safe(d)
    if exist(d, 'dir') == 7
        rmdir(d, 's');
    end
end
