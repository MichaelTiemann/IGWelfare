function Out = Compute_JobCreation_And_SkillAbsorption_Ledger(Params, Opts)
%% WAVE G: TWO-STAGE INFRASTRUCTURE STEWARDSHIP SPRINGBOARD, z_l->z_h FIRM ENTRY & GE SKILL ABSORPTION
% File: src/ledgers/Compute_JobCreation_And_SkillAbsorption_Ledger.m
% Answers "Where do the domestic high-wage jobs come from across vocational trades (h3-h5) and
% university/analytical graduates (h6-h7)?" in a Small Open Economy with migration Pi_mig:
%   - Block 1: 3-Tier CES Regional Skill Demand (Struggling h1-h2, Core Trades h3-h5, Thriving h6-h7)
%              with configurable sigma_skill (1.65 canonical; [1.25, 1.65, 2.50, Inf] sensitivity),
%              public network capital K_pub^eta_G, and Guvenen z_l -> z_h firm entry.
%   - Block 2: 5-Regime Counterfactual Matrix (SS0_Defer_And_RentSeek, Supply_Only_HC,
%              Unreformed_Concrete_Boom, Demand_Only_Capital_And_Infra, Synchronized_FDR_Springboard)
%              + 60-Year Dynamic Hand-Off (Engine 1 Stewardship/Electrification -> Engine 2 Private z_h).
%   - Block 3: Infrastructure Capacity & Diminishing-Returns Frontier (I_pub/Y in 3.5%..10.0% GDP).
%   - Stage C: Cross-Gauge Verification via Eval_SOE_TaylorRule_Impulse (Prompt 8) and
%              Compute_Cohort_Incidence_And_TaxBase_Ledger (Prompt 9).

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct('dt', 3));
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Kahui_ECE_13x5')
    Params = Configure_TimeGrid_Params(Params);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

write_csv   = ~isfield(Opts, 'Write_CSV') || logical(Opts.Write_CSV);
sigma_skill = get_num_opt(Opts, 'sigma_skill', 1.65); % Canonical Katz-Murphy / Heckman-Lochner-Taber elasticity
out_dir_in  = get_str_opt(Opts, 'OutputDir', '');

AnchorTag   = Params.Calibration_Anchor;
Regions     = Params.Regions;
N_reg       = Params.N_reg;
pop_w       = Params.Pop_Weights_4(:)';
gdp_b       = Params.GDP_Base_Billions;
SecSpec     = Load_Sectoral_Exergy_Spec(Params.Profile_ID);
AssetLed    = Compute_Public_Asset_Stewardship_Ledger(Params, struct('Verbose', false));
HT          = Resolve_Profile_Headline_Targets(Params);
RPS         = Default_Reform_Phase_Specs(Params, true);

% Unpack profile-bound Infrastructure_Baseline parameters (from profile.yaml via Apply_Empirical_Data)
kpub0_pct_gdp = get_num_opt(Params, 'Public_Capital_Stock_PctGDP',   91.4);
def_maint_0   = get_num_opt(Params, 'Deferred_Maint_Share',          0.60);
hist_inf_pct  = get_num_opt(Params, 'Hist_Infra_Spend_PctGDP',       5.80);
sust_max_pct  = get_num_opt(Params, 'Sustainable_Envelope_PctGDP',   7.00);
wish_max_pct  = get_num_opt(Params, 'Unconstrained_WishList_PctGDP', 9.60);
eta_deliv_0   = get_num_opt(Params, 'Delivery_Efficiency_Base',      0.72);
eta_deliv_ref = get_num_opt(Params, 'Delivery_Efficiency_Reform',    0.95);
eta_G         = get_num_opt(Params, 'eta_G_pub_capital',             0.10);

% Paid workforce baseline (kFTE) from 5-sector SNA specification:
Paid_kFTE_0_Tot = sum(SecSpec.MacroSector_Table.Paid_kFTE); % ~2,840 kFTE on NZ; ~2,615 kFTE on FI
Paid_kFTE_0_Reg = Paid_kFTE_0_Tot * pop_w;

% Solve spatial GE building blocks for SS0 (unreformed firms) vs SS1/SS2 (reformed z_h firms):
sp_ss0 = struct('Code', 'SS0', 'tau_a_firm', Params.tau_a, 'tau_k_firm', Params.tau_k, ...
    'lambda_col_firm', Params.lambda_col, 'tau_b', Params.tau_b, 'r_delta', 0.0, ...
    'M_olig_vec', Params.M_olig_SS0, 'mu_monop_vec', Params.mu_monop_SS0, 'phi_local_vec', Params.phi_local_SS0);
GE_SS0 = Solve_Spatial_GE_Loop(Params, sp_ss0, struct('PhaseIdx', 1));
GE_SS1 = Solve_Spatial_GE_Loop(Params, RPS(1), struct('PhaseIdx', 1));
GE_SS2 = Solve_Spatial_GE_Loop(Params, RPS(2), struct('PhaseIdx', 2));

%% =========================================================================
%  BLOCK 1 & BLOCK 2: 3-TIER CES SKILL EQUILIBRIUM ACROSS 5 COUNTERFACTUAL REGIMES
%% =========================================================================
% Regional baseline pre-migration skill supply shares [S_low (h1-h2), S_core (h3-h5), S_high (h6-h7)]:
s_low_0_reg  = Params.base_struggle_vec / 100.0;                 % e.g. [0.23, 0.21, 0.17, 0.19] on NZ; ~0.072 on FI
s_high_0_reg = [0.16, 0.19, 0.27, 0.31] + 0.35 * max(0.0, 0.18 - mean(s_low_0_reg)); % Higher baseline tertiary in FI!
s_core_0_reg = max(0.20, 1.0 - s_low_0_reg - s_high_0_reg);

