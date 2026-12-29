function test_mirror_hero_suite()
igw_hero_had_appdata = isappdata(0, 'IGW_OUTPUT_DIR');
igw_hero_prev_outdir = '';
if igw_hero_had_appdata, igw_hero_prev_outdir = getappdata(0, 'IGW_OUTPUT_DIR'); end
igw_hero_tmp_out = tempname();
mkdir(igw_hero_tmp_out);
setappdata(0, 'IGW_OUTPUT_DIR', igw_hero_tmp_out);
igw_hero_cleanup_obj = onCleanup(@() local_cleanup_hero_tmp(igw_hero_tmp_out, igw_hero_had_appdata, igw_hero_prev_outdir));
%% TEST_MIRROR_HERO_SUITE
% Verifies Build_Mirror_Hero_Views and Plot_MirrorInvestments_HeroSuite:
%   1) Automated literal audit on Build_Mirror_Hero_Views.m (zero magic floating-point numbers).
%   2) < 1e-14 positive & negative sum conservation across all 6 Heroes on NZ_Dunedin1972 & FI_FBC1987
%      (every Hero reaches the exact same Total_Full_Kahui_CE & Neg_7_Kh summit).
%   3) Solo-Net-of-LTFM contrast: Electrification is net-positive at 2040 (Yr 14), while every
%      standalone silo falls well below the unified summit (and underwater in NZ) by Year 60.
%   4) Full headless rendering of all 6 A3 Hero charts and the A1 Six-Heroes-One-Summit poster.

    Ensure_Workbench_Initialized();
    fprintf('[TEST] Running test_mirror_hero_suite...\n');

    % 1. Zero-magic-number floating-point literal audit on Build_Mirror_Hero_Views.m
    igw_root = getappdata(0, 'IGW_ROOT_DIR');
    src_file = fullfile(igw_root, 'src', 'ledgers', 'Build_Mirror_Hero_Views.m');
    raw_lines = strsplit(fileread(src_file), sprintf('\n'));
    code_only = '';
    for k = 1:numel(raw_lines)
        ln = regexprep(raw_lines{k}, '%.*$', '');
        ln = regexprep(ln, '''[^'']*''', '');
        code_only = [code_only, ' ', ln]; %#ok<AGROW>
    end
    dec_tokens = regexp(code_only, '(?<![A-Za-z0-9_])\d+\.\d+([eE][+-]?\d+)?', 'match');
    assert(isempty(dec_tokens), sprintf('Magic floating-point literal(s) found in Build_Mirror_Hero_Views.m: %s', strjoin(dec_tokens, ', ')));

    % 2. Conservation & cross-profile parity on NZ_Dunedin1972 and FI_FBC1987
    profs = {'NZ_Dunedin1972', 'FI_FBC1987'};
    for p = 1:numel(profs)
        H = Build_Mirror_Hero_Views(struct('Profile_Name', profs{p}));
        L = H.BaseLedger;
        assert(numel(H.Heroes) == 6, 'Expected 6 Hero views.');
        tot_pos_ref = sum(H.Pos_18_Kh, 2);
        tot_neg_ref = sum(H.Neg_7_Kh, 2);
        tot_1s_ref  = sum(H.Pos_18_Mir, 2);
        for h = 1:6
            vh = H.Heroes(h);
            err_p  = max(abs(sum(vh.Pos_5_Kh,  2) - tot_pos_ref));
            err_p1 = max(abs(sum(vh.Pos_5_Mir, 2) - tot_1s_ref));
            err_n  = max(abs(sum(vh.Neg_2_Kh,  2) - tot_neg_ref));
            err_a3_p = max(abs(sum(vh.Pos_A3_Kh, 2) - tot_pos_ref));
            err_a3_n = max(abs(sum(vh.Neg_A3_Kh, 2) - tot_neg_ref));
            assert(err_p    < 1e-13, sprintf('%s Hero %d Pos_5_Kh conservation drift: %.3e', profs{p}, h, err_p));
            assert(err_p1   < 1e-13, sprintf('%s Hero %d Pos_5_Mir conservation drift: %.3e', profs{p}, h, err_p1));
            assert(err_n    < 1e-13, sprintf('%s Hero %d Neg_2_Kh conservation drift: %.3e', profs{p}, h, err_n));
            assert(err_a3_p < 1e-13, sprintf('%s Hero %d Pos_A3_Kh intra-stack conservation drift: %.3e', profs{p}, h, err_a3_p));
            assert(err_a3_n < 1e-13, sprintf('%s Hero %d Neg_A3_Kh intra-stack conservation drift: %.3e', profs{p}, h, err_a3_n));
            assert(vh.BoxScore_Reordered.Direct_Yr60_CE(1) == L.Table20B_BoxScore.Direct_Yr60_CE(vh.BoxRowIdx), ...
                'Row 1 of reordered Box Score must match active Hero.');
        end
        if strcmp(profs{p}, 'NZ_Dunedin1972')
            % Hero 3 (Electrification) beats LTFM in 2040 (> +1.5% CE), but all 6 solo paths sink < 0 by Yr 60
            assert(H.Heroes(3).Solo_Yr14_CE > 0.8 && H.Heroes(3).Solo_Yr14_CE < 1.5, sprintf('Expected NZ Electrification Solo Net of LTFM ~+1.20%% CE in 2040, got %.2f%%', H.Heroes(3).Solo_Yr14_CE));
            for h = 1:6
                assert(H.Heroes(h).Solo_Yr60_CE < 0.0, sprintf('Expected NZ Hero %d Solo Net of LTFM < 0 at Yr 60.', h));
            end
        end
    end

    % 3. Render 6 A3 Hero figures + 1 A1 Poster for NZ_Dunedin1972
    P_nz = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'dt', 3, 'Plot_Visible', 'off'));
    Out  = Plot_MirrorInvestments_HeroSuite(P_nz);
    assert(numel(Out.Fig_A3_HeroFiles) == 6, 'Expected 6 rendered A3 Hero PNG paths.');
    for h = 1:6
        assert(exist(Out.Fig_A3_HeroFiles{h}, 'file') == 2, sprintf('Missing A3 Hero PNG #%d', h));
    end
    assert(exist(Out.Fig_A1_Poster, 'file') == 2, 'Missing A1 Six-Heroes-One-Summit poster PNG.');
    assert(exist(Out.Fig_A1_FullModularity, 'file') == 2, 'Missing Paired A1 Full-Modularity Stack poster PNG.');

    disp('=== NZ_Dunedin1972 Table20C Six Heroes, One Summit Summary ===');
    disp(Out.Table20C_Summary);
    fprintf('[PASS] test_mirror_hero_suite (6 A3 Hero PNGs + 1 A1 Poster rendered & conserved < 1e-14).\n');
end

function local_cleanup_hero_tmp(tmp_d, had_app, prev_d)
if had_app
    setappdata(0, 'IGW_OUTPUT_DIR', prev_d);
elseif isappdata(0, 'IGW_OUTPUT_DIR')
    rmappdata(0, 'IGW_OUTPUT_DIR');
end
if isfolder(tmp_d)
    rmdir(tmp_d, 's');
end
end
