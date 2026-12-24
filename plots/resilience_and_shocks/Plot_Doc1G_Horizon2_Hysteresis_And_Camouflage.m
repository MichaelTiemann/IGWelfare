function Out = Plot_Doc1G_Horizon2_Hysteresis_And_Camouflage(Params, Opts)
%% PLOT_DOC1G_HORIZON2_HYSTERESIS_AND_CAMOUFLAGE (DOCUMENT 1G §6.6 & DOCUMENT 2R §6.3)
% File: plots/resilience_and_shocks/Plot_Doc1G_Horizon2_Hysteresis_And_Camouflage.m
% Cross-platform (MATLAB HG2 & GNU Octave) 4-panel A3_landscape sans-serif dashboard
% visualizing Horizon-2 Endogenous Spatial Feedbacks and Epistemic Classifications
% (counter-clockwise layout NW -> SW -> SE -> NE):
%   Panel A (NW): Statutory Non-Water Rates Cap vs. Water CCO Carve-Out Camouflage,
%                 2033 Statutory Review Gate & Real-Indexed Cap Conditional ([E1 | E2])
%   Panel B (SW): Backlog Liability (%) vs. S1 Reserve Stock & Annual Stock Renewal
%                 Flow (% /yr) Replenishing Reserve Stock ([E1 | E2])
%   Panel C (SE): National Recovery Grants, Cat-3 Buyouts, Council Debt Levy, and
%                 Parcel-Partitioned Insurer Retreat / Negative-Equity Lock-In ([E2])
%   Panel D (NE): Table 43D Coupled Employer Sunk-Cost Hysteresis & Demographic Sorting
%                 Across Discrete Policy Regimes ([E2] Dashed vs. [E3] Dotted)

if nargin < 1 || isempty(Params)
    Params = Ensure_Workbench_Initialized();
elseif ischar(Params) || isstring(Params)
    pid_s  = char(Params);
    Params = Configure_Model_Params(struct('Profile_ID', pid_s, 'Profile_Name', pid_s, 'Spatial_Mode', '5reg', 'dt', 3));
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Calibration_Anchor')
    Params = Configure_Model_Params(Params);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

pid_str = char(Params.Profile_ID);
P5      = Configure_Model_Params(struct('Profile_ID', pid_str, 'Profile_Name', pid_str, 'Spatial_Mode', '5reg', 'dt', 3));

explicit_out = '';
if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    explicit_out = char(Opts.OutputDir);
end
OutputDir = Resolve_IGW_OutputDir(explicit_out, pid_str);
AnchorTag = char(P5.Calibration_Anchor);

write_csv    = isfield(Opts, 'Write_CSV') && logical(Opts.Write_CSV);
enable_tier3 = ~isfield(Opts, 'Enable_Tier3_Cascades') || logical(Opts.Enable_Tier3_Cascades);
joint_h2abc  = isfield(Opts, 'Coupled_With_Insurance_Retreat') && logical(Opts.Coupled_With_Insurance_Retreat);
grid_mode    = 'compact';
if isfield(Opts, 'Grid_Mode') && ~isempty(Opts.Grid_Mode)
    grid_mode = char(Opts.Grid_Mode);
end

DS5  = Load_Empirical_Profile(pid_str, '5reg');
Spec = Load_Resilience_And_Shock_Spec(DS5);

%% 1. Upstream Municipal Rates Ledger, Statutory Rates-Cap Sidecar & Jurisdiction Twin Sidecar
if isfield(Opts, 'Rates_Ledger') && ~isempty(Opts.Rates_Ledger)
    LR = Opts.Rates_Ledger;
    if ~isfield(LR, 'Rates_Cap_Sidecar') || isempty(LR.Rates_Cap_Sidecar)
        LR.Rates_Cap_Sidecar = Compute_Statutory_Rates_Cap_Sidecar(P5, DS5, LR, ...
            struct('Write_CSV_Rates_Cap', write_csv, 'OutputDir', OutputDir));
    end
else
    LR = Compute_Local_Rates_And_Infra_Dividend_Ledger(P5, ...
        struct('Enable_Rates_Cap_Sidecar', true, ...
               'Write_CSV',                write_csv, ...
               'Write_CSV_Rates_Cap',      write_csv, ...
               'OutputDir',                OutputDir));
end
SC = LR.Rates_Cap_Sidecar;

if strncmpi(pid_str, 'FI_', 3)
    twin_pid = 'NZ_Dunedin1972';
else
    twin_pid = 'FI_FBC1987';
