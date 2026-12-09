function Out8D = Solve_HH_8D_Fertility_DAG(Params, Grids5D, reg, jDist5D_anchor, Opts)
%% SOLVE_HH_8D_FERTILITY_DAG (2D (j, f) SUB-MANIFOLD UFHORZ SOLVER — GPU, MATLAB CPU, & OCTAVE)
% File: src/solvers/Solve_HH_8D_Fertility_DAG.m
% Implements the 8D [Tenure, Health, Fertility] household Bellman & Kolmogorov DAG specified in
% Document 2D (Sections 2-6), routing all three execution backends exclusively through UFHorz
% (unified ufhorz/ValueFnIter_Case1_FHorz + Divide-and-Conquer DC2A).
%
% Sub-manifold DAG execution order (eliminating ~77% of 3-asset Bellman operations):
%   1. f = 3 (Launched, j = 1..J):         Batched 2-asset [a, h] UFHorz (P4 retirement + P3 working)
%   2. f = 0 (Post-Fecund, j > j_fec_max): Batched 2-asset [a, h] UFHorz (childless aging & retirement)
%   3. f = 2 (Stage-2 Youth, j <= j_f2):   Backward 3-asset [a, h, theta_c] UFHorz ExpAsset blending V^(2) & V^(3)
%   4. f = 1 (Stage-1 Early, j <= j_f1):   Backward 3-asset [a, h, theta_c] UFHorz ExpAsset blending V^(1) & V^(2)
%   5. f = 0 (Fertile Youth):
%        - Mode 1: Compact 2-asset [a, h] UFHorz with 6D state-contingent pi_semiz_az (d_bid x d_fert)
%                  after contracting V^(1)_{j+1} over newborn initial skill pi_{theta_{c,0}}.
%        - Mode 0: Exact 3-asset [a, h, theta_c] UFHorz ExpAsset on j = 1..j_fec_max so pre-parenting
%                  experience-asset drift aprimeFn(0, theta_c) matches 7D Phase 1 to 0-ULP!

if nargin < 5 || isempty(Opts), Opts = struct(); end

semiz_mode = 1;
if isfield(Opts, 'SemizMode'), semiz_mode = Opts.SemizMode; end
fert_mode  = 1;
if isfield(Opts, 'SemizFertMode'), fert_mode = Opts.SemizFertMode; end
max_ig_it  = 25;
if isfield(Opts, 'MaxIGIter'), max_ig_it = Opts.MaxIGIter; end
force_cpu  = isfield(Opts, 'ForceCPU') && logical(Opts.ForceCPU);

hh_type  = ['HH_', reg];
n_d_5d   = Grids5D.n_d.(hh_type);           % [4, 3, 7]
n_a_vec  = Grids5D.n_a.(hh_type);           % [61, 7, 9]
n_z_vec  = Grids5D.n_z.(hh_type);           % 7
J        = Grids5D.N_j.(hh_type);
d_g_5d   = double(gather(Grids5D.d_grid.(hh_type)));
a_g_vec  = double(gather(Grids5D.a_grid.(hh_type)));
z_g_vec  = double(gather(Grids5D.z_grid.(hh_type)));
pi_z_mat = double(gather(Grids5D.pi_z.(hh_type)));

n_a1  = n_a_vec(1);
n_h   = n_a_vec(2);
n_th  = n_a_vec(3);
N_z   = prod(n_z_vec);
a_2d  = a_g_vec(1 : (n_a1 + n_h));
th_vec = a_g_vec((n_a1 + n_h + 1) : (n_a1 + n_h + n_th));

P_reg = unpack_region_params_8d_local(Params, hh_type);
P_reg.semiz_mode         = semiz_mode;
P_reg.fert_mode          = fert_mode;

FertOpts = Opts;
FertOpts.SemizMode     = semiz_mode;
FertOpts.SemizFertMode = fert_mode;
FertSpec = Build_SemiExo_8D_Fertility_Pi(Params, hh_type, a_g_vec, n_a_vec, z_g_vec, FertOpts);

P_reg.vartheta_child     = FertSpec.vartheta_child;
P_reg.beq_childless_mult = FertSpec.beq_childless_mult;
P_reg.psi_rent_fam       = FertSpec.psi_rent_fam;
P_reg.psi_early_fert     = FertSpec.psi_early_fert;
if isfield(Opts, 'Delta_T_KKG') && ~isempty(Opts.Delta_T_KKG)
    P_reg.Delta_T_KKG = double(Opts.Delta_T_KKG);
elseif ~isfield(P_reg, 'Delta_T_KKG') || isempty(P_reg.Delta_T_KKG)
    P_reg.Delta_T_KKG = 0.0;
end

DiscNames   = Grids5D.DiscountFactorParamNames.(hh_type);
if isfield(Opts, 'aprimeFn_override') && ~isempty(Opts.aprimeFn_override)
    apFn_orig = Opts.aprimeFn_override;
else
    apFn_orig = Grids5D.vfoptions.aprimeFn.(hh_type);
end
Backend     = Resolve_Compute_Backend(struct('EnsureWorkerPool', true, 'ForceCPU', force_cpu));
avail_bytes = Backend.MemoryGB * 1e9;

