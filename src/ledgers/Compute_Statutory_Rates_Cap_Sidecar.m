function SC = Compute_Statutory_Rates_Cap_Sidecar(Params, DataSpec, Base_Ledger, Opts)
%% WAVE H2-B: STATUTORY NON-WATER COUNCIL RATES CAP & THREE-WATERS / UTILITY CARVE-OUT SIDECAR
% File: src/ledgers/Compute_Statutory_Rates_Cap_Sidecar.m
% Downstream fiscal/infrastructure sidecar (0-ULP VFI cost; strictly opt-in; zero loops) modeling:
%   1. Statutory non-water general council rates capping (e.g. NZ 2-4%/yr nominal target band
%      transitioning 2027-2029; Finnish post-SOTE Valtionosuus / municipal tax restraint).
%   2. Two-Margin Binding Squeeze whenever acute reactive break-fix (2.75x) and optional
%      regional disaster debt service (SL.OffBalanceSheet_Camouflage) exceed the cap:
%        - Margin 1 (Hidden Water/Utility Fee Carve-Out): Shifts Three-Waters / Vesihuolto
%          funding off ad-valorem property rates onto uncapped fixed/volumetric Water CCO
%          charges, raising regressive Q1 % AHC burden even while headline rates comply.
%        - Margin 2 (Preventive Renewal Cannibalization): Rations steady-state Sector 4B
%          preventive renewal, accruing cumulative physical backlog via cumtrapz, eroding S1
%          toward Eps_Pole_5, and incurring Table 43B's matched-horizon annual operating drag (/yr).
%   3. Exact Accounting & Spatial Conservation:
%        - Preserves exact 2023..2026 calibration anchors (< 1e-13).
%        - Preserves exact 5-region <-> 4-region linear commutation (< 1e-12) when
%          Emergency_Phi5_Mode == 'none', and routes regional post-shock municipal debt
%          service when Emergency_Phi5_Mode is 'Hybrid_SS0' or 'Local_StandAlone'.

if nargin < 1 || isempty(Params)
    Params = Ensure_Workbench_Initialized();
elseif ischar(Params) || isstring(Params)
    P_init = Configure_Grid_And_Prefs(struct('Profile_ID', char(Params), 'Spatial_Mode', '4reg'));
    Params = Apply_Empirical_Data(P_init);
end
if nargin < 4 || isempty(Opts)
    Opts = struct();
end

sp_mode = '4reg';
if isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
    sp_mode = char(Params.Spatial_Mode);
end
if nargin < 2 || isempty(DataSpec)
    DataSpec = Load_Empirical_Profile(Params.Profile_ID, sp_mode);
end
if nargin < 3 || isempty(Base_Ledger)
    o_base = Opts;
    o_base.Enable_Rates_Cap_Sidecar = false;
    o_base.Write_CSV                = false;
    Base_Ledger = Compute_Local_Rates_And_Infra_Dividend_Ledger(Params, o_base);
end

if isfield(Opts, 'Resilience_Spec') && ~isempty(Opts.Resilience_Spec)
    Spec = Opts.Resilience_Spec;
else
    Spec = Load_Resilience_And_Shock_Spec(DataSpec);
end
RC = Spec.Rates_Cap;

write_csv   = get_bool_opt_rc(Opts, 'Write_CSV_Rates_Cap', false);
out_dir_in  = get_str_opt_rc(Opts,  'OutputDir',           '');
emerg_mode  = lower(strtrim(get_str_opt_rc(Opts, 'Emergency_Phi5_Mode', 'none')));
enable_cgpi = get_bool_opt_rc(Opts, 'Enable_TwoPrice_CGPI_Wedge',   false);
fixed_cgpi  = get_bool_opt_rc(Opts, 'Fixed_CGPI_Wedge_Sensitivity', false);

Years      = Base_Ledger.Years(:);
nT         = numel(Years);
idx_2026   = Base_Ledger.Idx_2026;
idx_launch = Base_Ledger.Idx_Launch;
idx_y30    = Base_Ledger.Idx_Yr30_PostLaunch;
idx_y60    = Base_Ledger.Idx_Yr60_PostLaunch;
yr_2026    = Years(idx_2026);
launch_yr  = Base_Ledger.Reform_Launch_Year;

Topo       = Base_Ledger.Topology;
pop_w_row  = Base_Ledger.Pop_Shares(:)';
pop_w_row  = pop_w_row / max(1e-15, sum(pop_w_row));
iota_row   = Base_Ledger.Regional_Rates_Intensity_Vec(:)';
N_reg      = numel(pop_w_row);

cap_trans_yr = round(get_num_opt_rc(Opts, 'Cap_Transition_Start_Year', RC.Cap_Transition_Start_Year));
cap_bind_yr  = round(get_num_opt_rc(Opts, 'Cap_Binding_Year',          RC.Cap_Binding_Year));
w_roll       = max(1.0, round(double(RC.Rolling_Compliance_Window_Yrs)));

