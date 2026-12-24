function test_h3_plot_horizon2_hysteresis_and_camouflage()
%% TRACK B.1 VERIFICATION: HORIZON-2 4-PANEL A3 FIGURE, LITERAL AUDIT & SCRATCH ISOLATION
% File: tests/test_h3_plot_horizon2_hysteresis_and_camouflage.m
% Verifies:
%   1. Zero-Magic-Number Literal Audit & Zero-Defensive-Boilerplate Audit on
%      plots/resilience_and_shocks/Plot_Doc1G_Horizon2_Hysteresis_And_Camouflage.m.
%   2. End-to-end NZ_Dunedin1972 render into an isolated tempname() OutputDir
%      (300-DPI PNG + CSV sidecars, zero writes into output/ or tests/output/).
%   3. Epistemic sub-caption stamps (E1/E2/E3) and upstream Horizon-2 invariants
%      including live FI_FBC1987 Vesihuolto twin sidecar routing.
%   4. Joint H2-A+B+C (2.0x absorbing z_haz Kronecker grid) render into isolated
%      scratch OutputDir reusing upstream ledgers without write leakage.

this_dir = fileparts(mfilename('fullpath'));
root_dir = fileparts(this_dir);
addpath(root_dir);
setup_igw_paths();

fprintf('=== Running Track B.1 Horizon-2 Companion Figure & Literal Audit Tests ===\n');

%% 1. Static Zero-Magic-Number Literal Audit & Contract Hygiene Audit
plot_mpath = fullfile(root_dir, 'plots', 'resilience_and_shocks', 'Plot_Doc1G_Horizon2_Hysteresis_And_Camouflage.m');
assert(isfile(plot_mpath), 'Missing plots/resilience_and_shocks/Plot_Doc1G_Horizon2_Hysteresis_And_Camouflage.m');

bad_lits = audit_unapproved_literals_h3(plot_mpath);
assert(isempty(bad_lits), ...
    sprintf('Unapproved numeric literals in Plot_Doc1G_Horizon2_Hysteresis_And_Camouflage.m: %s', ...
    strjoin(bad_lits, ', ')));

raw_no_cmt = regexprep(fileread(plot_mpath), '%[^\r\n]*', ' ');
bad_isstruct = regexp(raw_no_cmt, 'isstruct\s*\(\s*(Params|Opts|vfoptions|S)\s*\)', 'match');
assert(isempty(bad_isstruct), ...
    sprintf('Redundant contract isstruct guard in plot module: %s', strjoin(bad_isstruct, ', ')));

bad_exist = regexp(raw_no_cmt, '\<exist\s*\(', 'match');
assert(isempty(bad_exist), 'Defensive exist(...) call found in plot module.');
fprintf('  [PASS] Gate 1: Zero unapproved numeric literals & zero defensive exist/isstruct boilerplate.\n');

%% 2. Scratch OutputDir Isolation & NZ_Dunedin1972 End-to-End 4-Panel Render
canon_out_nz  = fullfile(root_dir, 'output', 'NZ_Dunedin1972', 'Fig_Doc1G_Horizon2_Hysteresis_And_Camouflage_Dunedin_22.png');
had_canon_pre = isfile(canon_out_nz);
if had_canon_pre
    pre_info = dir(canon_out_nz);
    pre_dn   = pre_info.datenum;
end
gold_snap_pre = snapshot_dir_listing_h3(fullfile(root_dir, 'tests', 'output'));

tmp_nz = tempname();
mkdir(tmp_nz);
cleanup_nz = onCleanup(@() safe_cleanup_dir_h3(tmp_nz));

Out_NZ = Plot_Doc1G_Horizon2_Hysteresis_And_Camouflage('NZ_Dunedin1972', ...
    struct('OutputDir', tmp_nz, 'Write_CSV', true, 'Grid_Mode', 'compact'));

assert(isfile(Out_NZ.FigurePNG), 'Expected NZ PNG figure was not written.');
assert(strncmp(Out_NZ.FigurePNG, tmp_nz, numel(tmp_nz)), 'NZ FigurePNG leaked outside scratch OutputDir.');
f_info = dir(Out_NZ.FigurePNG);
assert(f_info.bytes > 50000, sprintf('Rendered NZ PNG unexpectedly small (%d bytes).', f_info.bytes));
assert(isfile(Out_NZ.Rates_Cap_Sidecar.CSV_Path) && strncmp(Out_NZ.Rates_Cap_Sidecar.CSV_Path, tmp_nz, numel(tmp_nz)), ...
    'Rates_Cap_Sidecar CSV missing or leaked outside scratch OutputDir.');

%% 3. Epistemic Stamps & Upstream NZ + FI_FBC1987 Twin Invariants
ES = Out_NZ.Epistemic_Stamps;
assert(strncmp(ES.PanelA, 'Epistemic Basis:', 16) && ~isempty(strfind(ES.PanelA, 'E1')) && ~isempty(strfind(ES.PanelA, 'E2')), ...
    'Panel A epistemic stamp missing E1/E2 classification.');
assert(strncmp(ES.PanelB, 'Epistemic Basis:', 16) && ~isempty(strfind(ES.PanelB, 'E1')) && ~isempty(strfind(ES.PanelB, 'E2')), ...
    'Panel B epistemic stamp missing E1/E2 classification.');
assert(strncmp(ES.PanelC, 'Epistemic Basis:', 16) && ~isempty(strfind(ES.PanelC, 'E2')), ...
    'Panel C epistemic stamp missing E2 classification.');
