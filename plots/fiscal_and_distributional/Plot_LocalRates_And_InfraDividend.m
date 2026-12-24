function Out = Plot_LocalRates_And_InfraDividend(Params, Opts)
%% WAVE CR3: 4-PANEL LOCAL COUNCIL RATES, 2023->2026 COALITION SHOCK & 60-YR INFRASTRUCTURE DIVIDEND DASHBOARD
% File: plots/fiscal_and_distributional/Plot_LocalRates_And_InfraDividend.m
%   Panel A: 2023 -> 2026 Coalition Shock & 60-Yr Sector 4B Renewal Backlog Trajectory (Pre2023 vs SS0 vs Reform)
%   Panel B: Real Household Council Rates / Municipal Tax Trajectory & $/yr/HH Maintenance Dividend (2023..2086)
%   Panel C: Regional Report-6 60-Yr Present-Value Dividend (2% SRTP) & Rural North/South Commutation
%   Panel D: Vertical Fiscal Mandate Contrast (NZ vs FI) & Q1 Regressive UAGC Burden Relief (% of AHC Income)

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'Spatial_Mode', '5reg', 'dt', 3));
elseif ischar(Params) || isstring(Params)
    Params = Configure_Model_Params(struct('Profile_Name', char(Params), 'Spatial_Mode', '5reg', 'dt', 3));
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Local_Rev_PctGDP_SS0')
    sp_init = '5reg';
    if isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
        sp_init = char(Params.Spatial_Mode);
    end
    pid_init = 'NZ_Dunedin1972';
    if isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID)
        pid_init = char(Params.Profile_ID);
    end
    Params = Configure_Model_Params(struct('Profile_Name', pid_init, 'Spatial_Mode', sp_init, 'dt', 3));
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

explicit_out = '';
if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    explicit_out = char(Opts.OutputDir);
end
OutputDir = Resolve_IGW_OutputDir(explicit_out, Params.Profile_ID);

write_csv = ~isfield(Opts, 'Write_CSV') || logical(Opts.Write_CSV);
LR = Compute_Local_Rates_And_Infra_Dividend_Ledger(Params, struct('Write_CSV', write_csv, 'OutputDir', OutputDir));

% Load twin jurisdiction reference for Panel D vertical fiscal mismatch contrast:
if strncmpi(Params.Profile_ID, 'FI_', 3)
    P_Twin = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'Spatial_Mode', '4reg', 'dt', 3));
else
    P_Twin = Configure_Model_Params(struct('Profile_Name', 'FI_FBC1987', 'Spatial_Mode', '4reg', 'dt', 3));
end
LR_Twin = Compute_Local_Rates_And_Infra_Dividend_Ledger(P_Twin, struct('Write_CSV', false));

def_font = get(0, 'DefaultAxesFontName');
vis_m    = IGW_UI_Style('headless_vis');
fig      = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('Local Council Rates & Sector 4B Infrastructure Dividend (%s)', LR.Profile_ID), ...
    'Visible', vis_m);

c_navy  = [0.10, 0.28, 0.58];
c_teal  = [0.02, 0.54, 0.40];
c_amber = [0.84, 0.42, 0.04];
c_crim  = [0.74, 0.14, 0.18];
c_slate = [0.38, 0.45, 0.54];
c_plum  = [0.46, 0.20, 0.58];

yrs  = LR.Years;
csym = LR.Currency_Symbol;
ciso = LR.Currency_ISO;

% --- PANEL A: 2023->2026 Coalition Shock & 60-Yr Renewal Backlog Compression ---
axA = axes('Parent', fig, 'Position', [0.052, 0.565, 0.420, 0.365], 'FontName', def_font);
hold(axA, 'on'); grid(axA, 'on'); box(axA, 'on');
plot(axA, yrs, LR.SS0.Backlog_Pct_t,              '-',  'Color', c_crim,  'LineWidth', 2.8);
plot(axA, yrs, LR.PreCoalition_2023.Backlog_Pct_t,'--', 'Color', c_amber, 'LineWidth', 2.1);
plot(axA, yrs, LR.Reform.Backlog_Pct_t,           '-',  'Color', c_teal,  'LineWidth', 2.9);
plot(axA, yrs, LR.Reform_From_2023.Backlog_Pct_t, ':',  'Color', c_navy,  'LineWidth', 2.1);
xline(axA, LR.Reform_Launch_Year, 'k:', 'LineWidth', 1.3, 'HandleVisibility', 'off');
xlim(axA, [yrs(1), yrs(end)]);

