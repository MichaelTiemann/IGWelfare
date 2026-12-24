function figE8 = Plot_LeeSeshadri_Counterfactuals(LSOut, Params, Opts)
%% RENDER 2-PANEL PORTRAIT LEE-SESHADRI EARNINGS & WELFARE PAYOFFS (ZERO BASELINE IMPLICIT)
% File: plots/fiscal_and_distributional/Plot_LeeSeshadri_Counterfactuals.m
% Pure presentation/export driver consuming LSOut from Compute_LeeSeshadri_Counterfactuals.m.

if nargin < 3 || isempty(Opts), Opts = struct(); end
if isfield(Opts, 'Regions') && ~isempty(Opts.Regions)
    Regions = Opts.Regions;
else
    Regions = Params.Regions;
end

Ebar_LR = LSOut.Ebar_LR;
CE_LR   = LSOut.CE_LR;
N_pol   = size(Ebar_LR, 1);

vis_e8 = IGW_UI_Style('headless_vis');
figE8  = IGW_UI_Style('figure_iso', 'A4_portrait', ...
    'Name', 'Lee & Seshadri 4-Region Counterfactuals', 'Visible', vis_e8);
tiledlayout(figE8, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');

CleanLabels  = {'BM Baseline'; 'P0 Early (0-5)'; 'P1/P2 Mentoring (6-17)'; 'BN Raid Schooling'; 'P0 + Youth Grant E'};
ActiveLabels = CleanLabels(1:N_pol);
SubLabels    = ActiveLabels(2:end);
x_cf         = (1:numel(SubLabels))';

% Panel A: Long-Run Average Lifetime Earnings Gain vs. Status Quo (0% Baseline Implicit)
ax1 = nexttile; hold(ax1, 'on');
b_earn = bar(ax1, x_cf, Ebar_LR(2:end, :), 'grouped', 'BarWidth', 0.82);
yline(ax1, 0, 'k-', 'LineWidth', 1.0, 'HandleVisibility', 'off');
E_sub = Ebar_LR(2:end, :);
ylim(ax1, [min(-0.8, min(E_sub(:)) * 1.28), max(8.5, max(E_sub(:)) * 1.22)]);
xlim(ax1, [0.45, numel(SubLabels) + 0.55]);
ylabel(ax1, '\Delta Lifetime Earnings (%)', 'FontWeight', 'bold');
title(ax1, 'A. Long-Run Average Lifetime Earnings Gain vs. Status Quo (0% Baseline)', 'FontSize', 10.2, 'FontWeight', 'bold');
set(ax1, 'XTick', x_cf, 'XTickLabel', SubLabels, 'FontSize', 8.8, 'FontWeight', 'bold');
xtickangle(ax1, 12);
grid(ax1, 'on'); box(ax1, 'on');
lgd = legend(ax1, b_earn, Regions, 'Orientation', 'horizontal', 'Location', 'northoutside', 'FontSize', 8.6);
IGW_UI_Style('dock_north', lgd);

% Panel B: Long-Run Newborn Welfare Gain vs. Status Quo (0% Baseline Implicit)
ax2 = nexttile; hold(ax2, 'on');
bar(ax2, x_cf, CE_LR(2:end, :), 'grouped', 'BarWidth', 0.82);
yline(ax2, 0, 'k-', 'LineWidth', 1.0, 'HandleVisibility', 'off');
CE_sub = CE_LR(2:end, :);
ylim(ax2, [min(-0.8, min(CE_sub(:)) * 1.28), max(9.5, max(CE_sub(:)) * 1.22)]);
xlim(ax2, [0.45, numel(SubLabels) + 0.55]);
ylabel(ax2, 'Newborn Welfare Gain (CE\_LR %)', 'FontWeight', 'bold');
title(ax2, 'B. Long-Run Newborn Welfare Gain vs. Status Quo (0% Baseline)', 'FontSize', 10.2, 'FontWeight', 'bold');
set(ax2, 'XTick', x_cf, 'XTickLabel', SubLabels, 'FontSize', 8.8, 'FontWeight', 'bold');
xtickangle(ax2, 12);
grid(ax2, 'on'); box(ax2, 'on');

do_export = ~isfield(Opts, 'Export_Tables_Figures') || logical(Opts.Export_Tables_Figures);
if do_export
    explicit_out = '';
    if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir), explicit_out = Opts.OutputDir; end
    out_dir = Resolve_IGW_OutputDir(explicit_out, Params.Profile_ID);
    IGW_UI_Style('export_png', figE8, fullfile(out_dir, 'FigE8_LeeSeshadri_4Region_Counterfactuals.png'), 300);
    plot_only = isfield(Opts, 'PlotOnly') && logical(Opts.PlotOnly);
    if ~plot_only && isfield(LSOut, 'T_IGE')
        writetable(LSOut.T_IGE,     fullfile(out_dir, 'Table4_4Region_LeeSeshadri_IGE.csv'), 'WriteRowNames', true);
        writetable(LSOut.T_Out,     fullfile(out_dir, 'Table5_4Region_LeeSeshadri_Output_Welfare.csv'), 'WriteRowNames', true);
        writetable(LSOut.T_VarExpl, fullfile(out_dir, 'Table6_4Region_LeeSeshadri_Table12_VarianceExplained.csv'), 'WriteRowNames', true);
    end
    if strcmpi(vis_e8, 'off') && ishandle(figE8), close(figE8); end
end
end
