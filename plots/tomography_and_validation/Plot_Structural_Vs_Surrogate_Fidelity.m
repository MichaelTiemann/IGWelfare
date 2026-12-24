function Out = Plot_Structural_Vs_Surrogate_Fidelity(Params, Opts)
%% 3-PANEL EPISTEMIC BOUNDARY, SURROGATE FIDELITY & CBAX STACK-1 ATTRIBUTION AUDIT
% File: plots/tomography_and_validation/Plot_Structural_Vs_Surrogate_Fidelity.m
% Renders Fig_Structural_Vs_Surrogate_Fidelity_<AnchorTag>.png:
%   Panel A (Top-Left)   : 45-Degree Parity Scatter (Surrogate CE vs Solved 5D GE CE across
%                          12 single/pairwise/full regimes on NZ_Dunedin1972 & FI_FBC1987,
%                          showing R^2, RMSE, max error, and Cunha-Heckman FI diminishing returns)
%   Panel B (Top-Right)  : 60-Year Dynamic Stock-Flow Cohort/Debt Law of Motion vs Analytical Spline
%   Panel C (Bottom-Wide): 4-Lane Shapley Attribution Parity (5D GE vs Surrogate) & Pure Stack-1
%                          Human-Capital BCR (eng_A == 0) vs Whole-Compact Fiscal Ratio Comparison

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Kahui_ECE_13x5')
    Params = Configure_TimeGrid_Params(Params);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

explicit_out = '';
if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    explicit_out = Opts.OutputDir;
end
OutputDir = Resolve_IGW_OutputDir(explicit_out, Params.Profile_ID);
AnchorTag = Params.Calibration_Anchor;

A = Compute_Structural_Vs_Surrogate_Fidelity_Audit(Params, struct('Write_CSV', true, 'OutputDir', OutputDir));

font_sans = 'Helvetica';
vis_m     = IGW_UI_Style('headless_vis');
fig       = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('Epistemic Boundary & Surrogate Fidelity Audit (%s)', AnchorTag), ...
    'Visible', vis_m);

posA  = [0.060, 0.545, 0.405, 0.375];
posB  = [0.545, 0.545, 0.395, 0.375];
posC1 = [0.060, 0.085, 0.405, 0.365];
posC2 = [0.545, 0.085, 0.395, 0.365];

c_teal   = [0.02, 0.54, 0.40];
c_navy   = [0.12, 0.30, 0.60];
c_amber  = [0.85, 0.44, 0.04];
c_crim   = [0.76, 0.14, 0.18];
c_purple = [0.46, 0.18, 0.62];

% =========================================================================
% PANEL A: 45-DEGREE PARITY SCATTER (NZ_DUNEDIN1972 & FI_FBC1987 MANIFOLDS)
% =========================================================================
axA = axes('Parent', fig, 'Position', posA, 'FontName', font_sans);
hold(axA, 'on'); grid(axA, 'on'); box(axA, 'on');

MNZ = A.Manifold_NZ;
MFI = A.Manifold_FI;
lim_hi = ceil(max([MNZ.Structural_CE_Pct; MNZ.Surrogate_CE_Pct]) * 1.14);

patch(axA, [0, lim_hi, lim_hi, 0], [-0.75, lim_hi - 0.75, lim_hi + 0.75, 0.75], ...
    [0.88, 0.96, 0.92], 'EdgeColor', 'none', 'FaceAlpha', 0.55, 'HandleVisibility', 'off');
plot(axA, [0, lim_hi], [0, lim_hi], 'k--', 'LineWidth', 1.5);
plot(axA, MNZ.Structural_CE_Pct, MNZ.Surrogate_CE_Pct, 'o', 'Color', c_teal, ...
    'MarkerFaceColor', c_teal, 'MarkerSize', 7.5, 'LineWidth', 1.2);
plot(axA, MFI.Structural_CE_Pct, MFI.Surrogate_CE_Pct, 's', 'Color', c_navy, ...
    'MarkerFaceColor', [0.32, 0.56, 0.88], 'MarkerSize', 7.5, 'LineWidth', 1.2);

% Highlight SS2 endpoints to make NZ vs FI Cunha-Heckman diminishing returns unmistakable:
plot(axA, A.CE_SS2_NZ_Pct, MNZ.Surrogate_CE_Pct(end), 'p', 'Color', 'k', ...
    'MarkerFaceColor', c_amber, 'MarkerSize', 12.5, 'LineWidth', 1.3, 'HandleVisibility', 'off');
