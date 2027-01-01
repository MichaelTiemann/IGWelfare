function R = Evaluate_Historical_Era_Transitions(Opts)
%% HEADLESS MULTI-ERA POLICY EVALUATOR, 3-POSITION STEPPER & SWITCHING-COST LEDGER
% File: src/ledgers/Evaluate_Historical_Era_Transitions.m
% Evaluates the 52-commitment multi-era catalog (C01..C90, E01..E05, K01..K05, A01..A06)
% across historical New Zealand government presets, counterfactual envelopes,
% single-commitment 3-position local perturbations, and path-dependent transition chains:
%
%   1. Matched-Profile & Common-Profile Era Evaluation:
%      - Evaluates every preset in PolicyCatalog.Era_Preset_IDs both on its declared
%        historical initial-condition anchor (Profile_Anchor: NZ_GUiNZ2009, NZ_Ardern2017,
%        NZ_Dunedin1972) and on a common fixed profile anchor (Opts.Common_Profile_ID)
%        to separate policy-dial effects from initial macroeconomic/cohort conditions.
%   2. Constructive Historical Edge Envelopes (Min / Max):
%      - Upper durable bipartisan envelope: c_sgn .* max(c_sgn .* U_Hist, [], 2)
%      - Lower adverse historical envelope: c_sgn .* min(c_sgn .* U_Hist, [], 2)
%        computed over enacted historical eras (excluding counterfactual presets unless
%        Opts.Include_Counterfactual_In_Envelope = true).
%   3. Three-Position Single-Policy Stepper (Prior <-> Enacted <-> Next / Constructive SS1):
%      - Relative to Opts.Reference_Era, Perturbs one commitment at a time to:
%          (a) Prior government neighbor setting u_prior(i)
%          (b) Enacted reference era setting u_ref(i)
%          (c) Next chronological era setting u_next_era(i) AND Constructive SS1 frontier c_sgn(i)
%        reporting marginal dPV25_BCurr, dOBEGAL4Yr_BCurr, dImplied_SS_CE_Pct, dNet_Mig_k,
%        and step-level sunk startup / wind-down / FTE-loss / churn-ratchet costs.
%   4. Path-Dependent Sequential Transition & Flip-Flop Churn Accounting:
%      - Evaluates du = u_next - u_prev along arbitrary era chains or raw [nC x (S+1)]
%        waypoint matrices (e.g., Enacted Key/English -> Ardern -> Luxon vs.
%        Counterfactual Key/English -> Keep2017 -> Constructive Max / SS1):
%          * Startup_Sunk_BCurr  on max(0,  c_i * du_i)
%          * WindDown_Sunk_BCurr on max(0, -c_i * du_i)
%          * WindDown_JobLoss_FTE on max(0, -c_i * du_i)
%          * Churn_Emig_Ratchet  on wind-down max(0, -c_i * du_i) plus irreversible
%            rebuild-after-repeal overlap min(max(0, c_i * du_i), Cum_Prior_WindDown_i).

if nargin < 1 || isempty(Opts)
    Opts = struct();
end

common_prof = get_opt_local(Opts, 'Common_Profile_ID', 'NZ_Dunedin1972');
force_rel   = logical(get_opt_local(Opts, 'Force_Reload', false));
inc_cf_env  = logical(get_opt_local(Opts, 'Include_Counterfactual_In_Envelope', false));
eval_struct = logical(get_opt_local(Opts, 'Include_Structural_Bundle_Check', false));

match_ltfm    = logical(get_opt_local(Opts, 'Match_Era_LTFM', true));
PolicyCatalog = Load_Commitment_Catalog(common_prof, force_rel);
LtfmSpec      = Load_LTFM_Vintages(PolicyCatalog, force_rel);
SDGCat        = Load_SDG_Capability_Catalog(common_prof, force_rel);

cids    = PolicyCatalog.Commitment_IDs(:);
c_tags  = PolicyCatalog.Code_Tags(:);
c_nums  = PolicyCatalog.Code_Nums(:);
nC      = numel(cids);
c_sgn   = double(SDGCat.Constructive_Orient(:));
pos_only = logical(PolicyCatalog.Is_Positive_Only(:));

era_ids = PolicyCatalog.Era_Preset_IDs(:)';
U_eras  = double(PolicyCatalog.Era_Matrix);
nE      = numel(era_ids);

era_labels   = cell(1, nE);
era_aliases  = cell(1, nE);
era_profiles    = cell(1, nE);
era_ltfms       = cell(1, nE);
era_shock_ltfms = cell(1, nE);
is_cf_era       = false(1, nE);
lock_ltfm_id    = LtfmSpec.Canonical_Lock_Vintage;
use_shock_ltfm  = logical(get_opt_local(Opts, 'Use_Mid_Era_Shock_LTFM', false));

for e = 1:nE
    B_e = PolicyCatalog.Bundles.(era_ids{e});
    era_labels{e}      = get_str_field(B_e, 'Label', era_ids{e});
    era_aliases{e}     = get_str_field(B_e, 'Legacy_Alias', era_ids{e});
    era_profiles{e}    = get_str_field(B_e, 'Profile_Anchor', common_prof);
    era_ltfms{e}       = get_str_field(B_e, 'LTFM_Vintage', lock_ltfm_id);
    era_shock_ltfms{e} = get_str_field(B_e, 'Shock_LTFM_Vintage', '');
    is_cf_era(e)       = ~isempty(strfind(lower(era_ids{e}), 'counterfactual')) || ...
                         ~isempty(strfind(lower(era_aliases{e}), 'counterfactual')); %#ok<STREMP>
