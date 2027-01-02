function test_wave_m6_launch_qh_bias()
%% WAVE M6.1b UNIT & INTEGRATION TEST: QUASI-HYPERBOLIC LAUNCH PRESENT BIAS (Seam1_QuasiHyperbolic_Beta)
% Verifies:
%   1. Declarative YAML schema defaults (Enable_Seam1_QuasiHyperbolic_Bias == false,
%      0.10 < Seam1_QuasiHyperbolic_Beta <= 1.0) across root & derived profiles, master-gate
%      composition in Resolve_Migration_Seam_Indices, and IGWelfare:InvalidSeam1QHBeta bounds check.
%   2. 0-ULP disabled identity (isequaln) when Enable_Seam1_QuasiHyperbolic_Bias == false
%      and when master Enable_Lifecycle_Internal_Migration == false.
%   3. Time-consistent parity (< 1e-14) at Seam1_QuasiHyperbolic_Beta == 1.0 across
%      jequaloneDist, Launch_Reg_Shares, MigrationMatrix_DomExt, StationaryDist, and zero KL regret.
%   4. Strict Primate Metro over-migration monotonicity in beta_qh ([1.00, 0.85, 0.70, 0.55])
%      across dt = 3, dt = 5, and Tier-2 (Enable_Newcomer_Whanau_Ramp == true).
%   5. PreParenting regret & corrective outflow churn: excess Launch Metro sorting swells Age-30
%      Primate pre-seam mass, lowers pre-relocation Phase-2 stay continuation value, and strictly
%      increases corrective PreParenting outbound flows, pecuniary friction, disruption cost,
%      and Tier-2 Newcomer whanau buffer loss.

Ensure_Workbench_Initialized;
[~, vec_guard] = enable_vfi_cpu_accel('', {'FORCE_VECTORIZED'}); %#ok<NASGU>

%% 1. SCHEMA DEFAULTS, INHERITANCE & MASTER-GATE COMPOSITION
profile_list = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_Peruskoulu1967', 'FI_FBC1987', 'SE_Grundskola1962'};
for kp = 1:numel(profile_list)
    pid = profile_list{kp};
    P_chk = Configure_TimeGrid_Params(struct('Profile_ID', pid), 5);
    assert(isfield(P_chk, 'Enable_Seam1_QuasiHyperbolic_Bias') && ~P_chk.Enable_Seam1_QuasiHyperbolic_Bias, ...
        sprintf('Enable_Seam1_QuasiHyperbolic_Bias must default to false in %s.', pid));
    assert(isfield(P_chk, 'Seam1_QuasiHyperbolic_Beta') && isscalar(P_chk.Seam1_QuasiHyperbolic_Beta) && ...
           P_chk.Seam1_QuasiHyperbolic_Beta > 0.10 && P_chk.Seam1_QuasiHyperbolic_Beta <= 1.0, ...
        sprintf('Seam1_QuasiHyperbolic_Beta out of bounds in %s.', pid));

    Plan_off = Resolve_Migration_Seam_Indices(P_chk);
    assert(~Plan_off.Seam1_QH_Bias_Enabled, 'Seam1_QH_Bias_Enabled must be false by default.');

    P_m_off = P_chk;
    P_m_off.Enable_Lifecycle_Internal_Migration = false;
    P_m_off.Enable_Seam1_QuasiHyperbolic_Bias   = true;
    Plan_m_off = Resolve_Migration_Seam_Indices(P_m_off);
    assert(~Plan_m_off.Seam1_QH_Bias_Enabled, ...
        'Seam1_QH_Bias_Enabled must remain false when master Enable_Lifecycle_Internal_Migration is false.');

    P_m_on = P_chk;
    P_m_on.Enable_Lifecycle_Internal_Migration = true;
    P_m_on.Enable_Seam1_QuasiHyperbolic_Bias   = true;
    Plan_m_on = Resolve_Migration_Seam_Indices(P_m_on);
    assert(Plan_m_on.Seam1_QH_Bias_Enabled, ...
        'Seam1_QH_Bias_Enabled must activate when both master and Wave M6 gates are true.');
end

%% 2. SOLVE COMPACT 5D FIXTURE (dt = 3) & VERIFY 0-ULP DISABLED PARITY
[P_base, G, jd_init] = build_m6_fixture(3, false);
Regions = P_base.Regions;
N_reg   = numel(Regions);

