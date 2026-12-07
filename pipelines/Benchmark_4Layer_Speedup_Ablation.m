function BenchSummary = Benchmark_4Layer_Speedup_Ablation(Opts)
%% BENCHMARK_4LAYER_SPEEDUP_ABLATION (TABLE 2D.5 MULTI-BACKEND ABLATION PIPELINE)
% File: pipelines/Benchmark_4Layer_Speedup_Ablation.m
% Benchmarks Stock VFIToolkit (R00) + UFHorz Unvectorized (R0) -> Production IGWelfare 8D DAG (R4)
% on canonical dt = 3 (J = 27), [61, 7, 9] grids with 5-iteration dynasty closure across:
%   - 'matlab_cuda' : NVIDIA CUDA GPU
%   - 'matlab_cpu'  : Headless / macOS MATLAB Host CPU (ForceCPU = true)
%   - 'octave_pool' : GNU Octave (1-core R00..R3a vs. RAMDisk persistent worker pool R3b/R4)
%
% Exports:
%   - output/Table_2D_5_Speedup_Ablation_<BackendMode>.csv
%   - output/Table_2D_5_Speedup_Ablation_<BackendMode>.md  (strict GFM $`...`$ & VERIFY_BAD compliant)

if nargin < 1 || isempty(Opts), Opts = struct(); end

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(repo_root);
setup_igw_paths(true);

prof_id   = get_opt_local(Opts, 'Profile_ID',     'NZ_GUiNZ2009');
dt_bench  = get_opt_local(Opts, 'dt',             3);
max_ig    = get_opt_local(Opts, 'MaxIGIter',      5);
force_cpu = logical(get_opt_local(Opts, 'ForceCPU', false));
run_full  = logical(get_opt_local(Opts, 'RunFullR0', false));
max_sec   = get_opt_local(Opts, 'MaxRungSeconds', 180.0);
n_suite   = get_opt_local(Opts, 'SuiteSolves',    66);
verbose   = get_opt_local(Opts, 'Verbose',        1);

Backend = Resolve_Compute_Backend(struct('EnsureWorkerPool', true, 'ForceCPU', force_cpu, ...
    'n_workers', get_opt_local(Opts, 'n_workers', [])));
b_mode  = Backend.Mode;

[P_base, G_base, reg_c, jDist5_base] = load_primate_case_local(prof_id, dt_bench);

fprintf('\n====================================================================================================================\n');
fprintf('  TABLE 2D.5 BENCHMARK: 4-LAYER 8D SPEEDUP ABLATION (%s | %s | dt=%d, J=%d | %s)\n', ...
    prof_id, reg_c, dt_bench, P_base.J, b_mode);
fprintf('  Device: %s (RAM/VRAM: %.1f GB | Workers: %d)\n', Backend.DeviceName, Backend.MemoryGB, Backend.n_workers);
fprintf('====================================================================================================================\n');
if verbose >= 1
    fprintf('  [Roadmap] Step 1/3: Warm-up + Production R4 Anchor (Mode 1 + Mode 0 + Monotonicity + MC Audit)\n');
    fprintf('            Step 2/3: Cumulative Ladder R00 -> R0 -> R1 -> R2 -> R3 -> R4 (cap=%.0fs/rung; 60s heartbeats)\n', max_sec);
    fprintf('            Step 3/3: Leave-One-Out Marginal Ablations & Exploratory R5 Sub-Manifold DC2A\n\n');
end
Backend.FlushConsole();

%% 1. WARM-UP + CANONICAL PRODUCTION ANCHOR R4 (MODE 1, 5-ITER DYNASTY + MONOTONICITY + MC AUDIT)
WarmOpts = struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', 1, 'ForceCPU', force_cpu, 'Verbose', 0);
Benchmark_HH_8D_Ablation_Runner(P_base, G_base, reg_c, jDist5_base, 'R4', WarmOpts);

R4Opts = struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', max_ig, 'ForceCPU', force_cpu, ...
    'AuditMonotonicity', true, 'MCSimN', [10000, 100000], 'Verbose', verbose, ...
    'n_workers', get_opt_local(Opts, 'n_workers', []));
