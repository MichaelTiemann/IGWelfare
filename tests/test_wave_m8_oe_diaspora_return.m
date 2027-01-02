function test_wave_m8_oe_diaspora_return()
%% WAVE M8.1b UNIT & INTEGRATION TEST: OE DIASPORA POOL & ENDOGENOUS BOOMERANG RETURN MIGRATION
% Verifies:
%   1. Declarative YAML schema defaults (Enable_OE_Return_Migration == false and 9 OE_* bounds)
%      across NZ, FI, and SE root & derived profiles (4reg & 5reg) and master-gate composition.
%   2. 0-ULP disabled identity (isequaln) when Enable_OE_Return_Migration == false and when
%      master Enable_Lifecycle_Internal_Migration == false.
%   3. Zero-return closed-exit parity (< 1e-14) when OE_Return_Base_Hazard_PreParenting == 0
%      and OE_Return_Base_Hazard_Midlife == 0, alongside positive overseas deposit & skill
%      accumulation inside DiasporaPool at w_External / Q_External.
%   4. Exact native cohort conservation (Domestic + Diaspora == 1 + M^OE_1 to < 1e-13) across
%      all ages 1..J, positive selection on skill h and deposit equity a among returners, and
%      strict boomerang lift under SS1/SS2 housing cooling (Q_reg < Q_reg_base) + ECE/school quality.
%   5. Composition with Tier-2 (Enable_Newcomer_Whanau_Ramp), Wave M7 (z_enc < 0 clean-parcel
%      entry), and dt = 5 time grids.

Ensure_Workbench_Initialized;
[~, vec_guard] = enable_vfi_cpu_accel('', {'FORCE_VECTORIZED'}); %#ok<NASGU>

%% 1. MULTI-TWIN SCHEMA DEFAULTS, INHERITANCE & MASTER-GATE COMPOSITION
profile_list = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'NZ_Ardern2017', ...
                'FI_Peruskoulu1967', 'FI_FBC1987', 'SE_Grundskola1962', 'SE_SCB1987'};
oe_req_fields = {'OE_Savings_Rate_External', 'OE_Rent_Cost_Rate_External', ...
                 'OE_Skill_Upgrade_Prob_5Yr', 'OE_Return_Base_Hazard_PreParenting', ...
                 'OE_Return_Base_Hazard_Midlife', 'OE_Return_Pecuniary_Cost', ...
                 'OE_Return_Home_Attachment', 'OE_Return_ECE_School_Elasticity', ...
                 'OE_Return_Logit_Dispersion'};

for kp = 1:numel(profile_list)
    pid   = profile_list{kp};
    P_chk = Configure_TimeGrid_Params(struct('Profile_ID', pid, 'Spatial_Mode', '4reg'), 5);
    assert(isfield(P_chk, 'Enable_OE_Return_Migration') && ~P_chk.Enable_OE_Return_Migration, ...
        sprintf('Enable_OE_Return_Migration must default to false in %s.', pid));
    for kf = 1:numel(oe_req_fields)
        fn = oe_req_fields{kf};
        assert(isfield(P_chk, fn) && isscalar(P_chk.(fn)) && isfinite(P_chk.(fn)), ...
            sprintf('Missing or non-finite %s in %s.', fn, pid));
    end
    assert(P_chk.OE_Return_Logit_Dispersion > 0.0 && P_chk.OE_Return_Base_Hazard_PreParenting > 0.0, ...
        sprintf('Invalid OE return defaults in %s.', pid));

    assert(~Resolve_Migration_Seam_Indices(P_chk).OE_Return_Migration_Enabled, ...
        'OE_Return_Migration_Enabled must default to false.');

    P_moff = P_chk;
    P_moff.Enable_Lifecycle_Internal_Migration = false;
    P_moff.Enable_OE_Return_Migration          = true;
    assert(~Resolve_Migration_Seam_Indices(P_moff).OE_Return_Migration_Enabled, ...
        'OE_Return_Migration_Enabled must stay false when master migration gate is false.');

    P_mon = P_chk;
    P_mon.Enable_Lifecycle_Internal_Migration = true;
    P_mon.Enable_OE_Return_Migration          = true;
    assert(Resolve_Migration_Seam_Indices(P_mon).OE_Return_Migration_Enabled, ...
        'OE_Return_Migration_Enabled must activate when both master and Wave M8 gates are true.');
end

%% 2. 0-ULP DISABLED & MASTER-GATE PARITY (dt = 3)
[P_base, G, jd_init] = build_m8_fixture(3, false, false);
Regions = P_base.Regions;
N_reg   = numel(Regions);

[V0, Pol0] = Solve_VFI_PhaseSplit( ...
    G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, G.z_grid, G.pi_z, ...
    G.ReturnFn, P_base, G.DiscountFactorParamNames, G.vfo, Regions);
Cache_off = Precompute_HH_StationaryCache( ...
    Pol0, G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, G.pi_z, P_base, G.simo, Regions);
assert(~Cache_off.OE_Return_Enabled && ~isfield(Cache_off, 'OE_Diaspora'), ...
    'Disabled Wave M8 must not attach Cache.OE_Diaspora.');