[V_t1, Pol_t1] = Solve_VFI_PhaseSplit( ...
    G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, G.z_grid, G.pi_z, ...
    G.ReturnFn, P_base, G.DiscountFactorParamNames, G.vfo, Regions);
Cache_t1 = Precompute_HH_StationaryCache( ...
    Pol_t1, G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, G.pi_z, P_base, G.simo, Regions);

% 2a. 0-ULP identity when Enable_Seam1_QuasiHyperbolic_Bias == false vs field omitted
St_tc_base = solve_m6_dynasty_state(P_base, V_t1, Pol_t1, Cache_t1, G, jd_init);
P_omit     = rmfield(P_base, 'Enable_Seam1_QuasiHyperbolic_Bias');
[jd_dis_false, IG_dis_false] = Build_IntergenTransitionMatrix( ...
    St_tc_base.StationaryDist, Pol_t1, V_t1, G.n_d, G.n_a, G.n_z, ...
    G.d_grid, G.a_grid, G.z_grid, G.pi_z, St_tc_base.Params, Regions);
P_omit.PTypeWeights = St_tc_base.Params.PTypeWeights;
[jd_dis_omit, IG_dis_omit] = Build_IntergenTransitionMatrix( ...
    St_tc_base.StationaryDist, Pol_t1, V_t1, G.n_d, G.n_a, G.n_z, ...
    G.d_grid, G.a_grid, G.z_grid, G.pi_z, P_omit, Regions);
assert(~isfield(IG_dis_false, 'Launch_QH'), 'Disabled Wave M6 must not attach IG_Diagnostics.Launch_QH.');
assert(isequaln(jd_dis_false, jd_dis_omit) && isequaln(IG_dis_false, IG_dis_omit), ...
    '0-ULP identity violated when Enable_Seam1_QuasiHyperbolic_Bias is false.');

% 2b. 0-ULP master-gate isolation when Enable_Lifecycle_Internal_Migration == false
P_master_off = St_tc_base.Params;
P_master_off.Enable_Lifecycle_Internal_Migration = false;
P_master_off.Enable_Seam1_QuasiHyperbolic_Bias   = false;
[jd_moff_0, IG_moff_0] = Build_IntergenTransitionMatrix( ...
    St_tc_base.StationaryDist, Pol_t1, V_t1, G.n_d, G.n_a, G.n_z, ...
    G.d_grid, G.a_grid, G.z_grid, G.pi_z, P_master_off, Regions);

P_master_off_m6 = P_master_off;
P_master_off_m6.Enable_Seam1_QuasiHyperbolic_Bias = true;
P_master_off_m6.Seam1_QuasiHyperbolic_Beta        = 0.70;
[jd_moff_1, IG_moff_1] = Build_IntergenTransitionMatrix( ...
    St_tc_base.StationaryDist, Pol_t1, V_t1, G.n_d, G.n_a, G.n_z, ...
    G.d_grid, G.a_grid, G.z_grid, G.pi_z, P_master_off_m6, Regions);
assert(~isfield(IG_moff_1, 'Launch_QH'), 'Master gate false must suppress Launch_QH diagnostics.');
assert(isequaln(jd_moff_0, jd_moff_1) && isequaln(IG_moff_0, IG_moff_1), ...
    '0-ULP master-gate isolation violated when Enable_Lifecycle_Internal_Migration == false.');

% 2c. Bounds validation on Seam1_QuasiHyperbolic_Beta
bad_betas = [0.05, 1.05, NaN];
for kb = 1:numel(bad_betas)
    P_bad = St_tc_base.Params;
    P_bad.Enable_Seam1_QuasiHyperbolic_Bias = true;
    P_bad.Seam1_QuasiHyperbolic_Beta        = bad_betas(kb);
    did_err = false;
    try
        Build_IntergenTransitionMatrix( ...
            St_tc_base.StationaryDist, Pol_t1, V_t1, G.n_d, G.n_a, G.n_z, ...
            G.d_grid, G.a_grid, G.z_grid, G.pi_z, P_bad, Regions);
    catch err
        did_err = contains(err.identifier, 'InvalidSeam1QHBeta');
    end
    assert(did_err, 'Out-of-range Seam1_QuasiHyperbolic_Beta must raise IGWelfare:InvalidSeam1QHBeta.');
end

%% 3. BETA_QH == 1.0 TIME-CONSISTENT PARITY (< 1e-14)
P_b1 = P_base;
P_b1.Enable_Seam1_QuasiHyperbolic_Bias = true;
P_b1.Seam1_QuasiHyperbolic_Beta        = 1.0;
St_b1 = solve_m6_dynasty_state(P_b1, V_t1, Pol_t1, Cache_t1, G, jd_init);

