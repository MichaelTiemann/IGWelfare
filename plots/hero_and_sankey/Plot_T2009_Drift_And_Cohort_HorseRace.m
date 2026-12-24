function Out = Plot_T2009_Drift_And_Cohort_HorseRace(Opts)
%% PLOT_T2009_DRIFT_AND_COHORT_HORSERACE
% File: plots/hero_and_sankey/Plot_T2009_Drift_And_Cohort_HorseRace.m
% 100% Vectorized ISO A3_landscape 4-panel diagnostic dashboard (zero for-loops, zero clipped legend boxes):
%   Panel A (NW): Two-Era Drift Decomposition (T0 -> T2009 vs. T2009 -> SS0) across NZ & Finland
%   Panel B (NE): Synchronized 3-Epoch Trajectory (Sovereign Debt % GDP & Gate-3 Psychosocial Load %)
%   Panel C (SW): NZ Cohort Representativeness Horse-Race (Frozen 1972 Dunedin + Shocks vs. 2009 GUiNZ)
%   Panel D (SE): Finland Cohort Horse-Race (1967 Pre-Peruskoulu -> 2009 Banked Compression -> 2026 FBC1987)

if nargin < 1 || isempty(Opts)
    Opts = struct();
end

Ensure_Workbench_Initialized();

if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    OutputDir = char(Opts.OutputDir);
else
    OutputDir = Resolve_IGW_OutputDir('', 'NZ_Dunedin1972');
end

write_csv    = ~isfield(Opts, 'Write_CSV') || logical(Opts.Write_CSV);
compute_only = isfield(Opts, 'ComputeOnly') && logical(Opts.ComputeOnly);

Led = Compute_T2009_Drift_And_Cohort_HorseRace_Ledger( ...
    struct('Write_CSV', write_csv, 'OutputDir', OutputDir));

DS_NZ     = Load_Empirical_Profile('NZ_Dunedin1972');
AnchorTag = char(DS_NZ.Legacy_Alias);

Out = struct();
Out.Ledger     = Led;
Out.FigurePath = '';

if compute_only
    return;
end

vis_mode = IGW_UI_Style('headless_vis');
if isfield(Opts, 'Visible') && strcmpi(Opts.Visible, 'on')
    vis_mode = 'on';
end

fig = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', 'Wave H: Synchronized T2009 Checkpoint & Cohort Representativeness Horse-Race', ...
    'Visible', vis_mode);

def_font = get(0, 'DefaultAxesFontName');
if isempty(def_font), def_font = 'Helvetica'; end

c_slate = [0.44, 0.50, 0.57]; % 1972 Dunedin T0 Cohort Baseline
c_navy  = [0.13, 0.32, 0.60]; % Era 1 (T0 -> T2009) Structural / Deregulation Drift
c_sky   = [0.26, 0.54, 0.80]; % Era 2 (T2009 -> SS0) Baseline Cross-Section Drift
c_amber = [0.86, 0.52, 0.08]; % Post-2009 Net Physical Shock Carryover (Table 43B)
c_red   = [0.78, 0.18, 0.18]; % Post-2009 Urban AHC / Land-Cap Squeeze & Post-09 Share
c_teal  = [0.05, 0.45, 0.36]; % Banked Finland Peruskoulu / ECEC Compression
c_purp  = [0.46, 0.25, 0.62]; % Observed 2026 Modern Cohort (NZ_GUiNZ2009 | FI_FBC1987)

%% Title Banner
ax_hdr = axes('Parent', fig, 'Position', [0.030, 0.942, 0.940, 0.048], 'Visible', 'off');
text(ax_hdr, 0.50, 0.72, ...
    'SYNCHRONIZED T2009 HISTORICAL CHECKPOINT & COHORT REPRESENTATIVENESS HORSE-RACE (NZ vs. FINLAND)', ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 12.5, 'FontWeight', 'bold', ...
    'Color', [0.08, 0.13, 0.20], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.14, ...
    'Separating Late-20th-Century Institutional Choices (1967/1972 -> 2009) from Post-GFC Shock/Demographic Ratchets (2009 -> 2026) & Cohort Residuals', ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 9.2, ...
    'Color', [0.28, 0.34, 0.42], 'Interpreter', 'none');