St_closed = solve_m8_dynasty_state(P_base, V0, Pol0, Cache_off, G, jd_init);
assert(~isfield(St_closed.jequaloneDist, 'OE_Diaspora_Dist_3D') && ...
       ~isfield(St_closed.IG_Diagnostics, 'OE_Diaspora_Launch') && ...
       ~isfield(St_closed.MigMass, 'Diaspora'), ...
    'Disabled Wave M8 must not attach OE diaspora fields to jequaloneDist, IG_Diagnostics, or MigMass.');
Led_closed = Compute_Migration_Disruption_Ledger(St_closed, St_closed);
assert(~Led_closed.Aggregate.OE_Return_Migration_Enabled_Pol && ...
       Led_closed.BySeam.Launch.OE_Return_Inflow_Share == 0.0 && ...
       Led_closed.BySeam.PreParenting.OE_Return_Inflow_Share == 0.0 && ...
       Led_closed.BySeam.Midlife.OE_Return_Inflow_Share == 0.0 && ...
       Led_closed.BySeam.Retirement.OE_Return_Inflow_Share == 0.0 && ...
       Led_closed.Aggregate.Total_OE_Return_Pop_Share_Pol == 0.0, ...
    'Disabled Wave M8 must report exact 0.0 OE_Return_Inflow_Share across all seams in ledger.');

% Master-gate false + Enable_OE_Return_Migration true -> 0-ULP identical to both false
P_moff_0 = St_closed.Params;
P_moff_0.Enable_Lifecycle_Internal_Migration = false;
P_moff_0.Enable_OE_Return_Migration          = false;
Cache_moff_0 = Precompute_HH_StationaryCache( ...
    Pol0, G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, G.pi_z, P_moff_0, G.simo, Regions);
[SD_m0, MM_m0] = PushForward_HH_Dist(St_closed.StationaryDist, jd_init, Cache_moff_0, Regions);
[jd_m0, IG_m0] = Build_IntergenTransitionMatrix( ...
    SD_m0, Pol0, V0, G.n_d, G.n_a, G.n_z, G.d_grid, G.a_grid, G.z_grid, G.pi_z, P_moff_0, Regions);

P_moff_1 = P_moff_0;
P_moff_1.Enable_OE_Return_Migration = true;
Cache_moff_1 = Precompute_HH_StationaryCache( ...
    Pol0, G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, G.pi_z, P_moff_1, G.simo, Regions);
[SD_m1, MM_m1] = PushForward_HH_Dist(St_closed.StationaryDist, jd_init, Cache_moff_1, Regions);
[jd_m1, IG_m1] = Build_IntergenTransitionMatrix( ...
    SD_m1, Pol0, V0, G.n_d, G.n_a, G.n_z, G.d_grid, G.a_grid, G.z_grid, G.pi_z, P_moff_1, Regions);
assert(isequaln(SD_m0, SD_m1) && isequaln(MM_m0, MM_m1) && isequaln(jd_m0, jd_m1) && isequaln(IG_m0, IG_m1), ...
    '0-ULP master-gate isolation violated when Enable_Lifecycle_Internal_Migration == false.');

%% 3. ZERO-RETURN CLOSED-EXIT PARITY (< 1e-14) & OVERSEAS DIASPORA ACCUMULATION
P_zret = P_base;
P_zret.Enable_OE_Return_Migration         = true;
P_zret.OE_Return_Base_Hazard_PreParenting = 0.0;
P_zret.OE_Return_Base_Hazard_Midlife      = 0.0;

Cache_zret = Precompute_HH_StationaryCache( ...
    Pol0, G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, G.pi_z, P_zret, G.simo, Regions);
assert(Cache_zret.OE_Return_Enabled && isfield(Cache_zret, 'OE_Diaspora'), ...
    'Cache.OE_Return_Enabled must be true when Wave M8 is active.');
St_zret = solve_m8_dynasty_state(P_zret, V0, Pol0, Cache_zret, G, jd_init);

assert(St_zret.MigMass.Seam_Flow_Matrices.PreParenting.OE_Return_Inflow_Share == 0.0 && ...
       St_zret.MigMass.Seam_Flow_Matrices.Midlife.OE_Return_Inflow_Share == 0.0, ...
    'Zero return hazards must yield exact 0.0 OE_Return_Inflow_Share.');
Led_zret = Compute_Migration_Disruption_Ledger(St_zret, St_closed);
assert(Led_zret.Aggregate.OE_Return_Migration_Enabled_Pol && ...
       Led_zret.BySeam.PreParenting.OE_Return_Inflow_Share == 0.0 && ...
       Led_zret.BySeam.Midlife.OE_Return_Inflow_Share == 0.0 && ...
       Led_zret.Aggregate.OE_Cumulative_Return_Share_Of_Emig_Pol == 0.0 && ...
       Led_zret.Aggregate.Total_OE_Return_Pop_Share_Pol == 0.0, ...
    'Zero return hazards must yield exact 0.0 ledger OE return shares.');
