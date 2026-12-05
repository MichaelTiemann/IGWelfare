function Out7D = Solve_HH_7D_SemiExo_SteadyState(Params, Grids5D, reg, jDist5D_anchor, Opts)
%% SOLVE_HH_7D_SEMIEXO_STEADYSTATE
% Phase-Split 7D [a, h, theta_c, ten_semiz, hlth_semiz, z, j] VFI + Tan StationaryDist
% + Endogenous Intergenerational Closure solver.
%
% Architectural note:
%   Per-period 2-branch dispatch binds d_semiz in {0, 1} as scalar parameter `d_semiz_fixed`
%   so household decisions remain 3-dimensional `n_d = [4, 3, 7]` (l_d = 3, ic last), preserving
%   exact 0-ULP parity on both MATLAB CUDA GPUs and GNU Octave's ufhorz_expasset_chunk_worker.

if nargin < 5, Opts = struct(); end
semiz_mode = 1;
if isfield(Opts, 'SemizMode'), semiz_mode = Opts.SemizMode; end
max_ig_it  = 30;
if isfield(Opts, 'MaxIGIter'), max_ig_it = Opts.MaxIGIter; end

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
P_reg.semiz_mode    = semiz_mode;
P_reg.d_semiz_fixed = 0.0;

[pi_semiz_full, ~, ~, SemiDiag] = Build_SemiExo_TenureHealth_Pi(Params, hh_type);

n_bz     = [2, 2, n_z_vec];
joint_sz = [1, 1; 2, 1; 1, 2; 2, 2];
bz_joint = [repmat(joint_sz, [N_z, 1]), repelem(z_g_vec(:), N_semiz, 1)]; % [28 x 3]

DiscNames = Grids5D.DiscountFactorParamNames.(hh_type);
apFn_orig = Grids5D.vfoptions.aprimeFn.(hh_type);
Backend   = Resolve_Compute_Backend();

% Phases 1 & 2 ReturnFn (l_d = 3: [l, Ih, ic], l_a = 3: [a, h, theta_c], l_z = 3: [ten_state, hlth_state, z]):
ReturnFn_3a = @(l, Ih, ic, aprime, hprime, a, h, theta_c, ten_state, hlth_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg_base, K_whanau, semiz_mode, d_semiz_fixed) ...
    ReturnFn_SpatialHH_SemiExo7D(l, Ih, ic, d_semiz_fixed, aprime, hprime, a, h, theta_c, ten_state, hlth_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg_base, K_whanau, semiz_mode);

% Phases 3 & 4 Compact ReturnFn (l_d = 3: [l, Ih, ic], l_a = 2: [a, h], theta_c = 1.0):
ReturnFn_2a = @(l, Ih, ic, aprime, hprime, a, h, ten_state, hlth_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg_base, K_whanau, semiz_mode, d_semiz_fixed) ...
    ReturnFn_SpatialHH_SemiExo7D(l, Ih, ic, d_semiz_fixed, aprime, hprime, a, h, 1.0, ten_state, hlth_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg_base, K_whanau, semiz_mode);

%% PHASE-SPLIT BACKWARD INDUCTION ACROSS j = J : -1 : 1
t_vfi = tic;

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

d_l_Ih = d_g_5d(1 : sum(n_d_5d(1:2)));
d_ic0  = d_g_5d(sum(n_d_5d(1:2)) + 1);
a_2d   = a_g_vec(1 : (n_a1 + n_h));

V_7d   = zeros(n_a1, n_h, n_th, 2, 2, N_z, J);
Pol_7d = ones(6, n_a1, n_h, n_th, 2, 2, N_z, J); % Canonical rows: [1:l, 2:Ih, 3:ic, 4:d_semiz, 5:aprime, 6:hprime]

V_next_2a = [];
V_next_3a = [];

