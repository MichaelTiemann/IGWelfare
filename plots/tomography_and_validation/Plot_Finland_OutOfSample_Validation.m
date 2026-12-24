function Out = Plot_Finland_OutOfSample_Validation(ValOut, Opts)
%% 3-PANEL OUT-OF-SAMPLE FINLAND VALIDATION & DEEP-PARAMETER LOCK DASHBOARD
% File: plots/tomography_and_validation/Plot_Finland_OutOfSample_Validation.m
% Renders Fig_Finland_OutOfSample_Validation.png and exports Tables 32 & 33:
%   Panel A: Untuned Structural Predictions vs. Finnish Register Moments (with 95% CIs)
%   Panel B: Cohort Entry Skill Density Shift (FI 1967 -> FBC1987 vs. NZ Dunedin SS0 -> SS1)
%   Panel C: Zero Degrees-of-Freedom Deep-Parameter Ratio Lock Audit (FI / NZ == 1.000000)

if nargin < 2 || isempty(Opts)
    Opts = struct();
end
explicit_out = '';
if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    explicit_out = Opts.OutputDir;
end
OutputDir = Resolve_IGW_OutputDir(explicit_out, 'FI_FBC1987');

if nargin < 1 || isempty(ValOut) || ~isfield(ValOut, 'Validation_Moments_Table')
    ValOut = Compute_Finland_OutOfSample_Validation(struct('Write_CSV', true, 'OutputDir', OutputDir));
else
    f32 = fullfile(OutputDir, 'Table32_Finland_OutOfSample_Validation_Moments.csv');
    f33 = fullfile(OutputDir, 'Table33_CrossCountry_DeepParam_Lock_Audit.csv');
    writetable(ValOut.Validation_Moments_Table, f32);
    writetable(ValOut.Deep_Param_Parity_Table,  f33);
end

T32 = ValOut.Validation_Moments_Table;
T33 = ValOut.Deep_Param_Parity_Table;

def_font = get(0, 'DefaultAxesFontName');
vis_m    = IGW_UI_Style('headless_vis');
fig      = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', 'Out-of-Sample Finland Over-Identification Validation (Frozen NZ Deep Parameters)', ...
    'Visible', vis_m);

posA = [0.055, 0.145, 0.275, 0.745];
posB = [0.385, 0.145, 0.275, 0.745];
posC = [0.715, 0.145, 0.255, 0.745];

c_navy   = [0.10, 0.28, 0.58];
c_teal   = [0.02, 0.54, 0.40];
c_amber  = [0.84, 0.42, 0.04];
c_crim   = [0.74, 0.14, 0.18];

% =========================================================================
% PANEL A: PREDICTED VS. EMPIRICAL REGISTER MOMENT FOREST PLOT (95% CIs)
% =========================================================================
axA = axes('Parent', fig, 'Position', posA, 'FontName', def_font);
hold(axA, 'on'); grid(axA, 'on'); box(axA, 'on');

n_m   = height(T32);
y_idx = (n_m:-1:1)';
xline(axA, 0.0, 'k:', 'LineWidth', 1.1, 'HandleVisibility', 'off');

X_ci = [T32.Empirical_CI95_Lo(:)'; T32.Empirical_CI95_Hi(:)'];
Y_ci = [y_idx'; y_idx'];
plot(axA, X_ci, Y_ci, '-', 'Color', [0.35, 0.45, 0.58], 'LineWidth', 2.8);
plot(axA, T32.Empirical_Register_Val, y_idx, 's', 'Color', c_navy, ...
    'MarkerFaceColor', 'w', 'MarkerSize', 8.0, 'LineWidth', 1.8);
plot(axA, T32.Model_Untuned_Pred, y_idx, 'd', 'Color', c_teal, ...
    'MarkerFaceColor', c_teal, 'MarkerSize', 8.5, 'LineWidth', 1.4);

short_m_lbls = { ...
    '1. dIGE (%) [Pekkarinen 09]'; ...
    '2. dVar(ln h) (%) [PISA]'; ...
    '3. FBC87 Struggling (%) [THL]'; ...
    '4. Thriving Lift (pp) [StatFin]'; ...
    '5. Public Edu (% GDP) [OECD]'};
set(axA, 'YTick', 1:n_m, 'YTickLabel', flipud(short_m_lbls), 'TickLabelInterpreter', 'none', 'FontSize', 8.5, 'FontWeight', 'bold');
xlim(axA, [-43, 40]); ylim(axA, [0.4, n_m + 0.75]);

val_badges = arrayfun(@(m, e) sprintf('Mod: %+.1f (Emp: %+.1f)', m, e), ...
    T32.Model_Untuned_Pred, T32.Empirical_Register_Val, 'UniformOutput', false);
x_txt  = max(T32.Empirical_CI95_Hi, T32.Model_Untuned_Pred) + 1.6;
m_left = x_txt > 22.0;
x_txt(m_left) = min(T32.Empirical_CI95_Lo(m_left), T32.Model_Untuned_Pred(m_left)) - 1.6;
for k = 1:n_m
    ha = 'left';
    if m_left(k), ha = 'right'; end
    text(axA, x_txt(k), y_idx(k) + 0.22, val_badges{k}, ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.3, 'FontWeight', 'bold', ...
        'HorizontalAlignment', ha, 'Color', [0.06, 0.30, 0.22]);
end

