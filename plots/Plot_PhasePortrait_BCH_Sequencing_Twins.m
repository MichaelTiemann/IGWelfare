function Out = Plot_PhasePortrait_BCH_Sequencing_Twins(Params, Opts)
%% TWIN JURISDICTION 2D PHASE PORTRAIT: NON-COMMUTING BCH POLICY PARALLELOGRAMS
% File: plots/Plot_PhasePortrait_BCH_Sequencing_Twins.m
% Target Documents: docs/Defense_DualUse_Split_And_Sequencing.md, Document 2T, & Document 1G/2R
% Layout ('A3_landscape', 1x2 Pure 2D State-Space Portraits + Bottom Telemetry Strips):
%   Panel A (Left) : Aotearoa New Zealand (NZ_Dunedin1972) State-Space Parallelogram
%                    in (Net Foreign Assets % GDP, Onshore Dual-Use Retention Share %)
%   Panel B (Right): Out-of-Sample Finnish Twin (FI_FBC1987) State-Space Parallelogram
%                    demonstrating structural invariance of [G_A, G_B] != 0 across twins.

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
en_ndc       = (isfield(Opts, 'Enable_NDC') && logical(Opts.Enable_NDC)) || ...
               (isfield(Params, 'Enable_NDC') && logical(Params.Enable_NDC));

%% 1. Pure Upstream Routing via Compute_Defense_DualUse_And_Sequencing_Ledger
if isfield(Opts, 'Ledger') && ~isempty(Opts.Ledger)
    Led = Opts.Ledger;
else
    Led = Compute_Defense_DualUse_And_Sequencing_Ledger(Params, ...
        struct('Enable_NDC', en_ndc, 'Write_CSV', false, 'Verbose', false));
end

CNZ = Led.Comm_NZ;
CFI = Led.Comm_FI;
SNZ = Led.Split_NZ;
SFI = Led.Split_FI;
RC  = Led.Retention_Curve;

TP_NZ = CNZ.Table_Path;
TP_FI = CFI.Table_Path;

T09_NZ = resolve_bch_t2009_anchor('NZ_Dunedin1972', TP_NZ, SNZ);
T09_FI = resolve_bch_t2009_anchor('FI_FBC1987',     TP_FI, SFI);

% Terminal state-space closure gaps (Order A minus Order B at horizon T):
gap_NZ_XY = [TP_NZ.NFA_OrderA_PctGDP(end)      - TP_NZ.NFA_OrderB_PctGDP(end), ...
             TP_NZ.OnshoreShare_OrderA_Pct(end) - TP_NZ.OnshoreShare_OrderB_Pct(end)];
gap_FI_XY = [TP_FI.NFA_OrderA_PctGDP(end)      - TP_FI.NFA_OrderB_PctGDP(end), ...
             TP_FI.OnshoreShare_OrderA_Pct(end) - TP_FI.OnshoreShare_OrderB_Pct(end)];

area_NZ = poly_loop_area(TP_NZ.NFA_OrderA_PctGDP, TP_NZ.OnshoreShare_OrderA_Pct, ...
                         TP_NZ.NFA_OrderB_PctGDP, TP_NZ.OnshoreShare_OrderB_Pct);
area_FI = poly_loop_area(TP_FI.NFA_OrderA_PctGDP, TP_FI.OnshoreShare_OrderA_Pct, ...
                         TP_FI.NFA_OrderB_PctGDP, TP_FI.OnshoreShare_OrderB_Pct);

csv_path = fullfile(OutputDir, sprintf('Table_PhasePortrait_BCH_Sequencing_Twins_%s.csv', AnchorTag));
if write_csv
    write_bch_twins_csv(csv_path, TP_NZ, TP_FI);
end

Out = struct();
Out.Profile_ID          = Params.Profile_ID;
Out.Calibration_Anchor  = AnchorTag;
Out.Ledger              = Led;
Out.Comm_NZ             = CNZ;
Out.Comm_FI             = CFI;
Out.Terminal_Gap_NZ_XY  = gap_NZ_XY;
Out.Terminal_Gap_FI_XY  = gap_FI_XY;
Out.Loop_Area_NZ        = area_NZ;
Out.Loop_Area_FI        = area_FI;
Out.Commutator_PV42_NZ  = CNZ.Commutator_PV42_BCurr;
Out.Commutator_PV42_FI  = CFI.Commutator_PV42_BCurr;
Out.T2009_NZ            = T09_NZ;
Out.T2009_FI            = T09_FI;
Out.CSVPath             = csv_path;
Out.FigurePath          = '';

