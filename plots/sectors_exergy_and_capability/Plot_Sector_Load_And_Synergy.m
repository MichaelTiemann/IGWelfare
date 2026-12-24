function Out = Plot_Sector_Load_And_Synergy(Params, Opts)
%% 4-PANEL SECTOR CAPACITY, UTILIZATION BOTTLENECKS, TOPKIS SYNERGY & THIRLWALL BoP FIGURE
% File: plots/sectors_exergy_and_capability/Plot_Sector_Load_And_Synergy.m
% Renders an ISO A3-Landscape publication dashboard + executive summary roster
% answering: "Do we help business do better by government doing less (or worse)?"
%   - Panel A: All-5-Sector Absolute Real Output Stack (S1, S2, S3, S4A_Cap, S4B_Eff,
%              Reactive/Break-Fix Waste, S5) with Relative Private Share (% Y_SNA) annotations
%   - Panel B: Topkis Cross-Sector Synergy Decomposition (Isolated Dials W1..W4 vs. Wedges W5..W7 + W0 Drag)
%   - Panel C: Sector Capacity Utilization & Reactive Queueing Bottlenecks (with 4-Regime Legend)
%   - Panel D: Domestic vs. International Thirlwall BoP Ceiling (g_B vs. g_Y) & 5-Channel FX Load
%              across Austerity, SS0, 3% Defence, Unbacked (phi_DC=0) vs. Conditional (phi_DC=1) DCs, & SS2+3% Def
%   - Bottom Strip: Dark-header Executive Sector Load & Synergy Roster (Interpreter='none', clip-free)
%
% Exported Figure:
%   output/<Profile_ID>/Fig_Sector_Load_And_Synergy_<Calibration_Anchor>.png

if nargin < 1 || isempty(Params)
    Ensure_Workbench_Initialized;
    if ~isfield(Params, 'psi_retire_T') || ~isfield(Params, 'Kahui_ECE_13x5')
        Params = Configure_TimeGrid_Params(Configure_Model_Params(struct('dt', 3, 'Profile_ID', Params.Profile_ID)));
    end
elseif ischar(Params) || isstring(Params)
    Params = Configure_TimeGrid_Params(Configure_Model_Params(struct('dt', 3, 'Profile_ID', char(Params))));
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'psi_retire_T') || ~isfield(Params, 'Kahui_ECE_13x5')
    pid_init = 'NZ_Dunedin1972';
    if isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID)
        pid_init = char(Params.Profile_ID);
    end
    Params = Configure_TimeGrid_Params(Configure_Model_Params(struct('dt', 3, 'Profile_ID', pid_init)));
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

dpi_export = get_num_opt(Opts, 'DPI', 250);
out_dir_in = get_str_opt(Opts, 'OutputDir', '');
enable_ndc = get_bool_opt(Opts, 'Enable_NDC', false);
close_fig  = get_bool_opt(Opts, 'CloseFigure', true);

if isfield(Opts, 'LedgerOut') && isstruct(Opts.LedgerOut) && isfield(Opts.LedgerOut, 'Table45A_RelVsAbs')
    L = Opts.LedgerOut;
else
    L = Compute_Sector_Load_And_Synergy_Ledger(Params, ...
        struct('Enable_NDC', enable_ndc, 'Write_CSV', false, 'Verbose', false));
end

out_dir  = Resolve_IGW_OutputDir(out_dir_in, Params.Profile_ID);
anch_tag = Params.Calibration_Anchor;
ccy      = L.Currency_ISO;
png_path = fullfile(out_dir, sprintf('Fig_Sector_Load_And_Synergy_%s.png', anch_tag));

fig = IGW_UI_Style('figure_iso', 'A3_landscape', 'Name', ...
    sprintf('Sector Load, Utilization Bottlenecks & Topkis Synergy (%s)', Params.Profile_ID));
set(fig, 'Color', [1, 1, 1]);

% Palette (colorblind-safe Okabe-Ito / Treasury Navy-Teal-Amber-Crimson harmony):
c_worse = [0.78, 0.16, 0.16]; % Crimson: Doing Less / Worse
c_ss0   = [0.45, 0.49, 0.54]; % Slate: SS0 LTFM Drift
c_ss2   = [0.07, 0.45, 0.68]; % Cerulean: SS2 Core Compact
c_civic = [0.05, 0.58, 0.42]; % Emerald Teal: SS2 + Civic Compact
c_navy  = [0.09, 0.15, 0.24]; % Header Navy
c_amber = [0.85, 0.48, 0.06]; % Synergy Amber-Gold

