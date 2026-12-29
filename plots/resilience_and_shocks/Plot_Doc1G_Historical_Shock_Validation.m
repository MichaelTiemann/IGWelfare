function Out = Plot_Doc1G_Historical_Shock_Validation(Params, Opts)
%% PLOT_DOC1G_HISTORICAL_SHOCK_VALIDATION (DOCUMENT 1G §6.4 & DOCUMENT 2R §5.4)
% File: plots/resilience_and_shocks/Plot_Doc1G_Historical_Shock_Validation.m
% Cross-platform (MATLAB HG2 & GNU Octave) 4-panel A3_landscape sans-serif dashboard
% driven strictly by Compute_Historical_Shock_Validation_Ledger (Table 43):
%   Panel A (NW): 5-Slack Double Stack (Kept vs. Lost), Inter-Shock Rebuild & Net Debt (RHS)
%   Panel B (SW): Crown Fiscal Backtest — Tier-1+2 Direct + Tier-3 Cascade vs. Actual NZ
%   Panel C (SE): Human-Capital Landing — Stacked Physical + Urban AHC Squeeze vs. GUiNZ
%   Panel D (NE): Counterfactual SS0 vs. SS2 Replay, Avoided Debt Ratchet & S4 Hormuz Shield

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

if isfield(Opts, 'Ledger43') && isstruct(Opts.Ledger43) && isfield(Opts.Ledger43, 'Table43')
    L43 = Opts.Ledger43;
else
    L43 = Compute_Historical_Shock_Validation_Ledger(Params, ...
        struct('Enable_Resilience', true, 'Enable_Tier3_Cascades', enable_tier3, ...
               'Write_CSV', write_csv, 'OutputDir', OutputDir));
end

T43 = L43.Table43;
BS  = L43.Balance_Sheet;
BT  = L43.Backtest;
CF  = L43.Counterfactual_SS2;
nE  = size(T43, 1);
xE  = (1:nE)';

evt_ticks = {'GFC 08'; 'ChCh 11'; 'Kaik 16'; 'COVID 20'; 'Gabr 23'; 'Hormuz 26'};

%% Render 4-Panel A3 Landscape Sans-Serif Publication Figure
vis_m = IGW_UI_Style('headless_vis');
fig   = IGW_UI_Style('figure_iso', 'A3_landscape', 'Visible', vis_m);

c_teal  = [0.05, 0.43, 0.35]; % SS2 Compact / Full Tier-3 Model / Rebuilt
c_emrld = [0.14, 0.63, 0.50]; % S2 Biophysical / SS2 Secondary
c_navy  = [0.14, 0.34, 0.62]; % Pre-Shock Endowment / Zero-Tier-3 Floor
c_amber = [0.86, 0.53, 0.08]; % Empirical Fiscal / Unreplaced Slack Gap
c_red   = [0.78, 0.19, 0.18]; % Drawdown / SS0 Debt Ratchet / S4 Autonomy Drop
c_purp  = [0.47, 0.26, 0.62]; % Reinsurance & Cell D External Cushion
c_slate = [0.55, 0.60, 0.66];

pos_NW = [0.065, 0.560, 0.392, 0.370];
pos_NE = [0.565, 0.560, 0.395, 0.370];
pos_SW = [0.068, 0.082, 0.405, 0.375];
pos_SE = [0.565, 0.082, 0.395, 0.375];

%% ========================================================================
%  PANEL A (NW): Double-Stacked 5-Slack Waterfall + Net Core Crown Debt (RHS)
%% ========================================================================
ax1 = axes('Parent', fig, 'Position', pos_NW);
vfi_active_ax(ax1);
hold(ax1, 'on');
set(ax1, 'FontName', 'Helvetica', 'FontSize', 9.0, 'Box', 'off');

S_pre_6x5    = BS.S_Pre_6x5;
S_drw_6x5    = BS.S_Drawdown_6x5;
S_trough_6x5 = S_pre_6x5 - S_drw_6x5;
s_pre_sum    = sum(S_pre_6x5, 2);
s_trough_sum = sum(S_trough_6x5, 2);
s_post_sum   = sum(BS.S_Post_6x5, 2);
reb_pct_6    = 100.0 * BS.Rebuild_Ratio_6(:);

