function Cache = Precompute_HH_StationaryCache(Policy, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, Params, simoptions, Regions)
% Precomputes Tan-improvement sparse transition operators {GammaT_j} once per HH region
% so intergenerational fixed-point iterations skip StationaryDist_MixHorz_PType completely.
% Under Tier 2 (Wave M5, Enable_Newcomer_Whanau_Ramp), also precomputes Phase-2
% GammaT_Newcomer operators on j_p2 from Policy.MigNewcomer.Policy_Full.

N_reg = length(Regions);
Cache = struct();

mig_on = isfield(Params, 'Enable_Lifecycle_Internal_Migration') && logical(Params.Enable_Lifecycle_Internal_Migration);
newcomer_on = mig_on ...
    && isfield(Params, 'Enable_Newcomer_Whanau_Ramp') && logical(Params.Enable_Newcomer_Whanau_Ramp) ...
    && isfield(Policy, 'MigNewcomer') && isstruct(Policy.MigNewcomer) ...
    && isfield(Policy.MigNewcomer, 'Enabled') && logical(Policy.MigNewcomer.Enabled);

if newcomer_on
    j_p2_new = reshape(double(Policy.MigNewcomer.j_p2), 1, []);
elseif isfield(Params, 'j_s1_start') && isfield(Params, 'j_s2_end')
    j_p2_new = double(Params.j_s1_start) : double(Params.j_s2_end);
else
    j_p2_new = [];
end

for r_idx = 1:N_reg
    hh_type  = ['HH_', Regions{r_idx}];
    Pol_raw  = Policy.(hh_type);
    n_d_vec  = n_d.(hh_type);
    n_a_vec  = n_a.(hh_type);
    N_z      = prod(n_z.(hh_type));
    J        = N_j.(hh_type);
    N_a      = prod(n_a_vec);
    pi_z_cpu = double(gather(pi_z.(hh_type)));
    is_exp   = isfield(simoptions, 'experienceasset') && isfield(simoptions.experienceasset, hh_type) ...
        && simoptions.experienceasset.(hh_type) == 1;

    % Unpack region-specific Parameters exactly as StationaryDist_MixHorz_PType does
    Params_reg = Params;
    fnames = fieldnames(Params);
    for kf = 1:length(fnames)
        val = Params.(fnames{kf});
        if isstruct(val) && isfield(val, hh_type)
            Params_reg.(fnames{kf}) = val.(hh_type);
        end
    end

    GammaT = build_hh_gamma_t_cells( ...
        Pol_raw, n_d_vec, n_a_vec, N_z, J, is_exp, ...
        d_grid.(hh_type), a_grid.(hh_type), simoptions, hh_type, Params_reg, 1:(J - 1));

    Cache.(hh_type).GammaT   = GammaT;
    Cache.(hh_type).pi_z     = pi_z_cpu;
    Cache.(hh_type).N_a      = N_a;
    Cache.(hh_type).N_z      = N_z;
    Cache.(hh_type).n_a_vec  = n_a_vec;
    Cache.(hh_type).J        = J;
    Cache.(hh_type).mewj     = reshape(double(gather(Params_reg.mewj)), 1, J);

    if newcomer_on
        Params_new = Params_reg;
        if isfield(Policy.MigNewcomer, 'K_Whanau_Newcomer') && isfield(Policy.MigNewcomer.K_Whanau_Newcomer, hh_type)
            Params_new.K_whanau = Policy.MigNewcomer.K_Whanau_Newcomer.(hh_type);
        end
        j_p2_steps = j_p2_new(j_p2_new >= 1 & j_p2_new <= (J - 1));
        Cache.(hh_type).GammaT_Newcomer = build_hh_gamma_t_cells( ...
            Policy.MigNewcomer.Policy_Full.(hh_type), n_d_vec, n_a_vec, N_z, J, is_exp, ...
            d_grid.(hh_type), a_grid.(hh_type), simoptions, hh_type, Params_new, j_p2_steps);
    end
end

if isfield(Params, 'Pop_Weights_4') && numel(Params.Pop_Weights_4) == N_reg
    base_w = double(gather(Params.Pop_Weights_4(:)));
elseif isfield(Params, 'PTypeWeights') && numel(Params.PTypeWeights) >= N_reg
    base_w = double(gather(Params.PTypeWeights(1:N_reg)));
else
    base_w = ones(N_reg, 1);
end
base_w = base_w(:) / max(1e-15, sum(base_w(:)));
Cache.Base_HH_Shares   = base_w;
Cache.Phase2_Indices   = j_p2_new;
Cache.Mig_Enabled      = mig_on;
Cache.Newcomer_Enabled = newcomer_on;
if newcomer_on
    Cache.Newcomer_j_p2           = j_p2_new;
    Cache.Newcomer_Retention_By_J = reshape(double(Policy.MigNewcomer.Retention_By_J), 1, []);
end