g_nom_floor  = get_num_opt_rc(Opts, 'Cap_Nominal_Floor_PctYr',   RC.Cap_Nominal_Floor_PctYr);
g_nom_ceil   = get_num_opt_rc(Opts, 'Cap_Nominal_Ceiling_PctYr', RC.Cap_Nominal_Ceiling_PctYr);
cpi_ref_pct  = get_num_opt_rc(Opts, 'Reference_CPI_Inflation_PctYr', RC.Reference_CPI_Inflation_PctYr);
pos_trans    = get_num_opt_rc(Opts, 'Transition_Band_Position_01',   RC.Transition_Band_Position_01);
pos_bind     = get_num_opt_rc(Opts, 'Binding_Band_Position_01',      RC.Binding_Band_Position_01);

w_wat_s4b    = get_num_opt_rc(Opts, 'Uncapped_Water_Utility_Share_S4B',     RC.Uncapped_Water_Utility_Share_S4B);
alpha_carve  = get_num_opt_rc(Opts, 'CarveOut_Fee_Shift_Share',             RC.CarveOut_Fee_Shift_Share);
max_wat_mult = get_num_opt_rc(Opts, 'Max_Water_CarveOut_Surcharge_Frac',    RC.Max_Water_CarveOut_Surcharge_Frac);
max_cann_sh  = get_num_opt_rc(Opts, 'Max_Preventive_Cannibalization_Share', RC.Max_Preventive_Cannibalization_Share);
w_fix_wat    = get_num_opt_rc(Opts, 'Water_Utility_Fixed_Regressive_Share', RC.Water_Utility_Fixed_Regressive_Share);
s4b_prev_ref = double(RC.S4B_Preventive_Benchmark_PctGDPYr);
eta_backlog  = double(RC.Backlog_Accrual_Per_CumPctGDP_Deferred);
rho_oploss   = double(RC.Matched_Horizon_Annual_OpLoss_Ratio);

% Statutory nominal & CPI-deflated real per-HH annual growth cap trajectory (100% vectorized):
g_nom_trans_pct = g_nom_floor + pos_trans * (g_nom_ceil - g_nom_floor);
g_nom_bind_pct  = g_nom_floor + pos_bind  * (g_nom_ceil - g_nom_floor);
g_real_trans    = ((1.0 + (g_nom_trans_pct / 100.0)) / (1.0 + (cpi_ref_pct / 100.0))) - 1.0;
g_real_bind     = ((1.0 + (g_nom_bind_pct  / 100.0)) / (1.0 + (cpi_ref_pct / 100.0))) - 1.0;

idx_anchor = find(Years == (cap_trans_yr - 1), 1, 'first');
if isempty(idx_anchor)
    idx_anchor = idx_2026;
end

m_active_t = double(Years >= cap_trans_yr);
m_trans_t  = double((Years >= cap_trans_yr) & (Years < cap_bind_yr));
m_bind_t   = double(Years >= cap_bind_yr);

cgpi_drift    = get_num_opt_rc(Opts, 'Rel_Infra_Cost_Drift_Real_Yr',           RC.Rel_Infra_Cost_Drift_Real_Yr);
ss2_cgpi_comp = get_num_opt_rc(Opts, 'SS2_Infra_Cost_Drift_Compression_Share', RC.SS2_Infra_Cost_Drift_Compression_Share);

log_g_cap_t     = m_trans_t * log(1.0 + g_real_trans) + m_bind_t * log(1.0 + g_real_bind);
cum_log_g_cap_t = cumsum(log_g_cap_t) - sum(log_g_cap_t(1:idx_anchor));
cap_growth_mult = exp(max(0.0, m_active_t) .* cum_log_g_cap_t);

if enable_cgpi
    eta_0_rc            = double(Base_Ledger.SS0.Delivery_Efficiency_t(idx_2026));
    eta_ref_rc_t        = double(Base_Ledger.Reform.Delivery_Efficiency_t(:));
    eff_prog_rc_t       = min(1.0, max(0.0, (eta_ref_rc_t - eta_0_rc) / max(1e-12, max(eta_ref_rc_t) - eta_0_rc)));
    wedge_ss0_rc_t      = cgpi_drift * ones(nT, 1);
    wedge_ref_rc_t      = cgpi_drift * (1.0 - (1.0 - double(fixed_cgpi)) * ss2_cgpi_comp * eff_prog_rc_t);
    m_cap_act_t         = m_trans_t + m_bind_t;
    log_g_ss0_rc_t      = log_g_cap_t - m_cap_act_t .* log(1.0 + wedge_ss0_rc_t);
    log_g_ref_rc_t      = log_g_cap_t - m_cap_act_t .* log(1.0 + wedge_ref_rc_t);
    cum_log_ss0_rc_t    = cumsum(log_g_ss0_rc_t) - sum(log_g_ss0_rc_t(1:idx_anchor));
    cum_log_ref_rc_t    = cumsum(log_g_ref_rc_t) - sum(log_g_ref_rc_t(1:idx_anchor));
    cap_growth_mult_ss0 = exp(max(0.0, m_active_t) .* cum_log_ss0_rc_t);
    cap_growth_mult_ref = exp(max(0.0, m_active_t) .* cum_log_ref_rc_t);
else
    cap_growth_mult_ss0 = cap_growth_mult;
    cap_growth_mult_ref = cap_growth_mult;
end

