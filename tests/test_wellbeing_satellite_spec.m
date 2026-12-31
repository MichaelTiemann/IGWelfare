function test_wellbeing_satellite_spec()
% TEST_WELLBEING_SATELLITE_SPEC Verifies Downstream_Satellites_3 schema, 0-ULP NZ/FI frozen
% scales & self-loadings, Newton 5->8 spatial conservation (< 1e-14), and fail-fast validation.

    Spec_NZ   = Load_Wellbeing_Projection_Spec('NZ_Dunedin1972');
    Spec_G    = Load_Wellbeing_Projection_Spec('NZ_GUiNZ2009');
    Spec_FI   = Load_Wellbeing_Projection_Spec('FI_FBC1987');
    Spec_FI67 = Load_Wellbeing_Projection_Spec('FI_Peruskoulu1967');

    Sat_NZ = Spec_NZ.Satellites;
    Sat_FI = Spec_FI.Satellites;

    assert(Sat_NZ.N_Satellites == 3 && Sat_FI.N_Satellites == 3, 'Expected 3 downstream satellites.');
    assert(isequal(Sat_NZ.Keys_3, {'sat_gender_pay_gap'; 'sat_pareto_top1_wealth'; 'sat_transit_250m_share'}));
    assert(isequal(Sat_NZ.Enabled_Defaults_3, false(3, 1)) && isequal(Sat_FI.Enabled_Defaults_3, false(3, 1)), ...
        'All 3 satellites must default to false on legacy 76-indicator specs.');

    % 0-ULP cross-twin frozen scales, self-loadings, planes, and inheritance
    assert(isequal(Sat_NZ.Channel_Scale_3, Sat_FI.Channel_Scale_3), '0-ULP frozen Channel_Scale_3 failed.');
    assert(isequal(Sat_NZ.Self_Loading_3,  Sat_FI.Self_Loading_3),  '0-ULP frozen Self_Loading_3 failed.');
    assert(isequal(Sat_NZ.Planes_3,        Sat_FI.Planes_3),        'Satellite plane assignment mismatch.');
    assert(isequaln(Sat_NZ, Spec_G.Satellites),    'GUiNZ satellite inheritance mismatch.');
    assert(isequaln(Sat_FI, Spec_FI67.Satellites), 'FI_Peruskoulu1967 satellite inheritance mismatch.');

    % Exact 5 -> 8 Newton Jensen-centered SS0 spatial conservation (< 1e-14)
    assert(Sat_NZ.SS0_Rollup_MaxErr < 1e-14 && Sat_FI.SS0_Rollup_MaxErr < 1e-14, ...
        'Satellite 5->8 SS0 spatial rollup exceeded 1e-14.');
    assert(Sat_NZ.Y_SS0_3x8(3, 5) > Sat_NZ.Y_SS0_3x8(3, 6), 'Auckland 250m transit must exceed Rural.');
    assert(Sat_FI.Y_SS0_3x8(3, 5) > Sat_NZ.Y_SS0_3x8(3, 5), 'Helsinki YKR 250m transit must exceed Auckland.');

    % Exact Pareto Type-I right-tail identity: s_1% == s_10% * 0.10^(1 - 1/alpha_0)
    s1_nz_chk = Spec_NZ.Bridge_Config.pareto_top10_share_ss0 * (0.10 ^ (1.0 - 1.0 / Sat_NZ.Pareto_Alpha_SS0));
    s1_fi_chk = Spec_FI.Bridge_Config.pareto_top10_share_ss0 * (0.10 ^ (1.0 - 1.0 / Sat_FI.Pareto_Alpha_SS0));
    assert(abs(s1_nz_chk - Sat_NZ.SS0_Baseline_3(2)) < 1e-15, 'NZ Pareto alpha round-trip failed.');
    assert(abs(s1_fi_chk - Sat_FI.SS0_Baseline_3(2)) < 1e-15, 'FI Pareto alpha round-trip failed.');

    % Negative test in tempname: tampering with satellite scale triggers InvalidSatelliteSpec
    tmp_yaml = [tempname(), '.yaml'];
    Cleanup  = onCleanup(@() delete_if_exists(tmp_yaml));
    bad_txt  = strrep(fileread(Spec_NZ.YAML_Path), 'scale: 0.040, self_loading: 0.42', 'scale: -0.040, self_loading: 0.42');
    fid      = fopen(tmp_yaml, 'w');
    fwrite(fid, bad_txt);
    fclose(fid);
    threw_bad = false;
    try
        Load_Wellbeing_Projection_Spec(tmp_yaml);
    catch ME
        threw_bad = strcmp(ME.identifier, 'IGWelfare:InvalidSatelliteSpec');
    end
    assert(threw_bad, 'Expected IGWelfare:InvalidSatelliteSpec on negative satellite scale.');

    % Declarative Spatial_GE_Feedback_Config & satellite key preservation
    bc_nz_keys = fieldnames(Spec_NZ.Bridge_Config);
    bc_fi_keys = fieldnames(Spec_FI.Bridge_Config);
    sat_bc_nz  = sort(bc_nz_keys(strncmp(bc_nz_keys, 'gpg_', 4) | strncmp(bc_nz_keys, 'pareto_', 7) | ...
                                 strncmp(bc_nz_keys, 'transit_', 8) | strcmp(bc_nz_keys, 'commute_workdays_per_wk')));
    sat_bc_fi  = sort(bc_fi_keys(strncmp(bc_fi_keys, 'gpg_', 4) | strncmp(bc_fi_keys, 'pareto_', 7) | ...
                                 strncmp(bc_fi_keys, 'transit_', 8) | strcmp(bc_fi_keys, 'commute_workdays_per_wk')));
    assert(numel(sat_bc_nz) >= 28 && isequal(sat_bc_nz, sat_bc_fi), ...
        'Wave A satellite Policy_Bridge_Config keys must match across NZ and FI.');
    assert(isequal(Spec_NZ.GE_Feedback.Keys, Spec_FI.GE_Feedback.Keys), ...
        'Spatial_GE_Feedback_Config key order must match across NZ and FI.');
    assert(isempty(intersect(bc_nz_keys, Spec_NZ.GE_Feedback.Keys)) && ...
           isempty(intersect(bc_fi_keys, Spec_FI.GE_Feedback.Keys)), ...
        'Spatial_GE_Feedback_Config keys must remain disjoint from Policy_Bridge_Config.');
    GEFB_NZ = Spec_NZ.GE_Feedback;
    GEFB_FI = Spec_FI.GE_Feedback;
    assert(GEFB_NZ.N_Params == 16 && GEFB_FI.N_Params == 16, 'Expected 16 Spatial_GE_Feedback_Config keys.');
    assert(~GEFB_NZ.Gate_Defaults.Enable_Transit250m_GE_Feedback && ...
           ~GEFB_NZ.Gate_Defaults.Enable_GenderGap_GE_Feedback && ...
           ~GEFB_NZ.Gate_Defaults.Enable_ParetoTaxBase_Audit, ...
        'All Wave B Spatial GE feedback gates must default to false.');
    assert(isequaln(GEFB_NZ, Spec_G.GE_Feedback),    'GUiNZ GE_Feedback inheritance mismatch.');
    assert(isequaln(GEFB_FI, Spec_FI67.GE_Feedback), 'FI_Peruskoulu1967 GE_Feedback inheritance mismatch.');

    tmp_ge_yaml = [tempname(), '.yaml'];
    CleanupGE   = onCleanup(@() delete_if_exists(tmp_ge_yaml));
    bad_ge_txt  = strrep(fileread(Spec_NZ.YAML_Path), ...
        'key: "transit_ge_ebar_min_ratio", val: 0.550', ...
        'key: "transit_ge_ebar_min_ratio", val: 1.250');
    fid_ge = fopen(tmp_ge_yaml, 'w');
    fwrite(fid_ge, bad_ge_txt);
    fclose(fid_ge);
    threw_ge = false;
    try
        Load_Wellbeing_Projection_Spec(tmp_ge_yaml);
    catch ME_ge
        threw_ge = strcmp(ME_ge.identifier, 'IGWelfare:InvalidGEFeedbackSpec');
    end
    assert(threw_ge, 'Expected IGWelfare:InvalidGEFeedbackSpec on out-of-bounds ebar_min_ratio.');


    % Verify 6-profile (NZ x FI x SE) Spatial_GE_Feedback_Config parity & default-OFF gates
    all_twins = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987', 'FI_Peruskoulu1967', 'SE_SCB1987', 'SE_Grundskola1962'};
    for k_tw = 1:numel(all_twins)
        S_tw = Load_Wellbeing_Projection_Spec(all_twins{k_tw});
        assert(isfield(S_tw, 'GE_Feedback') && S_tw.GE_Feedback.N_Params == 16, ...
            sprintf('%s: expected 16 validated Spatial_GE_Feedback_Config keys.', all_twins{k_tw}));
        assert(~S_tw.GE_Feedback.Gate_Defaults.Enable_Transit250m_GE_Feedback && ...
               ~S_tw.GE_Feedback.Gate_Defaults.Enable_GenderGap_GE_Feedback && ...
               ~S_tw.GE_Feedback.Gate_Defaults.Enable_ParetoTaxBase_Audit, ...
            sprintf('%s: expected default-OFF Spatial GE feedback gates.', all_twins{k_tw}));
    end

    fprintf('[PASS] test_wellbeing_satellite_spec: 3 satellites, 0-ULP NZ/FI scales, <1e-14 rollup, and Pareto alpha verified.\n');
end

function delete_if_exists(p)
    if isfile(p)
        delete(p);
    end
end
