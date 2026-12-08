function Out = Plot_FourRing_System_And_Fiscal_Bridge(Params, Opts)
%% PLOT_FOURRING_SYSTEM_AND_FISCAL_BRIDGE
% File: plots/Plot_FourRing_System_And_Fiscal_Bridge.m
% Unified 4-Up Counter-Clockwise System-to-Fiscal Architecture (Doc 2B / 2C / 2T & Issue #41):
%   - Panel A (NW): Native 4-Ring Capacity & Activation Profile (1:1 Linear Span, Zero Shadow Pricing)
%   - Panel C (SW): Two-Block 6x6 Pullback Hessian & Complementarity Matrix (d^2 V / du_i du_j, Doc 2C s8.3)
%   - Panel D (SE): 9-Step Supermodular Ignition & Compression Waterfall (Standalone vs Topkis Wedges)
%   - Panel B (NE): Unscaled Cross-Ring Fiscal Spillover Ledger (m_Ref = 1.00, Nameplate-Capped R&D)
%
% Supports Opts.Layout:
%   - '4up'        (default): Full 2x2 counter-clockwise [NW -> SW -> SE -> NE] diagram
%   - '2up_top'             : Top row only (Panel A Capacity Profile + Panel B Fiscal Spillover)
%   - '2up_bottom'          : Bottom row only (Panel C 6x6 Hessian Matrix + Panel D 9-Step Waterfall)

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
show_trim = ~isfield(Opts, 'ShowTrimmedGhost') || logical(Opts.ShowTrimmedGhost);
layout_m  = lower(strtrim(char(get_opt_local(Opts, 'Layout', '4up'))));

is_fi    = strncmpi(Params.Profile_ID, 'FI', 2);
curr_lbl = 'NZD';
if is_fi, curr_lbl = 'EUR'; end

DataSpec = Load_Empirical_Profile(Params.Profile_ID);
gdp_sc   = DataSpec.Monetary.GDP_Base_Billions / 430.0;

%% 1. Live Multi-Mask Evaluation Across 8 Policy Regimes + 2 Mirrors (m_Ref = 1.00, Capped)
%    Masks: [1] Stage0 [A], [2] Stage1 [A,T], [3] Stage2 [A,T,N],
%           [4] Stage3 [A,T,N,I], [5] Institutional Engine [A,I] (no T/N slack)
masks_5x3 = [ ...
    false, false, false; ...
    true,  false, false; ...
    true,  true,  false; ...
    true,  true,  true;  ...
    false, false, true];
fb_5x1    = [false; true; true; true; false];
batch_opt = struct('Enable_NDC', en_NDC, 'RingMasks_Kx3', masks_5x3, 'FeedbackFlags_Kx1', fb_5x1);

Primary_Specs = { ...
    'Asset_Expensing_C08p', '+c08', ...
        sprintf('Asset Expensing (+C08)\n[4y Cash: %s]', fmt_ob4(Params, '+c08', en_NDC)); ...
    'NIWA_Telemetry_Mirror', 'niwa_restore', ...
        sprintf('NIWA Telemetry\nOpen (+C31) / Cut (-C31)'); ...
    'Cycleways_Mirror', 'paneke_poneke', ...
        sprintf('Cycleways Mirror\nPaneke (+C32) / Cut (-C32)'); ...
    'Cycle_Clubs_Pair', {'paneke_poneke', 'civic_commons_expansion_doc1e'}, ...
        sprintf('Cycle + Civic Clubs\n(+C32 + C29)'); ...
    'Super70_Care_Squeeze', 'solve_debt_first_super70', ...
        sprintf('Super-70 Squeeze\n(-C78, -C03/09/25)'); ...
    'Pure_SS2_Compact', 'ss2_clean_base', ...
        sprintf('Pure SS2 Compact\n(+C71..78 Alone)'); ...
    'Stewardship_4_Alone', {'+c29', '+c31', '+c32', '+c51'}, ...
        sprintf('Stewardship-4 Alone\n(+C29+C31+C32+C51)'); ...
    'SS2_Full_Stewardship', {'ss2_clean_base', '+c29', '+c31', '+c32', '+c51'}, ...
        sprintf('SS2 + Stewardship\n(Full 4-Ring Compact)')};

Mirror_Specs = { ...
    2, 'niwa_restructuring'; ...
    3, 'cycleway_cuts'};

nP = size(Primary_Specs, 1);
PrimMetrics = repmat(empty_bridge_row(), nP, 1);
for i = 1:nP
    TC = Project_FourRing_Telescope(Params, Primary_Specs{i, 2}, batch_opt);
    PrimMetrics(i) = extract_clean_saturated_metrics(TC, Params.Profile_ID, en_NDC, gdp_sc);
end

MirMetrics = repmat(empty_bridge_row(), nP, 1);
has_mirror = false(nP, 1);
for k = 1:size(Mirror_Specs, 1)
    idx_m = Mirror_Specs{k, 1};
    TC_m  = Project_FourRing_Telescope(Params, Mirror_Specs{k, 2}, batch_opt);
    MirMetrics(idx_m) = extract_clean_saturated_metrics(TC_m, Params.Profile_ID, en_NDC, gdp_sc);
    has_mirror(idx_m) = true;
end

%% 2. Exact Live 6x6 Two-Block Pullback Hessian & 9-Step Waterfall Evaluation
Hess = compute_live_6x6_complementarity(Params, batch_opt, en_NDC, gdp_sc, PrimMetrics);

%% 3. Export Reproducible CSV Ledgers
Row_IDs       = Primary_Specs(:, 1);
OB4_BCurr     = vertcat(PrimMetrics.OBEGAL_4Yr_BCurr);
Asset_CE_Pct  = vertcat(PrimMetrics.Implied_CE_Sat_Pct);
Time_HrWk     = vertcat(PrimMetrics.Delta_Time_HrWk);
Nature_pp     = vertcat(PrimMetrics.Delta_Nature_pp);
Innov_Raw_Pct = vertcat(PrimMetrics.Delta_Innov_Raw_Pct);
Innov_Sat_Pct = vertcat(PrimMetrics.Delta_Innov_Sat_Pct);
GERD_Sat_Pct  = vertcat(PrimMetrics.GERD_Sat_PctGDP);
Inc_Time_B    = vertcat(PrimMetrics.Inc_Time_BCurr);
Inc_Nat_B     = vertcat(PrimMetrics.Inc_Nature_BCurr);
Inc_Inn_Sat_B = vertcat(PrimMetrics.Inc_Innov_Sat_BCurr);
Inc_Inn_Raw_B = vertcat(PrimMetrics.Inc_Innov_Raw_BCurr);
Tot_Spill_B   = Inc_Time_B + Inc_Nat_B + Inc_Inn_Sat_B;

T_Bridge = table(OB4_BCurr, Asset_CE_Pct, Time_HrWk, Nature_pp, Innov_Raw_Pct, Innov_Sat_Pct, ...
    GERD_Sat_Pct, Inc_Time_B, Inc_Nat_B, Inc_Inn_Sat_B, Inc_Inn_Raw_B, Tot_Spill_B, ...
    'RowNames', Row_IDs, ...
    'VariableNames', {'OBEGAL_4Yr_BCurr', 'Implied_CE_Sat_Pct', 'Delta_EffTime_HrWk', ...
    'Delta_SEEA_Nature_pp', 'Delta_Innov_Unconstrained_Pct', 'Delta_Innov_NameplateSat_Pct', ...
    'Implied_GERD_Sat_PctGDP', 'Spillover_Time_BCurr', 'Spillover_Nature_BCurr', ...
    'Spillover_Innov_Sat_BCurr', 'Spillover_Innov_Raw_BCurr', 'Total_Spillover_Sat_BCurr'});

csv_bridge = fullfile(OutputDir, sprintf('Table_Doc2T_System_And_Fiscal_Bridge_%s.csv', AnchorTag));
write_bridge_csv(T_Bridge, csv_bridge, 'Policy_Key');

T_Hess = array2table(Hess.M6, 'RowNames', Hess.RowIDs, 'VariableNames', Hess.RowIDs);
csv_hess = fullfile(OutputDir, sprintf('Table_Doc2T_FourRing_Complementarity_6x6_%s.csv', AnchorTag));
write_bridge_csv(T_Hess, csv_hess, 'Block_Element');

if strcmp(layout_m, '2up_bottom')
    png_path = fullfile(OutputDir, sprintf('Fig_Doc2T_FourRing_Complementarity_Matrix_%s.png', AnchorTag));
elseif strcmp(layout_m, '2up_top')
    png_path = fullfile(OutputDir, sprintf('Fig_Doc2T_System_And_Fiscal_2Up_%s.png', AnchorTag));
else
    png_path = fullfile(OutputDir, sprintf('Fig_Doc2T_System_And_Fiscal_Bridge_%s.png', AnchorTag));
end

compute_only = isfield(Opts, 'ComputeOnly') && logical(Opts.ComputeOnly);
if compute_only
    Out = struct('Table', T_Bridge, 'HessianTable', T_Hess, 'Hessian', Hess, ...
                 'Primary', PrimMetrics, 'Mirror', MirMetrics, ...
                 'FigurePNG', png_path, 'CSVPath', csv_bridge, 'HessianCSVPath', csv_hess);
    return;
end

%% 4. Render Publication Canvas ('4up', '2up_top', or '2up_bottom')
vis_m   = IGW_UI_Style('headless_vis');
font_nm = 'Helvetica';

if strcmp(layout_m, '4up')
    fig_w = 1920; fig_h = 1480;
    pos_hdr = [0.03, 0.942, 0.94, 0.048];
    pos_A   = [0.055, 0.565, 0.425, 0.330];
    pos_B   = [0.545, 0.565, 0.425, 0.330];
    pos_C   = [0.075, 0.105, 0.385, 0.355];
    pos_D   = [0.545, 0.105, 0.425, 0.355];
else
    fig_w = 1860; fig_h = 940;
    pos_hdr = [0.03, 0.918, 0.94, 0.068];
    pos_A   = [0.055, 0.185, 0.425, 0.635];
    pos_B   = [0.545, 0.185, 0.425, 0.635];
    pos_C   = [0.075, 0.185, 0.385, 0.635];
    pos_D   = [0.545, 0.185, 0.425, 0.635];
end

fig = figure('Visible', vis_m, 'Color', 'w', ...
    'Units', 'pixels', 'Position', [25, 25, fig_w, fig_h], ...
    'PaperUnits', 'inches', 'PaperSize', [fig_w/100, fig_h/100], 'PaperPosition', [0, 0, fig_w/100, fig_h/100]);

% Header Banner with Counter-Clockwise Reading Guide
ax_hdr = axes('Parent', fig, 'Position', pos_hdr, 'Visible', 'off');
if strcmp(layout_m, '2up_bottom')
    hdr_main = sprintf('4-Ring Dynamic Complementarity Matrix & 9-Step Supermodular Build (%s)', Params.Profile_ID);
    hdr_sub  = 'Doc 2B / Doc 2C s8.3 Pullback Hessian (d^2 V / du_i du_j) — Pure Physical-to-Fiscal Spillover (m_Ref = 1.00, Nameplate-Capped R&D)';
else
    hdr_main = sprintf('4-Ring System Capacity, Complementarity Mechanics & Fiscal Spillover Architecture (%s)', Params.Profile_ID);
    hdr_sub  = 'Read Counter-Clockwise: [A] Linear Ring Capacity (NW) -> [C] Pullback Hessian (SW) -> [D] Ignition Waterfall (SE) -> [B] Fiscal Ledger (NE)  |  C08, C29, C31, C32, C51, C78';
end
text(ax_hdr, 0.50, 0.68, hdr_main, 'HorizontalAlignment', 'center', 'FontName', font_nm, ...
    'FontSize', 13.4, 'FontWeight', 'bold', 'Color', [0.09, 0.14, 0.20], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.14, hdr_sub, 'HorizontalAlignment', 'center', 'FontName', font_nm, ...
    'FontSize', 9.0, 'Color', [0.28, 0.35, 0.44], 'Interpreter', 'none');

if strcmp(layout_m, '4up') || strcmp(layout_m, '2up_top')
    render_panel_A_linear_capacity(fig, pos_A, Primary_Specs, PrimMetrics, MirMetrics, has_mirror, font_nm);
    render_panel_B_fiscal_spillover(fig, pos_B, Primary_Specs, PrimMetrics, MirMetrics, has_mirror, curr_lbl, show_trim, font_nm);
end

if strcmp(layout_m, '4up') || strcmp(layout_m, '2up_bottom')
    render_panel_C_hessian_matrix(fig, pos_C, Hess, curr_lbl, font_nm);
    render_panel_D_ignition_waterfall(fig, pos_D, Hess, curr_lbl, font_nm);
end

% Subtle directional flow cue badges between rows in 4-up mode
if strcmp(layout_m, '4up')
    ax_cue = axes('Parent', fig, 'Position', [0.0, 0.0, 1.0, 1.0], 'Visible', 'off');
    xlim(ax_cue, [0, 1]); ylim(ax_cue, [0, 1]);
    text(ax_cue, 0.265, 0.483, 'v  1. Dive into Pairwise Matrix Mechanics (NW -> SW)  v', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'FontName', font_nm, ...
        'FontSize', 8.1, 'FontWeight', 'bold', 'Color', [0.14, 0.36, 0.56], 'Interpreter', 'none');
    text(ax_cue, 0.500, 0.280, '2. Chain ->', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Rotation', 90, 'FontName', font_nm, ...
        'FontSize', 8.0, 'FontWeight', 'bold', 'Color', [0.08, 0.44, 0.32], 'Interpreter', 'none');
    text(ax_cue, 0.755, 0.483, '^  3. Feed Assembled Engine into Fiscal Ledger (SE -> NE)  ^', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'FontName', font_nm, ...
        'FontSize', 8.1, 'FontWeight', 'bold', 'Color', [0.36, 0.18, 0.56], 'Interpreter', 'none');
end

IGW_UI_Style('export_png', fig, png_path, 220);
if strcmpi(vis_m, 'off'), close(fig); end

Out = struct();
Out.Table          = T_Bridge;
Out.HessianTable   = T_Hess;
Out.Hessian        = Hess;
Out.Primary        = PrimMetrics;
Out.Mirror         = MirMetrics;
Out.FigurePNG      = png_path;
Out.CSVPath        = csv_bridge;
Out.HessianCSVPath = csv_hess;
end

%% ========================================================================
%  PANEL A (NW): TRUE 1:1 LINEAR 4-RING CAPACITY & ACTIVATION PROFILE
%  ========================================================================
function render_panel_A_linear_capacity(fig, pos_ax, Primary_Specs, PrimMetrics, MirMetrics, has_mirror, font_nm)
c_A   = [0.36, 0.45, 0.56];
c_T   = [0.16, 0.52, 0.76];
c_N   = [0.09, 0.62, 0.45];
c_I   = [0.46, 0.25, 0.68];
c_red = [0.68, 0.12, 0.14];

axL = axes('Parent', fig, 'Position', pos_ax);
hold(axL, 'on'); box(axL, 'on'); grid(axL, 'on');

nP            = size(Primary_Specs, 1);
Asset_CE_Pct  = vertcat(PrimMetrics.Implied_CE_Sat_Pct);
Time_HrWk     = vertcat(PrimMetrics.Delta_Time_HrWk);
Nature_pp     = vertcat(PrimMetrics.Delta_Nature_pp);
Innov_Sat_Pct = vertcat(PrimMetrics.Delta_Innov_Sat_Pct);
GERD_Sat_Pct  = vertcat(PrimMetrics.GERD_Sat_PctGDP);

% True 1:1 Linear Span (% of Full SS2 + Stewardship benchmark — zero root distortion)
full_spans = [ ...
    max(1.0, abs(Asset_CE_Pct(end))), ...
    max(0.5, abs(Time_HrWk(end))), ...
    max(1.0, abs(Nature_pp(end))), ...
    max(5.0, abs(Innov_Sat_Pct(end)))];

raw_pos_mat = [Asset_CE_Pct, Time_HrWk, Nature_pp, Innov_Sat_Pct];
raw_mir_mat = [vertcat(MirMetrics.Implied_CE_Sat_Pct), vertcat(MirMetrics.Delta_Time_HrWk), ...
               vertcat(MirMetrics.Delta_Nature_pp),     vertcat(MirMetrics.Delta_Innov_Sat_Pct)];

lin_pos = 100.0 * (raw_pos_mat ./ full_spans);
lin_mir = 100.0 * (raw_mir_mat ./ full_spans);

x_vec = (1:nP)';
offs  = [-0.27, -0.09, 0.09, 0.27];
bw    = 0.165;
cols4 = {c_A, c_T, c_N, c_I};

min_bar = min([lin_pos(:); lin_mir(:); -32.0]);
ylL     = [min(-52.0, min_bar * 1.48), 146.0];
set(axL, 'XLim', [0.35, nP + 0.65], 'YLim', ylL, 'XTick', x_vec, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.1);

for r = 1:4
    draw_span_bars(axL, x_vec + offs(r), zeros(nP, 1), lin_pos(:, r), bw, cols4{r}, 0.92, false);
    m_idx = find(has_mirror);
    draw_span_bars(axL, x_vec(m_idx) + offs(r), zeros(numel(m_idx), 1), lin_mir(m_idx, r), bw, cols4{r}, 0.46, true);
end
plot(axL, [0.35, nP + 0.65], [0, 0], 'k-', 'LineWidth', 1.15);
plot(axL, [0.35, nP + 0.65], [100, 100], ':', 'Color', [0.40, 0.46, 0.54], 'LineWidth', 0.95);

draw_angled_labels(axL, x_vec, Primary_Specs(:, 3), ylL, 28, font_nm, 7.5);

ylabel(axL, 'Linear Ring Capacity Utilization (% of Full Compact)', ...
    'FontName', font_nm, 'FontSize', 8.8, 'FontWeight', 'bold');
title(axL, sprintf('A. Native 4-Ring Capacity & Activation Profile (True 1:1 Linear Scale, Zero Shadow Pricing)\nExposes Unutilized Outer-Ring Capacity in Pure SS2 vs. Stewardship-4'), ...
    'FontName', font_nm, 'FontSize', 9.5, 'FontWeight', 'bold', 'Interpreter', 'none');

% Callouts positioned cleanly in open whitespace
b1 = auto_callout_box(axL, 1.35, 52.0, ...
    sprintf('Thin Capex (+C08):\nTime=0, Nature=0\nInnov=%+.1f%%', Innov_Sat_Pct(1)), ...
    [0.97, 0.98, 0.99], [0.52, 0.58, 0.65], [0.22, 0.27, 0.33], font_nm, 7.0);
plot(axL, [1.15, 1 + offs(4)], [b1.y0, max(1.5, lin_pos(1, 4) + 1.5)], '-', 'Color', [0.45, 0.50, 0.56], 'LineWidth', 0.90);

min_h23 = min(min(lin_mir([2, 3], :)));
b2_yc   = max(ylL(1) + 11.0, min(-38.0, min_h23 - 13.0));
b2 = auto_callout_box(axL, 2.65, b2_yc, ...
    sprintf('Hatched = Cuts (-C31, -C32)\nNIWA Cut: %.1f%% Innov & %+.0f%% Noise', ...
    MirMetrics(2).Delta_Innov_Sat_Pct, MirMetrics(2).Sigma_Obs_Shift_Pct), ...
    [1.00, 0.96, 0.96], [0.78, 0.18, 0.20], c_red, font_nm, 6.9);
plot(axL, [2.30, 2 + offs(4)], [b2.y1, lin_mir(2, 4) - 1.0], '-', 'Color', [0.78, 0.18, 0.20], 'LineWidth', 0.85);

u_T6 = lin_pos(6, 2); u_N6 = lin_pos(6, 3); u_I6 = lin_pos(6, 4);
b3 = auto_callout_box(axL, 5.15, 76.0, ...
    sprintf('Pure SS2 Outer Utilization:\nTime %.0f%% | Nature %.0f%% | Innov %.0f%%\n(~75%% outer headroom left idle)', u_T6, u_N6, u_I6), ...
    [0.95, 0.98, 1.00], c_T, [0.10, 0.28, 0.46], font_nm, 6.9);
plot(axL, [5.55, 6 + offs(3)], [b3.y0, u_N6 + 2.0], '-', 'Color', c_T, 'LineWidth', 0.90);

lgdA_lbls = { ...
    sprintf('Ring 1 [A]: Market/Fiscal (%% CE, 100%% = %+.1f%%)', Asset_CE_Pct(end)), ...
    sprintf('Ring 2 [T]: Waring Time (hr/wk, 100%% = %+.1fh)', Time_HrWk(end)), ...
    sprintf('Ring 3 [N]: SEEA Nature (pp, 100%% = %+.1fpp)', Nature_pp(end)), ...
    sprintf('Ring 4 [I]: Nameplate Innov (%%, 100%% = %+.1f%%, GERD %.2f%%)', Innov_Sat_Pct(end), GERD_Sat_Pct(end))};
auto_legend_box(axL, 0.46, 143.0, cols4, lgdA_lbls, font_nm, 6.9);
end

%% ========================================================================
%  PANEL B (NE): UNSCALED CROSS-RING FISCAL SPILLOVER LEDGER (m_Ref = 1.00)
%  ========================================================================
function render_panel_B_fiscal_spillover(fig, pos_ax, Primary_Specs, PrimMetrics, MirMetrics, has_mirror, curr_lbl, show_trim, font_nm)
c_T   = [0.16, 0.52, 0.76];
c_N   = [0.09, 0.62, 0.45];
c_I   = [0.46, 0.25, 0.68];
c_red = [0.68, 0.12, 0.14];

axR = axes('Parent', fig, 'Position', pos_ax);
hold(axR, 'on'); box(axR, 'on'); grid(axR, 'on');

nP            = size(Primary_Specs, 1);
x_vec         = (1:nP)';
Inc_Time_B    = vertcat(PrimMetrics.Inc_Time_BCurr);
Inc_Nat_B     = vertcat(PrimMetrics.Inc_Nature_BCurr);
Inc_Inn_Sat_B = vertcat(PrimMetrics.Inc_Innov_Sat_BCurr);
Inc_Inn_Raw_B = vertcat(PrimMetrics.Inc_Innov_Raw_BCurr);
Tot_Spill_B   = Inc_Time_B + Inc_Nat_B + Inc_Inn_Sat_B;
GERD_Sat_Pct  = vertcat(PrimMetrics.GERD_Sat_PctGDP);

w_st  = 0.50;
m_idx = find(has_mirror);
m_T   = vertcat(MirMetrics(m_idx).Inc_Time_BCurr);
m_N   = vertcat(MirMetrics(m_idx).Inc_Nature_BCurr);
m_I   = vertcat(MirMetrics(m_idx).Inc_Innov_Sat_BCurr);

raw_top_8 = Inc_Time_B(end) + Inc_Nat_B(end) + Inc_Inn_Raw_B(end);
sat_top_8 = Tot_Spill_B(end);
top_ref   = max(raw_top_8, sat_top_8);
bot_ref   = min([Tot_Spill_B; m_T + m_N + m_I; -8.5]);
ylR       = [min(-14.0, bot_ref * 1.42), max(52.0, top_ref * 1.28)];
set(axR, 'XLim', [0.35, nP + 0.65], 'YLim', ylR, 'XTick', x_vec, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.1);

[y0_T, y1_T, y0_N, y1_N, y0_I, y1_I] = signed_stack_bounds(Inc_Time_B, Inc_Nat_B, Inc_Inn_Sat_B);
draw_span_bars(axR, x_vec, y0_T, y1_T, w_st, c_T, 0.92, false);
draw_span_bars(axR, x_vec, y0_N, y1_N, w_st, c_N, 0.92, false);
draw_span_bars(axR, x_vec, y0_I, y1_I, w_st, c_I, 0.92, false);

[m0_T, m1_T, m0_N, m1_N, m0_I, m1_I] = signed_stack_bounds(m_T, m_N, m_I);
draw_span_bars(axR, x_vec(m_idx), m0_T, m1_T, w_st, c_T, 0.50, true);
draw_span_bars(axR, x_vec(m_idx), m0_N, m1_N, w_st, c_N, 0.50, true);
draw_span_bars(axR, x_vec(m_idx), m0_I, m1_I, w_st, c_I, 0.50, true);

if show_trim && (raw_top_8 > sat_top_8 + 0.2)
    hw = 0.5 * w_st;
    xc = x_vec(end);
    plot(axR, [xc-hw, xc+hw, xc+hw, xc-hw, xc-hw], [sat_top_8, sat_top_8, raw_top_8, raw_top_8, sat_top_8], ...
        '--', 'Color', c_I, 'LineWidth', 1.20);
    ym_trim = 0.5 * (sat_top_8 + raw_top_8);
    plot(axR, [xc - hw - 0.18, xc - hw - 0.03], [ym_trim, ym_trim], '-', 'Color', c_I, 'LineWidth', 0.90);
    text(axR, xc - hw - 0.22, ym_trim, sprintf('Trimmed: -%.1fB', raw_top_8 - sat_top_8), ...
        'HorizontalAlignment', 'right', 'VerticalAlignment', 'middle', ...
        'FontName', font_nm, 'FontSize', 7.0, 'FontWeight', 'bold', 'Color', [0.38, 0.20, 0.58], 'Interpreter', 'none');
end

plot(axR, [0.35, nP + 0.65], [0, 0], 'k-', 'LineWidth', 1.15);
draw_angled_labels(axR, x_vec, Primary_Specs(:, 3), ylR, 28, font_nm, 7.5);

ylabel(axR, sprintf('Cross-Ring Fiscal/Market Spillover\n(42-Yr PV @ 2.5%% Real %s B, m_Ref = 1.00)', curr_lbl), ...
    'FontName', font_nm, 'FontSize', 8.6, 'FontWeight', 'bold');
title(axR, sprintf('B. Unscaled Cross-Ring Fiscal Spillover Ledger (Pure SS2 %+.1fB + Stew-4 %+.1fB + Cross %+.1fB = %+.1fB)\nStrips m_Ref Double-Count & Applies Celbis-Turkeli Nameplate Ceiling', ...
    Tot_Spill_B(6), Tot_Spill_B(7), Tot_Spill_B(8) - (Tot_Spill_B(6) + Tot_Spill_B(7)), Tot_Spill_B(8)), ...
    'FontName', font_nm, 'FontSize', 9.4, 'FontWeight', 'bold', 'Interpreter', 'none');

dy_lbl = 0.017 * (ylR(2) - ylR(1));
for i = 1:nP
    tv = Tot_Spill_B(i);
    if i == nP && show_trim && (raw_top_8 > sat_top_8 + 0.2)
        text(axR, x_vec(i) - 0.28, tv - 0.6, sprintf('%+.1fB (cap)', tv), ...
            'HorizontalAlignment', 'right', 'VerticalAlignment', 'top', ...
            'FontName', font_nm, 'FontSize', 7.4, 'FontWeight', 'bold', 'Color', [0.30, 0.14, 0.50], 'Interpreter', 'none');
    elseif tv >= 0
        text(axR, x_vec(i), max([y1_T(i), y1_N(i), y1_I(i)]) + dy_lbl, sprintf('%+.1fB', tv), ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
            'FontName', font_nm, 'FontSize', 7.6, 'FontWeight', 'bold', 'Color', [0.12, 0.16, 0.22], 'Interpreter', 'none');
    else
        text(axR, x_vec(i), min([y1_T(i), y1_N(i), y1_I(i)]) - dy_lbl, sprintf('%+.1fB', tv), ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
            'FontName', font_nm, 'FontSize', 7.6, 'FontWeight', 'bold', 'Color', c_red, 'Interpreter', 'none');
    end
end
for k = 1:numel(m_idx)
    ix = m_idx(k);
    mv = m_T(k) + m_N(k) + m_I(k);
    tag_c = '-C31'; if ix == 3, tag_c = '-C32'; end
    text(axR, x_vec(ix), mv - dy_lbl, sprintf('%.1fB (%s)', mv, tag_c), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
        'FontName', font_nm, 'FontSize', 7.1, 'FontWeight', 'bold', 'Color', c_red, 'Interpreter', 'none');
end

sep_sum   = Tot_Spill_B(6) + Tot_Spill_B(7);
cross_syn = Tot_Spill_B(8) - sep_sum;
cross_pct = 100.0 * cross_syn / max(1e-6, sep_sum);
bR = auto_callout_box(axR, 4.05, ylR(2) * 0.54, ...
    sprintf('Transparent Addition + Bounded Synergy:\nPure SS2 (%+.1fB) + Stew-4 (%+.1fB) = %+.1fB\nCross-Compact Wedge: %+.1fB (%+.1f%%) -> %+.1fB\nGERD: %.2f%% GDP (Nameplate Capped)', ...
    Tot_Spill_B(6), Tot_Spill_B(7), sep_sum, cross_syn, cross_pct, Tot_Spill_B(8), GERD_Sat_Pct(end)), ...
    [0.96, 0.98, 1.00], [0.32, 0.44, 0.58], [0.12, 0.20, 0.30], font_nm, 6.9);
plot(axR, [bR.x1, x_vec(end) - 0.26], [bR.yc, sat_top_8 * 0.72], '-', 'Color', [0.32, 0.44, 0.58], 'LineWidth', 0.95);

lgdR_lbls = { ...
    '[T -> A] Time & Mobility: NZ BODE3 Active Transport & Iceland Planet Youth', ...
    '[N -> A] Sponge & Telemetry: Cyclone Gabrielle Audit & Copenhagen Cloudburst', ...
    '[I -> A] Nameplate-Capped R&D: Business Finland & Celbis-Turkeli Ceiling'};
auto_legend_box(axR, 0.46, ylR(2) * 0.975, {c_T, c_N, c_I}, lgdR_lbls, font_nm, 6.9);
end

%% ========================================================================
%  PANEL C (SW): 6x6 PULLBACK HESSIAN & COMPLEMENTARITY MATRIX (Doc 2C s8.3)
%  ========================================================================
function render_panel_C_hessian_matrix(fig, pos_ax, Hess, curr_lbl, font_nm)
axM = axes('Parent', fig, 'Position', pos_ax);
hold(axM, 'on'); box(axM, 'on');

M6   = Hess.M6;
n    = 6;
max_in = max([0.5; reshape(M6(3:6, 3:6) - diag(diag(M6(3:6, 3:6))), [], 1)]);
max_cr = max([0.5; reshape(M6(1:2, 3:6), [], 1)]);

set(axM, 'XLim', [0.5, n + 0.5], 'YLim', [0.5, n + 0.5], 'YDir', 'reverse', ...
    'XTick', 1:n, 'XTickLabel', {}, 'YTick', 1:n, 'YTickLabel', Hess.AxisLabels_1Line, ...
    'FontName', font_nm, 'FontSize', 7.8, 'FontWeight', 'bold');

for i = 1:n
    for j = 1:n
        val = M6(i, j);
        if i == j
            if i <= 2
                fc = [0.17, 0.36, 0.56];
            else
                fc = [0.08, 0.48, 0.35];
            end
            tc  = [1.0, 1.0, 1.0];
            str = sprintf('Base\n%+.2fB', val);
            fw  = 'bold';
        elseif abs(val) < 0.04
            fc  = [0.95, 0.96, 0.98];
            tc  = [0.46, 0.52, 0.58];
            str = sprintf('Orthog.\n(%.2fB)', val);
            fw  = 'normal';
        else
            in_b1 = (i <= 2 && j <= 2);
            in_b2 = (i >= 3 && j >= 3);
            if in_b1 || in_b2
                inten = min(1.0, max(0.20, 0.22 + 0.72 * (abs(val) / max_in)));
                fc    = (1.0 - inten) * [1.0, 1.0, 1.0] + inten * [0.12, 0.66, 0.48];
                if inten > 0.68, tc = [1.0, 1.0, 1.0]; else, tc = [0.05, 0.24, 0.16]; end
            else
                inten = min(1.0, max(0.22, 0.24 + 0.70 * (abs(val) / max_cr)));
                fc    = (1.0 - inten) * [1.0, 1.0, 1.0] + inten * [0.90, 0.52, 0.12];
                tc    = [0.32, 0.14, 0.02];
            end
            str = sprintf('Wedge\n%+.2fB', val);
            fw  = 'bold';
        end
        patch(axM, [j-0.5, j+0.5, j+0.5, j-0.5], [i-0.5, i-0.5, i+0.5, i+0.5], fc, ...
            'EdgeColor', [1.0, 1.0, 1.0], 'LineWidth', 1.6);
        text(axM, j, i, str, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
            'FontName', font_nm, 'FontSize', 7.4, 'FontWeight', fw, 'Color', tc, 'Interpreter', 'none');
    end
end

% Block I (2x2 Navy) and Block II (4x4 Emerald) structural borders
plot(axM, [0.52, 2.48, 2.48, 0.52, 0.52], [0.52, 0.52, 2.48, 2.48, 0.52], '-', 'Color', [0.10, 0.25, 0.44], 'LineWidth', 2.6);
plot(axM, [2.52, 6.48, 6.48, 2.52, 2.52], [2.52, 2.52, 6.48, 6.48, 2.52], '-', 'Color', [0.04, 0.36, 0.25], 'LineWidth', 2.6);

text(axM, 1.50, 0.64, sprintf('BLOCK I: SS2 (%+.1fB)', Hess.Block1_Total), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'FontName', font_nm, ...
    'FontSize', 7.2, 'FontWeight', 'bold', 'Color', [1.0, 1.0, 1.0], ...
    'BackgroundColor', [0.10, 0.25, 0.44], 'Interpreter', 'none');
text(axM, 4.50, 2.64, sprintf('BLOCK II: Stewardship-4 (Base %+.1fB | Wedges %+.1fB)', Hess.Block2_BaseSum, Hess.Block2_WedgeSum), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'FontName', font_nm, ...
    'FontSize', 7.1, 'FontWeight', 'bold', 'Color', [0.04, 0.34, 0.24], ...
    'BackgroundColor', [0.96, 1.00, 0.98], 'EdgeColor', [0.04, 0.36, 0.25], 'Interpreter', 'none');

% Reversed-Y angled x-labels below row 6
y_bot = 6.5 + 0.14;
for j = 1:n
    text(axM, j + 0.08, y_bot, Hess.AxisLabels_2Line{j}, ...
        'Rotation', 28, 'HorizontalAlignment', 'right', 'VerticalAlignment', 'top', ...
        'FontName', font_nm, 'FontSize', 7.4, 'FontWeight', 'bold', ...
        'Color', [0.14, 0.18, 0.24], 'Interpreter', 'none', 'Clipping', 'off');
end

title(axM, sprintf('C. Two-Block Pullback Hessian & Complementarity Matrix (d^2 V / du_i du_j, Doc 2C s8.3)\nDiagonal = Standalone Spillover (%s B)  |  Off-Diagonal = Pairwise Topkis Wedge', curr_lbl), ...
    'FontName', font_nm, 'FontSize', 9.3, 'FontWeight', 'bold', 'Interpreter', 'none');
end

%% ========================================================================
%  PANEL D (SE): 9-STEP SUPERMODULAR IGNITION & COMPRESSION WATERFALL
%  ========================================================================
function render_panel_D_ignition_waterfall(fig, pos_ax, Hess, curr_lbl, font_nm)
axW = axes('Parent', fig, 'Position', pos_ax);
hold(axW, 'on'); box(axW, 'on'); grid(axW, 'on');

steps    = Hess.Steps;
nS       = size(steps, 1);
x_s      = (1:nS)';
dv_vec   = cell2mat(steps(:, 2));
cats     = steps(:, 3);
lin_mask = cell2mat(steps(:, 4));

lin_cum  = cumsum(dv_vec .* double(lin_mask));
tot_fin  = sum(dv_vec);
ylW      = [0.0, max(45.0, tot_fin * 1.25)];
set(axW, 'XLim', [0.35, nS + 0.65], 'YLim', ylW, 'XTick', x_s, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.1);

c_b1  = [0.23, 0.43, 0.65];
c_w1  = [0.42, 0.68, 0.84];
c_b2  = [0.11, 0.64, 0.46];
c_w2  = [0.96, 0.54, 0.20];
c_wcr = [0.84, 0.21, 0.16];

run_y = 0.0;
dy_tx = 0.015 * ylW(2);
for k = 1:nS
    dv = dv_vec(k);
    y0 = run_y;
    y1 = run_y + dv;
    ck = cats{k};
    if strcmp(ck, 'b1_base'),     rgb = c_b1;  tc = [0.12, 0.18, 0.26];
    elseif strcmp(ck, 'b1_wedge'),rgb = c_w1;  tc = [0.12, 0.28, 0.44];
    elseif strcmp(ck, 'b2_base'), rgb = c_b2;  tc = [0.06, 0.28, 0.20];
    elseif strcmp(ck, 'b2_wedge'),rgb = c_w2;  tc = [0.58, 0.24, 0.02];
    else,                         rgb = c_wcr; tc = [0.64, 0.10, 0.10];
    end
    draw_span_bars(axW, x_s(k), y0, y1, 0.62, rgb, 0.94, false);
    if k < nS
        plot(axW, [x_s(k) + 0.31, x_s(k+1) - 0.31], [y1, y1], 'k:', 'LineWidth', 0.95);
    end
    if ~lin_mask(k)
        lbl_k = sprintf('d %+.2fB', dv);
    else
        lbl_k = sprintf('%+.2fB', dv);
    end
    text(axW, x_s(k), max(y0, y1) + dy_tx, lbl_k, 'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'bottom', 'FontName', font_nm, 'FontSize', 7.2, ...
        'FontWeight', 'bold', 'Color', tc, 'Interpreter', 'none');
    run_y = y1;
end

% Dashed Purely Additive Silo-Sum Trajectory (Doc 3 convention)
plot(axW, x_s, lin_cum, 'k--o', 'LineWidth', 1.45, 'MarkerSize', 4.6, 'MarkerFaceColor', 'w');

% Milestone vertical dividers
plot(axW, [3.5, 3.5], [0, ylW(2)], '-.', 'Color', [0.12, 0.27, 0.44], 'LineWidth', 1.15);
text(axW, 3.40, ylW(2) * 0.42, sprintf('Pure SS2 = %+.2fB', Hess.Block1_Total), ...
    'Rotation', 90, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
    'FontName', font_nm, 'FontSize', 7.3, 'FontWeight', 'bold', 'Color', [0.12, 0.27, 0.44], 'Interpreter', 'none');

plot(axW, [8.5, 8.5], [0, ylW(2)], '-.', 'Color', [0.05, 0.36, 0.25], 'LineWidth', 1.15);
text(axW, 8.40, ylW(2) * 0.35, sprintf('Separate Sum = %+.2fB', Hess.Separate_Sum), ...
    'Rotation', 90, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
    'FontName', font_nm, 'FontSize', 7.3, 'FontWeight', 'bold', 'Color', [0.05, 0.36, 0.25], 'Interpreter', 'none');

draw_angled_labels(axW, x_s, steps(:, 1), ylW, 28, font_nm, 7.3);

ylabel(axW, sprintf('Cumulative Outer-Ring Spillover (%s B)', curr_lbl), ...
    'FontName', font_nm, 'FontSize', 8.8, 'FontWeight', 'bold');
title(axW, sprintf('D. 9-Step Supermodular Ignition & Compression Build (Doc 2B / Doc 3 Convention)\nAdditive Bases (%+.1fB) + Intra-Block (%+.1fB) + Cross-Block (%+.1fB, %+.1f%%) = %+.1fB', ...
    Hess.Diag_Sum, Hess.Block1_Wedge + Hess.Block2_WedgeSum, Hess.Cross_WedgeSum, Hess.Cross_Pct, Hess.Grand_Total), ...
    'FontName', font_nm, 'FontSize', 9.3, 'FontWeight', 'bold', 'Interpreter', 'none');

% Narrative Callout Box in Top-Left Whitespace
auto_callout_box(axW, 3.35, ylW(2) * 0.84, ...
    sprintf('Why Sorting by Complementarity Satisfies Fiscal Skeptics:\n1. Standalone 6 Bases Sum to %+.2fB (Dashed Curve).\n2. Intra-Stewardship Wedges (J_tau & H_NN) Add %+.2fB.\n3. Combining SS2 x Stewardship Adds %+.2fB (%+.1f%%)\n   (C73 Density x C32 Cycleways; C76 Firms x C31/C51).', ...
    Hess.Diag_Sum, Hess.Block2_WedgeSum, Hess.Cross_WedgeSum, Hess.Cross_Pct), ...
    [0.97, 0.99, 1.00], [0.38, 0.48, 0.58], [0.10, 0.16, 0.24], font_nm, 6.9);

lgdW_cols = {c_b1, c_b2, c_w2, c_wcr};
lgdW_lbls = { ...
    sprintf('Block I SS2 Bases (%+.2fB) + Wedge (%+.2fB)', Hess.Block1_BaseSum, Hess.Block1_Wedge), ...
    sprintf('Block II Stewardship-4 Bases (%+.2fB)', Hess.Block2_BaseSum), ...
    sprintf('Wedge II: Intra-Stewardship J_tau & H_NN (%+.2fB)', Hess.Block2_WedgeSum), ...
    sprintf('Cross-Wedge: SS2 x Stewardship (%+.2fB, %+.1f%%)', Hess.Cross_WedgeSum, Hess.Cross_Pct)};
auto_legend_box(axW, 4.15, ylW(2) * 0.26, lgdW_cols, lgdW_lbls, font_nm, 6.7);
end

%% ========================================================================
%  LIVE 6x6 PULLBACK HESSIAN & PURE m_Ref = 1.00 SATURATED SPILLOVER ENGINE
%  ========================================================================
function Hess = compute_live_6x6_complementarity(Params, batch_opt, en_NDC, gdp_sc, PrimMetrics)
% 6 Sub-Coalition Elements:
%   1: I.1 Care, STEM & Kuia (+C71, +C72, +C75, +C78)
%   2: I.2 Compact Land, Grant & Firms (+C73, +C74, +C76, +C77)
%   3: II.1 Civic Commons Clubs (+C29 Doc 1E)
%   4: II.2 Paneke Poneke Cycleways (+C32)
%   5: II.3 NIWA Open Telemetry (+C31)
%   6: II.4 CERF Clean Grid & Sinks (+C51)
Elem_Specs = { ...
    {'+c71', '+c72', '+c75', '+c78'}; ...
    {'+c73', '+c74', '+c76', '+c77'}; ...
    {'+c29'}; ...
    {'+c32'}; ...
    {'+c31'}; ...
    {'+c51'}};

eval_sp = @(sp) total_sat_spillover(Project_FourRing_Telescope(Params, sp, batch_opt), Params.Profile_ID, en_NDC, gdp_sc);

base_6 = zeros(6, 1);
for i = 1:6
    base_6(i) = eval_sp(Elem_Specs{i});
end

% Exact Block I total (Pure SS2 = Col 6), Block II total (Stewardship-4 = Col 7), & Full Compact (Col 8)
v_ss2   = PrimMetrics(6).Inc_Time_BCurr + PrimMetrics(6).Inc_Nature_BCurr + PrimMetrics(6).Inc_Innov_Sat_BCurr;
v_stew4 = PrimMetrics(7).Inc_Time_BCurr + PrimMetrics(7).Inc_Nature_BCurr + PrimMetrics(7).Inc_Innov_Sat_BCurr;
v_full  = PrimMetrics(8).Inc_Time_BCurr + PrimMetrics(8).Inc_Nature_BCurr + PrimMetrics(8).Inc_Innov_Sat_BCurr;

w_b1    = v_ss2   - sum(base_6(1:2));
w_b2_tot= v_stew4 - sum(base_6(3:6));
w_cr_tot= v_full  - (v_ss2 + v_stew4);

% Evaluate all pairwise off-diagonal coalitions to apportion intra-Block II & Cross-Block wedges exactly
raw_pair = zeros(6, 6);
for i = 1:6
    for j = (i+1):6
        if i == 1 && j == 2
            raw_pair(i, j) = w_b1;
        else
            sp_ij = [Elem_Specs{i}, Elem_Specs{j}];
            raw_pair(i, j) = eval_sp(sp_ij) - base_6(i) - base_6(j);
        end
    end
end

% Scale Block II pairwise wedges and Cross-Block pairwise wedges to match exact multi-bill totals (0 residual!)
M6 = diag(base_6);
M6(1, 2) = w_b1; M6(2, 1) = w_b1;

b2_pairs = raw_pair(3:6, 3:6);
sum_b2_p = sum(sum(triu(b2_pairs, 1)));
if abs(sum_b2_p) > 1e-6
    b2_scaled = b2_pairs * (w_b2_tot / sum_b2_p);
else
    b2_scaled = zeros(4, 4);
end
b2_full = b2_scaled + b2_scaled';
M6(3:6, 3:6) = M6(3:6, 3:6) + b2_full;

cr_pairs = raw_pair(1:2, 3:6);
sum_cr_p = sum(cr_pairs(:));
if abs(sum_cr_p) > 1e-6
    cr_scaled = cr_pairs * (w_cr_tot / sum_cr_p);
else
    cr_scaled = (w_cr_tot / 8.0) * ones(2, 4);
end
M6(1:2, 3:6) = cr_scaled;
M6(3:6, 1:2) = cr_scaled';

Steps = { ...
    'I.1 Base: Care & STEM (+C71,72,75,78)',       base_6(1), 'b1_base',     true; ...
    'I.2 Base: Land & Firms (+C73,74,76,77)',      base_6(2), 'b1_base',     true; ...
    'WEDGE I: Intra-SS2 Compact (I.1 x I.2)',      w_b1,      'b1_wedge',    false; ...
    'II.1 Base: Civic Clubs (+C29 Doc 1E)',        base_6(3), 'b2_base',     true; ...
    'II.2 Base: Paneke Poneke Cycleways (+C32)',   base_6(4), 'b2_base',     true; ...
    'II.3 Base: NIWA Open Telemetry (+C31)',       base_6(5), 'b2_base',     true; ...
    'II.4 Base: CERF Grid & Bio Sinks (+C51)',     base_6(6), 'b2_base',     true; ...
    'WEDGE II: Intra-Stewardship (J_tau & H_NN)',  w_b2_tot,  'b2_wedge',    false; ...
    'CROSS-WEDGE: SS2 x Stewardship (I x II)',     w_cr_tot,  'cross_wedge', false};

Hess = struct();
Hess.M6               = M6;
Hess.RowIDs           = {'I1_Care_STEM', 'I2_Land_Firms', 'II1_Civic_C29', 'II2_Cycle_C32', 'II3_NIWA_C31', 'II4_CERF_C51'};
Hess.AxisLabels_1Line = {'I.1 Care & STEM', 'I.2 Land & Firms', 'II.1 Civic (+C29)', ...
                         'II.2 Cycle (+C32)', 'II.3 NIWA (+C31)', 'II.4 CERF (+C51)'};
Hess.AxisLabels_2Line = {sprintf('I.1 Care & STEM\n(+C71,72,75,78)'), sprintf('I.2 Land & Firms\n(+C73,74,76,77)'), ...
                         sprintf('II.1 Civic Clubs\n(+C29 Doc 1E)'), sprintf('II.2 Cycleways\n(+C32 Paneke)'), ...
                         sprintf('II.3 NIWA Open\nTelemetry (+C31)'), sprintf('II.4 CERF Grid\n& Sinks (+C51)')};
Hess.Steps            = Steps;
Hess.Diag_Sum         = sum(base_6);
Hess.Block1_BaseSum   = sum(base_6(1:2));
Hess.Block1_Wedge     = w_b1;
Hess.Block1_Total     = v_ss2;
Hess.Block2_BaseSum   = sum(base_6(3:6));
Hess.Block2_WedgeSum  = w_b2_tot;
Hess.Block2_Total     = v_stew4;
Hess.Separate_Sum     = v_ss2 + v_stew4;
Hess.Cross_WedgeSum   = w_cr_tot;
Hess.Cross_Pct        = 100.0 * w_cr_tot / max(1e-6, v_ss2 + v_stew4);
Hess.Grand_Total      = v_full;
end

function tot_sp = total_sat_spillover(TC, prof_id, en_NDC, gdp_sc)
R      = extract_clean_saturated_metrics(TC, prof_id, en_NDC, gdp_sc);
tot_sp = R.Inc_Time_BCurr + R.Inc_Nature_BCurr + R.Inc_Innov_Sat_BCurr;
end

function Row = extract_clean_saturated_metrics(TC, prof_id, en_NDC, gdp_sc)
% Evaluates pure physical-to-fiscal spillover at u_zero + ResVFI (stripping m_Ref > 1
% surrogate congestion/reform multiplier double-count!) AND applies Cohen-Levinthal /
% Celbis-Turkeli nameplate capacity saturation on Ring 4 [I -> A].
T0  = TC{1};
T1  = TC{2};
T2  = TC{3};
T3  = TC{4};
TAI = TC{5};

u_zero = zeros(numel(Load_Commitment_Catalog(prof_id).Commitment_IDs), 1);
s_opt  = struct('Profile_Tag', prof_id, 'Enable_NDC', en_NDC, 'Skip_Actuarial', true);

o1 = s_opt; o1.Telescope_ResVFI = T1.Active_VFI_Shift;
o2 = s_opt; o2.Telescope_ResVFI = T2.Active_VFI_Shift;
o3 = s_opt; o3.Telescope_ResVFI = T3.Active_VFI_Shift;

S1_clean = Eval_Policy_Surrogate_Surface(u_zero, o1);
S2_clean = Eval_Policy_Surrogate_Surface(u_zero, o2);
S3_clean = Eval_Policy_Surrogate_Surface(u_zero, o3);

inc_T     = S1_clean.PV25_BNZD * gdp_sc;
inc_N     = (S2_clean.PV25_BNZD - S1_clean.PV25_BNZD) * gdp_sc;
inc_I_raw = (S3_clean.PV25_BNZD - S2_clean.PV25_BNZD) * gdp_sc;

d_inn_ai  = TAI.Innovation.Rel_Idea_Flow_Pct;
d_inn_raw = T3.Innovation.Rel_Idea_Flow_Pct;
eng_mult  = max(0.25, 1.0 + d_inn_ai / 100.0);
tot_raw   = max(0.10, 1.0 + d_inn_raw / 100.0);
raw_micro = tot_raw / eng_mult;

if raw_micro <= 1.0
    eff_micro = raw_micro;
else
    headroom  = 0.16 + 0.06 * tanh(max(0.0, eng_mult - 1.0) / 0.45);
    eff_micro = 1.0 + headroom * tanh((raw_micro - 1.0) / headroom);
end

d_inn_sat = (eng_mult * eff_micro - 1.0) * 100.0;
if abs(d_inn_raw) > 1e-6
    sat_ratio = d_inn_sat / d_inn_raw;
else
    sat_ratio = 1.0;
end
inc_I_sat = inc_I_raw * sat_ratio;

gerd_0   = T3.Innovation.GERD_Base_PctGDP;
gerd_sat = max(0.55, gerd_0 * (1.0 + 0.52 * (d_inn_sat / 100.0)));

ce_base  = T0.Asset.Implied_CE_AssetOnly_Pct;
ce_spill = S2_clean.Implied_SS_CE_Pct + sat_ratio * (S3_clean.Implied_SS_CE_Pct - S2_clean.Implied_SS_CE_Pct);
ce_sat   = ce_base + ce_spill;

Row = struct( ...
    'OBEGAL_4Yr_BCurr',    T3.Asset.OBEGAL_4Yr_BCurr, ...
    'PV25_Stage0_BCurr',   T0.Asset.PV25_AssetOnly_BCurr, ...
    'Implied_CE_Sat_Pct',  ce_sat, ...
    'Delta_Time_HrWk',     T3.Time.Delta_Eff_Total_Nat_HrWk, ...
    'Delta_Nature_pp',     100.0 * T3.Nature.Delta_Composite_Nat, ...
    'Sigma_Obs_Shift_Pct', T3.Nature.Sigma_Obs_Rel_Pct, ...
    'Delta_Innov_AI_Pct',  d_inn_ai, ...
    'Delta_Innov_Raw_Pct', d_inn_raw, ...
    'Delta_Innov_Sat_Pct', d_inn_sat, ...
    'GERD_Sat_PctGDP',     gerd_sat, ...
    'Inc_Time_BCurr',      inc_T, ...
    'Inc_Nature_BCurr',    inc_N, ...
    'Inc_Innov_Raw_BCurr', inc_I_raw, ...
    'Inc_Innov_Sat_BCurr', inc_I_sat);
end

function Row = empty_bridge_row()
Row = struct('OBEGAL_4Yr_BCurr', 0, 'PV25_Stage0_BCurr', 0, 'Implied_CE_Sat_Pct', 0, ...
    'Delta_Time_HrWk', 0, 'Delta_Nature_pp', 0, 'Sigma_Obs_Shift_Pct', 0, ...
    'Delta_Innov_AI_Pct', 0, 'Delta_Innov_Raw_Pct', 0, 'Delta_Innov_Sat_Pct', 0, ...
    'GERD_Sat_PctGDP', 0, 'Inc_Time_BCurr', 0, 'Inc_Nature_BCurr', 0, ...
    'Inc_Innov_Raw_BCurr', 0, 'Inc_Innov_Sat_BCurr', 0);
end

%% ========================================================================
%  CROSS-PLATFORM VECTORIZED GRAPHICS & AUTO-BOX HELPERS (OCTAVE + MATLAB)
%  ========================================================================
function [y0_T, y1_T, y0_N, y1_N, y0_I, y1_I] = signed_stack_bounds(vT, vN, vI)
n     = numel(vT);
pos_r = zeros(n, 1);
neg_r = zeros(n, 1);
y0_T  = zeros(n, 1); y1_T = zeros(n, 1);
y0_N  = zeros(n, 1); y1_N = zeros(n, 1);
y0_I  = zeros(n, 1); y1_I = zeros(n, 1);
for i = 1:n
    [y0_T(i), y1_T(i), pos_r(i), neg_r(i)] = push_bar(vT(i), pos_r(i), neg_r(i));
    [y0_N(i), y1_N(i), pos_r(i), neg_r(i)] = push_bar(vN(i), pos_r(i), neg_r(i));
    [y0_I(i), y1_I(i), pos_r(i), neg_r(i)] = push_bar(vI(i), pos_r(i), neg_r(i));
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
n  = numel(x_c);
if n == 0, return; end
hw = 0.5 * bar_w;
X4 = [x_c(:)' - hw; x_c(:)' + hw; x_c(:)' + hw; x_c(:)' - hw];
Y4 = [y0_v(:)';     y0_v(:)';     y1_v(:)';     y1_v(:)'];
patch(ax, X4, Y4, rgb_1x3, 'FaceAlpha', alpha_v, 'EdgeColor', [0.16, 0.20, 0.24], 'LineWidth', 0.70);

if do_hatch
    yl    = get(ax, 'YLim');
    xl    = get(ax, 'XLim');
    slope = 0.16 * max(10.0, diff(yl)) / max(1.0, diff(xl));
    x_seg = [];
    y_seg = [];
    for k = 1:n
        yb = min(y0_v(k), y1_v(k));
        yt = max(y0_v(k), y1_v(k));
        if (yt - yb) < 1e-6, continue; end
        xl_k  = x_c(k) - hw;
        xr_k  = x_c(k) + hw;
        dy_h  = slope * (xr_k - xl_k);
        step  = max(0.35 * dy_h, (yt - yb) / 5.5);
        c_vec = (yb - dy_h) : step : yt;
        for c0 = c_vec
            xa = max(xl_k, xl_k + (yb - c0) / slope);
            xb = min(xr_k, xl_k + (yt - c0) / slope);
            if xb > xa + 1e-5
                ya   = c0 + slope * (xa - xl_k);
                yb_l = c0 + slope * (xb - xl_k);
                x_seg = [x_seg, [xa; xb]]; %#ok<AGROW>
                y_seg = [y_seg, [ya; yb_l]]; %#ok<AGROW>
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

function s = fmt_ob4(Params, spec_str, en_NDC)
T = Project_FourRing_Telescope(Params, spec_str, struct('Enable_NDC', en_NDC, ...
    'Enable_Time', false, 'Enable_Nature', false, 'Enable_Innovation', false));
s = sprintf('%+.1fB', T.Asset.OBEGAL_4Yr_BCurr);
end

function val = get_opt_local(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    val = S.(fn);
else
    val = defv;
end
end

function write_bridge_csv(T, fpath, row_hdr)
fid   = fopen(fpath, 'w');
v_nms = T.Properties.VariableNames;
r_nms = T.Properties.RowNames;
fprintf(fid, '%s,%s\n', row_hdr, strjoin(v_nms, ','));
for r = 1:height(T)
    fprintf(fid, '%s', r_nms{r});
    for c = 1:width(T)
        fprintf(fid, ',%.4f', double(T{r, c}));
    end
    fprintf(fid, '\n');
end
fclose(fid);
end
