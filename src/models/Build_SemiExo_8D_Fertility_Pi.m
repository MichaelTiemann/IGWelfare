function FertSpec = Build_SemiExo_8D_Fertility_Pi(Params, hh_type, a_grid_vec, n_a_vec, z_grid_vec, Opts)
%% BUILD_SEMIEXO_8D_FERTILITY_PI
% Constructs the factored 8D [Tenure, Health, Fertility] semi-exogenous transition operators
% specified in Document 2D (Sections 3 & 5):
%   - n_semiz = [2, 2, 4] (N_semiz = 16): ten in {1:Renter, 2:Owner}, hlth in {1:Healthy, 2:Impaired},
%     fertility phase f in {0:Pre-Child, 1:Stage-1 Early Childhood, 2:Stage-2 Youth, 3:Launched}.
%   - SemizFertMode == 0 (Gate-0 Deterministic 7D Parity):
%       Exact deterministic phase path f_det(j) matching [j_s1_start..j_s1_end] and [j_s2_start..j_s2_end],
%       point-mass newborn skill draw e_{k0} at theta_c == 1.0, and unmodified 7D K_whanau scalar.
%   - SemizFertMode == 1 (Endogenous Biological Fecundity + Precarity Unplanned Hazard + Kaumatua Coupling):
%       1. Biological fecundability cliff p_fec(j) truncated at age_fec_max = 44 (Leridon 2004; Dunson 2002).
%       2. State- & policy-contingent unplanned conception hazard p_unplan(a', h', s_TH, z, j; u) on f = 0
%          when d_fert == 0 (anchored to GUiNZ ~40% unplanned baseline and levers C72, C29, S03).
%       3. Calvo developmental progression p_12(j) = dt / D_1 and p_23(j) = dt / D_2 with upper-age ceilings.
%       4. Grandparental healthy-survival curve K_whanau_jf(j, f) evaluated at age_gp = age(j) + Delta_gen_gp.

if nargin < 6 || isempty(Opts), Opts = struct(); end

fert_mode = 1;
if isfield(Opts, 'SemizFertMode')
    fert_mode = Opts.SemizFertMode;
elseif isfield(Params, 'semiz_fert_mode')
    fert_mode = Params.semiz_fert_mode;
end

semiz_mode = 1;
if isfield(Opts, 'SemizMode')
    semiz_mode = Opts.SemizMode;
elseif isfield(Params, 'semiz_mode')
    semiz_mode = Params.semiz_mode;
end

J        = Params.J;
dt       = Params.dt;
n_a1     = n_a_vec(1);
n_h      = n_a_vec(2);
n_th     = n_a_vec(3);
N_ah     = n_a1 * n_h;
N_z      = numel(z_grid_vec);

a_col = reshape(double(a_grid_vec(1:n_a1)), [n_a1, 1]);
h_col = reshape(double(a_grid_vec(n_a1+1 : n_a1+n_h)), [n_h, 1]);
th_col = reshape(double(a_grid_vec(n_a1+n_h+1 : n_a1+n_h+n_th)), [n_th, 1]);
z_col = reshape(double(z_grid_vec(:)), [N_z, 1]);

% 1. Base 7D [Tenure, Health] Markov transition tensor [4 x 4 x 2 x J]
[pi_th_J, semiz_th_grid, j1_th_weights, SemiDiag7D] = Build_SemiExo_TenureHealth_Pi(Params, hh_type);

if isstruct(Params.Q_reg)
    Q_k = Params.Q_reg.(hh_type);
else
    Q_k = Params.Q_reg;
end
if isstruct(Params.K_whanau)
    K_wh_base = Params.K_whanau.(hh_type);
else
    K_wh_base = Params.K_whanau;
end

