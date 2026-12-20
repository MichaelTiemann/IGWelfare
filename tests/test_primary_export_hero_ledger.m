function test_primary_export_hero_ledger()
%% UNIT TEST: PRIMARY INDUSTRIES (SECTOR 1) 15-YR EXPORT-DOUBLING HERO LEDGER
% File: tests/test_primary_export_hero_ledger.m
% Verifies:
%   1. Automated Zero-Magic-Number source audit on Compute_Primary_Export_Hero_Ledger.m
%   2. Exact (< 1e-13 relative) 5reg <-> 4reg Aggregate_Rural_Regions commutation across
%      Table46A, [23 x 4] Regional_Metrics_4Reg_Kx4, and Table46B Rural/National rows
%   3. Exact (< 1e-12) S1 + S2_ExDC + DC export closure and L06 gross sub-channel closure
%   4. Cross-jurisdiction (NZ_Dunedin1972 & FI_FBC1987) Hero export-doubling, farm-gate
%      terms-of-trade, council rates dividend, resilience basin, and youth-retention invariants
%   5. Clean CSV export into an isolated tempname() directory (zero touch on tests/output/)

setup_igw_paths;
t0 = tic;
fprintf('[TEST] Running test_primary_export_hero_ledger...\n');

%% 1. Automated Zero-Magic-Number Literal Audit
ledger_file = fullfile(fileparts(mfilename('fullpath')), '..', 'src', 'ledgers', 'Compute_Primary_Export_Hero_Ledger.m');
audit_zero_magic_literals(ledger_file);
fprintf('  [PASS] Zero-magic-number literal audit passed on Compute_Primary_Export_Hero_Ledger.m.\n');

%% 2. Multi-Jurisdiction & 5reg <-> 4reg Commutation Verification (NZ & FI Twins)
profiles = {'NZ_Dunedin1972', 'FI_FBC1987'};
tmp_dir  = tempname();
mkdir(tmp_dir);
cleanup_obj = onCleanup(@() safe_rmdir(tmp_dir));

