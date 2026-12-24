function Out = Plot_Dynamic_Surplus_Portfolio_GE(Params, Opts)
%% 3-PANEL DYNAMIC SOVEREIGN DEBT-SINKING VS. INFRASTRUCTURE REINVESTMENT ARBITRAGE DASHBOARD
% File: plots/fiscal_and_distributional/Plot_Dynamic_Surplus_Portfolio_GE.m
%   Panel A: Year-25 Marginal Social Return Cross-Over R_infra(s) == R_debt(1-s) (NZ vs. Finland)
%   Panel B: 60-Year Endogenous Infrastructure Share s_t* & Capacity-Wall Discipline
%   Panel C: Sovereign Debt (% GDP) & Deferred-Maintenance Backlog Trajectories (GE vs 50/50 vs WishList)

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
elseif ~isfield(Params, 'Profile_ID')
    Params = Configure_TimeGrid_Params(Params);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

explicit_out = '';
if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    explicit_out = char(Opts.OutputDir);
end
OutputDir = Resolve_IGW_OutputDir(explicit_out, Params.Profile_ID);

Port_Primary = Solve_Dynamic_Surplus_Portfolio_GE(Params, struct('Write_CSV', true, 'OutputDir', OutputDir));
P_NZ         = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
P_FI         = Configure_Model_Params(struct('Profile_Name', 'FI_FBC1987',     'dt', 3));
Port_NZ      = Solve_Dynamic_Surplus_Portfolio_GE(P_NZ, struct('Write_CSV', false));
Port_FI      = Solve_Dynamic_Surplus_Portfolio_GE(P_FI, struct('Write_CSV', false));

def_font = get(0, 'DefaultAxesFontName');
vis_m    = IGW_UI_Style('headless_vis');
fig      = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('Dynamic Surplus Portfolio GE Arbitrage (%s)', Params.Profile_ID), ...
    'Visible', vis_m);

c_navy  = [0.10, 0.28, 0.58];
c_teal  = [0.02, 0.54, 0.40];
c_amber = [0.84, 0.42, 0.04];
c_crim  = [0.74, 0.14, 0.18];

% Panel A: Marginal Social Return Arbitrage Cross-Over (NZ ~55/45 vs FI ~19/81)
axA = axes('Parent', fig, 'Position', [0.055, 0.145, 0.270, 0.740], 'FontName', def_font);
hold(axA, 'on'); grid(axA, 'on'); box(axA, 'on');
sg_pct = 100.0 * Port_NZ.Sim_GE.s_Grid_Yr25;
plot(axA, sg_pct, Port_NZ.Sim_GE.R_Infra_Curve_Yr25_Pct, '-',  'Color', c_teal,  'LineWidth', 2.6);
plot(axA, sg_pct, Port_NZ.Sim_GE.R_Debt_Curve_Yr25_Pct,  '--', 'Color', c_teal,  'LineWidth', 2.2);
plot(axA, sg_pct, Port_FI.Sim_GE.R_Infra_Curve_Yr25_Pct, '-',  'Color', c_navy,  'LineWidth', 2.6);
plot(axA, sg_pct, Port_FI.Sim_GE.R_Debt_Curve_Yr25_Pct,  '--', 'Color', c_navy,  'LineWidth', 2.2);
xline(axA, 50.0, 'k:', 'LineWidth', 1.4, 'HandleVisibility', 'off');

itemsA = { ...
    '-',  c_teal, 2.6, 'none', 'NZ R_infra(s) [60% Backlog]'; ...
    '--', c_teal, 2.2, 'none', 'NZ R_debt(1-s) [42% Debt]'; ...
    '-',  c_navy, 2.6, 'none', 'FI R_infra(s) [32.5% Backlog]'; ...
    '--', c_navy, 2.2, 'none', 'FI R_debt(1-s) [84.5% EDP Debt]'};
