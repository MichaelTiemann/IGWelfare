function Out = Plot_Doc1G_Resilience_Slack_And_Frontiers(Params, Opts)
%% PLOT_DOC1G_RESILIENCE_SLACK_AND_FRONTIERS (DOCUMENT 1G & DOCUMENT 2R)
% File: plots/resilience_and_shocks/Plot_Doc1G_Resilience_Slack_And_Frontiers.m
% Cross-platform (MATLAB HG2 & GNU Octave) 4-panel A3_landscape sans-serif dashboard
% driven strictly by Compute_Resilience_Slack_And_SDG_Ledger (Table 37) and
% Compute_Shock_Cascade_And_Ratchet_Ledger Modes A & B (Tables 38 & 39):
%   Panel A (NW): 5 Native-Unit Absorptive Slack Stocks (Degraded vs SS0 vs SS1 vs SS2) & Gate Compression
%   Panel B (NE): Expected Annual Fiscal Shock Drag — Zero-Tier-3 Floor vs Tier-3 Cascade Wedge (R1..R6)
%   Panel C (SW): Orthogonal H1-H7 Single-Impulse Fiscal + 25-Yr CBAx/ACC OCL Load (SS0 vs SS1 vs SS2)
%   Panel D (SE): Continuous Reverse Stress-Test Breaking Frontiers (AMBER & RED across H1..H9)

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

if isfield(Opts, 'Ledger37') && isstruct(Opts.Ledger37)
    L37 = Opts.Ledger37;
else
    L37 = Compute_Resilience_Slack_And_SDG_Ledger(Params, ...
        struct('Enable_Resilience', true, 'Enable_Tier3_Cascades', enable_tier3, ...
               'Write_CSV', write_csv, 'OutputDir', OutputDir));
end

if isfield(Opts, 'Ledger38_40') && isstruct(Opts.Ledger38_40) && ...
   isfield(Opts.Ledger38_40, 'ModeA') && isfield(Opts.Ledger38_40, 'ModeB')
    L38_39 = Opts.Ledger38_40;
else
    L38_39 = Compute_Shock_Cascade_And_Ratchet_Ledger(Params, ...
        struct('Mode', 'ALL', 'Enable_Resilience', true, 'Enable_Tier3_Cascades', enable_tier3, ...
               'Write_CSV', write_csv, 'OutputDir', OutputDir));
end

T38 = L38_39.Table38;
MB  = L38_39.ModeB;

%% Render 4-Panel A3 Landscape Sans-Serif Publication Figure
vis_m = IGW_UI_Style('headless_vis');
fig   = IGW_UI_Style('figure_iso', 'A3_landscape', 'Visible', vis_m);

c_teal  = [0.05, 0.43, 0.35]; % SS2 Full Compact + Taiao
c_emrld = [0.14, 0.63, 0.50]; % SS1 Foundation / Zero-Tier-3 Floor
c_navy  = [0.14, 0.34, 0.62]; % Direct Zero-Tier-3 / AMBER Band
c_amber = [0.86, 0.53, 0.08]; % SS0 Status Quo / Tier-3 Cascade Wedge
c_red   = [0.78, 0.19, 0.18]; % Degraded Offshore NDC / Deferred H7 / RED Breach
c_slate = [0.34, 0.39, 0.46];

pos_NW = [0.068, 0.560, 0.405, 0.370];
pos_NE = [0.560, 0.560, 0.400, 0.370];
pos_SW = [0.068, 0.082, 0.405, 0.375];
pos_SE = [0.565, 0.082, 0.395, 0.375];

%% ========================================================================
%  PANEL A (NW): 5 Native-Unit Absorptive Slack Stocks & Gate Compression
%% ========================================================================
ax1 = axes('Parent', fig, 'Position', pos_NW);
vfi_active_ax(ax1);
hold(ax1, 'on');
set(ax1, 'FontName', 'Helvetica', 'FontSize', 9.2, 'Box', 'on');

x5       = (1:5)';
s_deg_5  = 100.0 * min(L37.Slack_6x5(2, :), L37.Slack_6x5(3, :))';
s_ss0_5  = 100.0 * L37.Slack_6x5(1, :)';
s_ss1_5  = 100.0 * L37.Slack_6x5(4, :)';
s_ss2_5  = 100.0 * L37.Slack_6x5(6, :)';
m_ss2_5  = L37.M_Gates_6x5(6, :)';

bw = 0.18;
offs = [-1.5, -0.5, 0.5, 1.5] * bw;
S_mat = [s_deg_5, s_ss0_5, s_ss1_5, s_ss2_5];
C_a   = {c_red, c_amber, c_emrld, c_teal};