for p_i = 1:numel(profiles)
    pid = profiles{p_i};

    Out5 = Compute_Primary_Export_Hero_Ledger(pid, ...
        struct('Spatial_Mode', '5reg', 'Write_CSV', true, 'OutputDir', tmp_dir, 'Verbose', false));
    Out4 = Compute_Primary_Export_Hero_Ledger(pid, ...
        struct('Spatial_Mode', '4reg', 'Write_CSV', false, 'Verbose', false));

    % Verify CSV exports exist in isolated temp dir and are non-empty:
    fns = {'Table46A', 'Table46B'};
    for f_i = 1:numel(fns)
        cp = Out5.CSV_Paths.(fns{f_i});
        assert(exist(cp, 'file') == 2, sprintf('Missing CSV export %s for %s.', fns{f_i}, pid));
        d_info = dir(cp);
        assert(d_info.bytes > 100, sprintf('Empty CSV export %s for %s.', fns{f_i}, pid));
    end

    % Verify exact 5reg <-> 4reg commutation (< 1e-13 relative):
    A5 = table2array(Out5.Table46A_ExportDoubling(:, 2:end));
    A4 = table2array(Out4.Table46A_ExportDoubling(:, 2:end));
    rel_err_A = max(abs(A5(:) - A4(:)) ./ max(1.0, abs(A4(:))));
    assert(rel_err_A < 1e-13, ...
        sprintf('%s Table46A 5reg<->4reg commutation drift = %.3e (expected < 1e-13).', pid, rel_err_A));

    M5_4 = Out5.Regional_Metrics_4Reg_Kx4;
    M4_4 = Out4.Regional_Metrics_KxN;
    rel_err_M = max(abs(M5_4(:) - M4_4(:)) ./ max(1.0, abs(M4_4(:))));
    assert(rel_err_M < 1e-13, ...
        sprintf('%s Regional_Metrics 5reg<->4reg commutation drift = %.3e (expected < 1e-13).', pid, rel_err_M));

    % Verify Table46B Rural_Combined..National (rows 3:7 in 5reg) match Rural..National (rows 1:5 in 4reg):
    B5_collapsed = table2array(Out5.Table46B_RegionalDividend(3:7, 2:end));
    B4_direct    = table2array(Out4.Table46B_RegionalDividend(1:5, 2:end));
    rel_err_B    = max(abs(B5_collapsed(:) - B4_direct(:)) ./ max(1.0, abs(B4_direct(:))));
    assert(rel_err_B < 1e-13, ...
        sprintf('%s Table46B collapsed 5reg<->4reg drift = %.3e (expected < 1e-13).', pid, rel_err_B));

    % Verify exact (< 1e-12) export decomposition closure across all [T x 4] trajectories:
    X_sum = Out5.Exports_S1_TxS + Out5.Exports_S2_ExDC_TxS + Out5.Exports_DC_TxS;
    x_err = max(abs(X_sum(:) - Out5.Exports_Tot_TxS(:))) / max(1.0, max(Out5.Exports_Tot_TxS(:)));
    assert(x_err < 1e-12, sprintf('%s failed S1+S2+DC export closure (rel err = %.3e).', pid, x_err));

    % Verify exact (< 1e-12) L06 gross sub-channel closure against Compute_Thirlwall_Mirror_Overlay:
    l06_sum = Out5.L06_Gross_S1_Drag_4_CE_pp + Out5.L06_Gross_Fossil_Rel_4_pp;
    l06_ref = Out5.Thirlwall_Mirror_Bridge.Delta_12x5(6, 1:4);
    assert(max(abs(l06_sum - l06_ref)) < 1e-12, sprintf('%s failed L06 gross sub-channel closure.', pid));

    % Verify Hero Scenario ordering & 2.0x Export-Doubling findings (Table 46A):
    % Row order: 1 = P0_SS0, 2 = P1_Rollback, 3 = P2_S1_Only, 4 = P3_Hero
    T46A = Out5.Table46A_ExportDoubling;
    m15  = T46A.Export_Mult_Yr15_x;
    m30  = T46A.Export_Mult_Yr30_x;
    assert(m15(2) < m15(1) && m15(1) < m15(3) && m15(3) < m15(4), ...
        sprintf('%s failed Yr-15 export multiplier ordering P1 < P0 < P2 < P3.', pid));
    assert(m30(2) < m30(1) && m30(1) < m30(3) && m30(3) < m30(4), ...
        sprintf('%s failed Yr-30 export multiplier ordering P1 < P0 < P2 < P3.', pid));
    assert(m15(2) < 1.0 && m30(2) < 1.0, ...
        sprintf('%s expected P1_Volume_Rollback_Mirage to contract below 1.0x exports.', pid));
    assert(m30(3) > 1.05 && m30(3) < 1.50, ...
        sprintf('%s expected P2 S1-Only electrification to lift >1.05x but plateau <1.50x (got %.3f).', pid, m30(3)));
    assert(m30(4) > 2.00, ...
        sprintf('%s expected P3 Hero Compact to cross 2.0x export-doubling target by Yr 30 (got %.3f).', pid, m30(4)));
    assert(T46A.dX_S2_ExDC_Yr30_BCurr(4) > T46A.dX_S1_Yr30_BCurr(4) && T46A.dX_S1_Yr30_BCurr(4) > 0, ...
        sprintf('%s expected both positive S1 margin lift and larger S2 value-chain scaling under P3.', pid));

    % Harrod-Thirlwall BoP growth ceiling g_B ordering:
    gb30 = T46A.Thirlwall_gB_Yr30_PctYr;
    assert(gb30(2) < gb30(1) && gb30(1) < 0 && gb30(3) > 0 && gb30(4) > 2.0, ...
        sprintf('%s failed Yr-30 Thirlwall g_B invariants: [%.2f, %.2f, %.2f, %.2f].', pid, gb30(1), gb30(2), gb30(3), gb30(4)));

    % Resilience EAD & Natural Basin S2 ordering:
    assert(T46A.Resilience_EAD_GDP_Pct(4) < T46A.Resilience_EAD_GDP_Pct(1) && ...
           T46A.Resilience_EAD_GDP_Pct(1) < T46A.Resilience_EAD_GDP_Pct(2), ...
        sprintf('%s failed Resilience EAD ordering P3 < P0 < P1.', pid));
    assert(T46A.Resilience_S2_NaturalBasin_Idx(4) > T46A.Resilience_S2_NaturalBasin_Idx(1) && ...
           T46A.Resilience_S2_NaturalBasin_Idx(1) > T46A.Resilience_S2_NaturalBasin_Idx(2), ...
        sprintf('%s failed S2 Natural Basin ordering P3 > P0 > P1.', pid));

    % Verify Regional Farm-Gate, Council Rates, L06/L12, and Provincial Talent invariants (Table 46B):
    % 5reg rows: 1 = Rural_North, 2 = Rural_South, 3 = Rural_Combined, 4 = Small, 7 = National
    T46B = Out5.Table46B_RegionalDividend;
    assert(all(T46B.Pi_Trade_Gain_P3_vs_P1_pp(1:4) > 0), ...
        sprintf('%s expected positive Rural/Small Pi_Trade gain under P3 vs P1.', pid));
    assert(all(T46B.Exergy_Gain_P3_Yr30_Mult(1:4) > T46B.Exergy_Gain_P1_Yr30_Mult(1:4)), ...
        sprintf('%s expected higher Rural/Small Second-Law exergy multiplier under P3.', pid));
    assert(all(T46B.Grid_Markup_P3_Yr30(1:4) < T46B.Grid_Markup_P1_Yr30(1:4)), ...
        sprintf('%s expected lower Rural/Small grid oligopoly markup under P3.', pid));
    assert(all(T46B.Rates_Dividend_Yr30_CurrPerHH(1:4) > 0) && ...
           T46B.Rates_Dividend_Yr30_CurrPerHH(3) > T46B.Rates_Dividend_Yr30_CurrPerHH(7), ...
        sprintf('%s expected strictly positive Rural council rates dividend exceeding National mean.', pid));
    assert(T46B.Thirlwall_L06_S1_RER_Drag_CE_pp(3) < 0 && T46B.Thirlwall_L06_Fossil_Relief_CE_pp(3) > 0, ...
        sprintf('%s expected Rural L06 S1 RER drag (<0) offset by fossil-import relief (>0).', pid));
    assert((T46B.Thirlwall_L06_Net_CE_pp(3) + T46B.Thirlwall_L12_ToT_CE_pp(3)) > 0, ...
        sprintf('%s expected net positive Rural external ToT (L06 + L12 > 0).', pid));
    assert(all(T46B.Youth_Emig_P3_Hero_Retained_Pct(3:4) < T46B.Youth_Emig_SupplyOnly_BrainDrain_Pct(3:4)) && ...
           all(T46B.Net_New_Dom_Jobs_P3_vs_SS0_Pct(3:4) > 0), ...
        sprintf('%s expected provincial youth retention and positive net domestic job creation in Rural & Small.', pid));

    % Verify headless ISO PNG rendering via Plot_Primary_Industries_Hero_Dashboard in isolated tempname() dir:
    P_Out = Plot_Primary_Industries_Hero_Dashboard(pid, ...
        struct('Spatial_Mode', '5reg', 'OutputDir', tmp_dir, 'DPI', 96, 'LedgerOut', Out5));
    assert(exist(P_Out.PNG_Path, 'file') == 2, sprintf('Missing PNG export for %s.', pid));
    p_info = dir(P_Out.PNG_Path);
    assert(p_info.bytes > 10000, sprintf('Unexpectedly small PNG export (%d bytes) for %s.', p_info.bytes, pid));

    fprintf('  [PASS] %s passed 5reg<->4reg commutation (%.2e), export doubling, rates, L06, talent, and PNG checks.\n', ...
        pid, max([rel_err_A, rel_err_M, rel_err_B]));
end

fprintf('[PASS] test_primary_export_hero_ledger completed in %.2fs.\n', toc(t0));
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
        assert(is_ok, sprintf('Unapproved numeric literal %s on line %d of Compute_Primary_Export_Hero_Ledger.m: %s', ...
            toks{t_i}{1}, ln, strtrim(s)));
    end
end
end

function safe_rmdir(d)
if exist(d, 'dir') == 7
    rmdir(d, 's');
end
end