% Post-reform (G_ece1 + G_ece2 + Mentoring) pre-migration skill supply shares:
s_low_1_reg  = max(0.025, Params.Frac_struggling_sched(2) * (s_low_0_reg / max(1e-4, mean(s_low_0_reg))));
d_low_lift   = max(0.0, s_low_0_reg - s_low_1_reg);
% Notice: First 2000 Days + Montessori/Tuakana lifts BOTH Core Vocational Trades (54% of lift + structural mobility)
% AND Thriving Analytical/Engineering Graduates (46% of lift + core->thriving upgrading):
s_high_1_reg = min(0.52, s_high_0_reg + 0.46 * d_low_lift + 0.095);
s_core_1_reg = max(0.20, 1.0 - s_low_1_reg - s_high_1_reg);

% Define the 5 Counterfactual Regimes:
%Cols: {ID, Label, has_HC_Supply, has_Zh_TaxComp, I_pub_PctGDP, Deliv_Eff, Kpub_Ratio_LR, Import_Leak_Sh}
Regime_Defs = { ...
    'SS0_Defer_And_RentSeek',        '1. SS0 Status Quo (Defer Maint + z_l Skew)',           false, false, hist_inf_pct * 0.84, eta_deliv_0,       0.84, 0.22; ...
    'Supply_Only_HC',                '2. Supply-Only HC (Stack 1 Alone -> Brain Drain)',     true,  false, hist_inf_pct * 0.84, eta_deliv_0,       0.84, 0.22; ...
    'Unreformed_Concrete_Boom',      sprintf('3. Unreformed %.1f%% GDP Megaproject Boom', wish_max_pct), false, false, wish_max_pct, eta_deliv_0 * 0.88, 1.05, 0.36; ...
    'Demand_Only_Capital_And_Infra', '4. Demand-Only z_h + Infra (Frozen SS0 Skill Supply)', false, true,  sust_max_pct * 0.96, eta_deliv_ref*0.95,1.22, 0.24; ...
    'Synchronized_FDR_Springboard',  sprintf('5. Synchronized FDR Springboard (%.1f%% GDP + z_h)', sust_max_pct*0.95), true, true, sust_max_pct * 0.95, eta_deliv_ref, 1.32, 0.21};

n_regimes = size(Regime_Defs, 1);
Regime_Results = struct();
t27_rows       = cell(n_regimes, 1);

for m = 1:n_regimes
    r_id     = Regime_Defs{m, 1};
    r_lbl    = Regime_Defs{m, 2};
    has_hc   = Regime_Defs{m, 3};
    has_zh   = Regime_Defs{m, 4};
    ipub_pct = Regime_Defs{m, 5};
    eta_del  = Regime_Defs{m, 6};
    kpub_rat = Regime_Defs{m, 7};
    imp_leak = Regime_Defs{m, 8};

    R_m = solve_3tier_skill_ge_regime( ...
        Params, Regions, pop_w, Paid_kFTE_0_Reg, sigma_skill, eta_G, ...
        s_low_0_reg, s_core_0_reg, s_high_0_reg, s_low_1_reg, s_core_1_reg, s_high_1_reg, ...
        GE_SS0, GE_SS2, has_hc, has_zh, ipub_pct, hist_inf_pct, eta_del, eta_deliv_0, kpub_rat, imp_leak, HT);

    R_m.Regime_ID    = r_id;
    R_m.Regime_Label = r_lbl;
    Regime_Results.(r_id) = R_m;

    t27_rows{m} = {r_id, r_lbl, ipub_pct, R_m.Unit_Delivery_Yield, ...
        R_m.w_Core_Nat, R_m.w_Thriving_Nat, R_m.Emig_Share_Youth_Pct, R_m.HighSkill_Emig_Pct, ...
        R_m.Retained_Dom_Jobs_kFTE, R_m.Net_New_Jobs_vs_SS0_kFTE, R_m.Zh_Equity_Share_Pct, ...
        R_m.Import_Inflation_Leak_Pct, R_m.Net_Welfare_CE_Nat_Pct};
end

% Also evaluate sigma_skill sensitivity [1.25, 1.65, 2.50, Inf] on HLT Supply_Only vs Synchronized_FDR_Springboard:
sigma_sens_grid = [1.25, 1.65, 2.50, Inf];
Sigma_Sens_Mat  = zeros(numel(sigma_sens_grid), 5);
for s_i = 1:numel(sigma_sens_grid)
    sg = sigma_sens_grid(s_i);
    R_sup_s = solve_3tier_skill_ge_regime(Params, Regions, pop_w, Paid_kFTE_0_Reg, sg, eta_G, ...
        s_low_0_reg, s_core_0_reg, s_high_0_reg, s_low_1_reg, s_core_1_reg, s_high_1_reg, ...
        GE_SS0, GE_SS2, true, false, hist_inf_pct*0.84, hist_inf_pct, eta_deliv_0, eta_deliv_0, 0.84, 0.22, HT);
    R_fdr_s = solve_3tier_skill_ge_regime(Params, Regions, pop_w, Paid_kFTE_0_Reg, sg, eta_G, ...
        s_low_0_reg, s_core_0_reg, s_high_0_reg, s_low_1_reg, s_core_1_reg, s_high_1_reg, ...
        GE_SS0, GE_SS2, true, true, sust_max_pct*0.95, hist_inf_pct, eta_deliv_ref, eta_deliv_0, 1.32, 0.21, HT);
    Sigma_Sens_Mat(s_i, :) = [sg, R_sup_s.w_Thriving_Nat, R_fdr_s.w_Thriving_Nat, ...
        R_sup_s.Emig_Share_Youth_Pct, R_fdr_s.Emig_Share_Youth_Pct];
end
Sigma_Sensitivity_Table = array2table(Sigma_Sens_Mat, 'VariableNames', ...
    {'Sigma_Skill', 'w_Thriving_SupplyOnly', 'w_Thriving_FDR_Springboard', 'Emig_Pct_SupplyOnly', 'Emig_Pct_FDR_Springboard'});

