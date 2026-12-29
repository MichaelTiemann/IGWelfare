function Out = Plot_T2009_3Epoch_Sankey_Drift_Forensic(Opts)
%% PLOT_T2009_3EPOCH_SANKEY_DRIFT_FORENSIC
% File: plots/hero_and_sankey/Plot_T2009_3Epoch_Sankey_Drift_Forensic.m
% 100% Vectorized ISO A3_landscape 4-panel Sankey-Node Drift Forensic (zero for-loops, zero clipped boxes):
%   Panel A (NW): NZ 5-Stage Child Fates Drift (Pre-2009 vs. Post-2009 pp shifts across 7 key lifecycle nodes)
%   Panel B (NE): Finland 5-Stage Child Fates Drift (Pre-2009 vs. Post-2009 pp shifts across same 7 nodes)
%   Panel C (SW): Gate-5 Adult Career Sorting Trajectory (T0 -> T2009 -> SS0: zl Wedge, zh Builders, Abroad)
%   Panel D (SE): Gate-3 & Gate-6 Lifecycle Fiscal Drift (% of SS0 Income-Tax Pool across NZ & Finland)

if nargin < 1 || isempty(Opts)
    Opts = struct();
end

Ensure_Workbench_Initialized();

prof_nz = get_opt_str_3e(Opts, 'Profile_NZ', 'NZ_Dunedin1972');
prof_fi = get_opt_str_3e(Opts, 'Profile_FI', 'FI_FBC1987');

if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    base_od = char(Opts.OutputDir);
    out_nz  = fullfile(base_od, prof_nz);
    out_fi  = fullfile(base_od, prof_fi);
    if ~isfolder(out_nz), mkdir(out_nz); end
    if ~isfolder(out_fi), mkdir(out_fi); end
else
    out_nz = Resolve_IGW_OutputDir('', prof_nz);
    out_fi = Resolve_IGW_OutputDir('', prof_fi);
end

[T15_NZ, T14_NZ, DS_NZ, SP_NZ] = resolve_3epoch_sankey_tables(prof_nz, out_nz);
[T15_FI, T14_FI, DS_FI, SP_FI] = resolve_3epoch_sankey_tables(prof_fi, out_fi);

AnchorTag = char(DS_NZ.Legacy_Alias);

vis_mode = IGW_UI_Style('headless_vis');
if isfield(Opts, 'Visible') && strcmpi(Opts.Visible, 'on')
    vis_mode = 'on';
end

fig = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', 'Wave H: 3-Epoch Sankey Drift Forensic (T0 -> T2009 -> SS0, NZ vs. Finland)', ...
    'Visible', vis_mode);

def_font = get(0, 'DefaultAxesFontName');
if isempty(def_font), def_font = 'Helvetica'; end

c_navy  = [0.13, 0.32, 0.60]; % Era 1: T0 -> T2009
c_red   = [0.78, 0.18, 0.18]; % Era 2: T2009 -> SS0
c_slate = [0.35, 0.41, 0.48]; % Cumulative Net T0 -> SS0
c_teal  = [0.05, 0.45, 0.36]; % Productive Builders zh / FI Era 1
c_amber = [0.86, 0.52, 0.08]; % Passive Land-Rent / Wedge zl
c_purp  = [0.46, 0.25, 0.62]; % Abroad Brain-Drain / FI Era 2

