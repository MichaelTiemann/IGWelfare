function test_wave_m7_hazard_retreat_migration()
%% WAVE M7.1b UNIT & INTEGRATION TEST: HAZARD-ZONE MANAGED RETREAT (z_enc < 0 -> +abs(z_enc))
% Verifies:
%   1. Declarative YAML schema defaults (Enable_Hazard_Retreat_Migration == false,
%      0.0 <= Hazard_Buyout_Recovery_Share <= 1.0) across NZ/FI/SE profiles, master-gate
%      composition in Resolve_Migration_Seam_Indices, and IGWelfare:InvalidHazardBuyoutShare check.
%   2. 0-ULP disabled identity (isequaln), 0-ULP full-solve invariance on purely clean grids
%      (z_enc > 0), and 0-ULP clean-parcel slice invariance inside Apply_PhaseSeam_Migration_VFI
%      across all lambda_buyout in [0.00, 0.35, 0.70, 1.00].
%   3. Exact sparse forward-block routing (z_enc < 0 -> +abs(z_enc) for movers r' ~= r,
%      absorbing z_enc < 0 retention for stayers r' == r, < 1e-14 Markov column conservation,
%      and permutation invariance on non-contiguous interleaved z_enc grids).
%   4. Monotonicity in Hazard_Buyout_Recovery_Share (lambda_buyout in [0.00, 0.35, 0.70, 1.00]):
%      shrinking infeasible/stranded hazard nodes, strictly falling hazard-parcel stayer share
%      and post-seam national hazard-zone population share, strictly rising retreat outflows,
%      and strictly rising hazard-parcel welfare V(z_enc < 0).
%   5. ReusePostParenting cache safety across lambda_buyout changes and Tier-2
%      (Enable_Newcomer_Whanau_Ramp) forward mass conservation + Phase-3 re-merge.

Ensure_Workbench_Initialized;
[~, vec_guard] = enable_vfi_cpu_accel('', {'FORCE_VECTORIZED'}); %#ok<NASGU>

%% 1. SCHEMA DEFAULTS, INHERITANCE & MASTER-GATE COMPOSITION
profile_list = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_Peruskoulu1967', 'FI_FBC1987', 'SE_Grundskola1962'};
for kp = 1:numel(profile_list)
    pid   = profile_list{kp};
    P_chk = Configure_TimeGrid_Params(struct('Profile_ID', pid), 5);
    assert(isfield(P_chk, 'Enable_Hazard_Retreat_Migration') && ~P_chk.Enable_Hazard_Retreat_Migration, ...
        sprintf('Enable_Hazard_Retreat_Migration must default to false in %s.', pid));
    assert(isfield(P_chk, 'Hazard_Buyout_Recovery_Share') && isscalar(P_chk.Hazard_Buyout_Recovery_Share) && ...
           P_chk.Hazard_Buyout_Recovery_Share >= 0.0 && P_chk.Hazard_Buyout_Recovery_Share <= 1.0, ...
        sprintf('Hazard_Buyout_Recovery_Share out of [0, 1] bounds in %s.', pid));

    Plan_off = Resolve_Migration_Seam_Indices(P_chk);
    assert(~Plan_off.Hazard_Retreat_Enabled, 'Hazard_Retreat_Enabled must default to false.');

    P_moff = P_chk;
    P_moff.Enable_Lifecycle_Internal_Migration = false;
    P_moff.Enable_Hazard_Retreat_Migration     = true;
    assert(~Resolve_Migration_Seam_Indices(P_moff).Hazard_Retreat_Enabled, ...
        'Hazard_Retreat_Enabled must remain false when master migration gate is false.');

    P_mon = P_chk;
    P_mon.Enable_Lifecycle_Internal_Migration = true;
    P_mon.Enable_Hazard_Retreat_Migration     = true;
    assert(Resolve_Migration_Seam_Indices(P_mon).Hazard_Retreat_Enabled, ...
        'Hazard_Retreat_Enabled must activate when both master and Wave M7 gates are true.');
end

%% 2. 0-ULP CLEAN-PARCEL & DISABLED INVARIANCE
% 2a. Purely clean z_grid (z_enc > 0): Wave M7 true vs false is 0-ULP identical across VFI & forward push
[P_cln, G_cln, jd_cln] = build_m7_fixture(false, false);
Regions = P_cln.Regions;
N_reg   = numel(Regions);

[V_cln_off, Pol_cln_off] = Solve_VFI_PhaseSplit( ...
    G_cln.n_d, G_cln.n_a, G_cln.n_z, G_cln.N_j, G_cln.d_grid, G_cln.a_grid, G_cln.z_grid, G_cln.pi_z, ...
    G_cln.ReturnFn, P_cln, G_cln.DiscountFactorParamNames, G_cln.vfo, Regions);
Cache_cln_off = Precompute_HH_StationaryCache( ...
    Pol_cln_off, G_cln.n_d, G_cln.n_a, G_cln.n_z, G_cln.N_j, G_cln.d_grid, G_cln.a_grid, G_cln.pi_z, P_cln, G_cln.simo, Regions);