end

if inc_cf_env || all(is_cf_era)
    env_cols = true(1, nE);
else
    env_cols = ~is_cf_era;
end
U_env_basis = U_eras(:, env_cols);

% Constructive upper & lower historical edge envelopes across enacted eras:
u_max_edge = c_sgn .* max(c_sgn .* U_env_basis, [], 2);
u_min_edge = c_sgn .* min(c_sgn .* U_env_basis, [], 2);
u_max_edge(pos_only) = max(0, u_max_edge(pos_only));
u_min_edge(pos_only) = max(0, u_min_edge(pos_only));

% Constructive SS1 statutory frontier target for each row:
%   - Prefixed historical & domestic statutory commitments orient to c_sgn(i)
%   - Statutory compact pillars (Is_Compact_Pillar) follow policy_bundles ss1 if present, else c_sgn
u_ss1_bundle = resolve_ss1_frontier_vector(PolicyCatalog, c_sgn, pos_only);
u_best_plus_ss1 = c_sgn .* max(c_sgn .* [u_max_edge, u_ss1_bundle], [], 2);
u_best_plus_ss1(pos_only) = max(0, u_best_plus_ss1(pos_only));

%% 1. Zero-Perturbation Identity & Era Preset Evaluations (Matched vs Common Profile)
surr_base_opts = get_opt_local(Opts, 'Surrogate_Opts', struct());
S_zero_common  = eval_surrogate_on_profile(zeros(nC, 1), common_prof, surr_base_opts);

Era_Matched       = cell(1, nE);
Era_Matched_Shock = cell(1, nE);
Era_Matched_Lock  = cell(1, nE);
Era_Common        = cell(1, nE);
pv25_matched      = zeros(1, nE);
pv25_shock_ltfm   = zeros(1, nE);
pv25_lock_prof    = zeros(1, nE);
pv25_common       = zeros(1, nE);
obegal_matched    = zeros(1, nE);
obegal_common     = zeros(1, nE);
ce_matched        = zeros(1, nE);
ce_common         = zeros(1, nE);
act6_matched      = zeros(1, nE);
act6_common       = zeros(1, nE);
mig_matched       = zeros(1, nE);
mig_common        = zeros(1, nE);
debt_end_matched  = zeros(1, nE);
debt_end_shock    = zeros(1, nE);
debt_end_common   = zeros(1, nE);

for e = 1:nE
    u_e = U_eras(:, e);
    has_shk_e = ~isempty(era_shock_ltfms{e});
    if match_ltfm
        if use_shock_ltfm && has_shk_e
            ltfm_e = era_shock_ltfms{e};
        else
            ltfm_e = era_ltfms{e};
        end
    else
        ltfm_e = lock_ltfm_id;
    end
    if has_shk_e
        shk_ltfm_e = era_shock_ltfms{e};
    else
        shk_ltfm_e = era_ltfms{e};
    end
    S_m  = eval_surrogate_on_profile_and_ltfm(u_e, era_profiles{e}, ltfm_e,       surr_base_opts);
    S_ms = eval_surrogate_on_profile_and_ltfm(u_e, era_profiles{e}, shk_ltfm_e,   surr_base_opts);
    S_ml = eval_surrogate_on_profile_and_ltfm(u_e, era_profiles{e}, lock_ltfm_id, surr_base_opts);
    S_c  = eval_surrogate_on_profile_and_ltfm(u_e, common_prof,     lock_ltfm_id, surr_base_opts);
    Era_Matched{e}       = S_m;
    Era_Matched_Shock{e} = S_ms;
    Era_Matched_Lock{e}  = S_ml;
    Era_Common{e}        = S_c;
    pv25_matched(e)      = S_m.PV25_BNZD;
    pv25_shock_ltfm(e)   = S_ms.PV25_BNZD;
    pv25_lock_prof(e)    = S_ml.PV25_BNZD;
    pv25_common(e)       = S_c.PV25_BNZD;
    debt_end_shock(e)    = S_ms.Debt_2065_PctGDP;
    debt_end_matched(e) = S_m.Debt_2065_PctGDP;
    debt_end_common(e)  = S_c.Debt_2065_PctGDP;
    obegal_matched(e) = S_m.Lens1_OBEGAL4Yr_BNZD;
    obegal_common(e)  = S_c.Lens1_OBEGAL4Yr_BNZD;
    ce_matched(e)     = S_m.Implied_SS_CE_Pct;
    ce_common(e)      = S_c.Implied_SS_CE_Pct;
    act6_matched(e)   = S_m.Lens6_ActFisc_BNZD;
    act6_common(e)    = S_c.Lens6_ActFisc_BNZD;
    mig_matched(e)    = S_m.Net_Mig_Delta_k;
    mig_common(e)     = S_c.Net_Mig_Delta_k;
end

Env_Max_Common      = eval_surrogate_on_profile(u_max_edge,      common_prof, surr_base_opts);
Env_Min_Common      = eval_surrogate_on_profile(u_min_edge,      common_prof, surr_base_opts);
Env_Best_SS1_Common = eval_surrogate_on_profile(u_best_plus_ss1, common_prof, surr_base_opts);

%% 2. Optional Structural Parameter Anchor Verification (3-Level Profile Inheritance)
Structural_Anchors = struct();
if eval_struct
    Structural_Anchors = eval_structural_era_anchors(era_ids, era_profiles, U_eras, common_prof);