assert(isfield(St_b1.IG_Diagnostics, 'Launch_QH') && St_b1.IG_Diagnostics.Launch_QH.Enabled, ...
    'Launch_QH diagnostic struct must be attached when Wave M6 is enabled.');
L1 = St_b1.IG_Diagnostics.Launch_QH;
assert(max(abs((L1.U_Phase1_Flow + L1.C_PostPhase1_Cont) - L1.V_Mean_j1_TC)) < 1e-14, ...
    'Phase-1 flow + discounted post-Phase-1 continuation must sum to V_Mean_j1_TC (< 1e-14).');
assert(max(abs(L1.Horizon_Rescale_Factor - 1.0)) < 1e-14, 'Horizon rescale factor must equal 1 at beta_qh = 1.0.');
assert(max(abs(L1.V_Mean_j1_QH - L1.V_Mean_j1_TC)) < 1e-14 && max(abs(L1.V_Norm_QH - L1.V_Norm_TC)) < 1e-14, ...
    'Perceived QH values must match time-consistent values (< 1e-14) at beta_qh = 1.0.');
assert(max(abs(L1.Delta_Pi_Mig_DomExt(:))) < 1e-14 && max(abs(L1.Delta_Launch_Reg_Shares(:))) < 1e-14, ...
    'Migration probabilities and Launch shares must match TC (< 1e-14) at beta_qh = 1.0.');
assert(L1.KL_Div_Cohort_Mean < 1e-15 && L1.EV_Launch_Regret_V < 1e-15, ...
    'KL divergence and Launch value regret must vanish (< 1e-15) at beta_qh = 1.0.');

assert(max(abs(St_b1.jequaloneDist.Launch_Reg_Shares - St_tc_base.jequaloneDist.Launch_Reg_Shares)) < 1e-14, ...
    'Launch_Reg_Shares parity violated at beta_qh = 1.0.');
assert(max(abs(St_b1.IG_Diagnostics.MigrationMatrix_DomExt(:) - St_tc_base.IG_Diagnostics.MigrationMatrix_DomExt(:))) < 1e-14, ...
    'MigrationMatrix_DomExt parity violated at beta_qh = 1.0.');
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    assert(max(abs(St_b1.jequaloneDist.(ht)(:) - St_tc_base.jequaloneDist.(ht)(:))) < 1e-14, ...
        sprintf('jequaloneDist parity violated in %s at beta_qh = 1.0.', ht));
    assert(max(abs(St_b1.StationaryDist.(ht)(:) - St_tc_base.StationaryDist.(ht)(:))) < 1e-14, ...
        sprintf('StationaryDist parity violated in %s at beta_qh = 1.0.', ht));
end

%% 4. METRO OVER-MIGRATION MONOTONICITY IN BETA_QH & PRE-PARENTING REGRET (TIER 1, dt = 3)
% Confirm Primate Metro has stronger Phase-1 career pull relative to post-Phase-1 continuation
u_adv_prim = L1.U_Phase1_Equiv_Full(end) - mean(L1.U_Phase1_Equiv_Full);
c_adv_prim = L1.C_PostP1_Equiv_Full(end) - mean(L1.C_PostP1_Equiv_Full);
assert(u_adv_prim > c_adv_prim + 1e-3, ...
    'Fixture must exhibit stronger Phase-1 Primate Metro flow advantage than post-Phase-1 continuation.');

beta_grid = [1.00, 0.85, 0.70, 0.55];
n_b       = numel(beta_grid);

vnorm_prim_vec   = zeros(n_b, 1);
launch_sh_prim   = zeros(n_b, 1);
launch_in_prim   = zeros(n_b, 1);
kl_launch_vec    = zeros(n_b, 1);
regret_v_launch  = zeros(n_b, 1);

pp_pre_prim_vec  = zeros(n_b, 1);
pp_out_prim_vec  = zeros(n_b, 1);
pp_pec_pct_vec   = zeros(n_b, 1);
pp_dis_ce_vec    = zeros(n_b, 1);
pp_ev_stay_vec   = zeros(n_b, 1);
led_qh_reg_ce_vec = zeros(n_b, 1);
led_qh_bcr_vec    = zeros(n_b, 1);
led_pp_sqz_ce_vec = zeros(n_b, 1);