[SD_cln_off, MM_cln_off] = PushForward_HH_Dist( ...
    struct('ptweights', P_cln.PTypeWeights(:)), jd_cln, Cache_cln_off, Regions);

P_cln_on = P_cln;
P_cln_on.Enable_Hazard_Retreat_Migration = true;
P_cln_on.Hazard_Buyout_Recovery_Share    = 0.55;
[V_cln_on, Pol_cln_on] = Solve_VFI_PhaseSplit( ...
    G_cln.n_d, G_cln.n_a, G_cln.n_z, G_cln.N_j, G_cln.d_grid, G_cln.a_grid, G_cln.z_grid, G_cln.pi_z, ...
    G_cln.ReturnFn, P_cln_on, G_cln.DiscountFactorParamNames, G_cln.vfo, Regions);
Cache_cln_on = Precompute_HH_StationaryCache( ...
    Pol_cln_on, G_cln.n_d, G_cln.n_a, G_cln.n_z, G_cln.N_j, G_cln.d_grid, G_cln.a_grid, G_cln.pi_z, P_cln_on, G_cln.simo, Regions);
[SD_cln_on, MM_cln_on] = PushForward_HH_Dist( ...
    struct('ptweights', P_cln_on.PTypeWeights(:)), jd_cln, Cache_cln_on, Regions);

assert(isequaln(V_cln_off, V_cln_on) && isequaln(SD_cln_off, SD_cln_on) && isequaln(MM_cln_off, MM_cln_on), ...
    'Purely clean z_grid (z_enc > 0) must be 0-ULP invariant when Enable_Hazard_Retreat_Migration is enabled.');

[jd_cln_ig, IG_cln_ig] = Build_IntergenTransitionMatrix( ...
    SD_cln_on, Pol_cln_on, V_cln_on, G_cln.n_d, G_cln.n_a, G_cln.n_z, ...
    G_cln.d_grid, G_cln.a_grid, G_cln.z_grid, G_cln.pi_z, P_cln_on, Regions);
St_cln_on = pack_m7_ledger_state(P_cln_on, V_cln_on, Pol_cln_on, SD_cln_on, jd_cln_ig, IG_cln_ig, MM_cln_on, G_cln);
Led_cln   = Compute_Migration_Disruption_Ledger(St_cln_on, St_cln_on);
assert(all(Led_cln.Table_SeamSummary.Trapped_Hazard_Pct == 0.0) && ...
       Led_cln.Aggregate.Trapped_Hazard_Pop_Share_Nat_Pol == 0.0 && ...
       Led_cln.Aggregate.Total_Hazard_Exit_Haircut_PctGDP == 0.0, ...
    'Purely clean z_grid (z_enc > 0) must report exact 0.0 Trapped_Hazard_Share and haircut across all seams.');

% 2b. Signed [z_clean; -z_clean] grid: 0-ULP disabled parity & 0-ULP clean-slice operator invariance
[P_haz0, G_haz, jd_haz] = build_m7_fixture(true, false);
[V_dis, Pol_dis] = Solve_VFI_PhaseSplit( ...
    G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.N_j, G_haz.d_grid, G_haz.a_grid, G_haz.z_grid, G_haz.pi_z, ...
    G_haz.ReturnFn, P_haz0, G_haz.DiscountFactorParamNames, G_haz.vfo, Regions);

Plan_haz = Resolve_Migration_Seam_Indices(P_haz0);
S_pp_spec = Plan_haz.Active_Internal_Seams(1);
V_p2_entry = struct();
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    V_p2_entry.(ht) = reshape(V_dis.(ht)(:, :, :, :, S_pp_spec.j_idx), [G_haz.n_a1, G_haz.n_h, G_haz.n_th, G_haz.N_z]);
end
Backend = Resolve_Compute_Backend();

% 9-arg legacy call vs 10-arg disabled call must be 0-ULP identical
[V_op_9, Meta_op_9] = Apply_PhaseSeam_Migration_VFI( ...
    V_p2_entry, [], S_pp_spec, G_haz.n_a, G_haz.n_z, G_haz.a_grid, P_haz0, Regions, Backend);
[V_op_dis, Meta_op_dis] = Apply_PhaseSeam_Migration_VFI( ...
    V_p2_entry, [], S_pp_spec, G_haz.n_a, G_haz.n_z, G_haz.a_grid, P_haz0, Regions, Backend, G_haz.z_grid);
assert(~Meta_op_dis.Has_Hazard_Retreat, 'Disabled Wave M7 must set Has_Hazard_Retreat == false.');
assert(isequaln(V_op_9, V_op_dis), '9-arg and disabled 10-arg operator outputs must be 0-ULP identical.');

% Bounds check on Hazard_Buyout_Recovery_Share
bad_lams = [-0.05, 1.05, NaN];
for kl = 1:numel(bad_lams)
    P_bad = P_haz0;
    P_bad.Enable_Hazard_Retreat_Migration = true;
    P_bad.Hazard_Buyout_Recovery_Share    = bad_lams(kl);
    did_err = false;
    try
        Apply_PhaseSeam_Migration_VFI( ...
            V_p2_entry, [], S_pp_spec, G_haz.n_a, G_haz.n_z, G_haz.a_grid, P_bad, Regions, Backend, G_haz.z_grid);
    catch err
        did_err = contains(err.identifier, 'InvalidHazardBuyoutShare');
    end
    assert(did_err, 'Out-of-bounds Hazard_Buyout_Recovery_Share must raise IGWelfare:InvalidHazardBuyoutShare.');
