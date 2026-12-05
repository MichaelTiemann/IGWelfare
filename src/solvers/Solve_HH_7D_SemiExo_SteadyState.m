function Out7D = Solve_HH_7D_SemiExo_SteadyState(Params, Grids5D, reg, jDist5D_anchor, Opts)
%% SOLVE_HH_7D_SEMIEXO_STEADYSTATE (BATCHED 4-PHASE GPU & OCTAVE-POOL ACCELERATED)
% Replaces 54 single-period VFI calls with 4 batched lifecycle phase calls (P4, P3, P2, P1)
% using native UFHorz/VFIToolkit n_semiz = [2, 2] ('Loop_z_parallel_semiz' on 31.5 GB VRAM GPUs).

if nargin < 5, Opts = struct(); end
semiz_mode = 1;
if isfield(Opts, 'SemizMode'), semiz_mode = Opts.SemizMode; end
max_ig_it  = 30;
if isfield(Opts, 'MaxIGIter'), max_ig_it = Opts.MaxIGIter; end
use_dc = 0;
if isfield(Opts, 'DivideAndConquer'), use_dc = double(logical(Opts.DivideAndConquer)); end

hh_type  = ['HH_', reg];
n_d_5d   = Grids5D.n_d.(hh_type);           % [4, 3, 7]
n_a_vec  = Grids5D.n_a.(hh_type);           % [61, 7, 9]
n_z_vec  = Grids5D.n_z.(hh_type);           % 7
J        = Grids5D.N_j.(hh_type);
d_g_5d   = double(gather(Grids5D.d_grid.(hh_type)));
a_g_vec  = double(gather(Grids5D.a_grid.(hh_type)));
z_g_vec  = double(gather(Grids5D.z_grid.(hh_type)));
pi_z_mat = double(gather(Grids5D.pi_z.(hh_type)));

n_a1    = n_a_vec(1);
n_h     = n_a_vec(2);
n_th    = n_a_vec(3);
n_semiz = [2, 2];
N_semiz = 4;
N_z     = prod(n_z_vec);
N_bothz = N_semiz * N_z;

P_reg = unpack_region_params_local(Params, hh_type);
P_reg.semiz_mode = semiz_mode;

[pi_semiz_full, semiz_grid, ~, SemiDiag] = Build_SemiExo_TenureHealth_Pi(Params, hh_type);

DiscNames  = Grids5D.DiscountFactorParamNames.(hh_type);
apFn_orig  = Grids5D.vfoptions.aprimeFn.(hh_type);
Backend    = Resolve_Compute_Backend(struct('EnsureWorkerPool', true));
avail_bytes = Backend.MemoryGB * 1e9;

% Phases 1 & 2 ReturnFn (n_d = [4, 3, ic, d_semiz], n_a = [61, 7, 9], n_semiz = [2, 2], n_z = 7):
ReturnFn_3a = @(l, Ih, ic, d_semiz, aprime, hprime, a, h, theta_c, ten_state, hlth_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg_base, K_whanau, semiz_mode) ...
    ReturnFn_SpatialHH_SemiExo7D(l, Ih, ic, d_semiz, aprime, hprime, a, h, theta_c, ten_state, hlth_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg_base, K_whanau, semiz_mode);

% Phases 3 & 4 Compact ReturnFn (n_a = [61, 7], theta_c = 1.0, experienceasset = 0):
ReturnFn_2a = @(l, Ih, ic, d_semiz, aprime, hprime, a, h, ten_state, hlth_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg_base, K_whanau, semiz_mode) ...
    ReturnFn_SpatialHH_SemiExo7D(l, Ih, ic, d_semiz, aprime, hprime, a, h, 1.0, ten_state, hlth_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg_base, K_whanau, semiz_mode);

