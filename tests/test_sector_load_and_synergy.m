function test_sector_load_and_synergy()
%% UNIT TEST: 5-SECTOR CAPACITY, UTILIZATION BOTTLENECKS, & TOPKIS SYNERGY LEDGER
% File: tests/test_sector_load_and_synergy.m
% Verifies:
%   1. Automated Zero-Magic-Number source audit on Compute_Sector_Load_And_Synergy_Ledger.m
%   2. Exact (< 1e-12) Topkis additive wedge closure across [T x 11] trajectories (OL & CL)
%   3. Relative vs. Absolute Business Paradox & W4 -> W6 supermodularity on NZ_Dunedin1972 & FI_FBC1987
%   4. Clean CSV export into an isolated tempname() directory (zero touch on tests/output/)

setup_igw_paths;
t0 = tic;
fprintf('[TEST] Running test_sector_load_and_synergy...\n');

%% 1. Automated Zero-Magic-Number Literal Audit
ledger_file = fullfile(fileparts(mfilename('fullpath')), '..', 'src', 'ledgers', 'Compute_Sector_Load_And_Synergy_Ledger.m');
audit_zero_magic_literals(ledger_file);
fprintf('  [PASS] Zero-magic-number literal audit passed on Compute_Sector_Load_And_Synergy_Ledger.m.\n');

%% 2. Multi-Jurisdiction Verification (NZ_Dunedin1972 & FI_FBC1987)
profiles = {'NZ_Dunedin1972', 'FI_FBC1987'};
tmp_dir  = tempname();
mkdir(tmp_dir);
cleanup_obj = onCleanup(@() safe_rmdir(tmp_dir));

for p_i = 1:numel(profiles)
    pid = profiles{p_i};
    Out = Compute_Sector_Load_And_Synergy_Ledger(pid, ...
        struct('Write_CSV', true, 'OutputDir', tmp_dir, 'Verbose', false));

    % Verify CSV exports exist in isolated temp dir and are non-empty:
    fns = {'Table45A', 'Table45B', 'Table45C'};
    for f_i = 1:numel(fns)
        cp = Out.CSV_Paths.(fns{f_i});
        assert(exist(cp, 'file') == 2, sprintf('Missing CSV export %s for %s.', fns{f_i}, pid));
        d_info = dir(cp);
        assert(d_info.bytes > 100, sprintf('Empty CSV export %s for %s.', fns{f_i}, pid));
    end

    % Verify exact Topkis additive closure (< 1e-12) in both Open-Loop and Closed-Loop:
    check_topkis_closure(Out.Wedges_OpenLoop,  [pid ' OL']);
    check_topkis_closure(Out.Wedges_ClosedLoop, [pid ' CL']);

    % Verify Relative vs. Absolute Business invariants (Closed-Loop):
    % Regime order: 1 = Doing_Less_Worse, 2 = SS0_LTFM_Drift, 3 = SS2_Core, 4 = SS2_Civic
    T45A = Out.Table45A_RelVsAbs;
    y_priv_worse = T45A.Abs_Y_Priv_ExDC_End_CL_BCurr(1);
    y_priv_ss0   = T45A.Abs_Y_Priv_ExDC_End_CL_BCurr(2);
    y_priv_ss2   = T45A.Abs_Y_Priv_ExDC_End_CL_BCurr(3);
    y_priv_civ   = T45A.Abs_Y_Priv_ExDC_End_CL_BCurr(4);
    assert(y_priv_worse < y_priv_ss0 && y_priv_ss0 < y_priv_ss2 && y_priv_ss2 < y_priv_civ, ...
        sprintf('%s failed monotone absolute private output ordering: [%.2f, %.2f, %.2f, %.2f]', ...
        pid, y_priv_worse, y_priv_ss0, y_priv_ss2, y_priv_civ));

    y_s2_worse = T45A.Abs_Y_S2_Tradable_End_CL_BCurr(1);
    y_s2_civ   = T45A.Abs_Y_S2_Tradable_End_CL_BCurr(4);
    assert(y_s2_civ > 2.0 * y_s2_worse, ...
        sprintf('%s expected S2 tradable output under SS2_Civic (%.2f) > 2x Doing_Less_Worse (%.2f).', ...
        pid, y_s2_civ, y_s2_worse));

    % Harrod-Thirlwall BoP ceiling g_B lifts strictly from Doing_Less_Worse -> SS0 -> SS2_Core:
    gb_vec = T45A.Thirlwall_Ceiling_gB_CL_PctYr;
    assert(gb_vec(1) < gb_vec(2) && gb_vec(2) < gb_vec(3), ...
        sprintf('%s failed Thirlwall g_B ordering: [%.3f, %.3f, %.3f]', pid, gb_vec(1), gb_vec(2), gb_vec(3)));

    % Verify pure Topkis supermodularity: W6 (Stewardship x Core) strictly exceeds W4 (Isolated Stewardship)
    % and total supermodular synergy (row 10) is strictly positive:
    T45B = Out.Table45B_TopkisWedges;
    assert(T45B.dY_Priv_ExDC_End_OL_BCurr(7) > T45B.dY_Priv_ExDC_End_OL_BCurr(5), ...
        sprintf('%s expected W6 Stewardship synergy > W4 Isolated Stewardship (OL).', pid));
    assert(T45B.dY_Priv_ExDC_End_CL_BCurr(7) > T45B.dY_Priv_ExDC_End_CL_BCurr(5), ...
        sprintf('%s expected W6 Stewardship synergy > W4 Isolated Stewardship (CL).', pid));
    assert(T45B.dY_Priv_ExDC_End_OL_BCurr(10) > 0 && T45B.dY_Priv_ExDC_End_CL_BCurr(10) > 0, ...
        sprintf('%s expected strictly positive total supermodular cross-sector synergy.', pid));

    % Verify Bottleneck relief (Table 45C): Doing_Less_Worse has higher S4B break-fix & lower physical yield than SS2:
    T45C = Out.Table45C_Bottlenecks;
    assert(T45C.S4B_Emergency_BreakFix_Share_End_Pct(1) > T45C.S4B_Emergency_BreakFix_Share_End_Pct(3), ...
        sprintf('%s expected higher S4B break-fix bottleneck under Doing_Less_Worse.', pid));
    assert(T45C.S4B_Effective_Physical_Yield_End_Pct(3) > T45C.S4B_Effective_Physical_Yield_End_Pct(1), ...
        sprintf('%s expected higher S4B physical delivery yield under SS2.', pid));
    assert(T45C.SecondLaw_Exergy_Gain_Mult_End(3) > T45C.SecondLaw_Exergy_Gain_Mult_End(1), ...
        sprintf('%s expected higher Second-Law exergy multiplier under SS2.', pid));

    % Verify headless ISO PNG rendering via Plot_Sector_Load_And_Synergy in isolated tempname() dir:
    P_Out = Plot_Sector_Load_And_Synergy(pid, struct('OutputDir', tmp_dir, 'DPI', 96, 'LedgerOut', Out));
    assert(exist(P_Out.PNG_Path, 'file') == 2, sprintf('Missing PNG export for %s.', pid));
    p_info = dir(P_Out.PNG_Path);
    assert(p_info.bytes > 10000, sprintf('Unexpectedly small PNG export (%d bytes) for %s.', p_info.bytes, pid));

    fprintf('  [PASS] %s passed all Topkis closure, Thirlwall BoP, bottleneck, and PNG plot assertions.\n', pid);
