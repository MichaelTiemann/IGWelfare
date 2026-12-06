function SynergySummary = Audit_8D_Counterfactual_Synergy(Opts)
%% AUDIT_8D_COUNTERFACTUAL_SYNERGY (WAVE F3 WEDGE-2 SYNERGY & ISO-BUDGET YOUTH GRANT vs. BABY BONUS HORSE-RACE)
% File: pipelines/Audit_8D_Counterfactual_Synergy.m
% Evaluates Wave F3 counterfactuals on the calibrated Mode-1 8D [Tenure, Health, Fertility] DAG:
%
%   Deliverable 1 (Table 2D.3) — Wedge-2 (LVT x Grant E) & Social Cohesion (C72 + C29 + S03 + QH)
%   Supermodularity across NZ_Dunedin1972, NZ_GUiNZ2009, and FI_FBC1987 (dt = 3, J = 27) in
%   Partial-GE (MaxIGIter = 1) and Dynasty-Closed (MaxIGIter = 5), anchored to Params.YouthGrant_sched(2)
%   and Solve_Spatial_GE_Loop house-price cooling Q_mult:
%     0. BM_Baseline        : Calibrated Wave F2 status quo
%     1. W2a_LVT_Only       : Land-value tax / supply relief house-price cooling (Delta Q_k)
%     2. W2b_GrantE_Only    : Canonical SS1 Age-20 YouthGrant_sched(2) equity capitalization alone
%     3. W2c_Joint_LVT_E    : Joint LVT cooling + Grant E -> tests W2c - (W2a + W2b) supermodularity
%     4. SC_Cohesion_Only   : Reproductive/civic cohesion (u_C72 = u_C29 = u_S03 = u_QH = 1.0)
%     5. Joint_W2_Cohesion  : Combined W2c + SC -> two-generation compression of Omega_unplan & low-skill tail
%
%   Deliverable 2 (Table 2D.4) — Apples-to-Apples Iso-Budget Swap & Systemic Complementarity Horse-Race
%   (Age-20 YouthGrant Launch vs. Work-Tested Ex-Post Baby Bonus / Kiwi Kids Grant, NZ_GUiNZ2009 & NZ_Dunedin1972):
%     Tier A — $400M/yr Silo Horse-Race (Exact NZ First Envelope, Endogenous +Delta tau_l):
%       1. Silo_KKG_400M        : $5,000/yr ages 0-3 (Delta_T_KKG = 0.026316 across 6y f=1), gated by l > 0
%       2. Silo_YouthGrant_400M : Age-20 YouthGrant matched to exact steady-state fiscal outlay of Silo_KKG_400M
%     Tier B — Canonical Wedge-2 Iso-Budget Swap (Anchored to SS1 YouthGrant_sched(2) Fiscal Outlay):
%       3. Silo_YouthGrant_SS1  : Canonical SS1 YouthGrant_sched(2) in isolation (+Delta tau_l)
%       4. Silo_KKG_IsoSS1      : Work-tested Baby Bonus scaled to exact fiscal outlay of Silo_YouthGrant_SS1
%       5. W2_LVT_plus_GrantE   : LVT cooling + SS1 YouthGrant -> Wedge-2 synergy W2(E) - (LVT + E)
%       6. W2_LVT_plus_KKG      : LVT cooling + Iso-SS1 Baby Bonus -> Wedge-2 synergy W2(KKG) - (LVT + KKG)
%     Tier C — Full SS1 (Te Kahui Waka) Systemic Complementarity Swap:
%       7. SS1_NoGrant_Backbone : Full SS1 (LVT + ECE1/2 + Cohesion + GE) with zero YouthGrant & zero KKG
%       8. SS1_with_YouthGrant  : Canonical SS1 (Backbone + YouthGrant_sched(2)) -> marginal gain +Delta_SS1(E)
%       9. SS1_swap_KKG         : Backbone + Iso-Budget Baby Bonus replacing YouthGrant -> marginal gain +Delta_SS1(KKG)
%
% Exports:
%   - output/Table_2D_3_Wedge2_Cohesion_Synergy.csv  & output/Table_2D_3_Markdown.md
%   - output/Table_2D_4_KiwiKidsGrant_Audit.csv      & output/Table_2D_4_Markdown.md

if nargin < 1 || isempty(Opts), Opts = struct(); end

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(repo_root);
setup_igw_paths(true);

dt_audit = 3;
if isfield(Opts, 'dt'), dt_audit = Opts.dt; end
max_ig_dyn = 5;
if isfield(Opts, 'MaxIGIter'), max_ig_dyn = Opts.MaxIGIter; end

Profiles_W2  = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987'};
Scen_W2      = {'BM_Baseline', 'W2a_LVT_Only', 'W2b_GrantE_Only', 'W2c_Joint_LVT_E', 'SC_Cohesion_Only', 'Joint_W2_Cohesion'};
Profiles_KKG = {'NZ_GUiNZ2009', 'NZ_Dunedin1972'};

Backend = Resolve_Compute_Backend();

fprintf('\n==============================================================================================================\n');
fprintf('  WAVE F3 WEDGE-2 SUPERMODULARITY & ISO-BUDGET YOUTH GRANT vs. BABY BONUS HORSE-RACE (dt=%d, %s)\n', dt_audit, Backend.Mode);
fprintf('==============================================================================================================\n');
Backend.FlushConsole();

%% 1. DELIVERABLE 1: WEDGE-2 (LVT x GRANT E) & SOCIAL COHESION SUPERMODULARITY AUDIT
W2_Rows       = cell(numel(Profiles_W2), 1);
BaseCache_Dyn = struct();
BaseParams    = struct();
BaseGrids     = struct();
BaseReg       = struct();
BaseJDist     = struct();

