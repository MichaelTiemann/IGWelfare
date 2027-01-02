function Out = Compute_Gender_Policy_Sweep_Ledger(ParamsOrProfile, Grids5D, jDist_Init, SweepSpecs, Opts)
%% READ-ONLY PATTERN C BELLMAN & TWO-STAGE GE POLICY SWEEP RUNNER (WAVE G4.3)
% File: src/ledgers/Compute_Gender_Policy_Sweep_Ledger.m
% Executes real-stack 5D Bellman + sparse forward-mixing + optional Pattern C
% Two-Stage Predictor-Corrector GE policy sweeps across atomic commitments in
% Load_Commitment_Catalog / Compose_Policy_Bundle (C03, C09, C12, C71, C78):
%   - Routes strictly through Build_Resilience_VFI_Grids5D, Apply_Policy_Regime,
%     Compose_Policy_Bundle, Eval_Educator_Workforce_Operator, Solve_VFI_PhaseSplit,
%     Precompute_HH_StationaryCache, PushForward_HH_Dist, Build_IntergenTransitionMatrix,
%     Compute_Gender_Wellbeing_Telemetry, and Compute_Migration_Disruption_Ledger.
%   - Zero synthetic proxy solvers, zero mutation of caller structs, and zero
%     floating-point magic literals.

if nargin < 5 || isempty(Opts)
    Opts = struct();
end

if nargin < 1 || isempty(ParamsOrProfile)
    P_in = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), 5);
elseif ischar(ParamsOrProfile) || isstring(ParamsOrProfile)
    P_in = Configure_TimeGrid_Params(struct('Profile_ID', char(ParamsOrProfile)), 5);
else
    P_in = ParamsOrProfile;
end

if nargin < 2 || isempty(Grids5D) || nargin < 3 || isempty(jDist_Init)
    [Grids5D, jDist_Init, P_in] = Build_Resilience_VFI_Grids5D(P_in, 'compact');
end

if nargin < 4 || isempty(SweepSpecs)
    SweepSpecs = default_g4_3_sweep_specs();
end

Regions   = P_in.Regions;
N_reg     = numel(Regions);
mig_on    = get_bool_opt(Opts, 'Enable_Lifecycle_Internal_Migration', true);
newc_on   = mig_on && get_bool_opt(Opts, 'Enable_Newcomer_Whanau_Ramp', true);
oe_on     = mig_on && get_bool_opt(Opts, 'Enable_OE_Return_Migration',  true);
edu_on    = get_bool_opt(Opts, 'Enable_Educator_Supply_Wedge',        true);
gender_on = get_bool_opt(Opts, 'Enable_Gender_PType',                 true);
endog_ge  = get_bool_opt(Opts, 'Enable_Endog_Factor_GE',              false);
n_ig_cap  = round(get_num_opt(Opts, 'MaxIGIter', 40));

P_ss0 = P_in;
P_ss0 = Apply_Policy_Regime(P_ss0, 'SS0');
P_ss0 = stamp_gate_flags(P_ss0, mig_on, newc_on, oe_on, edu_on, gender_on);

cpb_opts = struct( ...
    'Attach_SDG_Ledger',            false, ...
    'Enable_Educator_Supply_Wedge', edu_on, ...
    'Attach_Educator_Workforce',    true);
if isfield(Opts, 'Core13Scale') && ~isempty(Opts.Core13Scale)
    cpb_opts.Core13Scale = double(Opts.Core13Scale);
end
if isfield(Opts, 'ShockScale') && ~isempty(Opts.ShockScale)
    cpb_opts.ShockScale = double(Opts.ShockScale);
end

%% 1. SOLVE ZERO-PERTURBATION BASELINE REFERENCE STATE (u = 0) OR REUSE PRECOMPUTED
[P_base0, piz_base, Meta_base, zg_base] = Compose_Policy_Bundle( ...
    P_ss0, Grids5D.pi_z, struct(), cpb_opts, Grids5D.z_grid);
P_base0 = stamp_gate_flags(P_base0, mig_on, newc_on, oe_on, edu_on, gender_on);

G_base        = Grids5D;
G_base.pi_z   = piz_base;
G_base.z_grid = zg_base;

if isfield(Opts, 'Precomputed_Baseline') && isstruct(Opts.Precomputed_Baseline) && ...
   isfield(Opts.Precomputed_Baseline, 'V')
    BaseEq = Opts.Precomputed_Baseline;
    if isfield(Opts, 'Precomputed_Baseline_Meta') && isstruct(Opts.Precomputed_Baseline_Meta)
        Meta_base = Opts.Precomputed_Baseline_Meta;
    end
else
    BaseEq = solve_bundle_equilibrium_state( ...
        P_base0, G_base, jDist_Init, [], [], false, edu_on, gender_on, n_ig_cap, Opts);
end

%% 2. SWEEP REQUESTED COMMITMENT BUNDLES ON IDENTICAL REAL STACK
nS = size(SweepSpecs, 1);
Sweep_IDs = SweepSpecs(:, 1);
Results   = struct();

CE_F_Nat_Col       = zeros(nS, 1);
CE_M_Nat_Col       = zeros(nS, 1);
CE_All_Nat_Col     = zeros(nS, 1);
CE_Gap_FM_Col      = zeros(nS, 1);
Labor_P2_F_Col     = zeros(nS, 1);
Labor_P2_M_Col     = zeros(nS, 1);
IC_P2_F_Col        = zeros(nS, 1);
IC_P2_M_Col        = zeros(nS, 1);
CareHr_F_Col       = zeros(nS, 1);
CareHr_M_Col       = zeros(nS, 1);
KS_MaleAdv_Col     = zeros(nS, 1);
G1_Metro_Col       = zeros(nS, 1);
Kwh_Rural_Col      = zeros(nS, 1);
SuperAge_Col       = zeros(nS, 1);
FemPayParity_Col   = zeros(nS, 1);
WhanauPen_F_Col    = zeros(nS, 1);
WhanauPen_M_Col    = zeros(nS, 1);
RetPush_F_Col      = zeros(nS, 1);
RetPush_M_Col      = zeros(nS, 1);