for ib = 1:n_b
    P_k = P_base;
    P_k.Enable_Seam1_QuasiHyperbolic_Bias = true;
    P_k.Seam1_QuasiHyperbolic_Beta        = beta_grid(ib);
    St_k = solve_m6_dynasty_state(P_k, V_t1, Pol_t1, Cache_t1, G, jd_init);
    Lk   = St_k.IG_Diagnostics.Launch_QH;

    % Hard Markov & cohort mass conservation invariants
    assert(max(abs(sum(Lk.Pi_Mig_QH_DomExt, 2) - 1.0)) < 1e-14, 'Pi_Mig_QH_DomExt rows must sum to 1.');
    assert(abs(sum(Lk.Launch_Reg_Shares_QH) - 1.0) < 1e-14, 'Launch_Reg_Shares_QH must sum to 1.');
    assert(abs(sum(Lk.Delta_Launch_Reg_Shares)) < 1e-14, 'Delta_Launch_Reg_Shares must sum to 0.');

    vnorm_prim_vec(ib)  = Lk.V_Norm_QH(end);
    launch_sh_prim(ib)  = Lk.Launch_Reg_Shares_QH(end);
    F_dom_k             = Lk.Launch_Flow_Dom_Reg_QH;
    launch_in_prim(ib)  = sum(F_dom_k(1:(end - 1), end));
    kl_launch_vec(ib)   = Lk.KL_Div_Cohort_Mean;
    regret_v_launch(ib) = Lk.EV_Launch_Regret_V;

    % PreParenting telemetry & pre-relocation stay-value squeeze + Launch Present_Bias_Regret_CE_Pct
    St_k_copy  = St_k;
    St_tc_copy = St_tc_base;
    Led_k      = Compute_Migration_Disruption_Ledger(St_k, St_tc_base);
    assert(isequaln(St_k, St_k_copy) && isequaln(St_tc_base, St_tc_copy), ...
        'Compute_Migration_Disruption_Ledger must remain strictly read-only under Wave M6.');

    S_ln = Led_k.BySeam.Launch;
    S_pp = Led_k.BySeam.PreParenting;
    assert(S_pp.Present_Bias_Regret_CE_Pct == 0.0 && Led_k.BySeam.Midlife.Present_Bias_Regret_CE_Pct == 0.0 && ...
           Led_k.BySeam.Retirement.Present_Bias_Regret_CE_Pct == 0.0, ...
        'Internal time-consistent seams must keep Present_Bias_Regret_CE_Pct == 0.0 (zero double-counting).');
    assert(abs(Led_k.Table_SeamSummary{'Launch', 'QH_Regret_CE_Pct'} - S_ln.Present_Bias_Regret_CE_Pct) < 1e-15, ...
        'Table_SeamSummary.QH_Regret_CE_Pct must match BySeam.Launch.Present_Bias_Regret_CE_Pct.');
    assert(abs(Led_k.Aggregate.Total_Present_Bias_Regret_Pop_CE_Pct - S_ln.Present_Bias_Regret_CE_Pct) < 1e-15, ...
        'Aggregate.Total_Present_Bias_Regret_Pop_CE_Pct must match Launch Present_Bias_Regret_CE_Pct.');
    assert(abs(Led_k.Aggregate.Total_Present_Bias_Regret_BCurr_Yr - ...
               double(St_k.Params.CE_Monetary_Scale_Nat) * S_ln.Present_Bias_Regret_CE_Pct) < 1e-14, ...
        'Total_Present_Bias_Regret_BCurr_Yr must scale cleanly via CE_Monetary_Scale_Nat.');

    pre_pp_cell = St_k.MigMass.Seam_Flow_Matrices.PreParenting.Pre_Cohort_Dist;

    pp_pre_prim_vec(ib)   = sum(pre_pp_cell{end});
    pp_out_prim_vec(ib)   = sum(S_pp.Cohort_Flow_Dom_Pol(end, 1:(end - 1)));
    pp_pec_pct_vec(ib)    = S_pp.Pecuniary_Friction_PctGDP;
    pp_dis_ce_vec(ib)     = S_pp.Disruption_Cost_Pop_CE_Pct;
    pp_ev_stay_vec(ib)    = eval_preparenting_stay_ev(Pol_t1, pre_pp_cell, Regions, G);
    led_qh_reg_ce_vec(ib) = S_ln.Present_Bias_Regret_CE_Pct;
    led_qh_bcr_vec(ib)    = Led_k.Aggregate.Total_Present_Bias_Regret_BCurr_Yr;
    led_pp_sqz_ce_vec(ib) = S_pp.QH_Arrival_Stay_Squeeze_Pop_CE_Pct;