% Optional regional disaster recovery debt-service overlay from SL.OffBalanceSheet_Camouflage:
Emerg_Surch_PctRegGDP_Row = zeros(1, N_reg);
H_rec_yrs                 = 0.0;
if isfield(Opts, 'Emergency_Surcharge_PctRegGDP_Override') && ~isempty(Opts.Emergency_Surcharge_PctRegGDP_Override)
    Emerg_Surch_PctRegGDP_Row = reshape(double(Opts.Emergency_Surcharge_PctRegGDP_Override), [1, N_reg]);
    H_rec_yrs                 = double(Spec.Slack.Local_Emergency_Recovery_Horizon_Yrs);
elseif ~strcmp(emerg_mode, 'none') && ~strcmp(emerg_mode, 'off')
    SL_em     = Compute_Spatial_Slack_And_Mirage_Ledger(Params, struct('Spatial_Mode', sp_mode));
    OB_em     = SL_em.OffBalanceSheet_Camouflage;
    H_rec_yrs = double(OB_em.Recovery_Horizon_Yrs);
    if strcmp(emerg_mode, 'local_standalone') || strcmp(emerg_mode, 'standalone')
        surch_5 = double(OB_em.Cumulative_Rates_Surcharge_StandAlone_PctRegGDPYr_6x5(end, :));
    else
        surch_5 = double(OB_em.Cumulative_Rates_Surcharge_HybridSS0_PctRegGDPYr_6x5(end, :));
    end
    if N_reg == numel(surch_5)
        Emerg_Surch_PctRegGDP_Row = surch_5;
    else
        DS5_em  = Load_Empirical_Profile(Params.Profile_ID, '5reg');
        Topo5_e = Resolve_Region_Topology(DS5_em);
        Emerg_Surch_PctRegGDP_Row = Aggregate_Rural_Regions(surch_5, Topo5_e, 'mean4', 2);
    end
end
m_emerg_window_t = double((Years >= cap_trans_yr) & (Years < (yr_2026 + H_rec_yrs)));

Cfg_RC = struct( ...
    'Years',                     Years, ...
    'nT',                        nT, ...
    'idx_2026',                  idx_2026, ...
    'idx_anchor',                idx_anchor, ...
    'cap_trans_yr',              cap_trans_yr, ...
    'cap_bind_yr',               cap_bind_yr, ...
    'w_roll',                    w_roll, ...
    'm_active_t',                m_active_t, ...
    'cap_growth_mult',           cap_growth_mult, ...
    'HH_Count_M_t',              Base_Ledger.HH_Count_Millions_t(:), ...
    'pop_w_row',                 pop_w_row, ...
    'iota_row',                  iota_row, ...
    'N_reg',                     N_reg, ...
    'Topo',                      Topo, ...
    'w_wat_s4b',                 w_wat_s4b, ...
    'alpha_carve',               alpha_carve, ...
    'max_wat_mult',              max_wat_mult, ...
    'max_cann_sh',               max_cann_sh, ...
    'w_fix_wat',                 w_fix_wat, ...
    's4b_prev_ref',              s4b_prev_ref, ...
    'eta_backlog',               eta_backlog, ...
    'rho_oploss',                rho_oploss, ...
    'Emerg_Surch_PctRegGDP_Row', Emerg_Surch_PctRegGDP_Row, ...
    'm_emerg_window_t',          m_emerg_window_t);

Cfg_RC_SS0                 = Cfg_RC;
Cfg_RC_SS0.cap_growth_mult = cap_growth_mult_ss0;
Cfg_RC_Ref                 = Cfg_RC;
Cfg_RC_Ref.cap_growth_mult = cap_growth_mult_ref;

SS0_Cap    = eval_capped_track_vec(Base_Ledger.SS0,    Base_Ledger.Exergy_SS0,    Spec, Cfg_RC_SS0);
Reform_Cap = eval_capped_track_vec(Base_Ledger.Reform, Base_Ledger.Exergy_Reform, Spec, Cfg_RC_Ref);

% Present Value of Hidden Carve-Out & Preventive Cannibalization Operating Drag (2026..2086):
disc_srtp   = double(DataSpec.Actuarial.Discount_Central);
disc_hurdle = double(DataSpec.Actuarial.Discount_Sensitivity);
m_post      = (Years >= launch_yr);
t_post      = Years(m_post) - launch_yr;
df_srtp     = (1.0 + disc_srtp)   .^ (-t_post);
df_hurdle   = (1.0 + disc_hurdle) .^ (-t_post);

PV_SRTP_WaterCarve_SS0_PerHH_Reg  = trapz(t_post, df_srtp   .* SS0_Cap.Water_CarveOut_Surcharge_Per_HH_Reg_TxN(m_post, :), 1);
PV_Hurd_WaterCarve_SS0_PerHH_Reg  = trapz(t_post, df_hurdle .* SS0_Cap.Water_CarveOut_Surcharge_Per_HH_Reg_TxN(m_post, :), 1);
PV_SRTP_Cannibalized_SS0_BCurr    = trapz(t_post, df_srtp   .* SS0_Cap.Preventive_Cannibalized_Nat_BCurr_t(m_post));
PV_SRTP_AnnualOpLoss_SS0_BCurr    = trapz(t_post, df_srtp   .* SS0_Cap.Annual_Infra_OpLoss_Nat_BCurr_t(m_post));
PV_SRTP_Cannibalized_Reform_BCurr = trapz(t_post, df_srtp   .* Reform_Cap.Preventive_Cannibalized_Nat_BCurr_t(m_post));
PV_SRTP_AnnualOpLoss_Reform_BCurr = trapz(t_post, df_srtp   .* Reform_Cap.Annual_Infra_OpLoss_Nat_BCurr_t(m_post));

