function Out = Compute_Sector_Load_And_Synergy_Ledger(Params, Opts)
%% PURE-ACCOUNTING 5-SECTOR CAPACITY, UTILIZATION BOTTLENECK, & TOPKIS SYNERGY LEDGER
% File: src/ledgers/Compute_Sector_Load_And_Synergy_Ledger.m
% Zero-magic-number downstream accounting ledger routing solved trajectories from:
%   1. Compute_5Sector_Exergy_Equilibrium.m (Open-Loop & Closed-Loop Thirlwall SOE)
%   2. Compute_Resilience_Slack_And_SDG_Ledger.m (S1..S5 Slack & Baqaee-Farhi Utilization Poles)
%   3. Compute_JobCreation_And_SkillAbsorption_Ledger.m (Two-Engine Hand-Off & I_pub Golden Window)
%   4. Compute_Thirlwall_BoP_Ledger.m (Harrod-Thirlwall g_B Ceiling & ThirlwallGap = g_Y - g_B)
%
% Answers: "Do we help business do better by government doing less (or doing worse)?"
%   - Relative Basis: Private Sector (S1 + S2 + S3) share of Y_SNA (%) and Paid_kFTE (%).
%   - Absolute Basis: Real Domestic Private Output (Y_Priv_ExDC in BCurr), Productive Tradable
%     S2 Output (Y_S2_ExDC in BCurr), Net Domestic Jobs (kFTE), and BoP Ceiling g_B (%/yr).
%   - Bottleneck Tomography: Sector reactive lock-in (S4A_Rem share, S4B_BreakFix share),
%     HVDC trunk utilization & shadow congestion price mu_HVDC, Grid oligopoly markup M_olig,
%     and Baqaee-Farhi utilization pressure u_k / (eps_k + S_k).
%   - Topkis Cross-Sector Synergy Decomposition: Exact additive decomposition (< 1e-12) of
%     private-sector lift across isolated unit dials (Ref, Clean, Civic, Stewardship) vs.
%     coupled supermodular wedges under both Open-Loop and Closed-Loop Thirlwall BoP closure.
%
% Exported Audit Tables (when Opts.Write_CSV = true):
%   output/<Profile_ID>/Table45A_Sector_Relative_Vs_Absolute_<Profile_ID>.csv
%   output/<Profile_ID>/Table45B_Sector_Topkis_Synergy_Wedges_<Profile_ID>.csv
%   output/<Profile_ID>/Table45C_Sector_Load_And_Bottlenecks_<Profile_ID>.csv

if nargin < 1 || isempty(Params)
    Ensure_Workbench_Initialized;
    if ~isfield(Params, 'psi_retire_T') || ~isfield(Params, 'Kahui_ECE_13x5')
        Params = Configure_TimeGrid_Params(Configure_Model_Params(struct('dt', 3, 'Profile_ID', Params.Profile_ID)));
    end
elseif ischar(Params) || isstring(Params)
    sp_init = '4reg';
    if nargin >= 2 && isstruct(Opts) && isfield(Opts, 'Spatial_Mode') && ~isempty(Opts.Spatial_Mode)
        sp_init = char(Opts.Spatial_Mode);
    end
    Params = Configure_TimeGrid_Params(Configure_Model_Params(struct('dt', 3, 'Profile_ID', char(Params), 'Spatial_Mode', sp_init)));
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'psi_retire_T') || ~isfield(Params, 'Kahui_ECE_13x5')
    sp_init = '4reg';
    if isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
        sp_init = char(Params.Spatial_Mode);
    end
    pid_init = 'NZ_Dunedin1972';
    if isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID)
        pid_init = char(Params.Profile_ID);
    end
    Params = Configure_TimeGrid_Params(Configure_Model_Params(struct('dt', 3, 'Profile_ID', pid_init, 'Spatial_Mode', sp_init)));
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

sp_mode = '4reg';
if isfield(Opts, 'Spatial_Mode') && ~isempty(Opts.Spatial_Mode)
    sp_mode = char(Opts.Spatial_Mode);
elseif isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
    sp_mode = char(Params.Spatial_Mode);
end

enable_ndc = get_bool_opt(Opts, 'Enable_NDC', false);
write_csv  = get_bool_opt(Opts, 'Write_CSV',  false);
verbose_fl = get_bool_opt(Opts, 'Verbose',    false);
out_dir_in = get_str_opt(Opts,  'OutputDir',  '');

