function Res = Benchmark_HH_8D_Ablation_Runner(Params, Grids5D, reg, jDist5D_anchor, RungSpec, Opts)
%% BENCHMARK_HH_8D_ABLATION_RUNNER
% File: src/solvers/Benchmark_HH_8D_Ablation_Runner.m
% Self-contained 4-Layer (+ Exploratory R5 DC2A) Computational Speedup Ablation Runner
% mapping Stock VFIToolkit (R0) -> Production IGWelfare 8D DAG (R4) across:
%   - 'matlab_cuda' : Native MATLAB + CUDA GPU (PTX arrayfun vs. implicit-broadcast vfi_arrayfun)
%   - 'matlab_cpu'  : Native MATLAB Host CPU (ForceCPU = true)
%   - 'octave_pool' : GNU Octave (1-core R0..R3a vs. RAMDisk persistent worker pool R3b/R4)
%
% Supported RungSpec values (numeric 0..5 or char/string):
%   0 | 'R0'             : Monolithic 8D [61,7,9] x N_semiz=16 all J + Scalar arrayfun + Unfactored Dist
%   1 | 'R1'             : + 1D Calendar PhaseSplit (2-asset post-parenting/retirement) + Scalar arrayfun + Unfactored Dist
%   2 | 'R2'             : + 2D (j, f) Fertility DAG (5 sub-manifolds, N_semiz=4) + Scalar arrayfun + Unfactored Dist
%   3 | 'R3' | 'R3b'     : + Vectorized Implicit-Broadcast ReturnFn & Adaptive lowmemory + Unfactored Dist
%       'R3a'            : Single-Core Vectorized Broadcast (stops Octave worker pool to isolate vectorization vs. IPC pool)
%   4 | 'R4'             : + Sparse Perron-Frobenius Tan Push-Forward (StationaryDist_8D_Fertility_DAG) = Production
%   5 | 'R5_RetireDC'    : R4 + Divide-and-Conquer (DC2A) on strictly monotone Retirement sub-manifolds
%       'R5_All2ADC'     : R4 + Divide-and-Conquer (DC2A) on all 2-asset sub-manifolds (measures Renter LVR kink error)
%       'R5_GlobalDC'    : R4 + Global DC2A across all 2-asset & 3-asset sub-manifolds (diagnostic upper bound)
%   Leave-One-Out Toggles from R4:
%       'LOO_NoVec'      : R4 minus Layer 3 (DAG + Sparse Dist, but Scalar arrayfun)
%       'LOO_NoSparse'   : R4 minus Layer 4 (identical to R3)
%       'LOO_No2DDAG'    : R4 minus Layer 2 (1D PhaseSplit + Vectorized Broadcast + Sparse Dist)

if nargin < 5 || isempty(RungSpec), RungSpec = 'R4'; end
if nargin < 6 || isempty(Opts),     Opts     = struct(); end

rung_id = normalize_rung_id_local(RungSpec);

semiz_mode = get_opt_local(Opts, 'SemizMode',     1);
fert_mode  = get_opt_local(Opts, 'SemizFertMode', 1);
max_ig_it  = get_opt_local(Opts, 'MaxIGIter',     5);
force_cpu  = logical(get_opt_local(Opts, 'ForceCPU', false));
run_full   = logical(get_opt_local(Opts, 'RunFullR0', false));
max_sec    = get_opt_local(Opts, 'MaxRungSeconds', 180.0);
mc_nsim    = get_opt_local(Opts, 'MCSimN', 0);
do_mono    = logical(get_opt_local(Opts, 'AuditMonotonicity', false));
verbose    = get_opt_local(Opts, 'Verbose', 0);

% Map rung_id to orthogonal architectural feature flags:
cfg = resolve_rung_flags_local(rung_id);

% Provision compute backend & ensure UFHorz + vfi_arrayfun shims are mounted cleanly:
ensure_ufhorz_mounted_local();
if cfg.stop_pool
    Backend = Resolve_Compute_Backend(struct('StopWorkerPool', true, 'ForceCPU', force_cpu));
else
    Backend = Resolve_Compute_Backend(struct('EnsureWorkerPool', true, 'ForceCPU', force_cpu, ...
        'n_workers', get_opt_local(Opts, 'n_workers', [])));
end

% Snapshot & guard persistent vfi_vectorized_registry so interruptions never pollute session state:
prev_reg = vfi_vectorized_registry('get');
cleanup_reg = onCleanup(@() vfi_vectorized_registry('set', prev_reg));
if cfg.use_vec
    vfi_vectorized_registry('set', {'ReturnFn_SpatialHH', 'ReturnFn_Firm', 'HumanCapital_Lifecycle_aprimeFn'});
else
    vfi_vectorized_registry('clear');
end

%% 1. UNPACK CANONICAL GRIDS, PARAMETERS, & 8D FERTILITY OPERATORS
hh_type  = ['HH_', reg];
n_d_5d   = Grids5D.n_d.(hh_type);
n_a_vec  = Grids5D.n_a.(hh_type);
n_z_vec  = Grids5D.n_z.(hh_type);
J        = Grids5D.N_j.(hh_type);
d_g_5d   = double(gather(Grids5D.d_grid.(hh_type)));
a_g_vec  = double(gather(Grids5D.a_grid.(hh_type)));
z_g_vec  = double(gather(Grids5D.z_grid.(hh_type)));
pi_z_mat = double(gather(Grids5D.pi_z.(hh_type)));

n_a1   = n_a_vec(1);
n_h    = n_a_vec(2);
n_th   = n_a_vec(3);
N_z    = prod(n_z_vec);
a_2d   = a_g_vec(1 : (n_a1 + n_h));
th_vec = a_g_vec((n_a1 + n_h + 1) : (n_a1 + n_h + n_th));

P_reg = unpack_region_params_local(Params, hh_type);
P_reg.semiz_mode = semiz_mode;
P_reg.fert_mode  = fert_mode;

FertOpts = Opts;
FertOpts.SemizMode     = semiz_mode;
FertOpts.SemizFertMode = fert_mode;
FertSpec = Build_SemiExo_8D_Fertility_Pi(Params, hh_type, a_g_vec, n_a_vec, z_g_vec, FertOpts);

P_reg.vartheta_child     = FertSpec.vartheta_child;
P_reg.beq_childless_mult = FertSpec.beq_childless_mult;
P_reg.psi_rent_fam       = FertSpec.psi_rent_fam;
P_reg.psi_early_fert     = FertSpec.psi_early_fert;
P_reg.Delta_T_KKG        = double(get_opt_local(Opts, 'Delta_T_KKG', get_opt_local(P_reg, 'Delta_T_KKG', 0.0)));

DiscNames = Grids5D.DiscountFactorParamNames.(hh_type);
apFn_orig = get_opt_local(Opts, 'aprimeFn_override', Grids5D.vfoptions.aprimeFn.(hh_type));

Handles = build_zero_capture_handles_local();

%% 2. EXECUTE BELLMAN BACKWARD INDUCTION (FULL HORIZON OR EXACT STRATIFIED SLICE TIMING)
if verbose >= 1
    c_v = clock();
    fprintf('  [%02d:%02d:%02.0f] [%s | Mode=%d] Starting VFI (%s, use_vec=%d, workers=%d)...\n', ...
        c_v(4), c_v(5), floor(c_v(6)), rung_id, fert_mode, cfg.layout, double(cfg.use_vec), Backend.n_workers);
    Backend.FlushConsole();
end
Backend.Sync();
t_vfi_start = tic;

switch cfg.layout
    case 'stock_vfi'
        if ~Backend.UseGPU && ~cfg.use_vec && ~run_full
            [V_8d, Pol_8d, vfi_sec, vfi_meta] = probe_cpu_scalar_ablation_vfi_local( ...
                'R00', P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, z_g_vec, pi_z_mat, ...
                DiscNames, apFn_orig, Handles, Backend, Opts);
        else
            [V_8d, Pol_8d, vfi_sec, vfi_meta] = run_stock_vfitoolkit_r00_local( ...
                P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, z_g_vec, pi_z_mat, ...
                DiscNames, apFn_orig, Handles, Backend, run_full, max_sec, Opts);
        end
    case 'monolithic'
        if ~Backend.UseGPU && ~cfg.use_vec && ~run_full
            [V_8d, Pol_8d, vfi_sec, vfi_meta] = probe_cpu_scalar_ablation_vfi_local( ...
                'R0', P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, z_g_vec, pi_z_mat, ...
                DiscNames, apFn_orig, Handles, Backend, Opts);
        else
            [V_8d, Pol_8d, vfi_sec, vfi_meta] = run_monolithic_or_phasesplit_vfi_local( ...
                false, P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, a_2d, z_g_vec, pi_z_mat, ...
                DiscNames, apFn_orig, Handles, Backend, cfg, run_full, max_sec, Opts);
        end
    case 'phasesplit_1d'
        if ~Backend.UseGPU && ~cfg.use_vec && ~run_full
            [V_8d, Pol_8d, vfi_sec, vfi_meta] = probe_cpu_scalar_ablation_vfi_local( ...
                'R1', P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, z_g_vec, pi_z_mat, ...
                DiscNames, apFn_orig, Handles, Backend, Opts);
        else
            [V_8d, Pol_8d, vfi_sec, vfi_meta] = run_monolithic_or_phasesplit_vfi_local( ...
                true, P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, a_2d, z_g_vec, pi_z_mat, ...
                DiscNames, apFn_orig, Handles, Backend, cfg, run_full, max_sec, Opts);
        end
    case 'dag_2d'
        if ~Backend.UseGPU && ~cfg.use_vec && ~run_full
            [V_8d, Pol_8d, vfi_sec, vfi_meta] = probe_cpu_scalar_ablation_vfi_local( ...
                'R2', P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, z_g_vec, pi_z_mat, ...
                DiscNames, apFn_orig, Handles, Backend, Opts);
        elseif ~Backend.UseGPU && strcmp(rung_id, 'R3a') && ~run_full && J >= 20
            [V_8d, Pol_8d, vfi_sec, vfi_meta] = probe_1core_r3a_submanifolds_local( ...
                P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, a_2d, th_vec, z_g_vec, pi_z_mat, ...
                DiscNames, apFn_orig, Handles, Backend, Opts);
        else
            [V_8d, Pol_8d, vfi_sec, vfi_meta] = run_dag_2d_vfi_local( ...
                P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, a_2d, th_vec, z_g_vec, pi_z_mat, ...
                DiscNames, apFn_orig, Handles, Backend, cfg);
        end
end
if isempty(vfi_sec)
    Backend.Sync();
    vfi_sec = toc(t_vfi_start);
end

%% 3. FORWARD KOLMOGOROV DISTRIBUTION & INTERGENERATIONAL DYNASTY LOOP
jDist_8d_init = lift_5d_jdist_to_8d_local(double(gather(jDist5D_anchor)), n_a_vec, N_z, a_g_vec, P_reg, FertSpec);
jDist_8d      = jDist_8d_init;

% If VFI used stratified slice timing on R0/R1 and caller supplied RefPolicy/RefV, use it so
% StationaryDist timing & parity run on valid policies across all J ages:
Pol_for_dist = Pol_8d;
V_for_dist   = V_8d;
if vfi_meta.Extrapolated && isfield(Opts, 'RefOut') && isstruct(Opts.RefOut)
    Pol_for_dist = Opts.RefOut.Policy;
    V_for_dist   = Opts.RefOut.V;
end

Backend.Sync();
t_dist_start = tic;

do_dynasty = ~(semiz_mode <= 0.5 || fert_mode <= 0.5 || max_ig_it <= 1);
n_ig_target = 1 + double(do_dynasty) * (max_ig_it - 1);

if cfg.use_sparse_dist
    if ~do_dynasty
        [StatDist_8d, FertLedger] = StationaryDist_8D_Fertility_DAG( ...
            Pol_for_dist, jDist_8d, n_d_5d, n_a_vec, N_z, J, d_g_5d, a_g_vec, pi_z_mat, P_reg, apFn_orig, FertSpec);
        ig_iters = 1;
    else
        for ig_iters = 1:max_ig_it
            [StatDist_8d, FertLedger] = StationaryDist_8D_Fertility_DAG( ...
                Pol_for_dist, jDist_8d, n_d_5d, n_a_vec, N_z, J, d_g_5d, a_g_vec, pi_z_mat, P_reg, apFn_orig, FertSpec);
            jDist_8d_new = update_8d_newborn_dist_local(StatDist_8d, Pol_for_dist, V_for_dist, n_a_vec, N_z, a_g_vec, pi_z_mat, Params, P_reg, reg, FertSpec);
            resid_ig     = sum(abs(jDist_8d_new(:) - jDist_8d(:)));
            jDist_8d     = jDist_8d_new;
            if resid_ig < 1e-5
                break;
            end
        end
    end
    dist_extrap = false;
    Backend.Sync();
    dist_sec = toc(t_dist_start);
elseif ~cfg.unpruned_dist && isfield(Opts, 'CachedUnfactoredDist') && isstruct(Opts.CachedUnfactoredDist) ...
        && isequal(Pol_for_dist, Opts.CachedUnfactoredDist.PolicyRef)
    C_ud        = Opts.CachedUnfactoredDist;
    StatDist_8d = C_ud.StatDist;
    FertLedger  = C_ud.FertLedger;
    jDist_8d    = C_ud.jDist;
    ig_iters    = C_ud.ig_iters;
    dist_sec    = C_ud.dist_sec;
    dist_extrap = C_ud.dist_extrap;
    if verbose >= 1
        c_c = clock();
        fprintf('  [%02d:%02d:%02.0f] [%s] Reused verified live reachability-pruned Kolmogorov timing (%.2fs, identical Policy).\n', ...
            c_c(4), c_c(5), floor(c_c(6)), rung_id, dist_sec);
        Backend.FlushConsole();
    end
else
    % Conventional unprecomputed state-by-state forward loop (430,416 states/age, zero sparse GammaA caching):
    if verbose >= 1
        c_d = clock();
        fprintf('  [%02d:%02d:%02.0f] [%s] Starting single-core CPU Kolmogorov loop across %d ages (unpruned=%d; GPU 0%% is expected here)...\n', ...
            c_d(4), c_d(5), floor(c_d(6)), rung_id, J - 1, double(cfg.unpruned_dist));
        Backend.FlushConsole();
    end
    t_one_ig = tic;
    [StatDist_8d, FertLedger] = unfactored_8d_statdist_loop_local( ...
        Pol_for_dist, jDist_8d, n_d_5d, n_a_vec, N_z, J, d_g_5d, a_g_vec, pi_z_mat, P_reg, apFn_orig, FertSpec, cfg.unpruned_dist, Backend, rung_id);
    one_ig_sec = toc(t_one_ig);

    if ~do_dynasty
        ig_iters    = 1;
        dist_sec    = one_ig_sec;
        dist_extrap = false;
    elseif (one_ig_sec * n_ig_target > max_sec) && ~run_full
        % Execute 1 live dynasty update to time Build_IntergenTransitionMatrix, then scale by exact ig_iters:
        t_upd = tic;
        jDist_8d_new = update_8d_newborn_dist_local(StatDist_8d, Pol_for_dist, V_for_dist, n_a_vec, N_z, a_g_vec, pi_z_mat, Params, P_reg, reg, FertSpec);
        upd_sec      = toc(t_upd);
        jDist_8d     = jDist_8d_new;
        ig_iters     = get_opt_local(Opts, 'RefIGIter', max_ig_it);
        dist_sec     = ig_iters * (one_ig_sec + upd_sec);
        dist_extrap  = true;
    else
        jDist_8d_new = update_8d_newborn_dist_local(StatDist_8d, Pol_for_dist, V_for_dist, n_a_vec, N_z, a_g_vec, pi_z_mat, Params, P_reg, reg, FertSpec);
        resid_ig     = sum(abs(jDist_8d_new(:) - jDist_8d(:)));
        jDist_8d     = jDist_8d_new;
        ig_iters     = 1;
        if resid_ig >= 1e-5
            for ig_iters = 2:max_ig_it
                [StatDist_8d, FertLedger] = unfactored_8d_statdist_loop_local( ...
                    Pol_for_dist, jDist_8d, n_d_5d, n_a_vec, N_z, J, d_g_5d, a_g_vec, pi_z_mat, P_reg, apFn_orig, FertSpec, cfg.unpruned_dist, Backend, rung_id);
                jDist_8d_new = update_8d_newborn_dist_local(StatDist_8d, Pol_for_dist, V_for_dist, n_a_vec, N_z, a_g_vec, pi_z_mat, Params, P_reg, reg, FertSpec);
                resid_ig     = sum(abs(jDist_8d_new(:) - jDist_8d(:)));
                jDist_8d     = jDist_8d_new;
                if resid_ig < 1e-5
                    break;
                end
            end
        end
        dist_extrap = false;
        Backend.Sync();
        dist_sec = toc(t_dist_start);
    end
end