end

% Clean-parcel slices (iz = 1:2, z_enc > 0) must remain 0-ULP invariant across all lambda_buyout
clean_ix = G_haz.clean_ix;
haz_ix   = G_haz.haz_ix;
lam_grid = [0.00, 0.35, 0.70, 1.00];
for kl = 1:numel(lam_grid)
    P_op_k = P_haz0;
    P_op_k.Enable_Hazard_Retreat_Migration = true;
    P_op_k.Hazard_Buyout_Recovery_Share    = lam_grid(kl);
    [V_op_k, Meta_op_k] = Apply_PhaseSeam_Migration_VFI( ...
        V_p2_entry, [], S_pp_spec, G_haz.n_a, G_haz.n_z, G_haz.a_grid, P_op_k, Regions, Backend, G_haz.z_grid);
    assert(Meta_op_k.Has_Hazard_Retreat, 'Has_Hazard_Retreat must be true when Wave M7 is active on signed z_grid.');
    for r = 1:N_reg
        ht = ['HH_', Regions{r}];
        v_ref_cl = double(gather(V_op_dis.(ht)(:, :, :, clean_ix)));
        v_cur_cl = double(gather(V_op_k.(ht)(:, :, :, clean_ix)));
        assert(isequaln(v_ref_cl, v_cur_cl), ...
            sprintf('Clean-parcel V_mig slice mutated at lambda=%.2f in %s.', lam_grid(kl), ht));
        assert(isequaln(Meta_op_dis.Origin.(ht).Choice_Prob(:, :, :, clean_ix, :), ...
                        Meta_op_k.Origin.(ht).Choice_Prob(:, :, :, clean_ix, :)), ...
            sprintf('Clean-parcel Choice_Prob slice mutated at lambda=%.2f in %s.', lam_grid(kl), ht));
        assert(isequaln(Meta_op_dis.Origin.(ht).Dest_H_Idx(:, :, :, clean_ix, :), ...
                        Meta_op_k.Origin.(ht).Dest_H_Idx(:, :, :, clean_ix, :)), ...
            sprintf('Clean-parcel Dest_H_Idx slice mutated at lambda=%.2f in %s.', lam_grid(kl), ht));
    end
end

%% 3. SPARSE FORWARD BLOCK AUDIT & INTERLEAVED z_enc PERMUTATION INVARIANCE
P_m7_ref = P_haz0;
P_m7_ref.Enable_Hazard_Retreat_Migration = true;
P_m7_ref.Hazard_Buyout_Recovery_Share    = 0.80;
[~, Pol_m7_ref] = Solve_VFI_PhaseSplit( ...
    G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.N_j, G_haz.d_grid, G_haz.a_grid, G_haz.z_grid, G_haz.pi_z, ...
    G_haz.ReturnFn, P_m7_ref, G_haz.DiscountFactorParamNames, G_haz.vfo, Regions);
Cache_m7_ref = Precompute_HH_StationaryCache( ...
    Pol_m7_ref, G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.N_j, G_haz.d_grid, G_haz.a_grid, G_haz.pi_z, P_m7_ref, G_haz.simo, Regions);

N_a  = G_haz.n_a1 * G_haz.n_h * G_haz.n_th;
N_az = N_a * G_haz.N_z;
for ks = 1:numel(Cache_m7_ref.MigSeamOps)
    Op_s = Cache_m7_ref.MigSeamOps{ks};
    for r_orig = 1:N_reg
        col_sum = zeros(1, N_az);
        for r_dest = 1:N_reg
            B_od    = Op_s.Blocks{r_orig, r_dest};
            col_sum = col_sum + full(sum(B_od, 1));
            if r_dest == r_orig
                % Stayers on hazard parcels (iz = 3, 4) must never leak onto clean rows (iz = 1, 2)
                clean_rows = 1:(2 * N_a);
                haz_cols_b = (2 * N_a + 1):N_az;
                assert(nnz(B_od(clean_rows, haz_cols_b)) == 0, ...
                    'Hazard-parcel stayers must remain in absorbing z_enc < 0.');
            else
                % Movers from iz = 3 (-z1) must land strictly on iz = 1 (+z1); iz = 4 (-z2) strictly on iz = 2 (+z2)
                z1_rows  = 1:N_a;
                z2_rows  = (N_a + 1):(2 * N_a);
                haz_rows = (2 * N_a + 1):N_az;
                z3_cols  = (2 * N_a + 1):(3 * N_a);
                z4_cols  = (3 * N_a + 1):N_az;
                assert(nnz(B_od(haz_rows, :)) == 0, ...
                    'Cross-region movers must reset to clean parcels (zero destination mass on z_enc < 0).');
                assert(nnz(B_od(z2_rows, z3_cols)) == 0 && nnz(B_od(z1_rows, z4_cols)) == 0, ...
                    'Hazard-parcel movers must map onto matched +abs(z_enc) productivity rank.');
            end
        end
        assert(max(abs(col_sum - 1.0)) < 1e-14, ...
            sprintf('Sparse seam block Markov column conservation violated at %s (r_orig=%d).', Op_s.Seam_ID, r_orig));
    end
