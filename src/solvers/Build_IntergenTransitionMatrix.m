function [jequaloneDist_new, Diag] = Build_IntergenTransitionMatrix( ...
    StationaryDist, Policy, V, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, Params, Regions, Params_Mig)
%% CANONICAL 4-REGION + ABROAD INTERGENERATIONAL TRANSITION MATRIX (100% GPU-VECTORIZED)
% File: Build_IntergenTransitionMatrix.m
% Canonical 5D Experience-Asset [a, h, theta_c, z, j] intergenerational & 4x5 migration operator.

if nargin < 13 || isempty(Params_Mig)
    w_ext_def = Params.w_External;
    Q_ext_def = Params.Q_External;
    nmig_def  = Params.Target_NetMig_Rate;
    Params_Mig.w_Abroad         = w_ext_def; % External benchmark skill wage (from DataSpec)
    Params_Mig.Q_Abroad         = Q_ext_def; % External house price benchmark (from DataSpec)
    Params_Mig.kappa_emig       = 0.14;      % Fixed international moving cost
    Params_Mig.tau_home_amenity = 0.85;      % Whanau / native home-attachment amenity
    Params_Mig.varrho_gumbel    = 0.85;      % Gumbel taste shock scale parameter
    Params_Mig.Target_NetMig    = nmig_def;  % Net migration rate target (from DataSpec)
    Params_Mig.nu_retention     = 0.40;  % Social cohesion elasticity wrt native retention
    Params_Mig.nu_churn         = 0.35;  % Social cohesion penalty wrt migration churn
    Params_Mig.gamma_proximity  = 0.45;  % Parental utility weight on children staying in NZ
    Params_Mig.gamma_thrive     = 0.35;  % Parental utility weight on children thriving
end

N_reg    = length(Regions);
gender_igen_on = (isstruct(Policy) && isfield(Policy, 'GenderPType') && isstruct(Policy.GenderPType) && ...
                  isfield(Policy.GenderPType, 'Enabled') && logical(Policy.GenderPType.Enabled)) || ...
                 (isfield(Params, 'Enable_Gender_PType') && logical(Params.Enable_Gender_PType) && ...
                  isfield(V, ['HH_', Regions{1}, '_F']) && isfield(Policy, ['HH_', Regions{1}, '_F']));
if gender_igen_on
    [jequaloneDist_new, Diag] = build_intergen_gender_dispatch( ...
        StationaryDist, Policy, V, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, Params, Regions, Params_Mig);
    return;
end
ref_type = ['HH_', Regions{1}];
n_a_vec  = n_a.(ref_type);
assert(numel(n_a_vec) == 3, ...
    'IGWelfare:Require5DGrid', 'Build_IntergenTransitionMatrix requires canonical 5D household grids [n_a1, n_h, n_thetac].');
n_a1   = n_a_vec(1);
n_h    = n_a_vec(2);
n_th   = n_a_vec(3);
th_vec = double(gather(a_grid.(ref_type)(n_a1+n_h+1 : end)));
n_z1   = prod(n_z.(ref_type));

a_vec  = double(gather(a_grid.(ref_type)(1 : n_a1)));
h_vec  = double(gather(a_grid.(ref_type)(n_a1+1 : n_a1+n_h)));

if ~isfield(Params, 'G_ece') && isfield(Params, 'G_ece_stage1')
    Params.G_ece = Params.G_ece_stage1;
end
if ~isfield(Params, 'rho_hc_ig'),   Params.rho_hc_ig   = 0.40; end
if ~isfield(Params, 'gamma_ic'),    Params.gamma_ic    = 0.35; end
if ~isfield(Params, 'sigma_hc_ig'), Params.sigma_hc_ig = 0.24; end

% Extract Regional Extended Family / Whanau Network Intensity K_whanau(k) in [0, 1]:
K_base_vec = Params.K_whanau_base_vec; % Canonical SS0 baseline [Rural, Small, Large, Auckland]
K_reg_vec  = K_base_vec;
for r_i = 1:N_reg
    f_name = ['HH_', Regions{r_i}];
    if isfield(Params.K_whanau_base, f_name), K_base_vec(r_i) = Params.K_whanau_base.(f_name); end
    if isfield(Params.K_whanau, f_name),      K_reg_vec(r_i)  = Params.K_whanau.(f_name);      end
end

% Precompute sub-grid cell spans [n_a1 x 1] and threshold vector tau_cuts [1 x 4]:
a_dbl    = double(a_vec(:));
da_span  = [max(1e-6, a_dbl(2) - a_dbl(1)); diff(a_dbl)];
a_prev   = a_dbl - da_span;
tau_cuts = [0.025, 0.050, 0.080, 0.160]; % [1: Extreme, 2: Severe DEP-17, 3: Hardship, 4: AHC-50]

retire_j  = min(Params.J, max(1, round(Params.Jr))) : Params.J;
mort_5D   = reshape(1 - double(gather(Params.sj(retire_j))), [1, 1, 1, 1, length(retire_j)]);

NewbornDist_PreMig  = struct();
raw_launch_mass_vec = zeros(N_reg, 1);
reg_skill_drift     = Params.reg_skill_drift; % Canonical regional launch skill drift from Configure_TimeGrid_Params

