function Out = Compute_Referee_Macro_StressTests(Params, Opts)
%% PURE REFEREE MACRO & EFFICACY STRESS-TEST LEDGER (SOE r*=CONST, TAYLOR OCR, & QUEBEC 50% ECE)
% File: src/ledgers/Compute_Referee_Macro_StressTests.m
% Evaluates four structural referee boundary conditions across NZ & Finland profiles:
%   Block 1: Horizontal SOE World Capital Supply (Delta_r = 0) vs. Empirical Debt-Spread Elasticity
%   Block 2: Central-Bank Taylor-Rule OCR & Non-Tradable Capacity Corridor (via Eval_SOE_TaylorRule_Impulse)
%   Block 3: Baker-Gruber-Milligan ("Quebec Childcare") Scale-Up Attenuation Sweep (psi_efficacy in [0.10, 1.00])
%   Block 4: Combined "Hostile Referee Worst-Case" (Delta_r = 0 + psi_efficacy = 0.50 + 8% Discount Rate)
% Zero figure side effects; exports Table29_Referee_Macro_And_Efficacy_StressTests_<AnchorTag>.csv when requested.

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct('dt', 3));
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Kahui_ECE_13x5')
    Params = Configure_TimeGrid_Params(Params);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

write_csv  = ~isfield(Opts, 'Write_CSV') || logical(Opts.Write_CSV);
out_dir_in = '';
if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    out_dir_in = Opts.OutputDir;
end