end

%% 3. Three-Position Single-Policy Stepper Around Reference Era
ref_era_in = get_opt_local(Opts, 'Reference_Era', era_ids{end});
e_ref      = resolve_era_index(ref_era_in, era_ids, era_aliases);
u_ref      = U_eras(:, e_ref);
prof_ref   = get_opt_local(Opts, 'Stepper_Profile_ID', era_profiles{e_ref});
if match_ltfm
    if use_shock_ltfm && ~isempty(era_shock_ltfms{e_ref})
        def_step_ltfm = era_shock_ltfms{e_ref};
    else
        def_step_ltfm = era_ltfms{e_ref};
    end
else
    def_step_ltfm = lock_ltfm_id;
end
ltfm_ref   = get_opt_local(Opts, 'Stepper_LTFM_ID', def_step_ltfm);

[u_prior_vec, prior_era_id, u_next_era_vec, next_era_id] = ...
    resolve_era_neighbors(e_ref, U_eras, era_ids, is_cf_era, c_sgn, pos_only);

% Frontier target in Position +1: constructive orientation c_sgn(i) (clamped for Is_Positive_Only)
u_ss1_target = c_sgn;
u_ss1_target(pos_only) = max(0, u_ss1_target(pos_only));

step_surr_opts = surr_base_opts;
step_surr_opts.LTFM_Vintage_ID = ltfm_ref;
Stepper = evaluate_three_position_stepper( ...
    u_ref, u_prior_vec, u_next_era_vec, u_ss1_target, prof_ref, ...
    PolicyCatalog, c_sgn, step_surr_opts, era_ids{e_ref}, prior_era_id, next_era_id);
Stepper.Reference_LTFM_Vintage = ltfm_ref;

%% 4. Path-Dependent Sequential Era-Chain Transition & Churn-Ratchet Accounting
SW = PolicyCatalog.Switching_Costs;
Zero_Step = evaluate_switching_chain([u_ref, u_ref], SW, c_sgn, {era_ids{e_ref}, era_ids{e_ref}});

hist_idx = find(~is_cf_era);
U_chain_enacted   = [zeros(nC, 1), U_eras(:, hist_idx)];
lbl_chain_enacted = [{'baseline_pre_2008'}, era_ids(hist_idx)];
Chain_Enacted     = evaluate_switching_chain(U_chain_enacted, SW, c_sgn, lbl_chain_enacted);

% Counterfactual durable retention chain: Pre-2008 (0) -> Key -> English -> Keep2017 (if present) -> Best+SS1
cf_idx = find(is_cf_era, 1, 'first');
if ~isempty(cf_idx) && ~isempty(hist_idx)
    prev_h_before_cf = hist_idx(hist_idx < cf_idx);
    if numel(prev_h_before_cf) >= 2
        dur_prefix_idx = prev_h_before_cf(1:(end - 1));
    else
        dur_prefix_idx = hist_idx(1);
    end
    U_chain_durable   = [zeros(nC, 1), U_eras(:, dur_prefix_idx), U_eras(:, cf_idx), u_best_plus_ss1];
    lbl_chain_durable = [{'baseline_pre_2008'}, era_ids(dur_prefix_idx), era_ids(cf_idx), {'durable_max_plus_ss1'}];
else
    U_chain_durable   = [zeros(nC, 1), u_max_edge, u_best_plus_ss1];
    lbl_chain_durable = {'baseline_pre_2008', 'historical_max_edge', 'durable_max_plus_ss1'};
end
Chain_Durable = evaluate_switching_chain(U_chain_durable, SW, c_sgn, lbl_chain_durable);

% Enacted path followed by SS1 recovery (quantifies total churn + rebuild cost after 2023-26 repeals):
U_chain_enacted_to_ss1   = [U_chain_enacted, u_best_plus_ss1];
lbl_chain_enacted_to_ss1 = [lbl_chain_enacted, {'durable_max_plus_ss1'}];
Chain_Enacted_To_SS1     = evaluate_switching_chain(U_chain_enacted_to_ss1, SW, c_sgn, lbl_chain_enacted_to_ss1);

Custom_Chain = struct();
if isfield(Opts, 'Custom_Waypoint_Matrix') && ~isempty(Opts.Custom_Waypoint_Matrix)
    U_cust   = double(Opts.Custom_Waypoint_Matrix);
    nW_cust  = size(U_cust, 2);
    def_lbls = arrayfun(@(k) sprintf('waypoint_%d', k - 1), 1:nW_cust, 'UniformOutput', false);
    cust_lbl = get_opt_local(Opts, 'Custom_Waypoint_Labels', def_lbls);
    Custom_Chain = evaluate_switching_chain(U_cust, SW, c_sgn, cust_lbl);
end

%% 5. Assemble Output Contract Struct
R = struct();
R.Common_Profile_ID       = common_prof;
R.Commitment_IDs          = cids;
R.Code_Tags               = c_tags;
R.Code_Nums               = c_nums;
R.Prefixes                = PolicyCatalog.Prefixes(:);
R.Constructive_Orient     = c_sgn;
R.Is_Positive_Only        = pos_only;
R.Switching_Costs_Spec    = SW;

