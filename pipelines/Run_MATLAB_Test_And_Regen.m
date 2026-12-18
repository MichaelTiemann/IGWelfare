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
regen_all_figs = isfield(Opts, 'RegenAllTrackedFigures') && logical(Opts.RegenAllTrackedFigures);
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
    Compute_Progressive_PAYE_Equivalence_Ledger(P);        % Table 37, 38
    Plot_Wellbeing_Tomography_Summary(P, struct('OutputDir', od, 'Write_CSV', true)); % Tables 44, 44B
    Plot_Policy_Wellbeing_Vs_Silos(P, struct('OutputDir', od, 'Write_CSV', true));    % Table 44C, Fig 44C

    if regen_all_figs && strcmpi(prof, 'NZ_Dunedin1972')
        fprintf('\n--- [Stage 2c] Regenerating All Tracked Monograph & Sankey ISO Figures (%s) ---\n', prof);
        regen_all_monograph_and_sankey_figs(P, od, figs_before);
    end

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

function regen_all_monograph_and_sankey_figs(P, od, figs_before)
POpts = struct('OutputDir', od);
Plot_Coalition2024_vs_LTFM_Divergence(P);
Plot_Contingency_And_Assembly_Dashboard(P);
Plot_SOE_Shock_Sensitivity_Dashboard(P);
Plot_Doc1F_Sortition_Resilience(P, POpts);
Plot_Doc2T_FourRing_Tomography(P, POpts);
Plot_FourRing_Time_And_Permeability(P, POpts);
Plot_FourRing_Nature_And_Telemetry(P, POpts);
Plot_FourRing_Innovation_And_Nameplate(P, POpts);
Plot_FourRing_System_And_Fiscal_Bridge(P, POpts);
Plot_FourRing_System_And_Fiscal_Bridge(P, struct('OutputDir', od, 'Layout', '2up_bottom'));
Plot_ThickVsThin_Assembly_Auction(P, POpts);
Plot_Defense_DualUse_And_Sequencing(P, POpts);
Plot_HelmPhysics_TrimTabs_And_CounterSteering(P, struct('OutputDir', od, 'Verbose', false));
Plot_Phase2_5Sector_Dashboard(P);
Plot_Hierarchical_Complementarity_Wedges(P);
Plot_Doc3_CoalitionSynergies_And_LTFMSinkhole(P);
Plot_Doc1D_LaunchPlans(P);
Plot_Doc1D_TeKahuiWakaSequencing(P);
Plot_LTFM_Coalition_Shock_Mirage('all',            P, POpts);
Plot_LTFM_Coalition_Shock_Mirage('coalition_2026', P, POpts);
Plot_LTFM_Coalition_Shock_Mirage('+c21, +c22, +c29, +c31, +c32, +c51, +c71, +c72, +c73, +c74, +c75, +c76, +c77, +c78', P, POpts);
Plot_LTFM_Coalition_Shock_Mirage('lenses',         P, POpts);
close_newly_opened_figs(figs_before);

% Regenerate tracked 2-, 3-, and 4-panel SSankey PNGs onto ISO A3_portrait / A1_portrait frames:
if exist('SSankey', 'file') ~= 0 || exist('SSankey', 'class') ~= 0
    Sankey_Panel_Cache('clear');
    run_sankey_iso_pass(P.Profile_ID, {'National'}, {'SS0', 'SS1'}, true, true);
    run_sankey_iso_pass(P.Profile_ID, {'National'}, {'SS0', 'SS1', 'SS2'}, true, true);
    dom_r = reshape(P.Regions(~strcmpi(P.Regions, 'Abroad')), 1, []);
    all_r = [{'National'}, fliplr(dom_r), {'Urban'}];
    run_sankey_iso_pass(P.Profile_ID, all_r, {'T0', 'SS0', 'SS1', 'SS2'}, false, true);
    Regen_Sankey_CSVs_Isolated({P.Profile_ID}, false);
    close_newly_opened_figs(figs_before);
end
end

function run_sankey_iso_pass(Profile_Name, Target_Regions, Active_Phases, do_fates, do_fiscal) %#ok<INUSL>
Params = Configure_Model_Params(struct('Profile_Name', Profile_Name, 'dt', 3)); %#ok<NASGU>
Interactive_Hover_Mode = false; %#ok<NASGU>
if do_fates
    Plot_ChildFates_SSankey;
end
if do_fiscal
    Plot_ChildFiscal_SSankey;
end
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
