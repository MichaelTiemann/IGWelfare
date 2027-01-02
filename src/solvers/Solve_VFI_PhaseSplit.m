function [V, Policy] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, Params, DiscountFactorParamNames, vfoptions, Regions)
%% PHASE-SPLIT EXACT MULTI-REGION VFI FOR 5D EXPERIENCE-ASSET LIFECYCLE HOUSEHOLDS + INFHORZ FIRMS
% Zero VFI Toolkit modifications required. Exploits exact lifecycle sub-manifolds AND fuses all N_reg
% regions x N_z shocks into a single batch per phase (saturating all CPU workers & using compiled .oct/.ptx kernels):
%   - Phase 4 (Jr : J)              : Retirees      -> 4D Case1, n_d = [1,1,1]     (756x smaller, compiled ReturnFn_SpatialHH)
%   - Phase 3 (j_s2_end+1 : Jr-1)   : Post-Parent   -> 4D Case1, n_d = [4,3,1]     ( 63x smaller, compiled ReturnFn_SpatialHH)
%   - Phase 2 (j_s1_start : j_s2_end): Parenting     -> 5D ExpAsset, full grids     (  1x Tier 1 / 2x Tier-2 Anchored+Newcomer)
%   - Phase 1 (1 : j_s1_start-1)    : Pre-Parenting -> 5D ExpAsset, n_d = [4,3,1]   (  7x smaller)

N_reg  = length(Regions);
V      = struct();
Policy = struct();

reuse_post = isfield(vfoptions, 'ReusePostParenting') ...
    && ~isempty(vfoptions.ReusePostParenting) && isfield(vfoptions.ReusePostParenting, 'V');
vfo_clean = vfoptions;
if isfield(vfo_clean, 'ReusePostParenting')
    vfo_clean = rmfield(vfo_clean, 'ReusePostParenting');
end
custom_ret2d = struct();
if isfield(vfo_clean, 'ReturnFn_2d')
    if ~isempty(vfo_clean.ReturnFn_2d)
        custom_ret2d = vfo_clean.ReturnFn_2d;
    end
    vfo_clean = rmfield(vfo_clean, 'ReturnFn_2d');
end

%% 1. SOLVE (OR REUSE) 4 INFINITE-HORIZON FIRMS VIA EXISTING TOOLKIT DISPATCH
Names_Firm = cell(1, N_reg);
for r_idx = 1:N_reg
    Names_Firm{r_idx} = ['Firm_', Regions{r_idx}];
end
if reuse_post && isfield(vfoptions.ReusePostParenting.V, Names_Firm{1})
    for r_idx = 1:N_reg
        ft = Names_Firm{r_idx};
        V.(ft)      = vfoptions.ReusePostParenting.V.(ft);
        Policy.(ft) = vfoptions.ReusePostParenting.Policy.(ft);
    end
else
    vfo_firm            = vfo_clean;
    vfo_firm.vectorized = 1;
    [V_firm, Pol_firm] = ValueFnIter_MixHorz_PType(n_d, n_a, n_z, N_j, Names_Firm, ...
        d_grid, a_grid, z_grid, pi_z, ReturnFn, Params, DiscountFactorParamNames, vfo_firm);
    for r_idx = 1:N_reg
        ft = Names_Firm{r_idx};
        V.(ft)      = V_firm.(ft);
        Policy.(ft) = Pol_firm.(ft);
    end
end

Names_HH = cell(1, N_reg);
for r_idx = 1:N_reg
    Names_HH{r_idx} = ['HH_', Regions{r_idx}];
end

Backend = Resolve_Compute_Backend();

assert(numel(n_a.(Names_HH{1})) == 3, ...
    'IGWelfare:Require5DGrid', 'Solve_VFI_PhaseSplit requires canonical 5D household grids [n_a1, n_h, n_thetac].');

%% 2. LIFECYCLE WINDOW BOUNDARIES (HANDLES ANY CONTINUOUS Jr / super_age)
J             = Params.J;
dt            = Params.dt;
super_age_yrs = 20 + (Params.Jr - 1) * dt;
% Exact first bracket where is_full_ret == true in ReturnFn_SpatialHH (l=0, Ih=0, ic=0):
Jr_int = J + 1;
for jj = (Params.j_s2_end + 1) : J
    age_s = 20 + (jj - 1) * dt;
    age_e = age_s + dt;
    if (age_s >= 65.0 - 1e-4) && ((age_e - super_age_yrs) / dt >= 0.999)
        Jr_int = jj;
        break;
    end
end
j_p4 = Jr_int : J;                           % Phase 4: Full Retirement (l=0, Ih=0, ic=0, singleton theta_c=1)
j_p3 = (Params.j_s2_end + 1) : (Jr_int - 1); % Phase 3: Post-Parenting & Partial Super (ic=0, singleton theta_c=1)
j_p2 = Params.j_s1_start : Params.j_s2_end;  % Phase 2: Active Stages 1 & 2 Parenting (full 5D ExpAsset)
j_p1 = 1 : (Params.j_s1_start - 1);          % Phase 1: Pre-Parenting Youth (ic=0, carries theta_c)