assert(max(abs(St_zret.MigMass.HH_Pop_Shares - St_closed.MigMass.HH_Pop_Shares)) < 1e-14 && ...
       max(abs(St_zret.MigMass.Pupil_Cohort_Mass_Vec(:) - St_closed.MigMass.Pupil_Cohort_Mass_Vec(:))) < 1e-14 && ...
       max(abs(St_zret.jequaloneDist.Launch_Reg_Shares - St_closed.jequaloneDist.Launch_Reg_Shares)) < 1e-14, ...
    'Zero return probability must reproduce closed-exit regional and pupil shares (< 1e-14).');
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    assert(max(abs(St_zret.StationaryDist.(ht)(:) - St_closed.StationaryDist.(ht)(:))) < 1e-14 && ...
           max(abs(St_zret.jequaloneDist.(ht)(:)  - St_closed.jequaloneDist.(ht)(:)))  < 1e-14, ...
        sprintf('Zero return probability drifted from closed-exit baseline in %s.', ht));
end

% Verify overseas deposit accumulation & career skill upgrading inside DiasporaPool
[a_emig_0, h_emig_0] = eval_3d_moments(St_zret.jequaloneDist.OE_Diaspora_Dist_3D, G);
[a_pool_pp, h_pool_pp] = eval_3d_moments(St_zret.MigMass.Seam_Flow_Matrices.PreParenting.OE_Pre_Diaspora_Dist, G);
[a_pool_ml, h_pool_ml] = eval_3d_moments(St_zret.MigMass.Seam_Flow_Matrices.Midlife.OE_Pre_Diaspora_Dist, G);
assert(a_pool_pp > a_emig_0 + 0.15 && a_pool_ml > a_pool_pp + 0.15, ...
    'DiasporaPool must accumulate liquid deposit equity across overseas working years.');
assert(h_pool_pp > h_emig_0 + 1e-3 && h_pool_ml > h_pool_pp + 1e-3, ...
    'DiasporaPool must accumulate human capital skill upgrades across overseas working years.');

%% 4. NATIVE COHORT CONSERVATION, POSITIVE (h, a) SELECTION & SS1/SS2 BOOMERANG LIFT
% Compare 3 regimes: (1) SS0 baseline, (2) SS1 Metro Housing Cooling, (3) SS1/SS2 Housing Cooling + ECE/School Quality
P_oe_ss0 = P_base;
P_oe_ss0.Enable_OE_Return_Migration = true;

P_oe_cool = P_oe_ss0;
q_cool_mult = [0.96, 0.92, 0.85, 0.76];
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    P_oe_cool.Q_reg.(ht) = P_base.Q_reg.(ht) * q_cool_mult(r);
end

P_oe_ss12 = P_oe_cool;
P_oe_ss12.G_ece_stage1 = P_base.G_ece1_sched(2) + 0.030;
P_oe_ss12.G_ece_stage2 = P_base.G_ece2_sched(2) + 0.030;
P_oe_ss12.G_ece        = P_oe_ss12.G_ece_stage1;

regimes = {P_oe_ss0, P_oe_cool, P_oe_ss12};
n_rg    = numel(regimes);

% Fixed-Launch-diaspora (ceteris-paribus boomerang pull) & full dynasty steady-state trackers
sr_pp_inflow_vec  = zeros(n_rg, 1);
sr_skill_flw_vec  = zeros(n_rg, 1);
sr_asset_flw_vec  = zeros(n_rg, 1);

pp_cond_ret_vec   = zeros(n_rg, 1);
ml_cond_ret_vec   = zeros(n_rg, 1);
cum_ret_sh_vec    = zeros(n_rg, 1);
nat_dom_end_vec   = zeros(n_rg, 1);
prim_ret_sh_vec   = zeros(n_rg, 1);
led_cum_ret_vec   = zeros(n_rg, 1);
led_sr_delta_vec  = zeros(n_rg, 1);
jd_ss0_fixed      = struct();
St_oe_ss0_ref     = struct();
St_sr_ss0_ref     = struct();