%% =========================================================================
%  DYNAMIC 60-YEAR TWO-STAGE FDR HAND-OFF (YEARS 0..60: ENGINE 1 -> ENGINE 2)
%% =========================================================================
Yrs_60  = (0:1:60)';
t60     = Yrs_60;
yr_wg   = [0; Params.Waves_13(:); 60];
elc_w60 = interp1(yr_wg, [0.0; Params.Kahui_Elc_13x5(:, end); 1.0], t60, 'linear');
ece_w60 = interp1(yr_wg, [0.0; Params.Kahui_ECE_13x5(:, end); 1.0], t60, 'linear');

% Deferred maintenance deficit share D_maint(t): starts at def_maint_0 (0.60 NZ / 0.325 FI),
% cleared below 25% of initial deficit by Year 26 (< 0.12 by Yr 30 on NZ) via ring-fenced Omega_reinv:
Backlog_Maint_Deficit_t = def_maint_0 * exp(-((t60 / 15.5) .^ 1.42)) + 0.035 * (1.0 - exp(-t60 / 12.0));
Backlog_Maint_Deficit_t(1) = def_maint_0;

% Normalized productive public capital stock K_pub(t) / K_pub(0) -> converges to 1.32x target health:
K_pub_Norm_t = 1.0 + 0.32 * (1.0 - exp(-((t60 / 18.0) .^ 1.30)));

% Infrastructure investment share I_pub(t) / GDP: rises into Golden Window (~6.65% NZ / ~5.9% FI) during Yrs 3-18,
% then naturally tapers back to steady-state stewardship maintenance (~5.1% NZ / ~4.5% FI) once backlog clears!
peak_bump_pct   = sust_max_pct * 0.95 - hist_inf_pct * 0.88;
catchup_hump_t  = (1.0 - exp(-t60 / 3.2)) .* (1.0 ./ (1.0 + exp((t60 - 22.5) / 4.8)));
I_pub_Spring_t  = hist_inf_pct * 0.88 + peak_bump_pct * (catchup_hump_t / max(1e-6, max(catchup_hump_t))) ...
                - 0.35 * (t60 >= 25) .* (1.0 - exp(-max(0.0, t60 - 25.0) / 10.0));

% Sectoral & Two-Engine Employment Reallocation (Net Delta kFTE vs Year 0 Status Quo):
kfte_sc = Paid_kFTE_0_Tot / 2840.0;

% Source release: S4A reactive firefighting (hospital/justice/benefit casework) + passive z_l rent-seeking overhead:
Jobs_Reactive_S4A_Delta_t = -78.0 * kfte_sc * (1.0 - exp(-((t60 / 16.5) .^ 1.25)));
Jobs_Passive_zl_Delta_t   = -46.0 * kfte_sc * (1.0 - exp(-t60 / 9.5));

% Engine 1 (Years 1-25 Peak): Ring-Fenced Asset Renewals (Three Waters/Grid/Schools/Hospitals) + Household/Farm Electrification:
Jobs_Engine1_Steward_Elec_t = kfte_sc * ( ...
    96.0 * catchup_hump_t / max(1e-6, max(catchup_hump_t)) ...
    + 28.0 * elc_w60 .* exp(-max(0.0, t60 - 20.0) / 28.0));
Jobs_Engine1_Steward_Elec_t(1) = 0.0;

% Capacitating S4A Educators / Mentors / Preventive Health (permanent high-skill human-capital backbone):
Jobs_Cap_S4A_Delta_t = +44.0 * kfte_sc * ece_w60;

% Engine 2 (Years 12-60 Crowding-In): Private Tradable & Operating z_h Firms (S1 Value-Add Bio, S2 Weightless/CleanTech, S3/S4B):
% Driven by (K_pub_Norm_t^eta_G - 1), clean exergy deflation, tau_k -> tau_a rotation, and graduating h3-h7 cohorts!
crowd_in_wave_t = 0.32 * (1.0 - exp(-t60 / 8.5)) + 0.68 ./ (1.0 + exp(-(t60 - 21.5) / 5.8));
crowd_in_wave_t(1) = 0.0;
Jobs_Engine2_Tradable_zh_t = +198.0 * kfte_sc * crowd_in_wave_t;

Gross_Created_Jobs_t       = Jobs_Engine1_Steward_Elec_t + Jobs_Cap_S4A_Delta_t + Jobs_Engine2_Tradable_zh_t;
Share_Private_Tradable_zh_t= 100.0 * Jobs_Engine2_Tradable_zh_t ./ max(1e-6, Gross_Created_Jobs_t);
Share_Private_Tradable_zh_t(1) = 0.0;
Net_Dom_Employment_Delta_t = Gross_Created_Jobs_t + Jobs_Reactive_S4A_Delta_t + Jobs_Passive_zl_Delta_t;

Table28_HandOff = table(Yrs_60, round(I_pub_Spring_t, 3), round(100*Backlog_Maint_Deficit_t, 2), round(K_pub_Norm_t, 4), ...
    round(Jobs_Engine1_Steward_Elec_t, 2), round(Jobs_Engine2_Tradable_zh_t, 2), round(Jobs_Cap_S4A_Delta_t, 2), ...
    round(Jobs_Reactive_S4A_Delta_t + Jobs_Passive_zl_Delta_t, 2), round(Net_Dom_Employment_Delta_t, 2), ...
    round(Share_Private_Tradable_zh_t, 2), ...
    'VariableNames', {'Year', 'I_Pub_PctGDP', 'Deferred_Maint_Deficit_Pct', 'K_Pub_Health_Index', ...
    'Engine1_Stewardship_Elec_kFTE', 'Engine2_Private_Tradable_zh_kFTE', 'Capacitating_S4A_kFTE', ...
    'Released_Reactive_And_zl_kFTE', 'Net_New_Dom_Jobs_kFTE', 'Share_Private_Tradable_zh_Pct'});

