function Out = Plot_Defense_DualUse_And_Sequencing(Params, Opts)
%% PLOT_DEFENSE_DUALUSE_AND_SEQUENCING
% File: plots/Plot_Defense_DualUse_And_Sequencing.m
% Unified 4-Up Counter-Clockwise Visualizer (NW -> SW -> SE -> NE) for S5 <-> Ring 4:
%   - Panel A (NW): 5-Sector S5 & Ring 4 Outlay Split (Offshore FX Leakage vs. Onshore Ops
%                   vs. Dual-Use R&D Recycling + Public Science Bench) Across 6 Configurations
%   - Panel C (SW): Cohen-Levinthal Absorptive Retention Frontier theta_dom(Phi_bench) —
%                   Why Onshore Dual-Use Procurement Requires Upstream C21+C22+C31 Capacity
%   - Panel D (SE): Non-Commutative Sequencing Trajectories ([D_C33, S_C21_22_31] ~= 0) —
%                   Hardware First (Order A) vs. Telemetry & Bench First (Order B) to the
%                   Exact Same 3.0% Security + Science Target (2026-2068)
%   - Panel B (NE): Assembled Strategic, External-Balance (NFA/GDP) & Welfare Synthesis
%                   (NZ_Dunedin1972 vs. FI_FBC1987 Twin)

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
AnchorTag = Params.Calibration_Anchor;
layout_m  = lower(strtrim(char(get_opt_local(Opts, 'Layout', '4up'))));

Led = Compute_Defense_DualUse_And_Sequencing_Ledger(Params, ...
    struct('OutputDir', OutputDir, 'SaveCSV', true, ...
           'Enable_NDC', isfield(Opts, 'Enable_NDC') && logical(Opts.Enable_NDC)));

if strcmp(layout_m, '2up_top')
    png_path = fullfile(OutputDir, sprintf('Fig_Defense_DualUse_Split_2Up_%s.png', AnchorTag));
elseif strcmp(layout_m, '2up_bottom')
    png_path = fullfile(OutputDir, sprintf('Fig_Defense_NonCommutative_Sequencing_2Up_%s.png', AnchorTag));
else
    png_path = fullfile(OutputDir, sprintf('Fig_Defense_DualUse_And_Sequencing_%s.png', AnchorTag));
end

compute_only = isfield(Opts, 'ComputeOnly') && logical(Opts.ComputeOnly);
if compute_only
    Out = struct('Ledger', Led, 'FigurePNG', png_path);
    return;
end

%% Render Counter-Clockwise Publication Canvas
vis_m   = IGW_UI_Style('headless_vis');
font_nm = 'Helvetica';

if strcmp(layout_m, '4up')
    fig_w = 1940; fig_h = 1560;
    pos_hdr = [0.03, 0.946, 0.94, 0.045];
    pos_A   = [0.058, 0.588, 0.418, 0.312];
    pos_B   = [0.548, 0.588, 0.422, 0.312];
    pos_C   = [0.058, 0.092, 0.418, 0.332];
    pos_D   = [0.548, 0.092, 0.422, 0.332];
else
    fig_w = 1860; fig_h = 940;
    pos_hdr = [0.03, 0.918, 0.94, 0.068];
    pos_A   = [0.055, 0.195, 0.425, 0.630];
    pos_B   = [0.545, 0.195, 0.425, 0.630];
    pos_C   = [0.055, 0.195, 0.425, 0.630];
    pos_D   = [0.545, 0.195, 0.425, 0.630];
end

fig = figure('Visible', vis_m, 'Color', 'w', ...
    'Units', 'pixels', 'Position', [25, 25, fig_w, fig_h], ...
    'PaperUnits', 'inches', 'PaperSize', [fig_w/100, fig_h/100], 'PaperPosition', [0, 0, fig_w/100, fig_h/100]);

ax_hdr = axes('Parent', fig, 'Position', pos_hdr, 'Visible', 'off');
hdr_main = sprintf('5-Sector Sovereign Security Split, Absorptive Dual-Use Retention & Non-Commutative Sequencing (%s)', Params.Profile_ID);
hdr_sub  = 'Read Counter-Clockwise: [A] S5 & R&D Flow Split (NW) -> [C] Absorptive Retention Curve (SW) -> [D] Non-Commutative Paths (SE) -> [B] NZ vs. FI Synthesis (NE)';
text(ax_hdr, 0.50, 0.68, hdr_main, 'HorizontalAlignment', 'center', 'FontName', font_nm, ...
    'FontSize', 13.1, 'FontWeight', 'bold', 'Color', [0.09, 0.14, 0.20], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.14, hdr_sub, 'HorizontalAlignment', 'center', 'FontName', font_nm, ...
    'FontSize', 8.9, 'Color', [0.28, 0.35, 0.44], 'Interpreter', 'none');

if strcmp(layout_m, '4up') || strcmp(layout_m, '2up_top')
    render_panel_A_flow_split(fig, pos_A, Led, font_nm);
    render_panel_B_synthesis(fig, pos_B, Led, font_nm);