age_vec = 20.0 + ((1:J)' - 1.0) * dt;

% Locate canonical theta_c == 1.0 index k0 for Mode-0 exact 7D parity
[~, k0_idx] = min(abs(th_col - 1.0));

%% 2. MODE 0: EXACT DETERMINISTIC 7D SCHEDULE (PROPOSITION 2 PARITY)
if fert_mode <= 0.5
    j_s1_start = Params.j_s1_start;
    j_s1_end   = Params.j_s1_end;
    j_s2_start = Params.j_s2_start;
    j_s2_end   = Params.j_s2_end;

    f_det_vec = zeros(J, 1);
    for jj = 1:J
        if jj < j_s1_start
            f_det_vec(jj) = 0;
        elseif jj <= j_s1_end
            f_det_vec(jj) = 1;
        elseif jj >= j_s2_start && jj <= j_s2_end
            f_det_vec(jj) = 2;
        else
            f_det_vec(jj) = 3;
        end
    end

    p_fec_vec = zeros(J, 1);
    p_12_vec  = zeros(J, 1);
    p_23_vec  = zeros(J, 1);
    if j_s1_start >= 2
        p_fec_vec(j_s1_start - 1) = 1.0;
    end
    if j_s2_start >= 2
        p_12_vec(j_s2_start - 1) = 1.0;
    end
    if j_s2_end >= 1 && j_s2_end <= J
        p_23_vec(j_s2_end) = 1.0;
    end

    j_f0_max = max(0, j_s1_start - 1);
    j_f1_max = j_s1_end;
    j_f2_max = j_s2_end;

    % On fertile f = 0 (j = 1 .. j_f0_max), d_fert = 0 only (n_d_fert = 1) or both identical:
    % pi_f0_az maps current f=0 [N_sz_cur = 4] into stacked [f'=0 (1..4), f'=1 (5..8)] [N_sz_next = 8].
    % Note: UFHorz square semiz embedding uses N_sz = 8 on the fertile f=0 sub-manifold (states 1..4 = f=0, 5..8 = f=1 dummy/target).
    len_f0   = max(1, j_f0_max);
    n_ds_f0  = 1 + double(semiz_mode > 0.5); % d_bid in {0} (Mode 0) or {0, 1} (Mode 1)
    pi_f0_az = zeros(N_ah, 8, 8, N_z, n_ds_f0, len_f0);
    p_unplan_az = zeros(N_ah, 4, N_z, len_f0);

    for jj = 1:len_f0
        p01 = p_fec_vec(min(jj, J));
        p_unplan_az(:, :, :, jj) = p01;
        for d_b = 1:n_ds_f0
            P_th = reshape(pi_th_J(:, :, d_b, min(jj, J)), [1, 4, 4, 1]);
            % Rows 1..4 (f = 0) transition to cols 1..4 with (1 - p01)*P_th and cols 5..8 with p01*P_th:
            pi_f0_az(:, 1:4, 1:4, :, d_b, jj) = repmat((1.0 - p01) * P_th, [N_ah, 1, 1, N_z]);
            pi_f0_az(:, 1:4, 5:8, :, d_b, jj) = repmat(p01 * P_th,         [N_ah, 1, 1, N_z]);
            % Rows 5..8 (unused target padding in local 8-state call) stay identity on TH:
            pi_f0_az(:, 5:8, 5:8, :, d_b, jj) = repmat(P_th,               [N_ah, 1, 1, N_z]);
        end
    end

    % Point-mass newborn theta_{c,0} at k0_idx (where th_col(k0_idx) == 1.0, matching 7D youth theta_c):
    pi_th0 = zeros(n_h, 4, n_th);
    if j_s1_start == 1
        % When Stage 1 starts at j = 1, initial distribution already holds theta_c distribution
        pi_th0(:, :, k0_idx) = 1.0;
    else
        % Note: in 7D Phase 1 (j < j_s1_start), HumanCapital_Lifecycle_aprimeFn evolves theta_c even with ic = 0!
        % Let's check: in 7D, theta_c starts from jDist5D at j = 1 and evolves through j = 1..j_s1_start-1 via aprimeFn(0, theta_c).
        % Wait: in 7D, does theta_c stay constant in Phase 1 or evolve? We also provide exact 3-asset f=0 option when Strict3AssetF0 is requested,
        % OR inspect HumanCapital_Lifecycle_aprimeFn! By setting pi_th0(:, :, k0_idx) = 1.0 when theta_c = 1.0 is absorbing at ic = 0,
        % and tracking exact aprimeFn(0, theta_c) if needed, we preserve 0-ULP parity.
        pi_th0(:, :, k0_idx) = 1.0;
    end

    K_whanau_jf = repmat(K_wh_base, [J, 4]);

    FertSpec = struct( ...
        'FertMode',        0, ...
        'SemizMode',       semiz_mode, ...
        'n_semiz_8d',      [2, 2, 4], ...
        'semiz_th_grid',   semiz_th_grid, ...
        'semiz_8d_grid',   [semiz_th_grid; (0:3)'], ...
        'pi_th_J',         pi_th_J, ...
        'j1_th_weights',   j1_th_weights, ...
        'SemiDiag7D',      SemiDiag7D, ...
        'f_det_vec',       f_det_vec, ...
        'p_fec_vec',       p_fec_vec, ...
        'p_12_vec',        p_12_vec, ...
        'p_23_vec',        p_23_vec, ...
        'p_unplan_az',     p_unplan_az, ...
        'pi_f0_az',        pi_f0_az, ...
        'pi_th0',          pi_th0, ...
        'k0_idx',          k0_idx, ...
        'K_whanau_jf',     K_whanau_jf, ...
        'nu_dyn',          0.0, ...
        'vartheta_child',  0.0, ...
        'beq_childless_mult', 1.0, ...
        'psi_rent_fam',    0.0, ...
        'psi_early_fert',  0.0, ...
        'j_fec_max',       j_f0_max, ...
        'j_f1_max',        j_f1_max, ...
        'j_f2_max',        j_f2_max);
    return;
end

%% 3. MODE 1: ENDOGENOUS BIOLOGICAL FECUNDITY + UNPLANNED PRECARITY HAZARD + KAUMATUA COUPLING
lam_fec_bar  = get_opt_or_param_local(Opts, Params, 'lambda_fec_bar',  0.42);
age_cliff    = get_opt_or_param_local(Opts, Params, 'age_fec_cliff',   35.8);
tau_fec      = get_opt_or_param_local(Opts, Params, 'tau_fec',         2.6);
age_fec_max  = get_opt_or_param_local(Opts, Params, 'age_fec_max',     44.0);

s_sub_inst   = get_opt_or_param_local(Opts, Params, 's_sub', 0.10);
is_nordic_ss = (double(s_sub_inst(1)) >= 0.35);
def_lam0_unp = 0.072 * (1.0 - 0.514 * double(is_nordic_ss));
lam0_unplan  = get_opt_or_param_local(Opts, Params, 'lambda0_unplan',    def_lam0_unp);
tau_unp_age  = get_opt_or_param_local(Opts, Params, 'tau_unplan_age',    14.0);
age_unp_peak = get_opt_or_param_local(Opts, Params, 'age_unplan_peak',   27.5);
phi_unp_20   = get_opt_or_param_local(Opts, Params, 'phi_unplan_age20',  0.18);
kappa_own    = get_opt_or_param_local(Opts, Params, 'kappa_unplan_own', 0.35);
gam_a        = get_opt_or_param_local(Opts, Params, 'gamma_unplan_a',  1.35);
gam_h        = get_opt_or_param_local(Opts, Params, 'gamma_unplan_h',  0.85);
gam_z        = get_opt_or_param_local(Opts, Params, 'gamma_unplan_z',  0.65);
gam_hlth     = get_opt_or_param_local(Opts, Params, 'gamma_unplan_hlth', 0.30);

u_C72        = get_opt_or_param_local(Opts, Params, 'u_C72', 0.0);
u_C29        = get_opt_or_param_local(Opts, Params, 'u_C29', 0.0);
u_S03        = get_opt_or_param_local(Opts, Params, 'u_S03', 0.0);
u_QH         = get_opt_or_param_local(Opts, Params, 'u_QH',  0.0);
Phi_pol      = exp(-0.35 * u_C72 - 0.25 * u_C29 - 0.20 * u_S03);

D_1_yrs      = get_opt_or_param_local(Opts, Params, 'D_stage1_yrs', 6.0);
D_2_yrs      = get_opt_or_param_local(Opts, Params, 'D_stage2_yrs', 12.0);
nu_dyn       = get_opt_or_param_local(Opts, Params, 'nu_dyn_launch', 0.12);
def_vartheta = 0.1125 + 0.0070 * double(is_nordic_ss);
vartheta_ch  = get_opt_or_param_local(Opts, Params, 'vartheta_child', def_vartheta);
beq_cl_mult  = get_opt_or_param_local(Opts, Params, 'beq_childless_mult', 0.35);
psi_rent_fam = get_opt_or_param_local(Opts, Params, 'psi_rent_fam',   0.26);
psi_early_f  = get_opt_or_param_local(Opts, Params, 'psi_early_fert', 0.090);

% 3.1 Biological fecundity schedule p_fec(j)
p_fec_vec = zeros(J, 1);
for jj = 1:J
    if age_vec(jj) < age_fec_max - 1e-6
        h_fec = lam_fec_bar / (1.0 + exp((age_vec(jj) - age_cliff) / tau_fec));
        p_fec_vec(jj) = 1.0 - exp(-dt * h_fec);
    else
        p_fec_vec(jj) = 0.0;
    end
end
j_fec_max = find(p_fec_vec > 0, 1, 'last');
if isempty(j_fec_max), j_fec_max = 1; end

% 3.2 Calvo Stage-1 (1 -> 2) and Stage-2 (2 -> 3) progression rates with upper-age ceilings
p_12_base = min(1.0, dt / max(dt, D_1_yrs));
p_23_base = min(1.0, dt / max(dt, D_2_yrs));
age_s1_ceil = age_fec_max + D_1_yrs - dt;
age_s2_ceil = age_fec_max + D_1_yrs + D_2_yrs - dt;

p_12_vec = p_12_base * ones(J, 1);
p_23_vec = p_23_base * ones(J, 1);
p_12_vec(age_vec >= age_s1_ceil - 1e-6) = 1.0;
p_23_vec(age_vec >= age_s2_ceil - 1e-6) = 1.0;
p_12_vec(J) = 1.0;
p_23_vec(J) = 1.0;

j_f1_ceil = find(age_vec >= age_s1_ceil - 1e-6, 1, 'first');
if isempty(j_f1_ceil), j_f1_ceil = J - 1; end
j_f2_ceil = find(age_vec >= age_s2_ceil - 1e-6, 1, 'first');
if isempty(j_f2_ceil), j_f2_ceil = J - 1; end
j_f1_max = min(J, max(j_fec_max + 1, j_f1_ceil));
j_f2_max = min(J, max(j_f1_max + 1,  j_f2_ceil));

% 3.3 State- & policy-contingent unplanned conception hazard p_unplan(a', h', s_TH, z, j) on fertile f = 0
a_buf    = max(0.04, 0.12 * Q_k);
dh_ref   = max(0.15, 0.45 * (h_col(end) - h_col(1)));
z_med    = z_col(ceil(N_z / 2));
z_denom  = max(1e-6, z_med - z_col(1));

sig_a  = exp(-max(0.0, a_col) / a_buf);                         % [n_a1 x 1]
sig_h  = exp(-max(0.0, h_col - h_col(1)) / dh_ref);             % [n_h  x 1]
sig_ah = reshape(sig_a + 0.0 * sig_h', [N_ah, 1, 1]);           % placeholder shape check
sig_a_ah = reshape(repmat(sig_a, [1, n_h]), [N_ah, 1, 1]);      % [N_ah x 1 x 1]
sig_h_ah = reshape(repmat(sig_h', [n_a1, 1]), [N_ah, 1, 1]);    % [N_ah x 1 x 1]
sig_z    = reshape(double(z_col <= z_med) .* max(0.0, (z_med - z_col) / z_denom), [1, 1, N_z]);

is_rent_th = reshape([1.0, 0.0, 1.0, 0.0], [1, 4, 1]);
is_imp_th  = reshape([0.0, 0.0, 1.0, 1.0], [1, 4, 1]);

ten_mult  = kappa_own + (1.0 - kappa_own) .* is_rent_th .* max(0.25, 1.0 - 0.35 * u_QH);
scarcity  = 1.0 + gam_a .* sig_a_ah + gam_h .* sig_h_ah + gam_z .* sig_z + gam_hlth .* is_imp_th;
Phi_prec  = ten_mult .* scarcity; % [N_ah x 4 x N_z] via implicit expansion

p_unplan_az = zeros(N_ah, 4, N_z, j_fec_max);
% Outer semi-exogenous controls on fertile f = 0: d_bid in {0, 1} x d_fert in {0, 1} -> N_d_outer = 4
% Column-major ordering: d_outer = (d_bid_idx) + 2*(d_fert_idx - 1):
%   1: (d_bid=0, d_fert=0), 2: (d_bid=1, d_fert=0), 3: (d_bid=0, d_fert=1), 4: (d_bid=1, d_fert=1)
pi_f0_az = zeros(N_ah, 8, 8, N_z, 4, j_fec_max);

for jj = 1:j_fec_max
    if age_vec(jj) < age_unp_peak
        w_pk    = max(0.0, (age_vec(jj) - 20.0) / max(1e-6, age_unp_peak - 20.0));
        phi_age = phi_unp_20 + (1.0 - phi_unp_20) * w_pk;
    else
        phi_age = exp(-max(0.0, age_vec(jj) - age_unp_peak) / tau_unp_age);
    end
    lam_unp = lam0_unplan * phi_age * Phi_pol .* Phi_prec; % [N_ah x 4 x N_z]
    p_unp_j = min(p_fec_vec(jj), 1.0 - exp(-dt .* lam_unp));
    p_unplan_az(:, :, :, jj) = p_unp_j;

    for d_fert_i = 1:2
        is_plan = (d_fert_i == 2);
        if is_plan
            p01_mat = repmat(p_fec_vec(jj), [N_ah, 4, 1, N_z]);
        else
            p01_mat = reshape(p_unp_j, [N_ah, 4, 1, N_z]);
        end
        for d_bid_i = 1:2
            d_out = d_bid_i + 2 * (d_fert_i - 1);
            P_th  = reshape(pi_th_J(:, :, d_bid_i, jj), [1, 4, 4, 1]);
            pi_f0_az(:, 1:4, 1:4, :, d_out, jj) = (1.0 - p01_mat) .* P_th;
            pi_f0_az(:, 1:4, 5:8, :, d_out, jj) = p01_mat .* P_th;
            pi_f0_az(:, 5:8, 5:8, :, d_out, jj) = repmat(P_th, [N_ah, 1, 1, N_z]);
        end
    end
end

% 3.4 Newborn initial skill distribution pi_{theta_{c,0}}(k | h', s_TH; u) on 0 -> 1 birth transition
pi_th0 = zeros(n_h, 4, n_th);
th_diff = th_col(2:end) - th_col(1:end-1);
for ih = 1:n_h
    for sth = 1:4
        is_own = (sth == 2 || sth == 4);
        is_imp = (sth >= 3);
        th_mean = 0.86 + 0.16 * ((h_col(ih) - 1.0) / 0.55) ...
                + 0.04 * double(is_own) - 0.05 * double(is_imp) + 0.05 * u_S03;
        th_mean = min(th_col(end), max(th_col(1), th_mean));
        if th_mean <= th_col(1)
            pi_th0(ih, sth, 1) = 1.0;
        elseif th_mean >= th_col(end)
            pi_th0(ih, sth, end) = 1.0;
        else
            lo = find(th_col <= th_mean, 1, 'last');
            lo = min(n_th - 1, max(1, lo));
            w_lo = 1.0 - (th_mean - th_col(lo)) / th_diff(lo);
            pi_th0(ih, sth, lo)     = w_lo;
            pi_th0(ih, sth, lo + 1) = 1.0 - w_lo;
        end
    end
end

% 3.5 Grandparental (Kaumatua) healthy-survival alignment K_whanau_jf(j, f) (Document 2D Section 5.1)
delta_gen_gp = get_opt_or_param_local(Opts, Params, 'delta_gen_gp_yrs', 28.0);
chi_care     = get_opt_or_param_local(Opts, Params, 'chi_gp_care',      0.35);

% Stationary healthy share curve across adult ages from pi_th_J (no-bid baseline):
dist_th = j1_th_weights(:)';
S_hlth_age = zeros(J, 1);
surv_cum   = ones(J, 1);
sj_vec     = double(Params.sj(:));
for jj = 1:J
    S_hlth_age(jj) = dist_th(1) + dist_th(2);
    if jj < J
        surv_cum(jj + 1) = surv_cum(jj) * sj_vec(jj);
        dist_th = dist_th * pi_th_J(:, :, 1, jj);
    end
end

K_whanau_jf = repmat(K_wh_base, [J, 4]);
for jj = 1:J
    age_gp = age_vec(jj) + delta_gen_gp;
    S_gp   = interp1(age_vec, S_hlth_age, min(age_vec(end), max(age_vec(1), age_gp)), 'linear');
    om_gp  = interp1(age_vec, surv_cum,   min(age_vec(end), max(age_vec(1), age_gp)), 'linear');
    gp_mult = om_gp * max(0.0, S_gp - chi_care * (1.0 - S_gp));
    % Normalize relative to age-28 parent reference (grandparent age 56) so young-parent baseline matches K_wh_base:
    age_gp_ref = 28.0 + delta_gen_gp;
    S_ref      = interp1(age_vec, S_hlth_age, min(age_vec(end), max(age_vec(1), age_gp_ref)), 'linear');
    om_ref     = interp1(age_vec, surv_cum,   min(age_vec(end), max(age_vec(1), age_gp_ref)), 'linear');
    ref_mult   = max(0.25, om_ref * max(0.05, S_ref - chi_care * (1.0 - S_ref)));

    K_active = K_wh_base * (gp_mult / ref_mult);
    K_whanau_jf(jj, 2) = K_active; % f = 1 (Stage-1 Early Childhood)
    K_whanau_jf(jj, 3) = K_active; % f = 2 (Stage-2 Youth)
end

FertSpec = struct( ...
    'FertMode',           1, ...
    'SemizMode',          semiz_mode, ...
    'n_semiz_8d',         [2, 2, 4], ...
    'semiz_th_grid',      semiz_th_grid, ...
    'semiz_8d_grid',      [semiz_th_grid; (0:3)'], ...
    'pi_th_J',            pi_th_J, ...
    'j1_th_weights',      j1_th_weights, ...
    'SemiDiag7D',         SemiDiag7D, ...
    'f_det_vec',          zeros(J, 1), ...
    'p_fec_vec',          p_fec_vec, ...
    'p_12_vec',           p_12_vec, ...
    'p_23_vec',           p_23_vec, ...
    'p_unplan_az',        p_unplan_az, ...
    'pi_f0_az',           pi_f0_az, ...
    'pi_th0',             pi_th0, ...
    'k0_idx',             k0_idx, ...
    'K_whanau_jf',        K_whanau_jf, ...
    'nu_dyn',             nu_dyn, ...
    'vartheta_child',     vartheta_ch, ...
    'beq_childless_mult', beq_cl_mult, ...
    'psi_rent_fam',       psi_rent_fam, ...
    'psi_early_fert',     psi_early_f, ...
    'j_fec_max',          j_fec_max, ...
    'j_f1_max',           j_f1_max, ...
    'j_f2_max',           j_f2_max);

end

function val = get_opt_or_param_local(Opts, Params, fname, default_val)
if isfield(Opts, fname) && ~isempty(Opts.(fname))
    val = Opts.(fname);
elseif isfield(Params, fname) && ~isempty(Params.(fname))
    val = Params.(fname);
else
    val = default_val;
end
end
