function Out = Plot_Doc4_ViewC_Tomographic_Triad(Params, Opts)
%% PLOT_DOC4_VIEWC_TOMOGRAPHIC_TRIAD (DOCUMENT 4 — VIEW C TRIAD & SUSTAINABILITY)
% File: plots/tomography_and_validation/Plot_Doc4_ViewC_Tomographic_Triad.m
% Cross-platform (MATLAB HG2 & GNU Octave) 4-panel A3_landscape publication figure
% in counter-clockwise narrative order (NW -> SW -> SE -> NE):
%   Panel A (NW, Before):    Diagnosis I   — Unfunded Giveaway (Announced C01-C11)
%   Panel B (SW, Show Work): Diagnosis II  — False Austerity Mirage (Unannounced + Env/Sci C21-C29, C31, C32, C51, NDC=0)
%   Panel C (SE, Show Work): Policy Lever  — Sustainability Shock vs. Stewardship (C10, C11, C22, C23, C31, C32, C51)
%   Panel D (NE, After):     Diagnosis III — Productive Incubation (SS1->SS2 50/50 Compact)

if nargin < 1 || isempty(Params)
    Params = Ensure_Workbench_Initialized();
elseif ischar(Params) || isstring(Params)
    Params = Configure_Model_Params(struct('Profile_ID', char(Params), 'dt', 3));
end
if nargin < 2 || isempty(Opts), Opts = struct(); end

if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    OutputDir = char(Opts.OutputDir);
else
    OutputDir = Resolve_IGW_OutputDir('', Params.Profile_ID);
end
AnchorTag = char(Params.Calibration_Anchor);

eOpts = struct('Profile_Tag', AnchorTag, 'Include_OptionB_ViewC', true, 'Skip_Actuarial', true);

S_ann   = Eval_Policy_Surrogate_Surface('announced', eOpts);
S_una   = Eval_Policy_Surrogate_Surface('-c21,-c22,-c23,-c24,-c25,-c26,-c27,-c28,-c29,-c31,-c32,-c51', eOpts);
S_ss2   = Eval_Policy_Surrogate_Surface('ss2', eOpts);
S_sShk  = Eval_Policy_Surrogate_Surface('-c10,-c11,-c22,-c23,-c31,-c32,-c51', eOpts);
S_sRef  = Eval_Policy_Surrogate_Surface('+c10,+c11,+c22,+c23,+c31,+c32,+c51', eOpts);

V_ann  = S_ann.ViewC;
V_una  = S_una.ViewC;
V_ss2  = S_ss2.ViewC;
V_sShk = S_sShk.ViewC;
V_sRef = S_sRef.ViewC;

yr     = V_ann.Years(:);
capY   = @(x) min(250.0, max(0.0, x(:)));

% Palette (matches Document 1G / Document 3 / Policy Mirage Explorer)
c_base  = [0.32, 0.36, 0.42]; % SS0 baseline dashed
c_fix   = [0.85, 0.50, 0.08]; % Fixed-Y0 numerator curve (amber)
c_red   = [0.78, 0.18, 0.18]; % Adverse endogenous curve (crimson)
c_teal  = [0.05, 0.46, 0.36]; % Stewardship / SS2 endogenous curve
c_navy  = [0.13, 0.33, 0.60]; % Accent / threshold

vis_m = IGW_UI_Style('headless_vis');
fig   = IGW_UI_Style('figure_iso', 'A3_landscape', 'Visible', vis_m);

% Counter-clockwise circle: 1=NW (A: Before), 2=SW (B: Show Work 1), 3=SE (C: Show Work 2), 4=NE (D: After)
posCCW = [
    0.065, 0.545, 0.410, 0.355;   % Slot 1: NW (Panel A)
    0.065, 0.095, 0.410, 0.355;   % Slot 2: SW (Panel B)
    0.555, 0.095, 0.410, 0.355;   % Slot 3: SE (Panel C)
    0.555, 0.545, 0.410, 0.355];  % Slot 4: NE (Panel D)