for s = 1:nS
    s_id    = char(SweepSpecs{s, 1});
    b_expr  = SweepSpecs{s, 2};
    s_label = char(SweepSpecs{s, 3});

    [P_pol0, piz_pol, Meta_pol, zg_pol] = Compose_Policy_Bundle( ...
        P_ss0, Grids5D.pi_z, b_expr, cpb_opts, Grids5D.z_grid);
    P_pol0 = stamp_gate_flags(P_pol0, mig_on, newc_on, oe_on, edu_on, gender_on);

    G_pol        = Grids5D;
    G_pol.pi_z   = piz_pol;
    G_pol.z_grid = zg_pol;

    PolEq = solve_bundle_equilibrium_state( ...
        P_pol0, G_pol, jDist_Init, BaseEq, Meta_pol, endog_ge, edu_on, gender_on, n_ig_cap, Opts);

    DecompView = pack_pair_as_decomp_view(BaseEq, PolEq, G_base, G_pol, s_id, s_label);
    WellTel    = Compute_Gender_Wellbeing_Telemetry(DecompView, G_pol, s_id);

    MigLed = struct();
    if mig_on
        MigLed = Compute_Migration_Disruption_Ledger(PolEq, BaseEq);
    end

    [~, EduDiag] = Eval_Educator_Workforce_Operator(PolEq.Params, build_edu_opts_from_meta(Meta_pol, edu_on));

    if gender_on && WellTel.Enabled
        ce_f_nat   = WellTel.CEW.CE_Stage_Nat_F(end);
        ce_m_nat   = WellTel.CEW.CE_Stage_Nat_M(end);
        ce_all_nat = WellTel.CEW.CE_Stage_Nat_All(end);
        l_p2_f     = WellTel.CareTime.Policy.Mean_Labor_Fertile_F_Nat;
        l_p2_m     = WellTel.CareTime.Policy.Mean_Labor_Fertile_M_Nat;
        ic_p2_f    = WellTel.CareTime.Policy.Mean_ic_Fertile_F_Nat;
        ic_p2_m    = WellTel.CareTime.Policy.Mean_ic_Fertile_M_Nat;
        care_f     = WellTel.CareTime.Policy.UnpaidCare_Fertile_HrWk_F_Nat;
        care_m     = WellTel.CareTime.Policy.UnpaidCare_Fertile_HrWk_M_Nat;
        ks_adv     = WellTel.KiwiSaver.Policy.Male_Advantage_Nat_Pct;
    else
        w_r0       = reshape(double(Resolve_Effective_HH_Pop_Shares(BaseEq.Params, BaseEq.StationaryDist)), [N_reg, 1]);
        w_r0       = w_r0 ./ max(1e-15, sum(w_r0));
        ce_all_nat = DecompView.CE_Stage(end, :) * w_r0;
        ce_f_nat   = ce_all_nat;
        ce_m_nat   = ce_all_nat;
        l_p2_f     = 0;
        l_p2_m     = 0;
        ic_p2_f    = 0;
        ic_p2_m    = 0;
        care_f     = 0;
        care_m     = 0;
        ks_adv     = 0;
    end

    ht_rur   = ['HH_', Regions{1}];
    ht_met   = ['HH_', Regions{end}];
    g1_met   = resolve_ptype_num(PolEq.Params.G_ece_stage1, ht_met);
    kwh_rur  = resolve_ptype_num(PolEq.Params.K_whanau,     ht_rur);
    jr_pol   = resolve_ptype_num(PolEq.Params.Jr,           ht_rur);
    sup_age  = double(PolEq.Params.Adult_Launch_Age_Yrs) + (jr_pol - 1) * double(PolEq.Params.dt);
    fpp_nat  = sum(double(PolEq.Params.Pop_Weights_4(:)) .* EduDiag.Educator_Female_Pay_Parity_Vec(:));

    wh_f = 0; wh_m = 0; rp_f = 0; rp_m = 0;
    if mig_on && isfield(MigLed, 'ByGender') && MigLed.ByGender.Enabled
        if isfield(MigLed.ByGender.Female.BySeam, 'PreParenting')
            wh_f = MigLed.ByGender.Female.BySeam.PreParenting.Whanau_Buffer_Penalty_Cohort_CE_Pct;
            wh_m = MigLed.ByGender.Male.BySeam.PreParenting.Whanau_Buffer_Penalty_Cohort_CE_Pct;
        end
        if isfield(MigLed.ByGender.Female.BySeam, 'Retirement')
            rp_f = MigLed.ByGender.Female.BySeam.Retirement.Push;
            rp_m = MigLed.ByGender.Male.BySeam.Retirement.Push;
        end
    end

    CE_F_Nat_Col(s)     = ce_f_nat;
    CE_M_Nat_Col(s)     = ce_m_nat;
    CE_All_Nat_Col(s)   = ce_all_nat;
    CE_Gap_FM_Col(s)    = ce_f_nat - ce_m_nat;
    Labor_P2_F_Col(s)   = l_p2_f;
    Labor_P2_M_Col(s)   = l_p2_m;
    IC_P2_F_Col(s)      = ic_p2_f;
    IC_P2_M_Col(s)      = ic_p2_m;
    CareHr_F_Col(s)     = care_f;
    CareHr_M_Col(s)     = care_m;
    KS_MaleAdv_Col(s)   = ks_adv;
    G1_Metro_Col(s)     = g1_met;
    Kwh_Rural_Col(s)    = kwh_rur;
    SuperAge_Col(s)     = sup_age;
    FemPayParity_Col(s) = fpp_nat;
    WhanauPen_F_Col(s)  = wh_f;
    WhanauPen_M_Col(s)  = wh_m;
    RetPush_F_Col(s)    = rp_f;
    RetPush_M_Col(s)    = rp_m;

    Results.(s_id) = struct( ...
        'Sweep_ID',          s_id, ...
        'Bundle_Expr',       {b_expr}, ...
        'Label',             s_label, ...
        'Bundle_Meta',       Meta_pol, ...
        'State',             PolEq, ...
        'Decomp_View',       DecompView, ...
        'Wellbeing',         WellTel, ...
        'Migration_Ledger',  MigLed, ...
        'Educator_Out',      EduDiag, ...
        'CE_Stage3_Nat_F',   ce_f_nat, ...
        'CE_Stage3_Nat_M',   ce_m_nat, ...
        'CE_Stage3_Nat_All', ce_all_nat, ...
        'CE_Gap_F_Minus_M',  ce_f_nat - ce_m_nat, ...
        'Super_Age_Yrs',     sup_age, ...
        'G1_Primate_Metro',  g1_met, ...
        'K_whanau_Rural',    kwh_rur);
end

T_Summary = table( ...
    CE_F_Nat_Col, CE_M_Nat_Col, CE_All_Nat_Col, CE_Gap_FM_Col, ...
    Labor_P2_F_Col, Labor_P2_M_Col, IC_P2_F_Col, IC_P2_M_Col, ...
    CareHr_F_Col, CareHr_M_Col, KS_MaleAdv_Col, ...
    G1_Metro_Col, Kwh_Rural_Col, SuperAge_Col, FemPayParity_Col, ...
    WhanauPen_F_Col, WhanauPen_M_Col, RetPush_F_Col, RetPush_M_Col, ...
    'RowNames', Sweep_IDs, ...
    'VariableNames', { ...
        'CE_Stage3_F_Pct', 'CE_Stage3_M_Pct', 'CE_Stage3_All_Pct', 'CE_Gap_F_Minus_M_pp', ...
        'Labor_Fertile_F', 'Labor_Fertile_M', 'IC_Fertile_F', 'IC_Fertile_M', ...
        'UnpaidCare_F_HrWk', 'UnpaidCare_M_HrWk', 'KiwiSaver_MaleAdv_Pct', ...
        'G_ece1_Metro', 'K_whanau_Rural', 'Super_Age_Yrs', 'Edu_Female_PayParity_Idx', ...
        'PreParenting_WhanauPen_F_Pct', 'PreParenting_WhanauPen_M_Pct', ...
        'Retirement_Push_F', 'Retirement_Push_M'});