end
if strcmp(layout_m, '4up') || strcmp(layout_m, '2up_bottom')
    render_panel_C_retention_curve(fig, pos_C, Led, font_nm);
    render_panel_D_commutator_paths(fig, pos_D, Led, font_nm);
end

if strcmp(layout_m, '4up')
    ax_cue = axes('Parent', fig, 'Position', [0, 0, 1, 1], 'Visible', 'off');
    xlim(ax_cue, [0, 1]); ylim(ax_cue, [0, 1]);
    text(ax_cue, 0.267, 0.486, 'v  1. Why Dual-Use Retention Depends on R&D Bench (NW -> SW)  v', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'FontName', font_nm, ...
        'FontSize', 8.1, 'FontWeight', 'bold', 'Color', [0.14, 0.36, 0.56], 'Interpreter', 'none');
    text(ax_cue, 0.502, 0.258, '2. Sequence ->', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Rotation', 90, 'FontName', font_nm, ...
        'FontSize', 8.1, 'FontWeight', 'bold', 'Color', [0.08, 0.44, 0.32], 'Interpreter', 'none');
    text(ax_cue, 0.758, 0.486, '^  3. Compare Cumulative NZ & FI Solvency Outcomes (SE -> NE)  ^', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'FontName', font_nm, ...
        'FontSize', 8.0, 'FontWeight', 'bold', 'Color', [0.36, 0.18, 0.56], 'Interpreter', 'none');
end

IGW_UI_Style('export_png', fig, png_path, 220);
if strcmpi(vis_m, 'off'), close(fig); end

Out = struct('Ledger', Led, 'FigurePNG', png_path);
end

%% ========================================================================
%  PANEL A (NW): 5-SECTOR S5 & RING 4 FLOW SPLIT (BO-P LEAK VS ONSHORE LOOP)
%  ========================================================================
function render_panel_A_flow_split(fig, pos_ax, Led, font_nm)
SP   = Led.Split_Active;
TS   = SP.Table;
curr = Led.Currency_ISO;

c_leak = [0.78, 0.22, 0.20]; % Below 0: Offshore BoP FX Leakage (-BCurr/yr)
c_ops  = [0.46, 0.56, 0.66]; % Above 0: Onshore Civil/Operational Base
c_dual = [0.08, 0.60, 0.52]; % Above 0: Onshore Dual-Use S5<->S2 R&D Co-Production
c_pub  = [0.46, 0.28, 0.72]; % Above 0: Civilian Public R&D & Telemetry Bench (C21/22/31)

axA = axes('Parent', fig, 'Position', pos_ax);
hold(axA, 'on'); box(axA, 'on'); grid(axA, 'on');

nC    = height(TS);
x_vec = (1:nC)';
bw    = 0.52;

v_leak = -TS.Offshore_FX_Leak_BCurrYr; % Plotted downward as external BoP FX drain!
v_ops  = TS.Onshore_Ops_BCurrYr;
v_dual = TS.DualUse_RD_BCurrYr;
v_pub  = TS.Public_SciTelemetry_BCurrYr;
top_v  = v_ops + v_dual + v_pub;

ylA   = [min(-20.2, min(v_leak) * 1.88), max(16.4, max(top_v) * 1.52)];
spanA = diff(ylA);

set(axA, 'XLim', [0.35, nC + 0.65], 'YLim', ylA, 'XTick', x_vec, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.0);
plot(axA, [0.35, nC + 0.65], [0, 0], '-', 'Color', [0.16, 0.20, 0.24], 'LineWidth', 1.05);

% Upward onshore capability & R&D stack
draw_span_bars(axA, x_vec, zeros(nC, 1),     v_ops,          bw, c_ops,  0.92, false);
draw_span_bars(axA, x_vec, v_ops,            v_ops + v_dual, bw, c_dual, 0.93, false);
draw_span_bars(axA, x_vec, v_ops + v_dual,   top_v,          bw, c_pub,  0.91, false);

% Downward offshore FX import leakage
draw_span_bars(axA, x_vec, zeros(nC, 1), v_leak, bw, c_leak, 0.88, true);

dy = 0.016 * spanA;
for i = 1:nC
    text(axA, i, top_v(i) + dy, sprintf('GERD %.2f%%\n(Onshore %.0f%%)', TS.GERD_Sat_PctGDP(i), TS.Onshore_Share_Pct(i)), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
        'FontName', font_nm, 'FontSize', 6.8, 'FontWeight', 'bold', ...
        'Color', [0.14, 0.22, 0.34], 'Interpreter', 'none');
    text(axA, i, v_leak(i) - dy, sprintf('%.1fB %s\nFX Leak', v_leak(i), curr), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
        'FontName', font_nm, 'FontSize', 6.8, 'FontWeight', 'bold', ...
        'Color', [0.58, 0.10, 0.12], 'Interpreter', 'none');
end