Summary_Headers = { ...
    'Year', ...
    'SS0_Uncapped_Rates_Per_HH_Nat_Curr', ...
    'SS0_Headline_Capped_Rates_Per_HH_Nat_Curr', ...
    'SS0_Uncapped_WaterCCO_Per_HH_Nat_Curr', ...
    'SS0_Water_CarveOut_Surcharge_Per_HH_Nat_Curr', ...
    'SS0_Consolidated_Levy_Per_HH_Nat_Curr', ...
    'SS0_Preventive_Cannibalized_BCurrYr', ...
    'SS0_Endogenous_Backlog_Capped_Pct', ...
    'SS0_S1_Effective_Capped', ...
    'SS0_Annual_Infra_OpLoss_BCurrYr', ...
    'SS0_Uncapped_Q1_UAGC_PctAHC_Nat', ...
    'SS0_Capped_Effective_Q1_FixedLevy_PctAHC_Nat', ...
    'Reform_Headline_Capped_Rates_Per_HH_Nat_Curr', ...
    'Reform_Consolidated_Levy_Per_HH_Nat_Curr', ...
    'Reform_Preventive_Cannibalized_BCurrYr', ...
    'Reform_Capped_Effective_Q1_FixedLevy_PctAHC_Nat'};

Summary_Cols = { ...
    Years, ...
    SS0_Cap.Uncapped_Total_Rates_Per_HH_Nat_t, ...
    SS0_Cap.Headline_Capped_General_Per_HH_Nat_t, ...
    SS0_Cap.Uncapped_Water_CCO_Per_HH_Nat_t, ...
    SS0_Cap.Water_CarveOut_Surcharge_Per_HH_Nat_t, ...
    SS0_Cap.Consolidated_Levy_Per_HH_Nat_t, ...
    SS0_Cap.Preventive_Cannibalized_Nat_BCurr_t, ...
    SS0_Cap.Backlog_Capped_Nat_Pct_t, ...
    SS0_Cap.S1_Effective_Capped_Nat_t, ...
    SS0_Cap.Annual_Infra_OpLoss_Nat_BCurr_t, ...
    SS0_Cap.Uncapped_Q1_UAGC_PctAHC_Nat_t, ...
    SS0_Cap.Effective_Q1_FixedLevy_PctAHC_Nat_t, ...
    Reform_Cap.Headline_Capped_General_Per_HH_Nat_t, ...
    Reform_Cap.Consolidated_Levy_Per_HH_Nat_t, ...
    Reform_Cap.Preventive_Cannibalized_Nat_BCurr_t, ...
    Reform_Cap.Effective_Q1_FixedLevy_PctAHC_Nat_t};

Summary_Table = table(Summary_Cols{:}, 'VariableNames', Summary_Headers);

csv_path = '';
if write_csv
    out_dir  = Resolve_IGW_OutputDir(out_dir_in, Base_Ledger.Profile_ID);
    csv_path = fullfile(out_dir, sprintf('LocalRates_Cap_Sidecar_2023_2086_%s.csv', Base_Ledger.Calibration_Anchor));
    writetable(Summary_Table, csv_path);
end

