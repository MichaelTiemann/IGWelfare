function [nFailed, selectedNames] = run_all_tests(forceExit, tierArg)
%RUN_ALL_TESTS Discover and run tests/test_*.m across MATLAB CUDA, MATLAB CPU, and GNU Octave.
% run_all_tests                -> runs 'full' (or getenv('IGW_TEST_TIER') if set)
% run_all_tests('pr')            -> runs fast PR gate tier interactively
% run_all_tests('docs')          -> runs Markdown/monograph parity tier interactively
% run_all_tests('exit')          -> runs getenv('IGW_TEST_TIER') (default 'full') and exits
% run_all_tests('exit', 'pr')    -> runs 'pr' tier and exits with status 0/1
% [~, names] = run_all_tests('list', 'pr') -> returns resolved tier test list without executing
if nargin < 1, forceExit = ''; end
if nargin < 2, tierArg = ''; end

% Allow single-argument tier shorthand: run_all_tests('pr') / run_all_tests('docs') / run_all_tests('full')
if isempty(tierArg) && ismember(lower(strtrim(char(forceExit))), {'full', 'pr', 'docs'})
    tierArg   = forceExit;
    forceExit = '';
end

tier = lower(strtrim(char(tierArg)));
if isempty(tier)
    tier = lower(strtrim(getenv('IGW_TEST_TIER')));
end
if isempty(tier)
    tier = 'full';
end

suiteTic = tic();
here     = fileparts(mfilename('fullpath'));
repoRoot = fileparts(here);
addpath(here);
addpath(repoRoot);

listing  = dir(fullfile(here, 'test_*.m'));
allNames = sort(cellfun(@(nm) nm(1:end-2), {listing.name}, 'UniformOutput', false));
names    = resolve_test_tier(allNames, tier);

if strcmpi(strtrim(char(forceExit)), 'list')
    nFailed       = 0;
    selectedNames = names;
    return;
end

% Single-source environment, toolkit, and backend initialization:
setup_igw_paths(true);
Backend = Resolve_Compute_Backend();

if Backend.IsOctave
    if is_noninteractive()
        debug_on_error(0);
        debug_on_interrupt(0);
    end
    env_w = str2double(strtrim(getenv('IGW_OCTAVE_WORKERS')));
    if ~isnan(env_w) && env_w >= 1
        n_w = round(env_w);
    else
        n_w = min(8, max(2, nproc('current') - 2));
    end
    Backend = Resolve_Compute_Backend(struct('EnsureWorkerPool', true, 'n_workers', n_w));
end

testMode = strtrim(getenv('IGWELFARE_TEST_MODE'));
if ~isempty(testMode)
    verify_platform_mode(testMode, Backend, tier, numel(names), numel(allNames));
else
    fprintf('=== IGWelfare Test Runner [tier=%s (%d/%d) | backend=%s | gpu=%d] ===\n', ...
        tier, numel(names), numel(allNames), Backend.Mode, Backend.UseGPU);
    Backend.FlushConsole();
end

slowWarnSec = str2double(getenv('IGWELFARE_SLOW_WARN_S'));
if isnan(slowWarnSec) || slowWarnSec <= 0
    slowWarnSec = 5.0;
end

outTreeDir     = fullfile(repoRoot, 'output');
goldTreeDir    = fullfile(here, 'output');
snapBeforeTest = [snapshot_tree_state(outTreeDir, 'output'); snapshot_tree_state(goldTreeDir, 'tests/output')];

nPass = 0; nFail = 0; nSkip = 0;
for k = 1:numel(names)
    tTest = tic();
    try
        feval(names{k});
        snapAfterTest = [snapshot_tree_state(outTreeDir, 'output'); snapshot_tree_state(goldTreeDir, 'tests/output')];
        leakedPaths = diff_tree_snapshots(snapBeforeTest, snapAfterTest);
        snapBeforeTest = snapAfterTest;
        if ~isempty(leakedPaths)
            error('IGWelfare:OutputLeak', 'Unisolated write/delete in canonical output tree: %s', ...
                strjoin(leakedPaths(1:min(5, numel(leakedPaths))), ', '));
        end
        dtSec = toc(tTest);
        slowTag = '';
        if dtSec >= slowWarnSec
            slowTag = sprintf('  [SLOW >= %.1fs]', slowWarnSec);
        end
        fprintf('PASS [%6.2fs] %s%s\n', dtSec, names{k}, slowTag);
        Backend.FlushConsole();
        nPass = nPass + 1;
    catch err
        snapBeforeTest = [snapshot_tree_state(outTreeDir, 'output'); snapshot_tree_state(goldTreeDir, 'tests/output')];
        dtSec = toc(tTest);
        if strcmp(err.identifier, 'tests:skip')
            fprintf('SKIP [%6.2fs] %s: %s\n', dtSec, names{k}, strtrim(err.message));
            nSkip = nSkip + 1;
        else
            msg = strrep(strtrim(err.message), char(10), [char(10) '     ']);
            fprintf('FAIL [%6.2fs] %s: %s\n', dtSec, names{k}, msg);
            nFail = nFail + 1;
        end
        Backend.FlushConsole();
    end
end

totalSec = toc(suiteTic);
if nSkip > 0
    fprintf('[tier=%s] %d passed, %d failed (%d skipped) in %.2fs\n', tier, nPass, nFail, nSkip, totalSec);
else
    fprintf('[tier=%s] %d passed, %d failed in %.2fs\n', tier, nPass, nFail, totalSec);
end
if nargout > 0, nFailed = nFail; end
if nargout > 1, selectedNames = names; end

if Backend.IsOctave && (strcmp(forceExit, 'exit') || is_noninteractive())
    Resolve_Compute_Backend(struct('StopWorkerPool', true));
    Backend.FlushConsole();