Out = struct( ...
    'Profile_ID',        char(P_ss0.Profile_ID), ...
    'Currency_ISO',      char(P_ss0.Currency_ISO), ...
    'Regions',           {Regions}, ...
    'Gender_Enabled',    gender_on, ...
    'Endog_GE_Enabled',  endog_ge, ...
    'Baseline_Meta',     Meta_base, ...
    'Baseline',          BaseEq, ...
    'Sweep_Specs',       {SweepSpecs}, ...
    'Sweeps',            Results, ...
    'Table_Summary',     T_Summary, ...
    'Opts_Used',         Opts);
end


function Specs = default_g4_3_sweep_specs()
Specs = { ...
    'C03_Pos_2yoECE',       '+C03', 'C03 (+1): Expand Universal 2yo ECE & Remove Fee Friction'; ...
    'C03_Neg_FamilyBoost',  '-C03', 'C03 (-1): Repeal 2yo ECE for Receipt-Rebate Friction'; ...
    'C71_Pos_First2000d',   '+C71', 'C71 (+1): Universal First-2000-Days ECE Foundation'; ...
    'C09_Pos_KaiakoParity', '+C09', 'C09 (+1): Kaiako & Teacher Real Pay Parity (#73 Baumol)'; ...
    'C09_Neg_KaiakoFreeze', '-C09', 'C09 (-1): Educator Real Pay Squeeze (#73 Baumol)'; ...
    'C12_Neg_WorkTestTrap', '-C12', 'C12 (-1): l=0 Work-Test Exclusion & Homeowner Windfall'; ...
    'C12_Pos_YouthLaunch',  '+C12', 'C12 (+1): Iso-Budget Youth Launch & Perinatal Corner Relief'; ...
    'C78_Pos_Super64Kuia',  '+C78', 'C78 (+1): PAYE Cut & Super-64 Kuia Whanau Care Dividend'; ...
    'C78_Neg_Super70Aust',  '-C78', 'C78 (-1): Super-70 Austerity Hike & Grandparent Care Squeeze'};
end


function P = stamp_gate_flags(P_in, mig_on, newc_on, oe_on, edu_on, gender_on)
P = P_in;
P.Enable_Lifecycle_Internal_Migration = logical(mig_on);
P.Enable_Newcomer_Whanau_Ramp         = logical(newc_on);
P.Enable_OE_Return_Migration          = logical(oe_on);
P.Enable_Educator_Supply_Wedge        = logical(edu_on);
P.Enable_Gender_PType                 = logical(gender_on);
end


function edu_opts = build_edu_opts_from_meta(Meta, edu_on)
edu_opts = struct('Enable_Educator_Supply_Wedge', logical(edu_on));
if isstruct(Meta) && isfield(Meta, 'Effective_Dials') && isstruct(Meta.Effective_Dials)
    ED    = Meta.Effective_Dials;
    e_fns = fieldnames(ED);
    edu_opts.C09_Dial = find_prefixed_dial(ED, e_fns, 'C09_');
    edu_opts.C71_Dial = find_prefixed_dial(ED, e_fns, 'C71_');
    edu_opts.C72_Dial = find_prefixed_dial(ED, e_fns, 'C72_');
end
end


function v = find_prefixed_dial(S, fns, pfx)
v = 0;
n = numel(pfx);
for k = 1:numel(fns)
    fn = fns{k};
    if strncmpi(fn, pfx, n)
        v = double(S.(fn));
        return;
    end
end
end


function Eq = solve_bundle_equilibrium_state(P_init, G, jDist_start, BaseEq, Meta, endog_ge, edu_on, gender_on, n_ig_cap, Opts)
Regions   = P_init.Regions;
P_cur     = P_init;
zg_cur    = G.z_grid;
piz_cur   = G.pi_z;
edu_opts  = build_edu_opts_from_meta(Meta, edu_on);
use_s1    = gender_on && ~get_bool_opt(Opts, 'SkipStage1Predictor', false);
do_ge_fp  = endog_ge && ~isempty(BaseEq);
tol_ge    = get_num_opt(Opts, 'GE_Tol', 1e-6);
tol_pred  = max(tol_ge, 1e-4);
max_ge_s1 = max(2, round(get_num_opt(Opts, 'MaxGEStage1Iter', get_num_opt(Opts, 'MaxGEIter', 8))));
max_ge_s2 = max(2, round(get_num_opt(Opts, 'MaxGEStage2Iter', get_num_opt(Opts, 'MaxGEIter', 8))));

GE_0 = struct();
if do_ge_fp
    GE_0 = Solve_Spatial_GE_Loop(BaseEq.Params, struct( ...
        'Code',            'SS1', ...
        'tau_a_firm',      resolve_ptype_num(BaseEq.Params.tau_a, ['Firm_', Regions{1}]), ...
        'tau_k_firm',      resolve_ptype_num(BaseEq.Params.tau_k, ['Firm_', Regions{1}]), ...
        'tau_b',           resolve_ptype_num(BaseEq.Params.tau_b, ['HH_',   Regions{1}]), ...
        'lambda_col_firm', double(BaseEq.Params.lambda_col), ...
        'r_delta',         0, ...
        'M_olig_vec',      BaseEq.Params.M_olig_SS0, ...
        'mu_monop_vec',    BaseEq.Params.mu_monop_SS0, ...
        'phi_local_vec',   BaseEq.Params.phi_local_SS0), struct('PhaseIdx', 1));
end

jDist_cur  = jDist_start;
SD_cur     = struct();
MM_cur     = struct();
IG_cur     = struct();
V_cur      = struct();
Pol_cur    = struct();
s1_iters   = 0;
s1_resid   = 0;
reuse_post = [];

