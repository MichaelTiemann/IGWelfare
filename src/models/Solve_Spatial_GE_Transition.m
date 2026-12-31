function GE_Path = Solve_Spatial_GE_Transition(Params_SS0, spec_path, Opts, FactorPath)
%% DYNAMIC SPATIAL GE TRANSITION SOLVER: FORWARD GUVENEN, BACKWARD HIRANO-TODA, & MIT SS2 BRANCHING
% File: src/models/Solve_Spatial_GE_Transition.m
% Dynamic counterpart to Solve_Spatial_GE_Loop.m across t = 1..T_pts (_TxN = [T_pts x N_reg]):
%   1. Fix #1 (Hirano-Toda Backward Euler): dt-invariant no-arbitrage housing capitalization
%      Q_mult_TxN(t, k) capturing Day-0 LVT announcement jumps while matching stationary
%      (r_cap_0 / r_cap_m)^chi_k endpoints to machine precision (< 1e-15).
%   2. Fix #2 (Guvenen Backward Bellman + Forward Equity Push-Forward): eliminates stationary
%      Gamma_k* teleportation by stepping Gamma_k(t) -> Gamma_k(t+1) forward from Gamma_SS0
%      under collateral constraint k_f <= lambda_col(t) * a_f and tax rotation tau_k -> tau_a.
%   3. Cleanup #3 (Transitional Factor Ratios): accepts optional FactorPath.L_rel_TxN and
%      FactorPath.K_pub_rel_TxN for demographic labor-supply dilution and public-capital lift.
%   4. Cleanup #4 (Time-Indexed Duffy / ComCom Kernels): evaluates period-t firm upgrading
%      Pi_{f,k}(t) and household Rouwenhorst drift d_mu_z_TxN(t, k) continuously along rollout.
%   5. Two-Key SS1 -> SS2 Information Gate: defaults to Opts.Anticipate_SS2 = false (MIT branch
%      at t_SS2 inheriting actual Gamma_k(t_SS2) with zero pre-launch clairvoyance into SS1).

if nargin < 2 || isempty(spec_path)
    spec_path = struct('Code', 'SS0', 's_SS1', 0.0, 's_SS2', 0.0);
end
if nargin < 3 || isempty(Opts)
    Opts = struct();
end
if nargin < 4 || isempty(FactorPath)
    FactorPath = struct();
end

Regions = Params_SS0.Regions;
N_reg   = numel(Regions);
dt      = double(Params_SS0.dt);
T_pts   = numel(spec_path);

% 41-rung Guvenen firm Bellman + forward Kolmogorov push-forward is unconditional in transition:
use_dyn_bel    = true;
anticipate_ss2 = isfield(Opts, 'Anticipate_SS2') && logical(Opts.Anticipate_SS2);
do_qs_audit    = isfield(Opts, 'IncludeQuasiStaticAudit') && logical(Opts.IncludeQuasiStaticAudit);

% Structural baseline parameters (1-to-1 with Solve_Spatial_GE_Loop.m):
Base = extract_baseline_constants(Params_SS0, Regions, N_reg, dt, use_dyn_bel);

% Unpack continuous time-indexed policy schedules across t = 1..T_pts:
Sched = unpack_transition_schedule(Params_SS0, spec_path, Opts, Base, Regions, N_reg, dt, T_pts);