%% LIFECYCLE PHASE BOUNDARIES (ONLY 4 SOLVER CALLS TOTAL INSTEAD OF 54!)
t_vfi         = tic;
dt            = P_reg.dt;
super_age_yrs = 20 + (P_reg.Jr - 1) * dt;
Jr_int        = J + 1;
for jj = (P_reg.j_s2_end + 1) : J
    age_s = 20 + (jj - 1) * dt;
    age_e = age_s + dt;
    if (age_s >= 65.0 - 1e-4) && ((age_e - super_age_yrs) / dt >= 0.999)
        Jr_int = jj;
        break;
    end
end

j_p4 = Jr_int : J;
j_p3 = (P_reg.j_s2_end + 1) : (Jr_int - 1);
j_p2 = P_reg.j_s1_start : P_reg.j_s2_end;
j_p1 = 1 : (P_reg.j_s1_start - 1);

d_l_Ih = d_g_5d(1 : sum(n_d_5d(1:2)));
d_ic0  = d_g_5d(sum(n_d_5d(1:2)) + 1);
a_2d   = a_g_vec(1 : (n_a1 + n_h));

% In Mode 0, d_semiz = 0 strictly dominates everywhere -> n_d_semiz = 1 across ALL phases (2x faster Mode 0)!
if semiz_mode <= 0.5
    n_ds_act = 1;
    dg_ds_act = 0.0;
else
    n_ds_act = 2;
    dg_ds_act = [0.0; 1.0];
end

V_7d_gpu   = Backend.Zeros(n_a1, n_h, n_th, 2, 2, N_z, J);
Pol_7d_gpu = Backend.Ones(6, n_a1, n_h, n_th, 2, 2, N_z, J);
V_next_2a  = [];

% ---- PHASE 4: FULL RETIREMENT (j_p4) — [a, h], n_d = [1, 1, 1, 1] (d_semiz=0 only, ~0.05s!) ----
if ~isempty(j_p4)
    len4   = numel(j_p4);
    nd_p4  = [1, 1, 1, 1];
    dg_p4  = [0; 0; 0; 0];
    P_p4   = slice_range_params_local(P_reg, j_p4, J);
    vfo_p4 = make_semiz_vfo_local(0, [], semiz_grid, pi_semiz_full(:, :, 1, j_p4), len4, [], nd_p4, [n_a1, n_h], 1, N_bothz, avail_bytes, Backend, use_dc);

    [Vp4, Pp4] = ValueFnIter_Case1_FHorz(nd_p4, [n_a1, n_h], n_z_vec, len4, dg_p4, a_2d, z_g_vec, pi_z_mat, ReturnFn_2a, P_p4, DiscNames, [], vfo_p4);
    Vp4 = reshape(Vp4, [n_a1, n_h, 1, 2, 2, N_z, len4]);
    Pp4 = reshape(Pp4, [6, n_a1, n_h, 1, 2, 2, N_z, len4]);

    V_7d_gpu(:, :, :, :, :, :, j_p4)      = repmat(Vp4, [1, 1, n_th, 1, 1, 1, 1]);
    Pol_7d_gpu(:, :, :, :, :, :, :, j_p4) = repmat(Pp4, [1, 1, 1, n_th, 1, 1, 1, 1]);
    V_next_2a = reshape(Vp4(:, :, 1, :, :, :, 1), [n_a1, n_h, 2, 2, N_z]);
end