% Legend in Top-Left Empty Sky (above short x=1..3 onshore stacks)
legA_cols = {c_pub, c_dual, c_ops, c_leak};
legA_lbls = { ...
    'Civilian Public R&D & Telemetry Bench (C21, C22, C31)', ...
    'Onshore Dual-Use S5<->S2 R&D Co-Production (Maritime/ISR/Cyber)', ...
    'Onshore S5 Operational & Civil-Resilience Base', ...
    'Offshore Kinetic Import FX Leakage (-BCurr/yr Current Account Drain)'};
auto_legend_box(axA, 0.46, ylA(2) - 0.025 * spanA, legA_cols, legA_lbls, font_nm, 6.8, ...
    [true, true, true, true], [false, false, false, true]);

% Callout seated strictly in open lane under short FX bars Col 5 & Col 6 (comparing Col 3 vs Col 6!)
leak_no_bench = TS{'P5_DualUse_NoBench',     'Offshore_FX_Leak_BCurrYr'};
leak_coupled  = TS{'P6_Coupled_DualUse_3Pct','Offshore_FX_Leak_BCurrYr'};
gerd_coupled  = TS{'P6_Coupled_DualUse_3Pct','GERD_Sat_PctGDP'};
c_split = sprintf(['Piecewise Fit (Col 3 vs. Col 6):\n' ...
                   '"Dual-use" without R&D bench (Col 3) still\n' ...
                   'leaks %.1fB/yr; adding C21+22+31 bench (Col 6)\n' ...
                   'cuts FX leak to %.1fB & lifts GERD to %.2f%%'], ...
                   leak_no_bench, leak_coupled, gerd_coupled);
y_lbl_floor_56 = min(v_leak(5:6)) - 0.105 * spanA; % strictly below '-5.0B NZD FX Leak' text!
yc_box_A       = 0.5 * (ylA(1) + 0.03 * spanA + y_lbl_floor_56);
BS = auto_callout_box(axA, 5.18, yc_box_A, c_split, ...
    [0.95, 0.99, 0.98], [0.08, 0.56, 0.48], [0.06, 0.30, 0.26], font_nm, 6.6);
plot(axA, [BS.xc + 0.55, 6.0 + 0.18], [BS.y1, v_leak(6) - 0.092 * spanA], '-', 'Color', [0.08, 0.56, 0.48], 'LineWidth', 0.95);

ylabel(axA, sprintf('Annual Onshore Recycling (+) vs. FX Leak (-) [B%s/yr]', curr), ...
    'FontName', font_nm, 'FontSize', 8.6, 'FontWeight', 'bold');
title(axA, sprintf('Panel A (NW): 5-Sector S5 & Ring 4 Outlay Decomposition\nHow Bench Capacity Converts 3.0%% Security Outlays From FX Drain Into Domestic R&D'), ...
    'FontName', font_nm, 'FontSize', 8.9, 'FontWeight', 'bold', 'Interpreter', 'none');
draw_angled_labels(axA, x_vec, SP.Labels, ylA, 26, font_nm, 7.3);
end

%% ========================================================================
%  PANEL C (SW): COHEN-LEVINTHAL ABSORPTIVE DUAL-USE RETENTION FRONTIER
%  ========================================================================
function render_panel_C_retention_curve(fig, pos_ax, Led, font_nm)
RC  = Led.Retention_Curve;
SNZ = Led.Split_NZ.Table;
SFI = Led.Split_FI.Table;

c_nz = [0.06, 0.56, 0.52];
c_fi = [0.16, 0.38, 0.72];

axC = axes('Parent', fig, 'Position', pos_ax);
hold(axC, 'on'); box(axC, 'on'); grid(axC, 'on');

ylC = [5.0, 86.0];
set(axC, 'XLim', [0.46, 1.70], 'YLim', ylC, 'FontName', font_nm, 'FontSize', 8.1);

% Shade "Turnkey Import Trap Zone" on left (Phi_bench < 0.93)
patch(axC, [0.465, 0.93, 0.93, 0.465], [5.5, 5.5, 64.0, 64.0], [0.99, 0.95, 0.95], ...
    'FaceAlpha', 0.75, 'EdgeColor', 'none');
plot(axC, [1.00, 1.00], ylC, ':', 'Color', [0.45, 0.50, 0.56], 'LineWidth', 1.05);

plot(axC, RC.Phi_Bench_Grid, RC.Theta_Onshore_NZ_Pct, '-',  'Color', c_nz, 'LineWidth', 2.35);
plot(axC, RC.Phi_Bench_Grid, RC.Theta_Onshore_FI_Pct, '--', 'Color', c_fi, 'LineWidth', 2.35);

% Plot empirical state markers: [Cut Bench, SS0 Baseline, Full C21+C22+C31 Bench]
pts_nz_x = [SNZ.Ring4_Bench_Phi(2); 1.00; SNZ.Ring4_Bench_Phi(6)];
pts_nz_y = 100.0 * compute_ret_local(pts_nz_x, Led.Split_NZ.Sigma_Imp_SS0);
pts_fi_x = [SFI.Ring4_Bench_Phi(2); 1.00; SFI.Ring4_Bench_Phi(6)];
pts_fi_y = 100.0 * compute_ret_local(pts_fi_x, Led.Split_FI.Sigma_Imp_SS0);

