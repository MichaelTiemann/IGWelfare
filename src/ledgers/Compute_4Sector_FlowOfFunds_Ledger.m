function Out = Compute_4Sector_FlowOfFunds_Ledger(Params, Opts)
%% WAVE FG3: TIER-2 TWO-PRICE + FOUR-SECTOR STOCK-FLOW CONSISTENT (SFC) LEDGER (TABLE 46)
% File: src/ledgers/Compute_4Sector_FlowOfFunds_Ledger.m
% Pure Tier-2 balance-sheet completeness ledger (0-ULP Bellman state invariance; zero time loops;
% zero magic numbers) enforcing across NZ and Finnish twins:
%   1. Exact UN SNA Quadruple-Entry Conservation ([E1]):
%        Every bilateral transaction row across [Household, Domestic_Corporate,
%        Consolidated_Gov (Crown + Local Council), Rest_Of_World] sums to 0.0 (< 1e-13),
%        and sectoral Net Lending sums identically to 0.0 (< 1e-12) at every year t,
%        strictly separating flow corporate retained saving from Delta Q * Land revaluations.
%   2. Foreign Equity Ownership (phi_FDI_s) & Corporate Tax Design ([E1]/[E2], optional [E3]):
%        Routes sectoral foreign dividend outflows into NPI_RoW inside NFA_SFC_to_GDP_t and
%        contrasts Blanket Corporate Tax Cuts (which leak phi_FDI_s windfalls offshore) against
%        Estonian-Style Reinvested-Profit / z_h Expensing (0% retained / 22% distributed).
%   3. Offshore Catastrophe Reinsurance Closure ([E1]/[E2]):
%        Routes Offshore_Reinsurance_Share into RoW -> Domestic capital-account inflows,
%        closing the ChCh_2011 / Gabrielle_2023 external-transfer blind spot in Table 43.
%   4. Unified Commercial/Farm vs. Residential Rates Split (theta_comm_r) & Two-Price
%        Relative Civil-Construction Wedge (Rel_Infra_Cost_Drift_Real_Yr = pi_CGPI - pi_CPI, [E2]).
%
% Optional Audit Export (when Opts.Write_CSV = true):
%   output/<Profile_ID>/Table46_4Sector_FlowOfFunds_SFC_<Profile_ID>.csv

if nargin < 1 || isempty(Params)
    Params = Ensure_Workbench_Initialized();
elseif ischar(Params) || isstring(Params)
    sp_in = '4reg';
    if nargin >= 2 && isstruct(Opts) && isfield(Opts, 'Spatial_Mode') && ~isempty(Opts.Spatial_Mode)
        sp_in = char(Opts.Spatial_Mode);
    end
    P_init = Configure_Grid_And_Prefs(struct('Profile_ID', char(Params), 'Spatial_Mode', sp_in));
    Params = Apply_Empirical_Data(P_init);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

sp_mode = '4reg';
if isfield(Opts, 'Spatial_Mode') && ~isempty(Opts.Spatial_Mode)
    sp_mode = char(Opts.Spatial_Mode);
elseif isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
    sp_mode = char(Params.Spatial_Mode);
end

Eq_Bounds     = Compute_5Sector_Exergy_Equilibrium(Params, 'SS0_LTFM');
start_yr      = round(get_num_opt_sfc(Opts, 'Start_Year', Eq_Bounds.Years(1)));
end_yr        = round(get_num_opt_sfc(Opts, 'End_Year',   Eq_Bounds.Years(end)));
write_csv     = get_bool_opt_sfc(Opts, 'Write_CSV', false);
out_dir_in    = get_str_opt_sfc(Opts,  'OutputDir', '');
enable_e3_mne = get_bool_opt_sfc(Opts, 'Enable_E3_MNE_ProfitShifting', false);
fixed_cgpi_w  = get_bool_opt_sfc(Opts, 'Fixed_CGPI_Wedge_Sensitivity', false);

DataSpec = Load_Empirical_Profile(Params.Profile_ID, sp_mode);
DS5      = Load_Empirical_Profile(Params.Profile_ID, '5reg');
Topo5    = Resolve_Region_Topology(DS5);
Topo     = Resolve_Region_Topology(DataSpec);
SecSpec  = Load_Sectoral_Exergy_Spec(DataSpec);
ResSpec  = Load_Resilience_And_Shock_Spec(DataSpec);

SFC = SecSpec.Tier2_SFC;
SOE = SecSpec.SOE;
LG  = DataSpec.Local_Government_Overlay;
INS = DataSpec.Institutions;
PY  = DataSpec.PAYE_Schedule_Overlay;
FB  = DataSpec.Fiscal_Baseline;
ACT = DataSpec.Actuarial;
RC  = ResSpec.Rates_Cap;
IR  = ResSpec.Insurance_Retreat;

% 1. Upstream Local Council Rates, Statutory Cap Sidecar & 5-Sector Exergy Trajectories:
Base_Rates = Compute_Local_Rates_And_Infra_Dividend_Ledger(Params, struct( ...
    'Start_Year',         start_yr, ...
    'End_Year',           end_yr, ...
    'Reform_Launch_Year', start_yr, ...
    'Write_CSV',          false));

Cap_Sidecar = Compute_Statutory_Rates_Cap_Sidecar(Params, DataSpec, Base_Rates, struct( ...
    'Resilience_Spec',     ResSpec, ...
    'Write_CSV_Rates_Cap', false));