% -------------------------------------------------------------------------
% Slots 1 (NW), 2 (SW), 4 (NE): Three-Diagnosis Numerator / Denominator Triad
% -------------------------------------------------------------------------
triadSpecs = {
    1, V_ann, 'A. Diagnosis I (Before): Unfunded Giveaway (Announced C01-C11)',        c_red,  [0.98, 0.87, 0.87], [0.99, 0.93, 0.82];
    2, V_una, 'B. Diagnosis II (Show Work): False Austerity Mirage (Unann+Env/Sci n=12)', c_red, [0.98, 0.87, 0.87], [0.99, 0.93, 0.82];
    4, V_ss2, 'D. Diagnosis III (After): Productive Incubation (SS1->SS2 50/50)',       c_teal, [0.84, 0.95, 0.91], [0.98, 0.93, 0.83]};

for k = 1:3
    slot    = triadSpecs{k, 1};
    V       = triadSpecs{k, 2};
    ttl     = triadSpecs{k, 3};
    c_end   = triadSpecs{k, 4};
    c_shEnd = triadSpecs{k, 5};
    c_shFix = triadSpecs{k, 6};

    ax = axes('Parent', fig, 'Position', posCCW(slot, :));
    hold(ax, 'on');

    yB0  = capY(V.Debt_B0);
    yFix = capY(V.Debt_FixedY0);
    yEnd = capY(V.Debt_Endo);

    % Shaded wedges: SS0 -> Fixed-Y0 (Fiscal Numerator) & Fixed-Y0 -> Endogenous (Real-GDP Denominator)
    fill(ax, [yr; flipud(yr)], [yB0; flipud(yFix)], c_shFix, 'EdgeColor', 'none', 'FaceAlpha', 0.45);
    fill(ax, [yr; flipud(yr)], [yFix; flipud(yEnd)], c_shEnd, 'EdgeColor', 'none', 'FaceAlpha', 0.55);

    % 250% sovereign market-closure ceiling
    plot(ax, [yr(1), yr(end)], [250, 250], ':', 'Color', [0.45, 0.12, 0.12], 'LineWidth', 1.2);

    hB0  = plot(ax, yr, yB0,  '--', 'Color', c_base, 'LineWidth', 1.8);
    hFix = plot(ax, yr, yFix, '-.', 'Color', c_fix,  'LineWidth', 1.9);
    hEnd = plot(ax, yr, yEnd, '-',  'Color', c_end,  'LineWidth', 2.6);

    % Mark Year 5 (2028) & 250% breach if applicable
    idx28 = find(yr == 2028, 1);
    plot(ax, 2028, yEnd(idx28), 'o', 'MarkerSize', 5.5, 'MarkerFaceColor', c_end, 'MarkerEdgeColor', 'w', 'LineWidth', 0.9);
    if ~isnan(V.Breach_250_Year)
        plot(ax, V.Breach_250_Year, 250.0, 's', 'MarkerSize', 6.5, 'MarkerFaceColor', c_red, 'MarkerEdgeColor', 'w', 'LineWidth', 1.0);
        text(ax, V.Breach_250_Year - 4.0, 236.0, sprintf('250%% closure (%d)', round(V.Breach_250_Year)), ...
            'HorizontalAlignment', 'right', 'FontSize', 8.5, 'FontWeight', 'bold', 'Color', c_red);
    end

    % Compact diagnostic callout box
    idx65 = numel(yr);
    if k == 1
        note = sprintf('4-Yr Cash: %+.1fB | 2065 GDP: %+.1f%%\n2065 Net Debt: %.1f%% (raw %.1f%%)\nSocial CBA Flow-PV: %+.1fB', ...
            V.OBEGAL4Yr_BNZD, V.GDP_Delta_Pct(idx65), yEnd(idx65), V.Debt_Endo(idx65), V.PV25_BNZD);
        boxX = 2024.5; boxY = 187;
    elseif k == 2
        totD = max(1e-6, abs(yEnd(idx65) - yB0(idx65)));
        numPct = round(100.0 * abs(yFix(idx65) - yB0(idx65)) / totD);
        denPct = 100 - numPct;
        note = sprintf('4-Yr Cash: %+.1fB (Mirage) | Yr-5: %.1f%% vs %.1f%%\n2065 Net Debt: %.1f%% (%d%% Num / %d%% Den)\n2065 GDP: %+.1f%% | Social CBA Flow-PV: %+.1fB', ...
            V.OBEGAL4Yr_BNZD, yEnd(idx28), yB0(idx28), yEnd(idx65), numPct, denPct, V.GDP_Delta_Pct(idx65), V.PV25_BNZD);
        boxX = 2024.5; boxY = 187;
    else
        totD = max(1e-6, abs(yEnd(idx65) - yB0(idx65)));
        numPct = round(100.0 * abs(yFix(idx65) - yB0(idx65)) / totD);
        denPct = 100 - numPct;
        note = sprintf('4-Yr Cash: %+.1fB (Stern-Kick) | Yr-5: %.1f%% vs %.1f%%\n2065 Net Debt: %.1f%% (%d%% Num / %d%% Den)\n2065 GDP: %+.1f%% | Social CBA Flow-PV: %+.1fB', ...
            V.OBEGAL4Yr_BNZD, yEnd(idx28), yB0(idx28), yEnd(idx65), numPct, denPct, V.GDP_Delta_Pct(idx65), V.PV25_BNZD);
        boxX = 2024.5; boxY = 187;
    end
    text(ax, boxX, boxY, note, 'FontSize', 8.2, 'Color', [0.12, 0.14, 0.18], ...
        'BackgroundColor', [0.99, 0.99, 0.98], 'EdgeColor', [0.78, 0.80, 0.83], ...
        'Margin', 4, 'VerticalAlignment', 'top');

    xlim(ax, [2023, 2065]);
    ylim(ax, [0, 250]);
    grid(ax, 'on');
    set(ax, 'FontName', 'Helvetica', 'FontSize', 9.0, 'Box', 'on', 'GridAlpha', 0.22);
    title(ax, ttl, 'FontSize', 10.5, 'FontWeight', 'bold', 'Color', [0.10, 0.13, 0.18]);
    ylabel(ax, 'Net Debt / GDP (%)', 'FontSize', 9.5);
    if slot == 2 || slot == 3
        xlabel(ax, 'Year', 'FontSize', 9.5);
    end
    lgd = legend(ax, [hB0, hFix, hEnd], {'SS0 Baseline', 'Fixed-Y0 (D_t / Y_{0,t})', 'Endogenous (D_t / Y_t)'}, ...
        'Location', 'northwest', 'FontSize', 7.8, 'Box', 'off');
    set(lgd, 'Units', 'normalized');
    axPos    = posCCW(slot, :);
    lgdPos   = get(lgd, 'Position');
    y225_fig = axPos(2) + (225.0 / 250.0) * axPos(4);
    set(lgd, 'Position', [axPos(1) + 0.012, y225_fig - 0.5 * lgdPos(4), lgdPos(3), lgdPos(4)]);
