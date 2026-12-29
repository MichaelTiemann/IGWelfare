function test_fg3a_4sector_sfc_and_dualuse_gate()
%% WAVE FG3a CONTRACT TEST: 4-SECTOR SFC LEDGER (TABLE 46), TWO-PRICE CGPI & SEAM 5a DUAL-USE GATE
% File: tests/test_fg3a_4sector_sfc_and_dualuse_gate.m
% Verifies:
%   1. Exact UN SNA quadruple-entry row and column conservation (< 1e-12) across NZ_Dunedin1972
%      and FI_FBC1987 in both 4reg and 5reg modes, plus 5reg <-> 4reg theta_comm_r commutation.
%   2. Corporate tax counterfactual dominance: Estonian 0%-retained / 22%-distributed regime
%      reduces cumulative foreign FDI dividend leakage, raises onshore corporate CapEx, and
%      improves terminal NFA_SFC_PctGDP relative to a blanket 12% CIT cut.
%   3. Offshore catastrophe reinsurance closure (ChCh_2011 31.0 BNZD * 0.78 = 24.18 BNZD) and
%      Two-Price civil-construction (pi_CGPI - pi_CPI) real rates-cap purchasing-power erosion.
%   4. Seam 5a Dual-Use R&D bench gate: exact 0-ULP parity on full SS2 ('Integrated_Stewardship_Floor')
%      and strict survival-lift gating (< 1.0) on unfunded R&D benches ('Unbacked_DualUse_NoBench').
%   5. Isolated tempname() CSV export + teardown and zero unapproved numeric literals across
%      Compute_4Sector_FlowOfFunds_Ledger.m and Build_Hysteresis_Stabilization_Floor.m.

Ensure_Workbench_Initialized();
igw_root = getappdata(0, 'IGW_ROOT_DIR');

fprintf('Running test_fg3a_4sector_sfc_and_dualuse_gate...\n');

%% Gate 1: Quadruple-Entry Conservation & 5reg <-> 4reg Spatial Commutation (NZ & FI)
profs = {'NZ_Dunedin1972', 'FI_FBC1987'};
for kp = 1:numel(profs)
    pid = profs{kp};
    S4  = Compute_4Sector_FlowOfFunds_Ledger(pid, struct('Spatial_Mode', '4reg', 'Write_CSV', false));
    S5  = Compute_4Sector_FlowOfFunds_Ledger(pid, struct('Spatial_Mode', '5reg', 'Write_CSV', false));

    assert(S4.Max_Row_Closure_Err < 1e-12 && S4.Max_Col_Closure_Err < 1e-12, ...
        sprintf('%s 4reg quadruple-entry closure exceeded 1e-12 (row=%.3e, col=%.3e)', ...
        pid, S4.Max_Row_Closure_Err, S4.Max_Col_Closure_Err));
    assert(S5.Max_Row_Closure_Err < 1e-12 && S5.Max_Col_Closure_Err < 1e-12, ...
        sprintf('%s 5reg quadruple-entry closure exceeded 1e-12 (row=%.3e, col=%.3e)', ...
        pid, S5.Max_Row_Closure_Err, S5.Max_Col_Closure_Err));

    assert(abs(S4.Commercial_Split.Theta_Comm_National - S5.Commercial_Split.Theta_Comm_National) < 1e-12, ...
        sprintf('%s 5reg <-> 4reg theta_comm_nat commutation drift: %.3e', ...
        pid, abs(S4.Commercial_Split.Theta_Comm_National - S5.Commercial_Split.Theta_Comm_National)));

    assert(S4.Commercial_Split.S3_Oligopoly_PassThrough > S4.Commercial_Split.S1_Exporter_PassThrough, ...
        'Sector 3 oligopoly commercial rates pass-through must exceed Sector 1 exporter pass-through.');

    % Gate 2: Estonian Reinvested z_h Expensing vs Blanket CIT Cut
    CTC = S4.Corporate_Tax_Comparison;
    assert(CTC.Estonian_vs_Blanket_CumFDILeak_Saved_BCurr > 0.0, ...
        sprintf('%s Estonian expensing must save foreign FDI dividend leakage vs blanket CIT cut.', pid));
    assert(CTC.Estonian_vs_Blanket_CumOnshoreCapEx_Gain_BCurr > 0.0, ...
        sprintf('%s Estonian expensing must raise onshore corporate CapEx vs blanket CIT cut.', pid));
    assert(CTC.Estonian_vs_Blanket_Terminal_NFA_Gain_pp > 0.0, ...
        sprintf('%s Estonian expensing must improve terminal NFA/GDP vs blanket CIT cut.', pid));

    % Gate 3: Two-Price CGPI - CPI Real Wedge Monotonicity & Fixed-Wedge Sensitivity Toggle
    TP = S4.TwoPrice_RatesCap_Audit;
    assert(TP.Cap_Infra_Real_Binding_SS0_PctYr < TP.Cap_CPI_Real_Binding_PctYr, ...
        sprintf('%s Two-Price CGPI drift must tighten real civil-construction cap below CPI-real cap.', pid));
    assert(TP.Yr30_Purchasing_Power_Erosion_Ref_Pct < TP.Yr30_Purchasing_Power_Erosion_SS0_Pct, ...
        sprintf('%s SS2 delivery efficiency must attenuate Yr-30 CGPI purchasing-power erosion.', pid));

    S4_Fix = Compute_4Sector_FlowOfFunds_Ledger(pid, struct( ...
        'Spatial_Mode', '4reg', 'Fixed_CGPI_Wedge_Sensitivity', true, 'Write_CSV', false));
    assert(abs(S4_Fix.TwoPrice_RatesCap_Audit.Yr30_Purchasing_Power_Erosion_Ref_Pct - ...
               S4_Fix.TwoPrice_RatesCap_Audit.Yr30_Purchasing_Power_Erosion_SS0_Pct) < 1e-12, ...
        'Fixed_CGPI_Wedge_Sensitivity must hold Reform CGPI erosion equal to SS0.');