% 5 distinct channel colors [S1_Trunk, S2_Basin, S3_Civic, S4_Exergy, S5_BalanceSheet]
c_s1  = c_navy;                % S1 Hard Trunk
c_s2  = [0.34, 0.62, 0.28];    % S2 Biophysical Basin (moss green)
c_s3  = c_purp;                % S3 Soft Civic Surge
c_s4  = c_amber;               % S4 Exergy Autonomy
c_s5  = [0.09, 0.54, 0.62];    % S5 Balance Sheet (steel-cyan)
c_reb = [0.06, 0.55, 0.24];    % Bright forest green for rebuild connectors
C_5x3 = [c_s1; c_s2; c_s3; c_s4; c_s5];

bw_a = 0.46;
hw_a = 0.5 * bw_a;

% 1. Bottom stack: surviving capacity at trough (solid S1..S5)
cum_keep_6x6 = [zeros(nE, 1), cumsum(S_trough_6x5, 2)];
for k = 1:5
    draw_stacked_bars_vec(ax1, xE, cum_keep_6x6(:, k), cum_keep_6x6(:, k + 1), bw_a, C_5x3(k, :), 0.90);
end

% 2. Top stack: capacity lost in shock (pale tinted S1..S5 directly above trough)
cum_lost_6x6 = s_trough_sum + [zeros(nE, 1), cumsum(S_drw_6x5, 2)];
for k = 1:5
    c_pale_k = 0.40 * C_5x3(k, :) + 0.60 * [1.0, 1.0, 1.0];
    draw_stacked_bars_vec(ax1, xE, cum_lost_6x6(:, k), cum_lost_6x6(:, k + 1), bw_a, c_pale_k, 0.92);
end

% Crisp red outline around the lost block [S_trough, S_pre] + bold trough divider line
X_box_4xN = [xE' - hw_a; xE' + hw_a; xE' + hw_a; xE' - hw_a];
Y_box_4xN = [s_trough_sum'; s_trough_sum'; s_pre_sum'; s_pre_sum'];
patch(ax1, 'XData', X_box_4xN, 'YData', Y_box_4xN, 'FaceColor', 'none', 'EdgeColor', c_red, 'LineWidth', 1.35);
plot(ax1, [xE' - hw_a; xE' + hw_a], [s_trough_sum'; s_trough_sum'], '-', ...
    'Color', [0.12, 0.16, 0.22], 'LineWidth', 1.5);

% 3. Green rebuild connectors from right-side trough base (e) to top-left of next bar (e+1)
X_reb_2xK = [xE(1:(end - 1))' + hw_a; xE(2:end)' - hw_a];
Y_reb_2xK = [s_trough_sum(1:(end - 1))'; s_pre_sum(2:end)'];
plot(ax1, X_reb_2xK, Y_reb_2xK, '-', 'Color', c_reb, 'LineWidth', 2.4);
plot(ax1, X_reb_2xK(1, :), Y_reb_2xK(1, :), 'o', 'Color', c_reb, ...
    'MarkerFaceColor', c_reb, 'MarkerSize', 4.4);
plot(ax1, X_reb_2xK(2, :), Y_reb_2xK(2, :), 'o', 'Color', c_reb, ...
    'MarkerFaceColor', [1.0, 1.0, 1.0], 'MarkerSize', 4.8, 'LineWidth', 1.5);

% Short post-Hormuz rebuild stub after final event (1.59 -> 1.71)
x_stub_end = xE(end) + hw_a + 0.26;
plot(ax1, [xE(end) + hw_a, x_stub_end], [s_trough_sum(end), s_post_sum(end)], ...
    '-', 'Color', c_reb, 'LineWidth', 2.4);