% ---- PHASE 3: POST-PARENTING (j_p3) — [a, h], n_d = [4, 3, 1, n_ds] (~0.4s on GPU!) ----
if ~isempty(j_p3)
    len3   = numel(j_p3);
    nd_p3  = [n_d_5d(1:2), 1, n_ds_act];
    dg_p3  = [d_l_Ih; d_ic0; dg_ds_act];
    P_p3   = slice_range_params_local(P_reg, j_p3, J);
    % Note: when V_Jplus1 is used, SemiExogShockSetup_FHorz requires N_j slices of pi_semiz (final slice transitions j_p3(end) -> j_p4(1)):
    vfo_p3 = make_semiz_vfo_local(0, [], semiz_grid, pi_semiz_full(:, :, 1:n_ds_act, j_p3), len3, V_next_2a, nd_p3, [n_a1, n_h], 1, N_bothz, avail_bytes, Backend, use_dc);

    [Vp3, Pp3] = ValueFnIter_Case1_FHorz(nd_p3, [n_a1, n_h], n_z_vec, len3, dg_p3, a_2d, z_g_vec, pi_z_mat, ReturnFn_2a, P_p3, DiscNames, [], vfo_p3);
    Vp3 = reshape(Vp3, [n_a1, n_h, 1, 2, 2, N_z, len3]);
    Pp3 = reshape(Pp3, [6, n_a1, n_h, 1, 2, 2, N_z, len3]);

    V_7d_gpu(:, :, :, :, :, :, j_p3)      = repmat(Vp3, [1, 1, n_th, 1, 1, 1, 1]);
    Pol_7d_gpu(:, :, :, :, :, :, :, j_p3) = repmat(Pp3, [1, 1, 1, n_th, 1, 1, 1, 1]);
    V_next_2a = reshape(Vp3(:, :, 1, :, :, :, 1), [n_a1, n_h, 2, 2, N_z]);
end

V_next_3a = repmat(reshape(V_next_2a, [n_a1, n_h, 1, 2, 2, N_z]), [1, 1, n_th, 1, 1, 1]);

% ---- PHASE 2: ACTIVE PARENTING (j_p2) — [a, h, theta_c] ExpAsset, Loop_z_parallel_semiz on GPU! ----
len2   = numel(j_p2);
nd_p2  = [n_d_5d, n_ds_act];
dg_p2  = [d_g_5d; dg_ds_act];
P_p2   = slice_range_params_local(P_reg, j_p2, J);
vfo_p2 = make_semiz_vfo_local(1, apFn_orig, semiz_grid, pi_semiz_full(:, :, 1:n_ds_act, j_p2), len2, V_next_3a, nd_p2, [n_a1, n_h], n_th, N_bothz, avail_bytes, Backend, use_dc);

[Vp2, Pp2] = ValueFnIter_Case1_FHorz(nd_p2, n_a_vec, n_z_vec, len2, dg_p2, a_g_vec, z_g_vec, pi_z_mat, ReturnFn_3a, P_p2, DiscNames, [], vfo_p2);
V_7d_gpu(:, :, :, :, :, :, j_p2)      = reshape(Vp2, [n_a1, n_h, n_th, 2, 2, N_z, len2]);
Pol_7d_gpu(:, :, :, :, :, :, :, j_p2) = reshape(Pp2, [6, n_a1, n_h, n_th, 2, 2, N_z, len2]);
V_next_3a = reshape(V_7d_gpu(:, :, :, :, :, :, j_p2(1)), [n_a1, n_h, n_th, 2, 2, N_z]);

% ---- PHASE 1: PRE-PARENTING YOUTH (j_p1) — [a, h, theta_c] ExpAsset, n_d = [4, 3, 1, n_ds] (lowmemory=0 fits in 31.5 GB!) ----
if ~isempty(j_p1)
    len1   = numel(j_p1);
    nd_p1  = [n_d_5d(1:2), 1, n_ds_act];
    dg_p1  = [d_l_Ih; d_ic0; dg_ds_act];
    P_p1   = slice_range_params_local(P_reg, j_p1, J);
    vfo_p1 = make_semiz_vfo_local(1, apFn_orig, semiz_grid, pi_semiz_full(:, :, 1:n_ds_act, j_p1), len1, V_next_3a, nd_p1, [n_a1, n_h], n_th, N_bothz, avail_bytes, Backend, use_dc);

    [Vp1, Pp1] = ValueFnIter_Case1_FHorz(nd_p1, n_a_vec, n_z_vec, len1, dg_p1, a_g_vec, z_g_vec, pi_z_mat, ReturnFn_3a, P_p1, DiscNames, [], vfo_p1);
    V_7d_gpu(:, :, :, :, :, :, j_p1)      = reshape(Vp1, [n_a1, n_h, n_th, 2, 2, N_z, len1]);
    Pol_7d_gpu(:, :, :, :, :, :, :, j_p1) = reshape(Pp1, [6, n_a1, n_h, n_th, 2, 2, N_z, len1]);