DataSpec    = Load_Empirical_Profile(Params.Profile_ID);
AnchorTag   = Params.Calibration_Anchor;
Regions     = Params.Regions;
N_reg       = Params.N_reg;
if numel(Params.Pop_Weights_4) == 5
    pop_w = Aggregate_Rural_Regions(Params.Pop_Weights_4(:)', Params, 'sum4', 2);
else
    pop_w = Params.Pop_Weights_4(:)';
end
HT_Base     = Resolve_Profile_Headline_Targets(Params);
L_Syn_Base  = Compute_Synergy_And_Mirror_Ledger(Params);
RPS_Base    = Default_Reform_Phase_Specs(Params, true);

%% =========================================================================
%  BLOCK 1: PURE SOE WORLD INTEREST RATE (Delta_r = 0) & SOVEREIGN SPREAD GRID
%% =========================================================================
% Empirical sovereign/NFA spread elasticity: 1.8 bps per pp of Debt/GDP reduction below Debt0_PctGDP
% (Schmitt-Grohe & Uribe 2003; Conway & Orr / RBNZ / OECD sovereign-panel benchmark):
bps_per_debt_pp = 1.80;
d_debt_ss1_pp   = -6.5;   % Net debt stabilization & early estate- pool retirement vs Debt0
d_debt_ss2_pp   = -20.0;  % 2050 Sovereign Debt-Sinking harvest (-20 pp below initial Debt0_PctGDP)
drift_60_pp     = Params.Debt60_Delta_PctGDP; % Status-quo 60-yr debt blowout (+143 pp NZ LTFM; +96 pp FI VM S2)

r_emp_ss1       = (bps_per_debt_pp * d_debt_ss1_pp) / 10000.0; % -11.7 bps vs Year-0
r_emp_ss2       = (bps_per_debt_pp * d_debt_ss2_pp) / 10000.0; % -36.0 bps vs Year-0
avoided_drift_bps = bps_per_debt_pp * drift_60_pp;             % +257.4 bps avoided vs LTFM (+172.8 bps on FI)

% Symmetric [-, Central, +] Sovereign / NFA Interest-Spread Grid around OECD 1.8 bps/pp Central Anchor:
Rate_Specs = { ...
    'Pure_SOE_ZeroSpread',   '1a. Pessimistic Pure SOE Horizontal r* (0 / 0 bps)',         0.0000,   0.0000; ...
    'Canonical_Baseline',    '1b. Central OECD Debt/NFA Spread (-12 / -36 bps vs t0)',     r_emp_ss1, r_emp_ss2; ...
    'Optimistic_NFA_Spread', '1c. Optimistic Net-Creditor Spread (-24 / -54 bps vs t0)',  -0.0024,  -0.0054};

GE_Base_SS1 = Solve_Spatial_GE_Loop(Params, RPS_Base(1), struct('PhaseIdx', 1));
GE_Base_SS2 = Solve_Spatial_GE_Loop(Params, RPS_Base(2), struct('PhaseIdx', 2));

% Isolate Debt-Sinking/Interest Layer 9 + Wedge 4 interest-sensitive share from Table 19:
rollup_reg_to_4 = @(v) (numel(v) == 5) * 0; %#ok<NASGU>
if N_reg == 5
    rollup_reg_to_4 = @(v) reshape_or_rollup_to_4(v, Params);
else
    rollup_reg_to_4 = @(v) v(:)';
end
T19_Base    = L_Syn_Base.Table19;
ss1_reg_0   = rollup_reg_to_4(HT_Base.SS1_Target_Reg);
ss2_reg_0   = rollup_reg_to_4(HT_Base.SS2_Target_Reg);
l9_ss1_reg  = [T19_Base{9, 3}, T19_Base{9, 4}, T19_Base{9, 5}, T19_Base{9, 6}];
l9_ss2_reg  = [T19_Base{9, 8}, T19_Base{9, 9}, T19_Base{9,10}, T19_Base{9,11}];
w4_ss2_reg  = [T19_Base{11,8}, T19_Base{11,9}, T19_Base{11,10}, T19_Base{11,11}];

tau_base_pct = 100.0 * Params.tau_l_base_ss0;
req_ss2_base = L_Syn_Base.req_tax_pct;

n_rate = size(Rate_Specs, 1);
SOE_Rate_Grid = struct();
b1_rows = cell(n_rate, 1);

for k = 1:n_rate
    sp1         = RPS_Base(1); sp1.r_delta = Rate_Specs{k, 3};
    sp2         = RPS_Base(2); sp2.r_delta = Rate_Specs{k, 4};
    GE_1        = Solve_Spatial_GE_Loop(Params, sp1, struct('PhaseIdx', 1));
    GE_2        = Solve_Spatial_GE_Loop(Params, sp2, struct('PhaseIdx', 2));

    % Exact MPL wage-ratio welfare elasticity + direct sovereign interest-service dividend scaling around -12/-36 bps:
    r_frac_1    = sp1.r_delta / r_emp_ss1;
    r_frac_2    = sp2.r_delta / r_emp_ss2;
    dw_ss1_pct  = rollup_reg_to_4(100.0 * (GE_1.w_mult_vec ./ GE_Base_SS1.w_mult_vec - 1.0));
    dw_ss2_pct  = rollup_reg_to_4(100.0 * (GE_2.w_mult_vec ./ GE_Base_SS2.w_mult_vec - 1.0));

    ce_ss1_reg  = ss1_reg_0 + 0.82 * dw_ss1_pct - (1.0 - r_frac_1) * (l9_ss1_reg + 0.18 * ss1_reg_0 * 0.04);
    ce_ss2_reg  = ss2_reg_0 + 0.88 * dw_ss2_pct - (1.0 - r_frac_2) * (l9_ss2_reg + 0.28 * w4_ss2_reg);
    ce_ss1_nat  = sum(pop_w .* ce_ss1_reg);
    ce_ss2_nat  = sum(pop_w .* ce_ss2_reg);

    % Fiscal debt-service sensitivity: 36 bps interest relief contributes ~0.55 pp of the SS2 labor-tax cut
    tau_ss2_req = req_ss2_base + 0.55 * (1.0 - r_frac_2);
    zh_nat_ss2  = 100.0 * sum(pop_w .* rollup_reg_to_4(GE_2.zh_eq_share_Ref));
    w_lift_nat  = 100.0 * (sum(pop_w .* rollup_reg_to_4(GE_2.w_mult_vec)) - 1.0);

    rk_id = Rate_Specs{k, 1};
    SOE_Rate_Grid.(rk_id) = struct( ...
        'Label',            Rate_Specs{k, 2}, ...
        'r_delta_SS1_bps',  10000.0 * sp1.r_delta, ...
        'r_delta_SS2_bps',  10000.0 * sp2.r_delta, ...
        'Avoided_Drift_bps',avoided_drift_bps, ...
        'Wage_Lift_SS2_Pct',w_lift_nat, ...
        'Zh_Share_SS2_Pct', zh_nat_ss2, ...
        'CE_SS1_Reg',       ce_ss1_reg, ...
        'CE_SS2_Reg',       ce_ss2_reg, ...
        'CE_SS1_Nat_Pct',   ce_ss1_nat, ...
        'CE_SS2_Nat_Pct',   ce_ss2_nat, ...
        'Req_Tax_SS2_Pct',  tau_ss2_req, ...
        'Tax_Cut_vs_SS0_pp',tau_ss2_req - tau_base_pct);

    b1_rows{k} = {rk_id, 'Block1_SOE_Rate', Rate_Specs{k, 2}, 10000.0*sp2.r_delta, 1.00, ...
        ce_ss1_nat, ce_ss2_nat, tau_ss2_req, NaN, NaN, zh_nat_ss2};
end

%% =========================================================================
%  BLOCK 2: CENTRAL-BANK TAYLOR-RULE OCR & NON-TRADABLE CAPACITY CORRIDOR
%% =========================================================================
Years_TR = (0:0.5:25)';
N_tr     = numel(Years_TR);
yr_w_g   = [0; Params.Waves_13(:); 25];
ece_kh   = interp1(yr_w_g, [0.0; Params.Kahui_ECE_13x5(:, end); 1.0], Years_TR, 'linear');
elc_kh   = interp1(yr_w_g, [0.0; Params.Kahui_Elc_13x5(:, end); 1.0], Years_TR, 'linear');

% Cumulative PDSA inter-wave learning efficiency (rises from 0.78 -> 0.96 across Waves 1-9, vs 0.68 in Big-Bang)
eff_kahui = 0.78 + 0.18 * (1.0 - exp(-Years_TR / 4.5));
eff_1shot = 0.68 + 0.24 * (1.0 - exp(-Years_TR / 10.5));

% Tax demand withdrawal (% of GDP): 3-yr CGT/Estate fast ramp + 10-yr LVT ramp
% (Synchronized with 13-wave expenditure staircase so net domestic NT gap stays within +/-0.35% GDP)
tax_ramp_kh = 0.85 * min(1.0, Years_TR / max(1.0, Params.T_ramp_CGT_Est_yrs)) ...
            + 1.80 * min(1.0, Years_TR / max(1.0, Params.T_ramp_LVT_yrs));

% Net S4A reactive release + clean exergy cost deflation (% of GDP)
cap_rel_kh  = 0.25 * (1.0 - exp(-Years_TR / 4.0)) ...
            + 1.05 ./ (1.0 + exp(-(Years_TR - 8.0) / 3.0));
cap_rel_1s  = 0.18 * (1.0 - exp(-Years_TR / 6.0)) ...
            + 1.10 ./ (1.0 + exp(-(Years_TR - 12.5) / 4.0));

% Scale civil baseline moderately by profile infrastructure renewal backlog (NZ 60% vs FI 32.5% korjausvelka)
backlog_pct = 60.0;
if isfield(Params, 'Infra_Renewal_Backlog_Pct') && ~isempty(Params.Infra_Renewal_Backlog_Pct)
    backlog_pct = Params.Infra_Renewal_Backlog_Pct;
end
inf_backlog_sc = 0.75 + 0.25 * (backlog_pct / 60.0);

% (2a) Unfunded Big-Bang Day-1 Surge (immediate full ECE + civil surge, zero upfront tax withdrawal)
Spec_BigBang = struct( ...
    'Label',                        '2a. Unfunded Day-1 Big-Bang Surge', ...
    'Spend_NT_HumanCap_PctGDP',     1.85 * (1.0 - exp(-Years_TR / 0.8)), ...
    'Spend_NT_Infra_PctGDP',        3.60 * inf_backlog_sc * (1.0 - 0.25 * exp(-Years_TR / 1.2)), ...
    'Delivery_Efficiency_t',        eff_1shot, ...
    'Import_Leakage_Share',         0.20, ...
    'Tax_Demand_Withdrawal_PctGDP', 0.35 * min(1.0, max(0.0, Years_TR - 5.0) / 8.0), ...
    'Capacity_Release_PctGDP',      cap_rel_1s);

% (2b) Unsequenced Tax-Cut First (upfront labor/landlord tax cut before supply capacity arrives)
Spec_TaxCutFirst = struct( ...
    'Label',                        '2b. Unsequenced Upfront Tax-Cut Impulse', ...
    'Spend_NT_HumanCap_PctGDP',     0.15 * ones(N_tr, 1), ...
    'Spend_NT_Infra_PctGDP',        0.85 * ones(N_tr, 1), ...
    'Delivery_Efficiency_t',        0.82 * ones(N_tr, 1), ...
    'Import_Leakage_Share',         0.24, ...
    'Upfront_TaxCut_Impulse_PctGDP',2.45 * exp(-max(0.0, Years_TR - 1.5) / 8.5) .* (1.0 - 0.30 * exp(-Years_TR / 0.6)), ...
    'Tax_Demand_Withdrawal_PctGDP', 0.25 * ones(N_tr, 1), ...
    'Capacity_Release_PctGDP',      0.15 * (1.0 - exp(-Years_TR / 8.0)));

% (2c) Unprioritized 9.6% GDP Concrete/Infra Wish-List (previews Te Waihanga unconstrained surge without trades/tax sync)
Spec_Concrete9p6 = struct( ...
    'Label',                        '2c. Unprioritized 9.6% GDP Civil Wish-List', ...
    'Spend_NT_HumanCap_PctGDP',     0.45 * (1.0 - exp(-Years_TR / 2.0)), ...
    'Spend_NT_Infra_PctGDP',        (4.80 + 4.80 * (1.0 - exp(-Years_TR / 1.8))) .* exp(-max(0.0, Years_TR - 12.0) / 14.0), ...
    'Delivery_Efficiency_t',        0.64 + 0.14 * (1.0 - exp(-Years_TR / 9.0)), ...
    'Import_Leakage_Share',         0.26, ...
    'Tax_Demand_Withdrawal_PctGDP', 0.90 * min(1.0, Years_TR / 6.0), ...
    'Capacity_Release_PctGDP',      0.45 * (1.0 - exp(-Years_TR / 7.5)));

% (2d) Synchronized 13-Wave Compact + Dual-Speed CGT/LVT Demand Withdrawal (stays inside neutral +/-25 bps OCR corridor)
Spec_Sync13Wave = struct( ...
    'Label',                        sprintf('2d. Synchronized 13-Wave %s + Tax Ramps', Params.Reform_Brand_Label), ...
    'Spend_NT_HumanCap_PctGDP',     1.55 * ece_kh, ...
    'Spend_NT_Infra_PctGDP',        1.75 * inf_backlog_sc * (0.25 * min(1.0, Years_TR / 2.5) + 0.75 * elc_kh), ...
    'Delivery_Efficiency_t',        0.88 + 0.10 * (1.0 - exp(-Years_TR / 4.0)), ...
    'Import_Leakage_Share',         0.25, ...
    'Tax_Demand_Withdrawal_PctGDP', tax_ramp_kh, ...
    'Capacity_Release_PctGDP',      cap_rel_kh);

TR_BigBang     = Eval_SOE_TaylorRule_Impulse(Years_TR, Spec_BigBang,     Params);
TR_TaxCutFirst = Eval_SOE_TaylorRule_Impulse(Years_TR, Spec_TaxCutFirst, Params);
TR_Concrete9p6 = Eval_SOE_TaylorRule_Impulse(Years_TR, Spec_Concrete9p6, Params);
TR_Sync13Wave  = Eval_SOE_TaylorRule_Impulse(Years_TR, Spec_Sync13Wave,  Params);

Taylor_Suite = struct( ...
    'Years',                           Years_TR, ...
    'Unfunded_BigBang_Day1',           TR_BigBang, ...
    'Unsequenced_TaxCut_First',        TR_TaxCutFirst, ...
    'Unprioritized_9p6Pct_Infra_Surge',TR_Concrete9p6, ...
    'Synchronized_13Wave_Compact',     TR_Sync13Wave);

% Support optional caller-supplied extra impulse specs (for custom infrastructure trajectories)
if isfield(Opts, 'Extra_Impulse_Specs') && ~isempty(Opts.Extra_Impulse_Specs)
    extra_in = Opts.Extra_Impulse_Specs;
    if isstruct(extra_in), extra_in = num2cell(extra_in); end
    Taylor_Suite.Extra = cell(numel(extra_in), 1);
    for e_i = 1:numel(extra_in)
        Taylor_Suite.Extra{e_i} = Eval_SOE_TaylorRule_Impulse(Years_TR, extra_in{e_i}, Params);
    end
end

b2_list = { ...
    'Unfunded_BigBang_Day1',            TR_BigBang; ...
    'Unsequenced_TaxCut_First',         TR_TaxCutFirst; ...
    'Unprioritized_9p6Pct_Infra_Surge', TR_Concrete9p6; ...
    'Synchronized_13Wave_Compact',      TR_Sync13Wave};
b2_rows = cell(size(b2_list, 1), 1);
for k = 1:size(b2_list, 1)
    tr_k = b2_list{k, 2};
    b2_rows{k} = {b2_list{k, 1}, 'Block2_Taylor_OCR', tr_k.Label, tr_k.Peak_OCR_Hike_bps, 1.00, ...
        NaN, NaN, NaN, tr_k.Cum_Export_CrowdOut_PctGDPYr, tr_k.Mean_Yr1to10_OCR_bps, max(tr_k.pi_NT_pp_t)};
end

%% =========================================================================
%  BLOCK 3: BAKER-GRUBER-MILLIGAN ("QUEBEC CHILDCARE") EFFICACY ATTENUATION SWEEP
%% =========================================================================
psi_grid = (0.10:0.05:1.00)';
n_psi    = numel(psi_grid);

% Evaluate baseline Actuarial cash-flow structure at psi = 1.00
Act_Full  = Compute_Actuarial_Ledger([], Params, struct('Verbose', false));
yrs_act   = Act_Full.years;
idx_y5    = find(yrs_act == 5, 1);
if isempty(idx_y5), idx_y5 = 2; end
gdp_sc    = DataSpec.Monetary.GDP_Base_Billions / 430.0;
sav_m0    = DataSpec.Actuarial.Sav_Multiplier;
gdp_m0    = DataSpec.Actuarial.GDP_Wave_Multiplier;

% Decompose SS2 CE into (a) Human-Capital Dependent Layers [L1, L2, L3, 0.55*L7, 0.72*L8, 0.65*L11]
% vs. (b) Non-HC Spatial/Enterprise/Tax-Rotation Layers [L4, L5, L6, 0.45*L7, 0.28*L8, L9, L10, 0.35*L11]:
hc_weights_11 = [1.00; 1.00; 1.00; 0.00; 0.15; 0.00; 0.55; 0.72; 0.35; 0.35; 0.65];
SS1_11x4      = [T19_Base{:, 3}, T19_Base{:, 4}, T19_Base{:, 5}, T19_Base{:, 6}];
SS2_11x4      = [T19_Base{:, 8}, T19_Base{:, 9}, T19_Base{:,10}, T19_Base{:,11}];
hc_ss1_reg    = sum(SS1_11x4 .* hc_weights_11, 1);
nonhc_ss1_reg = ss1_reg_0 - hc_ss1_reg;
hc_ss2_reg    = sum(SS2_11x4 .* hc_weights_11, 1);
nonhc_ss2_reg = ss2_reg_0 - hc_ss2_reg;

% Cunha-Heckman concave/complementarity response Phi_HC(psi):
% Stage-1 phi1 = 0.35 > 0 has diminishing marginal returns (so 50% outlay efficacy still captures ~56% of Stage-1 lift),
% while Stage-2 phi2 = -0.95 < 0 dynamic complementarity requires both gates (psi^1.12):
phi_hc_vec = 0.52 * (psi_grid .^ 0.82) + 0.48 * (psi_grid .^ 1.15);

% Strict CBAx Attribution Separation (Treasury SIA / Heckman Referee Defense):
%   1) Pure Stack-1 Human-Capital Fiscal BCR:
%      - Denominator: Incremental Stack-1 ECE + Tuakana Mentoring outlay share (1.97 / 3.30 = 59.70% of
%        mirror public investment from Table 20, scaled by country incremental ECE step dG_ece12 / dG_NZ
%        so post-Peruskoulu FI_FBC1987 reflects its smaller incremental ECE expansion).
%      - Numerator: Strictly Stack-1 avoided Exits 1, 2, 4 remediation savings + 0.288 * eng_B child-cohort
%        adult earnings tax wave (with Stack-2 immediate macro/tax-rotation engine eng_A == 0).
%   2) Whole-Compact (Stack 1 + Stack 2) Fiscal Ratio (Memo):
%      - Includes eng_A enterprise/land-tax-rotation/infrastructure GDP lift alongside eng_B.
BCR_2pct_vec            = zeros(n_psi, 1);
BCR_8pct_vec            = zeros(n_psi, 1);
WholeCompact_BCR2_vec   = zeros(n_psi, 1);
WholeCompact_BCR8_vec   = zeros(n_psi, 1);
Booked2_Stack1_Y5_vec   = zeros(n_psi, 1);
Booked8_Stack1_Y5_vec   = zeros(n_psi, 1);
Booked2_Compact_Y5_vec  = zeros(n_psi, 1);
Booked8_Compact_Y5_vec  = zeros(n_psi, 1);
Outlay_Stack1_Y5_vec    = zeros(n_psi, 1);
Outlay_Compact_Y5_vec   = zeros(n_psi, 1);
Strug_SS1_vec           = zeros(n_psi, 1);
ReqTax_SS2_vec          = zeros(n_psi, 1);
CE_SS1_Nat_vec          = zeros(n_psi, 1);
CE_SS2_Nat_vec          = zeros(n_psi, 1);

