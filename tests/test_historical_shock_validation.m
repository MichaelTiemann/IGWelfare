function test_historical_shock_validation()
%% WAVE HV4: AUTOMATED PARITY & ZERO-REGRESSION TESTS FOR HISTORICAL NZ SHOCK VALIDATION
% File: tests/test_historical_shock_validation.m
% Verifies YAML schema & MD5 digest, within-event and sequential slack conservation,
% exact 2026 closure onto S_SS0_Init_5, Zero-Tier-3 <= Full Tier-3 bounds, positive
% SS2 replay savings on all 6 events, bidirectional residual diagnostics, 4reg/5reg
% parity, 0-ULP invariance of Tables 38-40, and headless A3 PNG export.

Ensure_Workbench_Initialized;

fprintf('[TEST] Wave HV1-HV4 Historical NZ Shock Validation Suite...\n');

%% 1. Baseline Snapshot of Tables 38-40 Before Historical Validation Run (0-ULP Gate)
Base_Before = Compute_Shock_Cascade_And_Ratchet_Ledger('NZ_Dunedin1972', ...
    struct('Mode', 'ALL', 'Write_CSV', false));

%% 2. Wave HV1 Loader, Conservation Laws, & 2026 S_SS0 Closure
DataSpec = Load_Empirical_Profile('NZ_Dunedin1972', '4reg');
Spec     = Load_Resilience_And_Shock_Spec(DataSpec);
Hist     = Load_Historical_Shock_Events(DataSpec);

assert(Hist.N_Events == 6, 'Expected 6 canonical NZ events.');
assert(numel(Hist.Digest) == 32, 'Expected 32-char RFC-1321 MD5 digest.');
assert(all(diff(Hist.Years) > 0), 'Events must be strictly chronological.');
assert(max(abs(sum(Hist.Shock_Mix_Weights_6x7, 2) - 1.0)) < 1e-12, 'H1..H7 weights must sum to 1.');

