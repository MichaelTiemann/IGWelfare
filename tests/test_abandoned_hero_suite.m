function test_abandoned_hero_suite()
igw_ab_had_appdata = isappdata(0, 'IGW_OUTPUT_DIR');
igw_ab_prev_outdir = '';
if igw_ab_had_appdata, igw_ab_prev_outdir = getappdata(0, 'IGW_OUTPUT_DIR'); end
igw_ab_tmp_out = tempname();
mkdir(igw_ab_tmp_out);
setappdata(0, 'IGW_OUTPUT_DIR', igw_ab_tmp_out);
igw_ab_cleanup_obj = onCleanup(@() local_cleanup_abandoned_tmp(igw_ab_tmp_out, igw_ab_had_appdata, igw_ab_prev_outdir));
%% TEST_ABANDONED_HERO_SUITE
% Verifies Compute_Abandoned_Hero_Counterfactual_Ledger & Plot_AbandonedHeroes_CounterfactualSuite:
% 1) Automated zero-magic-number floating-point literal audit on Compute_Abandoned_Hero_Counterfactual_Ledger.m.
% 2) < 1e-13 intra-silo conservation (Retained + Leakage == Gross Direct) across NZ_Dunedin1972 & FI_FBC1987.
% 3) < 1e-13 full-coalition zero-leakage & no-journey-stop identity when All_Heroes_Active_Check = true.
% 4) 300% Debt-to-GDP insolvency termination on Hero 6 + consistent locked y-axis scale across Panels 1-6.

    Ensure_Workbench_Initialized();
    fprintf('[TEST] Running test_abandoned_hero_suite...\n');

    % 1. Zero-magic-number floating-point literal audit
    igw_root  = getappdata(0, 'IGW_ROOT_DIR');
    src_file  = fullfile(igw_root, 'src', 'ledgers', 'Compute_Abandoned_Hero_Counterfactual_Ledger.m');
    raw_lines = strsplit(fileread(src_file), sprintf('\n'));
    code_only = '';
    for k = 1:numel(raw_lines)
        ln = regexprep(raw_lines{k}, '%.*$', '');
        ln = regexprep(ln, '''[^'']*''', '');
        code_only = [code_only, ' ', ln]; %#ok<AGROW>
    end
    dec_tokens = regexp(code_only, '(?<![A-Za-z0-9_])\d+\.\d+([eE][+-]?\d+)?', 'match');
    assert(isempty(dec_tokens), sprintf('Magic floating-point literal(s) found in Compute_Abandoned_Hero_Counterfactual_Ledger.m: %s', strjoin(dec_tokens, ', ')));

    % 2. Full-coalition boundary identity (All_Heroes_Active_Check = true -> 0 leakage, 0 debt spiral, no stop)
    P_nz   = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'dt', 3, 'Plot_Visible', 'off'));
    AB_all = Compute_Abandoned_Hero_Counterfactual_Ledger(P_nz, struct('All_Heroes_Active_Check', true));
    for h = 1:6
        ah_all = AB_all.AbandonedHeroes(h);
        assert(~ah_all.Journey_Ended, sprintf('Hero %d should not terminate when full coalition is active.', h));
        assert(max(abs(ah_all.Leakage_Abandon_Kh_CE))     < 1e-13, sprintf('Hero %d full-team leakage not zero.', h));
        assert(max(abs(ah_all.Neg_Unfunded_Spiral_Kh_CE)) < 1e-13, sprintf('Hero %d full-team spiral not zero.', h));
        assert(abs(ah_all.Retention_Yr60_Pct - 100.0)     < 1e-11, sprintf('Hero %d full-team retention != 100%%.', h));
    end

    % 3. Solo counterfactual conservation, Heroes 1-5 interior retention, & Hero 6 >300% Debt/GDP stop
    profs = {'NZ_Dunedin1972', 'FI_FBC1987'};
    for p = 1:numel(profs)
        P_cur = Configure_Model_Params(struct('Profile_ID', profs{p}, 'dt', 3, 'Plot_Visible', 'off'));
        AB    = Compute_Abandoned_Hero_Counterfactual_Ledger(P_cur);
        assert(numel(AB.AbandonedHeroes) == 6, 'Expected 6 AbandonedHero structs.');
        for h = 1:6
            ah = AB.AbandonedHeroes(h);
            err_kh  = max(abs(sum(ah.Pos_Retained_Intra_Kh,  2) + ah.Leakage_Abandon_Kh_CE  - ah.Gross_Direct_Kh_CE));
            err_mir = max(abs(sum(ah.Pos_Retained_Intra_Mir, 2) + ah.Leakage_Abandon_Mir_CE - sum(AB.HeroViews.Heroes(h).Pos_A3_Mir(:, 1:numel(ah.IntraCols)), 2)));
            assert(err_kh  < 1e-13, sprintf('%s Hero %d Kh intra-silo conservation drift: %.3e', profs{p}, h, err_kh));
            assert(err_mir < 1e-13, sprintf('%s Hero %d Mir intra-silo conservation drift: %.3e', profs{p}, h, err_mir));
            assert(all(ah.Leakage_Abandon_Kh_CE >= -1e-13), sprintf('%s Hero %d negative leakage.', profs{p}, h));
            if h <= 5
                assert(~ah.Journey_Ended, sprintf('%s Hero %d should run full 60-yr horizon.', profs{p}, h));
                assert(ah.Retention_Yr60_Pct > 0.0 && ah.Retention_Yr60_Pct < 100.0, ...
                    sprintf('%s Hero %d expected interior solo retention ratio (0, 100), got %.2f%%.', profs{p}, h, ah.Retention_Yr60_Pct));
            else
                assert(ah.Journey_Ended && ah.Journey_End_Yr < 60.0, ...
                    sprintf('%s Hero 6 expected >300%% Debt/GDP journey stop before Yr 60.', profs{p}));
                assert(ah.Retention_Yr60_Pct == 0.0, sprintf('%s Hero 6 post-termination Yr 60 retention must be 0.', profs{p}));
            end
        end
        if strcmp(profs{p}, 'NZ_Dunedin1972')
            assert(AB.AbandonedHeroes(1).Leakage_Yr60_CE        > 0.5,   'Expected material Brain-Drain leakage on NZ Hero 1.');
            assert(AB.AbandonedHeroes(2).Net_Outlay_Yr60_CE     > 0.5,   'Expected NZ Hero 2 (Housing) to retain positive relief vs own outlay.');
            assert(AB.AbandonedHeroes(6).Unfunded_Spiral_End_CE < -1.0 && AB.AbandonedHeroes(6).Unfunded_Spiral_End_CE > -30.0, ...
                'Expected NZ Hero 6 pre-stop debt-service drag in (-30, -1)%% CE range.');
        end
    end

    % 4. Render headless Chart B A1 poster & verify locked shared y-axis scale
    OutB = Plot_AbandonedHeroes_CounterfactualSuite(P_nz);
    assert(exist(OutB.CSV_Summary,      'file') == 2, 'Missing Table 20D CSV output.');
    assert(exist(OutB.Fig_A1_Abandoned, 'file') == 2, 'Missing Chart B A1 Abandoned-Heroes PNG output.');
    assert(OutB.Panel_YLim(1) >= -12.0 && OutB.Panel_YLim(1) <= -8.8, ...
        sprintf('Expected locked LTFM-compatible y_p_bot in [-12.0, -8.8], got %.2f', OutB.Panel_YLim(1)));
    assert(OutB.Panel_YLim(2) >= 33.5, ...
        sprintf('Expected full Ghost Summit y_p_top >= 33.5, got %.2f', OutB.Panel_YLim(2)));

    disp('=== NZ_Dunedin1972 Table20D Fates of the Abandoned Heroes Summary ===');
    disp(OutB.Table20D_Summary);
    fprintf('[PASS] test_abandoned_hero_suite (300%% Debt/GDP stop & locked Heroes 1-5 + Summit scale verified).\n');
end

function local_cleanup_abandoned_tmp(tmp_d, had_app, prev_d)
if had_app
    setappdata(0, 'IGW_OUTPUT_DIR', prev_d);
elseif isappdata(0, 'IGW_OUTPUT_DIR')
    rmappdata(0, 'IGW_OUTPUT_DIR');
end
if isfolder(tmp_d)
    rmdir(tmp_d, 's');
end
end
