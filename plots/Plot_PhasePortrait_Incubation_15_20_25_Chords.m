function Out = Plot_PhasePortrait_Incubation_15_20_25_Chords(Params, Opts)
%% PHASE-SPACE TRIPTYCH: 15 vs. 20 vs. 25-YEAR SS1->SS2 INCUBATION & CHORD TENSION
% File: plots/Plot_PhasePortrait_Incubation_15_20_25_Chords.m
% Target Documents: Document 1D (Te Kahui Waka Orbital Launch), Document 1H, & Document 4
% Layout ('A3_landscape', Zero In-Axes Legends, Strict Outward-Convex-Normal Callouts):
%   Top Row (Panels A-C, 1x3 Equal-Aspect S^1 Lifecycle Wavefront & Chord-Tension Rings):
%     Panel A: tau = 15 Yr Early Launch (Gate-1 cohort only Age 15 < Age-20 entry -> bridge shear)
%     Panel B: tau = 20 Yr Gate-Aligned Resonance (Gate-1 hits Age 20 & cash breakeven cleared)
%     Panel C: tau = 25 Yr Over-Damped Delay (Zero bridge strain, 5-yr foregone Super-64/PAYE lift)
%   Bottom Row (Panels D-E, 1x2 Continuous Orbital Phase & Incubation Elbow Portraits):
%     Panel D: (Net Core Crown Debt % GDP, Welfare % CE) 60-yr trajectories branching at t=15/20/25
%     Panel E: Continuous Launch-Year Frontier (tau = 12..28 yr): Bridge Strain vs. 60-Yr 2% NPV

if nargin < 1 || isempty(Params) || ~isfield(Params, 'Profile_ID')
    Params = Ensure_Workbench_Initialized();
end
if ~isfield(Params, 'Kahui_ECE_13x5') || ~isfield(Params, 'Profile_ID')
    Params = Configure_TimeGrid_Params(Params);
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

%% 1. Pure Upstream Routing via Compute_Synergy_And_Mirror_Ledger
Inc = evaluate_incubation_phase_suite(Params, OutputDir, Opts);

csv_path = fullfile(OutputDir, sprintf('Table_PhasePortrait_Incubation_15_20_25_%s.csv', AnchorTag));
if write_csv
    write_incubation_phase_csv(csv_path, Inc);
end

Out = struct();
Out.Profile_ID         = Params.Profile_ID;
Out.Calibration_Anchor = AnchorTag;
Out.Currency_ISO       = Inc.Currency_ISO;
Out.Launch_Years_3     = Inc.T_Launch_3;
Out.Incubation         = Inc;
Out.T2009              = Inc.T2009;
Out.CSVPath            = csv_path;
Out.FigurePath         = '';

if compute_only
    return;
end

%% 2. Render A3 Landscape Triptych Rings + Orbital Phase Portraits
vis_mode = IGW_UI_Style('headless_vis');
if isfield(Opts, 'Visible') && strcmpi(Opts.Visible, 'on'), vis_mode = 'on'; end

fig = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('SS1->SS2 Incubation Phase Resonance: 15 vs 20 vs 25 Years (%s)', AnchorTag), ...
    'Visible', vis_mode);

c_early  = [0.85, 0.37, 0.01]; % Amber-Orange (15-Yr Premature Shear)
c_sweet  = [0.00, 0.52, 0.40]; % Emerald-Teal (20-Yr Gate-3 Resonance)
c_sweet_dk = [0.00, 0.34, 0.26];
c_late   = [0.16, 0.36, 0.62]; % Steel-Navy   (25-Yr Over-Damped Delay)
c_crim   = [0.78, 0.14, 0.18];
c_purple = [0.48, 0.20, 0.66];
c_slate  = [0.28, 0.34, 0.42];

khh_lbl   = sprintf('k%s/HH/yr', Inc.Currency_ISO);

