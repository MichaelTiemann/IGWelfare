function Ledger = Compute_Migration_Disruption_Ledger(PolState, BaseState, Opts)
%% READ-ONLY FORCED vs. OPPORTUNITY LIFECYCLE MIGRATION TELEMETRY LEDGER (WAVE M4)
% File: src/ledgers/Compute_Migration_Disruption_Ledger.m
% Pure downstream telemetry adapter keyed by semantic seam_id ('Launch', 'PreParenting',
% 'Midlife', optional 'EmptyNest', and terminal 'Retirement'):
%   - Zero mutation of Params, V, Policy, StationaryDist, or jequaloneDist
%   - Zero magic numbers (100% YAML / Params / solved-state routed)
%   - Exact Push (Forced / Displacement) + Pull (Opportunity) == Incremental Movers (< 1e-14)
%   - Dynamic Retirement (Jr_int) tracking across C78 sweeps with matched-age stay valuation

if nargin < 2 || isempty(BaseState)
    BaseState = PolState;
end
if nargin < 3 || isempty(Opts)
    Opts = struct();
end

PolState  = normalize_migration_state_view(PolState);
BaseState = normalize_migration_state_view(BaseState);

P_pol   = PolState.Params;
P_ss0   = BaseState.Params;
Regions = P_pol.Regions;
N_reg   = numel(Regions);
off_reg = ~eye(N_reg);

if has_gender_ptype_slices(PolState, Regions) && has_gender_ptype_slices(BaseState, Regions)
    Ledger = eval_gendered_migration_disruption_ledger(PolState, BaseState, Opts, Regions, N_reg, off_reg);
    return;
end

if isfield(Opts, 'Override_Annual_Model_GDP0') && ~isempty(Opts.Override_Annual_Model_GDP0)
    y_gdp_ann_ss0 = double(Opts.Override_Annual_Model_GDP0);
else
    y_gdp_ann_ss0 = compute_annual_gdp_per_adult(BaseState);
end
gdp_bcurr     = double(P_pol.GDP_Base_Billions);
ce_bcurr_sc   = double(P_pol.CE_Monetary_Scale_Nat);

% Resolve union of active semantic seams across PolState and BaseState in canonical lifecycle order
pol_plan = resolve_state_seam_plan(PolState);
ss0_plan = resolve_state_seam_plan(BaseState);

inc_launch = pol_plan.Launch_Mass_Flow_Enabled || ss0_plan.Launch_Mass_Flow_Enabled ...
    || (isfield(Opts, 'Include_Launch') && logical(Opts.Include_Launch));

int_ids = {};
for k = 1:numel(P_pol.Mig_Seam_Order)
    sid = P_pol.Mig_Seam_Order{k};
    in_pol = any(strcmp(pol_plan.Active_Seam_IDs, sid));
    in_ss0 = any(strcmp(ss0_plan.Active_Seam_IDs, sid));
    if in_pol || in_ss0
        int_ids{end + 1} = sid; %#ok<AGROW>
    end
end

if inc_launch
    seam_ids = [{'Launch'}, int_ids];
else
    seam_ids = int_ids;
end
n_seams = numel(seam_ids);

BySeam      = struct();
j_ss0_col   = zeros(n_seams, 1);
j_pol_col   = zeros(n_seams, 1);
age_ss0_col = zeros(n_seams, 1);
age_pol_col = zeros(n_seams, 1);
mov_ss0_col = zeros(n_seams, 1);
mov_pol_col = zeros(n_seams, 1);
d_mov_col   = zeros(n_seams, 1);
net_psh_col = zeros(n_seams, 1);
net_pll_col = zeros(n_seams, 1);
ind_tot_col = zeros(n_seams, 1);
ind_psh_col = zeros(n_seams, 1);
ind_pll_col = zeros(n_seams, 1);
pec_pct_col = zeros(n_seams, 1);
pec_bcr_col = zeros(n_seams, 1);
dis_ce_col  = zeros(n_seams, 1);
opt_ce_col  = zeros(n_seams, 1);
qh_reg_col  = zeros(n_seams, 1);
qh_sqz_col  = zeros(n_seams, 1);
haz_trp_col = zeros(n_seams, 1);
haz_ret_col    = zeros(n_seams, 1);
haz_hrc_pct    = zeros(n_seams, 1);
haz_hrc_bcr    = zeros(n_seams, 1);
oe_pop_ss0_col = zeros(n_seams, 1);
oe_pop_pol_col = zeros(n_seams, 1);
wh_pen_col     = zeros(n_seams, 1);

for s_idx = 1:n_seams
    sid = seam_ids{s_idx};
    if strcmp(sid, 'Launch')
        S_out = eval_launch_seam_telemetry(PolState, BaseState, Regions, N_reg, off_reg, gdp_bcurr, ce_bcurr_sc);
    else
        S_out = eval_internal_seam_telemetry(sid, PolState, BaseState, Regions, N_reg, off_reg, ...
            y_gdp_ann_ss0, gdp_bcurr, ce_bcurr_sc);
    end
    BySeam.(sid) = S_out;

    j_ss0_col(s_idx)   = S_out.j_idx_SS0;
    j_pol_col(s_idx)   = S_out.j_idx_Pol;
    age_ss0_col(s_idx) = S_out.Grid_Age_Yrs_SS0;
    age_pol_col(s_idx) = S_out.Grid_Age_Yrs_Pol;
    mov_ss0_col(s_idx) = 100.0 * S_out.Gross_Mover_Share_Cohort_SS0;
    mov_pol_col(s_idx) = 100.0 * S_out.Gross_Mover_Share_Cohort_Pol;
    d_mov_col(s_idx)   = 100.0 * S_out.Delta_Mover_Share_Cohort;
    net_psh_col(s_idx) = 100.0 * S_out.Net_Push_Wedge_Cohort;
    net_pll_col(s_idx) = 100.0 * S_out.Net_Pull_Wedge_Cohort;
    ind_tot_col(s_idx) = 100.0 * S_out.Gross_Induced_Movers_Cohort;
    ind_psh_col(s_idx) = 100.0 * S_out.Induced_Push_Cohort;
    ind_pll_col(s_idx) = 100.0 * S_out.Induced_Pull_Cohort;
    pec_pct_col(s_idx) = S_out.Pecuniary_Friction_PctGDP;
    pec_bcr_col(s_idx) = S_out.Pecuniary_Friction_BCurr_Yr;
    dis_ce_col(s_idx)  = S_out.Disruption_Cost_Pop_CE_Pct;
    opt_ce_col(s_idx)  = S_out.Option_Value_Lift_Pop_CE_Pct;
    qh_reg_col(s_idx)  = S_out.Present_Bias_Regret_CE_Pct;
    qh_sqz_col(s_idx)  = S_out.QH_Arrival_Stay_Squeeze_Pop_CE_Pct;
    haz_trp_col(s_idx) = 100.0 * S_out.Trapped_Hazard_Share;
    haz_ret_col(s_idx)    = S_out.Hazard_Retreat_Mover_Pop_Share;
    haz_hrc_pct(s_idx)    = S_out.Hazard_Exit_Haircut_PctGDP;
    haz_hrc_bcr(s_idx)    = S_out.Hazard_Exit_Haircut_BCurr_Yr;
    oe_pop_ss0_col(s_idx) = S_out.OE_Return_Pop_Flow_SS0;
    oe_pop_pol_col(s_idx) = S_out.OE_Return_Pop_Flow_Pol;
    wh_pen_col(s_idx)     = S_out.Whanau_Buffer_Penalty_CE_Pct;
end

num_mat = [j_ss0_col, j_pol_col, age_ss0_col, age_pol_col, ...
           mov_ss0_col, mov_pol_col, d_mov_col, net_psh_col, net_pll_col, ...
           ind_tot_col, ind_psh_col, ind_pll_col, ...
           pec_pct_col, pec_bcr_col, dis_ce_col, opt_ce_col, qh_reg_col, haz_trp_col];

var_names = {'j_SS0', 'j_Pol', 'Age_SS0_Yrs', 'Age_Pol_Yrs', ...
             'Gross_Movers_SS0_Pct', 'Gross_Movers_Pol_Pct', 'Delta_Movers_pp', ...
             'Net_Push_Wedge_pp', 'Net_Pull_Wedge_pp', ...
             'Induced_Movers_Pct', 'Induced_Push_Pct', 'Induced_Pull_Pct', ...
             'Pecuniary_Friction_PctGDP', 'Pecuniary_Friction_BCurr_Yr', ...
             'Disruption_Pop_CE_Pct', 'Option_Lift_Pop_CE_Pct', ...
             'QH_Regret_CE_Pct', 'Trapped_Hazard_Pct'};

if n_seams > 0
    T_Summary = array2table(num_mat, 'RowNames', seam_ids(:), 'VariableNames', var_names);
else
    T_Summary = array2table(zeros(0, numel(var_names)), 'VariableNames', var_names);
end

sh_ss0 = Resolve_Effective_HH_Pop_Shares(P_ss0, BaseState.StationaryDist);
sh_pol = Resolve_Effective_HH_Pop_Shares(P_pol, PolState.StationaryDist);
[nc_sh_ss0, nc_nat_ss0, nc_on_ss0] = extract_newcomer_phase2_shares(BaseState, N_reg);
[nc_sh_pol, nc_nat_pol, nc_on_pol] = extract_newcomer_phase2_shares(PolState,  N_reg);
[qh_on_ss0, qh_beta_ss0] = extract_launch_qh_bundle(BaseState, sh_ss0, zeros(N_reg, 1));
[qh_on_pol, qh_beta_pol] = extract_launch_qh_bundle(PolState,  sh_pol, zeros(N_reg, 1));
[hz_on_ss0, hz_lam_ss0, hz_reg_ss0, hz_nat_ss0] = extract_hazard_retreat_population_stats(BaseState, Regions, N_reg, sh_ss0);
[hz_on_pol, hz_lam_pol, hz_reg_pol, hz_nat_pol] = extract_hazard_retreat_population_stats(PolState,  Regions, N_reg, sh_pol);
[oe_on_ss0, oe_em0_ss0, oe_cum_ss0, oe_reg_ss0, oe_domT_ss0] = extract_oe_diaspora_aggregate_stats(BaseState, N_reg);
[oe_on_pol, oe_em0_pol, oe_cum_pol, oe_reg_pol, oe_domT_pol] = extract_oe_diaspora_aggregate_stats(PolState,  N_reg);

