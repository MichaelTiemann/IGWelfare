function [StationaryDist, MigMass] = PushForward_HH_Dist(StationaryDist, jequaloneDist, Cache, Regions, Launch_Reg_Shares)
% Pushes jequaloneDist forward across all J ages using cached Tan operators.
% When Cache.Mig_Enabled == false, executes the exact region-isolated baseline loop (0-ULP).
% When Cache.Mig_Enabled == true, advances age jj as the outer loop, applies sparse cross-region
% seam operators, and normalizes StationaryDist.(HH_r) = M_r / W_r^HH for exact PType compatibility.
% Under Tier 2 (Wave M5, Cache.Newcomer_Enabled == true), routes stayers into the Anchored Phase-2
% channel and cross-region movers at PreParenting / intra-Phase-2 seams into the Newcomer Phase-2
% channel, re-merging cleanly upon entering Phase 3 with zero non-PType struct pollution.

N_reg  = length(Regions);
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
            dist_cur = dist_post;
            Seam_Flows.(Op.Seam_ID) = struct( ...
                'j_idx',           Op.j_idx, ...
                'Cohort_Flow_Reg', F_cohort, ...
                'Pop_Flow_Reg',    mewj_ref(jj + 1) .* F_cohort, ...
                'Pre_Cohort_Dist', {dist_pre});
        else
            dist_cur = dist_pre;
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

            dist_anc = dist_post_anc;
            dist_new = dist_post_new;
            Seam_Flows.(Op.Seam_ID) = struct( ...
                'j_idx',                    Op.j_idx, ...
                'Cohort_Flow_Reg',          F_cohort, ...
                'Cohort_Flow_FromAnchored', F_cohort_anc, ...
                'Cohort_Flow_FromNewcomer', F_cohort_new, ...
                'Pop_Flow_Reg',             mewj_ref(jj + 1) .* F_cohort, ...
                'Pre_Cohort_Dist',          {dist_pre_tot}, ...
                'Pre_Anchored_Cohort_Dist', {dist_pre_anc}, ...
                'Pre_Newcomer_Cohort_Dist', {dist_pre_new});
        else
            dist_anc = dist_pre_anc;
            dist_new = dist_pre_new;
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
