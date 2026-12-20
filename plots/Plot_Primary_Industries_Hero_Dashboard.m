function Out = Plot_Primary_Industries_Hero_Dashboard(Params, Opts)
%% 4-PANEL PRIMARY INDUSTRIES (SECTOR 1) 15- & 30-YR EXPORT-DOUBLING HERO DASHBOARD
% File: plots/Plot_Primary_Industries_Hero_Dashboard.m
% Renders an ISO A3-Landscape publication dashboard + Primary Coalition Roster
% evaluating the Farmer & Provincial Hub ("Rural_North", "Rural_South", "Small")
% Hero Perspective across P0..P3 (Zero Magic Numbers; pure upstream routing):
%   - Panel A: The 15- & 30-Year Export-Doubling Race (X_t / X_0 vs. 2.0x Target)
%   - Panel B: Farm-Gate & Provincial Town Balance-Sheet Waterfall (P3 vs. P1 Yr +30)
%   - Panel C: Catchment & Trunk Resilience (Rural-N, Rural-S, Small: R2/R3 vs. R6)
%   - Panel D: Where Provincial Youth Go (Rural & Small Talent Retention & z_h Careers)
%   - Bottom Strip: Dark-header Primary Industries Coalition Roster (5 Constituencies)
%
% Exported Figure:
%   output/<Profile_ID>/Fig_Primary_Industries_Hero_Dashboard_<Calibration_Anchor>.png

if nargin < 2 || isempty(Opts)
    Opts = struct();
end

sp_opt = get_str_opt(Opts, 'Spatial_Mode', '5reg');
if nargin < 1 || isempty(Params)
    Ensure_Workbench_Initialized;
    pid_init = Params.Profile_ID;
elseif ischar(Params) || isstring(Params)
    pid_init = char(Params);
    Params = struct();
else
    pid_init = get_str_opt(Params, 'Profile_ID', 'NZ_Dunedin1972');
end

if ~isstruct(Params) || ~isfield(Params, 'Calibration_Anchor') || ~isfield(Params, 'psi_retire_T') ...
        || ~strcmp(get_str_opt(Params, 'Spatial_Mode', ''), sp_opt)
    Params = Configure_TimeGrid_Params(Configure_Model_Params( ...
        struct('dt', 3, 'Profile_ID', pid_init, 'Spatial_Mode', sp_opt)));
end

dpi_export = get_num_opt(Opts, 'DPI', 250);
out_dir_in = get_str_opt(Opts, 'OutputDir', '');
enable_ndc = get_bool_opt(Opts, 'Enable_NDC', true);
close_fig  = get_bool_opt(Opts, 'CloseFigure', true);

if isfield(Opts, 'LedgerOut') && isstruct(Opts.LedgerOut) && isfield(Opts.LedgerOut, 'Table46A_ExportDoubling')
    L = Opts.LedgerOut;
else
    L = Compute_Primary_Export_Hero_Ledger(Params, ...
        struct('Spatial_Mode', sp_opt, 'Enable_NDC', enable_ndc, 'Write_CSV', false, 'Verbose', false));
end

out_dir  = Resolve_IGW_OutputDir(out_dir_in, Params.Profile_ID);
anch_tag = Params.Calibration_Anchor;
ccy      = L.Currency_ISO;
png_path = fullfile(out_dir, sprintf('Fig_Primary_Industries_Hero_Dashboard_%s.png', anch_tag));

fig = IGW_UI_Style('figure_iso', 'A3_landscape', 'Name', ...
    sprintf('Primary Industries Export-Doubling Hero Dashboard (%s)', Params.Profile_ID));
set(fig, 'Color', [1, 1, 1]);

% Palette (Okabe-Ito / Treasury Navy-Teal-Amber-Crimson harmony matching Wave 1):
c_worse = [0.78, 0.16, 0.16]; % Crimson: P1 Volume Rollback Mirage / R2-R3 Decay
c_ss0   = [0.45, 0.49, 0.54]; % Slate: P0 SS0 Commodity Drift / R1 Drift
c_s1iso = [0.85, 0.48, 0.06]; % Amber-Gold: P2 Farm-Gate Electrification S1-Only
c_ss2   = [0.07, 0.45, 0.68]; % Cerulean: Clean Exergy / Retained Outflow
c_civic = [0.05, 0.58, 0.42]; % Emerald Teal: P3 Primary + AgTech/Bio-S2 Hero / R6 Taiao
c_forest= [0.18, 0.52, 0.30]; % Forest Green: S1 Biological Margin & Green/CBAM Lift
c_navy  = [0.09, 0.15, 0.24]; % Header Navy

% Title banner across top of A3 canvas (extra margin above Panel A/B titles):
ax_hdr = axes('Parent', fig, 'Position', [0.03, 0.950, 0.94, 0.043], 'Visible', 'off');
xlim(ax_hdr, [0, 1]); ylim(ax_hdr, [0, 1]);
text(ax_hdr, 0.50, 0.70, sprintf( ...
    'Primary Industries (Sector 1) Export-Doubling & Provincial Hero Tomography (%s | %s)', ...
    Params.Profile_ID, ccy), ...
    'Interpreter', 'none', 'HorizontalAlignment', 'center', ...
    'FontSize', 13.5, 'FontWeight', 'bold', 'Color', c_navy);
text(ax_hdr, 0.50, 0.15, ...
    'Auditing the Rural Bargain: Commodity Rollback Mirage (P1) vs. S1-Only Electrification Ceiling (P2) vs. Electrified S1 + Regional Bio/AgTech S2 Compact (P3)', ...
    'Interpreter', 'none', 'HorizontalAlignment', 'center', ...
    'FontSize', 9.0, 'Color', [0.28, 0.33, 0.40]);