%% =========================================================================
%  BLOCK 1: FOUR CANONICAL REGIMES (OPEN-LOOP vs. CLOSED-LOOP THIRLWALL)
%    1. Doing_Less_Worse  ('coalition_2024'     : Austerity + Civic/Stewardship Retrenchment)
%    2. SS0_LTFM_Drift    ('ss0_ltfm'           : Status-Quo Baseline Drift)
%    3. SS2_Core_Compact  ('phase2_reform'      : Synchronized Human Cap + Clean Exergy + Stewardship)
%    4. SS2_Civic_Compact ('phase2_civic_doc1e' : Full Compact + Grassroots Civic Co-Production)
%% =========================================================================
Regime_Meta = { ...
    'Doing_Less_Worse',  'coalition_2024'; ...
    'SS0_LTFM_Drift',    'ss0_ltfm'; ...
    'SS2_Core_Compact',  'phase2_reform'; ...
    'SS2_Civic_Compact', 'phase2_civic_doc1e'};
nReg = size(Regime_Meta, 1);

Eq_OL = cell(nReg, 1);
Eq_CL = cell(nReg, 1);
for r = 1:nReg
    rc = Regime_Meta{r, 2};
    Eq_OL{r} = Compute_5Sector_Exergy_Equilibrium(Params, rc, ...
        struct('Enable_NDC', enable_ndc, 'Enable_Thirlwall_Closure', false));
    Eq_CL{r} = Compute_5Sector_Exergy_Equilibrium(Params, rc, ...
        struct('Enable_NDC', enable_ndc, 'Enable_Thirlwall_Closure', true));
end

Years = Eq_CL{1}.Years(:);
T_len = numel(Years);
dt_tot = max(1.0, Years(end) - Years(1));
idx_mid = 1 + floor((T_len - 1) / 2);
dt_mid  = max(1.0, Years(idx_mid) - Years(1));

% Extract vectorized time-paths [T x nReg] for Open-Loop (OL) and Closed-Loop (CL):
M_OL = extract_regime_metrics_mat(Eq_OL, dt_mid, dt_tot, idx_mid);
M_CL = extract_regime_metrics_mat(Eq_CL, dt_mid, dt_tot, idx_mid);

% Relative vs. Absolute Paradox Audit Table across the 4 Regimes (Yr 0, Midpoint, Horizon):
Regime_ID_Col = Regime_Meta(:, 1);
Table45A = table( ...
    Regime_ID_Col, ...
    M_OL.Priv_Share_SNA_Pct_TxR(end, :)', ...
    M_CL.Priv_Share_SNA_Pct_TxR(end, :)', ...
    M_CL.Priv_Share_kFTE_Pct_TxR(end, :)', ...
    M_OL.Y_Priv_ExDC_TxR(1, :)', ...
    M_OL.Y_Priv_ExDC_TxR(idx_mid, :)', ...
    M_OL.Y_Priv_ExDC_TxR(end, :)', ...
    M_CL.Y_Priv_ExDC_TxR(idx_mid, :)', ...
    M_CL.Y_Priv_ExDC_TxR(end, :)', ...
    M_CL.Y_S2_ExDC_TxR(end, :)', ...
    M_CL.gY_Horizon_Pct_Rx1, ...
    M_CL.gB_Horizon_Pct_Rx1, ...
    M_CL.ThirlwallGap_Horizon_pp_Rx1, ...
    M_CL.NFA_PctGDP_End_Rx1, ...
    M_CL.r_Sov_End_Pct_Rx1, ...
    'VariableNames', { ...
    'Regime_ID', ...
    'Rel_PrivShare_SNA_End_OL_Pct', ...
    'Rel_PrivShare_SNA_End_CL_Pct', ...
    'Rel_PrivShare_PaidLabor_End_Pct', ...
    'Abs_Y_Priv_ExDC_Yr0_BCurr', ...
    'Abs_Y_Priv_ExDC_Mid_OL_BCurr', ...
    'Abs_Y_Priv_ExDC_End_OL_BCurr', ...
    'Abs_Y_Priv_ExDC_Mid_CL_BCurr', ...
    'Abs_Y_Priv_ExDC_End_CL_BCurr', ...
    'Abs_Y_S2_Tradable_End_CL_BCurr', ...
    'CAGR_gY_CL_PctYr', ...
    'Thirlwall_Ceiling_gB_CL_PctYr', ...
    'Thirlwall_Gap_gY_minus_gB_pp', ...
    'NFA_End_PctGDP', ...
    'Sovereign_Yield_End_Pct'});