Out_R4 = Benchmark_HH_8D_Ablation_Runner(P_base, G_base, reg_c, jDist5_base, 'R4', R4Opts);

% 1-IG Mode-1 R4 reference so extrapolated 1-IG Kolmogorov rungs (like R00) verify exact 1-pass operator parity:
Out_R4_IG1 = Benchmark_HH_8D_Ablation_Runner(P_base, G_base, reg_c, jDist5_base, 'R4', ...
    struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', 1, 'ForceCPU', force_cpu, 'Verbose', 0, ...
           'n_workers', get_opt_local(Opts, 'n_workers', [])));

% Mode-0 R4 anchor for R00/R0/R1 slice parity verification:
Out_R4_M0 = Benchmark_HH_8D_Ablation_Runner(P_base, G_base, reg_c, jDist5_base, 'R4', ...
    struct('SemizMode', 1, 'SemizFertMode', 0, 'MaxIGIter', 1, 'ForceCPU', force_cpu, 'Verbose', 0, ...
           'n_workers', get_opt_local(Opts, 'n_workers', [])));

%% 2. CUMULATIVE LADDER RUNGS (R00 -> R0 -> R1 -> R2 -> [R3a ->] R3 -> R4)
if strcmp(b_mode, 'octave_pool') && Backend.n_workers > 1
    Ladder = {'R00', 'R0', 'R1', 'R2', 'R3a', 'R3b', 'R4'};
else
    Ladder = {'R00', 'R0', 'R1', 'R2', 'R3', 'R4'};
end

n_rungs     = numel(Ladder);
LadderRows  = cell(n_rungs, 1);
CachedUnfac = [];
CachedUnfac_M0 = struct('PolicyRef', Out_R4_M0.Policy, 'StatDist', Out_R4_M0.StatDist, ...
    'FertLedger', Out_R4_M0.FertLedger, 'jDist', Out_R4_M0.jDist, 'ig_iters', 1, ...
    'dist_sec', Out_R4_M0.dist_sec, 'dist_extrap', false);