plot(axA, A.CE_SS2_FI_Pct, MFI.Surrogate_CE_Pct(end), 'p', 'Color', 'k', ...
    'MarkerFaceColor', c_purple, 'MarkerSize', 12.0, 'LineWidth', 1.3, 'HandleVisibility', 'off');

text(axA, lim_hi * 0.52, lim_hi * 0.19, ...
    sprintf(['Parity Diagnostics (N = 24 Regimes):\n' ...
             'R^2 = %.4f | RMSE = %.2f pp CE\n' ...
             'Max |Err| = %.2f pp | Sign Agree = %.0f%%\n' ...
             'Regional Kendall tau = %.2f (NZ) / %.2f (FI)\n' ...
             'FI / NZ SS2 Ratio = %.2fx (+%.1f%% vs +%.1f%%)'], ...
    A.R_Squared, A.RMSE_CE_pp, A.Max_Abs_Error_pp, A.Sign_Agreement_Pct, ...
    A.RegConcordance_NZ.SS2_Kendall_Tau, A.RegConcordance_FI.SS2_Kendall_Tau, ...
    A.FI_to_NZ_SS2_Ratio, A.CE_SS2_FI_Pct, A.CE_SS2_NZ_Pct), ...
    'Interpreter', 'none', 'FontName', font_sans, 'FontSize', 7.6, 'FontWeight', 'bold', ...
    'Color', [0.10, 0.24, 0.18], 'BackgroundColor', [0.97, 1.00, 0.98], 'EdgeColor', c_teal, 'Margin', 3.0);

xlim(axA, [-0.5, lim_hi]); ylim(axA, [-0.5, lim_hi]);
itemsA = { ...
    '--', [0 0 0], 1.5, 'none', 'Exact 45-Degree Parity (+/-0.75 pp Gate Shaded)'; ...
    'none', c_teal, 1.2, 'o',   sprintf('NZ_Dunedin1972 12 Regimes (SS2 = +%.2f%% CE)', A.CE_SS2_NZ_Pct); ...
    'none', c_navy, 1.2, 's',   sprintf('FI_FBC1987 12 Regimes (SS2 = +%.2f%% CE, Diminishing Returns)', A.CE_SS2_FI_Pct)};
