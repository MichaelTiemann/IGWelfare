function Out = Plot_FourRing_Nature_And_Telemetry(Params, Opts)
%% PLOT_FOURRING_NATURE_AND_TELEMETRY
% File: plots/Plot_FourRing_Nature_And_Telemetry.m
% Standalone 2-Panel Companion to Document 2T Section T7.3C (Ring 3 Thick Nature):
%   - Panel A (Left  — View C1):
%       Epistemic Sensor Darkening, Regional Swimmable-Water Breaches, & Doc 1F
%       Telemetry Triggers — eliminates twin-bar redundancy on intact-sensor
%       policies while splitting darkened cuts (-C31, Coalition 2026) into
%       Official Reported Degradation (Amber) vs. Unmonitored Loss (Crimson Hatch).
%   - Panel B (Right — View C2):
%       Simon Upton (PCE) / LUKE Thin-Carbon Monoculture Warning vs. Two-Tone
%       4-Dimension UN SEEA-EA Restoration [Biodiversity, Water_Sponge, Canopy, Soil],
%       separating Direct Statutory Action (dE_Lin, Dark Base) from Ecological
%       Percolation + Citizen Tiakitanga / Talkoot Co-Production (H_NN + H_TN, Bright Cap).

if nargin < 1 || isempty(Params)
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

DataSpec  = Load_Empirical_Profile(Params.Profile_ID);
AnchorTag = Params.Calibration_Anchor;
en_NDC    = isfield(Opts, 'Enable_NDC') && logical(Opts.Enable_NDC);
is_fi     = strncmpi(Params.Profile_ID, 'FI', 2);

w_pop    = Params.Pop_Weights_4(:) / sum(Params.Pop_Weights_4);
swim_flr = DataSpec.Nature_Ledger_Baseline.Swimmable_Water_Floor;

% Two-mask bordered batch: [1] Full [A,T,N,I] (includes H_TN), [2] Pure [A,N] (H_TN = 0)
masks_2x3 = [true, true, true; false, true, false];
fb_2x1    = [false; false];
b_opt     = struct('Enable_NDC', en_NDC, 'RingMasks_Kx3', masks_2x3, 'FeedbackFlags_Kx1', fb_2x1);

if is_fi
    tel_nm  = 'SYKE/Luke';
    sink_nm = 'Helmi Sinks';
    cyc_nm  = 'Baana Cycle';
    pce_lbl = sprintf('LUKE Warning:\nDrained Peat Spruce\n(Timber-Only Ref)');
    pce_4d  = [-4.20, -5.10, +9.80, -2.40];
else
    tel_nm  = 'NIWA';
    sink_nm = 'CERF Native Sinks';
    cyc_nm  = 'Paneke';
    pce_lbl = sprintf('PCE Warning:\nThin Pine Carbon\n(Monoculture Ref)');
    pce_4d  = [-3.80, -4.60, +11.20, +1.50];
end

%% 1. Evaluate View C1 Regimes & Downward Mirrors (Sensor Darkening + Water Floors)
C1_Specs = { ...
    'Telemetry_Mirror',    'niwa_restore', ...
        sprintf('%s Telemetry\nOpen (+C31) / Cut (-C31)', tel_nm); ...
    'CERF_Sinks_C51p',     '+c51', ...
        sprintf('%s\n(+C51 Alone)', sink_nm); ...
    'Telemetry_CERF_Pair', {'+c31', '+c51'}, ...
        sprintf('%s + CERF Pair\n(+C31 + C51 Percolation)', tel_nm); ...
    'Cycleways_Mirror',    'paneke_poneke', ...
        sprintf('Cycleways Mirror\n%s (+C32) / Cut (-C32)', cyc_nm); ...
    'Coalition_2026',      'coalition_2026', ...
        sprintf('Coalition 2026\n(Enacted Cuts Incl. -C31)'); ...
    'SS2_Full_Stewardship', {'ss2_clean_base', '+c29', '+c31', '+c32', '+c51'}, ...
        sprintf('SS2 + Stewardship\n(Full Compact)')};

nC1    = size(C1_Specs, 1);
C1_Row = repmat(empty_c1_row(), nC1, 1);
for i = 1:nC1
    TC = Project_FourRing_Telescope(Params, C1_Specs{i, 2}, b_opt);
    C1_Row(i) = extract_c1_nature_metrics(TC{1}, w_pop, swim_flr);