within_resid = max(max(abs(Hist.S_Post_6x5 - (Hist.S_Pre_6x5 - Hist.S_Drawdown_6x5 + Hist.S_Rebuilt_6x5))));
carry_resid  = max(max(abs(Hist.S_Pre_6x5(2:end, :) - Hist.S_Post_6x5(1:(end - 1), :))));
ss0_resid    = max(abs(Hist.S_Pre_6x5(end, :) - double(Spec.Slack.S_SS0_Init_5(:)')));

assert(within_resid < 1e-14, 'Within-event slack conservation breached.');
assert(carry_resid  < 1e-14, 'Sequential carryover conservation breached.');
assert(ss0_resid    == 0.0,  '2026 Hormuz S_Pre must close at 0-ULP onto S_SS0_Init_5.');

% Sibling NZ profile inheritance check (NZ_GUiNZ2009 -> NZ_Dunedin1972):
Hist_GUiNZ = Load_Historical_Shock_Events('NZ_GUiNZ2009');
assert(strcmp(Hist.Digest, Hist_GUiNZ.Digest), 'Inherited NZ_GUiNZ2009 YAML digest mismatch.');
fprintf('  [PASS] HV1 Schema, MD5 (%s), carryover & 0-ULP 2026 S_SS0 closure.\n', Hist.Digest);

%% 3. Wave HV2 Table 43 Bounds, Bidirectional Residuals, & Counterfactual SS2 Savings
tmp_out = tempname();
mkdir(tmp_out);
Out4 = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972', ...
    struct('Spatial_Mode', '4reg', 'Write_CSV', true, 'OutputDir', tmp_out));
T43  = Out4.Table43;

assert(size(T43, 1) == 6 && size(T43, 2) == 47, 'Table 43 dimensions must be 6x47.');
fid_csv = fopen(Out4.CSV_Path, 'r');
assert(fid_csv > 0, 'Table 43 CSV file was not written.');
fclose(fid_csv);

% Strict Zero-Tier-3 <= Full Tier-3 bounds across all 6 events:
assert(all(T43.Model_ZeroTier3_Fiscal_PctGDP <= T43.Model_FullTier3_Fiscal_PctGDP + 1e-12), ...
    'Zero-Tier-3 fiscal floor exceeded Full Tier-3 on at least one event.');
assert(all(T43.Model_ZeroTier3_GDP_Hit_Pct <= T43.Model_FullTier3_GDP_Hit_Pct + 1e-12), ...
    'Zero-Tier-3 GDP floor exceeded Full Tier-3 on at least one event.');
assert(all(T43.Lambda_AMBER_At_SPre < T43.Lambda_RED_At_SPre), ...
    'AMBER threshold must lie strictly below RED frontier.');

% Strictly positive SS2 replay savings & frontier expansion across all 6 events:
assert(all(T43.CF_SS2_Fiscal_Saved_PctGDP > 0.0), 'SS2 fiscal savings must be > 0 on all 6 events.');
assert(all(T43.CF_SS2_OCL_Saved_PctGDP > 0.0),    'SS2 25-yr OCL savings must be > 0 on all 6 events.');
assert(all(T43.CF_SS2_Rural_Hit_Saved_Pct > 0.0), 'SS2 Rural GDP savings must be > 0 on all 6 events.');
assert(all(T43.Lambda_RED_CF_SS2 > T43.Lambda_RED_At_SPre), 'SS2 must expand RED survival frontier.');
assert(all(T43.CF_SS2_NetDebt_End_PctGDP < T43.Empirical_NetDebt_End_PctGDP), ...
    'Counterfactual SS2 end net debt must lie strictly below empirical drift on all 6 events.');

% Explicit bidirectional backtest & chokepoint incidence checks:
assert(Out4.Backtest.Fiscal_MAE_ExCOVID_PctGDP < 0.50, ...
    'Ex-COVID fiscal MAE across 5 structural events exceeded 0.50% GDP tolerance.');
assert(T43.Fiscal_Residual_ModelMinusEmp_PctGDP(4) < -3.0, ...
    'COVID-19 residual should diagnose negative model-minus-CRRF stimulus overshoot.');
assert(T43.Model_Rural_GDP_Hit_SS0_Pct(6) > T43.Model_Auckland_GDP_Hit_SS0_Pct(6), ...
    'Hormuz closure must hit Rural harder than Auckland.');
assert(strcmp(T43.Telemetry_Band_At_SPre{6}, 'AMBER') && strcmp(T43.Telemetry_Band_CF_SS2{6}, 'GREEN'), ...
    'Hormuz closure telemetry should upgrade from AMBER (SS0) to GREEN (SS2).');
assert(Out4.Counterfactual_SS2.Hormuz_Fiscal_Compression_Pct > 70.0, ...
    'SS2 Hormuz fiscal compression should exceed 70%.');
assert(Out4.Counterfactual_PureReplenishment.Cum_Fiscal_Saved_PctGDP > 0.0, ...
    'Pure 100% inter-shock replenishment from 2008 baseline must yield positive fiscal savings.');
fprintf('  [PASS] HV2 Table 43 bounds, residuals (ex-COVID MAE = %.3f%% GDP) & SS2 replay.\n', ...
    Out4.Backtest.Fiscal_MAE_ExCOVID_PctGDP);

%% 4. 4-Region vs 5-Region Spatial Rollup Invariance & Enable_Resilience = false Gate
Out5 = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972', ...
    struct('Spatial_Mode', '5reg', 'Write_CSV', false));
assert(max(abs(Out4.Table43.Model_FullTier3_Fiscal_PctGDP - Out5.Table43.Model_FullTier3_Fiscal_PctGDP)) < 1e-12, ...
    '4reg vs 5reg national fiscal prediction mismatch.');
assert(max(abs(Out4.Table43.Model_Induced_25Yr_OCL_SS0_PctGDP - Out5.Table43.Model_Induced_25Yr_OCL_SS0_PctGDP)) < 1e-12, ...
    '4reg vs 5reg 25-yr OCL invariance mismatch.');

Out_Off = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972', ...
    struct('Enable_Resilience', false, 'Write_CSV', false));
assert(max(abs(Out_Off.Table43.Direct_Slack_Gate_At_SPre - 1.0)) == 0.0, ...
    'Enable_Resilience = false must collapse Direct_Slack_Gate_At_SPre to 1.0 at 0-ULP.');

Base_After = Compute_Shock_Cascade_And_Ratchet_Ledger('NZ_Dunedin1972', ...
    struct('Mode', 'ALL', 'Write_CSV', false));
assert(isequal(Base_Before.Table38.Cascaded_Fiscal_PctGDP, Base_After.Table38.Cascaded_Fiscal_PctGDP), ...
    '0-ULP regression detected on Table 38.');
assert(isequal(Base_Before.Table39.Lambda_RED_SS2, Base_After.Table39.Lambda_RED_SS2), ...
    '0-ULP regression detected on Table 39.');
assert(isequal(Base_Before.Table40.Resilience_OptionValue_Flow_CE_pp, Base_After.Table40.Resilience_OptionValue_Flow_CE_pp), ...
    '0-ULP regression detected on Table 40.');
fprintf('  [PASS] 4reg/5reg parity, Enable_Resilience=false 0-ULP gate & Tables 38-40 invariance.\n');

%% 5. Wave HV2b Causal Dunedin1972 -> GUiNZ2009 Cohort Bridge & Accounting Mirages
GB = Out4.GUiNZ_Cohort_Bridge;
AM = Out4.Accounting_Mirages;