end
fprintf('  [PASS] Gates 1-3: Quadruple-entry SFC (< 1e-12), Estonian vs Blanket CIT, and Two-Price CGPI verified on NZ & FI.\n');

%% Gate 4: Historical Offshore Reinsurance Closure (ChCh_2011) & Isolated tempname() Table 46 CSV
tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_tmp = onCleanup(@() rmdir(tmp_dir, 's'));

S_NZ = Compute_4Sector_FlowOfFunds_Ledger('NZ_Dunedin1972', struct( ...
    'Spatial_Mode', '5reg', 'Write_CSV', true, 'OutputDir', tmp_dir));
assert(exist(S_NZ.CSV_Path, 'file') == 2, 'Table 46 CSV was not written to tempname() sandbox.');
assert(height(S_NZ.Table46) == 3, 'Table 46 must contain 3 canonical SFC corporate-tax rows.');
assert(~isempty(strfind(S_NZ.Epistemic_Stamp, 'E1')) && ~isempty(strfind(S_NZ.Epistemic_Stamp, 'E2')), ...
    'Epistemic stamp must carry E1 and E2 tags.');

assert(S_NZ.Historical_Reinsurance.Has_Historical_Events, 'NZ must resolve historical reinsurance closure.');
T_Reins = S_NZ.Historical_Reinsurance.Event_Table;
idx_ch  = find(strcmp(T_Reins.Event_ID, 'ChCh_2011'), 1, 'first');
assert(~isempty(idx_ch) && T_Reins.Offshore_Reinsurance_Inflow_BCurr(idx_ch) > 20.0, ...
    'ChCh_2011 offshore reinsurance inflow must capture ~24.2 BNZD capital-account transfer.');

S_E3 = Compute_4Sector_FlowOfFunds_Ledger('NZ_Dunedin1972', struct( ...
    'Enable_E3_MNE_ProfitShifting', true, 'Write_CSV', false));
assert(~isempty(strfind(S_E3.Epistemic_Stamp, 'E3')), 'Opt-in MNE profit-shifting must carry E3 stamp.');
fprintf('  [PASS] Gate 4: ChCh_2011 offshore reinsurance closure, E3 toggle, and tempname() Table 46 CSV verified.\n');

%% Gate 5: Seam 5a Dual-Use R&D Bench Gate (0-ULP SS2 Parity & Unfunded-Bench Gating)
P5_NZ   = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'Spatial_Mode', '5reg'));
DS5_NZ  = Load_Empirical_Profile('NZ_Dunedin1972', '5reg');
Spec_NZ = Load_Resilience_And_Shock_Spec(DS5_NZ);

Stab_SS2 = Build_Hysteresis_Stabilization_Floor(P5_NZ, Spec_NZ, 'Integrated_Stewardship_Floor');
Stab_NoB = Build_Hysteresis_Stabilization_Floor(P5_NZ, Spec_NZ, 'Unbacked_DualUse_NoBench');
Stab_OrA = Build_Hysteresis_Stabilization_Floor(P5_NZ, Spec_NZ, 'Order_A_Offshore_First');