for ir = 1:n_rg
    P_r = regimes{ir};
    if ir == 1
        V_r   = V0;
        Pol_r = Pol0;
    else
        [V_r, Pol_r] = Solve_VFI_PhaseSplit( ...
            G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, G.z_grid, G.pi_z, ...
            G.ReturnFn, P_r, G.DiscountFactorParamNames, G.vfo, Regions);
    end
    Cache_r = Precompute_HH_StationaryCache( ...
        Pol_r, G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, G.pi_z, P_r, G.simo, Regions);
    St_r = solve_m8_dynasty_state(P_r, V_r, Pol_r, Cache_r, G, jd_init);
    if ir == 1
        jd_ss0_fixed  = St_r.jequaloneDist;
        St_oe_ss0_ref = St_r;
    end
    D_r = St_r.MigMass.Diaspora;

    % Hard native-born cohort conservation (Domestic + Diaspora == 1 + M^OE_1) across all J ages
    tot_target = 1.0 + D_r.Init_Relative_Dom_Mass;
    assert(max(abs(D_r.Total_Rel_Cohort_By_Age - tot_target)) < 1e-13, ...
        sprintf('Combined domestic + diaspora cohort mass conservation violated in regime %d.', ir));
    assert(max(abs((D_r.Native_Cohort_Dom_Share_By_Age + D_r.Native_Cohort_Diaspora_Share_By_Age) - 1.0)) < 1e-14, ...
        'Native domestic + diaspora cohort shares must sum to 1 at every age.');

    SF_pp = St_r.MigMass.Seam_Flow_Matrices.PreParenting;
    SF_ml = St_r.MigMass.Seam_Flow_Matrices.Midlife;
    RO_pp = Cache_r.OE_Diaspora.ReturnOps.PreParenting;

    % Evaluate skill & deposit moments of domestic Launch cohort vs returning PreParenting diaspora
    [a_dom_j1, h_dom_j1] = eval_dom_launch_moments(St_r, Regions, G);
    [a_ret_pp, h_ret_pp, a_stay_pp, ~, ~] = eval_returner_moments(SF_pp.OE_Pre_Diaspora_Dist, RO_pp, G);
    assert(h_ret_pp > h_dom_j1 + 0.05 && a_ret_pp > a_dom_j1 + 0.25, ...
        'Returning OE diaspora must exhibit strong positive skill h and deposit equity a relative to domestic Launch.');
    assert(a_ret_pp > a_stay_pp + 1e-3, ...
        'Returning OE diaspora must be positively selected on accumulated liquid deposit equity a.');

    % 4a. Fixed-Launch-diaspora boomerang evaluation (holding Age-20 diaspora jd_ss0_fixed constant)
    [SD_sr, MM_sr] = PushForward_HH_Dist(struct('ptweights', P_r.PTypeWeights(:)), jd_ss0_fixed, Cache_r, Regions);
    St_sr = St_r;
    St_sr.StationaryDist = SD_sr;
    St_sr.MigMass        = MM_sr;
    if ir == 1
        St_sr_ss0_ref = St_sr;
    end
    Led_sr = Compute_Migration_Disruption_Ledger(St_sr, St_sr_ss0_ref);
    led_sr_delta_vec(ir) = Led_sr.BySeam.PreParenting.Delta_OE_Return_Inflow_Share;
    SF_sr_pp   = MM_sr.Seam_Flow_Matrices.PreParenting;
    [a_sr, h_sr, ~, ~, m_sr] = eval_returner_moments(SF_sr_pp.OE_Pre_Diaspora_Dist, RO_pp, G);
    sr_pp_inflow_vec(ir) = SF_sr_pp.OE_Return_Inflow_Share;
    sr_skill_flw_vec(ir) = m_sr * h_sr;
    sr_asset_flw_vec(ir) = m_sr * a_sr;

    % 4b. Full dynasty steady-state conditional return rates & cumulative native retention
    assert(SF_pp.OE_Return_Inflow_Share > 1e-4 && SF_ml.OE_Return_Inflow_Share > 1e-4, ...
        'Active PreParenting & Midlife OE_Return_Inflow_Share must be strictly positive.');
    pp_cond_ret_vec(ir) = SF_pp.OE_Conditional_Return_Share;
    ml_cond_ret_vec(ir) = SF_ml.OE_Conditional_Return_Share;
    cum_ret_sh_vec(ir)  = D_r.Cumulative_Return_Share_Of_Emig;
    nat_dom_end_vec(ir) = D_r.Native_Cohort_Dom_Share_By_Age(end);
    prim_ret_sh_vec(ir) = D_r.Cumulative_Return_By_Reg(end) / max(1e-15, sum(D_r.Cumulative_Return_By_Reg));

    % Verify read-only Compute_Migration_Disruption_Ledger OE_Return_Inflow_Share & Aggregate parity
    St_r_cp   = St_r;
    St_ref_cp = St_oe_ss0_ref;
    Led_r     = Compute_Migration_Disruption_Ledger(St_r, St_oe_ss0_ref);
    assert(isequaln(St_r, St_r_cp) && isequaln(St_oe_ss0_ref, St_ref_cp), ...
        'Compute_Migration_Disruption_Ledger mutated input state under Wave M8.');
    assert(Led_r.Aggregate.OE_Return_Migration_Enabled_Pol && ...
           Led_r.BySeam.Launch.OE_Return_Inflow_Share == 0.0 && ...
           Led_r.BySeam.Retirement.OE_Return_Inflow_Share == 0.0, ...
        'Launch and Retirement must report exact 0.0 OE_Return_Inflow_Share.');
    assert(abs(Led_r.BySeam.PreParenting.OE_Return_Inflow_Share - SF_pp.OE_Return_Inflow_Share) < 1e-15 && ...
           abs(Led_r.BySeam.Midlife.OE_Return_Inflow_Share      - SF_ml.OE_Return_Inflow_Share) < 1e-15 && ...
           abs(Led_r.BySeam.PreParenting.OE_Conditional_Return_Share_Pol - SF_pp.OE_Conditional_Return_Share) < 1e-15 && ...
           abs(Led_r.BySeam.Midlife.OE_Conditional_Return_Share_Pol      - SF_ml.OE_Conditional_Return_Share) < 1e-15, ...
        'Ledger BySeam OE_Return_Inflow_Share / Conditional_Return_Share drifted from Seam_Flow_Matrices.');
    assert(abs(Led_r.Aggregate.OE_Native_Dom_Share_Terminal_Pol - D_r.Native_Cohort_Dom_Share_By_Age(end)) < 1e-15, ...
        'Ledger Aggregate.OE_Native_Dom_Share_Terminal_Pol mismatch.');
    led_cum_ret_vec(ir) = Led_r.Aggregate.OE_Cumulative_Return_Share_Of_Emig_Pol;
