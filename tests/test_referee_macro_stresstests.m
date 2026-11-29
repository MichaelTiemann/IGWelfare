function test_referee_macro_stresstests()
%% PROMPT 8 GATE: PURE SOE WORLD RATE (dr=0), REUSABLE TAYLOR-RULE OCR, & QUEBEC 50% ECE ATTENUATION
% Verifies:
%   1. Pure_SOE_ZeroSpread (r_delta = 0 in SS1 & SS2) delivers > +18% National SS2 CE on NZ_Dunedin1972
%      and net SS2 fiscal solvency (tau_l_SS2 < tau_l_base_ss0) across NZ and Finland.
%   2. Eval_SOE_TaylorRule_Impulse strict monotonicity wrt uncompensated Spend_NT_Infra_PctGDP,
%      and neutral |Delta_OCR| < 25 bps (< 0.20x Unfunded_BigBang_Day1) under Synchronized_13Wave_Compact.
%   3. Scale-up attenuation breakeven psi_breakeven_2pct < 0.35 across both NZ_Dunedin1972 and FI_FBC1987,
%      plus positive survival margins in Combined Hostile Worst-Case (r_delta=0 + psi=0.50 + 8% rate).
%   4. Clean headless 4-panel PNG + Table 29 CSV export inside isolated tempdir (zero output/ dirt).

tmp_root = tempname;
mkdir(tmp_root);
old_root = getenv('IGWELFARE_OUTPUT_ROOT');
setenv('IGWELFARE_OUTPUT_ROOT', tmp_root);
c_tmp = onCleanup(@() cleanup_stress_tmp(tmp_root, old_root));

setup_igw_paths(true);

P_NZ = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
P_FI = Configure_Model_Params(struct('Profile_Name', 'FI_FBC1987',     'dt', 3));

%% 1. REUSABLE CENTRAL-BANK TAYLOR-RULE OPERATOR MONOTONICITY & REUSABILITY CONTRACT
yrs = (0:0.5:20)';
Spec_Low = struct( ...
    'Label',                        'Low_Infra_Test', ...
    'Spend_NT_HumanCap_PctGDP',     0.8 * ones(size(yrs)), ...
    'Spend_NT_Infra_PctGDP',        1.5 * ones(size(yrs)), ...
    'Tax_Demand_Withdrawal_PctGDP', 1.2 * ones(size(yrs)), ...
    'Capacity_Release_PctGDP',      0.6 * ones(size(yrs)));
Spec_High = Spec_Low;
Spec_High.Spend_NT_Infra_PctGDP = 4.5 * ones(size(yrs));

Imp_Low  = Eval_SOE_TaylorRule_Impulse(yrs, Spec_Low,  P_NZ);
Imp_High = Eval_SOE_TaylorRule_Impulse(yrs, Spec_High, P_NZ);
assert(max(Imp_High.Delta_OCR_bps_t) > max(Imp_Low.Delta_OCR_bps_t) + 50.0, ...
    'Eval_SOE_TaylorRule_Impulse failed strict monotonicity wrt uncompensated Spend_NT_Infra_PctGDP.');
assert(max(Imp_High.Export_CrowdOut_PctGDP_t) > max(Imp_Low.Export_CrowdOut_PctGDP_t), ...
    'Higher OCR/RER appreciation failed to raise tradable export crowding-out.');

Imp_FI = Eval_SOE_TaylorRule_Impulse(yrs, Spec_Low, P_FI);
assert(strcmp(Imp_FI.Currency_ISO, 'EUR') && isempty(strfind(Imp_FI.CentralBank_Label, 'RBNZ')), ...
    'Eval_SOE_TaylorRule_Impulse leaked RBNZ/NZD onto FI_FBC1987.');

%% 2. PURE LEDGER INVARIANTS ACROSS NZ_DUNEDIN1972 AND FI_FBC1987 (ZERO FIGURE LEAKS)
figs0 = numel(findall(0, 'Type', 'figure'));
S_NZ  = Compute_Referee_Macro_StressTests(P_NZ, struct('Write_CSV', true, 'Extra_Impulse_Specs', {{Spec_Low}}));
S_FI  = Compute_Referee_Macro_StressTests(P_FI, struct('Write_CSV', true));
figs1 = numel(findall(0, 'Type', 'figure'));
assert(figs1 == figs0, 'Compute_Referee_Macro_StressTests leaked figure handles.');
assert(isfield(S_NZ.Taylor_Suite, 'Extra') && numel(S_NZ.Taylor_Suite.Extra) == 1, ...
    'Extra_Impulse_Specs extension hook failed for downstream Prompt 7 coupling.');