assert(Stab_SS2.Bench_Gate_Ratio == 1.0, 'Full SS2 Bench_Gate_Ratio must equal 1.0 identically (0-ULP parity).');
assert(Stab_NoB.Bench_Gate_Ratio > 0.0 && Stab_NoB.Bench_Gate_Ratio < 1.0, ...
    'Unfunded R&D bench (-C21/-C22/-C31) must yield Bench_Gate_Ratio strictly in (0, 1).');
assert(all(Stab_NoB.DualUse_Signal_Row < Stab_SS2.DualUse_Signal_Row), ...
    'Unfunded R&D bench must strictly reduce regional Dual-Use stabilization signal.');
assert(all(Stab_OrA.Survival_Floor_Lift_Row < Stab_NoB.Survival_Floor_Lift_Row), ...
    'Order A Offshore-First must yield lower provincial survival lift than onshore Dual-Use.');
fprintf('  [PASS] Gate 5: Seam 5a Dual-Use R&D bench gate (1.000 SS2 parity vs %.3f unfunded bench) verified.\n', ...
    Stab_NoB.Bench_Gate_Ratio);

%% Gate 6: Automated Numeric Literal & Zero-Tab Audit
tab_ch = char(9);
audit_targets = { ...
    fullfile(igw_root, 'src', 'ledgers', 'Compute_4Sector_FlowOfFunds_Ledger.m'), ...
    fullfile(igw_root, 'src', 'ledgers', 'Build_Hysteresis_Stabilization_Floor.m')};

for kf = 1:numel(audit_targets)
    fpath = audit_targets{kf};
    txt_f = fileread(fpath);
    assert(isempty(strfind(txt_f, tab_ch)), sprintf('Literal tab found in %s', fpath));
    bad_lits = audit_unapproved_numeric_literals_local(fpath);
    [~, fn_s, ext_s] = fileparts(fpath);
    assert(isempty(bad_lits), sprintf('Unapproved numeric literals in %s%s: %s', ...
        fn_s, ext_s, strjoin(bad_lits, ', ')));
end
self_test_file = fullfile(igw_root, 'tests', 'test_fg3a_4sector_sfc_and_dualuse_gate.m');
assert(isempty(strfind(fileread(self_test_file), tab_ch)), 'Literal tab found in FG3a test file.');
fprintf('  [PASS] Gate 6: Zero unapproved numeric literals across FG3a ledger modules.\n');

fprintf('[PASS] test_fg3a_4sector_sfc_and_dualuse_gate passed all gates.\n');
end

function bad = audit_unapproved_numeric_literals_local(mfile_path)
raw_txt = fileread(mfile_path);
lines   = strsplit(raw_txt, char(10));
allowed = {'0', '0.0', '1', '1.0', '2', '2.0', '10', '10.0', '100', '100.0', ...
           '1e-6', '1e-12', '1e-13', '1e-14', '1e-15'};
bad_set = {};
for i = 1:numel(lines)
    sc = strip_comment_and_strings_local(lines{i});
    toks = regexp(sc, '(?<![A-Za-z0-9_])(\d+\.?\d*(?:[eE][+-]?\d+)?)(?![A-Za-z0-9_])', 'match');
    for k = 1:numel(toks)
        tk = toks{k};
        if ~ismember(lower(tk), allowed)
            bad_set{end + 1} = sprintf('L%d:%s', i, tk); %#ok<AGROW>
        end
    end
end
bad = unique(bad_set, 'stable');
end

function out = strip_comment_and_strings_local(ln)
chars  = char(ln);
n      = numel(chars);
buf    = repmat(' ', 1, n);
in_str = false;
idx    = 1;
while idx <= n
    ch = chars(idx);
    if ~in_str && ch == '%'
        break;
    elseif ch == ''''
        prev_ok = (idx == 1) || ~isempty(regexp(chars(idx - 1), '[\s\(\[\{,=;:~&|\+\-\*/<>]', 'once'));
        if ~in_str && prev_ok
            in_str = true;
        elseif in_str
            if idx < n && chars(idx + 1) == ''''
                idx = idx + 1;
            else
                in_str = false;
            end
        else
            buf(idx) = ch;
        end
    elseif ~in_str
        buf(idx) = ch;
    end
    idx = idx + 1;
end
out = buf;
end