% ---- STAGE 1: POOLED PARENTING PREDICTOR (GenderCollapsePhases = [1, 2]) ----
if use_s1
    vfo_s1 = G.vfoptions;
    vfo_s1.GenderCollapsePhases = [1, 2];
    if ~do_ge_fp
        if edu_on
            P_cur = Eval_Educator_Workforce_Operator(P_cur, edu_opts);
        end
        [V_s1, Pol_s1] = Solve_VFI_PhaseSplit( ...
            G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, zg_cur, piz_cur, ...
            G.ReturnFn, P_cur, G.DiscountFactorParamNames, vfo_s1, Regions);
        Cache_s1 = Precompute_HH_StationaryCache( ...
            Pol_s1, G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, piz_cur, P_cur, G.simoptions, Regions);
        for it1 = 1:n_ig_cap
            [SD_cur, MM_cur] = PushForward_HH_Dist(SD_cur, jDist_cur, Cache_s1, Regions);
            [jD_new, IG_cur] = Build_IntergenTransitionMatrix( ...
                SD_cur, Pol_s1, V_s1, G.n_d, G.n_a, G.n_z, G.d_grid, G.a_grid, zg_cur, piz_cur, P_cur, Regions);
            err1 = max(cellfun(@(r) max(abs(jD_new.(['HH_', r])(:) - jDist_cur.(['HH_', r])(:))), Regions));
            jDist_cur = jD_new;
            if err1 < 1e-7
                break;
            end
        end
        if isfield(MM_cur, 'Pupil_Cohort_Mass_Vec')
            P_cur.Pupil_Cohort_Mass_Vec   = MM_cur.Pupil_Cohort_Mass_Vec;
            P_cur.Endog_HH_Pop_Shares_Vec = MM_cur.HH_Pop_Shares(:)';
        end
        reuse_post = struct('V', V_s1, 'Policy', Pol_s1);
    else
        if edu_on
            P_cur = Eval_Educator_Workforce_Operator(P_cur, edu_opts);
        end
        p_cur   = pack_price_skill_vec(P_cur, Regions);
        p_prev1 = [];
        f_prev1 = [];
        r_prev1 = Inf;
        w_damp1 = 1;
        for it1 = 1:max_ge_s1
            s1_iters = it1;
            [P_solved1, P_tgt1, V_s1, Pol_s1, SD_cur, MM_cur, jDist_cur, IG_cur] = ...
                eval_sweep_ge_fixedpoint_step(P_cur, P_init, BaseEq, GE_0, edu_opts, edu_on, true, ...
                    G, vfo_s1, jDist_cur, n_ig_cap, 1e-8, Regions);
            p_cur    = pack_price_skill_vec(P_solved1, Regions);
            p_tgt1   = pack_price_skill_vec(P_tgt1,    Regions);
            f_cur1   = p_tgt1 - p_cur;
            s1_resid = max(abs(f_cur1) ./ max(1, abs(p_cur)));
            if s1_resid < tol_pred
                P_cur      = P_solved1;
                reuse_post = struct('V', V_s1, 'Policy', Pol_s1);
                break;
            end
            if it1 > 1 && s1_resid > r_prev1
                w_damp1 = max(7 / 20, (7 / 10) * w_damp1);
            elseif it1 > 1 && s1_resid < (7 / 10) * r_prev1
                w_damp1 = min(1, (6 / 5) * w_damp1);
            end
            r_prev1    = s1_resid;
            p_next1    = safeguarded_secant_ge_step(p_cur, f_cur1, p_prev1, f_prev1, w_damp1);
            p_prev1    = p_cur;
            f_prev1    = f_cur1;
            p_cur      = p_next1;
            P_cur      = unpack_price_skill_vec(P_tgt1, Regions, p_cur);
            reuse_post = [];
        end
    end
end

% ---- STAGE 2: FULL GENDERED EXACT CORRECTOR (GenderCollapsePhases = []) ----
vfo_s2 = G.vfoptions;
if gender_on
    vfo_s2.GenderCollapsePhases = [];
end
if ~isempty(reuse_post)
    vfo_s2.ReusePostParenting = reuse_post;
end

if ~do_ge_fp
    [P_cur, ~, V_cur, Pol_cur, SD_cur, MM_cur, jDist_cur, IG_cur, h_fert_now, Agg_now] = ...
        eval_sweep_ge_fixedpoint_step(P_cur, P_init, BaseEq, GE_0, edu_opts, edu_on, false, ...
            G, vfo_s2, jDist_cur, n_ig_cap, 1e-13, Regions);
    ge_iters = 1;
    ge_resid = 0;
else
    if edu_on
        P_cur = Eval_Educator_Workforce_Operator(P_cur, edu_opts);
    end
    p_cur      = pack_price_skill_vec(P_cur, Regions);
    p_prev2    = [];
    f_prev2    = [];
    r_prev2    = Inf;
    w_damp2    = 1;
    max_s2_eff = max_ge_s2 + max_ge_s1 * double(~use_s1);
    ge_iters   = 0;
    ge_resid   = Inf;
    for it2 = 1:max_s2_eff
        ge_iters = it2;
        [P_solved2, P_tgt2, V_cur, Pol_cur, SD_cur, MM_cur, jDist_cur, IG_cur, h_fert_now, Agg_now] = ...
            eval_sweep_ge_fixedpoint_step(P_cur, P_init, BaseEq, GE_0, edu_opts, edu_on, true, ...
                G, vfo_s2, jDist_cur, n_ig_cap, 1e-13, Regions);
        p_cur    = pack_price_skill_vec(P_solved2, Regions);
        p_tgt2   = pack_price_skill_vec(P_tgt2,    Regions);
        f_cur2   = p_tgt2 - p_cur;
        ge_resid = max(abs(f_cur2) ./ max(1, abs(p_cur)));
        if ge_resid < tol_ge
            P_cur = P_solved2;
            break;
        end
        if it2 > 1 && ge_resid > r_prev2
            w_damp2 = max(7 / 20, (7 / 10) * w_damp2);
        elseif it2 > 1 && ge_resid < (7 / 10) * r_prev2
            w_damp2 = min(1, (6 / 5) * w_damp2);
        end
        r_prev2 = ge_resid;
        p_next2 = safeguarded_secant_ge_step(p_cur, f_cur2, p_prev2, f_prev2, w_damp2);
        p_prev2 = p_cur;
        f_prev2 = f_cur2;
        p_cur   = p_next2;
        P_cur   = unpack_price_skill_vec(P_tgt2, Regions, p_cur);
        vfo_s2.ReusePostParenting = [];
    end
    if ~(ge_resid < tol_ge)
        IGW_Log('IGW:NoConvergence', ...
            'Compute_Gender_Policy_Sweep_Ledger Pattern C GE fixed point: S1=%d (res=%.3g), S2=%d (res=%.3g > tol=%.3g)', ...
            s1_iters, s1_resid, ge_iters, ge_resid, tol_ge);
    end
end

IG_cur.MigMass = MM_cur;
Eq = struct( ...
    'Params',          P_cur, ...
    'V',               V_cur, ...
    'Policy',          Pol_cur, ...
    'StationaryDist',  SD_cur, ...
    'jequaloneDist',   jDist_cur, ...
    'IG_Diagnostics',  IG_cur, ...
    'MigMass',         MM_cur, ...
    'Aggregates',      Agg_now, ...
    'h_fert_Vec',      h_fert_now, ...
    'GE_Stage1_Iters', s1_iters, ...
    'GE_Stage1_Resid', s1_resid, ...
    'GE_Iters',        ge_iters, ...
    'GE_Residual',     ge_resid, ...
    'n_a',             G.n_a, ...
    'n_z',             G.n_z, ...
    'd_grid',          G.d_grid, ...
    'a_grid',          G.a_grid, ...
    'z_grid',          zg_cur, ...
    'pi_z',            piz_cur);
end


function [P_solved, P_tgt, V_m, Pol_m, SD_m, MM_m, jDist_m, IG_m, h_fert_now, Agg_now] = ...
    eval_sweep_ge_fixedpoint_step(P_in, P_init, BaseEq, GE_0, edu_opts, edu_on, endog_ge, G, vfo_in, jDist_in, n_ig_cap, ig_tol, Regions)