end

% -------------------------------------------------------------------------
% Slot 3 (SE): Panel C — Sustainability Shock vs. Stewardship Counterfactual
% -------------------------------------------------------------------------
axC = axes('Parent', fig, 'Position', posCCW(3, :));
hold(axC, 'on');

yB0_c  = capY(V_sShk.Debt_B0);
yShk_c = capY(V_sShk.Debt_Endo);
yRef_c = capY(V_sRef.Debt_Endo);

fill(axC, [yr; flipud(yr)], [yRef_c; flipud(yShk_c)], [0.89, 0.94, 0.96], 'EdgeColor', 'none', 'FaceAlpha', 0.55);
plot(axC, [yr(1), yr(end)], [250, 250], ':', 'Color', [0.45, 0.12, 0.12], 'LineWidth', 1.2);
hB0c  = plot(axC, yr, yB0_c,  '--', 'Color', c_base, 'LineWidth', 1.8);
hShkc = plot(axC, yr, yShk_c, '-',  'Color', c_red,  'LineWidth', 2.5);
hRefc = plot(axC, yr, yRef_c, '-',  'Color', c_teal, 'LineWidth', 2.5);

idx65 = numel(yr);
spreadDebt = yShk_c(idx65) - yRef_c(idx65);
spreadGdp  = V_sRef.GDP_Delta_Pct(idx65) - V_sShk.GDP_Delta_Pct(idx65);
spreadPV25 = V_sRef.PV25_BNZD - V_sShk.PV25_BNZD;

