function [spec_path, Meta] = Build_Spatial_GE_SpecPath(Params_SS0, EndpointSpecs, SchedOpts)
%% CONTINUOUS DT-INVARIANT POLICY SCHEDULE BUILDER FOR SOLVE_SPATIAL_GE_TRANSITION
% File: src/models/Build_Spatial_GE_SpecPath.m
% Constructs a [1 x T_pts] struct array spec_path across physical years [0, Horizon_Yrs]
% using exact cell-averaged piecewise-linear ramps over [y_t, y_t + dt) so dt = 3 and
% dt = 5 discretizations preserve identical cumulative tax and rollout integrals.
%
% Supported SchedOpts.LaunchPlan modes:
%   'SS0_Flat' : Zero-perturbation baseline (s_SS1 = 0, s_SS2 = 0 for all t)
%   'SS1_Only' : Phase 1 reform without SS2 unlock (s_SS2 = 0 for all t)
%   'A'        : Two-Key Plan A accelerated SS2 launch (Year 15.0 default)
%   'B'        : Two-Key Plan B self-funding SS2 launch (Year 20.0 default)
%   'C'        : Two-Key Plan C conservative SS2 launch (Year 25.0 default)

if nargin < 2 || isempty(EndpointSpecs)
    EndpointSpecs = struct();
end
if nargin < 3 || isempty(SchedOpts)
    SchedOpts = struct();
end

Regions = Params_SS0.Regions;
N_reg   = numel(Regions);
dt      = double(Params_SS0.dt);

sp1 = get_substruct(EndpointSpecs, 'SS1');
sp2 = get_substruct(EndpointSpecs, 'SS2');

plan_str = get_str(SchedOpts, 'LaunchPlan', 'B');
hor_yrs  = get_opt_or_param(SchedOpts, Params_SS0, 'Horizon_Yrs',            60.0);
lvt_yrs  = get_opt_or_param(SchedOpts, Params_SS0, 'LVT_Ramp_Yrs',           10.0);
corp_yrs = get_opt_or_param(SchedOpts, Params_SS0, 'Corp_Ramp_Yrs',          lvt_yrs);
est_yrs  = get_opt_or_param(SchedOpts, Params_SS0, 'Estate_Ramp_Yrs',         3.0);
ss1_yrs  = get_opt_or_param(SchedOpts, Params_SS0, 'SS1_Rollout_Yrs',        13.0);
ss2_yrs  = get_opt_or_param(SchedOpts, Params_SS0, 'SS2_Rollout_Yrs',        10.0);

def_ss2_yr = resolve_plan_launch_yr(plan_str);
ss2_yr     = get_val(SchedOpts, 'SS2_Launch_Yr', def_ss2_yr);

N_steps = max(1, round(hor_yrs / dt));
y0_vec  = (0:N_steps)' * dt;                 % [T_pts x 1] period start years
y1_vec  = y0_vec + dt;                       % [T_pts x 1] period end years
T_pts   = numel(y0_vec);

% Cell-averaged phase weights over [y0_vec, y1_vec):
if strcmpi(plan_str, 'SS0_Flat')
    s1_t     = zeros(T_pts, 1);
    s2_t     = zeros(T_pts, 1);
    s_lvt_t  = zeros(T_pts, 1);
    s_corp_t = zeros(T_pts, 1);
    s_est_t  = zeros(T_pts, 1);
else
    s1_t     = cell_avg_ramp(y0_vec, y1_vec, 0.0, ss1_yrs,  dt);
    s_lvt_t  = cell_avg_ramp(y0_vec, y1_vec, 0.0, lvt_yrs,  dt);
    s_corp_t = cell_avg_ramp(y0_vec, y1_vec, 0.0, corp_yrs, dt);
    s_est_t  = cell_avg_ramp(y0_vec, y1_vec, 0.0, est_yrs,  dt);
    if isinf(ss2_yr) || strcmpi(plan_str, 'SS1_Only')
        s2_t = zeros(T_pts, 1);
    else
        s2_raw = cell_avg_ramp(y0_vec, y1_vec, ss2_yr, ss2_yrs, dt);
        s2_t   = min(s1_t, s2_raw);
    end
