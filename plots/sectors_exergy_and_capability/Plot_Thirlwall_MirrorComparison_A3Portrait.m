function Out = Plot_Thirlwall_MirrorComparison_A3Portrait(Params, Opts)
%% A3 PORTRAIT PRE- VS. POST-THIRLWALL REGIONAL-STACKED SYNERGY & MIRROR FIGURE
% File: plots/sectors_exergy_and_capability/Plot_Thirlwall_MirrorComparison_A3Portrait.m
% Panel A (Top, unified 2-tier x-axis):
%   - Top tier   : Paired population-weighted regional stacks (Left = Open-Loop,
%                  Right = Closed-Loop); bar height equals exact National Mean (% CE).
%   - Bottom tier: Aligned diverging closure-delta strip (w_r * Delta_ir) showing
%                  regional winners (> 0) and losers (< 0) without small multiples.
% Panel B (Bottom):
%   - 60-Year Te Kahui Waka Mirror Investments, Net Fiscal Balance, & SS0 LTFM
%     Sinkhole — Open-Loop (Dashed) vs. Closed-Loop (Solid).

if nargin < 1 || isempty(Params) || ~isfield(Params, 'Profile_ID')
    Params = Configure_Model_Params(struct('dt', 3));
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

enable_ndc = isfield(Opts, 'Enable_NDC') && logical(Opts.Enable_NDC);
M          = Compute_Thirlwall_Mirror_Overlay(Params, Opts);
L_pre      = M.L_pre;
L_post     = M.L_post;
T_ol       = M.BoP_ol.ThirlwallTable;
T_cl       = M.BoP_cl.ThirlwallTable;

OutputDir  = Resolve_IGW_OutputDir('', L_pre.Profile_ID);
AnchorTag  = L_pre.AnchorTag;
ndc_sfx    = '';
ndc_lbl    = 'Enable\_NDC = false';
if enable_ndc
    ndc_sfx = '_NDC';
    ndc_lbl = 'Enable\_NDC = true';
end

f_out = fullfile(OutputDir, sprintf('Fig_11Layer_MirrorInvestments_Thirlwall_A3Portrait_%s%s.png', AnchorTag, ndc_sfx));

% Population-weighted regional contributions [12 x 4] summing identically to National Mean:
pop_w  = L_pre.Pop_Weights(:)';                     % [1 x 4] = [Rural, Small, Large, Metro]
W_pre  = M.Pre_12x5(:, 1:4)   .* pop_w;             % [12 x 4]
W_post = M.Post_12x5(:, 1:4)  .* pop_w;             % [12 x 4]
W_del  = M.Delta_12x5(:, 1:4) .* pop_w;             % [12 x 4]

metro_lbl = strrep(L_pre.Params.Regions{end}, '_', ' ');
reg_lbls  = { ...
    sprintf('Rural (%.0f%%)', 100 * pop_w(1)), ...
    sprintf('Small (%.0f%%)', 100 * pop_w(2)), ...
    sprintf('Large (%.0f%%)', 100 * pop_w(3)), ...
    sprintf('%s (%.0f%%)', metro_lbl, 100 * pop_w(4))};

% Colorblind-safe 4-region palette (vivid = Closed-Loop, muted = Open-Loop):
reg_vivid = [ ...
    0.78, 0.36, 0.16; ... % Rural  (terracotta)
    0.88, 0.66, 0.14; ... % Small  (ochre)
    0.16, 0.56, 0.48; ... % Large  (teal)
    0.16, 0.38, 0.68];    % Metro  (cobalt)
reg_muted = 0.42 * reg_vivid + 0.58 * ones(4, 3);

fig = IGW_UI_Style('figure_iso', 'A3_portrait', ...
    'Name', sprintf('Fig_11Layer_Thirlwall_A3Portrait_%s%s', AnchorTag, ndc_sfx));
ax_ttl = axes('Parent', fig, 'Position', [0, 0, 1, 1], 'Visible', 'off', 'HitTest', 'off');
text(ax_ttl, 0.50, 0.985, sprintf('%s (%s): Regional-Stacked Pre- vs. Post-Thirlwall Synergy & Mirror Investments (%s)', ...
    strrep(L_pre.Profile_ID, '_', '\_'), strrep(AnchorTag, '_', '\_'), ndc_lbl), ...
    'Units', 'normalized', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
    'FontWeight', 'bold', 'FontSize', 12.5);

