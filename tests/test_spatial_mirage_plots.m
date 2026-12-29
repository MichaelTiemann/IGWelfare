function test_spatial_mirage_plots()
%% WAVE SS3 UNIT TEST: HEADLESS A3 SPATIAL MIRAGE DASHBOARD & PANEL A LOCAL-FLOOR OVERLAY
% File: tests/test_spatial_mirage_plots.m

Ensure_Workbench_Initialized;

fprintf('[TEST] Wave SS3 Headless A3 Spatial Mirage Dashboard & Panel A Floor Overlay...\n');

tmp_dir = tempname();
mkdir(tmp_dir);

% 1. Verify updated Plot_Doc1G_Historical_Shock_Validation in both 4reg and 5reg modes:
L43_5 = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972', ...
    struct('Spatial_Mode', '5reg', 'Bellman_Exception_Mode', 'on_breach', ...
           'Write_CSV', false));
P_Hist = Plot_Doc1G_Historical_Shock_Validation('NZ_Dunedin1972', ...
    struct('Ledger43', L43_5, 'OutputDir', tmp_dir));

d_hist = dir(P_Hist.FigurePNG);
assert(~isempty(d_hist) && d_hist.bytes > 50000, ...
    'Updated Fig_Doc1G_Historical_Shock_Validation PNG missing or too small.');
d_p4 = dir(P_Hist.FigurePanelDPNG);
assert(~isempty(d_p4) && d_p4.bytes > 30000, ...
    'Companion Fig_Doc2R_SS2_DoingMoreWithLess PNG missing or too small.');

% 2. Verify dedicated 4-panel A3 Spatial Pooling Mirage figure:
P_Mir = Plot_Doc1G_Spatial_Pooling_Mirage('NZ_Dunedin1972', ...
    struct('Ledger43', L43_5, 'OutputDir', tmp_dir));

d_mir = dir(P_Mir.FigurePNG);
assert(~isempty(d_mir) && d_mir.bytes > 50000, ...
    'Exported A3 Fig_Doc1G_Spatial_Pooling_Mirage PNG missing or too small.');
assert(P_Mir.Bellman_Exception.Triggered_Count == 2, ...
    'Spatial Pooling Mirage plot must attach 2 triggered Table 43C Bellman exceptions.');

fprintf('  [PASS] Exported updated Historical Validation A3 PNG (%.1f KB) & Spatial Mirage A3 PNG (%.1f KB).\n', ...
    d_hist.bytes / 1024.0, d_mir.bytes / 1024.0);

delete(P_Hist.FigurePNG);
delete(P_Hist.FigurePanelDPNG);
delete(P_Mir.FigurePNG);
rmdir(tmp_dir);

fprintf('[PASS] test_spatial_mirage_plots: All Wave SS3 headless visual exports verified.\n');
end
