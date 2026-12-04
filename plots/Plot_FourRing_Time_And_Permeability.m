function Out = Plot_FourRing_Time_And_Permeability(Params, Opts)
%% PLOT_FOURRING_TIME_AND_PERMEABILITY
% File: plots/Plot_FourRing_Time_And_Permeability.m
% Standalone 2-Panel Companion to Document 2T Section T7.3B (Ring 2 Thick Time):
%   - Panel A (Left  — Single-Unit %):
%       Thick (28-Stratum Wealth x Income) vs. Thin (Scalar-Mean) Burnout Tail
%       with Dual Dotted SS0 Baselines (SS0 Thick & SS0 Thin) and Hatched -C32
%       Cycleway Cut Mirror, exposing Jensen's Inequality tail blindness.
%   - Panel B (Right — Single-Unit hr/wk):
%       Exact 168.0-hr Physical Capability-Time & Stress-Permeability Ledger:
%         1. Commute & School-Run Chauffeur Shift (Sky Blue; Hatched = -C32 Cut)
%         2. Elder/Adult Market-Work <-> Discretionary Boundary (Steel Blue, +/-)
%         3A. Restorative Joint-Production Yield J_tau (Teal, Unstressed Co-Benefit)
%         3B. Compressive Permeability Loss (Rust, Conscripted Care Crowding Out J_tau)

if nargin < 1 || isempty(Params) || ~isfield(Params, 'Profile_ID')
    Params = Ensure_Workbench_Initialized();
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    OutputDir = Opts.OutputDir;
else
    OutputDir = Resolve_IGW_OutputDir('', Params.Profile_ID);
end
AnchorTag = Params.Calibration_Anchor;
en_NDC    = isfield(Opts, 'Enable_NDC') && logical(Opts.Enable_NDC);
t_opt     = struct('Enable_Time', true, 'Enable_Nature', true, 'Enable_Innovation', true, ...
                   'Enable_NDC', en_NDC, 'Enable_Telescope_Feedback', false);

w_pop = Params.Pop_Weights_4(:) / sum(Params.Pop_Weights_4);
is_fi = strncmpi(Params.Profile_ID, 'FI', 2);

%% 1. Evaluate Exact Baseline & Policy States on Ring 2 [Time]
T_SS0 = Project_FourRing_Telescope(Params, 'baseline_2023', t_opt);
if is_fi
    P_Sq  = Configure_Model_Params(struct('Profile_ID', 'FI_Peruskoulu1967', 'dt', Params.dt));
    sq_lb = sprintf('Historical Base\n(Peruskoulu 1967)');
else
    P_Sq  = Configure_Model_Params(struct('Profile_ID', 'NZ_GUiNZ2009', 'dt', Params.dt));
    sq_lb = sprintf('Metro Squeeze\n(GUiNZ 2009)');
end
T_Sq = Project_FourRing_Telescope(P_Sq, 'baseline_2023', t_opt);

Pol_Specs = { ...
    'Super70_Care_Squeeze', 'solve_debt_first_super70', ...
        sprintf('Super-70 Squeeze\n(-C78, -C03/09/25)'); ...
    'Cycleways_Mirror',     'paneke_poneke', ...
        sprintf('Cycleways Mirror\nPaneke (+C32) / Cut (-C32)'); ...
    'Cycle_Clubs_Pair',     {'paneke_poneke', 'civic_commons_expansion_doc1e'}, ...
        sprintf('Cycle + Civic Clubs\n(+C32 + C29)'); ...
    'Pure_SS2_Compact',     'ss2_clean_base', ...
        sprintf('Pure SS2 Compact\n(+C71..78 Alone)'); ...
    'SS2_Full_Stewardship', {'ss2_clean_base', '+c29', '+c31', '+c32', '+c51'}, ...
        sprintf('SS2 + Stewardship\n(Full Compact)')};

nPol   = size(Pol_Specs, 1);
Tele_P = cell(nPol, 1);
Decomp = repmat(empty_time_decomp(), nPol, 1);
for i = 1:nPol
    Tele_P{i} = Project_FourRing_Telescope(Params, Pol_Specs{i, 2}, t_opt);
    Decomp(i) = decompose_168hr_channels(Tele_P{i}, w_pop);
end
T_C32_Cut  = Project_FourRing_Telescope(Params, 'cycleway_cuts', t_opt);
Dec_C32Cut = decompose_168hr_channels(T_C32_Cut, w_pop);

% Panel A 6-regime arrays (SS0, Metro/Hist Comparison, Super-70, Cycleways Mirror, Cycle+Clubs, Full Compact)
ss0_lbl = sprintf('SS0 Baseline\n(%s)', strrep(Params.Profile_ID, '_', ' '));
Lbls_B1 = {ss0_lbl; sq_lb; Pol_Specs{1, 3}; Pol_Specs{2, 3}; Pol_Specs{3, 3}; Pol_Specs{5, 3}};