x_idx      = (1:12)';
x_pre      = x_idx - 0.20;
x_post     = x_idx + 0.20;
short_lbls = [strrep(L_pre.Layer_Codes(:), '_', ' '); {'L12 Ext BoP ToT'}];

%% ========================================================================
%  PANEL A1 (TOP, 4 ROWS): PAIRED REGIONAL-STACKED OPEN-LOOP VS. CLOSED-LOOP
%  ========================================================================
ax1a = axes('Parent', fig, 'Position', [0.08, 0.61, 0.88, 0.32]);
hold(ax1a, 'on'); grid(ax1a, 'on'); box(ax1a, 'on');

% Left stacked bars: Open-Loop weighted by Pop_Weights (bar height = exact Pre National Mean)
b_pre = bar(ax1a, x_pre, W_pre, 0.36, 'stacked');
for r = 1:4
    set(b_pre(r), 'FaceColor', reg_muted(r, :), 'EdgeColor', reg_vivid(r, :), ...
        'LineWidth', 0.7, 'HandleVisibility', 'off');
end

% Right stacked bars: Closed-Loop weighted by Pop_Weights (bar height = exact Post National Mean)
b_post = bar(ax1a, x_post, W_post, 0.36, 'stacked');
for r = 1:4
    set(b_post(r), 'FaceColor', reg_vivid(r, :), 'EdgeColor', [0.15, 0.15, 0.15], ...
        'LineWidth', 0.6, 'DisplayName', sprintf('Closed-Loop: %s', reg_lbls{r}));
end

% Legend key for Left (Open-Loop muted) vs. Right (Closed-Loop vivid)
patch(ax1a, NaN, NaN, [0.78, 0.78, 0.78], 'EdgeColor', [0.35, 0.35, 0.35], 'LineWidth', 0.8, ...
    'DisplayName', sprintf('Left Bar = Open-Loop Mean (Total %+.2f%% CE)', sum(M.Pre_12x5(:, 5))));
patch(ax1a, NaN, NaN, [0.30, 0.30, 0.30], 'EdgeColor', [0.15, 0.15, 0.15], 'LineWidth', 0.8, ...
    'DisplayName', sprintf('Right Bar = Closed-Loop Mean (Total %+.2f%% CE)', sum(M.Post_12x5(:, 5))));

% Annotate net national delta above shifted layers (vectorized text call)
del_nat = M.Delta_12x5(:, 5);
nz_mask = abs(del_nat) >= 0.005;
x_ann   = x_idx(nz_mask) + 0.20;
y_ann   = max(sum(max(0, W_pre(nz_mask, :)), 2), sum(max(0, W_post(nz_mask, :)), 2)) + 0.12;
lbl_ann = arrayfun(@(d) sprintf('%+.2f', d), del_nat(nz_mask), 'UniformOutput', false);
text(ax1a, x_ann, y_ann, lbl_ann, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
    'FontSize', 8.0, 'FontWeight', 'bold', 'Color', [0.68, 0.10, 0.10]);

xline(ax1a, 11.5, ':', 'Color', [0.40, 0.40, 0.40], 'LineWidth', 1.2, 'HandleVisibility', 'off');
xlim(ax1a, [0.4, 12.6]);
set(ax1a, 'XTick', x_idx, 'XTickLabel', short_lbls, 'XTickLabelRotation', 22, 'FontSize', 8.0);
ylabel(ax1a, 'National Mean Contribution (% CE)', 'FontWeight', 'bold');
title(ax1a, 'Panel A: Regional-Stacked Open-Loop (Left) vs. Closed-Loop (Right) & Aligned Closure Delta', ...
    'FontWeight', 'bold', 'FontSize', 10.8);

y_hi = max([sum(max(0, W_pre), 2); sum(max(0, W_post), 2)]) * 1.28;
ylim(ax1a, [0, y_hi]);