for k = 1:n_rungs
    rk = Ladder{k};
    if verbose >= 1
        fprintf('\n>>> [Ladder %d/%d: %s] %s\n', k, n_rungs, rk, describe_rung_local(rk, b_mode));
        Backend.FlushConsole();
    end
    if strcmp(rk, 'R4')
        Out_k = Out_R4;
    else
        RunOpts = struct( ...
            'SemizMode',            1, ...
            'SemizFertMode',        1, ...
            'MaxIGIter',            max_ig, ...
            'ForceCPU',             force_cpu, ...
            'RunFullR0',            run_full, ...
            'MaxRungSeconds',       max_sec, ...
            'RefOut',               Out_R4, ...
            'RefIGIter',            Out_R4.ig_iters, ...
            'CachedUnfactoredDist', CachedUnfac, ...
            'Verbose',              verbose, ...
            'n_workers',            get_opt_local(Opts, 'n_workers', []));
        Out_k = Benchmark_HH_8D_Ablation_Runner(P_base, G_base, reg_c, jDist5_base, rk, RunOpts);

        % Cache reachability-pruned unfactored Kolmogorov timing from R0 (never from unpruned R00):
        if isempty(CachedUnfac) && ~strcmp(rk, 'R00')
            Pol_used = Out_k.Policy;
            if Out_k.VFIMeta.Extrapolated, Pol_used = Out_R4.Policy; end
            CachedUnfac = struct('PolicyRef', Pol_used, 'StatDist', Out_k.StatDist, ...
                'FertLedger', Out_k.FertLedger, 'jDist', Out_k.jDist, 'ig_iters', Out_k.ig_iters, ...
                'dist_sec', Out_k.dist_sec, 'dist_extrap', Out_k.DistExtrapolated);
        end
    end

    % Compute parity metrics: direct Mode-1 tensor parity on R2..R4; Mode-0 slice parity on R00/R0/R1:
    if ismember(rk, {'R00', 'R0', 'R1'})
        if verbose >= 1
            fprintf('  [Mode-0 Slice Parity Gate | %s] Verifying live slice V_Rk(f_det) == V_R4...\n', rk);
            Backend.FlushConsole();
        end
        Out_m0 = Benchmark_HH_8D_Ablation_Runner(P_base, G_base, reg_c, jDist5_base, rk, ...
            struct('SemizMode', 1, 'SemizFertMode', 0, 'MaxIGIter', 1, 'ForceCPU', force_cpu, ...
                   'RunFullR0', false, 'MaxRungSeconds', min(max_sec, 45.0), 'RefOut', Out_R4_M0, ...
                   'CachedUnfactoredDist', CachedUnfac_M0, 'Verbose', 0, ...
                   'n_workers', get_opt_local(Opts, 'n_workers', [])));
        if Out_m0.VFIMeta.Extrapolated
            v_err = Out_m0.VFIMeta.ProbeSliceErr;
        else
            v_err = max_mode0_det_err_local(Out_m0.V, Out_R4_M0.V, Out_R4_M0.FertSpec.f_det_vec, P_base.J);
        end
        if Out_k.DistExtrapolated
            mu_err = max(abs(Out_k.StatDist(:) - Out_R4_IG1.StatDist(:)));
        else
            mu_err = max(abs(Out_k.StatDist(:) - Out_R4.StatDist(:)));
        end
    else
        if Out_k.VFIMeta.Extrapolated
            v_err = Out_k.VFIMeta.ProbeSliceErr;
        else
            v_err = max(abs(Out_k.V(:) - Out_R4.V(:)));
        end
        if Out_k.DistExtrapolated
            mu_err = max(abs(Out_k.StatDist(:) - Out_R4_IG1.StatDist(:)));
        else
            mu_err = max(abs(Out_k.StatDist(:) - Out_R4.StatDist(:)));
        end
    end

    LadderRows{k} = pack_row_local(rk, describe_rung_local(rk, b_mode), Out_k, v_err, mu_err, n_suite);
    r_print = LadderRows{k};
    fprintf('  [Summary %-4s] VFI: %8.2fs%s | Dist(%d-ig): %7.2fs%s | Total: %8.2fs | Suite(66): %6.2fh | max|V|: %.2e | max|mu|: %.2e\n', ...
        r_print.Rung, r_print.VFI_Sec, flag_star_local(r_print.VFI_Extrap), Out_k.ig_iters, ...
        r_print.Dist_Sec, flag_star_local(r_print.Dist_Extrap), r_print.Total_Sec, ...
        r_print.Suite66_Hours, r_print.MaxVErr, r_print.MaxMuErr);
    Backend.FlushConsole();
end

% Populate Marginal (R_{k-1}/R_k) and Cumulative (R00/R_k AND R0/R_k) speedups:
t00_tot = LadderRows{1}.Total_Sec;
t00_vfi = LadderRows{1}.VFI_Sec;
t0_tot  = LadderRows{2}.Total_Sec;
t0_vfi  = LadderRows{2}.VFI_Sec;
for k = 1:n_rungs
    if k == 1
        LadderRows{k}.Marginal_VFI_x   = 1.0;
        LadderRows{k}.Marginal_Total_x = 1.0;
    else
        LadderRows{k}.Marginal_VFI_x   = LadderRows{k - 1}.VFI_Sec   / max(1e-9, LadderRows{k}.VFI_Sec);
        LadderRows{k}.Marginal_Total_x = LadderRows{k - 1}.Total_Sec / max(1e-9, LadderRows{k}.Total_Sec);
    end
    LadderRows{k}.Cumulative_VFI_x     = t00_vfi / max(1e-9, LadderRows{k}.VFI_Sec);
    LadderRows{k}.Cumulative_Total_x   = t00_tot / max(1e-9, LadderRows{k}.Total_Sec);
    LadderRows{k}.VsR0_UFHorz_VFI_x    = t0_vfi  / max(1e-9, LadderRows{k}.VFI_Sec);
    LadderRows{k}.VsR0_UFHorz_Total_x  = t0_tot  / max(1e-9, LadderRows{k}.Total_Sec);
