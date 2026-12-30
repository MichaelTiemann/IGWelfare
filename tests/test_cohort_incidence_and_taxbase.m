function test_cohort_incidence_and_taxbase()
%% PROMPT 9 GATE: TRANSITION-COHORT WELFARE BY AGE, POST-CAP TAX-BASE VERIFIER, & LTFS DUAL-TRACK
% Verifies:
%   1. Strict post-capitalization tax-base ceiling: Booked_TauA_Rev <= tau_a * Net_PostCap_Taxable_Base + 1e-12
%      (zero pre-capitalization double-counting on Omega_reinv across NZ_Dunedin1972 and FI_FBC1987).
%   2. Transition-cohort protection: Phased_10Yr_Ramp_With_Homestead_Exemption strictly dominates
%      Unphased_Day1_WealthShock for leveraged recent buyers (Ages 30-44) and pre-retirees (Ages 50-64),
%      achieving > 75% aggregate voting-age electorate approval (CE_rem >= 0).
%   3. Plug-in hook contract (Opts.Price_And_Base_Override): higher K_pub_amenity_4x1 and w_mult_4x1
%      strictly lift provincial CE_rem and Verified_Net_Fiscal_Balance (ready for Prompt 7).
%   4. Dual-track LTFS / VM S2 separation: Track_0A holds tau_l(t) == tau_l_base_ss0 while debt rises;
%      Track_0B caps debt near Debt0_PctGDP while tau_l(60) > tau_l_base_ss0 + 6.0 pp.
%   5. Headless 4-panel dashboard + Plot_Doc3 dual-track export inside isolated tempdir (zero output/ dirt).

tmp_root = tempname;
mkdir(tmp_root);
old_root = getenv('IGWELFARE_OUTPUT_ROOT');
setenv('IGWELFARE_OUTPUT_ROOT', tmp_root);
c_tmp = onCleanup(@() cleanup_cohort_tmp(tmp_root, old_root));

setup_igw_paths(true);

P_NZ = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
P_FI = Configure_Model_Params(struct('Profile_Name', 'FI_FBC1987',     'dt', 3));

%% 1. PURE LEDGER INVARIANTS ACROSS NZ_DUNEDIN1972 AND FI_FBC1987 (ZERO FIGURE LEAKS)
figs0 = numel(findall(0, 'Type', 'figure'));
C_NZ  = Compute_Cohort_Incidence_And_TaxBase_Ledger(P_NZ, [], struct('Write_CSV', true));
C_FI  = Compute_Cohort_Incidence_And_TaxBase_Ledger(P_FI, [], struct('Write_CSV', true));
figs1 = numel(findall(0, 'Type', 'figure'));
assert(figs1 == figs0, 'Compute_Cohort_Incidence_And_TaxBase_Ledger leaked figure handles.');

% Assertion 1: Strict Post-Capitalization Ceiling (zero pre-capitalization double-counting)
for C_cur = {C_NZ, C_FI}
    TB = C_cur{1}.TaxBase_Audit;
    assert(TB.PostCap_Gross_Base_BCurr < TB.Gross_PreCap_Base_BCurr, ...
        'Post-capitalization gross property base must reflect equilibrium capitalization shrinkage.');
    assert(TB.Booked_TauA_Rev_BCurr <= TB.Statutory_TauA * TB.Net_PostCap_Taxable_BCurr + 1e-12, ...
        'Booked tau_a revenue breached post-capitalization taxable base ceiling.');
    assert(TB.Booked_TauA_Rev_BCurr < TB.Naive_PreCap_Shielded_Rev_B, ...
        'Booked tau_a revenue must be strictly below naive pre-capitalization revenue.');
    assert(TB.Unbacked_PreCap_Overstate_B == 0 && TB.Omega_Reinv_Per_Wave_BCurr > 0, ...
        'Expected zero unbacked pre-cap overstatement and strictly positive Omega_reinv pool.');
end

% Assertion 2: Transition Protection for Leveraged Ages 30-44 & Pre-Retirees 50-64 + > 75% Approval
assert(C_NZ.Mean_Leveraged_30_44_Phas > C_NZ.Mean_Leveraged_30_44_Day1 + 1.5, ...
    'Phased 10-yr ramp + P80 shield failed to protect leveraged Ages 30-44 buyers relative to Day-1 shock.');
assert(C_NZ.Mean_PreRet_50_64_Phased > C_NZ.Mean_PreRet_50_64_Day1 + 1.0, ...
    'Phased 10-yr ramp + P80 shield failed to protect Ages 50-64 pre-retirees relative to Day-1 shock.');
assert(C_NZ.Approve_Phased_Nat_Pct > 75.0 && C_NZ.Approve_Phased_Nat_Pct < 94.0 && ...
       C_FI.Approve_Phased_Nat_Pct > 75.0 && C_FI.Approve_Phased_Nat_Pct < 95.0, ...
    sprintf('Expected realistic 75-94%% supermajority (not artificial 99%% unanimity): NZ=%.1f%%, FI=%.1f%%.', ...
    C_NZ.Approve_Phased_Nat_Pct, C_FI.Approve_Phased_Nat_Pct));