%% 3. BUILD PER-PHASE MULTI-REGION INPUT STRUCTS (ALL REGIONS FUSED PER PHASE)
nd_p4 = struct(); nd_p3 = struct(); nd_p1 = struct();
na_2d = struct();
dg_p4 = struct(); dg_p3 = struct(); dg_p1 = struct();
ag_2d = struct();
nj_p4 = struct(); nj_p3 = struct(); nj_p2 = struct(); nj_p1 = struct();
ReturnFn_2d = struct();

for r_idx = 1:N_reg
    hh_type  = Names_HH{r_idx};
    n_d_full = n_d.(hh_type);     % [4, 3, 7]
    n_a_full = n_a.(hh_type);     % [61, 7, 9]
    n_z_reg  = n_z.(hh_type);     % [7]
    N_z      = prod(n_z_reg);
    n_a1     = n_a_full(1);       % 61
    n_h      = n_a_full(2);       % 7
    n_th     = n_a_full(3);       % 9

    d_all  = d_grid.(hh_type);
    d_l_Ih = d_all(1 : sum(n_d_full(1:2)));                % [4 + 3 = 7 x 1]
    d_pre  = [d_l_Ih; d_all(sum(n_d_full(1:2)) + 1)];      % [l; Ih; ic=0] -> [8 x 1]

    a_all  = a_grid.(hh_type);
    % Phase 3 & 4 (experienceasset=0) have 2 endogenous states [a, h] (8 Case-1 grid args);
    % bind unused theta_c = 1.0 in slot 8 so all 37 Params align 1-to-1 with ReturnFn_SpatialHH!
    a_2d_reg = a_all(1 : (n_a1 + n_h));

    nd_p4.(hh_type) = [1, 1, 1];
    nd_p3.(hh_type) = [n_d_full(1:2), 1];
    nd_p1.(hh_type) = [n_d_full(1:2), 1];
    na_2d.(hh_type) = [n_a1, n_h];

    dg_p4.(hh_type) = [0; 0; 0];
    dg_p3.(hh_type) = d_pre;
    dg_p1.(hh_type) = d_pre;
    ag_2d.(hh_type) = a_2d_reg;

    ReturnFn_2d.(hh_type) = @(l, Ih, ic, aprime, hprime, a, h, z, ...
        w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
        Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
        omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
        gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
        delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
        tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg_base, K_whanau) ...
        ReturnFn_SpatialHH(l, Ih, ic, aprime, hprime, a, h, 1.0, z, ...
        w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
        Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
        omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
        gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
        delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
        tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg_base, K_whanau);
    if isfield(custom_ret2d, hh_type) && ~isempty(custom_ret2d.(hh_type))
        ReturnFn_2d.(hh_type) = custom_ret2d.(hh_type);
    end

    nj_p4.(hh_type) = length(j_p4);
    nj_p3.(hh_type) = length(j_p3);
    nj_p2.(hh_type) = length(j_p2);
    nj_p1.(hh_type) = length(j_p1);

    V.(hh_type)      = Backend.Zeros(n_a1, n_h, n_th, N_z, J);
    Policy.(hh_type) = Backend.Ones(5, n_a1, n_h, n_th, N_z, J);
end

%% 4. BACKWARD PHASE HANDOFF ACROSS ALL 4 REGIONS CONCURRENTLY
mig_enabled = isfield(Params, 'Enable_Lifecycle_Internal_Migration') && logical(Params.Enable_Lifecycle_Internal_Migration);
if mig_enabled
    SeamPlan    = Resolve_Migration_Seam_Indices(Params, Jr_int);
    mig_enabled = SeamPlan.Master_Enabled && (SeamPlan.N_Active_Internal > 0);
end
newcomer_p2_on = mig_enabled && ~isempty(j_p2) ...
    && isfield(Params, 'Enable_Newcomer_Whanau_Ramp') ...
    && logical(Params.Enable_Newcomer_Whanau_Ramp);
MigSeams = struct();

V_next_4d     = struct();
j_post        = [j_p3, j_p4];
reuse_post_hh = reuse_post && ~isempty(j_post) && isfield(vfoptions.ReusePostParenting.V, Names_HH{1});
if reuse_post_hh && mig_enabled
    for k_s = 1:SeamPlan.N_Active_Internal
        S_chk = SeamPlan.Active_Internal_Seams(k_s);
        if S_chk.j_idx > j_post(1)
            if ~isfield(vfoptions.ReusePostParenting, 'Policy') || ...
               ~isfield(vfoptions.ReusePostParenting.Policy, 'MigSeams') || ...
               ~isfield(vfoptions.ReusePostParenting.Policy.MigSeams, S_chk.Seam_ID) || ...
               vfoptions.ReusePostParenting.Policy.MigSeams.(S_chk.Seam_ID).j_idx ~= S_chk.j_idx
                reuse_post_hh = false;
                break;
            end
            M_prev = vfoptions.ReusePostParenting.Policy.MigSeams.(S_chk.Seam_ID);
            prev_haz_on  = isfield(M_prev, 'Has_Hazard_Retreat') && logical(M_prev.Has_Hazard_Retreat);
            prev_haz_lam = 1.0;
            if isfield(M_prev, 'Hazard_Buyout_Recovery_Share')
                prev_haz_lam = double(M_prev.Hazard_Buyout_Recovery_Share);
            end
            cur_haz_lam = 1.0;
            if SeamPlan.Hazard_Retreat_Enabled && isfield(Params, 'Hazard_Buyout_Recovery_Share')
                cur_haz_lam = double(Params.Hazard_Buyout_Recovery_Share);
            end
            if (prev_haz_on ~= any(cellfun(@(h) any(double(gather(z_grid.(h)(:))) < 0.0), Names_HH)) && SeamPlan.Hazard_Retreat_Enabled) || ...
               (prev_haz_on && ~SeamPlan.Hazard_Retreat_Enabled) || ...
               (SeamPlan.Hazard_Retreat_Enabled && abs(prev_haz_lam - cur_haz_lam) > 1e-15)
                reuse_post_hh = false;
                break;
            end
        end
    end
