function Out = Compute_Local_Rates_And_Infra_Dividend_Ledger(Params, Opts)
%% WAVE CR2: LOCAL COUNCIL RATES, 2023->2026 COALITION SHOCK & 60-YR INFRASTRUCTURE DIVIDEND LEDGER
% File: src/ledgers/Compute_Local_Rates_And_Infra_Dividend_Ledger.m
% Anchors T0 = 2023 by default (Years = 2023..2086, 64 annual points; configurable via Opts.Start_Year)
% so users and plots can directly compare:
%   (A) Pre-Coalition 2023 Baseline Trend ('PreCoalition_2023' : Baseline_2023 without 2024-2026 stop-go repeal shock),
%   (B) Post-Coalition Status Quo ('SS0'                       : 2023 + 2024-2026 coalition repeal/austerity shock -> 2026 -> 2086),
%   (C) Preventive Stewardship & Crown-Local Compact ('Reform' : inherits the 2023->2026 post-shock starting point at
%       Reform_Launch_Year = 2026, then executes Sector 4B preventive renewal, Crown-Local growth revenue sharing,
%       and LVT/UAGC reform from 2026..2086; also exposes 'Reform_From_2023' no-delay counterfactual!).
%
% Key Economic & Accounting Identities (100% Vectorized, Zero Time Loops):
%   1. Exact 2026 Calibration Anchor & Pre- vs. Post-Coalition 2023->2026 Bridge:
%      - At Year 2026 (Idx_2026), post-shock SS0 & Reform share the exact observed 2026 starting state:
%          Local_Rates_Bill_BCurr_t(Idx_2026)  == (Local_Rev_PctGDP_SS0 / 100) * GDP_Base_Billions (< 1e-12)
%          Backlog_Pct_t(Idx_2026)             == Infra_Renewal_Backlog_Pct (60.0% NZ; 32.5% FI)   (< 1e-12)
%          Rates_Dividend_Per_HH(2023..2026)   == 0 on SS0 vs. Reform_From_2026                    (< 1e-12)
%      - Tracing back to T0 = 2023 (Idx_2023 = 1) reveals the 2023 -> 2026 stop-go / coalition shock wedge
%        (lower 2023 pre-shock backlog & council rates escalating sharply into the 2026 post-shock baseline,
%        plus the quantified cost of the 3-year 2023->2026 delay vs. Reform_From_2023).
%   2. Exact 5-Region <-> 4-Region Spatial Commutation (< 1e-10):
%      Every regional per-HH and % AHC series uses normalized linear regional intensity weights
%      so Aggregate_Rural_Regions(..., 'mean4') on a 5reg run matches a direct 4reg run to machine precision.

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
elseif ischar(Params) || isstring(Params)
    Params = Configure_Model_Params(struct('Profile_Name', char(Params), 'dt', 3));
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Local_Rev_PctGDP_SS0')
    sp_init = '4reg';
    if isstruct(Params) && isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
        sp_init = char(Params.Spatial_Mode);
    end
    pid_init = 'NZ_Dunedin1972';
    if isstruct(Params) && isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID)
        pid_init = char(Params.Profile_ID);
    elseif isstruct(Params) && isfield(Params, 'Profile_Name') && ~isempty(Params.Profile_Name)
        pid_init = char(Params.Profile_Name);
    end
    P_base = Configure_Grid_And_Prefs(struct('Profile_ID', pid_init, 'Spatial_Mode', sp_init));
    Params = Apply_Empirical_Data(P_base);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

write_csv   = get_bool_opt(Opts, 'Write_CSV', false);
out_dir_in  = get_str_opt(Opts, 'OutputDir', '');
start_yr    = round(get_num_opt(Opts, 'Start_Year',         2023.0));
end_yr      = round(get_num_opt(Opts, 'End_Year',           2086.0));
launch_yr   = round(get_num_opt(Opts, 'Reform_Launch_Year', max(start_yr, 2026.0)));
base_code   = get_str_opt(Opts, 'Baseline_RegimeCode', 'SS0_LTFM');
ref_code    = get_str_opt(Opts, 'Reform_RegimeCode',   'Phase2_Reform');
eq_base_in  = get_struct_opt(Opts, 'Exergy_Opts');
enable_rcap = get_bool_opt(Opts, 'Enable_Rates_Cap_Sidecar', false);

sp_mode = '4reg';
if isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
    sp_mode = char(Params.Spatial_Mode);
end
DS   = Load_Empirical_Profile(Params.Profile_ID, sp_mode);
Topo = Resolve_Region_Topology(Params);

% Profile-endogenous 2023 -> 2026 pre-launch stop-go / coalition shock intensity (zero country-name ifs!):
% Scales naturally with Sector 4B horizontal trunk exposure (96% NZ vs 42% FI) and initial procurement gap (1 - eta_del0):
hc_mand_sh    = double(Params.Local_HumanCap_Mandate_Share);
s4b_mand_sh   = 1.0 - hc_mand_sh;
eta_del0_26   = double(Params.Delivery_Efficiency_Base);
eta_del_ref   = double(Params.Delivery_Efficiency_Reform);
bl_2026_pct   = double(Params.Infra_Renewal_Backlog_Pct);
bl_target_pct = double(Params.Backlog_SteadyState_Target_Pct);

has_pre2026   = (start_yr < 2026) && (launch_yr >= 2026);
default_shk   = double(has_pre2026) * (0.55 + 0.65 * s4b_mand_sh * (1.0 - eta_del0_26) / 0.27);
coal_shk_mag  = max(0.0, get_num_opt(Opts, 'Coalition_Shock_2023_2026', default_shk));

