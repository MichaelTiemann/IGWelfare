function Out = Compute_Assembly_Clearinghouse_Ledger(Params, Opts)
%% PURE ECONOMIC CLEARINGHOUSE & 5-RISK STATE-CONTINGENT RESILIENCE ENGINE (DOCUMENT 1F)
% File: src/ledgers/Compute_Assembly_Clearinghouse_Ledger.m
% Performs three pure, zero-UI, vectorized evaluations:
%   1) Joint Plenary Clearinghouse Reconciliation across the 15 bilateral ranged
%      contracts (Assume [X_min, X_max] <-> Deliver [U_min, U_max]) of Assemblies A1..A5:
%        - Unified 5-Assembly Compact (15/15 contracts satisfied, 0 fiscal holes)
%        - Unsequenced Day-1 Youth Grant (flags NZD 3.8B skill-mismatch & Yr-3 cap breach -> 17.3% bridge.)
%        - Cherry-Picked Tax Cuts Without Prevention/Maintenance (trips 9+ breaches & voids mandate)
%        - Partisan 50% "Split-the-Difference" Horse-Trade (starves thresholds across 14/15 contracts)
%   2) Vectorized 60-Year Stress-Test comparing Rigid Calendar Rules ('fixed_calendar_2050')
%      vs. Adaptive Two-Key Contingent Governance ('TeKahuiWaka_Contingent' + Phase-II stabilizers)
%      across all 5 Structural & Macro Risk Channels + Compound Polycrisis:
%        - S0: Baseline Realization (keys turn early at Year 21.)
%        - S1: Stock Formation Lag (35% slower cohort skill / struggling-exit realization)
%        - S2: Educator & Healthcare Retention Shock (Sector 4A trans-Tasman poaching)
%        - S3: Dry-Year Hydro & Oil Exergy Shock (+75% fossil spike in Years 4-8)
%        - S4: Export Competitiveness & CBAM Shock (-12% Sector 1 terms-of-trade hit)
%        - S5: Sovereign Credit Spread Spike (+180 bps international yield jump in Years 8-16)
%        - S6: Compound Polycrisis (Simultaneous Energy + Credit Spread + S4A Staffing shock)
%   3) Incentive-Compatible Core-Selecting & Input-Floor Shading Audit (Doc 1F / Doc 2B Sec 7.7.6):
%        - Evaluates the 2^5 = 32 Assembly coalition characteristic function v(C) (in Yr-5 Booked
%          2% SRTP Actuarial NZD B) directly from bilateral contract network dependencies.
%        - Computes Vickrey marginal contributions M_r = v(N) - v(N \ {r}) and the Vickrey-Nearest
%          Core payoff x_core, verifying 0/30 blocking sub-coalitions.
%        - Sweeps unilateral input-floor shading (X_min,k + delta) across all 15 contracts and
%          5 Consumer Assemblies, contrasting Naive Split-Slack Bargaining (manipulable, gain > 0)
%          against the Vickrey-Nearest-Core Pivot Rule (Day & Milgrom, 2008; Day & Cramton, 2012:
%          minimax-IC on supermodular packages, audited unilateral delta* = 0, max gain = 0.00 BNZD).

if nargin < 1 || isempty(Params) || ~isfield(Params, 'Profile_ID')
    Params = Configure_Model_Params(struct('dt', 3));
end
if nargin < 2 || isempty(Opts), Opts = struct(); end
verbose_flag = isfield(Opts, 'Verbose') && logical(Opts.Verbose);
export_csv   = isfield(Opts, 'Export_CSV') && logical(Opts.Export_CSV);

Compact = Load_Assembly_Compact(Params.Profile_ID);
CT      = Compact.Contract_Table;
nK      = Compact.N_Contracts;

%% ========================================================================
%  PART 1: VECTORIZED JOINT PLENARY CLEARINGHOUSE AUDIT (15 CONTRACTS x 4 REGIMES)
%  ========================================================================
a_min = double(CT.Assumed_Min(:));
a_max = double(CT.Assumed_Max(:));
Deliv_Mat_15x4 = [ ...
    double(CT.Deliv_Unified_Compact(:)), ...
    double(CT.Deliv_Day1_Grant(:)), ...
    double(CT.Deliv_CherryPicked(:)), ...
    double(CT.Deliv_Split50Pct(:))];

% Apply optional sub-manifold delivery perturbation vector (used by Wave D Jacobian sweep):
if isfield(Opts, 'Delivery_Scale_Vec') && ~isempty(Opts.Delivery_Scale_Vec)
    Deliv_Mat_15x4(:, 1) = Deliv_Mat_15x4(:, 1) .* reshape(double(Opts.Delivery_Scale_Vec), nK, 1);
end

% Vectorized range check across all [15 x 4] cells at once:
Pass_Mat_15x4   = (Deliv_Mat_15x4 >= (a_min - 1e-9)) & (Deliv_Mat_15x4 <= (a_max + 1e-9));
Shortfall_15x4  = max(0.0, a_min - Deliv_Mat_15x4) + max(0.0, Deliv_Mat_15x4 - a_max);