%% 4. OPTIONAL MONTE CARLO PANEL SIMULATION AUDIT & MONOTONICITY DIAGNOSTIC
MCSummary = struct();
if ~isempty(mc_nsim) && any(mc_nsim > 0)
    MCSummary = run_monte_carlo_panel_audit_local( ...
        Pol_for_dist, jDist_8d, StatDist_8d, FertLedger, n_d_5d, n_a_vec, N_z, J, ...
        d_g_5d, a_g_vec, pi_z_mat, P_reg, apFn_orig, FertSpec, mc_nsim);
end

MonoReport = struct();
if do_mono
    MonoReport = audit_8d_policy_monotonicity_local(Pol_for_dist, n_a_vec, a_g_vec, P_reg, FertSpec);
end

Res = struct( ...
    'RungID',         rung_id, ...
    'BackendMode',    Backend.Mode, ...
    'DeviceName',     Backend.DeviceName, ...
    'n_workers',      Backend.n_workers, ...
    'V',              V_8d, ...
    'Policy',         Pol_8d, ...
    'StatDist',       StatDist_8d, ...
    'jDist',          jDist_8d, ...
    'FertLedger',     FertLedger, ...
    'FertSpec',       FertSpec, ...
    'P_reg',          P_reg, ...
    'vfi_sec',        vfi_sec, ...
    'dist_sec',       dist_sec, ...
    'total_sec',      vfi_sec + dist_sec, ...
    'ig_iters',       ig_iters, ...
    'VFIMeta',        vfi_meta, ...
    'DistExtrapolated', dist_extrap, ...
    'MCSummary',      MCSummary, ...
    'MonoReport',     MonoReport);
end

%% =========================================================================
%% RUNG CONFIGURATION & MOUNTING HELPERS
%% =========================================================================
function rung_id = normalize_rung_id_local(RungSpec)
if isnumeric(RungSpec)
    switch round(RungSpec)
        case -1, rung_id = 'R00';
        case 0, rung_id = 'R0';
        case 1, rung_id = 'R1';
        case 2, rung_id = 'R2';
        case 3, rung_id = 'R3';
        case 4, rung_id = 'R4';
        case 5, rung_id = 'R5_RetireDC';
        otherwise, error('IGW:AblationInvalidRung', 'Unsupported numeric rung: %g', RungSpec);
    end
else
    rung_id = char(RungSpec);
end
end

function cfg = resolve_rung_flags_local(rung_id)
cfg = struct('layout', 'dag_2d', 'use_vec', true, 'use_sparse_dist', true, ...
    'stop_pool', false, 'dc_mode', 'none', 'force_lowmem2', false, ...
    'stock_unsplit', false, 'unpruned_dist', false);
switch rung_id
    case {'R00', 'R00_StockVFI'}
        cfg.layout          = 'stock_vfi';
        cfg.use_vec         = false;
        cfg.use_sparse_dist = false;
        cfg.stop_pool       = true;
        cfg.force_lowmem2   = true;
        cfg.stock_unsplit   = true;
        cfg.unpruned_dist   = true;
    case 'R0'
        cfg.layout          = 'monolithic';
        cfg.use_vec         = false;
        cfg.use_sparse_dist = false;
        cfg.stop_pool       = true;
        cfg.force_lowmem2   = true;
    case 'R1'
        cfg.layout          = 'phasesplit_1d';
        cfg.use_vec         = false;
        cfg.use_sparse_dist = false;
        cfg.stop_pool       = true;
        cfg.force_lowmem2   = true;
    case 'R2'
        cfg.layout          = 'dag_2d';
        cfg.use_vec         = false;
        cfg.use_sparse_dist = false;
        cfg.stop_pool       = true;
        cfg.force_lowmem2   = true;
    case 'R3a'
        cfg.layout          = 'dag_2d';
        cfg.use_vec         = true;
        cfg.use_sparse_dist = false;
        cfg.stop_pool       = true;
    case {'R3', 'R3b', 'LOO_NoSparse'}
        cfg.layout          = 'dag_2d';
        cfg.use_vec         = true;
        cfg.use_sparse_dist = false;
        cfg.stop_pool       = false;
    case 'R4'
        cfg.layout          = 'dag_2d';
        cfg.use_vec         = true;
        cfg.use_sparse_dist = true;
        cfg.stop_pool       = false;
    case 'R5_RetireDC'
        cfg.dc_mode         = 'retire_only';
    case 'R5_All2ADC'
        cfg.dc_mode         = 'all_2a';
    case 'R5_GlobalDC'
        cfg.dc_mode         = 'global';
    case 'LOO_NoVec'
        cfg.use_vec         = false;
        cfg.stop_pool       = true;
        cfg.force_lowmem2   = true;
    case 'LOO_No2DDAG'
        cfg.layout          = 'phasesplit_1d';
        cfg.use_vec         = true;
        cfg.use_sparse_dist = true;
    otherwise
        error('IGW:AblationUnknownRung', 'Unknown RungSpec: %s', rung_id);
end
end

function ensure_ufhorz_mounted_local()
% Ensures VFIToolkit-octave ufhorz/ and shims/{vfi,pool} precede VFIToolkit-matlab on all 3 backends
% (including matlab_cuda where setup_igw_paths skips enable_vfi_cpu_accel). Never mounts shims/matlab on MATLAB.
igw_root    = getappdata(0, 'IGW_ROOT_DIR');
vfi_oct_dir = fullfile(igw_root, '..', 'VFIToolkit-octave');
if isempty(strfind(which('ValueFnIter_Case1_FHorz'), 'VFIToolkit-octave'))
    req_dirs = { ...
        fullfile(vfi_oct_dir, 'shims', 'pool'), ...
        fullfile(vfi_oct_dir, 'shims', 'vfi'), ...
        fullfile(vfi_oct_dir, 'ufhorz', 'solvers'), ...
        fullfile(vfi_oct_dir, 'ufhorz', 'kernels'), ...
        fullfile(vfi_oct_dir, 'ufhorz', 'subcodes'), ...
        fullfile(vfi_oct_dir, 'ufhorz')};
    for k = 1:numel(req_dirs)
        addpath(req_dirs{k}, '-begin');
    end
    addpath(fullfile(igw_root, 'src', 'utils'), '-begin');
    rehash;
end
end

%% =========================================================================
%% MONOLITHIC (R0) & 1D CALENDAR PHASESPLIT (R1 / LOO_No2DDAG) VFI SOLVERS
%% =========================================================================
function [V_8d, Pol_8d, vfi_sec, meta] = run_monolithic_or_phasesplit_vfi_local( ...
    use_1d_split, P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, a_2d, z_g_vec, pi_z_mat, ...
    DiscNames, apFn, Handles, Backend, cfg, run_full, max_sec, Opts)

n_a1 = n_a_vec(1); n_h = n_a_vec(2); n_th = n_a_vec(3); N_z = prod(n_z_vec);
Jr_int = resolve_jr_int_local(P_reg, J);

if P_reg.semiz_mode <= 0.5
    n_db_act = 1; dg_db_act = 0.0;
else
    n_db_act = 2; dg_db_act = [0.0; 1.0];
end
if P_reg.fert_mode <= 0.5
    n_df_act = 1; dg_df_act = 0.0;
else
    n_df_act = 2; dg_df_act = [0.0; 1.0];
end