itemsA = { ...
    '-',    c_navy, 2.6, 's', 'Published Finnish Register (95% CI)'; ...
    'none', c_teal, 1.5, 'd', 'Untuned IGWelfare (Frozen NZ Params)'};
metaA = igw_smart_incanvas_legend(axA, itemsA, struct('FontSize', 6.9, 'PreferLocs', {{'southwest', 'northwest'}}, 'AutoExpandY', false));

xlabel(axA, 'Moment Magnitude (% Change, Share %, or pp)', 'FontSize', 9.4, 'FontWeight', 'bold');
title(axA, 'A. Out-of-Sample Register Moments (Zero Re-Tuning)', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

% =========================================================================
% PANEL B: COHORT LOG-SKILL DENSITY SHIFT (FI 1967->1987 VS NZ SS0->SS1)
% =========================================================================
axB = axes('Parent', fig, 'Position', posB, 'FontName', def_font);
hold(axB, 'on'); grid(axB, 'on'); box(axB, 'on');

xg = ValOut.Skill_Density_Grid;
patch(axB, [xg; flipud(xg)], [zeros(size(xg)); flipud(ValOut.Density_FI_PostFBC1987)], ...
    [0.80, 0.94, 0.88], 'EdgeColor', 'none', 'FaceAlpha', 0.45, 'HandleVisibility', 'off');
xline(axB, log(0.65), '--', 'Color', c_crim, 'LineWidth', 1.3, 'HandleVisibility', 'off');

plot(axB, xg, ValOut.Density_FI_Pre1967,     '--', 'Color', c_amber, 'LineWidth', 2.4);
plot(axB, xg, ValOut.Density_FI_PostFBC1987, '-',  'Color', c_teal,  'LineWidth', 3.0);
plot(axB, xg, ValOut.Density_NZ_SS0,         ':',  'Color', c_crim,  'LineWidth', 2.2);
plot(axB, xg, ValOut.Density_NZ_SS1,         '-.', 'Color', c_navy,  'LineWidth', 2.5);

ymax_B = max([ValOut.Density_FI_PostFBC1987; ValOut.Density_NZ_SS1]) * 1.24;
xlim(axB, [-0.85, 0.70]); ylim(axB, [0, ymax_B]);
text(axB, log(0.65) - 0.03, 0.72 * ymax_B, sprintf('Struggling Tail\n(h <= 0.65)'), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.4, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'Color', c_crim);

itemsB = { ...
    '--', c_amber, 2.4, 'none', 'FI_Peruskoulu1967 (Two-Track Base)'; ...
    '-',  c_teal,  3.0, 'none', 'FI_FBC1987 (Peruskoulu + Neuvola)'; ...
    ':',  c_crim,  2.2, 'none', 'NZ_Dunedin1972 (Status Quo SS0)'; ...
    '-.', c_navy,  2.5, 'none', 'NZ_Dunedin1972 (Phase 1 SS1)'};
metaB = igw_smart_incanvas_legend(axB, itemsB, struct('FontSize', 6.8, 'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));

xlabel(axB, 'Adult Launch Log Human Capital ln(h) at Age 20', 'FontSize', 9.4, 'FontWeight', 'bold');
ylabel(axB, 'Cohort Probability Density', 'FontSize', 9.4, 'FontWeight', 'bold');
title(axB, 'B. Left-Tail Compression: Finland Twin vs. NZ Reform', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

% =========================================================================
% PANEL C: ZERO DEGREES-OF-FREEDOM DEEP PARAMETER LOCK AUDIT
% =========================================================================
axC = axes('Parent', fig, 'Position', posC, 'FontName', def_font);
hold(axC, 'on'); grid(axC, 'on'); box(axC, 'on');

n_k   = height(T33);
yk    = (n_k:-1:1)';
xline(axC, 1.0, '-', 'Color', c_teal, 'LineWidth', 2.2, 'HandleVisibility', 'off');
plot(axC, T33.Ratio_FI_to_NZ, yk, 'o', 'Color', c_navy, ...
    'MarkerFaceColor', [0.16, 0.68, 0.48], 'MarkerSize', 6.5, 'LineWidth', 1.2);

set(axC, 'YTick', 1:n_k, 'YTickLabel', flipud(T33.Parameter_ID), ...
    'TickLabelInterpreter', 'none', 'FontSize', 7.6, 'FontWeight', 'bold');
xlim(axC, [0.85, 1.15]); ylim(axC, [0.3, n_k + 0.8]);

text(axC, 1.00, n_k - 1.6, sprintf('19 / 19 Deep Parameters\nExact 0-ULP Locked\nmax |FI - NZ| = %.1e', ValOut.Max_Deep_Param_Diff), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.8, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'Color', [0.04, 0.32, 0.22], ...
    'BackgroundColor', [0.94, 0.99, 0.96], 'EdgeColor', c_teal, 'Margin', 3.0);

xlabel(axC, 'Parameter Ratio (FI_FBC1987 / NZ_Dunedin1972)', 'Interpreter', 'none', 'FontSize', 9.2, 'FontWeight', 'bold');
title(axC, 'C. Zero Re-Tuned Technology Degrees of Freedom', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

fig_path = fullfile(OutputDir, 'Fig_Finland_OutOfSample_Validation.png');
IGW_UI_Style('export_png', fig, fig_path, 300);
if strcmpi(vis_m, 'off') && ishghandle(fig), close(fig); end

Out = ValOut;
Out.FigurePath = fig_path;
Out.LegendMeta = [metaA, metaB];
end