end

Backend.Sync();
vfi_sec = toc(t_vfi);

V_7d   = double(gather(V_7d_gpu));
Pol_7d = double(gather(Pol_7d_gpu));

%% PRECOMPUTE 7D TAN OPERATORS & SOLVE INTERGENERATIONAL FIXED POINT
d_g_7d  = [d_g_5d; 0.0; 1.0];
n_d_7d  = [n_d_5d, 2];
Cache7D = precompute_7d_semiz_cache_local(Pol_7d, n_d_7d, n_a_vec, N_semiz, N_z, J, d_g_7d, a_g_vec, pi_semiz_full, pi_z_mat, P_reg, apFn_orig);

jDist_7d = lift_5d_jdist_to_7d_local(double(gather(jDist5D_anchor)), n_a_vec, N_z, a_g_vec, P_reg, semiz_mode);

if semiz_mode <= 0.5 || max_ig_it <= 1
    StatDist_7d = push_forward_7d_local(jDist_7d, Cache7D, n_a_vec, n_semiz, N_z, J);
    ig_iters = 1;
else
    for ig_iters = 1:max_ig_it
        StatDist_7d  = push_forward_7d_local(jDist_7d, Cache7D, n_a_vec, n_semiz, N_z, J);
        jDist_7d_new = update_7d_newborn_dist_local(StatDist_7d, Pol_7d, V_7d, n_a_vec, N_z, a_g_vec, pi_z_mat, Params, P_reg, reg);
        resid_ig     = sum(abs(jDist_7d_new(:) - jDist_7d(:)));
        jDist_7d     = jDist_7d_new;
        if resid_ig < 1e-5
            break;
        end
    end
end

Out7D = struct( ...
    'V',        V_7d, ...
    'Policy',   Pol_7d, ...
    'StatDist', StatDist_7d, ...
    'jDist',    jDist_7d, ...
    'P_reg',    P_reg, ...
    'SemiDiag', SemiDiag, ...
    'vfi_sec',  vfi_sec, ...
    'ig_iters', ig_iters);

end

%% ---- VECTORIZED 7D HELPERS ----
function vfo = make_semiz_vfo_local(is_exp, apFn, semiz_grid, pi_semiz_slice, len_j, V_Jp1, nd_vec, na1_vec, n_th, N_bothz, avail_bytes, Backend, use_dc)
% Peak inner RM tensor uses N_d_inner = prod(nd_vec(1:3)), NOT outer d_semiz:
N_d_in = prod(nd_vec(1:3));
if use_dc == 1 && na1_vec(1) >= 5
    lvl1_n    = min(11, max(7, ceil(sqrt(na1_vec(1)))));
    n_cur_eff = lvl1_n * prod(na1_vec(2:end));
else
    lvl1_n    = na1_vec(1);
    n_cur_eff = prod(na1_vec);
end
rm_bytes_0 = N_d_in * prod(na1_vec) * n_cur_eff * n_th * N_bothz * 8;
rm_bytes_1 = rm_bytes_0 * (4.0 / N_bothz); % N_semiz = 4 per z slice

if ~isfinite(avail_bytes) || avail_bytes <= 0
    avail_bytes = 8.0e9;
end

if Backend.UseGPU
    budget_bytes = 0.82 * avail_bytes;
    elem_cap_0   = 1.5e9; % <= 1.5 GB slice activates fused vectorized gpuArray broadcasting in vfi_arrayfun
    elem_cap_1   = 5.5e9;
elseif Backend.IsOctave
    % Persistent Octave UFHorz pool tiles (a1, z) across RAMDisk workers without monolithic RM allocation:
    if Backend.n_workers > 1
        lowmem = 0;
    elseif (2.5 * rm_bytes_0 <= 0.65 * avail_bytes) && (rm_bytes_0 <= 2.5e9)
        lowmem = 0;
    elseif 2.5 * rm_bytes_1 <= 0.65 * avail_bytes
        lowmem = 1;
    else
        lowmem = 2;
    end
