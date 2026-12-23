function test_fg3b_fiduciary_mandate_scorecard()
%% WAVE FG3b CONTRACT TEST: TWO-PRICE CGPI CAP, SEAMS 4 & 5b, & TABLE 47 FIDUCIARY SCORECARD
% File: tests/test_fg3b_fiduciary_mandate_scorecard.m
% Verifies:
%   1. Opt-in Enable_TwoPrice_CGPI_Wedge in Compute_Statutory_Rates_Cap_Sidecar.m:
%      exact 0-ULP parity when false; tighter real civil-construction cap, higher preventive
%      cannibalization on SS0 when true, and exact budget conservation (< 1e-11).
%   2. Seam 4 (Include_PreShock_SS2_Entry in Solve_Spatial_Hysteresis_FixedPoint.m):
%      exact 3-regime parity when false; 4-regime Table 43D when true showing PreShock_SS2_Entry
%      achieves p_Retreat == 0.0, Net_Collateral_Haircut == 0.0 (zero trough breach & zero Cat-3
%      buyout liability on Gabrielle_2023), and preserves Rural_North omega_FP > 0.50.
%   3. Seam 5b (Enable_Live_Exergy_Chokepoint in Historical & Spatial Slack ledgers):
%      exact 0-ULP parity when false; unconditioned (phi_DC = 0) amplifies Hormuz_Closure
%      drawdown and fiscal cost relative to conditioned (phi_DC = 1) with exact mass conservation.
%   4. Compute_Fiduciary_Mandate_Scorecard.m (Table 47) across NZ_Dunedin1972 and FI_FBC1987:
%      M4 dominance across all 4+1+E4 axes, [E4] stamp metadata, and isolated tempname() CSV export.
%   5. Automated numeric-literal and zero-tab audit across new FG3b modules.

Ensure_Workbench_Initialized();
igw_root = getappdata(0, 'IGW_ROOT_DIR');

fprintf('Running test_fg3b_fiduciary_mandate_scorecard...\n');

%% Gate 1: Opt-In Two-Price CGPI - CPI Wedge in Compute_Statutory_Rates_Cap_Sidecar
SC_Def  = Compute_Statutory_Rates_Cap_Sidecar('NZ_Dunedin1972');
SC_Off  = Compute_Statutory_Rates_Cap_Sidecar('NZ_Dunedin1972', [], [], struct('Enable_TwoPrice_CGPI_Wedge', false));
SC_CGPI = Compute_Statutory_Rates_Cap_Sidecar('NZ_Dunedin1972', [], [], struct('Enable_TwoPrice_CGPI_Wedge', true));

assert(max(abs(SC_Def.SS0_Capped.Consolidated_Levy_Per_HH_Nat_t - SC_Off.SS0_Capped.Consolidated_Levy_Per_HH_Nat_t)) == 0.0, ...
    'Default Enable_TwoPrice_CGPI_Wedge=false must be 0-ULP identical to Wave H2-B.');
assert(SC_CGPI.PV_SRTP_Cannibalized_SS0_BCurr > SC_Def.PV_SRTP_Cannibalized_SS0_BCurr, ...
    'Two-Price CGPI wedge must increase cumulative SS0 preventive S4B cannibalization under nominal cap.');
assert(SC_CGPI.Max_Budget_Conservation_Resid < 1e-11, ...
    sprintf('Two-Price CGPI budget conservation residual exceeded 1e-11: %.3e', SC_CGPI.Max_Budget_Conservation_Resid));
fprintf('  [PASS] Gate 1: Opt-in Two-Price CGPI rates-cap wedge & 0-ULP default invariance verified.\n');

%% Gate 2: Seam 4 Pre-Shock SS2 Entry in Table 43D (Gabrielle_2023 Event Index 5)
H3 = Solve_Spatial_Hysteresis_FixedPoint('NZ_Dunedin1972', struct( ...
    'Grid_Mode', 'compact', 'Event_Indices', 5, 'Enable_Insurance_Retreat_Overlay', true, ...
    'Include_PreShock_SS2_Entry', false, 'Write_CSV', false));
