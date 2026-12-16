function Out = Plot_Doc1G_Decadal_Ratchet_And_OptionValue(Params, Opts)
%% PLOT_DOC1G_DECADAL_RATCHET_AND_OPTIONVALUE (DOCUMENT 1G & DOCUMENT 2R)
% File: plots/Plot_Doc1G_Decadal_Ratchet_And_OptionValue.m
% Cross-platform (MATLAB HG2 & GNU Octave) 4-panel A3_landscape sans-serif dashboard
% driven strictly by Compute_Shock_Cascade_And_Ratchet_Ledger Mode C (Table 40) and
% Eval_Resilience_Bellman_Tail_Check (Table 41, VFI Toolkit 1.0x Bellman):
%   Panel A (NW): 75-Year (T = 25) Sovereign Debt Ratchet — Unshocked vs Decadal Shocks
%   Panel B (NE): 75-Year Household Welfare (CE%) Under Decadal Shocks & OCL Scarring
%   Panel C (SW): Unpriced Resilience Option Value (ROV) — Full Tier-3 vs Zero-Tier-3 Floor
%   Panel D (SE): 1.0x-Kronecker VFI Toolkit Ex-Ante Precautionary Tail-Risk Check

if nargin < 1 || isempty(Params)
    Params = Ensure_Workbench_Initialized();
elseif ischar(Params) || isstring(Params)
    Params = Configure_Model_Params(struct('Profile_ID', char(Params), 'dt', 3));
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Calibration_Anchor')
    Params = Configure_Model_Params(Params);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    OutputDir = char(Opts.OutputDir);
else
    OutputDir = Resolve_IGW_OutputDir('', Params.Profile_ID);
end
AnchorTag = char(Params.Calibration_Anchor);

write_csv    = isfield(Opts, 'Write_CSV') && logical(Opts.Write_CSV);
enable_tier3 = ~isfield(Opts, 'Enable_Tier3_Cascades') || logical(Opts.Enable_Tier3_Cascades);
grid_mode    = 'compact';
if isfield(Opts, 'Bellman_Grid_Mode') && ~isempty(Opts.Bellman_Grid_Mode)
    grid_mode = char(Opts.Bellman_Grid_Mode);
end

if isfield(Opts, 'Ledger38_40') && isstruct(Opts.Ledger38_40) && isfield(Opts.Ledger38_40, 'ModeC')
    L40 = Opts.Ledger38_40;
else
    L40 = Compute_Shock_Cascade_And_Ratchet_Ledger(Params, ...
        struct('Mode', 'C', 'Enable_Resilience', true, 'Enable_Tier3_Cascades', enable_tier3, ...
               'Write_CSV', write_csv, 'OutputDir', OutputDir));
end

if isfield(Opts, 'Ledger41') && isstruct(Opts.Ledger41) && isfield(Opts.Ledger41, 'Table41')
    B41 = Opts.Ledger41;
else
    B41 = Eval_Resilience_Bellman_Tail_Check(Params.Profile_ID, ...
        struct('Enable_Bellman_Tail_Feedback', true, 'Enable_Tier3_Cascades', enable_tier3, ...
               'Grid_Mode', grid_mode, 'Write_CSV', write_csv, 'OutputDir', OutputDir));
end

MC   = L40.ModeC;
yrs  = MC.Years_T(:);
shkY = yrs(MC.Is_Shock_Step_T);

%% Render 4-Panel A3 Landscape Sans-Serif Publication Figure
vis_m = IGW_UI_Style('headless_vis');
fig   = IGW_UI_Style('figure_iso', 'A3_landscape', 'Visible', vis_m);

c_teal  = [0.05, 0.43, 0.35]; % SS2 Compact / Full Tier-3 Option Value
c_emrld = [0.14, 0.63, 0.50]; % SS2 Unshocked / Zero-Tier-3 Floor
c_navy  = [0.14, 0.34, 0.62]; % Deterministic VFI / Surplus Anchor
c_amber = [0.86, 0.53, 0.08]; % SS0 Unshocked Drift
c_red   = [0.78, 0.19, 0.18]; % SS0 Shocked Ratchet / Degraded Tail
c_slate = [0.55, 0.60, 0.66];

pos_NW = [0.068, 0.560, 0.405, 0.370];
pos_NE = [0.560, 0.560, 0.400, 0.370];
pos_SW = [0.068, 0.082, 0.405, 0.375];
pos_SE = [0.565, 0.082, 0.395, 0.375];

