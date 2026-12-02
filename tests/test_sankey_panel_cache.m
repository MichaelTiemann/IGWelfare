function test_sankey_panel_cache()
%TEST_SANKEY_PANEL_CACHE Verify 1-panel Sankey reuse across 1-, 2-, 3-, and 4-panel sequences
%   and automatic invalidation when underlying parameters mutate.

setup_igw_paths;
repo_root = fileparts(fileparts(mfilename('fullpath')));
mat_path  = fullfile(repo_root, 'output', 'NZ_Dunedin1972', 'IGW_Spatial_Complete_Results.mat');
if exist(mat_path, 'file') ~= 2
    fprintf('SKIP test_sankey_panel_cache: %s not present.\n', mat_path);
    return;
end

Sankey_Panel_Cache('clear');
WorkspaceSnap = load(mat_path);
if isfield(WorkspaceSnap, 'n_d_5D'),    n_d    = WorkspaceSnap.n_d_5D;    else, n_d    = WorkspaceSnap.n_d;    end
if isfield(WorkspaceSnap, 'n_a_5D'),    if isfield(WorkspaceSnap, 'n_a_5D'), n_a = WorkspaceSnap.n_a_5D; else, n_a = WorkspaceSnap.n_a; end    else, n_a    = WorkspaceSnap.n_a;    end
n_z = WorkspaceSnap.n_z;
if isfield(WorkspaceSnap, 'd_grid_5D'), d_grid = WorkspaceSnap.d_grid_5D; else, d_grid = WorkspaceSnap.d_grid; end
if isfield(WorkspaceSnap, 'a_grid_5D'), a_grid = WorkspaceSnap.a_grid_5D; else, a_grid = WorkspaceSnap.a_grid; end
z_grid = WorkspaceSnap.z_grid;

old_vis = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'off');
tmp_root = tempname;
tmp_out  = fullfile(tmp_root, 'NZ_Dunedin1972');
mkdir(tmp_out);
cleanup_obj = onCleanup(@() cleanup_tmp(tmp_root, old_vis));

Profile_Name           = 'NZ_Dunedin1972';
Target_Regions         = {'National'};
Interactive_Hover_Mode = false;
OutputDir              = tmp_out;

% Run exact 1 -> 2 -> 3 -> 4 panel sequence (10 requested panels across 4 unique phases)
seq_sets = {{'SS0'}, {'SS0', 'SS1'}, {'SS0', 'SS1', 'SS2'}, {'T0', 'SS0', 'SS1', 'SS2'}};
for s_i = 1:numel(seq_sets)
    Active_Phases = seq_sets{s_i};
    run(fullfile(repo_root, 'plots', 'Plot_ChildFates_SSankey.m'));
end

st1 = Sankey_Panel_Cache('stats');
assert(st1.misses == 4 && st1.puts == 4 && st1.hits == 6, ...
    sprintf('Expected 4 misses/puts and 6 cache hits across 1..4-panel sequence, got misses=%d puts=%d hits=%d', ...
    st1.misses, st1.puts, st1.hits));

% Mutate SS0 housing parameter -> must invalidate SS0 only while T0, SS1, SS2 still hit cache
WorkspaceSnap.Params_SS0.Q_reg.HH_Rural = WorkspaceSnap.Params_SS0.Q_reg.HH_Rural * 1.05;
Active_Phases = {'T0', 'SS0', 'SS1', 'SS2'};
run(fullfile(repo_root, 'plots', 'Plot_ChildFates_SSankey.m'));

st2 = Sankey_Panel_Cache('stats');
assert(st2.misses == 5 && st2.hits == 9, ...
    sprintf('Expected 1 invalidation miss on mutated SS0 and 3 hits on T0/SS1/SS2, got misses=%d hits=%d', ...
    st2.misses, st2.hits));

fprintf('PASS test_sankey_panel_cache: 4 unique renders reused across 10-panel sequence + surgical invalidation verified.\n');
end

function cleanup_tmp(d, old_v)
set(0, 'DefaultFigureVisible', old_v);
if isfolder(d), rmdir(d, 's'); end
end