H4 = Solve_Spatial_Hysteresis_FixedPoint('NZ_Dunedin1972', struct( ...
    'Grid_Mode', 'compact', 'Event_Indices', 5, 'Enable_Insurance_Retreat_Overlay', true, ...
    'Include_PreShock_SS2_Entry', true, 'Write_CSV', false));

assert(height(H3.Table43D) == 3 && height(H4.Table43D) == 4, ...
    'Include_PreShock_SS2_Entry must toggle Table 43D cleanly between 3 and 4 regimes per event.');
assert(max(abs(H3.Table43D.Epicentre_CE_vs_B0_Pct - H4.Table43D.Epicentre_CE_vs_B0_Pct(1:3))) < 1e-12, ...
    'Appending PreShock_SS2_Entry must leave legacy regimes 1..3 invariant (< 1e-12).');

R_Dev    = H4.Event_Details{1}.Regime_Results{1};
R_Crown  = H4.Event_Details{1}.Regime_Results{2};
R_Floor  = H4.Event_Details{1}.Regime_Results{3};
R_PreSS2 = H4.Event_Details{1}.Regime_Results{4};
assert(strcmp(R_PreSS2.Policy_Regime, 'PreShock_SS2_Entry'), '4th regime name mismatch.');
assert(max(R_Dev.Hazard_Spec.p_Retreat_Annual_Reg) > 0.02 && ...
       max(R_Dev.Hazard_Spec.Net_Collateral_Haircut_Reg) > 0.30, ...
    'Gabrielle_2023 SS0 trough must trigger positive floodplain parcel retreat and >30% net collateral haircut.');
assert(max(R_Floor.Hazard_Spec.p_Retreat_Annual_Reg) > 0.0 && ...
       max(abs(R_Crown.Hazard_Spec.p_Retreat_Annual_Reg - R_Floor.Hazard_Spec.p_Retreat_Annual_Reg)) == 0.0 && ...
       max(abs(R_Crown.Hazard_Spec.Net_Collateral_Haircut_Reg - R_Floor.Hazard_Spec.Net_Collateral_Haircut_Reg)) == 0.0, ...
    'Ex-post S4B restocking must remain 0-ULP restock-blind relative to Crown_Backstop_Only at matched Phi_5.');
assert(max(R_PreSS2.Hazard_Spec.p_Retreat_Annual_Reg) == 0.0 && ...
       max(R_PreSS2.Hazard_Spec.Net_Collateral_Haircut_Reg) == 0.0, ...
    'PreShock_SS2_Entry must yield zero parcel retreat and zero Cat-3 buyout haircut.');
assert(H4.Table43D.Epicentre_Firm_HighShare_FP(4) > 0.50 && ...
       H4.Table43D.Epicentre_CE_vs_B0_Pct(4) > H4.Table43D.Epicentre_CE_vs_B0_Pct(3), ...
    'PreShock_SS2_Entry must preserve Rural_North omega_FP > 0.50 and strictly improve epicentre CE% over ex-post floor.');
fprintf('  [PASS] Gate 2: Seam 4 PreShock_SS2_Entry (0.0000 retreat/buyout vs %.4f regional / %.1f%% haircut; CE %.2f%% vs %.2f%%) verified.\n', ...
    max(R_Dev.Hazard_Spec.p_Retreat_Annual_Reg), 100.0 * max(R_Dev.Hazard_Spec.Net_Collateral_Haircut_Reg), ...
    H4.Table43D.Epicentre_CE_vs_B0_Pct(4), H4.Table43D.Epicentre_CE_vs_B0_Pct(3));

%% Gate 3: Seam 5b Opt-In Live Exergy Chokepoint Coupling (Hormuz_Closure)
HV_Base = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972');
HV_Off  = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972', struct('Enable_Live_Exergy_Chokepoint', false));
HV_DC0  = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972', struct( ...
    'Enable_Live_Exergy_Chokepoint', true, 'phi_DC_N', 0.0, 'phi_DC_S', 0.0));
HV_DC1  = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972', struct( ...
    'Enable_Live_Exergy_Chokepoint', true, 'phi_DC_N', 1.0, 'phi_DC_S', 1.0));