cs = LR.Coalition_2023_to_2026_Summary;
itemsA = { ...
    '-',  c_crim,  2.8, 'none', sprintf('Post-Coalition SS0 (2026: %.1f%% -> 2086: %.1f%%)', LR.SS0.Backlog_Pct_t(LR.Idx_2026), LR.SS0.Backlog_Pct_t(end)); ...
    '--', c_amber, 2.1, 'none', sprintf('Pre-Coalition 2023 Trend (Wedge: +%.1f pp @ 2026)', cs.Backlog_Coalition_Wedge_2026_pp); ...
    '-',  c_teal,  2.9, 'none', sprintf('Preventive Compact (2026 Launch -> %.1f%% @ 2086)', LR.Reform.Backlog_Pct_t(end)); ...
    ':',  c_navy,  2.1, 'none', 'No-Delay 2023 Compact Counterfactual'};
igw_smart_incanvas_legend(axA, itemsA, struct('FontSize', 7.2, 'PreferLocs', {{'northeast', 'southeast'}}, 'AutoExpandY', true));
xlabel(axA, 'Calendar Year (T0 = 2023 Pre-Shock -> 2026 Anchor -> 2086)', 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(axA, 'Sector 4B Renewal Backlog (% of Stock)', 'FontSize', 9.2, 'FontWeight', 'bold');
title(axA, sprintf('A. %s Renewal Backlog & 2023->2026 Stop-Go Wedge', LR.Profile_ID), 'Interpreter', 'none', 'FontSize', 10.4, 'FontWeight', 'bold');

% --- PANEL B: Real Council Rates per HH & Annual Maintenance Dividend (2023..2086) ---
axB = axes('Parent', fig, 'Position', [0.535, 0.565, 0.425, 0.365], 'FontName', def_font);
hold(axB, 'on'); grid(axB, 'on'); box(axB, 'on');
plot(axB, yrs, LR.Rates_Per_HH_SS0_Nat_t,        '-',  'Color', c_crim,  'LineWidth', 2.8);
plot(axB, yrs, LR.Rates_Per_HH_Pre2023_Nat_t,    '--', 'Color', c_amber, 'LineWidth', 2.0);
plot(axB, yrs, LR.Rates_Per_HH_Reform_Nat_t,     '-',  'Color', c_teal,  'LineWidth', 2.9);
plot(axB, yrs, LR.Rates_Per_HH_Reform2023_Nat_t, ':',  'Color', c_navy,  'LineWidth', 2.0);
plot(axB, yrs, LR.Rates_Dividend_Per_HH_Rural_t, '-.', 'Color', c_plum,  'LineWidth', 2.2);
xline(axB, LR.Reform_Launch_Year, 'k:', 'LineWidth', 1.3, 'HandleVisibility', 'off');
xlim(axB, [yrs(1), yrs(end)]);

itemsB = { ...
    '-',  c_crim,  2.8, 'none', sprintf('SS0 Real Bill (+%.1f%%/decade; 2056: %s%.0f/HH)', LR.SS0_Decade_Escalation_Pct, csym, LR.Rates_Per_HH_SS0_Nat_t(LR.Idx_Yr30_PostLaunch)); ...
    '--', c_amber, 2.0, 'none', sprintf('Pre-Coalition 2023 Trend (2023->26 Jump: +%s%.0f/HH)', csym, cs.Real_Rates_Jump_2023_to_2026_CurrPerHH); ...
    '-',  c_teal,  2.9, 'none', sprintf('Reform Bill (+%.1f%%/decade; 2056 Div: +%s%.0f/HH)', LR.Reform_Decade_Escalation_Pct, csym, LR.Yr30_Dividend_Per_HH_Nat_Curr); ...
    ':',  c_navy,  2.0, 'none', 'No-Delay 2023 Reform Bill'; ...
    '-.', c_plum,  2.2, 'none', sprintf('Rural HH Annual Dividend (2056: +%s%.0f/yr/HH)', csym, LR.Yr30_Dividend_Per_HH_Rural_Curr)};
igw_smart_incanvas_legend(axB, itemsB, struct('FontSize', 7.1, 'PreferLocs', {{'northwest', 'northeast'}}, 'AutoExpandY', true));
xlabel(axB, 'Calendar Year (2023..2086)', 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(axB, sprintf('Real %s (%s/yr per HH)', LR.Local_Tax_Label, ciso), 'Interpreter', 'none', 'FontSize', 9.2, 'FontWeight', 'bold');
title(axB, sprintf('B. Household %s Trajectory & Annual Dividend', LR.Local_Tax_Label), 'Interpreter', 'none', 'FontSize', 10.4, 'FontWeight', 'bold');

% --- PANEL C: Report-6 Regional 60-Yr PV Dividend (2% SRTP) & Rural/Provincial Relief ---
axC = axes('Parent', fig, 'Position', [0.052, 0.095, 0.420, 0.365], 'FontName', def_font);
hold(axC, 'on'); grid(axC, 'on'); box(axC, 'on');
pv2_kcurr = LR.PV2_Dividend_Per_HH_Report6_1x6(:) / 1000.0;
pv8_kcurr = LR.PV8_Dividend_Per_HH_Report6_1x6(:) / 1000.0;
x6        = (1:6)';
bw        = 0.34;
X_v2 = [x6 - bw, x6 - 0.02, x6 - 0.02, x6 - bw]';
Y_v2 = [zeros(1, 6); zeros(1, 6); pv2_kcurr'; pv2_kcurr'];
X_v8 = [x6 + 0.02, x6 + bw, x6 + bw, x6 + 0.02]';
Y_v8 = [zeros(1, 6); zeros(1, 6); pv8_kcurr'; pv8_kcurr'];
patch(axC, X_v2, Y_v2, c_teal, 'EdgeColor', [0.01, 0.35, 0.26], 'LineWidth', 1.0);
patch(axC, X_v8, Y_v8, c_navy, 'EdgeColor', [0.06, 0.18, 0.38], 'LineWidth', 1.0);
set(axC, 'XTick', 1:6, 'XTickLabel', strrep(LR.Report6_Names, '_', ' '));
xlim(axC, [0.4, 6.6]);
ymax_c = max(1.0, 1.24 * max(pv2_kcurr));
ylim(axC, [0, ymax_c]);
lbl_pv = arrayfun(@(v) sprintf('+%s%.1fk', csym, v), pv2_kcurr, 'UniformOutput', false);
text(axC, x6 - 0.18, pv2_kcurr + 0.03 * ymax_c, lbl_pv, 'HorizontalAlignment', 'center', 'FontSize', 7.6, 'FontWeight', 'bold', 'Color', [0.01, 0.38, 0.28]);

itemsC = { ...
    '-', c_teal, 5.0, 'none', sprintf('60-Yr PV Dividend @ SRTP (Nat: +%s%.1fk/HH)', csym, pv2_kcurr(1)); ...
    '-', c_navy, 5.0, 'none', sprintf('60-Yr PV Dividend @ Treasury Hurdle (Nat: +%s%.1fk/HH)', csym, pv8_kcurr(1))};
igw_smart_incanvas_legend(axC, itemsC, struct('FontSize', 7.2, 'PreferLocs', {{'northwest', 'northeast'}}, 'AutoExpandY', false));
xlabel(axC, 'Report-6 Spatial Grouping (Exact 5reg <-> 4reg Commutation)', 'Interpreter', 'none', 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(axC, sprintf('60-Yr Cumulative PV Dividend (k%s / HH)', ciso), 'FontSize', 9.2, 'FontWeight', 'bold');
title(axC, sprintf('C. Regional 60-Yr PV Dividend & Supply Unlock (Yr30 delta_H: %.2fx)', LR.Reform.delta_H_Unlock_Mult_Nat_t(LR.Idx_Yr30_PostLaunch)), ...
    'Interpreter', 'none', 'FontSize', 10.4, 'FontWeight', 'bold');

% --- PANEL D: Regressive Q1 UAGC Burden (% AHC Income) & NZ vs FI Mandate Contrast ---
axD = axes('Parent', fig, 'Position', [0.535, 0.095, 0.425, 0.365], 'FontName', def_font);
hold(axD, 'on'); grid(axD, 'on'); box(axD, 'on');
plot(axD, yrs, LR.UAGC_Regressive_Burden_SS0_PctAHC_Nat_t,    '-',  'Color', c_crim,  'LineWidth', 2.8);
plot(axD, yrs, LR.UAGC_Regressive_Burden_Reform_PctAHC_Nat_t, '-',  'Color', c_teal,  'LineWidth', 2.9);
plot(axD, yrs, LR_Twin.UAGC_Regressive_Burden_SS0_PctAHC_Nat_t,    '--', 'Color', c_slate, 'LineWidth', 2.0);
plot(axD, yrs, LR_Twin.UAGC_Regressive_Burden_Reform_PctAHC_Nat_t, ':',  'Color', c_navy,  'LineWidth', 2.1);
xline(axD, LR.Reform_Launch_Year, 'k:', 'LineWidth', 1.3, 'HandleVisibility', 'off');
xlim(axD, [yrs(1), yrs(end)]);

itemsD = { ...
    '-',  c_crim,  2.8, 'none', sprintf('%s SS0 Fixed UAGC (%.0f%% S4B / %.0f%% HC; 2056: %.2f%% AHC)', ...
        LR.Profile_ID, 100*LR.Local_Sector4B_Mandate_Share, 100*LR.Local_HumanCap_Mandate_Share, LR.UAGC_Regressive_Burden_SS0_PctAHC_Nat_t(LR.Idx_Yr30_PostLaunch)); ...
    '-',  c_teal,  2.9, 'none', sprintf('%s LVT + UAGC Retirement (2056: %.2f%% AHC)', ...
        LR.Profile_ID, LR.UAGC_Regressive_Burden_Reform_PctAHC_Nat_t(LR.Idx_Yr30_PostLaunch)); ...
    '--', c_slate, 2.0, 'none', sprintf('Twin %s SS0 Fixed Charge (%.0f%% S4B / %.0f%% HC)', ...
        LR_Twin.Profile_ID, 100*LR_Twin.Local_Sector4B_Mandate_Share, 100*LR_Twin.Local_HumanCap_Mandate_Share); ...
    ':',  c_navy,  2.1, 'none', sprintf('Twin %s Reform Fixed Charge', LR_Twin.Profile_ID)};
igw_smart_incanvas_legend(axD, itemsD, struct('FontSize', 7.0, 'PreferLocs', {{'northeast', 'northwest'}}, 'AutoExpandY', true));
xlabel(axD, 'Calendar Year (2023..2086)', 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(axD, 'Q1 Regressive Fixed-Charge Burden (% of Q1 AHC Income)', 'FontSize', 9.2, 'FontWeight', 'bold');
title(axD, 'D. Low-Income Regressive Fixed-Charge Relief & Vertical Fiscal Mandate', 'Interpreter', 'none', 'FontSize', 10.4, 'FontWeight', 'bold');

fig_path = fullfile(OutputDir, sprintf('Fig_LocalRates_And_InfraDividend_%s.png', LR.Calibration_Anchor));
IGW_UI_Style('export_png', fig, fig_path, 300);
if strcmpi(vis_m, 'off') && ishghandle(fig), close(fig); end

Out = LR;
Out.Twin_Comparison = LR_Twin;
Out.FigurePath      = fig_path;
end
