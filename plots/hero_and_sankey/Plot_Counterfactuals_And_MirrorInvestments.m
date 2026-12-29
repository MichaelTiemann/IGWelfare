function Out = Plot_Counterfactuals_And_MirrorInvestments(Params, T1_in, rps_in)
% PLOT_COUNTERFACTUALS_AND_MIRRORINVESTMENTS
% Renders the 2-Panel Constructive Supermodular Attribution Figure and the
% Split-Column Wave-Convolved Mirror-Investment Figure from pure ledger output
% Compute_Synergy_And_Mirror_Ledger (exporting Table 19, Table 19E, and Table 20).

if nargin < 1 || isempty(Params), Params = struct(); end
if ~isfield(Params, 'Kahui_ECE_13x5') || ~isfield(Params, 'Profile_ID')
    Params = Configure_TimeGrid_Params(Params);
end

if nargin >= 2 && ~isempty(T1_in)
    T1_ws = T1_in;
elseif evalin('base', 'exist(''T1'', ''var'')')
    T1_ws = evalin('base', 'T1');
else
    T1_ws = [];
end
if nargin >= 3 && ~isempty(rps_in)
    rps_ws = rps_in;
elseif evalin('base', 'exist(''Reform_Phase_Specs'', ''var'')')
    rps_ws = evalin('base', 'Reform_Phase_Specs');
else
    rps_ws = [];
end

% 1. Compute pure headless 11-layer + Arts/Civic Cap + Mirror ledger
L         = Compute_Synergy_And_Mirror_Ledger(Params, T1_ws, rps_ws);
AnchorTag = L.AnchorTag;
OutputDir = Resolve_IGW_OutputDir('', L.Profile_ID);
r_sel     = L.Target_Region;

if L.Col_Idx == 5
    Reg_File_Suffix = AnchorTag;
else
    Reg_File_Suffix = sprintf('%s_%s', r_sel, AnchorTag);
end

% 2. Export Table 19 (11-Layer Default), Table 19E (15-Layer Arts-Enabled), & Table 20
csv19 = fullfile(OutputDir, sprintf('Table19_Constructive_Synergy_Wedges_%s.csv', AnchorTag));
writetable(L.Table19, csv19);
fprintf('  -> Exported Table 19 (11-Layer Constructive Synergy Attribution) to: %s\n', csv19);

csv19E = fullfile(OutputDir, sprintf('Table19E_ArtsEnabled_Synergy_Wedges_%s.csv', AnchorTag));
writetable(L.Table19E, csv19E);
fprintf('  -> Exported Table 19E (Default + Document 1E Arts-Enabled Attribution) to: %s\n', csv19E);

csv20 = fullfile(OutputDir, sprintf('Table20_Annual_MirrorInvestments_Vs_7SegmentWelfare_%s.csv', Reg_File_Suffix));
writetable(L.Table20, csv20);

csv20B = fullfile(OutputDir, sprintf('Table20B_Mirror_Assist_BoxScore_%s.csv', Reg_File_Suffix));
writetable(L.Table20B_BoxScore, csv20B);
fprintf('  -> Exported Table 20B (Coalition Game Report & Assist Box Score) to: %s\n', csv20B);

% Unpack pure ledger series for clean plotting
enable_arts          = L.enable_arts;
enable_exergy        = L.enable_exergy;
Is_Wedge             = L.Is_Wedge;
Wed_Idx              = L.Wed_Idx;
Layer_Legend_Labels  = L.Layer_Legend_Labels;
SS2_11x5             = L.SS2_11x5;
SS2_Nat_11           = L.SS2_Nat_11;
SS2_Sel_11           = L.SS2_Sel_11;
SS2_Sel_Total        = L.SS2_Sel_Total;
Arts_SS2_5           = L.Arts_SS2_5;
Arts_SS2_Sel_Total   = sum(L.Arts_SS2_Sel);
T1E_Sel_Total        = SS2_Sel_Total + Arts_SS2_Sel_Total;
Yr_Grid              = L.Yr_Grid;
Traj_11              = L.Traj_11;
Traj_Arts            = L.Traj_Arts;
YGr_Early_Share_Grid = L.YGr_Early_Share_Grid;
Total_Traj_CE        = L.Total_Traj_CE;
Total_Arts_Traj_CE   = L.Total_Arts_Traj_CE;
Iso_Only_Traj_CE     = L.Iso_Only_Traj_CE;
Total_1Shot_Grid     = L.Total_1Shot_Grid;
sh_ygr_base0         = L.sh_ygr_base0;
NZD_Per_CE           = L.NZD_Per_CE;
t_join               = L.t_join;
brand_lbl            = L.Reform_Brand_Label;
fisc_lbl             = L.Fiscal_Baseline_Label;
act_lbl              = L.Actuarial_Framework_Label;
pass_lbl             = L.Joiner_Passport_Label;

c_pale_purple_pos = [0.88, 0.76, 0.94];
c_pale_purple_neg = [0.84, 0.68, 0.90];

layer_colors = [ ...
    0.20, 0.48, 0.68; ...
    0.38, 0.65, 0.78; ...
    0.96, 0.76, 0.12; ...
    0.28, 0.54, 0.40; ...
    0.62, 0.24, 0.66; ...
    0.64, 0.80, 0.62; ...
    0.94, 0.50, 0.12; ...
    0.84, 0.18, 0.24; ...
    0.42, 0.46, 0.70; ...
    0.62, 0.62, 0.82; ...
    0.05, 0.56, 0.32];
wedge_colors_4 = layer_colors(Wed_Idx, :);

% =========================================================================
% 3. RENDER FIGURE A: 2-PANEL CONSTRUCTIVE SYNERGY ATTRIBUTION (DEFAULT + ARTS CAP)
% =========================================================================
vis_m  = IGW_UI_Style('headless_vis');
fig_cf = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('Fig_Constructive_Synergy_Attribution_%s', Reg_File_Suffix), ...
    'Visible', vis_m);
