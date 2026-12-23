function test_fg4_finland_historical_shocks_and_symmetry()
%% WAVE FG4 CONTRACT TEST: FINNISH HISTORICAL SHOCK SYMMETRY, TRACK B.3 & BELLMAN TABLE 47
% File: tests/test_fg4_finland_historical_shocks_and_symmetry.m
% Verifies:
%   1. Load_Historical_Shock_Events('FI_FBC1987') and sibling inheritance ('FI_Peruskoulu1967'):
%      exact 6-event chronological schema, Helsinki 5-region topology alignment, sequential
%      carryover (< 1e-12), _BCurr <-> _BNZD aliasing, and 2026 S_Pre == S_SS0_Init_5 closure.
%   2. Full Finnish historical & spatial shock pipeline:
%      Compute_Historical_Shock_Validation_Ledger (Table 43), Compute_Spatial_Slack_And_Mirage_Ledger
%      (Tables 43B-43C + live Baltic chokepoint coupling), and 4-regime Solve_Spatial_Hysteresis_FixedPoint
%      (Table 43D with PreShock_SS2_Entry yielding 0.0000 parcel retreat vs >0 on SS0 Flood/Storm).
%   3. Compute_4Sector_FlowOfFunds_Ledger (Table 46 historical reinsurance closure on FI_FBC1987)
%      and Compute_Fiduciary_Mandate_Scorecard (Table 47 upgrading FI_FBC1987 to live
%      'Historical_Bellman_Table43D' mode).
%   4. Document 1D.md Track B.3 closure anchors and zero-tab file hygiene.

Ensure_Workbench_Initialized();
igw_root = getappdata(0, 'IGW_ROOT_DIR');

fprintf('Running test_fg4_finland_historical_shocks_and_symmetry...\n');

%% Gate 1: Finnish Historical Shock YAML Conservation & Sibling Inheritance
Hist_FI   = Load_Historical_Shock_Events('FI_FBC1987');
Hist_FI67 = Load_Historical_Shock_Events('FI_Peruskoulu1967');
DS5_FI    = Load_Empirical_Profile('FI_FBC1987', '5reg');
Spec_FI   = Load_Resilience_And_Shock_Spec(DS5_FI);

assert(Hist_FI.N_Events == 6 && strcmp(Hist_FI.Digest, Hist_FI67.Digest), ...
    'FI_Peruskoulu1967 must inherit FI_FBC1987 historical_shock_events.yaml with matching MD5 digest.');
assert(isequal(Hist_FI.Region_Labels_5(:), DS5_FI.Regions(:)), ...
    'Finnish historical shock Region_Labels_5 must match canonical 5-region Helsinki topology.');
assert(Hist_FI.Max_Carryover_Residual < 1e-12, ...
    sprintf('Finnish sequential slack carryover breached: %.3e', Hist_FI.Max_Carryover_Residual));