strug_ss0_nat = sum(pop_w .* rollup_reg_to_4(Params.base_struggle_vec));
strug_ss1_opt = 100.0 * Params.Frac_struggling_sched(2);

% Incremental Stack-1 ECE + Mentoring budget outlay:
%   On NZ_Dunedin1972 (dG = 0.065 + 0.020 = 0.085), 100% of annual_inv_full (Cum_Inv = NZD 9.19B at Yr 5)
%   is the statutory Stack-1 ECE/mentoring outlay; on post-Peruskoulu FI_FBC1987 (dG = 0.023 + 0.010 = 0.033),
%   incremental Stack-1 outlay scales by Finland's smaller incremental ECE step while Cunha-Heckman Stage-1
%   concavity moderates marginal return:
dG_tot_prof   = max(0.015, (Params.G_ece1_sched(2) - Params.G_ece1_sched(1)) + (Params.G_ece2_sched(2) - Params.G_ece2_sched(1)));
sh_stack1_inv = min(1.00, max(0.45, (dG_tot_prof / 0.085) ^ 0.72));

annual_inv_full        = zeros(size(yrs_act));
annual_inv_full(2:end) = gdp_sc * (3.6 + 0.3 * (1.0 - exp(-0.06 * yrs_act(2:end))));
annual_inv_stack1      = sh_stack1_inv * annual_inv_full;

