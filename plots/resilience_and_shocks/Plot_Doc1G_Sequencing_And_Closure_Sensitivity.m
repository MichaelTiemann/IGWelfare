function Out = Plot_Doc1G_Sequencing_And_Closure_Sensitivity(Params, Opts)
%% PLOT_DOC1G_SEQUENCING_AND_CLOSURE_SENSITIVITY (DOCUMENT 1G / 2R — MODE D)
% File: plots/resilience_and_shocks/Plot_Doc1G_Sequencing_And_Closure_Sensitivity.m
% Cross-platform (MATLAB HG2 & GNU Octave) 4-panel A3_landscape publication figure
% driven directly by Compute_Shock_Cascade_And_Ratchet_Ledger(..., Mode='D'):
%   Panel A (NW): Before-vs.-After Shock Non-Commutativity ([H, R] != 0)
%   Panel B (NE): Partial Assembly Closure Nonlinearity (ROV(alpha) vs. Linear)
%   Panel C (SW): Stochastic Parliamentary Closure Failure — ROV Retention & P10 Tail
%   Panel D (SE): Stochastic Closure Failure — Mean & P90 Terminal Debt / Ratchet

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
write_csv = isfield(Opts, 'Write_CSV') && logical(Opts.Write_CSV);

if isfield(Opts, 'Ledger42') && isstruct(Opts.Ledger42) && isfield(Opts.Ledger42, 'ModeD')
    L42 = Opts.Ledger42;
else
    L42 = Compute_Shock_Cascade_And_Ratchet_Ledger(Params, ...
        struct('Mode', 'D', 'Enable_Resilience', true, 'Enable_Tier3_Cascades', true, ...
               'Write_CSV', write_csv, 'OutputDir', OutputDir));
end

MD   = L42.ModeD;
cur  = L42.Currency_ISO;
Seq  = MD.Sequencing;
Alp  = MD.Partial_Closure;
MC   = MD.Closure_Failure;
T42  = MD.Table42;

% Extract Zero-Tier-3 columns by block directly from Table42
blk_col = T42.Analysis_Block;
zt3_col = double(T42.ZeroTier3_ROV_PV2pct_BCurr(:));
zt3_seq = zt3_col(strcmp(blk_col, 'Sequencing_NonCommutativity'));
zt3_alp = zt3_col(strcmp(blk_col, 'Partial_Closure_Alpha'));
zt3_mc  = zt3_col(strcmp(blk_col, 'Assembly_Closure_Failure_MC'));

vis_m = IGW_UI_Style('headless_vis');
fig   = IGW_UI_Style('figure_iso', 'A3_landscape', 'Visible', vis_m);

c_teal  = [0.05, 0.43, 0.35];
c_emrld = [0.14, 0.63, 0.50];
c_navy  = [0.14, 0.34, 0.62];
c_amber = [0.86, 0.53, 0.08];
c_red   = [0.78, 0.19, 0.18];
c_slate = [0.46, 0.51, 0.58];

pos_NW = [0.068, 0.555, 0.405, 0.365];
pos_NE = [0.562, 0.555, 0.400, 0.365];
pos_SW = [0.068, 0.085, 0.405, 0.365];
pos_SE = [0.562, 0.085, 0.400, 0.365];

%% ========================================================================
%  PANEL A (NW): Before-vs.-After Shock Non-Commutativity ([H, R] != 0)
%% ========================================================================
ax1 = axes('Parent', fig, 'Position', pos_NW);
vfi_active_ax(ax1);
hold(ax1, 'on');
set(ax1, 'FontName', 'Helvetica', 'FontSize', 9.0, 'Box', 'on');

nS     = numel(Seq.Enact_Year);
xs     = (1:nS)';
rov_s  = Seq.ROV_PV2_BCurr(:);
loss_s = Seq.Commutator_Loss_PV2_BCurr(:);
debt_s = Seq.Terminal_Debt_PctGDP(:);
bw     = 0.28;

