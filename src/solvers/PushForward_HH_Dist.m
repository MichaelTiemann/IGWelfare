function [StationaryDist, MigMass] = PushForward_HH_Dist(StationaryDist, jequaloneDist, Cache, Regions, Launch_Reg_Shares)
% Pushes jequaloneDist forward across all J ages using cached Tan operators.
% When Cache.Mig_Enabled == false, executes the exact region-isolated baseline loop (0-ULP).
% When Cache.Mig_Enabled == true, advances age jj as the outer loop, applies sparse cross-region
% seam operators, and normalizes StationaryDist.(HH_r) = M_r / W_r^HH for exact PType compatibility.
% Under Tier 2 (Wave M5, Cache.Newcomer_Enabled == true), routes stayers into the Anchored Phase-2
% channel and cross-region movers at PreParenting / intra-Phase-2 seams into the Newcomer Phase-2
% channel, re-merging cleanly upon entering Phase 3 with zero non-PType struct pollution.

N_reg  = length(Regions);
if isfield(Cache, 'Gender_Enabled') && logical(Cache.Gender_Enabled)
    if nargin < 5
        Launch_Reg_Shares = [];
    end
    [StationaryDist, MigMass] = push_forward_gender_dist( ...
        StationaryDist, jequaloneDist, Cache, Regions, Launch_Reg_Shares);
    return;
end
mig_on = isfield(Cache, 'Mig_Enabled') && logical(Cache.Mig_Enabled);

if ~mig_on
    for r_idx = 1:N_reg
        hh_type = ['HH_', Regions{r_idx}];
        C       = Cache.(hh_type);
        DistKron = zeros(C.N_a * C.N_z, C.J);
        dist_jj  = reshape(double(gather(jequaloneDist.(hh_type))), [C.N_a * C.N_z, 1]);
        DistKron(:, 1) = dist_jj;

        for jj = 1:(C.J - 1)
            % Step 1 of Tan: sparse endogenous + experience-asset push (at most 2*N_a*N_z nnz)
            dist_mid = reshape(C.GammaT{jj} * dist_jj, [C.N_a, C.N_z]);
            % Step 2 of Tan: dense [N_a x N_z] * [N_z x N_z] BLAS GEMM
            dist_jj  = reshape(dist_mid * C.pi_z, [C.N_a * C.N_z, 1]);
            DistKron(:, jj + 1) = dist_jj;
        end

        DistKron = DistKron .* C.mewj;
        StationaryDist.(hh_type) = reshape(DistKron, [C.n_a_vec, C.N_z, C.J]);
    end
    if nargout >= 2
        C1 = Cache.(['HH_', Regions{1}]);
        if isfield(Cache, 'Base_HH_Shares')
            bw = Cache.Base_HH_Shares(:);
        else
            bw = ones(N_reg, 1) / max(1, N_reg);
        end
        base_mass = bw * C1.mewj;
        MigMass = struct( ...
            'Mig_Enabled',               false, ...
            'Newcomer_Ramp_Enabled',     false, ...
            'Launch_Reg_Shares',         bw, ...
            'HH_Pop_Shares',             bw, ...
            'Age_Reg_Shares',            repmat(bw, [1, C1.J]), ...
            'Joint_Age_Reg_Mass',        base_mass, ...
            'Anchored_Age_Reg_Mass',     base_mass, ...
            'Newcomer_Age_Reg_Mass',     zeros(N_reg, C1.J), ...
            'Newcomer_Age_Reg_Shares',   zeros(N_reg, C1.J), ...
            'Newcomer_Share_Phase2_Reg', zeros(N_reg, 1), ...
            'Newcomer_Share_Phase2_Nat', 0.0, ...
            'Stage1_Pupil_Shares',       bw, ...
            'Stage2_Primary_Shares',     bw, ...
            'Stage2_Adolescent_Shares',  bw, ...
            'Stage2_School_Shares',      bw, ...
            'Pupil_Cohort_Mass_Vec',     bw', ...
            'Seam_Flow_Matrices',        struct());
    end
    return;
end

% --- ENDOGENOUS MULTI-SEAM AGE-OUTER FORWARD MIXING ---
if nargin >= 5 && ~isempty(Launch_Reg_Shares)
    w_j1 = double(gather(Launch_Reg_Shares(:)));
elseif isstruct(jequaloneDist) && isfield(jequaloneDist, 'Launch_Reg_Shares') && numel(jequaloneDist.Launch_Reg_Shares) == N_reg
    w_j1 = double(gather(jequaloneDist.Launch_Reg_Shares(:)));
else
    w_j1 = Cache.Base_HH_Shares(:);
end
w_j1 = w_j1 / max(1e-15, sum(w_j1));

C_ref       = Cache.(['HH_', Regions{1}]);
J           = C_ref.J;
mewj_ref    = C_ref.mewj;
SeamPlan    = Cache.MigSeamPlan;
newcomer_on = isfield(Cache, 'Newcomer_Enabled') && logical(Cache.Newcomer_Enabled) ...
    && isfield(C_ref, 'GammaT_Newcomer');

j_p2 = resolve_phase2_indices(Cache, SeamPlan, J);