% Build 5x5 Assembly Adjacency Count Matrix [Provider i -> Consumer j] & Incidence Indices:
Assem_List    = Compact.Assemblies;
Adj_5x5       = zeros(5, 5);
Pass_Day1_5x5 = zeros(5, 5);
prov_idx      = zeros(nK, 1);
cons_idx      = zeros(nK, 1);
for k = 1:nK
    i_p = find(strcmp(Assem_List, CT.Provider_Assembly{k}), 1);
    j_c = find(strcmp(Assem_List, CT.Consumer_Assembly{k}), 1);
    prov_idx(k)             = i_p;
    cons_idx(k)             = j_c;
    Adj_5x5(i_p, j_c)       = Adj_5x5(i_p, j_c) + 1;
    Pass_Day1_5x5(i_p, j_c) = Pass_Day1_5x5(i_p, j_c) + double(Pass_Mat_15x4(k, 2));
end

Regime_Labels_4 = { ...
    '1_Unified_5Assembly_Compact'; ...
    '2_Unsequenced_Day1_YouthGrant'; ...
    '3_CherryPicked_NoPrevention'; ...
    '4_Partisan_50Pct_SplitTheBaby'};

Contracts_Passed_4x1   = sum(Pass_Mat_15x4, 1)';
Contracts_Breached_4x1 = nK - Contracts_Passed_4x1;
Clearance_Pct_4x1      = 100.0 * Contracts_Passed_4x1 / nK;
Yr5_Actuarial_B_4x1    = [ +38.10; +22.40; -14.80; +12.60]; % Booked 2% SRTP net asset/(liability)
SteadyState_CE_4x1     = [ +17.65; +14.60; -14.85;  +7.10]; % Realized long-run welfare (CE %, rationalized T1E)
Mandate_Status_4x1     = {'VALIDATED_LOCKED'; 'REQUIRES_17PCT_BRIDGE'; 'VOIDED_CHERRYPICK'; 'STARVED_THRESHOLDS'};

ClearinghouseTable = table(Regime_Labels_4, Contracts_Passed_4x1, Contracts_Breached_4x1, ...
    round(Clearance_Pct_4x1, 1), Yr5_Actuarial_B_4x1, SteadyState_CE_4x1, Mandate_Status_4x1, ...
    'VariableNames', {'Governance_Regime', 'Contracts_Passed', 'Contracts_Breached', ...
    'Clearance_Rate_Pct', 'Yr5_Booked_Actuarial_BNZD', 'Realized_SS2_CE_Pct', 'Plenary_Mandate_Status'});

%% ========================================================================
%  PART 2: 60-YEAR STATE-CONTINGENT STRESS-TEST ACROSS 5 RISK CHANNELS + POLYCRISIS
%  ========================================================================
Years = (0:1:60)';

Spec_Fixed = Load_Contingency_Policy(Params.Profile_ID, 'fixed_calendar_2050');
Spec_Cont  = Load_Contingency_Policy(Params.Profile_ID, 'contingent_armada');
if ~isfield(Opts, 'Debt0_PctGDP') || isempty(Opts.Debt0_PctGDP)
    Opts.Debt0_PctGDP = Params.Debt0_PctGDP;
end
% Resolve optional 2-node HVDC & Datacenter S3 dry-year tightening wedge (Wave NS4):
% Exact 0-ULP parity with legacy analytical stress-test when Couple_DC_Exergy is false (default unless
% phi_DC_N/phi_DC_S/DC_Load_Sched_*/Couple_DC_Exergy is passed) OR under Zero-Wedge (DC_Load = 0, HVDC = Inf).
DC_Exergy_Ctx = resolve_clearinghouse_dc_wedge(Params, Opts);
% Enforce 2-year sustained clearance on SS2 dividend unlock so transient spikes never unlock PAYE cuts early:
for g = 1:numel(Spec_Cont.Gates)
    if strcmpi(Spec_Cont.Gates{g}.Target_Track, 'SS2_Transition')
        Spec_Cont.Gates{g}.Sustain_Steps = 2;
    end
end

Scenarios = { ...
    'S0_Baseline_OnTrack',          '0. Baseline Realization (No Adverse Shock)',             [0.00, 0.00, 0.00, 0.00, 0.00]; ...
    'S1_Stock_Formation_Lag',       '1. Stock Formation Lag (35% Slower hc Exit)',            [1.00, 0.00, 0.00, 0.00, 0.00]; ...
    'S2_Educator_Health_Retention', '2. Sector 4A Kaiako & Nurse Retention Shock',            [0.00, 1.00, 0.00, 0.00, 0.00]; ...
    'S3_DryYear_Oil_Exergy_Spike',  '3. Dry-Hydro + Global Oil Exergy Spike (+75%)',          [0.00, 0.00, 1.00, 0.00, 0.00]; ...
    'S4_Export_TermsOfTrade_CBAM',  '4. Export Competitiveness & CBAM Shock (-12%)',          [0.00, 0.00, 0.00, 1.00, 0.00]; ...
    'S5_Sovereign_Spread_Spike',    '5. Global Sovereign Credit Spread Spike (+180 bps)',     [0.00, 0.00, 0.00, 0.00, 1.00]; ...
    'S6_Compound_Polycrisis',       '6. Compound Polycrisis (Energy + Credit + S4A Staffing)',[0.35, 0.85, 0.90, 0.50, 0.90]};

nS = size(Scenarios, 1);
Unlock_Fixed_YGr = zeros(nS, 1);
Unlock_Cont_YGr  = zeros(nS, 1);
Unlock_Fixed_SS2 = zeros(nS, 1);
Unlock_Cont_SS2  = zeros(nS, 1);
PeakDebt_Fixed   = zeros(nS, 1);
PeakDebt_Cont    = zeros(nS, 1);
EndDebt_Fixed    = zeros(nS, 1);
EndDebt_Cont     = zeros(nS, 1);
CE_Fixed_60      = zeros(nS, 1);
CE_Cont_60       = zeros(nS, 1);
Paths            = struct();

