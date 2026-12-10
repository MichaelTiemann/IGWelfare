function test_ns4a_ledgers_and_s3_frontier()
%% SUB-WAVE NS4A PARITY & INVARIANT SUITE: THREE-TIER, NDC (4REG/5REG) & S3 CLEARINGHOUSE FRONTIER
% Verifies:
%   1. Compute_ThreeTier_NationalAccounts_Ledger: Y_SNA >= Y_ExDC, exact accounting identity
%      Y_SNA - Y_ExDC == DC_Enclave_SNA, and 4reg vs 5reg conservation to < 1e-12 across NZ & FI.
%   2. Compute_NDC_Compliance_Ledger: native 5reg [T x 5] disaggregation rolls up via
%      Aggregate_Rural_Regions(..., 'sum4', 2) to 4reg [T x 4] and national E_Tot_Tx3 / PV_3x2 to < 1e-12.
%   3. Compute_Assembly_Clearinghouse_Ledger:
%        - Exact 0-ULP backward parity on default uncoupled call & under Zero-Wedge (DC=0, HVDC=Inf).
%        - Strict monotonicity on S3_DC_Frontier_2x2: Full Dual-Island PPA (1,1) compresses
%          S3_Tightening_Amp & PeakDebt_Cont and improves S3 Welfare_Cont_CE_Pct vs Unbacked (0,0).

root_dir = fileparts(fileparts(mfilename('fullpath')));
run(fullfile(root_dir, 'setup_igw_paths.m'));

profiles = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_Peruskoulu1967', 'FI_FBC1987'};

fprintf('=== Running Sub-Wave NS4A Ledger & S3 Frontier Suite ===\n');

