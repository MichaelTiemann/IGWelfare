function test_spatial_ge_transition()
%% UNIT & DIAGNOSTIC AUDIT: SOLVE_SPATIAL_GE_TRANSITION VS. QUASI-STATIC & MIDPOINT GE
% File: tests/test_spatial_ge_transition.m
% Pure in-memory verification (zero writes to tests/output/ golden masters):
%   Gate 1: Zero-perturbation SS0 flat-path identity
%   Gate 2: Long-horizon ergodic convergence to Solve_Spatial_GE_Loop (SS1 & SS2)
%   Gate 3: Continuous-time dt = 3 vs. dt = 5 discretization consistency
%   Gate 4: Two-Key Plan B causality (0-ULP pre-branch isolation) + Error #1/#2 directionality
%   Gate 5: Midpoint GE vs. transition, midpoint-corrected Yr-60 evolution, & terminal re-anchor
%   Gate 6: Transitional (L_rel, K_pub_rel) MPL factor-ratio scaling & 0-ULP default parity

[P0, Regions] = Ensure_Workbench_Initialized(struct(), struct());
enable_vfi_cpu_accel();

N_reg = numel(Regions);
dt0   = double(P0.dt);

Opts_dyn = struct('DynamicGuvenenBellman', true, 'Anticipate_SS2', false, 'IncludeQuasiStaticAudit', true);

fprintf('\n=== [test_spatial_ge_transition] Regions: [%s] | N_reg = %d | dt = %g ===\n', ...
    strjoin(Regions, ', '), N_reg, dt0);

%% 1. Gate 1: Zero-Perturbation SS0 Flat-Path Identity
[spec_ss0, ~] = Build_Spatial_GE_SpecPath(P0, struct(), struct('LaunchPlan', 'SS0_Flat', 'Horizon_Yrs', 60.0));
GE_ss0        = Solve_Spatial_GE_Transition(P0, spec_ss0, Opts_dyn);

err_w0 = max(abs(GE_ss0.w_mult_TxN(:)      - 1.0));
err_Q0 = max(abs(GE_ss0.Q_mult_TxN(:)      - 1.0));
err_Z0 = max(abs(GE_ss0.Z_tfp_ratio_TxN(:) - 1.0));
err_mu = max(abs(GE_ss0.d_mu_z_TxN(:)));
err_G0 = max(cellfun(@(r) max(abs(GE_ss0.Gamma_End.(['Firm_', r])(:) - GE_ss0.Gamma_SS0.(['Firm_', r])(:))), Regions));

assert(err_w0 < 1e-13, 'SS0 flat wage identity drifted: %.3e', err_w0);
assert(err_Q0 < 1e-13, 'SS0 flat housing identity drifted: %.3e', err_Q0);
assert(err_Z0 < 1e-13, 'SS0 flat TFP identity drifted: %.3e', err_Z0);
assert(err_mu < 1e-14, 'SS0 flat Rouwenhorst drift non-zero: %.3e', err_mu);
assert(err_G0 < 1e-11, 'SS0 flat Gamma stationary distribution drifted: %.3e', err_G0);
fprintf('[PASS] Gate 1 (SS0 Zero-Perturbation): max |dw|=%.2e, |dQ|=%.2e, |dGamma|=%.2e\n', err_w0, err_Q0, err_G0);

%% 2. Gate 2: Long-Horizon Ergodic Convergence to Solve_Spatial_GE_Loop (SS1 & SS2)
% 2A: Canonical Markov mode (DynamicGuvenenBellman = false).
% Solve_Spatial_GE_Loop runs max_fp_it = 8 damped steps (1 - 2^-8 = 255/256 of step).
hor_erg_can    = 250.0 * dt0;
[sp_e1_can, ~] = Build_Spatial_GE_SpecPath(P0, struct(), struct('LaunchPlan', 'SS1_Only', 'Horizon_Yrs', hor_erg_can));
GE_e1_can      = Solve_Spatial_GE_Transition(P0, sp_e1_can, struct('DynamicGuvenenBellman', false, 'IncludeQuasiStaticAudit', false));
GE_s1_can      = Solve_Spatial_GE_Loop(P0, sp_e1_can(end), struct('PhaseIdx', 1, 'DynamicGuvenenBellman', false));