end

%% 3. LEAVE-ONE-OUT ("DROP-ONE" FROM R4) MARGINAL ABLATION & R5 DC2A DIAGNOSTIC
LOO_Specs = {'LOO_No2DDAG', 'LOO_NoVec', 'LOO_NoSparse', 'R5_RetireDC', 'R5_All2ADC'};
LOO_Rows  = cell(numel(LOO_Specs), 1);

fprintf('\n--- Leave-One-Out Marginal Penalty vs. R4 & Exploratory R5 Sub-Manifold DC2A ---\n');
Backend.FlushConsole();

for k = 1:numel(LOO_Specs)
    sp = LOO_Specs{k};
    if verbose >= 1
        fprintf('\n>>> [LOO/R5 %d/%d: %s] %s\n', k, numel(LOO_Specs), sp, describe_rung_local(sp, b_mode));
        Backend.FlushConsole();
    end
    Out_l = Benchmark_HH_8D_Ablation_Runner(P_base, G_base, reg_c, jDist5_base, sp, ...
        struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', max_ig, 'ForceCPU', force_cpu, ...
               'RunFullR0', run_full, 'MaxRungSeconds', max_sec, 'RefOut', Out_R4, 'RefIGIter', Out_R4.ig_iters, ...
               'CachedUnfactoredDist', CachedUnfac, 'Verbose', verbose, ...
               'n_workers', get_opt_local(Opts, 'n_workers', [])));
    if strcmp(sp, 'LOO_No2DDAG')
        v_e = NaN;
    else
        v_e = max(abs(Out_l.V(:) - Out_R4.V(:)));
    end
    if Out_l.DistExtrapolated
        mu_e = max(abs(Out_l.StatDist(:) - Out_R4_IG1.StatDist(:)));
    else
        mu_e = max(abs(Out_l.StatDist(:) - Out_R4.StatDist(:)));
    end
    row_l = pack_row_local(sp, describe_rung_local(sp, b_mode), Out_l, v_e, mu_e, n_suite);
    row_l.Marginal_VFI_x     = Out_l.vfi_sec   / max(1e-9, Out_R4.vfi_sec);
    row_l.Marginal_Total_x   = Out_l.total_sec / max(1e-9, Out_R4.total_sec);
    row_l.Cumulative_VFI_x   = t00_vfi / max(1e-9, Out_l.vfi_sec);
    row_l.Cumulative_Total_x = t00_tot / max(1e-9, Out_l.total_sec);
    row_l.VsR0_UFHorz_VFI_x  = t0_vfi  / max(1e-9, Out_l.vfi_sec);
    row_l.VsR0_UFHorz_Total_x = t0_tot / max(1e-9, Out_l.total_sec);
    LOO_Rows{k} = row_l;

    fprintf('  [Summary %-12s] VFI: %8.2fs (%6.2fx R4) | Dist: %7.2fs | Total: %8.2fs (%6.2fx R4) | max|V|: %.2e | max|mu|: %.2e\n', ...
        sp, row_l.VFI_Sec, row_l.Marginal_VFI_x, row_l.Dist_Sec, row_l.Total_Sec, row_l.Marginal_Total_x, v_e, mu_e);
    Backend.FlushConsole();
end

%% 4. EXPORT CSV & VERIFY_BAD-CLEAN GITHUB MARKDOWN TABLE
out_dir  = fullfile(repo_root, 'output');
if ~exist(out_dir, 'dir'), mkdir(out_dir); end
csv_path = fullfile(out_dir, sprintf('Table_2D_5_Speedup_Ablation_%s.csv', b_mode));
md_path  = fullfile(out_dir, sprintf('Table_2D_5_Speedup_Ablation_%s.md',  b_mode));

write_ablation_csv_local(csv_path, LadderRows, LOO_Rows, b_mode, prof_id);
write_ablation_markdown_local(md_path, LadderRows, LOO_Rows, Out_R4, Backend, prof_id, reg_c, dt_bench, n_suite);