end

% Interleaved z_enc ordering check: [-0.85; 1.15; 0.85; -1.15] -> Clean_Z_Map == [3; 2; 3; 2]
z_inter_struct = struct();
V_inter_struct = struct();
perm_ix        = [3, 2, 1, 4];
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    zv_std = G_haz.z_grid.(ht);
    z_inter_struct.(ht) = zv_std(perm_ix);
    V_inter_struct.(ht) = V_p2_entry.(ht)(:, :, :, perm_ix);
end
[~, Meta_inter] = Apply_PhaseSeam_Migration_VFI( ...
    V_inter_struct, [], S_pp_spec, G_haz.n_a, G_haz.n_z, G_haz.a_grid, P_m7_ref, Regions, Backend, z_inter_struct);
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    assert(isequal(Meta_inter.Origin.(ht).Clean_Z_Map(:), [3; 2; 3; 2]), ...
        'Interleaved z_enc Clean_Z_Map must match nearest +abs(z_enc) index.');
end

%% 4. BUYOUT RECOVERY SHARE (lambda_buyout) MONOTONICITY & STRANDED-ASSET RELIEF
n_lam = numel(lam_grid);
op_feas_nat_vec  = zeros(n_lam, 1);
op_stay_haz_vec  = zeros(n_lam, 1);
op_ev_haz_vec    = zeros(n_lam, 1);

feas_nodes_vec   = zeros(n_lam, 1);
haz_stay_nat_vec = zeros(n_lam, 1);
retreat_out_vec  = zeros(n_lam, 1);
post_haz_pop_vec = zeros(n_lam, 1);
ev_haz_nat_vec   = zeros(n_lam, 1);
led_trp_pp_vec   = zeros(n_lam, 1);
led_str_pp_vec   = zeros(n_lam, 1);
led_hair_tot_vec = zeros(n_lam, 1);

% Build disabled-retreat reference state on signed z_grid for ledger comparison
Cache_dis = Precompute_HH_StationaryCache( ...
    Pol_dis, G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.N_j, G_haz.d_grid, G_haz.a_grid, G_haz.pi_z, P_haz0, G_haz.simo, Regions);
[SD_dis, MM_dis] = PushForward_HH_Dist(struct('ptweights', P_haz0.PTypeWeights(:)), jd_haz, Cache_dis, Regions);
[jd_dis_ig, IG_dis_ig] = Build_IntergenTransitionMatrix( ...
    SD_dis, Pol_dis, V_dis, G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.d_grid, G_haz.a_grid, G_haz.z_grid, G_haz.pi_z, P_haz0, Regions);
St_haz_dis = pack_m7_ledger_state(P_haz0, V_dis, Pol_dis, SD_dis, jd_dis_ig, IG_dis_ig, MM_dis, G_haz);

V_cache_0   = struct();
Pol_cache_0 = struct();
pre_ref_pp  = cell(1, N_reg);
Meta_prev   = struct();