end

% Ceteris-paribus (fixed Launch diaspora) unconditional inflow & repatriated skill/deposit monotonicity
assert(all(diff(sr_pp_inflow_vec) > 1e-4), ...
    'Fixed-diaspora PreParenting OE_Return_Inflow_Share must rise strictly across SS0 -> Housing Cooling -> SS1/SS2.');
assert(all(diff(sr_skill_flw_vec) > 1e-4) && all(diff(sr_asset_flw_vec) > 1e-4), ...
    'Fixed-diaspora repatriated human-capital h and deposit-equity a flows must rise strictly under SS1/SS2 reforms.');

% Long-run dynasty conditional return hazards, cumulative emigrant return, and native retention monotonicity
assert(all(diff(pp_cond_ret_vec) > 1e-3), ...
    'Dynasty PreParenting OE_Conditional_Return_Share must rise strictly across SS0 -> Housing Cooling -> SS1/SS2.');
assert(all(diff(ml_cond_ret_vec) > 1e-3), ...
    'Dynasty Midlife OE_Conditional_Return_Share must rise strictly across SS0 -> Housing Cooling -> SS1/SS2.');
assert(all(diff(cum_ret_sh_vec) > 1e-3), ...
    'Cumulative share of Launch emigrants returning home must rise strictly under housing cooling & ECE/school quality.');
assert(all(diff(nat_dom_end_vec) > 1e-4), ...
    'Post-Midlife domestic share of native-born cohort must rise strictly across SS0 -> Housing Cooling -> SS1/SS2.');
assert(prim_ret_sh_vec(2) > prim_ret_sh_vec(1) + 1e-2, ...
    'Metro housing cooling must strictly increase Primate Metro share of returning OE diaspora.');
assert(abs(led_sr_delta_vec(1)) < 1e-15 && all(diff(led_sr_delta_vec) > 1e-4), ...
    'Ledger fixed-diaspora Delta_OE_Return_Inflow_Share must be 0 at SS0 and rise strictly under reforms.');
assert(all(diff(led_cum_ret_vec) > 1e-3), ...
    'Ledger Aggregate.OE_Cumulative_Return_Share_Of_Emig_Pol must rise strictly across regimes.');

%% 5. TIER-2 (Enable_Newcomer_Whanau_Ramp), WAVE M7 (SIGNED z_enc < 0) & dt = 5 COMPOSITION
% 5a. Tier-2 Newcomer composition (including intra-Phase-2 Midlife = 36.0)
[P_t2, G_t2, jd_t2] = build_m8_fixture(3, true, false);
P_t2.Midlife_Seam_Age = 36.0;
[V_t2, Pol_t2] = Solve_VFI_PhaseSplit( ...
    G_t2.n_d, G_t2.n_a, G_t2.n_z, G_t2.N_j, G_t2.d_grid, G_t2.a_grid, G_t2.z_grid, G_t2.pi_z, ...
    G_t2.ReturnFn, P_t2, G_t2.DiscountFactorParamNames, G_t2.vfo, Regions);
Cache_t2_no_oe = Precompute_HH_StationaryCache( ...
    Pol_t2, G_t2.n_d, G_t2.n_a, G_t2.n_z, G_t2.N_j, G_t2.d_grid, G_t2.a_grid, G_t2.pi_z, P_t2, G_t2.simo, Regions);
St_t2_no_oe = solve_m8_dynasty_state(P_t2, V_t2, Pol_t2, Cache_t2_no_oe, G_t2, jd_t2);

P_t2_oe = P_t2;
P_t2_oe.Enable_OE_Return_Migration = true;
Cache_t2_oe = Precompute_HH_StationaryCache( ...
    Pol_t2, G_t2.n_d, G_t2.n_a, G_t2.n_z, G_t2.N_j, G_t2.d_grid, G_t2.a_grid, G_t2.pi_z, P_t2_oe, G_t2.simo, Regions);
St_t2_oe = solve_m8_dynasty_state(P_t2_oe, V_t2, Pol_t2, Cache_t2_oe, G_t2, jd_t2);

j_out_p2 = setdiff(1:P_t2.J, P_t2.j_s1_start:P_t2.j_s2_end);
assert(max(abs(St_t2_oe.MigMass.Diaspora.Total_Rel_Cohort_By_Age - (1.0 + St_t2_oe.MigMass.Diaspora.Init_Relative_Dom_Mass))) < 1e-13, ...
    'Tier-2 + Wave M8 native cohort conservation violated.');
assert(max(max(abs(St_t2_oe.MigMass.Newcomer_Age_Reg_Mass(:, j_out_p2)))) < 1e-15, ...
    'Tier-2 + Wave M8 Newcomer mass must re-merge cleanly entering Phase 3.');