fprintf('\n====================================================================================================================\n');
fprintf('  SPEEDUP vs. STOCK VFITOOLKIT (R00 -> R4, %s): %.1fx Total (%.1fx VFI | %.1fx Kolmogorov)\n', ...
    b_mode, LadderRows{end}.Cumulative_Total_x, LadderRows{end}.Cumulative_VFI_x, ...
    LadderRows{1}.Dist_Sec / max(1e-9, LadderRows{end}.Dist_Sec));
fprintf('  SPEEDUP vs. UFHORZ MONOLITHIC (R0  -> R4, %s): %.1fx Total (%.1fx VFI | %.1fx Kolmogorov)\n', ...
    b_mode, LadderRows{end}.VsR0_UFHorz_Total_x, LadderRows{end}.VsR0_UFHorz_VFI_x, ...
    LadderRows{2}.Dist_Sec / max(1e-9, LadderRows{end}.Dist_Sec));
fprintf('  EXPORTED CSV : %s\n', csv_path);
fprintf('  EXPORTED GFM : %s\n', md_path);
fprintf('====================================================================================================================\n');
Backend.FlushConsole();

BenchSummary = struct( ...
    'Backend',    Backend, ...
    'Profile_ID', prof_id, ...
    'Region',     reg_c, ...
    'LadderRows', {LadderRows}, ...
    'LOORows',    {LOO_Rows}, ...
    'R4Anchor',   Out_R4, ...
    'CSVPath',    csv_path, ...
    'MDPath',     md_path);
end

%% =========================================================================
%% LOCAL FORMATTING, PARITY, & EXPORT HELPERS
%% =========================================================================
function R = pack_row_local(rk, desc, Out, v_err, mu_err, n_suite)
R = struct( ...
    'Rung',                rk, ...
    'Description',         desc, ...
    'BackendMode',         Out.BackendMode, ...
    'n_workers',           Out.n_workers, ...
    'VFI_Sec',             Out.vfi_sec, ...
    'Dist_Sec',            Out.dist_sec, ...
    'Total_Sec',           Out.total_sec, ...
    'IG_Iters',            Out.ig_iters, ...
    'VFI_Extrap',          Out.VFIMeta.Extrapolated, ...
    'Dist_Extrap',         Out.DistExtrapolated, ...
    'Marginal_VFI_x',      1.0, ...
    'Marginal_Total_x',    1.0, ...
    'Cumulative_VFI_x',    1.0, ...
    'Cumulative_Total_x',  1.0, ...
    'VsR0_UFHorz_VFI_x',   1.0, ...
    'VsR0_UFHorz_Total_x', 1.0, ...
    'Suite66_Hours',       (n_suite * Out.total_sec) / 3600.0, ...
    'MaxVErr',             v_err, ...
    'MaxMuErr',            mu_err, ...
    'MassErr',             Out.FertLedger.MaxMassConservationErr);
end

function s = flag_star_local(tf)
if tf, s = '*'; else, s = ' '; end
end

function v_err = max_mode0_det_err_local(V_a, V_b, f_det, J)
v_err = 0.0;
for jj = 1:J
    sa = V_a(:, :, :, :, :, f_det(jj) + 1, :, jj);
    sb = V_b(:, :, :, :, :, f_det(jj) + 1, :, jj);
    v_err = max(v_err, max(abs(sa(:) - sb(:))));
end
end