noteC = sprintf(['7-Bill Stewardship Bundle (C10, C11, C22, C23, C31, C32, C51)\n' ...
                 'Shock (-): 4Y %+.1fB | 2065 Debt %.1f%% | GDP %+.1f%% | PV25 %+.1fB\n' ...
                 'Reform (+): 4Y %+.1fB | 2065 Debt %.1f%% | GDP %+.1f%% | PV25 %+.1fB\n' ...
                 'Net Spread: %.1f pp Debt | %+.1f pp GDP | %+.1fB Welfare PV25'], ...
                 V_sShk.OBEGAL4Yr_BNZD, yShk_c(idx65), V_sShk.GDP_Delta_Pct(idx65), V_sShk.PV25_BNZD, ...
                 V_sRef.OBEGAL4Yr_BNZD, yRef_c(idx65), V_sRef.GDP_Delta_Pct(idx65), V_sRef.PV25_BNZD, ...
                 spreadDebt, spreadGdp, spreadPV25);
text(axC, 2024.5, 240, noteC, 'FontSize', 7.8, 'Color', [0.12, 0.14, 0.18], ...
    'BackgroundColor', [0.99, 0.99, 0.98], 'EdgeColor', c_navy, ...
    'Margin', 4, 'VerticalAlignment', 'top');

xlim(axC, [2023, 2065]);
ylim(axC, [0, 250]);
grid(axC, 'on');
set(axC, 'FontName', 'Helvetica', 'FontSize', 9.0, 'Box', 'on', 'GridAlpha', 0.22);
title(axC, 'C. Policy Lever (Show Work): Sustainability Shock vs. Stewardship (7 Bills)', ...
    'FontSize', 10.5, 'FontWeight', 'bold', 'Color', [0.10, 0.13, 0.18]);
xlabel(axC, 'Year', 'FontSize', 9.5);
ylabel(axC, 'Net Debt / GDP (%)', 'FontSize', 9.5);
legend(axC, [hB0c, hShkc, hRefc], {'SS0 Baseline', 'Sustainability Shock (-7 bills)', 'Sustainability Stewardship (+7 bills)'}, ...
    'Location', 'southwest', 'FontSize', 7.8, 'Box', 'off');

% Top banner title (cues NW -> SW -> SE -> NE counter-clockwise flow & NW <-> NE before/after)
annotation(fig, 'textbox', [0.04, 0.935, 0.92, 0.055], ...
    'String', sprintf('IGWelfare View C Economic Tomography (%s): Before/After Across Top (A -> D), Mechanism Below (B -> C)', ...
        strrep(AnchorTag, '_', '\_')), ...
    'EdgeColor', 'none', 'HorizontalAlignment', 'center', ...
    'FontName', 'Helvetica', 'FontSize', 12.2, 'FontWeight', 'bold', 'Color', [0.08, 0.11, 0.16]);

png_path = fullfile(OutputDir, sprintf('Fig_Doc4_ViewC_Tomographic_Triad_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, png_path, 300);
if strcmpi(vis_m, 'off') && ishandle(fig), close(fig); end

Out = struct( ...
    'FigurePNG', png_path, ...
    'Announced', V_ann, ...
    'Unannounced', V_una, ...
    'SS2', V_ss2, ...
    'Sust_Shock', V_sShk, ...
    'Sust_Reform', V_sRef);
end
