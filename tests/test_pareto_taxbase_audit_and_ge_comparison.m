function test_pareto_taxbase_audit_and_ge_comparison()
% TEST_PARETO_TAXBASE_AUDIT_AND_GE_COMPARISON Verifies zero-magic-float compliance,
% 0-ULP isolation of newborn CE% and canonical Tables 30/31 Omega_reinv under
% Opts.Enable_ParetoTaxBase_Audit, land-vs.-Guvenen a_f_grid equity rotation, and
% 3-twin x 3-mode Table 45 CSV export inside a disposable tempname directory.

    audit_no_magic_floats('src/ledgers/Compute_Satellite_Spatial_GE_Comparison_Ledger.m');

    tmp_dir = tempname();
    mkdir(tmp_dir);
    Cleanup = onCleanup(@() cleanup_temp_dir(tmp_dir));

    Out_Off = Compute_Satellite_Spatial_GE_Comparison_Ledger(struct( ...
        'Enable_ParetoTaxBase_Audit', false, 'Write_CSV', false));
    Out_On  = Compute_Satellite_Spatial_GE_Comparison_Ledger(struct( ...
        'Enable_ParetoTaxBase_Audit', true,  'Write_CSV', true, 'Output_Dir', tmp_dir));

    T_Off = Out_Off.SummaryTable;
    T_On  = Out_On.SummaryTable;

    assert(height(T_On) == 9, 'Expected 9 rows (3 twins x 3 modes) in Satellite Spatial GE comparison table.');
    assert(isfile(Out_On.CSV_Path), 'Expected Table45 CSV in disposable tempname() directory.');

    % 1. 0-ULP newborn CE%, Table 30 approval, and Table 31 Omega_reinv invariance wrt Pareto audit
    assert(isequal(T_Off.CE_SS1_Pct, T_On.CE_SS1_Pct) && ...
           isequal(T_Off.CE_SS2_Pct, T_On.CE_SS2_Pct), ...
        'sat_pareto_top1_wealth must have 0-ULP zero weight in solved newborn CE%.');
    assert(isequal(T_Off.Table30_Approve_Phased_Pct, T_On.Table30_Approve_Phased_Pct) && ...
           isequal(T_Off.Table31_Omega_Reinv_Wave_BCurr, T_On.Table31_Omega_Reinv_Wave_BCurr), ...
        'Canonical Table 30 approval and Table 31 Omega_reinv must remain 0-ULP invariant.');

    % 2. Per-twin Pareto audit & monotonic 3-mode checks across NZ_Dunedin1972, NZ_GUiNZ2009, FI_FBC1987
    twins = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987'};
    for p = 1:numel(twins)
        pid = twins{p};
        PA  = Out_On.Pareto_Audits.(pid);
        assert(PA.Active && PA.Newborn_CE_Utility_Weight == 0.0 && PA.Omega_Reinv_Audit_Diff_BCurr == 0.0);
        assert(PA.Trust_LookThrough_Recoverable_BCurr > 0.0 && ...
               PA.Trust_LookThrough_Recoverable_BCurr < PA.Trust_Leakage_Gross_BCurr, ...
            sprintf('%s: Expected positive bounded trust-leakage recovery diagnostic.', pid));
        assert(PA.Top1_Share_SS2_Nat < PA.Top1_Share_SS0_Nat && ...
               PA.Top1_Land_Weight_SS2_Nat < PA.Top1_Land_Weight_SS0_Nat && ...
               PA.Guvenen_af_zh_Share_SS2_Nat > PA.Guvenen_af_zh_Share_SS0_Nat, ...
            sprintf('%s: Expected top-1%% compression and land -> Guvenen z_h equity rotation.', pid));

        r_base = (p - 1) * 3 + 1;
        r_b1   = r_base + 1;
        r_b12  = r_base + 2;
        assert(T_On.Delta_CE_SS2_Pct(r_base) == 0.0 && ...
               T_On.Delta_CE_SS2_Pct(r_b1)   >  0.0 && ...
               T_On.Delta_CE_SS2_Pct(r_b12)  >  T_On.Delta_CE_SS2_Pct(r_b1), ...
            sprintf('%s: Expected monotonic SS2 CE%% lift across OFF -> Transit250m -> Joint Satellite GE.', pid));
    end

    fprintf('[PASS] test_pareto_taxbase_audit_and_ge_comparison: 0-ULP Table 30/31 invariance, Pareto/Guvenen audit, & 3-twin CSV verified.\n');
    disp(T_On(:, {'Profile_ID', 'Feedback_Mode', 'CE_SS1_Pct', 'Delta_CE_SS1_Pct', ...
                  'CE_SS2_Pct', 'Delta_CE_SS2_Pct', 'Term_Q_Mult_Primate', ...
                  'Term_L_Rel_Nat', 'Term_Emig_Delta_Nat_PP', 'Table30_Approve_Phased_Pct', ...
                  'Table31_Omega_Reinv_Wave_BCurr', 'Audit_Trust_Recoverable_BCurr'}));
end

function cleanup_temp_dir(d)
    if isfolder(d)
        rmdir(d, 's');
    end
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