SC = struct( ...
    'Profile_ID',                            Base_Ledger.Profile_ID, ...
    'Calibration_Anchor',                    Base_Ledger.Calibration_Anchor, ...
    'Spatial_Mode',                          sp_mode, ...
    'Emergency_Phi5_Mode',                   emerg_mode, ...
    'Source_Anchor',                         RC.Source_Anchor, ...
    'Cap_Transition_Start_Year',             cap_trans_yr, ...
    'Cap_Binding_Year',                      cap_bind_yr, ...
    'Rolling_Compliance_Window_Yrs',         w_roll, ...
    'Cap_Nominal_Band_PctYr',                [g_nom_floor, g_nom_ceil], ...
    'Cap_Real_Transition_PctYr',             100.0 * g_real_trans, ...
    'Cap_Real_Binding_PctYr',                100.0 * g_real_bind, ...
    'Enable_TwoPrice_CGPI_Wedge',            enable_cgpi, ...
    'Fixed_CGPI_Wedge_Sensitivity',          fixed_cgpi, ...
    'Rel_Infra_Cost_Drift_Real_PctYr',       100.0 * cgpi_drift, ...
    'Uncapped_Water_Utility_Share_S4B',      w_wat_s4b, ...
    'CarveOut_Fee_Shift_Share',              alpha_carve, ...
    'Years',                                 Years, ...
    'Regions',                               {Topo.Regions}, ...
    'Report6_Names',                         {Topo.Report6_Names}, ...
    'SS0_Capped',                            SS0_Cap, ...
    'Reform_Capped',                         Reform_Cap, ...
    'PV_SRTP_WaterCarve_SS0_PerHH_Reg_1xN',  PV_SRTP_WaterCarve_SS0_PerHH_Reg, ...
    'PV_Hurdle_WaterCarve_SS0_PerHH_Reg_1xN',PV_Hurd_WaterCarve_SS0_PerHH_Reg, ...
    'PV_SRTP_WaterCarve_SS0_PerHH_Nat_Curr', sum(pop_w_row .* PV_SRTP_WaterCarve_SS0_PerHH_Reg), ...
    'PV_SRTP_Cannibalized_SS0_BCurr',        PV_SRTP_Cannibalized_SS0_BCurr, ...
    'PV_SRTP_AnnualOpLoss_SS0_BCurr',        PV_SRTP_AnnualOpLoss_SS0_BCurr, ...
    'PV_SRTP_Cannibalized_Reform_BCurr',     PV_SRTP_Cannibalized_Reform_BCurr, ...
    'PV_SRTP_AnnualOpLoss_Reform_BCurr',     PV_SRTP_AnnualOpLoss_Reform_BCurr, ...
    'Yr30_SS0_Headline_Camouflage_PerHH_Nat',SS0_Cap.Consolidated_Levy_Per_HH_Nat_t(idx_y30) - SS0_Cap.Headline_Capped_General_Per_HH_Nat_t(idx_y30), ...
    'Yr30_SS0_Q1_Regressive_Wedge_pp_Nat',   SS0_Cap.Q1_Regressive_Wedge_vs_Uncapped_pp_Nat_t(idx_y30), ...
    'Yr60_SS0_Backlog_Penalty_pp_Nat',       SS0_Cap.Endogenous_Backlog_Penalty_Nat_pp_t(idx_y60), ...
    'Max_Budget_Conservation_Resid',         max(SS0_Cap.Max_Budget_Identity_Resid, Reform_Cap.Max_Budget_Identity_Resid), ...
    'Epistemic_Content',                     struct( ...
        'Primary_Band',         'E1_Solid_With_E2_Behavioral_Split', ...
        'Badge_Short',          '[E1 Statutory Cap & Closure | E2 Calibrated Fee/Renewal Split]', ...
        'E1_Solid_Scope',       'Statutory non-water cap band, utility ring-fence share, dollar budget closure, and rural spatial commutation', ...
        'E2_Sensible_Scope',    'Council fee-shift vs preventive renewal rationing split and backlog accrual elasticity', ...
        'E3_Exploratory_Scope', 'None'), ...
    'Summary_Table',                         Summary_Table, ...
    'CSV_Path',                              csv_path);
end

%% ========================================================================
%  VECTORIZED REGIONAL STATUTORY CAP, WATER CARVE-OUT & RENEWAL RATCHET
%% ========================================================================
function Res = eval_capped_track_vec(Track, Eq, Spec, Cfg)
Years      = Cfg.Years;
nT         = Cfg.nT;
N_reg      = Cfg.N_reg;
idx_anchor = Cfg.idx_anchor;
pop_w_row  = Cfg.pop_w_row;
iota_row   = Cfg.iota_row;
m_act_t    = Cfg.m_active_t;
Y_SNA_t    = Eq.Y_SNA_BCurr_t(:);

hh_per_bcurr_t = (10.0 * 100.0) ./ max(1e-12, Cfg.HH_Count_M_t);
q1_ahc_inc_t   = 100.0 * (Track.UAGC_Per_HH_Nat_t ./ max(1e-12, Track.UAGC_Burden_Q1_PctAHC_Nat_t));

rev_sh_t             = Track.Crown_RevShare_t(:);
s4b_own_net_bcurr_t  = (1.0 - rev_sh_t) .* Track.Local_S4B_Gross_BCurr_t(:);
s4b_prev_own_bcurr_t = (1.0 - rev_sh_t) .* Track.Local_S4B_Preventive_BCurr_t(:);
base_wat_nat_bcurr_t = Cfg.w_wat_s4b * s4b_own_net_bcurr_t;
base_gen_nat_bcurr_t = Track.Local_Rates_Bill_BCurr_t(:) - base_wat_nat_bcurr_t;

Base_Wat_Per_HH_Reg_TxN  = (base_wat_nat_bcurr_t .* hh_per_bcurr_t) * iota_row;
Base_Gen_Per_HH_Reg_TxN  = (base_gen_nat_bcurr_t .* hh_per_bcurr_t) * iota_row;
Prev_Own_Per_HH_Reg_TxN  = (s4b_prev_own_bcurr_t .* hh_per_bcurr_t) * iota_row;
gdp_per_hh_nat_t         = Y_SNA_t .* hh_per_bcurr_t;
Emerg_Per_HH_Reg_TxN     = (Cfg.m_emerg_window_t .* gdp_per_hh_nat_t) * (Cfg.Emerg_Surch_PctRegGDP_Row / 100.0);

Req_Gen_Per_HH_Reg_TxN   = Base_Gen_Per_HH_Reg_TxN + Emerg_Per_HH_Reg_TxN;
Req_Tot_Per_HH_Reg_TxN   = Req_Gen_Per_HH_Reg_TxN  + Base_Wat_Per_HH_Reg_TxN;