end
P_Twin  = Configure_Model_Params(struct('Profile_ID', twin_pid, 'Profile_Name', twin_pid, 'Spatial_Mode', '4reg', 'dt', 3));
LR_Twin = Compute_Local_Rates_And_Infra_Dividend_Ledger(P_Twin, ...
    struct('Enable_Rates_Cap_Sidecar', true, 'Write_CSV', false, 'Write_CSV_Rates_Cap', false));
SC_Twin = LR_Twin.Rates_Cap_Sidecar;

%% 2. Parcel-Partitioned Insurer Retreat Overlay & Coupled Hysteresis Fixed Point
if isfield(Opts, 'Spatial_Ledger') && ~isempty(Opts.Spatial_Ledger)
    SL = Opts.Spatial_Ledger;
else
    SL = [];
end

if isfield(Opts, 'Bellman_Exception') && ~isempty(Opts.Bellman_Exception)
    BE = Opts.Bellman_Exception;
else
    if isempty(SL)
        SL = Compute_Spatial_Slack_And_Mirage_Ledger(pid_str, ...
            struct('Spatial_Mode', '5reg', 'Enable_Resilience', true, 'Enable_Tier3_Cascades', enable_tier3));
    end
    BE = Eval_Spatial_Bellman_Exception(P5, SL, ...
        struct('Exception_Scope',                  'on_breach', ...
               'Grid_Mode',                        grid_mode, ...
               'Enable_Tier3_Cascades',            enable_tier3, ...
               'Enable_Insurance_Retreat_Overlay', true, ...
               'Enable_Coupled_Hysteresis',        joint_h2abc, ...
               'Write_CSV',                        write_csv, ...
               'Write_CSV_Hysteresis',             write_csv && joint_h2abc, ...
               'OutputDir',                        OutputDir));
    if BE.Triggered_Count == 0
        BE = Eval_Spatial_Bellman_Exception(P5, SL, ...
            struct('Exception_Scope',                  'all', ...
                   'Grid_Mode',                        grid_mode, ...
                   'Enable_Tier3_Cascades',            enable_tier3, ...
                   'Enable_Insurance_Retreat_Overlay', true, ...
                   'Enable_Coupled_Hysteresis',        joint_h2abc, ...
                   'Write_CSV',                        write_csv, ...
                   'Write_CSV_Hysteresis',             write_csv && joint_h2abc, ...
                   'OutputDir',                        OutputDir));
    end
end

if isfield(Opts, 'Coupled_Hysteresis') && ~isempty(Opts.Coupled_Hysteresis)
    CH_Out = Opts.Coupled_Hysteresis;
elseif isfield(BE, 'Coupled_Hysteresis') && ~isempty(BE.Coupled_Hysteresis)
    CH_Out = BE.Coupled_Hysteresis;
else
    CH_Out = Solve_Spatial_Hysteresis_FixedPoint(P5, SL, ...
        struct('Exception_Scope',                  'on_breach', ...
               'Event_Indices',                    BE.Triggered_Indices, ...
               'Grid_Mode',                        grid_mode, ...
               'Enable_Tier3_Cascades',            enable_tier3, ...
               'Enable_Insurance_Retreat_Overlay', joint_h2abc, ...
               'Write_CSV',                        write_csv, ...
               'OutputDir',                        OutputDir));
end

HazOv = BE.Insurance_Retreat_Overlay;
T43C  = BE.Table43C;
HazT  = HazOv.Table43C_Insurance_Retreat;
T43D  = CH_Out.Table43D;

%% 3. Figure Canvas & Typography Setup (A3 Landscape, Counter-Clockwise NW -> SW -> SE -> NE)
vis_m = IGW_UI_Style('headless_vis');
fig   = IGW_UI_Style('figure_iso', 'A3_landscape', ...
    'Name', sprintf('Horizon-2 Spatial Feedbacks, Hysteresis & Rates-Cap Camouflage (%s)', pid_str), ...
    'Visible', vis_m);

c_navy  = [1, 3, 6] / 10;
c_teal  = [0, 5, 4] / 10;
c_amber = [10 - 1, 5, 1] / 10;
c_red   = [7 + 1, 2, 2] / 10;
c_plum  = [5, 2, 6] / 10;
c_slate = [4, 5, 6] / 10;
c_ink   = [1, 2, 2] / 10;
c_rose  = 1 - [0, 2, 2] / 10;
c_peach = 1 - [0, 1, 2] / 10;
c_box   = 1 - [2, 2, 0] / 100;
c_bdr   = [7, 7 + 1, 7 + 1] / 10;