%% =========================================================================
%  BLOCK 2: EXACT ADDITIVE TOPKIS CROSS-SECTOR SYNERGY DECOMPOSITION
%  Evaluates unit policy dials in {0, 1}^4 (with Aust_Scale = 0) via 'custom_dials':
%    d1: Ref_Scale   (Aspect 1+3 Human Capability & Enterprise Tax Rotation -> S4A release + S2)
%    d2: Clean_Scale (2-Node Clean Exergy & Electrification -> e_N/e_F lift + Fossil FX cut)
%    d3: Civic_Scale (Ostrom Grassroots Co-Production -> Volunteer gearing + S2/S4A spillover)
%    d4: Asset_Scale (Public Network & Grid Stewardship -> K_N, HVDC, S4B backlog compression)
%  Plus Austerity/Retrenchment Wedge: Doing_Less_Worse ('coalition_2024') - SS0_LTFM_Drift ('ss0_ltfm').
%% =========================================================================
% 9 dial states: Base0, 4 isolated unit dials, 2 pair sub-stacks, 3-dial core, Full 4-dial stack
Dial_Configs = { ...
    'D0_Zero_Dial_Anchor',         [0, 0, 0, 0]; ...
    'D1_Iso_HumanCap_Enterprise',  [1, 0, 0, 0]; ...
    'D2_Iso_CleanExergy_Grid',     [0, 1, 0, 0]; ...
    'D3_Iso_Civic_CoProduction',   [0, 0, 1, 0]; ...
    'D4_Iso_PublicStewardship',    [0, 0, 0, 1]; ...
    'D12_Pair_HC_x_CleanExergy',   [1, 1, 0, 0]; ...
    'D124_Core_HC_Exergy_Steward', [1, 1, 0, 1]; ...
    'D1234_Full_Coupled_Stack',    [1, 1, 1, 1]};
nD = size(Dial_Configs, 1);

EqD_OL = cell(nD, 1);
EqD_CL = cell(nD, 1);
for d = 1:nD
    dv = Dial_Configs{d, 2};
    d_opts_ol = struct('Ref_Scale', dv(1), 'Clean_Scale', dv(2), 'Civic_Scale', dv(3), ...
        'Def_Scale', 0.0, 'Asset_Scale', dv(4), 'Aust_Scale', 0.0, ...
        'Enable_NDC', enable_ndc, 'Enable_Thirlwall_Closure', false);
    d_opts_cl = d_opts_ol;
    d_opts_cl.Enable_Thirlwall_Closure = true;
    EqD_OL{d} = Compute_5Sector_Exergy_Equilibrium(Params, 'custom_dials', d_opts_ol);
    EqD_CL{d} = Compute_5Sector_Exergy_Equilibrium(Params, 'custom_dials', d_opts_cl);
end

MD_OL = extract_regime_metrics_mat(EqD_OL, dt_mid, dt_tot, idx_mid);
MD_CL = extract_regime_metrics_mat(EqD_CL, dt_mid, dt_tot, idx_mid);

Wedges_OL = compute_topkis_wedges(MD_OL, M_OL);
Wedges_CL = compute_topkis_wedges(MD_CL, M_CL);

Wedge_Labels = { ...
    'W0_Austerity_DoingWorse_vs_SS0'; ...
    'W1_Isolated_HumanCap_And_Zh'; ...
    'W2_Isolated_CleanExergy_Grid'; ...
    'W3_Isolated_Civic_CoProduction'; ...
    'W4_Isolated_PublicStewardship'; ...
    'W5_Synergy_HC_x_CleanExergy'; ...
    'W6_Synergy_Stewardship_x_Core'; ...
    'W7_Synergy_Civic_x_FullStack'; ...
    'TOTAL_Isolated_Sum_W1_to_W4'; ...
    'TOTAL_Supermodular_Synergy_W5_to_W7'; ...
    'TOTAL_Coupled_Lift_D1234_vs_D0'};

