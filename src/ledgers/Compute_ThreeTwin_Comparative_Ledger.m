function Out = Compute_ThreeTwin_Comparative_Ledger(Opts)
%% WAVE SE2: THREE-TWIN (NZ x FI x SE) COMPARATIVE INSTITUTIONAL & FIDUCIARY LEDGER (TABLE 49)
% File: src/ledgers/Compute_ThreeTwin_Comparative_Ledger.m
% Pure read-only upstream router consolidating the three canonical 5-region country twins:
%   - NZ_Dunedin1972 : Floating NZD, S2N Cook Strait HVDC, Auckland North-node primate
%   - FI_FBC1987     : Eurozone EUR, N2S Fingrid 400 kV, Helsinki South-node primate
%   - SE_SCB1987     : Floating SEK, N2S Svenska kraftnat Snitt 2, Stockholm South-node primate
%
% Compares each twin across:
%   1. Institutional & Housing Baseline (Currency, Grid Direction, Debt0% GDP, GERD% GDP, tau_a, tau_b, Q_Primate/Q_Rural)
%   2. Quadruple-Entry 4-Sector SFC (Table 46: Private phi_FDI%, Estonian vs Blanket CIT FDI Dividend Savings % GDP0, Closure Error)
%   3. Historical & Chokepoint Shock Cushioning (Table 43 / 43D: Peak Financial-Crisis GDP Hit %, 2026 Chokepoint Fiscal % GDP)
%   4. Mandates M1 vs M4 Across 4+1+E4 Axes (Table 47: Epicentre Firm omega_FP, Parcel Retreat, Yr-75 Shocked Debt % GDP, K01-K15)
%
% Optional Audit Export (when Opts.Write_CSV = true):
%   output/SE_SCB1987/Table49_ThreeTwin_Comparative_Fiduciary_Ledger.csv

if nargin < 1 || isempty(Opts)
    Opts = struct();
end

Ensure_Workbench_Initialized();
write_csv  = get_bool_opt_tt(Opts, 'Write_CSV',            false);
out_dir_in = get_str_opt_tt(Opts,  'OutputDir',            '');
hyst_grid  = get_str_opt_tt(Opts,  'Hysteresis_Grid_Mode', 'compact');

Twin_IDs = {'NZ_Dunedin1972'; 'FI_FBC1987'; 'SE_SCB1987'};
nT       = numel(Twin_IDs);

Country_Col           = cell(nT, 1);
Currency_Col          = cell(nT, 1);
Monetary_Regime_Col   = cell(nT, 1);
Primate_Region_Col    = cell(nT, 1);
Hydro_Dir_Col         = cell(nT, 1);
Debt0_PctGDP_Col      = zeros(nT, 1);
GERD_PctGDP_Col       = zeros(nT, 1);
tau_a_SS0_Pct_Col     = zeros(nT, 1);
tau_b_SS0_Pct_Col     = zeros(nT, 1);
Q_Primate_Ratio_Col   = zeros(nT, 1);
NFA0_PctGDP_Col       = zeros(nT, 1);
Priv_FDI_Share_Pct_Col= zeros(nT, 1);
Estonian_FDIGain_PctG0= zeros(nT, 1);
SFC_MaxClosureErr_Col = zeros(nT, 1);
Hist_WorstGDP_Hit_Col = zeros(nT, 1);
Chk2026_Fiscal_Pct_Col= zeros(nT, 1);
M1_OmegaFP_Col        = zeros(nT, 1);
M4_OmegaFP_Col        = zeros(nT, 1);
M1_Retreat_PctYr_Col  = zeros(nT, 1);
M4_Retreat_PctYr_Col  = zeros(nT, 1);
M1_Debt75_PctGDP_Col  = zeros(nT, 1);
M4_Debt75_PctGDP_Col  = zeros(nT, 1);
M4_FossilCut_Share_Col= zeros(nT, 1);
M4_DomNDC_Pct_Col     = zeros(nT, 1);
M4_E4_Cleared_Col     = zeros(nT, 1);
M4_E4_Total_Col       = zeros(nT, 1);

Scorecards = struct();
SFC_Runs   = struct();

