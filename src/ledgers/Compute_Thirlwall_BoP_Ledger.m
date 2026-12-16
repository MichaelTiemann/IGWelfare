function Out = Compute_Thirlwall_BoP_Ledger(Params, Opts)
%% PURE THIRLWALL BALANCE-OF-PAYMENTS & IMPORT-ELASTICITY DIAGNOSTIC LEDGER
% File: src/ledgers/Compute_Thirlwall_BoP_Ledger.m
% Zero-invasion post-processing audit over Compute_5Sector_Exergy_Equilibrium.m:
%   - Recovers exact total imports M_t = Exports_t - Trade_Balance_t and decomposes
%     M_t into 5 additive FX channels: Fossil, Base Non-Energy (0.175 * Y_ExDC),
%     Datacenter Hardware/Profit Leakage, Defence Platforms, and opt-in NDC Outflow.
%   - Computes horizon CAGR for GDP (g_Y), Exports (x), and Imports (m), realized
%     arc import elasticity pi_hat = log(M_T/M_0) / log(Y_T/Y_0), weak-form
%     Thirlwall growth ceiling g_B = x / pi_hat, and Thirlwall Gap (g_Y - g_B).
%   - Tracks Sector 2 (weightless/clean-exergy) export share shift, Trade Balance
%     (% GDP), NFA/GDP, sovereign spread compression, and RER_pN_t across 6 regimes.

if nargin < 1 || isempty(Params) || ~isfield(Params, 'Profile_ID')
    Params = Configure_Model_Params(struct('dt', 3));
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

write_csv   = isfield(Opts, 'Write_CSV') && logical(Opts.Write_CSV);
verbose_flg = ~isfield(Opts, 'Verbose') || logical(Opts.Verbose);
out_dir_in  = '';
if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    out_dir_in = Opts.OutputDir;
end

% Six canonical regimes probing numerator (S2 scaling) and denominator (exergy, DC, S5) levers:
Scenarios = { ...
    'S1_SS0_LTFM',              'ss0_ltfm',            struct(); ...
    'S2_SS0_Defence_3pct',      'ss0_defence_3pct',    struct(); ...
    'S3_SS2_Phase2_Reform',     'phase2_reform',       struct(); ...
    'S4_SS2_DC_Unbacked_00',    'phase2_reform',       struct('phi_DC_N', 0.0, 'phi_DC_S', 0.0); ...
    'S5_SS2_DC_Conditional_11', 'phase2_reform',       struct('phi_DC_N', 1.0, 'phi_DC_S', 1.0); ...
    'S6_SS2_Defence_3pct',      'phase2_defence_3pct', struct()};

nS = size(Scenarios, 1);

% Pre-allocate summary columns [nS x 1]:
gY_30_pct       = zeros(nS, 1);  gY_60_pct       = zeros(nS, 1);
x_30_pct        = zeros(nS, 1);  x_60_pct        = zeros(nS, 1);
m_30_pct        = zeros(nS, 1);  m_60_pct        = zeros(nS, 1);
pi_arc_30       = zeros(nS, 1);  pi_arc_60       = zeros(nS, 1);
gB_30_pct       = zeros(nS, 1);  gB_60_pct       = zeros(nS, 1);
gap_30_pp       = zeros(nS, 1);  gap_60_pp       = zeros(nS, 1);
dMY_60_pp       = zeros(nS, 1);  dXY_60_pp       = zeros(nS, 1);
dM_Fossil_60    = zeros(nS, 1);  dM_Base_60      = zeros(nS, 1);
dM_DC_60        = zeros(nS, 1);  dM_Def_60       = zeros(nS, 1);
dM_NDC_60       = zeros(nS, 1);
S2_XShare_0     = zeros(nS, 1);  S2_XShare_60    = zeros(nS, 1);
TB_PctGDP_0     = zeros(nS, 1);  TB_PctGDP_60    = zeros(nS, 1);
NFA_PctGDP_60   = zeros(nS, 1);  SpreadCut_60    = zeros(nS, 1);
RER_60          = zeros(nS, 1);

Paths = struct();