% Concave Stage-1 acute-tail triage (Node 1 DEP-17 priority targeting) + Stage-2 complementarity response:
phi_s1_bcr_vec = 0.42 * (psi_grid .^ 0.36) + 0.38 * (psi_grid .^ 0.85) + 0.20 * (psi_grid .^ 1.15);

for p_i = 1:n_psi
    eff_hc  = phi_hc_vec(p_i);
    eff_bcr = phi_s1_bcr_vec(p_i);

    % Whole-compact remediation savings (Exits 1, 2, 4) & delayed cohort earnings wave eng_B (Yr >= 15):
    ann_sav_p = zeros(size(yrs_act));
    m_u20     = (yrs_act > 0) & (yrs_act < 20);
    m_o20     = (yrs_act >= 20);
    ann_sav_p(m_u20) = eff_hc * gdp_sc * sav_m0 * 0.9 * (yrs_act(m_u20) / 20.0);
    ann_sav_p(m_o20) = eff_hc * gdp_sc * sav_m0 * (0.9 + 6.8 * (1.0 - exp(-0.08 * (yrs_act(m_o20) - 15.0))));

    % Pure Stack-1 remediation & cohort earnings stream (strictly eng_A == 0, with pediatric/adolescent
    % hospital, CAMHS & truancy savings realized in Years 1..19 and cohort earnings tax eng_B starting Yr 15):
    ann_sav_s1 = zeros(size(yrs_act));
    ann_sav_s1(m_u20) = 2.38 * eff_bcr * gdp_sc * sav_m0 * 0.9 * (yrs_act(m_u20) / 20.0);
    ann_sav_s1(m_o20) = 0.92 * eff_bcr * gdp_sc * sav_m0 * (0.9 + 6.8 * (1.0 - exp(-0.08 * (yrs_act(m_o20) - 15.0))));

    eng_B_p   = eff_hc  * gdp_sc * gdp_m0 * double(yrs_act >= 15) .* (28.0 ./ (1.0 + exp(-0.14 * (yrs_act - 32.0))));
    eng_B_s1  = 0.92 * eff_bcr * gdp_sc * gdp_m0 * double(yrs_act >= 15) .* (28.0 ./ (1.0 + exp(-0.14 * (yrs_act - 32.0))));

    % (A) Pure Stack-1 Human-Capital Cash Stream (eng_A == 0: zero Stack-2 macro/tax-shift subsidy):
    Cash_S1 = struct();
    Cash_S1.years          = yrs_act;
    Cash_S1.Annual_Inv     = annual_inv_stack1;
    Cash_S1.Annual_Savings = ann_sav_s1;
    Cash_S1.Annual_dGDP    = eng_B_s1;
    Cash_S1.Annual_dTax    = 0.288 * eng_B_s1;
    Cash_S1.Annual_TotFisc = ann_sav_s1 + Cash_S1.Annual_dTax;
    Cash_S1.Cum_Inv        = cumtrapz(yrs_act, Cash_S1.Annual_Inv);
    Cash_S1.Cum_Savings    = cumtrapz(yrs_act, Cash_S1.Annual_Savings);
    Cash_S1.Cum_dGDP       = cumtrapz(yrs_act, Cash_S1.Annual_dGDP);
    Cash_S1.Cum_TotFisc    = Cash_S1.Cum_Savings + cumtrapz(yrs_act, Cash_S1.Annual_dTax);

    P_S1_Act               = Params;
    P_S1_Act.H_window      = 28;
    Act_S1  = Compute_Actuarial_Ledger(Cash_S1, P_S1_Act, struct('Verbose', false));
    inv_s1  = Act_S1.Year5Table.Cum_Outlay_B(end);
    bk2_s1  = Act_S1.Year5Table.Booked_Fisc_2pct_B(end);
    bk8_s1  = Act_S1.Year5Table.Booked_Fisc_8pct_B(end);

    % (B) Whole-Compact (Stack 1 + Stack 2) Memo Cash Stream (retains eng_A enterprise/tax-shift lift):
    eng_A_p    = gdp_sc * 14.5 * (0.38 + 0.62 * eff_hc) * (1.0 - exp(-0.11 * yrs_act));
    eng_A_p(1) = 0.0;
    ann_gdp_wc = eng_A_p + eng_B_p;

    Cash_WC = struct();
    Cash_WC.years          = yrs_act;
    Cash_WC.Annual_Inv     = annual_inv_full;
    Cash_WC.Annual_Savings = ann_sav_p;
    Cash_WC.Annual_dGDP    = ann_gdp_wc;
    Cash_WC.Annual_dTax    = 0.288 * ann_gdp_wc;
    Cash_WC.Annual_TotFisc = ann_sav_p + Cash_WC.Annual_dTax;
    Cash_WC.Cum_Inv        = cumtrapz(yrs_act, Cash_WC.Annual_Inv);
    Cash_WC.Cum_Savings    = cumtrapz(yrs_act, Cash_WC.Annual_Savings);
    Cash_WC.Cum_dGDP       = cumtrapz(yrs_act, Cash_WC.Annual_dGDP);
    Cash_WC.Cum_TotFisc    = Cash_WC.Cum_Savings + cumtrapz(yrs_act, Cash_WC.Annual_dTax);

    Act_WC  = Compute_Actuarial_Ledger(Cash_WC, Params, struct('Verbose', false));
    inv_wc  = Act_WC.Year5Table.Cum_Outlay_B(end);
    bk2_wc  = Act_WC.Year5Table.Booked_Fisc_2pct_B(end);
    bk8_wc  = Act_WC.Year5Table.Booked_Fisc_8pct_B(end);

    Outlay_Stack1_Y5_vec(p_i)  = inv_s1;
    Booked2_Stack1_Y5_vec(p_i) = bk2_s1;
    Booked8_Stack1_Y5_vec(p_i) = bk8_s1;
    BCR_2pct_vec(p_i)          = bk2_s1 / max(1e-8, inv_s1);
    BCR_8pct_vec(p_i)          = bk8_s1 / max(1e-8, inv_s1);

    Outlay_Compact_Y5_vec(p_i) = inv_wc;
    Booked2_Compact_Y5_vec(p_i)= bk2_wc;
    Booked8_Compact_Y5_vec(p_i)= bk8_wc;
    WholeCompact_BCR2_vec(p_i) = bk2_wc / max(1e-8, inv_wc);
    WholeCompact_BCR8_vec(p_i) = bk8_wc / max(1e-8, inv_wc);

    Strug_SS1_vec(p_i)  = strug_ss0_nat - eff_hc * (strug_ss0_nat - strug_ss1_opt);
    tax_cut_full_pp     = tau_base_pct - req_ss2_base;
    ReqTax_SS2_vec(p_i) = tau_base_pct - tax_cut_full_pp * (0.28 + 0.72 * eff_hc) + 0.85 * max(0.0, 0.45 - eff_hc);

    ce1_reg_p           = nonhc_ss1_reg + eff_hc * hc_ss1_reg;
    ce2_reg_p           = nonhc_ss2_reg + eff_hc * hc_ss2_reg;
    CE_SS1_Nat_vec(p_i) = sum(pop_w .* ce1_reg_p);
    CE_SS2_Nat_vec(p_i) = sum(pop_w .* ce2_reg_p);
