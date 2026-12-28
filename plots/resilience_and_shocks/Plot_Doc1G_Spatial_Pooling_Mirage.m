function Out = Plot_Doc1G_Spatial_Pooling_Mirage(Params, Opts)
%% PLOT_DOC1G_SPATIAL_POOLING_MIRAGE (DOCUMENT 1G & DOCUMENT 2R SPATIAL TOMOGRAPHY)
% File: plots/resilience_and_shocks/Plot_Doc1G_Spatial_Pooling_Mirage.m
% Cross-platform (MATLAB HG2 & GNU Octave) 4-panel A3_landscape sans-serif dashboard
% visualizing the Spatially Pinned 5x5 Resilience Slack Matrix, Accounting Mirage 3
% (The Spatial Pooling Mirage), Phi_5(5) Emergency Fiscal Federalism, and Table 43C
% Clone-Isolated Shadow Bellman Exception:
%   Panel A (NW): 5-Region x 6-Shock Sub-Cell Trough Gate Heatmap & Mirage Breaches
%   Panel B (NE): Jensen Convexity Ladder & Phi_5(5) Emergency Fiscal Federalism
%   Panel C (SW): Sequential Spatial Hollowing (Nominal S_bar vs Convex S_eff & Rural_N)
%   Panel D (SE): Bellman Envelope Divergence Monitor & Table 43C Rural_North Wedges

if nargin < 1 || isempty(Params)
    Params = Ensure_Workbench_Initialized();
elseif ischar(Params) || isstring(Params)
    Params = Configure_Model_Params(struct('Profile_ID', char(Params), 'Spatial_Mode', '5reg', 'dt', 3));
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

write_csv    = isfield(Opts, 'Write_CSV') && logical(Opts.Write_CSV);
enable_tier3 = ~isfield(Opts, 'Enable_Tier3_Cascades') || logical(Opts.Enable_Tier3_Cascades);
run_bellman  = ~isfield(Opts, 'Include_Bellman_Exception') || logical(Opts.Include_Bellman_Exception);

if isfield(Opts, 'Ledger43') && isstruct(Opts.Ledger43) && isfield(Opts.Ledger43, 'Spatial_Slack_Ledger')
    L43 = Opts.Ledger43;
else
    b_mode = 'off';
    if run_bellman
        b_mode = 'on_breach';
    end
    L43 = Compute_Historical_Shock_Validation_Ledger(Params.Profile_ID, ...
        struct('Spatial_Mode', '5reg', 'Enable_Resilience', true, ...
               'Enable_Tier3_Cascades', enable_tier3, ...
               'Bellman_Exception_Mode', b_mode, ...
               'Write_CSV', write_csv, 'OutputDir', OutputDir));
end

SL  = L43.Spatial_Slack_Ledger;
BS  = L43.Balance_Sheet;
FF  = SL.Fiscal_Federalism_Phi5;
BE  = L43.Bellman_Exception_Overlay;
if run_bellman && (~isfield(BE, 'Triggered_Count') || BE.Triggered_Count == 0)
    BE = Eval_Spatial_Bellman_Exception(Params.Profile_ID, SL, ...
        struct('Exception_Scope', 'on_breach', 'Grid_Mode', 'compact', ...
               'Enable_Tier3_Cascades', enable_tier3, 'Write_CSV', write_csv, 'OutputDir', OutputDir));
end

Spec = Load_Resilience_And_Shock_Spec(Params.Profile_ID);
SG   = Spec.Slack;

nE = size(SL.M_SubCell_Trough_6x5, 1);
xE = (1:nE)';
evt_ticks = {'GFC 08'; 'ChCh 11'; 'Kaik 16'; 'COVID 20'; 'Gabr 23'; 'Hormuz 26'};
reg_ticks = {'Rural N'; 'Rural S'; 'Small'; 'Large'; 'Auckland'};

vis_m = IGW_UI_Style('headless_vis');
fig   = IGW_UI_Style('figure_iso', 'A3_landscape', 'Visible', vis_m);