Table45B = table( ...
    Wedge_Labels, ...
    Wedges_OL.dY_Priv_End_BCurr, ...
    Wedges_CL.dY_Priv_End_BCurr, ...
    Wedges_CL.dY_Priv_End_BCurr - Wedges_OL.dY_Priv_End_BCurr, ...
    Wedges_OL.dY_S2_End_BCurr, ...
    Wedges_CL.dY_S2_End_BCurr, ...
    Wedges_CL.dgB_PctYr, ...
    Wedges_CL.dExports_End_BCurr, ...
    'VariableNames', { ...
    'Wedge_ID', ...
    'dY_Priv_ExDC_End_OL_BCurr', ...
    'dY_Priv_ExDC_End_CL_BCurr', ...
    'Thirlwall_BoP_Amplification_BCurr', ...
    'dY_S2_Tradable_End_OL_BCurr', ...
    'dY_S2_Tradable_End_CL_BCurr', ...
    'dgB_ThirlwallCeiling_CL_PctYr', ...
    'dExports_End_CL_BCurr'});

%% =========================================================================
%  BLOCK 3: SECTOR CAPACITY, UTILIZATION BOTTLENECKS, & UPSTREAM BRIDGES
%  Routes Resilience Slack (S1..S5, Baqaee-Farhi Utilization Pressure) and
%  JobCreation (5-Regime Skill GE, 60-yr Engine 1 -> Engine 2 Hand-Off, & I_pub Frontier)
%% =========================================================================
Res_Out = Compute_Resilience_Slack_And_SDG_Ledger(Params, ...
    struct('Spatial_Mode', sp_mode, 'Write_CSV', false, 'Verbose', false));
Job_Out = Compute_JobCreation_And_SkillAbsorption_Ledger(Params, ...
    struct('Write_CSV', false));
BoP_CL  = Compute_Thirlwall_BoP_Ledger(Params, ...
    struct('Enable_NDC', enable_ndc, 'Enable_Thirlwall_Closure', true, 'Write_CSV', false, 'Verbose', false));

% Horizon utilization & bottleneck indicators across the 4 canonical regimes (Closed-Loop):
S4A_Rem_Share_End_Rx1     = zeros(nReg, 1);
S4A_Released_kFTE_End_Rx1 = zeros(nReg, 1);
S4B_Backlog_Pct_End_Rx1   = zeros(nReg, 1);
S4B_BreakFix_Sh_End_Rx1   = zeros(nReg, 1);
S4B_EffCap_Ratio_End_Rx1  = zeros(nReg, 1);
HVDC_Util_Peak_Rx1        = zeros(nReg, 1);
mu_HVDC_Peak_Rx1          = zeros(nReg, 1);
M_Olig_Grid_End_Rx1       = zeros(nReg, 1);
Exergy_Mult_End_Rx1       = zeros(nReg, 1);

for r = 1:nReg
    eq = Eq_CL{r};
    y_s4a_tot = eq.Y_Sector_SNA_Tx6(end, 4);
    S4A_Rem_Share_End_Rx1(r)     = 100.0 * (eq.Y_S4A_Rem_Regret_t(end) / max(1e-12, y_s4a_tot));
    S4A_Released_kFTE_End_Rx1(r) = eq.L_S4A_Released_kFTE(end);
    S4B_Backlog_Pct_End_Rx1(r)   = eq.S4B_Renewal_Backlog_Pct_t(end);
    S4B_BreakFix_Sh_End_Rx1(r)   = 100.0 * eq.S4B_Reactive_Cost_Share_t(end);
    S4B_EffCap_Ratio_End_Rx1(r)  = 100.0 * (eq.Y_S4B_Effective_Cap_BCurr_t(end) / max(1e-12, eq.Y_Sector_SNA_Tx6(end, 5)));
    HVDC_Util_Peak_Rx1(r)        = 100.0 * max(eq.HVDC_Util_Primary_t);
    mu_HVDC_Peak_Rx1(r)          = max(eq.mu_HVDC_t);
    M_Olig_Grid_End_Rx1(r)       = eq.M_Olig_Grid_t(end);
    Exergy_Mult_End_Rx1(r)       = eq.Exergy_Gain_Mult_t(end);
end