plot(ax1, xE(end) + hw_a, s_trough_sum(end), 'o', 'Color', c_reb, ...
    'MarkerFaceColor', c_reb, 'MarkerSize', 4.4);
plot(ax1, x_stub_end, s_post_sum(end), 'o', 'Color', c_reb, ...
    'MarkerFaceColor', [1.0, 1.0, 1.0], 'MarkerSize', 4.8, 'LineWidth', 1.5);

% 3B. Wave SS3 Worst-Region Sub-Cell 5-Stock Trough Floor & Spatial Mirage Markers:
SL_a          = L43.Spatial_Slack_Ledger;
s_reg_sub_6x5 = sum(SL_a.S_SubCell_Trough_6x5x5, 3);
s_worst_6     = min(s_reg_sub_6x5, [], 2);
m_mir_6       = (SL_a.Spatial_Pooling_Mirage_Flag_6(:) > 0);
c_mir         = [0.56, 0.07, 0.39];

plot(ax1, xE, s_worst_6, ':d', 'Color', c_mir, 'LineWidth', 1.85, ...
    'MarkerFaceColor', [1.0, 0.92, 0.97], 'MarkerSize', 5.0);
if any(m_mir_6)
    plot(ax1, xE(m_mir_6), s_worst_6(m_mir_6), 'd', 'Color', c_mir, ...
        'MarkerFaceColor', c_red, 'MarkerSize', 6.0, 'LineWidth', 1.2);
end
% Centered off-white pill badges with charcoal ink (zero chromatic vibration or axis collision):
c_ink  = [0.12, 0.15, 0.20];
c_pill = [0.99, 0.99, 1.00];
text(ax1, xE(2), s_worst_6(2) - 0.17, 'ChCh', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 5.8, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
    'Color', c_ink, 'BackgroundColor', c_pill, 'EdgeColor', c_mir, 'LineWidth', 0.8, 'Margin', 1.4);

mir_x   = [xE(3); xE(5); xE(6)];
mir_y   = [s_worst_6(3) - 0.20; s_worst_6(5) - 0.15; s_worst_6(6) - 0.17];
mir_txt = { ...
    sprintf('Kaik (R-S)\nGRN->RED'); ...
    sprintf('Rural N\nGRN->RED'); ...
    sprintf('Rural N\nAMB->RED')};
text(ax1, mir_x, mir_y, mir_txt, ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 5.6, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
    'Color', c_ink, 'BackgroundColor', c_pill, 'EdgeColor', c_red, 'LineWidth', 0.9, 'Margin', 1.4);

lbl_a = cell(nE, 1);
for e = 1:nE
    lbl_a{e} = sprintf('%.0f%% rebuilt', reb_pct_6(e));