end

assert(all(diff(vnorm_prim_vec)  > 1e-6), 'V_Norm_QH(Primate) must increase strictly as beta_qh drops.');
assert(all(diff(launch_sh_prim)  > 1e-6), 'Launch_Reg_Shares(Primate) must increase strictly as beta_qh drops.');
assert(all(diff(launch_in_prim)  > 1e-6), 'Domestic Launch inflows into Primate Metro must increase strictly as beta_qh drops.');
assert(all(diff(kl_launch_vec)   > 1e-8), 'Launch KL divergence must increase strictly as beta_qh drops.');
assert(all(diff(regret_v_launch) > 1e-7), 'Ex-post Launch decision regret must increase strictly as beta_qh drops.');

pp_stay_regret = pp_ev_stay_vec(1) - pp_ev_stay_vec;
assert(all(diff(pp_pre_prim_vec) > 1e-6), 'PreParenting Primate pre-seam cohort share must increase strictly as beta_qh drops.');
assert(all(diff(pp_out_prim_vec) > 1e-6), 'Corrective PreParenting outbound migration from Primate must increase strictly as beta_qh drops.');
assert(all(diff(pp_pec_pct_vec)  > 1e-6), 'PreParenting pecuniary friction (% GDP) must increase strictly as beta_qh drops.');
assert(all(diff(pp_dis_ce_vec)   > 1e-6), 'PreParenting disruption cost (CE %) must increase strictly as beta_qh drops.');
assert(all(pp_stay_regret(2:end) > 1e-5) && all(diff(pp_stay_regret) > 1e-5), ...
    'PreParenting stay-in-place Phase-2 value regret must be positive and strictly monotonic in (1 - beta_qh).');

Led_dis_chk = Compute_Migration_Disruption_Ledger(St_tc_base, St_tc_base);
assert(Led_dis_chk.BySeam.Launch.Present_Bias_Regret_CE_Pct == 0.0 && ...
       Led_dis_chk.Aggregate.Total_Present_Bias_Regret_Pop_CE_Pct == 0.0 && ...
       Led_dis_chk.Aggregate.QH_PreParenting_Stay_Squeeze_Pop_CE_Pct == 0.0, ...
    'Disabled Wave M6 must report exact 0.0 Present_Bias_Regret_CE_Pct and arrival squeeze.');
assert(led_qh_reg_ce_vec(1) < 1e-14 && led_qh_bcr_vec(1) < 1e-14 && led_pp_sqz_ce_vec(1) < 1e-14, ...
    'Ledger Present_Bias_Regret_CE_Pct and PreParenting squeeze must vanish (< 1e-14) at beta_qh = 1.0.');
assert(all(diff(led_qh_reg_ce_vec) > 1e-6) && all(diff(led_qh_bcr_vec) > 1e-6), ...
    'Ledger Present_Bias_Regret_CE_Pct and BCurr/yr must increase strictly monotonically as beta_qh drops.');
assert(all(diff(led_pp_sqz_ce_vec) > 1e-6), ...
    'Ledger PreParenting QH_Arrival_Stay_Squeeze_Pop_CE_Pct must increase strictly monotonically as beta_qh drops.');

%% 5. TIER-2 (Enable_Newcomer_Whanau_Ramp) & dt = 5 INVARIANCE CHECKS
[P_t2, G_t2, jd_t2] = build_m6_fixture(3, true);
[V_t2, Pol_t2] = Solve_VFI_PhaseSplit( ...
    G_t2.n_d, G_t2.n_a, G_t2.n_z, G_t2.N_j, G_t2.d_grid, G_t2.a_grid, G_t2.z_grid, G_t2.pi_z, ...
    G_t2.ReturnFn, P_t2, G_t2.DiscountFactorParamNames, G_t2.vfo, Regions);
Cache_t2 = Precompute_HH_StationaryCache( ...
    Pol_t2, G_t2.n_d, G_t2.n_a, G_t2.n_z, G_t2.N_j, G_t2.d_grid, G_t2.a_grid, G_t2.pi_z, P_t2, G_t2.simo, Regions);

P_t2_tc = P_t2;
P_t2_tc.Enable_Seam1_QuasiHyperbolic_Bias = true;
P_t2_tc.Seam1_QuasiHyperbolic_Beta        = 1.00;
St_t2_tc = solve_m6_dynasty_state(P_t2_tc, V_t2, Pol_t2, Cache_t2, G_t2, jd_t2);