plot(axC, pts_nz_x, pts_nz_y, 'o', 'MarkerSize', 7.2, 'MarkerFaceColor', c_nz, 'MarkerEdgeColor', 'w', 'LineWidth', 1.1);
plot(axC, pts_fi_x, pts_fi_y, 's', 'MarkerSize', 7.2, 'MarkerFaceColor', c_fi, 'MarkerEdgeColor', 'w', 'LineWidth', 1.1);

text(axC, pts_nz_x(1) + 0.01, pts_nz_y(1) - 6.8, sprintf('NZ Cut Bench\n(%.0f%% Onshore)', pts_nz_y(1)), ...
    'HorizontalAlignment', 'left', 'FontName', font_nm, 'FontSize', 6.9, 'FontWeight', 'bold', 'Color', [0.62, 0.12, 0.14], 'Interpreter', 'none');
text(axC, 1.02, pts_nz_y(2) - 4.8, sprintf('NZ SS0 (%.0f%%)', pts_nz_y(2)), ...
    'FontName', font_nm, 'FontSize', 7.0, 'FontWeight', 'bold', 'Color', c_nz, 'Interpreter', 'none');
text(axC, pts_nz_x(3) - 0.03, pts_nz_y(3) + 5.8, sprintf('NZ +C21/22/31\n(%.0f%% Onshore)', pts_nz_y(3)), ...
    'HorizontalAlignment', 'right', 'FontName', font_nm, 'FontSize', 7.0, 'FontWeight', 'bold', 'Color', c_nz, 'Interpreter', 'none');
text(axC, 0.98, pts_fi_y(2) + 6.5, sprintf('FI SS0 (%.0f%%: Patria/VTT)', pts_fi_y(2)), ...
    'HorizontalAlignment', 'right', 'FontName', font_nm, 'FontSize', 7.0, 'FontWeight', 'bold', 'Color', c_fi, 'Interpreter', 'none');

% Callout in Bottom-Right Open Pocket
c_ret = sprintf(['Cohen-Levinthal Absorptive Gate:\n' ...
                 'Domestic firms & CRIs co-produce maritime,\n' ...
                 'SAR space & sensor systems in proportion to\n' ...
                 'funded C21+22+31 bench at contract signature']);
auto_callout_box(axC, 1.33, 19.5, c_ret, ...
    [0.96, 0.98, 1.00], [0.22, 0.42, 0.66], [0.12, 0.22, 0.38], font_nm, 6.7);

legC_cols = {c_fi, c_nz};
legC_lbls = { ...
    'Finland Frontier (Higher Initial Dual-Use Industrial Base)', ...
    'New Zealand Frontier (Climbs Steeply as C21+C22+C31 Bench Builds)'};
auto_legend_box(axC, 0.49, 83.8, legC_cols, legC_lbls, font_nm, 6.8, [true, true], [false, false]);

xlabel(axC, 'Ring 4 Institutional Science & Telemetry Bench Multiplier (\Phi_{bench})', ...
    'FontName', font_nm, 'FontSize', 8.5, 'FontWeight', 'bold');
ylabel(axC, 'Achievable Onshore Dual-Use Retention (%)', 'FontName', font_nm, 'FontSize', 8.6, 'FontWeight', 'bold');
title(axC, sprintf('Panel C (SW): Endogenous Onshore Retention Curve \\theta_{dom}(\\Phi_{bench})\nWhy Finland Retains ~2x More S5 Value Onshore — And How NZ Closes the Gap'), ...
    'FontName', font_nm, 'FontSize', 8.9, 'FontWeight', 'bold');
end

%% ========================================================================
%  PANEL D (SE): NON-COMMUTATIVE SEQUENCING TRAJECTORIES (2026-2068)
%  ========================================================================
function render_panel_D_commutator_paths(fig, pos_ax, Led, font_nm)
CM   = Led.Comm_Active;
TP   = CM.Table_Path;
curr = Led.Currency_ISO;

c_ordA = [0.78, 0.20, 0.18]; % Order A: Hardware First, Science Rebuild Later
c_ordB = [0.06, 0.56, 0.50]; % Order B: Telemetry & Bench First, Dual-Use Ramp Second

axD = axes('Parent', fig, 'Position', pos_ax);
hold(axD, 'on'); box(axD, 'on'); grid(axD, 'on');

yrs  = TP.Year;
pv_A = TP.CumNetPV_OrderA_BCurr;
pv_B = TP.CumNetPV_OrderB_BCurr;

min_d = min([pv_A; pv_B; -65.0]);
max_d = max([pv_A; pv_B;  35.0]);
ylD   = [min(-165.0, min_d * 1.42), max(max_d * 1.50, max_d + 60.0)];
spanD = diff(ylD);