%% ========================================================================
%  PANEL A (NW): 75-Year Sovereign Debt Ratchet (% GDP)
%% ========================================================================
ax1 = axes('Parent', fig, 'Position', pos_NW);
vfi_active_ax(ax1);
hold(ax1, 'on');
set(ax1, 'FontName', 'Helvetica', 'FontSize', 9.2, 'Box', 'on');

ymax_a = max(120.0, 1.15 * max([MC.Debt_SS0_Shocked_T; MC.Debt_SS2_Shocked_T]));
X_shk_2xK = [shkY'; shkY'];
Y_shk_2xK = repmat([0.0; ymax_a], 1, numel(shkY));
plot(ax1, X_shk_2xK, Y_shk_2xK, ':', 'Color', c_slate, 'LineWidth', 1.0);

fill(ax1, [yrs; flipud(yrs)], [MC.Debt_SS0_Shocked_T; flipud(MC.Debt_SS0_Unshocked_T)], ...
    c_red, 'FaceAlpha', 0.12, 'EdgeColor', 'none');
fill(ax1, [yrs; flipud(yrs)], [MC.Debt_SS2_Shocked_T; flipud(MC.Debt_SS2_Unshocked_T)], ...
    c_teal, 'FaceAlpha', 0.16, 'EdgeColor', 'none');

plot(ax1, yrs, MC.Debt_SS0_Shocked_T,   '-',  'Color', c_red,   'LineWidth', 2.8);
plot(ax1, yrs, MC.Debt_SS0_Unshocked_T, '--', 'Color', c_amber, 'LineWidth', 2.2);
plot(ax1, yrs, MC.Debt_SS2_Shocked_T,   '-',  'Color', c_teal,  'LineWidth', 2.8);
plot(ax1, yrs, MC.Debt_SS2_Unshocked_T, '-.', 'Color', c_emrld, 'LineWidth', 2.1);

