function test_h2c_coupled_hysteresis_fixedpoint()
%% WAVE H2-C VERIFICATION: COUPLED DIXIT-PINDYCK & GUMBEL HYSTERESIS FIXED POINT + LITERAL AUDIT
% File: tests/test_h2c_coupled_hysteresis_fixedpoint.m
% Verifies:
%   1. Twin YAML Schema, Inheritance (NZ_Dunedin1972/NZ_GUiNZ2009 & FI_FBC1987/FI_Peruskoulu1967),
%      and 0-ULP unperturbed SS0 Survival-Basin Invariance.
%   2. Dixit-Pindyck Sunk-Cost Deadband Path Asymmetry & Commercial Tax-Base Amplification
%      across both NZ and FI twins.
%   3. Eval_Spatial_Bellman_Exception 0-ULP Table 43C baseline invariance when
%      Enable_Coupled_Hysteresis = false vs true, Anderson convergence (< 1e-6), 1.0x Kronecker
%      preservation, three-regime Table 43D ordering, and isolated tempname() CSV export.
%   4. End-to-end Coupled Bellman Fixed Point on FI_FBC1987 (Eastern/Northern corridor deadband
%      shock) AND Joint Horizon-2 (H2-A z_haz + H2-B Rates Cap + H2-C Hysteresis, 2.0x Kronecker)
%      on NZ_Dunedin1972.
%   5. Pan-Horizon-2 Zero-Magic-Number Literal Audit & Redundant-isstruct Contract Hygiene Audit
%      across all 7 new Horizon-2 modules.

this_dir = fileparts(mfilename('fullpath'));
root_dir = fileparts(this_dir);
addpath(root_dir);
setup_igw_paths();

fprintf('=== Running Wave H2-C Coupled De-Industrialization & De-Population Hysteresis Tests ===\n');

%% 1. Twin YAML Schema, Inheritance & SS0 0-ULP Survival-Basin Invariance
profs_all = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987', 'FI_Peruskoulu1967'};
for k = 1:numel(profs_all)
    pid = profs_all{k};
    DS5 = Load_Empirical_Profile(pid, '5reg');
    Sp5 = Load_Resilience_And_Shock_Spec(DS5);
    assert(isfield(Sp5, 'Coupled_Hysteresis'), sprintf('Missing Spec.Coupled_Hysteresis for %s.', pid));
    assert(~logical(Sp5.Coupled_Hysteresis.Enable_Coupled_Hysteresis_Default), ...
        sprintf('Enable_Coupled_Hysteresis_Default must be false for %s.', pid));
end

