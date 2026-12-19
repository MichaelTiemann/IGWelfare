function Out = Plot_PhasePortrait_Binnacle_Ratchet_Basins(Params, Opts)
%% 2D BINNACLE RESILIENCE PHASE PORTRAIT: HISTORICAL SAWTOOTH & 75-YR STOCHASTIC BASINS
% File: plots/Plot_PhasePortrait_Binnacle_Ratchet_Basins.m
% Target Documents: Document 1G, Document 2R, & Document 4 (Resilience Synthesis)
% Layout ('A3_landscape', 1x2 Pure 2D State-Space Portraits + Bottom Telemetry Strips):
%   Panel A (Left) : Net Core Crown Debt (% GDP) vs. Composite Binnacle Slack S1-S5 (%)
%                    contrasting the Historical/Chokepoint NZ Sawtooth Ratchet against
%                    Counterfactual SS2 Elastic Buffer Loops (FI fallback: 6-Regime rho vs EAD).
%   Panel B (Right): 75-Year Stochastic Decadal Ratchet in (Net Debt % GDP, Welfare CE %)
%                    showing the expanding SS0 Scarring Horn vs. self-healing SS2 Binnacle Tube.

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

AnchorTag    = Params.Calibration_Anchor;
curr_iso     = Params.Currency_ISO;
def_font     = get(0, 'DefaultAxesFontName');
if isempty(def_font), def_font = 'Helvetica'; end

write_csv    = ~isfield(Opts, 'Write_CSV') || logical(Opts.Write_CSV);
compute_only = isfield(Opts, 'ComputeOnly') && logical(Opts.ComputeOnly);
en_t3        = ~isfield(Opts, 'Enable_Tier3_Cascades') || logical(Opts.Enable_Tier3_Cascades);

%% 1. Pure Upstream Routing (Tables 37, 39/40, & 43)
led_opts = struct('Write_CSV', false, 'Enable_Tier3_Cascades', en_t3, 'Verbose', false);

if isfield(Opts, 'Ledger37') && ~isempty(Opts.Ledger37)
    S37 = Opts.Ledger37;
else
    S37 = Compute_Resilience_Slack_And_SDG_Ledger(Params, led_opts);
end

if isfield(Opts, 'Ledger40') && ~isempty(Opts.Ledger40)
    L40 = Opts.Ledger40;
else
    L40 = Compute_Shock_Cascade_And_Ratchet_Ledger(Params, led_opts);
end

MC = L40.ModeC;
MB = L40.ModeB;

reg_ids = cellstr(S37.Regime_IDs);
i_ss0   = find(~cellfun(@isempty, regexp(reg_ids, 'SS0', 'once')), 1, 'first');
i_ss2   = find(~cellfun(@isempty, regexp(reg_ids, 'SS2', 'once')), 1, 'last');
if isempty(i_ss0), i_ss0 = 1; end
if isempty(i_ss2), i_ss2 = numel(reg_ids); end

slk_scale = 1.0;
if max(S37.Slack_6x5(:)) <= 1.5
    slk_scale = 100.0;
end
slack_reg_pct = slk_scale * mean(S37.Slack_6x5, 2);
rho_6         = S37.Cascade_SpectralRadius_6(:);
rho_ss0       = rho_6(i_ss0);
rho_ss2       = rho_6(i_ss2);
amp_ss0       = 1.0 / max(1e-6, 1.0 - rho_ss0);
amp_ss2       = 1.0 / max(1e-6, 1.0 - rho_ss2);
red_exp_mean  = mean(MB.Lambda_RED_SS2(:) ./ max(1e-9, MB.Lambda_RED_SS0(:)));

DS_Act   = Load_Empirical_Profile(Params.Profile_ID);
SP_Act   = Resolve_Sankey_Priors(DS_Act);
H09_Act  = DS_Act.Historical_T2009;
debt_t2009_pct  = SP_Act.NetDebt_PctGDP_T2009;
slk_vec_t2009   = double(H09_Act.Slack_5_T2009(:));
if max(slk_vec_t2009) <= 1.5
    slack_t2009_pct = 100.0 * mean(slk_vec_t2009);
else
    slack_t2009_pct = mean(slk_vec_t2009);
end
yr_t2009 = double(H09_Act.Anchor_Year);

is_nz_hist = strncmp(Params.Profile_ID, 'NZ_', 3);
L43 = struct();
if is_nz_hist
    if isfield(Opts, 'Ledger43') && ~isempty(Opts.Ledger43)
        L43 = Opts.Ledger43;
    else
        L43 = Compute_Historical_Shock_Validation_Ledger(Params, led_opts);
    end
    T43 = L43.Table43;
    BS  = L43.Balance_Sheet;
    BT  = L43.Backtest;
    CF  = L43.Counterfactual_SS2;

    ep_labels   = extract_episode_labels(T43);
    d_pre_ss0   = T43.Empirical_NetDebt_Start_PctGDP(:);
    d_end_ss0   = T43.Empirical_NetDebt_End_PctGDP(:);
    d_end_ss2   = CF.NetDebt_End_CF_SS2_PctGDP_6(:);

    bs_scale = 1.0;
    if max(BS.S_Pre_6x5(:)) <= 1.5
        bs_scale = 100.0;
    end
    s_pre_ss0   = bs_scale * mean(BS.S_Pre_6x5,  2);
    s_post_ss0  = bs_scale * mean(BS.S_Post_6x5, 2);
    ds_draw_ss0 = max(0.0, s_pre_ss0 - s_post_ss0);

    % Pure upstream shock-compression ratio from L43 counterfactual vs. backtest fiscal hit:
    comp_ratio  = CF.Model_FullTier3_Fis_CF_6(:) ./ max(1e-9, BT.Model_FullTier3_Fis_6(:));
    s_base_ss2  = repmat(slack_reg_pct(i_ss2), numel(d_pre_ss0), 1);
    s_post_ss2  = s_base_ss2 - ds_draw_ss0 .* comp_ratio;
    d_pre_ss2   = d_end_ss2 - CF.Model_FullTier3_Fis_CF_6(:);
    rebuild_6   = BS.Rebuild_Ratio_6(:);