Table45C = table( ...
    Regime_ID_Col, ...
    S4A_Rem_Share_End_Rx1, ...
    S4A_Released_kFTE_End_Rx1, ...
    S4B_Backlog_Pct_End_Rx1, ...
    S4B_BreakFix_Sh_End_Rx1, ...
    S4B_EffCap_Ratio_End_Rx1, ...
    HVDC_Util_Peak_Rx1, ...
    mu_HVDC_Peak_Rx1, ...
    M_Olig_Grid_End_Rx1, ...
    Exergy_Mult_End_Rx1, ...
    'VariableNames', { ...
    'Regime_ID', ...
    'S4A_Reactive_Spend_Share_End_Pct', ...
    'S4A_Released_To_Cap_And_S2_kFTE', ...
    'S4B_Renewal_Backlog_End_Pct', ...
    'S4B_Emergency_BreakFix_Share_End_Pct', ...
    'S4B_Effective_Physical_Yield_End_Pct', ...
    'HVDC_Corridor_Peak_Util_Pct', ...
    'HVDC_Peak_Shadow_Congestion_mu', ...
    'Grid_Oligopoly_Markup_End', ...
    'SecondLaw_Exergy_Gain_Mult_End'});

csv_a = ''; csv_b = ''; csv_c = '';
if write_csv
    out_dir = Resolve_IGW_OutputDir(out_dir_in, Params.Profile_ID);
    csv_a = fullfile(out_dir, sprintf('Table45A_Sector_Relative_Vs_Absolute_%s.csv', Params.Profile_ID));
    csv_b = fullfile(out_dir, sprintf('Table45B_Sector_Topkis_Synergy_Wedges_%s.csv', Params.Profile_ID));
    csv_c = fullfile(out_dir, sprintf('Table45C_Sector_Load_And_Bottlenecks_%s.csv', Params.Profile_ID));
    writetable(Table45A, csv_a);
    writetable(Table45B, csv_b);
    writetable(Table45C, csv_c);
end

Out = struct();
Out.Profile_ID               = Params.Profile_ID;
Out.Currency_ISO             = Eq_CL{1}.Currency_ISO;
Out.Spatial_Mode             = sp_mode;
Out.Enable_NDC               = enable_ndc;
Out.Years                    = Years;
Out.Idx_Midpoint             = idx_mid;
Out.Regime_IDs               = Regime_ID_Col;
Out.Macro_Sector_Names       = Eq_CL{1}.Macro_Sector_Names;
Out.Eq_OpenLoop              = Eq_OL;
Out.Eq_ClosedLoop            = Eq_CL;
Out.Metrics_OpenLoop         = M_OL;
Out.Metrics_ClosedLoop       = M_CL;
Out.Dial_Configs             = Dial_Configs;
Out.Wedge_Labels             = Wedge_Labels;
Out.Wedges_OpenLoop          = Wedges_OL;
Out.Wedges_ClosedLoop        = Wedges_CL;
Out.Resilience_Bridge        = Res_Out;
Out.JobCreation_Bridge       = Job_Out;
Out.Thirlwall_ClosedLoop     = BoP_CL;
Out.Table45A_RelVsAbs        = Table45A;
Out.Table45B_TopkisWedges    = Table45B;
Out.Table45C_Bottlenecks     = Table45C;
Out.CSV_Paths                = struct('Table45A', csv_a, 'Table45B', csv_b, 'Table45C', csv_c);

if verbose_fl
    disp(Table45A);
    disp(Table45B);
    disp(Table45C);
end
end

%% =========================================================================
%  LOCAL HELPER 1: VECTORIZED REGIME METRIC EXTRACTION & THIRLWALL g_B
%% =========================================================================
function M = extract_regime_metrics_mat(EqCell, dt_mid, dt_tot, idx_mid)
nR    = numel(EqCell);
T_len = numel(EqCell{1}.Years);

Y_SNA_TxR           = zeros(T_len, nR);
Y_ExDC_TxR          = zeros(T_len, nR);
Y_Priv_SNA_TxR      = zeros(T_len, nR);
Y_Priv_ExDC_TxR     = zeros(T_len, nR);
Y_S1_TxR            = zeros(T_len, nR);
Y_S2_ExDC_TxR       = zeros(T_len, nR);
Y_S3_ExDC_TxR       = zeros(T_len, nR);
Y_Pub_S4_S5_TxR     = zeros(T_len, nR);
Priv_Share_SNA_TxR  = zeros(T_len, nR);
Priv_Share_kFTE_TxR = zeros(T_len, nR);
Exports_TxR         = zeros(T_len, nR);
Imports_TxR         = zeros(T_len, nR);