% Title banner across top of A3 canvas (zero forced macOS .ttc FontName overrides):
ax_hdr = axes('Parent', fig, 'Position', [0.03, 0.945, 0.94, 0.045], 'Visible', 'off');
xlim(ax_hdr, [0, 1]); ylim(ax_hdr, [0, 1]);
text(ax_hdr, 0.50, 0.68, sprintf( ...
    '5-Sector Capacity, Utilization Bottlenecks, Topkis Synergy & Thirlwall BoP (%s | %s)', ...
    Params.Profile_ID, ccy), ...
    'Interpreter', 'none', 'HorizontalAlignment', 'center', ...
    'FontSize', 13.5, 'FontWeight', 'bold', 'Color', c_navy);
text(ax_hdr, 0.50, 0.14, ...
    'Testing "Does Government Doing Less/Worse Help Business?": 5-Sector Absolute vs. Relative Stack, Topkis Cross-Sector Wedges, Queueing Poles & BoP Ceiling', ...
    'Interpreter', 'none', 'HorizontalAlignment', 'center', ...
    'FontSize', 9.2, 'Color', [0.28, 0.33, 0.40]);

T45A   = L.Table45A_RelVsAbs;
T45B   = L.Table45B_TopkisWedges;
T45C   = L.Table45C_Bottlenecks;
cols_4 = {c_worse; c_ss0; c_ss2; c_civic};

%% =========================================================================
%  PANEL A (TOP-LEFT): ALL-5-SECTOR ABSOLUTE OUTPUT STACK vs. RELATIVE SHARE
%% =========================================================================
axA = axes('Parent', fig, 'Position', [0.055, 0.620, 0.365, 0.295]);
hold(axA, 'on'); box(axA, 'on'); grid(axA, 'on');
set(axA, 'FontSize', 8.2, 'GridAlpha', 0.22);

M_CL   = L.Metrics_ClosedLoop;
Eq_CL  = L.Eq_ClosedLoop;
Stack_5x7 = zeros(5, 7);
RelSh_5x1 = zeros(5, 1);

% Col 1 = Year-0 Baseline (from SS0_LTFM_Drift at t = 1):
eq0 = Eq_CL{2};
s4a_rem_0  = eq0.Y_S4A_Rem_Regret_t(1);
s4a_cap_0  = max(0.0, eq0.Y_Sector_SNA_Tx6(1, 4) - s4a_rem_0);
s4b_eff_0  = eq0.Y_S4B_Effective_Cap_BCurr_t(1);
s4b_wste_0 = max(0.0, eq0.Y_Sector_SNA_Tx6(1, 5) - s4b_eff_0);
Stack_5x7(1, :) = [M_CL.Y_S1_TxR(1, 2), M_CL.Y_S2_ExDC_TxR(1, 2), M_CL.Y_S3_ExDC_TxR(1, 2), ...
                   s4a_cap_0, s4b_eff_0, s4a_rem_0 + s4b_wste_0, eq0.Y_Sector_SNA_Tx6(1, 6)];
RelSh_5x1(1)    = M_CL.Priv_Share_SNA_Pct_TxR(1, 2);

% Cols 2..5 = Horizon (Year 60) across the 4 canonical regimes:
for r = 1:4
    eq_r = Eq_CL{r};
    s4a_rem_r  = eq_r.Y_S4A_Rem_Regret_t(end);
    s4a_cap_r  = max(0.0, eq_r.Y_Sector_SNA_Tx6(end, 4) - s4a_rem_r);
    s4b_eff_r  = eq_r.Y_S4B_Effective_Cap_BCurr_t(end);
    s4b_wste_r = max(0.0, eq_r.Y_Sector_SNA_Tx6(end, 5) - s4b_eff_r);
    Stack_5x7(r + 1, :) = [M_CL.Y_S1_TxR(end, r), M_CL.Y_S2_ExDC_TxR(end, r), M_CL.Y_S3_ExDC_TxR(end, r), ...
                           s4a_cap_r, s4b_eff_r, s4a_rem_r + s4b_wste_r, eq_r.Y_Sector_SNA_Tx6(end, 6)];
    RelSh_5x1(r + 1)    = M_CL.Priv_Share_SNA_Pct_TxR(end, r);
end

sec_cols = [ ...
    0.20, 0.56, 0.34; ... % 1. S1 Primary (Forest Green)
    0.05, 0.50, 0.74; ... % 2. S2 Productive Tradables (Bright Cerulean)
    0.58, 0.74, 0.86; ... % 3. S3 Market Non-Tradables (Soft Sky)
    0.46, 0.28, 0.64; ... % 4. S4A Capacitating Care/Ed (Purple)
    0.90, 0.60, 0.12; ... % 5. S4B Effective Trunk Cap (Amber)
    0.80, 0.20, 0.20; ... % 6. S4A+S4B Reactive & Break-Fix Waste (Crimson)
    0.34, 0.38, 0.44];    % 7. S5 Defence (Charcoal)

x_A    = (1:5)';
bw_A   = 0.56;
cum_lo = zeros(5, 1);
h_sec  = zeros(7, 1);
for s_i = 1:7
    cum_hi = cum_lo + Stack_5x7(:, s_i);
    h_sec(s_i) = draw_vbar_band_patches(axA, x_A, cum_lo, cum_hi, bw_A, sec_cols(s_i, :), 0.72 * sec_cols(s_i, :));
    cum_lo = cum_hi;