for k = 1:nT
    pid  = Twin_IDs{k};
    DS4  = Load_Empirical_Profile(pid, '4reg');
    DS5  = Load_Empirical_Profile(pid, '5reg');
    Sec  = Load_Sectoral_Exergy_Spec(DS4);
    Hist = Load_Historical_Shock_Events(DS5);
    HV   = Compute_Historical_Shock_Validation_Ledger(pid, struct('Write_CSV', false));
    if isfield(Opts, 'Precomputed_SFC') && isstruct(Opts.Precomputed_SFC) && isfield(Opts.Precomputed_SFC, pid)
        SFC = Opts.Precomputed_SFC.(pid);
    else
        SFC = Compute_4Sector_FlowOfFunds_Ledger(pid, struct('Spatial_Mode', '5reg', 'Write_CSV', false));
    end
    if isfield(Opts, 'Precomputed_Scorecards') && isstruct(Opts.Precomputed_Scorecards) && isfield(Opts.Precomputed_Scorecards, pid)
        FMS = Opts.Precomputed_Scorecards.(pid);
    else
        FMS = Compute_Fiduciary_Mandate_Scorecard(pid, struct( ...
            'Hysteresis_Grid_Mode', hyst_grid, 'Write_CSV', false));
    end

    Scorecards.(pid) = FMS;
    SFC_Runs.(pid)   = SFC;

    c_iso = char(DS4.Monetary.Currency_ISO);
    if strcmp(c_iso, 'EUR')
        mon_reg = 'CurrencyUnion_ECB';
    else
        mon_reg = sprintf('Floating_%s_TaylorOCR', c_iso);
    end

    gdp0 = double(DS4.Monetary.GDP_Base_Billions);
    RT4  = DS4.Reg_Table;
    T47  = FMS.Table47;
    PR   = HV.Counterfactual_PureReplenishment;
    ft3  = double(PR.Model_FullTier3_Fis_Rep_6(:)) + double(PR.Fiscal_Saved_PctGDP_6(:));

    phi_fdi_5    = double(Sec.Tier2_SFC.Foreign_Equity_Share_5(:));
    priv_fdi_pct = 100.0 * mean(phi_fdi_5(1:(2 + 1)));
    fdi_saved_b  = double(SFC.Corporate_Tax_Comparison.Estonian_vs_Blanket_CumFDILeak_Saved_BCurr);

    Country_Col{k}            = char(DS4.Country_Name);
    Currency_Col{k}           = c_iso;
    Monetary_Regime_Col{k}    = mon_reg;
    Primate_Region_Col{k}     = char(DS5.Regions{end});
    Hydro_Dir_Col{k}          = char(DS5.Energy_Grid_Overlay.Primary_Hydro_Export_Direction);
    Debt0_PctGDP_Col(k)       = double(DS4.Fiscal_Baseline.Debt0_PctGDP);
    GERD_PctGDP_Col(k)        = double(DS4.Innovation_Ledger_Baseline.GERD_Base_PctGDP);
    tau_a_SS0_Pct_Col(k)      = 100.0 * double(DS4.Institutions.tau_a);
    tau_b_SS0_Pct_Col(k)      = 100.0 * double(DS4.Institutions.tau_b);
    Q_Primate_Ratio_Col(k)    = double(RT4.Q_base(end)) / max(1e-12, double(RT4.Q_base(1)));
    NFA0_PctGDP_Col(k)        = 100.0 * double(Sec.SOE.NFA_to_GDP_Init);
    Priv_FDI_Share_Pct_Col(k) = priv_fdi_pct;
    Estonian_FDIGain_PctG0(k) = 100.0 * fdi_saved_b / max(1e-12, gdp0);
    SFC_MaxClosureErr_Col(k)  = max(double(SFC.Max_Row_Closure_Err), double(SFC.Max_Col_Closure_Err));
    Hist_WorstGDP_Hit_Col(k)  = min(double(Hist.Empirical_Peak_GDP_Hit_Pct(:)));
    Chk2026_Fiscal_Pct_Col(k) = ft3(end);
    M1_OmegaFP_Col(k)         = double(T47.Axis2_Epicentre_Firm_OmegaFP(1));
    M4_OmegaFP_Col(k)         = double(T47.Axis2_Epicentre_Firm_OmegaFP(2 + 2));
    M1_Retreat_PctYr_Col(k)   = 100.0 * double(T47.Axis3_Parcel_Retreat_Prob_Ann(1));
    M4_Retreat_PctYr_Col(k)   = 100.0 * double(T47.Axis3_Parcel_Retreat_Prob_Ann(2 + 2));
    M1_Debt75_PctGDP_Col(k)   = double(T47.Axis3_Shocked_Debt_Yr75_PctGDP(1));
    M4_Debt75_PctGDP_Col(k)   = double(T47.Axis3_Shocked_Debt_Yr75_PctGDP(2 + 2));
    foss_m1                   = double(T47.Axis4_Terminal_Fossil_Import_PctGDP(1));
    foss_m4                   = double(T47.Axis4_Terminal_Fossil_Import_PctGDP(2 + 2));
    M4_FossilCut_Share_Col(k) = 100.0 * (foss_m1 - foss_m4) / max(1e-12, foss_m1);
    M4_DomNDC_Pct_Col(k)      = double(T47.Axis4_Domestic_NDC_Closure_Pct(2 + 2));
    M4_E4_Cleared_Col(k)      = double(T47.E4_Assembly_Contracts_Cleared(2 + 2));
    M4_E4_Total_Col(k)        = double(T47.E4_Assembly_Contracts_Total(2 + 2));
