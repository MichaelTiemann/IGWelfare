function test_wellbeing_projection_ledger()
% TEST_WELLBEING_PROJECTION_LEDGER Unit test for Wave 2 wellbeing projection operator.

    repo_root = fileparts(fileparts(mfilename('fullpath')));
    addpath(repo_root);
    setup_igw_paths;

    no_csv = struct('Write_CSV', false);

    % 1. SS0 zero-perturbation round-trip invariance & Tier C NaN mask
    [Res0, Tbl0] = Compute_Wellbeing_Projection_Ledger('NZ_Dunedin1972', [], 'SS0_Baseline', no_csv);
    active = ~Res0.Spec.Tier_C_Mask;
    tier_c = Res0.Spec.Tier_C_Mask;

    assert(Res0.SS0_RoundTrip_MaxErr < 1e-12, 'SS0 round-trip error exceeded 1e-12.');
    assert(max(abs(Tbl0.Delta(active))) < 1e-12, 'Active SS0 Delta must be < 1e-12.');
    assert(all(isnan(Tbl0.Target_Projected(tier_c))), 'Tier C projections must remain NaN.');
    assert(all(isnan(Tbl0.Delta(tier_c))), 'Tier C deltas must remain NaN.');
    assert(Res0.N_Active == 63 && Res0.N_Nullspace == 13, 'Expected 63 active and 13 nullspace indicators.');
    assert(Res0.N_NoData_Illuminated == 9, 'Expected 9 Stats NZ (No Data) indicators illuminated across Tiers A+B.');

    % 2. Multi-column [28 x 3] trajectory (SS0, SS1, SS2) & link-domain bounds under +/-5 sigma stress
    tmp_out = fullfile(tempname, 'output', 'NZ_Dunedin1972');
    mkdir(tmp_out);
    [Res2, Tbl2] = Compute_Wellbeing_Projection_Ledger('NZ_Dunedin1972', [], 'SS2_Canonical', struct('Write_CSV', true, 'OutputDir', tmp_out));
    dx_ss2 = Res2.dx_tilde;
    DX_Mat = [zeros(28, 1), 0.55 * dx_ss2, dx_ss2, 5.0 * ones(28, 1), -5.0 * ones(28, 1)];
    [ResM, ~] = Compute_Wellbeing_Projection_Ledger('NZ_Dunedin1972', [], DX_Mat, no_csv);

    assert(isequal(size(ResM.Y_Target), [76, 5]), 'Expected [76 x 5] multi-column Y_Target.');
    m_lg  = (ResM.Spec.Link_Code == 2) & active;
    m_s10 = (ResM.Spec.Link_Code == 3) & active;
    Y_lg  = ResM.Y_Target(m_lg, :);
    Y_s10 = ResM.Y_Target(m_s10, :);
    assert(all(Y_lg(:) > 0.0 & Y_lg(:) < 1.0), 'Logit projections violated (0, 1) bounds.');
    assert(all(Y_s10(:) > 0.0 & Y_s10(:) < 10.0), 'Scale10 projections violated (0, 10) bounds.');

    % 3. Monotonic SS0 -> SS1 -> SS2 improvement across all 63 active indicators
    assert(Res2.N_Improved == 63, 'All 63 active indicators should improve under SS2_Canonical.');
    hib = ResM.Spec.Higher_Is_Better(active);
    y_c1 = ResM.Y_Target(active, 1);
    y_c2 = ResM.Y_Target(active, 2);
    y_c3 = ResM.Y_Target(active, 3);
    assert(all((hib & (y_c3 > y_c2) & (y_c2 > y_c1)) | (~hib & (y_c3 < y_c2) & (y_c2 < y_c1))), ...
        'Strict SS0 -> SS1 -> SS2 monotonicity failed.');

    % 4. Exact 5-plane additive link-space closure & anti-shadow-price plane orthogonality
    plane_sum = sum(Res2.Delta_Eta_By_Plane_76x5(active, :), 2);
    assert(max(abs(plane_sum - Res2.Delta_Eta(active, 1))) < 1e-14, ...
        '5-plane link-space decomposition failed exact additive closure.');

    % Perturbing a pure Nature channel (fossil_import_mult) must move AIR_01 while leaving ECON_03 untouched
    S_nature_only = struct('fossil_import_mult', -1.0);
    [~, Tbl_Nat] = Compute_Wellbeing_Projection_Ledger('NZ_Dunedin1972', [], S_nature_only, no_csv);
    idx_air  = find(strcmp(Tbl_Nat.ID, 'AIR_01'), 1);
    idx_econ = find(strcmp(Tbl_Nat.ID, 'ECON_03'), 1);
    assert(Tbl_Nat.Delta(idx_air) < -10.0, 'Nature perturbation failed to reduce air-quality illness.');
    assert(abs(Tbl_Nat.Delta(idx_econ)) < 1e-15, 'Nature perturbation leaked into pure Asset indicator ECON_03.');

    % 5. Anchor spot-checks on SS2_Canonical & CSV export integrity + NZ_GUiNZ2009 inheritance
    idx_clim = find(strcmp(Tbl2.ID, 'CLIM_01'), 1);
    idx_hard = find(strcmp(Tbl2.ID, 'ECON_03'), 1);
    assert(abs(Tbl2.Target_Projected(idx_clim) - 0.7625) < 0.01, 'CLIM_01 SS2 target drifted from Table 37 anchor.');
    assert(Tbl2.Target_Projected(idx_hard) > 0.015 && Tbl2.Target_Projected(idx_hard) < 0.025, ...
        'ECON_03 SS2 material hardship drifted outside [1.5%, 2.5%] harvest band.');

    assert(~isempty(strfind(Res2.CSV_Path, [filesep, 'output', filesep])), 'CSV_Path must resolve under output/.');
    assert(isfile(Res2.CSV_Path), 'Table 44 CSV was not written.');
    csv_txt   = fileread(Res2.CSV_Path);
    csv_lines = regexp(strtrim(csv_txt), '\r\n|\n|\r', 'split');
    assert(numel(csv_lines) == 77, 'Expected 1 header + 76 indicator rows in Table 44 CSV.');
    rmdir(fileparts(fileparts(tmp_out)), 's');

    [Res_GUiNZ, ~] = Compute_Wellbeing_Projection_Ledger('NZ_GUiNZ2009', [], 'SS2_Canonical', no_csv);
    assert(max(abs(Res_GUiNZ.Y_Target(active) - Res2.Y_Target(active))) < 1e-15, ...
        'NZ_GUiNZ2009 inherited projection parity check failed.');

    fprintf('[PASS] test_wellbeing_projection_ledger: SS0 <1e-12 invariance, 5-plane closure, bounds, & Table 44 CSV verified.\n');
end