R.LTFM_Vintages_Spec      = LtfmSpec;
R.Match_Era_LTFM          = match_ltfm;
R.Era_Preset_IDs          = era_ids;
R.Era_Labels              = era_labels;
R.Era_Legacy_Aliases      = era_aliases;
R.Era_Profile_Anchors     = era_profiles;
R.Era_LTFM_Vintages       = era_ltfms;
R.Era_Shock_LTFM_Vintages = era_shock_ltfms;
R.Is_Counterfactual_Era   = is_cf_era;
R.Era_Matrix              = U_eras;

R.Zero_Baseline_Common    = S_zero_common;
R.Era_Matched_Results     = Era_Matched;
R.Era_MidEraShock_Results = Era_Matched_Shock;
R.Era_Matched_Lock2025_Results = Era_Matched_Lock;
R.Era_Common_Results      = Era_Common;
R.Summary = struct( ...
    'PV25_Matched_BCurr',      pv25_matched, ...
    'PV25_MidEraShock_BCurr',  pv25_shock_ltfm, ...
    'PV25_MatchedProfile_Lock2025_BCurr', pv25_lock_prof, ...
    'PV25_Common_BCurr',       pv25_common, ...
    'Profile_Anchor_Wedge_PV25_BCurr', pv25_lock_prof - pv25_common, ...
    'LTFM_Vintage_Wedge_PV25_BCurr',   pv25_matched - pv25_lock_prof, ...
    'MidEra_Shock_Wedge_PV25_BCurr',   pv25_shock_ltfm - pv25_matched, ...
    'Debt2065_Matched_PctGDP', debt_end_matched, ...
    'Debt2065_MidEraShock_PctGDP', debt_end_shock, ...
    'Debt2065_Common_PctGDP',  debt_end_common, ...
    'OBEGAL4Yr_Matched_BCurr', obegal_matched, ...
    'OBEGAL4Yr_Common_BCurr',  obegal_common, ...
    'Implied_SS_CE_Matched_Pct', ce_matched, ...
    'Implied_SS_CE_Common_Pct',  ce_common, ...
    'ActFisc_Lens6_Matched_BCurr', act6_matched, ...
    'ActFisc_Lens6_Common_BCurr',  act6_common, ...
    'Net_Mig_Matched_k',       mig_matched, ...
    'Net_Mig_Common_k',        mig_common);

R.Envelopes = struct( ...
    'Envelope_Era_Mask',       env_cols, ...
    'u_Max_Constructive_Edge', u_max_edge, ...
    'u_Min_Adverse_Edge',      u_min_edge, ...
    'u_SS1_Statutory_Frontier', u_ss1_bundle, ...
    'u_Durable_Max_Plus_SS1',  u_best_plus_ss1, ...
    'Max_Edge_Common',         Env_Max_Common, ...
    'Min_Edge_Common',         Env_Min_Common, ...
    'Durable_Max_Plus_SS1_Common', Env_Best_SS1_Common);

R.Stepper = Stepper;
R.Transitions = struct( ...
    'Zero_Transition_Check',   Zero_Step, ...
    'Enacted_Historical_Chain', Chain_Enacted, ...
    'Counterfactual_Durable_Chain', Chain_Durable, ...
    'Enacted_Then_Rebuild_SS1_Chain', Chain_Enacted_To_SS1, ...
    'Custom_Chain',            Custom_Chain, ...
    'Avoidable_Churn_Sunk_BCurr', ...
        Chain_Enacted_To_SS1.Total_Sunk_Fiscal_BCurr - Chain_Durable.Total_Sunk_Fiscal_BCurr, ...
    'Avoidable_JobLoss_FTE', ...
        Chain_Enacted_To_SS1.Total_WindDown_JobLoss_FTE - Chain_Durable.Total_WindDown_JobLoss_FTE, ...
    'Avoidable_Churn_Emig_Ratchet', ...
        Chain_Enacted_To_SS1.Total_Churn_Emig_Ratchet - Chain_Durable.Total_Churn_Emig_Ratchet);

R.Structural_Anchors = Structural_Anchors;
R.Evaluate_Single_Transition_Fn = @(u_prev, u_next) ...
    evaluate_switching_chain([double(u_prev(:)), double(u_next(:))], SW, c_sgn, {'u_prev', 'u_next'});
R.Evaluate_Chain_Fn = @(U_way, way_lbls) ...
    evaluate_switching_chain(double(U_way), SW, c_sgn, way_lbls);
end

%% ========================================================================
%  INTERNAL VECTORIZED HELPERS (ZERO MAGIC LITERALS)
%  ========================================================================
function S = eval_surrogate_on_profile(u_vec, prof_id, base_opts)
opts_loc = base_opts;
opts_loc.Profile_Tag = map_profile_to_surrogate_tag(prof_id);
S = Eval_Policy_Surrogate_Surface(u_vec, opts_loc);
end

function S = eval_surrogate_on_profile_and_ltfm(u_vec, prof_id, ltfm_id, base_opts)
opts_loc = base_opts;
opts_loc.Profile_Tag = map_profile_to_surrogate_tag(prof_id);
opts_loc.LTFM_Vintage_ID = ltfm_id;
S = Eval_Policy_Surrogate_Surface(u_vec, opts_loc);
end

function ptag = map_profile_to_surrogate_tag(prof_id)
% Preserves exact actuarial cohort weights for GUiNZ/Ardern youth-metro cohorts
% while leaving NZ_Dunedin1972 and FI_* tags untouched.
s = strtrim(char(prof_id));
if strcmpi(s, 'NZ_Ardern2017')
    ptag = 'NZ_GUiNZ2009';
else
    ptag = s;
end
end