Seam_Flows = struct();
has_ops    = isfield(Cache, 'MigSeamOps') && ~isempty(Cache.MigSeamOps);
oe_on      = isfield(Cache, 'OE_Return_Enabled') && logical(Cache.OE_Return_Enabled) && isfield(Cache, 'OE_Diaspora');
if oe_on
    [oe_cur, oe_rel_mass0, oe_emig_sh0] = init_oe_diaspora_pool(jequaloneDist, Cache, Regions, w_j1);
    OE_Mass_By_Age    = zeros(1, J);
    OE_Mass_By_Age(1) = sum(oe_cur);
    OE_Ret_By_Reg_Tot = zeros(N_reg, 1);
end

if ~newcomer_on
    % Tier-1 single-channel age-outer mixing (0-ULP identity when Enable_Newcomer_Whanau_Ramp is false)
    JointKron = cell(1, N_reg);
    dist_cur  = cell(1, N_reg);
    for r_idx = 1:N_reg
        hh_type = ['HH_', Regions{r_idx}];
        C       = Cache.(hh_type);
        d1      = reshape(double(gather(jequaloneDist.(hh_type))), [C.N_a * C.N_z, 1]);
        d1      = d1 / max(1e-15, sum(d1));
        dist_cur{r_idx}        = w_j1(r_idx) .* d1;
        JointKron{r_idx}       = zeros(C.N_a * C.N_z, J);
        JointKron{r_idx}(:, 1) = dist_cur{r_idx};
    end

    for jj = 1:(J - 1)
        dist_pre = cell(1, N_reg);
        for r_idx = 1:N_reg
            C        = Cache.(['HH_', Regions{r_idx}]);
            dist_mid = reshape(C.GammaT{jj} * dist_cur{r_idx}, [C.N_a, C.N_z]);
            dist_pre{r_idx} = reshape(dist_mid * C.pi_z, [C.N_a * C.N_z, 1]);
        end

        if oe_on
            OEC    = Cache.OE_Diaspora;
            oe_mid = reshape(OEC.GammaT_OE * oe_cur, [OEC.N_ah, OEC.N_z]);
            oe_pre = reshape(oe_mid * OEC.pi_z_OE, [OEC.N_ahz, 1]);
        end

        k_s = SeamPlan.Seam_After_Step(jj);
        if has_ops && k_s > 0 && k_s <= numel(Cache.MigSeamOps) && ~isempty(Cache.MigSeamOps{k_s})
            Op        = Cache.MigSeamOps{k_s};
            F_cohort  = zeros(N_reg, N_reg);
            dist_post = cell(1, N_reg);
            for r_dest = 1:N_reg
                acc = zeros(size(dist_pre{r_dest}));
                for r_orig = 1:N_reg
                    flow_vec = Op.Blocks{r_orig, r_dest} * dist_pre{r_orig};
                    F_cohort(r_orig, r_dest) = sum(flow_vec);
                    acc = acc + flow_vec;
                end
                dist_post{r_dest} = acc;
            end

            oe_in_reg = zeros(1, N_reg);
            if oe_on && isfield(Cache.OE_Diaspora.ReturnOps, Op.Seam_ID)
                ROp = Cache.OE_Diaspora.ReturnOps.(Op.Seam_ID);
                for r_dest = 1:N_reg
                    ret_vec = ROp.Return_Blocks{r_dest} * oe_pre;
                    oe_in_reg(r_dest) = sum(ret_vec);
                    if oe_in_reg(r_dest) > 0.0
                        dist_post{r_dest} = dist_post{r_dest} + ret_vec;
                    end
                end
                oe_cur = ROp.Stay_Block * oe_pre;
                OE_Ret_By_Reg_Tot = OE_Ret_By_Reg_Tot + oe_in_reg(:);
            elseif oe_on
                oe_cur = oe_pre;
            end

            dist_cur = dist_post;
            sf_entry = struct( ...
                'j_idx',           Op.j_idx, ...
                'Cohort_Flow_Reg', F_cohort, ...
                'Pop_Flow_Reg',    mewj_ref(jj + 1) .* F_cohort, ...
                'Pre_Cohort_Dist', {dist_pre});
            if oe_on
                dom_post_m = sum(F_cohort(:)) + sum(oe_in_reg);
                oe_pre_m   = sum(oe_pre);
                sf_entry.OE_Pre_Diaspora_Dist        = oe_pre;
                sf_entry.OE_Pre_Diaspora_Mass        = oe_pre_m;
                sf_entry.OE_Post_Diaspora_Mass       = sum(oe_cur);
                sf_entry.OE_Return_Flow_Reg          = oe_in_reg;
                sf_entry.OE_Return_Pop_Flow_Reg      = mewj_ref(jj + 1) .* oe_in_reg;
                sf_entry.OE_Conditional_Return_Share = sum(oe_in_reg) / max(1e-15, oe_pre_m);
                sf_entry.OE_Return_Inflow_Share      = sum(oe_in_reg) / max(1e-15, dom_post_m);
            end
            Seam_Flows.(Op.Seam_ID) = sf_entry;
        else
            dist_cur = dist_pre;
            if oe_on
                oe_cur = oe_pre;
            end
        end
        if oe_on
            OE_Mass_By_Age(jj + 1) = sum(oe_cur);
        end

        for r_idx = 1:N_reg
            JointKron{r_idx}(:, jj + 1) = dist_cur{r_idx};
        end
    end

    JointKron_Anc = JointKron;
    JointKron_New = cell(1, N_reg);
    for r_idx = 1:N_reg
        C = Cache.(['HH_', Regions{r_idx}]);
        JointKron_New{r_idx} = zeros(C.N_a * C.N_z, J);
    end