set(axD, 'XLim', [2026, 2068], 'YLim', ylD, 'FontName', font_nm, 'FontSize', 8.1);
plot(axD, [2026, 2068], [0, 0], '-', 'Color', [0.20, 0.24, 0.28], 'LineWidth', 0.95);

% Shade the Non-Commutative Commutator Wedge between Order B and Order A
X_poly = [yrs; flipud(yrs)];
Y_poly = [pv_B; flipud(pv_A)];
patch(axD, X_poly, Y_poly, [0.84, 0.95, 0.92], 'FaceAlpha', 0.65, 'EdgeColor', 'none');

plot(axD, yrs, pv_A, '--', 'Color', c_ordA, 'LineWidth', 2.45);
plot(axD, yrs, pv_B, '-',  'Color', c_ordB, 'LineWidth', 2.55);

% Annotate terminal endpoints
text(axD, 2067.4, pv_B(end) + 0.032*spanD, ...
    sprintf('Order B: %+.1fB %s (NFA %+.0f%%, %.0f%% Onshore)', pv_B(end), curr, TP.NFA_OrderB_PctGDP(end), TP.OnshoreShare_OrderB_Pct(end)), ...
    'HorizontalAlignment', 'right', 'FontName', font_nm, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'Color', [0.04, 0.38, 0.34], 'Interpreter', 'none');
y_ordA_lbl = min(min(pv_A) - 0.035*spanD, -0.095*spanD);
text(axD, 2067.4, y_ordA_lbl, ...
    sprintf('Order A (2068): %+.1fB %s (NFA %+.0f%%, %.0f%% Onshore)', pv_A(end), curr, TP.NFA_OrderA_PctGDP(end), TP.OnshoreShare_OrderB_Pct(end)*0 + TP.OnshoreShare_OrderA_Pct(end)), ...
    'HorizontalAlignment', 'right', 'FontName', font_nm, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'Color', [0.58, 0.10, 0.12], 'Interpreter', 'none');
plot(axD, [2065.5, 2067.8], [y_ordA_lbl + 0.025*spanD, pv_A(end) - 0.01*spanD], ':', 'Color', c_ordA, 'LineWidth', 0.90);

% Callout highlighting exact Commutator Wedge [D, S] ~= 0 to IDENTICAL terminal dials
c_com = sprintf(['Non-Commutativity Wedge ([D, S] ~= 0): %+.1f B%s\n' ...
                 'Both paths reach the SAME 3%% security + R&D target,\n' ...
                 'but Order B saves %.1fB FX leak & %.0f bps spread\n' ...
                 'by building C21+22+31 bench BEFORE S5 lock-in'], ...
                 CM.Commutator_PV42_BCurr, curr, CM.Saved_FX_Leak_42Yr_BCurr, CM.Peak_Spread_Penalty_bps);
BC = auto_callout_box(axD, 2042.5, ylD(2) - 0.29 * spanD, c_com, ...
    [0.95, 0.99, 0.98], [0.06, 0.52, 0.46], [0.06, 0.28, 0.24], font_nm, 6.7);
mid_idx = 25; % ~Year 2050
plot(axD, [2049.5, yrs(mid_idx)], [BC.y0, 0.5*(pv_A(mid_idx)+pv_B(mid_idx))], ...
    '-', 'Color', [0.06, 0.52, 0.46], 'LineWidth', 0.95);

legD_cols = {c_ordB, c_ordA};
legD_lbls = { ...
    'Order B (D o S): Build C21+22+31 Bench First (Yr 0), Ramp 3% Dual-Use Second (Yr 4)', ...
    'Order A (S o D): Cut R&D & Buy 3% Hardware First (Yr 0), Rebuild Science Later (Yr 8)'};
auto_legend_box(axD, 2026.8, ylD(2) - 0.025 * spanD, legD_cols, legD_lbls, font_nm, 6.8, [true, true], [false, false]);

xlabel(axD, 'Transition Year (2026-2068, Identical Terminal Policy Target)', ...
    'FontName', font_nm, 'FontSize', 8.5, 'FontWeight', 'bold');
ylabel(axD, sprintf('Cumulative Discounted Net Macro & BoP Surplus (B%s)', curr), ...
    'FontName', font_nm, 'FontSize', 8.6, 'FontWeight', 'bold');
title(axD, sprintf('Panel D (SE): Non-Commutative Sequencing ([D_{C33}, S_{C21,22,31}] ~= 0)\nWhy Contract Lock-In, S2 Poaching & NFA Spreads Punish "Hardware First, Science Later"'), ...
    'FontName', font_nm, 'FontSize', 8.9, 'FontWeight', 'bold', 'Interpreter', 'none');
end

%% ========================================================================
%  PANEL B (NE): ASSEMBLED NZ VS. FINLAND STRATEGIC & SOLVENCY SYNTHESIS
%  ========================================================================
function render_panel_B_synthesis(fig, pos_ax, Led, font_nm)
SNZ = Led.Split_NZ.Table;
SFI = Led.Split_FI.Table;
CNZ = Led.Comm_NZ;
CFI = Led.Comm_FI;