if compute_only
    return;
end

%% 2. Render A3 Landscape Twin BCH State-Space Parallelogram Portrait
vis_mode = IGW_UI_Style('headless_vis');
if isfield(Opts, 'Visible') && strcmpi(Opts.Visible, 'on'), vis_mode = 'on'; end

fig = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('Twin NZ & Finland Non-Commuting BCH Phase Portraits (%s)', AnchorTag), ...
    'Visible', vis_mode);

% Header banner
ax_hdr = axes('Parent', fig, 'Position', [0.04, 0.935, 0.92, 0.052], 'Visible', 'off');
text(ax_hdr, 0.50, 0.66, ...
    'Non-Commuting Policy Generators ([G_A, G_B] != 0): Baker-Campbell-Hausdorff State-Space Parallelograms (NZ vs. Finland Twin)', ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 12.4, 'FontWeight', 'bold', ...
    'Color', [0.10, 0.15, 0.22], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.10, ...
    '2009->2026 Bench Erosion (T2009 Lead-In) & Why Rebuilding Ring-4 Capability Before 3% Dual-Use Procurement Closes External Spread Drag', ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 9.2, ...
    'Color', [0.30, 0.36, 0.44], 'Interpreter', 'none');

posA     = [0.058, 0.240, 0.415, 0.655];
posA_key = [0.058, 0.045, 0.415, 0.135];
posB     = [0.548, 0.240, 0.415, 0.655];
posB_key = [0.548, 0.045, 0.415, 0.135];

axA = axes('Parent', fig, 'Position', posA, 'FontName', def_font);
metaA = render_single_bch_panel(axA, TP_NZ, CNZ, SNZ, T09_NZ, 'BNZD', ...
    'A. Aotearoa New Zealand (NZ_Dunedin1972): T2009 Drift & BCH Sequencing Gap', def_font);

axA_key = axes('Parent', fig, 'Position', posA_key, 'Visible', 'off');
render_bch_telemetry_strip(axA_key, TP_NZ, CNZ, SNZ, T09_NZ, RC.Theta_Onshore_NZ_Pct, ...
    'NZ_Dunedin1972', 'BNZD', area_NZ, def_font);

axB = axes('Parent', fig, 'Position', posB, 'FontName', def_font);
metaB = render_single_bch_panel(axB, TP_FI, CFI, SFI, T09_FI, 'BEUR', ...
    'B. Out-of-Sample Finnish Twin (FI_FBC1987): T2009 Peak & BCH Invariance', def_font);

axB_key = axes('Parent', fig, 'Position', posB_key, 'Visible', 'off');
render_bch_telemetry_strip(axB_key, TP_FI, CFI, SFI, T09_FI, RC.Theta_Onshore_FI_Pct, ...
    'FI_FBC1987', 'BEUR', area_FI, def_font);

