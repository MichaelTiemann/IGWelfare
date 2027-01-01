function test_wave_t1_niwa_and_profiles()
%% WAVE T1 CONTRACT TEST: C31 NIWA, C32 PANEKE PONEKE CYCLEWAYS, C33 DEFENCE, & 4-RING PRIORS
% File: tests/test_wave_t1_niwa_and_profiles.m

Ensure_Workbench_Initialized;

% 1. Verify DataSpec 4-Ring Baseline Priors & Active-Commute Joint-Production Anchors
D_NZ   = Load_Empirical_Profile('NZ_Dunedin1972');
D_GUI  = Load_Empirical_Profile('NZ_GUiNZ2009');
D_FI87 = Load_Empirical_Profile('FI_FBC1987');
D_FI67 = Load_Empirical_Profile('FI_Peruskoulu1967');

for ds_cell = {D_NZ, D_GUI, D_FI87, D_FI67}
    DS = ds_cell{1};
    assert(isfield(DS, 'Time_Ledger_Baseline') && isfield(DS.Time_Ledger_Baseline, 'Active_Commute_Share_Base_4x1'), ...
        sprintf('Missing Active_Commute_Share_Base_4x1 in %s.', DS.Profile_ID));
    assert(DS.Time_Ledger_Baseline.Active_Commute_Health_Yield >= 0.75, ...
        'Expected >=0.75 exercise co-benefit per active-commute hour.');
    assert(isfield(DS, 'Nature_Ledger_Baseline') && numel(DS.Nature_Ledger_Baseline.E_Canopy_Base_4x1) == 4, ...
        sprintf('Missing Nature_Ledger_Baseline in %s.', DS.Profile_ID));
    assert(isfield(DS, 'Innovation_Ledger_Baseline') && DS.Innovation_Ledger_Baseline.GERD_Base_PctGDP > 1.0, ...
        sprintf('Missing Innovation_Ledger_Baseline in %s.', DS.Profile_ID));
end

assert(D_NZ.Time_Ledger_Baseline.Active_Commute_Share_Base_4x1(3) > D_NZ.Time_Ledger_Baseline.Active_Commute_Share_Base_4x1(4), ...
    'Wellington/Large active commute baseline share must exceed car-dependent Auckland.');
assert(D_FI87.Time_Ledger_Baseline.Active_Commute_Share_Base_4x1(4) > D_NZ.Time_Ledger_Baseline.Active_Commute_Share_Base_4x1(4), ...
    'Helsinki/Oulu Baana active commute baseline share must exceed NZ metro baseline.');

% 2. Verify M=34 Catalog Split: Rows 1..33 = Domestic Block (C31 NIWA + C32 Cycleways), Row 34 = C33 Defence
CatNZ = Load_SDG_Capability_Catalog('NZ_Dunedin1972', true);
CatFI = Load_SDG_Capability_Catalog('FI_FBC1987', true);
assert(sum(CatNZ.Code_Nums <= 90) == 36 && CatNZ.Code_Nums(36) == 33 && CatNZ.M == 52 && CatNZ.M_Domestic == 51, 'Expected 36 C-rows ending with C33 at row 36 (+16 historical era rows = M=52).');
assert(CatFI.M == 36 && CatFI.M_Domestic == 35 && CatFI.Code_Nums(end) == 33, 'Expected FI M=36 with C33 at bordered final row 36.');

c2p = CatNZ.Code_To_Pos;
assert(strcmp(CatNZ.Commitment_IDs{c2p(31)}, 'C31_niwa_earth_telemetry_restructuring'), 'C31 must be NIWA.');
assert(strcmp(CatNZ.Commitment_IDs{c2p(32)}, 'C32_active_transport_cycleway_cuts'), 'C32 must be Paneke Poneke / Active Transport.');
assert(strcmp(CatNZ.Commitment_IDs{c2p(33)}, 'C33_unfunded_3pct_gdp_defence_hike'), 'C33 must be Sovereign Defence.');

% Cross-SDG Topkis supermodularity checks on C31 (NIWA) and C32 (Paneke Poneke Cycleways):
assert(CatNZ.H_Con_Topkis(c2p(31), c2p(10)) > 0.005, 'NIWA x Three Waters Topkis synergy must be > 0.');
assert(CatNZ.H_Con_Topkis(c2p(31), c2p(51)) > 0.005, 'NIWA x CERF/Native Sinks Topkis synergy must be > 0.');
assert(CatNZ.H_Con_Topkis(c2p(32), c2p(29)) > 0.008, 'Cycleways (C32) x Joiner Passport Clubs (C29) Topkis synergy must be > 0.');
assert(CatNZ.H_Con_Topkis(c2p(32), c2p(73)) > 0.008, 'Cycleways (C32) x Urban Land Rebalance (C73) Topkis synergy must be > 0.');
assert(CatNZ.H_Con_Topkis(c2p(32), c2p(11)) > 0.005, 'Cycleways (C32) x Clean Car EV (C11) Topkis synergy must be > 0.');

