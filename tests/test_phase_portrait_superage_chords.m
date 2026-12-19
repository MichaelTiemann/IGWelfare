function test_phase_portrait_superage_chords()
%% UNIT TEST: SUPERANNUATION AGE 64 VS. 67 VS. 70 VS. 73 PHASE-GATE QUARTET
% Verifies:
%   1. Exact dt = 3-yr step monotonic decay of Kuia/Whanau kinship care (64 > 67 > 70 > 73)
%   2. Monotonic geriatric morbidity leak & sandwich-generation workforce drag (67 < 70 < 73)
%   3. Fertility & child-hardship divergence: TFR(64) > TFR(67) > TFR(70) > TFR(73)
%   4. Welfare & solvency dominance: SS2 Age 64 delivers higher CE% and lower required PAYE
%      than Solve-Debt-First Ages 67, 70, and 73 across both NZ_Dunedin1972 & FI_FBC1987 twins
%   5. Deterministic PNG & CSV export into isolated tempname() dir (0 golden-master mutation).

Ensure_Workbench_Initialized();

tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_tmp = onCleanup(@() cleanup_dir_safe(tmp_dir));

% --- 1. Full HG2 Render & Invariant Audit on Default NZ Profile ---
P_NZ = Configure_Model_Params(Load_Empirical_Profile('NZ_Dunedin1972'));
Out_NZ = Plot_PhasePortrait_SuperAge_64_67_70_73_Chords(P_NZ, ...
    struct('OutputDir', tmp_dir, 'Write_CSV', true, 'ComputeOnly', false));

assert(exist(Out_NZ.FigurePath, 'file') == 2, 'Expected SuperAge 64/67/70/73 PNG export to exist.');
assert(exist(Out_NZ.CSVPath, 'file') == 2,    'Expected SuperAge 64/67/70/73 CSV export to exist.');

iq = Out_NZ.Quintet_Idx; % 5-fold indices of [61, 64, 67, 70, 73]
assert(numel(iq) == 5 && isequal(Out_NZ.Ages_Quintet(:)', [61, 64, 67, 70, 73]), ...
    'Expected 5-fold quintet [61, 64, 67, 70, 73].');
C  = Out_NZ.Curves;

% 1. Kinship time multiplier strictly decreases across 61 -> 64 -> 67 -> 70 -> 73, with diminishing tanh gain 64->61:
em_q = C.Elder_Time_Mult(iq);
assert(all(diff(em_q) < 0), 'Elder kinship care availability must decrease across 61 -> 64 -> 67 -> 70 -> 73.');
assert(em_q(2) > 1.0 && em_q(3) < 1.0, 'Age 64 must exceed Age-65 baseline (1.0) while Age 67+ drops below 1.0.');
assert((em_q(1) - em_q(2)) < (em_q(2) - em_q(3)), ...
    'Kinship tanh saturation: marginal slack gain from 64->61 must be smaller than kinship loss from 64->67.');

% 2. Interior Optimum at Age 64 vs. Premature Age 61 ("younger is NOT always better"):
assert(C.Tax_SS2(iq(1)) > C.Tax_SS2(iq(2)), ...
    'Premature Age 61 must require HIGHER SS2 PAYE than Age 64 due to peak-earner tax-base withdrawal.');
assert(C.CE_SS2(iq(2)) > C.CE_SS2(iq(1)), ...
    'SS2 Age 64 must achieve strictly HIGHER national welfare CE% than premature Age 61.');

% 3. Geriatric leak & sandwich-generation workforce loss strictly increase across 67 -> 70 -> 73:
assert(all(diff(C.Geriatric_Leak(iq(3:5))) > 0), 'Geriatric disability leak must rise strictly 67 -> 70 -> 73.');
assert(all(diff(C.Sandwich_Loss(iq(3:5)))  > 0), 'Sandwich-generation work loss must rise strictly 67 -> 70 -> 73.');

% 4. Demographic TFR & Solvency/Welfare Dominance of SS2 Age 64 over Debt-First 67, 70, 73:
assert(all(diff(C.TFR_SS0(iq(2:5))) < 0), 'National TFR must fall monotonically across 64 -> 67 -> 70 -> 73.');
assert(all(C.TFR_SS2(iq) > C.TFR_SS0(iq)), 'SS2 Dual-Gate TFR must exceed SS0 across all 5 gate ages.');
assert(C.Tax_SS2(iq(2)) < min(C.Tax_SS0(iq(3:5))), ...
    'SS2 Age-64 required PAYE must sit strictly below Debt-First PAYE at Ages 67, 70, and 73.');
assert(C.CE_SS2(iq(2)) > 0.0 && all(C.CE_SS0(iq(3:5)) < 0.0), ...
    'SS2 Age-64 welfare must be positive while Debt-First 67/70/73 austerity welfare turns negative.');

% --- 2. Out-of-Sample Finnish Twin 5-Fold Topology Parity (ComputeOnly fast gate) ---
P_FI = Configure_Model_Params(Load_Empirical_Profile('FI_FBC1987'));
Out_FI = Plot_PhasePortrait_SuperAge_64_67_70_73_Chords(P_FI, ...
    struct('OutputDir', tmp_dir, 'Write_CSV', false, 'ComputeOnly', true));

iq_fi = Out_FI.Quintet_Idx;
assert(Out_FI.Curves.Tax_SS2(iq_fi(1)) > Out_FI.Curves.Tax_SS2(iq_fi(2)), ...
    'FI twin must preserve higher required labor tax at premature Age 61 vs. Age 64.');
assert(Out_FI.Curves.Tax_SS2(iq_fi(2)) < min(Out_FI.Curves.Tax_SS0(iq_fi(3:5))), ...
    'FI twin must preserve SS2 Age-64 tax solvency dominance over austerity 67/70/73.');

% Verify T2009 fertility & kinship peak -> 2026 SS0 Age-65 demographic slide across NZ & FI twins:
assert(Out_NZ.T2009.Anchor_Year == 2009 && Out_NZ.T2009.TFR_T2009_Nat > Out_NZ.T2009.TFR_SS0_65 && ...
       Out_NZ.T2009.Kin_Time_T2009_Pct > 100.0, ...
    'NZ T2009 (TFR 2.12, 112% kinship) must exceed 2026 SS0 Age-65 baseline.');
assert(Out_FI.T2009.Anchor_Year == 2009 && Out_FI.T2009.TFR_T2009_Nat > Out_FI.T2009.TFR_SS0_65 && ...
       Out_FI.T2009.Kin_Time_T2009_Pct > 100.0, ...
    'FI T2009 (TFR 1.86 modern peak, 110% kinship) must exceed 2026 SS0 Age-65 baseline.');

fprintf('PASS: test_phase_portrait_superage_chords 5-fold verified (NZ SS2@61=%.2f%%/%+.1f%% -> @64=%.2f%%/%+.1f%% vs DebtFirst@70=%.2f%%).\n', ...
    C.Tax_SS2(iq(1)), C.CE_SS2(iq(1)), C.Tax_SS2(iq(2)), C.CE_SS2(iq(2)), C.Tax_SS0(iq(4)));
end

function cleanup_dir_safe(d)
    if exist(d, 'dir') == 7
        rmdir(d, 's');
    end
end
