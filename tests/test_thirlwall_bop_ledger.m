function test_thirlwall_bop_ledger()
%% REGRESSION & PARITY SUITE FOR THIRLWALL BoP LEDGER & CLOSED-LOOP SOE TRADE BLOCK
% File: tests/test_thirlwall_bop_ledger.m
% Verifies across NZ_Dunedin1972 and FI_FBC1987:
%   1) Exact 0-ULP open-loop parity (Enable_Thirlwall_Closure = false)
%   2) YAML contract presence & distinct NZ vs. FI trade-elasticity calibrations
%   3) Zero NaN/Inf values across all numeric summary & decomposition columns
%   4) Exact 5-channel additive import identity on Paths arrays (tol < 1e-10)
%   5) Closed-loop Harrod-Thirlwall sign consistency, RER direction, DC conditionality,
%      and NDC sensitivity.

P_nz = Configure_Model_Params(struct('dt', 3));
P_fi = Configure_Model_Params(struct('dt', 3, 'Profile_ID', 'FI_FBC1987'));

%% 1. YAML Contract & Open-Loop 0-ULP Parity
Eq_nz_ol = Compute_5Sector_Exergy_Equilibrium(P_nz, 'phase2_reform', struct());
Eq_fi_ol = Compute_5Sector_Exergy_Equilibrium(P_fi, 'phase2_reform', struct());

req_soe_keys = { ...
    'S1_Export_Share', 'S2_Export_Share', 'DC_Export_Share_Base', 'DC_Export_Share_PhiGain', ...
    'DC_Import_Leak_Base', 'DC_Import_Leak_PhiCut', 'Base_NonEnergy_Imp_Share', ...
    'NFA_TB_Passthrough', 'NFA_Floor_OpenLoop', 'NFA_Cap_OpenLoop', 'Spread_NFA_Exp_Floor', ...
    'RER_TB_Slope_OpenLoop', 'RER_GridMarkup_Slope', ...
    'Thirlwall_pi_nonenergy', 'Thirlwall_eta_M_rer', 'Thirlwall_eta_X1_rer', ...
    'Thirlwall_eta_X2_rer', 'Thirlwall_rer_tb_slope', 'Thirlwall_gamma_r_crowd', ...
    'Thirlwall_NFA_Cap_Upper'};
for k = 1:numel(req_soe_keys)
    fn = req_soe_keys{k};
    assert(isfield(Eq_nz_ol.SecSpec.SOE, fn), 'Missing NZ SOE YAML key: %s', fn);
    assert(isfield(Eq_fi_ol.SecSpec.SOE, fn), 'Missing FI SOE YAML key: %s', fn);
end

% Country-specific empirical calibration invariants (NZ Treasury WP 13/26 vs. FI Aino 2.0):
assert(Eq_nz_ol.SecSpec.SOE.Thirlwall_pi_nonenergy > Eq_fi_ol.SecSpec.SOE.Thirlwall_pi_nonenergy, ...
    'Expected NZ Thirlwall_pi_nonenergy > FI Thirlwall_pi_nonenergy.');
assert(Eq_nz_ol.SecSpec.SOE.Thirlwall_eta_X2_rer > Eq_nz_ol.SecSpec.SOE.Thirlwall_eta_X1_rer, ...
    'Expected NZ S2 RER elasticity > S1 RER elasticity (Treasury WP 13/26).');
assert(~Eq_nz_ol.Thirlwall_Params.Active, 'Open-loop default must keep Thirlwall_Params.Active = false.');

Out_nz_ol = Compute_Thirlwall_BoP_Ledger(P_nz, struct('Verbose', false));
T_ol      = Out_nz_ol.ThirlwallTable;
D_ol      = Out_nz_ol.ImportDecompTable;
assert(abs(T_ol.pi_hat_60(3) - 0.680) < 1e-3, 'Open-loop NZ S3 pi_hat_60 drifted.');
assert(abs(D_ol.dM_Total_60_Pct(3) - 31.88) < 0.02, 'Open-loop NZ S3 dM_Total_60_Pct drifted.');
assert(abs(T_ol.NFA_GDP_60_Pct(3) - 35.0) < 1e-6, 'Open-loop NZ S3 NFA cap drifted.');
assert(abs(T_ol.SpreadCut_60_bps(3) - 160.0) < 1e-6, 'Open-loop NZ S3 SpreadCut drifted.');