Anchor_Gen_Row_1xN       = Req_Gen_Per_HH_Reg_TxN(idx_anchor, :);
Cap_Gen_Ceil_Reg_TxN     = (1.0 - m_act_t) .* Req_Gen_Per_HH_Reg_TxN ...
                         + m_act_t .* (Cfg.cap_growth_mult * Anchor_Gen_Row_1xN);

Capped_Gen_Per_HH_Reg_TxN = min(Req_Gen_Per_HH_Reg_TxN, Cap_Gen_Ceil_Reg_TxN);
Raw_Squeeze_Per_HH_TxN    = max(0.0, Req_Gen_Per_HH_Reg_TxN - Capped_Gen_Per_HH_Reg_TxN);

Max_Wat_Surch_Reg_TxN     = Cfg.max_wat_mult * Base_Wat_Per_HH_Reg_TxN;
Wat_Carve_Per_HH_Reg_TxN  = min(Max_Wat_Surch_Reg_TxN, Cfg.alpha_carve * Raw_Squeeze_Per_HH_TxN);

Rem_After_Wat_Reg_TxN     = max(0.0, Raw_Squeeze_Per_HH_TxN - Wat_Carve_Per_HH_Reg_TxN);
Max_Cann_Per_HH_Reg_TxN   = Cfg.max_cann_sh * Prev_Own_Per_HH_Reg_TxN;
Prev_Cann_Per_HH_Reg_TxN  = min(Max_Cann_Per_HH_Reg_TxN, Rem_After_Wat_Reg_TxN);

Exemp_Breach_Per_HH_TxN   = max(0.0, Rem_After_Wat_Reg_TxN - Prev_Cann_Per_HH_Reg_TxN);

Uncapped_Wat_Per_HH_TxN   = Base_Wat_Per_HH_Reg_TxN   + Wat_Carve_Per_HH_Reg_TxN;
Headline_Gen_Per_HH_TxN   = Capped_Gen_Per_HH_Reg_TxN + Exemp_Breach_Per_HH_TxN;
Consol_Levy_Per_HH_TxN    = Headline_Gen_Per_HH_TxN   + Uncapped_Wat_Per_HH_TxN;

ident_err_mat = abs((Consol_Levy_Per_HH_TxN + Prev_Cann_Per_HH_Reg_TxN) - Req_Tot_Per_HH_Reg_TxN);
max_ident_err = max(ident_err_mat(:));

Headline_Gen_Rep6_Tx6 = Aggregate_Rural_Regions(Headline_Gen_Per_HH_TxN, Cfg.Topo, 'report6', 2);
Headline_Gen_Nat_t    = Headline_Gen_Rep6_Tx6(:, 1);
ann_log_g_nat_t       = [0.0; diff(log(max(1e-12, Headline_Gen_Nat_t)))];
idx_col               = (1:nT)';
cs_log_pad            = [0.0; cumsum(ann_log_g_nat_t)];
win_vec               = min(Cfg.w_roll, double(idx_col));
roll_real_g_pct_t     = 100.0 * (exp((cs_log_pad(idx_col + 1) - cs_log_pad(max(1, idx_col + 1 - round(Cfg.w_roll)))) ./ max(1.0, win_vec)) - 1.0);

Prev_Cann_Rep6_Tx6        = Aggregate_Rural_Regions(Prev_Cann_Per_HH_Reg_TxN, Cfg.Topo, 'report6', 2);
Wat_Carve_Rep6_Tx6        = Aggregate_Rural_Regions(Wat_Carve_Per_HH_Reg_TxN, Cfg.Topo, 'report6', 2);
Uncapped_Wat_Rep6_Tx6     = Aggregate_Rural_Regions(Uncapped_Wat_Per_HH_TxN,  Cfg.Topo, 'report6', 2);
Consol_Levy_Rep6_Tx6      = Aggregate_Rural_Regions(Consol_Levy_Per_HH_TxN,   Cfg.Topo, 'report6', 2);
Req_Tot_Rep6_Tx6          = Aggregate_Rural_Regions(Req_Tot_Per_HH_Reg_TxN,   Cfg.Topo, 'report6', 2);
Exemp_Breach_Rep6_Tx6     = Aggregate_Rural_Regions(Exemp_Breach_Per_HH_TxN,  Cfg.Topo, 'report6', 2);

Prev_Cann_Nat_BCurr_t     = Prev_Cann_Rep6_Tx6(:, 1)    ./ hh_per_bcurr_t;
Wat_Carve_Nat_BCurr_t     = Wat_Carve_Rep6_Tx6(:, 1)    ./ hh_per_bcurr_t;
Exemp_Breach_Nat_BCurr_t  = Exemp_Breach_Rep6_Tx6(:, 1) ./ hh_per_bcurr_t;

Prev_Cann_PctGDP_Reg_TxN  = 100.0 * (Prev_Cann_Per_HH_Reg_TxN ./ max(1e-12, gdp_per_hh_nat_t));
Cum_Def_PctGDP_Reg_TxN    = cumtrapz(Years, Prev_Cann_PctGDP_Reg_TxN, 1);
Backlog_Pen_Reg_pp_TxN    = Cfg.eta_backlog * Cum_Def_PctGDP_Reg_TxN;

