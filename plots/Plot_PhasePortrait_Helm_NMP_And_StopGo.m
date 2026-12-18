function Out = Plot_PhasePortrait_Helm_NMP_And_StopGo(Params, Opts)
%% DUAL PHASE-SPACE PORTRAIT: NMP STERN-KICK, STOP-GO HYSTERESIS & BALANCE-SHEET ORBITS
% File: plots/Plot_PhasePortrait_Helm_NMP_And_StopGo.m
% Target Documents: Document 1H (§1.1, §7), Document 4 (§1.1-1.2), & Document 2E
% Layout ('A3_landscape', 1x2 Full 2026-2060 Horizon):
%   Panel A (Left) : Instantaneous Flow Phase Plane (1D Cash/SNA Radar vs. True Hull Heading)
%                    + Bottom 1D Gimbal-Lock Projection Strip + Upper-Q1 Stop-Go Zoom Inset
%   Panel B (Right): Cumulative Balance-Sheet Stock Plane (Int OBEGAL dt vs. Int True Net Flow dt)
%                    unifying all 4 breakevens (dY/dt=0 -> Y=0 -> dX/dt=0 -> X=0) on one orbit.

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

AnchorTag   = Params.Calibration_Anchor;
curr_sym_p  = Params.Currency_Symbol;
curr_unit_p = Params.Currency_Unit_Billions;
def_font    = get(0, 'DefaultAxesFontName');
if isempty(def_font), def_font = 'Helvetica'; end

write_csv    = ~isfield(Opts, 'Write_CSV') || logical(Opts.Write_CSV);
compute_only = isfield(Opts, 'ComputeOnly') && logical(Opts.ComputeOnly);

%% 1. Pure Upstream Routing (Zero Magic Economic Numbers)
H  = Compute_Helm_TrimTab_Ledger(Params, Opts);
AS = Compute_Public_Asset_Stewardship_Ledger(Params, struct('Verbose', false));

t_v  = H.t_rel(:);
yr_v = H.Years(:);

% Vectorized cumulative balance-sheet integrals anchored at t = 0 (BCurr stock change vs. SS0):
Cum_Cash_Reform_t = cumtrapz(t_v, H.OBEGAL_Reform_t(:));
Cum_True_Reform_t = cumtrapz(t_v, H.True_Net_Flow_t(:));
Cum_Cash_StopGo_t = cumtrapz(t_v, H.Radar_StopGo_t(:));
Cum_True_StopGo_t = cumtrapz(t_v, H.True_StopGo_t(:));
Cum_Cash_Fire_t   = cumtrapz(t_v, H.Radar_FireSale_t(:));
Cum_True_Fire_t   = cumtrapz(t_v, H.True_FireSale_t(:));

% Exact t=0-anchored nullcline crossings:
yr_radar_zero = find_stock_nullcline_crossing(t_v, H.Radar_Reform_t(:), 2.0, H.Yr_Cash_Breakeven);
yr_cum_true_0 = find_stock_nullcline_crossing(t_v, Cum_True_Reform_t, H.Yr_True_Breakeven, H.Yr_CumTrue_Zero);
yr_cum_cash_0 = find_stock_nullcline_crossing(t_v, Cum_Cash_Reform_t, H.Yr_Cash_Breakeven, H.Yr_CumCash_Zero);

% Exact interpolated coordinates at the 4 canonical breakeven milestones:
t_milestones = [H.Yr_True_Breakeven; yr_cum_true_0; H.Yr_Cash_Breakeven; yr_cum_cash_0];
X_flow_ms    = interp1(t_v, H.Radar_Reform_t(:), t_milestones, 'pchip');
Y_flow_ms    = interp1(t_v, H.True_Heading_t(:), t_milestones, 'pchip');
X_cum_ms     = interp1(t_v, Cum_Cash_Reform_t,   t_milestones, 'pchip');
Y_cum_ms     = interp1(t_v, Cum_True_Reform_t,   t_milestones, 'pchip');

csv_path = fullfile(OutputDir, sprintf('Table_PhasePortrait_Helm_NMP_And_StopGo_%s.csv', AnchorTag));
if write_csv
    write_helm_phase_csv(csv_path, yr_v, t_v, H, ...
        Cum_Cash_Reform_t, Cum_True_Reform_t, ...
        Cum_Cash_StopGo_t, Cum_True_StopGo_t, ...
        Cum_Cash_Fire_t,   Cum_True_Fire_t);
