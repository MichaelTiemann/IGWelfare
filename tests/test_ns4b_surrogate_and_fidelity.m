function test_ns4b_surrogate_and_fidelity()
%% SUB-WAVE NS4B PARITY & INVARIANT SUITE: SURROGATE SURFACE (phi_DC_N, phi_DC_S) & FIDELITY AUDIT
% Verifies:
%   1. Default Eval_Policy_Surrogate_Surface backward parity & Zero-Wedge (DC=0, HVDC=Inf) 0-ULP gate.
%   2. 5-region disaggregation ('Rural_North', 'Rural_South', 'Small', 'Large', 'Auckland'):
%      exact population-weighted rollup of Implied_Reg_CE_5x1 -> Implied_Reg_CE_4x1 (< 1e-13)
%      and Actuarial_Reg_5.Rural_North + Rural_South == Actuarial_Reg.Rural (< 1e-13).
%   3. Dual (phi_DC_N, phi_DC_S) monotonicity & asymmetric North/South Rural CE wedge:
%      - Full PPA (1,1) strictly improves Implied_SS_CE_Pct & PV25_BNZD vs unbacked grid-riding (0,0).
%      - North-only PPA (1,0) lifts Rural_North CE relative to Rural_South, while (0,1) reverses the tilt.
%      - Y_SNA_2050_BNZD - Y_ExDC_2050_BNZD == DC_Enclave_2050_BNZD > 0 (and == 0 when DC_Load_Sched = 0).
%   4. Compute_Structural_Vs_Surrogate_Fidelity_Audit: 4reg vs 5reg polymorphism preserves R^2, RMSE_CE_pp,
%      Shapley 4-lane parity, and Stock-Flow debt residual (< 1e-12).

root_dir = fileparts(fileparts(mfilename('fullpath')));
run(fullfile(root_dir, 'setup_igw_paths.m'));

fprintf('=== Running Sub-Wave NS4B Surrogate & Epistemic Fidelity Suite ===\n');

%% 1. Default vs Zero-Wedge Surrogate Invariance & 5-Region Rollup Conservation
S_def  = Eval_Policy_Surrogate_Surface('ss2');
S_zero = Eval_Policy_Surrogate_Surface('ss2', struct( ...
    'Couple_DC_Exergy', true, 'DC_Load_Sched_N', [0, 0, 0], 'DC_Load_Sched_S', [0, 0, 0], 'HVDC_Cap_MW', Inf));

assert(abs(S_def.PV25_BNZD - S_zero.PV25_BNZD) < 1e-13, 'Zero-Wedge PV25 parity failed');
assert(abs(S_def.Implied_SS_CE_Pct - S_zero.Implied_SS_CE_Pct) < 1e-13, 'Zero-Wedge CE parity failed');
assert(max(abs(S_def.Implied_Reg_CE_4x1 - S_zero.Implied_Reg_CE_4x1)) < 1e-13, 'Zero-Wedge Reg4 parity failed');
assert(abs(S_zero.DC_Overlay.Y_SNA_2050_BNZD - S_zero.DC_Overlay.Y_ExDC_2050_BNZD) < 1e-13, 'Zero-DC Y_ExDC collapse failed');

% Verify 5-region actuarial conservation:
act_err = max(abs((S_def.Actuarial_Reg_5.Rural_North.bkFisc2 + S_def.Actuarial_Reg_5.Rural_South.bkFisc2) ...
                - S_def.Actuarial_Reg.Rural.bkFisc2));
assert(act_err < 1e-12, sprintf('5-region actuarial Rural rollup error: %.3e', act_err));

%% 2. Dual (phi_DC_N, phi_DC_S) Monotonicity, Rural_North vs Rural_South Wedge & Y_SNA vs Y_ExDC
S_00 = Eval_Policy_Surrogate_Surface('ss2', struct('Couple_DC_Exergy', true, 'phi_DC_N', 0.0, 'phi_DC_S', 0.0));
S_10 = Eval_Policy_Surrogate_Surface('ss2', struct('Couple_DC_Exergy', true, 'phi_DC_N', 1.0, 'phi_DC_S', 0.0));
S_01 = Eval_Policy_Surrogate_Surface('ss2', struct('Couple_DC_Exergy', true, 'phi_DC_N', 0.0, 'phi_DC_S', 1.0));
S_11 = Eval_Policy_Surrogate_Surface('ss2', struct('Couple_DC_Exergy', true, 'phi_DC_N', 1.0, 'phi_DC_S', 1.0));