else
    % Tier-2 (Wave M5): Dual-channel Anchored vs. Newcomer Phase-2 forwarding & Phase-3 re-merge
    is_p2_age         = false(1, J);
    is_p2_age(j_p2)   = true;

    JointKron     = cell(1, N_reg);
    JointKron_Anc = cell(1, N_reg);
    JointKron_New = cell(1, N_reg);
    dist_anc      = cell(1, N_reg);
    dist_new      = cell(1, N_reg);

    for r_idx = 1:N_reg
        hh_type = ['HH_', Regions{r_idx}];
        C       = Cache.(hh_type);
        N_az    = C.N_a * C.N_z;
        d1      = reshape(double(gather(jequaloneDist.(hh_type))), [N_az, 1]);
        d1      = d1 / max(1e-15, sum(d1));

        dist_anc{r_idx} = w_j1(r_idx) .* d1;
        dist_new{r_idx} = zeros(N_az, 1);

        JointKron_Anc{r_idx}       = zeros(N_az, J);
        JointKron_New{r_idx}       = zeros(N_az, J);
        JointKron{r_idx}           = zeros(N_az, J);
        JointKron_Anc{r_idx}(:, 1) = dist_anc{r_idx};
        JointKron{r_idx}(:, 1)     = dist_anc{r_idx};
    end

    for jj = 1:(J - 1)
        dist_pre_anc = cell(1, N_reg);
        dist_pre_new = cell(1, N_reg);
        dist_pre_tot = cell(1, N_reg);

        for r_idx = 1:N_reg
            C    = Cache.(['HH_', Regions{r_idx}]);
            N_az = C.N_a * C.N_z;

            mid_anc             = reshape(C.GammaT{jj} * dist_anc{r_idx}, [C.N_a, C.N_z]);
            dist_pre_anc{r_idx} = reshape(mid_anc * C.pi_z, [N_az, 1]);

            if is_p2_age(jj) && ~isempty(C.GammaT_Newcomer{jj}) && any(dist_new{r_idx} ~= 0.0)
                mid_new             = reshape(C.GammaT_Newcomer{jj} * dist_new{r_idx}, [C.N_a, C.N_z]);
                dist_pre_new{r_idx} = reshape(mid_new * C.pi_z, [N_az, 1]);
            else
                dist_pre_new{r_idx} = zeros(N_az, 1);
            end

            % Re-merge Newcomer into Anchored upon entering post-parenting Phase 3 (jj + 1 > j_s2_end)
            if ~is_p2_age(jj + 1) && any(dist_pre_new{r_idx} ~= 0.0)
                dist_pre_anc{r_idx} = dist_pre_anc{r_idx} + dist_pre_new{r_idx};
                dist_pre_new{r_idx} = zeros(N_az, 1);
            end

            dist_pre_tot{r_idx} = dist_pre_anc{r_idx} + dist_pre_new{r_idx};
        end

        if oe_on
            OEC    = Cache.OE_Diaspora;
            oe_mid = reshape(OEC.GammaT_OE * oe_cur, [OEC.N_ah, OEC.N_z]);
            oe_pre = reshape(oe_mid * OEC.pi_z_OE, [OEC.N_ahz, 1]);
        end

        k_s = SeamPlan.Seam_After_Step(jj);
        if has_ops && k_s > 0 && k_s <= numel(Cache.MigSeamOps) && ~isempty(Cache.MigSeamOps{k_s})
            Op            = Cache.MigSeamOps{k_s};
            F_cohort      = zeros(N_reg, N_reg);
            F_cohort_anc  = zeros(N_reg, N_reg);
            F_cohort_new  = zeros(N_reg, N_reg);
            dist_post_anc = cell(1, N_reg);
            dist_post_new = cell(1, N_reg);

            if is_p2_age(jj + 1)
                % PreParenting or intra-Phase-2 Midlife seam:
                % stayers (r_orig == r_dest) enter Anchored; cross-region movers enter/reset to Newcomer
                for r_dest = 1:N_reg
                    stay_vec = Op.Blocks{r_dest, r_dest} * dist_pre_tot{r_dest};
                    F_cohort(r_dest, r_dest)     = sum(stay_vec);
                    F_cohort_anc(r_dest, r_dest) = sum(Op.Blocks{r_dest, r_dest} * dist_pre_anc{r_dest});
                    F_cohort_new(r_dest, r_dest) = sum(Op.Blocks{r_dest, r_dest} * dist_pre_new{r_dest});
                    dist_post_anc{r_dest}        = stay_vec;

                    move_acc = zeros(size(dist_pre_tot{r_dest}));
                    for r_orig = 1:N_reg
                        if r_orig == r_dest
                            continue;
                        end
                        flow_vec = Op.Blocks{r_orig, r_dest} * dist_pre_tot{r_orig};
                        F_cohort(r_orig, r_dest)     = sum(flow_vec);
                        F_cohort_anc(r_orig, r_dest) = sum(Op.Blocks{r_orig, r_dest} * dist_pre_anc{r_orig});
                        F_cohort_new(r_orig, r_dest) = sum(Op.Blocks{r_orig, r_dest} * dist_pre_new{r_orig});
                        move_acc = move_acc + flow_vec;
                    end
                    dist_post_new{r_dest} = move_acc;
                end
            else
                % Post-parenting (or Phase-1) seam: single merged channel
                for r_dest = 1:N_reg
                    acc = zeros(size(dist_pre_tot{r_dest}));
                    for r_orig = 1:N_reg
                        flow_vec = Op.Blocks{r_orig, r_dest} * dist_pre_tot{r_orig};
                        F_cohort(r_orig, r_dest) = sum(flow_vec);
                        acc = acc + flow_vec;
                    end
                    dist_post_anc{r_dest} = acc;
                    dist_post_new{r_dest} = zeros(size(acc));
                end
                F_cohort_anc = F_cohort;
            end

            oe_in_reg = zeros(1, N_reg);
            if oe_on && isfield(Cache.OE_Diaspora.ReturnOps, Op.Seam_ID)
                ROp = Cache.OE_Diaspora.ReturnOps.(Op.Seam_ID);
                for r_dest = 1:N_reg
                    ret_vec = ROp.Return_Blocks{r_dest} * oe_pre;
                    oe_in_reg(r_dest) = sum(ret_vec);
                    if oe_in_reg(r_dest) > 0.0
                        if is_p2_age(jj + 1)
                            dist_post_new{r_dest} = dist_post_new{r_dest} + ret_vec;
                        else
                            dist_post_anc{r_dest} = dist_post_anc{r_dest} + ret_vec;
                        end
                    end
                end
                oe_cur = ROp.Stay_Block * oe_pre;
                OE_Ret_By_Reg_Tot = OE_Ret_By_Reg_Tot + oe_in_reg(:);
            elseif oe_on
                oe_cur = oe_pre;
            end

            dist_anc = dist_post_anc;
            dist_new = dist_post_new;
            sf_entry = struct( ...
                'j_idx',                    Op.j_idx, ...
                'Cohort_Flow_Reg',          F_cohort, ...
                'Cohort_Flow_FromAnchored', F_cohort_anc, ...
                'Cohort_Flow_FromNewcomer', F_cohort_new, ...
                'Pop_Flow_Reg',             mewj_ref(jj + 1) .* F_cohort, ...
                'Pre_Cohort_Dist',          {dist_pre_tot}, ...
                'Pre_Anchored_Cohort_Dist', {dist_pre_anc}, ...
                'Pre_Newcomer_Cohort_Dist', {dist_pre_new});
            if oe_on
                dom_post_m = sum(F_cohort(:)) + sum(oe_in_reg);
                oe_pre_m   = sum(oe_pre);
                sf_entry.OE_Pre_Diaspora_Dist        = oe_pre;
                sf_entry.OE_Pre_Diaspora_Mass        = oe_pre_m;
                sf_entry.OE_Post_Diaspora_Mass       = sum(oe_cur);
                sf_entry.OE_Return_Flow_Reg          = oe_in_reg;
                sf_entry.OE_Return_Pop_Flow_Reg      = mewj_ref(jj + 1) .* oe_in_reg;
                sf_entry.OE_Conditional_Return_Share = sum(oe_in_reg) / max(1e-15, oe_pre_m);
                sf_entry.OE_Return_Inflow_Share      = sum(oe_in_reg) / max(1e-15, dom_post_m);
            end
            Seam_Flows.(Op.Seam_ID) = sf_entry;
        else
            dist_anc = dist_pre_anc;
            dist_new = dist_pre_new;
            if oe_on
                oe_cur = oe_pre;
            end
        end
        if oe_on
            OE_Mass_By_Age(jj + 1) = sum(oe_cur);
        end

        for r_idx = 1:N_reg
            JointKron_Anc{r_idx}(:, jj + 1) = dist_anc{r_idx};
            JointKron_New{r_idx}(:, jj + 1) = dist_new{r_idx};
            JointKron{r_idx}(:, jj + 1)     = dist_anc{r_idx} + dist_new{r_idx};
        end
    end