function u_ss1 = resolve_ss1_frontier_vector(PolicyCatalog, c_sgn, pos_only)
nC    = numel(c_sgn);
u_ss1 = zeros(nC, 1);
cids  = PolicyCatalog.Commitment_IDs(:);
c2pos = PolicyCatalog.Code_To_Pos;
if isfield(PolicyCatalog.Bundles, 'statutory_ compact_ss1')
    bname = 'statutory_compact_ss1';
else
    bname = '';
    bfns = fieldnames(PolicyCatalog.Bundles);
    for k = 1:numel(bfns)
        Bk = PolicyCatalog.Bundles.(bfns{k});
        al = get_str_field(Bk, 'Legacy_Alias', '');
        if strcmpi(bfns{k}, 'ss1_statutory_turnaround') || strcmpi(al, 'ss1') || strcmpi(al, 'ss1_2023')
            bname = bfns{k};
            break;
        end
    end
end
if ~isempty(bname)
    B = PolicyCatalog.Bundles.(bname);
    fns = fieldnames(B);
    for f = 1:numel(fns)
        fn = fns{f};
        if any(strcmpi(fn, {'Label', 'Legacy_Alias', 'Reanchor_2023', 'Profile_Anchor', 'LTFM_Vintage', 'Shock_LTFM_Vintage'}))
            continue;
        end
        idx = find(strcmpi(cids, fn), 1);
        if isempty(idx)
            cn = Parse_Commitment_Code(fn);
            if cn >= 1 && cn <= numel(c2pos) && c2pos(cn) > 0
                idx = c2pos(cn);
            end
        end
        if ~isempty(idx) && isnumeric(B.(fn)) && ~isempty(B.(fn))
            u_ss1(idx) = double(B.(fn));
        end
    end
else
    is_ss1_pillar = PolicyCatalog.Is_Compact_Pillar(:) & ~pos_only;
    u_ss1(PolicyCatalog.Is_Compact_Pillar(:)) = c_sgn(PolicyCatalog.Is_Compact_Pillar(:));
    [~] = is_ss1_pillar;
end
% Ensure constructive SS1 orientation on non-SS2 compact pillars if bundle used shorthand:
if all(abs(u_ss1) <= 1e-15)
    S_ss1 = Eval_Policy_Surrogate_Surface('ss1', struct('Skip_Actuarial', true));
    if numel(S_ss1.u_vec_32) == nC
        u_ss1 = double(S_ss1.u_vec_32(:));
    end
end
u_ss1(pos_only) = max(0, u_ss1(pos_only));
end

function e_idx = resolve_era_index(ref_in, era_ids, era_aliases)
if isnumeric(ref_in) && isscalar(ref_in)
    e_idx = round(double(ref_in));
    if e_idx < 1 || e_idx > numel(era_ids)
        error('Evaluate_Historical_Era_Transitions:EraIndexOutOfBounds', ...
            'Reference_Era numeric index %d outside 1..%d.', e_idx, numel(era_ids));
    end
    return;
end
s = strtrim(char(ref_in));
if strcmpi(s, 'era_key_english_2008_2017') || strcmpi(s, 'KeyEnglish_2008_2017')
    s = 'era_english_2013_2017';
end
e_idx = find(strcmpi(era_ids, s) | strcmpi(era_aliases, s), 1, 'first');
if isempty(e_idx)
    error('Evaluate_Historical_Era_Transitions:UnknownReferenceEra', ...
        'Unrecognized Reference_Era "%s".', s);
end
end

function [u_prior, prior_id, u_next_era, next_id] = resolve_era_neighbors(e_ref, U_eras, era_ids, is_cf_era, c_sgn, pos_only)
nC = size(U_eras, 1);
hist_idx = find(~is_cf_era);

if is_cf_era(e_ref)
    prev_hist = hist_idx(hist_idx < e_ref);
    next_hist = hist_idx(hist_idx > e_ref);
    if isempty(prev_hist)
        u_prior  = zeros(nC, 1);
        prior_id = 'baseline_pre_2008';
    elseif numel(prev_hist) >= 2
        % Counterfactual variant sits alongside its enacted sibling (e.g., Keep2017 alongside Ardern_2017_2023),
        % so its chronological predecessor is the preceding government (KeyEnglish_2008_2017):
        p_ix     = prev_hist(end - 1);
        u_prior  = U_eras(:, p_ix);
        prior_id = era_ids{p_ix};
    else
        p_ix     = prev_hist(end);
        u_prior  = U_eras(:, p_ix);
        prior_id = era_ids{p_ix};
    end
    if isempty(next_hist)
        u_next_era = c_sgn;
        u_next_era(pos_only) = max(0, u_next_era(pos_only));
        next_id    = 'constructive_ss1_frontier';
    else
        n_ix       = next_hist(1);
        u_next_era = U_eras(:, n_ix);
        next_id    = era_ids{n_ix};
    end
else
    pos_h = find(hist_idx == e_ref, 1, 'first');
    if isempty(pos_h) || pos_h <= 1
        u_prior  = zeros(nC, 1);
        prior_id = 'baseline_pre_2008';
    else
        p_ix     = hist_idx(pos_h - 1);
        u_prior  = U_eras(:, p_ix);
        prior_id = era_ids{p_ix};
    end
    if isempty(pos_h) || pos_h >= numel(hist_idx)
        u_next_era = c_sgn;
        u_next_era(pos_only) = max(0, u_next_era(pos_only));
        next_id    = 'constructive_ss1_frontier';
    else
        n_ix       = hist_idx(pos_h + 1);
        u_next_era = U_eras(:, n_ix);
        next_id    = era_ids{n_ix};
    end