else
    ep_labels   = reg_ids;
    d_pre_ss0   = S37.EAD_Fiscal_Direct_6(:);
    d_end_ss0   = S37.EAD_Fiscal_Total_6(:);
    d_pre_ss2   = d_pre_ss0;
    d_end_ss2   = d_end_ss0;
    s_pre_ss0   = slack_reg_pct;
    s_post_ss0  = slack_reg_pct;
    s_base_ss2  = slack_reg_pct;
    s_post_ss2  = slack_reg_pct;
    rebuild_6   = zeros(numel(reg_ids), 1);
end

yr_C    = MC.Years_T(:);
t_rel_C = yr_C - yr_C(1);
m_shk_C = logical(MC.Is_Shock_Step_T(:));

csv_path = fullfile(OutputDir, sprintf('Table_PhasePortrait_Binnacle_Ratchet_Basins_%s.csv', AnchorTag));
if write_csv
    write_ratchet_phase_csv(csv_path, yr_C, t_rel_C, MC);
end

Out = struct();
Out.Profile_ID          = Params.Profile_ID;
Out.Calibration_Anchor  = AnchorTag;
Out.Currency_ISO        = curr_iso;
Out.Ledger37            = S37;
Out.Ledger40            = L40;
Out.Ledger43            = L43;
Out.ModeC               = MC;
Out.Rho_SS0             = rho_ss0;
Out.Rho_SS2             = rho_ss2;
Out.Leontief_Amp_SS0    = amp_ss0;
Out.Leontief_Amp_SS2    = amp_ss2;
Out.RED_Frontier_Mult   = red_exp_mean;
Out.Episode_Labels      = ep_labels;
Out.Hist_Debt_Start_SS0 = d_pre_ss0;
Out.Hist_Debt_End_SS0   = d_end_ss0;
Out.Hist_Debt_Start_SS2 = d_pre_ss2;
Out.Hist_Debt_End_SS2   = d_end_ss2;
Out.Hist_Slack_Pre_Pct  = s_pre_ss0;
Out.Hist_Slack_Post_Pct = s_post_ss0;
Out.Hist_Slack_SS2_Pre  = s_base_ss2;
Out.Hist_Slack_SS2_Post = s_post_ss2;
Out.T2009_Year          = yr_t2009;
Out.T2009_Debt_PctGDP   = debt_t2009_pct;
Out.T2009_Slack_Pct     = slack_t2009_pct;
Out.CSVPath             = csv_path;
Out.FigurePath          = '';

if compute_only
    return;
end

%% 2. Render A3 Landscape 2D Binnacle Phase-Space Portrait
vis_mode = IGW_UI_Style('headless_vis');
if isfield(Opts, 'Visible') && strcmpi(Opts.Visible, 'on'), vis_mode = 'on'; end

fig = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('Binnacle Resilience Basins & Decadal Ratchet Phase Portrait (%s)', AnchorTag), ...
    'Visible', vis_mode);

c_teal    = [0.00, 0.52, 0.42];
c_teal_dk = [0.00, 0.34, 0.28];
c_navy    = [0.10, 0.28, 0.58];
c_crimson = [0.78, 0.12, 0.16];
c_amber   = [0.85, 0.46, 0.02];
c_slate   = [0.30, 0.36, 0.44];
c_purple  = [0.48, 0.18, 0.62];

cmap_ss2 = [ ...
    0.04, 0.66, 0.48; ...
    0.00, 0.52, 0.44; ...
    0.08, 0.36, 0.56; ...
    0.10, 0.26, 0.60];

cmap_ss0 = [ ...
    0.86, 0.46, 0.10; ...
    0.82, 0.24, 0.16; ...
    0.64, 0.08, 0.14];

