function Out = Plot_Doc2T_FourRing_Telescope(Params, Opts)
%% PLOT_DOC2T_FOURRING_TELESCOPE (DOCUMENT 2T SECTION T7)
% Cross-platform (MATLAB HG2 & GNU Octave) 4-panel sans-serif publication figure:
%   Panel A (NW): Progressive 4-Stage PV25 Waterfall ([A] -> [A,T] -> [A,T,N] -> [A,T,N,I])
%   Panel B (NE): Ring 2 Thick Time Ledger (J_tau Co-Benefits, Paneke Poneke Commute, & Tail Burnout)
%   Panel C (SW): Ring 3 UN SEEA-EA Ecosystem Condition vs NIWA (-C31) Sensor-Darkening Blind Gap
%   Panel D (SE): Ring 4 Recombinant Innovation Across the 2^3=8 Boolean Cube & Implied GERD (% GDP)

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

Rep  = Build_FourRing_Telescope_Report(Params, [], Opts);
Dash = Rep.T_FourRing_Native_Dashboard;
Wf   = Rep.T_Telescope_4Stage_Waterfall;
Mir  = Rep.T_CrossRing_Mirage_Audit;
Cube = Rep.T_Boolean_8Cube_Audit;

is_fi    = strcmpi(Rep.Jurisdiction, 'FI');
curr_lbl = 'BNZD';
if is_fi, curr_lbl = 'BEUR'; end

%% 1. Export Reproducible CSV Tables
csv_dash = fullfile(OutputDir, sprintf('Table_Doc2T_FourRing_NativeDashboard_%s.csv', AnchorTag));
writetable_portable(Dash, csv_dash, 'Bundle_Key');

csv_wf = fullfile(OutputDir, sprintf('Table_Doc2T_FourRing_Waterfall_%s.csv', AnchorTag));
writetable_portable(Wf, csv_wf, 'Bundle_Key');

csv_mir = fullfile(OutputDir, sprintf('Table_Doc2T_FourRing_MirageAudit_%s.csv', AnchorTag));
writetable_portable(Mir, csv_mir, 'Bundle_Key');

%% 2. Render 4-Panel Publication Figure (Vectorized Patch Primitives, Sans-Serif Typography)
vis_m = IGW_UI_Style('headless_vis');
fig   = figure('Visible', vis_m, 'Color', 'w', ...
    'Units', 'pixels', 'Position', [40, 40, 1680, 1180], ...
    'PaperUnits', 'inches', 'PaperSize', [16.8, 11.8], 'PaperPosition', [0, 0, 16.8, 11.8]);

font_nm = 'Helvetica';
c_s0    = [0.36, 0.45, 0.56]; % Slate [A]
c_s1    = [0.16, 0.52, 0.76]; % Ocean Blue [A,T]
c_s2    = [0.09, 0.62, 0.45]; % Pounamu Green [A,T,N]
c_s3    = [0.46, 0.25, 0.68]; % Deep Violet [A,T,N,I]
c_red   = [0.78, 0.18, 0.20]; % Alert Crimson
c_amb   = [0.88, 0.56, 0.12]; % Mirage Amber

