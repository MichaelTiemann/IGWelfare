function test_un31_projection_spec()
% TEST_UN31_PROJECTION_SPEC Verifies the 31-indicator UN Counting What Counts schema,
% 0-ULP NZ/FI frozen loadings, dynamic satellite Tier B <-> Tier C (NaN) collapse,
% <1e-14 5->8 regional SS0 conservation, float-literal hygiene, and ker(H) guards.

    % 1. Automated zero-magic-number float literal audit on Load_UN31_Projection_Spec.m
    allowed_floats = {'0.0', '1.0', '10.0', '1e-9', '1e-12', '1e-14', '1e-15'};
    src_path = which('Load_UN31_Projection_Spec');
    assert(~isempty(src_path), 'Could not locate Load_UN31_Projection_Spec.m on path.');
    src_lines = regexp(fileread(src_path), '\r\n|\n|\r', 'split');
    for ln = 1:numel(src_lines)
        code_ln = regexprep(src_lines{ln}, '''[^'']*''', '');
        code_ln = regexprep(code_ln, '%.*$', '');
        toks    = regexp(code_ln, '(\d+\.\d*(?:[eE][+-]?\d+)?|\d+[eE][+-]?\d+)', 'match');
        for k = 1:numel(toks)
            assert(ismember(lower(toks{k}), allowed_floats), ...
                sprintf('Unapproved float literal "%s" at line %d of Load_UN31_Projection_Spec.m.', toks{k}, ln));
        end
    end

    % 2. Default satellite-enabled load across NZ & FI twins (18 Tier A / 10 Tier B / 3 Tier C)
    UN_NZ   = Load_UN31_Projection_Spec('NZ_Dunedin1972');
    UN_G    = Load_UN31_Projection_Spec('NZ_GUiNZ2009');
    UN_FI   = Load_UN31_Projection_Spec('FI_FBC1987');
    UN_FI67 = Load_UN31_Projection_Spec('FI_Peruskoulu1967');

    assert(strcmp(UN_NZ.Framework, 'UN_Counting_What_Counts_31'), 'Framework mismatch.');
    assert(UN_NZ.N_Indicators == 31 && UN_NZ.N_Channels_Aug == 31, 'Expected 31x31 UN operator.');
    assert(isequal(UN_NZ.Pillar_Counts_4, [5; 14; 6; 6]), 'Expected [5; 14; 6; 6] UN pillar split.');
    assert(sum(UN_NZ.Tier_A_Mask) == 18 && sum(UN_NZ.Tier_B_Mask) == 10 && sum(UN_NZ.Tier_C_Mask) == 3, ...
        'Expected 18/10/3 Tier A/B/C split when satellites are enabled.');
    assert(all(any(UN_NZ.P_Loadings ~= 0.0, 1)), 'All 31 (28 core + 3 satellite) channels must be active.');

    % 3. 0-ULP frozen P_Loadings parity & <1e-14 spatial conservation across twins
    assert(isequal(UN_NZ.P_Loadings, UN_FI.P_Loadings), '0-ULP frozen UN-31 P_Loadings failed on FI.');
    assert(isequal(UN_NZ.P_Loadings, UN_G.P_Loadings) && isequal(UN_FI.P_Loadings, UN_FI67.P_Loadings), ...
        '0-ULP UN-31 inheritance parity failed.');
    assert(UN_NZ.Spatial.SS0_Rollup_MaxErr < 1e-14 && UN_FI.Spatial.SS0_Rollup_MaxErr < 1e-14, ...
        'UN-31 5->8 spatial SS0 rollup exceeded 1e-14.');
    assert(sum(UN_FI.Official_HasData) > sum(UN_NZ.Official_HasData), ...
        'Finnish official register density on UN-31 must exceed NZ.');

    % 4. Monotonic improvement of all 28 active UN indicators under SS1 & SS2 canonical vectors
    act = ~UN_NZ.Tier_C_Mask;
    d_eta_ss1 = UN_NZ.P_Loadings(act, :) * UN_NZ.SS1_Canonical_DX_31;
    d_eta_ss2 = UN_NZ.P_Loadings(act, :) * UN_NZ.SS2_Canonical_DX_31;
    assert(all((d_eta_ss1 > 0.0) == UN_NZ.Higher_Is_Better(act)) && ...
           all((d_eta_ss2 > 0.0) == UN_NZ.Higher_Is_Better(act)), ...
        'All 28 active UN-31 indicators must move toward improvement under SS1 and SS2.');

    % 5. Dynamic collapse when satellites are disabled -> 18 Tier A / 7 Tier B / 6 Tier C (NaN)
    UN_NoSat = Load_UN31_Projection_Spec('NZ_Dunedin1972', struct('Enable_Satellites', false));
    assert(sum(UN_NoSat.Tier_A_Mask) == 18 && sum(UN_NoSat.Tier_B_Mask) == 7 && sum(UN_NoSat.Tier_C_Mask) == 6, ...
        'Expected 18/7/6 Tier A/B/C split when satellites are disabled.');
    assert(all(isnan(UN_NoSat.SS0_Baseline(UN_NoSat.Tier_C_Mask))) && ...
           all(all(UN_NoSat.P_Loadings(UN_NoSat.Tier_C_Mask, :) == 0.0)) && ...
           all(all(isnan(UN_NoSat.Spatial.Y_SS0_8(UN_NoSat.Tier_C_Mask, :)))), ...
        'Disabled satellite UN-31 rows must collapse strictly to ker(H) = NaN.');

    % 6. Negative test in tempname(): sneaking a baseline onto UN_FP_02 raises ShadowPriceViolation
    tmp_yaml = [tempname(), '.yaml'];
    Cleanup  = onCleanup(@() delete_if_exists(tmp_yaml));
    bad_txt  = strrep(fileread(UN_NZ.YAML_Path), 'id: "UN_FP_02"', 'id: "UN_FP_02_BAD"');
    bad_txt  = strrep(bad_txt, ...
        'tau_clock_yr: 0, nz_ss0: null, fi_ss0: null, nz_has_data: true, fi_has_data: true}', ...
        'tau_clock_yr: 0, nz_ss0: 0.15, fi_ss0: null, nz_has_data: true, fi_has_data: true}');
    fid = fopen(tmp_yaml, 'w');
    fwrite(fid, bad_txt);
    fclose(fid);
    threw_shadow = false;
    try
        Load_UN31_Projection_Spec('NZ_Dunedin1972', struct('YAML_Path', tmp_yaml));
    catch ME
        threw_shadow = strcmp(ME.identifier, 'IGWelfare:ShadowPriceViolation');
    end
    assert(threw_shadow, 'Expected IGWelfare:ShadowPriceViolation when tampering with permanent ker(H) row.');

    fprintf('[PASS] test_un31_projection_spec: 31x31 UN schema, 18/10/3 <-> 18/7/6 tiers, <1e-14 rollup, and ker(H) verified.\n');
end

function delete_if_exists(p)
    if isfile(p)
        delete(p);
    end
end
