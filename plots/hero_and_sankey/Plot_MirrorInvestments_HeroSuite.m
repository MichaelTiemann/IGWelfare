function Out = Plot_MirrorInvestments_HeroSuite(Params, Opts)
%% HERO-FOCUS A3 SUITE (INTRA-STACK MODULARITY) & PAIRED A1 POSTERS RENDERER
% File: plots/hero_and_sankey/Plot_MirrorInvestments_HeroSuite.m
% Renders from pure Build_Mirror_Hero_Views output (zero double-counting):
%   1) Six A3 Landscape Hero-Focus Mirror Charts — restoring full intra-stack component
%      bars & internal supermodular wedges at y = 0 (e.g., ECE + Tuakana + Wedge 1),
%      topped by Hatched Gold Co-Owned Cross-Stack Assists and Cool-Slate Allied Layers.
%   2) A1 Landscape 6-Panel Small-Multiples Poster ('Six Heroes, One Summit') — clean
%      primary Hero colors + Hatched Gold Assists + Cool-Slate Allied Summit.
%   3) Paired A1 Landscape Full-Modularity Master Poster ('Full Modularity Stack') —
%      the complete 18-layer + 7-outlay architecture at A1 poster scale to hang side-by-side.

if nargin < 1 || isempty(Params), Params = struct(); end
if nargin < 2 || isempty(Opts),   Opts   = struct(); end
if ~isfield(Params, 'Kahui_ECE_13x5') || ~isfield(Params, 'Profile_ID')
    Params = Configure_TimeGrid_Params(Params);
end

vis_m = 'off';
if isfield(Params, 'Plot_Visible') && ~isempty(Params.Plot_Visible)
    vis_m = Params.Plot_Visible;
elseif isfield(Opts, 'Plot_Visible') && ~isempty(Opts.Plot_Visible)
    vis_m = Opts.Plot_Visible;
end

do_a3      = true;
do_a1_six  = true;
do_a1_full = true;
if isfield(Opts, 'Render_A3_Suite')  && ~isempty(Opts.Render_A3_Suite),  do_a3      = logical(Opts.Render_A3_Suite);  end
if isfield(Opts, 'Render_A1_Poster') && ~isempty(Opts.Render_A1_Poster), do_a1_six  = logical(Opts.Render_A1_Poster); end
if isfield(Opts, 'Render_A1_Master') && ~isempty(Opts.Render_A1_Master), do_a1_full = logical(Opts.Render_A1_Master); end

H         = Build_Mirror_Hero_Views(Params);
L         = H.BaseLedger;
OutputDir = Resolve_IGW_OutputDir('', L.Profile_ID);
r_sel     = L.Target_Region;
if L.Col_Idx == 5
    Reg_File_Suffix = L.AnchorTag;
else
    Reg_File_Suffix = sprintf('%s_%s', r_sel, L.AnchorTag);
end

csv20C = fullfile(OutputDir, sprintf('Table20C_SixHeroes_OneSummit_Summary_%s.csv', Reg_File_Suffix));
writetable(H.SummaryTable, csv20C);
fprintf('  -> Exported Table 20C (Six Heroes, One Summit Summary) to: %s\n', csv20C);

[pos18_colors, neg7_colors] = local_canonical_stack_colors(L.Wed_Idx);
pal = local_hero_palettes();

hero_filter = 1:numel(H.Heroes);
if isfield(Opts, 'Hero_Focus') && ~isempty(Opts.Hero_Focus)
    if isnumeric(Opts.Hero_Focus)
        hero_filter = Opts.Hero_Focus(:)';
    elseif ~strcmpi(char(Opts.Hero_Focus), 'All')
        idx_match = find(arrayfun(@(vh) strcmpi(vh.Slug, char(Opts.Hero_Focus)), H.Heroes), 1);
        if ~isempty(idx_match), hero_filter = idx_match; end
    end
end

a3_files = cell(numel(hero_filter), 1);
if do_a3
    for k = 1:numel(hero_filter)
        h_idx = hero_filter(k);
        vh    = H.Heroes(h_idx);
        f_a3  = fullfile(OutputDir, sprintf('Fig_MirrorHero_%02d_%s_%s.png', h_idx, vh.Slug, Reg_File_Suffix));
        local_render_single_a3_hero(vh, L, pal(h_idx), pos18_colors, neg7_colors, f_a3, vis_m);
        a3_files{k} = f_a3;
        fprintf('  -> Saved A3 Intra-Stack Hero Mirror Chart (#%d %s) to: %s\n', h_idx, vh.Slug, f_a3);
    end
end

f_a1_six = '';
if do_a1_six
    f_a1_six = fullfile(OutputDir, sprintf('Fig_MirrorHero_A1_SixHeroes_OneSummit_%s.png', Reg_File_Suffix));
    local_render_a1_six_heroes_poster(H, pal, pos18_colors, neg7_colors, f_a1_six, vis_m);
    fprintf('  -> Saved A1 Six-Heroes-One-Summit Poster (%s) to: %s\n', r_sel, f_a1_six);
end

f_a1_full = '';
if do_a1_full
    f_a1_full = fullfile(OutputDir, sprintf('Fig_MirrorHero_A1_FullModularity_Stack_%s.png', Reg_File_Suffix));
    local_render_a1_full_modularity_poster(H, pos18_colors, neg7_colors, f_a1_full, vis_m);
    fprintf('  -> Saved Paired A1 Full-Modularity Master Stack Poster (%s) to: %s\n', r_sel, f_a1_full);
end

Out = struct();
Out.HeroViews                = H;
Out.Table20C_Summary         = H.SummaryTable;
Out.CSV_Summary              = csv20C;
Out.Fig_A3_HeroFiles         = a3_files;
Out.Fig_A1_Poster            = f_a1_six;
Out.Fig_A1_FullModularity    = f_a1_full;
end

%% =========================================================================
%  CANONICAL 18-POS & 7-NEG COLORS + 6 PRIMARY HERO PALETTES
%  =========================================================================
function [pos18_colors, neg7_colors] = local_canonical_stack_colors(Wed_Idx)
    c_pale_purple_pos = [0.88, 0.76, 0.94];
    c_pale_purple_neg = [0.84, 0.68, 0.90];
    layer_colors = [ ...
        0.20, 0.48, 0.68; ... % 1 ECE
        0.38, 0.65, 0.78; ... % 2 Tuakana
        0.96, 0.76, 0.12; ... % 3 Wedge 1
        0.28, 0.54, 0.40; ... % 4 LVT/Estate
        0.62, 0.24, 0.66; ... % 5 Youth Grant
        0.64, 0.80, 0.62; ... % 6a Geo Bridge
        0.94, 0.50, 0.12; ... % 7 Wedge 2
        0.84, 0.18, 0.24; ... % 8 Wedge 3
        0.42, 0.46, 0.70; ... % 9 Debt Sinking
        0.62, 0.62, 0.82; ... % 10 PAYE / Super-64
        0.05, 0.56, 0.32];    % 11 Wedge 4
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

function P = local_hero_palettes()
    % Unified Hatched Gold [0.96, 0.80, 0.24] for Co-Owned Cross-Stack Assists across ALL 6 Heroes!
    c_gold = [0.96, 0.80, 0.24];
    P = repmat(struct(), 6, 1);

    % 1. Children & Youth (Deep Cerulean)
    P(1).Core    = [0.14, 0.48, 0.76]; P(1).Cap    = [0.52, 0.78, 0.94];
    P(1).Syn     = c_gold;             P(1).Neg    = [0.80, 0.16, 0.20];
    P(1).Dark    = [0.06, 0.24, 0.44]; P(1).RowBG  = [0.90, 0.95, 1.00];
    P(1).SynLbl  = 'Co-Owned Cross-Stack Assists (L08 z_h Jobs + L11 2nd-Gen TFR + L03E Youth Arts)';
    P(1).IntraNote = 'Intra-Stack Modularity: ECE + Tuakana unlocks ★ Wedge 1 (+1.69% CE Halt to Skill Fade-Out)';

    % 2. Wellbeing & Housing (Jade Emerald)
    P(2).Core    = [0.16, 0.60, 0.44]; P(2).Cap    = [0.56, 0.84, 0.72];
    P(2).Syn     = c_gold;             P(2).Neg    = [0.58, 0.20, 0.64];
    P(2).Dark    = [0.06, 0.34, 0.24]; P(2).RowBG  = [0.90, 0.98, 0.94];
    P(2).SynLbl  = 'Co-Owned Cross-Stack Assists (L06a Regional Bridge + L08 Retained Whanau + L07E Civic Spaces)';
    P(2).IntraNote = 'Intra-Stack Modularity: LVT Housing Cooling x Age-20 Deposit unlocks ★ Wedge 2 LVR Clearance (+1.14% CE)';

    % 3. Electrification & Grid (Electric Cyan)
    P(3).Core    = [0.02, 0.62, 0.88]; P(3).Cap    = [0.64, 0.90, 0.99];
    P(3).Syn     = c_gold;             P(3).Neg    = [0.00, 0.50, 0.78];
    P(3).Dark    = [0.00, 0.28, 0.48]; P(3).RowBG  = [0.88, 0.97, 1.00];
    P(3).SynLbl  = 'Co-Owned Cross-Stack Assists (L08 e_N=0.88 z_h Competitiveness + L09 BoP Spread Relief)';
    P(3).IntraNote = 'Intra-Stack Modularity: Solid 6b Grid/BoP Firming unlocks Hatched Household & Firm Fuel-Bill Dividend';

    % 4. Productive Builders (Vermilion Terracotta)
    P(4).Core    = [0.84, 0.26, 0.20]; P(4).Cap    = [0.94, 0.62, 0.54];
    P(4).Syn     = c_gold;             P(4).Neg    = [0.22, 0.44, 0.62];
    P(4).Dark    = [0.46, 0.10, 0.08]; P(4).RowBG  = [1.00, 0.93, 0.91];
    P(4).SynLbl  = 'Co-Owned Cross-Stack Enablers (L04 20%->12% Corp/LVT Rotation + L06b Exergy + L08E Creative z_h)';
    P(4).IntraNote = 'Intra-Stack Modularity: ★ Wedge 3 Cross-Stack Enterprise (+319.7 kFTE Domestic z_h Jobs, Halts Brain Drain)';

    % 5. Arts & Civic Mycelium (Meadow Green)
    P(5).Core    = [0.14, 0.66, 0.36]; P(5).Cap    = [0.58, 0.88, 0.68];
    P(5).Syn     = c_gold;             P(5).Neg    = [0.00, 0.62, 0.32];
    P(5).Dark    = [0.04, 0.34, 0.16]; P(5).RowBG  = [0.91, 0.99, 0.93];
    P(5).SynLbl  = 'Co-Owned Human Belonging (L02 Tuakana Mentoring + L03 Wedge 1 + L11 Intergenerational Cohesion)';
    P(5).IntraNote = 'Intra-Stack Modularity: 4 Hatched Civic Wedge Caps (Psychosocial + Joiner Space + Creative z_h + Bridging Trust)';

    % 6. Fiscal, Council & Wage-Earner Harvest (Royal Indigo — Syn FIXED to Hatched Gold!)
    P(6).Core    = [0.28, 0.36, 0.74]; P(6).Cap    = [0.64, 0.70, 0.92];
    P(6).Syn     = c_gold;             P(6).Neg    = [0.38, 0.46, 0.50];
    P(6).Dark    = [0.14, 0.18, 0.44]; P(6).RowBG  = [0.92, 0.93, 1.00];
    P(6).SynLbl  = 'Co-Owned Pocketbook Assist (6b + L12E Clean-Exergy Household Fuel-Bill Savings)';
    P(6).IntraNote = 'Intra-Stack Modularity: Debt-Sinking (L09) + PAYE Cut/Super-64 (L10) unlocks ★ Wedge 4 TFR & Solvency (+1.14% CE)';