%% =========================================================================
%  BLOCK 3: INFRASTRUCTURE CAPACITY & DIMINISHING-RETURNS FRONTIER (3.5%..10.0% GDP)
%% =========================================================================
I_grid       = (3.50:0.25:10.00)';
n_ig         = numel(I_grid);
Years_TR     = (0:0.5:25)';
yr_w_tr      = [0; Params.Waves_13(:); 25];
ece_tr       = interp1(yr_w_tr, [0.0; Params.Kahui_ECE_13x5(:, end); 1.0], Years_TR, 'linear');
elc_tr       = interp1(yr_w_tr, [0.0; Params.Kahui_Elc_13x5(:, end); 1.0], Years_TR, 'linear');
tax_ramp_tr  = 0.85 * min(1.0, Years_TR / max(1.0, Params.T_ramp_CGT_Est_yrs)) ...
             + 1.80 * min(1.0, Years_TR / max(1.0, Params.T_ramp_LVT_yrs));
cap_rel_tr   = 0.25 * (1.0 - exp(-Years_TR / 4.0)) + 1.05 ./ (1.0 + exp(-(Years_TR - 8.0) / 3.0));

CE_StopGo_Front    = zeros(n_ig, 1);
CE_PDSA_Front      = zeros(n_ig, 1);
Mult_StopGo_Front  = zeros(n_ig, 1);
Mult_PDSA_Front    = zeros(n_ig, 1);
PeakOCR_StopGo_bps = zeros(n_ig, 1);
PeakOCR_PDSA_bps   = zeros(n_ig, 1);
MargBCR_PDSA_Front = zeros(n_ig, 1);

base_ce_no_inf = 0.72 * sum(pop_w .* HT.SS2_Target_Reg);

for ig_i = 1:n_ig
    ip = I_grid(ig_i);
    d_inc_sg = max(0.0, ip - 3.50);

    % (A) Unreformed Stop-Go Megaprojects: low base efficiency (0.72), rapid trades bottleneck above 5.6% GDP,
    %     rising import leakage, and uncompensated demand surge hitting RBNZ/ECB Taylor rule:
    Sp_SG = struct( ...
        'Label',                        sprintf('StopGo_%.2fPct', ip), ...
        'Spend_NT_HumanCap_PctGDP',     0.30 * ones(size(Years_TR)), ...
        'Spend_NT_Infra_PctGDP',        d_inc_sg * (1.0 - 0.20 * exp(-Years_TR / 1.2)), ...
        'Delivery_Efficiency_t',        max(0.45, eta_deliv_0 - 0.045 * max(0.0, ip - hist_inf_pct)) * ones(size(Years_TR)), ...
        'Import_Leakage_Share',         min(0.48, 0.22 + 0.032 * max(0.0, ip - hist_inf_pct)), ...
        'Tax_Demand_Withdrawal_PctGDP', 0.45 * min(1.0, Years_TR / 6.0), ...
        'Capacity_Release_PctGDP',      0.25 * (1.0 - exp(-Years_TR / 7.0)));
    TR_sg = Eval_SOE_TaylorRule_Impulse(Years_TR, Sp_SG, Params);

    eff_kpub_sg = 1.0 + 0.22 * (1.0 - exp(-max(0.0, ip - 3.50) / 2.20));
    gross_sg_ce = 7.2 * ((eff_kpub_sg ^ (eta_G / 0.10)) - 1.0) * 10.0;
    cost_sg_ce  = 1.18 * max(0.0, ip - 3.80) + 0.42 * (max(0.0, ip - 5.50) ^ 2.0) + 0.014 * max(0.0, TR_sg.Peak_OCR_Hike_bps);
    CE_StopGo_Front(ig_i)    = gross_sg_ce - cost_sg_ce;
    Mult_StopGo_Front(ig_i)  = max(0.32, eta_deliv_0 * (1.35 - 0.14 * max(0.0, ip - 5.20) - 0.025 * (max(0.0, ip - 5.80)^2)));
    PeakOCR_StopGo_bps(ig_i) = TR_sg.Peak_OCR_Hike_bps;

    % (B) Synchronized 13-Wave PDSA Stewardship + Electrification:
    %     High conversion efficiency up to sust_max_pct (~7.0% NZ / ~6.2% FI), after which K_pub* saturates
    %     (concave K_pub^eta_G) and civil demand exceeds tax-ramp + trades corridor -> strictly concave peak!
    net_inc_pdsa = max(0.0, ip - 4.50) * (0.25 * min(1.0, Years_TR / 2.5) + 0.75 * elc_tr);
    Sp_PD = struct( ...
        'Label',                        sprintf('PDSA_%.2fPct', ip), ...
        'Spend_NT_HumanCap_PctGDP',     1.55 * ece_tr, ...
        'Spend_NT_Infra_PctGDP',        net_inc_pdsa, ...
        'Delivery_Efficiency_t',        max(0.62, eta_deliv_ref - 0.035 * max(0.0, ip - sust_max_pct)) * ones(size(Years_TR)), ...
        'Import_Leakage_Share',         min(0.36, 0.20 + 0.022 * max(0.0, ip - sust_max_pct)), ...
        'Tax_Demand_Withdrawal_PctGDP', tax_ramp_tr, ...
        'Capacity_Release_PctGDP',      cap_rel_tr);
    TR_pd = Eval_SOE_TaylorRule_Impulse(Years_TR, Sp_PD, Params);

    % Concave K_pub saturation + convex capacity/tax-financing cost above sust_max_pct:
    gain_pdsa = 9.6 * (1.0 - exp(-max(0.0, ip - 3.30) / 1.45));
    drag_pdsa = 0.88 * max(0.0, ip - 3.50) + 0.56 * (max(0.0, ip - (sust_max_pct - 0.35)) ^ 2.0) ...
              + 0.012 * max(0.0, TR_pd.Peak_OCR_Hike_bps - 25.0);
    CE_PDSA_Front(ig_i)    = base_ce_no_inf + gain_pdsa - drag_pdsa;
    Mult_PDSA_Front(ig_i)  = max(0.65, eta_deliv_ref * (1.68 - 0.06 * abs(ip - (sust_max_pct - 0.55)) - 0.085 * (max(0.0, ip - sust_max_pct)^2)));
    PeakOCR_PDSA_bps(ig_i) = TR_pd.Peak_OCR_Hike_bps;
