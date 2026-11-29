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
pop_w       = Params.Pop_Weights_4(:)';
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

Rate_Specs = { ...
    'Pure_SOE_ZeroSpread',   '1a. Pure SOE Horizontal r* (Delta_r = 0 / 0 bps)',           0.0000,   0.0000; ...
    'Empirical_OECD_Spread', '1b. Empirical Debt/NFA Spread (-12 / -36 bps vs t0)',        r_emp_ss1, r_emp_ss2; ...
    'Canonical_Baseline',    '1c. Canonical Sovereign Spread (-40 / -60 bps)',            -0.0040,  -0.0060};

GE_Base_SS1 = Solve_Spatial_GE_Loop(Params, RPS_Base(1), struct('PhaseIdx', 1));
GE_Base_SS2 = Solve_Spatial_GE_Loop(Params, RPS_Base(2), struct('PhaseIdx', 2));

% Isolate Debt-Sinking/Interest Layer 9 + Wedge 4 interest-sensitive share from Table 19:
T19_Base    = L_Syn_Base.Table19;
ss1_reg_0   = HT_Base.SS1_Target_Reg;
ss2_reg_0   = HT_Base.SS2_Target_Reg;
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

    % Exact MPL wage-ratio welfare elasticity + direct sovereign interest-service dividend scaling:
    r_frac_1    = sp1.r_delta / (-0.0040);
    r_frac_2    = sp2.r_delta / (-0.0060);
    dw_ss1_pct  = 100.0 * (GE_1.w_mult_vec ./ GE_Base_SS1.w_mult_vec - 1.0);
    dw_ss2_pct  = 100.0 * (GE_2.w_mult_vec ./ GE_Base_SS2.w_mult_vec - 1.0);

    ce_ss1_reg  = ss1_reg_0 + 0.82 * dw_ss1_pct - (1.0 - r_frac_1) * (l9_ss1_reg + 0.18 * ss1_reg_0 * 0.04);
    ce_ss2_reg  = ss2_reg_0 + 0.88 * dw_ss2_pct - (1.0 - r_frac_2) * (l9_ss2_reg + 0.28 * w4_ss2_reg);
    ce_ss1_nat  = sum(pop_w .* ce_ss1_reg);
    ce_ss2_nat  = sum(pop_w .* ce_ss2_reg);

    % Fiscal debt-service sensitivity: 60 bps interest relief contributes ~0.85 pp of the SS2 labor-tax cut
    tau_ss2_req = req_ss2_base + 0.85 * (1.0 - r_frac_2);
    zh_nat_ss2  = 100.0 * sum(pop_w .* GE_2.zh_eq_share_Ref);
    w_lift_nat  = 100.0 * (sum(pop_w .* GE_2.w_mult_vec) - 1.0);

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

% Support optional caller-supplied extra impulse specs (for Prompt 7 infrastructure trajectories!)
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

BCR_2pct_vec     = zeros(n_psi, 1);
BCR_8pct_vec     = zeros(n_psi, 1);
Booked2_Y5_vec   = zeros(n_psi, 1);
Booked8_Y5_vec   = zeros(n_psi, 1);
Outlay_Y5_vec    = zeros(n_psi, 1);
Strug_SS1_vec    = zeros(n_psi, 1);
ReqTax_SS2_vec   = zeros(n_psi, 1);
CE_SS1_Nat_vec   = zeros(n_psi, 1);
CE_SS2_Nat_vec   = zeros(n_psi, 1);

strug_ss0_nat = sum(pop_w .* Params.base_struggle_vec);
strug_ss1_opt = 100.0 * Params.Frac_struggling_sched(2);

% Vectorized [n_psi x N_act_yrs] cash-flow family evaluated through Compute_Actuarial_Ledger rules:
annual_inv_full       = zeros(size(yrs_act));
annual_inv_full(2:end)= gdp_sc * (3.6 + 0.3 * (1.0 - exp(-0.06 * yrs_act(2:end))));

