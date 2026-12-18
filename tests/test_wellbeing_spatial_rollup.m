function test_wellbeing_spatial_rollup()
% TEST_WELLBEING_SPATIAL_ROLLUP Unit test for Wave 3 regional projection & conservation rollups.

    repo_root = fileparts(fileparts(mfilename('fullpath')));
    addpath(repo_root);
    setup_igw_paths;

    no_csv = struct('Write_CSV', false);

    % 1. SS0 regional baselines & exact population-weighted rollup to national SS0_Baseline
    [S0, ~] = Compute_Wellbeing_Spatial_Rollup('NZ_Dunedin1972', 'SS0_Baseline', no_csv);
    Spec   = S0.Spec;
    active = ~Spec.Tier_C_Mask;
    tier_c = Spec.Tier_C_Mask;

    y0_scale = max(1.0, abs(Spec.SS0_Baseline(active)));
    dy0_act  = S0.Delta_Y_8(active, :);
    assert(S0.SS0_National_MaxErr < 1e-14, 'SS0 spatial national relative rollup exceeded 1e-14.');
    assert(max(abs(S0.Y_8(active, 8) - Spec.SS0_Baseline(active)) ./ y0_scale) < 1e-14, ...
        'SS0_Baseline national column drifted from Spec.SS0_Baseline.');
    assert(max(abs(dy0_act(:))) < 1e-14, ...
        'SS0_Baseline spatial Delta_Y_8 must be zero (< 1e-14).');
    assert(all(all(isnan(S0.Y_8(tier_c, :)))), 'Tier C spatial cells must remain NaN.');

    % Verify realistic SS0 regional contrasts (RN=1, RS=2, Small=3, Large=4, Akl=5)
    idx_aff  = find(strcmp(Spec.ID, 'CITY_04'), 1); % Housing affordability (higher is better)
    idx_hard = find(strcmp(Spec.ID, 'ECON_03'), 1); % Child material hardship (lower is better)
    idx_watr = find(strcmp(Spec.ID, 'WATR_01'), 1); % Drinking-water quality (higher is better)
    idx_air  = find(strcmp(Spec.ID, 'AIR_01'), 1);  % Air-quality illness (lower is better)

    assert(S0.Y_8(idx_aff, 5) < S0.Y_8(idx_aff, 3) && S0.Y_8(idx_aff, 5) < S0.Y_8(idx_aff, 6), ...
        'Auckland SS0 housing affordability should be tighter than Small/Rural.');
    assert(S0.Y_8(idx_hard, 1) > S0.Y_8(idx_hard, 2) && S0.Y_8(idx_hard, 1) > S0.Y_8(idx_hard, 8), ...
        'Rural_North SS0 material hardship should exceed Rural_South and National.');
    assert(S0.Y_8(idx_watr, 1) < S0.Y_8(idx_watr, 5), ...
        'Rural_North SS0 Three Waters compliance should sit below Auckland.');
    assert(S0.Y_8(idx_air, 2) < S0.Y_8(idx_air, 5), ...
        'Rural_South SS0 air-quality hospitalisations should sit below Auckland.');

    % 2. Functorial 1 -> 5 -> 4 -> 5 Rural split commutativity (< 1e-15)
    tmp_out = fullfile(tempname, 'output', 'NZ_Dunedin1972');
    mkdir(tmp_out);
    [S2, ~] = Compute_Wellbeing_Spatial_Rollup('NZ_Dunedin1972', 'SS2_Canonical', struct('Write_CSV', true, 'OutputDir', tmp_out));
    assert(max(abs(S2.DX_5_From_4(:) - S2.DX_5(:))) < 1e-15, ...
        '1 -> 5 -> 4 -> 5 Rural disaggregation commutativity failed.');

    % Arbitrary [28 x 4] input -> [28 x 5] -> [28 x 4] exact left-inverse conservation
    DX4_Test = [0.8 * Spec.Channel_SS2_Dir_28, 0.7 * Spec.Channel_SS2_Dir_28, ...
                0.9 * Spec.Channel_SS2_Dir_28, 1.1 * Spec.Channel_SS2_Dir_28];
    [S4, ~] = Compute_Wellbeing_Spatial_Rollup('NZ_Dunedin1972', DX4_Test, no_csv);
    assert(max(abs(S4.DX_4(:) - DX4_Test(:))) < 1e-15, ...
        '4 -> 5 -> 4 Rural split failed exact channel conservation.');
    assert(max(abs(S4.DX_5(:, 1) - S4.DX_5(:, 2))) > 0.05, ...
        '4 -> 5 Rural split failed to differentiate Rural_North and Rural_South.');

    % 3. Outcome-space conservation (0.60*RN + 0.40*RS == Rural; 0.16*Rural + 0.84*Urban == National)
    for cell_res = {S0, S2, S4}
        R = cell_res{1};
        assert(R.Err_Rural_Split < 1e-14, 'Rural_North + Rural_South != Rural.');
        assert(R.Err_Rural_Urban_Macro < 1e-14, 'Rural + Urban != National.');
        assert(R.Err_5to4_To_National < 1e-14, '5 -> 4 -> National conservation failed.');
    end

    % 4. Universal regional SS2 improvement & non-negativity across all 63 x 8 active cells
    imp_act = S2.Improved_8(active, :);
    assert(all(imp_act(:) == 1.0), ...
        'All 63 active indicators must improve across all 5 regions and 3 rollups under SS2.');
    m_id_pos = (Spec.Link_Code == 1) & active & (Spec.SS0_Baseline > 0.0);
    Y_pos    = S2.Y_8(m_id_pos, :);
    assert(all(Y_pos(:) > 0.0), 'Positive identity indicators must remain strictly positive across all regions.');

    % Verify key SS2 spatial incidence predictions: Rural_North leads drinking-water & hardship catch-up;
    % Auckland leads housing affordability relief.
    assert(S2.Delta_Y_8(idx_watr, 1) > S2.Delta_Y_8(idx_watr, 5), ...
        'Rural_North should achieve larger SS2 drinking-water compliance lift than Auckland.');
    assert(S2.Delta_Y_8(idx_hard, 1) < S2.Delta_Y_8(idx_hard, 8), ...
        'Rural_North should achieve deeper SS2 child hardship reduction than National average.');
    assert(S2.Delta_Y_8(idx_aff, 5) > S2.Delta_Y_8(idx_aff, 6), ...
        'Auckland should achieve larger SS2 housing affordability gain than Rural.');

    % 5. Table 44B CSV export & NZ_GUiNZ2009 inheritance check
    assert(~isempty(strfind(S2.CSV_Path, [filesep, 'output', filesep])), 'CSV_Path must resolve under output/.');
    assert(isfile(S2.CSV_Path), 'Table 44B regional CSV was not written.');
    csv_lines = regexp(strtrim(fileread(S2.CSV_Path)), '\r\n|\n|\r', 'split');
    assert(numel(csv_lines) == 77, 'Expected 1 header + 76 rows in Table 44B CSV.');
    rmdir(fileparts(fileparts(tmp_out)), 's');

    [S_GUiNZ, ~] = Compute_Wellbeing_Spatial_Rollup('NZ_GUiNZ2009', 'SS2_Canonical', no_csv);
    Y2_act = S2.Y_8(active, :);
    YG_act = S_GUiNZ.Y_8(active, :);
    assert(max(abs(YG_act(:) - Y2_act(:))) < 1e-15, 'NZ_GUiNZ2009 spatial inheritance parity failed.');

    fprintf('[PASS] test_wellbeing_spatial_rollup: 4<->5 Rural split, 5->8 conservation (<1e-14), 504/504 SS2 gains, & Table 44B verified.\n');
end