gY_Horizon_Rx1      = zeros(nR, 1);
gB_Horizon_Rx1      = zeros(nR, 1);
Gap_Horizon_Rx1     = zeros(nR, 1);
gY_Mid_Rx1          = zeros(nR, 1);
gB_Mid_Rx1          = zeros(nR, 1);
NFA_End_Rx1         = zeros(nR, 1);
r_Sov_End_Rx1       = zeros(nR, 1);

for r = 1:nR
    eq     = EqCell{r};
    Y6     = eq.Y_Sector_SNA_Tx6;
    L6     = eq.Paid_kFTE_Tx6;
    dc_t   = eq.DC_Enclave_SNA_BCurr_t(:);
    y_tot  = eq.Y_SNA_BCurr_t(:);
    y_exdc = eq.Y_ExDC_BCurr_t(:);

    % Private market sectors = S1 (Primary) + S2 (Tradable Mfg/Knowledge/Exergy) + S3 (Market Non-Tradables)
    y_priv_sna  = Y6(:, 1) + Y6(:, 2) + Y6(:, 3);
    y_priv_exdc = y_priv_sna - dc_t;
    y_pub_tot   = Y6(:, 4) + Y6(:, 5) + Y6(:, 6);

    % Non-enclave S2 vs S3 decomposition using exact enclave split from Base_NonEnergy / Exports identity:
    % Compute_5Sector_Exergy_Equilibrium allocates DC_Enclave across S2 and S3 while Exports uses
    % S2_Export_Share * (Y_S2 - dc_s2_share * DC_Enclave); recover exact S2_exDC from open/closed export identity:
    s1_x_sh = eq.SecSpec.SOE.S1_Export_Share;
    s2_x_sh = eq.SecSpec.SOE.S2_Export_Share;
    dc_x_b  = eq.SecSpec.SOE.DC_Export_Share_Base;
    dc_x_g  = eq.SecSpec.SOE.DC_Export_Share_PhiGain;
    eta_x1  = eq.Thirlwall_Params.Thirlwall_eta_X1_rer;
    eta_x2  = eq.Thirlwall_Params.Thirlwall_eta_X2_rer;
    rer_t   = eq.RER_NonTradable_t(:);

    dc_tot_sh = sum(eq.DC_Load_Share_Tx2, 2);
    phi_w_t   = (eq.phi_DC_N * eq.DC_Load_Share_Tx2(:, 1) + eq.phi_DC_S * eq.DC_Load_Share_Tx2(:, 2)) ...
              ./ max(1e-12, dc_tot_sh);
    phi_w_t(dc_tot_sh <= 0) = 0.0;

    x1_t      = s1_x_sh * Y6(:, 1) .* (rer_t .^ (-eta_x1));
    xdc_t     = (dc_x_b + dc_x_g * phi_w_t) .* dc_t;
    x2_exdc_t = max(0.0, eq.Exports_BCurr_t(:) - x1_t - xdc_t);
    y_s2_exdc = (x2_exdc_t ./ max(1e-12, s2_x_sh * (rer_t .^ (-eta_x2))));
    y_s3_exdc = y_priv_exdc - Y6(:, 1) - y_s2_exdc;

    l_priv = L6(:, 1) + L6(:, 2) + L6(:, 3);
    l_tot  = sum(L6, 2);

    Y_SNA_TxR(:, r)           = y_tot;
    Y_ExDC_TxR(:, r)          = y_exdc;
    Y_Priv_SNA_TxR(:, r)      = y_priv_sna;
    Y_Priv_ExDC_TxR(:, r)     = y_priv_exdc;
    Y_S1_TxR(:, r)            = Y6(:, 1);
    Y_S2_ExDC_TxR(:, r)       = y_s2_exdc;
    Y_S3_ExDC_TxR(:, r)       = y_s3_exdc;
    Y_Pub_S4_S5_TxR(:, r)     = y_pub_tot;
    Priv_Share_SNA_TxR(:, r)  = 100.0 * (y_priv_sna ./ max(1e-12, y_tot));
    Priv_Share_kFTE_TxR(:, r) = 100.0 * (l_priv ./ max(1e-12, l_tot));

    X_t = eq.Exports_BCurr_t(:);
    M_t = X_t - eq.Trade_Balance_BCurr_t(:);
    Exports_TxR(:, r) = X_t;
    Imports_TxR(:, r) = M_t;

    % Exact autonomous-import-adjusted Harrod-Thirlwall ceiling (matching Compute_Thirlwall_BoP_Ledger):
    M_base_t  = eq.Base_NonEnergy_Imp_BCurr_t(:);
    M_auton_t = eq.Fossil_Import_BCurr_t(:) + eq.DC_HW_Import_BCurr_t(:) ...
              + eq.Def_Imports_BCurr_t(:)   + eq.NDC_Outflow_BCurr_t(:);
    pi_base   = eq.Thirlwall_Params.Thirlwall_pi_nonenergy;

    [gY_m, gB_m] = eval_thirlwall_window(y_tot, X_t, M_t, M_base_t, M_auton_t, pi_base, idx_mid, dt_mid);
    [gY_h, gB_h] = eval_thirlwall_window(y_tot, X_t, M_t, M_base_t, M_auton_t, pi_base, T_len,   dt_tot);

    gY_Mid_Rx1(r)     = gY_m;
    gB_Mid_Rx1(r)     = gB_m;
    gY_Horizon_Rx1(r) = gY_h;
    gB_Horizon_Rx1(r) = gB_h;
    Gap_Horizon_Rx1(r)= gY_h - gB_h;
    NFA_End_Rx1(r)    = 100.0 * eq.NFA_to_GDP_t(end);
    r_Sov_End_Rx1(r)  = 100.0 * eq.r_Sovereign_t(end);