c_nz = [0.06, 0.56, 0.52];
c_fi = [0.16, 0.38, 0.72];

axB = axes('Parent', fig, 'Position', pos_ax);
hold(axB, 'on'); box(axB, 'on'); grid(axB, 'on');

% 4 key architectures compared side-by-side in % of Base GDP (scale-free across NZ & FI!):
% [1] Cut R&D + 3% Offshore (Col 2), [2] Order A Sequence (42y PV % GDP),
% [3] Order B Sequence (42y PV % GDP), [4] Coupled Bench + 3% Dual-Use 4-Ring PV25 (% GDP)
ynz = Led.Split_NZ.GDP_Base_BCurr;
yfi = Led.Split_FI.GDP_Base_BCurr;

nz_abs = [ ...
    SNZ{'P2_CutBench_Kinetic3Pct', 'PV25_4Ring_BCurr'}; ...
    SNZ{'P3_SS0Bench_Kinetic3Pct', 'PV25_4Ring_BCurr'}; ...
    CNZ.Commutator_PV42_BCurr; ...
    SNZ{'P6_Coupled_DualUse_3Pct', 'PV25_4Ring_BCurr'}];

fi_abs = [ ...
    SFI{'P2_CutBench_Kinetic3Pct', 'PV25_4Ring_BCurr'}; ...
    SFI{'P3_SS0Bench_Kinetic3Pct', 'PV25_4Ring_BCurr'}; ...
    CFI.Commutator_PV42_BCurr; ...
    SFI{'P6_Coupled_DualUse_3Pct', 'PV25_4Ring_BCurr'}];

nz_bars = 100.0 * (nz_abs / ynz);
fi_bars = 100.0 * (fi_abs / yfi);

x_vec = (1:4)';
off   = 0.205;
bw    = 0.35;

min_b = min([nz_bars; fi_bars; -32.0]);
max_b = max([nz_bars; fi_bars;  35.0]);
ylB   = [min(-108.0, min_b * 3.15), max_b * 1.54];
spanB = diff(ylB);

set(axB, 'XLim', [0.35, 4.65], 'YLim', ylB, 'XTick', x_vec, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.1);
plot(axB, [0.35, 4.65], [0, 0], '-', 'Color', [0.16, 0.20, 0.24], 'LineWidth', 1.05);

draw_span_bars(axB, x_vec - off, zeros(4, 1), nz_bars, bw, c_nz, 0.92, false);
draw_span_bars(axB, x_vec + off, zeros(4, 1), fi_bars, bw, c_fi, 0.92, false);

dy = 0.016 * spanB;
for k = 1:4
    if nz_bars(k) >= 0
        va_nz = 'bottom'; y_nz = nz_bars(k) + dy; col_nz = [0.04, 0.38, 0.34];
    else
        va_nz = 'top';    y_nz = nz_bars(k) - dy; col_nz = [0.58, 0.10, 0.12];
    end
    if fi_bars(k) >= 0
        va_fi = 'bottom'; y_fi = fi_bars(k) + dy; col_fi = [0.10, 0.25, 0.52];
    else
        va_fi = 'top';    y_fi = fi_bars(k) - dy; col_fi = [0.58, 0.10, 0.12];
    end
    text(axB, x_vec(k) - off - 0.02, y_nz, sprintf('%+.1f%%\n(%+.0fB NZD)', nz_bars(k), nz_abs(k)), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', va_nz, ...
        'FontName', font_nm, 'FontSize', 6.6, 'FontWeight', 'bold', 'Color', col_nz, 'Interpreter', 'none');
    text(axB, x_vec(k) + off + 0.02, y_fi, sprintf('%+.1f%%\n(%+.0fB EUR)', fi_bars(k), fi_abs(k)), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', va_fi, ...
        'FontName', font_nm, 'FontSize', 6.6, 'FontWeight', 'bold', 'Color', col_fi, 'Interpreter', 'none');
end

% Legend in Top-Left Open Sky (above negative columns 1..2!)
legB_cols = {c_nz, c_fi};
legB_lbls = { ...
    sprintf('New Zealand (NZ_Dunedin1972: GERD %.2f%% -> %.2f%% Coupled)', SNZ.GERD_Sat_PctGDP(1), SNZ.GERD_Sat_PctGDP(6)), ...
    sprintf('Finland Twin (FI_FBC1987: GERD %.2f%% -> %.2f%% Coupled)', SFI.GERD_Sat_PctGDP(1), SFI.GERD_Sat_PctGDP(6))};
auto_legend_box(axB, 0.45, ylB(2) - 0.025 * spanB, legB_cols, legB_lbls, font_nm, 6.9, [true, true], [false, false]);