end
text(ax1, xE, s_pre_sum + 0.09, lbl_a, ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.8, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Color', [0.12, 0.18, 0.24]);

set(ax1, 'XTick', xE, 'XTickLabel', evt_ticks);
xlim(ax1, [0.42, nE + 0.62]);
ylim(ax1, [0.0, 4.95]);
xlabel(ax1, 'Empirical & Chokepoint NZ Shock Sequence (2008 -> 2026)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.1, 'FontWeight', 'bold');
ylabel(ax1, '5-Stock Native Slack Sum (Max = 5.00)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.1, 'FontWeight', 'bold');
title(ax1, 'A. 5-Slack Double Stack (Kept vs. Lost), Rebuild & Net Crown Debt', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.0, 'FontWeight', 'bold');
grid(ax1, 'on');

% 4. Cross-engine right-hand Y-axis overlay for Net Core Crown Debt (% GDP)
ax1_r = axes('Parent', fig, 'Position', pos_NW, ...
    'YAxisLocation', 'right', 'XAxisLocation', 'top', ...
    'Color', 'none', 'XTick', [], 'Box', 'off', ...
    'FontName', 'Helvetica', 'FontSize', 9.0, 'YColor', c_red);
vfi_active_ax(ax1_r);
hold(ax1_r, 'on');

x_debt = [xE(1) - hw_a; xE(:)];
y_debt = [T43.Empirical_NetDebt_Start_PctGDP(1); T43.Empirical_NetDebt_End_PctGDP(:)];
plot(ax1_r, x_debt, y_debt, '--o', 'Color', c_red, 'LineWidth', 2.4, ...
    'MarkerFaceColor', c_red, 'MarkerSize', 5.0);
xlim(ax1_r, [0.42, nE + 0.62]);
ylim(ax1_r, [0.0, 68.0]);
ylabel(ax1_r, 'Net Core Crown Debt (% of GDP)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.0, ...
    'FontWeight', 'bold', 'Color', c_red);

% Keep legend on ax1 in top-right open band (above 43.7% debt line & COVID/Gabr/Hormuz bars)
vfi_active_ax(ax1);
Items1 = { ...
    '-',  c_s5,  6.0, 'none', 'S5 Balance Sheet  (Solid = Kept | Red-Boxed Tint = Lost)'; ...
    '-',  c_s4,  6.0, 'none', 'S4 Exergy Autonomy  |  S3 Civic (purple)'; ...
    '-',  c_s2,  6.0, 'none', 'S2 Biophysical Basin  |  S1 Hard Trunk (navy)'; ...
    '-',  c_reb, 2.4, 'o',    'Inter-Shock Rebuild (Trough -> Next S_pre)'; ...
    ':',  c_mir, 1.9, 'd',    'Worst-Region 5-Stock Floor (Red Diamond = Mirage)'; ...
    '--', c_red, 2.4, 'o',    'Net Core Crown Debt (Right Axis: 5.4% -> 43.7%)'};
igw_smart_incanvas_legend(ax1, Items1, struct('PreferLocs', {{'northeast'}}, 'FontSize', 6.0));

%% ========================================================================
%  PANEL B (SW): Crown Fiscal Backtest — Tier-1+2 Direct + Tier-3 Cascade
%% ========================================================================
ax2 = axes('Parent', fig, 'Position', pos_SW);
vfi_active_ax(ax2);
hold(ax2, 'on');
set(ax2, 'FontName', 'Helvetica', 'FontSize', 9.0, 'Box', 'on');

t12_fis = BT.Model_ZeroTier3_Fis_6(:);
tot_fis = BT.Model_FullTier3_Fis_6(:);
emp_fis = BT.Emp_Fiscal_PctGDP_6(:);
emp_ins = BT.Emp_Ins_PctGDP_6(:);

bw3   = 0.30;
x_mod = xE - 0.16;
x_emp = xE + 0.16;

% Left bar (stacked): Tier-1+2 Direct base + Tier-3 Cascade delta cap; Right bar: Actual Crown
draw_stacked_bars_vec(ax2, x_mod, zeros(nE, 1), t12_fis, bw3, c_navy,  0.88);
draw_stacked_bars_vec(ax2, x_mod, t12_fis,      tot_fis, bw3, c_red,   0.88);
draw_stacked_bars_vec(ax2, x_emp, zeros(nE, 1), emp_fis, bw3, c_amber, 0.90);

% Offshore private reinsurance marker (Cell D external capital transfer)
m_ins = (emp_ins > 0.0);
plot(ax2, xE(m_ins), emp_ins(m_ins), 'd', 'Color', c_purp, ...
    'MarkerFaceColor', c_purp, 'MarkerSize', 6.8, 'LineWidth', 1.2);
text(ax2, xE(2) + 0.18, emp_ins(2), sprintf('Offshore reins.\n%.1f%% GDP', emp_ins(2)), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.5, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Color', c_purp);

% Direct callout on COVID-19 late-stage stimulus overshoot (+5.6% actual above model)
covid_over = emp_fis(4) - tot_fis(4);
text(ax2, xE(4), emp_fis(4) + 0.45, sprintf('+%.1f%% stimulus\novershoot', covid_over), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.6, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Color', [0.58, 0.34, 0.02]);

% Compact summary in wide-open right-hand space above Gabr 23 & Hormuz 26:
text(ax2, 4.52, 13.8, ...
    sprintf('5 Ex-COVID Shocks:\nModel MAE = %.2f%% GDP\n(Proves propagator for Panel D)', ...
    BT.Fiscal_MAE_ExCOVID_PctGDP), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.7, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'Color', [0.12, 0.22, 0.20]);

set(ax2, 'XTick', xE, 'XTickLabel', evt_ticks);
xlim(ax2, [0.42, nE + 0.58]);
ylim(ax2, [0.0, 24.5]);
xlabel(ax2, 'Shock Event (Gabrielle = Calibration Anchor; Other 5 = Out-of-Sample)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.1, 'FontWeight', 'bold');
ylabel(ax2, 'Crown Fiscal Outlay & Reinsurance (% of GDP)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.0, 'FontWeight', 'bold');
title(ax2, 'B. Crown Fiscal Backtest: Tier-1+2 Direct + Tier-3 Cascade vs. Actual', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.0, 'FontWeight', 'bold');

Items2 = { ...
    '-',    c_navy,  6.0, 'none', 'Model Tier-1+2 Direct Fiscal Hit (Base)'; ...
    '-',    c_red,   6.0, 'none', 'Model Tier-3 Cascade Fiscal Hit (Stacked Delta)'; ...
    '-',    c_amber, 6.0, 'none', 'Actual NZ Crown Fiscal Outlay'; ...
    'none', c_purp,  1.2, 'd',    'Offshore Reinsurance Inflow (External Cushion)'};
igw_smart_incanvas_legend(ax2, Items2, struct('PreferLocs', {{'northwest'}}, 'FontSize', 6.4));
grid(ax2, 'on');

%% ========================================================================
%  PANEL C (SE): Human-Capital Landing — Stacked Physical + Urban AHC Squeeze
%% ========================================================================
ax3 = axes('Parent', fig, 'Position', pos_SE);
vfi_active_ax(ax3);
hold(ax3, 'on');
set(ax3, 'FontName', 'Helvetica', 'FontSize', 9.0, 'Box', 'on');

GB         = L43.GUiNZ_Cohort_Bridge;
xR         = (1:4)';
reg_ticks  = {'Rural'; 'Small'; 'Large'; 'Auckland'};
mod_phys_4 = GB.Mod_Reg4_PhysOnly_Delta_2024_1x4(:);
mod_tot_4  = GB.Mod_Reg4_Struggle_Delta_2024_1x4(:);
obs_4      = GB.Obs_Reg4_Struggle_Delta_1x4(:);
ahc_4      = mod_tot_4 - mod_phys_4;

bw_c   = 0.30;
x_cmod = xR - 0.16;
x_cobs = xR + 0.16;

% Stacked Model bar: Physical/Service Shock base (navy) + Urban AHC / Land-Cap Squeeze (crimson)
m_pos = (ahc_4 >= 0.0);
if any(m_pos)
    draw_stacked_bars_vec(ax3, x_cmod(m_pos), zeros(sum(m_pos), 1), mod_phys_4(m_pos), bw_c, c_navy, 0.88);
    draw_stacked_bars_vec(ax3, x_cmod(m_pos), mod_phys_4(m_pos),    mod_tot_4(m_pos),  bw_c, c_red,  0.88);
end
if any(~m_pos)
    draw_stacked_bars_vec(ax3, x_cmod(~m_pos), zeros(sum(~m_pos), 1), mod_tot_4(~m_pos), bw_c, c_navy, 0.88);
    xc_n = double(x_cmod(~m_pos)');
    yb_n = double(mod_tot_4(~m_pos)');
    yt_n = double(mod_phys_4(~m_pos)');
    hw_n = 0.5 * bw_c;
    X_n  = [xc_n - hw_n; xc_n + hw_n; xc_n + hw_n; xc_n - hw_n];
    Y_n  = [yb_n; yb_n; yt_n; yt_n];
    patch(ax3, 'XData', X_n, 'YData', Y_n, 'FaceColor', 'none', ...
        'EdgeColor', c_teal, 'LineStyle', '--', 'LineWidth', 1.35);
end

% Right bar: Observed GUiNZ2009 minus Dunedin1972 shift (amber, matching Panel B)
draw_stacked_bars_vec(ax3, x_cobs, zeros(4, 1), obs_4, bw_c, c_amber, 0.90);

lbl_m = cell(4, 1);
lbl_o = cell(4, 1);
for r = 1:4
    lbl_m{r} = sprintf('+%.1f', mod_tot_4(r));
    lbl_o{r} = sprintf('+%.1f', obs_4(r));
end
y_top_m = max(mod_tot_4, mod_phys_4);
text(ax3, x_cmod, y_top_m + 0.35, lbl_m, ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.8, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Color', c_navy);
text(ax3, x_cobs, obs_4 + 0.35, lbl_o, ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.8, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Color', [0.58, 0.34, 0.02]);

text(ax3, 0.52, 22.8, ...
    sprintf('National: +%.2f pp modeled vs. +%.2f pp observed (%.1f%% share)\nSpatial Inversion Fit: r = %.3f  |  2029 Launch: %.1f -> %.1f pp (SS2)', ...
    GB.Gate23_2024_Total_With_AHC_pp, GB.Obs_GUiNZ_Minus_Dun_Struggle_pp, ...
    GB.Shock_Explained_Share_Pct, GB.Spatial_Corr_Struggle_r, ...
    GB.Gate4_2029_Launch_Carry_SS0_pp, GB.Gate4_2029_Launch_Carry_CF_SS2_pp), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.5, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'Color', [0.12, 0.22, 0.20]);

set(ax3, 'XTick', xR, 'XTickLabel', reg_ticks);
xlim(ax3, [0.42, 4.58]);
ylim(ax3, [0.0, 31.5]);
xlabel(ax3, 'Region (Strictly Causal 2008-2023 Shocks; Excludes 2026 Hormuz)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.0, 'FontWeight', 'bold');
ylabel(ax3, 'Youth Capability Struggle Shift (+pp vs. Dunedin 1972)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 8.9, 'FontWeight', 'bold');
title(ax3, 'C. Human-Capital Landing: Physical Shock + Urban AHC Squeeze vs. GUiNZ', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.9, 'FontWeight', 'bold');

Items3 = { ...
    '-',  c_navy,  6.0, 'none', 'Model Net Physical & Service Shock (Solid Base)'; ...
    '-',  c_red,   6.0, 'none', 'Model Urban AHC / Land-Cap Squeeze (Added Delta)'; ...
    '--', c_teal,  1.5, 'none', 'Physical Shock Offset by Rural/Small AHC Cushion'; ...
    '-',  c_amber, 6.0, 'none', 'Observed GUiNZ2009 minus Dunedin1972 Shift'};
igw_smart_incanvas_legend(ax3, Items3, struct('PreferLocs', {{'northwest'}}, 'FontSize', 6.4));
grid(ax3, 'on');

%% ========================================================================
%  PANEL D (NE): Counterfactual SS0 vs. SS2 Replay & S4 Hormuz Shield
%% ========================================================================
tot_load_ss0 = BT.Model_FullTier3_Fis_6(:) + T43.Model_Induced_25Yr_OCL_SS0_PctGDP(:);
tot_load_cf2 = CF.Model_FullTier3_Fis_CF_6(:) + CF.Model_OCL_CF_6(:);
debt_end_ss0 = T43.Empirical_NetDebt_End_PctGDP(:);
debt_end_cf2 = CF.NetDebt_End_CF_SS2_PctGDP_6(:);

render_panel_d(fig, pos_NE, xE, nE, evt_ticks, tot_load_ss0, tot_load_cf2, ...
    debt_end_ss0, debt_end_cf2, CF, c_red, c_teal, c_amber, c_navy, ...
    'D. Counterfactual SS0 vs. SS2 Replay: Avoided Debt & S4 Electrification Shield', 1.0);

fig_path = fullfile(OutputDir, sprintf('Fig_Doc1G_Historical_Shock_Validation_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, fig_path, 300);
close(fig);

%% Companion Standalone Panel D Export for Document 2R §5.4 ("Doing More With Less")
fig_d = IGW_UI_Style('figure_iso', 'A4_landscape', 'Visible', vis_m);
render_panel_d(fig_d, [0.10, 0.14, 0.85, 0.76], xE, nE, evt_ticks, tot_load_ss0, tot_load_cf2, ...
    debt_end_ss0, debt_end_cf2, CF, c_red, c_teal, c_amber, c_navy, ...
    'Doing More With Less: Pre-Emptive SS2 Buffers & Commutator Headroom (2008 -> 2026)', 1.15);
fig_d_path = fullfile(OutputDir, sprintf('Fig_Doc2R_SS2_DoingMoreWithLess_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig_d, fig_d_path, 300);
close(fig_d);

Out = struct();
Out.Profile_ID         = Params.Profile_ID;
Out.Calibration_Anchor = AnchorTag;
Out.FigurePNG          = fig_path;
Out.FigurePanelDPNG    = fig_d_path;
Out.Ledger43           = L43;
end

%% ========================================================================
%  VECTORIZED [4 x N] PATCH & LEGEND RECENTERING HELPERS
%% ========================================================================
function draw_grouped_bars_vec(ax, x_centers, heights, width_bar, rgb_col, alpha_val)
draw_stacked_bars_vec(ax, x_centers, zeros(numel(x_centers), 1), heights, width_bar, rgb_col, alpha_val);
end

function draw_stacked_bars_vec(ax, x_centers, y_bots, y_tops, width_bar, rgb_col, alpha_val)
xc = double(x_centers(:)');
yb = double(y_bots(:)');
yt = double(y_tops(:)');
hw = 0.5 * double(width_bar);
X_4xN = [xc - hw; xc + hw; xc + hw; xc - hw];
Y_4xN = [yb; yb; yt; yt];
patch(ax, X_4xN, Y_4xN, rgb_col, ...
    'FaceAlpha', alpha_val, 'EdgeColor', rgb_col * 0.72, 'LineWidth', 0.8);
end

function recenter_incanvas_legend_y(fig, ax, fig_kids0, ax_kids0, y_target)
leg_roots = setdiff(get(ax, 'Children'), ax_kids0);
if ~isempty(leg_roots)
    all_leg = findobj(leg_roots);
    boxes   = findobj(all_leg, 'Type', 'patch');
    rects   = findobj(all_leg, 'Type', 'rectangle');
    yd_all  = [];
    for k = 1:numel(boxes)
        yd_k   = get(boxes(k), 'YData');
        yd_all = [yd_all; double(yd_k(:))]; %#ok<AGROW>
    end
    for k = 1:numel(rects)
        pr     = double(get(rects(k), 'Position'));
        yd_all = [yd_all; pr(2); pr(2) + pr(4)]; %#ok<AGROW>
    end
    if isempty(yd_all)
        return;
    end
    dy    = double(y_target) - 0.5 * (min(yd_all) + max(yd_all));
    yl    = double(ylim(ax));
    y_spn = max(1e-12, yl(2) - yl(1));
    for k = 1:numel(all_leg)
        hk = all_leg(k);
        tp = get(hk, 'Type');
        if strcmp(tp, 'patch') || strcmp(tp, 'line')
            set(hk, 'YData', get(hk, 'YData') + dy);
        elseif strcmp(tp, 'rectangle')
            pr    = get(hk, 'Position');
            pr(2) = pr(2) + dy;
            set(hk, 'Position', pr);
        elseif strcmp(tp, 'text')
            pos = get(hk, 'Position');
            if strcmp(get(hk, 'Units'), 'normalized')
                pos(2) = pos(2) + dy / y_spn;
            else
                pos(2) = pos(2) + dy;
            end
            set(hk, 'Position', pos);
        end
    end
    return;
end

leg_ax = setdiff(get(fig, 'Children'), fig_kids0);
if ~isempty(leg_ax)
    yl     = double(ylim(ax));
    ax_pos = double(get(ax, 'Position'));
    y_norm = (double(y_target) - yl(1)) / max(1e-12, yl(2) - yl(1));
    yf_tgt = ax_pos(2) + y_norm * ax_pos(4);
    for k = 1:numel(leg_ax)
        lp    = get(leg_ax(k), 'Position');
        lp(2) = yf_tgt - 0.5 * lp(4);
        set(leg_ax(k), 'Position', lp);
    end
end
end

function render_panel_d(fig, ax_pos, xE, nE, evt_ticks, tot_load_ss0, tot_load_cf2, ...
    debt_end_ss0, debt_end_cf2, CF, c_red, c_teal, c_amber, c_navy, title_str, fscale)
ax4 = axes('Parent', fig, 'Position', ax_pos);
vfi_active_ax(ax4);
hold(ax4, 'on');
set(ax4, 'FontName', 'Helvetica', 'FontSize', 9.0 * fscale, 'Box', 'on');

bw4 = 0.25;
draw_grouped_bars_vec(ax4, xE - 0.55 * bw4, tot_load_ss0, bw4, c_red,  0.84);
draw_grouped_bars_vec(ax4, xE + 0.55 * bw4, tot_load_cf2, bw4, c_teal, 0.88);

plot(ax4, xE, debt_end_ss0, '-o',  'Color', c_amber, 'LineWidth', 2.5, ...
    'MarkerFaceColor', c_amber, 'MarkerSize', 5.2 * fscale);
plot(ax4, xE, debt_end_cf2, '--s', 'Color', c_navy,  'LineWidth', 2.5, ...
    'MarkerFaceColor', c_navy,  'MarkerSize', 5.2 * fscale);

set(ax4, 'XTick', xE, 'XTickLabel', evt_ticks);
xlim(ax4, [0.42, nE + 0.58]);
ylim(ax4, [0.0, 50.0]);
xlabel(ax4, 'Counterfactual Pre-Emptive SS2 Compact + Telemetry Replay (2008 -> 2026)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.1 * fscale, 'FontWeight', 'bold');
ylabel(ax4, 'Event Fiscal + 25-Yr OCL Flow-PV  |  End Net Debt (% GDP)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.0 * fscale, 'FontWeight', 'bold');
title(ax4, title_str, ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.0 * fscale, 'FontWeight', 'bold');

Items4 = { ...
    '-',  c_red,   6.0, 'none', 'SS0 Event Fiscal + 25-Yr OCL Flow-PV'; ...
    '-',  c_teal,  6.0, 'none', 'Same Event Under SS2 Buffers (8.0:1 Operating Ratio)'; ...
    '-',  c_amber, 2.4, 'o',    sprintf('Empirical End Net Debt (2026: %.1f%%)', debt_end_ss0(end)); ...
    '--', c_navy,  2.4, 's',    sprintf('Counterfactual SS2 Net Debt (2026: %.1f%%)', debt_end_cf2(end))};
fig_kids0 = get(fig, 'Children');
ax4_kids0 = get(ax4, 'Children');
igw_smart_incanvas_legend(ax4, Items4, struct('PreferLocs', {{'northwest'}}, 'FontSize', 6.4 * fscale));
recenter_incanvas_legend_y(fig, ax4, fig_kids0, ax4_kids0, 35.0);

text(ax4, 0.56, 45.2, ...
    sprintf('SS2 Avoided: %.1f%% Event Fiscal + %.1f%% OCL Flow-PV (8.0:1 Operating Ratio)\n2026 Hormuz Shield: Fiscal -%.1f%% | Rural -%.1f%% (AMBER -> GREEN)', ...
    CF.Cum_Fiscal_Saved_PctGDP, CF.Cum_OCL_Saved_PctGDP, ...
    CF.Hormuz_Fiscal_Compression_Pct, CF.Hormuz_Rural_Compression_Pct), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.5 * fscale, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Color', c_teal);
grid(ax4, 'on');
end
