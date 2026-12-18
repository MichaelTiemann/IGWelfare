function Out = Plot_PhasePortrait_FourRing_GimbalLock(Params, Opts)
%% 3D ORTHOGRAPHIC ATTITUDE & GIMBAL-LOCK PHASE PORTRAIT (1+3+1 TOMOGRAPHY)
% File: plots/Plot_PhasePortrait_FourRing_GimbalLock.m
% Target Documents: Document 2T, Document 2W (§1.2), Document 4 (§1.1-1.2), & Document 1H
% Layout ('A3_landscape', 1x2 MATLAB HG2 Orthographic 3D State Portraits):
%   Panel A (Left) : Mongean 3D-to-1D Gimbal-Lock Projection Box across 7 Policy Bundles
%                    (4-Yr Cash OBEGAL vs. Ring 2 Effective Time vs. 4-Ring Closed-Loop PV25)
%                    with orthogonal drop-rays onto the front 1D OBEGAL Observation Rail.
%   Panel B (Right): Orthographic 3D Boolean 2^3 = 8 Attitude Lattice (T_Boolean_8Cube_Audit)
%                    tracing [A] -> [A,T] -> [A,T,N] -> [A,T,N,I] and supermodular Schur lift.

if nargin < 1 || isempty(Params) || ~isfield(Params, 'Profile_ID')
    Params = Ensure_Workbench_Initialized();
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    OutputDir = Opts.OutputDir;
else
    OutputDir = Resolve_IGW_OutputDir('', Params.Profile_ID);
end

AnchorTag    = Params.Calibration_Anchor;
def_font     = get(0, 'DefaultAxesFontName');
if isempty(def_font), def_font = 'Helvetica'; end

write_csv    = ~isfield(Opts, 'Write_CSV') || logical(Opts.Write_CSV);
compute_only = isfield(Opts, 'ComputeOnly') && logical(Opts.ComputeOnly);

%% 1. Pure Upstream Routing via Build_FourRing_Tomography_Report
Rep  = Build_FourRing_Tomography_Report(Params, [], Opts);
Dash = Rep.T_FourRing_Native_Dashboard;
Wf   = Rep.T_Tomography_4Stage_Waterfall;
Mir  = Rep.T_CrossRing_Mirage_Audit;
Cube = Rep.T_Boolean_8Cube_Audit;
Syn  = Rep.Additionality_Synergies;

is_fi    = strcmpi(Rep.Jurisdiction, 'FI');
curr_lbl = 'BNZD';
if is_fi, curr_lbl = 'BEUR'; end

% Comparable micro/meso & austerity policy bundles for Panel A Mongean Gimbal-Lock Box:
foc_keys = { ...
    'NIWA_Cut_C31m'; ...
    'NIWA_ZeroCash_Swap'; ...
    'NIWA_Open_C31p'; ...
    'Cycleway_Cut_C32m'; ...
    'Paneke_Poneke_C32p'; ...
    'Cycleway_Clubs_Pair'; ...
    'Super70_Trap'};

foc_short = { ...
    '[1] NIWA Cut (-C31)'; ...
    '[2] NIWA 0-Cash (-C31+C08)'; ...
    '[3] NIWA Open (+C31)'; ...
    '[4] Cycleway Freeze (-C32)'; ...
    '[5] Paneke Poneke (+C32)'; ...
    '[6] Cycle+Clubs (+C32+C29)'; ...
    '[7] Super-70 Trap'};

foc_tags = {'[1] -C31'; '[2] 0-Cash'; '[3] +C31'; '[4] -C32'; '[5] +C32'; '[6] +C32+29'; '[7] Super-70'};