% Synthesis Callout seated cleanly in Negative Bottom-Right Quadrant (below y=0 under x=3..4!)
c_syn = sprintf(['Why Assembly Order & Architecture Matter:\n' ...
                 '1. FI legislated 4.0%% GERD (2022) BEFORE 2029 3%% NATO\n' ...
                 '   ramp — capturing Order B (%+.0fB EUR / %+.0fB NZD)\n' ...
                 '2. Coupled Bench + Dual-Use flips NZ 3%% security\n' ...
                 '   from %+.0fB sinkhole to %+.0fB (+%.2f%% GERD)'], ...
                 CFI.Commutator_PV42_BCurr, CNZ.Commutator_PV42_BCurr, ...
                 SNZ.PV25_4Ring_BCurr(2), SNZ.PV25_4Ring_BCurr(6), SNZ.GERD_Sat_PctGDP(6));
auto_callout_box(axB, 3.42, 0.56 * ylB(1), c_syn, ...
    [0.95, 0.98, 1.00], [0.16, 0.38, 0.72], [0.10, 0.22, 0.40], font_nm, 6.6);

X_Lbls_B = { ...
    sprintf('Cut R&D + 3%% Import\n(-C21/22/31 + C33)'); ...
    sprintf('3%% Offshore Surge\n(+C33 on Flat Bench)'); ...
    sprintf('Sequencing Gain\nOrder B - Order A'); ...
    sprintf('Coupled Bench +\n3%% Dual-Use (-C33)')};

ylabel(axB, 'Cumulative Present Value (% of Base GDP, Annotated in BNZD / BEUR)', ...
    'FontName', font_nm, 'FontSize', 8.6, 'FontWeight', 'bold');
title(axB, sprintf('Panel B (NE): Scale-Free NZ vs. Finland Solvency & Capability Synthesis\nFitting Telemetry, Public R&D & Onshore Dual-Use Together Reverses the Sign'), ...
    'FontName', font_nm, 'FontSize', 8.9, 'FontWeight', 'bold', 'Interpreter', 'none');
draw_angled_labels(axB, x_vec, X_Lbls_B, ylB, 26, font_nm, 7.4);
end

%% ========================================================================
%  PURE GRAPHICS & RETENTION HELPERS
%  ========================================================================
function theta_dom = compute_ret_local(phi_bench, sigma_imp_0)
theta_0   = max(0.12, 1.0 - sigma_imp_0);
theta_min = max(0.10, 0.55 * theta_0);
theta_max = min(0.74, theta_0 + 0.36);
frac_0    = min(0.92, max(0.08, (theta_0 - theta_min) / max(1e-6, theta_max - theta_min)));
x0_shift  = 1.0 + (1.0 / 4.2) * log((1.0 - frac_0) / frac_0);
theta_dom = theta_min + (theta_max - theta_min) ./ (1.0 + exp(-4.2 * (phi_bench - x0_shift)));
end

function draw_span_bars(ax, x_c, y0_v, y1_v, bar_w, rgb_1x3, alpha_v, do_hatch)
n = numel(x_c);
if n == 0, return; end
hw = 0.5 * bar_w;
X4 = [x_c(:)' - hw; x_c(:)' + hw; x_c(:)' + hw; x_c(:)' - hw];
Y4 = [y0_v(:)';     y0_v(:)';     y1_v(:)';     y1_v(:)'];
patch(ax, X4, Y4, rgb_1x3, 'FaceAlpha', alpha_v, 'EdgeColor', [0.16, 0.20, 0.24], 'LineWidth', 0.70);

if do_hatch
    yl    = get(ax, 'YLim');
    xl    = get(ax, 'XLim');
    slope = 0.16 * max(1.0, diff(yl)) / max(1.0, diff(xl));
    x_seg = [];
    y_seg = [];
    for k = 1:n
        yb = min(y0_v(k), y1_v(k));
        yt = max(y0_v(k), y1_v(k));
        if (yt - yb) < 1e-6, continue; end
        xl_k  = x_c(k) - hw;
        xr_k  = x_c(k) + hw;
        dy_h  = slope * (xr_k - xl_k);
        step  = max(0.35 * dy_h, (yt - yb) / 5.5);
        c_vec = (yb - dy_h) : step : yt;
        for c0 = c_vec
            xa = max(xl_k, xl_k + (yb - c0) / slope);
            xb = min(xr_k, xl_k + (yt - c0) / slope);
            if xb > xa + 1e-5
                ya   = c0 + slope * (xa - xl_k);
                yb_l = c0 + slope * (xb - xl_k);
                x_seg = [x_seg, [xa; xb]]; %#ok<AGROW>
                y_seg = [y_seg, [ya; yb_l]]; %#ok<AGROW>
            end
        end
    end
    if ~isempty(x_seg)
        plot(ax, x_seg, y_seg, '-', 'Color', [0.24, 0.18, 0.20], 'LineWidth', 0.65, 'HandleVisibility', 'off');
    end
end
end