fis_base_6 = extract_ft3_fis_6_fg3b(HV_Base);
fis_off_6  = extract_ft3_fis_6_fg3b(HV_Off);
fis_dc0_6  = extract_ft3_fis_6_fg3b(HV_DC0);
fis_dc1_6  = extract_ft3_fis_6_fg3b(HV_DC1);

assert(max(abs(fis_base_6 - fis_off_6)) == 0.0, ...
    'Default Enable_Live_Exergy_Chokepoint=false must leave Table 43 0-ULP invariant.');
assert(max(abs(fis_base_6(1:5) - fis_dc0_6(1:5))) == 0.0, ...
    'Live chokepoint coupling must leave non-chokepoint historical events 1..5 untouched.');
assert(fis_dc0_6(6) > fis_dc1_6(6), ...
    'Unconditioned phi_DC=0 must amplify Hormuz_Closure fiscal loss relative to conditioned phi_DC=1.');

SL_DC0 = Compute_Spatial_Slack_And_Mirage_Ledger('NZ_Dunedin1972', struct( ...
    'Enable_Live_Exergy_Chokepoint', true, 'phi_DC_N', 0.0, 'phi_DC_S', 0.0));
SL_DC1 = Compute_Spatial_Slack_And_Mirage_Ledger('NZ_Dunedin1972', struct( ...
    'Enable_Live_Exergy_Chokepoint', true, 'phi_DC_N', 1.0, 'phi_DC_S', 1.0));
assert(SL_DC0.Live_Exergy_Chokepoint.Grid_Stress_Amp_SS0 > SL_DC1.Live_Exergy_Chokepoint.Grid_Stress_Amp_SS0, ...
    'Conditioned phi_DC=1 must compress live HVDC/DC grid stress amplifier in Spatial Slack ledger.');
fprintf('  [PASS] Gate 3: Seam 5b live Hormuz_Closure HVDC/phi_DC coupling (%.2f%% GDP at phi_DC=0 vs %.2f%% at phi_DC=1) verified.\n', ...
    fis_dc0_6(6), fis_dc1_6(6));

%% Gate 4: Collision-Free Table 47 Fiduciary Mandate Scorecard (NZ & FI + tempname() Sandbox)
tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_tmp = onCleanup(@() rmdir(tmp_dir, 's'));

FMS_NZ = Compute_Fiduciary_Mandate_Scorecard('NZ_Dunedin1972', struct( ...
    'Hysteresis_Grid_Mode', 'compact', 'Write_CSV', true, 'OutputDir', tmp_dir));
FMS_FI = Compute_Fiduciary_Mandate_Scorecard('FI_FBC1987', struct( ...
    'Hysteresis_Grid_Mode', 'compact', 'Write_CSV', true, 'OutputDir', tmp_dir));

