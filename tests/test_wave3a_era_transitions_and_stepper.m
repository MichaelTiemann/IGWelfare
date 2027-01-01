function test_wave3a_era_transitions_and_stepper()
%% WAVE 3A CONTRACT TEST: HISTORICAL ERA SELECTOR, 3-POSITION STEPPER,
%  MIN/MAX CONSTRUCTIVE ENVELOPES, PATH-DEPENDENT SWITCHING COSTS & LITERAL AUDIT
% File: tests/test_wave3a_era_transitions_and_stepper.m

Ensure_Workbench_Initialized(struct(), struct('RequireToolkit', true));
clear Load_Commitment_Catalog Load_SDG_Capability_Catalog Eval_Policy_Surrogate_Surface Evaluate_Historical_Era_Transitions;

%% 1. Automated Floating-Point Literal Audit on New Headless Ledger
ledger_path = which('Evaluate_Historical_Era_Transitions');
assert(~isempty(ledger_path), 'Evaluate_Historical_Era_Transitions.m not found on MATLAB path.');
audit_zero_magic_literals(ledger_path);

%% 2. Matched-Profile vs Common-Profile Evaluation & < 1e-14 Zero Identities
R_lux = Evaluate_Historical_Era_Transitions(struct( ...
    'Reference_Era', 'Luxon_2023_2026', ...
    'Include_Structural_Bundle_Check', true));

assert(numel(R_lux.Commitment_IDs) == 52 && isequal(size(R_lux.Era_Matrix), [52, 4]), ...
    'Expected 52 commitments and 52x4 Era_Matrix in Wave 3A ledger.');
assert(isequal(R_lux.Era_Profile_Anchors, ...
    {'NZ_GUiNZ2009', 'NZ_Ardern2017', 'NZ_Ardern2017', 'NZ_Dunedin1972'}), ...
    'Era_Profile_Anchors mismatch against policy_bundles.yaml.');
assert(isequal(R_lux.Is_Counterfactual_Era, [false, false, true, false]), ...
    'Counterfactual era mask should flag strictly era_ardern_keep2017_counterfactual.');

% Zero-perturbation baseline (< 1e-14) and zero-transition switching cost (< 1e-14):
Z0 = R_lux.Zero_Baseline_Common;
assert(abs(Z0.PV25_BNZD) < 1e-14 && abs(Z0.Lens1_OBEGAL4Yr_BNZD) < 1e-14 && ...
       abs(Z0.Implied_SS_CE_Pct) < 1e-14, ...
       'u = 0 baseline surrogate evaluation violated < 1e-14 identity.');

ZT = R_lux.Transitions.Zero_Transition_Check;
assert(abs(ZT.Total_Sunk_Fiscal_BCurr) < 1e-14 && ...
       abs(ZT.Total_WindDown_JobLoss_FTE) < 1e-14 && ...
       abs(ZT.Total_Churn_Emig_Ratchet) < 1e-14, ...
       'du = 0 transition evaluation violated < 1e-14 zero-cost identity.');

% Matched vs Common profile separation:
%   - Era 4 (Luxon_2023_2026) is anchored on NZ_Dunedin1972 == Common_Profile_ID, so wedge == 0
%   - Era 1 (KeyEnglish -> NZ_GUiNZ2009) and Era 2 (Ardern -> NZ_Ardern2017) use youth/metro actuarial & structural anchors
assert(abs(R_lux.Summary.Profile_Anchor_Wedge_PV25_BCurr(4)) < 1e-14, ...
    'Luxon_2023_2026 matched vs NZ_Dunedin1972 common PV25 wedge must be 0 (< 1e-14).');
assert(abs(R_lux.Era_Matched_Results{1}.Lens6_ActFisc_BNZD - R_lux.Era_Common_Results{1}.Lens6_ActFisc_BNZD) > 1e-6, ...
    'KeyEnglish matched (NZ_GUiNZ2009) vs common (NZ_Dunedin1972) actuarial Lens 6 must reflect cohort profile shift.');
assert(abs(R_lux.Structural_Anchors.Debt_to_GDP_Init_Matched(2) - R_lux.Structural_Anchors.Debt_to_GDP_Init_Common(2)) > 1e-6 || ...
       abs(R_lux.Structural_Anchors.Q_Auckland_Matched(2) - R_lux.Structural_Anchors.Q_Auckland_Common(2)) > 1e-6, ...
    'Structural initial-condition anchor on NZ_Ardern2017 must differ from NZ_Dunedin1972 2023 baseline.');
assert(R_lux.Structural_Anchors.G_ECE_1_Matched(3) > R_lux.Structural_Anchors.G_ECE_1_Matched(2), ...
    'Retaining E03 IDI/BPS in Keep2017 (era 3) must lift structural G_ECE_1 above enacted Ardern (era 2).');