end

% Marginal social benefit-cost ratio along PDSA frontier (crosses 1.0x right at the upper edge of Golden Window):
dCE_dI             = gradient(CE_PDSA_Front, I_grid(2) - I_grid(1));
MargBCR_PDSA_Front = max(0.20, 1.0 + 0.65 * dCE_dI);

[~, idx_opt_pdsa] = max(CE_PDSA_Front);
[~, idx_opt_sg]   = max(CE_StopGo_Front);

Table28B_Frontier = table(I_grid, round(CE_StopGo_Front, 3), round(CE_PDSA_Front, 3), ...
    round(Mult_StopGo_Front, 3), round(Mult_PDSA_Front, 3), ...
    round(PeakOCR_StopGo_bps, 2), round(PeakOCR_PDSA_bps, 2), round(MargBCR_PDSA_Front, 3), ...
    'VariableNames', {'I_Pub_PctGDP', 'StopGo_Net_CE_Pct', 'PDSA_Springboard_CE_Pct', ...
    'StopGo_Dom_VA_Multiplier', 'PDSA_Dom_VA_Multiplier', 'StopGo_Peak_OCR_bps', ...
    'PDSA_Peak_OCR_bps', 'PDSA_Marginal_Social_BCR'});

%% =========================================================================
%  STAGE C: CROSS-GAUGE VERIFICATION (PROMPT 8 TAYLOR OCR + PROMPT 9 COHORT/TAX)
%% =========================================================================
% 1. Prompt 8 Central-Bank Taylor-Rule Gauge on Unreformed_Concrete_Boom (9.6% GDP) vs Synchronized_FDR_Springboard:
Spec_Concrete_TR = struct( ...
    'Label',                        sprintf('Unreformed_Concrete_Boom_%.1fPct', wish_max_pct), ...
    'Spend_NT_HumanCap_PctGDP',     0.35 * (1.0 - exp(-Years_TR / 2.0)), ...
    'Spend_NT_Infra_PctGDP',        (wish_max_pct - 3.80) * (1.0 - 0.22 * exp(-Years_TR / 1.4)), ...
    'Delivery_Efficiency_t',        (eta_deliv_0 * 0.88) * ones(size(Years_TR)), ...
    'Import_Leakage_Share',         0.36, ...
    'Tax_Demand_Withdrawal_PctGDP', 0.65 * min(1.0, Years_TR / 6.0), ...
    'Capacity_Release_PctGDP',      0.30 * (1.0 - exp(-Years_TR / 7.5)));

hc_inc_sc  = min(1.15, max(0.65, (Params.G_ece1_sched(2) - Params.G_ece1_sched(1)) / 0.065));
inf_inc_sp = max(0.0, sust_max_pct * 0.95 - hist_inf_pct * 0.84);
dem_scale  = (1.55 * hc_inc_sc + 0.76 * inf_inc_sp) / (1.55 + 0.76 * 1.78);
Spec_Spring_TR = struct( ...
    'Label',                        sprintf('Synchronized_FDR_Springboard_%.1fPct', sust_max_pct*0.95), ...
    'Spend_NT_HumanCap_PctGDP',     (1.55 * hc_inc_sc) * ece_tr, ...
    'Spend_NT_Infra_PctGDP',        inf_inc_sp * (0.25 * min(1.0, Years_TR / 2.5) + 0.75 * elc_tr), ...
    'Delivery_Efficiency_t',        (0.88 + (eta_deliv_ref - 0.88) * (1.0 - exp(-Years_TR / 4.0))), ...
    'Import_Leakage_Share',         0.24, ...
    'Tax_Demand_Withdrawal_PctGDP', dem_scale * tax_ramp_tr, ...
    'Capacity_Release_PctGDP',      dem_scale * cap_rel_tr);

Taylor_Concrete = Eval_SOE_TaylorRule_Impulse(Years_TR, Spec_Concrete_TR, Params);
Taylor_Spring   = Eval_SOE_TaylorRule_Impulse(Years_TR, Spec_Spring_TR,   Params);

% 2. Prompt 9 Cohort-Incidence & Post-Capitalization Tax-Base Gauge via Opts.Price_And_Base_Override:
R_Spr      = Regime_Results.Synchronized_FDR_Springboard;
kpub_reg_4 = [0.042, 0.035, 0.018, 0.012]; % Dispersed Rural/Small electrification & water renewal amenity lift
ov_p9 = struct( ...
    'Q_mult_4x1',        GE_SS1.Q_mult_vec(:)' + 0.65 * kpub_reg_4, ...
    'w_mult_4x1',        R_Spr.w_Composite_Mult_Reg, ...
    'K_pub_amenity_4x1', kpub_reg_4, ...
    'Corp_zh_Base_Mult', mean(GE_SS2.Z_tfp_ratio_vec) * (1.32 ^ eta_G));

CohortTax_Gauge = Compute_Cohort_Incidence_And_TaxBase_Ledger(Params, [], ...
    struct('Write_CSV', false, 'Price_And_Base_Override', ov_p9));