metaA = igw_smart_incanvas_legend(axA, itemsA, struct('FontSize', 6.8, 'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));

xlabel(axA, 'Tier 1 Solved Spatial OLG-GE Welfare (CE %)', 'FontName', font_sans, 'FontSize', 9.5, 'FontWeight', 'bold');
ylabel(axA, 'Tier 2 Policy Surrogate Surface Welfare (CE %)', 'FontName', font_sans, 'FontSize', 9.5, 'FontWeight', 'bold');
title(axA, sprintf('A. Endpoint & Sub-Coalition Parity: Surrogate vs. 5D GE (R^2 = %.4f, RMSE = %.2f pp)', A.R_Squared, A.RMSE_CE_pp), ...
    'Interpreter', 'none', 'FontName', font_sans, 'FontSize', 10.1, 'FontWeight', 'bold');

% =========================================================================
% PANEL B: 60-YEAR COHORT STOCK-FLOW TRANSITION VS. ANALYTICAL SPLINE
% =========================================================================
axB = axes('Parent', fig, 'Position', posB, 'FontName', font_sans);
yyaxis(axB, 'left'); hold(axB, 'on'); grid(axB, 'on'); box(axB, 'on');

DT  = A.Dynamic_Audit.Trajectory_Table;
yrD = DT.Year;
plot(axB, yrD, DT.Structural_StockFlow_Welfare_CE_Pct, '-',  'Color', c_teal, 'LineWidth', 2.9);
plot(axB, yrD, DT.Analytical_Spline_Welfare_CE_Pct,    '--', 'Color', c_navy, 'LineWidth', 2.3);
ylim(axB, [0, max(DT.Analytical_Spline_Welfare_CE_Pct) * 1.26]);
ylabel(axB, 'Realized Welfare Path (CE %)', 'FontName', font_sans, 'FontSize', 9.5, 'FontWeight', 'bold');
set(vfi_active_ax(axB), 'YColor', [0.12, 0.12, 0.12]);

yyaxis(axB, 'right'); hold(axB, 'on');
plot(axB, yrD, DT.Structural_StockFlow_Debt_PctGDP, '-',  'Color', c_amber,  'LineWidth', 2.6);
plot(axB, yrD, DT.Analytical_Spline_Debt_PctGDP,    ':',  'Color', c_purple, 'LineWidth', 2.3);
ylim(axB, [min(DT.Structural_StockFlow_Debt_PctGDP) - 6.0, max(DT.Structural_StockFlow_Debt_PctGDP) + 12.0]);
ylabel(axB, 'Sovereign Debt Stock B_t (% of GDP)', 'FontName', font_sans, 'FontSize', 9.5, 'FontWeight', 'bold');
set(vfi_active_ax(axB), 'YColor', c_amber, 'Color', 'none');

xlim(axB, [0, 60]);
itemsB = { ...
    '-',  c_teal,   2.9, 'none', sprintf('Cohort Stock-Flow Welfare (RMSE = %.2f pp)', A.Dynamic_Audit.Welfare_Spline_RMSE_pp); ...
    '--', c_navy,   2.3, 'none', 'Table 20 Analytical Welfare Spline'; ...
    '-',  c_amber,  2.6, 'none', sprintf('Stock-Flow Debt B_{t+1}=(1+r)B_t+G-Rev (Res %.1e)', A.Dynamic_Audit.Max_StockFlow_Identity_Residual); ...
    ':',  c_purple, 2.3, 'none', sprintf('Table 21 Debt Spline (RMSE = %.2f%% GDP)', A.Dynamic_Audit.Debt_Spline_RMSE_PctGDP)};
metaB = igw_smart_incanvas_legend(axB, itemsB, struct('FontSize', 6.5, 'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));

xlabel(axB, 'Transition Horizon (Years 0-60 Post-Launch)', 'FontName', font_sans, 'FontSize', 9.4, 'FontWeight', 'bold');
title(axB, 'B. Dynamic Stock-Flow Cohort & Sovereign Debt Law vs. Analytical Splines', ...
    'Interpreter', 'none', 'FontName', font_sans, 'FontSize', 10.1, 'FontWeight', 'bold');

% =========================================================================
% PANEL C1: 4-LANE SHAPLEY ATTRIBUTION PARITY (5D GE VS. SURROGATE)
% =========================================================================
axC1 = axes('Parent', fig, 'Position', posC1, 'FontName', font_sans);
hold(axC1, 'on'); grid(axC1, 'on'); box(axC1, 'on');

ShNZ = A.Shapley_NZ;
ShFI = A.Shapley_FI;
b_sh = bar(axC1, 1:4, [ShNZ.Structural_Shapley_CE_Pct, ShNZ.Surrogate_Shapley_CE_Pct, ...
                       ShFI.Structural_Shapley_CE_Pct, ShFI.Surrogate_Shapley_CE_Pct], 'grouped', 'BarWidth', 0.80);
set(b_sh(1), 'FaceColor', c_teal);
set(b_sh(2), 'FaceColor', [0.52, 0.84, 0.72]);
set(b_sh(3), 'FaceColor', c_navy);
set(b_sh(4), 'FaceColor', [0.56, 0.72, 0.94]);

set(axC1, 'XTick', 1:4, 'XTickLabel', {'Lane 1: ECE/Mentor', 'Lane 2: Housing/Grant', 'Lane 3: Firm z_h', 'Lane 4: Debt/Tax'}, ...
    'TickLabelInterpreter', 'none', 'FontSize', 8.5, 'FontWeight', 'bold');
xlim(axC1, [0.4, 4.6]);
ylim(axC1, [0, max(ShNZ.Structural_Shapley_CE_Pct) * 1.32]);

itemsC1 = { ...
    'bar', c_teal,              1.0, 'none', 'NZ Structural 5D GE Shapley (CE %)'; ...
    'bar', [0.52, 0.84, 0.72],  1.0, 'none', sprintf('NZ Surrogate Shapley (Max |d| = %.2f pp)', A.Max_Shapley_Diff_NZ_pp); ...
    'bar', c_navy,              1.0, 'none', 'FI_FBC1987 Structural GE Shapley (CE %)'; ...
    'bar', [0.56, 0.72, 0.94],  1.0, 'none', sprintf('FI_FBC1987 Surrogate Shapley (Max |d| = %.2f pp)', A.Max_Shapley_Diff_FI_pp)};
metaC1 = igw_smart_incanvas_legend(axC1, itemsC1, struct('FontSize', 6.6, 'PreferLocs', {{'northeast'}}, 'AutoExpandY', false));

ylabel(axC1, '2^4 Shapley-Owen Attribution (CE %)', 'FontName', font_sans, 'FontSize', 9.5, 'FontWeight', 'bold');
title(axC1, 'C1. 4-Lane Shapley Attribution Concordance & FI Stage-1 Saturation', ...
    'Interpreter', 'none', 'FontName', font_sans, 'FontSize', 10.1, 'FontWeight', 'bold');

% =========================================================================
% PANEL C2: PURE STACK-1 HUMAN-CAPITAL BCR VS. WHOLE-COMPACT FISCAL RATIO
% =========================================================================
axC2 = axes('Parent', fig, 'Position', posC2, 'FontName', font_sans);
hold(axC2, 'on'); grid(axC2, 'on'); box(axC2, 'on');

CBN = A.CBAx_NZ;
CBF = A.CBAx_FI;
bcr_mat = [ ...
    CBN.Pure_Stack1_BCR_2pct_Full,     CBN.Pure_Stack1_BCR_2pct_At_50Pct,     CBN.Pure_Stack1_BCR_8pct_Full,     CBN.WholeCompact_Ratio_2pct_Full; ...
    CBF.Pure_Stack1_BCR_2pct_Full,     CBF.Pure_Stack1_BCR_2pct_At_50Pct,     CBF.Pure_Stack1_BCR_8pct_Full,     CBF.WholeCompact_Ratio_2pct_Full];

b_cb = bar(axC2, 1:2, bcr_mat, 'grouped', 'BarWidth', 0.76);
set(b_cb(1), 'FaceColor', c_teal);
set(b_cb(2), 'FaceColor', c_navy);
set(b_cb(3), 'FaceColor', c_crim);
set(b_cb(4), 'FaceColor', c_amber);
yline(axC2, 1.0, 'k--', 'LineWidth', 1.4, 'HandleVisibility', 'off');

set(axC2, 'XTick', 1:2, 'XTickLabel', { ...
    sprintf('NZ_Dunedin1972 (psi*_2%% = %.0f%%)', 100*CBN.Pure_Stack1_Psi_Breakeven_2pct), ...
    sprintf('FI_FBC1987 (psi*_2%% = %.0f%%)',     100*CBF.Pure_Stack1_Psi_Breakeven_2pct)}, ...
    'TickLabelInterpreter', 'none', 'FontSize', 8.8, 'FontWeight', 'bold');
xlim(axC2, [0.45, 2.55]);
ylim(axC2, [0, max(bcr_mat(:)) * 1.32]);

itemsC2 = { ...
    'bar', c_teal,  1.0, 'none', sprintf('Pure Stack-1 BCR @ 2%% SRTP (NZ %.2fx, eng_A=0)', CBN.Pure_Stack1_BCR_2pct_Full); ...
    'bar', c_navy,  1.0, 'none', sprintf('Pure Stack-1 @ 50%% Quebec Haircut (NZ %.2fx)', CBN.Pure_Stack1_BCR_2pct_At_50Pct); ...
    'bar', c_crim,  1.0, 'none', sprintf('Pure Stack-1 @ 8%% Hurdle (NZ %.2fx: Circular 2024/15 Tension)', CBN.Pure_Stack1_BCR_8pct_Full); ...
    'bar', c_amber, 1.0, 'none', sprintf('Whole-Compact Fiscal Ratio Memo (NZ %.2fx, incl. eng_A)', CBN.WholeCompact_Ratio_2pct_Full)};
metaC2 = igw_smart_incanvas_legend(axC2, itemsC2, struct('FontSize', 6.5, 'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));

ylabel(axC2, 'Year-5 Recognised Fiscal Benefit-Cost Ratio (x)', 'FontName', font_sans, 'FontSize', 9.5, 'FontWeight', 'bold');
title(axC2, 'C2. Strict CBAx Attribution: Pure Stack-1 ECE BCR vs. Whole-Compact Memo', ...
    'Interpreter', 'none', 'FontName', font_sans, 'FontSize', 10.1, 'FontWeight', 'bold');

fig_path = fullfile(OutputDir, sprintf('Fig_Structural_Vs_Surrogate_Fidelity_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, fig_path, 300);
if strcmpi(vis_m, 'off') && ishghandle(fig), close(fig); end

Out = A;
Out.FigurePath = fig_path;
Out.LegendMeta = [metaA, metaB, metaC1, metaC2];
end