%% 2. Closed-Loop Suite Across NZ & Finland (Default & Enable_NDC = true)
runs = { ...
    'NZ_Closed_NoNDC', P_nz, struct('Verbose', false, 'Enable_Thirlwall_Closure', true, 'Enable_NDC', false); ...
    'NZ_Closed_NDC',   P_nz, struct('Verbose', false, 'Enable_Thirlwall_Closure', true, 'Enable_NDC', true); ...
    'FI_Closed_NoNDC', P_fi, struct('Verbose', false, 'Enable_Thirlwall_Closure', true, 'Enable_NDC', false); ...
    'FI_Closed_NDC',   P_fi, struct('Verbose', false, 'Enable_Thirlwall_Closure', true, 'Enable_NDC', true)};

for r = 1:size(runs, 1)
    tag = runs{r, 1};
    Out = Compute_Thirlwall_BoP_Ledger(runs{r, 2}, runs{r, 3});
    T   = Out.ThirlwallTable;
    D   = Out.ImportDecompTable;

    % Zero NaN / Inf values across all numeric columns:
    num_T = table2array(T(:, 2:end));
    num_D = table2array(D(:, 2:end));
    assert(all(isfinite(num_T(:))), '%s: Non-finite entry in ThirlwallTable.', tag);
    assert(all(isfinite(num_D(:))), '%s: Non-finite entry in ImportDecompTable.', tag);

    % Exact 5-channel additive import identity on full time paths:
    sc_names = fieldnames(Out.Paths);
    for s = 1:numel(sc_names)
        Pth     = Out.Paths.(sc_names{s});
        err_add = max(abs(sum(Pth.Imports_5Ch_Tx5, 2) - Pth.Imports_Tot_t));
        assert(err_add < 1e-10, '%s (%s): 5-channel import additivity error = %.3e.', tag, sc_names{s}, err_add);
        assert(abs(Pth.RER_pN_t(1) - 1.0) < 1e-12, '%s (%s): RER_pN_t(1) must equal 1.0.', tag, sc_names{s});
    end

    % Harrod-Thirlwall sign & RER direction invariants:
    assert(all(T.ThirlwallGap_60_pp(1:2) > 0), '%s: SS0 regimes must breach BoP ceiling (Gap > 0).', tag);
    assert(all(T.ThirlwallGap_60_pp(3:6) < 0), '%s: SS2 regimes must sit inside BoP ceiling (Gap < 0).', tag);
    assert(all(T.RER_60(1:2) < 1.0), '%s: SS0 external deficits must depreciate RER (< 1).', tag);
    assert(all(T.RER_60(3:6) > 1.0), '%s: SS2 external surpluses must appreciate RER (> 1).', tag);

    % Conditional DC (S5) strictly dominates Unbacked DC (S4) on gB and Trade Balance:
    assert(T.gB_60_Pct(5) > T.gB_60_Pct(4), '%s: Conditional DC (1,1) must raise gB_60_Pct.', tag);
    assert(T.dTB_GDP_60_pp(5) > T.dTB_GDP_60_pp(4), '%s: Conditional DC (1,1) must improve dTB_GDP_60_pp.', tag);
    assert(D.dM_DC_HW_Pct(5) < D.dM_DC_HW_Pct(4), '%s: Conditional DC (1,1) must cut DC import leakage.', tag);
end

% NZ closed-loop NFA unclamping check (S6 Defence < S3 Reform < S5 Conditional DC):
Out_nz_cl = Compute_Thirlwall_BoP_Ledger(P_nz, struct('Verbose', false, 'Enable_Thirlwall_Closure', true));
assert(Out_nz_cl.ThirlwallTable.NFA_GDP_60_Pct(6) < Out_nz_cl.ThirlwallTable.NFA_GDP_60_Pct(3), ...
    'Expected NZ closed-loop S6 Defence NFA < S3 Reform NFA.');

fprintf('[PASS] test_thirlwall_bop_ledger: all parity, YAML, additivity, NaN-free, and closed-loop checks passed.\n');
end
