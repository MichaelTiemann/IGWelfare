function test_wave_b2a_gendergap_spatial_ge()
% TEST_WAVE_B2A_GENDERGAP_SPATIAL_GE Verifies 0-ULP OFF parity, comment-stripped float
% literal audit, care-bandwidth L_rel lift, C25/C09 retention & S3 slack shifters,
% directional C25/C09 OPEX -> Crown debt -> r_sov_spread -> Hirano-Toda Q capitalization,
% and Two-Key MIT pre-unlock causality across NZ and FI twins.

    audit_no_magic_floats('src/ledgers/Resolve_GenderGap_Spatial_GE_Feedback.m');

    twins = {'NZ_Dunedin1972', 'FI_FBC1987'};
    for p = 1:numel(twins)
        pid = twins{p};
        P0  = Configure_Model_Params(struct('Profile_ID', pid));
        RPS = Default_Reform_Phase_Specs(P0, true);

        % 1. Stationary GE Loop: 0-ULP OFF parity & care L_rel lift
        GE_Def = Solve_Spatial_GE_Loop(P0, RPS(2), struct('PhaseIdx', 2));
        GE_Off = Solve_Spatial_GE_Loop(P0, RPS(2), struct('PhaseIdx', 2, 'Enable_GenderGap_GE_Feedback', false));
        GE_B2  = Solve_Spatial_GE_Loop(P0, RPS(2), struct('PhaseIdx', 2, 'Enable_GenderGap_GE_Feedback', true));

        assert(isequal(GE_Def.w_mult_vec, GE_Off.w_mult_vec) && isequal(GE_Def.Q_mult_vec, GE_Off.Q_mult_vec), ...
            sprintf('%s: 0-ULP OFF parity violated in Solve_Spatial_GE_Loop.', pid));
        assert(GE_B2.GenderGap_GE.Active && all(GE_B2.GenderGap_GE.L_rel_mult_TxN > 1.0), ...
            sprintf('%s: Care-penalty compression must lift female L_rel_mult.', pid));

        % 2. Dynamic Spatial GE Transition (2026-2086, Two-Key MIT branch at +18 yrs)
        dt      = double(P0.dt);
        yrs     = (0:dt:60)';
        T_pts   = numel(yrs);
        sp_ss1  = repmat(struct('Code', 'SS1_Trans', 's_SS1', 0.0, 's_SS2', 0.0, 't_yr_start', 0.0, 'SS2_Launch_Yr', 18.0), 1, T_pts);
        sp_ss12 = sp_ss1;
        for t = 1:T_pts
            s1 = min(1.0, yrs(t) / 9.0);
            s2 = max(0.0, min(1.0, (yrs(t) - 18.0) / 12.0));
            sp_ss1(t).s_SS1       = s1;
            sp_ss1(t).t_yr_start  = yrs(t);
            sp_ss12(t).s_SS1      = s1;
            sp_ss12(t).s_SS2      = s2;
            sp_ss12(t).t_yr_start = yrs(t);
            if s2 > 0.0, sp_ss12(t).Code = 'SS2_Trans'; end
        end

        Dyn_Def = Solve_Spatial_GE_Transition(P0, sp_ss12, struct('Anticipate_SS2', false));
        Dyn_Off = Solve_Spatial_GE_Transition(P0, sp_ss12, struct('Anticipate_SS2', false, 'Enable_GenderGap_GE_Feedback', false));
        Dyn_SS1 = Solve_Spatial_GE_Transition(P0, sp_ss1,  struct('Anticipate_SS2', false, 'Enable_GenderGap_GE_Feedback', true));
        Dyn_B2  = Solve_Spatial_GE_Transition(P0, sp_ss12, struct('Anticipate_SS2', false, 'Enable_GenderGap_GE_Feedback', true));
        Dyn_B12 = Solve_Spatial_GE_Transition(P0, sp_ss12, struct('Anticipate_SS2', false, ...
                      'Enable_Transit250m_GE_Feedback', true, 'Enable_GenderGap_GE_Feedback', true));

        assert(isequal(Dyn_Def.w_mult_TxN, Dyn_Off.w_mult_TxN) && ...
               isequal(Dyn_Def.Q_mult_TxN, Dyn_Off.Q_mult_TxN) && ...
               isequal(Dyn_Def.zh_eq_share_TxN, Dyn_Off.zh_eq_share_TxN), ...
            sprintf('%s: 0-ULP OFF parity violated in Solve_Spatial_GE_Transition.', pid));

        % Two-Key MIT pre-unlock causality (0.00e+00 diff for t < t_branch) & terminal Euler closure
        tb  = Dyn_B2.SS2_BranchIdx;
        pre = 1:(tb - 1);
        assert(max(max(abs(Dyn_B2.Q_mult_TxN(pre, :) - Dyn_SS1.Q_mult_TxN(pre, :)))) == 0.0 && ...
               max(max(abs(Dyn_B2.w_mult_TxN(pre, :) - Dyn_SS1.w_mult_TxN(pre, :)))) == 0.0, ...
            sprintf('%s: Two-Key MIT pre-unlock causality violated under GenderGap GE feedback.', pid));
        assert(max(abs(Dyn_B2.Q_mult_TxN(end, :) - Dyn_B2.Q_stat_TxN(end, :))) < 1e-14, ...
            sprintf('%s: Hirano-Toda terminal endpoint mismatch under GenderGap GE feedback.', pid));

        % Physical channel checks: care L_rel > 1, retention delta <= 0, S3 slack >= 0, net earnings lift
        G2 = Dyn_B2.GenderGap_GE;
        assert(all(G2.L_rel_mult_TxN(end, :) > 1.0), ...
            sprintf('%s: Terminal female care-bandwidth L_rel_mult must exceed 1.0.', pid));
        assert(all(G2.Emig_Rate_Delta_TxN(end, :) <= 0.0) && any(G2.Emig_Rate_Delta_TxN(end, :) < 0.0), ...
            sprintf('%s: Occupational/S3 parity must compress skilled emigration rate.', pid));
        assert(all(G2.S3_Slack_Add_TxN(end, :) >= 0.0) && any(G2.S3_Slack_Add_TxN(end, :) > 0.0), ...
            sprintf('%s: Occupational/S3 parity must expand S3 clinical/educator slack.', pid));
        assert(Dyn_B2.Effective_Earn_Mult_TxN(end, end) > Dyn_Off.w_mult_TxN(end, end), ...
            sprintf('%s: Medium-term female L_rel expansion must lift net household earnings.', pid));
        assert(all(Dyn_B12.L_rel_eff_TxN(end, :) > Dyn_B2.L_rel_eff_TxN(end, :)), ...
            sprintf('%s: Joint B1+B2 L_rel_eff_TxN must combine Transit and GenderGap labour-hour gains.', pid));
    end

    % 3. Directional C25/C09 OPEX -> Crown Debt -> r_sov_spread -> Hirano-Toda Q capitalization tests
    P_NZ = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972'));
    P_FI = Configure_Model_Params(struct('Profile_ID', 'FI_FBC1987'));
    yrs  = (0:double(P_NZ.dt):60)';
    T_p  = numel(yrs);
    sp_f = repmat(struct('Code', 'SS2_Trans', 's_SS1', 0.0, 's_SS2', 0.0, 't_yr_start', 0.0, 'SS2_Launch_Yr', 18.0), 1, T_p);
    for t = 1:T_p
        sp_f(t).s_SS1      = min(1.0, yrs(t) / 9.0);
        sp_f(t).s_SS2      = max(0.0, min(1.0, (yrs(t) - 18.0) / 12.0));
        sp_f(t).t_yr_start = yrs(t);
    end

    % (a) NZ clean compact (C73 pre-funded, u_C25=u_C09=0): zero phantom C25/C09 debt spread
    NZ_Clean = Solve_Spatial_GE_Transition(P_NZ, sp_f, struct('Anticipate_SS2', false, 'Enable_GenderGap_GE_Feedback', true));
    assert(max(abs(NZ_Clean.GenderGap_GE.r_sov_spread_add_T)) == 0.0, ...
        'NZ clean compact (u_C25=u_C09=0) must not incur phantom C25/C09 debt spread.');

    % (b) NZ explicit C25+C09 investment bundle (inverted_2026_road_not_taken): positive debt spread cools Day-0 Q
    NZ_Off_Inv = Solve_Spatial_GE_Transition(P_NZ, sp_f, struct('Anticipate_SS2', false));
    NZ_C25_Inv = Solve_Spatial_GE_Transition(P_NZ, sp_f, struct('Anticipate_SS2', false, ...
                     'Enable_GenderGap_GE_Feedback', true, ...
                     'SS1_Bundle', 'inverted_2026_road_not_taken', ...
                     'SS2_Bundle', 'inverted_2026_road_not_taken'));
    assert(max(NZ_C25_Inv.GenderGap_GE.r_sov_spread_add_T) > 0.0 && ...
           all(NZ_C25_Inv.Q_mult_TxN(1, :) < NZ_Off_Inv.Q_mult_TxN(1, :)), ...
        'Active NZ C25+C09 upfront OPEX must raise r_sov_spread and moderate Day-0 Hirano-Toda Q.');

    % (c) NZ austerity cut (-C25): directional polarity guard (0.00 investment OPEX on cuts)
    G_Cut = Resolve_GenderGap_Spatial_GE_Feedback(P_NZ, [0.0; 1.0], [0.0; 1.0], [0.0; 15.0], ...
                struct('Enable_GenderGap_GE_Feedback', true, 'SS1_Bundle', '-C25', 'SS2_Bundle', '-C25'));
    assert(all(G_Cut.OPEX_GDP_Flow_T == 0.0) && all(G_Cut.r_sov_spread_add_T == 0.0), ...
        'Austerity cut (-C25) must never trigger positive Pay Equity investment OPEX.');

    % (d) FI default SS2 (u_C25 = +0.592 in SS2): post-unlock r_sov_spread > 0 and pre-Anticipate Day-0 Q shift
    FI_Pre_Off = Solve_Spatial_GE_Transition(P_FI, sp_f, struct('Anticipate_SS2', true));
    FI_Pre_On  = Solve_Spatial_GE_Transition(P_FI, sp_f, struct('Anticipate_SS2', true, 'Enable_GenderGap_GE_Feedback', true));
    assert(max(FI_Pre_On.GenderGap_GE.r_sov_spread_add_T) > 0.0 && ...
           all(FI_Pre_On.Q_mult_TxN(1, :) < FI_Pre_Off.Q_mult_TxN(1, :)), ...
        'Finnish Sote C25 harmonization in SS2 must route r_sov_spread into Hirano-Toda Q capitalization.');

    fprintf('[PASS] test_wave_b2a_gendergap_spatial_ge: 0-ULP OFF parity, literal audit, directional OPEX->spread->Q, & MIT causality verified.\n');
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