%% 1. ZERO-CAPTURE RETURN FUNCTION HANDLES (CUDA PTX & OCTAVE WORKER COMPATIBLE)
% Passing fert_phase via Parameters (zero captured workspace variables) allows MATLAB gpuArray/arrayfun
% to JIT-compile pure PTX kernels directly without functional-workspace closures.
ReturnFn_3a = @(l, Ih, ic, d_bid, d_fert, aprime, hprime, a, h, theta_c, ten_state, hlth_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    n_stage1_steps, n_stage2_steps, Q_reg_base, K_whanau, semiz_mode, ...
    fert_mode, vartheta_child, beq_childless_mult, psi_rent_fam, psi_early_fert, Delta_T_KKG, fert_phase) ...
    ReturnFn_SpatialHH_SemiExo8D(l, Ih, ic, d_bid, d_fert, aprime, hprime, a, h, theta_c, ten_state, hlth_state, fert_phase, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    n_stage1_steps, n_stage2_steps, Q_reg_base, K_whanau, semiz_mode, ...
    fert_mode, vartheta_child, beq_childless_mult, psi_rent_fam, psi_early_fert, Delta_T_KKG);

ReturnFn_2a = @(l, Ih, ic, d_bid, d_fert, aprime, hprime, a, h, ten_state, hlth_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    n_stage1_steps, n_stage2_steps, Q_reg_base, K_whanau, semiz_mode, ...
    fert_mode, vartheta_child, beq_childless_mult, psi_rent_fam, psi_early_fert, Delta_T_KKG, fert_phase) ...
    ReturnFn_SpatialHH_SemiExo8D(l, Ih, ic, d_bid, d_fert, aprime, hprime, a, h, 1.0, ten_state, hlth_state, fert_phase, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    n_stage1_steps, n_stage2_steps, Q_reg_base, K_whanau, semiz_mode, ...
    fert_mode, vartheta_child, beq_childless_mult, psi_rent_fam, psi_early_fert, Delta_T_KKG);

ReturnFn_2a_f0_pair = @(l, Ih, ic, d_bid, d_fert, aprime, hprime, a, h, ten_state, hlth_state, f_loc, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    n_stage1_steps, n_stage2_steps, Q_reg_base, K_whanau, semiz_mode, ...
    fert_mode, vartheta_child, beq_childless_mult, psi_rent_fam, psi_early_fert, Delta_T_KKG, fert_phase) ...
    ReturnFn_SpatialHH_SemiExo8D(l, Ih, ic, d_bid, d_fert, aprime, hprime, a, h, 1.0, ten_state, hlth_state, fert_phase + 0.0 .* f_loc, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    n_stage1_steps, n_stage2_steps, Q_reg_base, K_whanau, semiz_mode, ...
    fert_mode, vartheta_child, beq_childless_mult, psi_rent_fam, psi_early_fert, Delta_T_KKG);

RF_ParamNames = { ...
    'w_reg', 'r', 'Q_reg', 'G_reg', 'phi_nd', 'mu_maint', 'upsilon_h', 'chi_bar', 'ebar_energy', ...
    'Transfer_Geo', 'p_super', 'c_floor', 'G_ece_stage1', 'G_ece_stage2', 'gbar_ece', 's_sub', ...
    'omega_ic', 'gamma1_self', 'gamma1_inv', 'gamma1_par', 'phi1_ces', ...
    'gamma2_self', 'gamma2_inv', 'gamma2_par', 'phi2_ces', ...
    'delta_hc', 'alpha_I', 'alpha_H', 'b1_beq', 'b2_beq', 'YouthGrant', ...
    'tau_l', 'tau_c', 'tau_k', 'tau_a', 'tau_b', 'agej', 'Jr', 'sj', 'dt', ...
    'n_stage1_steps', 'n_stage2_steps', 'Q_reg_base', 'K_whanau', 'semiz_mode', ...
    'fert_mode', 'vartheta_child', 'beq_childless_mult', 'psi_rent_fam', 'psi_early_fert', 'Delta_T_KKG', 'fert_phase'};

%% 2. ALLOCATE UNIFIED 8D VALUE & POLICY TENSORS
% Policy rows (7 rows): [1:l, 2:Ih, 3:ic, 4:d_bid, 5:d_fert, 6:aprime, 7:hprime]
t_vfi     = tic;
V_8d_gpu  = Backend.Zeros(n_a1, n_h, n_th, 2, 2, 4, N_z, J);
Pol_8d_gpu = Backend.Ones(7, n_a1, n_h, n_th, 2, 2, 4, N_z, J);

dt            = P_reg.dt;
super_age_yrs = 20.0 + (P_reg.Jr - 1.0) * dt;
Jr_int        = J + 1;
for jj = 1:J
    age_s = 20.0 + (jj - 1.0) * dt;
    age_e = age_s + dt;
    if (age_s >= 65.0 - 1e-4) && ((age_e - super_age_yrs) / dt >= 0.999)
        Jr_int = jj;
        break;
    end
end

d_l_Ih = d_g_5d(1 : sum(n_d_5d(1:2)));
d_ic0  = d_g_5d(sum(n_d_5d(1:2)) + 1);

if semiz_mode <= 0.5
    n_db_act  = 1;
    dg_db_act = 0.0;
else
    n_db_act  = 2;
    dg_db_act = [0.0; 1.0];
end

semiz_th_grid = FertSpec.semiz_th_grid;
pi_th_J       = FertSpec.pi_th_J;

%% 3. SUB-MANIFOLD 1: ABSORBING LAUNCHED (f = 3, f_idx = 4) ACROSS j = 1..J (2 BATCHED 2-ASSET CALLS)
P_f3 = P_reg;
P_f3.K_whanau   = FertSpec.K_whanau_jf(:, 4);
P_f3.fert_phase = 3.0;