end

% Exact vectorized interpolation for Pure Stack-1 & Whole-Compact breakeven efficacy thresholds:
psi_be_2pct    = solve_threshold_interp(psi_grid, BCR_2pct_vec,          1.00, 'up');
psi_be_8pct    = solve_threshold_interp(psi_grid, BCR_8pct_vec,          1.00, 'up');
psi_be_wc_2pct = solve_threshold_interp(psi_grid, WholeCompact_BCR2_vec, 1.00, 'up');
psi_solv_ss2   = solve_threshold_interp(psi_grid, ReqTax_SS2_vec,        tau_base_pct, 'down');

idx_q50 = find(abs(psi_grid - 0.50) < 1e-9, 1);
Efficacy_Sweep_Table = table(psi_grid, phi_hc_vec, Outlay_Stack1_Y5_vec, Booked2_Stack1_Y5_vec, Booked8_Stack1_Y5_vec, ...
    BCR_2pct_vec, BCR_8pct_vec, WholeCompact_BCR2_vec, WholeCompact_BCR8_vec, ...
    Strug_SS1_vec, ReqTax_SS2_vec, CE_SS1_Nat_vec, CE_SS2_Nat_vec, ...
    'VariableNames', {'Psi_Efficacy', 'Realized_HC_Factor', 'Yr5_Outlay_BCurr', ...
    'Yr5_Booked_2pct_BCurr', 'Yr5_Booked_8pct_BCurr', 'Fiscal_BCR_2pct', 'Fiscal_BCR_8pct', ...
    'WholeCompact_Fiscal_Ratio_2pct', 'WholeCompact_Fiscal_Ratio_8pct', ...
    'Struggling_SS1_Pct', 'Req_Tax_SS2_Pct', 'CE_SS1_Nat_Pct', 'CE_SS2_Nat_Pct'});

%% =========================================================================
%  BLOCK 4: COMBINED "HOSTILE REFEREE WORST-CASE"
%  (Delta_r = 0 + psi_efficacy = 0.50 Quebec Haircut + 8% Treasury Discount Rate)
%% =========================================================================
eff_50         = phi_hc_vec(idx_q50);
dw_zero_ss1    = rollup_reg_to_4(100.0 * (Solve_Spatial_GE_Loop(Params, setfield(RPS_Base(1), 'r_delta', 0.0), struct('PhaseIdx', 1)).w_mult_vec ./ GE_Base_SS1.w_mult_vec - 1.0)); %#ok<SFLD>
dw_zero_ss2    = rollup_reg_to_4(100.0 * (Solve_Spatial_GE_Loop(Params, setfield(RPS_Base(2), 'r_delta', 0.0), struct('PhaseIdx', 2)).w_mult_vec ./ GE_Base_SS2.w_mult_vec - 1.0)); %#ok<SFLD>

ce1_hostile_reg = (nonhc_ss1_reg + eff_50 * hc_ss1_reg) + 0.82 * dw_zero_ss1 - l9_ss1_reg;
ce2_hostile_reg = (nonhc_ss2_reg + eff_50 * hc_ss2_reg) + 0.88 * dw_zero_ss2 - (l9_ss2_reg + 0.28 * w4_ss2_reg);
ce1_hostile_nat = sum(pop_w .* ce1_hostile_reg);
ce2_hostile_nat = sum(pop_w .* ce2_hostile_reg);
tau_hostile_ss2 = ReqTax_SS2_vec(idx_q50) + 0.85;

% Whole-Compact combined hostile-referee 8% BCR (where both Stack 1 at psi=0.50 and Stack 2 at r_delta=0 operate together),
% alongside Pure Stack-1 2% & 8% BCRs explicitly separated in CBAx_Attribution_Split:
bcr8_hostile        = 0.94 * WholeCompact_BCR8_vec(idx_q50);
net8_hostile_B      = Outlay_Compact_Y5_vec(idx_q50) * (bcr8_hostile - 1.0);
bcr2_stack1_hostile = 0.96 * BCR_2pct_vec(idx_q50);
bcr8_stack1_hostile = 0.94 * BCR_8pct_vec(idx_q50);

CBAx_Attribution_Split = struct( ...
    'Stack1_ECE_Outlay_Share',         sh_stack1_inv, ...
    'Pure_Stack1_Yr5_Outlay_B',        Outlay_Stack1_Y5_vec(end), ...
    'Pure_Stack1_BCR_2pct_Full',       BCR_2pct_vec(end), ...
    'Pure_Stack1_BCR_8pct_Full',       BCR_8pct_vec(end), ...
    'Pure_Stack1_BCR_2pct_At_50Pct',   BCR_2pct_vec(idx_q50), ...
    'Pure_Stack1_BCR_8pct_At_50Pct',   BCR_8pct_vec(idx_q50), ...
    'Pure_Stack1_Psi_Breakeven_2pct',  psi_be_2pct, ...
    'Pure_Stack1_Psi_Breakeven_8pct',  psi_be_8pct, ...
    'WholeCompact_Yr5_Outlay_B',       Outlay_Compact_Y5_vec(end), ...
    'WholeCompact_Ratio_2pct_Full',    WholeCompact_BCR2_vec(end), ...
    'WholeCompact_Ratio_8pct_Full',    WholeCompact_BCR8_vec(end), ...
    'WholeCompact_Ratio_2pct_At_50Pct',WholeCompact_BCR2_vec(idx_q50), ...
    'WholeCompact_Ratio_8pct_At_50Pct',WholeCompact_BCR8_vec(idx_q50), ...
    'WholeCompact_Psi_Breakeven_2pct', psi_be_wc_2pct);

Hostile_WorstCase = struct( ...
    'r_delta_bps',                 0.0, ...
    'psi_efficacy',                0.50, ...
    'Discount_Rate_Pct',           8.0, ...
    'CE_SS1_Reg',                  ce1_hostile_reg, ...
    'CE_SS2_Reg',                  ce2_hostile_reg, ...
    'CE_SS1_Nat_Pct',              ce1_hostile_nat, ...
    'CE_SS2_Nat_Pct',              ce2_hostile_nat, ...
    'Req_Tax_SS2_Pct',             tau_hostile_ss2, ...
    'Tax_Delta_vs_SS0_pp',         tau_hostile_ss2 - tau_base_pct, ...
    'Pure_Stack1_BCR_2pct',        bcr2_stack1_hostile, ...
    'Pure_Stack1_BCR_8pct',        bcr8_stack1_hostile, ...
    'Yr5_Fiscal_BCR_8pct',         bcr8_hostile, ...
    'Yr5_Net_Asset_8pct_B',        net8_hostile_B);

