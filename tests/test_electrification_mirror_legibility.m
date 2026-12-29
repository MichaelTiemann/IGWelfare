function test_electrification_mirror_legibility()
%% TEST_ELECTRIFICATION_MIRROR_LEGIBILITY
% Verifies zero-double-counting electrification attribution in Compute_Synergy_And_Mirror_Ledger
% and Plot_Counterfactuals_And_MirrorInvestments across NZ_Dunedin1972 and FI_FBC1987:
%   1) Inv 4a + Inv 4b == Neg_4Inv_Kahui_CE(:,4) to < 1e-14 (zero outlay drift).
%   2) Pos_6a + Pos_6b + Pos_8_Net == Pos_6 + Pos_8 to < 1e-14 (0-ULP Default Bar invariance).
%   3) Solid 6b + L09 BoP Assist + Hatched Fuel-Bill Cap == Net Exergy Dividend (zero double-counting).
%   4) NZ Year-14 (2040) Net Exergy Dividend aligns with ~$10B+/yr benchmark while FI scales down honestly.
%   5) Exergy_Commitment_Scale = 0 collapses Hatched Exergy Cap cleanly to zero.

    Ensure_Workbench_Initialized();
    fprintf('[TEST] Running test_electrification_mirror_legibility...\n');

    L_nz = Compute_Synergy_And_Mirror_Ledger(struct('Profile_Name', 'NZ_Dunedin1972'));
    L_fi = Compute_Synergy_And_Mirror_Ledger(struct('Profile_Name', 'FI_FBC1987'));
    L_0  = Compute_Synergy_And_Mirror_Ledger(struct('Profile_Name', 'NZ_Dunedin1972', 'Enable_Exergy_Cap', false));

    % 1. Outlay partition conservation (< 1e-14)
    err_inv_nz = max(abs((L_nz.Neg_Inv4a_Geo_Kh_CE + L_nz.Neg_Inv4b_CERF_Kh_CE) - L_nz.Neg_5_Kahui(:, 5)));
    err_inv_fi = max(abs((L_fi.Neg_Inv4a_Geo_Kh_CE + L_fi.Neg_Inv4b_CERF_Kh_CE) - L_fi.Neg_5_Kahui(:, 5)));
    assert(err_inv_nz < 1e-14, sprintf('NZ Inv 4a+4b conservation failed: %.3e', err_inv_nz));
    assert(err_inv_fi < 1e-14, sprintf('FI Inv 4a+4b conservation failed: %.3e', err_inv_fi));
    assert(abs(L_nz.Neg_Inv4b_CERF_Kh_CE(end)) < 1e-3, 'CERF Inv 4b seed should retire near zero by Year 60.');

    % 2. Default 20.19% Bellman Bar invariance (< 1e-14)
    err_pos_nz = max(abs(sum(L_nz.Pos_13_Kahui, 2) - L_nz.Total_Kahui_CE));
    err_pos_fi = max(abs(sum(L_fi.Pos_13_Kahui, 2) - L_fi.Total_Kahui_CE));
    assert(err_pos_nz < 1e-14, sprintf('NZ 13-bar Default stack drifted from Total_Kahui_CE: %.3e', err_pos_nz));
    assert(err_pos_fi < 1e-14, sprintf('FI 13-bar Default stack drifted from Total_Kahui_CE: %.3e', err_pos_fi));

    % 3. Zero double-counting reconciliation at Year 14 (2040) and Year 60
    [~, i14] = min(abs(L_nz.Yr_Mir - 14.0));
    recon_14 = (L_nz.Exergy_Bellman_Booked_Kh_CE(i14) + L_nz.Pos_Exergy_Hatched_Kh_CE(i14)) - L_nz.Exergy_Net_Dividend_Kh_CE(i14);
    assert(abs(recon_14) < 1e-13, sprintf('NZ Yr 14 exergy reconciliation drift: %.3e', recon_14));

    nz_2040_B = L_nz.Exergy_Net_Dividend_Kh_BCurr(i14);
    fi_2040_B = L_fi.Exergy_Net_Dividend_Kh_BCurr(i14);
    assert(nz_2040_B >= 9.5 && nz_2040_B <= 12.0, ...
        sprintf('Expected NZ 2040 net exergy dividend ~10.7B NZD/yr, got %.2fB', nz_2040_B));
    assert(fi_2040_B >= 1.5 && fi_2040_B <= 3.5 && fi_2040_B < 0.35 * nz_2040_B, ...
        sprintf('Expected FI 2040 net exergy dividend ~2.2B EUR/yr (<35%% of NZ), got %.2fB', fi_2040_B));

    % 4. Boolean toggle collapse
    assert(max(abs(L_0.Pos_Exergy_Hatched_Kh_CE)) == 0, 'Enable_Exergy_Cap=false must zero Hatched Exergy Cap.');
    assert(max(abs(L_0.Total_Kahui_CE - L_nz.Total_Kahui_CE)) < 1e-15, 'Toggle must not shift Default Bar.');

    % 5. Box Score Table integrity
    assert(height(L_nz.Table20B_BoxScore) == 6, 'Expected 6-row Coalition Assist Box Score.');

    fprintf('[PASS] test_electrification_mirror_legibility (NZ 2040 Net Exergy = +%.2fB NZD/yr | FI 2040 = +%.2fB EUR/yr)\n', ...
        nz_2040_B, fi_2040_B);
end