P_t2_qh = P_t2;
P_t2_qh.Enable_Seam1_QuasiHyperbolic_Bias = true;
P_t2_qh.Seam1_QuasiHyperbolic_Beta        = 0.70;
St_t2_qh = solve_m6_dynasty_state(P_t2_qh, V_t2, Pol_t2, Cache_t2, G_t2, jd_t2);

Led_t2_tc = Compute_Migration_Disruption_Ledger(St_t2_tc, St_t2_tc);
Led_t2_qh = Compute_Migration_Disruption_Ledger(St_t2_qh, St_t2_tc);
assert(St_t2_qh.IG_Diagnostics.Launch_QH.Launch_Reg_Shares_QH(end) > ...
       St_t2_tc.IG_Diagnostics.Launch_QH.Launch_Reg_Shares_QH(end) + 1e-4, ...
    'Tier-2 Primate Metro Launch share must rise under beta_qh = 0.70.');
assert(Led_t2_qh.BySeam.PreParenting.Whanau_Buffer_Penalty_CE_Pct > ...
       Led_t2_tc.BySeam.PreParenting.Whanau_Buffer_Penalty_CE_Pct + 1e-6, ...
    'Present-biased Metro Launch sorting must amplify Tier-2 PreParenting Whanau_Buffer_Penalty_CE_Pct.');
assert(Led_t2_qh.Aggregate.Newcomer_Share_Phase2_Nat_Pol > ...
       Led_t2_tc.Aggregate.Newcomer_Share_Phase2_Nat_Pol + 1e-5, ...
    'Corrective PreParenting outflows from Primate Metro must increase national Phase-2 Newcomer share.');

% Compact dt = 5 time-grid check
[P_dt5, G_dt5, jd_dt5] = build_m6_fixture(5, false);
[V_5, Pol_5] = Solve_VFI_PhaseSplit( ...
    G_dt5.n_d, G_dt5.n_a, G_dt5.n_z, G_dt5.N_j, G_dt5.d_grid, G_dt5.a_grid, G_dt5.z_grid, G_dt5.pi_z, ...
    G_dt5.ReturnFn, P_dt5, G_dt5.DiscountFactorParamNames, G_dt5.vfo, Regions);
Cache_5 = Precompute_HH_StationaryCache( ...
    Pol_5, G_dt5.n_d, G_dt5.n_a, G_dt5.n_z, G_dt5.N_j, G_dt5.d_grid, G_dt5.a_grid, G_dt5.pi_z, P_dt5, G_dt5.simo, Regions);
St_5_dis = solve_m6_dynasty_state(P_dt5, V_5, Pol_5, Cache_5, G_dt5, jd_dt5);

P_5_b1 = P_dt5;
P_5_b1.Enable_Seam1_QuasiHyperbolic_Bias = true;
P_5_b1.Seam1_QuasiHyperbolic_Beta        = 1.00;
St_5_b1 = solve_m6_dynasty_state(P_5_b1, V_5, Pol_5, Cache_5, G_dt5, jd_dt5);
assert(max(abs(St_5_b1.jequaloneDist.Launch_Reg_Shares - St_5_dis.jequaloneDist.Launch_Reg_Shares)) < 1e-14, ...
    'dt = 5 parity violated at beta_qh = 1.0.');

P_5_qh = P_dt5;
P_5_qh.Enable_Seam1_QuasiHyperbolic_Bias = true;
P_5_qh.Seam1_QuasiHyperbolic_Beta        = 0.70;
St_5_qh = solve_m6_dynasty_state(P_5_qh, V_5, Pol_5, Cache_5, G_dt5, jd_dt5);
assert(St_5_qh.IG_Diagnostics.Launch_QH.Launch_Reg_Shares_QH(end) > ...
       St_5_b1.IG_Diagnostics.Launch_QH.Launch_Reg_Shares_QH(end) + 1e-4 && ...
       St_5_qh.IG_Diagnostics.Launch_QH.EV_Launch_Regret_V > 1e-5, ...
    'dt = 5 grid must preserve Primate Metro over-migration and positive Launch regret under beta_qh < 1.');

fprintf('PASS: test_wave_m6_launch_qh_bias (schema, 0-ULP disabled, beta_qh=1 parity, Metro monotonicity & PreParenting regret).\n');
end