c_teal  = [0.05, 0.43, 0.35];
c_navy  = [0.14, 0.34, 0.62];
c_amber = [0.86, 0.53, 0.08];
c_red   = [0.78, 0.19, 0.18];
c_purp  = [0.52, 0.14, 0.48];
c_slate = [0.46, 0.52, 0.58];

pos_NW = [0.068, 0.558, 0.402, 0.368];
pos_NE = [0.558, 0.558, 0.404, 0.368];
pos_SW = [0.068, 0.084, 0.402, 0.372];
pos_SE = [0.558, 0.084, 0.404, 0.372];

%% ========================================================================
%  PANEL A (NW): 5-Region x 6-Shock Sub-Cell Gate & Telemetry Heatmap
%% ========================================================================
ax1 = axes('Parent', fig, 'Position', pos_NW);
vfi_active_ax(ax1);
hold(ax1, 'on');
set(ax1, 'FontName', 'Helvetica', 'FontSize', 8.8, 'Box', 'on', 'YDir', 'reverse');

M_6x5    = SL.M_SubCell_Trough_6x5;
B_6x5    = SL.Local_Band_Code_6x5;
nat_code = SL.National_Band_Code_6(:);
nat_lbls = SL.National_Telemetry_Band_6;

% Vectorized [4 x 30] patch grid (5 region rows x 6 event columns):
[E_grid, R_grid] = meshgrid(1:nE, 1:5);
e_flat = E_grid(:)';
r_flat = R_grid(:)';
X_4x30 = [e_flat - 0.48; e_flat + 0.48; e_flat + 0.48; e_flat - 0.48];
Y_4x30 = [r_flat - 0.46; r_flat - 0.46; r_flat + 0.46; r_flat + 0.46];

M_5x6      = M_6x5';
B_5x6      = B_6x5';
m_flat     = M_5x6(:);
b_flat     = B_5x6(:);
C_30x3     = map_gate_and_band_rgb(m_flat, b_flat);

patch(ax1, 'XData', X_4x30, 'YData', Y_4x30, ...
    'FaceVertexCData', C_30x3, 'FaceColor', 'flat', ...
    'EdgeColor', [0.86, 0.88, 0.90], 'LineWidth', 0.9);