if mig_on
    if isfield(Policy, 'MigSeamPlan') && isstruct(Policy.MigSeamPlan)
        SeamPlan = Policy.MigSeamPlan;
    else
        SeamPlan = Resolve_Migration_Seam_Indices(Params);
    end
    Cache.MigSeamPlan = SeamPlan;
    ref_hh   = ['HH_', Regions{1}];
    n_a_ref  = Cache.(ref_hh).n_a_vec;
    N_z_ref  = Cache.(ref_hh).N_z;
    n_act    = SeamPlan.N_Active_Internal;
    SeamOps  = cell(1, n_act);
    has_ops  = isfield(Policy, 'MigSeams') && isstruct(Policy.MigSeams);
    for k_s = 1:n_act
        S_k = SeamPlan.Active_Internal_Seams(k_s);
        if has_ops && isfield(Policy.MigSeams, S_k.Seam_ID)
            Meta_k = Policy.MigSeams.(S_k.Seam_ID);
            blocks = build_sparse_seam_blocks(Meta_k, n_a_ref, N_z_ref, N_reg, Regions);
            SeamOps{k_s} = struct( ...
                'Seam_ID', S_k.Seam_ID, ...
                'j_idx',   S_k.j_idx, ...
                'j_prev',  S_k.j_prev, ...
                'Blocks',  {blocks});
        end
    end
    Cache.MigSeamOps = SeamOps;
end
end


function GammaT = build_hh_gamma_t_cells( ...
    Pol_raw, n_d_vec, n_a_vec, N_z, J, is_exp, d_grid_hh, a_grid_hh, simoptions, hh_type, Params_reg, j_steps)
l_d    = length(n_d_vec);
N_a    = prod(n_a_vec);
Pol    = reshape(double(gather(Pol_raw)), [size(Pol_raw, 1), N_a, N_z, J]);
GammaT = cell(J - 1, 1);
if isempty(j_steps)
    return;
end
z_offset = N_a * (0:(N_z - 1)); % [1 x N_z] Tan improvement z-index offset