%% 3. Min / Max Constructive Historical Edge Envelopes
pv_eras_common = R_lux.Summary.PV25_Common_BCurr([1, 2, 4]);
pv_max_edge    = R_lux.Envelopes.Max_Edge_Common.PV25_BNZD;
pv_min_edge    = R_lux.Envelopes.Min_Edge_Common.PV25_BNZD;
pv_best_ss1    = R_lux.Envelopes.Durable_Max_Plus_SS1_Common.PV25_BNZD;

assert(all(isfinite([pv_max_edge, pv_min_edge, pv_best_ss1])), ...
    'Historical min/max edge and SS1 envelope PV25 values must be finite.');
assert(pv_max_edge > max(pv_eras_common) && min(pv_eras_common) > pv_min_edge, ...
    sprintf('Constructive max/min historical envelopes (%.2f / %.2f) failed to bracket enacted eras [%.2f, %.2f].', ...
    pv_max_edge, pv_min_edge, min(pv_eras_common), max(pv_eras_common)));
assert(pv_best_ss1 > pv_max_edge, ...
    'Adding statutory SS1 pillars atop constructive historical max envelope must lift PV25.');

%% 4. Three-Position Single-Policy Stepper (Ardern_2017_2023 & Luxon_2023_2026)
% Under Luxon_2023_2026: Prior neighbor is era_ardern_2017_2023; Next frontier is constructive_ss1_frontier
St_lux = R_lux.Stepper;
assert(strcmp(St_lux.Prior_Neighbor_ID, 'era_ardern_2017_2023') && ...
       strcmp(St_lux.Next_Chronological_ID, 'constructive_ss1_frontier'), ...
       'Luxon_2023_2026 stepper neighbor resolution mismatch.');

idx_c23 = find(strcmp(R_lux.Code_Tags, 'C23'), 1); % iReX ferry cancellation (-1 in Luxon, 0 in Ardern, +1 in SS1)
assert(St_lux.u_Enacted(idx_c23) == -1 && St_lux.u_Prior(idx_c23) == 0 && St_lux.u_Next_Constructive_SS1(idx_c23) == 1, ...
    'C23 3-position dial states [Prior=0, Enacted=-1, Next=+1] mismatch on Luxon_2023_2026.');
assert(St_lux.dPV25_To_Prior_BCurr(idx_c23) > 0 && St_lux.dPV25_To_SS1_BCurr(idx_c23) > St_lux.dPV25_To_Prior_BCurr(idx_c23), ...
    'Stepping C23 from cancellation (-1) to Ardern baseline (0) and SS1 (+1) must monotonically raise PV25.');

% Under Ardern_2017_2023: Prior neighbor is era_key_english_2008_2017; stepping E03 backward to Prior (+1) isolates IDI/BPS retention!
R_ard  = Evaluate_Historical_Era_Transitions(struct('Reference_Era', 'Ardern_2017_2023'));
St_ard = R_ard.Stepper;
assert(strcmp(St_ard.Prior_Neighbor_ID, 'era_key_english_2008_2017') && ...
       strcmp(St_ard.Next_Chronological_ID, 'era_luxon_coalition_2023_2026'), ...
       'Ardern_2017_2023 stepper neighbor resolution mismatch.');

idx_e03 = find(strcmp(R_ard.Code_Tags, 'E03'), 1);
assert(St_ard.u_Prior(idx_e03) == 1 && St_ard.u_Enacted(idx_e03) == -1 && St_ard.u_Next_Constructive_SS1(idx_e03) == 1, ...
    'E03 (Social Investment IDI/BPS) should be +1 in Key/English Prior, -1 in Enacted Ardern, and +1 in Constructive SS1.');
assert(abs(St_ard.dPV25_To_Prior_BCurr(idx_e03) - St_ard.dPV25_To_SS1_BCurr(idx_e03)) < 1e-14 && ...
       St_ard.dPV25_To_Prior_BCurr(idx_e03) > 0, ...
       'Retaining E03 (+1) on Ardern_2017_2023 must yield positive marginal PV25 and match Constructive SS1 orientation.');

% Durable bipartisan anchor E04 (+1 in Key/English, Ardern, Luxon, and SS1) must show 0 perturbation delta (< 1e-14):
idx_e04 = find(strcmp(R_ard.Code_Tags, 'E04'), 1);
assert(abs(St_ard.dPV25_To_Prior_BCurr(idx_e04)) < 1e-14 && ...
       abs(St_ard.dPV25_To_NextEra_BCurr(idx_e04)) < 1e-14 && ...
       abs(St_ard.dPV25_To_SS1_BCurr(idx_e04)) < 1e-14, ...
       'Unchanged E04 (+1 across all neighbors) must have < 1e-14 stepper delta.');

%% 5. Path-Dependent Flip-Flop Ratchet (0 -> +1 -> -1 -> +1 vs Monotone 0 -> +1 -> +1 -> +1)
nC = numel(R_lux.Commitment_IDs);
idx_c10 = find(strcmp(R_lux.Code_Tags, 'C10'), 1); % Three Waters / Affordable Water build & repeal
c10_con = R_lux.Constructive_Orient(idx_c10);       % +1 constructive

