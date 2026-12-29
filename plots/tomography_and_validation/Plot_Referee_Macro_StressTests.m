function Out = Plot_Referee_Macro_StressTests(Params, Opts)
%% 4-PANEL REFEREE MACRO & EFFICACY STRESS-TEST DASHBOARD
% File: plots/tomography_and_validation/Plot_Referee_Macro_StressTests.m
% Renders Fig_Referee_Macro_And_Efficacy_StressTests_<AnchorTag>.png:
%   Panel A (Top-Left)    : SOE Interest-Rate Boundary (Delta_r = 0 vs Empirical Debt Spread vs Canonical)
%   Panel B (Top-Right)   : Central-Bank Taylor-Rule OCR & Tradable Crowd-Out Across 4 Rollout Architectures
%   Panel C (Bottom-Left) : Continuous Quebec ECE Scale-Up Attenuation Curve (psi_efficacy & Breakeven Floors)
%   Panel D (Bottom-Right): Combined Hostile-Referee Worst-Case Survival Margin (Regional & National CE%)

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

S = Compute_Referee_Macro_StressTests(Params, struct('Write_CSV', true, 'OutputDir', OutputDir));

def_font = get(0, 'DefaultAxesFontName');
vis_m    = IGW_UI_Style('headless_vis');
fig      = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('Referee Macro, Taylor-Rule OCR & Quebec ECE Stress-Tests (%s)', AnchorTag), ...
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
% PANEL A: SOE HORIZONTAL CAPITAL SUPPLY (Delta_r = 0) VS. SPREAD ELASTICITY
% =========================================================================
axA = axes('Parent', fig, 'Position', posA, 'FontName', def_font);
yyaxis(axA, 'left'); hold(axA, 'on'); grid(axA, 'on'); box(axA, 'on');

RG    = S.SOE_Rate_Grid;
r_mat = [ ...
    RG.Pure_SOE_ZeroSpread.CE_SS1_Nat_Pct,   RG.Pure_SOE_ZeroSpread.CE_SS2_Nat_Pct; ...
    RG.Canonical_Baseline.CE_SS1_Nat_Pct,    RG.Canonical_Baseline.CE_SS2_Nat_Pct; ...
    RG.Optimistic_NFA_Spread.CE_SS1_Nat_Pct, RG.Optimistic_NFA_Spread.CE_SS2_Nat_Pct];
tax_v = [ ...
    RG.Pure_SOE_ZeroSpread.Req_Tax_SS2_Pct; ...
    RG.Canonical_Baseline.Req_Tax_SS2_Pct; ...
    RG.Optimistic_NFA_Spread.Req_Tax_SS2_Pct];

bA = bar(axA, 1:3, r_mat, 'grouped', 'BarWidth', 0.72);
set(bA(1), 'FaceColor', c_navy);
set(bA(2), 'FaceColor', c_teal);
ylim(axA, [0, max(r_mat(:)) * 1.30]);
ylabel(axA, 'National Welfare Gain (CE %)', 'FontSize', 9.5, 'FontWeight', 'bold');
set(vfi_active_ax(axA), 'YColor', [0.12, 0.12, 0.12]);