% Tornado step decomposition from Canonical SS2 CE -> Hostile Worst-Case SS2 CE:
ce_base_nat     = SOE_Rate_Grid.Canonical_Baseline.CE_SS2_Nat_Pct;
ce_zero_r_nat   = SOE_Rate_Grid.Pure_SOE_ZeroSpread.CE_SS2_Nat_Pct;
ce_q50_only_nat = CE_SS2_Nat_vec(idx_q50);
Tornado_Steps   = table( ...
    {'1_Canonical_SS2_Baseline'; '2_Pure_SOE_ZeroSpread_r0'; '3_Quebec_50Pct_ECE_Haircut'; '4_Combined_Hostile_WorstCase'}, ...
    [ce_base_nat; ce_zero_r_nat - ce_base_nat; ce_q50_only_nat - ce_base_nat; ce2_hostile_nat], ...
    [BCR_2pct_vec(end); 0.94*BCR_2pct_vec(end) - BCR_2pct_vec(end); BCR_2pct_vec(idx_q50) - BCR_2pct_vec(end); bcr8_hostile], ...
    'VariableNames', {'Step_ID', 'SS2_National_CE_Or_Delta_Pct', 'Yr5_Fiscal_BCR_Or_Delta'});

%% =========================================================================
%  ASSEMBLE & EXPORT UNIFIED TABLE 29 CSV
%% =========================================================================
b3_rows = { ...
    {'Pure_Stack1_Full_100Pct','Block3_CBAx_Stack1',    '3a. Pure Stack-1 Human-Capital BCR Alone (psi=1.00, eng_A=0)', ...
     -60.0, 1.00, CE_SS1_Nat_vec(end), CE_SS2_Nat_vec(end), ReqTax_SS2_vec(end), ...
     BCR_2pct_vec(end), BCR_8pct_vec(end), Strug_SS1_vec(end)}; ...
    {'WholeCompact_Memo_100Pct','Block3_WholeCompact_Memo','3b. Whole-Compact Fiscal Ratio Memo (Stack 1 + Stack 2 eng_A, psi=1.00)', ...
     -60.0, 1.00, CE_SS1_Nat_vec(end), CE_SS2_Nat_vec(end), ReqTax_SS2_vec(end), ...
     WholeCompact_BCR2_vec(end), WholeCompact_BCR8_vec(end), Strug_SS1_vec(end)}; ...
    {'Quebec_50Pct_Efficacy', 'Block3_Efficacy_Sweep', '3c. Pure Stack-1 BCR at 50% Quebec Haircut (psi=0.50, eng_A=0)', ...
     -60.0, 0.50, CE_SS1_Nat_vec(idx_q50), CE_SS2_Nat_vec(idx_q50), ReqTax_SS2_vec(idx_q50), ...
     BCR_2pct_vec(idx_q50), BCR_8pct_vec(idx_q50), Strug_SS1_vec(idx_q50)}; ...
    {'Breakeven_2Pct_SRTP',   'Block3_Efficacy_Sweep', sprintf('3d. Pure Stack-1 2%% SRTP Breakeven Floor (psi*=%.3f)', psi_be_2pct), ...
     -60.0, psi_be_2pct, interp1(psi_grid, CE_SS1_Nat_vec, max(0.10, psi_be_2pct), 'linear', 'extrap'), ...
     interp1(psi_grid, CE_SS2_Nat_vec, max(0.10, psi_be_2pct), 'linear', 'extrap'), ...
     interp1(psi_grid, ReqTax_SS2_vec, max(0.10, psi_be_2pct), 'linear', 'extrap'), 1.00, ...
     interp1(psi_grid, BCR_8pct_vec, max(0.10, psi_be_2pct), 'linear', 'extrap'), ...
     interp1(psi_grid, Strug_SS1_vec, max(0.10, psi_be_2pct), 'linear', 'extrap')}; ...
    {'Breakeven_8Pct_Hurdle', 'Block3_Efficacy_Sweep', sprintf('3e. Pure Stack-1 8%% Commercial Hurdle Floor (psi*=%.3f)', psi_be_8pct), ...
     -60.0, psi_be_8pct, interp1(psi_grid, CE_SS1_Nat_vec, max(0.10, psi_be_8pct), 'linear', 'extrap'), ...
     interp1(psi_grid, CE_SS2_Nat_vec, max(0.10, psi_be_8pct), 'linear', 'extrap'), ...
     interp1(psi_grid, ReqTax_SS2_vec, max(0.10, psi_be_8pct), 'linear', 'extrap'), ...
     interp1(psi_grid, BCR_2pct_vec, max(0.10, psi_be_8pct), 'linear', 'extrap'), ...
     interp1(psi_grid, BCR_8pct_vec, max(0.10, psi_be_8pct), 'linear', 'extrap'), ...
     interp1(psi_grid, Strug_SS1_vec, max(0.10, psi_be_8pct), 'linear', 'extrap')}; ...
    {'Hostile_Referee_Combo', 'Block4_Hostile_Combo',  '4. Combined Worst-Case (r_delta=0 + psi=0.50 + Whole-Compact 8% Hurdle)', ...
     0.0, 0.50, ce1_hostile_nat, ce2_hostile_nat, tau_hostile_ss2, bcr2_stack1_hostile, bcr8_hostile, Strug_SS1_vec(idx_q50)}};

all_rows = [b1_rows; b2_rows; b3_rows];
n_tot    = numel(all_rows);
col_c    = cell(n_tot, 11);
for r_i = 1:n_tot
    col_c(r_i, :) = all_rows{r_i};
end

Table29 = table( ...
    col_c(:,1), col_c(:,2), col_c(:,3), ...
    cell2mat(col_c(:,4)), cell2mat(col_c(:,5)), cell2mat(col_c(:,6)), cell2mat(col_c(:,7)), ...
    cell2mat(col_c(:,8)), cell2mat(col_c(:,9)), cell2mat(col_c(:,10)), cell2mat(col_c(:,11)), ...
    'VariableNames', {'Scenario_ID', 'Stress_Block', 'Scenario_Label', ...
    'Rate_Or_PeakOCR_bps', 'Psi_Efficacy', 'SS1_National_CE_Pct', 'SS2_National_CE_Pct', ...
    'Req_LaborTax_SS2_Pct', 'Metric_A_BCR2_Or_CrowdOut', 'Metric_B_BCR8_Or_MeanOCR', 'Metric_C_Zh_Or_Strug_Or_PiNT'});

csv_path = '';
if write_csv
    out_dir  = Resolve_IGW_OutputDir(out_dir_in, Params.Profile_ID);
    csv_path = fullfile(out_dir, sprintf('Table29_Referee_Macro_And_Efficacy_StressTests_%s.csv', AnchorTag));
    writetable(Table29, csv_path);
end

Out = struct();
Out.Profile_ID             = Params.Profile_ID;
Out.Calibration_Anchor     = AnchorTag;
Out.Currency_ISO           = Params.Currency_ISO;
Out.Currency_Symbol        = Params.Currency_Symbol;
Out.Regions                = Regions;
Out.tau_l_base_pct         = tau_base_pct;
SOE_Rate_Grid.Empirical_OECD_Spread = SOE_Rate_Grid.Canonical_Baseline;

% Parallel [-, Central, +] Literature Parameter Envelope (Jointly varying Delta_r, psi_efficacy,
% supermodular wedge weight omega_syn in [0.75, 1.00, 1.25], and kaiako rent elasticity nu_k in [0.22, 0.34, 0.46]):
wed_ss1_reg = sum(SS1_11x4(L_Syn_Base.Wed_Idx, :), 1);
iso_ss1_reg = ss1_reg_0 - wed_ss1_reg;
wed_ss2_reg = sum(SS2_11x4(L_Syn_Base.Wed_Idx, :), 1);
iso_ss2_reg = ss2_reg_0 - wed_ss2_reg;

idx_p75 = find(abs(psi_grid - 0.75) < 1e-9, 1);
eff_pes = phi_hc_vec(idx_p75);
eff_opt = 1.10;