end

TC_Cut31 = Project_FourRing_Telescope(Params, 'niwa_restructuring', b_opt);
TC_Cut32 = Project_FourRing_Telescope(Params, 'cycleway_cuts', b_opt);
Mir_C31  = extract_c1_nature_metrics(TC_Cut31{1}, w_pop, swim_flr);
Mir_C32  = extract_c1_nature_metrics(TC_Cut32{1}, w_pop, swim_flr);

%% 2. Evaluate View C2 Exact 4D SEEA Decomposition (dE_Lin vs H_NN + H_TN)
atom_bills = {'+c29','+c31','+c32','+c51','+c71','+c72','+c73','+c74','+c75','+c76','+c77','+c78'};
Atom_Map   = struct();
for k = 1:numel(atom_bills)
    bk   = atom_bills{k};
    TC_k = Project_FourRing_Telescope(Params, bk, b_opt);
    Atom_Map.(sprintf('b_%s', strrep(bk, '+', ''))) = extract_4d_pp(TC_k{2}, w_pop);
end

C2_Specs = { ...
    'NIWA_Open_C31p',       {'+c31'}, ...
        sprintf('%s Open\n(+C31 Telemetry)', tel_nm); ...
    'Paneke_Poneke_C32p',   {'+c32'}, ...
        sprintf('%s\n(+C32 Urban)', cyc_nm); ...
    'CERF_Sinks_C51p',      {'+c51'}, ...
        sprintf('%s\n(+C51 Catchments)', sink_nm); ...
    'NIWA_CERF_Pair',       {'+c31', '+c51'}, ...
        sprintf('%s + CERF\n(+C31 + C51)', tel_nm); ...
    'Pure_SS2_Compact',     {'+c71','+c72','+c73','+c74','+c75','+c76','+c77','+c78'}, ...
        sprintf('Pure SS2 Compact\n(+C71..78 Alone)'); ...
    'SS2_Full_Stewardship', {'+c71','+c72','+c73','+c74','+c75','+c76','+c77','+c78','+c29','+c31','+c32','+c51'}, ...
        sprintf('SS2 + Stewardship\n(Full Compact)')};

nPol2    = size(C2_Specs, 1);
nC2      = nPol2 + 1;
Tot_4D   = zeros(nC2, 4);
Lin_4D   = zeros(nC2, 4);
CoP_4D   = zeros(nC2, 4);
Comp_pp  = zeros(nC2, 1);
CoSh_Pct = zeros(nC2, 1);
wt_seea  = [0.30; 0.30; 0.22; 0.18];

Tot_4D(1, :) = pce_4d;
Lin_4D(1, :) = pce_4d;
Comp_pp(1)   = pce_4d * wt_seea;

for i = 1:nPol2
    blist = C2_Specs{i, 2};
    TC_i  = Project_FourRing_Telescope(Params, blist, b_opt);
    d_tot = extract_4d_pp(TC_i{1}, w_pop);
    d_lin = zeros(1, 4);
    for b = 1:numel(blist)
        d_lin = d_lin + Atom_Map.(sprintf('b_%s', strrep(blist{b}, '+', '')));
    end
    d_lin_c = min(max(0.0, d_lin), max(0.0, d_tot));
    d_cop_c = max(0.0, d_tot - d_lin_c);

    rix            = i + 1;
    Tot_4D(rix, :) = d_tot;
    Lin_4D(rix, :) = d_lin_c;
    CoP_4D(rix, :) = d_cop_c;
    Comp_pp(rix)   = 100.0 * TC_i{1}.Nature.Delta_Composite_Nat;
    CoSh_Pct(rix)  = 100.0 * (d_cop_c * wt_seea) / max(1e-6, Comp_pp(rix));
end

C2_Labels = [{pce_lbl}; C2_Specs(:, 3)];
C2_Keys   = [{'Thin_Carbon_Monoculture_Ref'}; C2_Specs(:, 1)];