end

if reuse_post_hh
    for r_idx = 1:N_reg
        hh_type  = Names_HH{r_idx};
        n_a_full = n_a.(hh_type);
        n_a1 = n_a_full(1); n_h = n_a_full(2);
        N_z  = prod(n_z.(hh_type));
        V.(hh_type)(:, :, :, :, j_post)         = vfoptions.ReusePostParenting.V.(hh_type)(:, :, :, :, j_post);
        Policy.(hh_type)(:, :, :, :, :, j_post) = vfoptions.ReusePostParenting.Policy.(hh_type)(:, :, :, :, :, j_post);
        V_next_4d.(hh_type) = reshape(V.(hh_type)(:, :, 1, :, j_post(1)), [n_a1, n_h, 1, N_z]);
    end
    if mig_enabled
        for k_s = 1:SeamPlan.N_Active_Internal
            S_chk = SeamPlan.Active_Internal_Seams(k_s);
            if S_chk.j_idx > j_post(1)
                MigSeams.(S_chk.Seam_ID) = vfoptions.ReusePostParenting.Policy.MigSeams.(S_chk.Seam_ID);
            end
        end
    end
else
    % ---- PHASE 4: RETIREMENT (Jr_int : J) — 2-State [a, h] Case1, n_d = [1,1,1] ----
    if ~isempty(j_p4)
        vfo_4 = struct('verbose', 0, 'experienceasset', 0, 'vectorized', 1);
        P_p4  = slice_age_params_ptype(Params, Names_HH, j_p4, J);
        [V_p4, Pol_p4] = ValueFnIter_MixHorz_PType(nd_p4, na_2d, n_z, nj_p4, Names_HH, ...
            dg_p4, ag_2d, z_grid, pi_z, ReturnFn_2d, P_p4, DiscountFactorParamNames, vfo_4);

        for r_idx = 1:N_reg
            hh_type  = Names_HH{r_idx};
            n_a_full = n_a.(hh_type);
            n_a1 = n_a_full(1); n_h = n_a_full(2); n_th = n_a_full(3);
            N_z  = prod(n_z.(hh_type));
            len4 = length(j_p4);

            V.(hh_type)(:, :, :, :, j_p4) = repmat(reshape(V_p4.(hh_type), [n_a1, n_h, 1, N_z, len4]), [1, 1, n_th, 1, 1]);
            Pol_p4_ah = Pol_p4.(hh_type)(4:5, :, :, :, :);
            Policy.(hh_type)(4:5, :, :, :, :, j_p4) = repmat(reshape(Pol_p4_ah, [2, n_a1, n_h, 1, N_z, len4]), [1, 1, 1, n_th, 1, 1]);
            V_next_4d.(hh_type) = reshape(V_p4.(hh_type)(:, :, :, 1), [n_a1, n_h, 1, N_z]);
        end

        if mig_enabled && ~isempty(j_p3) && SeamPlan.Seam_At_Enter_Age(Jr_int) > 0
            S_ret = SeamPlan.Active_Internal_Seams(SeamPlan.Seam_At_Enter_Age(Jr_int));
            [V_next_4d, MigSeams.(S_ret.Seam_ID)] = Apply_PhaseSeam_Migration_VFI( ...
                V_next_4d, [], S_ret, n_a, n_z, a_grid, Params, Regions, Backend, z_grid);
        end
    end

    % ---- PHASE 3: POST-PARENTING (j_s2_end+1 : Jr_int-1) — 2-State [a, h] Case1, n_d = [4, 3, 1] ----
    if ~isempty(j_p3)
        if mig_enabled
            p3_ranges = split_phase_at_seams(j_p3, SeamPlan.Seam_At_Enter_Age);
        else
            p3_ranges = {j_p3};
        end
        for sr = 1:numel(p3_ranges)
            sub_p3  = p3_ranges{sr};
            nj_sub3 = struct();
            for r_idx = 1:N_reg
                nj_sub3.(Names_HH{r_idx}) = length(sub_p3);
            end
            vfo_3 = struct('verbose', 0, 'experienceasset', 0, 'vectorized', 1);
            if ~isempty(fieldnames(V_next_4d))
                vfo_3_vj = struct();
                for r_idx = 1:N_reg
                    ht = Names_HH{r_idx};
                    na = na_2d.(ht); Nz = prod(n_z.(ht));
                    vfo_3_vj.(ht) = reshape(V_next_4d.(ht), [na(1), na(2), Nz]);
                end
                vfo_3.V_Jplus1 = vfo_3_vj;
            end
            P_p3 = slice_age_params_ptype(Params, Names_HH, sub_p3, J);
            [V_p3, Pol_p3] = ValueFnIter_MixHorz_PType(nd_p3, na_2d, n_z, nj_sub3, Names_HH, ...
                dg_p3, ag_2d, z_grid, pi_z, ReturnFn_2d, P_p3, DiscountFactorParamNames, vfo_3);

            for r_idx = 1:N_reg
                hh_type  = Names_HH{r_idx};
                n_a_full = n_a.(hh_type);
                n_a1 = n_a_full(1); n_h = n_a_full(2); n_th = n_a_full(3);
                N_z  = prod(n_z.(hh_type));
                len3 = length(sub_p3);

                V.(hh_type)(:, :, :, :, sub_p3) = repmat(reshape(V_p3.(hh_type), [n_a1, n_h, 1, N_z, len3]), [1, 1, n_th, 1, 1]);
                Pol_p3_sub = Pol_p3.(hh_type)([1, 2, 4, 5], :, :, :, :);
                Policy.(hh_type)([1, 2, 4, 5], :, :, :, :, sub_p3) = repmat(reshape(Pol_p3_sub, [4, n_a1, n_h, 1, N_z, len3]), [1, 1, 1, n_th, 1, 1]);
                V_next_4d.(hh_type) = reshape(V_p3.(hh_type)(:, :, :, 1), [n_a1, n_h, 1, N_z]);
            end

            if mig_enabled && sub_p3(1) > j_p3(1) && SeamPlan.Seam_At_Enter_Age(sub_p3(1)) > 0
                S_p3 = SeamPlan.Active_Internal_Seams(SeamPlan.Seam_At_Enter_Age(sub_p3(1)));
                [V_next_4d, MigSeams.(S_p3.Seam_ID)] = Apply_PhaseSeam_Migration_VFI( ...
                    V_next_4d, [], S_p3, n_a, n_z, a_grid, Params, Regions, Backend, z_grid);
            end
        end
    end