end
end

function Step = evaluate_three_position_stepper( ...
    u_ref, u_prior, u_next_era, u_ss1_target, prof_ref, ...
    PolicyCatalog, c_sgn, surr_opts, ref_id, prior_id, next_id)

nC   = numel(u_ref);
SW   = PolicyCatalog.Switching_Costs;
S_ref = eval_surrogate_on_profile(u_ref, prof_ref, surr_opts);

pv25_prior    = zeros(nC, 1);
pv25_enacted  = repmat(S_ref.PV25_BNZD, nC, 1);
pv25_next_era = zeros(nC, 1);
pv25_next_ss1 = zeros(nC, 1);

obeg_prior    = zeros(nC, 1);
obeg_enacted  = repmat(S_ref.Lens1_OBEGAL4Yr_BNZD, nC, 1);
obeg_next_era = zeros(nC, 1);
obeg_next_ss1 = zeros(nC, 1);

ce_prior      = zeros(nC, 1);
ce_enacted    = repmat(S_ref.Implied_SS_CE_Pct, nC, 1);
ce_next_era   = zeros(nC, 1);
ce_next_ss1   = zeros(nC, 1);

mig_prior     = zeros(nC, 1);
mig_enacted   = repmat(S_ref.Net_Mig_Delta_k, nC, 1);
mig_next_era  = zeros(nC, 1);
mig_next_ss1  = zeros(nC, 1);

for i = 1:nC
    % Position -1: step commitment i to Prior government setting
    if abs(u_prior(i) - u_ref(i)) <= 1e-15
        pv25_prior(i) = S_ref.PV25_BNZD;
        obeg_prior(i) = S_ref.Lens1_OBEGAL4Yr_BNZD;
        ce_prior(i)   = S_ref.Implied_SS_CE_Pct;
        mig_prior(i)  = S_ref.Net_Mig_Delta_k;
    else
        u_loc    = u_ref;
        u_loc(i) = u_prior(i);
        S_p      = eval_surrogate_on_profile(u_loc, prof_ref, surr_opts);
        pv25_prior(i) = S_p.PV25_BNZD;
        obeg_prior(i) = S_p.Lens1_OBEGAL4Yr_BNZD;
        ce_prior(i)   = S_p.Implied_SS_CE_Pct;
        mig_prior(i)  = S_p.Net_Mig_Delta_k;
    end

    % Position +1A: step commitment i to Next chronological era setting
    if abs(u_next_era(i) - u_ref(i)) <= 1e-15
        pv25_next_era(i) = S_ref.PV25_BNZD;
        obeg_next_era(i) = S_ref.Lens1_OBEGAL4Yr_BNZD;
        ce_next_era(i)   = S_ref.Implied_SS_CE_Pct;
        mig_next_era(i)  = S_ref.Net_Mig_Delta_k;
    else
        u_loc    = u_ref;
        u_loc(i) = u_next_era(i);
        S_ne     = eval_surrogate_on_profile(u_loc, prof_ref, surr_opts);
        pv25_next_era(i) = S_ne.PV25_BNZD;
        obeg_next_era(i) = S_ne.Lens1_OBEGAL4Yr_BNZD;
        ce_next_era(i)   = S_ne.Implied_SS_CE_Pct;
        mig_next_era(i)  = S_ne.Net_Mig_Delta_k;
    end

    % Position +1B (Canonical Constructive SS1 Frontier): step commitment i to Constructive_Orient(i)
    if abs(u_ss1_target(i) - u_ref(i)) <= 1e-15
        pv25_next_ss1(i) = S_ref.PV25_BNZD;
        obeg_next_ss1(i) = S_ref.Lens1_OBEGAL4Yr_BNZD;
        ce_next_ss1(i)   = S_ref.Implied_SS_CE_Pct;
        mig_next_ss1(i)  = S_ref.Net_Mig_Delta_k;
    else
        u_loc    = u_ref;
        u_loc(i) = u_ss1_target(i);
        S_ns     = eval_surrogate_on_profile(u_loc, prof_ref, surr_opts);
        pv25_next_ss1(i) = S_ns.PV25_BNZD;
        obeg_next_ss1(i) = S_ns.Lens1_OBEGAL4Yr_BNZD;
        ce_next_ss1(i)   = S_ns.Implied_SS_CE_Pct;
        mig_next_ss1(i)  = S_ns.Net_Mig_Delta_k;
    end
end

% Vectorized step transition costs from Enacted -> Prior and Enacted -> Constructive SS1:
d_to_prior = c_sgn .* (u_prior      - u_ref);
d_to_ss1   = c_sgn .* (u_ss1_target - u_ref);