yyaxis(axA, 'right'); hold(axA, 'on');
yline(axA, S.tau_l_base_pct, '--', 'Color', c_crim, 'LineWidth', 1.4, 'HandleVisibility', 'off');
plot(axA, (1:3)', tax_v, '-d', 'Color', c_amber, 'MarkerFaceColor', c_amber, 'LineWidth', 2.6, 'MarkerSize', 7.5);
ylim(axA, [min(tax_v) - 2.5, S.tau_l_base_pct + 3.5]);
ylabel(axA, sprintf('Required SS2 %s Rate (%%)', Params.Tax_Labor_Label), 'FontSize', 9.5, 'FontWeight', 'bold');
set(vfi_active_ax(axA), 'YColor', c_amber, 'Color', 'none');

xlim(axA, [0.45, 3.55]);
set(axA, 'XTick', 1:3, 'XTickLabel', {'Pessimistic SOE (0 bps)', 'Central OECD (-36 bps)', 'Optimistic NFA (-54 bps)'}, ...
    'TickLabelInterpreter', 'none', 'FontSize', 8.6, 'FontWeight', 'bold');

itemsA = { ...
    'bar', c_navy,  1.0, 'none', 'Phase 1 (SS1) National CE %'; ...
    'bar', c_teal,  1.0, 'none', 'Phase 2 (SS2) National CE %'; ...
    '-',   c_amber, 2.6, 'd',    sprintf('SS2 %s Rate (vs %.1f%% Base)', Params.Tax_Labor_Label, S.tau_l_base_pct)};
metaA = igw_smart_incanvas_legend(axA, itemsA, struct('FontSize', 6.9, 'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));

title(axA, sprintf('A. SOE Horizontal Capital Supply (dr = 0 Retains %+.1f%% SS2 CE & Cuts Tax)', RG.Pure_SOE_ZeroSpread.CE_SS2_Nat_Pct), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

% =========================================================================
% PANEL B: TAYLOR-RULE OCR & NON-TRADABLE CAPACITY CORRIDOR (YEARS 0-25)
% =========================================================================
axB = axes('Parent', fig, 'Position', posB, 'FontName', def_font);
hold(axB, 'on'); grid(axB, 'on'); box(axB, 'on');

TS  = S.Taylor_Suite;
yrT = TS.Years;
patch(axB, [yrT(1), yrT(end), yrT(end), yrT(1)], [-25, -25, 25, 25], ...
    [0.86, 0.97, 0.90], 'EdgeColor', 'none', 'FaceAlpha', 0.55, 'HandleVisibility', 'off');
yline(axB, 0.0,  'k-',  'LineWidth', 1.0, 'HandleVisibility', 'off');
yline(axB, 25.0, ':',   'Color', c_teal, 'LineWidth', 1.2, 'HandleVisibility', 'off');

p_9p6 = TS.Unprioritized_9p6Pct_Infra_Surge.Delta_OCR_bps_t;
p_bb  = TS.Unfunded_BigBang_Day1.Delta_OCR_bps_t;
p_tc  = TS.Unsequenced_TaxCut_First.Delta_OCR_bps_t;
p_syn = TS.Synchronized_13Wave_Compact.Delta_OCR_bps_t;

plot(axB, yrT, p_9p6, ':',  'Color', c_purple, 'LineWidth', 2.5);
plot(axB, yrT, p_bb,  '--', 'Color', c_crim,   'LineWidth', 2.6);
plot(axB, yrT, p_tc,  '-.', 'Color', c_amber,  'LineWidth', 2.4);
plot(axB, yrT, p_syn, '-',  'Color', c_teal,   'LineWidth', 3.1);

yB_top = ceil(max([p_9p6; p_bb]) * 1.18 / 25.0) * 25.0;
xlim(axB, [0, 25]); ylim(axB, [-35, max(195, yB_top)]);

itemsB = { ...
    ':',  c_purple, 2.5, 'none', sprintf('9.6%% Civil Wish-List (Peak %+.0f bps)', max(p_9p6)); ...
    '--', c_crim,   2.6, 'none', sprintf('Unfunded Day-1 Big-Bang (Peak %+.0f bps)', max(p_bb)); ...
    '-.', c_amber,  2.4, 'none', sprintf('Upfront Tax-Cut Impulse (Peak %+.0f bps)', max(p_tc)); ...
    '-',  c_teal,   3.1, 'none', sprintf('Synchronized 13-Wave + Tax Ramps (|dOCR| <= %.0f bps)', max(abs(p_syn)))};
metaB = igw_smart_incanvas_legend(axB, itemsB, struct('FontSize', 6.8, 'PreferLocs', {{'northeast'}}, 'AutoExpandY', false));

xlabel(axB, 'Rollout Horizon (Years 0-25)', 'FontSize', 9.4, 'FontWeight', 'bold');
ylabel(axB, sprintf('%s Impulse (bps)', TS.Synchronized_13Wave_Compact.CentralBank_Label), ...
    'Interpreter', 'none', 'FontSize', 9.4, 'FontWeight', 'bold');
title(axB, 'B. Central-Bank Taylor-Rule Gauge: Neutral +/-25 bps Corridor vs. Overheating', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

% =========================================================================
% PANEL C: BAKER-GRUBER-MILLIGAN ("QUEBEC") EFFICACY ATTENUATION CURVE
% =========================================================================
axC = axes('Parent', fig, 'Position', posC, 'FontName', def_font);
yyaxis(axC, 'left'); hold(axC, 'on'); grid(axC, 'on'); box(axC, 'on');

ET = S.Efficacy_Sweep_Table;
yline(axC, 1.0, 'k--', 'LineWidth', 1.3, 'HandleVisibility', 'off');
xline(axC, 50.0, ':', 'Color', c_amber, 'LineWidth', 1.5, 'HandleVisibility', 'off');
xline(axC, 100*S.psi_breakeven_2pct, '-.', 'Color', c_teal, 'LineWidth', 1.5, 'HandleVisibility', 'off');

plot(axC, 100*ET.Psi_Efficacy, ET.WholeCompact_Fiscal_Ratio_2pct, ':', 'Color', c_amber, 'LineWidth', 2.2);
plot(axC, 100*ET.Psi_Efficacy, ET.Fiscal_BCR_2pct, '-',  'Color', c_teal, 'LineWidth', 2.9);
plot(axC, 100*ET.Psi_Efficacy, ET.Fiscal_BCR_8pct, '--', 'Color', c_navy, 'LineWidth', 2.4);
plot(axC, 100*S.psi_breakeven_2pct, 1.0, 'o', 'Color', c_teal, 'MarkerFaceColor', 'w', 'MarkerSize', 7.5, 'LineWidth', 1.8, 'HandleVisibility', 'off');
ylim(axC, [0, max(ET.WholeCompact_Fiscal_Ratio_2pct) * 1.24]);
ylabel(axC, 'Year-5 Recognised Fiscal BCR (x Outlay)', 'FontSize', 9.5, 'FontWeight', 'bold');
set(vfi_active_ax(axC), 'YColor', [0.12, 0.12, 0.12]);

yyaxis(axC, 'right'); hold(axC, 'on');
plot(axC, 100*ET.Psi_Efficacy, ET.CE_SS2_Nat_Pct, '-.', 'Color', c_purple, 'LineWidth', 2.5);
ylim(axC, [0, max(ET.CE_SS2_Nat_Pct) * 1.25]);
ylabel(axC, 'Long-Run SS2 National Welfare (CE %)', 'FontSize', 9.5, 'FontWeight', 'bold');
set(vfi_active_ax(axC), 'YColor', c_purple, 'Color', 'none');

xlim(axC, [10, 100]);
itemsC = { ...
    '-',  c_teal,   2.9, 'none', sprintf('Pure Stack-1 ECE BCR @ 2%% SRTP (psi* = %.0f%%)', 100*S.psi_breakeven_2pct); ...
    '--', c_navy,   2.4, 'none', sprintf('Pure Stack-1 ECE BCR @ 8%% Hurdle (%.2fx @ 100%%)', ET.Fiscal_BCR_8pct(end)); ...
    ':',  c_amber,  2.2, 'none', sprintf('Whole-Compact Ratio Memo (%.2fx @ 100%%)', ET.WholeCompact_Fiscal_Ratio_2pct(end)); ...
    '-.', c_purple, 2.5, 'none', 'SS2 National Welfare Gain (CE %, Right)'};
metaC = igw_smart_incanvas_legend(axC, itemsC, struct('FontSize', 6.6, 'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));

xlabel(axC, 'Public ECE & Mentoring Scale-Up Efficacy psi (%) [50% = Quebec Haircut]', 'FontSize', 9.4, 'FontWeight', 'bold');
title(axC, sprintf('C. Pure Stack-1 CBAx BCR (eng_A=0): %.2fx @ 100%%, %.2fx @ 50%% Haircut', ...
    ET.Fiscal_BCR_2pct(end), interp1(ET.Psi_Efficacy, ET.Fiscal_BCR_2pct, 0.50)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

% =========================================================================
% PANEL D: COMBINED HOSTILE-REFEREE WORST-CASE SURVIVAL MARGIN BY REGION
% =========================================================================
axD = axes('Parent', fig, 'Position', posD, 'FontName', def_font);
hold(axD, 'on'); grid(axD, 'on'); box(axD, 'on');

reg5_lbls = [S.Regions(:)', {'National'}];
base_5    = [RG.Canonical_Baseline.CE_SS2_Reg,    RG.Canonical_Baseline.CE_SS2_Nat_Pct];
r0_5      = [RG.Pure_SOE_ZeroSpread.CE_SS2_Reg,   RG.Pure_SOE_ZeroSpread.CE_SS2_Nat_Pct];
host_5    = [S.Hostile_WorstCase.CE_SS2_Reg,      S.Hostile_WorstCase.CE_SS2_Nat_Pct];

bD = bar(axD, 1:5, [base_5(:), r0_5(:), host_5(:)], 'grouped', 'BarWidth', 0.78);
set(bD(1), 'FaceColor', c_teal);
set(bD(2), 'FaceColor', c_navy);
set(bD(3), 'FaceColor', c_amber);

xlim(axD, [0.4, 5.6]); ylim(axD, [0, max(base_5) * 1.28]);
set(axD, 'XTick', 1:5, 'XTickLabel', reg5_lbls, 'TickLabelInterpreter', 'none', 'FontSize', 8.8, 'FontWeight', 'bold');

HW = S.Hostile_WorstCase;
text(axD, 3.05, max(base_5) * 0.88, ...
    sprintf('Combined Worst-Case (dr=0 + psi=50%% + 8%% Rate):\nNat SS2 = %+.1f%% CE | Yr-5 8%% BCR = %.2fx (%s%+.1fB)\nSS2 %s = %.1f%% (%+.2f pp vs Base)', ...
    HW.CE_SS2_Nat_Pct, HW.Yr5_Fiscal_BCR_8pct, S.Currency_Symbol, HW.Yr5_Net_Asset_8pct_B, ...
    Params.Tax_Labor_Label, HW.Req_Tax_SS2_Pct, HW.Tax_Delta_vs_SS0_pp), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.4, 'FontWeight', 'bold', ...
    'Color', [0.42, 0.20, 0.02], 'BackgroundColor', [1.00, 0.98, 0.93], 'EdgeColor', c_amber, 'Margin', 2.5);

itemsD = { ...
    'bar', c_teal,  1.0, 'none', 'Canonical SS2 Baseline'; ...
    'bar', c_navy,  1.0, 'none', 'Pure SOE World Rate (dr = 0)'; ...
    'bar', c_amber, 1.0, 'none', 'Combined Hostile Worst-Case (dr=0 + psi=50%)'};
metaD = igw_smart_incanvas_legend(axD, itemsD, struct('FontSize', 6.8, 'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));

ylabel(axD, 'Long-Run SS2 Welfare Survival Margin (CE %)', 'FontSize', 9.5, 'FontWeight', 'bold');
title(axD, 'D. Regional & National Survival Under Combined Hostile-Referee Assumptions', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

fig_path = fullfile(OutputDir, sprintf('Fig_Referee_Macro_And_Efficacy_StressTests_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, fig_path, 300);
if strcmpi(vis_m, 'off') && ishghandle(fig), close(fig); end

Out = S;
Out.FigurePath = fig_path;
Out.LegendMeta = [metaA, metaB, metaC, metaD];
end