for kl = 1:n_lam
    P_k = P_haz0;
    P_k.Enable_Hazard_Retreat_Migration = true;
    P_k.Hazard_Buyout_Recovery_Share    = lam_grid(kl);

    % 4a. Exact ceteris-paribus seam operator comparative static on fixed V_p2_entry surface
    [~, Meta_cp] = Apply_PhaseSeam_Migration_VFI( ...
        V_p2_entry, [], S_pp_spec, G_haz.n_a, G_haz.n_z, G_haz.a_grid, P_k, Regions, Backend, G_haz.z_grid);
    if kl > 1
        for r = 1:N_reg
            ht_chk  = ['HH_', Regions{r}];
            ps_prev = Meta_prev.Origin.(ht_chk).Choice_Prob(:, :, :, haz_ix, r);
            ps_curr = Meta_cp.Origin.(ht_chk).Choice_Prob(:, :, :, haz_ix, r);
            assert(all(ps_curr(:) <= ps_prev(:) + 1e-14), ...
                sprintf('Pointwise ceteris-paribus stayer monotonicity violated in %s at lambda=%.2f.', ht_chk, lam_grid(kl)));
        end
    end
    Meta_prev = Meta_cp;

    % 4b. Full multi-seam backward VFI + forward stationary distribution push
    [V_k, Pol_k] = Solve_VFI_PhaseSplit( ...
        G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.N_j, G_haz.d_grid, G_haz.a_grid, G_haz.z_grid, G_haz.pi_z, ...
        G_haz.ReturnFn, P_k, G_haz.DiscountFactorParamNames, G_haz.vfo, Regions);
    Cache_k = Precompute_HH_StationaryCache( ...
        Pol_k, G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.N_j, G_haz.d_grid, G_haz.a_grid, G_haz.pi_z, P_k, G_haz.simo, Regions);
    [SD_k, MM_k] = PushForward_HH_Dist( ...
        struct('ptweights', P_k.PTypeWeights(:)), jd_haz, Cache_k, Regions);
    if kl == 1
        V_cache_0   = V_k;
        Pol_cache_0 = Pol_k;
        pre_ref_pp  = MM_k.Seam_Flow_Matrices.PreParenting.Pre_Cohort_Dist;
    end

    % Hard cohort mass conservation across all ages 1..J
    assert(max(abs(sum(MM_k.Age_Reg_Shares, 1) - 1.0)) < 1e-13, ...
        sprintf('Cohort mass conservation violated at lambda=%.2f.', lam_grid(kl)));

    % Evaluate ceteris-paribus operator monotonicity on fixed pre_ref_pp cohort distribution
    cp_stay_num = 0.0; cp_ev_num = 0.0; cp_den = 0.0; cp_feas = 0;
    for r = 1:N_reg
        ht      = ['HH_', Regions{r}];
        OM_cp   = Meta_cp.Origin.(ht);
        off_r   = setdiff(1:N_reg, r);
        cp_feas = cp_feas + nnz(any(OM_cp.Feasible_Dest_Haz(:, :, off_r), 3));

        w_ref_r = reshape(double(gather(pre_ref_pp{r})), [G_haz.n_a1, G_haz.n_h, G_haz.n_th, G_haz.N_z]);
        w_ref_h = w_ref_r(:, :, :, haz_ix);
        ps_cp   = OM_cp.Choice_Prob(:, :, :, haz_ix, r);
        vm_cp   = OM_cp.V_Mig_Origin(:, :, :, haz_ix);
        fin_cp  = isfinite(vm_cp);

        cp_stay_num = cp_stay_num + sum(w_ref_h(:) .* ps_cp(:));
        cp_ev_num   = cp_ev_num   + sum(w_ref_h(fin_cp) .* vm_cp(fin_cp));
        cp_den      = cp_den      + sum(w_ref_h(fin_cp));
    end
    op_feas_nat_vec(kl) = cp_feas;
    op_stay_haz_vec(kl) = cp_stay_num / max(1e-15, cp_den);
    op_ev_haz_vec(kl)   = cp_ev_num   / max(1e-15, cp_den);

    % Evaluate full dynamic multi-seam equilibrium metrics across all 4 regions
    pre_pp      = MM_k.Seam_Flow_Matrices.PreParenting.Pre_Cohort_Dist;
    eq_stay_num = 0.0; eq_out_num = 0.0; eq_ev_num = 0.0; eq_den = 0.0; eq_feas = 0;
    w_hh        = MM_k.HH_Pop_Shares(:);
    haz_pop_tot = 0.0;
    for r = 1:N_reg
        ht      = ['HH_', Regions{r}];
        OM_eq   = Pol_k.MigSeams.PreParenting.Origin.(ht);
        off_r   = setdiff(1:N_reg, r);
        eq_feas = eq_feas + nnz(any(OM_eq.Feasible_Dest_Haz(:, :, off_r), 3));

        w_eq_r  = reshape(double(gather(pre_pp{r})), [G_haz.n_a1, G_haz.n_h, G_haz.n_th, G_haz.N_z]);
        w_eq_h  = w_eq_r(:, :, :, haz_ix);
        ps_eq   = OM_eq.Choice_Prob(:, :, :, haz_ix, r);
        vm_eq   = OM_eq.V_Mig_Origin(:, :, :, haz_ix);
        fin_eq  = isfinite(vm_eq);

        eq_stay_num = eq_stay_num + sum(w_eq_h(:) .* ps_eq(:));
        eq_out_num  = eq_out_num  + sum(w_eq_h(:) .* (1.0 - ps_eq(:)));
        eq_ev_num   = eq_ev_num   + sum(w_eq_h(fin_eq) .* vm_eq(fin_eq));
        eq_den      = eq_den      + sum(w_eq_h(fin_eq));

        D_r = reshape(double(gather(SD_k.(ht))), [G_haz.n_a1, G_haz.n_h, G_haz.n_th, G_haz.N_z, P_k.J]);
        D_h = D_r(:, :, :, haz_ix, :);
        haz_pop_tot = haz_pop_tot + w_hh(r) * sum(D_h(:));
    end
    assert(eq_den > 1e-4, 'Hazard-exposed cohorts must accumulate positive pre-seam mass.');
    feas_nodes_vec(kl)   = eq_feas;
    haz_stay_nat_vec(kl) = eq_stay_num / eq_den;
    retreat_out_vec(kl)  = eq_out_num;
    ev_haz_nat_vec(kl)   = eq_ev_num / eq_den;
    post_haz_pop_vec(kl) = haz_pop_tot;

    % Verify read-only Compute_Migration_Disruption_Ledger Trapped_Hazard_Share & haircut telemetry
    [jd_k_ig, IG_k_ig] = Build_IntergenTransitionMatrix( ...
        SD_k, Pol_k, V_k, G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.d_grid, G_haz.a_grid, G_haz.z_grid, G_haz.pi_z, P_k, Regions);
    St_k = pack_m7_ledger_state(P_k, V_k, Pol_k, SD_k, jd_k_ig, IG_k_ig, MM_k, G_haz);
    St_k_cp   = St_k;
    St_dis_cp = St_haz_dis;
    Led_k     = Compute_Migration_Disruption_Ledger(St_k, St_haz_dis);
    assert(isequaln(St_k, St_k_cp) && isequaln(St_haz_dis, St_dis_cp), ...
        'Compute_Migration_Disruption_Ledger mutated input state under Wave M7.');

    S_pp_led = Led_k.BySeam.PreParenting;
    assert(abs(Led_k.Table_SeamSummary{'PreParenting', 'Trapped_Hazard_Pct'} - 100.0 * S_pp_led.Trapped_Hazard_Share) < 1e-14, ...
        'Table_SeamSummary.Trapped_Hazard_Pct must equal 100 * BySeam.PreParenting.Trapped_Hazard_Share.');
    assert(abs((S_pp_led.Trapped_Hazard_Share + S_pp_led.Hazard_Retreat_Mover_Share_Cohort) - S_pp_led.Hazard_PreSeam_Cohort_Share) < 1e-14, ...
        'PreParenting Trapped_Hazard_Share + Hazard_Retreat_Mover_Share_Cohort must equal Hazard_PreSeam_Cohort_Share.');
    assert(abs(Led_k.Aggregate.Trapped_Hazard_Pop_Share_Nat_Pol - haz_pop_tot) < 1e-13, ...
        'Aggregate.Trapped_Hazard_Pop_Share_Nat_Pol must match national z_enc < 0 population share.');

    led_trp_pp_vec(kl)   = S_pp_led.Trapped_Hazard_Share;
    led_str_pp_vec(kl)   = S_pp_led.Stranded_Infeasible_Hazard_Share;
    led_hair_tot_vec(kl) = Led_k.Aggregate.Total_Hazard_Exit_Haircut_PctGDP;