else
    % MATLAB CPU (including macOS unified memory): cap at 50% of reclaimable RAM and 2.0 GB per tensor
    budget_bytes = 0.50 * avail_bytes;
    elem_cap_0   = 2.0e9;
    elem_cap_1   = 4.8e9;
end

if Backend.UseGPU || ~Backend.IsOctave
    if (2.5 * rm_bytes_0 <= budget_bytes) && (rm_bytes_0 <= elem_cap_0)
        lowmem = 0;
    elseif (2.5 * rm_bytes_1 <= budget_bytes) && (rm_bytes_1 <= elem_cap_1)
        lowmem = 1;
    else
        lowmem = 2;
    end
end

vfo = struct();
vfo.verbose          = 0;
vfo.vectorized       = 1;
vfo.divideandconquer = double(use_dc == 1 && na1_vec(1) >= 5);
if vfo.divideandconquer == 1
    vfo.level1n = lvl1_n;
end
vfo.experienceasset = is_exp;
if is_exp == 1
    vfo.aprimeFn = apFn;
end
vfo.n_semiz    = [2, 2];
vfo.l_dsemiz   = 1;
vfo.semiz_grid = semiz_grid;
vfo.lowmemory  = lowmem;

has_vjp1 = ~isempty(V_Jp1);

if ~Backend.IsOctave
    % MATLAB (CUDA GPU or VFIToolkit-octave CPU layer):
    vfo.parallel = 1 + double(Backend.UseGPU);
    vfo.pi_semiz = pi_semiz_slice(:, :, :, 1:len_j);
    if has_vjp1
        vfo.V_Jplus1 = Backend.ToDevice(V_Jp1);
    end
else
    % GNU Octave UFHorz persistent worker pool:
    vfo.parallel                = 1;
    vfo.alreadygridvals_semiexo = 1;
    vfo.semiz_gridvals_J        = repmat([1, 1; 2, 1; 1, 2; 2, 2], [1, 1, len_j]);
    vfo.pi_semiz_J              = pi_semiz_slice(:, :, :, 1:len_j);
    if has_vjp1
        vfo.V_Jplus1 = Backend.ToDevice(V_Jp1);
    end
end
end

function P_sub = slice_range_params_local(P_reg, j_range, J)
P_sub = P_reg;
flds  = fieldnames(P_reg);
for k = 1:numel(flds)
    fn  = flds{k};
    val = P_reg.(fn);
    if isnumeric(val) && isvector(val) && numel(val) == J && J > 1
        P_sub.(fn) = val(j_range);
    end
end
end

function P_reg = unpack_region_params_local(Params, hh_type)
P_reg = Params;
flds  = fieldnames(Params);
for k = 1:numel(flds)
    fn  = flds{k};
    val = Params.(fn);
    if isstruct(val) && isfield(val, hh_type)
        P_reg.(fn) = val.(hh_type);
    end
end
end

function Cache = precompute_7d_semiz_cache_local(Pol_7d, n_d_7d, n_a_vec, N_semiz, N_z, J, d_g, a_g, pi_semiz_J, pi_z, P_reg, apFn)
N_a     = prod(n_a_vec);
N_a1    = prod(n_a_vec(1:2));
n_a2    = n_a_vec(3);
N_bothz = N_semiz * N_z;
Pol_4d  = reshape(Pol_7d, [6, N_a, N_bothz, J]);

d_ic_sub    = d_g(sum(n_d_7d(1:2)) + 1 : sum(n_d_7d(1:3)));
a2_col      = a_g(sum(n_a_vec(1:2)) + 1 : end);
a2_vals     = repelem(a2_col(:), N_a1, 1);
a2_griddiff = a2_col(2:end) - a2_col(1:end-1);

fn_args      = getAnonymousFnInputNames(apFn);
apParamNames = fn_args(3:end);

