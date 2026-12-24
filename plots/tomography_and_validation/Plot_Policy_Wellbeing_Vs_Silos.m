function Out = Plot_Policy_Wellbeing_Vs_Silos(Params, Opts)
%% PLOT_POLICY_WELLBEING_VS_SILOS (TABLE 44C — SILO L1/L2 VS 1+3+1 WELLBEING TOMOGRAPHY)
% File: plots/tomography_and_validation/Plot_Policy_Wellbeing_Vs_Silos.m
% Cross-platform (MATLAB HG2 & GNU Octave) 4-panel A3_landscape sans-serif slide
% following counter-clockwise narrative layout (NW -> SW -> SE -> NE):
%   Panel A (NW): Silo L1 (4-Yr Cash) vs Silo L2 (25-Yr PV) vs Tier-A Wellbeing Rank Reversals
%   Panel B (SW): 1+3+1 Five-Ring Signed Link Attribution (Asset/Time/Nature/Innov/Resil)
%   Panel C (SE): 18-Domain Tomography Matrix Across Flagship Policies (with ker H = NaN)
%   Panel D (NE): 5-Region Spatial Incidence & +C32+C29 Urban-Rural Supermodular Wedge

    if nargin < 1 || isempty(Params)
        Params_Work = Ensure_Workbench_Initialized();
    elseif ischar(Params) || isstring(Params)
        Params_Work = Configure_Model_Params(struct('Profile_ID', char(Params)));
    elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Pop_Weights_4')
        Params_Work = Configure_Model_Params(Params);
    else
        Params_Work = Params;
    end
    if nargin < 2 || isempty(Opts)
        Opts = struct();
    end

    prof_id = char(Params_Work.Profile_ID);
    if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
        OutputDir = char(Opts.OutputDir);
    else
        OutputDir = Resolve_IGW_OutputDir('', prof_id);
    end

    suite_in = 'default_suite';
    if isfield(Opts, 'SuiteSpecs') && ~isempty(Opts.SuiteSpecs)
        suite_in = Opts.SuiteSpecs;
    end

    write_csv = isfield(Opts, 'Write_CSV') && logical(Opts.Write_CSV);
    show_fig  = isfield(Opts, 'Visible')   && logical(Opts.Visible);
    close_fig = ~show_fig;
    if isfield(Opts, 'CloseFigure') && ~isempty(Opts.CloseFigure)
        close_fig = logical(Opts.CloseFigure);
    end
    dpi_val = 250;
    if isfield(Opts, 'DPI') && ~isempty(Opts.DPI)
        dpi_val = double(Opts.DPI);
    end

    comp_opts = struct('Write_CSV', write_csv, 'OutputDir', OutputDir);
    [Comp_Res, T] = Build_Policy_Wellbeing_Comparison_Ledger(Params_Work, suite_in, comp_opts);
    Spec = Comp_Res.Spec;
    B    = Comp_Res.N_Policies;

    % Sans-serif typography & canonical 5-plane palette (matches Plot_NZ_Wellbeing_Tomography_Summary)
    font_sans = 'Helvetica';
    c_ink     = [0.11, 0.15, 0.21];
    c_muted   = [0.40, 0.45, 0.52];
    c_grid    = [0.88, 0.90, 0.93];
    c_l1      = [0.76, 0.44, 0.12]; % Amber-Bronze (Silo L1 4-Yr Cash)
    c_l2      = [0.24, 0.62, 0.78]; % Cerulean Teal (Silo L2 25-Yr PV)
    c_wbA     = [0.08, 0.34, 0.56]; % Deep Ocean Blue (Tier A Direct Wellbeing)
    c_mirage  = [0.74, 0.18, 0.24]; % Crimson (Austerity / Telemetry Mirage)
    c_invest  = [0.10, 0.50, 0.34]; % Emerald (Investment Blind-Spot)
    c_tierC   = [0.84, 0.86, 0.89]; % Cool Slate (ker H Nullspace)
    c_planes  = [ ...
        0.13, 0.40, 0.67; ... % Asset
        0.85, 0.48, 0.13; ... % Time
        0.16, 0.58, 0.38; ... % Nature
        0.48, 0.28, 0.66; ... % Innovation
        0.78, 0.22, 0.28];    % Resilience

    vis_str = 'off';
    if show_fig
        vis_str = 'on';
    end
    fig = figure('Color', [1, 1, 1], 'Visible', vis_str, ...
        'Units', 'pixels', 'Position', [40, 40, 1654, 1169], ...
        'PaperUnits', 'inches', 'PaperSize', [16.54, 11.69], ...
        'PaperPositionMode', 'manual', 'PaperPosition', [0, 0, 16.54, 11.69], ...
        'InvertHardcopy', 'off');

    % =========================================================================
    % HEADER BANNER
    % =========================================================================
    axH = axes('Parent', fig, 'Position', [0.025, 0.928, 0.950, 0.062], 'Visible', 'off');
    hold(axH, 'on');
    xlim(axH, [0, 1]);
    ylim(axH, [0, 1]);
    patch([0; 1; 1; 0], [0.06; 0.06; 0.96; 0.96], [0.95, 0.97, 0.99], ...
        'Parent', axH, 'EdgeColor', [0.82, 0.86, 0.91], 'LineWidth', 0.8);
    patch([0; 0.006; 0.006; 0], [0.06; 0.06; 0.96; 0.96], c_wbA, ...
        'Parent', axH, 'EdgeColor', 'none');

    n_mir   = sum(strcmp(T.Mirage_Class, 'AUSTERITY_MIRAGE'));
    n_inv   = sum(strcmp(T.Mirage_Class, 'INVEST_BLINDSPOT'));
    max_sig = max(T.Sigma_Obs_Rel_Pct);

    ttl_str = sprintf('Policy-to-Wellbeing Tomography vs. Fiscal Silos (Table 44C): 1+3+1 Five-Ring Bridge — %s', prof_id);
    sub_str = sprintf(['%d Regimes Audited  |  %d Silo-L1 Austerity Mirages Exposed  |  %d Long-Horizon Investment Blind-Spots  |  ', ...
        'Peak Sensor Darkening: %+.1f%% SigObs  |  %d Tier C ker(H) Nullspace Indicators Masked (NaN)  |  Spatial Rollup Err <= %.1e'], ...
        B, n_mir, n_inv, max_sig, sum(Spec.Tier_C_Mask), Comp_Res.Max_Spatial_Rollup_Err);

    text(0.016, 0.66, ttl_str, 'Parent', axH, 'FontName', font_sans, ...
        'FontSize', 12.8, 'FontWeight', 'bold', 'Color', c_ink, 'Interpreter', 'none');
    text(0.016, 0.27, sub_str, 'Parent', axH, 'FontName', font_sans, ...
        'FontSize', 9.0, 'Color', c_muted, 'Interpreter', 'none');

    % =========================================================================
    % PANEL A (NW): SILO L1 VS SILO L2 VS TIER-A WELLBEING RANK REVERSALS
    % =========================================================================
    axA = axes('Parent', fig, 'Position', [0.145, 0.518, 0.335, 0.368], ...
        'FontName', font_sans, 'FontSize', 8.0, 'YDir', 'reverse', ...
        'Box', 'on', 'XColor', c_ink, 'YColor', c_ink, 'Color', [1, 1, 1]);
    hold(axA, 'on');

    y_pol     = (1:B)';
    short_pol = format_policy_labels(T.Tag);
    n_l1      = norm_asinh_unit(T.L1_OBEGAL_4Yr_BCurr, 0.50);
    n_l2      = norm_asinh_unit(T.L2_PV25_Asset_BCurr, 15.0);
    n_wb      = norm_asinh_unit(T.TierA_Mean_Goal_dEta, 1.00);

    xlim(axA, [-1.08, 1.62]);
    ylim(axA, [0.35, B + 1.55]);
    set(axA, 'YTick', y_pol, 'YTickLabel', short_pol, ...
        'XTick', [-1.0, -0.5, 0.0, 0.5, 1.0], ...
        'XTickLabel', {'-Max', '-Mid', '0 (SS0)', '+Mid', '+Max'});
    xlabel(axA, 'Signed asinh-Normalized Shift (L1 4-Yr Cash | L2 25-Yr Social CBA Flow-PV | Tier A Native)', ...
        'FontName', font_sans, 'FontSize', 8.5, 'Color', c_ink);
    title(axA, 'Panel A (NW): Silo L1 Cash vs. Silo L2 Flow-PV vs. Tier-A Native Reversals', ...
        'FontName', font_sans, 'FontSize', 10.2, 'FontWeight', 'bold', 'Color', c_ink, 'Interpreter', 'none');

    xg_A = [-1.0, -0.5, 0.5, 1.0; -1.0, -0.5, 0.5, 1.0];
    yg_A = repmat([0.35; B + 0.55], 1, 4);
    plot(axA, xg_A, yg_A, '-', 'Color', c_grid, 'LineWidth', 0.6);
    plot(axA, [0; 0], [0.35; B + 0.55], '-', 'Color', c_ink, 'LineWidth', 0.9);

    bh_g = 0.125;
    z_B  = zeros(B, 1);
    draw_hbar_patches(axA, min(z_B, n_l1), max(z_B, n_l1), y_pol - 0.25, bh_g, c_l1);
    draw_hbar_patches(axA, min(z_B, n_l2), max(z_B, n_l2), y_pol,        bh_g, c_l2);
    draw_hbar_patches(axA, min(z_B, n_wb), max(z_B, n_wb), y_pol + 0.25, bh_g, c_wbA);

    x_badge = max([z_B, n_l1, n_l2, n_wb], [], 2) + 0.04;
    for b = 1:B
        if T.Sensor_Dark_Flag(b)
            b_txt = sprintf('L1#%d->WB#%d [+%2.0f%% Sig]', T.L1_Rank(b), T.WB_TierA_Rank(b), T.Sigma_Obs_Rel_Pct(b));
        else
            b_txt = sprintf('L1#%d -> WB#%d', T.L1_Rank(b), T.WB_TierA_Rank(b));
        end
        if strcmp(T.Mirage_Class{b}, 'AUSTERITY_MIRAGE')
            b_col = c_mirage;
        elseif strcmp(T.Mirage_Class{b}, 'INVEST_BLINDSPOT')
            b_col = c_invest;
        else
            b_col = c_muted;
        end
        text(x_badge(b), y_pol(b), b_txt, 'Parent', axA, 'FontName', font_sans, ...
            'FontSize', 7.3, 'FontWeight', 'bold', 'Color', b_col, ...
            'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end

    draw_inline_legend(axA, [-1.02, -0.25, 0.56], B + 1.10, 0.09, 0.34, ...
        [c_l1; c_l2; c_wbA], ...
        {'Silo L1: 4-Yr Cash', 'Silo L2: 25-Yr PV', 'Tier A Wellbeing (30)'}, ...
        font_sans, 7.6, c_ink);

    % =========================================================================
    % PANEL B (SW): 1+3+1 FIVE-RING MODAL ATTRIBUTION (ATOMIC, PAIR & TELEMETRY)
    % =========================================================================
    axB = axes('Parent', fig, 'Position', [0.145, 0.068, 0.335, 0.372], ...
        'FontName', font_sans, 'FontSize', 8.2, 'YDir', 'reverse', ...
        'Box', 'on', 'XColor', c_ink, 'YColor', c_ink, 'Color', [1, 1, 1]);
    hold(axB, 'on');

    foc_idx = find(~ismember(T.Group, {'Macro_Bundle', 'Compact_Target'}));
    if isempty(foc_idx)
        foc_idx = (1:B)';
    end
    Bf        = numel(foc_idx);
    y_foc     = (1:Bf)';
    lbl_foc   = short_pol(foc_idx);
    P_Foc_Bx5 = Comp_Res.Plane_Goal_dEta_Bx5(foc_idx, :);

    P_pos = max(0.0, P_Foc_Bx5);
    P_neg = min(0.0, P_Foc_Bx5);
    C_pos = [zeros(Bf, 1), cumsum(P_pos, 2)];
    C_neg = [zeros(Bf, 1), cumsum(P_neg, 2)];

    min_xB = min(-1.55, min(C_neg(:, end)) - 0.35);
    max_xB = max(3.65,  max(C_pos(:, end)) + 0.65);
    xlim(axB, [min_xB, max_xB]);
    ylim(axB, [0.35, Bf + 1.45]);
    set(axB, 'YTick', y_foc, 'YTickLabel', lbl_foc);
    xlabel(axB, 'Mean Goal-Signed Link Shift Across 63 Active Indicators (dEta)', ...
        'FontName', font_sans, 'FontSize', 8.5, 'Color', c_ink);
    title(axB, 'Panel B (SW): 1+3+1 Five-Ring Signed Link Attribution (Atomic & Pair Shocks)', ...
        'FontName', font_sans, 'FontSize', 10.2, 'FontWeight', 'bold', 'Color', c_ink, 'Interpreter', 'none');

    xt_B = get(axB, 'XTick');
    xg_B = [xt_B; xt_B];
    yg_B = repmat([0.35; Bf + 0.55], 1, numel(xt_B));
    plot(axB, xg_B, yg_B, '-', 'Color', c_grid, 'LineWidth', 0.6);
    plot(axB, [0; 0], [0.35; Bf + 0.55], '-', 'Color', c_ink, 'LineWidth', 0.9);

    bh_B = 0.30;
    for p = 1:5
        draw_hbar_patches(axB, C_pos(:, p), C_pos(:, p + 1), y_foc, bh_B, c_planes(p, :));
        draw_hbar_patches(axB, C_neg(:, p + 1), C_neg(:, p), y_foc, bh_B, c_planes(p, :));
    end

    tot_foc = T.Active63_Mean_dEta(foc_idx);
    i_5b_f  = find(strcmp(T.Spec_Expr(foc_idx), '5B'), 1);
    i_1i_f  = find(strcmp(T.Spec_Expr(foc_idx), '1I'), 1);
    i_sy_f  = find(strcmp(T.Spec_Expr(foc_idx), '+C32 +C29'), 1);
    syn_add = 0.0;
    if ~isempty(i_5b_f) && ~isempty(i_1i_f) && ~isempty(i_sy_f)
        syn_add = tot_foc(i_sy_f) - (tot_foc(i_5b_f) + tot_foc(i_1i_f));
    end

    for k = 1:Bf
        if ~isempty(i_sy_f) && k == i_sy_f && syn_add > 0.0
            s_lbl = sprintf('%+.2f [+%0.2f syn]', tot_foc(k), syn_add);
            x_pos = C_pos(k, end) + 0.06;
            h_aln = 'left';
        elseif tot_foc(k) >= 0.0
            s_lbl = sprintf('%+.2f', tot_foc(k));
            x_pos = C_pos(k, end) + 0.06;
            h_aln = 'left';
        else
            s_lbl = sprintf('%+.2f', tot_foc(k));
            x_pos = C_neg(k, end) - 0.06;
            h_aln = 'right';
        end
        text(x_pos, y_foc(k), s_lbl, 'Parent', axB, 'FontName', font_sans, ...
            'FontSize', 7.6, 'FontWeight', 'bold', 'Color', c_ink, ...
            'HorizontalAlignment', h_aln, 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end

    leg_span = max_xB - min_xB;
    leg_xs   = min_xB + leg_span * [0.02, 0.20, 0.37, 0.56, 0.78];
    draw_inline_legend(axB, leg_xs, Bf + 1.02, 0.028 * leg_span, 0.30, ...
        c_planes, {'Asset (1)', 'Time (+3)', 'Nature (+3)', 'Innov (+3)', 'Resil (+1)'}, ...
        font_sans, 7.4, c_ink);

    % =========================================================================
    % PANEL C (SE): 18-DOMAIN TOMOGRAPHY MATRIX ACROSS FLAGSHIP REGIMES
    % =========================================================================
    axC = axes('Parent', fig, 'Position', [0.585, 0.068, 0.385, 0.372], ...
        'FontName', font_sans, 'FontSize', 7.8, 'YDir', 'reverse', ...
        'Box', 'on', 'XColor', c_ink, 'YColor', c_ink, 'Color', [1, 1, 1]);
    hold(axC, 'on');

    want_specs = {'1D', '+C26', '5A', '5B', '1I', '+C32 +C29', 'science_triple_kill', 'ss2_clean_base', ...
                  'fi_wave1_peruskoulu_ecec_1970s', 'fi_wave1_to_3_with_kotihoidontuki_drag', ...
                  'fi_wave4_disinfo_and_age18_2014_2023', 'fi_disinfo_without_peruskoulu_test', ...
                  'fi_remove_kotihoidontuki_unlock', 'fi_2024_2026_austerity_plus_nato', ...
                  'fi25_unlock_missing_aspect23_ss2', 'fi_full_ss2_aspect123_compact'};
    want_hdrs  = {'1D (-C26)', '+C26 Kai', '5A (-C29)', '5B (+C29)', '1I (+C32)', '+C32+C29', 'SciKill', 'SS2 Full', ...
                  'W1 Perusk', 'W2/3+Koti', 'W4 2023', 'CF1 NoPer', 'CF2 -Koti', 'CF3 Orpo', 'FI25-SS2', 'FI-SS2'};
    col_sel    = [];
    col_hdrs   = {};
    for w = 1:numel(want_specs)
        iw = find(strcmp(T.Spec_Expr, want_specs{w}), 1);
        if ~isempty(iw) && numel(col_sel) < 8
            col_sel(end + 1)  = iw; %#ok<AGROW>
            col_hdrs{end + 1} = want_hdrs{w}; %#ok<AGROW>
        end
    end
    if numel(col_sel) < min(4, B)
        col_sel  = 1:min(8, B);
        col_hdrs = compact_col_headers(short_pol(col_sel));
    end
    nC = numel(col_sel);

    dom_raw  = Comp_Res.Domains_18;
    nD       = numel(dom_raw);
    DS_1     = Comp_Res.Policy_Outputs{1}.Domain_Summary;
    tot_ind  = DS_1.N_Indicators;
    act_ind  = DS_1.N_TierA + DS_1.N_TierB;
    dark_ind = DS_1.N_NoData_Illuminated;
    [~, d_ord] = sortrows([tot_ind, DS_1.N_TierA, DS_1.N_TierB], [-1, -2, -3]);

    dom_lbl = shorten_domain_names_local(dom_raw(d_ord));
    for d = 1:nD
        if dark_ind(d_ord(d)) > 0
            dom_lbl{d} = sprintf('%s [+%dd]', dom_lbl{d}, dark_ind(d_ord(d)));
        end
    end
    Mat_DxC      = Comp_Res.Domain_Goal_dEta_18xB(d_ord, col_sel);
    is_null_dom  = (act_ind(d_ord) == 0);

    xlim(axC, [0.5, nC + 0.5]);
    ylim(axC, [0.5, nD + 1.65]);
    set(axC, 'XTick', 1:nC, 'XTickLabel', col_hdrs, 'YTick', 1:nD, 'YTickLabel', dom_lbl);
    title(axC, 'Panel C (SE): 18-Domain Goal-Signed Link Matrix ([+Nd] = Dark Sensors Illuminated)', ...
        'FontName', font_sans, 'FontSize', 10.2, 'FontWeight', 'bold', 'Color', c_ink, 'Interpreter', 'none');

    % Vectorized truecolor cell patch matrix [4 x (nD*nC)]
    [C_grid, R_grid] = meshgrid(1:nC, 1:nD);
    c_flat = C_grid(:)';
    r_flat = R_grid(:)';
    nCells = numel(c_flat);
    X_heat = [c_flat - 0.48; c_flat + 0.48; c_flat + 0.48; c_flat - 0.48];
    Y_heat = [r_flat - 0.46; r_flat - 0.46; r_flat + 0.46; r_flat + 0.46];

    val_flat  = Mat_DxC(:);
    null_flat = repmat(is_null_dom, nC, 1);
    s_heat    = asinh(val_flat / 0.35);
    s_max     = max(1e-6, max(abs(s_heat(~null_flat))));
    u_heat    = max(-1.0, min(1.0, s_heat / s_max));

    RGB_cells = map_diverging_rgb(u_heat, null_flat, c_mirage, [0.98, 0.98, 0.99], c_wbA, c_tierC);
    patch(X_heat, Y_heat, reshape(RGB_cells, [1, nCells, 3]), ...
        'Parent', axC, 'EdgeColor', [0.86, 0.88, 0.91], 'LineWidth', 0.45);

    null_rows = find(is_null_dom);
    for nr = 1:numel(null_rows)
        text((nC + 1) / 2.0, null_rows(nr), '100% Tier C ker(H) Nullspace = NaN (zero shadow-pricing)', ...
            'Parent', axC, 'FontName', font_sans, 'FontSize', 7.3, 'FontAngle', 'italic', ...
            'Color', [0.25, 0.29, 0.35], 'HorizontalAlignment', 'center', ...
            'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end

    draw_inline_legend(axC, [0.65, 3.15, 5.85], nD + 1.12, 0.32, 0.34, ...
        [c_mirage; c_wbA; c_tierC], ...
        {'Welfare Loss (-dEta)', 'Welfare Gain (+dEta)', 'Tier C ker(H) NaN'}, ...
        font_sans, 7.4, c_ink);

    % =========================================================================
    % PANEL D (NE): 5-REGION SPATIAL INCIDENCE & +C32+C29 SUPERMODULAR WEDGE
    % =========================================================================
    axD = axes('Parent', fig, 'Position', [0.555, 0.518, 0.415, 0.368], ...
        'FontName', font_sans, 'FontSize', 8.5, ...
        'Box', 'on', 'XColor', c_ink, 'YColor', c_ink, 'Color', [1, 1, 1]);
    hold(axD, 'on');

    x_reg5      = (1:5)';
    primate_lbl = strrep(Spec.Spatial.Regions_5{5}, '_', ' ');
    reg_lbl5    = {'Rural North', 'Rural South', 'Small Urban', 'Large Urban', primate_lbl};
    Reg_5xB     = Comp_Res.Region_Goal_dEta_5xB;

    i_1D  = find(strcmp(T.Spec_Expr, '1D'), 1);
    i_p26 = find(strcmp(T.Spec_Expr, '+C26'), 1);
    i_5A  = find(strcmp(T.Spec_Expr, '5A'), 1);
    i_5B  = find(strcmp(T.Spec_Expr, '5B'), 1);
    i_1I  = find(strcmp(T.Spec_Expr, '1I'), 1);
    i_syn = find(strcmp(T.Spec_Expr, '+C32 +C29'), 1);
    is_nz_canonical_D = (~isempty(i_5B) && ~isempty(i_1I) && ~isempty(i_syn)) || ...
                        (~isempty(i_1D) && ~isempty(i_p26) && ~isempty(i_5A));

    xlim(axD, [0.7, 5.3]);
    set(axD, 'XTick', 1:5, 'XTickLabel', reg_lbl5);
    ylabel(axD, 'Regional Mean Goal-Signed Link Shift (dEta)', ...
        'FontName', font_sans, 'FontSize', 8.8, 'Color', c_ink);

    if is_nz_canonical_D
        title(axD, 'Panel D (NE): 5-Region Spatial Incidence & +C32+C29 Supermodular Surplus', ...
            'FontName', font_sans, 'FontSize', 10.2, 'FontWeight', 'bold', 'Color', c_ink, 'Interpreter', 'none');

        y_all_D = [];
        if ~isempty(i_5B) && ~isempty(i_1I) && ~isempty(i_syn)
            y_add_5 = Reg_5xB(:, i_5B) + Reg_5xB(:, i_1I);
            y_jnt_5 = Reg_5xB(:, i_syn);
            y_all_D = [y_all_D; y_add_5; y_jnt_5];
        end
        for idx_chk = [i_1D, i_p26, i_5A]
            if ~isempty(idx_chk)
                y_all_D = [y_all_D; Reg_5xB(:, idx_chk)]; %#ok<AGROW>
            end
        end
        if isempty(y_all_D)
            y_all_D = Reg_5xB(:);
        end
        y_lo_D = min(-1.45, min(y_all_D) - 0.30);
        y_hi_D = max(3.85,  max(y_all_D) + 0.75);
        ylim(axD, [y_lo_D, y_hi_D]);

        xg_D = [1:5; 1:5];
        yg_D = repmat([y_lo_D; y_hi_D], 1, 5);
        plot(axD, xg_D, yg_D, '-', 'Color', c_grid, 'LineWidth', 0.6);
        plot(axD, [0.7; 5.3], [0; 0], '-', 'Color', c_ink, 'LineWidth', 0.9);

        % Shaded supermodular surplus ribbon between Additive (+C32)+(+C29) and Joint (+C32 +C29)
        if ~isempty(i_5B) && ~isempty(i_1I) && ~isempty(i_syn)
            x_poly = [x_reg5; flipud(x_reg5)];
            y_poly = [y_add_5; flipud(y_jnt_5)];
            patch(x_poly, y_poly, [0.85, 0.94, 0.89], ...
                'Parent', axD, 'EdgeColor', 'none');
            plot(axD, x_reg5, y_jnt_5, '-o', 'Color', c_invest, 'LineWidth', 2.2, ...
                'MarkerSize', 5.5, 'MarkerFaceColor', c_invest);
            plot(axD, x_reg5, y_add_5, '--s', 'Color', [0.22, 0.62, 0.45], 'LineWidth', 1.5, ...
                'MarkerSize', 4.8, 'MarkerFaceColor', [1, 1, 1]);

            [pk_syn, i_pk] = max(y_jnt_5 - y_add_5);
            text(x_reg5(i_pk), y_jnt_5(i_pk) + 0.16, ...
                sprintf('Supermodular wedge: +%0.2f dEta in %s', pk_syn, reg_lbl5{i_pk}), ...
                'Parent', axD, 'FontName', font_sans, 'FontSize', 7.8, 'FontWeight', 'bold', ...
                'Color', c_invest, 'HorizontalAlignment', 'center', 'Interpreter', 'none');
        end

        if ~isempty(i_p26)
            plot(axD, x_reg5, Reg_5xB(:, i_p26), '-^', 'Color', c_wbA, 'LineWidth', 1.8, ...
                'MarkerSize', 5.0, 'MarkerFaceColor', c_wbA);
        end
        if ~isempty(i_1D)
            plot(axD, x_reg5, Reg_5xB(:, i_1D), ':v', 'Color', c_l1, 'LineWidth', 1.6, ...
                'MarkerSize', 4.8, 'MarkerFaceColor', c_l1);
        end
        if ~isempty(i_5A)
            plot(axD, x_reg5, Reg_5xB(:, i_5A), '-.d', 'Color', c_mirage, 'LineWidth', 1.7, ...
                'MarkerSize', 5.0, 'MarkerFaceColor', c_mirage);
        end

        draw_inline_legend(axD, [0.80, 2.38, 3.92], y_hi_D - 0.22, 0.16, 0.16, ...
            [c_invest; 0.22, 0.62, 0.45; c_wbA], ...
            {'Joint +C32+C29', 'Additive (+C32)+(+C29)', '+C26 Local Hot Kai'}, ...
            font_sans, 7.5, c_ink);
        draw_inline_legend(axD, [0.80, 2.38], y_hi_D - 0.50, 0.16, 0.16, ...
            [c_l1; c_mirage], ...
            {'1D (-C26) Lunch Cut', '5A (-C29) Civic/Arts Cut'}, ...
            font_sans, 7.5, c_ink);
    else
        title(axD, sprintf('Panel D (NE): 5-Region Spatial Incidence & Foundation Wedge (%s)', Spec.Country_Code), ...
            'FontName', font_sans, 'FontSize', 10.2, 'FontWeight', 'bold', 'Color', c_ink, 'Interpreter', 'none');
        render_general_spatial_panel(axD, x_reg5, reg_lbl5, Reg_5xB, T, short_pol, ...
            font_sans, c_ink, c_grid, c_invest, c_wbA, c_l2, c_l1, c_mirage);
    end

    % =========================================================================
    % EXPORT HIGH-RESOLUTION A3 LANDSCAPE PNG
    % =========================================================================
    png_path = fullfile(OutputDir, sprintf('Fig44C_Policy_Wellbeing_Vs_Silos_%s.png', prof_id));
    print(fig, png_path, '-dpng', sprintf('-r%d', round(dpi_val)));

    if close_fig
        close(fig);
        fig_out = [];
    else
        fig_out = fig;
    end

    Out = struct( ...
        'Profile_ID',      prof_id, ...
        'PNG_Path',        png_path, ...
        'CSV_Path',        Comp_Res.CSV_Path, ...
        'Figure',          fig_out, ...
        'Comparison_Res',  Comp_Res, ...
        'Comparison_Tbl',  T);
end

%% ========================================================================
%  VECTORIZED GRAPHICS & LABEL HELPERS (ZERO SCALAR PATCH LOOPS)
%  ========================================================================
function u = norm_asinh_unit(x_col, s_ref)
    a = asinh(double(x_col(:)) / s_ref);
    m = max(1e-9, max(abs(a)));
    u = a / m;
end

function draw_hbar_patches(ax, x0_col, x1_col, y_col, half_h, rgb_1x3)
    keep = abs(x1_col - x0_col) > 1e-12;
    if ~any(keep)
        return;
    end
    x0 = x0_col(keep)';
    x1 = x1_col(keep)';
    yc = y_col(keep)';
    Xv = [x0; x1; x1; x0];
    Yv = [yc - half_h; yc - half_h; yc + half_h; yc + half_h];
    patch(Xv, Yv, rgb_1x3, 'Parent', ax, 'EdgeColor', 'none');
end

function draw_inline_legend(ax, x_starts, y_mid, box_w, box_h, colors_Kx3, labels_K, font_name, font_sz, txt_col)
    K = numel(labels_K);
    for k = 1:K
        xs = x_starts(k);
        patch([xs; xs + box_w; xs + box_w; xs], ...
              [y_mid - 0.5 * box_h; y_mid - 0.5 * box_h; y_mid + 0.5 * box_h; y_mid + 0.5 * box_h], ...
              colors_Kx3(k, :), 'Parent', ax, 'EdgeColor', 'none');
        text(xs + box_w * 1.28, y_mid, labels_K{k}, 'Parent', ax, ...
            'FontName', font_name, 'FontSize', font_sz, 'Color', txt_col, ...
            'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end
end

function RGB = map_diverging_rgb(u_col, null_mask, c_neg, c_zero, c_pos, c_null)
    n   = numel(u_col);
    RGB = zeros(n, 3);
    pos = (u_col >= 0.0) & (~null_mask);
    neg = (u_col <  0.0) & (~null_mask);
    tp  = u_col(pos);
    tn  = -u_col(neg);
    RGB(pos, :) = (1.0 - tp) * c_zero + tp * c_pos;
    RGB(neg, :) = (1.0 - tn) * c_zero + tn * c_neg;
    if any(null_mask)
        RGB(null_mask, :) = repmat(c_null, sum(null_mask), 1);
    end
end

function out = format_policy_labels(tags)
    map_from = { ...
        '1D_Lunch_Outsource',         '1D (-C26) $3 Lunch Cut'; ...
        '1D_Plus_Local_Hot_Kai',      '+C26 Local Hot Kai Hubs'; ...
        '5A_Civic_Arts_Cuts',         '5A (-C29) Civic/Arts Cut'; ...
        '5B_Doc1E_Joiner_Passport',   '5B (+C29) Joiner Passport'; ...
        '1H_Cycleway_Active_Cuts',    '1H (-C32) Active Cut'; ...
        '1I_Paneke_Poneke_Build',     '1I (+C32) Paneke Poneke'; ...
        'Syn_Active_x_Joiner',        '+C32+C29 Joint Synergy'; ...
        'Sci_Triple_Kill_Darken',     'Science Triple Kill'; ...
        'NIWA_Telemetry_Restore',     'NIWA Telemetry Restore'; ...
        'Domestic_15_Coalition',      'Domestic 15 Coalition'; ...
        'Inverted_2026_RoadNotTaken', 'Inverted 2026 Road'; ...
        'SS1_Phase1_Foundation',         'SS1 Phase-1 Compact'; ...
        'SS2_Full_Compact',              'SS2 Full Compact'; ...
        'FI_W1_Peruskoulu_ECEC',         'FI-W1 Peruskoulu + School Kai'; ...
        'FI_W23_Kotihoidontuki_Drag',    'FI-W2/3 Buildout (+Koti Drag)'; ...
        'FI_W4_2023_SteadyState',        'FI-W4 2023 (+Disinfo & Age18)'; ...
        'FI_CF1_Disinfo_NoPeruskoulu',   'FI-CF1 Disinfo w/o Peruskoulu'; ...
        'FI_CF2_Repeal_Kotihoidontuki',  'FI-CF2 Repeal Kotihoidontuki'; ...
        'FI_CF3_OrpoPurra_NATO',         'FI-CF3 2024-26 Austerity+NATO'; ...
        'FI25_Repeal_Kotihoidontuki',    'FI25 Repeal Kotihoidontuki'; ...
        'FI25_Aspect2_LVT_YouthGrant',   'FI25 Aspect-2 LVT+YouthGrant'; ...
        'FI25_Unlock_Aspect23_SS2',      'FI25 Unlock Aspect 2+3 SS2'; ...
        'FI_SS2_Full_Compact',           'FI-SS2 Full Aspect 1+2+3'};
    out = tags;
    for i = 1:numel(tags)
        m = find(strcmp(tags{i}, map_from(:, 1)), 1);
        if ~isempty(m)
            out{i} = map_from{m, 2};
        end
    end
end

function out = shorten_domain_names_local(dom_in)
    out = dom_in;
    for i = 1:numel(dom_in)
        s = dom_in{i};
        s = strrep(s, 'Civic engagement and governance', 'Civic & governance');
        s = strrep(s, 'Cultural capability and belonging', 'Culture & belonging');
        s = strrep(s, 'Environment and natural capital', 'Environment & Taiao');
        s = strrep(s, 'Housing and urban environment', 'Housing & urban');
        s = strrep(s, 'Income, consumption and wealth', 'Income & wealth');
        s = strrep(s, 'Knowledge and skills', 'Knowledge & skills');
        s = strrep(s, 'Leisure and free time', 'Leisure & time');
        s = strrep(s, 'Safety and security', 'Safety & security');
        s = strrep(s, 'Social connections', 'Social connections');
        s = strrep(s, 'Subjective wellbeing', 'Subjective wellbeing');
        s = strrep(s, 'Work, care and volunteering', 'Work, care & Waring');
        if numel(s) > 24
            s = [s(1:22), '..'];
        end
        out{i} = s;
    end
end

function hdrs = compact_col_headers(lbls)
    hdrs = cell(1, numel(lbls));
    for k = 1:numel(lbls)
        s = char(lbls{k});
        if numel(s) > 10
            s = s(1:10);
        end
        hdrs{k} = s;
    end
end

function render_general_spatial_panel(axD, x_reg5, reg_lbl5, Reg_5xB, T, short_pol, ...
    font_sans, c_ink, c_grid, c_invest, c_wbA, c_l2, c_l1, c_mirage)

    B = size(Reg_5xB, 2);
    i_w4  = find(strcmp(T.Spec_Expr, 'fi_wave4_disinfo_and_age18_2014_2023'), 1);
    i_cf1 = find(strcmp(T.Spec_Expr, 'fi_disinfo_without_peruskoulu_test'), 1);

    pref = {'fi_full_ss2_aspect123_compact', 'fi25_unlock_missing_aspect23_ss2', ...
            'fi_remove_kotihoidontuki_unlock', 'fi_wave4_disinfo_and_age18_2014_2023', ...
            'fi_wave1_peruskoulu_ecec_1970s', 'fi_disinfo_without_peruskoulu_test', ...
            'fi_2024_2026_austerity_plus_nato'};
    sel = [];
    for k = 1:numel(pref)
        ik = find(strcmp(T.Spec_Expr, pref{k}), 1);
        if ~isempty(ik) && ~ismember(ik, sel) && numel(sel) < 5
            sel(end + 1) = ik; %#ok<AGROW>
        end
    end
    if isempty(sel)
        [~, ord_m] = sort(T.Active63_Mean_dEta, 'descend');
        sel = unique([ord_m(1:min(3, B)); ord_m(max(1, B - 1):B)], 'stable')';
    end

    y_vals = Reg_5xB(:, sel);
    y_span = max(1.0, max(y_vals(:)) - min(y_vals(:)));
    y_lo_D = min(-0.80, min(y_vals(:)) - 0.16 * y_span);
    y_hi_D = max(1.60,  max(y_vals(:)) + 0.34 * y_span);
    ylim(axD, [y_lo_D, y_hi_D]);

    xg_D = [1:5; 1:5];
    yg_D = repmat([y_lo_D; y_hi_D], 1, 5);
    plot(axD, xg_D, yg_D, '-', 'Color', c_grid, 'LineWidth', 0.6);
    plot(axD, [0.7; 5.3], [0; 0], '-', 'Color', c_ink, 'LineWidth', 0.9);

    if ~isempty(i_w4) && ~isempty(i_cf1)
        y_hi_rib = Reg_5xB(:, i_w4);
        y_lo_rib = Reg_5xB(:, i_cf1);
        patch([x_reg5; flipud(x_reg5)], [y_lo_rib; flipud(y_hi_rib)], [0.86, 0.94, 0.90], ...
            'Parent', axD, 'EdgeColor', 'none');
        [pk_w, i_pk] = max(y_hi_rib - y_lo_rib);
        text(x_reg5(i_pk), y_hi_rib(i_pk) + 0.05 * y_span, ...
            sprintf('Peruskoulu foundation buffer: +%0.2f dEta in %s', pk_w, reg_lbl5{i_pk}), ...
            'Parent', axD, 'FontName', font_sans, 'FontSize', 7.6, 'FontWeight', 'bold', ...
            'Color', c_invest, 'HorizontalAlignment', 'center', 'Interpreter', 'none');
    end

    styles  = {'-o', '-^', '--s', ':v', '-.d'};
    palette = [c_invest; c_wbA; c_l2; c_l1; c_mirage];
    nS      = numel(sel);
    leg_lbl = cell(1, nS);
    for s_i = 1:nS
        bi = sel(s_i);
        plot(axD, x_reg5, Reg_5xB(:, bi), styles{s_i}, 'Color', palette(s_i, :), ...
            'LineWidth', 1.85, 'MarkerSize', 5.0, 'MarkerFaceColor', palette(s_i, :));
        lb = char(short_pol{bi});
        if numel(lb) > 22
            lb = [lb(1:20), '..'];
        end
        leg_lbl{s_i} = lb;
    end

    n_row1 = min(3, nS);
    xs1    = [0.80, 2.32, 3.84];
    bh_leg = 0.045 * (y_hi_D - y_lo_D);
    draw_inline_legend(axD, xs1(1:n_row1), y_hi_D - 0.065 * (y_hi_D - y_lo_D), 0.15, bh_leg, ...
        palette(1:n_row1, :), leg_lbl(1:n_row1), font_sans, 7.3, c_ink);
    if nS > 3
        n_row2 = nS - 3;
        draw_inline_legend(axD, xs1(1:n_row2), y_hi_D - 0.145 * (y_hi_D - y_lo_D), 0.15, bh_leg, ...
            palette(4:nS, :), leg_lbl(4:nS), font_sans, 7.3, c_ink);
    end
end