for k = 1:nS
    % Retained ROV (solid teal) + Forgone Commutator Loss (pale red stacked above)
    patch(ax1, [xs(k)-bw, xs(k)+bw, xs(k)+bw, xs(k)-bw], [0, 0, rov_s(k), rov_s(k)], ...
        c_teal, 'FaceAlpha', 0.88, 'EdgeColor', c_teal * 0.7, 'LineWidth', 0.9);
    if loss_s(k) > 0.5
        patch(ax1, [xs(k)-bw, xs(k)+bw, xs(k)+bw, xs(k)-bw], ...
            [rov_s(k), rov_s(k), rov_s(k)+loss_s(k), rov_s(k)+loss_s(k)], ...
            c_red, 'FaceAlpha', 0.22, 'EdgeColor', c_red, 'LineStyle', '--', 'LineWidth', 1.1);
    end
    % Zero-Tier-3 marker
    plot(ax1, [xs(k)-bw, xs(k)+bw], [zt3_seq(k), zt3_seq(k)], '-', 'Color', c_navy, 'LineWidth', 2.0);

    % Numeric callouts
    text(ax1, xs(k), rov_s(k) * 0.50, sprintf('%.0f B\n(Debt %.0f%%)', rov_s(k), debt_s(k)), ...
        'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 7.3, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Color', [1.0, 1.0, 1.0]);
    if loss_s(k) > 0.5
        text(ax1, xs(k), rov_s(k) + 0.50 * loss_s(k), sprintf('-%.0f B\nloss', loss_s(k)), ...
            'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 7.2, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Color', c_red);
    end
end

lbl_s = cell(nS, 1);
lbl_s{1} = 'Order B (Yr 0)';
for k = 2:nS
    lbl_s{k} = sprintf('After Shk %d (Yr %d)', k - 1, round(Seq.Enact_Year(k)));