end

% Baseline & Regime-Endpoint Anchors (1-to-1 with Solve_Spatial_GE_Loop.m):
tau_a_0 = scalar_from_ptype(Params_SS0, 'tau_a', ['Firm_', Regions{1}], 0.005);
tau_k_0 = scalar_from_ptype(Params_SS0, 'tau_k', ['Firm_', Regions{1}], 0.200);
tau_b_0 = scalar_from_ptype(Params_SS0, 'tau_b', ['HH_',   Regions{1}], 0.150);
lam_0   = get_val(Params_SS0, 'lambda_col', 1.800);

if isfield(Params_SS0, 'lambda_col_sched') && numel(Params_SS0.lambda_col_sched) >= 3
    lam_1_def = double(Params_SS0.lambda_col_sched(2));
    lam_2_def = double(Params_SS0.lambda_col_sched(3));
else
    lam_1_def = 2.15;
    lam_2_def = 2.50;
end

tau_a_1 = get_val(sp1, 'tau_a_firm', get_val(sp1, 'tau_a', 0.015));
tau_a_2 = get_val(sp2, 'tau_a_firm', get_val(sp2, 'tau_a', tau_a_1));
tau_k_1 = get_val(sp1, 'tau_k_firm', get_val(sp1, 'tau_k', 0.120));
tau_k_2 = get_val(sp2, 'tau_k_firm', get_val(sp2, 'tau_k', tau_k_1));
tau_b_1 = get_val(sp1, 'tau_b',      tau_b_0);
tau_b_2 = get_val(sp2, 'tau_b',      tau_b_1);
lam_1   = get_val(sp1, 'lambda_col_firm', lam_1_def);
lam_2   = get_val(sp2, 'lambda_col_firm', lam_2_def);
r_del_1 = get_val(sp1, 'r_delta', 0.0);
r_del_2 = get_val(sp2, 'r_delta', r_del_1);

M_0   = get_vec(Params_SS0, 'M_olig_SS0',    ones(1, N_reg));
M_1   = get_vec_sp(sp1, 'M_olig_vec',   get_vec(Params_SS0, 'M_olig_SS1',   M_0));
M_2   = get_vec_sp(sp2, 'M_olig_vec',   get_vec(Params_SS0, 'M_olig_SS2',   M_1));

mon_0 = get_vec(Params_SS0, 'mu_monop_SS0',  ones(1, N_reg));
mon_1 = get_vec_sp(sp1, 'mu_monop_vec', get_vec(Params_SS0, 'mu_monop_SS1', mon_0));
mon_2 = get_vec_sp(sp2, 'mu_monop_vec', get_vec(Params_SS0, 'mu_monop_SS2', mon_1));

phi_0 = get_vec(Params_SS0, 'phi_local_SS0', 0.12 * ones(1, N_reg));
phi_1 = get_vec_sp(sp1, 'phi_local_vec', get_vec(Params_SS0, 'phi_local_SS1', phi_0));
phi_2 = get_vec_sp(sp2, 'phi_local_vec', get_vec(Params_SS0, 'phi_local_SS2', phi_1));

% Vectorized policy trajectories across [T_pts x 1] and [T_pts x N_reg]:
tau_a_vec = tau_a_0 + s_lvt_t  * (tau_a_1 - tau_a_0) + s2_t * (tau_a_2 - tau_a_1);
tau_k_vec = tau_k_0 + s_corp_t * (tau_k_1 - tau_k_0) + s2_t * (tau_k_2 - tau_k_1);
tau_b_vec = tau_b_0 + s_est_t  * (tau_b_1 - tau_b_0) + s2_t * (tau_b_2 - tau_b_1);
lam_vec   = lam_0   + (s1_t - s2_t) * (lam_1 - lam_0) + s2_t * (lam_2 - lam_0);
r_del_vec = (s1_t - s2_t) * r_del_1 + s2_t * r_del_2;