for s = 1:nS
    s_id   = Scenarios{s, 1};
    r_code = Scenarios{s, 2};
    s_opts = Scenarios{s, 3};
    fwd_keys = {'Enable_NDC', 'Enable_Thirlwall_Closure', 'Thirlwall_pi_nonenergy', ...
                'Thirlwall_eta_M_rer', 'Thirlwall_eta_X1_rer', 'Thirlwall_eta_X2_rer', ...
                'Thirlwall_rer_tb_slope', 'Thirlwall_gamma_r_crowd', 'Thirlwall_NFA_Cap_Upper'};
    for fk = 1:numel(fwd_keys)
        fn = fwd_keys{fk};
        if isfield(Opts, fn)
            s_opts.(fn) = Opts.(fn);
        end
    end

    Eq   = Compute_5Sector_Exergy_Equilibrium(Params, r_code, s_opts);
    yrs  = Eq.Years(:);
    T    = numel(yrs);
    idx30 = min(T, 31); % Year +30 (2056 on default 2026..2086 grid)
    idx60 = T;          % Year +60 (2086)
    dt30  = max(1.0, yrs(idx30) - yrs(1));
    dt60  = max(1.0, yrs(idx60) - yrs(1));

    Y_t      = Eq.Y_SNA_BCurr_t(:);
    X_t      = Eq.Exports_BCurr_t(:);
    TB_t     = Eq.Trade_Balance_BCurr_t(:);
    M_tot_t  = X_t - TB_t;

    % Exact 5-channel additive import decomposition (sums identically to M_tot_t):
    M_fos_t  = Eq.Fossil_Import_BCurr_t(:);
    M_def_t  = Eq.Def_Imports_BCurr_t(:);
    M_ndc_t  = Eq.NDC_Outflow_BCurr_t(:);
    M_base_t = Eq.Base_NonEnergy_Imp_BCurr_t(:);
    M_dc_t   = Eq.DC_HW_Import_BCurr_t(:);

    % Sector 2 non-DC export share of total exports (accounting for Armington RER factor when active):
    eta_x2_eff  = Eq.Thirlwall_Params.Thirlwall_eta_X2_rer;
    X_S2_exDC_t = Eq.SecSpec.SOE.S2_Export_Share * (Eq.Y_Sector_SNA_Tx6(:, 2) - 0.45 * Eq.DC_Enclave_SNA_BCurr_t(:)) ...
                .* (Eq.RER_NonTradable_t(:) .^ (-eta_x2_eff));
    s2_xsh_t    = 100.0 * (X_S2_exDC_t ./ max(1e-12, X_t));

    % Instantaneous log-growth paths (annualized, 1st-order central/forward diff, 0 loops):
    gY_inst_t = [diff(log(Y_t)); NaN];
    gX_inst_t = [diff(log(X_t)); NaN];
    gM_inst_t = [diff(log(M_tot_t)); NaN];

    % Horizon CAGRs (% / yr):
    gY30 = (Y_t(idx30) / Y_t(1)) ^ (1.0 / dt30) - 1.0;
    gY60 = (Y_t(idx60) / Y_t(1)) ^ (1.0 / dt60) - 1.0;
    x30  = (X_t(idx30) / X_t(1)) ^ (1.0 / dt30) - 1.0;
    x60  = (X_t(idx60) / X_t(1)) ^ (1.0 / dt60) - 1.0;
    m30  = (M_tot_t(idx30) / M_tot_t(1)) ^ (1.0 / dt30) - 1.0;
    m60  = (M_tot_t(idx60) / M_tot_t(1)) ^ (1.0 / dt60) - 1.0;

    gY_30_pct(s) = 100.0 * gY30;  gY_60_pct(s) = 100.0 * gY60;
    x_30_pct(s)  = 100.0 * x30;   x_60_pct(s)  = 100.0 * x60;
    m_30_pct(s)  = 100.0 * m30;   m_60_pct(s)  = 100.0 * m60;

    % Realized arc import elasticity pi_hat = ln(M_T/M_0) / ln(Y_T/Y_0)
    % and autonomous-import-adjusted Harrod-Thirlwall ceiling:
    %   g_B = (x - s_auton * m_auton) / (s_base * pi_nonenergy)
    % Separating income-induced base imports (strictly positive denominator) from autonomous FX
    % flows (fossil + DC hardware + defence + NDC) yields finite, sign-consistent g_B and
    % ThirlwallGap = g_Y - g_B across both expanding (SS2) and contracting (SS0) regimes.
    dlnY30 = log(Y_t(idx30) / Y_t(1));
    dlnY60 = log(Y_t(idx60) / Y_t(1));
    dlnM30 = log(M_tot_t(idx30) / M_tot_t(1));
    dlnM60 = log(M_tot_t(idx60) / M_tot_t(1));

    if abs(dlnY30) > 1e-4
        pi_arc_30(s) = dlnM30 / dlnY30;
    end
    if abs(dlnY60) > 1e-4
        pi_arc_60(s) = dlnM60 / dlnY60;
    end

    M_auton_t  = M_fos_t + M_dc_t + M_def_t + M_ndc_t;
    pi_base    = Eq.Thirlwall_Params.Thirlwall_pi_nonenergy;

    s_base_30  = 0.5 * (M_base_t(1) / M_tot_t(1) + M_base_t(idx30) / M_tot_t(idx30));
    s_auton_30 = 1.0 - s_base_30;
    m_aut_30   = 100.0 * ((M_auton_t(idx30) / max(1e-12, M_auton_t(1))) ^ (1.0 / dt30) - 1.0);
    gB_30_pct(s) = (x_30_pct(s) - s_auton_30 * m_aut_30) / max(1e-9, s_base_30 * pi_base);
    gap_30_pp(s) = gY_30_pct(s) - gB_30_pct(s);

    s_base_60  = 0.5 * (M_base_t(1) / M_tot_t(1) + M_base_t(idx60) / M_tot_t(idx60));
    s_auton_60 = 1.0 - s_base_60;
    m_aut_60   = 100.0 * ((M_auton_t(idx60) / max(1e-12, M_auton_t(1))) ^ (1.0 / dt60) - 1.0);
    gB_60_pct(s) = (x_60_pct(s) - s_auton_60 * m_aut_60) / max(1e-9, s_base_60 * pi_base);
    gap_60_pp(s) = gY_60_pct(s) - gB_60_pct(s);

    % Exact additive channel contributions to cumulative % import change (sum == 100*(M_60/M_0 - 1)):
    M0 = M_tot_t(1);
    dM_Fossil_60(s) = 100.0 * (M_fos_t(idx60)  - M_fos_t(1))  / M0;
    dM_Base_60(s)   = 100.0 * (M_base_t(idx60) - M_base_t(1)) / M0;
    dM_DC_60(s)     = 100.0 * (M_dc_t(idx60)   - M_dc_t(1))   / M0;
    dM_Def_60(s)    = 100.0 * (M_def_t(idx60)  - M_def_t(1))  / M0;
    dM_NDC_60(s)    = 100.0 * (M_ndc_t(idx60)  - M_ndc_t(1))  / M0;

    % Import/Export shares of GDP, Trade Balance, NFA, Spread, RER:
    dMY_60_pp(s)    = 100.0 * (M_tot_t(idx60) / Y_t(idx60) - M_tot_t(1) / Y_t(1));
    dXY_60_pp(s)    = 100.0 * (X_t(idx60)     / Y_t(idx60) - X_t(1)     / Y_t(1));
    S2_XShare_0(s)  = s2_xsh_t(1);
    S2_XShare_60(s) = s2_xsh_t(idx60);
    TB_PctGDP_0(s)  = 100.0 * (TB_t(1)     / Y_t(1));
    TB_PctGDP_60(s) = 100.0 * (TB_t(idx60) / Y_t(idx60));
    NFA_PctGDP_60(s)= 100.0 * Eq.NFA_to_GDP_t(idx60);
    SpreadCut_60(s) = Eq.Spread_Cut_bps_t(idx60);
    RER_60(s)       = Eq.RER_NonTradable_t(idx60);

    Paths.(s_id) = struct( ...
        'Years',          yrs, ...
        'Y_SNA_t',        Y_t, ...
        'Exports_t',      X_t, ...
        'Imports_Tot_t',  M_tot_t, ...
        'Imports_5Ch_Tx5',[M_fos_t, M_base_t, M_dc_t, M_def_t, M_ndc_t], ...
        'gY_inst_t',      gY_inst_t, ...
        'gX_inst_t',      gX_inst_t, ...
        'gM_inst_t',      gM_inst_t, ...
        'S2_XShare_Pct_t',s2_xsh_t, ...
        'TB_PctGDP_t',    100.0 * (TB_t ./ Y_t), ...
        'NFA_PctGDP_t',   100.0 * Eq.NFA_to_GDP_t(:), ...
        'r_Sovereign_t',  Eq.r_Sovereign_t(:), ...
        'RER_pN_t',       Eq.RER_NonTradable_t(:));
