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
gender_collapse_phases = [];
if isfield(vfo_clean, 'GenderCollapsePhases')
    gender_collapse_phases = vfo_clean.GenderCollapsePhases; %#ok<NASGU>
    vfo_clean = rmfield(vfo_clean, 'GenderCollapsePhases');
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

Names_HH_Base = cell(1, N_reg);
for r_idx = 1:N_reg
    Names_HH_Base{r_idx} = ['HH_', Regions{r_idx}];
end

gender_on = isfield(Params, 'Enable_Gender_PType') && logical(Params.Enable_Gender_PType);
collapse_phases_active = [];
collapse_p12 = false;
if gender_on && ~isempty(gender_collapse_phases)
    cp_vec = unique(round(double(gender_collapse_phases(:)')));
    assert(isempty(cp_vec) || isequal(cp_vec, [1, 2]), ...
        'IGWelfare:InvalidGenderCollapsePhases', ...
        'vfoptions.GenderCollapsePhases must be [] or [1, 2].');
    if isequal(cp_vec, [1, 2])
        collapse_p12           = true;
        collapse_phases_active = [1, 2];
    end
end

if gender_on
    n_d_pool0      = n_d;
    n_a_pool0      = n_a;
    n_z_pool0      = n_z;
    d_grid_pool0   = d_grid;
    a_grid_pool0   = a_grid;
    z_grid_pool0   = z_grid;
    pi_z_pool0     = pi_z;
    ReturnFn_pool0 = ReturnFn;
    DFP_pool0      = DiscountFactorParamNames;
    vfo_pool0      = vfo_clean;
    Params_pool0   = Params;

    [Names_HH, Names_HH_F, Names_HH_M, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, ...
        ReturnFn, DiscountFactorParamNames, vfo_clean, custom_ret2d, Params, w_sex_F, w_sex_M] = ...
        expand_gender_ptype_inputs( ...
            Names_HH_Base, Regions, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, ...
            ReturnFn, DiscountFactorParamNames, vfo_clean, custom_ret2d, Params);
else
    Names_HH   = Names_HH_Base;
    Names_HH_F = {};
    Names_HH_M = {};
    w_sex_F    = 1;
    w_sex_M    = 0;
end
N_hh = numel(Names_HH);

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

for h_idx = 1:N_hh
    hh_type  = Names_HH{h_idx};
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
MigSeams       = struct();
MigSeams_BySex = struct('F', struct(), 'M', struct());

V_next_4d     = struct();
j_post        = [j_p3, j_p4];
reuse_post_hh = reuse_post && ~isempty(j_post) && all(cellfun(@(h) isfield(vfoptions.ReusePostParenting.V, h), Names_HH));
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
            if gender_on && (~isfield(vfoptions.ReusePostParenting.Policy, 'MigSeams_BySex') || ...
               ~isfield(vfoptions.ReusePostParenting.Policy.MigSeams_BySex.F, S_chk.Seam_ID) || ...
               ~isfield(vfoptions.ReusePostParenting.Policy.MigSeams_BySex.M, S_chk.Seam_ID))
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
    for h_idx = 1:N_hh
        hh_type  = Names_HH{h_idx};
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
                if gender_on
                    MigSeams_BySex.F.(S_chk.Seam_ID) = vfoptions.ReusePostParenting.Policy.MigSeams_BySex.F.(S_chk.Seam_ID);
                    MigSeams_BySex.M.(S_chk.Seam_ID) = vfoptions.ReusePostParenting.Policy.MigSeams_BySex.M.(S_chk.Seam_ID);
                end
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

        for h_idx = 1:N_hh
            hh_type  = Names_HH{h_idx};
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
            [V_next_4d, MigSeams, MigSeams_BySex] = apply_phase_seam_vfi_dispatch( ...
                V_next_4d, [], S_ret, n_a, n_z, a_grid, Params, Regions, Backend, z_grid, ...
                gender_on, Names_HH_Base, Names_HH_F, Names_HH_M, w_sex_F, w_sex_M, MigSeams, MigSeams_BySex);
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
            for h_idx = 1:N_hh
                nj_sub3.(Names_HH{h_idx}) = length(sub_p3);
            end
            vfo_3 = struct('verbose', 0, 'experienceasset', 0, 'vectorized', 1);
            if ~isempty(fieldnames(V_next_4d))
                vfo_3_vj = struct();
                for h_idx = 1:N_hh
                    ht = Names_HH{h_idx};
                    na = na_2d.(ht); Nz = prod(n_z.(ht));
                    vfo_3_vj.(ht) = reshape(V_next_4d.(ht), [na(1), na(2), Nz]);
                end
                vfo_3.V_Jplus1 = vfo_3_vj;
            end
            P_p3 = slice_age_params_ptype(Params, Names_HH, sub_p3, J);
            [V_p3, Pol_p3] = ValueFnIter_MixHorz_PType(nd_p3, na_2d, n_z, nj_sub3, Names_HH, ...
                dg_p3, ag_2d, z_grid, pi_z, ReturnFn_2d, P_p3, DiscountFactorParamNames, vfo_3);

            for h_idx = 1:N_hh
                hh_type  = Names_HH{h_idx};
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
                [V_next_4d, MigSeams, MigSeams_BySex] = apply_phase_seam_vfi_dispatch( ...
                    V_next_4d, [], S_p3, n_a, n_z, a_grid, Params, Regions, Backend, z_grid, ...
                    gender_on, Names_HH_Base, Names_HH_F, Names_HH_M, w_sex_F, w_sex_M, MigSeams, MigSeams_BySex);
            end
        end
    end
end

% Seam at j_post(1) (boundary entering Phase 3, where K_whanau no longer enters the 2-state Bellman):
% runs identically on fresh and ReusePostParenting calls
if mig_enabled && ~isempty(j_post) && ~isempty([j_p1, j_p2]) && SeamPlan.Seam_At_Enter_Age(j_post(1)) > 0
    S_b23 = SeamPlan.Active_Internal_Seams(SeamPlan.Seam_At_Enter_Age(j_post(1)));
    [V_next_4d, MigSeams, MigSeams_BySex] = apply_phase_seam_vfi_dispatch( ...
        V_next_4d, [], S_b23, n_a, n_z, a_grid, Params, Regions, Backend, z_grid, ...
        gender_on, Names_HH_Base, Names_HH_F, Names_HH_M, w_sex_F, w_sex_M, MigSeams, MigSeams_BySex);
end

% Stage-1 Predictor Pooling at j_s2_end + 1 when vfoptions.GenderCollapsePhases == [1, 2]:
if collapse_p12
    [Names_HH_P12, n_d_p12, n_a_p12, n_z_p12, dg_p12, ag_p12, zg_p12, piz_p12, ...
        ret_p12, dfp_p12, vfo_p12, nd_p1_p12, dg_p1_p12, P_p12, V_next_4d_p12] = ...
        build_stage1_pooled_parenting_workspace( ...
            Names_HH_Base, Names_HH_F, Names_HH_M, ...
            n_d_pool0, n_a_pool0, n_z_pool0, d_grid_pool0, a_grid_pool0, z_grid_pool0, pi_z_pool0, ...
            ReturnFn_pool0, DFP_pool0, vfo_pool0, Params_pool0, Params, ...
            V_next_4d, w_sex_F, w_sex_M);
    N_hh_p12   = numel(Names_HH_P12);
    gender_p12 = false;
    for r_idx = 1:N_reg
        hb       = Names_HH_Base{r_idx};
        n_a_full = n_a_p12.(hb);
        Nz_b     = prod(n_z_p12.(hb));
        V.(hb)      = Backend.Zeros(n_a_full(1), n_a_full(2), n_a_full(3), Nz_b, J);
        Policy.(hb) = Backend.Ones(5, n_a_full(1), n_a_full(2), n_a_full(3), Nz_b, J);
    end
else
    Names_HH_P12  = Names_HH;
    N_hh_p12      = N_hh;
    gender_p12    = gender_on;
    n_d_p12       = n_d;
    n_a_p12       = n_a;
    n_z_p12       = n_z;
    dg_p12        = d_grid;
    ag_p12        = a_grid;
    zg_p12        = z_grid;
    piz_p12       = pi_z;
    ret_p12       = ReturnFn;
    dfp_p12       = DiscountFactorParamNames;
    vfo_p12       = vfo_clean;
    nd_p1_p12     = nd_p1;
    dg_p1_p12     = dg_p1;
    P_p12         = Params;
    V_next_4d_p12 = V_next_4d;
end

% Broadcast 4D continuation value at j_s2_end + 1 across 9 theta_c points -> [61, 7, 9, n_z]
V_next_5d = struct();
for h_idx = 1:N_hh_p12
    hh_type  = Names_HH_P12{h_idx};
    n_a_full = n_a_p12.(hh_type);
    n_th     = n_a_full(3);
    V_next_5d.(hh_type) = repmat(V_next_4d_p12.(hh_type), [1, 1, n_th, 1]);
end

% ---- PHASE 2: ACTIVE PARENTING (j_s1_start : j_s2_end) — Full 5D Experience Asset ----
if mig_enabled
    p2_ranges = split_phase_at_seams(j_p2, SeamPlan.Seam_At_Enter_Age);
else
    p2_ranges = {j_p2};
end

if ~newcomer_p2_on
    % Tier-1 / baseline Phase-2 backward induction (0-ULP identity when Tier 2 disabled)
    for sr = 1:numel(p2_ranges)
        sub_p2  = p2_ranges{sr};
        nj_sub2 = struct();
        for h_idx = 1:N_hh_p12
            nj_sub2.(Names_HH_P12{h_idx}) = length(sub_p2);
        end
        vfo_2 = vfo_p12;
        vfo_2.verbose    = 0;
        vfo_2.vectorized = 1;
        vfo_2.V_Jplus1   = V_next_5d;
        P_p2 = slice_age_params_ptype(P_p12, Names_HH_P12, sub_p2, J);
        [V_p2, Pol_p2] = ValueFnIter_MixHorz_PType(n_d_p12, n_a_p12, n_z_p12, nj_sub2, Names_HH_P12, ...
            dg_p12, ag_p12, zg_p12, piz_p12, ret_p12, P_p2, dfp_p12, vfo_2);

        for h_idx = 1:N_hh_p12
            hh_type  = Names_HH_P12{h_idx};
            n_a_full = n_a_p12.(hh_type);
            n_a1 = n_a_full(1); n_h = n_a_full(2); n_th = n_a_full(3);
            N_z  = prod(n_z_p12.(hh_type));
            len2 = length(sub_p2);

            V.(hh_type)(:, :, :, :, sub_p2)         = reshape(V_p2.(hh_type),   [n_a1, n_h, n_th, N_z, len2]);
            Policy.(hh_type)(:, :, :, :, :, sub_p2) = reshape(Pol_p2.(hh_type), [5, n_a1, n_h, n_th, N_z, len2]);
            V_next_5d.(hh_type) = reshape(V.(hh_type)(:, :, :, :, sub_p2(1)), [n_a1, n_h, n_th, N_z]);
        end

        if mig_enabled && sub_p2(1) > j_p2(1) && SeamPlan.Seam_At_Enter_Age(sub_p2(1)) > 0
            S_p2 = SeamPlan.Active_Internal_Seams(SeamPlan.Seam_At_Enter_Age(sub_p2(1)));
            [V_next_5d, MigSeams, MigSeams_BySex] = apply_phase_seam_vfi_dispatch( ...
                V_next_5d, [], S_p2, n_a_p12, n_z_p12, ag_p12, P_p12, Regions, Backend, zg_p12, ...
                gender_p12, Names_HH_Base, Names_HH_F, Names_HH_M, w_sex_F, w_sex_M, MigSeams, MigSeams_BySex);
        end
    end

    % Seam at j_s1_start (PreParenting boundary between Phase 2 and Phase 1)
    if mig_enabled && ~isempty(j_p2) && ~isempty(j_p1) && SeamPlan.Seam_At_Enter_Age(j_p2(1)) > 0
        S_b12 = SeamPlan.Active_Internal_Seams(SeamPlan.Seam_At_Enter_Age(j_p2(1)));
        [V_next_5d, MigSeams, MigSeams_BySex] = apply_phase_seam_vfi_dispatch( ...
            V_next_5d, [], S_b12, n_a_p12, n_z_p12, ag_p12, P_p12, Regions, Backend, zg_p12, ...
            gender_p12, Names_HH_Base, Names_HH_F, Names_HH_M, w_sex_F, w_sex_M, MigSeams, MigSeams_BySex);
    end
else
    % Tier-2 (Wave M5): 2*N_hh_p12 Phase-2 split across <HH_Type>_Anchored & <HH_Type>_Newcomer
    % (8 PTypes in baseline or Stage-1 collapsed predictor; 16 PTypes in Stage-2 exact polish)
    [rho_init, halflife_yrs, k_base_by_hh] = resolve_newcomer_whanau_params(P_p12, Names_HH_P12, J);

    Names_Anc = cell(1, N_hh_p12);
    Names_New = cell(1, N_hh_p12);
    for h_idx = 1:N_hh_p12
        Names_Anc{h_idx} = [Names_HH_P12{h_idx}, '_Anchored'];
        Names_New{h_idx} = [Names_HH_P12{h_idx}, '_Newcomer'];
    end
    Names_P2 = [Names_Anc, Names_New];

    nd_p2_8  = clone_struct_fields_to_p2(n_d_p12, Names_HH_P12, Names_Anc, Names_New);
    na_p2_8  = clone_struct_fields_to_p2(n_a_p12, Names_HH_P12, Names_Anc, Names_New);
    nz_p2_8  = clone_struct_fields_to_p2(n_z_p12, Names_HH_P12, Names_Anc, Names_New);
    dg_p2_8  = clone_struct_fields_to_p2(dg_p12,  Names_HH_P12, Names_Anc, Names_New);
    ag_p2_8  = clone_struct_fields_to_p2(ag_p12,  Names_HH_P12, Names_Anc, Names_New);
    zg_p2_8  = clone_struct_fields_to_p2(zg_p12,  Names_HH_P12, Names_Anc, Names_New);
    piz_p2_8 = clone_struct_fields_to_p2(piz_p12, Names_HH_P12, Names_Anc, Names_New);
    ret_p2_8 = clone_struct_fields_to_p2(ret_p12, Names_HH_P12, Names_Anc, Names_New);
    dfp_p2_8 = clone_struct_fields_to_p2(dfp_p12, Names_HH_P12, Names_Anc, Names_New);
    vfo_p2_8 = clone_vfo_to_p2(vfo_p12,           Names_HH_P12, Names_Anc, Names_New);

    % Both Anchored and Newcomer branches share V_next_5d entering Phase 3 at j_s2_end + 1
    V_next_5d_anc = V_next_5d;
    V_next_5d_new = V_next_5d;

    V_new_p2      = struct();
    Pol_new_p2    = struct();
    K_anc_sched   = struct();
    K_new_sched   = struct();
    ret_by_j      = ones(1, J);
    for h_idx = 1:N_hh_p12
        ht       = Names_HH_P12{h_idx};
        n_a_full = n_a_p12.(ht);
        Nz       = prod(n_z_p12.(ht));
        V_new_p2.(ht)    = Backend.Zeros(n_a_full(1), n_a_full(2), n_a_full(3), Nz, length(j_p2));
        Pol_new_p2.(ht)  = Backend.Ones(5, n_a_full(1), n_a_full(2), n_a_full(3), Nz, length(j_p2));
        K_anc_sched.(ht) = k_base_by_hh{h_idx};
        K_new_sched.(ht) = k_base_by_hh{h_idx};
    end

    for sr = 1:numel(p2_ranges)
        sub_p2  = p2_ranges{sr};
        len2    = length(sub_p2);
        nj_sub2 = struct();
        vj_sub2 = struct();
        for h_idx = 1:N_hh_p12
            ht   = Names_HH_P12{h_idx};
            anc  = Names_Anc{h_idx};
            newc = Names_New{h_idx};
            nj_sub2.(anc)  = len2;
            nj_sub2.(newc) = len2;
            vj_sub2.(anc)  = V_next_5d_anc.(ht);
            vj_sub2.(newc) = V_next_5d_new.(ht);
        end

        elapsed_yrs = (sub_p2 - sub_p2(1)) .* double(dt);
        rho_sub     = 1.0 - (1.0 - rho_init) .* (2.0 .^ (-elapsed_yrs ./ halflife_yrs));
        ret_by_j(sub_p2) = rho_sub;

        P_base_8 = build_phase2_8ptype_params( ...
            P_p12, Names_HH_P12, Names_Anc, Names_New, k_base_by_hh, sub_p2, rho_sub);
        P_p2_8   = slice_age_params_ptype(P_base_8, Names_P2, sub_p2, J);

        vfo_2            = vfo_p2_8;
        vfo_2.verbose    = 0;
        vfo_2.vectorized = 1;
        vfo_2.V_Jplus1   = vj_sub2;

        [V_p2_8, Pol_p2_8] = ValueFnIter_MixHorz_PType( ...
            nd_p2_8, na_p2_8, nz_p2_8, nj_sub2, Names_P2, ...
            dg_p2_8, ag_p2_8, zg_p2_8, piz_p2_8, ret_p2_8, P_p2_8, dfp_p2_8, vfo_2);

        rel_p2 = sub_p2 - j_p2(1) + 1;
        for h_idx = 1:N_hh_p12
            ht       = Names_HH_P12{h_idx};
            anc      = Names_Anc{h_idx};
            newc     = Names_New{h_idx};
            n_a_full = n_a_p12.(ht);
            n_a1 = n_a_full(1); n_h = n_a_full(2); n_th = n_a_full(3);
            N_z  = prod(n_z_p12.(ht));

            V_anc_sub   = reshape(V_p2_8.(anc),    [n_a1, n_h, n_th, N_z, len2]);
            Pol_anc_sub = reshape(Pol_p2_8.(anc),  [5, n_a1, n_h, n_th, N_z, len2]);
            V_new_sub   = reshape(V_p2_8.(newc),   [n_a1, n_h, n_th, N_z, len2]);
            Pol_new_sub = reshape(Pol_p2_8.(newc), [5, n_a1, n_h, n_th, N_z, len2]);

            V.(ht)(:, :, :, :, sub_p2)             = V_anc_sub;
            Policy.(ht)(:, :, :, :, :, sub_p2)     = Pol_anc_sub;
            V_new_p2.(ht)(:, :, :, :, rel_p2)      = V_new_sub;
            Pol_new_p2.(ht)(:, :, :, :, :, rel_p2) = Pol_new_sub;

            K_new_sched.(ht)(sub_p2) = k_base_by_hh{h_idx}(sub_p2) .* rho_sub;

            V_next_5d_anc.(ht) = reshape(V_anc_sub(:, :, :, :, 1), [n_a1, n_h, n_th, N_z]);
            V_next_5d_new.(ht) = reshape(V_new_sub(:, :, :, :, 1), [n_a1, n_h, n_th, N_z]);
        end

        % Intra-Phase-2 seam (e.g. Midlife strictly inside (j_s1_start, j_s2_end]):
        % stayers continue along Anchored, cross-region movers reset onto Newcomer
        if sub_p2(1) > j_p2(1) && SeamPlan.Seam_At_Enter_Age(sub_p2(1)) > 0
            S_p2 = SeamPlan.Active_Internal_Seams(SeamPlan.Seam_At_Enter_Age(sub_p2(1)));
            [V_seam_5d, MigSeams, MigSeams_BySex] = apply_phase_seam_vfi_dispatch( ...
                V_next_5d_anc, V_next_5d_new, S_p2, n_a_p12, n_z_p12, ag_p12, P_p12, Regions, Backend, zg_p12, ...
                gender_p12, Names_HH_Base, Names_HH_F, Names_HH_M, w_sex_F, w_sex_M, MigSeams, MigSeams_BySex);
            V_next_5d_anc = V_seam_5d;
            V_next_5d_new = V_seam_5d;
        end
    end

    % Seam at j_s1_start (PreParenting boundary between Phase 2 and Phase 1)
    if ~isempty(j_p1) && SeamPlan.Seam_At_Enter_Age(j_p2(1)) > 0
        S_b12 = SeamPlan.Active_Internal_Seams(SeamPlan.Seam_At_Enter_Age(j_p2(1)));
        [V_next_5d, MigSeams, MigSeams_BySex] = apply_phase_seam_vfi_dispatch( ...
            V_next_5d_anc, V_next_5d_new, S_b12, n_a_p12, n_z_p12, ag_p12, P_p12, Regions, Backend, zg_p12, ...
            gender_p12, Names_HH_Base, Names_HH_F, Names_HH_M, w_sex_F, w_sex_M, MigSeams, MigSeams_BySex);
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
        for h_idx = 1:N_hh_p12
            nj_sub1.(Names_HH_P12{h_idx}) = length(sub_p1);
        end
        vfo_1 = vfo_p12;
        vfo_1.verbose    = 0;
        vfo_1.vectorized = 1;
        vfo_1.V_Jplus1   = V_next_5d;
        P_p1 = slice_age_params_ptype(P_p12, Names_HH_P12, sub_p1, J);
        [V_p1, Pol_p1] = ValueFnIter_MixHorz_PType(nd_p1_p12, n_a_p12, n_z_p12, nj_sub1, Names_HH_P12, ...
            dg_p1_p12, ag_p12, zg_p12, piz_p12, ret_p12, P_p1, dfp_p12, vfo_1);

        for h_idx = 1:N_hh_p12
            hh_type  = Names_HH_P12{h_idx};
            n_a_full = n_a_p12.(hh_type);
            n_a1 = n_a_full(1); n_h = n_a_full(2); n_th = n_a_full(3);
            N_z  = prod(n_z_p12.(hh_type));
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
            [V_next_5d, MigSeams, MigSeams_BySex] = apply_phase_seam_vfi_dispatch( ...
                V_next_5d, [], S_p1, n_a_p12, n_z_p12, ag_p12, P_p12, Regions, Backend, zg_p12, ...
                gender_p12, Names_HH_Base, Names_HH_F, Names_HH_M, w_sex_F, w_sex_M, MigSeams, MigSeams_BySex);
        end
    end
end

% Fan Stage-1 pooled Phase-2 / Phase-1 arrays back out to HH_<Reg>_F & HH_<Reg>_M
% and remove temporary pooled HH_<Reg> fields so downstream sees identical 8-field schema:
if collapse_p12
    j_p12 = [j_p1, j_p2];
    for r_idx = 1:N_reg
        hb = Names_HH_Base{r_idx};
        hf = Names_HH_F{r_idx};
        hm = Names_HH_M{r_idx};
        if ~isempty(j_p12)
            V.(hf)(:, :, :, :, j_p12)         = V.(hb)(:, :, :, :, j_p12);
            V.(hm)(:, :, :, :, j_p12)         = V.(hb)(:, :, :, :, j_p12);
            Policy.(hf)(:, :, :, :, :, j_p12) = Policy.(hb)(:, :, :, :, :, j_p12);
            Policy.(hm)(:, :, :, :, :, j_p12) = Policy.(hb)(:, :, :, :, :, j_p12);
        end
        V      = rmfield(V,      hb);
        Policy = rmfield(Policy, hb);
    end
    if mig_enabled
        for k_s = 1:SeamPlan.N_Active_Internal
            S_chk = SeamPlan.Active_Internal_Seams(k_s);
            sid   = S_chk.Seam_ID;
            if isfield(MigSeams, sid) && ~isfield(MigSeams_BySex.F, sid)
                Meta_p = MigSeams.(sid);
                MigSeams_BySex.F.(sid) = Meta_p;
                MigSeams_BySex.M.(sid) = Meta_p;
                if isfield(Meta_p, 'Origin') && isstruct(Meta_p.Origin)
                    for r_idx = 1:N_reg
                        hb = Names_HH_Base{r_idx};
                        Meta_p.Origin.(Names_HH_F{r_idx}) = Meta_p.Origin.(hb);
                        Meta_p.Origin.(Names_HH_M{r_idx}) = Meta_p.Origin.(hb);
                    end
                    MigSeams.(sid) = Meta_p;
                end
            end
        end
    end
    if newcomer_p2_on
        V_new_f  = struct();
        Pol_new_f = struct();
        K_anc_f  = struct();
        K_new_f  = struct();
        for r_idx = 1:N_reg
            hb = Names_HH_Base{r_idx};
            hf = Names_HH_F{r_idx};
            hm = Names_HH_M{r_idx};
            V_new_f.(hf)   = V_new_p2.(hb);
            V_new_f.(hm)   = V_new_p2.(hb);
            Pol_new_f.(hf) = Pol_new_p2.(hb);
            Pol_new_f.(hm) = Pol_new_p2.(hb);
            K_anc_f.(hf)   = K_anc_sched.(hb);
            K_anc_f.(hm)   = K_anc_sched.(hb);
            K_new_f.(hf)   = K_new_sched.(hb);
            K_new_f.(hm)   = K_new_sched.(hb);
        end
        V_new_p2    = V_new_f;
        Pol_new_p2  = Pol_new_f;
        K_anc_sched = K_anc_f;
        K_new_sched = K_new_f;
    end
end

if gender_on
    Policy.GenderPType = struct( ...
        'Enabled',         true, ...
        'Names_HH_F',      {Names_HH_F}, ...
        'Names_HH_M',      {Names_HH_M}, ...
        'Names_HH_Base',   {Names_HH_Base}, ...
        'Pop_Share_F',     w_sex_F, ...
        'Pop_Share_M',     w_sex_M, ...
        'CollapsedPhases', collapse_phases_active);
end

if mig_enabled
    Policy.MigSeams    = MigSeams;
    Policy.MigSeamPlan = SeamPlan;
    if gender_on
        Policy.MigSeams_BySex = MigSeams_BySex;
    end
    if newcomer_p2_on
        Pol_new_full = struct();
        for h_idx = 1:N_hh
            ht = Names_HH{h_idx};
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

function [Names_HH, Names_F, Names_M, n_d_o, n_a_o, n_z_o, dg_o, ag_o, zg_o, piz_o, ...
          ret_o, dfp_o, vfo_o, ret2d_o, P_o, w_F, w_M] = expand_gender_ptype_inputs( ...
          Names_Base, Regions, n_d_i, n_a_i, n_z_i, dg_i, ag_i, zg_i, piz_i, ...
          ret_i, dfp_i, vfo_i, ret2d_i, P_i)
N_reg   = numel(Regions);
Names_F = cell(1, N_reg);
Names_M = cell(1, N_reg);
for r = 1:N_reg
    Names_F{r} = ['HH_', Regions{r}, '_F'];
    Names_M{r} = ['HH_', Regions{r}, '_M'];
end
Names_HH = [Names_F, Names_M];

assert(isfield(P_i, 'Gender_Pop_Share_F') && isfield(P_i, 'Gender_Pop_Share_M'), ...
    'IGWelfare:MissingGenderShares', ...
    'Params.Gender_Pop_Share_F and Params.Gender_Pop_Share_M are required when Enable_Gender_PType is true.');
w_F = double(P_i.Gender_Pop_Share_F);
w_M = double(P_i.Gender_Pop_Share_M);
assert(isfinite(w_F) && isfinite(w_M) && w_F > 0 && w_M > 0 && abs((w_F + w_M) - 1) <= 1e-12, ...
    'IGWelfare:InvalidGenderShares', 'Gender_Pop_Share_F and Gender_Pop_Share_M must be positive and sum to 1.');

n_d_o   = clone_base_to_gender_keep(n_d_i,   Names_Base, Names_F, Names_M);
n_a_o   = clone_base_to_gender_keep(n_a_i,   Names_Base, Names_F, Names_M);
n_z_o   = clone_base_to_gender_keep(n_z_i,   Names_Base, Names_F, Names_M);
dg_o    = clone_base_to_gender_keep(dg_i,    Names_Base, Names_F, Names_M);
ag_o    = clone_base_to_gender_keep(ag_i,    Names_Base, Names_F, Names_M);
zg_o    = clone_base_to_gender_keep(zg_i,    Names_Base, Names_F, Names_M);
piz_o   = clone_base_to_gender_keep(piz_i,   Names_Base, Names_F, Names_M);
ret_o   = clone_base_to_gender_keep(ret_i,   Names_Base, Names_F, Names_M);
dfp_o   = clone_base_to_gender_keep(dfp_i,   Names_Base, Names_F, Names_M);
ret2d_o = clone_base_to_gender_keep(ret2d_i, Names_Base, Names_F, Names_M);

vfo_o = vfo_i;
if isstruct(vfo_o)
    vf_flds = fieldnames(vfo_o);
    for kf = 1:numel(vf_flds)
        fn = vf_flds{kf};
        if isstruct(vfo_o.(fn))
            vfo_o.(fn) = clone_base_to_gender_keep(vfo_o.(fn), Names_Base, Names_F, Names_M);
        end
    end
end

P_o   = P_i;
J     = P_o.J;
p_flds = fieldnames(P_o);
for kf = 1:numel(p_flds)
    fn = p_flds{kf};
    if isstruct(P_o.(fn))
        P_o.(fn) = clone_base_to_gender_keep(P_o.(fn), Names_Base, Names_F, Names_M);
    end
end

% Gender-specific survival trajectories sj_F / sj_M -> Params.sj.(HH_<Reg>_{F,M})
if isfield(P_o, 'sj_F') && isfield(P_o, 'sj_M')
    sj_f_vec = reshape(double(P_o.sj_F), [1, J]);
    sj_m_vec = reshape(double(P_o.sj_M), [1, J]);
    if isstruct(P_o.sj)
        sj_s = P_o.sj;
    else
        sj_s = struct();
    end
    for r = 1:N_reg
        if ~isfield(P_i, 'sj') || ~isstruct(P_i.sj) || ~isfield(P_i.sj, Names_F{r})
            sj_s.(Names_F{r}) = sj_f_vec;
        end
        if ~isfield(P_i, 'sj') || ~isstruct(P_i.sj) || ~isfield(P_i.sj, Names_M{r})
            sj_s.(Names_M{r}) = sj_m_vec;
        end
    end
    P_o.sj = sj_s;
end

% Gender-specific unpaid parenting care-time weight omega_ic * omega_ic_mult_{F,M}
if isfield(P_o, 'omega_ic') && isfield(P_o, 'omega_ic_mult_F') && isfield(P_o, 'omega_ic_mult_M')
    mult_f = double(P_o.omega_ic_mult_F);
    mult_m = double(P_o.omega_ic_mult_M);
    om_s   = struct();
    if isstruct(P_o.omega_ic)
        om_s = P_o.omega_ic;
    end
    for r = 1:N_reg
        hb = Names_Base{r};
        if isstruct(P_i.omega_ic) && isfield(P_i.omega_ic, hb)
            om_base = double(P_i.omega_ic.(hb));
        elseif isnumeric(P_i.omega_ic)
            om_base = double(P_i.omega_ic);
        else
            om_base = [];
        end
        if ~isempty(om_base)
            if ~(isstruct(P_i.omega_ic) && isfield(P_i.omega_ic, Names_F{r}))
                om_s.(Names_F{r}) = om_base .* mult_f;
            end
            if ~(isstruct(P_i.omega_ic) && isfield(P_i.omega_ic, Names_M{r}))
                om_s.(Names_M{r}) = om_base .* mult_m;
            end
        end
    end
    P_o.omega_ic = om_s;
end

% Gender-specific age-earnings efficiency trajectories w_reg.(HH_<Reg>_{F,M}) = w_reg_base .* eta_age_{F,M}
if isfield(P_o, 'w_reg') && isfield(P_o, 'eta_age_F') && isfield(P_o, 'eta_age_M')
    eta_f_vec = reshape(double(P_o.eta_age_F), [1, J]);
    eta_m_vec = reshape(double(P_o.eta_age_M), [1, J]);
    w_s       = struct();
    if isstruct(P_o.w_reg)
        w_s = P_o.w_reg;
    end
    for r = 1:N_reg
        hb = Names_Base{r};
        if isstruct(P_i.w_reg) && isfield(P_i.w_reg, hb)
            wb = double(P_i.w_reg.(hb));
        elseif isnumeric(P_i.w_reg) && isscalar(P_i.w_reg)
            wb = double(P_i.w_reg);
        else
            wb = [];
        end
        if ~isempty(wb)
            if isscalar(wb)
                wb_row = wb .* ones(1, J);
            else
                wb_row = reshape(wb, [1, J]);
            end
            if ~(isstruct(P_i.w_reg) && isfield(P_i.w_reg, Names_F{r}))
                w_s.(Names_F{r}) = wb_row .* eta_f_vec;
            end
            if ~(isstruct(P_i.w_reg) && isfield(P_i.w_reg, Names_M{r}))
                w_s.(Names_M{r}) = wb_row .* eta_m_vec;
            end
        end
    end
    P_o.w_reg = w_s;
end
end

function S_out = clone_base_to_gender_keep(S_in, Names_Base, Names_F, Names_M)
S_out = S_in;
if ~isstruct(S_in)
    return;
end
has_any_base = false;
for r = 1:numel(Names_Base)
    if isfield(S_in, Names_Base{r})
        has_any_base = true;
        break;
    end
end
if ~has_any_base
    return;
end
for r = 1:numel(Names_Base)
    hb = Names_Base{r};
    if isfield(S_in, hb)
        if ~isfield(S_out, Names_F{r})
            S_out.(Names_F{r}) = S_in.(hb);
        end
        if ~isfield(S_out, Names_M{r})
            S_out.(Names_M{r}) = S_in.(hb);
        end
    end
end
end

function S_reg = project_gender_slice_to_base(S_in, Names_Base, Names_Sex)
if isempty(S_in)
    S_reg = [];
    return;
end
S_reg = S_in;
for r = 1:numel(Names_Base)
    if isfield(S_in, Names_Sex{r})
        S_reg.(Names_Base{r}) = S_in.(Names_Sex{r});
    end
end
end

function [V_out, MigSeams, MigSeams_BySex] = apply_phase_seam_vfi_dispatch( ...
    V_stay, V_move, SeamSpec, n_a, n_z, a_grid, Params, Regions, Backend, z_grid, ...
    gender_on, Names_Base, Names_F, Names_M, w_F, w_M, MigSeams, MigSeams_BySex)
if ~gender_on
    [V_out, MigSeams.(SeamSpec.Seam_ID)] = Apply_PhaseSeam_Migration_VFI( ...
        V_stay, V_move, SeamSpec, n_a, n_z, a_grid, Params, Regions, Backend, z_grid);
    return;
end

V_stay_F = project_gender_slice_to_base(V_stay, Names_Base, Names_F);
V_move_F = project_gender_slice_to_base(V_move, Names_Base, Names_F);
na_F     = project_gender_slice_to_base(n_a,    Names_Base, Names_F);
nz_F     = project_gender_slice_to_base(n_z,    Names_Base, Names_F);
ag_F     = project_gender_slice_to_base(a_grid, Names_Base, Names_F);
zg_F     = project_gender_slice_to_base(z_grid, Names_Base, Names_F);
P_F      = Params;
if isfield(P_F, 'Q_reg') && isstruct(P_F.Q_reg)
    P_F.Q_reg = project_gender_slice_to_base(P_F.Q_reg, Names_Base, Names_F);
end

V_stay_M = project_gender_slice_to_base(V_stay, Names_Base, Names_M);
V_move_M = project_gender_slice_to_base(V_move, Names_Base, Names_M);
na_M     = project_gender_slice_to_base(n_a,    Names_Base, Names_M);
nz_M     = project_gender_slice_to_base(n_z,    Names_Base, Names_M);
ag_M     = project_gender_slice_to_base(a_grid, Names_Base, Names_M);
zg_M     = project_gender_slice_to_base(z_grid, Names_Base, Names_M);
P_M      = Params;
if isfield(P_M, 'Q_reg') && isstruct(P_M.Q_reg)
    P_M.Q_reg = project_gender_slice_to_base(P_M.Q_reg, Names_Base, Names_M);
end

[V_out_F, Meta_F] = Apply_PhaseSeam_Migration_VFI( ...
    V_stay_F, V_move_F, SeamSpec, na_F, nz_F, ag_F, P_F, Regions, Backend, zg_F);
[V_out_M, Meta_M] = Apply_PhaseSeam_Migration_VFI( ...
    V_stay_M, V_move_M, SeamSpec, na_M, nz_M, ag_M, P_M, Regions, Backend, zg_M);

V_out = struct();
for r = 1:numel(Names_Base)
    V_out.(Names_F{r}) = V_out_F.(Names_Base{r});
    V_out.(Names_M{r}) = V_out_M.(Names_Base{r});
end

sid = SeamSpec.Seam_ID;
MigSeams_BySex.F.(sid) = Meta_F;
MigSeams_BySex.M.(sid) = Meta_M;

Meta_Sum = Meta_F;
if isfield(Meta_F, 'Origin') && isstruct(Meta_F.Origin)
    for r = 1:numel(Names_Base)
        hb   = Names_Base{r};
        Or_F = Meta_F.Origin.(hb);
        Or_M = Meta_M.Origin.(hb);
        Or_B = Or_F;
        Or_B.Choice_Prob   = w_F .* Or_F.Choice_Prob   + w_M .* Or_M.Choice_Prob;
        Or_B.V_Stay_Origin = w_F .* Or_F.V_Stay_Origin + w_M .* Or_M.V_Stay_Origin;
        Or_B.V_Mig_Origin  = w_F .* Or_F.V_Mig_Origin  + w_M .* Or_M.V_Mig_Origin;
        Meta_Sum.Origin.(hb)          = Or_B;
        Meta_Sum.Origin.(Names_F{r})  = Or_F;
        Meta_Sum.Origin.(Names_M{r})  = Or_M;
    end
end
MigSeams.(sid) = Meta_Sum;
end

function [Names_Base, n_d_p, n_a_p, n_z_p, dg_p, ag_p, zg_p, piz_p, ...
          ret_p, dfp_p, vfo_p, nd_p1_p, dg_p1_p, P_p, V_next_4d_p] = ...
          build_stage1_pooled_parenting_workspace( ...
          Names_Base, Names_F, Names_M, ...
          n_d_0, n_a_0, n_z_0, dg_0, ag_0, zg_0, piz_0, ...
          ret_0, dfp_0, vfo_0, P_0, P_exp, V_next_4d_sex, w_F, w_M)
N_reg   = numel(Names_Base);
n_d_p   = ensure_base_from_gender(n_d_0, Names_Base, Names_F);
n_a_p   = ensure_base_from_gender(n_a_0, Names_Base, Names_F);
n_z_p   = ensure_base_from_gender(n_z_0, Names_Base, Names_F);
dg_p    = ensure_base_from_gender(dg_0,  Names_Base, Names_F);
ag_p    = ensure_base_from_gender(ag_0,  Names_Base, Names_F);
zg_p    = ensure_base_from_gender(zg_0,  Names_Base, Names_F);
piz_p   = ensure_base_from_gender(piz_0, Names_Base, Names_F);
ret_p   = ensure_base_from_gender(ret_0, Names_Base, Names_F);
dfp_p   = ensure_base_from_gender(dfp_0, Names_Base, Names_F);

vfo_p = vfo_0;
if isstruct(vfo_p)
    vf_flds = fieldnames(vfo_p);
    for kf = 1:numel(vf_flds)
        fn = vf_flds{kf};
        if isstruct(vfo_p.(fn))
            vfo_p.(fn) = ensure_base_from_gender(vfo_p.(fn), Names_Base, Names_F);
        end
    end
end

nd_p1_p = struct();
dg_p1_p = struct();
for r = 1:N_reg
    hb    = Names_Base{r};
    nd_f  = n_d_p.(hb);
    d_all = dg_p.(hb);
    nd_p1_p.(hb) = [nd_f(1:2), 1];
    dg_p1_p.(hb) = [d_all(1:sum(nd_f(1:2))); d_all(sum(nd_f(1:2)) + 1)];
end

% Weighted pooled parameters across F/M so Stage-1 pooled Bellman evaluates at
% population-consistent mean survival, wage efficiency, and care weight:
P_p = P_0;
J   = P_exp.J;
p_flds = fieldnames(P_exp);
for kf = 1:numel(p_flds)
    fn  = p_flds{kf};
    val = P_exp.(fn);
    if isstruct(val) && isfield(val, Names_F{1}) && isfield(val, Names_M{1})
        s_pool = P_0.(fn);
        if ~isstruct(s_pool)
            s_pool = struct();
        end
        for r = 1:N_reg
            hb = Names_Base{r};
            vf = val.(Names_F{r});
            vm = val.(Names_M{r});
            if isnumeric(vf) && isnumeric(vm) && isequal(size(vf), size(vm))
                s_pool.(hb) = w_F .* double(vf) + w_M .* double(vm);
            elseif ~isfield(s_pool, hb)
                s_pool.(hb) = vf;
            end
        end
        P_p.(fn) = s_pool;
    end
end
if isstruct(P_p.sj)
    for r = 1:N_reg
        hb = Names_Base{r};
        P_p.sj.(hb) = reshape(double(P_p.sj.(hb)), [1, J]);
    end
end

V_next_4d_p = pool_gender_continuation_4d( ...
    V_next_4d_sex, Names_Base, Names_F, Names_M, w_F, w_M, vfo_p, P_p);
end

function S_out = ensure_base_from_gender(S_in, Names_Base, Names_F)
S_out = S_in;
if ~isstruct(S_in)
    return;
end
for r = 1:numel(Names_Base)
    hb = Names_Base{r};
    if ~isfield(S_out, hb) && isfield(S_out, Names_F{r})
        S_out.(hb) = S_out.(Names_F{r});
    end
end
end

function V_pool = pool_gender_continuation_4d( ...
    V_sex, Names_Base, Names_F, Names_M, w_F, w_M, vfo_p, P_p)
is_ez = isstruct(vfo_p) && isfield(vfo_p, 'exoticpreferences') && ...
        (ischar(vfo_p.exoticpreferences) || isstring(vfo_p.exoticpreferences)) && ...
        strcmpi(strtrim(char(vfo_p.exoticpreferences)), 'EpsteinZin');
gamma_ez = 1;
if is_ez
    if isfield(P_p, 'ez_gamma') && isnumeric(P_p.ez_gamma) && isscalar(P_p.ez_gamma)
        gamma_ez = double(P_p.ez_gamma);
    elseif isfield(P_p, 'gamma_ez') && isnumeric(P_p.gamma_ez) && isscalar(P_p.gamma_ez)
        gamma_ez = double(P_p.gamma_ez);
    elseif isfield(P_p, 'eta_c') && isnumeric(P_p.eta_c) && isscalar(P_p.eta_c)
        gamma_ez = double(P_p.eta_c);
    end
end

V_pool = struct();
for r = 1:numel(Names_Base)
    hb = Names_Base{r};
    VF = V_sex.(Names_F{r});
    VM = V_sex.(Names_M{r});
    if ~is_ez || abs(gamma_ez - 1) <= 1e-12
        V_pool.(hb) = w_F .* VF + w_M .* VM;
    else
        p_exp = 1 - gamma_ez;
        fin_mask = isfinite(VF) & isfinite(VM);
        if all(VF(fin_mask) > 0) && all(VM(fin_mask) > 0)
            V_pool.(hb) = (w_F .* (VF .^ p_exp) + w_M .* (VM .^ p_exp)) .^ (1 / p_exp);
        elseif all(VF(fin_mask) < 0) && all(VM(fin_mask) < 0)
            V_pool.(hb) = -((w_F .* ((-VF) .^ p_exp) + w_M .* ((-VM) .^ p_exp)) .^ (1 / p_exp));
        else
            V_pool.(hb) = w_F .* VF + w_M .* VM;
        end
    end
end
end