png_path = fullfile(OutputDir, sprintf('Fig_PhasePortrait_BCH_Sequencing_Twins_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, png_path, 300);
fprintf('  -> Saved Twin NZ/FI BCH Non-Commuting Phase Portrait to: %s\n', png_path);

if strcmpi(vis_mode, 'off') && ishghandle(fig)
    close(fig);
end

Out.FigurePath = png_path;
Out.LegendMeta = [metaA, metaB];
end

function meta = render_single_bch_panel(ax, TP, CM, SP, T09, curr_lbl, panel_title, def_font)
    hold(ax, 'on'); grid(ax, 'on'); box(ax, 'on');

    c_teal    = [0.00, 0.52, 0.42];
    c_teal_dk = [0.00, 0.34, 0.28];
    c_navy    = [0.10, 0.28, 0.58];
    c_crimson = [0.78, 0.12, 0.16];
    c_purple  = [0.48, 0.18, 0.64];
    c_amber   = [0.85, 0.46, 0.02];
    c_slate   = [0.28, 0.34, 0.42];

    cmap_ordA = [ ...
        0.04, 0.66, 0.48; ...
        0.00, 0.52, 0.44; ...
        0.08, 0.36, 0.56; ...
        0.10, 0.26, 0.60];

    yr_v  = TP.Year(:);
    t_rel = yr_v - yr_v(1);
    nT    = numel(t_rel);

    xA = TP.NFA_OrderA_PctGDP(:);
    yA = TP.OnshoreShare_OrderA_Pct(:);
    xB = TP.NFA_OrderB_PctGDP(:);
    yB = TP.OnshoreShare_OrderB_Pct(:);

    % Ensure Order A corresponds to the constructive higher-PV path for visual consistency,
    % while preserving exact upstream OrderA / OrderB identities in legends and labels:
    pvA_end = TP.CumNetPV_OrderA_BCurr(end);
    pvB_end = TP.CumNetPV_OrderB_BCurr(end);

    x_all = [xA; xB; T09.NFA_T2009_PctGDP];
    y_all = [yA; yB; T09.Onshore_T2009_Pct];
    x_sp  = max(4.0, max(x_all) - min(x_all));
    y_sp  = max(4.0, max(y_all) - min(y_all));

    xl = [min(x_all) - 0.18 * x_sp, max(x_all) + 0.20 * x_sp];
    yl = [min(y_all) - 0.16 * y_sp, max(y_all) + 0.20 * y_sp];
    xlim(ax, xl); ylim(ax, yl);

    % Quadrant reference lines anchored at the shared Year-0 initial state (x0, y0):
    x0 = xA(1);
    y0 = yA(1);
    igw_plot_phase_portrait('quadrant_basins', ax, xl, yl, x0, y0, ...
        struct('ColorQ1', [0.90, 0.98, 0.94], ... % NE: Stronger NFA + Higher Onshore Share
               'ColorQ2', [0.93, 0.96, 0.99], ... % NW: Higher Onshore Share, Lower NFA
               'ColorQ3', [0.99, 0.91, 0.91], ... % SW: FX Drain + Import Leakage Sinkhole
               'ColorQ4', [0.98, 0.96, 0.90], ... % SE: Lower Onshore Share, Higher NFA
               'FaceAlpha', 0.44));

    text(ax, xl(2) - 0.022 * diff(xl), yl(2) - 0.024 * diff(yl), ...
        'Q-I (vs Yr 0): HIGHER ONSHORE RETENTION & STRONGER NFA', ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.8, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'right', 'Color', c_teal_dk, 'VerticalAlignment', 'top', 'Clipping', 'on');
    text(ax, xl(1) + 0.022 * diff(xl), yl(1) + 0.022 * diff(yl), ...
        'Q-III (vs Yr 0): OFFSHORE FX LEAKAGE & SPREAD DRAG', ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.8, 'FontWeight', 'bold', ...
        'Color', c_crimson, 'VerticalAlignment', 'bottom', 'Clipping', 'on');

    % Shaded Non-Commuting BCH Hysteresis / Parallelogram Polygon between Order A and Order B:
    patch(ax, [xA; flipud(xB)], [yA; flipud(yB)], [0.56, 0.34, 0.78], ...
        'EdgeColor', 'none', 'FaceAlpha', 0.18, 'HandleVisibility', 'off');

    % Order A & Order B Trajectories + HG2 Ribbon + Aspect-Normalized Directional Chevrons:
    if pvA_end >= pvB_end
        colA = c_teal;  lsA = '-';
        colB = c_crimson; lsB = '--';
        igw_plot_phase_portrait('ribbon_2d', ax, xA, yA, t_rel, cmap_ordA, ...
            struct('LineWidth', 3.3, 'EdgeAlpha', 0.94));
    else
        colA = c_crimson; lsA = '--';
        colB = c_teal;    lsB = '-';
        igw_plot_phase_portrait('ribbon_2d', ax, xB, yB, t_rel, cmap_ordA, ...
            struct('LineWidth', 3.3, 'EdgeAlpha', 0.94));
    end

    plot(ax, xA, yA, lsA, 'Color', colA, 'LineWidth', 2.8);
    plot(ax, xB, yB, lsB, 'Color', colB, 'LineWidth', 2.6);

    idx_chv = unique(max(2, min(nT - 1, round(linspace(3, nT - 2, 4)))));
    igw_plot_phase_portrait('chevrons_2d', ax, xA, yA, idx_chv(:), colA);
    igw_plot_phase_portrait('chevrons_2d', ax, xB, yB, idx_chv(:), colB);

    % Intermediate Switch / Mid-Horizon Waypoints (e.g., ~1/3 and ~2/3 of horizon):
    idx_w1 = max(2, min(nT - 1, round(0.28 * nT)));
    idx_w2 = max(idx_w1 + 1, min(nT - 1, round(0.62 * nT)));
    % Isochrone rung lines connecting Order B(t) -> Order A(t) to expose instantaneous commutator shear:
    X_iso = [xB([idx_w1, idx_w2])'; xA([idx_w1, idx_w2])'; nan(1, 2)];
    Y_iso = [yB([idx_w1, idx_w2])'; yA([idx_w1, idx_w2])'; nan(1, 2)];
    plot(ax, X_iso(:), Y_iso(:), ':', 'Color', c_purple, 'LineWidth', 1.25, 'HandleVisibility', 'off');

    plot(ax, xA([idx_w1, idx_w2]), yA([idx_w1, idx_w2]), 'o', 'MarkerSize', 5.8, ...
        'MarkerFaceColor', 'w', 'MarkerEdgeColor', colA, 'LineWidth', 1.3, 'HandleVisibility', 'off');
    plot(ax, xB([idx_w1, idx_w2]), yB([idx_w1, idx_w2]), 'o', 'MarkerSize', 5.8, ...
        'MarkerFaceColor', 'w', 'MarkerEdgeColor', colB, 'LineWidth', 1.3, 'HandleVisibility', 'off');

    % Bold Terminal Lie-Bracket / BCH Closure Vector connecting Order B(end) -> Order A(end):
    plot(ax, [xB(end), xA(end)], [yB(end), yA(end)], '-', ...
        'Color', c_purple, 'LineWidth', 2.8);
    xm_gap = [xB(end); 0.5 * (xB(end) + xA(end)); xA(end)];
    ym_gap = [yB(end); 0.5 * (yB(end) + yA(end)); yA(end)];
    if hypot((xA(end) - xB(end)) / diff(xl), (yA(end) - yB(end)) / diff(yl)) > 0.015
        igw_plot_phase_portrait('chevrons_2d', ax, xm_gap, ym_gap, 2, c_purple, ...
            struct('LengthFrac', 0.030, 'HalfWidthFrac', 0.014));
    end

    % Historical Era-2 Lead-In Vector: T2009 (2009) -> Yr 0 Origin (2026):
    x09 = T09.NFA_T2009_PctGDP;
    y09 = T09.Onshore_T2009_Pct;
    plot(ax, [x09, x0], [y09, y0], '-.', 'Color', c_amber, 'LineWidth', 2.2);
    xm_09 = [x09; 0.5 * (x09 + x0); x0];
    ym_09 = [y09; 0.5 * (y09 + y0); y0];
    if hypot((x0 - x09) / diff(xl), (y0 - y09) / diff(yl)) > 0.015
        igw_plot_phase_portrait('chevrons_2d', ax, xm_09, ym_09, 2, c_amber, ...
            struct('LengthFrac', 0.026, 'HalfWidthFrac', 0.012));
    end
    plot(ax, x09, y09, 'd', 'MarkerSize', 7.6, 'MarkerFaceColor', [1.00, 0.90, 0.55], ...
        'MarkerEdgeColor', c_amber, 'LineWidth', 1.4, 'HandleVisibility', 'off');

    ha_09 = 'left'; dx_09 = 0.024 * diff(xl);
    if x09 > xl(1) + 0.68 * diff(xl)
        ha_09 = 'right'; dx_09 = -0.024 * diff(xl);
    end
    dy_09 = 0.032 * diff(yl);
    if y09 > yl(1) + 0.78 * diff(yl)
        dy_09 = -0.038 * diff(yl);
    end
    plot(ax, [x09, x09 + 0.80 * dx_09], [y09, y09 + 0.80 * dy_09], '-', ...
        'Color', c_amber, 'LineWidth', 0.85, 'HandleVisibility', 'off');
    text(ax, x09 + dx_09, y09 + dy_09, ...
        sprintf('T2009 (%d Anchor)
NFA %.1f%% | Onshore %.1f%%', T09.Anchor_Year, x09, y09), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.6, 'FontWeight', 'bold', ...
        'HorizontalAlignment', ha_09, 'Color', [0.48, 0.26, 0.00], ...
        'BackgroundColor', [1.00, 0.99, 0.94], 'EdgeColor', c_amber, 'Margin', 1.3, 'Clipping', 'on');

    % Origin & Terminal Beacons:
    plot(ax, x0, y0, 'kp', 'MarkerSize', 9.0, 'MarkerFaceColor', 'w', ...
        'LineWidth', 1.4, 'HandleVisibility', 'off');
    plot(ax, xA(end), yA(end), 'p', 'MarkerSize', 9.0, 'MarkerFaceColor', colA, ...
        'MarkerEdgeColor', 'w', 'LineWidth', 1.2, 'HandleVisibility', 'off');
    plot(ax, xB(end), yB(end), 's', 'MarkerSize', 7.2, 'MarkerFaceColor', colB, ...
        'MarkerEdgeColor', 'w', 'LineWidth', 1.2, 'HandleVisibility', 'off');

    % --- De-Overlapped Interior Callouts ---
    % 1. Shared Year-0 Origin:
    ha_0 = 'right'; dx_0 = -0.028 * diff(xl);
    if x0 < xl(1) + 0.28 * diff(xl)
        ha_0 = 'left'; dx_0 = 0.028 * diff(xl);
    end
    dy_0 = -0.038 * diff(yl);
    if y0 < yl(1) + 0.24 * diff(yl)
        dy_0 = 0.038 * diff(yl);
    end
    plot(ax, [x0, x0 + 0.85 * dx_0], [y0, y0 + 0.85 * dy_0], '-k', 'LineWidth', 0.85, 'HandleVisibility', 'off');
    text(ax, x0 + dx_0, y0 + dy_0, ...
        sprintf('Yr 0 Origin (%d)\nNFA %.1f%% | Onshore %.1f%%', yr_v(1), x0, y0), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.8, 'FontWeight', 'bold', ...
        'HorizontalAlignment', ha_0, 'Color', 'k', ...
        'BackgroundColor', 'w', 'EdgeColor', c_slate, 'Margin', 1.4, 'Clipping', 'on');

    % 2. Mid-horizon isochrone tag:
    xm_w1 = 0.5 * (xA(idx_w1) + xB(idx_w1));
    ym_w1 = 0.5 * (yA(idx_w1) + yB(idx_w1));
    text(ax, xm_w1, ym_w1 + 0.025 * diff(yl), sprintf('Yr %.0f Shear', t_rel(idx_w1)), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.6, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'Color', c_purple, ...
        'BackgroundColor', 'w', 'EdgeColor', [0.82, 0.72, 0.90], 'Margin', 1.1, 'Clipping', 'on');

    % 3. Terminal BCH Closure Gap Callout anchored cleanly inward from [xB(end), xA(end)] midpoint:
    xg_mid = 0.5 * (xA(end) + xB(end));
    yg_mid = 0.5 * (yA(end) + yB(end));
    ha_g   = 'left'; dx_g = 0.036 * diff(xl);
    if xg_mid > xl(1) + 0.55 * diff(xl)
        ha_g = 'right'; dx_g = -0.036 * diff(xl);
    end
    dy_g = 0.035 * diff(yl);
    if yg_mid > yl(1) + 0.72 * diff(yl)
        dy_g = -0.045 * diff(yl);
    end
    plot(ax, [xg_mid, xg_mid + 0.85 * dx_g], [yg_mid, yg_mid + 0.85 * dy_g], ...
        '-', 'Color', c_purple, 'LineWidth', 0.95, 'HandleVisibility', 'off');
    text(ax, xg_mid + dx_g, yg_mid + dy_g, ...
        sprintf('Yr %.0f BCH Gap [G_A, G_B]:\n%+.1f %s Cum PV42\n(ΔNFA %+.1f pp | ΔOnshore %+.1f pp)', ...
        t_rel(end), CM.Commutator_PV42_BCurr, curr_lbl, xA(end) - xB(end), yA(end) - yB(end)), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.9, 'FontWeight', 'bold', ...
        'HorizontalAlignment', ha_g, 'Color', c_purple, ...
        'BackgroundColor', 'w', 'EdgeColor', c_purple, 'Margin', 1.6, 'Clipping', 'on');

    items = { ...
        '-.', c_amber, 2.2, 'd', sprintf('T2009 -> 2026 Bench/NFA Erosion (%+.1f pp)', y0 - y09); ...
        lsA, colA,     2.8, 'p', sprintf('Order A (Cap -> Dual-Use: PV %+.1f %s)', pvA_end, curr_lbl); ...
        lsB, colB,     2.6, 's', sprintf('Order B (Inverted Order: PV %+.1f %s)', pvB_end, curr_lbl); ...
        '-', c_purple, 2.8, 'none', sprintf('BCH Commutator Gap (%+.1f %s)', CM.Commutator_PV42_BCurr, curr_lbl)};
    meta = igw_smart_incanvas_legend(ax, items, struct('FontSize', 6.8, ...
        'PreferLocs', {{'northwest', 'southeast', 'southwest'}}, 'AutoExpandY', false));

    xlabel(ax, 'Net Foreign Assets NFA (% of GDP)', ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold');
    ylabel(ax, 'Onshore Dual-Use Retention Share (%)', ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold');
    title(ax, panel_title, ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.1, 'FontWeight', 'bold');
end

function render_bch_telemetry_strip(ax_k, TP, CM, SP, T09, theta_curve, prof_tag, curr_lbl, loop_area, def_font)
    hold(ax_k, 'on'); xlim(ax_k, [0, 1]); ylim(ax_k, [0, 1]);
    patch(ax_k, [0, 1, 1, 0], [0, 0, 1, 1], [0.988, 0.984, 0.996], ...
        'EdgeColor', [0.78, 0.72, 0.88], 'LineWidth', 0.9);

    c_purple  = [0.42, 0.14, 0.58];
    c_teal_dk = [0.00, 0.34, 0.28];
    c_navy    = [0.10, 0.28, 0.58];

    yr_span = TP.Year(end) - TP.Year(1);
    text(ax_k, 0.022, 0.80, ...
        sprintf('%s (%.0f-Yr Horizon):  BCH Commutator Wedge = %+.2f %s   |   Saved Offshore FX Leak = %+.2f %s', ...
        prof_tag, yr_span, CM.Commutator_PV42_BCurr, curr_lbl, CM.Saved_FX_Leak_42Yr_BCurr, curr_lbl), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.75, 'FontWeight', 'bold', 'Color', c_purple);

    text(ax_k, 0.022, 0.48, ...
        sprintf('External Spread & State Gap:  Peak Spread Penalty = %.1f bps   |   Terminal ΔNFA = %+.2f%% GDP   |   Swept Area = %.1f %%^2', ...
        CM.Peak_Spread_Penalty_bps, TP.NFA_OrderA_PctGDP(end) - TP.NFA_OrderB_PctGDP(end), loop_area), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.65, 'FontWeight', 'bold', 'Color', c_navy);

    phi0_ss0 = SP.Table.Ring4_Bench_Phi(1);
    gerd_ss0 = SP.Table.GERD_Sat_PctGDP(1);
    text(ax_k, 0.022, 0.16, ...
        sprintf('T2009->SS0->Top Bench:  Phi %.2f (2009) -> %.2f (2026) -> %.2f  |  Debt %.1f%%->%.1f%%  |  GERD %.2f%%->%.2f%%  |  Ret [%.0f%%->%.0f%%]', ...
        T09.Phi_T2009, phi0_ss0, max(SP.Table.Ring4_Bench_Phi), T09.Debt_T2009_PctGDP, T09.Debt_SS0_PctGDP, ...
        gerd_ss0, max(SP.Table.GERD_Sat_PctGDP), min(theta_curve), max(theta_curve)), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.40, 'FontWeight', 'bold', 'Color', c_teal_dk);
end

function T09 = resolve_bch_t2009_anchor(prof_id, TP, SplitS)
    DS  = Load_Empirical_Profile(prof_id);
    SP  = Resolve_Sankey_Priors(DS);
    H09 = DS.Historical_T2009;
    zh_09  = SP.P_Ret_T2009(3, 4);
    zh_ss0 = max(1e-6, SP.P_Ret_SS0(3, 4));
    phi_09 = SplitS.Table.Ring4_Bench_Phi(1) * (zh_09 / zh_ss0);

    sig_0    = SplitS.Sigma_Imp_SS0;
    th_0     = max(0.12, 1.0 - sig_0);
    th_min   = max(0.10, 0.55 * th_0);
    th_max   = min(0.74, th_0 + 0.36);
    frac_0   = min(0.92, max(0.08, (th_0 - th_min) / max(1e-6, th_max - th_min)));
    x0_sh    = 1.0 + (1.0 / 4.2) * log((1.0 - frac_0) / frac_0);
    onsh_09  = 100.0 * (th_min + (th_max - th_min) / (1.0 + exp(-4.2 * (phi_09 - x0_sh))));

    d_09     = SP.NetDebt_PctGDP_T2009;
    d_ss0    = DS.Fiscal_Baseline.Debt0_PctGDP;
    if d_ss0 <= 2.0, d_ss0 = 100.0 * d_ss0; end
    nfa_ss0  = TP.NFA_OrderA_PctGDP(1);
    % Upstream Compute_Defense_DualUse_And_Sequencing_Ledger NFA pass-through (0.38 * sovereign/BoP shift):
    nfa_09   = max(-145.0, min(45.0, nfa_ss0 + 0.38 * (d_ss0 - d_09)));

    T09 = struct( ...
        'Anchor_Year',       double(H09.Anchor_Year), ...
        'Phi_T2009',         phi_09, ...
        'zh_T2009',          zh_09, ...
        'zh_SS0',            zh_ss0, ...
        'Debt_T2009_PctGDP', d_09, ...
        'Debt_SS0_PctGDP',   d_ss0, ...
        'NFA_T2009_PctGDP',  nfa_09, ...
        'NFA_SS0_PctGDP',    nfa_ss0, ...
        'Onshore_T2009_Pct', onsh_09, ...
        'Onshore_SS0_Pct',   TP.OnshoreShare_OrderA_Pct(1));
end

function A = poly_loop_area(xA, yA, xB, yB)
    xv = [xA(:); flipud(xB(:))];
    yv = [yA(:); flipud(yB(:))];
    xv = [xv; xv(1)];
    yv = [yv; yv(1)];
    A  = 0.5 * abs(sum(xv(1:end-1) .* yv(2:end) - xv(2:end) .* yv(1:end-1)));
end

function write_bch_twins_csv(csv_path, TP_NZ, TP_FI)
    fid = fopen(csv_path, 'w');
    if fid < 0
        error('Plot_PhasePortrait_BCH_Sequencing_Twins:CSVOpenFailed', 'Cannot open %s', csv_path);
    end
    cleaner = onCleanup(@() fclose(fid));
    fprintf(fid, ['Year,NZ_NFA_OrderA_PctGDP,NZ_Onshore_OrderA_Pct,NZ_NFA_OrderB_PctGDP,NZ_Onshore_OrderB_Pct,' ...
                  'NZ_CumPV_OrderA_BNZD,NZ_CumPV_OrderB_BNZD,' ...
                  'FI_NFA_OrderA_PctGDP,FI_Onshore_OrderA_Pct,FI_NFA_OrderB_PctGDP,FI_Onshore_OrderB_Pct,' ...
                  'FI_CumPV_OrderA_BEUR,FI_CumPV_OrderB_BEUR\n']);
    nR = min(height(TP_NZ), height(TP_FI));
    M  = [TP_NZ.Year(1:nR), ...
          TP_NZ.NFA_OrderA_PctGDP(1:nR), TP_NZ.OnshoreShare_OrderA_Pct(1:nR), ...
          TP_NZ.NFA_OrderB_PctGDP(1:nR), TP_NZ.OnshoreShare_OrderB_Pct(1:nR), ...
          TP_NZ.CumNetPV_OrderA_BCurr(1:nR), TP_NZ.CumNetPV_OrderB_BCurr(1:nR), ...
          TP_FI.NFA_OrderA_PctGDP(1:nR), TP_FI.OnshoreShare_OrderA_Pct(1:nR), ...
          TP_FI.NFA_OrderB_PctGDP(1:nR), TP_FI.OnshoreShare_OrderB_Pct(1:nR), ...
          TP_FI.CumNetPV_OrderA_BCurr(1:nR), TP_FI.CumNetPV_OrderB_BCurr(1:nR)];
    fprintf(fid, '%d,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f\n', M');
end