% 3. Verify Compose_Policy_Bundle & Surrogate Mirage Behavior on C31 (NIWA) and C32 (Paneke Poneke)
P0 = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'dt', 3));
[P_Base, ~, ~] = Compose_Policy_Bundle(P0, struct(), 'baseline_2023');

[P_NiwaCut, ~, M_NiwaCut] = Compose_Policy_Bundle(P_Base, struct(), 'niwa_restructuring');
[P_CycCut,  ~, M_CycCut]  = Compose_Policy_Bundle(P_Base, struct(), 'cycleway_cuts');
[P_CycBld,  ~, M_CycBld]  = Compose_Policy_Bundle(P_Base, struct(), 'paneke_poneke');
[~, ~, M_Coal26]          = Compose_Policy_Bundle(P_Base, struct(), 'coalition_2026');
[P_Def33,   ~, M_Def33]   = Compose_Policy_Bundle(P_Base, struct(), 'defence_3pct_gdp_posture');

assert(M_Coal26.Raw_Dials.C31_niwa_earth_telemetry_restructuring == -1.0 && ...
       M_Coal26.Raw_Dials.C32_active_transport_cycleway_cuts == -1.0 && ...
       M_Coal26.Raw_Dials.C33_unfunded_3pct_gdp_defence_hike == 0.0, ...
       'coalition_2026 must activate C31=-1 and C32=-1 while keeping C33=0.');
assert(P_Def33.Defence_Posture_Dial == 1.0 && M_Def33.Raw_Dials.C33_unfunded_3pct_gdp_defence_hike == 1.0, ...
    'defence_3pct_gdp_posture must actuate C33.');

% Paneke Poneke (+C32) must lower transport OOP ebar (strongest in Large/Wellington), improve BODE3 life expectancy, & lift club buffer:
d_ebar_wlg = P_Base.ebar_energy.HH_Large - P_CycBld.ebar_energy.HH_Large;
d_ebar_rur = P_Base.ebar_energy.HH_Rural - P_CycBld.ebar_energy.HH_Rural;
assert(d_ebar_wlg > d_ebar_rur && d_ebar_wlg > 4e-4, ...
    'Paneke Poneke (+C32) transport ebar relief must be positive and strongest in Large (Wellington/Chch).');
assert(P_CycBld.psi_club_buffer.HH_Large > P_Base.psi_club_buffer.HH_Large, ...
    'Paneke Poneke (+C32) safe school/neighbourhood routes must boost youth club reach.');
assert(M_CycBld.BODE3_Fiscal_Save_BCurr_Yr > 0.08 && M_CycBld.BODE3_LifeExp20_Delta_Yrs > 0.05, ...
    'Paneke Poneke (+C32) must generate positive BODE3 health/ACC fiscal savings and life-expectancy lift.');
assert(M_CycCut.BODE3_Fiscal_Save_BCurr_Yr < -0.08, ...
    'LGWM/NLTP cycleway freeze (-C32) must record negative long-run BODE3 health/ACC balance.');

% Surrogate 4-yr OBEGAL mirage vs 25-yr PV welfare reversal on both -C31 and -C32:
S_n31 = Eval_Policy_Surrogate_Surface('-c31');
S_n32 = Eval_Policy_Surrogate_Surface('-c32');
S_p32 = Eval_Policy_Surrogate_Surface('+c32');
assert(S_n31.Lens1_OBEGAL4Yr_BNZD > 0.15 && S_n31.PV25_BNZD < -4.0 && S_n31.PV25_BNZD > -14.0, ...
    sprintf('NIWA -C31 cash mirage reversal out of range: 4y=%+.3f, PV25=%+.3f.', S_n31.Lens1_OBEGAL4Yr_BNZD, S_n31.PV25_BNZD));
assert(S_n32.Lens1_OBEGAL4Yr_BNZD > 0.15 && S_n32.PV25_BNZD < -3.0, ...
    sprintf('Cycleways -C32 cash mirage reversal out of range: 4y=%+.3f, PV25=%+.3f.', S_n32.Lens1_OBEGAL4Yr_BNZD, S_n32.PV25_BNZD));
assert(S_p32.PV25_BNZD > 3.5, sprintf('Paneke Poneke +C32 25-yr PV welfare dividend too low: %+.3f.', S_p32.PV25_BNZD));

fprintf('  [PASS] test_wave_t1_niwa_and_profiles: M=%d (33 dom + C33), NIWA 4y=%+.2fB->PV25=%+.2fB, Paneke Poneke +C32 PV25=%+.2fB (dLE20=%+.2fy).\n', ...
    CatNZ.M, S_n31.Lens1_OBEGAL4Yr_BNZD, S_n31.PV25_BNZD, S_p32.PV25_BNZD, M_CycBld.BODE3_LifeExp20_Delta_Yrs);
end