U_flip = zeros(nC, 4);
U_flip(idx_c10, :) = c10_con * [0, 1, -1, 1];       % Build (+1), repeal (-1, du=-2), rebuild (+1, du=+2)

U_mono = zeros(nC, 4);
U_mono(idx_c10, :) = c10_con * [0, 1,  1, 1];       % Build once (+1) and hold steady

C_flip = R_lux.Evaluate_Chain_Fn(U_flip, {'t0', 't1_build', 't2_repeal', 't3_rebuild'});
C_mono = R_lux.Evaluate_Chain_Fn(U_mono, {'t0', 't1_build', 't2_hold',   't3_hold'});

sw_up   = R_lux.Switching_Costs_Spec.Startup_Sunk_BCurr(idx_c10);
sw_down = R_lux.Switching_Costs_Spec.WindDown_Sunk_BCurr(idx_c10);
sw_fte  = R_lux.Switching_Costs_Spec.WindDown_JobLoss_FTE(idx_c10);
sw_rat  = R_lux.Switching_Costs_Spec.Churn_Emig_Ratchet(idx_c10);

assert(abs(C_mono.Total_Sunk_Fiscal_BCurr - sw_up) < 1e-14 && ...
       abs(C_mono.Total_WindDown_JobLoss_FTE) < 1e-14 && ...
       abs(C_mono.Total_Churn_Emig_Ratchet) < 1e-14, ...
       'Monotone build-and-hold path must incur startup once and zero wind-down/FTE/churn cost.');

expected_flip_sunk  = 3 * sw_up + 2 * sw_down;
expected_flip_fte   = 2 * sw_fte;
expected_flip_churn = 4 * sw_rat; % 2 units on repeal (+1 -> -1) + 2 units on rebuild overlap (-1 -> +1)
assert(abs(C_flip.Total_Sunk_Fiscal_BCurr    - expected_flip_sunk)  < 1e-14 && ...
       abs(C_flip.Total_WindDown_JobLoss_FTE - expected_flip_fte)   < 1e-14 && ...
       abs(C_flip.Total_Churn_Emig_Ratchet   - expected_flip_churn) < 1e-14, ...
       '0 -> +1 -> -1 -> +1 flip-flop ratchet accounting mismatch on C10.');
assert(abs(C_flip.Total_Whipsaw_Excess_BCurr - (2 * sw_up + 2 * sw_down)) < 1e-14, ...
       'Whipsaw excess sunk cost over direct net build mismatch.');

% Historical enacted chain + rebuild vs counterfactual durable retention chain:
T_hist = R_lux.Transitions.Enacted_Historical_Chain;
T_reb  = R_lux.Transitions.Enacted_Then_Rebuild_SS1_Chain;
T_dur  = R_lux.Transitions.Counterfactual_Durable_Chain;

assert(T_hist.Total_Sunk_Fiscal_BCurr > 0 && T_hist.Total_WindDown_JobLoss_FTE > 15000 && ...
       T_hist.Total_Churn_Emig_Ratchet > 0, ...
       'Historical Key/English -> Ardern -> Luxon chain must record positive sunk cost, >15k FTE wind-down churn, and emigration ratchet.');
assert(T_reb.Total_Sunk_Fiscal_BCurr > T_dur.Total_Sunk_Fiscal_BCurr && ...
       R_lux.Transitions.Avoidable_Churn_Sunk_BCurr > 3.0 && ...
       R_lux.Transitions.Avoidable_JobLoss_FTE > 15000 && ...
       R_lux.Transitions.Avoidable_Churn_Emig_Ratchet > 0.15, ...
       'Enacted repeal-then-rebuild path must incur strictly higher sunk cost, FTE loss, and churn ratchet than counterfactual durable path.');

fprintf(['  [PASS] test_wave3a_era_transitions_and_stepper: 4 eras (matched & common), ', ...
         'Min/Max envelopes [%.1f, +%.1f B], 3-pos stepper, avoidable churn +%.2f B / %.0f FTE, 0 magic literals.\n'], ...
    pv_min_edge, pv_max_edge, R_lux.Transitions.Avoidable_Churn_Sunk_BCurr, R_lux.Transitions.Avoidable_JobLoss_FTE);
end

function audit_zero_magic_literals(mfile_path)
txt = fileread(mfile_path);
lines = regexp(txt, '\r?\n', 'split');
approved = [0, 1, -1, 2, 10, 100, 1e-6, 1e-12, 1e-13, 1e-14, 1e-15];
for ln = 1:numel(lines)
    s = regexprep(lines{ln}, '%.*$', '');
    s = regexprep(s, '''[^'']*''', '');
    toks = regexp(s, '(?<![a-zA-Z0-9_])\d+(\.\d+)?([eE][+\-]?\d+)?(?![a-zA-Z0-9_])', 'match');
    for k = 1:numel(toks)
        v = str2double(toks{k});
        if ~any(abs(v - approved) <= 1e-15)
            error('IGWelfare:UnapprovedLiteral', ...
                'Unapproved numeric literal "%s" in %s at line %d.', toks{k}, mfile_path, ln);
        end
    end
end
end