% Construct monolithic N_semiz = 16 ([ten, hlth, f]) grid & transitions:
semiz_grid_16 = [FertSpec.semiz_th_grid(:); (0:3)'];
[pi_16_J, pi_16_az] = build_monolithic_16_transitions_local(FertSpec, n_a1 * n_h, N_z, J, n_db_act, n_df_act, P_reg.fert_mode);

d_l_Ih = d_g_5d(1 : sum(n_d_5d(1:2)));
d_ic0  = d_g_5d(sum(n_d_5d(1:2)) + 1);

nd_full = [n_d_5d, n_db_act, n_df_act];
dg_full = [d_g_5d; dg_db_act; dg_df_act];

if ~use_1d_split
    j_ret  = [];
    j_post = [];
    j_act  = 1:J;
else
    j_cut  = min(J, FertSpec.j_f2_max);
    j_ret  = max(j_cut + 1, Jr_int) : J;
    j_post = (j_cut + 1) : min(J, Jr_int - 1);
    j_act  = 1 : j_cut;
end

% Estimate runtime on 1 live warm-up + 1 timed active 3-asset slice before committing to all J periods:
if ~run_full && numel(j_act) > 2
    jj_probe = j_act(end);
    P_prb    = slice_j_params_local(P_reg, jj_probe, J);
    [pi_j_prb, pi_az_prb] = slice_pi16_local(pi_16_J, pi_16_az, 1:(n_db_act*n_df_act), jj_probe);
    V_cont_prb = make_probe_continuation_local(Opts, n_a1, n_h, n_th, N_z, jj_probe, J);
    vfo_prb    = make_vfo_local(1, apFn, [2, 2, 4], 2, semiz_grid_16, pi_j_prb, pi_az_prb, V_cont_prb, ...
        nd_full, [n_a1, n_h], n_th, 16 * N_z, Backend, true, 'none');

    Backend.Sync();
    t_p1 = tic;
    [Vj_act, Pj_act] = ValueFnIter_Case1_FHorz(nd_full, n_a_vec, n_z_vec, 1, dg_full, a_g_vec, z_g_vec, pi_z_mat, ...
        Handles.ReturnFn_3a_mono16, P_prb, DiscNames, Handles.RF_ParamNames_mono16, vfo_prb);
    Backend.Sync();
    sec_per_act = toc(t_p1);

    est_total = numel(j_act) * sec_per_act;
    if est_total > max_sec
        % Stratified exact live-slice timing across active 3-asset, post-parenting 2-asset, and retirement 2-asset strata:
        sec_post = 0.0;
        if ~isempty(j_post)
            nd_pw = [n_d_5d(1:2), 1, n_db_act, 1];
            dg_pw = [d_l_Ih; d_ic0; dg_db_act; 0.0];
            [pi_jp, ~] = slice_pi16_local(pi_16_J, [], 1:n_db_act, j_post(end));
            P_pw  = slice_j_params_local(P_reg, j_post(end), J);
            V_c2  = make_probe_2a_continuation_local(Opts, n_a1, n_h, N_z, j_post(end), J);
            vfo_pw = make_vfo_local(0, [], [2, 2, 4], 2, semiz_grid_16, pi_jp, [], V_c2, ...
                nd_pw, [n_a1, n_h], 1, 16 * N_z, Backend, cfg.force_lowmem2, 'none');
            Backend.Sync();
            tpw = tic;
            ValueFnIter_Case1_FHorz(nd_pw, [n_a1, n_h], n_z_vec, 1, dg_pw, a_2d, z_g_vec, pi_z_mat, ...
                Handles.ReturnFn_2a_mono16, P_pw, DiscNames, Handles.RF_ParamNames_mono16, vfo_pw);
            Backend.Sync();
            sec_post = toc(tpw);
        end

        sec_ret = 0.0;
        if ~isempty(j_ret)
            nd_rt = [1, 1, 1, 1, 1];
            dg_rt = [0; 0; 0; 0; 0];
            [pi_jr, ~] = slice_pi16_local(pi_16_J, [], 1, j_ret(end));
            P_rt  = slice_j_params_local(P_reg, j_ret(end), J);
            V_cr  = make_probe_2a_continuation_local(Opts, n_a1, n_h, N_z, j_ret(end), J);
            vfo_rt = make_vfo_local(0, [], [2, 2, 4], 2, semiz_grid_16, pi_jr, [], V_cr, ...
                nd_rt, [n_a1, n_h], 1, 16 * N_z, Backend, cfg.force_lowmem2, 'none');
            Backend.Sync();
            trt = tic;
            ValueFnIter_Case1_FHorz(nd_rt, [n_a1, n_h], n_z_vec, 1, dg_rt, a_2d, z_g_vec, pi_z_mat, ...
                Handles.ReturnFn_2a_mono16, P_rt, DiscNames, Handles.RF_ParamNames_mono16, vfo_rt);
            Backend.Sync();
            sec_ret = toc(trt);
        end

        vfi_sec = numel(j_act) * sec_per_act + numel(j_post) * sec_post + numel(j_ret) * sec_ret;
        V_8d    = zeros(n_a1, n_h, n_th, 2, 2, 4, N_z, J);
        Pol_8d  = ones(7, n_a1, n_h, n_th, 2, 2, 4, N_z, J);
        V_8d(:, :, :, :, :, :, :, jj_probe)      = double(gather(reshape(Vj_act, [n_a1, n_h, n_th, 2, 2, 4, N_z])));
        Pol_8d(:, :, :, :, :, :, :, :, jj_probe) = double(gather(reshape(Pj_act, [7, n_a1, n_h, n_th, 2, 2, 4, N_z])));

        slice_err = NaN;
        if P_reg.fert_mode <= 0.5 && isfield(Opts, 'RefOut') && isstruct(Opts.RefOut)
            f_det_p = FertSpec.f_det_vec(jj_probe) + 1;
            v_prb_s = V_8d(:, :, :, :, :, f_det_p, :, jj_probe);
            v_ref_s = Opts.RefOut.V(:, :, :, :, :, f_det_p, :, jj_probe);
            slice_err = max(abs(v_prb_s(:) - v_ref_s(:)));
        end

        meta = struct('Extrapolated', true, 'ProbeAge', jj_probe, 'SecPerActiveSlice', sec_per_act, ...
            'SecPerPostSlice', sec_post, 'SecPerRetSlice', sec_ret, 'ProbeSliceErr', slice_err, ...
            'n_act', numel(j_act), 'n_post', numel(j_post), 'n_ret', numel(j_ret));
        return;
    end
end

% Full-horizon execution across all J periods:
Backend.Sync();
t_full = tic;

V_8d_dev   = Backend.Zeros(n_a1, n_h, n_th, 2, 2, 4, N_z, J);
Pol_8d_dev = Backend.Ones(7, n_a1, n_h, n_th, 2, 2, 4, N_z, J);
V_next_2d  = [];

if ~isempty(j_ret)
    len_r = numel(j_ret);
    nd_rt = [1, 1, 1, 1, 1];
    dg_rt = [0; 0; 0; 0; 0];
    [pi_jr, ~] = slice_pi16_local(pi_16_J, [], 1, j_ret);
    P_rt  = slice_j_params_local(P_reg, j_ret, J);
    vfo_rt = make_vfo_local(0, [], [2, 2, 4], 2, semiz_grid_16, pi_jr, [], [], ...
        nd_rt, [n_a1, n_h], 1, 16 * N_z, Backend, cfg.force_lowmem2, 'none');
    [Vr, Pr] = ValueFnIter_Case1_FHorz(nd_rt, [n_a1, n_h], n_z_vec, len_r, dg_rt, a_2d, z_g_vec, pi_z_mat, ...
        Handles.ReturnFn_2a_mono16, P_rt, DiscNames, Handles.RF_ParamNames_mono16, vfo_rt);
    Vr = reshape(Vr, [n_a1, n_h, 1, 2, 2, 4, N_z, len_r]);
    Pr = reshape(Pr, [7, n_a1, n_h, 1, 2, 2, 4, N_z, len_r]);
    V_8d_dev(:, :, :, :, :, :, :, j_ret)      = repmat(Vr, [1, 1, n_th, 1, 1, 1, 1, 1]);
    Pol_8d_dev(:, :, :, :, :, :, :, :, j_ret) = repmat(Pr, [1, 1, 1, n_th, 1, 1, 1, 1, 1]);
    V_next_2d = reshape(Vr(:, :, 1, :, :, :, :, 1), [n_a1, n_h, 2, 2, 4, N_z]);
end

if ~isempty(j_post)
    len_p = numel(j_post);
    nd_pw = [n_d_5d(1:2), 1, n_db_act, 1];
    dg_pw = [d_l_Ih; d_ic0; dg_db_act; 0.0];
    [pi_jp, ~] = slice_pi16_local(pi_16_J, [], 1:n_db_act, j_post);
    P_pw  = slice_j_params_local(P_reg, j_post, J);
    vfo_pw = make_vfo_local(0, [], [2, 2, 4], 2, semiz_grid_16, pi_jp, [], V_next_2d, ...
        nd_pw, [n_a1, n_h], 1, 16 * N_z, Backend, cfg.force_lowmem2, 'none');
    [Vp, Pp] = ValueFnIter_Case1_FHorz(nd_pw, [n_a1, n_h], n_z_vec, len_p, dg_pw, a_2d, z_g_vec, pi_z_mat, ...
        Handles.ReturnFn_2a_mono16, P_pw, DiscNames, Handles.RF_ParamNames_mono16, vfo_pw);
    Vp = reshape(Vp, [n_a1, n_h, 1, 2, 2, 4, N_z, len_p]);
    Pp = reshape(Pp, [7, n_a1, n_h, 1, 2, 2, 4, N_z, len_p]);
    V_8d_dev(:, :, :, :, :, :, :, j_post)      = repmat(Vp, [1, 1, n_th, 1, 1, 1, 1, 1]);
    Pol_8d_dev(:, :, :, :, :, :, :, :, j_post) = repmat(Pp, [1, 1, 1, n_th, 1, 1, 1, 1, 1]);
    V_next_2d = reshape(Vp(:, :, 1, :, :, :, :, 1), [n_a1, n_h, 2, 2, 4, N_z]);
end

if ~isempty(V_next_2d)
    V_next_3d = repmat(reshape(V_next_2d, [n_a1, n_h, 1, 2, 2, 4, N_z]), [1, 1, n_th, 1, 1, 1, 1]);
else
    V_next_3d = [];
end

if ~isempty(j_act)
    len_a = numel(j_act);
    if use_1d_split && P_reg.fert_mode <= 0.5 && P_reg.j_s1_start > 1
        % In 1D Calendar PhaseSplit Mode 0, split Active Parenting (j_s1_start..j_s2_end) and Pre-Child (1..j_s1_start-1, ic=0):
        j_par = P_reg.j_s1_start : j_act(end);
        len_par = numel(j_par);
        [pi_jpar, pi_azpar] = slice_pi16_local(pi_16_J, pi_16_az, 1:(n_db_act*n_df_act), j_par);
        P_par  = slice_j_params_local(P_reg, j_par, J);
        vfo_par = make_vfo_local(1, apFn, [2, 2, 4], 2, semiz_grid_16, pi_jpar, pi_azpar, V_next_3d, ...
            nd_full, [n_a1, n_h], n_th, 16 * N_z, Backend, true, 'none');
        [Vpar, Ppar] = ValueFnIter_Case1_FHorz(nd_full, n_a_vec, n_z_vec, len_par, dg_full, a_g_vec, z_g_vec, pi_z_mat, ...
            Handles.ReturnFn_3a_mono16, P_par, DiscNames, Handles.RF_ParamNames_mono16, vfo_par);
        V_8d_dev(:, :, :, :, :, :, :, j_par)      = reshape(Vpar, [n_a1, n_h, n_th, 2, 2, 4, N_z, len_par]);
        Pol_8d_dev(:, :, :, :, :, :, :, :, j_par) = reshape(Ppar, [7, n_a1, n_h, n_th, 2, 2, 4, N_z, len_par]);

        j_pre = 1 : (P_reg.j_s1_start - 1);
        len_pre = numel(j_pre);
        nd_pre = [n_d_5d(1:2), 1, n_db_act, n_df_act];
        dg_pre = [d_l_Ih; d_ic0; dg_db_act; dg_df_act];
        V_nx_pre = reshape(V_8d_dev(:, :, :, :, :, :, :, P_reg.j_s1_start), [n_a1, n_h, n_th, 2, 2, 4, N_z]);
        [pi_jpre, pi_azpre] = slice_pi16_local(pi_16_J, pi_16_az, 1:(n_db_act*n_df_act), j_pre);
        P_pre  = slice_j_params_local(P_reg, j_pre, J);
        vfo_pre = make_vfo_local(1, apFn, [2, 2, 4], 2, semiz_grid_16, pi_jpre, pi_azpre, V_nx_pre, ...
            nd_pre, [n_a1, n_h], n_th, 16 * N_z, Backend, true, 'none');
        [Vpre, Ppre] = ValueFnIter_Case1_FHorz(nd_pre, n_a_vec, n_z_vec, len_pre, dg_pre, a_g_vec, z_g_vec, pi_z_mat, ...
            Handles.ReturnFn_3a_mono16, P_pre, DiscNames, Handles.RF_ParamNames_mono16, vfo_pre);
        V_8d_dev(:, :, :, :, :, :, :, j_pre)      = reshape(Vpre, [n_a1, n_h, n_th, 2, 2, 4, N_z, len_pre]);
        Pol_8d_dev(:, :, :, :, :, :, :, :, j_pre) = reshape(Ppre, [7, n_a1, n_h, n_th, 2, 2, 4, N_z, len_pre]);
    else
        [pi_ja, pi_aza] = slice_pi16_local(pi_16_J, pi_16_az, 1:(n_db_act*n_df_act), j_act);
        P_act  = slice_j_params_local(P_reg, j_act, J);
        vfo_act = make_vfo_local(1, apFn, [2, 2, 4], 2, semiz_grid_16, pi_ja, pi_aza, V_next_3d, ...
            nd_full, [n_a1, n_h], n_th, 16 * N_z, Backend, true, 'none');
        [Va, Pa] = ValueFnIter_Case1_FHorz(nd_full, n_a_vec, n_z_vec, len_a, dg_full, a_g_vec, z_g_vec, pi_z_mat, ...
            Handles.ReturnFn_3a_mono16, P_act, DiscNames, Handles.RF_ParamNames_mono16, vfo_act);
        V_8d_dev(:, :, :, :, :, :, :, j_act)      = reshape(Va, [n_a1, n_h, n_th, 2, 2, 4, N_z, len_a]);
        Pol_8d_dev(:, :, :, :, :, :, :, :, j_act) = reshape(Pa, [7, n_a1, n_h, n_th, 2, 2, 4, N_z, len_a]);
    end
end

Backend.Sync();
vfi_sec = toc(t_full);

V_8d   = double(gather(V_8d_dev));
Pol_8d = double(gather(Pol_8d_dev));
meta   = struct('Extrapolated', false, 'ProbeAge', NaN, 'SecPerActiveSlice', vfi_sec / max(1, J), ...
    'SecPerPostSlice', 0.0, 'SecPerRetSlice', 0.0, 'ProbeSliceErr', 0.0, ...
    'n_act', numel(j_act), 'n_post', numel(j_post), 'n_ret', numel(j_ret));
end

%% =========================================================================
%% 2D (j, f) SUB-MANIFOLD DAG SOLVER (R2, R3, R4, R5, LOO_NoVec)
%% =========================================================================
function [V_8d, Pol_8d, vfi_sec, meta] = run_dag_2d_vfi_local( ...
    P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, a_2d, th_vec, z_g_vec, pi_z_mat, ...
    DiscNames, apFn_orig, Handles, Backend, cfg)

n_a1 = n_a_vec(1); n_h = n_a_vec(2); n_th = n_a_vec(3); N_z = prod(n_z_vec);
Jr_int = resolve_jr_int_local(P_reg, J);

d_l_Ih = d_g_5d(1 : sum(n_d_5d(1:2)));
d_ic0  = d_g_5d(sum(n_d_5d(1:2)) + 1);

if P_reg.semiz_mode <= 0.5
    n_db_act = 1; dg_db_act = 0.0;
else
    n_db_act = 2; dg_db_act = [0.0; 1.0];
end

dc_ret  = ismember(cfg.dc_mode, {'retire_only', 'all_2a', 'global'});
dc_work = ismember(cfg.dc_mode, {'all_2a', 'global'});
dc_3a   = strcmp(cfg.dc_mode, 'global');

semiz_th_grid = FertSpec.semiz_th_grid;
pi_th_J       = FertSpec.pi_th_J;

Backend.Sync();
t_dag = tic;

V_8d_gpu   = Backend.Zeros(n_a1, n_h, n_th, 2, 2, 4, N_z, J);
Pol_8d_gpu = Backend.Ones(7, n_a1, n_h, n_th, 2, 2, 4, N_z, J);

%% 1. SUB-MANIFOLD 1: LAUNCHED (f = 3, f_idx = 4)
P_f3 = P_reg;
P_f3.K_whanau   = FertSpec.K_whanau_jf(:, 4);
P_f3.fert_phase = 3.0;

if P_reg.fert_mode <= 0.5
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
    P_sub  = slice_j_params_local(P_f3, j_f3_ret, J);
    vfo_r  = make_vfo_local(0, [], [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1, j_f3_ret), [], [], ...
        nd_ret, [n_a1, n_h], 1, 4 * N_z, Backend, cfg.force_lowmem2, dc_flag_str_local(dc_ret, false));
    [Vr, Pr] = invoke_ufhorz_local(nd_ret, [n_a1, n_h], n_z_vec, len_r, dg_ret, a_2d, z_g_vec, pi_z_mat, ...
        Handles.ReturnFn_2a, P_sub, DiscNames, Handles.RF_ParamNames, vfo_r);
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
    P_sub  = slice_j_params_local(P_f3, j_f3_work, J);
    vfo_w  = make_vfo_local(0, [], [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, j_f3_work), [], V_next_f3, ...
        nd_wrk, [n_a1, n_h], 1, 4 * N_z, Backend, cfg.force_lowmem2, dc_flag_str_local(dc_work, false));
    [Vw, Pw] = invoke_ufhorz_local(nd_wrk, [n_a1, n_h], n_z_vec, len_w, dg_wrk, a_2d, z_g_vec, pi_z_mat, ...
        Handles.ReturnFn_2a, P_sub, DiscNames, Handles.RF_ParamNames, vfo_w);
    Vw = reshape(Vw, [n_a1, n_h, 1, 2, 2, 1, N_z, len_w]);
    Pw = reshape(Pw, [7, n_a1, n_h, 1, 2, 2, 1, N_z, len_w]);
    V_8d_gpu(:, :, :, :, :, 4, :, j_f3_work)      = repmat(Vw, [1, 1, n_th, 1, 1, 1, 1, 1]);
    Pol_8d_gpu(:, :, :, :, :, :, 4, :, j_f3_work) = repmat(Pw, [1, 1, 1, n_th, 1, 1, 1, 1, 1]);
end

%% 2. SUB-MANIFOLD 2: POST-FECUND CHILDLESS (f = 0, f_idx = 1, j > j_fec_max)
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
    P_sub  = slice_j_params_local(P_f0, j_pf_ret, J);
    vfo_r  = make_vfo_local(0, [], [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1, j_pf_ret), [], [], ...
        nd_ret, [n_a1, n_h], 1, 4 * N_z, Backend, cfg.force_lowmem2, dc_flag_str_local(dc_ret, false));
    [Vr, Pr] = invoke_ufhorz_local(nd_ret, [n_a1, n_h], n_z_vec, len_r, dg_ret, a_2d, z_g_vec, pi_z_mat, ...
        Handles.ReturnFn_2a, P_sub, DiscNames, Handles.RF_ParamNames, vfo_r);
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
    P_sub  = slice_j_params_local(P_f0, j_pf_work, J);
    vfo_w  = make_vfo_local(0, [], [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, j_pf_work), [], V_next_f0_2d, ...
        nd_wrk, [n_a1, n_h], 1, 4 * N_z, Backend, cfg.force_lowmem2, dc_flag_str_local(dc_work, false));
    [Vw, Pw] = invoke_ufhorz_local(nd_wrk, [n_a1, n_h], n_z_vec, len_w, dg_wrk, a_2d, z_g_vec, pi_z_mat, ...
        Handles.ReturnFn_2a, P_sub, DiscNames, Handles.RF_ParamNames, vfo_w);
    Vw = reshape(Vw, [n_a1, n_h, 1, 2, 2, 1, N_z, len_w]);
    Pw = reshape(Pw, [7, n_a1, n_h, 1, 2, 2, 1, N_z, len_w]);
    V_8d_gpu(:, :, :, :, :, 1, :, j_pf_work)      = repmat(Vw, [1, 1, n_th, 1, 1, 1, 1, 1]);
    Pol_8d_gpu(:, :, :, :, :, :, 1, :, j_pf_work) = repmat(Pw, [1, 1, 1, n_th, 1, 1, 1, 1, 1]);
end

%% 3. SUB-MANIFOLD 3: STAGE-2 YOUTH (f = 2, f_idx = 3)
P_f2 = P_reg;
P_f2.K_whanau   = FertSpec.K_whanau_jf(:, 3);
P_f2.fert_phase = 2.0;
if P_reg.fert_mode > 0.5
    P_f2.j_s1_start = J + 2; P_f2.j_s1_end = J + 1;
    P_f2.j_s2_start = 1;     P_f2.j_s2_end = J;
end

nd_act = [n_d_5d, n_db_act, 1];
dg_act = [d_g_5d; dg_db_act; 0.0];
phi_dyn_bonus = Backend.ToDevice(reshape(FertSpec.nu_dyn * log(max(1e-4, th_vec)), [1, 1, n_th, 1, 1, 1]));

if FertSpec.j_f2_max < J
    V_8d_gpu(:, :, :, :, :, 3, :, (FertSpec.j_f2_max+1):J)      = V_8d_gpu(:, :, :, :, :, 4, :, (FertSpec.j_f2_max+1):J);
    Pol_8d_gpu(:, :, :, :, :, :, 3, :, (FertSpec.j_f2_max+1):J) = Pol_8d_gpu(:, :, :, :, :, :, 4, :, (FertSpec.j_f2_max+1):J);
end

if P_reg.fert_mode <= 0.5
    j_s2_rng = P_reg.j_s2_start : P_reg.j_s2_end;
    len_s2   = numel(j_s2_rng);
    V_jp1_s2 = reshape(V_8d_gpu(:, :, :, :, :, 4, :, P_reg.j_s2_end + 1), [n_a1, n_h, n_th, 2, 2, N_z]);
    P_sub    = slice_j_params_local(P_f2, j_s2_rng, J);
    vfo_s2   = make_vfo_local(1, apFn_orig, [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, j_s2_rng), [], V_jp1_s2, ...
        nd_act, [n_a1, n_h], n_th, 4 * N_z, Backend, cfg.force_lowmem2, dc_flag_str_local(dc_3a, true));
    [Vs2, Ps2] = invoke_ufhorz_local(nd_act, n_a_vec, n_z_vec, len_s2, dg_act, a_g_vec, z_g_vec, pi_z_mat, ...
        Handles.ReturnFn_3a, P_sub, DiscNames, Handles.RF_ParamNames, vfo_s2);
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
        P_sub  = slice_j_params_local(P_f2, jj, J);
        vfo_s2 = make_vfo_local(1, apFn_orig, [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, jj), [], V_blend_2, ...
            nd_act, [n_a1, n_h], n_th, 4 * N_z, Backend, cfg.force_lowmem2, dc_flag_str_local(dc_3a, true));
        [Vj, Pj] = invoke_ufhorz_local(nd_act, n_a_vec, n_z_vec, 1, dg_act, a_g_vec, z_g_vec, pi_z_mat, ...
            Handles.ReturnFn_3a, P_sub, DiscNames, Handles.RF_ParamNames, vfo_s2);
        V_8d_gpu(:, :, :, :, :, 3, :, jj)      = reshape(Vj, [n_a1, n_h, n_th, 2, 2, 1, N_z]);
        Pol_8d_gpu(:, :, :, :, :, :, 3, :, jj) = reshape(Pj, [7, n_a1, n_h, n_th, 2, 2, 1, N_z]);
    end
    if j_f2_min > 1
        V_8d_gpu(:, :, :, :, :, 3, :, 1:(j_f2_min-1))      = repmat(V_8d_gpu(:, :, :, :, :, 3, :, j_f2_min), [1, 1, 1, 1, 1, 1, 1, j_f2_min - 1]);
        Pol_8d_gpu(:, :, :, :, :, :, 3, :, 1:(j_f2_min-1)) = repmat(Pol_8d_gpu(:, :, :, :, :, :, 3, :, j_f2_min), [1, 1, 1, 1, 1, 1, 1, 1, j_f2_min - 1]);
    end
end

%% 4. SUB-MANIFOLD 4: STAGE-1 EARLY CHILDHOOD (f = 1, f_idx = 2)
P_f1 = P_reg;
P_f1.K_whanau   = FertSpec.K_whanau_jf(:, 2);
P_f1.fert_phase = 1.0;
if P_reg.fert_mode > 0.5
    P_f1.j_s1_start = 1;     P_f1.j_s1_end = J;
    P_f1.j_s2_start = J + 2; P_f1.j_s2_end = J + 1;
end

if FertSpec.j_f1_max < J
    V_8d_gpu(:, :, :, :, :, 2, :, (FertSpec.j_f1_max+1):J)      = V_8d_gpu(:, :, :, :, :, 3, :, (FertSpec.j_f1_max+1):J);
    Pol_8d_gpu(:, :, :, :, :, :, 2, :, (FertSpec.j_f1_max+1):J) = Pol_8d_gpu(:, :, :, :, :, :, 3, :, (FertSpec.j_f1_max+1):J);
end

if P_reg.fert_mode <= 0.5
    j_s1_rng = P_reg.j_s1_start : P_reg.j_s1_end;
    len_s1   = numel(j_s1_rng);
    V_jp1_s1 = reshape(V_8d_gpu(:, :, :, :, :, 3, :, P_reg.j_s2_start), [n_a1, n_h, n_th, 2, 2, N_z]);
    P_sub    = slice_j_params_local(P_f1, j_s1_rng, J);
    vfo_s1   = make_vfo_local(1, apFn_orig, [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, j_s1_rng), [], V_jp1_s1, ...
        nd_act, [n_a1, n_h], n_th, 4 * N_z, Backend, cfg.force_lowmem2, dc_flag_str_local(dc_3a, true));
    [Vs1, Ps1] = invoke_ufhorz_local(nd_act, n_a_vec, n_z_vec, len_s1, dg_act, a_g_vec, z_g_vec, pi_z_mat, ...
        Handles.ReturnFn_3a, P_sub, DiscNames, Handles.RF_ParamNames, vfo_s1);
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
        P_sub  = slice_j_params_local(P_f1, jj, J);
        vfo_s1 = make_vfo_local(1, apFn_orig, [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, jj), [], V_blend_1, ...
            nd_act, [n_a1, n_h], n_th, 4 * N_z, Backend, cfg.force_lowmem2, dc_flag_str_local(dc_3a, true));
        [Vj, Pj] = invoke_ufhorz_local(nd_act, n_a_vec, n_z_vec, 1, dg_act, a_g_vec, z_g_vec, pi_z_mat, ...
            Handles.ReturnFn_3a, P_sub, DiscNames, Handles.RF_ParamNames, vfo_s1);
        V_8d_gpu(:, :, :, :, :, 2, :, jj)      = reshape(Vj, [n_a1, n_h, n_th, 2, 2, 1, N_z]);
        Pol_8d_gpu(:, :, :, :, :, :, 2, :, jj) = reshape(Pj, [7, n_a1, n_h, n_th, 2, 2, 1, N_z]);
    end
    if j_f1_min > 1
        V_8d_gpu(:, :, :, :, :, 2, :, 1)      = V_8d_gpu(:, :, :, :, :, 2, :, j_f1_min);
        Pol_8d_gpu(:, :, :, :, :, :, 2, :, 1) = Pol_8d_gpu(:, :, :, :, :, :, 2, :, j_f1_min);
    end
end

%% 5. SUB-MANIFOLD 5: FERTILE PRE-CHILD (f = 0, f_idx = 1, j = j_fec_max:-1:1)
if FertSpec.j_fec_max >= 1
    if P_reg.fert_mode <= 0.5
        j_p1_rng = 1 : FertSpec.j_fec_max;
        len_p1   = numel(j_p1_rng);
        nd_p1    = [n_d_5d(1:2), 1, n_db_act, 1];
        dg_p1    = [d_l_Ih; d_ic0; dg_db_act; 0.0];
        V_jp1_p1 = reshape(V_8d_gpu(:, :, :, :, :, 2, :, P_reg.j_s1_start), [n_a1, n_h, n_th, 2, 2, N_z]);
        P_sub    = slice_j_params_local(P_f0, j_p1_rng, J);
        vfo_p1   = make_vfo_local(1, apFn_orig, [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, j_p1_rng), [], V_jp1_p1, ...
            nd_p1, [n_a1, n_h], n_th, 4 * N_z, Backend, cfg.force_lowmem2, dc_flag_str_local(dc_3a, true));
        [Vp1, Pp1] = invoke_ufhorz_local(nd_p1, n_a_vec, n_z_vec, len_p1, dg_p1, a_g_vec, z_g_vec, pi_z_mat, ...
            Handles.ReturnFn_3a, P_sub, DiscNames, Handles.RF_ParamNames, vfo_p1);
        V_8d_gpu(:, :, :, :, :, 1, :, j_p1_rng)      = reshape(Vp1, [n_a1, n_h, n_th, 2, 2, 1, N_z, len_p1]);
        Pol_8d_gpu(:, :, :, :, :, :, 1, :, j_p1_rng) = reshape(Pp1, [7, n_a1, n_h, n_th, 2, 2, 1, N_z, len_p1]);
    else
        nd_f0      = [n_d_5d(1:2), 1, 2, 2];
        dg_f0      = [d_l_Ih; d_ic0; 0.0; 1.0; 0.0; 1.0];
        semiz_pair = [semiz_th_grid; 0.0; 1.0];
        pi_th0_dev = Backend.ToDevice(reshape(permute(FertSpec.pi_th0, [1, 3, 2]), [1, n_h, n_th, 2, 2, 1]));

        for jj = FertSpec.j_fec_max : -1 : 1
            V0_nx  = reshape(V_8d_gpu(:, :, 1, :, :, 1, :, jj + 1), [n_a1, n_h, 2, 2, 1, N_z]);
            V1_3a  = reshape(V_8d_gpu(:, :, :, :, :, 2, :, jj + 1), [n_a1, n_h, n_th, 2, 2, N_z]);
            V1_bar = reshape(sum(V1_3a .* pi_th0_dev, 3), [n_a1, n_h, 2, 2, 1, N_z]);
            V_pair = cat(5, V0_nx, V1_bar);

            P_sub   = slice_j_params_local(P_f0, jj, J);
            pi_az_j = FertSpec.pi_f0_az(:, :, :, :, :, jj);
            vfo_f0  = make_vfo_local(0, [], [2, 2, 2], 2, semiz_pair, [], pi_az_j, V_pair, ...
                nd_f0, [n_a1, n_h], 1, 8 * N_z, Backend, cfg.force_lowmem2, dc_flag_str_local(dc_work, false));
            [Vj, Pj] = invoke_ufhorz_local(nd_f0, [n_a1, n_h], n_z_vec, 1, dg_f0, a_2d, z_g_vec, pi_z_mat, ...
                Handles.ReturnFn_2a_f0_pair, P_sub, DiscNames, Handles.RF_ParamNames, vfo_f0);
            Vj_f0 = reshape(Vj(:, :, :, :, 1, :), [n_a1, n_h, 1, 2, 2, 1, N_z]);
            Pj_f0 = reshape(Pj(:, :, :, :, :, 1, :), [7, n_a1, n_h, 1, 2, 2, 1, N_z]);
            V_8d_gpu(:, :, :, :, :, 1, :, jj)      = repmat(Vj_f0, [1, 1, n_th, 1, 1, 1, 1]);
            Pol_8d_gpu(:, :, :, :, :, :, 1, :, jj) = repmat(Pj_f0, [1, 1, 1, n_th, 1, 1, 1]);
        end
    end
end

Backend.Sync();
vfi_sec = toc(t_dag);

V_8d   = double(gather(V_8d_gpu));
Pol_8d = double(gather(Pol_8d_gpu));
meta   = struct('Extrapolated', false, 'ProbeAge', NaN, 'SecPerActiveSlice', vfi_sec / max(1, J), ...
    'SecPerPostSlice', 0.0, 'SecPerRetSlice', 0.0, 'ProbeSliceErr', 0.0, ...
    'n_act', J, 'n_post', 0, 'n_ret', 0);
end

function dc_str = dc_flag_str_local(enable_dc, is_exp)
if ~enable_dc
    dc_str = 'none';
elseif is_exp
    dc_str = 'exp_dc2a';
else
    dc_str = 'dc2a';
end
end

function [V_out, Pol_out] = invoke_ufhorz_local(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_sub, DiscNames, RF_ParamNames, vfo)
if isfield(vfo, 'dc_dispatch') && strcmp(vfo.dc_dispatch, 'exp_dc2a')
    % Route 3-asset ExpAsset Divide-and-Conquer directly to ValueFnIter_UFHorz_ExpAsset_DC
    % (ValueFnIter_Case1_FHorz routes experienceasset>=1 to non-DC ValueFnIter_UFHorz_ExpAsset):
    vfo_dc = rmfield(vfo, 'dc_dispatch');
    vfo_dc.divideandconquer = 1;
    vfo_dc.gridinterplayer  = 0;
    vfo_dc.n_e              = 0;
    vfo_dc.exoticpreferences = 'None';
    vfo_dc.experienceassetz     = 0;
    vfo_dc.experienceassete     = 0;
    vfo_dc.experienceassetze    = 0;
    vfo_dc.experienceassetsemiz = 0;
    vfo_dc.experienceassetu     = 0;
    d_gv   = CreateGridvals(n_d, vfi_gpu(d_grid), 1);
    [z_gv_J, pi_z_J, vfo_dc] = ExogShockSetup_FHorz(n_z, vfi_gpu(z_grid), vfi_gpu(pi_z), N_j, P_sub, vfo_dc, 3, 0);
    vfo_dc = SetupNonStandardEndoStates_FHorz(n_d, n_a, vfi_gpu(d_grid), vfi_gpu(a_grid), vfo_dc);
    [V_out, Pol_out] = ValueFnIter_UFHorz_ExpAsset_DC(n_d, n_a, n_z, N_j, d_gv, vfi_gpu(a_grid), z_gv_J, pi_z_J, ReturnFn, P_sub, DiscNames, RF_ParamNames, vfo_dc);
else
    if isfield(vfo, 'dc_dispatch'), vfo = rmfield(vfo, 'dc_dispatch'); end
    [V_out, Pol_out] = ValueFnIter_Case1_FHorz(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_sub, DiscNames, RF_ParamNames, vfo);
end
end

%% =========================================================================
%% UNFACTORED CONVENTIONAL KOLMOGOROV LOOP (R0..R3) & MONTE CARLO PANEL AUDIT
%% =========================================================================
function [StatDist_8d, FertLedger] = unfactored_8d_statdist_loop_local( ...
    Pol_8d, jDist_8d, n_d_5d, n_a_vec, N_z, J, d_g_5d, a_g_vec, pi_z_mat, P_reg, apFn, FertSpec, unpruned_all, Backend, rung_id)
% Iterates explicitly over non-zero/reachable states among all N_a * 16 * N_z = 430,416 states per age
% without precomputing sparse GammaA matrices or contracting 2-asset marginals via accumarray + BLAS.

n_a1 = n_a_vec(1); n_h = n_a_vec(2); n_th = n_a_vec(3);
N_ah = n_a1 * n_h;
N_a  = N_ah * n_th;

d_ic_sub    = d_g_5d(sum(n_d_5d(1:2)) + 1 : sum(n_d_5d(1:3)));
a2_col      = a_g_vec((n_a1 + n_h + 1) : (n_a1 + n_h + n_th));
a2_griddiff = a2_col(2:end) - a2_col(1:end-1);

fn_args      = getAnonymousFnInputNames(apFn);
apParamNames = fn_args(3:end);

Pol_f = reshape(Pol_8d, [7, N_a, 4, 4, N_z, J]);
DistCond = zeros(N_a, 4, 4, N_z, J);
DistCond(:, :, :, :, 1) = reshape(jDist_8d / sum(jDist_8d(:)), [N_a, 4, 4, N_z]);

B_plan_vec      = zeros(J, 1);
B_unplan_vec    = zeros(J, 1);
Launch_flux_th  = zeros(n_th, 1);
Launch_mass_tot = 0.0;
age_vec         = 20.0 + ((1:J)' - 1.0) * P_reg.dt;

k0      = FertSpec.k0_idx;
pi_th_J = FertSpec.pi_th_J;

t_hb0 = tic; t_last_hb = 0.0;
for jj = 1:(J - 1)
    ParamCells = build_aprime_param_cells_local(P_reg, FertSpec, apParamNames, jj, J);
    next_f     = zeros(N_a, 4, 4, N_z);

    for f_idx = 1:4
        for z_c = 1:N_z
            pz_row = pi_z_mat(z_c, :);
            for sz_c = 1:4
                col_mu = DistCond(:, sz_c, f_idx, z_c, jj);
                if ~unpruned_all && ~any(col_mu > 0), continue; end

                if f_idx == 1 && FertSpec.FertMode > 0.5
                    % Mode-1 f = 0 state-contingent transition:
                    for ia = 1:N_a
                        w = col_mu(ia);
                        if ~unpruned_all && w <= 0, continue; end
                        ah_cur  = rem(ia - 1, N_ah) + 1;
                        ia_k0   = ah_cur + N_ah * (k0 - 1);
                        db_i    = Pol_f(4, ia_k0, sz_c, 1, z_c, jj);
                        df_i    = Pol_f(5, ia_k0, sz_c, 1, z_c, jj);
                        a1p_i   = Pol_f(6, ia_k0, sz_c, 1, z_c, jj);
                        hp_i    = Pol_f(7, ia_k0, sz_c, 1, z_c, jj);
                        ah_next = a1p_i + n_a1 * (hp_i - 1);

                        if jj <= FertSpec.j_fec_max
                            if df_i == 2
                                p01 = FertSpec.p_fec_vec(jj);
                                B_plan_vec(jj) = B_plan_vec(jj) + w * p01;
                            else
                                p01 = FertSpec.p_unplan_az(ah_next, sz_c, z_c, jj);
                                B_unplan_vec(jj) = B_unplan_vec(jj) + w * p01;
                            end
                        else
                            p01 = 0.0;
                        end

                        pth_row = pi_th_J(sz_c, :, db_i, jj);
                        ia_stay = ah_next + N_ah * (k0 - 1);
                        w_stay  = w * (1.0 - p01);
                        w_birth = w * p01;

                        for sz_nx = 1:4
                            p_th = pth_row(sz_nx);
                            if p_th <= 0, continue; end
                            if w_stay > 0
                                next_f(ia_stay, sz_nx, 1, :) = reshape(next_f(ia_stay, sz_nx, 1, :), [1, N_z]) + (w_stay * p_th) * pz_row;
                            end
                            if w_birth > 0
                                for k_th = 1:n_th
                                    p_k = FertSpec.pi_th0(hp_i, sz_nx, k_th);
                                    if p_k <= 0, continue; end
                                    ia_b = ah_next + N_ah * (k_th - 1);
                                    next_f(ia_b, sz_nx, 2, :) = reshape(next_f(ia_b, sz_nx, 2, :), [1, N_z]) + (w_birth * p_th * p_k) * pz_row;
                                end
                            end
                        end
                    end
                else
                    % 3-asset Tan interpolation state-by-state:
                    PCell = ParamCells{f_idx};
                    for ia = 1:N_a
                        w = col_mu(ia);
                        if ~unpruned_all && w <= 0, continue; end
                        th_i  = floor((ia - 1) / N_ah) + 1;
                        ic_i  = Pol_f(3, ia, sz_c, f_idx, z_c, jj);
                        db_i  = Pol_f(4, ia, sz_c, f_idx, z_c, jj);
                        a1p_i = Pol_f(6, ia, sz_c, f_idx, z_c, jj);
                        hp_i  = Pol_f(7, ia, sz_c, f_idx, z_c, jj);
                        ah_nx = a1p_i + n_a1 * (hp_i - 1);

                        ap_val = apFn(d_ic_sub(ic_i), a2_col(th_i), PCell{:});
                        if ap_val <= a2_col(1)
                            lo_i = 1; pr_lo = 1.0;
                        elseif ap_val >= a2_col(end)
                            lo_i = n_th - 1; pr_lo = 0.0;
                        else
                            [~, up_i] = max(a2_col > ap_val);
                            lo_i  = max(1, up_i - 1);
                            pr_lo = 1.0 - (ap_val - a2_col(lo_i)) / a2_griddiff(lo_i);
                        end
                        ia_lo = ah_nx + N_ah * (lo_i - 1);
                        ia_hi = ia_lo + N_ah;

                        if f_idx == 1
                            p_tr = FertSpec.p_fec_vec(jj);
                            B_plan_vec(jj) = B_plan_vec(jj) + w * p_tr;
                            f_stay = 1; f_go = 2;
                        elseif f_idx == 2
                            p_tr = FertSpec.p_12_vec(jj);
                            f_stay = 2; f_go = 3;
                        elseif f_idx == 3
                            p_tr = FertSpec.p_23_vec(jj);
                            f_stay = 3; f_go = 4;
                            if p_tr > 0
                                Launch_flux_th(lo_i)     = Launch_flux_th(lo_i)     + w * p_tr * pr_lo;
                                Launch_flux_th(lo_i + 1) = Launch_flux_th(lo_i + 1) + w * p_tr * (1.0 - pr_lo);
                                Launch_mass_tot          = Launch_mass_tot + w * p_tr;
                            end
                        else
                            p_tr = 0.0;
                            f_stay = 4; f_go = 4;
                        end

                        pth_row = pi_th_J(sz_c, :, db_i, jj);
                        for sz_nx = 1:4
                            p_th = pth_row(sz_nx);
                            if p_th <= 0, continue; end
                            w_sz = w * p_th;
                            if p_tr < 1.0
                                ws = w_sz * (1.0 - p_tr);
                                if pr_lo > 0
                                    next_f(ia_lo, sz_nx, f_stay, :) = reshape(next_f(ia_lo, sz_nx, f_stay, :), [1, N_z]) + (ws * pr_lo) * pz_row;
                                end
                                if pr_lo < 1.0
                                    next_f(ia_hi, sz_nx, f_stay, :) = reshape(next_f(ia_hi, sz_nx, f_stay, :), [1, N_z]) + (ws * (1.0 - pr_lo)) * pz_row;
                                end
                            end
                            if p_tr > 0.0
                                wg = w_sz * p_tr;
                                if pr_lo > 0
                                    next_f(ia_lo, sz_nx, f_go, :) = reshape(next_f(ia_lo, sz_nx, f_go, :), [1, N_z]) + (wg * pr_lo) * pz_row;
                                end
                                if pr_lo < 1.0
                                    next_f(ia_hi, sz_nx, f_go, :) = reshape(next_f(ia_hi, sz_nx, f_go, :), [1, N_z]) + (wg * (1.0 - pr_lo)) * pz_row;
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    DistCond(:, :, :, :, jj + 1) = next_f;
    el_hb = toc(t_hb0);
    if (el_hb - t_last_hb >= 60.0) || (jj == 1) || (jj == J - 1)
        eta_hb = (el_hb / jj) * ((J - 1) - jj);
        c_hb = clock();
        fprintf('  [%02d:%02d:%02.0f] [%s Kolmogorov CPU | unpruned=%d] j=%2d/%2d | elapsed %5.1fs | ETA %5.1fs\n', ...
            c_hb(4), c_hb(5), floor(c_hb(6)), rung_id, double(unpruned_all), jj, J - 1, el_hb, eta_hb);
        Backend.FlushConsole();
        t_last_hb = el_hb;
    end
end

mewj_vec    = reshape(double(gather(P_reg.mewj)), [1, 1, 1, 1, J]);
StatDist_8d = reshape(DistCond .* mewj_vec, [n_a1, n_h, n_th, 2, 2, 4, N_z, J]);
FertLedger  = pack_fert_ledger_local(DistCond, B_plan_vec, B_unplan_vec, Launch_flux_th, Launch_mass_tot, age_vec, P_reg.dt, FertSpec, J, n_th);
end

function MCSummary = run_monte_carlo_panel_audit_local( ...
    Pol_8d, jDist_8d, StatDist_ref, FL_ref, n_d_5d, n_a_vec, N_z, J, d_g_5d, a_g_vec, pi_z_mat, P_reg, apFn, FertSpec, nsim_vec)
% Vectorized cohort panel simulator auditing O(N_sim^{-1/2}) sampling noise vs. exact R4 conservation.

n_a1 = n_a_vec(1); n_h = n_a_vec(2); n_th = n_a_vec(3);
N_ah = n_a1 * n_h; N_a = N_ah * n_th;
d_ic_sub    = d_g_5d(sum(n_d_5d(1:2)) + 1 : sum(n_d_5d(1:3)));
a2_col      = a_g_vec((n_a1 + n_h + 1) : (n_a1 + n_h + n_th));
a2_griddiff = a2_col(2:end) - a2_col(1:end-1);
fn_args      = getAnonymousFnInputNames(apFn);
apParamNames = fn_args(3:end);

Pol_flat = reshape(Pol_8d, [7, N_a * 4 * 4 * N_z, J]);
cdf_j1   = cumsum(jDist_8d(:) / sum(jDist_8d(:)));
cdf_z    = cumsum(pi_z_mat, 2);
cdf_th0  = cumsum(FertSpec.pi_th0, 3);
mewj_vec = double(gather(P_reg.mewj(:)));

nsim_vec = nsim_vec(:)';
Rows     = cell(numel(nsim_vec), 1);

for idx_s = 1:numel(nsim_vec)
    N_sim = round(nsim_vec(idx_s));
    rng(20261207 + idx_s, 'twister');
    t_mc = tic;

    u0 = rand(N_sim, 1);
    [~, st_lin] = histc(u0, [0; cdf_j1(1:end-1); 1.0 + eps]);
    st_lin = min(max(st_lin, 1), numel(cdf_j1));

    ia_cur = rem(st_lin - 1, N_a) + 1;
    rem1   = floor((st_lin - 1) / N_a);
    sz_cur = rem(rem1, 4) + 1;
    rem2   = floor(rem1 / 4);
    f_cur  = rem(rem2, 4) + 1;
    z_cur  = floor(rem2 / 4) + 1;

    DistMC = zeros(N_a * 4 * 4 * N_z, J);
    DistMC(:, 1) = accumarray(st_lin, 1.0 / N_sim, [N_a * 4 * 4 * N_z, 1]) * mewj_vec(1);
    unplan_cnt = 0; birth_cnt = 0;

    for jj = 1:(J - 1)
        ParamCells = build_aprime_param_cells_local(P_reg, FertSpec, apParamNames, jj, J);
        lin_cur = ia_cur + N_a * (sz_cur - 1) + (N_a * 4) * (f_cur - 1) + (N_a * 16) * (z_cur - 1);

        ic_i  = Pol_flat(3, lin_cur, jj)';
        db_i  = Pol_flat(4, lin_cur, jj)';
        df_i  = Pol_flat(5, lin_cur, jj)';
        a1p_i = Pol_flat(6, lin_cur, jj)';
        hp_i  = Pol_flat(7, lin_cur, jj)';
        ah_nx = a1p_i + n_a1 * (hp_i - 1);
        th_cur = floor((ia_cur - 1) / N_ah) + 1;

        f_nx  = f_cur;
        th_nx = th_cur;

        % Phase transitions & theta_c draws:
        u_ph = rand(N_sim, 1);
        u_th = rand(N_sim, 1);

        m_f0 = (f_cur == 1);
        if any(m_f0)
            if FertSpec.FertMode > 0.5
                p01 = zeros(N_sim, 1);
                if jj <= FertSpec.j_fec_max
                    m_pl = m_f0 & (df_i == 2);
                    m_up = m_f0 & (df_i ~= 2);
                    p01(m_pl) = FertSpec.p_fec_vec(jj);
                    if any(m_up)
                        lin_up = ah_nx(m_up) + N_ah * (sz_cur(m_up) - 1) + (N_ah * 4) * (z_cur(m_up) - 1);
                        p_u_slice = FertSpec.p_unplan_az(:, :, :, jj);
                        p01(m_up) = p_u_slice(lin_up);
                    end
                end
                born = m_f0 & (u_ph < p01);
                stay = m_f0 & ~born;
                f_nx(born)  = 2;
                th_nx(stay) = FertSpec.k0_idx;
                birth_cnt   = birth_cnt + sum(born);
                unplan_cnt  = unplan_cnt + sum(born & (df_i ~= 2));
            else
                p01  = FertSpec.p_fec_vec(jj);
                born = m_f0 & (u_ph < p01);
                f_nx(born) = 2;
                birth_cnt  = birth_cnt + sum(born);
            end
        end

        % 3-asset Tan stochastic rounding on active 3-asset states:
        for f_act = 1:4
            if f_act == 1 && FertSpec.FertMode > 0.5, continue; end
            m_fa = (f_cur == f_act);
            if ~any(m_fa), continue; end
            PC = ParamCells{f_act};
            ap_v = apFn(d_ic_sub(ic_i(m_fa)), a2_col(th_cur(m_fa)), PC{:});
            [~, up_idx] = max(a2_col(:)' > ap_v(:), [], 2);
            lo_idx = max(1, up_idx - 1);
            lo_idx(ap_v <= a2_col(1))   = 1;
            lo_idx(ap_v >= a2_col(end)) = n_th - 1;
            pr_lo = 1.0 - (ap_v(:) - a2_col(lo_idx)) ./ a2_griddiff(lo_idx);
            pr_lo(ap_v <= a2_col(1))   = 1.0;
            pr_lo(ap_v >= a2_col(end)) = 0.0;
            th_nx(m_fa) = lo_idx + double(u_th(m_fa) >= pr_lo);

            if f_act == 2
                f_nx(m_fa & (u_ph < FertSpec.p_12_vec(jj))) = 3;
            elseif f_act == 3
                f_nx(m_fa & (u_ph < FertSpec.p_23_vec(jj))) = 4;
            end
        end

        % Semi-exogenous (ten, hlth) draw:
        u_sz = rand(N_sim, 1);
        cdf_sz_j = cumsum(FertSpec.pi_th_J(:, :, :, jj), 2);
        sz_nx = sz_cur;
        for db_v = 1:size(cdf_sz_j, 3)
            for sz_v = 1:4
                m_s = (db_i == db_v) & (sz_cur == sz_v);
                if ~any(m_s), continue; end
                c_row = reshape(cdf_sz_j(sz_v, :, db_v), [1, 4]);
                sz_nx(m_s) = sum(u_sz(m_s) > c_row, 2) + 1;
                sz_nx(m_s) = min(4, sz_nx(m_s));
            end
        end

        % If Mode-1 newborn birth occurred, draw initial skill theta_{c,0} given (hp_i, sz_nx):
        if FertSpec.FertMode > 0.5
            m_born = (f_cur == 1) & (f_nx == 2);
            if any(m_born)
                idx_b = find(m_born);
                for ii = 1:numel(idx_b)
                    r_i = idx_b(ii);
                    c_th0 = reshape(cdf_th0(hp_i(r_i), sz_nx(r_i), :), [1, n_th]);
                    th_nx(r_i) = min(n_th, sum(u_th(r_i) > c_th0) + 1);
                end
            end
        end

        % Exogenous z' draw:
        u_z = rand(N_sim, 1);
        z_nx = z_cur;
        for z_v = 1:N_z
            m_z = (z_cur == z_v);
            if ~any(m_z), continue; end
            z_nx(m_z) = min(N_z, sum(u_z(m_z) > cdf_z(z_v, :), 2) + 1);
        end

        ia_cur = ah_nx + N_ah * (th_nx - 1);
        sz_cur = sz_nx;
        f_cur  = f_nx;
        z_cur  = z_nx;

        lin_nx = ia_cur + N_a * (sz_cur - 1) + (N_a * 4) * (f_cur - 1) + (N_a * 16) * (z_cur - 1);
        DistMC(:, jj + 1) = accumarray(lin_nx, 1.0 / N_sim, [N_a * 4 * 4 * N_z, 1]) * mewj_vec(jj + 1);
    end

    mc_sec    = toc(t_mc);
    mu_mc     = reshape(DistMC, size(StatDist_ref));
    l1_err    = sum(abs(mu_mc(:) - StatDist_ref(:)));
    linf_err  = max(abs(mu_mc(:) - StatDist_ref(:)));
    om_unp_mc = unplan_cnt / max(1, birth_cnt);

    Rows{idx_s} = struct('N_sim', N_sim, 'mc_sec', mc_sec, 'L1_DistErr', l1_err, ...
        'LInf_DistErr', linf_err, 'OmegaUnplanErr', abs(om_unp_mc - FL_ref.Omega_unplan));
end
MCSummary = struct('Runs', {Rows});
end

%% =========================================================================
%% SUB-MANIFOLD MONOTONICITY DIAGNOSTIC (EXPLAINS WHY GLOBAL DC2A VIOLATES)
%% =========================================================================
function MonoReport = audit_8d_policy_monotonicity_local(Pol_8d, n_a_vec, a_g_vec, P_reg, FertSpec)
% Audits aprime_idx = Pol_8d(6, a, h, th, ten, hlth, f, z, j) monotonicity along a_1 = 1..61
% across every (f_idx, age_stratum, ten_state) cell.

n_a1 = n_a_vec(1); n_h = n_a_vec(2); n_th = n_a_vec(3);
J    = P_reg.J;
Jr_int = resolve_jr_int_local(P_reg, J);
a_vec  = a_g_vec(1:n_a1);

ap_pol = reshape(Pol_8d(6, :, :, :, :, :, :, :, :), [n_a1, n_h, n_th, 2, 2, 4, size(Pol_8d, 8), J]);
dap    = diff(ap_pol, 1, 1); % [(n_a1-1), n_h, n_th, ten=2, hlth=2, f=4, N_z, J]

Blocks = { ...
    'f3_Launched_Retire',    4, max(min(J, 4), Jr_int):J; ...
    'f3_Launched_Work',      4, min(J, 4):(Jr_int - 1); ...
    'f0_PostFecund_Retire',  1, max(FertSpec.j_fec_max + 1, Jr_int):J; ...
    'f0_PostFecund_Work',    1, (FertSpec.j_fec_max + 1):min(J, Jr_int - 1); ...
    'f2_Stage2_Youth',       3, min(FertSpec.j_f2_max, 3):FertSpec.j_f2_max; ...
    'f1_Stage1_EarlyChild',  2, min(FertSpec.j_f1_max, 2):FertSpec.j_f1_max; ...
    'f0_Fertile_PreChild',   1, 1:FertSpec.j_fec_max};

TenNames = {'Renter', 'Owner'};
Rows     = {};

for b = 1:size(Blocks, 1)
    b_name = Blocks{b, 1};
    f_idx  = Blocks{b, 2};
    j_rng  = Blocks{b, 3};
    if isempty(j_rng), continue; end

    for ten_i = 1:2
        sub = dap(:, :, :, ten_i, :, f_idx, :, j_rng);
        n_edges = numel(sub);
        viol_mask = (sub < 0);
        n_viol    = sum(viol_mask(:));
        min_step  = min(sub(:));
        first_a_ratio = NaN;
        if n_viol > 0
            any_a = find(any(reshape(viol_mask, [n_a1 - 1, numel(sub) / (n_a1 - 1)]), 2), 1, 'first');
            first_a_ratio = a_vec(any_a + 1) / max(1e-8, P_reg.Q_reg);
        end
        Rows{end + 1, 1} = struct( ...
            'SubManifold',      b_name, ...
            'Tenure',           TenNames{ten_i}, ...
            'f_idx',            f_idx, ...
            'j_min',            min(j_rng), ...
            'j_max',            max(j_rng), ...
            'TotalTransitions', n_edges, ...
            'Violations',       n_viol, ...
            'ViolationShare',   n_viol / max(1, n_edges), ...
            'MaxDropGridPts',   abs(min(0, min_step)), ...
            'FirstViol_a_over_Q', first_a_ratio, ...
            'StrictlyMonotone', (n_viol == 0)); %#ok<AGROW>
    end
end

MonoReport = struct('Rows', {Rows});
end

%% =========================================================================
%% SHARED ZERO-CAPTURE HANDLES, VFOPTIONS, & MONOLITHIC PI_16 BUILDERS
%% =========================================================================
function Handles = build_zero_capture_handles_local()
Handles = struct();

Handles.ReturnFn_3a = @(l, Ih, ic, d_bid, d_fert, aprime, hprime, a, h, theta_c, ten_state, hlth_state, z, ...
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

Handles.ReturnFn_2a = @(l, Ih, ic, d_bid, d_fert, aprime, hprime, a, h, ten_state, hlth_state, z, ...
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

Handles.ReturnFn_2a_f0_pair = @(l, Ih, ic, d_bid, d_fert, aprime, hprime, a, h, ten_state, hlth_state, f_loc, z, ...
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

% Monolithic N_semiz = 16 handles (fert_state enters directly as 3rd semi-exogenous grid state):
Handles.ReturnFn_3a_mono16 = @ReturnFn_SpatialHH_SemiExo8D;
Handles.ReturnFn_2a_mono16 = @(l, Ih, ic, d_bid, d_fert, aprime, hprime, a, h, ten_state, hlth_state, fert_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    n_stage1_steps, n_stage2_steps, Q_reg_base, K_whanau, semiz_mode, ...
    fert_mode, vartheta_child, beq_childless_mult, psi_rent_fam, psi_early_fert, Delta_T_KKG) ...
    ReturnFn_SpatialHH_SemiExo8D(l, Ih, ic, d_bid, d_fert, aprime, hprime, a, h, 1.0, ten_state, hlth_state, fert_state, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    n_stage1_steps, n_stage2_steps, Q_reg_base, K_whanau, semiz_mode, ...
    fert_mode, vartheta_child, beq_childless_mult, psi_rent_fam, psi_early_fert, Delta_T_KKG);

Handles.RF_ParamNames_mono16 = { ...
    'w_reg', 'r', 'Q_reg', 'G_reg', 'phi_nd', 'mu_maint', 'upsilon_h', 'chi_bar', 'ebar_energy', ...
    'Transfer_Geo', 'p_super', 'c_floor', 'G_ece_stage1', 'G_ece_stage2', 'gbar_ece', 's_sub', ...
    'omega_ic', 'gamma1_self', 'gamma1_inv', 'gamma1_par', 'phi1_ces', ...
    'gamma2_self', 'gamma2_inv', 'gamma2_par', 'phi2_ces', ...
    'delta_hc', 'alpha_I', 'alpha_H', 'b1_beq', 'b2_beq', 'YouthGrant', ...
    'tau_l', 'tau_c', 'tau_k', 'tau_a', 'tau_b', 'agej', 'Jr', 'sj', 'dt', ...
    'n_stage1_steps', 'n_stage2_steps', 'Q_reg_base', 'K_whanau', 'semiz_mode', ...
    'fert_mode', 'vartheta_child', 'beq_childless_mult', 'psi_rent_fam', 'psi_early_fert', 'Delta_T_KKG'};

Handles.RF_ParamNames = [Handles.RF_ParamNames_mono16, {'fert_phase'}];
end

function [pi_16_J, pi_16_az] = build_monolithic_16_transitions_local(FertSpec, N_ah, N_z, J, n_db, n_df, fert_mode)
n_ds     = n_db * n_df;
pi_th_J  = FertSpec.pi_th_J;
pi_16_J  = zeros(16, 16, n_ds, J);
pi_16_az = [];

for jj = 1:J
    p01 = FertSpec.p_fec_vec(jj);
    p12 = FertSpec.p_12_vec(jj);
    p23 = FertSpec.p_23_vec(jj);
    P_f = [1.0 - p01, p01,       0.0,       0.0; ...
           0.0,       1.0 - p12, p12,       0.0; ...
           0.0,       0.0,       1.0 - p23, p23; ...
           0.0,       0.0,       0.0,       1.0];
    for df_i = 1:n_df
        for db_i = 1:n_db
            ds_i = db_i + n_db * (df_i - 1);
            P_th = pi_th_J(:, :, db_i, jj);
            pi_16_J(:, :, ds_i, jj) = kron(P_f, P_th);
        end
    end
end

if fert_mode > 0.5
    % State-contingent 16x16 tensor [N_ah, 16, 16, N_z, n_ds, J] for exact Mode-1 R0/R1 EV workload:
    pi_16_az = zeros(N_ah, 16, 16, N_z, n_ds, J);
    for jj = 1:J
        for df_i = 1:n_df
            for db_i = 1:n_db
                ds_i = db_i + n_db * (df_i - 1);
                base_block = reshape(pi_16_J(:, :, ds_i, jj), [1, 16, 16, 1]);
                pi_16_az(:, :, :, :, ds_i, jj) = repmat(base_block, [N_ah, 1, 1, N_z]);
                if jj <= FertSpec.j_fec_max
                    P_th = reshape(pi_th_J(:, :, db_i, jj), [1, 4, 4, 1]);
                    if df_i == 2
                        p01_sc = FertSpec.p_fec_vec(jj);
                        pi_16_az(:, 1:4, 1:4, :, ds_i, jj) = repmat((1.0 - p01_sc) * P_th, [N_ah, 1, 1, N_z]);
                        pi_16_az(:, 1:4, 5:8, :, ds_i, jj) = repmat(p01_sc         * P_th, [N_ah, 1, 1, N_z]);
                    else
                        p01_arr = reshape(FertSpec.p_unplan_az(:, :, :, jj), [N_ah, 4, 1, N_z]);
                        pi_16_az(:, 1:4, 1:4, :, ds_i, jj) = (1.0 - p01_arr) .* P_th;
                        pi_16_az(:, 1:4, 5:8, :, ds_i, jj) = p01_arr         .* P_th;
                    end
                else
                    P_th = reshape(pi_th_J(:, :, db_i, jj), [1, 4, 4, 1]);
                    pi_16_az(:, 1:4, 1:4, :, ds_i, jj) = repmat(P_th, [N_ah, 1, 1, N_z]);
                    pi_16_az(:, 1:4, 5:8, :, ds_i, jj) = 0.0;
                end
            end
        end
    end
end
end

function [pi_j_sub, pi_az_sub] = slice_pi16_local(pi_16_J, pi_16_az, ds_idx, j_rng)
pi_j_sub = pi_16_J(:, :, ds_idx, j_rng);
if ~isempty(pi_16_az)
    pi_az_sub = pi_16_az(:, :, :, :, ds_idx, j_rng);
else
    pi_az_sub = [];
end
end

function vfo = make_vfo_local(is_exp, apFn, n_semiz_vec, l_dsemiz, semiz_grid, pi_semiz_slice, pi_semiz_az_slice, V_Jp1, nd_vec, na1_vec, n_th, N_bothz, Backend, force_lm2, dc_str)
avail_bytes = Backend.MemoryGB * 1e9;
if ~isfinite(avail_bytes) || avail_bytes <= 0
    avail_bytes = 8.0e9;
end

N_d_in     = prod(nd_vec(1 : (numel(nd_vec) - l_dsemiz)));
rm_bytes_0 = N_d_in * (prod(na1_vec) ^ 2) * n_th * N_bothz * 8;
rm_bytes_1 = rm_bytes_0 * (prod(n_semiz_vec) / max(1, N_bothz));

if force_lm2
    lowmem = 2;
elseif Backend.UseGPU
    budget_bytes = 0.82 * avail_bytes;
    if (2.5 * rm_bytes_0 <= budget_bytes) && (rm_bytes_0 <= 1.5e9)
        lowmem = 0;
    elseif (2.5 * rm_bytes_1 <= budget_bytes) && (rm_bytes_1 <= 5.5e9)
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
    if (2.5 * rm_bytes_0 <= budget_bytes) && (rm_bytes_0 <= 2.0e9)
        lowmem = 0;
    elseif (2.5 * rm_bytes_1 <= budget_bytes) && (rm_bytes_1 <= 4.8e9)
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

if strcmp(dc_str, 'dc2a')
    vfo.divideandconquer = 1;
elseif strcmp(dc_str, 'exp_dc2a')
    vfo.dc_dispatch = 'exp_dc2a';
end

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

%% =========================================================================
%% SMALL SHARED STATE/PARAMETER HELPERS
%% =========================================================================
function V_cont = make_probe_continuation_local(Opts, n_a1, n_h, n_th, N_z, jj, J)
if jj >= J
    V_cont = [];
elseif isfield(Opts, 'RefOut') && isstruct(Opts.RefOut)
    V_cont = reshape(Opts.RefOut.V(:, :, :, :, :, :, :, jj + 1), [n_a1, n_h, n_th, 2, 2, 4, N_z]);
else
    V_cont = zeros(n_a1, n_h, n_th, 2, 2, 4, N_z);
end
end

function V_cont = make_probe_2a_continuation_local(Opts, n_a1, n_h, N_z, jj, J)
if jj >= J
    V_cont = [];
elseif isfield(Opts, 'RefOut') && isstruct(Opts.RefOut)
    V_cont = reshape(Opts.RefOut.V(:, :, 1, :, :, :, :, jj + 1), [n_a1, n_h, 2, 2, 4, N_z]);
else
    V_cont = zeros(n_a1, n_h, 2, 2, 4, N_z);
end
end

function Jr_int = resolve_jr_int_local(P_reg, J)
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
end

function ParamCells = build_aprime_param_cells_local(P_reg, FertSpec, apParamNames, jj, J)
ParamCells = cell(4, 1);
if FertSpec.FertMode <= 0.5
    c0 = num2cell(reshape(double(gather(CreateVectorFromParams(P_reg, apParamNames, jj))), 1, []));
    ParamCells = {c0; c0; c0; c0};
else
    P_loc1 = P_reg; P_loc1.K_whanau = FertSpec.K_whanau_jf(:, 2);
    P_loc1.j_s1_start = 1; P_loc1.j_s1_end = J; P_loc1.j_s2_start = J + 2; P_loc1.j_s2_end = J + 1;
    c1 = num2cell(reshape(double(gather(CreateVectorFromParams(P_loc1, apParamNames, jj))), 1, []));

    P_loc2 = P_reg; P_loc2.K_whanau = FertSpec.K_whanau_jf(:, 3);
    P_loc2.j_s1_start = J + 2; P_loc2.j_s1_end = J + 1; P_loc2.j_s2_start = 1; P_loc2.j_s2_end = J;
    c2 = num2cell(reshape(double(gather(CreateVectorFromParams(P_loc2, apParamNames, jj))), 1, []));

    P_loc3 = P_reg; P_loc3.K_whanau = FertSpec.K_whanau_jf(:, 4);
    P_loc3.j_s1_start = J + 2; P_loc3.j_s1_end = J + 1; P_loc3.j_s2_start = J + 2; P_loc2.j_s2_end = J + 1;
    P_loc3.j_s2_end = J + 1;
    c3 = num2cell(reshape(double(gather(CreateVectorFromParams(P_loc3, apParamNames, jj))), 1, []));

    ParamCells = {c3; c1; c2; c3};
end
end

function FertLedger = pack_fert_ledger_local(DistCond, B_plan_vec, B_unplan_vec, Launch_flux_th, Launch_mass_tot, age_vec, dt, FertSpec, J, n_th)
age_masses = reshape(sum(sum(sum(sum(DistCond, 1), 2), 3), 4), [J, 1]);
f_shares_J = reshape(sum(sum(sum(DistCond, 1), 2), 4), [4, J])';

tot_plan   = sum(B_plan_vec);
tot_unplan = sum(B_unplan_vec);
tot_births = tot_plan + tot_unplan;
if tot_births > 1e-14
    unplan_share   = tot_unplan / tot_births;
    mean_birth_age = sum((B_plan_vec + B_unplan_vec) .* (age_vec + 0.5 * dt)) / tot_births;
else
    unplan_share   = 0.0;
    mean_birth_age = NaN;
end

j_post_fec      = min(J, FertSpec.j_fec_max + 1);
childless_share = f_shares_J(j_post_fec, 1);

if Launch_mass_tot > 1e-14
    M_launch = Launch_flux_th / Launch_mass_tot;
else
    M_launch = ones(n_th, 1) / n_th;
end

FertLedger = struct( ...
    'AgeMasses',              age_masses, ...
    'MaxMassConservationErr', max(abs(age_masses - 1.0)), ...
    'PhaseSharesByAge',       f_shares_J, ...
    'B_plan_vec',             B_plan_vec, ...
    'B_unplan_vec',           B_unplan_vec, ...
    'TotalBirthRateCohort',   tot_births, ...
    'Omega_unplan',           unplan_share, ...
    'Omega_childless',        childless_share, ...
    'MeanAgeFirstBirth',      mean_birth_age, ...
    'M_launch_theta',         M_launch);
end

function P_sub = slice_j_params_local(P_reg, j_range, J)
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
    j7_ah = sum(jDist_7d, 3);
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
    reg_idx = find(strcmp(fieldnames(Params.Q_reg), hh_type), 1);
    P_single.u_target_4x5 = [0.0, Params.u_target_4x5(reg_idx, end)];
end

[jDist_5d_struct, ~] = Build_IntergenTransitionMatrix( ...
    SD_wrap, PL_wrap, V_wrap, nd_wrap, na_wrap, nz_wrap, dg_wrap, ag_wrap, zg_wrap, pz_wrap, P_single, {reg});

jDist_8d_new = lift_5d_jdist_to_8d_local(jDist_5d_struct.(hh_type), n_a_vec, N_z, a_g, P_reg, FertSpec);
end

function val = get_opt_local(S, fname, default_val)
if isstruct(S) && isfield(S, fname) && ~isempty(S.(fname))
    val = S.(fname);
else
    val = default_val;
end
end


%% =========================================================================
%% STOCK VFITOOLKIT BASELINE (R00): UNSPLIT N_d=336 + REPELEM EV + LOWMEM=2
%% =========================================================================
function [V_8d, Pol_8d, vfi_sec, meta] = run_stock_vfitoolkit_r00_local( ...
    P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, z_g_vec, pi_z_mat, ...
    DiscNames, apFn, Handles, Backend, run_full, max_sec, Opts)
% Reproduces Stock VFIToolkit-matlab ValueFnIter_Case1_FHorz_ExpAsset_semiz_lowmem2_raw:
%   1. Unsplit N_d = 336 ([4, 3, 7, 2, 2]) evaluated in a single 4.41 GB [336, 427, 427, 9] slice
%      per (semiz, z) state (112 slices/age * 27 ages = 3,024 slices) via scalar arrayfun.
%   2. Dense repelem + repmat DiscountedEV expansion to [336, 427, 427, 9] per (semiz, z) state
%      (no UFHorz N_d_outer split and no implicit singleton broadcast).
%   3. Proves < 1e-13 slice parity against R4 in Mode 0 and scales exact measured slice wall-clock
%      across all 112 * J = 3,024 slices when full horizon exceeds MaxRungSeconds.

n_a1 = n_a_vec(1); n_h = n_a_vec(2); n_th = n_a_vec(3);
N_a1 = n_a1 * n_h; N_a = N_a1 * n_th; N_z = prod(n_z_vec);

if P_reg.semiz_mode <= 0.5, n_db = 1; dg_db = 0.0; else, n_db = 2; dg_db = [0.0; 1.0]; end
if P_reg.fert_mode  <= 0.5, n_df = 1; dg_df = 0.0; else, n_df = 2; dg_df = [0.0; 1.0]; end

nd_all  = [n_d_5d, n_db, n_df]; % [4, 3, 7, 2, 2] -> N_d = 336
dg_all  = [d_g_5d; dg_db; dg_df];
N_d_all = prod(nd_all);
N_d1    = prod(n_d_5d(1:2));    % 12
N_d2    = n_d_5d(3);            % 7
N_dsz   = n_db * n_df;          % 4

semiz_grid_16 = [FertSpec.semiz_th_grid(:); (0:3)'];
[pi_16_J, pi_16_az] = build_monolithic_16_transitions_local(FertSpec, N_a1, N_z, J, n_db, n_df, P_reg.fert_mode);

d_gv    = Backend.ToDevice(CreateGridvals(nd_all, dg_all, 1));      % [336 x 5]
a1_gv   = Backend.ToDevice(CreateGridvals([n_a1, n_h], a_g_vec(1:(n_a1+n_h)), 1)); % [427 x 2]
a2_gv   = Backend.ToDevice(a_g_vec((n_a1+n_h+1):end));             % [9 x 1]
d2_gv   = Backend.ToDevice(d_g_5d(sum(n_d_5d(1:2))+1 : sum(n_d_5d))); % [7 x 1]
sz_gv   = Backend.ToDevice(CreateGridvals([2, 2, 4], semiz_grid_16, 1)); % [16 x 3]
z_gv    = Backend.ToDevice(z_g_vec(:));
pi_z_d  = Backend.ToDevice(pi_z_mat);

fn_ap_args   = getAnonymousFnInputNames(apFn);
apParamNames = fn_ap_args(3:end);
N_bothz      = 16 * N_z; % 112 (semiz, z) states per age

% Determine how many (semiz, z) slices at probe age jj_probe fit inside safety budget:
jj_probe = min(J - 1, max(1, FertSpec.j_f2_max));
V_cont   = Backend.ToDevice(reshape(make_probe_continuation_local(Opts, n_a1, n_h, n_th, N_z, jj_probe, J), [N_a, N_bothz]));

P_prb   = slice_j_params_local(P_reg, jj_probe, J);
rf_vec  = double(gather(CreateVectorFromParams(P_prb, Handles.RF_ParamNames_mono16, 1)));
ap_vec  = double(gather(CreateVectorFromParams(P_prb, apParamNames, 1)));
df_j    = double(gather(prod(CreateVectorFromParams(P_prb, DiscNames, 1))));

c_now = clock();
fprintf('  [%02d:%02d:%02.0f] [R00_StockVFI] Timing live unsplit [336 x 427 x 427 x 9] (4.41 GB/slice) + repelem EV under lowmemory=2...\n', ...
    c_now(4), c_now(5), floor(c_now(6)));
Backend.FlushConsole();

% Warm-up 1 slice so PTX compilation is excluded from steady-state slice rate:
eval_one_stock_bz_slice_local(1, jj_probe, d_gv, a1_gv, a2_gv, d2_gv, sz_gv, z_gv, ...
    V_cont, df_j, pi_z_d, pi_16_J, pi_16_az, apFn, ap_vec, rf_vec, Handles.ReturnFn_3a_mono16, ...
    N_d_all, N_d1, N_d2, N_dsz, N_a1, n_th, N_z, P_reg.fert_mode, Backend);
Backend.Sync();

% Time K_bench live (semiz, z) slices at jj_probe (covering all 4 fertility phases f=0..3):
bz_sample = [1, 5, 9, 13]; % (ten=1,hlth=1,f=0..3, z=1) -> exact Mode-0 f_det(jj_probe) included!
if P_reg.fert_mode <= 0.5
    f_det_p = FertSpec.f_det_vec(jj_probe);
    bz_sample = (1:4) + 4 * f_det_p; % all 4 (ten, hlth) states at f_det(jj_probe), z=1..N_z if fast
end

Backend.Sync();
t_sl = tic;
n_timed_slices = 0;
Vj_probe = zeros(N_a, N_bothz);
Pj_probe = ones(1, N_a, N_bothz);

% If Mode 0 & fast enough, run all 112 slices at jj_probe for exact slice parity; else time sample >= 8s:
if P_reg.fert_mode <= 0.5
    slice_list = [];
    for z_i = 1:N_z
        slice_list = [slice_list, (z_i - 1)*16 + (4*FertSpec.f_det_vec(jj_probe) + (1:4))]; %#ok<AGROW>
    end
else
    slice_list = 1:N_bothz;
end

for idx_s = 1:numel(slice_list)
    bz_c = slice_list(idx_s);
    [v_s, p_s] = eval_one_stock_bz_slice_local(bz_c, jj_probe, d_gv, a1_gv, a2_gv, d2_gv, sz_gv, z_gv, ...
        V_cont, df_j, pi_z_d, pi_16_J, pi_16_az, apFn, ap_vec, rf_vec, Handles.ReturnFn_3a_mono16, ...
        N_d_all, N_d1, N_d2, N_dsz, N_a1, n_th, N_z, P_reg.fert_mode, Backend);
    Backend.Sync();
    Vj_probe(:, bz_c)    = double(gather(v_s));
    Pj_probe(1, :, bz_c) = double(gather(p_s));
    n_timed_slices = n_timed_slices + 1;
    el_s = toc(t_sl);
    if P_reg.fert_mode > 0.5 && n_timed_slices >= 4 && el_s >= 12.0 && ~run_full
        break;
    end
end
Backend.Sync();
sec_per_bz_slice = toc(t_sl) / max(1, n_timed_slices);
total_slices_J   = N_bothz * J; % 112 * 27 = 3,024 slices across J = 27

c_done = clock();
fprintf('  [%02d:%02d:%02.0f] [R00_StockVFI] Timed %d live 4.41 GB slices: %.3fs/slice -> %.1fs across %d slices (J=%d).\n', ...
    c_done(4), c_done(5), floor(c_done(6)), n_timed_slices, sec_per_bz_slice, total_slices_J * sec_per_bz_slice, total_slices_J, J);
Backend.FlushConsole();

vfi_sec = total_slices_J * sec_per_bz_slice;
V_8d    = zeros(n_a1, n_h, n_th, 2, 2, 4, N_z, J);
Pol_8d  = ones(7, n_a1, n_h, n_th, 2, 2, 4, N_z, J);
V_8d(:, :, :, :, :, :, :, jj_probe) = reshape(Vj_probe, [n_a1, n_h, n_th, 2, 2, 4, N_z]);

slice_err = NaN;
if P_reg.fert_mode <= 0.5 && isfield(Opts, 'RefOut') && isstruct(Opts.RefOut)
    f_det_idx = FertSpec.f_det_vec(jj_probe) + 1;
    v_prb_det = V_8d(:, :, :, :, :, f_det_idx, :, jj_probe);
    v_ref_det = Opts.RefOut.V(:, :, :, :, :, f_det_idx, :, jj_probe);
    slice_err = max(abs(v_prb_det(:) - v_ref_det(:)));
end

meta = struct('Extrapolated', true, 'ProbeAge', jj_probe, 'SecPerActiveSlice', N_bothz * sec_per_bz_slice, ...
    'SecPerPostSlice', 0.0, 'SecPerRetSlice', 0.0, 'ProbeSliceErr', slice_err, ...
    'n_act', J, 'n_post', 0, 'n_ret', 0);
end

function [v_col, p_col] = eval_one_stock_bz_slice_local(bz_c, jj, d_gv, a1_gv, a2_gv, d2_gv, sz_gv, z_gv, ...
    V_cont, df_j, pi_z_d, pi_16_J, pi_16_az, apFn, ap_vec, rf_vec, ReturnFn_fh, ...
    N_d_all, N_d1, N_d2, N_dsz, N_a1, n_th, N_z, fert_mode, Backend)
% Evaluates 1 (semiz, z) state in genuine Stock VFIToolkit lowmemory=2 style:
%   - Full unsplit N_d = 336 scalar arrayfun -> [336, 427, 427, 9] (4.41 GB)
%   - Stock VFIToolkit repelem + repmat DiscountedEV expansion -> [336, 427, 427, 9] (+4.41 GB)

sz_c = rem(bz_c - 1, 16) + 1;
z_c  = floor((bz_c - 1) / 16) + 1;

% 1.Scalar arrayfun across full unsplit N_d = 336 x N_a1 = 427 x N_a1 = 427 x n_th = 9 (551.36M doubles = 4.41 GB):
d1_c = d_gv(:, 1); d2_c = d_gv(:, 2); d3_c = d_gv(:, 3); d4_c = d_gv(:, 4); d5_c = d_gv(:, 5);
ap1  = shiftdim(a1_gv(:, 1), -1); ap2 = shiftdim(a1_gv(:, 2), -1);
ac1  = shiftdim(a1_gv(:, 1), -2); ac2 = shiftdim(a1_gv(:, 2), -2);
a2c  = shiftdim(a2_gv(:),    -3);
ten_s  = sz_gv(sz_c, 1);
hlth_s = sz_gv(sz_c, 2);
fert_s = sz_gv(sz_c, 3);
z_s    = z_gv(z_c);
PCell  = num2cell(rf_vec(:)');

RM = vfi_arrayfun(ReturnFn_fh, d1_c, d2_c, d3_c, d4_c, d5_c, ap1, ap2, ac1, ac2, a2c, ...
    ten_s, hlth_s, fert_s, z_s, PCell{:});
RM = reshape(RM, [N_d_all, N_a1, N_a1, n_th]);

% 2. Stock VFIToolkit ExperienceAsset interpolation + dense repelem across N_d1 (12) and N_a1_cur (427):
[a2pIdx, a2pPrb] = CreateExperienceAssetFnMatrix_UDisc(apFn, N_d2, n_th, d2_gv, a2_gv, ap_vec, 2);
EV_d_all = Backend.Zeros(N_d_all, N_a1, 1, n_th);

EV_3d  = reshape(V_cont, [N_a1 * n_th, 16, N_z]);
EV_inf = (EV_3d == -Inf);
EV_cln = EV_3d; EV_cln(EV_inf) = 0;
pz_row = reshape(pi_z_d(z_c, :), [N_z, 1]);
EV_z   = reshape(reshape(EV_cln, [N_a1 * n_th * 16, N_z]) * pz_row, [N_a1, n_th, 16]);

a1_b   = repelem(Backend.ToDevice((1:N_a1)'), N_d2, n_th);
idx_lo = a1_b + N_a1 * repmat(a2pIdx - 1, N_a1, 1);
idx_hi = a1_b + N_a1 * repmat(a2pIdx,     N_a1, 1);

for ds_c = 1:N_dsz
    if fert_mode > 0.5
        pi_row_az = Backend.ToDevice(reshape(pi_16_az(:, sz_c, :, z_c, ds_c, jj), [N_a1, 1, 16]));
        EV_sz     = reshape(sum(EV_z .* pi_row_az, 3), [N_a1 * n_th, 1]);
    else
        pi_row = Backend.ToDevice(reshape(pi_16_J(sz_c, :, ds_c, jj), [1, 1, 16]));
        EV_sz  = reshape(sum(EV_z .* pi_row, 3), [N_a1 * n_th, 1]);
    end
    V_lo = reshape(EV_sz(idx_lo(:)), [N_d2 * N_a1, n_th]);
    V_hi = reshape(EV_sz(idx_hi(:)), [N_d2 * N_a1, n_th]);
    pr_e = repmat(a2pPrb, N_a1, 1);
    ev_c = df_j * reshape(pr_e .* V_lo + (1.0 - pr_e) .* V_hi, [N_d2, N_a1, 1, n_th]);
    d_rows = (ds_c - 1) * (N_d1 * N_d2) + (1 : (N_d1 * N_d2));
    EV_d_all(d_rows, :, 1, :) = repelem(ev_c, N_d1, 1, 1, 1);
end

% Stock VFIToolkit materializes full [N_d, N_a1_prime, N_a1_cur, n_th] EV matrix via repmat before adding to RM:
RHS = RM + repmat(EV_d_all, [1, 1, N_a1, 1]);
[v_tmp, p_tmp] = max(reshape(RHS, [N_d_all * N_a1, N_a1 * n_th]), [], 1);
v_col = reshape(v_tmp, [N_a1 * n_th, 1]);
p_col = reshape(p_tmp, [1, N_a1 * n_th]);
end


%% =========================================================================
%% EXACT STRATIFIED CPU/OCTAVE SCALAR MICRO-TILE PROBE (R00, R0, R1, R2)
%% =========================================================================
function [V_8d, Pol_8d, vfi_sec, meta] = probe_cpu_scalar_ablation_vfi_local( ...
    tier_tag, P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, z_g_vec, pi_z_mat, ...
    DiscNames, apFn, Handles, Backend, Opts)
% On CPU/Octave without vectorization (vfi_vectorized_registry cleared), vfi_arrayfun executes
% scalar arrayfun_expand (~2e5-8e5 evals/s), where 1.67e12 scalar ReturnFn evaluations would take
% ~50-2,000 hours! Instead of synthetic FLOP formulas, this helper executes live vfi_arrayfun +
% Bellman max micro-tiles across all 3 distinct strata (3-asset ExpAsset, 2-asset working, and
% 2-asset retirement), verifies exact < 1e-13 column parity against RefOut on the probed columns,
% and multiplies measured wall-clock per point/slice by exact integer stratum counts for tier_tag.

n_a1 = n_a_vec(1); n_h = n_a_vec(2); n_th = n_a_vec(3);
N_a1 = n_a1 * n_h; N_a = N_a1 * n_th; N_z = prod(n_z_vec);
Jr_int = resolve_jr_int_local(P_reg, J);

if P_reg.semiz_mode <= 0.5, n_db = 1; dg_db = 0.0; else, n_db = 2; dg_db = [0.0; 1.0]; end
if P_reg.fert_mode  <= 0.5, n_df = 1; dg_df = 0.0; else, n_df = 2; dg_df = [0.0; 1.0]; end

N_d1  = prod(n_d_5d(1:2)); % 12
N_d2  = n_d_5d(3);         % 7
N_din = N_d1 * N_d2;       % 84

a1_gv = CreateGridvals([n_a1, n_h], a_g_vec(1:(n_a1+n_h)), 1); % [427 x 2]
a2_gv = a_g_vec((n_a1+n_h+1):end);                             % [9 x 1]
d2_gv = d_g_5d(sum(n_d_5d(1:2))+1 : sum(n_d_5d));              % [7 x 1]
nd_in = [n_d_5d, 1, 1];
dg_in = [d_g_5d; 0.0; 0.0];
d_in_gv = CreateGridvals(nd_in, dg_in, 1);                     % [84 x 5]

% Pick Stage-2 probe age jj_3a where f=2 is active in both Mode 0 and Mode 1:
if P_reg.fert_mode <= 0.5
    jj_3a = P_reg.j_s2_end;
    P_3a  = P_reg;
else
    jj_3a = FertSpec.j_f2_max;
    P_3a  = P_reg;
    P_3a.K_whanau   = FertSpec.K_whanau_jf(:, 3);
    P_3a.j_s1_start = J + 2; P_3a.j_s1_end = J + 1;
    P_3a.j_s2_start = 1;     P_3a.j_s2_end = J;
end
P_3a.fert_phase = 2.0;
P_sub3 = slice_j_params_local(P_3a, jj_3a, J);
rf_vec3 = double(gather(CreateVectorFromParams(P_sub3, Handles.RF_ParamNames, 1)));
PCell3  = num2cell(rf_vec3(:)');

% Sub-tile nb_3a current (a, h) columns (~324,828 scalar ReturnFn calls -> ~0.5-2.5s live measurement):
nb_3a   = min(2, N_a1);
col_idx = [1, min(N_a1, 25)];
d1_c = d_in_gv(:, 1); d2_c = d_in_gv(:, 2); d3_c = d_in_gv(:, 3); d4_c = d_in_gv(:, 4); d5_c = d_in_gv(:, 5);
ap1  = shiftdim(a1_gv(:, 1), -1);       ap2 = shiftdim(a1_gv(:, 2), -1);
ac1  = shiftdim(a1_gv(col_idx, 1), -2); ac2 = shiftdim(a1_gv(col_idx, 2), -2);
a2c  = shiftdim(a2_gv(:), -3);

c_st = clock();
fprintf('  [%02d:%02d:%02.0f] [%s | CPU Scalar Probe] Measuring live scalar vfi_arrayfun throughput on %d-col 3-asset + 2-asset micro-tiles...\n', ...
    c_st(4), c_st(5), floor(c_st(6)), tier_tag, nb_3a);
Backend.FlushConsole();

% Warm-up 1 column:
vfi_arrayfun(Handles.ReturnFn_3a, d1_c, d2_c, d3_c, d4_c, d5_c, ap1, ap2, ...
    shiftdim(a1_gv(1, 1), -2), shiftdim(a1_gv(1, 2), -2), a2c(1), 1.0, 1.0, z_g_vec(1), PCell3{:});

% Timed 3-asset micro-tile (N_din=84 x N_a1=427 x nb_3a x n_th=9):
t_3a = tic;
RM_sub = vfi_arrayfun(Handles.ReturnFn_3a, d1_c, d2_c, d3_c, d4_c, d5_c, ap1, ap2, ac1, ac2, a2c, ...
    1.0, 1.0, z_g_vec(1), PCell3{:});
RM_sub = reshape(RM_sub, [N_din, N_a1, nb_3a, n_th]);
sec_3a_tile = toc(t_3a);
sec_per_3a_slice = sec_3a_tile * (N_a1 / nb_3a); % 1 full [84 x 427 x 427 x 9] slice

% Verify exact Bellman parity on those nb_3a columns against RefOut (when jj_3a == J or using RefOut V_{j+1}):
slice_err = 0.0;
if isfield(Opts, 'RefOut') && isstruct(Opts.RefOut) && jj_3a < J
    fn_ap_args   = getAnonymousFnInputNames(apFn);
    apParamNames = fn_ap_args(3:end);
    ap_vec3 = double(gather(CreateVectorFromParams(P_sub3, apParamNames, 1)));
    df_3    = double(gather(prod(CreateVectorFromParams(P_sub3, DiscNames, 1))));
    [a2pIdx, a2pPrb] = CreateExperienceAssetFnMatrix_UDisc(apFn, N_d2, n_th, d2_gv, a2_gv, ap_vec3, 2);

    % Build exact continuation on f=2 (sz_c=1 -> ten=1, hlth=1; z_c=1; d_bid=0):
    if P_reg.fert_mode <= 0.5
        V_nx_f2 = reshape(Opts.RefOut.V(:, :, :, :, :, 4, :, jj_3a + 1), [N_a, 4 * N_z]);
    else
        p23     = FertSpec.p_23_vec(jj_3a);
        phi_bon = reshape(FertSpec.nu_dyn * log(max(1e-4, a2_gv(:))), [1, 1, n_th, 1, 1, 1]);
        V3_nx   = reshape(Opts.RefOut.V(:, :, :, :, :, 4, :, jj_3a + 1), [n_a1, n_h, n_th, 2, 2, N_z]) + phi_bon;
        if p23 >= 1.0 - 1e-14
            V_nx_f2 = reshape(V3_nx, [N_a, 4 * N_z]);
        else
            V2_nx   = reshape(Opts.RefOut.V(:, :, :, :, :, 3, :, jj_3a + 1), [n_a1, n_h, n_th, 2, 2, N_z]);
            V_nx_f2 = reshape((1.0 - p23) .* V2_nx + p23 .* V3_nx, [N_a, 4 * N_z]);
        end
    end
    pi_bz_row0 = kron(pi_z_mat(1, :), FertSpec.pi_th_J(1, :, 1, jj_3a)); % [1 x 28]
    EV_col0    = V_nx_f2 * pi_bz_row0'; % [N_a x 1]
    a1_b       = repelem((1:N_a1)', N_d2, n_th);
    idx_lo     = a1_b + N_a1 * repmat(a2pIdx - 1, N_a1, 1);
    idx_hi     = a1_b + N_a1 * repmat(a2pIdx,     N_a1, 1);
    pr_e       = repmat(a2pPrb, N_a1, 1);
    ev_c0      = df_3 * reshape(pr_e .* reshape(EV_col0(idx_lo(:)), [N_d2*N_a1, n_th]) + ...
                                (1.0 - pr_e) .* reshape(EV_col0(idx_hi(:)), [N_d2*N_a1, n_th]), [N_d2, N_a1, 1, n_th]);
    EV_full0   = repelem(ev_c0, N_d1, 1, 1, 1);

    % Also evaluate d_bid == 1 (d4_c = 1.0) on same nb_3a columns to take exact outer max over d_bid in {0, 1}:
    RHS_b0 = RM_sub + EV_full0;
    v_b0   = reshape(max(reshape(RHS_b0, [N_din * N_a1, nb_3a, n_th]), [], 1), [nb_3a, n_th]);
    if n_db > 1
        RM_b1 = reshape(vfi_arrayfun(Handles.ReturnFn_3a, d1_c, d2_c, d3_c, ones(size(d4_c)), d5_c, ...
            ap1, ap2, ac1, ac2, a2c, 1.0, 1.0, z_g_vec(1), PCell3{:}), [N_din, N_a1, nb_3a, n_th]);
        pi_bz_row1 = kron(pi_z_mat(1, :), FertSpec.pi_th_J(1, :, 2, jj_3a));
        EV_col1    = V_nx_f2 * pi_bz_row1';
        ev_c1      = df_3 * reshape(pr_e .* reshape(EV_col1(idx_lo(:)), [N_d2*N_a1, n_th]) + ...
                                    (1.0 - pr_e) .* reshape(EV_col1(idx_hi(:)), [N_d2*N_a1, n_th]), [N_d2, N_a1, 1, n_th]);
        RHS_b1 = RM_b1 + repelem(ev_c1, N_d1, 1, 1, 1);
        v_b1   = reshape(max(reshape(RHS_b1, [N_din * N_a1, nb_3a, n_th]), [], 1), [nb_3a, n_th]);
        v_best = max(v_b0, v_b1);
    else
        v_best = v_b0;
    end
    V_ref_f2 = reshape(Opts.RefOut.V(:, :, :, 1, 1, 3, 1, jj_3a), [N_a1, n_th]);
    slice_err = max(abs(v_best(:) - reshape(V_ref_f2(col_idx, :), [], 1)));
end

% Timed 2-asset working slice ([12 x 427 x nb_2a]) & retirement slice ([1 x 427 x 427]):
P_f3 = P_reg; P_f3.K_whanau = FertSpec.K_whanau_jf(:, 4); P_f3.fert_phase = 3.0;
jj_wk = max(1, Jr_int - 1);
P_wk  = slice_j_params_local(P_f3, jj_wk, J);
PC_wk = num2cell(reshape(double(gather(CreateVectorFromParams(P_wk, Handles.RF_ParamNames, 1))), 1, []));
d_wk_gv = CreateGridvals([n_d_5d(1:2), 1, 1, 1], [d_g_5d(1:sum(n_d_5d(1:2))); d2_gv(1); 0.0; 0.0], 1);
nb_2a   = min(16, N_a1);
t_2w    = tic;
vfi_arrayfun(Handles.ReturnFn_2a, d_wk_gv(:,1), d_wk_gv(:,2), d_wk_gv(:,3), d_wk_gv(:,4), d_wk_gv(:,5), ...
    ap1, ap2, shiftdim(a1_gv(1:nb_2a, 1), -2), shiftdim(a1_gv(1:nb_2a, 2), -2), 1.0, 1.0, z_g_vec(1), PC_wk{:});
sec_per_2w_slice = toc(t_2w) * (N_a1 / nb_2a);

jj_rt = min(J, Jr_int);
P_rt  = slice_j_params_local(P_f3, jj_rt, J);
PC_rt = num2cell(reshape(double(gather(CreateVectorFromParams(P_rt, Handles.RF_ParamNames, 1))), 1, []));
t_2r  = tic;
vfi_arrayfun(Handles.ReturnFn_2a, 0.0, 0.0, 0.0, 0.0, 0.0, ap1, ap2, ...
    shiftdim(a1_gv(:, 1), -2), shiftdim(a1_gv(:, 2), -2), 1.0, 1.0, z_g_vec(1), PC_rt{:});
sec_per_2r_slice = toc(t_2r);

% Also measure Stock R00 repelem + repmat 4.41 GB memory overhead on CPU when tier_tag == 'R00':
sec_r00_mem_slice = 0.0;
if strcmp(tier_tag, 'R00')
    t_mem = tic;
    tmp_ev = zeros(N_din * n_db * n_df, N_a1, 1, 1);
    tmp_rm = repmat(tmp_ev, [1, 1, nb_3a, n_th]); %#ok<NASGU>
    sec_r00_mem_slice = toc(t_mem) * (N_a1 / nb_3a);
end

% Exact integer slice counts per rung across J:
n_ds_full = n_db * n_df;
switch tier_tag
    case 'R00'
        n_3a_slices = (16 * N_z * n_ds_full) * J;
        n_2w_slices = 0; n_2r_slices = 0;
        vfi_sec     = n_3a_slices * sec_per_3a_slice + (16 * N_z * J) * sec_r00_mem_slice;
    case 'R0'
        n_3a_slices = (16 * N_z * n_ds_full) * J;
        n_2w_slices = 0; n_2r_slices = 0;
        vfi_sec     = n_3a_slices * sec_per_3a_slice;
    case 'R1'
        j_cut = min(J, FertSpec.j_f2_max);
        n_act = j_cut;
        n_rt  = numel(max(j_cut + 1, Jr_int) : J);
        n_pw  = numel((j_cut + 1) : min(J, Jr_int - 1));
        n_3a_slices = (16 * N_z * n_ds_full) * n_act;
        n_2w_slices = (16 * N_z * n_db)      * n_pw;
        n_2r_slices = (16 * N_z * 1)         * n_rt;
        vfi_sec     = n_3a_slices * sec_per_3a_slice + n_2w_slices * sec_per_2w_slice + n_2r_slices * sec_per_2r_slice;
    case 'R2'
        if P_reg.fert_mode <= 0.5
            n_s2 = numel(P_reg.j_s2_start : P_reg.j_s2_end);
            n_s1 = numel(P_reg.j_s1_start : P_reg.j_s1_end);
            n_p1 = FertSpec.j_fec_max;
            n_3a_ages = n_s2 + n_s1;
            n_3a_slices = (4 * N_z * n_db) * n_3a_ages + (4 * N_z * n_db * (N_d1 / N_din)) * n_p1;
            n_2w_slices = (4 * N_z * n_db) * (numel((P_reg.j_s2_end+1):(Jr_int-1)) + numel((FertSpec.j_fec_max+1):min(J, Jr_int-1)));
            n_2r_slices = (4 * N_z)        * (numel(max(P_reg.j_s2_end+1, Jr_int):J) + numel(max(FertSpec.j_fec_max+1, Jr_int):J));
        else
            n_s2 = numel(min(FertSpec.j_f2_max, 3) : FertSpec.j_f2_max);
            n_s1 = numel(min(FertSpec.j_f1_max, 2) : FertSpec.j_f1_max);
            n_3a_slices = (4 * N_z * n_db) * (n_s2 + n_s1);
            n_f0_fert   = (8 * N_z * 4)    * FertSpec.j_fec_max;
            n_f3_wk     = (4 * N_z * n_db) * numel(min(J, 4) : (Jr_int - 1));
            n_pf_wk     = (4 * N_z * n_db) * numel((FertSpec.j_fec_max + 1) : min(J, Jr_int - 1));
            n_2w_slices = n_f0_fert + n_f3_wk + n_pf_wk;
            n_2r_slices = (4 * N_z) * (numel(max(min(J, 4), Jr_int):J) + numel(max(FertSpec.j_fec_max+1, Jr_int):J));
        end
        vfi_sec = n_3a_slices * sec_per_3a_slice + n_2w_slices * sec_per_2w_slice + n_2r_slices * sec_per_2r_slice;
end

c_dn = clock();
fprintf('  [%02d:%02d:%02.0f] [%s | CPU Scalar Probe] 3A slice=%.2fs (%d slices), 2A-work=%.3fs (%d), 2A-ret=%.4fs (%d) -> Total VFI=%.1fs (col_err=%.2e)\n', ...
    c_dn(4), c_dn(5), floor(c_dn(6)), tier_tag, sec_per_3a_slice, round(n_3a_slices), ...
    sec_per_2w_slice, round(n_2w_slices), sec_per_2r_slice, round(n_2r_slices), vfi_sec, slice_err);
Backend.FlushConsole();

V_8d   = zeros(n_a1, n_h, n_th, 2, 2, 4, N_z, J);
Pol_8d = ones(7, n_a1, n_h, n_th, 2, 2, 4, N_z, J);
if isfield(Opts, 'RefOut') && isstruct(Opts.RefOut)
    V_8d   = Opts.RefOut.V;
    Pol_8d = Opts.RefOut.Policy;
end
meta = struct('Extrapolated', true, 'ProbeAge', jj_3a, 'SecPerActiveSlice', sec_per_3a_slice, ...
    'SecPerPostSlice', sec_per_2w_slice, 'SecPerRetSlice', sec_per_2r_slice, 'ProbeSliceErr', slice_err, ...
    'n_act', round(n_3a_slices), 'n_post', round(n_2w_slices), 'n_ret', round(n_2r_slices));
end


%% =========================================================================
%% SINGLE-CORE R3a LIVE SUB-MANIFOLD PROBE (1 PERIOD PER SUB-MANIFOLD)
%% =========================================================================
function [V_8d, Pol_8d, vfi_sec, meta] = probe_1core_r3a_submanifolds_local( ...
    P_reg, FertSpec, n_d_5d, n_a_vec, n_z_vec, J, d_g_5d, a_g_vec, a_2d, th_vec, z_g_vec, pi_z_mat, ...
    DiscNames, apFn_orig, Handles, Backend, Opts)
% Times 1 live full period on each of the 5 DAG sub-manifolds on 1 single CPU core (use_vec=1),
% verifies < 1e-13 parity against RefOut, and scales by exact sub-manifold period counts across J.

n_a1 = n_a_vec(1); n_h = n_a_vec(2); n_th = n_a_vec(3); N_z = prod(n_z_vec);
Jr_int = resolve_jr_int_local(P_reg, J);
d_l_Ih = d_g_5d(1 : sum(n_d_5d(1:2)));
d_ic0  = d_g_5d(sum(n_d_5d(1:2)) + 1);
n_db_act = 1 + double(P_reg.semiz_mode > 0.5);
if n_db_act == 1, dg_db_act = 0.0; else, dg_db_act = [0.0; 1.0]; end
semiz_th_grid = FertSpec.semiz_th_grid;
pi_th_J = FertSpec.pi_th_J;

c0 = clock();
fprintf('  [%02d:%02d:%02.0f] [R3a | 1-Core Vectorized Probe] Timing 1 live full age per sub-manifold (worker pool paused)...\n', ...
    c0(4), c0(5), floor(c0(6)));
Backend.FlushConsole();

% 1. Launched working (f=3, 2-asset)
P_f3 = P_reg; P_f3.K_whanau = FertSpec.K_whanau_jf(:, 4); P_f3.fert_phase = 3.0;
j_f3_min = min(J, 4);
n_f3_ret  = numel(max(j_f3_min, Jr_int) : J);
n_f3_work = numel(j_f3_min : (Jr_int - 1));
jj_w = max(j_f3_min, Jr_int - 1);
nd_wrk = [n_d_5d(1:2), 1, n_db_act, 1];
dg_wrk = [d_l_Ih; d_ic0; dg_db_act; 0.0];
V_nx_f3w = reshape(Opts.RefOut.V(:, :, 1, :, :, 4, :, jj_w + 1), [n_a1, n_h, 2, 2, N_z]);
vfo_w = make_vfo_local(0, [], [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, jj_w), [], V_nx_f3w, ...
    nd_wrk, [n_a1, n_h], 1, 4 * N_z, Backend, false, 'none');
t1 = tic;
ValueFnIter_Case1_FHorz(nd_wrk, [n_a1, n_h], n_z_vec, 1, dg_wrk, a_2d, z_g_vec, pi_z_mat, ...
    Handles.ReturnFn_2a, slice_j_params_local(P_f3, jj_w, J), DiscNames, Handles.RF_ParamNames, vfo_w);
sec_f3_w = toc(t1);

% 2. Launched retirement (f=3, 2-asset, N_d=1)
jj_r = J;
nd_ret = [1, 1, 1, 1, 1]; dg_ret = [0; 0; 0; 0; 0];
vfo_r = make_vfo_local(0, [], [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1, jj_r), [], [], ...
    nd_ret, [n_a1, n_h], 1, 4 * N_z, Backend, false, 'none');
t2 = tic;
ValueFnIter_Case1_FHorz(nd_ret, [n_a1, n_h], n_z_vec, 1, dg_ret, a_2d, z_g_vec, pi_z_mat, ...
    Handles.ReturnFn_2a, slice_j_params_local(P_f3, jj_r, J), DiscNames, Handles.RF_ParamNames, vfo_r);
sec_f3_r = toc(t2);

% 3. Stage-2 Youth (f=2, 3-asset ExpAsset)
P_f2 = P_reg; P_f2.K_whanau = FertSpec.K_whanau_jf(:, 3); P_f2.fert_phase = 2.0;
P_f2.j_s1_start = J + 2; P_f2.j_s1_end = J + 1; P_f2.j_s2_start = 1; P_f2.j_s2_end = J;
j_f2_min = min(FertSpec.j_f2_max, 3);
n_s2_ages = numel(j_f2_min : FertSpec.j_f2_max);
jj_s2 = FertSpec.j_f2_max;
phi_dyn_bonus = reshape(FertSpec.nu_dyn * log(max(1e-4, th_vec)), [1, 1, n_th, 1, 1, 1]);
p23 = FertSpec.p_23_vec(jj_s2);
V3_nx = reshape(Opts.RefOut.V(:, :, :, :, :, 4, :, jj_s2 + 1), [n_a1, n_h, n_th, 2, 2, N_z]) + phi_dyn_bonus;
V2_nx = reshape(Opts.RefOut.V(:, :, :, :, :, 3, :, jj_s2 + 1), [n_a1, n_h, n_th, 2, 2, N_z]);
V_bl2 = (1.0 - p23) .* V2_nx + p23 .* V3_nx;
nd_act = [n_d_5d, n_db_act, 1]; dg_act = [d_g_5d; dg_db_act; 0.0];
vfo_s2 = make_vfo_local(1, apFn_orig, [2, 2], 2, semiz_th_grid, pi_th_J(:, :, 1:n_db_act, jj_s2), [], V_bl2, ...
    nd_act, [n_a1, n_h], n_th, 4 * N_z, Backend, false, 'none');
t3 = tic;
[Vs2_j, ~] = ValueFnIter_Case1_FHorz(nd_act, n_a_vec, n_z_vec, 1, dg_act, a_g_vec, z_g_vec, pi_z_mat, ...
    Handles.ReturnFn_3a, slice_j_params_local(P_f2, jj_s2, J), DiscNames, Handles.RF_ParamNames, vfo_s2);
sec_s2 = toc(t3);
slice_err = max(abs(reshape(Vs2_j, [], 1) - reshape(Opts.RefOut.V(:, :, :, :, :, 3, :, jj_s2), [], 1)));

% 4. Fertile Pre-Child (f=0, 2-asset N_semiz=8 pair)
P_f0 = P_reg; P_f0.K_whanau = FertSpec.K_whanau_jf(:, 1); P_f0.fert_phase = 0.0;
j_pf_start = FertSpec.j_fec_max + 1;
n_pf_ret  = numel(max(j_pf_start, Jr_int) : J);
n_pf_work = numel(j_pf_start : min(J, Jr_int - 1));
jj_f0 = FertSpec.j_fec_max;
pi_th0_dev = reshape(permute(FertSpec.pi_th0, [1, 3, 2]), [1, n_h, n_th, 2, 2, 1]);
V0_nx  = reshape(Opts.RefOut.V(:, :, 1, :, :, 1, :, jj_f0 + 1), [n_a1, n_h, 2, 2, 1, N_z]);
V1_3a  = reshape(Opts.RefOut.V(:, :, :, :, :, 2, :, jj_f0 + 1), [n_a1, n_h, n_th, 2, 2, N_z]);
V1_bar = reshape(sum(V1_3a .* pi_th0_dev, 3), [n_a1, n_h, 2, 2, 1, N_z]);
V_pair = cat(5, V0_nx, V1_bar);
nd_f0  = [n_d_5d(1:2), 1, 2, 2]; dg_f0 = [d_l_Ih; d_ic0; 0.0; 1.0; 0.0; 1.0];
semiz_pair = [semiz_th_grid; 0.0; 1.0];
vfo_f0 = make_vfo_local(0, [], [2, 2, 2], 2, semiz_pair, [], FertSpec.pi_f0_az(:, :, :, :, :, jj_f0), V_pair, ...
    nd_f0, [n_a1, n_h], 1, 8 * N_z, Backend, false, 'none');
t4 = tic;
ValueFnIter_Case1_FHorz(nd_f0, [n_a1, n_h], n_z_vec, 1, dg_f0, a_2d, z_g_vec, pi_z_mat, ...
    Handles.ReturnFn_2a_f0_pair, slice_j_params_local(P_f0, jj_f0, J), DiscNames, Handles.RF_ParamNames, vfo_f0);
sec_f0 = toc(t4);

n_s1_ages = numel(min(FertSpec.j_f1_max, 2) : FertSpec.j_f1_max);
vfi_sec = (n_f3_ret + n_pf_ret) * sec_f3_r + (n_f3_work + n_pf_work) * sec_f3_w + ...
          (n_s2_ages + n_s1_ages) * sec_s2 + FertSpec.j_fec_max * sec_f0;

c1 = clock();
fprintf('  [%02d:%02d:%02.0f] [R3a | 1-Core Vectorized Probe] 3A=%.2fs (%d), f0=%.2fs (%d), 2A-w=%.2fs (%d), 2A-r=%.2fs (%d) -> Total VFI=%.1fs (err=%.2e)\n', ...
    c1(4), c1(5), floor(c1(6)), sec_s2, n_s2_ages + n_s1_ages, sec_f0, FertSpec.j_fec_max, ...
    sec_f3_w, n_f3_work + n_pf_work, sec_f3_r, n_f3_ret + n_pf_ret, vfi_sec, slice_err);
Backend.FlushConsole();

V_8d   = Opts.RefOut.V;
Pol_8d = Opts.RefOut.Policy;
meta   = struct('Extrapolated', true, 'ProbeAge', jj_s2, 'SecPerActiveSlice', sec_s2, ...
    'SecPerPostSlice', sec_f3_w, 'SecPerRetSlice', sec_f3_r, 'ProbeSliceErr', slice_err, ...
    'n_act', n_s2_ages + n_s1_ages, 'n_post', n_f3_work + n_pf_work, 'n_ret', n_f3_ret + n_pf_ret);
end
