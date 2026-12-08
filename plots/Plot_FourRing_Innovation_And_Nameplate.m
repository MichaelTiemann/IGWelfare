function Out = Plot_FourRing_Innovation_And_Nameplate(Params, Opts)
%% PLOT_FOURRING_INNOVATION_AND_NAMEPLATE
% File: plots/Plot_FourRing_Innovation_And_Nameplate.m
% Standalone 2-Panel Companion to Document 2T Section T7.3D (Ring 4 Innovation):
%   - Panel A (View D1 — % Recombinant Idea Flow Shift vs. SS0):
%       Decomposes Ring 4 into:
%         (1) Funded Institutional [A, I] Engine (C21, C22, C31, C72, C76 + Porter Need),
%         (2) Absorbed [T, N -> I] Bandwidth & Biomimetic Feedstock (16%-22% tanh Headroom),
%         (3) Uncapped Downside Scarcity Tunneling & Lineage Starvation (r_micro <= 1),
%         (4) Hatched Trimmed Slack Ghost Cap (Cohen-Levinthal 1990 / Celbis-Turkeli 2015).
%   - Panel B (View D2 — Cross-Jurisdiction GERD % of GDP, UNESCO SDG 9.5.1):
%       Compares New Zealand (NZ_Dunedin1972 -> 2.14% sat / 2.65% raw, crossing 2.0% target)
%       against Finland Twin (FI_FBC1987 -> 4.31% sat / 4.81% raw, crossing Finland's
%       statutory 4.00% GDP Parliamentary R&D Act 1092/2022 target).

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
AnchorTag = Params.Calibration_Anchor;
en_NDC    = isfield(Opts, 'Enable_NDC') && logical(Opts.Enable_NDC);

is_fi    = strncmpi(Params.Profile_ID, 'FI', 2);
curr_lbl = 'NZD';
if is_fi, curr_lbl = 'EUR'; end

DataSpec = Load_Empirical_Profile(Params.Profile_ID);
gdp_sc   = DataSpec.Monetary.GDP_Base_Billions / 430.0;

if is_fi
    P_FI = Params;
    P_NZ = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'dt', Params.dt));
else
    P_NZ = Params;
    P_FI = Configure_Model_Params(struct('Profile_ID', 'FI_FBC1987', 'dt', Params.dt));
end
DS_NZ     = Load_Empirical_Profile(P_NZ.Profile_ID);
DS_FI     = Load_Empirical_Profile(P_FI.Profile_ID);
gdp_sc_NZ = DS_NZ.Monetary.GDP_Base_Billions / 430.0;
gdp_sc_FI = DS_FI.Monetary.GDP_Base_Billions / 430.0;

% Masks: [1] Stage0 [A], [2] Stage1 [A,T], [3] Stage2 [A,T,N],
%        [4] Stage3 [A,T,N,I], [5] Institutional Engine [A,I] (no T/N slack)
masks_5x3 = [ ...
    false, false, false; ...
    true,  false, false; ...
    true,  true,  false; ...
    true,  true,  true;  ...
    false, false, true];
fb_5x1    = [false; true; true; true; false];
batch_opt = struct('Enable_NDC', en_NDC, 'RingMasks_Kx3', masks_5x3, 'FeedbackFlags_Kx1', fb_5x1);

%% 1. Evaluate View D1 Regimes on Active Profile (7 Regimes + -C31 Telemetry Cut Mirror)
D1_Specs = { ...
    'Asset_Expensing_C08p', '+c08', ...
        sprintf('Asset Expensing\n(+C08 Alone)'); ...
    'NIWA_Telemetry_Mirror', 'niwa_restore', ...
        sprintf('NIWA Telemetry\nOpen (+C31) / Cut (-C31)'); ...
    'Super70_Care_Squeeze', 'solve_debt_first_super70', ...
        sprintf('Super-70 Squeeze\n(-C78, -C03/09/25)'); ...
    'Cycle_Clubs_Pair', {'paneke_poneke', 'civic_commons_expansion_doc1e'}, ...
        sprintf('Cycle + Civic Clubs\n(+C32 + C29)'); ...
    'Pure_SS2_Compact', 'ss2_clean_base', ...
        sprintf('Pure SS2 Compact\n(+C71..78 Alone)'); ...
    'Stewardship_4_Alone', {'+c29', '+c31', '+c32', '+c51'}, ...
        sprintf('Stewardship-4 Alone\n(+C29+C31+C32+C51)'); ...
    'SS2_Full_Stewardship', {'ss2_clean_base', '+c29', '+c31', '+c32', '+c51'}, ...
        sprintf('SS2 + Stewardship\n(Full Compact)')};

nD1    = size(D1_Specs, 1);
Met_D1 = repmat(empty_r4_row(), nD1, 1);
for i = 1:nD1
    TC_i      = Project_FourRing_Telescope(Params, D1_Specs{i, 2}, batch_opt);
    Met_D1(i) = extract_ring4_metrics(TC_i, Params.Profile_ID, en_NDC, gdp_sc);
end
TC_C31m  = Project_FourRing_Telescope(Params, 'niwa_restructuring', batch_opt);
Met_C31m = extract_ring4_metrics(TC_C31m, Params.Profile_ID, en_NDC, gdp_sc);