w_can_8step   = 1.0 + (1.0 - 2.0^(-8)) * (GE_e1_can.w_mult_TxN(end, :) - 1.0);
dZ_can        = max(abs(GE_e1_can.Z_tfp_ratio_TxN(end, :) - GE_s1_can.Z_tfp_ratio_vec));
dw_can_exact8 = max(abs(w_can_8step - GE_s1_can.w_mult_vec));
dw_can_raw8   = max(abs(GE_e1_can.w_mult_TxN(end, :) - GE_s1_can.w_mult_vec));
assert(dZ_can        < 1e-10, 'Canonical SS1 ergodic TFP mismatch: %.3e', dZ_can);
assert(dw_can_exact8 < 1e-10, 'Canonical SS1 8-step wage operator mismatch: %.3e', dw_can_exact8);
assert(max(abs(GE_e1_can.Q_mult_TxN(end, :) - GE_s1_can.Q_mult_vec)) < 1e-12, 'Canonical SS1 ergodic Q mismatch');

% 2B: Dynamic 41-rung Bellman mode (DynamicGuvenenBellman = true, max_fp_it = 30 in Loop)
hor_erg_dyn    = 600.0 * dt0;
[spec_erg2, ~] = Build_Spatial_GE_SpecPath(P0, struct(), struct('LaunchPlan', 'B', 'Horizon_Yrs', hor_erg_dyn));
GE_erg2        = Solve_Spatial_GE_Transition(P0, spec_erg2, struct('DynamicGuvenenBellman', true, 'IncludeQuasiStaticAudit', false));
GE_stat2       = Solve_Spatial_GE_Loop(P0, spec_erg2(end), struct('PhaseIdx', 2, 'DynamicGuvenenBellman', true));

dw_erg_dyn = max(abs(GE_erg2.w_mult_TxN(end, :) - GE_stat2.w_mult_vec));
dQ_erg_dyn = max(abs(GE_erg2.Q_mult_TxN(end, :) - GE_stat2.Q_mult_vec));
assert(dQ_erg_dyn < 1e-12, 'Dynamic SS2 ergodic Q mismatch: %.3e', dQ_erg_dyn);
assert(dw_erg_dyn < 5e-3,  'Dynamic SS2 ergodic wage mismatch too large: %.4e', dw_erg_dyn);
fprintf('[PASS] Gate 2 (Ergodic Parity): canonical 8-step |dw|=%.2e (Loop 8-it gap=%.2e), dynamic |dw_SS2|=%.2e, |dQ_SS2|=%.2e\n', ...
    dw_can_exact8, dw_can_raw8, dw_erg_dyn, dQ_erg_dyn);

%% 3. Gate 3: Continuous-Time dt = 3 vs. dt = 5 Grid Consistency
P_dt3 = P0; P_dt3.dt = 3;
P_dt5 = P0; P_dt5.dt = 5;
if isfield(P0, 'delta_k') && isnumeric(P0.delta_k) && isscalar(P0.delta_k)
    d_ann = (1.0 + double(P0.delta_k))^(1.0 / dt0) - 1.0;
    P_dt3.delta_k = (1.0 + d_ann)^3 - 1.0;
    P_dt5.delta_k = (1.0 + d_ann)^5 - 1.0;
end
if isfield(P0, 'r') && isnumeric(P0.r) && isscalar(P0.r)
    r_ann = (1.0 + double(P0.r))^(1.0 / dt0) - 1.0;
    P_dt3.r = (1.0 + r_ann)^3 - 1.0;
    P_dt5.r = (1.0 + r_ann)^5 - 1.0;
end
if isfield(P0, 'beta_firm') && isnumeric(P0.beta_firm) && isscalar(P0.beta_firm)
    b_ann = double(P0.beta_firm)^(1.0 / dt0);
    P_dt3.beta_firm = b_ann^3;
    P_dt5.beta_firm = b_ann^5;
end