w0_col  = 1.0 - s1_t;
w1_col  = s1_t - s2_t;
w2_col  = s2_t;
M_TxN   = w0_col * M_0   + w1_col * M_1   + w2_col * M_2;
mon_TxN = w0_col * mon_0 + w1_col * mon_1 + w2_col * mon_2;
phi_TxN = w0_col * phi_0 + w1_col * phi_1 + w2_col * phi_2;

has_dc_n = isfield(sp1, 'phi_DC_N') || isfield(sp2, 'phi_DC_N');
has_dc_s = isfield(sp1, 'phi_DC_S') || isfield(sp2, 'phi_DC_S');
if has_dc_n
    dcn_0   = get_val(Params_SS0, 'phi_DC_N', 0.0);
    dcn_1   = get_val(sp1, 'phi_DC_N', dcn_0);
    dcn_2   = get_val(sp2, 'phi_DC_N', dcn_1);
    dcn_vec = w0_col * dcn_0 + w1_col * dcn_1 + w2_col * dcn_2;
end
if has_dc_s
    dcs_0   = get_val(Params_SS0, 'phi_DC_S', 0.0);
    dcs_1   = get_val(sp1, 'phi_DC_S', dcs_0);
    dcs_2   = get_val(sp2, 'phi_DC_S', dcs_1);
    dcs_vec = w0_col * dcs_0 + w1_col * dcs_1 + w2_col * dcs_2;
end

tau_a_ss1_vec = tau_a_0 + s_lvt_t  * (tau_a_1 - tau_a_0);
tau_k_ss1_vec = tau_k_0 + s_corp_t * (tau_k_1 - tau_k_0);
tau_b_ss1_vec = tau_b_0 + s_est_t  * (tau_b_1 - tau_b_0);
lam_ss1_vec   = lam_0   + s1_t     * (lam_1   - lam_0);
r_del_ss1_vec = s1_t    * r_del_1;
M_ss1_TxN     = (1.0 - s1_t) * M_0   + s1_t * M_1;
mon_ss1_TxN   = (1.0 - s1_t) * mon_0 + s1_t * mon_1;
phi_ss1_TxN   = (1.0 - s1_t) * phi_0 + s1_t * phi_1;

tmpl = struct('Code', 'SS0', 't_yr_start', 0.0, 't_yr_mid', 0.0, 'SS2_Launch_Yr', ss2_yr, ...
    's_SS1', 0.0, 's_SS2', 0.0, 'r_delta', 0.0, ...
    'tau_a_firm', tau_a_0, 'tau_k_firm', tau_k_0, 'tau_b', tau_b_0, ...
    'lambda_col_firm', lam_0, 'M_olig_vec', M_0, 'mu_monop_vec', mon_0, 'phi_local_vec', phi_0, ...
    'r_delta_SS1', 0.0, 'tau_a_SS1', tau_a_0, 'tau_k_SS1', tau_k_0, 'tau_b_SS1', tau_b_0, ...
    'lambda_col_SS1', lam_0, 'M_olig_SS1', M_0, 'mu_monop_SS1', mon_0, 'phi_local_SS1', phi_0);
if has_dc_n, tmpl.phi_DC_N = 0.0; end
if has_dc_s, tmpl.phi_DC_S = 0.0; end