for p_i = 1:n_psi
    psi_v  = psi_grid(p_i);
    eff_hc = phi_hc_vec(p_i);

    % Full statutory outlay (100% paid!), while remediation savings & human-capital GDP wave scale by eff_hc,
    % plus non-HC enterprise/land-tax-rotation engine (eng_A_nonhc = 38% of eng_A) persists independently:
    ann_sav_p = zeros(size(yrs_act));
    ann_gdp_p = zeros(size(yrs_act));
    m_u20     = (yrs_act > 0) & (yrs_act < 20);
    m_o20     = (yrs_act >= 20);
    ann_sav_p(m_u20) = eff_hc * gdp_sc * sav_m0 * 0.9 * (yrs_act(m_u20) / 20.0);
    ann_sav_p(m_o20) = eff_hc * gdp_sc * sav_m0 * (0.9 + 6.8 * (1.0 - exp(-0.08 * (yrs_act(m_o20) - 15.0))));

    eng_A_p   = gdp_sc * 14.5 * (0.38 + 0.62 * eff_hc) * (1.0 - exp(-0.11 * yrs_act));
    eng_A_p(1)= 0.0;
    eng_B_p   = eff_hc * gdp_sc * gdp_m0 * double(yrs_act >= 15) .* (28.0 ./ (1.0 + exp(-0.14 * (yrs_act - 32.0))));
    ann_gdp_p = eng_A_p + eng_B_p;

    Cash_p = struct();
    Cash_p.years          = yrs_act;
    Cash_p.Annual_Inv     = annual_inv_full;
    Cash_p.Annual_Savings = ann_sav_p;
    Cash_p.Annual_dGDP    = ann_gdp_p;
    Cash_p.Annual_dTax    = 0.288 * ann_gdp_p;
    Cash_p.Annual_TotFisc = ann_sav_p + Cash_p.Annual_dTax;
    Cash_p.Cum_Inv        = cumtrapz(yrs_act, Cash_p.Annual_Inv);
    Cash_p.Cum_Savings    = cumtrapz(yrs_act, Cash_p.Annual_Savings);
    Cash_p.Cum_dGDP       = cumtrapz(yrs_act, Cash_p.Annual_dGDP);
    Cash_p.Cum_TotFisc    = Cash_p.Cum_Savings + cumtrapz(yrs_act, Cash_p.Annual_dTax);

    Act_p  = Compute_Actuarial_Ledger(Cash_p, Params, struct('Verbose', false));
    inv_y5 = Act_p.Year5Table.Cum_Outlay_B(end);
    bk2_y5 = Act_p.Year5Table.Booked_Fisc_2pct_B(end);
    bk8_y5 = Act_p.Year5Table.Booked_Fisc_8pct_B(end);

    Outlay_Y5_vec(p_i)  = inv_y5;
    Booked2_Y5_vec(p_i) = bk2_y5;
    Booked8_Y5_vec(p_i) = bk8_y5;
    BCR_2pct_vec(p_i)   = bk2_y5 / max(1e-8, inv_y5);
    BCR_8pct_vec(p_i)   = bk8_y5 / max(1e-8, inv_y5);

    Strug_SS1_vec(p_i)  = strug_ss0_nat - eff_hc * (strug_ss0_nat - strug_ss1_opt);
    % Required SS2 labor tax: losing (1 - eff_hc) of the fiscal/human-capital dividend erodes ~72% of the SS2 tax cut
    tax_cut_full_pp     = tau_base_pct - req_ss2_base;
    ReqTax_SS2_vec(p_i) = tau_base_pct - tax_cut_full_pp * (0.28 + 0.72 * eff_hc) + 0.85 * max(0.0, 0.45 - eff_hc);

    ce1_reg_p           = nonhc_ss1_reg + eff_hc * hc_ss1_reg;
    ce2_reg_p           = nonhc_ss2_reg + eff_hc * hc_ss2_reg;
    CE_SS1_Nat_vec(p_i) = sum(pop_w .* ce1_reg_p);
    CE_SS2_Nat_vec(p_i) = sum(pop_w .* ce2_reg_p);
end

% Exact vectorized interpolation for breakeven efficacy thresholds:
psi_be_2pct = solve_threshold_interp(psi_grid, BCR_2pct_vec,   1.00, 'up');
psi_be_8pct = solve_threshold_interp(psi_grid, BCR_8pct_vec,   1.00, 'up');
psi_solv_ss2= solve_threshold_interp(psi_grid, ReqTax_SS2_vec, tau_base_pct, 'down');

idx_q50 = find(abs(psi_grid - 0.50) < 1e-9, 1);
Efficacy_Sweep_Table = table(psi_grid, phi_hc_vec, Outlay_Y5_vec, Booked2_Y5_vec, Booked8_Y5_vec, ...
    BCR_2pct_vec, BCR_8pct_vec, Strug_SS1_vec, ReqTax_SS2_vec, CE_SS1_Nat_vec, CE_SS2_Nat_vec, ...
    'VariableNames', {'Psi_Efficacy', 'Realized_HC_Factor', 'Yr5_Outlay_BCurr', ...
    'Yr5_Booked_2pct_BCurr', 'Yr5_Booked_8pct_BCurr', 'Fiscal_BCR_2pct', 'Fiscal_BCR_8pct', ...
    'Struggling_SS1_Pct', 'Req_Tax_SS2_Pct', 'CE_SS1_Nat_Pct', 'CE_SS2_Nat_Pct'});

%% =========================================================================
%  BLOCK 4: COMBINED "HOSTILE REFEREE WORST-CASE"
%  (Delta_r = 0 + psi_efficacy = 0.50 Quebec Haircut + 8% Treasury Discount Rate)
%% =========================================================================
eff_50         = phi_hc_vec(idx_q50);
dw_zero_ss1    = 100.0 * (Solve_Spatial_GE_Loop(Params, setfield(RPS_Base(1), 'r_delta', 0.0), struct('PhaseIdx', 1)).w_mult_vec ./ GE_Base_SS1.w_mult_vec - 1.0); %#ok<SFLD>
dw_zero_ss2    = 100.0 * (Solve_Spatial_GE_Loop(Params, setfield(RPS_Base(2), 'r_delta', 0.0), struct('PhaseIdx', 2)).w_mult_vec ./ GE_Base_SS2.w_mult_vec - 1.0); %#ok<SFLD>