end

ThirlwallTable = table( ...
    Scenarios(:, 1), ...
    round(gY_30_pct, 3), round(x_30_pct, 3), round(pi_arc_30, 3), round(gB_30_pct, 3), round(gap_30_pp, 3), ...
    round(gY_60_pct, 3), round(x_60_pct, 3), round(pi_arc_60, 3), round(gB_60_pct, 3), round(gap_60_pp, 3), ...
    round(dXY_60_pp, 2), round(dMY_60_pp, 2), round(S2_XShare_60 - S2_XShare_0, 2), ...
    round(TB_PctGDP_60 - TB_PctGDP_0, 2), round(NFA_PctGDP_60, 1), round(SpreadCut_60, 1), round(RER_60, 3), ...
    'VariableNames', {'Scenario_ID', ...
    'gY_30_Pct', 'x_30_Pct', 'pi_hat_30', 'gB_30_Pct', 'ThirlwallGap_30_pp', ...
    'gY_60_Pct', 'x_60_Pct', 'pi_hat_60', 'gB_60_Pct', 'ThirlwallGap_60_pp', ...
    'dX_GDP_60_pp', 'dM_GDP_60_pp', 'dS2_XShare_60_pp', ...
    'dTB_GDP_60_pp', 'NFA_GDP_60_Pct', 'SpreadCut_60_bps', 'RER_60'});