function desc = describe_rung_local(rk, b_mode)
switch rk
    case 'R00'
        desc = 'Stock VFIToolkit (lowmemory=2): unsplit N_d=336 (4.41 GB/slice) + dense repelem EV + unpruned 430,416-state Kolmogorov';
    case 'R0'
        desc = '+ Step 0b (UFHorz foundation): outer-decision split (1.10 GB/slice) + implicit EV contraction + reachability-pruned Kolmogorov';
    case 'R1'
        desc = '+ Step 1: 1D calendar PhaseSplit (2-asset post-parenting & retirement pruning)';
    case 'R2'
        desc = '+ Step 2: 2D (j, f) sub-manifold DAG + pre-Markov cross-phase expectation linearity';
    case 'R3a'
        desc = '+ Step 3a: Factored implicit-broadcast ReturnFn (1-core CPU, worker pool paused)';
    case 'R3b'
        desc = '+ Step 3b: Persistent RAMDisk multi-worker pool + L2/L3 cache tiling';
    case 'R3'
        if strcmp(b_mode, 'matlab_cuda')
            desc = '+ Step 3: Factored implicit-broadcast ReturnFn in GDDR7 + adaptive lowmemory=1';
        else
            desc = '+ Step 3: Factored implicit-broadcast ReturnFn + adaptive memory hierarchy';
        end
    case 'R4'
        desc = '+ Step 4: Sparse Perron-Frobenius Tan push-forward + accumarray/BLAS (Production IGWelfare)';
    case 'LOO_No2DDAG'
        desc = 'Drop Step 2 from R4 (1D PhaseSplit + broadcast ReturnFn + sparse Kolmogorov)';
    case 'LOO_NoVec'
        desc = 'Drop Step 3 from R4 (2D DAG + sparse Kolmogorov, scalar arrayfun)';
    case 'LOO_NoSparse'
        desc = 'Drop Step 4 from R4 (2D DAG + broadcast ReturnFn, unfactored Kolmogorov)';
    case 'R5_RetireDC'
        desc = 'Exploratory Step 5a: R4 + Divide-and-Conquer (DC2A) on retirement sub-manifolds';
    case 'R5_All2ADC'
        desc = 'Exploratory Step 5b: R4 + Divide-and-Conquer (DC2A) across all 2-asset sub-manifolds';
    otherwise
        desc = rk;
end
end

function write_ablation_csv_local(csv_path, LadderRows, LOORows, b_mode, prof_id)
fid = fopen(csv_path, 'w');
assert(fid > 0, 'Failed to open %s for writing.', csv_path);
cleanup_f = onCleanup(@() fclose(fid));

fprintf(fid, 'Section,Backend,Profile_ID,Rung,n_workers,VFI_Sec,Dist_Sec,Total_Sec,IG_Iters,VFI_Extrapolated,Dist_Extrapolated,Marginal_VFI_x,Marginal_Total_x,VsR00_VFI_x,VsR00_Total_x,VsR0_UFHorz_VFI_x,VsR0_UFHorz_Total_x,Implied_66Solve_Hours,Max_V_Err,Max_Mu_Err,Mass_Conservation_Err,Description\n');
AllSets = {'CumulativeLadder', LadderRows; 'LeaveOneOut_and_R5', LOORows};
for s = 1:size(AllSets, 1)
    sec_lbl = AllSets{s, 1};
    rows    = AllSets{s, 2};
    for k = 1:numel(rows)
        r = rows{k};
        fprintf(fid, '%s,%s,%s,%s,%d,%.6f,%.6f,%.6f,%d,%d,%d,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.6e,%.6e,%.6e,"%s"\n', ...
            sec_lbl, b_mode, prof_id, r.Rung, r.n_workers, r.VFI_Sec, r.Dist_Sec, r.Total_Sec, ...
            r.IG_Iters, double(r.VFI_Extrap), double(r.Dist_Extrap), r.Marginal_VFI_x, r.Marginal_Total_x, ...
            r.Cumulative_VFI_x, r.Cumulative_Total_x, r.VsR0_UFHorz_VFI_x, r.VsR0_UFHorz_Total_x, ...
            r.Suite66_Hours, r.MaxVErr, r.MaxMuErr, r.MassErr, r.Description);
    end
end
end

function write_ablation_markdown_local(md_path, LadderRows, LOORows, Out_R4, Backend, prof_id, reg_c, dt_bench, n_suite)
fid = fopen(md_path, 'w');
assert(fid > 0, 'Failed to open %s for writing.', md_path);
cleanup_f = onCleanup(@() fclose(fid));