Step = struct( ...
    'Reference_Era_ID',         ref_id, ...
    'Reference_Profile_ID',     prof_ref, ...
    'Prior_Neighbor_ID',        prior_id, ...
    'Next_Chronological_ID',    next_id, ...
    'Reference_Result',         S_ref, ...
    'u_Prior',                  u_prior, ...
    'u_Enacted',                u_ref, ...
    'u_Next_Chronological',     u_next_era, ...
    'u_Next_Constructive_SS1',  u_ss1_target, ...
    'PV25_3Pos_BCurr',          [pv25_prior, pv25_enacted, pv25_next_ss1], ...
    'dPV25_To_Prior_BCurr',     pv25_prior    - pv25_enacted, ...
    'dPV25_To_NextEra_BCurr',   pv25_next_era - pv25_enacted, ...
    'dPV25_To_SS1_BCurr',       pv25_next_ss1 - pv25_enacted, ...
    'dOBEGAL4Yr_To_Prior_BCurr', obeg_prior    - obeg_enacted, ...
    'dOBEGAL4Yr_To_NextEra_BCurr', obeg_next_era - obeg_enacted, ...
    'dOBEGAL4Yr_To_SS1_BCurr',  obeg_next_ss1 - obeg_enacted, ...
    'dSS_CE_To_Prior_Pct',      ce_prior      - ce_enacted, ...
    'dSS_CE_To_NextEra_Pct',    ce_next_era   - ce_enacted, ...
    'dSS_CE_To_SS1_Pct',        ce_next_ss1   - ce_enacted, ...
    'dNet_Mig_To_Prior_k',      mig_prior     - mig_enacted, ...
    'dNet_Mig_To_NextEra_k',    mig_next_era  - mig_enacted, ...
    'dNet_Mig_To_SS1_k',        mig_next_ss1  - mig_enacted, ...
    'Step_To_Prior_Sunk_BCurr', ...
        SW.Startup_Sunk_BCurr .* max(0, d_to_prior) + SW.WindDown_Sunk_BCurr .* max(0, -d_to_prior), ...
    'Step_To_Prior_JobLoss_FTE', ...
        SW.WindDown_JobLoss_FTE .* max(0, -d_to_prior), ...
    'Step_To_SS1_Startup_BCurr', ...
        SW.Startup_Sunk_BCurr .* max(0, d_to_ss1), ...
    'Step_To_SS1_WindDown_BCurr', ...
        SW.WindDown_Sunk_BCurr .* max(0, -d_to_ss1));
end

function C = evaluate_switching_chain(U_way, SW, c_sgn, way_labels)
% Vectorized path-dependent transition operator over [nC x (S+1)] waypoints U_way.
% Enforces exact 0 cost at du = 0 and accumulates irreversible diaspora churn across
% back-and-forth repeal/rebuild cycles (e.g., 0 -> +1 -> -1 -> +1).
[nC, nW] = size(U_way);
if nW < 2
    error('Evaluate_Historical_Era_Transitions:TooFewWaypoints', ...
        'Waypoint matrix U_way must contain at least 2 columns [u_prev, u_next].');
end
nS = nW - 1;

dU_mat    = diff(U_way, 1, 2);                   % [nC x nS] raw dial increments
dCon_mat  = c_sgn(:) .* dU_mat;                  % [nC x nS] constructive-oriented increments
up_imp    = max(0,  dCon_mat);                   % [nC x nS] constructive build / expansion impulse
down_imp  = max(0, -dCon_mat);                   % [nC x nS] repeal / retrenchment wind-down impulse

% Prior cumulative wind-down exposure before step s: [zeros(nC,1), cumsum(down_imp(:, 1:end-1), 2)]
cum_down_inclusive = cumsum(down_imp, 2);
prior_cum_down     = cum_down_inclusive - down_imp;

% Flip-flop rebuild overlap: rebuilding capability after prior wind-down compounds
% specialist replacement friction because dispersed cohorts do not symmetrically return.
flipflop_rebuild_overlap = min(up_imp, prior_cum_down);

step_startup_mat  = SW.Startup_Sunk_BCurr(:)   .* up_imp;
step_winddown_mat = SW.WindDown_Sunk_BCurr(:)  .* down_imp;
step_sunk_tot_mat = step_startup_mat + step_winddown_mat;
step_fte_mat      = SW.WindDown_JobLoss_FTE(:) .* down_imp;
step_churn_mat    = SW.Churn_Emig_Ratchet(:)   .* (down_imp + flipflop_rebuild_overlap);

% Direct net displacement from U_way(:,1) to U_way(:,end) without intermediate reversals:
dCon_net         = c_sgn(:) .* (U_way(:, end) - U_way(:, 1));
direct_sunk_vec  = SW.Startup_Sunk_BCurr(:)  .* max(0, dCon_net) + ...
                   SW.WindDown_Sunk_BCurr(:) .* max(0, -dCon_net);
whipsaw_excess_vec = sum(step_sunk_tot_mat, 2) - direct_sunk_vec;

step_labels = cell(1, nS);
for s = 1:nS
    step_labels{s} = [char(way_labels{s}), ' -> ', char(way_labels{s + 1})];
end