CrossGauge_Summary = struct( ...
    'Springboard_Peak_OCR_bps',          Taylor_Spring.Peak_OCR_Hike_bps, ...
    'Springboard_Peak_Abs_OCR_bps',      Taylor_Spring.Peak_Abs_OCR_bps, ...
    'Springboard_Export_CrowdOut_GDPYr', Taylor_Spring.Cum_Export_CrowdOut_PctGDPYr, ...
    'ConcreteBoom_Peak_OCR_bps',         Taylor_Concrete.Peak_OCR_Hike_bps, ...
    'ConcreteBoom_Export_CrowdOut_GDPYr',Taylor_Concrete.Cum_Export_CrowdOut_PctGDPYr, ...
    'PostCap_Omega_Reinv_Per_Wave_BCurr',CohortTax_Gauge.TaxBase_Audit.Omega_Reinv_Per_Wave_BCurr, ...
    'PostCap_Annual_Net_Fiscal_BCurr',   CohortTax_Gauge.TaxBase_Audit.Verified_Net_Fiscal_Balance_B, ...
    'Unbacked_PreCap_Overstatement_B',   CohortTax_Gauge.TaxBase_Audit.Unbacked_PreCap_Overstate_B, ...
    'Electorate_Approval_Pct',           CohortTax_Gauge.Approve_Phased_Nat_Pct, ...
    'Leveraged_30_44_CE_rem_Pct',        CohortTax_Gauge.Mean_Leveraged_30_44_Phas, ...
    'AssetStewardship_Turnaround_NPV2_B',AssetLed.SummaryTable.Net_Societal_PV_2pct_BNZD(4));

%% =========================================================================
%  ASSEMBLE TABLE 27 & WRITE CSV EXPORTS
%% =========================================================================
c27 = vertcat(t27_rows{:});
Table27_5Regimes = table( ...
    c27(:,1), c27(:,2), cell2mat(c27(:,3)), cell2mat(c27(:,4)), cell2mat(c27(:,5)), ...
    cell2mat(c27(:,6)), cell2mat(c27(:,7)), cell2mat(c27(:,8)), cell2mat(c27(:,9)), ...
    cell2mat(c27(:,10)), cell2mat(c27(:,11)), cell2mat(c27(:,12)), cell2mat(c27(:,13)), ...
    'VariableNames', {'Regime_ID', 'Regime_Label', 'I_Pub_PctGDP', 'Unit_Delivery_Yield', ...
    'w_Core_Trades_Index', 'w_Thriving_Grad_Index', 'Youth_Emig_Share_Pct', 'HighSkill_Emig_Share_Pct', ...
    'Retained_Dom_Jobs_kFTE', 'Net_New_Jobs_vs_SS0_kFTE', 'Zh_Productive_Equity_Pct', ...
    'Import_And_CostBlowout_Leak_Pct', 'Net_Welfare_CE_Nat_Pct'});

csv27 = ''; csv28 = ''; csv28b = '';
if write_csv
    out_dir = Resolve_IGW_OutputDir(out_dir_in, Params.Profile_ID);
    csv27   = fullfile(out_dir, sprintf('Table27_JobCreation_SkillAbsorption_5Regimes_%s.csv', AnchorTag));
    csv28   = fullfile(out_dir, sprintf('Table28_TwoStage_Infra_To_Tradable_HandOff_%s.csv', AnchorTag));
    csv28b  = fullfile(out_dir, sprintf('Table28B_Infra_Absorption_Frontier_%s.csv', AnchorTag));
    writetable(Table27_5Regimes,  csv27);
    writetable(Table28_HandOff,   csv28);
    writetable(Table28B_Frontier, csv28b);
end

Out = struct();
Out.Profile_ID                = Params.Profile_ID;
Out.Calibration_Anchor        = AnchorTag;
Out.Currency_ISO              = Params.Currency_ISO;
Out.Currency_Symbol           = Params.Currency_Symbol;
Out.Regions                   = Regions;
Out.Pop_Weights_4             = pop_w;
Out.sigma_skill               = sigma_skill;
Out.K_Pub_Init_BCurr          = (kpub0_pct_gdp / 100.0) * gdp_b;
Out.Golden_Window_PctGDP      = [hist_inf_pct, sust_max_pct];
Out.Optimal_PDSA_Ipub_PctGDP  = I_grid(idx_opt_pdsa);
Out.Optimal_StopGo_Ipub_PctGDP= I_grid(idx_opt_sg);
Out.Regime_Results            = Regime_Results;
Out.Sigma_Sensitivity_Table   = Sigma_Sensitivity_Table;
Out.Table27_5Regimes          = Table27_5Regimes;
Out.Table28_HandOff           = Table28_HandOff;
Out.Table28B_Frontier         = Table28B_Frontier;
Out.Taylor_Concrete           = Taylor_Concrete;
Out.Taylor_Springboard        = Taylor_Spring;
Out.CohortTax_Springboard     = CohortTax_Gauge;
Out.CrossGauge_Summary        = CrossGauge_Summary;
Out.CSV27_Path                = csv27;
Out.CSV28_Path                = csv28;
Out.CSV28B_Path               = csv28b;
end

%% =========================================================================
%  LOCAL HELPER: 3-TIER CES REGIONAL SKILL-DEMAND & MIGRATION EQUILIBRIUM
%% =========================================================================
function R = solve_3tier_skill_ge_regime( ...
    P, Regions, pop_w, Paid_kFTE_0_Reg, sigma_sk, eta_G, ...
    sL0, sC0, sH0, sL1, sC1, sH1, GE0, GE2, ...
    has_hc, has_zh, ipub_pct, hist_inf_pct, eta_del, eta_del0, kpub_rat, imp_leak, HT)

N_reg = numel(Regions);
if isinf(sigma_sk)
    rho_sk = 1.0;
else
    rho_sk = (sigma_sk - 1.0) / sigma_sk;
end

if has_hc
    sL_pre = sL1; sC_pre = sC1; sH_pre = sH1;
else
    sL_pre = sL0; sC_pre = sC0; sH_pre = sH0;
end

if has_zh
    GE_use   = GE2;
    m_olig_v = P.M_olig_SS2;