end

Age_Reg_Shares          = zeros(N_reg, J);
Joint_Age_Reg_Mass      = zeros(N_reg, J);
Anchored_Age_Reg_Mass   = zeros(N_reg, J);
Newcomer_Age_Reg_Mass   = zeros(N_reg, J);
HH_Pop_Shares           = zeros(N_reg, 1);
Phase2_Anchored_Mass    = struct();
Phase2_Newcomer_Mass    = struct();

for r_idx = 1:N_reg
    hh_type = ['HH_', Regions{r_idx}];
    C       = Cache.(hh_type);
    Age_Reg_Shares(r_idx, :)        = sum(JointKron{r_idx}, 1);
    M_rj                            = JointKron{r_idx} .* C.mewj;
    M_anc_rj                        = JointKron_Anc{r_idx} .* C.mewj;
    M_new_rj                        = JointKron_New{r_idx} .* C.mewj;
    Joint_Age_Reg_Mass(r_idx, :)    = sum(M_rj, 1);
    Anchored_Age_Reg_Mass(r_idx, :) = sum(M_anc_rj, 1);
    Newcomer_Age_Reg_Mass(r_idx, :) = sum(M_new_rj, 1);
    w_tot                           = sum(Joint_Age_Reg_Mass(r_idx, :));
    HH_Pop_Shares(r_idx)            = w_tot;
    if w_tot > 1e-15
        Dist_norm = M_rj ./ w_tot;
    else
        d1_fb     = reshape(double(gather(jequaloneDist.(hh_type))), [C.N_a * C.N_z, 1]);
        d1_fb     = d1_fb / max(1e-15, sum(d1_fb));
        Dist_norm = d1_fb * (C.mewj / max(1e-15, sum(C.mewj)));
    end
    StationaryDist.(hh_type) = reshape(Dist_norm, [C.n_a_vec, C.N_z, C.J]);
    if ~isempty(j_p2)
        Phase2_Anchored_Mass.(hh_type) = reshape(M_anc_rj(:, j_p2), [C.n_a_vec, C.N_z, numel(j_p2)]);
        Phase2_Newcomer_Mass.(hh_type) = reshape(M_new_rj(:, j_p2), [C.n_a_vec, C.N_z, numel(j_p2)]);
    end