% Block 1: Pure SOE Zero-Spread checks
R0_NZ = S_NZ.SOE_Rate_Grid.Pure_SOE_ZeroSpread;
R0_FI = S_FI.SOE_Rate_Grid.Pure_SOE_ZeroSpread;
assert(R0_NZ.CE_SS2_Nat_Pct > 18.0 && R0_NZ.Req_Tax_SS2_Pct < S_NZ.tau_l_base_pct, ...
    sprintf('NZ Pure_SOE_ZeroSpread failed (>18%% CE & tax cut required; got CE=%.2f%%, tax=%.2f%%).', R0_NZ.CE_SS2_Nat_Pct, R0_NZ.Req_Tax_SS2_Pct));
assert(R0_FI.CE_SS2_Nat_Pct > 15.0 && R0_FI.Req_Tax_SS2_Pct < S_FI.tau_l_base_pct, ...
    'FI_FBC1987 Pure_SOE_ZeroSpread failed positive CE & SS2 tax-cut solvency.');

% Block 2: Synchronized 13-Wave Taylor-Rule OCR neutrality (< 25 bps and < 0.20x Unfunded Big-Bang)
ocr_sync_max = max(abs(S_NZ.Taylor_Suite.Synchronized_13Wave_Compact.Delta_OCR_bps_t));
ocr_bb_max   = max(S_NZ.Taylor_Suite.Unfunded_BigBang_Day1.Delta_OCR_bps_t);
ocr_9p6_max  = max(S_NZ.Taylor_Suite.Unprioritized_9p6Pct_Infra_Surge.Delta_OCR_bps_t);
assert(ocr_sync_max < 25.0 && ocr_sync_max < 0.20 * ocr_bb_max, ...
    sprintf('Synchronized_13Wave_Compact breached neutral OCR corridor (got %.1f bps vs %.1f bps Big-Bang).', ocr_sync_max, ocr_bb_max));
assert(ocr_9p6_max > ocr_bb_max, 'Expected 9.6 pct GDP unconstrained civil surge to exceed standard Big-Bang OCR peak.');

% Block 3: Quebec 50% ECE scale-up attenuation & psi_breakeven_2pct < 0.35 on both NZ & FI
assert(S_NZ.psi_breakeven_2pct < 0.35 && S_FI.psi_breakeven_2pct < 0.35, ...
    sprintf('Expected psi_breakeven_2pct < 0.35 on NZ (%.3f) and FI (%.3f).', S_NZ.psi_breakeven_2pct, S_FI.psi_breakeven_2pct));

% Block 4: Combined Hostile Referee Worst-Case remains net welfare-enhancing & fiscally solvent
assert(S_NZ.Hostile_WorstCase.CE_SS2_Nat_Pct > 10.0 && S_NZ.Hostile_WorstCase.Yr5_Fiscal_BCR_8pct > 1.0, ...
    'NZ Combined Hostile Worst-Case failed to maintain > +10% SS2 CE and > 1.0x Yr-5 8% BCR.');

%% 3. HEADLESS 4-PANEL PLOTTER & SMART LEGEND CONTAINMENT
Plot_NZ = Plot_Referee_Macro_StressTests(P_NZ);
figs2   = numel(findall(0, 'Type', 'figure'));
assert(figs2 == figs0, 'Plot_Referee_Macro_StressTests leaked figure handles in headless mode.');
assert(exist(Plot_NZ.FigurePath, 'file') == 2 && exist(Plot_NZ.CSV_Path, 'file') == 2, ...
    'Plot_Referee_Macro_StressTests failed to export PNG or Table 29 CSV.');

fprintf('  [PASS] test_referee_macro_stresstests: SOE r0 CE = +%.1f%%, Sync |dOCR| <= %.1f bps, psi*_2pct = %.2f (NZ) / %.2f (FI).\n', ...
    R0_NZ.CE_SS2_Nat_Pct, ocr_sync_max, S_NZ.psi_breakeven_2pct, S_FI.psi_breakeven_2pct);
end

function cleanup_stress_tmp(tmp_root, old_root)
setenv('IGWELFARE_OUTPUT_ROOT', old_root);
if isfolder(tmp_root)
    rmdir(tmp_root, 's');
end
end
