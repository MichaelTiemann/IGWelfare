function test_wave4_platform_contracts()
%% TEST_WAVE4_PLATFORM_CONTRACTS
% Enforces platform rationalization & single-source abstraction contracts:
% 1. Static zero-scatter audit: forbids raw OCTAVE_VERSION, gpuDeviceCount, gpuArray(,
%    vfi_restore_tables(, fflush(, and .BoxFace outside setup_igw_paths.m and src/utils/.
% 2. Resolve_Compute_Backend contract (native vs ForceCPU, ToDevice, Zeros, Ones, FlushConsole).
% 3. IGW_MD5_Hex RFC 1321 test vectors & struct determinism.
% 4. IGW_Restore_Tables multi-output passthrough.
% 5. IGW_UI_Style & unified vfi_active_ax dual-axis (yyaxis) peer resolution.
% 6. run_all_tests tier partition contract ('full', 'pr', 'docs') & zero stale names.
% 7. Test suite scratch-isolation & tests/output/ golden-master protection contract.

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(repo_root);
setup_igw_paths(true);

%% 1. STATIC ZERO-SCATTER AUDIT ACROSS APPLICATION, MODEL, SOLVER, CONFIG, PLOT, & TEST LAYERS
checked_dirs = { ...
    fullfile(repo_root, 'pipelines'), ...
    fullfile(repo_root, 'plots'), ...
    fullfile(repo_root, 'src', 'config'), ...
    fullfile(repo_root, 'src', 'data'), ...
    fullfile(repo_root, 'src', 'models'), ...
    fullfile(repo_root, 'src', 'ledgers'), ...
    fullfile(repo_root, 'src', 'solvers'), ...
    fullfile(repo_root, 'src', 'calibration'), ...
    fullfile(repo_root, 'tests')};

% Build token strings dynamically so this test file itself doesn't self-trigger on literal strings!
forbidden_tokens = { ...
    ['OCTAVE_', 'VERSION'], ...
    ['gpuDevice', 'Count'], ...
    ['gpu', 'Array('], ...
    ['vfi_restore_', 'tables('], ...
    ['ff', 'lush('], ...
    ['.Box', 'Face']};

for d_i = 1:numel(checked_dirs)
    mfiles = dir(fullfile(checked_dirs{d_i}, '*.m'));
    for f_i = 1:numel(mfiles)
        fpath = fullfile(checked_dirs{d_i}, mfiles(f_i).name);
        lines = strsplit(fileread(fpath), char(10));
        for ln_i = 1:numel(lines)
            s = strtrim(lines{ln_i});
            if isempty(s) || s(1) == '%', continue; end
            pct = strfind(s, '%');
            if ~isempty(pct), s = s(1:pct(1)-1); end
            for t_i = 1:numel(forbidden_tokens)
                tok = forbidden_tokens{t_i};
                check(isempty(strfind(s, tok)), ...
                    sprintf('%s:%d violates Wave 4 platform boundary with raw token "%s"', ...
                    mfiles(f_i).name, ln_i, tok));
            end
        end
    end
end

%% 2. RESOLVE_COMPUTE_BACKEND CONTRACT
B_nat = Resolve_Compute_Backend();
check(ismember(B_nat.Mode, {'matlab_cuda', 'matlab_cpu', 'octave_pool'}), ...
    sprintf('Unexpected Backend.Mode: %s', B_nat.Mode));
B_cpu = Resolve_Compute_Backend(struct('ForceCPU', true));
check(~B_cpu.UseGPU, 'ForceCPU failed to disable UseGPU');
Z_mat = B_cpu.Zeros(2, 3);
O_mat = B_cpu.Ones(2, 3);
check(isequal(size(Z_mat), [2, 3]) && all(Z_mat(:) == 0), 'Backend.Zeros failed');
check(isequal(size(O_mat), [2, 3]) && all(O_mat(:) == 1), 'Backend.Ones failed');
check(isequal(B_cpu.ToDevice([1, 2]), [1, 2]), 'CPU Backend.ToDevice failed identity check');
check(isfinite(B_cpu.MemoryGB) && B_cpu.MemoryGB > 0, 'CPU Backend.MemoryGB failed finite RAM probe');
check(isfinite(B_nat.AvailableMemoryGB()) && B_nat.AvailableMemoryGB() > 0, 'AvailableMemoryGB failed live probe');
check(B_nat.SelectLowMemory5D([3, 2, 3], [15, 4, 4], 7, true) == 0, 'Compact 5D grid must select lowmemory=0');
if exist('vfi_arrayfun_broadcast', 'file') == 2 && (~B_nat.UseGPU || B_nat.AvailableMemoryGB() >= 14.0)
    check(B_nat.SelectLowMemory5D([4, 3, 7], [61, 7, 9], 14, true) == 0, 'Adaptive z-chunked UFHorz must route canonical 5D grid through lowmemory=0');
    if B_nat.UseGPU
        check(B_nat.SelectLowMemory5D([12, 6, 9], [121, 9, 11], 14, true) == 1, 'Oversized single-z 5D slice exceeding VRAM must select lowmemory=1');
    end
else
    check(B_nat.SelectLowMemory5D([4, 3, 7], [61, 7, 9], 14, true) == 1, 'Canonical 2x-Kronecker 5D grid must select lowmemory=1');
end
B_cpu.Sync();
B_cpu.FlushConsole();

%% 3. IGW_MD5_HEX RFC 1321 VECTORS & STRUCT DETERMINISM
check(strcmp(IGW_MD5_Hex(''),    'd41d8cd98f00b204e9800998ecf8427e'), 'MD5("") RFC 1321 mismatch');
check(strcmp(IGW_MD5_Hex('abc'), '900150983cd24fb0d6963f7d28e17f72'), 'MD5("abc") RFC 1321 mismatch');
s_a = struct('alpha', 1.25, 'beta', [1, 2, 3]);
check(strcmp(IGW_MD5_Hex(s_a), IGW_MD5_Hex(s_a)) && numel(IGW_MD5_Hex(s_a)) == 32, ...
    'IGW_MD5_Hex struct determinism check failed');

%% 4. IGW_RESTORE_TABLES MULTI-ARG CONTRACT
[r1, r2] = IGW_Restore_Tables([10, 20], struct('k', 5));
check(isequal(r1, [10, 20]) && isstruct(r2) && r2.k == 5, 'IGW_Restore_Tables corrupted passthrough inputs');

%% 5. IGW_UI_STYLE & UNIFIED VFI_ACTIVE_AX DUAL-AXIS CONTRACT
vis_str = IGW_UI_Style('headless_vis');
check(ismember(vis_str, {'on', 'off'}), 'IGW_UI_Style headless_vis returned invalid visibility');
[x_all, x_sub] = IGW_UI_Style('bar_x', {'A', 'B', 'C'});
check(numel(x_all) == 3 && numel(x_sub) == 2, 'IGW_UI_Style bar_x returned wrong lengths');

fig = figure('Visible', 'off');
cleanupObj = onCleanup(@() close_fig_safe(fig));
ax = axes('Parent', fig);
plot(ax, [1, 2, 3], [2, 4, 6], 'DisplayName', 'TestSeries');
IGW_UI_Style('bar_xticks', ax, {'A', 'B', 'C'});
lgd = legend(ax, 'show');
IGW_UI_Style('legend_alpha', lgd, 0.90);

yyaxis(ax, 'left');
set(vfi_active_ax(ax), 'YColor', [0.75, 0.10, 0.10]);
c_left = get(vfi_active_ax(ax), 'YColor');
yyaxis(ax, 'right');
set(vfi_active_ax(ax), 'YColor', [0.10, 0.50, 0.20]);
c_right = get(vfi_active_ax(ax), 'YColor');
yyaxis(ax, 'left');
c_left_after = get(vfi_active_ax(ax), 'YColor');
check(max(abs(c_left - c_left_after)) < 1e-6 && max(abs(c_left - c_right)) > 0.2, ...
    'vfi_active_ax overwrote left YColor when styling right yyaxis');

%% 6. RUN_ALL_TESTS TIER PARTITION CONTRACT ('full' / 'pr' / 'docs')
tests_dir = fullfile(repo_root, 'tests');
addpath(tests_dir);
[~, names_full] = run_all_tests('list', 'full');
[~, names_pr]   = run_all_tests('list', 'pr');
[~, names_docs] = run_all_tests('list', 'docs');
check(numel(names_full) >= 87, 'Expected full tier to discover all >= 87 tests');
check(numel(names_docs) == 2 && all(ismember(names_docs, names_pr)), ...
    'docs tier must be a 2-test subset of pr tier');
rat_src    = fileread(fullfile(tests_dir, 'run_all_tests.m'));
m_soak     = regexp(rat_src, 'fullOnlySoakNames\s*=\s*\{([^}]*)\}', 'tokens', 'once');
check(~isempty(m_soak), 'Could not parse fullOnlySoakNames from tests/run_all_tests.m');
soak_tok   = regexp(m_soak{1}, '''(test_[A-Za-z0-9_]+)''', 'tokens');
soak_names = cellfun(@(c) c{1}, soak_tok, 'UniformOutput', false);
check(~isempty(soak_names) && all(ismember(soak_names, names_full)), ...
    'fullOnlySoakNames in run_all_tests.m must all be valid discovered tests');
check(numel(names_pr) == numel(names_full) - numel(soak_names) && ...
      all(ismember(names_pr, names_full)) && isempty(intersect(names_pr, soak_names)), ...
    'pr tier must exclude exactly the canonical fullOnlySoakNames soak tests');
check(ismember('test_iso_paper_graphics', names_pr) && ismember('test_endogenous_spatial_ge', names_pr), ...
    'pr tier must retain core GE and ISO 300-DPI graphics contract tests');

%% 7. TEST SCRATCH ISOLATION & GOLDEN-MASTER PROTECTION CONTRACT
% Build audit tokens dynamically so this contract file never self-triggers:
tok_tests  = ['tes', 'ts'];
tok_out    = ['out', 'put'];
pat_rmdel  = ['\<(rm', 'dir|del', 'ete)\>\s*\('];
pat_wcsv   = ['Write_', 'CSV[A-Za-z0-9_]*''\s*,\s*true'];
pat_plot   = ['\<Pl', 'ot_[A-Za-z0-9_]+\s*(\(|;)'];
pat_conly  = ['''Compute', 'Only''\s*,\s*true'];
tok_tmp    = ['temp', 'name'];
tok_eroot  = ['IGWELFARE_', 'OUTPUT_ROOT'];
tok_odir   = ['IGW_', 'OUTPUT_DIR'];
tok_rmdir  = ['rm', 'dir'];
tok_oncln  = ['on', 'Cleanup'];
t_listing  = dir(fullfile(tests_dir, 'test_*.m'));
for k_t = 1:numel(t_listing)
    t_name = t_listing(k_t).name;
    t_raw  = fileread(fullfile(tests_dir, t_name));
    t_lns  = strsplit(t_raw, char(10));
    first_code = '';
    clean_lns  = cell(size(t_lns));
    for i_l = 1:numel(t_lns)
        sc = strip_line_comment(t_lns{i_l});
        clean_lns{i_l} = sc;
        if isempty(first_code) && ~isempty(strtrim(sc))
            first_code = strtrim(sc);
        end
        if ~isempty(strfind(sc, tok_tests)) && ~isempty(strfind(sc, tok_out))
            check(isempty(regexp(sc, pat_rmdel, 'once')), ...
                sprintf('%s:%d calls destructive file removal on golden-master fixtures', t_name, i_l));
        end
    end
    check(strncmp(first_code, 'function ', 9), ...
        sprintf('%s must declare a top-level function header for workspace & cleanup isolation', t_name));
    t_code = strjoin(clean_lns, char(10));
    writes_csv = ~isempty(regexp(t_code, pat_wcsv, 'once'));
    calls_plot = ~isempty(regexp(t_code, pat_plot, 'once')) && ...
                 isempty(regexp(t_code, pat_conly, 'once'));
    if writes_csv || calls_plot
        has_sandbox = ~isempty(strfind(t_code, tok_tmp)) || ...
                      ~isempty(strfind(t_code, tok_eroot)) || ...
                      ~isempty(strfind(t_code, tok_odir));
        has_teardown = ~isempty(strfind(t_code, tok_rmdir)) || ~isempty(strfind(t_code, tok_oncln));
        check(has_sandbox && has_teardown, ...
            sprintf('%s exports CSV/Plot artifacts without isolated scratch sandbox + teardown', t_name));
    end
end

end

function close_fig_safe(fig)
if ishandle(fig)
    close(fig);
end
end

function out = strip_line_comment(ln)
in_str = false;
out = ln;
for idx = 1:numel(ln)
    ch = ln(idx);
    if ch == ''''
        in_str = ~in_str;
    elseif ch == '%' && ~in_str
        out = ln(1:idx-1);
        return;
    end
end
end

function check(cond, msg)
if ~cond
    error('IGW:TestFailure', 'test_wave4_platform_contracts: %s', msg);
end
end