end
ymax_a = 1.24 * max(rov_s + loss_s);
set(ax1, 'XTick', xs, 'XTickLabel', lbl_s);
xlim(ax1, [0.45, nS + 0.55]);
ylim(ax1, [0.0, ymax_a]);
ylabel(ax1, sprintf('75-Yr 2%% SRTP Avoided-Damage Flow-PV (B %s)', cur), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
xlabel(ax1, 'Enactment Timing Relative to Decadal Shock Waves', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
title(ax1, sprintf('A. Before-vs.-After Shock Non-Commutativity ([H, R] != 0; %s)', Params.Profile_ID), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.2, 'FontWeight', 'bold');

ItemsA = { ...
    '-',  c_teal, 5.0, 'none', 'Retained Resilience Option Value (PV2%)'; ...
    '--', c_red,  1.6, 'none', 'Permanent Commutator Loss (Enact After Shock)'; ...
    '-',  c_navy, 2.2, 'none', 'Zero-Tier-3 Direct Evidentiary Floor'};
igw_smart_incanvas_legend(ax1, ItemsA, struct('PreferLocs', {{'northeast', 'northwest'}}, 'FontSize', 6.8));
grid(ax1, 'on');

%% ========================================================================
%  PANEL B (NE): Partial Assembly Closure Nonlinearity (ROV(alpha) vs Linear)
%% ========================================================================
ax2 = axes('Parent', fig, 'Position', pos_NE);
vfi_active_ax(ax2);
hold(ax2, 'on');
set(ax2, 'FontName', 'Helvetica', 'FontSize', 9.0, 'Box', 'on');

a_pct  = 100.0 * Alp.Alpha(:);
rov_a  = Alp.ROV_PV2_BCurr(:);
lin_a  = Alp.Linear_Ref_PV2_BCurr(:);
debt_a = Alp.Terminal_Debt_PctGDP(:);

fill(ax2, [a_pct; flipud(a_pct)], [rov_a; flipud(lin_a)], c_emrld, 'FaceAlpha', 0.18, 'EdgeColor', 'none');
plot(ax2, a_pct, lin_a,   '--', 'Color', c_slate, 'LineWidth', 1.8);
plot(ax2, a_pct, rov_a,   '-o', 'Color', c_teal,  'LineWidth', 2.7, 'MarkerSize', 6.0, 'MarkerFaceColor', c_teal);
plot(ax2, a_pct, zt3_alp, '-.s','Color', c_navy,  'LineWidth', 2.1, 'MarkerSize', 5.0, 'MarkerFaceColor', c_navy);

% Highlight 50% closure concavity wedge
idx50 = find(abs(Alp.Alpha - 0.50) < 1e-6, 1);
if ~isempty(idx50)
    w50 = rov_a(idx50) - lin_a(idx50);
    text(ax2, 50.0, rov_a(idx50) + 0.06 * max(rov_a), ...
        sprintf('50%% Closure: %.0f B (%+.0f B vs linear)\nDebt: %.0f%% GDP', rov_a(idx50), w50, debt_a(idx50)), ...
        'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 7.3, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'Color', c_teal);
end

xlim(ax2, [0.0, 100.0]);
ylim(ax2, [0.0, 1.24 * max(rov_a)]);
xlabel(ax2, 'Assembly Policy Closure Share alpha (% of SS0 -> SS2 Compact)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(ax2, sprintf('75-Yr 2%% SRTP Option Value (B %s)', cur), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
title(ax2, 'B. Partial Closure Nonlinearity: Queueing-Pole Relief vs. Debt Compression', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.2, 'FontWeight', 'bold');

ItemsB = { ...
    '-',  c_teal,  2.7, 'o',    'Actual Full Tier-3 ROV(alpha)'; ...
    '--', c_slate, 1.8, 'none', 'Linear Scaling Benchmark (alpha * ROV(1))'; ...
    '-.', c_navy,  2.1, 's',    'Zero-Tier-3 Evidentiary Floor'};
igw_smart_incanvas_legend(ax2, ItemsB, struct('PreferLocs', {{'northwest', 'southeast'}}, 'FontSize', 6.8));
grid(ax2, 'on');

%% ========================================================================
%  PANEL C (SW): Stochastic Parliamentary Closure Failure — ROV & P10 Tail
%% ========================================================================
ax3 = axes('Parent', fig, 'Position', pos_SW);
vfi_active_ax(ax3);
hold(ax3, 'on');
set(ax3, 'FontName', 'Helvetica', 'FontSize', 9.0, 'Box', 'on');

pf_pct  = 100.0 * MC.P_Fail(:);
rov_m   = MC.Mean_ROV_PV2_BCurr(:);
rov_p10 = MC.P10_ROV_PV2_BCurr(:);

fill(ax3, [pf_pct; flipud(pf_pct)], [rov_m; flipud(rov_p10)], c_amber, 'FaceAlpha', 0.22, 'EdgeColor', 'none');
plot(ax3, pf_pct, rov_m,   '-o', 'Color', c_teal,  'LineWidth', 2.7, 'MarkerSize', 6.0, 'MarkerFaceColor', c_teal);
plot(ax3, pf_pct, rov_p10, '--d','Color', c_red,   'LineWidth', 2.1, 'MarkerSize', 5.2, 'MarkerFaceColor', c_red);
plot(ax3, pf_pct, zt3_mc,  '-.s','Color', c_navy,  'LineWidth', 2.0, 'MarkerSize', 4.8, 'MarkerFaceColor', c_navy);

idx50p = find(abs(MC.P_Fail - 0.50) < 1e-6, 1);
if ~isempty(idx50p)
    text(ax3, 50.0, rov_p10(idx50p) - 0.08 * max(rov_m), ...
        sprintf('p_fail = 50%%: Mean %.0f B\nP10 Downside: %.0f B', rov_m(idx50p), rov_p10(idx50p)), ...
        'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 7.3, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'Color', c_red);
end

xlim(ax3, [0.0, 75.0]);
ylim(ax3, [0.0, 1.22 * max(rov_m)]);
xlabel(ax3, 'Per-Term Parliamentary Closure Failure Probability p_fail (% per 3-Yr Term)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(ax3, sprintf('Avoided-Damage Option Value Flow-PV (B %s)', cur), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
title(ax3, sprintf('C. Stochastic Gridlock Erosion (N = %d Portable MC Draws)', MD.MC_Draws), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.2, 'FontWeight', 'bold');

ItemsC = { ...
    '-',  c_teal, 2.7, 'o', 'Ensemble Mean ROV (Full Tier-3)'; ...
    '--', c_red,  2.1, 'd', 'P10 Downside Tail ROV (Bad Draw)'; ...
    '-.', c_navy, 2.0, 's', 'Ensemble Mean Zero-Tier-3 Floor'};
igw_smart_incanvas_legend(ax3, ItemsC, struct('PreferLocs', {{'southwest', 'northeast'}}, 'FontSize', 6.8));
grid(ax3, 'on');

%% ========================================================================
%  PANEL D (SE): Sovereign Debt & Ratchet Tail Risk Under Closure Failure
%% ========================================================================
ax4 = axes('Parent', fig, 'Position', pos_SE);
vfi_active_ax(ax4);
hold(ax4, 'on');
set(ax4, 'FontName', 'Helvetica', 'FontSize', 9.0, 'Box', 'on');

d_m   = MC.Mean_Terminal_Debt_PctGDP(:);
d_p90 = MC.P90_Terminal_Debt_PctGDP(:);
r_m   = MC.Mean_Terminal_Ratchet_PctGDP(:);
r_p90 = MC.P90_Terminal_Ratchet_PctGDP(:);

fill(ax4, [pf_pct; flipud(pf_pct)], [d_p90; flipud(d_m)], c_red,   'FaceAlpha', 0.16, 'EdgeColor', 'none');
fill(ax4, [pf_pct; flipud(pf_pct)], [r_p90; flipud(r_m)], c_amber, 'FaceAlpha', 0.22, 'EdgeColor', 'none');

plot(ax4, pf_pct, d_p90, '--^', 'Color', c_red,   'LineWidth', 2.2, 'MarkerSize', 5.2, 'MarkerFaceColor', c_red);
plot(ax4, pf_pct, d_m,   '-o',  'Color', c_red,   'LineWidth', 2.7, 'MarkerSize', 6.0, 'MarkerFaceColor', c_red);
plot(ax4, pf_pct, r_p90, ':v',  'Color', c_amber, 'LineWidth', 2.0, 'MarkerSize', 5.0, 'MarkerFaceColor', c_amber);
plot(ax4, pf_pct, r_m,   '-s',  'Color', c_amber, 'LineWidth', 2.4, 'MarkerSize', 5.4, 'MarkerFaceColor', c_amber);

% Annotate 75% gridlock endpoint
text(ax4, 73.5, d_p90(end) + 0.04 * max(d_p90), ...
    sprintf('P90 Debt: %.0f%% GDP\n(Ratchet: +%.0f pp)', d_p90(end), r_p90(end)), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 7.3, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'Color', c_red);

xlim(ax4, [0.0, 75.0]);
ylim(ax4, [0.0, 1.24 * max(d_p90)]);
xlabel(ax4, 'Per-Term Parliamentary Closure Failure Probability p_fail (% per 3-Yr Term)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(ax4, '75-Yr Terminal Sovereign Debt / Ratchet (% GDP)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.2, 'FontWeight', 'bold');
title(ax4, 'D. How Deliberative Gridlock Re-Opens the Sovereign Debt Ratchet', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 10.2, 'FontWeight', 'bold');

ItemsD = { ...
    '--', c_red,   2.2, '^', 'P90 Terminal Shocked Debt (% GDP)'; ...
    '-',  c_red,   2.7, 'o', 'Mean Terminal Shocked Debt (% GDP)'; ...
    ':',  c_amber, 2.0, 'v', 'P90 Shock-Induced Ratchet Wedge (pp GDP)'; ...
    '-',  c_amber, 2.4, 's', 'Mean Shock-Induced Ratchet Wedge (pp GDP)'};
igw_smart_incanvas_legend(ax4, ItemsD, struct('PreferLocs', {{'northwest'}}, 'FontSize', 6.8));
grid(ax4, 'on');

fig_path = fullfile(OutputDir, sprintf('Fig_Doc1G_Sequencing_And_Closure_Sensitivity_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, fig_path, 300);
if strcmpi(vis_m, 'off') && ishandle(fig), close(fig); end

Out = struct();
Out.Profile_ID         = Params.Profile_ID;
Out.Calibration_Anchor = AnchorTag;
Out.FigurePNG          = fig_path;
Out.Ledger42           = L42;
end