function draw_angled_labels(ax, x_vec, lbls_cell, yl_vec, deg_ang, font_nm, font_sz)
y_anchor = yl_vec(1) - 0.022 * (yl_vec(2) - yl_vec(1));
for k = 1:numel(x_vec)
    text(ax, x_vec(k) + 0.08, y_anchor, lbls_cell{k}, ...
        'Rotation', deg_ang, 'HorizontalAlignment', 'right', 'VerticalAlignment', 'top', ...
        'FontName', font_nm, 'FontSize', font_sz, 'FontWeight', 'bold', ...
        'Color', [0.14, 0.18, 0.24], 'Interpreter', 'none', 'Clipping', 'off');
end
end

function B = auto_callout_box(ax, xc, yc, txt_str, fc_rgb, ec_rgb, txt_rgb, font_nm, font_sz)
fig     = ancestor(ax, 'figure');
fig_pos = get(fig, 'Position');
ax_pos  = get(ax,  'Position');
ax_w_px = fig_pos(3) * ax_pos(3);
ax_h_px = fig_pos(4) * ax_pos(4);
xl      = get(ax, 'XLim');
yl      = get(ax, 'YLim');

lines   = regexp(txt_str, '\n', 'split');
max_ch  = max(cellfun(@numel, lines));
n_lines = numel(lines);

px_w  = max_ch * (font_sz * 0.96) + 30.0;
px_h  = n_lines * (font_sz * 2.08) + 16.0;
w_box = px_w * diff(xl) / max(100.0, ax_w_px);
h_box = px_h * diff(yl) / max(100.0, ax_h_px);

x0 = xc - 0.5 * w_box; x1 = xc + 0.5 * w_box;
y0 = yc - 0.5 * h_box; y1 = yc + 0.5 * h_box;
patch(ax, [x0, x1, x1, x0], [y0, y0, y1, y1], fc_rgb, ...
    'FaceAlpha', 0.96, 'EdgeColor', ec_rgb, 'LineWidth', 0.90);
text(ax, xc, yc, txt_str, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'FontName', font_nm, 'FontSize', font_sz, 'FontWeight', 'bold', 'Color', txt_rgb, 'Interpreter', 'none');
B = struct('x0', x0, 'x1', x1, 'y0', y0, 'y1', y1, 'xc', xc, 'yc', yc);
end

function auto_legend_box(ax, x_left, y_top, cols_cell, lbls_cell, font_nm, font_sz, is_patch_v, is_hatch_v)
fig     = ancestor(ax, 'figure');
fig_pos = get(fig, 'Position');
ax_pos  = get(ax,  'Position');
ax_w_px = fig_pos(3) * ax_pos(3);
ax_h_px = fig_pos(4) * ax_pos(4);
xl      = get(ax, 'XLim');
yl      = get(ax, 'YLim');

nL      = numel(lbls_cell);
max_ch  = max(cellfun(@numel, lbls_cell));
px_w    = 38.0 + max_ch * (font_sz * 0.85) + 24.0;
px_h    = nL * (font_sz * 2.15) + 15.0;

w_box   = min(diff(xl) * 0.92, px_w * diff(xl) / max(100.0, ax_w_px));
h_box   = px_h * diff(yl) / max(100.0, ax_h_px);
x_right = x_left + w_box;
y_bot   = y_top  - h_box;

patch(ax, [x_left, x_right, x_right, x_left], [y_bot, y_bot, y_top, y_top], ...
    [1.0, 1.0, 1.0], 'FaceAlpha', 0.96, 'EdgeColor', [0.68, 0.74, 0.80], 'LineWidth', 0.75);

ys    = linspace(y_top - 0.5*(h_box/nL) - 0.04*h_box, y_bot + 0.5*(h_box/nL) + 0.04*h_box, nL);
sw_x0 = x_left + (8.0  * diff(xl) / ax_w_px);
sw_x1 = x_left + (25.0 * diff(xl) / ax_w_px);
tx_x  = x_left + (32.0 * diff(xl) / ax_w_px);
bh    = 0.27 * (h_box / max(1, nL));
for k = 1:nL
    if is_patch_v(k)
        patch(ax, [sw_x0, sw_x1, sw_x1, sw_x0], [ys(k)-bh, ys(k)-bh, ys(k)+bh, ys(k)+bh], cols_cell{k}, ...
            'EdgeColor', [0.20, 0.22, 0.26], 'LineWidth', 0.55);
        if is_hatch_v(k)
            xm = 0.5 * (sw_x0 + sw_x1);
            plot(ax, [sw_x0, xm; xm, sw_x1]', [ys(k)-bh, ys(k)+bh; ys(k)-bh, ys(k)+bh]', ...
                '-', 'Color', [0.24, 0.18, 0.20], 'LineWidth', 0.65);
        end
    end
    text(ax, tx_x, ys(k), lbls_cell{k}, 'FontName', font_nm, 'FontSize', font_sz, ...
        'VerticalAlignment', 'middle', 'Color', [0.14, 0.18, 0.22], 'Interpreter', 'none');
end
end

function val = get_opt_local(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    val = S.(fn);
else
    val = defv;
end
end