% Title banner
ax_hdr = axes('Parent', fig, 'Position', [0.04, 0.945, 0.92, 0.045], 'Visible', 'off');
text(ax_hdr, 0.50, 0.62, sprintf('Document 2T Section T7 — The 4-Ring [Asset, Time, Nature, Innovation] Bordered Telescope (%s)', Rep.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', font_nm, 'FontSize', 13.0, 'FontWeight', 'bold', ...
    'Color', [0.10, 0.15, 0.22], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.08, 'Native-Unit Joint Production (J_tau), Within-Nature Cascades (H_NN), NIWA Sensor Darkening (C31), & Paneke Poneke Active Mobility (C32)', ...
    'HorizontalAlignment', 'center', 'FontName', font_nm, 'FontSize', 9.5, ...
    'Color', [0.32, 0.38, 0.46], 'Interpreter', 'none');

% =========================================================================
% PANEL A (NW): Progressive 4-Stage Schur-Complement PV25 Waterfall
% =========================================================================
ax1 = axes('Parent', fig, 'Position', [0.060, 0.580, 0.415, 0.325]);
hold(ax1, 'on'); box(ax1, 'on');

wf_keys = {'NIWA_ZeroCash_Swap', 'Cycleway_Cut_C32m', 'Paneke_Poneke_C32p', ...
           'Cycleway_Clubs_Pair', 'Super70_Trap', 'SS2_Full_Stewardship'};
wf_lbls = {'NIWA 0-Cash Swap', 'Cycleway Cut (-C32)', 'Paneke Poneke (+C32)', ...
           'Cycle+Clubs (+C32+29)', 'Super-70 Trap', 'SS2+Stewardship (Scaled /10)'};

nG     = numel(wf_keys);
mat_wf = zeros(nG, 4);
for g = 1:nG
    rk = wf_keys{g};
    sc = 1.0;
    if strcmp(rk, 'SS2_Full_Stewardship'), sc = 0.10; end
    mat_wf(g, :) = sc * [Wf{rk, 'Stage0_A_PV25'}, Wf{rk, 'Stage1_AT_PV25'}, ...
                         Wf{rk, 'Stage2_ATN_PV25'}, Wf{rk, 'Stage3_ATNI_PV25'}];
end

x_g   = (1:nG)';
offs  = [-0.27, -0.09, 0.09, 0.27];
cols4 = {c_s0, c_s1, c_s2, c_s3};
bw    = 0.16;
for st = 1:4
    draw_vbars(ax1, x_g + offs(st), mat_wf(:, st), bw, cols4{st}, 0.92);
end
plot(ax1, [0.4, nG + 0.6], [0, 0], 'k-', 'LineWidth', 1.1);

yl1 = [min(-68, min(mat_wf(:)) * 1.18), max(85, max(mat_wf(:)) * 1.22)];
set(ax1, 'XLim', [0.4, nG + 0.6], 'YLim', yl1, 'XTick', x_g, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.2);
draw_angled_xticklabels(ax1, x_g, wf_lbls, yl1, 30, font_nm, 8.1);
ylabel(ax1, sprintf('25-Year Present Value (%s)', curr_lbl), 'FontName', font_nm, 'FontSize', 9.2, 'FontWeight', 'bold');
title(ax1, 'A. 4-Stage Closed-Loop Waterfall: [A] -> [A,T] -> [A,T,N] -> [A,T,N,I]', ...
    'FontName', font_nm, 'FontSize', 10.2, 'FontWeight', 'bold', 'Interpreter', 'none');
grid(ax1, 'on');

% Annotate total Schur lift on key bundles
for g = [1, 3, 4, 6]
    rk  = wf_keys{g};
    lft = Wf{rk, 'Total_Schur_Lift_BCurr'};
    yv  = mat_wf(g, 4);
    dy  = 3.2 * sign(yv + 1e-6);
    text(ax1, x_g(g) + 0.18, yv + dy, sprintf('Lift: %+.1fB', lft), ...
        'HorizontalAlignment', 'center', 'FontName', font_nm, 'FontSize', 7.4, 'FontWeight', 'bold', ...
        'Color', [0.15, 0.15, 0.22], 'Interpreter', 'none');
end

draw_mini_legend(ax1, [0.55, 3.25], [yl1(2)*0.68, yl1(2)*0.96], cols4, ...
    {'Stage 0 [A]: Asset Core', 'Stage 1 [A,T]: +Waring Time', 'Stage 2 [A,T,N]: +SEEA Nature', 'Stage 3 [A,T,N,I]: +Recombinant Innov'}, font_nm);

% =========================================================================
% PANEL B (NE): Ring 2 Thick Time Ledger & Burnout Jensen's Inequality
% =========================================================================
ax2 = axes('Parent', fig, 'Position', [0.550, 0.580, 0.415, 0.325]);
hold(ax2, 'on'); box(ax2, 'on');

T0_Base = Rep.Bundles.Paneke_Poneke_C32p.Stage3_ATNI.State_SS0.Time;
P_GUI   = Configure_Model_Params(struct('Profile_ID', 'NZ_GUiNZ2009', 'dt', Params.dt));
T0_GUI  = Project_FourRing_Telescope(P_GUI, 'baseline_2023');

tm_lbls = {'SS0 Baseline', 'GUiNZ Metro Squeeze', 'Super-70 Trap', 'Cycleway Cut (-C32)', 'Paneke Poneke (+C32)', 'SS2+Stewardship'};
w_pop   = Params.Pop_Weights_4(:) / sum(Params.Pop_Weights_4);
b_ss0_tk= 100.0 * sum(T0_Base.Burn_Thick_R .* w_pop);
b_ss0_tn= 100.0 * sum(T0_Base.Burn_Thin_R  .* w_pop);

burn_tk = [b_ss0_tk; ...
           T0_GUI.Time.Burnout_Thick_Nat_Pct; ...
           Rep.Bundles.Super70_Trap.Stage3_ATNI.Time.Burnout_Thick_Nat_Pct; ...
           Rep.Bundles.Cycleway_Cut_C32m.Stage3_ATNI.Time.Burnout_Thick_Nat_Pct; ...
           Rep.Bundles.Paneke_Poneke_C32p.Stage3_ATNI.Time.Burnout_Thick_Nat_Pct; ...
           Rep.Bundles.SS2_Full_Stewardship.Stage3_ATNI.Time.Burnout_Thick_Nat_Pct];

burn_tn = [b_ss0_tn; ...
           T0_GUI.Time.Burnout_Thin_Nat_Pct; ...
           Rep.Bundles.Super70_Trap.Stage3_ATNI.Time.Burnout_Thin_Nat_Pct; ...
           Rep.Bundles.Cycleway_Cut_C32m.Stage3_ATNI.Time.Burnout_Thin_Nat_Pct; ...
           Rep.Bundles.Paneke_Poneke_C32p.Stage3_ATNI.Time.Burnout_Thin_Nat_Pct; ...
           Rep.Bundles.SS2_Full_Stewardship.Stage3_ATNI.Time.Burnout_Thin_Nat_Pct];

eff_d_hr = [0.0; ...
            T0_GUI.Time.Eff_Total_Nat_Base_HrWk - Rep.Bundles.Paneke_Poneke_C32p.Stage3_ATNI.Time.Eff_Total_Nat_Base_HrWk; ...
            Dash{'Super70_Trap',         'Delta_EffTime_HrWk'}; ...
            Dash{'Cycleway_Cut_C32m',    'Delta_EffTime_HrWk'}; ...
            Dash{'Paneke_Poneke_C32p',   'Delta_EffTime_HrWk'}; ...
            Dash{'SS2_Full_Stewardship', 'Delta_EffTime_HrWk'}];

x_t = (1:6)';
draw_vbars(ax2, x_t - 0.20, burn_tk,  0.18, c_red, 0.88);
draw_vbars(ax2, x_t,        burn_tn,  0.18, c_amb, 0.88);
draw_vbars(ax2, x_t + 0.20, eff_d_hr, 0.18, c_s1,  0.90);
plot(ax2, [0.4, 6.6], [0, 0], 'k-', 'LineWidth', 1.0);

yl2 = [min(-6.0, min(eff_d_hr) * 1.25), max(28.0, max(burn_tk) * 1.22)];
set(ax2, 'XLim', [0.4, 6.6], 'YLim', yl2, 'XTick', x_t, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.2);
draw_angled_xticklabels(ax2, x_t, tm_lbls, yl2, 30, font_nm, 8.1);
ylabel(ax2, 'Burnout Share (%)  |  Delta Eff. Time (hr/wk)', 'FontName', font_nm, 'FontSize', 9.0, 'FontWeight', 'bold');
title(ax2, 'B. Ring 2 [Time]: Thick vs Thin Burnout Tail & Paneke Poneke Joint Production', ...
    'FontName', font_nm, 'FontSize', 10.2, 'FontWeight', 'bold', 'Interpreter', 'none');
grid(ax2, 'on');

pp_act = Dash{'Paneke_Poneke_C32p', 'Delta_ActCommute_HrWk'};
pp_chf = Rep.Bundles.Paneke_Poneke_C32p.Stage3_ATNI.Time.Chauffeur_Relief_Nat_HrWk;
text(ax2, 5.0, max(burn_tk(5), eff_d_hr(5)) + 2.2, ...
    sprintf('Paneke Poneke:\n%+.2f hr Act. Commute\n%+.2f hr Chauffeur Rel.', pp_act, pp_chf), ...
    'HorizontalAlignment', 'center', 'FontName', font_nm, 'FontSize', 7.3, 'FontWeight', 'bold', ...
    'Color', [0.06, 0.34, 0.54], 'BackgroundColor', [0.95, 0.98, 1.00], 'EdgeColor', c_s1, 'Interpreter', 'none');

draw_mini_legend(ax2, [0.55, 3.10], [yl2(2)*0.72, yl2(2)*0.96], {c_red, c_amb, c_s1}, ...
    {'Thick Tail Burnout (%) [28 Strata]', 'Thin Mean Burnout (%) [Scalar Avg]', 'Delta Effective Time (hr/wk, w/ J_tau)'}, font_nm);

% =========================================================================
% PANEL C (SW): Ring 3 SEEA-EA Condition vs NIWA Sensor-Darkening Blind Gap
% =========================================================================
ax3 = axes('Parent', fig, 'Position', [0.060, 0.125, 0.415, 0.325]);
hold(ax3, 'on'); box(ax3, 'on');

nat_keys = {'NIWA_Cut_C31m', 'NIWA_ZeroCash_Swap', 'Coalition_2026', ...
            'Paneke_Poneke_C32p', 'NIWA_Open_C31p', 'SS2_Full_Stewardship'};
nat_lbls = {'NIWA Cut (-C31)', 'NIWA 0-Cash Swap', 'Coalition 2026', ...
            'Paneke Poneke (+C32)', 'NIWA Open (+C31)', 'SS2+Stewardship'};

nN      = numel(nat_keys);
d_true  = zeros(nN, 1);
d_rep   = zeros(nN, 1);
sig_shf = zeros(nN, 1);
for i = 1:nN
    N_st      = Rep.Bundles.(nat_keys{i}).Stage3_ATNI.Nature;
    d_true(i) = 100.0 * N_st.Delta_Composite_Nat;
    d_rep(i)  = 100.0 * (N_st.Composite_Reported_Nat - N_st.Composite_Nat_Base);
    sig_shf(i)= N_st.Sigma_Obs_Rel_Pct;
end

x_n = (1:nN)';
draw_vbars(ax3, x_n - 0.14, d_true, 0.25, c_s2,  0.92);
draw_vbars(ax3, x_n + 0.14, d_rep,  0.25, c_amb, 0.86);
plot(ax3, [0.4, nN + 0.6], [0, 0], 'k-', 'LineWidth', 1.0);

yl3 = [min(-30.0, min(d_true) * 1.25), max(38.0, max(d_true) * 1.25)];
set(ax3, 'XLim', [0.4, nN + 0.6], 'YLim', yl3, 'XTick', x_n, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.2);
draw_angled_xticklabels(ax3, x_n, nat_lbls, yl3, 30, font_nm, 8.1);
ylabel(ax3, 'SEEA Ecosystem Condition Shift (pp on [0,100])', 'FontName', font_nm, 'FontSize', 9.0, 'FontWeight', 'bold');
title(ax3, 'C. Ring 3 [Nature]: True SEEA Condition vs Sensor-Darkened Reporting', ...
    'FontName', font_nm, 'FontSize', 10.2, 'FontWeight', 'bold', 'Interpreter', 'none');
grid(ax3, 'on');

for i = [1, 3, 5]
    yv = min(d_true(i), d_rep(i));
    if d_true(i) >= 0, yv = max(d_true(i), d_rep(i)) + 3.5; else, yv = yv - 3.8; end
    text(ax3, x_n(i), yv, sprintf('Obs Noise: %+.0f%%', sig_shf(i)), ...
        'HorizontalAlignment', 'center', 'FontName', font_nm, 'FontSize', 7.4, 'FontWeight', 'bold', ...
        'Color', [0.45, 0.22, 0.05], 'Interpreter', 'none');
end

draw_mini_legend(ax3, [0.55, 3.35], [yl3(2)*0.74, yl3(2)*0.96], {c_s2, c_amb}, ...
    {'True Biophysical SEEA Shift (w/ H_NN & Tiakitanga)', 'Reported Shift Under Active Telemetry Noise (False Green)'}, font_nm);

% =========================================================================
% PANEL D (SE): Ring 4 Recombinant Innovation Across 2^3=8 Boolean Cube
% =========================================================================
ax4 = axes('Parent', fig, 'Position', [0.550, 0.125, 0.415, 0.325]);
hold(ax4, 'on'); box(ax4, 'on');

% Extract the 4 Innovation-enabled corners of the 8-cube on SS2_Full_Stewardship + key comparison bundles
idx_4i = find(Cube.Enable_Innov == 1);
c_sigs = Cube.Ring_Signature(idx_4i);
c_inn  = Cube.Delta_Innov_Pct(idx_4i);

bar_lbls_4 = [strcat({'SS2+Stew '}, c_sigs(:)); {'NIWA 0-Cash Swap [A,T,N,I]'; 'Paneke+Clubs [A,T,N,I]'}];
bar_vals_4 = [c_inn; Dash{'NIWA_ZeroCash_Swap', 'Delta_Innov_Flow_Pct'}; Dash{'Cycleway_Clubs_Pair', 'Delta_Innov_Flow_Pct'}];

x_4   = (1:numel(bar_vals_4))';
cols_d = [c_s0; c_s1; c_s2; c_s3; c_red; [0.12, 0.56, 0.62]];
for k = 1:numel(bar_vals_4)
    draw_vbars(ax4, x_4(k), bar_vals_4(k), 0.52, cols_d(k, :), 0.90);
end
plot(ax4, [0.4, numel(bar_vals_4) + 0.6], [0, 0], 'k-', 'LineWidth', 1.0);

yl4 = [min(-40.0, min(bar_vals_4) * 1.25), max(175.0, max(bar_vals_4) * 1.36)];
set(ax4, 'XLim', [0.4, numel(bar_vals_4) + 0.6], 'YLim', yl4, 'XTick', x_4, 'XTickLabel', {}, ...
    'FontName', font_nm, 'FontSize', 8.0);
draw_angled_xticklabels(ax4, x_4, bar_lbls_4, yl4, 30, font_nm, 8.0);
ylabel(ax4, 'Recombinant Innovation Flow Shift (%)', 'FontName', font_nm, 'FontSize', 9.0, 'FontWeight', 'bold');
title(ax4, 'D. Ring 4 [Innovation]: Anti-Tunneling Slack x Walk-in-the-Woods 3-Ring Lift', ...
    'FontName', font_nm, 'FontSize', 10.2, 'FontWeight', 'bold', 'Interpreter', 'none');
grid(ax4, 'on');

syn_3r   = Rep.Additionality_Synergies.ThreeRing_TimeNature_Innov_Wedge_Pct;
gerd_0   = Rep.Bundles.SS2_Full_Stewardship.Stage3_ATNI.Innovation.GERD_Base_PctGDP;
gerd_f   = Dash{'SS2_Full_Stewardship', 'Implied_GERD_PctGDP'};
gerd_swp = Dash{'NIWA_ZeroCash_Swap',   'Implied_GERD_PctGDP'};

text(ax4, 2.55, yl4(2) * 0.88, ...
    sprintf('3-Ring Time x Nature -> Innov Wedge: %+.1f pp\nImplied GERD: %.2f%% (SS0) -> %.2f%% GDP (Full) vs %.2f%% (0-Cash Swap)', ...
    syn_3r, gerd_0, gerd_f, gerd_swp), ...
    'HorizontalAlignment', 'center', 'FontName', font_nm, 'FontSize', 7.6, 'FontWeight', 'bold', ...
    'Color', [0.24, 0.12, 0.42], 'BackgroundColor', [0.97, 0.95, 1.00], 'EdgeColor', c_s3, 'Interpreter', 'none');

fig_path = fullfile(OutputDir, sprintf('Fig_Doc2T_FourRing_Telescope_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, fig_path, 220);
close(fig);

Out = struct();
Out.Report        = Rep;
Out.FigurePNG     = fig_path;
Out.CSV_Dashboard = csv_dash;
Out.CSV_Waterfall = csv_wf;
Out.CSV_Mirage    = csv_mir;
end

%% ========================================================================
%  VECTORIZED PATCH BAR & PORTABLE CSV HELPERS (OCTAVE + MATLAB SAFE)
%  ========================================================================
function draw_angled_xticklabels(ax, x_vec, lbls_cell, yl_vec, deg_ang, font_nm, font_sz)
y_anchor = yl_vec(1) - 0.024 * (yl_vec(2) - yl_vec(1));
for k = 1:numel(x_vec)
    text(ax, x_vec(k) + 0.08, y_anchor, lbls_cell{k}, ...
        'Rotation', deg_ang, 'HorizontalAlignment', 'right', 'VerticalAlignment', 'top', ...
        'FontName', font_nm, 'FontSize', font_sz, 'FontWeight', 'bold', ...
        'Color', [0.16, 0.20, 0.26], 'Interpreter', 'none', 'Clipping', 'off');
end
end

function draw_vbars(ax, x_c, h_vec, bar_w, rgb_1x3, alpha_v)
n  = numel(x_c);
hw = 0.5 * bar_w;
X4 = [x_c(:)' - hw; x_c(:)' + hw; x_c(:)' + hw; x_c(:)' - hw];
Y4 = [zeros(1, n);  zeros(1, n);  h_vec(:)';    h_vec(:)'];
patch(ax, X4, Y4, rgb_1x3, 'FaceAlpha', alpha_v, 'EdgeColor', [0.18, 0.20, 0.24], 'LineWidth', 0.65);
end

function draw_mini_legend(ax, xlim_box, ylim_box, cols_cell, lbls_cell, font_nm)
patch(ax, [xlim_box(1), xlim_box(2), xlim_box(2), xlim_box(1)], ...
          [ylim_box(1), ylim_box(1), ylim_box(2), ylim_box(2)], ...
          [1.0, 1.0, 1.0], 'FaceAlpha', 0.93, 'EdgeColor', [0.68, 0.72, 0.78], 'LineWidth', 0.65);
nL  = numel(lbls_cell);
ys  = linspace(ylim_box(2) - 0.14*(ylim_box(2)-ylim_box(1)), ylim_box(1) + 0.14*(ylim_box(2)-ylim_box(1)), nL);
xw  = xlim_box(2) - xlim_box(1);
x0  = xlim_box(1) + 0.03 * xw;
x1  = xlim_box(1) + 0.10 * xw;
xt  = xlim_box(1) + 0.12 * xw;
bh  = 0.24 * (ylim_box(2) - ylim_box(1)) / max(1, nL);
for k = 1:nL
    patch(ax, [x0, x1, x1, x0], [ys(k)-bh, ys(k)-bh, ys(k)+bh, ys(k)+bh], cols_cell{k}, ...
        'EdgeColor', [0.20, 0.20, 0.24], 'LineWidth', 0.5);
    text(ax, xt, ys(k), lbls_cell{k}, 'FontName', font_nm, 'FontSize', 7.1, ...
        'VerticalAlignment', 'middle', 'Color', [0.15, 0.18, 0.22], 'Interpreter', 'none');
end
end

function writetable_portable(T, fpath, row_hdr_name)
fid   = fopen(fpath, 'w');
v_nms = T.Properties.VariableNames;
r_nms = T.Properties.RowNames;
fprintf(fid, '%s,%s\n', row_hdr_name, strjoin(v_nms, ','));
nR = height(T);
nC = width(T);
for r = 1:nR
    fprintf(fid, '%s', r_nms{r});
    for c = 1:nC
        val = T{r, c};
        if iscell(val), val = val{1}; end
        if ischar(val) || isstring(val)
            fprintf(fid, ',"%s"', strrep(char(val), '"', '""'));
        elseif islogical(val)
            fprintf(fid, ',%d', double(val));
        elseif abs(val - round(val)) < 1e-12 && abs(val) < 10
            fprintf(fid, ',%.4f', double(val));
        else
            fprintf(fid, ',%.4f', double(val));
        end
    end
    fprintf(fid, '\n');
end
fclose(fid);
end