if fert_mode <= 0.5
    j_f3_min = min(J, P_reg.j_s2_end + 1);
else
    j_f3_min = min(J, 4);
end
j_f3_ret  = max(j_f3_min, Jr_int) : J;
j_f3_work = j_f3_min : (Jr_int - 1);
V_next_f3 = [];

if ~isempty(j_f3_ret)
    len_r  = numel(j_f3_ret);
    nd_ret = [1, 1, 1, 1, 1];
    dg_ret = [0; 0; 0; 0; 0];
    P_sub  = slice_j_params_8d_local(P_f3, j_f3_ret, J);
    vfo_r  = make_ufhorz_vfo_8d_local(0, [], [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1, j_f3_ret), [], [], nd_ret, [n_a1, n_h], 1, 4 * N_z, avail_bytes, Backend);

    [Vr, Pr] = ValueFnIter_Case1_FHorz(nd_ret, [n_a1, n_h], n_z_vec, len_r, dg_ret, a_2d, z_g_vec, pi_z_mat, ReturnFn_2a, P_sub, DiscNames, RF_ParamNames, vfo_r);
    Vr = reshape(Vr, [n_a1, n_h, 1, 2, 2, 1, N_z, len_r]);
    Pr = reshape(Pr, [7, n_a1, n_h, 1, 2, 2, 1, N_z, len_r]);
    V_8d_gpu(:, :, :, :, :, 4, :, j_f3_ret)      = repmat(Vr, [1, 1, n_th, 1, 1, 1, 1, 1]);
    Pol_8d_gpu(:, :, :, :, :, :, 4, :, j_f3_ret) = repmat(Pr, [1, 1, 1, n_th, 1, 1, 1, 1, 1]);
    V_next_f3 = reshape(Vr(:, :, 1, :, :, 1, :, 1), [n_a1, n_h, 2, 2, N_z]);
end

if ~isempty(j_f3_work)
    len_w  = numel(j_f3_work);
    nd_wrk = [n_d_5d(1:2), 1, n_db_act, 1];
    dg_wrk = [d_l_Ih; d_ic0; dg_db_act; 0.0];
    P_sub  = slice_j_params_8d_local(P_f3, j_f3_work, J);
    vfo_w  = make_ufhorz_vfo_8d_local(0, [], [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, j_f3_work), [], V_next_f3, nd_wrk, [n_a1, n_h], 1, 4 * N_z, avail_bytes, Backend);

    [Vw, Pw] = ValueFnIter_Case1_FHorz(nd_wrk, [n_a1, n_h], n_z_vec, len_w, dg_wrk, a_2d, z_g_vec, pi_z_mat, ReturnFn_2a, P_sub, DiscNames, RF_ParamNames, vfo_w);
    Vw = reshape(Vw, [n_a1, n_h, 1, 2, 2, 1, N_z, len_w]);
    Pw = reshape(Pw, [7, n_a1, n_h, 1, 2, 2, 1, N_z, len_w]);
    V_8d_gpu(:, :, :, :, :, 4, :, j_f3_work)      = repmat(Vw, [1, 1, n_th, 1, 1, 1, 1, 1]);
    Pol_8d_gpu(:, :, :, :, :, :, 4, :, j_f3_work) = repmat(Pw, [1, 1, 1, n_th, 1, 1, 1, 1, 1]);
end

%% 4. SUB-MANIFOLD 2: POST-FECUND CHILDLESS (f = 0, f_idx = 1, j > j_fec_max)
P_f0 = P_reg;
P_f0.K_whanau   = FertSpec.K_whanau_jf(:, 1);
P_f0.fert_phase = 0.0;

j_pf_start = FertSpec.j_fec_max + 1;
j_pf_ret   = max(j_pf_start, Jr_int) : J;
j_pf_work  = j_pf_start : min(J, Jr_int - 1);
V_next_f0_2d = [];

if ~isempty(j_pf_ret)
    len_r  = numel(j_pf_ret);
    nd_ret = [1, 1, 1, 1, 1];
    dg_ret = [0; 0; 0; 0; 0];
    P_sub  = slice_j_params_8d_local(P_f0, j_pf_ret, J);
    vfo_r  = make_ufhorz_vfo_8d_local(0, [], [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1, j_pf_ret), [], [], nd_ret, [n_a1, n_h], 1, 4 * N_z, avail_bytes, Backend);

    [Vr, Pr] = ValueFnIter_Case1_FHorz(nd_ret, [n_a1, n_h], n_z_vec, len_r, dg_ret, a_2d, z_g_vec, pi_z_mat, ReturnFn_2a, P_sub, DiscNames, RF_ParamNames, vfo_r);
    Vr = reshape(Vr, [n_a1, n_h, 1, 2, 2, 1, N_z, len_r]);
    Pr = reshape(Pr, [7, n_a1, n_h, 1, 2, 2, 1, N_z, len_r]);
    V_8d_gpu(:, :, :, :, :, 1, :, j_pf_ret)      = repmat(Vr, [1, 1, n_th, 1, 1, 1, 1, 1]);
    Pol_8d_gpu(:, :, :, :, :, :, 1, :, j_pf_ret) = repmat(Pr, [1, 1, 1, n_th, 1, 1, 1, 1, 1]);
    V_next_f0_2d = reshape(Vr(:, :, 1, :, :, 1, :, 1), [n_a1, n_h, 2, 2, N_z]);
end