% Compact BoP telemetry summary box
d_tot_reg = sum(M.Delta_12x5, 1);
bop_txt = sprintf([ ...
    'Closed-Loop BoP Telemetry (Yr 60):\n' ...
    '  SS2: \\pi_{hat}=%.2f | g_B=%.2f%% | Gap=%+.2f pp | NFA=%+.1f%% | RER=%.3f (vs %.3f OL)\n' ...
    '  SS0: g_B=%.2f%% | Gap=%+.2f pp | NFA=%+.1f%%\n' ...
    '  \\Delta Total CE (pp): Rural %+.2f | Small %+.2f | Large %+.2f | %s %+.2f'], ...
    T_cl.pi_hat_60(3), T_cl.gB_60_Pct(3), T_cl.ThirlwallGap_60_pp(3), T_cl.NFA_GDP_60_Pct(3), T_cl.RER_60(3), T_ol.RER_60(3), ...
    T_cl.gB_60_Pct(1), T_cl.ThirlwallGap_60_pp(1), T_cl.NFA_GDP_60_Pct(1), ...
    d_tot_reg(1), d_tot_reg(2), d_tot_reg(3), metro_lbl, d_tot_reg(4));
text(ax1a, 0.012, 0.965, bop_txt, 'Units', 'normalized', 'VerticalAlignment', 'top', ...
    'FontSize', 7.8, 'BackgroundColor', [0.98, 0.98, 0.96], 'EdgeColor', [0.65, 0.65, 0.65], 'Margin', 4);

legend(ax1a, 'Location', 'northeast', 'NumColumns', 2, 'FontSize', 7.8, 'Box', 'on');

%% ========================================================================
%  PANEL A2 (MIDDLE STRIP, 2 ROWS): ALIGNED REGIONAL CLOSURE DELTA (WINNERS/LOSERS)
%  ========================================================================
ax1b = axes('Parent', fig, 'Position', [0.08, 0.41, 0.88, 0.14]);
hold(ax1b, 'on'); grid(ax1b, 'on'); box(ax1b, 'on');

% Explicit positive / negative stacked bars (portable across MATLAB & Octave):
b_pos = bar(ax1b, x_idx, max(0.0, W_del), 0.60, 'stacked');
b_neg = bar(ax1b, x_idx, min(0.0, W_del), 0.60, 'stacked');
for r = 1:4
    set(b_pos(r), 'FaceColor', reg_vivid(r, :), 'EdgeColor', [0.15, 0.15, 0.15], 'LineWidth', 0.5);
    set(b_neg(r), 'FaceColor', reg_vivid(r, :), 'EdgeColor', [0.15, 0.15, 0.15], 'LineWidth', 0.5);
end

yline(ax1b, 0.0, '-', 'Color', [0.15, 0.15, 0.15], 'LineWidth', 1.0);
xline(ax1b, 11.5, ':', 'Color', [0.40, 0.40, 0.40], 'LineWidth', 1.2);

xlim(ax1b, [0.4, 12.6]);
set(ax1b, 'XTick', x_idx, 'XTickLabel', short_lbls, 'XTickLabelRotation', 22, 'FontSize', 8.0);
ylabel(ax1b, 'Closure \Delta (w_r \cdot \Delta pp)', 'FontWeight', 'bold', 'FontSize', 8.5);

y_pos_max = max(0.20, max(sum(max(0.0, W_del), 2)) * 1.18);
y_neg_min = min(-0.08, min(sum(min(0.0, W_del), 2)) * 1.45);
ylim(ax1b, [y_neg_min, y_pos_max]);

% Label regional winners/losers on L06 when Rural takes a negative hit
if W_del(6, 1) < -0.005
    text(ax1b, 6.0, sum(min(0.0, W_del(6, :))) - 0.015, ...
        sprintf('Rural %+.2f pp', M.Delta_12x5(6, 1)), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
        'FontSize', 7.6, 'FontWeight', 'bold', 'Color', reg_vivid(1, :));
end

%% ========================================================================
%  PANEL B (BOTTOM, 4 ROWS): 60-YEAR MIRROR INVESTMENTS & LTFM SINKHOLE
%  ========================================================================
ax2 = axes('Parent', fig, 'Position', [0.08, 0.06, 0.88, 0.27]);
hold(ax2, 'on'); grid(ax2, 'on'); box(ax2, 'on');