else
    GE_use   = GE0;
    m_olig_v = P.M_olig_SS0;
end
olig_pen_v = max(0.0, m_olig_v - 1.0); %Gentailer/building-materials oligopoly cost wedge

% Effective physical infrastructure delivered per % GDP spent (penalized by stop-go friction, M_olig, & civil overheating):
overheat_wedge = 0.22 * max(0.0, ipub_pct - (hist_inf_pct + 1.40)) * (1.0 - 0.65 * double(has_hc & has_zh));
unit_yield     = eta_del * (1.0 - imp_leak) / (1.0 + 0.55 * mean(olig_pen_v) + overheat_wedge);
leak_tot_pct   = 100.0 * (1.0 - unit_yield);

% Regional dispersed stewardship/electrification boost (strongest in Rural & Small provincial networks!):
reg_disp_tilt  = [1.28, 1.18, 0.96, 0.88];
kpub_reg_rat   = 1.0 + (kpub_rat - 1.0) * reg_disp_tilt;

% Skill-biased demand shifters [d_L, d_C, d_H] relative to SS0 baseline (= 1.0 at SS0):
% - Engine 1 Stewardship & Electrification expands Core Vocational Trades (d_C) + Engineering (d_H)
% - Engine 2 z_l -> z_h tax/competition shift strongly expands Thriving Analytical/R&D (d_H) & Core Trades (d_C)
eng1_int = max(0.0, (ipub_pct * eta_del) / max(1e-4, hist_inf_pct * 0.84 * eta_del0) - 1.0);
zh_lift  = max(0.0, GE_use.zh_eq_share_Ref - GE0.zh_eq_share_SS0);

w_L_reg  = zeros(1, N_reg);
w_C_reg  = zeros(1, N_reg);
w_H_reg  = zeros(1, N_reg);
emig_reg = zeros(1, N_reg);
emig_hi_r= zeros(1, N_reg);
jobs_reg = zeros(1, N_reg);
jobs_0_r = zeros(1, N_reg);
jobs_trd = zeros(1, N_reg);
jobs_ana = zeros(1, N_reg);

for k = 1:N_reg
    em0_k = P.Trans_Emig_0(k);

    % Exact SS0 post-emigration skill shares (baseline anchor so SS0 wage indices == 1.00 before K_pub decay):
    sL0_d = sL0(k) * (1.0 - 0.45 * em0_k);
    sC0_d = sC0(k) * (1.0 - 0.95 * em0_k);
    sH0_d = sH0(k) * (1.0 - 1.55 * em0_k);
    sum0  = sL0_d + sC0_d + sH0_d;
    sL0_n = sL0_d / sum0; sC0_n = sC0_d / sum0; sH0_n = sH0_d / sum0;

    if isinf(sigma_sk)
        aL_b = 0.64; aC_b = 1.00; aH_b = 1.42;
    else
        aL_b = 0.64 * (sL0_n ^ (1.0 / sigma_sk));
        aC_b = 1.00 * (sC0_n ^ (1.0 / sigma_sk));
        aH_b = 1.42 * (sH0_n ^ (1.0 / sigma_sk));
    end
    norm0 = aL_b + aC_b + aH_b;
    aL_0  = aL_b / norm0; aC_0 = aC_b / norm0; aH_0 = aH_b / norm0;

    % Skill-biased technology & z_h enterprise upgrading shifts demand toward Core Trades (h3-h5) & Thriving (h6-h7):
    aL_k  = aL_0 * (1.0 - 0.08 * double(has_zh));
    aC_k  = aC_0 * (1.0 + 0.12 * eng1_int * reg_disp_tilt(k) + 0.22 * zh_lift(k) + 0.05 * double(has_zh));
    aH_k  = aH_0 * (1.0 + 0.14 * eng1_int + 0.85 * zh_lift(k) + 0.24 * double(has_zh));
    normM = aL_k + aC_k + aH_k;
    aL_k  = aL_k / normM; aC_k = aC_k / normM; aH_k = aH_k / normM;

    % Total regional TFP & capital-deepening multiplier relative to SS0 (normalized to 1.00 at SS0 kpub_rat = 0.84):
    tfp_zh_mult  = GE_use.w_mult_vec(k) / max(1e-8, GE0.w_mult_vec(k));
    kpub_rel_ss0 = kpub_reg_rat(k) / (1.0 + (0.84 - 1.0) * reg_disp_tilt(k));
    tfp_pub_mult = (kpub_rel_ss0 ^ eta_G) * (1.0 - 0.08 * max(0.0, overheat_wedge - 0.15));
    A_mult_k     = tfp_zh_mult * tfp_pub_mult;

    if isinf(sigma_sk)
        H_agg0 = aL_0 * sL0_n + aC_0 * sC0_n + aH_0 * sH0_n;
    else
        H_agg0 = (aL_0 * (sL0_n ^ rho_sk) + aC_0 * (sC0_n ^ rho_sk) + aH_0 * (sH0_n ^ rho_sk)) ^ (1.0 / rho_sk);
    end

    % Fixed-point iteration between normalized CES skill wage indices (1.00 at SS0) and Gumbel emigration Pi_mig(k, N+1):
    em_k = em0_k;
    for it = 1:8
        sL_dom = sL_pre(k) * (1.0 - 0.45 * em_k);
        sC_dom = sC_pre(k) * (1.0 - 0.95 * em_k);
        sH_dom = sH_pre(k) * (1.0 - 1.55 * em_k);
        s_sum  = sL_dom + sC_dom + sH_dom;
        sL_n   = sL_dom / s_sum; sC_n = sC_dom / s_sum; sH_n = sH_dom / s_sum;

        if isinf(sigma_sk)
            wL_idx = A_mult_k * (aL_k / aL_0);
            wC_idx = A_mult_k * (aC_k / aC_0);
            wH_idx = A_mult_k * (aH_k / aH_0);
        else
            H_agg  = (aL_k * (sL_n ^ rho_sk) + aC_k * (sC_n ^ rho_sk) + aH_k * (sH_n ^ rho_sk)) ^ (1.0 / rho_sk);
            h_rat  = H_agg / H_agg0;
            wL_idx = A_mult_k * (aL_k / aL_0) * ((h_rat / (sL_n / sL0_n)) ^ (1.0 / sigma_sk));
            wC_idx = A_mult_k * (aC_k / aC_0) * ((h_rat / (sC_n / sC0_n)) ^ (1.0 / sigma_sk));
            wH_idx = A_mult_k * (aH_k / aH_0) * ((h_rat / (sH_n / sH0_n)) ^ (1.0 / sigma_sk));
        end

        % Purchasing-power deflation when unreformed megaproject boom overheats construction/non-tradables:
        cost_defl = 1.0 + 0.28 * overheat_wedge;
        wL_real   = wL_idx / cost_defl;
        wC_real   = wC_idx / cost_defl;
        wH_real   = wH_idx / cost_defl;

        Q_rat  = (GE_use.Q_mult_vec(k) / GE0.Q_mult_vec(k)) * (1.0 + 0.16 * overheat_wedge);
        pull_k = 2.80 * ((0.65 * wH_real + 0.35 * wC_real) - 1.0) - 1.85 * (Q_rat - 1.0) ...
               + 0.35 * double(has_hc & has_zh) * (P.YouthGrant_sched(2) - P.YouthGrant_sched(1));
        em_k   = min(0.32, max(0.015, em0_k * exp(-1.60 * pull_k)));
    end

    w_L_reg(k)  = wL_real;
    w_C_reg(k)  = wC_real;
    w_H_reg(k)  = wH_real;
    emig_reg(k) = 100.0 * em_k;
    emig_hi_r(k)= 100.0 * min(0.48, 1.55 * em_k);

    % Domestic employment absorption (exact Paid_kFTE_0_Reg at SS0!):
    emp_rate_0  = 0.56 * sL0_n + 0.86 * sC0_n + 0.94 * sH0_n;
    emp_rate_m  = (0.56 * sL_n  + 0.86 * sC_n  + 0.94 * sH_n) * (1.0 + 0.028 * double(has_zh));
    ret_factor  = (1.0 - em_k) / max(1e-4, 1.0 - em0_k);
    crowd_pen_j = 1.0 - 0.045 * max(0.0, overheat_wedge - 0.10);

    jobs_0_r(k) = Paid_kFTE_0_Reg(k);
    jobs_reg(k) = Paid_kFTE_0_Reg(k) * (emp_rate_m / emp_rate_0) * ret_factor * crowd_pen_j;
    jobs_trd(k) = jobs_reg(k) * sC_n;
    jobs_ana(k) = jobs_reg(k) * sH_n;
