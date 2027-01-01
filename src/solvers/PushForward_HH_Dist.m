function [StationaryDist, MigMass] = PushForward_HH_Dist(StationaryDist, jequaloneDist, Cache, Regions, Launch_Reg_Shares)
% Pushes jequaloneDist forward across all J ages using cached Tan operators.
% When Cache.Mig_Enabled == false, executes the exact region-isolated baseline loop (0-ULP).
% When Cache.Mig_Enabled == true, advances age jj as the outer loop, applies sparse cross-region
% seam operators, and normalizes StationaryDist.(HH_r) = M_r / W_r^HH for exact PType compatibility.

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
        MigMass = struct( ...
            'Mig_Enabled',              false, ...
            'Launch_Reg_Shares',        bw, ...
            'HH_Pop_Shares',            bw, ...
            'Age_Reg_Shares',           repmat(bw, [1, C1.J]), ...
            'Joint_Age_Reg_Mass',       bw * C1.mewj, ...
            'Stage1_Pupil_Shares',      bw, ...
            'Stage2_Primary_Shares',    bw, ...
            'Stage2_Adolescent_Shares', bw, ...
            'Stage2_School_Shares',     bw, ...
            'Pupil_Cohort_Mass_Vec',    bw', ...
            'Seam_Flow_Matrices',       struct());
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

C_ref    = Cache.(['HH_', Regions{1}]);
J        = C_ref.J;
mewj_ref = C_ref.mewj;
SeamPlan = Cache.MigSeamPlan;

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

Seam_Flows = struct();
has_ops    = isfield(Cache, 'MigSeamOps') && ~isempty(Cache.MigSeamOps);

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

Age_Reg_Shares     = zeros(N_reg, J);
Joint_Age_Reg_Mass = zeros(N_reg, J);
HH_Pop_Shares      = zeros(N_reg, 1);

for r_idx = 1:N_reg
    hh_type = ['HH_', Regions{r_idx}];
    C       = Cache.(hh_type);
    Age_Reg_Shares(r_idx, :)     = sum(JointKron{r_idx}, 1);
    M_rj                         = JointKron{r_idx} .* C.mewj;
    Joint_Age_Reg_Mass(r_idx, :) = sum(M_rj, 1);
    w_tot                        = sum(Joint_Age_Reg_Mass(r_idx, :));
    HH_Pop_Shares(r_idx)         = w_tot;
    if w_tot > 1e-15
        Dist_norm = M_rj ./ w_tot;
    else
        d1_fb     = reshape(double(gather(jequaloneDist.(hh_type))), [C.N_a * C.N_z, 1]);
        d1_fb     = d1_fb / max(1e-15, sum(d1_fb));
        Dist_norm = d1_fb * (C.mewj / max(1e-15, sum(C.mewj)));
    end
    StationaryDist.(hh_type) = reshape(Dist_norm, [C.n_a_vec, C.N_z, C.J]);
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
    'Mig_Enabled',              true, ...
    'Launch_Reg_Shares',        w_j1, ...
    'HH_Pop_Shares',            HH_Pop_Shares, ...
    'Age_Reg_Shares',           Age_Reg_Shares, ...
    'Joint_Age_Reg_Mass',       Joint_Age_Reg_Mass, ...
    'Stage1_Pupil_Shares',      s1_sh, ...
    'Stage2_Primary_Shares',    s2p_sh, ...
    'Stage2_Adolescent_Shares', s2a_sh, ...
    'Stage2_School_Shares',     s2_sh, ...
    'Pupil_Cohort_Mass_Vec',    pup_sh', ...
    'Seam_Flow_Matrices',       Seam_Flows);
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