twin_roots = {'NZ_Dunedin1972', 'FI_FBC1987'};
for kt = 1:numel(twin_roots)
    pid = twin_roots{kt};
    P0  = Apply_Policy_Regime(Configure_Model_Params(struct('Profile_ID', pid, 'Spatial_Mode', '5reg')), 'SS0');
    Sp  = Load_Resilience_And_Shock_Spec(Load_Empirical_Profile(pid, '5reg'));
    s0  = repmat(double(Sp.Slack.S_SS0_Init_5(:)'), 5, 1);
    w0  = double(P0.Pop_Weights_4(:)');
    St0 = struct('S_Sub_Rx5', s0, 'S_Cmp_Rx5', s0, 'Alp_Act_R', ones(5, 1), ...
                 'w_pop_cur', w0, 'w_pop_base', w0, 'L_skill_cur', ones(1, 5), 'L_skill_base', ones(1, 5));
    R0  = Compute_Coupled_Hysteresis_Step(Sp, P0, St0);
    assert(max(abs(R0.p_up_Eff_Reg - R0.p_up_Base_Reg)) == 0.0 && ...
           max(abs(R0.p_dn_Eff_Reg - R0.p_dn_Base_Reg)) == 0.0 && ...
           max(abs(R0.w_Mult_Reg - 1.0)) == 0.0 && ...
           max(abs(R0.TaxBase_Denominator_Reg - 1.0)) == 0.0, ...
        sprintf('%s SS0 0-ULP hysteresis step identity violated.', pid));

    %% 2. Dixit-Pindyck Deadband Asymmetry & Commercial Tax-Base Amplification
    CH    = Sp.Coupled_Hysteresis;
    s_mid = CH.Abandonment_S14_Threshold + 0.40 * CH.ReEntry_Hysteresis_Deadband;
    S_db  = s0; S_db(1, [1, 4]) = s_mid;
    S_tr  = s0; S_tr(1, [1, 4]) = 0.30 * CH.Abandonment_S14_Threshold;

    St_inc = St0;
    St_inc.S_Sub_Rx5 = S_db;
    St_inc.S_Cmp_Rx5 = S_db;
    St_inc.Mun_Debt_Surch_Ebar_Row = [0.02, 0, 0, 0, 0];

    St_rec = St_inc;
    St_rec.S_Trough_Sub_Rx5 = S_tr;
    St_rec.S_Trough_Cmp_Rx5 = S_tr;
    St_rec.omega_hist_row   = R0.omega_Firm_Base_Reg .* [0.25, 1, 1, 1, 1];

    R_inc = Compute_Coupled_Hysteresis_Step(Sp, P0, St_inc);
    R_rec = Compute_Coupled_Hysteresis_Step(Sp, P0, St_rec);
    Flr   = Build_Hysteresis_Stabilization_Floor(P0, Sp, 'Integrated_Stewardship_Floor');
    R_flr = Compute_Coupled_Hysteresis_Step(Sp, P0, St_rec, Flr);

    assert(R_rec.omega_Firm_Eff_Reg(1) < R_inc.omega_Firm_Eff_Reg(1), ...
        sprintf('%s Dixit-Pindyck deadband hysteresis asymmetry failed.', pid));
    assert(R_rec.TaxBase_Denominator_Reg(1) < 1.0 && R_rec.Ebar_Eff_Reg(1) > R_inc.Ebar_Eff_Reg(1), ...
        sprintf('%s commercial tax-base erosion failed to amplify household ebar_energy.', pid));
    assert(R_flr.omega_Firm_Eff_Reg(1) >= R0.omega_Firm_Base_Reg(1), ...
        sprintf('%s Dual-Use + Ring-4 floor failed to restore survival-basin anchor share.', pid));
end
fprintf('  [PASS] Gate 1-2: Twin YAML schema, SS0 0-ULP identity, Dixit-Pindyck deadband asymmetry & tax-base squeeze verified.\n');

%% 3. NZ Historical Breach Events (Table 43C 0-ULP Invariance + Table 43D 3-Regime Ordering + Temp CSV)
tmp_dir = tempname();
mkdir(tmp_dir);

Out_Base = Eval_Spatial_Bellman_Exception('NZ_Dunedin1972', ...
    struct('Grid_Mode', 'compact', 'Exception_Scope', 'on_breach'));
Out_H2C  = Eval_Spatial_Bellman_Exception('NZ_Dunedin1972', ...
    struct('Grid_Mode', 'compact', 'Exception_Scope', 'on_breach', ...
           'Enable_Coupled_Hysteresis', true, 'Write_CSV_Hysteresis', true, 'OutputDir', tmp_dir));

assert(~isfield(Out_Base, 'Coupled_Hysteresis'), 'Default call must not attach Coupled_Hysteresis.');
assert(isfield(Out_H2C, 'Coupled_Hysteresis'),   'Opt-in call must attach Coupled_Hysteresis.');
assert(max_table_diff_h2c(Out_Base.Table43C, Out_H2C.Table43C) == 0.0, ...
    'Table 43C 0-ULP baseline invariance violated when Enable_Coupled_Hysteresis = true.');

CH_NZ = Out_H2C.Coupled_Hysteresis;
T43D  = CH_NZ.Table43D;
assert(CH_NZ.Max_FP_Residual < 1e-6, sprintf('NZ outer fixed point residual too large (%.3e).', CH_NZ.Max_FP_Residual));
assert(CH_NZ.Max_Markov_RowSum_Err < 1e-13, 'NZ Markov row-sum conservation breached.');
assert(max(abs(T43D.Kronecker_State_Ratio - 1.0)) < 1e-12, '1.0x Kronecker state ratio drift.');
assert(~isempty(CH_NZ.CSV_Path) && exist(CH_NZ.CSV_Path, 'file') == 2, 'Expected Table43D CSV not written.');
delete(CH_NZ.CSV_Path);
rmdir(tmp_dir);

assert_three_regime_ordering_h2c(T43D, 'NZ_Dunedin1972');

%% 4A. Finland Twin End-to-End Coupled Bellman Fixed Point (Eastern/Northern Corridor Deadband Shock)
DS_FI = Load_Empirical_Profile('FI_FBC1987', '5reg');
Sp_FI = Load_Resilience_And_Shock_Spec(DS_FI);
s0_fi = repmat(double(Sp_FI.Slack.S_SS0_Init_5(:)'), 5, 1);

S_nat_pst_fi = s0_fi; S_nat_pst_fi(1, [1, 4]) = [0.51, 0.53]; % Inside FI deadband [0.50, 0.59)
S_nat_trg_fi = s0_fi; S_nat_trg_fi(1, [1, 4]) = [0.26, 0.28]; % Trough < 0.50 triggers scarring
S_loc_pst_fi = s0_fi; S_loc_pst_fi(1, [1, 4]) = [0.36, 0.40]; % Rationed < 0.50 under Arviointimenettely
S_loc_trg_fi = S_nat_trg_fi;

FI_Pkt = struct( ...
    'Event_Index',              1, ...
    'Event_ID',                 'FI_EasternCorridor_Stress', ...
    'Year',                     2026, ...
    'Epicentre_Idx',            1, ...
    'w_Ray_1x7',                [0.20, 0.10, 0.05, 0.10, 0.35, 0.05, 0.15], ...
    'S_Sub_Nat_Rx5',            S_nat_pst_fi, ...
    'S_Cmp_Nat_Rx5',            s0_fi, ...
    'S_Trough_Sub_Nat_Rx5',     S_nat_trg_fi, ...
    'S_Trough_Cmp_Nat_Rx5',     s0_fi, ...
    'Alp_Nat_R',                [0.60; 1.0; 1.0; 1.0; 1.0], ...
    'S_Sub_Loc_Rx5',            S_loc_pst_fi, ...
    'S_Cmp_Loc_Rx5',            s0_fi, ...
    'S_Trough_Sub_Loc_Rx5',     S_loc_trg_fi, ...
    'S_Trough_Cmp_Loc_Rx5',     s0_fi, ...
    'Alp_Loc_R',                [0.60; 1.0; 1.0; 1.0; 1.0], ...
    'Cum_Rates_StandAlone_Row', [4.20, 0.80, 0.50, 0.20, 0.10]);

CH_FI = Solve_Spatial_Hysteresis_FixedPoint('FI_FBC1987', [], ...
    struct('Grid_Mode', 'compact', 'Custom_Shock_State', FI_Pkt));
assert(CH_FI.Max_FP_Residual < 1e-6 && CH_FI.Max_Markov_RowSum_Err < 1e-13, ...
    'FI_FBC1987 coupled Bellman fixed-point convergence/Markov check failed.');
assert_three_regime_ordering_h2c(CH_FI.Table43D, 'FI_FBC1987');
% Verify deadband hysteresis inside FI Crown_Backstop_Only (row 2 < base share, row 3 >= base share):
assert(CH_FI.Table43D.Epicentre_Firm_HighShare_FP(2) < CH_FI.Table43D.Epicentre_Firm_HighShare_Base(2), ...
    'FI Crown_Backstop_Only inside deadband must retain sunk-cost hysteresis below baseline firm share.');

%% 4B. Joint Horizon-2 Mode (H2-A Absorbing z_haz + H2-B Rates Cap + H2-C Hysteresis Simultaneously)
Out_Joint = Eval_Spatial_Bellman_Exception('NZ_Dunedin1972', ...
    struct('Grid_Mode', 'compact', 'Event_Indices', 5, ...
           'Enable_Insurance_Retreat_Overlay', true, ...
           'Enable_Coupled_Hysteresis', true));
CH_J = Out_Joint.Coupled_Hysteresis;
TJ   = CH_J.Table43D;
assert(CH_J.Max_FP_Residual < 1e-6, sprintf('Joint H2-A+B+C fixed-point residual too large (%.3e).', CH_J.Max_FP_Residual));
assert(max(abs(TJ.Kronecker_State_Ratio - 2.0)) < 1e-12, 'Joint H2-A+B+C must run on 2.0x absorbing z_haz Kronecker grid.');
assert_three_regime_ordering_h2c(TJ, 'NZ_Joint_H2ABC');
SC_Ep = Compute_Statutory_Rates_Cap_Sidecar('NZ_Dunedin1972');
assert(isfield(SC_Ep, 'Epistemic_Content') && isfield(Out_Joint.Insurance_Retreat_Overlay, 'Epistemic_Content') && ...
       isfield(CH_J, 'Epistemic_Content'), 'Missing Epistemic_Content stamp on Horizon-2 ledger outputs.');
st_s = igw_epistemic_stamp(CH_J);
assert(~isempty(strfind(st_s, 'Epistemic Basis:')) && ~isempty(strfind(st_s, 'E2')), 'igw_epistemic_stamp string format check failed.');
fig_ep = figure('Visible', 'off');
ax_ep  = axes('Parent', fig_ep);
[st_ax, h_ep] = igw_epistemic_stamp(ax_ep, SC_Ep);
assert(strcmp(st_ax, igw_epistemic_stamp(SC_Ep)) && ~isempty(h_ep), 'igw_epistemic_stamp axis caption check failed.');
close(fig_ep);

%% 5. Pan-Horizon-2 Zero-Magic-Number Literal Audit & Contract Hygiene Check
h2_modules = { ...
    fullfile(root_dir, 'src', 'ledgers', 'Compute_Statutory_Rates_Cap_Sidecar.m'), ...
    fullfile(root_dir, 'src', 'ledgers', 'ReturnFn_SpatialHH_HazardRetreat.m'), ...
    fullfile(root_dir, 'src', 'ledgers', 'Compute_Insurance_Retreat_Spec_And_Markov.m'), ...
    fullfile(root_dir, 'src', 'ledgers', 'Eval_Insurance_Retreat_Bellman_Overlay.m'), ...
    fullfile(root_dir, 'src', 'ledgers', 'Build_Hysteresis_Stabilization_Floor.m'), ...
    fullfile(root_dir, 'src', 'ledgers', 'Compute_Coupled_Hysteresis_Step.m'), ...
    fullfile(root_dir, 'src', 'ledgers', 'Solve_Spatial_Hysteresis_FixedPoint.m')};

for km = 1:numel(h2_modules)
    mpath = h2_modules{km};
    [~, fn_s, ext_s] = fileparts(mpath);
    bad_lits = audit_unapproved_literals_h2(mpath);
    assert(isempty(bad_lits), ...
        sprintf('Unapproved numeric literals in %s%s: %s', fn_s, ext_s, strjoin(bad_lits, ', ')));

    raw_code = regexprep(fileread(mpath), '%[^\r\n]*', ' ');
    bad_guard = regexp(raw_code, 'isstruct\s*\(\s*(Params|Opts|vfoptions|vfo_clean|Haz_Opts|S)\s*\)', 'match');
    assert(isempty(bad_guard), ...
        sprintf('Redundant contract isstruct guard in %s%s: %s', fn_s, ext_s, strjoin(bad_guard, ', ')));
end
fprintf('  [PASS] Gate 5: Zero magic numbers & zero redundant contract isstruct guards across all 7 Horizon-2 modules.\n');
fprintf('=== ALL WAVE H2-C TESTS PASSED ===\n');
end

function assert_three_regime_ordering_h2c(T43D, tag_str)
evts = unique(T43D.Event_ID, 'stable');
for ke = 1:numel(evts)
    Te = T43D(strcmp(T43D.Event_ID, evts{ke}), :);
    assert(Te.Epicentre_Firm_HighShare_FP(1) < Te.Epicentre_Firm_HighShare_FP(2) && ...
           Te.Epicentre_Firm_HighShare_FP(2) < Te.Epicentre_Firm_HighShare_FP(3), ...
        sprintf('[%s | %s] Firm survival ordering violated.', tag_str, evts{ke}));
    assert(Te.Epicentre_Firm_HighShare_FP(3) >= Te.Epicentre_Firm_HighShare_Base(3), ...
        sprintf('[%s | %s] Integrated_Stewardship_Floor must keep anchors inside survival basin.', tag_str, evts{ke}));
    assert(Te.Epicentre_TaxBase_Denom_FP(1) < 1.0 && Te.Epicentre_Ebar_Eff_FP(1) > Te.Epicentre_Ebar_Eff_FP(3), ...
        sprintf('[%s | %s] Tax-base denominator squeeze ordering violated.', tag_str, evts{ke}));
    assert(Te.Epicentre_PopShare_Drift_pp(1) < Te.Epicentre_PopShare_Drift_pp(3) && ...
           Te.Epicentre_SkilledLabor_Drift_Pct(1) < Te.Epicentre_SkilledLabor_Drift_Pct(3), ...
        sprintf('[%s | %s] Demographic/skill hollowing ordering violated.', tag_str, evts{ke}));
    assert(Te.Epicentre_CE_vs_B0_Pct(1) < Te.Epicentre_CE_vs_B0_Pct(2) && ...
           Te.Epicentre_CE_vs_B0_Pct(2) < Te.Epicentre_CE_vs_B0_Pct(3), ...
        sprintf('[%s | %s] Epicentre welfare CE ordering violated.', tag_str, evts{ke}));
    fprintf('  [PASS] Gate 3-4 (%s | %s | %s): omega=[%.3f, %.3f, %.3f], PopDrift=[%+.2f, %+.2f, %+.2f] pp, EpCE=[%.2f%%, %.2f%%, %+.2f%%], Iters=[%d,%d,%d].\n', ...
        tag_str, evts{ke}, Te.Epicentre_Region_ID{1}, ...
        Te.Epicentre_Firm_HighShare_FP(1), Te.Epicentre_Firm_HighShare_FP(2), Te.Epicentre_Firm_HighShare_FP(3), ...
        Te.Epicentre_PopShare_Drift_pp(1), Te.Epicentre_PopShare_Drift_pp(2), Te.Epicentre_PopShare_Drift_pp(3), ...
        Te.Epicentre_CE_vs_B0_Pct(1), Te.Epicentre_CE_vs_B0_Pct(2), Te.Epicentre_CE_vs_B0_Pct(3), ...
        Te.Outer_FP_Iterations(1), Te.Outer_FP_Iterations(2), Te.Outer_FP_Iterations(3));
end
end

function dmax = max_table_diff_h2c(T1, T2)
dmax = 0.0;
vn = T1.Properties.VariableNames;
assert(isequal(vn, T2.Properties.VariableNames), 'Table column mismatch.');
for k = 1:numel(vn)
    c1 = T1.(vn{k});
    c2 = T2.(vn{k});
    if isnumeric(c1)
        dmax = max(dmax, max(abs(double(c1(:)) - double(c2(:)))));
    elseif iscell(c1)
        assert(isequal(c1, c2), sprintf('Cell column %s mismatch.', vn{k}));
    end
end
end

function bad = audit_unapproved_literals_h2(mfile_path)
raw_txt   = fileread(mfile_path);
clean_src = regexprep(raw_txt, '((?<=[A-Za-z0-9_)\]}])'')|(''(''''|[^''\r\n])*'')|(%[^\r\n]*)', ' ');
num_toks  = regexp(clean_src, '(?<![A-Za-z0-9_])([0-9]+(\.[0-9]*)?|\.[0-9]+)([eE][+-]?[0-9]+)?', 'match');
approved  = [0, 1, 2, 3, 4, 5, 6, 7, 10, 100, 1e-6, 1e-9, 1e-11, 1e-12, 1e-13, 1e-14, 1e-15];
if isempty(num_toks)
    bad = {};
    return;
end
vals  = str2double(num_toks(:));
is_ok = any(abs(vals - approved) <= 1e-20, 2);
bad   = unique(num_toks(~is_ok), 'stable');
end