Thin_B1 = [ ...
    T_SS0.Time.Burnout_Thin_Nat_Pct; ...
    T_Sq.Time.Burnout_Thin_Nat_Pct; ...
    Tele_P{1}.Time.Burnout_Thin_Nat_Pct; ...
    Tele_P{2}.Time.Burnout_Thin_Nat_Pct; ...
    Tele_P{3}.Time.Burnout_Thin_Nat_Pct; ...
    Tele_P{5}.Time.Burnout_Thin_Nat_Pct];

Thick_B1 = [ ...
    T_SS0.Time.Burnout_Thick_Nat_Pct; ...
    T_Sq.Time.Burnout_Thick_Nat_Pct; ...
    Tele_P{1}.Time.Burnout_Thick_Nat_Pct; ...
    Tele_P{2}.Time.Burnout_Thick_Nat_Pct; ...
    Tele_P{3}.Time.Burnout_Thick_Nat_Pct; ...
    Tele_P{5}.Time.Burnout_Thick_Nat_Pct];

mir_thin_c32  = T_C32_Cut.Time.Burnout_Thin_Nat_Pct;
mir_thick_c32 = T_C32_Cut.Time.Burnout_Thick_Nat_Pct;

%% 2. Export Reproducible CSV Table
Row_Keys     = [Pol_Specs(:, 1); {'Cycleway_Cut_C32m'}];
All_Dec      = [Decomp; Dec_C32Cut];
T_TimeLedger = table( ...
    vertcat(All_Dec.Ch1_Commute_HrWk), ...
    vertcat(All_Dec.Ch2_PaidBound_HrWk), ...
    vertcat(All_Dec.Ch3A_Restorative_JTau_HrWk), ...
    vertcat(All_Dec.Ch3B_Stress_PermLoss_HrWk), ...
    vertcat(All_Dec.Delta_Eff_Total_HrWk), ...
    vertcat(All_Dec.Burnout_Thin_Pct), ...
    vertcat(All_Dec.Burnout_Thick_Pct), ...
    vertcat(All_Dec.Delta_Burnout_Thick_pp), ...
    'RowNames', Row_Keys, ...
    'VariableNames', {'Ch1_CommuteRelief_HrWk', 'Ch2_MarketWorkBound_HrWk', ...
    'Ch3A_Restorative_JTau_HrWk', 'Ch3B_Compressive_PermLoss_HrWk', ...
    'Delta_EffTime_Total_HrWk', 'Burnout_Thin_Pct', 'Burnout_Thick_Pct', 'Delta_Burnout_Thick_pp'});

csv_path = fullfile(OutputDir, sprintf('Table_Doc2T_Ring2_Time_And_Permeability_%s.csv', AnchorTag));
write_time_csv(T_TimeLedger, csv_path);

png_path     = fullfile(OutputDir, sprintf('Fig_Doc2T_Ring2_Time_And_Permeability_%s.png', AnchorTag));
compute_only = isfield(Opts, 'ComputeOnly') && logical(Opts.ComputeOnly);
if compute_only
    Out = struct('Table', T_TimeLedger, 'Burnout_Thin_B1', Thin_B1, 'Burnout_Thick_B1', Thick_B1, ...
                 'Decomp', Decomp, 'Mirror_C32Cut', Dec_C32Cut, 'FigurePNG', png_path, 'CSVPath', csv_path);
    return;
end

%% 3. Render 2-Panel Ring 2 Deep-Dive Figure
vis_m   = IGW_UI_Style('headless_vis');
font_nm = 'Helvetica';
fig     = figure('Visible', vis_m, 'Color', 'w', ...
    'Units', 'pixels', 'Position', [30, 35, 1840, 940], ...
    'PaperUnits', 'inches', 'PaperSize', [18.4, 9.4], 'PaperPosition', [0, 0, 18.4, 9.4]);

c_thin   = [0.88, 0.56, 0.12]; % Thin Scalar-Mean Amber
c_thick  = [0.78, 0.18, 0.20]; % Thick 28-Stratum Crimson
c_comm   = [0.06, 0.65, 0.91]; % Ch 1: Commute & Chauffeur Sky Blue
c_bound  = [0.23, 0.43, 0.65]; % Ch 2: Paid-Work <-> Discretionary Steel Blue
c_jtau   = [0.05, 0.58, 0.53]; % Ch 3A: Restorative Joint-Production Teal
c_stress = [0.76, 0.25, 0.05]; % Ch 3B: Compressive Stress Permeability Rust