% Unpack optional transitional factor ratios (Cleanup #3; 1.0 default = 0-ULP baseline parity):
L_rel_TxN     = unpack_factor_mat(FactorPath, 'L_rel_TxN',     T_pts, N_reg);
K_pub_rel_TxN = unpack_factor_mat(FactorPath, 'K_pub_rel_TxN', T_pts, N_reg);

% Solve Baseline SS0 Firm Anchor once per region:
Gamma_SS0_cell = cell(1, N_reg);
Gamma_SS0_str  = struct();
for k = 1:N_reg
    ft = ['Firm_', Regions{k}];
    [Base.Z0_vec(k), Base.sh0_vec(k), Gam0_k, Base.V0_cell{k}] = solve_guvenen_stationary( ...
        Base.w0_vec(k), Base.r_ann_0, Base.alpha_k, Base.lam_col_0, Base.delta_ann, ...
        Base.tau_k_0, Base.tau_a_0, dt, Base.zf_mat(k, :), Base.pi_f_0, ...
        Base.beta_f_an, use_dyn_bel, Base.a_f_grid);
    Gamma_SS0_cell{k} = Gam0_k;
    Gamma_SS0_str.(ft)= Gam0_k;
end

% Optional custom initial firm distribution (e.g., midpoint-corrected splice diagnostics):
Gamma_init_run = Gamma_SS0_cell;
if isfield(Opts, 'Gamma_Init') && isstruct(Opts.Gamma_Init)
    for k = 1:N_reg
        ft = ['Firm_', Regions{k}];
        if isfield(Opts.Gamma_Init, ft) && ~isempty(Opts.Gamma_Init.(ft))
            Gamma_init_run{k} = double(Opts.Gamma_Init.(ft));
        end
    end
end

% Detect Two-Key SS2 branch index: under unannounced MIT, no node with t_yr_start < SS2_Launch_Yr
% can observe or capitalize SS2 prior to the statutory unlock year:
t_branch = [];
if isfield(Opts, 'SS2_BranchIdx') && ~isempty(Opts.SS2_BranchIdx)
    tb_cand = round(double(Opts.SS2_BranchIdx));
    if tb_cand > 1 && tb_cand <= T_pts
        t_branch = tb_cand;
    end
elseif ~anticipate_ss2 && isfield(spec_path, 't_yr_start') && isfield(spec_path, 'SS2_Launch_Yr') ...
        && isfinite(spec_path(1).SS2_Launch_Yr)
    yr_nodes = reshape([spec_path.t_yr_start], [], 1);
    idx_s2   = find((yr_nodes >= double(spec_path(1).SS2_Launch_Yr) - 1e-9) & (Sched.s2_t > 1e-9), 1, 'first');
    if ~isempty(idx_s2) && idx_s2 > 1
        t_branch = idx_s2;
    end
else
    idx_s2 = find(Sched.s2_t > 1e-9, 1, 'first');
    if ~isempty(idx_s2) && idx_s2 > 1
        t_branch = idx_s2;
    end
end

% Opt-in Closed-Loop Satellite Spatial GE feedback (Transit 250m & Gender-Gap Care/Spread; default false = 0-ULP parity):
en_tr_ge  = isfield(Opts, 'Enable_Transit250m_GE_Feedback') && logical(Opts.Enable_Transit250m_GE_Feedback);
en_gpg_ge = isfield(Opts, 'Enable_GenderGap_GE_Feedback')   && logical(Opts.Enable_GenderGap_GE_Feedback);
en_sat_ge = en_tr_ge || en_gpg_ge;
yr_ge_col = ((0:(T_pts - 1))') * dt;
if isfield(spec_path, 't_yr_start')
    yr_cand = reshape([spec_path.t_yr_start], [], 1);
    if numel(yr_cand) == T_pts
        yr_ge_col = double(yr_cand);
    end
end
L_eff_TxN = L_rel_TxN;
K_eff_TxN = K_pub_rel_TxN;
TrFB_Out  = struct('Active', false);
GpgFB_Out = struct('Active', false);

% Execute Single-Foresight or Two-Key MIT-Branched Dynamic Transition:
if ~anticipate_ss2 && ~isempty(t_branch)
    if isfield(Opts, 'Precomputed_SS1') && isstruct(Opts.Precomputed_SS1) ...
            && isfield(Opts.Precomputed_SS1, 'Gamma_Hist_Cell')
        Pre1 = Opts.Precomputed_SS1;
        Leg1 = struct('w_mult_TxN', Pre1.w_mult_TxN, 'w_stat_end_1xN', Pre1.w_stat_end_1xN, ...
            'Q_mult_TxN', Pre1.Q_mult_TxN, 'Q_stat_TxN', Pre1.Q_stat_TxN, ...
            'Z_ratio_TxN', Pre1.Z_tfp_ratio_TxN, 'zh_share_TxN', Pre1.zh_eq_share_TxN, ...
            'Gamma_hist', {Pre1.Gamma_Hist_Cell}, 'max_iter_used', Pre1.MaxWageIterUsed, ...
            'max_fp_err', Pre1.MaxWageFixedPtErr);
        if en_sat_ge
            spec_ss1_cf = strip_ss2_from_spec_path(spec_path, t_branch);
            Sched_SS1   = unpack_transition_schedule(Params_SS0, spec_ss1_cf, Opts, Base, Regions, N_reg, dt, T_pts);
            [~, L_ss1_TxN, K_ss1_TxN, TrFB_1, GpgFB_1] = apply_satellite_ge_schedule(Params_SS0, Sched_SS1, L_rel_TxN, K_pub_rel_TxN, yr_ge_col, Opts);
        end
    else
        spec_ss1_cf = strip_ss2_from_spec_path(spec_path, t_branch);
        Sched_SS1   = unpack_transition_schedule(Params_SS0, spec_ss1_cf, Opts, Base, Regions, N_reg, dt, T_pts);
        if en_sat_ge
            [Sched_SS1, L_ss1_TxN, K_ss1_TxN, TrFB_1, GpgFB_1] = apply_satellite_ge_schedule(Params_SS0, Sched_SS1, L_rel_TxN, K_pub_rel_TxN, yr_ge_col, Opts);
        else
            L_ss1_TxN = L_rel_TxN;
            K_ss1_TxN = K_pub_rel_TxN;
        end
        Leg1        = solve_transition_leg(Sched_SS1, 1:T_pts, Gamma_init_run, Base, Opts, ...
                                           L_ss1_TxN, K_ss1_TxN);
    end

    % Extract actual accumulated firm distribution entering t_branch (zero teleportation):
    Gamma_branch_cell = cell(1, N_reg);
    for k = 1:N_reg
        Gamma_branch_cell{k} = Leg1.Gamma_hist{k}(:, :, t_branch);
    end

    % Leg 2: Unlock SS2 at t_branch..T_pts from actual Gamma_branch_cell
    sub_2 = t_branch:T_pts;
    if en_sat_ge
        [Sched, L_s2_TxN, K_s2_TxN, TrFB_2, GpgFB_2] = apply_satellite_ge_schedule(Params_SS0, Sched, L_rel_TxN, K_pub_rel_TxN, yr_ge_col, Opts);
        pre_1     = 1:(t_branch - 1);
        L_eff_TxN = [L_ss1_TxN(pre_1, :); L_s2_TxN(sub_2, :)];
        K_eff_TxN = [K_ss1_TxN(pre_1, :); K_s2_TxN(sub_2, :)];
        if TrFB_2.Active,  TrFB_Out  = splice_transit_fb(TrFB_1, TrFB_2, pre_1, sub_2); end
        if GpgFB_2.Active, GpgFB_Out = splice_gpg_fb(GpgFB_1, GpgFB_2, pre_1, sub_2);   end
    end
    Leg2  = solve_transition_leg(Sched, sub_2, Gamma_branch_cell, Base, Opts, ...
                                 L_eff_TxN(sub_2, :), K_eff_TxN(sub_2, :));

    Out = splice_transition_legs(Leg1, Leg2, t_branch, T_pts, N_reg);
else
    if en_sat_ge
        [Sched, L_eff_TxN, K_eff_TxN, TrFB_Out, GpgFB_Out] = apply_satellite_ge_schedule(Params_SS0, Sched, L_rel_TxN, K_pub_rel_TxN, yr_ge_col, Opts);
    end
    Out = solve_transition_leg(Sched, 1:T_pts, Gamma_init_run, Base, Opts, ...
                               L_eff_TxN, K_eff_TxN);
end

Gamma_End_str = struct();
for k = 1:N_reg
    ft = ['Firm_', Regions{k}];
    Gamma_End_str.(ft) = Out.Gamma_hist{k}(:, :, T_pts);
end

GE_Path = struct();
GE_Path.w_mult_TxN         = Out.w_mult_TxN;
GE_Path.Q_mult_TxN         = Out.Q_mult_TxN;
GE_Path.Q_stat_TxN         = Out.Q_stat_TxN;
GE_Path.w_stat_end_1xN     = Out.w_stat_end_1xN;
GE_Path.Q_stat_end_1xN     = Out.Q_stat_TxN(T_pts, :);
GE_Path.d_mu_z_TxN         = Sched.d_mu_z_TxN;
GE_Path.p_zh_upgrade_TxN   = Sched.p_up_TxN;
GE_Path.p_zl_downgrade_TxN = Sched.p_dn_TxN;
GE_Path.Z_tfp_ratio_TxN    = Out.Z_ratio_TxN;
GE_Path.zh_eq_share_SS0    = Base.sh0_vec;
GE_Path.zh_eq_share_TxN    = Out.zh_share_TxN;
GE_Path.tau_a_firm_t       = Sched.tau_a_t;
GE_Path.tau_k_firm_t       = Sched.tau_k_t;
GE_Path.lambda_col_firm_t  = Sched.lam_col_t;
GE_Path.s_SS1_t            = Sched.s1_t;
GE_Path.s_SS2_t            = Sched.s2_t;
GE_Path.SS2_BranchIdx      = t_branch;
GE_Path.Anticipate_SS2     = anticipate_ss2;
GE_Path.Gamma_SS0          = Gamma_SS0_str;
GE_Path.Gamma_End          = Gamma_End_str;
GE_Path.Gamma_Hist_Cell    = Out.Gamma_hist;
GE_Path.MaxWageIterUsed        = Out.max_iter_used;
GE_Path.MaxWageFixedPtErr      = Out.max_fp_err;
GE_Path.L_rel_eff_TxN          = L_eff_TxN;
GE_Path.K_pub_rel_eff_TxN      = K_eff_TxN;
GE_Path.Effective_Earn_Mult_TxN= Out.w_mult_TxN .* L_eff_TxN;
GE_Path.Transit250m_GE         = TrFB_Out;
GE_Path.GenderGap_GE           = GpgFB_Out;

% Optional Quasi-Static vs. Dynamic Compounding Audit:
if do_qs_audit
    QS = eval_quasistatic_path(Sched, Base, L_eff_TxN, K_eff_TxN, T_pts, N_reg);
    GE_Path.QuasiStatic = QS;
    Audit = struct();
    Audit.Day0_Q_Jump_Delta_1xN       = Out.Q_mult_TxN(1, :) - QS.Q_mult_TxN(1, :);
    Audit.Peak_Wage_Overstate_1xN     = max(QS.w_mult_TxN  - Out.w_mult_TxN,  [], 1);
    Audit.Peak_TFP_Overstate_1xN      = max(QS.Z_ratio_TxN - Out.Z_ratio_TxN, [], 1);
    if ~isempty(t_branch)
        Audit.SS2_Launch_Wage_Overstate_1xN = QS.w_mult_TxN(t_branch, :)  - Out.w_mult_TxN(t_branch, :);
        Audit.SS2_Launch_TFP_Overstate_1xN  = QS.Z_ratio_TxN(t_branch, :) - Out.Z_ratio_TxN(t_branch, :);
        Audit.SS2_Launch_Q_Gap_1xN          = Out.Q_mult_TxN(t_branch, :) - QS.Q_mult_TxN(t_branch, :);
    end
    GE_Path.Audit = Audit;
end
end

%% ---- CORE SINGLE-FORESIGHT LEG SOLVER (BACKWARD EULER + BACKWARD-FORWARD GUVENEN) ----
function Leg = solve_transition_leg(Sched, idx_vec, Gamma_init_cell, Base, Opts, L_rel_sub, K_pub_sub)
idx_col  = idx_vec(:);
T_sub    = numel(idx_col);
N_reg    = Base.N_reg;
dt       = Base.dt;
n_af     = Base.n_af;
a_f_grid = Base.a_f_grid;

max_w_it = round(get_val(Opts, 'MaxWageIter', 45));
w_tol    = get_val(Opts, 'WageTol',  1e-12);
w_damp   = get_val(Opts, 'WageDamp', 0.50);

% 1. Fix #1: Hirano-Toda dt-invariant backward housing Euler recursion
r_cap_sub  = Sched.r_cap_TxN(idx_col, :);                             % [T_sub x N_reg]
Q_stat_sub = (Base.r_cap_0 ./ r_cap_sub) .^ Base.chi_land_1xN;        % [T_sub x N_reg]
if isfield(Sched, 'Q_supply_div_TxN')
    Q_stat_sub = Q_stat_sub ./ Sched.Q_supply_div_TxN(idx_col, :);
end
d_flow_sub = r_cap_sub .* Q_stat_sub;                                 % Annual service dividend
gross_dt   = (1.0 + r_cap_sub) .^ dt;                                 % [T_sub x N_reg]
phi_dt     = (gross_dt - 1.0) ./ r_cap_sub;                           % Exact dt annuity factor

Q_mult_sub = Q_stat_sub;
for t = (T_sub - 1):-1:1
    Q_mult_sub(t, :) = (d_flow_sub(t, :) .* phi_dt(t, :) + Q_mult_sub(t + 1, :)) ./ gross_dt(t, :);
end

% 2. Fix #2 + Cleanup #3 & #4: Vectorized dynamic Guvenen & safeguarded full-step MPL fixed point
w_mult_sub   = ones(T_sub, N_reg);
w_stat_end   = ones(1, N_reg);
Z_ratio_sub  = ones(T_sub, N_reg);
zh_share_sub = zeros(T_sub, N_reg) + Base.sh0_vec;
Gamma_hist   = cell(1, N_reg);

max_iter_used = 0;
max_fp_err    = 0.0;
ap_col        = a_f_grid;
a_row         = a_f_grid';
beta_dt       = Base.beta_f_an ^ dt;
idx_af_row    = 1:n_af;

r_ann_sub  = Sched.r_ann_t(idx_col);
lam_sub    = Sched.lam_col_t(idx_col);
tau_k_sub  = Sched.tau_k_t(idx_col);
tau_a_sub  = Sched.tau_a_t(idx_col);
r_dt_sub   = (1.0 + r_ann_sub) .^ dt - 1.0;
hold_a_sub = (1.0 - tau_a_sub) .^ dt;
net_k_sub  = 1.0 - tau_k_sub;
soe_sub    = ((Base.r_ann_0 + Base.delta_ann) ./ (r_ann_sub + Base.delta_ann)) ...
             .^ (Base.alpha_eff / (1.0 - Base.alpha_eff));
w_exp      = (1.0 - Base.alpha_k) / Base.alpha_k;

for k = 1:N_reg
    w0_k      = Base.w0_vec(k);
    Z0_k      = Base.Z0_vec(k);
    sh0_k     = Base.sh0_vec(k);
    zf_k      = Base.zf_mat(k, :);
    s2_agg    = Base.s2_agglom_vec(k);
    z_pow_row = zf_k .^ (1.0 / Base.alpha_k);

    % Stationary terminal anchor at idx_col(end) for backward firm Bellman boundary:
    t_end = idx_col(T_sub);
    [w_end_k, ~, ~, ~, V_end_k] = solve_region_stationary_ge( ...
        k, t_end, Sched, Base, L_rel_sub(T_sub, k), K_pub_sub(T_sub, k));
    w_stat_end(k) = w_end_k / w0_k;

    fac_sub_k  = (max(1e-4, L_rel_sub(:, k)) .^ (-Base.alpha_eff)) ...
                 .* (max(1e-4, K_pub_sub(:, k)) .^ Base.eta_G_pub);
    inf_sub_k  = 1.0 + Sched.infra_lift_TxN(idx_col, k);
    arr_base_k = 0.45 * Base.arrow_eta * s2_agg ...
                 * (Sched.prog_scale_t(idx_col) .* Sched.eta_deliv_TxN(idx_col, k));
    p_up_sub_k = Sched.p_up_TxN(idx_col, k);
    p_dn_sub_k = Sched.p_dn_TxN(idx_col, k);

    w_t_vec      = linspace(w0_k, w_end_k, T_sub)';
    w_target_vec = w_t_vec;
    Z_rat_vec_k  = ones(T_sub, 1);
    sh_vec_k     = zeros(T_sub, 1);
    pol_t_3d     = ones(n_af, 2, T_sub);
    pol_prev_3d  = zeros(n_af, 2, T_sub);
    Gam_k_3d     = zeros(n_af, 2, T_sub);
    prev_err     = Inf;
    use_damp     = false;

    for it_w = 1:max_w_it
        % Single vectorized 4D return tensor across all T_sub periods [n_af x n_af x 2 x T_sub]:
        w_fac_col   = Base.alpha_k * (((1.0 - Base.alpha_k) ./ max(1e-4, w_t_vec)) .^ w_exp);
        pi_star_Tx2 = w_fac_col * z_pow_row;
        spread_Tx2  = max(0.0, pi_star_Tx2 - (r_ann_sub + Base.delta_ann));
        R_Tx2       = hold_a_sub + net_k_sub .* (r_dt_sub + (spread_Tx2 * dt) .* lam_sub);
        cash_4d     = reshape(R_Tx2', [1, 1, 2, T_sub]) .* a_row - ap_col;
        F_4d        = log(max(0.0, cash_4d) + 1e-4);
        F_4d(cash_4d < -1e-10) = -Inf;

        % Pass A (Backward t = T_sub:-1:1): Firm Bellman policy given w_t_vec & V_end_k
        V_next = V_end_k;
        for t = T_sub:-1:1
            p_u  = p_up_sub_k(t);
            p_d  = p_dn_sub_k(t);
            EV_1 = (1.0 - p_u) * V_next(:, 1) + p_u * V_next(:, 2);
            EV_2 = p_d * V_next(:, 1) + (1.0 - p_d) * V_next(:, 2);
            if Base.use_dyn_bel
                [v1, pol_1] = max(F_4d(:, :, 1, t) + beta_dt * EV_1,  [], 1);
                [v2, pol_2] = max(F_4d(:, :, 2, t) + beta_dt * EV_2,  [], 1);
            else
                [v1, pol_1] = max(F_4d(:, :, 1, t) + beta_dt * EV_1', [], 1);
                [v2, pol_2] = max(F_4d(:, :, 2, t) + beta_dt * EV_2', [], 1);
            end
            pol_t_3d(:, 1, t) = pol_1(:);
            pol_t_3d(:, 2, t) = pol_2(:);
            V_next            = [v1(:), v2(:)];
        end

        % Pass B (Forward t = 1..T_sub): skipped if integer policy pol_t_3d is unchanged
        if it_w == 1 || ~isequal(pol_t_3d, pol_prev_3d)
            Gam_cur = Gamma_init_cell{k};
            for t = 1:T_sub
                Gam_k_3d(:, :, t) = Gam_cur;
                if t < T_sub
                    p_u        = p_up_sub_k(t);
                    p_d        = p_dn_sub_k(t);
                    Gam_post_a = [double(pol_t_3d(:, 1, t) == idx_af_row)' * Gam_cur(:, 1), ...
                                  double(pol_t_3d(:, 2, t) == idx_af_row)' * Gam_cur(:, 2)];
                    Gam_cur    = [Gam_post_a(:, 1) * (1.0 - p_u) + Gam_post_a(:, 2) * p_d, ...
                                  Gam_post_a(:, 1) * p_u         + Gam_post_a(:, 2) * (1.0 - p_d)];
                end
            end
            eq_Tx2       = reshape(sum(a_f_grid .* Gam_k_3d, 1), [2, T_sub])';
            eq_tot_t     = max(1e-12, eq_Tx2(:, 1) + eq_Tx2(:, 2));
            sh_vec_k     = eq_Tx2(:, 2) ./ eq_tot_t;
            Z_vec_k      = ((eq_Tx2 * z_pow_row') ./ eq_tot_t) .^ Base.alpha_k;
            Z_rat_vec_k  = Z_vec_k / max(1e-8, Z0_k);
            arrow_lift_t = 1.0 + arr_base_k .* (1.0 + 2.0 * max(0.0, sh_vec_k - sh0_k));
            w_target_vec = w0_k * (Z_rat_vec_k .^ 0.38) .* soe_sub .* arrow_lift_t .* inf_sub_k .* fac_sub_k;
            pol_prev_3d  = pol_t_3d;
        end

        fp_err = max(abs(w_target_vec - w_t_vec) ./ max(1e-8, abs(w0_k)));
        if fp_err < w_tol
            w_t_vec = w_target_vec;
            break;
        end
        if fp_err >= 0.95 * prev_err
            use_damp = true;
        end
        prev_err = fp_err;
        if use_damp
            w_t_vec = (1.0 - w_damp) * w_t_vec + w_damp * w_target_vec;
        else
            w_t_vec = w_target_vec;
        end
    end

    max_iter_used      = max(max_iter_used, it_w);
    max_fp_err         = max(max_fp_err, fp_err);
    w_mult_sub(:, k)   = w_t_vec / w0_k;
    Z_ratio_sub(:, k)  = Z_rat_vec_k;
    zh_share_sub(:, k) = sh_vec_k;
    Gamma_hist{k}      = Gam_k_3d;
end

Leg = struct('w_mult_TxN', w_mult_sub, 'w_stat_end_1xN', w_stat_end, 'Q_mult_TxN', Q_mult_sub, 'Q_stat_TxN', Q_stat_sub, ...
    'Z_ratio_TxN', Z_ratio_sub, 'zh_share_TxN', zh_share_sub, 'Gamma_hist', {Gamma_hist}, ...
    'max_iter_used', max_iter_used, 'max_fp_err', max_fp_err);
end

%% ---- STATIONARY HELPERS & QUASI-STATIC AUDIT ----
function [wm_k, Zm_k, shm_k, Gamm_k, Vm_k] = solve_region_stationary_ge( ...
    k, tg, Sched, Base, L_rel_k, K_rel_k, w_init_opt, V_init_opt)
w0_k       = Base.w0_vec(k);
Z0_k       = Base.Z0_vec(k);
sh0_k      = Base.sh0_vec(k);
zf_k       = Base.zf_mat(k, :);
s2_agg     = Base.s2_agglom_vec(k);
if nargin >= 7 && ~isempty(w_init_opt)
    wm_k = w_init_opt;
else
    wm_k = w0_k;
end
if nargin >= 8 && ~isempty(V_init_opt)
    Vm_k = V_init_opt;
else
    Vm_k = Base.V0_cell{k};
end

pi_f_m     = [1.0 - Sched.p_up_TxN(tg, k), Sched.p_up_TxN(tg, k); ...
              Sched.p_dn_TxN(tg, k),       1.0 - Sched.p_dn_TxN(tg, k)];
soe_deepen = ((Base.r_ann_0 + Base.delta_ann) / (Sched.r_ann_t(tg) + Base.delta_ann)) ...
             ^ (Base.alpha_eff / (1.0 - Base.alpha_eff));
fac_mult   = (max(1e-4, L_rel_k) ^ (-Base.alpha_eff)) * (max(1e-4, K_rel_k) ^ Base.eta_G_pub);

max_fp_it = 8 + 22 * double(Base.use_dyn_bel);
fp_tol    = 1e-9 * double(~Base.use_dyn_bel) + 1e-11 * double(Base.use_dyn_bel);
pol_prev  = [];
Zm_k      = Z0_k;
shm_k     = sh0_k;
Gamm_k    = [];
prev_err  = Inf;
use_damp  = false;

for fp_it = 1:max_fp_it
    [Zm_cand, shm_cand, Gamm_cand, Vm_k, pol_cur] = solve_guvenen_stationary( ...
        wm_k, Sched.r_ann_t(tg), Base.alpha_k, Sched.lam_col_t(tg), Base.delta_ann, ...
        Sched.tau_k_t(tg), Sched.tau_a_t(tg), Base.dt, zf_k, pi_f_m, ...
        Base.beta_f_an, Base.use_dyn_bel, Base.a_f_grid, Vm_k, pol_prev);
    if fp_it == 1 || ~isequal(pol_cur, pol_prev)
        Zm_k     = Zm_cand;
        shm_k    = shm_cand;
        Gamm_k   = Gamm_cand;
        pol_prev = pol_cur;
    end
    arrow_lift = 1.0 + 0.45 * Base.arrow_eta * s2_agg * Sched.prog_scale_t(tg) ...
                 * Sched.eta_deliv_TxN(tg, k) * (1.0 + 2.0 * max(0.0, shm_k - sh0_k));
    wm_target  = w0_k * ((Zm_k / max(1e-8, Z0_k)) ^ 0.38) * soe_deepen * arrow_lift ...
                 * (1.0 + Sched.infra_lift_TxN(tg, k)) * fac_mult;
    fp_err     = abs(wm_target - wm_k);
    if fp_err < fp_tol
        wm_k = wm_target;
        break;
    end
    if fp_err >= 0.95 * prev_err
        use_damp = true;
    end
    prev_err = fp_err;
    if use_damp
        wm_k = 0.50 * wm_k + 0.50 * wm_target;
    else
        wm_k = wm_target;
    end
end
end

function QS = eval_quasistatic_path(Sched, Base, L_rel_TxN, K_pub_rel_TxN, T_pts, N_reg)
w_qs  = ones(T_pts, N_reg);
Z_qs  = ones(T_pts, N_reg);
sh_qs = zeros(T_pts, N_reg);
Q_qs  = (Base.r_cap_0 ./ Sched.r_cap_TxN) .^ Base.chi_land_1xN;
if isfield(Sched, 'Q_supply_div_TxN')
    Q_qs = Q_qs ./ Sched.Q_supply_div_TxN;
end
for k = 1:N_reg
    wm_prev = Base.w0_vec(k);
    Vm_prev = Base.V0_cell{k};
    for t = 1:T_pts
        [wm_k, Zm_k, shm_k, ~, Vm_prev] = solve_region_stationary_ge( ...
            k, t, Sched, Base, L_rel_TxN(t, k), K_pub_rel_TxN(t, k), wm_prev, Vm_prev);
        wm_prev     = wm_k;
        w_qs(t, k)  = wm_k / Base.w0_vec(k);
        Z_qs(t, k)  = Zm_k / max(1e-8, Base.Z0_vec(k));
        sh_qs(t, k) = shm_k;
    end
end
QS = struct('w_mult_TxN', w_qs, 'Q_mult_TxN', Q_qs, 'Z_ratio_TxN', Z_qs, 'zh_share_TxN', sh_qs);
end

function [Z_eff, zh_eq_share, Gamma, V, pol_idx] = solve_guvenen_stationary( ...
    w_k, r_ann, alpha_k, lam_col, delta_ann, tau_k, tau_a, dt, z_pair, pi_f, ...
    beta_ann, use_dyn_bel, a_f_grid, V_init, pol_prev)
beta_dt   = beta_ann ^ dt;
n_af      = numel(a_f_grid);
z_row     = z_pair(:)';
R_k       = eval_firm_gross_return(w_k, r_ann, alpha_k, lam_col, delta_ann, tau_k, tau_a, dt, z_row);
ap_col    = a_f_grid;
a_row     = a_f_grid';
F_1       = build_firm_ret_slice(R_k(1), a_row, ap_col);
F_2       = build_firm_ret_slice(R_k(2), a_row, ap_col);

if nargin >= 14 && ~isempty(V_init)
    V = V_init;
else
    V = zeros(n_af, 2);
end
if nargin < 15
    pol_prev = [];
end
pol_old   = zeros(n_af, 2);
I_beta_pi = eye(2) - beta_dt * pi_f;
one_af    = zeros(n_af, 1) + 1.0;

for it = 1:30
    EV = V * pi_f';
    if use_dyn_bel
        [~, pol_1] = max(F_1 + beta_dt * EV(:, 1), [], 1);
        [~, pol_2] = max(F_2 + beta_dt * EV(:, 2), [], 1);
    else
        [~, pol_1] = max(F_1 + beta_dt * EV(:, 1)', [], 1);
        [~, pol_2] = max(F_2 + beta_dt * EV(:, 2)', [], 1);
    end
    pol_idx = [pol_1(:), pol_2(:)];
    if it > 1 && isequal(pol_idx, pol_old)
        break;
    end
    pol_old = pol_idx;
    u1      = F_1(sub2ind([n_af, n_af], pol_idx(:, 1), (1:n_af)'));
    u2      = F_2(sub2ind([n_af, n_af], pol_idx(:, 2), (1:n_af)'));
    if use_dyn_bel
        N_h   = 2 * n_af;
        sf_h  = (1:N_h)';
        iap_h = [pol_idx(:, 1); pol_idx(:, 2)];
        P_how = zeros(N_h, N_h);
        P_how(sub2ind([N_h, N_h], sf_h, iap_h))        = [pi_f(1, 1) * one_af; pi_f(2, 1) * one_af];
        P_how(sub2ind([N_h, N_h], sf_h, n_af + iap_h)) = [pi_f(1, 2) * one_af; pi_f(2, 2) * one_af];
        V = reshape((eye(N_h) - beta_dt * P_how) \ [u1; u2], [n_af, 2]);
    else
        V = [u1, u2] / I_beta_pi';
    end
end

% Skip P^16384 matrix squaring when discrete integer policy is identical to previous wage step:
if ~isempty(pol_prev) && isequal(pol_idx, pol_prev)
    Z_eff       = NaN;
    zh_eq_share = NaN;
    Gamma       = [];
    return;
end

N_st   = 2 * n_af;
s_from = (1:N_st)';
iap_v  = [pol_idx(:, 1); pol_idx(:, 2)];
P_mat  = zeros(N_st, N_st);
lin_z1 = sub2ind([N_st, N_st], s_from, iap_v);
lin_z2 = sub2ind([N_st, N_st], s_from, n_af + iap_v);
P_mat(lin_z1) = P_mat(lin_z1) + [pi_f(1, 1) * one_af; pi_f(2, 1) * one_af];
P_mat(lin_z2) = P_mat(lin_z2) + [pi_f(1, 2) * one_af; pi_f(2, 2) * one_af];
P_pow = P_mat;
for it_sq = 1:14
    P_pow = P_pow * P_pow;
    P_pow = P_pow ./ sum(P_pow, 2);
end
p_dist = (ones(1, N_st) / N_st) * P_pow;
for it_pol = 1:4
    p_dist = p_dist * P_mat;
end
Gamma       = reshape(p_dist, [n_af, 2]);
eq_by_z     = sum(a_f_grid .* Gamma, 1);
zh_eq_share = eq_by_z(2) / max(1e-12, sum(eq_by_z));
Z_eff       = (sum(eq_by_z .* (z_row .^ (1.0 / alpha_k))) / max(1e-12, sum(eq_by_z))) ^ alpha_k;
end

function R_k = eval_firm_gross_return(w_k, r_ann, alpha_k, lam_col, delta_ann, tau_k, tau_a, dt, z_row)
r_dt        = (1.0 + r_ann) ^ dt - 1.0;
pi_star_ann = alpha_k * (((1.0 - alpha_k) / max(1e-4, w_k)) ^ ((1.0 - alpha_k) / alpha_k)) * (z_row .^ (1.0 / alpha_k));
spread_ann  = max(0.0, pi_star_ann - (r_ann + delta_ann));
R_k         = ((1.0 - tau_a) ^ dt) + (1.0 - tau_k) * (r_dt + (spread_ann * dt) * lam_col);
end

function F_mat = build_firm_ret_slice(R_z, a_row, ap_col)
cash          = R_z * a_row - ap_col;
valid         = (cash >= -1e-10);
F_mat         = log(max(0.0, cash) + 1e-4);
F_mat(~valid) = -Inf;
end

%% ---- SCHEDULE UNPACKING, LEG SPLICING, & BASELINE EXTRACTORS ----
function Base = extract_baseline_constants(Params_SS0, Regions, N_reg, dt, use_dyn_bel)
Base = struct();
Base.N_reg       = N_reg;
Base.dt          = dt;
Base.use_dyn_bel = use_dyn_bel;
Base.n_af        = 41;
Base.a_f_grid    = 25.0 * (linspace(0.04, 1.0, Base.n_af)' .^ 2.0);
Base.pi_f_0      = [0.85, 0.15; 0.15, 0.85];

Base.alpha_k     = get_val(Params_SS0, 'alpha_k', 0.330);
Base.nu_span     = get_val(Params_SS0, 'nu_span', 0.150);
Base.alpha_eff   = Base.alpha_k * (1.0 - Base.nu_span);
Base.eta_G_pub   = get_val(Params_SS0, 'eta_G_pub', 0.080);

delta_k_p  = get_val(Params_SS0, 'delta_k', (1.0 + 0.060)^dt - 1.0);
delta_ann  = (1.0 + delta_k_p)^(1.0 / dt) - 1.0;
if delta_ann <= 0.02 || delta_ann > 0.20
    delta_ann = 0.060;
end
Base.delta_ann = delta_ann;

r_per_0 = get_val(Params_SS0, 'r', (1.0 + 0.040)^dt - 1.0);
r_ann_0 = (1.0 + r_per_0)^(1.0 / dt) - 1.0;
if r_ann_0 <= 0.005 || r_ann_0 > 0.15
    r_ann_0 = 0.040;
end
Base.r_ann_0   = r_ann_0;
beta_f_dt      = get_val(Params_SS0, 'beta_firm', 0.9815 ^ dt);
Base.beta_f_an = beta_f_dt ^ (1.0 / dt);

Base.tau_a_0    = scalar_from_ptype(Params_SS0, 'tau_a',    ['Firm_', Regions{1}], 0.005);
Base.tau_k_0    = scalar_from_ptype(Params_SS0, 'tau_k',    ['Firm_', Regions{1}], 0.200);
Base.tau_b_0    = scalar_from_ptype(Params_SS0, 'tau_b',    ['HH_',   Regions{1}], 0.150);
Base.mu_maint_0 = scalar_from_ptype(Params_SS0, 'mu_maint', ['HH_',   Regions{1}], 0.040);
Base.lam_col_0  = get_val(Params_SS0, 'lambda_col', 1.800);
Base.r_cap_0    = Base.r_ann_0 + Base.mu_maint_0 + Base.tau_a_0;

if isfield(Params_SS0, 'lambda_col_sched') && numel(Params_SS0.lambda_col_sched) >= 3
    Base.lam_SS1 = double(Params_SS0.lambda_col_sched(2));
    Base.lam_SS2 = double(Params_SS0.lambda_col_sched(3));
else
    Base.lam_SS1 = 2.15;
    Base.lam_SS2 = 2.50;
end

Base.M_olig_0   = get_vec(Params_SS0, 'M_olig_SS0',      ones(1, N_reg));
Base.M_olig_1   = get_vec(Params_SS0, 'M_olig_SS1',      Base.M_olig_0);
Base.M_olig_2   = get_vec(Params_SS0, 'M_olig_SS2',      Base.M_olig_1);
Base.mu_monop_0 = get_vec(Params_SS0, 'mu_monop_SS0',    ones(1, N_reg));
Base.mu_monop_1 = get_vec(Params_SS0, 'mu_monop_SS1',    Base.mu_monop_0);
Base.mu_monop_2 = get_vec(Params_SS0, 'mu_monop_SS2',    Base.mu_monop_1);
Base.phi_loc_0  = get_vec(Params_SS0, 'phi_local_SS0',   0.12 * ones(1, N_reg));
Base.phi_loc_1  = get_vec(Params_SS0, 'phi_local_SS1',   Base.phi_loc_0);
Base.phi_loc_2  = get_vec(Params_SS0, 'phi_local_SS2',   Base.phi_loc_1);
Base.eta_SS1    = get_vec(Params_SS0, 'eta_delivery_SS1', ones(1, N_reg));
Base.eta_SS2    = get_vec(Params_SS0, 'eta_delivery_SS2', Base.eta_SS1);

Base.arrow_eta      = get_val(Params_SS0, 'eta_arrow_s2',        0.140);
land_dH_slope       = get_val(Params_SS0, 'kappa_land_dH_slope', 2.450);
Base.delta_H_1xN    = extract_delta_H(Params_SS0, Regions);
Base.theta_land_1xN = min(0.85, max(0.10, 1.0 - land_dH_slope * Base.delta_H_1xN));
Base.chi_land_1xN   = Base.theta_land_1xN ./ (1.0 + 1.80 * Base.delta_H_1xN);

Base.w0_vec        = zeros(1, N_reg);
Base.Z0_vec        = ones(1, N_reg);
Base.sh0_vec       = 0.50 * ones(1, N_reg);
Base.V0_cell       = cell(1, N_reg);
Base.zf_mat        = zeros(N_reg, 2);
Base.s2_agglom_vec = zeros(1, N_reg);
for k = 1:N_reg
    Base.w0_vec(k)        = scalar_from_ptype(Params_SS0, 'w_reg', ['HH_', Regions{k}], 1.00);
    zf_k                  = extract_firm_z_pair(Params_SS0, Regions{k}, k);
    Base.zf_mat(k, :)     = zf_k;
    Base.s2_agglom_vec(k) = max(0.0, (zf_k(2) / max(0.10, zf_k(1))) - 1.50);
end
end

function Sched = unpack_transition_schedule(Params_SS0, spec_path, Opts, Base, ~, N_reg, ~, T_pts)
s1_t         = zeros(T_pts, 1);
s2_t         = zeros(T_pts, 1);
r_ann_t      = zeros(T_pts, 1);
tau_a_t      = zeros(T_pts, 1);
tau_k_t      = zeros(T_pts, 1);
tau_b_t      = zeros(T_pts, 1);
lam_col_t    = zeros(T_pts, 1);
prog_scale_t = zeros(T_pts, 1);

eta_deliv_TxN  = ones(T_pts, N_reg);
infra_lift_TxN = zeros(T_pts, N_reg);
r_cap_TxN      = zeros(T_pts, N_reg);
p_up_TxN       = 0.15 * ones(T_pts, N_reg);
p_dn_TxN       = 0.15 * ones(T_pts, N_reg);
d_mu_z_TxN     = zeros(T_pts, N_reg);

def_m = get_val(Opts, 'PhaseIdx', 1);
has_dc_spec = false;
for t = 1:T_pts
    sp = spec_path(t);
    if isfield(sp, 'phi_DC_N') || isfield(sp, 'phi_DC_S')
        has_dc_spec = true;
    end
end
couple_ex = (isfield(Opts, 'CoupleExergyOverlay') && logical(Opts.CoupleExergyOverlay)) || has_dc_spec;
if couple_ex
    Ex0_ge = Compute_5Sector_Exergy_Equilibrium(Params_SS0, 'SS0', struct());
    Ex1_ge = Compute_5Sector_Exergy_Equilibrium(Params_SS0, 'SS1', struct());
    Ex2_ge = Compute_5Sector_Exergy_Equilibrium(Params_SS0, 'SS2', struct());
end

for t = 1:T_pts
    sp = spec_path(t);
    [s1, s2] = infer_phase_weights(sp, def_m);
    s1_t(t)  = s1;
    s2_t(t)  = s2;

    r_delta_p    = get_val(sp, 'r_delta', 0.0);
    r_ann_t(t)   = max(0.005, Base.r_ann_0 + r_delta_p);

    tau_a_def    = Base.tau_a_0 + s1 * (0.015 - Base.tau_a_0);
    tau_k_def    = Base.tau_k_0 + s1 * (0.120 - Base.tau_k_0);
    lam_def      = Base.lam_col_0 + (s1 - s2) * (Base.lam_SS1 - Base.lam_col_0) ...
                                  + s2 * (Base.lam_SS2 - Base.lam_col_0);

    tau_a_t(t)   = get_val(sp, 'tau_a_firm', get_val(sp, 'tau_a', tau_a_def));
    tau_k_t(t)   = get_val(sp, 'tau_k_firm', get_val(sp, 'tau_k', tau_k_def));
    tau_b_t(t)   = get_val(sp, 'tau_b', Base.tau_b_0);
    lam_col_t(t) = get_val(sp, 'lambda_col_firm', lam_def);

    M_def   = (1.0 - s1) * Base.M_olig_0   + (s1 - s2) * Base.M_olig_1   + s2 * Base.M_olig_2;
    mon_def = (1.0 - s1) * Base.mu_monop_0 + (s1 - s2) * Base.mu_monop_1 + s2 * Base.mu_monop_2;
    phi_def = (1.0 - s1) * Base.phi_loc_0  + (s1 - s2) * Base.phi_loc_1  + s2 * Base.phi_loc_2;

    M_olig_m   = get_vec_override(sp, 'M_olig_vec',    M_def);
    mu_monop_m = get_vec_override(sp, 'mu_monop_vec',  mon_def);
    phi_loc_m  = get_vec_override(sp, 'phi_local_vec', phi_def);

    eta_t = (1.0 - s2) * Base.eta_SS1 + s2 * Base.eta_SS2;
    eta_deliv_TxN(t, :) = eta_t;

    inf_t = (0.008 * s1 + 0.012 * s2) * eta_t;
    if couple_ex && (s1 > 0.0 || s2 > 0.0)
        t_ex   = min(size(Ex1_ge.Exergy_Gain_Reg_TxN, 1), t);
        d_ex_1 = Ex1_ge.Exergy_Gain_Reg_TxN(t_ex, :) - Ex0_ge.Exergy_Gain_Reg_TxN(t_ex, :);
        d_mk_1 = Ex1_ge.M_Olig_Reg_TxN(t_ex, :)      - Ex0_ge.M_Olig_Reg_TxN(t_ex, :);
        d_ex_2 = Ex2_ge.Exergy_Gain_Reg_TxN(t_ex, :) - Ex0_ge.Exergy_Gain_Reg_TxN(t_ex, :);
        d_mk_2 = Ex2_ge.M_Olig_Reg_TxN(t_ex, :)      - Ex0_ge.M_Olig_Reg_TxN(t_ex, :);
        d_ex_r = (s1 - s2) * d_ex_1 + s2 * d_ex_2;
        d_mk_r = (s1 - s2) * d_mk_1 + s2 * d_mk_2;
        inf_t  = max(-0.035, inf_t + 0.18 * d_ex_r - 0.12 * d_mk_r);
    end
    infra_lift_TxN(t, :) = inf_t;

    col_frac        = min(1.0, max(0.0, (lam_col_t(t) - Base.lam_col_0) / max(0.10, 2.50 - Base.lam_col_0)));
    prog_s          = min(1.0, 0.52 * s1 + 0.48 * col_frac);
    prog_scale_t(t) = prog_s;

    beq_wed        = 0.025 * max(0.0, tau_b_t(t) - Base.tau_b_0) + 0.0004 * s1 + 0.0038 * s2;
    r_cap_TxN(t, :)= max(1e-4, Base.r_ann_0 + Base.mu_maint_0 + tau_a_t(t) + beq_wed);

    d_monop    = max(0.0, mu_monop_m - Base.mu_monop_0);
    d_olig     = max(0.0, Base.M_olig_0 - M_olig_m);
    d_proc     = max(0.0, phi_loc_m - Base.phi_loc_0);
    comp_w     = eta_t .* (d_monop + 0.15 * d_olig);
    s2_agg     = Base.s2_agglom_vec;

    p_up_TxN(t, :)   = min(0.45, 0.15 + prog_s * (eta_t .* (0.020 + 0.090 * s2_agg)) + 0.015 * comp_w);
    p_dn_TxN(t, :)   = max(0.06, 0.15 - prog_s * (eta_t .* (0.015 + 0.050 * s2_agg)) - 0.010 * comp_w);
    monop_wt         = 0.65 * s1 + 0.20 * s2;
    d_mu_z_TxN(t, :) = monop_wt * (0.34 * comp_w + 0.008 * (eta_t .* d_proc .* (1.0 - 0.50 * Base.theta_land_1xN)));
end

Sched = struct('s1_t', s1_t, 's2_t', s2_t, 'r_ann_t', r_ann_t, 'tau_a_t', tau_a_t, ...
    'tau_k_t', tau_k_t, 'tau_b_t', tau_b_t, 'lam_col_t', lam_col_t, 'prog_scale_t', prog_scale_t, ...
    'eta_deliv_TxN', eta_deliv_TxN, 'infra_lift_TxN', infra_lift_TxN, 'r_cap_TxN', r_cap_TxN, ...
    'p_up_TxN', p_up_TxN, 'p_dn_TxN', p_dn_TxN, 'd_mu_z_TxN', d_mu_z_TxN);
end

function [s1, s2] = infer_phase_weights(sp, def_m)
if isfield(sp, 's_SS1') && ~isempty(sp.s_SS1)
    s1 = min(1.0, max(0.0, double(sp.s_SS1)));
    s2 = min(s1,  max(0.0, get_val(sp, 's_SS2', 0.0)));
    return;
end
if isfield(sp, 'Code') && ~isempty(sp.Code)
    if strcmpi(sp.Code, 'SS0')
        s1 = 0.0; s2 = 0.0; return;
    elseif strcmpi(sp.Code, 'SS2')
        s1 = 1.0; s2 = 1.0; return;
    elseif strcmpi(sp.Code, 'SS1')
        s1 = 1.0; s2 = 0.0; return;
    end
end
s1 = 1.0;
s2 = double(def_m >= 2);
end

function sp_cf = strip_ss2_from_spec_path(spec_path, t_branch)
sp_cf = spec_path;
T_pts = numel(sp_cf);
if isfield(sp_cf, 'tau_a_SS1')
    for t = 1:T_pts
        sp_cf(t).Code            = 'SS1';
        sp_cf(t).s_SS2           = 0.0;
        sp_cf(t).r_delta         = sp_cf(t).r_delta_SS1;
        sp_cf(t).tau_a_firm      = sp_cf(t).tau_a_SS1;
        sp_cf(t).tau_k_firm      = sp_cf(t).tau_k_SS1;
        sp_cf(t).tau_b           = sp_cf(t).tau_b_SS1;
        sp_cf(t).lambda_col_firm = sp_cf(t).lambda_col_SS1;
        sp_cf(t).M_olig_vec      = sp_cf(t).M_olig_SS1;
        sp_cf(t).mu_monop_vec    = sp_cf(t).mu_monop_SS1;
        sp_cf(t).phi_local_vec   = sp_cf(t).phi_local_SS1;
    end
else
    t_hold = max(1, t_branch - 1);
    for t = t_branch:T_pts
        sp_cf(t)       = sp_cf(t_hold);
        sp_cf(t).s_SS2 = 0.0;
    end
end
end

function Out = splice_transition_legs(Leg1, Leg2, t_branch, T_pts, N_reg)
pre = 1:(t_branch - 1);
Out = struct();
Out.w_mult_TxN    = [Leg1.w_mult_TxN(pre, :);   Leg2.w_mult_TxN];
Out.Q_mult_TxN    = [Leg1.Q_mult_TxN(pre, :);   Leg2.Q_mult_TxN];
Out.Q_stat_TxN     = [Leg1.Q_stat_TxN(pre, :);   Leg2.Q_stat_TxN];
Out.w_stat_end_1xN = Leg2.w_stat_end_1xN;
Out.Z_ratio_TxN   = [Leg1.Z_ratio_TxN(pre, :);  Leg2.Z_ratio_TxN];
Out.zh_share_TxN  = [Leg1.zh_share_TxN(pre, :); Leg2.zh_share_TxN];
Out.max_iter_used = max(Leg1.max_iter_used, Leg2.max_iter_used);
Out.max_fp_err    = max(Leg1.max_fp_err,    Leg2.max_fp_err);
Out.Gamma_hist    = cell(1, N_reg);
for k = 1:N_reg
    G_all = zeros(size(Leg1.Gamma_hist{k}, 1), 2, T_pts);
    G_all(:, :, pre)          = Leg1.Gamma_hist{k}(:, :, pre);
    G_all(:, :, t_branch:end) = Leg2.Gamma_hist{k};
    Out.Gamma_hist{k}         = G_all;
end
end

function M = unpack_factor_mat(FactorPath, fld, T_pts, N_reg)
if isstruct(FactorPath) && isfield(FactorPath, fld) && ~isempty(FactorPath.(fld))
    M = double(FactorPath.(fld));
    if size(M, 1) == N_reg && size(M, 2) == T_pts && T_pts ~= N_reg
        M = M';
    end
else
    M = ones(T_pts, N_reg);
end
end

function vec = get_vec_override(sp, fld, def_vec)
if isfield(sp, fld) && ~isempty(sp.(fld)) && numel(sp.(fld)) >= numel(def_vec)
    vec = double(sp.(fld)(1:numel(def_vec)));
    vec = vec(:)';
else
    vec = def_vec(:)';
end
end

function dH = extract_delta_H(P, Regions)
N = numel(Regions);
if isfield(P, 'delta_H_vec') && numel(P.delta_H_vec) >= N
    dH = double(P.delta_H_vec(1:N));
    dH = dH(:)';
elseif isfield(P, 'delta_H') && isstruct(P.delta_H)
    dH = cellfun(@(r) get_val(P.delta_H, ['HH_', r], get_val(P.delta_H, r, 0.20)), Regions);
    dH = dH(:)';
elseif isfield(P, 'DataSpec') && isstruct(P.DataSpec) && isfield(P.DataSpec, 'Regions_Table') ...
        && ismember('delta_H', P.DataSpec.Regions_Table.Properties.VariableNames)
    dH = double(P.DataSpec.Regions_Table.delta_H(1:N))';
else
    Q0 = cellfun(@(r) scalar_from_ptype(P, 'Q_reg_base', ['HH_', r], scalar_from_ptype(P, 'Q_reg', ['HH_', r], 1.5)), Regions);
    dH = min(0.38, max(0.08, 0.37 ./ max(1.0, Q0 / min(Q0))));
    dH = dH(:)';
end
end

function zf_pair = extract_firm_z_pair(P, reg, k)
def_mat = [0.70, 0.75, 0.83, 0.90; 1.15, 1.28, 1.50, 1.75];
if isfield(P, 'Regions') && numel(P.Regions) == 5
    def_mat = def_mat(:, [1, 1, 2, 3, 4]);
end
ft     = ['Firm_', reg];
fn_reg = ['z_f_',  reg];
if isfield(P, 'z_f_grid') && isstruct(P.z_f_grid) && isfield(P.z_f_grid, ft) && numel(P.z_f_grid.(ft)) >= 2
    zf_pair = P.z_f_grid.(ft)(1:2);
elseif isfield(P, fn_reg) && numel(P.(fn_reg)) >= 2
    zf_pair = P.(fn_reg)(1:2);
elseif isfield(P, 'z_firm_low_vec') && isfield(P, 'z_firm_high_vec') ...
        && numel(P.z_firm_low_vec) >= k && numel(P.z_firm_high_vec) >= k
    zf_pair = [P.z_firm_low_vec(k), P.z_firm_high_vec(k)];
elseif isfield(P, 'DataSpec') && isstruct(P.DataSpec) && isfield(P.DataSpec, 'Regions_Table') ...
        && ismember('z_firm_low', P.DataSpec.Regions_Table.Properties.VariableNames)
    T_r     = P.DataSpec.Regions_Table;
    zf_pair = [T_r.z_firm_low(k), T_r.z_firm_high(k)];
else
    zf_pair = def_mat(:, min(k, size(def_mat, 2)))';
end
zf_pair = double(zf_pair(:)');
end

function v = scalar_from_ptype(P, fld, key, defv)
if isfield(P, fld)
    x = P.(fld);
    if isstruct(x) && isfield(x, key) && ~isempty(x.(key))
        v = double(x.(key));
        return;
    elseif isnumeric(x) && isscalar(x)
        v = double(x);
        return;
    end
end
v = defv;
end

function vec = get_vec(P, fld, def_vec)
if isfield(P, fld) && isnumeric(P.(fld)) && numel(P.(fld)) >= numel(def_vec)
    vec = double(P.(fld)(1:numel(def_vec)));
    vec = vec(:)';
else
    vec = def_vec(:)';
end
end

function v = get_val(S, fld, defv)
if isstruct(S) && isfield(S, fld) && ~isempty(S.(fld)) && isnumeric(S.(fld)) && isscalar(S.(fld))
    v = double(S.(fld));
else
    v = defv;
end
end

function [Sched_Out, L_out, K_out, TrFB, GpgFB] = apply_satellite_ge_schedule(Params_SS0, Sched_In, L_in, K_in, yr_col, Opts)
TrFB      = Resolve_Transit250m_Spatial_GE_Feedback(Params_SS0, Sched_In.s1_t, Sched_In.s2_t, Opts);
GpgFB     = Resolve_GenderGap_Spatial_GE_Feedback(Params_SS0, Sched_In.s1_t, Sched_In.s2_t, yr_col, Opts);
Sched_Out = Sched_In;
if TrFB.Active
    Sched_Out.Q_supply_div_TxN = TrFB.Q_supply_div_TxN;
end
if GpgFB.Active
    rspr_col            = GpgFB.r_sov_spread_add_T(:);
    Sched_Out.r_ann_t   = max(1e-4, Sched_Out.r_ann_t   + rspr_col);
    Sched_Out.r_cap_TxN = max(1e-4, Sched_Out.r_cap_TxN + rspr_col);
end
L_out = L_in .* TrFB.L_rel_mult_TxN .* GpgFB.L_rel_mult_TxN;
K_out = K_in .* TrFB.K_pub_rel_mult_TxN;
end

function Gpg_Sp = splice_gpg_fb(G1, G2, pre_1, sub_2)
Gpg_Sp = G2;
Gpg_Sp.Care_Comp_TxN       = [G1.Care_Comp_TxN(pre_1, :);       G2.Care_Comp_TxN(sub_2, :)];
Gpg_Sp.Occ_Comp_TxN        = [G1.Occ_Comp_TxN(pre_1, :);        G2.Occ_Comp_TxN(sub_2, :)];
Gpg_Sp.L_rel_mult_TxN      = [G1.L_rel_mult_TxN(pre_1, :);      G2.L_rel_mult_TxN(sub_2, :)];
Gpg_Sp.Emig_Rate_Delta_TxN = [G1.Emig_Rate_Delta_TxN(pre_1, :); G2.Emig_Rate_Delta_TxN(sub_2, :)];
Gpg_Sp.S3_Slack_Add_TxN    = [G1.S3_Slack_Add_TxN(pre_1, :);    G2.S3_Slack_Add_TxN(sub_2, :)];
Gpg_Sp.OPEX_GDP_Flow_T     = [G1.OPEX_GDP_Flow_T(pre_1);        G2.OPEX_GDP_Flow_T(sub_2)];
Gpg_Sp.Net_Debt_Add_GDP_T  = [G1.Net_Debt_Add_GDP_T(pre_1);     G2.Net_Debt_Add_GDP_T(sub_2)];
Gpg_Sp.r_sov_spread_add_T  = [G1.r_sov_spread_add_T(pre_1);     G2.r_sov_spread_add_T(sub_2)];
end

function TrFB_Sp = splice_transit_fb(TrFB_1, TrFB_2, pre_1, sub_2)
TrFB_Sp = TrFB_2;
TrFB_Sp.dA_250m_TxN          = [TrFB_1.dA_250m_TxN(pre_1, :);          TrFB_2.dA_250m_TxN(sub_2, :)];
TrFB_Sp.Freed_Comm_FTE_TxN   = [TrFB_1.Freed_Comm_FTE_TxN(pre_1, :);   TrFB_2.Freed_Comm_FTE_TxN(sub_2, :)];
TrFB_Sp.Q_supply_div_TxN     = [TrFB_1.Q_supply_div_TxN(pre_1, :);     TrFB_2.Q_supply_div_TxN(sub_2, :)];
TrFB_Sp.L_rel_mult_TxN       = [TrFB_1.L_rel_mult_TxN(pre_1, :);       TrFB_2.L_rel_mult_TxN(sub_2, :)];
TrFB_Sp.K_pub_rel_mult_TxN   = [TrFB_1.K_pub_rel_mult_TxN(pre_1, :);   TrFB_2.K_pub_rel_mult_TxN(sub_2, :)];
TrFB_Sp.Ebar_Mult_TxN        = [TrFB_1.Ebar_Mult_TxN(pre_1, :);        TrFB_2.Ebar_Mult_TxN(sub_2, :)];
TrFB_Sp.Imported_Fuel_Mult_T = [TrFB_1.Imported_Fuel_Mult_T(pre_1, :); TrFB_2.Imported_Fuel_Mult_T(sub_2, :)];
end