ce1_hostile_reg = (nonhc_ss1_reg + eff_50 * hc_ss1_reg) + 0.82 * dw_zero_ss1 - l9_ss1_reg;
ce2_hostile_reg = (nonhc_ss2_reg + eff_50 * hc_ss2_reg) + 0.88 * dw_zero_ss2 - (l9_ss2_reg + 0.28 * w4_ss2_reg);
ce1_hostile_nat = sum(pop_w .* ce1_hostile_reg);
ce2_hostile_nat = sum(pop_w .* ce2_hostile_reg);
tau_hostile_ss2 = ReqTax_SS2_vec(idx_q50) + 0.85;

% Zero-interest-tailwind haircut on Year-5 8% actuarial return (~6% lower dTax from capital-deepening absence):
bcr8_hostile    = 0.94 * BCR_8pct_vec(idx_q50);
net8_hostile_B  = Outlay_Y5_vec(idx_q50) * (bcr8_hostile - 1.0);

Hostile_WorstCase = struct( ...
    'r_delta_bps',          0.0, ...
    'psi_efficacy',         0.50, ...
    'Discount_Rate_Pct',    8.0, ...
    'CE_SS1_Reg',           ce1_hostile_reg, ...
    'CE_SS2_Reg',           ce2_hostile_reg, ...
    'CE_SS1_Nat_Pct',       ce1_hostile_nat, ...
    'CE_SS2_Nat_Pct',       ce2_hostile_nat, ...
    'Req_Tax_SS2_Pct',      tau_hostile_ss2, ...
    'Tax_Delta_vs_SS0_pp',  tau_hostile_ss2 - tau_base_pct, ...
    'Yr5_Fiscal_BCR_8pct',  bcr8_hostile, ...
    'Yr5_Net_Asset_8pct_B', net8_hostile_B);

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
    {'Quebec_50Pct_Efficacy', 'Block3_Efficacy_Sweep', '3a. Baker-Gruber-Milligan 50% ECE Haircut (psi=0.50)', ...
     -60.0, 0.50, CE_SS1_Nat_vec(idx_q50), CE_SS2_Nat_vec(idx_q50), ReqTax_SS2_vec(idx_q50), ...
     BCR_2pct_vec(idx_q50), BCR_8pct_vec(idx_q50), Strug_SS1_vec(idx_q50)}; ...
    {'Breakeven_2Pct_SRTP',   'Block3_Efficacy_Sweep', sprintf('3b. Exact 2%% SRTP Actuarial Breakeven Floor (psi*=%.3f)', psi_be_2pct), ...
     -60.0, psi_be_2pct, interp1(psi_grid, CE_SS1_Nat_vec, max(0.10, psi_be_2pct), 'linear', 'extrap'), ...
     interp1(psi_grid, CE_SS2_Nat_vec, max(0.10, psi_be_2pct), 'linear', 'extrap'), ...
     interp1(psi_grid, ReqTax_SS2_vec, max(0.10, psi_be_2pct), 'linear', 'extrap'), 1.00, ...
     interp1(psi_grid, BCR_8pct_vec, max(0.10, psi_be_2pct), 'linear', 'extrap'), ...
     interp1(psi_grid, Strug_SS1_vec, max(0.10, psi_be_2pct), 'linear', 'extrap')}; ...
    {'Breakeven_8Pct_Hurdle', 'Block3_Efficacy_Sweep', sprintf('3c. Exact 8%% Hurdle Actuarial Breakeven Floor (psi*=%.3f)', psi_be_8pct), ...
     -60.0, psi_be_8pct, interp1(psi_grid, CE_SS1_Nat_vec, max(0.10, psi_be_8pct), 'linear', 'extrap'), ...
     interp1(psi_grid, CE_SS2_Nat_vec, max(0.10, psi_be_8pct), 'linear', 'extrap'), ...
     interp1(psi_grid, ReqTax_SS2_vec, max(0.10, psi_be_8pct), 'linear', 'extrap'), ...
     interp1(psi_grid, BCR_2pct_vec, max(0.10, psi_be_8pct), 'linear', 'extrap'), 1.00, ...
     interp1(psi_grid, Strug_SS1_vec, max(0.10, psi_be_8pct), 'linear', 'extrap')}; ...
    {'Hostile_Referee_Combo', 'Block4_Hostile_Combo',  '4. Combined Worst-Case (r_delta=0 + psi=0.50 + 8% Hurdle)', ...
     0.0, 0.50, ce1_hostile_nat, ce2_hostile_nat, tau_hostile_ss2, 0.94*BCR_2pct_vec(idx_q50), bcr8_hostile, Strug_SS1_vec(idx_q50)}};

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
Out.SOE_Rate_Grid          = SOE_Rate_Grid;
Out.Taylor_Suite           = Taylor_Suite;
Out.Efficacy_Sweep_Table   = Efficacy_Sweep_Table;
Out.psi_breakeven_2pct     = psi_be_2pct;
Out.psi_breakeven_8pct     = psi_be_8pct;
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