%% Sheet Title Banner
ax_hdr = axes('Parent', fig, 'Position', [0.030, 0.942, 0.940, 0.048], 'Visible', 'off');
text(ax_hdr, 0.50, 0.72, ...
    sprintf('THREE-EPOCH SANKEY LIFECYCLE DRIFT FORENSIC (T0 -> T2009 -> SS0): %s vs. %s', ...
    DS_NZ.Profile_ID, DS_FI.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 12.4, 'FontWeight', 'bold', ...
    'Color', [0.08, 0.13, 0.20], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.14, ...
    'Exact 5-Stage Fates (Table 15) & 6-Gate Fiscal (Table 14) Node Decomposition Across Pre-2009 Structural Choices vs. Post-2009 Shock/Psyche Drift', ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 9.2, ...
    'Color', [0.28, 0.34, 0.42], 'Interpreter', 'none');

% Each panel reserves a dedicated 0.028 legend strip directly above its axes (zero in-canvas box collisions!)
pos_NW = [0.060, 0.530, 0.410, 0.335]; leg_NW = [0.060, 0.868, 0.410, 0.026];
pos_NE = [0.550, 0.530, 0.410, 0.335]; leg_NE = [0.550, 0.868, 0.410, 0.026];
pos_SW = [0.060, 0.068, 0.410, 0.345]; leg_SW = [0.060, 0.416, 0.410, 0.026];
pos_SE = [0.550, 0.068, 0.410, 0.345]; leg_SE = [0.550, 0.416, 0.410, 0.026];

idx_f7 = [1; 4; 7; 10; 12; 17; 18];
lbl_f7 = {'G1 Severe'; 'G2 ic=0'; 'G3 Stress'; 'G4 Strug'; 'G4 Thriv'; 'G5 Secure'; 'G5 Abroad'};
x7     = (1:7)';
bw3    = 0.23;

nz_d1_7 = T15_NZ.Delta_T2009_vs_T0_PctPt(idx_f7);
nz_d2_7 = T15_NZ.Delta_SS0_vs_T2009_PctPt(idx_f7);
nz_dt_7 = T15_NZ.Cumul_SS0_vs_T0_PctPt(idx_f7);

fi_d1_7 = T15_FI.Delta_T2009_vs_T0_PctPt(idx_f7);
fi_d2_7 = T15_FI.Delta_SS0_vs_T2009_PctPt(idx_f7);
fi_dt_7 = T15_FI.Cumul_SS0_vs_T0_PctPt(idx_f7);

yl_fates = [-22.5, 23.5];

%% =========================================================================
%  PANEL A (NW): NZ 5-Stage Child Fates 3-Epoch Drift (pp)
%% =========================================================================
render_panel_strip_legend(fig, leg_NW, ...
    sprintf('A. New Zealand (%s) 5-Stage Fates Drift: 1972 -> 2009 -> 2026', DS_NZ.Profile_ID), ...
    [c_navy; c_red; c_slate], ...
    {'Era 1: 1972->2009'; 'Era 2: 2009->2026'; 'Net: 1972->2026'}, ...
    [0.015; 0.345; 0.680], def_font);

ax1 = axes('Parent', fig, 'Position', pos_NW);
vfi_active_ax(ax1); hold(ax1, 'on');
set(ax1, 'FontName', def_font, 'FontSize', 8.4, 'Box', 'on');
render_grouped_3bar_drift(ax1, x7, nz_d1_7, nz_d2_7, nz_dt_7, bw3, c_navy, c_red, c_slate, yl_fates, def_font);
set(ax1, 'XTick', x7, 'XTickLabel', lbl_f7);
if isprop(ax1, 'TickLabelInterpreter'), set(ax1, 'TickLabelInterpreter', 'none'); end
xlim(ax1, [0.4, 7.6]); ylim(ax1, yl_fates);
ylabel(ax1, 'Population Share Shift (pp)', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
grid(ax1, 'on');

%% =========================================================================
%  PANEL B (NE): Finland 5-Stage Child Fates 3-Epoch Drift (pp)
%% =========================================================================
render_panel_strip_legend(fig, leg_NE, ...
    sprintf('B. Finland (%s) 5-Stage Fates Drift: 1987 -> 2009 Peak -> 2026', DS_FI.Profile_ID), ...
    [c_navy; c_red; c_slate], ...
    {'Era 1: 1987->2009'; 'Era 2: 2009->2026'; 'Net: 1987->2026'}, ...
    [0.015; 0.345; 0.680], def_font);

ax2 = axes('Parent', fig, 'Position', pos_NE);
vfi_active_ax(ax2); hold(ax2, 'on');
set(ax2, 'FontName', def_font, 'FontSize', 8.4, 'Box', 'on');
render_grouped_3bar_drift(ax2, x7, fi_d1_7, fi_d2_7, fi_dt_7, bw3, c_navy, c_red, c_slate, yl_fates, def_font);
set(ax2, 'XTick', x7, 'XTickLabel', lbl_f7);
if isprop(ax2, 'TickLabelInterpreter'), set(ax2, 'TickLabelInterpreter', 'none'); end
xlim(ax2, [0.4, 7.6]); ylim(ax2, yl_fates);
ylabel(ax2, 'Population Share Shift (pp)', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
grid(ax2, 'on');

%% =========================================================================
%  PANEL C (SW): Gate-5 Career Sorting Trajectory (T0 -> T2009 -> SS0, % Cohort)
%% =========================================================================
render_panel_strip_legend(fig, leg_SW, ...
    'C. Gate-5 Career Sorting (Solid = NZ, Dashed = FI)', ...
    [c_teal; c_amber; c_purp], ...
    {'zh Builders'; 'zl Rent / Wedge'; 'Emigrated Abroad'}, ...
    [0.015; 0.335; 0.685], def_font);

ax3 = axes('Parent', fig, 'Position', pos_SW);
vfi_active_ax(ax3); hold(ax3, 'on');
set(ax3, 'FontName', def_font, 'FontSize', 8.4, 'Box', 'on');

ep_x = (1:3)';
nz_zl_3 = [T14_NZ.T0_Pop_Pct(19); T14_NZ.T2009_Pop_Pct(19); T14_NZ.SS0_Pop_Pct(19)];
nz_zh_3 = [T14_NZ.T0_Pop_Pct(20); T14_NZ.T2009_Pop_Pct(20); T14_NZ.SS0_Pop_Pct(20)];
nz_ab_3 = [T14_NZ.T0_Pop_Pct(21); T14_NZ.T2009_Pop_Pct(21); T14_NZ.SS0_Pop_Pct(21)];

fi_zl_3 = [T14_FI.T0_Pop_Pct(19); T14_FI.T2009_Pop_Pct(19); T14_FI.SS0_Pop_Pct(19)];
fi_zh_3 = [T14_FI.T0_Pop_Pct(20); T14_FI.T2009_Pop_Pct(20); T14_FI.SS0_Pop_Pct(20)];
fi_ab_3 = [T14_FI.T0_Pop_Pct(21); T14_FI.T2009_Pop_Pct(21); T14_FI.SS0_Pop_Pct(21)];

plot(ax3, ep_x, nz_zl_3, '-o',  'Color', c_amber, 'MarkerFaceColor', c_amber, 'LineWidth', 2.3, 'MarkerSize', 6.0);
plot(ax3, ep_x, nz_zh_3, '-o',  'Color', c_teal,  'MarkerFaceColor', c_teal,  'LineWidth', 2.3, 'MarkerSize', 6.0);
plot(ax3, ep_x, nz_ab_3, '-o',  'Color', c_purp,  'MarkerFaceColor', c_purp,  'LineWidth', 1.9, 'MarkerSize', 5.4);

plot(ax3, ep_x, fi_zl_3, '--s', 'Color', c_amber, 'MarkerFaceColor', [1,1,1], 'LineWidth', 2.1, 'MarkerSize', 6.0);
plot(ax3, ep_x, fi_zh_3, '--s', 'Color', c_teal,  'MarkerFaceColor', [1,1,1], 'LineWidth', 2.1, 'MarkerSize', 6.0);
plot(ax3, ep_x, fi_ab_3, '--s', 'Color', c_purp,  'MarkerFaceColor', [1,1,1], 'LineWidth', 1.8, 'MarkerSize', 5.4);

y_c6 = [nz_zl_3(3); nz_zh_3(3); nz_ab_3(3); fi_zl_3(3); fi_zh_3(3); fi_ab_3(3)];
lbl_c6 = { ...
    sprintf('NZ zl %.1f%%',     nz_zl_3(3)); ...
    sprintf('NZ zh %.1f%%',     nz_zh_3(3)); ...
    sprintf('NZ Abroad %.1f%%', nz_ab_3(3)); ...
    sprintf('FI zl %.1f%%',     fi_zl_3(3)); ...
    sprintf('FI zh %.1f%%',     fi_zh_3(3)); ...
    sprintf('FI Abroad %.1f%%', fi_ab_3(3))};
text(ax3, repmat(3.06, 6, 1), nudge_vertical_vec(y_c6, 1.55), lbl_c6, ...
    'FontName', def_font, 'FontSize', 7.0, 'FontWeight', 'bold', ...
    'Color', [0.14, 0.19, 0.26], 'Interpreter', 'none');

set(ax3, 'XTick', ep_x, 'XTickLabel', {'T0 Inception'; 'T2009 Pivot'; 'SS0 (2026)'});
if isprop(ax3, 'TickLabelInterpreter'), set(ax3, 'TickLabelInterpreter', 'none'); end
xlim(ax3, [0.78, 3.68]);
ylim(ax3, [0, 28.5]);
ylabel(ax3, 'Gate-5 Career Stratum Share (% Cohort)', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
grid(ax3, 'on');

%% =========================================================================
%  PANEL D (SE): Gate-3 Psyche & Gate-6 Adult Fiscal Drift (% of SS0 Income Tax)
%% =========================================================================
render_panel_strip_legend(fig, leg_SE, ...
    'D. 6-Gate Fiscal Drift (% of SS0 Working-Age Income Tax)', ...
    [c_navy; c_red; c_teal; c_purp], ...
    {'NZ Pre-09'; 'NZ Post-09'; 'FI Pre-09'; 'FI Post-09'}, ...
    [0.015; 0.265; 0.525; 0.765], def_font);

ax4 = axes('Parent', fig, 'Position', pos_SE);
vfi_active_ax(ax4); hold(ax4, 'on');
set(ax4, 'FontName', def_font, 'FontSize', 8.4, 'Box', 'on');

k_nz = SP_NZ.kCurr;
k_fi = SP_FI.kCurr;
paye_ss0_nz = max(1e-6, T14_NZ.(sprintf('SS0_CohortFlow_%s', k_nz))(28));
paye_ss0_fi = max(1e-6, T14_FI.(sprintf('SS0_CohortFlow_%s', k_fi))(28));

d1_nz_raw = T14_NZ.(sprintf('Delta_T2009_vs_T0_%s', k_nz));
d2_nz_raw = T14_NZ.(sprintf('Delta_SS0_vs_T2009_%s', k_nz));
d1_fi_raw = T14_FI.(sprintf('Delta_T2009_vs_T0_%s', k_fi));
d2_fi_raw = T14_FI.(sprintf('Delta_SS0_vs_T2009_%s', k_fi));

S_agg_5x29 = zeros(5, 29);
S_agg_5x29(1, 10)           = 1.0;
S_agg_5x29(2, [22, 23, 25]) = 1.0;
S_agg_5x29(3, 27)           = 1.0;
S_agg_5x29(4, 28)           = 1.0;
S_agg_5x29(5, 29)           = 1.0;

nz_f1 = 100.0 * (S_agg_5x29 * d1_nz_raw) / paye_ss0_nz;
nz_f2 = 100.0 * (S_agg_5x29 * d2_nz_raw) / paye_ss0_nz;
fi_f1 = 100.0 * (S_agg_5x29 * d1_fi_raw) / paye_ss0_fi;
fi_f2 = 100.0 * (S_agg_5x29 * d2_fi_raw) / paye_ss0_fi;

x5  = (1:5)';
bwD = 0.17;
plot(ax4, [0.3; 5.7], [0; 0], '-', 'Color', [0.20, 0.24, 0.30], 'LineWidth', 1.0);

xD_20 = [x5 - 1.55 * bwD; x5 - 0.52 * bwD; x5 + 0.52 * bwD; x5 + 1.55 * bwD];
vD_20 = [nz_f1; nz_f2; fi_f1; fi_f2];
CD_20 = [repmat(c_navy, 5, 1); repmat(c_red, 5, 1); repmat(c_teal, 5, 1); repmat(c_purp, 5, 1)];
draw_cdata_bars_3e(ax4, xD_20, min(0.0, vD_20), max(0.0, vD_20), bwD * 0.92, CD_20);

fisc_lbls = {'G3 Psyche'; 'Exits 1,2,4'; 'Indirect+Est.'; 'Income Tax'; 'Abroad Loss'};
set(ax4, 'XTick', x5, 'XTickLabel', fisc_lbls, 'FontSize', 8.0);
if isprop(ax4, 'TickLabelInterpreter'), set(ax4, 'TickLabelInterpreter', 'none'); end
xlim(ax4, [0.35, 5.65]);
ylim(ax4, [-38.0, 64.0]);
ylabel(ax4, 'Fiscal Shift (% of SS0 Income-Tax Pool)', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold');
grid(ax4, 'on');

png_path = fullfile(out_nz, sprintf('Fig_T2009_3Epoch_Sankey_Drift_Forensic_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, png_path, 300);
fprintf('  -> Saved Wave H 3-Epoch Sankey Drift Forensic dashboard to: %s\n', png_path);

if strcmpi(vis_mode, 'off') && ishghandle(fig)
    close(fig);
end

Out = struct();
Out.FigurePath = png_path;
Out.T15_NZ     = T15_NZ;
Out.T14_NZ     = T14_NZ;
Out.T15_FI     = T15_FI;
Out.T14_FI     = T14_FI;
end

%% --- INTERNAL PURE VECTORIZED HELPERS (ZERO FOR-LOOPS) ---
function render_panel_strip_legend(fig, pos_leg, title_str, C_Kx3, lbls_K, x_sw_K, def_font)
axL = axes('Parent', fig, 'Position', [pos_leg(1), pos_leg(2), pos_leg(3), pos_leg(4) * 1.85], 'Visible', 'off');
hold(axL, 'on'); xlim(axL, [0, 1]); ylim(axL, [0, 1]);
text(axL, 0.50, 0.80, title_str, 'FontName', def_font, 'FontSize', 9.2, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Color', [0.08, 0.13, 0.20], 'Interpreter', 'none');
patch(axL, [0.0, 1.0, 1.0, 0.0], [0.02, 0.02, 0.52, 0.52], [0.965, 0.972, 0.982], ...
    'EdgeColor', [0.80, 0.84, 0.89], 'LineWidth', 0.75);
nK = numel(lbls_K);
draw_cdata_bars_3e(axL, x_sw_K(:) + 0.012, repmat(0.14, nK, 1), repmat(0.40, nK, 1), 0.022, C_Kx3);
text(axL, x_sw_K(:) + 0.030, repmat(0.27, nK, 1), lbls_K(:), 'FontName', def_font, 'FontSize', 7.2, ...
    'FontWeight', 'bold', 'VerticalAlignment', 'middle', 'Color', [0.14, 0.19, 0.26], 'Interpreter', 'none');
end

function [T15, T14, DS, SP] = resolve_3epoch_sankey_tables(Profile_Name, OutputDir)
DS = Load_Empirical_Profile(Profile_Name);
SP = Resolve_Sankey_Priors(DS);
repo_root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
csv15_5   = fullfile(repo_root, 'output', Profile_Name, 'Table15_5Phase_ChildFates_5Stage_Decomp_National.csv');
csv14_5   = fullfile(repo_root, 'output', Profile_Name, 'Table14_5Phase_FiscalLedger_6Gate_Decomp_National.csv');
if exist(csv15_5, 'file') == 2 && exist(csv14_5, 'file') == 2
    T15 = Read_IGW_CSV(csv15_5);
    T14 = Read_IGW_CSV(csv14_5);
    if ~isfield(T15, 'Cumul_SS0_vs_T0_PctPt')
        T15.Cumul_SS0_vs_T0_PctPt = T15.Delta_T2009_vs_T0_PctPt + T15.Delta_SS0_vs_T2009_PctPt;
    end
    k_c = SP.kCurr;
    c_cum = sprintf('Cumul_SS0_vs_T0_%s', k_c);
    if ~isfield(T14, c_cum)
        T14.(c_cum) = T14.(sprintf('Delta_T2009_vs_T0_%s', k_c)) + T14.(sprintf('Delta_SS0_vs_T2009_%s', k_c));
    end
    return;
end
Params   = Configure_Model_Params(struct('Profile_ID', Profile_Name, 'dt', 3));
disk_mat = fullfile(repo_root, 'output', Profile_Name, 'IGW_Spatial_Complete_Results.mat');
if exist(disk_mat, 'file') == 2
    WorkspaceSnap = load(disk_mat);
    if isfield(WorkspaceSnap, 'Params') && isstruct(WorkspaceSnap.Params)
        Params = WorkspaceSnap.Params; %#ok<NASGU>
    end
    n_d = WorkspaceSnap.n_d; n_a = WorkspaceSnap.n_a; n_z = WorkspaceSnap.n_z; %#ok<NASGU>
    d_grid = WorkspaceSnap.d_grid; a_grid = WorkspaceSnap.a_grid; z_grid = WorkspaceSnap.z_grid; %#ok<NASGU>
else
    [WorkspaceSnap, n_d, n_a, n_z, d_grid, a_grid, z_grid] = synth_ci_sankey_snap_3e(Params); %#ok<ASGLU>
end
Target_Regions         = {'National'}; %#ok<NASGU>
Active_Phases          = {'T0', 'T2009', 'SS0'}; %#ok<NASGU>
Interactive_Hover_Mode = false; %#ok<NASGU>
Skip_Sankey_PNG_Export = true; %#ok<NASGU>
Sankey_Panel_Cache('clear');
Plot_ChildFates_SSankey;
Plot_ChildFiscal_SSankey;
T15 = FatesLedger.National.Table15_Decomp;
T14 = FiscalLedger.National.Table14_Decomp;
end

function [Snap, n_d, n_a, n_z, d_grid, a_grid, z_grid] = synth_ci_sankey_snap_3e(P0)
regs  = reshape(P0.Regions(~strcmpi(P0.Regions, 'Abroad')), [], 1);
hk    = strcat('HH_', regs);
n_r   = numel(hk);
J_syn = P0.J;
u_d   = ones(10, 7, 5, J_syn) / (10 * 7 * 5 * J_syn);
u_p   = ones(3, 10, 7, 5, J_syn);
Dist0 = cell2struct(repmat({u_d}, n_r, 1), hk, 1);
Pol0  = cell2struct(repmat({u_p}, n_r, 1), hk, 1);
Snap  = struct('StatDist_SS0', Dist0, 'Policy_SS0', Pol0, 'V_SS0', Dist0, ...
    'jDist_SS0', struct(), 'Params_SS0', P0, ...
    'IG_Diag_SS0', struct('Emig_By_SkillTier', [0.02, 0.02, 0.06, 0.06, 0.06, 0.14, 0.14]), ...
    'StatDist_SS1', Dist0, 'Params_SS1', P0, 'StatDist_SS2', Dist0, 'Params_SS2', P0);
n_d    = cell2struct(repmat({[3, 3, 4]}, n_r, 1), hk, 1);
n_a    = cell2struct(repmat({[10, 7]},   n_r, 1), hk, 1);
n_z    = cell2struct(repmat({5},         n_r, 1), hk, 1);
dg_vec = [linspace(0.2, 1.0, 3)'; linspace(0.0, 0.3, 3)'; [0.0; 0.08; 0.18; 0.32]];
ag_vec = [linspace(0.0, 2.5, 10)'; linspace(0.6, 1.9, 7)'];
zg_vec = [0.55; 0.78; 1.00; 1.28; 1.65];
d_grid = cell2struct(repmat({dg_vec}, n_r, 1), hk, 1);
a_grid = cell2struct(repmat({ag_vec}, n_r, 1), hk, 1);
z_grid = cell2struct(repmat({zg_vec}, n_r, 1), hk, 1);
end

function render_grouped_3bar_drift(ax, x_c, d1, d2, dt, bw, c1, c2, ct, yl, def_font)
n = numel(x_c);
plot(ax, [min(x_c) - 0.6; max(x_c) + 0.6], [0; 0], '-', 'Color', [0.20, 0.24, 0.30], 'LineWidth', 1.0);
x_all = [x_c - bw; x_c; x_c + bw];
v_all = [d1(:);    d2(:); dt(:)];
C_all = [repmat(c1, n, 1); repmat(c2, n, 1); repmat(ct, n, 1)];
draw_cdata_bars_3e(ax, x_all, min(0.0, v_all), max(0.0, v_all), bw * 0.90, C_all);

span    = yl(2) - yl(1);
pos_m   = dt(:) >= 0.0;
neg_m   = ~pos_m;
lbl_all = arrayfun(@(v) sprintf('%+.1f', v), dt(:), 'UniformOutput', false);
if any(pos_m)
    text(ax, x_c(pos_m) + bw, dt(pos_m) + 0.022 * span, lbl_all(pos_m), ...
        'FontName', def_font, 'FontSize', 6.5, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
        'Color', [0.14, 0.18, 0.24], 'Interpreter', 'none');
end
if any(neg_m)
    text(ax, x_c(neg_m) + bw, dt(neg_m) - 0.022 * span, lbl_all(neg_m), ...
        'FontName', def_font, 'FontSize', 6.5, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
        'Color', [0.14, 0.18, 0.24], 'Interpreter', 'none');
end
end

function y_out = nudge_vertical_vec(y_in, min_gap)
[ys, ord] = sort(double(y_in(:)));
gaps      = diff(ys);
push      = cumsum([0.0; max(0.0, min_gap - gaps)]);
ys_nudged = ys + push - 0.5 * push(end);
y_out     = zeros(size(y_in));
y_out(ord) = ys_nudged;
end

function draw_cdata_bars_3e(ax, x_c, y_lo, y_hi, bw, C_Nx3)
hw = 0.5 * bw;
xv = [x_c(:)' - hw; x_c(:)' + hw; x_c(:)' + hw; x_c(:)' - hw];
yv = [y_lo(:)';     y_lo(:)';     y_hi(:)';     y_hi(:)'];
patch(ax, 'XData', xv, 'YData', yv, ...
    'FaceVertexCData', C_Nx3, 'FaceColor', 'flat', ...
    'EdgeColor', [0.16, 0.20, 0.26], 'LineWidth', 0.65);
end

function v = get_opt_str_3e(S, fn, def_v)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = char(S.(fn));
else
    v = def_v;
end
end