end

% Seam at j_post(1) (boundary entering Phase 3, where K_whanau no longer enters the 2-state Bellman):
% runs identically on fresh and ReusePostParenting calls
if mig_enabled && ~isempty(j_post) && ~isempty([j_p1, j_p2]) && SeamPlan.Seam_At_Enter_Age(j_post(1)) > 0
    S_b23 = SeamPlan.Active_Internal_Seams(SeamPlan.Seam_At_Enter_Age(j_post(1)));
    [V_next_4d, MigSeams.(S_b23.Seam_ID)] = Apply_PhaseSeam_Migration_VFI( ...
        V_next_4d, [], S_b23, n_a, n_z, a_grid, Params, Regions, Backend, z_grid);
end

% Broadcast 4D continuation value at j_s2_end + 1 across 9 theta_c points -> [61, 7, 9, n_z]
V_next_5d = struct();
for r_idx = 1:N_reg
    hh_type  = Names_HH{r_idx};
    n_a_full = n_a.(hh_type);
    n_th     = n_a_full(3);
    V_next_5d.(hh_type) = repmat(V_next_4d.(hh_type), [1, 1, n_th, 1]);
end

% ---- PHASE 2: ACTIVE PARENTING (j_s1_start : j_s2_end) — Full 5D Experience Asset ----
if mig_enabled
    p2_ranges = split_phase_at_seams(j_p2, SeamPlan.Seam_At_Enter_Age);
else
    p2_ranges = {j_p2};
end