Aggregate = struct( ...
    'HH_Pop_Shares_SS0',                      sh_ss0(:)', ...
    'HH_Pop_Shares_Pol',                      sh_pol(:)', ...
    'Delta_HH_Pop_Shares',                    (sh_pol(:) - sh_ss0(:))', ...
    'Newcomer_Ramp_Enabled_SS0',              nc_on_ss0, ...
    'Newcomer_Ramp_Enabled_Pol',              nc_on_pol, ...
    'Newcomer_Share_Phase2_Reg_SS0',          nc_sh_ss0(:)', ...
    'Newcomer_Share_Phase2_Reg_Pol',          nc_sh_pol(:)', ...
    'Newcomer_Share_Phase2_Reg',              nc_sh_pol(:)', ...
    'Newcomer_Share_Phase2_Nat_SS0',          nc_nat_ss0, ...
    'Newcomer_Share_Phase2_Nat_Pol',          nc_nat_pol, ...
    'Seam1_QH_Bias_Enabled_SS0',              qh_on_ss0, ...
    'Seam1_QH_Bias_Enabled_Pol',              qh_on_pol, ...
    'Seam1_QH_Beta_SS0',                      qh_beta_ss0, ...
    'Seam1_QH_Beta_Pol',                      qh_beta_pol, ...
    'Hazard_Retreat_Enabled_SS0',             hz_on_ss0, ...
    'Hazard_Retreat_Enabled_Pol',             hz_on_pol, ...
    'Hazard_Buyout_Recovery_Share_SS0',       hz_lam_ss0, ...
    'Hazard_Buyout_Recovery_Share_Pol',       hz_lam_pol, ...
    'Trapped_Hazard_Pop_Share_Reg_SS0',       hz_reg_ss0(:)', ...
    'Trapped_Hazard_Pop_Share_Reg_Pol',       hz_reg_pol(:)', ...
    'Trapped_Hazard_Pop_Share_Nat_SS0',       hz_nat_ss0, ...
    'Trapped_Hazard_Pop_Share_Nat_Pol',       hz_nat_pol, ...
    'Total_Hazard_Retreat_Movers_Pop_Share',  sum(haz_ret_col), ...
    'Total_Hazard_Exit_Haircut_PctGDP',       sum(haz_hrc_pct), ...
    'Total_Hazard_Exit_Haircut_BCurr_Yr',     sum(haz_hrc_bcr), ...
    'OE_Return_Migration_Enabled_SS0',        oe_on_ss0, ...
    'OE_Return_Migration_Enabled_Pol',        oe_on_pol, ...
    'OE_Init_Emig_Cohort_Share_SS0',          oe_em0_ss0, ...
    'OE_Init_Emig_Cohort_Share_Pol',          oe_em0_pol, ...
    'OE_Cumulative_Return_Share_Of_Emig_SS0', oe_cum_ss0, ...
    'OE_Cumulative_Return_Share_Of_Emig_Pol', oe_cum_pol, ...
    'OE_Cumulative_Return_By_Reg_SS0',        oe_reg_ss0(:)', ...
    'OE_Cumulative_Return_By_Reg_Pol',        oe_reg_pol(:)', ...
    'OE_Native_Dom_Share_Terminal_SS0',       oe_domT_ss0, ...
    'OE_Native_Dom_Share_Terminal_Pol',       oe_domT_pol, ...
    'Total_OE_Return_Pop_Share_SS0',          sum(oe_pop_ss0_col), ...
    'Total_OE_Return_Pop_Share_Pol',          sum(oe_pop_pol_col), ...
    'Total_Pecuniary_Friction_PctGDP',        sum(pec_pct_col), ...
    'Total_Pecuniary_Friction_BCurr_Yr',      sum(pec_bcr_col), ...
    'Total_Disruption_Pop_CE_Pct',            sum(dis_ce_col), ...
    'Total_Disruption_BCurr_Yr',              ce_bcurr_sc * sum(dis_ce_col), ...
    'Whanau_Buffer_Penalty_CE_Pct',           sum(wh_pen_col), ...
    'Total_Whanau_Buffer_Penalty_Pop_CE_Pct', sum(wh_pen_col), ...
    'Total_Whanau_Buffer_Penalty_BCurr_Yr',   ce_bcurr_sc * sum(wh_pen_col), ...
    'Present_Bias_Regret_CE_Pct',             sum(qh_reg_col), ...
    'Total_Present_Bias_Regret_Pop_CE_Pct',   sum(qh_reg_col), ...
    'Total_Present_Bias_Regret_BCurr_Yr',     ce_bcurr_sc * sum(qh_reg_col), ...
    'QH_PreParenting_Stay_Squeeze_Pop_CE_Pct',sum(qh_sqz_col), ...
    'Total_Option_Lift_Pop_CE_Pct',           sum(opt_ce_col), ...
    'Total_Option_Lift_BCurr_Yr',             ce_bcurr_sc * sum(opt_ce_col), ...
    'Total_Induced_Push_pp_Sum',             sum(ind_psh_col), ...
    'Total_Induced_Pull_pp_Sum',             sum(ind_pll_col), ...
    'Total_Induced_Movers_pp_Sum',           sum(ind_tot_col));

Ledger = struct( ...
    'Profile_ID',        P_pol.Profile_ID, ...
    'Currency_ISO',      P_pol.Currency_ISO, ...
    'Regions',           {Regions}, ...
    'Seam_IDs',          {seam_ids}, ...
    'Annual_Model_GDP0', y_gdp_ann_ss0, ...
    'BySeam',            BySeam, ...
    'Aggregate',         Aggregate, ...
    'Table_SeamSummary', T_Summary);
if isfield(Opts, 'Override_Annual_Model_GDP0') && ~isempty(Opts.Override_Annual_Model_GDP0)
    Ledger = attach_seam_alias_fields(Ledger);
end
end

%% ========================================================================
%  INTERNAL PURE TELEMETRY HELPERS (ZERO MUTATION, ZERO MAGIC NUMBERS)
%% ========================================================================
function Plan = resolve_state_seam_plan(State)
if isfield(State, 'Policy') && isstruct(State.Policy) && isfield(State.Policy, 'MigSeamPlan')
    Plan = State.Policy.MigSeamPlan;
else
    Plan = Resolve_Migration_Seam_Indices(State.Params);
end
end

function S_out = eval_launch_seam_telemetry(PolState, BaseState, Regions, N_reg, off_reg, gdp_bcurr, ce_bcurr_sc)
P_pol = PolState.Params;
P_ss0 = BaseState.Params;

[F_full_pol, M_dom_pol, w_par_pol] = extract_launch_flows(PolState, N_reg);
[F_full_ss0, M_dom_ss0, ~]         = extract_launch_flows(BaseState, N_reg);

mewj_1_pol  = double(gather(P_pol.mewj(1)));
ann_fac_pol = mewj_1_pol / double(P_pol.dt);

% Off-diagonal domestic + Abroad emigration (column N_reg + 1)
off_full = [off_reg, true(N_reg, 1)];
mov_pol  = sum(F_full_pol(off_full));
mov_ss0  = sum(F_full_ss0(off_full));
dF_full  = F_full_pol - F_full_ss0;
dM_dom   = M_dom_pol  - M_dom_ss0;

% Matched-newborn expected value change in origin region r classifies Push vs. Pull
ev1_pol = zeros(N_reg, 1);
ev1_ss0 = zeros(N_reg, 1);
for r = 1:N_reg
    ht   = ['HH_', Regions{r}];
    v_p  = double(gather(PolState.V.(ht)(:, :, :, :, 1)));
    v_0  = double(gather(BaseState.V.(ht)(:, :, :, :, 1)));
    jd_0 = double(gather(BaseState.jequaloneDist.(ht)));
    fin  = isfinite(v_p) & isfinite(v_0);
    wt   = jd_0(fin);
    den  = max(1e-15, sum(wt));
    ev1_pol(r) = sum(v_p(fin) .* wt) / den;
    ev1_ss0(r) = sum(v_0(fin) .* wt) / den;
end

is_push_r = ((ev1_pol - ev1_ss0) < -1e-12);
push_mask = repmat(is_push_r, [1, N_reg + 1]) & off_full;
pull_mask = (~repmat(is_push_r, [1, N_reg + 1])) & off_full;

dF_pos  = max(0.0, dF_full);
ind_psh = sum(dF_pos(push_mask));
ind_pll = sum(dF_pos(pull_mask));
ind_tot = ind_psh + ind_pll;

net_psh = sum(dF_full(push_mask));
net_pll = sum(dF_full(pull_mask));
d_mov   = mov_pol - mov_ss0;

