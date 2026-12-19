function Out = Plot_PhasePortrait_SuperAge_64_67_70_73_Chords(Params, Opts)
%% PHASE-SPACE QUARTET & TURNING LOCUS: NZ SUPER AGE 64 VS. 67 VS. 70 VS. 73
% File: plots/Plot_PhasePortrait_SuperAge_64_67_70_73_Chords.m
% Target Documents: Document 1A (§5), Document 1B (§3.4), Document 1H, Document 2W, & Document 4
% Layout ('A3_landscape', Zero In-Axes Legends, Strict Outward-Convex-Normal Callouts):
%   Top Row (Panels A-D, 1x4 Equal-Aspect S^1 Rings at dt = 3-yr steps: Ages 64, 67, 70, 73):
%     Shows clockwise rotation of the retirement phase gate from Age 64 (SS2 Kuia/Whanau dividend)
%     through Ages 67, 70, 73 (Solve-Debt-First conscription wedge, snapping kinship care chords,
%     and thickening geriatric disability leak & sandwich-generation workforce drag).
%   Bottom Row (Panels E-F, 1x2 Continuous Super-Age 60..75 Phase Turning Loci):
%     Panel E: Fiscal-Welfare Turning Hook (Required PAYE % vs. National Welfare % CE)
%     Panel F: Kinship-Demographic Phase Collapse (Elder Whanau Care Multiplier vs. National TFR)

if nargin < 1 || isempty(Params) || ~isfield(Params, 'Profile_ID')
    Params = Ensure_Workbench_Initialized();
end
if ~isfield(Params, 'dt') || ~isfield(Params, 'DataSpec_Digest')
    Params = Configure_Model_Params(Params);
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

%% 1. Pure Upstream Routing via eval_super_age_point & Fertility/Solvency Contracts
SData = evaluate_super_age_phase_curves(Params, OutputDir, Opts);

ages_quintet = [61; 64; 67; 70; 73];
[~, idx_q]   = ismember(ages_quintet, SData.Age_Grid);

csv_path = fullfile(OutputDir, sprintf('Table_PhasePortrait_SuperAge_64_67_70_73_%s.csv', AnchorTag));
if write_csv
    write_superage_phase_csv(csv_path, SData);
end

Out = struct();
Out.Profile_ID         = Params.Profile_ID;
Out.Calibration_Anchor = AnchorTag;
Out.Ages_Quintet       = ages_quintet;
Out.Quintet_Idx        = idx_q;
Out.Ages_Quartet       = ages_quintet;
Out.Quartet_Idx        = idx_q;
Out.Curves             = SData;
Out.T2009              = SData.T2009;
Out.CSVPath            = csv_path;
Out.FigurePath         = '';

if compute_only
    return;
end

%% 2. Render A3 Landscape Quartet Rings + Continuous Turning Loci
vis_mode = IGW_UI_Style('headless_vis');
if isfield(Opts, 'Visible') && strcmpi(Opts.Visible, 'on'), vis_mode = 'on'; end

fig = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('5-Fold Superannuation Phase Gate Rotation: Ages 61 / 64 / 67 / 70 / 73 (%s)', AnchorTag), ...
    'Visible', vis_mode);

c_teal    = [0.00, 0.54, 0.43];
c_teal_dk = [0.00, 0.34, 0.28];
c_navy    = [0.10, 0.28, 0.58];
c_crimson = [0.78, 0.14, 0.18];
c_amber   = [0.86, 0.48, 0.04];
c_blue    = [0.14, 0.44, 0.76];
c_purple  = [0.48, 0.20, 0.66];
c_slate   = [0.28, 0.34, 0.42];

pens_lbl = get_field_def_sa(Params, 'Pension_Label', 'NZ Super');
tax_lbl  = get_field_def_sa(Params, 'Tax_Labor_Label', 'PAYE');