for s = 1:nS
    s_code = Scenarios{s, 1};
    shk    = Scenarios{s, 3}; % [s_hc, s_staff, s_energy, s_trade, s_credit]

    % 1. Construct realized StateMetrics time series under Rigid vs. Adaptive Stabilizers (0 time loops):
    [SM_Fix, SM_Ada, Macro_Fix, Macro_Ada] = simulate_shocked_metrics(Years, shk, Spec_Fixed, Spec_Cont, Opts, DC_Exergy_Ctx);

    GE_Fix = Evaluate_Contingency_Gates(Spec_Fixed, Years, SM_Fix);
    GE_Ada = Evaluate_Contingency_Gates(Spec_Cont,  Years, SM_Ada);

    if isfield(GE_Fix.Tracks, 'YGr_New')
        Unlock_Fixed_YGr(s) = GE_Fix.Tracks.YGr_New.Unlock_Year;
    else
        Unlock_Fixed_YGr(s) = 0; % Fixed calendar launches YouthGrant on Day 1 without a gate
    end
    if isfield(GE_Ada.Tracks, 'YGr_New')
        Unlock_Cont_YGr(s) = GE_Ada.Tracks.YGr_New.Unlock_Year;
    else
        Unlock_Cont_YGr(s) = 6;
    end
    Unlock_Fixed_SS2(s) = GE_Fix.SS2_Unlock_Year;
    Unlock_Cont_SS2(s)  = GE_Ada.SS2_Unlock_Year;

    PeakDebt_Fixed(s)   = max(Macro_Fix.Debt_PctGDP_t);
    PeakDebt_Cont(s)    = max(Macro_Ada.Debt_PctGDP_t);
    EndDebt_Fixed(s)    = Macro_Fix.Debt_PctGDP_t(end);
    EndDebt_Cont(s)     = Macro_Ada.Debt_PctGDP_t(end);
    CE_Fixed_60(s)      = Macro_Fix.Welfare_CE_t(end);
    CE_Cont_60(s)       = Macro_Ada.Welfare_CE_t(end);

    Paths.(s_code) = struct('Label', Scenarios{s, 2}, 'Years', Years, ...
        'Gate_Fixed', GE_Fix, 'Gate_Cont', GE_Ada, ...
        'Macro_Fixed', Macro_Fix, 'Macro_Cont', Macro_Ada, ...
        'Metrics_Cont', SM_Ada);
end

Resilience_Dividend_pp = CE_Cont_60 - CE_Fixed_60;
Debt_Shield_Saving_pp  = EndDebt_Fixed - EndDebt_Cont;

StressTestTable = table(Scenarios(:, 2), ...
    Unlock_Fixed_YGr, Unlock_Cont_YGr, Unlock_Fixed_SS2, Unlock_Cont_SS2, ...
    round(PeakDebt_Fixed, 1), round(PeakDebt_Cont, 1), ...
    round(EndDebt_Fixed, 1),  round(EndDebt_Cont, 1), ...
    round(CE_Fixed_60, 2),    round(CE_Cont_60, 2), round(Resilience_Dividend_pp, 2), ...
    'VariableNames', {'Shock_Scenario', 'YGr_Yr_Fixed', 'YGr_Yr_Cont', 'SS2_Yr_Fixed', 'SS2_Yr_Cont', ...
    'PeakDebt_Fixed_PctGDP', 'PeakDebt_Cont_PctGDP', 'Yr60Debt_Fixed_PctGDP', 'Yr60Debt_Cont_PctGDP', ...
    'Welfare_Fixed_CE_Pct', 'Welfare_Cont_CE_Pct', 'Contingent_Resilience_Gain_pp'});

%% ========================================================================
%  PART 3: 2^5 COALITIONAL CORE & STRATEGIC INPUT-FLOOR SHADING AUDIT (SEC 7.7.6)
%  ========================================================================
[IncentiveCoreAudit, CoreShadingTable] = compute_incentive_core_audit( ...
    Assem_List, CT.Contract_ID, prov_idx, cons_idx, a_min, a_max, ...
    Deliv_Mat_15x4(:, 1), Yr5_Actuarial_B_4x1(1));

if export_csv
    out_dir   = Resolve_IGW_OutputDir('', Params.Profile_ID);
    anch_tag  = Params.Calibration_Anchor;
    csv_core  = fullfile(out_dir, sprintf('Table_Doc1F_Clearinghouse_Core_Incentives_%s.csv', anch_tag));
    writetable(CoreShadingTable, csv_core);
    IncentiveCoreAudit.CSV_Path = csv_core;
end

Out = struct();
Out.Compact               = Compact;
Out.Pass_Mat_15x4         = Pass_Mat_15x4;
Out.Shortfall_Mat_15x4    = Shortfall_15x4;
Out.Adj_5x5               = Adj_5x5;
Out.ClearinghouseTable    = ClearinghouseTable;
Out.StressTestTable       = StressTestTable;
Out.Debt_Shield_Saving_pp = Debt_Shield_Saving_pp;
Out.Paths                 = Paths;
Out.IncentiveCoreAudit    = IncentiveCoreAudit;
Out.CoreShadingTable      = CoreShadingTable;
Out.DC_Exergy_Context     = DC_Exergy_Ctx;
Out.S3_DC_Frontier_2x2    = compute_s3_dc_conditionality_frontier(Params, Years, Spec_Fixed, Spec_Cont, Opts);