if ~newcomer_p2_on
    % Tier-1 / baseline 4-PType Phase-2 backward induction (0-ULP identity when Tier 2 disabled)
    for sr = 1:numel(p2_ranges)
        sub_p2  = p2_ranges{sr};
        nj_sub2 = struct();
        for r_idx = 1:N_reg
            nj_sub2.(Names_HH{r_idx}) = length(sub_p2);
        end
        vfo_2 = vfo_clean;
        vfo_2.verbose    = 0;
        vfo_2.vectorized = 1;
        vfo_2.V_Jplus1   = V_next_5d;
        P_p2 = slice_age_params_ptype(Params, Names_HH, sub_p2, J);
        [V_p2, Pol_p2] = ValueFnIter_MixHorz_PType(n_d, n_a, n_z, nj_sub2, Names_HH, ...
            d_grid, a_grid, z_grid, pi_z, ReturnFn, P_p2, DiscountFactorParamNames, vfo_2);

        for r_idx = 1:N_reg
            hh_type  = Names_HH{r_idx};
            n_a_full = n_a.(hh_type);
            n_a1 = n_a_full(1); n_h = n_a_full(2); n_th = n_a_full(3);
            N_z  = prod(n_z.(hh_type));
            len2 = length(sub_p2);

            V.(hh_type)(:, :, :, :, sub_p2)         = reshape(V_p2.(hh_type),   [n_a1, n_h, n_th, N_z, len2]);
            Policy.(hh_type)(:, :, :, :, :, sub_p2) = reshape(Pol_p2.(hh_type), [5, n_a1, n_h, n_th, N_z, len2]);
            V_next_5d.(hh_type) = reshape(V.(hh_type)(:, :, :, :, sub_p2(1)), [n_a1, n_h, n_th, N_z]);
        end

        if mig_enabled && sub_p2(1) > j_p2(1) && SeamPlan.Seam_At_Enter_Age(sub_p2(1)) > 0
            S_p2 = SeamPlan.Active_Internal_Seams(SeamPlan.Seam_At_Enter_Age(sub_p2(1)));
            [V_next_5d, MigSeams.(S_p2.Seam_ID)] = Apply_PhaseSeam_Migration_VFI( ...
                V_next_5d, [], S_p2, n_a, n_z, a_grid, Params, Regions, Backend, z_grid);
        end
    end

    % Seam at j_s1_start (PreParenting boundary between Phase 2 and Phase 1)
    if mig_enabled && ~isempty(j_p2) && ~isempty(j_p1) && SeamPlan.Seam_At_Enter_Age(j_p2(1)) > 0
        S_b12 = SeamPlan.Active_Internal_Seams(SeamPlan.Seam_At_Enter_Age(j_p2(1)));
        [V_next_5d, MigSeams.(S_b12.Seam_ID)] = Apply_PhaseSeam_Migration_VFI( ...
            V_next_5d, [], S_b12, n_a, n_z, a_grid, Params, Regions, Backend, z_grid);
    end