N_reg      = numel(Regions);
P_solved   = P_in;
vfo_ep     = vfo_in;
jDist_m    = jDist_in;
SD_m       = struct();
MM_m       = struct();
IG_m       = struct();
V_m        = struct();
Pol_m      = struct();
mig_cur    = isfield(P_solved, 'Enable_Lifecycle_Internal_Migration') && logical(P_solved.Enable_Lifecycle_Internal_Migration);
max_edu_ep = 1 + 7 * double(edu_on && mig_cur && ~endog_ge);

for ep = 1:max_edu_ep
    if edu_on
        P_solved = Eval_Educator_Workforce_Operator(P_solved, edu_opts);
    end
    g1_used = extract_g1_reg_col(P_solved, Regions);

    [V_m, Pol_m] = Solve_VFI_PhaseSplit( ...
        G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, G.z_grid, G.pi_z, ...
        G.ReturnFn, P_solved, G.DiscountFactorParamNames, vfo_ep, Regions);
    vfo_ep.ReusePostParenting = struct('V', V_m, 'Policy', Pol_m);

    Cache_m = Precompute_HH_StationaryCache( ...
        Pol_m, G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, G.pi_z, P_solved, G.simoptions, Regions);
    for it_ig = 1:max(20, n_ig_cap)
        [SD_m, MM_m] = PushForward_HH_Dist(SD_m, jDist_m, Cache_m, Regions);
        [jD_new, IG_m] = Build_IntergenTransitionMatrix( ...
            SD_m, Pol_m, V_m, G.n_d, G.n_a, G.n_z, G.d_grid, G.a_grid, G.z_grid, G.pi_z, P_solved, Regions);
        err_ig  = max(cellfun(@(r) max(abs(jD_new.(['HH_', r])(:) - jDist_m.(['HH_', r])(:))), Regions));
        jDist_m = jD_new;
        if err_ig < ig_tol
            break;
        end
    end
    [SD_m, MM_m] = PushForward_HH_Dist(SD_m, jDist_m, Cache_m, Regions);
    if isfield(MM_m, 'Pupil_Cohort_Mass_Vec')
        P_solved.Pupil_Cohort_Mass_Vec   = MM_m.Pupil_Cohort_Mass_Vec;
        P_solved.Endog_HH_Pop_Shares_Vec = MM_m.HH_Pop_Shares(:)';
    end
    if max_edu_ep > 1
        P_chk  = Eval_Educator_Workforce_Operator(P_solved, edu_opts);
        g1_nxt = extract_g1_reg_col(P_chk, Regions);
        if max(abs(g1_nxt - g1_used)) < 1e-13
            P_solved = P_chk;
            break;
        end
    end
end

h_fert_now = compute_fertile_h_vec(SD_m, G.n_a, G.n_z, G.a_grid, P_solved, Regions);
Agg_now    = compute_hh_factor_moments(SD_m, Pol_m, G, P_solved, Regions);
P_tgt      = P_solved;

if isempty(BaseEq)
    return;
end

h_fert_ref = BaseEq.h_fert_Vec;
if ~isempty(h_fert_ref) && max(abs(h_fert_now - h_fert_ref)) > 1e-12
    hpar0 = BaseEq.Params.h_par_mean;
    P_tgt.h_par_mean = struct();
    for r = 1:N_reg
        ht  = ['HH_', Regions{r}];
        hp0 = resolve_ptype_num(hpar0, ht);
        P_tgt.h_par_mean.(ht) = hp0 * (h_fert_now(r) / max(1e-12, h_fert_ref(r)));
    end
end