end

if nFail > 0 && (strcmp(forceExit, 'exit') || is_noninteractive())
    exit(1);
elseif strcmp(forceExit, 'exit')
    exit(0);
end
end

function names = resolve_test_tier(allNames, tier)
docsTierNames = { ...
    'test_ns5_monograph_parity', ...
    'test_sdg_doc2c_parity'};

% Heavy multi-solve / multi-export soak tests deferred from cloud PR VMs to local pre-PR,
% push-to-main, workflow_dispatch, and self-hosted CUDA runs:
fullOnlySoakNames = { ...
    'test_8d_fertility_dag_parity', ...
    'test_cohort_incidence_and_taxbase', ...
    'test_cr4_monograph_parity', ...
    'test_doc2t_four_ring_parity', ...
    'test_dynamic_surplus_portfolio_ge', ...
    'test_fg3b_fiduciary_mandate_scorecard', ...
    'test_fg4_finland_historical_shocks_and_symmetry', ...
    'test_h2a_insurance_retreat_absorbing_zhaz', ...
    'test_h2c_coupled_hysteresis_fixedpoint', ...
    'test_h3_plot_horizon2_hysteresis_and_camouflage', ...
    'test_migration_disruption_ledger_and_sweeps', ...
    'test_ns3_5region_ge_parity', ...
    'test_referee_macro_stresstests', ...
    'test_resilience_ledgers', ...
    'test_resilience_suite_and_plots', ...
    'test_se1_sweden_twin_profiles', ...
    'test_se2_sweden_oos_and_threetwin_ledger', ...
    'test_spatial_bellman_exception', ...
    'test_spatial_mirage_plots', ...
    'test_spatial_suite_reentrancy', ...
    'test_spec_doc_parity', ...
    'test_speedup_ablation_parity', ...
    'test_sustaining_persistence', ...
    'test_wave_g3_gender_ge_and_mixing', ...
    'test_wave_g4_1_gender_cew_kiwisaver_care', ...
    'test_wave_g4_3_gender_policy_sweeps'};

missingDocs = setdiff(docsTierNames, allNames);
assert(isempty(missingDocs), sprintf('Unknown docs-tier test(s) in run_all_tests.m: %s', strjoin(missingDocs, ', ')));

missingSoak = setdiff(fullOnlySoakNames, allNames);
assert(isempty(missingSoak), sprintf('Unknown full-only soak test(s) in run_all_tests.m: %s', strjoin(missingSoak, ', ')));

assert(isempty(intersect(docsTierNames, fullOnlySoakNames)), ...
    'docsTierNames and fullOnlySoakNames must be disjoint.');

switch tier
    case 'full'
        names = allNames;
    case 'pr'
        names = allNames(~ismember(allNames, fullOnlySoakNames));
    case 'docs'
        names = allNames(ismember(allNames, docsTierNames));
    otherwise
        error('IGWelfare:UnknownTestTier', ...
            'Unknown IGW_TEST_TIER "%s" (expected "full", "pr", or "docs").', tier);
end
end

function verify_platform_mode(mode, Backend, tier, nSelected, nTotal)
fprintf('=== IGWelfare Test Runner [mode=%s | tier=%s (%d/%d) | backend=%s | gpu=%d] ===\n', ...
    mode, tier, nSelected, nTotal, Backend.Mode, Backend.UseGPU);
Backend.FlushConsole();
assert(exist('ValueFnIter_Case1_FHorz', 'file') ~= 0, 'ValueFnIter_Case1_FHorz missing.');
switch mode
    case 'matlab_gpu'
        assert(strcmp(Backend.Mode, 'matlab_cuda'), 'matlab_gpu requires Backend.Mode == matlab_cuda.');
    case 'matlab_nogpu'
        assert(strcmp(Backend.Mode, 'matlab_cpu'), 'matlab_nogpu requires MATLAB with no visible GPU.');
    case 'octave_nogpu'
        assert(strcmp(Backend.Mode, 'octave_pool'), 'octave_nogpu requires GNU Octave.');
    otherwise
        error('Unknown IGWELFARE_TEST_MODE: %s', mode);
end
end

function entries = snapshot_tree_state(rootDir, prefix)
entries = {};
if ~isfolder(rootDir)
    return;
end
listing = dir(rootDir);
for i = 1:numel(listing)
    nm = listing(i).name;
    if strcmp(nm, '.') || strcmp(nm, '..')
        continue;
    end
    rel = [prefix, '/', nm];
    fullp = fullfile(rootDir, nm);
    if listing(i).isdir
        sub = snapshot_tree_state(fullp, rel);
        entries = [entries; sub]; %#ok<AGROW>
    else
        entries{end+1, 1} = sprintf('%s|%d|%.8f', rel, listing(i).bytes, listing(i).datenum); %#ok<AGROW>
    end
end
end

function changed = diff_tree_snapshots(beforeList, afterList)
addedOrMod = setdiff(afterList, beforeList);
removed    = setdiff(beforeList, afterList);
raw        = [addedOrMod(:); removed(:)];
changed    = cell(size(raw));
for i = 1:numel(raw)
    barIdx = strfind(raw{i}, '|');
    changed{i} = raw{i}(1:barIdx(1)-1);
end
changed = unique(changed);
end

function tf = is_noninteractive()
tf = false;
Backend = Resolve_Compute_Backend();
if Backend.IsOctave
    a = argv();
    for i = 1:numel(a)
        if strncmp(a{i}, '--eval', 6), tf = true; return; end
    end
elseif exist('batchStartupOptionUsed', 'file') ~= 0
    tf = batchStartupOptionUsed();
end
end
