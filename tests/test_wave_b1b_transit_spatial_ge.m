function test_wave_b1b_transit_spatial_ge()
% TEST_WAVE_B1B_TRANSIT_SPATIAL_GE Verifies 0-ULP OFF-parity, zero-magic-number literal
% audit, Hirano-Toda accessible-land Q moderation, L_rel/K_pub_rel lift, and Two-Key MIT
% pre-unlock causality for Opts.Enable_Transit250m_GE_Feedback across NZ and FI twins.

    % 1. Automated comment-stripped float-literal audit on new adapter
    audit_no_magic_floats('src/ledgers/Resolve_Transit250m_Spatial_GE_Feedback.m');

    twins = {'NZ_Dunedin1972', 'FI_FBC1987'};
    for p = 1:numel(twins)
        pid = twins{p};
        P0  = Configure_Model_Params(struct('Profile_ID', pid));
        RPS = Default_Reform_Phase_Specs(P0, true);

        % Stationary GE Loop: 0-ULP parity when omitted vs Enable_Transit250m_GE_Feedback = false
        GE_Def = Solve_Spatial_GE_Loop(P0, RPS(2), struct('PhaseIdx', 2));
        GE_Off = Solve_Spatial_GE_Loop(P0, RPS(2), struct('PhaseIdx', 2, 'Enable_Transit250m_GE_Feedback', false));
        GE_On  = Solve_Spatial_GE_Loop(P0, RPS(2), struct('PhaseIdx', 2, 'Enable_Transit250m_GE_Feedback', true));

        assert(isequal(GE_Def.w_mult_vec, GE_Off.w_mult_vec) && isequal(GE_Def.Q_mult_vec, GE_Off.Q_mult_vec), ...
            sprintf('%s: 0-ULP OFF parity violated in Solve_Spatial_GE_Loop.', pid));
        assert(GE_On.Q_mult_vec(end) < GE_Off.Q_mult_vec(end), ...
            sprintf('%s: Primate 250m transit land-supply expansion must cool Q_mult.', pid));

        % Dynamic Spatial GE Transition (2026-2086, Two-Key MIT branch at +18 yrs)
        dt      = double(P0.dt);
        yrs     = (0:dt:60)';
        T_pts   = numel(yrs);
        sp_ss1  = repmat(struct('Code', 'SS1_Trans', 's_SS1', 0.0, 's_SS2', 0.0, 't_yr_start', 0.0, 'SS2_Launch_Yr', 18.0), 1, T_pts);
        sp_ss12 = sp_ss1;
        for t = 1:T_pts
            s1 = min(1.0, yrs(t) / 9.0);
            s2 = max(0.0, min(1.0, (yrs(t) - 18.0) / 12.0));
            sp_ss1(t).s_SS1      = s1;
            sp_ss1(t).t_yr_start = yrs(t);
            sp_ss12(t).s_SS1      = s1;
            sp_ss12(t).s_SS2      = s2;
            sp_ss12(t).t_yr_start = yrs(t);
            if s2 > 0.0, sp_ss12(t).Code = 'SS2_Trans'; end
        end

        Dyn_Def = Solve_Spatial_GE_Transition(P0, sp_ss12, struct('Anticipate_SS2', false));
        Dyn_Off = Solve_Spatial_GE_Transition(P0, sp_ss12, struct('Anticipate_SS2', false, 'Enable_Transit250m_GE_Feedback', false));
        Dyn_SS1 = Solve_Spatial_GE_Transition(P0, sp_ss1,  struct('Anticipate_SS2', false, 'Enable_Transit250m_GE_Feedback', true));
        Dyn_On  = Solve_Spatial_GE_Transition(P0, sp_ss12, struct('Anticipate_SS2', false, 'Enable_Transit250m_GE_Feedback', true));

        assert(isequal(Dyn_Def.w_mult_TxN, Dyn_Off.w_mult_TxN) && ...
               isequal(Dyn_Def.Q_mult_TxN, Dyn_Off.Q_mult_TxN) && ...
               isequal(Dyn_Def.zh_eq_share_TxN, Dyn_Off.zh_eq_share_TxN), ...
            sprintf('%s: 0-ULP OFF parity violated in Solve_Spatial_GE_Transition.', pid));

        % Terminal Euler consistency, Two-Key MIT pre-unlock causality, & physical signs
        assert(max(abs(Dyn_On.Q_mult_TxN(end, :) - Dyn_On.Q_stat_TxN(end, :))) < 1e-14, ...
            sprintf('%s: Hirano-Toda terminal endpoint mismatch.', pid));
        tb  = Dyn_On.SS2_BranchIdx;
        pre = 1:(tb - 1);
        assert(max(max(abs(Dyn_On.Q_mult_TxN(pre, :) - Dyn_SS1.Q_mult_TxN(pre, :)))) == 0.0 && ...
               max(max(abs(Dyn_On.w_mult_TxN(pre, :) - Dyn_SS1.w_mult_TxN(pre, :)))) == 0.0, ...
            sprintf('%s: Two-Key MIT pre-unlock 0.00e+00 causality violated under Transit GE feedback.', pid));

        assert(Dyn_On.Q_mult_TxN(end, end) < Dyn_Off.Q_mult_TxN(end, end), ...
            sprintf('%s: Terminal primate Q_mult must moderate under Transit GE feedback.', pid));
        assert(all(Dyn_On.L_rel_eff_TxN(end, :) > 1.0) && all(Dyn_On.K_pub_rel_eff_TxN(end, :) > 1.0), ...
            sprintf('%s: Freed commute FTE and matching density must lift L_rel and K_pub_rel.', pid));
        assert(Dyn_On.Effective_Earn_Mult_TxN(end, end) > Dyn_Off.w_mult_TxN(end, end), ...
            sprintf('%s: Effective household earnings multiplier must rise under freed commute FTE.', pid));
        assert(all(Dyn_On.Transit250m_GE.Ebar_Mult_TxN(end, :) < 1.0) && ...
               Dyn_On.Transit250m_GE.Imported_Fuel_Mult_T(end) < 1.0, ...
            sprintf('%s: Transit GE feedback must compress ebar_energy and imported fuel exposure.', pid));
    end

    fprintf('[PASS] test_wave_b1b_transit_spatial_ge: 0-ULP OFF parity, literal audit, Q moderation, & MIT causality verified.\n');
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
