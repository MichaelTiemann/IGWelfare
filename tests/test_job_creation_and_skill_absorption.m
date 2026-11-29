function test_job_creation_and_skill_absorption()
%% PROMPT 7 (WAVE G) GATE: INFRASTRUCTURE SPRINGBOARD, z_l->z_h FIRM ENTRY & SKILL ABSORPTION
% Verifies across both NZ_Dunedin1972 and FI_FBC1987:
%   1. Heckman-Lochner-Taber Brain-Drain Law:
%      Emig_Share(Supply_Only_HC) > Emig_Share(Synchronized_FDR_Springboard) and w_Thriving dilution without z_h.
%   2. Te Waihanga Paradox:
%      Unit_Delivery_Yield(Unreformed_Concrete_Boom) < Unit_Delivery_Yield(Synchronized_FDR_Springboard),
%      strictly higher import/inflation leakage, and severe central-bank OCR hike via Eval_SOE_TaylorRule_Impulse.
%   3. Non-Infinite Concave Capacity Frontier:
%      d2(Net_CE) / d(I_pub_PctGDP)^2 < 0 past K_pub*, proving diminishing returns above the Golden Corridor.
%   4. Dynamic 60-Yr FDR Hand-Off:
%      Share_Private_Tradable_zh(Yr 45) > Share_Private_Tradable_zh(Yr 10) while
%      Backlog_Maint_Deficit(Yr 30) < 0.25 * Backlog_Maint_Deficit(Yr 0).
%   5. Stage C Cross-Gauge Verification (Prompt 8 + Prompt 9):
%      Synchronized_FDR_Springboard stays inside neutral OCR corridor (< 25 bps), books zero unbacked
%      pre-cap tax overstatement, and achieves > 75% voting-age electorate approval.

tmp_root = tempname;
mkdir(tmp_root);
old_root = getenv('IGWELFARE_OUTPUT_ROOT');
setenv('IGWELFARE_OUTPUT_ROOT', tmp_root);
c_tmp = onCleanup(@() cleanup_job_tmp(tmp_root, old_root));

setup_igw_paths(true);

P_NZ = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
P_FI = Configure_Model_Params(struct('Profile_Name', 'FI_FBC1987',     'dt', 3));

figs0 = numel(findall(0, 'Type', 'figure'));
J_NZ  = Compute_JobCreation_And_SkillAbsorption_Ledger(P_NZ, struct('Write_CSV', true));
J_FI  = Compute_JobCreation_And_SkillAbsorption_Ledger(P_FI, struct('Write_CSV', true));
figs1 = numel(findall(0, 'Type', 'figure'));
assert(figs1 == figs0, 'Compute_JobCreation_And_SkillAbsorption_Ledger leaked figure handles.');

