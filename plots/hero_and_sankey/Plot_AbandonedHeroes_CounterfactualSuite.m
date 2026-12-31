function Out = Plot_AbandonedHeroes_CounterfactualSuite(Params, Opts)
%% CHART B A1 POSTER RENDERER: 'THE FATES OF THE ABANDONED HEROES' (6 SOLO COUNTERFACTUALS)
% File: plots/hero_and_sankey/Plot_AbandonedHeroes_CounterfactualSuite.m
% Paired A1 Landscape 6-Panel Counterfactual Companion to 'Six Heroes, One Summit':
%   - Locks all 6 panels to a consistent y-axis scale governed strictly by Heroes 1-5,
%     the default LTFM / crisis sinkhole, and the full Ghost Team Summit (+26.9% CE).
%   - When Hero 6's unfunded SS2 tax/pension promise drives Sovereign Debt-to-GDP past
%     300%, their hero's journey ends at a crimson insolvency cliff while the Ghost Team
%     Summit continues overhead to show what cooperation would have unlocked.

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

ab_opts           = Opts;
ab_opts.Write_CSV = true;
AB        = Compute_Abandoned_Hero_Counterfactual_Ledger(Params, ab_opts);
H         = AB.HeroViews;
L         = AB.BaseLedger;
OutputDir = Resolve_IGW_OutputDir('', L.Profile_ID);
r_sel     = L.Target_Region;
if L.Col_Idx == 5
    Reg_File_Suffix = L.AnchorTag;
else
    Reg_File_Suffix = sprintf('%s_%s', r_sel, L.AnchorTag);
end

fprintf('  -> Exported Table 20D (Abandoned Heroes Counterfactual Summary) to: %s\n', AB.CSV_Path);

[pos18_colors, neg7_colors] = local_canonical_stack_colors_b(L.Wed_Idx);
pal = local_hero_palettes_b();

f_a1_aban = fullfile(OutputDir, sprintf('Fig_MirrorHero_A1_AbandonedHeroes_Fates_%s.png', Reg_File_Suffix));
y_lims    = local_render_a1_abandoned_poster(AB, pal, pos18_colors, neg7_colors, f_a1_aban, vis_m);
fprintf('  -> Saved Chart B A1 Abandoned-Heroes Counterfactual Poster (%s) to: %s\n', r_sel, f_a1_aban);

Out = struct();
Out.AbandonedLedger    = AB;
Out.HeroViews          = H;
Out.Table20D_Summary   = AB.Table20D_Summary;
Out.CSV_Summary        = AB.CSV_Path;
Out.Fig_A1_Abandoned   = f_a1_aban;
Out.Panel_YLim         = y_lims;
end