for jj = J : -1 : 1
    P_jj  = slice_single_j_params_local(P_reg, jj, J);
    is_p4 = (jj >= Jr_int);
    is_p3 = (jj > P_reg.j_s2_end) && (jj < Jr_int);
    is_p2 = (jj >= P_reg.j_s1_start) && (jj <= P_reg.j_s2_end);

    if is_p4 || (semiz_mode <= 0.5)
        d_branches = 1;
    else
        d_branches = [1, 2];
    end

    if is_p4 || is_p3
        if is_p4
            nd_use = [1, 1, 1];
            dg_use = [0; 0; 0];
        else
            nd_use = [n_d_5d(1:2), 1];
            dg_use = [d_l_Ih; d_ic0];
        end

        V_br   = -inf(n_a1 * n_h, N_bothz, 2);
        Pol_br = ones(6, n_a1 * n_h, N_bothz, 2);

        for b_idx = d_branches
            P_jj.d_semiz_fixed = double(b_idx - 1);
            pi_bz = kron(pi_z_mat, pi_semiz_full(:, :, b_idx, min(jj, J - 1)));

            vfo_j = struct('verbose', 0, 'experienceasset', 0, 'n_semiz', 0, 'n_e', 0, ...
                           'alreadygridvals', 1, 'e_gridvals_J', [], 'pi_e_J', [], 'lowmemory', 0);
            if Backend.UseGPU, vfo_j.parallel = 2; else, vfo_j.parallel = 1; end
            if jj < J
                vfo_j.V_Jplus1 = vfi_gpu(V_next_2a);
            end

            bz_gv_1 = vfi_gpu(reshape(bz_joint, [N_bothz, 3, 1]));
            pi_bz_1 = vfi_gpu(reshape(pi_bz,    [N_bothz, N_bothz, 1]));

            [Vj_raw, Pj_raw] = ValueFnIter_Case1_FHorz( ...
                nd_use, [n_a1, n_h], n_bz, 1, dg_use, a_2d, bz_gv_1, pi_bz_1, ReturnFn_2a, P_jj, DiscNames, [], vfo_j);

            Vj_cpu = reshape(double(gather(Vj_raw)), [n_a1 * n_h, N_bothz]);
            Pj_cpu = reshape(double(gather(Pj_raw)), [5, n_a1 * n_h, N_bothz]);
            Pol_mapped = zeros(6, n_a1 * n_h, N_bothz);
            Pol_mapped(1, :, :) = Pj_cpu(1, :, :);
            Pol_mapped(2, :, :) = Pj_cpu(2, :, :);
            Pol_mapped(3, :, :) = 1;
            Pol_mapped(4, :, :) = b_idx;
            Pol_mapped(5, :, :) = Pj_cpu(4, :, :);
            Pol_mapped(6, :, :) = Pj_cpu(5, :, :);

            V_br(:, :, b_idx)      = Vj_cpu;
            Pol_br(:, :, :, b_idx) = Pol_mapped;
        end

        if numel(d_branches) == 1
            V_best   = V_br(:, :, 1);
            Pol_best = Pol_br(:, :, :, 1);
        else
            [V_best, best_b] = max(V_br, [], 3);
            lin_st   = (1:(n_a1 * n_h * N_bothz))';
            Pol_flat = reshape(Pol_br, [6, n_a1 * n_h * N_bothz, 2]);
            Pol_best = zeros(6, n_a1 * n_h * N_bothz);
            for b_i = 1:2
                m_b = (best_b(:) == b_i);
                Pol_best(:, m_b) = Pol_flat(:, lin_st(m_b), b_i);
            end
            Pol_best = reshape(Pol_best, [6, n_a1 * n_h, N_bothz]);
        end

        V_next_2a = reshape(V_best, [n_a1, n_h, 2, 2, N_z]);
        V_7d(:, :, :, :, :, :, jj)      = repmat(reshape(V_best,   [n_a1, n_h, 1, 2, 2, N_z]), [1, 1, n_th, 1, 1, 1]);
        Pol_7d(:, :, :, :, :, :, :, jj) = repmat(reshape(Pol_best, [6, n_a1, n_h, 1, 2, 2, N_z]), [1, 1, 1, n_th, 1, 1, 1]);

        if jj == (P_reg.j_s2_end + 1)
            V_next_3a = repmat(reshape(V_best, [n_a1, n_h, 1, 2, 2, N_z]), [1, 1, n_th, 1, 1, 1]);
        end

    else
        if isempty(V_next_3a) && ~isempty(V_next_2a)
            V_next_3a = repmat(reshape(V_next_2a, [n_a1, n_h, 1, 2, 2, N_z]), [1, 1, n_th, 1, 1, 1]);
        end

        if is_p2
            nd_use = n_d_5d;           % [4, 3, 7] (l_d = 3)
            dg_use = d_g_5d;
        else
            nd_use = [n_d_5d(1:2), 1]; % [4, 3, 1] (l_d = 3)
            dg_use = [d_l_Ih; d_ic0];
        end

        N_a3   = n_a1 * n_h * n_th;
        V_br   = -inf(N_a3, N_bothz, 2);
        Pol_br = ones(6, N_a3, N_bothz, 2);

        for b_idx = d_branches
            P_jj.d_semiz_fixed = double(b_idx - 1);
            pi_bz = kron(pi_z_mat, pi_semiz_full(:, :, b_idx, min(jj, J - 1)));

            vfo_j = struct('verbose', 0, 'experienceasset', 1, 'aprimeFn', apFn_orig, ...
                           'n_semiz', 0, 'n_e', 0, 'alreadygridvals', 1, 'e_gridvals_J', [], 'pi_e_J', [], 'lowmemory', 0);
            if Backend.UseGPU, vfo_j.parallel = 2; else, vfo_j.parallel = 1; end
            if jj < J
                vfo_j.V_Jplus1 = vfi_gpu(V_next_3a);
            end

            bz_gv_1 = vfi_gpu(reshape(bz_joint, [N_bothz, 3, 1]));
            pi_bz_1 = vfi_gpu(reshape(pi_bz,    [N_bothz, N_bothz, 1]));

            [Vj_raw, Pj_raw] = ValueFnIter_Case1_FHorz( ...
                nd_use, n_a_vec, n_bz, 1, dg_use, a_g_vec, bz_gv_1, pi_bz_1, ReturnFn_3a, P_jj, DiscNames, [], vfo_j);

            Vj_cpu = reshape(double(gather(Vj_raw)), [N_a3, N_bothz]);
            Pj_cpu = reshape(double(gather(Pj_raw)), [5, N_a3, N_bothz]);
            Pol_mapped = zeros(6, N_a3, N_bothz);
            Pol_mapped(1, :, :) = Pj_cpu(1, :, :);
            Pol_mapped(2, :, :) = Pj_cpu(2, :, :);
            Pol_mapped(3, :, :) = Pj_cpu(3, :, :);
            Pol_mapped(4, :, :) = b_idx;
            Pol_mapped(5, :, :) = Pj_cpu(4, :, :);
            Pol_mapped(6, :, :) = Pj_cpu(5, :, :);

            V_br(:, :, b_idx)      = Vj_cpu;
            Pol_br(:, :, :, b_idx) = Pol_mapped;
        end

        if numel(d_branches) == 1
            V_best   = V_br(:, :, 1);
            Pol_best = Pol_br(:, :, :, 1);
        else
            [V_best, best_b] = max(V_br, [], 3);
            lin_st   = (1:(N_a3 * N_bothz))';
            Pol_flat = reshape(Pol_br, [6, N_a3 * N_bothz, 2]);
            Pol_best = zeros(6, N_a3 * N_bothz);
            for b_i = 1:2
                m_b = (best_b(:) == b_i);
                Pol_best(:, m_b) = Pol_flat(:, lin_st(m_b), b_i);
            end
            Pol_best = reshape(Pol_best, [6, N_a3, N_bothz]);
        end

        V_next_3a = reshape(V_best, [n_a1, n_h, n_th, 2, 2, N_z]);
        V_7d(:, :, :, :, :, :, jj)      = V_next_3a;
        Pol_7d(:, :, :, :, :, :, :, jj) = reshape(Pol_best, [6, n_a1, n_h, n_th, 2, 2, N_z]);
    end
end
vfi_sec = toc(t_vfi);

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
function P_jj = slice_single_j_params_local(P_reg, jj, J)
P_jj = P_reg;
flds = fieldnames(P_reg);
for k = 1:numel(flds)
    fn  = flds{k};
    val = P_reg.(fn);
    if isnumeric(val) && isvector(val) && numel(val) == J && J > 1
        P_jj.(fn) = val(jj);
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
P_single.u_target_4x5 = [0.0, Params.u_target_4x5(end, end)];

[jDist_5d_struct, ~] = Build_IntergenTransitionMatrix( ...
    SD_wrap, PL_wrap, V_wrap, nd_wrap, na_wrap, nz_wrap, dg_wrap, ag_wrap, zg_wrap, pz_wrap, P_single, {reg});

jDist_7d_new = lift_5d_jdist_to_7d_local(jDist_5d_struct.(hh_type), n_a_vec, N_z, a_g, P_reg, 1);
end