fprintf(fid, '### Table 2D.5: 4-Layer Computational Speedup Ablation (`%s` — `%s`, `%s`, `dt = %d`)\n\n', ...
    Backend.Mode, prof_id, reg_c, dt_bench);
fprintf(fid, 'Hardware backend: **%s** (`%s`, %.1f GB available memory, `%d` active worker(s)). All solves evaluate the 27-period ($`J = 27`$, ages 20--98) 8D state space $`\\lbrack a, h, \\theta_c, \\text{ten}, \\text{hlth}, f, z, j \\rbrack`$ (`[61, 7, 9, 2, 2, 4, 7, 27]`) with $`l_d = 5`$ simultaneous controls and $`%d`$-iteration intergenerational dynasty closure.\n\n', ...
    Backend.DeviceName, Backend.Mode, Backend.MemoryGB, Backend.n_workers, Out_R4.ig_iters);

fprintf(fid, '#### Panel A: Cumulative Optimization Ladder (`R00` Stock VFIToolkit to `R4` Production IGWelfare)\n\n');
fprintf(fid, '| Rung | Architectural Layer | VFI (s) | Kolmogorov %d-IG (s) | Total Solve (s) | Marginal Speedup | vs. `R00` (Stock) | vs. `R0` (`UFHorz`) | %d-Solve Suite (h) | $`\\max \\vert V - V_{\\text{R4}} \\vert`$ | $`\\max \\vert \\mu - \\mu_{\\text{R4}} \\vert`$ |\n', ...
    Out_R4.ig_iters, n_suite);
fprintf(fid, '| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |\n');

for k = 1:numel(LadderRows)
    r = LadderRows{k};
    v_str = sprintf('%.2f%s', r.VFI_Sec,  flag_dag_local(r.VFI_Extrap));
    d_str = sprintf('%.2f%s', r.Dist_Sec, flag_dag_local(r.Dist_Extrap));
    fprintf(fid, '| `%s` | %s | %s | %s | %.2f | %.2fx | **%.1fx** | %.1fx | %.2f h | `%.2e` | `%.2e` |\n', ...
        r.Rung, r.Description, v_str, d_str, r.Total_Sec, r.Marginal_Total_x, ...
        r.Cumulative_Total_x, r.VsR0_UFHorz_Total_x, r.Suite66_Hours, r.MaxVErr, r.MaxMuErr);
end

fprintf(fid, '\n*Note:* Entries marked with `†` denote exact stratified live-slice kernel timings scaled by integer lifecycle multiplicity across $`j = 1 \\dots 27`$ when single-rung wall-clock exceeds the safety cap; `R00`, `R0`, and `R1` report Mode-0 deterministic slice parity against `R4`.\n\n');

fprintf(fid, '#### Panel B: Leave-One-Out ("Drop-One" from `R4`) Slowdown & Exploratory `R5` Divide-and-Conquer\n\n');
fprintf(fid, '| Variant | Specification | VFI (s) | Kolmogorov (s) | Total (s) | Slowdown vs. `R4` | $`\\max \\vert V - V_{\\text{R4}} \\vert`$ | $`\\max \\vert \\mu - \\mu_{\\text{R4}} \\vert`$ |\n');
fprintf(fid, '| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: |\n');
for k = 1:numel(LOORows)
    r = LOORows{k};
    if isnan(r.MaxVErr), ve_s = 'n/a (Mode-1 1D)'; else, ve_s = sprintf('`%.2e`', r.MaxVErr); end
    fprintf(fid, '| `%s` | %s | %.2f%s | %.2f%s | %.2f | %.2fx | %s | `%.2e` |\n', ...
        r.Rung, r.Description, r.VFI_Sec, flag_dag_local(r.VFI_Extrap), r.Dist_Sec, ...
        flag_dag_local(r.Dist_Extrap), r.Total_Sec, r.Marginal_Total_x, ve_s, r.MaxMuErr);
end