end

M = struct( ...
    'Y_SNA_TxR',                   Y_SNA_TxR, ...
    'Y_ExDC_TxR',                  Y_ExDC_TxR, ...
    'Y_Priv_SNA_TxR',              Y_Priv_SNA_TxR, ...
    'Y_Priv_ExDC_TxR',             Y_Priv_ExDC_TxR, ...
    'Y_S1_TxR',                    Y_S1_TxR, ...
    'Y_S2_ExDC_TxR',               Y_S2_ExDC_TxR, ...
    'Y_S3_ExDC_TxR',               Y_S3_ExDC_TxR, ...
    'Y_Pub_S4_S5_TxR',             Y_Pub_S4_S5_TxR, ...
    'Priv_Share_SNA_Pct_TxR',      Priv_Share_SNA_TxR, ...
    'Priv_Share_kFTE_Pct_TxR',     Priv_Share_kFTE_TxR, ...
    'Exports_TxR',                 Exports_TxR, ...
    'Imports_TxR',                 Imports_TxR, ...
    'gY_Mid_Pct_Rx1',              gY_Mid_Rx1, ...
    'gB_Mid_Pct_Rx1',              gB_Mid_Rx1, ...
    'gY_Horizon_Pct_Rx1',          gY_Horizon_Rx1, ...
    'gB_Horizon_Pct_Rx1',          gB_Horizon_Rx1, ...
    'ThirlwallGap_Horizon_pp_Rx1', Gap_Horizon_Rx1, ...
    'NFA_PctGDP_End_Rx1',          NFA_End_Rx1, ...
    'r_Sov_End_Pct_Rx1',           r_Sov_End_Rx1);
end

function [gY_pct, gB_pct] = eval_thirlwall_window(Y_t, X_t, M_t, M_base_t, M_auton_t, pi_base, idx_T, dt_w)
gY_pct   = 100.0 * ((Y_t(idx_T) / max(1e-12, Y_t(1))) ^ (1.0 / dt_w) - 1.0);
x_pct    = 100.0 * ((X_t(idx_T) / max(1e-12, X_t(1))) ^ (1.0 / dt_w) - 1.0);
s_base   = (M_base_t(1) / max(1e-12, M_t(1)) + M_base_t(idx_T) / max(1e-12, M_t(idx_T))) / 2.0;
s_auton  = 1.0 - s_base;
m_auton  = 100.0 * ((M_auton_t(idx_T) / max(1e-12, M_auton_t(1))) ^ (1.0 / dt_w) - 1.0);
gB_pct   = (x_pct - s_auton * m_auton) / max(1e-12, s_base * pi_base);
end