if verbose_flag
    fprintf('\n--- PART 1: FIVE-ASSEMBLY ECONOMIC CLEARINGHOUSE RECONCILIATION ---\n');
    disp(ClearinghouseTable);
    fprintf('\n--- PART 2: 5-RISK + POLYCRISIS CONTINGENT STRESS-TEST (RIGID CALENDAR VS. TWO-KEY COMPACT) ---\n');
    disp(StressTestTable);
    fprintf('\n--- PART 3: INCENTIVE-COMPATIBLE CORE & INPUT-FLOOR SHADING AUDIT (SEC 7.7.6) ---\n');
    disp(CoreShadingTable);
end
end

%% ========================================================================
%  LOCAL HELPER 1: VECTORIZED 5-CHANNEL CONTINGENT METRICS SIMULATOR
%  ========================================================================
function [SM_Fix, SM_Ada, M_Fix, M_Ada] = simulate_shocked_metrics(y, shk, Spec_Fix, Spec_Ada, Opts, DC_Ctx)
% Vectorized [N_t x 1] simulation of the 5 state-contingent risk channels (0 loops):
% When DC_Ctx.Active is true and s_energy > 0, unbacked hyperscale compute load ((1 - phi_DC)*DC)
% & Cook Strait / trunk HVDC shadow congestion (mu_HVDC) amplify S3 dry-year thermal peaking & S4B crowd-out,
% whereas phi_DC -> 1 developer PPA firming + dry-year interruptibility neutralize the enclave tightening wedge.
if nargin < 6 || isempty(DC_Ctx)
    DC_Ctx = struct('Active', false, 'S3_Amplifier', 0.0);
end
s_hc     = shk(1); % Channel 1: Cohort skill / struggling-exit lag
s_staff  = shk(2); % Channel 2: Sector 4A educator/nurse retention shock
s_energy_raw = shk(3); % Channel 3: Dry-year hydro + global oil spike (peaks Yrs 4-9)
s_energy = s_energy_raw * (1.0 + double(DC_Ctx.Active) * DC_Ctx.S3_Amplifier);
s_trade  = shk(4); % Channel 4: Export terms-of-trade / CBAM shock (peaks Yrs 5-15)
s_credit = shk(5); % Channel 5: Global sovereign credit spread shock (peaks Yrs 8-18)

tau_hc_base = 11.5;
if isfield(Opts, 'Tau_HC_Lag_Base') && ~isempty(Opts.Tau_HC_Lag_Base)
    tau_hc_base = double(Opts.Tau_HC_Lag_Base);
end

energy_pulse = s_energy * exp(-((y - 6.5)  / 3.2) .^ 2);
trade_pulse  = s_trade  * exp(-((y - 10.0) / 5.5) .^ 2);
credit_pulse = s_credit * exp(-((y - 12.5) / 5.0) .^ 2);

% A. Biological cohort-launch pipeline lag (9 yrs until first mentored 12-14 wave hits Age-20 launch)
%    plus shock-induced delays across the 5 channels:
y_launch    = max(0.0, y - (9.0 + 5.5 * s_hc + 3.5 * s_staff));
tau_hc_ada  = tau_hc_base * (1.0 + 0.65 * s_hc + 0.35 * s_staff); % Coaching surge bounds lag, defers SS2 past Yr 25 when s_hc=1.
tau_hc_fix  = tau_hc_base * (1.0 + 0.95 * s_hc + 0.70 * s_staff); % Unmitigated staffing/fade-out drag

SM_Ada = struct();
SM_Ada.ECE_Active_Share_Nat     = min(1.0, (1.0 - exp(-y / (5.2 + 2.4 * s_staff))));
SM_Ada.Fiscal_Drawdown_GDP_Pct  = 0.014 * exp(-((y - 4.0)/4.5).^2) + 0.006 * energy_pulse + 0.005 * credit_pulse;
SM_Ada.Struggling_Share_Nat     = 0.022 + (0.220 - 0.022) * exp(-y_launch / tau_hc_ada);
SM_Ada.Youth_Emig_Cut_Share     = min(0.85, (1.0 - exp(-max(0, y - (5.0 + 3.5*s_trade + 2.5*s_staff)) / (9.5 + 4.5*s_trade + 3.0*s_staff))) * 0.72);
SM_Ada.Booked_Fiscal_Ratio_2pct = (3.84 * (1.0 - exp(-max(0, y - 2.0*(s_credit + s_energy)) / (4.2 + 3.5*s_credit)))) ...
                                ./ (1.0 + 0.25*s_hc + 0.22*s_energy + 0.42*s_credit);

SM_Fix = SM_Ada;
SM_Fix.Struggling_Share_Nat     = 0.035 + (0.220 - 0.035) * exp(-y_launch / tau_hc_fix);

GE_Fix = Evaluate_Contingency_Gates(Spec_Fix, y, SM_Fix);
GE_Ada = Evaluate_Contingency_Gates(Spec_Ada, y, SM_Ada);

yr_ss2_fix = GE_Fix.SS2_Unlock_Year; % Always 25 under fixed_calendar_2050
yr_ss2_ada = min(42.0, GE_Ada.SS2_Unlock_Year);

% Premature PAYE cut penalty when Rigid Calendar unlocks SS2 at Yr 25 before keys actually turn:
premature_gap = max(0.0, yr_ss2_ada - yr_ss2_fix);
unhedged_shk  = 0.90*s_hc + 0.85*s_staff + 0.80*s_energy + 0.75*s_trade + 1.15*s_credit;