for p = 1:numel(Profiles_W2)
    prof_id = Profiles_W2{p};
    [P_base, G_base, reg_c, jDist5_base] = load_profile_primate_case_local(prof_id, dt_audit);
    BaseParams.(prof_id) = P_base;
    BaseGrids.(prof_id)  = G_base;
    BaseReg.(prof_id)    = reg_c;
    BaseJDist.(prof_id)  = jDist5_base;

    [q_cool_mult, yg_ss1] = resolve_canonical_w2_levers_local(P_base, reg_c);
    fprintf('\n--- [Deliverable 1 | %s (%s)] Q_mult_LVT = %.4f | YouthGrant_SS1 = %.4f ($%.1fk) ---\n', ...
        prof_id, reg_c, q_cool_mult, yg_ss1, 95.0 * yg_ss1);
    Backend.FlushConsole();

    S_PE  = cell(numel(Scen_W2), 1);
    S_Dyn = cell(numel(Scen_W2), 1);

    for s = 1:numel(Scen_W2)
        sc_name = Scen_W2{s};
        [P_sc, Opts_sc] = build_w2_scenario_local(P_base, reg_c, sc_name, q_cool_mult, yg_ss1);

        Opts_pe = Opts_sc; Opts_pe.SemizMode = 1; Opts_pe.SemizFertMode = 1; Opts_pe.MaxIGIter = 1;
        Out_pe  = Solve_HH_8D_Fertility_DAG(P_sc, G_base, reg_c, jDist5_base, Opts_pe);

        Opts_dy = Opts_sc; Opts_dy.SemizMode = 1; Opts_dy.SemizFertMode = 1; Opts_dy.MaxIGIter = max_ig_dyn;
        Out_dy  = Solve_HH_8D_Fertility_DAG(P_sc, G_base, reg_c, jDist5_base, Opts_dy);

        if s == 1
            Ref_PE  = Out_pe;
            Ref_Dyn = Out_dy;
            BaseCache_Dyn.(prof_id) = Out_dy;
        end

        S_PE{s}  = summarize_8d_regime_local(prof_id, reg_c, sc_name, 'PE',  Out_pe, Ref_PE,  G_base);
        S_Dyn{s} = summarize_8d_regime_local(prof_id, reg_c, sc_name, 'Dyn', Out_dy, Ref_Dyn, G_base);

        fprintf('  %-20s | PE CEV: %+6.2f%% | Dyn CEV: %+6.2f%% | Renter CEV: %+6.2f%% | Unplan: %5.1f%% (%+5.1f pp) | Gen2 theta: %.4f (<=0.80: %4.1f%%)\n', ...
            sc_name, S_PE{s}.CEV_All_Pct, S_Dyn{s}.CEV_All_Pct, S_Dyn{s}.CEV_RentLoH_Pct, ...
            100 * S_Dyn{s}.Omega_Unplan, 100 * S_Dyn{s}.dOmega_Unplan, ...
            S_Dyn{s}.LaunchMeanTheta, 100 * S_Dyn{s}.LaunchLowTail);
        Backend.FlushConsole();
    end

    Syn_PE_CEV    = S_PE{4}.CEV_All_Pct   - (S_PE{2}.CEV_All_Pct   + S_PE{3}.CEV_All_Pct);
    Syn_Dyn_CEV   = S_Dyn{4}.CEV_All_Pct  - (S_Dyn{2}.CEV_All_Pct  + S_Dyn{3}.CEV_All_Pct);
    Syn_Rent_CEV  = S_Dyn{4}.CEV_RentLoH_Pct - (S_Dyn{2}.CEV_RentLoH_Pct + S_Dyn{3}.CEV_RentLoH_Pct);
    Syn_Dyn_Theta = S_Dyn{4}.dLaunchTheta - (S_Dyn{2}.dLaunchTheta + S_Dyn{3}.dLaunchTheta);
    Syn_Dyn_Tail  = S_Dyn{4}.dLaunchTail  - (S_Dyn{2}.dLaunchTail  + S_Dyn{3}.dLaunchTail);
    Syn_Cohes_CEV = S_Dyn{6}.CEV_All_Pct  - (S_Dyn{4}.CEV_All_Pct  + S_Dyn{5}.CEV_All_Pct);

    fprintf('  ★ [WEDGE-2 SYNERGY W2c - (W2a + W2b) | %s] PE: %+6.3f pp | Dyn: %+6.3f pp | Young Renter: %+6.3f pp | dTheta: %+7.4f | (W2c x SC) Dyn: %+6.3f pp\n', ...
        prof_id, Syn_PE_CEV, Syn_Dyn_CEV, Syn_Rent_CEV, Syn_Dyn_Theta, Syn_Cohes_CEV);
    Backend.FlushConsole();

    W2_Rows{p} = struct( ...
        'Profile_ID',    prof_id, ...
        'Region',        reg_c, ...
        'PE',            {S_PE}, ...
        'Dyn',           {S_Dyn}, ...
        'Syn_PE_CEV',    Syn_PE_CEV, ...
        'Syn_Dyn_CEV',   Syn_Dyn_CEV, ...
        'Syn_Rent_CEV',  Syn_Rent_CEV, ...
        'Syn_Dyn_Theta', Syn_Dyn_Theta, ...
        'Syn_Dyn_Tail',  Syn_Dyn_Tail, ...
        'Syn_Cohes_CEV', Syn_Cohes_CEV);
end

%% 2. DELIVERABLE 2: ISO-BUDGET SWAP HORSE-RACE (YOUTH GRANT LAUNCH vs. BABY BONUS / KKG)
KKG_Rows = cell(numel(Profiles_KKG), 1);