end

fprintf('[PASS] test_sector_load_and_synergy completed in %.2fs.\n', toc(t0));
end

function check_topkis_closure(W, tag)
fields = {'dY_Priv_End_BCurr', 'dY_Priv_Mid_BCurr', 'dY_S2_End_BCurr', 'dExports_End_BCurr', 'dgB_PctYr'};
for i = 1:numel(fields)
    v = W.(fields{i});
    iso_sum = sum(v(2:5));
    syn_sum = sum(v(6:8));
    sc      = max(1.0, abs(v(11)));
    assert(abs(iso_sum - v(9)) < 1e-12 * sc, sprintf('%s %s isolated sum mismatch.', tag, fields{i}));
    assert(abs(syn_sum - v(10)) < 1e-12 * sc, sprintf('%s %s synergy sum mismatch.', tag, fields{i}));
    assert(abs((v(9) + v(10)) - v(11)) < 1e-12 * sc, sprintf('%s %s total Topkis closure mismatch.', tag, fields{i}));
end
P = W.dY_Priv_Path_Tx11;
sc_p = max(1.0, max(abs(P(:, 11))));
assert(max(abs(sum(P(:, 2:5), 2) - P(:, 9))) < 1e-12 * sc_p, sprintf('%s path isolated sum mismatch.', tag));
assert(max(abs(sum(P(:, 6:8), 2) - P(:, 10))) < 1e-12 * sc_p, sprintf('%s path synergy sum mismatch.', tag));
assert(max(abs((P(:, 9) + P(:, 10)) - P(:, 11))) < 1e-12 * sc_p, sprintf('%s path total closure mismatch.', tag));
end

function audit_zero_magic_literals(filepath)
raw = fileread(filepath);
lines = strsplit(raw, char(10));
allowed = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 100, 1e-12];
for ln = 1:numel(lines)
    s = lines{ln};
    % Strip MATLAB single-quoted strings first, then trailing % comments:
    s_no_str = regexprep(s, '''[^'']*''', '''''');
    pct_idx  = find(s_no_str == '%', 1);
    if ~isempty(pct_idx)
        s_code = s_no_str(1:pct_idx-1);
    else
        s_code = s_no_str;
    end
    % Remove identifier names containing digits without splitting scientific notation like 1e-12:
    s_clean = regexprep(s_code, '(?<![0-9\.])[A-Za-z_][A-Za-z0-9_]*', 'ID');
    toks = regexp(s_clean, '(?<![A-Za-z0-9_\.])([0-9]+(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?)', 'tokens');
    for t_i = 1:numel(toks)
        val = str2double(toks{t_i}{1});
        is_ok = any(abs(val - allowed) <= 1e-15 * max(1.0, abs(val)));
        assert(is_ok, sprintf('Unapproved numeric literal %s on line %d of Compute_Sector_Load_And_Synergy_Ledger.m: %s', ...
            toks{t_i}{1}, ln, strtrim(s)));
    end
end
end

function safe_rmdir(d)
if exist(d, 'dir') == 7
    rmdir(d, 's');
end
end