end

Newcomer_Age_Reg_Shares = Newcomer_Age_Reg_Mass ./ max(1e-15, Joint_Age_Reg_Mass);
if ~isempty(j_p2)
    p2_tot_reg                = sum(Joint_Age_Reg_Mass(:, j_p2), 2);
    p2_new_reg                = sum(Newcomer_Age_Reg_Mass(:, j_p2), 2);
    Newcomer_Share_Phase2_Reg = p2_new_reg ./ max(1e-15, p2_tot_reg);
    Newcomer_Share_Phase2_Nat = sum(p2_new_reg) / max(1e-15, sum(p2_tot_reg));
else
    Newcomer_Share_Phase2_Reg = zeros(N_reg, 1);
    Newcomer_Share_Phase2_Nat = 0.0;
end

HH_Pop_Shares = HH_Pop_Shares / max(1e-15, sum(HH_Pop_Shares));
has_firms = isfield(StationaryDist, ['Firm_', Regions{1}]);
if isfield(StationaryDist, 'ptweights') && ~isempty(StationaryDist.ptweights)
    n_pt = numel(StationaryDist.ptweights);
    if n_pt >= 2 * N_reg
        hh_tot_pt = sum(StationaryDist.ptweights(1:N_reg));
        StationaryDist.ptweights(1:N_reg) = hh_tot_pt .* HH_Pop_Shares;
    elseif n_pt == N_reg && ~has_firms
        hh_tot_pt = sum(StationaryDist.ptweights);
        StationaryDist.ptweights = hh_tot_pt .* HH_Pop_Shares;
    end
elseif ~has_firms
    StationaryDist.ptweights = HH_Pop_Shares;
end

s1_sh  = normalize_stage_shares(Joint_Age_Reg_Mass, SeamPlan.Stage1_ECE_Indices,        HH_Pop_Shares);
s2p_sh = normalize_stage_shares(Joint_Age_Reg_Mass, SeamPlan.Stage2_Primary_Indices,    HH_Pop_Shares);
s2a_sh = normalize_stage_shares(Joint_Age_Reg_Mass, SeamPlan.Stage2_Adolescent_Indices, HH_Pop_Shares);
s2_sh  = normalize_stage_shares(Joint_Age_Reg_Mass, SeamPlan.Stage2_School_Indices,     HH_Pop_Shares);
pup_sh = normalize_stage_shares(Joint_Age_Reg_Mass, unique([SeamPlan.Stage1_ECE_Indices, SeamPlan.Stage2_School_Indices]), HH_Pop_Shares);

MigMass = struct( ...
    'Mig_Enabled',               true, ...
    'Newcomer_Ramp_Enabled',     newcomer_on, ...
    'Launch_Reg_Shares',         w_j1, ...
    'HH_Pop_Shares',             HH_Pop_Shares, ...
    'Age_Reg_Shares',            Age_Reg_Shares, ...
    'Joint_Age_Reg_Mass',        Joint_Age_Reg_Mass, ...
    'Anchored_Age_Reg_Mass',     Anchored_Age_Reg_Mass, ...
    'Newcomer_Age_Reg_Mass',     Newcomer_Age_Reg_Mass, ...
    'Newcomer_Age_Reg_Shares',   Newcomer_Age_Reg_Shares, ...
    'Newcomer_Share_Phase2_Reg', Newcomer_Share_Phase2_Reg, ...
    'Newcomer_Share_Phase2_Nat', Newcomer_Share_Phase2_Nat, ...
    'Phase2_Indices',            j_p2, ...
    'Phase2_Anchored_Mass',      Phase2_Anchored_Mass, ...
    'Phase2_Newcomer_Mass',      Phase2_Newcomer_Mass, ...
    'Stage1_Pupil_Shares',       s1_sh, ...
    'Stage2_Primary_Shares',     s2p_sh, ...
    'Stage2_Adolescent_Shares',  s2a_sh, ...
    'Stage2_School_Shares',      s2_sh, ...
    'Pupil_Cohort_Mass_Vec',     pup_sh', ...
    'Seam_Flow_Matrices',        Seam_Flows);