x_L = 7 / 100;
x_R = (5 * 10 + 5) / 100;
y_T = (5 * 10 + 7) / 100;
y_B = 10 / 100;
w_P = 4 / 10;
h_P = (3 * 10 + 5) / 100;

pos_NW = [x_L, y_T, w_P, h_P];
pos_SW = [x_L, y_B, w_P, h_P];
pos_SE = [x_R, y_B, w_P, h_P];
pos_NE = [x_R, y_T, w_P, h_P];

fs_tit = 10;
fs_lbl = 10 - 1;
fs_ax  = 10 - 1;
fs_leg = 7;
fs_ann = 6 + 2 / 5;
lw_pri = 2 + 1 / 2;
lw_sec = 2;
lw_ref = 1 + 2 / 5;

yrs      = SC.Years(:);
csym     = char(LR.Currency_Symbol);
ciso     = char(LR.Currency_ISO);
tciso    = char(LR_Twin.Currency_ISO);
idx_2026 = LR.Idx_2026;
idx_y30  = LR.Idx_Yr30_PostLaunch;

%% ========================================================================
%  PANEL A (NW): Statutory Non-Water Rates Cap vs. Water Utility Carve-Out
%% ========================================================================
axA = axes('Parent', fig, 'Position', pos_NW);
vfi_active_ax(axA);
hold(axA, 'on'); box(axA, 'on'); grid(axA, 'on');
set(axA, 'FontName', 'Helvetica', 'FontSize', fs_ax);

uncap_ss0_t = SC.SS0_Capped.Uncapped_Total_Rates_Per_HH_Nat_t(:);
head_ss0_t  = SC.SS0_Capped.Headline_Capped_General_Per_HH_Nat_t(:);
cons_ss0_t  = SC.SS0_Capped.Consolidated_Levy_Per_HH_Nat_t(:);
cons_ref_t  = SC.Reform_Capped.Consolidated_Levy_Per_HH_Nat_t(:);

X_camo = [yrs; flipud(yrs)];
Y_camo = [head_ss0_t; flipud(cons_ss0_t)];
patch(axA, 'XData', X_camo, 'YData', Y_camo, ...
    'FaceColor', c_peach, 'EdgeColor', 'none', 'FaceAlpha', 7 / 10);

plot(axA, yrs, head_ss0_t,  '-',  'Color', c_navy,  'LineWidth', lw_pri);
plot(axA, yrs, cons_ss0_t,  '--', 'Color', c_red,   'LineWidth', lw_pri);
plot(axA, yrs, uncap_ss0_t, '-.', 'Color', c_slate, 'LineWidth', lw_sec);
plot(axA, yrs, cons_ref_t,  '-',  'Color', c_teal,  'LineWidth', lw_pri);

y_max_A   = (1 + 3 / 10) * max([uncap_ss0_t; cons_ss0_t]);
yr_review = SC.Cap_Binding_Year + 4;
plot(axA, [SC.Cap_Binding_Year, SC.Cap_Binding_Year], [0, y_max_A], ':',  'Color', c_slate, 'LineWidth', lw_ref);
plot(axA, [yr_review, yr_review],                     [0, y_max_A], '--', 'Color', c_amber, 'LineWidth', lw_ref);

yr_30     = yrs(idx_y30);
camo_y30  = SC.Yr30_SS0_Headline_Camouflage_PerHH_Nat;
q1_wdg30  = SC.Yr30_SS0_Q1_Regressive_Wedge_pp_Nat;
q1_eff30  = SC.SS0_Capped.Effective_Q1_FixedLevy_PctAHC_Nat_t(idx_y30);
g_band    = SC.Cap_Nominal_Band_PctYr;
cpi_ref   = double(Spec.Rates_Cap.Reference_CPI_Inflation_PctYr);
g_real_b  = SC.Cap_Real_Binding_PctYr;
t_camo30  = SC_Twin.Yr30_SS0_Headline_Camouflage_PerHH_Nat;
t_q1wdg30 = SC_Twin.Yr30_SS0_Q1_Regressive_Wedge_pp_Nat;