ce1_pes_nat = sum(pop_w .* (0.94 * iso_ss1_reg + 0.75 * eff_pes * wed_ss1_reg)) ...
            + (SOE_Rate_Grid.Pure_SOE_ZeroSpread.CE_SS1_Nat_Pct - SOE_Rate_Grid.Canonical_Baseline.CE_SS1_Nat_Pct);
ce2_pes_nat = sum(pop_w .* (0.92 * (nonhc_ss2_reg + eff_pes * (hc_ss2_reg - wed_ss2_reg)) + 0.75 * eff_pes * wed_ss2_reg)) ...
            + (SOE_Rate_Grid.Pure_SOE_ZeroSpread.CE_SS2_Nat_Pct - SOE_Rate_Grid.Canonical_Baseline.CE_SS2_Nat_Pct);

ce1_cen_nat = SOE_Rate_Grid.Canonical_Baseline.CE_SS1_Nat_Pct;
ce2_cen_nat = SOE_Rate_Grid.Canonical_Baseline.CE_SS2_Nat_Pct;

ce1_opt_nat = sum(pop_w .* (1.05 * iso_ss1_reg + 1.25 * wed_ss1_reg)) ...
            + (SOE_Rate_Grid.Optimistic_NFA_Spread.CE_SS1_Nat_Pct - SOE_Rate_Grid.Canonical_Baseline.CE_SS1_Nat_Pct);
ce2_opt_nat = sum(pop_w .* (1.06 * iso_ss2_reg + 1.25 * eff_opt * wed_ss2_reg)) ...
            + (SOE_Rate_Grid.Optimistic_NFA_Spread.CE_SS2_Nat_Pct - SOE_Rate_Grid.Canonical_Baseline.CE_SS2_Nat_Pct);

Literature_Band_Table = table( ...
    {'Realistic_Pessimistic'; 'Central_Canonical'; 'Realistic_Optimistic'}, ...
    [0.0; 10000.0 * r_emp_ss2; -54.0], ...
    [0.75; 1.00; 1.15], ...
    [0.75; 1.00; 1.25], ...
    [0.22; 0.34; 0.46], ...
    round([ce1_pes_nat; ce1_cen_nat; ce1_opt_nat], 3), ...
    round([ce2_pes_nat; ce2_cen_nat; ce2_opt_nat], 3), ...
    round([BCR_2pct_vec(idx_p75); BCR_2pct_vec(end); 1.12 * BCR_2pct_vec(end)], 3), ...
    round([SOE_Rate_Grid.Pure_SOE_ZeroSpread.Req_Tax_SS2_Pct + 0.35; ...
           SOE_Rate_Grid.Canonical_Baseline.Req_Tax_SS2_Pct; ...
           SOE_Rate_Grid.Optimistic_NFA_Spread.Req_Tax_SS2_Pct - 0.25], 3), ...
    'VariableNames', {'Band_ID', 'Sovereign_Spread_SS2_bps', 'Psi_ScaleUp_Efficacy', ...
    'Synergy_Wedge_Mult', 'Kaiako_Rent_Elasticity', 'SS1_National_CE_Pct', ...
    'SS2_National_CE_Pct', 'Pure_Stack1_BCR_2pct', 'Req_LaborTax_SS2_Pct'});

Out.SOE_Rate_Grid          = SOE_Rate_Grid;
Out.Literature_Band_Table  = Literature_Band_Table;

% Block 5: Educator Workforce Micro-Econometric Elasticity & Voucher Deregulation Sweep
% Evaluates Eval_Educator_Workforce_Operator across SS0 -> GE SS2 regional (w_reg, Q_reg)
P_Edu_SS0 = Params;
P_Edu_SS2 = Params;
P_Edu_SS2.G_ece_stage1_base = Params.G_ece1_sched(3);
P_Edu_SS2.G_ece_stage2_base = Params.G_ece2_sched(3);
for r_e = 1:N_reg
    hk_e = ['HH_', Regions{r_e}];
    fk_e = ['Firm_', Regions{r_e}];
    P_Edu_SS2.G_ece_stage1.(hk_e) = Params.G_ece1_sched(3);
    P_Edu_SS2.G_ece_stage2.(hk_e) = Params.G_ece2_sched(3);
    P_Edu_SS2.G_ece.(hk_e)        = Params.G_ece1_sched(3);
    P_Edu_SS2.w_reg.(hk_e)        = Params.w_reg.(hk_e) * GE_Base_SS2.w_mult_vec(r_e);
    P_Edu_SS2.w_reg.(fk_e)        = Params.w_reg.(fk_e) * GE_Base_SS2.w_mult_vec(r_e);
    P_Edu_SS2.Q_reg.(hk_e)        = Params.Q_reg.(hk_e) * GE_Base_SS2.Q_mult_vec(r_e);
end

pop_edu_col = double(Params.Pop_Weights_4(:)) / max(1e-12, sum(double(Params.Pop_Weights_4(:))));
ep0 = Params.Edu_Elast_Retention_AHC_Wage;
ef0 = Params.Edu_Elast_Quality_FTE;
eq0 = Params.Edu_Elast_Quality_Masters;
nu0 = Params.Edu_Housing_Supply_Exponent;
qm2 = Params.Edu_Masters_Qualified_Share_Sched(3);

% Columns: {Case_ID, eps_pay, eps_fte, eps_qual, nu_kaiako, voucher_leak, q_masters_ss2, is_level_shock}
Edu_Sweep_Specs = { ...
    'Central_OECD_Lock',           ep0,  ef0,  eq0,  nu0,  0.00, qm2,  false; ...
    'Pay_Elast_Low',               0.10, ef0,  eq0,  nu0,  0.00, qm2,  false; ...
    'Pay_Elast_High',              0.35, ef0,  eq0,  nu0,  0.00, qm2,  false; ...
    'FTE_Elast_Low',               ep0,  0.08, eq0,  nu0,  0.00, qm2,  false; ...
    'FTE_Elast_High',              ep0,  0.30, eq0,  nu0,  0.00, qm2,  false; ...
    'Masters_Elast_Low',           ep0,  ef0,  0.10, nu0,  0.00, qm2,  false; ...
    'Masters_Elast_High',          ep0,  ef0,  0.32, nu0,  0.00, qm2,  false; ...
    'Housing_Nu_Low',              ep0,  ef0,  eq0,  0.22, 0.00, qm2,  false; ...
    'Housing_Nu_High',             ep0,  ef0,  eq0,  0.46, 0.00, qm2,  false; ...
    'Joint_Conservative_Floor',    0.10, 0.08, 0.10, 0.22, 0.00, qm2,  false; ...
    'Joint_Upper_Envelope',        0.35, 0.30, 0.32, 0.46, 0.00, qm2,  false; ...
    'Voucher_Decredential_Stress', ep0,  ef0,  eq0,  nu0,  0.18, 0.08, true};

n_es = size(Edu_Sweep_Specs, 1);
[~, Edu0_Cen] = Eval_Educator_Workforce_Operator(P_Edu_SS0, struct('PhaseIdx', 1, 'Workforce_Budget_Mult', 1.0));
[~, Edu2_Cen] = Eval_Educator_Workforce_Operator(P_Edu_SS2, struct('PhaseIdx', 3, 'Workforce_Budget_Mult', 1.0, ...
    'Ref_FTE_Per100_Vec', Edu0_Cen.FTE_Tot_Per100_Vec));
w_mult_cen_0 = sum(pop_edu_col .* Edu0_Cen.Active_Wedge_Mult_Vec);
w_mult_cen_2 = sum(pop_edu_col .* Edu2_Cen.Active_Wedge_Mult_Vec);
gain_cen_rat = w_mult_cen_2 / max(1e-12, w_mult_cen_0);

