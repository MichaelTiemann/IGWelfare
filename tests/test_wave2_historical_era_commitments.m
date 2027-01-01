function test_wave2_historical_era_commitments()
%% WAVE 2 CONTRACT TEST: PREFIXED ERA COMMITMENTS (E01..E05, K01..K05, A01..A06),
%  ERA_MATRIX PRESETS, SWITCHING COSTS, u=0 IDENTITY & LITERAL AUDIT
% File: tests/test_wave2_historical_era_commitments.m

Ensure_Workbench_Initialized;
clear Load_Commitment_Catalog Load_SDG_Capability_Catalog Eval_Policy_Surrogate_Surface;

%% 1. Parse_Commitment_Code Disjoint Namespace & Automated Literal Audit
[c03, p_c, s_c, t_c] = Parse_Commitment_Code('C03_ece_2yo_repeal_familyboost');
[w02, p_w, s_w, t_w] = Parse_Commitment_Code('W2_lvr_whanau_spatial');
[k03, p_k, s_k, t_k] = Parse_Commitment_Code('K03_welfare_reform_work_testing');
[e03, p_e, s_e, t_e] = Parse_Commitment_Code('E03_social_investment_idi_bps');
[a03, p_a, s_a, t_a] = Parse_Commitment_Code('A03_minimum_wage_lift_and_fpa');
[i99, p_i, s_i, t_i] = Parse_Commitment_Code('I99_ss1_residual_closure');

assert(isequal([c03, w02, k03, e03, a03, i99], [3, 92, 103, 203, 303, 499]), ...
    'Disjoint C/W/K/E/A/I integer code mapping mismatch.');
assert(strcmp(p_e, 'E') && s_e == 3 && strcmp(t_e, 'E03'), 'E03 metadata parse mismatch.');
assert(strcmp(p_w, 'W') && s_w == 2 && strcmp(t_w, 'W2'),  'W2 metadata parse mismatch.');
assert(strcmp(p_k, 'K') && s_k == 3 && strcmp(t_k, 'K03'), 'K03 metadata parse mismatch.');
assert(strcmp(p_a, 'A') && s_a == 3 && strcmp(t_a, 'A03'), 'A03 metadata parse mismatch.');
assert(strcmp(p_i, 'I') && s_i == 99 && strcmp(t_i, 'I99') && strcmp(p_c, 'C') && s_c == 3 && strcmp(t_c, 'C03'), ...
    'C03/I99 metadata parse mismatch.');
assert(Parse_Commitment_Code('C95_reserved_wedge_collision') == 0, 'C91..C99 must be rejected to protect W1..W4.');

audit_zero_magic_literals(which('Parse_Commitment_Code'));

%% 2. Multi-Level Profile Catalog Inheritance & Schema Bounds
CatDun = Load_Commitment_Catalog('NZ_Dunedin1972', true);
CatGui = Load_Commitment_Catalog('NZ_GUiNZ2009',   true);
CatArd = Load_Commitment_Catalog('NZ_Ardern2017',  true);

assert(numel(CatArd.Commitment_IDs) == 52, 'Expected 52 commitments on NZ_Ardern2017.');
assert(strcmp(CatDun.Digest, CatGui.Digest) && strcmp(CatDun.Digest, CatArd.Digest), ...
    'NZ twin/child profiles must share canonical commitment catalog Digest.');
assert(sum(strcmp(CatArd.Prefixes, 'C')) == 36 && sum(strcmp(CatArd.Prefixes, 'E')) == 5 && ...
       sum(strcmp(CatArd.Prefixes, 'K')) == 5  && sum(strcmp(CatArd.Prefixes, 'A')) == 6, ...
       'Expected 36 C + 5 E + 5 K + 6 A commitments.');

CI = CatArd.Channel_Impacts;
assert(all(isfinite(CI.Coefs_4(:))) && all(CI.Channel_ID >= 1 & CI.Channel_ID <= 40), ...
    'Non-finite coefficients or invalid Target_Channel ID in commitment_channel_impacts.csv.');