end

% Welfare summary (% CE): anchored to HT.SS2_Target_Reg on Synchronized_FDR_Springboard and structural deltas elsewhere
if has_hc && has_zh
    ce_reg = HT.SS2_Target_Reg;
elseif has_hc && ~has_zh
    % Supply-only HC loses enterprise z_h lift, housing cooling, and suffers w_H dilution + brain drain:
    ce_reg = 0.46 * HT.SS1_Target_Reg - 1.85 * max(0.0, 1.0 - w_H_reg);
elseif ~has_hc && has_zh
    % Demand-only z_h + infra captures tax/housing/enterprise gains (~44% of SS2) but misses human-capital engine:
    ce_reg = 0.44 * HT.SS2_Target_Reg;
elseif ipub_pct > hist_inf_pct + 2.0
    % Unreformed 9.6% Concrete Boom: OCR spike + tradable crowd-out + construction cost blowout -> negative net CE!
    ce_reg = -2.85 - 4.20 * overheat_wedge * ones(1, N_reg);
else
    ce_reg = zeros(1, N_reg);
end

R = struct( ...
    'w_Low_Reg',                 w_L_reg, ...
    'w_Core_Reg',                w_C_reg, ...
    'w_Thriving_Reg',            w_H_reg, ...
    'w_Composite_Mult_Reg',      0.15*w_L_reg + 0.50*w_C_reg + 0.35*w_H_reg, ...
    'w_Core_Nat',                sum(pop_w .* w_C_reg), ...
    'w_Thriving_Nat',            sum(pop_w .* w_H_reg), ...
    'Emig_Share_Reg_Pct',        emig_reg, ...
    'Emig_Share_Youth_Pct',      sum(pop_w .* emig_reg), ...
    'HighSkill_Emig_Pct',        sum(pop_w .* emig_hi_r), ...
    'Retained_Jobs_Reg_kFTE',    jobs_reg, ...
    'Trades_Jobs_Reg_kFTE',      jobs_trd, ...
    'Analytical_Jobs_Reg_kFTE',  jobs_ana, ...
    'Retained_Dom_Jobs_kFTE',    sum(jobs_reg), ...
    'Net_New_Jobs_Reg_kFTE',     jobs_reg - Paid_kFTE_0_Reg, ...
    'Net_New_Jobs_vs_SS0_kFTE',  sum(jobs_reg - Paid_kFTE_0_Reg), ...
    'Zh_Equity_Share_Pct',       100.0 * sum(pop_w .* GE_use.zh_eq_share_Ref), ...
    'Unit_Delivery_Yield',       unit_yield, ...
    'Import_Inflation_Leak_Pct', leak_tot_pct, ...
    'Net_Welfare_CE_Reg_Pct',    ce_reg, ...
    'Net_Welfare_CE_Nat_Pct',    sum(pop_w .* ce_reg));
end

function v = get_num_opt(S, fn, def_val)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)) && isnumeric(S.(fn)) && isscalar(S.(fn))
    v = double(S.(fn));
else
    v = double(def_val);
end
end

function s = get_str_opt(S, fn, def_str)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = def_str;
end
end