% Calibrate 2023 pre-shock backlog & delivery efficiency so that UNDER the 2023->2026 coalition shock,
% Year 2026 lands EXACTLY on profile.yaml's observed 2026 anchors (bl_2026_pct & eta_del0_26 to < 1e-13):
if has_pre2026
    o_probe                           = eq_base_in;
    o_probe.Start_Year                = start_yr;
    o_probe.End_Year                  = end_yr;
    o_probe.Reform_Launch_Year        = launch_yr;
    o_probe.PreLaunch_Coalition_Shock = coal_shk_mag;
    Eq_Probe   = Compute_5Sector_Exergy_Equilibrium(Params, base_code, o_probe);
    i26_p      = find(Eq_Probe.Years == 2026, 1, 'first');
    % Exact linear inverse of S4B_Backlog_Pct_t(i26) = bl0 + (85 - bl0) * alpha_26 and S4B_Deliv_Eff_t(i26) = eta0 - delta_eta_26:
    alpha_26     = (Eq_Probe.S4B_Renewal_Backlog_Pct_t(i26_p) - bl_2026_pct) / max(1e-12, 85.0 - bl_2026_pct);
    bl_2023_pct  = (bl_2026_pct - 85.0 * alpha_26) / max(0.20, 1.0 - alpha_26);
    delta_eta_26 = eta_del0_26 - Eq_Probe.S4B_Delivery_Efficiency_t(i26_p);
    eta_del_2023 = eta_del0_26 + delta_eta_26;
else
    bl_2023_pct  = bl_2026_pct;
    eta_del_2023 = eta_del0_26;
end

% Build synchronized Exergy Opts for the 4 comparison tracks over [start_yr .. end_yr]:
%   1. Eq_Pre23  : Pre-coalition 2023 baseline trajectory (no 2024-2026 coalition repeal shock)
%   2. Eq_SS0    : Post-coalition status quo (2023 + coalition shock -> exact 2026 observed anchor -> 2086 LTFM drift)
%   3. Eq_Ref26  : Phase 2 Reform launching in 2026 from the exact post-coalition 2026 starting state
%   4. Eq_Ref23  : Immediate 2023 Reform counterfactual (quantifies cost of the 3-year 2023->2026 delay)
o_common                    = eq_base_in;
o_common.Start_Year         = start_yr;
o_common.End_Year           = end_yr;
o_common.Renewal_Backlog_Pct      = bl_2023_pct;
o_common.Delivery_Efficiency_Base = eta_del_2023;

o_pre23                           = o_common;
o_pre23.Reform_Launch_Year        = start_yr;
o_pre23.PreLaunch_Coalition_Shock = 0.0;

o_ss0                             = o_common;
o_ss0.Reform_Launch_Year          = launch_yr;
o_ss0.PreLaunch_Coalition_Shock   = coal_shk_mag;

o_ref26                           = o_common;
o_ref26.Reform_Launch_Year        = launch_yr;
o_ref26.PreLaunch_Coalition_Shock = coal_shk_mag;

o_ref23                           = o_common;
o_ref23.Reform_Launch_Year        = start_yr;
o_ref23.PreLaunch_Coalition_Shock = 0.0;

Eq_Pre23 = Compute_5Sector_Exergy_Equilibrium(Params, 'Baseline_2023', o_pre23);
Eq_SS0   = Compute_5Sector_Exergy_Equilibrium(Params, base_code,       o_ss0);
Eq_Ref26 = Compute_5Sector_Exergy_Equilibrium(Params, ref_code,        o_ref26);
Eq_Ref23 = Compute_5Sector_Exergy_Equilibrium(Params, ref_code,        o_ref23);

Years    = Eq_SS0.Years(:);
t_from_0 = Years - start_yr;
idx_2023 = find(Years == 2023, 1, 'first');
idx_2026 = find(Years == 2026, 1, 'first');
if isempty(idx_2026), idx_2026 = 1; end
if isempty(idx_2023), idx_2023 = 1; end
idx_launch = find(Years == launch_yr, 1, 'first');
if isempty(idx_launch), idx_launch = idx_2026; end

% Household stock anchored at Year 2026 == Sankey_Priors.Adult_Stock_Millions / 2.05:
if isfield(DS, 'Sankey_Priors') && isstruct(DS.Sankey_Priors) && isfield(DS.Sankey_Priors, 'Adult_Stock_Millions')
    adult_stock_26_M = double(DS.Sankey_Priors.Adult_Stock_Millions);
else
    adult_stock_26_M = double(Resolve_Sankey_Priors(DS).Adult_Stock_Millions);
end
HH_Count_2026_M  = adult_stock_26_M / 2.05;
HH_Count_M_t     = HH_Count_2026_M * (1.0 + 0.16 * ((Years - 2026.0) / 60.0));

% Unpack profile-symmetric Local_Government_Overlay & Monetary anchors:
gdp_2026_bcurr  = double(Params.GDP_Base_Billions);
curr_iso        = char(Params.Currency_ISO);
curr_sym        = char(Params.Currency_Symbol);
loc_tax_lbl     = char(Params.Local_Tax_Label);
loc_mand_lbl    = char(Params.Local_Mandate_Label);

