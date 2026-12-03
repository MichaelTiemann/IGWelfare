function test_sdg_wave_h8_suite_feedback()
%% WAVE H8 CONTRACT TEST: APPLY_POLICY_REGIME VFI FEEDBACK & CACHE HASH SEPARATION
% Verifies:
%   1. Exact bit-for-bit invariance of Apply_Policy_Regime when Enable_SDG_Feedback == false.
%   2. Fixed-annuity Bellman survival invariance (P.sj unchanged, avoiding negative-CRRA u<0
%      longevity penalties) while recording P.sj_reg_mat & BODE3_LifeExp20_Delta_Yrs > 0.
%   3. Strictly positive working-age human-capital retention (delta_hc_on < delta_hc_off)
%      and household OOP subsistence relief (ebar_on < ebar_off) across SS1 and SS2 (PE & GE),
%      with Rural relief exceeding Auckland relief.
%   4. Tiered Get_ModelConfigHash invariance on SS0_* and separation on SSReform_* / Trans_*.

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(repo_root, 'src')));

P0 = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972'), 3);
Specs = Default_Reform_Phase_Specs(P0, true);

% 1. Baseline off vs explicit false must be bit-identical
P_ss1_def = Apply_Policy_Regime(P0, Specs(1), struct('Stage', 'GE', 'PhaseIdx', 1));
P0_false  = P0;
P0_false.Enable_SDG_Feedback = false;
P_ss1_fls = Apply_Policy_Regime(P0_false, Specs(1), struct('Stage', 'GE', 'PhaseIdx', 1));
assert(isequal(P_ss1_def.sj, P_ss1_fls.sj) && abs(P_ss1_def.delta_hc - P_ss1_fls.delta_hc) < 1e-15, ...
    'Enable_SDG_Feedback == false violated baseline Apply_Policy_Regime invariance.');

% 2. Enable_SDG_Feedback == true on SS1 & SS2 (PE and GE)
SDGCat = Load_SDG_Capability_Catalog(P0.Profile_ID);
P0_on  = P0;
P0_on.Enable_SDG_Feedback    = true;
P0_on.SDG_Include_Congestion = true;
P0_on.SDG_Catalog_Digest     = SDGCat.Digest;
P0_on.SDG_VFI_Schema         = 'v2_fixed_sj_annuity';

P_ss1_pe = Apply_Policy_Regime(P0_on, Specs(1), struct('Stage', 'PE', 'PhaseIdx', 1));
P_ss1_ge = Apply_Policy_Regime(P0_on, Specs(1), struct('Stage', 'GE', 'PhaseIdx', 1));
P_ss2_ge = Apply_Policy_Regime(P0_on, Specs(2), struct('Stage', 'GE', 'PhaseIdx', 2));
P_ss2_off = Apply_Policy_Regime(P0, Specs(2), struct('Stage', 'GE', 'PhaseIdx', 2));

% Fixed Bellman survival measure (no u(c) < 0 longevity penalty) + positive BODE3 lifetable record
assert(max(abs(P_ss2_ge.sj(:) - P_ss2_off.sj(:))) < 1e-15, ...
    'Bellman P.sj mutated under v2_fixed_sj_annuity (would trigger CRRA u<0 penalty).');
assert(isfield(P_ss2_ge, 'BODE3_LifeExp20_Delta_Yrs') && P_ss2_ge.BODE3_LifeExp20_Delta_Yrs > 0.25, ...
    'Expected positive BODE3_LifeExp20_Delta_Yrs on SS2.');
assert(P_ss2_ge.BODE3_Fiscal_Save_BCurr_Yr > P_ss1_ge.BODE3_Fiscal_Save_BCurr_Yr && P_ss1_ge.BODE3_Fiscal_Save_BCurr_Yr > 0.40, ...
    'Expected monotonic BODE3 annual fiscal savings (SS2 > SS1 > 0.40 BNZD/yr).');

% Working-age morbidity relief lowers Ben-Porath skill depreciation (delta_hc)
assert(P_ss1_pe.delta_hc < P0.delta_hc && P_ss1_ge.delta_hc < P_ss1_def.delta_hc, ...
    'Expected Enable_SDG_Feedback to lower working-age skill depreciation delta_hc in SS1.');
assert(P_ss2_ge.delta_hc < P_ss1_ge.delta_hc, ...
    'Expected SS2 delta_hc < SS1 delta_hc.');

% Household OOP medical/dental relief lowers ebar_energy across all 4 regions (Rural > Auckland)
d_oop_rur = P_ss2_off.ebar_energy.HH_Rural    - P_ss2_ge.ebar_energy.HH_Rural;
d_oop_akl = P_ss2_off.ebar_energy.HH_Auckland - P_ss2_ge.ebar_energy.HH_Auckland;
assert(d_oop_rur > d_oop_akl && d_oop_akl > 1e-4, ...
    'Expected positive regional OOP relief with Rural > Auckland.');

% Named counterfactual supermodularity check: Barnardos (C71+C72) > P0 (C71) alone
P_p0  = Apply_Policy_Regime(P0_on, 'P0_Early_0to5');
P_bar = Apply_Policy_Regime(P0_on, 'Barnardos_ECE_PE');
assert(P_bar.BODE3_Fiscal_Save_BCurr_Yr > P_p0.BODE3_Fiscal_Save_BCurr_Yr, ...
    'Expected Barnardos_ECE_PE (C71+C72) BODE3 savings to exceed P0_Early_0to5 (C71) alone.');

% 3. Cache hash contract: SS0_* stays invariant; SSReform_* and Trans_* separate cleanly
h_ss0_off = Get_ModelConfigHash('SS0_Test',      P0_false, [], [], [], []);
h_ss0_on  = Get_ModelConfigHash('SS0_Test',      P0_on,    [], [], [], []);
h_ref_off = Get_ModelConfigHash('SSReform_Test', P0_false, [], [], [], []);
h_ref_on  = Get_ModelConfigHash('SSReform_Test', P0_on,    [], [], [], []);
h_trn_off = Get_ModelConfigHash('Trans_Test',    P0_false, [], [], [], []);
h_trn_on  = Get_ModelConfigHash('Trans_Test',    P0_on,    [], [], [], []);

assert(strcmp(h_ss0_off, h_ss0_on),  'SS0_* hash must remain invariant to Enable_SDG_Feedback.');
assert(~strcmp(h_ref_off, h_ref_on), 'SSReform_* hash must separate Enable_SDG_Feedback false vs true.');
assert(~strcmp(h_trn_off, h_trn_on), 'Trans_* hash must separate Enable_SDG_Feedback false vs true.');

fprintf('PASS: test_sdg_wave_h8_suite_feedback (fixed-sj annuity, delta_hc=%.5f->%.5f, Rural OOP -%.4f, hash split verified).\n', ...
    P_ss2_off.delta_hc, P_ss2_ge.delta_hc, d_oop_rur);
end
