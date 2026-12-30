function test_policy_wellbeing_satellites_bridge()
% TEST_POLICY_WELLBEING_SATELLITES_BRIDGE Verifies 0-ULP core ledger invariance,
% C25 Pay Equity Silo-L1 cash mirage vs gender pay gap, and Topkis pair synergies
% (+C32 +C73 TOD 250m transit & +C32 +C29 daily commute minutes) via Project_Policy_To_Wellbeing.

    P_NZ   = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972'));
    P_Snap = P_NZ;

    % 1. Exact 0-ULP core 76-indicator invariance when toggling Enable_Satellites OFF vs ON
    Out_Def = Project_Policy_To_Wellbeing(P_NZ, 'ss2_clean_base');
    Out_Sat = Project_Policy_To_Wellbeing(P_NZ, 'ss2_clean_base', struct('Enable_Satellites', true));

    assert(isequaln(P_NZ, P_Snap), 'Caller Params mutated by Project_Policy_To_Wellbeing.');
    assert(isequal(Out_Def.Satellites.Enabled_3, false(3, 1)) && all(isnan(Out_Def.Satellites.Y_3x8(:))), ...
        'Default Project_Policy_To_Wellbeing call must keep all 3 satellites masked as NaN.');
    assert(isequal(Out_Sat.Satellites.Enabled_3, true(3, 1)) && all(~isnan(Out_Sat.Satellites.Y_3x8(:))), ...
        'Enable_Satellites=true must illuminate all 3 satellites across all 8 spatial columns.');

    assert(isequaln(Out_Def.Channels,          Out_Sat.Channels),          '0-ULP Channels parity failed.');
    assert(isequaln(Out_Def.Wellbeing_Nat,     Out_Sat.Wellbeing_Nat),     '0-ULP Table 44 parity failed.');
    assert(isequaln(Out_Def.Wellbeing_Spatial, Out_Sat.Wellbeing_Spatial), '0-ULP Table 44B parity failed.');
    assert(isequaln(Out_Def.Tier_Audit,        Out_Sat.Tier_Audit),        '0-ULP Tier_Audit parity failed.');
    assert(isequaln(Out_Def.Silos,             Out_Sat.Silos),             '0-ULP Silos parity failed.');

    % 2. C25 Pay Equity repeal (-C25): Silo L1 4-yr cash gain vs. wider gender pay gap & wellbeing loss
    Out_C25_Cut = Project_Policy_To_Wellbeing(P_NZ, '-C25', struct('Enable_Satellites', true));
    Out_C25_Set = Project_Policy_To_Wellbeing(P_NZ, '+C25', struct('Enable_Satellites', true));
    assert(Out_C25_Cut.Silos.L1_OBEGAL_4Yr_BCurr > 0.0 && ...
           Out_C25_Cut.Silos.Mirages.Austerity_Wellbeing_Mirage && ...
           Out_C25_Cut.Satellites.Delta_Y_3x8(1, 8) > 0.0, ...
        'Repealing 33 Pay Equity claims (-C25) must expose a Silo-L1 cash mirage while widening gender pay gap.');
    assert(Out_C25_Set.Silos.L1_OBEGAL_4Yr_BCurr < 0.0 && ...
           Out_C25_Set.Satellites.Delta_Y_3x8(1, 8) < 0.0, ...
        'Settling Pay Equity claims (+C25) must compress gender pay gap despite negative 4-yr cash.');

    % 3. Pair-synergy decomposition: +C32 +C73 TOD 250m transit & +C32 +C29 daily commute minutes
    syn_opts = struct('Enable_Satellites', true, 'Evaluate_Pair_Synergy', true);
    Out_TOD  = Project_Policy_To_Wellbeing(P_NZ, '+C32 +C73', syn_opts);
    assert(Out_TOD.Synergy.Satellites.DX_Tilde_Syn_3x4(3, 4) > 1e-4 && ...
           Out_TOD.Synergy.Satellites.Goal_Signed_dEta_3x5(3, 5) > 1e-4, ...
        'Expected positive Topkis TOD supermodularity on Auckland 250m transit under +C32 +C73.');

    Out_Club = Project_Policy_To_Wellbeing(P_NZ, '+C32 +C29', syn_opts);
    assert(Out_Club.Synergy.Satellites.Commute_Min_Day_Syn_1x4(3) < -1e-3 && ...
           Out_Club.Synergy.Satellites.Commute_Min_Day_Syn_1x4(4) < -1e-3, ...
        'Expected supermodular urban daily commute-minute relief under +C32 +C29 school-run/club release.');

    % 4. Out-of-sample Finnish twin bridge check with satellites enabled
    P_FI     = Configure_Model_Params(struct('Profile_ID', 'FI_FBC1987'));
    Out_FI25 = Project_Policy_To_Wellbeing(P_FI, 'fi25_aspect2_land_youth_housing_only', struct('Enable_Satellites', true));
    assert(Out_FI25.Satellites.Max_Spatial_Rollup_Err < 1e-14 && ...
           Out_FI25.Satellites.Delta_Y_3x8(2, 8) < 0.0 && ...
           Out_FI25.Satellites.Delta_Y_3x8(3, 5) > 0.0, ...
        'FI Aspect-2 LVT + YouthGrant must compress top-1% wealth and lift Helsinki 250m infill catchment.');

    fprintf('[PASS] test_policy_wellbeing_satellites_bridge: 0-ULP core parity, C25 mirage, and TOD/commute synergies verified.\n');
end