plot(axA, [yr_30, yr_30], [head_ss0_t(idx_y30), cons_ss0_t(idx_y30)], '-', 'Color', c_amber, 'LineWidth', lw_sec);
text(axA, yr_30 + 1, (head_ss0_t(idx_y30) + cons_ss0_t(idx_y30)) / 2, ...
    sprintf('%d Off-Cap Wedge: +%s%.0f/HH (Q1 %.1f%% AHC, %+.2f pp)\nTwin %s: +%.0f %s/HH (%+.2f pp Q1 AHC)\n[Post-%d: Real-Indexed Cap Conditional, %+.2f%% real/yr]', ...
        yr_30, csym, camo_y30, q1_eff30, q1_wdg30, twin_pid, t_camo30, tciso, t_q1wdg30, yr_review, g_real_b), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6, 'FontWeight', 'bold', ...
    'Color', c_red, 'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle');

xlim(axA, [yrs(1), yrs(end)]);
ylim(axA, [0, y_max_A]);

ItemsA = { ...
    '-',  c_navy,  lw_pri, 'none', sprintf('[E1] Headline Capped Non-Water (%.1f-%.1f%% nom - %.1f%% CPI = %+.2f%% real/yr; %d: %s%.0f)', g_band(1), g_band(2), cpi_ref, g_real_b, yr_30, csym, head_ss0_t(idx_y30)); ...
    '--', c_red,   lw_pri, 'none', sprintf('[E2] Consolidated Rates + Water CCO (%d: %s%.0f/HH)', yr_30, csym, cons_ss0_t(idx_y30)); ...
    '-.', c_slate, lw_sec, 'none', 'Uncapped Total Requirement (Gap Above Red = Rationed Renewal)'; ...
    '-',  c_teal,  lw_pri, 'none', sprintf('SS2 Preventive Compact Consolidated (%d: %s%.0f/HH)', yr_30, csym, cons_ref_t(idx_y30))};
igw_smart_incanvas_legend(axA, ItemsA, struct('PreferLocs', {{'northwest', 'northeast'}}, 'FontSize', fs_leg, 'AutoExpandY', true));

xlabel(axA, sprintf('Calendar Year (%d Cap | %d Review -> Conditional Real-Indexed %d %s)', SC.Cap_Binding_Year, yr_review, yrs(idx_2026), ciso), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_lbl, 'FontWeight', 'bold');
ylabel(axA, sprintf('Real Household Levy (Constant %d %s/yr per HH)', yrs(idx_2026), ciso), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_lbl, 'FontWeight', 'bold');
title(axA, sprintf('A. Statutory Non-Water Rates Cap vs. Water CCO Carve-Out Camouflage (%s)', pid_str), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_tit, 'FontWeight', 'bold');
[stA, ~] = igw_epistemic_stamp(axA, SC, struct('FontSize', fs_leg));

%% ========================================================================
%  PANEL B (SW): Backlog Liability vs. Reserve Stock & Stock Renewal (/yr)
%% ========================================================================
axB = axes('Parent', fig, 'Position', pos_SW);
vfi_active_ax(axB);
hold(axB, 'on'); box(axB, 'on'); grid(axB, 'on');
set(axB, 'FontName', 'Helvetica', 'FontSize', fs_ax);

bkl_base_t     = LR.SS0.Backlog_Pct_t(:);
bkl_cap_t      = SC.SS0_Capped.Backlog_Capped_Nat_Pct_t(:);
bkl_ref_t      = SC.Reform_Capped.Backlog_Capped_Nat_Pct_t(:);
cann_sh_t      = min(1, max(0, SC.SS0_Capped.Preventive_Cannibalized_Share_Of_Bench_t(:)));
renew_retain_t = 100 * (1 - cann_sh_t);

X_bkl = [yrs; flipud(yrs)];
Y_bkl = [bkl_base_t; flipud(bkl_cap_t)];
patch(axB, 'XData', X_bkl, 'YData', Y_bkl, ...
    'FaceColor', c_rose, 'EdgeColor', 'none', 'FaceAlpha', 7 / 10);

plot(axB, yrs, bkl_cap_t,      '-',  'Color', c_red,   'LineWidth', lw_pri);
plot(axB, yrs, bkl_base_t,     '--', 'Color', c_amber, 'LineWidth', lw_sec);
plot(axB, yrs, renew_retain_t, '-.', 'Color', c_plum,  'LineWidth', lw_sec);
plot(axB, yrs, bkl_ref_t,      '-',  'Color', c_teal,  'LineWidth', lw_pri);

y_top_B = 100 + 3 * 10;
plot(axB, [SC.Cap_Binding_Year, SC.Cap_Binding_Year], [0, y_top_B], ':', 'Color', c_slate, 'LineWidth', lw_ref);