%% =========================================================================
%  LOCAL HELPER 2: EXACT ADDITIVE TOPKIS WEDGE OPERATOR (< 1e-12 CLOSURE)
%% =========================================================================
function W = compute_topkis_wedges(MD, M_Can)
% Dial indices in MD:
%   1 = D0 [0,0,0,0], 2 = D1 [1,0,0,0], 3 = D2 [0,1,0,0], 4 = D3 [0,0,1,0],
%   5 = D4 [0,0,0,1], 6 = D12 [1,1,0,0], 7 = D124 [1,1,0,1], 8 = D1234 [1,1,1,1]
% Canonical indices in M_Can:
%   1 = Doing_Less_Worse ('coalition_2024'), 2 = SS0_LTFM_Drift ('ss0_ltfm')
W = struct();
W.dY_Priv_End_BCurr  = decompose_vec(MD.Y_Priv_ExDC_TxR(end, :)',  M_Can.Y_Priv_ExDC_TxR(end, :)');
W.dY_Priv_Mid_BCurr  = decompose_vec(MD.Y_Priv_ExDC_TxR(ceil(size(MD.Y_Priv_ExDC_TxR, 1)/2), :)', ...
                                     M_Can.Y_Priv_ExDC_TxR(ceil(size(M_Can.Y_Priv_ExDC_TxR, 1)/2), :)');
W.dY_S2_End_BCurr    = decompose_vec(MD.Y_S2_ExDC_TxR(end, :)',    M_Can.Y_S2_ExDC_TxR(end, :)');
W.dExports_End_BCurr = decompose_vec(MD.Exports_TxR(end, :)',      M_Can.Exports_TxR(end, :)');
W.dgB_PctYr          = decompose_vec(MD.gB_Horizon_Pct_Rx1,        M_Can.gB_Horizon_Pct_Rx1);

% Full time-series Topkis wedges [T x 11] for Mirror-style trajectory plotting:
T_len = size(MD.Y_Priv_ExDC_TxR, 1);
YP    = MD.Y_Priv_ExDC_TxR;
YC    = M_Can.Y_Priv_ExDC_TxR;
w0_t  = YC(:, 1) - YC(:, 2);
w1_t  = YP(:, 2) - YP(:, 1);
w2_t  = YP(:, 3) - YP(:, 1);
w3_t  = YP(:, 4) - YP(:, 1);
w4_t  = YP(:, 5) - YP(:, 1);
w5_t  = (YP(:, 6) - YP(:, 1)) - (w1_t + w2_t);
w6_t  = (YP(:, 7) - YP(:, 1)) - ((YP(:, 6) - YP(:, 1)) + w4_t);
w7_t  = (YP(:, 8) - YP(:, 1)) - ((YP(:, 7) - YP(:, 1)) + w3_t);
iso_t = w1_t + w2_t + w3_t + w4_t;
syn_t = w5_t + w6_t + w7_t;
tot_t = YP(:, 8) - YP(:, 1);
W.dY_Priv_Path_Tx11 = [w0_t, w1_t, w2_t, w3_t, w4_t, w5_t, w6_t, w7_t, iso_t, syn_t, tot_t];
assert(max(abs((iso_t + syn_t) - tot_t)) < 1e-12 * max(1.0, max(abs(tot_t))), ...
    'IGWelfare:TopkisClosureViolation', 'Topkis cross-sector wedges failed exact additive closure.');
end

function w11 = decompose_vec(vD, vCan)
% vD: [8 x 1] dial evaluations; vCan: [4 x 1] canonical regime evaluations
w0  = vCan(1) - vCan(2); % Doing_Less_Worse - SS0_LTFM_Drift
w1  = vD(2) - vD(1);     % Isolated Ref_Scale
w2  = vD(3) - vD(1);     % Isolated Clean_Scale
w3  = vD(4) - vD(1);     % Isolated Civic_Scale
w4  = vD(5) - vD(1);     % Isolated Asset_Scale
w5  = (vD(6) - vD(1)) - (w1 + w2);               % Supermodular Wedge: HC/Zh x Clean Exergy
w6  = (vD(7) - vD(1)) - ((vD(6) - vD(1)) + w4);  % Supermodular Wedge: Stewardship x (HC + Exergy)
w7  = (vD(8) - vD(1)) - ((vD(7) - vD(1)) + w3);  % Supermodular Wedge: Civic x (Core 3-Dial Stack)
iso = w1 + w2 + w3 + w4;
syn = w5 + w6 + w7;
tot = vD(8) - vD(1);
w11 = [w0; w1; w2; w3; w4; w5; w6; w7; iso; syn; tot];
end

function v = get_bool_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = logical(S.(fn));
else
    v = logical(defv);
end
end

function s = get_str_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = defv;
end
end