end

Table49 = table( ...
    Twin_IDs, Country_Col, Currency_Col, Monetary_Regime_Col, Primate_Region_Col, Hydro_Dir_Col, ...
    Debt0_PctGDP_Col, GERD_PctGDP_Col, tau_a_SS0_Pct_Col, tau_b_SS0_Pct_Col, Q_Primate_Ratio_Col, NFA0_PctGDP_Col, ...
    Priv_FDI_Share_Pct_Col, Estonian_FDIGain_PctG0, SFC_MaxClosureErr_Col, ...
    Hist_WorstGDP_Hit_Col, Chk2026_Fiscal_Pct_Col, ...
    M1_OmegaFP_Col, M4_OmegaFP_Col, M1_Retreat_PctYr_Col, M4_Retreat_PctYr_Col, ...
    M1_Debt75_PctGDP_Col, M4_Debt75_PctGDP_Col, M4_FossilCut_Share_Col, M4_DomNDC_Pct_Col, ...
    M4_E4_Cleared_Col, M4_E4_Total_Col, ...
    'VariableNames', { ...
    'Profile_ID', 'Country_Name', 'Currency_ISO', 'Monetary_Regime', 'Primate_Region', 'Hydro_Export_Dir', ...
    'Debt0_PctGDP', 'GERD_Base_PctGDP', 'tau_a_SS0_Pct', 'tau_b_SS0_Pct', 'Q_Primate_To_Rural_SS0', 'NFA0_PctGDP', ...
    'Private_FDI_Equity_Pct', 'Estonian_vs_Blanket_FDISaved_PctGDP0', 'SFC_QuadrupleEntry_MaxRelErr', ...
    'Worst_Historical_PeakGDPHit_Pct', 'Chokepoint_2026_ModelFiscal_PctGDP', ...
    'M1_Epicentre_Firm_OmegaFP', 'M4_Epicentre_Firm_OmegaFP', ...
    'M1_Parcel_Retreat_PctYr', 'M4_Parcel_Retreat_PctYr', ...
    'M1_Shocked_Debt_Yr75_PctGDP', 'M4_Shocked_Debt_Yr75_PctGDP', ...
    'M4_Terminal_Fossil_Cut_Pct', 'M4_Domestic_NDC_Closure_Pct', ...
    'M4_E4_Contracts_Cleared', 'M4_E4_Contracts_Total'});

csv_path = '';
if write_csv
    out_dir  = Resolve_IGW_OutputDir(out_dir_in, 'SE_SCB1987');
    csv_path = fullfile(out_dir, 'Table49_ThreeTwin_Comparative_Fiduciary_Ledger.csv');
    writetable(Table49, csv_path);
end

ep_badge = '[E1: 3-Country 4-Sector SFC] + [E2: Frozen-19 5D Bellman Twins NZ x FI x SE] + [E3: Chokepoint Rays] + [E4: Assembly Core]';
Out = struct( ...
    'Twin_IDs',          {Twin_IDs}, ...
    'Mechanism_Bench_2', {{'EE_Estonian_RetainedProfit_0Pct', 'DK_Indefrysningslaan_LVT_Deferral'}}, ...
    'Table49',           Table49, ...
    'CSV_Path',          csv_path, ...
    'Scorecards',        Scorecards, ...
    'SFC_Ledgers',       SFC_Runs, ...
    'Epistemic_Content', struct('Band', 'E1+E2+E3+E4', 'Badge_Short', ep_badge));
Out.Epistemic_Stamp = igw_epistemic_stamp(Out);
end

function v = get_bool_opt_tt(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    v = logical(S.(fn));
else
    v = logical(defv);
end
end

function s = get_str_opt_tt(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = defv;
end
end