end

%% =========================================================================
%  1. RENDER SINGLE A3 HERO SHEET (WITH FULL INTRA-STACK SUB-BARS & WEDGES)
%  =========================================================================
function local_render_single_a3_hero(vh, L, ph, pos18_colors, neg7_colors, f_out, vis_m)
    Yr_Mir     = L.Yr_Mir;
    NZD_Per_CE = L.Curr_Per_CE;
    c_iso      = L.Currency_ISO;
    r_sel      = L.Target_Region;
    brand_lbl  = L.Reform_Brand_Label;
    fisc_lbl   = L.Fiscal_Baseline_Label;
    act_lbl    = L.Actuarial_Framework_Label;
    t_join     = L.t_join;

    fig = IGW_UI_Style('figure_iso', 'A3_landscape', ...
        'Name', sprintf('Fig_MirrorHero_%02d_%s', vh.Index, vh.Slug), 'Visible', vis_m);
    axM = axes('Parent', fig, 'Position', [0.055, 0.268, 0.885, 0.682]);
    hold(axM, 'on');

    hc_ce_hi = -6.30; hc_ce_lo = -8.20; hc_ce_mid = 0.5*(hc_ce_hi + hc_ce_lo);
    h_crisis = fill(axM, [-2.5, 62.5, 62.5, -2.5], [hc_ce_lo, hc_ce_lo, hc_ce_hi, hc_ce_hi], [0.96 0.89 0.86], ...
        'FaceAlpha', 0.45, 'EdgeColor', [0.68 0.28 0.22], 'LineStyle', '--', 'LineWidth', 0.9, ...
        'DisplayName', sprintf('Decadal Crisis Haircut Scale (-6.3..-8.2%% CE [%.0f-%.0fB %s/yr])', ...
        abs(hc_ce_hi)*NZD_Per_CE, abs(hc_ce_lo)*NZD_Per_CE, c_iso));

    m_split = Yr_Mir <  t_join;
    m_join  = Yr_Mir >= t_join;
    dx_half = 0.42; bw_half = 0.38; bw_join = 0.72;
    idx_j   = find(m_join);
    idx_sp  = find(m_split);

    n_intra  = numel(vh.IntraCols);
    n_pos_a3 = n_intra + 3; % [intra_1..intra_K, Gold_Assists, Slate_AlliedCore, Slate_AlliedCaps]
    n_hneg   = numel(vh.HeroNegCols);
    n_neg_a3 = n_hneg + 1;  % [hero_neg_1..M, Slate_AlliedNeg]

    c_allied_core = [0.78, 0.82, 0.87];
    c_allied_caps = [0.88, 0.91, 0.94];
    c_allied_neg  = [0.76, 0.79, 0.83];

    pos_a3_cols = [pos18_colors(vh.IntraCols, :); ph.Syn; c_allied_core; c_allied_caps];
    neg_a3_cols = [neg7_colors(vh.HeroNegCols, :); c_allied_neg];

    % Left Half-Bars (Single-Phase Yrs 0..14)
    b_p1s = bar(axM, Yr_Mir(m_split) - dx_half, vh.Pos_A3_Mir(m_split, :), 'stacked', 'BarWidth', bw_half, ...
        'EdgeColor', [0.30 0.30 0.34], 'LineWidth', 0.40, 'HandleVisibility', 'off');
    for k = 1:n_pos_a3, set(b_p1s(k), 'FaceColor', pos_a3_cols(k, :)); end
    b_n1s = bar(axM, Yr_Mir(m_split) - dx_half, vh.Neg_A3_Mir(m_split, :), 'stacked', 'BarWidth', bw_half, ...
        'EdgeColor', [0.30 0.30 0.34], 'LineWidth', 0.40, 'HandleVisibility', 'off');
    for k = 1:n_neg_a3, set(b_n1s(k), 'FaceColor', neg_a3_cols(k, :)); end

    % Right Half-Bars (Te Kahui Waka Yrs 0..14)
    b_psp = bar(axM, Yr_Mir(m_split) + dx_half, vh.Pos_A3_Kh(m_split, :), 'stacked', 'BarWidth', bw_half, ...
        'EdgeColor', [0.14 0.14 0.16], 'LineWidth', 0.50, 'HandleVisibility', 'off');
    for k = 1:n_pos_a3, set(b_psp(k), 'FaceColor', pos_a3_cols(k, :)); end
    b_nsp = bar(axM, Yr_Mir(m_split) + dx_half, vh.Neg_A3_Kh(m_split, :), 'stacked', 'BarWidth', bw_half, ...
        'EdgeColor', [0.14 0.14 0.16], 'LineWidth', 0.50, 'HandleVisibility', 'off');
    for k = 1:n_neg_a3, set(b_nsp(k), 'FaceColor', neg_a3_cols(k, :)); end

    % Unified Bars (Yrs 16..60)
    b_pj = bar(axM, Yr_Mir(m_join), vh.Pos_A3_Kh(m_join, :), 'stacked', 'BarWidth', bw_join, ...
        'EdgeColor', [0.14 0.14 0.16], 'LineWidth', 0.55);
    for k = 1:n_pos_a3, set(b_pj(k), 'FaceColor', pos_a3_cols(k, :)); end
    for k = 1:n_intra,  set(b_pj(k), 'EdgeColor', ph.Dark, 'LineWidth', 0.70); end

    b_nj = bar(axM, Yr_Mir(m_join), vh.Neg_A3_Kh(m_join, :), 'stacked', 'BarWidth', bw_join, ...
        'EdgeColor', [0.14 0.14 0.16], 'LineWidth', 0.50);
    for k = 1:n_neg_a3, set(b_nj(k), 'FaceColor', neg_a3_cols(k, :)); end
    for k = 1:n_hneg,   set(b_nj(k), 'EdgeColor', ph.Dark, 'LineWidth', 0.65); end

    % Hatch any intra-stack Hatched Caps (slope -0.68), Gold Co-Owned Assists (slope +0.62), & Allied Caps (slope -0.55):
    cum_kh  = [zeros(numel(Yr_Mir), 1), cumsum(vh.Pos_A3_Kh, 2)];
    cum_1s  = [zeros(numel(Yr_Mir), 1), cumsum(vh.Pos_A3_Mir, 2)];
    for k = 1:n_intra
        if vh.IntraIsHatched(k)
            local_hatch_vec(axM, Yr_Mir(idx_j)', bw_join*2.0, cum_kh(idx_j, k)', vh.Pos_A3_Kh(idx_j, k)', 0.72, -0.68, ph.Dark);
            local_hatch_vec(axM, (Yr_Mir(idx_sp)+dx_half)', bw_half*2.0, cum_kh(idx_sp, k)', vh.Pos_A3_Kh(idx_sp, k)', 0.55, -0.68, ph.Dark);
            local_hatch_vec(axM, (Yr_Mir(idx_sp)-dx_half)', bw_half*2.0, cum_1s(idx_sp, k)', vh.Pos_A3_Mir(idx_sp, k)', 0.55, -0.68, ph.Dark);
        end
    end
    idx_syn = n_intra + 1;
    local_hatch_vec(axM, Yr_Mir(idx_j)', bw_join*2.0, cum_kh(idx_j, idx_syn)', vh.Pos_A3_Kh(idx_j, idx_syn)', 0.82, 0.62, [0.44 0.30 0.00]);
    local_hatch_vec(axM, (Yr_Mir(idx_sp)+dx_half)', bw_half*2.0, cum_kh(idx_sp, idx_syn)', vh.Pos_A3_Kh(idx_sp, idx_syn)', 0.60, 0.62, [0.44 0.30 0.00]);
    local_hatch_vec(axM, (Yr_Mir(idx_sp)-dx_half)', bw_half*2.0, cum_1s(idx_sp, idx_syn)', vh.Pos_A3_Mir(idx_sp, idx_syn)', 0.60, 0.62, [0.44 0.30 0.00]);

    idx_aca = n_intra + 3;
    local_hatch_vec(axM, Yr_Mir(idx_j)', bw_join*2.0, cum_kh(idx_j, idx_aca)', vh.Pos_A3_Kh(idx_j, idx_aca)', 1.15, -0.55, [0.52 0.56 0.62]);

    % Trajectories & Solo-Net-of-LTFM Trap Curve:
    x_kh_env = Yr_Mir + dx_half * m_split;
    h_hero_dir = plot(axM, x_kh_env, vh.Hero_Direct_Kh_CE, '-o', 'Color', ph.Dark, 'MarkerFaceColor', ph.Core, ...
        'LineWidth', 2.4, 'MarkerSize', 4.2, ...
        'DisplayName', sprintf('HERO INTRA-STACK SUM (@ y=0): %+.2f%% CE (%+.1fB %s/yr SS2)', ...
        vh.Direct_Yr60_CE, vh.Direct_Yr60_CE*NZD_Per_CE, c_iso));
    h_hero_syn = plot(axM, x_kh_env, vh.Hero_WithSyn_Kh_CE, '-s', 'Color', [0.68 0.44 0.00], 'MarkerFaceColor', ph.Syn, ...
        'LineWidth', 2.3, 'MarkerSize', 4.4, ...
        'DisplayName', sprintf('HERO + CO-OWNED ASSISTS: %+.2f%% CE (%+.1fB %s/yr w/ Team Synergies)', ...
        vh.Hero_WithSyn_Kh_CE(end), vh.Hero_WithSyn_Kh_CE(end)*NZD_Per_CE, c_iso));
    h_summit = plot(axM, x_kh_env, vh.Team_Summit_Kh_CE, '-p', 'Color', [0.08 0.20 0.36], 'MarkerFaceColor', [0.18 0.68 0.92], ...
        'LineWidth', 2.6, 'MarkerSize', 5.2, ...
        'DisplayName', sprintf('FULL COMPACT SUMMIT (All 6 Heroes): %+.2f%% CE (%+.1fB %s/yr)', ...
        vh.Team_Summit_Kh_CE(end), vh.Team_Summit_Kh_CE(end)*NZD_Per_CE, c_iso));
    h_solo = plot(axM, x_kh_env, vh.Solo_Net_LTFM_CE, '-.v', 'Color', [0.64 0.06 0.16], 'MarkerFaceColor', [0.92 0.26 0.32], ...
        'LineWidth', 2.4, 'MarkerSize', 4.2, ...
        'DisplayName', sprintf('HERO ISOLATED SOLO NET OF %s (No Wedges/Allies): %+.2f%% (2040) -> %+.2f%% CE (Yr 60)', ...
        fisc_lbl, vh.Solo_Yr14_CE, vh.Solo_Yr60_CE));

    act_kh   = L.Actuarial_CBAx_Arts_Kahui_CE;
    cbax_yr5 = interp1(Yr_Mir, act_kh, 5.0, 'linear');
    h_cbax = plot(axM, x_kh_env, act_kh, ':d', 'Color', [0.00 0.60 0.66], 'MarkerFaceColor', [0.15 0.88 0.92], ...
        'LineWidth', 2.0, 'MarkerSize', 4.0, ...
        'DisplayName', sprintf('%s %s Valuation (%+.2f%% CE [%+.1fB/yr] @ Yr 5)', brand_lbl, act_lbl, cbax_yr5, cbax_yr5*NZD_Per_CE));

    m_pos_f   = L.Yr_Fine >= 0;
    def_60_ce = interp1(L.Yr_Fine(m_pos_f), L.LTFM_Ann_Deficit_CE(m_pos_f), 60.0, 'linear');
    h_ltfm = plot(axM, L.Yr_Fine(m_pos_f), L.LTFM_Ann_Deficit_CE(m_pos_f), '-', 'Color', [0.76 0.04 0.12], 'LineWidth', 3.0, ...
        'DisplayName', sprintf('Status Quo %s Debt Sinking (%.2f%% CE [%.1fB/yr] @ Yr 60)', fisc_lbl, def_60_ce, def_60_ce*NZD_Per_CE));

    % Assemble Left Legend Handles: every Intra-Stack sub-bar individually labeled + Gold Assists + Allied Slate!
    pos_bar_h = gobjects(1, n_intra + 2);
    for k = 1:n_intra
        val60 = vh.Pos_A3_Kh(end, k);
        rep_h = b_pj(k);
        if abs(val60) < 1e-3 && max(vh.Pos_A3_Kh(m_split, k)) > 1e-3
            rep_h = b_psp(k);
            set(rep_h, 'HandleVisibility', 'on');
            pk_val = max(vh.Pos_A3_Kh(m_split, k));
            set(rep_h, 'DisplayName', sprintf('[Hero Bridge] %s (%+.2f%% Peak -> Folds In)', vh.IntraLabels{k}, pk_val));
        else
            set(rep_h, 'DisplayName', sprintf('[Hero Intra-Stack] %s (%+.2f%% CE)', vh.IntraLabels{k}, val60));
        end
        pos_bar_h(k) = rep_h;
    end
    set(b_pj(idx_syn), 'DisplayName', sprintf('[Hatched Gold] %s (%+.2f%% CE)', ph.SynLbl, vh.Assist_Yr60_CE));
    allied_tot_60 = vh.Pos_A3_Kh(end, n_intra+2) + vh.Pos_A3_Kh(end, n_intra+3);
    set(b_pj(n_intra+2), 'DisplayName', sprintf('[Cool Slate] Allied Coalition Compact Layers (%+.2f%% CE)', allied_tot_60));
    pos_bar_h(n_intra + 1) = b_pj(idx_syn);
    pos_bar_h(n_intra + 2) = b_pj(n_intra + 2);

    % Assemble Right Legend Outlay Handles (each Hero outlay bar individually named):
    neg_bar_h = gobjects(1, n_hneg + 1);
    for k = 1:n_hneg
        rep_n = b_nj(k);
        pk_n  = min(vh.Neg_A3_Kh(:, k));
        if abs(vh.Neg_A3_Kh(end, k)) < 1e-3 && max(abs(vh.Neg_A3_Kh(m_split, k))) > 1e-3
            rep_n = b_nsp(k);
            set(rep_n, 'HandleVisibility', 'on');
        end
        set(rep_n, 'DisplayName', sprintf('%s (%.2fB %s/yr Peak)', vh.HeroNegLabels{k}, pk_n*NZD_Per_CE, c_iso));
        neg_bar_h(k) = rep_n;
    end
    set(b_nj(n_neg_a3), 'DisplayName', '-Allied Compact Outlays (Other 5 Constituencies)');
    neg_bar_h(n_hneg + 1) = b_nj(n_neg_a3);

    % Hero Spotlight Callout (explicitly highlights Intra-Stack Modularity + Cross-Stack Assists):
    spot_txt = sprintf([ ...
        '  %s  \n' ...
        '  2040 -> Yr 60 Direct: %+.1fB -> %+.1fB %s/yr  |  +%0.1fB/yr Co-Owned Assists  |  Solo Net of %s Yr 60: %+.2f%% CE vs. Team %+.2f%% CE  '], ...
        ph.IntraNote, vh.Direct_Yr14_CE*NZD_Per_CE, vh.Direct_Yr60_CE*NZD_Per_CE, c_iso, ...
        vh.Assist_Yr60_CE*NZD_Per_CE, fisc_lbl, vh.Solo_Yr60_CE, vh.Team_Summit_Kh_CE(end));
    text(axM, 21.0, -4.50, spot_txt, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'FontSize', 6.95, 'FontWeight', 'bold', ...
        'Color', ph.Dark, 'BackgroundColor', ph.RowBG, 'EdgeColor', ph.Core, 'Margin', 2.2);

    % Year-60 Summit Badge (padded strings & shifted to x=55.5 so Octave FreeType never clips left/right edges):
    y_end_top = vh.Team_Summit_Kh_CE(end);
    badge_txt = sprintf('  Yr 60 Summit: %+.1f%% CE (+%.1fB/yr)  \n  Hero Direct: %+.1fB | +Assists: %+.1fB  ', ...
        y_end_top, y_end_top*NZD_Per_CE, vh.Direct_Yr60_CE*NZD_Per_CE, vh.Assist_Yr60_CE*NZD_Per_CE);
    text(axM, 55.4, y_end_top + 1.15, badge_txt, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 6.3, 'FontWeight', 'bold', ...
        'Color', ph.Dark, 'BackgroundColor', ph.RowBG, 'EdgeColor', ph.Core, 'Margin', 2.2);

    yline(axM, 0, 'k-', 'LineWidth', 1.8, 'HandleVisibility', 'off');
    xline(axM, 0,    'k:',  'LineWidth', 1.3, 'HandleVisibility', 'off');
    xline(axM, 5.0,  ':',   'Color', [0.00 0.55 0.62], 'LineWidth', 1.4, 'HandleVisibility', 'off');
    xline(axM, 14.0, '--',  'Color', [0.00 0.54 0.80], 'LineWidth', 1.4, 'HandleVisibility', 'off');
    xline(axM, 16.8, '--',  'Color', [0.00 0.52 0.22], 'LineWidth', 1.4, 'HandleVisibility', 'off');
    xline(axM, 25.0, 'b-.', 'LineWidth', 1.6, 'HandleVisibility', 'off');

    ms_specs = { ...
       -0.2, -9.90, ' Yr 0: Launch ',            [0.18 0.18 0.18], [0.95 0.95 0.95]; ...
        4.6, -9.02, ' Yr 5: CBAx Audit ',        [0.00 0.44 0.50], [0.92 0.99 0.99]; ...
       13.6, -9.90, ' Yr 14: 2040 Milestone ',   [0.00 0.38 0.66], [0.92 0.97 1.00]; ...
       19.4, -9.90, ' Yr 16.8: Cash Breakeven ', [0.00 0.44 0.18], [0.93 0.99 0.95]; ...
       25.5, -9.90, ' Yr 25: SS2 Harvest ',      [0.08 0.22 0.68], [0.93 0.95 1.00]};
    for km = 1:size(ms_specs, 1)
        text(axM, ms_specs{km, 1}, ms_specs{km, 2}, ms_specs{km, 3}, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
            'FontSize', 5.7, 'FontWeight', 'bold', 'Color', ms_specs{km, 4}, ...
            'BackgroundColor', ms_specs{km, 5}, 'EdgeColor', ms_specs{km, 4}, 'Margin', 1.0);
    end

    y_mir_top = max(33.5, round(max(vh.Team_Summit_Kh_CE) * 1.28 * 2.0) / 2.0);
    y_mir_bot = -10.3;
    ylim(axM, [y_mir_bot, y_mir_top]);
    yticks(axM, -10:5:floor(y_mir_top / 5.0) * 5.0);
    ylabel(axM, sprintf('Hero Intra-Stack & Team Flow (+CE %%/yr)  |  Outlay & %s (-CE %%/yr)', fisc_lbl), ...
        'FontSize', 9.5, 'FontWeight', 'bold');

    yyaxis(axM, 'right');
    yr_lim_a3 = [y_mir_bot * NZD_Per_CE, y_mir_top * NZD_Per_CE];
    ylim(axM, yr_lim_a3);
    yticks(axM, local_nice_right_ticks(yr_lim_a3(1), yr_lim_a3(2)));
    ylabel(axM, sprintf('%s Annual Gain (+%s B/yr) vs. Outlay & %s (-%s B/yr)', r_sel, c_iso, fisc_lbl, c_iso), ...
        'FontSize', 9.5, 'FontWeight', 'bold');
    set(vfi_active_ax(axM), 'YColor', [0.15 0.15 0.15]);
    yyaxis(axM, 'left');

    title(axM, sprintf('%s (%s) — Intra-Stack Wedges @ y=0 + Gold Team Assists + Allied Summit', vh.Title, r_sel), ...
        'FontSize', 10.3, 'FontWeight', 'bold', 'Color', ph.Dark);
    xlabel(axM, sprintf('Years Relative to Reform Launch (Yrs 0-14 Split: Single-Phase Left vs. %s Right | Yr 16+ Unified)', brand_lbl), ...
        'FontSize', 9.5, 'FontWeight', 'bold');
    xlim(axM, [-3, 63]); xticks(axM, 0:5:60); grid(axM, 'on'); box(axM, 'off');
    plot(axM, [-3, 63], [y_mir_top, y_mir_top], '-', 'Color', get(axM, 'XColor'), ...
        'LineWidth', get(axM, 'LineWidth'), 'Clipping', 'off', 'HandleVisibility', 'off');

    lgd_left = legend(axM, [pos_bar_h, h_hero_dir, h_hero_syn, h_solo], 'Location', 'northwest', 'FontSize', 6.0, 'NumColumns', 1);
    IGW_UI_Style('legend_alpha', lgd_left, 0.85);

    lgd_right = local_secondary_leg(fig, axM, [neg_bar_h, h_summit, h_cbax, h_ltfm, h_crisis], ...
        [0.430, 0.415], 6.0, 1);
    IGW_UI_Style('legend_alpha', lgd_right, 0.85);

    axBox = axes('Parent', fig, 'Position', [0.055, 0.012, 0.885, 0.195]);
    local_draw_hero_boxscore_a3(axBox, vh.BoxScore_Reordered, ph, r_sel, c_iso);

    IGW_UI_Style('export_png', fig, f_out, 300);
    if strcmpi(vis_m, 'off') && ishandle(fig), close(fig); end
end

%% =========================================================================
%  2. RENDER A1 6-PANEL POSTER ('SIX HEROES, ONE SUMMIT' — INTRA-SILO + WEDGES)
%  =========================================================================
function local_render_a1_six_heroes_poster(H, pal, pos18_colors, neg7_colors, f_out, vis_m)
    L          = H.BaseLedger;
    Yr_Mir     = L.Yr_Mir;
    NZD_Per_CE = L.Curr_Per_CE;
    c_iso      = L.Currency_ISO;
    r_sel      = L.Target_Region;
    fisc_lbl   = L.Fiscal_Baseline_Label;
    t_join     = L.t_join;

    fig = IGW_UI_Style('figure_iso', 'A1_landscape', ...
        'Name', sprintf('Fig_MirrorHero_A1_SixHeroes_%s', L.AnchorTag), 'Visible', vis_m);

    axHdr = axes('Parent', fig, 'Position', [0.035, 0.936, 0.930, 0.054], 'Visible', 'off');
    hold(axHdr, 'on'); set(axHdr, 'XLim', [0, 1], 'YLim', [0, 1]);
    fill(axHdr, [0, 1, 1, 0], [0, 0, 1, 1], [0.10, 0.18, 0.28], 'EdgeColor', [0.06, 0.12, 0.20], 'LineWidth', 1.0);
    summit_ce = H.Heroes(1).Team_Summit_Kh_CE(end);
    text(axHdr, 0.50, 0.66, sprintf('SIX HEROES, ONE SUMMIT (%s — %s): Intra-Silo Sub-Bars & Selfish Wedges Converging to %+.1f%% CE (%+.1fB %s/yr)', ...
        L.Profile_ID, r_sel, summit_ce, summit_ce*NZD_Per_CE, c_iso), ...
        'Color', [1 1 1], 'FontSize', 13.3, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    text(axHdr, 0.50, 0.24, ...
        'Paired with A1 Full-Modularity & Abandoned-Heroes Posters   |   [Colored Sub-Bars @ y=0] = Hero Intra-Silo Elements, Selfish Wedge & Split Outlays   |   [Hatched Gold Band] = Co-Owned Cross-Stack Assists   |   [Cool Slate] = Allied Compact   |   [Dashed Crimson] = Hero Solo Net of LTFM Trap', ...
        'Color', [0.84 0.93 1.00], 'FontSize', 8.9, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Interpreter', 'none');

    col_x = [0.042, 0.364, 0.686];
    row_y = [0.585, 0.212];
    pw    = 0.266;
    ph_ax = 0.318;

    y_p_bot = -8.8;
    y_p_top = max(33.5, round(summit_ce * 1.28 * 2.0) / 2.0);

    m_split  = Yr_Mir <  t_join;
    m_join   = Yr_Mir >= t_join;
    dx_half  = 0.42; bw_half = 0.38; bw_join = 0.72;
    idx_j    = find(m_join); idx_sp = find(m_split);
    x_kh_env = Yr_Mir + dx_half * m_split;
    m_pos_f  = L.Yr_Fine >= 0;

    c_allied_core = [0.79, 0.83, 0.88];
    c_allied_caps = [0.89, 0.92, 0.95];
    c_allied_neg  = [0.77, 0.80, 0.84];

    for h = 1:6
        r_i = ceil(h / 3);
        c_i = h - (r_i - 1) * 3;
        pos_rect = [col_x(c_i), row_y(r_i), pw, ph_ax];
        ax = axes('Parent', fig, 'Position', pos_rect);
        hold(ax, 'on');

        vh       = H.Heroes(h);
        ph       = pal(h);
        n_intra  = numel(vh.IntraCols);
        n_pos_a3 = n_intra + 3; % [intra_1..intra_K, Gold_Assists, Slate_AlliedCore, Slate_AlliedCaps]
        n_hneg   = numel(vh.HeroNegCols);
        n_neg_a3 = n_hneg + 1;  % [hero_neg_1..M, Slate_AlliedNeg]

        pos_a3_cols = [pos18_colors(vh.IntraCols, :); ph.Syn; c_allied_core; c_allied_caps];
        neg_a3_cols = [neg7_colors(vh.HeroNegCols, :); c_allied_neg];

        fill(ax, [-2.5, 62.5, 62.5, -2.5], [-8.2, -8.2, -6.3, -6.3], [0.96 0.89 0.86], ...
            'FaceAlpha', 0.42, 'EdgeColor', [0.72 0.34 0.28], 'LineStyle', ':', 'LineWidth', 0.7, 'HandleVisibility', 'off');

        % Left Half-Bars (Single-Phase Yrs 0..14)
        b1s = bar(ax, Yr_Mir(m_split) - dx_half, vh.Pos_A3_Mir(m_split, :), 'stacked', 'BarWidth', bw_half, ...
            'EdgeColor', [0.35 0.35 0.38], 'LineWidth', 0.30, 'HandleVisibility', 'off');
        for k = 1:n_pos_a3, set(b1s(k), 'FaceColor', pos_a3_cols(k, :)); end
        bn1 = bar(ax, Yr_Mir(m_split) - dx_half, vh.Neg_A3_Mir(m_split, :), 'stacked', 'BarWidth', bw_half, ...
            'EdgeColor', [0.35 0.35 0.38], 'LineWidth', 0.30, 'HandleVisibility', 'off');
        for k = 1:n_neg_a3, set(bn1(k), 'FaceColor', neg_a3_cols(k, :)); end

        % Right Half-Bars (Te Kahui Waka Yrs 0..14)
        bsp = bar(ax, Yr_Mir(m_split) + dx_half, vh.Pos_A3_Kh(m_split, :), 'stacked', 'BarWidth', bw_half, ...
            'EdgeColor', [0.18 0.18 0.20], 'LineWidth', 0.38, 'HandleVisibility', 'off');
        for k = 1:n_pos_a3, set(bsp(k), 'FaceColor', pos_a3_cols(k, :)); end
        for k = 1:n_intra,  set(bsp(k), 'EdgeColor', ph.Dark, 'LineWidth', 0.48); end

        bns = bar(ax, Yr_Mir(m_split) + dx_half, vh.Neg_A3_Kh(m_split, :), 'stacked', 'BarWidth', bw_half, ...
            'EdgeColor', [0.18 0.18 0.20], 'LineWidth', 0.38, 'HandleVisibility', 'off');
        for k = 1:n_neg_a3, set(bns(k), 'FaceColor', neg_a3_cols(k, :)); end
        for k = 1:n_hneg,   set(bns(k), 'EdgeColor', ph.Dark, 'LineWidth', 0.50); end

        % Unified Bars (Yrs 16..60)
        bpj = bar(ax, Yr_Mir(m_join), vh.Pos_A3_Kh(m_join, :), 'stacked', 'BarWidth', bw_join, ...
            'EdgeColor', [0.18 0.18 0.20], 'LineWidth', 0.40);
        for k = 1:n_pos_a3, set(bpj(k), 'FaceColor', pos_a3_cols(k, :)); end
        for k = 1:n_intra,  set(bpj(k), 'EdgeColor', ph.Dark, 'LineWidth', 0.65); end

        bnj = bar(ax, Yr_Mir(m_join), vh.Neg_A3_Kh(m_join, :), 'stacked', 'BarWidth', bw_join, ...
            'EdgeColor', [0.18 0.18 0.20], 'LineWidth', 0.40);
        for k = 1:n_neg_a3, set(bnj(k), 'FaceColor', neg_a3_cols(k, :)); end
        for k = 1:n_hneg,   set(bnj(k), 'EdgeColor', ph.Dark, 'LineWidth', 0.62); end

        % Hatch any intra-silo Hatched Caps (-0.68), aggregated Gold Cross-Stack Assists (+0.62), & Allied Caps (-0.55):
        cum_kh = [zeros(numel(Yr_Mir), 1), cumsum(vh.Pos_A3_Kh, 2)];
        cum_1s = [zeros(numel(Yr_Mir), 1), cumsum(vh.Pos_A3_Mir, 2)];
        for k = 1:n_intra
            if vh.IntraIsHatched(k)
                local_hatch_vec(ax, Yr_Mir(idx_j)',            bw_join*2.0, cum_kh(idx_j,  k)', vh.Pos_A3_Kh(idx_j,  k)', 0.85, -0.68, ph.Dark);
                local_hatch_vec(ax, (Yr_Mir(idx_sp)+dx_half)', bw_half*2.0, cum_kh(idx_sp, k)', vh.Pos_A3_Kh(idx_sp, k)', 0.65, -0.68, ph.Dark);
                local_hatch_vec(ax, (Yr_Mir(idx_sp)-dx_half)', bw_half*2.0, cum_1s(idx_sp, k)', vh.Pos_A3_Mir(idx_sp, k)', 0.65, -0.68, ph.Dark);
            end
        end
        idx_syn = n_intra + 1;
        local_hatch_vec(ax, Yr_Mir(idx_j)',            bw_join*2.0, cum_kh(idx_j,  idx_syn)', vh.Pos_A3_Kh(idx_j,  idx_syn)', 0.95, 0.62, [0.44 0.30 0.00]);
        local_hatch_vec(ax, (Yr_Mir(idx_sp)+dx_half)', bw_half*2.0, cum_kh(idx_sp, idx_syn)', vh.Pos_A3_Kh(idx_sp, idx_syn)', 0.70, 0.62, [0.44 0.30 0.00]);
        local_hatch_vec(ax, (Yr_Mir(idx_sp)-dx_half)', bw_half*2.0, cum_1s(idx_sp, idx_syn)', vh.Pos_A3_Mir(idx_sp, idx_syn)', 0.70, 0.62, [0.44 0.30 0.00]);

        idx_aca = n_intra + 3;
        local_hatch_vec(ax, Yr_Mir(idx_j)', bw_join*2.0, cum_kh(idx_j, idx_aca)', vh.Pos_A3_Kh(idx_j, idx_aca)', 1.25, -0.55, [0.54 0.58 0.64]);

        plot(ax, x_kh_env, vh.Hero_Direct_Kh_CE,  '-', 'Color', ph.Dark,          'LineWidth', 2.0, 'HandleVisibility', 'off');
        plot(ax, x_kh_env, vh.Hero_WithSyn_Kh_CE, '-', 'Color', [0.68 0.44 0.00], 'LineWidth', 1.8, 'HandleVisibility', 'off');
        h_sum = plot(ax, x_kh_env, vh.Team_Summit_Kh_CE, '-', 'Color', [0.08 0.20 0.36], 'LineWidth', 2.2, ...
            'DisplayName', sprintf('Unified 6-Hero Summit (%+.1f%% CE | %+.1fB/yr)', summit_ce, summit_ce*NZD_Per_CE));
        h_sol = plot(ax, x_kh_env, vh.Solo_Net_LTFM_CE, '-.', 'Color', [0.66 0.06 0.16], 'LineWidth', 2.2, ...
            'DisplayName', sprintf('Hero Solo Net of %s (%+.1f%% @ 2040 -> %+.1f%% Yr 60)', fisc_lbl, vh.Solo_Yr14_CE, vh.Solo_Yr60_CE));
        plot(ax, L.Yr_Fine(m_pos_f), L.LTFM_Ann_Deficit_CE(m_pos_f), ':', 'Color', [0.76 0.04 0.12], 'LineWidth', 1.8, 'HandleVisibility', 'off');

        yline(ax, 0, 'k-', 'LineWidth', 1.4, 'HandleVisibility', 'off');
        xline(ax, 14.0, '--', 'Color', [0.00 0.54 0.80], 'LineWidth', 1.1, 'HandleVisibility', 'off');
        xline(ax, 16.8, '--', 'Color', [0.00 0.52 0.22], 'LineWidth', 1.1, 'HandleVisibility', 'off');
        xline(ax, 25.0, 'b-.', 'LineWidth', 1.2, 'HandleVisibility', 'off');

        % Legend handles for every intra-silo return & selfish wedge + Gold Cross-Stack Assists + split hero outlays:
        intra_bar_h = gobjects(1, n_intra);
        for k = 1:n_intra
            rep_h     = bpj(k);
            val60     = vh.Pos_A3_Kh(end, k);
            short_lbl = local_compact_a1_layer_label(vh.IntraLabels{k});
            if abs(val60) < 1e-3 && max(vh.Pos_A3_Kh(m_split, k)) > 1e-3
                rep_h = bsp(k);
                set(rep_h, 'HandleVisibility', 'on');
                pk_v  = max(vh.Pos_A3_Kh(m_split, k));
                set(rep_h, 'DisplayName', sprintf('%s (%+.2f%% Pk)', short_lbl, pk_v));
            else
                set(rep_h, 'DisplayName', sprintf('%s (%+.2f%% CE)', short_lbl, val60));
            end
            intra_bar_h(k) = rep_h;
        end

        h_gold_rep = bpj(idx_syn);
        set(h_gold_rep, 'DisplayName', sprintf('Gold Cross-Stack Assists (%+.2f%% | %+.1fB/yr)', ...
            vh.Assist_Yr60_CE, vh.Assist_Yr60_CE*NZD_Per_CE));

        neg_bar_h = gobjects(1, n_hneg);
        for k = 1:n_hneg
            rep_n     = bnj(k);
            pk_n      = min(vh.Neg_A3_Kh(:, k));
            short_neg = local_compact_a1_layer_label(vh.HeroNegLabels{k});
            if abs(vh.Neg_A3_Kh(end, k)) < 1e-3 && max(abs(vh.Neg_A3_Kh(m_split, k))) > 1e-3
                rep_n = bns(k);
                set(rep_n, 'HandleVisibility', 'on');
            end
            set(rep_n, 'DisplayName', sprintf('%s (%.2fB %s/yr Pk)', short_neg, pk_n*NZD_Per_CE, c_iso));
            neg_bar_h(k) = rep_n;
        end

        iso60_b = vh.Hero_Isolated_CE(end)   * NZD_Per_CE;
        wed60_b = vh.Hero_IntraWedge_CE(end) * NZD_Per_CE;
        dir60_b = vh.Direct_Yr60_CE          * NZD_Per_CE;
        if iso60_b > 1e-2 && wed60_b > 1e-2
            sc_line1 = sprintf('  Iso: %+.1fB + Intra-Wedge: %+.1fB = %+.1fB/yr  ', iso60_b, wed60_b, dir60_b);
        else
            sc_line1 = sprintf('  2040 Direct: %+.1fB -> Yr 60: %+.1fB/yr  ', vh.Direct_Yr14_CE*NZD_Per_CE, dir60_b);
        end
        sc_txt = sprintf('%s\n  +Gold Assists: %+.1fB/yr | Solo Yr60: %+.1f%%  ', ...
            sc_line1, vh.Assist_Yr60_CE*NZD_Per_CE, vh.Solo_Yr60_CE);
        text(ax, 45.8, summit_ce + 1.20, sc_txt, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 6.85, 'FontWeight', 'bold', ...
            'Color', ph.Dark, 'BackgroundColor', ph.RowBG, 'EdgeColor', ph.Core, 'Margin', 1.8);

        xlim(ax, [-2, 62]); xticks(ax, 0:10:60);
        ylim(ax, [y_p_bot, y_p_top]);
        yticks(ax, -10:5:floor(y_p_top / 5.0) * 5.0);
        grid(ax, 'on'); box(ax, 'off');
        plot(ax, [-2, 62], [y_p_top, y_p_top], '-', 'Color', get(ax, 'XColor'), ...
            'LineWidth', get(ax, 'LineWidth'), 'Clipping', 'off', 'HandleVisibility', 'off');
        set(ax, 'FontSize', 8.0);
        title(ax, sprintf('Panel %d — %s', h, vh.Title), 'FontSize', 9.2, 'FontWeight', 'bold', 'Color', ph.Dark);
        if c_i == 1, ylabel(ax, 'Annual Flow (% CE/yr)', 'FontSize', 8.5, 'FontWeight', 'bold'); end
        if r_i == 2, xlabel(ax, 'Years From Launch (Yr 14 = 2040 | Yr 16.8 Breakeven | Yr 25 SS2)', 'FontSize', 8.2, 'FontWeight', 'bold'); end

        yr_p_lim = [y_p_bot, y_p_top] * NZD_Per_CE;
        axR = axes('Parent', fig, 'Position', pos_rect, 'Color', 'none', ...
            'XLim', [-2, 62], 'YLim', yr_p_lim, 'YTick', local_nice_right_ticks(yr_p_lim(1), yr_p_lim(2)), ...
            'YAxisLocation', 'right', 'XTick', [], 'Box', 'off', 'FontSize', 7.8, 'HitTest', 'off');
        set(axR, 'XColor', 'none', 'YColor', [0.20 0.20 0.22]);
        if c_i == 3, ylabel(axR, sprintf('Annual Flow (%s B/yr)', c_iso), 'FontSize', 8.5, 'FontWeight', 'bold'); end

        leg_handles = [intra_bar_h, h_gold_rep, neg_bar_h, h_sum, h_sol];
        leg_fs = 5.80;
        if numel(leg_handles) >= 9
            leg_fs = 5.45;
        end
        lgd_p = legend(ax, leg_handles, 'Location', 'northwest', 'FontSize', leg_fs, 'NumColumns', 1);
        IGW_UI_Style('legend_alpha', lgd_p, 0.86);
    end

    axMat = axes('Parent', fig, 'Position', [0.042, 0.014, 0.910, 0.156]);
    local_draw_poster_matrix_a1(axMat, H, pal);

    IGW_UI_Style('export_png', fig, f_out, 300);
    if strcmpi(vis_m, 'off') && ishandle(fig), close(fig); end
end

function s_out = local_compact_a1_layer_label(s_in)
    s_out = regexprep(s_in, '\s*\(Isolated\)', '');
    s_out = regexprep(s_in, '\s*\(Hatched\)', '');
    if numel(s_out) > 42
        s_out = [s_out(1:39), '...'];
    end
end

%% =========================================================================
%  3. RENDER PAIRED A1 FULL-MODULARITY MASTER STACK POSTER
%  =========================================================================
function local_render_a1_full_modularity_poster(H, pos18_colors, neg7_colors, f_out, vis_m)
    L          = H.BaseLedger;
    Yr_Mir     = L.Yr_Mir;
    NZD_Per_CE = L.Curr_Per_CE;
    c_iso      = L.Currency_ISO;
    r_sel      = L.Target_Region;
    brand_lbl  = L.Reform_Brand_Label;
    fisc_lbl   = L.Fiscal_Baseline_Label;
    act_lbl    = L.Actuarial_Framework_Label;
    t_join     = L.t_join;
    pal        = local_hero_palettes();

    fig = IGW_UI_Style('figure_iso', 'A1_landscape', ...
        'Name', sprintf('Fig_MirrorHero_A1_FullModularity_%s', L.AnchorTag), 'Visible', vis_m);

    % Matching Top Dark-Navy Banner (tighter outer margins for maximum A1 canvas use):
    axHdr = axes('Parent', fig, 'Position', [0.022, 0.940, 0.956, 0.050], 'Visible', 'off');
    hold(axHdr, 'on'); set(axHdr, 'XLim', [0, 1], 'YLim', [0, 1]);
    fill(axHdr, [0, 1, 1, 0], [0, 0, 1, 1], [0.10, 0.18, 0.28], 'EdgeColor', [0.06, 0.12, 0.20], 'LineWidth', 1.1);
    summit_ce = L.Total_Full_Kahui_CE(end);
    text(axHdr, 0.50, 0.66, sprintf('FULL COMPACT MODULARITY ANATOMY (%s — %s): All 18 Intra-Stack & Cross-Stack Return Layers vs. 7 Mirror Outlays (%+.1f%% CE | %+.1fB %s/yr)', ...
        L.Profile_ID, r_sel, summit_ce, summit_ce*NZD_Per_CE, c_iso), ...
        'Color', [1 1 1], 'FontSize', 15.0, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    text(axHdr, 0.50, 0.23, ...
        'Paired Wall-Poster Companion to Six Heroes, One Summit   |   [Solid Bars] = Core Bellman Isolated Factors & ★ Supermodular Wedges 1..4   |   [+Diagonal Hatch] = Doc 1E Arts & Civic Caps   |   [-Diagonal Cyan Hatch] = Direct Household/Firm Clean-Exergy Fuel-Bill Dividend', ...
        'Color', [0.84 0.93 1.00], 'FontSize', 10.4, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Interpreter', 'none');

    % Expanded Main Plot Canvas (91.4% width x 70.6% height):
    axM = axes('Parent', fig, 'Position', [0.042, 0.222, 0.914, 0.706]);
    hold(axM, 'on');

    hc_ce_hi = -6.30; hc_ce_lo = -8.20; hc_ce_mid = 0.5*(hc_ce_hi + hc_ce_lo);
    h_ov7 = fill(axM, [-2.5, 62.5, 62.5, -2.5], [hc_ce_lo, hc_ce_lo, hc_ce_hi, hc_ce_hi], [0.96 0.89 0.86], ...
        'FaceAlpha', 0.48, 'EdgeColor', [0.68 0.28 0.22], 'LineStyle', '--', 'LineWidth', 1.2, ...
        'DisplayName', sprintf('Decadal Crisis Haircut Scale (-6.3..-8.2%% CE [%.0f-%.0fB %s/yr] wealth loss)', ...
        abs(hc_ce_hi)*NZD_Per_CE, abs(hc_ce_lo)*NZD_Per_CE, c_iso));

    m_split = Yr_Mir <  t_join;
    m_join  = Yr_Mir >= t_join;
    dx_half = 0.42; bw_half = 0.39; bw_join = 0.74;
    idx_j   = find(m_join); idx_sp = find(m_split);

    b_pos_1s = bar(axM, Yr_Mir(m_split) - dx_half, H.Pos_18_Mir(m_split, :), 'stacked', 'BarWidth', bw_half, ...
        'EdgeColor', [0.28 0.28 0.28], 'LineWidth', 0.50, 'HandleVisibility', 'off');
    for k = 1:18, set(b_pos_1s(k), 'FaceColor', pos18_colors(k, :)); end
    set(b_pos_1s(8), 'EdgeColor', [0.00, 0.30, 0.52], 'LineWidth', 0.75);

    b_neg_1s = bar(axM, Yr_Mir(m_split) - dx_half, H.Neg_7_Mir(m_split, :), 'stacked', 'BarWidth', bw_half, ...
        'EdgeColor', [0.28 0.28 0.28], 'LineWidth', 0.50, 'HandleVisibility', 'off');
    for k = 1:7, set(b_neg_1s(k), 'FaceColor', neg7_colors(k, :)); end
    set(b_neg_1s(6), 'EdgeColor', [0.00, 0.26, 0.48], 'LineWidth', 0.75);

    b_pos_sp = bar(axM, Yr_Mir(m_split) + dx_half, H.Pos_18_Kh(m_split, :), 'stacked', 'BarWidth', bw_half, ...
        'EdgeColor', [0.10 0.10 0.10], 'LineWidth', 0.65, 'HandleVisibility', 'off');
    for k = 1:18, set(b_pos_sp(k), 'FaceColor', pos18_colors(k, :)); end
    set(b_pos_sp(8), 'EdgeColor', [0.00, 0.30, 0.52], 'LineWidth', 0.85);

    b_neg_sp = bar(axM, Yr_Mir(m_split) + dx_half, H.Neg_7_Kh(m_split, :), 'stacked', 'BarWidth', bw_half, ...
        'EdgeColor', [0.10 0.10 0.10], 'LineWidth', 0.65, 'HandleVisibility', 'off');
    for k = 1:7, set(b_neg_sp(k), 'FaceColor', neg7_colors(k, :)); end
    set(b_neg_sp(6), 'EdgeColor', [0.00, 0.26, 0.48], 'LineWidth', 0.85);

    b_pos18 = bar(axM, Yr_Mir(m_join), H.Pos_18_Kh(m_join, :), 'stacked', 'BarWidth', bw_join, ...
        'EdgeColor', [0.10 0.10 0.10], 'LineWidth', 0.70);
    for k = 1:13
        set(b_pos18(k), 'FaceColor', pos18_colors(k, :), ...
            'DisplayName', sprintf('%s (%+.2f%% CE)', H.Pos18_Names{k}, H.Pos_18_Kh(end, k)));
    end
    for k = 14:18
        set(b_pos18(k), 'FaceColor', pos18_colors(k, :), 'HandleVisibility', 'off');
    end
    set(b_pos18(8),  'EdgeColor', [0.00, 0.30, 0.52], 'LineWidth', 0.90);
    set(b_pos_sp(5), 'HandleVisibility', 'on', 'DisplayName', H.Pos18_Names{5});
    set(b_pos18(5),  'HandleVisibility', 'off');

    b_neg7 = bar(axM, Yr_Mir(m_join), H.Neg_7_Kh(m_join, :), 'stacked', 'BarWidth', bw_join, ...
        'EdgeColor', [0.10 0.10 0.10], 'LineWidth', 0.70);
    for k = 1:7
        pk_b = min(H.Neg_7_Kh(:, k)) * NZD_Per_CE;
        set(b_neg7(k), 'FaceColor', neg7_colors(k, :), ...
            'DisplayName', sprintf('%s (%.2fB %s/yr Peak)', H.Neg7_Names{k}, pk_b, c_iso));
    end
    set(b_neg7(6),   'EdgeColor', [0.00, 0.26, 0.48], 'LineWidth', 0.85);
    set(b_neg_sp(3), 'HandleVisibility', 'on', 'DisplayName', get(b_neg7(3), 'DisplayName'));
    set(b_neg7(3),   'HandleVisibility', 'off');
    set(b_neg_sp(6), 'HandleVisibility', 'on', 'DisplayName', get(b_neg7(6), 'DisplayName'));
    set(b_neg7(6),   'HandleVisibility', 'off');

    % Hatching on Arts Caps (+0.62) & Clean-Exergy Fuel-Bill Cap (-0.68), plus Default Divider Bar ticks:
    cum_a_kh = L.Total_Kahui_CE;
    cum_a_1s = L.Total_Mir_CE;
    for ka = 1:4
        local_hatch_vec(axM, Yr_Mir(idx_j)', bw_join*2.0, cum_a_kh(idx_j)', L.Pos_Arts_Mir(idx_j, ka)', 0.88, 0.62, [0.15 0.15 0.15]);
        local_hatch_vec(axM, (Yr_Mir(idx_sp)+dx_half)', bw_half*2.0, cum_a_kh(idx_sp)', L.Pos_Arts_Mir(idx_sp, ka)', 0.65, 0.62, [0.15 0.15 0.15]);
        local_hatch_vec(axM, (Yr_Mir(idx_sp)-dx_half)', bw_half*2.0, cum_a_1s(idx_sp)', L.Pos_Arts_1s_Mir(idx_sp, ka)', 0.65, 0.62, [0.22 0.22 0.22]);
        cum_a_kh = cum_a_kh + L.Pos_Arts_Mir(:, ka);
        cum_a_1s = cum_a_1s + L.Pos_Arts_1s_Mir(:, ka);
    end
    for ii = idx_j'
        xc = Yr_Mir(ii); yd = L.Total_Kahui_CE(ii);
        plot(axM, [xc - 0.52*bw_join*2, xc + 0.52*bw_join*2], [yd, yd], '-', ...
            'Color', [0.08 0.08 0.08], 'LineWidth', 2.6, 'HandleVisibility', 'off');
    end
    local_hatch_vec(axM, Yr_Mir(idx_j)', bw_join*2.0, L.Total_Arts_Kahui_CE(idx_j)', L.Pos_Exergy_Hatched_Kh_CE(idx_j)', 0.66, -0.68, [0.00 0.32 0.54]);
    local_hatch_vec(axM, (Yr_Mir(idx_sp)+dx_half)', bw_half*2.0, L.Total_Arts_Kahui_CE(idx_sp)', L.Pos_Exergy_Hatched_Kh_CE(idx_sp)', 0.50, -0.68, [0.00 0.32 0.54]);
    local_hatch_vec(axM, (Yr_Mir(idx_sp)-dx_half)', bw_half*2.0, cum_a_1s(idx_sp)', L.Pos_Exergy_Hatched_Mir_CE(idx_sp)', 0.50, -0.68, [0.08 0.38 0.58]);

    m_sp_inc = Yr_Mir <= t_join;
    x_1s_env = Yr_Mir(m_sp_inc) - dx_half * (Yr_Mir(m_sp_inc) < t_join);
    x_kh_env = Yr_Mir + dx_half * m_split;

    h_ov1  = plot(axM, x_1s_env, L.Total_Mir_CE(m_sp_inc), '--', 'Color', [0.18 0.38 0.58], 'LineWidth', 2.8, ...
        'DisplayName', 'Yrs 0-14 Left Bar: Single-Phase Step (Joins Unified Path Yr 16)');
    h_ov2  = plot(axM, x_kh_env, L.Total_Kahui_CE, '-o', 'Color', [0.08 0.08 0.08], 'MarkerFaceColor', [0.24 0.24 0.24], ...
        'LineWidth', 3.0, 'MarkerSize', 5.4, 'DisplayName', sprintf('DEFAULT DIVIDER BAR (%s): %+.2f%% Base SS2', brand_lbl, L.Total_Kahui_CE(end)));
    h_ov2E = plot(axM, x_kh_env, L.Total_Arts_Kahui_CE, '-^', 'Color', [0.00 0.36 0.14], 'MarkerFaceColor', [0.00 0.64 0.26], ...
        'LineWidth', 3.0, 'MarkerSize', 5.8, 'DisplayName', sprintf('ARTS & CIVIC CAP (Doc 1E Hatched): %+.2f%% Total SS2', L.Total_Arts_Kahui_CE(end)));
    i_14   = min(numel(Yr_Mir), find(Yr_Mir >= 14, 1));
    h_ov2X = plot(axM, x_kh_env, L.Total_Full_Kahui_CE, '-p', 'Color', [0.00 0.38 0.68], 'MarkerFaceColor', [0.12 0.72 0.96], ...
        'LineWidth', 3.2, 'MarkerSize', 6.6, 'DisplayName', sprintf('CLEAN-EXERGY BILL CAP (Hatched): %+.2f%% SS2 (%+.1fB/yr @ 2040)', ...
        L.Total_Full_Kahui_CE(end), L.Exergy_Net_Dividend_Kh_BCurr(i_14)));

    act_kh   = L.Actuarial_CBAx_Arts_Kahui_CE;
    cash_kh  = L.Net_Fiscal_Outlay_Arts_Kahui_CE;
    cbax_yr5 = interp1(Yr_Mir, act_kh, 5.0, 'linear');
    h_ov3 = plot(axM, x_kh_env, act_kh, '-.s', 'Color', [0.00 0.72 0.78], 'MarkerFaceColor', [0.15 0.92 0.95], ...
        'MarkerEdgeColor', [0.00 0.38 0.44], 'LineWidth', 2.9, 'MarkerSize', 5.8, ...
        'DisplayName', sprintf('%s %s Valuation (%+.2f%% CE [%+.1fB/yr] @ Yr 5)', brand_lbl, act_lbl, cbax_yr5, cbax_yr5*NZD_Per_CE));
    h_ov4 = plot(axM, Yr_Mir(Yr_Mir<=20) - dx_half*(Yr_Mir(Yr_Mir<=20)<t_join), L.Net_Fiscal_Outlay_Mirror_CE(Yr_Mir<=20), ':v', ...
        'Color', [0.85 0.48 0.05], 'MarkerFaceColor', [0.95 0.60 0.10], 'LineWidth', 2.5, 'MarkerSize', 5.0, ...
        'DisplayName', sprintf('Single-Phase Net Cost (%.2f%% CE [%.1fB/yr] Trough)', min(L.Net_Fiscal_Outlay_Mirror_CE), min(L.Net_Fiscal_Outlay_Mirror_CE)*NZD_Per_CE));
    h_ov5 = plot(axM, x_kh_env, cash_kh, '--d', 'Color', [0.95 0.82 0.15], 'MarkerFaceColor', [0.95 0.82 0.15], ...
        'MarkerEdgeColor', [0.25 0.20 0.00], 'LineWidth', 2.9, 'MarkerSize', 5.6, ...
        'DisplayName', sprintf('%s Net Unrecovered Cost (%.2f%% CE [%.1fB/yr] Trough)', brand_lbl, min(cash_kh), min(cash_kh)*NZD_Per_CE));
    m_pos_f   = L.Yr_Fine >= 0;
    def_30_ce = interp1(L.Yr_Fine(m_pos_f), L.LTFM_Ann_Deficit_CE(m_pos_f), 30.0, 'linear');
    def_60_ce = interp1(L.Yr_Fine(m_pos_f), L.LTFM_Ann_Deficit_CE(m_pos_f), 60.0, 'linear');
    h_ov6 = plot(axM, L.Yr_Fine(m_pos_f), L.LTFM_Ann_Deficit_CE(m_pos_f), '-', 'Color', [0.76 0.04 0.12], 'LineWidth', 4.0, ...
        'DisplayName', sprintf('Status Quo %s Annual Debt Sinking\n(-dDebt/dt: %.2f%% [%.1fB] Yr30 -> %.2f%% [%.1fB] Yr60)', ...
        fisc_lbl, def_30_ce, def_30_ce*NZD_Per_CE, def_60_ce, def_60_ce*NZD_Per_CE));

    % Framed A1 Callouts & Pointers (2040 Electrification, Joiner Passport, Decadal Crisis, Yr 60 Summit):
    cerf_14_B = L.Neg_Inv4b_CERF_Kh_CE(i_14) * NZD_Per_CE;
    net_14_B  = L.Exergy_Net_Dividend_Kh_BCurr(i_14);
    core_14_B = L.Exergy_Bellman_Booked_Kh_CE(i_14) * NZD_Per_CE;
    hat_14_B  = L.Pos_Exergy_Hatched_Kh_CE(i_14) * NZD_Per_CE;
    x_2040    = Yr_Mir(i_14) + dx_half * (Yr_Mir(i_14) < t_join);
    y_fl_2040 = sum(H.Neg_7_Kh(i_14, :));
    plot(axM, [x_2040, 13.0], [y_fl_2040, -4.52], '-', 'Color', [0.00 0.48 0.72], 'LineWidth', 1.8, 'HandleVisibility', 'off');
    text(axM, 13.0, -4.58, sprintf([ ...
        '  2040 Electrification Milestone (Yr 14): %.2fB/yr CERF Seed -> +%0.1fB %s/yr Net Dividend (%.1fx)  \n' ...
        '  [+%0.1fB Solid 6b/BoP Core + +%0.1fB Hatched Fuel-Bill Cap | Zero Double-Counting]  '], ...
        cerf_14_B, net_14_B, c_iso, net_14_B/max(0.05, abs(cerf_14_B)), core_14_B, hat_14_B), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'FontSize', 10.6, 'FontWeight', 'bold', ...
        'Color', [0.00 0.28 0.48], 'BackgroundColor', [0.93 0.98 1.00], 'EdgeColor', [0.00 0.52 0.78], 'LineWidth', 1.2, 'Margin', 3.0);

    [~, i_46] = min(abs(Yr_Mir - 46.0));
    y_fl_46   = sum(H.Neg_7_Kh(i_46, :));
    plot(axM, [Yr_Mir(i_46), Yr_Mir(i_46)], [y_fl_46, y_fl_46 - 0.90], '-', 'Color', [0.00 0.48 0.22], 'LineWidth', 1.7, 'HandleVisibility', 'off');
    text(axM, Yr_Mir(i_46), y_fl_46 - 0.98, sprintf( ...
        '  Joiner Passport Floor: %.2f%% CE (%.2fB/yr) -> +%.2f%% CE Arts Cap  ', ...
        L.Neg_JoinerPassport_CE(i_46), L.Neg_JoinerPassport_CE(i_46)*NZD_Per_CE, sum(L.Pos_Arts_Mir(end, :))), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'FontSize', 10.6, 'FontWeight', 'bold', ...
        'Color', [0.00 0.36 0.16], 'BackgroundColor', [0.95 1.00 0.97], 'EdgeColor', [0.00 0.55 0.26], 'LineWidth', 1.2, 'Margin', 3.0);

    dec_yrs = 10:10:50;
    plot(axM, dec_yrs, hc_ce_mid * ones(size(dec_yrs)), 'v', 'Color', [0.62 0.18 0.16], ...
        'MarkerFaceColor', [0.82 0.32 0.26], 'MarkerSize', 7.2, 'HandleVisibility', 'off');
    text(axM, 34.0, hc_ce_lo - 0.48, ...
        sprintf('  Once-per-Decade Crisis Wealth Haircut Scale (~%.0f-%.0fB %s/yr annualized drawdown @ Yrs 10..50 — >2x gross SS1 outlay, zero return)  ', ...
        abs(hc_ce_hi)*NZD_Per_CE, abs(hc_ce_lo)*NZD_Per_CE, c_iso), ...
        'HorizontalAlignment', 'center', 'FontSize', 10.2, 'FontWeight', 'bold', ...
        'Color', [0.54 0.14 0.12], 'BackgroundColor', [1.0 0.97 0.95], 'EdgeColor', [0.74 0.34 0.28], 'LineWidth', 1.1, 'Margin', 2.4);

    text(axM, 56.2, summit_ce + 0.85, sprintf('  Yr 60 Full Harvest:  \n  %+.1f%% CE (+%.1fB/yr)  \n  Base: %+.1f%% | +Arts/Exergy  ', ...
        summit_ce, summit_ce*NZD_Per_CE, L.Total_Kahui_CE(end)), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 10.6, 'FontWeight', 'bold', ...
        'Color', [0.00 0.26 0.46], 'BackgroundColor', [0.94 0.99 1.00], 'EdgeColor', [0.00 0.44 0.72], 'LineWidth', 1.3, 'Margin', 3.0);

    yline(axM, 0, 'k-', 'LineWidth', 2.2, 'HandleVisibility', 'off');
    xline(axM, 0,    'k:',  'LineWidth', 1.6, 'HandleVisibility', 'off');
    xline(axM, 5.0,  ':',   'Color', [0.00 0.55 0.62], 'LineWidth', 1.8, 'HandleVisibility', 'off');
    xline(axM, 7.0,  ':',   'Color', [0.58 0.20 0.62], 'LineWidth', 1.8, 'HandleVisibility', 'off');
    xline(axM, 14.0, '--',  'Color', [0.00 0.54 0.80], 'LineWidth', 1.9, 'HandleVisibility', 'off');
    xline(axM, 16.8, '--',  'Color', [0.00 0.52 0.22], 'LineWidth', 1.9, 'HandleVisibility', 'off');
    xline(axM, 25.0, 'b-.', 'LineWidth', 2.1, 'HandleVisibility', 'off');

    ms_specs = { ...
       -0.2, -9.90, ' Yr 0: Launch ',            [0.18 0.18 0.18], [0.95 0.95 0.95]; ...
        4.6, -8.98, ' Yr 5: CBAx Audit ',        [0.00 0.44 0.50], [0.92 0.99 0.99]; ...
        8.2, -9.90, ' Yr 7: Wave-7 Grants ',     [0.48 0.14 0.54], [0.98 0.94 1.00]; ...
       13.6, -9.90, ' Yr 14: 2040 Exergy ',      [0.00 0.38 0.66], [0.92 0.97 1.00]; ...
       19.3, -9.90, ' Yr 16.8: Cash Breakeven ', [0.00 0.44 0.18], [0.93 0.99 0.95]; ...
       25.4, -9.90, ' Yr 25: SS2 Harvest ',      [0.08 0.22 0.68], [0.93 0.95 1.00]};
    for km = 1:size(ms_specs, 1)
        text(axM, ms_specs{km, 1}, ms_specs{km, 2}, ms_specs{km, 3}, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
            'FontSize', 8.8, 'FontWeight', 'bold', 'Color', ms_specs{km, 4}, ...
            'BackgroundColor', ms_specs{km, 5}, 'EdgeColor', ms_specs{km, 4}, 'LineWidth', 1.0, 'Margin', 1.6);
    end

    % Tighter y_mir_top (~34.6% CE instead of 40% CE) so bars stand ~20% taller on A1 canvas!
    y_mir_top = max(32.5, round(summit_ce * 1.30 * 2.0) / 2.0);
    y_mir_bot = -10.35;
    ylim(axM, [y_mir_bot, y_mir_top]);
    set(axM, 'FontSize', 11.2, 'LineWidth', 1.1);
    ylabel(axM, sprintf('Annual Welfare Flow (+CE %%/yr) Above 0  |  Outlay & %s Deficit (-CE %%/yr) Below 0', fisc_lbl), ...
        'FontSize', 12.8, 'FontWeight', 'bold');
    xlabel(axM, sprintf('Years Relative to Reform Launch (Yrs 0-14 Split: Single-Phase Left vs. %s Right | Yr 14 = 2040 Electrification | Yr 16+ Unified)', brand_lbl), ...
        'FontSize', 12.4, 'FontWeight', 'bold');
    xlim(axM, [-3, 63]); xticks(axM, 0:5:60); grid(axM, 'on'); box(axM, 'off');
    plot(axM, [-3, 63], [y_mir_top, y_mir_top], '-', 'Color', get(axM, 'XColor'), ...
        'LineWidth', get(axM, 'LineWidth'), 'Clipping', 'off', 'HandleVisibility', 'off');

    yr_lim_a1 = [y_mir_bot, y_mir_top] * NZD_Per_CE;
    axR = axes('Parent', fig, 'Position', get(axM, 'Position'), 'Color', 'none', ...
        'XLim', [-3, 63], 'YLim', yr_lim_a1, 'YTick', local_nice_right_ticks(yr_lim_a1(1), yr_lim_a1(2)), ...
        'YAxisLocation', 'right', 'XTick', [], 'Box', 'off', 'FontSize', 11.2, 'LineWidth', 1.1, 'HitTest', 'off');
    set(axR, 'XColor', 'none', 'YColor', [0.15 0.15 0.15]);
    ylabel(axR, sprintf('%s Annual Gain (+%s B/yr) vs. Outlay & %s Deficit (-%s B/yr)', r_sel, c_iso, fisc_lbl, c_iso), ...
        'FontSize', 12.8, 'FontWeight', 'bold');

    % True A1 Poster-Scale Dual Legends (10.4 pt Left ROI, 10.0 pt Center-Right Investments & Envelopes):
    bp18_r = b_pos18(:)'; bpsp_r = b_pos_sp(:)'; bn7_r = b_neg7(:)'; bnsp_r = b_neg_sp(:)';
    lgd_roi = legend(axM, [bp18_r(1:4), bpsp_r(5), bp18_r(6:13), h_ov1], 'Location', 'northwest', 'FontSize', 10.3, 'NumColumns', 1);
    IGW_UI_Style('legend_alpha', lgd_roi, 0.88);

    neg_src  = [bn7_r(1:2), bnsp_r(3), bn7_r(4:5), bnsp_r(6), bn7_r(7)];
    fisc_src = [h_ov2, h_ov2E, h_ov2X, h_ov3, h_ov4, h_ov5, h_ov6, h_ov7];
    lgd_inv  = local_secondary_leg(fig, axM, [neg_src, fisc_src], [0.302, 0.518], 9.9, 2);
    IGW_UI_Style('legend_alpha', lgd_inv, 0.88);

    % Expanded Bottom Full-Width A1 Master 6-Hero Assist Matrix (larger A1 poster fonts):
    axMat = axes('Parent', fig, 'Position', [0.022, 0.010, 0.956, 0.168]);
    local_draw_poster_matrix_a1(axMat, H, pal);

    IGW_UI_Style('export_png', fig, f_out, 300);
    if strcmpi(vis_m, 'off') && ishandle(fig), close(fig); end
end

%% =========================================================================
%  VECTORIZED HATCHING, SECONDARY LEGEND, & TABLE RENDERING HELPERS
%  =========================================================================
function local_hatch_vec(ax, x_centers, bar_w, y_base_vec, cap_vec, dx_step, slope_yx, line_col)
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

function lgd2 = local_secondary_leg(fig_h, ref_ax, src_handles, x_off_w, font_sz, n_cols)
    ref_p = get(ref_ax, 'Position');
    ax2 = axes('Parent', fig_h, ...
        'Position', [ref_p(1) + x_off_w(1)*ref_p(3), ref_p(2), x_off_w(2)*ref_p(3), ref_p(4)], ...
        'Color', 'none', 'XLim', [0, 1], 'YLim', [0, 1], ...
        'XTick', [], 'YTick', [], 'Box', 'off', 'HitTest', 'off');
    hold(ax2, 'on');
    set(ax2, 'XColor', 'none', 'YColor', 'none');
    n_h = numel(src_handles);
    proxy_h = gobjects(1, n_h);
    for k = 1:n_h
        sh = src_handles(k);
        tp = get(sh, 'Type');
        dn = get(sh, 'DisplayName');
        if strcmpi(tp, 'line')
            proxy_h(k) = plot(ax2, NaN, NaN, 'LineStyle', get(sh, 'LineStyle'), 'LineWidth', get(sh, 'LineWidth'), ...
                'Color', get(sh, 'Color'), 'Marker', get(sh, 'Marker'), 'MarkerSize', get(sh, 'MarkerSize'), ...
                'MarkerFaceColor', get(sh, 'MarkerFaceColor'), 'MarkerEdgeColor', get(sh, 'MarkerEdgeColor'), ...
                'DisplayName', dn);
        else
            proxy_h(k) = patch(ax2, [NaN, NaN, NaN], [NaN, NaN, NaN], get(sh, 'FaceColor'), ...
                'EdgeColor', get(sh, 'EdgeColor'), 'LineStyle', get(sh, 'LineStyle'), ...
                'LineWidth', get(sh, 'LineWidth'), 'DisplayName', dn);
        end
    end
    lgd2 = legend(ax2, proxy_h, 'Location', 'northeast', 'FontSize', font_sz, 'NumColumns', n_cols);
    set(ax2, 'Visible', 'off');
    set(lgd2, 'Visible', 'on');
end

function local_draw_hero_boxscore_a3(ax, T_bs, ph, r_sel, c_iso)
    hold(ax, 'on');
    set(ax, 'XLim', [0, 1], 'YLim', [0, 1], 'XTick', [], 'YTick', [], 'Visible', 'off');
    n_rows    = height(T_bs);
    y_hdr_top = 1.00;
    y_hdr_bot = 0.82;
    row_h     = (y_hdr_bot - 0.01) / n_rows;
    col_x     = [0.000, 0.220, 0.455, 0.578, 0.790, 1.000];
    max_chars = [41, 44, 24, 42, 42];

    fill(ax, [0, 1, 1, 0], [y_hdr_bot, y_hdr_bot, y_hdr_top, y_hdr_top], ph.Dark, ...
        'EdgeColor', [0.08, 0.12, 0.18], 'LineWidth', 0.8);
    hdrs = { ...
        sprintf('HERO-CENTERED GAME REPORT (%s)', upper(r_sel)), ...
        'DIRECT HEADLINE BAR (ZERO DOUBLE-COUNTING)', ...
        sprintf('2040 -> YR 60 (%s)', c_iso), ...
        'BIGGEST ASSIST GIVEN (CROSS-STACK ENABLER)', ...
        'BIGGEST ASSIST RECEIVED (TEAM DEPENDENCY)'};
    for c = 1:5
        text(ax, col_x(c) + 0.005, 0.5*(y_hdr_top + y_hdr_bot), hdrs{c}, ...
            'Color', [1 1 1], 'FontSize', 6.3, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end

    for r = 1:n_rows
        yt = y_hdr_bot - (r - 1) * row_h;
        yb = yt - row_h;
        if r == 1
            bg = ph.RowBG; fg = ph.Dark; fw = 'bold';
        elseif mod(r, 2) == 0
            bg = [0.98, 0.98, 0.99]; fg = [0.15, 0.15, 0.18]; fw = 'normal';
        else
            bg = [0.94, 0.95, 0.97]; fg = [0.15, 0.15, 0.18]; fw = 'normal';
        end
        fill(ax, [0, 1, 1, 0], [yb, yb, yt, yt], bg, 'EdgeColor', [0.76, 0.79, 0.84], 'LineWidth', 0.45);
        slot_lbl = T_bs.Constituency_Slot{r};
        if r == 1, slot_lbl = ['[HERO] ', slot_lbl]; end
        vals = {slot_lbl, T_bs.Direct_Headline_Bar{r}, T_bs.Flow_2040_To_Yr60{r}, ...
                T_bs.Biggest_Assist_Given{r}, T_bs.Biggest_Assist_Received{r}};
        ym = 0.5 * (yt + yb);
        for c = 1:5
            cw = fw;
            if c == 1 || c == 3, cw = 'bold'; end
            text(ax, col_x(c) + 0.005, ym, local_wrap_2line(vals{c}, max_chars(c)), ...
                'Color', fg, 'FontSize', 5.85, 'FontWeight', cw, ...
                'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
        end
    end
    for c = 2:5
        plot(ax, [col_x(c), col_x(c)], [y_hdr_bot - n_rows*row_h, y_hdr_top], '-', 'Color', [0.72, 0.76, 0.82], 'LineWidth', 0.55);
    end
end

function local_draw_poster_matrix_a1(ax, H, pal)
    L     = H.BaseLedger;
    T_bs  = L.Table20B_BoxScore;
    c_iso = L.Currency_ISO;
    fisc  = L.Fiscal_Baseline_Label;
    n_r   = numel(H.Heroes);

    hold(ax, 'on');
    set(ax, 'XLim', [0, 1], 'YLim', [0, 1], 'XTick', [], 'YTick', [], 'Visible', 'off');
    y_hdr_top = 1.00;
    y_hdr_bot = 0.81;
    row_h     = (y_hdr_bot - 0.01) / n_r;
    col_x     = [0.000, 0.195, 0.375, 0.495, 0.615, 0.735, 1.000];
    max_chars = [44, 42, 28, 28, 28, 64];

    fill(ax, [0, 1, 1, 0], [y_hdr_bot, y_hdr_bot, y_hdr_top, y_hdr_top], [0.12, 0.20, 0.30], ...
        'EdgeColor', [0.08, 0.14, 0.22], 'LineWidth', 0.9);
    hdrs = { ...
        sprintf('PANEL & HERO CONSTITUENCY (%s)', upper(L.Target_Region)), ...
        'DIRECT HEADLINE BAR (@ y = 0)', ...
        sprintf('2040 -> YR 60 DIRECT (%s)', c_iso), ...
        sprintf('GOLD ASSISTS (%s)', c_iso), ...
        sprintf('SOLO NET OF %s TRAP', upper(fisc)), ...
        'KEY CROSS-STACK TEAM SYNERGIES (GIVEN <-> RECEIVED)'};
    for c = 1:6
        text(ax, col_x(c) + 0.006, 0.5*(y_hdr_top + y_hdr_bot), hdrs{c}, ...
            'Color', [1 1 1], 'FontSize', 9.6, 'FontWeight', 'bold', ...
            'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
    end

    for h = 1:n_r
        vh = H.Heroes(h);
        ph = pal(h);
        yt = y_hdr_bot - (h - 1) * row_h;
        yb = yt - row_h;
        fill(ax, [0, 1, 1, 0], [yb, yb, yt, yt], ph.RowBG, 'EdgeColor', [0.74, 0.78, 0.84], 'LineWidth', 0.55);
        fill(ax, [0, 0.005, 0.005, 0], [yb, yb, yt, yt], ph.Core, 'EdgeColor', 'none');

        b_idx = vh.BoxRowIdx;
        ast_s = sprintf('%+.1fB -> %+.1fB/yr (%+.2f%%)', vh.Assist_Yr14_CE*L.Curr_Per_CE, vh.Assist_Yr60_CE*L.Curr_Per_CE, vh.Assist_Yr60_CE);
        sol_s = sprintf('%+.1f%% (2040) -> %+.2f%% CE (Yr 60)', vh.Solo_Yr14_CE, vh.Solo_Yr60_CE);
        syn_s = sprintf('Gives: %s | Needs: %s', T_bs.Biggest_Assist_Given{b_idx}, T_bs.Biggest_Assist_Received{b_idx});

        vals = { ...
            sprintf('P%d. %s', h, T_bs.Constituency_Slot{b_idx}), ...
            T_bs.Direct_Headline_Bar{b_idx}, ...
            T_bs.Flow_2040_To_Yr60{b_idx}, ...
            ast_s, sol_s, syn_s};
        ym = 0.5 * (yt + yb);
        for c = 1:6
            fw = 'normal';
            fg = [0.12, 0.14, 0.18];
            if c == 1 || c == 3
                fw = 'bold'; fg = ph.Dark;
            elseif c == 5
                fw = 'bold'; fg = [0.60, 0.06, 0.14];
            end
            text(ax, col_x(c) + 0.007, ym, local_wrap_2line(vals{c}, max_chars(c)), ...
                'Color', fg, 'FontSize', 8.9, 'FontWeight', fw, ...
                'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', 'Interpreter', 'none');
        end
    end
    for c = 2:6
        plot(ax, [col_x(c), col_x(c)], [y_hdr_bot - n_r*row_h, y_hdr_top], '-', 'Color', [0.70, 0.75, 0.82], 'LineWidth', 0.6);
    end
end

function out_s = local_wrap_2line(in_s, max_len)
    if numel(in_s) <= max_len
        out_s = in_s;
        return;
    end
    sp = find(in_s == ' ');
    sp_ok = sp(sp <= max_len);
    if isempty(sp_ok), cut = sp(1); else, cut = sp_ok(end); end
    out_s = sprintf('%s\n%s', strtrim(in_s(1:cut-1)), strtrim(in_s(cut+1:end)));
end

function yt = local_nice_right_ticks(y_lo, y_hi)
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