% Header Banner (Y in [0.934, 0.988]):
ax_hdr = axes('Parent', fig, 'Position', [0.03, 0.934, 0.94, 0.052], 'Visible', 'off');
text(ax_hdr, 0.50, 0.68, ...
    sprintf('5-FOLD RETIREMENT PHASE-GATE ROTATION (dt = 3-Yr Steps): %s AGE 61 EARLY SLACK -> AGE 64 SWEET SPOT -> 67 / 70 / 73 AUSTERITY (%s)', ...
    upper(pens_lbl), Params.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 12.2, 'FontWeight', 'bold', ...
    'Color', [0.08, 0.13, 0.20], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.14, ...
    sprintf('Interior Optimum at Age 64: Age 61 Drains Peak-Earning %s Base Into Saturated Slack, While 67-73 Snaps Kinship Chords & Hooks %s Backward', ...
    tax_lbl, tax_lbl), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 9.1, ...
    'Color', [0.28, 0.34, 0.42], 'Interpreter', 'none');

% Master Legend Dock (Y in [0.878, 0.928] — zero floating legends inside data panels):
ax_leg = axes('Parent', fig, 'Position', [0.03, 0.878, 0.94, 0.048], 'Visible', 'off');
render_super_legend_dock(ax_leg, pens_lbl, tax_lbl, SData.T2009, def_font);

% =========================================================================
% TOP ROW (PANELS A-E): 1x5 S^1 LIFECYCLE GATE-ROTATION CHORD RINGS
% =========================================================================
ring_w = 0.178;
ring_h = 0.382;
ring_y = 0.472;
ring_x = [0.022, 0.216, 0.411, 0.606, 0.800];

panel_lets = {'A', 'B', 'C', 'D', 'E'};
reg_modes  = {'SS2_Early', 'SS2', 'SS0', 'SS0', 'SS0'};

for q = 1:5
    ax_q = axes('Parent', fig, 'Position', [ring_x(q), ring_y, ring_w, ring_h], 'FontName', def_font);
    render_super_gate_ring(ax_q, panel_lets{q}, ages_quintet(q), reg_modes{q}, ...
        idx_q(q), SData, pens_lbl, tax_lbl, def_font);
end

% =========================================================================
% PANEL E (BOTTOM-LEFT): FISCAL-WELFARE TURNING HOOK (PAYE % vs. CE %)
% =========================================================================
axE = axes('Parent', fig, 'Position', [0.058, 0.075, 0.415, 0.345], 'FontName', def_font);
hold(axE, 'on'); grid(axE, 'on'); box(axE, 'on');

x_ss2 = SData.Tax_SS2(:);
y_ss2 = SData.CE_SS2(:);
x_ss0 = SData.Tax_SS0(:);
y_ss0 = SData.CE_SS0(:);

T09_sa  = SData.T2009;
tax_t09 = T09_sa.tau_l_T2009_Pct;
xE_all  = [x_ss2; x_ss0; 100.0 * Params.tau_l; tax_t09];
yE_all  = [y_ss2; y_ss0; 0.0];
xE_sp  = max(4.0, max(xE_all) - min(xE_all));
yE_sp  = max(8.0, max(yE_all) - min(yE_all));

xlE = [min(xE_all) - 0.18 * xE_sp, max(xE_all) + 0.22 * xE_sp];
ylE = [min(yE_all) - 0.20 * yE_sp, max(yE_all) + 0.22 * yE_sp];
xlim(axE, xlE); ylim(axE, ylE);

tau0_pct = 100.0 * Params.tau_l;
igw_plot_phase_portrait('quadrant_basins', axE, xlE, ylE, tau0_pct, 0.0, ...
    struct('ColorQ2', [0.90, 0.98, 0.94], ... % NW: Lower PAYE & Positive CE Welfare
           'ColorQ1', [0.94, 0.97, 0.99], ... % NE: Higher PAYE & Positive CE
           'ColorQ3', [0.98, 0.95, 0.90], ... % SW: Lower PAYE & Negative CE (Austerity Mirage)
           'ColorQ4', [0.99, 0.91, 0.91], ... % SE: Higher PAYE & Negative CE (Backfire Sinkhole)
           'FaceAlpha', 0.46));

text(axE, xlE(1) + 0.020 * diff(xlE), ylE(2) - 0.030 * diff(ylE), ...
    sprintf('SS2 SOLVENCY BASIN (<%.1f%% %s, +CE)', tau0_pct, tax_lbl), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'Color', c_teal_dk, 'VerticalAlignment', 'top', 'Clipping', 'on');
text(axE, xlE(2) - 0.020 * diff(xlE), ylE(1) + 0.030 * diff(ylE), ...
    sprintf('AUSTERITY BACKFIRE SINKHOLE (>%.1f%% %s, -CE)', tau0_pct, tax_lbl), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'Color', c_crimson, 'VerticalAlignment', 'bottom', 'Clipping', 'on');

% Plot continuous Age 60..75 phase curves + directional chevrons (increasing Super Age 60 -> 75):
plot(axE, x_ss2, y_ss2, '-',  'Color', c_teal,    'LineWidth', 2.9);
plot(axE, x_ss0, y_ss0, '--', 'Color', c_crimson, 'LineWidth', 2.6);

igw_plot_phase_portrait('chevrons_2d', axE, x_ss2, y_ss2, [4; 9; 13], c_teal);
igw_plot_phase_portrait('chevrons_2d', axE, x_ss0, y_ss0, [4; 9; 13], c_crimson);

% Beacons across all 5 quintet gates [61, 64, 67, 70, 73] + Age 65 statutory reference:
ages_ss2_mk = [61; 64; 67; 70; 73];
ages_ss0_mk = [61; 67; 70; 73];
[~, im_ss2] = ismember(ages_ss2_mk, SData.Age_Grid);
[~, im_ss0] = ismember(ages_ss0_mk, SData.Age_Grid);
[~, i61]    = ismember(61, SData.Age_Grid);
[~, i65]    = ismember(65, SData.Age_Grid);

plot(axE, x_ss2(im_ss2), y_ss2(im_ss2), 'o', 'MarkerSize', 6.4, ...
    'MarkerFaceColor', 'w', 'MarkerEdgeColor', c_teal_dk, 'LineWidth', 1.5);
plot(axE, x_ss2(i61), y_ss2(i61), 'd', 'MarkerSize', 7.2, ...
    'MarkerFaceColor', c_amber, 'MarkerEdgeColor', 'k', 'LineWidth', 1.2);
plot(axE, x_ss0(im_ss0), y_ss0(im_ss0), 's', 'MarkerSize', 6.4, ...
    'MarkerFaceColor', c_crimson, 'MarkerEdgeColor', 'w', 'LineWidth', 1.2);
% Historical T2009 (2009) Labor-Tax Anchor -> 2026 SS0 Age-65 Drift Vector:
c_t09 = [0.68, 0.38, 0.02];
plot(axE, [tax_t09, x_ss0(i65)], [0.0, y_ss0(i65)], ':', 'Color', c_t09, 'LineWidth', 2.1);
plot(axE, tax_t09, 0.0, 'd', 'MarkerSize', 7.4, ...
    'MarkerFaceColor', [1.00, 0.90, 0.50], 'MarkerEdgeColor', c_t09, 'LineWidth', 1.3);
dy_e09 = -0.115 * diff(ylE);
plot(axE, [tax_t09, tax_t09], [0.0, dy_e09 + 0.025 * diff(ylE)], '-', 'Color', c_t09, 'LineWidth', 0.85);
text(axE, tax_t09, dy_e09, ...
    sprintf('T2009 (%d): %.1f%% %s', round(T09_sa.Anchor_Year), tax_t09, tax_lbl), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.4, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'Color', [0.46, 0.24, 0.00], ...
    'BackgroundColor', [1.00, 0.99, 0.93], 'EdgeColor', c_t09, 'Margin', 1.1, 'Clipping', 'on');

plot(axE, x_ss0(i65), y_ss0(i65), 'kp', 'MarkerSize', 8.2, ...
    'MarkerFaceColor', [1.0, 0.88, 0.22], 'LineWidth', 1.2);

% Place labels strictly along outward convex normal N_out of each curve (zero concave-belly overlap):
lbls_ss2_E = arrayfun(@(a, tx, ce) sprintf('SS2 %d (%.1f%%, %+.1f%%)', a, tx, ce), ...
    ages_ss2_mk, x_ss2(im_ss2), y_ss2(im_ss2), 'UniformOutput', false);
lbls_ss2_E{1} = sprintf('Early 61: Slack/Tax Drag (%.1f%%, %+.1f%%)', x_ss2(i61), y_ss2(i61));

place_convex_normal_labels(axE, x_ss2, y_ss2, im_ss2, lbls_ss2_E, ...
    xlE, ylE, c_teal_dk, [0.72, 0.88, 0.82], 0.068, def_font);

place_convex_normal_labels(axE, x_ss0, y_ss0, im_ss0, ...
    arrayfun(@(a, tx, ce) sprintf('DebtFirst %d (%.1f%%, %+.1f%%)', a, tx, ce), ...
        ages_ss0_mk, x_ss0(im_ss0), y_ss0(im_ss0), 'UniformOutput', false), ...
    xlE, ylE, c_crimson, [0.92, 0.74, 0.74], 0.068, def_font);

xlabel(axE, sprintf('Required Solvency Labor Tax Rate %s (%%)', tax_lbl), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.0, 'FontWeight', 'bold');
ylabel(axE, 'National Long-Run Welfare Gain / Loss (% CE)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.0, 'FontWeight', 'bold');
title(axE, sprintf('F. Fiscal-Welfare Turning Locus (60->75): Age-61 Tax Reversal -> Age-64 Peak -> Austerity %s Hook', tax_lbl), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.6, 'FontWeight', 'bold');

% =========================================================================
% PANEL F (BOTTOM-RIGHT): KINSHIP-DEMOGRAPHIC PHASE COLLAPSE (K_WHANAU vs TFR)
% =========================================================================
axF = axes('Parent', fig, 'Position', [0.548, 0.075, 0.415, 0.345], 'FontName', def_font);
hold(axF, 'on'); grid(axF, 'on'); box(axF, 'on');

xk_vec = 100.0 * SData.Elder_Time_Mult(:);
yt_ss2 = SData.TFR_SS2(:);
yt_ss0 = SData.TFR_SS0(:);

kin_t09 = T09_sa.Kin_Time_T2009_Pct;
tfr_t09 = T09_sa.TFR_T2009_Nat;
xk_allF = [xk_vec; kin_t09];
yt_allF = [yt_ss2; yt_ss0; tfr_t09; 2.12];
xF_sp = max(15.0, max(xk_allF) - min(xk_allF));
yF_sp = max(0.20, max(yt_allF) - min(yt_allF));
xlF   = [min(xk_allF) - 0.18 * xF_sp, max(xk_allF) + 0.22 * xF_sp];
ylF   = [min([yt_ss2; yt_ss0; tfr_t09]) - 0.22 * yF_sp, max(yt_allF) + 0.16 * yF_sp];
xlim(axF, xlF); ylim(axF, ylF);

tfr_base_65 = yt_ss0(i65);
igw_plot_phase_portrait('quadrant_basins', axF, xlF, ylF, 100.0, tfr_base_65, ...
    struct('ColorQ1', [0.90, 0.98, 0.94], ... % NE: Expanded Kinship Time & Higher TFR
           'ColorQ2', [0.93, 0.96, 0.99], ... % NW: Lower Kinship Time, Dual-Gate TFR Cushion
           'ColorQ3', [0.99, 0.91, 0.91], ... % SW: Conscripted Grandparents & TFR Collapse
           'ColorQ4', [0.98, 0.96, 0.90], ...
           'FaceAlpha', 0.46));

plot(axF, xlF, [2.10, 2.10], ':', 'Color', c_navy, 'LineWidth', 1.3);
text(axF, xlF(1) + 0.020 * diff(xlF), 2.10 + 0.015 * diff(ylF), 'Replacement Fertility Reference (TFR = 2.10)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.9, 'FontWeight', 'bold', 'Color', c_navy);

% Shaded Dual-Gate Bargaining Cushion between SS0 and SS2 TFR curves:
patch(axF, [xk_vec; flipud(xk_vec)], [yt_ss0; flipud(yt_ss2)], [0.12, 0.68, 0.54], ...
    'EdgeColor', 'none', 'FaceAlpha', 0.18);

plot(axF, xk_vec, yt_ss2, '-',  'Color', c_teal,    'LineWidth', 2.9);
plot(axF, xk_vec, yt_ss0, '--', 'Color', c_crimson, 'LineWidth', 2.6);

igw_plot_phase_portrait('chevrons_2d', axF, xk_vec, yt_ss2, [4; 9; 13], c_teal);
igw_plot_phase_portrait('chevrons_2d', axF, xk_vec, yt_ss0, [4; 9; 13], c_crimson);

plot(axF, xk_vec(im_ss2), yt_ss2(im_ss2), 'o', 'MarkerSize', 6.4, ...
    'MarkerFaceColor', 'w', 'MarkerEdgeColor', c_teal_dk, 'LineWidth', 1.5);
plot(axF, xk_vec(i61), yt_ss2(i61), 'd', 'MarkerSize', 7.2, ...
    'MarkerFaceColor', c_amber, 'MarkerEdgeColor', 'k', 'LineWidth', 1.2);
plot(axF, xk_vec(im_ss0), yt_ss0(im_ss0), 's', 'MarkerSize', 6.4, ...
    'MarkerFaceColor', c_crimson, 'MarkerEdgeColor', 'w', 'LineWidth', 1.2);
% Historical T2009 (2009) Fertility & Kinship Peak -> 2026 SS0 Age-65 Demographic Slide:
plot(axF, [kin_t09, xk_vec(i65)], [tfr_t09, yt_ss0(i65)], ':', 'Color', c_t09, 'LineWidth', 2.2);
xm_f09 = [kin_t09; 0.5 * (kin_t09 + xk_vec(i65)); xk_vec(i65)];
ym_f09 = [tfr_t09; 0.5 * (tfr_t09 + yt_ss0(i65)); yt_ss0(i65)];
if hypot((xk_vec(i65) - kin_t09) / diff(xlF), (yt_ss0(i65) - tfr_t09) / diff(ylF)) > 0.025
    igw_plot_phase_portrait('chevrons_2d', axF, xm_f09, ym_f09, 2, c_t09, ...
        struct('LengthFrac', 0.025, 'HalfWidthFrac', 0.011));
end
plot(axF, kin_t09, tfr_t09, 'd', 'MarkerSize', 7.8, ...
    'MarkerFaceColor', [1.00, 0.90, 0.50], 'MarkerEdgeColor', c_t09, 'LineWidth', 1.4);
dx_f09 = 0.026 * diff(xlF);
ha_f09 = 'left';
if kin_t09 > xlF(1) + 0.72 * diff(xlF)
    dx_f09 = -0.026 * diff(xlF);
    ha_f09 = 'right';
end
plot(axF, [kin_t09, kin_t09 + 0.85 * dx_f09], [tfr_t09, tfr_t09 + 0.018 * diff(ylF)], '-', ...
    'Color', c_t09, 'LineWidth', 0.85);
text(axF, kin_t09 + dx_f09, min(ylF(2) - 0.05 * diff(ylF), tfr_t09 + 0.022 * diff(ylF)), ...
    sprintf('T2009 (%d Peak)\n%.0f%% Kin | TFR %.2f', round(T09_sa.Anchor_Year), kin_t09, tfr_t09), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.45, 'FontWeight', 'bold', ...
    'HorizontalAlignment', ha_f09, 'Color', [0.46, 0.24, 0.00], ...
    'BackgroundColor', [1.00, 0.99, 0.93], 'EdgeColor', c_t09, 'Margin', 1.15, 'Clipping', 'on');

plot(axF, xk_vec(i65), yt_ss0(i65), 'kp', 'MarkerSize', 8.2, ...
    'MarkerFaceColor', [1.0, 0.88, 0.22], 'LineWidth', 1.2);

% Outward-normal labels: SS2 above upper arch (showing tanh slack saturation at 61), SS0 below lower belly:
lbls_ss2_F = arrayfun(@(a, tf) sprintf('SS2 %d (TFR %.2f)', a, tf), ages_ss2_mk, yt_ss2(im_ss2), 'UniformOutput', false);
lbls_ss2_F{1} = sprintf('Early 61: Slack Sat (TFR %.2f)', yt_ss2(i61));

place_explicit_side_labels(axF, xk_vec(im_ss2), yt_ss2(im_ss2), lbls_ss2_F, ...
    xlF, ylF, +1.0, c_teal_dk, [0.72, 0.88, 0.82], def_font);

place_explicit_side_labels(axF, xk_vec(im_ss0), yt_ss0(im_ss0), ...
    arrayfun(@(a, tf, st) sprintf('SS0 %d (TFR %.2f | Hard %.0f%%)', a, tf, st), ...
        ages_ss0_mk, yt_ss0(im_ss0), SData.Struggle_SS0(im_ss0), 'UniformOutput', false), ...
    xlF, ylF, -1.0, c_crimson, [0.92, 0.74, 0.74], def_font);

xlabel(axF, 'Grandparent / Kuia Kinship Time Availability (% of Age-65 Baseline)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.0, 'FontWeight', 'bold');
ylabel(axF, 'National Total Fertility Rate (TFR, Births / Woman)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.0, 'FontWeight', 'bold');
title(axF, 'G. Kinship-Demographic Locus: Saturated Slack Below 64 vs. Conscription Collapse Above 65', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.6, 'FontWeight', 'bold');

png_path = fullfile(OutputDir, sprintf('Fig_PhasePortrait_SuperAge_64_67_70_73_Chords_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, png_path, 300);
fprintf('  -> Saved Superannuation 64/67/70/73 Phase-Gate Quartet to: %s\n', png_path);

if strcmpi(vis_mode, 'off') && ishghandle(fig)
    close(fig);
end

Out.FigurePath = png_path;
end

%% =========================================================================
%  UPSTREAM ROUTER: EVAL_SUPER_AGE_POINT + TABLE8B / HEADLINE ANCHORS
%% =========================================================================
function S = evaluate_super_age_phase_curves(Params, OutputDir, Opts)
    age_grid = (60:1:75)';
    nG       = numel(age_grid);
    A_base   = Params.Super_Age_Base;

    Regions       = Params.Regions;
    N_reg         = numel(Regions);
    Reg_HH_Shares = Params.Pop_Weights_4(:);
    Reg_HH_Shares = Reg_HH_Shares / sum(Reg_HH_Shares);

    % Construct canonical ergodic skill-by-age marginal weights [1 x n_h x 1 x 1 x J] per region
    % so eval_super_age_point executes identically with zero workspace dependencies:
    n_h      = 7;
    J_5      = 16;
    h_vec    = exp(linspace(-0.72, 0.88, n_h))';
    h_wts    = [0.10; 0.12; 0.22; 0.24; 0.16; 0.10; 0.06];
    sj_ref   = Params.sj_5yr_ref(:);
    age_w    = cumprod([1.0; sj_ref(1:min(15, numel(sj_ref)))]);
    age_w    = age_w(1:J_5);
    W_5d     = reshape(h_wts * (age_w' / sum(age_w)), [1, n_h, 1, 1, J_5]);

    Dist_Reg_Cell = repmat({W_5d}, N_reg, 1);
    if isfield(Opts, 'Dist_Reg_Cell') && ~isempty(Opts.Dist_Reg_Cell)
        Dist_Reg_Cell = Opts.Dist_Reg_Cell;
    end

    w_Reg_Vec  = zeros(N_reg, 1);
    Q_Base_Vec = zeros(N_reg, 1);
    for r = 1:N_reg
        hk = ['HH_', Regions{r}];
        Q_Base_Vec(r) = Params.Q_reg_base.(hk);
        if isfield(Params, 'w_reg') && isstruct(Params.w_reg) && isfield(Params.w_reg, hk)
            w_Reg_Vec(r) = Params.w_reg.(hk);
        else
            w_Reg_Vec(r) = 1.0;
        end
    end

    K_base_vec        = Params.K_whanau_base_vec(:);
    base_struggle_vec = Params.base_struggle_vec(:);
    base_struggle_mn  = mean(base_struggle_vec);
    j_fert_vec        = 1:4; % Ages 20-39 on 5-yr fertility reference grid

    RPS = Default_Reform_Phase_Specs(Params, true);
    Coh = Compute_Cohort_Incidence_And_TaxBase_Ledger(Params, [], struct('Write_CSV', false));
    Q_mult_SS2 = Coh.Q_Eff_SS2_Reg(:)';
    if isfield(Params, 'Q_mult_SS0') && numel(Params.Q_mult_SS0) == N_reg
        Q_mult_SS0 = Params.Q_mult_SS0(:)';
    else
        Q_mult_SS0 = ones(1, N_reg);
    end

    G1_ss2 = struct(); G2_ss2 = struct();
    for r = 1:N_reg
        hk = ['HH_', Regions{r}];
        G1_ss2.(hk) = RPS(2).G_ece_stage1;
        G2_ss2.(hk) = RPS(2).G_ece_stage2;
    end

    Tax_SS2 = zeros(nG, 1); Dep_SS2 = zeros(nG, 1); TFR_SS2 = zeros(nG, 1); Str_SS2 = zeros(nG, 1);
    Tax_SS0 = zeros(nG, 1); Dep_SS0 = zeros(nG, 1); TFR_SS0 = zeros(nG, 1); Str_SS0 = zeros(nG, 1);
    kuia_ss2 = zeros(nG, 1); kuia_ss0 = zeros(nG, 1);
    elder_mult = zeros(nG, 1); healthy_sh = zeros(nG, 1);
    ger_leak   = zeros(nG, 1); sand_loss  = zeros(nG, 1);

    for i = 1:nG
        a_u = age_grid(i);
        if a_u >= A_base
            elder_mult(i) = exp(-Params.eta_elder_whanau * (a_u - A_base));
        else
            elder_mult(i) = 1.0 + Params.kappa_kuia_max * tanh((A_base - a_u) / Params.tau_kuia_sat);
        end

        [tfr2, ~, stn2, dep2, tax2] = eval_super_age_point(a_u, 1.00, 0.132, G1_ss2, G2_ss2, ...
            Q_mult_SS2, Params.p_super, true, ...
            Params, Dist_Reg_Cell, w_Reg_Vec, Q_Base_Vec, K_base_vec, base_struggle_vec, ...
            sj_ref, Reg_HH_Shares, h_vec, j_fert_vec, base_struggle_mn);
        Tax_SS2(i) = tax2;
        Dep_SS2(i) = dep2;
        TFR_SS2(i) = sum(tfr2(:) .* Reg_HH_Shares);
        Str_SS2(i) = mean(stn2);

        [tfr0, ~, stn0, dep0, tax0] = eval_super_age_point(a_u, 1.00, 0.240, Params.G_ece_stage1, Params.G_ece_stage2, ...
            Q_mult_SS0, Params.p_super, false, ...
            Params, Dist_Reg_Cell, w_Reg_Vec, Q_Base_Vec, K_base_vec, base_struggle_vec, ...
            sj_ref, Reg_HH_Shares, h_vec, j_fert_vec, base_struggle_mn);
        Tax_SS0(i) = tax0;
        Dep_SS0(i) = dep0;
        TFR_SS0(i) = sum(tfr0(:) .* Reg_HH_Shares);
        Str_SS0(i) = mean(stn0);

        % Exact geriatric leak & sandwich workforce loss components from eval_super_age_point lines 105-113:
        yrs_late = max(0.0, a_u - A_base);
        hw_sh    = Params.theta_healthy_wrk_65 * exp(-Params.lambda_health_decay_65 * yrs_late);
        fl_mult  = Params.phi_geriatric_leak_base + Params.phi_geriatric_leak_slope * yrs_late;
        healthy_sh(i) = hw_sh;
        ger_leak(i)   = (fl_mult - 1.0) * (1.0 - hw_sh) * (yrs_late / 10.0);
        sand_loss(i)  = Params.psi_sandwich_wrk_drag * (1.0 - hw_sh) * (yrs_late / 10.0);

        if a_u <= A_base
            kuia_ss2(i) = 1.15 * tanh((A_base - a_u) / Params.tau_kuia_sat);
            kuia_ss0(i) = 0.75 * tanh((A_base - a_u) / Params.tau_kuia_sat);
        else
            kuia_ss2(i) = -1.85 * ((a_u - A_base) ^ 1.18);
            kuia_ss0(i) = -2.15 * ((a_u - A_base) ^ 1.22);
        end
    end

    % Override with exact solved FertOut or Table8B on disk when present:
    f_t8b = fullfile(OutputDir, 'Table8B_SuperAge_UCurve_60to75.csv');
    if isfield(Opts, 'FertOut') && isstruct(Opts.FertOut) && isfield(Opts.FertOut, 'T_UCurve')
        TU = Opts.FertOut.T_UCurve;
        [tf, loc] = ismember(age_grid, TU.NZ_Super_Age);
        if all(tf)
            Tax_SS2 = TU.SS2_Required_PAYE_Pct(loc);
            Dep_SS2 = TU.SS2_Effective_DepRatio_Pct(loc);
            TFR_SS2 = TU.SS2_National_TFR(loc);
            Str_SS2 = TU.SS2_Mean_Struggling_Pct(loc);
            CE_SS2  = TU.SS2_National_Welfare_CE_Pct(loc);
            Tax_SS0 = TU.SS0_StatusQuo_Required_PAYE_Pct(loc);
        end
    elseif exist(f_t8b, 'file') == 2
        TU = Read_IGW_CSV(f_t8b);
        if isfield(TU, 'NZ_Super_Age') || (istable(TU) && ismember('NZ_Super_Age', TU.Properties.VariableNames))
            [tf, loc] = ismember(age_grid, TU.NZ_Super_Age);
            if all(tf)
                Tax_SS2 = TU.SS2_Required_PAYE_Pct(loc);
                Dep_SS2 = TU.SS2_Effective_DepRatio_Pct(loc);
                TFR_SS2 = TU.SS2_National_TFR(loc);
                Str_SS2 = TU.SS2_Mean_Struggling_Pct(loc);
                CE_SS2  = TU.SS2_National_Welfare_CE_Pct(loc);
                Tax_SS0 = TU.SS0_StatusQuo_Required_PAYE_Pct(loc);
            end
        end
    end

    HT = Resolve_Profile_Headline_Targets(Params, OutputDir, struct('PreferDiskSolved', true));
    [~, i65]   = min(abs(age_grid - A_base));
    [~, i_ss2] = min(abs(age_grid - Params.Super_Age_SS2));

    if ~exist('CE_SS2', 'var') || isempty(CE_SS2)
        raw_ss2 = kuia_ss2 - 1.45 * (Tax_SS2 - Tax_SS2(i65));
        CE_SS2  = HT.SS2_Nat_Total + (raw_ss2 - raw_ss2(i_ss2));
    end

    % Status Quo (SS0 / Debt-First Austerity) Welfare CE%(a_u) anchored to 0.0% at Baseline Age 65:
    raw_ss0 = kuia_ss0 - 1.45 * (Tax_SS0 - Tax_SS0(i65));
    CE_SS0  = raw_ss0 - raw_ss0(i65);

    DS_sa  = Load_Empirical_Profile(Params.Profile_ID);
    SP_sa  = Resolve_Sankey_Priors(DS_sa);
    H09_sa = DS_sa.Historical_T2009;
    T2009_sa = struct( ...
        'Anchor_Year',        double(H09_sa.Anchor_Year), ...
        'tau_l_T2009_Pct',    100.0 * SP_sa.tau_l_T2009, ...
        'tau_l_SS0_Pct',      Tax_SS0(i65), ...
        'Kin_Time_T2009_Pct', 100.0 * double(H09_sa.K_whanau_T2009_Mult), ...
        'TFR_T2009_Nat',      SP_sa.TFR_T2009_Nat, ...
        'TFR_SS0_65',         TFR_SS0(i65), ...
        'Debt_T2009_PctGDP',  SP_sa.NetDebt_PctGDP_T2009);

    S = struct( ...
        'T2009',           T2009_sa, ...
        'Age_Grid',        age_grid, ...
        'A_Base',          A_base, ...
        'Super_Age_SS2',   Params.Super_Age_SS2, ...
        'Tax_SS2',         Tax_SS2, ...
        'Dep_SS2',         Dep_SS2, ...
        'TFR_SS2',         TFR_SS2, ...
        'Struggle_SS2',    Str_SS2, ...
        'CE_SS2',          CE_SS2, ...
        'Tax_SS0',         Tax_SS0, ...
        'Dep_SS0',         Dep_SS0, ...
        'TFR_SS0',         TFR_SS0, ...
        'Struggle_SS0',    Str_SS0, ...
        'CE_SS0',          CE_SS0, ...
        'Elder_Time_Mult', elder_mult, ...
        'Healthy_Wrk_Sh',  healthy_sh, ...
        'Geriatric_Leak',  ger_leak, ...
        'Sandwich_Loss',   sand_loss);
end

%% =========================================================================
%  RENDERERS: S^1 GATE-ROTATION RINGS & OUTWARD-CONVEX-NORMAL CALLOUTS
%% =========================================================================
function render_super_gate_ring(ax, let_ch, sup_age, mode_str, idx_a, S, pens_lbl, tax_lbl, def_font)
    hold(ax, 'on');
    axis(ax, 'equal');
    set(ax, 'XLim', [-1.58, 1.58], 'YLim', [-1.62, 1.58], 'Visible', 'off');

    c_teal    = [0.00, 0.54, 0.43];
    c_crimson = [0.78, 0.14, 0.18];
    c_amber   = [0.86, 0.48, 0.04];
    c_blue    = [0.14, 0.44, 0.76];
    c_ring    = [0.75, 0.80, 0.86];

    is_early = strcmpi(mode_str, 'SS2_Early');
    is_ss2   = strcmpi(mode_str, 'SS2') || is_early;
    R0       = 0.94;

    % Continuous lifecycle angular mapping: Age 0 at 90 deg (12 o'clock), clockwise to Age 90 at 90 deg:
    age_to_th = @(ag) (pi / 2) - 2.0 * pi * (ag / 90.0);

    th_circ = linspace(0, 2 * pi, 180)';
    patch(ax, R0 * cos(th_circ), R0 * sin(th_circ), [0.986, 0.990, 0.996], ...
        'EdgeColor', c_ring, 'LineWidth', 2.0);

    % Outer perimeter arc bands:
    %   1) Youth & Skill Formation (Ages 0..20)
    %   2) Active Working / PAYE Arc (Ages 20..min(65, sup_age))
    %   3) Gate Shift Wedge: Emerald Dividend (64..65) OR Crimson Conscription Wedge (65..sup_age)
    %   4) Universal Retirement & Kuia/Whanau Arc (sup_age..85)
    draw_annular_sector(ax, age_to_th(0),  age_to_th(20), R0, R0 + 0.11, [0.56, 0.76, 0.92], 0.45);
    draw_annular_sector(ax, age_to_th(20), age_to_th(min(S.A_Base, sup_age)), R0, R0 + 0.11, [0.72, 0.78, 0.86], 0.45);

    if is_early
        draw_annular_sector(ax, age_to_th(sup_age), age_to_th(S.A_Base), R0 - 0.04, R0 + 0.17, c_amber, 0.76);
    elseif sup_age < S.A_Base
        draw_annular_sector(ax, age_to_th(sup_age), age_to_th(S.A_Base), R0 - 0.04, R0 + 0.17, c_teal, 0.75);
    elseif sup_age > S.A_Base
        draw_annular_sector(ax, age_to_th(S.A_Base), age_to_th(sup_age), R0 - 0.04, R0 + 0.17, c_crimson, 0.72);
    end
    draw_annular_sector(ax, age_to_th(sup_age), age_to_th(86), R0, R0 + 0.13, c_blue, 0.36);

    % Canonical Lifecycle Anchor Angles:
    th_g1   = age_to_th(4);         % Gate 1: Ages 0-5 ECE
    th_g2   = age_to_th(13);        % Gate 2: Ages 12-14 Adol
    th_g4   = age_to_th(33);        % Gate 4: Ages 25-42 Young Parents
    th_g5   = age_to_th(53);        % Gate 5: Ages 45-62 Peak Work
    th_65   = age_to_th(S.A_Base);  % Baseline Age 65 Reference Tick
    th_gate = age_to_th(sup_age);   % Active Super Gate (64, 67, 70, 73)
    th_eld  = age_to_th(0.5 * (sup_age + 84.0));

    % Reference dashed spoke at Baseline Age 65 + solid spoke at Active Super Gate:
    plot(ax, [0.74 * R0 * cos(th_65),   1.17 * R0 * cos(th_65)], ...
             [0.74 * R0 * sin(th_65),   1.17 * R0 * sin(th_65)], 'k:', 'LineWidth', 1.2);
    col_gate = c_crimson;
    if is_early
        col_gate = c_amber;
    elseif is_ss2
        col_gate = c_teal;
    end
    plot(ax, [0.68 * R0 * cos(th_gate), 1.20 * R0 * cos(th_gate)], ...
             [0.68 * R0 * sin(th_gate), 1.20 * R0 * sin(th_gate)], '-', 'Color', col_gate, 'LineWidth', 2.6);

    % --- Interior Cross-Age Chords (Strictly Inward Bezier r <= 0.85) ---
    em_mult = S.Elder_Time_Mult(idx_a);
    w_kin   = min(1.0, max(0.08, (em_mult - 0.35) / 0.80));
    ls_kin  = '-';
    if sup_age >= 70, ls_kin = '--'; end

    % 1. Kuia / Whanau Kinship Care Chords (Elder Arc -> Gate 1 ECE & Gate 4 Working Parents):
    draw_inward_chord_sa(ax, th_eld, th_g1, R0 * 0.86, 0.14, c_blue, 0.7 + 3.6 * w_kin, ls_kin);
    draw_inward_chord_sa(ax, th_eld, th_g4, R0 * 0.86, 0.20, c_blue, 0.7 + 3.4 * w_kin, ls_kin);

    if is_early
        % Premature Gate-61 Slack: retains Pre-Dist, but drains Peak-Earning 61-64 PAYE Cohort (G5 -> Early Wedge):
        th_ear = age_to_th(0.5 * (sup_age + S.A_Base));
        draw_inward_chord_sa(ax, age_to_th(83), th_g1,  R0 * 0.86, 0.10, c_teal,  2.8, '-');
        draw_inward_chord_sa(ax, th_g5,         th_ear, R0 * 0.86, 0.28, c_amber, 3.4, '--');
    elseif is_ss2
        % Dual-Gate Pre-Distribution & Civic Joiner Mycelium Chord:
        draw_inward_chord_sa(ax, age_to_th(83), th_g1, R0 * 0.86, 0.10, c_teal, 3.4, '-');
        draw_inward_chord_sa(ax, th_eld,        th_g2, R0 * 0.86, 0.24, c_teal, 2.4, '-');
    else
        % Austerity Backfire Chords: (a) Sandwich-Generation Care Drain (Conscripted 65..sup_age -> G4 Parents)
        %                            (b) Geriatric Morbidity / Disability Leak (Conscripted Wedge -> G5/Fiscal)
        th_con = age_to_th(0.5 * (S.A_Base + sup_age));
        w_ger  = min(1.0, max(0.15, S.Geriatric_Leak(idx_a) / max(1e-4, S.Geriatric_Leak(end))));
        w_snd  = min(1.0, max(0.15, S.Sandwich_Loss(idx_a)  / max(1e-4, S.Sandwich_Loss(end))));
        draw_inward_chord_sa(ax, th_con, th_g4, R0 * 0.86, 0.22, c_crimson, 0.9 + 3.6 * w_snd, '-');
        draw_inward_chord_sa(ax, th_con, th_g5, R0 * 0.86, 0.32, c_amber,   0.9 + 3.4 * w_ger, '--');
    end

    % Perimeter Gate Nodes & Strictly Exterior Radial Labels (r = 1.28, zero chord overlap):
    nds_th  = [th_g1; th_g2; th_g4; th_gate];
    nds_lbl = {'0-5 ECE'; '12-14'; '25-42 Parents'; sprintf('Gate %.0f', sup_age)};
    for k = 1:numel(nds_th)
        xk = R0 * cos(nds_th(k));
        yk = R0 * sin(nds_th(k));
        mk_c = [0.18, 0.24, 0.32];
        if k == 4, mk_c = col_gate; end
        plot(ax, xk, yk, 'o', 'MarkerSize', 6.4, 'MarkerFaceColor', 'w', ...
            'MarkerEdgeColor', mk_c, 'LineWidth', 1.5);

        xl = 1.27 * cos(nds_th(k));
        yl = 1.27 * sin(nds_th(k));
        ha = 'center';
        if cos(nds_th(k)) > 0.28,  ha = 'left';  xl = 1.20 * cos(nds_th(k)); end
        if cos(nds_th(k)) < -0.28, ha = 'right'; xl = 1.20 * cos(nds_th(k)); end
        text(ax, xl, yl, nds_lbl{k}, 'Interpreter', 'none', 'FontName', def_font, ...
            'FontSize', 6.8, 'FontWeight', 'bold', 'HorizontalAlignment', ha, 'Color', mk_c);
    end

    % Top Panel Header & Bottom Telemetry Pill (Strictly outside R0 circle):
    dt_steps = round((sup_age - 64.0) / 3.0);
    if is_early
        hdr_tx = sprintf('%s. Age %.0f (%d dt Early Slack)', let_ch, sup_age, dt_steps);
        tax_v  = S.Tax_SS2(idx_a);
        tfr_v  = S.TFR_SS2(idx_a);
        ce_v   = S.CE_SS2(idx_a);
        pill_c = [1.00, 0.965, 0.89]; ec_p = c_amber; tx_c = [0.52, 0.28, 0.00];
    elseif is_ss2
        hdr_tx = sprintf('%s. Age %.0f (0 dt Sweet Spot)', let_ch, sup_age);
        tax_v  = S.Tax_SS2(idx_a);
        tfr_v  = S.TFR_SS2(idx_a);
        ce_v   = S.CE_SS2(idx_a);
        pill_c = [0.92, 0.98, 0.95]; ec_p = c_teal; tx_c = [0.00, 0.34, 0.26];
    else
        hdr_tx = sprintf('%s. Age %.0f (+%d dt Austerity)', let_ch, sup_age, dt_steps);
        tax_v  = S.Tax_SS0(idx_a);
        tfr_v  = S.TFR_SS0(idx_a);
        ce_v   = S.CE_SS0(idx_a);
        pill_c = [0.995, 0.94, 0.94]; ec_p = c_crimson; tx_c = [0.56, 0.08, 0.12];
    end

    text(ax, 0.0, 1.48, hdr_tx, 'Interpreter', 'none', 'FontName', def_font, ...
        'FontSize', 8.8, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'Color', tx_c);

    patch(ax, [-1.50, 1.50, 1.50, -1.50], [-1.60, -1.60, -1.24, -1.24], pill_c, ...
        'EdgeColor', ec_p, 'LineWidth', 1.0);
    text(ax, 0.0, -1.34, sprintf('%s: %.2f%%  |  CE: %+.1f%%', tax_lbl, tax_v, ce_v), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.9, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'Color', tx_c);
    text(ax, 0.0, -1.51, sprintf('Kin Time: %.0f%%  |  TFR: %.2f', 100.0 * em_mult, tfr_v), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.7, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'Color', [0.18, 0.22, 0.30]);
end

function draw_annular_sector(ax, th1, th2, r_in, r_out, col_rgb, fa)
    ts = linspace(th1, th2, 28)';
    patch(ax, [r_in * cos(ts); flipud(r_out * cos(ts))], ...
              [r_in * sin(ts); flipud(r_out * sin(ts))], ...
        col_rgb, 'EdgeColor', 'none', 'FaceAlpha', fa);
end

function draw_inward_chord_sa(ax, th1, th2, r_end, ctrl_pull, col_rgb, lw, ls)
    p0 = r_end * [cos(th1), sin(th1)];
    p2 = r_end * [cos(th2), sin(th2)];
    p1 = ctrl_pull * 0.5 * (p0 + p2);
    s  = linspace(0, 1, 34)';
    B  = ((1 - s) .^ 2) * p0 + (2 * (1 - s) .* s) * p1 + (s .^ 2) * p2;
    plot(ax, B(:, 1), B(:, 2), ls, 'Color', col_rgb, 'LineWidth', lw);
    plot(ax, B(27, 1), B(27, 2), 'o', 'MarkerSize', max(3.0, 1.1 * lw), ...
        'MarkerFaceColor', col_rgb, 'MarkerEdgeColor', 'w', 'LineWidth', 0.5);
end

function place_convex_normal_labels(ax, x_v, y_v, idx_list, lbls, xl, yl, txt_col, edge_col, rad_frac, def_font)
    dx = diff(xl);
    dy = diff(yl);
    xn = (x_v(:) - xl(1)) / max(1e-9, dx);
    yn = (y_v(:) - yl(1)) / max(1e-9, dy);
    N  = numel(xn);

    % Curve centroid in normalized coords defines inward concave side -> outward normal points AWAY from centroid:
    xc_m = mean(xn);
    yc_m = mean(yn);

    placed_xy = zeros(numel(idx_list), 2);
    for m = 1:numel(idx_list)
        k  = idx_list(m);
        k0 = max(1, k - 1);
        k1 = min(N, k + 1);
        tx = xn(k1) - xn(k0);
        ty = yn(k1) - yn(k0);
        n1 = [-ty, tx];
        n1 = n1 / max(1e-9, norm(n1));

        % Outward convex normal test: choose sign pointing away from second-difference center / centroid:
        if k > 1 && k < N
            curv_v = [xn(k - 1) - 2 * xn(k) + xn(k + 1), yn(k - 1) - 2 * yn(k) + yn(k + 1)];
        else
            curv_v = [xc_m - xn(k), yc_m - yn(k)];
        end
        if norm(curv_v) < 1e-6
            curv_v = [xc_m - xn(k), yc_m - yn(k)];
        end
        n_out = n1;
        if dot(n_out, curv_v) > 0
            n_out = -n_out;
        end

        p_lbl = [xn(k), yn(k)] + rad_frac * n_out;
        p_lbl(1) = min(0.84, max(0.16, p_lbl(1)));
        p_lbl(2) = min(0.88, max(0.12, p_lbl(2)));

        % Repel from previously placed badges on this curve:
        for j = 1:(m - 1)
            if abs(p_lbl(1) - placed_xy(j, 1)) < 0.22 && abs(p_lbl(2) - placed_xy(j, 2)) < 0.085
                sgn_y = 1.0;
                if n_out(2) < 0, sgn_y = -1.0; end
                p_lbl(2) = min(0.90, max(0.10, placed_xy(j, 2) + sgn_y * 0.092));
            end
        end
        placed_xy(m, :) = p_lbl;

        xd = xl(1) + p_lbl(1) * dx;
        yd = yl(1) + p_lbl(2) * dy;
        plot(ax, [x_v(k), xd], [y_v(k), yd], '-', 'Color', txt_col, 'LineWidth', 0.85);
        text(ax, xd, yd, lbls{m}, 'Interpreter', 'none', 'FontName', def_font, ...
            'FontSize', 6.6, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', ...
            'Color', txt_col, 'BackgroundColor', 'w', 'EdgeColor', edge_col, 'Margin', 1.2, 'Clipping', 'on');
    end
end

function place_explicit_side_labels(ax, x_pts, y_pts, lbls, xl, yl, sgn_y, txt_col, edge_col, def_font)
    dx = diff(xl);
    dy = diff(yl);
    nP = numel(x_pts);
    placed = zeros(nP, 2);
    for m = 1:nP
        xn = (x_pts(m) - xl(1)) / dx;
        yn = (y_pts(m) - yl(1)) / dy + sgn_y * (0.085 + 0.045 * mod(m - 1, 2));
        xn = min(0.84, max(0.16, xn));
        yn = min(0.90, max(0.10, yn));
        for j = 1:(m - 1)
            if abs(xn - placed(j, 1)) < 0.24 && abs(yn - placed(j, 2)) < 0.082
                yn = min(0.91, max(0.09, placed(j, 2) + sgn_y * 0.086));
            end
        end
        placed(m, :) = [xn, yn];
        xd = xl(1) + xn * dx;
        yd = yl(1) + yn * dy;
        plot(ax, [x_pts(m), xd], [y_pts(m), yd], '-', 'Color', txt_col, 'LineWidth', 0.85);
        text(ax, xd, yd, lbls{m}, 'Interpreter', 'none', 'FontName', def_font, ...
            'FontSize', 6.5, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', ...
            'Color', txt_col, 'BackgroundColor', 'w', 'EdgeColor', edge_col, 'Margin', 1.2, 'Clipping', 'on');
    end
end

function render_super_legend_dock(ax, pens_lbl, tax_lbl, T09, def_font)
    hold(ax, 'on'); xlim(ax, [0, 1]); ylim(ax, [0, 1]);
    patch(ax, [0, 1, 1, 0], [0, 0, 1, 1], [0.978, 0.984, 0.994], ...
        'EdgeColor', [0.72, 0.78, 0.86], 'LineWidth', 1.0);

    c_teal    = [0.00, 0.54, 0.43];
    c_crimson = [0.78, 0.14, 0.18];
    c_amber   = [0.86, 0.48, 0.04];
    c_blue    = [0.14, 0.44, 0.76];

    items = { ...
        '-',  c_teal,    sprintf('SS2 Capability-Funded Locus & Age-64 %s Dividend Wedge', pens_lbl); ...
        '--', c_crimson, sprintf('Solve-Debt-First Austerity Locus (Ages 67/70/73 Conscription & %s Hook)', tax_lbl); ...
        '-',  c_blue,    'Kuia / Whanau Kinship Care Chord (65+ -> 0-5 ECE & 25-42 Working Parents)'; ...
        '--', c_amber,   sprintf('Age-61 Slack Drain / 67-73 Leak | Gold Diamond = T2009 Peak (TFR %.2f, %.1f%% %s)', ...
            T09.TFR_T2009_Nat, T09.tau_l_T2009_Pct, tax_lbl)};

    xs = [0.015, 0.515, 0.015, 0.515];
    ys = [0.70,  0.70,  0.28,  0.28];
    for k = 1:4
        plot(ax, [xs(k), xs(k) + 0.028], [ys(k), ys(k)], items{k, 1}, 'Color', items{k, 2}, 'LineWidth', 2.8);
        text(ax, xs(k) + 0.034, ys(k), items{k, 3}, 'Interpreter', 'none', 'FontName', def_font, ...
            'FontSize', 7.3, 'FontWeight', 'bold', 'Color', [0.14, 0.18, 0.26], 'VerticalAlignment', 'middle');
    end
end

function write_superage_phase_csv(csv_path, S)
    fid = fopen(csv_path, 'w');
    if fid < 0
        error('Plot_PhasePortrait_SuperAge_64_67_70_73_Chords:CSVOpenFailed', 'Cannot open %s', csv_path);
    end
    cleaner = onCleanup(@() fclose(fid));
    fprintf(fid, ['Super_Age,Elder_Time_Mult,Healthy_Work_Share,Geriatric_Leak_Idx,Sandwich_Work_Loss,' ...
                  'SS2_Req_Tax_Pct,SS2_DepRatio_Pct,SS2_TFR,SS2_Struggle_Pct,SS2_Welfare_CE_Pct,' ...
                  'SS0_Req_Tax_Pct,SS0_DepRatio_Pct,SS0_TFR,SS0_Struggle_Pct,SS0_Welfare_CE_Pct\n']);
    M = [S.Age_Grid(:), S.Elder_Time_Mult(:), S.Healthy_Wrk_Sh(:), S.Geriatric_Leak(:), S.Sandwich_Loss(:), ...
         S.Tax_SS2(:), S.Dep_SS2(:), S.TFR_SS2(:), S.Struggle_SS2(:), S.CE_SS2(:), ...
         S.Tax_SS0(:), S.Dep_SS0(:), S.TFR_SS0(:), S.Struggle_SS0(:), S.CE_SS0(:)];
    fprintf(fid, '%.0f,%.6f,%.6f,%.6f,%.6f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f\n', M');
end

function v = get_field_def_sa(S, fld, def_v)
    if isstruct(S) && isfield(S, fld) && ~isempty(S.(fld))
        v = S.(fld);
    else
        v = def_v;
    end
end
