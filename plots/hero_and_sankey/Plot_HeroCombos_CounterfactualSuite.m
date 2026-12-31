function Out = Plot_HeroCombos_CounterfactualSuite(Params, Opts)
%% CHART C A1 4-PANEL POSTER: HERO COMBINATIONS (1+2, 2+4, 1+4, 1+2+4) — PLUGGED LEAKS VS. BIG PRIZE
% File: plots/hero_and_sankey/Plot_HeroCombos_CounterfactualSuite.m
% Renders a 2x2 A1 Landscape Counterfactual Poster showing:
%   - How pairwise combos (1+2, 2+4, 1+4) and the core SS1 triad (1+2+4) plug each other's
%     emigration, rent-capture, and skill-shortage leaks (Gold-Hatched Plugged-Leak Dividend
%     stacked atop each hero's Solo-Retained Intra-Silo Base),
%   - What still leaks out when one of the triad is missing (Crimson-Hatched Cutout), and
%   - How much of the +26.9% CE (+64.0B/yr) Big Prize still remains unharvested without
%     Heroes 3 (Clean Electrification), 5 (Civic Mycelium), and 6 (SS2 Debt-Sinking & PAYE/Super-64).

if nargin < 1 || isempty(Params), Params = struct(); end
if nargin < 2 || isempty(Opts),   Opts   = struct(); end
if ~isfield(Params, 'DataSpec_Digest') || ~isfield(Params, 'Q_reg') || ~isfield(Params, 'G_ece1_sched')
    Params = Configure_Model_Params(Params);
end
if ~isfield(Params, 'Kahui_ECE_13x5') || ~isfield(Params, 'Profile_ID')
    Params = Configure_TimeGrid_Params(Params);
end

vis_m = 'off';
if isfield(Params, 'Plot_Visible') && ~isempty(Params.Plot_Visible)
    vis_m = Params.Plot_Visible;
elseif isfield(Opts, 'Plot_Visible') && ~isempty(Opts.Plot_Visible)
    vis_m = Opts.Plot_Visible;
end

cb_opts           = Opts;
cb_opts.Write_CSV = true;
CB        = Compute_Hero_Combo_Counterfactual_Ledger(Params, cb_opts);
H         = CB.HeroViews;
L         = CB.BaseLedger;
OutputDir = Resolve_IGW_OutputDir('', L.Profile_ID);
r_sel     = L.Target_Region;
if L.Col_Idx == 5
    Reg_File_Suffix = L.AnchorTag;
else
    Reg_File_Suffix = sprintf('%s_%s', r_sel, L.AnchorTag);
end

if CB.Include_Rewiring
    tbl_tag = 'Table 20F (Hero Combos + Rewiring Summary)';
    fig_stem = 'Fig_MirrorHero_A1_HeroCombos_WithRewiring';
else
    tbl_tag = 'Table 20E (Hero Combos Plugged Leaks Summary)';
    fig_stem = 'Fig_MirrorHero_A1_HeroCombos_PluggedLeaks';
end
fprintf('  -> Exported %s to: %s\n', tbl_tag, CB.CSV_Path);

[pos18_colors, neg7_colors] = local_canonical_stack_colors_c(L.Wed_Idx);
pal_c = local_combo_palettes_c();

f_a1_combo = fullfile(OutputDir, sprintf('%s_%s.png', fig_stem, Reg_File_Suffix));
y_lims     = local_render_a1_combos_poster(CB, pal_c, pos18_colors, neg7_colors, f_a1_combo, vis_m);
fprintf('  -> Saved A1 4-Panel Hero-Combos Counterfactual Poster (%s) to: %s\n', r_sel, f_a1_combo);

Out = struct();
Out.ComboLedger      = CB;
Out.HeroViews        = H;
Out.Table20E_Summary = CB.Table20E_Summary;
Out.CSV_Summary      = CB.CSV_Path;
Out.Fig_A1_Combos    = f_a1_combo;
Out.Panel_YLim       = y_lims;
end

%% =========================================================================
%  RENDER A1 2x2 4-PANEL PARTIAL-COALITION POSTER (LOCKED TO BIG-PRIZE SCALE)
%  =========================================================================
function y_lims = local_render_a1_combos_poster(CB, pal_c, pos18_colors, neg7_colors, f_out, vis_m)
    H          = CB.HeroViews;
    L          = CB.BaseLedger;
    Yr_Mir     = L.Yr_Mir;
    NZD_Per_CE = L.Curr_Per_CE;
    c_iso      = L.Currency_ISO;
    r_sel      = L.Target_Region;
    fisc_lbl   = L.Fiscal_Baseline_Label;
    t_join     = L.t_join;
    m_pos_f    = L.Yr_Fine >= 0;

    fig = IGW_UI_Style('figure_iso', 'A1_landscape', ...
        'Name', sprintf('Fig_MirrorHero_A1_HeroCombos_%s', L.AnchorTag), 'Visible', vis_m);

    axHdr = axes('Parent', fig, 'Position', [0.035, 0.936, 0.930, 0.054], 'Visible', 'off');
    hold(axHdr, 'on'); set(axHdr, 'XLim', [0, 1], 'YLim', [0, 1]);
    fill(axHdr, [0, 1, 1, 0], [0, 0, 1, 1], [0.11, 0.21, 0.26], 'EdgeColor', [0.06, 0.12, 0.16], 'LineWidth', 1.0);
    summit_ce = H.Heroes(1).Team_Summit_Kh_CE(end);
    triad_ret = CB.Table20E_Summary.Combo_Retention_Yr60_Pct(end);
    triad_sh  = CB.Table20E_Summary.Share_Of_BigPrize_Yr60_Pct(end);
    if CB.Include_Rewiring
        roster_str = 'Heroes 1+2+3, 2+3+4, 1+3+4 & 1+2+3+4 (+Rewiring)';
        top_code   = '1+2+3+4';
    else
        roster_str = 'Heroes 1+2, 2+4, 1+4 & 1+2+4';
        top_code   = '1+2+4';
    end
    text(axHdr, 0.50, 0.66, sprintf( ...
        'PARTIAL COALITIONS & PLUGGED LEAKS (%s — %s): %s vs. %+.1f%% CE (%+.1fB %s/yr) Big Prize (%s Retains %.0f%% Own = %.0f%% of Summit)', ...
        L.Profile_ID, r_sel, roster_str, summit_ce, summit_ce*NZD_Per_CE, c_iso, top_code, triad_ret, triad_sh), ...
        'Color', [1 1 1], 'FontSize', 12.6, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    text(axHdr, 0.50, 0.24, ...
        'Locked to Full 6-Hero Big-Prize Scale   |   [Colored Sub-Bars @ y=0] = Solo-Retained Base   |   [Hatched Gold Band] = Plugged-Leak Dividend From Teaming Up   |   [Crimson-Hatched Cutout] = Still Leaking   |   [Dashed Navy Silhouette] = Full 6-Hero Big Prize', ...
        'Color', [0.85, 0.96, 0.94], 'FontSize', 8.9, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Interpreter', 'none');

    col_x = [0.048, 0.524];
    row_y = [0.580, 0.206];
    pw    = 0.418;
    ph_ax = 0.322;

    min_neg_cb = min([ ...
        min(L.LTFM_Ann_Deficit_CE(m_pos_f)); ...
        -8.2; ...
        arrayfun(@(cs) min([cs.Total_Combo_Outlay_CE; cs.Net_Combo_LTFM_Kh_CE; cs.SoloSum_Net_LTFM_Kh_CE]), CB.Combos)]);
    y_p_bot = min(-9.5, floor((min_neg_cb - 0.8) * 2.0) / 2.0);
    y_p_top = max(33.5, round(summit_ce * 1.28 * 2.0) / 2.0);
    y_lims  = [y_p_bot, y_p_top];
    x_lims  = [-2, 62];

    m_split  = Yr_Mir <  t_join;
    m_join   = Yr_Mir >= t_join;
    dx_half  = 0.42; bw_half = 0.38; bw_join = 0.72;
    idx_j    = find(m_join); idx_sp = find(m_split);
    x_kh_env = Yr_Mir + dx_half * m_split;

    c_plug_fill = [0.98, 0.84, 0.26];
    c_plug_edge = [0.52, 0.34, 0.00];
    c_leak_fill = [1.00, 0.89, 0.90];
    c_leak_edge = [0.74, 0.10, 0.18];

    n_panels = min(4, numel(CB.Combos));
    for c = 1:n_panels
        r_i = ceil(c / 2);
        c_i = c - (r_i - 1) * 2;
        pos_rect = [col_x(c_i), row_y(r_i), pw, ph_ax];
        ax = axes('Parent', fig, 'Position', pos_rect);
        hold(ax, 'on');

        cs   = CB.Combos(c);
        pc   = pal_c(min(c, numel(pal_c)));
        n_ic = numel(cs.IntraCols);
        n_nc = numel(cs.NegCols);

        pos_cols = [pos18_colors(cs.IntraCols, :); c_plug_fill; c_leak_fill];
        neg_cols = neg7_colors(cs.NegCols, :);

        % Ghost Big-Prize 6-Hero Summit silhouette across full 60-year horizon:
        x_poly = [x_kh_env(:)', fliplr(x_kh_env(:)')];
        y_poly = [zeros(1, numel(x_kh_env)), fliplr(cs.Team_BigPrize_Kh_CE(:)')];
        fill(ax, x_poly, y_poly, [0.83, 0.88, 0.94], 'FaceAlpha', 0.28, 'EdgeColor', 'none', 'HandleVisibility', 'off');

        % Decadal Crisis & LTFM Sinkhole Reference Band:
        fill(ax, [-2.5, 62.5, 62.5, -2.5], [-8.2, -8.2, -6.3, -6.3], [0.96 0.89 0.86], ...
            'FaceAlpha', 0.38, 'EdgeColor', [0.72 0.34 0.28], 'LineStyle', ':', 'LineWidth', 0.7, 'HandleVisibility', 'off');

        % Left Half-Bars (Single-Phase Yrs 0..14)
        b1s = bar(ax, Yr_Mir(m_split) - dx_half, cs.Pos_Combo_Stack_Mir(m_split, :), 'stacked', 'BarWidth', bw_half, ...
            'EdgeColor', [0.35 0.35 0.38], 'LineWidth', 0.30, 'HandleVisibility', 'off');
        for k = 1:(n_ic + 2), set(b1s(k), 'FaceColor', pos_cols(k, :)); end
        set(b1s(n_ic + 1), 'EdgeColor', c_plug_edge, 'LineWidth', 0.45);
        set(b1s(n_ic + 2), 'EdgeColor', c_leak_edge, 'LineWidth', 0.45);

        bn1 = bar(ax, Yr_Mir(m_split) - dx_half, cs.Neg_Combo_Stack_Mir(m_split, :), 'stacked', 'BarWidth', bw_half, ...
            'EdgeColor', [0.35 0.35 0.38], 'LineWidth', 0.30, 'HandleVisibility', 'off');
        for k = 1:n_nc, set(bn1(k), 'FaceColor', neg_cols(k, :)); end

        % Right Half-Bars (Te Kahui Waka Yrs 0..14)
        bsp = bar(ax, Yr_Mir(m_split) + dx_half, cs.Pos_Combo_Stack_Kh(m_split, :), 'stacked', 'BarWidth', bw_half, ...
            'EdgeColor', [0.18 0.18 0.20], 'LineWidth', 0.38, 'HandleVisibility', 'off');
        for k = 1:(n_ic + 2), set(bsp(k), 'FaceColor', pos_cols(k, :)); end
        set(bsp(n_ic + 1), 'EdgeColor', c_plug_edge, 'LineWidth', 0.55);
        set(bsp(n_ic + 2), 'EdgeColor', c_leak_edge, 'LineWidth', 0.55);

        bns = bar(ax, Yr_Mir(m_split) + dx_half, cs.Neg_Combo_Stack_Kh(m_split, :), 'stacked', 'BarWidth', bw_half, ...
            'EdgeColor', [0.18 0.18 0.20], 'LineWidth', 0.38, 'HandleVisibility', 'off');
        for k = 1:n_nc, set(bns(k), 'FaceColor', neg_cols(k, :)); end

        % Unified Bars (Yrs 16..60)
        bpj = bar(ax, Yr_Mir(m_join), cs.Pos_Combo_Stack_Kh(m_join, :), 'stacked', 'BarWidth', bw_join, ...
            'EdgeColor', [0.18 0.18 0.20], 'LineWidth', 0.42);
        for k = 1:(n_ic + 2), set(bpj(k), 'FaceColor', pos_cols(k, :)); end
        for k = 1:n_ic,       set(bpj(k), 'EdgeColor', pc.Dark,         'LineWidth', 0.60); end
        set(bpj(n_ic + 1), 'EdgeColor', c_plug_edge, 'LineWidth', 0.70);
        set(bpj(n_ic + 2), 'EdgeColor', c_leak_edge, 'LineWidth', 0.65);

        bnj = bar(ax, Yr_Mir(m_join), cs.Neg_Combo_Stack_Kh(m_join, :), 'stacked', 'BarWidth', bw_join, ...
            'EdgeColor', [0.18 0.18 0.20], 'LineWidth', 0.42);
        for k = 1:n_nc, set(bnj(k), 'FaceColor', neg_cols(k, :), 'EdgeColor', pc.Dark, 'LineWidth', 0.58); end

        % Hatch any intra-silo Hatched Caps (Hero 3 L12E Fuel-Bill Cap), Plugged-Leak Gold (-0.64), & Still-Leaking Crimson (+0.72):
        cum_kh  = [zeros(numel(Yr_Mir), 1), cumsum(cs.Pos_Combo_Stack_Kh,  2)];
        cum_mir = [zeros(numel(Yr_Mir), 1), cumsum(cs.Pos_Combo_Stack_Mir, 2)];
        for k = 1:n_ic
            if cs.IntraIsHatched(k)
                local_hatch_vec_c(ax, Yr_Mir(idx_j)',            bw_join*2.0, cum_kh(idx_j,  k)', cs.Pos_Combo_Stack_Kh(idx_j,  k)', 0.82, -0.68, pc.Dark);
                local_hatch_vec_c(ax, (Yr_Mir(idx_sp)+dx_half)', bw_half*2.0, cum_kh(idx_sp, k)', cs.Pos_Combo_Stack_Kh(idx_sp, k)', 0.62, -0.68, pc.Dark);
            end
        end
        idx_pl  = n_ic + 1;
        idx_lk  = n_ic + 2;

        local_hatch_vec_c(ax, Yr_Mir(idx_j)',            bw_join*2.0, cum_kh(idx_j,   idx_pl)', cs.Pos_Combo_Stack_Kh(idx_j,   idx_pl)', 0.78, -0.64, c_plug_edge);
        local_hatch_vec_c(ax, (Yr_Mir(idx_sp)+dx_half)', bw_half*2.0, cum_kh(idx_sp,  idx_pl)', cs.Pos_Combo_Stack_Kh(idx_sp,  idx_pl)', 0.58, -0.64, c_plug_edge);
        local_hatch_vec_c(ax, (Yr_Mir(idx_sp)-dx_half)', bw_half*2.0, cum_mir(idx_sp, idx_pl)', cs.Pos_Combo_Stack_Mir(idx_sp, idx_pl)', 0.58, -0.64, c_plug_edge);

        local_hatch_vec_c(ax, Yr_Mir(idx_j)',            bw_join*2.0, cum_kh(idx_j,   idx_lk)', cs.Pos_Combo_Stack_Kh(idx_j,   idx_lk)', 0.80,  0.72, c_leak_edge);
        local_hatch_vec_c(ax, (Yr_Mir(idx_sp)+dx_half)', bw_half*2.0, cum_kh(idx_sp,  idx_lk)', cs.Pos_Combo_Stack_Kh(idx_sp,  idx_lk)', 0.60,  0.72, c_leak_edge);
        local_hatch_vec_c(ax, (Yr_Mir(idx_sp)-dx_half)', bw_half*2.0, cum_mir(idx_sp, idx_lk)', cs.Pos_Combo_Stack_Mir(idx_sp, idx_lk)', 0.60,  0.72, c_leak_edge);

        % Trajectories: Big Prize Summit, Combo Retained, Solo-Sum Retained, & Combo Net of LTFM:
        h_prize = plot(ax, x_kh_env, cs.Team_BigPrize_Kh_CE, '--', 'Color', [0.10, 0.22, 0.40], 'LineWidth', 2.0, ...
            'DisplayName', sprintf('6-Hero Big Prize (%+.1f%% CE | %+.1fB/yr)', summit_ce, summit_ce*NZD_Per_CE));
        plot(ax, x_kh_env, cs.SoloSum_Retained_Kh_CE, ':', 'Color', [0.30, 0.30, 0.34], 'LineWidth', 1.5, 'HandleVisibility', 'off');
        h_ret = plot(ax, x_kh_env, cs.Retained_Combo_Kh_CE, '-', 'Color', pc.Dark, 'LineWidth', 2.35, ...
            'DisplayName', sprintf('Combo Retained: %+.2f%% CE (%+.1fB/yr | %.0f%% Own)', ...
            cs.Retained_Yr60_CE, cs.Retained_Yr60_CE*NZD_Per_CE, cs.Retention_Yr60_Pct));
        h_net = plot(ax, x_kh_env, cs.Net_Combo_LTFM_Kh_CE, '-.', 'Color', [0.64, 0.04, 0.14], 'LineWidth', 2.15, ...
            'DisplayName', sprintf('Combo Net of %s: %+.1f%% (2040) -> %+.2f%% (Yr 60)', ...
            fisc_lbl, cs.Net_LTFM_Yr14_CE, cs.Net_LTFM_Yr60_CE));
        plot(ax, L.Yr_Fine(m_pos_f), L.LTFM_Ann_Deficit_CE(m_pos_f), ':', 'Color', [0.76 0.04 0.12], 'LineWidth', 1.7, 'HandleVisibility', 'off');

        % Vertical Bracket Plunging Through Leakage to Retained Curve (Label Kept in Open Gap Above Leakage Bars):
        [~, i_56] = min(abs(Yr_Mir - 56.0));
        y_ret_56  = cs.Retained_Combo_Kh_CE(i_56);
        y_prz_56  = cs.Team_BigPrize_Kh_CE(i_56);
        y_grs_56  = cs.Gross_Combo_Kh_CE(i_56);
        plot(ax, [56.0, 56.0], [y_ret_56 + 0.60, y_prz_56 - 0.55], ':', ...
            'Color', [0.14, 0.28, 0.46], 'LineWidth', 1.65, 'HandleVisibility', 'off');
        gap_b = (y_prz_56 - y_ret_56) * NZD_Per_CE;
        text(ax, 54.8, 0.5 * (max(y_grs_56, y_ret_56) + y_prz_56), ...
            sprintf('Still Wanting:\n-%0.1f%% CE (-%.1fB/yr)\nto Big Prize', y_prz_56 - y_ret_56, gap_b), ...
            'HorizontalAlignment', 'right', 'VerticalAlignment', 'middle', 'FontSize', 6.8, 'FontWeight', 'bold', ...
            'Color', [0.12, 0.24, 0.42], 'Interpreter', 'none');

        yline(ax, 0, 'k-', 'LineWidth', 1.4, 'HandleVisibility', 'off');
        xline(ax, 14.0, '--', 'Color', [0.00 0.54 0.80], 'LineWidth', 1.0, 'HandleVisibility', 'off');
        xline(ax, 25.0, 'b-.', 'LineWidth', 1.1, 'HandleVisibility', 'off');

        % Legend Handles (Solo-Retained Intra-Silo Base + Plugged-Leak Gold + Still-Leaking Crimson + Dedup Outlays):
        intra_leg_h = gobjects(1, n_ic);
        for k = 1:n_ic
            rep_h = bpj(k);
            val_k = cs.Pos_Combo_Stack_Kh(end, k);
            if abs(val_k) < 1e-3 && max(cs.Pos_Combo_Stack_Kh(m_split, k)) > 1e-3
                rep_h = bsp(k);
                set(rep_h, 'HandleVisibility', 'on');
            end
            set(rep_h, 'DisplayName', sprintf('%s (%+.2f%% Solo)', local_compact_lbl_c(cs.IntraLabels{k}), val_k));
            intra_leg_h(k) = rep_h;
        end

        h_plug = bpj(idx_pl);
        set(h_plug, 'DisplayName', sprintf('Plugged-Leak Dividend (%+.2f%% CE | %+.1fB/yr | %.0f%% Plugged)', ...
            cs.Plugged_Yr60_CE, cs.Plugged_Yr60_CE*NZD_Per_CE, cs.Leaks_Plugged_Yr60_Pct));

        h_leak = bpj(idx_lk);
        set(h_leak, 'DisplayName', sprintf('Still Leaking Without Full Team (-%.2f%% CE | -%.1fB/yr)', ...
            cs.Residual_Leak_Yr60_CE, cs.Residual_Leak_Yr60_CE*NZD_Per_CE));

        h_out = bnj(1);
        if abs(cs.Neg_Combo_Stack_Kh(end, 1)) < 1e-3 && max(abs(cs.Neg_Combo_Stack_Kh(m_split, 1))) > 1e-3
            h_out = bns(1);
            set(h_out, 'HandleVisibility', 'on');
        end
        set(h_out, 'DisplayName', sprintf('Deduplicated Outlays (%d): %.2fB %s/yr Pk | Payback: %s', ...
            n_nc, cs.Peak_Combo_Outlay_CE*NZD_Per_CE, c_iso, cs.Payback_Label));

        % Diagnostic Badge Above the Big-Prize Line:
        bdg_txt = sprintf([ ...
            '  %s  \n' ...
            '  Solos: %+.1fB + Plugged: %+.1fB = %+.1fB/yr (%.0f%% of %+.1fB Big Prize)  '], ...
            upper(cs.DiagnosticVerdict), ...
            cs.SoloSum_Yr60_CE*NZD_Per_CE, cs.Plugged_Yr60_CE*NZD_Per_CE, ...
            cs.Retained_Yr60_CE*NZD_Per_CE, cs.BigPrize_Share_Yr60_Pct, summit_ce*NZD_Per_CE);
        text(ax, 43.5, summit_ce + 0.85, bdg_txt, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 7.3, 'FontWeight', 'bold', ...
            'Color', pc.Dark, 'BackgroundColor', pc.RowBG, 'EdgeColor', pc.Core, 'LineWidth', 0.95, 'Margin', 2.0);

        % Whisker-Free Dual-Axis Frame (box off on ax + clean top border segment + axR on right):
        xlim(ax, x_lims); xticks(ax, 0:10:60);
        ylim(ax, [y_p_bot, y_p_top]);
        yticks(ax, ceil(y_p_bot / 5.0)*5.0 : 5 : floor(y_p_top / 5.0)*5.0);
        grid(ax, 'on'); box(ax, 'off');
        plot(ax, x_lims, [y_p_top, y_p_top], '-', 'Color', get(ax, 'XColor'), ...
            'LineWidth', get(ax, 'LineWidth'), 'Clipping', 'off', 'HandleVisibility', 'off');
        set(ax, 'FontSize', 8.4);
        title(ax, sprintf('Panel %d — %s', c, cs.Title), 'FontSize', 9.8, 'FontWeight', 'bold', 'Color', pc.Dark);
        if c_i == 1, ylabel(ax, 'Annual Flow (% CE/yr)', 'FontSize', 9.0, 'FontWeight', 'bold'); end
        if r_i == 2, xlabel(ax, 'Years From Partial-Coalition Launch (Non-Member Silos Frozen at SS0 | Yr 14 = 2040 | Yr 25 = SS2)', 'FontSize', 8.5, 'FontWeight', 'bold'); end

        yr_p_lim = [y_p_bot, y_p_top] * NZD_Per_CE;
        axR = axes('Parent', fig, 'Position', pos_rect, 'Color', 'none', ...
            'XLim', x_lims, 'YLim', yr_p_lim, 'YTick', local_nice_right_ticks_c(yr_p_lim(1), yr_p_lim(2)), ...
            'YAxisLocation', 'right', 'XTick', [], 'Box', 'off', 'FontSize', 8.2, 'HitTest', 'off');
        set(axR, 'XColor', 'none', 'YColor', [0.20 0.20 0.22]);
        if c_i == 2, ylabel(axR, sprintf('Annual Flow (%s B/yr)', c_iso), 'FontSize', 9.0, 'FontWeight', 'bold'); end

        leg_vec = [intra_leg_h, h_plug, h_leak, h_out, h_ret, h_net, h_prize];
        n_leg_c = 1;
        fs_leg  = 6.65;
        if numel(leg_vec) >= 14
            n_leg_c = 2;
            fs_leg  = 5.80;
        elseif numel(leg_vec) >= 11
            n_leg_c = 2;
            fs_leg  = 6.20;
        end
        lgd_p = legend(ax, leg_vec, 'Location', 'northwest', 'FontSize', fs_leg, 'NumColumns', n_leg_c);
        IGW_UI_Style('legend_alpha', lgd_p, 0.87);
    end

    axMat = axes('Parent', fig, 'Position', [0.048, 0.014, 0.894, 0.148]);
    local_draw_combo_matrix_a1(axMat, CB, pal_c);

    IGW_UI_Style('export_png', fig, f_out, 300);
    if strcmpi(vis_m, 'off') && ishandle(fig), close(fig); end
end

%% =========================================================================
%  BOTTOM 4-ROW PARTIAL-COALITION DIAGNOSTIC TABLE & VISUAL HELPERS
%  =========================================================================
function local_draw_combo_matrix_a1(ax, CB, pal_c)
    L     = CB.BaseLedger;
    T20E  = CB.Table20E_Summary;
    c_iso = L.Currency_ISO;
    n_r   = min(4, height(T20E));

    hold(ax, 'on');
    set(ax, 'XLim', [0, 1], 'YLim', [0, 1], 'XTick', [], 'YTick', [], 'Visible', 'off');
    y_hdr_top = 1.00;
    y_hdr_bot = 0.78;
    row_h     = (y_hdr_bot - 0.01) / n_r;
    col_x     = [0.000, 0.235, 0.375, 0.515, 0.650, 0.760, 1.000];
    max_chars = [52, 29, 29, 28, 22, 54];

    fill(ax, [0, 1, 1, 0], [y_hdr_bot, y_hdr_bot, y_hdr_top, y_hdr_top], [0.11, 0.21, 0.26], ...
        'EdgeColor', [0.06, 0.12, 0.16], 'LineWidth', 0.9);
    hdrs = { ...
        sprintf('PARTIAL COALITION (%s)', upper(L.Target_Region)), ...
        sprintf('SOLOS -> COMBO (%s/YR)', c_iso), ...
        sprintf('LEAKS PLUGGED (%s/YR)', c_iso), ...
        sprintf('STILL LEAKING (%s/YR)', c_iso), ...
        'BIG-PRIZE SHARE', ...
        'WHAT STILL LEAVES THE COMBINATION WANTING'};
    for c = 1:6
        text(ax, col_x(c) + 0.006, 0.5*(y_hdr_top + y_hdr_bot), hdrs{c}, ...
            'Color', [1 1 1], 'FontSize', 9.4, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end

    for r = 1:n_r
        pc = pal_c(min(r, numel(pal_c)));
        yt = y_hdr_bot - (r - 1) * row_h;
        yb = yt - row_h;
        fill(ax, [0, 1, 1, 0], [yb, yb, yt, yt], pc.RowBG, 'EdgeColor', [0.74, 0.78, 0.84], 'LineWidth', 0.55);
        fill(ax, [0, 0.005, 0.005, 0], [yb, yb, yt, yt], pc.Core, 'EdgeColor', 'none');

        sol_to_cb = sprintf('%+.1fB -> %+.1fB (%.0f%% own)', ...
            T20E.Sum_Of_Solos_Yr60_BCurr_Yr(r), T20E.Combo_Retained_Yr60_BCurr_Yr(r), T20E.Combo_Retention_Yr60_Pct(r));
        plug_s    = sprintf('%+.1fB/yr (%.0f%% of solo leaks)', ...
            T20E.Plugged_Leaks_Yr60_BCurr_Yr(r), T20E.Solo_Leaks_Plugged_Yr60_Pct(r));
        leak_s    = sprintf('-%.1fB/yr | Net LTFM %+.1f%%', ...
            T20E.Still_Leaking_Yr60_BCurr_Yr(r), T20E.Combo_Net_LTFM_Yr60_CE_Pct(r));
        prize_s   = sprintf('%.0f%% (-%.1fB gap)', ...
            T20E.Share_Of_BigPrize_Yr60_Pct(r), T20E.Gap_To_BigPrize_Yr60_BCurr_Yr(r));

        vals = { ...
            sprintf('P%d. %s', r, T20E.Hero_Combination{r}), ...
            sol_to_cb, plug_s, leak_s, prize_s, ...
            T20E.What_Still_Leaves_Them_Wanting{r}};
        ym = 0.5 * (yt + yb);
        for c = 1:6
            fw = 'normal';
            fg = [0.12, 0.14, 0.18];
            if c == 1
                fw = 'bold'; fg = pc.Dark;
            elseif c == 3
                fw = 'bold'; fg = [0.50, 0.32, 0.00];
            elseif c == 4
                fw = 'bold'; fg = [0.58, 0.06, 0.14];
            elseif c == 5
                fw = 'bold'; fg = [0.10, 0.24, 0.42];
            end
            text(ax, col_x(c) + 0.007, ym, local_wrap_2line_c(vals{c}, max_chars(c)), ...
                'Color', fg, 'FontSize', 8.8, 'FontWeight', fw, ...
                'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
        end
    end
    for c = 2:6
        plot(ax, [col_x(c), col_x(c)], [y_hdr_bot - n_r*row_h, y_hdr_top], '-', 'Color', [0.70, 0.75, 0.82], 'LineWidth', 0.6);
    end
end

function [pos18_colors, neg7_colors] = local_canonical_stack_colors_c(Wed_Idx)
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
    arts4_colors   = 0.68 * wedge_colors_4 + 0.32 * ones(4, 3);
    c_exergy_core  = [0.02, 0.66, 0.90];
    c_exergy_cap   = [0.64, 0.90, 0.99];
    c_exergy_inv   = [0.00, 0.56, 0.82];

    pos13_colors = [layer_colors(1:4, :); c_pale_purple_pos; layer_colors(5, :); ...
                    layer_colors(6, :); c_exergy_core; layer_colors(7:11, :)];
    pos18_colors = [pos13_colors; arts4_colors; c_exergy_cap];
    neg7_colors  = [0.78, 0.12, 0.18; 0.92, 0.38, 0.22; c_pale_purple_neg; ...
                    0.58, 0.20, 0.62; 0.38, 0.44, 0.46; c_exergy_inv; 0.00, 0.72, 0.36];
end

function P = local_combo_palettes_c()
    P = repmat(struct(), 4, 1);
    % 1+2: Cerulean-Emerald Teal
    P(1).Core = [0.12, 0.54, 0.58]; P(1).Dark = [0.05, 0.28, 0.32]; P(1).RowBG = [0.91, 0.97, 0.97];
    % 2+4: Jade-Terracotta Olive
    P(2).Core = [0.44, 0.48, 0.28]; P(2).Dark = [0.24, 0.28, 0.12]; P(2).RowBG = [0.96, 0.97, 0.91];
    % 1+4: Navy-Vermilion Slate
    P(3).Core = [0.52, 0.28, 0.46]; P(3).Dark = [0.28, 0.12, 0.26]; P(3).RowBG = [0.97, 0.93, 0.96];
    % 1+2+4: Core SS1 Triad Royal Teal-Gold
    P(4).Core = [0.10, 0.46, 0.64]; P(4).Dark = [0.04, 0.24, 0.38]; P(4).RowBG = [0.90, 0.96, 1.00];
end

function s_out = local_compact_lbl_c(s_in)
    s_out = regexprep(s_in, '\s*\(Isolated\)', '');
    s_out = regexprep(s_in, '\s*\(Hatched\)', '');
    if numel(s_out) > 36
        s_out = [s_out(1:33), '...'];
    end
end

function local_hatch_vec_c(ax, x_centers, bar_w, y_base_vec, cap_vec, dx_step, slope_yx, line_col)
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
        span_y = (yt - yb) + abs(slope_yx) * (xr - xl);
        n_diag = max(2, ceil(span_y / max(0.15, abs(slope_yx) * dx_step)));
        for d = 0:n_diag
            if slope_yx >= 0
                c0 = yb - abs(slope_yx) * (xr - xl) + d * abs(slope_yx) * dx_step;
            else
                c0 = yb + d * abs(slope_yx) * dx_step;
            end
            x1 = xl; y1 = c0;
            x2 = xr; y2 = c0 + slope_yx * (xr - xl);
            t0 = 0.0; t1 = 1.0;
            dy = y2 - y1;
            if abs(dy) > 1e-12
                ty_lo = (yb - y1) / dy;
                ty_hi = (yt - y1) / dy;
                t0 = max(t0, min(ty_lo, ty_hi));
                t1 = min(t1, max(ty_lo, ty_hi));
            elseif y1 < yb || y1 > yt
                continue;
            end
            if t1 > t0 + 1e-6
                xs = [xs, x1 + t0*(x2 - x1), x1 + t1*(x2 - x1), NaN]; %#ok<AGROW>
                ys = [ys, y1 + t0*dy,        y1 + t1*dy,        NaN]; %#ok<AGROW>
            end
        end
    end
    if ~isempty(xs)
        plot(ax, xs, ys, '-', 'Color', line_col, 'LineWidth', 0.65, 'HandleVisibility', 'off');
    end
end

function out_s = local_wrap_2line_c(in_s, max_len)
    if numel(in_s) <= max_len
        out_s = in_s;
        return;
    end
    sp = find(in_s == ' ');
    sp_ok = sp(sp <= max_len);
    if isempty(sp_ok), cut = sp(1); else, cut = sp_ok(end); end
    out_s = sprintf('%s\n%s', strtrim(in_s(1:cut-1)), strtrim(in_s(cut+1:end)));
end

function yt = local_nice_right_ticks_c(y_lo, y_hi)
    span = y_hi - y_lo;
    if span > 140.0
        st = 20.0;
    elseif span > 55.0
        st = 10.0;
    elseif span > 25.0
        st = 5.0;
    elseif span > 10.0
        st = 2.0;
    else
        st = 1.0;
    end
    yt = (ceil(y_lo / st) * st) : st : (floor(y_hi / st) * st);
end