tiledlayout(1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

SS2_15x5  = [SS2_11x5; Arts_SS2_5];
max_y_val = max([max(sum(SS2_15x5, 1)), max(Total_Arts_Traj_CE), 21.5]);
y_top_lim = ceil(max_y_val * 1.18);
min_y_val = min([0, min(sum(SS2_11x5, 1)), min(Total_Traj_CE)]);
y_bot_lim = floor(min_y_val * 1.15);

axA     = nexttile(1); hold(axA, 'on');
Traj_15 = [Traj_11, Traj_Arts];
h_area  = area(axA, Yr_Grid, Traj_15, 'LineWidth', 0.6, 'EdgeColor', [0.18 0.18 0.18]);
for k = 1:11
    set(h_area(k), 'FaceColor', layer_colors(k, :));
    if Is_Wedge(k)
        set(h_area(k), 'FaceAlpha', 0.94, 'EdgeColor', [0.10 0.10 0.10], 'LineWidth', 1.0);
    else
        set(h_area(k), 'FaceAlpha', 0.80);
    end
    set(h_area(k), 'DisplayName', Layer_Legend_Labels{k});
end
for j = 1:4
    k15 = 11 + j;
    set(h_area(k15), 'FaceColor', 0.68 * wedge_colors_4(j, :) + 0.32 * [1 1 1], ...
        'FaceAlpha', 0.90, 'EdgeColor', [0.15 0.15 0.15], 'LineWidth', 0.75, ...
        'HandleVisibility', 'off');
end

if enable_arts
    local_hatch_band(axA, Yr_Grid, Total_Traj_CE, Total_Arts_Traj_CE, 2.2, 0.42, [0.14 0.14 0.14]);
end

y_bot_L5   = sum(Traj_11(:, 1:4), 2);
y_early_L5 = y_bot_L5 + Traj_11(:, 5) .* YGr_Early_Share_Grid;
h_pale = fill(axA, [Yr_Grid; flipud(Yr_Grid)], [y_bot_L5; flipud(y_early_L5)], c_pale_purple_pos, ...
    'FaceAlpha', 0.95, 'EdgeColor', [0.45 0.18 0.52], 'LineWidth', 0.5, ...
    'DisplayName', sprintf('5a. [Early Adopters] Youth Grants for Existing %.1f%% %s Tuakana Mentees (Active Yr 1!)', 100*sh_ygr_base0, r_sel));

h_tot = plot(axA, Yr_Grid, Total_Traj_CE, 'k-', 'LineWidth', 2.9, ...
    'DisplayName', sprintf('DEFAULT DIVIDER BAR (%s): Converges to %+.2f%% in SS2', r_sel, SS2_Sel_Total));
if enable_arts
    h_arts = plot(axA, Yr_Grid, Total_Arts_Traj_CE, '-', 'Color', [0.42 0.06 0.52], 'LineWidth', 2.5, ...
        'DisplayName', sprintf('ARTS & CIVIC ENABLED (Doc 1E Hatched Cap: %+.2f%% → %+.2f%% SS2)', Arts_SS2_Sel_Total, T1E_Sel_Total));
end
h_1sh = plot(axA, Yr_Grid, Total_1Shot_Grid, ':', 'Color', [0.15 0.35 0.65], 'LineWidth', 2.0, ...
    'DisplayName', sprintf('Single-Phase Step Reference (Early Bottleneck Drag → Same %+.2f%% Base SS2)', SS2_Sel_Total));
h_iso = plot(axA, Yr_Grid, Iso_Only_Traj_CE, '--', 'Color', [0.15 0.15 0.15], 'LineWidth', 2.2, ...
    'DisplayName', sprintf('Additive Sum of 7 Isolated Factors Without Synergy (%+.2f%% in SS2)', sum(SS2_Sel_11(~Is_Wedge))));

xline(axA, 0,    'k--', 'LineWidth', 1.3, 'HandleVisibility', 'off');
xline(axA, 7.0,  ':',   'Color', [0.58 0.20 0.62], 'LineWidth', 1.5, 'HandleVisibility', 'off');
xline(axA, 16.8, ':',   'Color', [0.40 0.15 0.60], 'LineWidth', 1.6, 'HandleVisibility', 'off');
xline(axA, 25.0, '--',  'Color', [0.05 0.50 0.20], 'LineWidth', 1.6, 'HandleVisibility', 'off');

y_iso_52  = interp1(Yr_Grid, Iso_Only_Traj_CE,   52);
y_tot_52  = interp1(Yr_Grid, Total_Traj_CE,      52);
y_arts_52 = interp1(Yr_Grid, Total_Arts_Traj_CE, 52);
syn_pct_share = 100 * (sum(SS2_Sel_11(Is_Wedge)) + Arts_SS2_Sel_Total) / max(1e-6, T1E_Sel_Total);
plot(axA, [52, 52], [y_iso_52, y_arts_52], 'r-', 'LineWidth', 2.2, 'HandleVisibility', 'off');
text(axA, 50.5, 0.5*(y_iso_52 + y_tot_52), ...
    sprintf('Default Wedges (%s): %+.2f%%\n+ Arts Cap: %+.2f%%\n= %.1f%% Total Synergy!', ...
    r_sel, sum(SS2_Sel_11(Is_Wedge)), Arts_SS2_Sel_Total, syn_pct_share), ...
    'HorizontalAlignment', 'right', 'FontSize', 8.0, 'FontWeight', 'bold', ...
    'Color', [0.65 0.05 0.10], 'BackgroundColor', [1.0 0.96 0.94], 'EdgeColor', [0.75 0.15 0.20], 'Margin', 3.5);

text(axA, 0.6, 5.2, sprintf('Yrs 1-6: %.1f%% Early-Adopter\nGrants (Pale Purple) →\n%s Expansion @ Yr 7+', 100*sh_ygr_base0, brand_lbl), ...
    'Interpreter', 'none', 'FontName', get(0, 'DefaultAxesFontName'), ...
    'FontSize', 7.5, 'FontWeight', 'bold', 'BackgroundColor', 'w', 'EdgeColor', [0.45 0.18 0.52], 'Margin', 2.5);
text(axA, 24.4, 0.80 * y_tot_52, sprintf('%s\n(Wave-Convolved SS2 Echo)', L.box25_label), ...
    'HorizontalAlignment', 'right', 'FontSize', 7.8, 'FontWeight', 'bold', ...
    'Color', [0.00 0.42 0.18], 'BackgroundColor', 'w', 'EdgeColor', [0.00 0.45 0.20], 'Margin', 2.5);

title(axA, sprintf('A. Constructive Attribution (%s): Default Stack + Hatched Arts & Civic Cap (Doc 1E)', r_sel), ...
    'FontSize', 10.6, 'FontWeight', 'bold');
xlabel(axA, sprintf('Cohort Entry Year Relative to %d Reform Introduction (13-Wave %s S-Curve)', L.Params.Currency_Base_Year + 1, brand_lbl), 'FontSize', 10.2, 'FontWeight', 'bold');
ylabel(axA, 'Lifetime Consumption-Equivalent Welfare Gain (CE %)', 'FontSize', 10.2, 'FontWeight', 'bold');
xlim(axA, [-3, 63]); xticks(axA, 0:10:60); ylim(axA, [y_bot_lim, y_top_lim]);
grid(axA, 'on'); box(axA, 'on');
if enable_arts
    legend(axA, [h_area(1:5), h_pale, h_area(6:11), h_tot, h_arts, h_1sh, h_iso], 'Location', 'northwest', 'FontSize', 7.2);
else
    legend(axA, [h_area(1:5), h_pale, h_area(6:11), h_tot, h_1sh, h_iso], 'Location', 'northwest', 'FontSize', 7.4);
end

% --- PANEL B: REGIONAL & NATIONAL SS2 STACKED BUILD-UP WITH DIVIDER BAR & ARTS CAP ---
axB   = nexttile(2); hold(axB, 'on');
x_5   = 1:5;
bar_w = 0.58;
b_reg = bar(axB, x_5, SS2_15x5', 'stacked', 'BarWidth', bar_w, 'EdgeColor', [0.15 0.15 0.15], 'LineWidth', 0.6);
for k = 1:11
    set(b_reg(k), 'FaceColor', layer_colors(k, :));
    if Is_Wedge(k)
        set(b_reg(k), 'LineWidth', 1.1);
        local_set_face_alpha(b_reg(k), 0.94);
    else
        local_set_face_alpha(b_reg(k), 0.80);
    end
end
for j = 1:4
    k15 = 11 + j;
    set(b_reg(k15), 'FaceColor', 0.68 * wedge_colors_4(j, :) + 0.32 * [1 1 1], 'LineWidth', 0.9);
    local_set_face_alpha(b_reg(k15), 0.90);
end

Reg_Default_5 = sum(SS2_11x5, 1);
Reg_ArtsCap_5 = sum(Arts_SS2_5, 1);
Reg_Totals_5  = Reg_Default_5 + Reg_ArtsCap_5;

if enable_arts
    local_hatch_stacked_caps(axB, x_5, bar_w, Reg_Default_5, Arts_SS2_5, 0.22, 0.55, [0.14 0.14 0.14]);
    for c = 1:5
        y_div = Reg_Default_5(c);
        plot(axB, [c - 0.54*bar_w, c + 0.54*bar_w], [y_div, y_div], '-', ...
            'Color', [0.08 0.08 0.08], 'LineWidth', 3.2, 'HandleVisibility', 'off');
        plot(axB, [c - 0.54*bar_w, c + 0.54*bar_w], [y_div, y_div], '--', ...
            'Color', [1.00 0.96 0.70], 'LineWidth', 1.0, 'HandleVisibility', 'off');
    end
end

for c = 1:5
    cum_bot = 0;
    for k = 1:11
        val_kc = SS2_11x5(k, c);
        if val_kc >= 0.95
            y_mid  = cum_bot + 0.5 * val_kc;
            pct_sh = round(100 * val_kc / max(1e-6, Reg_Default_5(c)));
            if Is_Wedge(k)
                lbl_str = sprintf('★%+.2f%%\n(%d%%)', val_kc, pct_sh);
                txt_col = [0.10 0.05 0.00];
                if k == 8 || k == 11, txt_col = [1 1 1]; end
            else
                lbl_str = sprintf('%+.2f%%\n(%d%%)', val_kc, pct_sh);
                txt_col = [1 1 1];
                if k == 6 || k == 10, txt_col = [0.12 0.12 0.12]; end
            end
            text(axB, c, y_mid, lbl_str, 'HorizontalAlignment', 'center', ...
                'FontSize', 8.2, 'FontWeight', 'bold', 'Color', txt_col);
        end
        cum_bot = cum_bot + val_kc;
    end
    if enable_arts
        y_cap_mid = Reg_Default_5(c) + 0.5 * Reg_ArtsCap_5(c);
        text(axB, c, y_cap_mid, sprintf('+%0.2f%% Arts', Reg_ArtsCap_5(c)), ...
            'HorizontalAlignment', 'center', 'FontSize', 7.8, 'FontWeight', 'bold', ...
            'Color', [0.12 0.04 0.18], 'BackgroundColor', [1 1 1], 'Margin', 1.2);
        text(axB, c, Reg_Totals_5(c) + 1.05, ...
            sprintf('Arts Total: %+.2f%%\n(Base %+.2f%% | +%0.2f%%)', Reg_Totals_5(c), Reg_Default_5(c), Reg_ArtsCap_5(c)), ...
            'HorizontalAlignment', 'center', 'FontSize', 8.4, 'FontWeight', 'bold', 'Color', [0.18 0.04 0.28]);
    else
        iso_sum_c = sum(SS2_11x5(~Is_Wedge, c));
        wed_sum_c = sum(SS2_11x5(Is_Wedge, c));
        text(axB, c, Reg_Totals_5(c) + 0.95, ...
            sprintf('Total: %+.2f%%\n(Iso %+.1f%% | ★Syn %+.1f%%)', Reg_Totals_5(c), iso_sum_c, wed_sum_c), ...
            'HorizontalAlignment', 'center', 'FontSize', 8.4, 'FontWeight', 'bold', 'Color', [0.05 0.15 0.05]);
    end
end

c_nat_cum = cumsum(SS2_Nat_11);
tier_tops = [c_nat_cum(3), c_nat_cum(7), c_nat_cum(8), c_nat_cum(11)];
tier_bots = [0,            c_nat_cum(3), c_nat_cum(7), c_nat_cum(8)];
tier_lbls = { ...
    sprintf('Tier 1: Dual-Gate HC\n(%+.2f%%: %+.1f%% Iso, ★%+.1f%% Wedge)', tier_tops(1) - tier_bots(1), SS2_Nat_11(1)+SS2_Nat_11(2), SS2_Nat_11(3)), ...
    sprintf('Tier 2: Spatial/LVR Stack\n(%+.2f%%: %+.1f%% Iso, ★%+.1f%% Wedge)', tier_tops(2) - tier_bots(2), sum(SS2_Nat_11(4:6)), SS2_Nat_11(7)), ...
    sprintf('★ Wedge 3: Stack 1 \\times Stack 2\n(%+.2f%% Cross-Stack Synergy)', tier_tops(3) - tier_bots(3)), ...
    sprintf('%s\n(%+.2f%%: %+.1f%% Iso, ★%+.1f%% Wedge)', L.tier4_hdr, tier_tops(4) - tier_bots(4), SS2_Nat_11(9)+SS2_Nat_11(10), SS2_Nat_11(11))};
for t_i = 1:4
    ym = 0.5 * (tier_bots(t_i) + tier_tops(t_i));
    plot(axB, [5.32, 5.38, 5.38, 5.32], [tier_bots(t_i)+0.15, tier_bots(t_i)+0.15, tier_tops(t_i)-0.15, tier_tops(t_i)-0.15], ...
        'k-', 'LineWidth', 1.1, 'HandleVisibility', 'off');
    text(axB, 5.42, ym, tier_lbls{t_i}, 'FontSize', 7.0, 'FontWeight', 'bold', 'Color', [0.15 0.15 0.15]);
end
if enable_arts
    y_div_nat = c_nat_cum(11);
    y_top_nat = y_div_nat + Reg_ArtsCap_5(5);
    plot(axB, [5.32, 5.40], [y_div_nat, y_div_nat], '-', 'Color', [0.08 0.08 0.08], 'LineWidth', 2.4, 'HandleVisibility', 'off');
    plot(axB, [5.32, 5.38, 5.38, 5.32], [y_div_nat+0.12, y_div_nat+0.12, y_top_nat-0.12, y_top_nat-0.12], ...
        '-', 'Color', [0.42 0.06 0.52], 'LineWidth', 1.3, 'HandleVisibility', 'off');
    text(axB, 5.42, 0.5*(y_div_nat + y_top_nat) + 0.25, ...
        sprintf('ARTS & CIVIC CAP (Doc 1E)\n★%+.2f%% (+\\DeltaW1..W4 Hatched)\n── Default Bar: %+.2f%% ──', ...
        Reg_ArtsCap_5(5), y_div_nat), ...
        'FontSize', 7.0, 'FontWeight', 'bold', 'Color', [0.35 0.05 0.45]);
end

x_lbls_5 = arrayfun(@(c) sprintf('%s (%+.2f%%)', L.Params.Reg_Names_5{c}, Reg_Totals_5(c)), 1:5, 'UniformOutput', false);
set(axB, 'XTick', x_5, 'XTickLabel', x_lbls_5, 'XTickLabelRotation', 20, 'FontSize', 9.0, 'FontWeight', 'bold');
ylabel(axB, 'Phase 2 (SS2) Long-Run Welfare Gain (CE %)', 'FontSize', 10.2, 'FontWeight', 'bold');
title(axB, 'B. Regional SS2 Build-Up: Default Bar (──) + Hatched Arts & Civic Wedge Caps', ...
    'FontSize', 10.6, 'FontWeight', 'bold');
xlim(axB, [0.4, 6.55]); ylim(axB, [y_bot_lim, y_top_lim]);
grid(axB, 'on'); box(axB, 'on');

f_cf_out = fullfile(OutputDir, sprintf('Fig_Counterfactual_8Scenarios_SS1_SS2_%s.png', Reg_File_Suffix));
IGW_UI_Style('export_png', fig_cf, f_cf_out, 300);
if strcmpi(vis_m, 'off') && ishandle(fig_cf), close(fig_cf); end
fprintf('  -> Saved 2-Panel Constructive Synergy Attribution Figure (%s) to: %s\n', r_sel, f_cf_out);

% =========================================================================
% 4. RENDER FIGURE B: SPLIT-COLUMN MIRROR LEDGER + ARTS & ELECTRIFICATION CAPS + ASSIST BOX SCORE
% =========================================================================
Yr_Mir       = L.Yr_Mir;
Pos_18_Mir   = [L.Pos_13_Mir,   L.Pos_Arts_1s_Mir, L.Pos_Exergy_Hatched_Mir_CE];
Pos_18_Kh    = [L.Pos_13_Kahui, L.Pos_Arts_Mir,    L.Pos_Exergy_Hatched_Kh_CE];
Neg_7_Mir    = [L.Neg_6_Mir_Split,   L.Neg_JoinerPassport_CE];
Neg_7_Kh     = [L.Neg_6_Kahui_Split, L.Neg_JoinerPassport_CE];

fig_mir = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('Fig_11Layer_Welfare_And_MirrorInvestments_%s', Reg_File_Suffix), ...
    'Visible', vis_m);
axM = axes('Parent', fig_mir, 'Position', [0.055, 0.268, 0.885, 0.685]);
hold(axM, 'on');

% Scale Reference Band drawn first so it sits at bottom of z-order in both MATLAB & Octave
hc_ce_hi  = -6.30;
hc_ce_lo  = -8.20;
hc_ce_mid = 0.5 * (hc_ce_hi + hc_ce_lo);
h_ov7 = fill(axM, [-2.5, 62.5, 62.5, -2.5], [hc_ce_lo, hc_ce_lo, hc_ce_hi, hc_ce_hi], [0.96 0.89 0.86], ...
    'FaceAlpha', 0.48, 'EdgeColor', [0.68 0.28 0.22], 'LineStyle', '--', 'LineWidth', 1.0, ...
    'DisplayName', sprintf('Decadal Crisis Haircut Scale (-6.3..-8.2%% CE [%.0f-%.0fB %s/yr] wealth loss)', ...
    abs(hc_ce_hi)*NZD_Per_CE, abs(hc_ce_lo)*NZD_Per_CE, L.Params.Currency_ISO));

m_split = Yr_Mir <  t_join;
m_join  = Yr_Mir >= t_join;
dx_half = 0.42;
bw_half = 0.38;
bw_join = 0.72;

c_exergy_core = [0.02, 0.66, 0.90];
c_exergy_cap  = [0.64, 0.90, 0.99];
c_exergy_inv  = [0.00, 0.56, 0.82];

pos13_colors = [layer_colors(1:4, :); c_pale_purple_pos; layer_colors(5, :); layer_colors(6, :); c_exergy_core; layer_colors(7:11, :)];
arts4_colors = 0.68 * wedge_colors_4 + 0.32 * ones(4, 3);
pos18_colors = [pos13_colors; arts4_colors; c_exergy_cap];

neg6_colors  = [0.78, 0.12, 0.18; 0.92, 0.38, 0.22; c_pale_purple_neg; 0.58, 0.20, 0.62; 0.38, 0.44, 0.46; c_exergy_inv];
neg7_colors  = [neg6_colors; 0.00, 0.72, 0.36];

% Years 0..14 Left Half-Columns: Single-Phase Launch (Full Stack incl. CERF Inv 4b + Hatched Arts & Clean-Exergy Caps)
b_pos_1s = bar(axM, Yr_Mir(m_split) - dx_half, Pos_18_Mir(m_split, :), 'stacked', 'BarWidth', bw_half, ...
    'EdgeColor', [0.30 0.30 0.30], 'LineWidth', 0.40, 'HandleVisibility', 'off');
for k = 1:18
    set(b_pos_1s(k), 'FaceColor', pos18_colors(k, :));
end
set(b_pos_1s(8), 'EdgeColor', [0.00, 0.30, 0.52], 'LineWidth', 0.60);

b_neg_1s = bar(axM, Yr_Mir(m_split) - dx_half, Neg_7_Mir(m_split, :), 'stacked', 'BarWidth', bw_half, ...
    'EdgeColor', [0.30 0.30 0.30], 'LineWidth', 0.40, 'HandleVisibility', 'off');
for k = 1:7
    set(b_neg_1s(k), 'FaceColor', neg7_colors(k, :));
end
set(b_neg_1s(6), 'EdgeColor', [0.00, 0.26, 0.48], 'LineWidth', 0.60);
set(b_neg_1s(7), 'EdgeColor', [0.00, 0.42, 0.20], 'LineWidth', 0.40);

% Years 0..14 Right Half-Columns: 13-Wave Te Kāhui Waka + Arts & Exergy Fuel-Bill Caps
b_pos_sp = bar(axM, Yr_Mir(m_split) + dx_half, Pos_18_Kh(m_split, :), 'stacked', 'BarWidth', bw_half, ...
    'EdgeColor', [0.10 0.10 0.10], 'LineWidth', 0.55, 'HandleVisibility', 'off');
for k = 1:18
    set(b_pos_sp(k), 'FaceColor', pos18_colors(k, :));
end

b_neg_sp = bar(axM, Yr_Mir(m_split) + dx_half, Neg_7_Kh(m_split, :), 'stacked', 'BarWidth', bw_half, ...
    'EdgeColor', [0.10 0.10 0.10], 'LineWidth', 0.55, 'HandleVisibility', 'off');
for k = 1:7
    set(b_neg_sp(k), 'FaceColor', neg7_colors(k, :));
end

% Years 16..60 Unified Full-Width Columns
b_pos18 = bar(axM, Yr_Mir(m_join), Pos_18_Kh(m_join, :), 'stacked', 'BarWidth', bw_join, ...
    'EdgeColor', [0.10 0.10 0.10], 'LineWidth', 0.55);
pos13_labels = [ ...
    {'1. [Isolated] First-2000-Days Universal ECE (G_{ECE,1} Alone)'}, ...
    {'2. [Isolated] Tuakana-Teina / Montessori Mentoring (G_{ECE,2} Alone)'}, ...
    {'3. ★ WEDGE 1: Dual-Gate Human Capital Synergy (ECE_1 \times Tuakana_2)'}, ...
    {'4. [Isolated] Land/Estate -> Enterprise Tax Rotation (\tau_a/\tau_b -> Firm Cap)'}, ...
    {sprintf('5a. [Early Bridge] Youth Grants for %.1f%% %s Tuakana Base (Yrs 1-12)', 100*sh_ygr_base0, r_sel)}, ...
    {sprintf('5b. [Universal %s] Youth Grants Across Mentored Waves (Yr 13+)', brand_lbl)}, ...
    {'6a. [Isolated] Geographic Hardship Bridge (T_k: Retires 82% in SS2)'}, ...
    {sprintf('6b. [Solid Core] Clean-Exergy BoP & Firming (%+.2f%% CE [%+.1fB/yr] in Core)', L.Pos_6b_ExergyCore_Kahui(end), L.Pos_6b_ExergyCore_Kahui(end)*NZD_Per_CE)}, ...
    {'7. ★ WEDGE 2: Housing Cooling & LVR Whanau-Anchoring (Q_k \times Grant E)'}, ...
    {sprintf('8. ★ WEDGE 3: z_h Enterprise & Talent Retention (%+.2f%% CE; <- Assist: 6b+L03)', L.Pos_8_Net_Kahui(end))}, ...
    {'9. [Isolated] Sovereign Debt-Sinking & Spread Relief (\Deltar = -36 bps)'}, ...
    Layer_Legend_Labels(10), ...
    {'11. ★ WEDGE 4: Actuarial Solvency, Replacement TFR & 2nd-Gen Compounding'}];
for k = 1:13
    set(b_pos18(k), 'FaceColor', pos18_colors(k, :), 'DisplayName', pos13_labels{k});
end
for k = 14:18
    set(b_pos18(k), 'FaceColor', pos18_colors(k, :), 'HandleVisibility', 'off');
end
set(b_pos18(8),  'EdgeColor', [0.00, 0.30, 0.52], 'LineWidth', 0.70);
set(b_pos_sp(8), 'EdgeColor', [0.00, 0.30, 0.52], 'LineWidth', 0.65);
set(b_pos_sp(5), 'HandleVisibility', 'on', 'DisplayName', pos13_labels{5});
set(b_pos18(5),  'HandleVisibility', 'off');

b_neg7 = bar(axM, Yr_Mir(m_join), Neg_7_Kh(m_join, :), 'stacked', 'BarWidth', bw_join, ...
    'EdgeColor', [0.10 0.10 0.10], 'LineWidth', 0.55);
peak_cerf_ce = min(L.Neg_Inv4b_CERF_Kh_CE);
inv7_names = { ...
    '-Inv 1: Universal First-2000-Days Wraparound (\DeltaG_{ECE,1})', ...
    '-Inv 2: Tuakana-Teina / Montessori Mentoring (\DeltaG_{ECE,2})', ...
    sprintf('-Inv 3a: Early-Adopter Youth Bridge (%.1f%% %s Base, Yrs 1-6)', 100*sh_ygr_base0, r_sel), ...
    sprintf('-Inv 3b: Universal %s Youth Grants (Waves 7-13 -> Yr 13+)', brand_lbl), ...
    '-Inv 4a: Geographic Hardship Bridge (\DeltaT_k: Retires in SS2)', ...
    sprintf('-Inv 4b: CERF Electrification Seed (9-Wave CapEx, %.2fB/yr Peak -> 0)', peak_cerf_ce*NZD_Per_CE), ...
    sprintf('-\\DeltaInv 2E: %s Joiner Passport (%.2fB/yr -> 18.7x Marginal)', pass_lbl, -0.10 * NZD_Per_CE)};
for k = 1:7
    set(b_neg7(k), 'FaceColor', neg7_colors(k, :), 'DisplayName', inv7_names{k});
end
set(b_neg7(6),   'EdgeColor', [0.00, 0.26, 0.48], 'LineWidth', 0.65);
set(b_neg_sp(6), 'EdgeColor', [0.00, 0.26, 0.48], 'LineWidth', 0.65);
set(b_neg7(7),   'EdgeColor', [0.00, 0.42, 0.20], 'LineWidth', 0.45);
set(b_neg_sp(7), 'EdgeColor', [0.00, 0.42, 0.20], 'LineWidth', 0.45);
set(b_neg_sp(3), 'HandleVisibility', 'on', 'DisplayName', inv7_names{3});
set(b_neg7(3),   'HandleVisibility', 'off');
set(b_neg_sp(6), 'HandleVisibility', 'on', 'DisplayName', inv7_names{6});
set(b_neg7(6),   'HandleVisibility', 'off');
if ~enable_arts
    set(b_neg7(7), 'HandleVisibility', 'off');
end

idx_j  = find(m_join);
idx_sp = find(m_split);
if enable_arts
    % Hatch Arts-Enabled caps (+0.62 slope) on Unified, 13-Wave Right Half-Bars, AND Single-Phase Left Half-Bars:
    local_hatch_stacked_caps(axM, Yr_Mir(idx_j)', bw_join*2.0, L.Total_Kahui_CE(idx_j)', L.Pos_Arts_Mir(idx_j, :)', 1.15, 0.62, [0.15 0.15 0.15]);
    local_hatch_stacked_caps(axM, (Yr_Mir(idx_sp) + dx_half)', bw_half*2.0, L.Total_Kahui_CE(idx_sp)', L.Pos_Arts_Mir(idx_sp, :)', 0.85, 0.62, [0.15 0.15 0.15]);
    local_hatch_stacked_caps(axM, (Yr_Mir(idx_sp) - dx_half)', bw_half*2.0, L.Total_Mir_CE(idx_sp)',   L.Pos_Arts_1s_Mir(idx_sp, :)', 0.85, 0.62, [0.22 0.22 0.22]);
    for ii = idx_j'
        xc = Yr_Mir(ii);
        yd = L.Total_Kahui_CE(ii);
        plot(axM, [xc - 0.52*bw_join*2, xc + 0.52*bw_join*2], [yd, yd], '-', ...
            'Color', [0.08 0.08 0.08], 'LineWidth', 2.2, 'HandleVisibility', 'off');
    end
    [~, i_call] = min(abs(Yr_Mir - 46.0));
    y_floor_46  = sum(Neg_7_Kh(i_call, :));
    plot(axM, [Yr_Mir(i_call), Yr_Mir(i_call)], [y_floor_46, y_floor_46 - 0.95], '-', ...
        'Color', [0.00, 0.48, 0.22], 'LineWidth', 1.2, 'HandleVisibility', 'off');
    text(axM, Yr_Mir(i_call), y_floor_46 - 1.05, ...
        sprintf('Joiner Passport Floor: %.2f%% CE (%.2fB/yr) -> +%.2f%% CE Arts Cap', ...
        L.Neg_JoinerPassport_CE(i_call), L.Neg_JoinerPassport_CE(i_call)*NZD_Per_CE, sum(L.Pos_Arts_Mir(end, :))), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'FontSize', 7.2, 'FontWeight', 'bold', ...
        'Color', [0.00, 0.36, 0.16], 'BackgroundColor', [0.95, 1.00, 0.97], ...
        'EdgeColor', [0.00, 0.55, 0.26], 'Margin', 2.0);
end

if enable_exergy
    % Counter-diagonal hatch (-0.68 slope) on Private Household & Firm Fuel-Bill Dividend Cap (both Single-Phase & 13-Wave):
    y_base_ex    = L.Total_Arts_Kahui_CE;
    y_base_ex_1s = L.Total_Mir_CE + sum(L.Pos_Arts_1s_Mir, 2);
    if ~enable_arts
        y_base_ex    = L.Total_Kahui_CE;
        y_base_ex_1s = L.Total_Mir_CE;
    end
    local_hatch_single_cap(axM, Yr_Mir(idx_j)', bw_join*2.0, y_base_ex(idx_j)', L.Pos_Exergy_Hatched_Kh_CE(idx_j)', 0.72, -0.68, [0.00 0.32 0.54]);
    local_hatch_single_cap(axM, (Yr_Mir(idx_sp) + dx_half)', bw_half*2.0, y_base_ex(idx_sp)',    L.Pos_Exergy_Hatched_Kh_CE(idx_sp)',  0.55, -0.68, [0.00 0.32 0.54]);
    local_hatch_single_cap(axM, (Yr_Mir(idx_sp) - dx_half)', bw_half*2.0, y_base_ex_1s(idx_sp)', L.Pos_Exergy_Hatched_Mir_CE(idx_sp)', 0.55, -0.68, [0.08 0.38 0.58]);

    % 2040 (Year 14) Electrification Milestone Callout placed cleanly in open white corridor [y = -4.65..-5.95, x = 1..25]:
    [~, i_2040]  = min(abs(Yr_Mir - 14.0));
    x_2040       = Yr_Mir(i_2040) + dx_half * (Yr_Mir(i_2040) < t_join);
    y_fl_2040    = sum(Neg_7_Kh(i_2040, :));
    cerf_14_B    = L.Neg_Inv4b_CERF_Kh_CE(i_2040) * NZD_Per_CE;
    net_ex_14_B  = L.Exergy_Net_Dividend_Kh_BCurr(i_2040);
    hat_ex_14_B  = L.Pos_Exergy_Hatched_Kh_CE(i_2040) * NZD_Per_CE;
    core_ex_14_B = L.Exergy_Bellman_Booked_Kh_CE(i_2040) * NZD_Per_CE;
    gear_14      = net_ex_14_B / max(0.05, abs(cerf_14_B));
    plot(axM, [x_2040, 13.0], [y_fl_2040, -4.55], '-', 'Color', [0.00, 0.48, 0.72], 'LineWidth', 1.4, 'HandleVisibility', 'off');
    call_2040_txt = sprintf([ ...
        '2040 Electrification Milestone (Yr 14): %.2fB/yr CERF Seed -> +%0.1fB %s/yr Net Dividend (%.1fx)\n' ...
        '[+%0.1fB Solid 6b/BoP Core + +%0.1fB Hatched Fuel-Bill Cap | Zero Double-Counting]'], ...
        cerf_14_B, net_ex_14_B, L.Params.Currency_ISO, gear_14, core_ex_14_B, hat_ex_14_B);
    text(axM, 13.0, -4.60, call_2040_txt, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'FontSize', 6.9, 'FontWeight', 'bold', ...
        'Color', [0.00, 0.28, 0.48], 'BackgroundColor', [0.93, 0.98, 1.00], ...
        'EdgeColor', [0.00, 0.52, 0.78], 'Margin', 1.8);
end

m_sp_inc = Yr_Mir <= t_join;
x_1s_env = Yr_Mir(m_sp_inc) - dx_half * (Yr_Mir(m_sp_inc) < t_join);
x_kh_env = Yr_Mir + dx_half * m_split;

h_ov1 = plot(axM, x_1s_env, L.Total_Mir_CE(m_sp_inc), '--', 'Color', [0.18 0.38 0.58], 'LineWidth', 2.2, ...
    'DisplayName', 'Yrs 0-14 Left Bar: Single-Phase Step (Joins Unified Path Yr 16)');
h_ov2 = plot(axM, x_kh_env, L.Total_Kahui_CE, '-o', 'Color', [0.08 0.08 0.08], 'MarkerFaceColor', [0.24 0.24 0.24], ...
    'LineWidth', 2.5, 'MarkerSize', 4.2, ...
    'DisplayName', sprintf('DEFAULT DIVIDER BAR (%s): %+.2f%% Base SS2', brand_lbl, L.Total_Kahui_CE(end)));

if enable_arts
    h_ov2E = plot(axM, x_kh_env, L.Total_Arts_Kahui_CE, '-^', 'Color', [0.00 0.36 0.14], 'MarkerFaceColor', [0.00 0.64 0.26], ...
        'LineWidth', 2.5, 'MarkerSize', 4.6, ...
        'DisplayName', sprintf('ARTS & CIVIC CAP (Doc 1E Hatched): %+.2f%% Total SS2', L.Total_Arts_Kahui_CE(end)));
    act_kh  = L.Actuarial_CBAx_Arts_Kahui_CE;
    cash_kh = L.Net_Fiscal_Outlay_Arts_Kahui_CE;
else
    act_kh  = L.Actuarial_CBAx_Kahui_CE;
    cash_kh = L.Net_Fiscal_Outlay_Kahui_CE;
end

if enable_exergy
    y_top_ex = L.Total_Full_Kahui_CE;
    if ~enable_arts
        y_top_ex = L.Total_ExergyOnly_Kahui_CE;
    end
    i_y14_lbl = min(numel(Yr_Mir), find(Yr_Mir >= 14, 1));
    h_ov2X = plot(axM, x_kh_env, y_top_ex, '-p', 'Color', [0.00 0.38 0.68], 'MarkerFaceColor', [0.12 0.72 0.96], ...
        'LineWidth', 2.6, 'MarkerSize', 5.4, ...
        'DisplayName', sprintf('CLEAN-EXERGY BILL CAP (Hatched): %+.2f%% SS2 (%+.1fB/yr @ 2040)', ...
        y_top_ex(end), L.Exergy_Net_Dividend_Kh_BCurr(i_y14_lbl)));
end

cbax_yr5 = interp1(Yr_Mir, act_kh, 5.0, 'linear');
h_ov3 = plot(axM, x_kh_env, act_kh, '-.s', 'Color', [0.00 0.72 0.78], 'MarkerFaceColor', [0.15 0.92 0.95], ...
    'MarkerEdgeColor', [0.00 0.38 0.44], 'LineWidth', 2.4, 'MarkerSize', 4.8, ...
    'DisplayName', sprintf('%s %s Valuation (%+.2f%% CE [%+.1fB/yr] @ Yr 5)', brand_lbl, act_lbl, cbax_yr5, cbax_yr5*NZD_Per_CE));

trough_1s = min(L.Net_Fiscal_Outlay_Mirror_CE);
trough_kh = min(cash_kh);
m_c1s     = Yr_Mir <= 20.0;
x_1s_cash = Yr_Mir(m_c1s) - dx_half * (Yr_Mir(m_c1s) < t_join);
h_ov4 = plot(axM, x_1s_cash, L.Net_Fiscal_Outlay_Mirror_CE(m_c1s), ':v', 'Color', [0.85 0.48 0.05], 'MarkerFaceColor', [0.95 0.60 0.10], ...
    'LineWidth', 2.0, 'MarkerSize', 4.0, ...
    'DisplayName', sprintf('Single-Phase Net Cost (%.2f%% CE [%.1fB/yr] Trough -> Yr 18.8)', trough_1s, trough_1s*NZD_Per_CE));
h_ov5 = plot(axM, x_kh_env, cash_kh, '--d', 'Color', [0.95 0.82 0.15], 'MarkerFaceColor', [0.95 0.82 0.15], ...
    'MarkerEdgeColor', [0.25 0.20 0.00], 'LineWidth', 2.4, 'MarkerSize', 4.6, ...
    'DisplayName', sprintf('%s Net Unrecovered Cost (%.2f%% CE [%.1fB/yr] Trough)', brand_lbl, trough_kh, trough_kh*NZD_Per_CE));

max_env_ce = max([L.Total_Mir_CE(:); L.Total_Arts_Kahui_CE(:); L.Total_Full_Kahui_CE(:); T1E_Sel_Total]);
y_mir_top  = max(36.0, ceil(max_env_ce * 1.54));
y_mir_bot  = -10.3;

% Scale Reference Band markers & annotation
dec_yrs = 10:10:50;
plot(axM, dec_yrs, hc_ce_mid * ones(size(dec_yrs)), 'v', 'Color', [0.62 0.18 0.16], ...
    'MarkerFaceColor', [0.82 0.32 0.26], 'MarkerSize', 5.4, 'HandleVisibility', 'off');
text(axM, 33.0, hc_ce_lo - 0.55, ...
    sprintf('Once-per-Decade Crisis Wealth Haircut Scale (~%.0f-%.0fB %s/yr annualized drawdown @ Yrs 10..50 — >2x gross SS1 outlay, zero return)', ...
    abs(hc_ce_hi)*NZD_Per_CE, abs(hc_ce_lo)*NZD_Per_CE, L.Params.Currency_ISO), ...
    'HorizontalAlignment', 'center', 'FontSize', 7.2, 'FontWeight', 'bold', ...
    'Color', [0.54 0.14 0.12], 'BackgroundColor', [1.0 0.97 0.95], 'EdgeColor', [0.74 0.34 0.28], 'Margin', 1.6);

m_pos_f   = L.Yr_Fine >= 0;
def_30_ce = interp1(L.Yr_Fine(m_pos_f), L.LTFM_Ann_Deficit_CE(m_pos_f), 30.0, 'linear');
def_60_ce = interp1(L.Yr_Fine(m_pos_f), L.LTFM_Ann_Deficit_CE(m_pos_f), 60.0, 'linear');
h_ov6 = plot(axM, L.Yr_Fine(m_pos_f), L.LTFM_Ann_Deficit_CE(m_pos_f), '-', 'Color', [0.76 0.04 0.12], 'LineWidth', 3.4, ...
    'DisplayName', sprintf('Status Quo %s Annual Debt Sinking\n(-dDebt/dt: %.2f%% [%.1fB] Yr30 -> %.2f%% [%.1fB] Yr60)', ...
    fisc_lbl, def_30_ce, def_30_ce*NZD_Per_CE, def_60_ce, def_60_ce*NZD_Per_CE));

yline(axM, 0, 'k-', 'LineWidth', 1.8, 'HandleVisibility', 'off');
xline(axM, 0,    'k:',  'LineWidth', 1.4, 'HandleVisibility', 'off');
xline(axM, 5.0,  ':',   'Color', [0.00 0.55 0.62], 'LineWidth', 1.5, 'HandleVisibility', 'off');
xline(axM, 7.0,  ':',   'Color', [0.58 0.20 0.62], 'LineWidth', 1.5, 'HandleVisibility', 'off');
xline(axM, 14.0, '--',  'Color', [0.00 0.54 0.80], 'LineWidth', 1.5, 'HandleVisibility', 'off');
xline(axM, 16.8, '--',  'Color', [0.00 0.52 0.22], 'LineWidth', 1.5, 'HandleVisibility', 'off');
xline(axM, 25.0, 'b-.', 'LineWidth', 1.7, 'HandleVisibility', 'off');

% Explicit Milestone Callout Pills for Every Vertical Reference Line (placed along bottom x-axis margin y = -9.65):
ms_specs = { ...
   -0.2, -9.92, 'Yr 0: Launch',            [0.18 0.18 0.18], [0.95 0.95 0.95]; ...
    4.6, -9.02, 'Yr 5: CBAx Audit',        [0.00 0.44 0.50], [0.92 0.99 0.99]; ...
    8.1, -9.92, 'Yr 7: Wave-7 Grants',     [0.48 0.14 0.54], [0.98 0.94 1.00]; ...
   13.6, -9.92, 'Yr 14: 2040 Exergy',      [0.00 0.38 0.66], [0.92 0.97 1.00]; ...
   19.2, -9.92, 'Yr 16.8: Cash Breakeven', [0.00 0.44 0.18], [0.93 0.99 0.95]; ...
   25.4, -9.92, 'Yr 25: SS2 Harvest',      [0.08 0.22 0.68], [0.93 0.95 1.00]};
for km = 1:size(ms_specs, 1)
    text(axM, ms_specs{km, 1}, ms_specs{km, 2}, ms_specs{km, 3}, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
        'FontSize', 5.7, 'FontWeight', 'bold', 'Color', ms_specs{km, 4}, ...
        'BackgroundColor', ms_specs{km, 5}, 'EdgeColor', ms_specs{km, 4}, 'Margin', 1.0);
end

% Year-60 Punchline Endpoint Summary Badge (unobstructed above final column):
y_end_top = L.Total_Full_Kahui_CE(end);
if ~enable_exergy
    y_end_top = L.Total_Arts_Kahui_CE(end);
end
punch_txt = sprintf([ ...
    'Yr 60 Harvest:\n' ...
    '%+.1f%% CE (+%.1fB/yr)\n' ...
    'Base: %+.1f%% | +Arts/Exergy'], ...
    y_end_top, y_end_top * NZD_Per_CE, L.Total_Kahui_CE(end));
text(axM, 57.6, y_end_top + 1.15, punch_txt, ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
    'FontSize', 6.5, 'FontWeight', 'bold', 'Color', [0.00 0.26 0.46], ...
    'BackgroundColor', [0.94 0.99 1.00], 'EdgeColor', [0.00 0.44 0.72], 'Margin', 2.0);

ylabel(axM, sprintf('Annual Welfare Flow (+CE %%/yr) Above 0  |  Public Outlay & %s Deficit (-CE %%/yr) Below 0', fisc_lbl), 'FontSize', 9.6, 'FontWeight', 'bold');
ylim(axM, [y_mir_bot, y_mir_top]);

yyaxis(axM, 'right');
ylim(axM, [y_mir_bot * NZD_Per_CE, y_mir_top * NZD_Per_CE]);
ylabel(axM, sprintf('%s Annual Gain (+%s B/yr) vs. Outlay & %s Deficit (-%s B/yr)', r_sel, L.Params.Currency_ISO, fisc_lbl, L.Params.Currency_ISO), 'FontSize', 9.6, 'FontWeight', 'bold');
set(vfi_active_ax(axM), 'YColor', [0.15 0.15 0.15]);
yyaxis(axM, 'left');

title(axM, sprintf('Apples-to-Apples Annual Flows (%s): Default Stack + Hatched Arts & Clean-Exergy Caps vs. Mirror Outlays & %s Deficit', r_sel, fisc_lbl), ...
    'FontSize', 10.4, 'FontWeight', 'bold');
xlabel(axM, sprintf('Years Relative to Reform Launch (Yrs 0-14 Split: Single-Phase Left vs. %s Right | Yr 14 = 2040 Electrification Milestone | Yr 16+ Unified)', brand_lbl), 'FontSize', 9.6, 'FontWeight', 'bold');
xlim(axM, [-3, 63]); xticks(axM, 0:5:60); grid(axM, 'on'); box(axM, 'on');

bp18_r = b_pos18(:)'; bpsp_r = b_pos_sp(:)'; bn7_r = b_neg7(:)'; bnsp_r = b_neg_sp(:)';

% Left Legend (Northwest, 1 column = 14 rows: 13 Positive ROI bars + Yrs 0-14 Single-Phase Step):
leg_roi_handles = [bp18_r(1:4), bpsp_r(5), bp18_r(6:13), h_ov1];
lgd_roi = legend(axM, leg_roi_handles, 'Location', 'northwest', 'FontSize', 5.85, 'NumColumns', 1);
IGW_UI_Style('legend_alpha', lgd_roi, 0.82);

% Right Legend (Northeast, 2 columns = 8 rows: Investments + 3 Total Envelope Caps + Fiscal/LTFM Lines):
neg_src = [bn7_r(1:2), bnsp_r(3), bn7_r(4:5), bnsp_r(6)];
if enable_arts, neg_src = [neg_src, bn7_r(7)]; end
cap_ov_list = [h_ov2];
if enable_arts,   cap_ov_list = [cap_ov_list, h_ov2E]; end
if enable_exergy, cap_ov_list = [cap_ov_list, h_ov2X]; end
fisc_src = [cap_ov_list, h_ov3, h_ov4, h_ov5, h_ov6, h_ov7];
lgd_inv = local_add_secondary_legend(fig_mir, axM, [neg_src, fisc_src], 'north_shifted_left', 5.75, 2);
IGW_UI_Style('legend_alpha', lgd_inv, 0.82);

% Render Bottom Coalition Game Report / Cross-Stack Assist Box Score Strip:
axBox = axes('Parent', fig_mir, 'Position', [0.055, 0.012, 0.885, 0.195]);
local_draw_assist_boxscore(axBox, L.Table20B_BoxScore, r_sel, L.Params.Currency_ISO);

f_mir_out = fullfile(OutputDir, sprintf('Fig_11Layer_Welfare_And_MirrorInvestments_%s.png', Reg_File_Suffix));
IGW_UI_Style('export_png', fig_mir, f_mir_out, 300);
if strcmpi(vis_m, 'off') && ishandle(fig_mir), close(fig_mir); end
fprintf('  -> Saved Electrification + Arts Mirror-Image & Assist Box-Score Figure (%s) to: %s\n', r_sel, f_mir_out);

Out = struct();
Out.Table19_Counterfactuals   = L.Table19;
Out.Table19E_ArtsEnabled      = L.Table19E;
Out.Table20_MirrorInvestments = L.Table20;
Out.Table20B_AssistBoxScore   = L.Table20B_BoxScore;
Out.Fig_Counterfactuals       = f_cf_out;
Out.Fig_MirrorInvestments     = f_mir_out;
end

function local_hatch_stacked_caps(ax, x_centers, bar_w, y_base_vec, cap_mat_4xN, dx_step, slope_yx, line_col)
n_bars = numel(x_centers);
half_w = 0.5 * bar_w;
xs_all = [];
ys_all = [];
for b = 1:n_bars
    yb = y_base_vec(b);
    yt = yb + sum(cap_mat_4xN(:, b));
    if yt - yb <= 0.05, continue; end
    xl = x_centers(b) - half_w;
    xr = x_centers(b) + half_w;
    c_min = yb - slope_yx * bar_w;
    c_max = yt;
    for c0 = c_min : (dx_step * slope_yx) : c_max
        x0 = xl; y0 = c0;
        x1 = xr; y1 = c0 + slope_yx * bar_w;
        if y0 < yb
            x0 = xl + (yb - c0) / slope_yx;
            y0 = yb;
        end
        if y1 > yt
            x1 = xl + (yt - c0) / slope_yx;
            y1 = yt;
        end
        if x1 > x0 && y1 >= yb && y0 <= yt
            xs_all = [xs_all, x0, x1, NaN]; %#ok<AGROW>
            ys_all = [ys_all, y0, y1, NaN]; %#ok<AGROW>
        end
    end
end
if ~isempty(xs_all)
    plot(ax, xs_all, ys_all, '-', 'Color', line_col, 'LineWidth', 0.65, 'HandleVisibility', 'off');
end
end

function local_hatch_band(ax, x_grid, y_low, y_high, x_spacing, slope_yx, line_col)
x_min  = min(x_grid);
x_max  = max(x_grid);
c_min  = min(y_low) - slope_yx * (x_max - x_min);
c_max  = max(y_high);
x_fine = linspace(x_min, x_max, 280)';
yl_f   = interp1(x_grid, y_low,  x_fine, 'linear');
yh_f   = interp1(x_grid, y_high, x_fine, 'linear');
xs_all = [];
ys_all = [];
for c0 = c_min : (x_spacing * slope_yx) : c_max
    y_line = c0 + slope_yx * (x_fine - x_min);
    in_msk = (y_line >= yl_f) & (y_line <= yh_f) & ((yh_f - yl_f) > 0.08);
    if any(in_msk)
        x_seg = x_fine; y_seg = y_line;
        x_seg(~in_msk) = NaN; y_seg(~in_msk) = NaN;
        xs_all = [xs_all; x_seg; NaN]; %#ok<AGROW>
        ys_all = [ys_all; y_seg; NaN]; %#ok<AGROW>
    end
end
if ~isempty(xs_all)
    plot(ax, xs_all, ys_all, '-', 'Color', line_col, 'LineWidth', 0.55, 'HandleVisibility', 'off');
end
end

function local_set_face_alpha(h, alpha_val)
    if isprop(h, 'FaceAlpha')
        set(h, 'FaceAlpha', alpha_val);
    else
        set(findobj(h, 'type', 'patch'), 'FaceAlpha', alpha_val);
    end
end

function local_hatch_single_cap(ax, x_centers, bar_w, y_base_vec, cap_vec, dx_step, slope_yx, line_col)
    n_b = numel(x_centers);
    hw  = 0.5 * bar_w;
    xs  = [];
    ys  = [];
    for b = 1:n_b
        yb = y_base_vec(b);
        yt = yb + cap_vec(b);
        if yt - yb < 1e-4, continue; end
        xl = x_centers(b) - hw;
        xr = x_centers(b) + hw;
        xs = [xs, xl, xr, NaN, xr, xr, NaN, xr, xl, NaN, xl, xl, NaN]; %#ok<AGROW>
        ys = [ys, yb, yb, NaN, yb, yt, NaN, yt, yt, NaN, yt, yb, NaN]; %#ok<AGROW>
        span_y = (yt - yb) + abs(slope_yx) * (xr - xl);
        n_diag = max(2, ceil(span_y / max(0.15, abs(slope_yx) * dx_step)));
        for d = 0:n_diag
            if slope_yx >= 0
                c0 = yb - abs(slope_yx) * (xr - xl) + d * abs(slope_yx) * dx_step;
                x1 = xl; y1 = c0;
                x2 = xr; y2 = c0 + slope_yx * (xr - xl);
            else
                c0 = yb + d * abs(slope_yx) * dx_step;
                x1 = xl; y1 = c0;
                x2 = xr; y2 = c0 + slope_yx * (xr - xl);
            end
            t0 = 0.0; t1 = 1.0;
            dy = y2 - y1;
            if abs(dy) > 1e-12
                ty_lo = (yb - y1) / dy;
                ty_hi = (yt - y1) / dy;
                t_enter = min(ty_lo, ty_hi);
                t_exit  = max(ty_lo, ty_hi);
                t0 = max(t0, t_enter);
                t1 = min(t1, t_exit);
            elseif y1 < yb || y1 > yt
                continue;
            end
            if t1 > t0 + 1e-6
                xa = x1 + t0 * (x2 - x1); ya = y1 + t0 * dy;
                xb = x1 + t1 * (x2 - x1); yb_c = y1 + t1 * dy;
                xs = [xs, xa, xb, NaN]; %#ok<AGROW>
                ys = [ys, ya, yb_c, NaN]; %#ok<AGROW>
            end
        end
    end
    if ~isempty(xs)
        plot(ax, xs, ys, '-', 'Color', line_col, 'LineWidth', 0.65, 'HandleVisibility', 'off');
    end
end

function local_draw_assist_boxscore(ax, T_bs, r_sel, c_iso)
    hold(ax, 'on');
    set(ax, 'XLim', [0, 1], 'YLim', [0, 1], 'XTick', [], 'YTick', [], 'Visible', 'off');
    n_rows    = height(T_bs);
    y_hdr_top = 1.00;
    y_hdr_bot = 0.82;
    row_h     = (y_hdr_bot - 0.01) / n_rows;
    col_x     = [0.000, 0.215, 0.450, 0.575, 0.788, 1.000];
    max_chars = [40, 44, 24, 42, 42];

    fill(ax, [0, 1, 1, 0], [y_hdr_bot, y_hdr_bot, y_hdr_top, y_hdr_top], [0.14, 0.22, 0.32], ...
        'EdgeColor', [0.10, 0.16, 0.24], 'LineWidth', 0.8);
    hdrs = { ...
        sprintf('COALITION GAME REPORT (%s): ROSTER', upper(r_sel)), ...
        'DIRECT HEADLINE BAR (ZERO DOUBLE-COUNTING)', ...
        sprintf('2040 -> YR 60 (%s)', c_iso), ...
        'BIGGEST ASSIST GIVEN (CROSS-STACK ENABLER)', ...
        'BIGGEST ASSIST RECEIVED (TEAM DEPENDENCY)'};
    for c = 1:5
        xm = col_x(c) + 0.005;
        text(ax, xm, 0.5 * (y_hdr_top + y_hdr_bot), hdrs{c}, ...
            'Color', [1, 1, 1], 'FontSize', 6.3, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end

    for r = 1:n_rows
        yt = y_hdr_bot - (r - 1) * row_h;
        yb = yt - row_h;
        if r == 3
            bg = [0.88, 0.96, 1.00];
            fg = [0.00, 0.24, 0.44];
            fw = 'bold';
        elseif mod(r, 2) == 1
            bg = [0.98, 0.98, 0.99];
            fg = [0.14, 0.14, 0.16];
            fw = 'normal';
        else
            bg = [0.94, 0.95, 0.97];
            fg = [0.14, 0.14, 0.16];
            fw = 'normal';
        end
        fill(ax, [0, 1, 1, 0], [yb, yb, yt, yt], bg, 'EdgeColor', [0.76, 0.79, 0.84], 'LineWidth', 0.45);
        ym = 0.5 * (yt + yb);
        vals = {T_bs.Constituency_Slot{r}, T_bs.Direct_Headline_Bar{r}, T_bs.Flow_2040_To_Yr60{r}, ...
                T_bs.Biggest_Assist_Given{r}, T_bs.Biggest_Assist_Received{r}};
        for c = 1:5
            cw = fw;
            if c == 1 || c == 3, cw = 'bold'; end
            wrapped_str = local_wrap_cell_text(vals{c}, max_chars(c));
            text(ax, col_x(c) + 0.005, ym, wrapped_str, ...
                'Color', fg, 'FontSize', 5.85, 'FontWeight', cw, ...
                'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
        end
    end
    for c = 2:5
        plot(ax, [col_x(c), col_x(c)], [y_hdr_bot - n_rows * row_h, y_hdr_top], '-', ...
            'Color', [0.72, 0.76, 0.82], 'LineWidth', 0.55);
    end
end

function out_s = local_wrap_cell_text(in_s, max_len)
    if numel(in_s) <= max_len
        out_s = in_s;
        return;
    end
    sp = find(in_s == ' ');
    sp_ok = sp(sp <= max_len);
    if isempty(sp_ok)
        cut = sp(1);
    else
        cut = sp_ok(end);
    end
    out_s = sprintf('%s\n%s', strtrim(in_s(1:cut-1)), strtrim(in_s(cut+1:end)));
end

function lgd2 = local_add_secondary_legend(fig_h, ref_ax, src_handles, loc_str, font_sz, n_cols)
    ax2 = axes('Parent', fig_h, 'Position', get(ref_ax, 'Position'), ...
        'Color', 'none', 'XLim', [0, 1], 'YLim', [0, 1], ...
        'XTick', [], 'YTick', [], 'Box', 'off', 'HitTest', 'off');
    hold(ax2, 'on');
    set(ax2, 'XColor', 'none', 'YColor', 'none');
    n_h = numel(src_handles);
    proxy_h = gobjects(1, n_h);
    for k = 1:n_h
        sh   = src_handles(k);
        tp   = get(sh, 'Type');
        dnam = get(sh, 'DisplayName');
        if strcmpi(tp, 'line')
            proxy_h(k) = plot(ax2, NaN, NaN, ...
                'LineStyle', get(sh, 'LineStyle'), ...
                'LineWidth', get(sh, 'LineWidth'), ...
                'Color', get(sh, 'Color'), ...
                'Marker', get(sh, 'Marker'), ...
                'MarkerSize', get(sh, 'MarkerSize'), ...
                'MarkerFaceColor', get(sh, 'MarkerFaceColor'), ...
                'MarkerEdgeColor', get(sh, 'MarkerEdgeColor'), ...
                'DisplayName', dnam);
        else
            fc = get(sh, 'FaceColor');
            ec = get(sh, 'EdgeColor');
            ls = get(sh, 'LineStyle');
            lw = get(sh, 'LineWidth');
            proxy_h(k) = patch(ax2, [NaN, NaN, NaN], [NaN, NaN, NaN], fc, ...
                'EdgeColor', ec, 'LineStyle', ls, 'LineWidth', lw, ...
                'DisplayName', dnam);
        end
    end
    if strcmpi(loc_str, 'north_shifted_left')
        % Restrict companion axes width so 'northeast' lands right next to the left ROI box (x ~ Yrs 20..52),
        % leaving Years 53..60 and the right-hand +NZD B/yr axis completely uncovered!
        ref_p = get(ref_ax, 'Position');
        set(ax2, 'Position', [ref_p(1) + 0.332 * ref_p(3), ref_p(2), 0.513 * ref_p(3), ref_p(4)]);
        lgd2 = legend(ax2, proxy_h, 'Location', 'northeast', 'FontSize', font_sz, 'NumColumns', n_cols);
    else
        lgd2 = legend(ax2, proxy_h, 'Location', loc_str, 'FontSize', font_sz, 'NumColumns', n_cols);
    end
    set(ax2, 'Visible', 'off');
    set(lgd2, 'Visible', 'on');
end