assert(St_t2_oe.MigMass.Newcomer_Share_Phase2_Nat > St_t2_no_oe.MigMass.Newcomer_Share_Phase2_Nat + 1e-4, ...
    'Returning OE diaspora at PreParenting & Midlife must enter Phase-2 Newcomer channel.');

% 5b. Wave M7 signed z_enc < 0 composition: overseas diaspora & return blocks must stay 100% on clean z > 0
[P_m78, G_m78, jd_m78] = build_m8_fixture(3, false, true);
P_m78.Enable_Hazard_Retreat_Migration = true;
P_m78.Enable_OE_Return_Migration      = true;
[V_m78, Pol_m78] = Solve_VFI_PhaseSplit( ...
    G_m78.n_d, G_m78.n_a, G_m78.n_z, G_m78.N_j, G_m78.d_grid, G_m78.a_grid, G_m78.z_grid, G_m78.pi_z, ...
    G_m78.ReturnFn, P_m78, G_m78.DiscountFactorParamNames, G_m78.vfo, Regions);
Cache_m78 = Precompute_HH_StationaryCache( ...
    Pol_m78, G_m78.n_d, G_m78.n_a, G_m78.n_z, G_m78.N_j, G_m78.d_grid, G_m78.a_grid, G_m78.pi_z, P_m78, G_m78.simo, Regions);
St_m78 = solve_m8_dynasty_state(P_m78, V_m78, Pol_m78, Cache_m78, G_m78, jd_m78);

oe_d3_haz = St_m78.jequaloneDist.OE_Diaspora_Dist_3D(:, :, G_m78.haz_ix);
assert(max(abs(oe_d3_haz(:))) == 0.0, 'Launch OE_Diaspora_Dist_3D must carry zero mass on z_enc < 0.');
N_a_m78  = G_m78.n_a1 * G_m78.n_h * G_m78.n_th;
haz_rows = (2 * N_a_m78 + 1):(G_m78.N_z * N_a_m78);
for r = 1:N_reg
    B_ret = Cache_m78.OE_Diaspora.ReturnOps.PreParenting.Return_Blocks{r};
    assert(nnz(B_ret(haz_rows, :)) == 0, 'Returning OE diaspora must never land on domestic hazard parcels (z_enc < 0).');
end

% 5c. Compact dt = 5 time-grid parity & conservation
[P_5, G_5, jd_5] = build_m8_fixture(5, false, false);
[V_5, Pol_5] = Solve_VFI_PhaseSplit( ...
    G_5.n_d, G_5.n_a, G_5.n_z, G_5.N_j, G_5.d_grid, G_5.a_grid, G_5.z_grid, G_5.pi_z, ...
    G_5.ReturnFn, P_5, G_5.DiscountFactorParamNames, G_5.vfo, Regions);
Cache_5_off = Precompute_HH_StationaryCache( ...
    Pol_5, G_5.n_d, G_5.n_a, G_5.n_z, G_5.N_j, G_5.d_grid, G_5.a_grid, G_5.pi_z, P_5, G_5.simo, Regions);
St_5_off = solve_m8_dynasty_state(P_5, V_5, Pol_5, Cache_5_off, G_5, jd_5);

P_5_z = P_5;
P_5_z.Enable_OE_Return_Migration         = true;
P_5_z.OE_Return_Base_Hazard_PreParenting = 0.0;
P_5_z.OE_Return_Base_Hazard_Midlife      = 0.0;
Cache_5_z = Precompute_HH_StationaryCache( ...
    Pol_5, G_5.n_d, G_5.n_a, G_5.n_z, G_5.N_j, G_5.d_grid, G_5.a_grid, G_5.pi_z, P_5_z, G_5.simo, Regions);
St_5_z = solve_m8_dynasty_state(P_5_z, V_5, Pol_5, Cache_5_z, G_5, jd_5);
assert(max(abs(St_5_z.MigMass.HH_Pop_Shares - St_5_off.MigMass.HH_Pop_Shares)) < 1e-14, ...
    'dt = 5 zero-return parity violated.');

P_5_on = P_5;
P_5_on.Enable_OE_Return_Migration = true;
Cache_5_on = Precompute_HH_StationaryCache( ...
    Pol_5, G_5.n_d, G_5.n_a, G_5.n_z, G_5.N_j, G_5.d_grid, G_5.a_grid, G_5.pi_z, P_5_on, G_5.simo, Regions);
St_5_on = solve_m8_dynasty_state(P_5_on, V_5, Pol_5, Cache_5_on, G_5, jd_5);
assert(max(abs(St_5_on.MigMass.Diaspora.Total_Rel_Cohort_By_Age - (1.0 + St_5_on.MigMass.Diaspora.Init_Relative_Dom_Mass))) < 1e-13 && ...
       St_5_on.MigMass.Diaspora.Cumulative_Return_Share_Of_Emig > 1e-3, ...
    'dt = 5 Wave M8 conservation or positive return flow failed.');

fprintf('PASS: test_wave_m8_oe_diaspora_return (schema, 0-ULP disabled, zero-return parity, conservation, SS1/SS2 skill/deposit lift & Tier-2/M7).\n');
end