eps_s1                    = double(Spec.Slack.Eps_Pole_5(1));
s_ss0_row                 = double(Spec.Slack.S_SS0_Init_5(:)');
bl_max_pct                = 100.0 * (1.0 - eps_s1);
Base_Backlog_Reg_TxN      = Track.Backlog_Pct_t(:) * ones(1, N_reg);
Backlog_Cap_Reg_Pct_TxN   = min(bl_max_pct, Base_Backlog_Reg_TxN + Backlog_Pen_Reg_pp_TxN);

S1_Base_Nat_t             = max(eps_s1, 1.0 - (Track.Backlog_Pct_t(:) / 100.0));
Backlog_Pen_Nat_pp_t      = Backlog_Pen_Reg_pp_TxN * pop_w_row';
Backlog_Cap_Nat_Pct_t     = min(bl_max_pct, Track.Backlog_Pct_t(:) + Backlog_Pen_Nat_pp_t);
S1_Cap_Nat_t              = max(eps_s1, 1.0 - (Backlog_Cap_Nat_Pct_t / 100.0));

S_mat_base                = repmat(s_ss0_row, nT, 1);
S_mat_base(:, 1)          = S1_Base_Nat_t;
S_mat_cap                 = S_mat_base;
S_mat_cap(:, 1)           = S1_Cap_Nat_t;
M_base_Tx5                = double(Spec.Eval_Gate_Fn(S_mat_base));
M_cap_Tx5                 = double(Spec.Eval_Gate_Fn(S_mat_cap));
s1_gate_ampl_t            = M_cap_Tx5(:, 1) ./ max(1e-12, M_base_Tx5(:, 1));

Annual_OpLoss_Nat_BCurr_t = Cfg.rho_oploss * Prev_Cann_Nat_BCurr_t .* s1_gate_ampl_t;

uagc_sh_t                 = Track.UAGC_Share_Of_Rates_t(:);
Uncapped_UAGC_Reg_TxN     = uagc_sh_t .* Req_Tot_Per_HH_Reg_TxN;
Capped_Fixed_Per_HH_TxN   = (1.0 - m_act_t) .* Uncapped_UAGC_Reg_TxN ...
                          + m_act_t .* (uagc_sh_t .* Headline_Gen_Per_HH_TxN + Cfg.w_fix_wat * Uncapped_Wat_Per_HH_TxN);

Uncapped_Q1_PctAHC_TxN    = 100.0 * (Uncapped_UAGC_Reg_TxN   ./ max(1e-12, q1_ahc_inc_t));
Eff_Q1_Fixed_PctAHC_TxN   = 100.0 * (Capped_Fixed_Per_HH_TxN ./ max(1e-12, q1_ahc_inc_t));
Q1_Wedge_pp_Reg_TxN       = Eff_Q1_Fixed_PctAHC_TxN - Uncapped_Q1_PctAHC_TxN;

Uncapped_Q1_Rep6_Tx6      = Aggregate_Rural_Regions(Uncapped_Q1_PctAHC_TxN,  Cfg.Topo, 'report6', 2);
Eff_Q1_Fixed_Rep6_Tx6     = Aggregate_Rural_Regions(Eff_Q1_Fixed_PctAHC_TxN, Cfg.Topo, 'report6', 2);

Headline_Gen_4Reg_Tx4     = Aggregate_Rural_Regions(Headline_Gen_Per_HH_TxN,  Cfg.Topo, 'mean4', 2);
Uncapped_Wat_4Reg_Tx4     = Aggregate_Rural_Regions(Uncapped_Wat_Per_HH_TxN,  Cfg.Topo, 'mean4', 2);
Wat_Carve_4Reg_Tx4        = Aggregate_Rural_Regions(Wat_Carve_Per_HH_Reg_TxN, Cfg.Topo, 'mean4', 2);
Consol_Levy_4Reg_Tx4      = Aggregate_Rural_Regions(Consol_Levy_Per_HH_TxN,   Cfg.Topo, 'mean4', 2);
Eff_Q1_Fixed_4Reg_Tx4     = Aggregate_Rural_Regions(Eff_Q1_Fixed_PctAHC_TxN,  Cfg.Topo, 'mean4', 2);

Wat_Carve_PctGDP_Reg_TxN  = 100.0 * (Wat_Carve_Per_HH_Reg_TxN ./ max(1e-12, gdp_per_hh_nat_t));

Res = struct( ...
    'Uncapped_Total_Rates_Per_HH_Reg_TxN',         Req_Tot_Per_HH_Reg_TxN, ...
    'Uncapped_Total_Rates_Per_HH_Nat_t',           Req_Tot_Rep6_Tx6(:, 1), ...
    'Headline_Capped_General_Per_HH_Reg_TxN',      Headline_Gen_Per_HH_TxN, ...
    'Headline_Capped_General_Per_HH_4Reg_Tx4',     Headline_Gen_4Reg_Tx4, ...
    'Headline_Capped_General_Per_HH_Report6_Tx6',  Headline_Gen_Rep6_Tx6, ...
    'Headline_Capped_General_Per_HH_Nat_t',        Headline_Gen_Nat_t, ...
    'Uncapped_Water_CCO_Per_HH_Reg_TxN',           Uncapped_Wat_Per_HH_TxN, ...
    'Uncapped_Water_CCO_Per_HH_4Reg_Tx4',          Uncapped_Wat_4Reg_Tx4, ...
    'Uncapped_Water_CCO_Per_HH_Report6_Tx6',       Uncapped_Wat_Rep6_Tx6, ...
    'Uncapped_Water_CCO_Per_HH_Nat_t',             Uncapped_Wat_Rep6_Tx6(:, 1), ...
    'Water_CarveOut_Surcharge_Per_HH_Reg_TxN',     Wat_Carve_Per_HH_Reg_TxN, ...
    'Water_CarveOut_Surcharge_Per_HH_4Reg_Tx4',    Wat_Carve_4Reg_Tx4, ...
    'Water_CarveOut_Surcharge_Per_HH_Report6_Tx6', Wat_Carve_Rep6_Tx6, ...
    'Water_CarveOut_Surcharge_Per_HH_Nat_t',       Wat_Carve_Rep6_Tx6(:, 1), ...
    'Water_CarveOut_Surcharge_Nat_BCurr_t',        Wat_Carve_Nat_BCurr_t, ...
    'Water_CarveOut_Surcharge_PctGDP_Reg_TxN',     Wat_Carve_PctGDP_Reg_TxN, ...
    'Consolidated_Levy_Per_HH_Reg_TxN',            Consol_Levy_Per_HH_TxN, ...
    'Consolidated_Levy_Per_HH_4Reg_Tx4',           Consol_Levy_4Reg_Tx4, ...
    'Consolidated_Levy_Per_HH_Report6_Tx6',        Consol_Levy_Rep6_Tx6, ...
    'Consolidated_Levy_Per_HH_Nat_t',              Consol_Levy_Rep6_Tx6(:, 1), ...
    'Preventive_Cannibalized_Per_HH_Reg_TxN',      Prev_Cann_Per_HH_Reg_TxN, ...
    'Preventive_Cannibalized_Nat_BCurr_t',         Prev_Cann_Nat_BCurr_t, ...
    'Preventive_Cannibalized_Share_Of_Bench_t',    (100.0 * (Prev_Cann_Nat_BCurr_t ./ max(1e-12, Y_SNA_t))) / max(1e-12, Cfg.s4b_prev_ref), ...
    'Statutory_Exemption_Breach_Per_HH_Reg_TxN',   Exemp_Breach_Per_HH_TxN, ...
    'Statutory_Exemption_Breach_Nat_BCurr_t',      Exemp_Breach_Nat_BCurr_t, ...
    'Rolling_Headline_Real_Growth_Nat_PctYr_t',    roll_real_g_pct_t, ...
    'Endogenous_Backlog_Penalty_Reg_pp_TxN',       Backlog_Pen_Reg_pp_TxN, ...
    'Endogenous_Backlog_Penalty_Nat_pp_t',         Backlog_Pen_Nat_pp_t, ...
    'Backlog_Capped_Reg_Pct_TxN',                  Backlog_Cap_Reg_Pct_TxN, ...
    'Backlog_Capped_Nat_Pct_t',                    Backlog_Cap_Nat_Pct_t, ...
    'S1_Effective_Base_Nat_t',                     S1_Base_Nat_t, ...
    'S1_Effective_Capped_Nat_t',                   S1_Cap_Nat_t, ...
    'S1_Gate_Amplification_Mult_t',                s1_gate_ampl_t, ...
    'Annual_Infra_OpLoss_Nat_BCurr_t',             Annual_OpLoss_Nat_BCurr_t, ...
    'Uncapped_Q1_UAGC_PctAHC_Reg_TxN',             Uncapped_Q1_PctAHC_TxN, ...
    'Uncapped_Q1_UAGC_PctAHC_Nat_t',               Uncapped_Q1_Rep6_Tx6(:, 1), ...
    'Effective_Q1_FixedLevy_Per_HH_Reg_TxN',       Capped_Fixed_Per_HH_TxN, ...
    'Effective_Q1_FixedLevy_PctAHC_Reg_TxN',       Eff_Q1_Fixed_PctAHC_TxN, ...
    'Effective_Q1_FixedLevy_PctAHC_4Reg_Tx4',      Eff_Q1_Fixed_4Reg_Tx4, ...
    'Effective_Q1_FixedLevy_PctAHC_Report6_Tx6',   Eff_Q1_Fixed_Rep6_Tx6, ...
    'Effective_Q1_FixedLevy_PctAHC_Nat_t',         Eff_Q1_Fixed_Rep6_Tx6(:, 1), ...
    'Q1_Regressive_Wedge_vs_Uncapped_pp_Reg_TxN',  Q1_Wedge_pp_Reg_TxN, ...
    'Q1_Regressive_Wedge_vs_Uncapped_pp_Nat_t',    Eff_Q1_Fixed_Rep6_Tx6(:, 1) - Uncapped_Q1_Rep6_Tx6(:, 1), ...
    'Max_Budget_Identity_Resid',                   max_ident_err);
end

function v = get_bool_opt_rc(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    v = logical(S.(fn));
else
    v = logical(defv);
end
end

function v = get_num_opt_rc(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    v = double(S.(fn)(1));
else
    v = double(defv);
end
end

function s = get_str_opt_rc(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = defv;
end
end
