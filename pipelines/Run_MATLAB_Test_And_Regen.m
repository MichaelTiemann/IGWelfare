function Summary = Run_MATLAB_Test_And_Regen(Opts)
%% CANONICAL MATLAB VERIFICATION & HEADLESS PLOT/CSV REGENERATION DRIVER
% File: pipelines/Run_MATLAB_Test_And_Regen.m
% Usage (interactive MATLAB):
%   Summary = Run_MATLAB_Test_And_Regen();
%   Summary = Run_MATLAB_Test_And_Regen(struct('SkipTests', true));
% Usage (CLI):
%   matlab -batch "setup_igw_paths(true); Run_MATLAB_Test_And_Regen();"
%
% Guarantees:
%   1. Clears persistent profile caches & forces headless figure rendering ('Visible', 'off').
%   2. Runs all 42 tests in tests/run_all_tests.m before touching tracked output/ artifacts.
%   3. Regenerates full spatial suite + referee defense dashboards & Tables 27..36 across
%      NZ_Dunedin1972 and FI_FBC1987 using solved 5D VFI caches (Force_Recompute_All = false).

if nargin < 1 || isempty(Opts)
    Opts = struct();
end
skip_tests = isfield(Opts, 'SkipTests') && logical(Opts.SkipTests);
skip_suite = isfield(Opts, 'SkipSpatialSuite') && logical(Opts.SkipSpatialSuite);
if isfield(Opts, 'Profiles') && ~isempty(Opts.Profiles)
    Profiles = Opts.Profiles;
else
    Profiles = {'NZ_Dunedin1972', 'FI_FBC1987'};
end

t_start  = tic;
old_vis  = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'off');
c_guard  = onCleanup(@() restore_matlab_state(old_vis));

repo_root = fileparts(fileparts(mfilename('fullpath')));
cd(repo_root);
clear Load_Empirical_Profile;
rehash;
setup_igw_paths(true);

%% STAGE 1: FULL 42-SUITE REGRESSION GATE IN MATLAB
if ~skip_tests
    fprintf('\n=== [STAGE 1/2] Running Full 42-Suite Regression Gate in MATLAB ===\n');
    addpath(fullfile(repo_root, 'tests'));
    run_all_tests();
    clear Load_Empirical_Profile;
    setup_igw_paths(true);
end

%% STAGE 2: HEADLESS CACHE-HIT SUITE & REFEREE PLOT REGENERATION
fprintf('\n=== [STAGE 2/2] Regenerating Plots & Referee Ledgers (%s) ===\n', strjoin(Profiles, ', '));

% 2a. Out-of-Sample Finland Validation (shared FI_Peruskoulu1967 -> FI_FBC1987 Table 32/33 + PNG):
ValOut = Compute_Finland_OutOfSample_Validation(struct('dt', 5, 'n_z_pts', 5, 'Write_CSV', true));
Plot_Finland_OutOfSample_Validation(ValOut);
close all force;

% 2b. Per-profile Core Suite (cache-hit) + Referee Defense Dashboards (Tables 27..36):
for p_i = 1:numel(Profiles)
    prof = Profiles{p_i};
    od   = fullfile(repo_root, 'output', prof);
    if ~isfolder(od), mkdir(od); end
    fprintf('\n--- Regenerating Profile [%d/%d]: %s -> %s ---\n', p_i, numel(Profiles), prof, od);

    if ~skip_suite
        SuiteOpts = struct( ...
            'Profile_Name',        prof, ...
            'Force_Recompute_All', false, ...
            'Headless_Batch',      true, ...
            'OutputDir',           od);
        Run_IGW_Spatial_Suite(SuiteOpts);
        setup_igw_paths(true);
    end

    setappdata(0, 'IGW_OUTPUT_DIR', od);
    P     = Configure_Model_Params(struct('Profile_Name', prof, 'dt', 3));
    POpts = struct('OutputDir', od);

    Plot_JobCreation_And_SkillAbsorption(P, POpts);      % Tables 27, 28, 28B
    Plot_Referee_Macro_StressTests(P, POpts);              % Table 29
    Plot_TransitionCohort_Welfare_ByAge(P, POpts);           % Tables 30, 31
    Plot_Structural_Vs_Surrogate_Fidelity(P, POpts);       % Tables 34, 35
    Plot_Dynamic_Surplus_Portfolio_GE(P, POpts);           % Table 36

    rmappdata(0, 'IGW_OUTPUT_DIR');
    close all force;
end

elapsed_s = toc(t_start);
Summary = struct('Profiles', {Profiles}, 'Elapsed_Sec', elapsed_s);
fprintf('\n[MATLAB-TEST-AND-REGEN-OK] Completed in %.1f s.\n', elapsed_s);
end

function restore_matlab_state(old_vis)
if isappdata(0, 'IGW_OUTPUT_DIR')
    rmappdata(0, 'IGW_OUTPUT_DIR');
end
close all force;
set(0, 'DefaultFigureVisible', old_vis);
end