%% ========================================================================
%  SELF-CONTAINED WAVE M8 FIXTURE & MOMENT HELPERS
%% ========================================================================
function [P_base, G, jd_init] = build_m8_fixture(dt_yrs, enable_tier2, use_signed_z)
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
P_base.Q_reg_base     = P_base.Q_reg;
P_base.w_reg_base     = P_base.w_reg;
P_base.G_ece_stage1   = P_base.G_ece1_sched(1);
P_base.G_ece_stage2   = P_base.G_ece2_sched(1);
P_base.G_ece          = P_base.G_ece_stage1;

P_base.Enable_Lifecycle_Internal_Migration = true;
P_base.Enable_Newcomer_Whanau_Ramp         = logical(enable_tier2);
P_base.Enable_Hazard_Retreat_Migration     = false;
P_base.Enable_OE_Return_Migration          = false;

n_a1 = 9; n_h = 7; n_th = 3;
a_vec  = [0.00; 0.15; 0.35; 0.65; 1.05; 1.60; 2.35; 3.50; 5.50];
h_vec  = [0.45; 0.65; 0.85; 1.00; 1.20; 1.45; 1.80];
th_vec = [0.75; 1.00; 1.30];
l_vec  = [0.0; 0.8];
ih_vec = [0.0; 0.2];
ic_vec = [0.0; 0.25; 0.50];
k_vec  = linspace(0.5, 2.5, 4)';

z_clean  = [0.85; 1.15];
pi_clean = [0.85, 0.15; 0.15, 0.85];
if use_signed_z
    z_hh     = [z_clean; -z_clean];
    N_z      = 4;
    clean_ix = [1, 2];
    haz_ix   = [3, 4];
else
    z_hh     = z_clean;
    N_z      = 2;
    clean_ix = [1, 2];
    haz_ix   = zeros(1, 0);
end

apFn = @(ic, theta_c, dt) min(1.30, max(0.75, theta_c + 0.05 * ic * dt));
ret_hh_5d = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, w_reg, r, Q_reg, p_super, K_whanau, G_ece_stage1, G_ece_stage2, agej, Jr, j_s1_start, j_s2_end, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* abs(z) .* (0.55 + 0.45 .* h) .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.02 * dt) .* h) - 0.15 .* Ih - (0.35 ./ (1.0 + 2.0 .* ((agej >= j_s1_start) & (agej <= j_s2_end)) .* K_whanau)) .* ic - double(z < 0.0) .* (0.02 .* Q_reg .* h) + 0.0 .* theta_c + 0.0 .* z)) ...
    + 0.45 .* log(max(0.1, h)) + 0.28 .* log(max(0.5, theta_c)) ...
    + ((agej >= j_s1_start) & (agej <= j_s2_end)) .* (0.35 .* log(1.0 + max(0.0, K_whanau)) + 1.20 .* h .* (G_ece_stage1 + G_ece_stage2) - 0.45 .* log(max(1.0, Q_reg))) ...
    - 0.045 .* double(z < 0.0) - 0.35 .* (l .^ 2) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* abs(z) .* (0.55 + 0.45 .* h) .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.02 * dt) .* h) - 0.15 .* Ih - (0.35 ./ (1.0 + 2.0 .* ((agej >= j_s1_start) & (agej <= j_s2_end)) .* K_whanau)) .* ic - double(z < 0.0) .* (0.02 .* Q_reg .* h) + 0.0 .* theta_c + 0.0 .* z) > 1e-6));
ret_hh_2d = @(l, Ih, ic, aprime, hprime, a, h, z, w_reg, r, Q_reg, p_super, agej, Jr, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* abs(z) .* (0.55 + 0.45 .* h) .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.02 * dt) .* h) - 0.15 .* Ih - 0.35 .* ic - double(z < 0.0) .* (0.02 .* Q_reg .* h) + 0.0 .* z)) ...
    + 0.45 .* log(max(0.1, h)) - 0.25 .* log(max(1.0, Q_reg)) - 0.045 .* double(z < 0.0) - 0.35 .* (l .^ 2) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* abs(z) .* (0.55 + 0.45 .* h) .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.02 * dt) .* h) - 0.15 .* Ih - 0.35 .* ic - double(z < 0.0) .* (0.02 .* Q_reg .* h) + 0.0 .* z) > 1e-6));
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
    n_d.(ft) = 0; n_a.(ft) = 4; n_z.(ft) = 2; N_j.(ft) = Inf;
    d_grid.(ft) = []; a_grid.(ft) = k_vec; z_grid.(ft) = z_clean; pi_z.(ft) = pi_clean;
    ReturnFn.(ft) = ret_firm; DiscountFactorParamNames.(ft) = {'beta_firm'};
    vfo.experienceasset.(ft) = 0; simo.experienceasset.(ft) = 0;

    n_d.(ht) = [numel(l_vec), numel(ih_vec), numel(ic_vec)];
    n_a.(ht) = [n_a1, n_h, n_th]; n_z.(ht) = N_z; N_j.(ht) = J;
    d_grid.(ht) = [l_vec; ih_vec; ic_vec]; a_grid.(ht) = [a_vec; h_vec; th_vec];
    z_grid.(ht) = z_hh;
    if use_signed_z
        pi_z.(ht) = [0.92 .* pi_clean, 0.08 .* pi_clean; zeros(2, 2), pi_clean];
    else
        pi_z.(ht) = pi_clean;
    end
    ReturnFn.(ht) = ret_hh_5d; vfo.ReturnFn_2d.(ht) = ret_hh_2d;
    DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    vfo.experienceasset.(ht) = 1; vfo.aprimeFn.(ht) = apFn;
    simo.experienceasset.(ht) = 1; simo.aprimeFn.(ht) = apFn;

    jd0 = zeros(n_a1, n_h, n_th, N_z);
    jd0(1:3, 2:5, :, clean_ix) = 1.0 / (3 * 4 * n_th * numel(clean_ix));
    jd_init.(ht) = jd0;
