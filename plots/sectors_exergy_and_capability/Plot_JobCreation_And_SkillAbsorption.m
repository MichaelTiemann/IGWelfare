function Out = Plot_JobCreation_And_SkillAbsorption(Params, Opts)
%% 4-PANEL INFRASTRUCTURE SPRINGBOARD, SKILL-ABSORPTION & CAPACITY FRONTIER DASHBOARD
% File: plots/sectors_exergy_and_capability/Plot_JobCreation_And_SkillAbsorption.m
% Renders Fig_JobCreation_And_Infra_Springboard_<AnchorTag>.png:
%   Panel A (Top-Left)    : Skill-Tier Wage & Brain-Drain Scissor Across 5 Regimes (HLT vs Springboard)
%   Panel B (Top-Right)   : 60-Year FDR Hand-Off (Engine 1 Stewardship/Electrification -> Engine 2 Private z_h)
%   Panel C (Bottom-Left) : Regional & Skill-Tier Job Incidence (Rural/Small Trades + Metro Engineering)
%   Panel D (Bottom-Right): Capacity & Import-Leakage Frontier (Why Not Infinite? Golden 5.8-7.0% GDP Window)

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct('dt', 3));
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Kahui_ECE_13x5')
    Params = Configure_TimeGrid_Params(Params);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

explicit_out = '';
if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    explicit_out = Opts.OutputDir;
end
OutputDir = Resolve_IGW_OutputDir(explicit_out, Params.Profile_ID);
AnchorTag = Params.Calibration_Anchor;

led_opts           = Opts;
led_opts.Write_CSV = true;
led_opts.OutputDir = OutputDir;
J = Compute_JobCreation_And_SkillAbsorption_Ledger(Params, led_opts);

def_font = get(0, 'DefaultAxesFontName');
vis_m    = IGW_UI_Style('headless_vis');
fig      = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('Infrastructure Springboard, z_l->z_h Firm Entry & Skill Absorption (%s)', AnchorTag), ...
    'Visible', vis_m);

posA = [0.060, 0.560, 0.405, 0.365];
posB = [0.545, 0.560, 0.395, 0.365];
posC = [0.060, 0.080, 0.405, 0.365];
posD = [0.545, 0.080, 0.395, 0.365];

c_teal   = [0.02, 0.54, 0.40];
c_navy   = [0.12, 0.30, 0.60];
c_amber  = [0.85, 0.44, 0.04];
c_crim   = [0.76, 0.14, 0.18];
c_purple = [0.46, 0.18, 0.62];

% =========================================================================
% PANEL A: SKILL-TIER WAGE & BRAIN-DRAIN SCISSOR ACROSS 5 REGIMES
% =========================================================================
axA = axes('Parent', fig, 'Position', posA, 'FontName', def_font);
yyaxis(axA, 'left'); hold(axA, 'on'); grid(axA, 'on'); box(axA, 'on');

T27   = J.Table27_5Regimes;
w_mat = 100.0 * ([T27.w_Core_Trades_Index, T27.w_Thriving_Grad_Index] - 1.0);
yline(axA, 0.0, 'k-', 'LineWidth', 1.0, 'HandleVisibility', 'off');
bA = bar(axA, 1:5, w_mat, 'grouped', 'BarWidth', 0.76);
set(bA(1), 'FaceColor', c_navy);
set(bA(2), 'FaceColor', c_teal);
ylim(axA, [min(-12, min(w_mat(:))*1.35), max(w_mat(:))*1.38]);
ylabel(axA, 'Real Skill Wage Change vs. SS0 (%)', 'FontSize', 9.4, 'FontWeight', 'bold');
set(vfi_active_ax(axA), 'YColor', [0.12, 0.12, 0.12]);

