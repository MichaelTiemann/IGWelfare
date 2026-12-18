function test_wellbeing_projection_spec()
% TEST_WELLBEING_PROJECTION_SPEC Unit test for Wave 1 wellbeing YAML & loader.

    repo_root = fileparts(fileparts(mfilename('fullpath')));
    addpath(repo_root);
    setup_igw_paths;

    % 1. Direct load on NZ_Dunedin1972
    Spec = Load_Wellbeing_Projection_Spec('NZ_Dunedin1972');
    assert(strcmp(Spec.Schema_Version, '1.0'), 'Schema_Version mismatch.');
    assert(strcmp(Spec.Framework, 'Nga_Tutohu_Aotearoa_76'), 'Framework mismatch.');
    assert(strcmp(Spec.Requested_Profile_ID, 'NZ_Dunedin1972'), 'Requested_Profile_ID mismatch.');
    assert(strcmp(Spec.Resolved_Profile_ID, 'NZ_Dunedin1972'), 'Resolved_Profile_ID mismatch.');

    % 2. Exact indicator, domain, tier, and (No Data) counts
    assert(Spec.N_Channels == 28, 'Expected 28 canonical channels.');
    assert(Spec.N_Indicators == 76, 'Expected 76 Nga Tutohu Aotearoa indicators.');
    assert(numel(unique(Spec.Domain)) == 18, 'Expected 18 distinct wellbeing domains.');
    assert(sum(Spec.Tier_A_Mask) == 30, 'Expected 30 Tier A indicators.');
    assert(sum(Spec.Tier_B_Mask) == 33, 'Expected 33 Tier B indicators.');
    assert(sum(Spec.Tier_C_Mask) == 13, 'Expected 13 Tier C nullspace indicators.');

    no_data_mask = ~Spec.StatsNZ_HasData;
    assert(sum(no_data_mask) == 16, 'Expected 16 Stats NZ (No Data) indicators.');
    assert(sum(no_data_mask & Spec.Tier_A_Mask) == 5, 'Expected 5 (No Data) indicators in Tier A.');
    assert(sum(no_data_mask & Spec.Tier_B_Mask) == 4, 'Expected 4 (No Data) indicators in Tier B.');
    assert(sum(no_data_mask & Spec.Tier_C_Mask) == 7, 'Expected 7 (No Data) indicators in Tier C.');

    % 3. Matrix shape, active channel coverage, and nullspace zero-loading guard
    assert(isequal(size(Spec.P_Loadings), [76, 28]), 'P_Loadings must be [76 x 28].');
    assert(all(any(Spec.P_Loadings ~= 0, 1)), 'Every one of the 28 channels must be active.');
    assert(all(isnan(Spec.SS0_Baseline(Spec.Tier_C_Mask))), 'Tier C baselines must be NaN.');
    assert(all(all(Spec.P_Loadings(Spec.Tier_C_Mask, :) == 0)), 'Tier C loadings must be zero.');

    % 4. Directional coherence under canonical SS2 improvement vector
    active = ~Spec.Tier_C_Mask;
    eta_delta_ss2 = Spec.P_Loadings(active, :) * Spec.Channel_SS2_Dir_28;
    assert(all((eta_delta_ss2 > 0) == Spec.Higher_Is_Better(active)), ...
        'SS2 directional perturbation must move all 63 active indicators toward improvement.');

    % 5. Inherits_From resolution for NZ_GUiNZ2009 -> NZ_Dunedin1972 (0-ULP parity)
    Spec_GUiNZ = Load_Wellbeing_Projection_Spec('NZ_GUiNZ2009');
    assert(strcmp(Spec_GUiNZ.Requested_Profile_ID, 'NZ_GUiNZ2009'), 'GUiNZ Requested_Profile_ID mismatch.');
    assert(strcmp(Spec_GUiNZ.Resolved_Profile_ID, 'NZ_Dunedin1972'), 'GUiNZ should inherit NZ_Dunedin1972.');
    assert(isequal(Spec.P_Loadings, Spec_GUiNZ.P_Loadings), '0-ULP P_Loadings parity failed on GUiNZ.');

    % 6. Out-of-sample FI_FBC1987 / FI_Peruskoulu1967 twin parity & fail-fast check on unknown profile
    Spec_FI = Load_Wellbeing_Projection_Spec('FI_FBC1987');
    assert(strcmp(Spec_FI.Country_Code, 'FI'), 'Expected Country_Code == FI for FI_FBC1987.');
    assert(strcmp(Spec_FI.Spatial.Regions_5{5}, 'Helsinki'), 'Expected Helsinki as 5th Finnish region.');
    assert(isequal(Spec.P_Loadings, Spec_FI.P_Loadings), '0-ULP frozen P_Loadings parity failed on FI_FBC1987.');

    Spec_FI67 = Load_Wellbeing_Projection_Spec('FI_Peruskoulu1967');
    assert(strcmp(Spec_FI67.Resolved_Profile_ID, 'FI_FBC1987'), 'FI_Peruskoulu1967 should resolve to FI_FBC1987.');
    assert(isequal(Spec.P_Loadings, Spec_FI67.P_Loadings), '0-ULP P_Loadings parity failed on FI_Peruskoulu1967.');

    threw_missing = false;
    try
        Load_Wellbeing_Projection_Spec('XX_Unconfigured_Profile_Stub');
    catch ME
        threw_missing = ~isempty(strfind(ME.identifier, 'MissingProfileYAML')) || ...
                        ~isempty(strfind(ME.identifier, 'MissingWellbeingSpec')); %#ok<STREMP>
    end
    assert(threw_missing, 'Expected fail-fast MissingProfileYAML/MissingWellbeingSpec on unconfigured profile.');

    fprintf('[PASS] test_wellbeing_projection_spec: 76x28 schema, 30/33/13 tiers, 16 No-Data flags, and Inherits_From verified.\n');
end