end

G = struct('n_d', n_d, 'n_a', n_a, 'n_z', n_z, 'N_j', N_j, ...
           'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid, 'pi_z', pi_z, ...
           'ReturnFn', ReturnFn, 'DiscountFactorParamNames', DiscountFactorParamNames, ...
           'vfo', vfo, 'simo', simo, 'n_a1', n_a1, 'n_h', n_h, 'n_th', n_th, 'N_z', N_z, ...
           'a_vec', a_vec, 'h_vec', h_vec, 'clean_ix', clean_ix, 'haz_ix', haz_ix);
end

function State = solve_m8_dynasty_state(P_in, V, Pol, Cache, G, jd_init)
Regions = P_in.Regions;
N_reg   = numel(Regions);
P_cur   = P_in;
SD      = struct('ptweights', P_cur.PTypeWeights(:));
jd      = jd_init;

for it = 1:35
    [SD, MM] = PushForward_HH_Dist(SD, jd, Cache, Regions);
    P_cur.PTypeWeights(1:N_reg) = 0.90 * MM.HH_Pop_Shares(:);
    SD.ptweights = P_cur.PTypeWeights(:);
    [jd, IG] = Build_IntergenTransitionMatrix( ...
        SD, Pol, V, G.n_d, G.n_a, G.n_z, G.d_grid, G.a_grid, G.z_grid, G.pi_z, P_cur, Regions);
end
[SD, MM] = PushForward_HH_Dist(SD, jd, Cache, Regions);
P_cur.PTypeWeights(1:N_reg) = 0.90 * MM.HH_Pop_Shares(:);
SD.ptweights = P_cur.PTypeWeights(:);
[jd, IG] = Build_IntergenTransitionMatrix( ...
    SD, Pol, V, G.n_d, G.n_a, G.n_z, G.d_grid, G.a_grid, G.z_grid, G.pi_z, P_cur, Regions);

State = struct('Params', P_cur, 'V', V, 'Policy', Pol, 'StationaryDist', SD, ...
               'jequaloneDist', jd, 'IG_Diagnostics', IG, 'MigMass', MM, ...
               'n_d', G.n_d, 'n_a', G.n_a, 'n_z', G.n_z, ...
               'd_grid', G.d_grid, 'a_grid', G.a_grid, 'z_grid', G.z_grid, 'pi_z', G.pi_z);
end

function [mean_a, mean_h] = eval_3d_moments(dist_raw, G)
D3   = reshape(double(gather(dist_raw)), [G.n_a1, G.n_h, G.N_z]);
tot  = max(1e-15, sum(D3(:)));
ma_v = reshape(sum(D3, [2, 3]), [G.n_a1, 1]) / tot;
mh_v = reshape(sum(D3, [1, 3]), [G.n_h,  1]) / tot;
mean_a = sum(ma_v .* G.a_vec(:));
mean_h = sum(mh_v .* G.h_vec(:));
end

function [mean_a, mean_h] = eval_dom_launch_moments(State, Regions, G)
w_j1 = State.jequaloneDist.Launch_Reg_Shares(:);
D4_agg = zeros(G.n_a1, G.n_h, G.n_th, G.N_z);
for r = 1:numel(Regions)
    ht = ['HH_', Regions{r}];
    D4_agg = D4_agg + w_j1(r) .* double(gather(State.jequaloneDist.(ht)));
end
D3 = reshape(sum(D4_agg, 3), [G.n_a1, G.n_h, G.N_z]);
[mean_a, mean_h] = eval_3d_moments(D3, G);
end

function [a_ret, h_ret, a_stay, h_stay, mass_ret] = eval_returner_moments(oe_pre_vec, ROp, G)
D_pre    = reshape(double(gather(oe_pre_vec)), [G.n_a1, G.n_h, G.N_z]);
p_ret_3d = sum(ROp.Choice_Prob_Dom, 4);
D_ret    = D_pre .* p_ret_3d;
D_stay   = D_pre .* ROp.Stay_Abroad_Prob;
mass_ret = sum(D_ret(:));
[a_ret,  h_ret]  = eval_3d_moments(D_ret,  G);
[a_stay, h_stay] = eval_3d_moments(D_stay, G);
end
