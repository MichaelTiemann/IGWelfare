function Out = Plot_TransitionCohort_Welfare_ByAge(Params, Sol_Struct, Opts)
%% 4-PANEL TRANSITION-COHORT WELFARE BY AGE, POST-CAP TAX BASE & VOTING APPROVAL DASHBOARD
% File: plots/fiscal_and_distributional/Plot_TransitionCohort_Welfare_ByAge.m
% Renders Fig_TransitionCohort_Incidence_And_TaxBase_<AnchorTag>.png:
%   Panel A (Top-Left)    : Auerbach-Kotlikoff Transition-Cohort CE_rem Curve (Age 85 -> Newborn -> +40 Yrs)
%   Panel B (Top-Right)   : Leveraged Recent Homebuyers (Ages 30-44) vs. Provincial Owners Decomposition
%   Panel C (Bottom-Left) : Post-Capitalization Property/Land Tax-Base Waterfall (Zero Double-Counting)
%   Panel D (Bottom-Right): Voting-Age Electorate Approval Share (%) Across Regions & 6 Personas

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct('dt', 3));
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Kahui_ECE_13x5')
    Params = Configure_TimeGrid_Params(Params);
end
if nargin < 2, Sol_Struct = []; end
if nargin < 3 || isempty(Opts), Opts = struct(); end

explicit_out = '';
if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    explicit_out = Opts.OutputDir;
end
OutputDir = Resolve_IGW_OutputDir(explicit_out, Params.Profile_ID);
AnchorTag = Params.Calibration_Anchor;

led_opts           = Opts;
led_opts.Write_CSV = true;
led_opts.OutputDir = OutputDir;
C = Compute_Cohort_Incidence_And_TaxBase_Ledger(Params, Sol_Struct, led_opts);

def_font = get(0, 'DefaultAxesFontName');
vis_m    = IGW_UI_Style('headless_vis');
fig      = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('Transition-Cohort Incidence & Post-Capitalization Tax-Base Audit (%s)', AnchorTag), ...
    'Visible', vis_m);

posA = [0.060, 0.560, 0.405, 0.365];
posB = [0.545, 0.560, 0.395, 0.365];
posC = [0.060, 0.080, 0.405, 0.365];
posD = [0.545, 0.080, 0.395, 0.365];

c_teal   = [0.02, 0.54, 0.40];
c_navy   = [0.12, 0.30, 0.60];
c_amber  = [0.85, 0.44, 0.04];
c_crim   = [0.76, 0.14, 0.18];
c_slate  = [0.35, 0.44, 0.54];

% =========================================================================
% PANEL A: AUERBACH-KOTLIKOFF TRANSITION-COHORT CE_rem CURVE
% =========================================================================
axA = axes('Parent', fig, 'Position', posA, 'FontName', def_font);
hold(axA, 'on'); grid(axA, 'on'); box(axA, 'on');

x_eyr = C.Cohort_Entry_Yr;
yline(axA, 0.0, 'k-',  'LineWidth', 1.2, 'HandleVisibility', 'off');
xline(axA, 0.0, 'k--', 'LineWidth', 1.3, 'HandleVisibility', 'off');

patch(axA, [x_eyr; flipud(x_eyr)], [C.CE_Day1_Nat; flipud(C.CE_Phased_Nat)], ...
    [0.80, 0.94, 0.88], 'EdgeColor', 'none', 'FaceAlpha', 0.50, 'HandleVisibility', 'off');

plot(axA, x_eyr, C.CE_Aust0B_Nat, '-.', 'Color', c_crim,  'LineWidth', 2.4);
plot(axA, x_eyr, C.CE_Day1_Nat,   '--o','Color', c_amber, 'LineWidth', 2.3, 'MarkerSize', 4.5);
plot(axA, x_eyr, C.CE_Phased_Nat, '-s', 'Color', c_teal,  'LineWidth', 3.0, 'MarkerFaceColor', c_teal, 'MarkerSize', 5.0);

xlim(axA, [-67, 42]);
yA_lo = min([C.CE_Aust0B_Nat; C.CE_Day1_Nat]) - 2.5;
yA_hi = max(C.CE_Phased_Nat) * 1.22;
ylim(axA, [floor(yA_lo), ceil(yA_hi)]);
set(axA, 'XTick', [-60, -40, -20, 0, 20, 40], ...
    'XTickLabel', {'Age 80 (t0)', 'Age 60 (t0)', 'Age 40 (t0)', 'Age 20 (t0)', 'Entry +20', 'Entry +40'}, ...
    'TickLabelInterpreter', 'none', 'FontSize', 8.4, 'FontWeight', 'bold');