pos_NW = [0.062, 0.535, 0.408, 0.330]; leg_NW = [0.062, 0.868, 0.408, 0.048];
pos_NE = [0.550, 0.535, 0.410, 0.330]; leg_NE = [0.550, 0.868, 0.410, 0.048];
pos_SW = [0.062, 0.068, 0.408, 0.335]; leg_SW = [0.062, 0.406, 0.408, 0.062];
pos_SE = [0.550, 0.068, 0.410, 0.335]; leg_SE = [0.550, 0.406, 0.410, 0.062];

%% =========================================================================
%  PANEL A (NW): Share of Total T0->SS0 Drift Occurring Pre-2009 vs Post-2009
%% =========================================================================
render_strip_1row_hr(fig, leg_NW, ...
    'A. Two-Era Historical Drift Split: Pre-2009 vs. Post-2009 (%)', ...
    [c_navy; c_teal; c_red], ...
    {'Pre-2009 Drift'; 'FI Peruskoulu Banked'; 'Post-2009 Share (% Cap)'}, ...
    [0.015; 0.305; 0.655], def_font);

ax1 = axes('Parent', fig, 'Position', pos_NW);
vfi_active_ax(ax1); hold(ax1, 'on');
set(ax1, 'FontName', def_font, 'FontSize', 8.2, 'Box', 'on');

NZE = Led.NZ_Era;
FIE = Led.FI_Era;
cat_lbls = {'Primate Q'; 'Struggle'; 'Net Debt'; 'CAMHS'; 'zl Skew'; ...
            'Struggle';  'EDP Debt'; 'TFR Drop'; 'HILMO'};
M_3 = [ ...
    NZE.Primate_Q_3; ...
    NZE.Nat_Struggle_Pct_3; ...
    NZE.NetDebt_PctGDP_3; ...
    NZE.Psy_Share_Pct_3; ...
    NZE.Thriving_zl_Pct_3; ...
    FIE.Nat_Struggle_Pct_3; ...
    FIE.NetDebt_PctGDP_3; ...
    FIE.TFR_Nat_3; ...
    FIE.Psy_Share_Pct_3];

D_2       = diff(M_3, 1, 2);
same_dir  = (D_2(:, 1) .* D_2(:, 2)) >= 0.0;
d_tot_mag = abs(M_3(:, 3) - M_3(:, 1));
d_sum_abs = max(1e-9, sum(abs(D_2), 2));
sh_pre_9  = same_dir .* (100.0 * abs(D_2(:, 1)) ./ d_sum_abs) + ...
            (~same_dir) .* min(100.0, 100.0 * abs(D_2(:, 1)) ./ max(1e-9, d_tot_mag));
sh_post_9 = max(0.0, 100.0 - sh_pre_9);

xA  = (1:numel(cat_lbls))';
bwA = 0.48;
C_pre_9 = [repmat(c_navy, 5, 1); c_teal; repmat(c_navy, 3, 1)];
draw_cdata_bars_vec(ax1, xA, zeros(numel(xA), 1), sh_pre_9, bwA, C_pre_9);
draw_bars_vec(ax1,       xA, sh_pre_9, sh_pre_9 + sh_post_9, bwA, c_red);
plot(ax1, [5.5; 5.5], [0; 117], '--', 'Color', c_slate, 'LineWidth', 1.3);

lbl_post = arrayfun(@(v) sprintf('%.0f%%', v), sh_post_9, 'UniformOutput', false);
text(ax1, xA, repmat(101.4, numel(xA), 1), lbl_post, 'FontName', def_font, 'FontSize', 6.9, ...
    'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
    'Color', c_red, 'Interpreter', 'none');