yr_m = L_pre.Yr_Mir(:);
yr_f = L_pre.Yr_Fine(:);

fill(ax2, [yr_m; flipud(yr_m)], [L_pre.Total_Kahui_CE(:); flipud(L_post.Total_Kahui_CE(:))], ...
    [0.12, 0.44, 0.68], 'FaceAlpha', 0.16, 'EdgeColor', 'none', 'HandleVisibility', 'off');
fill(ax2, [yr_f; flipud(yr_f)], [-abs(L_pre.LTFM_Ann_Deficit_CE(:)); flipud(-abs(L_post.LTFM_Ann_Deficit_CE(:)))], ...
    [0.80, 0.18, 0.18], 'FaceAlpha', 0.14, 'EdgeColor', 'none', 'HandleVisibility', 'off');

plot(ax2, yr_m, L_pre.Total_Kahui_CE,  '--', 'Color', [0.22, 0.48, 0.72], 'LineWidth', 1.6, ...
    'DisplayName', 'Pre-Thirlwall Total Welfare (13-Wave)');
plot(ax2, yr_m, L_post.Total_Kahui_CE, '-',  'Color', [0.06, 0.30, 0.56], 'LineWidth', 2.4, ...
    'DisplayName', 'Post-Thirlwall Total Welfare (13-Wave)');

plot(ax2, yr_m, L_pre.Net_Fiscal_Outlay_Kahui_CE,  '--', 'Color', [0.16, 0.58, 0.34], 'LineWidth', 1.5, ...
    'DisplayName', 'Pre-Thirlwall Net Fiscal Balance');
plot(ax2, yr_m, L_post.Net_Fiscal_Outlay_Kahui_CE, '-',  'Color', [0.04, 0.44, 0.22], 'LineWidth', 2.2, ...
    'DisplayName', 'Post-Thirlwall Net Fiscal Balance');

plot(ax2, yr_m, sum(L_pre.Neg_5_Kahui, 2),  ':',  'Color', [0.48, 0.42, 0.62], 'LineWidth', 1.5, ...
    'DisplayName', 'Pre-Thirlwall Gross Mirror Outlays');
plot(ax2, yr_m, sum(L_post.Neg_5_Kahui, 2), '-.', 'Color', [0.34, 0.22, 0.54], 'LineWidth', 2.0, ...
    'DisplayName', 'Post-Thirlwall Gross Mirror Outlays (RER-Adj)');

plot(ax2, yr_f, -abs(L_pre.LTFM_Ann_Deficit_CE),  '--', 'Color', [0.82, 0.34, 0.34], 'LineWidth', 1.5, ...
    'DisplayName', 'Pre-Thirlwall SS0 LTFM Deficit Drag');
plot(ax2, yr_f, -abs(L_post.LTFM_Ann_Deficit_CE), '-',  'Color', [0.68, 0.08, 0.08], 'LineWidth', 2.2, ...
    'DisplayName', 'Post-Thirlwall SS0 LTFM Deficit Drag');

yline(ax2, 0.0, '-', 'Color', [0.25, 0.25, 0.25], 'LineWidth', 1.0, 'HandleVisibility', 'off');
xlabel(ax2, 'Transition Year (Post-Launch)', 'FontWeight', 'bold');
ylabel(ax2, 'Annual Flow / Welfare Equivalent (% CE)', 'FontWeight', 'bold');
title(ax2, 'Panel B: 60-Year Te Kahui Waka Mirror Investments, Fiscal Balance, & LTFM Drag (Dashed = Pre, Solid = Post)', ...
    'FontWeight', 'bold', 'FontSize', 10.8);
xlim(ax2, [min(yr_m), max(yr_m)]);

legend(ax2, 'Location', 'northwest', 'FontSize', 8.0, 'Box', 'on');

IGW_UI_Style('export_png', fig, f_out, 220);
fprintf('  -> Exported A3 Portrait Regional-Stacked Thirlwall Comparison to: %s\n', f_out);

Out = struct( ...
    'Overlay',       M, ...
    'Fig_Path',      f_out, ...
    'DeltaTable_12', M.DeltaTable_12);
end