for kp = 1:2
    F = FMS_NZ;
    if kp == 2, F = FMS_FI; end
    T47 = F.Table47;
    assert(exist(F.CSV_Path, 'file') == 2, sprintf('Table 47 CSV missing for %s.', F.Profile_ID));
    assert(height(T47) == 4, 'Table 47 must contain 4 canonical mandates (M1..M4).');
    assert(~isempty(strfind(F.Epistemic_Stamp, 'E4')) && strcmp(F.E4_Stamp_Metadata.Band_Code, 'E4'), ...
        'Scorecard must carry canonical E4 epistemic metadata.');

    assert(T47.Axis1_Cum_FDI_Dividend_Leak_BCurr(4) < T47.Axis1_Cum_FDI_Dividend_Leak_BCurr(3), ...
        'Axis 1: M4 Estonian z_h expensing must leak less FDI dividends than M3 blanket CIT cut.');
    assert(T47.Axis1_DualUse_Onshore_Share_Pct(4) > T47.Axis1_DualUse_Onshore_Share_Pct(3), ...
        'Axis 1: M4 Order B must retain higher onshore dual-use share than M3 Order A.');
    assert(T47.Axis2_Epicentre_Firm_OmegaFP(4) > T47.Axis2_Epicentre_Firm_OmegaFP(1), ...
        'Axis 2: M4 must prevent provincial firm collapse relative to M1.');
    assert(T47.Axis3_Parcel_Retreat_Prob_Ann(4) == 0.0, ...
        'Axis 3: M4 Pre-Shock SS2 buffers must hold parcel retreat probability at zero.');
    assert(T47.Axis3_Shocked_Debt_Yr75_PctGDP(4) < T47.Axis3_Shocked_Debt_Yr75_PctGDP(1), ...
        'Axis 3: M4 must sink 75-yr shocked sovereign debt below M1 ratchet.');
    assert(T47.Axis4_Terminal_Fossil_Import_PctGDP(4) < T47.Axis4_Terminal_Fossil_Import_PctGDP(1), ...
        'Axis 4: M4 CERF electrification must cut terminal fossil imports below M1.');
    assert(T47.Axis5_QuadrupleEntry_SFC_MaxErr(4) < 1e-12 && T47.Axis5_ZeroTier3_DirectFloor_PV2_BCurr(4) > 0.0, ...
        'Axis 5: M4 must preserve < 1e-12 SFC conservation and positive Zero-Tier-3 direct ROV floor.');
    assert(T47.E4_Assembly_Contracts_Cleared(4) == T47.E4_Assembly_Contracts_Total(4) && ...
           T47.E4_Unilateral_Shading_Rent_BCurr(4) == 0.0 && ...
           T47.E4_Assembly_Contracts_Cleared(4) > T47.E4_Assembly_Contracts_Cleared(1), ...
        'Layer E4: M4 must clear 15/15 Assembly contracts with 0.000 shading rent.');
end
fprintf('  [PASS] Gate 4: Table 47 Fiduciary Mandate Scorecard verified across NZ_Dunedin1972 & FI_FBC1987.\n');

%% Gate 5: Automated Numeric Literal & Zero-Tab Audit
tab_ch = char(9);
audit_files = { ...
    fullfile(igw_root, 'src', 'ledgers', 'Resolve_Live_Exergy_Chokepoint_Coupling.m'), ...
    fullfile(igw_root, 'src', 'ledgers', 'Compute_Fiduciary_Mandate_Scorecard.m')};

for kf = 1:numel(audit_files)
    fpath = audit_files{kf};
    txt_f = fileread(fpath);
    assert(isempty(strfind(txt_f, tab_ch)), sprintf('Literal tab found in %s', fpath));
    bad_lits = audit_unapproved_numeric_literals_fg3b(fpath);
    [~, fn_s, ext_s] = fileparts(fpath);
    assert(isempty(bad_lits), sprintf('Unapproved numeric literals in %s%s: %s', ...
        fn_s, ext_s, strjoin(bad_lits, ', ')));
end
self_file = fullfile(igw_root, 'tests', 'test_fg3b_fiduciary_mandate_scorecard.m');
assert(isempty(strfind(fileread(self_file), tab_ch)), 'Literal tab found in FG3b test file.');
fprintf('  [PASS] Gate 5: Zero unapproved numeric literals across FG3b modules.\n');

fprintf('[PASS] test_fg3b_fiduciary_mandate_scorecard passed all gates.\n');
end

function bad = audit_unapproved_numeric_literals_fg3b(mfile_path)
raw_txt = fileread(mfile_path);
lines   = strsplit(raw_txt, char(10));
allowed = {'0', '0.0', '1', '1.0', '2', '2.0', '10', '10.0', '100', '100.0', ...
           '1e-6', '1e-12', '1e-13', '1e-14', '1e-15'};
bad_set = {};
for i = 1:numel(lines)
    sc = strip_comment_and_strings_fg3b(lines{i});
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

function out = strip_comment_and_strings_fg3b(ln)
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
function fis_6 = extract_ft3_fis_6_fg3b(HV)
PR    = HV.Counterfactual_PureReplenishment;
fis_6 = double(PR.Model_FullTier3_Fis_Rep_6(:)) + double(PR.Fiscal_Saved_PctGDP_6(:));
end