% Title banner
ax_hdr = axes('Parent', fig, 'Position', [0.04, 0.935, 0.92, 0.052], 'Visible', 'off');
text(ax_hdr, 0.50, 0.66, sprintf('+1 Shock-Mounted Binnacle Phase Portraits: Historical Debt-Slack Ratchet & 75-Yr Stochastic Basins (%s)', Params.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 12.5, 'FontWeight', 'bold', ...
    'Color', [0.10, 0.15, 0.22], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.10, sprintf('Why Unreplenished Shocks Walk the Balance Sheet Toward the Comonotonic Cascade Cliff (rho = %.2f -> %.2fx) vs. Self-Healing SS2 Buffers', rho_ss0, amp_ss0), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 9.2, ...
    'Color', [0.30, 0.36, 0.44], 'Interpreter', 'none');

posA     = [0.058, 0.240, 0.415, 0.655];
posA_key = [0.058, 0.045, 0.415, 0.135];
posB     = [0.548, 0.240, 0.415, 0.655];
posB_key = [0.548, 0.045, 0.415, 0.135];

% =========================================================================
% PANEL A (LEFT): HISTORICAL & CHOKEPOINT DEBT-VS-SLACK SAWTOOTH RATCHET
% =========================================================================
axA = axes('Parent', fig, 'Position', posA, 'FontName', def_font);
hold(axA, 'on'); grid(axA, 'on'); box(axA, 'on');

if is_nz_hist
    nE = numel(d_pre_ss0);
    n_hist = min(5, nE);

    xA_vec = [d_pre_ss0; d_end_ss0; d_pre_ss2; d_end_ss2; debt_t2009_pct; d0_ss0_panelA(MC)];
    yA_vec = [s_pre_ss0; s_post_ss0; s_base_ss2; s_post_ss2; slack_t2009_pct];
    x_spA  = max(10.0, max(xA_vec) - min(xA_vec));
    y_spA  = max(15.0, max(yA_vec) - min(yA_vec));

    xlA = [min(0.0, min(xA_vec) - 0.10 * x_spA), max(xA_vec) + 0.16 * x_spA];
    y_cliff_top = slack_reg_pct(i_ss0);
    ylA = [max(0.0, min(yA_vec) - 0.22 * y_spA), min(100.0, max(yA_vec) + 0.18 * y_spA)];
    xlim(axA, xlA); ylim(axA, ylA);

    % Safe high-slack SS2 basin band (top) vs. Comonotonic Cascade Cliff zone (bottom):
    y_safe_floor = min(s_post_ss2) - 0.04 * diff(ylA);
    patch(axA, [xlA(1), xlA(2), xlA(2), xlA(1)], [y_safe_floor, y_safe_floor, ylA(2), ylA(2)], ...
        [0.90, 0.98, 0.94], 'EdgeColor', 'none', 'FaceAlpha', 0.48, 'HandleVisibility', 'off');
    patch(axA, [xlA(1), xlA(2), xlA(2), xlA(1)], [ylA(1), ylA(1), y_cliff_top, y_cliff_top], ...
        [0.99, 0.90, 0.90], 'EdgeColor', 'none', 'FaceAlpha', 0.50, 'HandleVisibility', 'off');

    plot(axA, xlA, [slack_reg_pct(i_ss2), slack_reg_pct(i_ss2)], '--', ...
        'Color', c_teal, 'LineWidth', 1.2, 'HandleVisibility', 'off');
    plot(axA, xlA, [y_cliff_top, y_cliff_top], '--', ...
        'Color', c_crimson, 'LineWidth', 1.2, 'HandleVisibility', 'off');

    text(axA, xlA(1) + 0.020 * diff(xlA), ylA(2) - 0.025 * diff(ylA), ...
        sprintf('REPLENISHED SS2 BINNACLE BASIN (Nameplate Slack %.0f%% | rho = %.2f)', slack_reg_pct(i_ss2), rho_ss2), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
        'Color', c_teal_dk, 'VerticalAlignment', 'top', 'Clipping', 'on');
    text(axA, xlA(1) + 0.020 * diff(xlA), ylA(1) + 0.022 * diff(ylA), ...
        sprintf('COMONOTONIC CASCADE CLIFF ZONE (SS0 Slack %.0f%% | Leontief Mult %.2fx)', y_cliff_top, amp_ss0), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
        'Color', c_crimson, 'VerticalAlignment', 'bottom', 'Clipping', 'on');

    % 1. Inter-shock incomplete consolidation links (post k -> pre k+1 across historical sequence):
    if n_hist >= 2
        X_rec = [d_end_ss0(1:n_hist-1)'; d_pre_ss0(2:n_hist)'; nan(1, n_hist-1)];
        Y_rec = [s_post_ss0(1:n_hist-1)'; s_pre_ss0(2:n_hist)'; nan(1, n_hist-1)];
        plot(axA, X_rec(:), Y_rec(:), ':', 'Color', c_amber, 'LineWidth', 2.0);
    end
    if nE > n_hist
        plot(axA, [d_end_ss0(n_hist), d_pre_ss0(nE)], [s_post_ss0(n_hist), s_pre_ss0(nE)], ...
            ':', 'Color', c_purple, 'LineWidth', 1.8, 'HandleVisibility', 'off');
    end

    % 2. Empirical SS0 shock plunges (1..5 solid crimson; 6 Chokepoint/Hormuz dashed purple-crimson):
    X_shk_h = [d_pre_ss0(1:n_hist)'; d_end_ss0(1:n_hist)'; nan(1, n_hist)];
    Y_shk_h = [s_pre_ss0(1:n_hist)'; s_post_ss0(1:n_hist)'; nan(1, n_hist)];
    plot(axA, X_shk_h(:), Y_shk_h(:), '-', 'Color', c_crimson, 'LineWidth', 2.8);

    for k = 1:n_hist
        xm_k = [d_pre_ss0(k); 0.5 * (d_pre_ss0(k) + d_end_ss0(k)); d_end_ss0(k)];
        ym_k = [s_pre_ss0(k); 0.5 * (s_pre_ss0(k) + s_post_ss0(k)); s_post_ss0(k)];
        igw_plot_phase_portrait('chevrons_2d', axA, xm_k, ym_k, 2, c_crimson, ...
            struct('LengthFrac', 0.026, 'HalfWidthFrac', 0.012));
    end

    if nE > n_hist
        for k = (n_hist + 1):nE
            plot(axA, [d_pre_ss0(k), d_end_ss0(k)], [s_pre_ss0(k), s_post_ss0(k)], ...
                '--', 'Color', c_purple, 'LineWidth', 2.8);
            xm_k = [d_pre_ss0(k); 0.5 * (d_pre_ss0(k) + d_end_ss0(k)); d_end_ss0(k)];
            ym_k = [s_pre_ss0(k); 0.5 * (s_pre_ss0(k) + s_post_ss0(k)); s_post_ss0(k)];
            igw_plot_phase_portrait('chevrons_2d', axA, xm_k, ym_k, 2, c_purple, ...
                struct('LengthFrac', 0.028, 'HalfWidthFrac', 0.013));
        end
    end

    % 3. Counterfactual SS2 elastic shock-and-replenish segments:
    X_cf = [d_pre_ss2'; d_end_ss2'; nan(1, nE)];
    Y_cf = [s_base_ss2'; s_post_ss2'; nan(1, nE)];
    plot(axA, X_cf(:), Y_cf(:), '-', 'Color', c_teal, 'LineWidth', 2.5);
    for k = 1:nE
        xm_k = [d_pre_ss2(k); 0.5 * (d_pre_ss2(k) + d_end_ss2(k)); d_end_ss2(k)];
        ym_k = [s_base_ss2(k); 0.5 * (s_base_ss2(k) + s_post_ss2(k)); s_post_ss2(k)];
        igw_plot_phase_portrait('chevrons_2d', axA, xm_k, ym_k, 2, c_teal, ...
            struct('LengthFrac', 0.022, 'HalfWidthFrac', 0.010));
    end

    % Markers & de-overlapped numbered episode badges [1]..[6]:
    plot(axA, d_pre_ss0,  s_pre_ss0,  'o', 'MarkerSize', 6.2, 'MarkerFaceColor', 'w', ...
        'MarkerEdgeColor', c_crimson, 'LineWidth', 1.3, 'HandleVisibility', 'off');
    plot(axA, d_end_ss0,  s_post_ss0, 's', 'MarkerSize', 6.6, 'MarkerFaceColor', c_crimson, ...
        'MarkerEdgeColor', 'w', 'LineWidth', 1.1, 'HandleVisibility', 'off');
    plot(axA, d_end_ss2,  s_post_ss2, 'o', 'MarkerSize', 6.2, 'MarkerFaceColor', c_teal, ...
        'MarkerEdgeColor', 'w', 'LineWidth', 1.1, 'HandleVisibility', 'off');

    lbl_pos_ss0 = repel_badge_coords(d_end_ss0, s_post_ss0, xlA, ylA, 0.022, -0.030);
    lbl_pos_ss2 = repel_badge_coords(d_end_ss2, s_post_ss2, xlA, ylA, 0.018,  0.032);
    for k = 1:nE
        col_k = c_crimson;
        if k > n_hist, col_k = c_purple; end
        text(axA, lbl_pos_ss0(k, 1), lbl_pos_ss0(k, 2), sprintf('[%d]', k), ...
            'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.9, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'center', 'Color', col_k, ...
            'BackgroundColor', 'w', 'EdgeColor', col_k, 'Margin', 1.1, 'Clipping', 'on');
        text(axA, lbl_pos_ss2(k, 1), lbl_pos_ss2(k, 2), sprintf('[%d*]', k), ...
            'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.6, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'center', 'Color', c_teal_dk, ...
            'BackgroundColor', 'w', 'EdgeColor', c_teal, 'Margin', 1.0, 'Clipping', 'on');
    end

    % Synchronized T2009 (2009) Pre-Quake Anchor & Net 2009 -> 2026 SS0 Drift Vector:
    d_2026_ss0 = d0_ss0_panelA(MC);
    plot(axA, [debt_t2009_pct, d_2026_ss0], [slack_t2009_pct, y_cliff_top], '-.', ...
        'Color', [0.55, 0.30, 0.02], 'LineWidth', 1.9);
    plot(axA, debt_t2009_pct, slack_t2009_pct, 'd', 'MarkerSize', 8.2, ...
        'MarkerFaceColor', [1.00, 0.90, 0.50], 'MarkerEdgeColor', [0.55, 0.30, 0.02], ...
        'LineWidth', 1.4, 'HandleVisibility', 'off');
    text(axA, debt_t2009_pct + 0.016 * diff(xlA), min(ylA(2) - 0.07 * diff(ylA), slack_t2009_pct + 0.045 * diff(ylA)), ...
        sprintf('T2009 (%d): %.1f%% Debt | %.1f%% Slack', round(yr_t2009), debt_t2009_pct, slack_t2009_pct), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.6, 'FontWeight', 'bold', ...
        'Color', [0.46, 0.24, 0.00], 'BackgroundColor', [1.00, 0.99, 0.93], ...
        'EdgeColor', c_amber, 'Margin', 1.2, 'Clipping', 'on');

    itemsA = { ...
        '-.', [0.55, 0.30, 0.02], 1.9, 'd', sprintf('T2009 (%d) -> 2026 Net Drift (%.1f%%->%.1f%% Debt)', round(yr_t2009), debt_t2009_pct, d_2026_ss0); ...
        '-',  c_crimson, 2.8, 's',    'Empirical SS0 Shock Plunge [1]-[5]'; ...
        ':',  c_amber,   2.0, 'o',    'Incomplete Inter-Shock Rebuild (Ratchet)'; ...
        '--', c_purple,  2.8, 's',    'Forward Chokepoint Stress Test [6]'; ...
        '-',  c_teal,    2.5, 'o',    'Counterfactual SS2 Elastic Buffer [1*]-[6*]'};
    metaA = igw_smart_incanvas_legend(axA, itemsA, struct('FontSize', 6.8, ...
        'PreferLocs', {{'northeast', 'southeast'}}, 'AutoExpandY', false));

    xlabel(axA, 'Net Core Crown Debt (% of GDP)', ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold');
    ylabel(axA, 'Composite Binnacle Slack S1-S5 (% Nameplate)', ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold');
    title(axA, 'A. Historical & Chokepoint Sawtooth Ratchet vs. SS2 Elastic Binnacle', ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.1, 'FontWeight', 'bold');
else
    % Out-of-sample Twin Fallback (6-Regime Spectral Radius vs. Expected Annual Fiscal Loss):
    ead_dir = S37.EAD_Fiscal_Direct_6(:);
    ead_tot = S37.EAD_Fiscal_Total_6(:);
    xlA = [min(rho_6) - 0.06, max(rho_6) + 0.08];
    ylA = [0.0, max(ead_tot) * 1.22];
    xlim(axA, xlA); ylim(axA, ylA);

    plot(axA, rho_6, ead_tot, '-',  'Color', c_crimson, 'LineWidth', 2.6);
    plot(axA, rho_6, ead_dir, '--', 'Color', c_navy,    'LineWidth', 2.2);
    scatter(axA, rho_6, ead_tot, 64, slack_reg_pct, 'filled', 'MarkerEdgeColor', 'k');
    itemsA = { ...
        '-',  c_crimson, 2.6, 'o', 'Total EAD (Direct + Tier-3 Cascade)'; ...
        '--', c_navy,    2.2, 'none', 'Direct Shock EAD Alone'};
    metaA = igw_smart_incanvas_legend(axA, itemsA, struct('FontSize', 6.9, ...
        'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));
    xlabel(axA, 'Cascade Spectral Radius rho(Gamma)', 'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold');
    ylabel(axA, sprintf('Expected Annual Fiscal Shock Loss (%s/yr)', curr_iso), 'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold');
    title(axA, 'A. 6-Regime Leontief Spectral Amplification Locus', 'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.1, 'FontWeight', 'bold');
end

% Bottom Telemetry Strip beneath Panel A:
axA_key = axes('Parent', fig, 'Position', posA_key, 'Visible', 'off');
hold(axA_key, 'on'); xlim(axA_key, [0, 1]); ylim(axA_key, [0, 1]);
patch(axA_key, [0, 1, 1, 0], [0, 0, 1, 1], [0.985, 0.985, 0.992], ...
    'EdgeColor', [0.76, 0.80, 0.86], 'LineWidth', 0.9);

if is_nz_hist
    for k = 1:min(6, numel(ep_labels))
        c_idx = double(k > 3);
        r_idx = k - 3 * c_idx;
        xk0   = 0.020 + 0.495 * c_idx;
        yk0   = 0.84 - 0.255 * (r_idx - 1);
        ck    = c_crimson;
        if k > 5, ck = c_purple; end
        text(axA_key, xk0, yk0, ...
            sprintf('[%d] %s: Debt %.0f->%.0f%% (SS2 %.0f%%) | Slack %.0f->%.0f%% | Reb %.0f%%', ...
            k, ep_labels{k}, d_pre_ss0(k), d_end_ss0(k), d_end_ss2(k), ...
            s_pre_ss0(k), s_post_ss0(k), 100.0 * rebuild_6(k)), ...
            'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.35, 'FontWeight', 'bold', ...
            'Color', ck, 'VerticalAlignment', 'middle');
    end
    text(axA_key, 0.020, 0.10, ...
        sprintf('Counterfactual SS2 Cumulative Savings Across Historical Backtest: %+.1f%% GDP Direct Fiscal  |  %+.1f%% GDP 25-Yr Induced OCL', ...
        CF.Cum_Fiscal_Saved_PctGDP, CF.Cum_OCL_Saved_PctGDP), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.5, 'FontWeight', 'bold', ...
        'Color', c_teal_dk, 'VerticalAlignment', 'middle');
else
    text(axA_key, 0.025, 0.70, ...
        sprintf('Twin Spectral Compression (%s): rho(SS0) = %.3f (%.2fx) -> rho(SS2) = %.3f (%.2fx)  |  RED Frontier Expansion = %.2fx', ...
        Params.Profile_ID, rho_ss0, amp_ss0, rho_ss2, amp_ss2, red_exp_mean), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.7, 'FontWeight', 'bold', 'Color', c_teal_dk);
    text(axA_key, 0.025, 0.28, ...
        sprintf('T2009 (%d) -> 2026 Era-2 Pre-Ratchet Drift:  Debt %.1f%% -> %.1f%% GDP (%+.1f pp)  |  Composite Slack %.1f%% -> %.1f%%', ...
        round(yr_t2009), debt_t2009_pct, MC.Debt_SS0_Unshocked_T(1), MC.Debt_SS0_Unshocked_T(1) - debt_t2009_pct, ...
        slack_t2009_pct, slack_reg_pct(i_ss0)), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.6, 'FontWeight', 'bold', 'Color', [0.48, 0.26, 0.00]);
end

% =========================================================================
% PANEL B (RIGHT): 75-YR STOCHASTIC DECADAL RATCHET & ROV PHASE PORTRAIT
% =========================================================================
axB = axes('Parent', fig, 'Position', posB, 'FontName', def_font);
hold(axB, 'on'); grid(axB, 'on'); box(axB, 'on');

d_ss0_u = MC.Debt_SS0_Unshocked_T(:);
c_ss0_u = MC.CE_SS0_Unshocked_T(:);
d_ss0_s = MC.Debt_SS0_Shocked_T(:);
c_ss0_s = MC.CE_SS0_Shocked_T(:);

d_ss2_u = MC.Debt_SS2_Unshocked_T(:);
c_ss2_u = MC.CE_SS2_Unshocked_T(:);
d_ss2_s = MC.Debt_SS2_Shocked_T(:);
c_ss2_s = MC.CE_SS2_Shocked_T(:);

xB_all = [d_ss0_u; d_ss0_s; d_ss2_u; d_ss2_s; debt_t2009_pct];
yB_all = [c_ss0_u; c_ss0_s; c_ss2_u; c_ss2_s];
x_spB  = max(10.0, max(xB_all) - min(xB_all));
y_spB  = max(5.0,  max(yB_all) - min(yB_all));

d0_ref = d_ss0_u(1);
xlB    = [max(0.0, min(xB_all) - 0.12 * x_spB), max(xB_all) + 0.15 * x_spB];
ylB    = [min(yB_all) - 0.14 * y_spB, max(yB_all) + 0.16 * y_spB];
xlim(axB, xlB); ylim(axB, ylB);

% Note: In Debt (X) vs. Welfare (Y), GOOD is North-West (X < D0, Y > 0) and BAD is South-East (X > D0, Y < 0)!
igw_plot_phase_portrait('quadrant_basins', axB, xlB, ylB, d0_ref, 0.0, ...
    struct('ColorQ2', [0.90, 0.98, 0.94], ... % NW: Debt Paydown + Positive Welfare
           'ColorQ1', [0.93, 0.96, 0.99], ... % NE: Open upper-right sky
           'ColorQ3', [0.96, 0.96, 0.97], ... % SW: Open lower-left pocket
           'ColorQ4', [0.99, 0.91, 0.91], ... % SE: Debt Ratchet + Scarring Sinkhole
           'FaceAlpha', 0.46));

text(axB, xlB(1) + 0.020 * diff(xlB), ylB(2) - 0.025 * diff(ylB), ...
    sprintf('SELF-HEALING SS2 BASIN\n(Debt < %.0f%% & Welfare > 0)', d0_ref), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'Color', c_teal_dk, 'VerticalAlignment', 'top', 'Clipping', 'on');
text(axB, xlB(1) + 0.020 * diff(xlB), ylB(1) + 0.025 * diff(ylB), ...
    sprintf('Vertical Reference: Yr-0 Debt (%.1f%% GDP)\nHorizontal Nullcline: CE Welfare = 0%%', d0_ref), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.8, 'FontWeight', 'bold', ...
    'Color', c_slate, 'VerticalAlignment', 'bottom', 'Clipping', 'on');

% Shaded 2D Phase-Space Swept Horns (Unshocked vs. Shocked Divergence Area):
patch(axB, [d_ss0_u; flipud(d_ss0_s)], [c_ss0_u; flipud(c_ss0_s)], ...
    [0.92, 0.30, 0.32], 'EdgeColor', 'none', 'FaceAlpha', 0.22, 'HandleVisibility', 'off');
patch(axB, [d_ss2_u; flipud(d_ss2_s)], [c_ss2_u; flipud(c_ss2_s)], ...
    [0.10, 0.72, 0.56], 'EdgeColor', 'none', 'FaceAlpha', 0.26, 'HandleVisibility', 'off');

% Plot Unshocked Reference Orbits & HG2 Shocked Ribbons:
plot(axB, d_ss0_u, c_ss0_u, '--', 'Color', [0.58, 0.24, 0.26], 'LineWidth', 2.0);
igw_plot_phase_portrait('ribbon_2d', axB, d_ss0_s, c_ss0_s, t_rel_C, cmap_ss0, ...
    struct('LineWidth', 3.2, 'EdgeAlpha', 0.94));
plot(axB, d_ss0_s, c_ss0_s, '-',  'Color', c_crimson, 'LineWidth', 2.7);

plot(axB, d_ss2_u, c_ss2_u, '--', 'Color', c_navy, 'LineWidth', 2.0);
igw_plot_phase_portrait('ribbon_2d', axB, d_ss2_s, c_ss2_s, t_rel_C, cmap_ss2, ...
    struct('LineWidth', 3.2, 'EdgeAlpha', 0.94));
plot(axB, d_ss2_s, c_ss2_s, '-',  'Color', c_teal, 'LineWidth', 2.8);

% Aspect-normalized directional chevrons along the 75-year trajectories:
nT = numel(t_rel_C);
idx_chv = unique(max(2, min(nT - 1, round(linspace(3, nT - 2, 4)))));
igw_plot_phase_portrait('chevrons_2d', axB, d_ss0_s, c_ss0_s, idx_chv(:), c_crimson);
igw_plot_phase_portrait('chevrons_2d', axB, d_ss2_s, c_ss2_s, idx_chv(:), c_teal);

% Shock-step diamond beacons at exact decadal shock years (MC.Is_Shock_Step_T):
if any(m_shk_C)
    plot(axB, d_ss0_s(m_shk_C), c_ss0_s(m_shk_C), 'd', 'MarkerSize', 5.8, ...
        'MarkerFaceColor', [1.00, 0.86, 0.22], 'MarkerEdgeColor', c_crimson, ...
        'LineWidth', 1.1, 'HandleVisibility', 'off');
    plot(axB, d_ss2_s(m_shk_C), c_ss2_s(m_shk_C), 'd', 'MarkerSize', 5.8, ...
        'MarkerFaceColor', 'w', 'MarkerEdgeColor', c_teal_dk, ...
        'LineWidth', 1.1, 'HandleVisibility', 'off');
end

% Historical T2009 (2009) Pre-Ratchet Anchor -> Yr-0 (2026) Lead-In Trajectory on Nullcline:
plot(axB, [debt_t2009_pct, d_ss0_s(1)], [0.0, c_ss0_s(1)], '-.', ...
    'Color', c_amber, 'LineWidth', 2.2);
xm_b09 = [debt_t2009_pct; 0.5 * (debt_t2009_pct + d_ss0_s(1)); d_ss0_s(1)];
ym_b09 = [0.0; 0.5 * c_ss0_s(1); c_ss0_s(1)];
if abs(d_ss0_s(1) - debt_t2009_pct) / diff(xlB) > 0.02
    igw_plot_phase_portrait('chevrons_2d', axB, xm_b09, ym_b09, 2, c_amber, ...
        struct('LengthFrac', 0.025, 'HalfWidthFrac', 0.011));
end
plot(axB, debt_t2009_pct, 0.0, 'd', 'MarkerSize', 7.8, ...
    'MarkerFaceColor', [1.00, 0.90, 0.50], 'MarkerEdgeColor', c_amber, ...
    'LineWidth', 1.4, 'HandleVisibility', 'off');
plot(axB, [debt_t2009_pct, debt_t2009_pct], [0.0, -0.055 * diff(ylB)], '-', ...
    'Color', c_amber, 'LineWidth', 0.85, 'HandleVisibility', 'off');
text(axB, debt_t2009_pct, -0.062 * diff(ylB), ...
    sprintf('T2009 (%d)
%.1f%% Debt', round(yr_t2009), debt_t2009_pct), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.6, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'Color', [0.46, 0.24, 0.00], ...
    'BackgroundColor', [1.00, 0.99, 0.93], 'EdgeColor', c_amber, 'Margin', 1.2, 'Clipping', 'on');

% Year-0 Origin & Terminal Horizon Beacons:
plot(axB, d_ss0_s(1), c_ss0_s(1), 'kp', 'MarkerSize', 8.8, ...
    'MarkerFaceColor', 'w', 'LineWidth', 1.3, 'HandleVisibility', 'off');
plot(axB, d_ss2_s(end), c_ss2_s(end), 'p', 'MarkerSize', 9.0, ...
    'MarkerFaceColor', c_teal, 'MarkerEdgeColor', 'w', 'LineWidth', 1.2, 'HandleVisibility', 'off');
plot(axB, d_ss0_s(end), c_ss0_s(end), 's', 'MarkerSize', 7.2, ...
    'MarkerFaceColor', c_crimson, 'MarkerEdgeColor', 'w', 'LineWidth', 1.2, 'HandleVisibility', 'off');

% Non-overlapping interior callouts anchored into guaranteed open pockets:
% 1. Yr 0 Origin anchored into open South-West pocket (left of X = D0, below Y = 0):
plot(axB, [d_ss0_s(1), d_ss0_s(1) - 0.035 * diff(xlB)], ...
          [c_ss0_s(1), c_ss0_s(1) - 0.045 * diff(ylB)], '-k', 'LineWidth', 0.85, 'HandleVisibility', 'off');
text(axB, d_ss0_s(1) - 0.038 * diff(xlB), c_ss0_s(1) - 0.050 * diff(ylB), ...
    sprintf('Yr 0 Start\n(%.1f%% Debt)', d_ss0_s(1)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.9, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'Color', 'k', ...
    'BackgroundColor', 'w', 'EdgeColor', c_slate, 'Margin', 1.4, 'Clipping', 'on');

% 2. Terminal SS2 Shocked vs. Unshocked anchored cleanly right of SS2 endpoint (above Y = 0):
plot(axB, [d_ss2_s(end), d_ss2_s(end) + 0.040 * diff(xlB)], ...
          [c_ss2_s(end), c_ss2_s(end) - 0.025 * diff(ylB)], '-', 'Color', c_teal_dk, 'LineWidth', 0.9, 'HandleVisibility', 'off');
text(axB, d_ss2_s(end) + 0.044 * diff(xlB), c_ss2_s(end) - 0.028 * diff(ylB), ...
    sprintf('Yr %.0f SS2 Shocked:\n%.1f%% Debt | %+.1f%% CE\n(Unshocked: %.1f%% | %+.1f%%)', ...
    t_rel_C(end), d_ss2_s(end), c_ss2_s(end), d_ss2_u(end), c_ss2_u(end)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.9, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'Color', c_teal_dk, ...
    'BackgroundColor', 'w', 'EdgeColor', c_teal, 'Margin', 1.5, 'Clipping', 'on');

% 3. Terminal SS0 Shocked Ratchet Horn anchored left of right spine (zero right-edge clipping):
plot(axB, [d_ss0_s(end), d_ss0_s(end) - 0.030 * diff(xlB)], ...
          [c_ss0_s(end), c_ss0_s(end) + 0.045 * diff(ylB)], '-', 'Color', c_crimson, 'LineWidth', 0.9, 'HandleVisibility', 'off');
text(axB, d_ss0_s(end) + 0.020 * diff(xlB), c_ss0_s(end) + 0.085 * diff(ylB), ...
    sprintf('Yr %.0f SS0 Ratchet Sinkhole:\n%.0f%% Debt | %+.1f%% CE\n(Ratchet Wedge: %+.0f%% Debt, %+.1f pp CE)', ...
    t_rel_C(end), d_ss0_s(end), c_ss0_s(end), ...
    d_ss0_s(end) - d_ss0_u(end), c_ss0_s(end) - c_ss0_u(end)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.9, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'Color', c_crimson, ...
    'BackgroundColor', 'w', 'EdgeColor', [0.92, 0.72, 0.72], 'Margin', 1.5, 'Clipping', 'on');

% Legend locked into algebraically empty North-East quadrant (High Debt + Positive Welfare):
itemsB = { ...
    '-.', c_amber,             2.2, 'd',    sprintf('T2009->2026 Pre-Yr0 Ratchet (%.1f%%->%.1f%%)', debt_t2009_pct, d_ss0_s(1)); ...
    '-',  c_teal,              2.8, 'd',    'SS2 Shocked (Elastic Binnacle Orbit)'; ...
    '--', c_navy,              2.0, 'none', 'SS2 Unshocked Reference'; ...
    '-',  c_crimson,           2.7, 'd',    'SS0 Shocked (Decadal Debt Ratchet)'; ...
    '--', [0.58, 0.24, 0.26],  2.0, 'none', 'SS0 Unshocked LTFM Drift'};
metaB = igw_smart_incanvas_legend(axB, itemsB, struct('FontSize', 6.9, ...
    'PreferLocs', {{'northeast'}}, 'AutoExpandY', false));

xlabel(axB, 'Net Core Crown Debt (% of GDP)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(axB, 'Intergenerational Welfare Gain / Loss (% CE)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold');
title(axB, sprintf('B. %.0f-Yr Stochastic Phase Plane: Expanding SS0 Ratchet Horn vs. SS2 Tube', t_rel_C(end)), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.1, 'FontWeight', 'bold');

% Bottom Telemetry Strip beneath Panel B (ROV, Tier-3 Cascade Wedge, & Reverse-Stress Multiplier):
axB_key = axes('Parent', fig, 'Position', posB_key, 'Visible', 'off');
hold(axB_key, 'on'); xlim(axB_key, [0, 1]); ylim(axB_key, [0, 1]);
patch(axB_key, [0, 1, 1, 0], [0, 0, 1, 1], [0.985, 0.992, 0.988], ...
    'EdgeColor', [0.74, 0.84, 0.78], 'LineWidth', 0.9);

rov_t3_wedge_pv = MC.ROV_PV2pct_BCurr - MC.ROV_ZeroTier3_PV2pct_BCurr;
rov_t3_wedge_ce = MC.ROV_Mean_CE_pp   - MC.ROV_ZeroTier3_Mean_CE_pp;

text(axB_key, 0.022, 0.80, ...
    sprintf('Resilience Option Value (ROV, Full Tier-3 Comonotonic Cascades):  Mean %+.2f pp CE   |   2%% PV = %+.1f B%s', ...
    MC.ROV_Mean_CE_pp, MC.ROV_PV2pct_BCurr, curr_iso), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.8, 'FontWeight', 'bold', 'Color', c_teal_dk);
text(axB_key, 0.022, 0.48, ...
    sprintf('Tier-3 Comonotonic Cascade Share of ROV (Full - ZeroTier3):  %+.2f pp CE   |   %+.1f B%s  (Surplus Debt-Replenish Share = %.0f%%)', ...
    rov_t3_wedge_ce, rov_t3_wedge_pv, curr_iso, 100.0 * MC.Surplus_Debt_Share), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.65, 'FontWeight', 'bold', 'Color', c_navy);
text(axB_key, 0.022, 0.16, ...
    sprintf('Reverse-Stress Frontier & Spectral Shield:  RED Failure Boundary Expands %.2fx (SS0 -> SS2)  |  Leontief Cascade Mult %.2fx -> %.2fx', ...
    red_exp_mean, amp_ss0, amp_ss2), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.65, 'FontWeight', 'bold', 'Color', c_slate);

png_path = fullfile(OutputDir, sprintf('Fig_PhasePortrait_Binnacle_Ratchet_Basins_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, png_path, 300);
fprintf('  -> Saved Binnacle Ratchet & Stochastic Basins Phase Portrait to: %s\n', png_path);

if strcmpi(vis_mode, 'off') && ishghandle(fig)
    close(fig);
end

Out.FigurePath = png_path;
Out.LegendMeta = [metaA, metaB];
end

function d0 = d0_ss0_panelA(MC)
    d0 = MC.Debt_SS0_Unshocked_T(1);
end

function lbls = extract_episode_labels(T43)
    lbls = {};
    if istable(T43)
        nR = height(T43);
        vnames = T43.Properties.VariableNames;
        pref = {'Episode_Label', 'Shock_Label', 'Event_Label', 'Episode_Name', ...
                'Shock_Name', 'Event_Name', 'Episode', 'Event', 'Shock_ID', 'Episode_ID'};
        picked = '';
        for p = 1:numel(pref)
            hit = find(strcmpi(vnames, pref{p}), 1, 'first');
            if ~isempty(hit)
                picked = vnames{hit};
                break;
            end
        end
        if isempty(picked)
            for c = 1:numel(vnames)
                col_v = T43.(vnames{c});
                if iscellstr(col_v) || isstring(col_v) || iscategorical(col_v)
                    picked = vnames{c};
                    break;
                end
            end
        end
        if ~isempty(picked)
            raw_c = cellstr(T43.(picked));
            lbls  = cell(nR, 1);
            for r = 1:nR
                s = strtrim(raw_c{r});
                s = strrep(s, '_', ' ');
                if numel(s) > 20
                    s = s(1:20);
                end
                lbls{r} = s;
            end
            return;
        elseif ~isempty(T43.Properties.RowNames)
            lbls = T43.Properties.RowNames;
            return;
        end
    else
        nR = 6;
    end
    lbls = arrayfun(@(k) sprintf('Episode %d', k), (1:nR)', 'UniformOutput', false);
end

function xy_out = repel_badge_coords(x_v, y_v, xl, yl, fx, fy)
    dx = diff(xl);
    dy = diff(yl);
    nP = numel(x_v);
    xy_out = [x_v(:) + fx * dx, y_v(:) + fy * dy];
    xy_out(:, 1) = min(xl(2) - 0.035 * dx, max(xl(1) + 0.035 * dx, xy_out(:, 1)));
    xy_out(:, 2) = min(yl(2) - 0.045 * dy, max(yl(1) + 0.045 * dy, xy_out(:, 2)));
    min_nx = 0.055;
    min_ny = 0.058;
    for pass = 1:3
        for i = 2:nP
            for j = 1:(i - 1)
                dnx = abs(xy_out(i, 1) - xy_out(j, 1)) / max(1e-9, dx);
                dny = abs(xy_out(i, 2) - xy_out(j, 2)) / max(1e-9, dy);
                if dnx < min_nx && dny < min_ny
                    sgn = 1.0;
                    if fy < 0, sgn = -1.0; end
                    xy_out(i, 2) = xy_out(j, 2) + sgn * min_ny * dy;
                    xy_out(i, 2) = min(yl(2) - 0.045 * dy, max(yl(1) + 0.045 * dy, xy_out(i, 2)));
                end
            end
        end
    end
end

function write_ratchet_phase_csv(csv_path, yr_C, t_rel_C, MC)
    fid = fopen(csv_path, 'w');
    if fid < 0
        error('Plot_PhasePortrait_Binnacle_Ratchet_Basins:CSVOpenFailed', 'Cannot open %s', csv_path);
    end
    cleaner = onCleanup(@() fclose(fid));
    fprintf(fid, ['Year,t_rel,Is_Shock_Step,Debt_SS0_Unshocked_PctGDP,CE_SS0_Unshocked_Pct,' ...
                  'Debt_SS0_Shocked_PctGDP,CE_SS0_Shocked_Pct,' ...
                  'Debt_SS2_Unshocked_PctGDP,CE_SS2_Unshocked_Pct,' ...
                  'Debt_SS2_Shocked_PctGDP,CE_SS2_Shocked_Pct,ROV_Flow_CE_pp\n']);
    M = [yr_C(:), t_rel_C(:), double(MC.Is_Shock_Step_T(:)), ...
         MC.Debt_SS0_Unshocked_T(:), MC.CE_SS0_Unshocked_T(:), ...
         MC.Debt_SS0_Shocked_T(:),   MC.CE_SS0_Shocked_T(:), ...
         MC.Debt_SS2_Unshocked_T(:), MC.CE_SS2_Unshocked_T(:), ...
         MC.Debt_SS2_Shocked_T(:),   MC.CE_SS2_Shocked_T(:), ...
         MC.ROV_Flow_CE_pp_T(:)];
    fprintf(fid, '%d,%.1f,%d,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f\n', M');
end