for J_cell = {J_NZ, J_FI}
    J = J_cell{1};
    R_sup = J.Regime_Results.Supply_Only_HC;
    R_con = J.Regime_Results.Unreformed_Concrete_Boom;
    R_fdr = J.Regime_Results.Synchronized_FDR_Springboard;

    % 1. Heckman-Lochner-Taber Brain-Drain Law
    assert(R_sup.Emig_Share_Youth_Pct > R_fdr.Emig_Share_Youth_Pct + 2.0, ...
        sprintf('[%s] HLT brain-drain check failed: Supply_Only emig (%.2f%%) not > Springboard (%.2f%%).', ...
        J.Profile_ID, R_sup.Emig_Share_Youth_Pct, R_fdr.Emig_Share_Youth_Pct));
    assert(R_fdr.w_Thriving_Nat > R_sup.w_Thriving_Nat && R_fdr.w_Core_Nat > R_sup.w_Core_Nat, ...
        sprintf('[%s] Synchronized_FDR_Springboard must raise both Core Trades and Thriving wages above Supply_Only_HC.', J.Profile_ID));

    % 2. Te Waihanga Paradox (Unit_Delivery_Yield & Import/Cost-Blowout Leakage)
    assert(R_con.Unit_Delivery_Yield < R_fdr.Unit_Delivery_Yield - 0.15, ...
        sprintf('[%s] Te Waihanga unit delivery yield check failed.', J.Profile_ID));
    assert(R_con.Import_Inflation_Leak_Pct > R_fdr.Import_Inflation_Leak_Pct + 15.0, ...
        sprintf('[%s] Expected strictly higher import/inflation leakage in Unreformed_Concrete_Boom.', J.Profile_ID));

    % 3. Non-Infinite Concave Capacity Frontier past K_pub*
    TF    = J.Table28B_Frontier;
    d2_ce = diff(TF.PDSA_Springboard_CE_Pct, 2);
    m_hi  = TF.I_Pub_PctGDP(2:end-1) >= J.Golden_Window_PctGDP(2);
    assert(all(d2_ce(m_hi) < 0), ...
        sprintf('[%s] Capacity frontier failed strict concavity d2(CE)/d(I_pub)^2 < 0 above sustainable envelope.', J.Profile_ID));
    assert(J.Optimal_PDSA_Ipub_PctGDP >= J.Golden_Window_PctGDP(1) - 0.5 && ...
           J.Optimal_PDSA_Ipub_PctGDP <= J.Golden_Window_PctGDP(2) + 0.5, ...
        sprintf('[%s] Optimal PDSA I_pub/GDP (%.2f%%) fell outside Golden Corridor.', J.Profile_ID, J.Optimal_PDSA_Ipub_PctGDP));

    % 4. Dynamic 60-Yr Engine 1 -> Engine 2 Hand-Off & Backlog Clearance
    T28    = J.Table28_HandOff;
    idx_0  = find(T28.Year == 0,  1);
    idx_10 = find(T28.Year == 10, 1);
    idx_30 = find(T28.Year == 30, 1);
    idx_45 = find(T28.Year == 45, 1);
    assert(T28.Share_Private_Tradable_zh_Pct(idx_45) > T28.Share_Private_Tradable_zh_Pct(idx_10) + 20.0, ...
        sprintf('[%s] Dynamic hand-off failed: private tradable z_h share did not expand from Yr 10 to Yr 45.', J.Profile_ID));
    assert(T28.Deferred_Maint_Deficit_Pct(idx_30) < 0.25 * T28.Deferred_Maint_Deficit_Pct(idx_0), ...
        sprintf('[%s] Backlog deficit at Yr 30 (%.2f%%) exceeded 25%% of Yr 0 backlog (%.2f%%).', ...
        J.Profile_ID, T28.Deferred_Maint_Deficit_Pct(idx_30), T28.Deferred_Maint_Deficit_Pct(idx_0)));

    % 5. Stage C Cross-Gauge Verification (Prompt 8 Taylor OCR + Prompt 9 Post-Cap Tax & Cohort Approval)
    CG = J.CrossGauge_Summary;
    assert(CG.Springboard_Peak_Abs_OCR_bps < 25.0 && CG.ConcreteBoom_Peak_OCR_bps > 150.0, ...
        sprintf('[%s] Cross-gauge Taylor OCR check failed (Springboard |dOCR|=%.1f bps, Concrete=%.1f bps).', ...
        J.Profile_ID, CG.Springboard_Peak_Abs_OCR_bps, CG.ConcreteBoom_Peak_OCR_bps));
    assert(CG.Unbacked_PreCap_Overstatement_B == 0 && CG.Electorate_Approval_Pct > 75.0, ...
        sprintf('[%s] Cross-gauge Prompt 9 post-cap tax / electorate approval check failed.', J.Profile_ID));
end

%% HEADLESS 4-PANEL PLOTTER VERIFICATION (NZ & FI)
POut_NZ = Plot_JobCreation_And_SkillAbsorption(P_NZ);
POut_FI = Plot_JobCreation_And_SkillAbsorption(P_FI);
figs2   = numel(findall(0, 'Type', 'figure'));
assert(figs2 == figs0, 'Plot_JobCreation_And_SkillAbsorption leaked figure handles in headless mode.');
assert(exist(POut_NZ.FigurePath, 'file') == 2 && exist(POut_NZ.CSV27_Path, 'file') == 2 && ...
       exist(POut_NZ.CSV28_Path, 'file') == 2 && exist(POut_NZ.CSV28B_Path, 'file') == 2 && ...
       exist(POut_FI.FigurePath, 'file') == 2, ...
    'Plot_JobCreation_And_SkillAbsorption failed to export PNG or Tables 27/28/28B CSVs.');

fprintf('  [PASS] test_job_creation_and_skill_absorption: Net Jobs = +%.1f kFTE (NZ) / +%.1f kFTE (FI), Opt I_pub = %.2f%% GDP, |dOCR| <= %.1f bps.\n', ...
    J_NZ.Regime_Results.Synchronized_FDR_Springboard.Net_New_Jobs_vs_SS0_kFTE, ...
    J_FI.Regime_Results.Synchronized_FDR_Springboard.Net_New_Jobs_vs_SS0_kFTE, ...
    J_NZ.Optimal_PDSA_Ipub_PctGDP, J_NZ.CrossGauge_Summary.Springboard_Peak_Abs_OCR_bps);
end

function cleanup_job_tmp(tmp_root, old_root)
setenv('IGWELFARE_OUTPUT_ROOT', old_root);
if isfolder(tmp_root)
    rmdir(tmp_root, 's');
end
end
