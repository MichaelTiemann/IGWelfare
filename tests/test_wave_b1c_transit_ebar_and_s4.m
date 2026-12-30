function test_wave_b1c_transit_ebar_and_s4()
% TEST_WAVE_B1C_TRANSIT_EBAR_AND_S4 Verifies 0-ULP OFF parity, literal audit, VFI Params
% ebar_energy compression (with unchanged [61, 7, 9, 7] grid sizes), positive SS1/SS2 CE%
% lift, H5 / Hormuz_Closure S4 imported-fuel relief, and UN-31 trajectory coupling.

    audit_no_magic_floats('src/ledgers/Apply_Transit250m_Household_Feedback.m');

    % 1. Household ebar_energy & SS1/SS2 CE% across NZ_Dunedin1972, NZ_GUiNZ2009, and FI_FBC1987
    twins = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987'};
    for p = 1:numel(twins)
        pid   = twins{p};
        P0    = Configure_Model_Params(struct('Profile_ID', pid));
        FB_0  = Apply_Transit250m_Household_Feedback(P0, struct('Enable_Transit250m_GE_Feedback', false));
        FB_On = Apply_Transit250m_Household_Feedback(P0, struct('Enable_Transit250m_GE_Feedback', true));

        assert(isequaln(FB_0.Params_SS1_Ebar, P0) && isequaln(FB_0.Params_SS2_Ebar, P0), ...
            sprintf('%s: 0-ULP Params invariance violated when Transit GE feedback is false.', pid));
        assert(FB_0.Delta_CE_SS1_Pct == 0.0 && FB_0.Delta_CE_SS2_Pct == 0.0, ...
            sprintf('%s: Expected 0.00e+00 CE%% delta when Transit GE feedback is false.', pid));

        % Every non-ebar_energy field and grid setting on Params remains 0-ULP untouched
        assert(isequaln(rmfield(P0, 'ebar_energy'), rmfield(FB_On.Params_SS1_Ebar, 'ebar_energy')) && ...
               isequaln(rmfield(P0, 'ebar_energy'), rmfield(FB_On.Params_SS2_Ebar, 'ebar_energy')), ...
            sprintf('%s: All non-ebar_energy Params fields and Bellman grid specs must remain 0-ULP identical.', pid));

        % Primate & Large-Metro ebar_energy compression + positive SS1 and SS2 CE% lift
        hk_pr = ['HH_', P0.Regions{end}];
        assert(FB_On.Params_SS1_Ebar.ebar_energy.(hk_pr) < P0.ebar_energy.(hk_pr) && ...
               FB_On.Params_SS2_Ebar.ebar_energy.(hk_pr) < FB_On.Params_SS1_Ebar.ebar_energy.(hk_pr), ...
            sprintf('%s: Primate ebar_energy must compress monotonically from SS0 -> SS1 -> SS2.', pid));
        assert(FB_On.Delta_CE_SS1_Pct > 0.0 && FB_On.Delta_CE_SS2_Pct > FB_On.Delta_CE_SS1_Pct, ...
            sprintf('%s: Closed-loop Transit GE + ebar compression must lift SS1 and SS2 CE%%.', pid));
    end

    % 2. H5 / Hormuz_Closure S4 imported-fuel exposure compression (Document 2R coupling)
    P_NZ   = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972'));
    DS_NZ  = Load_Empirical_Profile('NZ_Dunedin1972');
    ResSp  = Load_Resilience_And_Shock_Spec(DS_NZ);
    Hist_0 = Load_Historical_Shock_Events(DS_NZ);

    Chk_Def = Resolve_Live_Exergy_Chokepoint_Coupling(P_NZ, DS_NZ, ResSp, Hist_0, struct());
    Chk_Off = Resolve_Live_Exergy_Chokepoint_Coupling(P_NZ, DS_NZ, ResSp, Hist_0, ...
                  struct('Enable_Transit250m_GE_Feedback', false));
    Chk_On  = Resolve_Live_Exergy_Chokepoint_Coupling(P_NZ, DS_NZ, ResSp, Hist_0, ...
                  struct('Enable_Transit250m_GE_Feedback', true));

    assert(isequaln(rmfield(Chk_Def, 'Transit250m_Fuel_Mult_SS2'), rmfield(Chk_Off, 'Transit250m_Fuel_Mult_SS2')) && ...
           Chk_Def.CF_SS2_S4_Drawdown_Mult == Chk_Off.CF_SS2_S4_Drawdown_Mult, ...
        '0-ULP OFF parity violated in Resolve_Live_Exergy_Chokepoint_Coupling.');
    assert(Chk_On.Fossil_Import_Ratio_SS2 < Chk_Off.Fossil_Import_Ratio_SS2 && ...
           Chk_On.CF_SS2_S4_Drawdown_Mult < Chk_Off.CF_SS2_S4_Drawdown_Mult, ...
        '250m frequent-transit expansion must shrink H5/Hormuz imported-fuel exposure and S4 drawdown.');

    % 3. UN-31 Transition Trajectory: 0-ULP OFF parity, MIT pre-unlock causality, & <1e-14 conservation
    T_Def = Compute_UN31_Transition_Trajectory(P_NZ, struct('Write_CSV', false));
    T_Off = Compute_UN31_Transition_Trajectory(P_NZ, struct('Write_CSV', false, 'Enable_Transit250m_GE_Feedback', false));
    T_On  = Compute_UN31_Transition_Trajectory(P_NZ, struct('Write_CSV', false, 'Enable_Transit250m_GE_Feedback', true));

    assert(isequaln(T_Def.SS1_to_SS2_Ref.Y_Nat_31xT, T_Off.SS1_to_SS2_Ref.Y_Nat_31xT), ...
        '0-ULP OFF parity violated in Compute_UN31_Transition_Trajectory.');
    assert(T_On.Pre_Unlock_MaxDiff == 0.0 && T_On.Max_Plane_Closure_Err < 1e-14 && T_On.Max_Spatial_Rollup_Err < 1e-14, ...
        'UN-31 MIT pre-unlock causality or <1e-14 spatial conservation failed under Transit GE feedback.');
    assert(~isequaln(T_On.SS1_to_SS2_Ref.Y_Nat_31xT, T_Off.SS1_to_SS2_Ref.Y_Nat_31xT), ...
        'Enabling Transit250m GE feedback must shift dynamic UN-31 trajectories.');

    fprintf('[PASS] test_wave_b1c_transit_ebar_and_s4: ebar/CE%% lift, H5/Hormuz S4 relief, & UN-31 coupling verified.\n');
end

function audit_no_magic_floats(rel_path)
    lines = strsplit(fileread(rel_path), '\n');
    allowed = {'0', '0.0', '1', '1.0', '2', '2.0', '10', '10.0', '100', '100.0', ...
               '1e-6', '1e-9', '1e-12', '1e-13', '1e-14', '1e-15'};
    for i = 1:numel(lines)
        ln = regexprep(lines{i}, '%.*$', '');
        ln = regexprep(ln, '''[^'']*''', '');
        toks = regexp(ln, '(?<![A-Za-z0-9_])([0-9]+\.[0-9]+([eE][-+]?[0-9]+)?|[0-9]+[eE][-+]?[0-9]+)(?![A-Za-z0-9_])', 'match');
        for k = 1:numel(toks)
            assert(ismember(lower(toks{k}), allowed), ...
                sprintf('Unapproved float literal "%s" in %s line %d.', toks{k}, rel_path, i));
        end
    end
end
