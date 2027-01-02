function Cache = Precompute_HH_StationaryCache(Policy, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, Params, simoptions, Regions)
% Precomputes Tan-improvement sparse transition operators {GammaT_j} once per HH region
% so intergenerational fixed-point iterations skip StationaryDist_MixHorz_PType completely.
% Under Tier 2 (Wave M5, Enable_Newcomer_Whanau_Ramp), also precomputes Phase-2
% GammaT_Newcomer operators on j_p2 from Policy.MigNewcomer.Policy_Full.

N_reg = length(Regions);
Cache = struct();

gender_on = (isstruct(Policy) && isfield(Policy, 'GenderPType') && isstruct(Policy.GenderPType) && ...
             isfield(Policy.GenderPType, 'Enabled') && logical(Policy.GenderPType.Enabled)) || ...
            (isfield(Params, 'Enable_Gender_PType') && logical(Params.Enable_Gender_PType) && ...
             isfield(Policy, ['HH_', Regions{1}, '_F']));
if gender_on
    Cache = build_gender_stationary_cache( ...
        Policy, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, Params, simoptions, Regions);
    return;
end
Cache.Gender_Enabled = false;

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
    SeamPlan.Launch_Mass_Flow_Enabled    = mig_on && (~isfield(Params, 'Enable_Launch_Domestic_Mass_Flow') || logical(Params.Enable_Launch_Domestic_Mass_Flow));
    SeamPlan.OE_Return_Migration_Enabled = mig_on && isfield(Params, 'Enable_OE_Return_Migration') && logical(Params.Enable_OE_Return_Migration);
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

    oe_on = SeamPlan.Launch_Mass_Flow_Enabled && SeamPlan.OE_Return_Migration_Enabled;
    Cache.OE_Return_Enabled = oe_on;
    if oe_on
        Cache.OE_Diaspora = build_oe_diaspora_cache( ...
            Policy, a_grid, pi_z, Params, Regions, SeamPlan, newcomer_on, j_p2_new, base_w);
    end
else
    Cache.OE_Return_Enabled = false;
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


function OECache = build_oe_diaspora_cache(Policy, a_grid, pi_z, Params, Regions, SeamPlan, newcomer_on, j_p2_new, base_w)
N_reg   = numel(Regions);
ref_hh  = ['HH_', Regions{1}];
a_all   = double(gather(a_grid.(ref_hh)));
n_a_vec = size(Policy.(ref_hh));
if numel(n_a_vec) == 4
    % Guard unused reshaped branch; extract true dimensions from MigSeams or Policy
    n_a1 = size(Policy.(ref_hh), 2);
end
if isfield(Policy, 'MigSeams') && isstruct(Policy.MigSeams) && ~isempty(fieldnames(Policy.MigSeams))
    ms_f = fieldnames(Policy.MigSeams);
    M0   = Policy.MigSeams.(ms_f{1});
    n_a1 = M0.n_a1;
    n_h  = M0.n_h;
    N_z  = M0.N_z;
else
    n_a1 = size(Policy.(ref_hh), 2);
    n_h  = size(Policy.(ref_hh), 3);
    N_z  = size(Policy.(ref_hh), 5);
end
n_th  = numel(a_all) - n_a1 - n_h;
N_a   = n_a1 * n_h * n_th;
N_ah  = n_a1 * n_h;
N_ahz = N_ah * N_z;

a_vec  = reshape(a_all(1:n_a1), [n_a1, 1]);
h_vec  = reshape(a_all((n_a1 + 1):(n_a1 + n_h)), [n_h, 1]);
a_min  = a_vec(1);
a_max  = a_vec(end);
da_vec = a_vec(2:end) - a_vec(1:(end - 1));

pi_raw = double(gather(pi_z.(ref_hh)));
z_abs  = ones(N_z, 1);
clean_z_map = (1:N_z)';
is_clean_z  = true(N_z, 1);
if isfield(Policy, 'MigSeams') && isstruct(Policy.MigSeams) && ~isempty(fieldnames(Policy.MigSeams))
    ms_f = fieldnames(Policy.MigSeams);
    OM0  = Policy.MigSeams.(ms_f{1}).Origin.(ref_hh);
    if isfield(OM0, 'Is_Hazard_Z') && numel(OM0.Is_Hazard_Z) == N_z && any(OM0.Is_Hazard_Z)
        is_clean_z  = ~logical(OM0.Is_Hazard_Z(:));
        clean_z_map = double(OM0.Clean_Z_Map(:));
    end