pen_y60     = SC.Yr60_SS0_Backlog_Penalty_pp_Nat;
t_pen_y60   = SC_Twin.Yr60_SS0_Backlog_Penalty_pp_Nat;
rho_oploss  = double(Spec.Rates_Cap.Matched_Horizon_Annual_OpLoss_Ratio);
s4b_bench   = double(Spec.Rates_Cap.S4B_Preventive_Benchmark_PctGDPYr);
oploss_y30  = SC.SS0_Capped.Annual_Infra_OpLoss_Nat_BCurr_t(idx_y30);
pv_oploss   = SC.PV_SRTP_AnnualOpLoss_SS0_BCurr;
s1_init     = SC.SS0_Capped.S1_Effective_Base_Nat_t(idx_2026);
s1_base_end = SC.SS0_Capped.S1_Effective_Base_Nat_t(end);
s1_cap_end  = SC.SS0_Capped.S1_Effective_Capped_Nat_t(end);
s1_ref_end  = SC.Reform_Capped.S1_Effective_Capped_Nat_t(end);
ret_end_pct = renew_retain_t(end);

xlim(axB, [yrs(1), yrs(end)]);
ylim(axB, [0, y_top_B]);

ItemsB = { ...
    '-',  c_red,   lw_pri, 'none', sprintf('[E2] Capped-Rates Backlog Liability (+%.1f pp 60y, Twin +%.1f pp; Reserve Stock %.2f->%.2f)', pen_y60, t_pen_y60, s1_init, s1_cap_end); ...
    '--', c_amber, lw_sec, 'none', sprintf('Uncapped SS0 Backlog Liability (%.1f%%->%.1f%%; Reserve Stock %.2f->%.2f)', bkl_base_t(idx_2026), bkl_base_t(end), s1_init, s1_base_end); ...
    '-.', c_plum,  lw_sec, 'none', sprintf('[Flow /yr] Stock Renewal Filling Reserve Stock (100%%->%.0f%% of %.2f%% GDP/yr; %.1f:1 Break-Fix = %s%.1fB/yr @ %d)', ret_end_pct, s4b_bench, rho_oploss, csym, oploss_y30, yr_30); ...
    '-',  c_teal,  lw_pri, 'none', sprintf('SS2 Compact Backlog Liability (%.1f%% @ %d; Reserve Stock -> %.2f; Saves PV %s%.0fB)', bkl_ref_t(end), yrs(end), s1_ref_end, csym, pv_oploss)};
igw_smart_incanvas_legend(axB, ItemsB, struct('PreferLocs', {{'northwest', 'northeast'}}, 'FontSize', fs_leg, 'AutoExpandY', true));

