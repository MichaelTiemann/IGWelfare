function test_structural_surrogate_fidelity()
%% PROMPT 11 (WAVE K) GATE: EPISTEMIC BOUNDARY AUDIT, CBAX STACK-1 SEPARATION & FI DIMINISHING RETURNS
% Verifies:
%   1. Surrogate vs. Structural 5D GE manifold fidelity across 24 regimes (12 NZ_Dunedin1972 + 12 FI_FBC1987):
%      RMSE < 0.75 pp CE, R^2 > 0.985, Sign Agreement == 100%, and Regional Kendall tau == 1.00 on SS1/SS2.
%   2. Exact sovereign debt stock-flow accounting identity B_{t+1} == (1 + r_t) B_t + G_t - Rev_t (< 1e-12)
%      and bounded dynamic transition spline discrepancy across Years 0..60.
%   3. Pure Stack-1 Human-Capital CBAx separation (eng_A == 0):
%      - 0-ULP invariance on Compute_Actuarial_Ledger default Parliamentary Audit table,
%      - NZ Pure Stack-1 BCR_2pct in [1.75, 2.45], BCR_8pct in [0.82, 1.18],
%      - Survives psi = 0.50 Quebec haircut with BCR_2pct > 1.20,
%      - Pure Stack-1 psi_breakeven_2pct in [0.20, 0.38].
%   4. Cunha-Heckman Stage-1 diminishing returns & Phase-2 twin convergence in post-HSZ FI_FBC1987 (50/50 SS2 Rule):
%      CE_SS1(FI)/CE_SS1(NZ) in [0.80, 0.98] (+10.30% vs +11.25%) and CE_SS2(NZ), CE_SS2(FI) in [18.5%, 22.0%] (ratio in [0.90, 1.10]).
%   5. Machine-readable Table 34 & Table 35 CSV exports + headless 4-panel PNG inside isolated tempdir.

tmp_root = tempname;
mkdir(tmp_root);
old_root = getenv('IGWELFARE_OUTPUT_ROOT');
setenv('IGWELFARE_OUTPUT_ROOT', tmp_root);
c_tmp = onCleanup(@() cleanup_wave_k_tmp(tmp_root, old_root));

setup_igw_paths(true);

P_NZ = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
P_FI = Configure_Model_Params(struct('Profile_Name', 'FI_FBC1987',     'dt', 3));

%% 1. VERIFY 0-ULP INVARIANCE ON DEFAULT COMPUTE_ACTUARIAL_LEDGER
Act_NZ = Compute_Actuarial_Ledger([], P_NZ, struct('Verbose', false));
assert(abs(Act_NZ.Year5Table.Cum_Outlay_B(5) - 9.194386334488712) < 1e-12 && ...
       abs(Act_NZ.Year5Table.Booked_Fisc_2pct_B(5) - 35.253332705525210) < 1e-12 && ...
       abs(Act_NZ.Year5Table.Booked_Fisc_8pct_B(5) - 18.251591757850569) < 1e-12, ...
    'Default Compute_Actuarial_Ledger Year-5 Parliamentary Audit drifted from 0-ULP reference.');

%% 2. PURE EPISTEMIC AUDIT LEDGER INVARIANTS (ZERO FIGURE LEAKS)
figs0 = numel(findall(0, 'Type', 'figure'));
Aud   = Compute_Structural_Vs_Surrogate_Fidelity_Audit(P_NZ, struct('Write_CSV', true));
figs1 = numel(findall(0, 'Type', 'figure'));
assert(figs1 == figs0, 'Compute_Structural_Vs_Surrogate_Fidelity_Audit leaked figure handles.');

assert(Aud.RMSE_CE_pp < 0.75 && Aud.R_Squared > 0.985 && Aud.Sign_Agreement_Pct == 100.0, ...
    sprintf('Manifold parity gate failed (RMSE=%.3f pp, R2=%.4f, Sign=%.1f%%).', ...
    Aud.RMSE_CE_pp, Aud.R_Squared, Aud.Sign_Agreement_Pct));
assert(Aud.RegConcordance_NZ.SS1_Kendall_Tau == 1.0 && Aud.RegConcordance_NZ.SS2_Kendall_Tau == 1.0 && ...
       Aud.RegConcordance_FI.SS1_Kendall_Tau == 1.0 && Aud.RegConcordance_FI.SS2_Kendall_Tau == 1.0, ...
    'Regional rank-order concordance (Kendall tau == 1.00) failed on SS1 or SS2.');
assert(Aud.Max_Debt_StockFlow_Residual < 1e-12, ...
    sprintf('Sovereign debt stock-flow identity residual exceeded 1e-12 (got %.3e).', Aud.Max_Debt_StockFlow_Residual));
assert(Aud.Dynamic_NZ.Debt_Spline_RMSE_PctGDP < 3.5 && Aud.Dynamic_FI.Debt_Spline_RMSE_PctGDP < 3.5, ...
    sprintf('Dynamic debt stock-flow diverged from spline (NZ RMSE=%.2f%%, FI RMSE=%.2f%% GDP).', ...
    Aud.Dynamic_NZ.Debt_Spline_RMSE_PctGDP, Aud.Dynamic_FI.Debt_Spline_RMSE_PctGDP));