spec_path = repmat(tmpl, 1, T_pts);
for t = 1:T_pts
    sp = tmpl;
    if s2_t(t) > 1e-9
        sp.Code = 'SS2';
    elseif s1_t(t) > 1e-9
        sp.Code = 'SS1';
    else
        sp.Code = 'SS0';
    end
    sp.t_yr_start      = y0_vec(t);
    sp.t_yr_mid        = 0.5 * (y0_vec(t) + y1_vec(t));
    sp.s_SS1           = s1_t(t);
    sp.s_SS2           = s2_t(t);
    sp.r_delta         = r_del_vec(t);
    sp.tau_a_firm      = tau_a_vec(t);
    sp.tau_k_firm      = tau_k_vec(t);
    sp.tau_b           = tau_b_vec(t);
    sp.lambda_col_firm = lam_vec(t);
    sp.M_olig_vec      = M_TxN(t, :);
    sp.mu_monop_vec    = mon_TxN(t, :);
    sp.phi_local_vec   = phi_TxN(t, :);
    sp.r_delta_SS1     = r_del_ss1_vec(t);
    sp.tau_a_SS1       = tau_a_ss1_vec(t);
    sp.tau_k_SS1       = tau_k_ss1_vec(t);
    sp.tau_b_SS1       = tau_b_ss1_vec(t);
    sp.lambda_col_SS1  = lam_ss1_vec(t);
    sp.M_olig_SS1      = M_ss1_TxN(t, :);
    sp.mu_monop_SS1    = mon_ss1_TxN(t, :);
    sp.phi_local_SS1   = phi_ss1_TxN(t, :);
    if has_dc_n, sp.phi_DC_N = dcn_vec(t); end
    if has_dc_s, sp.phi_DC_S = dcs_vec(t); end
    spec_path(t) = sp;
end

Meta = struct('LaunchPlan', plan_str, 'dt', dt, 'N_steps', N_steps, 'T_pts', T_pts, ...
    'y0_vec', y0_vec, 'y1_vec', y1_vec, 'SS2_Launch_Yr', ss2_yr, ...
    's_SS1_t', s1_t, 's_SS2_t', s2_t, 's_LVT_t', s_lvt_t);
end

%% ---- CELL-AVERAGED PIECEWISE-LINEAR RAMP HELPERS ----
function s_vec = cell_avg_ramp(y0, y1, t_start, ramp_yrs, dt)
if ramp_yrs <= 0.0
    s_vec = min(1.0, max(0.0, (y1 - t_start) ./ dt));
else
    F1    = ramp_antideriv(y1, t_start, ramp_yrs);
    F0    = ramp_antideriv(y0, t_start, ramp_yrs);
    s_vec = min(1.0, max(0.0, (F1 - F0) ./ dt));
end
end

function F = ramp_antideriv(y, t_start, D)
u      = max(0.0, y - t_start);
u_lin  = min(D, u);
u_flat = max(0.0, u - D);
F      = (u_lin .^ 2) ./ (2.0 * D) + u_flat;
end

function yr = resolve_plan_launch_yr(plan_str)
if strcmpi(plan_str, 'A')
    yr = 15.0;
elseif strcmpi(plan_str, 'B')
    yr = 20.0;
elseif strcmpi(plan_str, 'C')
    yr = 25.0;
else
    yr = Inf;
end
end

function S_sub = get_substruct(S, fld)
if isstruct(S) && isfield(S, fld) && isstruct(S.(fld))
    S_sub = S.(fld);
else
    S_sub = struct();
end
end

function s = get_str(S, fld, def_s)
if isstruct(S) && isfield(S, fld) && ~isempty(S.(fld)) && (ischar(S.(fld)) || isstring(S.(fld)))
    s = char(S.(fld));
else
    s = def_s;
end
end

function v = get_opt_or_param(Opts, P, fld, defv)
if isstruct(Opts) && isfield(Opts, fld) && ~isempty(Opts.(fld)) && isnumeric(Opts.(fld)) && isscalar(Opts.(fld))
    v = double(Opts.(fld));
elseif isstruct(P) && isfield(P, fld) && ~isempty(P.(fld)) && isnumeric(P.(fld)) && isscalar(P.(fld))
    v = double(P.(fld));
else
    v = defv;
end
end

function vec = get_vec_sp(sp, fld, def_vec)
if isstruct(sp) && isfield(sp, fld) && isnumeric(sp.(fld)) && numel(sp.(fld)) >= numel(def_vec)
    vec = double(sp.(fld)(1:numel(def_vec)));
    vec = vec(:)';
else
    vec = def_vec(:)';
end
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