II_base = repmat((1:(N_a * N_bothz))', 2, 1);
bz_off  = N_a * (0:(N_bothz - 1));

GammaA    = cell(J - 1, 1);
dsemiz_jj = cell(J - 1, 1);
pi_bz_d   = cell(J - 1, 2);

for jj = 1:(J - 1)
    apParamsVec = double(gather(CreateVectorFromParams(P_reg, apParamNames, jj)));
    ParamCell   = num2cell(apParamsVec(:)');

    ic_idx  = reshape(Pol_4d(3, :, :, jj), [N_a, N_bothz]);
    ic_vals = reshape(d_ic_sub(ic_idx),    [N_a, N_bothz]);
    ap_mat  = apFn(ic_vals, a2_vals, ParamCell{:});
    ap_vec  = ap_mat(:);

    [~, upIdx] = max(a2_col(:) > ap_vec', [], 1);
    loIdx      = max(1, upIdx(:) - 1);
    offBot     = (ap_vec <= a2_col(1));
    offTop     = (ap_vec >= a2_col(end));
    loIdx(offBot) = 1;
    loIdx(offTop) = n_a2 - 1;

    prob = 1.0 - (ap_vec - a2_col(loIdx)) ./ a2_griddiff(loIdx);
    prob(offBot) = 1.0;
    prob(offTop) = 0.0;

    apIdx  = reshape(loIdx, [N_a, N_bothz]);
    apProb = reshape(prob,  [N_a, N_bothz]);

    a1p    = reshape(Pol_4d(5, :, :, jj), [N_a, N_bothz]) + n_a_vec(1) * (reshape(Pol_4d(6, :, :, jj), [N_a, N_bothz]) - 1);
    idx_lo = a1p + N_a1 * (apIdx - 1) + bz_off;
    idx_hi = idx_lo + N_a1;

    GammaA{jj}    = sparse([idx_lo(:); idx_hi(:)], II_base, [apProb(:); 1.0 - apProb(:)], N_a * N_bothz, N_a * N_bothz);
    dsemiz_jj{jj} = reshape(Pol_4d(4, :, :, jj), [N_a, N_bothz]);

    pi_bz_d{jj, 1} = kron(pi_z, pi_semiz_J(:, :, 1, jj));
    pi_bz_d{jj, 2} = kron(pi_z, pi_semiz_J(:, :, 2, jj));
end

Cache = struct( ...
    'GammaA',    {GammaA}, ...
    'dsemiz_jj', {dsemiz_jj}, ...
    'pi_bz_d',   {pi_bz_d}, ...
    'N_a',       N_a, ...
    'N_bothz',   N_bothz, ...
    'J',         J, ...
    'mewj',      reshape(double(gather(P_reg.mewj)), 1, J));
end

function StatDist_7d = push_forward_7d_local(jDist_7d, C, n_a_vec, n_semiz, N_z, J)
DistKron = zeros(C.N_a * C.N_bothz, J);
dist_jj  = reshape(jDist_7d, [C.N_a * C.N_bothz, 1]);
DistKron(:, 1) = dist_jj;

for jj = 1:(J - 1)
    cur_mat = reshape(dist_jj, [C.N_a, C.N_bothz]);
    m_d1    = double(C.dsemiz_jj{jj} == 1);
    m_d2    = 1.0 - m_d1;

    mid_d1   = reshape(C.GammaA{jj} * reshape(cur_mat .* m_d1, [], 1), [C.N_a, C.N_bothz]);
    mid_d2   = reshape(C.GammaA{jj} * reshape(cur_mat .* m_d2, [], 1), [C.N_a, C.N_bothz]);
    next_mat = mid_d1 * C.pi_bz_d{jj, 1} + mid_d2 * C.pi_bz_d{jj, 2};
    dist_jj  = next_mat(:);
    DistKron(:, jj + 1) = dist_jj;
end

DistKron    = DistKron .* C.mewj;
StatDist_7d = reshape(DistKron, [n_a_vec, n_semiz, N_z, J]);
end

function jDist_7d = lift_5d_jdist_to_7d_local(jDist_5d, n_a_vec, N_z, a_g, P_reg, semiz_mode)
n_a1 = n_a_vec(1); n_h = n_a_vec(2); n_th = n_a_vec(3);
a_v  = a_g(1 : n_a1);
h_v  = a_g(n_a1 + 1 : n_a1 + n_h);
Q_k  = P_reg.Q_reg;

if semiz_mode <= 0.5
    w_sz     = reshape([0.88, 0.06; 0.055, 0.005], [1, 1, 1, 2, 2, 1]);
    jDist_7d = reshape(jDist_5d, [n_a1, n_h, n_th, 1, 1, N_z]) .* w_sz;
else
    p_own_a = reshape(0.03 + 0.32 ./ (1.0 + exp(-(a_v - 0.35 * Q_k) ./ max(0.05, 0.12 * Q_k))), [n_a1, 1, 1]);
    p_imp_h = reshape(0.04 + 0.06 .* max(0.0, (1.45 - h_v) ./ 1.00), [1, n_h, 1]);

    P_ten   = cat(4, 1.0 - p_own_a, p_own_a);
    P_hlth  = cat(5, 1.0 - p_imp_h, p_imp_h);
    W_joint = P_ten .* P_hlth;

    jDist_7d = reshape(jDist_5d, [n_a1, n_h, n_th, 1, 1, N_z]) .* reshape(W_joint, [n_a1, n_h, 1, 2, 2, 1]);
end
jDist_7d = jDist_7d / sum(jDist_7d(:));
end

function jDist_7d_new = update_7d_newborn_dist_local(StatDist_7d, Pol_7d, V_7d, n_a_vec, N_z, a_g, pi_z, Params, P_reg, reg)
hh_type = ['HH_', reg];
n_a1 = n_a_vec(1); n_h = n_a_vec(2); n_th = n_a_vec(3);
J    = P_reg.J;

marg_sz = sum(sum(StatDist_7d, 4), 5);
D_5d    = reshape(marg_sz, [n_a1, n_h, n_th, N_z, J]);

w_sz   = StatDist_7d ./ max(1e-15, marg_sz);
Pol_5d = ones(5, n_a1, n_h, n_th, N_z, J);
ap_7d  = reshape(Pol_7d(5, :, :, :, :, :, :, :), [n_a1, n_h, n_th, 2, 2, N_z, J]);
ap_avg = sum(sum(ap_7d .* w_sz, 4), 5);
Pol_5d(4, :, :, :, :, :) = reshape(round(ap_avg), [1, n_a1, n_h, n_th, N_z, J]);

V_avg = sum(sum(V_7d .* w_sz, 4), 5);
V_5d  = reshape(V_avg, [n_a1, n_h, n_th, N_z, J]);

SD_wrap = struct(hh_type, D_5d);
PL_wrap = struct(hh_type, Pol_5d);
V_wrap  = struct(hh_type, V_5d);
nd_wrap = struct(hh_type, [4, 3, 7]);
na_wrap = struct(hh_type, n_a_vec);
nz_wrap = struct(hh_type, N_z);
dg_wrap = struct(hh_type, zeros(14, 1));
ag_wrap = struct(hh_type, a_g);
zg_wrap = struct(hh_type, ones(N_z, 1));
pz_wrap = struct(hh_type, pi_z);

P_single = Params;
P_single.PTypeWeights = 1.0;
if size(Params.u_target_4x5, 1) > 1
    reg_idx = find(strcmp(fieldnames(Params.Q_reg), hh_type), 1);
    P_single.u_target_4x5 = [0.0, Params.u_target_4x5(reg_idx, end)];
end

[jDist_5d_struct, ~] = Build_IntergenTransitionMatrix( ...
    SD_wrap, PL_wrap, V_wrap, nd_wrap, na_wrap, nz_wrap, dg_wrap, ag_wrap, zg_wrap, pz_wrap, P_single, {reg});

jDist_7d_new = lift_5d_jdist_to_7d_local(jDist_5d_struct.(hh_type), n_a_vec, N_z, a_g, P_reg, 1);
end