% Highlight Spatial Mirage Breach cells (Local band > National band) with bold crimson border:
Nat_5x6   = repmat(nat_code', 5, 1);
m_mir_cel = (b_flat > Nat_5x6(:));
if any(m_mir_cel)
    patch(ax1, 'XData', X_4x30(:, m_mir_cel), 'YData', Y_4x30(:, m_mir_cel), ...
        'FaceColor', 'none', 'EdgeColor', [0.62, 0.04, 0.10], 'LineWidth', 2.2);
end

% Vectorized cell text annotations ("17.0x\nRED"):
cell_txt = cell(numel(m_flat), 1);
b_short  = {'GRN'; 'AMB'; 'RED'};
for idx = 1:numel(m_flat)
    bc = min(2, max(0, round(b_flat(idx))));
    cell_txt{idx} = sprintf('%.2fx\n%s', m_flat(idx), b_short{bc + 1});
end
m_dark = (m_flat >= 4.2) | (b_flat >= 2 & m_flat >= 2.8);
if any(~m_dark)
    text(ax1, e_flat(~m_dark)', r_flat(~m_dark)', cell_txt(~m_dark), ...
        'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.8, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Color', [0.10, 0.15, 0.20]);
end
if any(m_dark)
    text(ax1, e_flat(m_dark)', r_flat(m_dark)', cell_txt(m_dark), ...
        'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.8, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Color', [1.0, 1.0, 1.0]);
end

% Top strip showing National Pooled Telemetry Band above each column:
nat_hdr = cell(nE, 1);
for e = 1:nE
    nat_hdr{e} = sprintf('Nat: %s', nat_lbls{e});
end
text(ax1, xE, repmat(0.24, nE, 1), nat_hdr, ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.7, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Color', c_navy);

set(ax1, 'XTick', xE, 'XTickLabel', evt_ticks, 'YTick', 1:5, 'YTickLabel', reg_ticks);
xlim(ax1, [0.45, nE + 0.55]);
ylim(ax1, [0.02, 5.55]);
xlabel(ax1, 'Shock Sequence (Bold Crimson Border = Local Band Exceeds National Band)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 8.7, 'FontWeight', 'bold');
ylabel(ax1, '5-Region Physical Grid', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.0, 'FontWeight', 'bold');
title(ax1, 'A. 5-Region x 6-Shock Local Trough Gate M_k(S_rk) & Mirage Breaches', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.8, 'FontWeight', 'bold');

%% ========================================================================
%  PANEL B (NE): Jensen Convexity Ladder & Phi_5(5) Emergency Federalism
%% ========================================================================
ax2 = axes('Parent', fig, 'Position', pos_NE);
vfi_active_ax(ax2);
hold(ax2, 'on');
set(ax2, 'FontName', 'Helvetica', 'FontSize', 8.9, 'Box', 'on');

m_pool = SL.M_Pool_Trough_6(:);
m_pin5 = SL.M_Pin_5Reg_Trough_6(:);
m_sub  = FF.M_Pin_National_Grant_SS1_6(:);
m_loc  = FF.M_Pin_Local_StandAlone_6(:);

bw_b = 0.17;
draw_bars_vec(ax2, xE - 1.5 * bw_b, zeros(nE, 1), m_pool, bw_b, c_slate, 0.88);
draw_bars_vec(ax2, xE - 0.5 * bw_b, zeros(nE, 1), m_pin5, bw_b, c_navy,  0.88);
draw_bars_vec(ax2, xE + 0.5 * bw_b, zeros(nE, 1), m_sub,  bw_b, c_amber, 0.90);
draw_bars_vec(ax2, xE + 1.5 * bw_b, zeros(nE, 1), m_loc,  bw_b, c_red,   0.90);

j_sub = SL.SubCell_Jensen_Mult_6(:);
p_loc = FF.Local_StandAlone_Penalty_Mult_6(:);
lbl_b = cell(nE, 1);
for e = 1:nE
    if p_loc(e) >= 1.04
        lbl_b{e} = sprintf('%.2fx Jensen\n(+%.0f%% LocS5)', j_sub(e), 100.0 * (p_loc(e) - 1.0));
    else
        lbl_b{e} = sprintf('%.2fx', j_sub(e));
    end
end
text(ax2, xE + 0.5 * bw_b, max(m_sub, m_loc) + 0.10, lbl_b, ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.5, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Color', [0.16, 0.18, 0.22]);

set(ax2, 'XTick', xE, 'XTickLabel', evt_ticks);
xlim(ax2, [0.42, nE + 0.58]);
ylim(ax2, [0.0, max(m_loc) * 1.32]);
xlabel(ax2, 'Shock Event (Comparing Spatial Pinning & Emergency Fiscal Federalism)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 8.8, 'FontWeight', 'bold');
ylabel(ax2, 'Composite Trough Propagator Gate M', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.0, 'FontWeight', 'bold');
title(ax2, 'B. Spatial Pooling Mirage & Phi_5(5) Fiscal-Federalism Amplification', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.8, 'FontWeight', 'bold');

Items2 = { ...
    '-', c_slate, 6.0, 'none', 'National Pooled Scalar M_pool(S_bar)'; ...
    '-', c_navy,  6.0, 'none', '5-Region Pinned M_pin5 (Inter-Island Rural Split)'; ...
    '-', c_amber, 6.0, 'none', sprintf('Sub-Cell Pinned + SS1 National Grant (Phi_5 = %.2f)', FF.Phi5_National_Grant_SS1); ...
    '-', c_red,   6.0, 'none', sprintf('Sub-Cell Pinned + Stand-Alone Local S5 (Phi_5 = %.2f)', FF.Phi5_Local_StandAlone)};
igw_smart_incanvas_legend(ax2, Items2, struct('PreferLocs', {{'northwest'}}, 'FontSize', 6.3));
grid(ax2, 'on');

%% ========================================================================
%  PANEL C (SW): Sequential Spatial Hollowing & Epicentre Rebuild Deficit
%% ========================================================================
ax3 = axes('Parent', fig, 'Position', pos_SW);
vfi_active_ax(ax3);
hold(ax3, 'on');
set(ax3, 'FontName', 'Helvetica', 'FontSize', 8.9, 'Box', 'on');

s_nom_pst  = mean(BS.S_Post_6x5, 2);
s_eff_pst  = mean(SL.S_Effective_Convex_Post_6x5, 2);
s_rn_s12   = mean(reshape(SL.S_Post_6x5x5(:, 1, [1, 2]), [nE, 2]), 2);
s_akl_s12  = mean(reshape(SL.S_Post_6x5x5(:, 5, [1, 2]), [nE, 2]), 2);

% Shaded Spatial Hollowing Wedge between S_nom_post and S_eff_post:
X_wed = [xE; flipud(xE)];
Y_wed = [s_nom_pst; flipud(s_eff_pst)];
patch(ax3, 'XData', X_wed, 'YData', Y_wed, ...
    'FaceColor', [0.96, 0.84, 0.84], 'EdgeColor', 'none', 'FaceAlpha', 0.65);

plot(ax3, xE, s_nom_pst, '-o',  'Color', c_navy,  'LineWidth', 2.2, 'MarkerFaceColor', c_navy,  'MarkerSize', 5.0);
plot(ax3, xE, s_eff_pst, '--s', 'Color', c_amber, 'LineWidth', 2.2, 'MarkerFaceColor', c_amber, 'MarkerSize', 5.0);
plot(ax3, xE, s_akl_s12, '-.^', 'Color', c_teal,  'LineWidth', 1.8, 'MarkerFaceColor', c_teal,  'MarkerSize', 4.6);
plot(ax3, xE, s_rn_s12,  '-d',  'Color', c_red,   'LineWidth', 2.3, 'MarkerFaceColor', c_red,   'MarkerSize', 5.4);

nat_reb5  = 100.0 * BS.Rebuild_Ratio_6(5);
ep_reb5   = 100.0 * SL.Epicentre_S1S2_Rebuild_Ratio_6(5);
hl_chch   = SL.HalfLife_Effective_Yrs_6x5(2, 4);
hl_gabr   = SL.HalfLife_Effective_Yrs_6x5(5, 1);
text(ax3, xE(5) - 0.12, max(0.11, s_rn_s12(5) - 0.02), ...
    sprintf('Gabr 23: %.0f%% Rural N vs %.0f%% Nat\nEff. Half-Life: ChCh %.1fy | Gabr %.1fy', ...
    ep_reb5, nat_reb5, hl_chch, hl_gabr), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.2, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'VerticalAlignment', 'top', 'Color', c_red);

set(ax3, 'XTick', xE, 'XTickLabel', evt_ticks);
xlim(ax3, [0.45, nE + 0.55]);
ylim(ax3, [0.05, 0.78]);
xlabel(ax3, 'Post-Rebuild Sequential Carryover Trajectory (2008 -> 2026)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 8.8, 'FontWeight', 'bold');
ylabel(ax3, 'Post-Rebuild Resilience Slack Index [0, 1]', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.0, 'FontWeight', 'bold');
title(ax3, 'C. Spatial Slack Hollowing: Nominal Mean vs. Convex S_eff & Rural_North S1/S2', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.7, 'FontWeight', 'bold');

Items3 = { ...
    '-',  c_navy,  2.2, 'o', 'National Arithmetic Mean Post-Shock Slack S_bar'; ...
    '--', c_amber, 2.2, 's', 'Effective Convex Slack S_eff = M^-1(sum w_r M(S_r))'; ...
    '-.', c_teal,  1.8, '^', 'Auckland Post-Rebuild Physical S1/S2 Mean'; ...
    '-',  c_red,   2.3, 'd', 'Rural_North Post-Rebuild Physical S1/S2 Mean'};
igw_smart_incanvas_legend(ax3, Items3, struct('PreferLocs', {{'southwest', 'northeast'}}, 'FontSize', 6.2));
grid(ax3, 'on');

%% ========================================================================
%  PANEL D (SE): Bellman Envelope Divergence & Table 43C Shadow Exception
%% ========================================================================
ax4 = axes('Parent', fig, 'Position', pos_SE);
vfi_active_ax(ax4);
hold(ax4, 'on');
set(ax4, 'FontName', 'Helvetica', 'FontSize', 8.9, 'Box', 'on');

dr_6     = SL.Bellman_Envelope_Divergence_Max_6(:);
warn_thr = double(SG.Bellman_Envelope_Warn_RelDrift);
rec_thr  = double(SG.Bellman_Envelope_Recalib_RelDrift);

m_ok  = (dr_6 < warn_thr);
m_wrn = (dr_6 >= warn_thr) & (dr_6 < rec_thr);
m_rec = (dr_6 >= rec_thr);

bw_d = 0.42;
if any(m_ok)
    draw_bars_vec(ax4, xE(m_ok),  zeros(sum(m_ok), 1),  max(0.02, dr_6(m_ok)), bw_d, c_teal,  0.85);
end
if any(m_wrn)
    draw_bars_vec(ax4, xE(m_wrn), zeros(sum(m_wrn), 1), dr_6(m_wrn),           bw_d, c_amber, 0.88);
end
if any(m_rec)
    draw_bars_vec(ax4, xE(m_rec), zeros(sum(m_rec), 1), dr_6(m_rec),           bw_d, c_red,   0.90);
end

plot(ax4, [0.42, nE + 0.58], [warn_thr, warn_thr], '--', 'Color', c_amber, 'LineWidth', 1.6);
plot(ax4, [0.42, nE + 0.58], [rec_thr,  rec_thr],  '--', 'Color', c_red,   'LineWidth', 1.8);

lbl_d = cell(nE, 1);
for e = 1:nE
    lbl_d{e} = sprintf('%.2f', dr_6(e));
end
text(ax4, xE, max(0.03, dr_6) + 0.05, lbl_d, ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.8, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'Color', [0.14, 0.18, 0.22]);

% Annotate Table 43C Clone-Isolated Shadow Bellman results in open left/upper-left canvas:
if isfield(BE, 'Table43C') && ~isempty(BE.Table43C) && size(BE.Table43C, 1) >= 2
    T43C = BE.Table43C;
    box_txt = sprintf([ ...
        'Table 43C Shadow 5D Bellman Exception (Rural_North):\n', ...
        '  Gabrielle 23: CE %.2f%% (Pool) -> %.2f%% (Pin) -> %.2f%% (LocS5) | +%0.2f pp OutMig\n', ...
        '  Hormuz 26:    CE %.2f%% (Pool) -> %.2f%% (Pin) -> %.2f%% (LocS5) | +%0.2f pp OutMig\n', ...
        '  (Clone-isolated 1.0x Kronecker VFI; mainstream Tables 1-43 untouched)'], ...
        T43C.Epicentre_CE_vs_B0_Pooled_Pct(1), T43C.Epicentre_CE_vs_B0_Pinned_Pct(1), ...
        T43C.Epicentre_CE_vs_B0_LocalFiscal_Pct(1), T43C.Epicentre_OutMigration_PinVsPool_pp(1), ...
        T43C.Epicentre_CE_vs_B0_Pooled_Pct(2), T43C.Epicentre_CE_vs_B0_Pinned_Pct(2), ...
        T43C.Epicentre_CE_vs_B0_LocalFiscal_Pct(2), T43C.Epicentre_OutMigration_PinVsPool_pp(2));
    text(ax4, 0.55, 1.92, box_txt, ...
        'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6.1, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'Color', [0.14, 0.16, 0.22], ...
        'BackgroundColor', [0.98, 0.98, 1.00], 'EdgeColor', [0.74, 0.78, 0.84], ...
        'LineWidth', 0.7, 'Margin', 3.0);
end

set(ax4, 'XTick', xE, 'XTickLabel', evt_ticks);
xlim(ax4, [0.42, nE + 0.58]);
ylim(ax4, [0.0, max(3.15, max(dr_6) * 1.45)]);
xlabel(ax4, 'Shock Event (Post-Rebuild Regional Tail-Hazard Drift vs. SS0 Anchor)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 8.8, 'FontWeight', 'bold');
ylabel(ax4, 'Max Regional Tail-Hazard Drift D_e', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.0, 'FontWeight', 'bold');
title(ax4, 'D. Bellman Envelope Drift Gate & Shadow Recalibration Wedges', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 9.8, 'FontWeight', 'bold');

Items4 = { ...
    '-',  c_teal,  6.0, 'none', 'Within Linearized Sidecar Envelope (D_e < 0.25)'; ...
    '--', c_amber, 1.6, 'none', sprintf('Envelope Drift Warning Gate (%.2f)', warn_thr); ...
    '--', c_red,   1.8, 'none', sprintf('Trigger Shadow Bellman Exception (%.2f)', rec_thr); ...
    '-',  c_red,   6.0, 'none', 'Triggered Shadow 5D VFI Recalibration (Table 43C)'};
igw_smart_incanvas_legend(ax4, Items4, struct('PreferLocs', {{'northwest'}}, 'FontSize', 6.1));
grid(ax4, 'on');

fig_path = fullfile(OutputDir, sprintf('Fig_Doc1G_Spatial_Pooling_Mirage_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, fig_path, 300);
close(fig);

Out = struct( ...
    'Profile_ID',         Params.Profile_ID, ...
    'Calibration_Anchor', AnchorTag, ...
    'FigurePNG',          fig_path, ...
    'Ledger43',           L43, ...
    'Bellman_Exception',  BE);
end

%% ========================================================================
%  VECTORIZED GRAPHICS HELPERS (ZERO SCALAR BAR/TILE LOOPS)
%% ========================================================================
function draw_bars_vec(ax, x_ctr, y_bot, y_top, bw, rgb_col, f_alpha)
xc = double(x_ctr(:)');
yb = double(y_bot(:)');
yt = double(y_top(:)');
hw = 0.5 * double(bw);
X_4xN = [xc - hw; xc + hw; xc + hw; xc - hw];
Y_4xN = [yb; yb; yt; yt];
patch(ax, 'XData', X_4xN, 'YData', Y_4xN, ...
    'FaceColor', rgb_col, 'FaceAlpha', f_alpha, ...
    'EdgeColor', [0.16, 0.20, 0.24], 'LineWidth', 0.65);
end

function C_Nx3 = map_gate_and_band_rgb(m_vec, b_vec)
m_v = max(0.85, double(m_vec(:)));
b_v = double(b_vec(:));
u   = min(1.0, max(0.0, log10(m_v) / log10(18.0)));

% Base tints by local telemetry band (GREEN = sage-mint, AMBER = warm-ochre, RED = coral-crimson):
c_grn_lo = [0.87, 0.95, 0.90];
c_grn_hi = [0.46, 0.78, 0.62];
c_amb_lo = [0.99, 0.92, 0.74];
c_amb_hi = [0.91, 0.62, 0.16];
c_red_lo = [0.96, 0.68, 0.64];
c_red_hi = [0.64, 0.11, 0.14];

m_g = (b_v <= 0.5);
m_a = (b_v > 0.5) & (b_v < 1.5);
m_r = (b_v >= 1.5);

C_Nx3 = zeros(numel(m_v), 3);
if any(m_g)
    ug = min(1.0, u(m_g) * 2.2);
    C_Nx3(m_g, :) = (1.0 - ug) * c_grn_lo + ug * c_grn_hi;
end
if any(m_a)
    ua = min(1.0, u(m_a) * 1.6);
    C_Nx3(m_a, :) = (1.0 - ua) * c_amb_lo + ua * c_amb_hi;
end
if any(m_r)
    ur = min(1.0, max(0.0, (u(m_r) - 0.12) / 0.88));
    C_Nx3(m_r, :) = (1.0 - ur) * c_red_lo + ur * c_red_hi;
end
end
