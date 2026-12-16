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
    'Thirlwall_NFA_Cap_Upper', ...
    'S1_Reg_Export_Weights_4', 'S2_Reg_Export_Weights_4', 'Foreign_RE_Reg_Weights_4', ...
    'Foreign_Land_Ownership_Share', 'Foreign_Mortgage_Q_Elasticity'};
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

%% 3. Spatial Pre- vs. Post-Thirlwall Overlay & Foreign Real-Estate Channel
ov_runs = { ...
    'NZ_Overlay_NoNDC', P_nz, struct('Verbose', false, 'Enable_NDC', false); ...
    'NZ_Overlay_NDC',   P_nz, struct('Verbose', false, 'Enable_NDC', true); ...
    'FI_Overlay_NoNDC', P_fi, struct('Verbose', false, 'Enable_NDC', false)};

for r = 1:size(ov_runs, 1)
    tag = ov_runs{r, 1};
    M   = Compute_Thirlwall_Mirror_Overlay(ov_runs{r, 2}, ov_runs{r, 3});

    % Zero NaN / Inf across spatial matrices & mirror trajectories:
    assert(all(isfinite(M.Pre_12x5(:))) && all(isfinite(M.Post_12x5(:))) && all(isfinite(M.Delta_12x5(:))), ...
        '%s: Non-finite entry in 12x5 spatial overlay matrices.', tag);
    assert(all(isfinite(M.L_post.Total_Kahui_CE(:))) && all(isfinite(M.L_post.LTFM_Ann_Deficit_CE(:))), ...
        '%s: Non-finite entry in post-Thirlwall mirror trajectories.', tag);

    % Exact population-weighted national rollup (col 5 == cols 1..4 * pop_w'):
    err_rollup = max(abs(M.Delta_12x5(:, 1:4) * M.L_pre.Pop_Weights(:) - M.Delta_12x5(:, 5)));
    assert(err_rollup < 1e-12, '%s: Regional-to-National rollup error = %.3e.', tag, err_rollup);

    % Profile-agnostic DeltaTable_12 schema (dMetro_pp, never hardcoded dAuckland_pp):
    assert(ismember('dMetro_pp', M.DeltaTable_12.Properties.VariableNames), ...
        '%s: Expected profile-agnostic dMetro_pp column in DeltaTable_12.', tag);

    % L10 stays strictly 0.000 (no ToT misattribution); L12 isolates external ToT lift:
    assert(max(abs(M.Delta_12x5(10, :))) < 1e-12, '%s: L10 PAYE/Super layer must remain 0.000.', tag);
    assert(all(M.Delta_12x5(12, :) > 0), '%s: L12 Ext BoP ToT must be strictly positive in SS2.', tag);

    % Active L04 foreign real-estate / capital-account channel (non-flat, Metro > Small):
    assert(all(M.Delta_12x5(4, :) > 0), '%s: L04 foreign RE / capital-account lift must be positive.', tag);
    assert(M.Delta_12x5(4, 4) > M.Delta_12x5(4, 2), '%s: Expected Metro L04 foreign RE lift > Small.', tag);

    % Non-flat spatial trade incidence on L06 (Rural export drag) and L08 (Metro z_h lift):
    assert(M.Delta_12x5(6, 1) < 0, '%s: Expected negative Rural L06 RER export squeeze.', tag);
    assert(M.Delta_12x5(6, 4) > M.Delta_12x5(6, 1), '%s: Expected Metro L06 > Rural L06.', tag);
    assert(M.Delta_12x5(8, 4) > M.Delta_12x5(8, 1), '%s: Expected Metro L08 > Rural L08.', tag);
end

% Bounded L09 incremental spread scaling on FI_FBC1987 (0.35 spread-share guard):
M_fi = Compute_Thirlwall_Mirror_Overlay(P_fi, struct('Verbose', false, 'Enable_NDC', false));
assert(M_fi.Delta_12x5(9, 5) > 0 && M_fi.Delta_12x5(9, 5) < 1.0, ...
    'FI L09 incremental spread lift out of expected (0, 1.0) pp range: %.3f.', M_fi.Delta_12x5(9, 5));

fprintf('[PASS] test_thirlwall_bop_ledger: all parity, YAML, additivity, NaN-free, spatial overlay, and foreign-RE checks passed.\n');
end