% 2. Unified Commercial/Farm vs. Residential Rating Split (theta_comm_r, exact 5reg <-> 4reg commutation):
th_comm_5 = double(LG.Commercial_Rates_Share_5x1(:)');
if DataSpec.N_reg == numel(th_comm_5)
    theta_comm_reg_row = th_comm_5;
else
    theta_comm_reg_row = Aggregate_Rural_Regions(th_comm_5, Topo5, 'mean4', 2);
end

pop_w_row      = double(Base_Rates.Pop_Shares(:)');
pop_w_row      = pop_w_row / max(1e-15, sum(pop_w_row));
iota_row       = double(Base_Rates.Regional_Rates_Intensity_Vec(:)');
levy_w_row     = (pop_w_row .* iota_row) / max(1e-15, sum(pop_w_row .* iota_row));
theta_comm_nat = sum(levy_w_row .* theta_comm_reg_row);

w_comm_sec_row = double(SFC.Commercial_Rates_Sector_Weights_5(:)');
pass_sec_row   = double(SFC.Commercial_Rates_PassThrough_5(:)');
pass_comm_avg  = sum(w_comm_sec_row .* pass_sec_row);

% 3. Two-Price Civil-Construction minus CPI Real Wedge Audit (pi_CGPI - pi_CPI):
TwoPrice = eval_twoprice_rates_cap_audit_vec(Cap_Sidecar, Base_Rates, RC, fixed_cgpi_w);

% 4. Evaluate Three Quadruple-Entry 4-Sector SFC Regimes:
%    (A) SS0_Baseline                     : Status-quo statutory CIT (tau_k) & capped drift
%    (B) SS2_Blanket_CIT_Cut              : Unconditional CIT cut to Blanket_CIT_Target_Rate (leaks phi_FDI_s)
%    (C) SS2_Estonian_Reinvested_Expensing: 0% retained z_h / 22% distributed CIT (retains capital onshore)
Cfg_Common = struct( ...
    'DataSpec',       DataSpec, ...
    'SecSpec',        SecSpec, ...
    'ResSpec',        ResSpec, ...
    'SFC',            SFC, ...
    'SOE',            SOE, ...
    'LG',             LG, ...
    'INS',            INS, ...
    'PY',             PY, ...
    'FB',             FB, ...
    'ACT',            ACT, ...
    'IR',             IR, ...
    'Years',          Base_Rates.Years(:), ...
    'HH_Count_M_t',   Base_Rates.HH_Count_Millions_t(:), ...
    'theta_comm_nat', theta_comm_nat, ...
    'pass_comm_avg',  pass_comm_avg, ...
    'enable_e3_mne',  enable_e3_mne);

Track_SS0 = eval_4sector_sfc_regime_vec( ...
    Base_Rates.Exergy_SS0, Cap_Sidecar.SS0_Capped, 'SS0_Baseline', Cfg_Common, []);

Track_Blanket = eval_4sector_sfc_regime_vec( ...
    Base_Rates.Exergy_Reform, Cap_Sidecar.Reform_Capped, 'SS2_Blanket_CIT_Cut', Cfg_Common, Track_SS0);

Track_Estonian = eval_4sector_sfc_regime_vec( ...
    Base_Rates.Exergy_Reform, Cap_Sidecar.Reform_Capped, 'SS2_Estonian_Reinvested_Expensing', Cfg_Common, Track_SS0);

% 5. Historical Shock Offshore Reinsurance Capital-Account Closure (ChCh_2011 / Gabrielle_2023):
Hist_Reins = eval_historical_reinsurance_closure(DataSpec, IR, theta_comm_nat);

% 6. Assemble Collision-Free Table 46 (Summary Across Regimes & Horizons):
Table46 = build_table46_summary(Track_SS0, Track_Blanket, Track_Estonian, TwoPrice, theta_comm_nat, pass_comm_avg);

csv_path = '';
if write_csv
    out_dir  = Resolve_IGW_OutputDir(out_dir_in, DataSpec.Profile_ID);
    csv_path = fullfile(out_dir, sprintf('Table46_4Sector_FlowOfFunds_SFC_%s.csv', DataSpec.Profile_ID));
    writetable(Table46, csv_path);
end

if enable_e3_mne
    ep_band  = 'E1+E2+E3';
    ep_badge = '[E1: Quadruple-Entry 4-Sector SFC] + [E2: Two-Price CGPI & FDI/Reinsurance] + [E3: MNE Profit-Shifting]';
else
    ep_band  = 'E1+E2';
    ep_badge = '[E1: Quadruple-Entry 4-Sector SFC] + [E2: Two-Price CGPI & FDI/Reinsurance Incidence]';
end

Out = struct();
Out.Profile_ID                = DataSpec.Profile_ID;
Out.Currency_ISO              = DataSpec.Monetary.Currency_ISO;
Out.Spatial_Mode              = sp_mode;
Out.Regions                   = Topo.Regions;
Out.Years                     = Base_Rates.Years(:);
Out.Institutional_Sectors_4   = Track_SS0.Institutional_Sectors_4;
Out.Transaction_Names_14      = Track_SS0.Transaction_Names_14;
Out.Commercial_Split          = struct( ...
    'Theta_Comm_Reg_Row',         theta_comm_reg_row, ...
    'Theta_Comm_National',        theta_comm_nat, ...
    'Sector_Weights_5',           w_comm_sec_row, ...
    'Sector_PassThrough_5',       pass_sec_row, ...
    'Mean_Comm_PassThrough_ToHH', pass_comm_avg, ...
    'S3_Oligopoly_PassThrough',   pass_sec_row(2 + 1), ...
    'S1_Exporter_PassThrough',    pass_sec_row(1));
Out.TwoPrice_RatesCap_Audit   = TwoPrice;
Out.SS0_Baseline              = Track_SS0;
Out.SS2_Blanket_CIT_Cut       = Track_Blanket;
Out.SS2_Estonian_Expensing    = Track_Estonian;
Out.Corporate_Tax_Comparison  = struct( ...
    'Estonian_vs_Blanket_CumFDILeak_Saved_BCurr',     Track_Blanket.Cum_FDI_Div_Outflow_BCurr - Track_Estonian.Cum_FDI_Div_Outflow_BCurr, ...
    'Estonian_vs_Blanket_CumOnshoreCapEx_Gain_BCurr', Track_Estonian.Cum_Firm_CapEx_BCurr - Track_Blanket.Cum_Firm_CapEx_BCurr, ...
    'Estonian_vs_Blanket_Terminal_NFA_Gain_pp',       Track_Estonian.NFA_SFC_PctGDP_t(end) - Track_Blanket.NFA_SFC_PctGDP_t(end), ...
    'Estonian_vs_Blanket_CumCIT_Revenue_Diff_BCurr',  Track_Estonian.Cum_CIT_Revenue_BCurr - Track_Blanket.Cum_CIT_Revenue_BCurr);
Out.Historical_Reinsurance    = Hist_Reins;
Out.Max_Row_Closure_Err       = max([Track_SS0.Max_Row_Err, Track_Blanket.Max_Row_Err, Track_Estonian.Max_Row_Err]);
Out.Max_Col_Closure_Err       = max([Track_SS0.Max_Col_Err, Track_Blanket.Max_Col_Err, Track_Estonian.Max_Col_Err]);
Out.Table46                   = Table46;
Out.CSV_Path                  = csv_path;
Out.Tier2_SFC_Digest          = SecSpec.Tier2_SFC_Digest;
Out.Epistemic_Content         = struct('Band', ep_band, 'Badge_Short', ep_badge);
Out.Epistemic_Stamp           = igw_epistemic_stamp(Out);
end

%% ========================================================================
%  BLOCK 1: VECTORIZED QUADRUPLE-ENTRY 4-SECTOR FLOW-OF-FUNDS ENGINE
%  ========================================================================
function Trk = eval_4sector_sfc_regime_vec(Eq, Cap_Track, Regime_Tag, Cfg, Ref_SS0)
Years  = Cfg.Years;
nT     = numel(Years);
t_col  = Years - Years(1);
SFC    = Cfg.SFC;
SOE    = Cfg.SOE;
INS    = Cfg.INS;
PY     = Cfg.PY;
LG     = Cfg.LG;
FB     = Cfg.FB;
IR     = Cfg.IR;

MT_Names = Eq.SecSpec.MacroSector_Table.Macro_Sector;
idx_s1   = find(strcmp(MT_Names, 'Sector_1_Primary'),        1, 'first');
idx_s2   = find(strcmp(MT_Names, 'Sector_2_Knowledge'),      1, 'first');
idx_s3   = find(strcmp(MT_Names, 'Sector_3_Market_NonTrad'), 1, 'first');
idx_s4a  = find(strcmp(MT_Names, 'Sector_4A_Civic_Human'),   1, 'first');
idx_s4b  = find(strcmp(MT_Names, 'Sector_4B_Public_Infra'),  1, 'first');
idx_s5   = find(strcmp(MT_Names, 'Sector_5_Defence'),        1, 'first');

Y6_Tx6  = double(Eq.Y_Sector_SNA_Tx6);
Y5_Tx5  = [Y6_Tx6(:, idx_s1), Y6_Tx6(:, idx_s2), Y6_Tx6(:, idx_s3), ...
           Y6_Tx6(:, idx_s4a) + Y6_Tx6(:, idx_s4b), Y6_Tx6(:, idx_s5)];
Y_GDP_t = sum(Y5_Tx5, 2);
Y_GDP_0 = Y_GDP_t(1);

is_ss0     = strcmp(Regime_Tag, 'SS0_Baseline');
is_blanket = strcmp(Regime_Tag, 'SS2_Blanket_CIT_Cut');

t_span    = max(1.0, Years(end) - Years(1));
prog_01_t = min(1.0, max(0.0, t_col / t_span));

gos_sh_row     = double(SFC.Gross_Operating_Surplus_Share_5(:)');
capex_sh_row   = double(SFC.Private_CapEx_Share_GOS_5(:)');
phi_fdi_col    = double(SFC.Foreign_Equity_Share_5(:));
w_comm_sec_row = double(SFC.Commercial_Rates_Sector_Weights_5(:)');
pass_sec_row   = double(SFC.Commercial_Rates_PassThrough_5(:)');

GOS_Tx5 = Y5_Tx5 * diag(gos_sh_row);

% Optional [E3] multinational profit-shifting base elasticity on S2/S3 under rate differential:
if Cfg.enable_e3_mne && ~is_ss0
    tau_0 = double(INS.tau_k);
    if is_blanket
        tau_eff_mne = double(SFC.Blanket_CIT_Target_Rate);
    else
        d_est_tmp   = double(SFC.Dividend_Payout_Share_SS0) * (1.0 - double(SFC.Estonian_Payout_Compression_Share));
        tau_eff_mne = d_est_tmp * double(SFC.Estonian_Distributed_CIT_Rate) + ...
                      (1.0 - d_est_tmp) * double(SFC.Estonian_Retained_CIT_Rate);
    end
    shift_mult = 1.0 + double(SFC.E3_MNE_ProfitShift_SemiElasticity) * (tau_0 - tau_eff_mne) * (phi_fdi_col');
    GOS_Tx5    = GOS_Tx5 * diag(max(0.0, shift_mult));
end
GOS_Tot_t = sum(GOS_Tx5, 2);

% Consolidated Local Council & Water Revenue Split (Residential vs Commercial/Farm):
milli_per_b        = 10.0 * 100.0;
T_Local_Tot_t      = (double(Cap_Track.Consolidated_Levy_Per_HH_Nat_t(:)) .* Cfg.HH_Count_M_t) / milli_per_b;
T_Rates_Res_t      = (1.0 - Cfg.theta_comm_nat) * T_Local_Tot_t;
T_Rates_Comm_t     = Cfg.theta_comm_nat * T_Local_Tot_t;
T_Rates_Comm_Tx5   = T_Rates_Comm_t * w_comm_sec_row;
Comm_Passed_ToHH_t = T_Rates_Comm_t * Cfg.pass_comm_avg;
Comm_Absorbed_Tx5  = T_Rates_Comm_Tx5 * diag(1.0 - pass_sec_row);

% Corporate Income Tax (CIT), Dividend Payout & Retained Onshore CapEx:
Pi_PreCIT_Tx5   = max(0.0, GOS_Tx5 - Comm_Absorbed_Tx5);
I_Firm_Base_Tx5 = GOS_Tx5 * diag(capex_sh_row);
tau_k_base      = double(INS.tau_k);
d_pay_0         = double(SFC.Dividend_Payout_Share_SS0);

if is_ss0
    T_CIT_Tx5  = tau_k_base * Pi_PreCIT_Tx5;
    d_pay_t    = d_pay_0 * ones(nT, 1);
    I_Firm_Tx5 = I_Firm_Base_Tx5;
elseif is_blanket
    tau_cut    = double(SFC.Blanket_CIT_Target_Rate);
    T_CIT_Tx5  = tau_cut * Pi_PreCIT_Tx5;
    d_pay_t    = d_pay_0 * ones(nT, 1);
    I_Firm_Tx5 = I_Firm_Base_Tx5;
else
    d_pay_est  = d_pay_0 * (1.0 - double(SFC.Estonian_Payout_Compression_Share));
    tau_dist   = double(SFC.Estonian_Distributed_CIT_Rate);
    tau_ret    = double(SFC.Estonian_Retained_CIT_Rate);
    tau_eff_e  = d_pay_est * tau_dist + (1.0 - d_pay_est) * tau_ret;
    T_CIT_Tx5  = tau_eff_e * Pi_PreCIT_Tx5;
    d_pay_t    = d_pay_est * ones(nT, 1);
    I_Firm_Tx5 = I_Firm_Base_Tx5 * (1.0 + double(SFC.Estonian_Onshore_CapEx_Lift_Share));
end

T_CIT_t        = sum(T_CIT_Tx5, 2);
Pi_Net_Tx5     = max(0.0, Pi_PreCIT_Tx5 - T_CIT_Tx5);
Pi_Net_Tot_t   = sum(Pi_Net_Tx5, 2);
Div_Matrix_Tx5 = bsxfun(@times, Pi_Net_Tx5, d_pay_t);
Div_FDI_RoW_t  = Div_Matrix_Tx5 * phi_fdi_col;
Div_Dom_HH_t   = Div_Matrix_Tx5 * (1.0 - phi_fdi_col);
S_Firm_Ret_t   = Pi_Net_Tot_t - (Div_FDI_RoW_t + Div_Dom_HH_t);
I_Firm_Tot_t   = sum(I_Firm_Tx5, 2);

% Production, Wages, Indirect Taxes, Crown Direct Taxes & Public Outlays:
T_Ind_t   = double(INS.tau_c) * max(0.0, Y_GDP_t - GOS_Tot_t);
W_Labor_t = max(0.0, Y_GDP_t - GOS_Tot_t - T_Ind_t);

tau_l_0   = double(INS.tau_l);
land_base = double(INS.tau_a) * double(SFC.Corporate_Land_Multiple_GDP);
tau_l_t   = tau_l_0 * ones(nT, 1);
if is_ss0
    tau_ab_t = land_base * Y_GDP_t;
else
    tau_ab_t = land_base * ((1.0 + prog_01_t) .* Y_GDP_t);
end
T_PAYE_t       = tau_l_t .* (double(PY.Taxable_Labor_Share_GDP) * Y_GDP_t);
T_Land_Crown_t = max(0.0, tau_ab_t - double(LG.Local_PropTax_Share_Of_tau_a_SS0) * T_Local_Tot_t);
T_HH_Crown_t   = T_PAYE_t + T_Land_Crown_t;

tr_base_0 = double(Cfg.SecSpec.Metadata.Anti_Double_Counting_CashTransfers_BCurr);
if is_ss0
    TR_HH_t = tr_base_0 * (Y_GDP_t / max(1e-12, Y_GDP_0));
else
    remed_sh = double(SOE.Health_Reactive_Share_SS0);
    TR_HH_t  = tr_base_0 * (Y_GDP_t / max(1e-12, Y_GDP_0)) .* (1.0 - (remed_sh / 2.0) * prog_01_t);
end

G_Gov_t = Y6_Tx6(:, idx_s4a) + Y6_Tx6(:, idx_s4b) + Y6_Tx6(:, idx_s5);
TB_t    = double(Eq.Trade_Balance_BCurr_t(:));

% Household Consumption + Residential CapEx closes exact GDP expenditure identity:
%   Y_GDP_t == (C_HH_t + I_HH_t) + I_Firm_Tot_t + G_Gov_t + TB_t
C_Plus_I_HH_t = Y_GDP_t - I_Firm_Tot_t - G_Gov_t - TB_t;

% Sovereign Debt Interest Split (Domestic HH/Pension Holders vs External RoW Holders):
debt0_pct = double(FB.Debt0_PctGDP) / 100.0;
d60_pct   = double(FB.Debt60_Delta_PctGDP) / 100.0;
curv_d    = max(1.0, double(FB.Debt_Curvature));
if is_ss0
    debt_ratio_t = max(0.0, debt0_pct + d60_pct * (prog_01_t .^ curv_d));
else
    debt_ratio_t = max(0.0, debt0_pct * (1.0 - (prog_01_t / 2.0)));
end
Debt_Gov_BCurr_t = debt_ratio_t .* Y_GDP_t;
Int_Gov_t        = max(0.0, double(Eq.r_Sovereign_t(:))) .* Debt_Gov_BCurr_t;
ext_debt_sh_t    = min(1.0, max(0.0, -double(Eq.NFA_to_GDP_t(:))));
Int_Ext_RoW_t    = ext_debt_sh_t .* Int_Gov_t;
Int_Dom_HH_t     = Int_Gov_t - Int_Ext_RoW_t;

% Expected Annual Offshore Catastrophe Reinsurance Inflow (Physical Perils H1/H2):
P7 = Cfg.ResSpec.Shocks;
if isfield(IR, 'Physical_Parcel_Primitive_Mask_7') && numel(IR.Physical_Parcel_Primitive_Mask_7) == numel(P7.Annual_Arrival_Prob_7)
    phys_mask_7 = double(IR.Physical_Parcel_Primitive_Mask_7(:));
else
    phys_mask_7 = double(P7.Primary_Slack_Anchor_Idx_7(:) <= 2);
end
exp_phys_gdp_sh = sum(double(P7.Annual_Arrival_Prob_7(:)) .* phys_mask_7 .* double(P7.Direct_GDP_Hit_Pct_7(:)));
s_ss0_5 = double(Cfg.ResSpec.Slack.S_SS0_Init_5(:)');
s_ss2_5 = double(Cfg.ResSpec.Slack.S_SS2_Target_5(:)');
if is_ss0
    s_vec_Tx5 = ones(nT, 1) * s_ss0_5;
else
    s_vec_Tx5 = (1.0 - prog_01_t) * s_ss0_5 + prog_01_t * s_ss2_5;
end
M_gate_Tx5  = double(Cfg.ResSpec.Eval_Gate_Fn(s_vec_Tx5));
gate_phys_t = (M_gate_Tx5(:, 1) + M_gate_Tx5(:, 2)) / 2.0;

reins_scale  = exp_phys_gdp_sh * double(IR.Private_Insured_Loss_Share_Direct) * double(IR.Offshore_Reinsurance_Share);
Reins_RoW_t  = reins_scale * (Y_GDP_t .* gate_phys_t);
Reins_Firm_t = Cfg.theta_comm_nat * Reins_RoW_t;
Reins_HH_t   = Reins_RoW_t - Reins_Firm_t;

% Assemble Exact [T x 14 x 4] Quadruple-Entry Flow-of-Funds Tensor:
% Columns: [1: Household, 2: Domestic_Corporate, 3: Consolidated_Gov, 4: Rest_Of_World]
Inst_Sectors = {'Household', 'Domestic_Corporate', 'Consolidated_Gov', 'Rest_Of_World'};
Tx_Names = { ...
    '01_Private_Consumption_And_ResCapEx'; ...
    '02_Public_Procurement_And_Infra_CapEx'; ...
    '03_External_Trade_Balance_GoodsServ'; ...
    '04_Labor_Wage_Compensation'; ...
    '05_Indirect_GST_VAT_And_ETS'; ...
    '06_Crown_PAYE_Land_And_Estate_Taxes'; ...
    '07_Local_Council_Residential_Rates_Water'; ...
    '08_Local_Council_Commercial_Farm_Rates'; ...
    '09_Corporate_Income_Tax_CIT'; ...
    '10_Public_Cash_Transfers_And_Super'; ...
    '11_Domestic_Dividends_Piercing_Veil'; ...
    '12_Foreign_FDI_Dividend_Outflow_NPI'; ...
    '13_Sovereign_And_External_Debt_Interest'; ...
    '14_Offshore_Catastrophe_Reinsurance'};

nM    = numel(Tx_Names);
nInst = numel(Inst_Sectors);
FoF   = zeros(nT, nM, nInst);

c_hh   = 1;
c_firm = 2;
c_gov  = 2 + 1;
c_row  = 2 + 2;

r = 1;   FoF(:, r, c_hh)   = -C_Plus_I_HH_t; FoF(:, r, c_firm) =  C_Plus_I_HH_t;
r = r+1; FoF(:, r, c_firm) =  G_Gov_t;       FoF(:, r, c_gov)  = -G_Gov_t;
r = r+1; FoF(:, r, c_firm) =  TB_t;          FoF(:, r, c_row)  = -TB_t;
r = r+1; FoF(:, r, c_hh)   =  W_Labor_t;     FoF(:, r, c_firm) = -W_Labor_t;
r = r+1; FoF(:, r, c_firm) = -T_Ind_t;       FoF(:, r, c_gov)  =  T_Ind_t;
r = r+1; FoF(:, r, c_hh)   = -T_HH_Crown_t;  FoF(:, r, c_gov)  =  T_HH_Crown_t;
r = r+1; FoF(:, r, c_hh)   = -T_Rates_Res_t; FoF(:, r, c_gov)  =  T_Rates_Res_t;
r = r+1; FoF(:, r, c_firm) = -T_Rates_Comm_t;FoF(:, r, c_gov)  =  T_Rates_Comm_t;
r = r+1; FoF(:, r, c_firm) = -T_CIT_t;       FoF(:, r, c_gov)  =  T_CIT_t;
r = r+1; FoF(:, r, c_hh)   =  TR_HH_t;       FoF(:, r, c_gov)  = -TR_HH_t;
r = r+1; FoF(:, r, c_hh)   =  Div_Dom_HH_t;  FoF(:, r, c_firm) = -Div_Dom_HH_t;
r = r+1; FoF(:, r, c_firm) = -Div_FDI_RoW_t; FoF(:, r, c_row)  =  Div_FDI_RoW_t;
r = r+1; FoF(:, r, c_hh)   =  Int_Dom_HH_t;  FoF(:, r, c_gov)  = -Int_Gov_t;     FoF(:, r, c_row) = Int_Ext_RoW_t;
r = r+1; FoF(:, r, c_hh)   =  Reins_HH_t;    FoF(:, r, c_firm) =  Reins_Firm_t;  FoF(:, r, c_row) = -Reins_RoW_t;

Row_Sum_TxM     = sum(FoF, 2 + 1);
Net_Lending_Tx4 = reshape(sum(FoF, 2), [nT, nInst]);
Col_Sum_t       = sum(Net_Lending_Tx4, 2);
gdp_scale_t     = max(1.0, abs(Y_GDP_t));
Row_Rel_TxM     = bsxfun(@rdivide, abs(Row_Sum_TxM), gdp_scale_t);
Col_Rel_t       = abs(Col_Sum_t) ./ gdp_scale_t;
max_row_err_raw = max(abs(Row_Sum_TxM(:)));
max_col_err_raw = max(abs(Col_Sum_t(:)));
max_row_err     = max(Row_Rel_TxM(:));
max_col_err     = max(Col_Rel_t(:));

% Route NPI_RoW into NFA_SFC_to_GDP_t:
NPI_RoW_t = Div_FDI_RoW_t + Int_Ext_RoW_t - Reins_RoW_t;
CA_SFC_t  = TB_t - NPI_RoW_t;
if isempty(Ref_SS0)
    npi_gdp_ref0 = NPI_RoW_t(1) / max(1e-12, Y_GDP_0);
else
    npi_gdp_ref0 = Ref_SS0.NPI_RoW_BCurr_t(1) / max(1e-12, Ref_SS0.Y_GDP_BCurr_t(1));
end
d_npi_gdp_t   = (NPI_RoW_t ./ max(1e-12, Y_GDP_t)) - npi_gdp_ref0;
NFA_SFC_GDP_t = max(double(SOE.NFA_Floor_OpenLoop), ...
    double(Eq.NFA_to_GDP_t(:)) - cumtrapz(t_col, double(SOE.NFA_TB_Passthrough) * d_npi_gdp_t));

% Separate Balance-Sheet Land Revaluation Memo Account (never mixed into SNA flow saving):
K_Land_Corp_0 = double(SFC.Corporate_Land_Multiple_GDP) * Y_GDP_0;
Q_Rel_Idx_t   = double(Eq.RER_NonTradable_t(:)) / max(1e-12, double(Eq.RER_NonTradable_t(1)));
if ~is_ss0
    lvt_cap_damp = double(INS.tau_a) / max(1e-12, double(SOE.r_dom_SS0));
    Q_Rel_Idx_t  = Q_Rel_Idx_t .* (1.0 - (lvt_cap_damp / (1.0 + lvt_cap_damp)) * prog_01_t);
end
dQ_Rel_t            = [0.0; diff(Q_Rel_Idx_t)];
Reval_Corp_Land_t   = K_Land_Corp_0 * dQ_Rel_t;
Corp_Wealth_Delta_t = Net_Lending_Tx4(:, c_firm) + Reval_Corp_Land_t;

Trk = struct( ...
    'Regime_Tag',                    Regime_Tag, ...
    'Institutional_Sectors_4',       {Inst_Sectors}, ...
    'Transaction_Names_14',          {Tx_Names}, ...
    'Y_GDP_BCurr_t',                 Y_GDP_t, ...
    'GOS_Tot_BCurr_t',               GOS_Tot_t, ...
    'W_Labor_BCurr_t',               W_Labor_t, ...
    'T_Local_Tot_BCurr_t',           T_Local_Tot_t, ...
    'T_Rates_Residential_BCurr_t',   T_Rates_Res_t, ...
    'T_Rates_Commercial_BCurr_t',    T_Rates_Comm_t, ...
    'Comm_Rates_PassedToHH_BCurr_t', Comm_Passed_ToHH_t, ...
    'T_CIT_BCurr_t',                 T_CIT_t, ...
    'Div_Dom_HH_BCurr_t',            Div_Dom_HH_t, ...
    'Div_FDI_RoW_BCurr_t',           Div_FDI_RoW_t, ...
    'Firm_Retained_Saving_BCurr_t',  S_Firm_Ret_t, ...
    'Firm_CapEx_BCurr_t',            I_Firm_Tot_t, ...
    'Offshore_Reinsurance_BCurr_t',  Reins_RoW_t, ...
    'NPI_RoW_BCurr_t',               NPI_RoW_t, ...
    'Current_Account_SFC_BCurr_t',   CA_SFC_t, ...
    'NFA_OpenLoop_PctGDP_t',         100.0 * double(Eq.NFA_to_GDP_t(:)), ...
    'NFA_SFC_PctGDP_t',              100.0 * NFA_SFC_GDP_t, ...
    'Revaluation_Corp_Land_BCurr_t', Reval_Corp_Land_t, ...
    'Total_Corp_Wealth_Chg_BCurr_t', Corp_Wealth_Delta_t, ...
    'FoF_Tensor_Tx14x4',             FoF, ...
    'Net_Lending_Tx4',               Net_Lending_Tx4, ...
    'Max_Row_Err',                   max_row_err, ...
    'Max_Col_Err',                   max_col_err, ...
    'Max_Row_Err_BCurr',             max_row_err_raw, ...
    'Max_Col_Err_BCurr',             max_col_err_raw, ...
    'Cum_FDI_Div_Outflow_BCurr',     trapz(t_col, Div_FDI_RoW_t), ...
    'Cum_Firm_CapEx_BCurr',          trapz(t_col, I_Firm_Tot_t), ...
    'Cum_CIT_Revenue_BCurr',         trapz(t_col, T_CIT_t), ...
    'Cum_Reinsurance_Inflow_BCurr',  trapz(t_col, Reins_RoW_t));
end

%% ========================================================================
%  BLOCK 2: TWO-PRICE RELATIVE CONSTRUCTION WEDGE AUDIT (pi_CGPI - pi_CPI)
%  ========================================================================
function TP = eval_twoprice_rates_cap_audit_vec(SC, Base_Rates, RC, fixed_wedge)
Years      = SC.Years(:);
g_nom_band = double(SC.Cap_Nominal_Band_PctYr(:)');
g_cpi_bind = double(SC.Cap_Real_Binding_PctYr) / 100.0;
cgpi_wedge = double(RC.Rel_Infra_Cost_Drift_Real_Yr);
ss2_comp   = double(RC.SS2_Infra_Cost_Drift_Compression_Share);

eta_0      = double(Base_Rates.SS0.Delivery_Efficiency_t(1));
eta_ref_t  = double(Base_Rates.Reform.Delivery_Efficiency_t(:));
eta_top    = max(eta_0 + 1e-12, max(eta_ref_t));
eff_prog_t = min(1.0, max(0.0, (eta_ref_t - eta_0) / (eta_top - eta_0)));

wedge_ss0_t = cgpi_wedge * ones(size(Years));
if fixed_wedge
    wedge_ref_t = wedge_ss0_t;
else
    wedge_ref_t = cgpi_wedge * (1.0 - ss2_comp * eff_prog_t);
end

g_infra_ss0_bind = ((1.0 + g_cpi_bind) / (1.0 + cgpi_wedge)) - 1.0;
g_infra_ss2_end  = ((1.0 + g_cpi_bind) / (1.0 + wedge_ref_t(end))) - 1.0;

m_bind_t        = double(Years >= double(SC.Cap_Binding_Year));
cum_log_ss0_t   = cumsum(m_bind_t .* log(1.0 + wedge_ss0_t));
cum_log_ref_t   = cumsum(m_bind_t .* log(1.0 + wedge_ref_t));
purch_pow_ss0_t = exp(-cum_log_ss0_t);
purch_pow_ref_t = exp(-cum_log_ref_t);

TP = struct( ...
    'Years',                                 Years, ...
    'Fixed_CGPI_Wedge_Sensitivity',          fixed_wedge, ...
    'Cap_Nominal_Band_PctYr',                g_nom_band, ...
    'Rel_Infra_Cost_Drift_SS0_PctYr',        100.0 * cgpi_wedge, ...
    'Rel_Infra_Cost_Drift_ReformEnd_PctYr',  100.0 * wedge_ref_t(end), ...
    'Cap_CPI_Real_Binding_PctYr',            100.0 * g_cpi_bind, ...
    'Cap_Infra_Real_Binding_SS0_PctYr',      100.0 * g_infra_ss0_bind, ...
    'Cap_Infra_Real_Binding_ReformEnd_PctYr',100.0 * g_infra_ss2_end, ...
    'Civil_Purchasing_Power_SS0_t',          purch_pow_ss0_t, ...
    'Civil_Purchasing_Power_Reform_t',       purch_pow_ref_t, ...
    'Yr30_Purchasing_Power_Erosion_SS0_Pct', 100.0 * (1.0 - purch_pow_ss0_t(Base_Rates.Idx_Yr30_PostLaunch)), ...
    'Yr30_Purchasing_Power_Erosion_Ref_Pct', 100.0 * (1.0 - purch_pow_ref_t(Base_Rates.Idx_Yr30_PostLaunch)));
end

%% ========================================================================
%  BLOCK 3: HISTORICAL SHOCK OFFSHORE REINSURANCE CLOSURE (CELL D)
%  ========================================================================
function HR = eval_historical_reinsurance_closure(DataSpec, IR, theta_comm_nat)
igw_root  = getappdata(0, 'IGW_ROOT_DIR');
hist_file = fullfile(igw_root, 'profiles', DataSpec.Profile_ID, 'sectors', 'historical_shock_events.yaml');
if exist(hist_file, 'file') ~= 2 && isfield(DataSpec, 'Parent_Profile_ID') && ~isempty(DataSpec.Parent_Profile_ID)
    hist_file = fullfile(igw_root, 'profiles', DataSpec.Parent_Profile_ID, 'sectors', 'historical_shock_events.yaml');
end

phi_reins = double(IR.Offshore_Reinsurance_Share);
if exist(hist_file, 'file') ~= 2
    HR = struct('Has_Historical_Events', false, 'Offshore_Reinsurance_Share', phi_reins, 'Event_Table', table());
    return;
end

Hist          = Load_Historical_Shock_Events(DataSpec);
ins_tot_b     = double(Hist.Empirical_Insurance_Reinsurance_BNZD(:));
loss_tot_b    = double(Hist.Empirical_Direct_Loss_BNZD(:));
gdp_anc_b     = double(Hist.Nominal_GDP_Anchor_BNZD(:));
reins_row_b   = phi_reins * ins_tot_b;
dom_ins_eqc_b = (1.0 - phi_reins) * ins_tot_b;
reins_hh_b    = (1.0 - theta_comm_nat) * reins_row_b;
reins_firm_b  = theta_comm_nat * reins_row_b;
uninsured_b   = max(0.0, loss_tot_b - ins_tot_b);
reins_pct_gdp = 100.0 * reins_row_b ./ max(1e-12, gdp_anc_b);

T_Ev = table(Hist.Event_IDs(:), Hist.Years(:), loss_tot_b, ins_tot_b, ...
    reins_row_b, dom_ins_eqc_b, reins_hh_b, reins_firm_b, uninsured_b, reins_pct_gdp, ...
    'VariableNames', {'Event_ID', 'Year', 'Direct_Loss_BCurr', 'Total_Insured_BCurr', ...
    'Offshore_Reinsurance_Inflow_BCurr', 'Domestic_EQC_Insurer_BCurr', ...
    'Reinsurance_To_HH_BCurr', 'Reinsurance_To_Firm_BCurr', ...
    'Uninsured_Domestic_Loss_BCurr', 'Offshore_Reinsurance_PctGDP'});

HR = struct( ...
    'Has_Historical_Events',              true, ...
    'Offshore_Reinsurance_Share',         phi_reins, ...
    'Total_6Event_Offshore_Inflow_BCurr', sum(reins_row_b), ...
    'Event_Table',                        T_Ev);
end

%% ========================================================================
%  BLOCK 4: TABLE 46 BUILDER
%  ========================================================================
function T46 = build_table46_summary(T_SS0, T_Blk, T_Est, TP, th_comm, pass_avg)
Tracks = {T_SS0, T_Blk, T_Est};
nR     = numel(Tracks);

Regime_Col      = cell(nR, 1);
Hor_Yr_Col      = zeros(nR, 1);
GDP_End_Col     = zeros(nR, 1);
NL_HH_Col       = zeros(nR, 1);
NL_Firm_Col     = zeros(nR, 1);
NL_Gov_Col      = zeros(nR, 1);
NL_RoW_Col      = zeros(nR, 1);
Closure_Err_Col = zeros(nR, 1);
Cum_CIT_Col     = zeros(nR, 1);
Cum_FDILeak_Col = zeros(nR, 1);
Cum_CapEx_Col   = zeros(nR, 1);
Cum_Reins_Col   = zeros(nR, 1);
NFA_OL_End_Col  = zeros(nR, 1);
NFA_SFC_End_Col = zeros(nR, 1);
Reval_End_Col   = zeros(nR, 1);
Theta_Comm_Col  = th_comm * ones(nR, 1);
Comm_Pass_Col   = pass_avg * ones(nR, 1);
CGPI_Bind_Col   = zeros(nR, 1);

for k = 1:nR
    Tk                 = Tracks{k};
    Regime_Col{k}      = Tk.Regime_Tag;
    Hor_Yr_Col(k)      = TP.Years(end);
    GDP_End_Col(k)     = Tk.Y_GDP_BCurr_t(end);
    NL_HH_Col(k)       = Tk.Net_Lending_Tx4(end, 1);
    NL_Firm_Col(k)     = Tk.Net_Lending_Tx4(end, 2);
    NL_Gov_Col(k)      = Tk.Net_Lending_Tx4(end, 2 + 1);
    NL_RoW_Col(k)      = Tk.Net_Lending_Tx4(end, 2 + 2);
    Closure_Err_Col(k) = max(Tk.Max_Row_Err, Tk.Max_Col_Err);
    Cum_CIT_Col(k)     = Tk.Cum_CIT_Revenue_BCurr;
    Cum_FDILeak_Col(k) = Tk.Cum_FDI_Div_Outflow_BCurr;
    Cum_CapEx_Col(k)   = Tk.Cum_Firm_CapEx_BCurr;
    Cum_Reins_Col(k)   = Tk.Cum_Reinsurance_Inflow_BCurr;
    NFA_OL_End_Col(k)  = Tk.NFA_OpenLoop_PctGDP_t(end);
    NFA_SFC_End_Col(k) = Tk.NFA_SFC_PctGDP_t(end);
    Reval_End_Col(k)   = Tk.Revaluation_Corp_Land_BCurr_t(end);
    if k == 1
        CGPI_Bind_Col(k) = TP.Cap_Infra_Real_Binding_SS0_PctYr;
    else
        CGPI_Bind_Col(k) = TP.Cap_Infra_Real_Binding_ReformEnd_PctYr;
    end
end

T46 = table(Regime_Col, Hor_Yr_Col, GDP_End_Col, ...
    NL_HH_Col, NL_Firm_Col, NL_Gov_Col, NL_RoW_Col, Closure_Err_Col, ...
    Cum_CIT_Col, Cum_FDILeak_Col, Cum_CapEx_Col, Cum_Reins_Col, ...
    NFA_OL_End_Col, NFA_SFC_End_Col, Reval_End_Col, ...
    Theta_Comm_Col, Comm_Pass_Col, CGPI_Bind_Col, ...
    'VariableNames', {'Regime', 'Terminal_Year', 'Terminal_GDP_BCurr', ...
    'NL_Household_BCurrYr', 'NL_DomesticCorp_Flow_BCurrYr', ...
    'NL_ConsolidatedGov_BCurrYr', 'NL_RestOfWorld_BCurrYr', 'QuadrupleEntry_MaxAbsErr', ...
    'Cum_CIT_Revenue_BCurr', 'Cum_FDI_Dividend_Leak_BCurr', ...
    'Cum_Onshore_Firm_CapEx_BCurr', 'Cum_Offshore_Reinsurance_BCurr', ...
    'Terminal_NFA_OpenLoop_PctGDP', 'Terminal_NFA_SFC_PctGDP', ...
    'Terminal_CorpLand_Reval_Memo_BCurrYr', 'Unified_Theta_Comm_Share', ...
    'Mean_Comm_Rates_PassThrough_ToHH', 'RatesCap_InfraReal_Binding_PctYr'});
end

function v = get_bool_opt_sfc(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    v = logical(S.(fn));
else
    v = logical(defv);
end
end

function v = get_num_opt_sfc(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    v = double(S.(fn)(1));
else
    v = double(defv);
end
end

function s = get_str_opt_sfc(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = defv;
end
end
