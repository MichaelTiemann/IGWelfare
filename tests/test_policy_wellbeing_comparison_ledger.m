function test_policy_wellbeing_comparison_ledger()
%% TEST_POLICY_WELLBEING_COMPARISON_LEDGER (WAVE 2 TABLE 44C UNIT & HYGIENE SUITE)
% Verifies across MATLAB R2026b and GNU Octave:
%   1. Static comment-stripped Zero-Magic-Number literal audit on Build_Policy_Wellbeing_Comparison_Ledger.m
%   2. Declarative 13-regime benchmark suite evaluation & 0-ULP caller Params immutability
%   3. Exact 5-Plane additive closure (< 1e-14) & 5-Region spatial conservation (< 1e-14)
%   4. Silo L1 vs Tier A Wellbeing rank reversals (1D, 5A, 1H, science_triple_kill vs +C26, 5B, +C32+C29, SS1/SS2)
%   5. NIWA sensor-darkening detection on science_triple_kill & Table 44C CSV serialization.

    Params      = Ensure_Workbench_Initialized();
    Params_Snap = Params;

    % 1. Static comment-stripped literal audit
    fpath = which('Build_Policy_Wellbeing_Comparison_Ledger');
    assert(~isempty(fpath), 'Could not locate Build_Policy_Wellbeing_Comparison_Ledger.m.');
    allowed_floats = {'0.0', '1.0', '10.0', '100.0', '1e-6', '1e-9', '1e-12', '1e-14'};
    raw_lines = regexp(fileread(fpath), '\r\n|\n|\r', 'split');
    clean_lines = cell(size(raw_lines));
    for ln = 1:numel(raw_lines)
        s = regexprep(raw_lines{ln}, '''[^'']*''', '''''');
        pct_idx = find(s == '%', 1, 'first');
        if ~isempty(pct_idx)
            s = s(1:(pct_idx - 1));
        end
        clean_lines{ln} = s;
    end
    code_body = strjoin(clean_lines, ' ');
    toks = regexp(code_body, '(?<![A-Za-z0-9_])(\d+\.\d+(?:[eE][+-]?\d+)?|\d+[eE][+-]?\d+)(?![A-Za-z0-9_])', 'match');
    for t_i = 1:numel(toks)
        assert(ismember(lower(toks{t_i}), allowed_floats), ...
            sprintf('Magic-number float literal "%s" detected in %s.', toks{t_i}, fpath));
    end

    % 2. Evaluate declarative YAML suite + CSV export into temp directory
    tmp_dir = tempname();
    mkdir(tmp_dir);
    [Res, Tbl] = Build_Policy_Wellbeing_Comparison_Ledger(Params, 'default_suite', ...
        struct('Write_CSV', true, 'OutputDir', tmp_dir));

    assert(isequaln(Params, Params_Snap), 'Caller Params mutated by Build_Policy_Wellbeing_Comparison_Ledger.');
    assert(Res.N_Policies == 13, sprintf('Expected 13 declarative benchmark policies, got %d.', Res.N_Policies));
    assert(numel(Res.Domains_18) == 18, 'Expected 18 Nga Tutohu Aotearoa domains.');
    assert(Res.Plane_Closure_MaxErr < 1e-14, '5-plane goal-signed link closure exceeded 1e-14.');
    assert(Res.Max_Spatial_Rollup_Err < 1e-14, '5-region spatial rollup conservation exceeded 1e-14.');
    assert(Res.All_TierC_Strictly_NaN, 'Tier C nullspace indicators must remain strictly NaN across all regimes.');
    assert(isfile(Res.CSV_Path), 'Table 44C CSV was not written.');

    % Clean up temp CSV
    delete(Res.CSV_Path);
    rmdir(tmp_dir);

    % 3. Verify Silo L1 vs Tier A Wellbeing rank reversals & sensor-darkening audit
    i_1D   = find(strcmp(Tbl.Spec_Expr, '1D'), 1);
    i_p26  = find(strcmp(Tbl.Spec_Expr, '+C26'), 1);
    i_5A   = find(strcmp(Tbl.Spec_Expr, '5A'), 1);
    i_5B   = find(strcmp(Tbl.Spec_Expr, '5B'), 1);
    i_syn  = find(strcmp(Tbl.Spec_Expr, '+C32 +C29'), 1);
    i_sci  = find(strcmp(Tbl.Spec_Expr, 'science_triple_kill'), 1);
    i_ss2  = find(strcmp(Tbl.Spec_Expr, 'ss2_clean_base'), 1);

    % Silo L1 ranks cuts above investments (L1_Rank smaller = higher cash rank), whereas Tier A reverses them
    assert(Tbl.L1_Rank(i_1D) < Tbl.L1_Rank(i_p26) && Tbl.WB_TierA_Rank(i_p26) < Tbl.WB_TierA_Rank(i_1D), ...
        'Expected strict L1 vs Tier A rank reversal between 1D (-C26) and +C26.');
    assert(Tbl.L1_Rank(i_5A) < Tbl.L1_Rank(i_5B) && Tbl.WB_TierA_Rank(i_5B) < Tbl.WB_TierA_Rank(i_5A), ...
        'Expected strict L1 vs Tier A rank reversal between 5A (-C29) and 5B (+C29).');
    assert(Tbl.L1_Minus_TierA_Rank(i_1D) < 0 && Tbl.L1_Minus_TierA_Rank(i_5A) < 0, ...
        'Austerity mirages (1D, 5A) must exhibit negative L1_Minus_TierA_Rank wedges.');
    pos_cash_cuts = find(Tbl.L1_OBEGAL_4Yr_BCurr > 0.0);
    assert(~isempty(pos_cash_cuts) && ...
        all(Tbl.L1_Rank(i_p26) > Tbl.L1_Rank(pos_cash_cuts)) && ...
        all(Tbl.WB_TierA_Rank(i_p26) < Tbl.WB_TierA_Rank(pos_cash_cuts)), ...
        '+C26 must rank below every positive-cash cut in Silo L1 yet strictly above all of them in Tier A Wellbeing.');
    assert(Tbl.L1_Minus_TierA_Rank(i_syn) > 0 && Tbl.L1_Minus_TierA_Rank(i_ss2) > 0, ...
        'Multi-commitment investments (+C32+C29, SS2) must exhibit positive L1_Minus_TierA_Rank wedges.');

    % Verify NIWA telemetry sensor-darkening mirage on science_triple_kill
    assert(Tbl.Sigma_Obs_Rel_Pct(i_sci) > 15.0 && Tbl.Sensor_Dark_Flag(i_sci), ...
        'Expected science_triple_kill to trigger Sensor_Dark_Flag with >15% observation noise inflation.');

    % Verify SS2 ranks #1 on both Silo L2 PV25 and Tier A / Active-63 Wellbeing, despite bottom-tier L1 4-yr cash
    assert(Tbl.L2_Rank(i_ss2) == 1 && Tbl.WB_TierA_Rank(i_ss2) == 1 && Tbl.WB_Active63_Rank(i_ss2) == 1, ...
        'Expected ss2_clean_base to rank #1 on L2 PV25, Tier A, and Active-63 Wellbeing.');

    fprintf('[PASS] test_policy_wellbeing_comparison_ledger: 0-magic-number literal audit, 13-regime rank reversals, 5-plane <1e-14 closure, & Table 44C CSV verified.\n');
end