assert(strncmp(ES.PanelD, 'Epistemic Basis:', 16) && ~isempty(strfind(ES.PanelD, 'E2')) && ~isempty(strfind(ES.PanelD, 'E3')), ...
    'Panel D epistemic stamp missing E2/E3 classification.');

assert(Out_NZ.Rates_Cap_Sidecar.Max_Budget_Conservation_Resid < 1e-11, 'H2-B budget conservation residual breached.');
assert(Out_NZ.Rates_Cap_Sidecar.Yr30_SS0_Headline_Camouflage_PerHH_Nat > 3000, 'Unexpected NZ Yr-30 camouflage magnitude.');
assert(Out_NZ.Rates_Cap_Sidecar.Yr60_SS0_Backlog_Penalty_pp_Nat > 70, 'Unexpected NZ Yr-60 backlog penalty.');
assert(strcmp(Out_NZ.Twin_Rates_Ledger.Currency_ISO, 'EUR') && ...
       Out_NZ.Twin_Rates_Cap_Sidecar.Yr30_SS0_Headline_Camouflage_PerHH_Nat > 2000 && ...
       Out_NZ.Twin_Rates_Cap_Sidecar.Yr60_SS0_Backlog_Penalty_pp_Nat > 60, ...
    'FI_FBC1987 Vesihuolto twin sidecar invariants failed.');
assert(Out_NZ.Bellman_Exception.Insurance_Retreat_Overlay.Max_Pi_Haz_LowerLeft_Abs == 0.0, 'Absorbing z_haz Pi_21 = 0 violated.');
assert(Out_NZ.Coupled_Hysteresis.Max_FP_Residual < 1e-6, 'H2-C Walker-Ni fixed point residual >= 1e-6.');
fprintf('  [PASS] Gate 2-3: NZ_Dunedin1972 + FI_FBC1987 Twin 4-panel A3 PNG (%d KB), epistemic stamps, and scratch isolation verified.\n', round(f_info.bytes / 1024));

%% 4. Joint H2-A+B+C (2.0x Absorbing z_haz Kronecker) Precomputed-Ledger Render
tmp_jnt = tempname();
mkdir(tmp_jnt);
cleanup_jnt = onCleanup(@() safe_cleanup_dir_h3(tmp_jnt));

Out_Jnt = Plot_Doc1G_Horizon2_Hysteresis_And_Camouflage('NZ_Dunedin1972', ...
    struct('OutputDir',                      tmp_jnt, ...
           'Write_CSV',                      false, ...
           'Grid_Mode',                      'compact', ...
           'Coupled_With_Insurance_Retreat', true, ...
           'Rates_Ledger',                   Out_NZ.Rates_Ledger, ...
           'Spatial_Ledger',                 Out_NZ.Spatial_Ledger, ...
           'Bellman_Exception',              Out_NZ.Bellman_Exception));
assert(isfile(Out_Jnt.FigurePNG) && strncmp(Out_Jnt.FigurePNG, tmp_jnt, numel(tmp_jnt)), ...
    'Joint H2-A+B+C FigurePNG missing or leaked outside scratch OutputDir.');
assert(max(abs(Out_Jnt.Coupled_Hysteresis.Table43D.Kronecker_State_Ratio - 2.0)) < 1e-12, ...
    'Joint H2-A+B+C mode must solve Table 43D on the 2.0x absorbing z_haz Kronecker grid.');

if ~had_canon_pre
    assert(~isfile(canon_out_nz), 'Scratch test leaked PNG into canonical output/NZ_Dunedin1972/.');
else
    post_info = dir(canon_out_nz);
    assert(post_info.datenum == pre_dn, 'Scratch test mutated canonical output/NZ_Dunedin1972/ PNG timestamp.');
end
gold_snap_post = snapshot_dir_listing_h3(fullfile(root_dir, 'tests', 'output'));
assert(isequal(gold_snap_pre, gold_snap_post), 'Golden-master tests/output/ directory was mutated.');
fprintf('  [PASS] Gate 4: Joint H2-A+B+C (2.0x z_haz Kronecker) render & zero canonical/golden-master leakage verified.\n');

clear cleanup_nz cleanup_jnt;
fprintf('=== ALL TRACK B.1 HORIZON-2 VISUAL & ISOLATION TESTS PASSED ===\n');
end

function bad = audit_unapproved_literals_h3(mfile_path)
raw_txt   = fileread(mfile_path);
clean_src = regexprep(raw_txt, '((?<=[A-Za-z0-9_)\]}])'')|(''(''''|[^''\r\n])*'')|(%[^\r\n]*)', ' ');
num_toks  = regexp(clean_src, '(?<![A-Za-z0-9_])([0-9]+(\.[0-9]*)?|\.[0-9]+)([eE][+-]?[0-9]+)?', 'match');
approved  = [0, 1, 2, 3, 4, 5, 6, 7, 10, 100, 1e-6, 1e-9, 1e-11, 1e-12, 1e-13, 1e-14, 1e-15];
if isempty(num_toks)
    bad = {};
    return;
end
vals  = str2double(num_toks(:));
is_ok = any(abs(vals - approved) <= 1e-20, 2);
bad   = unique(num_toks(~is_ok), 'stable');
end

function snap = snapshot_dir_listing_h3(dir_path)
if ~isfolder(dir_path)
    snap = {};
    return;
end
d    = dir(dir_path);
keep = ~ismember({d.name}, {'.', '..'});
d    = d(keep);
snap = arrayfun(@(x) sprintf('%s|%d|%.8f', x.name, x.bytes, x.datenum), d, 'UniformOutput', false);
end

function safe_cleanup_dir_h3(dpath)
if isfolder(dpath)
    rmdir(dpath, 's');
end
end