else
    % Tier-2 (Wave M5): 8-PType Phase-2 split across HH_<Reg>_Anchored & HH_<Reg>_Newcomer
    [rho_init, halflife_yrs, k_base_by_reg] = resolve_newcomer_whanau_params(Params, Names_HH, J);

    Names_Anc = cell(1, N_reg);
    Names_New = cell(1, N_reg);
    for r_idx = 1:N_reg
        Names_Anc{r_idx} = ['HH_', Regions{r_idx}, '_Anchored'];
        Names_New{r_idx} = ['HH_', Regions{r_idx}, '_Newcomer'];
    end
    Names_P2 = [Names_Anc, Names_New];

    nd_p2_8  = clone_struct_fields_to_p2(n_d,      Names_HH, Names_Anc, Names_New);
    na_p2_8  = clone_struct_fields_to_p2(n_a,      Names_HH, Names_Anc, Names_New);
    nz_p2_8  = clone_struct_fields_to_p2(n_z,      Names_HH, Names_Anc, Names_New);
    dg_p2_8  = clone_struct_fields_to_p2(d_grid,   Names_HH, Names_Anc, Names_New);
    ag_p2_8  = clone_struct_fields_to_p2(a_grid,   Names_HH, Names_Anc, Names_New);
    zg_p2_8  = clone_struct_fields_to_p2(z_grid,   Names_HH, Names_Anc, Names_New);
    piz_p2_8 = clone_struct_fields_to_p2(pi_z,                     Names_HH, Names_Anc, Names_New);
    ret_p2_8 = clone_struct_fields_to_p2(ReturnFn,                 Names_HH, Names_Anc, Names_New);
    dfp_p2_8 = clone_struct_fields_to_p2(DiscountFactorParamNames, Names_HH, Names_Anc, Names_New);
    vfo_p2_8 = clone_vfo_to_p2(vfo_clean,                          Names_HH, Names_Anc, Names_New);

    % Both Anchored and Newcomer branches share V_next_5d entering Phase 3 at j_s2_end + 1
    V_next_5d_anc = V_next_5d;
    V_next_5d_new = V_next_5d;

    V_new_p2      = struct();
    Pol_new_p2    = struct();
    K_anc_sched   = struct();
    K_new_sched   = struct();
    ret_by_j      = ones(1, J);
    for r_idx = 1:N_reg
        ht       = Names_HH{r_idx};
        n_a_full = n_a.(ht);
        Nz       = prod(n_z.(ht));
        V_new_p2.(ht)    = Backend.Zeros(n_a_full(1), n_a_full(2), n_a_full(3), Nz, length(j_p2));
        Pol_new_p2.(ht)  = Backend.Ones(5, n_a_full(1), n_a_full(2), n_a_full(3), Nz, length(j_p2));
        K_anc_sched.(ht) = k_base_by_reg{r_idx};
        K_new_sched.(ht) = k_base_by_reg{r_idx};
    end

    for sr = 1:numel(p2_ranges)
        sub_p2  = p2_ranges{sr};
        len2    = length(sub_p2);
        nj_sub2 = struct();
        vj_sub2 = struct();
        for r_idx = 1:N_reg
            ht   = Names_HH{r_idx};
            anc  = Names_Anc{r_idx};
            newc = Names_New{r_idx};
            nj_sub2.(anc)  = len2;
            nj_sub2.(newc) = len2;
            vj_sub2.(anc)  = V_next_5d_anc.(ht);
            vj_sub2.(newc) = V_next_5d_new.(ht);
        end

        elapsed_yrs = (sub_p2 - sub_p2(1)) .* double(dt);
        rho_sub     = 1.0 - (1.0 - rho_init) .* (2.0 .^ (-elapsed_yrs ./ halflife_yrs));
        ret_by_j(sub_p2) = rho_sub;

        P_base_8 = build_phase2_8ptype_params( ...
            Params, Names_HH, Names_Anc, Names_New, k_base_by_reg, sub_p2, rho_sub);
        P_p2_8   = slice_age_params_ptype(P_base_8, Names_P2, sub_p2, J);

        vfo_2            = vfo_p2_8;
        vfo_2.verbose    = 0;
        vfo_2.vectorized = 1;
        vfo_2.V_Jplus1   = vj_sub2;

        [V_p2_8, Pol_p2_8] = ValueFnIter_MixHorz_PType( ...
            nd_p2_8, na_p2_8, nz_p2_8, nj_sub2, Names_P2, ...
            dg_p2_8, ag_p2_8, zg_p2_8, piz_p2_8, ret_p2_8, P_p2_8, dfp_p2_8, vfo_2);

        rel_p2 = sub_p2 - j_p2(1) + 1;
        for r_idx = 1:N_reg
            ht       = Names_HH{r_idx};
            anc      = Names_Anc{r_idx};
            newc     = Names_New{r_idx};
            n_a_full = n_a.(ht);
            n_a1 = n_a_full(1); n_h = n_a_full(2); n_th = n_a_full(3);
            N_z  = prod(n_z.(ht));

            V_anc_sub   = reshape(V_p2_8.(anc),    [n_a1, n_h, n_th, N_z, len2]);
            Pol_anc_sub = reshape(Pol_p2_8.(anc),  [5, n_a1, n_h, n_th, N_z, len2]);
            V_new_sub   = reshape(V_p2_8.(newc),   [n_a1, n_h, n_th, N_z, len2]);
            Pol_new_sub = reshape(Pol_p2_8.(newc), [5, n_a1, n_h, n_th, N_z, len2]);

            V.(ht)(:, :, :, :, sub_p2)             = V_anc_sub;
            Policy.(ht)(:, :, :, :, :, sub_p2)     = Pol_anc_sub;
            V_new_p2.(ht)(:, :, :, :, rel_p2)      = V_new_sub;
            Pol_new_p2.(ht)(:, :, :, :, :, rel_p2) = Pol_new_sub;

            K_new_sched.(ht)(sub_p2) = k_base_by_reg{r_idx}(sub_p2) .* rho_sub;

            V_next_5d_anc.(ht) = reshape(V_anc_sub(:, :, :, :, 1), [n_a1, n_h, n_th, N_z]);
            V_next_5d_new.(ht) = reshape(V_new_sub(:, :, :, :, 1), [n_a1, n_h, n_th, N_z]);
        end

        % Intra-Phase-2 seam (e.g. Midlife strictly inside (j_s1_start, j_s2_end]):
        % stayers continue along Anchored, cross-region movers reset onto Newcomer
        if sub_p2(1) > j_p2(1) && SeamPlan.Seam_At_Enter_Age(sub_p2(1)) > 0
            S_p2 = SeamPlan.Active_Internal_Seams(SeamPlan.Seam_At_Enter_Age(sub_p2(1)));
            [V_seam_5d, MigSeams.(S_p2.Seam_ID)] = Apply_PhaseSeam_Migration_VFI( ...
                V_next_5d_anc, V_next_5d_new, S_p2, n_a, n_z, a_grid, Params, Regions, Backend, z_grid);
            V_next_5d_anc = V_seam_5d;
            V_next_5d_new = V_seam_5d;
        end
    end

    % Seam at j_s1_start (PreParenting boundary between Phase 2 and Phase 1)
    if ~isempty(j_p1) && SeamPlan.Seam_At_Enter_Age(j_p2(1)) > 0
        S_b12 = SeamPlan.Active_Internal_Seams(SeamPlan.Seam_At_Enter_Age(j_p2(1)));
        [V_next_5d, MigSeams.(S_b12.Seam_ID)] = Apply_PhaseSeam_Migration_VFI( ...
            V_next_5d_anc, V_next_5d_new, S_b12, n_a, n_z, a_grid, Params, Regions, Backend, z_grid);
    else
        V_next_5d = V_next_5d_anc;
    end
end