xA = Dash{foc_keys, 'OBEGAL_4Yr_BCurr'};
yA = Dash{foc_keys, 'Delta_EffTime_HrWk'};
zA = Dash{foc_keys, 'PV25_4Ring_Closed_BCurr'};
liftA = Wf{foc_keys, 'Total_Schur_Lift_BCurr'};
mir_flags = [Mir{foc_keys, 'Time_Strip_Mine_Mirage'}, ...
             Mir{foc_keys, 'Ecol_Liquidation_Mirage'}, ...
             Mir{foc_keys, 'Sensor_Darkening_Mirage'}, ...
             Mir{foc_keys, 'Seed_Bank_Raid_Mirage'}];

% Panel B: Boolean 2^3 = 8 Attitude Lattice (idempotent active-ring gating guarantees non-degenerate 3D box):
masks_8x3 = [double(Cube.Enable_Time), double(Cube.Enable_Nature), double(Cube.Enable_Innov)];
xB = masks_8x3(:, 1) .* Cube.Delta_EffTime_HrWk;
yB = masks_8x3(:, 2) .* Cube.Delta_Nature_Idx;
zB = masks_8x3(:, 3) .* Cube.Delta_Innov_Pct;
pvB = Cube.ClosedLoop_PV25_BCurr;

% Indices of the 4-stage sequential waterfall [0,0,0] -> [1,0,0] -> [1,1,0] -> [1,1,1]:
[~, idx_s0] = ismember([0, 0, 0], masks_8x3, 'rows');
[~, idx_s1] = ismember([1, 0, 0], masks_8x3, 'rows');
[~, idx_s2] = ismember([1, 1, 0], masks_8x3, 'rows');
[~, idx_s3] = ismember([1, 1, 1], masks_8x3, 'rows');
wf_path_idx = [idx_s0; idx_s1; idx_s2; idx_s3];

csv_path = fullfile(OutputDir, sprintf('Table_PhasePortrait_FourRing_GimbalLock_%s.csv', AnchorTag));
if write_csv
    write_gimballock_csv(csv_path, foc_keys, xA, yA, zA, liftA, mir_flags);
end

Out = struct();
Out.Profile_ID         = Rep.Profile_ID;
Out.Jurisdiction       = Rep.Jurisdiction;
Out.Calibration_Anchor = AnchorTag;
Out.Report             = Rep;
Out.FocusKeys          = foc_keys;
Out.PanelA_XYZ         = [xA, yA, zA];
Out.PanelA_SchurLift   = liftA;
Out.PanelA_MirageFlags = mir_flags;
Out.PanelB_Masks_8x3   = masks_8x3;
Out.PanelB_XYZ         = [xB, yB, zB];
Out.PanelB_PV25        = pvB;
Out.Waterfall_Idx      = wf_path_idx;
Out.CSVPath            = csv_path;
Out.FigurePath         = '';

if compute_only
    return;
end

%% 2. Render A3 Landscape Dual 3D Orthographic Attitude Portrait
vis_mode = IGW_UI_Style('headless_vis');
if isfield(Opts, 'Visible') && strcmpi(Opts.Visible, 'on'), vis_mode = 'on'; end

fig = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('1+3+1 Gimbal-Lock Shadow & Boolean 8-Cube Attitude Portrait (%s)', AnchorTag), ...
    'Visible', vis_mode);

c_crimson = [0.78, 0.14, 0.18];
c_amber   = [0.86, 0.48, 0.04];
c_teal    = [0.00, 0.54, 0.44];
c_blue    = [0.14, 0.44, 0.76];
c_violet  = [0.46, 0.22, 0.68];
c_brick   = [0.64, 0.24, 0.16];
c_slate   = [0.26, 0.32, 0.40];

colsA = [ ...
    c_crimson; ... % [1] NIWA Cut (-C31)
    c_amber;   ... % [2] NIWA Zero-Cash Swap (-C31 + alpha*C08)
    c_blue;    ... % [3] NIWA Open (+C31)
    c_brick;   ... % [4] Cycleway Freeze (-C32)
    c_teal;    ... % [5] Paneke Poneke (+C32)
    c_violet;  ... % [6] Cycleways + Clubs (+C32 + C29)
    [0.58, 0.08, 0.26]]; % [7] Super-70 Austerity Trap