[sp_3, M_3] = Build_Spatial_GE_SpecPath(P_dt3, struct(), struct('LaunchPlan', 'B', 'Horizon_Yrs', 60.0));
[sp_5, M_5] = Build_Spatial_GE_SpecPath(P_dt5, struct(), struct('LaunchPlan', 'B', 'Horizon_Yrs', 60.0));
GE_3        = Solve_Spatial_GE_Transition(P_dt3, sp_3, struct('DynamicGuvenenBellman', true, 'IncludeQuasiStaticAudit', false));
GE_5        = Solve_Spatial_GE_Transition(P_dt5, sp_5, struct('DynamicGuvenenBellman', true, 'IncludeQuasiStaticAudit', false));

idx_3_15 = 1 + (0:15:60) / 3;
idx_5_15 = 1 + (0:15:60) / 5;
dQ_3v5   = max(max(abs(GE_3.Q_mult_TxN(idx_3_15, :) - GE_5.Q_mult_TxN(idx_5_15, :))));
dw_end   = max(abs(GE_3.w_mult_TxN(end, :) - GE_5.w_mult_TxN(end, :)));
lvt_int  = abs(sum(M_3.s_LVT_t(1:M_3.N_steps)) * 3.0 - sum(M_5.s_LVT_t(1:M_5.N_steps)) * 5.0);
assert(lvt_int < 1e-12, 'Cell-averaged LVT integral not dt-invariant: %.3e', lvt_int);
assert(dQ_3v5  < 0.025, 'dt=3 vs dt=5 housing trajectory gap too large: %.4f', dQ_3v5);
assert(dw_end  < 0.050, 'dt=3 vs dt=5 Yr-60 wage gap too large: %.4f', dw_end);
fprintf('[PASS] Gate 3 (dt=3 vs dt=5 Consistency): LVT integral diff=%.2e, max |dQ|=%.4f, Yr-60 |dw|=%.4f\n', ...
    lvt_int, dQ_3v5, dw_end);

%% 4. Gate 4: Two-Key Causality & Error #1 / Error #2 Compounding Audit (Plan B, 60 Yrs)
[spec_B,   Meta_B] = Build_Spatial_GE_SpecPath(P0, struct(), struct('LaunchPlan', 'B',        'Horizon_Yrs', 60.0));
[spec_SS1, ~]      = Build_Spatial_GE_SpecPath(P0, struct(), struct('LaunchPlan', 'SS1_Only', 'Horizon_Yrs', 60.0));

Opts_prod = struct('DynamicGuvenenBellman', true, 'Anticipate_SS2', false);
t_prod    = tic;
GE_B_fast = Solve_Spatial_GE_Transition(P0, spec_B, Opts_prod);
GE_B_Ant  = Solve_Spatial_GE_Transition(P0, spec_B, struct('DynamicGuvenenBellman', true, 'Anticipate_SS2', true));
prod_ms   = 1000.0 * toc(t_prod) / 2.0;

t_aud    = tic;
GE_B_MIT = Solve_Spatial_GE_Transition(P0, spec_B,   Opts_dyn);
GE_SS1   = Solve_Spatial_GE_Transition(P0, spec_SS1, Opts_dyn);
audit_ms = 1000.0 * toc(t_aud) / 2.0;
assert(max(abs(GE_B_fast.w_mult_TxN(:) - GE_B_MIT.w_mult_TxN(:))) == 0.0, 'Fast vs Audit parity mismatch');

tb = GE_B_MIT.SS2_BranchIdx;
assert(~isempty(tb) && tb > 1, 'Expected valid SS2_BranchIdx for Plan B');

pre_idx    = 1:(tb - 1);
leak_w_pre = max(max(abs(GE_B_MIT.w_mult_TxN(pre_idx, :) - GE_SS1.w_mult_TxN(pre_idx, :))));
leak_Q_pre = max(max(abs(GE_B_MIT.Q_mult_TxN(pre_idx, :) - GE_SS1.Q_mult_TxN(pre_idx, :))));
assert(leak_w_pre < 1e-14 && leak_Q_pre < 1e-14, 'Backward SS2 leakage detected before t_branch');