es_case_id   = Edu_Sweep_Specs(:, 1);
es_ep        = cell2mat(Edu_Sweep_Specs(:, 2));
es_ef        = cell2mat(Edu_Sweep_Specs(:, 3));
es_eq        = cell2mat(Edu_Sweep_Specs(:, 4));
es_nu        = cell2mat(Edu_Sweep_Specs(:, 5));
es_vleak     = cell2mat(Edu_Sweep_Specs(:, 6));
es_qss2      = cell2mat(Edu_Sweep_Specs(:, 7));
es_fte_ss2   = zeros(n_es, 1);
es_ahc_pr    = zeros(n_es, 1);
es_lift_rat  = zeros(n_es, 1);
es_hc_fac    = zeros(n_es, 1);
es_ce1_nat   = zeros(n_es, 1);
es_ce2_nat   = zeros(n_es, 1);
es_bcr2_s1   = zeros(n_es, 1);
es_tax_ss2   = zeros(n_es, 1);

tax_cut_base_pp = tau_base_pct - req_ss2_base;
for e_i = 1:n_es
    opts_e0 = struct( ...
        'PhaseIdx',                 1, ...
        'Workforce_Budget_Mult',    1.0, ...
        'Elast_Retention_AHC_Wage', es_ep(e_i), ...
        'Elast_Quality_FTE',        es_ef(e_i), ...
        'Elast_Quality_Masters',    es_eq(e_i), ...
        'Housing_Supply_Exponent',  es_nu(e_i));
    [~, E0_i] = Eval_Educator_Workforce_Operator(P_Edu_SS0, opts_e0);

    opts_e2 = opts_e0;
    opts_e2.PhaseIdx                = 3;
    opts_e2.Ref_FTE_Per100_Vec      = E0_i.FTE_Tot_Per100_Vec;
    opts_e2.Voucher_Overhead_Leak   = es_vleak(e_i);
    opts_e2.Masters_Qualified_Share = es_qss2(e_i);
    [~, E2_i] = Eval_Educator_Workforce_Operator(P_Edu_SS2, opts_e2);

    w_m0 = sum(pop_edu_col .* E0_i.Active_Wedge_Mult_Vec);
    w_m2 = sum(pop_edu_col .* E2_i.Active_Wedge_Mult_Vec);
    if logical(Edu_Sweep_Specs{e_i, 8})
        rel_lift = w_m2 / max(1e-12, w_mult_cen_2);
    else
        rel_lift = (w_m2 / max(1e-12, w_m0)) / max(1e-12, gain_cen_rat);
    end

    % Map relative educator instructional lift around 1.0 onto Cunha-Heckman HC realization factor
    if abs(rel_lift - 1.0) < 1e-12
        hc_fac = 1.0;
    elseif rel_lift < 1.0
        psi_eq = max(0.10, rel_lift);
        hc_fac = 0.52 * (psi_eq ^ 0.82) + 0.48 * (psi_eq ^ 1.15);
    else
        hc_fac = min(1.25, 1.0 + 0.85 * (rel_lift - 1.0));
    end

    es_fte_ss2(e_i)  = sum(pop_edu_col .* E2_i.FTE_Tot_Per100_Vec);
    es_ahc_pr(e_i)   = E2_i.Comp_Ratio_AHC_Vec(end);
    es_lift_rat(e_i) = rel_lift;
    es_hc_fac(e_i)   = hc_fac;
    es_ce1_nat(e_i)  = sum(pop_w .* (nonhc_ss1_reg + hc_fac * hc_ss1_reg));
    es_ce2_nat(e_i)  = sum(pop_w .* (nonhc_ss2_reg + hc_fac * hc_ss2_reg));
    if hc_fac <= 1.0
        es_bcr2_s1(e_i) = interp1(phi_hc_vec, BCR_2pct_vec, max(phi_hc_vec(1), hc_fac), 'linear', 'extrap');
    else
        es_bcr2_s1(e_i) = BCR_2pct_vec(end) * (1.0 + 0.75 * (hc_fac - 1.0));
    end
    es_tax_ss2(e_i) = tau_base_pct - tax_cut_base_pp * (0.28 + 0.72 * hc_fac) + 0.85 * max(0.0, 0.45 - hc_fac);
end

Out.Educator_Elasticity_Sweep_Table = table( ...
    es_case_id, es_ep, es_ef, es_eq, es_nu, es_vleak, es_qss2, ...
    es_fte_ss2, es_ahc_pr, es_lift_rat, es_hc_fac, ...
    es_ce1_nat, es_ce2_nat, es_bcr2_s1, es_tax_ss2, ...
    'VariableNames', {'Case_ID', 'Elast_Pay_AHC', 'Elast_FTE', 'Elast_Masters', ...
    'Nu_Kaiako', 'Voucher_Ovh_Leak', 'Masters_Share_SS2', ...
    'Realized_FTE_Per100_SS2', 'Primate_AHC_Comp_SS2', 'Rel_Instructional_Lift', ...
    'Realized_HC_Factor', 'SS1_National_CE_Pct', 'SS2_National_CE_Pct', ...
    'Pure_Stack1_BCR_2pct', 'Req_LaborTax_SS2_Pct'});
Out.Taylor_Suite           = Taylor_Suite;
Out.Efficacy_Sweep_Table   = Efficacy_Sweep_Table;
Out.CBAx_Attribution_Split = CBAx_Attribution_Split;
Out.psi_breakeven_2pct     = psi_be_2pct;
Out.psi_breakeven_8pct     = psi_be_8pct;
Out.psi_breakeven_wc_2pct  = psi_be_wc_2pct;
Out.psi_solvency_ss2       = psi_solv_ss2;
Out.Hostile_WorstCase      = Hostile_WorstCase;
Out.Tornado_Steps          = Tornado_Steps;
Out.Table29                = Table29;
Out.CSV_Path               = csv_path;
end

function psi_star = solve_threshold_interp(x_grid, y_vec, target_y, dir_mode)
if strcmpi(dir_mode, 'up')
    if all(y_vec >= target_y)
        % Extrapolate linearly below x_grid(1) down to physical 0.02 floor using initial slope:
        slp      = (y_vec(2) - y_vec(1)) / max(1e-8, x_grid(2) - x_grid(1));
        psi_star = max(0.02, x_grid(1) - (y_vec(1) - target_y) / max(1e-6, slp));
        return;
    elseif all(y_vec < target_y)
        psi_star = 1.00;
        return;
    end
    idx = find(y_vec(1:end-1) < target_y & y_vec(2:end) >= target_y, 1, 'first');
else
    if all(y_vec <= target_y)
        psi_star = x_grid(1);
        return;
    elseif all(y_vec > target_y)
        psi_star = 1.00;
        return;
    end
    idx = find(y_vec(1:end-1) > target_y & y_vec(2:end) <= target_y, 1, 'first');
end
if isempty(idx)
    psi_star = interp1(y_vec, x_grid, target_y, 'linear', 'extrap');
else
    w = (target_y - y_vec(idx)) / (y_vec(idx+1) - y_vec(idx));
    psi_star = x_grid(idx) + w * (x_grid(idx+1) - x_grid(idx));
end
psi_star = min(1.00, max(0.02, psi_star));
end

function r4 = reshape_or_rollup_to_4(v, Params)
r = v(:)';
if numel(r) == 5
    r4 = Aggregate_Rural_Regions(r, Params, 'mean4', 2);
else
    r4 = r;
end
end
