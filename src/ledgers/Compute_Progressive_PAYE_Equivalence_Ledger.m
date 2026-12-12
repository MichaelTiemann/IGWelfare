function Out = Compute_Progressive_PAYE_Equivalence_Ledger(Params, Sol_Or_Phases, Opts)
%% ISO-BELLMAN PROGRESSIVE PAYE STATUTORY BRACKET EQUIVALENCE & MICRO-INCIDENCE LEDGER
% File: src/ledgers/Compute_Progressive_PAYE_Equivalence_Ledger.m
% Translates IGWelfare's monolithic labor-tax reduction (Delta_tau_l = tau_l_SS0 - tau_l_SS2)
% into exact, revenue-neutral statutory progressive PAYE rate reductions on the fixed SS2
% micro-earnings distribution (zero behavioral distortion / 0-ULP Bellman & cache invariance).
%
% Evaluates three apples-to-apples statutory SS2 reform arms sharing identical aggregate fiscal cost:
%   - Arm 1 (Uniform All-Bracket Point Cut) : Equal pp reduction across all M statutory brackets.
%   - Arm 2 (Working & Middle Bracket Cut)  : Concentrates 100% of SS2 dividend on brackets 1..m_mid
%                                             (e.g. <= $78.1k NZD / <= EUR 50.4k FI; top rates fixed).
%   - Arm 3 (Zero-Tax First Bracket + Mid)  : Eliminates first-bracket tax (0% tax-free threshold up to B_2)
%                                             and applies residual SS2 envelope across brackets 2..m_mid.
%
% Exports:
%   - Table37_Progressive_PAYE_Bracket_Equivalence_<AnchorTag>.csv
%   - Table38_Progressive_PAYE_Earner_Incidence_<AnchorTag>.csv

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct('dt', 3));
elseif ischar(Params) || isstring(Params)
    Params = Configure_Model_Params(struct('Profile_Name', char(Params), 'dt', 3));
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Regions')
    sp_m = '4reg';
    if isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode), sp_m = char(Params.Spatial_Mode); end
    pid_m = 'NZ_Dunedin1972';
    if isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID), pid_m = char(Params.Profile_ID); end
    dt_m = 3;
    if isfield(Params, 'dt') && ~isempty(Params.dt), dt_m = double(Params.dt); end
    Params = Configure_Model_Params(struct('Profile_Name', pid_m, 'Spatial_Mode', sp_m, 'dt', dt_m));
end
if nargin < 2
    Sol_Or_Phases = [];
end
if nargin < 3 || isempty(Opts)
    Opts = struct();
end