end

Out = struct();
Out.Profile_ID         = Params.Profile_ID;
Out.Calibration_Anchor = AnchorTag;
Out.Ledger             = H;
Out.Cum_Cash_Reform_t  = Cum_Cash_Reform_t;
Out.Cum_True_Reform_t  = Cum_True_Reform_t;
Out.Cum_Cash_StopGo_t  = Cum_Cash_StopGo_t;
Out.Cum_True_StopGo_t  = Cum_True_StopGo_t;
Out.Cum_Cash_Fire_t    = Cum_Cash_Fire_t;
Out.Cum_True_Fire_t    = Cum_True_Fire_t;
Out.Yr_Radar_Zero      = yr_radar_zero;
Out.Yr_CumTrue_Zero_T0 = yr_cum_true_0;
Out.Yr_CumCash_Zero_T0 = yr_cum_cash_0;
Out.Milestone_Years    = t_milestones;
Out.Milestone_Flow_XY  = [X_flow_ms, Y_flow_ms];
Out.Milestone_Cum_XY   = [X_cum_ms,  Y_cum_ms];
Out.CSVPath            = csv_path;
Out.FigurePath         = '';

if compute_only
    return;
end

%% 2. Render A3 Landscape Dual Phase-Space Portrait
vis_mode = IGW_UI_Style('headless_vis');
if isfield(Opts, 'Visible') && strcmpi(Opts.Visible, 'on'), vis_mode = 'on'; end

fig = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('Helm NMP & Stop-Go Phase-Space Portraits (%s)', AnchorTag), ...
    'Visible', vis_mode);

c_teal    = [0.00, 0.52, 0.42];
c_teal_dk = [0.00, 0.34, 0.28];
c_navy    = [0.10, 0.28, 0.58];
c_crimson = [0.78, 0.12, 0.16];
c_amber   = [0.85, 0.46, 0.02];
c_slate   = [0.28, 0.34, 0.42];

cmap_reform = [ ...
    0.04, 0.66, 0.48; ...
    0.00, 0.52, 0.44; ...
    0.05, 0.38, 0.54; ...
    0.10, 0.26, 0.60];