yyaxis(axA, 'right'); hold(axA, 'on');
plot(axA, (1:5)', T27.HighSkill_Emig_Share_Pct, '-d', 'Color', c_crim, 'MarkerFaceColor', c_crim, 'LineWidth', 2.6, 'MarkerSize', 7.5);
ylim(axA, [0, max(T27.HighSkill_Emig_Share_Pct) * 1.38]);
ylabel(axA, sprintf('Skilled Youth Emigration to %s (%%)', Params.External_Dest_Label), ...
    'Interpreter', 'none', 'FontSize', 9.4, 'FontWeight', 'bold');
set(vfi_active_ax(axA), 'YColor', c_crim, 'Color', 'none');

xlim(axA, [0.4, 5.6]);
set(axA, 'XTick', 1:5, 'XTickLabel', {'1. SS0 Base', '2. HC Alone', '3. 9.6% Boom', '4. Demand Only', '5. FDR Spring'}, ...
    'TickLabelInterpreter', 'none', 'FontSize', 8.4, 'FontWeight', 'bold');

itemsA = { ...
    'bar', c_navy, 1.0, 'none', 'Core Trades Wage (h3-h5, Left)'; ...
    'bar', c_teal, 1.0, 'none', 'Thriving Analytical Wage (h6-h7, Left)'; ...
    '-',   c_crim, 2.6, 'd',    'High-Skill Brain-Drain Rate (%, Right)'};
metaA = igw_smart_incanvas_legend(axA, itemsA, struct('FontSize', 6.8, 'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));

title(axA, 'A. Skill-Wage & Brain-Drain Scissor: Why Supply-Only HC Leaks Abroad', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

% =========================================================================
% PANEL B: THE 60-YEAR TWO-STAGE FDR HAND-OFF (ENGINE 1 -> ENGINE 2)
% =========================================================================
axB = axes('Parent', fig, 'Position', posB, 'FontName', def_font);
yyaxis(axB, 'left'); hold(axB, 'on'); grid(axB, 'on'); box(axB, 'on');

T28 = J.Table28_HandOff;
yr  = T28.Year;
e1  = T28.Engine1_Stewardship_Elec_kFTE;
e2  = T28.Engine2_Private_Tradable_zh_kFTE;
s4c = T28.Capacitating_S4A_kFTE;
rel = T28.Released_Reactive_And_zl_kFTE;

yline(axB, 0.0, 'k-', 'LineWidth', 1.1, 'HandleVisibility', 'off');
patch(axB, [yr; flipud(yr)], [zeros(size(yr)); flipud(e1)], c_amber, 'FaceAlpha', 0.42, 'EdgeColor', c_amber, 'LineWidth', 1.4, 'HandleVisibility', 'off');
patch(axB, [yr; flipud(yr)], [e1; flipud(e1 + e2)], c_teal, 'FaceAlpha', 0.42, 'EdgeColor', c_teal, 'LineWidth', 1.4, 'HandleVisibility', 'off');
patch(axB, [yr; flipud(yr)], [e1 + e2; flipud(e1 + e2 + s4c)], c_navy, 'FaceAlpha', 0.35, 'EdgeColor', c_navy, 'LineWidth', 1.2, 'HandleVisibility', 'off');
patch(axB, [yr; flipud(yr)], [zeros(size(yr)); flipud(rel)], c_crim, 'FaceAlpha', 0.25, 'EdgeColor', c_crim, 'LineWidth', 1.2, 'HandleVisibility', 'off');
plot(axB, yr, T28.Net_New_Dom_Jobs_kFTE, 'k-', 'LineWidth', 2.8);

ylim(axB, [min(rel)*1.28, max(e1 + e2 + s4c)*1.26]);
ylabel(axB, 'Sectoral Job Reallocation vs. Year 0 (kFTE)', 'FontSize', 9.4, 'FontWeight', 'bold');
set(vfi_active_ax(axB), 'YColor', [0.12, 0.12, 0.12]);

yyaxis(axB, 'right'); hold(axB, 'on');
plot(axB, yr, T28.Deferred_Maint_Deficit_Pct, '--', 'Color', c_purple, 'LineWidth', 2.4);
ylim(axB, [0, max(T28.Deferred_Maint_Deficit_Pct)*1.35]);
ylabel(axB, 'Deferred Infrastructure Backlog (%)', 'FontSize', 9.4, 'FontWeight', 'bold');
set(vfi_active_ax(axB), 'YColor', c_purple, 'Color', 'none');

xlim(axB, [0, 60]);
itemsB = { ...
    'bar', c_amber,  1.0, 'none', 'Engine 1: Stewardship & Electrification (Yrs 1-25)'; ...
    'bar', c_teal,   1.0, 'none', 'Engine 2: Private Tradable z_h Firms (Yrs 15-60)'; ...
    'bar', c_crim,   1.0, 'none', 'Released S4A Firefighting & z_l Overhead'; ...
    '--',  c_purple, 2.4, 'none', 'Deferred Maintenance Backlog (%, Right)'};
metaB = igw_smart_incanvas_legend(axB, itemsB, struct('FontSize', 6.7, 'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));

xlabel(axB, 'Years Since Compact Launch (0..60)', 'FontSize', 9.3, 'FontWeight', 'bold');
title(axB, 'B. 60-Yr FDR Hand-Off: Engine 1 Clears Backlog -> Engine 2 Crowds In Tradable z_h', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.1, 'FontWeight', 'bold');

% =========================================================================
% PANEL C: REGIONAL & SKILL-TIER INCIDENCE (PROVINCIAL TRADES + METRO R&D)
% =========================================================================
axC = axes('Parent', fig, 'Position', posC, 'FontName', def_font);
yyaxis(axC, 'left'); hold(axC, 'on'); grid(axC, 'on'); box(axC, 'on');

R0  = J.Regime_Results.SS0_Defer_And_RentSeek;
RS  = J.Regime_Results.Synchronized_FDR_Springboard;
dTr = RS.Trades_Jobs_Reg_kFTE     - R0.Trades_Jobs_Reg_kFTE;
dAn = RS.Analytical_Jobs_Reg_kFTE - R0.Analytical_Jobs_Reg_kFTE;
dLw = (RS.Retained_Jobs_Reg_kFTE - RS.Trades_Jobs_Reg_kFTE - RS.Analytical_Jobs_Reg_kFTE) ...
    - (R0.Retained_Jobs_Reg_kFTE - R0.Trades_Jobs_Reg_kFTE - R0.Analytical_Jobs_Reg_kFTE);

yline(axC, 0.0, 'k-', 'LineWidth', 1.1, 'HandleVisibility', 'off');
bC = bar(axC, 1:4, [dTr(:), dAn(:), dLw(:)], 'grouped', 'BarWidth', 0.78);
set(bC(1), 'FaceColor', c_navy);
set(bC(2), 'FaceColor', c_teal);
set(bC(3), 'FaceColor', c_crim);
ylim(axC, [min(dLw)*1.35, max([dTr(:); dAn(:)])*1.38]);
ylabel(axC, 'Net Change in Domestic Jobs by Tier (kFTE)', 'FontSize', 9.4, 'FontWeight', 'bold');
set(vfi_active_ax(axC), 'YColor', [0.12, 0.12, 0.12]);

yyaxis(axC, 'right'); hold(axC, 'on');
pct_lift_reg = 100.0 * (RS.Net_New_Jobs_Reg_kFTE ./ R0.Retained_Jobs_Reg_kFTE);
plot(axC, (1:4)', pct_lift_reg(:), '-s', 'Color', c_amber, 'MarkerFaceColor', c_amber, 'LineWidth', 2.6, 'MarkerSize', 7.5);
ylim(axC, [0, max(pct_lift_reg)*1.45]);
ylabel(axC, 'Total Regional Employment Lift (%)', 'FontSize', 9.4, 'FontWeight', 'bold');
set(vfi_active_ax(axC), 'YColor', c_amber, 'Color', 'none');

xlim(axC, [0.4, 4.6]);
set(axC, 'XTick', 1:4, 'XTickLabel', J.Regions, 'TickLabelInterpreter', 'none', 'FontSize', 8.8, 'FontWeight', 'bold');

itemsC = { ...
    'bar', c_navy,  1.0, 'none', 'Core Trades Expansion (h3-h5, kFTE)'; ...
    'bar', c_teal,  1.0, 'none', 'Thriving Engineering/R&D Expansion (h6-h7, kFTE)'; ...
    'bar', c_crim,  1.0, 'none', 'Struggling h1-h2 Pool Compression (Upgraded!)'; ...
    '-',   c_amber, 2.6, 's',    'Net Regional Employment Lift (%, Right)'};
metaC = igw_smart_incanvas_legend(axC, itemsC, struct('FontSize', 6.7, 'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));

title(axC, 'C. Spatial Job Incidence: Provincial Water/Grid/Bio Trades + Metro R&D', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

% =========================================================================
% PANEL D: INFRASTRUCTURE CAPACITY & IMPORT-LEAKAGE FRONTIER (3.5%..10.0% GDP)
% =========================================================================
axD = axes('Parent', fig, 'Position', posD, 'FontName', def_font);
yyaxis(axD, 'left'); hold(axD, 'on'); grid(axD, 'on'); box(axD, 'on');

TF = J.Table28B_Frontier;
gw = J.Golden_Window_PctGDP;
patch(axD, [gw(1), gw(2), gw(2), gw(1)], [-15, -15, 35, 35], [0.85, 0.96, 0.90], ...
    'EdgeColor', 'none', 'FaceAlpha', 0.55, 'HandleVisibility', 'off');
yline(axD, 0.0, 'k-', 'LineWidth', 1.0, 'HandleVisibility', 'off');

plot(axD, TF.I_Pub_PctGDP, TF.PDSA_Springboard_CE_Pct, '-',  'Color', c_teal, 'LineWidth', 3.0);
plot(axD, TF.I_Pub_PctGDP, TF.StopGo_Net_CE_Pct,       '--', 'Color', c_crim, 'LineWidth', 2.6);
plot(axD, J.Optimal_PDSA_Ipub_PctGDP, max(TF.PDSA_Springboard_CE_Pct), 'p', ...
    'Color', c_teal, 'MarkerFaceColor', c_teal, 'MarkerSize', 10, 'HandleVisibility', 'off');

ylim(axD, [min(TF.StopGo_Net_CE_Pct) - 3.0, max(TF.PDSA_Springboard_CE_Pct) * 1.24]);
ylabel(axD, 'Long-Run National Welfare (CE %)', 'FontSize', 9.4, 'FontWeight', 'bold');
set(vfi_active_ax(axD), 'YColor', [0.12, 0.12, 0.12]);

yyaxis(axD, 'right'); hold(axD, 'on');
yline(axD, 1.0, ':', 'Color', c_navy, 'LineWidth', 1.2, 'HandleVisibility', 'off');
plot(axD, TF.I_Pub_PctGDP, TF.PDSA_Dom_VA_Multiplier,   '-.', 'Color', c_navy,  'LineWidth', 2.3);
plot(axD, TF.I_Pub_PctGDP, TF.StopGo_Dom_VA_Multiplier, ':',  'Color', c_amber, 'LineWidth', 2.3);
ylim(axD, [0.2, 2.2]);
ylabel(axD, 'Domestic Value-Added Multiplier (x)', 'FontSize', 9.4, 'FontWeight', 'bold');
set(vfi_active_ax(axD), 'YColor', c_navy, 'Color', 'none');

xlim(axD, [3.5, 10.0]);
itemsD = { ...
    '-',  c_teal,  3.0, 'none', sprintf('PDSA Stewardship + z_h CE %% (Opt %.1f%% GDP)', J.Optimal_PDSA_Ipub_PctGDP); ...
    '--', c_crim,  2.6, 'none', 'Stop-Go Megaprojects Without HC/PDSA (CE %)'; ...
    '-.', c_navy,  2.3, 'none', 'PDSA Domestic Value-Added Multiplier (Right)'; ...
    ':',  c_amber, 2.3, 'none', 'Stop-Go Value-Added Multiplier (Right)'};
metaD = igw_smart_incanvas_legend(axD, itemsD, struct('FontSize', 6.6, 'PreferLocs', {{'southwest', 'northwest'}}, 'AutoExpandY', false));

xlabel(axD, 'Public Infrastructure Investment Share I_pub / GDP (%)', 'Interpreter', 'none', 'FontSize', 9.3, 'FontWeight', 'bold');
title(axD, sprintf('D. Why Not Infinite? Golden %.1f-%.1f%% GDP Corridor vs. OCR/Import Leakage', gw(1), gw(2)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.1, 'FontWeight', 'bold');

fig_path = fullfile(OutputDir, sprintf('Fig_JobCreation_And_Infra_Springboard_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, fig_path, 300);
if strcmpi(vis_m, 'off') && ishghandle(fig), close(fig); end

Out = J;
Out.FigurePath = fig_path;
Out.LegendMeta = [metaA, metaB, metaC, metaD];
end