if ~isempty(j_pf_work)
    len_w  = numel(j_pf_work);
    nd_wrk = [n_d_5d(1:2), 1, n_db_act, 1];
    dg_wrk = [d_l_Ih; d_ic0; dg_db_act; 0.0];
    P_sub  = slice_j_params_8d_local(P_f0, j_pf_work, J);
    vfo_w  = make_ufhorz_vfo_8d_local(0, [], [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, j_pf_work), [], V_next_f0_2d, nd_wrk, [n_a1, n_h], 1, 4 * N_z, avail_bytes, Backend);

    [Vw, Pw] = ValueFnIter_Case1_FHorz(nd_wrk, [n_a1, n_h], n_z_vec, len_w, dg_wrk, a_2d, z_g_vec, pi_z_mat, ReturnFn_2a, P_sub, DiscNames, RF_ParamNames, vfo_w);
    Vw = reshape(Vw, [n_a1, n_h, 1, 2, 2, 1, N_z, len_w]);
    Pw = reshape(Pw, [7, n_a1, n_h, 1, 2, 2, 1, N_z, len_w]);
    V_8d_gpu(:, :, :, :, :, 1, :, j_pf_work)      = repmat(Vw, [1, 1, n_th, 1, 1, 1, 1, 1]);
    Pol_8d_gpu(:, :, :, :, :, :, 1, :, j_pf_work) = repmat(Pw, [1, 1, 1, n_th, 1, 1, 1, 1, 1]);
    V_next_f0_2d = reshape(Vw(:, :, 1, :, :, 1, :, 1), [n_a1, n_h, 2, 2, N_z]);
end