assert(all(GE_B_MIT.Audit.Day0_Q_Jump_Delta_1xN   < -1e-4), 'Day-0 dynamic Q failed to front-load LVT capitalization');
assert(all(GE_B_MIT.Audit.Peak_Wage_Overstate_1xN >  1e-4), 'Expected positive Quasi-Static wage front-loading');
assert(all(GE_B_MIT.Audit.Peak_TFP_Overstate_1xN  >  1e-4), 'Expected positive Quasi-Static TFP front-loading');

fprintf('[PASS] Gate 4 (Two-Key Causality | Prod: %.1f ms/solve, w/ 21-pt QS Audit: %.1f ms/solve): leak=%.2e\n', ...
    prod_ms, audit_ms, max(leak_w_pre, leak_Q_pre));

fprintf('\n--- Dynamic vs. Quasi-Static Overstatement Audit (Plan B, Launch Yr = %g) ---\n', Meta_B.SS2_Launch_Yr);
fprintf('%-14s | %12s | %13s | %13s | %14s | %14s\n', ...
    'Region', 'Day0 dQ Jump', 'Peak QS dw_SS1', 'Peak QS dZ_SS1', 'SS2-Launch dw', 'Pre-Ant dQ(0)');
for k = 1:N_reg
    fprintf('%-14s | %+11.2f%% | %+12.2f%% | %+12.2f%% | %+13.2f%% | %+13.3f%%\n', ...
        Regions{k}, ...
        100.0 * GE_B_MIT.Audit.Day0_Q_Jump_Delta_1xN(k), ...
        100.0 * GE_B_MIT.Audit.Peak_Wage_Overstate_1xN(k), ...
        100.0 * GE_B_MIT.Audit.Peak_TFP_Overstate_1xN(k), ...
        100.0 * GE_B_MIT.Audit.SS2_Launch_Wage_Overstate_1xN(k), ...
        100.0 * (GE_B_Ant.Q_mult_TxN(1, k) - GE_B_MIT.Q_mult_TxN(1, k)));
end

%% 5. Gate 5: Turn-1 Three-Way Midpoint & Terminal Comparison
t_mid           = max(2, round(0.5 * 13.0 / dt0) + 1);
GE_mid_raw_loop = Solve_Spatial_GE_Loop(P0, spec_SS1(t_mid), struct('PhaseIdx', 1, 'DynamicGuvenenBellman', true));
GE_SS1_end_loop = Solve_Spatial_GE_Loop(P0, spec_SS1(end),   struct('PhaseIdx', 1, 'DynamicGuvenenBellman', true));

GE_mid_smooth = Solve_Spatial_GE_Transition(P0, repmat(spec_SS1(t_mid), 1, 250), ...
    struct('DynamicGuvenenBellman', true, 'IncludeQuasiStaticAudit', false));
GE_mid_corr   = Solve_Spatial_GE_Transition(P0, spec_SS1(t_mid:end), ...
    struct('DynamicGuvenenBellman', true, 'IncludeQuasiStaticAudit', false, 'Gamma_Init', GE_mid_smooth.Gamma_End));

mid_dyn_vs_qs_w         = GE_SS1.w_mult_TxN(t_mid, :) - GE_SS1.QuasiStatic.w_mult_TxN(t_mid, :);
mid_dyn_vs_loop_w       = GE_SS1.w_mult_TxN(t_mid, :) - GE_mid_raw_loop.w_mult_vec;
mid_dyn_vs_qs_Q         = GE_SS1.Q_mult_TxN(t_mid, :) - GE_SS1.QuasiStatic.Q_mult_TxN(t_mid, :);
term_trans_vs_midcorr_w = GE_SS1.w_mult_TxN(end, :)    - GE_mid_corr.w_mult_TxN(end, :);
term_trans_vs_stat_w    = GE_SS1.w_mult_TxN(end, :)    - GE_SS1_end_loop.w_mult_vec;
term_midcorr_vs_stat_w  = GE_mid_corr.w_mult_TxN(end, :) - GE_SS1_end_loop.w_mult_vec;