loc_rev_pct_26  = double(Params.Local_Rev_PctGDP_SS0);
uagc_sh_26      = double(Params.UAGC_Fixed_Share_SS0);
bf_mult         = double(Params.Reactive_BreakFix_Cost_Mult);
rev_sh_sched    = double(Params.Crown_Local_RevShare_Sched(:)');
disc_srtp       = double(DS.Actuarial.Discount_Central);
disc_hurdle     = double(DS.Actuarial.Discount_Sensitivity);

pop_w_row       = Topo.Pop_Shares(:)';
iota_reg_row    = double(Params.Regional_Rates_Intensity_Vec(:)');
delta_H_0_row   = cellfun(@(r) double(Params.delta_H.(['HH_', r])), Topo.Regions);

gdp_per_hh_26_curr = (gdp_2026_bcurr * 1.0e9) / (HH_Count_2026_M * 1.0e6);
q1_ahc_inc_26_curr = 0.185 * gdp_per_hh_26_curr;

Cfg = struct( ...
    'Years',              Years, ...
    'start_yr',           start_yr, ...
    'launch_yr',          launch_yr, ...
    'idx_2023',           idx_2023, ...
    'idx_2026',           idx_2026, ...
    'idx_launch',         idx_launch, ...
    'HH_Count_M_t',       HH_Count_M_t, ...
    'gdp_2026_bcurr',     gdp_2026_bcurr, ...
    'loc_rev_pct_26',     loc_rev_pct_26, ...
    'uagc_sh_26',         uagc_sh_26, ...
    'hc_mand_sh',         hc_mand_sh, ...
    's4b_mand_sh',        s4b_mand_sh, ...
    'bf_mult',            bf_mult, ...
    'bl_2026_pct',        bl_2026_pct, ...
    'bl_target_pct',      bl_target_pct, ...
    'rev_sh_sched',       rev_sh_sched, ...
    'T_ramp_LVT_yrs',     double(Params.T_ramp_LVT_yrs), ...
    'coal_shk_mag',       coal_shk_mag, ...
    'r_dom_26',           Eq_SS0.r_Sovereign_t(idx_2026), ...
    'wage_idx_26',        Eq_SS0.Wage_Index_t(idx_2026), ...
    'pop_w_row',          pop_w_row, ...
    'iota_reg_row',       iota_reg_row, ...
    'delta_H_0_row',      delta_H_0_row, ...
    'q1_ahc_inc_26_curr', q1_ahc_inc_26_curr);

% Compute raw 2026 normalization constant on Eq_SS0 so Year-2026 post-shock council revenue
% matches (Local_Rev_PctGDP_SS0 / 100) * GDP_Base_Billions to 1e-12 across ALL tracks,
% while Year 2023 sits at its lower pre-coalition-shock starting level!
Cfg.unit_cost_ref_26 = compute_unit_cost_raw(Eq_SS0, Cfg, idx_2026);
Cfg.ss0_scale_ref_26 = compute_raw_trunk_factor(Eq_SS0, Cfg, false, true, idx_2026);

Sim_Pre23 = eval_local_council_path(Eq_Pre23, Cfg, false, false, start_yr,  Topo);
Sim_SS0   = eval_local_council_path(Eq_SS0,   Cfg, false, true,  launch_yr, Topo);
Sim_Ref   = eval_local_council_path(Eq_Ref26, Cfg, true,  true,  launch_yr, Topo);
Sim_Ref23 = eval_local_council_path(Eq_Ref23, Cfg, true,  false, start_yr,  Topo);

% Primary Household Rates & Infrastructure Dividend (Post-Coalition SS0 minus 2026-Launch Reform):
% Note: During 2023..2026 (prior to Reform_Launch_Year = 2026), SS0 and Reform share the exact same
% historical 2023->2026 trajectory so Div(2023..2026) == 0 to machine precision (< 1e-12)!
Div_Reg_TxN     = Sim_SS0.Rates_Per_HH_Reg_TxN     - Sim_Ref.Rates_Per_HH_Reg_TxN;
Div_4Reg_Tx4    = Sim_SS0.Rates_Per_HH_4Reg_Tx4    - Sim_Ref.Rates_Per_HH_4Reg_Tx4;
Div_Rep6_Tx6    = Sim_SS0.Rates_Per_HH_Report6_Tx6 - Sim_Ref.Rates_Per_HH_Report6_Tx6;
Div_Nat_t       = Sim_SS0.Rates_Per_HH_Nat_t       - Sim_Ref.Rates_Per_HH_Nat_t;
Div_Rural_t     = Sim_SS0.Rates_Per_HH_Rural_t     - Sim_Ref.Rates_Per_HH_Rural_t;
Div_Urban_t     = Sim_SS0.Rates_Per_HH_Urban_t     - Sim_Ref.Rates_Per_HH_Urban_t;

% 2023 -> 2026 Pre- vs. Post-Coalition Shock Diagnostic Summary:
Coalition_2023_to_2026_Summary = struct( ...
    'T0_Year',                               start_yr, ...
    'PostShock_Anchor_Year',                 2026, ...
    'Coalition_Shock_Intensity',             coal_shk_mag, ...
    'Backlog_2023_PreShock_Pct',             Sim_SS0.Backlog_Pct_t(idx_2023), ...
    'Backlog_2026_NoCoalitionShock_Pct',     Sim_Pre23.Backlog_Pct_t(idx_2026), ...
    'Backlog_2026_PostCoalitionShock_Pct',   Sim_SS0.Backlog_Pct_t(idx_2026), ...
    'Backlog_Coalition_Wedge_2026_pp',       Sim_SS0.Backlog_Pct_t(idx_2026) - Sim_Pre23.Backlog_Pct_t(idx_2026), ...
    'Rates_Per_HH_2023_Nat_Curr',            Sim_SS0.Rates_Per_HH_Nat_t(idx_2023), ...
    'Rates_Per_HH_2026_NoShock_Nat_Curr',    Sim_Pre23.Rates_Per_HH_Nat_t(idx_2026), ...
    'Rates_Per_HH_2026_PostShock_Nat_Curr',  Sim_SS0.Rates_Per_HH_Nat_t(idx_2026), ...
    'Real_Rates_Jump_2023_to_2026_CurrPerHH',Sim_SS0.Rates_Per_HH_Nat_t(idx_2026) - Sim_SS0.Rates_Per_HH_Nat_t(idx_2023), ...
    'Real_Rates_Jump_2023_to_2026_Pct',      100.0 * (Sim_SS0.Rates_Per_HH_Nat_t(idx_2026) / Sim_SS0.Rates_Per_HH_Nat_t(idx_2023) - 1.0), ...
    'Coalition_Shock_2026_Wedge_CurrPerHH',  Sim_SS0.Rates_Per_HH_Nat_t(idx_2026) - Sim_Pre23.Rates_Per_HH_Nat_t(idx_2026), ...
    'Delay_Cost_2026_vs_2023_Reform_CurrPerHH_at_2026', Sim_Ref.Rates_Per_HH_Nat_t(idx_2026) - Sim_Ref23.Rates_Per_HH_Nat_t(idx_2026));

UAGC_Relief_Reg_pp_TxN       = Sim_SS0.UAGC_Burden_Q1_PctAHC_Reg_TxN - Sim_Ref.UAGC_Burden_Q1_PctAHC_Reg_TxN;
UAGC_Relief_Nat_pp_t         = Sim_SS0.UAGC_Burden_Q1_PctAHC_Nat_t   - Sim_Ref.UAGC_Burden_Q1_PctAHC_Nat_t;
Aggregate_Dividend_BCurr_t   = Sim_SS0.Local_Rates_Bill_BCurr_t      - Sim_Ref.Local_Rates_Bill_BCurr_t;
Reactive_Waste_Saved_BCurr_t = Sim_SS0.Local_S4B_Reactive_BCurr_t    - Sim_Ref.Local_S4B_Reactive_BCurr_t;

% Present Value discounted back to Reform_Launch_Year (2026) over the 60-year post-2026 horizon (2026..2086):
m_post   = (Years >= launch_yr);
t_post   = Years(m_post) - launch_yr;
df_2pct  = ((1.0 + disc_srtp)   .^ (-t_post));
df_8pct  = ((1.0 + disc_hurdle) .^ (-t_post));

PV2_Div_Per_HH_Reg_1xN     = trapz(t_post, df_2pct .* Div_Reg_TxN(m_post, :),  1);
PV8_Div_Per_HH_Reg_1xN     = trapz(t_post, df_8pct .* Div_Reg_TxN(m_post, :),  1);
PV2_Div_Per_HH_Report6_1x6 = trapz(t_post, df_2pct .* Div_Rep6_Tx6(m_post, :), 1);
PV8_Div_Per_HH_Report6_1x6 = trapz(t_post, df_8pct .* Div_Rep6_Tx6(m_post, :), 1);
PV2_Div_Per_HH_Nat         = trapz(t_post, df_2pct .* Div_Nat_t(m_post));
PV8_Div_Per_HH_Nat         = trapz(t_post, df_8pct .* Div_Nat_t(m_post));
PV2_Agg_Div_BCurr          = trapz(t_post, df_2pct .* Aggregate_Dividend_BCurr_t(m_post));
PV2_Reactive_Saved_BCurr   = trapz(t_post, df_2pct .* Reactive_Waste_Saved_BCurr_t(m_post));

% 30-Year (2026 -> 2056) and 60-Year (2026 -> 2086) post-launch milestone indices:
idx_y30 = find(Years == (launch_yr + 30), 1, 'first');
if isempty(idx_y30), idx_y30 = min(numel(Years), idx_launch + 30); end
idx_y60 = numel(Years);
span_30 = max(1.0, double(Years(idx_y30) - Years(idx_launch)));

SS0_Real_Rates_CAGR_30yr_Pct = 100.0 * ((Sim_SS0.Rates_Per_HH_Nat_t(idx_y30) / Sim_SS0.Rates_Per_HH_Nat_t(idx_launch)) ^ (1.0 / span_30) - 1.0);
Ref_Real_Rates_CAGR_30yr_Pct = 100.0 * ((Sim_Ref.Rates_Per_HH_Nat_t(idx_y30) / Sim_Ref.Rates_Per_HH_Nat_t(idx_launch)) ^ (1.0 / span_30) - 1.0);
SS0_Decade_Escalation_Pct    = 100.0 * ((1.0 + SS0_Real_Rates_CAGR_30yr_Pct / 100.0) ^ 10.0 - 1.0);
Ref_Decade_Escalation_Pct    = 100.0 * ((1.0 + Ref_Real_Rates_CAGR_30yr_Pct / 100.0) ^ 10.0 - 1.0);

Trajectory_Table = table( ...
    Years, ...
    round(Sim_Pre23.Backlog_Pct_t, 2), ...
    round(Sim_SS0.Backlog_Pct_t, 2), ...
    round(Sim_Ref.Backlog_Pct_t, 2), ...
    round(100.0 * Sim_SS0.Reactive_Share_S4B_t, 2), ...
    round(100.0 * Sim_Ref.Reactive_Share_S4B_t, 2), ...
    round(100.0 * Sim_Ref.Crown_RevShare_t, 2), ...
    round(Sim_Pre23.Rates_Per_HH_Nat_t, 2), ...
    round(Sim_SS0.Rates_Per_HH_Nat_t, 2), ...
    round(Sim_Ref.Rates_Per_HH_Nat_t, 2), ...
    round(Sim_Ref23.Rates_Per_HH_Nat_t, 2), ...
    round(Div_Nat_t, 2), ...
    round(Div_Rural_t, 2), ...
    round(Div_Urban_t, 2), ...
    round(Sim_SS0.UAGC_Burden_Q1_PctAHC_Nat_t, 3), ...
    round(Sim_Ref.UAGC_Burden_Q1_PctAHC_Nat_t, 3), ...
    round(Sim_Ref.delta_H_Unlock_Mult_Nat_t, 4), ...
    'VariableNames', { ...
    'Year', 'PreCoalition2023_Backlog_Pct', 'SS0_Backlog_Pct', 'Reform_Backlog_Pct', ...
    'SS0_Reactive_S4B_Share_Pct', 'Reform_Reactive_S4B_Share_Pct', 'Crown_Local_RevShare_Pct', ...
    'PreCoalition2023_Rates_Per_HH_Nat_Curr', 'SS0_Rates_Per_HH_Nat_Curr', ...
    'Reform2026_Rates_Per_HH_Nat_Curr', 'Reform2023_NoDelay_Rates_Per_HH_Nat_Curr', ...
    'Rates_Dividend_Per_HH_Nat_Curr', 'Rates_Dividend_Per_HH_Rural_Curr', 'Rates_Dividend_Per_HH_Urban_Curr', ...
    'SS0_UAGC_Q1_Burden_PctAHC', 'Reform_UAGC_Q1_Burden_PctAHC', 'Reform_deltaH_Supply_Mult'});

Regional_Report6_Table = table( ...
    Topo.Report6_Names(:), ...
    round(Sim_SS0.Rates_Per_HH_Report6_Tx6(idx_2023, :)', 2), ...
    round(Sim_SS0.Rates_Per_HH_Report6_Tx6(idx_2026, :)', 2), ...
    round(Sim_SS0.Rates_Per_HH_Report6_Tx6(idx_y30, :)', 2), ...
    round(Sim_Ref.Rates_Per_HH_Report6_Tx6(idx_y30, :)', 2), ...
    round(Div_Rep6_Tx6(idx_y30, :)', 2), ...
    round(Div_Rep6_Tx6(idx_y60, :)', 2), ...
    round(PV2_Div_Per_HH_Report6_1x6(:), 2), ...
    round(Sim_SS0.UAGC_Burden_Q1_PctAHC_Report6_Tx6(idx_2026, :)', 3), ...
    round(Sim_Ref.UAGC_Burden_Q1_PctAHC_Report6_Tx6(idx_y30, :)', 3), ...
    'VariableNames', { ...
    'Region_Group', 'Rates_2023_PreShock_Curr', 'Rates_2026_PostShock_Curr', ...
    'Rates_SS0_2056_Curr', 'Rates_Reform_2056_Curr', ...
    'Dividend_2056_CurrPerHH', 'Dividend_2086_CurrPerHH', 'PV_60Yr_Dividend_2pct_CurrPerHH', ...
    'UAGC_Q1_Burden_2026_PctAHC', 'UAGC_Q1_Burden_Reform_2056_PctAHC'});

csv_traj_path = '';
csv_reg6_path = '';
if write_csv
    out_dir       = Resolve_IGW_OutputDir(out_dir_in, Params.Profile_ID);
    csv_traj_path = fullfile(out_dir, sprintf('LocalRates_And_InfraDividend_2023_2086_%s.csv', Params.Calibration_Anchor));
    csv_reg6_path = fullfile(out_dir, sprintf('LocalRates_Regional_Report6_%s.csv', Params.Calibration_Anchor));
    writetable(Trajectory_Table,       csv_traj_path);
    writetable(Regional_Report6_Table, csv_reg6_path);
end

Out = struct();
Out.Profile_ID                         = Params.Profile_ID;
Out.Calibration_Anchor                 = Params.Calibration_Anchor;
Out.Spatial_Mode                       = sp_mode;
Out.Currency_ISO                       = curr_iso;
Out.Currency_Symbol                    = curr_sym;
Out.Local_Tax_Label                    = loc_tax_lbl;
Out.Local_Mandate_Label                = loc_mand_lbl;
Out.Local_HumanCap_Mandate_Share       = hc_mand_sh;
Out.Local_Sector4B_Mandate_Share       = s4b_mand_sh;
Out.T0_Year                            = start_yr;
Out.Reform_Launch_Year                 = launch_yr;
Out.End_Year                           = end_yr;
Out.Idx_2023                           = idx_2023;
Out.Idx_2026                           = idx_2026;
Out.Idx_Launch                         = idx_launch;
Out.Idx_Yr30_PostLaunch                = idx_y30;
Out.Idx_Yr60_PostLaunch                = idx_y60;
Out.Years                              = Years;
Out.t_col                              = t_from_0;
Out.HH_Count_Millions_t                = HH_Count_M_t;
Out.Regions                            = Topo.Regions;
Out.Regions_4                          = Topo.Regions_4;
Out.Report6_Names                      = Topo.Report6_Names;
Out.Pop_Shares                         = pop_w_row;
Out.Regional_Rates_Intensity_Vec       = iota_reg_row;
Out.Topology                           = Topo;
Out.Coalition_2023_to_2026_Summary     = Coalition_2023_to_2026_Summary;

% Full trajectory structs across all 4 comparison tracks:
Out.PreCoalition_2023                  = Sim_Pre23;
Out.SS0                                = Sim_SS0;
Out.Reform                             = Sim_Ref;
Out.Reform_From_2023                   = Sim_Ref23;
Out.Exergy_PreCoalition_2023           = Eq_Pre23;
Out.Exergy_SS0                         = Eq_SS0;
Out.Exergy_Reform                      = Eq_Ref26;
Out.Exergy_Reform_From_2023            = Eq_Ref23;

% Primary local-rates household dividend & regressivity metrics:
Out.Rates_Per_HH_Pre2023_Nat_t         = Sim_Pre23.Rates_Per_HH_Nat_t;
Out.Rates_Per_HH_SS0_Reg_TxN           = Sim_SS0.Rates_Per_HH_Reg_TxN;
Out.Rates_Per_HH_Reform_Reg_TxN        = Sim_Ref.Rates_Per_HH_Reg_TxN;
Out.Rates_Per_HH_SS0_Nat_t             = Sim_SS0.Rates_Per_HH_Nat_t;
Out.Rates_Per_HH_Reform_Nat_t          = Sim_Ref.Rates_Per_HH_Nat_t;
Out.Rates_Per_HH_Reform2023_Nat_t      = Sim_Ref23.Rates_Per_HH_Nat_t;
Out.Rates_Per_HH_SS0_Rural_t           = Sim_SS0.Rates_Per_HH_Rural_t;
Out.Rates_Per_HH_Reform_Rural_t        = Sim_Ref.Rates_Per_HH_Rural_t;
Out.Rates_Per_HH_SS0_Urban_t           = Sim_SS0.Rates_Per_HH_Urban_t;
Out.Rates_Per_HH_Reform_Urban_t        = Sim_Ref.Rates_Per_HH_Urban_t;

Out.Rates_Dividend_Per_HH_Reg_TxN      = Div_Reg_TxN;
Out.Rates_Dividend_Per_HH_4Reg_Tx4     = Div_4Reg_Tx4;
Out.Rates_Dividend_Per_HH_Report6_Tx6  = Div_Rep6_Tx6;
Out.Rates_Dividend_Per_HH_Nat_t        = Div_Nat_t;
Out.Rates_Dividend_Per_HH_Rural_t      = Div_Rural_t;
Out.Rates_Dividend_Per_HH_Urban_t      = Div_Urban_t;

Out.UAGC_Regressive_Burden_SS0_PctAHC_Reg_TxN    = Sim_SS0.UAGC_Burden_Q1_PctAHC_Reg_TxN;
Out.UAGC_Regressive_Burden_Reform_PctAHC_Reg_TxN = Sim_Ref.UAGC_Burden_Q1_PctAHC_Reg_TxN;
Out.UAGC_Regressive_Burden_SS0_PctAHC_Nat_t      = Sim_SS0.UAGC_Burden_Q1_PctAHC_Nat_t;
Out.UAGC_Regressive_Burden_Reform_PctAHC_Nat_t   = Sim_Ref.UAGC_Burden_Q1_PctAHC_Nat_t;
Out.UAGC_Relief_PctAHC_Reg_TxN                   = UAGC_Relief_Reg_pp_TxN;
Out.UAGC_Relief_PctAHC_Nat_t                     = UAGC_Relief_Nat_pp_t;

Out.Aggregate_Rates_Dividend_BCurr_t   = Aggregate_Dividend_BCurr_t;
Out.Reactive_BreakFix_Saved_BCurr_t    = Reactive_Waste_Saved_BCurr_t;
Out.PV2_Dividend_Per_HH_Reg_1xN        = PV2_Div_Per_HH_Reg_1xN;
Out.PV8_Dividend_Per_HH_Reg_1xN        = PV8_Div_Per_HH_Reg_1xN;
Out.PV2_Dividend_Per_HH_Report6_1x6    = PV2_Div_Per_HH_Report6_1x6;
Out.PV8_Dividend_Per_HH_Report6_1x6    = PV8_Div_Per_HH_Report6_1x6;
Out.PV2_Dividend_Per_HH_Nat_Curr       = PV2_Div_Per_HH_Nat;
Out.PV8_Dividend_Per_HH_Nat_Curr       = PV8_Div_Per_HH_Nat;
Out.PV2_Aggregate_Dividend_BCurr       = PV2_Agg_Div_BCurr;
Out.PV2_Reactive_Waste_Saved_BCurr     = PV2_Reactive_Saved_BCurr;

Out.SS0_Real_Rates_CAGR_30yr_Pct       = SS0_Real_Rates_CAGR_30yr_Pct;
Out.Reform_Real_Rates_CAGR_30yr_Pct    = Ref_Real_Rates_CAGR_30yr_Pct;
Out.SS0_Decade_Escalation_Pct          = SS0_Decade_Escalation_Pct;
Out.Reform_Decade_Escalation_Pct       = Ref_Decade_Escalation_Pct;
Out.Yr30_Dividend_Per_HH_Nat_Curr      = Div_Nat_t(idx_y30);
Out.Yr60_Dividend_Per_HH_Nat_Curr      = Div_Nat_t(idx_y60);
Out.Yr30_Dividend_Per_HH_Rural_Curr    = Div_Rural_t(idx_y30);
Out.Yr30_Dividend_Per_HH_Urban_Curr    = Div_Urban_t(idx_y30);

Out.Trajectory_Table                   = Trajectory_Table;
Out.Regional_Report6_Table             = Regional_Report6_Table;
Out.CSV_Trajectory_Path                = csv_traj_path;
Out.CSV_Report6_Path                   = csv_reg6_path;

if enable_rcap
    Out.Rates_Cap_Sidecar = Compute_Statutory_Rates_Cap_Sidecar(Params, DS, Out, Opts);
end
end

%% ========================================================================
%  LOCAL VECTORIZED MUNICIPAL BALANCE-SHEET & REGIONAL INCIDENCE HELPERS
%% ========================================================================
function uc_val = compute_unit_cost_raw(Eq, Cfg, idx_ref)
rs = Eq.S4B_Reactive_Cost_Share_t(idx_ref);
de = Eq.S4B_Delivery_Efficiency_t(idx_ref);
uc_val = ((1.0 - rs) + Cfg.bf_mult * rs) / max(0.40, de);
end

function tf_ref = compute_raw_trunk_factor(Eq, Cfg, is_reform, has_coal_shk, idx_ref)
tf_vec = compute_raw_trunk_vec(Eq, Cfg, is_reform, has_coal_shk, Cfg.launch_yr);
tf_ref = tf_vec(idx_ref);
end

function raw_trunk_t = compute_raw_trunk_vec(Eq, Cfg, is_reform, has_coal_shk, track_launch_yr)
Years          = Cfg.Years;
t_from_2023    = Years - Cfg.start_yr;
t_from_launch  = max(0.0, Years - track_launch_yr);
tau_60_from_26 = (Years - 2026.0) / 60.0;

bl_sh_t     = Eq.S4B_Renewal_Backlog_Pct_t(:) / 100.0;
bl_26_sh    = Cfg.bl_2026_pct / 100.0;
bl_tgt_sh   = Cfg.bl_target_pct / 100.0;
deliv_eff_t = Eq.S4B_Delivery_Efficiency_t(:);
react_sh_t  = Eq.S4B_Reactive_Cost_Share_t(:);

unit_cost_raw_t = ((1.0 - react_sh_t) + Cfg.bf_mult * react_sh_t) ./ max(0.40, deliv_eff_t);
unit_cost_rel_t = unit_cost_raw_t / Cfg.unit_cost_ref_26;

% Coalition 2023->2026 stop-go funding/debt financing shock wedge (ramps 0 -> 1 across 2023..2026 if active):
coal_fin_shk_t = double(has_coal_shk) * (0.085 * Cfg.coal_shk_mag) ...
               * min(1.0, max(0.0, (Years - 2023.0) / 3.0)) ...
               .* (1.0 - 0.75 * double(is_reform) * (1.0 - exp(-t_from_launch / 9.0)));

bl_overhang_t   = max(0.0, bl_sh_t - bl_tgt_sh);
cum_overhang_t  = cumtrapz(t_from_2023, bl_overhang_t);
cum_over_post26 = max(0.0, cum_overhang_t - cum_overhang_t(Cfg.idx_2026));
r_spread_mult_t = max(0.75, Eq.r_Sovereign_t(:) / max(0.01, Cfg.r_dom_26));

if ~is_reform
    debt_serv_wedge_t = 0.024 * cum_over_post26 .* r_spread_mult_t + 0.22 * max(0.0, bl_sh_t - bl_26_sh);
    raw_trunk_t       = max(0.70, 1.0 + 0.34 * tau_60_from_26) .* unit_cost_rel_t .* (1.0 + coal_fin_shk_t + debt_serv_wedge_t);
else
    m_act           = double(Years > track_launch_yr);
    catchup_capex_t = m_act .* (0.095 * max(0.0, bl_26_sh - bl_tgt_sh) * (1.0 - exp(-t_from_launch / 3.0)) .* exp(-max(0.0, t_from_launch - 10.0) / 11.0));
    debt_relief_t   = m_act .* (0.14 * max(0.0, bl_26_sh - bl_sh_t) .* (1.0 - exp(-t_from_launch / 14.0)));
    growth_env_t    = (Years <= track_launch_yr) .* max(0.70, 1.0 + 0.34 * tau_60_from_26) ...
                    + (Years >  track_launch_yr) .* max(0.70, 1.0 + 0.34 * ((track_launch_yr - 2026.0)/60.0) + 0.24 * (t_from_launch / 60.0));
    raw_trunk_t     = growth_env_t .* max(0.60, unit_cost_rel_t .* (1.0 + coal_fin_shk_t) - debt_relief_t + catchup_capex_t);
end
end

function S = eval_local_council_path(Eq, Cfg, is_reform, has_coal_shk, track_launch_yr, Topo)
Years         = Cfg.Years;
t_from_launch = max(0.0, Years - track_launch_yr);
tau_60_from26 = (Years - 2026.0) / 60.0;

bl_pct_t    = Eq.S4B_Renewal_Backlog_Pct_t(:);
bl_sh_t     = bl_pct_t / 100.0;
bl_26_sh    = Cfg.bl_2026_pct / 100.0;
bl_tgt_sh   = Cfg.bl_target_pct / 100.0;
deliv_eff_t = Eq.S4B_Delivery_Efficiency_t(:);
react_sh_t  = Eq.S4B_Reactive_Cost_Share_t(:);
rev_sh_t    = Eq.Crown_Local_RevShare_t(:);
rev_sh_0    = Cfg.rev_sh_sched(1);

% Year-2026 post-shock council own-source revenue & gross mandate calibration anchor:
rates_bill_26_bcurr = (Cfg.loc_rev_pct_26 / 100.0) * Cfg.gdp_2026_bcurr;
gross_mand_26_bcurr = rates_bill_26_bcurr / max(0.15, 1.0 - rev_sh_0);
s4b_mand_26_bcurr   = Cfg.s4b_mand_sh * gross_mand_26_bcurr;
hc_mand_26_bcurr    = Cfg.hc_mand_sh  * gross_mand_26_bcurr;

raw_trunk_t   = compute_raw_trunk_vec(Eq, Cfg, is_reform, has_coal_shk, track_launch_yr);
trunk_scale_t = raw_trunk_t / Cfg.ss0_scale_ref_26;

Local_S4B_Gross_BCurr_t      = s4b_mand_26_bcurr * trunk_scale_t;
Local_S4B_Reactive_BCurr_t   = Local_S4B_Gross_BCurr_t .* react_sh_t;
Local_S4B_Preventive_BCurr_t = Local_S4B_Gross_BCurr_t - Local_S4B_Reactive_BCurr_t;

Local_HC_Civic_BCurr_t = hc_mand_26_bcurr * (Eq.Wage_Index_t(:) / Cfg.wage_idx_26) .* max(0.80, 1.0 + 0.14 * tau_60_from26);

Local_Gross_Mandate_BCurr_t  = Local_S4B_Gross_BCurr_t + Local_HC_Civic_BCurr_t;
Crown_RevShare_Grant_BCurr_t = Local_Gross_Mandate_BCurr_t .* rev_sh_t;
Local_Rates_Bill_BCurr_t     = Local_Gross_Mandate_BCurr_t - Crown_RevShare_Grant_BCurr_t;

% UAGC vs. Ad-Valorem Property / Unimproved-Land LVT Split (anchored to uagc_sh_26 at Year 2026):
pre_uagc_drift = min(1.30, max(0.88, 1.0 + 0.18 * tau_60_from26));
if is_reform
    lvt_ramp_t    = min(1.0, max(0.0, t_from_launch / max(1.0, Cfg.T_ramp_LVT_yrs)));
    base_launch_u = min(1.30, max(0.88, 1.0 + 0.18 * ((track_launch_yr - 2026.0) / 60.0)));
    uagc_mult_t   = (Years <= track_launch_yr) .* pre_uagc_drift ...
                  + (Years >  track_launch_yr) .* (base_launch_u * (1.0 - 0.85 * lvt_ramp_t));
    lvt_land_sh_t = 0.25 + 0.75 * lvt_ramp_t;
else
    uagc_mult_t   = pre_uagc_drift;
    lvt_land_sh_t = 0.25 * ones(size(Years));
end
uagc_sh_t             = min(0.95, Cfg.uagc_sh_26 * uagc_mult_t);
UAGC_Bill_BCurr_t     = Local_Rates_Bill_BCurr_t .* uagc_sh_t;
Prop_LVT_Bill_BCurr_t = Local_Rates_Bill_BCurr_t - UAGC_Bill_BCurr_t;

Rates_Per_HH_Nat_t   = (1000.0 * Local_Rates_Bill_BCurr_t) ./ Cfg.HH_Count_M_t;
UAGC_Per_HH_Nat_t    = (1000.0 * UAGC_Bill_BCurr_t)        ./ Cfg.HH_Count_M_t;
PropLVT_Per_HH_Nat_t = Rates_Per_HH_Nat_t - UAGC_Per_HH_Nat_t;

Rates_Per_HH_Reg_TxN   = Rates_Per_HH_Nat_t   * Cfg.iota_reg_row;
UAGC_Per_HH_Reg_TxN    = UAGC_Per_HH_Nat_t    * Cfg.iota_reg_row;
PropLVT_Per_HH_Reg_TxN = PropLVT_Per_HH_Nat_t * Cfg.iota_reg_row;

q1_ahc_inc_t                  = Cfg.q1_ahc_inc_26_curr * (Eq.Wage_Index_t(:) / Cfg.wage_idx_26);
UAGC_Burden_Q1_PctAHC_Reg_TxN = 100.0 * (UAGC_Per_HH_Reg_TxN ./ q1_ahc_inc_t);
UAGC_Burden_Q1_PctAHC_Nat_t   = 100.0 * (UAGC_Per_HH_Nat_t   ./ q1_ahc_inc_t);
Total_Rates_Q1_PctAHC_Reg_TxN = 100.0 * (Rates_Per_HH_Reg_TxN ./ q1_ahc_inc_t);
Total_Rates_Q1_PctAHC_Nat_t   = 100.0 * (Rates_Per_HH_Nat_t   ./ q1_ahc_inc_t);

% Housing supply elasticity delta_H unlock relative to 2026 baseline:
bl_clear_frac_t     = (bl_26_sh - bl_sh_t) / max(0.05, bl_26_sh - bl_tgt_sh);
rev_inc_t           = max(0.0, rev_sh_t - rev_sh_0);
deltaH_mult_nat_t   = max(0.75, 1.0 + 0.26 * max(0.0, bl_clear_frac_t) + 0.35 * rev_inc_t - 0.14 * max(0.0, bl_sh_t - bl_26_sh));
delta_H_Eff_Reg_TxN = deltaH_mult_nat_t * Cfg.delta_H_0_row;

Rates_Per_HH_4Reg_Tx4             = Aggregate_Rural_Regions(Rates_Per_HH_Reg_TxN,          Topo, 'mean4',   2);
Rates_Per_HH_Report6_Tx6          = Aggregate_Rural_Regions(Rates_Per_HH_Reg_TxN,          Topo, 'report6', 2);
UAGC_Burden_Q1_PctAHC_Report6_Tx6 = Aggregate_Rural_Regions(UAGC_Burden_Q1_PctAHC_Reg_TxN, Topo, 'report6', 2);

S = struct();
S.Is_Reform                         = logical(is_reform);
S.Has_Coalition_Shock               = logical(has_coal_shk);
S.Track_Launch_Year                 = track_launch_yr;
S.RegimeCode                        = Eq.RegimeCode;
S.Backlog_Pct_t                     = bl_pct_t;
S.Delivery_Efficiency_t             = deliv_eff_t;
S.Reactive_Share_S4B_t              = react_sh_t;
S.Crown_RevShare_t                  = rev_sh_t;
S.UAGC_Share_Of_Rates_t             = uagc_sh_t;
S.LVT_Unimproved_Land_Share_t       = lvt_land_sh_t;
S.Local_Gross_Mandate_BCurr_t       = Local_Gross_Mandate_BCurr_t;
S.Local_S4B_Gross_BCurr_t           = Local_S4B_Gross_BCurr_t;
S.Local_S4B_Preventive_BCurr_t      = Local_S4B_Preventive_BCurr_t;
S.Local_S4B_Reactive_BCurr_t        = Local_S4B_Reactive_BCurr_t;
S.Local_HC_Civic_BCurr_t            = Local_HC_Civic_BCurr_t;
S.Crown_RevShare_Grant_BCurr_t      = Crown_RevShare_Grant_BCurr_t;
S.Local_Rates_Bill_BCurr_t          = Local_Rates_Bill_BCurr_t;
S.Local_Rates_PctGDP_t              = 100.0 * (Local_Rates_Bill_BCurr_t ./ Eq.Y_SNA_BCurr_t(:));
S.UAGC_Bill_BCurr_t                 = UAGC_Bill_BCurr_t;
S.Prop_LVT_Bill_BCurr_t             = Prop_LVT_Bill_BCurr_t;
S.Rates_Per_HH_Reg_TxN              = Rates_Per_HH_Reg_TxN;
S.Rates_Per_HH_4Reg_Tx4             = Rates_Per_HH_4Reg_Tx4;
S.Rates_Per_HH_Report6_Tx6          = Rates_Per_HH_Report6_Tx6;
S.Rates_Per_HH_Nat_t                = Rates_Per_HH_Report6_Tx6(:, 1);
S.Rates_Per_HH_Urban_t              = Rates_Per_HH_Report6_Tx6(:, 5);
S.Rates_Per_HH_Rural_t              = Rates_Per_HH_Report6_Tx6(:, 6);
S.UAGC_Per_HH_Reg_TxN               = UAGC_Per_HH_Reg_TxN;
S.UAGC_Per_HH_Nat_t                 = UAGC_Per_HH_Nat_t;
S.PropLVT_Per_HH_Reg_TxN            = PropLVT_Per_HH_Reg_TxN;
S.PropLVT_Per_HH_Nat_t              = PropLVT_Per_HH_Nat_t;
S.UAGC_Burden_Q1_PctAHC_Reg_TxN     = UAGC_Burden_Q1_PctAHC_Reg_TxN;
S.UAGC_Burden_Q1_PctAHC_Report6_Tx6 = UAGC_Burden_Q1_PctAHC_Report6_Tx6;
S.UAGC_Burden_Q1_PctAHC_Nat_t       = UAGC_Burden_Q1_PctAHC_Nat_t;
S.Total_Rates_Q1_PctAHC_Reg_TxN     = Total_Rates_Q1_PctAHC_Reg_TxN;
S.Total_Rates_Q1_PctAHC_Nat_t       = Total_Rates_Q1_PctAHC_Nat_t;
S.delta_H_Unlock_Mult_Nat_t         = deltaH_mult_nat_t;
S.delta_H_Effective_Reg_TxN         = delta_H_Eff_Reg_TxN;
end

function v = get_bool_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = logical(S.(fn));
else
    v = logical(defv);
end
end

function v = get_num_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = double(S.(fn)(1));
else
    v = double(defv);
end
end

function s = get_str_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = defv;
end
end

function sub = get_struct_opt(S, fn)
if isstruct(S) && isfield(S, fn) && isstruct(S.(fn))
    sub = S.(fn);
else
    sub = struct();
end
end
