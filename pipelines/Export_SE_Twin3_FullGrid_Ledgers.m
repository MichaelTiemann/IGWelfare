function Report = Export_SE_Twin3_FullGrid_Ledgers(Opts)
%% FULL-GRID (dt = 3, n_z_pts = 7, J = 27) SWEDEN TWIN #3 & THREE-TWIN TABLE EXPORTER
% File: pipelines/Export_SE_Twin3_FullGrid_Ledgers.m
% Exports canonical full-grid SE_SCB1987 & Three-Twin CSV artifacts into output/SE_SCB1987/
% and refreshes output/html_explorer_payload.json for scripts/sync_html_explorers.py.
% Leaves tests/output/ golden-master fixtures strictly untouched.

if nargin < 1 || isempty(Opts)
    Opts = struct();
end

Ensure_Workbench_Initialized();
enable_vfi_cpu_accel();
Backend   = Resolve_Compute_Backend();
igw_root  = getappdata(0, 'IGW_ROOT_DIR');
out_se    = Resolve_IGW_OutputDir('', 'SE_SCB1987');
hyst_mode = 'full';
if isfield(Opts, 'Hysteresis_Grid_Mode') && ~isempty(Opts.Hysteresis_Grid_Mode)
    hyst_mode = char(Opts.Hysteresis_Grid_Mode);
end

t_all = tic;
fprintf('=== [SE Twin #3 Full-Grid Export] Backend=%s | Output=%s | Hysteresis=%s ===\n', ...
    Backend.Mode, out_se, hyst_mode);
Backend.FlushConsole();

%% Stage 1: Full-Grid (dt=3, n_z_pts=7, J=27) Frozen-19 5D Bellman Out-of-Sample Validation (Tables 48 & 48B)
t1 = tic;
OOS_SE = Compute_Sweden_OutOfSample_Validation(struct( ...
    'dt', 3, 'n_z_pts', 7, 'Force_Recompute', true, 'Use_Cache', true, ...
    'Write_CSV', true, 'OutputDir', out_se));
fprintf('  [Stage 1 | %.1fs] Tables 48 & 48B exported (dt=3, nz=7: dIGE=%.2f%%, dVar=%.2f%%, Edu=%.2f%% GDP).\n', ...
    toc(t1), OOS_SE.Delta_IGE_Pct, OOS_SE.Delta_VarLogSkill_Pct, OOS_SE.Public_Edu_PctGDP);
Backend.FlushConsole();

%% Stage 2: Educator Intensity (Table 26), Progressive PAYE (Tables 37-38), Local Rates & Regional Retention
t2 = tic;
P_SE4  = Configure_Model_Params(struct('Profile_ID', 'SE_SCB1987', 'Spatial_Mode', '4reg', 'dt', 3, 'n_z_pts', 7), 3, 7);
T_Edu  = Compute_Teacher_Wage_Intensity_Ledger('SE_SCB1987', true, out_se);
PAYE   = Compute_Progressive_PAYE_Equivalence_Ledger(P_SE4, [], struct('Write_CSV', true, 'OutputDir', out_se));
LR_Out = Compute_Local_Rates_And_Infra_Dividend_Ledger(P_SE4, struct('Write_CSV', true, 'OutputDir', out_se));
Ret_SE = Compute_Regional_Retention_Counterfactual_Ledger('SE_SCB1987', struct('Write_CSV', true, 'OutputDir', out_se));
fprintf('  [Stage 2 | %.1fs] Table 26, Tables 37-38 (PAYE), LocalRates, & Regional Retention exported.\n', toc(t2));
Backend.FlushConsole();

%% Stage 3: Historical Shocks (Table 43), Spatial Mirage, 76-Indicator Wellbeing (Table 44), & 4-Sector SFC (Table 46)
t3 = tic;
HV_SE  = Compute_Historical_Shock_Validation_Ledger('SE_SCB1987', struct( ...
    'Spatial_Mode', '5reg', 'Write_CSV', true, 'OutputDir', out_se));
SL_SE  = Compute_Spatial_Slack_And_Mirage_Ledger('SE_SCB1987', struct( ...
    'Spatial_Mode', '5reg', 'Enable_Live_Exergy_Chokepoint', true, 'Write_CSV', true, 'OutputDir', out_se));
WB_SE  = Compute_Wellbeing_Projection_Ledger('SE_SCB1987', [], 'SS2_Canonical', struct( ...
    'Write_CSV', true, 'OutputDir', out_se));

SFC_SE = Compute_4Sector_FlowOfFunds_Ledger('SE_SCB1987', struct( ...
    'Spatial_Mode', '5reg', 'Write_CSV', true, 'OutputDir', out_se));