% Header Banner (Y in [0.934, 0.988]):
ax_hdr = axes('Parent', fig, 'Position', [0.03, 0.934, 0.94, 0.052], 'Visible', 'off');
text(ax_hdr, 0.50, 0.68, ...
    sprintf('SS1 -> SS2 INCUBATION PHASE RESONANCE: 15-YR PREMATURE SHEAR vs. 20-YR GATE LOCK vs. 25-YR DELAY (%s)', ...
    Params.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 12.2, 'FontWeight', 'bold', ...
    'Color', [0.08, 0.13, 0.20], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.14, ...
    sprintf('Biological Wavefront Alignment: Launching SS2 at Yr 20 Locks Wave-1 ECE Toddlers Into Age-20 Labor Entry After Yr %.1f Cash Breakeven', ...
    Inc.Yr_Cash_Breakeven), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 9.1, ...
    'Color', [0.28, 0.34, 0.42], 'Interpreter', 'none');

% Master Legend Dock (Y in [0.878, 0.928] — zero legends inside data axes):
ax_leg = axes('Parent', fig, 'Position', [0.03, 0.878, 0.94, 0.048], 'Visible', 'off');
render_incubation_legend_dock(ax_leg, Inc.T2009, def_font);

% =========================================================================
% TOP ROW (PANELS A-C): 1x3 S^1 WAVEFRONT & CHORD-TENSION RINGS
% =========================================================================
ring_w = 0.285;
ring_h = 0.382;
ring_y = 0.472;
ring_x = [0.038, 0.358, 0.678];

p_lets   = {'A', 'B', 'C'};
p_cols   = {c_early, c_sweet, c_late};
p_titles = { ...
    'A. 15-Yr Incubation (Pre-Age-20 Shear)'; ...
    'B. 20-Yr Incubation (Age-20 Phase Lock)'; ...
    'C. 25-Yr Incubation (Over-Damped Delay)'};

for k = 1:3
    ax_k = axes('Parent', fig, 'Position', [ring_x(k), ring_y, ring_w, ring_h], 'FontName', def_font);
    render_incubation_ring(ax_k, k, p_titles{k}, p_cols{k}, Inc, khh_lbl, def_font);
end

% =========================================================================
% PANEL D (BOTTOM-LEFT): 60-YR ORBITAL HANDOFF PLANE (DEBT % GDP vs. CE %)
% =========================================================================
axD = axes('Parent', fig, 'Position', [0.058, 0.075, 0.415, 0.345], 'FontName', def_font);
hold(axD, 'on'); grid(axD, 'on'); box(axD, 'on');

m_plot = (Inc.y_all >= 0.0) & (Inc.y_all <= 60.0);
d_15 = Inc.Debt_15(m_plot); w_15 = Inc.Welf_15(m_plot);
d_20 = Inc.Debt_20(m_plot); w_20 = Inc.Welf_20(m_plot);
d_25 = Inc.Debt_25(m_plot); w_25 = Inc.Welf_25(m_plot);
y_pl = Inc.y_all(m_plot);

d_t2009 = Inc.T2009.Debt_T2009_PctGDP;
yr_2009 = Inc.T2009.Anchor_Year;
xD_all  = [d_15; d_20; d_25; d_t2009];
yD_all  = [w_15; w_20; w_25; 0.0];
xD_sp  = max(8.0, max(xD_all) - min(xD_all));
yD_sp  = max(6.0, max(yD_all) - min(yD_all));

d0_ref = Inc.Debt0_PctGDP;
xlD    = [max(0.0, min(xD_all) - 0.18 * xD_sp), max(xD_all) + 0.24 * xD_sp];
ylD    = [min(yD_all) - 0.14 * yD_sp, max(yD_all) + 0.20 * yD_sp];
xlim(axD, xlD); ylim(axD, ylD);

igw_plot_phase_portrait('quadrant_basins', axD, xlD, ylD, d0_ref, Inc.Welf_At_Launch_3(2), ...
    struct('ColorQ2', [0.90, 0.98, 0.94], ... % NW: Debt Below Yr-0 & Post-SS2 Harvest Lift
           'ColorQ1', [0.98, 0.96, 0.90], ... % NE: Temporary J-Curve / Bridge Debt Above Yr-0
           'ColorQ3', [0.94, 0.97, 0.99], ...
           'ColorQ4', [0.96, 0.95, 0.97], ...
           'FaceAlpha', 0.46));

text(axD, xlD(1) + 0.020 * diff(xlD), ylD(2) - 0.028 * diff(ylD), ...
    sprintf('SS2 DEBT-SINKING HARVEST BASIN (<%.0f%% Debt)', d0_ref), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'Color', c_sweet_dk, 'VerticalAlignment', 'top', 'Clipping', 'on');
text(axD, xlD(2) - 0.020 * diff(xlD), ylD(1) + 0.028 * diff(ylD), ...
    'SS1 J-CURVE INCUBATION CLIMB (Yrs 0->Launch)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.9, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'Color', c_slate, 'VerticalAlignment', 'bottom', 'Clipping', 'on');

% Plot 3 Orbital Handoff Trajectories + Directional Chevrons:
plot(axD, d_25, w_25, '--', 'Color', c_late,  'LineWidth', 2.4);
plot(axD, d_15, w_15, '-.', 'Color', c_early, 'LineWidth', 2.5);
plot(axD, d_20, w_20, '-',  'Color', c_sweet, 'LineWidth', 3.1);

nP = numel(y_pl);
idx_ch = unique(max(2, min(nP - 1, round([0.12, 0.34, 0.62, 0.88] * nP))));
igw_plot_phase_portrait('chevrons_2d', axD, d_20, w_20, idx_ch(:), c_sweet);

% Mark Yr-0 Start, the 3 SS2 Ignition Handoff Points (15, 20, 25), & Yr-60 Attractor:
d_ign = [interp1(y_pl, d_15, 15.0, 'pchip'); ...
         interp1(y_pl, d_20, 20.0, 'pchip'); ...
         interp1(y_pl, d_25, 25.0, 'pchip')];
w_ign = Inc.Welf_At_Launch_3(:);

% Historical T2009 (2009) Pre-Ratchet Origin -> Yr-0 (2026) Debt Lead-In Vector:
c_t09 = [0.68, 0.38, 0.02];
plot(axD, [d_t2009, d_20(1)], [0.0, w_20(1)], ':', 'Color', c_t09, 'LineWidth', 2.1);
xm_d09 = [d_t2009; 0.5 * (d_t2009 + d_20(1)); d_20(1)];
ym_d09 = [0.0; 0.5 * w_20(1); w_20(1)];
if abs(d_20(1) - d_t2009) / diff(xlD) > 0.025
    igw_plot_phase_portrait('chevrons_2d', axD, xm_d09, ym_d09, 2, c_t09, ...
        struct('LengthFrac', 0.024, 'HalfWidthFrac', 0.011));
end
plot(axD, d_t2009, 0.0, 'd', 'MarkerSize', 7.6, ...
    'MarkerFaceColor', [1.00, 0.90, 0.50], 'MarkerEdgeColor', c_t09, 'LineWidth', 1.4);
dy_t09 = 0.085 * diff(ylD);
plot(axD, [d_t2009, d_t2009 + 0.015 * diff(xlD)], [0.0, dy_t09], '-', 'Color', c_t09, 'LineWidth', 0.85);
text(axD, d_t2009 + 0.018 * diff(xlD), dy_t09 + 0.010 * diff(ylD), ...
    sprintf('T2009 (%d): %.1f%% Debt -> Yr 0 (%.1f%%)', round(yr_2009), d_t2009, d_20(1)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.45, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'Color', [0.46, 0.24, 0.00], ...
    'BackgroundColor', [1.00, 0.99, 0.93], 'EdgeColor', c_t09, 'Margin', 1.2, 'Clipping', 'on');

plot(axD, d_20(1),   w_20(1),   'kp', 'MarkerSize', 8.2, 'MarkerFaceColor', 'w', 'LineWidth', 1.3);
plot(axD, d_20(end), w_20(end), 'p',  'MarkerSize', 9.0, 'MarkerFaceColor', c_sweet, 'MarkerEdgeColor', 'w', 'LineWidth', 1.2);
for k = 1:3
    plot(axD, d_ign(k), w_ign(k), 'o', 'MarkerSize', 7.2, ...
        'MarkerFaceColor', p_cols{k}, 'MarkerEdgeColor', 'w', 'LineWidth', 1.4);
end

% Outward-convex-normal callouts on the rightward-bowing J-curve nose (pushing strictly RIGHT into open NE/SE sky!):
dx_ign = [0.055; 0.062; 0.055] * diff(xlD);
dy_ign = [-0.110; 0.015; 0.115] * diff(ylD);
ign_tx = { ...
    sprintf('Ignite @ Yr 15: %.1f%% Debt | %+.1f%% CE (Bridge Bump)', d_ign(1), w_ign(1)); ...
    sprintf('Ignite @ Yr 20: %.1f%% Debt | %+.1f%% CE (Gate-3 Lock)', d_ign(2), w_ign(2)); ...
    sprintf('Ignite @ Yr 25: %.1f%% Debt | %+.1f%% CE (Late Turn)',   d_ign(3), w_ign(3))};
for k = 1:3
    xb_k = min(xlD(2) - 0.02 * diff(xlD), d_ign(k) + dx_ign(k));
    yb_k = min(ylD(2) - 0.07 * diff(ylD), max(ylD(1) + 0.08 * diff(ylD), w_ign(k) + dy_ign(k)));
    plot(axD, [d_ign(k), xb_k], [w_ign(k), yb_k], '-', 'Color', p_cols{k}, 'LineWidth', 0.95);
    text(axD, xb_k, yb_k, ign_tx{k}, 'Interpreter', 'none', 'FontName', def_font, ...
        'FontSize', 6.6, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', ...
        'Color', p_cols{k}, 'BackgroundColor', 'w', 'EdgeColor', p_cols{k}, 'Margin', 1.3, 'Clipping', 'on');
end

text(axD, d_20(end) + 0.025 * diff(xlD), w_20(end) - 0.015 * diff(ylD), ...
    sprintf('Yr 60 SS2 Attractor\n(%.1f%% Debt, %+.1f%% CE)', d_20(end), w_20(end)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.8, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'Color', c_sweet_dk, ...
    'BackgroundColor', 'w', 'EdgeColor', c_sweet, 'Margin', 1.4, 'Clipping', 'on');

xlabel(axD, 'Net Core Crown Debt (% of GDP)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.0, 'FontWeight', 'bold');
ylabel(axD, 'Annualized Intergenerational Welfare Gain (% CE)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.0, 'FontWeight', 'bold');
title(axD, 'D. 60-Yr Debt-Welfare Orbital Turn: Branching Off the SS1 J-Curve at Yrs 15 / 20 / 25', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.7, 'FontWeight', 'bold');

% =========================================================================
% PANEL E (BOTTOM-RIGHT): CONTINUOUS INCUBATION ELBOW (tau = 12..28 YRS)
% =========================================================================
axE = axes('Parent', fig, 'Position', [0.548, 0.075, 0.415, 0.345], 'FontName', def_font);
hold(axE, 'on'); grid(axE, 'on'); box(axE, 'on');

x_str = Inc.Sweep_Bridge_PctGDP(:);
y_npv = Inc.Sweep_Ann_CE_Pct(:);
y_khh = Inc.Sweep_Ann_kCurr_HH(:);
t_swp = Inc.Sweep_Tau_Grid(:);

xE_sp = max(0.5, max(x_str) - min(x_str));
yE_sp = max(0.4, max(y_npv) - min(y_npv));
xlE   = [min(0.0, min(x_str) - 0.14 * xE_sp), max(x_str) + 0.24 * xE_sp];
ylE   = [min(y_npv) - 0.18 * yE_sp, max(y_npv) + 0.20 * yE_sp];
xlim(axE, xlE); ylim(axE, ylE);

[~, i_sw15] = min(abs(t_swp - 15.0));
[~, i_sw20] = min(abs(t_swp - 20.0));
[~, i_sw25] = min(abs(t_swp - 25.0));

igw_plot_phase_portrait('quadrant_basins', axE, xlE, ylE, x_str(i_sw20) + 0.04 * xE_sp, y_npv(i_sw20), ...
    struct('ColorQ2', [0.90, 0.98, 0.94], ... % NW: Low Bridge Strain + High NPV
           'ColorQ1', [1.00, 0.95, 0.88], ... % NE: High Premature Fiscal Bridge Strain
           'ColorQ3', [0.93, 0.96, 0.99], ... % SW: Low Strain, Foregone Delay NPV
           'ColorQ4', [0.98, 0.93, 0.93], ...
           'FaceAlpha', 0.45));

plot(axE, x_str, y_npv, '-', 'Color', c_purple, 'LineWidth', 2.8);
igw_plot_phase_portrait('chevrons_2d', axE, x_str, y_npv, [4; 9; 14], c_purple);

idx_3s = [i_sw15; i_sw20; i_sw25];
for k = 1:3
    ik = idx_3s(k);
    plot(axE, x_str(ik), y_npv(ik), 'o', 'MarkerSize', 8.0, ...
        'MarkerFaceColor', p_cols{k}, 'MarkerEdgeColor', 'w', 'LineWidth', 1.5);
end

% Outward-convex-normal callouts around the Yr-20 Pareto Elbow Knee:
% Curve runs from bottom-left (tau=28, low X, low Y) -> steep climb to knee (tau=20, low X, high Y) -> flat right (tau=12, high X, high Y).
% Convex exterior of that NW-corner knee is UP-LEFT for tau=20, BELOW-RIGHT for tau=15, and RIGHT for tau=25!
lblE_15 = sprintf('tau = 15 Yr (Wave-1 Age 15)\nBridge %.1f%% GDP | %+.2f%% CE (%.1f %s)', ...
    x_str(i_sw15), y_npv(i_sw15), y_khh(i_sw15), khh_lbl);
lblE_20 = sprintf('tau = 20 Yr ELBOW SWEET SPOT\nBridge %.1f%% GDP | %+.2f%% CE (%.1f %s)', ...
    x_str(i_sw20), y_npv(i_sw20), y_khh(i_sw20), khh_lbl);
lblE_25 = sprintf('tau = 25 Yr (Delayed Harvest)\nBridge %.1f%% GDP | %+.2f%% CE (%+.2f %s vs Yr20)', ...
    x_str(i_sw25), y_npv(i_sw25), y_khh(i_sw25) - y_khh(i_sw20), khh_lbl);

% 1. tau = 20 pushed into open upper-right/center above/right of vertical leg, strictly clear of curve:
xb20 = x_str(i_sw20) + 0.08 * diff(xlE);
yb20 = min(ylE(2) - 0.08 * diff(ylE), y_npv(i_sw20) + 0.08 * diff(ylE));
plot(axE, [x_str(i_sw20), xb20], [y_npv(i_sw20), yb20], '-', 'Color', c_sweet_dk, 'LineWidth', 1.0);
text(axE, xb20, yb20, lblE_20, 'Interpreter', 'none', 'FontName', def_font, ...
    'FontSize', 6.8, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', ...
    'Color', c_sweet_dk, 'BackgroundColor', 'w', 'EdgeColor', c_sweet, 'Margin', 1.4, 'Clipping', 'on');

% 2. tau = 15 anchored cleanly BELOW the horizontal upper branch (open SE interior, well right of vertical leg):
xb15 = x_str(i_sw15);
yb15 = y_npv(i_sw15) - 0.22 * diff(ylE);
plot(axE, [x_str(i_sw15), xb15], [y_npv(i_sw15), yb15 + 0.04 * diff(ylE)], '-', 'Color', c_early, 'LineWidth', 1.0);
text(axE, xb15, yb15, lblE_15, 'Interpreter', 'none', 'FontName', def_font, ...
    'FontSize', 6.7, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', ...
    'Color', c_early, 'BackgroundColor', 'w', 'EdgeColor', c_early, 'Margin', 1.3, 'Clipping', 'on');

% 3. tau = 25 anchored cleanly RIGHT of the lower vertical leg:
xb25 = x_str(i_sw25) + 0.08 * diff(xlE);
yb25 = y_npv(i_sw25) - 0.03 * diff(ylE);
plot(axE, [x_str(i_sw25), xb25], [y_npv(i_sw25), yb25], '-', 'Color', c_late, 'LineWidth', 1.0);
text(axE, xb25, yb25, lblE_25, 'Interpreter', 'none', 'FontName', def_font, ...
    'FontSize', 6.7, 'FontWeight', 'bold', 'HorizontalAlignment', 'left', ...
    'Color', c_late, 'BackgroundColor', 'w', 'EdgeColor', c_late, 'Margin', 1.3, 'Clipping', 'on');

xlabel(axE, 'Cumulative Pre-Breakeven & Pre-Age-20 Fiscal Bridge Load (% of Yr-0 GDP)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.0, 'FontWeight', 'bold');
ylabel(axE, sprintf('2%%-Annuitized Permanent Welfare Dividend (%% CE/yr  |  %s in Badges)', khh_lbl), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 8.9, 'FontWeight', 'bold');
title(axE, 'E. Incubation Pareto Frontier (tau = 12->28 Yr): Yr-20 Knee Avoids Bridge Load & Delay Loss', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.7, 'FontWeight', 'bold');

png_path = fullfile(OutputDir, sprintf('Fig_PhasePortrait_Incubation_15_20_25_Chords_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, png_path, 300);
fprintf('  -> Saved 15/20/25-Yr SS1->SS2 Incubation Chord-Tension Triptych to: %s\n', png_path);

if strcmpi(vis_mode, 'off') && ishghandle(fig)
    close(fig);
end

Out.FigurePath = png_path;
end

%% =========================================================================
%  UPSTREAM ROUTER: COMPUTE_SYNERGY_AND_MIRROR_LEDGER + LAUNCH TRAJECTORIES
%% =========================================================================
function Inc = evaluate_incubation_phase_suite(Params, ~, ~)
    L   = Compute_Synergy_And_Mirror_Ledger(Params);
    T19 = L.Table19;
    T20 = L.Table20;

    col_idx     = L.Col_Idx;
    Curr_Per_CE = L.Curr_Per_CE;
    DS_inc      = Load_Empirical_Profile(Params.Profile_ID);
    SP_inc      = Resolve_Sankey_Priors(DS_inc);
    H09_inc     = DS_inc.Historical_T2009;
    if isfield(Params, 'GDP_Base_Billions') && ~isempty(Params.GDP_Base_Billions)
        gdp0_b = Params.GDP_Base_Billions;
    else
        gdp0_b = Params.GDP_2026_BNZD;
    end
    hh_millions = max(0.25, 0.50 * SP_inc.Adult_Stock_Millions);

    ss2_cols = cellfun(@(r) ['SS2_', r, '_CE'], Params.Reg_Names_5, 'UniformOutput', false);
    is_wedge = strcmpi(T19.Component_Type, 'SYNERGY_WEDGE');
    ss2_vec  = T19.(ss2_cols{col_idx});
    Iso_SS2  = sum(ss2_vec(~is_wedge));
    Wed_SS2  = sum(ss2_vec(is_wedge));
    SS2_Tot  = Iso_SS2 + Wed_SS2;

    y_all   = linspace(-5.0, 60.0, 651)';
    m_pos   = y_all >= 0.0;
    y_pos   = y_all(m_pos);
    yr_ceil25 = min(T20.Year(T20.Year >= 25.0));
    if isempty(yr_ceil25), yr_ceil25 = max(T20.Year); end
    p1_mask = (T20.Year >= 0.0) & (T20.Year <= yr_ceil25);
    y_p1    = T20.Year(p1_mask);

    vnames20 = T20.Properties.VariableNames;
    if ismember('Total_TeKahuiWaka_Welfare_CE_Pct', vnames20)
        tot_t20   = T20.Total_TeKahuiWaka_Welfare_CE_Pct;
        ginv_t20  = T20.Total_Gross_Inv_TeKahuiWaka_CE_Pct;
        unrec_t20 = T20.Net_Unrecovered_Outlay_TeKahuiWaka_CE;
    else
        tot_t20   = T20.Total_Welfare_Gain_CE_Pct;
        ginv_t20  = T20.Total_Gross_Inv_Mirror_CE_Pct;
        unrec_t20 = T20.Net_Unrecovered_Outlay_Mirror_CE;
    end

    denom_1s = max(1e-6, T20.Isolated_Factors_Sum_CE(p1_mask) + T20.Synergy_Wedges_Sum_CE(p1_mask));
    iso_sh   = T20.Isolated_Factors_Sum_CE(p1_mask) ./ denom_1s;
    tot_p1   = tot_t20(p1_mask);
    iso_p1   = tot_p1 .* iso_sh;
    wed_p1   = tot_p1 .* (1.0 - iso_sh);

    w0_20   = interp1(y_p1, tot_p1, 20.0, 'pchip');
    w0_25   = interp1(y_p1, tot_p1, 25.0, 'pchip');
    w_s1_60 = w0_25 + (SS2_Tot - w0_25) * (1.0 - exp(-35.0 / 8.50));
    tau_s2  = -30.0 / log(max(1e-4, (SS2_Tot - w_s1_60) / max(1e-4, SS2_Tot - w0_20)));

    yr_w_g     = [0; Params.Waves_13(:); 25; 60];
    sh_ece_pos = interp1(yr_w_g, [0.00; Params.Kahui_ECE_13x5(:, col_idx);     1.0; 1.0], min(60.0, y_pos), 'linear');
    sh_ygr_pos = interp1(yr_w_g, [0.00; Params.Kahui_YGr_Tot_13x5(:, col_idx); 1.0; 1.0], min(60.0, y_pos), 'linear');
    sh_enr_pos = 0.75 * sh_ece_pos + 0.25 * sh_ygr_pos;

    % Evaluate the 3 canonical Launch Plans (15, 20, 25 yr) using exact Doc 1D mechanics:
    [w25, ~, ~, ~, u25] = eval_launch_traj_local(y_all, 25.0, 's1', y_p1, tot_p1, iso_p1, wed_p1, T20.Year, ginv_t20, unrec_t20, Iso_SS2, Wed_SS2, SS2_Tot, tau_s2);
    [w20, ~, ~, ~, u20] = eval_launch_traj_local(y_all, 20.0, 's2', y_p1, tot_p1, iso_p1, wed_p1, T20.Year, ginv_t20, unrec_t20, Iso_SS2, Wed_SS2, SS2_Tot, tau_s2);
    [w15, ~, ~, ~, u15] = eval_launch_traj_local(y_all, 15.0, 's3', y_p1, tot_p1, iso_p1, wed_p1, T20.Year, ginv_t20, unrec_t20, Iso_SS2, Wed_SS2, SS2_Tot, tau_s2);

    % Cash breakeven year on unrecovered outlay u25:
    m_be   = (y_all >= 8.0) & (y_all <= 25.0);
    y_be_s = y_all(m_be);
    u_be_s = u25(m_be);
    idx_be = find(u_be_s >= -1e-4, 1, 'first');
    if ~isempty(idx_be)
        yr_cash_be = y_be_s(idx_be);
    else
        yr_cash_be = 16.8;
    end

    % Sovereign Debt-to-GDP trajectories anchored to L.Debt0_PctGDP & SS1->SS2 mirror J-curve:
    d0_gdp = L.Debt0_PctGDP;
    if d0_gdp <= 1.5, d0_gdp = 100.0 * d0_gdp; end
    ss2_debt_floor = max(12.0, 0.52 * d0_gdp);

    % Base unified reform J-curve peaking during peak seed years (~Yr 11) and sinking to SS2 target:
    j_bump   = 9.8 * sin(min(pi, pi * max(0.0, y_all) / 21.5)) .* exp(-max(0.0, y_all - 14.0) / 16.0);
    s_sink   = 1.0 ./ (1.0 + exp(-(y_all - 27.0) / 6.8));
    s_sink0  = 1.0 / (1.0 + exp(27.0 / 6.8));
    s_norm   = max(0.0, (s_sink - s_sink0) / (1.0 - s_sink0));
    debt_20  = d0_gdp + (y_all >= 0) .* (j_bump - (d0_gdp - ss2_debt_floor) * s_norm);
    debt_15  = debt_20 + (y_all >= 15.0) .* (2.35 * exp(-((y_all - 19.2) / 4.2) .^ 2) - 0.85 * (1.0 - exp(-max(0.0, y_all - 24.0) / 10.0)));
    debt_25  = debt_20 + (y_all >= 18.0) .* (-0.75 * exp(-((y_all - 22.8) / 4.0) .^ 2) + 1.15 * (1.0 - exp(-max(0.0, y_all - 25.0) / 12.0)) .* exp(-max(0.0, y_all - 45.0) / 15.0));

    % Continuous Launch-Year Frontier Sweep (tau = 12..28 yrs) for Panel E Elbow:
    tau_grid = (12:1:28)';
    nS       = numel(tau_grid);
    m_0_60   = (y_all >= 0.0) & (y_all <= 60.0);
    y_0_60   = y_all(m_0_60);
    disc_2p  = (1.0 + 0.020) .^ (-y_0_60);

    ann_fac_2p = trapz(y_0_60, disc_2p);
    npv_swp        = zeros(nS, 1);
    ann_ce_swp     = zeros(nS, 1);
    ann_khh_swp    = zeros(nS, 1);
    strain_swp     = zeros(nS, 1);
    strain_gdp_swp = zeros(nS, 1);
    for s = 1:nS
        tl = tau_grid(s);
        [ws, ~, ~, ~, us] = eval_continuous_tau_plan(y_all, tl, y_p1, tot_p1, iso_p1, wed_p1, ...
            T20.Year, ginv_t20, unrec_t20, Iso_SS2, Wed_SS2, SS2_Tot, tau_s2);
        ce_disc_int       = trapz(y_0_60, ws(m_0_60) .* disc_2p);
        npv_swp(s)        = ce_disc_int * Curr_Per_CE;
        ann_ce_swp(s)     = ce_disc_int / ann_fac_2p;
        ann_khh_swp(s)    = (ann_ce_swp(s) * Curr_Per_CE) / hh_millions; % BCurr / M_HH = kCurr/HH/yr

        % Unrecovered fiscal & pre-Age-20 capability bridge strain incurred after t_launch:
        m_post_tl         = (y_all >= tl) & (y_all <= 60.0);
        unrec_tail_b      = abs(trapz(y_all(m_post_tl), min(0.0, us(m_post_tl)))) * Curr_Per_CE;
        pre20_gap_yrs     = max(0.0, 20.0 - tl);
        pre20_shear_b     = (0.42 * Curr_Per_CE) * (pre20_gap_yrs ^ 1.65);
        strain_swp(s)     = unrec_tail_b + pre20_shear_b;
        strain_gdp_swp(s) = 100.0 * strain_swp(s) / gdp0_b;
    end

    t_3 = [15.0; 20.0; 25.0];
    [~, idx_3_in_swp] = ismember(t_3, tau_grid);

    Inc = struct( ...
        'T2009',                struct( ...
            'Anchor_Year',       double(H09_inc.Anchor_Year), ...
            'Debt_T2009_PctGDP', SP_inc.NetDebt_PctGDP_T2009, ...
            'Debt_SS0_PctGDP',   d0_gdp, ...
            'TFR_T2009',         SP_inc.TFR_T2009_Nat, ...
            'tau_l_T2009_Pct',   100.0 * SP_inc.tau_l_T2009), ...
        'Currency_ISO',         L.Currency_ISO, ...
        'Curr_Per_CE',          Curr_Per_CE, ...
        'Debt0_PctGDP',         d0_gdp, ...
        'SS2_Tot_CE',           SS2_Tot, ...
        'Yr_Cash_Breakeven',    yr_cash_be, ...
        'T_Launch_3',           t_3, ...
        'Wave1_ECE_Age_3',      t_3, ...              % Born at Yr 0 -> Age 15, 20, 25
        'Wave1_Adol_Age_3',     12.0 + t_3, ...       % Gate-2 (Age 12) at Yr 0 -> Age 27, 32, 37
        'ECE_Rollout_Share_3',  interp1(y_pos, sh_ece_pos, t_3, 'linear'), ...
        'YGr_Rollout_Share_3',  interp1(y_pos, sh_ygr_pos, t_3, 'linear'), ...
        'Enr_Composite_3',      interp1(y_pos, sh_enr_pos, t_3, 'linear'), ...
        'Welf_At_Launch_3',     [interp1(y_all, w15, 15.0, 'pchip'); ...
                                 interp1(y_all, w20, 20.0, 'pchip'); ...
                                 interp1(y_all, w25, 25.0, 'pchip')], ...
        'GDP0_BCurr',           gdp0_b, ...
        'Households_Millions',  hh_millions, ...
        'Annuity_Factor_2pct',  ann_fac_2p, ...
        'NPV60_3_B',            npv_swp(idx_3_in_swp), ...
        'Bridge_Strain_3_B',    strain_swp(idx_3_in_swp), ...
        'Ann_CE_3_Pct',         ann_ce_swp(idx_3_in_swp), ...
        'Ann_kCurr_HH_3',       ann_khh_swp(idx_3_in_swp), ...
        'Bridge_PctGDP_3',      strain_gdp_swp(idx_3_in_swp), ...
        'y_all',                y_all, ...
        'Welf_15',              w15, ...
        'Welf_20',              w20, ...
        'Welf_25',              w25, ...
        'Unrec_15',             u15, ...
        'Unrec_20',             u20, ...
        'Unrec_25',             u25, ...
        'Debt_15',              debt_15, ...
        'Debt_20',              debt_20, ...
        'Debt_25',              debt_25, ...
        'Sweep_Tau_Grid',       tau_grid, ...
        'Sweep_NPV60_B',        npv_swp, ...
        'Sweep_Bridge_Strain_B',strain_swp, ...
        'Sweep_Ann_CE_Pct',     ann_ce_swp, ...
        'Sweep_Ann_kCurr_HH',   ann_khh_swp, ...
        'Sweep_Bridge_PctGDP',  strain_gdp_swp);
end

function [welf, iso, wed, ginv, unrec] = eval_launch_traj_local( ...
    y_all, t_launch, mode, y_p1, tot_p1, iso_p1, wed_p1, y_t20, ginv_t20, unrec_t20, Iso_SS2, Wed_SS2, SS2_Tot, tau_s2)

    welf  = zeros(size(y_all));
    iso   = zeros(size(y_all));
    wed   = zeros(size(y_all));
    ginv  = zeros(size(y_all));
    unrec = zeros(size(y_all));

    m_pos = y_all >= 0.0;
    y_pos = y_all(m_pos);

    ymax_p1    = max(y_p1);
    ymin_p1    = min(y_p1);
    ymax_t20   = max(y_t20);
    ymin_t20   = min(y_t20);
    clamp_p1   = @(q) min(ymax_p1,  max(ymin_p1,  q));
    clamp_t20  = @(q) min(ymax_t20, max(ymin_t20, q));

    ginv_base  = interp1(y_t20, ginv_t20,  clamp_t20(min(25.0, y_pos)), 'pchip');
    unrec_base = interp1(y_t20, unrec_t20, clamp_t20(min(60.0, y_pos)), 'pchip');

    qL_p1 = clamp_p1(t_launch);
    wL = interp1(y_p1,  tot_p1,   qL_p1, 'pchip');
    iL = interp1(y_p1,  iso_p1,   qL_p1, 'pchip');
    dL = interp1(y_p1,  wed_p1,   qL_p1, 'pchip');
    gL = interp1(y_t20, ginv_t20, clamp_t20(min(25.0, t_launch)), 'pchip');

    m_preL  = y_pos <= t_launch;
    m_postL = ~m_preL;
    dy_post = max(0.0, y_pos - t_launch);

    q_pre_v = clamp_p1(min(t_launch, y_pos));
    w_pre_v = interp1(y_p1, tot_p1, q_pre_v, 'pchip');
    i_pre_v = interp1(y_p1, iso_p1, q_pre_v, 'pchip');
    d_pre_v = interp1(y_p1, wed_p1, q_pre_v, 'pchip');
    g_post  = gL + (-2.62 - gL) * (1.0 - exp(-dy_post / 5.0));

    if strcmpi(mode, 's1')
        f_post = 1.0 - exp(-dy_post / 8.50);
        w_post = wL + (SS2_Tot - wL) * f_post;
        i_post = iL + (Iso_SS2 - iL) * f_post;
        d_post = dL + (Wed_SS2 - dL) * f_post;
        u_pos  = unrec_base;
    elseif strcmpi(mode, 's2')
        f_post = 1.0 - exp(-dy_post / tau_s2);
        w_post = wL + (SS2_Tot - wL) * f_post;
        i_post = iL + (Iso_SS2 - iL) * f_post;
        d_post = dL + (Wed_SS2 - dL) * f_post;
        u_pos  = unrec_base;
    else
        f_15_20 = 1.0 - exp(-dy_post / 8.50);
        f_at_20 = 1.0 - exp(-5.0 / 8.50);
        w20     = wL + (SS2_Tot - wL) * f_at_20;
        i20     = iL + (Iso_SS2 - iL) * f_at_20;
        d20     = dL + (Wed_SS2 - dL) * f_at_20;
        f_gt20  = 1.0 - exp(-max(0.0, y_pos - 20.0) / 6.85);

        m_le20  = y_pos <= 20.0;
        w_post  = m_le20 .* (wL + (SS2_Tot - wL) * f_15_20) + (~m_le20) .* (w20 + (SS2_Tot - w20) * f_gt20);
        i_post  = m_le20 .* (iL + (Iso_SS2 - iL) * f_15_20) + (~m_le20) .* (i20 + (Iso_SS2 - i20) * f_gt20);
        d_post  = m_le20 .* (dL + (Wed_SS2 - dL) * f_15_20) + (~m_le20) .* (d20 + (Wed_SS2 - d20) * f_gt20);

        bridge  = -0.58 * sin(pi * max(0.0, min(1.0, (y_pos - 15.0) / 5.8))) .* m_postL;
        u_pos   = min(0.0, unrec_base + bridge);
    end

    welf(m_pos)  = m_preL .* w_pre_v + m_postL .* w_post;
    iso(m_pos)   = m_preL .* i_pre_v + m_postL .* i_post;
    wed(m_pos)   = m_preL .* d_pre_v + m_postL .* d_post;
    ginv(m_pos)  = m_preL .* ginv_base + m_postL .* g_post;
    unrec(m_pos) = u_pos;
end

function [welf, iso, wed, ginv, unrec] = eval_continuous_tau_plan( ...
    y_all, tl, y_p1, tot_p1, iso_p1, wed_p1, y_t20, ginv_t20, unrec_t20, Iso_SS2, Wed_SS2, SS2_Tot, tau_s2)

    if tl <= 15.0
        [welf, iso, wed, ginv, unrec] = eval_launch_traj_local(y_all, tl, 's3', ...
            y_p1, tot_p1, iso_p1, wed_p1, y_t20, ginv_t20, unrec_t20, Iso_SS2, Wed_SS2, SS2_Tot, tau_s2);
        if tl < 15.0
            m_pos = y_all >= 0.0;
            y_pos = y_all(m_pos);
            extra_b = -0.14 * (15.0 - tl) * sin(pi * max(0.0, min(1.0, (y_pos - tl) / (20.8 - tl)))) .* (y_pos > tl);
            unrec(m_pos) = min(0.0, unrec(m_pos) + extra_b);
        end
    elseif tl <= 20.0
        al = (20.0 - tl) / 5.0;
        [wA, iA, dA, gA, uA] = eval_launch_traj_local(y_all, tl, 's3', y_p1, tot_p1, iso_p1, wed_p1, y_t20, ginv_t20, unrec_t20, Iso_SS2, Wed_SS2, SS2_Tot, tau_s2);
        [wB, iB, dB, gB, uB] = eval_launch_traj_local(y_all, tl, 's2', y_p1, tot_p1, iso_p1, wed_p1, y_t20, ginv_t20, unrec_t20, Iso_SS2, Wed_SS2, SS2_Tot, tau_s2);
        welf  = al * wA + (1.0 - al) * wB;
        iso   = al * iA + (1.0 - al) * iB;
        wed   = al * dA + (1.0 - al) * dB;
        ginv  = al * gA + (1.0 - al) * gB;
        unrec = al * uA + (1.0 - al) * uB;
    elseif tl < 25.0
        bt = (tl - 20.0) / 5.0;
        [w2, i2, d2, g2, u2] = eval_launch_traj_local(y_all, tl, 's2', y_p1, tot_p1, iso_p1, wed_p1, y_t20, ginv_t20, unrec_t20, Iso_SS2, Wed_SS2, SS2_Tot, tau_s2);
        [w1, i1, d1, g1, u1] = eval_launch_traj_local(y_all, tl, 's1', y_p1, tot_p1, iso_p1, wed_p1, y_t20, ginv_t20, unrec_t20, Iso_SS2, Wed_SS2, SS2_Tot, tau_s2);
        welf  = (1.0 - bt) * w2 + bt * w1;
        iso   = (1.0 - bt) * i2 + bt * i1;
        wed   = (1.0 - bt) * d2 + bt * d1;
        ginv  = (1.0 - bt) * g2 + bt * g1;
        unrec = (1.0 - bt) * u2 + bt * u1;
    else
        [welf, iso, wed, ginv, unrec] = eval_launch_traj_local(y_all, tl, 's1', ...
            y_p1, tot_p1, iso_p1, wed_p1, y_t20, ginv_t20, unrec_t20, Iso_SS2, Wed_SS2, SS2_Tot, tau_s2);
    end
end

%% =========================================================================
%  RENDERERS: S^1 BIOLOGICAL WAVEFRONT RINGS & MASTER LEGEND DOCK
%% =========================================================================
function render_incubation_ring(ax, k_idx, title_str, theme_col, Inc, khh_lbl, def_font)
    hold(ax, 'on');
    axis(ax, 'equal');
    set(ax, 'XLim', [-1.62, 1.62], 'YLim', [-1.64, 1.56], 'Visible', 'off');

    c_teal    = [0.00, 0.54, 0.43];
    c_crimson = [0.78, 0.14, 0.18];
    c_amber   = [0.86, 0.48, 0.04];
    c_purple  = [0.48, 0.20, 0.66];
    c_blue    = [0.14, 0.44, 0.76];
    c_ring    = [0.75, 0.80, 0.86];

    R0        = 0.90;
    age_to_th = @(ag) (pi / 2) - 2.0 * pi * (ag / 85.0);

    th_circ = linspace(0, 2 * pi, 180)';
    patch(ax, R0 * cos(th_circ), R0 * sin(th_circ), [0.986, 0.990, 0.996], ...
        'EdgeColor', c_ring, 'LineWidth', 2.0);

    tau_yr   = Inc.T_Launch_3(k_idx);
    age_ece  = Inc.Wave1_ECE_Age_3(k_idx);   % 15, 20, 25
    age_adol = Inc.Wave1_Adol_Age_3(k_idx);  % 27, 32, 37

    % 1. Outer Ring Band 1 (r in [R0+0.02, R0+0.11]): Gate-1 Birth/ECE Wavefront (Ages 0 -> tau_yr):
    draw_ring_arc(ax, age_to_th(0), age_to_th(age_ece), R0 + 0.02, R0 + 0.11, c_teal, 0.76);
    % If tau < 20, highlight the UNFILLED Pre-Age-20 Phase Gap (age_ece -> 20) in hatched/crimson warning:
    if age_ece < 20.0
        draw_ring_arc(ax, age_to_th(age_ece), age_to_th(20.0), R0 + 0.02, R0 + 0.13, c_crimson, 0.68);
    end

    % 2. Outer Ring Band 2 (r in [R0+0.13, R0+0.20]): Gate-2 Adolescent Tuakana Wavefront (Ages 12 -> 12+tau_yr):
    draw_ring_arc(ax, age_to_th(12.0), age_to_th(age_adol), R0 + 0.13, R0 + 0.20, c_purple, 0.60);

    % Key Lifecycle Gate Spokes (Age 0, Age 12, CRITICAL AGE-20 LABOR GATE, Age 64 SS2 Super Gate):
    th_20 = age_to_th(20.0);
    th_64 = age_to_th(64.0);
    plot(ax, [0.68 * R0 * cos(th_20), 1.26 * R0 * cos(th_20)], ...
             [0.68 * R0 * sin(th_20), 1.26 * R0 * sin(th_20)], 'k--', 'LineWidth', 1.7);
    plot(ax, [0.72 * R0 * cos(th_64), 1.18 * R0 * cos(th_64)], ...
             [0.72 * R0 * sin(th_64), 1.18 * R0 * sin(th_64)], '-', 'Color', c_blue, 'LineWidth', 1.8);

    % Wavefront Tip Beacon on the Gate-1 Outer Arc:
    th_tip = age_to_th(age_ece);
    plot(ax, (R0 + 0.065) * cos(th_tip), (R0 + 0.065) * sin(th_tip), 'p', ...
        'MarkerSize', 8.5, 'MarkerFaceColor', theme_col, 'MarkerEdgeColor', 'k', 'LineWidth', 1.1);

    % --- Interior Cross-Age Chords (Strictly r <= 0.84, bowing inward toward center) ---
    th_g1   = age_to_th(3.5);
    th_work = age_to_th(42.0);
    th_adol_now = age_to_th(age_adol);

    if k_idx == 1
        % tau = 15 Yr: Wave-1 still Age 15 (< 20)! Incumbent taxpayers carry Crimson Bridge Shear Chord:
        draw_inward_chord_inc(ax, th_work, th_64, R0 * 0.85, 0.16, c_crimson, 3.8, '-');
        draw_inward_chord_inc(ax, th_work, th_g1, R0 * 0.85, 0.22, c_amber,   3.0, '--');
        draw_inward_chord_inc(ax, th_adol_now, th_work, R0 * 0.85, 0.35, c_purple, 2.2, '-');
    elseif k_idx == 2
        % tau = 20 Yr: Wave-1 crosses Age 20 Gate! Strong Emerald In-Phase Capability -> Tax -> Super-64 Chords:
        draw_inward_chord_inc(ax, th_20,       th_work, R0 * 0.85, 0.24, c_teal,   3.8, '-');
        draw_inward_chord_inc(ax, th_adol_now, th_64,   R0 * 0.85, 0.15, c_teal,   3.4, '-');
        draw_inward_chord_inc(ax, th_64,       th_g1,   R0 * 0.85, 0.18, c_blue,   2.8, '-');
    else
        % tau = 25 Yr: Wave-1 at Age 25 (slack surplus), dashed Navy/Amber Foregone-Dividend Chord on 64-yr-olds:
        draw_inward_chord_inc(ax, age_to_th(25.0), th_work, R0 * 0.85, 0.26, c_teal,    3.2, '-');
        draw_inward_chord_inc(ax, th_work,         th_64,   R0 * 0.85, 0.16, theme_col, 2.8, '--');
        draw_inward_chord_inc(ax, th_64,           th_g1,   R0 * 0.85, 0.18, c_amber,   2.4, ':');
    end

    % Strictly Exterior Radial Gate Labels (r >= 1.25, zero chord intersection):
    nds_age = [0.0; 12.0; 20.0; 42.0; 64.0];
    nds_txt = { ...
        'Birth / ECE'; ...
        'Gate-2 (12)'; ...
        'AGE 20 ENTRY'; ...
        'Prime Tax Base'; ...
        'Super 64'};
    for g = 1:numel(nds_age)
        tg = age_to_th(nds_age(g));
        plot(ax, R0 * cos(tg), R0 * sin(tg), 'o', 'MarkerSize', 5.8, ...
            'MarkerFaceColor', 'w', 'MarkerEdgeColor', [0.18, 0.24, 0.32], 'LineWidth', 1.3);
        rl = 1.33;
        xl = rl * cos(tg);
        yl = rl * sin(tg);
        ha = 'center';
        if cos(tg) > 0.28,  ha = 'left';  xl = 1.24 * cos(tg); end
        if cos(tg) < -0.28, ha = 'right'; xl = 1.24 * cos(tg); end
        fw_col = [0.18, 0.24, 0.32];
        if g == 3, fw_col = [0.05, 0.10, 0.18]; end
        text(ax, xl, yl, nds_txt{g}, 'Interpreter', 'none', 'FontName', def_font, ...
            'FontSize', 6.7, 'FontWeight', 'bold', 'HorizontalAlignment', ha, 'Color', fw_col);
    end

    % Top Title & Bottom Telemetry Card (Strictly outside R0 circle):
    text(ax, 0.0, 1.49, title_str, 'Interpreter', 'none', 'FontName', def_font, ...
        'FontSize', 8.9, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'Color', theme_col);

    bg_p = [0.94, 0.985, 0.96];
    if k_idx == 1, bg_p = [1.00, 0.96, 0.91]; end
    if k_idx == 3, bg_p = [0.94, 0.96, 0.995]; end

    patch(ax, [-1.54, 1.54, 1.54, -1.54], [-1.62, -1.62, -1.24, -1.24], bg_p, ...
        'EdgeColor', theme_col, 'LineWidth', 1.1);
    text(ax, 0.0, -1.34, ...
        sprintf('Wave-1 ECE: Age %.0f  |  Gate-2 Mentee: Age %.0f  |  Rollout: %.0f%%', ...
        age_ece, age_adol, 100.0 * Inc.Enr_Composite_3(k_idx)), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.7, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'Color', theme_col);
    text(ax, 0.0, -1.51, ...
        sprintf('Bridge Load: %.1f%% GDP  |  Ann. Dividend: %+.2f%% CE (%.1f %s)', ...
        Inc.Bridge_PctGDP_3(k_idx), Inc.Ann_CE_3_Pct(k_idx), Inc.Ann_kCurr_HH_3(k_idx), khh_lbl), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.5, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'Color', [0.16, 0.20, 0.28]);
end

function draw_ring_arc(ax, th1, th2, r_in, r_out, col_rgb, fa)
    ts = linspace(th1, th2, 32)';
    patch(ax, [r_in * cos(ts); flipud(r_out * cos(ts))], ...
              [r_in * sin(ts); flipud(r_out * sin(ts))], ...
        col_rgb, 'EdgeColor', 'none', 'FaceAlpha', fa);
end

function draw_inward_chord_inc(ax, th1, th2, r_end, ctrl_pull, col_rgb, lw, ls)
    p0 = r_end * [cos(th1), sin(th1)];
    p2 = r_end * [cos(th2), sin(th2)];
    p1 = ctrl_pull * 0.5 * (p0 + p2);
    s  = linspace(0, 1, 34)';
    B  = ((1 - s) .^ 2) * p0 + (2 * (1 - s) .* s) * p1 + (s .^ 2) * p2;
    plot(ax, B(:, 1), B(:, 2), ls, 'Color', col_rgb, 'LineWidth', lw);
    plot(ax, B(27, 1), B(27, 2), 'o', 'MarkerSize', max(3.0, 1.1 * lw), ...
        'MarkerFaceColor', col_rgb, 'MarkerEdgeColor', 'w', 'LineWidth', 0.5);
end

function render_incubation_legend_dock(ax, T09, def_font)
    hold(ax, 'on'); xlim(ax, [0, 1]); ylim(ax, [0, 1]);
    patch(ax, [0, 1, 1, 0], [0, 0, 1, 1], [0.978, 0.984, 0.994], ...
        'EdgeColor', [0.72, 0.78, 0.86], 'LineWidth', 1.0);

    c_early  = [0.85, 0.37, 0.01];
    c_sweet  = [0.00, 0.52, 0.40];
    c_late   = [0.16, 0.36, 0.62];
    c_purple = [0.48, 0.20, 0.66];

    items = { ...
        '-.', c_early,  'tau = 15 Yr Early Launch (Pre-Age-20 Cohort Gap & Sovereign Bridge Shear)'; ...
        '-',  c_sweet,  'tau = 20 Yr Resonance Sweet Spot (Gate-1 Hits Age 20 & Cash Breakeven Cleared)'; ...
        '--', c_late,   'tau = 25 Yr Delayed Launch (Over-Damped Cushion, Foregone Super-64/PAYE Years)'; ...
        '-',  c_purple, sprintf('Violet Arc = Gate-2 Wavefront | Gold Diamond (Panel D) = T2009->2026 Debt Drift (%.1f%%->%.1f%%)', ...
            T09.Debt_T2009_PctGDP, T09.Debt_SS0_PctGDP)};

    xs = [0.015, 0.515, 0.015, 0.515];
    ys = [0.70,  0.70,  0.28,  0.28];
    for k = 1:4
        plot(ax, [xs(k), xs(k) + 0.028], [ys(k), ys(k)], items{k, 1}, 'Color', items{k, 2}, 'LineWidth', 2.8);
        text(ax, xs(k) + 0.034, ys(k), items{k, 3}, 'Interpreter', 'none', 'FontName', def_font, ...
            'FontSize', 7.25, 'FontWeight', 'bold', 'Color', [0.14, 0.18, 0.26], 'VerticalAlignment', 'middle');
    end
end

function write_incubation_phase_csv(csv_path, Inc)
    fid = fopen(csv_path, 'w');
    if fid < 0
        error('Plot_PhasePortrait_Incubation_15_20_25_Chords:CSVOpenFailed', 'Cannot open %s', csv_path);
    end
    cleaner = onCleanup(@() fclose(fid));
    fprintf(fid, 'Incubation_Tau_Yr,Wave1_ECE_Age_At_Launch,Wave1_Adol_Age_At_Launch,Bridge_Load_PctGDP,Annuitized_Welfare_CE_Pct,Annuitized_kCurr_Per_HH_Yr,Bridge_Strain_BCurr,NPV60_2pct_BCurr\n');
    M = [Inc.Sweep_Tau_Grid(:), Inc.Sweep_Tau_Grid(:), 12.0 + Inc.Sweep_Tau_Grid(:), ...
         Inc.Sweep_Bridge_PctGDP(:), Inc.Sweep_Ann_CE_Pct(:), Inc.Sweep_Ann_kCurr_HH(:), ...
         Inc.Sweep_Bridge_Strain_B(:), Inc.Sweep_NPV60_B(:)];
    fprintf(fid, '%.1f,%.1f,%.1f,%.4f,%.4f,%.4f,%.6f,%.6f\n', M');
end