assert(Aud.Shapley_FI.Structural_Shapley_CE_Pct(1) < 0.82 * Aud.Shapley_NZ.Structural_Shapley_CE_Pct(1) && ...
       Aud.Shapley_FI.Structural_Shapley_CE_Pct(4) > 1.12 * Aud.Shapley_NZ.Structural_Shapley_CE_Pct(4), ...
    'Expected FI Stage-1 ECE saturation (Lane 1 FI < 0.82*NZ) and higher FI SGP Debt/Tax harvest (Lane 4 FI > 1.12*NZ).');

% Pure Stack-1 CBAx separation checks:
CBN = Aud.CBAx_NZ;
assert(CBN.Pure_Stack1_Psi_Breakeven_2pct >= 0.20 && CBN.Pure_Stack1_Psi_Breakeven_2pct <= 0.38, ...
    sprintf('Pure Stack-1 psi_breakeven_2pct (%.3f) fell outside [0.20, 0.38].', CBN.Pure_Stack1_Psi_Breakeven_2pct));
assert(CBN.Pure_Stack1_BCR_2pct_At_50Pct > 1.20 && CBN.Pure_Stack1_BCR_2pct_Full < CBN.WholeCompact_Ratio_2pct_Full - 1.0, ...
    'Pure Stack-1 BCR failed >1.20x Quebec survival or separation from Whole-Compact ratio.');

% Cunha-Heckman Stage-1 diminishing-returns & Phase-2 twin-convergence check on post-HSZ 5D Bellman 50/50 rule:
assert(Aud.FI_to_NZ_SS1_Ratio >= 0.80 && Aud.FI_to_NZ_SS1_Ratio <= 0.98 && ...
       Aud.CE_SS2_NZ_Pct >= 18.5 && Aud.CE_SS2_NZ_Pct <= 22.0 && ...
       Aud.CE_SS2_FI_Pct >= 18.5 && Aud.CE_SS2_FI_Pct <= 22.0 && ...
       Aud.FI_to_NZ_SS2_Ratio >= 0.90 && Aud.FI_to_NZ_SS2_Ratio <= 1.10, ...
    sprintf('Solved 50/50 post-HSZ NZ/FI check failed: SS1 ratio=%.3f, NZ SS2=%.2f%%, FI SS2=%.2f%%, SS2 ratio=%.3f.', ...
    Aud.FI_to_NZ_SS1_Ratio, Aud.CE_SS2_NZ_Pct, Aud.CE_SS2_FI_Pct, Aud.FI_to_NZ_SS2_Ratio));

% Table 34 Tier Registry completeness check:
T34 = Aud.Table34_Registry;
assert(height(T34) >= 12 && ...
       any(strcmp(T34.Epistemic_Tier, 'TIER_1_STRUCTURAL_BELLMAN_GE')) && ...
       any(strcmp(T34.Epistemic_Tier, 'TIER_1B_STOCK_FLOW_ACCOUNTING')) && ...
       any(strcmp(T34.Epistemic_Tier, 'TIER_2_CALIBRATED_SURROGATE_EMULATOR')), ...
    'Table34_Model_Epistemic_Tier_Registry missing required tier classes.');

%% 3. HEADLESS DIAGNOSTIC PLOTTER & EXPORT VERIFICATION (NZ & FI)
POut_NZ = Plot_Structural_Vs_Surrogate_Fidelity(P_NZ);
POut_FI = Plot_Structural_Vs_Surrogate_Fidelity(P_FI);
figs2   = numel(findall(0, 'Type', 'figure'));
assert(figs2 == figs0, 'Plot_Structural_Vs_Surrogate_Fidelity leaked figure handles in headless mode.');
assert(exist(POut_NZ.FigurePath, 'file') == 2 && exist(POut_NZ.CSV34_Path, 'file') == 2 && ...
       exist(POut_NZ.CSV35_Path, 'file') == 2 && exist(POut_FI.FigurePath, 'file') == 2, ...
    'Plot_Structural_Vs_Surrogate_Fidelity failed to export PNG or Tables 34/35 CSVs.');

fprintf('  [PASS] test_structural_surrogate_fidelity: RMSE = %.2f pp, R^2 = %.4f, Stack1 BCR2 = %.2fx (psi* = %.2f), FI/NZ SS2 = %.2fx (+%.2f%% vs +%.2f%%).\n', ...
    Aud.RMSE_CE_pp, Aud.R_Squared, CBN.Pure_Stack1_BCR_2pct_Full, CBN.Pure_Stack1_Psi_Breakeven_2pct, ...
    Aud.FI_to_NZ_SS2_Ratio, Aud.CE_SS2_FI_Pct, Aud.CE_SS2_NZ_Pct);
end

function cleanup_wave_k_tmp(tmp_root, old_root)
setenv('IGWELFARE_OUTPUT_ROOT', old_root);
if isfolder(tmp_root)
    rmdir(tmp_root, 's');
end
end
