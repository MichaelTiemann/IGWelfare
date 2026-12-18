function test_policy_wellbeing_bridge()
%% TEST_POLICY_WELLBEING_BRIDGE (WAVE 1B UNIT & HYGIENE SUITE)
% Verifies across MATLAB R2026b and GNU Octave:
%   1. Static Zero-Magic-Number Literal Audit on Project_Policy_To_Wellbeing.m & Ledger
%   2. SS0_2023 Zero-Perturbation Identity (< 1e-14) & 0-ULP Caller Params Immutability
%   3. Exact 4-Region -> 5-Region -> 8-Column Spatial Rollup Conservation (< 1e-14) & Tier C NaN Mask
%   4. C26 School Lunches ('-C26' / Outsource vs '+C26' / Local Hot Kai): Silo L1 Mirage & Rural Tilt
%   5. C29 Civic/Arts ('5A' / '-C29' vs '5B' / '+C29'): vfi_only Activation & Asymmetric Hysteresis
%   6. Supermodular Pair ('+C32 +C29'): Zero L1 Cash Synergy vs Strictly Positive Time/Civic/Wellbeing Synergy
%   7. Macro Compact ('ss2_clean_base') & NZ_GUiNZ2009 Inherits_From Twin Parity.

    Params = Ensure_Workbench_Initialized();
    Params_Snap = Params;

    % ---------------------------------------------------------------------
    % 1. Static Comment-Stripped Zero-Magic-Number Literal Audit
    % ---------------------------------------------------------------------
    audit_files = {
        which('Project_Policy_To_Wellbeing');
        which('Compute_Wellbeing_Projection_Ledger')
    };
    allowed_floats = {'0.0', '1.0', '10.0', '100.0', '1e-6', '1e-9', '1e-12', '1e-14'};
    for f_i = 1:numel(audit_files)
        fpath = audit_files{f_i};
        assert(~isempty(fpath), 'Could not locate target file on path for literal audit.');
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
            tok_low = lower(toks{t_i});
            assert(ismember(tok_low, allowed_floats), ...
                sprintf('Magic-number float literal "%s" detected in %s.', toks{t_i}, fpath));
        end
    end

    % ---------------------------------------------------------------------
    % 2. SS0 Baseline Zero-Shock Identity & 0-ULP Caller Immutability
    % ---------------------------------------------------------------------
    Out0 = Project_Policy_To_Wellbeing(Params, 'baseline_2023');
    assert(isequaln(Params, Params_Snap), 'Caller Params struct was mutated by Project_Policy_To_Wellbeing.');
    assert(max(abs(Out0.Channels.DX_Tilde_28x4(:))) < 1e-14, 'SS0 DX_Tilde_28x4 must be zero (< 1e-14).');
    assert(max(abs(Out0.Channels.DX_Tilde_28x5(:))) < 1e-14, 'SS0 DX_Tilde_28x5 must be zero (< 1e-14).');
    act_m = ~Out0.Wellbeing_Nat.Spec.Tier_C_Mask;
    dy0_8 = Out0.Wellbeing_Spatial.Delta_Y_8(act_m, :);
    assert(max(abs(dy0_8(:))) < 1e-12, 'SS0 spatial Delta_Y_8 must be zero (< 1e-12).');
    assert(Out0.Tier_Audit.TierC_Strictly_NaN, 'Tier C ker H indicators must remain strictly NaN.');
    assert(Out0.Tier_Audit.TierA_N == 30 && Out0.Tier_Audit.TierB_N == 33 && Out0.Tier_Audit.TierC_Nullspace_N == 13);

    % ---------------------------------------------------------------------
    % 3. C26 School Lunches ('school_lunch_outsource_alone' / '-C26' vs '+C26')
    % ---------------------------------------------------------------------
    Out_C26_Cut  = Project_Policy_To_Wellbeing(Params, '1D');
    Out_C26_Neg  = Project_Policy_To_Wellbeing(Params, '-C26');
    Out_C26_Plus = Project_Policy_To_Wellbeing(Params, '+C26');

    assert(max(abs(Out_C26_Cut.Channels.DX_Tilde_28x4(:) - Out_C26_Neg.Channels.DX_Tilde_28x4(:))) < 1e-14, ...
        'Bundle school_lunch_outsource_alone must match -C26 to machine precision.');

    % Silo L1 ranks -C26 as a cash win (>0) while wellbeing deteriorates (Austerity Mirage)
    assert(Out_C26_Cut.Silos.L1_OBEGAL_4Yr_BCurr > 0.40, 'Expected positive 4-yr cash saving under -C26.');
    assert(Out_C26_Cut.Tier_Audit.N_Worsened_Total > Out_C26_Cut.Tier_Audit.N_Improved_Total, ...
        'Expected majority of moved wellbeing indicators to worsen under -C26.');
    assert(Out_C26_Cut.Silos.Mirages.Austerity_Wellbeing_Mirage, ...
        'Expected Austerity_Wellbeing_Mirage flag == true for -C26.');

    % +C26 improves child hardship, Gate-2 learning, clinical slack, parental time, & civic hubs
    ch_keys = Out_C26_Plus.Channels.Keys_28;
    dx26_4  = Out_C26_Plus.Channels.DX_Tilde_28x4;
    idx_dep17 = find(strcmp(ch_keys, 'dep17_hardship_share'), 1);
    idx_g2    = find(strcmp(ch_keys, 'mentoring_gate2_yield'), 1);
    idx_par   = find(strcmp(ch_keys, 'parent_enrichment_hrs'), 1);
    idx_zh    = find(strcmp(ch_keys, 'zh_builder_share'), 1);
    idx_join  = find(strcmp(ch_keys, 'joiner_civic_index'), 1);
    idx_s3    = find(strcmp(ch_keys, 's3_clinical_slack'), 1);
    idx_ex12  = find(strcmp(ch_keys, 'exit12_child_distress'), 1);

    assert(all(dx26_4(idx_dep17, :) < 0.0), '+C26 must reduce dep17_hardship_share.');
    assert(all(dx26_4(idx_g2,    :) > 0.0), '+C26 must lift mentoring_gate2_yield.');
    assert(all(dx26_4(idx_par,   :) > 0.0), '+C26 must lift parent_enrichment_hrs via conscripted-care relief.');
    assert(all(dx26_4(idx_s3,    :) > 0.0), '+C26 must lift s3_clinical_slack.');
    assert(all(dx26_4(idx_ex12,  :) < 0.0), '+C26 must compress exit12_child_distress.');
    % Regional kai procurement & school whanau hub lift is tilted stronger in Rural (col 1) than Auckland (col 4)
    assert(dx26_4(idx_zh,   1) > dx26_4(idx_zh,   4), '+C26 local kai zh_builder_share must tilt Rural > Auckland.');
    assert(dx26_4(idx_join, 1) > dx26_4(idx_join, 4), '+C26 school hub joiner_civic_index must tilt Rural > Auckland.');
    assert(Out_C26_Plus.Silos.Mirages.Investment_Cash_BlindSpot, ...
        'Expected Investment_Cash_BlindSpot flag == true for +C26.');

    % ---------------------------------------------------------------------
    % 4. C29 Civic/Arts ('5A' / 'civic_commons_contraction' vs '5B' / 'civic_commons_expansion_doc1e')
    % ---------------------------------------------------------------------
    Out_5A = Project_Policy_To_Wellbeing(Params, '5A');
    Out_5B = Project_Policy_To_Wellbeing(Params, '5B');

    dx5A_4 = Out_5A.Channels.DX_Tilde_28x4;
    dx5B_4 = Out_5B.Channels.DX_Tilde_28x4;

    assert(Out_5A.Silos.L1_OBEGAL_4Yr_BCurr > 0.25 && Out_5A.Silos.Mirages.Austerity_Wellbeing_Mirage, ...
        '5A civic/arts cuts must register positive L1 cash alongside an Austerity_Wellbeing_Mirage.');
    assert(Out_5B.Silos.L1_OBEGAL_4Yr_BCurr < -1.00 && Out_5B.Silos.Mirages.Investment_Cash_BlindSpot, ...
        '5B Doc 1E Joiner Passport must register negative L1 cash alongside Investment_Cash_BlindSpot.');

    % Verify vfi_only lam_psy_mult & club_mult activation + asymmetric pos > neg hysteresis
    % Under 5A, R3_Large (col 3) has highest psychosocial hazard spike (+17.85%)
    assert(dx5A_4(idx_ex12, 3) > dx5A_4(idx_ex12, 1) && dx5A_4(idx_ex12, 3) > 0.0, ...
        '5A vfi_only lam_psy_mult hazard must peak in Large (col 3).');
    assert(all(dx5A_4(idx_join, :) < 0.0) && all(dx5B_4(idx_join, :) > 0.0), ...
        'joiner_civic_index must contract under 5A and expand under 5B.');
    assert(mean(abs(dx5B_4(idx_join, :))) > mean(abs(dx5A_4(idx_join, :))), ...
        'Doc 1E 5B positive civic expansion must exceed 5A contraction magnitude (hysteresis/mirror scale).');

    % ---------------------------------------------------------------------
    % 5. Supermodular Pair '+C32 +C29' (Active Mobility x Joiner Passport Clubs)
    % ---------------------------------------------------------------------
    Out_Pair = Project_Policy_To_Wellbeing(Params, '+C32 +C29', struct('Evaluate_Pair_Synergy', true));
    Syn      = Out_Pair.Synergy;

    idx_war = find(strcmp(ch_keys, 'waring_unpaid_fte'), 1);

    assert(abs(Syn.L1_OBEGAL_4Yr_Syn) < 1e-12, ...
        'Silo L1 4-yr cash OBEGAL must be strictly additive (zero cash synergy) for +C32 +C29.');
    assert(all(Syn.DX_Tilde_Syn_28x4(idx_par,  :) > 1e-4), ...
        '+C32 +C29 must generate strictly positive chauffeur-relief synergy in parent_enrichment_hrs.');
    assert(all(Syn.DX_Tilde_Syn_28x4(idx_war,  :) > 1e-4), ...
        '+C32 +C29 must generate strictly positive waring_unpaid_fte civic synergy.');
    assert(all(Syn.DX_Tilde_Syn_28x4(idx_join, :) > 1e-4), ...
        '+C32 +C29 must generate strictly positive joiner_civic_index synergy.');
    eff_time_syn = Out_Pair.Tomography.Time.Delta_Eff_Total_Nat_HrWk ...
                 - Syn.Out_A.Tomography.Time.Delta_Eff_Total_Nat_HrWk ...
                 - Syn.Out_B.Tomography.Time.Delta_Eff_Total_Nat_HrWk;
    assert(eff_time_syn > 1e-3, ...
        '+C32 +C29 must generate strictly positive total joint-produced Waring effective hours.');
    act_goal_syn = Syn.Goal_Signed_dEta_76x5(~Out_Pair.Wellbeing_Nat.Spec.Tier_C_Mask, :);
    assert(mean(act_goal_syn(:)) > 0.0, ...
        '+C32 +C29 net 76x5 goal-signed wellbeing link synergy must be strictly positive.');
    % Cycleway x club synergy weight cyc_wt_R = [0.35, 0.65, 1.85, 1.45] peaks in Large (col 3)
    assert(Syn.DX_Tilde_Syn_28x4(idx_join, 3) > Syn.DX_Tilde_Syn_28x4(idx_join, 1), ...
        '+C32 +C29 civic synergy must peak in Large urban centers over Rural.');

    % ---------------------------------------------------------------------
    % 6. Spatial 4 <-> 5 <-> 8 Conservation & Macro SS2 + NZ_GUiNZ2009 Twin Parity
    % ---------------------------------------------------------------------
    Out_SS2 = Project_Policy_To_Wellbeing(Params, 'ss2_clean_base');
    W_5to4  = Out_SS2.Wellbeing_Nat.Spec.Spatial.W_5to4;
    err_54  = max(max(abs(Out_SS2.Channels.DX_Tilde_28x5 * W_5to4 - Out_SS2.Channels.DX_Tilde_28x4)));
    assert(err_54 < 1e-14, '4 <-> 5 Rural disaggregation failed exact conservation (< 1e-14).');
    assert(Out_SS2.Wellbeing_Spatial.Err_5to4_To_National < 1e-14, ...
        '5 -> 8 national spatial rollup residual exceeded 1e-14.');
    assert(Out_SS2.Tier_Audit.N_Improved_Total >= 55, ...
        sprintf('Expected ss2_clean_base to improve >= 55 active indicators, got %d.', Out_SS2.Tier_Audit.N_Improved_Total));
    assert(Out_SS2.Tier_Audit.TierC_Strictly_NaN, 'Tier C indicators must remain NaN under ss2_clean_base.');

    Out_GUiNZ = Project_Policy_To_Wellbeing('NZ_GUiNZ2009', '+C26');
    assert(Out_GUiNZ.Tier_Audit.N_Improved_Total > Out_GUiNZ.Tier_Audit.N_Worsened_Total, ...
        'NZ_GUiNZ2009 Inherits_From evaluation of +C26 failed.');

    fprintf('[PASS] test_policy_wellbeing_bridge: 0-magic-number literal audit, SS0 <1e-14, C26/C29 mirages, +C32+C29 supermodularity, & 5-region conservation verified.\n');
end