itemsA = { ...
    '-',  c_teal,  3.0, 's',    '10-Yr Ramp + P80 Homestead Shield + K_pub'; ...
    '--', c_amber, 2.3, 'o',    'Unphased Day-1 Full Wealth/Cap Shock'; ...
    '-.', c_crim,  2.4, 'none', sprintf('Track 0B: %s Tax-Stabilized Austerity', Params.Fiscal_Baseline_Label)};
metaA = igw_smart_incanvas_legend(axA, itemsA, struct('FontSize', 6.8, 'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));

xlabel(axA, 'Incumbent Voter Age at Launch (t = 0)  |  Post-Launch Entry Cohorts ->', 'FontSize', 9.3, 'FontWeight', 'bold');
ylabel(axA, 'Remaining-Lifetime Welfare Change CE_rem (%)', 'Interpreter', 'none', 'FontSize', 9.4, 'FontWeight', 'bold');
title(axA, 'A. Auerbach-Kotlikoff Cohort Incidence: Voters Alive at t=0 vs. Future Cohorts', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

% =========================================================================
% PANEL B: LEVERAGED RECENT BUYERS (AGES 30-44) VS. PROVINCIAL HOMEOWNERS
% =========================================================================
axB = axes('Parent', fig, 'Position', posB, 'FontName', def_font);
hold(axB, 'on'); grid(axB, 'on'); box(axB, 'on');

yline(axB, 0.0, 'k-', 'LineWidth', 1.1, 'HandleVisibility', 'off');
PT = C.Persona_Table;
matB = [PT.Track0B_Austerity_CE_Pct, PT.Unphased_Day1_CE_Pct, PT.Phased_10Yr_P80_CE_Pct];
bB   = bar(axB, 1:6, matB, 'grouped', 'BarWidth', 0.80);
set(bB(1), 'FaceColor', c_crim);
set(bB(2), 'FaceColor', c_amber);
set(bB(3), 'FaceColor', c_teal);

p_short = {'1. Young Renters', '2. Leveraged 30-44', '3. Working Parents', ...
           '4. Provincial/Farms', '5. Pre-Retire 50-64', '6. Retirees 65+'};
xlim(axB, [0.4, 6.6]);
ylim(axB, [min(matB(:)) - 2.5, max(matB(:)) * 1.30]);
set(axB, 'XTick', 1:6, 'XTickLabel', p_short, 'TickLabelInterpreter', 'none', 'FontSize', 8.2, 'FontWeight', 'bold');

itemsB = { ...
    'bar', c_crim,  1.0, 'none', 'Track 0B Tax-Cap Austerity'; ...
    'bar', c_amber, 1.0, 'none', 'Unphased Day-1 Wealth/Cap Shock'; ...
    'bar', c_teal,  1.0, 'none', 'Phased 10-Yr Ramp + P80 Shield'};
metaB = igw_smart_incanvas_legend(axB, itemsB, struct('FontSize', 6.8, 'PreferLocs', {{'northeast', 'northwest'}}, 'AutoExpandY', false));

ylabel(axB, 'Remaining-Lifetime CE_rem (%)', 'Interpreter', 'none', 'FontSize', 9.4, 'FontWeight', 'bold');
title(axB, 'B. Six Voter Personas at t=0: Protecting Leveraged 30-44 Buyers & Pre-Retirees', ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

% =========================================================================
% PANEL C: POST-CAPITALIZATION TAX-BASE & OMEGA_REINV WATERFALL VERIFIER
% =========================================================================
axC = axes('Parent', fig, 'Position', posC, 'FontName', def_font);
yyaxis(axC, 'left'); hold(axC, 'on'); grid(axC, 'on'); box(axC, 'on');

TB = C.TaxBase_Audit;
base_bars = [TB.Gross_PreCap_Base_BCurr; TB.PostCap_Gross_Base_BCurr; TB.Net_PostCap_Taxable_BCurr; TB.Pure_LVT_LandBase_BCurr];
bC1 = bar(axC, (1:4)', base_bars, 0.58, 'FaceColor', c_navy); %#ok<NASGU>
ylim(axC, [0, max(base_bars) * 1.25]);
ylabel(axC, sprintf('Property / Land Tax Base (%s B)', C.Currency_ISO), 'Interpreter', 'none', 'FontSize', 9.4, 'FontWeight', 'bold');
set(vfi_active_ax(axC), 'YColor', c_navy);

yyaxis(axC, 'right'); hold(axC, 'on');
rev_pts = [TB.Naive_PreCap_Shielded_Rev_B; TB.Booked_TauA_Rev_BCurr; TB.Verified_Net_Fiscal_Balance_B; TB.Pure_LVT_Effective_Rev_BCurr];
plot(axC, (1:4)', rev_pts, '-d', 'Color', c_teal, 'MarkerFaceColor', c_teal, 'LineWidth', 2.8, 'MarkerSize', 8.0);
ylim(axC, [0, max(rev_pts) * 1.35]);
ylabel(axC, sprintf('Annual Verified Revenue (%s B/yr)', C.Currency_ISO), 'Interpreter', 'none', 'FontSize', 9.4, 'FontWeight', 'bold');
set(vfi_active_ax(axC), 'YColor', c_teal, 'Color', 'none');

xlim(axC, [0.4, 4.6]);
set(axC, 'XTick', 1:4, 'XTickLabel', {'1. Pre-Cap Gross', '2. Post-Cap (-dQ)', ...
    sprintf('3. Net Post-Cap P%.0f', C.Exempt_Percentile), '4. Pure Unimpr. LVT'}, ...
    'TickLabelInterpreter', 'none', 'FontSize', 8.5, 'FontWeight', 'bold');

itemsC = { ...
    'bar', c_navy, 1.0, 'none', sprintf('Equilibrium Capital Base (%s B, Left)', C.Currency_ISO); ...
    '-',   c_teal, 2.8, 'd',    sprintf('Verified Annual Revenue (%s B/yr, Right)', C.Currency_ISO)};
metaC = igw_smart_incanvas_legend(axC, itemsC, struct('FontSize', 6.8, 'PreferLocs', {{'northeast'}}, 'AutoExpandY', false));

title(axC, sprintf('C. Post-Capitalization Tax Verifier: %s%.1fB Omega_reinv/Wave (0.00 Overstatement)', ...
    C.Currency_Symbol, TB.Omega_Reinv_Per_Wave_BCurr), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

% =========================================================================
% PANEL D: VOTING-AGE ELECTORATE APPROVAL SHARE (%) BY REGION & NATIONAL
% =========================================================================
axD = axes('Parent', fig, 'Position', posD, 'FontName', def_font);
hold(axD, 'on'); grid(axD, 'on'); box(axD, 'on');

yline(axD, 50.0, 'k--', 'LineWidth', 1.3, 'HandleVisibility', 'off');
yline(axD, 75.0, ':',   'Color', c_teal, 'LineWidth', 1.3, 'HandleVisibility', 'off');

reg5  = [C.Regions(:)', {'National'}];
ap_m  = [ ...
    C.Approve_Aust0B_Reg_Pct(:), C.Approve_Day1_Reg_Pct(:), C.Approve_Phased_Reg_Pct(:); ...
    C.Approve_Aust0B_Nat_Pct,    C.Approve_Day1_Nat_Pct,    C.Approve_Phased_Nat_Pct];

bD = bar(axD, 1:5, ap_m, 'grouped', 'BarWidth', 0.76);
set(bD(1), 'FaceColor', c_slate);
set(bD(2), 'FaceColor', c_amber);
set(bD(3), 'FaceColor', c_teal);

xlim(axD, [0.4, 5.6]); ylim(axD, [0, 115]);
set(axD, 'XTick', 1:5, 'XTickLabel', reg5, 'TickLabelInterpreter', 'none', 'FontSize', 8.8, 'FontWeight', 'bold');

itemsD = { ...
    'bar', c_slate, 1.0, 'none', sprintf('Track 0B Tax-Cap Austerity (%.1f%% Nat)', C.Approve_Aust0B_Nat_Pct); ...
    'bar', c_amber, 1.0, 'none', sprintf('Unphased Day-1 Shock (%.1f%% Nat)', C.Approve_Day1_Nat_Pct); ...
    'bar', c_teal,  1.0, 'none', sprintf('10-Yr Ramp + P%.0f Shield (%.1f%% Nat)', C.Exempt_Percentile, C.Approve_Phased_Nat_Pct)};
metaD = igw_smart_incanvas_legend(axD, itemsD, struct('FontSize', 6.8, 'PreferLocs', {{'northwest'}}, 'AutoExpandY', false));

ylabel(axD, 'Voting-Age Population with CE_rem >= 0 (%)', 'Interpreter', 'none', 'FontSize', 9.4, 'FontWeight', 'bold');
title(axD, sprintf('D. %.1f%% Voter Approval (P0-80: %.1f%% | Top 20%%: %.1f%%, Older P85+ CE: %+.1f%%)', ...
    C.Approve_Phased_Nat_Pct, C.Approve_Bottom80_Nat_Pct, C.Approve_Top20_Nat_Pct, C.Mean_OlderP85_Phased_CE_Pct), ...
    'Interpreter', 'none', 'FontName', def_font, 'FontSize', 10.2, 'FontWeight', 'bold');

fig_path = fullfile(OutputDir, sprintf('Fig_TransitionCohort_Incidence_And_TaxBase_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, fig_path, 300);
if strcmpi(vis_m, 'off') && ishghandle(fig), close(fig); end

Out = C;
Out.FigurePath = fig_path;
Out.LegendMeta = [metaA, metaB, metaC, metaD];
end