end
pi_clean = zeros(N_z, N_z);
for iz_r = 1:N_z
    src_r = clean_z_map(iz_r);
    for iz_c = 1:N_z
        dst_c = clean_z_map(iz_c);
        pi_clean(iz_r, dst_c) = pi_clean(iz_r, dst_c) + pi_raw(src_r, iz_c);
    end
    rs = sum(pi_clean(iz_r, :));
    if rs > 1e-15
        pi_clean(iz_r, :) = pi_clean(iz_r, :) / rs;
    else
        pi_clean(iz_r, src_r) = 1.0;
    end
end

if isstruct(Params.r) && isfield(Params.r, ref_hh)
    r_val = double(Params.r.(ref_hh));
else
    r_val = double(Params.r);
end
dt_val   = double(Params.dt);
w_ext    = double(Params.w_External);
Q_ext    = double(Params.Q_External);
sav_oe   = double(Params.OE_Savings_Rate_External);
rent_oe  = double(Params.OE_Rent_Cost_Rate_External);
p_up_5yr = min(1.0, max(0.0, double(Params.OE_Skill_Upgrade_Prob_5Yr)));
p_up     = 1.0 - ((1.0 - p_up_5yr) ^ (dt_val / 5));

% Build sparse [N_ahz x N_ahz] overseas asset-savings + career skill-upgrade Markov operator
[IA3, IH3, IZ3] = ndgrid(1:n_a1, 1:n_h, 1:N_z);
a_cur    = a_vec(IA3(:));
h_cur    = h_vec(IH3(:));
z_cur    = z_abs(IZ3(:));
net_flow = max(0.0, sav_oe .* w_ext .* h_cur .* z_cur - rent_oe * Q_ext);
a_next   = min(a_max, max(a_min, (1.0 + r_val) .* a_cur + dt_val .* net_flow));