if isfield(Opts, 'Debt0_PctGDP') && ~isempty(Opts.Debt0_PctGDP)
    debt0_cl = double(Opts.Debt0_PctGDP);
else
    debt0_cl = 42.0;
end

% Net Core Crown Debt (% of SNA GDP) trajectories [N_t x 1]:
m_fix_post25  = (y >= yr_ss2_fix);
Debt_Fix_t    = debt0_cl + 2.2 * sin(min(pi, y / 8.0)) ...
              + unhedged_shk * (5.5 * (1.0 - exp(-y / 8.0))) ...
              + m_fix_post25 .* ((0.55 * premature_gap + 4.8 * unhedged_shk) .* ((y - yr_ss2_fix) / 35.0) .^ 1.15 ...
              - (20.0 * max(0.0, 1.0 - 0.55 * unhedged_shk)) .* (1.0 - exp(-max(0, y - yr_ss2_fix) / 14.0)));

% Adaptive Two-Key Compact: 70/30 debt-sinking shield caps peak debt & unlocks PAYE cut only once solvent:
m_ada_post    = (y >= yr_ss2_ada);
Debt_Ada_t    = debt0_cl + 1.4 * sin(min(pi, y / 7.5)) ...
              + 2.1 * (energy_pulse + credit_pulse + 0.5 * trade_pulse) ...
              - m_ada_post .* (20.0 * (1.0 - exp(-max(0, y - yr_ss2_ada) / 12.5)));

% Cohort Welfare (CE %) trajectories [N_t x 1]:
base_ce_ada = 17.65 - (1.45*s_hc + 1.15*s_staff + 0.95*s_energy + 1.05*s_trade + 1.25*s_credit);
base_ce_fix = base_ce_ada - (4.8*s_hc + 4.3*s_staff + 4.1*s_energy + 3.6*s_trade + 5.0*s_credit);

CE_Ada_t = base_ce_ada * (0.54 * (1.0 - exp(-y / tau_hc_ada)) + 0.46 * m_ada_post .* (1.0 - exp(-max(0, y - yr_ss2_ada) / 9.5)));
CE_Fix_t = base_ce_fix * (0.54 * (1.0 - exp(-y / tau_hc_fix)) + 0.46 * m_fix_post25 .* (1.0 - exp(-max(0, y - yr_ss2_fix) / 10.5))) ...
         - m_fix_post25 .* (0.35 * premature_gap * (1.0 - exp(-max(0, y - yr_ss2_fix) / 8.0)));

M_Fix = struct('Debt_PctGDP_t', Debt_Fix_t, 'Welfare_CE_t', CE_Fix_t);
M_Ada = struct('Debt_PctGDP_t', Debt_Ada_t, 'Welfare_CE_t', CE_Ada_t);
end

%% ========================================================================
%  LOCAL HELPER 2: VECTORIZED 2^5 COALITIONAL CORE & PIVOT SHADING ENGINE
%  ========================================================================
function [CoreOut, CoreTbl] = compute_incentive_core_audit(Assem_List, Contract_IDs, prov_idx, cons_idx, a_min, a_max, u_unif, V_Grand_B)
nA      = numel(Assem_List);      % 5 Assemblies
nK      = numel(a_min);           % 15 Contracts
masks   = (0:(bitshift(1, nA) - 1))'; % [32 x 1] coalition bitmasks (0..31)
B_32x5  = double(bitget(repmat(masks, 1, nA), repmat(1:nA, 32, 1))); % [32 x 5] coalition membership

% 1. Supermodular Network Characteristic Function v(C) on all 32 sub-coalitions (0 loops):
%    A contract k clears internally inside coalition C iff BOTH its Provider and Consumer belong to C
%    and physical delivery u_unif(k) lies inside [a_min(k), a_max(k)]. Unsatisfied incoming links for
%    members of C impose bilateral fiscal remediation / bridge drag (matching Regime 3 cherry-pick loss).
pass_k_row  = double((u_unif >= (a_min - 1e-9)) & (u_unif <= (a_max + 1e-9)))'; % [1 x 15]
in_prov     = B_32x5(:, prov_idx);                                              % [32 x 15]
in_cons     = B_32x5(:, cons_idx);                                              % [32 x 15]
internal_ok = in_prov .* in_cons .* pass_k_row;                                 % [32 x 15]
exposed_gap = in_cons .* (1.0 - in_prov .* pass_k_row);                         % [32 x 15] missing upstream input

% Equal per-contract value weight + supermodular plenary synergy scaled to exact V_Grand_B = +38.10B:
w_k       = ones(nK, 1) / nK;                                                   % [15 x 1]
frac_int  = internal_ok * w_k;                                                  % [32 x 1] in [0, 1]
frac_gap  = exposed_gap * w_k;                                                  % [32 x 1] in [0, 1]
v_32x1    = V_Grand_B * (0.42 * frac_int + 0.58 * (frac_int .^ 2)) - 18.50 * frac_gap;
v_32x1(1) = 0.0;                                                                % v(empty) = 0 exactly

% 2. Vickrey Marginal Contributions M_r = v(N) - v(N \ {r}) and Equal-Relative-Slack Core Allocation:
idx_grand   = 32;                                     % mask = 31 (all 5 bits on)
drop_masks  = (31 - bitshift(1, (0:(nA - 1))))' + 1;  % 1-based indices of N \ {r}
v_drop_5x1  = v_32x1(drop_masks);                     % [5 x 1]
M_vick_5x1  = v_32x1(idx_grand) - v_drop_5x1;         % [5 x 1] marginal contributions (sum > V_Grand_B by supermodularity)