xlim(ax1, [min(yrs), max(yrs)]);
ylim(ax1, [0.0, ymax_a]);
xlabel(ax1, 'Calendar Year (dt = 3 yrs; T = 25 Steps / 75-Yr Window)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(ax1, 'Net Sovereign Debt (% of GDP)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
title(ax1, sprintf('A. Decadal Shock Debt Ratchet vs. Dynamic Surplus Sink (%s)', Params.Profile_ID), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.4, 'FontWeight', 'bold');

Items1 = { ...
    '-',  c_red,   2.7, 'none', sprintf('SS0 Shocked Ratchet (End: %.0f%% GDP)', MC.Debt_SS0_Shocked_T(end)); ...
    '--', c_amber, 2.2, 'none', sprintf('SS0 Unshocked Drift (End: %.0f%% GDP)', MC.Debt_SS0_Unshocked_T(end)); ...
    '-',  c_teal,  2.7, 'none', sprintf('SS2 Shocked w/ %.0f%% Surplus Sink (End: %.0f%%)', 100*MC.Surplus_Debt_Share, MC.Debt_SS2_Shocked_T(end)); ...
    '-.', c_emrld, 2.1, 'none', sprintf('SS2 Unshocked Portfolio GE (End: %.0f%%)', MC.Debt_SS2_Unshocked_T(end))};
igw_smart_incanvas_legend(ax1, Items1, struct('PreferLocs', {{'northwest'}}, 'FontSize', 6.8));
grid(ax1, 'on');

%% ========================================================================
%  PANEL B (NE): 75-Year Household Welfare Trajectory (CE%) Under Shocks
%% ========================================================================
ax2 = axes('Parent', fig, 'Position', pos_NE);
vfi_active_ax(ax2);
hold(ax2, 'on');
set(ax2, 'FontName', 'Helvetica', 'FontSize', 9.2, 'Box', 'on');

ymin_b = min(-10.0, 1.15 * min(MC.CE_SS0_Shocked_T));
ymax_b = max(15.0,  1.22 * max(MC.CE_SS2_Unshocked_T));
plot(ax2, X_shk_2xK, repmat([ymin_b; ymax_b], 1, numel(shkY)), ':', 'Color', c_slate, 'LineWidth', 1.0);
plot(ax2, [min(yrs), max(yrs)], [0.0, 0.0], '-', 'Color', [0.30, 0.35, 0.42], 'LineWidth', 0.9);

fill(ax2, [yrs; flipud(yrs)], [MC.CE_SS0_Unshocked_T; flipud(MC.CE_SS0_Shocked_T)], ...
    c_red, 'FaceAlpha', 0.12, 'EdgeColor', 'none');
fill(ax2, [yrs; flipud(yrs)], [MC.CE_SS2_Unshocked_T; flipud(MC.CE_SS2_Shocked_T)], ...
    c_teal, 'FaceAlpha', 0.15, 'EdgeColor', 'none');

plot(ax2, yrs, MC.CE_SS2_Unshocked_T, '-.', 'Color', c_emrld, 'LineWidth', 2.2);
plot(ax2, yrs, MC.CE_SS2_Shocked_T,   '-',  'Color', c_teal,  'LineWidth', 2.8);
plot(ax2, yrs, MC.CE_SS0_Unshocked_T, '--', 'Color', c_amber, 'LineWidth', 2.2);
plot(ax2, yrs, MC.CE_SS0_Shocked_T,   '-',  'Color', c_red,   'LineWidth', 2.8);

xlim(ax2, [min(yrs), max(yrs)]);
ylim(ax2, [ymin_b, ymax_b]);
xlabel(ax2, 'Calendar Year (5 Decadal Shock Waves Marked by Vertical Dotted Lines)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(ax2, 'Household Consumption-Equiv. Welfare (CE %)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
title(ax2, 'B. Cohort Hysteresis vs. Absorptive Slack Under Decadal Shocks', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.4, 'FontWeight', 'bold');

Items2 = { ...
    '-.', c_emrld, 2.2, 'none', 'SS2 Unshocked Transition'; ...
    '-',  c_teal,  2.7, 'none', sprintf('SS2 Shocked (End: %+.1f%% CE)', MC.CE_SS2_Shocked_T(end)); ...
    '--', c_amber, 2.2, 'none', 'SS0 Unshocked Baseline Drift'; ...
    '-',  c_red,   2.7, 'none', sprintf('SS0 Shocked Scarring (End: %.1f%% CE)', MC.CE_SS0_Shocked_T(end))};
igw_smart_incanvas_legend(ax2, Items2, struct('PreferLocs', {{'southwest', 'northwest'}}, 'FontSize', 6.8));
grid(ax2, 'on');

%% ========================================================================
%  PANEL C (SW): Unpriced Resilience Option Value (ROV): Tier-3 vs Zero-Tier-3
%% ========================================================================
ax3 = axes('Parent', fig, 'Position', pos_SW);
vfi_active_ax(ax3);
hold(ax3, 'on');
set(ax3, 'FontName', 'Helvetica', 'FontSize', 9.2, 'Box', 'on');

ymax_c = max(3.0, 1.28 * max(MC.ROV_Flow_CE_pp_T));
plot(ax3, X_shk_2xK, repmat([0.0; ymax_c], 1, numel(shkY)), ':', 'Color', c_slate, 'LineWidth', 1.0);

fill(ax3, [yrs; flipud(yrs)], [MC.ROV_ZeroTier3_Flow_CE_pp_T; zeros(size(yrs))], ...
    c_navy, 'FaceAlpha', 0.16, 'EdgeColor', 'none');
fill(ax3, [yrs; flipud(yrs)], [MC.ROV_Flow_CE_pp_T; flipud(MC.ROV_ZeroTier3_Flow_CE_pp_T)], ...
    c_teal, 'FaceAlpha', 0.18, 'EdgeColor', 'none');

plot(ax3, yrs, MC.ROV_Flow_CE_pp_T,           '-',  'Color', c_teal, 'LineWidth', 2.9);
plot(ax3, yrs, MC.ROV_ZeroTier3_Flow_CE_pp_T, '--', 'Color', c_navy, 'LineWidth', 2.4);

text(ax3, yrs(2), 0.88 * ymax_c, ...
    sprintf('75-Yr 2%% SRTP Avoided Damage: %.0f B %s (Zero-Tier-3 Floor: %.0f B %s)', ...
    MC.ROV_PV2pct_BCurr, L40.Currency_ISO, MC.ROV_ZeroTier3_PV2pct_BCurr, L40.Currency_ISO), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 7.6, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'Color', [0.10, 0.22, 0.20]);

xlim(ax3, [min(yrs), max(yrs)]);
ylim(ax3, [0.0, ymax_c]);
xlabel(ax3, 'Calendar Year (Avoided SS0 Shock Drag Minus SS2 Shock Drag)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(ax3, 'Resilience Option Value Flow (+CE pp)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
title(ax3, 'C. Unpriced Resilience Option Value (Full Cascades vs. Zero-Tier-3 Floor)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.4, 'FontWeight', 'bold');

Items3 = { ...
    '-',  c_teal, 2.8, 'none', sprintf('Full Tier-3 ROV (SRTP Mean: +%.2f pp CE)', MC.ROV_Mean_CE_pp); ...
    '--', c_navy, 2.3, 'none', sprintf('Zero-Tier-3 Floor ROV (SRTP Mean: +%.2f pp CE)', MC.ROV_ZeroTier3_Mean_CE_pp)};
igw_smart_incanvas_legend(ax3, Items3, struct('PreferLocs', {{'southeast', 'northwest'}}, 'FontSize', 6.9));
grid(ax3, 'on');

%% ========================================================================
%  PANEL D (SE): 1.0x-Kronecker VFI Toolkit Ex-Ante Precautionary Check
%% ========================================================================
ax4 = axes('Parent', fig, 'Position', pos_SE);
vfi_active_ax(ax4);
hold(ax4, 'on');
set(ax4, 'FontName', 'Helvetica', 'FontSize', 8.9, 'Box', 'on');

ord_b = (6:-1:1)';
yb    = (1:6)';
ce_b  = B41.Welfare_CE_vs_B0_6(ord_b);
p_b   = 100.0 * B41.Tail_Hazard_p_6(ord_b);
lbl_cases = {
    'B5: SS2 Compact (Tail ON)';
    'B4: SS2 Compact (Tail OFF)';
    'B3: SS1 Foundation (Tail ON)';
    'B2: Offshore NDC/Pine (Tail ON)';
    'B1: SS0 Baseline (Tail ON)';
    'B0: SS0 Baseline (Tail OFF)'
};

cols_b = [c_teal; c_navy; c_emrld; c_red; c_amber; c_slate];
bh_d   = 0.32;
for i = 1:6
    v  = ce_b(i);
    x0 = min(0.0, v);
    x1 = max(0.0, v);
    patch(ax4, [x0, x1, x1, x0], [yb(i) - bh_d, yb(i) - bh_d, yb(i) + bh_d, yb(i) + bh_d], ...
        cols_b(i, :), 'FaceAlpha', 0.86, 'EdgeColor', cols_b(i, :) * 0.72, 'LineWidth', 0.85);
end

xmin_d = min(-12.0, 1.42 * min(ce_b));
xmax_d = max(26.0,  1.38 * max(ce_b));
span_d = xmax_d - xmin_d;

for i = 1:6
    v = ce_b(i);
    tag_i = sprintf('%+.2f%% (p=%.1f%%)', v, p_b(i));
    if v >= 0.0
        xt = v + 0.016 * span_d;
        ha = 'left';
    else
        xt = v - 0.016 * span_d;
        ha = 'right';
    end
    text(ax4, xt, yb(i), tag_i, 'Interpreter', 'none', 'FontName', 'Helvetica', ...
        'FontSize', 7.2, 'FontWeight', 'bold', 'HorizontalAlignment', ha, ...
        'VerticalAlignment', 'middle', 'Color', [0.12, 0.18, 0.24]);
end

plot(ax4, [0.0, 0.0], [0.3, 6.7], '-', 'Color', [0.25, 0.30, 0.36], 'LineWidth', 1.1);
text(ax4, xmin_d + 0.02 * span_d, 6.45, ...
    sprintf('Ex-Ante Precautionary Dividend = %+.2f pp CE (1.0x State Ratio; 0-ULP OFF)', ...
    B41.Precautionary_Dividend_CE_pp), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 7.3, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'Color', c_teal);

set(ax4, 'YTick', yb, 'YTickLabel', lbl_cases);
xlim(ax4, [xmin_d, xmax_d]);
ylim(ax4, [0.35, 6.85]);
xlabel(ax4, 'VFI Toolkit Dynastic Welfare vs. B0 (CE %; 26,901 Canonical States/Age)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.1, 'FontWeight', 'bold');
title(ax4, 'D. VFI Toolkit 1.0x Bellman Precautionary Tail-Compression Dividend', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.4, 'FontWeight', 'bold');
grid(ax4, 'on');

fig_path = fullfile(OutputDir, sprintf('Fig_Doc1G_Decadal_Ratchet_And_OptionValue_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, fig_path, 300);
close(fig);

Out = struct();
Out.Profile_ID         = Params.Profile_ID;
Out.Calibration_Anchor = AnchorTag;
Out.FigurePNG          = fig_path;
Out.Ledger40           = L40;
Out.Ledger41           = B41;
end
