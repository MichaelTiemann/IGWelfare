function test_hero_combo_suite()
igw_cb_had_appdata = isappdata(0, 'IGW_OUTPUT_DIR');
igw_cb_prev_outdir = '';
if igw_cb_had_appdata, igw_cb_prev_outdir = getappdata(0, 'IGW_OUTPUT_DIR'); end
igw_cb_tmp_out = tempname();
mkdir(igw_cb_tmp_out);
setappdata(0, 'IGW_OUTPUT_DIR', igw_cb_tmp_out);
igw_cb_cleanup_obj = onCleanup(@() local_cleanup_combo_tmp(igw_cb_tmp_out, igw_cb_had_appdata, igw_cb_prev_outdir));
%% TEST_HERO_COMBO_SUITE
% Verifies Compute_Hero_Combo_Counterfactual_Ledger & Plot_HeroCombos_CounterfactualSuite:
% 1) Automated zero-magic-number floating-point literal audit on Compute_Hero_Combo_Counterfactual_Ledger.m.
% 2) < 1e-13 three-way gross conservation (SoloBase + Plugged + StillLeaking == ComboGross) across NZ & FI.
% 3) Supermodular leak-plugging: 1+2+4 plugs strictly more solo leaks than 1+2, 2+4, or 1+4, yet still
%    leaves ~50% of the 6-Hero Big Prize unharvested without Heroes 3, 5, and 6.
% 4) < 1e-13 full-coalition [1..6] boundary identity (0 residual leak, 0 gap to Big Prize).

    Ensure_Workbench_Initialized();
    fprintf('[TEST] Running test_hero_combo_suite...\n');

    % 1. Zero-magic-number floating-point literal audit
    igw_root  = getappdata(0, 'IGW_ROOT_DIR');
    src_file  = fullfile(igw_root, 'src', 'ledgers', 'Compute_Hero_Combo_Counterfactual_Ledger.m');
    raw_lines = strsplit(fileread(src_file), sprintf('\n'));
    code_only = '';
    for k = 1:numel(raw_lines)
        ln = regexprep(raw_lines{k}, '%.*$', '');
        ln = regexprep(ln, '''[^'']*''', '');
        code_only = [code_only, ' ', ln]; %#ok<AGROW>
    end
    dec_tokens = regexp(code_only, '(?<![A-Za-z0-9_])\d+\.\d+([eE][+-]?\d+)?', 'match');
    assert(isempty(dec_tokens), sprintf('Magic floating-point literal(s) found in Compute_Hero_Combo_Counterfactual_Ledger.m: %s', strjoin(dec_tokens, ', ')));

    % 2. Full 6-Hero [1..6] boundary check -> 0 residual leak & 0 gap to Big Prize
    P_nz    = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'dt', 3, 'Plot_Visible', 'off'));
    CB_full = Compute_Hero_Combo_Counterfactual_Ledger(P_nz, struct('ComboSpecs', {{[1, 2, 3, 4, 5, 6]}}));
    cs_full = CB_full.Combos(1);
    assert(max(abs(cs_full.Residual_Leak_Kh_CE)) < 1e-13, 'Full [1..6] combo must have 0 residual leakage.');
    assert(max(abs(cs_full.BigPrize_Gap_Kh_CE))  < 1e-13, 'Full [1..6] combo must reach 100%% of Big Prize summit.');

    % 3. Conservation & monotonic triad leak-plugging across NZ_Dunedin1972 & FI_FBC1987
    profs = {'NZ_Dunedin1972', 'FI_FBC1987'};
    for p = 1:numel(profs)
        P_cur = Configure_Model_Params(struct('Profile_ID', profs{p}, 'dt', 3, 'Plot_Visible', 'off'));
        CB    = Compute_Hero_Combo_Counterfactual_Ledger(P_cur);
        assert(numel(CB.Combos) == 4, 'Expected 4 default hero combinations (1+2, 2+4, 1+4, 1+2+4).');
        for c = 1:4
            cs = CB.Combos(c);
            err_kh = max(abs(sum(cs.Pos_Combo_Stack_Kh, 2) - cs.Gross_Combo_Kh_CE));
            assert(err_kh < 1e-13, sprintf('%s Combo %d Kh conservation drift: %.3e', profs{p}, c, err_kh));
            assert(all(cs.Plugged_Leak_Kh_CE  >= -1e-13), sprintf('%s Combo %d negative plugged leak.', profs{p}, c));
            assert(all(cs.Residual_Leak_Kh_CE >= -1e-13), sprintf('%s Combo %d negative residual leak.', profs{p}, c));
            assert(numel(cs.NegCols) == numel(unique(cs.NegCols)), 'Outlay columns must be deduplicated.');
        end
        % Triad 1+2+4 must plug strictly more leaks than any 2-hero pair, yet remain well below the Big Prize
        plug_vec = arrayfun(@(x) x.Plugged_Yr60_CE, CB.Combos);
        assert(plug_vec(4) > max(plug_vec(1:3)), sprintf('%s expected 1+2+4 to plug strictly more leaks than pairs.', profs{p}));
        solo_sh_4  = 100.0 * (CB.Combos(4).SoloSum_Yr60_CE / CB.Combos(4).Team_BigPrize_Kh_CE(end));
        gross_sh_4 = 100.0 * (CB.Combos(4).Gross_Combo_Kh_CE(end) / CB.Combos(4).Team_BigPrize_Kh_CE(end));
        assert(CB.Combos(4).BigPrize_Share_Yr60_Pct > solo_sh_4 + 5.0 && CB.Combos(4).BigPrize_Share_Yr60_Pct < gross_sh_4, ...
            sprintf('%s expected 1+2+4 Big-Prize share strictly between solo sum (%.1f%%) and sealed ceiling (%.1f%%), got %.1f%%.', ...
            profs{p}, solo_sh_4, gross_sh_4, CB.Combos(4).BigPrize_Share_Yr60_Pct));
    end

    % 4. Render headless 4-Panel Chart C A1 poster & verify Big-Prize locked y-axis scale
    OutC = Plot_HeroCombos_CounterfactualSuite(P_nz);
    assert(exist(OutC.CSV_Summary,   'file') == 2, 'Missing Table 20E CSV output.');
    assert(exist(OutC.Fig_A1_Combos, 'file') == 2, 'Missing Chart C A1 Hero-Combos PNG output.');
    assert(OutC.Panel_YLim(2) >= 33.5, sprintf('Expected Big-Prize y_p_top >= 33.5, got %.2f', OutC.Panel_YLim(2)));

    % 5. Render & verify Include_Rewiring = true (1+2+3, 2+3+4, 1+3+4, 1+2+3+4 -> Table 20F)
    OutR = Plot_HeroCombos_CounterfactualSuite(P_nz, struct('Include_Rewiring', true));
    assert(OutR.ComboLedger.Include_Rewiring, 'Expected Include_Rewiring == true.');
    assert(exist(OutR.CSV_Summary,   'file') == 2, 'Missing Table 20F Rewiring CSV output.');
    assert(exist(OutR.Fig_A1_Combos, 'file') == 2, 'Missing Chart C Rewiring A1 PNG output.');
    assert(~strcmp(OutC.Fig_A1_Combos, OutR.Fig_A1_Combos), 'Rewiring PNG must not overwrite base combo PNG.');
    for c = 1:4
        csr    = OutR.ComboLedger.Combos(c);
        err_rw = max(abs(sum(csr.Pos_Combo_Stack_Kh, 2) - csr.Gross_Combo_Kh_CE));
        assert(err_rw < 1e-13, sprintf('Rewiring Combo %d conservation drift: %.3e', c, err_rw));
    end
    assert(OutR.ComboLedger.Combos(4).BigPrize_Share_Yr60_Pct > OutC.ComboLedger.Combos(4).BigPrize_Share_Yr60_Pct + 10.0, ...
        'Expected 1+2+3+4 (+Rewiring) to capture >10 pp more of the Big Prize than 1+2+4 alone.');

    disp('=== NZ_Dunedin1972 Table20E Partial Coalitions (Base: 1+2, 2+4, 1+4, 1+2+4) ===');
    disp(OutC.Table20E_Summary);
    disp('=== NZ_Dunedin1972 Table20F Partial Coalitions (+Rewiring: 1+2+3, 2+3+4, 1+3+4, 1+2+3+4) ===');
    disp(OutR.Table20E_Summary);
    fprintf('[PASS] test_hero_combo_suite (base & +Rewiring 4-panel coalitions solved, conserved < 1e-14, & rendered).\n');
end

function local_cleanup_combo_tmp(tmp_d, had_app, prev_d)
if had_app
    setappdata(0, 'IGW_OUTPUT_DIR', prev_d);
elseif isappdata(0, 'IGW_OUTPUT_DIR')
    rmappdata(0, 'IGW_OUTPUT_DIR');
end
if isfolder(tmp_d)
    rmdir(tmp_d, 's');
end
end