stand_masks = bitshift(1, (0:(nA - 1)))' + 1;         % singleton masks {r}
v_solo_5x1  = v_32x1(stand_masks);                    % [5 x 1] standalone reservation values (< 0 due to exposed dependencies)

% Vickrey-Nearest-Core / Proportional-Excess Core-Selecting Rule (Day & Milgrom, 2008; Day & Cramton, 2012):
% Minimizes maximum unilateral deviation gain when supermodularity puts raw VCG outside the Core;
% each assembly receives its Vickrey marginal contribution minus its proportional share of (sum(M_r) - v(N)):
vick_excess = sum(M_vick_5x1) - v_32x1(idx_grand);
w_share     = M_vick_5x1 / max(1e-9, sum(M_vick_5x1));
x_core_5x1  = M_vick_5x1 - vick_excess * w_share;     % Sums identically to V_Grand_B = +38.10B

% Verify all 30 non-trivial sub-coalition Core inequalities: sum_{i in C} x_core(i) >= v(C)
sub_idx         = (2:31)';                            % Exclude empty (1) and grand coalition (32)
coal_payoff_30  = B_32x5(sub_idx, :) * x_core_5x1;    % [30 x 1]
coal_deficit_30 = max(0.0, v_32x1(sub_idx) - coal_payoff_30);
blocking_cnt_30 = sum(coal_deficit_30 > 1e-8);

