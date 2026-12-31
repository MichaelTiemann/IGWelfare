function test_gendergap_retention_ce_and_un31()
% TEST_GENDERGAP_RETENTION_CE_AND_UN31 Verifies 0-ULP OFF parity, Emig_Rate_Path
% retention compression & S3 clinical slack in Compute_Spatial_Transition_Path,
% closed-loop GenderGap & Joint Satellite GE SS1/SS2 CE% shifts, and UN-31 MIT pre-unlock
% causality + <1e-14 spatial conservation.

    audit_no_magic_floats('src/ledgers/Apply_Transit250m_Household_Feedback.m');

    % 1. Spatial Transition Path: 0-ULP OFF parity, Emig_Rate_Path compression, & S3 slack
    twins = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987'};
    base_phases = {struct('Code', 'SS0'), struct('Code', 'SS1'), struct('Code', 'SS2')};

    for p = 1:numel(twins)
        pid   = twins{p};
        P0    = Configure_Model_Params(struct('Profile_ID', pid));
        Regs  = P0.Regions;
        N_reg = numel(Regs);

        % Hermetic [6 x N_reg] stage anchor matching test_compute_spatial_transition_ge.m
        GE1_a = Solve_Spatial_GE_Loop(P0, struct('Code', 'SS1'), struct('PhaseIdx', 1));
        GE2_a = Solve_Spatial_GE_Loop(P0, struct('Code', 'SS2'), struct('PhaseIdx', 2));
        pe1   = 8.40 + 0.60 * (1:N_reg);
        ge1   = pe1  + 18.0 * (GE1_a.w_mult_vec - 1.0) + 6.0 * (1.0 - GE1_a.Q_mult_vec);
        ig1   = ge1  + 4.10;
        pe2   = pe1  + 2.20;
        ge2   = pe2  + 18.0 * (GE2_a.w_mult_vec - 1.0) + 6.0 * (1.0 - GE2_a.Q_mult_vec) + 2.40;
        ig2   = ge2  + 4.60;
        t1_t  = array2table([pe1; ge1; ig1; pe2; ge2; ig2], 'VariableNames', Regs);
        wr_t  = struct();

        opts_def = struct('T_phase2_yr', 18, 'Phase2_Announcement_Mode', 'Unannounced_MIT', ...
                          'Phases', {base_phases});
        opts_off = opts_def;
        opts_off.Enable_Transit250m_GE_Feedback = false;
        opts_off.Enable_GenderGap_GE_Feedback   = false;

        opts_b2  = opts_def;
        opts_b2.Enable_GenderGap_GE_Feedback    = true;

        Tr_Def = Compute_Spatial_Transition_Path(P0, wr_t, t1_t, opts_def);
        Tr_Off = Compute_Spatial_Transition_Path(P0, wr_t, t1_t, opts_off);
        Tr_B2  = Compute_Spatial_Transition_Path(P0, wr_t, t1_t, opts_b2);

        assert(isequal(Tr_Def.Emig_Rate_Path, Tr_Off.Emig_Rate_Path) && ...
               isequal(Tr_Def.Q_path, Tr_Off.Q_path) && ...
               isequal(Tr_Def.w_mult_path, Tr_Off.w_mult_path), ...
            sprintf('%s: 0-ULP OFF parity violated in Compute_Spatial_Transition_Path.', pid));

        assert(all(Tr_B2.Emig_Rate_Path(end, :) <= Tr_Off.Emig_Rate_Path(end, :)) && ...
               any(Tr_B2.Emig_Rate_Path(end, :) <  Tr_Off.Emig_Rate_Path(end, :)), ...
            sprintf('%s: Sector 4A retention feedback must compress skilled Emig_Rate_Path.', pid));
        assert(all(Tr_B2.Spatial_GE.S3_Slack_Add_Path(end, :) >= 0.0) && ...
               any(Tr_B2.Spatial_GE.S3_Slack_Add_Path(end, :) >  0.0), ...
            sprintf('%s: Occupational/S3 parity must lift S3_Slack_Add_Path.', pid));

        % 2. Closed-loop Surrogate CE%: OFF vs Transit250m vs GenderGap vs Joint Satellite GE
        FB_0   = Apply_Transit250m_Household_Feedback(P0, struct());
        FB_B1  = Apply_Transit250m_Household_Feedback(P0, struct('Enable_Transit250m_GE_Feedback', true));
        FB_B2  = Apply_Transit250m_Household_Feedback(P0, struct('Enable_GenderGap_GE_Feedback',   true));
        FB_B12 = Apply_Transit250m_Household_Feedback(P0, struct( ...
                     'Enable_Transit250m_GE_Feedback', true, 'Enable_GenderGap_GE_Feedback', true));

        assert(FB_0.Delta_CE_SS1_Pct == 0.0 && FB_0.Delta_CE_SS2_Pct == 0.0, ...
            sprintf('%s: Expected 0.00e+00 CE%% delta when both satellite GE gates are false.', pid));
        assert(isequaln(FB_B2.Params_SS2_Ebar, P0), ...
            sprintf('%s: GenderGap-only gate must leave Params.ebar_energy 0-ULP untouched.', pid));
        assert(FB_B2.Delta_CE_SS2_Pct > 0.0 && FB_B12.Delta_CE_SS2_Pct > FB_B1.Delta_CE_SS2_Pct, ...
            sprintf('%s: Care-bandwidth L_rel + retention must yield positive SS2 CE%% lift and superpose cleanly with Transit250m.', pid));
    end

    % 3. UN-31 Transition Trajectory under GenderGap & Joint Satellite GE (NZ and FI)
    un_twins = {'NZ_Dunedin1972', 'FI_FBC1987'};
    for p = 1:numel(un_twins)
        pid = un_twins{p};
        P0  = Configure_Model_Params(struct('Profile_ID', pid));

        U_Def = Compute_UN31_Transition_Trajectory(P0, struct('Write_CSV', false));
        U_Off = Compute_UN31_Transition_Trajectory(P0, struct('Write_CSV', false, ...
                    'Enable_Transit250m_GE_Feedback', false, 'Enable_GenderGap_GE_Feedback', false));
        U_B12 = Compute_UN31_Transition_Trajectory(P0, struct('Write_CSV', false, ...
                    'Enable_Transit250m_GE_Feedback', true,  'Enable_GenderGap_GE_Feedback', true));

        assert(isequaln(U_Def.SS1_to_SS2_Ref.Y_Nat_31xT, U_Off.SS1_to_SS2_Ref.Y_Nat_31xT), ...
            sprintf('%s: 0-ULP OFF parity violated in Compute_UN31_Transition_Trajectory.', pid));
        assert(U_B12.Pre_Unlock_MaxDiff == 0.0 && ...
               U_B12.Max_Plane_Closure_Err < 1e-14 && ...
               U_B12.Max_Spatial_Rollup_Err < 1e-14, ...
            sprintf('%s: UN-31 MIT causality or <1e-14 conservation failed under Joint Satellite GE.', pid));
        assert(~isequaln(U_B12.SS1_to_SS2_Ref.Y_Nat_31xT, U_Off.SS1_to_SS2_Ref.Y_Nat_31xT), ...
            sprintf('%s: Joint Satellite GE feedback must shift dynamic UN-31 trajectories.', pid));
    end

    fprintf('[PASS] test_gendergap_retention_ce_and_un31: Emig_Rate_Path, S3 slack, Joint Satellite GE CE%%, & UN-31 verified.\n');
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