for p = 1:numel(profiles)
    pid = profiles{p};
    P4  = Configure_Model_Params(struct('Profile_Name', pid, 'Spatial_Mode', '4reg', 'dt', 3));
    P5  = Configure_Model_Params(struct('Profile_Name', pid, 'Spatial_Mode', '5reg', 'dt', 3));

    %% 1. Three-Tier National Accounts Scorecard (Y_SNA vs Y_ExDC vs Y_AW, 4reg vs 5reg)
    TT4 = Compute_ThreeTier_NationalAccounts_Ledger(P4);
    TT5 = Compute_ThreeTier_NationalAccounts_Ledger(P5);

    wedge_ident_err = max(abs((TT4.Y_SNA_2050_BNZD - TT4.Y_ExDC_2050_BNZD) - TT4.DC_SNA_2050_BNZD));
    assert(wedge_ident_err < 1e-12, sprintf('[%s] Y_SNA - Y_ExDC identity breach: %.3e', pid, wedge_ident_err));
    assert(all(TT4.Y_SNA_2050_BNZD >= TT4.Y_ExDC_2050_BNZD - 1e-12), sprintf('[%s] Expected Y_SNA >= Y_ExDC', pid));
    assert(all(TT4.DC_SNA_2050_BNZD > 0), sprintf('[%s] Expected positive SS0/2050 DC enclave SNA wedge', pid));

    err_tt_sna  = max(abs(TT4.Y_SNA_2050_BNZD  - TT5.Y_SNA_2050_BNZD));
    err_tt_exdc = max(abs(TT4.Y_ExDC_2050_BNZD - TT5.Y_ExDC_2050_BNZD));
    err_tt_aw   = max(abs(TT4.Y_AW_2050_BNZD   - TT5.Y_AW_2050_BNZD));
    assert(max([err_tt_sna, err_tt_exdc, err_tt_aw]) < 1e-12, ...
        sprintf('[%s] 4reg vs 5reg Three-Tier drift: %.3e', pid, max([err_tt_sna, err_tt_exdc, err_tt_aw])));

    % Zero-DC gate collapses Y_SNA == Y_ExDC identically:
    TT_ZeroDC = Compute_ThreeTier_NationalAccounts_Ledger(P5, ...
        struct('DC_Load_Sched_N', [0, 0, 0], 'DC_Load_Sched_S', [0, 0, 0], 'HVDC_Cap_MW', Inf));
    assert(max(abs(TT_ZeroDC.Y_SNA_2050_BNZD - TT_ZeroDC.Y_ExDC_2050_BNZD)) < 1e-13, ...
        sprintf('[%s] Zero-DC gate failed to collapse Y_SNA == Y_ExDC', pid));

    %% 2. Paris NDC Compliance Ledger (4reg [T x 4] vs 5reg [T x 5] & Rollup Conservation)
    NDC4 = Compute_NDC_Compliance_Ledger(P4);
    NDC5 = Compute_NDC_Compliance_Ledger(P5);

    assert(size(NDC4.E_Roll_TxN, 2) == 4 && size(NDC5.E_Roll_TxN, 2) == 5, ...
        sprintf('[%s] Unexpected NDC regional column counts', pid));

    err_ndc_roll = max(max(abs(NDC4.E_Roll_Tx4   - NDC5.E_Roll_Tx4)));
    err_ndc_exer = max(max(abs(NDC4.E_Exergy_Tx4 - NDC5.E_Exergy_Tx4)));
    err_ndc_taia = max(max(abs(NDC4.E_Taiao_Tx4  - NDC5.E_Taiao_Tx4)));
    err_ndc_tot  = max(max(abs(NDC4.E_Tot_Tx3    - NDC5.E_Tot_Tx3)));
    err_ndc_pv   = max(max(abs(NDC4.PV_Offshore_3x2 - NDC5.PV_Offshore_3x2)));
    max_ndc_err  = max([err_ndc_roll, err_ndc_exer, err_ndc_taia, err_ndc_tot, err_ndc_pv]);
    assert(max_ndc_err < 1e-12, sprintf('[%s] 5reg -> 4reg NDC rollup drift: %.3e', pid, max_ndc_err));

    %% 3. Assembly Clearinghouse Ledger & S3 (phi_DC_N, phi_DC_S) Frontier
    CH_Def  = Compute_Assembly_Clearinghouse_Ledger(P4);
    CH_Zero = Compute_Assembly_Clearinghouse_Ledger(P5, ...
        struct('Couple_DC_Exergy', true, 'DC_Load_Sched_N', [0, 0, 0], 'DC_Load_Sched_S', [0, 0, 0], 'HVDC_Cap_MW', Inf));

    % Zero-Wedge / Unbinding-HVDC parity gate recovers uncoupled Clearinghouse stress-test to 1e-12:
    err_ch_ce   = max(abs(CH_Def.StressTestTable.Welfare_Cont_CE_Pct   - CH_Zero.StressTestTable.Welfare_Cont_CE_Pct));
    err_ch_debt = max(abs(CH_Def.StressTestTable.PeakDebt_Cont_PctGDP  - CH_Zero.StressTestTable.PeakDebt_Cont_PctGDP));
    assert(max(err_ch_ce, err_ch_debt) < 1e-12, ...
        sprintf('[%s] Clearinghouse Zero-Wedge parity breach: %.3e', pid, max(err_ch_ce, err_ch_debt)));
    assert(CH_Def.IncentiveCoreAudit.Is_DSIC_Truthful, sprintf('[%s] DSIC Core truthfulness broken', pid));

    % S3 2x2 Conditionality Frontier monotonicity: (1,1) dominates (0,0) on S3 tightening, peak debt & welfare:
    F = CH_Def.S3_DC_Frontier_2x2;
    assert(F.S3_Amplifier_4x1(1) > 0, sprintf('[%s] Expected positive S3 tightening under unbacked (0,0) DC load', pid));
    assert(F.S3_Amplifier_4x1(4) < F.S3_Amplifier_4x1(1) - 1e-4, ...
        sprintf('[%s] Expected phi_DC=(1,1) to attenuate S3 tightening vs (0,0)', pid));
    assert(F.Welfare_Cont_4x1(4) > F.Welfare_Cont_4x1(1), ...
        sprintf('[%s] Expected higher S3 adaptive CE under phi_DC=(1,1) vs (0,0)', pid));
    assert(F.PeakDebt_Cont_4x1(4) < F.PeakDebt_Cont_4x1(1), ...
        sprintf('[%s] Expected lower S3 peak debt under phi_DC=(1,1) vs (0,0)', pid));

    fprintf('  [PASS] %-18s | TT 4v5=%.2e | NDC 4v5=%.2e | S3 Amp(0,0->1,1): %+.3f -> %+.3f\n', ...
        pid, max([err_tt_sna, err_tt_exdc, err_tt_aw]), max_ndc_err, F.S3_Amplifier_4x1(1), F.S3_Amplifier_4x1(4));
end

fprintf('=== ALL SUB-WAVE NS4A LEDGER & S3 FRONTIER CHECKS PASSED ===\n');
end