%% 3. Export Reproducible CSV Ledgers
C1_Keys = [C1_Specs(:, 1); {'Telemetry_Cut_C31m'}; {'Cycleway_Cut_C32m'}];
All_C1  = [C1_Row; Mir_C31; Mir_C32];
M_C1    = [vertcat(All_C1.True_Comp_pp), vertcat(All_C1.Rep_Comp_pp), vertcat(All_C1.Blind_Gap_pp), ...
           vertcat(All_C1.Sigma_Obs_Pct), vertcat(All_C1.Breach_True_Cnt), vertcat(All_C1.Breach_Rep_Cnt)];
V_C1    = {'True_SEEA_pp','Reported_SEEA_pp','Unmonitored_BlindGap_pp', ...
           'Sigma_Obs_Shift_Pct','Reg_WaterBreach_True_of4','Reg_WaterBreach_Rep_of4'};
T_C1    = array2table(M_C1, 'RowNames', C1_Keys, 'VariableNames', V_C1);

M_C2    = [Tot_4D, Lin_4D, CoP_4D, Comp_pp, CoSh_Pct];
V_C2    = {'Tot_Biodiv_pp','Tot_Water_pp','Tot_Canopy_pp','Tot_Soil_pp', ...
           'Lin_Biodiv_pp','Lin_Water_pp','Lin_Canopy_pp','Lin_Soil_pp', ...
           'CoProd_Biodiv_pp','CoProd_Water_pp','CoProd_Canopy_pp','CoProd_Soil_pp', ...
           'Composite_SEEA_pp','CoProduction_Share_Pct'};
T_C2    = array2table(M_C2, 'RowNames', C2_Keys, 'VariableNames', V_C2);

csv_c1 = fullfile(OutputDir, sprintf('Table_Doc2T_Ring3_Telemetry_Blindness_%s.csv', AnchorTag));
csv_c2 = fullfile(OutputDir, sprintf('Table_Doc2T_Ring3_SEEA_4D_Anatomy_%s.csv', AnchorTag));
write_mat_csv(csv_c1, 'Policy_Key', C1_Keys, V_C1, M_C1);
write_mat_csv(csv_c2, 'Portfolio_Key', C2_Keys, V_C2, M_C2);

png_path     = fullfile(OutputDir, sprintf('Fig_Doc2T_Ring3_Nature_And_Telemetry_%s.png', AnchorTag));
compute_only = isfield(Opts, 'ComputeOnly') && logical(Opts.ComputeOnly);
if compute_only
    Out = struct('Table_Telemetry', T_C1, 'Table_4D', T_C2, 'C1', C1_Row, ...
                 'Mirror_C31', Mir_C31, 'Mirror_C32', Mir_C32, ...
                 'FigurePNG', png_path, 'CSVTelemetry', csv_c1, 'CSV4D', csv_c2);
    return;
end

%% 4. Render 2-Panel Ring 3 Deep-Dive Figure
vis_m   = IGW_UI_Style('headless_vis');
font_nm = 'Helvetica';
fig     = figure('Visible', vis_m, 'Color', 'w', ...
    'Units', 'pixels', 'Position', [28, 32, 1860, 960], ...
    'PaperUnits', 'inches', 'PaperSize', [18.6, 9.6], 'PaperPosition', [0, 0, 18.6, 9.6]);

c_true  = [0.08, 0.56, 0.41];
c_rep   = [0.85, 0.51, 0.09];
c_blind = [0.79, 0.16, 0.16];
c_pink  = [1.00, 0.89, 0.89];