end

% Strict step-by-step ceteris-paribus seam operator monotonicity across all lambda_buyout in [0, 0.35, 0.70, 1.0]
assert(all(diff(op_feas_nat_vec) >= 0) && op_feas_nat_vec(end) > op_feas_nat_vec(1), ...
    'Feasible retreat (a, h) nodes for hazard parcels must expand as lambda_buyout rises.');
assert(all(diff(op_stay_haz_vec) < -1e-6), ...
    'Ceteris-paribus hazard-parcel stayer probability must decrease strictly monotonically in lambda_buyout.');
assert(all(diff(op_ev_haz_vec) > 1e-5), ...
    'Ceteris-paribus hazard-parcel continuation welfare must increase strictly monotonically in lambda_buyout.');

% Full dynamic multi-seam equilibrium monotonicity in welfare & stranded-hazard reduction
assert(all(diff(feas_nodes_vec) >= 0) && feas_nodes_vec(end) > feas_nodes_vec(1), ...
    'Equilibrium feasible retreat nodes must expand as lambda_buyout rises from 0 to 1.');
assert(all(isfinite(ev_haz_nat_vec)) && all(diff(ev_haz_nat_vec) > 1e-5), ...
    'Dynamic multi-seam expected welfare of hazard-parcel households must rise strictly with lambda_buyout.');
assert(haz_stay_nat_vec(end) < haz_stay_nat_vec(1) - 1e-3 && retreat_out_vec(end) > retreat_out_vec(1) + 1e-4, ...
    'Funded buyout recovery must substantially reduce equilibrium hazard-parcel stayer share and raise retreat outflows.');
assert(post_haz_pop_vec(end) < post_haz_pop_vec(1) - 1e-3, ...
    'Funded buyout recovery must substantially reduce total national population trapped on absorbing hazard parcels.');
assert(all(diff(led_trp_pp_vec) < -1e-6), ...
    'Ledger PreParenting Trapped_Hazard_Share must decrease strictly monotonically as lambda_buyout rises.');
assert(all(diff(led_str_pp_vec) <= 1e-15) && led_str_pp_vec(end) < led_str_pp_vec(1) - 1e-4, ...
    'Ledger Stranded_Infeasible_Hazard_Share must fall monotonically as lambda_buyout unlocks equity.');
assert(all(led_hair_tot_vec(1:(end - 1)) > 0.0) && abs(led_hair_tot_vec(end)) < 1e-15, ...
    'Uncompensated Hazard_Exit_Haircut_PctGDP must be positive for lambda_buyout < 1 and vanish at lambda_buyout == 1.0.');

%% 5. ReusePostParenting CACHE SAFETY & TIER-2 (Enable_Newcomer_Whanau_Ramp) COMPOSITION
P_hi = P_haz0;
P_hi.Enable_Hazard_Retreat_Migration = true;
P_hi.Hazard_Buyout_Recovery_Share    = 0.85;
[V_hi_fresh, Pol_hi_fresh] = Solve_VFI_PhaseSplit( ...
    G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.N_j, G_haz.d_grid, G_haz.a_grid, G_haz.z_grid, G_haz.pi_z, ...
    G_haz.ReturnFn, P_hi, G_haz.DiscountFactorParamNames, G_haz.vfo, Regions);