if is_exp
    n_a1    = n_a_vec(1:end-1);
    n_a2    = n_a_vec(end);
    N_a1    = prod(n_a1);
    d_g     = double(gather(d_grid_hh));
    a_g     = double(gather(a_grid_hh));
    a2_g    = a_g(sum(n_a1)+1:end);
    apFn    = simoptions.aprimeFn.(hh_type);
    fn_args = getAnonymousFnInputNames(apFn);
    apParamNames = fn_args(3:end); % after (ic, theta_c)
    which_d = length(n_d_vec);

    II_base = repmat((1:(N_a * N_z))', 2, 1);

    % Precompute static CPU grids once across requested cohorts (unified across GPU, CPU, and Octave)
    if which_d == 1
        d_sub = d_g(1:n_d_vec(1));
    else
        d_sub = d_g(sum(n_d_vec(1:which_d-1))+1 : sum(n_d_vec(1:which_d)));
    end
    a2_col      = a2_g(:);
    a2_vals     = repelem(a2_col, N_a1, 1);       % [N_a x 1]
    a2_griddiff = a2_col(2:end) - a2_col(1:end-1);

    for ks = 1:numel(j_steps)
        jj = j_steps(ks);
        apParamsVec = double(gather(CreateVectorFromParams(Params_reg, apParamNames, jj)));
        [apIdx, apProb] = local_cpu_expasset_policy( ...
            Pol(:,:,:,jj), apFn, which_d, N_a, n_a2, N_z, d_sub, a2_col, a2_vals, a2_griddiff, apParamsVec);

        a1p    = shiftdim(Pol(l_d+1,:,:,jj), 1) + n_a_vec(1) * (shiftdim(Pol(l_d+2,:,:,jj), 1) - 1);
        idx_lo = a1p + N_a1 * (apIdx - 1) + z_offset;
        idx_hi = idx_lo + N_a1;

        rows = [idx_lo(:); idx_hi(:)];
        vals = [apProb(:); 1.0 - apProb(:)];
        GammaT{jj} = sparse(rows, II_base, vals, N_a * N_z, N_a * N_z);
    end
else
    % 4D Compact standard endogenous state (n_a = [n_a1, n_h])
    II_base = (1:(N_a * N_z))';
    JJ_ones = ones(N_a * N_z, 1);
    for ks = 1:numel(j_steps)
        jj   = j_steps(ks);
        ap   = shiftdim(Pol(l_d+1,:,:,jj), 1) + n_a_vec(1) * (shiftdim(Pol(l_d+2,:,:,jj), 1) - 1);
        rows = ap + z_offset;
        GammaT{jj} = sparse(rows(:), II_base, JJ_ones, N_a * N_z, N_a * N_z);
    end
end
end


function [apIdx, apProb] = local_cpu_expasset_policy( ...
    Pol_jj, apFn, which_d, N_a, n_a2, N_z, d_sub, a2_col, a2_vals, a2_griddiff, apParamsVec)
% Exact 0-ULP CPU equivalent of CreateaprimePolicyExperienceAsset (l_dexp=1, l_a2=1)
ParamCell = num2cell(apParamsVec(:)');
d_vals    = reshape(d_sub(Pol_jj(which_d, :, :)), [N_a, N_z]);
ap_mat    = apFn(d_vals, a2_vals, ParamCell{:});          % [N_a x N_z] implicit expansion
ap_vec    = ap_mat(:);                                    % [N_a*N_z x 1]

[~, upIdx] = max(a2_col > ap_vec', [], 1);                % first grid node strictly > ap_vec
loIdx      = max(1, upIdx(:) - 1);

offBottom = (ap_vec <= a2_col(1));
offTop    = (ap_vec >= a2_col(end));
loIdx(offBottom) = 1;
loIdx(offTop)    = n_a2 - 1;

prob = 1.0 - (ap_vec - a2_col(loIdx)) ./ a2_griddiff(loIdx);
prob(offBottom) = 1.0;
prob(offTop)    = 0.0;

apIdx  = reshape(loIdx, [N_a, N_z]);
apProb = reshape(prob,  [N_a, N_z]);
end


function Blocks = build_sparse_seam_blocks(SeamMeta, n_a_vec, N_z, N_reg, Regions)
% Precomputes sparse [N_az x N_az] cross-region transition blocks M_{r_orig -> r_dest}
% preserving theta_c and productivity rank index i_z while mapping (a, h) -> (a_conv, h'*).
n_a1 = n_a_vec(1);
n_h  = n_a_vec(2);
if numel(n_a_vec) >= 3
    n_th = n_a_vec(3);
else
    n_th = 1;
end
N_a  = n_a1 * n_h * n_th;
N_az = N_a * N_z;

[IA, IH, ITH, IZ] = ndgrid(1:n_a1, 1:n_h, 1:n_th, 1:N_z);
col_vec     = (1:N_az)';
th_z_offset = (n_a1 * n_h) * (ITH(:) - 1) + N_a * (IZ(:) - 1);
Blocks      = cell(N_reg, N_reg);

for r_orig = 1:N_reg
    orig_hh = ['HH_', Regions{r_orig}];
    OM      = SeamMeta.Origin.(orig_hh);
    P_raw   = OM.Choice_Prob;
    H_raw   = OM.Dest_H_Idx;
    if SeamMeta.n_th_slice == 1 && n_th > 1
        P_full = repmat(P_raw, [1, 1, n_th, 1, 1]);
        H_full = repmat(H_raw, [1, 1, n_th, 1, 1]);
    else
        P_full = P_raw;
        H_full = H_raw;
    end

    orig_haz_on = isfield(SeamMeta, 'Has_Hazard_Retreat') && logical(SeamMeta.Has_Hazard_Retreat) && ...
                  isfield(OM, 'Is_Hazard_Z') && any(OM.Is_Hazard_Z) && ...
                  isfield(OM, 'Clean_Z_Map') && isfield(OM, 'Dest_Bracket_Lo_Haz');
    if orig_haz_on
        is_haz_az     = logical(OM.Is_Hazard_Z(IZ(:)));
        iz_dest_vec   = double(OM.Clean_Z_Map(IZ(:)));
        th_z_dest_off = (n_a1 * n_h) * (ITH(:) - 1) + N_a * (iz_dest_vec - 1);
    end

    for r_dest = 1:N_reg
        p_vec = reshape(P_full(:, :, :, :, r_dest), [N_az, 1]);
        if r_dest == r_orig
            Blocks{r_orig, r_dest} = sparse(col_vec, col_vec, p_vec, N_az, N_az);
            continue;
        end
        if ~any(p_vec > 0.0)
            Blocks{r_orig, r_dest} = sparse(N_az, N_az);
            continue;
        end
        hp_vec = reshape(H_full(:, :, :, :, r_dest), [N_az, 1]);
        lo_tbl = OM.Dest_Bracket_Lo{r_dest};
        wl_tbl = OM.Dest_Bracket_WLo{r_dest};
        lin_3d = IA(:) + n_a1 * (IH(:) - 1) + (n_a1 * n_h) * (hp_vec - 1);
        lo_a   = lo_tbl(lin_3d);
        w_lo   = wl_tbl(lin_3d);
        if orig_haz_on
            lo_tbl_h       = OM.Dest_Bracket_Lo_Haz{r_dest};
            wl_tbl_h       = OM.Dest_Bracket_WLo_Haz{r_dest};
            lin_3d_h       = lin_3d(is_haz_az);
            lo_a(is_haz_az) = lo_tbl_h(lin_3d_h);
            w_lo(is_haz_az) = wl_tbl_h(lin_3d_h);
            hp_off         = n_a1 * (hp_vec - 1) + th_z_dest_off;
        else
            hp_off         = n_a1 * (hp_vec - 1) + th_z_offset;
        end
        hi_a   = min(n_a1, lo_a + 1);
        rows   = [lo_a + hp_off; hi_a + hp_off];
        cols   = [col_vec; col_vec];
        vals   = [p_vec .* w_lo; p_vec .* (1.0 - w_lo)];
        nz     = (vals > 0.0);
        Blocks{r_orig, r_dest} = sparse(rows(nz), cols(nz), vals(nz), N_az, N_az);
    end
end
end