% Title banner
ax_hdr = axes('Parent', fig, 'Position', [0.04, 0.935, 0.92, 0.052], 'Visible', 'off');
text(ax_hdr, 0.50, 0.66, sprintf('1+3+1 Attitude Tomography: Mongean 1D Gimbal-Lock Shadows & Boolean 8-Cube Lattice (%s)', Rep.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 12.6, 'FontWeight', 'bold', ...
    'Color', [0.10, 0.15, 0.22], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.10, 'Observability Rank Collapse (ker O != {0}) Under 4-Year OBEGAL Cash Rules vs. Closed-Loop [Asset, Time, Nature, Innovation] Coupling', ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 9.3, ...
    'Color', [0.30, 0.36, 0.44], 'Interpreter', 'none');

% =========================================================================
% PANEL A (LEFT): MONGEAN 3D-TO-1D GIMBAL-LOCK PROJECTION SHADOW BOX
% =========================================================================
axA = axes('Parent', fig, 'Position', [0.058, 0.235, 0.415, 0.655], 'FontName', def_font);
hold(axA, 'on'); grid(axA, 'on'); box(axA, 'on');

x_spanA = max(1e-6, max([xA; 0]) - min([xA; 0]));
y_spanA = max(1e-6, max([yA; 0]) - min([yA; 0]));
z_spanA = max(1e-6, max([zA; 0]) - min([zA; 0]));

xlA     = [min([xA; 0]) - 0.18 * x_spanA, max([xA; 0]) + 0.20 * x_spanA];
y_railA = min([yA; 0]) - 0.24 * y_spanA;
ylA     = [y_railA, max([yA; 0]) + 0.20 * y_spanA];
z_flrA  = min([zA; 0]) - 0.20 * z_spanA;
zlA     = [z_flrA, max([zA; 0]) + 0.18 * z_spanA];

xlim(axA, xlA); ylim(axA, ylA); zlim(axA, zlA);
view(axA, -32, 22);

% Translucent Z = 0 Net-Worth Null-Plane & X = 0 Zero-Cash Gimbal Plane:
patch(axA, [xlA(1), xlA(2), xlA(2), xlA(1)], [ylA(1), ylA(1), ylA(2), ylA(2)], [0, 0, 0, 0], ...
    [0.86, 0.91, 0.96], 'EdgeColor', [0.55, 0.64, 0.74], 'LineStyle', '--', ...
    'FaceAlpha', 0.22, 'HandleVisibility', 'off');
patch(axA, [0, 0, 0, 0], [ylA(1), ylA(2), ylA(2), ylA(1)], [zlA(1), zlA(1), zlA(2), zlA(2)], ...
    [0.96, 0.93, 0.86], 'EdgeColor', [0.72, 0.62, 0.46], 'LineStyle', ':', ...
    'FaceAlpha', 0.16, 'HandleVisibility', 'off');

% Foreground 1D OBEGAL_4Yr Observation Rail along (X, y_railA, z_flrA):
plot3(axA, xlA, [y_railA, y_railA], [z_flrA, z_flrA], '-', ...
    'Color', [0.18, 0.22, 0.30], 'LineWidth', 2.6, 'HandleVisibility', 'off');
plot3(axA, 0, y_railA, z_flrA, '+', 'MarkerSize', 9.0, 'Color', 'k', ...
    'LineWidth', 1.6, 'HandleVisibility', 'off');
plot3(axA, 0, 0, 0, 'kp', 'MarkerSize', 9.0, 'MarkerFaceColor', 'w', ...
    'LineWidth', 1.3, 'HandleVisibility', 'off');
text(axA, 0, 0, 0.045 * diff(zlA), 'SS0 (0,0,0)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.8, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'Color', 'k');

% Mongean 3D state pins + floor/rail projection drop-curtains:
igw_plot_phase_portrait('mongean_drop_3d', axA, xA, yA, zA, y_railA, z_flrA, colsA);

% Staggered short badge tags on the 7 3D pins (zero multi-word pileups inside 3D volume):
dz_off = [ -0.060; -0.065;  0.055; -0.055;  0.055;  0.055; -0.060] * diff(zlA);
dx_off = [  0.030; -0.030; -0.025;  0.025; -0.025;  0.025;  0.030] * diff(xlA);
ha_3d  = {'left'; 'right'; 'right'; 'left'; 'right'; 'left'; 'left'};
for k = 1:numel(foc_keys)
    text(axA, xA(k) + dx_off(k), yA(k), zA(k) + dz_off(k), foc_tags{k}, ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
        'HorizontalAlignment', ha_3d{k}, 'Color', colsA(k, :), ...
        'BackgroundColor', 'w', 'EdgeColor', colsA(k, :), 'Margin', 1.2);
end

text(axA, xlA(1) + 0.04 * diff(xlA), y_railA, z_flrA + 0.045 * diff(zlA), ...
    '1D 4-Yr OBEGAL Cash Rail (Squares = Projected Shadows)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'Color', [0.18, 0.22, 0.30], 'BackgroundColor', [0.95, 0.96, 0.98], 'Margin', 1.4);

xlabel(axA, sprintf('1D Cash OBEGAL (4-Yr %s)', curr_lbl), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
ylabel(axA, 'Ring 2 Eff. Time (hr/wk)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
zlabel(axA, sprintf('4-Ring Closed-Loop PV25 (%s)', curr_lbl), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
title(axA, 'A. Mongean 3D->1D Gimbal-Lock Box: Zero-Cash & Austerity Mirages', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.0, 'FontWeight', 'bold');

% Dedicated key & Epistemic Nullspace (ker H = NaN) strip below Panel A (zero 3D occlusion):
axA_key = axes('Parent', fig, 'Position', [0.058, 0.048, 0.415, 0.135], 'Visible', 'off');
hold(axA_key, 'on'); xlim(axA_key, [0, 1]); ylim(axA_key, [0, 1]);
patch(axA_key, [0, 1, 1, 0], [0, 0, 1, 1], [0.98, 0.985, 0.995], ...
    'EdgeColor', [0.76, 0.80, 0.86], 'LineWidth', 0.9);

for k = 1:numel(foc_keys)
    col_idx = double(k > 4);
    row_idx = k - 4 * col_idx;
    xk0     = 0.022 + 0.505 * col_idx;
    yk0     = 0.90 - 0.185 * (row_idx - 1);
    plot(axA_key, xk0, yk0, 'o', 'MarkerSize', 5.8, ...
        'MarkerFaceColor', colsA(k, :), 'MarkerEdgeColor', 'k', 'LineWidth', 0.8);
    text(axA_key, xk0 + 0.022, yk0, ...
        sprintf('%s: Cash %+.2f | PV25 %+.1f %s', foc_short{k}, xA(k), zA(k), curr_lbl), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.6, 'FontWeight', 'bold', ...
        'Color', [0.14, 0.18, 0.24], 'VerticalAlignment', 'middle');
end
text(axA_key, 0.022, 0.12, ...
    'Epistemic Nullspace Guard: ker(H) = NaN (Tier-C cultural/community states throw ShadowPriceViolation vs. fake 1D CBAx pricing)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.5, 'FontWeight', 'bold', ...
    'Color', [0.46, 0.18, 0.18], 'VerticalAlignment', 'middle');

% =========================================================================
% PANEL B (RIGHT): ORTHOGRAPHIC 3D BOOLEAN 2^3 = 8 ATTITUDE LATTICE
% =========================================================================
axB = axes('Parent', fig, 'Position', [0.548, 0.235, 0.395, 0.655], 'FontName', def_font);
hold(axB, 'on'); grid(axB, 'on'); box(axB, 'on');

x_padB = 0.18 * max(1e-6, max(xB) - min(xB));
y_padB = 0.18 * max(1e-6, max(yB) - min(yB));
z_padB = 0.20 * max(1e-6, max(zB) - min(zB));
xlim(axB, [min(xB) - x_padB, max(xB) + x_padB]);
ylim(axB, [min(yB) - y_padB, max(yB) + y_padB]);
zlim(axB, [min(zB) - z_padB, max(zB) + z_padB]);
view(axB, -36, 24);

cmapB = [ ...
    0.34, 0.42, 0.54; ...
    0.16, 0.50, 0.76; ...
    0.06, 0.60, 0.46; ...
    0.46, 0.24, 0.68];
s_c = linspace(0, 1, size(cmapB, 1))';
s_q = linspace(0, 1, 64)';
colormap(axB, [interp1(s_c, cmapB(:,1), s_q), interp1(s_c, cmapB(:,2), s_q), interp1(s_c, cmapB(:,3), s_q)]);

igw_plot_phase_portrait('boolean_cube_3d', axB, masks_8x3, xB, yB, zB, pvB);

% Highlight 4-Stage Sequential Waterfall Spine [A] -> [A,T] -> [A,T,N] -> [A,T,N,I]:
xw = xB(wf_path_idx);
yw = yB(wf_path_idx);
zw = zB(wf_path_idx);
plot3(axB, xw, yw, zw, '-', 'Color', c_violet, 'LineWidth', 3.4, 'HandleVisibility', 'off');
plot3(axB, xw, yw, zw, 'o', 'MarkerSize', 8.8, 'MarkerFaceColor', 'w', ...
    'MarkerEdgeColor', c_violet, 'LineWidth', 1.8, 'HandleVisibility', 'off');

% Vertex callouts positioned outward from cube center (all 8 projected vertices cleanly separated at az=-36, el=24):
xc_mid = 0.5 * (min(xB) + max(xB));
yc_mid = 0.5 * (min(yB) + max(yB));
zc_mid = 0.5 * (min(zB) + max(zB));

for m = 1:size(masks_8x3, 1)
    sgn_z = 1.0;
    if zB(m) < zc_mid, sgn_z = -1.0; end
    ha_m = 'left';
    dx_m = 0.035 * max(1e-6, max(xB) - min(xB));
    if (xB(m) < xc_mid) && (yB(m) <= yc_mid)
        ha_m = 'right';
        dx_m = -dx_m;
    end
    dz_m = sgn_z * 0.065 * max(1e-6, max(zB) - min(zB));
    sig_str = char(Cube.Ring_Signature{m});
    is_wf   = any(wf_path_idx == m);
    ec_m    = [0.74, 0.78, 0.84];
    col_m   = c_slate;
    if is_wf
        ec_m  = c_violet;
        col_m = [0.28, 0.12, 0.46];
    end
    text(axB, xB(m) + dx_m, yB(m), zB(m) + dz_m, ...
        sprintf('%s\n%+.0f %s', sig_str, pvB(m), curr_lbl), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.8, 'FontWeight', 'bold', ...
        'HorizontalAlignment', ha_m, 'Color', col_m, ...
        'BackgroundColor', 'w', 'EdgeColor', ec_m, 'Margin', 1.3);
end

cb = colorbar(axB, 'Location', 'eastoutside');
ylabel(cb, sprintf('Closed-Loop PV25 (%s)', curr_lbl), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 8.2, 'FontWeight', 'bold');

xlabel(axB, 'Active Ring 2: Eff. Time (hr/wk)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
ylabel(axB, 'Active Ring 3: SEEA Nature Idx', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
zlabel(axB, 'Active Ring 4: Innov. Idea Flow (%)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
title(axB, 'B. Orthographic 2^3=8 Gimbal Lattice: [A] -> [A,T] -> [A,T,N] -> [A,T,N,I]', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.0, 'FontWeight', 'bold');

% Summary readout strip beneath Panel B (Schur Lift & Supermodular Synergies):
axB_key = axes('Parent', fig, 'Position', [0.548, 0.048, 0.415, 0.135], 'Visible', 'off');
hold(axB_key, 'on'); xlim(axB_key, [0, 1]); ylim(axB_key, [0, 1]);
patch(axB_key, [0, 1, 1, 0], [0, 0, 1, 1], [0.985, 0.98, 0.998], ...
    'EdgeColor', [0.78, 0.72, 0.88], 'LineWidth', 0.9);

pv_s0 = pvB(idx_s0);
pv_s1 = pvB(idx_s1);
pv_s2 = pvB(idx_s2);
pv_s3 = pvB(idx_s3);
tot_schur = pv_s3 - pv_s0;

text(axB_key, 0.025, 0.80, ...
    sprintf('Closed-Loop Waterfall (SS2 Stewardship): [A] %+.1f -> [A,T] %+.1f -> [A,T,N] %+.1f -> [A,T,N,I] %+.1f %s', ...
    pv_s0, pv_s1, pv_s2, pv_s3, curr_lbl), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.8, 'FontWeight', 'bold', ...
    'Color', [0.22, 0.12, 0.38]);
text(axB_key, 0.025, 0.48, ...
    sprintf('Total 3-Gimbal Schur Complement Lift ([A,T,N,I] - [A]): %+.1f %s   |   3-Ring Time x Nature x Innov Wedge: %+.2f%%', ...
    tot_schur, curr_lbl, Syn.ThreeRing_TimeNature_Innov_Wedge_Pct), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.8, 'FontWeight', 'bold', ...
    'Color', c_teal);
text(axB_key, 0.025, 0.16, ...
    sprintf('Cross-Ring Joint Production Wedge (+C32 Cycleways x +C29 Joiner Clubs): %+.2f hr/wk  (%+.2f %s PV25)', ...
    Syn.Cycleway_x_Clubs_EffTime_Wedge_HrWk, Syn.Cycleway_x_Clubs_PV25_Wedge_BCurr, curr_lbl), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.7, 'FontWeight', 'bold', ...
    'Color', c_blue);

png_path = fullfile(OutputDir, sprintf('Fig_PhasePortrait_FourRing_GimbalLock_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, png_path, 300);
fprintf('  -> Saved 1+3+1 Gimbal-Lock & Boolean 8-Cube Phase Portrait to: %s\n', png_path);

if strcmpi(vis_mode, 'off') && ishghandle(fig)
    close(fig);
end

Out.FigurePath = png_path;
end

function write_gimballock_csv(csv_path, keys, xA, yA, zA, liftA, mir4)
    fid = fopen(csv_path, 'w');
    if fid < 0
        error('Plot_PhasePortrait_FourRing_GimbalLock:CSVOpenFailed', 'Cannot open %s', csv_path);
    end
    cleaner = onCleanup(@() fclose(fid));
    fprintf(fid, ['Bundle_Key,OBEGAL_4Yr_BCurr,Delta_EffTime_HrWk,PV25_4Ring_Closed_BCurr,' ...
                  'Total_Schur_Lift_BCurr,Time_Strip_Mine_Mirage,Ecol_Liquidation_Mirage,' ...
                  'Sensor_Darkening_Mirage,Seed_Bank_Raid_Mirage\n']);
    for k = 1:numel(keys)
        fprintf(fid, '%s,%.6f,%.6f,%.6f,%.6f,%d,%d,%d,%d\n', ...
            keys{k}, xA(k), yA(k), zA(k), liftA(k), ...
            round(mir4(k, 1)), round(mir4(k, 2)), round(mir4(k, 3)), round(mir4(k, 4)));
    end
end