net_in_pol = (sum(M_dom_pol, 1)' - sum(M_dom_pol, 2))';
net_in_ss0 = (sum(M_dom_ss0, 1)' - sum(M_dom_ss0, 2))';

[qh_on_pol, beta_qh_pol, qh_reg_v_pol, qh_ev0_v_pol, qh_kl_pol] = extract_launch_qh_bundle(PolState, w_par_pol, ev1_pol);
if qh_on_pol
    qh_reg_coh = 100.0 * (qh_reg_v_pol / max(1e-12, abs(qh_ev0_v_pol)));
    qh_reg_pop = mewj_1_pol * qh_reg_coh;
else
    qh_reg_coh = 0.0;
    qh_reg_pop = 0.0;
end

S_out = struct( ...
    'Seam_ID',                      'Launch', ...
    'j_idx_SS0',                    1, ...
    'j_idx_Pol',                    1, ...
    'Grid_Age_Yrs_SS0',             double(P_ss0.Adult_Launch_Age_Yrs), ...
    'Grid_Age_Yrs_Pol',             double(P_pol.Adult_Launch_Age_Yrs), ...
    'Cohort_Flow_Dom_SS0',          M_dom_ss0, ...
    'Cohort_Flow_Dom_Pol',          M_dom_pol, ...
    'Delta_Cohort_Flow_Dom',        dM_dom, ...
    'Full_Launch_Flow_SS0',         F_full_ss0, ...
    'Full_Launch_Flow_Pol',         F_full_pol, ...
    'Delta_Full_Launch_Flow',       dF_full, ...
    'Annual_Pop_Flow_Dom_Pol',      ann_fac_pol .* M_dom_pol, ...
    'Origin_Parent_Shares_Pol',     w_par_pol(:)', ...
    'Abroad_Emig_Share_SS0',        sum(F_full_ss0(:, N_reg + 1)), ...
    'Abroad_Emig_Share_Pol',        sum(F_full_pol(:, N_reg + 1)), ...
    'Net_Inflow_Dom_SS0',           net_in_ss0, ...
    'Net_Inflow_Dom_Pol',           net_in_pol, ...
    'Delta_Net_Inflow_Dom',         net_in_pol - net_in_ss0, ...
    'Gross_Mover_Share_Cohort_SS0', mov_ss0, ...
    'Gross_Mover_Share_Cohort_Pol', mov_pol, ...
    'Delta_Mover_Share_Cohort',     d_mov, ...
    'Net_Push_Wedge_Cohort',        net_psh, ...
    'Net_Pull_Wedge_Cohort',        net_pll, ...
    'Gross_Induced_Movers_Cohort',  ind_tot, ...
    'Induced_Push_Cohort',          ind_psh, ...
    'Induced_Pull_Cohort',          ind_pll, ...
    'Induced_Push_Share',           ind_psh / max(1e-15, ind_tot), ...
    'Induced_Pull_Share',           ind_pll / max(1e-15, ind_tot), ...
    'Pecuniary_Friction_Model_Ann', 0.0, ...
    'Pecuniary_Friction_PctGDP',    0.0, ...
    'Pecuniary_Friction_BCurr_Yr',  0.0 * gdp_bcurr, ...
    'Disruption_Cost_Cohort_CE_Pct',0.0, ...
    'Disruption_Cost_Pop_CE_Pct',   0.0, ...
    'Disruption_Cost_BCurr_Yr',     0.0 * ce_bcurr_sc, ...
    'Option_Value_Lift_Cohort_CE_Pct', 0.0, ...
    'Option_Value_Lift_Pop_CE_Pct',        0.0, ...
    'Whanau_Buffer_Penalty_Cohort_CE_Pct',    0.0, ...
    'Whanau_Buffer_Penalty_CE_Pct',           0.0, ...
    'Whanau_Buffer_Penalty_BCurr_Yr',         0.0 * ce_bcurr_sc, ...
    'Seam1_QH_Bias_Enabled_Pol',              qh_on_pol, ...
    'Seam1_QH_Beta_Pol',                      beta_qh_pol, ...
    'Launch_QH_KL_Div_Cohort_Mean',           qh_kl_pol, ...
    'Present_Bias_Regret_Cohort_CE_Pct',      qh_reg_coh, ...
    'Present_Bias_Regret_CE_Pct',             qh_reg_pop, ...
    'Present_Bias_Regret_BCurr_Yr',           ce_bcurr_sc * qh_reg_pop, ...
    'QH_Arrival_Stay_Squeeze_Cohort_CE_Pct',  0.0, ...
    'QH_Arrival_Stay_Squeeze_Pop_CE_Pct',     0.0, ...
    'Trapped_Hazard_Share',                   0.0, ...
    'Trapped_Hazard_Cond_Share',              0.0, ...
    'Hazard_PreSeam_Cohort_Share',            0.0, ...
    'Hazard_Retreat_Mover_Share_Cohort',      0.0, ...
    'Hazard_Retreat_Mover_Pop_Share',         0.0, ...
    'Stranded_Infeasible_Hazard_Share',       0.0, ...
    'Hazard_Exit_Haircut_PctGDP',             0.0, ...
    'Hazard_Exit_Haircut_BCurr_Yr',           0.0 * gdp_bcurr, ...
    'OE_Return_Inflow_Share',                 0.0, ...
    'OE_Return_Inflow_Share_SS0',             0.0, ...
    'Delta_OE_Return_Inflow_Share',           0.0, ...
    'OE_Conditional_Return_Share_Pol',        0.0, ...
    'OE_Conditional_Return_Share_SS0',        0.0, ...
    'OE_Return_Flow_Reg_Pol',                 zeros(1, N_reg), ...
    'OE_Return_Flow_Reg_SS0',                 zeros(1, N_reg), ...
    'OE_Return_Pop_Flow_Pol',                 0.0, ...
    'OE_Return_Pop_Flow_SS0',                 0.0);
end

function [F_full, M_dom, w_par] = extract_launch_flows(State, N_reg)
IG = State.IG_Diagnostics;
if isfield(IG, 'Origin_Parent_Shares') && numel(IG.Origin_Parent_Shares) == N_reg
    w_par = double(gather(IG.Origin_Parent_Shares(:)));
else
    w_par = Resolve_Effective_HH_Pop_Shares(State.Params, State.StationaryDist);
end
w_par = w_par / max(1e-15, sum(w_par));

if isfield(IG, 'Launch_Flow_Full') && isequal(size(IG.Launch_Flow_Full), [N_reg, N_reg + 1])
    F_full = double(gather(IG.Launch_Flow_Full));
else
    Pi_ext = double(gather(IG.MigrationMatrix_DomExt));
    F_full = w_par .* Pi_ext;
end
F_full = F_full / max(1e-15, sum(F_full(:)));

if isfield(IG, 'Launch_Flow_Dom_Reg') && isequal(size(IG.Launch_Flow_Dom_Reg), [N_reg, N_reg])
    M_dom = double(gather(IG.Launch_Flow_Dom_Reg));
else
    F_dom = F_full(:, 1:N_reg);
    M_dom = F_dom / max(1e-15, sum(F_dom(:)));
end
end

function S_out = eval_internal_seam_telemetry(sid, PolState, BaseState, Regions, N_reg, off_reg, ...
    y_gdp_ann_ss0, gdp_bcurr, ce_bcurr_sc)

[has_pol, Meta_pol, pre_pol, j_pol, age_pol] = get_seam_state_bundle(sid, PolState, Regions, N_reg);
[has_ss0, Meta_ss0, pre_ss0, j_ss0, age_ss0] = get_seam_state_bundle(sid, BaseState, Regions, N_reg);

if ~has_pol
    j_pol   = j_ss0;
    age_pol = age_ss0;
end
if ~has_ss0
    j_ss0   = j_pol;
    age_ss0 = age_pol;
end

ref_hh   = ['HH_', Regions{1}];
n_a_vec  = PolState.n_a.(ref_hh);
n_a1     = n_a_vec(1);
n_h      = n_a_vec(2);
n_th     = n_a_vec(3);
N_z      = prod(PolState.n_z.(ref_hh));
a_all    = double(gather(PolState.a_grid.(ref_hh)));
h_vec    = reshape(a_all((n_a1 + 1):(n_a1 + n_h)), [1, n_h, 1, 1]);

if has_pol && has_ss0
    n_th_sl = max(Meta_pol.n_th_slice, Meta_ss0.n_th_slice);
elseif has_pol
    n_th_sl = Meta_pol.n_th_slice;
elseif has_ss0
    n_th_sl = Meta_ss0.n_th_slice;
else
    n_th_sl = 1;
end

M_coh_pol  = zeros(N_reg, N_reg);
M_coh_ss0  = zeros(N_reg, N_reg);
pec_coh    = 0.0;
dis_coh    = 0.0;
ev_stay_p      = 0.0;
ev_mig_p       = 0.0;
ev_mig_nw_p    = 0.0;
m_orig_p_vec   = zeros(N_reg, 1);
ev_stay_orig_p = zeros(N_reg, 1);
haz_pre_coh    = 0.0;
haz_trp_coh    = 0.0;
haz_ret_coh    = 0.0;
haz_str_coh    = 0.0;
haz_hair_coh   = 0.0;
retreat_pol_on = has_pol && isfield(Meta_pol, 'Has_Hazard_Retreat') && logical(Meta_pol.Has_Hazard_Retreat);
lam_pol        = 1.0;
if retreat_pol_on && isfield(Meta_pol, 'Hazard_Buyout_Recovery_Share')
    lam_pol = double(Meta_pol.Hazard_Buyout_Recovery_Share);
end
ind_psh    = 0.0;
ind_pll    = 0.0;
net_psh    = 0.0;
net_pll    = 0.0;

j_ref = min(PolState.Params.J, max(1, j_ss0));

for r_orig = 1:N_reg
    ht = ['HH_', Regions{r_orig}];
    w_p_4d = collapse_th_slice(pre_pol{r_orig}, n_a1, n_h, n_th, N_z, n_th_sl);
    w_0_4d = collapse_th_slice(pre_ss0{r_orig}, n_a1, n_h, n_th, N_z, n_th_sl);

    if has_pol
        OM_p   = Meta_pol.Origin.(ht);
        P_p_5d = OM_p.Choice_Prob;
        V_st_p = OM_p.V_Stay_Origin;
        V_mg_p = OM_p.V_Mig_Origin;
        if size(V_st_p, 3) == 1 && n_th_sl > 1
            V_st_p = repmat(V_st_p, [1, 1, n_th_sl, 1]);
            V_mg_p = repmat(V_mg_p, [1, 1, n_th_sl, 1]);
        end
        m_orig_p_vec(r_orig)   = sum(w_p_4d(:));
        ev_stay_orig_p(r_orig) = sum(w_p_4d(:) .* V_st_p(:));
        ev_stay_p = ev_stay_p + ev_stay_orig_p(r_orig);
        ev_mig_p  = ev_mig_p  + sum(w_p_4d(:) .* V_mg_p(:));
        if isfield(Meta_pol, 'Has_Newcomer_Whanau_Wedge') && logical(Meta_pol.Has_Newcomer_Whanau_Wedge) && ...
           isfield(OM_p, 'V_Mig_NoWhanauLoss')
            V_nw_p = OM_p.V_Mig_NoWhanauLoss;
            if size(V_nw_p, 3) == 1 && n_th_sl > 1
                V_nw_p = repmat(V_nw_p, [1, 1, n_th_sl, 1]);
            end
            ev_mig_nw_p = ev_mig_nw_p + sum(w_p_4d(:) .* V_nw_p(:));
        else
            ev_mig_nw_p = ev_mig_nw_p + sum(w_p_4d(:) .* V_mg_p(:));
        end
        tau_tx    = Meta_pol.Housing_Tx_Cost_Rate;
        Q_orig    = Meta_pol.Q_vec(r_orig);
        K_pec     = Meta_pol.Pecuniary_Move_Cost_Reg;
        Psi_dis   = Meta_pol.Disruption_Utility_Reg;
    else
        P_p_5d  = build_identity_choice_prob(n_a1, n_h, n_th_sl, N_z, N_reg, r_orig);
        V_st_fb = extract_v_slice_at_age(PolState.V.(ht), n_a1, n_h, n_th_sl, N_z, j_pol);
        m_orig_p_vec(r_orig)   = sum(w_p_4d(:));
        ev_stay_orig_p(r_orig) = sum(w_p_4d(:) .* V_st_fb(:));
        ev_stay_p   = ev_stay_p   + ev_stay_orig_p(r_orig);
        ev_mig_p    = ev_mig_p    + sum(w_p_4d(:) .* V_st_fb(:));
        ev_mig_nw_p = ev_mig_nw_p + sum(w_p_4d(:) .* V_st_fb(:));
        tau_tx    = 0.0;
        Q_orig    = 0.0;
        K_pec     = zeros(N_reg, N_reg);
        Psi_dis   = zeros(N_reg, N_reg);
    end

    if has_pol && size(P_p_5d, 3) == 1 && n_th_sl > 1
        P_p_5d = repmat(P_p_5d, [1, 1, n_th_sl, 1, 1]);
    end
    if has_ss0
        P_0_5d = Meta_ss0.Origin.(ht).Choice_Prob;
        if size(P_0_5d, 3) == 1 && n_th_sl > 1
            P_0_5d = repmat(P_0_5d, [1, 1, n_th_sl, 1, 1]);
        end
    else
        P_0_5d = build_identity_choice_prob(n_a1, n_h, n_th_sl, N_z, N_reg, r_orig);
    end

    % Matched-age stay continuation value comparison (handles C78 Jr_int shifts cleanly)
    if has_pol && has_ss0 && (j_pol == j_ss0) && (Meta_ss0.n_th_slice == n_th_sl)
        V_stay_pol_ref = Meta_pol.Origin.(ht).V_Stay_Origin;
        V_stay_ss0_ref = Meta_ss0.Origin.(ht).V_Stay_Origin;
    else
        V_stay_pol_ref = extract_v_slice_at_age(PolState.V.(ht),  n_a1, n_h, n_th_sl, N_z, j_ref);
        V_stay_ss0_ref = extract_v_slice_at_age(BaseState.V.(ht), n_a1, n_h, n_th_sl, N_z, j_ref);
    end
    is_push_x = ((V_stay_pol_ref - V_stay_ss0_ref) < -1e-12);
    is_pull_x = ~is_push_x;

    is_haz_z = resolve_region_hazard_mask(PolState, Meta_pol, has_pol, ht, N_z);
    orig_has_haz = any(is_haz_z);
    if orig_has_haz
        haz_mask_4d = repmat(reshape(double(is_haz_z), [1, 1, 1, N_z]), [n_a1, n_h, n_th_sl, 1]);
        w_haz_4d    = w_p_4d .* haz_mask_4d;
        m_haz_orig  = sum(w_haz_4d(:));
        haz_pre_coh = haz_pre_coh + m_haz_orig;
        if retreat_pol_on
            p_stay_4d   = reshape(P_p_5d(:, :, :, :, r_orig), [n_a1, n_h, n_th_sl, N_z]);
            trp_orig    = sum(reshape(w_haz_4d .* p_stay_4d, [], 1));
            haz_trp_coh = haz_trp_coh + trp_orig;
            haz_ret_coh = haz_ret_coh + max(0.0, m_haz_orig - trp_orig);
        else
            haz_trp_coh = haz_trp_coh + m_haz_orig;
        end

        feas_tbl = [];
        if retreat_pol_on && isfield(Meta_pol.Origin.(ht), 'Feasible_Dest_Haz')
            feas_tbl = Meta_pol.Origin.(ht).Feasible_Dest_Haz;
        elseif has_pol && isfield(Meta_pol.Origin.(ht), 'Feasible_Dest')
            feas_tbl = Meta_pol.Origin.(ht).Feasible_Dest;
        end
        if ~isempty(feas_tbl)
            can_move_ah = false(n_a1, n_h);
            for rd_chk = 1:N_reg
                if rd_chk ~= r_orig
                    can_move_ah = can_move_ah | reshape(logical(feas_tbl(:, :, rd_chk)), [n_a1, n_h]);
                end
            end
            infeas_4d   = repmat(double(~can_move_ah), [1, 1, n_th_sl, N_z]);
            haz_str_coh = haz_str_coh + sum(reshape(w_haz_4d .* infeas_4d, [], 1));
        elseif ~retreat_pol_on
            haz_str_coh = haz_str_coh + m_haz_orig;
        end
    end

    for r_dest = 1:N_reg
        m_p_x = w_p_4d .* reshape(P_p_5d(:, :, :, :, r_dest), [n_a1, n_h, n_th_sl, N_z]);
        m_0_x = w_0_4d .* reshape(P_0_5d(:, :, :, :, r_dest), [n_a1, n_h, n_th_sl, N_z]);
        m_p_s = sum(m_p_x(:));
        m_0_s = sum(m_0_x(:));
        M_coh_pol(r_orig, r_dest) = m_p_s;
        M_coh_ss0(r_orig, r_dest) = m_0_s;

        if r_dest ~= r_orig
            pec_unit = (tau_tx * Q_orig) .* h_vec + K_pec(r_orig, r_dest);
            pec_coh  = pec_coh + sum(reshape(m_p_x .* pec_unit, [], 1));
            dis_coh  = dis_coh + Psi_dis(r_orig, r_dest) * m_p_s;
            if retreat_pol_on && orig_has_haz
                m_p_haz      = m_p_x .* haz_mask_4d;
                hair_unit    = ((1.0 - lam_pol) * Q_orig) .* h_vec;
                haz_hair_coh = haz_hair_coh + sum(reshape(m_p_haz .* hair_unit, [], 1));
            end

            dm_x    = m_p_x - m_0_x;
            dm_pos  = max(0.0, dm_x);
            ind_psh = ind_psh + sum(dm_pos(is_push_x));
            ind_pll = ind_pll + sum(dm_pos(is_pull_x));
            net_psh = net_psh + sum(dm_x(is_push_x));
            net_pll = net_pll + sum(dm_x(is_pull_x));
        end
    end
end

mewj_s  = double(gather(PolState.Params.mewj(min(PolState.Params.J, max(1, j_pol)))));
ann_fac = mewj_s / double(PolState.Params.dt);
pec_ann      = ann_fac * pec_coh;
pec_pct      = 100.0 * (pec_ann / max(1e-12, y_gdp_ann_ss0));
pec_bcr      = gdp_bcurr * (pec_ann / max(1e-12, y_gdp_ann_ss0));
haz_hair_ann = ann_fac * haz_hair_coh;
haz_hair_pct = 100.0 * (haz_hair_ann / max(1e-12, y_gdp_ann_ss0));
haz_hair_bcr = gdp_bcurr * (haz_hair_ann / max(1e-12, y_gdp_ann_ss0));
if haz_pre_coh > 0.0
    haz_trp_cond = haz_trp_coh / max(1e-15, haz_pre_coh);
else
    haz_trp_cond = 0.0;
end
[oe_in_pol, oe_cnd_pol, oe_flw_pol, oe_pop_pol] = extract_seam_oe_return_stats(PolState,  sid, N_reg, mewj_s);
[oe_in_ss0, oe_cnd_ss0, oe_flw_ss0, oe_pop_ss0] = extract_seam_oe_return_stats(BaseState, sid, N_reg, mewj_s);

dis_ce_coh = 100.0 * (dis_coh / max(1e-12, abs(ev_stay_p)));
dis_ce_pop = mewj_s * dis_ce_coh;
wh_pen_coh = 100.0 * (max(0.0, ev_mig_nw_p - ev_mig_p) / max(1e-12, abs(ev_stay_p)));
wh_pen_pop = mewj_s * wh_pen_coh;

[qh_on_int, ~, ~, ~, ~, d_sh_qh_int] = extract_launch_qh_bundle(PolState, ones(N_reg, 1), zeros(N_reg, 1));
if qh_on_int && strcmp(sid, 'PreParenting') && numel(d_sh_qh_int) == N_reg
    v_st_cond_p = ev_stay_orig_p ./ max(1e-15, m_orig_p_vec);
    qh_sqz_v    = max(0.0, -sum(d_sh_qh_int .* v_st_cond_p));
    qh_sqz_coh  = 100.0 * (qh_sqz_v / max(1e-12, abs(ev_stay_p)));
    qh_sqz_pop  = mewj_s * qh_sqz_coh;
else
    qh_sqz_coh  = 0.0;
    qh_sqz_pop  = 0.0;
end

if ev_stay_p < 0.0 && ev_mig_p < 0.0
    opt_ce_coh = 100.0 * ((ev_stay_p / ev_mig_p) - 1.0);
else
    opt_ce_coh = 100.0 * ((ev_mig_p - ev_stay_p) / max(1e-12, abs(ev_stay_p)));
end
opt_ce_pop = mewj_s * opt_ce_coh;

mov_pol = sum(M_coh_pol(off_reg));
mov_ss0 = sum(M_coh_ss0(off_reg));
ind_tot = ind_psh + ind_pll;

net_in_pol = (sum(M_coh_pol, 1)' - sum(M_coh_pol, 2))';
net_in_ss0 = (sum(M_coh_ss0, 1)' - sum(M_coh_ss0, 2))';

S_out = struct( ...
    'Seam_ID',                         sid, ...
    'j_idx_SS0',                       j_ss0, ...
    'j_idx_Pol',                       j_pol, ...
    'Grid_Age_Yrs_SS0',                age_ss0, ...
    'Grid_Age_Yrs_Pol',                age_pol, ...
    'Cohort_Flow_Dom_SS0',             M_coh_ss0, ...
    'Cohort_Flow_Dom_Pol',             M_coh_pol, ...
    'Delta_Cohort_Flow_Dom',           M_coh_pol - M_coh_ss0, ...
    'Pop_Flow_Dom_Pol',                mewj_s .* M_coh_pol, ...
    'Annual_Pop_Flow_Dom_Pol',         ann_fac .* M_coh_pol, ...
    'Net_Inflow_Dom_SS0',              net_in_ss0, ...
    'Net_Inflow_Dom_Pol',              net_in_pol, ...
    'Delta_Net_Inflow_Dom',            net_in_pol - net_in_ss0, ...
    'Gross_Mover_Share_Cohort_SS0',    mov_ss0, ...
    'Gross_Mover_Share_Cohort_Pol',    mov_pol, ...
    'Delta_Mover_Share_Cohort',        mov_pol - mov_ss0, ...
    'Net_Push_Wedge_Cohort',           net_psh, ...
    'Net_Pull_Wedge_Cohort',           net_pll, ...
    'Gross_Induced_Movers_Cohort',     ind_tot, ...
    'Induced_Push_Cohort',             ind_psh, ...
    'Induced_Pull_Cohort',             ind_pll, ...
    'Induced_Push_Share',              ind_psh / max(1e-15, ind_tot), ...
    'Induced_Pull_Share',              ind_pll / max(1e-15, ind_tot), ...
    'Pecuniary_Friction_Model_Cohort', pec_coh, ...
    'Pecuniary_Friction_Model_Ann',    pec_ann, ...
    'Pecuniary_Friction_PctGDP',       pec_pct, ...
    'Pecuniary_Friction_BCurr_Yr',     pec_bcr, ...
    'Disruption_Utility_Cohort',       dis_coh, ...
    'Disruption_Cost_Cohort_CE_Pct',   dis_ce_coh, ...
    'Disruption_Cost_Pop_CE_Pct',      dis_ce_pop, ...
    'Disruption_Cost_BCurr_Yr',        ce_bcurr_sc * dis_ce_pop, ...
    'Option_Value_Lift_Cohort_CE_Pct',     opt_ce_coh, ...
    'Option_Value_Lift_Pop_CE_Pct',        opt_ce_pop, ...
    'Whanau_Buffer_Penalty_Cohort_CE_Pct',   wh_pen_coh, ...
    'Whanau_Buffer_Penalty_CE_Pct',          wh_pen_pop, ...
    'Whanau_Buffer_Penalty_BCurr_Yr',        ce_bcurr_sc * wh_pen_pop, ...
    'Present_Bias_Regret_Cohort_CE_Pct',     0.0, ...
    'Present_Bias_Regret_CE_Pct',            0.0, ...
    'Present_Bias_Regret_BCurr_Yr',          0.0 * ce_bcurr_sc, ...
    'QH_Arrival_Stay_Squeeze_Cohort_CE_Pct', qh_sqz_coh, ...
    'QH_Arrival_Stay_Squeeze_Pop_CE_Pct',    qh_sqz_pop, ...
    'Trapped_Hazard_Share',                  haz_trp_coh, ...
    'Trapped_Hazard_Cond_Share',             haz_trp_cond, ...
    'Hazard_PreSeam_Cohort_Share',           haz_pre_coh, ...
    'Hazard_Retreat_Mover_Share_Cohort',     haz_ret_coh, ...
    'Hazard_Retreat_Mover_Pop_Share',        mewj_s * haz_ret_coh, ...
    'Stranded_Infeasible_Hazard_Share',      haz_str_coh, ...
    'Hazard_Exit_Haircut_PctGDP',            haz_hair_pct, ...
    'Hazard_Exit_Haircut_BCurr_Yr',          haz_hair_bcr, ...
    'OE_Return_Inflow_Share',                oe_in_pol, ...
    'OE_Return_Inflow_Share_SS0',            oe_in_ss0, ...
    'Delta_OE_Return_Inflow_Share',          oe_in_pol - oe_in_ss0, ...
    'OE_Conditional_Return_Share_Pol',       oe_cnd_pol, ...
    'OE_Conditional_Return_Share_SS0',       oe_cnd_ss0, ...
    'OE_Return_Flow_Reg_Pol',                oe_flw_pol(:)', ...
    'OE_Return_Flow_Reg_SS0',                oe_flw_ss0(:)', ...
    'OE_Return_Pop_Flow_Pol',                oe_pop_pol, ...
    'OE_Return_Pop_Flow_SS0',                oe_pop_ss0);
end

function [has_seam, Meta, pre_cell, j_idx, grid_age] = get_seam_state_bundle(sid, State, Regions, N_reg)
has_seam = isfield(State, 'Policy') && isstruct(State.Policy) && ...
           isfield(State.Policy, 'MigSeams') && isfield(State.Policy.MigSeams, sid);
Plan     = resolve_state_seam_plan(State);
cfg_idx  = find(strcmp({Plan.Configured_Internal_Seams.Seam_ID}, sid), 1);

if has_seam
    Meta     = State.Policy.MigSeams.(sid);
    j_idx    = Meta.j_idx;
    grid_age = Meta.Grid_Age_Yrs;
else
    Meta = struct();
    if ~isempty(cfg_idx)
        j_idx    = Plan.Configured_Internal_Seams(cfg_idx).j_idx;
        grid_age = Plan.Configured_Internal_Seams(cfg_idx).Grid_Age_Yrs;
    else
        j_idx    = 2;
        grid_age = double(State.Params.Adult_Launch_Age_Yrs) + double(State.Params.dt);
    end
end

% Extract exact Pre_Cohort_Dist when attached by PushForward_HH_Dist; otherwise reconstruct from age j_prev
if isfield(State, 'MigMass') && isstruct(State.MigMass) && ...
   isfield(State.MigMass, 'Seam_Flow_Matrices') && isfield(State.MigMass.Seam_Flow_Matrices, sid) && ...
   isfield(State.MigMass.Seam_Flow_Matrices.(sid), 'Pre_Cohort_Dist')
    pre_cell = State.MigMass.Seam_Flow_Matrices.(sid).Pre_Cohort_Dist;
    return;
end
if isfield(State, 'IG_Diagnostics') && isstruct(State.IG_Diagnostics) && ...
   isfield(State.IG_Diagnostics, 'MigMass') && isfield(State.IG_Diagnostics.MigMass, 'Seam_Flow_Matrices') && ...
   isfield(State.IG_Diagnostics.MigMass.Seam_Flow_Matrices, sid) && ...
   isfield(State.IG_Diagnostics.MigMass.Seam_Flow_Matrices.(sid), 'Pre_Cohort_Dist')
    pre_cell = State.IG_Diagnostics.MigMass.Seam_Flow_Matrices.(sid).Pre_Cohort_Dist;
    return;
end

w_hh     = Resolve_Effective_HH_Pop_Shares(State.Params, State.StationaryDist);
j_use    = min(State.Params.J, max(1, j_idx - 1));
pre_cell = cell(1, N_reg);
tot_mass = 0.0;
for r = 1:N_reg
    ht  = ['HH_', Regions{r}];
    sl  = double(gather(State.StationaryDist.(ht)(:, :, :, :, j_use)));
    vec = w_hh(r) .* sl(:);
    pre_cell{r} = vec;
    tot_mass    = tot_mass + sum(vec);
end
for r = 1:N_reg
    pre_cell{r} = pre_cell{r} / max(1e-15, tot_mass);
end
end

function w_4d = collapse_th_slice(pre_vec, n_a1, n_h, n_th, N_z, n_th_sl)
full_4d = reshape(double(gather(pre_vec)), [n_a1, n_h, n_th, N_z]);
if n_th_sl == 1 && n_th > 1
    w_4d = reshape(sum(full_4d, 3), [n_a1, n_h, 1, N_z]);
else
    w_4d = full_4d;
end
end

function P_id = build_identity_choice_prob(n_a1, n_h, n_th_sl, N_z, N_reg, r_orig)
P_id = zeros(n_a1, n_h, n_th_sl, N_z, N_reg);
P_id(:, :, :, :, r_orig) = 1.0;
end

function V_sl = extract_v_slice_at_age(V_reg, n_a1, n_h, n_th_sl, N_z, j_age)
V_cpu = double(gather(V_reg));
if n_th_sl == 1
    V_sl = reshape(V_cpu(:, :, 1, :, j_age), [n_a1, n_h, 1, N_z]);
else
    V_sl = reshape(V_cpu(:, :, 1:n_th_sl, :, j_age), [n_a1, n_h, n_th_sl, N_z]);
end
end

function y_gdp_ann = compute_annual_gdp_per_adult(State)
P       = State.Params;
Regions = P.Regions;
N_reg   = numel(Regions);
w_hh    = Resolve_Effective_HH_Pop_Shares(P, State.StationaryDist);
ref_hh  = ['HH_', Regions{1}];
n_a_vec = State.n_a.(ref_hh);
n_a1    = n_a_vec(1);
n_h     = n_a_vec(2);
n_th    = n_a_vec(3);
N_z     = prod(State.n_z.(ref_hh));
J       = P.J;

a_all = double(gather(State.a_grid.(ref_hh)));
h_row = reshape(a_all((n_a1 + 1):(n_a1 + n_h)), [1, n_h, 1, 1, 1]);

has_l_pol = isfield(State, 'd_grid') && isstruct(State.d_grid) && isfield(State.d_grid, ref_hh) && ...
            isfield(State, 'Policy') && isstruct(State.Policy) && isfield(State.Policy, ref_hh);

jr_val    = resolve_ptype_scalar_mig(P.Jr, ref_hh);
work_mask = reshape(double((1:J) < round(jr_val)), [1, 1, 1, 1, J]);
lab_inc   = 0.0;

for r = 1:N_reg
    ht    = ['HH_', Regions{r}];
    D_r   = reshape(double(gather(State.StationaryDist.(ht))), [n_a1, n_h, n_th, N_z, J]);
    w_raw = double(P.w_reg.(ht)(:));
    if numel(w_raw) == J
        w_r = reshape(w_raw, [1, 1, 1, 1, J]);
    else
        w_r = w_raw(1);
    end
    if isfield(State, 'z_grid') && isstruct(State.z_grid) && isfield(State.z_grid, ht)
        z_v = reshape(double(gather(State.z_grid.(ht))), [1, 1, 1, N_z, 1]);
    else
        z_v = ones(1, 1, 1, N_z, 1);
    end
    if has_l_pol
        Pol_r  = reshape(double(gather(State.Policy.(ht))), [size(State.Policy.(ht), 1), n_a1, n_h, n_th, N_z, J]);
        d_all  = double(gather(State.d_grid.(ht)));
        il_idx = max(1, round(reshape(Pol_r(1, :, :, :, :, :), [n_a1, n_h, n_th, N_z, J])));
        l_val  = reshape(d_all(il_idx), [n_a1, n_h, n_th, N_z, J]);
    else
        l_val = work_mask;
    end
    earn_r  = w_r .* h_row .* z_v .* l_val .* work_mask;
    lab_inc = lab_inc + w_hh(r) * sum(D_r(:) .* earn_r(:));
end

lab_share = 1.0 - double(P.alpha_k);
y_gdp_ann = max(1e-12, lab_inc / max(1e-12, lab_share));
end

function [sh_reg, sh_nat, ramp_on] = extract_newcomer_phase2_shares(State, N_reg)
sh_reg  = zeros(N_reg, 1);
sh_nat  = 0.0;
ramp_on = isfield(State, 'Params') && isstruct(State.Params) && ...
          isfield(State.Params, 'Enable_Newcomer_Whanau_Ramp') && ...
          logical(State.Params.Enable_Newcomer_Whanau_Ramp);
MM = struct();
if isfield(State, 'MigMass') && isstruct(State.MigMass)
    MM = State.MigMass;
elseif isfield(State, 'IG_Diagnostics') && isstruct(State.IG_Diagnostics) && ...
       isfield(State.IG_Diagnostics, 'MigMass') && isstruct(State.IG_Diagnostics.MigMass)
    MM = State.IG_Diagnostics.MigMass;
end
if isfield(MM, 'Newcomer_Ramp_Enabled')
    ramp_on = logical(MM.Newcomer_Ramp_Enabled);
end
if isfield(MM, 'Newcomer_Share_Phase2_Reg') && numel(MM.Newcomer_Share_Phase2_Reg) == N_reg
    sh_reg = reshape(double(gather(MM.Newcomer_Share_Phase2_Reg)), [N_reg, 1]);
end
if isfield(MM, 'Newcomer_Share_Phase2_Nat') && isscalar(MM.Newcomer_Share_Phase2_Nat)
    sh_nat = double(gather(MM.Newcomer_Share_Phase2_Nat));
end
end

function [qh_on, beta_qh, regret_v, ev_orig_tc, kl_mean, d_sh_launch] = extract_launch_qh_bundle(State, w_par, ev1_vec)
N_reg       = numel(w_par);
qh_on       = false;
beta_qh     = 1.0;
regret_v    = 0.0;
ev_orig_tc  = sum(w_par(:) .* ev1_vec(:));
kl_mean     = 0.0;
d_sh_launch = zeros(N_reg, 1);

if isfield(State, 'Params') && isstruct(State.Params) && ...
   isfield(State.Params, 'Enable_Lifecycle_Internal_Migration') && logical(State.Params.Enable_Lifecycle_Internal_Migration) && ...
   isfield(State.Params, 'Enable_Seam1_QuasiHyperbolic_Bias') && logical(State.Params.Enable_Seam1_QuasiHyperbolic_Bias)
    qh_on = true;
    if isfield(State.Params, 'Seam1_QuasiHyperbolic_Beta')
        beta_qh = double(gather(State.Params.Seam1_QuasiHyperbolic_Beta));
    end
end

if isfield(State, 'IG_Diagnostics') && isstruct(State.IG_Diagnostics) && ...
   isfield(State.IG_Diagnostics, 'Launch_QH') && isstruct(State.IG_Diagnostics.Launch_QH)
    L_qh = State.IG_Diagnostics.Launch_QH;
    if isfield(L_qh, 'Enabled')
        qh_on = logical(L_qh.Enabled);
    end
    if isfield(L_qh, 'Beta_QH')
        beta_qh = double(gather(L_qh.Beta_QH));
    end
    if qh_on
        if isfield(L_qh, 'EV_Launch_Regret_V')
            regret_v = max(0.0, double(gather(L_qh.EV_Launch_Regret_V)));
        end
        if isfield(L_qh, 'EV_Origin_Mean_j1_TC')
            ev_orig_tc = double(gather(L_qh.EV_Origin_Mean_j1_TC));
        end
        if isfield(L_qh, 'KL_Div_Cohort_Mean')
            kl_mean = max(0.0, double(gather(L_qh.KL_Div_Cohort_Mean)));
        end
        if isfield(L_qh, 'Delta_Launch_Reg_Shares') && numel(L_qh.Delta_Launch_Reg_Shares) == N_reg
            d_sh_launch = reshape(double(gather(L_qh.Delta_Launch_Reg_Shares)), [N_reg, 1]);
        end
    end
end
end

function is_haz_z = resolve_region_hazard_mask(State, Meta, has_meta, ht, N_z)
is_haz_z = false(N_z, 1);
if has_meta && isfield(Meta, 'Origin') && isfield(Meta.Origin, ht) && ...
   isfield(Meta.Origin.(ht), 'Is_Hazard_Z') && numel(Meta.Origin.(ht).Is_Hazard_Z) == N_z
    is_haz_z = reshape(logical(Meta.Origin.(ht).Is_Hazard_Z), [N_z, 1]);
elseif isfield(State, 'z_grid') && isstruct(State.z_grid) && ...
       isfield(State.z_grid, ht) && numel(State.z_grid.(ht)) == N_z
    zv       = reshape(double(gather(State.z_grid.(ht))), [N_z, 1]);
    is_haz_z = (zv < 0.0);
end
end

function [haz_on, lam_buyout, haz_pop_reg, haz_pop_nat] = extract_hazard_retreat_population_stats(State, Regions, N_reg, w_hh)
haz_on      = false;
lam_buyout  = 1.0;
haz_pop_reg = zeros(N_reg, 1);
haz_pop_nat = 0.0;

if isfield(State, 'Params') && isstruct(State.Params)
    P = State.Params;
    haz_on = isfield(P, 'Enable_Lifecycle_Internal_Migration') && logical(P.Enable_Lifecycle_Internal_Migration) && ...
             isfield(P, 'Enable_Hazard_Retreat_Migration') && logical(P.Enable_Hazard_Retreat_Migration);
    if isfield(P, 'Hazard_Buyout_Recovery_Share')
        lam_buyout = double(gather(P.Hazard_Buyout_Recovery_Share));
    end
end

ref_hh = ['HH_', Regions{1}];
if ~isfield(State, 'n_a') || ~isfield(State.n_a, ref_hh) || ~isfield(State, 'n_z') || ~isfield(State.n_z, ref_hh)
    return;
end
n_a_vec = State.n_a.(ref_hh);
N_a     = prod(n_a_vec);
N_z     = prod(State.n_z.(ref_hh));
J       = State.Params.J;

for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    is_haz_r = resolve_region_hazard_mask(State, struct(), false, ht, N_z);
    if any(is_haz_r) && isfield(State, 'StationaryDist') && isfield(State.StationaryDist, ht)
        D_r   = reshape(double(gather(State.StationaryDist.(ht))), [N_a, N_z, J]);
        z_byj = reshape(sum(D_r, 1), [N_z, J]);
        z_tot = sum(z_byj, 2);
        haz_pop_reg(r) = sum(z_tot(is_haz_r));
    end
end
haz_pop_nat = sum(w_hh(:) .* haz_pop_reg(:));
end

function [in_sh, cond_sh, flow_reg, pop_flow] = extract_seam_oe_return_stats(State, sid, N_reg, mewj_s)
in_sh    = 0.0;
cond_sh  = 0.0;
flow_reg = zeros(1, N_reg);
pop_flow = 0.0;

if ~(isfield(State, 'MigMass') && isstruct(State.MigMass) && ...
     isfield(State.MigMass, 'Seam_Flow_Matrices') && isstruct(State.MigMass.Seam_Flow_Matrices) && ...
     isfield(State.MigMass.Seam_Flow_Matrices, sid))
    return;
end
SF = State.MigMass.Seam_Flow_Matrices.(sid);
if isfield(SF, 'OE_Return_Inflow_Share')
    in_sh = double(gather(SF.OE_Return_Inflow_Share));
end
if isfield(SF, 'OE_Return_Flow_Reg') && numel(SF.OE_Return_Flow_Reg) == N_reg
    flow_reg = reshape(double(gather(SF.OE_Return_Flow_Reg)), [1, N_reg]);
end
if isfield(SF, 'OE_Conditional_Return_Share')
    cond_sh = double(gather(SF.OE_Conditional_Return_Share));
elseif isfield(SF, 'OE_Pre_Diaspora_Mass') && double(gather(SF.OE_Pre_Diaspora_Mass)) > 0.0
    cond_sh = sum(flow_reg) / max(1e-15, double(gather(SF.OE_Pre_Diaspora_Mass)));
elseif isfield(SF, 'OE_Pre_Diaspora_Dist')
    pre_m = sum(double(gather(SF.OE_Pre_Diaspora_Dist(:))));
    if pre_m > 0.0
        cond_sh = sum(flow_reg) / max(1e-15, pre_m);
    end
end
if isfield(SF, 'OE_Return_Pop_Flow_Reg') && numel(SF.OE_Return_Pop_Flow_Reg) == N_reg
    pop_flow = sum(double(gather(SF.OE_Return_Pop_Flow_Reg(:))));
else
    pop_flow = mewj_s * sum(flow_reg);
end
end

function [oe_on, emig_sh0, cum_ret_sh, cum_ret_reg, dom_sh_end] = extract_oe_diaspora_aggregate_stats(State, N_reg)
oe_on       = false;
emig_sh0    = 0.0;
cum_ret_sh  = 0.0;
cum_ret_reg = zeros(1, N_reg);
dom_sh_end  = 1.0;

if isfield(State, 'Params') && isstruct(State.Params)
    P = State.Params;
    mig_l_on = ~isfield(P, 'Enable_Launch_Domestic_Mass_Flow') || logical(P.Enable_Launch_Domestic_Mass_Flow);
    oe_on    = isfield(P, 'Enable_Lifecycle_Internal_Migration') && logical(P.Enable_Lifecycle_Internal_Migration) && ...
               mig_l_on && isfield(P, 'Enable_OE_Return_Migration') && logical(P.Enable_OE_Return_Migration);
end

if isfield(State, 'MigMass') && isstruct(State.MigMass) && isfield(State.MigMass, 'Diaspora') && isstruct(State.MigMass.Diaspora)
    D = State.MigMass.Diaspora;
    if isfield(D, 'Init_Emig_Cohort_Share')
        emig_sh0 = double(gather(D.Init_Emig_Cohort_Share));
    end
    if isfield(D, 'Cumulative_Return_Share_Of_Emig')
        cum_ret_sh = double(gather(D.Cumulative_Return_Share_Of_Emig));
    end
    if isfield(D, 'Cumulative_Return_By_Reg') && numel(D.Cumulative_Return_By_Reg) == N_reg
        cum_ret_reg = reshape(double(gather(D.Cumulative_Return_By_Reg)), [1, N_reg]);
    end
    if isfield(D, 'Native_Cohort_Dom_Share_By_Age') && ~isempty(D.Native_Cohort_Dom_Share_By_Age)
        v_dom = double(gather(D.Native_Cohort_Dom_Share_By_Age(:)));
        dom_sh_end = v_dom(end);
    end
end
end

function S = normalize_migration_state_view(S_in)
S = S_in;
if ~isfield(S, 'StationaryDist') && isfield(S, 'StatDist')
    S.StationaryDist = S.StatDist;
end
if ~isfield(S, 'jequaloneDist') && isfield(S, 'jDist')
    S.jequaloneDist = S.jDist;
end
if ~isfield(S, 'IG_Diagnostics') && isfield(S, 'IG_Diag')
    S.IG_Diagnostics = S.IG_Diag;
end
end

function tf = has_gender_ptype_slices(State, Regions)
ref_f = ['HH_', Regions{1}, '_F'];
ref_m = ['HH_', Regions{1}, '_M'];
tf = isstruct(State) && ...
     isfield(State, 'StationaryDist') && isstruct(State.StationaryDist) && ...
     isfield(State.StationaryDist, ref_f) && isfield(State.StationaryDist, ref_m) && ...
     isfield(State, 'V') && isstruct(State.V) && ...
     isfield(State.V, ref_f) && isfield(State.V, ref_m) && ...
     isfield(State, 'Policy') && isstruct(State.Policy) && ...
     isfield(State.Policy, ref_f) && isfield(State.Policy, ref_m);
end

function v = resolve_ptype_scalar_mig(x, ht)
if isstruct(x)
    if isfield(x, ht)
        v = mean(double(x.(ht)(:)));
    else
        fns = fieldnames(x);
        v   = mean(double(x.(fns{1})(:)));
    end
else
    v = mean(double(x(:)));
end
end

function [w_F, w_M] = resolve_state_sex_shares(State, N_reg)
if isfield(State, 'Policy') && isstruct(State.Policy) && ...
   isfield(State.Policy, 'GenderPType') && isfield(State.Policy.GenderPType, 'Pop_Share_F')
    w_F = double(State.Policy.GenderPType.Pop_Share_F);
    w_M = double(State.Policy.GenderPType.Pop_Share_M);
elseif isfield(State.Params, 'Gender_Pop_Share_F') && isfield(State.Params, 'Gender_Pop_Share_M')
    w_F = double(State.Params.Gender_Pop_Share_F);
    w_M = double(State.Params.Gender_Pop_Share_M);
elseif isfield(State.StationaryDist, 'Gender_HH_Pop_Shares') && ...
       numel(State.StationaryDist.Gender_HH_Pop_Shares) == 2 * N_reg
    w8  = double(gather(State.StationaryDist.Gender_HH_Pop_Shares(:)));
    w_F = sum(w8(1:N_reg));
    w_M = sum(w8((N_reg + 1):(2 * N_reg)));
else
    w_F = 1.0 / 2;
    w_M = 1.0 / 2;
end
tot_w = max(1e-15, w_F + w_M);
w_F   = w_F / tot_w;
w_M   = w_M / tot_w;
end

function State_s = project_state_to_sex(State, sex_tag, Regions, N_reg)
Names_Base = cell(1, N_reg);
Names_Sex  = cell(1, N_reg);
for r = 1:N_reg
    Names_Base{r} = ['HH_', Regions{r}];
    Names_Sex{r}  = ['HH_', Regions{r}, '_', sex_tag];
end

MM_top = struct();
if isfield(State, 'MigMass') && isstruct(State.MigMass)
    MM_top = State.MigMass;
elseif isfield(State, 'IG_Diagnostics') && isstruct(State.IG_Diagnostics) && ...
       isfield(State.IG_Diagnostics, 'MigMass') && isstruct(State.IG_Diagnostics.MigMass)
    MM_top = State.IG_Diagnostics.MigMass;
end

MM_s = struct();
has_mm_s = false;
if isfield(MM_top, 'BySex') && isstruct(MM_top.BySex) && isfield(MM_top.BySex, sex_tag)
    MM_s     = MM_top.BySex.(sex_tag);
    has_mm_s = true;
end

if has_mm_s && isfield(MM_s, 'HH_Pop_Shares') && numel(MM_s.HH_Pop_Shares) == N_reg
    sh_sex = reshape(double(gather(MM_s.HH_Pop_Shares)), [N_reg, 1]);
elseif isfield(State.StationaryDist, 'Gender_HH_Pop_Shares') && ...
       numel(State.StationaryDist.Gender_HH_Pop_Shares) == 2 * N_reg
    w8 = reshape(double(gather(State.StationaryDist.Gender_HH_Pop_Shares)), [2 * N_reg, 1]);
    if strcmp(sex_tag, 'F')
        sh_sex = w8(1:N_reg);
    else
        sh_sex = w8((N_reg + 1):(2 * N_reg));
    end
else
    sh_sex = reshape(double(Resolve_Effective_HH_Pop_Shares(State.Params, State.StationaryDist)), [N_reg, 1]);
end
sh_sex = sh_sex ./ max(1e-15, sum(sh_sex));

P_s = State.Params;
P_s.Enable_Gender_PType = false;
p_flds = fieldnames(P_s);
for k = 1:numel(p_flds)
    fn = p_flds{k};
    if isstruct(P_s.(fn))
        P_s.(fn) = map_sex_struct_to_base(P_s.(fn), Names_Base, Names_Sex);
    end
end

J = P_s.J;
sj_fld = ['sj_', sex_tag];
if isfield(P_s, sj_fld) && numel(P_s.(sj_fld)) == J
    sj_sex = reshape(double(gather(P_s.(sj_fld))), [1, J]);
    if isfield(State.Params, 'sj') && isnumeric(State.Params.sj) && numel(State.Params.sj) == J && ...
       max(abs(sj_sex - reshape(double(gather(State.Params.sj)), [1, J]))) <= 1e-15 && ...
       isfield(State.Params, 'mewj') && numel(State.Params.mewj) == J
        P_s.mewj = reshape(double(gather(State.Params.mewj)), [1, J]);
    elseif isfield(P_s, 'fj') && isfield(P_s, 'mig_rate_j') && numel(P_s.fj) == J && numel(P_s.mig_rate_j) == J
        T_demo       = diag(sj_sex(1:end-1), -1);
        T_demo(1, :) = reshape(double(gather(P_s.fj)), [1, J]) ./ 2;
        N_pop        = ones(J, 1) ./ J;
        mig_col      = reshape(double(gather(P_s.mig_rate_j)), [J, 1]);
        for it_d = 1:(2 * J)
            N_pop = max(0.0, T_demo * N_pop + mig_col .* N_pop);
            N_pop = N_pop ./ max(1e-15, sum(N_pop));
        end
        P_s.mewj = N_pop';
    end
    P_s.sj = sj_sex;
end

eta_fld = ['eta_age_', sex_tag];
if isfield(P_s, 'w_reg') && isstruct(P_s.w_reg) && isfield(P_s, eta_fld) && numel(P_s.(eta_fld)) == J
    eta_sex = reshape(double(gather(P_s.(eta_fld))), [1, J]);
    for r = 1:N_reg
        hb = Names_Base{r};
        if ~(isstruct(State.Params.w_reg) && isfield(State.Params.w_reg, Names_Sex{r})) && isfield(P_s.w_reg, hb)
            wb = double(gather(P_s.w_reg.(hb)));
            if isscalar(wb)
                P_s.w_reg.(hb) = wb .* eta_sex;
            end
        end
    end
end

P_s.Endog_HH_Pop_Shares_Vec = sh_sex';
P_s.PTypeWeights            = sh_sex;
if N_reg == 4
    P_s.Pop_Weights_4 = sh_sex';
end

V_s   = struct();
Pol_s = struct();
SD_s  = struct();
jd_s  = struct();
for r = 1:N_reg
    hb = Names_Base{r};
    hs = Names_Sex{r};
    V_s.(hb)   = State.V.(hs);
    Pol_s.(hb) = State.Policy.(hs);
    SD_s.(hb)  = State.StationaryDist.(hs);
    if isfield(State, 'jequaloneDist') && isstruct(State.jequaloneDist)
        if isfield(State.jequaloneDist, hs)
            jd_s.(hb) = State.jequaloneDist.(hs);
        elseif isfield(State.jequaloneDist, hb)
            jd_s.(hb) = State.jequaloneDist.(hb);
        end
    end
end
SD_s.Reg_HH_Pop_Shares = sh_sex;
SD_s.ptweights         = sh_sex;

if isfield(State, 'jequaloneDist') && isstruct(State.jequaloneDist)
    if isfield(State.jequaloneDist, 'Launch_Reg_Shares_BySex') && ...
       isfield(State.jequaloneDist.Launch_Reg_Shares_BySex, sex_tag)
        jd_s.Launch_Reg_Shares = State.jequaloneDist.Launch_Reg_Shares_BySex.(sex_tag);
    elseif isfield(State.jequaloneDist, 'Launch_Reg_Shares')
        jd_s.Launch_Reg_Shares = State.jequaloneDist.Launch_Reg_Shares;
    end
    if isfield(State.jequaloneDist, 'OE_BySex') && isfield(State.jequaloneDist.OE_BySex, sex_tag)
        OEs = State.jequaloneDist.OE_BySex.(sex_tag);
        if isfield(OEs, 'OE_Diaspora_Dist_3D'),  jd_s.OE_Diaspora_Dist_3D  = OEs.OE_Diaspora_Dist_3D;  end
        if isfield(OEs, 'OE_Relative_Dom_Mass'), jd_s.OE_Relative_Dom_Mass = OEs.OE_Relative_Dom_Mass; end
        if isfield(OEs, 'OE_Emig_Cohort_Share'), jd_s.OE_Emig_Cohort_Share = OEs.OE_Emig_Cohort_Share; end
    end
end

if isfield(State.Policy, 'MigSeamPlan')
    Pol_s.MigSeamPlan = State.Policy.MigSeamPlan;
end
if isfield(State.Policy, 'MigSeams_BySex') && isfield(State.Policy.MigSeams_BySex, sex_tag)
    Pol_s.MigSeams = State.Policy.MigSeams_BySex.(sex_tag);
elseif isfield(State.Policy, 'MigSeams') && isstruct(State.Policy.MigSeams)
    MS_raw = State.Policy.MigSeams;
    s_flds = fieldnames(MS_raw);
    MS_out = struct();
    for ks = 1:numel(s_flds)
        sid  = s_flds{ks};
        Meta = MS_raw.(sid);
        if isfield(Meta, 'Origin') && isstruct(Meta.Origin)
            Meta.Origin = map_sex_struct_to_base(Meta.Origin, Names_Base, Names_Sex);
        end
        MS_out.(sid) = Meta;
    end
    Pol_s.MigSeams = MS_out;
end

IG_s = struct();
if isfield(State, 'IG_Diagnostics') && isstruct(State.IG_Diagnostics)
    if isfield(State.IG_Diagnostics, 'BySex') && isfield(State.IG_Diagnostics.BySex, sex_tag)
        IG_s = State.IG_Diagnostics.BySex.(sex_tag);
    else
        IG_s = State.IG_Diagnostics;
    end
end
if has_mm_s
    IG_s.MigMass = MM_s;
end

State_s = struct( ...
    'Params',         P_s, ...
    'V',              V_s, ...
    'Policy',         Pol_s, ...
    'StationaryDist', SD_s, ...
    'jequaloneDist',  jd_s, ...
    'IG_Diagnostics', IG_s);
if has_mm_s
    State_s.MigMass = MM_s;
end
if isfield(State, 'n_a'),    State_s.n_a    = map_sex_struct_to_base(State.n_a,    Names_Base, Names_Sex); end
if isfield(State, 'n_z'),    State_s.n_z    = map_sex_struct_to_base(State.n_z,    Names_Base, Names_Sex); end
if isfield(State, 'd_grid'), State_s.d_grid = map_sex_struct_to_base(State.d_grid, Names_Base, Names_Sex); end
if isfield(State, 'a_grid'), State_s.a_grid = map_sex_struct_to_base(State.a_grid, Names_Base, Names_Sex); end
if isfield(State, 'z_grid'), State_s.z_grid = map_sex_struct_to_base(State.z_grid, Names_Base, Names_Sex); end
end

function S_out = map_sex_struct_to_base(S_in, Names_Base, Names_Sex)
S_out = S_in;
if ~isstruct(S_in)
    return;
end
for r = 1:numel(Names_Base)
    if isfield(S_in, Names_Sex{r})
        S_out.(Names_Base{r}) = S_in.(Names_Sex{r});
    end
end
end

function Led_out = attach_seam_alias_fields(Led_in)
Led_out  = Led_in;
seam_ids = Led_in.Seam_IDs;
for s = 1:numel(seam_ids)
    sid = seam_ids{s};
    Sk  = Led_in.BySeam.(sid);
    Sk.Push                = Sk.Induced_Push_Cohort;
    Sk.Pull                = Sk.Induced_Pull_Cohort;
    Sk.Incremental_Movers  = Sk.Gross_Induced_Movers_Cohort;
    Sk.Net_Push            = Sk.Net_Push_Wedge_Cohort;
    Sk.Net_Pull            = Sk.Net_Pull_Wedge_Cohort;
    Sk.Delta_Mover_Share   = Sk.Delta_Mover_Share_Cohort;
    Sk.Gross_Mover_Share     = Sk.Gross_Mover_Share_Cohort_Pol;
    Sk.Gross_Mover_Share_SS0 = Sk.Gross_Mover_Share_Cohort_SS0;
    Sk.OE_Return_Pop_Flow    = Sk.OE_Return_Pop_Flow_Pol;
    Led_out.BySeam.(sid)   = Sk;
end
end

function Ledger = eval_gendered_migration_disruption_ledger(PolState, BaseState, Opts, Regions, N_reg, off_reg)
[w_F_pol, w_M_pol] = resolve_state_sex_shares(PolState,  N_reg);
[w_F_ss0, w_M_ss0] = resolve_state_sex_shares(BaseState, N_reg);

Pol_F  = project_state_to_sex(PolState,  'F', Regions, N_reg);
Pol_M  = project_state_to_sex(PolState,  'M', Regions, N_reg);
Base_F = project_state_to_sex(BaseState, 'F', Regions, N_reg);
Base_M = project_state_to_sex(BaseState, 'M', Regions, N_reg);

if isfield(Opts, 'Override_Annual_Model_GDP0') && ~isempty(Opts.Override_Annual_Model_GDP0)
    y_gdp_ann_ss0 = double(Opts.Override_Annual_Model_GDP0);
else
    y_gdp_F       = compute_annual_gdp_per_adult(Base_F);
    y_gdp_M       = compute_annual_gdp_per_adult(Base_M);
    y_gdp_ann_ss0 = max(1e-12, w_F_ss0 * y_gdp_F + w_M_ss0 * y_gdp_M);
end

sub_opts = Opts;
sub_opts.Override_Annual_Model_GDP0 = y_gdp_ann_ss0;

Led_F = Compute_Migration_Disruption_Ledger(Pol_F, Base_F, sub_opts);
Led_M = Compute_Migration_Disruption_Ledger(Pol_M, Base_M, sub_opts);

P_pol       = PolState.Params;
P_ss0       = BaseState.Params;
ce_bcurr_sc = double(P_pol.CE_Monetary_Scale_Nat);
seam_ids    = Led_F.Seam_IDs;
n_seams     = numel(seam_ids);

BySeam         = struct();
Gap_BySeam     = struct();
j_ss0_col      = zeros(n_seams, 1);
j_pol_col      = zeros(n_seams, 1);
age_ss0_col    = zeros(n_seams, 1);
age_pol_col    = zeros(n_seams, 1);
mov_ss0_col    = zeros(n_seams, 1);
mov_pol_col    = zeros(n_seams, 1);
d_mov_col      = zeros(n_seams, 1);
net_psh_col    = zeros(n_seams, 1);
net_pll_col    = zeros(n_seams, 1);
ind_tot_col    = zeros(n_seams, 1);
ind_psh_col    = zeros(n_seams, 1);
ind_pll_col    = zeros(n_seams, 1);
pec_pct_col    = zeros(n_seams, 1);
pec_bcr_col    = zeros(n_seams, 1);
dis_ce_col     = zeros(n_seams, 1);
opt_ce_col     = zeros(n_seams, 1);
qh_reg_col     = zeros(n_seams, 1);
qh_sqz_col     = zeros(n_seams, 1);
haz_trp_col    = zeros(n_seams, 1);
haz_ret_col    = zeros(n_seams, 1);
haz_hrc_pct    = zeros(n_seams, 1);
haz_hrc_bcr    = zeros(n_seams, 1);
oe_pop_ss0_col = zeros(n_seams, 1);
oe_pop_pol_col = zeros(n_seams, 1);
wh_pen_col     = zeros(n_seams, 1);

for s_idx = 1:n_seams
    sid = seam_ids{s_idx};
    SF  = Led_F.BySeam.(sid);
    SM  = Led_M.BySeam.(sid);
    SA  = blend_seam_gender_pair(SF, SM, w_F_pol, w_M_pol, off_reg);
    SA.ByGender = struct( ...
        'Pop_Share_F', w_F_pol, ...
        'Pop_Share_M', w_M_pol, ...
        'Female',      SF, ...
        'Male',        SM);
    BySeam.(sid) = SA;

    Gap_BySeam.(sid) = struct( ...
        'Push_Gap_F_Minus_M',                         SF.Push - SM.Push, ...
        'Pull_Gap_F_Minus_M',                         SF.Pull - SM.Pull, ...
        'Incremental_Movers_Gap_F_Minus_M',           SF.Incremental_Movers - SM.Incremental_Movers, ...
        'Gross_Mover_Share_Gap_F_Minus_M',            SF.Gross_Mover_Share - SM.Gross_Mover_Share, ...
        'Disruption_Cost_Pop_CE_Pct_Gap_F_Minus_M',   SF.Disruption_Cost_Pop_CE_Pct - SM.Disruption_Cost_Pop_CE_Pct, ...
        'Option_Value_Lift_Pop_CE_Pct_Gap_F_Minus_M', SF.Option_Value_Lift_Pop_CE_Pct - SM.Option_Value_Lift_Pop_CE_Pct, ...
        'Whanau_Buffer_Penalty_CE_Pct_Gap_F_Minus_M', SF.Whanau_Buffer_Penalty_CE_Pct - SM.Whanau_Buffer_Penalty_CE_Pct, ...
        'Whanau_Buffer_Cohort_CE_Pct_Gap_F_Minus_M',  SF.Whanau_Buffer_Penalty_Cohort_CE_Pct - SM.Whanau_Buffer_Penalty_Cohort_CE_Pct, ...
        'OE_Return_Pop_Flow_Gap_F_Minus_M',           SF.OE_Return_Pop_Flow - SM.OE_Return_Pop_Flow);

    j_ss0_col(s_idx)      = SA.j_idx_SS0;
    j_pol_col(s_idx)      = SA.j_idx_Pol;
    age_ss0_col(s_idx)    = SA.Grid_Age_Yrs_SS0;
    age_pol_col(s_idx)    = SA.Grid_Age_Yrs_Pol;
    mov_ss0_col(s_idx)    = 100.0 * SA.Gross_Mover_Share_Cohort_SS0;
    mov_pol_col(s_idx)    = 100.0 * SA.Gross_Mover_Share_Cohort_Pol;
    d_mov_col(s_idx)      = 100.0 * SA.Delta_Mover_Share_Cohort;
    net_psh_col(s_idx)    = 100.0 * SA.Net_Push_Wedge_Cohort;
    net_pll_col(s_idx)    = 100.0 * SA.Net_Pull_Wedge_Cohort;
    ind_tot_col(s_idx)    = 100.0 * SA.Gross_Induced_Movers_Cohort;
    ind_psh_col(s_idx)    = 100.0 * SA.Induced_Push_Cohort;
    ind_pll_col(s_idx)    = 100.0 * SA.Induced_Pull_Cohort;
    pec_pct_col(s_idx)    = SA.Pecuniary_Friction_PctGDP;
    pec_bcr_col(s_idx)    = SA.Pecuniary_Friction_BCurr_Yr;
    dis_ce_col(s_idx)     = SA.Disruption_Cost_Pop_CE_Pct;
    opt_ce_col(s_idx)     = SA.Option_Value_Lift_Pop_CE_Pct;
    qh_reg_col(s_idx)     = SA.Present_Bias_Regret_CE_Pct;
    qh_sqz_col(s_idx)     = SA.QH_Arrival_Stay_Squeeze_Pop_CE_Pct;
    haz_trp_col(s_idx)    = 100.0 * SA.Trapped_Hazard_Share;
    haz_ret_col(s_idx)    = SA.Hazard_Retreat_Mover_Pop_Share;
    haz_hrc_pct(s_idx)    = SA.Hazard_Exit_Haircut_PctGDP;
    haz_hrc_bcr(s_idx)    = SA.Hazard_Exit_Haircut_BCurr_Yr;
    oe_pop_ss0_col(s_idx) = SA.OE_Return_Pop_Flow_SS0;
    oe_pop_pol_col(s_idx) = SA.OE_Return_Pop_Flow_Pol;
    wh_pen_col(s_idx)     = SA.Whanau_Buffer_Penalty_CE_Pct;
end

num_mat = [j_ss0_col, j_pol_col, age_ss0_col, age_pol_col, ...
           mov_ss0_col, mov_pol_col, d_mov_col, net_psh_col, net_pll_col, ...
           ind_tot_col, ind_psh_col, ind_pll_col, ...
           pec_pct_col, pec_bcr_col, dis_ce_col, opt_ce_col, qh_reg_col, haz_trp_col];

var_names = {'j_SS0', 'j_Pol', 'Age_SS0_Yrs', 'Age_Pol_Yrs', ...
             'Gross_Movers_SS0_Pct', 'Gross_Movers_Pol_Pct', 'Delta_Movers_pp', ...
             'Net_Push_Wedge_pp', 'Net_Pull_Wedge_pp', ...
             'Induced_Movers_Pct', 'Induced_Push_Pct', 'Induced_Pull_Pct', ...
             'Pecuniary_Friction_PctGDP', 'Pecuniary_Friction_BCurr_Yr', ...
             'Disruption_Pop_CE_Pct', 'Option_Lift_Pop_CE_Pct', ...
             'QH_Regret_CE_Pct', 'Trapped_Hazard_Pct'};

if n_seams > 0
    T_Summary = array2table(num_mat, 'RowNames', seam_ids(:), 'VariableNames', var_names);
else
    T_Summary = array2table(zeros(0, numel(var_names)), 'VariableNames', var_names);
end

sh_ss0 = Resolve_Effective_HH_Pop_Shares(P_ss0, BaseState.StationaryDist);
sh_pol = Resolve_Effective_HH_Pop_Shares(P_pol, PolState.StationaryDist);
[nc_sh_ss0, nc_nat_ss0, nc_on_ss0] = extract_newcomer_phase2_shares(BaseState, N_reg);
[nc_sh_pol, nc_nat_pol, nc_on_pol] = extract_newcomer_phase2_shares(PolState,  N_reg);

AF = Led_F.Aggregate;
AM = Led_M.Aggregate;

Aggregate = struct( ...
    'HH_Pop_Shares_SS0',                      sh_ss0(:)', ...
    'HH_Pop_Shares_Pol',                      sh_pol(:)', ...
    'Delta_HH_Pop_Shares',                    (sh_pol(:) - sh_ss0(:))', ...
    'Newcomer_Ramp_Enabled_SS0',              nc_on_ss0, ...
    'Newcomer_Ramp_Enabled_Pol',              nc_on_pol, ...
    'Newcomer_Share_Phase2_Reg_SS0',          nc_sh_ss0(:)', ...
    'Newcomer_Share_Phase2_Reg_Pol',          nc_sh_pol(:)', ...
    'Newcomer_Share_Phase2_Reg',              nc_sh_pol(:)', ...
    'Newcomer_Share_Phase2_Nat_SS0',          nc_nat_ss0, ...
    'Newcomer_Share_Phase2_Nat_Pol',          nc_nat_pol, ...
    'Seam1_QH_Bias_Enabled_SS0',              AF.Seam1_QH_Bias_Enabled_SS0 || AM.Seam1_QH_Bias_Enabled_SS0, ...
    'Seam1_QH_Bias_Enabled_Pol',              AF.Seam1_QH_Bias_Enabled_Pol || AM.Seam1_QH_Bias_Enabled_Pol, ...
    'Seam1_QH_Beta_SS0',                      w_F_ss0 * AF.Seam1_QH_Beta_SS0 + w_M_ss0 * AM.Seam1_QH_Beta_SS0, ...
    'Seam1_QH_Beta_Pol',                      w_F_pol * AF.Seam1_QH_Beta_Pol + w_M_pol * AM.Seam1_QH_Beta_Pol, ...
    'Hazard_Retreat_Enabled_SS0',             AF.Hazard_Retreat_Enabled_SS0 || AM.Hazard_Retreat_Enabled_SS0, ...
    'Hazard_Retreat_Enabled_Pol',             AF.Hazard_Retreat_Enabled_Pol || AM.Hazard_Retreat_Enabled_Pol, ...
    'Hazard_Buyout_Recovery_Share_SS0',       w_F_ss0 * AF.Hazard_Buyout_Recovery_Share_SS0 + w_M_ss0 * AM.Hazard_Buyout_Recovery_Share_SS0, ...
    'Hazard_Buyout_Recovery_Share_Pol',       w_F_pol * AF.Hazard_Buyout_Recovery_Share_Pol + w_M_pol * AM.Hazard_Buyout_Recovery_Share_Pol, ...
    'Trapped_Hazard_Pop_Share_Reg_SS0',       w_F_ss0 .* AF.Trapped_Hazard_Pop_Share_Reg_SS0 + w_M_ss0 .* AM.Trapped_Hazard_Pop_Share_Reg_SS0, ...
    'Trapped_Hazard_Pop_Share_Reg_Pol',       w_F_pol .* AF.Trapped_Hazard_Pop_Share_Reg_Pol + w_M_pol .* AM.Trapped_Hazard_Pop_Share_Reg_Pol, ...
    'Trapped_Hazard_Pop_Share_Nat_SS0',       w_F_ss0 * AF.Trapped_Hazard_Pop_Share_Nat_SS0 + w_M_ss0 * AM.Trapped_Hazard_Pop_Share_Nat_SS0, ...
    'Trapped_Hazard_Pop_Share_Nat_Pol',       w_F_pol * AF.Trapped_Hazard_Pop_Share_Nat_Pol + w_M_pol * AM.Trapped_Hazard_Pop_Share_Nat_Pol, ...
    'Total_Hazard_Retreat_Movers_Pop_Share',  sum(haz_ret_col), ...
    'Total_Hazard_Exit_Haircut_PctGDP',       sum(haz_hrc_pct), ...
    'Total_Hazard_Exit_Haircut_BCurr_Yr',     sum(haz_hrc_bcr), ...
    'OE_Return_Migration_Enabled_SS0',        AF.OE_Return_Migration_Enabled_SS0 || AM.OE_Return_Migration_Enabled_SS0, ...
    'OE_Return_Migration_Enabled_Pol',        AF.OE_Return_Migration_Enabled_Pol || AM.OE_Return_Migration_Enabled_Pol, ...
    'OE_Init_Emig_Cohort_Share_SS0',          w_F_ss0 * AF.OE_Init_Emig_Cohort_Share_SS0 + w_M_ss0 * AM.OE_Init_Emig_Cohort_Share_SS0, ...
    'OE_Init_Emig_Cohort_Share_Pol',          w_F_pol * AF.OE_Init_Emig_Cohort_Share_Pol + w_M_pol * AM.OE_Init_Emig_Cohort_Share_Pol, ...
    'OE_Cumulative_Return_Share_Of_Emig_SS0', w_F_ss0 * AF.OE_Cumulative_Return_Share_Of_Emig_SS0 + w_M_ss0 * AM.OE_Cumulative_Return_Share_Of_Emig_SS0, ...
    'OE_Cumulative_Return_Share_Of_Emig_Pol', w_F_pol * AF.OE_Cumulative_Return_Share_Of_Emig_Pol + w_M_pol * AM.OE_Cumulative_Return_Share_Of_Emig_Pol, ...
    'OE_Cumulative_Return_By_Reg_SS0',        w_F_ss0 .* AF.OE_Cumulative_Return_By_Reg_SS0 + w_M_ss0 .* AM.OE_Cumulative_Return_By_Reg_SS0, ...
    'OE_Cumulative_Return_By_Reg_Pol',        w_F_pol .* AF.OE_Cumulative_Return_By_Reg_Pol + w_M_pol .* AM.OE_Cumulative_Return_By_Reg_Pol, ...
    'OE_Native_Dom_Share_Terminal_SS0',       w_F_ss0 * AF.OE_Native_Dom_Share_Terminal_SS0 + w_M_ss0 * AM.OE_Native_Dom_Share_Terminal_SS0, ...
    'OE_Native_Dom_Share_Terminal_Pol',       w_F_pol * AF.OE_Native_Dom_Share_Terminal_Pol + w_M_pol * AM.OE_Native_Dom_Share_Terminal_Pol, ...
    'Total_OE_Return_Pop_Share_SS0',          sum(oe_pop_ss0_col), ...
    'Total_OE_Return_Pop_Share_Pol',          sum(oe_pop_pol_col), ...
    'Total_Pecuniary_Friction_PctGDP',        sum(pec_pct_col), ...
    'Total_Pecuniary_Friction_BCurr_Yr',      sum(pec_bcr_col), ...
    'Total_Disruption_Pop_CE_Pct',            sum(dis_ce_col), ...
    'Total_Disruption_BCurr_Yr',              ce_bcurr_sc * sum(dis_ce_col), ...
    'Whanau_Buffer_Penalty_CE_Pct',           sum(wh_pen_col), ...
    'Total_Whanau_Buffer_Penalty_Pop_CE_Pct', sum(wh_pen_col), ...
    'Total_Whanau_Buffer_Penalty_BCurr_Yr',   ce_bcurr_sc * sum(wh_pen_col), ...
    'Present_Bias_Regret_CE_Pct',             sum(qh_reg_col), ...
    'Total_Present_Bias_Regret_Pop_CE_Pct',   sum(qh_reg_col), ...
    'Total_Present_Bias_Regret_BCurr_Yr',     ce_bcurr_sc * sum(qh_reg_col), ...
    'QH_PreParenting_Stay_Squeeze_Pop_CE_Pct',sum(qh_sqz_col), ...
    'Total_Option_Lift_Pop_CE_Pct',           sum(opt_ce_col), ...
    'Total_Option_Lift_BCurr_Yr',             ce_bcurr_sc * sum(opt_ce_col), ...
    'Total_Induced_Push_pp_Sum',              sum(ind_psh_col), ...
    'Total_Induced_Pull_pp_Sum',              sum(ind_pll_col), ...
    'Total_Induced_Movers_pp_Sum',            sum(ind_tot_col));

ByGender = struct( ...
    'Enabled',         true, ...
    'Pop_Share_F_SS0', w_F_ss0, ...
    'Pop_Share_M_SS0', w_M_ss0, ...
    'Pop_Share_F_Pol', w_F_pol, ...
    'Pop_Share_M_Pol', w_M_pol, ...
    'Female',          Led_F, ...
    'Male',            Led_M, ...
    'Gap_F_Minus_M',   struct('BySeam', Gap_BySeam));

Ledger = struct( ...
    'Profile_ID',        P_pol.Profile_ID, ...
    'Currency_ISO',      P_pol.Currency_ISO, ...
    'Regions',           {Regions}, ...
    'Seam_IDs',          {seam_ids}, ...
    'Annual_Model_GDP0', y_gdp_ann_ss0, ...
    'BySeam',            BySeam, ...
    'ByGender',          ByGender, ...
    'Aggregate',         Aggregate, ...
    'Table_SeamSummary', T_Summary);
end

function SA = blend_seam_gender_pair(SF, SM, w_F, w_M, off_reg)
SA      = SF;
flds    = fieldnames(SF);
skip_fn = {'Seam_ID', 'j_idx_SS0', 'j_idx_Pol', 'Grid_Age_Yrs_SS0', 'Grid_Age_Yrs_Pol', ...
           'Seam1_QH_Bias_Enabled_Pol', 'Seam1_QH_Beta_Pol', ...
           'Induced_Push_Share', 'Induced_Pull_Share', 'Trapped_Hazard_Cond_Share'};
for k = 1:numel(flds)
    fn = flds{k};
    if ~any(strcmp(fn, skip_fn)) && isnumeric(SF.(fn)) && isnumeric(SM.(fn))
        SA.(fn) = w_F .* SF.(fn) + w_M .* SM.(fn);
    end
end
if isfield(SF, 'Seam1_QH_Bias_Enabled_Pol')
    SA.Seam1_QH_Bias_Enabled_Pol = SF.Seam1_QH_Bias_Enabled_Pol || SM.Seam1_QH_Bias_Enabled_Pol;
end
SA.Induced_Push_Share = SA.Induced_Push_Cohort / max(1e-15, SA.Gross_Induced_Movers_Cohort);
SA.Induced_Pull_Share = SA.Induced_Pull_Cohort / max(1e-15, SA.Gross_Induced_Movers_Cohort);
if SA.Hazard_PreSeam_Cohort_Share > 0.0
    SA.Trapped_Hazard_Cond_Share = SA.Trapped_Hazard_Share / max(1e-15, SA.Hazard_PreSeam_Cohort_Share);
else
    SA.Trapped_Hazard_Cond_Share = 0.0;
end
end
