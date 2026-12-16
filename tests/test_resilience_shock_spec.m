function test_resilience_shock_spec()
%% WAVE R1 UNIT TEST: RESILIENCE & 7-SHOCK SCHEMA, INHERITANCE & ROLLUP PARITY
% File: tests/test_resilience_shock_spec.m

setup_igw_paths();

profiles = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987', 'FI_Peruskoulu1967'};

for kp = 1:numel(profiles)
    pid = profiles{kp};

    % Verify 0-ULP invariance of Load_Empirical_Profile and Load_Sectoral_Exergy_Spec:
    DS_before = Load_Empirical_Profile(pid);
    Ex_before = Load_Sectoral_Exergy_Spec(DS_before);

    RS = Load_Resilience_And_Shock_Spec(DS_before);

    DS_after  = Load_Empirical_Profile(pid);
    Ex_after  = Load_Sectoral_Exergy_Spec(DS_after);

    assert(strcmp(Ex_before.Digest, Ex_after.Digest), ...
        sprintf('Exergy digest drifted for %s.', pid));
    assert(isequaln(DS_before.Institutions, DS_after.Institutions), ...
        sprintf('DataSpec.Institutions drifted for %s.', pid));

    % Verify normalized multiplicative gate properties:
    assert(max(abs(RS.M_Gate_SS0_5 - 1.0)) < 1e-12, ...
        sprintf('M_Gate_SS0_5 must equal 1.0 for %s.', pid));
    assert(all(RS.M_Gate_SS1_5 < 1.0) && all(RS.M_Gate_SS2_5 < RS.M_Gate_SS1_5), ...
        sprintf('Slack gates must damp shocks monotonically SS0 -> SS1 -> SS2 for %s.', pid));

    % Verify cascade spectral radius and non-negative Leontief resolvent:
    assert(RS.Cascade_SpectralRadius > 0 && RS.Cascade_SpectralRadius < 0.80, ...
        sprintf('Unexpected cascade spectral radius %.4f for %s.', RS.Cascade_SpectralRadius, pid));
    assert(all(RS.Resolvent_SS0_7x7(:) >= -1e-12), ...
        sprintf('Resolvent_SS0_7x7 must be elementwise non-negative for %s.', pid));

    % Verify regional dimension and exact 5-to-4 Rural population-weighted rollup:
    assert(size(RS.Reg_Incidence_7xR, 1) == 7 && size(RS.Reg_Incidence_7xR, 2) == DS_before.N_reg, ...
        sprintf('Regional incidence dimension mismatch for %s.', pid));
    if DS_before.N_reg == 5
        r_n = DS_before.Energy_Grid_Overlay.Rural_North_Pop_Split;
        rural_rollup = r_n * RS.Reg_Incidence_7xR(:, 1) + (1.0 - r_n) * RS.Reg_Incidence_7xR(:, 2);
        assert(max(abs(rural_rollup - RS.Reg_Incidence_7x4(:, 1))) < 1e-13, ...
            sprintf('5-region Rural shock incidence failed exact rollup conservation for %s.', pid));
    end
end

% Verify inheritance digests match parent profiles:
RS_NZ_base  = Load_Resilience_And_Shock_Spec('NZ_Dunedin1972');
RS_NZ_child = Load_Resilience_And_Shock_Spec('NZ_GUiNZ2009');
RS_FI_base  = Load_Resilience_And_Shock_Spec('FI_FBC1987');
RS_FI_child = Load_Resilience_And_Shock_Spec('FI_Peruskoulu1967');

assert(strcmp(RS_NZ_base.Digest, RS_NZ_child.Digest), 'NZ_GUiNZ2009 must inherit NZ_Dunedin1972 resilience digest.');
assert(strcmp(RS_FI_base.Digest, RS_FI_child.Digest), 'FI_Peruskoulu1967 must inherit FI_FBC1987 resilience digest.');
assert(~strcmp(RS_NZ_base.Digest, RS_FI_base.Digest), 'NZ and FI resilience digests must be distinct.');

fprintf('[PASS] test_resilience_shock_spec: All 4 profiles, 5-slack gates, 7x7 cascades & 5-reg rollups verified.\n');
end