%% ========================================================================
%  SELF-CONTAINED TEST HELPERS
%% ========================================================================
function [P_base, G, jd_init] = build_m6_fixture(dt_yrs, enable_tier2)
P_base  = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), dt_yrs);
P_base  = Apply_Policy_Regime(P_base, 'SS0');
Regions = P_base.Regions;
N_reg   = numel(Regions);
J       = P_base.J;

P_base.PTypeWeights = [0.90 * P_base.Pop_Weights_4(:); 0.10 * P_base.Firm_Weights_4(:)];
P_base.agej         = 1:J;
P_base.beta_firm    = 0.9815 ^ double(P_base.dt);
if ~isfield(P_base, 'beta_hh')
    P_base.beta_hh = 0.980 ^ double(P_base.dt);
end
P_base.Enable_Lifecycle_Internal_Migration = true;
P_base.Enable_Newcomer_Whanau_Ramp         = logical(enable_tier2);
P_base.Enable_Seam1_QuasiHyperbolic_Bias   = false;

n_a1 = 5; n_h = 7; n_th = 3; N_z = 2;
a_vec  = linspace(0.0, 6.0, n_a1)';
h_vec  = [0.45; 0.65; 0.85; 1.00; 1.20; 1.45; 1.80];
th_vec = [0.75; 1.00; 1.30];
l_vec  = [0.0; 0.8];
ih_vec = [0.0; 0.2];
ic_vec = [0.0; 0.25; 0.50];
z_vec  = [0.85; 1.15];
pi_z_m = [0.85, 0.15; 0.15, 0.85];
k_vec  = linspace(0.5, 2.5, 4)';

% Inline anonymous handles (zero captured workspace upvalues for worker-pool safety):
%   - Phase 1 (agej < j_s1_start): youth urban career matching (+1.80*log(w_reg)), zero family crowding
%   - Phase 2 (j_s1_start <= agej <= j_s2_end): family housing crowding (-1.35*log(Q_reg)) & whanau support (+0.75*log(1+K_whanau))
%   - Post-parenting (agej > j_s2_end): non-tradable urban cost-of-living squeeze (-0.65*log(Q_reg))
apFn = @(ic, theta_c, dt) min(1.30, max(0.75, theta_c + 0.05 * ic * dt));
ret_hh_5d = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, w_reg, r, Q_reg, p_super, K_whanau, agej, Jr, j_s1_start, j_s2_end, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* (0.55 + 0.45 .* h) .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - (0.35 ./ (1.0 + 2.0 .* ((agej >= j_s1_start) & (agej <= j_s2_end)) .* K_whanau)) .* ic + 0.0 .* theta_c + 0.0 .* z)) ...
    + 0.25 .* log(max(0.1, h)) + 0.28 .* log(max(0.5, theta_c)) ...
    + (agej < j_s1_start) .* (1.80 .* log(max(0.5, w_reg))) ...
    + ((agej >= j_s1_start) & (agej <= j_s2_end)) .* (0.75 .* log(1.0 + max(0.0, K_whanau)) - 1.35 .* log(max(1.0, Q_reg))) ...
    - (agej > j_s2_end) .* (0.65 .* log(max(1.0, Q_reg))) ...
    - 0.35 .* (l .^ 2) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* (0.55 + 0.45 .* h) .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - (0.35 ./ (1.0 + 2.0 .* ((agej >= j_s1_start) & (agej <= j_s2_end)) .* K_whanau)) .* ic + 0.0 .* theta_c + 0.0 .* z) > 1e-6));
ret_hh_2d = @(l, Ih, ic, aprime, hprime, a, h, z, w_reg, r, Q_reg, p_super, agej, Jr, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* (0.55 + 0.45 .* h) .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.35 .* ic + 0.0 .* z)) ...
    + 0.25 .* log(max(0.1, h)) - 0.65 .* log(max(1.0, Q_reg)) - 0.35 .* (l .^ 2) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* (0.55 + 0.45 .* h) .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.35 .* ic + 0.0 .* z) > 1e-6));
ret_firm  = @(aprime, a, z, w_reg, r) ...
    (z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) ...
    + log(double((z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) > 1e-6));

n_d    = struct(); n_a    = struct(); n_z    = struct(); N_j  = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct(); pi_z = struct();
ReturnFn = struct(); DiscountFactorParamNames = struct();
vfo = struct(); vfo.ReturnFn_2d = struct(); simo = struct();
jd_init = struct();