T46A    = L.Table46A_ExportDoubling;
T46B    = L.Table46B_RegionalDividend;
Years   = L.Years(:);
i15     = L.Idx_Yr15;
i30     = L.Idx_Yr30;
i60     = L.Idx_Yr60;
is_5reg = L.Topology.Is_5Reg;

%% =========================================================================
%  PANEL A (TOP-LEFT): THE 15- & 30-YEAR EXPORT-DOUBLING RACE (X_t / X_0)
%% =========================================================================
axA = axes('Parent', fig, 'Position', [0.055, 0.622, 0.415, 0.286]);
hold(axA, 'on'); box(axA, 'on'); grid(axA, 'on');
set(axA, 'FontSize', 7.8, 'GridAlpha', 0.22);

XM = L.Export_Mult_TxS; % [T x 4]: 1=P0, 2=P1, 3=P2, 4=P3
yr_pad_r = Years(end) + 8.5;

% Separate left-pocket (lgA over Yr0..Yr22) and right-pocket (boxA over Yr36..Yr60) bounds
% so Yr30 (x = 2056) sits in an open central corridor with zero legend/box collision:
y_lo_A          = min(0.60, min(XM(:)) - 0.08);
idx_leg_end     = min(i60, i15 + 7);
left_leg_floor  = max(2.14, max(max(XM(1:idx_leg_end, :))) + 0.22);
right_box_floor = max(max(XM(i30:end, :))) + 0.14;
y_hi_A          = max([y_lo_A + (left_leg_floor  - y_lo_A) / 0.54, ...
                       y_lo_A + (right_box_floor - y_lo_A) / 0.64, ...
                       3.35]);
span_A          = y_hi_A - y_lo_A;

plot(axA, [Years(i15), Years(i15)], [y_lo_A, y_hi_A], ':', 'Color', [0.68, 0.73, 0.80], 'LineWidth', 1.0);
plot(axA, [Years(i30), Years(i30)], [y_lo_A, y_hi_A], ':', 'Color', [0.68, 0.73, 0.80], 'LineWidth', 1.0);
plot(axA, [Years(1), Years(end)], [1.0, 1.0], '-', 'Color', [0.72, 0.76, 0.82], 'LineWidth', 0.9);
h_tgt = plot(axA, [Years(1), Years(end)], [2.0, 2.0], '--', 'Color', c_navy, 'LineWidth', 1.5);

h_p3 = plot(axA, Years, XM(:, 4), '-',  'Color', c_civic, 'LineWidth', 2.5);
h_p2 = plot(axA, Years, XM(:, 3), '-',  'Color', c_s1iso, 'LineWidth', 2.0);
h_p0 = plot(axA, Years, XM(:, 1), '--', 'Color', c_ss0,   'LineWidth', 1.6);
h_p1 = plot(axA, Years, XM(:, 2), '-.', 'Color', c_worse, 'LineWidth', 1.9);

% Milestone markers at Yr +15 and Yr +30:
ms_idx  = [i15, i30];
ms_cols = {c_ss0, c_worse, c_s1iso, c_civic};
for s = [1, 2, 3, 4]
    plot(axA, Years(ms_idx), XM(ms_idx, s), 'o', 'Color', ms_cols{s}, ...
        'MarkerFaceColor', ms_cols{s}, 'MarkerSize', 5.0);
end