%% =========================================================================
%  RENDER A1 6-PANEL COUNTERFACTUAL POSTER ('FATES OF THE ABANDONED HEROES')
%  =========================================================================
function y_lims = local_render_a1_abandoned_poster(AB, pal, pos18_colors, neg7_colors, f_out, vis_m)
    H          = AB.HeroViews;
    L          = AB.BaseLedger;
    Yr_Mir     = L.Yr_Mir;
    NZD_Per_CE = L.Curr_Per_CE;
    c_iso      = L.Currency_ISO;
    r_sel      = L.Target_Region;
    fisc_lbl   = L.Fiscal_Baseline_Label;
    t_join     = L.t_join;
    m_pos_f    = L.Yr_Fine >= 0;

    fig = IGW_UI_Style('figure_iso', 'A1_landscape', ...
        'Name', sprintf('Fig_MirrorHero_A1_AbandonedHeroes_%s', L.AnchorTag), 'Visible', vis_m);

    axHdr = axes('Parent', fig, 'Position', [0.035, 0.936, 0.930, 0.054], 'Visible', 'off');
    hold(axHdr, 'on'); set(axHdr, 'XLim', [0, 1], 'YLim', [0, 1]);
    fill(axHdr, [0, 1, 1, 0], [0, 0, 1, 1], [0.22, 0.09, 0.13], 'EdgeColor', [0.14, 0.05, 0.08], 'LineWidth', 1.0);
    summit_ce    = H.Heroes(1).Team_Summit_Kh_CE(end);
    mean_ret25_5 = mean(AB.Table20D_Summary.Retention_PV25_Pct(1:5));
    mean_ret60_5 = mean(AB.Table20D_Summary.Retention_Yr60_Pct(1:5));
    text(axHdr, 0.50, 0.66, sprintf( ...
        'THE FATES OF THE ABANDONED HEROES (%s — %s): Solo Counterfactuals vs. %+.1f%% CE (%+.1fB %s/yr) Cooperative Summit (Heroes 1-5 Retention: %.0f%% PV25 -> %.0f%% Yr 60)', ...
        L.Profile_ID, r_sel, summit_ce, summit_ce*NZD_Per_CE, c_iso, mean_ret25_5, mean_ret60_5), ...
        'Color', [1 1 1], 'FontSize', 12.6, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    text(axHdr, 0.50, 0.24, ...
        'Consistent Scale Locked to Heroes 1-5 + LTFM Sinkhole + Ghost Team Summit   |   [Colored Sub-Bars] = Retained Intra-Silo & Selfish Wedge   |   [Crimson Hatch] = Abandonment Leakage   |   [Panel 6 Stop Cliff] = Debt > 300% GDP Ends Hero''s Journey', ...
        'Color', [1.00, 0.88, 0.88], 'FontSize', 8.9, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Interpreter', 'none');

    col_x = [0.042, 0.364, 0.686];
    row_y = [0.585, 0.212];
    pw    = 0.266;
    ph_ax = 0.318;

    % Lock shared vertical scale strictly to Heroes 1-5 + Default LTFM/Crisis Sinkhole + Ghost Team Summit:
    min_h15_ltfm = min([ ...
        min(L.LTFM_Ann_Deficit_CE(m_pos_f)); ...
        -8.2; ...
        arrayfun(@(ah) min([ah.Total_Solo_Neg_Kh_CE; ah.Net_Abandoned_LTFM_Kh_CE]), AB.AbandonedHeroes(1:5))]);
    y_p_bot = min(-9.5, floor((min_h15_ltfm - 0.8) * 2.0) / 2.0);
    y_p_top = max(33.5, round(summit_ce * 1.28 * 2.0) / 2.0);
    y_lims  = [y_p_bot, y_p_top];

    m_split  = Yr_Mir <  t_join;
    m_join   = Yr_Mir >= t_join;
    dx_half  = 0.42; bw_half = 0.38; bw_join = 0.72;
    idx_j    = find(m_join); idx_sp = find(m_split);
    x_kh_env = Yr_Mir + dx_half * m_split;

    c_leak_fill   = [1.00, 0.89, 0.90];
    c_leak_edge   = [0.74, 0.10, 0.18];
    c_spiral_fill = [0.46, 0.06, 0.14];

    for h = 1:6
        r_i = ceil(h / 3);
        c_i = h - (r_i - 1) * 3;
        pos_rect = [col_x(c_i), row_y(r_i), pw, ph_ax];
        ax = axes('Parent', fig, 'Position', pos_rect);
        hold(ax, 'on');

        ah      = AB.AbandonedHeroes(h);
        ph      = pal(h);
        n_intra = numel(ah.IntraCols);
        n_hneg  = numel(ah.HeroNegCols);
        m_act   = ah.Active_Mask_Kh;

        intra_cols_rgb = pos18_colors(ah.IntraCols, :);
        pos_s_cols     = [intra_cols_rgb; c_leak_fill];
        neg_s_cols     = [neg7_colors(ah.HeroNegCols, :); c_spiral_fill];

        % Clamp negative spiral display strictly inside shared y_p_bot so Hero 6 never distorts panel scale:
        Neg_Disp_Kh  = local_clamp_neg_stack_b(ah.Neg_Solo_Stack_Kh,  y_p_bot);
        Neg_Disp_Mir = local_clamp_neg_stack_b(ah.Neg_Solo_Stack_Mir, y_p_bot);

        % Ghost Cooperative Summit silhouette across all 60 years ('what we could have had together'):
        x_poly = [x_kh_env(:)', fliplr(x_kh_env(:)')];
        y_poly = [zeros(1, numel(x_kh_env)), fliplr(ah.Team_Ghost_Summit_Kh_CE(:)')];
        fill(ax, x_poly, y_poly, [0.83, 0.88, 0.94], 'FaceAlpha', 0.28, 'EdgeColor', 'none', 'HandleVisibility', 'off');

        % If Hero's Journey Ends (Debt > 300% GDP), shade the post-termination insolvency zone:
        if ah.Journey_Ended && isfinite(ah.Journey_End_Yr)
            x_stop = ah.Journey_End_Yr;
            fill(ax, [x_stop, 62.0, 62.0, x_stop], [y_p_bot, y_p_bot, summit_ce, summit_ce], ...
                [0.95, 0.89, 0.90], 'FaceAlpha', 0.52, 'EdgeColor', 'none', 'HandleVisibility', 'off');
        end

        % Default Decadal Crisis Haircut & LTFM Sinkhole Reference Band:
        fill(ax, [-2.5, 62.5, 62.5, -2.5], [-8.2, -8.2, -6.3, -6.3], [0.96 0.89 0.86], ...
            'FaceAlpha', 0.38, 'EdgeColor', [0.72 0.34 0.28], 'LineStyle', ':', 'LineWidth', 0.7, 'HandleVisibility', 'off');

        % Left Half-Bars (Single-Phase Yrs 0..14)
        b1s = bar(ax, Yr_Mir(m_split) - dx_half, ah.Pos_Solo_Stack_Mir(m_split, :), 'stacked', 'BarWidth', bw_half, ...
            'EdgeColor', [0.35 0.35 0.38], 'LineWidth', 0.30, 'HandleVisibility', 'off');
        for k = 1:(n_intra + 1), set(b1s(k), 'FaceColor', pos_s_cols(k, :)); end
        set(b1s(n_intra + 1), 'EdgeColor', c_leak_edge, 'LineWidth', 0.45);

        bn1 = bar(ax, Yr_Mir(m_split) - dx_half, Neg_Disp_Mir(m_split, :), 'stacked', 'BarWidth', bw_half, ...
            'EdgeColor', [0.35 0.35 0.38], 'LineWidth', 0.30, 'HandleVisibility', 'off');
        for k = 1:(n_hneg + 1), set(bn1(k), 'FaceColor', neg_s_cols(k, :)); end

        % Right Half-Bars (Te Kahui Waka Yrs 0..14)
        bsp = bar(ax, Yr_Mir(m_split) + dx_half, ah.Pos_Solo_Stack_Kh(m_split, :), 'stacked', 'BarWidth', bw_half, ...
            'EdgeColor', [0.18 0.18 0.20], 'LineWidth', 0.40, 'HandleVisibility', 'off');
        for k = 1:(n_intra + 1), set(bsp(k), 'FaceColor', pos_s_cols(k, :)); end
        set(bsp(n_intra + 1), 'EdgeColor', c_leak_edge, 'LineWidth', 0.55);

        bns = bar(ax, Yr_Mir(m_split) + dx_half, Neg_Disp_Kh(m_split, :), 'stacked', 'BarWidth', bw_half, ...
            'EdgeColor', [0.18 0.18 0.20], 'LineWidth', 0.40, 'HandleVisibility', 'off');
        for k = 1:(n_hneg + 1), set(bns(k), 'FaceColor', neg_s_cols(k, :)); end

        % Unified Bars (Yrs 16..60 — zeroed beyond Journey_End_Yr if journey ended)
        bpj = bar(ax, Yr_Mir(m_join), ah.Pos_Solo_Stack_Kh(m_join, :), 'stacked', 'BarWidth', bw_join, ...
            'EdgeColor', [0.18 0.18 0.20], 'LineWidth', 0.42);
        for k = 1:(n_intra + 1), set(bpj(k), 'FaceColor', pos_s_cols(k, :)); end
        for k = 1:n_intra,       set(bpj(k), 'EdgeColor', ph.Dark,     'LineWidth', 0.65); end
        set(bpj(n_intra + 1), 'EdgeColor', c_leak_edge, 'LineWidth', 0.65);

        bnj = bar(ax, Yr_Mir(m_join), Neg_Disp_Kh(m_join, :), 'stacked', 'BarWidth', bw_join, ...
            'EdgeColor', [0.18 0.18 0.20], 'LineWidth', 0.42);
        for k = 1:(n_hneg + 1), set(bnj(k), 'FaceColor', neg_s_cols(k, :)); end
        for k = 1:n_hneg,       set(bnj(k), 'EdgeColor', ph.Dark,     'LineWidth', 0.60); end

        % Hatch any intra-stack Hatched Caps (slope -0.68) AND the Crimson Abandonment Leakage Cutout (slope +0.72):
        cum_pos_kh  = [zeros(numel(Yr_Mir), 1), cumsum(ah.Pos_Solo_Stack_Kh,  2)];
        cum_pos_mir = [zeros(numel(Yr_Mir), 1), cumsum(ah.Pos_Solo_Stack_Mir, 2)];
        for k = 1:n_intra
            if ah.IntraIsHatched(k)
                local_hatch_vec_b(ax, Yr_Mir(idx_j)',            bw_join*2.0, cum_pos_kh(idx_j,  k)', ah.Pos_Solo_Stack_Kh(idx_j,  k)', 0.85, -0.68, ph.Dark);
                local_hatch_vec_b(ax, (Yr_Mir(idx_sp)+dx_half)', bw_half*2.0, cum_pos_kh(idx_sp, k)', ah.Pos_Solo_Stack_Kh(idx_sp, k)', 0.65, -0.68, ph.Dark);
            end
        end
        idx_lk = n_intra + 1;
        local_hatch_vec_b(ax, Yr_Mir(idx_j)',            bw_join*2.0, cum_pos_kh(idx_j,   idx_lk)', ah.Pos_Solo_Stack_Kh(idx_j,   idx_lk)', 0.82, 0.72, c_leak_edge);
        local_hatch_vec_b(ax, (Yr_Mir(idx_sp)+dx_half)', bw_half*2.0, cum_pos_kh(idx_sp,  idx_lk)', ah.Pos_Solo_Stack_Kh(idx_sp,  idx_lk)', 0.62, 0.72, c_leak_edge);
        local_hatch_vec_b(ax, (Yr_Mir(idx_sp)-dx_half)', bw_half*2.0, cum_pos_mir(idx_sp, idx_lk)', ah.Pos_Solo_Stack_Mir(idx_sp, idx_lk)', 0.62, 0.72, c_leak_edge);

        % Active-window masks for curves (stop cleanly with an 'X' when Debt > 300% GDP ends the journey):
        ret_plot_ce   = ah.Retained_Gross_Kh_CE;
        net_plot_ce   = max(y_p_bot, ah.Net_Abandoned_LTFM_Kh_CE);
        gross_plot_ce = ah.Gross_Direct_Kh_CE;
        if ah.Journey_Ended
            ret_plot_ce(~m_act)   = NaN;
            net_plot_ce(~m_act)   = NaN;
            gross_plot_ce(~m_act) = NaN;
        end

        h_ghost = plot(ax, x_kh_env, ah.Team_Ghost_Summit_Kh_CE, '--', 'Color', [0.24, 0.34, 0.48], 'LineWidth', 1.85, ...
            'DisplayName', sprintf('Cooperative 6-Hero Summit (%+.1f%% CE | %+.1fB/yr)', summit_ce, summit_ce*NZD_Per_CE));
        plot(ax, x_kh_env, gross_plot_ce, ':', 'Color', ph.Dark, 'LineWidth', 1.3, 'HandleVisibility', 'off');

        if ah.Journey_Ended
            ret_lbl = sprintf('Retained Pre-Stop (Yr %.0f): %+.2f%% CE', ah.Journey_End_Yr, ah.Retained_End_CE);
            net_lbl = sprintf('Net of %s: %+.1f%% (2040) -> Stops Yr %.0f (>%.0f%% Debt)', ...
                fisc_lbl, ah.Net_LTFM_Yr14_CE, ah.Journey_End_Yr, ah.Debt_Stop_PctGDP);
        else
            ret_lbl = sprintf('Retained Gross: %+.2f%% CE (%.0f%% of Sealed Yr 60)', ah.Retained_Yr60_CE, ah.Retention_Yr60_Pct);
            net_lbl = sprintf('Abandoned Net of %s: %+.2f%% (2040) -> %+.2f%% (Yr 60)', fisc_lbl, ah.Net_LTFM_Yr14_CE, ah.Net_LTFM_Yr60_CE);
        end
        h_ret = plot(ax, x_kh_env, ret_plot_ce, '-',  'Color', ph.Dark,            'LineWidth', 2.2, 'DisplayName', ret_lbl);
        h_net = plot(ax, x_kh_env, net_plot_ce, '-.', 'Color', [0.64, 0.04, 0.14], 'LineWidth', 2.2, 'DisplayName', net_lbl);
        plot(ax, L.Yr_Fine(m_pos_f), L.LTFM_Ann_Deficit_CE(m_pos_f), ':', 'Color', [0.76 0.04 0.12], 'LineWidth', 1.75, 'HandleVisibility', 'off');

        % Vertical Cooperation Gap indicator at Yr 56 (or Journey-End Insolvency Cliff for Hero 6):
        if ah.Journey_Ended && isfinite(ah.Journey_End_Yr)
            i_e    = ah.Last_Active_Idx;
            x_stop = ah.Journey_End_Yr;
            plot(ax, [x_stop, x_stop], [y_p_bot, summit_ce], '-', 'Color', [0.72, 0.06, 0.14], 'LineWidth', 2.1, 'HandleVisibility', 'off');
            plot(ax, x_kh_env(i_e), net_plot_ce(i_e), 'x', 'Color', [0.72, 0.06, 0.14], 'MarkerSize', 9.0, 'LineWidth', 2.4, 'HandleVisibility', 'off');
            plot(ax, x_kh_env(i_e), ret_plot_ce(i_e), 'x', 'Color', ph.Dark,            'MarkerSize', 8.0, 'LineWidth', 2.1, 'HandleVisibility', 'off');

            x_mid_dead = min(57.0, max(x_stop + 9.0, 0.5 * (x_stop + 60.0)));
            stop_box   = sprintf('  HERO''S JOURNEY ENDS  \n  Yr %.0f: Debt > %.0f%% of GDP  \n  Unfunded SS2 promise  \n  hits insolvency cliff  ', ...
                x_stop, ah.Debt_Stop_PctGDP);
            text(ax, x_mid_dead, 0.44 * summit_ce, stop_box, ...
                'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'FontSize', 6.8, 'FontWeight', 'bold', ...
                'Color', [0.48, 0.04, 0.10], 'BackgroundColor', [1.00, 0.96, 0.96], ...
                'EdgeColor', [0.72, 0.06, 0.14], 'LineWidth', 1.1, 'Margin', 2.0);
        else
            [~, i_56] = min(abs(Yr_Mir - 56.0));
            y_ret_56  = ah.Retained_Gross_Kh_CE(i_56);
            y_sum_56  = ah.Team_Ghost_Summit_Kh_CE(i_56);
            plot(ax, [56.0, 56.0], [y_ret_56 + 0.6, y_sum_56 - 0.6], ':', 'Color', [0.28, 0.38, 0.52], 'LineWidth', 1.35, 'HandleVisibility', 'off');
            gap_ce = y_sum_56 - y_ret_56;
            text(ax, 54.8, 0.5 * (y_ret_56 + y_sum_56), sprintf('Lost Team\n+%0.1f%% CE', gap_ce), ...
                'HorizontalAlignment', 'right', 'VerticalAlignment', 'middle', 'FontSize', 6.2, 'FontWeight', 'bold', ...
                'Color', [0.24, 0.34, 0.48], 'Interpreter', 'none');
        end

        yline(ax, 0, 'k-', 'LineWidth', 1.4, 'HandleVisibility', 'off');
        xline(ax, 14.0, '--', 'Color', [0.00 0.54 0.80], 'LineWidth', 1.0, 'HandleVisibility', 'off');
        xline(ax, 25.0, 'b-.', 'LineWidth', 1.1, 'HandleVisibility', 'off');

        % Compact Intra-Silo + Leakage + Outlay Legend Handles:
        i_ref_leg   = ah.Last_Active_Idx;
        intra_leg_h = gobjects(1, n_intra);
        for k = 1:n_intra
            rep_h = bpj(k);
            val_k = ah.Pos_Solo_Stack_Kh(i_ref_leg, k);
            if abs(val_k) < 1e-3 && max(ah.Pos_Solo_Stack_Kh(m_split, k)) > 1e-3
                rep_h = bsp(k);
                set(rep_h, 'HandleVisibility', 'on');
            end
            short_in = local_compact_layer_label_b(ah.IntraLabels{k});
            set(rep_h, 'DisplayName', sprintf('%s (%+.2f%% Ret.)', short_in, val_k));
            intra_leg_h(k) = rep_h;
        end
        h_leak_bar = bpj(idx_lk);
        set(h_leak_bar, 'DisplayName', sprintf('Abandonment Leakage (-%.2f%% CE | -%.1fB/yr)', ...
            ah.Leakage_End_CE, ah.Leakage_End_CE*NZD_Per_CE));

        h_out_rep = bnj(1);
        if max(abs(Neg_Disp_Kh(m_join, 1))) < 1e-3 && max(abs(Neg_Disp_Kh(m_split, 1))) > 1e-3
            h_out_rep = bns(1);
            set(h_out_rep, 'HandleVisibility', 'on');
        end
        if ah.Unfunded_Spiral_End_CE < -1e-2
            h_spir = bnj(n_hneg + 1);
            set(h_spir, 'DisplayName', sprintf('Unfunded Debt Spiral (%.2f%% CE @ %.0f%% Debt)', ...
                ah.Unfunded_Spiral_End_CE, ah.Debt_Stop_PctGDP));
            set(h_out_rep, 'DisplayName', sprintf('Unretired Outlay: %.2fB %s/yr', ...
                min(sum(ah.Neg_Outlays_Solo_Kh, 2))*NZD_Per_CE, c_iso));
            leg_vec = [intra_leg_h, h_leak_bar, h_out_rep, h_spir, h_ret, h_net, h_ghost];
        else
            set(h_out_rep, 'DisplayName', sprintf('Split Outlays (%d): Peak %.2fB %s/yr | Payback: %s', ...
                n_hneg, ah.Peak_Solo_Outlay_CE*NZD_Per_CE, c_iso, ah.Payback_Label));
            leg_vec = [intra_leg_h, h_leak_bar, h_out_rep, h_ret, h_net, h_ghost];
        end

        % Top Diagnostic Fate Callout Badge:
        if ah.Journey_Ended
            fate_txt = sprintf('  FATE: %s  \n  Ends Yr %.0f (Debt > %.0f%% GDP) vs. %+.1f%% Team Summit  ', ...
                upper(ah.DiagnosticFate), ah.Journey_End_Yr, ah.Debt_Stop_PctGDP, summit_ce);
        else
            fate_txt = sprintf('  FATE: %s  \n  Retained: %.0f%% (PV25) -> %.0f%% (Yr 60) | Leaked: -%.1fB %s/yr  ', ...
                upper(ah.DiagnosticFate), ah.Retention_PV25_Pct, ah.Retention_Yr60_Pct, ...
                ah.Leakage_Yr60_CE*NZD_Per_CE, c_iso);
        end
        text(ax, 42.5, summit_ce + 0.85, fate_txt, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 6.8, 'FontWeight', 'bold', ...
            'Color', [0.52, 0.06, 0.12], 'BackgroundColor', [1.00, 0.95, 0.95], ...
            'EdgeColor', c_leak_edge, 'LineWidth', 0.9, 'Margin', 1.8);

        xlim(ax, [-2, 62]); xticks(ax, 0:10:60);
        ylim(ax, [y_p_bot, y_p_top]);
        yticks(ax, ceil(y_p_bot / 5.0)*5.0 : 5 : floor(y_p_top / 5.0)*5.0);
        grid(ax, 'on'); box(ax, 'off');
        plot(ax, [-2, 62], [y_p_top, y_p_top], '-', 'Color', get(ax, 'XColor'), ...
            'LineWidth', get(ax, 'LineWidth'), 'Clipping', 'off', 'HandleVisibility', 'off');
        set(ax, 'FontSize', 8.0);
        title(ax, sprintf('Panel %d — %s', h, ah.Title), 'FontSize', 9.0, 'FontWeight', 'bold', 'Color', ph.Dark);
        if c_i == 1, ylabel(ax, 'Annual Flow (% CE/yr)', 'FontSize', 8.5, 'FontWeight', 'bold'); end
        if r_i == 2, xlabel(ax, 'Years From Solo Launch (Other 5 Silos Frozen at SS0 | Yr 14 = 2040 | Yr 25 = SS2)', 'FontSize', 8.1, 'FontWeight', 'bold'); end

        yr_p_lim = [y_p_bot, y_p_top] * NZD_Per_CE;
        axR = axes('Parent', fig, 'Position', pos_rect, 'Color', 'none', ...
            'XLim', [-2, 62], 'YLim', yr_p_lim, 'YTick', local_nice_right_ticks_b(yr_p_lim(1), yr_p_lim(2)), ...
            'YAxisLocation', 'right', 'XTick', [], 'Box', 'off', 'FontSize', 7.8, 'HitTest', 'off');
        set(axR, 'XColor', 'none', 'YColor', [0.20 0.20 0.22]);
        if c_i == 3, ylabel(axR, sprintf('Annual Flow (%s B/yr)', c_iso), 'FontSize', 8.5, 'FontWeight', 'bold'); end

        lgd_p = legend(ax, leg_vec, 'Location', 'northwest', 'FontSize', 5.85, 'NumColumns', 1);
        IGW_UI_Style('legend_alpha', lgd_p, 0.86);
    end

    axMat = axes('Parent', fig, 'Position', [0.042, 0.014, 0.910, 0.156]);
    local_draw_abandoned_matrix_a1(axMat, AB, pal);

    IGW_UI_Style('export_png', fig, f_out, 300);
    if strcmpi(vis_m, 'off') && ishandle(fig), close(fig); end
end

%% =========================================================================
%  BOTTOM 6-ROW ABANDONMENT DIAGNOSTIC TABLE & VISUAL HELPERS
%  =========================================================================
function Neg_Clamped = local_clamp_neg_stack_b(Neg_Mat, y_floor)
    Neg_Clamped = Neg_Mat;
    cum_neg     = zeros(size(Neg_Mat, 1), 1);
    for k = 1:size(Neg_Mat, 2)
        rem_room          = min(0.0, y_floor - cum_neg);
        Neg_Clamped(:, k) = max(rem_room, Neg_Mat(:, k));
        cum_neg           = cum_neg + Neg_Clamped(:, k);
    end
end

function local_draw_abandoned_matrix_a1(ax, AB, pal)
    L     = AB.BaseLedger;
    T20D  = AB.Table20D_Summary;
    c_iso = L.Currency_ISO;
    fisc  = L.Fiscal_Baseline_Label;
    n_r   = numel(AB.AbandonedHeroes);

    hold(ax, 'on');
    set(ax, 'XLim', [0, 1], 'YLim', [0, 1], 'XTick', [], 'YTick', [], 'Visible', 'off');
    y_hdr_top = 1.00;
    y_hdr_bot = 0.81;
    row_h     = (y_hdr_bot - 0.01) / n_r;
    col_x     = [0.000, 0.205, 0.385, 0.520, 0.640, 0.768, 1.000];
    max_chars = [45, 40, 30, 26, 28, 54];

    fill(ax, [0, 1, 1, 0], [y_hdr_bot, y_hdr_bot, y_hdr_top, y_hdr_top], [0.24, 0.10, 0.14], ...
        'EdgeColor', [0.14, 0.05, 0.08], 'LineWidth', 0.9);
    hdrs = { ...
        sprintf('ABANDONED HERO (%s SOLO)', upper(L.Target_Region)), ...
        'INTRA-SILO SPLIT & SELFISH WEDGE', ...
        'DIAGNOSTIC FATE (PAYBACK / STOP)', ...
        sprintf('RETAINED vs LEAKED (%s)', c_iso), ...
        sprintf('ABANDONED NET OF %s', upper(fisc)), ...
        'PRIMARY SOLO LEAKAGE / STRANDING MECHANISM'};
    for c = 1:6
        text(ax, col_x(c) + 0.006, 0.5*(y_hdr_top + y_hdr_bot), hdrs{c}, ...
            'Color', [1 1 1], 'FontSize', 9.3, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end

    for h = 1:n_r
        ah = AB.AbandonedHeroes(h);
        ph = pal(h);
        yt = y_hdr_bot - (h - 1) * row_h;
        yb = yt - row_h;
        fill(ax, [0, 1, 1, 0], [yb, yb, yt, yt], ph.RowBG, 'EdgeColor', [0.74, 0.78, 0.84], 'LineWidth', 0.55);
        fill(ax, [0, 0.005, 0.005, 0], [yb, yb, yt, yt], ph.Core, 'EdgeColor', 'none');

        fate_s = sprintf('%s (%s)', T20D.Diagnostic_Fate{h}, T20D.Solo_Outlay_Payback_Or_Stop{h});
        if ah.Journey_Ended
            ret_s = sprintf('%.0f%%->0%% (Stops Yr %.0f | -%.1fB lost)', ...
                T20D.Retention_PV25_Pct(h), ah.Journey_End_Yr, T20D.Abandonment_Leakage_Yr60_BCurr_Yr(h));
            net_s = sprintf('%+.1f%% (2040) -> Stops @ >%.0f%% Debt', ...
                T20D.Abandoned_Net_LTFM_2040_CE_Pct(h), ah.Debt_Stop_PctGDP);
        else
            ret_s = sprintf('%.0f%%->%.0f%% (%+.1fB | -%.1fB leak)', ...
                T20D.Retention_PV25_Pct(h), T20D.Retention_Yr60_Pct(h), ...
                T20D.Retained_Yr60_BCurr_Yr(h), T20D.Abandonment_Leakage_Yr60_BCurr_Yr(h));
            net_s = sprintf('%+.1f%% (2040) -> %+.2f%% CE (Yr 60)', ...
                T20D.Abandoned_Net_LTFM_2040_CE_Pct(h), T20D.Abandoned_Net_LTFM_End_CE_Pct(h));
        end

        vals = { ...
            sprintf('P%d. %s', h, ah.Title), ...
            T20D.Intra_Silo_Split{h}, ...
            fate_s, ret_s, net_s, ...
            T20D.Primary_Leakage_Mechanism{h}};
        ym = 0.5 * (yt + yb);
        for c = 1:6
            fw = 'normal';
            fg = [0.12, 0.14, 0.18];
            if c == 1
                fw = 'bold'; fg = ph.Dark;
            elseif c == 3 || c == 5
                fw = 'bold'; fg = [0.58, 0.06, 0.14];
            elseif c == 4
                fw = 'bold'; fg = [0.16, 0.22, 0.30];
            end
            text(ax, col_x(c) + 0.007, ym, local_wrap_2line_b(vals{c}, max_chars(c)), ...
                'Color', fg, 'FontSize', 8.5, 'FontWeight', fw, ...
                'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
        end
    end
    for c = 2:6
        plot(ax, [col_x(c), col_x(c)], [y_hdr_bot - n_r*row_h, y_hdr_top], '-', 'Color', [0.70, 0.75, 0.82], 'LineWidth', 0.6);
    end
end

function [pos18_colors, neg7_colors] = local_canonical_stack_colors_b(Wed_Idx)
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

function P = local_hero_palettes_b()
    P = repmat(struct(), 6, 1);
    P(1).Core = [0.14, 0.48, 0.76]; P(1).Dark = [0.06, 0.24, 0.44]; P(1).RowBG = [0.90, 0.95, 1.00];
    P(2).Core = [0.16, 0.60, 0.44]; P(2).Dark = [0.06, 0.34, 0.24]; P(2).RowBG = [0.90, 0.98, 0.94];
    P(3).Core = [0.02, 0.62, 0.88]; P(3).Dark = [0.00, 0.28, 0.48]; P(3).RowBG = [0.88, 0.97, 1.00];
    P(4).Core = [0.84, 0.26, 0.20]; P(4).Dark = [0.46, 0.10, 0.08]; P(4).RowBG = [1.00, 0.93, 0.91];
    P(5).Core = [0.14, 0.66, 0.36]; P(5).Dark = [0.04, 0.34, 0.16]; P(5).RowBG = [0.91, 0.99, 0.93];
    P(6).Core = [0.28, 0.36, 0.74]; P(6).Dark = [0.14, 0.18, 0.44]; P(6).RowBG = [0.92, 0.93, 1.00];
end

function s_out = local_compact_layer_label_b(s_in)
    s_out = regexprep(s_in, '\s*\(Isolated\)', '');
    s_out = regexprep(s_out, '\s*\(Hatched\)', '');
    if numel(s_out) > 42
        s_out = [s_out(1:39), '...'];
    end
end

function local_hatch_vec_b(ax, x_centers, bar_w, y_base_vec, cap_vec, dx_step, slope_yx, line_col)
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

function out_s = local_wrap_2line_b(in_s, max_len)
    if numel(in_s) <= max_len
        out_s = in_s;
        return;
    end
    sp = find(in_s == ' ');
    sp_ok = sp(sp <= max_len);
    if isempty(sp_ok), cut = sp(1); else, cut = sp_ok(end); end
    out_s = sprintf('%s\n%s', strtrim(in_s(1:cut-1)), strtrim(in_s(cut+1:end)));
end

function yt = local_nice_right_ticks_b(y_lo, y_hi)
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