for p = 1:numel(Profiles_KKG)
    prof_id     = Profiles_KKG{p};
    P_base      = BaseParams.(prof_id);
    G_base      = BaseGrids.(prof_id);
    reg_c       = BaseReg.(prof_id);
    jDist5_base = BaseJDist.(prof_id);
    Ref_Dyn     = BaseCache_Dyn.(prof_id);
    hh_t        = ['HH_', reg_c];

    [q_cool_mult, yg_ss1] = resolve_canonical_w2_levers_local(P_base, reg_c);
    mewj_1   = double(Ref_Dyn.P_reg.mewj(1));
    mu1_rate = mewj_1 / double(dt_audit); % Entering age-20 cohort flow per year per capita

    % Baseline aggregate labor tax base per capita Y_L_base for exact budget-neutral Delta tau_l
    M_bm     = summarize_8d_regime_local(prof_id, reg_c, 'BM_Baseline', 'Dyn', Ref_Dyn, Ref_Dyn, G_base);
    Y_L_base = max(0.10, M_bm.AggLaborEarn_PerCap);
    tau_l0   = get_reg_scalar_local(P_base, 'tau_l', hh_t);

    fprintf('\n--- [Deliverable 2 | %s (%s)] Iso-Budget Swap: Age-20 YouthGrant vs. Work-Tested Baby Bonus ---\n', prof_id, reg_c);
    fprintf('    Entering cohort rate mu_1/dt = %.5f/yr | Baseline per-capita labor base Y_L = %.4f\n', mu1_rate, Y_L_base);
    Backend.FlushConsole();

    S_List = cell(9, 1);

    % --- TIER A: $400M/YR SILO HORSE-RACE ($5,000/yr ages 0-3 KKG vs. Iso-Budget YouthGrant) ---
    % 1. Silo_KKG_400M ($5,000/yr across ages 0-3 -> 0.0263158 units/yr over 6y f=1 window, l > 0)
    dT_kkg_400 = (5000.0 / 95000.0) * 0.50;
    dtau_400   = (dT_kkg_400 * M_bm.EligF1_Mass) / Y_L_base;
    P_1        = set_reg_scalar_local(P_base, 'tau_l', hh_t, tau_l0 + dtau_400);
    Out_1      = Solve_HH_8D_Fertility_DAG(P_1, G_base, reg_c, jDist5_base, ...
        struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', max_ig_dyn, 'Delta_T_KKG', dT_kkg_400));
    M_1        = summarize_8d_regime_local(prof_id, reg_c, '1_Silo_KKG_400M', 'Dyn', Out_1, Ref_Dyn, G_base);
    % Refine tau_l once to exact ex-post KKG outlay
    cost_400   = M_1.Grant_Outlay_PerCap;
    dtau_400   = cost_400 / Y_L_base;
    P_1        = set_reg_scalar_local(P_base, 'tau_l', hh_t, tau_l0 + dtau_400);
    Out_1      = Solve_HH_8D_Fertility_DAG(P_1, G_base, reg_c, jDist5_base, ...
        struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', max_ig_dyn, 'Delta_T_KKG', dT_kkg_400));
    S_List{1}  = summarize_8d_regime_local(prof_id, reg_c, '1_Silo_KKG_400M', 'Dyn', Out_1, Ref_Dyn, G_base);
    cost_400   = S_List{1}.Grant_Outlay_PerCap;

    % 2. Silo_YouthGrant_400M (Exact same steady-state outlay cost_400 & same dtau_400!)
    yg_400     = cost_400 / mu1_rate;
    P_2        = set_reg_scalar_local(P_base, 'YouthGrant', hh_t, yg_400);
    P_2        = set_reg_scalar_local(P_2,    'tau_l',      hh_t, tau_l0 + (cost_400 / Y_L_base));
    Out_2      = Solve_HH_8D_Fertility_DAG(P_2, G_base, reg_c, jDist5_base, ...
        struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', max_ig_dyn, 'Delta_T_KKG', 0.0));
    S_List{2}  = summarize_8d_regime_local(prof_id, reg_c, '2_Silo_YouthGrant_400M', 'Dyn', Out_2, Ref_Dyn, G_base);

    % --- TIER B: CANONICAL SS1 SCALE SILO & WEDGE-2 SWAP (LVT x YouthGrant vs. LVT x Baby Bonus) ---
    % 3. Silo_YouthGrant_SS1 (Canonical YouthGrant_sched(2), financed by exact budget-clearing dtau_ss1)
    cost_ss1   = mu1_rate * yg_ss1;
    dtau_ss1   = cost_ss1 / Y_L_base;
    P_3        = set_reg_scalar_local(P_base, 'YouthGrant', hh_t, yg_ss1);
    P_3        = set_reg_scalar_local(P_3,    'tau_l',      hh_t, tau_l0 + dtau_ss1);
    Out_3      = Solve_HH_8D_Fertility_DAG(P_3, G_base, reg_c, jDist5_base, ...
        struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', max_ig_dyn, 'Delta_T_KKG', 0.0));
    S_List{3}  = summarize_8d_regime_local(prof_id, reg_c, '3_Silo_YouthGrant_SS1', 'Dyn', Out_3, Ref_Dyn, G_base);

    % 4. Silo_KKG_IsoSS1 (Work-tested Baby Bonus scaled to exact fiscal outlay cost_ss1 & same dtau_ss1)
    [Out_4, dT_kkg_ss1] = solve_isobudget_kkg_local( ...
        set_reg_scalar_local(P_base, 'tau_l', hh_t, tau_l0 + dtau_ss1), G_base, reg_c, jDist5_base, ...
        struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', max_ig_dyn), cost_ss1, M_1.EligF1_Mass);
    S_List{4}  = summarize_8d_regime_local(prof_id, reg_c, '4_Silo_KKG_IsoSS1', 'Dyn', Out_4, Ref_Dyn, G_base);

    % Solve LVT-only reference with identical tax base so Wedge-2 interaction is exact on tax-financed grants:
    [P_lvt_ref, Opts_lvt_ref] = build_w2_scenario_local(P_base, reg_c, 'W2a_LVT_Only', q_cool_mult, yg_ss1);
    Opts_lvt_ref.SemizMode = 1; Opts_lvt_ref.SemizFertMode = 1; Opts_lvt_ref.MaxIGIter = max_ig_dyn;
    Out_lvt_ref = Solve_HH_8D_Fertility_DAG(P_lvt_ref, G_base, reg_c, jDist5_base, Opts_lvt_ref);
    M_lvt_ref   = summarize_8d_regime_local(prof_id, reg_c, 'W2a_LVT_Ref', 'Dyn', Out_lvt_ref, Ref_Dyn, G_base);

    % 5. W2_LVT_plus_GrantE (LVT cooling + tax-financed SS1 YouthGrant)
    P_5        = set_reg_scalar_local(P_lvt_ref, 'YouthGrant', hh_t, yg_ss1);
    P_5        = set_reg_scalar_local(P_5,       'tau_l',      hh_t, tau_l0 + dtau_ss1);
    Out_5      = Solve_HH_8D_Fertility_DAG(P_5, G_base, reg_c, jDist5_base, Opts_lvt_ref);
    S_List{5}  = summarize_8d_regime_local(prof_id, reg_c, '5_W2_LVT_plus_GrantE', 'Dyn', Out_5, Ref_Dyn, G_base);
    S_List{5}.Wedge_Synergy_pp = S_List{5}.CEV_All_Pct - (M_lvt_ref.CEV_All_Pct + S_List{3}.CEV_All_Pct);

    % 6. W2_LVT_plus_KKG (LVT cooling + exact Iso-SS1 Baby Bonus replacing YouthGrant)
    P_6_base   = set_reg_scalar_local(P_lvt_ref, 'tau_l', hh_t, tau_l0 + dtau_ss1);
    [Out_6, ~] = solve_isobudget_kkg_local(P_6_base, G_base, reg_c, jDist5_base, Opts_lvt_ref, cost_ss1, S_List{4}.EligF1_Mass);
    S_List{6}  = summarize_8d_regime_local(prof_id, reg_c, '6_W2_LVT_plus_KKG', 'Dyn', Out_6, Ref_Dyn, G_base);
    S_List{6}.Wedge_Synergy_pp = S_List{6}.CEV_All_Pct - (M_lvt_ref.CEV_All_Pct + S_List{4}.CEV_All_Pct);

    % --- TIER C: FULL SS1 (TE KAHUI WAKA) SYSTEMIC COMPLEMENTARITY SWAP ---
    [P_ss1_full, z_ss1, piz_ss1, Opts_ss1] = build_canonical_ss1_8d_local(P_base, G_base, reg_c, max_ig_dyn);
    G_ss1 = G_base;
    G_ss1.z_grid = z_ss1;
    G_ss1.pi_z   = piz_ss1;
    yg_ss1_ge    = get_reg_scalar_local(P_ss1_full, 'YouthGrant', hh_t);
    cost_ss1_ge  = mu1_rate * yg_ss1_ge;

    % 7. SS1_NoGrant_Backbone (All SS1 Dual-Gate ECE1/2, LVT/GE wages & Q_k, Cohesion, but YouthGrant = 0 & KKG = 0, rebating dtau_l)
    tau_ss1_full = get_reg_scalar_local(P_ss1_full, 'tau_l', hh_t);
    dtau_ss1_ge  = cost_ss1_ge / Y_L_base;
    P_7          = set_reg_scalar_local(P_ss1_full, 'YouthGrant', hh_t, 0.0);
    P_7          = set_reg_scalar_local(P_7,        'tau_l',      hh_t, max(0.05, tau_ss1_full - dtau_ss1_ge));
    Out_7        = Solve_HH_8D_Fertility_DAG(P_7, G_ss1, reg_c, jDist5_base, Opts_ss1);
    S_List{7}    = summarize_8d_regime_local(prof_id, reg_c, '7_SS1_NoGrant_Backbone', 'Dyn', Out_7, Ref_Dyn, G_ss1);

    % 8. SS1_with_YouthGrant (Canonical SS1 with YouthGrant_sched(2))
    Out_8        = Solve_HH_8D_Fertility_DAG(P_ss1_full, G_ss1, reg_c, jDist5_base, Opts_ss1);
    S_List{8}    = summarize_8d_regime_local(prof_id, reg_c, '8_SS1_with_YouthGrant', 'Dyn', Out_8, Ref_Dyn, G_ss1);
    S_List{8}.Wedge_Synergy_pp = (S_List{8}.CEV_All_Pct - S_List{7}.CEV_All_Pct) - S_List{3}.CEV_All_Pct;

    % 9. SS1_swap_KKG (SS1 Backbone + exact Iso-Budget Baby Bonus cost_ss1_ge financed at identical tau_ss1_full)
    P_9_base     = set_reg_scalar_local(P_ss1_full, 'YouthGrant', hh_t, 0.0);
    [Out_9, ~]   = solve_isobudget_kkg_local(P_9_base, G_ss1, reg_c, jDist5_base, Opts_ss1, cost_ss1_ge, S_List{7}.EligF1_Mass);
    S_List{9}    = summarize_8d_regime_local(prof_id, reg_c, '9_SS1_swap_KKG', 'Dyn', Out_9, Ref_Dyn, G_ss1);
    S_List{9}.Wedge_Synergy_pp = (S_List{9}.CEV_All_Pct - S_List{7}.CEV_All_Pct) - S_List{4}.CEV_All_Pct;

    for s = 1:numel(S_List)
        M = S_List{s};
        fprintf('  %-24s | Cost: %.5f | All CEV: %+6.2f%% | Renter CEV: %+6.2f%% | l==0 Mother: %+6.2f%% | AfflOwn Sh: %4.1f%% | dUnplan: %+5.1f pp | dTheta: %+6.4f | Syn: %+6.3f pp\n', ...
            M.Scenario, M.Grant_Outlay_PerCap, M.CEV_All_Pct, M.CEV_RentLoH_Pct, M.CEV_DistressedL0_Pct, ...
            100 * M.Windfall_AfflOwn_Share, 100 * M.dOmega_Unplan, M.dLaunchTheta, M.Wedge_Synergy_pp);
    end
    fprintf('    [Iso-Budget Check %s] $400M Silo: YG=$%.0f/cap20 (cost=%.6f) vs KKG=$5,000/y (cost=%.6f) | SS1 Scale: YG=$%.0f/cap20 (cost=%.6f) vs KKG=$%.0f/y (cost=%.6f)\n', ...
        prof_id, 95000 * yg_400, S_List{2}.Grant_Outlay_PerCap, S_List{1}.Grant_Outlay_PerCap, ...
        95000 * yg_ss1, S_List{3}.Grant_Outlay_PerCap, 95000 * 2.0 * dT_kkg_ss1, S_List{4}.Grant_Outlay_PerCap);
    Backend.FlushConsole();

    KKG_Rows{p} = struct( ...
        'Profile_ID',  prof_id, ...
        'Region',      reg_c, ...
        'yg_400_NZD',  95000.0 * yg_400, ...
        'yg_ss1_NZD',  95000.0 * yg_ss1, ...
        'kkg_ss1_NZD', 95000.0 * 2.0 * dT_kkg_ss1, ...
        'Scenarios',   {S_List});
end

%% 3. EXPORT CSV & MARKDOWN ARTIFACTS FOR DOCUMENT 2D (TABLES 2D.3 & 2D.4)
out_root = fullfile(repo_root, 'output');
csv_2d3  = fullfile(out_root, 'Table_2D_3_Wedge2_Cohesion_Synergy.csv');
md_2d3   = fullfile(out_root, 'Table_2D_3_Markdown.md');
csv_2d4  = fullfile(out_root, 'Table_2D_4_KiwiKidsGrant_Audit.csv');
md_2d4   = fullfile(out_root, 'Table_2D_4_Markdown.md');

write_table_2d3_csv_local(csv_2d3, W2_Rows);
write_table_2d3_markdown_local(md_2d3, W2_Rows);
write_table_2d4_csv_local(csv_2d4, KKG_Rows);
write_table_2d4_markdown_local(md_2d4, KKG_Rows);

fprintf('\n==============================================================================================================\n');
fprintf('  EXPORTED: %s\n  EXPORTED: %s\n  EXPORTED: %s\n  EXPORTED: %s\n', csv_2d3, md_2d3, csv_2d4, md_2d4);
fprintf('==============================================================================================================\n');

SynergySummary = struct('Wedge2Rows', {W2_Rows}, 'KKGRows', {KKG_Rows}, ...
    'CSV_2D3', csv_2d3, 'MD_2D3', md_2d3, 'CSV_2D4', csv_2d4, 'MD_2D4', md_2d4);
end

%% ---- ISO-BUDGET FIXED-POINT SOLVER FOR WORK-TESTED BABY BONUS ----
function [Out_kkg, dT_kkg] = solve_isobudget_kkg_local(P_in, G_in, reg, jDist5, BaseOpts, target_cost, init_elig_mass)
dT_kkg = target_cost / max(1e-4, init_elig_mass);
for it = 1:2
    Opts_run             = BaseOpts;
    Opts_run.Delta_T_KKG = dT_kkg;
    Out_kkg              = Solve_HH_8D_Fertility_DAG(P_in, G_in, reg, jDist5, Opts_run);
    elig_m               = compute_f1_elig_mass_local(Out_kkg, G_in, reg);
    realized_cost        = dT_kkg * elig_m;
    if abs(realized_cost - target_cost) / max(1e-8, target_cost) < 5e-4
        break;
    end
    dT_kkg = target_cost / max(1e-6, elig_m);
end
end

function elig_m = compute_f1_elig_mass_local(Out, Grids5D, reg)
hh_t    = ['HH_', reg];
n_a_vec = Grids5D.n_a.(hh_t);
N_z     = prod(Grids5D.n_z.(hh_t));
J       = Grids5D.N_j.(hh_t);
n_l_pts = Grids5D.n_d.(hh_t)(1);
d_g     = double(gather(Grids5D.d_grid.(hh_t)));
l_grid  = d_g(1:n_l_pts);
sz7     = [n_a_vec(1), n_a_vec(2), n_a_vec(3), 2, 2, N_z, J];
Pol_f1  = reshape(Out.Policy(1, :, :, :, :, :, 2, :, :), sz7);
l_f1    = reshape(l_grid(min(n_l_pts, max(1, round(Pol_f1)))), sz7);
SD_f1   = reshape(Out.StatDist(:, :, :, :, :, 2, :, :), sz7);
elig_m  = sum(SD_f1(:) .* double(l_f1(:) > 0));
end

%% ---- CANONICAL LEVER RESOLUTION FROM APPLY_POLICY_REGIME ----
function [q_cool_mult, yg_ss1] = resolve_canonical_w2_levers_local(P_base, reg)
hh_t = ['HH_', reg];
if isfield(P_base, 'YouthGrant_sched') && numel(P_base.YouthGrant_sched) >= 2 && P_base.YouthGrant_sched(2) > 0
    yg_ss1 = double(P_base.YouthGrant_sched(2));
else
    yg_ss1 = 0.12;
end
P_p0e       = Apply_Policy_Regime(P_base, 'P0_Plus_GrantE');
q0          = get_reg_scalar_local(P_base, 'Q_reg', hh_t);
q1          = get_reg_scalar_local(P_p0e,  'Q_reg', hh_t);
q_cool_mult = min(0.94, max(0.72, q1 / max(1e-6, q0)));
end

function [P_sc, Opts_sc] = build_w2_scenario_local(P_base, reg, sc_name, q_cool_mult, yg_ss1)
hh_t    = ['HH_', reg];
P_sc    = P_base;
Opts_sc = struct('Delta_T_KKG', 0.0);
Q_base  = get_reg_scalar_local(P_base, 'Q_reg', hh_t);

switch sc_name
    case 'BM_Baseline'
    case 'W2a_LVT_Only'
        P_sc = set_reg_scalar_local(P_sc, 'Q_reg', hh_t, Q_base * q_cool_mult);
        Opts_sc.u_QH = 0.35;
    case 'W2b_GrantE_Only'
        P_sc = set_reg_scalar_local(P_sc, 'YouthGrant', hh_t, yg_ss1);
    case 'W2c_Joint_LVT_E'
        P_sc = set_reg_scalar_local(P_sc, 'Q_reg',      hh_t, Q_base * q_cool_mult);
        P_sc = set_reg_scalar_local(P_sc, 'YouthGrant', hh_t, yg_ss1);
        Opts_sc.u_QH = 0.35;
    case 'SC_Cohesion_Only'
        Opts_sc.u_C72 = 1.0; Opts_sc.u_C29 = 1.0; Opts_sc.u_S03 = 1.0; Opts_sc.u_QH = 1.0;
    case 'Joint_W2_Cohesion'
        P_sc = set_reg_scalar_local(P_sc, 'Q_reg',      hh_t, Q_base * q_cool_mult);
        P_sc = set_reg_scalar_local(P_sc, 'YouthGrant', hh_t, yg_ss1);
        Opts_sc.u_C72 = 1.0; Opts_sc.u_C29 = 1.0; Opts_sc.u_S03 = 1.0; Opts_sc.u_QH = 1.0;
    otherwise
        error('IGW:UnknownW2Scenario', 'Unknown scenario: %s', sc_name);
end
end

function [P_ss1, z_ss1, piz_ss1, Opts_ss1] = build_canonical_ss1_8d_local(P_base, G_base, reg, max_ig)
hh_t = ['HH_', reg];
[P_ss1, z_ss1, piz_ss1] = Apply_Policy_Regime(P_base, 'SS1', ...
    struct('Stage', 'GE', 'z_grid', G_base.z_grid, 'pi_z', G_base.pi_z));
P_ss1.PTypeWeights = 1.0;
P_ss1.u_target_4x5 = P_base.u_target_4x5;
if ~isfield(P_ss1, 'YouthGrant') || get_reg_scalar_local(P_ss1, 'YouthGrant', hh_t) <= 0
    P_ss1 = set_reg_scalar_local(P_ss1, 'YouthGrant', hh_t, P_base.YouthGrant_sched(2));
end
Opts_ss1 = struct( ...
    'SemizMode',     1, ...
    'SemizFertMode', 1, ...
    'MaxIGIter',     max_ig, ...
    'Delta_T_KKG',   0.0, ...
    'u_C72',         1.0, ...
    'u_C29',         1.0, ...
    'u_S03',         1.0, ...
    'u_QH',          1.0);
end

%% ---- WELFARE, DISTRIBUTIONAL INCIDENCE, & FISCAL EXTRACTION ----
function M = summarize_8d_regime_local(prof_id, reg, sc_name, eq_mode, Out, RefOut, Grids5D)
hh_t    = ['HH_', reg];
FL      = Out.FertLedger;
FL_ref  = RefOut.FertLedger;
FS      = Out.FertSpec;
P_reg   = Out.P_reg;

n_a_vec = Grids5D.n_a.(hh_t);
n_a1    = n_a_vec(1);
n_h     = n_a_vec(2);
n_th    = n_a_vec(3);
N_z     = prod(Grids5D.n_z.(hh_t));
J       = Grids5D.N_j.(hh_t);
n_l_pts = Grids5D.n_d.(hh_t)(1);
d_g     = double(gather(Grids5D.d_grid.(hh_t)));
l_grid  = d_g(1:n_l_pts);
a_g     = double(gather(Grids5D.a_grid.(hh_t)));
h_grid  = reshape(a_g(n_a1 + 1 : n_a1 + n_h), [1, n_h, 1, 1, 1, 1, 1, 1]);
th_grid = reshape(a_g(n_a1 + n_h + 1 : n_a1 + n_h + n_th), [n_th, 1]);
z_grid  = reshape(double(gather(Grids5D.z_grid.(hh_t))), [1, 1, 1, 1, 1, 1, N_z, 1]);

phi_nd  = P_reg.phi_nd;
cev_exp = 1.0 / (phi_nd * (1.0 - 2.0));

% 1. Overall Newborn Expected Value & CEV (at j = 1)
V1_cur  = reshape(Out.V(:, :, :, :, :, :, :, 1),    size(Out.jDist));
V1_ref  = reshape(RefOut.V(:, :, :, :, :, :, :, 1), size(RefOut.jDist));
m_cur   = isfinite(V1_cur) & (Out.jDist > 0);
m_ref   = isfinite(V1_ref) & (RefOut.jDist > 0);
ev_cur  = sum(V1_cur(m_cur) .* Out.jDist(m_cur))    / max(1e-14, sum(Out.jDist(m_cur)));
ev_ref  = sum(V1_ref(m_ref) .* RefOut.jDist(m_ref)) / max(1e-14, sum(RefOut.jDist(m_ref)));
cev_all = 100.0 * (((ev_cur / ev_ref) ^ cev_exp) - 1.0);

% 2. Young Low-Skill Renters (j = 1..3, Ages 20-28, h1-h2, ten == 1 Renter) CEV
j_yng   = 1:min(3, J);
V_y_cur = Out.V(:, 1:2, :, 1, :, :, :, j_yng);
V_y_ref = RefOut.V(:, 1:2, :, 1, :, :, :, j_yng);
w_y_ref = RefOut.StatDist(:, 1:2, :, 1, :, :, :, j_yng);
my_ok   = isfinite(V_y_cur) & isfinite(V_y_ref) & (w_y_ref > 0);
ev_yr_c = sum(V_y_cur(my_ok) .* w_y_ref(my_ok)) / max(1e-14, sum(w_y_ref(my_ok)));
ev_yr_r = sum(V_y_ref(my_ok) .* w_y_ref(my_ok)) / max(1e-14, sum(w_y_ref(my_ok)));
cev_rlo = 100.0 * (((ev_yr_c / ev_yr_r) ^ cev_exp) - 1.0);

% 3. Non-Employed (l == 0) Stage-1 Mothers (f = 1 -> dim 6 == 2; exact 7D slice [n_a1, n_h, n_th, 2(ten), 2(hlth), N_z, J])
sz7        = [n_a1, n_h, n_th, 2, 2, N_z, J];
Pol_f1_ref = reshape(RefOut.Policy(1, :, :, :, :, :, 2, :, :), sz7);
l_f1_ref   = reshape(l_grid(min(n_l_pts, max(1, round(Pol_f1_ref)))), sz7);
SD_f1_ref  = reshape(RefOut.StatDist(:, :, :, :, :, 2, :, :), sz7);
V_f1_cur   = reshape(Out.V(:, :, :, :, :, 2, :, :),           sz7);
V_f1_ref   = reshape(RefOut.V(:, :, :, :, :, 2, :, :),        sz7);

% Exact non-employed Stage-1 working-age mothers (l == 0 in baseline, j < Jr)
j_wrk_mask = false(sz7);
j_wrk_mask(:, :, :, :, :, :, 1:max(1, round(P_reg.Jr) - 1)) = true;
mask_l0    = j_wrk_mask & (l_f1_ref <= 1e-6) & (SD_f1_ref > 0) & isfinite(V_f1_cur) & isfinite(V_f1_ref);
if sum(SD_f1_ref(mask_l0)) < 1e-10
    % Fallback if zero mass at l==0: impaired low-skill renter Stage-1 mothers (ten==1, hlth==2, h1-h2)
    mask_imp = false(sz7);
    mask_imp(:, 1:2, :, 1, 2, :, 1:max(1, round(P_reg.Jr) - 1)) = true;
    mask_l0  = mask_imp & (SD_f1_ref > 0) & isfinite(V_f1_cur) & isfinite(V_f1_ref);
end
ev_l0_c = sum(V_f1_cur(mask_l0) .* SD_f1_ref(mask_l0)) / max(1e-14, sum(SD_f1_ref(mask_l0)));
ev_l0_r = sum(V_f1_ref(mask_l0) .* SD_f1_ref(mask_l0)) / max(1e-14, sum(SD_f1_ref(mask_l0)));
cev_l0  = 100.0 * (((ev_l0_c / ev_l0_r) ^ cev_exp) - 1.0);

% 4. Grant Fiscal Outlay & Distributional Windfall Share to Affluent Owners / High-Skill (ten == 2 & h4-h7, or h5-h7)
Pol_f1_cur = reshape(Out.Policy(1, :, :, :, :, :, 2, :, :), sz7);
l_f1_cur   = reshape(l_grid(min(n_l_pts, max(1, round(Pol_f1_cur)))), sz7);
SD_f1_cur  = reshape(Out.StatDist(:, :, :, :, :, 2, :, :), sz7);
elig_mass  = SD_f1_cur .* double(l_f1_cur > 0);
tot_elig   = sum(elig_mass(:));
l0_excl_sh = sum(SD_f1_cur(j_wrk_mask & (l_f1_cur <= 1e-6))) / max(1e-14, sum(SD_f1_cur(j_wrk_mask)));

% Exact 7D slice dimensions: 1:a, 2:h, 3:theta_c, 4:ten(1=Rent,2=Own), 5:hlth(1=Hlth,2=Imp), 6:z, 7:j
% Strict Homeowner Share (ten == 2) among grant recipients (intramarginal post-LVR recipients vs pre-LVR youth):
mask_affl_f1 = false(sz7);
mask_affl_f1(:, :, :, 2, :, :, :) = true; % Existing Homeowners (ten == 2) in Stage-1

if P_reg.Delta_T_KKG > 1e-10
    grant_outlay = P_reg.Delta_T_KKG * tot_elig;
    windfall_sh  = sum(elig_mass(mask_affl_f1)) / max(1e-14, tot_elig);
elseif P_reg.YouthGrant > 1e-10
    mewj_1       = double(P_reg.mewj(1));
    grant_outlay = (mewj_1 / double(P_reg.dt)) * double(P_reg.YouthGrant);
    % At age 20 (j = 1), share of Out.jDist already in Homeowner state (ten == 2):
    sz_j1        = [n_a1, n_h, n_th, 2, 2, 4, N_z];
    jd1          = reshape(Out.jDist, sz_j1);
    mask_affl_j1 = false(sz_j1);
    mask_affl_j1(:, :, :, 2, :, :, :) = true;
    windfall_sh  = sum(jd1(mask_affl_j1)) / max(1e-14, sum(jd1(:)));
else
    grant_outlay = 0.0;
    windfall_sh  = 0.0;
end

% 5. Aggregate Per-Capita Labor Tax Base Y_L = sum(w * h * z * hlth_mult * l * StatDist)
Pol_l_all  = reshape(Out.Policy(1, :, :, :, :, :, :, :, :), [n_a1, n_h, n_th, 2, 2, 4, N_z, J]);
l_all      = reshape(l_grid(min(n_l_pts, max(1, round(Pol_l_all)))), size(Out.StatDist));
hlth_mult  = reshape([1.022, 0.865], [1, 1, 1, 1, 2, 1, 1, 1]);
Y_L_percap = sum(Out.StatDist .* (P_reg.w_reg .* h_grid .* z_grid .* hlth_mult .* l_all), 'all');

% 6. Generation-2 Launch Skill & Kaumatua Active Utilization
mean_th_cur = sum(FL.M_launch_theta     .* th_grid);
mean_th_ref = sum(FL_ref.M_launch_theta .* th_grid);
tail_cur    = sum(FL.M_launch_theta(th_grid     <= 0.80 + 1e-6));
tail_ref    = sum(FL_ref.M_launch_theta(th_grid <= 0.80 + 1e-6));

f12_mass_j  = FL.PhaseSharesByAge(:, 2) + FL.PhaseSharesByAge(:, 3);
kwh_active  = sum(f12_mass_j .* FS.K_whanau_jf(:, 2)) / max(1e-14, sum(f12_mass_j));

M = struct( ...
    'Profile_ID',              prof_id, ...
    'Region',                  reg, ...
    'Scenario',                sc_name, ...
    'EqMode',                  eq_mode, ...
    'CEV_All_Pct',             cev_all, ...
    'CEV_RentLoH_Pct',         cev_rlo, ...
    'CEV_DistressedL0_Pct',    cev_l0, ...
    'ParousShare',             FL.TotalBirthRateCohort, ...
    'Omega_Childless',         FL.Omega_childless, ...
    'dOmega_Childless',        FL.Omega_childless - FL_ref.Omega_childless, ...
    'Omega_Unplan',            FL.Omega_unplan, ...
    'dOmega_Unplan',           FL.Omega_unplan - FL_ref.Omega_unplan, ...
    'MeanAge1st',              FL.MeanAgeFirstBirth, ...
    'dMeanAge1st',             FL.MeanAgeFirstBirth - FL_ref.MeanAgeFirstBirth, ...
    'Kwh_ActiveMean',          kwh_active, ...
    'LaunchMeanTheta',         mean_th_cur, ...
    'dLaunchTheta',            mean_th_cur - mean_th_ref, ...
    'LaunchLowTail',           tail_cur, ...
    'dLaunchTail',             tail_cur - tail_ref, ...
    'EligF1_Mass',             tot_elig, ...
    'Stage1_L0_Excl_Share',    l0_excl_sh, ...
    'Grant_Outlay_PerCap',     grant_outlay, ...
    'Windfall_AfflOwn_Share',  windfall_sh, ...
    'AggLaborEarn_PerCap',     Y_L_percap, ...
    'Wedge_Synergy_pp',        0.0, ...
    'MassErr',                 FL.MaxMassConservationErr);
end

function val = get_reg_scalar_local(P, fn, hh_t)
if isfield(P, fn)
    v = P.(fn);
    if isstruct(v) && isfield(v, hh_t)
        val = double(v.(hh_t));
    else
        val = double(v(1));
    end
else
    val = 0.0;
end
end

function P = set_reg_scalar_local(P, fn, hh_t, new_val)
if isfield(P, fn) && isstruct(P.(fn))
    P.(fn).(hh_t) = new_val;
else
    P.(fn) = new_val;
end
end

function [Params_out, Grids5D, reg, jDist_init] = load_profile_primate_case_local(Profile_ID, dt_run)
Params = struct('dt', dt_run, 'Profile_ID', Profile_ID);
Skip_Baseline_Solve = true;
Solve_IGW_Baseline_SteadyState;
reg  = Regions{end};
hh_t = ['HH_', reg];

Params_out = Params;
Params_out.G_ece = Params_out.G_ece_stage1;
reg_idx = find(strcmp(fieldnames(Params.Q_reg), hh_t), 1);
Params_out.PTypeWeights = 1.0;
Params_out.u_target_4x5 = [0.0, Params.u_target_4x5(reg_idx, end)];

Grids5D = struct( ...
    'n_d',                      n_d, ...
    'n_a',                      n_a, ...
    'n_z',                      n_z, ...
    'N_j',                      N_j, ...
    'Names_i',                  {Names_i}, ...
    'd_grid',                   d_grid, ...
    'a_grid',                   a_grid, ...
    'z_grid',                   z_grid, ...
    'pi_z',                     pi_z, ...
    'ReturnFn',                 ReturnFn, ...
    'DiscountFactorParamNames', {DiscountFactorParamNames}, ...
    'vfoptions',                vfoptions, ...
    'simoptions',               simoptions);

jDist_init = jequaloneDist.(hh_t);
end

%% ---- CSV & MARKDOWN TABLE WRITERS ----
function write_table_2d3_csv_local(csv_path, W2_Rows)
fid = fopen(csv_path, 'w');
cleanupObj = onCleanup(@() fclose(fid));
fprintf(fid, 'Profile_ID,Region,Scenario,PE_CEV_Pct,Dyn_CEV_Pct,Dyn_RentLoH_CEV_Pct,Omega_Childless,Omega_Unplan,dOmega_Unplan_pp,MeanAge1st_Yr,Kwh_ActiveMean,LaunchMeanTheta,dLaunchTheta,LaunchLowTail_Pct,dLaunchTail_pp,Wedge2_PE_Synergy_pp,Wedge2_Dyn_Synergy_pp,Wedge2_Rent_Synergy_pp\n');
for p = 1:numel(W2_Rows)
    R = W2_Rows{p};
    for s = 1:numel(R.Dyn)
        pe = R.PE{s};
        dy = R.Dyn{s};
        fprintf(fid, '%s,%s,%s,%.4f,%.4f,%.4f,%.6f,%.6f,%.4f,%.4f,%.6f,%.6f,%.6f,%.4f,%.4f,%.4f,%.4f,%.4f\n', ...
            R.Profile_ID, R.Region, dy.Scenario, pe.CEV_All_Pct, dy.CEV_All_Pct, dy.CEV_RentLoH_Pct, ...
            dy.Omega_Childless, dy.Omega_Unplan, 100 * dy.dOmega_Unplan, dy.MeanAge1st, dy.Kwh_ActiveMean, ...
            dy.LaunchMeanTheta, dy.dLaunchTheta, 100 * dy.LaunchLowTail, 100 * dy.dLaunchTail, ...
            R.Syn_PE_CEV, R.Syn_Dyn_CEV, R.Syn_Rent_CEV);
    end
end
end

function write_table_2d3_markdown_local(md_path, W2_Rows)
fid = fopen(md_path, 'w');
cleanupObj = onCleanup(@() fclose(fid));
fprintf(fid, '#### Table 2D.3: Wave F3 Wedge-2 (`LVT x Grant E`) & Social Cohesion (`C72 + C29 + S03`) Supermodularity Audit (`dt = 3`, $J = 27$)\n\n');
fprintf(fid, '| Cohort Profile & Regime | PE Newborn CEV | Dynasty CEV (`MaxIG=5`) | Young Renter CEV (`h1–h2`) | Unplanned Share $\\Omega_{\\mathrm{unplan}}$ ($\\Delta$ pp) | Childless $\\Omega_{\\mathrm{childless}}$ | Mean Age 1st Birth | Gen-2 $\\bar{\\theta}_c''$ (Low-Tail $\\le 0.80$) |\n');
fprintf(fid, '| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |\n');
for p = 1:numel(W2_Rows)
    R = W2_Rows{p};
    for s = 1:numel(R.Dyn)
        pe = R.PE{s};
        dy = R.Dyn{s};
        fprintf(fid, '| **`%s` — `%s`** | `%+.2f%%` | `%+.2f%%` | `%+.2f%%` | `%.1f%%` (`%+.1f pp`) | `%.1f%%` | `%.2f yr` | `%.4f` (`%.1f%%`) |\n', ...
            R.Profile_ID, dy.Scenario, pe.CEV_All_Pct, dy.CEV_All_Pct, dy.CEV_RentLoH_Pct, ...
            100 * dy.Omega_Unplan, 100 * dy.dOmega_Unplan, 100 * dy.Omega_Childless, ...
            dy.MeanAge1st, dy.LaunchMeanTheta, 100 * dy.LaunchLowTail);
    end
    fprintf(fid, '| *`%s` ★ Wedge-2 Synergy `W2c - (W2a + W2b)`* | *`%+.3f pp`* | *`%+.3f pp`* | *`%+.3f pp`* | — | — | — | *`$\\Delta\\bar{\\theta}_c''$: `%+.4f` (`%+.2f pp` tail)* |\n', ...
        R.Profile_ID, R.Syn_PE_CEV, R.Syn_Dyn_CEV, R.Syn_Rent_CEV, R.Syn_Dyn_Theta, 100 * R.Syn_Dyn_Tail);
end
end

function write_table_2d4_csv_local(csv_path, KKG_Rows)
fid = fopen(csv_path, 'w');
cleanupObj = onCleanup(@() fclose(fid));
fprintf(fid, 'Profile_ID,Region,Scenario,Grant_Outlay_PerCap,Dyn_CEV_All_Pct,CEV_YoungRenter_h1h2_Pct,CEV_ExcludedMother_L0_Pct,AfflOwner_h5h7_Share_Pct,Stage1_L0_Excl_Pct,dOmega_Unplan_pp,dOmega_Childless_pp,dLaunchMeanTheta,LaunchLowTail_Pct,Complementarity_Synergy_pp\n');
for p = 1:numel(KKG_Rows)
    R = KKG_Rows{p};
    for s = 1:numel(R.Scenarios)
        M = R.Scenarios{s};
        fprintf(fid, '%s,%s,%s,%.6f,%.4f,%.4f,%.4f,%.2f,%.2f,%.4f,%.4f,%.6f,%.4f,%.4f\n', ...
            R.Profile_ID, R.Region, M.Scenario, M.Grant_Outlay_PerCap, M.CEV_All_Pct, M.CEV_RentLoH_Pct, ...
            M.CEV_DistressedL0_Pct, 100 * M.Windfall_AfflOwn_Share, 100 * M.Stage1_L0_Excl_Share, ...
            100 * M.dOmega_Unplan, 100 * M.dOmega_Childless, M.dLaunchTheta, 100 * M.LaunchLowTail, M.Wedge_Synergy_pp);
    end
end
end

function write_table_2d4_markdown_local(md_path, KKG_Rows)
fid = fopen(md_path, 'w');
cleanupObj = onCleanup(@() fclose(fid));
fprintf(fid, '#### Table 2D.4: Iso-Budget Swap & Complementarity Horse-Race — Age-20 `YouthGrant` Launch vs. Work-Tested Ex-Post Baby Bonus ("Kiwi Kids Grant", `dt = 3`)\n\n');
fprintf(fid, '| Profile & Iso-Budget Experiment | Annual Grant Cost (Numeraire/cap) | Overall Dynasty CEV | `h1–h2` Young Renter CEV | Non-Employed (`l = 0`) Stage-1 Mother CEV | Homeowner (`ten = 2`) Recipient Share | $\\Delta \\Omega_{\\mathrm{unplan}}$ ($\\Delta \\Omega_{\\mathrm{childless}}$) | Gen-2 $\\Delta \\bar{\\theta}_c''$ (Low-Tail $\\le 0.80$) | Wedge / `SS1` Synergy (`pp`) |\n');
fprintf(fid, '| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |\n');
for p = 1:numel(KKG_Rows)
    R = KKG_Rows{p};
    for s = 1:numel(R.Scenarios)
        M = R.Scenarios{s};
        syn_str = '—';
        if ismember(s, [5, 6, 8, 9])
            syn_str = sprintf('`%+.3f pp`', M.Wedge_Synergy_pp);
        end
        fprintf(fid, '| **`%s` — `%s`** | `%.5f` | `%+.2f%%` | `%+.2f%%` | `%+.2f%%` | `%.1f%%` | `%+.1f pp` (`%+.1f pp`) | `%+.4f` (`%.1f%%`) | %s |\n', ...
            R.Profile_ID, M.Scenario, M.Grant_Outlay_PerCap, M.CEV_All_Pct, M.CEV_RentLoH_Pct, ...
            M.CEV_DistressedL0_Pct, 100 * M.Windfall_AfflOwn_Share, ...
            100 * M.dOmega_Unplan, 100 * M.dOmega_Childless, ...
            M.dLaunchTheta, 100 * M.LaunchLowTail, syn_str);
    end
end
end