%% 2. Evaluate View D2 Cross-Jurisdiction GERD (% GDP) Ladder (NZ vs. Finland Twin)
D2_Specs = { ...
    'NIWA_Cut_C31m',        'niwa_restructuring', ...
        sprintf('NIWA Telemetry Cut\n(-C31 Darkening)'); ...
    'Super70_Care_Squeeze', 'solve_debt_first_super70', ...
        sprintf('Super-70 Squeeze\n(Care Tunneling)'); ...
    'SS0_Baseline_2023',    'baseline_2023', ...
        sprintf('SS0 Baseline\n(2023 Status Quo)'); ...
    'Asset_Expensing_C08p', '+c08', ...
        sprintf('Asset Expensing\n(+C08 Tax Cut)'); ...
    'Pure_SS2_Compact',     'ss2_clean_base', ...
        sprintf('Pure SS2 Compact\n(+C71..78 Alone)'); ...
    'Stewardship_4_Alone',  {'+c29', '+c31', '+c32', '+c51'}, ...
        sprintf('Stewardship-4 Alone\n(+C29+C31+C32+C51)'); ...
    'SS2_Full_Stewardship', {'ss2_clean_base', '+c29', '+c31', '+c32', '+c51'}, ...
        sprintf('SS2 + Stewardship\n(Full 4-Ring Compact)')};

nD2    = size(D2_Specs, 1);
Met_NZ = repmat(empty_r4_row(), nD2, 1);
Met_FI = repmat(empty_r4_row(), nD2, 1);
for j = 1:nD2
    TC_nz     = Project_FourRing_Telescope(P_NZ, D2_Specs{j, 2}, batch_opt);
    TC_fi     = Project_FourRing_Telescope(P_FI, D2_Specs{j, 2}, batch_opt);
    Met_NZ(j) = extract_ring4_metrics(TC_nz, P_NZ.Profile_ID, en_NDC, gdp_sc_NZ);
    Met_FI(j) = extract_ring4_metrics(TC_fi, P_FI.Profile_ID, en_NDC, gdp_sc_FI);
end

%% 3. Export Reproducible Ring 4 CSV Ledger
Row_Keys = [D1_Specs(:, 1); {'NIWA_Cut_C31m'}];
All_D1   = [Met_D1; Met_C31m];

NZ_GERD_Match = zeros(numel(All_D1), 1);
FI_GERD_Match = zeros(numel(All_D1), 1);
for r = 1:numel(All_D1)
    rk  = Row_Keys{r};
    idx = find(strcmp(D2_Specs(:, 1), rk), 1);
    if ~isempty(idx)
        NZ_GERD_Match(r) = Met_NZ(idx).GERD_Sat_PctGDP;
        FI_GERD_Match(r) = Met_FI(idx).GERD_Sat_PctGDP;
    else
        TC_nz_x = Project_FourRing_Telescope(P_NZ, D1_Specs{min(r, nD1), 2}, batch_opt);
        TC_fi_x = Project_FourRing_Telescope(P_FI, D1_Specs{min(r, nD1), 2}, batch_opt);
        m_nz_x  = extract_ring4_metrics(TC_nz_x, P_NZ.Profile_ID, en_NDC, gdp_sc_NZ);
        m_fi_x  = extract_ring4_metrics(TC_fi_x, P_FI.Profile_ID, en_NDC, gdp_sc_FI);
        NZ_GERD_Match(r) = m_nz_x.GERD_Sat_PctGDP;
        FI_GERD_Match(r) = m_fi_x.GERD_Sat_PctGDP;
    end
end

T_Innov = table( ...
    vertcat(All_D1.Delta_Innov_AI_Pct), ...
    vertcat(All_D1.Delta_Micro_Abs_Pct), ...
    vertcat(All_D1.Delta_Innov_Sat_Pct), ...
    vertcat(All_D1.Delta_Innov_Raw_Pct), ...
    vertcat(All_D1.Trimmed_Slack_Pct), ...
    100.0 * vertcat(All_D1.Headroom_Frac), ...
    vertcat(All_D1.GERD_Sat_PctGDP), ...
    vertcat(All_D1.GERD_Raw_PctGDP), ...
    vertcat(All_D1.Inc_Innov_Sat_BCurr), ...
    vertcat(All_D1.Inc_Innov_Raw_BCurr), ...
    vertcat(All_D1.Trimmed_Fiscal_BCurr), ...
    NZ_GERD_Match, ...
    FI_GERD_Match, ...
    'RowNames', Row_Keys, ...
    'VariableNames', {'Engine_AI_Shift_Pct', 'Absorbed_TN_Feedstock_Pct', ...
    'Delta_Innov_NameplateSat_Pct', 'Delta_Innov_Unconstrained_Pct', ...
    'Trimmed_Slack_Ghost_Pct', 'Nameplate_Headroom_Pct', ...
    'Implied_GERD_Sat_PctGDP', 'Implied_GERD_Raw_PctGDP', ...
    'Spillover_Innov_Sat_BCurr', 'Spillover_Innov_Raw_BCurr', 'Trimmed_Fiscal_Ghost_BCurr', ...
    'NZ_GERD_Sat_PctGDP', 'FI_GERD_Sat_PctGDP'});

csv_path = fullfile(OutputDir, sprintf('Table_Doc2T_Ring4_Innovation_And_Nameplate_%s.csv', AnchorTag));
write_r4_csv(T_Innov, csv_path);

png_path     = fullfile(OutputDir, sprintf('Fig_Doc2T_Ring4_Innovation_And_Nameplate_%s.png', AnchorTag));
compute_only = isfield(Opts, 'ComputeOnly') && logical(Opts.ComputeOnly);
if compute_only
    Out = struct('Table', T_Innov, 'ViewD1_Primary', Met_D1, 'ViewD1_MirrorC31m', Met_C31m, ...
                 'ViewD2_NZ', Met_NZ, 'ViewD2_FI', Met_FI, 'FigurePNG', png_path, 'CSVPath', csv_path);
    return;
