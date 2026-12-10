function Summary = Run_MATLAB_Test_And_Regen(Opts)
%% CANONICAL MATLAB/OCTAVE VERIFICATION & HEADLESS PLOT/CSV REGENERATION DRIVER
% File: pipelines/Run_MATLAB_Test_And_Regen.m
% Usage (interactive MATLAB or CLI):
%   Summary = Run_MATLAB_Test_And_Regen();
%   Summary = Run_MATLAB_Test_And_Regen(struct('SkipSpatialSuite', true));
%   Summary = Run_MATLAB_Test_And_Regen(struct('SkipTests', true));

if nargin < 1 || isempty(Opts)
    Opts = struct();
end
skip_tests = isfield(Opts, 'SkipTests') && logical(Opts.SkipTests);
skip_suite = isfield(Opts, 'SkipSpatialSuite') && logical(Opts.SkipSpatialSuite);
force_recomp = isfield(Opts, 'ForceRecomputeSuite') && logical(Opts.ForceRecomputeSuite);
if isfield(Opts, 'Profiles') && ~isempty(Opts.Profiles)
    Profiles = Opts.Profiles;
else
    Profiles = {'NZ_Dunedin1972', 'FI_FBC1987'};
end

t_start     = tic;
figs_before = findall(0, 'Type', 'figure');
old_vis     = get(0, 'DefaultFigureVisible');
had_app_od  = isappdata(0, 'IGW_OUTPUT_DIR');
old_app_od  = '';
if had_app_od, old_app_od = getappdata(0, 'IGW_OUTPUT_DIR'); end

set(0, 'DefaultFigureVisible', 'off');
c_guard = onCleanup(@() restore_driver_state(old_vis, had_app_od, old_app_od, figs_before));

repo_root = fileparts(fileparts(mfilename('fullpath')));
if exist('setup_igw_paths', 'file') ~= 2
    addpath(repo_root);
end
setup_igw_paths(true);
clear Load_Empirical_Profile;

%% STAGE 1: FULL REGRESSION GATE
if ~skip_tests
    fprintf('\n=== [STAGE 1/2] Running Full Regression Gate ===\n');
    addpath(fullfile(repo_root, 'tests'));
    run_all_tests();
    clear Load_Empirical_Profile;
    setup_igw_paths(true);
end

%% STAGE 2: HEADLESS CACHE-HIT SUITE & REFEREE PLOT REGENERATION
fprintf('\n=== [STAGE 2/2] Regenerating Plots & Referee Ledgers (%s) ===\n', strjoin(Profiles, ', '));

% 2a. Out-of-Sample Finland Validation (routed explicitly to output/FI_FBC1987):
fi_od = fullfile(repo_root, 'output', 'FI_FBC1987');
if ~isfolder(fi_od), mkdir(fi_od); end
setappdata(0, 'IGW_OUTPUT_DIR', fi_od);
ValOut = Compute_Finland_OutOfSample_Validation(struct('dt', 5, 'n_z_pts', 5, 'Write_CSV', true, 'OutputDir', fi_od));
Plot_Finland_OutOfSample_Validation(ValOut, struct('OutputDir', fi_od));
close_newly_opened_figs(figs_before);

% 2b. Per-profile Core Suite (reentrant function call) + Referee Defense Dashboards (Tables 27..36):
SuiteSummaries = cell(1, numel(Profiles));
for p_i = 1:numel(Profiles)
    prof = Profiles{p_i};
    od   = fullfile(repo_root, 'output', prof);
    if ~isfolder(od), mkdir(od); end
    fprintf('\n--- Regenerating Profile [%d/%d]: %s -> %s ---\n', p_i, numel(Profiles), prof, od);

    if ~skip_suite
        SuiteOpts = struct( ...
            'Profile_Name',        prof, ...
            'Force_Recompute_All', force_recomp, ...
            'Use_Saved_Cache',     true, ...
            'Headless_Batch',      true, ...
            'OutputDir',           od);
        SuiteSummaries{p_i} = Run_IGW_Spatial_Suite(SuiteOpts);
    end

    setappdata(0, 'IGW_OUTPUT_DIR', od);
    P     = Configure_Model_Params(struct('Profile_Name', prof, 'dt', 3));
    POpts = struct('OutputDir', od);

    Plot_JobCreation_And_SkillAbsorption(P, POpts);                                    % Tables 27, 28, 28B
    Plot_Referee_Macro_StressTests(P, POpts);              % Table 29
    Plot_TransitionCohort_Welfare_ByAge(P, POpts);                                    % Tables 30, 31
    Plot_Structural_Vs_Surrogate_Fidelity(P, POpts);       % Tables 34, 35
    Plot_Dynamic_Surplus_Portfolio_GE(P, POpts);           % Table 36

    close_newly_opened_figs(figs_before);
end

norm_py = fullfile(repo_root, 'scripts', 'normalize_artifacts.py');
if isfile(norm_py)
    fprintf('\n--- Normalizing CSV LF line endings & filtering zero-diff PNG metadata churn ---\n');
    [st_n, out_n] = system(sprintf('python3 "%s"', norm_py));
    if st_n == 0 && ~isempty(strtrim(out_n))
        fprintf('%s\n', strtrim(out_n));
    end
end

elapsed_s = toc(t_start);
Summary = struct('Profiles', {Profiles}, 'SuiteSummaries', {SuiteSummaries}, 'Elapsed_Sec', elapsed_s);
fprintf('\n[MATLAB-TEST-AND-REGEN-OK] Completed in %.1f s.\n', elapsed_s);
end

function close_newly_opened_figs(figs_before)
figs_new = setdiff(findall(0, 'Type', 'figure'), figs_before);
if ~isempty(figs_new)
    close(figs_new);
end
end

function restore_driver_state(old_vis, had_app_od, old_app_od, figs_before)
close_newly_opened_figs(figs_before);
if had_app_od
    setappdata(0, 'IGW_OUTPUT_DIR', old_app_od);
elseif isappdata(0, 'IGW_OUTPUT_DIR')
    rmappdata(0, 'IGW_OUTPUT_DIR');
end
set(0, 'DefaultFigureVisible', old_vis);
end
