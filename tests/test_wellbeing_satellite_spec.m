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

    % Negative test in tempname(): tampering with satellite scale triggers InvalidSatelliteSpec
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

    fprintf('[PASS] test_wellbeing_satellite_spec: 3 satellites, 0-ULP NZ/FI scales, <1e-14 rollup, and Pareto alpha verified.\n');
end

function delete_if_exists(p)
    if isfile(p)
        delete(p);
    end
end
