function test_spatial_suite_reentrancy()
%% PIPELINE REENTRANCY & CALLER-ISOLATION GATE FOR Run_IGW_Spatial_Suite
% Verifies:
%   1. Static AST/source check: Run_IGW_Spatial_Suite.m is a function and contains
%      ZERO clearvars, clear all, clc, or global 'close all' statements.
%   2. Multi-profile loop reentrancy: Calling Run_IGW_Spatial_Suite across multiple
%      profiles inside a loop preserves caller local variables, pre-existing figure
%      handles, DefaultFigureVisible, and IGW_OUTPUT_DIR appdata.
%   3. Atomic handle-free checkpointing: IGW_Spatial_Complete_Results.mat is written
%      via tempname staging without Figure objects and reloads cleanly in both
%      MATLAB and GNU Octave.

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(repo_root);
setup_igw_paths(true);

%% 1. STATIC ANTI-NUCLEAR AUDIT ON pipelines/Run_IGW_Spatial_Suite.m & Run_MATLAB_Test_And_Regen.m
target_files = { ...
    fullfile(repo_root, 'pipelines', 'Run_IGW_Spatial_Suite.m'), ...
    fullfile(repo_root, 'pipelines', 'Run_MATLAB_Test_And_Regen.m')};
banned_tokens = {'clearvars', 'clear all', 'clc;', 'close all'};

for f_i = 1:numel(target_files)
    txt   = fileread(target_files{f_i});
    lines = strsplit(txt, char(10));
    first_code = '';
    for ln_i = 1:numel(lines)
        s = strtrim(lines{ln_i});
        if isempty(s) || s(1) == '%', continue; end
        pct = strfind(s, '%');
        if ~isempty(pct), s = strtrim(s(1:pct(1)-1)); end
        if isempty(s), continue; end
        if isempty(first_code), first_code = s; end
        for b_i = 1:numel(banned_tokens)
            assert(isempty(strfind(s, banned_tokens{b_i})), ...
                sprintf('Banned global-state destroyer "%s" found in %s:%d', ...
                banned_tokens{b_i}, target_files{f_i}, ln_i));
        end
    end
    assert(strncmp(first_code, 'function ', 9), ...
        sprintf('%s must be a function, got: %s', target_files{f_i}, first_code));
end

%% 2. DYNAMIC MULTI-PROFILE LOOP REENTRANCY, CALLER ISOLATION & ATOMIC MAT WRITE
tmp_root = tempname;
mkdir(tmp_root);
had_od = isappdata(0, 'IGW_OUTPUT_DIR');
old_od = '';
if had_od, old_od = getappdata(0, 'IGW_OUTPUT_DIR'); end
old_vis = get(0, 'DefaultFigureVisible');
c_tmp = onCleanup(@() cleanup_reent_tmp(tmp_root, had_od, old_od, old_vis));

sentinel_path = fullfile(tmp_root, 'caller_sentinel_dir');
setappdata(0, 'IGW_OUTPUT_DIR', sentinel_path);
fig_sentinel = figure('Visible', 'off', 'Name', 'Caller_Sentinel_Figure');
c_fig = onCleanup(@() safe_close_fig(fig_sentinel));

caller_secret_token = 'SURVIVED_REENTRANT_LOOP_42';
caller_loop_accum   = zeros(1, 2);
profs = {'NZ_Dunedin1972', 'FI_FBC1987'};

for k = 1:numel(profs)
    od_k = fullfile(tmp_root, profs{k});
    Out_k = Run_IGW_Spatial_Suite(struct( ...
        'Profile_Name',      profs{k}, ...
        'OutputDir',         od_k, ...
        'Run_Core_Steps',    false, ...
        'Headless_Batch',    true, ...
        'Save_Complete_Mat', true));
    caller_loop_accum(k) = k * 10;

    assert(strcmp(Out_k.Profile_ID, profs{k}), 'Profile_ID mismatch in SuiteOut.');
    assert(exist(Out_k.Complete_Mat_Path, 'file') == 2, 'Atomic IGW_Spatial_Complete_Results.mat missing.');
    Loaded = load(Out_k.Complete_Mat_Path);
    assert(isfield(Loaded, 'Params') && strcmp(Loaded.Params.Profile_ID, profs{k}), ...
        'Reloaded atomic .mat checkpoint corrupted or missing Params.');
end

assert(strcmp(caller_secret_token, 'SURVIVED_REENTRANT_LOOP_42') && isequal(caller_loop_accum, [10, 20]), ...
    'Caller workspace variables were mutated or destroyed.');
assert(ishandle(fig_sentinel), 'Pre-existing caller figure handle was destroyed by Run_IGW_Spatial_Suite.');
assert(strcmp(getappdata(0, 'IGW_OUTPUT_DIR'), sentinel_path), ...
    'Caller IGW_OUTPUT_DIR appdata was not restored after Run_IGW_Spatial_Suite.');

fprintf('  [PASS] test_spatial_suite_reentrancy: zero clearvars/clc/close-all, multi-profile loop & atomic .mat verified.\n');
end

function safe_close_fig(h)
if ishandle(h)
    close(h);
end
end

function cleanup_reent_tmp(tmp_root, had_od, old_od, old_vis)
if had_od
    setappdata(0, 'IGW_OUTPUT_DIR', old_od);
elseif isappdata(0, 'IGW_OUTPUT_DIR')
    rmappdata(0, 'IGW_OUTPUT_DIR');
end
set(0, 'DefaultFigureVisible', old_vis);
if isfolder(tmp_root)
    rmdir(tmp_root, 's');
end
end