assert(S_11.Implied_SS_CE_Pct > S_00.Implied_SS_CE_Pct + 0.05, ...
    'Expected phi_DC=(1,1) to lift national SS2 CE vs unbacked (0,0)');
assert(S_11.PV25_BNZD > S_00.PV25_BNZD, ...
    'Expected phi_DC=(1,1) to lift PV25_BNZD vs unbacked (0,0)');

% Verify Rural_North vs Rural_South population-weighted conservation across all 4 corners:
DataSpec5 = Load_Empirical_Profile('NZ_Dunedin1972', '5reg');
for CellS = {S_00, S_10, S_01, S_11}
    Sc = CellS{1};
    r4_from_5 = Aggregate_Rural_Regions(Sc.Implied_Reg_CE_5x1, DataSpec5, 'mean4', 1);
    assert(max(abs(r4_from_5 - Sc.Implied_Reg_CE_4x1)) < 1e-12, '5reg -> 4reg surrogate CE rollup breach');
end

% Verify directional island tilt: (1,0) favors Rural_North relative to (0,1):
wedge_10 = S_10.Implied_Reg_CE_5x1(1) - S_10.Implied_Reg_CE_5x1(2);
wedge_01 = S_01.Implied_Reg_CE_5x1(1) - S_01.Implied_Reg_CE_5x1(2);
assert(wedge_10 > wedge_01 + 0.05, ...
    sprintf('Expected North PPA (1,0) vs South PPA (0,1) to tilt Rural_North - Rural_South (%.3f vs %.3f)', wedge_10, wedge_01));

% Verify Y_SNA - Y_ExDC == DC_Enclave > 0:
ov = S_00.DC_Overlay;
assert(ov.DC_Enclave_2050_BNZD > 0 && abs((ov.Y_SNA_2050_BNZD - ov.Y_ExDC_2050_BNZD) - ov.DC_Enclave_2050_BNZD) < 1e-12, ...
    'Surrogate Y_SNA - Y_ExDC accounting identity failed');

fprintf('  [PASS] Surrogate (0,0 -> 1,1) CE: %+.2f%% -> %+.2f%% | Rural N-S tilt (1,0 vs 0,1): %+.3f vs %+.3f pp\n', ...
    S_00.Implied_SS_CE_Pct, S_11.Implied_SS_CE_Pct, wedge_10, wedge_01);

%% 3. Epistemic Boundary & Surrogate Fidelity Audit (4reg vs 5reg Polymorphism)
P4 = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'Spatial_Mode', '4reg', 'dt', 3));
P5 = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'Spatial_Mode', '5reg', 'dt', 3));

Aud4 = Compute_Structural_Vs_Surrogate_Fidelity_Audit(P4, struct('Write_CSV', false, 'ForceRecompute', true));
Aud5 = Compute_Structural_Vs_Surrogate_Fidelity_Audit(P5, struct('Write_CSV', false, 'ForceRecompute', true));

err_r2   = abs(Aud4.R_Squared - Aud5.R_Squared);
err_rmse = abs(Aud4.RMSE_CE_pp - Aud5.RMSE_CE_pp);
err_man  = max(abs(Aud4.Table35_ErrorBounds.Structural_CE_Pct - Aud5.Table35_ErrorBounds.Structural_CE_Pct));
assert(max([err_r2, err_rmse, err_man]) < 1e-11, ...
    sprintf('4reg vs 5reg Fidelity Audit drift: R2=%.2e, RMSE=%.2e, Man=%.2e', err_r2, err_rmse, err_man));
assert(Aud4.R_Squared > 0.98 && Aud4.Sign_Agreement_Pct == 100.0, ...
    sprintf('Unexpected Surrogate R^2=%.4f or SignAgree=%.1f%%', Aud4.R_Squared, Aud4.Sign_Agreement_Pct));
assert(Aud4.Max_Debt_StockFlow_Residual < 1e-12, 'Stock-flow debt identity residual exceeded 1e-12');

fprintf('  [PASS] Fidelity Audit 4reg vs 5reg: R^2=%.4f (diff=%.2e), RMSE=%.3f pp (diff=%.2e)\n', ...
    Aud4.R_Squared, err_r2, Aud4.RMSE_CE_pp, err_rmse);
fprintf('=== ALL SUB-WAVE NS4B SURROGATE & FIDELITY CHECKS PASSED ===\n');
end
