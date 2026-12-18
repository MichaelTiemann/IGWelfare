function test_finland_wellbeing_twin()
%% TEST_FINLAND_WELLBEING_TWIN (OUT-OF-SAMPLE FINNISH WELLBEING TOMOGRAPHY & 1+3+1 BRIDGE)
% Verifies across MATLAB R2026b and GNU Octave:
%   1. Frozen [76 x 28] P_Loadings & 13 Tier C ker(H) = NaN out-of-sample parity vs NZ_Dunedin1972
%   2. FI_FBC1987 <-> FI_Peruskoulu1967 twin resolution, Helsinki 5-region weights, & 70/76 register density
%   3. Tables 44 & 44B SS0 < 1e-12 invariance, 4 <-> 5 <-> 8 spatial conservation (< 1e-14), & 504/504 SS2 gains
%   4. Finnish historical waves (W1 Peruskoulu+Kouluruokailu, W2/3 Kotihoidontuki drag, W4 2023),
%      epistemic foundation test (W4 vs CF1 Disinfo-without-Peruskoulu), Peruskoulu buffering of 5A (-C29) vs NZ,
%      2024-2026 austerity+NATO SYKE sensor darkening, and Aspect 2+3 SS2 harvest (Table 44C)
%   5. Headless A3_landscape rendering of Fig_FI_Wellbeing_Tomography_Summary & Fig44C into tempname().

    repo_root = fileparts(fileparts(mfilename('fullpath')));
    addpath(repo_root);
    setup_igw_paths;

    % ---------------------------------------------------------------------
    % 1. Out-of-Sample Frozen Physics & Register-Density Contrast vs NZ
    % ---------------------------------------------------------------------
    Spec_NZ   = Load_Wellbeing_Projection_Spec('NZ_Dunedin1972');
    Spec_FI   = Load_Wellbeing_Projection_Spec('FI_FBC1987');
    Spec_FI67 = Load_Wellbeing_Projection_Spec('FI_Peruskoulu1967');

    assert(strcmp(Spec_FI.Country_Code, 'FI'), 'Expected Country_Code == FI.');
    assert(strcmp(Spec_FI.Agency_Data_Column, 'Official_HasData'), 'Expected Official_HasData column on FI.');
    assert(strcmp(Spec_FI.Spatial.Primate_Region_ID, 'Helsinki'), 'Expected Primate_Region_ID == Helsinki.');
    assert(isequal(Spec_FI.Spatial.Regions_5, {'Rural_North'; 'Rural_South'; 'Small'; 'Large'; 'Helsinki'}), ...
        'Unexpected Spatial.Regions_5 on FI_FBC1987.');
    assert(max(abs(Spec_FI.Spatial.Pop_Weights_5 - [0.0969; 0.1581; 0.2130; 0.2450; 0.2870])) < 1e-15, ...
        'FI_FBC1987 5-region population weights drifted from regions_5reg.csv.');

    assert(isequal(Spec_FI.ID, Spec_NZ.ID) && isequal(Spec_FI.Domain, Spec_NZ.Domain), ...
        '76 indicator IDs and 18 domains must align 1-to-1 with NZ.');
    assert(isequal(Spec_FI.Tier_A_Mask, Spec_NZ.Tier_A_Mask) && ...
           isequal(Spec_FI.Tier_B_Mask, Spec_NZ.Tier_B_Mask) && ...
           isequal(Spec_FI.Tier_C_Mask, Spec_NZ.Tier_C_Mask), ...
        '30/33/13 Tier A/B/C epistemic partition must remain frozen across twins.');
    assert(isequal(Spec_FI.P_Loadings, Spec_NZ.P_Loadings), ...
        'Out-of-sample integrity violation: [76 x 28] P_Loadings must be 0-ULP identical to NZ.');
    assert(strcmp(Spec_FI67.Resolved_Profile_ID, 'FI_FBC1987') && isequal(Spec_FI67.P_Loadings, Spec_FI.P_Loadings), ...
        'FI_Peruskoulu1967 twin inheritance resolution failed.');

    % Finland's administrative registers (FOLK, TUS 2020-21, Kouluterveyskysely, Lastensuojelu, SYKE YKR, MFA)
    % directly observe 70/76 indicators (6 blank) vs Stats NZ's 60/76 (16 blank), illuminating 10 NZ blind spots
    assert(sum(Spec_FI.Official_HasData) == 70 && sum(~Spec_FI.Official_HasData) == 6, ...
        'Expected 70 observed and 6 blank official sensors in Finland.');
    nz_blank_fi_observed = (~Spec_NZ.Official_HasData) & Spec_FI.Official_HasData;
    assert(sum(nz_blank_fi_observed) == 10, ...
        'Expected 10 of Stats NZ''s 16 (No Data) sensors to be directly observed in Finnish registers.');
    assert(all(isnan(Spec_FI.SS0_Baseline(Spec_FI.Tier_C_Mask))), ...
        'All 13 Tier C ker(H) rows must remain NaN even when external GIS/MFA satellites exist.');

    % ---------------------------------------------------------------------
    % 2. Tables 44 & 44B: SS0 Invariance, 4<->5<->8 Conservation & Regional Contrasts
    % ---------------------------------------------------------------------
    no_csv = struct('Write_CSV', false);
    active = ~Spec_FI.Tier_C_Mask;
    tier_c = Spec_FI.Tier_C_Mask;

    [W0, Tbl0] = Compute_Wellbeing_Projection_Ledger('FI_FBC1987', [], 'SS0_Baseline', no_csv);
    [W1, ~]    = Compute_Wellbeing_Projection_Ledger('FI_FBC1987', [], 'SS1_Canonical', no_csv);
    [W2, ~]    = Compute_Wellbeing_Projection_Ledger('FI_FBC1987', [], 'SS2_Canonical', no_csv);

    assert(W0.SS0_RoundTrip_MaxErr < 1e-12 && max(abs(Tbl0.Delta(active))) < 1e-12, ...
        'FI SS0 round-trip invariance failed.');
    assert(W2.N_Active == 63 && W2.N_Nullspace == 13 && W2.N_NoData_Illuminated == 3 && W2.N_Improved == 63, ...
        'Expected 63/63 improved active indicators and 3/6 active blank FI sensors illuminated.');

    hib = Spec_FI.Higher_Is_Better(active);
    y0a = W0.Y_Target(active, 1);
    y1a = W1.Y_Target(active, 1);
    y2a = W2.Y_Target(active, 1);
    assert(all((hib & (y2a > y1a) & (y1a > y0a)) | (~hib & (y2a < y1a) & (y1a < y0a))), ...
        'Strict SS0 -> SS1 -> SS2 monotonicity failed on FI_FBC1987.');

    [S0, ~] = Compute_Wellbeing_Spatial_Rollup('FI_FBC1987', 'SS0_Baseline', no_csv);
    [S2, ~] = Compute_Wellbeing_Spatial_Rollup('FI_FBC1987', 'SS2_Canonical', no_csv);
    assert(S0.SS0_National_MaxErr < 1e-14 && S2.Err_Rural_Split < 1e-14 && ...
           S2.Err_Rural_Urban_Macro < 1e-14 && S2.Err_5to4_To_National < 1e-14, ...
        'FI 4 <-> 5 <-> 8 spatial conservation exceeded 1e-14.');
    assert(all(all(isnan(S2.Y_8(tier_c, :)))), 'FI Tier C spatial cells must remain NaN.');
    imp_s2 = S2.Improved_8(active, :);
    assert(all(imp_s2(:) == 1.0), 'All 504 (63 x 8) active regional cells must improve under FI SS2_Canonical.');

    m_id_pos = (Spec_FI.Link_Code == 1) & active & (Spec_FI.SS0_Baseline > 0.0);
    Y_pos_0  = S0.Y_8(m_id_pos, :);
    Y_pos_2  = S2.Y_8(m_id_pos, :);
    assert(all(Y_pos_0(:) > 0.0) && all(Y_pos_2(:) > 0.0), ...
        'Positive identity indicators must stay strictly positive across all 5 Finnish regions.');

    % Verify Finnish regional SS0 contrasts (RN=1, RS=2, Small=3, Large=4, Helsinki=5)
    idx_aff  = find(strcmp(Spec_FI.ID, 'CITY_04'), 1);
    idx_neet = find(strcmp(Spec_FI.ID, 'WORK_05'), 1);
    idx_hard = find(strcmp(Spec_FI.ID, 'ECON_03'), 1);
    idx_air  = find(strcmp(Spec_FI.ID, 'AIR_01'),  1);
    idx_amen = find(strcmp(Spec_FI.ID, 'HLTH_01'), 1);
    assert(S0.Y_8(idx_aff,  5) < S0.Y_8(idx_aff,  3) && S0.Y_8(idx_aff, 5) < S0.Y_8(idx_aff, 6), ...
        'Helsinki SS0 housing affordability must be tighter than Small and Rural.');
    assert(S0.Y_8(idx_neet, 3) > S0.Y_8(idx_neet, 4) && S0.Y_8(idx_hard, 3) > S0.Y_8(idx_hard, 4), ...
        'Finnish Small mill towns must exhibit higher SS0 NEET & child hardship than Large university cities.');
    assert(S0.Y_8(idx_air,  1) < S0.Y_8(idx_air,  5) && S0.Y_8(idx_amen, 1) > S0.Y_8(idx_amen, 5), ...
        'Rural_North must have cleaner air than Helsinki alongside higher clinical-distance amenable mortality.');

    % ---------------------------------------------------------------------
    % 3. 1+3+1 Policy-to-Wellbeing Bridge, Peruskoulu Buffering & Table 44C
    % ---------------------------------------------------------------------
    P_FI      = Configure_Model_Params(struct('Profile_ID', 'FI_FBC1987'));
    P_FI_Snap = P_FI;

    Out_FI0 = Project_Policy_To_Wellbeing(P_FI, 'baseline_2023');
    assert(isequaln(P_FI, P_FI_Snap), 'Caller FI Params struct was mutated by Project_Policy_To_Wellbeing.');
    assert(max(abs(Out_FI0.Channels.DX_Tilde_28x4(:))) < 1e-14 && ...
           max(abs(Out_FI0.Channels.DX_Tilde_28x5(:))) < 1e-14, ...
        'FI baseline_2023 zero-perturbation identity (< 1e-14) failed.');

    tmp_dir = tempname();
    mkdir(tmp_dir);

    [Comp_FI, T_FI] = Build_Policy_Wellbeing_Comparison_Ledger(P_FI, 'default_suite', ...
        struct('Write_CSV', true, 'OutputDir', tmp_dir));
    assert(isequaln(P_FI, P_FI_Snap), 'Caller FI Params mutated by Build_Policy_Wellbeing_Comparison_Ledger.');
    assert(Comp_FI.N_Policies == 13, 'Expected 13 benchmark regimes in Finnish suite.');
    assert(Comp_FI.Plane_Closure_MaxErr < 1e-14 && Comp_FI.Max_Spatial_Rollup_Err < 1e-14, ...
        'FI Table 44C 5-plane closure or spatial conservation exceeded 1e-14.');
    assert(Comp_FI.All_TierC_Strictly_NaN, 'FI Tier C ker(H) rows must stay NaN across all 13 policies.');
    assert(isfield(T_FI, 'dEta_Helsinki') && isfile(Comp_FI.CSV_Path), 'Missing dEta_Helsinki or Table 44C CSV.');
    csv_hdr = regexp(fileread(Comp_FI.CSV_Path), '\r\n|\n|\r', 'split');
    assert(~isempty(strfind(csv_hdr{1}, 'dEta_Helsinki')), 'Table 44C CSV header must include dEta_Helsinki.'); %#ok<STREMP>

    i_w1   = find(strcmp(T_FI.Spec_Expr, 'fi_wave1_peruskoulu_ecec_1970s'), 1);
    i_w4   = find(strcmp(T_FI.Spec_Expr, 'fi_wave4_disinfo_and_age18_2014_2023'), 1);
    i_cf1  = find(strcmp(T_FI.Spec_Expr, 'fi_disinfo_without_peruskoulu_test'), 1);
    i_cf2  = find(strcmp(T_FI.Spec_Expr, 'fi_remove_kotihoidontuki_unlock'), 1);
    i_cf3  = find(strcmp(T_FI.Spec_Expr, 'fi_2024_2026_austerity_plus_nato'), 1);
    i_1d   = find(strcmp(T_FI.Spec_Expr, '1D'), 1);
    i_5a   = find(strcmp(T_FI.Spec_Expr, '5A'), 1);
    i_syn  = find(strcmp(T_FI.Spec_Expr, '+C32 +C29'), 1);
    i_f25  = find(strcmp(T_FI.Spec_Expr, 'fi25_unlock_missing_aspect23_ss2'), 1);
    i_ss2  = find(strcmp(T_FI.Spec_Expr, 'fi_full_ss2_aspect123_compact'), 1);

    % Epistemic test: 2016 Disinfo curriculum WITH Peruskoulu/ECEC (W4) vs WITHOUT Peruskoulu (CF1)
    assert(T_FI.Active63_Improved(i_w1) >= 50, 'FI-W1 Peruskoulu + Kouluruokailu must improve >= 50/63 indicators.');
    assert(T_FI.Active63_Mean_dEta(i_w4) > 3.5 * T_FI.Active63_Mean_dEta(i_cf1), ...
        'Peruskoulu + ECEC foundation (FI-W4) must deliver >3.5x the wellbeing lift of standalone +C29 (FI-CF1).');
    assert(T_FI.Active63_Mean_dEta(i_cf2) > T_FI.Active63_Mean_dEta(i_w4) && ...
           T_FI.TierA_Mean_Goal_dEta(i_cf2) > T_FI.TierA_Mean_Goal_dEta(i_w4), ...
        'Repealing 1985 Kotihoidontuki (FI-CF2) must strictly lift Tier A and Active-63 wellbeing above FI-W4.');

    % 2024-2026 austerity + NATO triggers SYKE/Luke telemetry darkening & net wellbeing deterioration,
    % while Silo L1 cash ranks atomic cuts (1D, 5A) above investments (strict rank reversal)
    assert(T_FI.Sensor_Dark_Flag(i_cf3) && T_FI.Sigma_Obs_Rel_Pct(i_cf3) > 25.0 && ...
           T_FI.Active63_Mean_dEta(i_cf3) < 0.0, ...
        'FI-CF3 (2024-26 cuts + NATO) must trigger SYKE sensor-darkening flag and negative wellbeing shift.');
    assert(T_FI.L1_Minus_TierA_Rank(i_1d) < 0 && T_FI.L1_Minus_TierA_Rank(i_5a) < 0, ...
        'Atomic school-meal (1D) and civic/library (5A) cuts must expose negative Silo-L1 vs Tier-A rank wedges.');
    assert(T_FI.Active63_Mean_dEta(i_f25) > 0.0 && T_FI.L2_Rank(i_ss2) == 1 && ...
           T_FI.WB_TierA_Rank(i_ss2) == 1 && T_FI.WB_Active63_Rank(i_ss2) == 1, ...
        'FI-SS2 full compact must rank #1 on Silo L2 PV25, Tier A, and Active-63 wellbeing.');

    % Verify +C32 +C29 Baana active-mobility x library/civic supermodularity in Finland
    Syn_FI     = Comp_FI.Policy_Outputs{i_syn}.Synergy;
    act_syn_fi = Syn_FI.Goal_Signed_dEta_76x5(active, :);
    assert(abs(Syn_FI.L1_OBEGAL_4Yr_Syn) < 1e-12 && mean(act_syn_fi(:)) > 0.0, ...
        'FI +C32 +C29 must have zero L1 cash synergy alongside strictly positive 5-region wellbeing synergy.');

    % Cross-national shock-buffering audit: Peruskoulu + Kouluruokailu + Housing-First foundation vs NZ
    % Under 5A (-C29, which in FI also touches 2016 Multiliteracy G_ECE_2) and matched 1D (-C26 school meals):
    non_curr_26 = ~ismember(Spec_FI.Source_Channels_28, {'y_hh_median_real', 'net_worth_median'});
    assert(isequal(Spec_FI.Channel_Scale_28(non_curr_26), Spec_NZ.Channel_Scale_28(non_curr_26)), ...
        'All 26 non-currency physical channel scales must match NZ for frozen out-of-sample comparability.');

    Out_NZ_5A = Project_Policy_To_Wellbeing('NZ_Dunedin1972', '5A');
    Out_FI_5A = Comp_FI.Policy_Outputs{i_5a};
    Out_NZ_1D = Project_Policy_To_Wellbeing('NZ_Dunedin1972', '1D');
    Out_FI_1D = Comp_FI.Policy_Outputs{i_1d};
    idx_safe4 = find(strcmp(Spec_FI.ID, 'SAFE_04'), 1);
    idx_city3 = find(strcmp(Spec_FI.ID, 'CITY_03'), 1);

    y_fi_5a  = Out_FI_5A.Wellbeing_Nat.Y_Target(:, 1);
    y_nz_5a  = Out_NZ_5A.Wellbeing_Nat.Y_Target(:, 1);
    dy_fi_5a = Out_FI_5A.Wellbeing_Nat.Delta_Y(:, 1);
    dy_nz_5a = Out_NZ_5A.Wellbeing_Nat.Delta_Y(:, 1);
    dy_fi_1d = Out_FI_1D.Wellbeing_Nat.Delta_Y(:, 1);
    dy_nz_1d = Out_NZ_1D.Wellbeing_Nat.Delta_Y(:, 1);

    assert(y_fi_5a(idx_neet)  < y_nz_5a(idx_neet)  && ...
           y_fi_5a(idx_hard)  < y_nz_5a(idx_hard)  && ...
           y_fi_5a(idx_safe4) < y_nz_5a(idx_safe4) && ...
           y_fi_5a(idx_city3) < y_nz_5a(idx_city3), ...
        'Post-5A (-C29) youth NEET, child hardship, child harm, and homelessness must remain better-buffered in FI than NZ.');
    assert(dy_fi_5a(idx_safe4) < dy_nz_5a(idx_safe4) && ...
           dy_fi_1d(idx_hard)  < dy_nz_1d(idx_hard)  && ...
           dy_fi_1d(idx_safe4) < dy_nz_1d(idx_safe4), ...
        'Peruskoulu + Kouluruokailu foundation must attenuate pp spikes in child harm & hardship under 5A/1D vs NZ.');

    % Verify historical FI_Peruskoulu1967 twin evaluation through the 1+3+1 bridge
    Out_FI67_W1 = Project_Policy_To_Wellbeing('FI_Peruskoulu1967', 'fi_wave1_peruskoulu_ecec_1970s');
    assert(Out_FI67_W1.Wellbeing_Spatial.Err_5to4_To_National < 1e-14 && ...
           Out_FI67_W1.Tier_Audit.TierC_Strictly_NaN && ...
           Out_FI67_W1.Tier_Audit.N_Improved_Total >= 50, ...
        'FI_Peruskoulu1967 1+3+1 bridge evaluation of FI-W1 failed.');

    % ---------------------------------------------------------------------
    % 4. Headless A3_landscape Figures (Summary Slide & Fig 44C) into tempname()
    % ---------------------------------------------------------------------
    Fig_Sum = Plot_Wellbeing_Tomography_Summary(P_FI, struct( ...
        'OutputDir', tmp_dir, 'Visible', false, 'CloseFigure', true, 'Write_CSV', true, 'DPI', 150));
    Fig_44C = Plot_Policy_Wellbeing_Vs_Silos(P_FI, struct( ...
        'OutputDir', tmp_dir, 'Visible', false, 'CloseFigure', true, 'Write_CSV', false, 'DPI', 150));

    info_sum = dir(Fig_Sum.PNG_Path);
    info_44c = dir(Fig_44C.PNG_Path);
    assert(isfile(Fig_Sum.PNG_Path) && info_sum.bytes > 25000, ...
        'Fig_FI_Wellbeing_Tomography_Summary PNG missing or undersized.');
    assert(isfile(Fig_44C.PNG_Path) && info_44c.bytes > 25000, ...
        'Fig44C_Policy_Wellbeing_Vs_Silos_FI_FBC1987 PNG missing or undersized.');
    assert(isfile(Fig_Sum.W_Res.CSV_Path) && isfile(Fig_Sum.S_Res.CSV_Path), ...
        'Table 44 / Table 44B FI CSVs were not written.');

    t44b_hdr = regexp(fileread(Fig_Sum.S_Res.CSV_Path), '\r\n|\n|\r', 'split');
    assert(~isempty(strfind(t44b_hdr{1}, 'Official_HasData')) && ...
           ~isempty(strfind(t44b_hdr{1}, 'Target_Helsinki')), ...
        'Table 44B FI CSV header must contain Official_HasData and Target_Helsinki.'); %#ok<STREMP>

    rmdir(tmp_dir, 's');

    fprintf(['[PASS] test_finland_wellbeing_twin: Frozen 76x28 P_Loadings, 70/76 FI registers, ', ...
             'Helsinki 5-region <1e-14 conservation, Peruskoulu shock buffering, & A3 PNGs verified.\n']);
end