% ---- PHASE 1: PRE-PARENTING YOUTH (1 : j_s1_start-1) — 5D Experience Asset, n_d = [4, 3, 1] ----
% Must stay 5D because V_next_5d at j_s1_start depends on inherited theta_c!
if ~isempty(j_p1)
    if mig_enabled
        p1_ranges = split_phase_at_seams(j_p1, SeamPlan.Seam_At_Enter_Age);
    else
        p1_ranges = {j_p1};
    end
    for sr = 1:numel(p1_ranges)
        sub_p1  = p1_ranges{sr};
        nj_sub1 = struct();
        for r_idx = 1:N_reg
            nj_sub1.(Names_HH{r_idx}) = length(sub_p1);
        end
        vfo_1 = vfo_clean;
        vfo_1.verbose    = 0;
        vfo_1.vectorized = 1;
        vfo_1.V_Jplus1   = V_next_5d;
        P_p1 = slice_age_params_ptype(Params, Names_HH, sub_p1, J);
        [V_p1, Pol_p1] = ValueFnIter_MixHorz_PType(nd_p1, n_a, n_z, nj_sub1, Names_HH, ...
            dg_p1, a_grid, z_grid, pi_z, ReturnFn, P_p1, DiscountFactorParamNames, vfo_1);

        for r_idx = 1:N_reg
            hh_type  = Names_HH{r_idx};
            n_a_full = n_a.(hh_type);
            n_a1 = n_a_full(1); n_h = n_a_full(2); n_th = n_a_full(3);
            N_z  = prod(n_z.(hh_type));
            len1 = length(sub_p1);

            V.(hh_type)(:, :, :, :, sub_p1) = reshape(V_p1.(hh_type), [n_a1, n_h, n_th, N_z, len1]);
            if size(Pol_p1.(hh_type), 1) == 5
                Policy.(hh_type)(:, :, :, :, :, sub_p1) = reshape(Pol_p1.(hh_type), [5, n_a1, n_h, n_th, N_z, len1]);
            else
                Policy.(hh_type)([1, 2, 4, 5], :, :, :, :, sub_p1) = reshape(Pol_p1.(hh_type), [4, n_a1, n_h, n_th, N_z, len1]);
            end
            V_next_5d.(hh_type) = reshape(V.(hh_type)(:, :, :, :, sub_p1(1)), [n_a1, n_h, n_th, N_z]);
        end

        if mig_enabled && sub_p1(1) > j_p1(1) && SeamPlan.Seam_At_Enter_Age(sub_p1(1)) > 0
            S_p1 = SeamPlan.Active_Internal_Seams(SeamPlan.Seam_At_Enter_Age(sub_p1(1)));
            [V_next_5d, MigSeams.(S_p1.Seam_ID)] = Apply_PhaseSeam_Migration_VFI( ...
                V_next_5d, [], S_p1, n_a, n_z, a_grid, Params, Regions, Backend, z_grid);
        end
    end
end

if mig_enabled
    Policy.MigSeams    = MigSeams;
    Policy.MigSeamPlan = SeamPlan;
    if newcomer_p2_on
        Pol_new_full = struct();
        for r_idx = 1:N_reg
            ht = Names_HH{r_idx};
            Pol_new_full.(ht) = Policy.(ht);
            Pol_new_full.(ht)(:, :, :, :, :, j_p2) = Pol_new_p2.(ht);
        end
        Policy.MigNewcomer = struct( ...
            'Enabled',              true, ...
            'Init_Retention',       rho_init, ...
            'Rebuild_HalfLife_Yrs', halflife_yrs, ...
            'j_p2',                 j_p2, ...
            'p2_ranges',            {p2_ranges}, ...
            'Retention_By_J',       ret_by_j, ...
            'K_Whanau_Anchored',    K_anc_sched, ...
            'K_Whanau_Newcomer',    K_new_sched, ...
            'V_Phase2',             V_new_p2, ...
            'Policy_Full',          Pol_new_full);
    end
end
end

%% ---- LOCAL HELPERS ----
function P_sub = slice_age_params_ptype(Params, Names_HH, j_range, J)
% Slices all age-indexed vectors of length J globally and per HH_Region, wrapping
% shared age vectors into per-HH structs so ValueFnIter_MixHorz_PType never mistakes
% a sub-horizon of length N_reg (e.g. length(j_p2) == 4 == N_i) for a PType vector!
P_sub    = Params;
all_flds = fieldnames(P_sub);
for k = 1:length(all_flds)
    fn  = all_flds{k};
    val = P_sub.(fn);
    if isstruct(val)
        changed = false;
        for r = 1:length(Names_HH)
            ht = Names_HH{r};
            if isfield(val, ht) && isnumeric(val.(ht)) && isvector(val.(ht)) && numel(val.(ht)) == J
                val.(ht) = val.(ht)(j_range);
                changed  = true;
            end
        end
        if changed
            P_sub.(fn) = val;
        end
    elseif isnumeric(val) && isvector(val) && numel(val) == J
        s_sliced = struct();
        for r = 1:length(Names_HH)
            s_sliced.(Names_HH{r}) = val(j_range);
        end
        P_sub.(fn) = s_sliced;
    end
end
end

function sub_ranges = split_phase_at_seams(j_range, seam_at_enter)
% Partitions a contiguous age vector j_lo:j_hi at any active internal seams strictly
% inside (j_lo+1):j_hi, returning sub-ranges ordered backward (highest age to lowest age).
if isempty(j_range)
    sub_ranges = {};
    return;
end
j_lo = j_range(1);
j_hi = j_range(end);
cuts = find(seam_at_enter((j_lo + 1):j_hi) > 0) + j_lo;
if isempty(cuts)
    sub_ranges = {j_range};
    return;
end
starts     = [j_lo, cuts];
ends       = [cuts - 1, j_hi];
n_sub      = numel(starts);
sub_ranges = cell(1, n_sub);
for k = 1:n_sub
    idx = n_sub - k + 1;
    sub_ranges{k} = starts(idx):ends(idx);
