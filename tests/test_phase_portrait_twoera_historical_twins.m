function test_phase_portrait_twoera_historical_twins()
%% UNIT TEST: A1 TWO-ERA HISTORICAL PHASE PORTRAIT (T0 -> T2009 -> SS0)
% Verifies exact 1e-12 chord parity with the 7-stage A1 master sheet at T0 and SS0,
% exact 1e-12 two-era persona-shift additivity, substantive NZ vs. FI two-era contrasts,
% and headless ISO A1 PNG + CSV export.

Ensure_Workbench_Initialized();

tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_tmp = onCleanup(@() cleanup_dir_te(tmp_dir)); %#ok<NASGU>

Out2E = Plot_PhasePortrait_A1_TwoEra_Historical_Twins( ...
    struct('OutputDir', tmp_dir, 'Write_CSV', true, 'ComputeOnly', false));
Out7S = Plot_PhasePortrait_A1_SevenStage_Lifecycle_Twins( ...
    struct('OutputDir', tmp_dir, 'Write_CSV', false, 'ComputeOnly', true));

assert(exist(Out2E.FigurePath, 'file') == 2, 'Expected A1 Two-Era Historical PNG export to exist.');
assert(exist(Out2E.CSVPath, 'file') == 2,    'Expected A1 Two-Era Historical CSV export to exist.');

SNZ = Out2E.Twin_NZ.Static; % [1:T0, 2:T2009, 3:SS0]
SFI = Out2E.Twin_FI.Static;

% 1. Exact 1e-12 chord parity at T0 (Row 1) and SS0 (Row 5) against the 7-stage master sheet:
chords = {'Chord_PreDist', 'Chord_OldBeq', 'Chord_RentExt', 'Chord_TaxDebt', 'Chord_KinCare', 'Chord_Tuakana'};
for k = 1:numel(chords)
    ck = chords{k};
    assert(abs(SNZ(1).(ck) - Out7S.Twin_NZ.Static(1).(ck)) < 1e-12, sprintf('NZ T0 %s drifted vs 7-stage sheet.', ck));
    assert(abs(SNZ(3).(ck) - Out7S.Twin_NZ.Static(2).(ck)) < 1e-12, sprintf('NZ SS0 %s drifted vs 7-stage sheet.', ck));
    assert(abs(SFI(1).(ck) - Out7S.Twin_FI.Static(1).(ck)) < 1e-12, sprintf('FI T0 %s drifted vs 7-stage sheet.', ck));
    assert(abs(SFI(3).(ck) - Out7S.Twin_FI.Static(2).(ck)) < 1e-12, sprintf('FI SS0 %s drifted vs 7-stage sheet.', ck));
end

% 2. Exact 1e-12 two-era persona-shift additivity:
assert(Out2E.Twin_NZ.Shift_Additivity_Err < 1e-12, 'NZ Era1 + Era2 persona shift additivity failed.');
assert(Out2E.Twin_FI.Shift_Additivity_Err < 1e-12, 'FI Era1 + Era2 persona shift additivity failed.');

% 3. Substantive Two-Era NZ vs. Finland contrasts:
assert(SNZ(1).Q_Max < SNZ(2).Q_Max && SNZ(2).Q_Max < SNZ(3).Q_Max, ...
    'NZ Q_Max must rise monotonically T0 -> T2009 -> SS0.');
assert(SNZ(2).tau_b_Pct == 0.0 && SNZ(1).tau_b_Pct > 0.0, ...
    'NZ estate duty repeal must appear by T2009.');
assert((SNZ(3).Debt_PctGDP - SNZ(2).Debt_PctGDP) > 25.0, ...
    'NZ post-2009 debt accumulation must dominate Era 2.');
assert(SFI(2).Hardship_Pct < SFI(1).Hardship_Pct - 10.0, ...
    'Finland early hardship compression must be banked by T2009.');
assert((SFI(3).Psy_Load - SFI(2).Psy_Load) > (SFI(2).Psy_Load - SFI(1).Psy_Load), ...
    'Finland HILMO adolescent psychiatric surge must concentrate post-2009.');
assert((SFI(3).Debt_PctGDP - SFI(2).Debt_PctGDP) > 35.0, ...
    'Finland VM S2 sovereign debt buildup must surge post-2009.');

fprintf(['PASS: test_phase_portrait_twoera_historical_twins verified (1e-12 parity with 7-stage sheet)\n' ...
         '      T2009 Pivot: NZ [Debt=%.1f%%, Q=%.2fx, Str=%.1f%%] | FI [Debt=%.1f%%, Q=%.2fx, Str=%.1f%%].\n'], ...
    SNZ(2).Debt_PctGDP, SNZ(2).Q_Max, SNZ(2).Hardship_Pct, ...
    SFI(2).Debt_PctGDP, SFI(2).Q_Max, SFI(2).Hardship_Pct);
end

function cleanup_dir_te(d)
    if exist(d, 'dir') == 7
        rmdir(d, 's');
    end
end
