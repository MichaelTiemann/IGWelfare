function Out = Plot_NZ_Wellbeing_Tomography_Summary(Params, Opts)
%% PLOT_NZ_WELLBEING_TOMOGRAPHY_SUMMARY (TABLES 44 & 44B — 76-INDICATOR TOMOGRAPHY)
% File: plots/tomography_and_validation/Plot_NZ_Wellbeing_Tomography_Summary.m
% Cross-platform (MATLAB HG2 & GNU Octave) 4-panel A3_landscape sans-serif slide
% following counter-clockwise narrative layout (NW -> SW -> SE -> NE):
%   Panel A (NW): Epistemic Coverage Across 18 Domains (30 Tier A, 33 Tier B, 13 Tier C ker H)
%   Panel B (SW): 5-Plane Multi-Modal Link Attribution by Domain (Asset/Time/Nature/Innov/Resil)
%   Panel C (SE): Sensor-Darkening Mirage Audit — All 16 Stats NZ (No Data) Indicators
%   Panel D (NE): Regional Goal-Normalized Radar Journey (SS0 -> SS1 -> SS2 Across 5 Regions)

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

    RegimeTag = 'SS2_Canonical';
    if isfield(Opts, 'Regime_Tag') && ~isempty(Opts.Regime_Tag)
        RegimeTag = char(Opts.Regime_Tag);
    end
    MidRegimeTag = 'SS1_Canonical';
    if isfield(Opts, 'Mid_Regime_Tag') && ~isempty(Opts.Mid_Regime_Tag)
        MidRegimeTag = char(Opts.Mid_Regime_Tag);
    end

    write_csv = isfield(Opts, 'Write_CSV') && logical(Opts.Write_CSV);
    show_fig  = isfield(Opts, 'Visible') && logical(Opts.Visible);
    close_fig = ~show_fig;
    if isfield(Opts, 'CloseFigure') && ~isempty(Opts.CloseFigure)
        close_fig = logical(Opts.CloseFigure);
    end
    dpi_val = 250;
    if isfield(Opts, 'DPI') && ~isempty(Opts.DPI)
        dpi_val = double(Opts.DPI);
    end

    led_opts = struct('Write_CSV', write_csv, 'OutputDir', OutputDir);
    no_csv   = struct('Write_CSV', false, 'OutputDir', OutputDir);

    [W_Res, W_Tbl] = Compute_Wellbeing_Projection_Ledger(Params.Profile_ID, [], RegimeTag, led_opts);
    [S_SS1, ~]     = Compute_Wellbeing_Spatial_Rollup(Params.Profile_ID, MidRegimeTag, no_csv);
    [S_Res, ~]     = Compute_Wellbeing_Spatial_Rollup(Params.Profile_ID, RegimeTag, led_opts);
    Spec = W_Res.Spec;

    % Sans-serif palette & typography
    font_sans = 'Helvetica';
    c_ink     = [0.11, 0.15, 0.21];
    c_muted   = [0.40, 0.45, 0.52];
    c_grid    = [0.88, 0.90, 0.93];
    c_tierA   = [0.08, 0.34, 0.56]; % Deep Ocean Blue (Native)
    c_tierB   = [0.24, 0.62, 0.78]; % Cerulean Teal (Projected)
    c_tierC   = [0.76, 0.79, 0.83]; % Cool Slate (ker H Nullspace)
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
    patch([0; 0.006; 0.006; 0], [0.06; 0.06; 0.96; 0.96], c_tierA, ...
        'Parent', axH, 'EdgeColor', 'none');

    imp_act   = S_Res.Improved_8(~Spec.Tier_C_Mask, :);
    n_reg_imp = sum(imp_act(:) == 1.0);
    is_nz_doc = strcmpi(Spec.Country_Code, 'NZ');

    if is_nz_doc
        ttl_str = sprintf('Multi-Modal Wellbeing Tomography: Stats NZ Nga Tutohu Aotearoa (76 Indicators) — %s (SS0 -> SS1 -> SS2)', ...
            char(Params.Profile_ID));
        sub_str = sprintf(['%d Tier A Native  |  %d Tier B 5-Plane Projected  |  %d Tier C ker(H) Nullspace (NaN-masked, zero shadow-pricing)  |  ', ...
            '%d/%d Stats NZ (No Data) Dark Sensors Illuminated  |  %d/%d National & %d/%d Regional Cells Improved'], ...
            sum(Spec.Tier_A_Mask), sum(Spec.Tier_B_Mask), sum(Spec.Tier_C_Mask), ...
            W_Res.N_NoData_Illuminated, sum(~Spec.Official_HasData), ...
            W_Res.N_Improved, W_Res.N_Active, n_reg_imp, W_Res.N_Active * 8);
    else
        ttl_str = sprintf('Multi-Modal Wellbeing Tomography: %s 76-Indicator Twin (%s) — %s (SS0 -> SS1 -> SS2)', ...
            Spec.Country_Code, Spec.Official_Agency_Label, char(Params.Profile_ID));
        sub_str = sprintf(['%d Tier A Native  |  %d Tier B 5-Plane Projected  |  %d Tier C ker(H) Nullspace (NaN-masked, zero shadow-pricing)  |  ', ...
            '%d/%d Blank %s Sensors Illuminated (%d/76 Observed Directly)  |  %d/%d National & %d/%d Regional Cells Improved'], ...
            sum(Spec.Tier_A_Mask), sum(Spec.Tier_B_Mask), sum(Spec.Tier_C_Mask), ...
            W_Res.N_NoData_Illuminated, sum(~Spec.Official_HasData), Spec.Country_Code, sum(Spec.Official_HasData), ...
            W_Res.N_Improved, W_Res.N_Active, n_reg_imp, W_Res.N_Active * 8);
    end

    text(0.016, 0.66, ttl_str, 'Parent', axH, 'FontName', font_sans, ...
        'FontSize', 13, 'FontWeight', 'bold', 'Color', c_ink, 'Interpreter', 'none');
    text(0.016, 0.27, sub_str, 'Parent', axH, 'FontName', font_sans, ...
        'FontSize', 9.2, 'Color', c_muted, 'Interpreter', 'none');

    % =========================================================================
    % VECTORIZED 18-DOMAIN AGGREGATION (SHARED ORDER FOR PANELS A & B)
    % =========================================================================
    [dom_unique, ~, dom_idx] = unique(Spec.Domain, 'stable');
    n_dom    = numel(dom_unique);
    D_18x76  = double((1:n_dom)' == dom_idx(:)');
    Cnt_18x3 = D_18x76 * double([Spec.Tier_A_Mask, Spec.Tier_B_Mask, Spec.Tier_C_Mask]);
    ND_Illum = D_18x76 * double((~Spec.StatsNZ_HasData) & (~Spec.Tier_C_Mask));

    [~, ord]   = sortrows([sum(Cnt_18x3, 2), Cnt_18x3(:, 1), Cnt_18x3(:, 2)], [-1, -2, -3]);
    dom_sorted = shorten_domain_names(dom_unique(ord));
    Cnt_S      = Cnt_18x3(ord, :);
    ND_S       = ND_Illum(ord);
    y_dom      = (1:n_dom)';

    % =========================================================================
    % PANEL A (NW): EPISTEMIC COVERAGE ACROSS 18 DOMAINS
    % =========================================================================
    axA = axes('Parent', fig, 'Position', [0.135, 0.515, 0.335, 0.372], ...
        'FontName', font_sans, 'FontSize', 8.5, 'YDir', 'reverse', ...
        'Box', 'on', 'XColor', c_ink, 'YColor', c_ink, 'Color', [1, 1, 1]);
    hold(axA, 'on');
    xlim(axA, [0, 13.8]);
    ylim(axA, [0.3, n_dom + 1.55]);
    set(axA, 'YTick', y_dom, 'YTickLabel', dom_sorted, 'XTick', 0:2:12);
    xlabel(axA, 'Number of Wellbeing Indicators', 'FontName', font_sans, 'FontSize', 9, 'Color', c_ink);
    title(axA, 'Panel A (NW): Epistemic Tier Coverage by Domain (76 Indicators)', ...
        'FontName', font_sans, 'FontSize', 10.5, 'FontWeight', 'bold', 'Color', c_ink, 'Interpreter', 'none');

    xg_A = [2:2:12; 2:2:12];
    yg_A = repmat([0.3; n_dom + 0.5], 1, size(xg_A, 2));
    plot(axA, xg_A, yg_A, '-', 'Color', c_grid, 'LineWidth', 0.6);

    bh = 0.33;
    c0 = zeros(n_dom, 1);
    c1 = Cnt_S(:, 1);
    c2 = c1 + Cnt_S(:, 2);
    c3 = c2 + Cnt_S(:, 3);
    draw_hbar_patches(axA, c0, c1, y_dom, bh, c_tierA);
    draw_hbar_patches(axA, c1, c2, y_dom, bh, c_tierB);
    draw_hbar_patches(axA, c2, c3, y_dom, bh, c_tierC);

    lbl_A = cell(n_dom, 1);
    for d = 1:n_dom
        if ND_S(d) > 0
            lbl_A{d} = sprintf('%d  [+%d dark]', c3(d), ND_S(d));
        else
            lbl_A{d} = sprintf('%d', c3(d));
        end
    end
    text(c3 + 0.18, y_dom, lbl_A, 'Parent', axA, 'FontName', font_sans, ...
        'FontSize', 7.8, 'Color', c_ink, 'VerticalAlignment', 'middle', 'Interpreter', 'none');

    draw_inline_legend(axA, [0.3, 4.3, 9.1], n_dom + 1.05, 0.45, 0.34, ...
        [c_tierA; c_tierB; c_tierC], ...
        {'Tier A Native (30)', 'Tier B Projected (33)', 'Tier C ker H (13)'}, font_sans, 7.8, c_ink);

    % =========================================================================
    % PANEL B (SW): 5-PLANE MULTI-MODAL LINK ATTRIBUTION BY DOMAIN
    % =========================================================================
    axB = axes('Parent', fig, 'Position', [0.135, 0.068, 0.335, 0.372], ...
        'FontName', font_sans, 'FontSize', 8.5, 'YDir', 'reverse', ...
        'Box', 'on', 'XColor', c_ink, 'YColor', c_ink, 'Color', [1, 1, 1]);
    hold(axB, 'on');
    xlim(axB, [0, 100]);
    ylim(axB, [0.3, n_dom + 1.55]);
    set(axB, 'YTick', y_dom, 'YTickLabel', dom_sorted, 'XTick', 0:20:100);
    xlabel(axB, 'Share of Welfare-Aligned SS2 Link Lift (%)', 'FontName', font_sans, 'FontSize', 9, 'Color', c_ink);
    title(axB, 'Panel B (SW): 5-Plane Modal Attribution of SS2 Wellbeing Lift', ...
        'FontName', font_sans, 'FontSize', 10.5, 'FontWeight', 'bold', 'Color', c_ink, 'Interpreter', 'none');

    hib_sign       = 2.0 * double(Spec.Higher_Is_Better) - 1.0;
    Plane_Raw_76x5 = W_Res.Delta_Eta_By_Plane_76x5;
    Plane_Raw_76x5(Spec.Tier_C_Mask, :) = 0.0;
    Aligned_76x5   = max(0.0, hib_sign .* Plane_Raw_76x5);
    Dom_Plane_18x5 = D_18x76(ord, :) * Aligned_76x5;
    dom_tot        = sum(Dom_Plane_18x5, 2);
    act_dom        = dom_tot > 1e-12;
    Share_18x5     = zeros(n_dom, 5);
    Share_18x5(act_dom, :) = 100.0 * (Dom_Plane_18x5(act_dom, :) ./ dom_tot(act_dom));

    Cum_18x6 = [zeros(n_dom, 1), cumsum(Share_18x5, 2)];
    for p = 1:5
        draw_hbar_patches(axB, Cum_18x6(:, p), Cum_18x6(:, p + 1), y_dom, bh, c_planes(p, :));
    end

    null_dom = find(~act_dom);
    if ~isempty(null_dom)
        draw_hbar_patches(axB, zeros(numel(null_dom), 1), 100.0 * ones(numel(null_dom), 1), ...
            y_dom(null_dom), bh, [0.91, 0.92, 0.94]);
        for k = 1:numel(null_dom)
            text(50.0, y_dom(null_dom(k)), '100% ker(H) nullspace — requires MFA waste satellite', ...
                'Parent', axB, 'FontName', font_sans, 'FontSize', 7.6, 'FontAngle', 'italic', ...
                'Color', c_muted, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
                'Interpreter', 'none');
        end
    end

    draw_inline_legend(axB, [1.5, 19.5, 36.5, 55.5, 78.5], n_dom + 1.05, 3.2, 0.34, ...
        c_planes, {'Asset', 'Time', 'Nature', 'Innovation', 'Resilience'}, font_sans, 7.8, c_ink);

    % =========================================================================
    % PANEL C (SE): SENSOR-DARKENING MIRAGE AUDIT (16 STATS NZ NO-DATA SENSORS)
    % =========================================================================
    axC = axes('Parent', fig, 'Position', [0.498, 0.068, 0.477, 0.372], ...
        'FontName', font_sans, 'FontSize', 8.2, 'YDir', 'reverse', ...
        'Box', 'on', 'XColor', c_ink, 'YColor', c_ink, 'Color', [1, 1, 1]);
    hold(axC, 'on');
    nd_all    = find(~Spec.Official_HasData);
    tier_rank = 1 * Spec.Tier_A_Mask(nd_all) + 2 * Spec.Tier_B_Mask(nd_all) + 3 * Spec.Tier_C_Mask(nd_all);
    [~, nd_o] = sortrows([tier_rank, (1:numel(nd_all))'], [1, 2]);
    nd_idx    = nd_all(nd_o);
    n_nd      = numel(nd_idx);
    y_nd      = (1:n_nd)' + 0.65;

    xlim(axC, [0, 100]);
    ylim(axC, [0.1, max(8.3, n_nd + 1.3)]);
    set(axC, 'XTick', [], 'YTick', []);
    if is_nz_doc
        c_xlbl = '9/16 Blank Official Sensors Illuminated Structurally   |   7/16 Protected as Explicit ker(H) Nullspace';
        c_titl = 'Panel C (SE): Illuminating Stats NZ''s 16 (No Data) Dark Sensors (-C31 Mirage Audit)';
        c_col2 = 'Stats NZ (No Data) Indicator';
    else
        n_nd_act  = sum(~Spec.Tier_C_Mask(nd_idx));
        n_nd_null = sum(Spec.Tier_C_Mask(nd_idx));
        c_xlbl = sprintf('%d/%d Blank %s Sensors Illuminated Structurally   |   %d/%d Protected as Explicit ker(H) Nullspace', ...
            n_nd_act, n_nd, Spec.Official_Agency_Label, n_nd_null, n_nd);
        c_titl = sprintf('Panel C (SE): %s Dark-Sensor Illumination Audit (%d Blank Official Sensors vs. 16 in NZ)', ...
            Spec.Official_Agency_Label, n_nd);
        c_col2 = sprintf('%s (No Data) Indicator', Spec.Country_Code);
    end
    xlabel(axC, c_xlbl, 'FontName', font_sans, 'FontSize', 8.8, 'Color', c_ink, 'Interpreter', 'none');
    title(axC, c_titl, 'FontName', font_sans, 'FontSize', 10.5, 'FontWeight', 'bold', 'Color', c_ink, 'Interpreter', 'none');

    patch([0; 100; 100; 0], [0.1; 0.1; 1.15; 1.15], [0.92, 0.94, 0.97], ...
        'Parent', axC, 'EdgeColor', 'none');
    text([2.0; 15.5; 56.5; 72.5], [0.65; 0.65; 0.65; 0.65], ...
        {'Tier'; c_col2; 'Plane'; 'SS0 -> SS2 Readout / Boundary'}, ...
        'Parent', axC, 'FontName', font_sans, 'FontSize', 8.0, 'FontWeight', 'bold', ...
        'Color', c_ink, 'VerticalAlignment', 'middle', 'Interpreter', 'none');

    even_rows = y_nd(2:2:end);
    draw_hbar_patches(axC, zeros(numel(even_rows), 1), 100.0 * ones(numel(even_rows), 1), ...
        even_rows, 0.46, [0.97, 0.98, 0.995]);

    mA_nd = Spec.Tier_A_Mask(nd_idx);
    mB_nd = Spec.Tier_B_Mask(nd_idx);
    mC_nd = Spec.Tier_C_Mask(nd_idx);
    draw_hbar_patches(axC, 1.5 * ones(sum(mA_nd), 1), 13.8 * ones(sum(mA_nd), 1), y_nd(mA_nd), 0.34, c_tierA);
    draw_hbar_patches(axC, 1.5 * ones(sum(mB_nd), 1), 13.8 * ones(sum(mB_nd), 1), y_nd(mB_nd), 0.34, c_tierB);
    draw_hbar_patches(axC, 1.5 * ones(sum(mC_nd), 1), 13.8 * ones(sum(mC_nd), 1), y_nd(mC_nd), 0.34, c_tierC);

    pill_txt  = cell(n_nd, 1);
    name_txt  = cell(n_nd, 1);
    plane_txt = Spec.Primary_Plane(nd_idx);
    val_txt   = cell(n_nd, 1);

    for k = 1:n_nd
        ii = nd_idx(k);
        if Spec.Tier_A_Mask(ii)
            pill_txt{k} = 'Tier A';
        elseif Spec.Tier_B_Mask(ii)
            pill_txt{k} = 'Tier B';
        else
            pill_txt{k} = 'Tier C';
        end
        nm = Spec.Name{ii};
        if numel(nm) > 36
            nm = [nm(1:34), '..'];
        end
        name_txt{k} = sprintf('%s  %s', Spec.ID{ii}, nm);
        val_txt{k}  = format_nodata_readout(W_Tbl, Spec, ii);
    end

    if any(~mC_nd)
        text(7.65 * ones(sum(~mC_nd), 1), y_nd(~mC_nd), pill_txt(~mC_nd), 'Parent', axC, ...
            'FontName', font_sans, 'FontSize', 7.4, 'FontWeight', 'bold', 'Color', [1, 1, 1], ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
        text(72.5 * ones(sum(~mC_nd), 1), y_nd(~mC_nd), val_txt(~mC_nd), 'Parent', axC, ...
            'FontName', font_sans, 'FontSize', 7.7, 'FontWeight', 'bold', 'Color', c_tierA, ...
            'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end
    if any(mC_nd)
        text(7.65 * ones(sum(mC_nd), 1), y_nd(mC_nd), pill_txt(mC_nd), 'Parent', axC, ...
            'FontName', font_sans, 'FontSize', 7.4, 'FontWeight', 'bold', 'Color', c_ink, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
        text(72.5 * ones(sum(mC_nd), 1), y_nd(mC_nd), val_txt(mC_nd), 'Parent', axC, ...
            'FontName', font_sans, 'FontSize', 7.4, 'FontAngle', 'italic', 'Color', c_muted, ...
            'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end
    if n_nd > 0
        text(15.5 * ones(n_nd, 1), y_nd, name_txt, 'Parent', axC, ...
            'FontName', font_sans, 'FontSize', 7.7, 'Color', c_ink, ...
            'VerticalAlignment', 'middle', 'Interpreter', 'none');
        text(56.5 * ones(n_nd, 1), y_nd, plane_txt, 'Parent', axC, ...
            'FontName', font_sans, 'FontSize', 7.6, 'Color', c_muted, ...
            'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end

    % =========================================================================
    % PANEL D (NE): REGIONAL GOAL-NORMALIZED RADAR JOURNEY (SS0 -> SS1 -> SS2)
    % =========================================================================
    % Outer framed card matching Panel A vertical geometry, with 1:1 radar interior
    axD_box = axes('Parent', fig, 'Position', [0.498, 0.515, 0.477, 0.372], ...
        'FontName', font_sans, 'FontSize', 8.5, ...
        'Box', 'on', 'XTick', [], 'YTick', [], 'XColor', c_ink, 'YColor', c_ink, 'Color', [1, 1, 1]);
    xlabel(axD_box, '(: o) SS0 Regional Interior   -->   (-- <>) SS1 Foundation (Yr 15-20)   -->   (- *) SS2 2050 Harvest', ...
        'FontName', font_sans, 'FontSize', 8.8, 'Color', c_ink, 'Interpreter', 'none');
    title(axD_box, 'Panel D (NE): Regional Convergence Journey Across 5 Regions (SS0 -> SS1 -> SS2)', ...
        'FontName', font_sans, 'FontSize', 10.5, 'FontWeight', 'bold', 'Color', c_ink, 'Interpreter', 'none');

    axD = axes('Parent', fig, 'Position', [0.500, 0.518, 0.473, 0.366], ...
        'Visible', 'off', 'DataAspectRatio', [1, 1, 1]);
    hold(axD, 'on');
    xlim(axD, [-2.28, 2.28]);
    ylim(axD, [-1.26, 1.24]);

    % 8 Flagship spokes: Right hemisphere (1..4) = Provincial Trunk & Capability,
    %                    Left hemisphere (5..8)  = Metro Housing & Time Squeeze
    sp_ids = {'WATR_01'; 'CITY_07'; 'ECON_03'; 'WORK_05'; ...
              'WORK_08'; 'CITY_06'; 'ECON_01'; 'CITY_04'};
    sp_short = { ...
        'Drinking-water quality'; ...
        '*Infra resilience'; ...
        'Child hardship-free'; ...
        'Youth non-NEET'; ...
        'Work/life balance'; ...
        'Uncrowded housing'; ...
        'Child AHC non-poverty'; ...
        'Housing affordability'};

    [~, idx8] = ismember(sp_ids, Spec.ID);
    K_sp      = numel(idx8);
    hib_sp    = Spec.Higher_Is_Better(idx8);
    lc_sp     = Spec.Link_Code(idx8);
    mult_sp   = 100.0 * double(lc_sp == 2) + 1.0 * double(lc_sp ~= 2);

    Y0_5   = S_Res.Y_SS0_8(idx8, 1:5) .* mult_sp;
    Y1_5   = S_SS1.Y_8(idx8, 1:5)     .* mult_sp;
    Y2_5   = S_Res.Y_8(idx8, 1:5)     .* mult_sp;
    y0_nat = S_Res.Y_SS0_8(idx8, 8)   .* mult_sp;
    y1_nat = S_SS1.Y_8(idx8, 8)       .* mult_sp;
    y2_nat = S_Res.Y_8(idx8, 8)       .* mult_sp;

    y_hard  = zeros(K_sp, 1);
    y_ideal = zeros(K_sp, 1);
    y_hard( hib_sp & (lc_sp == 2)) = 0.0;    y_ideal( hib_sp & (lc_sp == 2)) = 100.0;
    y_hard(~hib_sp & (lc_sp == 2)) = 100.0;  y_ideal(~hib_sp & (lc_sp == 2)) = 0.0;
    y_hard( hib_sp & (lc_sp == 3)) = 0.0;    y_ideal( hib_sp & (lc_sp == 3)) = 10.0;
    y_hard(~hib_sp & (lc_sp == 3)) = 10.0;   y_ideal(~hib_sp & (lc_sp == 3)) = 0.0;

    r_ss0  = 0.45;
    r_ss2  = 0.85;
    slope0 = r_ss2 - r_ss0;

    R0_5   = map_goal_radius(Y0_5,   y0_nat, y2_nat, y_hard, y_ideal, r_ss0, r_ss2, slope0);
    R1_5   = map_goal_radius(Y1_5,   y0_nat, y2_nat, y_hard, y_ideal, r_ss0, r_ss2, slope0);
    R2_5   = map_goal_radius(Y2_5,   y0_nat, y2_nat, y_hard, y_ideal, r_ss0, r_ss2, slope0);
    r1_nat = map_goal_radius(y1_nat, y0_nat, y2_nat, y_hard, y_ideal, r_ss0, r_ss2, slope0);
    r_ss1_mean = mean(r1_nat);

    th_ring = linspace(0.0, 2.0 * pi, 241)';
    % Two-tone annular journey band: SS0->SS1 (warm mist) and SS1->SS2 (soft emerald)
    patch([r_ss1_mean * cos(th_ring); flipud(r_ss0 * cos(th_ring))], ...
          [r_ss1_mean * sin(th_ring); flipud(r_ss0 * sin(th_ring))], ...
          [0.95, 0.97, 0.99], 'Parent', axD, 'EdgeColor', 'none');
    patch([r_ss2 * cos(th_ring); flipud(r_ss1_mean * cos(th_ring))], ...
          [r_ss2 * sin(th_ring); flipud(r_ss1_mean * sin(th_ring))], ...
          [0.92, 0.97, 0.94], 'Parent', axD, 'EdgeColor', 'none');

    % Concentric reference rings
    plot(axD, 0.22 * cos(th_ring), 0.22 * sin(th_ring), ':', 'Color', [0.82, 0.85, 0.89], 'LineWidth', 0.7);
    plot(axD, r_ss0 * cos(th_ring), r_ss0 * sin(th_ring), '-', 'Color', [0.30, 0.35, 0.43], 'LineWidth', 1.4);
    plot(axD, r_ss1_mean * cos(th_ring), r_ss1_mean * sin(th_ring), '-.', 'Color', [0.22, 0.50, 0.62], 'LineWidth', 1.2);
    plot(axD, r_ss2 * cos(th_ring), r_ss2 * sin(th_ring), '-', 'Color', [0.09, 0.48, 0.35], 'LineWidth', 1.6);
    plot(axD, 1.00 * cos(th_ring), 1.00 * sin(th_ring), '--', 'Color', [0.60, 0.65, 0.72], 'LineWidth', 0.9);
    plot(axD, 0.0, 0.0, '+', 'Color', c_muted, 'MarkerSize', 6, 'LineWidth', 1.0);

    angles = (pi / 180.0) * [67.5; 22.5; -22.5; -67.5; -112.5; -157.5; 157.5; 112.5];
    plot(axD, [zeros(1, K_sp); cos(angles')], [zeros(1, K_sp); sin(angles')], '-', ...
        'Color', [0.82, 0.85, 0.89], 'LineWidth', 0.8);
    plot(axD, [0, 0], [-1.05, 1.05], ':', 'Color', [0.64, 0.69, 0.75], 'LineWidth', 0.9);

    text(1.12, 1.15, 'PROVINCIAL TRUNK & CAPABILITY', 'Parent', axD, 'FontName', font_sans, ...
        'FontSize', 7.8, 'FontWeight', 'bold', 'Color', [0.74, 0.28, 0.12], ...
        'HorizontalAlignment', 'center', 'Interpreter', 'none');
    text(-1.12, 1.15, 'METRO HOUSING & TIME SQUEEZE', 'Parent', axD, 'FontName', font_sans, ...
        'FontSize', 7.8, 'FontWeight', 'bold', 'Color', [0.36, 0.20, 0.62], ...
        'HorizontalAlignment', 'center', 'Interpreter', 'none');

    reg_names = reshape(Spec.Spatial.Regions_5, 1, 5);
    reg_cols = [ ...
        0.82, 0.30, 0.12; ... % Rural_North (Terracotta)
        0.15, 0.56, 0.34; ... % Rural_South (Forest Green)
        0.84, 0.58, 0.10; ... % Small (Warm Ochre)
        0.20, 0.52, 0.76; ... % Large (Steel Cerulean)
        0.40, 0.22, 0.68];    % Auckland (Royal Indigo)
    reg_tints = 0.50 * reg_cols + 0.50 * ones(5, 3);
    reg_lw    = [1.9, 1.3, 1.2, 1.2, 1.9];

    ang_c = [angles; angles(1)];
    draw_order = [3, 4, 2, 1, 5];

    % Stage 1: SS0 dotted interior polygons + open circles
    for r = draw_order
        r0_c = [R0_5(:, r); R0_5(1, r)];
        plot(axD, r0_c .* cos(ang_c), r0_c .* sin(ang_c), ':', ...
            'Color', reg_cols(r, :), 'LineWidth', 0.85 * reg_lw(r));
        plot(axD, R0_5(:, r) .* cos(angles), R0_5(:, r) .* sin(angles), 'o', ...
            'Color', reg_cols(r, :), 'MarkerFaceColor', [1, 1, 1], 'MarkerSize', 3.9, 'LineWidth', 0.9);
    end

    % Stage 2: SS1 dashed intermediate polygons + pastel-tinted diamonds
    for r = draw_order
        r1_c = [R1_5(:, r); R1_5(1, r)];
        plot(axD, r1_c .* cos(ang_c), r1_c .* sin(ang_c), '--', ...
            'Color', reg_cols(r, :), 'LineWidth', 0.95 * reg_lw(r));
        plot(axD, R1_5(:, r) .* cos(angles), R1_5(:, r) .* sin(angles), 'd', ...
            'Color', reg_cols(r, :), 'MarkerFaceColor', reg_tints(r, :), 'MarkerSize', 4.4, 'LineWidth', 0.8);
    end

    % Stage 3: SS2 solid harvest polygons + filled circles
    for r = draw_order
        r2_c = [R2_5(:, r); R2_5(1, r)];
        plot(axD, r2_c .* cos(ang_c), r2_c .* sin(ang_c), '-', ...
            'Color', reg_cols(r, :), 'LineWidth', reg_lw(r));
        plot(axD, R2_5(:, r) .* cos(angles), R2_5(:, r) .* sin(angles), 'o', ...
            'Color', [1, 1, 1], 'MarkerFaceColor', reg_cols(r, :), 'MarkerSize', 5.0, 'LineWidth', 0.6);
    end

    % Spoke labels with three-step National SS0 -> SS1 -> SS2 milestones
    for k = 1:K_sp
        ak = angles(k);
        lx = 1.07 * cos(ak);
        ly = 1.07 * sin(ak);
        if cos(ak) > 0.0
            ha = 'left';
        else
            ha = 'right';
        end
        if lc_sp(k) == 2
            sub = sprintf('Nat: %.0f -> %.0f -> %.0f%%', y0_nat(k), y1_nat(k), y2_nat(k));
        else
            sub = sprintf('Nat: %.1f -> %.1f -> %.1f /10', y0_nat(k), y1_nat(k), y2_nat(k));
        end
        text(lx, ly + 0.042, sp_short{k}, 'Parent', axD, 'FontName', font_sans, ...
            'FontSize', 8.0, 'FontWeight', 'bold', 'Color', c_ink, ...
            'HorizontalAlignment', ha, 'VerticalAlignment', 'middle', 'Interpreter', 'none');
        text(lx, ly - 0.040, sub, 'Parent', axD, 'FontName', font_sans, ...
            'FontSize', 7.2, 'Color', c_muted, ...
            'HorizontalAlignment', ha, 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end

    % Concentric ring labels along vertical 90-deg / -90-deg corridor
    text(0.0, 0.06, '0: Limit', 'Parent', axD, 'FontName', font_sans, ...
        'FontSize', 6.8, 'Color', c_muted, 'HorizontalAlignment', 'center', 'Interpreter', 'none');
    if strcmp(Spec.Resolved_Profile_ID, 'NZ_Dunedin1972')
        ss0_ring_lbl = 'Dunedin1972 SS0';
    else
        ss0_ring_lbl = sprintf('%s SS0', regexprep(Spec.Resolved_Profile_ID, '^[A-Za-z]+_', ''));
    end
    text(0.0, r_ss0 - 0.055, ss0_ring_lbl, 'Parent', axD, 'FontName', font_sans, ...
        'FontSize', 7.0, 'FontWeight', 'bold', 'Color', [0.28, 0.33, 0.41], ...
        'HorizontalAlignment', 'center', 'Interpreter', 'none');
    text(0.0, r_ss1_mean - 0.052, 'Nat SS1', 'Parent', axD, 'FontName', font_sans, ...
        'FontSize', 7.0, 'FontWeight', 'bold', 'Color', [0.18, 0.46, 0.58], ...
        'HorizontalAlignment', 'center', 'Interpreter', 'none');
    text(0.0, r_ss2 + 0.058, 'Nat SS2 Goal', 'Parent', axD, 'FontName', font_sans, ...
        'FontSize', 7.2, 'FontWeight', 'bold', 'Color', [0.08, 0.44, 0.32], ...
        'HorizontalAlignment', 'center', 'Interpreter', 'none');
    text(0.0, -1.055, 'Outer dashed rim = Ideal ceiling (100% good / 0% harm)', 'Parent', axD, ...
        'FontName', font_sans, 'FontSize', 7.0, 'FontAngle', 'italic', 'Color', c_muted, ...
        'HorizontalAlignment', 'center', 'Interpreter', 'none');

    % Bottom 5-region color legend inside radar coordinate frame
    lx_vec = [-2.18, -1.26, -0.34, 0.44, 1.24];
    for r = 1:5
        xs = lx_vec(r);
        plot(axD, [xs, xs + 0.17], [-1.18, -1.18], '-', 'Color', reg_cols(r, :), 'LineWidth', 2.0);
        plot(axD, xs + 0.085, -1.18, 'o', 'Color', [1, 1, 1], 'MarkerFaceColor', reg_cols(r, :), 'MarkerSize', 4.8);
        text(xs + 0.21, -1.18, reg_names{r}, 'Parent', axD, 'FontName', font_sans, ...
            'FontSize', 7.7, 'FontWeight', 'bold', 'Color', c_ink, 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end

    % Export A3_landscape PNG
    png_path = fullfile(OutputDir, sprintf('Fig_%s_Wellbeing_Tomography_Summary_%s.png', Spec.Country_Code, AnchorTag));
    print(fig, png_path, '-dpng', sprintf('-r%d', round(dpi_val)));

    if close_fig
        close(fig);
        fig_out = [];
    else
        fig_out = fig;
    end

    Out = struct();
    Out.Profile_ID = char(Params.Profile_ID);
    Out.AnchorTag  = AnchorTag;
    Out.Regime_Tag = RegimeTag;
    Out.PNG_Path   = png_path;
    Out.Figure     = fig_out;
    Out.W_Res      = W_Res;
    Out.S_SS1      = S_SS1;
    Out.S_Res      = S_Res;
end

function R = map_goal_radius(Y, y0, y2, y_hard, y_ideal, r0, r2, sl)
    U     = (Y - y0) ./ (y2 - y0);
    u_min = (y_hard - y0) ./ (y2 - y0);
    u_max = (y_ideal - y0) ./ (y2 - y0);
    R     = zeros(size(U));

    m_mid    = (U >= 0.0) & (U <= 1.0);
    R(m_mid) = r0 + sl * U(m_mid);

    m_low = U < 0.0;
    if any(m_low(:))
        U_min_mat = repmat(u_min, 1, size(Y, 2));
        Alpha_mat = (sl * (-U_min_mat)) / r0;
        s_val     = min(1.0, (-U(m_low)) ./ (-U_min_mat(m_low)));
        a_val     = Alpha_mat(m_low);
        f_val     = (a_val .* s_val) ./ (1.0 + (a_val - 1.0) .* s_val);
        R(m_low)  = r0 * (1.0 - f_val);
    end

    m_hi = U > 1.0;
    if any(m_hi(:))
        U_max_mat = repmat(u_max, 1, size(Y, 2));
        Beta_mat  = (sl * (U_max_mat - 1.0)) / (1.0 - r2);
        t_val     = min(1.0, (U(m_hi) - 1.0) ./ (U_max_mat(m_hi) - 1.0));
        b_val     = Beta_mat(m_hi);
        g_val     = (b_val .* t_val) ./ (1.0 + (b_val - 1.0) .* t_val);
        R(m_hi)   = r2 + (1.0 - r2) * g_val;
    end
end

function draw_hbar_patches(ax, x_left, x_right, y_center, half_h, rgb)
    mask = (x_right - x_left) > 1e-9;
    if ~any(mask)
        return;
    end
    xl = x_left(mask)';
    xr = x_right(mask)';
    yc = y_center(mask)';
    X_v = [xl; xr; xr; xl];
    Y_v = [yc - half_h; yc - half_h; yc + half_h; yc + half_h];
    patch(X_v, Y_v, rgb, 'Parent', ax, 'EdgeColor', [1, 1, 1], 'LineWidth', 0.4);
end

function draw_inline_legend(ax, x_starts, y_c, box_w, half_h, rgbs, labels, font_sans, fsize, c_ink)
    K   = numel(labels);
    y_v = [y_c - half_h; y_c - half_h; y_c + half_h; y_c + half_h];
    for k = 1:K
        xs = x_starts(k);
        patch([xs; xs + box_w; xs + box_w; xs], y_v, rgbs(k, :), ...
            'Parent', ax, 'EdgeColor', 'none');
        text(xs + box_w + 0.35 * box_w, y_c, labels{k}, 'Parent', ax, ...
            'FontName', font_sans, 'FontSize', fsize, 'FontWeight', 'bold', ...
            'Color', c_ink, 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end
end

function s = format_nodata_readout(W_Tbl, Spec, ii)
    if Spec.Tier_C_Mask(ii)
        anch = Spec.Source_Anchor{ii};
        tok  = regexp(anch, '\(([^)]+)\)', 'tokens', 'once');
        if ~isempty(tok)
            tag = strrep(tok{1}, 'requires ', '');
            if numel(tag) > 26
                tag = [tag(1:24), '..'];
            end
            s = sprintf('NaN [%s]', tag);
        else
            s = 'NaN [ker(H) satellite]';
        end
        return;
    end

    y0 = W_Tbl.SS0_Baseline(ii);
    y2 = W_Tbl.Target_Projected(ii);
    lc = Spec.Link_Code(ii);
    un = Spec.Unit{ii};
    if lc == 2
        s = sprintf('%.1f%% -> %.1f%%', 100.0 * y0, 100.0 * y2);
    elseif lc == 3
        s = sprintf('%.2f -> %.2f /10', y0, y2);
    elseif ~isempty(strfind(un, 'kFTE')) %#ok<STREMP>
        s = sprintf('%.1f -> %.1f kFTE', y0, y2);
    elseif ~isempty(strfind(un, 'hrs')) %#ok<STREMP>
        s = sprintf('%.1f -> %.1f hr/wk', y0, y2);
    else
        s = sprintf('%.2f -> %.2f', y0, y2);
    end
end

function out = shorten_domain_names(dom_cell)
    out = dom_cell;
    out = strrep(out, 'Economic standard of living', 'Economic living std.');
    out = strrep(out, 'Cities and settlements', 'Cities & settlements');
    out = strrep(out, 'Knowledge and skills', 'Knowledge & skills');
    out = strrep(out, 'Water and sanitation', 'Water & sanitation');
end
