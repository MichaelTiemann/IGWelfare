function Regen_Sankey_CSVs_Isolated(ProfileList, RenderFigures)
%% WORKSPACE-ISOLATED MULTI-PROFILE SANKEY TABLE 14 & 15 REGENERATOR
% File: src/utils/Regen_Sankey_CSVs_Isolated.m
Ensure_Workbench_Initialized;
if nargin < 1 || isempty(ProfileList)
    ProfileList = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987', 'SE_SCB1987'};
end
if nargin < 2 || isempty(RenderFigures)
    RenderFigures = false;
end
repo_root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
for k = 1:numel(ProfileList)
    pid = char(ProfileList{k});
    od  = fullfile(repo_root, 'output', pid);
    mf  = fullfile(od, 'IGW_Spatial_Complete_Results.mat');
    if exist(mf, 'file') ~= 2
        fprintf('  [Skip] No IGW_Spatial_Complete_Results.mat in %s\n', od);
        continue;
    end
    chk = load(mf, 'Params');
    if isfield(chk, 'Params') && isfield(chk.Params, 'Profile_ID') && ~strcmpi(chk.Params.Profile_ID, pid)
        fprintf('  [Skip] %s has Profile_ID=%s (expected %s)\n', mf, chk.Params.Profile_ID, pid);
        continue;
    end
    % Clean up any accidental cross-profile PNGs in NZ_Dunedin1972
    if strcmpi(pid, 'NZ_Dunedin1972')
        stray = dir(fullfile(od, '*Finland_2025*'));
        for s_i = 1:numel(stray), delete(fullfile(od, stray(s_i).name)); end
    end
    run_one_profile_isolated(pid, od, RenderFigures);
end
end

function run_one_profile_isolated(Profile_Name, OutputDir, RenderFigures)
DS_chk = Load_Empirical_Profile(Profile_Name);
Params = Configure_Model_Params(struct('Profile_Name', Profile_Name, 'dt', 3)); %#ok<NASGU>
dom_r  = reshape(DS_chk.Regions(~strcmpi(DS_chk.Regions, 'Abroad')), 1, []);
Target_Regions = [{'National'}, fliplr(dom_r), {'Urban'}]; %#ok<NASGU>
Interactive_Hover_Mode = false; %#ok<NASGU>
Skip_Sankey_PNG_Export = ~logical(RenderFigures); %#ok<NASGU>
orig_vis = get(0, 'DefaultFigureVisible');
if ~RenderFigures
    set(0, 'DefaultFigureVisible', 'off');
end
c_vis = onCleanup(@() set(0, 'DefaultFigureVisible', orig_vis));
% 1) Canonical 3-phase CSVs (SS0, SS1, SS2) for regression parity
Active_Phases = {'SS0', 'SS1', 'SS2'}; %#ok<NASGU>
Plot_ChildFates_SSankey;
Plot_ChildFiscal_SSankey;
% 2) 4-phase CSVs (T0, SS0, SS1, SS2) with Cohort-Study Inception
Active_Phases = {'T0', 'SS0', 'SS1', 'SS2'}; %#ok<NASGU>
Plot_ChildFates_SSankey;
Plot_ChildFiscal_SSankey;
% 3) 5-phase CSVs (T0, T2009, SS0, SS1, SS2) with Synchronized 2009 Checkpoint
Active_Phases = {'T0', 'T2009', 'SS0', 'SS1', 'SS2'}; %#ok<NASGU>
Plot_ChildFates_SSankey;
Plot_ChildFiscal_SSankey;
end