[~] = nC;
C = struct( ...
    'Waypoint_Labels',               {way_labels}, ...
    'Step_Labels',                   {step_labels}, ...
    'Waypoint_Matrix',               U_way, ...
    'dU_Matrix',                     dU_mat, ...
    'dConstructive_Matrix',          dCon_mat, ...
    'Constructive_Up_Impulse',       up_imp, ...
    'Retrenchment_Down_Impulse',     down_imp, ...
    'FlipFlop_Rebuild_Overlap',      flipflop_rebuild_overlap, ...
    'Step_Startup_Sunk_BCurr_Mat',   step_startup_mat, ...
    'Step_WindDown_Sunk_BCurr_Mat',  step_winddown_mat, ...
    'Step_Total_Sunk_BCurr_Mat',     step_sunk_tot_mat, ...
    'Step_WindDown_JobLoss_FTE_Mat', step_fte_mat, ...
    'Step_Churn_Emig_Ratchet_Mat',   step_churn_mat, ...
    'Step_Startup_Sunk_BCurr',       sum(step_startup_mat,  1), ...
    'Step_WindDown_Sunk_BCurr',      sum(step_winddown_mat, 1), ...
    'Step_Total_Sunk_BCurr',         sum(step_sunk_tot_mat, 1), ...
    'Step_WindDown_JobLoss_FTE',     sum(step_fte_mat,      1), ...
    'Step_Churn_Emig_Ratchet',       sum(step_churn_mat,    1), ...
    'Cum_Sunk_Fiscal_BCurr_By_Step', cumsum(sum(step_sunk_tot_mat, 1)), ...
    'Cum_JobLoss_FTE_By_Step',       cumsum(sum(step_fte_mat,      1)), ...
    'Cum_Churn_Ratchet_By_Step',     cumsum(sum(step_churn_mat,    1)), ...
    'By_Commitment_Sunk_BCurr',      sum(step_sunk_tot_mat, 2), ...
    'By_Commitment_Whipsaw_Excess_BCurr', whipsaw_excess_vec, ...
    'By_Commitment_JobLoss_FTE',     sum(step_fte_mat,      2), ...
    'By_Commitment_Churn_Ratchet',   sum(step_churn_mat,    2), ...
    'Total_Startup_Sunk_BCurr',      sum(step_startup_mat(:)), ...
    'Total_WindDown_Sunk_BCurr',     sum(step_winddown_mat(:)), ...
    'Total_Sunk_Fiscal_BCurr',       sum(step_sunk_tot_mat(:)), ...
    'Total_Whipsaw_Excess_BCurr',    sum(whipsaw_excess_vec), ...
    'Total_WindDown_JobLoss_FTE',    sum(step_fte_mat(:)), ...
    'Total_Churn_Emig_Ratchet',      sum(step_churn_mat(:)));
end

function SA = eval_structural_era_anchors(era_ids, era_profiles, U_eras, common_prof)
nE = numel(era_ids);
debt_init_matched = zeros(1, nE);
debt_init_common  = zeros(1, nE);
g_ece1_matched    = zeros(1, nE);
q_akld_matched    = zeros(1, nE);
q_akld_common     = zeros(1, nE);

DS_com = Load_Empirical_Profile(common_prof);
P_com0 = Configure_Model_Params(struct('Profile_ID', common_prof), [], [], DS_com);
[pi_com0, z_com0] = build_vfi_exog_shocks(P_com0);
[PB_com, piB_com, ~, zB_com] = Compose_Policy_Bundle(P_com0, pi_com0, 'baseline_2023', struct(), z_com0);

for e = 1:nE
    prof_e = era_profiles{e};
    DS_m   = Load_Empirical_Profile(prof_e);
    P_m0   = Configure_Model_Params(struct('Profile_ID', prof_e), [], [], DS_m);
    [pi_m0, z_m0] = build_vfi_exog_shocks(P_m0);
    if strcmpi(prof_e, common_prof)
        [PB_m, piB_m, ~, zB_m] = Compose_Policy_Bundle(P_m0, pi_m0, 'baseline_2023', struct(), z_m0);
    else
        PB_m  = P_m0;
        piB_m = pi_m0;
        zB_m  = z_m0;
    end
    [P_me, ~] = Compose_Policy_Bundle(PB_m,   piB_m,   era_ids{e}, struct(), zB_m);
    [P_ce, ~] = Compose_Policy_Bundle(PB_com, piB_com, era_ids{e}, struct(), zB_com);
    [~] = U_eras;
    debt_init_matched(e) = P_me.Debt_to_GDP_Init;
    debt_init_common(e)  = P_ce.Debt_to_GDP_Init;
    g_ece1_matched(e)    = P_me.G_ECE_1;
    q_akld_matched(e)    = P_me.Q_reg.HH_Auckland;
    q_akld_common(e)     = P_ce.Q_reg.HH_Auckland;
end

SA = struct( ...
    'Debt_to_GDP_Init_Matched', debt_init_matched, ...
    'Debt_to_GDP_Init_Common',  debt_init_common, ...
    'G_ECE_1_Matched',          g_ece1_matched, ...
    'Q_Auckland_Matched',       q_akld_matched, ...
    'Q_Auckland_Common',        q_akld_common);
end

function [pi_z, z_grid] = build_vfi_exog_shocks(P)
% Builds VFI Toolkit PType-indexed exogenous shock structs (pi_z, z_grid) outside Params
% via Rouwenhorst AR(1) discretization, matching Solve_IGW_Baseline_SteadyState.m.
pi_z   = struct();
z_grid = struct();
for k = 1:numel(P.Regions)
    hh_type   = ['HH_',   P.Regions{k}];
    firm_type = ['Firm_', P.Regions{k}];
    [z_log, pi_z.(hh_type)] = discretizeAR1_Rouwenhorst( ...
        P.mu_z_reg_vec(k) * (1 - P.rho_z), P.rho_z, P.sigma_z_vec(k), P.n_z_pts);
    z_grid.(hh_type) = exp(z_log);
    p_up = P.p_zh_upgrade_vec(k);
    p_dn = P.p_zl_downgrade_v(k);
    pi_z.(firm_type) = [1 - p_up, p_up; p_dn, 1 - p_dn];
end
end

function v = get_opt_local(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = S.(fn);
else
    v = defv;
end
end

function s = get_str_field(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    s = strtrim(char(S.(fn)));
else
    s = defv;
end
end