end
end

function [rho_init, halflife_yrs, k_base_by_reg] = resolve_newcomer_whanau_params(Params, Names_HH, J)
if isfield(Params, 'Newcomer_Whanau_Init_Retention')
    rho_init = double(Params.Newcomer_Whanau_Init_Retention);
elseif isfield(Params, 'Mig_Newcomer_Whanau_Init_Retention')
    rho_init = double(Params.Mig_Newcomer_Whanau_Init_Retention);
else
    error('IGWelfare:MissingNewcomerWhanauParam', ...
        'Params.Newcomer_Whanau_Init_Retention is required when Enable_Newcomer_Whanau_Ramp is true.');
end
if isfield(Params, 'Newcomer_Whanau_Rebuild_HalfLife_Yrs')
    halflife_yrs = double(Params.Newcomer_Whanau_Rebuild_HalfLife_Yrs);
elseif isfield(Params, 'Mig_Newcomer_Whanau_Rebuild_HalfLife_Yrs')
    halflife_yrs = double(Params.Mig_Newcomer_Whanau_Rebuild_HalfLife_Yrs);
else
    error('IGWelfare:MissingNewcomerWhanauParam', ...
        'Params.Newcomer_Whanau_Rebuild_HalfLife_Yrs is required when Enable_Newcomer_Whanau_Ramp is true.');
end
assert(isfinite(rho_init) && rho_init >= 0.0 && rho_init <= 1.0, ...
    'IGWelfare:InvalidNewcomerRetention', 'Newcomer_Whanau_Init_Retention must lie in [0, 1].');
assert(isfinite(halflife_yrs) && halflife_yrs > 0.0, ...
    'IGWelfare:InvalidNewcomerHalfLife', 'Newcomer_Whanau_Rebuild_HalfLife_Yrs must be finite and positive.');
assert(isfield(Params, 'K_whanau'), ...
    'IGWelfare:MissingKWhanau', 'Params.K_whanau is required when Enable_Newcomer_Whanau_Ramp is true.');

N_reg         = numel(Names_HH);
k_base_by_reg = cell(1, N_reg);
for r = 1:N_reg
    ht = Names_HH{r};
    if isstruct(Params.K_whanau) && isfield(Params.K_whanau, ht)
        kb = double(Params.K_whanau.(ht));
    elseif isnumeric(Params.K_whanau) && isscalar(Params.K_whanau)
        kb = double(Params.K_whanau);
    else
        error('IGWelfare:MissingRegionalKWhanau', 'Params.K_whanau is missing regional entry %s.', ht);
    end
    if isscalar(kb)
        k_base_by_reg{r} = kb .* ones(1, J);
    else
        assert(numel(kb) == J, 'IGWelfare:InvalidKWhanauLength', ...
            'Params.K_whanau.%s must be scalar or length J.', ht);
        k_base_by_reg{r} = reshape(kb, [1, J]);
    end
end
end

function S_out = clone_struct_fields_to_p2(S_in, Names_HH, Names_Anc, Names_New)
if ~isstruct(S_in) || ~isfield(S_in, Names_HH{1})
    S_out = S_in;
    return;
end
S_out = struct();
for r = 1:numel(Names_HH)
    ht = Names_HH{r};
    S_out.(Names_Anc{r}) = S_in.(ht);
    S_out.(Names_New{r}) = S_in.(ht);
end
end

function vfo_out = clone_vfo_to_p2(vfo_in, Names_HH, Names_Anc, Names_New)
vfo_out = vfo_in;
if ~isstruct(vfo_in)
    return;
end
flds = fieldnames(vfo_in);
for k = 1:numel(flds)
    fn  = flds{k};
    val = vfo_in.(fn);
    if isstruct(val) && isfield(val, Names_HH{1})
        vfo_out.(fn) = clone_struct_fields_to_p2(val, Names_HH, Names_Anc, Names_New);
    end
end
end

function P_out = build_phase2_8ptype_params( ...
    Params, Names_HH, Names_Anc, Names_New, k_base_by_reg, sub_p2, rho_sub)
P_out = Params;
flds  = fieldnames(P_out);
N_reg = numel(Names_HH);
for k = 1:numel(flds)
    fn  = flds{k};
    val = P_out.(fn);
    if isstruct(val) && isfield(val, Names_HH{1})
        for r = 1:N_reg
            ht = Names_HH{r};
            val.(Names_Anc{r}) = val.(ht);
            val.(Names_New{r}) = val.(ht);
        end
        P_out.(fn) = val;
    end
end
K_struct = struct();
if isstruct(P_out.K_whanau)
    K_struct = P_out.K_whanau;
end
for r = 1:N_reg
    k_anc = k_base_by_reg{r};
    k_new = k_base_by_reg{r};
    k_new(sub_p2) = k_base_by_reg{r}(sub_p2) .* rho_sub;
    K_struct.(Names_Anc{r}) = k_anc;
    K_struct.(Names_New{r}) = k_new;
end
P_out.K_whanau = K_struct;
end