for kb = 1:4
    xc = x5 + offs(kb);
    yv = S_mat(:, kb);
    X_4x5 = [xc - 0.46*bw, xc + 0.46*bw, xc + 0.46*bw, xc - 0.46*bw]';
    Y_4x5 = [zeros(5, 1),  zeros(5, 1),  yv,           yv]';
    patch(ax1, X_4x5, Y_4x5, C_a{kb}, 'FaceAlpha', 0.88, 'EdgeColor', C_a{kb} * 0.72, 'LineWidth', 0.8);
end

lbl_gates = arrayfun(@(s, m) sprintf('%.0f%%\n(%.2fx)', s, m), s_ss2_5, m_ss2_5, 'UniformOutput', false);
text(ax1, x5 + offs(4), s_ss2_5 + 5.8, lbl_gates, 'Interpreter', 'none', ...
    'FontName', 'Helvetica', 'FontSize', 7.1, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Color', c_teal);

set(ax1, 'XTick', x5, 'XTickLabel', {'S1 Trunk', 'S2 Nature', 'S3 Care/Civic', 'S4 Autonomy', 'S5 Bal-Sheet'});
xlim(ax1, [0.40, 5.60]);
ylim(ax1, [0.0, 114.0]);
ylabel(ax1, 'Native-Unit Absorptive Slack Stock S_k (%)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.3, 'FontWeight', 'bold');
title(ax1, sprintf('A. Five Absorptive Slack Basins & SS2 Gate Damping (%s)', L37.Profile_ID), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.4, 'FontWeight', 'bold');

Items1 = { ...
    '-', c_red,   5.0, 'none', 'Degraded Floor (Offshore NDC/Pine or Deferred H7)'; ...
    '-', c_amber, 5.0, 'none', 'R1: SS0 Status Quo Baseline (Gate M_k = 1.00x)'; ...
    '-', c_emrld, 5.0, 'none', 'R4: SS1 13-Wave Incubation Target'; ...
    '-', c_teal,  5.0, 'none', 'R6: SS2 Full Compact + Taiao (Annotated Gate M_k)'};
igw_smart_incanvas_legend(ax1, Items1, struct('PreferLocs', {{'northwest'}}, 'FontSize', 6.8));
grid(ax1, 'on');

%% ========================================================================
%  PANEL B (NE): Expected Annual Fiscal Drag (Zero-Tier-3 vs Tier-3 Wedge)
%% ========================================================================
ax2 = axes('Parent', fig, 'Position', pos_NE);
vfi_active_ax(ax2);
hold(ax2, 'on');
set(ax2, 'FontName', 'Helvetica', 'FontSize', 8.9, 'Box', 'on');

% Plot bottom-to-top so R6 (SS2 Full Compact) sits at top or R1->R6 reads cleanly top-down:
ord6   = (6:-1:1)';
y6     = (1:6)';
dir6   = L37.EAD_Fiscal_Direct_6(ord6);
tot6   = L37.EAD_Fiscal_Total_6(ord6);
sdg6   = L37.SDG_Composite_6(ord6);
short6 = {
    'R6: SS2 + Taiao + Treaty';
    'R5: SS2 Exergy (No Taiao)';
    'R4: SS1 Phase-1 Foundation';
    'R3: Deferred H7 Trawl/Trunk';
    'R2: Offshore NDC + Pine';
    'R1: SS0 Status Quo Drift'
};

bh = 0.33;
X_dir_4x6 = [zeros(6, 1), dir6, dir6, zeros(6, 1)]';
Y_bar_4x6 = [y6 - bh,     y6 - bh, y6 + bh, y6 + bh]';
X_cas_4x6 = [dir6,        tot6, tot6, dir6]';

patch(ax2, X_dir_4x6, Y_bar_4x6, c_navy,  'FaceAlpha', 0.86, 'EdgeColor', c_navy * 0.72,  'LineWidth', 0.85);
patch(ax2, X_cas_4x6, Y_bar_4x6, c_amber, 'FaceAlpha', 0.86, 'EdgeColor', c_amber * 0.72, 'LineWidth', 0.85);

xmax_b = max(0.30, 1.38 * max(tot6));
lbl_b  = arrayfun(@(t, s) sprintf('%.2f%% GDP | SDG %.0f', t, s), tot6, sdg6, 'UniformOutput', false);
text(ax2, tot6 + 0.015 * xmax_b, y6, lbl_b, 'Interpreter', 'none', ...
    'FontName', 'Helvetica', 'FontSize', 7.3, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Color', [0.12, 0.18, 0.24]);

set(ax2, 'YTick', y6, 'YTickLabel', short6);
xlim(ax2, [0.0, xmax_b]);
ylim(ax2, [0.35, 6.65]);
xlabel(ax2, 'Expected Annual Shock Fiscal Outlay (% GDP / yr)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
title(ax2, 'B. Zero-Tier-3 Direct Floor vs. Tier-3 Cascade Contagion Wedge', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.4, 'FontWeight', 'bold');

Items2 = { ...
    '-', c_navy,  5.0, 'none', 'Zero-Tier-3 Evidentiary Floor (Direct Slack-Gated)'; ...
    '-', c_amber, 5.0, 'none', 'Tier-3 Ecological & Cross-System Cascade Wedge'};
igw_smart_incanvas_legend(ax2, Items2, struct('PreferLocs', {{'northeast', 'southeast'}}, 'FontSize', 6.9));
grid(ax2, 'on');

%% ========================================================================
%  PANEL C (SW): Orthogonal H1-H7 Single-Impulse Fiscal + 25-Yr OCL Load
%% ========================================================================
ax3 = axes('Parent', fig, 'Position', pos_SW);
vfi_active_ax(ax3);
hold(ax3, 'on');
set(ax3, 'FontName', 'Helvetica', 'FontSize', 9.1, 'Box', 'on');

x7      = (1:7)';
tot_pul = double(T38.Cascaded_Fiscal_PctGDP(:)) + double(T38.Induced_25Yr_OCL_PctGDP(:));
p_ss0_7 = tot_pul(1:7);
p_ss1_7 = tot_pul(8:14);
p_ss2_7 = tot_pul(15:21);

bw3   = 0.24;
offs3 = [-1.0, 0.0, 1.0] * bw3;
P_mat = [p_ss0_7, p_ss1_7, p_ss2_7];
C_c   = {c_red, c_amber, c_teal};

for kb = 1:3
    xc = x7 + offs3(kb);
    yv = P_mat(:, kb);
    X_4x7 = [xc - 0.45*bw3, xc + 0.45*bw3, xc + 0.45*bw3, xc - 0.45*bw3]';
    Y_4x7 = [zeros(7, 1),   zeros(7, 1),   yv,            yv]';
    patch(ax3, X_4x7, Y_4x7, C_c{kb}, 'FaceAlpha', 0.87, 'EdgeColor', C_c{kb} * 0.72, 'LineWidth', 0.8);
end

red_ceil_pct = 100.0 * MB.RED_Fiscal_Ceil;
plot(ax3, [0.4, 7.6], [red_ceil_pct, red_ceil_pct], '--', 'Color', c_red, 'LineWidth', 1.6);
text(ax3, 7.52, red_ceil_pct + 0.32, sprintf('RED Fiscal Ceiling (%.1f%% GDP)', red_ceil_pct), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 7.3, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'Color', c_red);

ymax_c = max(red_ceil_pct * 1.25, 1.24 * max(P_mat(:)));
set(ax3, 'XTick', x7, 'XTickLabel', {'H1 Kin', 'H2 Drght', 'H3 Bio', 'H4 Soft', 'H5 Isol', 'H6 Fin', 'H7 Trans'});
xlim(ax3, [0.40, 7.60]);
ylim(ax3, [0.0, ymax_c]);
ylabel(ax3, 'Cascaded Emergency + 25-Yr OCL (% GDP)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
title(ax3, 'C. Orthogonal H1-H7 Unit-Shock Fiscal + Actuarial OCL Impulse', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.4, 'FontWeight', 'bold');

Items3 = { ...
    '-', c_red,   5.0, 'none', 'SS0 Status Quo (High Cascade + 2.75x Break-Fix)'; ...
    '-', c_amber, 5.0, 'none', 'SS1 Phase-1 Foundation (13-Wave Incubation)'; ...
    '-', c_teal,  5.0, 'none', 'SS2 Full Compact (Damped Gates + Preventative Triage)'};
igw_smart_incanvas_legend(ax3, Items3, struct('PreferLocs', {{'northwest', 'northeast'}}, 'FontSize', 6.8));
grid(ax3, 'on');

%% ========================================================================
%  PANEL D (SE): Reverse Stress-Test Breaking Frontiers (AMBER & RED)
%% ========================================================================
ax4 = axes('Parent', fig, 'Position', pos_SE);
vfi_active_ax(ax4);
hold(ax4, 'on');
set(ax4, 'FontName', 'Helvetica', 'FontSize', 8.9, 'Box', 'on');

ord9     = (9:-1:1)';
y9       = (1:9)';
r_ss0_9  = MB.Lambda_RED_SS0(ord9);
a_ss2_9  = MB.Lambda_AMBER_SS2(ord9);
r_ss2_9  = MB.Lambda_RED_SS2(ord9);
r_zt3_9  = MB.Lambda_RED_SS2_ZT3(ord9);
gain_9   = MB.Expansion_Ratio_9(ord9);
ray_lbl9 = {
    'H9 All-Hazards';
    'H8 Climate-Bio';
    'H7 Transition';
    'H6 Financial';
    'H5 Isolation';
    'H4 Soft-Infra';
    'H3 Bio/Health';
    'H2 Drought';
    'H1 Kinetic'
};

bh9 = 0.19;
% Top bar in each row: SS2 RED frontier; lower bar: SS0 RED frontier
Y_ss2_4x9 = [y9 + 0.04, y9 + 0.04, y9 + 0.04 + 2*bh9, y9 + 0.04 + 2*bh9]';
X_ss2_4x9 = [zeros(9,1), r_ss2_9,  r_ss2_9,           zeros(9,1)]';
Y_ss0_4x9 = [y9 - 0.04 - 2*bh9, y9 - 0.04 - 2*bh9, y9 - 0.04, y9 - 0.04]';
X_ss0_4x9 = [zeros(9,1), r_ss0_9,  r_ss0_9,           zeros(9,1)]';

patch(ax4, X_ss2_4x9, Y_ss2_4x9, c_teal, 'FaceAlpha', 0.86, 'EdgeColor', c_teal * 0.72, 'LineWidth', 0.8);
patch(ax4, X_ss0_4x9, Y_ss0_4x9, c_red,  'FaceAlpha', 0.84, 'EdgeColor', c_red * 0.72,  'LineWidth', 0.8);
plot(ax4, a_ss2_9, y9 + 0.04 + bh9, 'd', 'Color', c_navy,  'MarkerFaceColor', [1, 1, 1], 'MarkerSize', 5.0, 'LineWidth', 1.3);
plot(ax4, r_zt3_9, y9 + 0.04 + bh9, 'o', 'Color', c_slate, 'MarkerFaceColor', c_emrld,   'MarkerSize', 4.6, 'LineWidth', 1.0);
plot(ax4, [1.0, 1.0], [0.3, 9.7], ':', 'Color', c_slate, 'LineWidth', 1.3);

xmax_d = max(3.5, 1.28 * max([r_ss2_9; r_zt3_9]));
x_tag  = max(r_ss2_9, r_zt3_9) + 0.02 * xmax_d;
lbl_d  = arrayfun(@(g) sprintf('%.2fx', g), gain_9, 'UniformOutput', false);
text(ax4, x_tag, y9 + 0.08, lbl_d, 'Interpreter', 'none', ...
    'FontName', 'Helvetica', 'FontSize', 7.2, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Color', c_teal);

set(ax4, 'YTick', y9, 'YTickLabel', ray_lbl9);
xlim(ax4, [0.0, xmax_d]);
ylim(ax4, [0.35, 9.75]);
xlabel(ax4, 'Shock Multiple lambda* Before Circuit-Breaker Trigger (1.0 = Benchmark)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.1, 'FontWeight', 'bold');
title(ax4, 'D. Reverse Stress-Test Breaking Frontiers (SS2 vs. SS0 Tolerance)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.4, 'FontWeight', 'bold');

Items4 = { ...
    '-',    c_teal,  5.0, 'none', 'SS2 RED Breaking Frontier (Full Tier-3 Cascades)'; ...
    '-',    c_red,   5.0, 'none', 'SS0 RED Breaking Frontier (Status Quo Drift)'; ...
    'none', c_navy,  1.3, 'd',    'SS2 AMBER Auto-Remedy Trigger'; ...
    'none', c_emrld, 1.1, 'o',    'SS2 RED Frontier (Zero-Tier-3 Floor)'};
igw_smart_incanvas_legend(ax4, Items4, struct('PreferLocs', {{'southeast', 'northeast'}}, 'FontSize', 6.7));
grid(ax4, 'on');

fig_path = fullfile(OutputDir, sprintf('Fig_Doc1G_Resilience_Slack_And_Frontiers_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, fig_path, 300);
close(fig);

Out = struct();
Out.Profile_ID         = Params.Profile_ID;
Out.Calibration_Anchor = AnchorTag;
Out.FigurePNG          = fig_path;
Out.Ledger37           = L37;
Out.Ledger38_39        = L38_39;
end