% Strict non-anticipative causality checks (zero hindsight):
assert(isequal(GB.Causal_Mask_Gate1_6,  [1; 1; 0; 0; 0; 0]), 'Gate 1 (2014) must include only 2008 & 2011 shocks.');
assert(isequal(GB.Causal_Mask_Gate23_6, [1; 1; 1; 1; 1; 0]), 'Gate 2/3 (2024) must exclude 2026 Hormuz shock.');
assert(Out4.Table43B.Retained_Hardship_2014_Gate1_pp(4) == 0.0, 'COVID-19 cannot affect Gate 1 in 2014.');
assert(Out4.Table43B.Retained_Total_With_AHC_2024_pp(6) == 0.0, '2026 Hormuz cannot affect Gate 2/3 in 2024.');

% Mass conservation, positive bounded causal shock share, & spatial metro-squeeze inversion:
assert(GB.Mass_Conservation_Resid_pp < 1e-12, ...
    'Spatial urban land-density projection must conserve national hardship mass at 0-ULP.');
assert(abs(GB.Nat_Struggle_Prediction_Gap_pp) < 1.5 && ...
    GB.Shock_Explained_Share_Pct > 85.0 && GB.Shock_Explained_Share_Pct < 105.0, ...
    'Causal 2008-2023 T_h scarring must match observed Dunedin->GUiNZ struggle shift within 1.5 pp.');
assert(all(diff(GB.Mod_Reg4_Struggle_Delta_2024_1x4) > 0.0), ...
    'Causal shock + AHC squeeze must reproduce monotonic Rural -> Small -> Large -> Auckland inversion.');
assert(GB.Spatial_Corr_Struggle_r > 0.90 && GB.Spatial_Corr_SkillDrift_r > 0.90, ...
    'Spatial correlation with observed Dunedin->GUiNZ regional struggle & skill drift must exceed 0.90.');
assert(GB.Gate4_2029_Launch_Carry_CF_SS2_pp < 0.50 * GB.Gate4_2029_Launch_Carry_SS0_pp, ...
    'Counterfactual SS2 must cut 2029 GUiNZ Age-20 launch scarring by >50%.');

% Broken-window Debt/Y_SNA denominator mirage & Hicksian same-year holding-input operating ratio:
assert(all(AM.Debt_Denominator_Mirage_Wedge_pp_6 > 0.0), 'Rebuild denominator mirage wedge must be positive.');
assert(AM.Peak_3Yr_BEFU_Debt_Mirage_Wedge_pp_6(2) > 1.5, 'ChCh 2011 3-yr BEFU debt mirage wedge should exceed 1.5 pp GDP.');
assert(AM.Annual_Preventive_Holding_PctGDPYr > 0.0 && ...
       AM.SameYear_Annual_Operating_Ratio > 5.0 && ...
       AM.Net_Annual_Operating_Loss_PctGDPYr > 3.0 && ...
       abs(AM.SameYear_Annual_Operating_Ratio * AM.Annual_Preventive_Holding_PctGDPYr - AM.Reopened_Annual_Snapback_PctGDPYr) < 1e-12, ...
    'Hicksian same-year operating ratio must strictly exceed 5:1 and satisfy exact annual flow identity.');
assert(AM.Holding_Input_Repeal_Backfire_Mult > 10.0 && AM.Net_Actuarial_Loss_From_Repeal_PctGDP > 20.0, ...
    'Cutting steady-state SS2 holding inputs must trigger a large net 25-yr actuarial loss.');
fprintf('  [PASS] HV2b Dunedin->GUiNZ bridge (Mod %+.2f vs Obs %+.2f pp; r=%.3f) & Mirage audits (SameYr=%.1f:1 | 25y/3y Memo=%.1fx).\n', ...
    GB.Gate23_2024_Total_With_AHC_pp, GB.Obs_GUiNZ_Minus_Dun_Struggle_pp, ...
    GB.Spatial_Corr_Struggle_r, AM.SameYear_Annual_Operating_Ratio, AM.Holding_Input_Repeal_Backfire_Mult);

%% 6. Wave HV3 Headless A3 Publication Figure Export (Isolated TempDir)
P_Out = Plot_Doc1G_Historical_Shock_Validation('NZ_Dunedin1972', ...
    struct('Ledger43', Out4, 'OutputDir', tmp_out));
d_png = dir(P_Out.FigurePNG);
assert(~isempty(d_png) && d_png.bytes > 50000, ...
    'Exported A3 PNG Fig_Doc1G_Historical_Shock_Validation missing or too small.');
fprintf('  [PASS] HV3 4-panel A3 PNG exported (%s, %.1f KB).\n', P_Out.FigurePNG, d_png.bytes / 1024.0);
d_png_d = dir(P_Out.FigurePanelDPNG);
assert(~isempty(d_png_d) && d_png_d.bytes > 30000, ...
    'Exported standalone Panel D PNG Fig_Doc2R_SS2_DoingMoreWithLess missing or too small.');
delete(Out4.CSV_Path);
delete(Out4.CSV_Path_Table43B);
delete(P_Out.FigurePNG);
delete(P_Out.FigurePanelDPNG);
rmdir(tmp_out);

fprintf('[PASS] All Historical NZ Shock Validation tests passed.\n');
end