if oe_on
    tot_native_0 = 1.0 + oe_rel_mass0;
    dom_by_age   = sum(Age_Reg_Shares, 1);
    cum_ret_m    = sum(OE_Ret_By_Reg_Tot);
    MigMass.OE_Return_Enabled = true;
    MigMass.Diaspora = struct( ...
        'Init_Emig_Cohort_Share',              oe_emig_sh0, ...
        'Init_Relative_Dom_Mass',              oe_rel_mass0, ...
        'Diaspora_Rel_Mass_By_Age',            OE_Mass_By_Age, ...
        'Domestic_Rel_Mass_By_Age',            dom_by_age, ...
        'Total_Rel_Cohort_By_Age',             dom_by_age + OE_Mass_By_Age, ...
        'Native_Cohort_Dom_Share_By_Age',      dom_by_age ./ max(1e-15, tot_native_0), ...
        'Native_Cohort_Diaspora_Share_By_Age', OE_Mass_By_Age ./ max(1e-15, tot_native_0), ...
        'Cumulative_Return_Rel_Mass',          cum_ret_m, ...
        'Cumulative_Return_Share_Of_Emig',     cum_ret_m / max(1e-15, oe_rel_mass0), ...
        'Cumulative_Return_By_Reg',            OE_Ret_By_Reg_Tot(:)');
end
end

function j_p2 = resolve_phase2_indices(Cache, SeamPlan, J)
if isfield(Cache, 'Newcomer_j_p2') && ~isempty(Cache.Newcomer_j_p2)
    raw = Cache.Newcomer_j_p2;
elseif isfield(Cache, 'Phase2_Indices') && ~isempty(Cache.Phase2_Indices)
    raw = Cache.Phase2_Indices;
elseif isstruct(SeamPlan) && isfield(SeamPlan, 'Stage1_ECE_Indices') && isfield(SeamPlan, 'Stage2_School_Indices')
    raw = unique([SeamPlan.Stage1_ECE_Indices, SeamPlan.Stage2_School_Indices]);
else
    raw = [];
end
raw  = reshape(raw, 1, []);
j_p2 = raw(raw >= 1 & raw <= J);
end

function sh = normalize_stage_shares(Joint_Age_Reg_Mass, j_idx_vec, fallback_sh)
J_max = size(Joint_Age_Reg_Mass, 2);
valid = j_idx_vec(j_idx_vec >= 1 & j_idx_vec <= J_max);
if isempty(valid)
    sh = fallback_sh;
    return;
end
raw = sum(Joint_Age_Reg_Mass(:, valid), 2);
tot = sum(raw);
if tot > 1e-15
    sh = raw / tot;
else
    sh = fallback_sh;
end
end

function [oe_vec, rel_mass, emig_sh] = init_oe_diaspora_pool(jequaloneDist, Cache, Regions, w_j1)
OEC   = Cache.OE_Diaspora;
N_reg = numel(Regions);
if isstruct(jequaloneDist) && isfield(jequaloneDist, 'OE_Diaspora_Dist_3D') && ...
   numel(jequaloneDist.OE_Diaspora_Dist_3D) == OEC.N_ahz
    d3 = double(gather(jequaloneDist.OE_Diaspora_Dist_3D));
    d3 = d3(:) / max(1e-15, sum(d3(:)));
    if isfield(jequaloneDist, 'OE_Relative_Dom_Mass')
        rel_mass = max(0.0, double(gather(jequaloneDist.OE_Relative_Dom_Mass)));
    else
        rel_mass = OEC.Default_Rel_Dom_Mass;
    end
    if isfield(jequaloneDist, 'OE_Emig_Cohort_Share')
        emig_sh = max(0.0, double(gather(jequaloneDist.OE_Emig_Cohort_Share)));
    else
        emig_sh = rel_mass / max(1e-15, 1.0 + rel_mass);
    end
else
    acc_3d = zeros(OEC.n_a1, OEC.n_h, OEC.N_z);
    for r = 1:N_reg
        ht  = ['HH_', Regions{r}];
        d4  = reshape(double(gather(jequaloneDist.(ht))), [OEC.n_a1, OEC.n_h, OEC.n_th, OEC.N_z]);
        d3r = reshape(sum(d4, 3), [OEC.n_a1, OEC.n_h, OEC.N_z]);
        for iz = 1:OEC.N_z
            iz_cl = OEC.Clean_Z_Map(iz);
            acc_3d(:, :, iz_cl) = acc_3d(:, :, iz_cl) + w_j1(r) .* d3r(:, :, iz);
        end
    end
    acc_3d   = acc_3d .* reshape(OEC.Fallback_Skill_W, [1, OEC.n_h, 1]);
    d3       = acc_3d(:) / max(1e-15, sum(acc_3d(:)));
    rel_mass = OEC.Default_Rel_Dom_Mass;
    emig_sh  = rel_mass / max(1e-15, 1.0 + rel_mass);
end
oe_vec = rel_mass .* d3;
end


function [StationaryDist, MigMass] = push_forward_gender_dist( ...
    StationaryDist, jequaloneDist, Cache, Regions, Launch_Reg_Shares)
N_reg      = numel(Regions);
Names_Base = Cache.Names_HH_Base;
Names_F    = Cache.Names_HH_F;
Names_M    = Cache.Names_HH_M;
w_F        = Cache.Pop_Share_F;
w_M        = Cache.Pop_Share_M;

jd_F = extract_sex_jequalone(jequaloneDist, 'F', Names_Base, Names_F);
jd_M = extract_sex_jequalone(jequaloneDist, 'M', Names_Base, Names_M);

lsh_F = Launch_Reg_Shares;
lsh_M = Launch_Reg_Shares;
if isempty(Launch_Reg_Shares) && isstruct(jequaloneDist) && isfield(jequaloneDist, 'Launch_Reg_Shares_BySex')
    if isfield(jequaloneDist.Launch_Reg_Shares_BySex, 'F')
        lsh_F = jequaloneDist.Launch_Reg_Shares_BySex.F;
    end
    if isfield(jequaloneDist.Launch_Reg_Shares_BySex, 'M')
        lsh_M = jequaloneDist.Launch_Reg_Shares_BySex.M;
    end
end

[SD_F, MM_F] = PushForward_HH_Dist(struct(), jd_F, Cache.BySex.F, Regions, lsh_F);
[SD_M, MM_M] = PushForward_HH_Dist(struct(), jd_M, Cache.BySex.M, Regions, lsh_M);

sh_F = reshape(double(MM_F.HH_Pop_Shares), [N_reg, 1]);
sh_M = reshape(double(MM_M.HH_Pop_Shares), [N_reg, 1]);
w_reg_F   = w_F .* sh_F;
w_reg_M   = w_M .* sh_M;
w_reg_agg = w_reg_F + w_reg_M;
w_reg_agg = w_reg_agg ./ max(1e-15, sum(w_reg_agg));

for r = 1:N_reg
    hb = Names_Base{r};
    hf = Names_F{r};
    hm = Names_M{r};
    DF = SD_F.(hb);
    DM = SD_M.(hb);
    StationaryDist.(hf) = DF;
    StationaryDist.(hm) = DM;
    denom_r = w_reg_F(r) + w_reg_M(r);
    if denom_r > 1e-15
        StationaryDist.(hb) = (w_reg_F(r) .* DF + w_reg_M(r) .* DM) ./ denom_r;
    else
        StationaryDist.(hb) = w_F .* DF + w_M .* DM;
    end
end

w_hh_8 = [w_reg_F; w_reg_M];
w_hh_8 = w_hh_8 ./ max(1e-15, sum(w_hh_8));
StationaryDist.Gender_HH_Pop_Shares = w_hh_8;
StationaryDist.Reg_HH_Pop_Shares    = w_reg_agg;

has_firms = isfield(StationaryDist, ['Firm_', Regions{1}]);
if isfield(StationaryDist, 'ptweights') && ~isempty(StationaryDist.ptweights)
    n_pt = numel(StationaryDist.ptweights);
    if n_pt == 3 * N_reg || (n_pt > 2 * N_reg && has_firms)
        hh_tot_pt = sum(StationaryDist.ptweights(1:(2 * N_reg)));
        StationaryDist.ptweights(1:(2 * N_reg)) = hh_tot_pt .* w_hh_8;
    elseif n_pt == 2 * N_reg && ~has_firms
        hh_tot_pt = sum(StationaryDist.ptweights);
        StationaryDist.ptweights = hh_tot_pt .* w_hh_8;
    elseif n_pt == 2 * N_reg && has_firms
        hh_tot_pt = sum(StationaryDist.ptweights(1:N_reg));
        StationaryDist.ptweights(1:N_reg) = hh_tot_pt .* w_reg_agg;
    elseif n_pt == N_reg && ~has_firms
        hh_tot_pt = sum(StationaryDist.ptweights);
        StationaryDist.ptweights = hh_tot_pt .* w_reg_agg;
    end
elseif ~has_firms
    StationaryDist.ptweights = w_hh_8;
end

Joint_Agg = w_F .* MM_F.Joint_Age_Reg_Mass    + w_M .* MM_M.Joint_Age_Reg_Mass;
Anc_Agg   = w_F .* MM_F.Anchored_Age_Reg_Mass + w_M .* MM_M.Anchored_Age_Reg_Mass;
New_Agg   = w_F .* MM_F.Newcomer_Age_Reg_Mass + w_M .* MM_M.Newcomer_Age_Reg_Mass;

MigMass = MM_F;
MigMass.Gender_Enabled            = true;
MigMass.Pop_Share_F               = w_F;
MigMass.Pop_Share_M               = w_M;
MigMass.Gender_HH_Pop_Shares      = w_hh_8;
MigMass.Launch_Reg_Shares         = w_F .* MM_F.Launch_Reg_Shares + w_M .* MM_M.Launch_Reg_Shares;
MigMass.HH_Pop_Shares             = w_reg_agg;
MigMass.Age_Reg_Shares            = w_F .* MM_F.Age_Reg_Shares    + w_M .* MM_M.Age_Reg_Shares;
MigMass.Joint_Age_Reg_Mass        = Joint_Agg;
MigMass.Anchored_Age_Reg_Mass     = Anc_Agg;
MigMass.Newcomer_Age_Reg_Mass     = New_Agg;
MigMass.Newcomer_Age_Reg_Shares   = New_Agg ./ max(1e-15, Joint_Agg);
if isfield(MM_F, 'Phase2_Indices') && ~isempty(MM_F.Phase2_Indices)
    jp2 = MM_F.Phase2_Indices;
    p2_tot = sum(Joint_Agg(:, jp2), 2);
    p2_new = sum(New_Agg(:, jp2), 2);
    MigMass.Newcomer_Share_Phase2_Reg = p2_new ./ max(1e-15, p2_tot);
    MigMass.Newcomer_Share_Phase2_Nat = sum(p2_new) / max(1e-15, sum(p2_tot));
    for r = 1:N_reg
        hb = Names_Base{r};
        hf = Names_F{r};
        hm = Names_M{r};
        MigMass.Phase2_Anchored_Mass.(hf) = w_F .* MM_F.Phase2_Anchored_Mass.(hb);
        MigMass.Phase2_Anchored_Mass.(hm) = w_M .* MM_M.Phase2_Anchored_Mass.(hb);
        MigMass.Phase2_Anchored_Mass.(hb) = MigMass.Phase2_Anchored_Mass.(hf) + MigMass.Phase2_Anchored_Mass.(hm);
        MigMass.Phase2_Newcomer_Mass.(hf) = w_F .* MM_F.Phase2_Newcomer_Mass.(hb);
        MigMass.Phase2_Newcomer_Mass.(hm) = w_M .* MM_M.Phase2_Newcomer_Mass.(hb);
        MigMass.Phase2_Newcomer_Mass.(hb) = MigMass.Phase2_Newcomer_Mass.(hf) + MigMass.Phase2_Newcomer_Mass.(hm);
    end
end
if isfield(Cache, 'MigSeamPlan')
    SP = Cache.MigSeamPlan;
    MigMass.Stage1_Pupil_Shares      = normalize_stage_shares(Joint_Agg, SP.Stage1_ECE_Indices,        w_reg_agg);
    MigMass.Stage2_Primary_Shares    = normalize_stage_shares(Joint_Agg, SP.Stage2_Primary_Indices,    w_reg_agg);
    MigMass.Stage2_Adolescent_Shares = normalize_stage_shares(Joint_Agg, SP.Stage2_Adolescent_Indices, w_reg_agg);
    MigMass.Stage2_School_Shares     = normalize_stage_shares(Joint_Agg, SP.Stage2_School_Indices,     w_reg_agg);
    MigMass.Pupil_Cohort_Mass_Vec    = normalize_stage_shares(Joint_Agg, unique([SP.Stage1_ECE_Indices, SP.Stage2_School_Indices]), w_reg_agg)';
end
if isfield(MM_F, 'Seam_Flow_Matrices') && isfield(MM_M, 'Seam_Flow_Matrices')
    s_ids = fieldnames(MM_F.Seam_Flow_Matrices);
    for ks = 1:numel(s_ids)
        sid = s_ids{ks};
        if isfield(MM_M.Seam_Flow_Matrices, sid)
            SF = MM_F.Seam_Flow_Matrices.(sid);
            SM = MM_M.Seam_Flow_Matrices.(sid);
            SA = SF;
            SA.Cohort_Flow_Reg = w_F .* SF.Cohort_Flow_Reg + w_M .* SM.Cohort_Flow_Reg;
            SA.Pop_Flow_Reg    = w_F .* SF.Pop_Flow_Reg    + w_M .* SM.Pop_Flow_Reg;
            if isfield(SF, 'Cohort_Flow_FromAnchored')
                SA.Cohort_Flow_FromAnchored = w_F .* SF.Cohort_Flow_FromAnchored + w_M .* SM.Cohort_Flow_FromAnchored;
                SA.Cohort_Flow_FromNewcomer = w_F .* SF.Cohort_Flow_FromNewcomer + w_M .* SM.Cohort_Flow_FromNewcomer;
            end
            MigMass.Seam_Flow_Matrices.(sid) = SA;
        end
    end
end
MigMass.BySex = struct('F', MM_F, 'M', MM_M);
end


function jd_sex = extract_sex_jequalone(jequaloneDist, sex_tag, Names_Base, Names_Sex)
jd_sex = struct();
for r = 1:numel(Names_Base)
    hb = Names_Base{r};
    hs = Names_Sex{r};
    if isfield(jequaloneDist, hs)
        jd_sex.(hb) = jequaloneDist.(hs);
    else
        jd_sex.(hb) = jequaloneDist.(hb);
    end
end
if isfield(jequaloneDist, 'Launch_Reg_Shares_BySex') && isfield(jequaloneDist.Launch_Reg_Shares_BySex, sex_tag)
    jd_sex.Launch_Reg_Shares = jequaloneDist.Launch_Reg_Shares_BySex.(sex_tag);
elseif isfield(jequaloneDist, 'Launch_Reg_Shares')
    jd_sex.Launch_Reg_Shares = jequaloneDist.Launch_Reg_Shares;
end
if isfield(jequaloneDist, 'OE_BySex') && isfield(jequaloneDist.OE_BySex, sex_tag)
    OEs = jequaloneDist.OE_BySex.(sex_tag);
    if isfield(OEs, 'OE_Diaspora_Dist_3D'),  jd_sex.OE_Diaspora_Dist_3D  = OEs.OE_Diaspora_Dist_3D;  end
    if isfield(OEs, 'OE_Relative_Dom_Mass'), jd_sex.OE_Relative_Dom_Mass = OEs.OE_Relative_Dom_Mass; end
    if isfield(OEs, 'OE_Emig_Cohort_Share'), jd_sex.OE_Emig_Cohort_Share = OEs.OE_Emig_Cohort_Share; end
else
    if isfield(jequaloneDist, 'OE_Diaspora_Dist_3D'),  jd_sex.OE_Diaspora_Dist_3D  = jequaloneDist.OE_Diaspora_Dist_3D;  end
    if isfield(jequaloneDist, 'OE_Relative_Dom_Mass'), jd_sex.OE_Relative_Dom_Mass = jequaloneDist.OE_Relative_Dom_Mass; end
    if isfield(jequaloneDist, 'OE_Emig_Cohort_Share'), jd_sex.OE_Emig_Cohort_Share = jequaloneDist.OE_Emig_Cohort_Share; end
end
end