% Right-edge trajectory labels at Yr +60 (repel P0/P1 slightly if close):
end_offs = [0.02, -0.02, 0.00, 0.00];
for s = 1:4
    text(axA, Years(end) + 0.8, XM(end, s) + end_offs(s), sprintf('%.2fx', XM(end, s)), ...
        'Interpreter', 'none', 'FontSize', 7.2, 'FontWeight', 'bold', 'Color', ms_cols{s}, ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle');
end

% Milestone callouts placed in the open central corridor:
text(axA, Years(i15) + 0.6, XM(i15, 4) - 0.032 * span_A, sprintf('Yr15: %.2fx', XM(i15, 4)), ...
    'Interpreter', 'none', 'FontSize', 7.0, 'FontWeight', 'bold', 'Color', c_civic, ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top');
text(axA, Years(i30), XM(i30, 4) + 0.034 * span_A, sprintf('Yr30: %.2fx', XM(i30, 4)), ...
    'Interpreter', 'none', 'FontSize', 7.3, 'FontWeight', 'bold', 'Color', c_civic, ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
text(axA, Years(i30), XM(i30, 3) + 0.028 * span_A, sprintf('S1 Cap %.2fx', XM(i30, 3)), ...
    'Interpreter', 'none', 'FontSize', 6.8, 'FontWeight', 'bold', 'Color', c_s1iso, ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
text(axA, Years(i30), XM(i30, 2) - 0.032 * span_A, sprintf('Mirage %.2fx', XM(i30, 2)), ...
    'Interpreter', 'none', 'FontSize', 6.8, 'FontWeight', 'bold', 'Color', c_worse, ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'top');

% Decomposition box docked cleanly to top-right corner (away from Yr30 = 2056 and lgA):
boxA_lines = { ...
    sprintf('P3 Yr+30 Lift (%+.1fB | %.2fx):', T46A.dX_Total_Yr30_BCurr(4), T46A.Export_Mult_Yr30_x(4)); ...
    sprintf('  * S1 High-Margin Bio: %+.1fB (%.2fx)', T46A.dX_S1_Yr30_BCurr(4), T46A.S1_Export_Mult_Yr30_x(4)); ...
    sprintf('  * S2 AgTech/Bio/Clean: %+.1fB (%.2fx)', T46A.dX_S2_ExDC_Yr30_BCurr(4), T46A.S2_Export_Mult_Yr30_x(4)); ...
    sprintf('g_B: %+.2f%% (P1) -> %+.2f%%/yr (P3)', ...
        T46A.Thirlwall_gB_Yr30_PctYr(2), T46A.Thirlwall_gB_Yr30_PctYr(4))};
text(axA, yr_pad_r - 1.0, y_hi_A - 0.028 * span_A, boxA_lines, ...
    'Interpreter', 'none', 'FontSize', 6.5, 'Color', c_navy, ...
    'HorizontalAlignment', 'right', 'VerticalAlignment', 'top', ...
    'BackgroundColor', [0.96, 0.98, 0.97], 'EdgeColor', [0.68, 0.80, 0.74], 'Margin', 3.0);

xlim(axA, [Years(1), yr_pad_r]);
ylim(axA, [y_lo_A, y_hi_A]);
xt_yrs = [Years(1), Years(i15), Years(i30), Years(1) + 45, Years(end)];
xt_lbl = {sprintf('%d (Yr0)', Years(1)), sprintf('%d (+15y)', Years(i15)), ...
          sprintf('%d (+30y)', Years(i30)), sprintf('%d (+45y)', Years(1) + 45), sprintf('%d (+60y)', Years(end))};
set(axA, 'XTick', xt_yrs, 'XTickLabel', xt_lbl);

ylabel(axA, sprintf('Real Export Multiplier X_t / X_0 (Yr0 = %.1fB %s)', T46A.Exports_Yr0_BCurr(1), ccy), ...
    'Interpreter', 'none', 'FontSize', 7.8, 'FontWeight', 'bold');
title(axA, 'A. The 15- & 30-Year Export-Doubling Race: S1 Alone Plateaus; S1 + S2 Breaks 2.0x', ...
    'Interpreter', 'none', 'FontSize', 9.3, 'FontWeight', 'bold', 'Color', c_navy);

lgA = legend(axA, [h_p3; h_p2; h_p0; h_p1; h_tgt], { ...
    'P3: S1 + Bio/AgTech S2 Hero', ...
    'P2: S1 Electrification (L^0.68 Cap)', ...
    'P0: SS0 Status-Quo Drift', ...
    'P1: Rollback Mirage (CBAM+Pine)', ...
    '2.0x Export-Doubling Target'}, 'Location', 'northwest');
style_plain_legend(lgA, 6.3);

%% =========================================================================
%  PANEL B (TOP-RIGHT): FARM-GATE & PROVINCIAL COST/MARGIN WATERFALL (YR +30)
%% =========================================================================
axB = axes('Parent', fig, 'Position', [0.530, 0.622, 0.435, 0.286]);
hold(axB, 'on'); box(axB, 'on'); grid(axB, 'on');
set(axB, 'FontSize', 7.5, 'GridAlpha', 0.22);

% Exact Yr+30 Primary & Provincial Balance-Sheet Waterfall (P3 Hero vs. P1 Rollback, BCurr/yr):
eq_p1    = L.Eq_Hero{2};
eq_p3    = L.Eq_Hero{4};
s1_x_sh  = eq_p3.SecSpec.SOE.S1_Export_Share;
x1_0_p1  = s1_x_sh * eq_p1.Y_Sector_SNA_Tx6(i30, 1);
x1_0_p3  = s1_x_sh * eq_p3.Y_Sector_SNA_Tx6(i30, 1);

w1_s1_green_ex = x1_0_p3 - x1_0_p1;
w2_s1_rer_off  = (L.Exports_S1_TxS(i30, 4) - L.Exports_S1_TxS(i30, 2)) - w1_s1_green_ex;
w3_cerf_fuel   = L.Fossil_Import_TxS(i30, 2) - L.Fossil_Import_TxS(i30, 4);
w4_ndc_fx      = L.NDC_Outflow_TxS(i30, 2)   - L.NDC_Outflow_TxS(i30, 4);

% Provincial (Rural + Small = cols 1:2 in 4reg) aggregate annual council rates savings (BCurr/yr):
pop_w4      = L.Provincial_Talent.Pop_Weights_4(:)';
hh_y30_M    = L.Rates_Bridge.HH_Count_Millions_t(i30);
div_4_y30   = L.Rates_Bridge.Rates_Dividend_Per_HH_4Reg_Tx4(i30, :);
w5_prov_rts = sum(div_4_y30(1:2) .* (pop_w4(1:2) * hh_y30_M)) / 1000.0;

w_steps = [w1_s1_green_ex; w2_s1_rer_off; w3_cerf_fuel; w4_ndc_fx; w5_prov_rts];
w_tot   = sum(w_steps);

cum_after  = cumsum(w_steps);
cum_before = [0.0; cum_after(1:4)];
y_lo_wf    = [min(cum_before, cum_after); 0.0];
y_hi_wf    = [max(cum_before, cum_after); max(0.0, w_tot)];
vals_wf    = [w_steps; w_tot];

wf_cols = [ ...
    c_forest; ... % 1. +S1 Exergy & Green/CBAM
    c_worse;  ... % 2. -Armington S1 RER Offset
    c_ss2;    ... % 3. +CERF Diesel/Heat FX Saved
    c_civic;  ... % 4. +Taiao Domestic NDC FX Saved
    c_s1iso;  ... % 5. +Rural & Small Rates Saved
    c_navy];      % 6. = Net Primary & Provincial Gain (ex-S2)

xB   = (1:6)';
bw_B = 0.52;
for k = 1:6
    draw_vbar_band_patches(axB, xB(k), y_lo_wf(k), y_hi_wf(k), bw_B, wf_cols(k, :), 0.72 * wf_cols(k, :));
    if k < 5
        plot(axB, [xB(k) + 0.5*bw_B, xB(k+1) - 0.5*bw_B], [cum_after(k), cum_after(k)], ...
            ':', 'Color', [0.35, 0.40, 0.48], 'LineWidth', 1.1);
    elseif k == 5
        plot(axB, [xB(5) + 0.5*bw_B, xB(6) - 0.5*bw_B], [cum_after(5), cum_after(5)], ...
            '--', 'Color', c_navy, 'LineWidth', 1.2);
    end
end
plot(axB, [0.4, 6.6], [0, 0], '-', 'Color', c_navy, 'LineWidth', 1.0);

% Top-left boxB spans roughly Bars 1..3.5; enforce generous clearance above Bars 1..4:
bar14_top_B = max([0.0; y_hi_wf(1:4)]);
y_hi_B      = max([max(y_hi_wf) * 1.28, bar14_top_B / 0.58, 10.0]);
y_lo_B      = min([0.0; min(y_lo_wf) * 1.32; -0.06 * y_hi_B]);
xlim(axB, [0.40, 6.60]);
ylim(axB, [y_lo_B, y_hi_B]);

cat_B = {'+S1 Green/Ex', '-S1 RER Drag', '+CERF Fuel FX', '+Taiao NDC FX', '+Prov. Rates', '=Net Primary'};
set(axB, 'XTick', xB, 'XTickLabel', cat_B);

span_B = y_hi_B - y_lo_B;
for k = 1:6
    if vals_wf(k) >= 0
        yt_k = y_hi_wf(k) + 0.018 * span_B;
        va_k = 'bottom';
    else
        yt_k = y_lo_wf(k) - 0.018 * span_B;
        va_k = 'top';
    end
    text(axB, xB(k), yt_k, sprintf('%+.1fB', vals_wf(k)), ...
        'Interpreter', 'none', 'FontSize', 7.2, 'FontWeight', 'bold', 'Color', wf_cols(k, :), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', va_k);
end

% Household-level Rural/Provincial P&L & L06/L12 callout box docked in open top-left pocket:
if is_5reg
    rts_line = sprintf('  * Rates Cut Yr30: Rur-N %+.0f | Rur-S %+.0f | Sml %+.0f/HH', ...
        T46B.Rates_Dividend_Yr30_CurrPerHH(1), T46B.Rates_Dividend_Yr30_CurrPerHH(2), T46B.Rates_Dividend_Yr30_CurrPerHH(4));
    idx_rur_row = 3;
else
    rts_line = sprintf('  * Rates Cut Yr30: Rural %+.0f | Small %+.0f %s/HH', ...
        T46B.Rates_Dividend_Yr30_CurrPerHH(1), T46B.Rates_Dividend_Yr30_CurrPerHH(2), ccy);
    idx_rur_row = 1;
end
r_cut_bps = 100.0 * (T46A.Sovereign_Yield_Yr30_Pct(2) - T46A.Sovereign_Yield_Yr30_Pct(4));
l06_drg   = T46B.Thirlwall_L06_S1_RER_Drag_CE_pp(idx_rur_row);
l06_fos   = T46B.Thirlwall_L06_Fossil_Relief_CE_pp(idx_rur_row);
l12_tot   = T46B.Thirlwall_L12_ToT_CE_pp(idx_rur_row);

boxB_lines = { ...
    'Farm-Gate & Rural Household Incidence (Table 46B):'; ...
    rts_line; ...
    sprintf('  * Sovereign/Bank Yield Yr30: %.2f%% -> %.2f%% (-%.0f bps)', ...
        T46A.Sovereign_Yield_Yr30_Pct(2), T46A.Sovereign_Yield_Yr30_Pct(4), r_cut_bps); ...
    sprintf('  * Rural L06: S1 RER %+.2f pp vs Fuel Relief %+.2f pp', l06_drg, l06_fos); ...
    sprintf('  * Plus L12 Import ToT %+.2f pp => Net Ext %+.2f pp CE', l12_tot, l06_drg + l06_fos + l12_tot)};
text(axB, 0.48, y_hi_B - 0.025 * span_B, boxB_lines, ...
    'Interpreter', 'none', 'FontSize', 6.5, 'Color', c_navy, ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', ...
    'BackgroundColor', [0.96, 0.97, 0.99], 'EdgeColor', [0.72, 0.78, 0.86], 'Margin', 3.0);

ylabel(axB, sprintf('Yr+30 Primary & Provincial Balance-Sheet Wedge (%s B/yr)', ccy), ...
    'Interpreter', 'none', 'FontSize', 7.9, 'FontWeight', 'bold');
title(axB, 'B. Farm-Gate & Provincial Town Cost Waterfall (P3 Hero vs. P1 Rollback, ex-S2)', ...
    'Interpreter', 'none', 'FontSize', 9.3, 'FontWeight', 'bold', 'Color', c_navy);

%% =========================================================================
%  PANEL C (MID-LEFT): CATCHMENT & TRUNK RESILIENCE (RURAL-N, RURAL-S, SMALL)
%% =========================================================================
axC = axes('Parent', fig, 'Position', [0.055, 0.255, 0.415, 0.288]);
hold(axC, 'on'); box(axC, 'on'); grid(axC, 'on');
set(axC, 'FontSize', 7.7, 'GridAlpha', 0.22);

Res = L.Resilience_Bridge;
if is_5reg
    % Hyphenated 'Rur-N' / 'Rur-S' labels avoid TeX subscript mangling on XTickLabels:
    C_mat = 100.0 * [ ...
        Res.Slack_Reg_6x5xR(3, 1, 1), Res.Slack_Reg_6x5xR(1, 1, 1), Res.Slack_Reg_6x5xR(6, 1, 1); ...
        Res.Slack_Reg_6x5xR(3, 1, 2), Res.Slack_Reg_6x5xR(1, 1, 2), Res.Slack_Reg_6x5xR(6, 1, 2); ...
        Res.Slack_Reg_6x5xR(2, 2, 1), Res.Slack_Reg_6x5xR(1, 2, 1), Res.Slack_Reg_6x5xR(6, 2, 1); ...
        Res.Slack_Reg_6x5xR(2, 2, 2), Res.Slack_Reg_6x5xR(1, 2, 2), Res.Slack_Reg_6x5xR(6, 2, 2); ...
        Res.Slack_Reg_6x5xR(2, 2, 3), Res.Slack_Reg_6x5xR(1, 2, 3), Res.Slack_Reg_6x5xR(6, 2, 3); ...
        1.0 - T46A.S4B_BreakFix_Share_Yr30_Pct(2)/100.0, ...
        1.0 - T46A.S4B_BreakFix_Share_Yr30_Pct(1)/100.0, ...
        1.0 - T46A.S4B_BreakFix_Share_Yr30_Pct(4)/100.0];
    cat_C = {'Rur-N Trunk', 'Rur-S Trunk', 'Rur-N Basin', 'Rur-S Basin', 'Small Basin', 'S4B Prev.%'};
else
    C_mat = 100.0 * [ ...
        Res.Slack_Reg_6x5xR(3, 1, 1), Res.Slack_Reg_6x5xR(1, 1, 1), Res.Slack_Reg_6x5xR(6, 1, 1); ...
        Res.Slack_Reg_6x5xR(3, 1, 2), Res.Slack_Reg_6x5xR(1, 1, 2), Res.Slack_Reg_6x5xR(6, 1, 2); ...
        Res.Slack_Reg_6x5xR(2, 2, 1), Res.Slack_Reg_6x5xR(1, 2, 1), Res.Slack_Reg_6x5xR(6, 2, 1); ...
        Res.Slack_Reg_6x5xR(2, 2, 2), Res.Slack_Reg_6x5xR(1, 2, 2), Res.Slack_Reg_6x5xR(6, 2, 2); ...
        Res.NDC_Dom_Closure_Share_6(2), Res.NDC_Dom_Closure_Share_6(1), Res.NDC_Dom_Closure_Share_6(6); ...
        1.0 - T46A.S4B_BreakFix_Share_Yr30_Pct(2)/100.0, ...
        1.0 - T46A.S4B_BreakFix_Share_Yr30_Pct(1)/100.0, ...
        1.0 - T46A.S4B_BreakFix_Share_Yr30_Pct(4)/100.0];
    cat_C = {'Rural Trunk', 'Small Trunk', 'Rural Basin', 'Small Basin', 'NDC Dom.%', 'S4B Prev.%'};
end

xC     = (1:6)';
offs_C = [-0.23, 0.00, 0.23];
bw_C   = 0.20;
cols_C = {c_worse; c_ss0; c_civic};
h_barC = zeros(3, 1);
for r = 1:3
    h_barC(r) = draw_vbar_patches(axC, xC + offs_C(r), C_mat(:, r), bw_C, cols_C{r}, 0.72 * cols_C{r});
end

ymax_C = max(146.0, max(C_mat(:)) / 0.58);
xlim(axC, [0.40, 6.60]);
ylim(axC, [0, ymax_C]);
set(axC, 'XTick', xC, 'XTickLabel', cat_C);

ead_cut_pct = 100.0 * (1.0 - Res.EAD_GDP_Total_Pct_6(6) / max(1e-12, Res.EAD_GDP_Total_Pct_6(2)));
boxC_lines = { ...
    'Taiao Catchment vs. Pine Monoculture & Break-Fix:'; ...
    sprintf('  * Shock Loss (EAD): %.2f%% (R2) -> %.2f%% GDP/yr (-%.0f%%)', ...
        Res.EAD_GDP_Total_Pct_6(2), Res.EAD_GDP_Total_Pct_6(6), ead_cut_pct); ...
    sprintf('  * Offshore NDC PV2%%: %.1fB (R2) -> %.1fB %s (R6)', ...
        Res.NDC_Offshore_PV2_BCurr_6(2), Res.NDC_Offshore_PV2_BCurr_6(6), ccy); ...
    sprintf('  * Domestic NDC Closure: %.0f%% (R2) -> %.0f%% (R6)', ...
        100.0 * Res.NDC_Dom_Closure_Share_6(2), 100.0 * Res.NDC_Dom_Closure_Share_6(6))};
text(axC, 0.46, 0.975 * ymax_C, boxC_lines, ...
    'Interpreter', 'none', 'FontSize', 6.4, 'Color', c_navy, ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', ...
    'BackgroundColor', [0.96, 0.98, 0.97], 'EdgeColor', [0.68, 0.80, 0.74], 'Margin', 3.0);

lgC = legend(axC, h_barC, { ...
    'Rollback (R2 Pine / R3 Decay)', ...
    'SS0 Drift (R1 Baseline)', ...
    'P3 Hero (R6 Taiao + Prev. S4B)'}, 'Location', 'northeast');
style_plain_legend(lgC, 6.4);

ylabel(axC, 'Basin / Trunk Integrity & Preventive Share (%)', ...
    'Interpreter', 'none', 'FontSize', 7.9, 'FontWeight', 'bold');
title(axC, 'C. Catchment & Rural Trunk Resilience: Exotic Pine/Break-Fix vs. Taiao Buffers', ...
    'Interpreter', 'none', 'FontSize', 9.3, 'FontWeight', 'bold', 'Color', c_navy);

%% =========================================================================
%  PANEL D (MID-RIGHT): WHERE PROVINCIAL YOUTH GO (TALENT & REGIONAL z_h JOBS)
%% =========================================================================
axD = axes('Parent', fig, 'Position', [0.530, 0.255, 0.435, 0.288]);
hold(axD, 'on'); box(axD, 'on'); grid(axD, 'on');
set(axD, 'FontSize', 7.8, 'GridAlpha', 0.22);

PT = L.Provincial_Talent;
pw = PT.Pop_Weights_4(:)';
sh_prov = pw(1:2) / sum(pw(1:2));

% 5 groups: [Rural (N+S), Small Hubs, Prov. (R+S), Large Cities, Metro Core]
base_j4 = PT.Retained_Jobs_SS0_4_kFTE(:)';
new_j4  = PT.Net_New_Jobs_Hero_4_kFTE(:)';
trd_j4  = PT.Trades_Jobs_Hero_4_kFTE(:)';
ana_j4  = PT.Analytical_Jobs_Hero_4_kFTE(:)';
em_bd4  = PT.Youth_Emig_BrainDrain_4_Pct(:)';
em_p3_4 = PT.Youth_Emig_Hero_4_Pct(:)';

base_j5 = [base_j4(1), base_j4(2), sum(base_j4(1:2)), base_j4(3), base_j4(4)];
new_j5  = [new_j4(1),  new_j4(2),  sum(new_j4(1:2)),  new_j4(3),  new_j4(4)];
trd_j5  = [trd_j4(1),  trd_j4(2),  sum(trd_j4(1:2)),  trd_j4(3),  trd_j4(4)];
ana_j5  = [ana_j4(1),  ana_j4(2),  sum(ana_j4(1:2)),  ana_j4(3),  ana_j4(4)];
em_bd5  = [em_bd4(1),  em_bd4(2),  sum(sh_prov .* em_bd4(1:2)),  em_bd4(3),  em_bd4(4)];
em_p3_5 = [em_p3_4(1), em_p3_4(2), sum(sh_prov .* em_p3_4(1:2)), em_p3_4(3), em_p3_4(4)];

net_pct5 = 100.0 * (new_j5 ./ max(1e-12, base_j5));
w_trd5   = trd_j5 ./ max(1e-12, trd_j5 + ana_j5);
up_trd5  = net_pct5 .* w_trd5;
up_ana5  = net_pct5 - up_trd5;

xD = (1:5)';
h_trd = draw_vbar_band_patches(axD, xD - 0.16, zeros(1, 5), up_trd5,  0.25, c_s1iso, 0.72 * c_s1iso);
h_ana = draw_vbar_band_patches(axD, xD - 0.16, up_trd5,     net_pct5, 0.25, c_civic, 0.72 * c_civic);

h_ebd = draw_vbar_patches(axD, xD + 0.06, -em_bd5,  0.13, c_worse, 0.72 * c_worse);
h_ep3 = draw_vbar_patches(axD, xD + 0.21, -em_p3_5, 0.13, c_ss2,   0.72 * c_ss2);
plot(axD, [0.4, 5.6], [0, 0], '-', 'Color', c_navy, 'LineWidth', 1.1);

% Exact coupled dual-sign linear bounds so lgD_top (northwest) and lgD_bot (southwest)
% clear both Bars 1..2 AND their 2-line annotations across the full (y_hi_D - y_lo_D) span:
u_req_12 = max([max(net_pct5(1:3)), 0.76 * max(net_pct5), 6.0]);
d_req_12 = max([max(em_bd5(1:3)),   0.76 * max(em_bd5),   6.0]);
f_top_D  = 0.35;
f_bot_D  = 0.33;
span_req = (u_req_12 + d_req_12) / (1.0 - f_top_D - f_bot_D);
y_hi_D   = max(max(net_pct5) * 1.35, u_req_12 + f_top_D * span_req);
y_lo_D   = min(-max(em_bd5)  * 1.35, -(d_req_12 + f_bot_D * span_req));
xlim(axD, [0.40, 5.60]);
ylim(axD, [y_lo_D, y_hi_D]);

cat_D = {'Rural (N+S)', 'Small Hubs', 'Prov. (R+S)', 'Large Cities', 'Metro Core'};
set(axD, 'XTick', xD, 'XTickLabel', cat_D);

span_D = y_hi_D - y_lo_D;
for k = 1:5
    up_lbl = {sprintf('%+.1f%%', net_pct5(k)); sprintf('(%+.0fk)', new_j5(k))};
    text(axD, xD(k) - 0.16, net_pct5(k) + 0.015 * span_D, up_lbl, ...
        'Interpreter', 'none', 'FontSize', 6.6, 'FontWeight', 'bold', 'Color', c_navy, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
    dn_lbl = {sprintf('-%.1f%% ->', em_bd5(k)); sprintf('-%.1f%%', em_p3_5(k))};
    text(axD, xD(k) + 0.135, -em_bd5(k) - 0.015 * span_D, dn_lbl, ...
        'Interpreter', 'none', 'FontSize', 6.4, 'FontWeight', 'bold', 'Color', c_worse, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top');
end

ylabel(axD, 'Net New Jobs (+% Base) vs. Youth Emigration (-%)', ...
    'Interpreter', 'none', 'FontSize', 7.9, 'FontWeight', 'bold');
title(axD, 'D. Where Provincial Youth Go: Brain Drain vs. Waves 1-3 Regional z_h Careers', ...
    'Interpreter', 'none', 'FontSize', 9.3, 'FontWeight', 'bold', 'Color', c_navy);

lgD_top = legend(axD, [h_ana; h_trd], { ...
    'P3 New AgTech/Bio/Analytical (h6-h7)', ...
    'P3 New Vocational Trades (h3-h5)'}, 'Location', 'northwest');
style_plain_legend(lgD_top, 6.4);

axD_leg = axes('Parent', fig, 'Position', get(axD, 'Position'), 'Visible', 'off');
hold(axD_leg, 'on'); xlim(axD_leg, [0, 1]); ylim(axD_leg, [0, 1]);
hD_vir1 = patch(axD_leg, [NaN, NaN, NaN], [NaN, NaN, NaN], c_worse, 'EdgeColor', 0.72 * c_worse, 'LineWidth', 0.6);
hD_vir2 = patch(axD_leg, [NaN, NaN, NaN], [NaN, NaN, NaN], c_ss2,   'EdgeColor', 0.72 * c_ss2,   'LineWidth', 0.6);
lgD_bot = legend(axD_leg, [hD_vir1; hD_vir2], { ...
    'Youth Brain Drain (Unmatched/Rollback)', ...
    'P3 Retained Youth Outflow (Waves 1-3)'}, 'Location', 'southwest');
set(lgD_bot, 'Visible', 'on');
style_plain_legend(lgD_bot, 6.4);

%% =========================================================================
%  BOTTOM STRIP: PRIMARY INDUSTRIES COALITION ROSTER (5 CONSTITUENCIES)
%% =========================================================================
axT = axes('Parent', fig, 'Position', [0.030, 0.020, 0.940, 0.175], 'Visible', 'off');
xlim(axT, [0, 1]); ylim(axT, [0, 1]);
hold(axT, 'on');

col_x = [0.000, 0.210, 0.325, 0.445, 0.570, 0.685, 0.790, 1.000];
hdrs  = { ...
    'PRIMARY COALITION CONSTITUENCY', ...
    'TERMS OF TRADE', ...
    'EXERGY & FUEL', ...
    'RATES & CAPITAL', ...
    'BASIN & TRUNK', ...
    'EXPORT SCALE', ...
    'HERO COMPACT P&L & RESILIENCE TAKEAWAY'};

nRows = 5;
y_top = 0.98;
row_h = 0.96 / (nRows + 1);

patch(axT, [0, 1, 1, 0], [y_top - row_h, y_top - row_h, y_top, y_top], c_navy, 'EdgeColor', 'none');
for c = 1:numel(hdrs)
    text(axT, col_x(c) + 0.006, y_top - 0.5 * row_h, hdrs{c}, ...
        'Interpreter', 'none', 'FontSize', 7.2, 'FontWeight', 'bold', ...
        'Color', [1, 1, 1], 'VerticalAlignment', 'middle');
end

if is_5reg
    rur_row = 3; sml_row = 4;
else
    rur_row = 1; sml_row = 2;
end
rur_rts_div  = T46B.Rates_Dividend_Yr30_CurrPerHH(rur_row);
sml_rts_div  = T46B.Rates_Dividend_Yr30_CurrPerHH(sml_row);
rur_pv2_k    = T46B.Rates_PV2_60Yr_Dividend_CurrPerHH(rur_row) / 1000.0;
rev_sh_end   = 100.0 * eq_p3.Crown_Local_RevShare_t(i30);
tvuln_0      = Res.Treaty_Vuln_Idx_6(1);
tvuln_6      = Res.Treaty_Vuln_Idx_6(6);
prov_new_k   = new_j5(3);
prov_em_save = em_bd5(3) - em_p3_5(3);

rows_cell = { ...
    '1. Pastoral & Arable Farmers', ...
        sprintf('%+.1f pp Pi_Rur', T46B.Pi_Trade_Gain_P3_vs_P1_pp(rur_row)), ...
        sprintf('%.2fx -> %.2fx Ex', T46B.Exergy_Gain_P1_Yr30_Mult(rur_row), T46B.Exergy_Gain_P3_Yr30_Mult(rur_row)), ...
        sprintf('-%.0f bps r_dom', r_cut_bps), ...
        sprintf('M_olig %.2f->%.2f', T46B.Grid_Markup_P1_Yr30(rur_row), T46B.Grid_Markup_P3_Yr30(rur_row)), ...
        sprintf('S1 %.2fx Yr30', T46A.S1_Export_Mult_Yr30_x(4)), ...
        sprintf('CERF saves %+.1fB/yr fuel FX; working-farm LVT shield', w3_cerf_fuel); ...
    '2. Whenua Maori & Custodial Trusts', ...
        sprintf('Vuln %.2f->%.2f', tvuln_0, tvuln_6), ...
        sprintf('%+.1fB NDC Saved', w4_ndc_fx), ...
        sprintf('PV2 %+.0fk/HH', rur_pv2_k), ...
        sprintf('S2 %.2f -> %.2f', T46B.Resil_S2_Basin_R2_Pine(rur_row), T46B.Resil_S2_Basin_R6_Hero(rur_row)), ...
        sprintf('EAD -%.0f%%', ead_cut_pct), ...
        'Taiao native buffers replace pine cliff & cut H1/H2 loss'; ...
    '3. Hort, Viticulture & Forestry', ...
        sprintf('Sml %+.1f pp Pi', T46B.Pi_Trade_Gain_P3_vs_P1_pp(sml_row)), ...
        sprintf('NDC %.0f%% Dom', 100.0 * Res.NDC_Dom_Closure_Share_6(6)), ...
        sprintf('NetExt %+.2f pp', l06_drg + l06_fos + l12_tot), ...
        sprintf('S1 %.2f -> %.2f', T46B.Resil_S1_Trunk_R3_Decay(rur_row), T46B.Resil_S1_Trunk_R6_Hero(rur_row)), ...
        sprintf('%+.1fB dX_S1', T46A.dX_S1_Yr30_BCurr(4)), ...
        'Zero-CBAM clean premium + fuel/import ToT beat RER drag'; ...
    '4. Provincial Mayors & Councils', ...
        sprintf('RevSh %.0f%% Yr30', rev_sh_end), ...
        sprintf('BF %.0f%% -> %.0f%%', T46A.S4B_BreakFix_Share_Yr30_Pct(2), T46A.S4B_BreakFix_Share_Yr30_Pct(4)), ...
        sprintf('Rur %+.0f/HH/yr', rur_rts_div), ...
        sprintf('Sml %+.0f/HH/yr', sml_rts_div), ...
        sprintf('%+.1fB/yr Prov', w5_prov_rts), ...
        'Crown-Local share & preventive S4B end rural rates spiral'; ...
    '5. * AgTech & Bio-S2 Exporters', ...
        sprintf('g_B %+.2f%%/yr', T46A.Thirlwall_gB_Yr30_PctYr(4)), ...
        sprintf('S2 %.2fx Yr30', T46A.S2_Export_Mult_Yr30_x(4)), ...
        sprintf('%+.0fk Prov Jobs', prov_new_k), ...
        sprintf('-%4.1f pp Drain', prov_em_save), ...
        sprintf('%.2fx Tot Yr30', T46A.Export_Mult_Yr30_x(4)), ...
        sprintf('S1+S2 hits %.2fx Yr15 -> %.2fx Yr30 (%+.1fB/yr dX)', ...
            T46A.Export_Mult_Yr15_x(4), T46A.Export_Mult_Yr30_x(4), T46A.dX_Total_Yr30_BCurr(4))};

row_tcols = {c_forest; c_civic; c_ss2; [0.25, 0.29, 0.34]; [0.58, 0.32, 0.02]};
for r = 1:nRows
    yb = y_top - (r + 1) * row_h;
    yt = y_top - r * row_h;
    if mod(r, 2) == 1
        bg = [0.965, 0.975, 0.988];
    else
        bg = [1.000, 1.000, 1.000];
    end
    if r == 5
        bg = [0.995, 0.975, 0.925];
    end
    patch(axT, [0, 1, 1, 0], [yb, yb, yt, yt], bg, 'EdgeColor', [0.84, 0.87, 0.91]);
    fw = 'normal';
    if r == 1 || r >= 4
        fw = 'bold';
    end
    for c = 1:7
        tc = [0.14, 0.18, 0.24];
        if c == 1 || r == 5
            tc = row_tcols{r};
        end
        text(axT, col_x(c) + 0.006, 0.5 * (yb + yt), rows_cell{r, c}, ...
            'Interpreter', 'none', 'FontSize', 7.0, 'FontWeight', fw, ...
            'Color', tc, 'VerticalAlignment', 'middle');
    end
end

IGW_UI_Style('export_png', fig, png_path, dpi_export);
if close_fig && ishandle(fig)
    close(fig);
end

Out = struct('PNG_Path', png_path, 'Ledger', L);
end

%% =========================================================================
%  VECTORIZED GRAPHICS & PLAIN-TEXT LEGEND HELPERS (OCTAVE & MATLAB)
%% =========================================================================
function style_plain_legend(lg, fsz)
set(lg, 'FontSize', fsz, 'Box', 'on', 'Interpreter', 'none');
txt_ch = findall(lg, 'Type', 'text');
if ~isempty(txt_ch)
    set(txt_ch, 'Interpreter', 'none', 'FontSize', fsz);
end
IGW_UI_Style('legend_alpha', lg, 0.92);
end

function h = draw_vbar_patches(ax, x_c, vals, bar_w, face_col, edge_col)
x_c  = x_c(:)';
vals = vals(:)';
n    = numel(vals);
X    = [x_c - 0.5*bar_w; x_c + 0.5*bar_w; x_c + 0.5*bar_w; x_c - 0.5*bar_w];
Y    = [zeros(1, n); zeros(1, n); vals; vals];
h    = patch(ax, X, Y, face_col, 'EdgeColor', edge_col, 'LineWidth', 0.6);
end

function h = draw_vbar_band_patches(ax, x_c, y_lo, y_hi, bar_w, face_col, edge_col)
x_c  = x_c(:)';
y_lo = y_lo(:)';
y_hi = y_hi(:)';
X    = [x_c - 0.5*bar_w; x_c + 0.5*bar_w; x_c + 0.5*bar_w; x_c - 0.5*bar_w];
Y    = [y_lo; y_lo; y_hi; y_hi];
h    = patch(ax, X, Y, face_col, 'EdgeColor', edge_col, 'LineWidth', 0.6);
end

function v = get_num_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = double(S.(fn)(1));
else
    v = defv;
end
end

function v = get_bool_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = logical(S.(fn)(1));
else
    v = logical(defv);
end
end

function s = get_str_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = defv;
end
end