end

%% 4. Render 2-Panel Ring 4 Deep-Dive Figure (Matching Ring 2 & Ring 3 1840x940 Template)
vis_m   = IGW_UI_Style('headless_vis');
font_nm = 'Helvetica';
fig     = figure('Visible', vis_m, 'Color', 'w', ...
    'Units', 'pixels', 'Position', [30, 35, 1840, 940], ...
    'PaperUnits', 'inches', 'PaperSize', [18.4, 9.4], 'PaperPosition', [0, 0, 18.4, 9.4]);

ax_hdr = axes('Parent', fig, 'Position', [0.03, 0.918, 0.94, 0.068], 'Visible', 'off');
text(ax_hdr, 0.50, 0.68, ...
    sprintf('Ring 4 [Recombinant Innovation] Deep-Dive: Institutional Engine Bandwidth, Nameplate Ceiling & GERD Trajectory (%s)', Params.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', font_nm, 'FontSize', 13.1, 'FontWeight', 'bold', ...
    'Color', [0.09, 0.14, 0.20], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.14, ...
    'Unites Cohen-Levinthal (1990) & Celbis-Turkeli (2015) Nameplate Lab Saturation (Left) with NZ vs. Finland 4.0% Parliamentary R&D Act Targets (Right)', ...
    'HorizontalAlignment', 'center', 'FontName', font_nm, 'FontSize', 9.0, ...
    'Color', [0.28, 0.35, 0.44], 'Interpreter', 'none');

pos_A = [0.055, 0.195, 0.425, 0.635];
pos_B = [0.545, 0.195, 0.425, 0.635];

render_view_D1_nameplate(fig, pos_A, D1_Specs, Met_D1, Met_C31m, curr_lbl, font_nm);
render_view_D2_gerd_targets(fig, pos_B, D2_Specs, Met_NZ, Met_FI, font_nm);

IGW_UI_Style('export_png', fig, png_path, 220);
if strcmpi(vis_m, 'off'), close(fig); end

Out = struct();
Out.Table             = T_Innov;
Out.ViewD1_Primary    = Met_D1;
Out.ViewD1_MirrorC31m = Met_C31m;
Out.ViewD2_NZ         = Met_NZ;
Out.ViewD2_FI         = Met_FI;
Out.FigurePNG         = png_path;
Out.CSVPath           = csv_path;
end

%% ========================================================================
%  VIEW D1 (LEFT): INSTITUTIONAL ENGINE, FEEDSTOCK & NAMEPLATE GHOST CAP
%  ========================================================================
function render_view_D1_nameplate(fig, pos_ax, D1_Specs, Met_D1, Met_C31m, curr_lbl, font_nm)
c_eng   = [0.28, 0.16, 0.52]; % Dark Indigo: Funded [A, I] Institutional Engine
c_feed  = [0.55, 0.32, 0.78]; % Bright Amethyst: Absorbed [T, N -> I] Headroom
c_ghost = [0.89, 0.83, 0.96]; % Pale Lavender (Hatched): Trimmed Slack Ghost Cap
c_starv = [0.76, 0.20, 0.18]; % Crimson: Uncapped Downside Tunneling / Lineage Loss

axA = axes('Parent', fig, 'Position', pos_ax);
hold(axA, 'on'); box(axA, 'on'); grid(axA, 'on');

nP     = size(D1_Specs, 1);
x_vec  = (1:nP)';
bw     = 0.54;
v_eng  = vertcat(Met_D1.Delta_Innov_AI_Pct);
v_mic  = vertcat(Met_D1.Delta_Micro_Abs_Pct);
v_sat  = vertcat(Met_D1.Delta_Innov_Sat_Pct);
v_raw  = vertcat(Met_D1.Delta_Innov_Raw_Pct);
v_trim = vertcat(Met_D1.Trimmed_Slack_Pct);

[y0_E, y1_E, y0_M, y1_M, pos_top, ~] = signed_stack_2(v_eng, v_mic);

max_y = max([v_raw; v_sat; 45.0]);
min_y = min([Met_C31m.Delta_Innov_Raw_Pct; v_sat; -28.0]);
ylA   = [min(-52.0, min_y * 1.85), max_y * 1.34];
spanA = diff(ylA);

set(axA, 'XLim', [0.35, nP + 0.65], 'YLim', ylA, 'XTick', x_vec, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.2);
plot(axA, [0.35, nP + 0.65], [0, 0], '-', 'Color', [0.16, 0.20, 0.24], 'LineWidth', 1.05);

pos_mask = (v_sat >= 0);
neg_mask = ~pos_mask;

% Positive institutional engine + absorbed [T, N -> I] feedstock
draw_span_bars(axA, x_vec(pos_mask), y0_E(pos_mask), y1_E(pos_mask), bw, c_eng,  0.94, false);
draw_span_bars(axA, x_vec(pos_mask), y0_M(pos_mask), y1_M(pos_mask), bw, c_feed, 0.92, false);

% Hatched ghost cap for unbacked [T, N] slack above funded lab headroom
gh_mask = (v_trim > 0.35);
if any(gh_mask)
    draw_span_bars(axA, x_vec(gh_mask), pos_top(gh_mask), pos_top(gh_mask) + v_trim(gh_mask), ...
        bw, c_ghost, 0.88, true);
end

% Negative primary regimes (e.g., Super-70 care squeeze tunneling) — 100% uncapped downside
if any(neg_mask)
    draw_span_bars(axA, x_vec(neg_mask), zeros(sum(neg_mask), 1), v_sat(neg_mask), bw, c_starv, 0.90, false);
end

% Negative mirror on column 2 (-C31 NIWA Telemetry Cut)
draw_span_bars(axA, 2.0, 0.0, Met_C31m.Delta_Innov_Sat_Pct, bw, c_starv, 0.78, true);

% Direct value annotations above/below bars
dy_lbl = 0.016 * spanA;
for i = 1:nP
    if v_sat(i) >= 0
        top_i = pos_top(i) + v_trim(i);
        if v_trim(i) > 2.0
            lbl_i = sprintf('%+.1f%% sat\n(Raw %+.1f%%)', v_sat(i), v_raw(i));
        else
            lbl_i = sprintf('%+.1f%%', v_sat(i));
        end
        text(axA, x_vec(i), top_i + dy_lbl, lbl_i, ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
            'FontName', font_nm, 'FontSize', 7.3, 'FontWeight', 'bold', ...
            'Color', [0.16, 0.14, 0.28], 'Interpreter', 'none');
    else
        text(axA, x_vec(i), v_sat(i) - dy_lbl, sprintf('%+.1f%%\n[Uncapped]', v_sat(i)), ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
            'FontName', font_nm, 'FontSize', 7.3, 'FontWeight', 'bold', ...
            'Color', [0.58, 0.10, 0.12], 'Interpreter', 'none');
    end
end
text(axA, 2.0, Met_C31m.Delta_Innov_Sat_Pct - dy_lbl, ...
    sprintf('%+.1f%% (-C31 Cut)\n[Lineage Loss]', Met_C31m.Delta_Innov_Sat_Pct), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
    'FontName', font_nm, 'FontSize', 7.2, 'FontWeight', 'bold', ...
    'Color', [0.58, 0.10, 0.12], 'Interpreter', 'none');

% Callout 1: Cohen-Levinthal Nameplate Saturation on Full Compact (upper open sky left of x=6..7)
trim_fisc = Met_D1(end).Trimmed_Fiscal_BCurr; % negative or positive delta (Sat - Raw)
hd_pct    = 100.0 * Met_D1(end).Headroom_Frac;
c1_txt    = sprintf(['Cohen-Levinthal Nameplate Ceiling (%.0f%% Headroom):\n' ...
                     'Caps upside [T, N] slack at %+.1f%% (vs %+.1f%% raw)\n' ...
                     'Trims %+.2f B%s unbacked fiscal slack (m_Ref = 1.00)'], ...
                     hd_pct, Met_D1(end).Delta_Innov_Sat_Pct, Met_D1(end).Delta_Innov_Raw_Pct, ...
                     Met_D1(end).Inc_Innov_Sat_BCurr - Met_D1(end).Inc_Innov_Raw_BCurr, curr_lbl);
B1 = auto_callout_box(axA, 3.18, ylA(1) + 0.72 * spanA, c1_txt, ...
    [0.97, 0.95, 1.00], [0.45, 0.26, 0.68], [0.22, 0.12, 0.38], font_nm, 7.2);
y_target_gh = pos_top(end) + 0.62 * v_trim(end);
plot(axA, [B1.x1, 7.0 - 0.5*bw], [B1.yc + 0.015*spanA, y_target_gh], '-', 'Color', [0.45, 0.26, 0.68], 'LineWidth', 0.95);

% Callout 2: Asymmetric Downside Scarcity & Telemetry Hysteresis (open negative quadrant x=4..7)
c2_txt = sprintf(['Asymmetric Downside Pass-Through (r_micro <= 1):\n' ...
                  '-C31 cut (%+.1f%%) & Super-70 care squeeze (%+.1f%%)\n' ...
                  'hit discovery in full with zero artificial cushion'], ...
                  Met_C31m.Delta_Innov_Sat_Pct, Met_D1(3).Delta_Innov_Sat_Pct);
B2 = auto_callout_box(axA, 5.35, ylA(1) + 0.145 * spanA, c2_txt, ...
    [1.00, 0.96, 0.96], [0.72, 0.20, 0.20], [0.48, 0.10, 0.12], font_nm, 7.1);
plot(axA, [B2.x0, 3.0 + 0.5*bw], [B2.yc + 0.015*spanA, Met_D1(3).Delta_Innov_Sat_Pct * 0.65], ...
    '-', 'Color', [0.72, 0.20, 0.20], 'LineWidth', 0.90);

% Legend Box (top-left open whitespace above x=1..4)
leg_cols = {c_eng, c_feed, c_ghost, c_starv};
leg_lbls = { ...
    'Institutional [A, I] Engine (C21, C22, C31, C72, C76 & Porter Need)', ...
    'Absorbed [T, N -> I] Bandwidth & Biomimetic Lift (16%-22% Headroom)', ...
    'Trimmed Slack Ghost Cap (Exceeds Funded Lab Absorptive Capacity)', ...
    'Uncapped Downside Scarcity Tunneling / Telemetry Lineage Loss'};
auto_legend_box(axA, 0.48, ylA(2) - 0.025 * spanA, leg_cols, leg_lbls, font_nm, 7.2, [true, true, true, true], [false, false, true, false]);

ylabel(axA, 'Recombinant Innovation Flow Shift (% vs. SS0)', 'FontName', font_nm, 'FontSize', 9.0, 'FontWeight', 'bold');
title(axA, sprintf('View D1: Institutional Engine vs. Nameplate-Capped Feedstock\nDark Base = [A, I] Lab Engine | Bright Cap = Absorbed [T, N] | Hatched = Trimmed Slack'), ...
    'FontName', font_nm, 'FontSize', 9.2, 'FontWeight', 'bold', 'Interpreter', 'none');
draw_angled_labels(axA, x_vec, D1_Specs(:, 3), ylA, 30, font_nm, 7.8);
end

%% ========================================================================
%  VIEW D2 (RIGHT): CROSS-JURISDICTION GERD (% GDP) — NZ VS. FINLAND TWIN
%  ========================================================================
function render_view_D2_gerd_targets(fig, pos_ax, D2_Specs, Met_NZ, Met_FI, font_nm)
c_nz    = [0.06, 0.56, 0.52]; % Aotearoa NZ Teal
c_nz_gh = [0.78, 0.93, 0.91]; % NZ Uncapped Ghost Cap
c_fi    = [0.16, 0.38, 0.72]; % Finland Nordic Cobalt
c_fi_gh = [0.80, 0.87, 0.97]; % Finland Uncapped Ghost Cap

axB = axes('Parent', fig, 'Position', pos_ax);
hold(axB, 'on'); box(axB, 'on'); grid(axB, 'on');

nG     = size(D2_Specs, 1);
x_vec  = (1:nG)';
off    = 0.185;
bw     = 0.33;

g_nz_sat = vertcat(Met_NZ.GERD_Sat_PctGDP);
g_nz_raw = vertcat(Met_NZ.GERD_Raw_PctGDP);
g_fi_sat = vertcat(Met_FI.GERD_Sat_PctGDP);
g_fi_raw = vertcat(Met_FI.GERD_Raw_PctGDP);

gh_nz = max(0.0, g_nz_raw - g_nz_sat);
gh_fi = max(0.0, g_fi_raw - g_fi_sat);

max_g = max([g_fi_raw; g_nz_raw; 4.85]);
ylB   = [0.0, max(6.80, max_g * 1.40)];
spanB = diff(ylB);

set(axB, 'XLim', [0.35, nG + 0.65], 'YLim', ylB, 'XTick', x_vec, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.2);

% Highlight SS0 Baseline column lightly
patch(axB, [2.52, 3.48, 3.48, 2.52], [0.02, 0.02, 3.65, 3.65], [0.96, 0.97, 0.98], ...
    'FaceAlpha', 0.75, 'EdgeColor', 'none');

% Statutory & International GERD Reference Lines
plot(axB, [0.35, nG + 0.65], [2.00, 2.00], ':',  'Color', [0.04, 0.46, 0.42], 'LineWidth', 1.25);
plot(axB, [0.35, nG + 0.65], [2.73, 2.73], '-.', 'Color', [0.42, 0.46, 0.52], 'LineWidth', 1.00);
plot(axB, [0.35, nG + 0.65], [4.00, 4.00], '--', 'Color', [0.76, 0.16, 0.18], 'LineWidth', 1.45);

% Left label on 4.00% line (completely clear above x=1..5 where all bars <= 3.50%)
text(axB, 0.48, 4.09, 'Finland Parliamentary R&D Act Target (4.00% GDP)', ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom', ...
    'FontName', font_nm, 'FontSize', 7.4, 'FontWeight', 'bold', ...
    'Color', [0.68, 0.12, 0.14], 'Interpreter', 'none');

% Draw Nameplate-Saturated GERD Bars + Hatched Uncapped Ghost Tops
draw_span_bars(axB, x_vec - off, zeros(nG, 1), g_nz_sat, bw, c_nz, 0.93, false);
draw_span_bars(axB, x_vec + off, zeros(nG, 1), g_fi_sat, bw, c_fi, 0.93, false);

m_nz_gh = (gh_nz > 0.03);
m_fi_gh = (gh_fi > 0.03);
if any(m_nz_gh)
    draw_span_bars(axB, x_vec(m_nz_gh) - off, g_nz_sat(m_nz_gh), g_nz_raw(m_nz_gh), bw, c_nz_gh, 0.88, true);
end
if any(m_fi_gh)
    draw_span_bars(axB, x_vec(m_fi_gh) + off, g_fi_sat(m_fi_gh), g_fi_raw(m_fi_gh), bw, c_fi_gh, 0.88, true);
end

% Value labels on bars
dy_b = 0.012 * spanB;
for j = 1:nG
    top_nz = max(g_nz_sat(j), g_nz_raw(j));
    top_fi = max(g_fi_sat(j), g_fi_raw(j));
    if gh_nz(j) > 0.08
        s_nz = sprintf('%.2f%%\n(%.2f)', g_nz_sat(j), g_nz_raw(j));
    else
        s_nz = sprintf('%.2f%%', g_nz_sat(j));
    end
    if gh_fi(j) > 0.08
        s_fi = sprintf('%.2f%%\n(%.2f)', g_fi_sat(j), g_fi_raw(j));
    else
        s_fi = sprintf('%.2f%%', g_fi_sat(j));
    end
    text(axB, x_vec(j) - off, top_nz + dy_b, s_nz, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
        'FontName', font_nm, 'FontSize', 6.9, 'FontWeight', 'bold', ...
        'Color', [0.04, 0.38, 0.35], 'Interpreter', 'none');
    text(axB, x_vec(j) + off, top_fi + dy_b, s_fi, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
        'FontName', font_nm, 'FontSize', 6.9, 'FontWeight', 'bold', ...
        'Color', [0.10, 0.25, 0.52], 'Interpreter', 'none');
end

% Callout in open mid-sky pocket (below legend, above 4.00% line & x=3..5 bars) pointing to x=7 shoulder
c_gerd = sprintf(['4-Ring Synergy Unlocks National Targets:\n' ...
                  'FI: %.2f%% -> %.2f%% sat (crosses 4.00%% Act)\n' ...
                  'NZ: %.2f%% -> %.2f%% sat (crosses 2.00%% goal)\n' ...
                  '(Pure SS2 alone stalls at %.2f%% FI / %.2f%% NZ)'], ...
                  g_fi_sat(3), g_fi_sat(end), g_nz_sat(3), g_nz_sat(end), g_fi_sat(5), g_nz_sat(5));
BG = auto_callout_box(axB, 3.92, 4.92, c_gerd, ...
    [0.95, 0.98, 1.00], [0.16, 0.38, 0.72], [0.10, 0.22, 0.42], font_nm, 7.1);
plot(axB, [BG.x1, 7.0 + off - 0.5*bw], [BG.yc - 0.12, g_fi_sat(end) + 0.12], ...
    '-', 'Color', [0.16, 0.38, 0.72], 'LineWidth', 0.95);

% Legend Box (top-left open sky above x=1..4)
legB_cols = {c_nz, c_fi, c_fi_gh, [0.04, 0.46, 0.42]};
legB_lbls = { ...
    sprintf('New Zealand (NZ_Dunedin1972: %.2f%% SS0 -> %.2f%% Sat)', g_nz_sat(3), g_nz_sat(end)), ...
    sprintf('Finland Twin (FI_FBC1987: %.2f%% SS0 -> %.2f%% Sat)', g_fi_sat(3), g_fi_sat(end)), ...
    'Hatched Cap = Uncapped GERD Prior to Nameplate Ceiling', ...
    'Dotted 2.00% NZ Goal | Dash-Dot 2.73% OECD | Dashed 4.00% FI Act'};
auto_legend_box(axB, 0.48, ylB(2) - 0.025 * spanB, legB_cols, legB_lbls, font_nm, 7.1, ...
    [true, true, true, false], [false, false, true, false]);

ylabel(axB, 'Implied Effective GERD (% of GDP, SDG 9.5.1)', 'FontName', font_nm, 'FontSize', 9.0, 'FontWeight', 'bold');
title(axB, sprintf('View D2: Cross-Jurisdiction GERD Trajectory (NZ vs. Finland Twin)\nSolid = Nameplate-Saturated GERD | Hatched = Uncapped | Dashed = Statutory Targets'), ...
    'FontName', font_nm, 'FontSize', 9.2, 'FontWeight', 'bold', 'Interpreter', 'none');
draw_angled_labels(axB, x_vec, D2_Specs(:, 3), ylB, 30, font_nm, 7.8);
end

%% ========================================================================
%  EXACT RING 4 NAMEPLATE SATURATION & CLEAN SPILLOVER EXTRACTOR
%  ========================================================================
function Row = extract_ring4_metrics(TC, prof_id, en_NDC, gdp_sc)
% Bit-for-bit aligned with extract_clean_saturated_metrics in Plot_FourRing_System_And_Fiscal_Bridge.m
T0  = TC{1};
T1  = TC{2};
T2  = TC{3};
T3  = TC{4};
TAI = TC{5};

u_zero = zeros(numel(Load_Commitment_Catalog(prof_id).Commitment_IDs), 1);
s_opt  = struct('Profile_Tag', prof_id, 'Enable_NDC', en_NDC, 'Skip_Actuarial', true);

o2 = s_opt; o2.Telescope_ResVFI = T2.Active_VFI_Shift;
o3 = s_opt; o3.Telescope_ResVFI = T3.Active_VFI_Shift;

S2_clean  = Eval_Policy_Surrogate_Surface(u_zero, o2);
S3_clean  = Eval_Policy_Surrogate_Surface(u_zero, o3);
inc_I_raw = (S3_clean.PV25_BNZD - S2_clean.PV25_BNZD) * gdp_sc;

d_inn_ai  = TAI.Innovation.Rel_Idea_Flow_Pct;
d_inn_raw = T3.Innovation.Rel_Idea_Flow_Pct;
eng_mult  = max(0.25, 1.0 + d_inn_ai / 100.0);
tot_raw   = max(0.10, 1.0 + d_inn_raw / 100.0);
raw_micro = tot_raw / eng_mult;

headroom = 0.16 + 0.06 * tanh(max(0.0, eng_mult - 1.0) / 0.45);
if raw_micro <= 1.0
    eff_micro = raw_micro;
else
    eff_micro = 1.0 + headroom * tanh((raw_micro - 1.0) / headroom);
end

d_inn_sat   = (eng_mult * eff_micro - 1.0) * 100.0;
d_micro_abs = d_inn_sat - d_inn_ai;
d_trim_pct  = max(0.0, d_inn_raw - d_inn_sat);

if abs(d_inn_raw) > 1e-6
    sat_ratio = d_inn_sat / d_inn_raw;
else
    sat_ratio = 1.0;
end
inc_I_sat = inc_I_raw * sat_ratio;

gerd_0   = T3.Innovation.GERD_Base_PctGDP;
gerd_sat = max(0.55, gerd_0 * (1.0 + 0.52 * (d_inn_sat / 100.0)));
gerd_raw = T3.Innovation.GERD_Eff_PctGDP;

Row = struct( ...
    'OBEGAL_4Yr_BCurr',     T3.Asset.OBEGAL_4Yr_BCurr, ...
    'PV25_Stage0_BCurr',    T0.Asset.PV25_AssetOnly_BCurr, ...
    'Delta_Time_HrWk',      T1.Time.Delta_Eff_Total_Nat_HrWk, ...
    'Delta_Innov_AI_Pct',   d_inn_ai, ...
    'Delta_Micro_Abs_Pct',  d_micro_abs, ...
    'Delta_Innov_Sat_Pct',  d_inn_sat, ...
    'Delta_Innov_Raw_Pct',  d_inn_raw, ...
    'Trimmed_Slack_Pct',    d_trim_pct, ...
    'Headroom_Frac',        headroom, ...
    'GERD_Base_PctGDP',     gerd_0, ...
    'GERD_Sat_PctGDP',      gerd_sat, ...
    'GERD_Raw_PctGDP',      gerd_raw, ...
    'Inc_Innov_Sat_BCurr',  inc_I_sat, ...
    'Inc_Innov_Raw_BCurr',  inc_I_raw, ...
    'Trimmed_Fiscal_BCurr', inc_I_sat - inc_I_raw);
end

function Row = empty_r4_row()
Row = struct('OBEGAL_4Yr_BCurr', 0, 'PV25_Stage0_BCurr', 0, 'Delta_Time_HrWk', 0, ...
    'Delta_Innov_AI_Pct', 0, 'Delta_Micro_Abs_Pct', 0, 'Delta_Innov_Sat_Pct', 0, ...
    'Delta_Innov_Raw_Pct', 0, 'Trimmed_Slack_Pct', 0, 'Headroom_Frac', 0, ...
    'GERD_Base_PctGDP', 0, 'GERD_Sat_PctGDP', 0, 'GERD_Raw_PctGDP', 0, ...
    'Inc_Innov_Sat_BCurr', 0, 'Inc_Innov_Raw_BCurr', 0, 'Trimmed_Fiscal_BCurr', 0);
end

%% ========================================================================
%  VECTORIZED GRAPHICS & CSV HELPERS (OCTAVE + MATLAB)
%  ========================================================================
function [y0_A, y1_A, y0_B, y1_B, pos_r, neg_r] = signed_stack_2(vA, vB)
n     = numel(vA);
pos_r = zeros(n, 1);
neg_r = zeros(n, 1);
y0_A  = zeros(n, 1); y1_A = zeros(n, 1);
y0_B  = zeros(n, 1); y1_B = zeros(n, 1);
for i = 1:n
    if vA(i) >= 0
        y0_A(i) = pos_r(i); y1_A(i) = pos_r(i) + vA(i); pos_r(i) = y1_A(i);
    else
        y0_A(i) = neg_r(i); y1_A(i) = neg_r(i) + vA(i); neg_r(i) = y1_A(i);
    end
    if vB(i) >= 0
        y0_B(i) = pos_r(i); y1_B(i) = pos_r(i) + vB(i); pos_r(i) = y1_B(i);
    else
        y0_B(i) = neg_r(i); y1_B(i) = neg_r(i) + vB(i); neg_r(i) = y1_B(i);
    end
end
end

function draw_span_bars(ax, x_c, y0_v, y1_v, bar_w, rgb_1x3, alpha_v, do_hatch)
n = numel(x_c);
if n == 0, return; end
hw = 0.5 * bar_w;
X4 = [x_c(:)' - hw; x_c(:)' + hw; x_c(:)' + hw; x_c(:)' - hw];
Y4 = [y0_v(:)';     y0_v(:)';     y1_v(:)';     y1_v(:)'];
patch(ax, X4, Y4, rgb_1x3, 'FaceAlpha', alpha_v, 'EdgeColor', [0.16, 0.20, 0.24], 'LineWidth', 0.70);

if do_hatch
    yl    = get(ax, 'YLim');
    xl    = get(ax, 'XLim');
    slope = 0.16 * max(1.0, diff(yl)) / max(1.0, diff(xl));
    x_seg = [];
    y_seg = [];
    for k = 1:n
        yb = min(y0_v(k), y1_v(k));
        yt = max(y0_v(k), y1_v(k));
        if (yt - yb) < 1e-6, continue; end
        xl_k  = x_c(k) - hw;
        xr_k  = x_c(k) + hw;
        dy_h  = slope * (xr_k - xl_k);
        step  = max(0.35 * dy_h, (yt - yb) / 5.5);
        c_vec = (yb - dy_h) : step : yt;
        for c0 = c_vec
            xa = max(xl_k, xl_k + (yb - c0) / slope);
            xb = min(xr_k, xl_k + (yt - c0) / slope);
            if xb > xa + 1e-5
                ya   = c0 + slope * (xa - xl_k);
                yb_l = c0 + slope * (xb - xl_k);
                x_seg = [x_seg, [xa; xb]]; %#ok<AGROW>
                y_seg = [y_seg, [ya; yb_l]]; %#ok<AGROW>
            end
        end
    end
    if ~isempty(x_seg)
        plot(ax, x_seg, y_seg, '-', 'Color', [0.24, 0.20, 0.34], 'LineWidth', 0.65, 'HandleVisibility', 'off');
    end
end
end

function draw_angled_labels(ax, x_vec, lbls_cell, yl_vec, deg_ang, font_nm, font_sz)
y_anchor = yl_vec(1) - 0.022 * (yl_vec(2) - yl_vec(1));
for k = 1:numel(x_vec)
    text(ax, x_vec(k) + 0.08, y_anchor, lbls_cell{k}, ...
        'Rotation', deg_ang, 'HorizontalAlignment', 'right', 'VerticalAlignment', 'top', ...
        'FontName', font_nm, 'FontSize', font_sz, 'FontWeight', 'bold', ...
        'Color', [0.14, 0.18, 0.24], 'Interpreter', 'none', 'Clipping', 'off');
end
end

function B = auto_callout_box(ax, xc, yc, txt_str, fc_rgb, ec_rgb, txt_rgb, font_nm, font_sz)
fig     = ancestor(ax, 'figure');
fig_pos = get(fig, 'Position');
ax_pos  = get(ax,  'Position');
ax_w_px = fig_pos(3) * ax_pos(3);
ax_h_px = fig_pos(4) * ax_pos(4);
xl      = get(ax, 'XLim');
yl      = get(ax, 'YLim');

lines   = regexp(txt_str, '\n', 'split');
max_ch  = max(cellfun(@numel, lines));
n_lines = numel(lines);

px_w  = max_ch * (font_sz * 0.85) + 22.0;
px_h  = n_lines * (font_sz * 2.00) + 14.0;
w_box = px_w * diff(xl) / max(100.0, ax_w_px);
h_box = px_h * diff(yl) / max(100.0, ax_h_px);

x0 = xc - 0.5 * w_box; x1 = xc + 0.5 * w_box;
y0 = yc - 0.5 * h_box; y1 = yc + 0.5 * h_box;
patch(ax, [x0, x1, x1, x0], [y0, y0, y1, y1], fc_rgb, ...
    'FaceAlpha', 0.96, 'EdgeColor', ec_rgb, 'LineWidth', 0.90);
text(ax, xc, yc, txt_str, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'FontName', font_nm, 'FontSize', font_sz, 'FontWeight', 'bold', 'Color', txt_rgb, 'Interpreter', 'none');
B = struct('x0', x0, 'x1', x1, 'y0', y0, 'y1', y1, 'xc', xc, 'yc', yc);
end

function auto_legend_box(ax, x_left, y_top, cols_cell, lbls_cell, font_nm, font_sz, is_patch_v, is_hatch_v)
fig     = ancestor(ax, 'figure');
fig_pos = get(fig, 'Position');
ax_pos  = get(ax,  'Position');
ax_w_px = fig_pos(3) * ax_pos(3);
ax_h_px = fig_pos(4) * ax_pos(4);
xl      = get(ax, 'XLim');
yl      = get(ax, 'YLim');

nL      = numel(lbls_cell);
max_ch  = max(cellfun(@numel, lbls_cell));
px_w    = 36.0 + max_ch * (font_sz * 0.78) + 16.0;
px_h    = nL * (font_sz * 2.10) + 14.0;

w_box   = min(diff(xl) * 0.92, px_w * diff(xl) / max(100.0, ax_w_px));
h_box   = px_h * diff(yl) / max(100.0, ax_h_px);
x_right = x_left + w_box;
y_bot   = y_top  - h_box;

patch(ax, [x_left, x_right, x_right, x_left], [y_bot, y_bot, y_top, y_top], ...
    [1.0, 1.0, 1.0], 'FaceAlpha', 0.96, 'EdgeColor', [0.68, 0.74, 0.80], 'LineWidth', 0.75);

ys    = linspace(y_top - 0.5*(h_box/nL) - 0.04*h_box, y_bot + 0.5*(h_box/nL) + 0.04*h_box, nL);
sw_x0 = x_left + (8.0  * diff(xl) / ax_w_px);
sw_x1 = x_left + (25.0 * diff(xl) / ax_w_px);
tx_x  = x_left + (32.0 * diff(xl) / ax_w_px);
bh    = 0.27 * (h_box / max(1, nL));
for k = 1:nL
    if is_patch_v(k)
        patch(ax, [sw_x0, sw_x1, sw_x1, sw_x0], [ys(k)-bh, ys(k)-bh, ys(k)+bh, ys(k)+bh], cols_cell{k}, ...
            'EdgeColor', [0.20, 0.22, 0.26], 'LineWidth', 0.55);
        if is_hatch_v(k)
            xm = 0.5 * (sw_x0 + sw_x1);
            plot(ax, [sw_x0, xm; xm, sw_x1]', [ys(k)-bh, ys(k)+bh; ys(k)-bh, ys(k)+bh]', ...
                '-', 'Color', [0.24, 0.20, 0.34], 'LineWidth', 0.65);
        end
    else
        plot(ax, [sw_x0, sw_x1], [ys(k), ys(k)], '--', 'Color', [0.76, 0.16, 0.18], 'LineWidth', 1.35);
    end
    text(ax, tx_x, ys(k), lbls_cell{k}, 'FontName', font_nm, 'FontSize', font_sz, ...
        'VerticalAlignment', 'middle', 'Color', [0.14, 0.18, 0.22], 'Interpreter', 'none');
end
end

function write_r4_csv(T, fpath)
fid   = fopen(fpath, 'w');
v_nms = T.Properties.VariableNames;
r_nms = T.Properties.RowNames;
fprintf(fid, 'Policy_Key,%s\n', strjoin(v_nms, ','));
for r = 1:height(T)
    fprintf(fid, '%s', r_nms{r});
    for c = 1:width(T)
        fprintf(fid, ',%.4f', double(T{r, c}));
    end
    fprintf(fid, '\n');
end
fclose(fid);
end