fprintf('  [Stage 3 | %.1fs] Table 43, Spatial Mirage, Table 44 Wellbeing, & Table 46 SFC (maxRelErr=%.2e) exported.\n', ...
    toc(t3), max(SFC_SE.Max_Row_Closure_Err, SFC_SE.Max_Col_Closure_Err));
Backend.FlushConsole();

%% Stage 4: Full-Grid 4-Regime Coupled Hysteresis (Table 43D), Mandate Scorecard (Table 47), & Three-Twin Ledger (Table 49)
t4 = tic;
H4_SE = Solve_Spatial_Hysteresis_FixedPoint('SE_SCB1987', struct( ...
    'Grid_Mode', hyst_mode, 'Event_Indices', 5, ...
    'Enable_Insurance_Retreat_Overlay', true, 'Include_PreShock_SS2_Entry', true, ...
    'Write_CSV', true, 'OutputDir', out_se));
FMS_SE = Compute_Fiduciary_Mandate_Scorecard('SE_SCB1987', struct( ...
    'Hysteresis_Grid_Mode', hyst_mode, 'Precomputed_Hysteresis', H4_SE, ...
    'Write_CSV', true, 'OutputDir', out_se));
TT_All = Compute_ThreeTwin_Comparative_Ledger(struct( ...
    'Hysteresis_Grid_Mode', hyst_mode, ...
    'Precomputed_Scorecards', struct('SE_SCB1987', FMS_SE), ...
    'Precomputed_SFC', struct('SE_SCB1987', SFC_SE), ...
    'Write_CSV', true, 'OutputDir', out_se));
fprintf('  [Stage 4 | %.1fs] Full-grid Table 43D, Table 47 Scorecard, & Table 49 Three-Twin Ledger exported.\n', toc(t4));
Backend.FlushConsole();

%% Stage 5: 4-Profile HTML Explorer Payload & 6-Region 5-Phase Sankey Tables 14 & 15
t5 = tic;
payload_json = fullfile(igw_root, 'output', 'html_explorer_payload.json');
Payload = Export_HTML_Explorer_Payload({'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987', 'SE_SCB1987'}, payload_json);
if isfield(Payload.profiles, 'SE_SCB1987') && isfield(Payload.profiles.SE_SCB1987, 'table14_raw')
    t14_struct = Payload.profiles.SE_SCB1987.table14_raw;
    t15_struct = Payload.profiles.SE_SCB1987.table15_raw;
    r_fields   = fieldnames(t14_struct);
    for r_i = 1:numel(r_fields)
        rk = r_fields{r_i};
        f14 = fopen(fullfile(out_se, sprintf('Table14_5Phase_FiscalLedger_6Gate_Decomp_%s.csv', rk)), 'wb');
        fwrite(f14, t14_struct.(rk), 'char');
        fclose(f14);
        f15 = fopen(fullfile(out_se, sprintf('Table15_5Phase_ChildFates_5Stage_Decomp_%s.csv', rk)), 'wb');
        fwrite(f15, t15_struct.(rk), 'char');
        fclose(f15);
    end
end
csv_list = dir(fullfile(out_se, '*.csv'));
fprintf('  [Stage 5 | %.1fs] Exported html_explorer_payload.json & %d CSVs in %s (Total=%.1fs).\n', ...
    toc(t5), numel(csv_list), out_se, toc(t_all));
disp(OOS_SE.Table48(:, {'Moment_ID', 'Model_Untuned_Pred', 'Empirical_Register_Val', 'Inside_95CI'}));
disp(TT_All.Table49(:, {'Profile_ID', 'Currency_ISO', 'Hydro_Export_Dir', 'M1_Epicentre_Firm_OmegaFP', ...
    'M4_Epicentre_Firm_OmegaFP', 'M1_Parcel_Retreat_PctYr', 'M4_Parcel_Retreat_PctYr', ...
    'M1_Shocked_Debt_Yr75_PctGDP', 'M4_Shocked_Debt_Yr75_PctGDP'}));
Backend.FlushConsole();

Report = struct( ...
    'OutputDir',    out_se, ...
    'CSV_Count',    numel(csv_list), ...
    'Elapsed_Sec',  toc(t_all), ...
    'OOS_SE',       OOS_SE, ...
    'Teacher_Edu',  T_Edu, ...
    'PAYE_SE',      PAYE, ...
    'LocalRates',   LR_Out, ...
    'Retention_SE', Ret_SE, ...
    'HistShock_SE', HV_SE, ...
    'SpatialSlack', SL_SE, ...
    'Wellbeing_SE', WB_SE, ...
    'SFC_SE',       SFC_SE, ...
    'Hysteresis_SE',H4_SE, ...
    'Scorecard_SE', FMS_SE, ...
    'ThreeTwin',    TT_All);
end