% Passing stale lambda = 0.00 cache must automatically invalidate post-parenting seam reuse and match fresh
vfo_stale = G_haz.vfo;
vfo_stale.ReusePostParenting = struct('V', V_cache_0, 'Policy', Pol_cache_0);
[V_hi_stale_guard, ~] = Solve_VFI_PhaseSplit( ...
    G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.N_j, G_haz.d_grid, G_haz.a_grid, G_haz.z_grid, G_haz.pi_z, ...
    G_haz.ReturnFn, P_hi, G_haz.DiscountFactorParamNames, vfo_stale, Regions);

% Passing matching lambda = 0.85 cache must reuse cleanly and match fresh
vfo_match = G_haz.vfo;
vfo_match.ReusePostParenting = struct('V', V_hi_fresh, 'Policy', Pol_hi_fresh);
[V_hi_reuse, ~] = Solve_VFI_PhaseSplit( ...
    G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.N_j, G_haz.d_grid, G_haz.a_grid, G_haz.z_grid, G_haz.pi_z, ...
    G_haz.ReturnFn, P_hi, G_haz.DiscountFactorParamNames, vfo_match, Regions);

for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    v_fr = double(gather(V_hi_fresh.(ht)(:)));
    assert(max(abs(double(gather(V_hi_stale_guard.(ht)(:))) - v_fr)) < 1e-13, ...
        sprintf('Stale lambda_buyout ReusePostParenting guard failed in %s.', ht));
    assert(max(abs(double(gather(V_hi_reuse.(ht)(:))) - v_fr)) < 1e-13, ...
        sprintf('Matching lambda_buyout ReusePostParenting parity failed in %s.', ht));
end

% Tier-2 Anchored/Newcomer composition with Wave M7
[P_t2, G_t2, jd_t2] = build_m7_fixture(true, true);
P_t2_lo = P_t2;
P_t2_lo.Enable_Hazard_Retreat_Migration = true;
P_t2_lo.Hazard_Buyout_Recovery_Share    = 0.20;
[V_t2_lo, Pol_t2_lo] = Solve_VFI_PhaseSplit( ...
    G_t2.n_d, G_t2.n_a, G_t2.n_z, G_t2.N_j, G_t2.d_grid, G_t2.a_grid, G_t2.z_grid, G_t2.pi_z, ...
    G_t2.ReturnFn, P_t2_lo, G_t2.DiscountFactorParamNames, G_t2.vfo, Regions);
Cache_t2_lo = Precompute_HH_StationaryCache( ...
    Pol_t2_lo, G_t2.n_d, G_t2.n_a, G_t2.n_z, G_t2.N_j, G_t2.d_grid, G_t2.a_grid, G_t2.pi_z, P_t2_lo, G_t2.simo, Regions);
[~, MM_t2_lo] = PushForward_HH_Dist(struct('ptweights', P_t2_lo.PTypeWeights(:)), jd_t2, Cache_t2_lo, Regions);

P_t2_hi = P_t2;
P_t2_hi.Enable_Hazard_Retreat_Migration = true;
P_t2_hi.Hazard_Buyout_Recovery_Share    = 0.90;
[V_t2_hi, Pol_t2_hi] = Solve_VFI_PhaseSplit( ...
    G_t2.n_d, G_t2.n_a, G_t2.n_z, G_t2.N_j, G_t2.d_grid, G_t2.a_grid, G_t2.z_grid, G_t2.pi_z, ...
    G_t2.ReturnFn, P_t2_hi, G_t2.DiscountFactorParamNames, G_t2.vfo, Regions);
Cache_t2_hi = Precompute_HH_StationaryCache( ...
    Pol_t2_hi, G_t2.n_d, G_t2.n_a, G_t2.n_z, G_t2.N_j, G_t2.d_grid, G_t2.a_grid, G_t2.pi_z, P_t2_hi, G_t2.simo, Regions);
[~, MM_t2_hi] = PushForward_HH_Dist(struct('ptweights', P_t2_hi.PTypeWeights(:)), jd_t2, Cache_t2_hi, Regions);

j_out_p2 = setdiff(1:P_t2.J, P_t2.j_s1_start:P_t2.j_s2_end);
assert(max(abs(sum(MM_t2_hi.Age_Reg_Shares, 1) - 1.0)) < 1e-13, ...
    'Tier-2 + Wave M7 cohort mass conservation violated.');
assert(max(max(abs(MM_t2_hi.Newcomer_Age_Reg_Mass(:, j_out_p2)))) < 1e-15, ...
    'Tier-2 + Wave M7 Newcomer mass must re-merge cleanly outside Phase 2.');
assert(MM_t2_hi.Newcomer_Share_Phase2_Nat > MM_t2_lo.Newcomer_Share_Phase2_Nat + 1e-5, ...
    'Higher buyout recovery must unlock additional managed-retreat movers into Phase-2 Newcomer destinations.');
assert(~isempty(V_t2_lo) && ~isempty(V_t2_hi));

fprintf('PASS: test_wave_m7_hazard_retreat_migration (schema, 0-ULP clean invariance, z_enc reset, lambda monotonicity & Tier-2).\n');
end

%% ========================================================================
%  SELF-CONTAINED WAVE M7 FIXTURE BUILDER (ZERO CAPTURED UPVALUES)
%% ========================================================================
function [P_base, G, jd_init] = build_m7_fixture(use_signed_z, enable_tier2)
P_base  = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), 3);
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
P_base.Enable_Hazard_Retreat_Migration     = false;