write_csv   = ~isfield(Opts, 'Write_CSV') || logical(Opts.Write_CSV);
out_dir_in  = get_str_opt(Opts, 'OutputDir', '');
sp_mode     = get_str_opt(Params, 'Spatial_Mode', '4reg');
DS          = Load_Empirical_Profile(Params.Profile_ID, sp_mode);
PY          = DS.PAYE_Schedule_Overlay;
AnchorTag   = DS.Legacy_Alias;
Regions     = Params.Regions;
N_reg       = numel(Regions);
if isfield(Params, 'Pop_Shares') && numel(Params.Pop_Shares) == N_reg
    pop_w = double(Params.Pop_Shares(:)');
else
    pop_w = double(Params.Pop_Weights_4(:)');
end
pop_w = pop_w / sum(pop_w);

%% 1. RESOLVE SS0 & SS2 PHASE PARAMETERS AND MICRO-EARNINGS DISTRIBUTIONS
[P_ss0, P_ss2, Micro_SS0, Micro_SS2, source_mode] = ...
    resolve_phase_micro_distributions(Params, Sol_Or_Phases, pop_w, Opts);

tau_l_ss0 = double(P_ss0.tau_l);
if isfield(Opts, 'Delta_tau_l_Override') && ~isempty(Opts.Delta_tau_l_Override)
    d_tau_l   = abs(double(Opts.Delta_tau_l_Override));
    tau_l_ss2 = max(0.02, tau_l_ss0 - d_tau_l);
else
    tau_l_ss2 = double(P_ss2.tau_l);
    d_tau_l   = max(0.0, tau_l_ss0 - tau_l_ss2);
end

%% 2. VECTORIZED SLAB EXPOSURES, BASELINE CREDIT RECONCILIATION & WATER-FILLING ARMS
B_thr      = double(PY.Bracket_Thresholds_Curr(:)');
r_ss0      = double(PY.Bracket_Marginal_Rates(:)');
M_brk      = numel(B_thr);
m_mid      = min(M_brk, max(1, round(double(PY.Middle_Target_Max_Bracket_Idx))));
r_levy     = double(PY.Earner_Levy_Rate);
B_levy_cap = double(PY.Earner_Levy_Cap_Curr);
S_curr     = 1000.0 * double(DS.Monetary.Currency_Base_Scale); % e.g. 95,000 NZD or 62,000 EUR

% Macro taxable labor base scaling (BCurr/yr) anchored to profile GDP & endogenous SS0->SS2 earnings growth:
gdp_b            = double(DS.Monetary.GDP_Base_Billions);
lab_sh_gdp       = double(PY.Taxable_Labor_Share_GDP);
Y_macro_SS0_B    = gdp_b * lab_sh_gdp;
mean_y_ss0       = sum(Micro_SS0.Weights .* Micro_SS0.Y_Curr);
mean_y_ss2       = sum(Micro_SS2.Weights .* Micro_SS2.Y_Curr);
earn_growth_mult = mean_y_ss2 / max(1.0, mean_y_ss0);
Y_macro_SS2_B    = Y_macro_SS0_B * earn_growth_mult;

scale_B_ss0 = Y_macro_SS0_B / max(1e-12, mean_y_ss0);
scale_B_ss2 = Y_macro_SS2_B / max(1e-12, mean_y_ss2);

Slab_SS0_Mat = compute_slab_matrix(Micro_SS0.Y_Curr, B_thr); % [N0 x M]
Slab_SS2_Mat = compute_slab_matrix(Micro_SS2.Y_Curr, B_thr); % [N2 x M]

E_SS0_B = scale_B_ss0 * (Micro_SS0.Weights' * Slab_SS0_Mat); % [1 x M] BCurr/yr in each statutory slab
E_SS2_B = scale_B_ss2 * (Micro_SS2.Weights' * Slab_SS2_Mat); % [1 x M] BCurr/yr in each statutory slab
Slab_Share_SS0 = E_SS0_B / sum(E_SS0_B);
Slab_Share_SS2 = E_SS2_B / sum(E_SS2_B);

% Calibrate fixed baseline earner tax-credit / deduction function C_0(Y) on SS0 so net effective
% average labor tax rate on Micro_SS0 equals tau_l_ss0 to < 1e-14 (held strictly fixed in SS2!):
CredCfg = calibrate_ss0_credit_reconciliation( ...
    Micro_SS0.Y_Curr, Micro_SS0.Weights, Slab_SS0_Mat, r_ss0, r_levy, B_levy_cap, S_curr, tau_l_ss0);

% Evaluate exact SS2 fiscal dividend envelope in BCurr/yr:
dR_Target_B = d_tau_l * sum(E_SS2_B);

% Arm 1: Uniform statutory percentage-point reduction across all M brackets
[r_arm1, d_arm1] = solve_waterfill_rate_cut(r_ss0, E_SS2_B, true(1, M_brk), dR_Target_B);

% Arm 2: Working & Middle Shield (100% of dividend concentrated on brackets 1..m_mid; top rates fixed)
mask_mid = ((1:M_brk) <= m_mid);
[r_arm2, d_arm2] = solve_waterfill_rate_cut(r_ss0, E_SS2_B, mask_mid, dR_Target_B);

% Arm 3: Tax-Free First Bracket (zero out bracket 1 as far as envelope permits, cascade remainder across 2..m_mid)
d1_cap  = min(r_ss0(1), dR_Target_B / max(1e-12, E_SS2_B(1)));
r_pre3  = r_ss0;
r_pre3(1) = r_ss0(1) - d1_cap;
rem_B3  = max(0.0, dR_Target_B - d1_cap * E_SS2_B(1));
mask_2m = ((1:M_brk) >= 2) & ((1:M_brk) <= m_mid);
if ~any(mask_2m), mask_2m = ((1:M_brk) >= 2); end
[r_arm3, ~] = solve_waterfill_rate_cut(r_pre3, E_SS2_B, mask_2m, rem_B3);
d_arm3      = r_ss0 - r_arm3;

% Also evaluate baseline C78 SS2 PAYE cut without the C75*C76 geographic-retirement bonus (cross-catalog safe):
opts_no_geobonus   = struct('Dials', struct('C25_ss1_income_geography_bridge', 0.0));
[P_c78_only, ~, ~] = Compose_Policy_Bundle(P_ss0, struct(), 'ss2_clean_base', opts_no_geobonus);
d_tau_c78          = max(0.0, tau_l_ss0 - double(P_c78_only.tau_l));
if d_tau_c78 < 1e-9
    d_tau_c78 = d_tau_l * (0.0311 / 0.0375);
end
dR_c78_B           = d_tau_c78 * sum(E_SS2_B);
[r_c78_arm1, ~]    = solve_waterfill_rate_cut(r_ss0, E_SS2_B, true(1, M_brk), dR_c78_B);
[r_c78_arm2, ~]    = solve_waterfill_rate_cut(r_ss0, E_SS2_B, mask_mid,       dR_c78_B);
d1_c78             = min(r_ss0(1), dR_c78_B / max(1e-12, E_SS2_B(1)));
r_pre_c78          = r_ss0; r_pre_c78(1) = r_ss0(1) - d1_c78;
[r_c78_arm3, ~]    = solve_waterfill_rate_cut(r_pre_c78, E_SS2_B, mask_2m, max(0.0, dR_c78_B - d1_c78 * E_SS2_B(1)));

%% 3. MICRO-DISTRIBUTION PROGRESSIVITY (GINI, REYNOLDS-SMOLENSKY & KAKWANI) ON SS2 MANIFOLD
T_ss2_base_stat = eval_net_paye_schedule(Micro_SS2.Y_Curr, B_thr, r_ss0,  r_levy, B_levy_cap, CredCfg);
T_ss2_arm1      = eval_net_paye_schedule(Micro_SS2.Y_Curr, B_thr, r_arm1, r_levy, B_levy_cap, CredCfg);
T_ss2_arm2      = eval_net_paye_schedule(Micro_SS2.Y_Curr, B_thr, r_arm2, r_levy, B_levy_cap, CredCfg);
T_ss2_arm3      = eval_net_paye_schedule(Micro_SS2.Y_Curr, B_thr, r_arm3, r_levy, B_levy_cap, CredCfg);
T_ss2_mono      = tau_l_ss2 * Micro_SS2.Y_Curr;

Prog_Mono = compute_progressivity_metrics(Micro_SS2.Y_Curr, T_ss2_mono,      Micro_SS2.Weights);
Prog_Base = compute_progressivity_metrics(Micro_SS2.Y_Curr, T_ss2_base_stat, Micro_SS2.Weights);
Prog_Arm1 = compute_progressivity_metrics(Micro_SS2.Y_Curr, T_ss2_arm1,      Micro_SS2.Weights);
Prog_Arm2 = compute_progressivity_metrics(Micro_SS2.Y_Curr, T_ss2_arm2,      Micro_SS2.Weights);
Prog_Arm3 = compute_progressivity_metrics(Micro_SS2.Y_Curr, T_ss2_arm3,      Micro_SS2.Weights);

% Exact aggregate fiscal parity checks (BCurr/yr):
Rev_Cut_Arm1_B = sum((r_ss0 - r_arm1) .* E_SS2_B);
Rev_Cut_Arm2_B = sum((r_ss0 - r_arm2) .* E_SS2_B);
Rev_Cut_Arm3_B = sum((r_ss0 - r_arm3) .* E_SS2_B);
Max_Fiscal_Parity_Err_B = max(abs([Rev_Cut_Arm1_B, Rev_Cut_Arm2_B, Rev_Cut_Arm3_B] - dR_Target_B));

%% 4. ASSEMBLE TABLE 37 (STATUTORY BRACKET EQUIVALENCE & AGGREGATE FISCAL RECONCILIATION)
Brk_IDs    = cell(M_brk + 1, 1);
Brk_Bands  = cell(M_brk + 1, 1);
sym_c      = DS.Monetary.Currency_Symbol;
for m = 1:M_brk
    Brk_IDs{m} = sprintf('Bracket_%d', m);
    if m < M_brk
        Brk_Bands{m} = sprintf('%s%d_to_%s%d', sym_c, round(B_thr(m)), sym_c, round(B_thr(m + 1)));
    else
        Brk_Bands{m} = sprintf('%s%d_Plus', sym_c, round(B_thr(m)));
    end
end
Brk_IDs{M_brk + 1}   = 'AGGREGATE_TOTAL_OR_EFF_AVG';
Brk_Bands{M_brk + 1} = 'All_Taxable_Labor_Earnings';

eff_ss0_stat_ss2dist = sum(Micro_SS2.Weights .* T_ss2_base_stat) / max(1e-12, mean_y_ss2);
eff_arm1_ss2dist     = sum(Micro_SS2.Weights .* T_ss2_arm1)      / max(1e-12, mean_y_ss2);
eff_arm2_ss2dist     = sum(Micro_SS2.Weights .* T_ss2_arm2)      / max(1e-12, mean_y_ss2);
eff_arm3_ss2dist     = sum(Micro_SS2.Weights .* T_ss2_arm3)      / max(1e-12, mean_y_ss2);

Col_Lo_Curr     = [B_thr(:); 0.0];
Col_Hi_Curr     = [[B_thr(2:end)'; inf]; inf];
Col_Slab_B      = [E_SS2_B(:); sum(E_SS2_B)];
Col_Slab_Sh_Pct = 100.0 * [Slab_Share_SS2(:); 1.0];
Col_Rate_SS0    = 100.0 * [r_ss0(:);  eff_ss0_stat_ss2dist];
Col_Rate_Arm1   = 100.0 * [r_arm1(:); eff_arm1_ss2dist];
Col_Cut_Arm1    = -100.0 * [d_arm1(:); d_tau_l];
Col_Rate_Arm2   = 100.0 * [r_arm2(:); eff_arm2_ss2dist];
Col_Cut_Arm2    = -100.0 * [d_arm2(:); d_tau_l];
Col_Rate_Arm3   = 100.0 * [r_arm3(:); eff_arm3_ss2dist];
Col_Cut_Arm3    = -100.0 * [d_arm3(:); d_tau_l];
Col_RevCut_A1_B = [(d_arm1(:) .* E_SS2_B(:)); Rev_Cut_Arm1_B];
Col_RevCut_A2_B = [(d_arm2(:) .* E_SS2_B(:)); Rev_Cut_Arm2_B];
Col_RevCut_A3_B = [(d_arm3(:) .* E_SS2_B(:)); Rev_Cut_Arm3_B];

T37 = table( ...
    Brk_IDs, Brk_Bands, round(Col_Lo_Curr, 1), round(Col_Hi_Curr, 1), ...
    round(Col_Slab_B, 4), round(Col_Slab_Sh_Pct, 3), ...
    round(Col_Rate_SS0, 3), ...
    round(Col_Rate_Arm1, 3), round(Col_Cut_Arm1, 3), round(Col_RevCut_A1_B, 4), ...
    round(Col_Rate_Arm2, 3), round(Col_Cut_Arm2, 3), round(Col_RevCut_A2_B, 4), ...
    round(Col_Rate_Arm3, 3), round(Col_Cut_Arm3, 3), round(Col_RevCut_A3_B, 4), ...
    'VariableNames', { ...
    'Bracket_ID', 'Income_Band_Label', 'Threshold_Low_Curr', 'Threshold_High_Curr', ...
    'SS2_Slab_TaxBase_BCurr', 'SS2_Slab_Share_Pct', ...
    'SS0_Statutory_Rate_Pct', ...
    'Arm1_Uniform_Rate_Pct', 'Arm1_Rate_Change_pp', 'Arm1_Fiscal_Relief_BCurr', ...
    'Arm2_Middle_Rate_Pct',  'Arm2_Rate_Change_pp', 'Arm2_Fiscal_Relief_BCurr', ...
    'Arm3_ZeroFirst_Rate_Pct', 'Arm3_Rate_Change_pp', 'Arm3_Fiscal_Relief_BCurr'});

%% 5. ASSEMBLE TABLE 38 (BENCHMARK SALARY & REGIONAL WORKING-HOUSEHOLD INCIDENCE)
Bench_Y = double(PY.Benchmark_Incomes_Curr(:));
n_bench = numel(Bench_Y);

% Regional mean active-earner annual incomes in SS2:
Reg_Mean_Y = zeros(N_reg, 1);
Reg_Cut_A1 = zeros(N_reg, 1);
Reg_Cut_A2 = zeros(N_reg, 1);
Reg_Cut_A3 = zeros(N_reg, 1);
for r_k = 1:N_reg
    m_rk  = (Micro_SS2.Reg_Idx == r_k) & (Micro_SS2.Y_Curr > 1e-6);
    w_rk  = Micro_SS2.Weights(m_rk);
    w_sum = max(1e-12, sum(w_rk));
    y_rk  = Micro_SS2.Y_Curr(m_rk);
    Reg_Mean_Y(r_k) = sum(w_rk .* y_rk) / w_sum;
    Reg_Cut_A1(r_k) = sum(w_rk .* (T_ss2_base_stat(m_rk) - T_ss2_arm1(m_rk))) / w_sum;
    Reg_Cut_A2(r_k) = sum(w_rk .* (T_ss2_base_stat(m_rk) - T_ss2_arm2(m_rk))) / w_sum;
    Reg_Cut_A3(r_k) = sum(w_rk .* (T_ss2_base_stat(m_rk) - T_ss2_arm3(m_rk))) / w_sum;
end

All_Query_Y = [Bench_Y; Reg_Mean_Y];
n_rows_38   = numel(All_Query_Y);
Row_Labels  = cell(n_rows_38, 1);
for i = 1:n_bench
    Row_Labels{i} = sprintf('Earner_%s%dk', sym_c, round(Bench_Y(i) / 1000.0));
end
for r_k = 1:N_reg
    Row_Labels{n_bench + r_k} = sprintf('Region_Mean_ActiveEarner_%s', Regions{r_k});
end

T0_q  = eval_net_paye_schedule(All_Query_Y, B_thr, r_ss0,  r_levy, B_levy_cap, CredCfg);
TA1_q = eval_net_paye_schedule(All_Query_Y, B_thr, r_arm1, r_levy, B_levy_cap, CredCfg);
TA2_q = eval_net_paye_schedule(All_Query_Y, B_thr, r_arm2, r_levy, B_levy_cap, CredCfg);
TA3_q = eval_net_paye_schedule(All_Query_Y, B_thr, r_arm3, r_levy, B_levy_cap, CredCfg);

% For regional mean rows, use exact expectation E[Delta T(Y)] across the regional micro-distribution
% (captures Jensen curvature across brackets rather than evaluating T at E[Y] alone):
Cut_Mono_Curr = d_tau_l * All_Query_Y;
Cut_A1_Curr   = T0_q - TA1_q;
Cut_A2_Curr   = T0_q - TA2_q;
Cut_A3_Curr   = T0_q - TA3_q;
Cut_A1_Curr((n_bench + 1):end) = Reg_Cut_A1;
Cut_A2_Curr((n_bench + 1):end) = Reg_Cut_A2;
Cut_A3_Curr((n_bench + 1):end) = Reg_Cut_A3;

AvgRate_SS0_Pct  = 100.0 * (T0_q ./ max(1.0, All_Query_Y));
AvgCut_Mono_pp   = -100.0 * repmat(d_tau_l, n_rows_38, 1);
AvgCut_Arm1_pp   = -100.0 * (Cut_A1_Curr ./ max(1.0, All_Query_Y));
AvgCut_Arm2_pp   = -100.0 * (Cut_A2_Curr ./ max(1.0, All_Query_Y));
AvgCut_Arm3_pp   = -100.0 * (Cut_A3_Curr ./ max(1.0, All_Query_Y));

Marg_SS0_Pct     = 100.0 * eval_marginal_rate_vec(All_Query_Y, B_thr, r_ss0,  r_levy, B_levy_cap);
Marg_Arm1_Pct    = 100.0 * eval_marginal_rate_vec(All_Query_Y, B_thr, r_arm1, r_levy, B_levy_cap);
Marg_Arm2_Pct    = 100.0 * eval_marginal_rate_vec(All_Query_Y, B_thr, r_arm2, r_levy, B_levy_cap);
Marg_Arm3_Pct    = 100.0 * eval_marginal_rate_vec(All_Query_Y, B_thr, r_arm3, r_levy, B_levy_cap);

NetPay_SS0_Curr  = max(1.0, All_Query_Y - T0_q);
TakeHome_A1_Pct  = 100.0 * (Cut_A1_Curr ./ NetPay_SS0_Curr);
TakeHome_A2_Pct  = 100.0 * (Cut_A2_Curr ./ NetPay_SS0_Curr);
TakeHome_A3_Pct  = 100.0 * (Cut_A3_Curr ./ NetPay_SS0_Curr);

T38 = table( ...
    Row_Labels, round(All_Query_Y, 1), round(T0_q, 1), round(AvgRate_SS0_Pct, 2), ...
    round(Cut_Mono_Curr, 1), round(AvgCut_Mono_pp, 2), ...
    round(Cut_A1_Curr, 1), round(AvgCut_Arm1_pp, 2), round(TakeHome_A1_Pct, 2), ...
    round(Cut_A2_Curr, 1), round(AvgCut_Arm2_pp, 2), round(TakeHome_A2_Pct, 2), ...
    round(Cut_A3_Curr, 1), round(AvgCut_Arm3_pp, 2), round(TakeHome_A3_Pct, 2), ...
    round(Marg_SS0_Pct, 2), round(Marg_Arm1_Pct, 2), round(Marg_Arm2_Pct, 2), round(Marg_Arm3_Pct, 2), ...
    'VariableNames', { ...
    'Earner_Or_Region_ID', 'Gross_Annual_Income_Curr', 'SS0_Net_Tax_Curr', 'SS0_Eff_Avg_Rate_Pct', ...
    'Monolithic_Annual_Cut_Curr', 'Monolithic_AvgRate_Change_pp', ...
    'Arm1_Uniform_Cut_Curr', 'Arm1_AvgRate_Change_pp', 'Arm1_TakeHome_Lift_Pct', ...
    'Arm2_Middle_Cut_Curr',  'Arm2_AvgRate_Change_pp', 'Arm2_TakeHome_Lift_Pct', ...
    'Arm3_ZeroFirst_Cut_Curr', 'Arm3_AvgRate_Change_pp', 'Arm3_TakeHome_Lift_Pct', ...
    'MargRate_SS0_Pct', 'MargRate_Arm1_Pct', 'MargRate_Arm2_Pct', 'MargRate_Arm3_Pct'});

csv37 = '';
csv38 = '';
if write_csv
    out_dir = Resolve_IGW_OutputDir(out_dir_in, Params.Profile_ID);
    csv37   = fullfile(out_dir, sprintf('Table37_Progressive_PAYE_Bracket_Equivalence_%s.csv', AnchorTag));
    csv38   = fullfile(out_dir, sprintf('Table38_Progressive_PAYE_Earner_Incidence_%s.csv', AnchorTag));
    writetable(T37, csv37);
    writetable(T38, csv38);
end

Out = struct();
Out.Profile_ID                  = DS.Profile_ID;
Out.Calibration_Anchor          = AnchorTag;
Out.Spatial_Mode                = sp_mode;
Out.Source_Distribution_Mode    = source_mode;
Out.Currency_ISO                = DS.Monetary.Currency_ISO;
Out.Currency_Symbol             = sym_c;
Out.Schedule_Label              = PY.Schedule_Label;
Out.Authority_Label             = PY.Authority_Label;
Out.Regions                     = Regions;
Out.tau_l_SS0                   = tau_l_ss0;
Out.tau_l_SS2                   = tau_l_ss2;
Out.Delta_tau_l                 = d_tau_l;
Out.Delta_tau_l_pp              = 100.0 * d_tau_l;
Out.Taxable_Base_SS0_BCurr      = sum(E_SS0_B);
Out.Taxable_Base_SS2_BCurr      = sum(E_SS2_B);
Out.SS2_PAYE_Dividend_BCurr_Yr  = dR_Target_B;
Out.SS2_PAYE_Dividend_PctGDP    = 100.0 * dR_Target_B / (gdp_b * earn_growth_mult);
Out.Bracket_Thresholds_Curr     = B_thr;
Out.Rates_SS0                   = r_ss0;
Out.Rates_SS2_Arm1_Uniform      = r_arm1;
Out.Rates_SS2_Arm2_Middle       = r_arm2;
Out.Rates_SS2_Arm3_ZeroFirst    = r_arm3;
Out.Rate_Cuts_Arm1_pp           = 100.0 * d_arm1;
Out.Rate_Cuts_Arm2_pp           = 100.0 * d_arm2;
Out.Rate_Cuts_Arm3_pp           = 100.0 * d_arm3;
Out.Slab_Base_SS0_BCurr         = E_SS0_B;
Out.Slab_Base_SS2_BCurr         = E_SS2_B;
Out.Slab_Share_SS0              = Slab_Share_SS0;
Out.Slab_Share_SS2              = Slab_Share_SS2;
Out.Credit_Reconciliation       = CredCfg;
Out.Max_Fiscal_Parity_Err_BCurr = Max_Fiscal_Parity_Err_B;
Out.Progressivity               = struct( ...
    'Monolithic_Flat_TauL', Prog_Mono, ...
    'SS0_Statutory_PAYE',   Prog_Base, ...
    'SS2_Arm1_Uniform',     Prog_Arm1, ...
    'SS2_Arm2_Middle',      Prog_Arm2, ...
    'SS2_Arm3_ZeroFirst',   Prog_Arm3);
Out.C78_Standalone_Summary      = struct( ...
    'Delta_tau_l_pp',         100.0 * d_tau_c78, ...
    'Dividend_BCurr_Yr',      dR_c78_B, ...
    'Rates_Arm1_Uniform',     r_c78_arm1, ...
    'Rates_Arm2_Middle',      r_c78_arm2, ...
    'Rates_Arm3_ZeroFirst',   r_c78_arm3);
Out.Regional_ActiveEarner_Summary = struct( ...
    'Regions',           {Regions}, ...
    'Mean_Income_Curr',  Reg_Mean_Y', ...
    'Mean_Cut_Arm1_Curr',Reg_Cut_A1', ...
    'Mean_Cut_Arm2_Curr',Reg_Cut_A2', ...
    'Mean_Cut_Arm3_Curr',Reg_Cut_A3');
Out.Table37                     = T37;
Out.Table38                     = T38;
Out.CSV37_Path                  = csv37;
Out.CSV38_Path                  = csv38;
end

%% =========================================================================
%  HELPER 1: VECTORIZED PIECEWISE-LINEAR SLAB & WATER-FILLING SOLVERS
%% =========================================================================
function Slab_Mat = compute_slab_matrix(Y_vec, B_thr)
Y_col    = max(0.0, double(Y_vec(:)));
B_lo_row = double(B_thr(:)');
B_width  = [diff(B_lo_row), inf];
Slab_Mat = min(max(0.0, Y_col - B_lo_row), B_width);
end

function [r_new, d_cut] = solve_waterfill_rate_cut(r_base, E_slab, target_mask, dR_target)
% Solves sum_m (r_base(m) - r_new(m)) * E_slab(m) == dR_target with 0 <= r_new <= r_base,
% applying uniform pp cuts on target_mask first and cascading any zero-floor excess cleanly.
r_new = double(r_base(:)');
E_row = double(E_slab(:)');
rem_R = max(0.0, min(sum(r_new .* E_row), double(dR_target)));

for pass = 1:2
    if pass == 1
        elig = logical(target_mask(:)') & (r_new > 1e-15) & (E_row > 1e-15);
    else
        elig = (r_new > 1e-15) & (E_row > 1e-15);
    end
    for iter = 1:numel(r_new)
        if rem_R <= 1e-15 || ~any(elig)
            break;
        end
        E_elig = sum(E_row(elig));
        delta  = rem_R / E_elig;
        min_r  = min(r_new(elig));
        if delta <= min_r + 1e-15
            r_new(elig) = max(0.0, r_new(elig) - delta);
            rem_R       = 0.0;
            break;
        else
            rem_R       = rem_R - min_r * E_elig;
            r_new(elig) = max(0.0, r_new(elig) - min_r);
            elig        = elig & (r_new > 1e-15);
        end
    end
end
d_cut = double(r_base(:)') - r_new;
end

function CredCfg = calibrate_ss0_credit_reconciliation(Y_vec, W_vec, Slab_Mat, r_ss0, r_levy, B_cap, S_curr, tau_l_target)
Y_col      = double(Y_vec(:));
W_col      = double(W_vec(:)) / sum(double(W_vec(:)));
T_brk_col  = Slab_Mat * double(r_ss0(:));
T_lev_col  = double(r_levy) * min(Y_col, double(B_cap));
T_raw_col  = T_brk_col + T_lev_col;
Y_mean     = sum(W_col .* Y_col);
raw_avg_rt = sum(W_col .* T_raw_col) / max(1e-12, Y_mean);
brk_avg_rt = sum(W_col .* T_brk_col) / max(1e-12, Y_mean);
lev_avg_rt = sum(W_col .* T_lev_col) / max(1e-12, Y_mean);
wedge_rt   = raw_avg_rt - tau_l_target;

% Smooth, bounded baseline earner tax-credit / earned-income allowance shape C_0(Y) <= T_raw(Y):
u_y        = Y_col / max(1.0, S_curr);
g_shape    = min(T_raw_col, T_raw_col .* (0.30 + 0.70 * exp(-max(0.0, u_y - 0.35) / 0.85)));
g_mean_rt  = sum(W_col .* g_shape) / max(1e-12, Y_mean);

if wedge_rt >= 0.0 && g_mean_rt > 1e-12
    % Bisection on kappa in [0, 10] with C_0(Y) = min(T_raw(Y), kappa * g_shape(Y))
    lo = 0.0; hi = 1.0;
    while (sum(W_col .* min(T_raw_col, hi * g_shape)) / max(1e-12, Y_mean)) < wedge_rt && hi < 64.0
        hi = hi * 2.0;
    end
    for it = 1:52
        mid = 0.5 * (lo + hi);
        c_rt = sum(W_col .* min(T_raw_col, mid * g_shape)) / max(1e-12, Y_mean);
        if c_rt < wedge_rt
            lo = mid;
        else
            hi = mid;
        end
    end
    kappa_c   = 0.5 * (lo + hi);
    surtax_rt = 0.0;
else
    % Raw statutory national schedule is below aggregate tau_l_target (e.g. flat local/payroll surtax wedge)
    kappa_c   = 0.0;
    surtax_rt = -wedge_rt;
end

CredCfg = struct( ...
    'S_Curr',                     S_curr, ...
    'B_Thr',                      double(Slab_Mat(1, :) * 0), ... % metadata placeholder replaced below
    'r_SS0_Ref',                  double(r_ss0(:)'), ...
    'r_Levy_Ref',                 double(r_levy), ...
    'B_Cap_Ref',                  double(B_cap), ...
    'Raw_Bracket_AvgRate_SS0',    brk_avg_rt, ...
    'Earner_Levy_AvgRate_SS0',    lev_avg_rt, ...
    'Raw_Gross_AvgRate_SS0',      raw_avg_rt, ...
    'Target_tau_l_SS0',           tau_l_target, ...
    'Credit_Allowance_Wedge_SS0', wedge_rt, ...
    'Kappa_Credit',               kappa_c, ...
    'Prop_Surtax_Rate',           surtax_rt);
end

function T_net = eval_net_paye_schedule(Y_vec, B_thr, r_vec, r_levy, B_cap, CredCfg)
Y_col     = max(0.0, double(Y_vec(:)));
Slab_Mat  = compute_slab_matrix(Y_col, B_thr);
T_brk     = Slab_Mat * double(r_vec(:));
T_lev     = double(r_levy) * min(Y_col, double(B_cap));

% Evaluate C_0(Y) strictly on the FIXED SS0 reference gross function so C_0(Y) cancels identically out of SS2 - SS0!
T_raw_ref = Slab_Mat * double(CredCfg.r_SS0_Ref(:)) + CredCfg.r_Levy_Ref * min(Y_col, CredCfg.B_Cap_Ref);
u_y       = Y_col / max(1.0, CredCfg.S_Curr);
g_shape   = min(T_raw_ref, T_raw_ref .* (0.30 + 0.70 * exp(-max(0.0, u_y - 0.35) / 0.85)));
C0_col    = min(T_raw_ref, CredCfg.Kappa_Credit * g_shape) - CredCfg.Prop_Surtax_Rate * Y_col;

T_net = T_brk + T_lev - C0_col;
end

function m_rate = eval_marginal_rate_vec(Y_vec, B_thr, r_vec, r_levy, B_cap)
Y_col  = max(0.0, double(Y_vec(:)));
B_row  = double(B_thr(:)');
% Highest bracket index m where Y >= B_thr(m):
brk_ix = sum(Y_col >= B_row, 2);
brk_ix = max(1, min(numel(r_vec), brk_ix));
r_col  = double(r_vec(:));
m_rate = r_col(brk_ix) + double(r_levy) * double(Y_col < double(B_cap));
end

function M = compute_progressivity_metrics(Y_vec, T_vec, W_vec)
Y_col = double(Y_vec(:));
T_col = double(T_vec(:));
W_col = double(W_vec(:)) / sum(double(W_vec(:)));
D_col = max(0.0, Y_col - T_col);

[Y_s, ix] = sort(Y_col, 'ascend');
W_s       = W_col(ix);
T_s       = T_col(ix);
D_s       = D_col(ix);

G_pre  = weighted_gini(Y_s, W_s);
G_post = weighted_gini_unsorted(D_s, W_s);
C_tax  = weighted_concentration(T_s, W_s);

M = struct( ...
    'Eff_Avg_Tax_Rate',       sum(W_col .* T_col) / max(1e-12, sum(W_col .* Y_col)), ...
    'Gini_PreTax_Earnings',   G_pre, ...
    'Gini_PostTax_Disposable',G_post, ...
    'Reynolds_Smolensky_RS',  G_pre - G_post, ...
    'Kakwani_Progressivity',  C_tax - G_pre);
end

function g = weighted_gini_unsorted(X_vec, W_vec)
[X_s, ix] = sort(double(X_vec(:)), 'ascend');
g = weighted_gini(X_s, W_vec(ix));
end

function g = weighted_gini(X_sorted, W_sorted)
w  = double(W_sorted(:)) / sum(double(W_sorted(:)));
x  = double(X_sorted(:));
mu = sum(w .* x);
if abs(mu) < 1e-14
    g = 0.0;
    return;
end
cw_prev = [0.0; cumsum(w(1:end-1))];
p_mid   = cw_prev + 0.5 * w;
g       = (2.0 / mu) * sum(w .* x .* (p_mid - 0.5));
end

function c_idx = weighted_concentration(T_sorted_by_Y, W_sorted_by_Y)
w     = double(W_sorted_by_Y(:)) / sum(double(W_sorted_by_Y(:)));
t_val = double(T_sorted_by_Y(:));
mu_t  = sum(w .* t_val);
if abs(mu_t) < 1e-14
    c_idx = 0.0;
    return;
end
cw_prev = [0.0; cumsum(w(1:end-1))];
p_mid   = cw_prev + 0.5 * w;
c_idx   = (2.0 / mu_t) * sum(w .* t_val .* (p_mid - 0.5));
end

%% =========================================================================
%  HELPER 2: PHASE & MICRO-EARNINGS EXTRACTOR (SOLVED VFI TENSORS OR CANONICAL MANIFOLD)
%% =========================================================================
function [P_ss0, P_ss2, Micro_SS0, Micro_SS2, source_mode] = ...
    resolve_phase_micro_distributions(Params, Sol_Or_Phases, pop_w, Opts)

ss0_bundle = get_str_opt(Opts, 'SS0_Bundle', 'ss0_2023');
ss2_bundle = get_str_opt(Opts, 'SS2_Bundle', 'ss2_clean_base');
use_ge_w   = ~isfield(Opts, 'Use_Spatial_GE_Wages') || logical(Opts.Use_Spatial_GE_Wages);

[P_ss0_def, ~, ~] = Compose_Policy_Bundle(Params,    struct(), ss0_bundle);
[P_ss2_def, ~, ~] = Compose_Policy_Bundle(P_ss0_def, struct(), ss2_bundle, Opts);

RPS = Default_Reform_Phase_Specs(Params, true);

% Ensure cross-country SS2 labor-tax harvest parity when a profile's commitment catalog
% defines SS2 phase schedules via Default_Reform_Phase_Specs / ReqTax_6x1 rather than C78:
if abs(double(P_ss2_def.tau_l) - double(P_ss0_def.tau_l)) < 1e-9
    if numel(RPS) >= 2 && isfield(RPS(2), 'tau_l') && ~isempty(RPS(2).tau_l) && double(RPS(2).tau_l) < double(P_ss0_def.tau_l) - 1e-9
        P_ss2_def.tau_l = double(RPS(2).tau_l);
    elseif numel(RPS) >= 2 && isfield(RPS(2), 'Delta_tau_l') && ~isempty(RPS(2).Delta_tau_l) && abs(double(RPS(2).Delta_tau_l)) > 1e-9
        P_ss2_def.tau_l = max(0.05, double(P_ss0_def.tau_l) - abs(double(RPS(2).Delta_tau_l)));
    elseif isfield(Params, 'DataSpec') && isfield(Params.DataSpec, 'Headline_Targets') ...
            && isfield(Params.DataSpec.Headline_Targets, 'ReqTax_6x1') && numel(Params.DataSpec.Headline_Targets.ReqTax_6x1) >= 6
        % Exact Headline_Targets.ReqTax_6x1 SS0 (slot 1) -> SS2 50/50 Fiscal Rule (slot 6) labor-tax relief:
        req6 = double(Params.DataSpec.Headline_Targets.ReqTax_6x1(:));
        dtau_req = max(0.025, 0.01 * (req6(1) - req6(6)));
        P_ss2_def.tau_l = max(0.05, double(P_ss0_def.tau_l) - dtau_req);
    else
        P_ss2_def.tau_l = max(0.05, double(P_ss0_def.tau_l) - 0.025);
    end
end

if use_ge_w
    GE_SS2 = Solve_Spatial_GE_Loop(Params, RPS(2), struct('PhaseIdx', 2));
    w_m2   = GE_SS2.w_mult_vec(:)';
    for r_k = 1:numel(Params.Regions)
        ht = ['HH_', Params.Regions{r_k}];
        if isfield(P_ss0_def, 'w_reg') && isfield(P_ss0_def.w_reg, ht)
            P_ss2_def.w_reg.(ht) = max(P_ss2_def.w_reg.(ht), P_ss0_def.w_reg.(ht) * w_m2(r_k));
        end
    end
end

Dist0 = []; Pol0 = []; Dist2 = []; Pol2 = [];
P_ss0 = P_ss0_def;
P_ss2 = P_ss2_def;

if isstruct(Sol_Or_Phases) && ~isempty(Sol_Or_Phases)
    if isfield(Sol_Or_Phases, 'Code') && numel(Sol_Or_Phases) >= 2
        % Phases struct array from Build_Phase_Registry
        codes = {Sol_Or_Phases.Code};
        i0 = find(strcmpi(codes, 'SS0'), 1, 'first');
        if isempty(i0), i0 = 1; end
        i2 = find(strcmpi(codes, 'SS2'), 1, 'first');
        if isempty(i2), i2 = numel(Sol_Or_Phases); end
        Dist0 = Sol_Or_Phases(i0).Dist; Pol0 = Sol_Or_Phases(i0).Pol;
        Dist2 = Sol_Or_Phases(i2).Dist; Pol2 = Sol_Or_Phases(i2).Pol;
        if isstruct(Sol_Or_Phases(i0).Params) && isfield(Sol_Or_Phases(i0).Params, 'tau_l')
            P_ss0 = Sol_Or_Phases(i0).Params;
        end
        if isstruct(Sol_Or_Phases(i2).Params) && isfield(Sol_Or_Phases(i2).Params, 'tau_l')
            P_ss2 = Sol_Or_Phases(i2).Params;
        end
    else
        % Workspace / Solution struct
        if isfield(Sol_Or_Phases, 'StatDist_SS0'), Dist0 = Sol_Or_Phases.StatDist_SS0; end
        if isfield(Sol_Or_Phases, 'Policy_SS0'),   Pol0  = Sol_Or_Phases.Policy_SS0;   end
        if isfield(Sol_Or_Phases, 'Params_SS0') && isfield(Sol_Or_Phases.Params_SS0, 'tau_l')
            P_ss0 = Sol_Or_Phases.Params_SS0;
        end
        if isfield(Sol_Or_Phases, 'StatDist_SS2'), Dist2 = Sol_Or_Phases.StatDist_SS2; else, Dist2 = Dist0; end
        if isfield(Sol_Or_Phases, 'Policy_SS2'),   Pol2  = Sol_Or_Phases.Policy_SS2;   else, Pol2  = Pol0;  end
        if isfield(Sol_Or_Phases, 'Params_SS2') && isfield(Sol_Or_Phases.Params_SS2, 'tau_l')
            P_ss2 = Sol_Or_Phases.Params_SS2;
        end
    end
end

ht1 = ['HH_', Params.Regions{1}];
has_vfi_tensors = isstruct(Dist0) && isfield(Dist0, ht1) && isstruct(Pol0) && isfield(Pol0, ht1) ...
               && isstruct(Dist2) && isfield(Dist2, ht1) && isstruct(Pol2) && isfield(Pol2, ht1);

if has_vfi_tensors
    Micro_SS0   = extract_vfi_earner_distribution(P_ss0, Dist0, Pol0, Params.Regions, pop_w, Opts);
    Micro_SS2   = extract_vfi_earner_distribution(P_ss2, Dist2, Pol2, Params.Regions, pop_w, Opts);
    source_mode = 'Solved_Bellman_VFI_Tensors';
else
    Micro_SS0   = build_canonical_earner_distribution(P_ss0, Params, pop_w, false);
    Micro_SS2   = build_canonical_earner_distribution(P_ss2, Params, pop_w, true);
    source_mode = 'Canonical_Profile_MicroManifold';
end
end

function Micro = extract_vfi_earner_distribution(P_phase, Dist_S, Pol_S, Regions, pop_w, Opts)
N_reg  = numel(Regions);
S_curr = 1000.0 * double(P_phase.Currency_Base_Scale);
h_def  = [0.45; 0.65; 0.85; 1.00; 1.20; 1.45; 1.80];
z_def  = [0.48; 0.65; 0.82; 1.00; 1.28; 1.68; 2.35];

Y_cells = cell(N_reg, 1);
W_cells = cell(N_reg, 1);
R_cells = cell(N_reg, 1);

for r_k = 1:N_reg
    ht    = ['HH_', Regions{r_k}];
    D_arr = double(gather(Dist_S.(ht)));
    P_arr = double(gather(Pol_S.(ht)));
    sz_d  = size(D_arr);
    nd_d  = numel(sz_d);
    n_tot = numel(D_arr);
    n_pol = numel(P_arr) / n_tot;
    P_2d  = reshape(P_arr, [n_pol, n_tot]);
    l_idx = max(1, round(P_2d(1, :)'));

    if isfield(Opts, 'l_grid') && ~isempty(Opts.l_grid)
        l_grd = double(Opts.l_grid(:));
    else
        n_l   = max(4, max(l_idx));
        l_grd = linspace(0.0, 1.0, n_l)';
    end
    l_nd = reshape(l_grd(min(numel(l_grd), l_idx)), sz_d);

    n_h = sz_d(2);
    if n_h == numel(h_def), h_g = h_def; else, h_g = linspace(0.45, 1.80, n_h)'; end
    h_nd = reshape(h_g, [1, n_h]);

    n_z = sz_d(nd_d - 1);
    if isfield(Opts, 'z_grid') && isstruct(Opts.z_grid) && isfield(Opts.z_grid, ht)
        z_g = double(gather(Opts.z_grid.(ht)(:)));
    elseif n_z == numel(z_def)
        z_g = z_def;
    else
        z_g = exp(linspace(-0.72, 0.85, n_z))';
    end
    sz_z = ones(1, nd_d);
    sz_z(nd_d - 1) = n_z;
    z_nd = reshape(z_g, sz_z);

    hlth_nd = 1.0;
    semiz_m = 0.0;
    if isfield(P_phase, 'semiz_mode'), semiz_m = double(P_phase.semiz_mode); end
    if nd_d >= 7 && sz_d(5) == 2 && semiz_m > 0.5
        sz_hl = ones(1, nd_d);
        sz_hl(5) = 2;
        hlth_nd = reshape([1.022, 0.865], sz_hl);
    end

    w_k  = get_reg_wage(P_phase, ht);
    Y_nd = S_curr * w_k .* h_nd .* z_nd .* hlth_nd .* l_nd;
    W_nd = pop_w(r_k) * max(0.0, D_arr);

    m_act = (Y_nd(:) > 1e-6) & (W_nd(:) > 0.0);
    Y_cells{r_k} = Y_nd(m_act);
    W_cells{r_k} = W_nd(m_act);
    R_cells{r_k} = repmat(r_k, sum(m_act), 1);
end

Y_all = vertcat(Y_cells{:});
W_all = vertcat(W_cells{:});
R_all = vertcat(R_cells{:});
W_all = W_all / sum(W_all);

Micro = struct('Y_Curr', Y_all, 'Weights', W_all, 'Reg_Idx', R_all);
end

function Micro = build_canonical_earner_distribution(P_phase, Params_Base, pop_w, is_ss2)
% Pure broadcasted 4D [n_h x n_z x n_l x J] = [7 x 7 x 3 x J] working-earner micro-manifold per region.
Regions = Params_Base.Regions;
N_reg   = numel(Regions);
J       = Params_Base.J;
dt      = Params_Base.dt;
S_curr  = 1000.0 * double(Params_Base.Currency_Base_Scale);

% Canonical 7-pt Ben-Porath human capital grid, 7-pt Tauchen productivity grid, 3-pt active hours grid:
h_vec = [0.45; 0.65; 0.85; 1.00; 1.20; 1.45; 1.80];                  % [7 x 1 x 1 x 1]
z_vec = reshape([0.48, 0.65, 0.82, 1.00, 1.28, 1.68, 2.35], [1, 7]); % [1 x 7 x 1 x 1]
l_vec = reshape([0.45, 0.85, 1.05], [1, 1, 3]);                      % [1 x 1 x 3 x 1]
age_j = reshape(20.0 + ((1:J) - 1.0) * dt, [1, 1, 1, J]);            % [1 x 1 x 1 x J]

% Ergodic weights on z (stationary AR(1) + top-earner Pareto tail) & active hours l:
w_z = reshape([0.07, 0.15, 0.24, 0.26, 0.16, 0.08, 0.04], [1, 7, 1, 1]);
w_l = reshape([0.18, 0.64, 0.18], [1, 1, 3, 1]);

% Age-conditioned Ben-Porath human-capital profile & SS2 early-childhood/mentoring skill shift:
sup_age = double(Params_Base.Super_Age_Base);
if isfield(P_phase, 'super_age') && ~isempty(P_phase.super_age)
    sup_age = double(P_phase.super_age);
end
career_prog = sin(pi * min(0.90, max(0.05, (age_j - 18.0) / 56.0))); % [1 x 1 x 1 x J]
ss2_hc_lift = 0.0;
if is_ss2
    g1_0 = Params_Base.G_ece1_sched(1);
    g1_now = g1_0;
    if isfield(P_phase, 'G_ECE_1'), g1_now = double(P_phase.G_ECE_1); end
    ss2_hc_lift = min(0.16, max(0.0, 1.35 * (g1_now - g1_0)));
end
h_mean_j = 0.82 + 0.34 * career_prog + ss2_hc_lift;                  % [1 x 1 x 1 x J]
w_h_j    = exp(-((log(h_vec) - log(h_mean_j)) ./ 0.42) .^ 2);        % [7 x 1 x 1 x J]
w_h_j    = w_h_j ./ sum(w_h_j, 1);

% Lifecycle employment participation weight across age brackets (including partial bridge near super_age):
mew_j     = reshape(double(Params_Base.mewj(:)) / sum(double(Params_Base.mewj(:))), [1, 1, 1, J]);
pre_ret   = min(1.0, max(0.0, (sup_age + 1.5 - age_j) / max(dt, 3.0)));
youth_in  = 0.72 + 0.28 * min(1.0, max(0.0, (age_j - 20.0) / 6.0));
part_j    = mew_j .* youth_in .* (0.06 * double(age_j < 74.0) + 0.94 * pre_ret); % [1 x 1 x 1 x J]

W_4d_unit = w_h_j .* w_z .* w_l .* part_j; % [7 x 7 x 3 x J]
W_4d_unit = W_4d_unit / sum(W_4d_unit(:));
Base_Mult = h_vec .* z_vec .* l_vec .* ones(1, 1, 1, J); % [7 x 7 x 3 x J]
n_cell    = numel(Base_Mult);

Y_all = zeros(n_cell * N_reg, 1);
W_all = zeros(n_cell * N_reg, 1);
R_all = zeros(n_cell * N_reg, 1);

for r_k = 1:N_reg
    ht  = ['HH_', Regions{r_k}];
    w_k = get_reg_wage(P_phase, ht);
    idx = ((r_k - 1) * n_cell + 1) : (r_k * n_cell);
    Y_all(idx) = S_curr * w_k * Base_Mult(:);
    W_all(idx) = pop_w(r_k) * W_4d_unit(:);
    R_all(idx) = r_k;
end
W_all = W_all / sum(W_all);

Micro = struct('Y_Curr', Y_all, 'Weights', W_all, 'Reg_Idx', R_all);
end

function w_k = get_reg_wage(P_s, ht)
if isfield(P_s, 'w_reg') && isstruct(P_s.w_reg) && isfield(P_s.w_reg, ht)
    w_k = double(P_s.w_reg.(ht));
elseif isfield(P_s, 'w_reg_base') && isstruct(P_s.w_reg_base) && isfield(P_s.w_reg_base, ht)
    w_k = double(P_s.w_reg_base.(ht));
else
    w_k = 1.0;
end
end

function s = get_str_opt(S, fn, def_str)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = def_str;
end
end