igw_smart_incanvas_legend(axA, itemsA, struct('FontSize', 6.8, 'PreferLocs', {{'northeast', 'northwest'}}, 'AutoExpandY', true));
xlabel(axA, 'Surplus Share Allocated to Infra s_infra (%)', 'Interpreter', 'none', 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(axA, 'Marginal Social Return (%/yr)', 'FontSize', 9.2, 'FontWeight', 'bold');
title(axA, 'A. No-Arbitrage FOC: R_infra(s*) = R_debt(1-s*)', 'Interpreter', 'none', 'FontSize', 10.2, 'FontWeight', 'bold');

% Panel B: Dynamic Infra Allocation Path s_t* (NZ vs FI vs Statutory 50/50)
axB = axes('Parent', fig, 'Position', [0.385, 0.145, 0.270, 0.740], 'FontName', def_font);
hold(axB, 'on'); grid(axB, 'on'); box(axB, 'on');
yrs = Port_Primary.Sim_GE.Years;
plot(axB, yrs, 100.0 * Port_NZ.Sim_GE.s_Infra, '-',  'Color', c_teal,  'LineWidth', 2.8);
plot(axB, yrs, 100.0 * Port_FI.Sim_GE.s_Infra, '-',  'Color', c_navy,  'LineWidth', 2.8);
yline(axB, 50.0, '--', 'Color', c_amber, 'LineWidth', 2.0, 'HandleVisibility', 'off');
xlim(axB, [0, 60]); ylim(axB, [0, 105]);
itemsB = { ...
    '-',  c_teal,  2.8, 'none', sprintf('NZ Dynamic GE (P2 Mean %.1f%%)', Port_NZ.Phase2_Mean_Infra_Share_Pct); ...
    '-',  c_navy,  2.8, 'none', sprintf('FI Dynamic GE (P2 Mean %.1f%%)', Port_FI.Phase2_Mean_Infra_Share_Pct); ...
    '--', c_amber, 2.0, 'none', 'Constitutional 50/50 Rule'};
igw_smart_incanvas_legend(axB, itemsB, struct('FontSize', 6.9, 'PreferLocs', {{'northeast', 'southeast'}}, 'AutoExpandY', false));
xlabel(axB, 'Transition Horizon (Years)', 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(axB, 'Optimal Infra Share s_t* (% of Surplus)', 'Interpreter', 'none', 'FontSize', 9.2, 'FontWeight', 'bold');
title(axB, 'B. Dynamic Glide-Path: Backlog Clearance -> Debt Sink', 'Interpreter', 'none', 'FontSize', 10.2, 'FontWeight', 'bold');

% Panel C: Sovereign Debt Trajectory on Active Profile (Dynamic GE vs 50/50 vs Congested WishList)
axC = axes('Parent', fig, 'Position', [0.710, 0.145, 0.265, 0.740], 'FontName', def_font);
hold(axC, 'on'); grid(axC, 'on'); box(axC, 'on');
plot(axC, yrs, Port_Primary.Sim_GE.Debt_PctGDP,       '-',  'Color', c_teal,  'LineWidth', 2.9);
plot(axC, yrs, Port_Primary.Sim_5050.Debt_PctGDP,     '--', 'Color', c_navy,  'LineWidth', 2.3);
plot(axC, yrs, Port_Primary.Sim_WishList.Debt_PctGDP, ':',  'Color', c_crim,  'LineWidth', 2.5);
xlim(axC, [0, 60]);
itemsC = { ...
    '-',  c_teal, 2.9, 'none', sprintf('Endogenous GE (Yr60: %.1f%%)', Port_Primary.Yr60_Debt_GE_PctGDP); ...
    '--', c_navy, 2.3, 'none', sprintf('Statutory 50/50 (Yr60: %.1f%%)', Port_Primary.Yr60_Debt_5050_PctGDP); ...
    ':',  c_crim, 2.5, 'none', sprintf('Congested Wish-List (Yr60: %.1f%%)', Port_Primary.Yr60_Debt_Wish_PctGDP)};
igw_smart_incanvas_legend(axC, itemsC, struct('FontSize', 6.8, 'PreferLocs', {{'northwest', 'northeast'}}, 'AutoExpandY', true));
xlabel(axC, 'Transition Horizon (Years)', 'FontSize', 9.2, 'FontWeight', 'bold');
ylabel(axC, 'Sovereign Debt (% of GDP)', 'FontSize', 9.2, 'FontWeight', 'bold');
title(axC, sprintf('C. %s Sovereign Debt (%s vs 50/50)', Port_Primary.Profile_ID, Port_Primary.Config.Currency_ISO), ...
    'Interpreter', 'none', 'FontSize', 10.2, 'FontWeight', 'bold');

fig_path = fullfile(OutputDir, sprintf('Fig_Dynamic_Surplus_Portfolio_GE_%s.png', Port_Primary.Calibration_Anchor));
IGW_UI_Style('export_png', fig, fig_path, 300);
if strcmpi(vis_m, 'off') && ishghandle(fig), close(fig); end

Out = Port_Primary;
Out.FigurePath = fig_path;
end