text(ax1, [3.0; 7.5], [111.5; 111.5], ...
    {'NEW ZEALAND (1972 -> 2009 -> 2026)'; 'FINLAND (1967 -> 2009 -> 2026)'}, ...
    'FontName', def_font, 'FontSize', 7.3, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'Color', [0.12, 0.18, 0.26], 'Interpreter', 'none');

set(ax1, 'XTick', xA, 'XTickLabel', cat_lbls, 'FontSize', 7.6);
if isprop(ax1, 'TickLabelInterpreter'), set(ax1, 'TickLabelInterpreter', 'none'); end
if isprop(ax1, 'XTickLabelRotation'),   set(ax1, 'XTickLabelRotation', 18);       end
xlim(ax1, [0.35, numel(xA) + 0.65]); ylim(ax1, [0, 118]);
ylabel(ax1, 'Share of Total T0 -> SS0 Drift (%)', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
grid(ax1, 'on');

%% =========================================================================
%  PANEL B (NE): 3-Epoch Sovereign Debt (% GDP) & Gate-3 Psychosocial Surge (%)
%% =========================================================================
render_strip_1row_hr(fig, leg_NE, ...
    'B. Synchronized 3-Epoch Debt (% GDP) & Gate-3 Psyche Share (%)', ...
    [c_purp; c_red; c_navy; c_amber], ...
    {'FI EDP Debt'; 'FI HILMO %'; 'NZ Net Debt'; 'NZ CAMHS %'}, ...
    [0.015; 0.270; 0.525; 0.775], def_font);

ax2 = axes('Parent', fig, 'Position', pos_NE);
vfi_active_ax(ax2); hold(ax2, 'on');
set(ax2, 'FontName', def_font, 'FontSize', 8.4, 'Box', 'on');

ep_x = (1:3)';
plot(ax2, ep_x, FIE.NetDebt_PctGDP_3(:), '-s',  'Color', c_purp,  'MarkerFaceColor', c_purp,  'LineWidth', 2.3, 'MarkerSize', 6.2);
plot(ax2, ep_x, FIE.Psy_Share_Pct_3(:),  '--s', 'Color', c_red,   'MarkerFaceColor', c_red,   'LineWidth', 2.1, 'MarkerSize', 5.8);
plot(ax2, ep_x, NZE.NetDebt_PctGDP_3(:), '-o',  'Color', c_navy,  'MarkerFaceColor', c_navy,  'LineWidth', 2.3, 'MarkerSize', 6.2);
plot(ax2, ep_x, NZE.Psy_Share_Pct_3(:),  '--o', 'Color', c_amber, 'MarkerFaceColor', c_amber, 'LineWidth', 2.1, 'MarkerSize', 5.8);

y_end_4 = [FIE.NetDebt_PctGDP_3(3); FIE.Psy_Share_Pct_3(3); NZE.NetDebt_PctGDP_3(3) + 1.5; NZE.Psy_Share_Pct_3(3) - 1.5];
lbl_end_4 = { ...
    sprintf('FI Debt %.1f%%',  FIE.NetDebt_PctGDP_3(3)); ...
    sprintf('FI HILMO %.1f%%', FIE.Psy_Share_Pct_3(3)); ...
    sprintf('NZ Debt %.1f%%',  NZE.NetDebt_PctGDP_3(3)); ...
    sprintf('NZ CAMHS %.1f%%', NZE.Psy_Share_Pct_3(3))};
text(ax2, repmat(3.06, 4, 1), y_end_4, lbl_end_4, ...
    'FontName', def_font, 'FontSize', 7.2, 'FontWeight', 'bold', ...
    'Color', [0.14, 0.19, 0.26], 'Interpreter', 'none');

text(ax2, 1.95, 62.0, ...
    sprintf('2009 Pivot:\nNZ Debt %.1f%% | TFR %.2f\nFI Debt %.1f%% | TFR %.2f', ...
    NZE.NetDebt_PctGDP_3(2), NZE.TFR_Nat_3(2), FIE.NetDebt_PctGDP_3(2), FIE.TFR_Nat_3(2)), ...
    'FontName', def_font, 'FontSize', 7.1, 'FontWeight', 'bold', 'HorizontalAlignment', 'center', ...
    'Color', [0.14, 0.19, 0.26], 'Interpreter', 'none');

set(ax2, 'XTick', ep_x, 'XTickLabel', {'T0 (1967 / 1972)'; 'T2009 (2009 Pivot)'; 'SS0 (2026 Baseline)'});
if isprop(ax2, 'TickLabelInterpreter'), set(ax2, 'TickLabelInterpreter', 'none'); end
xlim(ax2, [0.75, 3.62]); ylim(ax2, [0, 94]);
ylabel(ax2, 'Debt (% GDP)  |  Gate-3 Psyche (%)', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
grid(ax2, 'on');

%% =========================================================================
%  PANEL C (SW): NZ Dunedin-vs-GUiNZ Cohort Representativeness Horse-Race
%% =========================================================================
render_strip_2row_hr(fig, leg_SW, ...
    'C. NZ Horse-Race: Frozen 1972 Dunedin + Shocks (Left) vs. GUiNZ 2009 (Right)', ...
    [c_slate; c_navy; c_sky; c_amber; c_red; c_purp], ...
    {'1972 Dunedin T0'; '1972->2009 Drift'; '2009->2026 Base'; ...
     'Post-09 Phys Shocks'; 'Metro AHC Squeeze'; '2026 GUiNZ Obs'}, ...
    [0.015; 0.345; 0.680; 0.015; 0.345; 0.680], ...
    [0.36;  0.36;  0.36;  0.06;  0.06;  0.06], def_font);

ax3 = axes('Parent', fig, 'Position', pos_SW);
vfi_active_ax(ax3); hold(ax3, 'on');
set(ax3, 'FontName', def_font, 'FontSize', 8.4, 'Box', 'on');

NZH = Led.NZ_HorseRace;
xR  = (1:5)';
bwC = 0.28;
xL  = xR - 0.17;
xM  = xR + 0.17;

c0       = NZH.Dunedin_T0_1972_Pct_5(:);
c1       = NZH.Dunedin_T2009_Pct_5(:);
c2       = NZH.Dunedin_SS0_2026_Pct_5(:);
c_tot    = NZH.Frozen1972_Plus_Shocks_2026_5(:);
ahc_pos  = max(0.0, NZH.Shock_UrbanAHC_Propagator_pp_5(:));
phys_net = max(0.0, (c_tot - c2) - ahc_pos);
c3_vis   = c2 + phys_net;
c4_vis   = c3_vis + ahc_pos;
g_obs    = NZH.GUiNZ_SS0_2026_Obs_Pct_5(:);

xL_25  = repmat(xL, 5, 1);
y_lo25 = [zeros(5, 1); c0; c1; c2;     c3_vis];
y_hi25 = [c0;          c1; c2; c3_vis; c4_vis];
C_25   = [repmat(c_slate, 5, 1); repmat(c_navy, 5, 1); repmat(c_sky, 5, 1); ...
          repmat(c_amber, 5, 1); repmat(c_red, 5, 1)];
draw_cdata_bars_vec(ax3, xL_25, y_lo25, y_hi25, bwC, C_25);
draw_bars_vec(ax3,       xM,    zeros(5, 1), g_obs, bwC, c_purp);

lbl_c = arrayfun(@(v) sprintf('%+.1f pp', v), NZH.Modern_Cohort_Residual_pp_5(:), 'UniformOutput', false);
text(ax3, xM, max(c4_vis, g_obs) + 0.9, lbl_c, 'FontName', def_font, 'FontSize', 6.6, ...
    'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
    'Color', c_purp, 'Interpreter', 'none');

text(ax3, 0.52, 43.2, ...
    sprintf('Nat. 1972->2026 Explained: %.1f%%  |  Gradient Flip: r = %.2f -> +%.2f (Delta r = +%.3f)', ...
    NZH.Explained_Share_1972_2026_Pct_5(5), ...
    NZH.Spatial_Pearson_Unshocked_r, NZH.Spatial_Pearson_Level_r, NZH.Spatial_Pearson_Delta_r), ...
    'FontName', def_font, 'FontSize', 6.8, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', ...
    'Color', [0.12, 0.18, 0.24], 'Interpreter', 'none');

set(ax3, 'XTick', xR, 'XTickLabel', NZH.Region_Labels_5);
if isprop(ax3, 'TickLabelInterpreter'), set(ax3, 'TickLabelInterpreter', 'none'); end
xlim(ax3, [0.42, 5.58]); ylim(ax3, [0, 45.0]);
ylabel(ax3, 'Cohort Hardship / Struggle Share (%)', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
grid(ax3, 'on');

%% =========================================================================
%  PANEL D (SE): Finland Peruskoulu 1967 -> T2009 -> FBC1987 2026 Horse-Race
%% =========================================================================
render_strip_1row_hr(fig, leg_SE, ...
    'D. Finland Twin: 1967 Pre-Peruskoulu -> 2009 Peak -> 2026 FBC1987', ...
    [c_navy; c_teal; c_purp], ...
    {'1967 Pre-Peruskoulu T0'; '2009 Peak T2009'; '2026 FBC1987 SS0'}, ...
    [0.015; 0.385; 0.700], def_font);

ax4 = axes('Parent', fig, 'Position', pos_SE);
vfi_active_ax(ax4); hold(ax4, 'on');
set(ax4, 'FontName', def_font, 'FontSize', 8.4, 'Box', 'on');

FIH = Led.FI_HorseRace;
bwD = 0.22;
xD_15 = [xR - 0.24; xR; xR + 0.24];
yD_15 = [FIH.Peruskoulu_T0_1967_Pct_5(:); FIH.Finland_T2009_Peak_Pct_5(:); FIH.FBC1987_SS0_2026_Obs_Pct_5(:)];
CD_15 = [repmat(c_navy, 5, 1); repmat(c_teal, 5, 1); repmat(c_purp, 5, 1)];
draw_cdata_bars_vec(ax4, xD_15, zeros(15, 1), yD_15, bwD, CD_15);

lbl_d = arrayfun(@(a, b) sprintf('%.1f->%.1f%%', a, b), ...
    FIH.Peruskoulu_T0_1967_Pct_5(:), FIH.FBC1987_SS0_2026_Obs_Pct_5(:), 'UniformOutput', false);
text(ax4, xR, max([FIH.Peruskoulu_T0_1967_Pct_5(:), FIH.FBC1987_SS0_2026_Obs_Pct_5(:)], [], 2) + 0.7, ...
    lbl_d, 'FontName', def_font, 'FontSize', 6.5, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Color', [0.12, 0.22, 0.20], 'Interpreter', 'none');

text(ax4, 5.48, 32.8, ...
    sprintf('Peruskoulu + ECEC Compression Banked by 2009:\nNational %.1f%% (1967) -> %.1f%% (2009) -> %.1f%% (2026)\nPost-2009 Strain Shifted to Gate-3 HILMO & 84.5%% Debt', ...
    FIH.Peruskoulu_T0_1967_Pct_5(5), FIH.Finland_T2009_Peak_Pct_5(5), FIH.FBC1987_SS0_2026_Obs_Pct_5(5)), ...
    'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'VerticalAlignment', 'top', ...
    'Color', [0.08, 0.28, 0.24], 'Interpreter', 'none');

set(ax4, 'XTick', xR, 'XTickLabel', FIH.Region_Labels_5);
if isprop(ax4, 'TickLabelInterpreter'), set(ax4, 'TickLabelInterpreter', 'none'); end
xlim(ax4, [0.42, 5.58]); ylim(ax4, [0, 34.5]);
ylabel(ax4, 'Cohort Hardship / Struggle Share (%)', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
grid(ax4, 'on');

png_path = fullfile(OutputDir, sprintf('Fig_T2009_Drift_And_Cohort_HorseRace_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, png_path, 300);
fprintf('  -> Saved Wave H T2009 Drift & Cohort Horse-Race dashboard to: %s\n', png_path);

if strcmpi(vis_mode, 'off') && ishghandle(fig)
    close(fig);
end
Out.FigurePath = png_path;
end

function render_strip_1row_hr(fig, pos_leg, title_str, C_Kx3, lbls_K, x_sw_K, def_font)
axL = axes('Parent', fig, 'Position', pos_leg, 'Visible', 'off');
hold(axL, 'on'); xlim(axL, [0, 1]); ylim(axL, [0, 1]);
text(axL, 0.50, 0.78, title_str, 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Color', [0.08, 0.13, 0.20], 'Interpreter', 'none');
patch(axL, [0.0, 1.0, 1.0, 0.0], [0.04, 0.04, 0.50, 0.50], [0.965, 0.972, 0.982], ...
    'EdgeColor', [0.80, 0.84, 0.89], 'LineWidth', 0.75);
nK = numel(lbls_K);
draw_cdata_bars_vec(axL, x_sw_K(:) + 0.012, repmat(0.14, nK, 1), repmat(0.40, nK, 1), 0.022, C_Kx3);
text(axL, x_sw_K(:) + 0.028, repmat(0.27, nK, 1), lbls_K(:), 'FontName', def_font, 'FontSize', 7.0, ...
    'FontWeight', 'bold', 'VerticalAlignment', 'middle', 'Color', [0.14, 0.19, 0.26], 'Interpreter', 'none');
end

function render_strip_2row_hr(fig, pos_leg, title_str, C_6x3, lbls_6, x_6, y_lo_6, def_font)
axL = axes('Parent', fig, 'Position', pos_leg, 'Visible', 'off');
hold(axL, 'on'); xlim(axL, [0, 1]); ylim(axL, [0, 1]);
text(axL, 0.50, 0.84, title_str, 'FontName', def_font, 'FontSize', 9.1, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Color', [0.08, 0.13, 0.20], 'Interpreter', 'none');
patch(axL, [0.0, 1.0, 1.0, 0.0], [0.02, 0.02, 0.64, 0.64], [0.965, 0.972, 0.982], ...
    'EdgeColor', [0.80, 0.84, 0.89], 'LineWidth', 0.75);
draw_cdata_bars_vec(axL, x_6(:) + 0.012, y_lo_6(:), y_lo_6(:) + 0.20, 0.022, C_6x3);
text(axL, x_6(:) + 0.028, y_lo_6(:) + 0.10, lbls_6(:), 'FontName', def_font, 'FontSize', 6.8, ...
    'FontWeight', 'bold', 'VerticalAlignment', 'middle', 'Color', [0.14, 0.19, 0.26], 'Interpreter', 'none');
end

function draw_bars_vec(ax, x_c, y_lo, y_hi, bw, col_rgb)
hw = 0.5 * bw;
xv = [x_c(:)' - hw; x_c(:)' + hw; x_c(:)' + hw; x_c(:)' - hw];
yv = [y_lo(:)';     y_lo(:)';     y_hi(:)';     y_hi(:)'];
patch(ax, 'XData', xv, 'YData', yv, 'FaceColor', col_rgb, ...
    'EdgeColor', [0.16, 0.20, 0.26], 'LineWidth', 0.65);
end

function draw_cdata_bars_vec(ax, x_c, y_lo, y_hi, bw, C_Nx3)
hw = 0.5 * bw;
xv = [x_c(:)' - hw; x_c(:)' + hw; x_c(:)' + hw; x_c(:)' - hw];
yv = [y_lo(:)';     y_lo(:)';     y_hi(:)';     y_hi(:)'];
patch(ax, 'XData', xv, 'YData', yv, ...
    'FaceVertexCData', C_Nx3, 'FaceColor', 'flat', ...
    'EdgeColor', [0.16, 0.20, 0.26], 'LineWidth', 0.65);
end