%% STAGE 1 & 2 (100% GPU-VECTORIZED): SKILL FORMATION (Q_h) & PROPERTY BEQUESTS (Q_a)
for r_idx = 1:N_reg
    reg     = Regions{r_idx};
    hh_type = ['HH_', reg];
    K_reg   = min(1.0, max(0.0, K_reg_vec(r_idx)));
    dK_reg  = K_reg - K_base_vec(r_idx);

    Dist_raw = double(gather(StationaryDist.(hh_type)));
    Pol_ref  = Policy.(hh_type);
    if ndims(Pol_ref) == 6 && size(Pol_ref, 1) >= 4 && size(Pol_ref, 6) == Params.J
        ap_ret_raw = double(gather(Pol_ref(4, :, :, :, :, retire_j)));
    else
        Pol_all_c  = reshape(double(gather(Pol_ref)), [size(Pol_ref, 1), n_a1, n_h, n_th, n_z1, Params.J]);
        ap_ret_raw = Pol_all_c(4, :, :, :, :, retire_j);
    end
    Q_house  = Params.Q_reg.(hh_type);
    Q_base   = Q_house;
    if isfield(Params, 'Q_reg_base') && isfield(Params.Q_reg_base, hh_type)
        Q_base = Params.Q_reg_base.(hh_type);
    end

    % Vectorized [n_a1 x 4] sub-grid cell weights & [n_a1 x 1] Waring-buffered crowding penalty:
    W_cell    = min(1.0, max(0.0, (Q_house .* tau_cuts - a_prev) ./ da_span));
    crowd_pen = 0.08 * log(max(1.0, Q_house)) * ...
                [max(0.55, 1.0 - 0.25 * dK_reg); ...
                 0.35 * max(0.30, 0.72 - 0.55 * K_reg * ((Q_base / max(0.5, Q_house)) ^ 0.25))];
    crowd_1D  = [W_cell(:, 3), W_cell(:, 4) - W_cell(:, 3)] * crowd_pen; % [n_a1 x 1]

    Dist_5D   = reshape(Dist_raw, [n_a1, n_h, n_th, n_z1, Params.J]);
    j_s1_done = min(Params.J, Params.j_s2_start);
    j_launch  = min(Params.J, Params.j_child_launch);

    D_th2 = squeeze(sum(Dist_5D(:, :, :, :, j_s1_done), [1, 2, 4]));
    Diag.MeanTheta2.(reg) = sum(D_th2(:) .* th_vec(:)) / max(1e-12, sum(D_th2(:)));

    Mass_a_th   = reshape(sum(Dist_5D(:, :, :, :, j_launch), [2, 4]), [n_a1, n_th]);
    raw_pmass   = sum(Mass_a_th, 'all');
    raw_launch_mass_vec(r_idx) = raw_pmass;
    parent_mass = max(1e-12, raw_pmass);

    % Integrate continuous ECE/Kaiako lift, whanau buffer dK_reg, adolescent lambda_psy,
    % & 13-Wave [Waiter vs. Active Participant] convex mixing (s_active_ece) in 5D launch:
    g_ece_5d  = Params.G_ece;
    if isstruct(g_ece_5d) && isfield(g_ece_5d, hh_type), g_ece_5d = g_ece_5d.(hh_type); end
    g_ece2_5d = g_ece_5d;
    if isfield(Params, 'G_ece_stage2')
        g_ece2_5d = Params.G_ece_stage2;
        if isstruct(g_ece2_5d) && isfield(g_ece2_5d, hh_type), g_ece2_5d = g_ece2_5d.(hh_type); end
    end
    s_act_k = 1.0;
    if isfield(Params, 's_active_ece') && isstruct(Params.s_active_ece) && isfield(Params.s_active_ece, hh_type)
        s_act_k = min(1.0, max(0.0, Params.s_active_ece.(hh_type)));
    elseif isfield(Params, 's_active_ece_vec') && numel(Params.s_active_ece_vec) >= r_idx
        s_act_k = min(1.0, max(0.0, Params.s_active_ece_vec(r_idx)));
    end

    if isfield(Params, 'M_mentor') && isnumeric(Params.M_mentor) && isscalar(Params.M_mentor)
        M_mentor_5d = Params.M_mentor;
    else
        M_mentor_5d = min(1.0, max(0.0, (g_ece2_5d - Params.G_ece2_sched(1)) / max(0.015, Params.G_ece2_sched(2) - Params.G_ece2_sched(1))));
    end
    M_trust_5d = M_mentor_5d * (0.45 + 0.55 * min(1.0, K_reg / 0.35));
    lam_base   = 0.38;
    if isfield(Params, 'lambda_psy') && isstruct(Params.lambda_psy) && isfield(Params.lambda_psy, hh_type)
        lam_base = Params.lambda_psy.(hh_type);
    end
    lam_psy_5d   = max(0.22 * 0.38, 0.22 * (lam_base / 0.38) * (1.0 - 0.52 * M_trust_5d) * (1.0 - 0.35 * min(1.0, K_reg / 0.38)));
    unbuf_5d     = max(0.38 * lam_psy_5d, (1.0 - 0.80 * M_trust_5d) * (1.0 - 0.55 * K_reg));
    is_low_a     = double(a_dbl < 0.12 * Q_house);
    is_low_th    = double(reshape(th_vec, [1, n_th]) < 0.85);
    is_stress_2D = 0.55 * is_low_a + 0.45 * is_low_th;
    comp_load_2D = is_stress_2D + lam_psy_5d .* (1.0 + 0.65 .* is_stress_2D);
    stress_pen5d = 0.038 .* comp_load_2D .* unbuf_5d - 0.0159; % Zero-centered at SS0 baseline

    % De-duplicated post-secondary launch bridge (theta_c already compounds Stage-1/2 ECE & kaiako_spatial in aprimeFn;
    % residual bridge captures tertiary/apprenticeship launch readiness scaled by Cunha-Heckman pre-reform headroom):
    ch_headroom  = 1.0;
    if isfield(Params, 'Frac_struggling_sched') && ~isempty(Params.Frac_struggling_sched)
        ch_headroom = min(1.0, max(0.38, Params.Frac_struggling_sched(1) / 0.165));
    end
    ece_lift_5d  = ch_headroom * (0.20 * (g_ece_5d - Params.G_ece1_sched(1)) + 0.025 * M_mentor_5d + 0.05 * dK_reg);

    log_h_act   = 0.68 * log(reshape(th_vec, [1, n_th])) + ece_lift_5d - stress_pen5d + reg_skill_drift(r_idx) - crowd_1D;
    diff_act    = reshape(log(h_vec), [n_h, 1, 1]) - reshape(log_h_act, [1, n_a1, n_th]);
    trans_p_act = exp(-0.5 * (diff_act ./ 0.24).^2);
    trans_p_act = trans_p_act ./ max(1e-12, sum(trans_p_act, 1));

    if s_act_k < 0.999
        M_trust_0    = 0.173 * (0.45 + 0.55 * min(1.0, K_reg / 0.35));
        lam_psy_0    = max(0.22 * 0.38, 0.22 * (1.0 - 0.52 * M_trust_0) * (1.0 - 0.35 * min(1.0, K_reg / 0.38)));
        unbuf_0      = max(0.38 * lam_psy_0, (1.0 - 0.80 * M_trust_0) * (1.0 - 0.55 * K_reg));
        comp_load_0  = is_stress_2D + lam_psy_0 .* (1.0 + 0.65 .* is_stress_2D);
        stress_pen_0 = 0.038 .* comp_load_0 .* unbuf_0 - 0.0159;
        ece_lift_0   = 0.04 * (0.173 - 0.50) + 0.12 * dK_reg;

        log_h_wait   = 0.68 * log(reshape(th_vec, [1, n_th])) + ece_lift_0 - stress_pen_0 + reg_skill_drift(r_idx) - crowd_1D;
        diff_wait    = reshape(log(h_vec), [n_h, 1, 1]) - reshape(log_h_wait, [1, n_a1, n_th]);
        trans_p_wait = exp(-0.5 * (diff_wait ./ 0.24).^2);
        trans_p_wait = trans_p_wait ./ max(1e-12, sum(trans_p_wait, 1));

        trans_p      = s_act_k .* trans_p_act + (1.0 - s_act_k) .* trans_p_wait;
        ece_lift_mix = s_act_k * ece_lift_5d + (1.0 - s_act_k) * ece_lift_0;
        stress_mix   = s_act_k .* stress_pen5d + (1.0 - s_act_k) .* stress_pen_0;
    else
        trans_p      = trans_p_act;
        ece_lift_mix = ece_lift_5d;
        stress_mix   = stress_pen5d;
    end

    th_eff_2D = reshape(th_vec, [1, n_th]) .* exp(0.45 * ece_lift_mix - 0.45 * stress_mix);
    Diag.MeanTheta3.(reg) = sum(Mass_a_th .* th_eff_2D, 'all') / parent_mass;
    Diag.MeanTheta2.(reg) = Diag.MeanTheta2.(reg) * exp(0.30 * ece_lift_mix);

    Prob_h_child = squeeze(sum(trans_p .* reshape(Mass_a_th, [1, n_a1, n_th]), [2, 3])) / parent_mass;
    Prob_h_child = Prob_h_child(:) / sum(Prob_h_child(:));

    Mass_a_1D = sum(Mass_a_th, 2) / parent_mass;
    Diag.SevereHardshipShare.(reg) = Mass_a_1D' * W_cell(:, 2);
    Diag.ResidualAHCShare.(reg)    = Mass_a_1D' * (W_cell(:, 4) - W_cell(:, 2));

    % --- B. VECTORIZED $1.6T PROPERTY BEQUEST TRANSITION (Dying Retirees j >= Jr) ---
    Dist_Ret_cpu = Dist_5D(:, :, :, :, retire_j) .* mort_5D;
    ap_flat_cpu  = max(1, min(n_a1, round(reshape(ap_ret_raw, [], 1))));
    dist_ret_cpu = Dist_Ret_cpu(:);
    beq_mass     = max(1e-12, sum(dist_ret_cpu));
    ap_val_flat  = a_vec(ap_flat_cpu);
    a_exempt     = Params.Estate_Exemption; % Homestead/working-farm exemption threshold before progressive estate tax tau_b

    s_ygr_k    = 1.0;
    if isfield(Params, 's_active_ygr_vec') && numel(Params.s_active_ygr_vec) >= r_idx
        s_ygr_k = min(1.0, max(0.0, Params.s_active_ygr_vec(r_idx)));
    end
    yg_base    = Params.YouthGrant_sched(1);
    yg_eff_k   = yg_base + s_ygr_k * (Params.YouthGrant - yg_base);

    estate_flat   = ap_val_flat(:) - Params.tau_b .* max(0, ap_val_flat(:) - a_exempt) + yg_eff_k;
    total_beq_val = sum(dist_ret_cpu .* estate_flat);

    possible_est_act = a_vec(:) - Params.tau_b * max(0, a_vec(:) - a_exempt) + Params.YouthGrant;
    [~, map_act]     = min(abs(possible_est_act - a_vec(:)'), [], 2);
    Prob_a_act       = accumarray(map_act(ap_flat_cpu), dist_ret_cpu, [n_a1, 1]) / beq_mass;

    if s_ygr_k < 0.999
        possible_est_wait = a_vec(:) - Params.tau_b * max(0, a_vec(:) - a_exempt) + yg_base;
        [~, map_wait]     = min(abs(possible_est_wait - a_vec(:)'), [], 2);
        Prob_a_wait       = accumarray(map_wait(ap_flat_cpu), dist_ret_cpu, [n_a1, 1]) / beq_mass;
        Prob_a_child      = s_ygr_k * Prob_a_act + (1.0 - s_ygr_k) * Prob_a_wait;
    else
        Prob_a_child      = Prob_a_act;
    end

    stat_z = (double(gather(pi_z.(hh_type)))^50)';
    stat_z = stat_z(:, 1);

    NewbornDist_PreMig.(reg) = reshape(Prob_a_child, [n_a1, 1, 1]) ...
        .* reshape(Prob_h_child, [1, n_h, 1]) ...
        .* reshape(stat_z,       [1, 1, n_z1]);

    Diag.StrugglingShare.(reg)  = sum(Prob_h_child(1:2));
    Diag.ThrivingShare.(reg) = sum(Prob_h_child(max(1, end-1):end));
    Diag.MeanBequest.(reg)   = total_beq_val / beq_mass;
    Diag.K_whanau.(reg)      = K_reg;
end

%% STAGE 3 (100% VECTORIZED): CALIBRATED 4x5 DOMESTIC + ABROAD GUMBEL MIGRATION OPERATOR
V_mean_j1 = zeros(N_reg, 1);
mid_th    = ceil(n_th / 2);
for r_d = 1:N_reg
    V_ref = V.(['HH_', Regions{r_d}]);
    if ndims(V_ref) == 5 && size(V_ref, 3) == n_th && size(V_ref, 5) == Params.J
        V_slice = reshape(double(gather(V_ref(:, :, mid_th, :, 1))), [n_a1, n_h, n_z1]);
    else
        V_raw   = reshape(double(gather(V_ref)), [n_a1, n_h, n_th, n_z1, Params.J]);
        V_slice = reshape(V_raw(:, :, mid_th, :, 1), [n_a1, n_h, n_z1]);
    end
    fin_mask = isfinite(V_slice);
    V_mean_j1(r_d) = sum(V_slice(fin_mask) .* NewbornDist_PreMig.(Regions{r_d})(fin_mask)) ...
        / max(1e-12, sum(NewbornDist_PreMig.(Regions{r_d})(fin_mask)));
end

% Normalize regional j=1 value differences to unit dispersion so Gumbel probabilities
% are invariant to dt (dt=5 vs dt=3), calibrated to empirical 4x5 sorting, and strictly
% invariant to disaggregating Rural -> Rural_North + Rural_South (zero double-weighting):
if N_reg == 5
    pw_v    = double(gather(Params.PTypeWeights(1:N_reg)));
    src_v4  = struct('Regions', {Regions}, 'Pop_Shares', pw_v(:)' / sum(pw_v));
    V_ref_4 = Aggregate_Rural_Regions(V_mean_j1, src_v4, 'mean4');
    V_scale = max(0.50, std(V_ref_4));
    V_norm  = (V_mean_j1 - mean(V_ref_4)) / V_scale;
else
    V_scale = max(0.50, std(V_mean_j1));
    V_norm  = (V_mean_j1 - mean(V_mean_j1)) / V_scale;
end

% Wave M6: Optional YAML-owned quasi-hyperbolic present bias (beta_qh in (0.10, 1.0]) on post-Phase-1 continuation
mig_master_gate = isfield(Params, 'Enable_Lifecycle_Internal_Migration') && logical(Params.Enable_Lifecycle_Internal_Migration);
qh_bias_on      = mig_master_gate && isfield(Params, 'Enable_Seam1_QuasiHyperbolic_Bias') && logical(Params.Enable_Seam1_QuasiHyperbolic_Bias);
if qh_bias_on
    beta_qh = double(Params.Seam1_QuasiHyperbolic_Beta);
    assert(isfinite(beta_qh) && beta_qh > 0.10 && beta_qh <= 1.0, ...
        'IGWelfare:InvalidSeam1QHBeta', ...
        'Params.Seam1_QuasiHyperbolic_Beta must lie in (0.10, 1.0].');

    j_p2          = min(Params.J, max(2, round(double(Params.j_s1_start))));
    V_mean_jp2    = zeros(N_reg, 1);
    disc_p1_to_p2 = zeros(N_reg, 1);
    W_p1_vec      = zeros(N_reg, 1);
    W_post_vec    = zeros(N_reg, 1);

    has_pp_mig = isstruct(Policy) && isfield(Policy, 'MigSeams') && ...
                 isstruct(Policy.MigSeams) && isfield(Policy.MigSeams, 'PreParenting') && ...
                 isfield(Policy.MigSeams.PreParenting, 'Origin');
    z_blk_off  = (0:(n_z1 - 1)) * (n_a1 * n_h);

    for r_d = 1:N_reg
        reg     = Regions{r_d};
        hh_type = ['HH_', reg];

        if isfield(Params, 'beta_hh')
            if isstruct(Params.beta_hh) && isfield(Params.beta_hh, hh_type)
                beta_r = double(Params.beta_hh.(hh_type));
            else
                beta_r = double(Params.beta_hh);
            end
        else
            beta_r = double(Params.beta);
        end
        if isstruct(Params.sj) && isfield(Params.sj, hh_type)
            sj_r = reshape(double(gather(Params.sj.(hh_type)(1:Params.J))), [Params.J, 1]);
        else
            sj_r = reshape(double(gather(Params.sj(1:Params.J))), [Params.J, 1]);
        end
        disc_cum           = [1.0; cumprod(beta_r .* sj_r(1:(Params.J - 1)))];
        disc_p1_to_p2(r_d) = disc_cum(j_p2);
        W_p1_vec(r_d)      = sum(disc_cum(1:(j_p2 - 1)));
        W_post_vec(r_d)    = sum(disc_cum(j_p2:Params.J));

        % Push launching NewbornDist_PreMig.(reg) across Phase-1 optimal policy (1 : j_p2 - 1) on mid_th
        Pol_r_raw = Policy.(hh_type);
        if ndims(Pol_r_raw) == 6 && size(Pol_r_raw, 1) >= 5 && size(Pol_r_raw, 6) == Params.J
            Pol_r_6d = Pol_r_raw;
        else
            Pol_r_6d = reshape(Pol_r_raw, [size(Pol_r_raw, 1), n_a1, n_h, n_th, n_z1, Params.J]);
        end
        D_p1_ahz = reshape(NewbornDist_PreMig.(reg), [n_a1 * n_h, n_z1]);
        D_p1_ahz = D_p1_ahz / max(1e-15, sum(D_p1_ahz(:)));
        pi_z_reg = double(gather(pi_z.(hh_type)));
        for jj_p1 = 1:(j_p2 - 1)
            ap_p1 = max(1, min(n_a1, round(reshape(double(gather(Pol_r_6d(4, :, :, mid_th, :, jj_p1))), [n_a1 * n_h, n_z1]))));
            hp_p1 = max(1, min(n_h,  round(reshape(double(gather(Pol_r_6d(5, :, :, mid_th, :, jj_p1))), [n_a1 * n_h, n_z1]))));
            lin_next  = ap_p1 + (hp_p1 - 1) * n_a1 + z_blk_off;
            D_mid_ahz = reshape(accumarray(lin_next(:), D_p1_ahz(:), [n_a1 * n_h * n_z1, 1]), [n_a1 * n_h, n_z1]);
            D_p1_ahz  = D_mid_ahz * pi_z_reg;
        end
        D_p2_3d = reshape(D_p1_ahz, [n_a1, n_h, n_z1]);

        % Evaluate exact Phase-2 entry continuation (inclusive V_Mig_Origin when PreParenting seam active)
        if has_pp_mig && isfield(Policy.MigSeams.PreParenting.Origin, hh_type) && ...
           isfield(Policy.MigSeams.PreParenting.Origin.(hh_type), 'V_Mig_Origin')
            V_p2_raw = double(gather(Policy.MigSeams.PreParenting.Origin.(hh_type).V_Mig_Origin));
            th_p2    = min(size(V_p2_raw, 3), mid_th);
            V_p2_3d  = reshape(V_p2_raw(:, :, th_p2, :), [n_a1, n_h, n_z1]);
        else
            V_ref = V.(hh_type);
            if ndims(V_ref) == 5 && size(V_ref, 3) == n_th && size(V_ref, 5) == Params.J
                V_p2_3d = reshape(double(gather(V_ref(:, :, mid_th, :, j_p2))), [n_a1, n_h, n_z1]);
            else
                V_raw   = reshape(double(gather(V_ref)), [n_a1, n_h, n_th, n_z1, Params.J]);
                V_p2_3d = reshape(V_raw(:, :, mid_th, :, j_p2), [n_a1, n_h, n_z1]);
            end
        end

        fin_p2 = isfinite(V_p2_3d);
        V_mean_jp2(r_d) = sum(V_p2_3d(fin_p2) .* D_p2_3d(fin_p2)) ...
            / max(1e-12, sum(D_p2_3d(fin_p2)));
    end

    C_post_p1   = disc_p1_to_p2 .* V_mean_jp2;
    U_phase1    = V_mean_j1 - C_post_p1;
    V_qh_raw    = V_mean_j1 - (1.0 - beta_qh) .* C_post_p1;
    horiz_scale = 1.0 + ((1.0 - beta_qh) .* W_post_vec) ./ max(1e-12, W_p1_vec + beta_qh .* W_post_vec);
    V_qh_j1     = horiz_scale .* V_qh_raw;

    if N_reg == 5
        V_qh_ref_4 = Aggregate_Rural_Regions(V_qh_j1, src_v4, 'mean4');
        V_norm_qh  = (V_qh_j1 - mean(V_qh_ref_4)) / V_scale;
    else
        V_norm_qh  = (V_qh_j1 - mean(V_qh_j1)) / V_scale;
    end
end

% Ensure immutable SS0 baseline K_whanau_base and active K_whanau exist in Params
if ~isfield(Params, 'K_whanau_base')
    for r_kb = 1:N_reg
        Params.K_whanau_base.(['HH_', Regions{r_kb}]) = K_base_vec(r_kb);
    end
end
if ~isfield(Params, 'K_whanau')
    Params.K_whanau = Params.K_whanau_base;
end

% Bilateral migration cost matrix kappa [Origin x (Regions..., External)]
% Reproduces empirical baseline sorting and responds endogenously as primate-metro wages w_k,
% housing user costs Q_k, YouthGrant, and K_whanau improve relative to DataSpec SS0 anchors!
if isfield(Params, 'Primate_HH_Type') && isfield(Params.w_reg, Params.Primate_HH_Type)
    prim_hh = Params.Primate_HH_Type;
else
    prim_hh = ['HH_', Regions{end}];
end
if isfield(Params, 'w_reg_base') && isfield(Params.w_reg_base, prim_hh)
    w_prim_base = Params.w_reg_base.(prim_hh);
else
    w_prim_base = 1.180;
end
if isfield(Params, 'Q_reg_base') && isfield(Params.Q_reg_base, prim_hh)
    Q_prim_base = Params.Q_reg_base.(prim_hh);
else
    Q_prim_base = 3.100;
end
w_prim_ratio = mean(double(gather(Params.w_reg.(prim_hh)(:)))) / mean(double(gather(w_prim_base(:))));
Q_prim_ratio = Params.Q_reg.(prim_hh) / Q_prim_base;
reform_pull  = 3.20 * (w_prim_ratio - 1.0) - 2.40 * (Q_prim_ratio - 1.0) ...
    + 2.50 * (Params.YouthGrant - Params.YouthGrant_sched(1));

if isfield(Params, 'u_target_4x5') && isequal(size(Params.u_target_4x5), [N_reg, N_reg + 1])
    u_target_4x5 = Params.u_target_4x5;
elseif N_reg == 5 && isfield(Params, 'u_target_5x6') && isequal(size(Params.u_target_5x6), [5, 6])
    u_target_4x5 = Params.u_target_5x6;
else
    u_target_4x5 = Params.u_target_4x5;
end

Pi_mig_4x5     = zeros(N_reg, N_reg + 1);
if qh_bias_on
    Pi_mig_tc_4x5 = zeros(N_reg, N_reg + 1);
    dV_du_by_orig = zeros(N_reg, 1);
end
skill_emig_w   = linspace(0.45, 1.65, n_h)'; % Positive selection on skill h_1
Emig_By_Skill_Num = zeros(n_h, 1);
Emig_By_Skill_Den = zeros(n_h, 1);
pop_weights       = double(gather(Params.PTypeWeights(1:N_reg)));
pop_weights       = pop_weights(:) / sum(pop_weights);
mig_master_on     = isfield(Params, 'Enable_Lifecycle_Internal_Migration') && logical(Params.Enable_Lifecycle_Internal_Migration);
mig_launch_on     = mig_master_on && (~isfield(Params, 'Enable_Launch_Domestic_Mass_Flow') || logical(Params.Enable_Launch_Domestic_Mass_Flow));
oe_return_on      = mig_master_on && isfield(Params, 'Enable_OE_Return_Migration') && logical(Params.Enable_OE_Return_Migration);
if oe_return_on
    Diaspora_Num_3D = zeros(n_a1, n_h, n_z1);
end
if mig_master_on
    has_firms_sd = isfield(StationaryDist, ['Firm_', Regions{1}]);
    if isfield(StationaryDist, 'ptweights') && ~isempty(StationaryDist.ptweights)
        ptw_sd = double(gather(StationaryDist.ptweights(:)));
        if numel(ptw_sd) >= 2 * N_reg || (numel(ptw_sd) == N_reg && ~has_firms_sd)
            pw_sd = ptw_sd(1:N_reg);
            if sum(pw_sd) > 1e-15
                pop_weights = pw_sd / sum(pw_sd);
            end
        end
    end
    parent_weights = pop_weights .* raw_launch_mass_vec;
    if sum(parent_weights) > 1e-15
        parent_weights = parent_weights / sum(parent_weights);
    else
        parent_weights = pop_weights;
    end
else
    parent_weights = pop_weights;
end

for r_orig = 1:N_reg
    orig_hh = ['HH_', Regions{r_orig}];

    % Whanau stay-pull: measures change in extended whanau anchoring relative to SS0 baseline.
    % - Equal to 0.00 in SS0 (preserving exact Stats NZ baseline migration matrix).
    % - Positive in SS1/SS2 as cooler housing & pension security strengthen whanau roots.
    % - Negative when NZ Super age is raised to 67/70 (K_whanau drops -36.2%), accelerating
    %   both domestic drift from Rural/Small and trans-Tasman emigration to Australia!
    dK_whanau        = Params.K_whanau.(orig_hh) - Params.K_whanau_base.(orig_hh);
    whanau_stay_pull = Params_Mig.tau_home_amenity * 1.80 * dK_whanau;

    v_abr_push = 0.0;
    if isfield(Params, 'V_Abroad_SkillPrem_Shift') && ~isempty(Params.V_Abroad_SkillPrem_Shift)
        v_abr_push = v_abr_push + Params.V_Abroad_SkillPrem_Shift;
    end
    if isfield(Params, 'V_Abroad_Add') && isstruct(Params.V_Abroad_Add) && isfield(Params.V_Abroad_Add, orig_hh)
        v_abr_push = v_abr_push + Params.V_Abroad_Add.(orig_hh);
    end

    mig_el_scale = 1.0;
    if isfield(Params, 'sigma_mig_scale') && ~isempty(Params.sigma_mig_scale), mig_el_scale = double(Params.sigma_mig_scale); end
    u_row          = u_target_4x5(r_orig, :);
    u_row(1:N_reg) = u_row(1:N_reg) + 0.18 * mig_el_scale * (V_norm' - V_norm(r_orig));
    u_row(r_orig)  = u_row(r_orig)  + 0.65 * mig_el_scale * whanau_stay_pull;                      % Anchors youth in home region
    u_row(N_reg+1) = u_row(N_reg+1) - mig_el_scale * (reform_pull + whanau_stay_pull - v_abr_push);% Brain drain closes when pull > 0

    if qh_bias_on
        exp_u_tc = exp(u_row - max(u_row));
        Pi_mig_tc_4x5(r_orig, :) = exp_u_tc / sum(exp_u_tc);

        u_row_qh          = u_row;
        u_row_qh(1:N_reg) = u_target_4x5(r_orig, 1:N_reg) + 0.18 * mig_el_scale * (V_norm_qh' - V_norm_qh(r_orig));
        u_row_qh(r_orig)  = u_row_qh(r_orig) + 0.65 * mig_el_scale * whanau_stay_pull;
        exp_u_qh = exp(u_row_qh - max(u_row_qh));
        Pi_mig_4x5(r_orig, :) = exp_u_qh / sum(exp_u_qh);
        dV_du_by_orig(r_orig) = V_scale / max(1e-12, 0.18 * mig_el_scale);
    else
        exp_u = exp(u_row - max(u_row));
        Pi_mig_4x5(r_orig, :) = exp_u / sum(exp_u);
    end

    Dist_orig = NewbornDist_PreMig.(Regions{r_orig}); % [n_a1, n_h, n_z1]
    h_marg    = reshape(sum(Dist_orig, [1, 3]), [n_h, 1]);
    emig_h    = h_marg .* Pi_mig_4x5(r_orig, N_reg+1) .* skill_emig_w;
    emig_h    = emig_h * (Pi_mig_4x5(r_orig, N_reg+1) / max(1e-12, sum(emig_h)));

    Emig_By_Skill_Num = Emig_By_Skill_Num + parent_weights(r_orig) * emig_h;
    Emig_By_Skill_Den = Emig_By_Skill_Den + parent_weights(r_orig) * h_marg;

    if oe_return_on
        emig_prob_r = Pi_mig_4x5(r_orig, N_reg + 1);
        if emig_prob_r > 0.0
            dist_emig_r = Dist_orig .* reshape(skill_emig_w, [1, n_h, 1]);
            if isstruct(z_grid) && isfield(z_grid, orig_hh) && numel(z_grid.(orig_hh)) == n_z1
                zv_r = reshape(double(gather(z_grid.(orig_hh))), [n_z1, 1]);
                if any(zv_r < 0.0)
                    dist_clean_r = zeros(n_a1, n_h, n_z1);
                    for iz_e = 1:n_z1
                        if zv_r(iz_e) < 0.0
                            [~, icl_e] = min(abs(zv_r - abs(zv_r(iz_e))));
                        else
                            icl_e = iz_e;
                        end
                        dist_clean_r(:, :, icl_e) = dist_clean_r(:, :, icl_e) + dist_emig_r(:, :, iz_e);
                    end
                    dist_emig_r = dist_clean_r;
                end
            end
            dist_emig_r     = dist_emig_r / max(1e-15, sum(dist_emig_r(:)));
            Diaspora_Num_3D = Diaspora_Num_3D + (parent_weights(r_orig) * emig_prob_r) .* dist_emig_r;
        end
    end
end

Pi_dom = Pi_mig_4x5(:, 1:N_reg) ./ max(1e-12, sum(Pi_mig_4x5(:, 1:N_reg), 2));

orig_lump_w = ones(N_reg, 1);
if N_reg == 5
    Topo_inw = Resolve_Region_Topology(struct('Regions', {Regions}, 'Pop_Shares', pop_weights(:)'));
    irn      = Topo_inw.Idx_Rural_North;
    irs      = Topo_inw.Idx_Rural_South;
    w_r_sum  = max(1e-15, pop_weights(irn) + pop_weights(irs));
    orig_lump_w(irn) = pop_weights(irn) / w_r_sum;
    orig_lump_w(irs) = pop_weights(irs) / w_r_sum;
end

if mig_launch_on
    F_launch_dom      = parent_weights .* Pi_mig_4x5(:, 1:N_reg);
    dest_mass_raw     = sum(F_launch_dom, 1)';
    Launch_Reg_Shares = dest_mass_raw / max(1e-15, sum(dest_mass_raw));
elseif mig_master_on
    if isfield(Params, 'Pop_Weights_4') && numel(Params.Pop_Weights_4) == N_reg
        bw_l = double(gather(Params.Pop_Weights_4(:)));
    else
        bw_l = pop_weights;
    end
    Launch_Reg_Shares = bw_l / max(1e-15, sum(bw_l));
    F_launch_dom      = diag(Launch_Reg_Shares);
    dest_mass_raw     = Launch_Reg_Shares;
end

jequaloneDist_new = struct();
for r_dest = 1:N_reg
    dest_reg  = Regions{r_dest};
    dest_type = ['HH_', dest_reg];
    dist_3d   = zeros(n_a1, n_h, n_z1);
    if mig_launch_on
        if dest_mass_raw(r_dest) > 1e-15
            w_in = F_launch_dom(:, r_dest) / dest_mass_raw(r_dest);
        else
            w_in = double((1:N_reg)' == r_dest);
        end
        for r_orig = 1:N_reg
            dist_3d = dist_3d + w_in(r_orig) * NewbornDist_PreMig.(Regions{r_orig});
        end
    else
        for r_orig = 1:N_reg
            dist_3d = dist_3d + (orig_lump_w(r_orig) * Pi_dom(r_orig, r_dest)) * NewbornDist_PreMig.(Regions{r_orig});
        end
    end
    dist_3d = dist_3d / max(1e-12, sum(dist_3d(:)));

    dist_4d = zeros(n_a1, n_h, n_th, n_z1);
    for ih = 1:n_h
        ith_init = min(n_th, max(1, ih + 1));
        dist_4d(:, ih, ith_init, :) = reshape(dist_3d(:, ih, :), [n_a1, 1, 1, n_z1]);
    end
    jequaloneDist_new.(dest_type) = dist_4d / max(1e-12, sum(dist_4d(:)));
end
if mig_master_on
    jequaloneDist_new.Launch_Reg_Shares = Launch_Reg_Shares;
end
if oe_return_on
    oe_emig_sh  = sum(Diaspora_Num_3D(:));
    oe_dom_sh   = max(1e-15, sum(parent_weights .* sum(Pi_mig_4x5(:, 1:N_reg), 2)));
    if mig_launch_on
        oe_rel_mass = oe_emig_sh / oe_dom_sh;
    else
        oe_rel_mass = 0.0;
    end
    if oe_emig_sh > 1e-15
        OE_Diaspora_3D = Diaspora_Num_3D / oe_emig_sh;
    else
        OE_Diaspora_3D = ones(n_a1, n_h, n_z1) / max(1, n_a1 * n_h * n_z1);
    end
    jequaloneDist_new.OE_Diaspora_Dist_3D  = OE_Diaspora_3D;
    jequaloneDist_new.OE_Emig_Cohort_Share = oe_emig_sh;
    jequaloneDist_new.OE_Relative_Dom_Mass = oe_rel_mass;
end

%% STORE DIAGNOSTICS
Diag.MigrationMatrix_3x4    = Pi_mig_4x5;
Diag.MigrationMatrix_4x5    = Pi_mig_4x5;
Diag.MigrationMatrix_DomExt = Pi_mig_4x5;
if N_reg == 5
    Diag.MigrationMatrix_5x6 = Pi_mig_4x5;
end
Diag.MigrationMatrix        = Pi_dom;
Diag.Emig_By_Region        = Pi_mig_4x5(:, N_reg + 1)';
for r_i = 1:N_reg
    reg = Regions{r_i};
    Diag.EmigRate.(reg)    = Pi_mig_4x5(r_i, N_reg + 1);
end
Diag.Emig_By_SkillTier     = Emig_By_Skill_Num ./ max(1e-12, Emig_By_Skill_Den);
Diag.EmigRate_Youth        = sum(Emig_By_Skill_Num) / max(1e-12, sum(Emig_By_Skill_Den));
Diag.HighSkill_EmigShare   = sum(Emig_By_Skill_Num(max(1, end-2):end)) / max(1e-12, sum(Emig_By_Skill_Num));

Diag.ReplacementImmig_Rate = Params_Mig.Target_NetMig + 0.35 * Diag.EmigRate_Youth;
Diag.Churn_Rate            = 0.35 * Diag.EmigRate_Youth + Diag.ReplacementImmig_Rate;
raw_S = ((1 - Diag.EmigRate_Youth)^Params_Mig.nu_retention) ...
    * ((1 + Diag.Churn_Rate)^(-Params_Mig.nu_churn));
Diag.SocialCohesion_Index  = 100.0 * (raw_S / 0.885);

if mig_master_on
    Diag.Origin_Parent_Shares = parent_weights;
    Diag.Launch_Reg_Shares    = Launch_Reg_Shares;
    Diag.Launch_Flow_Dom_Reg  = F_launch_dom / max(1e-15, sum(F_launch_dom(:)));
    Diag.Launch_Flow_Full     = parent_weights .* Pi_mig_4x5;
end
if oe_return_on
    h_emig_marg = reshape(sum(OE_Diaspora_3D, [1, 3]), [n_h, 1]);
    a_emig_marg = reshape(sum(OE_Diaspora_3D, [2, 3]), [n_a1, 1]);
    Diag.OE_Diaspora_Launch = struct( ...
        'Enabled',              true, ...
        'Emig_Cohort_Share',    oe_emig_sh, ...
        'Relative_Dom_Mass',    oe_rel_mass, ...
        'Mean_Skill_h_Emig',    sum(h_emig_marg .* h_vec(:)), ...
        'Mean_Asset_a_Emig',    sum(a_emig_marg .* a_vec(:)), ...
        'Skill_Marginal_Emig',  h_emig_marg);
end

if qh_bias_on
    Pi_dom_tc    = Pi_mig_tc_4x5(:, 1:N_reg) ./ max(1e-12, sum(Pi_mig_tc_4x5(:, 1:N_reg), 2));
    F_full_tc    = parent_weights .* Pi_mig_tc_4x5;
    F_dom_tc_raw = parent_weights .* Pi_mig_tc_4x5(:, 1:N_reg);
    F_dom_tc     = F_dom_tc_raw / max(1e-15, sum(F_dom_tc_raw(:)));
    dest_tc_raw  = sum(F_dom_tc_raw, 1)';
    sh_launch_tc = dest_tc_raw / max(1e-15, sum(dest_tc_raw));

    F_full_qh    = parent_weights .* Pi_mig_4x5;
    F_dom_qh_raw = parent_weights .* Pi_mig_4x5(:, 1:N_reg);
    F_dom_qh     = F_dom_qh_raw / max(1e-15, sum(F_dom_qh_raw(:)));
    dest_qh_raw  = sum(F_dom_qh_raw, 1)';
    sh_launch_qh = dest_qh_raw / max(1e-15, sum(dest_qh_raw));

    % Exact McFadden/Small-Rosen ex-post logit decision regret: D_KL(P_QH || P_TC) >= 0
    kl_by_orig       = max(0.0, sum(Pi_mig_4x5 .* log(max(1e-15, Pi_mig_4x5) ./ max(1e-15, Pi_mig_tc_4x5)), 2));
    kl_mean          = sum(parent_weights .* kl_by_orig);
    regret_v_by_orig = dV_du_by_orig .* kl_by_orig;
    ev_regret_v      = sum(parent_weights .* regret_v_by_orig);
    ev_orig_tc       = sum(parent_weights .* V_mean_j1);

    W_tc_vec  = W_p1_vec + W_post_vec;
    u_ann_p1  = (W_tc_vec ./ max(1e-12, W_p1_vec))   .* U_phase1;
    v_ann_p2p = (W_tc_vec ./ max(1e-12, W_post_vec)) .* C_post_p1;

    Diag.Launch_QH = struct( ...
        'Enabled',                 true, ...
        'Beta_QH',                 beta_qh, ...
        'j_Phase2_Start',          j_p2, ...
        'Disc_Phase1_To_Phase2',   disc_p1_to_p2, ...
        'Horizon_Weight_Phase1',   W_p1_vec, ...
        'Horizon_Weight_PostP1',   W_post_vec, ...
        'Horizon_Rescale_Factor',  horiz_scale, ...
        'V_Mean_j1_TC',            V_mean_j1, ...
        'V_Mean_jP2',              V_mean_jp2, ...
        'U_Phase1_Flow',           U_phase1, ...
        'C_PostPhase1_Cont',       C_post_p1, ...
        'U_Phase1_Equiv_Full',     u_ann_p1, ...
        'C_PostP1_Equiv_Full',     v_ann_p2p, ...
        'V_Mean_j1_QH_Raw',        V_qh_raw, ...
        'V_Mean_j1_QH',            V_qh_j1, ...
        'V_Scale_TC',              V_scale, ...
        'Logit_Scale_dV_du',       dV_du_by_orig, ...
        'V_Norm_TC',               V_norm, ...
        'V_Norm_QH',               V_norm_qh, ...
        'Pi_Mig_TC_DomExt',        Pi_mig_tc_4x5, ...
        'Pi_Mig_QH_DomExt',        Pi_mig_4x5, ...
        'Delta_Pi_Mig_DomExt',     Pi_mig_4x5 - Pi_mig_tc_4x5, ...
        'Pi_Dom_TC',               Pi_dom_tc, ...
        'Pi_Dom_QH',               Pi_dom, ...
        'Launch_Flow_Full_TC',     F_full_tc, ...
        'Launch_Flow_Full_QH',     F_full_qh, ...
        'Launch_Flow_Dom_Reg_TC',  F_dom_tc, ...
        'Launch_Flow_Dom_Reg_QH',  F_dom_qh, ...
        'Launch_Reg_Shares_TC',    sh_launch_tc, ...
        'Launch_Reg_Shares_QH',    sh_launch_qh, ...
        'Delta_Launch_Reg_Shares', sh_launch_qh - sh_launch_tc, ...
        'EV_Origin_Mean_j1_TC',    ev_orig_tc, ...
        'KL_Div_By_Origin',        kl_by_orig, ...
        'KL_Div_Cohort_Mean',      kl_mean, ...
        'Regret_V_By_Origin',      regret_v_by_orig, ...
        'EV_Launch_Regret_V',      ev_regret_v);
end

nat_struggling = 0;
for r_i = 1:N_reg
    nat_struggling = nat_struggling + parent_weights(r_i) * Diag.StrugglingShare.(Regions{r_i});
end
rel_util = Params_Mig.gamma_thrive * log(max(0.01, 1 - nat_struggling)) ...
    + Params_Mig.gamma_proximity * log(max(0.01, 1 - Diag.EmigRate_Youth));
Diag.ParentalRelational_CE = 100 * (exp(rel_util + 0.22) - 1);

if N_reg == 5
    src_ig  = struct('Regions', {Regions}, 'Pop_Shares', pop_weights(:)');
    Topo_ig = Resolve_Region_Topology(src_ig);
    strug_5 = cellfun(@(r) Diag.StrugglingShare.(r), Regions);
    thriv_5 = cellfun(@(r) Diag.ThrivingShare.(r),   Regions);
    mbeq_5  = cellfun(@(r) Diag.MeanBequest.(r),     Regions);
    emig_5  = Diag.Emig_By_Region;
    Diag.Rollup_4Reg = struct( ...
        'Regions_4',         {Topo_ig.Regions_4}, ...
        'Pop_Shares_4',      Topo_ig.Pop_Shares_4, ...
        'Pi_mig_4x5',        Aggregate_Rural_Regions(Pi_mig_4x5, src_ig, 'markov_ext4'), ...
        'Pi_dom_4x4',        Aggregate_Rural_Regions(Pi_dom,     src_ig, 'markov4'), ...
        'Struggling_4',      Aggregate_Rural_Regions(strug_5,    src_ig, 'mean4'), ...
        'Thriving_4',        Aggregate_Rural_Regions(thriv_5,    src_ig, 'mean4'), ...
        'MeanBequest_4',     Aggregate_Rural_Regions(mbeq_5,     src_ig, 'mean4'), ...
        'Emig_By_Region_4',  Aggregate_Rural_Regions(emig_5,     src_ig, 'mean4'));
end

end


function [jequaloneDist_new, Diag] = build_intergen_gender_dispatch( ...
    StationaryDist, Policy, V, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, Params, Regions, Params_Mig)
N_reg      = numel(Regions);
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

[SD_F, Pol_F, V_F, nd_F, na_F, nz_F, dg_F, ag_F, zg_F, piz_F, P_F] = ...
    project_intergen_sex('F', Names_Base, Names_F, StationaryDist, Policy, V, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, Params);
[SD_M, Pol_M, V_M, nd_M, na_M, nz_M, dg_M, ag_M, zg_M, piz_M, P_M] = ...
    project_intergen_sex('M', Names_Base, Names_M, StationaryDist, Policy, V, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, Params);

[jd_F, Diag_F] = Build_IntergenTransitionMatrix( ...
    SD_F, Pol_F, V_F, nd_F, na_F, nz_F, dg_F, ag_F, zg_F, piz_F, P_F, Regions, Params_Mig);
[jd_M, Diag_M] = Build_IntergenTransitionMatrix( ...
    SD_M, Pol_M, V_M, nd_M, na_M, nz_M, dg_M, ag_M, zg_M, piz_M, P_M, Regions, Params_Mig);

jequaloneDist_new = struct();
for r = 1:N_reg
    hb = Names_Base{r};
    hf = Names_F{r};
    hm = Names_M{r};
    jequaloneDist_new.(hf) = jd_F.(hb);
    jequaloneDist_new.(hm) = jd_M.(hb);
    d_mix = w_F .* jd_F.(hb) + w_M .* jd_M.(hb);
    jequaloneDist_new.(hb) = d_mix ./ max(1e-12, sum(d_mix(:)));
end
if isfield(jd_F, 'Launch_Reg_Shares') && isfield(jd_M, 'Launch_Reg_Shares')
    lsh_mix = w_F .* jd_F.Launch_Reg_Shares + w_M .* jd_M.Launch_Reg_Shares;
    jequaloneDist_new.Launch_Reg_Shares = lsh_mix ./ max(1e-15, sum(lsh_mix));
    jequaloneDist_new.Launch_Reg_Shares_BySex = struct( ...
        'F', jd_F.Launch_Reg_Shares, ...
        'M', jd_M.Launch_Reg_Shares);
end
if isfield(jd_F, 'OE_Diaspora_Dist_3D') && isfield(jd_M, 'OE_Diaspora_Dist_3D')
    rel_F  = jd_F.OE_Relative_Dom_Mass;
    rel_M  = jd_M.OE_Relative_Dom_Mass;
    oe_mix = (w_F * rel_F) .* jd_F.OE_Diaspora_Dist_3D + (w_M * rel_M) .* jd_M.OE_Diaspora_Dist_3D;
    if sum(oe_mix(:)) > 1e-15
        jequaloneDist_new.OE_Diaspora_Dist_3D = oe_mix ./ sum(oe_mix(:));
    else
        jequaloneDist_new.OE_Diaspora_Dist_3D = w_F .* jd_F.OE_Diaspora_Dist_3D + w_M .* jd_M.OE_Diaspora_Dist_3D;
    end
    jequaloneDist_new.OE_Relative_Dom_Mass = w_F * rel_F + w_M * rel_M;
    if isfield(jd_F, 'OE_Emig_Cohort_Share') && isfield(jd_M, 'OE_Emig_Cohort_Share')
        jequaloneDist_new.OE_Emig_Cohort_Share = w_F * jd_F.OE_Emig_Cohort_Share + w_M * jd_M.OE_Emig_Cohort_Share;
    end
    jequaloneDist_new.OE_BySex = struct('F', jd_F, 'M', jd_M);
end

Diag = blend_intergen_diag(Diag_F, Diag_M, w_F, w_M);
Diag.BySex = struct('F', Diag_F, 'M', Diag_M);
end


function [SD_s, Pol_s, V_s, nd_s, na_s, nz_s, dg_s, ag_s, zg_s, piz_s, P_s] = ...
    project_intergen_sex(sex_tag, Names_Base, Names_Sex, StationaryDist, Policy, V, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, Params)
N_reg = numel(Names_Base);
SD_s  = struct();
Pol_s = struct();
V_s   = struct();
for r = 1:N_reg
    hb = Names_Base{r};
    hs = Names_Sex{r};
    if isfield(StationaryDist, hs)
        SD_s.(hb) = StationaryDist.(hs);
    else
        SD_s.(hb) = StationaryDist.(hb);
    end
    Pol_s.(hb) = Policy.(hs);
    V_s.(hb)   = V.(hs);
end
if isfield(StationaryDist, 'Gender_HH_Pop_Shares') && numel(StationaryDist.Gender_HH_Pop_Shares) == 2 * N_reg
    if strcmp(sex_tag, 'F')
        w_sex = StationaryDist.Gender_HH_Pop_Shares(1:N_reg);
    else
        w_sex = StationaryDist.Gender_HH_Pop_Shares((N_reg + 1):(2 * N_reg));
    end
    SD_s.ptweights = w_sex(:) ./ max(1e-15, sum(w_sex(:)));
elseif isfield(StationaryDist, 'ptweights') && ~isempty(StationaryDist.ptweights)
    ptw = double(gather(StationaryDist.ptweights(:)));
    if numel(ptw) >= 2 * N_reg && isfield(StationaryDist, Names_Sex{1}) && numel(ptw) >= 2 * N_reg + N_reg
        if strcmp(sex_tag, 'F')
            w_sex = ptw(1:N_reg);
        else
            w_sex = ptw((N_reg + 1):(2 * N_reg));
        end
        SD_s.ptweights = w_sex ./ max(1e-15, sum(w_sex));
    else
        SD_s.ptweights = ptw(1:min(N_reg, numel(ptw)));
    end
end

if isfield(Policy, 'MigSeams_BySex') && isfield(Policy.MigSeams_BySex, sex_tag)
    Pol_s.MigSeams = Policy.MigSeams_BySex.(sex_tag);
elseif isfield(Policy, 'MigSeams')
    Pol_s.MigSeams = Policy.MigSeams;
end

nd_s  = map_intergen_fields(n_d,    Names_Base, Names_Sex);
na_s  = map_intergen_fields(n_a,    Names_Base, Names_Sex);
nz_s  = map_intergen_fields(n_z,    Names_Base, Names_Sex);
dg_s  = map_intergen_fields(d_grid, Names_Base, Names_Sex);
ag_s  = map_intergen_fields(a_grid, Names_Base, Names_Sex);
zg_s  = map_intergen_fields(z_grid, Names_Base, Names_Sex);
piz_s = map_intergen_fields(pi_z,   Names_Base, Names_Sex);

P_s = Params;
P_s.Enable_Gender_PType = false;
pf = fieldnames(P_s);
for k = 1:numel(pf)
    fn = pf{k};
    if isstruct(P_s.(fn))
        P_s.(fn) = map_intergen_fields(P_s.(fn), Names_Base, Names_Sex);
    end
end
sj_fld = ['sj_', sex_tag];
if isfield(P_s, sj_fld) && numel(P_s.(sj_fld)) == P_s.J
    P_s.sj = reshape(double(gather(P_s.(sj_fld))), [1, P_s.J]);
end
if isfield(P_s, 'PTypeWeights') && numel(P_s.PTypeWeights) >= 2 * N_reg + N_reg
    if strcmp(sex_tag, 'F')
        w_p = P_s.PTypeWeights(1:N_reg);
    else
        w_p = P_s.PTypeWeights((N_reg + 1):(2 * N_reg));
    end
    P_s.PTypeWeights = w_p(:) ./ max(1e-15, sum(w_p(:)));
end
end


function S_out = map_intergen_fields(S_in, Names_Base, Names_Sex)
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


function D_out = blend_intergen_diag(D_F, D_M, w_F, w_M)
D_out = D_F;
if ~isstruct(D_F) || ~isstruct(D_M)
    return;
end
fn = fieldnames(D_F);
for k = 1:numel(fn)
    f = fn{k};
    if ~isfield(D_M, f)
        continue;
    end
    vf = D_F.(f);
    vm = D_M.(f);
    if isnumeric(vf) && isnumeric(vm) && isequal(size(vf), size(vm))
        D_out.(f) = w_F .* vf + w_M .* vm;
    elseif isstruct(vf) && isstruct(vm) && numel(vf) == 1 && numel(vm) == 1
        D_out.(f) = blend_intergen_diag(vf, vm, w_F, w_M);
    end
end
end