end

% Heavy horizontal divider ticking the Private Business subtotal (S1 + S2 + S3) on each bar:
priv_tot_5 = sum(Stack_5x7(:, 1:3), 2);
for k = 1:5
    plot(axA, [x_A(k) - 0.5*bw_A, x_A(k) + 0.5*bw_A], [priv_tot_5(k), priv_tot_5(k)], ...
        '-', 'Color', c_navy, 'LineWidth', 2.0);
end

% Closed-form upper headroom so 7-row northwest legend clears Bars 1..2 + 2-line Priv labels:
bar12_max = max(cum_lo(1:2));
tot_A_max = max(max(cum_lo) * 1.28, bar12_max / 0.36);
xlim(axA, [0.40, 5.60]);
ylim(axA, [0, tot_A_max]);
cat_A = {'Yr 0 Base', 'Doing Worse', 'SS0 Drift', 'SS2 Core', 'SS2+Civic'};
set(axA, 'XTick', x_A, 'XTickLabel', cat_A);

for k = 1:5
    lbl_cell_k = {sprintf('Priv %.0fB', priv_tot_5(k)); sprintf('(%.1f%% SNA)', RelSh_5x1(k))};
    text(axA, x_A(k), cum_lo(k) + 0.015 * tot_A_max, lbl_cell_k, ...
        'Interpreter', 'none', 'FontSize', 6.9, 'FontWeight', 'bold', 'Color', c_navy, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
end

ylabel(axA, sprintf('Real Domestic Output by Sector (%s B/yr, Closed-Loop)', ccy), ...
    'Interpreter', 'none', 'FontSize', 8.2, 'FontWeight', 'bold');
title(axA, 'A. All-5-Sector Output Stack: Relative Share vs. Absolute Scale', ...
    'Interpreter', 'none', 'FontSize', 9.6, 'FontWeight', 'bold', 'Color', c_navy);

lgA = legend(axA, h_sec, { ...
    'S1 Primary Tradables', ...
    'S2 Weightless/Mfg Tradables (ex-DC)', ...
    'S3 Market Non-Tradables (ex-DC)', ...
    'S4A Capacitating Ed/Health/Civic', ...
    'S4B Effective Physical Trunk Cap', ...
    'S4A+S4B Crisis & Break-Fix Waste', ...
    'S5 Sovereign Defence'}, 'Location', 'northwest');
set(lgA, 'FontSize', 6.6, 'Box', 'on');
IGW_UI_Style('legend_alpha', lgA, 0.92);

%% =========================================================================
%  PANEL B (TOP-RIGHT): TOPKIS CROSS-SECTOR SYNERGY WEDGES (CLIP-FREE LEFT)
%% =========================================================================
axB = axes('Parent', fig, 'Position', [0.585, 0.620, 0.380, 0.295]);
hold(axB, 'on'); box(axB, 'on'); grid(axB, 'on');
set(axB, 'FontSize', 7.8, 'GridAlpha', 0.22);

idx_B = [1, 2, 3, 4, 5, 6, 7, 8, 10, 11];
nB    = numel(idx_B);
v_ol  = T45B.dY_Priv_ExDC_End_OL_BCurr(idx_B);
v_cl  = T45B.dY_Priv_ExDC_End_CL_BCurr(idx_B);
y_pos = (nB:-1:1)';

lbl_B = { ...
    'W0: Doing Worse vs. SS0 (Austerity)'; ...
    'W1: [Iso] Human Cap + z_h Rotation'; ...
    'W2: [Iso] Clean Exergy & 2-Node Grid'; ...
    'W3: [Iso] Grassroots Civic Co-Prod'; ...
    'W4: [Iso] Public Grid/Trunk Steward'; ...
    'W5: * Synergy: HC/z_h x Clean Exergy'; ...
    'W6: * Synergy: Stewardship x Core'; ...
    'W7: * Synergy: Civic x Full Stack'; ...
    'Sum Supermodular Synergy (W5..W7)'; ...
    'TOTAL Coupled Business Lift (D1234)'};

bh = 0.34;
draw_hbar_patches(axB, y_pos + 0.18, v_ol, bh, [0.70, 0.77, 0.85], [0.40, 0.48, 0.58]);
cl_colors = repmat(c_ss2, nB, 1);
cl_colors(1, :)   = c_worse;
cl_colors(6:9, :) = repmat(c_amber, 4, 1);
cl_colors(10, :)  = c_civic;
for i = 1:nB
    draw_hbar_patches(axB, y_pos(i) - 0.18, v_cl(i), bh, cl_colors(i, :), 0.7 * cl_colors(i, :));
end
plot(axB, [0, 0], [0.3, nB + 0.7], '-', 'Color', c_navy, 'LineWidth', 1.1);

% Ensure mid-rows (W3..Sum Synergy) leave open pocket on the right for the 5-color legend:
mid_max_B = max([v_ol(4:9); v_cl(4:9); 10.0]);
v_max_B   = max([max([v_ol; v_cl; 12.0]) * 1.24; mid_max_B * 3.10]);
v_min_B   = min([min([v_ol; v_cl]) * 2.15; -0.34 * v_max_B]);
xlim(axB, [v_min_B, v_max_B]);
ylim(axB, [0.35, nB + 0.65]);
set(axB, 'YTick', flipud(y_pos), 'YTickLabel', flipud(lbl_B));

span_B = v_max_B - v_min_B;
for i = 1:nB
    val_i = v_cl(i);
    if val_i >= 0
        x_t = max(val_i, v_ol(i)) + 0.014 * span_B;
        al  = 'left';
    else
        x_t = min(val_i, v_ol(i)) - 0.014 * span_B;
        al  = 'right';
    end
    text(axB, x_t, y_pos(i), sprintf('%+.1fB', val_i), ...
        'Interpreter', 'none', 'FontSize', 7.3, 'FontWeight', 'bold', 'Color', cl_colors(i, :), ...
        'HorizontalAlignment', al, 'VerticalAlignment', 'middle');
end

% Virtual legend axis docked in the empty mid-right pocket (between W2 above and TOTAL below):
axB_leg = axes('Parent', fig, 'Position', [0.745, 0.666, 0.215, 0.155], 'Visible', 'off');
hold(axB_leg, 'on'); xlim(axB_leg, [0, 1]); ylim(axB_leg, [0, 1]);
legB_cols = [[0.70, 0.77, 0.85]; c_worse; c_ss2; c_amber; c_civic];
legB_edge = [[0.40, 0.48, 0.58]; 0.7*c_worse; 0.7*c_ss2; 0.7*c_amber; 0.7*c_civic];
h_legB = zeros(5, 1);
for k = 1:5
    h_legB(k) = patch(axB_leg, [NaN, NaN, NaN], [NaN, NaN, NaN], legB_cols(k, :), ...
        'EdgeColor', legB_edge(k, :), 'LineWidth', 0.7);
end
lgB = legend(axB_leg, h_legB, { ...
    'Open-Loop (Top Bar: Fixed Spread)', ...
    'CL Austerity Drag (W0: Doing Worse)', ...
    'CL Isolated Policy Dials (W1..W4)', ...
    'CL Topkis Synergy Wedges (W5..W7)', ...
    'CL Full Coupled Lift (TOTAL = SS2+)'}, 'Location', 'east');
set(lgB, 'FontSize', 6.6, 'Box', 'on', 'Visible', 'on');
IGW_UI_Style('legend_alpha', lgB, 0.92);

xlabel(axB, sprintf('Horizon Private Output Wedge dY_Priv_exDC (%s B/yr)', ccy), ...
    'Interpreter', 'none', 'FontSize', 8.2, 'FontWeight', 'bold');
title(axB, 'B. Topkis Cross-Sector Synergy (Notice W4 Alone vs. W6 Coupled)', ...
    'Interpreter', 'none', 'FontSize', 9.6, 'FontWeight', 'bold', 'Color', c_navy);

%% =========================================================================
%  PANEL C (MID-LEFT): SECTOR UTILIZATION & BOTTLENECK TOMOGRAPHY
%% =========================================================================
axC = axes('Parent', fig, 'Position', [0.055, 0.255, 0.405, 0.290]);
hold(axC, 'on'); box(axC, 'on'); grid(axC, 'on');
set(axC, 'FontSize', 8.0, 'GridAlpha', 0.22);

B_mat = [ ...
    T45C.S4A_Reactive_Spend_Share_End_Pct'; ...
    T45C.S4B_Renewal_Backlog_End_Pct'; ...
    T45C.S4B_Emergency_BreakFix_Share_End_Pct'; ...
    100.0 - T45C.S4B_Effective_Physical_Yield_End_Pct'; ...
    T45C.HVDC_Corridor_Peak_Util_Pct'; ...
    100.0 * (T45C.Grid_Oligopoly_Markup_End' - 1.0)];

cat_C = {'S4A Reactive%', 'S4B Backlog%', 'S4B BreakFix%', 'S4B Friction%', 'HVDC Peak%', 'Grid Markup%'};
nC_cat = numel(cat_C);
x_centers = (1:nC_cat)';
offs = [-0.27, -0.09, 0.09, 0.27];
bw   = 0.165;
h_barC = zeros(4, 1);
for r = 1:4
    h_barC(r) = draw_vbar_patches(axC, x_centers + offs(r), B_mat(:, r), bw, cols_4{r}, 0.7 * cols_4{r});
end

ymax_C = max([152.0, max(max(B_mat(4:6, :))) / 0.60, max(max(B_mat(1:3, :))) / 0.55]);
xlim(axC, [0.4, nC_cat + 0.6]);
ylim(axC, [0, ymax_C]);
set(axC, 'XTick', x_centers, 'XTickLabel', cat_C);
ylabel(axC, 'Utilization Load / Reactive Bottleneck Share (%)', ...
    'Interpreter', 'none', 'FontSize', 8.2, 'FontWeight', 'bold');
title(axC, 'C. Sector Capacity Utilization & Reactive Queueing Bottlenecks', ...
    'Interpreter', 'none', 'FontSize', 9.6, 'FontWeight', 'bold', 'Color', c_navy);

lgC = legend(axC, h_barC, {'Doing Less/Worse', 'SS0 LTFM Drift', 'SS2 Core', 'SS2 + Civic'}, ...
    'Location', 'northeast');
set(lgC, 'FontSize', 7.0, 'Box', 'on');
IGW_UI_Style('legend_alpha', lgC, 0.92);

Res = L.Resilience_Bridge;
res_lines = { ...
    'Baqaee-Farhi Queueing Pressure u/(e+S):'; ...
    sprintf('  * Deferred Trunk Decay (R3): %.2f (EAD %.2f%% GDP)', Res.BaqaeeFarhi_Idx_6(3), Res.EAD_Fiscal_Total_6(3)); ...
    sprintf('  * SS0 Status-Quo Drift (R1): %.2f (EAD %.2f%% GDP)', Res.BaqaeeFarhi_Idx_6(1), Res.EAD_Fiscal_Total_6(1)); ...
    sprintf('  * SS2 Full Compact (R6):     %.2f (EAD %.2f%% GDP)', Res.BaqaeeFarhi_Idx_6(6), Res.EAD_Fiscal_Total_6(6)); ...
    sprintf('2nd-Law Exergy Mult: %.2fx (Worse) -> %.2fx (SS2)', ...
        T45C.SecondLaw_Exergy_Gain_Mult_End(1), T45C.SecondLaw_Exergy_Gain_Mult_End(4))};
text(axC, 0.52, 0.975 * ymax_C, res_lines, 'Interpreter', 'none', 'FontSize', 6.8, 'Color', c_navy, ...
    'VerticalAlignment', 'top', 'BackgroundColor', [0.96, 0.97, 0.99], 'EdgeColor', [0.72, 0.78, 0.86], 'Margin', 3.5);

%% =========================================================================
%  PANEL D (MID-RIGHT): THIRLWALL BoP CEILING (g_B vs g_Y) & 5-CHANNEL FX LOAD
%% =========================================================================
axD = axes('Parent', fig, 'Position', [0.525, 0.255, 0.440, 0.290]);
hold(axD, 'on'); box(axD, 'on'); grid(axD, 'on');
set(axD, 'FontSize', 8.0, 'GridAlpha', 0.22);

% Six distinct Closed-Loop Thirlwall scenarios (no duplicate phi_DC=0 bars):
%   1. Doing Worse ('coalition_2024')
%   2. SS0 Drift   (S1_SS0_LTFM)
%   3. SS0+3% Def  (S2_SS0_Defence_3pct)
%   4. SS2 DC=0    (S4_SS2_DC_Unbacked_00)
%   5. SS2 DC=1    (S5_SS2_DC_Conditional_11)
%   6. SS2+3% Def  (S6_SS2_Defence_3pct)
BoP = L.Thirlwall_ClosedLoop;
TT  = BoP.ThirlwallTable;
P_b = BoP.Paths;

eq_w   = Eq_CL{1};
xw_end = eq_w.Exports_BCurr_t(end);
mw_5   = [eq_w.Fossil_Import_BCurr_t(end), eq_w.Base_NonEnergy_Imp_BCurr_t(end), ...
          eq_w.DC_HW_Import_BCurr_t(end),  eq_w.Def_Imports_BCurr_t(end), eq_w.NDC_Outflow_BCurr_t(end)];

bop_ids = {'S1_SS0_LTFM', 'S2_SS0_Defence_3pct', 'S4_SS2_DC_Unbacked_00', ...
           'S5_SS2_DC_Conditional_11', 'S6_SS2_Defence_3pct'};
X_end_6  = zeros(6, 1);
M5_end_6 = zeros(6, 5);
gB_6     = zeros(6, 1);
gY_6     = zeros(6, 1);

X_end_6(1)     = xw_end;
M5_end_6(1, :) = mw_5;
gB_6(1)        = T45A.Thirlwall_Ceiling_gB_CL_PctYr(1);
gY_6(1)        = T45A.CAGR_gY_CL_PctYr(1);

for k = 1:5
    sid = bop_ids{k};
    pk  = P_b.(sid);
    X_end_6(k + 1)     = pk.Exports_t(end);
    M5_end_6(k + 1, :) = pk.Imports_5Ch_Tx5(end, :);
    row_idx            = find(strcmp(TT.Scenario_ID, sid), 1);
    gB_6(k + 1)        = TT.gB_60_Pct(row_idx);
    gY_6(k + 1)        = TT.gY_60_Pct(row_idx);
end

xD   = (1:6)';
bw_D = 0.28;
hX_D = draw_vbar_patches(axD, xD - 0.16, X_end_6, bw_D, c_civic, 0.7 * c_civic);

imp_cols = [ ...
    0.28, 0.24, 0.22; ... % Fossil Fuel FX (Dark Soot)
    0.55, 0.65, 0.76; ... % Base Non-Energy Imports (Steel Blue)
    0.86, 0.44, 0.12; ... % Datacenter GPU/Profit FX Leak (Orange)
    0.64, 0.18, 0.24; ... % Defence Platform FX (Burgundy)
    0.45, 0.62, 0.32];    % Paris NDC Offshore FX (Olive)

cum_m_lo = zeros(6, 1);
hM_D     = zeros(5, 1);
for ch = 1:5
    cum_m_hi = cum_m_lo - M5_end_6(:, ch);
    hM_D(ch) = draw_vbar_band_patches(axD, xD + 0.16, cum_m_hi, cum_m_lo, bw_D, imp_cols(ch, :), 0.72 * imp_cols(ch, :));
    cum_m_lo = cum_m_hi;
end
plot(axD, [0.4, 6.6], [0, 0], '-', 'Color', c_navy, 'LineWidth', 1.1);

TB_end_6 = X_end_6 + cum_m_lo;
hTB_D = plot(axD, xD, TB_end_6, 'd-', 'Color', c_navy, 'MarkerFaceColor', [1, 0.88, 0.25], 'MarkerSize', 6, 'LineWidth', 1.6);

% Split-legend bounds: 2-row northwest legend clears Bars 1..3 exports; 4-row southwest legend clears Bars 1..3 imports:
bar13_exp_max = max(X_end_6(1:3));
y_hi_D        = max(max(X_end_6) * 1.38, bar13_exp_max / 0.45);
bar13_imp_min = min([cum_m_lo(1:3); TB_end_6(1:3)]);
y_lo_D        = min(min(cum_m_lo) * 1.24, (bar13_imp_min - 0.41 * y_hi_D) / 0.59);
xlim(axD, [0.40, 6.60]);
ylim(axD, [y_lo_D, y_hi_D]);

cat_D = {'Doing Worse', 'SS0 Drift', 'SS0+3% Def', 'SS2 DC=0', 'SS2 DC=1', 'SS2+3% Def'};
set(axD, 'XTick', xD, 'XTickLabel', cat_D);

for k = 1:6
    if gB_6(k) < 0
        gb_col = c_worse;
    else
        gb_col = c_navy;
    end
    gb_lines = {sprintf('g_B %+.2f%%', gB_6(k)); sprintf('(g_Y %+.2f%%)', gY_6(k))};
    text(axD, xD(k), max(X_end_6(k), 0) + 0.022 * (y_hi_D - y_lo_D), gb_lines, ...
        'Interpreter', 'none', 'FontSize', 6.8, 'FontWeight', 'bold', 'Color', gb_col, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
end

ylabel(axD, sprintf('Horizon Exports (+) vs. 5-Ch Imports (-) [%s B/yr]', ccy), ...
    'Interpreter', 'none', 'FontSize', 8.2, 'FontWeight', 'bold');
title(axD, 'D. Domestic vs. International Thirlwall Ceiling (g_B) & DC/Defence FX Load', ...
    'Interpreter', 'none', 'FontSize', 9.6, 'FontWeight', 'bold', 'Color', c_navy);

% Upper-left legend on primary axD: Exports (+) & Net Trade Balance (X - M)
lgD_top = legend(axD, [hX_D; hTB_D], { ...
    'Total Exports (S1 + S2 + DC)', ...
    'Net Trade Balance (X - M)'}, 'Location', 'northwest');
set(lgD_top, 'FontSize', 6.6, 'Box', 'on');
IGW_UI_Style('legend_alpha', lgD_top, 0.92);

% Virtual overlay axis for lower-left legend: 4 Import FX Channels (-)
axD_leg = axes('Parent', fig, 'Position', get(axD, 'Position'), 'Visible', 'off');
hold(axD_leg, 'on'); xlim(axD_leg, [0, 1]); ylim(axD_leg, [0, 1]);
hM_vir = zeros(4, 1);
for ch = 1:4
    hM_vir(ch) = patch(axD_leg, [NaN, NaN, NaN], [NaN, NaN, NaN], imp_cols(ch, :), ...
        'EdgeColor', 0.72 * imp_cols(ch, :), 'LineWidth', 0.6);
end
lgD_bot = legend(axD_leg, hM_vir, { ...
    'Import: Fossil Fuel FX', ...
    'Import: Base Non-Energy', ...
    'Import: Datacenter HW/Profit', ...
    'Import: Defence Platforms (S5)'}, 'Location', 'southwest');
set(lgD_bot, 'FontSize', 6.6, 'Box', 'on', 'Visible', 'on');
IGW_UI_Style('legend_alpha', lgD_bot, 0.92);

%% =========================================================================
%  BOTTOM STRIP: EXECUTIVE SECTOR LOAD, BOTTLENECK & SYNERGY ROSTER
%% =========================================================================
axT = axes('Parent', fig, 'Position', [0.030, 0.020, 0.940, 0.175], 'Visible', 'off');
xlim(axT, [0, 1]); ylim(axT, [0, 1]);
hold(axT, 'on');

col_x = [0.000, 0.195, 0.305, 0.425, 0.525, 0.655, 0.760, 1.000];
hdrs  = { ...
    'REGIME / TOPKIS AUDIT ROW', ...
    'REL. PRIV % SNA', ...
    sprintf('ABS. Y_PRIV (%s)', ccy), ...
    sprintf('S2 TRAD (%s)', ccy), ...
    'THIRLWALL g_B', ...
    'S4B PHYS YIELD', ...
    'PRIMARY BOTTLENECK / SYNERGY FINDING'};

nRows = 5;
y_top = 0.98;
row_h = 0.96 / (nRows + 1);

patch(axT, [0, 1, 1, 0], [y_top - row_h, y_top - row_h, y_top, y_top], c_navy, 'EdgeColor', 'none');
for c = 1:numel(hdrs)
    text(axT, col_x(c) + 0.006, y_top - 0.5 * row_h, hdrs{c}, ...
        'Interpreter', 'none', 'FontSize', 7.3, 'FontWeight', 'bold', ...
        'Color', [1, 1, 1], 'VerticalAlignment', 'middle');
end

net_jobs_60 = L.JobCreation_Bridge.Table28_HandOff.Net_New_Dom_Jobs_kFTE(end);
syn_sh_cl   = 100.0 * T45B.dY_Priv_ExDC_End_CL_BCurr(10) / max(1e-12, T45B.dY_Priv_ExDC_End_CL_BCurr(11));

rows_cell = { ...
    '1. Doing Less/Worse (Austerity)', ...
        sprintf('%.1f%% (%.1f%% L)', T45A.Rel_PrivShare_SNA_End_CL_Pct(1), T45A.Rel_PrivShare_PaidLabor_End_Pct(1)), ...
        sprintf('%.1fB -> %.1fB', T45A.Abs_Y_Priv_ExDC_Yr0_BCurr(1), T45A.Abs_Y_Priv_ExDC_End_CL_BCurr(1)), ...
        sprintf('%.1fB/yr', T45A.Abs_Y_S2_Tradable_End_CL_BCurr(1)), ...
        sprintf('%+.2f%% (NFA %.0f%%)', T45A.Thirlwall_Ceiling_gB_CL_PctYr(1), T45A.NFA_End_PctGDP(1)), ...
        sprintf('%.1f%% (%.0f%% BF)', T45C.S4B_Effective_Physical_Yield_End_Pct(1), T45C.S4B_Emergency_BreakFix_Share_End_Pct(1)), ...
        sprintf('Crisis lock + break-fix + %.2f%% yield cut Y_Priv %+.1fB vs SS0', T45A.Sovereign_Yield_End_Pct(1), T45B.dY_Priv_ExDC_End_CL_BCurr(1)); ...
    '2. SS0 Status-Quo LTFM Drift', ...
        sprintf('%.1f%% (%.1f%% L)', T45A.Rel_PrivShare_SNA_End_CL_Pct(2), T45A.Rel_PrivShare_PaidLabor_End_Pct(2)), ...
        sprintf('%.1fB -> %.1fB', T45A.Abs_Y_Priv_ExDC_Yr0_BCurr(2), T45A.Abs_Y_Priv_ExDC_End_CL_BCurr(2)), ...
        sprintf('%.1fB/yr', T45A.Abs_Y_S2_Tradable_End_CL_BCurr(2)), ...
        sprintf('%+.2f%% (NFA %.0f%%)', T45A.Thirlwall_Ceiling_gB_CL_PctYr(2), T45A.NFA_End_PctGDP(2)), ...
        sprintf('%.1f%% (%.0f%% BF)', T45C.S4B_Effective_Physical_Yield_End_Pct(2), T45C.S4B_Emergency_BreakFix_Share_End_Pct(2)), ...
        sprintf('z_l rent capture, fossil FX & %.1f%% S4B backlog cap g_B < 0', T45C.S4B_Renewal_Backlog_End_Pct(2)); ...
    '3. SS2 Core Compact (HC+Ex+S4B)', ...
        sprintf('%.1f%% (%.1f%% L)', T45A.Rel_PrivShare_SNA_End_CL_Pct(3), T45A.Rel_PrivShare_PaidLabor_End_Pct(3)), ...
        sprintf('%.1fB -> %.1fB', T45A.Abs_Y_Priv_ExDC_Yr0_BCurr(3), T45A.Abs_Y_Priv_ExDC_End_CL_BCurr(3)), ...
        sprintf('%.1fB/yr', T45A.Abs_Y_S2_Tradable_End_CL_BCurr(3)), ...
        sprintf('%+.2f%% (NFA %+.0f%%)', T45A.Thirlwall_Ceiling_gB_CL_PctYr(3), T45A.NFA_End_PctGDP(3)), ...
        sprintf('%.1f%% (%.0f%% BF)', T45C.S4B_Effective_Physical_Yield_End_Pct(3), T45C.S4B_Emergency_BreakFix_Share_End_Pct(3)), ...
        sprintf('Frees %.0f kFTE from S4A crisis; M_olig %.2f, Exergy %.2fx', T45C.S4A_Released_To_Cap_And_S2_kFTE(3), T45C.Grid_Oligopoly_Markup_End(3), T45C.SecondLaw_Exergy_Gain_Mult_End(3)); ...
    '4. SS2 + Civic Co-Production', ...
        sprintf('%.1f%% (%.1f%% L)', T45A.Rel_PrivShare_SNA_End_CL_Pct(4), T45A.Rel_PrivShare_PaidLabor_End_Pct(4)), ...
        sprintf('%.1fB -> %.1fB', T45A.Abs_Y_Priv_ExDC_Yr0_BCurr(4), T45A.Abs_Y_Priv_ExDC_End_CL_BCurr(4)), ...
        sprintf('%.1fB/yr', T45A.Abs_Y_S2_Tradable_End_CL_BCurr(4)), ...
        sprintf('%+.2f%% (NFA %+.0f%%)', T45A.Thirlwall_Ceiling_gB_CL_PctYr(4), T45A.NFA_End_PctGDP(4)), ...
        sprintf('%.1f%% (%.0f%% BF)', T45C.S4B_Effective_Physical_Yield_End_Pct(4), T45C.S4B_Emergency_BreakFix_Share_End_Pct(4)), ...
        sprintf('%.2fx Y_Priv vs Worse; %.1fx S2 tradables & %+.0f kFTE jobs', T45A.Abs_Y_Priv_ExDC_End_CL_BCurr(4)/max(1e-9,T45A.Abs_Y_Priv_ExDC_End_CL_BCurr(1)), T45A.Abs_Y_S2_Tradable_End_CL_BCurr(4)/max(1e-9,T45A.Abs_Y_S2_Tradable_End_CL_BCurr(1)), net_jobs_60); ...
    '5. * Topkis + Thirlwall Closure', ...
        sprintf('+%4.1f pp vs Worse', T45A.Rel_PrivShare_SNA_End_CL_Pct(4) - T45A.Rel_PrivShare_SNA_End_CL_Pct(1)), ...
        sprintf('%+.1fB Coupled', T45B.dY_Priv_ExDC_End_CL_BCurr(11)), ...
        sprintf('%+.1fB S2 Lift', T45B.dY_S2_Tradable_End_CL_BCurr(11)), ...
        sprintf('%+.2f%%/yr dg_B', T45B.dgB_ThirlwallCeiling_CL_PctYr(11)), ...
        sprintf('W4 %+.1f -> W6 %+.1fB', T45B.dY_Priv_ExDC_End_CL_BCurr(5), T45B.dY_Priv_ExDC_End_CL_BCurr(7)), ...
        sprintf('Iso %+.1fB + Wedges %+.1fB (%.1f%%) | BoP Amp %+.1fB', T45B.dY_Priv_ExDC_End_CL_BCurr(9), T45B.dY_Priv_ExDC_End_CL_BCurr(10), syn_sh_cl, T45B.Thirlwall_BoP_Amplification_BCurr(11))};

row_tcols = {c_worse; [0.25, 0.29, 0.34]; c_ss2; c_civic; [0.58, 0.32, 0.02]};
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
            'Interpreter', 'none', 'FontSize', 7.1, 'FontWeight', fw, ...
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
%  VECTORIZED GRAPHICS HELPERS (OCTAVE & MATLAB IDENTICAL)
%% =========================================================================
function h = draw_hbar_patches(ax, y_c, vals, bar_h, face_col, edge_col)
y_c  = y_c(:)';
vals = vals(:)';
n    = numel(vals);
X    = [zeros(1, n); vals; vals; zeros(1, n)];
Y    = [y_c - 0.5*bar_h; y_c - 0.5*bar_h; y_c + 0.5*bar_h; y_c + 0.5*bar_h];
h    = patch(ax, X, Y, face_col, 'EdgeColor', edge_col, 'LineWidth', 0.7);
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