P_reanchor = P0;
w_reg_re   = struct();
for k = 1:N_reg
    ht   = ['HH_', Regions{k}];
    w0_k = 1.0;
    if isfield(P0, 'w_reg')
        if isstruct(P0.w_reg) && isfield(P0.w_reg, ht) && ~isempty(P0.w_reg.(ht))
            w0_k = double(P0.w_reg.(ht));
        elseif isnumeric(P0.w_reg) && isscalar(P0.w_reg)
            w0_k = double(P0.w_reg);
        end
    end
    w_reg_re.(ht) = w0_k * GE_SS1.w_mult_TxN(end, k);
end
P_reanchor.w_reg = w_reg_re;
P_reanchor.tau_a = spec_SS1(end).tau_a_firm;
GE_reanchored    = Solve_Spatial_GE_Loop(P_reanchor, spec_SS1(end), struct('PhaseIdx', 1, 'DynamicGuvenenBellman', true));

fprintf('\n--- Turn-1 Midpoint & Terminal Audit (SS1 Only, t_mid = Yr %g, T = Yr %g) ---\n', ...
    spec_SS1(t_mid).t_yr_start, spec_SS1(end).t_yr_start);
fprintf('1A. Midpoint |w_dyn(t_mid) - w_QS_smooth(t_mid)| (pure Gamma lag)          : %.3f%%\n', 100.0 * max(abs(mid_dyn_vs_qs_w)));
fprintf('1B. Midpoint |w_dyn(t_mid) - w_Loop_step(t_mid)| (Gamma lag + m_idx cliff) : %.3f%%\n', 100.0 * max(abs(mid_dyn_vs_loop_w)));
fprintf('1C. Midpoint |Q_dyn(t_mid) - Q_QS_smooth(t_mid)| (forward LVT cap)         : %.3f%%\n', 100.0 * max(abs(mid_dyn_vs_qs_Q)));
fprintf('2.  Yr-60    |w_trans_only(T) - w_mid_corrected(T)|                        : %.4f%%\n', 100.0 * max(abs(term_trans_vs_midcorr_w)));
fprintf('3A. Yr-60    |w_trans_only(T)    - GE_SS1_static|                          : %.4f%%\n', 100.0 * max(abs(term_trans_vs_stat_w)));
fprintf('3B. Yr-60    |w_mid_corrected(T) - GE_SS1_static|                          : %.4f%%\n', 100.0 * max(abs(term_midcorr_vs_stat_w)));
fprintf('3C. Re-anchored Q_mult at tau_a_end (confirms base-relative Q/Q_0)         : [%.4f .. %.4f]\n', ...
    min(GE_reanchored.Q_mult_vec), max(GE_reanchored.Q_mult_vec));

%% 6. Gate 6: Cleanup #3 Transitional FactorPath Scaling & Default Parity
T_b      = numel(spec_B);
FP_unit  = struct('L_rel_TxN', ones(T_b, N_reg), 'K_pub_rel_TxN', ones(T_b, N_reg));
GE_B_fp1 = Solve_Spatial_GE_Transition(P0, spec_B, struct('DynamicGuvenenBellman', true, 'IncludeQuasiStaticAudit', false), FP_unit);
assert(max(abs(GE_B_fp1.w_mult_TxN(:) - GE_B_MIT.w_mult_TxN(:))) == 0.0, 'Unit FactorPath broke 0-ULP parity');

FP_swell = struct('L_rel_TxN', 1.05 * ones(T_b, N_reg), 'K_pub_rel_TxN', ones(T_b, N_reg));
GE_B_fps = Solve_Spatial_GE_Transition(P0, spec_B, struct('DynamicGuvenenBellman', true, 'IncludeQuasiStaticAudit', false), FP_swell);
assert(all(GE_B_fps.w_mult_TxN(end, :) < GE_B_MIT.w_mult_TxN(end, :)), 'Labor swell failed to dilute MPL wage');
fprintf('[PASS] Gate 6 (Cleanup #3 FactorPath): unit parity diff=0.00e+00, +5%% L_rel wage dilution=%.2f%%\n\n', ...
    100.0 * mean(GE_B_fps.w_mult_TxN(end, :) - GE_B_MIT.w_mult_TxN(end, :)));
end