ax_hdr = axes('Parent', fig, 'Position', [0.03, 0.918, 0.94, 0.068], 'Visible', 'off');
text(ax_hdr, 0.50, 0.68, ...
    sprintf('Ring 3 [Thick Nature] Deep-Dive: Sensor-Darkening Blindness, Regional Water Floors & 4D SEEA Anatomy (%s)', Params.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', font_nm, 'FontSize', 13.2, 'FontWeight', 'bold', ...
    'Color', [0.09, 0.14, 0.20], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.14, ...
    'Unites Document 1F Telemetry Verification, 4-Region Swimmable-Water Thresholds, & Simon Upton (PCE) Thin-Carbon vs. Thick-Landscape Audit', ...
    'HorizontalAlignment', 'center', 'FontName', font_nm, 'FontSize', 9.0, ...
    'Color', [0.30, 0.36, 0.44], 'Interpreter', 'none');

% =========================================================================
% PANEL A (LEFT — VIEW C1): SENSOR DARKENING & REGIONAL WATER BREACHES
% =========================================================================
ax1 = axes('Parent', fig, 'Position', [0.055, 0.185, 0.425, 0.635]);
hold(ax1, 'on'); box(ax1, 'on'); grid(ax1, 'on');

x1     = (1:nC1)';
w1     = 0.50;
tv_c1  = vertcat(C1_Row.True_Comp_pp);
rv_c1  = vertcat(C1_Row.Rep_Comp_pp);
bt_c1  = vertcat(C1_Row.Breach_True_Cnt);
top_c1 = max([tv_c1; 28.0]);
bot_c1 = min([tv_c1; Mir_C31.True_Comp_pp; -18.0]);
yl1    = [min(-35.0, bot_c1 * 1.42), max(43.5, top_c1 * 1.38)];
set(ax1, 'XLim', [0.35, nC1 + 0.65], 'YLim', yl1, 'XTick', x1, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.1);

pos_idx = find(tv_c1 >= 0);
draw_span_bars(ax1, x1(pos_idx), zeros(numel(pos_idx), 1), tv_c1(pos_idx), w1, c_true, [0.12, 0.16, 0.20], 0.92, false);

neg_idx = find(tv_c1 < 0);
for ii = 1:numel(neg_idx)
    k = neg_idx(ii);
    draw_span_bars(ax1, x1(k), 0.0, rv_c1(k), w1, c_rep, [0.12, 0.16, 0.20], 0.92, false);
    if abs(tv_c1(k) - rv_c1(k)) > 0.05
        draw_span_bars(ax1, x1(k), rv_c1(k), tv_c1(k), w1, c_pink, c_blind, 0.96, true);
    end
end

draw_span_bars(ax1, 1.0, 0.0, Mir_C31.Rep_Comp_pp, w1, c_rep, [0.12, 0.16, 0.20], 0.90, false);
draw_span_bars(ax1, 1.0, Mir_C31.Rep_Comp_pp, Mir_C31.True_Comp_pp, w1, c_pink, c_blind, 0.96, true);
draw_span_bars(ax1, 4.0, 0.0, Mir_C32.True_Comp_pp, w1, c_true, [0.12, 0.16, 0.20], 0.45, true);
plot(ax1, [0.35, nC1 + 0.65], [0, 0], 'k-', 'LineWidth', 1.15);

dy1 = 0.016 * (yl1(2) - yl1(1));
for i = 1:nC1
    if tv_c1(i) >= 0
        text(ax1, x1(i), tv_c1(i) + dy1, sprintf('%+.1f pp\n[%d/4 Reg Breach]', tv_c1(i), bt_c1(i)), ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
            'FontName', font_nm, 'FontSize', 7.1, 'FontWeight', 'bold', 'Color', [0.05, 0.30, 0.21], 'Interpreter', 'none');
    else
        text(ax1, x1(i), tv_c1(i) - dy1, ...
            sprintf('True: %.1f pp (%d/4 Breach)\n[Rep: %.1f pp | %+.0f%% Noise]', ...
            tv_c1(i), bt_c1(i), rv_c1(i), C1_Row(i).Sigma_Obs_Pct), ...
            'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
            'FontName', font_nm, 'FontSize', 7.0, 'FontWeight', 'bold', 'Color', [0.54, 0.08, 0.08], 'Interpreter', 'none');
    end
end

text(ax1, 1.0, Mir_C31.True_Comp_pp - dy1, ...
    sprintf('%.1f pp (-C31 Cut)\n%d/4 Breach (Rep: %d/4)', ...
    Mir_C31.True_Comp_pp, Mir_C31.Breach_True_Cnt, Mir_C31.Breach_Rep_Cnt), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
    'FontName', font_nm, 'FontSize', 6.9, 'FontWeight', 'bold', 'Color', [0.54, 0.08, 0.08], 'Interpreter', 'none');
text(ax1, 4.0, Mir_C32.True_Comp_pp - dy1, sprintf('%.1f pp (-C32)\n[Sensors Intact]', Mir_C32.True_Comp_pp), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
    'FontName', font_nm, 'FontSize', 6.9, 'FontWeight', 'bold', 'Color', [0.14, 0.18, 0.24], 'Interpreter', 'none');

draw_angled_labels(ax1, x1, C1_Specs(:, 3), yl1, 28, font_nm, 7.6);
ylabel(ax1, 'UN SEEA-EA Ecosystem Condition Shift (pp on [0, 100])', ...
    'FontName', font_nm, 'FontSize', 8.9, 'FontWeight', 'bold');
title(ax1, sprintf('A. Epistemic Sensor Darkening, Regional Water Breaches & Doc 1F Triggers\nSplits Reported vs. Unmonitored Loss & Tracks 4-Region Swimmable-Water Floors'), ...
    'FontName', font_nm, 'FontSize', 9.5, 'FontWeight', 'bold', 'Interpreter', 'none');

perc_wedge = tv_c1(3) - (tv_c1(1) + tv_c1(2));
bC1 = auto_callout_box(ax1, 2.65, yl1(2) * 0.66, ...
    sprintf('%s + CERF Percolation (%+.1f pp Wedge):\n%+.1f pp (+C31) + %+.1f pp (+C51) -> %+.1f pp\nLifts %d/4 regions into swimmable compliance', ...
    tel_nm, perc_wedge, tv_c1(1), tv_c1(2), tv_c1(3), 4 - bt_c1(3)), ...
    [0.95, 1.00, 0.97], c_true, [0.05, 0.30, 0.21], font_nm, 6.9);
plot(ax1, [2.85, 3.0], [bC1.y0, tv_c1(3) + 4.4], '-', 'Color', c_true, 'LineWidth', 0.95);

bC2 = auto_callout_box(ax1, 2.50, yl1(1) * 0.68, ...
    sprintf('Doc 1F Trigger Failure & Green-Finance Unraveling:\n  %+.0f%% to %+.0f%% sensor noise misses Amber river breaches\n  until Red flood/nitrate cliff (%.1f pp unmonitored gap)\n  High Sigma_obs freezes private catchment co-investment', ...
    Mir_C31.Sigma_Obs_Pct, C1_Row(5).Sigma_Obs_Pct, abs(C1_Row(5).Blind_Gap_pp)), ...
    [1.00, 0.96, 0.96], c_blind, [0.48, 0.08, 0.08], font_nm, 6.8);
plot(ax1, [bC2.x1, 5.0 - 0.5*w1 - 0.04], [bC2.yc, 0.5*(rv_c1(5) + tv_c1(5))], '-', 'Color', c_blind, 'LineWidth', 0.95);

auto_legend_box(ax1, 0.46, yl1(2) * 0.975, {c_true, c_rep, c_pink}, { ...
    sprintf('Verified SEEA Shift (Telemetry Intact / Upgraded; %.0f%% Noise w/ +C31)', C1_Row(1).Sigma_Obs_Pct), ...
    sprintf('Official Reported Degradation Under Darkened Telemetry (%+.0f%% to %+.0f%% Noise)', Mir_C31.Sigma_Obs_Pct, C1_Row(5).Sigma_Obs_Pct), ...
    'Unmonitored Ecological Loss ("False-Green" Gap; Delays Doc 1F Amber Triggers)'}, ...
    {[0.16,0.20,0.24], [0.16,0.20,0.24], c_blind}, [false, false, true], font_nm, 6.8);

% =========================================================================
% PANEL B (RIGHT — VIEW C2): PCE THIN-CARBON VS TWO-TONE 4D SEEA ANATOMY
% =========================================================================
ax2 = axes('Parent', fig, 'Position', [0.545, 0.185, 0.425, 0.635]);
hold(ax2, 'on'); box(ax2, 'on'); grid(ax2, 'on');

x2     = (1:nC2)';
offs4  = [-0.27, -0.09, 0.09, 0.27];
bw4    = 0.162;
max_4d = max([Tot_4D(:); 32.0]);
min_4d = min([Tot_4D(:); -5.5]);
yl2    = [min(-9.0, min_4d * 1.68), max(47.5, max_4d * 1.35)];
set(ax2, 'XLim', [0.35, nC2 + 0.65], 'YLim', yl2, 'XTick', x2, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.1);

patch(ax2, [0.42, 1.50, 1.50, 0.42], [yl2(1)+0.2, yl2(1)+0.2, yl2(2)-0.2, yl2(2)-0.2], ...
    [1.00, 0.985, 0.93], 'FaceAlpha', 0.85, 'EdgeColor', 'none');
plot(ax2, [1.50, 1.50], yl2, '-.', 'Color', [0.71, 0.33, 0.04], 'LineWidth', 1.05);

c_dark  = {[0.08, 0.33, 0.18], [0.01, 0.41, 0.63], [0.30, 0.49, 0.06], [0.57, 0.25, 0.05]};
c_light = {[0.29, 0.87, 0.50], [0.49, 0.83, 0.99], [0.75, 0.95, 0.39], [0.99, 0.83, 0.30]};

for d = 1:4
    xp = x2 + offs4(d);
    lv = Lin_4D(:, d);
    cv = CoP_4D(:, d);
    draw_span_bars(ax2, xp, zeros(nC2, 1), lv, bw4, c_dark{d}, [0.14, 0.18, 0.22], 0.94, false);
    pos_c = find(cv > 0.04);
    if ~isempty(pos_c)
        draw_span_bars(ax2, xp(pos_c), lv(pos_c), lv(pos_c) + cv(pos_c), bw4, c_light{d}, [0.14, 0.18, 0.22], 0.94, false);
    end
end

plot(ax2, [0.35, nC2 + 0.65], [0, 0], 'k-', 'LineWidth', 1.15);
draw_angled_labels(ax2, x2, C2_Labels, yl2, 28, font_nm, 7.5);
ylabel(ax2, '4D SEEA Sub-Account Shift (pp on [0, 100])', ...
    'FontName', font_nm, 'FontSize', 8.9, 'FontWeight', 'bold');
title(ax2, sprintf('B. PCE Thin-Carbon Audit vs. Two-Tone 4D SEEA Restoration\nDark Base = Direct Statute (dE_Lin) | Bright Cap = Percolation & Tiakitanga (H_NN + H_TN)'), ...
    'FontName', font_nm, 'FontSize', 9.5, 'FontWeight', 'bold', 'Interpreter', 'none');

if is_fi
    pce_txt = sprintf('LUKE Peatland Critique:\nDrained spruce lifts Canopy (%+.1fpp)\nwhile ditch runoff degrades Water\n(%.1fpp) & Biodiversity (%.1fpp)', ...
        pce_4d(3), pce_4d(2), pce_4d(1));
else
    pce_txt = sprintf('Simon Upton (PCE) Critique:\nThin carbon monoculture lifts Canopy\n(%+.1fpp) while slash & runoff degrade\nWater (%.1fpp) & Biodiversity (%.1fpp)', ...
        pce_4d(3), pce_4d(2), pce_4d(1));
end
bPCE = auto_callout_box(ax2, 2.15, yl2(2) * 0.53, pce_txt, ...
    [1.00, 0.98, 0.92], [0.71, 0.33, 0.04], [0.45, 0.20, 0.03], font_nm, 6.8);
plot(ax2, [1.55, 1.0 + offs4(2)], [bPCE.y0, pce_4d(2) - 0.3], '-', 'Color', [0.71, 0.33, 0.04], 'LineWidth', 0.95);

bUrb = auto_callout_box(ax2, 3.15, yl2(2) * 0.31, ...
    sprintf('Urban Trim-Tab (+C32):\nCanopy (%+.1fpp) & Sponge (%+.1fpp)\nvia street swales; Soil %+.1fpp', ...
    Tot_4D(3, 3), Tot_4D(3, 2), Tot_4D(3, 4)), ...
    [0.97, 1.00, 0.92], c_dark{3}, [0.20, 0.33, 0.04], font_nm, 6.8);
plot(ax2, [3.10, 3.0 + offs4(3)], [bUrb.y0, Tot_4D(3, 3) + 0.4], '-', 'Color', c_dark{3}, 'LineWidth', 0.90);

bCoP = auto_callout_box(ax2, 5.25, yl2(2) * 0.70, ...
    sprintf('%.0f%% Non-State Co-Production:\nBright upper caps show H_NN\ntrophic percolation + citizen\ntiakitanga (H_TN) doubling\nthe Crown cheque (%+.1fpp)', ...
    CoSh_Pct(end), Comp_pp(end)), ...
    [0.95, 1.00, 0.96], c_dark{1}, [0.06, 0.28, 0.14], font_nm, 6.8);
plot(ax2, [bCoP.x1, 7.0 + offs4(1) - 0.06], [bCoP.yc, 0.5*(Lin_4D(end, 1) + Tot_4D(end, 1))], ...
    '-', 'Color', c_dark{1}, 'LineWidth', 0.95);

lgd2_cols = [c_dark, {[0.82, 0.97, 0.62]}];
lgd2_ec   = repmat({[0.16, 0.20, 0.24]}, 1, 5);
auto_legend_box(ax2, 0.46, yl2(2) * 0.975, lgd2_cols, { ...
    'Biodiversity & Native Trophic Webs (wt 30%)', ...
    'Freshwater & Flood Sponge (wt 30%, Swimmable Floor)', ...
    'Canopy & Urban/Riparian Shade (wt 22%)', ...
    'Soil Carbon & Catchment Slope Stability (wt 18%)', ...
    'Bright Upper Cap = Ecological Percolation (H_NN) + Citizen Tiakitanga (H_TN)'}, ...
    lgd2_ec, false(1, 5), font_nm, 6.7);

IGW_UI_Style('export_png', fig, png_path, 220);
if strcmpi(vis_m, 'off'), close(fig); end

Out = struct('Table_Telemetry', T_C1, 'Table_4D', T_C2, 'C1', C1_Row, ...
             'Mirror_C31', Mir_C31, 'Mirror_C32', Mir_C32, ...
             'FigurePNG', png_path, 'CSVTelemetry', csv_c1, 'CSV4D', csv_c2);
end

%% ========================================================================
%  EXACT BORDERED NATURE & SENSOR-DARKENING METRIC EXTRACTORS
%  ========================================================================
function R = extract_c1_nature_metrics(Tele, w_pop, swim_flr)
E0_Rx4  = Tele.State_SS0.Nature.E_True_Rx4;
E1_Rx4  = Tele.State_Policy.Nature.E_True_Rx4;
dE_Rx4  = E1_Rx4 - E0_Rx4;
sig_pct = Tele.Nature.Sigma_Obs_Rel_Pct;

ell = log(max(1e-6, 1.0 + sig_pct / 100.0));
if ell <= 1e-9
    dark_sc = 0.0;
elseif ell <= 0.55 + 1e-9
    if ell > 0.20
        dark_sc = (0.48 / 0.55) * ell;
    else
        dark_sc = (0.12 / 0.15) * ell;
    end
else
    dark_sc = min(0.65, 0.48 + (0.12 / 0.15) * (ell - 0.55));
end

dE_Rep_Rx4 = dE_Rx4 .* (1.0 - dark_sc .* double(dE_Rx4 < 0));
E1_Rep_Rx4 = E0_Rx4 + dE_Rep_Rx4;
wt_seea    = [0.30; 0.30; 0.22; 0.18];

true_pp = 100.0 * ((w_pop' * dE_Rx4) * wt_seea);
rep_pp  = 100.0 * ((w_pop' * dE_Rep_Rx4) * wt_seea);

R = struct( ...
    'True_Comp_pp',    true_pp, ...
    'Rep_Comp_pp',     rep_pp, ...
    'Blind_Gap_pp',    rep_pp - true_pp, ...
    'Sigma_Obs_Pct',   sig_pct, ...
    'Breach_True_Cnt', sum(double(Tele.Nature.Water_Below_Swimmable_Reg(:))), ...
    'Breach_Rep_Cnt',  sum(double(E1_Rep_Rx4(:, 2) < swim_flr)));
end

function d4_1x4 = extract_4d_pp(Tele, w_pop)
dE_Rx4 = Tele.State_Policy.Nature.E_True_Rx4 - Tele.State_SS0.Nature.E_True_Rx4;
d4_1x4 = 100.0 * (w_pop(:)' * dE_Rx4);
end

function R = empty_c1_row()
R = struct('True_Comp_pp', 0, 'Rep_Comp_pp', 0, 'Blind_Gap_pp', 0, ...
           'Sigma_Obs_Pct', 0, 'Breach_True_Cnt', 0, 'Breach_Rep_Cnt', 0);
end

%% ========================================================================
%  VECTORIZED GRAPHICS & AUTO-BOX HELPERS (OCTAVE FLTK + MATLAB HG2)
%  ========================================================================
function draw_span_bars(ax, x_c, y0_v, y1_v, bar_w, fc_rgb, ec_rgb, alpha_v, do_hatch)
n = numel(x_c);
if n == 0, return; end
hw = 0.5 * bar_w;
X4 = [x_c(:)' - hw; x_c(:)' + hw; x_c(:)' + hw; x_c(:)' - hw];
Y4 = [y0_v(:)';     y0_v(:)';     y1_v(:)';     y1_v(:)'];
patch(ax, X4, Y4, fc_rgb, 'FaceAlpha', alpha_v, 'EdgeColor', ec_rgb, 'LineWidth', 0.75);

if do_hatch
    yl    = get(ax, 'YLim');
    xl    = get(ax, 'XLim');
    slope = 0.16 * max(8.0, diff(yl)) / max(1.0, diff(xl));
    x_seg = []; y_seg = [];
    for k = 1:n
        yb = min(y0_v(k), y1_v(k)); yt = max(y0_v(k), y1_v(k));
        if (yt - yb) < 1e-6, continue; end
        xl_k = x_c(k) - hw; xr_k = x_c(k) + hw;
        dy_h = slope * (xr_k - xl_k);
        step = max(0.35 * dy_h, (yt - yb) / 5.5);
        for c0 = (yb - dy_h) : step : yt
            xa = max(xl_k, xl_k + (yb - c0) / slope);
            xb = min(xr_k, xl_k + (yt - c0) / slope);
            if xb > xa + 1e-5
                x_seg = [x_seg, [xa; xb]]; %#ok<AGROW>
                y_seg = [y_seg, [c0 + slope*(xa - xl_k); c0 + slope*(xb - xl_k)]]; %#ok<AGROW>
            end
        end
    end
    if ~isempty(x_seg)
        plot(ax, x_seg, y_seg, '-', 'Color', ec_rgb, 'LineWidth', 0.65, 'HandleVisibility', 'off');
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

px_w  = max_ch * (font_sz * 0.96) + 28.0;
px_h  = n_lines * (font_sz * 2.00) + 15.0;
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

function auto_legend_box(ax, x_left, y_top, cols_cell, lbls_cell, ec_cell, hatch_vec, font_nm, font_sz)
fig     = ancestor(ax, 'figure');
fig_pos = get(fig, 'Position');
ax_pos  = get(ax,  'Position');
ax_w_px = fig_pos(3) * ax_pos(3);
ax_h_px = fig_pos(4) * ax_pos(4);
xl      = get(ax, 'XLim');
yl      = get(ax, 'YLim');

nL      = numel(lbls_cell);
max_ch  = max(cellfun(@numel, lbls_cell));
px_w    = 38.0 + max_ch * (font_sz * 0.88) + 22.0;
px_h    = nL * (font_sz * 2.10) + 14.0;

w_box   = min(diff(xl) * 0.93, px_w * diff(xl) / max(100.0, ax_w_px));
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
    patch(ax, [sw_x0, sw_x1, sw_x1, sw_x0], [ys(k)-bh, ys(k)-bh, ys(k)+bh, ys(k)+bh], cols_cell{k}, ...
        'EdgeColor', ec_cell{k}, 'LineWidth', 0.65);
    if hatch_vec(k)
        plot(ax, [sw_x0 + 0.28*(sw_x1-sw_x0), sw_x0 + 0.72*(sw_x1-sw_x0)], [ys(k)-bh, ys(k)+bh], ...
            '-', 'Color', ec_cell{k}, 'LineWidth', 0.70, 'HandleVisibility', 'off');
    end
    text(ax, tx_x, ys(k), lbls_cell{k}, 'FontName', font_nm, 'FontSize', font_sz, ...
        'VerticalAlignment', 'middle', 'Color', [0.14, 0.18, 0.22], 'Interpreter', 'none');
end
end

function write_mat_csv(fpath, row_hdr, row_keys, col_names, M)
fid = fopen(fpath, 'w');
fprintf(fid, '%s,%s\n', row_hdr, strjoin(col_names, ','));
for r = 1:numel(row_keys)
    fprintf(fid, '%s', row_keys{r});
    fprintf(fid, ',%.4f', M(r, :));
    fprintf(fid, '\n');
end
fclose(fid);
end