s_ss0_fi = double(Spec_FI.Slack.S_SS0_Init_5(:)');
assert(max(abs(Hist_FI.S_Pre_6x5(end, :) - s_ss0_fi)) < 1e-12, ...
    '2026 Baltic_Chokepoint_2026 S_Pre_5 must close onto FI_FBC1987 S_SS0_Init_5 (< 1e-12).');
assert(isequal(Hist_FI.Nominal_GDP_Anchor_BCurr, Hist_FI.Nominal_GDP_Anchor_BNZD) && ...
       isequal(Hist_FI.Empirical_Insurance_Reinsurance_BCurr, Hist_FI.Empirical_Insurance_Reinsurance_BNZD), ...
    '_BCurr <-> _BNZD currency field aliasing mismatch in Load_Historical_Shock_Events.');
fprintf('  [PASS] Gate 1: FI_FBC1987 6-event historical shock YAML conservation & 2026 S_SS0 closure verified.\n');

%% Gate 2: Finnish Table 43, Spatial Mirage (Tables 43B-43C), & Live Baltic Chokepoint Coupling
tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_tmp = onCleanup(@() rmdir(tmp_dir, 's'));

HV_FI = Compute_Historical_Shock_Validation_Ledger('FI_FBC1987', struct( ...
    'Write_CSV', true, 'OutputDir', tmp_dir));
assert(height(HV_FI.Table43) == 6 && exist(HV_FI.CSV_Path, 'file') == 2, ...
    'FI_FBC1987 Table 43 validation ledger or CSV export failed.');

HV_FI_DC0 = Compute_Historical_Shock_Validation_Ledger('FI_FBC1987', struct( ...
    'Enable_Live_Exergy_Chokepoint', true, 'phi_DC_N', 0.0, 'phi_DC_S', 0.0));
HV_FI_DC1 = Compute_Historical_Shock_Validation_Ledger('FI_FBC1987', struct( ...
    'Enable_Live_Exergy_Chokepoint', true, 'phi_DC_N', 1.0, 'phi_DC_S', 1.0));
fis_fi_dc0 = HV_FI_DC0.Counterfactual_PureReplenishment.Model_FullTier3_Fis_Rep_6 + ...
             HV_FI_DC0.Counterfactual_PureReplenishment.Fiscal_Saved_PctGDP_6;
fis_fi_dc1 = HV_FI_DC1.Counterfactual_PureReplenishment.Model_FullTier3_Fis_Rep_6 + ...
             HV_FI_DC1.Counterfactual_PureReplenishment.Fiscal_Saved_PctGDP_6;
assert(fis_fi_dc0(6) > fis_fi_dc1(6), ...
    'Conditioned phi_DC=1 must attenuate FI_FBC1987 Baltic_Chokepoint_2026 fiscal hit vs phi_DC=0.');

SL_FI = Compute_Spatial_Slack_And_Mirage_Ledger('FI_FBC1987', struct('Spatial_Mode', '5reg'));
assert(any(strcmp(SL_FI.Bellman_Envelope_Status_6, 'RECALIBRATE_BELLMAN')), ...
    'FI_FBC1987 Eastern_StormFlood_2023 must trigger RECALIBRATE_BELLMAN spatial exception.');
fprintf('  [PASS] Gate 2: FI_FBC1987 Table 43, Spatial Slack Mirage, and Baltic live exergy coupling verified.\n');

%% Gate 3: Finnish 4-Regime Coupled Hysteresis (Table 43D), Table 46 Reinsurance & Table 47 Bellman Mode
H4_FI = Solve_Spatial_Hysteresis_FixedPoint('FI_FBC1987', struct( ...
    'Grid_Mode', 'compact', 'Event_Indices', [5, 6], ...
    'Enable_Insurance_Retreat_Overlay', true, 'Include_PreShock_SS2_Entry', true, ...
    'Write_CSV', true, 'OutputDir', tmp_dir));
assert(height(H4_FI.Table43D) == 8 && exist(H4_FI.CSV_Path, 'file') == 2, ...
    'FI_FBC1987 4-regime x 2-event Table 43D export mismatch.');

% Event 5 (Eastern_StormFlood_2023): physical flood/storm retreat on SS0 -> 0.0000 on PreShock_SS2_Entry
Ev5_R1 = H4_FI.Event_Details{1}.Regime_Results{1};
Ev5_R4 = H4_FI.Event_Details{1}.Regime_Results{4};
assert(max(Ev5_R1.Hazard_Spec.p_Retreat_Annual_Reg) > 0.0 && ...
       max(Ev5_R4.Hazard_Spec.p_Retreat_Annual_Reg) == 0.0, ...
    'FI_FBC1987 Eastern_StormFlood_2023 must trigger SS0 flood retreat and 0.0000 retreat under PreShock_SS2_Entry.');

% Event 6 (Baltic_Chokepoint_2026): non-physical maritime/energy chokepoint -> 0.0% parcel retreat if mask active, or bounded
SFC_FI = Compute_4Sector_FlowOfFunds_Ledger('FI_FBC1987', struct('Spatial_Mode', '5reg', 'Write_CSV', false));
assert(SFC_FI.Historical_Reinsurance.Has_Historical_Events && ...
       SFC_FI.Historical_Reinsurance.Total_6Event_Offshore_Inflow_BCurr > 0.5, ...
    'FI_FBC1987 Table 46 must resolve positive historical offshore reinsurance inflows.');

FMS_FI = Compute_Fiduciary_Mandate_Scorecard('FI_FBC1987', struct( ...
    'Hysteresis_Grid_Mode', 'compact', 'Write_CSV', false));
assert(strcmp(FMS_FI.Spatial_Detail.Mode, 'Historical_Bellman_Table43D'), ...
    'FI_FBC1987 Fiduciary Mandate Scorecard must now execute live Historical_Bellman_Table43D mode.');
assert(FMS_FI.Table47.Axis3_Parcel_Retreat_Prob_Ann(4) == 0.0 && ...
       FMS_FI.Table47.Axis2_Epicentre_Firm_OmegaFP(4) > FMS_FI.Table47.Axis2_Epicentre_Firm_OmegaFP(1), ...
    'FI_FBC1987 Table 47 M4 dominance failed under Historical_Bellman_Table43D.');
fprintf('  [PASS] Gate 3: FI_FBC1987 4-regime Table 43D, Table 46 reinsurance, and Bellman Table 47 verified.\n');

%% Gate 4: Document 1D Track B.3 Anchors & Zero-Tab Hygiene
tab_ch     = char(9);
fi_yaml    = fullfile(igw_root, 'profiles', 'FI_FBC1987', 'sectors', 'historical_shock_events.yaml');
doc1d_file = fullfile(igw_root, 'Document 1D.md');
self_file  = fullfile(igw_root, 'tests', 'test_fg4_finland_historical_shocks_and_symmetry.m');

for kf = {fi_yaml, doc1d_file, self_file}
    txt_k = fileread(kf{1});
    assert(isempty(strfind(txt_k, tab_ch)), sprintf('Literal tab character detected in %s', kf{1}));
end

txt_1d = fileread(doc1d_file);
assert(~isempty(strfind(txt_1d, 'Shock-Hardening the Two-Key Protocol')) && ...
       ~isempty(strfind(txt_1d, 'docs/FIDUCIARY_GOVERNANCE_AND_ASSEMBLY_CHARTER.md')) && ...
       ~isempty(strfind(txt_1d, 'Table 46')), ...
    'Document 1D.md missing Track B.3 shock-hardened Two-Key & Consolidated Reality anchors.');
fprintf('  [PASS] Gate 4: Document 1D.md Track B.3 closure & zero-tab hygiene verified.\n');

%% Gate 5: HTML5 Explorer Consolidated Reality (View F) & Layer E4 Sync
pm_html_file = fullfile(igw_root, 'docs', 'igwelfare_policy_mirage_explorer.html');
ch_html_file = fullfile(igw_root, 'docs', 'igwelfare_clearinghouse_explorer.html');
pm_txt = fileread(pm_html_file);
ch_txt = fileread(ch_html_file);

assert(isempty(strfind(pm_txt, tab_ch)) && isempty(strfind(ch_txt, tab_ch)), ...
    'Literal tab character detected in synced HTML5 explorers.');
assert(~isempty(strfind(pm_txt, 'data-view="consolidated"')) && ...
       ~isempty(strfind(pm_txt, 'fg4-consolidated-reality-data')) && ...
       ~isempty(strfind(pm_txt, 'M4_OrderB_Integrated_Stewardship')) && ...
       ~isempty(strfind(pm_txt, '[E4: Institutional Governance & Democratic Permission]')), ...
    'Policy Mirage Explorer missing View F Consolidated Reality & Table 47 E4 hooks.');
assert(~isempty(strfind(ch_txt, 'fg4-e4-charter-meta')) && ...
       ~isempty(strfind(ch_txt, 'FIDUCIARY_GOVERNANCE_AND_ASSEMBLY_CHARTER.md')), ...
    'Clearinghouse Explorer missing Layer E4 Fiduciary Charter metadata.');
fprintf('  [PASS] Gate 5: HTML5 Explorer Consolidated Reality (View F) & E4 Charter sync verified.\n');

fprintf('[PASS] test_fg4_finland_historical_shocks_and_symmetry passed all gates.\n');
end