[~, up_ix] = max(a_vec > a_next', [], 1);
lo_ix      = max(1, up_ix(:) - 1);
off_bot    = (a_next <= a_min);
off_top    = (a_next >= a_max);
lo_ix(off_bot) = 1;
lo_ix(off_top) = max(1, n_a1 - 1);
if n_a1 > 1
    w_lo_a = 1.0 - (a_next - a_vec(lo_ix)) ./ da_vec(lo_ix);
    w_lo_a(off_bot) = 1.0;
    w_lo_a(off_top) = 0.0;
    hi_ix = lo_ix + 1;
else
    w_lo_a = ones(N_ahz, 1);
    hi_ix  = lo_ix;
end

ih_stay = IH3(:);
ih_up   = min(n_h, ih_stay + 1);
iz_dest = clean_z_map(IZ3(:));
z_off3  = N_ah * (iz_dest - 1);
col3    = (1:N_ahz)';

r_ll = lo_ix + n_a1 * (ih_stay - 1) + z_off3;
r_hl = hi_ix + n_a1 * (ih_stay - 1) + z_off3;
r_lu = lo_ix + n_a1 * (ih_up   - 1) + z_off3;
r_hu = hi_ix + n_a1 * (ih_up   - 1) + z_off3;

v_ll = (1.0 - p_up) .* w_lo_a;
v_hl = (1.0 - p_up) .* (1.0 - w_lo_a);
v_lu = p_up .* w_lo_a;
v_hu = p_up .* (1.0 - w_lo_a);

rows_oe = [r_ll; r_hl; r_lu; r_hu];
cols_oe = [col3; col3; col3; col3];
vals_oe = [v_ll; v_hl; v_lu; v_hu];
nz_oe   = (vals_oe > 0.0);
GammaT_OE = sparse(rows_oe(nz_oe), cols_oe(nz_oe), vals_oe(nz_oe), N_ahz, N_ahz);

% Default Launch relative diaspora mass fallback from u_target_4x5 when PushForward_HH_Dist runs standalone
rel_mass_fb = 0.0;
if isfield(Params, 'u_target_4x5') && size(Params.u_target_4x5, 1) == N_reg && size(Params.u_target_4x5, 2) == (N_reg + 1)
    u_fb   = double(Params.u_target_4x5);
    exp_fb = exp(u_fb - max(u_fb, [], 2));
    pi_fb  = exp_fb ./ max(1e-15, sum(exp_fb, 2));
    e_fb   = sum(base_w(:) .* pi_fb(:, N_reg + 1));
    rel_mass_fb = e_fb / max(1e-15, 1.0 - e_fb);
end
h_fb_w = h_vec / max(1e-12, sum(h_vec));

% Precompute endogenous boomerang return operators at PreParenting and Midlife (zero extra VFI solves)
tau_tx   = double(Params.Mig_Housing_Tx_Cost_Rate);
kap_oe   = double(Params.OE_Return_Pecuniary_Cost);
gam_home = double(Params.OE_Return_Home_Attachment);
eta_ece  = double(Params.OE_Return_ECE_School_Elasticity);
sig_oe   = double(Params.OE_Return_Logit_Dispersion);

Q_vec      = zeros(N_reg, 1);
Q_base_vec = zeros(N_reg, 1);
w_vec      = zeros(N_reg, 1);
w_base_vec = zeros(N_reg, 1);
K_wh_vec   = zeros(N_reg, 1);
g1_vec     = zeros(N_reg, 1);
g2_vec     = zeros(N_reg, 1);
g1_base    = 0.0;
g2_base    = 0.0;
if isfield(Params, 'G_ece1_sched') && ~isempty(Params.G_ece1_sched)
    g1_base = double(Params.G_ece1_sched(1));
end
if isfield(Params, 'G_ece2_sched') && ~isempty(Params.G_ece2_sched)
    g2_base = double(Params.G_ece2_sched(1));
end

for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    Q_vec(r) = double(Params.Q_reg.(ht));
    if isfield(Params, 'Q_reg_base') && isfield(Params.Q_reg_base, ht)
        Q_base_vec(r) = double(Params.Q_reg_base.(ht));
    else
        Q_base_vec(r) = Q_vec(r);
    end
    w_vec(r) = mean(double(gather(Params.w_reg.(ht)(:))));
    if isfield(Params, 'w_reg_base') && isfield(Params.w_reg_base, ht)
        w_base_vec(r) = mean(double(gather(Params.w_reg_base.(ht)(:))));
    else
        w_base_vec(r) = w_vec(r);
    end
    if isfield(Params, 'K_whanau') && isstruct(Params.K_whanau) && isfield(Params.K_whanau, ht)
        K_wh_vec(r) = mean(double(gather(Params.K_whanau.(ht)(:))));
    elseif isfield(Params, 'K_whanau_base_vec') && numel(Params.K_whanau_base_vec) >= r
        K_wh_vec(r) = double(Params.K_whanau_base_vec(r));
    end
    if isfield(Params, 'G_ece_stage1')
        if isstruct(Params.G_ece_stage1) && isfield(Params.G_ece_stage1, ht)
            g1_vec(r) = double(Params.G_ece_stage1.(ht));
        else
            g1_vec(r) = double(Params.G_ece_stage1);
        end
    else
        g1_vec(r) = g1_base;
    end
    if isfield(Params, 'G_ece_stage2')
        if isstruct(Params.G_ece_stage2) && isfield(Params.G_ece_stage2, ht)
            g2_vec(r) = double(Params.G_ece_stage2.(ht));
        else
            g2_vec(r) = double(Params.G_ece_stage2);
        end
    else
        g2_vec(r) = g2_base;
    end
end

h_mean     = sum(h_vec) / max(1, n_h);
K_wh_mean  = sum(K_wh_vec) / max(1, N_reg);
ith_by_ih  = min(max(1, n_th), max(1, (1:n_h)' + 1));
ReturnOps  = struct();

for ks = 1:SeamPlan.N_Active_Internal
    S_k = SeamPlan.Active_Internal_Seams(ks);
    sid = S_k.Seam_ID;
    if strcmp(sid, 'PreParenting')
        p0_s = double(Params.OE_Return_Base_Hazard_PreParenting);
    elseif strcmp(sid, 'Midlife')
        p0_s = double(Params.OE_Return_Base_Hazard_Midlife);
    else
        continue;
    end

    if ~(isfield(Policy, 'MigSeams') && isfield(Policy.MigSeams, sid))
        continue;
    end
    Meta_s = Policy.MigSeams.(sid);

    % Extract solved destination continuation surfaces at seam age j_idx (Newcomer surface when Tier 2 active)
    V_surf_4d = zeros(n_a1, n_h, N_z, N_reg);
    rel_p2_ix = find(j_p2_new == S_k.j_idx, 1);
    use_new_v = newcomer_on && ~isempty(rel_p2_ix) && isfield(Policy, 'MigNewcomer') && ...
                isfield(Policy.MigNewcomer, 'V_Phase2');

    for r = 1:N_reg
        ht = ['HH_', Regions{r}];
        if use_new_v && isfield(Policy.MigNewcomer.V_Phase2, ht)
            V_raw = double(gather(Policy.MigNewcomer.V_Phase2.(ht)(:, :, :, :, rel_p2_ix)));
            n_ths = size(V_raw, 3);
        else
            V_raw = double(gather(Meta_s.Origin.(ht).V_Stay_Origin));
            n_ths = size(V_raw, 3);
        end
        for ih = 1:n_h
            th_ix = min(n_ths, ith_by_ih(ih));
            for iz = 1:N_z
                iz_cl = clean_z_map(iz);
                V_surf_4d(:, ih, iz, r) = reshape(V_raw(:, ih, th_ix, iz_cl), [n_a1, 1]);
            end
        end
    end

    P_dom_4d   = zeros(n_a1, n_h, N_z, N_reg);
    P_stay_3d  = ones(n_a1, n_h, N_z);
    Ret_Blocks = cell(1, N_reg);
    lo_ret_3d  = ones(n_a1, n_h, N_reg);
    wl_ret_3d  = ones(n_a1, n_h, N_reg);
    pec_unit   = zeros(n_a1, n_h, N_reg);

    for r = 1:N_reg
        pec_unit(:, :, r) = repmat(reshape(kap_oe + (tau_tx * Q_vec(r)) .* h_vec, [1, n_h]), [n_a1, 1]);
    end

    if p0_s > 0.0
        clean_mask_4d = repmat(reshape(is_clean_z, [1, 1, N_z, 1]), [n_a1, n_h, 1, N_reg]);
        fin_v         = isfinite(V_surf_4d) & clean_mask_4d;
        if any(fin_v(:))
            v_vals = V_surf_4d(fin_v);
            v_anch = sum(v_vals) / max(1, numel(v_vals));
            v_std  = max(1e-12, std(v_vals));
        else
            v_anch = 0.0;
            v_std  = 1.0;
        end
        u0_base = log(max(1e-15, p0_s) / max(1e-15, (1.0 - p0_s) * N_reg));
        U_dom   = -inf(n_a1, n_h, N_z, N_reg);

        for r = 1:N_reg
            q_cool_pull = (Q_base_vec(r) - Q_vec(r)) / max(1e-12, Q_ext);
            w_gain_pull = (w_vec(r) - w_base_vec(r)) / max(1e-12, w_ext);
            ece_denom   = max(1.0, Q_vec(r) / max(1e-12, Q_ext));
            ece_gain    = ((g1_vec(r) - g1_base) + (g2_vec(r) - g2_base)) / ece_denom;
            home_pull   = gam_home * (K_wh_vec(r) - K_wh_mean);

            for ih = 1:n_h
                hv    = h_vec(ih);
                a_ret = a_vec - kap_oe - (tau_tx * Q_vec(r) * hv);
                feas  = (a_ret >= a_min);
                if ~any(feas)
                    continue;
                end
                a_cl  = min(a_max, max(a_min, a_ret));
                [~, up_r] = max(a_vec > a_cl', [], 1);
                lo_r      = max(1, up_r(:) - 1);
                bot_r     = (a_cl <= a_min);
                top_r     = (a_cl >= a_max);
                lo_r(bot_r) = 1;
                lo_r(top_r) = max(1, n_a1 - 1);
                if n_a1 > 1
                    w_lo_r = 1.0 - (a_cl - a_vec(lo_r)) ./ da_vec(lo_r);
                    w_lo_r(bot_r) = 1.0;
                    w_lo_r(top_r) = 0.0;
                    hi_r = lo_r + 1;
                else
                    w_lo_r = ones(n_a1, 1);
                    hi_r   = lo_r;
                end
                lo_ret_3d(:, ih, r) = lo_r;
                wl_ret_3d(:, ih, r) = w_lo_r;

                dep_ratio = min(1.0, max(0.0, a_ret ./ max(1e-12, Q_vec(r) * hv)));
                skill_rel = hv / max(1e-12, h_mean);

                for iz = 1:N_z
                    v_col = V_surf_4d(:, ih, iz, r);
                    v_lo  = v_col(lo_r);
                    v_hi  = v_col(hi_r);
                    v_int = w_lo_r .* v_lo + (1.0 - w_lo_r) .* v_hi;
                    v_int(w_lo_r == 1.0) = v_lo(w_lo_r == 1.0);
                    v_int(w_lo_r == 0.0) = v_hi(w_lo_r == 0.0);

                    v_z   = (v_int - v_anch) ./ v_std;
                    u_col = u0_base + (v_z + home_pull + skill_rel * (w_gain_pull + eta_ece * ece_gain) + ...
                            (1.0 + dep_ratio) .* q_cool_pull) ./ max(1e-12, sig_oe);
                    u_col(~feas) = -inf;
                    U_dom(:, ih, iz, r) = u_col;
                end
            end
        end

        U_all     = cat(4, U_dom, zeros(n_a1, n_h, N_z, 1));
        u_max     = max(U_all, [], 4);
        exp_u     = exp(U_all - u_max);
        P_all     = exp_u ./ max(1e-15, sum(exp_u, 4));
        P_dom_4d  = P_all(:, :, :, 1:N_reg);
        P_stay_3d = P_all(:, :, :, N_reg + 1);
    end

    Stay_Block = sparse(col3, col3, reshape(P_stay_3d, [N_ahz, 1]), N_ahz, N_ahz);
    th_ret_vec = ith_by_ih(IH3(:));
    iz_cl_vec  = clean_z_map(IZ3(:));
    thz_off_4d = (n_a1 * n_h) * (th_ret_vec - 1) + N_a * (iz_cl_vec - 1);

    for r = 1:N_reg
        p_r_vec = reshape(P_dom_4d(:, :, :, r), [N_ahz, 1]);
        if ~any(p_r_vec > 0.0)
            Ret_Blocks{r} = sparse(N_a * N_z, N_ahz);
            continue;
        end
        lin_ah = IA3(:) + n_a1 * (IH3(:) - 1);
        lo_tbl = reshape(lo_ret_3d(:, :, r), [N_ah, 1]);
        wl_tbl = reshape(wl_ret_3d(:, :, r), [N_ah, 1]);
        lo_a_r = lo_tbl(lin_ah);
        w_lo_r = wl_tbl(lin_ah);
        hi_a_r = min(n_a1, lo_a_r + 1);
        h_off4 = n_a1 * (IH3(:) - 1) + thz_off_4d;

        rows_r = [lo_a_r + h_off4; hi_a_r + h_off4];
        cols_r = [col3; col3];
        vals_r = [p_r_vec .* w_lo_r; p_r_vec .* (1.0 - w_lo_r)];
        nz_r   = (vals_r > 0.0);
        Ret_Blocks{r} = sparse(rows_r(nz_r), cols_r(nz_r), vals_r(nz_r), N_a * N_z, N_ahz);
    end

    ReturnOps.(sid) = struct( ...
        'Seam_ID',             sid, ...
        'j_idx',               S_k.j_idx, ...
        'Base_Hazard',         p0_s, ...
        'Choice_Prob_Dom',     P_dom_4d, ...
        'Stay_Abroad_Prob',    P_stay_3d, ...
        'Stay_Block',          Stay_Block, ...
        'Return_Blocks',       {Ret_Blocks}, ...
        'Pecuniary_Cost_Unit', pec_unit);
end

OECache = struct( ...
    'n_a1',                 n_a1, ...
    'n_h',                  n_h, ...
    'n_th',                 n_th, ...
    'N_z',                  N_z, ...
    'N_ah',                 N_ah, ...
    'N_ahz',                N_ahz, ...
    'a_vec',                a_vec, ...
    'h_vec',                h_vec, ...
    'Clean_Z_Map',          clean_z_map, ...
    'GammaT_OE',            GammaT_OE, ...
    'pi_z_OE',              pi_clean, ...
    'Default_Rel_Dom_Mass', rel_mass_fb, ...
    'Fallback_Skill_W',     h_fb_w, ...
    'ReturnOps',            ReturnOps);
end


function Cache = build_gender_stationary_cache( ...
    Policy, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, Params, simoptions, Regions)
N_reg = numel(Regions);
Names_Base = cell(1, N_reg);
Names_F    = cell(1, N_reg);
Names_M    = cell(1, N_reg);
for r = 1:N_reg
    Names_Base{r} = ['HH_', Regions{r}];
    Names_F{r}    = ['HH_', Regions{r}, '_F'];
    Names_M{r}    = ['HH_', Regions{r}, '_M'];
end

if isfield(Policy, 'GenderPType') && isfield(Policy.GenderPType, 'Pop_Share_F')
    w_F = double(Policy.GenderPType.Pop_Share_F);
    w_M = double(Policy.GenderPType.Pop_Share_M);
else
    w_F = double(Params.Gender_Pop_Share_F);
    w_M = double(Params.Gender_Pop_Share_M);
end

[Pol_F, nd_F, na_F, nz_F, Nj_F, dg_F, ag_F, piz_F, sim_F, P_F] = ...
    project_sex_cache_inputs('F', Names_Base, Names_F, Policy, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, simoptions, Params);
[Pol_M, nd_M, na_M, nz_M, Nj_M, dg_M, ag_M, piz_M, sim_M, P_M] = ...
    project_sex_cache_inputs('M', Names_Base, Names_M, Policy, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, simoptions, Params);

Cache_F = Precompute_HH_StationaryCache(Pol_F, nd_F, na_F, nz_F, Nj_F, dg_F, ag_F, piz_F, P_F, sim_F, Regions);
Cache_M = Precompute_HH_StationaryCache(Pol_M, nd_M, na_M, nz_M, Nj_M, dg_M, ag_M, piz_M, P_M, sim_M, Regions);

Cache = struct();
Cache.Gender_Enabled = true;
Cache.Pop_Share_F    = w_F;
Cache.Pop_Share_M    = w_M;
Cache.Names_HH_Base  = Names_Base;
Cache.Names_HH_F     = Names_F;
Cache.Names_HH_M     = Names_M;
Cache.BySex          = struct('F', Cache_F, 'M', Cache_M);
Cache.Base_HH_Shares   = Cache_F.Base_HH_Shares;
Cache.Phase2_Indices   = Cache_F.Phase2_Indices;
Cache.Mig_Enabled      = Cache_F.Mig_Enabled;
Cache.Newcomer_Enabled = Cache_F.Newcomer_Enabled;
Cache.OE_Return_Enabled = Cache_F.OE_Return_Enabled;
if isfield(Cache_F, 'MigSeamPlan')
    Cache.MigSeamPlan = Cache_F.MigSeamPlan;
end
if Cache.Newcomer_Enabled
    Cache.Newcomer_j_p2           = Cache_F.Newcomer_j_p2;
    Cache.Newcomer_Retention_By_J = Cache_F.Newcomer_Retention_By_J;
end
for r = 1:N_reg
    hb = Names_Base{r};
    Cache.(Names_F{r}) = Cache_F.(hb);
    Cache.(Names_M{r}) = Cache_M.(hb);
end
end


function [Pol_s, nd_s, na_s, nz_s, Nj_s, dg_s, ag_s, piz_s, sim_s, P_s] = ...
    project_sex_cache_inputs(sex_tag, Names_Base, Names_Sex, Policy, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, simoptions, Params)
N_reg = numel(Names_Base);
Pol_s = struct();
for r = 1:N_reg
    Pol_s.(Names_Base{r}) = Policy.(Names_Sex{r});
end
if isfield(Policy, 'MigSeamPlan')
    Pol_s.MigSeamPlan = Policy.MigSeamPlan;
end
if isfield(Policy, 'MigSeams_BySex') && isfield(Policy.MigSeams_BySex, sex_tag)
    Pol_s.MigSeams = Policy.MigSeams_BySex.(sex_tag);
elseif isfield(Policy, 'MigSeams')
    Pol_s.MigSeams = Policy.MigSeams;
end
if isfield(Policy, 'MigNewcomer') && isstruct(Policy.MigNewcomer)
    MN = Policy.MigNewcomer;
    for fn_c = {'K_Whanau_Anchored', 'K_Whanau_Newcomer', 'V_Phase2', 'Policy_Full'}
        fn = fn_c{1};
        if isfield(MN, fn) && isstruct(MN.(fn))
            MN.(fn) = map_sex_fields_to_base(MN.(fn), Names_Base, Names_Sex);
        end
    end
    Pol_s.MigNewcomer = MN;
end

nd_s  = map_sex_fields_to_base(n_d,    Names_Base, Names_Sex);
na_s  = map_sex_fields_to_base(n_a,    Names_Base, Names_Sex);
nz_s  = map_sex_fields_to_base(n_z,    Names_Base, Names_Sex);
Nj_s  = map_sex_fields_to_base(N_j,    Names_Base, Names_Sex);
dg_s  = map_sex_fields_to_base(d_grid, Names_Base, Names_Sex);
ag_s  = map_sex_fields_to_base(a_grid, Names_Base, Names_Sex);
piz_s = map_sex_fields_to_base(pi_z,   Names_Base, Names_Sex);

sim_s = simoptions;
if isstruct(sim_s)
    sf = fieldnames(sim_s);
    for k = 1:numel(sf)
        if isstruct(sim_s.(sf{k}))
            sim_s.(sf{k}) = map_sex_fields_to_base(sim_s.(sf{k}), Names_Base, Names_Sex);
        end
    end
end

P_s = Params;
P_s.Enable_Gender_PType = false;
pf = fieldnames(P_s);
for k = 1:numel(pf)
    fn = pf{k};
    if isstruct(P_s.(fn))
        P_s.(fn) = map_sex_fields_to_base(P_s.(fn), Names_Base, Names_Sex);
    end
end

% Sex-specific survival & cohort age weights mewj (0-ULP match to Params.mewj when sj_sex == sj)
J = Nj_s.(Names_Base{1});
sj_fld = ['sj_', sex_tag];
if isfield(P_s, sj_fld) && numel(P_s.(sj_fld)) == J
    sj_sex = reshape(double(gather(P_s.(sj_fld))), [1, J]);
    P_s.sj = sj_sex;
    if isfield(Params, 'sj') && isnumeric(Params.sj) && numel(Params.sj) == J && ...
       max(abs(sj_sex - reshape(double(gather(Params.sj)), [1, J]))) <= 1e-15 && ...
       isfield(Params, 'mewj') && numel(Params.mewj) == J
        P_s.mewj = reshape(double(gather(Params.mewj)), [1, J]);
    elseif isfield(P_s, 'fj') && isfield(P_s, 'mig_rate_j') && numel(P_s.fj) == J && numel(P_s.mig_rate_j) == J
        T_demo       = diag(sj_sex(1:end-1), -1);
        T_demo(1, :) = reshape(double(gather(P_s.fj)), [1, J]) ./ 2;
        N_pop        = ones(J, 1) ./ J;
        mig_col      = reshape(double(gather(P_s.mig_rate_j)), [J, 1]);
        for it_d = 1:(2 * J)
            N_pop = max(0, T_demo * N_pop + mig_col .* N_pop);
            N_pop = N_pop ./ max(1e-15, sum(N_pop));
        end
        P_s.mewj = N_pop';
    end
end

% Sex-specific effective regional wage trajectory w_reg * eta_age_{F,M}
eta_fld = ['eta_age_', sex_tag];
if isfield(P_s, 'w_reg') && isstruct(P_s.w_reg) && isfield(P_s, eta_fld) && numel(P_s.(eta_fld)) == J
    eta_sex = reshape(double(gather(P_s.(eta_fld))), [1, J]);
    for r = 1:N_reg
        hb = Names_Base{r};
        if ~(isstruct(Params.w_reg) && isfield(Params.w_reg, Names_Sex{r})) && isfield(P_s.w_reg, hb)
            wb = double(gather(P_s.w_reg.(hb)));
            if isscalar(wb)
                P_s.w_reg.(hb) = wb .* eta_sex;
            end
        end
    end
end
end


function S_out = map_sex_fields_to_base(S_in, Names_Base, Names_Sex)
S_out = S_in;
if ~isstruct(S_in)
    return;
end
for r = 1:numel(Names_Base)
    if isfield(S_in, Names_Sex{r})
        S_out.(Names_Base{r}) = S_in.(Names_Sex{r});
    end
end
end