ax_hdr = axes('Parent', fig, 'Position', [0.03, 0.918, 0.94, 0.068], 'Visible', 'off');
text(ax_hdr, 0.50, 0.68, sprintf('Ring 2 [Thick Time] Deep-Dive: Jensen Tail Burnout & 168-Hour Stress-Permeability Ledger (%s)', Params.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', font_nm, 'FontSize', 13.3, 'FontWeight', 'bold', ...
    'Color', [0.09, 0.14, 0.20], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.14, ...
    'Separates Percentage Burnout Levels (Left) from Weekly Physical Capability-Hours & J_tau Permeability Under Rest vs. Conscripted Load (Right)', ...
    'HorizontalAlignment', 'center', 'FontName', font_nm, 'FontSize', 9.1, ...
    'Color', [0.30, 0.36, 0.44], 'Interpreter', 'none');

% =========================================================================
% PANEL A (LEFT — SINGLE-UNIT %): THICK VS THIN BURNOUT & DUAL SS0 BASELINES
% =========================================================================
ax1 = axes('Parent', fig, 'Position', [0.055, 0.185, 0.425, 0.635]);
hold(ax1, 'on'); box(ax1, 'on'); grid(ax1, 'on');

nB1   = numel(Lbls_B1);
x1    = (1:nB1)';
bw1   = 0.34;
top1  = max([Thick_B1; mir_thick_c32; 22.0]);
yl1   = [0.0, top1 * 1.25];
set(ax1, 'XLim', [0.35, nB1 + 0.65], 'YLim', yl1, 'XTick', x1, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.2);

draw_span_bars(ax1, x1 - 0.5*bw1, zeros(nB1, 1), Thin_B1,  bw1, c_thin,  0.92, false);
draw_span_bars(ax1, x1 + 0.5*bw1, zeros(nB1, 1), Thick_B1, bw1, c_thick, 0.92, false);

% Hatched upward mirror for -C32 Cut on Column 4 (Paneke Poneke / Cut Mirror)
if mir_thin_c32 > Thin_B1(4)
    draw_span_bars(ax1, 4 - 0.5*bw1, Thin_B1(4),  mir_thin_c32,  bw1, c_thin,  0.32, true);
end
if mir_thick_c32 > Thick_B1(4)
    draw_span_bars(ax1, 4 + 0.5*bw1, Thick_B1(4), mir_thick_c32, bw1, c_thick, 0.32, true);
end
text(ax1, 4.0, max(mir_thick_c32, Thick_B1(4)) + 0.018 * yl1(2), ...
    sprintf('Cut (-C32): %.1f%% Thin | %.1f%% Thick', mir_thin_c32, mir_thick_c32), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
    'FontName', font_nm, 'FontSize', 7.1, 'FontWeight', 'bold', 'Color', [0.52, 0.10, 0.12], 'Interpreter', 'none');

% Dual Apples-to-Apples Dotted SS0 Reference Baselines (SS0 Thick & SS0 Thin)
ss0_tk = Thick_B1(1);
ss0_tn = Thin_B1(1);
plot(ax1, [0.35, nB1 + 0.65], [ss0_tk, ss0_tk], ':', 'Color', [0.62, 0.11, 0.13], 'LineWidth', 1.40);
text(ax1, nB1 + 0.58, ss0_tk + 0.010 * yl1(2), sprintf('SS0 Thick Base (%.1f%%)', ss0_tk), ...
    'HorizontalAlignment', 'right', 'VerticalAlignment', 'bottom', ...
    'FontName', font_nm, 'FontSize', 7.2, 'FontWeight', 'bold', 'Color', [0.62, 0.11, 0.13], ...
    'BackgroundColor', [1.0, 1.0, 1.0], 'Interpreter', 'none');

plot(ax1, [0.35, nB1 + 0.65], [ss0_tn, ss0_tn], ':', 'Color', [0.72, 0.42, 0.04], 'LineWidth', 1.40);
text(ax1, nB1 + 0.58, ss0_tn + 0.010 * yl1(2), sprintf('SS0 Thin Base (%.1f%%)', ss0_tn), ...
    'HorizontalAlignment', 'right', 'VerticalAlignment', 'bottom', ...
    'FontName', font_nm, 'FontSize', 7.2, 'FontWeight', 'bold', 'Color', [0.72, 0.42, 0.04], ...
    'BackgroundColor', [1.0, 1.0, 1.0], 'Interpreter', 'none');

dy1 = 0.014 * yl1(2);
for k = [1, 2, 3, 5, 6]
    text(ax1, x1(k) - 0.5*bw1, Thin_B1(k) + dy1, sprintf('%.1f%%', Thin_B1(k)), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
        'FontName', font_nm, 'FontSize', 6.9, 'FontWeight', 'bold', 'Color', [0.54, 0.31, 0.03], 'Interpreter', 'none');
    text(ax1, x1(k) + 0.5*bw1, Thick_B1(k) + dy1, sprintf('%.1f%%', Thick_B1(k)), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
        'FontName', font_nm, 'FontSize', 7.2, 'FontWeight', 'bold', 'Color', [0.52, 0.10, 0.12], 'Interpreter', 'none');
end
text(ax1, 4 - 0.5*bw1, 0.48 * Thin_B1(4), sprintf('%.1f%%', Thin_B1(4)), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'FontName', font_nm, 'FontSize', 6.8, 'FontWeight', 'bold', 'Color', [0.18, 0.11, 0.02], 'Interpreter', 'none');
text(ax1, 4 + 0.5*bw1, 0.48 * Thick_B1(4), sprintf('%.1f%%', Thick_B1(4)), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'FontName', font_nm, 'FontSize', 7.0, 'FontWeight', 'bold', 'Color', [1.0, 1.0, 1.0], 'Interpreter', 'none');

draw_angled_labels(ax1, x1, Lbls_B1, yl1, 28, font_nm, 7.6);

ylabel(ax1, 'Households Below Self-Care Burnout Floor (%)', ...
    'FontName', font_nm, 'FontSize', 8.9, 'FontWeight', 'bold');
title(ax1, sprintf('A. Thick vs. Thin Burnout Tail (Dual Dotted SS0 Baselines — Single-Unit %%)\nApples-to-Apples Comparison Across 28-Stratum & Scalar-Mean Lenses'), ...
    'FontName', font_nm, 'FontSize', 9.6, 'FontWeight', 'bold', 'Interpreter', 'none');

jen_rat = ss0_tk / max(0.1, ss0_tn);
bA1 = auto_callout_box(ax1, 1.65, yl1(2) * 0.70, ...
    sprintf('Jensen Tail Blindness at SS0:\nThin mean sees %.1f%% burnout;\nThick 28-stratum reveals %.1f%%\n(%.1fx higher in low-a, low-z tail)', ...
    ss0_tn, ss0_tk, jen_rat), ...
    [1.00, 0.97, 0.97], c_thick, [0.42, 0.08, 0.10], font_nm, 7.0);
plot(ax1, [1.35, 1 + 0.5*bw1], [bA1.y0, ss0_tk + 0.4], '-', 'Color', c_thick, 'LineWidth', 0.95);

bA2 = auto_callout_box(ax1, 5.05, yl1(2) * 0.76, ...
    sprintf('Super-70 Time-Strip-Mine:\n%+.2fB 4-yr cash saving\ndrives %.1f%% Thick / %.1f%% Thin\ninto burnout (%+.1f pp jump)', ...
    Tele_P{1}.Asset.OBEGAL_4Yr_BCurr, Thick_B1(3), Thin_B1(3), Tele_P{1}.Time.Delta_Burnout_Thick_Pct), ...
    [1.00, 0.97, 0.97], c_thick, [0.42, 0.08, 0.10], font_nm, 7.0);
plot(ax1, [bA2.x0, 3 + 0.5*bw1 + 0.04], [bA2.yc, Thick_B1(3) * 0.96], '-', 'Color', c_thick, 'LineWidth', 0.95);

auto_legend_box(ax1, 0.46, yl1(2) * 0.975, {c_thin, c_thick}, { ...
    'Thin Scalar-Mean Burnout (%) — Evaluates Only Average Household', ...
    'Thick 28-Stratum Tail Burnout (%) — Captures Wealth x Income Squeeze'}, font_nm, 7.0);

% =========================================================================
% PANEL B (RIGHT — SINGLE-UNIT hr/wk): 168-HR & STRESS-PERMEABILITY LEDGER
% =========================================================================
ax2 = axes('Parent', fig, 'Position', [0.545, 0.185, 0.425, 0.635]);
hold(ax2, 'on'); box(ax2, 'on'); grid(ax2, 'on');

x2       = (1:nPol)';
w2       = 0.48;
ch1_v    = vertcat(Decomp.Ch1_Commute_HrWk);
ch2_v    = vertcat(Decomp.Ch2_PaidBound_HrWk);
ch3a_v   = vertcat(Decomp.Ch3A_Restorative_JTau_HrWk);
ch3b_v   = vertcat(Decomp.Ch3B_Stress_PermLoss_HrWk);
tot_hr_v = vertcat(Decomp.Delta_Eff_Total_HrWk);
dburn_v  = vertcat(Decomp.Delta_Burnout_Thick_pp);

max_hr = max([tot_hr_v; 6.0]);
min_hr = min([tot_hr_v; Dec_C32Cut.Delta_Eff_Total_HrWk; -2.4]);
yl2    = [min(-4.2, min_hr * 1.85), max(9.6, max_hr * 1.34)];
set(ax2, 'XLim', [0.35, nPol + 0.65], 'YLim', yl2, 'XTick', x2, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.2);

[y0_1, y1_1, y0_2, y1_2, y0_3a, y1_3a, y0_3b, y1_3b] = signed_stack4_bounds(ch1_v, ch2_v, ch3a_v, ch3b_v);
draw_span_bars(ax2, x2, y0_1,  y1_1,  w2, c_comm,   0.92, false);
draw_span_bars(ax2, x2, y0_2,  y1_2,  w2, c_bound,  0.92, false);
draw_span_bars(ax2, x2, y0_3a, y1_3a, w2, c_jtau,   0.92, false);
draw_span_bars(ax2, x2, y0_3b, y1_3b, w2, c_stress, 0.92, false);

% Hatched downward mirror on Column 2 (-C32 Cycleway Cut) using consistent Ch1 & Ch3A/3B colors
[m0_1, m1_1, m0_2, m1_2, m0_3a, m1_3a, m0_3b, m1_3b] = signed_stack4_bounds( ...
    Dec_C32Cut.Ch1_Commute_HrWk, Dec_C32Cut.Ch2_PaidBound_HrWk, ...
    Dec_C32Cut.Ch3A_Restorative_JTau_HrWk, Dec_C32Cut.Ch3B_Stress_PermLoss_HrWk);
draw_span_bars(ax2, 2, m0_1,  m1_1,  w2, c_comm,   0.46, true);
draw_span_bars(ax2, 2, m0_2,  m1_2,  w2, c_bound,  0.46, true);
draw_span_bars(ax2, 2, m0_3a, m1_3a, w2, c_jtau,   0.46, true);
draw_span_bars(ax2, 2, m0_3b, m1_3b, w2, c_stress, 0.46, true);

plot(ax2, [0.35, nPol + 0.65], [0, 0], 'k-', 'LineWidth', 1.15);

dy2 = 0.017 * (yl2(2) - yl2(1));
for i = 1:nPol
    th = tot_hr_v(i);
    bd = dburn_v(i);
    if th >= 0
        y_top_i = max([y1_1(i), y1_2(i), y1_3a(i), y1_3b(i)]);
        text(ax2, x2(i), y_top_i + dy2, sprintf('%+.2f hr/wk\n(%+.1fpp Burn)', th, bd), ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
            'FontName', font_nm, 'FontSize', 7.2, 'FontWeight', 'bold', 'Color', [0.06, 0.24, 0.26], 'Interpreter', 'none');
    else
        y_bot_i = min([y1_1(i), y1_2(i), y1_3a(i), y1_3b(i)]);
        text(ax2, x2(i), y_bot_i - dy2, sprintf('%+.2f hr/wk\n(%+.1fpp Burn)', th, bd), ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
            'FontName', font_nm, 'FontSize', 7.2, 'FontWeight', 'bold', 'Color', [0.54, 0.10, 0.12], 'Interpreter', 'none');
    end
end

text(ax2, 2.0, Dec_C32Cut.Delta_Eff_Total_HrWk - dy2, ...
    sprintf('%.2fh (-C32)\n[%+.1fpp Burn]', Dec_C32Cut.Delta_Eff_Total_HrWk, Dec_C32Cut.Delta_Burnout_Thick_pp), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
    'FontName', font_nm, 'FontSize', 7.0, 'FontWeight', 'bold', 'Color', [0.54, 0.10, 0.12], 'Interpreter', 'none');

draw_angled_labels(ax2, x2, Pol_Specs(:, 3), yl2, 28, font_nm, 7.6);

ylabel(ax2, 'Weekly Household Capability-Time Shift (hr/wk, 168-hr Closure)', ...
    'FontName', font_nm, 'FontSize', 8.9, 'FontWeight', 'bold');
title(ax2, sprintf('B. 168-Hour Capability-Time & Stress-Permeability Ledger (Single-Unit hr/wk)\nConsistent Channel Colors + Explicit Conscripted-Load J_tau Permeability Loss'), ...
    'FontName', font_nm, 'FontSize', 9.6, 'FontWeight', 'bold', 'Interpreter', 'none');

% Place Mechanical Stress callout cleanly in lower-right whitespace (x = 3.85, clear of Col 2 mirror!)
bB1 = auto_callout_box(ax2, 3.82, yl2(1) * 0.68, ...
    sprintf('Compressive Stress on Super-70:\n  %+.2fh elder market-work extension (Steel Blue)\n  %+.2fh J_tau permeability loss (Rust): conscripted\n  care crowds out high-yield civic/nature co-benefits', ...
    ch2_v(1), ch3b_v(1)), ...
    [1.00, 0.97, 0.94], c_stress, [0.40, 0.14, 0.02], font_nm, 6.9);
plot(ax2, [bB1.x0, 1 + 0.5*w2 + 0.04], [bB1.yc, 0.5*(y0_3b(1) + y1_3b(1))], '-', 'Color', c_stress, 'LineWidth', 0.95);

auto_legend_box(ax2, 0.46, yl2(2) * 0.975, {c_comm, c_bound, c_jtau, c_stress}, { ...
    '1. Commute & School-Run Chauffeur Shift (hr/wk; Hatched = -C32 Cut)', ...
    '2. Elder/Adult Market-Work <-> Discretionary Boundary (+/- hr/wk)', ...
    '3A. Restorative Joint-Production Yield J_tau (Unstressed Co-Benefits)', ...
    '3B. Compressive Permeability Loss (Conscripted Care Crowds Out J_tau)'}, font_nm, 6.9);

IGW_UI_Style('export_png', fig, png_path, 220);
if strcmpi(vis_m, 'off'), close(fig); end

Out = struct('Table', T_TimeLedger, 'Burnout_Thin_B1', Thin_B1, 'Burnout_Thick_B1', Thick_B1, ...
             'Decomp', Decomp, 'Mirror_C32Cut', Dec_C32Cut, 'FigurePNG', png_path, 'CSVPath', csv_path);
end

%% ========================================================================
%  EXACT 168.0-HR & J_TAU PERMEABILITY IDENTITY DECOMPOSER
%  ========================================================================
function D = decompose_168hr_channels(Tele, w_pop)
St0 = Tele.State_SS0;
St1 = Tele.State_Policy;
W0  = St0.W_Rx28;
W1  = St1.W_Rx28;

% Exact 168-hr physical conservation identity:
%   Sleep + Paid + Tot_Comm + sum_d(Tau_Raw_d) == 168.0
%   => Delta sum_d(Tau_Raw_d) == -(Delta Paid) - (Delta Tot_Comm)
paid0 = sum(sum(St0.Time.Paid_Rx28     .* W0, 2) .* w_pop);
paid1 = sum(sum(St1.Time.Paid_Rx28     .* W1, 2) .* w_pop);
comm0 = sum(sum(St0.Time.Tot_Comm_Rx28 .* W0, 2) .* w_pop);
comm1 = sum(sum(St1.Time.Tot_Comm_Rx28 .* W1, 2) .* w_pop);

raw0_tot = sum(Tele.Time.Eff_Nat_Base_1x4_HrWk) - (Tele.Time.Eff_Total_Nat_Base_HrWk - sum_raw_4(St0, W0, w_pop)); %#ok<NASGU>
s_raw0   = sum_raw_4(St0, W0, w_pop);
s_raw1   = sum_raw_4(St1, W1, w_pop);

jp0 = Tele.Time.Eff_Total_Nat_Base_HrWk - s_raw0;
jp1 = Tele.Time.Eff_Total_Nat_HrWk      - s_raw1;

% Channel 1: Freed total commute drag (including school-run chauffeur relief)
ch1_comm  = -(comm1 - comm0);
% Channel 2: Market-work <-> discretionary care boundary (absorbs tiny stratum-reweighting residual <0.02h)
d_raw_tot = s_raw1 - s_raw0;
ch2_bound = d_raw_tot - ch1_comm;

% Channel 3: Joint-production J_tau + active-commute health yield:
%   Split into 3A (Unstressed Restorative Yield >= 0, or -C32 direct active-commute loss)
%   and 3B (Compressive Permeability Loss < 0 when conscripted care squeezes J_tau)
d_jtau    = jp1 - jp0;
conscr1   = sum(sum(St1.Time.Conscript_Hr_Rx28 .* W1, 2) .* w_pop);
if d_jtau < 0 && conscr1 > 0.15
    ch3a = 0.0;
    ch3b = d_jtau;
else
    ch3a = d_jtau;
    ch3b = 0.0;
end

D = struct( ...
    'Paid_Delta_HrWk',          paid1 - paid0, ...
    'Ch1_Commute_HrWk',         ch1_comm, ...
    'Ch2_PaidBound_HrWk',       ch2_bound, ...
    'Ch3A_Restorative_JTau_HrWk', ch3a, ...
    'Ch3B_Stress_PermLoss_HrWk',  ch3b, ...
    'Delta_Eff_Total_HrWk',     Tele.Time.Delta_Eff_Total_Nat_HrWk, ...
    'Burnout_Thin_Pct',         Tele.Time.Burnout_Thin_Nat_Pct, ...
    'Burnout_Thick_Pct',        Tele.Time.Burnout_Thick_Nat_Pct, ...
    'Delta_Burnout_Thick_pp',   Tele.Time.Delta_Burnout_Thick_Pct);
end

function s = sum_raw_4(St, W_Rx28, w_pop)
R = numel(w_pop);
tot_R = reshape(sum(St.Time.Tau_Raw_4xRx28, 1), [R, 28]);
s = sum(sum(tot_R .* W_Rx28, 2) .* w_pop);
end

function D = empty_time_decomp()
D = struct('Paid_Delta_HrWk', 0, 'Ch1_Commute_HrWk', 0, 'Ch2_PaidBound_HrWk', 0, ...
    'Ch3A_Restorative_JTau_HrWk', 0, 'Ch3B_Stress_PermLoss_HrWk', 0, ...
    'Delta_Eff_Total_HrWk', 0, 'Burnout_Thin_Pct', 0, 'Burnout_Thick_Pct', 0, 'Delta_Burnout_Thick_pp', 0);
end

%% ========================================================================
%  VECTORIZED GRAPHICS & AUTO-BOX HELPERS (OCTAVE FLTK + MATLAB HG2)
%  ========================================================================
function [y0_1, y1_1, y0_2, y1_2, y0_3, y1_3, y0_4, y1_4] = signed_stack4_bounds(v1, v2, v3, v4)
n  = numel(v1);
pr = zeros(n, 1); nr = zeros(n, 1);
y0_1 = zeros(n, 1); y1_1 = zeros(n, 1);
y0_2 = zeros(n, 1); y1_2 = zeros(n, 1);
y0_3 = zeros(n, 1); y1_3 = zeros(n, 1);
y0_4 = zeros(n, 1); y1_4 = zeros(n, 1);
for i = 1:n
    [y0_1(i), y1_1(i), pr(i), nr(i)] = push_bar(v1(i), pr(i), nr(i));
    [y0_2(i), y1_2(i), pr(i), nr(i)] = push_bar(v2(i), pr(i), nr(i));
    [y0_3(i), y1_3(i), pr(i), nr(i)] = push_bar(v3(i), pr(i), nr(i));
    [y0_4(i), y1_4(i), pr(i), nr(i)] = push_bar(v4(i), pr(i), nr(i));
end
end

function [y0, y1, p_out, n_out] = push_bar(val, p_in, n_in)
p_out = p_in; n_out = n_in;
if val >= 0
    y0 = p_in; y1 = p_in + val; p_out = y1;
else
    y0 = n_in; y1 = n_in + val; n_out = y1;
end
end

function draw_span_bars(ax, x_c, y0_v, y1_v, bar_w, rgb_1x3, alpha_v, do_hatch)
n = numel(x_c);
if n == 0, return; end
hw = 0.5 * bar_w;
X4 = [x_c(:)' - hw; x_c(:)' + hw; x_c(:)' + hw; x_c(:)' - hw];
Y4 = [y0_v(:)';     y0_v(:)';     y1_v(:)';     y1_v(:)'];
patch(ax, X4, Y4, rgb_1x3, 'FaceAlpha', alpha_v, 'EdgeColor', [0.16, 0.20, 0.24], 'LineWidth', 0.70);

if do_hatch
    yl    = get(ax, 'YLim');
    xl    = get(ax, 'XLim');
    slope = 0.16 * max(5.0, diff(yl)) / max(1.0, diff(xl));
    x_seg = []; y_seg = [];
    for k = 1:n
        yb = min(y0_v(k), y1_v(k)); yt = max(y0_v(k), y1_v(k));
        if (yt - yb) < 1e-6, continue; end
        xl_k = x_c(k) - hw; xr_k = x_c(k) + hw;
        dy_h = slope * (xr_k - xl_k);
        step = max(0.35 * dy_h, (yt - yb) / 5.5);
        for c0 = (yb - dy_h) : step : yt
            xa = max(xl_k, xl_k + (yb - c0) / slope);
            xb = min(xr_k, xl_k + (yt - c0) / slope);
            if xb > xa + 1e-5
                x_seg = [x_seg, [xa; xb]]; %#ok<AGROW>
                y_seg = [y_seg, [c0 + slope*(xa - xl_k); c0 + slope*(xb - xl_k)]]; %#ok<AGROW>
            end
        end
    end
    if ~isempty(x_seg)
        plot(ax, x_seg, y_seg, '-', 'Color', [0.18, 0.22, 0.26], 'LineWidth', 0.65, 'HandleVisibility', 'off');
    end
end
end

function draw_angled_labels(ax, x_vec, lbls_cell, yl_vec, deg_ang, font_nm, font_sz)
y_anchor = yl_vec(1) - 0.022 * (yl_vec(2) - yl_vec(1));
for k = 1:numel(x_vec)
    text(ax, x_vec(k) + 0.08, y_anchor, lbls_cell{k}, ...
        'Rotation', deg_ang, 'HorizontalAlignment', 'right', 'VerticalAlignment', 'top', ...
        'FontName', font_nm, 'FontSize', font_sz, 'FontWeight', 'bold', ...
        'Color', [0.14, 0.18, 0.24], 'Interpreter', 'none', 'Clipping', 'off');
end
end

function B = auto_callout_box(ax, xc, yc, txt_str, fc_rgb, ec_rgb, txt_rgb, font_nm, font_sz)
fig     = ancestor(ax, 'figure');
fig_pos = get(fig, 'Position');
ax_pos  = get(ax,  'Position');
ax_w_px = fig_pos(3) * ax_pos(3);
ax_h_px = fig_pos(4) * ax_pos(4);
xl      = get(ax, 'XLim');
yl      = get(ax, 'YLim');

lines   = regexp(txt_str, '\n', 'split');
max_ch  = max(cellfun(@numel, lines));
n_lines = numel(lines);

px_w  = max_ch * (font_sz * 0.96) + 28.0;
px_h  = n_lines * (font_sz * 2.00) + 15.0;
w_box = px_w * diff(xl) / max(100.0, ax_w_px);
h_box = px_h * diff(yl) / max(100.0, ax_h_px);

x0 = xc - 0.5 * w_box; x1 = xc + 0.5 * w_box;
y0 = yc - 0.5 * h_box; y1 = yc + 0.5 * h_box;
patch(ax, [x0, x1, x1, x0], [y0, y0, y1, y1], fc_rgb, ...
    'FaceAlpha', 0.96, 'EdgeColor', ec_rgb, 'LineWidth', 0.90);
text(ax, xc, yc, txt_str, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'FontName', font_nm, 'FontSize', font_sz, 'FontWeight', 'bold', 'Color', txt_rgb, 'Interpreter', 'none');
B = struct('x0', x0, 'x1', x1, 'y0', y0, 'y1', y1, 'xc', xc, 'yc', yc);
end

function auto_legend_box(ax, x_left, y_top, cols_cell, lbls_cell, font_nm, font_sz)
fig     = ancestor(ax, 'figure');
fig_pos = get(fig, 'Position');
ax_pos  = get(ax,  'Position');
ax_w_px = fig_pos(3) * ax_pos(3);
ax_h_px = fig_pos(4) * ax_pos(4);
xl      = get(ax, 'XLim');
yl      = get(ax, 'YLim');

nL      = numel(lbls_cell);
max_ch  = max(cellfun(@numel, lbls_cell));
px_w    = 38.0 + max_ch * (font_sz * 0.88) + 22.0;
px_h    = nL * (font_sz * 2.10) + 14.0;

w_box   = min(diff(xl) * 0.92, px_w * diff(xl) / max(100.0, ax_w_px));
h_box   = px_h * diff(yl) / max(100.0, ax_h_px);
x_right = x_left + w_box;
y_bot   = y_top  - h_box;

patch(ax, [x_left, x_right, x_right, x_left], [y_bot, y_bot, y_top, y_top], ...
    [1.0, 1.0, 1.0], 'FaceAlpha', 0.96, 'EdgeColor', [0.68, 0.74, 0.80], 'LineWidth', 0.75);

ys    = linspace(y_top - 0.5*(h_box/nL) - 0.04*h_box, y_bot + 0.5*(h_box/nL) + 0.04*h_box, nL);
sw_x0 = x_left + (8.0  * diff(xl) / ax_w_px);
sw_x1 = x_left + (25.0 * diff(xl) / ax_w_px);
tx_x  = x_left + (32.0 * diff(xl) / ax_w_px);
bh    = 0.27 * (h_box / max(1, nL));
for k = 1:nL
    patch(ax, [sw_x0, sw_x1, sw_x1, sw_x0], [ys(k)-bh, ys(k)-bh, ys(k)+bh, ys(k)+bh], cols_cell{k}, ...
        'EdgeColor', [0.20, 0.22, 0.26], 'LineWidth', 0.55);
    text(ax, tx_x, ys(k), lbls_cell{k}, 'FontName', font_nm, 'FontSize', font_sz, ...
        'VerticalAlignment', 'middle', 'Color', [0.14, 0.18, 0.22], 'Interpreter', 'none');
end
end

function write_time_csv(T, fpath)
fid   = fopen(fpath, 'w');
v_nms = T.Properties.VariableNames;
r_nms = T.Properties.RowNames;
fprintf(fid, 'Policy_Key,%s\n', strjoin(v_nms, ','));
for r = 1:height(T)
    fprintf(fid, '%s', r_nms{r});
    for c = 1:width(T)
        fprintf(fid, ',%.4f', double(T{r, c}));
    end
    fprintf(fid, '\n');
end
fclose(fid);
end
