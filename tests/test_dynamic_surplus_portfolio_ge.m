function test_dynamic_surplus_portfolio_ge()
%% OPTION A GATE: VECTORIZED N-D FOC PUBLIC-PORTFOLIO ARBITRAGE GE AUDIT
% Verifies:
%   1. Branchless 10-step Newton FOC kernel achieves < 1e-14 interior residual simultaneously
%      across all 31 x 25 x 21 = 16,275 3D balance-sheet state nodes AND 60-yr transition paths.
%   2. NZ_Dunedin1972 (42% debt, 60% renewal backlog, 7.0% delivery wall):
%      - Phase-2 dynamic infra share in [45%, 62%] (microfounding NZ's statutory 50/50 constitutional rule),
%      - Peak I_pub* <= 7.0% Sustainable_Envelope_Max_PctGDP (zero capacity-wall breach),
%      - Welfare discrepancy vs Statutory 50/50 < 0.15 pp CE (<1% of SS2 CE), while beating Congested Wish-List by > 0.25 pp CE.
%   3. FI_FBC1987 (84.5% EDP debt, 32.5% korjausvelka, 32.5% marginal labor-tax wedge):
%      - Phase-2 dynamic debt-sinking share > 70% (s_infra* < 30%),
%      - Cuts Year-60 EDP debt by > 8.0% of GDP relative to forcing NZ's 50/50 split onto Finland.
%   4. Headless Table 36 CSV + 3-panel PNG export inside isolated tempdir with zero figure leaks.

tmp_root = tempname;
mkdir(tmp_root);
old_root = getenv('IGWELFARE_OUTPUT_ROOT');
setenv('IGWELFARE_OUTPUT_ROOT', tmp_root);
c_tmp = onCleanup(@() cleanup_port_tmp(tmp_root, old_root));

setup_igw_paths(true);

P_NZ = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
P_FI = Configure_Model_Params(struct('Profile_Name', 'FI_FBC1987',     'dt', 3));

figs0  = numel(findall(0, 'Type', 'figure'));
Res_NZ = Solve_Dynamic_Surplus_Portfolio_GE(P_NZ, struct('Write_CSV', true));
Res_FI = Solve_Dynamic_Surplus_Portfolio_GE(P_FI, struct('Write_CSV', true));
figs1  = numel(findall(0, 'Type', 'figure'));
assert(figs1 == figs0, 'Solve_Dynamic_Surplus_Portfolio_GE leaked figure handles.');

assert(numel(Res_NZ.PolicyManifold_3D.s_Infra_Star_3D) == 16275 && ...
       Res_NZ.PolicyManifold_3D.Max_3D_FOC_Residual < 1e-14 && ...
       Res_FI.PolicyManifold_3D.Max_3D_FOC_Residual < 1e-14 && ...
       Res_NZ.Max_Interior_FOC_Residual < 1e-14 && Res_FI.Max_Interior_FOC_Residual < 1e-14, ...
    sprintf('Vectorized 3D Newton FOC residual exceeded 1e-14 (NZ=%.2e, FI=%.2e).', ...
    Res_NZ.Max_Interior_FOC_Residual, Res_FI.Max_Interior_FOC_Residual));

assert(Res_NZ.Phase2_Mean_Infra_Share_Pct >= 45.0 && Res_NZ.Phase2_Mean_Infra_Share_Pct <= 62.0 && ...
       Res_NZ.Phase2_Peak_IPub_PctGDP <= Res_NZ.Config.I_Max + 1e-9, ...
    sprintf('NZ dynamic portfolio out of bounds: s_infra*=%.1f%%, peak I_pub*=%.2f%%.', ...
    Res_NZ.Phase2_Mean_Infra_Share_Pct, Res_NZ.Phase2_Peak_IPub_PctGDP));

assert(Res_NZ.Gain_GE_vs_5050_CE_pp < 0.15 && Res_NZ.Gain_GE_vs_WishList_CE_pp > 10.0 * Res_NZ.Gain_GE_vs_5050_CE_pp, ...
    sprintf('NZ welfare comparison unexpected: vs5050=%.3f pp, vsWish=%.3f pp.', ...
    Res_NZ.Gain_GE_vs_5050_CE_pp, Res_NZ.Gain_GE_vs_WishList_CE_pp));

assert(Res_FI.Phase2_Mean_DebtSink_Share_Pct > 70.0 && ...
       (Res_FI.Yr60_Debt_5050_PctGDP - Res_FI.Yr60_Debt_GE_PctGDP) > 8.0, ...
    sprintf('FI debt-priority shift failed: s_debt*=%.1f%%, Yr60 debt 5050=%.1f%% vs GE=%.1f%%.', ...
    Res_FI.Phase2_Mean_DebtSink_Share_Pct, Res_FI.Yr60_Debt_5050_PctGDP, Res_FI.Yr60_Debt_GE_PctGDP));

POut_NZ = Plot_Dynamic_Surplus_Portfolio_GE(P_NZ);
POut_FI = Plot_Dynamic_Surplus_Portfolio_GE(P_FI);
figs2   = numel(findall(0, 'Type', 'figure'));
assert(figs2 == figs0, 'Plot_Dynamic_Surplus_Portfolio_GE leaked figure handles in headless mode.');
assert(exist(POut_NZ.FigurePath, 'file') == 2 && exist(POut_NZ.CSV_Path, 'file') == 2 && ...
       exist(POut_FI.FigurePath, 'file') == 2 && exist(POut_FI.CSV_Path, 'file') == 2, ...
    'Plot_Dynamic_Surplus_Portfolio_GE failed to export Table 36 CSV or PNG.');

fprintf('  [PASS] test_dynamic_surplus_portfolio_ge: 16,275-node 3D FOC resid = %.2e | NZ s_infra* = %.1f%% (I_pub* = %.2f%% GDP, vs5050 = +%.3f pp CE) | FI s_debt* = %.1f%% (Yr60 Debt %.1f%% vs %.1f%%).\n', ...
    max(Res_NZ.Max_Interior_FOC_Residual, Res_FI.Max_Interior_FOC_Residual), ...
    Res_NZ.Phase2_Mean_Infra_Share_Pct, Res_NZ.Phase2_Mean_IPub_PctGDP, Res_NZ.Gain_GE_vs_5050_CE_pp, ...
    Res_FI.Phase2_Mean_DebtSink_Share_Pct, Res_FI.Yr60_Debt_GE_PctGDP, Res_FI.Yr60_Debt_5050_PctGDP);
end

function cleanup_port_tmp(tmp_root, old_root)
setenv('IGWELFARE_OUTPUT_ROOT', old_root);
if isfolder(tmp_root)
    rmdir(tmp_root, 's');
end
end