% Header banner
ax_hdr = axes('Parent', fig, 'Position', [0.04, 0.935, 0.92, 0.052], 'Visible', 'off');
text(ax_hdr, 0.50, 0.66, sprintf('Non-Minimum-Phase (NMP) Helm Portraits: Stern-Kick Excursion, Stop-Go Limit Cycles & Stock Solvency (%s)', Params.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 12.6, 'FontWeight', 'bold', ...
    'Color', [0.10, 0.15, 0.22], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.10, sprintf('MONIAC / 1+3+1 Control Topology (%d-%d): Why 1D Cash Rules Misread Productive Investment as Deficit Drift & Trigger Electoral Hysteresis', yr_v(1), yr_v(end)), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 9.3, ...
    'Color', [0.30, 0.36, 0.44], 'Interpreter', 'none');

posA = [0.058, 0.100, 0.415, 0.800];
posB = [0.548, 0.100, 0.415, 0.800];

% =========================================================================
% PANEL A (LEFT): INSTANTANEOUS FLOW PHASE PLANE + 1D GIMBAL-LOCK STRIP
% =========================================================================
axA = axes('Parent', fig, 'Position', posA, 'FontName', def_font);
hold(axA, 'on'); grid(axA, 'on'); box(axA, 'on');

xA_all  = [H.Radar_Reform_t(:); H.Radar_StopGo_t(:); H.Radar_FireSale_t(:)];
yA_all  = [H.True_Heading_t(:); H.True_StopGo_t(:); H.True_FireSale_t(:)];
xA_span = max(1e-6, max(xA_all) - min(xA_all));
yA_span = max(1e-6, max(yA_all) - min(yA_all));

xlA      = [min(xA_all) - 0.16 * xA_span, max(xA_all) + 0.14 * xA_span];
y_rail_A = min(yA_all) - 0.13 * yA_span;
band_h_A = 0.032 * yA_span;
ylA      = [y_rail_A - 1.75 * band_h_A, max(yA_all) + 0.14 * yA_span];
xlim(axA, xlA); ylim(axA, ylA);

igw_plot_phase_portrait('quadrant_basins', axA, xlA, [y_rail_A + 1.15 * band_h_A, ylA(2)], 0.0, 0.0, ...
    struct('FaceAlpha', 0.44));

% Quadrant watermarks positioned clear of NW legend (Q-II sits below NW legend, strictly left of X=0):
text(axA, xlA(1) + 0.018 * diff(xlA), ylA(2) - 0.165 * diff(ylA), ...
    sprintf('Q-II: NMP STERN-KICK\n(Cash Dip, Wealth Rising)'), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'Color', c_teal_dk, 'VerticalAlignment', 'top', 'Clipping', 'on');
text(axA, xlA(2) - 0.022 * diff(xlA), ylA(2) - 0.025 * diff(ylA), ...
    'Q-I: STRUCTURAL SOLVENCY HARVEST', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.3, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'Color', c_navy, 'VerticalAlignment', 'top', 'Clipping', 'on');
text(axA, xlA(1) + 0.022 * diff(xlA), y_rail_A + 1.45 * band_h_A, ...
    'Q-III / IV: ATTRITION & MONOPOLY REEF', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.1, 'FontWeight', 'bold', ...
    'Color', c_crimson, 'VerticalAlignment', 'bottom', 'Clipping', 'on');

% 1D Cash/Radar Gimbal-Lock Projection Strip at bottom of Panel A (Yr 3 comparison):
[~, idx_fire_pk] = max(H.Radar_FireSale_t(1:min(8, numel(t_v))));
idx_yr3 = find(t_v == 3, 1, 'first');
if isempty(idx_yr3), idx_yr3 = 4; end
x_proj3 = [H.Radar_Reform_t(idx_yr3); H.Radar_StopGo_t(idx_yr3); H.Radar_FireSale_t(idx_fire_pk)];
y_proj3 = [H.True_Heading_t(idx_yr3); H.True_StopGo_t(idx_yr3); H.True_FireSale_t(idx_fire_pk)];
c_proj3 = [c_teal; c_amber; c_crimson];

igw_plot_phase_portrait('projection_rail_1d', axA, xlA, y_rail_A, x_proj3, y_proj3, c_proj3, ...
    struct('BandHalfHeight', band_h_A, 'FontName', def_font, ...
           'RailLabel', '1D Short-Term Radar Shadow (Yr 3: Reform Looks Negative While Fire-Sale Looks Positive)'));

% Subtle zoom-source frame around the Stop-Go spiral near (0,0) + leader ray to upper-Q1 inset:
sg_box_x = [min(H.Radar_StopGo_t) - 1.0, max(H.Radar_StopGo_t) + 1.0];
sg_box_y = [min(H.True_StopGo_t)  - 1.5, max(H.True_StopGo_t)  + 1.8];
patch(axA, [sg_box_x(1), sg_box_x(2), sg_box_x(2), sg_box_x(1)], ...
           [sg_box_y(1), sg_box_y(1), sg_box_y(2), sg_box_y(2)], ...
    [1.00, 0.97, 0.88], 'EdgeColor', c_amber, 'LineStyle', ':', 'LineWidth', 1.1, ...
    'FaceAlpha', 0.25, 'HandleVisibility', 'off');

% Inset position in figure coords -> compute bottom-left corner in axA data coords for leader ray:
posA_in = [0.284, 0.470, 0.174, 0.255];
x_in_bl = xlA(1) + ((posA_in(1) - posA(1)) / posA(3)) * diff(xlA);
y_in_bl = ylA(1) + ((posA_in(2) - posA(2)) / posA(4)) * diff(ylA);
plot(axA, [sg_box_x(2), x_in_bl], [sg_box_y(2), y_in_bl], ':', ...
    'Color', c_amber, 'LineWidth', 1.15, 'HandleVisibility', 'off');

% Main Flow Trajectories + HG2 Time Ribbon + Aspect-Normalized Chevrons:
igw_plot_phase_portrait('ribbon_2d', axA, H.Radar_Reform_t, H.True_Heading_t, t_v, cmap_reform, ...
    struct('LineWidth', 3.4, 'EdgeAlpha', 0.95));
plot(axA, H.Radar_Reform_t,   H.True_Heading_t,  '-',  'Color', c_teal,    'LineWidth', 2.8);
plot(axA, H.Radar_StopGo_t,   H.True_StopGo_t,   '-.', 'Color', c_amber,   'LineWidth', 2.2);
plot(axA, H.Radar_FireSale_t, H.True_FireSale_t, '--', 'Color', c_crimson, 'LineWidth', 2.5);

igw_plot_phase_portrait('chevrons_2d', axA, H.Radar_Reform_t,   H.True_Heading_t,  [3; 9; 16; 24; 31], c_teal);
igw_plot_phase_portrait('chevrons_2d', axA, H.Radar_FireSale_t, H.True_FireSale_t, [2; 7; 18],         c_crimson);

% Waypoint beacons along productive reform orbit (using exact Radar=0 crossing on X=0 line):
t_wp_A = [0; 3; 8; yr_radar_zero; 24; 34];
bcA = igw_plot_phase_portrait('beacons_2d', axA, t_v, H.Radar_Reform_t, H.True_Heading_t, t_wp_A, c_teal);

% Strictly interior, non-clipping waypoint callouts with leader lines where needed:
% 1. Yr 0 (interior left of beacon 1):
text(axA, xlA(1) + 0.018 * diff(xlA), bcA.Y(1) + 0.025 * diff(ylA), sprintf('Yr 0 (%d)', yr_v(1)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'Color', c_teal_dk, ...
    'BackgroundColor', 'w', 'EdgeColor', [0.75, 0.88, 0.84], 'Margin', 1.4, 'Clipping', 'on');

% 2. Yr 3 Kick (placed just right of beacon 2 inside Q-II/Q-I pocket, zero left-spine clipping):
plot(axA, [bcA.X(2), bcA.X(2) + 0.032 * diff(xlA)], [bcA.Y(2), bcA.Y(2) + 0.015 * diff(ylA)], ...
    '-', 'Color', c_teal_dk, 'LineWidth', 0.85, 'HandleVisibility', 'off');
text(axA, bcA.X(2) + 0.035 * diff(xlA), bcA.Y(2) + 0.018 * diff(ylA), ...
    sprintf('Yr 3 Kick (%+.1fB, %+.0fB)', bcA.X(2), bcA.Y(2)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'Color', c_teal_dk, ...
    'BackgroundColor', 'w', 'EdgeColor', [0.75, 0.88, 0.84], 'Margin', 1.4, 'Clipping', 'on');

% 3. Yr 8 Panic End:
text(axA, bcA.X(3) + 0.022 * diff(xlA), bcA.Y(3) + 0.005 * diff(ylA), 'Yr 8 Panic End', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'Color', c_teal_dk, ...
    'BackgroundColor', 'w', 'EdgeColor', [0.75, 0.88, 0.84], 'Margin', 1.4, 'Clipping', 'on');

% 4. Radar = 0 nullcline crossing (sits directly on X = 0 vertical line, left of x_in_bl = +24.5):
text(axA, bcA.X(4) + 0.020 * diff(xlA), bcA.Y(4) - 0.018 * diff(ylA), ...
    sprintf('Yr %.1f Radar=0\n(OBEGAL=0 @ Yr %.1f)', yr_radar_zero, H.Yr_Cash_Breakeven), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.9, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'Color', c_teal_dk, ...
    'BackgroundColor', 'w', 'EdgeColor', [0.75, 0.88, 0.84], 'Margin', 1.4, 'Clipping', 'on');

% 5. Yr 24 (2050) & 6. Yr 34 (2060) anchored cleanly to the left of the upper teal curve:
text(axA, bcA.X(5) - 0.022 * diff(xlA), bcA.Y(5) + 0.012 * diff(ylA), 'Yr 24 (2050)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'Color', c_teal_dk, ...
    'BackgroundColor', 'w', 'EdgeColor', [0.75, 0.88, 0.84], 'Margin', 1.4, 'Clipping', 'on');
text(axA, bcA.X(6) - 0.024 * diff(xlA), bcA.Y(6) - 0.012 * diff(ylA), ...
    sprintf('Yr 34 (%+.0fB/yr)', bcA.Y(6)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.1, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'Color', c_teal_dk, ...
    'BackgroundColor', 'w', 'EdgeColor', [0.75, 0.88, 0.84], 'Margin', 1.5, 'Clipping', 'on');

% Fire-Sale peak mirage beacon (callout anchored below-left inside open Q-IV, zero right-spine clipping):
x_fpk = H.Radar_FireSale_t(idx_fire_pk);
y_fpk = H.True_FireSale_t(idx_fire_pk);
plot(axA, x_fpk, y_fpk, 's', 'MarkerSize', 7.0, ...
    'MarkerFaceColor', c_crimson, 'MarkerEdgeColor', 'w', 'LineWidth', 1.2, 'HandleVisibility', 'off');
plot(axA, [x_fpk, x_fpk - 0.025 * diff(xlA)], [y_fpk, y_fpk - 0.085 * diff(ylA)], ...
    '-', 'Color', c_crimson, 'LineWidth', 0.95, 'HandleVisibility', 'off');
text(axA, x_fpk + 0.015 * diff(xlA), y_fpk - 0.115 * diff(ylA), ...
    sprintf('Asset Fire-Sale Mirage (+%s%.1fB Cash\n-> %+.0fB/yr Monopoly Reef Decay)', ...
    curr_sym_p, AS.SummaryTable.Crown_Cash_Yr0to3_BNZD(2), H.True_FireSale_t(end)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'Color', c_crimson, ...
    'BackgroundColor', 'w', 'EdgeColor', [0.92, 0.72, 0.72], 'Margin', 1.8, 'Clipping', 'on');

itemsA = { ...
    '-',  c_teal,    2.8, 'o',    'Trim-Tabbed Reform Hull (Yrs 0-34)'; ...
    '-.', c_amber,   2.2, 'none', '6-Yr Electoral Stop-Go Hysteresis'; ...
    '--', c_crimson, 2.5, 's',    'Asset Fire-Sale -> Monopoly Reef'};
metaA = igw_smart_incanvas_legend(axA, itemsA, struct('FontSize', 7.0, ...
    'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));

xlabel(axA, sprintf('1D Short-Term Radar: Cash OBEGAL + Firefighting SNA Impulse (%s/yr)', curr_unit_p), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(axA, sprintf('True Intergenerational Hull Heading: Waring ΔY_AW + FX + Turnaround (%s/yr)', curr_unit_p), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold');
title(axA, 'A. Flow Phase Plane & 1D Radar Shadow: NMP Stern-Kick vs. Stop-Go & Fire-Sale', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

% --- HG2 Zoom Inset Mounted in Wide-Open Upper-Right Pocket of Quadrant I ---
axA_in = axes('Parent', fig, 'Position', posA_in, ...
    'FontName', def_font, 'FontSize', 6.8, 'Color', [1.00, 0.99, 0.96]);
hold(axA_in, 'on'); grid(axA_in, 'on'); box(axA_in, 'on');

xl_in = [min(H.Radar_StopGo_t) - 1.5, max(H.Radar_StopGo_t) + 1.8];
yl_in = [min(H.True_StopGo_t)  - 2.8, max(H.True_StopGo_t)  + 3.4];
xlim(axA_in, xl_in); ylim(axA_in, yl_in);

plot(axA_in, xl_in, [0, 0], 'k--', 'LineWidth', 0.85, 'HandleVisibility', 'off');
plot(axA_in, [0, 0], yl_in, 'k--', 'LineWidth', 0.85, 'HandleVisibility', 'off');
patch(axA_in, H.Radar_StopGo_t(1:13), H.True_StopGo_t(1:13), [0.98, 0.82, 0.35], ...
    'EdgeColor', 'none', 'FaceAlpha', 0.25, 'HandleVisibility', 'off');
plot(axA_in, H.Radar_StopGo_t, H.True_StopGo_t, '-', 'Color', c_amber, 'LineWidth', 2.0);
igw_plot_phase_portrait('chevrons_2d', axA_in, H.Radar_StopGo_t, H.True_StopGo_t, [3; 9; 15; 21; 28], c_amber, ...
    struct('LengthFrac', 0.048, 'HalfWidthFrac', 0.024));
plot(axA_in, H.Radar_StopGo_t([1, 7, 35]), H.True_StopGo_t([1, 7, 35]), 'o', ...
    'MarkerSize', 4.8, 'MarkerFaceColor', 'w', 'MarkerEdgeColor', c_amber, 'LineWidth', 1.2);

text(axA_in, H.Radar_StopGo_t(7) - 0.3, H.True_StopGo_t(7) + 0.075 * diff(yl_in), 'Yr 6 Repeal Peak', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.4, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'Color', [0.55, 0.28, 0.00], 'BackgroundColor', [1.00, 0.99, 0.96], 'Margin', 0.6);
text(axA_in, H.Radar_StopGo_t(end) - 0.4, H.True_StopGo_t(end) - 0.085 * diff(yl_in), 'Yr 34 Attrition Drift', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.4, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'Color', c_crimson, 'BackgroundColor', [1.00, 0.99, 0.96], 'Margin', 0.6);
title(axA_in, 'Zoom: 3-Cycle Stop-Go Spiral (0,0)', 'Interpreter', 'none', ...
    'FontName', def_font, 'FontSize', 7.2, 'FontWeight', 'bold', 'Color', [0.48, 0.25, 0.02]);

% =========================================================================
% PANEL B (RIGHT): CUMULATIVE BALANCE-SHEET STOCK PLANE (4 BREAKEVENS)
% =========================================================================
axB = axes('Parent', fig, 'Position', posB, 'FontName', def_font);
hold(axB, 'on'); grid(axB, 'on'); box(axB, 'on');

xB_all  = [Cum_Cash_Reform_t; Cum_Cash_StopGo_t; Cum_Cash_Fire_t];
yB_all  = [Cum_True_Reform_t; Cum_True_StopGo_t; Cum_True_Fire_t];
xB_span = max(1e-6, max(xB_all) - min(xB_all));
yB_span = max(1e-6, max(yB_all) - min(yB_all));

xlB = [min(xB_all) - 0.22 * xB_span, max(xB_all) + 0.16 * xB_span];
ylB = [min(yB_all) - 0.10 * yB_span, max(yB_all) + 0.12 * yB_span];
xlim(axB, xlB); ylim(axB, ylB);

igw_plot_phase_portrait('quadrant_basins', axB, xlB, ylB, 0.0, 0.0, struct('FaceAlpha', 0.44));

% Top watermarks completely clear because Panel B legend is locked into open Southeast (Q-IV):
text(axB, xlB(1) + 0.020 * diff(xlB), ylB(2) - 0.025 * diff(ylB), ...
    sprintf('Q-II: MIRROR-INVESTMENT J-CURVE\n(Debt Peak Before Payback)'), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.1, 'FontWeight', 'bold', ...
    'Color', c_teal_dk, 'VerticalAlignment', 'top', 'Clipping', 'on');
text(axB, xlB(2) - 0.022 * diff(xlB), ylB(2) - 0.025 * diff(ylB), ...
    'Q-I: NET CROWN DEBT REPAID + COMPOUNDING WEALTH', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.2, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'Color', c_navy, 'VerticalAlignment', 'top', 'Clipping', 'on');
text(axB, xlB(1) + 0.020 * diff(xlB), ylB(1) + 0.022 * diff(ylB), ...
    'Q-III: CUMULATIVE SOCIETAL BALANCE-SHEET LOSS', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.1, 'FontWeight', 'bold', ...
    'Color', c_crimson, 'VerticalAlignment', 'bottom', 'Clipping', 'on');

% Stock Trajectories + HG2 Ribbon + Directional Chevrons:
igw_plot_phase_portrait('ribbon_2d', axB, Cum_Cash_Reform_t, Cum_True_Reform_t, t_v, cmap_reform, ...
    struct('LineWidth', 3.4, 'EdgeAlpha', 0.95));
plot(axB, Cum_Cash_Reform_t, Cum_True_Reform_t, '-',  'Color', c_teal,    'LineWidth', 2.8);
plot(axB, Cum_Cash_StopGo_t, Cum_True_StopGo_t, '-.', 'Color', c_amber,   'LineWidth', 2.3);
plot(axB, Cum_Cash_Fire_t,   Cum_True_Fire_t,   '--', 'Color', c_crimson, 'LineWidth', 2.5);

igw_plot_phase_portrait('chevrons_2d', axB, Cum_Cash_Reform_t, Cum_True_Reform_t, [6; 13; 20; 27; 32], c_teal);
igw_plot_phase_portrait('chevrons_2d', axB, Cum_Cash_Fire_t,   Cum_True_Fire_t,   [5; 15; 26],         c_crimson);

% Tangent guide bars at the 2 flow-extremum turning points (dY/dt=0 and dX/dt=0):
tan_dx = 0.045 * diff(xlB);
tan_dy = 0.045 * diff(ylB);
plot(axB, [X_cum_ms(1) - tan_dx, X_cum_ms(1) + tan_dx], [Y_cum_ms(1), Y_cum_ms(1)], ...
    '-', 'Color', c_navy, 'LineWidth', 1.5, 'HandleVisibility', 'off');
plot(axB, [X_cum_ms(3), X_cum_ms(3)], [Y_cum_ms(3) - tan_dy, Y_cum_ms(3) + tan_dy], ...
    '-', 'Color', c_navy, 'LineWidth', 1.5, 'HandleVisibility', 'off');

% Mark all 4 Exact Breakeven Milestones + Terminal Year 34:
plot(axB, X_cum_ms, Y_cum_ms, 'o', 'MarkerSize', 7.4, ...
    'MarkerFaceColor', [0.98, 0.84, 0.16], 'MarkerEdgeColor', 'k', ...
    'LineWidth', 1.3, 'HandleVisibility', 'off');
plot(axB, Cum_Cash_Reform_t(end), Cum_True_Reform_t(end), 'p', 'MarkerSize', 9.2, ...
    'MarkerFaceColor', c_teal, 'MarkerEdgeColor', 'w', 'LineWidth', 1.2, 'HandleVisibility', 'off');

ms_Text = { ...
    sprintf('1. Yr %.1f: True Flow Breakeven (dY/dt = 0)', t_milestones(1)); ...
    sprintf('2. Yr %.1f: Cum True Wealth > 0 (Y = 0)',     t_milestones(2)); ...
    sprintf('3. Yr %.1f: Max Cash J-Depth (%+.0fB, dX/dt = 0)', t_milestones(3), X_cum_ms(3)); ...
    sprintf('4. Yr %.1f: Cum Cash Seed Repaid (X = 0)',    t_milestones(4))};
dx_ms = [ 0.055;  0.145;  0.040;  0.040] * diff(xlB);
dy_ms = [-0.085; -0.038;  0.015; -0.022] * diff(ylB);

for m = 1:4
    plot(axB, [X_cum_ms(m), X_cum_ms(m) + 0.88 * dx_ms(m)], ...
              [Y_cum_ms(m), Y_cum_ms(m) + 0.88 * dy_ms(m)], '-', ...
        'Color', c_slate, 'LineWidth', 0.9, 'HandleVisibility', 'off');
    text(axB, X_cum_ms(m) + dx_ms(m), Y_cum_ms(m) + dy_ms(m), ms_Text{m}, ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.1, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'left', 'Color', [0.10, 0.22, 0.44], ...
        'BackgroundColor', 'w', 'EdgeColor', c_navy, 'Margin', 1.6, 'Clipping', 'on');
end

plot(axB, [Cum_Cash_Reform_t(end), Cum_Cash_Reform_t(end) - 0.035 * diff(xlB)], ...
          [Cum_True_Reform_t(end), Cum_True_Reform_t(end) - 0.035 * diff(ylB)], ...
    '-', 'Color', c_teal_dk, 'LineWidth', 0.9, 'HandleVisibility', 'off');
text(axB, Cum_Cash_Reform_t(end) - 0.040 * diff(xlB), Cum_True_Reform_t(end) - 0.045 * diff(ylB), ...
    sprintf('Yr 34 (%d):\nCum Cash %+.0fB\nCum True %+.0fB', ...
    yr_v(end), Cum_Cash_Reform_t(end), Cum_True_Reform_t(end)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.2, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'Color', c_teal_dk, ...
    'BackgroundColor', 'w', 'EdgeColor', c_teal, 'Margin', 1.8, 'Clipping', 'on');

fs_align = 'left';
fs_dx    = 0.022 * diff(xlB);
if Cum_Cash_Fire_t(end) > mean(xlB)
    fs_align = 'right';
    fs_dx    = -0.022 * diff(xlB);
end
text(axB, Cum_Cash_Fire_t(end) + fs_dx, Cum_True_Fire_t(end) + 0.025 * diff(ylB), ...
    sprintf('Yr 34 Fire-Sale Loss:\n(%+.0fB Radar, %+.0fB Wealth)', ...
    Cum_Cash_Fire_t(end), Cum_True_Fire_t(end)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'HorizontalAlignment', fs_align, 'Color', c_crimson, ...
    'BackgroundColor', 'w', 'EdgeColor', [0.92, 0.72, 0.72], 'Margin', 1.6, 'Clipping', 'on');

itemsB = { ...
    '-',  c_teal,    2.8, 'o',    'Cumulative Reform Balance Sheet (4 Milestones)'; ...
    '-.', c_amber,   2.3, 'none', 'Cumulative Stop-Go Friction Drift'; ...
    '--', c_crimson, 2.5, 'none', 'Cumulative Fire-Sale & Deferred Renewals'};
metaB = igw_smart_incanvas_legend(axB, itemsB, struct('FontSize', 7.0, ...
    'PreferLocs', {{'southeast'}}, 'AutoExpandY', false));

xlabel(axB, sprintf('Cumulative Crown Cash OBEGAL Integral ∫ OBEGAL dt (%s)', curr_unit_p), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(axB, sprintf('Cumulative Societal Net Worth Integral ∫ True Net Flow dt (%s)', curr_unit_p), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold');
title(axB, 'B. Integrated Stock Phase Plane: All Four Flow & Cumulative Breakevens on One Orbit', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

png_path = fullfile(OutputDir, sprintf('Fig_PhasePortrait_Helm_NMP_And_StopGo_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, png_path, 300);
fprintf('  -> Saved Helm NMP & Stop-Go Dual Phase-Space Portrait to: %s\n', png_path);

if strcmpi(vis_mode, 'off') && ishghandle(fig)
    close(fig);
end

Out.FigurePath = png_path;
Out.LegendMeta = [metaA, metaB];
end

function yr_z = find_stock_nullcline_crossing(t_v, y_v, t_after, fallback_yr)
    m   = t_v >= max(1.0, floor(t_after));
    tm  = t_v(m);
    ym  = y_v(m);
    idx = find(ym(1:end-1) < 0.0 & ym(2:end) >= 0.0, 1, 'first');
    if isempty(idx)
        yr_z = fallback_yr;
    else
        w    = (0.0 - ym(idx)) / max(1e-9, ym(idx + 1) - ym(idx));
        yr_z = tm(idx) + w * (tm(idx + 1) - tm(idx));
    end
end

function write_helm_phase_csv(csv_path, yr_v, t_v, H, cc_ref, ct_ref, cc_sg, ct_sg, cc_fs, ct_fs)
    fid = fopen(csv_path, 'w');
    if fid < 0
        error('Plot_PhasePortrait_Helm_NMP_And_StopGo:CSVOpenFailed', 'Cannot open %s', csv_path);
    end
    cleaner = onCleanup(@() fclose(fid));
    fprintf(fid, ['Year,t_rel,Radar_Reform_BCurrYr,True_Heading_BCurrYr,' ...
                  'Radar_StopGo_BCurrYr,True_StopGo_BCurrYr,' ...
                  'Radar_FireSale_BCurrYr,True_FireSale_BCurrYr,' ...
                  'Cum_Cash_Reform_BCurr,Cum_True_Reform_BCurr,' ...
                  'Cum_Cash_StopGo_BCurr,Cum_True_StopGo_BCurr,' ...
                  'Cum_Cash_FireSale_BCurr,Cum_True_FireSale_BCurr\n']);
    M = [yr_v(:), t_v(:), ...
         H.Radar_Reform_t(:),   H.True_Heading_t(:), ...
         H.Radar_StopGo_t(:),   H.True_StopGo_t(:), ...
         H.Radar_FireSale_t(:), H.True_FireSale_t(:), ...
         cc_ref(:), ct_ref(:), cc_sg(:), ct_sg(:), cc_fs(:), ct_fs(:)];
    fprintf(fid, '%d,%.1f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f\n', M');
end