assert(C_NZ.Approve_Bottom80_Nat_Pct > 85.0 && C_FI.Approve_Bottom80_Nat_Pct > 85.0 && ...
       C_NZ.Mean_OlderP85_Phased_CE_Pct < -1.0 && C_FI.Mean_OlderP85_Phased_CE_Pct < -0.5, ...
    sprintf('Expected >85%% mark-to-market P0-80 Euler approval (NZ=%.1f%%, FI=%.1f%%) alongside honest negative CE_rem for older P85+ rentiers (NZ=%.2f%%, FI=%.2f%%).', ...
    C_NZ.Approve_Bottom80_Nat_Pct, C_FI.Approve_Bottom80_Nat_Pct, C_NZ.Mean_OlderP85_Phased_CE_Pct, C_FI.Mean_OlderP85_Phased_CE_Pct));
assert(C_NZ.Approve_Phased_Nat_Pct > C_NZ.Approve_UnmitEuler_Nat_Pct + 4.0, ...
    'Decoupled Crown-Local Compact must widen electorate approval relative to unmitigated Day-0 Euler capitalization.');
assert(C_NZ.Approve_Phased_Nat_Pct > C_NZ.Approve_Day1_Nat_Pct + 35.0, ...
    'Phased compact must achieve strictly higher voter approval than unphased Day-1 shock.');

% Assertion 3: Prompt 7 Plug-In Hook (Opts.Price_And_Base_Override monotonicity)
ov_spring = struct( ...
    'Q_mult_4x1',        C_NZ.Q_Eff_SS1_Reg + [0.015, 0.012, 0.005, 0.000], ...
    'w_mult_4x1',        [1.10, 1.09, 1.08, 1.08], ...
    'K_pub_amenity_4x1', [0.055, 0.045, 0.025, 0.015], ...
    'Corp_zh_Base_Mult', 1.18);
C_Spring = Compute_Cohort_Incidence_And_TaxBase_Ledger(P_NZ, [], struct('Write_CSV', false, 'Price_And_Base_Override', ov_spring));
prov_base   = mean(mean(C_NZ.CE_Phased_CohReg(1:14, 1:2)));
prov_spring = mean(mean(C_Spring.CE_Phased_CohReg(1:14, 1:2)));
assert(prov_spring > prov_base + 0.5, ...
    'Opts.Price_And_Base_Override failed to lift provincial incumbent CE_rem under higher K_pub & wages.');
assert(C_Spring.TaxBase_Audit.Verified_Net_Fiscal_Balance_B > C_NZ.TaxBase_Audit.Verified_Net_Fiscal_Balance_B, ...
    'Opts.Price_And_Base_Override failed to lift Verified_Net_Fiscal_Balance_B.');

% Assertion 4: LTFS / VM S2 Dual-Track Separation (Track 0A vs Track 0B)
for Pair = {{C_NZ, P_NZ}, {C_FI, P_FI}}
    Ci = Pair{1}{1}; Pi = Pair{1}{2};
    DT = Ci.DualTrack_StatusQuo;
    t0_p = 100.0 * Pi.tau_l_base_ss0;
    assert(max(abs(DT.Track0A_Tax_Pct - t0_p)) < 1e-12 && DT.Track0A_Debt_PctGDP(end) > Pi.Debt0_PctGDP + 80.0, ...
        'Track 0A must hold statutory tax constant while debt compounds along Fiscal_Baseline.');
    assert(max(DT.Track0B_Debt_PctGDP) <= Pi.Debt0_PctGDP + 6.5 && DT.Track0B_Tax_Pct(end) > t0_p + 6.0, ...
        'Track 0B must cap debt near Debt0_PctGDP while raising working-age tax by > 6.0 pp.');
end

%% 2. HEADLESS PLOTTING: 4-PANEL COHORT DASHBOARD & UPDATED DOC3 DUAL-TRACK SURFACE
old_vis = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'off');
Plot_C  = Plot_TransitionCohort_Welfare_ByAge(P_NZ);
Out_D3  = Plot_Doc3_CoalitionSynergies_And_LTFMSinkhole(P_NZ);
close all;
set(0, 'DefaultFigureVisible', old_vis);

assert(exist(Plot_C.FigurePath, 'file') == 2 && exist(Plot_C.CSV30_Path, 'file') == 2 && exist(Plot_C.CSV31_Path, 'file') == 2, ...
    'Plot_TransitionCohort_Welfare_ByAge failed to export PNG or Tables 30/31 CSVs.');
assert(ismember('Track0A_PureDebtDrift_PctGDP', Out_D3.Table21_SinkholeTrajectories.Properties.VariableNames) && ...
       ismember('Track0B_StabilizingTax_Pct',   Out_D3.Table21_SinkholeTrajectories.Properties.VariableNames), ...
    'Plot_Doc3 Table21 missing explicit Track0A / Track0B dual-track columns.');

fprintf('  [PASS] test_cohort_incidence_and_taxbase: Approval = %.1f%% (NZ) / %.1f%% (FI), Omega_reinv = NZD %.2fB/wave, Dual-Track 0A/0B verified.\n', ...
    C_NZ.Approve_Phased_Nat_Pct, C_FI.Approve_Phased_Nat_Pct, C_NZ.TaxBase_Audit.Omega_Reinv_Per_Wave_BCurr);
end

function cleanup_cohort_tmp(tmp_root, old_root)
setenv('IGWELFARE_OUTPUT_ROOT', old_root);
if isfolder(tmp_root)
    rmdir(tmp_root, 's');
end
end