SW = CatArd.Switching_Costs;
assert(numel(SW.Startup_Sunk_BCurr) == 52 && all(SW.Startup_Sunk_BCurr >= 0) && ...
       all(SW.WindDown_Sunk_BCurr >= 0) && all(SW.WindDown_JobLoss_FTE >= 0) && ...
       sum(SW.WindDown_Sunk_BCurr > 0) >= 25, ...
       'Switching_Costs alignment or non-negativity check failed.');

%% 3. Era_Matrix (52 x 5 Key/English Split), 2017-Scrapped Counterfactual Diff & Min/Max Edge Slicing
assert(isequal(size(CatArd.Era_Matrix), [52, 5]), 'Expected 52x5 Era_Matrix.');
u_key  = CatArd.Era_Matrix(:, 1);
u_eng  = CatArd.Era_Matrix(:, 2);
u_ard  = CatArd.Era_Matrix(:, 3);
u_keep = CatArd.Era_Matrix(:, 4);
u_lux  = CatArd.Era_Matrix(:, 5);

eng_added_tags = CatArd.Code_Tags(abs(u_eng - u_key) > 1e-12);
assert(isequal(sort(eng_added_tags(:)'), {'E02', 'E03', 'E04', 'E05', 'K03'}), ...
    'English 2013-17 era must add strictly E02, E03, E04, E05, K03 atop Key 2008-12 carryover.');

du_keep = u_keep - u_ard;
flipped_tags = CatArd.Code_Tags(abs(du_keep) > 1e-12);
assert(isequal(sort(flipped_tags(:)'), {'E03', 'K03', 'K04', 'K05'}), ...
    'Counterfactual Keep-2017 preset must differ from Ardern_2017_2023 strictly on E03, K03, K04, K05.');
assert(u_eng(CatArd.Code_To_Pos(204)) == 1.0 && u_ard(CatArd.Code_To_Pos(204)) == 1.0 && u_lux(CatArd.Code_To_Pos(204)) == 1.0, ...
    'E04 (2016 Auckland Unitary Plan) must persist (+1.0) across English, Ardern, and Coalition eras.');

SDGCat = Load_SDG_Capability_Catalog('NZ_Ardern2017', true);
c_sgn  = SDGCat.Constructive_Orient;
U_4era = CatArd.Era_Matrix(:, [1, 2, 3, 5]);
u_best = c_sgn .* max(c_sgn .* U_4era, [], 2);
L_best = Eval_Policy_Surrogate_Surface(u_best);
L_lux  = Eval_Policy_Surrogate_Surface('Luxon_2023_2026');
L_ard  = Eval_Policy_Surrogate_Surface('Ardern_2017_2023');
L_keep = Eval_Policy_Surrogate_Surface('Ardern_Keep2017Reforms_Counterfactual');
L_key  = Eval_Policy_Surrogate_Surface('Key_2008_2012');
L_eng  = Eval_Policy_Surrogate_Surface('English_2013_2017');
L_ke   = Eval_Policy_Surrogate_Surface('KeyEnglish_2008_2017');
assert(all(isfinite([L_best.PV25_BNZD, L_lux.PV25_BNZD, L_ard.PV25_BNZD, L_keep.PV25_BNZD, L_key.PV25_BNZD, L_eng.PV25_BNZD, L_ke.PV25_BNZD])), ...
    'Surrogate PV25 must be finite across all historical era presets and constructive max envelope.');
assert(abs(L_eng.PV25_BNZD - L_ke.PV25_BNZD) < 1e-14, ...
    'Legacy alias KeyEnglish_2008_2017 must resolve identically (< 1e-14) to cumulative English_2013_2017.');
assert(L_best.PV25_BNZD > L_lux.PV25_BNZD, ...
    'Constructive historical max-edge envelope must dominate Luxon_2023_2026 PV25.');

%% 4. Compose_Policy_Bundle on NZ_GUiNZ2009 & NZ_Ardern2017 + u = 0 Identity (< 1e-14)
P_ard0 = Configure_Model_Params(struct('Profile_Name', 'NZ_Ardern2017', 'dt', 3));
pi0 = struct();
for r = 1:numel(P_ard0.Regions)
    pi0.(['HH_', P_ard0.Regions{r}]) = repmat([0.10, 0.20, 0.25, 0.25, 0.20], 5, 1);
end
[PB_ard, piB_ard] = Compose_Policy_Bundle(P_ard0, pi0, 'baseline_2023');
[P_z52,  pi_z52]  = Compose_Policy_Bundle(PB_ard, piB_ard, struct());

max_p_diff = max(abs(P_z52.Q_k_vec - PB_ard.Q_k_vec)) + abs(P_z52.tau_l - PB_ard.tau_l) + ...
             abs(P_z52.G_ECE_1 - PB_ard.G_ECE_1) + abs(P_z52.Debt_to_GDP_Init - PB_ard.Debt_to_GDP_Init);
assert(max_p_diff < 1e-14, sprintf('Compose_Policy_Bundle u=0 drift %.3e >= 1e-14.', max_p_diff));
assert(max(abs(pi_z52.HH_Auckland(:) - piB_ard.HH_Auckland(:))) < 1e-14, 'pi_z u=0 drift >= 1e-14.');

L_zero52 = Eval_Policy_Surrogate_Surface(zeros(52, 1));
assert(abs(L_zero52.PV25_BNZD) < 1e-14 && abs(L_zero52.Lens1_OBEGAL4Yr_BNZD) < 1e-14, ...
    'Eval_Policy_Surrogate_Surface(zeros(52,1)) violated < 1e-14 baseline identity.');

[P_ard_era, ~, M_ard_era]   = Compose_Policy_Bundle(PB_ard, piB_ard, 'Ardern_2017_2023');
[P_keep_era, ~, M_keep_era] = Compose_Policy_Bundle(PB_ard, piB_ard, 'Ardern_Keep2017Reforms_Counterfactual');
assert(P_keep_era.G_ECE_1 > P_ard_era.G_ECE_1 && M_keep_era.BODE3_Fiscal_Save_BCurr_Yr ~= M_ard_era.BODE3_Fiscal_Save_BCurr_Yr, ...
    'Retaining E03 IDI/BPS in counterfactual Ardern bundle must lift effective G_ECE_1 and shift BODE3 savings.');

P_gui0 = Configure_Model_Params(struct('Profile_Name', 'NZ_GUiNZ2009', 'dt', 3));
[PB_gui, piB_gui] = Compose_Policy_Bundle(P_gui0, pi0, 'baseline_2023');
[P_key_era, ~]    = Compose_Policy_Bundle(PB_gui, piB_gui, 'Key_2008_2012');
[P_eng_era, ~]    = Compose_Policy_Bundle(PB_gui, piB_gui, 'English_2013_2017');
[P_ke_era, ~]     = Compose_Policy_Bundle(PB_gui, piB_gui, 'KeyEnglish_2008_2017');
assert(abs(P_eng_era.Q_reg.HH_Auckland - P_ke_era.Q_reg.HH_Auckland) < 1e-14 && ...
       P_eng_era.Q_reg.HH_Auckland < P_key_era.Q_reg.HH_Auckland && ...
       P_ke_era.Q_reg.HH_Auckland < PB_gui.Q_reg.HH_Auckland, ...
    'E04 Auckland Unitary Plan in English_2013_2017 / KeyEnglish_2008_2017 must cool Auckland Q_reg below Key_2008_2012 and baseline.');

fprintf('  [PASS] test_wave2_historical_era_commitments: 52 rows (E/K/A/C), 52x5 Era_Matrix, cond=%.2f, u=0 < 1e-14, 0 magic literals.\n', ...
    SDGCat.Condition_Number);
end

function audit_zero_magic_literals(mfile_path)
txt = fileread(mfile_path);
lines = regexp(txt, '\r?\n', 'split');
approved = [0, 1, -1, 2, 10, 100, 1e-6, 1e-12, 1e-13, 1e-14, 1e-15];
for ln = 1:numel(lines)
    s = regexprep(lines{ln}, '%.*$', '');
    s = regexprep(s, '''[^'']*''', '');
    toks = regexp(s, '(?<![a-zA-Z0-9_])\d+(\.\d+)?([eE][+\-]?\d+)?(?![a-zA-Z0-9_])', 'match');
    for k = 1:numel(toks)
        v = str2double(toks{k});
        if ~any(abs(v - approved) <= 1e-15)
            error('IGWelfare:UnapprovedLiteral', ...
                'Unapproved numeric literal "%s" in %s at line %d.', toks{k}, mfile_path, ln);
        end
    end
end
end