xlabel(axB, 'Calendar Year (Backlog Liability = Uncompleted Work [%]; Reserve Stock S1 = 1 - Backlog/100)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_lbl, 'FontWeight', 'bold');
ylabel(axB, 'Backlog Liability (%) & Stock Renewal (% /yr)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_lbl, 'FontWeight', 'bold');
title(axB, 'B. Backlog Liability vs. S1 Reserve Stock & Annual Stock Renewal Flow', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_tit, 'FontWeight', 'bold');
[stB, ~] = igw_epistemic_stamp(axB, '[E1 UN SNA Liability-vs-Reserve Closure | E2 Stock Renewal Rationing & Break-Fix Drag]', struct('FontSize', fs_leg));

%% ========================================================================
%  PANEL C (SE): Parcel-Partitioned Insurer Retreat & Negative-Equity Lock-In
%% ========================================================================
axC = axes('Parent', fig, 'Position', pos_SE);
vfi_active_ax(axC);
hold(axC, 'on'); box(axC, 'on'); grid(axC, 'on');
set(axC, 'FontName', 'Helvetica', 'FontSize', fs_ax);

nEv     = size(HazT, 1);
x_ev    = (1:nEv)';
ce_pin  = double(T43C.Epicentre_CE_vs_B0_Pinned_Pct(:));
ce_cat3 = double(HazT.Epicentre_CE_Cat3_Buyout_Pct(:));
ce_loc1 = double(T43C.Epicentre_CE_vs_B0_LocalFiscal_Pct(:));
ce_loc2 = double(HazT.Epicentre_CE_LocalRetreat_Pct(:));

st_c = 1 / 5;
bw_c = 1 / 6;
off4 = ((1:4) - (2 + 1 / 2)) * st_c;
z_ev = zeros(nEv, 1);

draw_bars_h3_vec(axC, x_ev + off4(1), ce_pin,  z_ev, bw_c, c_teal,  (7 + 1) / 10);
draw_bars_h3_vec(axC, x_ev + off4(2), ce_cat3, z_ev, bw_c, c_navy,  (7 + 1) / 10);
draw_bars_h3_vec(axC, x_ev + off4(3), ce_loc1, z_ev, bw_c, c_amber, (7 + 1) / 10);
draw_bars_h3_vec(axC, x_ev + off4(4), ce_loc2, z_ev, bw_c, c_plum,  (7 + 1) / 10);

y_min_C = (1 + 1 / 2) * min([ce_pin; ce_cat3; ce_loc1; ce_loc2; -10]);
y_max_C = (2 / 5) * abs(y_min_C);
plot(axC, [1 / 2, nEv + 1 / 2], [0, 0], 'k-', 'LineWidth', 1);

all_x_c  = [x_ev + off4(1); x_ev + off4(2); x_ev + off4(3); x_ev + off4(4)];
all_ce_c = [ce_pin; ce_cat3; ce_loc1; ce_loc2];
lbl_ce_c = arrayfun(@(v) sprintf('%.1f%%', v), all_ce_c, 'UniformOutput', false);
y_off_c  = (2 / 100) * abs(y_min_C);
text(axC, all_x_c, min(0, all_ce_c) - y_off_c, lbl_ce_c, ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_ann, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', 'Color', c_ink);

mig_lbls = cell(nEv, 1);
evt_lbls = cell(nEv, 1);
Regs_5   = P5.Regions;
for e = 1:nEv
    ep_raw      = char(HazT.Epicentre_Region_ID{e});
    ep_nm       = strrep(ep_raw, '_', ' ');
    evt_lbls{e} = sprintf('%s (%s)', strrep(char(HazT.Event_ID{e}), '_', ' '), ep_nm);
    ep_idx      = find(strcmp(Regs_5, ep_raw), 1);
    b0_om_ep    = 100 * (1 - HazOv.B0_MigrationMatrix(ep_idx, ep_idx));

    hz_sh_c3    = double(HazT.HazZone_PopShare_Cat3_Pct(e));
    hz_sh_loc   = double(HazT.HazZone_PopShare_LocalStandAlone_Pct(e));
    prot_sh     = 100 - hz_sh_loc;
    om_loc      = double(HazT.HazZone_OutMig_LocalStandAlone_Pct(e));
    d_vs_b0_pp  = om_loc - b0_om_ep;
    neg_eq_sub  = double(HazT.Collateral_Locked_LocalStandAlone_Pct(e));
    neg_eq_reg  = (hz_sh_loc / 100) * neg_eq_sub;
    hair_net    = double(HazT.Net_Haircut_LocalStandAlone_Pct(e));

    if hz_sh_loc > 0
        mig_lbls{e} = sprintf([ ...
            'Stranded Parcels: %.1f%% (Cat-3 Buyout) -> %.1f%% (No Buyout; %.1f%% Protected)\n', ...
            'Physical Land Haircut: -%.1f%% | Exposed Mobility: %+.1f pp vs. Pre-Shock Normal\n', ...
            'Negative-Equity Lock-In: %.1f%% of Exposed (%.1f%% of All %s HH)'], ...
            hz_sh_c3, hz_sh_loc, prot_sh, hair_net, d_vs_b0_pp, neg_eq_sub, neg_eq_reg, ep_nm);
    else
        reg_om_loc = 100 * (1 - HazOv.Event_Details{e}.Sol_LocRet_Summary.MigrationMatrix(ep_idx, ep_idx));
        mig_lbls{e} = sprintf([ ...
            'Non-Physical Trade/Credit Shock: 0.0%% Actuarial Parcel Retreat\n', ...
            '0.0%% Cat-3 Land Buyout (100%% of %s Parcels Keep Property Cover)\n', ...
            'Pure Council Debt & Fuel Stress: Regional Out-Mig %+.2f pp vs. Pre-Shock'], ...
            ep_nm, reg_om_loc - b0_om_ep);
    end
end
text(axC, x_ev, repmat((1 / 2) * y_max_C, nEv, 1), mig_lbls, ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', 6, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', 'Color', c_ink, ...
    'BackgroundColor', c_box, 'EdgeColor', c_bdr, 'Margin', 2);

set(axC, 'XTick', x_ev, 'XTickLabel', evt_lbls);
xlim(axC, [1 / 2, nEv + 1 / 2]);
ylim(axC, [y_min_C, y_max_C]);

ItemsC = { ...
    '-', c_teal,  5, 'none', 'National Recovery Grants (100% Crown Pool)'; ...
    '-', c_navy,  5, 'none', 'Crown-Council Cat-3 Voluntary Buyout (Funded Exit)'; ...
    '-', c_amber, 5, 'none', 'Council Stand-Alone Debt & Ratepayer Surcharge'; ...
    '-', c_plum,  5, 'none', 'Private Insurer Retreat & Negative-Equity Lock-In'};
igw_smart_incanvas_legend(axC, ItemsC, struct('PreferLocs', {{'southwest', 'southeast'}}, 'FontSize', fs_leg, 'AutoExpandY', false));

xlabel(axC, 'Triggered Event & Council Epicentre (Block-Diagonal Safe-Parcel Sanctuary)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_lbl, 'FontWeight', 'bold');
ylabel(axC, 'Epicentre Lifetime Welfare CE vs. Pre-Shock Baseline (%)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_lbl, 'FontWeight', 'bold');
title(axC, 'C. Private Insurer Retreat, Cat-3 Buyouts & Negative-Equity Lock-In', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_tit, 'FontWeight', 'bold');
[stC, ~] = igw_epistemic_stamp(axC, HazOv, struct('FontSize', fs_leg));

%% ========================================================================
%  PANEL D (NE): Table 43D Coupled Employer Exit & Demographic Fixed Points
%% ========================================================================
axD = axes('Parent', fig, 'Position', pos_NE);
vfi_active_ax(axD);
hold(axD, 'on'); box(axD, 'on'); grid(axD, 'on');
set(axD, 'FontName', 'Helvetica', 'FontSize', fs_ax);

evts_d = unique(T43D.Event_ID, 'stable');
nEvD   = numel(evts_d);
x_reg3 = (1:3)';
ev_cols = {c_navy, c_red, c_plum, c_amber};
ev_mrks = {'o', 's', 'd', '^'};

ce_min_d = -10;
ce_max_d = 4;
for ke = 1:nEvD
    Te_k     = T43D(strcmp(T43D.Event_ID, evts_d{ke}), :);
    ce_min_d = min(ce_min_d, min(double(Te_k.Epicentre_CE_vs_B0_Pct(:))));
    ce_max_d = max(ce_max_d, max(double(Te_k.Epicentre_CE_vs_B0_Pct(:))));
end
y_lo_D = (1 + 3 / 10) * ce_min_d;
y_hi_D = max(6, (1 + 1 / 2) * ce_max_d);
span_D = y_hi_D - y_lo_D;

plot(axD, [1 - 2 / 5, 3 + 2 / 5], [0, 0], 'k:', 'LineWidth', lw_ref);

ItemsD = cell(2 * nEvD, 5);
for ke = 1:nEvD
    Te    = T43D(strcmp(T43D.Event_ID, evts_d{ke}), :);
    ce_3  = double(Te.Epicentre_CE_vs_B0_Pct(:));
    om_3  = double(Te.Epicentre_Firm_HighShare_FP(:));
    pop_3 = double(Te.Epicentre_PopShare_Drift_pp(:));
    c_ev  = ev_cols{1 + mod(ke - 1, numel(ev_cols))};
    m_ev  = ev_mrks{1 + mod(ke - 1, numel(ev_mrks))};
    ev_nm = strrep(char(evts_d{ke}), '_', ' ');

    % Discrete Regime Comparison 1 -> 2: [E2] Calibrated Structural Deadband (Dashed)
    plot(axD, x_reg3(1:2), ce_3(1:2), ['--', m_ev], 'Color', c_ev, ...
        'LineWidth', lw_pri, 'MarkerFaceColor', c_ev, 'MarkerSize', 6);
    % Discrete Regime Comparison 2 -> 3: [E3] Scenario Synthesis Floor (Dotted)
    plot(axD, x_reg3(2:3), ce_3(2:3), [':', m_ev], 'Color', c_teal, ...
        'LineWidth', lw_pri, 'MarkerFaceColor', c_teal, 'MarkerSize', 6);

    sgn_v = 1 - 2 * double(mod(ke, 2) == 0);
    dy_v  = sgn_v * (4 / 100) * span_D;
    v_alg = 'bottom';
    if sgn_v < 0
        v_alg = 'top';
    end
    node_lbls = arrayfun(@(c_v, w_v, p_v) sprintf('%.1f%% CE\n(Employers %.0f%% | Pop %+.2fpp)', c_v, 100 * w_v, p_v), ...
        ce_3, om_3, pop_3, 'UniformOutput', false);
    text(axD, x_reg3, ce_3 + dy_v, node_lbls, ...
        'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_ann, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', v_alg, 'Color', c_ev);

    ItemsD{2 * ke - 1, 1} = '--';
    ItemsD{2 * ke - 1, 2} = c_ev;
    ItemsD{2 * ke - 1, 3} = lw_pri;
    ItemsD{2 * ke - 1, 4} = m_ev;
    ItemsD{2 * ke - 1, 5} = sprintf('[E2] %s: Devolved Cap -> Crown Backstop Only', ev_nm);

    ItemsD{2 * ke, 1}     = ':';
    ItemsD{2 * ke, 2}     = c_teal;
    ItemsD{2 * ke, 3}     = lw_pri;
    ItemsD{2 * ke, 4}     = m_ev;
    ItemsD{2 * ke, 5}     = sprintf('[E3] %s: + Dual-Use & Clean-Power Anchor Floor', ev_nm);
end

om_b0 = double(T43D.Epicentre_Firm_HighShare_Base(1));
text(axD, 1 - 3 / 10, y_hi_D - (4 / 100) * span_D, ...
    sprintf('Pre-Shock Employer Share: %.0f%% (Discrete Policy Regimes, Not Calendar Time)', 100 * om_b0), ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_ann, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', 'Color', c_ink, ...
    'BackgroundColor', c_box, 'EdgeColor', c_bdr, 'Margin', 2);

set(axD, 'XTick', x_reg3, 'XTickLabel', {'1. Devolved Rates Cap [E2]', '2. Crown Backstop Only [E2]', '3. Regional Anchor Floor [E3]'});
xlim(axD, [1 - 2 / 5, 3 + 2 / 5]);
ylim(axD, [y_lo_D, y_hi_D]);

igw_smart_incanvas_legend(axD, ItemsD, struct('PreferLocs', {{'southeast', 'southwest'}}, 'FontSize', fs_leg, 'AutoExpandY', false));

xlabel(axD, 'Discrete Post-Shock Policy Regime (Comparative Fixed Points, Table 43D)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_lbl, 'FontWeight', 'bold');
ylabel(axD, 'Epicentre Lifetime Welfare CE vs. Pre-Shock Baseline (%)', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_lbl, 'FontWeight', 'bold');
title(axD, 'D. De-Industrialization Deadband & Mobile-vs.-Locked Demographic Sorting', ...
    'Interpreter', 'none', 'FontName', 'Helvetica', 'FontSize', fs_tit, 'FontWeight', 'bold');
[stD, ~] = igw_epistemic_stamp(axD, CH_Out, struct('FontSize', fs_leg));

%% 4. Export 300-DPI Publication PNG & Assemble Output Contract
dpi_pub  = 3 * 100;
fig_path = fullfile(OutputDir, sprintf('Fig_Doc1G_Horizon2_Hysteresis_And_Camouflage_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, fig_path, dpi_pub);
if strcmpi(vis_m, 'off') && ishghandle(fig)
    close(fig);
end

Out = struct( ...
    'Profile_ID',             pid_str, ...
    'Calibration_Anchor',     AnchorTag, ...
    'FigurePNG',              fig_path, ...
    'Rates_Ledger',           LR, ...
    'Rates_Cap_Sidecar',      SC, ...
    'Twin_Rates_Ledger',      LR_Twin, ...
    'Twin_Rates_Cap_Sidecar', SC_Twin, ...
    'Spatial_Ledger',         SL, ...
    'Bellman_Exception',      BE, ...
    'Coupled_Hysteresis',     CH_Out, ...
    'Epistemic_Stamps',       struct( ...
        'PanelA', stA, ...
        'PanelB', stB, ...
        'PanelC', stC, ...
        'PanelD', stD));
end

%% ========================================================================
%  VECTORIZED BAR PATCH HELPER (ZERO SCALAR LOOPS)
%% ========================================================================
function draw_bars_h3_vec(ax, x_ctr, y_bot, y_top, bw, rgb_col, f_alpha)
xc    = double(x_ctr(:)');
yb    = double(y_bot(:)');
yt    = double(y_top(:)');
hw    = (1 / 2) * double(bw);
X_4xN = [xc - hw; xc + hw; xc + hw; xc - hw];
Y_4xN = [yb; yb; yt; yt];
patch(ax, 'XData', X_4xN, 'YData', Y_4xN, ...
    'FaceColor', rgb_col, 'FaceAlpha', f_alpha, ...
    'EdgeColor', [2, 2, 3] / 10, 'LineWidth', 3 / 5);
end