if isfield(Out_R4, 'MonoReport') && isfield(Out_R4.MonoReport, 'Rows')
    fprintf(fid, '\n#### Panel C: Sub-Manifold Policy Monotonicity Audit ($`a^{\\prime}(a_1)`$ Along `[1..61]`)\n\n');
    fprintf(fid, '| Sub-Manifold | Tenure | Age Range ($`j`$) | Violating Edges | Violation Share | Max Grid Drop | Strictly Monotone |\n');
    fprintf(fid, '| :--- | :--- | :---: | :---: | :---: | :---: | :---: |\n');
    mrows = Out_R4.MonoReport.Rows;
    for k = 1:numel(mrows)
        mr = mrows{k};
        if mr.StrictlyMonotone, sm_s = 'Yes'; else, sm_s = 'No'; end
        fprintf(fid, '| `%s` | %s | `%d..%d` | %d / %d | %.2f%% | %d pts | %s |\n', ...
            mr.SubManifold, mr.Tenure, mr.j_min, mr.j_max, mr.Violations, mr.TotalTransitions, ...
            100 * mr.ViolationShare, mr.MaxDropGridPts, sm_s);
    end
end

if isfield(Out_R4, 'MCSummary') && isfield(Out_R4.MCSummary, 'Runs')
    fprintf(fid, '\n#### Panel D: Zero-Variance Perron--Frobenius (`R4`) vs. Monte Carlo Cohort Panel Simulation\n\n');
    fprintf(fid, '| Method | Panel Size $`N_{\\text{sim}}`$ | Runtime (s) | $`L_1`$ Distribution Error | $`L_{\\infty}`$ Cell Error | Unplanned Birth Share Error |\n');
    fprintf(fid, '| :--- | :---: | :---: | :---: | :---: | :---: |\n');
    fprintf(fid, '| Exact Sparse DAG (`R4`, 1-pass) | Exact ($`\\infty`$) | %.2f | `0.00e+00` (mass `%.1e`) | `0.00e+00` | `0.00e+00` |\n', ...
        Out_R4.dist_sec / max(1, Out_R4.ig_iters), Out_R4.FertLedger.MaxMassConservationErr);
    mc_runs = Out_R4.MCSummary.Runs;
    for k = 1:numel(mc_runs)
        mc = mc_runs{k};
        fprintf(fid, '| Monte Carlo Panel | `%d` | %.2f | `%.4e` | `%.4e` | `%.4e` |\n', ...
            mc.N_sim, mc.mc_sec, mc.L1_DistErr, mc.LInf_DistErr, mc.OmegaUnplanErr);
    end
end
end

function s = flag_dag_local(tf)
if tf, s = '†'; else, s = ''; end
end

function [Params_out, Grids5D, reg, jDist_init] = load_primate_case_local(Profile_ID, dt_run)
Params = struct('dt', dt_run, 'Profile_ID', Profile_ID);
Skip_Baseline_Solve = true;
Solve_IGW_Baseline_SteadyState;

reg     = Regions{end};
hh_type = ['HH_', reg];

Params_out = Params;
Params_out.G_ece = Params_out.G_ece_stage1;
reg_idx = find(strcmp(fieldnames(Params.Q_reg), hh_type), 1);
Params_out.PTypeWeights = 1.0;
Params_out.u_target_4x5 = [0.0, Params.u_target_4x5(reg_idx, end)];

Grids5D = struct( ...
    'n_d',                      n_d, ...
    'n_a',                      n_a, ...
    'n_z',                      n_z, ...
    'N_j',                      N_j, ...
    'Names_i',                  {Names_i}, ...
    'd_grid',                   d_grid, ...
    'a_grid',                   a_grid, ...
    'z_grid',                   z_grid, ...
    'pi_z',                     pi_z, ...
    'ReturnFn',                 ReturnFn, ...
    'DiscountFactorParamNames', {DiscountFactorParamNames}, ...
    'vfoptions',                vfoptions, ...
    'simoptions',               simoptions);

jDist_init = jequaloneDist.(hh_type);
end

function val = get_opt_local(S, fname, default_val)
if isstruct(S) && isfield(S, fname) && ~isempty(S.(fname))
    val = S.(fname);
else
    val = default_val;
end
end