%% 5. SUB-MANIFOLD 3: STAGE-2 SCHOOLING / YOUTH (f = 2, f_idx = 3, j = j_f2_max:-1:1)
% Cross-phase expectation linearity (Proposition 1):
%   V_tilde^(2)_{j+1} = (1 - p_23(j)) * V^(2)_{j+1} + p_23(j) * (V^(3)_{j+1} + nu_dyn * log(theta_c'))
P_f2 = P_reg;
P_f2.K_whanau   = FertSpec.K_whanau_jf(:, 3);
P_f2.fert_phase = 2.0;
if fert_mode > 0.5
    P_f2.j_s1_start = J + 2;
    P_f2.j_s1_end   = J + 1;
    P_f2.j_s2_start = 1;
    P_f2.j_s2_end   = J;
end

nd_act = [n_d_5d, n_db_act, 1];
dg_act = [d_g_5d; dg_db_act; 0.0];
phi_dyn_bonus = Backend.ToDevice(reshape(FertSpec.nu_dyn * log(max(1e-4, th_vec)), [1, 1, n_th, 1, 1, 1]));

% Fill inactive high ages j > j_f2_max on f = 2 with launched continuation for complete 8D array hygiene:
if FertSpec.j_f2_max < J
    V_8d_gpu(:, :, :, :, :, 3, :, (FertSpec.j_f2_max+1):J)      = V_8d_gpu(:, :, :, :, :, 4, :, (FertSpec.j_f2_max+1):J);
    Pol_8d_gpu(:, :, :, :, :, :, 3, :, (FertSpec.j_f2_max+1):J) = Pol_8d_gpu(:, :, :, :, :, :, 4, :, (FertSpec.j_f2_max+1):J);
end

if fert_mode <= 0.5
    % In Mode 0, p_23 == 0 on j_s2_start .. j_s2_end-1 and p_23 == 1 at j_s2_end -> single batched call on j_s2_start..j_s2_end!
    j_s2_rng = P_reg.j_s2_start : P_reg.j_s2_end;
    len_s2   = numel(j_s2_rng);
    V_jp1_s2 = reshape(V_8d_gpu(:, :, :, :, :, 4, :, P_reg.j_s2_end + 1), [n_a1, n_h, n_th, 2, 2, N_z]);
    P_sub    = slice_j_params_8d_local(P_f2, j_s2_rng, J);
    vfo_s2   = make_ufhorz_vfo_8d_local(1, apFn_orig, [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, j_s2_rng), [], V_jp1_s2, nd_act, [n_a1, n_h], n_th, 4 * N_z, avail_bytes, Backend);

    [Vs2, Ps2] = ValueFnIter_Case1_FHorz(nd_act, n_a_vec, n_z_vec, len_s2, dg_act, a_g_vec, z_g_vec, pi_z_mat, ReturnFn_3a, P_sub, DiscNames, RF_ParamNames, vfo_s2);
    V_8d_gpu(:, :, :, :, :, 3, :, j_s2_rng)      = reshape(Vs2, [n_a1, n_h, n_th, 2, 2, 1, N_z, len_s2]);
    Pol_8d_gpu(:, :, :, :, :, :, 3, :, j_s2_rng) = reshape(Ps2, [7, n_a1, n_h, n_th, 2, 2, 1, N_z, len_s2]);
else
    j_f2_min = min(FertSpec.j_f2_max, 3);
    for jj = FertSpec.j_f2_max : -1 : j_f2_min
        if jj == J
            V_blend_2 = [];
        else
            p23   = FertSpec.p_23_vec(jj);
            V3_nx = reshape(V_8d_gpu(:, :, :, :, :, 4, :, jj + 1), [n_a1, n_h, n_th, 2, 2, N_z]) + phi_dyn_bonus;
            if p23 >= 1.0 - 1e-14
                V_blend_2 = V3_nx;
            else
                V2_nx     = reshape(V_8d_gpu(:, :, :, :, :, 3, :, jj + 1), [n_a1, n_h, n_th, 2, 2, N_z]);
                V_blend_2 = (1.0 - p23) .* V2_nx + p23 .* V3_nx;
            end
        end
        P_sub  = slice_j_params_8d_local(P_f2, jj, J);
        vfo_s2 = make_ufhorz_vfo_8d_local(1, apFn_orig, [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, jj), [], V_blend_2, nd_act, [n_a1, n_h], n_th, 4 * N_z, avail_bytes, Backend);
        [Vj, Pj] = ValueFnIter_Case1_FHorz(nd_act, n_a_vec, n_z_vec, 1, dg_act, a_g_vec, z_g_vec, pi_z_mat, ReturnFn_3a, P_sub, DiscNames, RF_ParamNames, vfo_s2);
        V_8d_gpu(:, :, :, :, :, 3, :, jj)      = reshape(Vj, [n_a1, n_h, n_th, 2, 2, 1, N_z]);
        Pol_8d_gpu(:, :, :, :, :, :, 3, :, jj) = reshape(Pj, [7, n_a1, n_h, n_th, 2, 2, 1, N_z]);
    end
    if j_f2_min > 1
        V_8d_gpu(:, :, :, :, :, 3, :, 1:(j_f2_min-1))      = repmat(V_8d_gpu(:, :, :, :, :, 3, :, j_f2_min), [1, 1, 1, 1, 1, 1, 1, j_f2_min - 1]);
        Pol_8d_gpu(:, :, :, :, :, :, 3, :, 1:(j_f2_min-1)) = repmat(Pol_8d_gpu(:, :, :, :, :, :, 3, :, j_f2_min), [1, 1, 1, 1, 1, 1, 1, 1, j_f2_min - 1]);
    end
end

%% 6. SUB-MANIFOLD 4: STAGE-1 EARLY CHILDHOOD (f = 1, f_idx = 2, j = j_f1_max:-1:1)
% Cross-phase expectation linearity: V_tilde^(1)_{j+1} = (1 - p_12(j)) * V^(1)_{j+1} + p_12(j) * V^(2)_{j+1}
P_f1 = P_reg;
P_f1.K_whanau   = FertSpec.K_whanau_jf(:, 2);
P_f1.fert_phase = 1.0;
if fert_mode > 0.5
    P_f1.j_s1_start = 1;
    P_f1.j_s1_end   = J;
    P_f1.j_s2_start = J + 2;
    P_f1.j_s2_end   = J + 1;
end

if FertSpec.j_f1_max < J
    V_8d_gpu(:, :, :, :, :, 2, :, (FertSpec.j_f1_max+1):J)      = V_8d_gpu(:, :, :, :, :, 3, :, (FertSpec.j_f1_max+1):J);
    Pol_8d_gpu(:, :, :, :, :, :, 2, :, (FertSpec.j_f1_max+1):J) = Pol_8d_gpu(:, :, :, :, :, :, 3, :, (FertSpec.j_f1_max+1):J);
end

if fert_mode <= 0.5
    j_s1_rng = P_reg.j_s1_start : P_reg.j_s1_end;
    len_s1   = numel(j_s1_rng);
    V_jp1_s1 = reshape(V_8d_gpu(:, :, :, :, :, 3, :, P_reg.j_s2_start), [n_a1, n_h, n_th, 2, 2, N_z]);
    P_sub    = slice_j_params_8d_local(P_f1, j_s1_rng, J);
    vfo_s1   = make_ufhorz_vfo_8d_local(1, apFn_orig, [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, j_s1_rng), [], V_jp1_s1, nd_act, [n_a1, n_h], n_th, 4 * N_z, avail_bytes, Backend);

    [Vs1, Ps1] = ValueFnIter_Case1_FHorz(nd_act, n_a_vec, n_z_vec, len_s1, dg_act, a_g_vec, z_g_vec, pi_z_mat, ReturnFn_3a, P_sub, DiscNames, RF_ParamNames, vfo_s1);
    V_8d_gpu(:, :, :, :, :, 2, :, j_s1_rng)      = reshape(Vs1, [n_a1, n_h, n_th, 2, 2, 1, N_z, len_s1]);
    Pol_8d_gpu(:, :, :, :, :, :, 2, :, j_s1_rng) = reshape(Ps1, [7, n_a1, n_h, n_th, 2, 2, 1, N_z, len_s1]);
else
    j_f1_min = min(FertSpec.j_f1_max, 2);
    for jj = FertSpec.j_f1_max : -1 : j_f1_min
        if jj == J
            V_blend_1 = [];
        else
            p12   = FertSpec.p_12_vec(jj);
            V2_nx = reshape(V_8d_gpu(:, :, :, :, :, 3, :, jj + 1), [n_a1, n_h, n_th, 2, 2, N_z]);
            if p12 >= 1.0 - 1e-14
                V_blend_1 = V2_nx;
            else
                V1_nx     = reshape(V_8d_gpu(:, :, :, :, :, 2, :, jj + 1), [n_a1, n_h, n_th, 2, 2, N_z]);
                V_blend_1 = (1.0 - p12) .* V1_nx + p12 .* V2_nx;
            end
        end
        P_sub  = slice_j_params_8d_local(P_f1, jj, J);
        vfo_s1 = make_ufhorz_vfo_8d_local(1, apFn_orig, [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, jj), [], V_blend_1, nd_act, [n_a1, n_h], n_th, 4 * N_z, avail_bytes, Backend);
        [Vj, Pj] = ValueFnIter_Case1_FHorz(nd_act, n_a_vec, n_z_vec, 1, dg_act, a_g_vec, z_g_vec, pi_z_mat, ReturnFn_3a, P_sub, DiscNames, RF_ParamNames, vfo_s1);
        V_8d_gpu(:, :, :, :, :, 2, :, jj)      = reshape(Vj, [n_a1, n_h, n_th, 2, 2, 1, N_z]);
        Pol_8d_gpu(:, :, :, :, :, :, 2, :, jj) = reshape(Pj, [7, n_a1, n_h, n_th, 2, 2, 1, N_z]);
    end
    if j_f1_min > 1
        V_8d_gpu(:, :, :, :, :, 2, :, 1)      = V_8d_gpu(:, :, :, :, :, 2, :, j_f1_min);
        Pol_8d_gpu(:, :, :, :, :, :, 2, :, 1) = Pol_8d_gpu(:, :, :, :, :, :, 2, :, j_f1_min);
    end
end

%% 7. SUB-MANIFOLD 5: FERTILE PRE-CHILD (f = 0, f_idx = 1, j = j_fec_max:-1:1)
if FertSpec.j_fec_max >= 1
    if fert_mode <= 0.5
        % Mode 0: Exact 3-asset Phase 1 solve on j = 1..j_fec_max so aprimeFn(0, theta_c) matches 7D Phase 1 to 0-ULP!
        j_p1_rng = 1 : FertSpec.j_fec_max;
        len_p1   = numel(j_p1_rng);
        nd_p1    = [n_d_5d(1:2), 1, n_db_act, 1];
        dg_p1    = [d_l_Ih; d_ic0; dg_db_act; 0.0];
        V_jp1_p1 = reshape(V_8d_gpu(:, :, :, :, :, 2, :, P_reg.j_s1_start), [n_a1, n_h, n_th, 2, 2, N_z]);
        P_sub    = slice_j_params_8d_local(P_f0, j_p1_rng, J);
        vfo_p1   = make_ufhorz_vfo_8d_local(1, apFn_orig, [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, j_p1_rng), [], V_jp1_p1, nd_p1, [n_a1, n_h], n_th, 4 * N_z, avail_bytes, Backend);

        [Vp1, Pp1] = ValueFnIter_Case1_FHorz(nd_p1, n_a_vec, n_z_vec, len_p1, dg_p1, a_g_vec, z_g_vec, pi_z_mat, ReturnFn_3a, P_sub, DiscNames, RF_ParamNames, vfo_p1);
        V_8d_gpu(:, :, :, :, :, 1, :, j_p1_rng)      = reshape(Vp1, [n_a1, n_h, n_th, 2, 2, 1, N_z, len_p1]);
        Pol_8d_gpu(:, :, :, :, :, :, 1, :, j_p1_rng) = reshape(Pp1, [7, n_a1, n_h, n_th, 2, 2, 1, N_z, len_p1]);
    else
        % Mode 1: Compact 2-asset [a, h] solve with 8-state local pair [f'=0, f'=1] and 6D state-contingent pi_semiz_az!
        nd_f0       = [n_d_5d(1:2), 1, 2, 2]; % [l, Ih, ic=0, d_bid in {0,1}, d_fert in {0,1}]
        dg_f0       = [d_l_Ih; d_ic0; 0.0; 1.0; 0.0; 1.0];
        semiz_pair  = [semiz_th_grid; 0.0; 1.0];
        pi_th0_dev  = Backend.ToDevice(reshape(permute(FertSpec.pi_th0, [1, 3, 2]), [1, n_h, n_th, 2, 2, 1]));

        for jj = FertSpec.j_fec_max : -1 : 1
            V0_nx = reshape(V_8d_gpu(:, :, 1, :, :, 1, :, jj + 1), [n_a1, n_h, 2, 2, 1, N_z]);
            V1_3a = reshape(V_8d_gpu(:, :, :, :, :, 2, :, jj + 1), [n_a1, n_h, n_th, 2, 2, N_z]);
            % Project Stage-1 continuation over newborn initial skill draw pi_{theta_{c,0}}(k | h', s'_TH):
            V1_bar = reshape(sum(V1_3a .* pi_th0_dev, 3), [n_a1, n_h, 2, 2, 1, N_z]);
            V_pair = cat(5, V0_nx, V1_bar); % [n_a1, n_h, 2, 2, 2, N_z]

            P_sub  = slice_j_params_8d_local(P_f0, jj, J);
            pi_az_j = FertSpec.pi_f0_az(:, :, :, :, :, jj);
            vfo_f0 = make_ufhorz_vfo_8d_local(0, [], [2, 2, 2], 2, semiz_pair, [], pi_az_j, V_pair, nd_f0, [n_a1, n_h], 1, 8 * N_z, avail_bytes, Backend);

            [Vj, Pj] = ValueFnIter_Case1_FHorz(nd_f0, [n_a1, n_h], n_z_vec, 1, dg_f0, a_2d, z_g_vec, pi_z_mat, ReturnFn_2a_f0_pair, P_sub, DiscNames, RF_ParamNames, vfo_f0);
            % Extract f_loc == 1 slice (current f = 0) and replicate across inactive theta_c:
            Vj_f0 = reshape(Vj(:, :, :, :, 1, :), [n_a1, n_h, 1, 2, 2, 1, N_z]);
            Pj_f0 = reshape(Pj(:, :, :, :, :, 1, :), [7, n_a1, n_h, 1, 2, 2, 1, N_z]);
            V_8d_gpu(:, :, :, :, :, 1, :, jj)      = repmat(Vj_f0, [1, 1, n_th, 1, 1, 1, 1]);
            Pol_8d_gpu(:, :, :, :, :, :, 1, :, jj) = repmat(Pj_f0, [1, 1, 1, n_th, 1, 1, 1]);
        end
    end
end

Backend.Sync();
vfi_sec = toc(t_vfi);

V_8d   = double(gather(V_8d_gpu));
Pol_8d = double(gather(Pol_8d_gpu));

%% 8. FORWARD KOLMOGOROV DAG & INTERGENERATIONAL DYNASTY FIXED POINT
jDist_8d = lift_5d_jdist_to_8d_local(double(gather(jDist5D_anchor)), n_a_vec, N_z, a_g_vec, P_reg, FertSpec);

if semiz_mode <= 0.5 || fert_mode <= 0.5 || max_ig_it <= 1
    [StatDist_8d, FertLedger] = StationaryDist_8D_Fertility_DAG(Pol_8d, jDist_8d, n_d_5d, n_a_vec, N_z, J, d_g_5d, a_g_vec, pi_z_mat, P_reg, apFn_orig, FertSpec);
    ig_iters = 1;
else
    for ig_iters = 1:max_ig_it
        [StatDist_8d, FertLedger] = StationaryDist_8D_Fertility_DAG(Pol_8d, jDist_8d, n_d_5d, n_a_vec, N_z, J, d_g_5d, a_g_vec, pi_z_mat, P_reg, apFn_orig, FertSpec);
        jDist_8d_new = update_8d_newborn_dist_local(StatDist_8d, Pol_8d, V_8d, n_a_vec, N_z, a_g_vec, pi_z_mat, Params, P_reg, reg, FertSpec);
        resid_ig     = sum(abs(jDist_8d_new(:) - jDist_8d(:)));
        jDist_8d     = jDist_8d_new;
        if resid_ig < 1e-5
            break;
        end
    end
end

Out8D = struct( ...
    'V',          V_8d, ...
    'Policy',     Pol_8d, ...
    'StatDist',   StatDist_8d, ...
    'jDist',      jDist_8d, ...
    'FertLedger', FertLedger, ...
    'FertSpec',   FertSpec, ...
    'P_reg',      P_reg, ...
    'vfi_sec',    vfi_sec, ...
    'ig_iters',   ig_iters);

end

%% ---- LOCAL HELPERS ----
function vfo = make_ufhorz_vfo_8d_local(is_exp, apFn, n_semiz_vec, l_dsemiz, semiz_grid, pi_semiz_slice, pi_semiz_az_slice, V_Jp1, nd_vec, na1_vec, n_th, N_bothz, avail_bytes, Backend)
N_d_in     = prod(nd_vec(1 : (numel(nd_vec) - l_dsemiz)));
rm_bytes_0 = N_d_in * (prod(na1_vec) ^ 2) * n_th * N_bothz * 8;
rm_bytes_1 = rm_bytes_0 * (prod(n_semiz_vec) / max(1, N_bothz));

if ~isfinite(avail_bytes) || avail_bytes <= 0
    avail_bytes = 8.0e9;
end

if Backend.UseGPU
    budget_bytes = 0.82 * avail_bytes;
    elem_cap_0   = 1.5e9;
    elem_cap_1   = 5.5e9;
    if (2.5 * rm_bytes_0 <= budget_bytes) && (rm_bytes_0 <= elem_cap_0)
        lowmem = 0;
    elseif (2.5 * rm_bytes_1 <= budget_bytes) && (rm_bytes_1 <= elem_cap_1)
        lowmem = 1;
    else
        lowmem = 2;
    end
elseif Backend.IsOctave
    if isempty(pi_semiz_az_slice) && Backend.n_workers > 1
        lowmem = 0;
    elseif (2.5 * rm_bytes_0 <= 0.65 * avail_bytes) && (rm_bytes_0 <= 2.5e9)
        lowmem = 0;
    elseif 2.5 * rm_bytes_1 <= 0.65 * avail_bytes
        lowmem = 1;
    else
        lowmem = 2;
    end
else
    budget_bytes = 0.50 * avail_bytes;
    elem_cap_0   = 2.0e9;
    elem_cap_1   = 4.8e9;
    if (2.5 * rm_bytes_0 <= budget_bytes) && (rm_bytes_0 <= elem_cap_0)
        lowmem = 0;
    elseif (2.5 * rm_bytes_1 <= budget_bytes) && (rm_bytes_1 <= elem_cap_1)
        lowmem = 1;
    else
        lowmem = 2;
    end
end

vfo = struct();
vfo.verbose         = 0;
vfo.experienceasset = is_exp;
if is_exp == 1
    vfo.aprimeFn = apFn;
end
vfo.n_semiz    = n_semiz_vec;
vfo.l_dsemiz   = l_dsemiz;
vfo.semiz_grid = semiz_grid;
vfo.lowmemory  = lowmem;
vfo.parallel   = 1 + double(Backend.UseGPU);

len_j_loc = max(1, max(size(pi_semiz_slice, 4), size(pi_semiz_az_slice, 6)));
sz_gv     = CreateGridvals(n_semiz_vec, semiz_grid(:), 1);
vfo.alreadygridvals_semiexo = 1;
vfo.semiz_gridvals_J        = Backend.ToDevice(repmat(sz_gv, [1, 1, len_j_loc]));
if ~isempty(pi_semiz_az_slice)
    vfo.pi_semiz_az = pi_semiz_az_slice;
    vfo.pi_semiz_J  = [];
elseif ~isempty(pi_semiz_slice)
    N_sz_loc  = prod(n_semiz_vec);
    N_dsz_loc = prod(nd_vec((numel(nd_vec) - l_dsemiz + 1) : end));
    vfo.pi_semiz_J = Backend.ToDevice(reshape(pi_semiz_slice, [N_sz_loc, N_sz_loc, N_dsz_loc, size(pi_semiz_slice, 4)]));
end

if ~isempty(V_Jp1)
    vfo.V_Jplus1 = Backend.ToDevice(V_Jp1);
end
end

function P_sub = slice_j_params_8d_local(P_reg, j_range, J)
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

function P_reg = unpack_region_params_8d_local(Params, hh_type)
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

function jDist_8d = lift_5d_jdist_to_8d_local(jDist_5d, n_a_vec, N_z, a_g, P_reg, FertSpec)
n_a1 = n_a_vec(1); n_h = n_a_vec(2); n_th = n_a_vec(3);
a_v  = a_g(1 : n_a1);
h_v  = a_g(n_a1 + 1 : n_a1 + n_h);
Q_k  = P_reg.Q_reg;

if FertSpec.SemizMode <= 0.5
    w_th     = reshape([0.88, 0.06; 0.055, 0.005], [1, 1, 1, 2, 2, 1]);
    jDist_7d = reshape(jDist_5d, [n_a1, n_h, n_th, 1, 1, N_z]) .* w_th;
else
    p_own_a  = reshape(0.03 + 0.32 ./ (1.0 + exp(-(a_v - 0.35 * Q_k) ./ max(0.05, 0.12 * Q_k))), [n_a1, 1, 1]);
    p_imp_h  = reshape(0.04 + 0.06 .* max(0.0, (1.45 - h_v) ./ 1.00), [1, n_h, 1]);
    P_ten    = cat(4, 1.0 - p_own_a, p_own_a);
    P_hlth   = cat(5, 1.0 - p_imp_h, p_imp_h);
    W_joint  = P_ten .* P_hlth;
    jDist_7d = reshape(jDist_5d, [n_a1, n_h, n_th, 1, 1, N_z]) .* reshape(W_joint, [n_a1, n_h, 1, 2, 2, 1]);
end
jDist_7d = jDist_7d / sum(jDist_7d(:));

jDist_8d = zeros(n_a1, n_h, n_th, 2, 2, 4, N_z);
if FertSpec.FertMode <= 0.5
    f1_idx = FertSpec.f_det_vec(1) + 1;
    jDist_8d(:, :, :, :, :, f1_idx, :) = reshape(jDist_7d, [n_a1, n_h, n_th, 2, 2, 1, N_z]);
else
    % At age 20 (j = 1), cohorts enter in Pre-Child f = 0 (collapse dummy theta_c mass onto k0_idx so 2-asset f=0 marginal is exact):
    j7_ah = sum(jDist_7d, 3); % [n_a1, n_h, 1, 2, 2, N_z]
    jDist_8d(:, :, FertSpec.k0_idx, :, :, 1, :) = reshape(j7_ah, [n_a1, n_h, 1, 2, 2, 1, N_z]);
end
jDist_8d = jDist_8d / sum(jDist_8d(:));
end

function jDist_8d_new = update_8d_newborn_dist_local(StatDist_8d, Pol_8d, V_8d, n_a_vec, N_z, a_g, pi_z, Params, P_reg, reg, FertSpec)
hh_type = ['HH_', reg];
n_a1 = n_a_vec(1); n_h = n_a_vec(2); n_th = n_a_vec(3);
J    = P_reg.J;

marg_sz = sum(sum(sum(StatDist_8d, 4), 5), 6);
D_5d    = reshape(marg_sz, [n_a1, n_h, n_th, N_z, J]);

w_sz   = StatDist_8d ./ max(1e-15, marg_sz);
Pol_5d = ones(5, n_a1, n_h, n_th, N_z, J);
ap_8d  = reshape(Pol_8d(6, :, :, :, :, :, :, :, :), [n_a1, n_h, n_th, 2, 2, 4, N_z, J]);
ap_avg = sum(sum(sum(ap_8d .* w_sz, 4), 5), 6);
Pol_5d(4, :, :, :, :, :) = reshape(round(ap_avg), [1, n_a1, n_h, n_th, N_z, J]);

V_avg = sum(sum(sum(V_8d .* w_sz, 4), 5), 6);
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
    if isfield(Params, 'Regions') && any(strcmp(Params.Regions, reg))
        reg_idx = find(strcmp(Params.Regions, reg), 1);
    else
        reg_idx = find(strcmp(fieldnames(Params.Q_reg), hh_type), 1);
    end
    P_single.u_target_4x5 = [0.0, Params.u_target_4x5(reg_idx, end)];
end

[jDist_5d_struct, ~] = Build_IntergenTransitionMatrix( ...
    SD_wrap, PL_wrap, V_wrap, nd_wrap, na_wrap, nz_wrap, dg_wrap, ag_wrap, zg_wrap, pz_wrap, P_single, {reg});

jDist_8d_new = lift_5d_jdist_to_8d_local(jDist_5d_struct.(hh_type), n_a_vec, N_z, a_g, P_reg, FertSpec);
end