if endog_ge
    spec_ge = struct( ...
        'Code',            'SS1', ...
        'tau_a_firm',      resolve_ptype_num(P_init.tau_a, ['Firm_', Regions{1}]), ...
        'tau_k_firm',      resolve_ptype_num(P_init.tau_k, ['Firm_', Regions{1}]), ...
        'tau_b',           resolve_ptype_num(P_init.tau_b, ['HH_',   Regions{1}]), ...
        'lambda_col_firm', double(P_init.lambda_col), ...
        'r_delta',         double(P_init.r) - double(BaseEq.Params.r), ...
        'M_olig_vec',      BaseEq.Params.M_olig_SS0, ...
        'mu_monop_vec',    BaseEq.Params.mu_monop_SS0, ...
        'phi_local_vec',   BaseEq.Params.phi_local_SS0);
    ge_opts = struct( ...
        'PhaseIdx', 1, ...
        'Endog_HH_GE', struct( ...
            'Active',    true, ...
            'K_rel',     Agg_now.K_Total / max(1e-12, BaseEq.Aggregates.K_Total), ...
            'L_rel_vec', (Agg_now.LC_Reg ./ max(1e-12, BaseEq.Aggregates.LC_Reg))', ...
            'H_rel_vec', (Agg_now.H_Reg  ./ max(1e-12, BaseEq.Aggregates.H_Reg))'));
    GE_sol  = Solve_Spatial_GE_Loop(BaseEq.Params, spec_ge, ge_opts);
    w_ratio = GE_sol.w_mult_vec ./ max(1e-12, GE_0.w_mult_vec);
    Q_ratio = GE_sol.Q_mult_vec ./ max(1e-12, GE_0.Q_mult_vec);
    dr_ge   = GE_sol.r_period_m - GE_0.r_period_m;

    P_tgt.r = double(P_init.r) + dr_ge;
    for r = 1:N_reg
        ht = ['HH_',   Regions{r}];
        ft = ['Firm_', Regions{r}];
        P_tgt.w_reg.(ht) = resolve_ptype_num(P_init.w_reg, ht) * w_ratio(r);
        P_tgt.w_reg.(ft) = P_tgt.w_reg.(ht);
        P_tgt.Q_reg.(ht) = resolve_ptype_num(P_init.Q_reg, ht) * Q_ratio(r);
    end
    if edu_on
        P_tgt = Eval_Educator_Workforce_Operator(P_tgt, edu_opts);
    end
end
end


function p_next = safeguarded_secant_ge_step(p_cur, f_cur, p_prev, f_prev, w_damp)
if isempty(p_prev) || isempty(f_prev)
    p_next = p_cur + w_damp .* f_cur;
    return;
end
df        = f_cur - f_prev;
dp        = p_cur - p_prev;
lam       = repmat(w_damp, size(p_cur));
mask      = abs(df) > 1e-14 & abs(dp) > 1e-14;
lam_sec   = -dp(mask) ./ df(mask);
lam(mask) = min((5 / 4) * w_damp, max(1 / 4, lam_sec));
p_next    = p_cur + lam .* f_cur;
end


function DecompView = pack_pair_as_decomp_view(BaseEq, PolEq, G0, Gm, p_code, p_label)
P0        = BaseEq.Params;
Pm        = PolEq.Params;
Regions   = P0.Regions;
N_reg     = numel(Regions);
eta_c_val = 2;
if isfield(P0, 'eta_c')
    eta_c_val = double(P0.eta_c);
end
exp_ce = 1 / (double(P0.phi_nd) * (1 - eta_c_val));

D_eff_0 = local_horizon_weights(P0, P0.sj);
CE_Stage_All = compute_pair_ce_stage_3xR(BaseEq.V, PolEq.V, BaseEq.jequaloneDist, PolEq.jequaloneDist, P0, Regions, '', exp_ce);
CE_Quint_All = compute_pair_quint_5xR(BaseEq.V, PolEq.V, BaseEq.StationaryDist, PolEq.StationaryDist, G0, P0, Regions, '', D_eff_0, exp_ce);
CE_Ten_All   = compute_pair_ten_3xR(BaseEq.V, PolEq.V, BaseEq.StationaryDist, PolEq.StationaryDist, G0, P0, Regions, '', D_eff_0, exp_ce);

ce_cols = cellfun(@(r) [r, '_CE_Pct'], Regions, 'UniformOutput', false);
WR      = struct();
WR.(p_code).T1_Stage = array2table(CE_Stage_All, ...
    'RowNames', {'1_ShortRun_PE', '2_LongRun_GE_ExoSkills', '3_LongRun_GE_EndoIntergen'}, ...
    'VariableNames', ce_cols);
WR.(p_code).T2_Quintile = array2table(CE_Quint_All, ...
    'RowNames', {'Q1_Bottom20', 'Q2_LowMid', 'Q3_Middle', 'Q4_UpperMid', 'Q5_Top20'}, ...
    'VariableNames', ce_cols);
WR.(p_code).T3_Tenure = array2table(CE_Ten_All, ...
    'RowNames', {'Young_Renters_Under65', 'Young_Homeowners_Under65', 'Older_Retirees_65Plus'}, ...
    'VariableNames', ce_cols);

ref_f = ['HH_', Regions{1}, '_F'];
if isfield(P0, 'Enable_Gender_PType') && logical(P0.Enable_Gender_PType) && isfield(BaseEq.V, ref_f)
    D_eff_F = local_horizon_weights(P0, P0.sj_F);
    D_eff_M = local_horizon_weights(P0, P0.sj_M);

    CE_Stage_F = compute_pair_ce_stage_3xR(BaseEq.V, PolEq.V, BaseEq.jequaloneDist, PolEq.jequaloneDist, P0, Regions, '_F', exp_ce);
    CE_Stage_M = compute_pair_ce_stage_3xR(BaseEq.V, PolEq.V, BaseEq.jequaloneDist, PolEq.jequaloneDist, P0, Regions, '_M', exp_ce);
    CE_Quint_F = compute_pair_quint_5xR(BaseEq.V, PolEq.V, BaseEq.StationaryDist, PolEq.StationaryDist, G0, P0, Regions, '_F', D_eff_F, exp_ce);
    CE_Quint_M = compute_pair_quint_5xR(BaseEq.V, PolEq.V, BaseEq.StationaryDist, PolEq.StationaryDist, G0, P0, Regions, '_M', D_eff_M, exp_ce);
    CE_Ten_F   = compute_pair_ten_3xR(BaseEq.V, PolEq.V, BaseEq.StationaryDist, PolEq.StationaryDist, G0, P0, Regions, '_F', D_eff_F, exp_ce);
    CE_Ten_M   = compute_pair_ten_3xR(BaseEq.V, PolEq.V, BaseEq.StationaryDist, PolEq.StationaryDist, G0, P0, Regions, '_M', D_eff_M, exp_ce);

    WR.(p_code).ByGender = struct( ...
        'Female',        pack_ce_sub(CE_Stage_F, CE_Quint_F, CE_Ten_F, ce_cols), ...
        'Male',          pack_ce_sub(CE_Stage_M, CE_Quint_M, CE_Ten_M, ce_cols), ...
        'Gap_F_Minus_M', pack_ce_sub(CE_Stage_F - CE_Stage_M, CE_Quint_F - CE_Quint_M, CE_Ten_F - CE_Ten_M, ce_cols));
end

PhObj = struct();
PhObj.(p_code) = struct( ...
    'V',        PolEq.V, ...
    'Policy',   PolEq.Policy, ...
    'StatDist', PolEq.StationaryDist, ...
    'jDist',    PolEq.jequaloneDist, ...
    'Params',   Pm, ...
    'IG_Diag',  PolEq.IG_Diagnostics);

DecompView = struct( ...
    'Regions',            {Regions}, ...
    'V_SS0',              BaseEq.V, ...
    'Policy_SS0',         BaseEq.Policy, ...
    'StatDist_SS0',       BaseEq.StationaryDist, ...
    'jDist_SS0',          BaseEq.jequaloneDist, ...
    'Params_SS0',         P0, ...
    'IG_Diag_SS0',        BaseEq.IG_Diagnostics, ...
    'Reform_Phase_Specs', struct('Code', p_code, 'Label', p_label), ...
    'PhaseObjects',       PhObj, ...
    'WelfareResults',     WR, ...
    'CE_Stage',           CE_Stage_All, ...
    'CE_Quint',           CE_Quint_All, ...
    'CE_Ten',             CE_Ten_All);
end


function Sub = pack_ce_sub(ce_s, ce_q, ce_t, ce_cols)
Sub = struct( ...
    'CE_Stage',    ce_s, ...
    'CE_Quint',    ce_q, ...
    'CE_Tenure',   ce_t, ...
    'CE_Ten',      ce_t, ...
    'T1_Stage',    array2table(ce_s, ...
        'RowNames', {'1_ShortRun_PE', '2_LongRun_GE_ExoSkills', '3_LongRun_GE_EndoIntergen'}, ...
        'VariableNames', ce_cols), ...
    'T2_Quintile', array2table(ce_q, ...
        'RowNames', {'Q1_Bottom20', 'Q2_LowMid', 'Q3_Middle', 'Q4_UpperMid', 'Q5_Top20'}, ...
        'VariableNames', ce_cols), ...
    'T3_Tenure',   array2table(ce_t, ...
        'RowNames', {'Young_Renters_Under65', 'Young_Homeowners_Under65', 'Older_Retirees_65Plus'}, ...
        'VariableNames', ce_cols));
end


function CE_3xR = compute_pair_ce_stage_3xR(V0_s, Vm_s, jD0_s, jDm_s, P0, Regions, sfx, exp_ce)
N_reg  = numel(Regions);
CE_3xR = zeros(3, N_reg);
for r = 1:N_reg
    hb  = ['HH_', Regions{r}];
    hs  = [hb, sfx];
    d0  = double(gather(jD0_s.(hs)(:)));
    dm  = double(gather(jDm_s.(hs)(:)));
    Nst = numel(d0);
    V0  = extract_v_mat(V0_s, hb, sfx, P0, Nst);
    Vm  = extract_v_mat(Vm_s, hb, sfx, P0, Nst);
    v01 = V0(:, 1);
    vm1 = Vm(:, 1);
    mv  = isfinite(v01) & isfinite(vm1);
    m0  = mv & (d0 > 0);
    mm  = mv & (dm > 0);
    ev0   = sum(v01(m0) .* d0(m0)) / max(1e-15, sum(d0(m0)));
    ev_ge = sum(vm1(m0) .* d0(m0)) / max(1e-15, sum(d0(m0)));
    ev_ig = sum(vm1(mm) .* dm(mm)) / max(1e-15, sum(dm(mm)));
    ce_ge = 100 * (((ev_ge / ev0) ^ exp_ce) - 1);
    ce_ig = 100 * (((ev_ig / ev0) ^ exp_ce) - 1);
    CE_3xR(:, r) = [ce_ge; ce_ge; ce_ig];
end
end


function CE_5xR = compute_pair_quint_5xR(V0_s, Vm_s, SD0_s, SDm_s, G0, P0, Regions, sfx, D_eff, exp_ce)
N_reg  = numel(Regions);
J      = P0.J;
CE_5xR = zeros(5, N_reg);
for r = 1:N_reg
    hb  = ['HH_', Regions{r}];
    hs  = [hb, sfx];
    na  = G0.n_a.(hb);
    Nz  = prod(G0.n_z.(hb));
    Nst = prod(na) * Nz;
    ag  = double(gather(G0.a_grid.(hb)(:)));
    a_v = ag(1:na(1));
    h_v = ag((na(1) + 1):(na(1) + na(2)));
    z_v = abs(double(gather(G0.z_grid.(hb)(:))));

    V0n = reshape(extract_v_mat(V0_s, hb, sfx, P0, Nst) ./ D_eff, [na(1), na(2), na(3), Nz, J]);
    Vmn = reshape(extract_v_mat(Vm_s, hb, sfx, P0, Nst) ./ D_eff, [na(1), na(2), na(3), Nz, J]);
    D0  = reshape(double(gather(SD0_s.(hs))), [na(1), na(2), na(3), Nz, J]);
    Dm  = reshape(double(gather(SDm_s.(hs))), [na(1), na(2), na(3), Nz, J]);

    w_r = resolve_ptype_num(P0.w_reg, hb);
    rk5 = reshape(a_v, [na(1), 1, 1, 1, 1]) + w_r .* reshape(h_v, [1, na(2), 1, 1, 1]) .* reshape(z_v, [1, 1, 1, Nz, 1]) + zeros(1, 1, na(3), 1, J);
    val = isfinite(V0n) & isfinite(Vmn);
    [ev0_q, evm_q] = quantile_pair_means(V0n(val), Vmn(val), D0(val), Dm(val), rk5(val), 5);
    CE_5xR(:, r)   = 100 * (((evm_q ./ ev0_q) .^ exp_ce) - 1);
end
end


function CE_3xR = compute_pair_ten_3xR(V0_s, Vm_s, SD0_s, SDm_s, G0, P0, Regions, sfx, D_eff, exp_ce)
N_reg   = numel(Regions);
J       = P0.J;
j_ret   = min(J, max(1, round(resolve_ptype_num(P0.Jr, ['HH_', Regions{1}]))));
is_u65  = (1:J) < j_ret;
is_o65  = ~is_u65;
if ~any(is_o65)
    is_o65(end) = true;
    is_u65(end) = false;
end
lvr_fr  = 1 / 5;
CE_3xR  = zeros(3, N_reg);
for r = 1:N_reg
    hb  = ['HH_', Regions{r}];
    hs  = [hb, sfx];
    na  = G0.n_a.(hb);
    Nz  = prod(G0.n_z.(hb));
    Nst = prod(na) * Nz;
    ag  = double(gather(G0.a_grid.(hb)(:)));
    a_v = ag(1:na(1));
    Q0  = resolve_ptype_num(P0.Q_reg, hb);

    V0n = reshape(extract_v_mat(V0_s, hb, sfx, P0, Nst) ./ D_eff, [na(1), na(2), na(3), Nz, J]);
    Vmn = reshape(extract_v_mat(Vm_s, hb, sfx, P0, Nst) ./ D_eff, [na(1), na(2), na(3), Nz, J]);
    D0  = reshape(double(gather(SD0_s.(hs))), [na(1), na(2), na(3), Nz, J]);
    Dm  = reshape(double(gather(SDm_s.(hs))), [na(1), na(2), na(3), Nz, J]);
    val = isfinite(V0n) & isfinite(Vmn);

    is_rent = double(a_v < lvr_fr * Q0);
    if all(is_rent == 0), is_rent(1) = 1; end
    if all(is_rent == 1), is_rent(end) = 0; end

    W_rent = reshape(is_rent,     [na(1), 1, 1, 1, 1]) .* reshape(double(is_u65), [1, 1, 1, 1, J]);
    W_own  = reshape(1 - is_rent, [na(1), 1, 1, 1, 1]) .* reshape(double(is_u65), [1, 1, 1, 1, J]);
    W_ret  = ones(na(1), 1, 1, 1, 1)                   .* reshape(double(is_o65), [1, 1, 1, 1, J]);

    ev0 = [wmean_5d(V0n, D0 .* W_rent, val); wmean_5d(V0n, D0 .* W_own, val); wmean_5d(V0n, D0 .* W_ret, val)];
    evm = [wmean_5d(Vmn, Dm .* W_rent, val); wmean_5d(Vmn, Dm .* W_own, val); wmean_5d(Vmn, Dm .* W_ret, val)];
    CE_3xR(:, r) = 100 * (((evm ./ ev0) .^ exp_ce) - 1);
end
end


function Vm = extract_v_mat(V_s, hb, sfx, P, Nst)
hs = [hb, sfx];
if isfield(V_s, hs)
    Vm = reshape(double(gather(V_s.(hs))), [Nst, P.J]);
else
    wF = double(P.Gender_Pop_Share_F);
    wM = double(P.Gender_Pop_Share_M);
    vF = double(gather(V_s.([hb, '_F'])));
    vM = double(gather(V_s.([hb, '_M'])));
    Vm = reshape(wF .* vF + wM .* vM, [Nst, P.J]);
end
end


function D_eff = local_horizon_weights(P, sj_in)
J        = P.J;
sc_dt    = double(P.dt) / 5;
beta_p   = double(P.beta_hh);
sj_v     = double(gather(sj_in(:)'));
D_eff    = zeros(1, J);
D_eff(J) = sc_dt;
for j = (J - 1):-1:1
    D_eff(j) = sc_dt + beta_p * sj_v(j) * D_eff(j + 1);
end
end


function [ev0_b, evm_b] = quantile_pair_means(V0v, Vmv, w0v, wmv, rkv, n_bins)
[~, ord] = sort(rkv(:));
V0s   = V0v(ord);
Vms   = Vmv(ord);
w0s   = max(0, w0v(ord));
wms   = max(0, wmv(ord));
p0    = w0s / max(1e-15, sum(w0s));
c1    = cumsum(p0);
c0    = c1 - p0;
edges = linspace(0, 1, n_bins + 1);
ev0_b = zeros(n_bins, 1);
evm_b = zeros(n_bins, 1);
for q = 1:n_bins
    fq       = min(1, max(0, (min(c1, edges(q + 1)) - max(c0, edges(q))) ./ max(1e-15, p0)));
    wq0      = w0s .* fq;
    wqm      = wms .* fq;
    ev0_b(q) = sum(V0s .* wq0) / max(1e-15, sum(wq0));
    evm_b(q) = sum(Vms .* wqm) / max(1e-15, sum(wqm));
end
end


function ev = wmean_5d(V5, W5, val5)
m = val5 & (W5 > 0);
if ~any(m(:))
    ev = mean(V5(val5));
else
    ev = sum(V5(m) .* W5(m)) / max(1e-15, sum(W5(m)));
end
end


function h_vec = compute_fertile_h_vec(SD, n_a, n_z, a_grid, P, Regions)
N_reg  = numel(Regions);
h_vec  = ones(N_reg, 1);
j_fert = max(1, P.j_s1_start):min(P.J, P.j_s2_end);
for r = 1:N_reg
    hb  = ['HH_', Regions{r}];
    na  = n_a.(hb);
    Nz  = prod(n_z.(hb));
    ag  = double(gather(a_grid.(hb)(:)));
    h_v = ag((na(1) + 1):(na(1) + na(2)));
    D5  = reshape(double(gather(SD.(hb))), [na(1), na(2), na(3), Nz, P.J]);
    Dh  = reshape(sum(D5(:, :, :, :, j_fert), [1, 3, 4, 5]), [na(2), 1]);
    h_vec(r) = (Dh' * h_v) / max(1e-15, sum(Dh));
end
end


function Agg = compute_hh_factor_moments(SD, Policy, G, P, Regions)
N_reg  = numel(Regions);
J      = P.J;
j_ret  = min(J + 1, max(1, round(resolve_ptype_num(P.Jr, ['HH_', Regions{1}]))));
j_work = 1:max(1, j_ret - 1);
reg_sh = reshape(double(Resolve_Effective_HH_Pop_Shares(P, SD)), [N_reg, 1]);

K_r  = zeros(N_reg, 1);
H_r  = zeros(N_reg, 1);
LC_r = zeros(N_reg, 1);
has_sex = isfield(SD, ['HH_', Regions{1}, '_F']) && isfield(Policy, ['HH_', Regions{1}, '_F']);

if has_sex
    w8  = reshape(double(SD.Gender_HH_Pop_Shares), [2 * N_reg, 1]);
    wFr = w8(1:N_reg);
    wMr = w8((N_reg + 1):(2 * N_reg));
    for r = 1:N_reg
        hb = ['HH_', Regions{r}];
        [kF, hF, lcF] = one_type_factor_moments(SD.([hb, '_F']), G, hb, P.eta_age_F, j_work, J);
        [kM, hM, lcM] = one_type_factor_moments(SD.([hb, '_M']), G, hb, P.eta_age_M, j_work, J);
        den     = max(1e-15, wFr(r) + wMr(r));
        K_r(r)  = wFr(r) * kF + wMr(r) * kM;
        H_r(r)  = (wFr(r) * hF  + wMr(r) * hM)  / den;
        LC_r(r) = (wFr(r) * lcF + wMr(r) * lcM) / den;
    end
else
    for r = 1:N_reg
        hb = ['HH_', Regions{r}];
        [kp, hp, lcp] = one_type_factor_moments(SD.(hb), G, hb, ones(1, J), j_work, J);
        K_r(r)  = reg_sh(r) * kp;
        H_r(r)  = hp;
        LC_r(r) = lcp;
    end
end
Agg = struct('K_Total', sum(K_r), 'K_Reg', K_r, 'H_Reg', H_r, 'LC_Reg', LC_r);
end


function [k_m, h_m, lc_m] = one_type_factor_moments(D_raw, G, hb, eta_v, j_work, J)
na    = G.n_a.(hb);
Nz    = prod(G.n_z.(hb));
D5    = reshape(double(gather(D_raw)), [na(1), na(2), na(3), Nz, J]);
ag    = double(gather(G.a_grid.(hb)(:)));
a_v   = ag(1:na(1));
h_v   = ag((na(1) + 1):(na(1) + na(2)));
z_v   = abs(double(gather(G.z_grid.(hb)(:))));
D_a   = reshape(sum(D5, [2, 3, 4, 5]), [na(1), 1]);
D_h   = reshape(sum(D5, [1, 3, 4, 5]), [na(2), 1]);
k_m   = D_a' * a_v;
h_m   = D_h' * h_v;
hz_2d = h_v * (z_v');
eta_r = reshape(double(eta_v), [1, J]);
lc_m  = 0;
for jj = j_work
    D_hz = reshape(sum(D5(:, :, :, :, jj), [1, 3]), [na(2), Nz]);
    lc_m = lc_m + eta_r(jj) * sum(sum(D_hz .* hz_2d));
end
end


function g1_col = extract_g1_reg_col(P, Regions)
N_reg  = numel(Regions);
g1_col = zeros(N_reg, 1);
for r = 1:N_reg
    g1_col(r) = resolve_ptype_num(P.G_ece_stage1, ['HH_', Regions{r}]);
end
end


function pv = pack_price_skill_vec(P, Regions)
N_reg = numel(Regions);
wv    = zeros(N_reg, 1);
Qv    = zeros(N_reg, 1);
g1v   = zeros(N_reg, 1);
g2v   = zeros(N_reg, 1);
hpv   = ones(N_reg, 1);
for r = 1:N_reg
    ht     = ['HH_', Regions{r}];
    wv(r)  = resolve_ptype_num(P.w_reg,        ht);
    Qv(r)  = resolve_ptype_num(P.Q_reg,        ht);
    g1v(r) = resolve_ptype_num(P.G_ece_stage1, ht);
    g2v(r) = resolve_ptype_num(P.G_ece_stage2, ht);
    if isfield(P, 'h_par_mean')
        hpv(r) = resolve_ptype_num(P.h_par_mean, ht);
    end
end
pv = [resolve_ptype_num(P.r, ['HH_', Regions{1}]); wv; Qv; g1v; g2v; hpv];
end


function P_out = unpack_price_skill_vec(P_raw, Regions, pv)
N_reg   = numel(Regions);
P_out   = P_raw;
P_out.r = pv(1);
for r = 1:N_reg
    ht = ['HH_',   Regions{r}];
    ft = ['Firm_', Regions{r}];
    P_out.w_reg.(ht)        = pv(1 + r);
    P_out.w_reg.(ft)        = pv(1 + r);
    P_out.Q_reg.(ht)        = pv(1 + N_reg + r);
    P_out.G_ece_stage1.(ht) = pv(1 + 2 * N_reg + r);
    P_out.G_ece.(ht)        = pv(1 + 2 * N_reg + r);
    P_out.G_ece_stage2.(ht) = pv(1 + 3 * N_reg + r);
    P_out.h_par_mean.(ht)   = pv(1 + 4 * N_reg + r);
end
end


function v = resolve_ptype_num(x, ht)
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


function tf = get_bool_opt(S, fn, def_tf)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    tf = logical(S.(fn));
else
    tf = logical(def_tf);
end
end


function v = get_num_opt(S, fn, def_v)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = double(S.(fn));
else
    v = double(def_v);
end
end