ImportDecompTable = table( ...
    Scenarios(:, 1), ...
    round(dM_Fossil_60, 2), round(dM_Base_60, 2), round(dM_DC_60, 2), round(dM_Def_60, 2), round(dM_NDC_60, 2), ...
    round(dM_Fossil_60 + dM_Base_60 + dM_DC_60 + dM_Def_60 + dM_NDC_60, 2), ...
    'VariableNames', {'Scenario_ID', ...
    'dM_Fossil_Pct', 'dM_BaseNonEnergy_Pct', 'dM_DC_HW_Pct', 'dM_Defence_Pct', 'dM_NDC_Pct', 'dM_Total_60_Pct'});

csv_path = '';
if write_csv
    out_dir  = Resolve_IGW_OutputDir(out_dir_in, Params.Profile_ID);
    csv_path = fullfile(out_dir, sprintf('Table_Thirlwall_BoP_Diagnostic_%s.csv', Params.Calibration_Anchor));
    writetable(ThirlwallTable, csv_path);
end

Out = struct( ...
    'Profile_ID',        Params.Profile_ID, ...
    'Currency_ISO',      Params.Currency_ISO, ...
    'ThirlwallTable',    ThirlwallTable, ...
    'ImportDecompTable', ImportDecompTable, ...
    'Paths',             Paths, ...
    'CSV_Path',          csv_path);

if verbose_flg
    mode_tag = 'OPEN-LOOP';
    if isfield(Opts, 'Enable_Thirlwall_Closure') && logical(Opts.Enable_Thirlwall_Closure)
        mode_tag = 'CLOSED-LOOP THIRLWALL';
    end
    fprintf('\n=== THIRLWALL BoP & IMPORT-ELASTICITY DIAGNOSTIC (%s | %s) ===\n', Params.Profile_ID, mode_tag);
    disp(ThirlwallTable);
    fprintf('\n=== 60-YEAR CUMULATIVE IMPORT GROWTH DECOMPOSITION (%% OF YR-0 IMPORTS) ===\n');
    disp(ImportDecompTable);
end
end