for r_i = 1:N_reg
    ht = ['HH_',   Regions{r_i}];
    ft = ['Firm_', Regions{r_i}];
    n_d.(ft) = 0; n_a.(ft) = 4; n_z.(ft) = N_z; N_j.(ft) = Inf;
    d_grid.(ft) = []; a_grid.(ft) = k_vec; z_grid.(ft) = z_vec; pi_z.(ft) = pi_z_m;
    ReturnFn.(ft) = ret_firm; DiscountFactorParamNames.(ft) = {'beta_firm'};
    vfo.experienceasset.(ft) = 0; simo.experienceasset.(ft) = 0;

    n_d.(ht) = [numel(l_vec), numel(ih_vec), numel(ic_vec)];
    n_a.(ht) = [n_a1, n_h, n_th]; n_z.(ht) = N_z; N_j.(ht) = J;
    d_grid.(ht) = [l_vec; ih_vec; ic_vec]; a_grid.(ht) = [a_vec; h_vec; th_vec];
    z_grid.(ht) = z_vec; pi_z.(ht) = pi_z_m;
    ReturnFn.(ht) = ret_hh_5d; vfo.ReturnFn_2d.(ht) = ret_hh_2d;
    DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    vfo.experienceasset.(ht) = 1; vfo.aprimeFn.(ht) = apFn;
    simo.experienceasset.(ht) = 1; simo.aprimeFn.(ht) = apFn;

    jd0 = zeros(n_a1, n_h, n_th, N_z);
    jd0(2, :, :, :) = 1.0 / (n_h * n_th * N_z);
    jd_init.(ht) = jd0;
end

G = struct('n_d', n_d, 'n_a', n_a, 'n_z', n_z, 'N_j', N_j, ...
           'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid, 'pi_z', pi_z, ...
           'ReturnFn', ReturnFn, 'DiscountFactorParamNames', DiscountFactorParamNames, ...
           'vfo', vfo, 'simo', simo, 'n_a1', n_a1, 'n_h', n_h, 'n_th', n_th, 'N_z', N_z);
end

function State = solve_m6_dynasty_state(P_in, V, Pol, Cache, G, jd_init)
Regions = P_in.Regions;
N_reg   = numel(Regions);
P_cur   = P_in;
SD      = struct('ptweights', P_cur.PTypeWeights(:));
jd      = jd_init;
l_sh    = [];

for it = 1:35
    [SD, MM] = PushForward_HH_Dist(SD, jd, Cache, Regions, l_sh);
    P_cur.PTypeWeights(1:N_reg) = 0.90 * MM.HH_Pop_Shares(:);
    SD.ptweights = P_cur.PTypeWeights(:);
    [jd, IG] = Build_IntergenTransitionMatrix( ...
        SD, Pol, V, G.n_d, G.n_a, G.n_z, G.d_grid, G.a_grid, G.z_grid, G.pi_z, P_cur, Regions);
    l_sh = jd.Launch_Reg_Shares;
end
[SD, MM] = PushForward_HH_Dist(SD, jd, Cache, Regions, l_sh);
P_cur.PTypeWeights(1:N_reg) = 0.90 * MM.HH_Pop_Shares(:);
SD.ptweights = P_cur.PTypeWeights(:);
[jd, IG] = Build_IntergenTransitionMatrix( ...
    SD, Pol, V, G.n_d, G.n_a, G.n_z, G.d_grid, G.a_grid, G.z_grid, G.pi_z, P_cur, Regions);

State = struct('Params', P_cur, 'V', V, 'Policy', Pol, 'StationaryDist', SD, ...
               'jequaloneDist', jd, 'IG_Diagnostics', IG, 'MigMass', MM, ...
               'n_d', G.n_d, 'n_a', G.n_a, 'n_z', G.n_z, ...
               'd_grid', G.d_grid, 'a_grid', G.a_grid, 'z_grid', G.z_grid, 'pi_z', G.pi_z);
end

function ev_stay = eval_preparenting_stay_ev(Pol, pre_cell, Regions, G)
ev_stay = 0.0;
Meta_pp = Pol.MigSeams.PreParenting;
for r = 1:numel(Regions)
    ht   = ['HH_', Regions{r}];
    V_st = double(gather(Meta_pp.Origin.(ht).V_Stay_Origin));
    w_4d = reshape(double(gather(pre_cell{r})), [G.n_a1, G.n_h, G.n_th, G.N_z]);
    if size(V_st, 3) == 1 && G.n_th > 1
        w_4d = reshape(sum(w_4d, 3), [G.n_a1, G.n_h, 1, G.N_z]);
    end
    ev_stay = ev_stay + sum(w_4d(:) .* V_st(:));
end
end