n_a1 = 9; n_h = 6; n_th = 3;
a_vec  = [0.00; 0.20; 0.45; 0.75; 1.15; 1.70; 2.45; 3.60; 6.00];
h_vec  = [0.45; 0.65; 0.85; 1.05; 1.30; 1.60];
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
    % Floodplain/coastal parcel absorption across all 4 regional tiers
    p_haz_reg = [0.08, 0.10, 0.12, 0.10];
else
    z_hh      = z_clean;
    N_z       = 2;
    clean_ix  = [1, 2];
    haz_ix    = zeros(1, 0);
    p_haz_reg = zeros(1, N_reg);
end

% Signed z_enc wrapper: z > 0 clean parcel; z < 0 absorbing uninsured hazard parcel
apFn = @(ic, theta_c, dt) min(1.30, max(0.75, theta_c + 0.05 * ic * dt));
ret_hh_5d = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, w_reg, r, Q_reg, p_super, K_whanau, agej, Jr, j_s1_start, j_s2_end, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* abs(z) .* (0.55 + 0.45 .* h) .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.02 * dt) .* h) - 0.15 .* Ih - (0.35 ./ (1.0 + 2.0 .* ((agej >= j_s1_start) & (agej <= j_s2_end)) .* K_whanau)) .* ic - double(z < 0.0) .* (0.02 .* Q_reg .* h) + 0.0 .* theta_c + 0.0 .* z)) ...
    + 0.55 .* log(max(0.1, h)) + 0.28 .* log(max(0.5, theta_c)) ...
    + ((agej >= j_s1_start) & (agej <= j_s2_end)) .* (0.35 .* log(1.0 + max(0.0, K_whanau))) ...
    - 0.045 .* double(z < 0.0) ...
    - 0.35 .* (l .^ 2) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* abs(z) .* (0.55 + 0.45 .* h) .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.02 * dt) .* h) - 0.15 .* Ih - (0.35 ./ (1.0 + 2.0 .* ((agej >= j_s1_start) & (agej <= j_s2_end)) .* K_whanau)) .* ic - double(z < 0.0) .* (0.02 .* Q_reg .* h) + 0.0 .* theta_c + 0.0 .* z) > 1e-6));
ret_hh_2d = @(l, Ih, ic, aprime, hprime, a, h, z, w_reg, r, Q_reg, p_super, agej, Jr, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* abs(z) .* (0.55 + 0.45 .* h) .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.02 * dt) .* h) - 0.15 .* Ih - 0.35 .* ic - double(z < 0.0) .* (0.02 .* Q_reg .* h) + 0.0 .* z)) ...
    + 0.55 .* log(max(0.1, h)) - 0.045 .* double(z < 0.0) - 0.35 .* (l .^ 2) ...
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
        ph = p_haz_reg(min(numel(p_haz_reg), r_i));
        pi_z.(ht) = [(1.0 - ph) .* pi_clean, ph .* pi_clean; ...
                     zeros(2, 2),            pi_clean];
    else
        pi_z.(ht) = pi_clean;
    end
    ReturnFn.(ht) = ret_hh_5d; vfo.ReturnFn_2d.(ht) = ret_hh_2d;
    DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    vfo.experienceasset.(ht) = 1; vfo.aprimeFn.(ht) = apFn;
    simo.experienceasset.(ht) = 1; simo.aprimeFn.(ht) = apFn;

    % Launch cohorts enter on clean parcels (1:2) across lower liquid-asset rungs so low lambda_buyout binds
    jd0 = zeros(n_a1, n_h, n_th, N_z);
    jd0(1:3, 2:4, :, clean_ix) = 1.0 / (3 * 3 * n_th * numel(clean_ix));
    jd_init.(ht) = jd0;
end

G = struct('n_d', n_d, 'n_a', n_a, 'n_z', n_z, 'N_j', N_j, ...
           'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid, 'pi_z', pi_z, ...
           'ReturnFn', ReturnFn, 'DiscountFactorParamNames', DiscountFactorParamNames, ...
           'vfo', vfo, 'simo', simo, 'n_a1', n_a1, 'n_h', n_h, 'n_th', n_th, 'N_z', N_z, ...
           'clean_ix', clean_ix, 'haz_ix', haz_ix);
end

function State = pack_m7_ledger_state(P, V, Pol, SD, jd, IG, MM, G)
P_st = P;
P_st.PTypeWeights(1:numel(P.Regions)) = 0.90 * MM.HH_Pop_Shares(:);
SD.ptweights = P_st.PTypeWeights(:);
State = struct('Params', P_st, 'V', V, 'Policy', Pol, 'StationaryDist', SD, ...
               'jequaloneDist', jd, 'IG_Diagnostics', IG, 'MigMass', MM, ...
               'n_d', G.n_d, 'n_a', G.n_a, 'n_z', G.n_z, ...
               'd_grid', G.d_grid, 'a_grid', G.a_grid, 'z_grid', G.z_grid, 'pi_z', G.pi_z);
end