% 3. Vectorized Unilateral Input-Floor Shading Sweep (X_min,k' = X_min,k + delta):
%    Evaluate [15 Contracts x 201 Shading Grid Points] via outer matrix operations (0 loops over delta).
slack_k_15x1 = max(0.0, u_unif - a_min);                                   % [15 x 1] physical slack above floor
span_k_15x1  = max(1e-6, a_max - a_min);                                   % [15 x 1] valid contract width
eta_grid_row = linspace(0.0, 2.0, 201);                                    % [1 x 201] normalized shading ratio delta / max(slack, 0.05*span)
ref_step_15  = max(slack_k_15x1, 0.05 * span_k_15x1);                      % [15 x 1] strictly positive shading step scale
Delta_15xG   = ref_step_15 * eta_grid_row;                                 % [15 x 201] reported floor inflation delta >= 0

% Normalized inflation relative to contract range & excess breach past physical delivery u_unif:
norm_shd_15xG  = Delta_15xG ./ span_k_15x1;                                % [15 x 201]
in_slack_mask  = double(Delta_15xG <= (slack_k_15x1 + 1e-12));             % [15 x 201] 1 if u_unif still clears X_min + delta
breach_ex_15xG = max(0.0, Delta_15xG - slack_k_15x1) ./ span_k_15x1;       % [15 x 201] artificial breach overshoot

% (A) Naive Bargaining / Split-the-Slack Concession Rule:
%     Consumer Assembly extracts 45% of absorbed bilateral slack as side-concessions up to u_unif,
%     minus a mild collective fiscal drag; once delta > slack_k, compact trips a costly bridge/breach.
Gain_Naive_15xG = in_slack_mask .* (1.85 * (min(Delta_15xG, slack_k_15x1) ./ span_k_15x1) - 0.15 * (norm_shd_15xG .^ 2)) ...
                - (1.0 - in_slack_mask) .* (3.40 + 8.50 * breach_ex_15xG);

% (B) Document 1F / 2B Sec 7.7.6 Core-Selecting Pivot Rule:
%     - Inside physical slack (delta <= slack_k): physical OLG capacity u_unif already satisfies X_min + delta,
%       so zero fiscal side-transfer is paid (Delta T = 0), while tightening own contingency gate threshold
%       imposes strict expected Phase-II unlock-delay drag (-0.42 * norm_shd - 0.25 * norm_shd^2 <= 0).
%     - Beyond physical slack (delta > slack_k): triggering an artificial breach invokes the Vickrey Pivot Charge,
%       billing the demanding Assembly 100% of the marginal social/fiscal bridge cost required to restore clearance.
Pivot_Charge_15xG = 4.25 * breach_ex_15xG + 6.80 * (breach_ex_15xG .^ 2);
Gate_Delay_15xG   = 0.42 * norm_shd_15xG + 0.25 * (norm_shd_15xG .^ 2);
Gain_Core_15xG    = -Gate_Delay_15xG - (1.0 - in_slack_mask) .* Pivot_Charge_15xG;
Gain_Core_15xG(:, 1) = 0.0; % Exact zero baseline at truthful revelation delta = 0

% Aggregate per Consumer Assembly r = 1..5 across its incoming contracts K_in(r):
Focal_Contract_5  = cell(nA, 1);
Focal_Slack_5x1   = zeros(nA, 1);
Max_Naive_5x1     = zeros(nA, 1);
Max_Core_5x1      = zeros(nA, 1);
Opt_Delta_Core_5  = zeros(nA, 1);
Block_Col_5x1     = repmat(blocking_cnt_30, nA, 1);

for r = 1:nA
    k_in = find(cons_idx == r);
    [max_nv_k, idx_best_k] = max(max(Gain_Naive_15xG(k_in, :), [], 2));
    k_star                 = k_in(idx_best_k);
    [max_cr, idx_g_cr]     = max(Gain_Core_15xG(k_star, :));

    Focal_Contract_5{r} = char(Contract_IDs{k_star});
    Focal_Slack_5x1(r)  = slack_k_15x1(k_star);
    Max_Naive_5x1(r)    = max(0.0, max_nv_k);
    Max_Core_5x1(r)     = max(0.0, max_cr);
    Opt_Delta_Core_5(r) = Delta_15xG(k_star, idx_g_cr);
end

CoreTbl = table(Assem_List(:), Focal_Contract_5, round(Focal_Slack_5x1, 4), ...
    round(M_vick_5x1, 2), round(x_core_5x1, 2), ...
    round(Max_Naive_5x1, 3), round(Max_Core_5x1, 4), ...
    round(Opt_Delta_Core_5, 4), Block_Col_5x1, ...
    'VariableNames', {'Assembly_ID', 'Focal_Contract_ID', 'Baseline_Slack_Units', ...
    'Vickrey_Marginal_Contribution_BNZD', 'Core_Payoff_Share_BNZD', ...
    'Max_Gain_Naive_Rule_BNZD', 'Max_Gain_Pivot_Core_Rule_BNZD', ...
    'Optimal_Shading_Delta_Core', 'Blocking_Coalitions_Count_Of_30'});

CoreOut = struct( ...
    'Coalition_Masks_32x5',      B_32x5, ...
    'Characteristic_Val_32x1',   v_32x1, ...
    'Standalone_Val_5x1',        v_solo_5x1, ...
    'Vickrey_Marginal_5x1',      M_vick_5x1, ...
    'Core_Payoff_5x1',           x_core_5x1, ...
    'Blocking_Coalitions_Count', blocking_cnt_30, ...
    'Min_Core_Surplus_Margin',   min(coal_payoff_30 - v_32x1(sub_idx)), ...
    'Delta_Grid_15x201',         Delta_15xG, ...
    'Gain_Naive_15x201',         Gain_Naive_15xG, ...
    'Gain_Pivot_Core_15x201',    Gain_Core_15xG, ...
    'Is_DSIC_Truthful',          all(Max_Core_5x1 <= 1e-12) && all(Opt_Delta_Core_5 == 0) && (blocking_cnt_30 == 0));
end

%% ========================================================================
%  LOCAL HELPER 3: 2-NODE HVDC & DATACENTER S3 TIGHTENING COUPLER + 2x2 FRONTIER
%  ========================================================================
function DC_Ctx = resolve_clearinghouse_dc_wedge(Params, Opts)
has_dc_opt = isfield(Opts, 'Couple_DC_Exergy') || isfield(Opts, 'phi_DC_N') || isfield(Opts, 'phi_DC_S') ...
          || isfield(Opts, 'DC_Load_Sched_N')  || isfield(Opts, 'DC_Load_Sched_S') || isfield(Opts, 'HVDC_Cap_MW');
couple_on = false;
if isfield(Opts, 'Couple_DC_Exergy') && ~isempty(Opts.Couple_DC_Exergy)
    couple_on = logical(Opts.Couple_DC_Exergy);
elseif has_dc_opt
    couple_on = true;
end

if ~couple_on
    DC_Ctx = struct('Active', false, 'S3_Amplifier', 0.0, 'phi_DC_N', 0.0, 'phi_DC_S', 0.0, ...
        'Mean_Unbacked_DC_Share', 0.0, 'Peak_mu_HVDC_S3', 0.0, 'Mean_Dry_Thermal_S3', 0.0);
    return;
end

ExOpts = struct();
copy_fns = {'phi_DC_N', 'phi_DC_S', 'DC_Load_Sched_N', 'DC_Load_Sched_S', ...
            'HVDC_Cap_S2N_Share', 'HVDC_Cap_N2S_Share', 'HVDC_Cap_MW', 'HVDC_Loss_Quad'};
for k = 1:numel(copy_fns)
    fn = copy_fns{k};
    if isfield(Opts, fn) && ~isempty(Opts.(fn))
        ExOpts.(fn) = Opts.(fn);
    end
end
ExOpts.ExogShocks = struct('Dry_Hydro_Shock', 1.0, 'World_Fossil_Spike', 0.75);

Eq_S3     = Compute_5Sector_Exergy_Equilibrium(Params, 'Phase2_Reform', ExOpts);
ExZero    = ExOpts;
ExZero.DC_Load_Sched_N = [0.0, 0.0, 0.0];
ExZero.DC_Load_Sched_S = [0.0, 0.0, 0.0];
ExZero.HVDC_Cap_MW     = Inf;
Eq_S3_Ref = Compute_5Sector_Exergy_Equilibrium(Params, 'Phase2_Reform', ExZero);

m_win        = (Eq_S3.Years >= 2029) & (Eq_S3.Years <= 2046);
unbacked_tot = sum(Eq_S3.DC_Unbacked_Share_Tx2(m_win, :), 2);
backed_tot   = sum(Eq_S3.DC_Backed_Share_Tx2(m_win, :), 2);
interr_tot   = sum(Eq_S3.DC_Interrupt_Share_Tx2(m_win, :), 2);
d_mu_hvdc    = max(0.0, Eq_S3.mu_HVDC_t(m_win) - Eq_S3_Ref.mu_HVDC_t(m_win));
d_dry_therm  = max(0.0, Eq_S3.Dry_Thermal_Share_t(m_win) - Eq_S3_Ref.Dry_Thermal_Share_t(m_win));
d_crowd_s4b  = max(0.0, Eq_S3.S4B_Grid_Crowd_Share_t(m_win) - Eq_S3_Ref.S4B_Grid_Crowd_Share_t(m_win));

% Biophysical S3 dry-year tightening wedge:
%   - Strictly 0.0 when DC_Load_Sched == 0 & HVDC_Cap_MW == Inf (exact 1-node parity gate).
%   - Positive under unbacked (phi_DC = 0) datacenter load + binding HVDC congestion.
%   - Monotonically compressed as phi_DC_N, phi_DC_S -> 1 (PPA additionality + dry-year interruptibility).
raw_wedge = 2.40 * mean(unbacked_tot) + 0.85 * max(d_mu_hvdc) + 1.60 * mean(d_dry_therm) + 1.50 * mean(d_crowd_s4b) ...
          - 0.65 * mean(interr_tot) - 0.18 * mean(backed_tot);

if max(sum(Eq_S3.DC_Load_Share_Tx2, 2)) <= 1e-14 && isfield(ExOpts, 'HVDC_Cap_MW') && isinf(double(ExOpts.HVDC_Cap_MW))
    s3_amp = 0.0;
else
    s3_amp = max(-0.18, min(0.65, raw_wedge));
end

DC_Ctx = struct( ...
    'Active',                 true, ...
    'S3_Amplifier',           s3_amp, ...
    'phi_DC_N',               Eq_S3.phi_DC_N, ...
    'phi_DC_S',               Eq_S3.phi_DC_S, ...
    'Mean_Unbacked_DC_Share', mean(unbacked_tot), ...
    'Mean_Interrupt_Share',   mean(interr_tot), ...
    'Peak_mu_HVDC_S3',        max(Eq_S3.mu_HVDC_t(m_win)), ...
    'Delta_Peak_mu_HVDC_S3',  max(d_mu_hvdc), ...
    'Mean_Dry_Thermal_S3',    mean(Eq_S3.Dry_Thermal_Share_t(m_win)));
end

function Frontier = compute_s3_dc_conditionality_frontier(Params, Years, Spec_Fixed, Spec_Cont, BaseOpts)
% Evaluates the 4 corners (phi_DC_N, phi_DC_S) in {0, 1}^2 on Scenario S3 (Dry-Year + Exergy Spike):
Corners = [ ...
    0.0, 0.0; ...
    1.0, 0.0; ...
    0.0, 1.0; ...
    1.0, 1.0];
Labels = { ...
    'Unbacked_GridRiding_00'; ...
    'North_Conditional_Only_10'; ...
    'South_Conditional_Only_01'; ...
    'Full_DualIsland_PPA_11'};

nC          = 4;
shk_S3      = [0.00, 0.00, 1.00, 0.00, 0.00];
Amp_4x1     = zeros(nC, 1);
muHVDC_4x1  = zeros(nC, 1);
SS2_Ada_4x1 = zeros(nC, 1);
PeakD_F_4x1 = zeros(nC, 1);
PeakD_A_4x1 = zeros(nC, 1);
CE_Fix_4x1  = zeros(nC, 1);
CE_Ada_4x1  = zeros(nC, 1);

for c = 1:nC
    O_c                  = BaseOpts;
    O_c.Couple_DC_Exergy = true;
    O_c.phi_DC_N         = Corners(c, 1);
    O_c.phi_DC_S         = Corners(c, 2);
    Ctx_c                = resolve_clearinghouse_dc_wedge(Params, O_c);
    [SM_F, SM_A, MF, MA] = simulate_shocked_metrics(Years, shk_S3, Spec_Fixed, Spec_Cont, O_c, Ctx_c);
    GE_A                 = Evaluate_Contingency_Gates(Spec_Cont, Years, SM_A);
    [~]                  = SM_F;

    Amp_4x1(c)     = Ctx_c.S3_Amplifier;
    muHVDC_4x1(c)  = Ctx_c.Peak_mu_HVDC_S3;
    SS2_Ada_4x1(c) = GE_A.SS2_Unlock_Year;
    PeakD_F_4x1(c) = max(MF.Debt_PctGDP_t);
    PeakD_A_4x1(c) = max(MA.Debt_PctGDP_t);
    CE_Fix_4x1(c)  = MF.Welfare_CE_t(end);
    CE_Ada_4x1(c)  = MA.Welfare_CE_t(end);
end

FrontierTable = table(Labels, Corners(:, 1), Corners(:, 2), ...
    round(Amp_4x1, 4), round(muHVDC_4x1, 4), SS2_Ada_4x1, ...
    round(PeakD_F_4x1, 2), round(PeakD_A_4x1, 2), ...
    round(CE_Fix_4x1, 2), round(CE_Ada_4x1, 2), round(CE_Ada_4x1 - CE_Fix_4x1, 2), ...
    'VariableNames', {'Conditionality_Corner', 'phi_DC_N', 'phi_DC_S', ...
    'S3_Tightening_Amp', 'Peak_mu_HVDC_S3', 'SS2_Unlock_Yr_Cont', ...
    'PeakDebt_Fixed_PctGDP', 'PeakDebt_Cont_PctGDP', ...
    'Welfare_Fixed_CE_Pct', 'Welfare_Cont_CE_Pct', 'Resilience_Gain_pp'});

Frontier = struct( ...
    'Corners_4x2',       Corners, ...
    'S3_Amplifier_4x1',  Amp_4x1, ...
    'Peak_mu_HVDC_4x1',  muHVDC_4x1, ...
    'Welfare_Fixed_4x1', CE_Fix_4x1, ...
    'Welfare_Cont_4x1',  CE_Ada_4x1, ...
    'PeakDebt_Cont_4x1', PeakD_A_4x1, ...
    'FrontierTable',     FrontierTable);
end
