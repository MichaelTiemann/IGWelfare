function test_teacher_wage_intensity_ledger()
% TEST_TEACHER_WAGE_INTENSITY_LEDGER
% Verifies upgraded [2B-Spec-Edu1] / Issue #73 Option B Table 26 ledger:
%   1. Automated comment-stripped float-literal hygiene audit (zero magic numbers)
%   2. Accounting conservation, COL stipend bounds, & 22-column CSV export across all 6 profiles
%   3. Gross vs. AHC regional outside-option competitiveness & SS2 rent-cooling response
%   4. Three-way instructional lift decomposition & cross-twin Master's credential ordering
%   5. Educator_Female_Pay_Parity response & pluggable hook passthrough

    Ensure_Workbench_Initialized();

    %% 1. Comment-Stripped Float-Literal Hygiene Audit
    allowed_floats = {'0.0', '1.0', '10.0', '100.0', '1e-6', '1e-9', '1e-12', '1e-14', '1e-15'};
    float_pat = '(?<![A-Za-z0-9_.])(\d+\.\d+(?:[eE][+-]?\d+)?|\d+\.(?![A-Za-z_0-9])|\.\d+(?:[eE][+-]?\d+)?|\d+[eE][+-]?\d+)';
    src_path  = which('Compute_Teacher_Wage_Intensity_Ledger');
    assert(~isempty(src_path), 'Could not locate Compute_Teacher_Wage_Intensity_Ledger.m on path.');
    src_lines = regexp(fileread(src_path), '\r\n|\n|\r', 'split');
    for ln = 1:numel(src_lines)
        code_ln = regexprep(src_lines{ln}, '''[^'']*''', '');
        code_ln = regexprep(code_ln, '%.*$', '');
        toks    = regexp(code_ln, float_pat, 'match');
        for k = 1:numel(toks)
            assert(ismember(lower(toks{k}), allowed_floats), ...
                sprintf('Unapproved float literal "%s" at line %d of Compute_Teacher_Wage_Intensity_Ledger.m.', toks{k}, ln));
        end
    end

    %% 2. Six-Profile Conservation & Isolated 22-Column CSV Contract Check
    All_Profiles = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_Peruskoulu1967', ...
                    'FI_FBC1987', 'SE_Grundskola1962', 'SE_SCB1987'};
    tmp_dir = tempname();
    mkdir(tmp_dir);
    cleanup_obj = onCleanup(@() rmdir(tmp_dir, 's')); %#ok<NASGU>

    Expected_Cols = {'Phase', 'Region_ID', 'Currency_ISO', 'Q_Housing', 'Teacher_Salary_kCurr', ...
        'COL_Stipend_Pct', 'Gross_Edu_PerChild_kCurr', 'Direct_Salary_PerChild_kCurr', ...
        'Site_Turnover_Ovh_kCurr', 'Ovh_Share_Pct', 'Real_FTE_Per100_Children', ...
        'Kaiako_Supply_Deflator', 'G_ECE1_Eff_Converted', 'G_ECE2_Eff_Converted', ...
        'Outside_Wage_kCurr', 'Gross_Comp_Ratio', 'AHC_Comp_Ratio', ...
        'Lift_Pay_Parity', 'Lift_FTE_Intensity', 'Lift_Qual_Pedagogy', ...
        'Total_Instructional_Lift', 'Educator_Female_Pay_Parity'};

    T_Map = struct();
    for p_i = 1:numel(All_Profiles)
        pid = All_Profiles{p_i};
        T_p = Compute_Teacher_Wage_Intensity_Ledger(pid, true, tmp_dir);
        T_Map.(pid) = T_p;

        err_p = max(max(abs((T_p.Salary_Tot_kNZD + T_p.Ovh_Tot_kNZD) - T_p.Spend_Tot_kNZD)));
        assert(err_p < 1e-12, sprintf('Salary + Overhead conservation failed on %s (%.3e).', pid, err_p));

        lift_err = max(max(abs((T_p.Lift_Pay_Parity .* T_p.Lift_FTE_Intensity .* T_p.Lift_Qual_Pedagogy) - T_p.Total_Instructional_Lift)));
        assert(lift_err < 1e-14, sprintf('Three-way multiplicative lift identity failed on %s.', pid));
        assert(max(abs(T_p.Lift_FTE_Intensity(:, 1) - 1.0)) < 1e-14, ...
            sprintf('SS0 Lift_FTE_Intensity must normalize to 1.0 on %s.', pid));

        assert(exist(T_p.CSV_Path, 'file') == 2, sprintf('Missing CSV export for %s.', pid));
        raw_csv = regexp(fileread(T_p.CSV_Path), '\r\n|\n|\r', 'split');
        hdr_tok = strsplit(strtrim(raw_csv{1}), ',');
        assert(isequal(hdr_tok, Expected_Cols), ...
            sprintf('Table 26 22-column header mismatch on %s.', pid));
    end

    T_NZ = T_Map.NZ_Dunedin1972;
    T_FI = T_Map.FI_FBC1987;
    T_SE = T_Map.SE_SCB1987;

    %% 3. Metropolitan COL Stipend, FTE Compression, & AHC Outside-Option Competitiveness
    akl_prem_pct = 100.0 * (T_NZ.W_Teach_kNZD(end, 1) / T_NZ.W_Teach_kNZD(1, 1) - 1.0);
    assert(akl_prem_pct > 2.0 && akl_prem_pct < 8.0, ...
        'Auckland teacher salary stipend over Rural must reflect bounded COL relief (2% to 8%).');

    assert(T_NZ.FTE_Tot_Per100(end, 1) < T_NZ.FTE_Tot_Per100(1, 1), ...
        'High Q_Auckland must compress SS0 real FTE per 100 children below Rural.');
    nz_fte_ratio = T_NZ.FTE_Tot_Per100(end, 1) / T_NZ.FTE_Tot_Per100(1, 1);
    fi_fte_ratio = T_FI.FTE_Tot_Per100(end, 1) / T_FI.FTE_Tot_Per100(1, 1);
    assert(nz_fte_ratio < fi_fte_ratio, ...
        'Auckland SS0 FTE compression relative to Rural must be sharper than Helsinki vs Rural.');

    % Primate metro outside-option squeeze: teacher pay is more compressed in Auckland than in Rural,
    % and AHC competitiveness is tighter than Gross competitiveness in high-Q Auckland
    assert(T_NZ.Gross_Comp_Ratio(end, 1) < T_NZ.Gross_Comp_Ratio(1, 1) && ...
           T_NZ.AHC_Comp_Ratio(end, 1)   < T_NZ.Gross_Comp_Ratio(end, 1), ...
        'Auckland SS0 educator competitiveness must lag Rural and tighten further After Housing Costs.');

    % SS2 rent cooling + statutory pay schedule improves Auckland Kaiako deflator & AHC competitiveness
    assert(T_NZ.Kaiako_Defl(end, 3)    > T_NZ.Kaiako_Defl(end, 1) && ...
           T_NZ.AHC_Comp_Ratio(end, 3) > T_NZ.AHC_Comp_Ratio(end, 1), ...
        'SS2 land-value cooling and pay parity must lift Auckland supply deflator and AHC competitiveness.');

    %% 4. Cross-Twin Qualification Ordering & Female Pay-Parity Incidence
    % Finland 1979 Maisterintutkinto mandate > Sweden post-friskola > NZ ISCED-6 SS0 baseline
    assert(T_FI.Lift_Qual_Pedagogy(1, 1) > T_SE.Lift_Qual_Pedagogy(1, 1) && ...
           T_SE.Lift_Qual_Pedagogy(1, 1) > T_NZ.Lift_Qual_Pedagogy(1, 1), ...
        'SS0 qualification lift must reflect OECD Master''s share ordering: FI_FBC1987 > SE_SCB1987 > NZ_Dunedin1972.');

    T_NZ_PayLift = Compute_Teacher_Wage_Intensity_Ledger('NZ_Dunedin1972', false, '', ...
        struct('Teacher_Rel_Wage', 1.12));
    assert(all(T_NZ_PayLift.Educator_Female_Pay_Parity(:, 1) > T_NZ.Educator_Female_Pay_Parity(:, 1)), ...
        'Raising Teacher_Rel_Wage must increase Educator_Female_Pay_Parity across all regions.');

    fprintf('[PASS] test_teacher_wage_intensity_ledger\n');
end
