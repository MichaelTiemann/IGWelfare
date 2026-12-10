function test_cr4_monograph_parity()
%% WAVE CR4 AUTOMATED MONOGRAPH, GLOSSARY & GFM/MATHJAX PARITY GATE
% File: tests/test_cr4_monograph_parity.m
% Verifies across the monograph & reference suite that:
%   1. Live test_*.m count (>= 72) is strictly synchronized across README.md,
%      USER_GUIDE.md, Document 2.md, and Document 2E.md.
%   2. All Wave CR1-CR4 architectural, empirical, and code-to-doc tokens
%      (Local_Government_Overlay, Compute_Local_Rates_And_Infra_Dividend_Ledger.m,
%      Plot_LocalRates_And_InfraDividend.m, 18-line Table 31 Crown-Local split,
%      Consolidated General-Gov vs. CrownOnly Sankey scope, NZ 96% Sector 4B vs.
%      Finland 58% municipal human-capital compact, and exact solved rates/UAGC
%      dividends) appear accurately across README, GLOSSARY, USER_GUIDE,
%      Documents 1A-1E, Documents 2/2A/2B/2E, Finland_Twin_Validation.md, and
%      docs/HANDOFF_COUNCIL_RATES_AND_INFRA_DIVIDEND.md.
%   3. Strict GFM / MathJax hygiene holds across all updated Markdown files
%      (zero tabs, zero raw <sub>/<sup>, zero forbidden macros, zero unrendered
%      MathJax in headings or blockquotes, and zero bare-$ currency glitter bombs).

Ensure_Workbench_Initialized;

here      = fileparts(mfilename('fullpath'));
repo_root = fileparts(here);

%% 1. Live test_*.m Count Parity
t_dir   = dir(fullfile(repo_root, 'tests', 'test_*.m'));
n_tests = numel(t_dir);
assert(n_tests >= 73, sprintf('Expected at least 73 test_*.m files, found %d.', n_tests));

tok_n  = sprintf('`%d`', n_tests);
tok_nn = sprintf('`%d/%d`', n_tests, n_tests);

readme_txt = fileread(fullfile(repo_root, 'README.md'));
ug_txt     = fileread(fullfile(repo_root, 'USER_GUIDE.md'));
doc2_txt   = fileread(fullfile(repo_root, 'Document 2.md'));
doc2e_txt  = fileread(fullfile(repo_root, 'Document 2E.md'));

assert(~isempty(strfind(readme_txt, tok_n)) && ~isempty(strfind(readme_txt, tok_nn)), ...
    sprintf('README.md test count out of sync with live count %d.', n_tests));
assert(~isempty(strfind(ug_txt, tok_n)), ...
    sprintf('USER_GUIDE.md test count out of sync with live count %d.', n_tests));
assert(~isempty(strfind(doc2_txt, sprintf('`%d`-test', n_tests))), ...
    sprintf('Document 2.md test count out of sync with live count %d.', n_tests));
assert(~isempty(strfind(doc2e_txt, tok_n)) && ~isempty(strfind(doc2e_txt, tok_nn)), ...
    sprintf('Document 2E.md test count out of sync with live count %d.', n_tests));

%% 2. Cross-Check Live Solved Ledger Values Against Documented Monograph Anchors
P_nz = Apply_Empirical_Data(Configure_Grid_And_Prefs(struct('Profile_ID', 'NZ_Dunedin1972', 'Spatial_Mode', '5reg')));
L_nz = Compute_Local_Rates_And_Infra_Dividend_Ledger(P_nz, struct('Write_CSV', false));
P_fi = Apply_Empirical_Data(Configure_Grid_And_Prefs(struct('Profile_ID', 'FI_FBC1987', 'Spatial_Mode', '5reg')));
L_fi = Compute_Local_Rates_And_Infra_Dividend_Ledger(P_fi, struct('Write_CSV', false));

yr30_div_nz = round(L_nz.Rates_Dividend_Per_HH_Nat_t(L_nz.Idx_Yr30_PostLaunch));
yr30_div_fi = round(L_fi.Rates_Dividend_Per_HH_Nat_t(L_fi.Idx_Yr30_PostLaunch));
assert(yr30_div_nz == 5858, sprintf('Expected NZ_Dunedin1972 Yr30 Nat Dividend 5858, got %d.', yr30_div_nz));
assert(yr30_div_fi == 4158, sprintf('Expected FI_FBC1987 Yr30 Nat Dividend 4158, got %d.', yr30_div_fi));

%% 3. Monograph & Handoff Anchor Map
anchor_map = { ...
    'README.md', ...
        {'Compute_Local_Rates_And_Infra_Dividend_Ledger.m', 'Plot_LocalRates_And_InfraDividend.m', 'Local_Government_Overlay', '5,858'}; ...
    'GLOSSARY.md', ...
        {'Compute_Local_Rates_And_Infra_Dividend_Ledger.m', 'Local_Government_Overlay', 'tau_rates_prop_reg', 'ebar_UAGC_reg', '5,858', '4,158', 'Valtionosuudet'}; ...
    'USER_GUIDE.md', ...
        {'Compute_Local_Rates_And_Infra_Dividend_Ledger.m', 'Plot_LocalRates_And_InfraDividend.m', 'test_cr1_local_rates_schema_and_parity.m', 'test_cr3_sankey_and_taxbase_rates.m'}; ...
    'Document 1A.md', ...
        {'Regional_Rates_Intensity_5x1', 'Fiscal_Gov_Scope', 'UAGC', '5,858', '7,039', 'Compute_Local_Rates_And_Infra_Dividend_Ledger.m', '58.0%'}; ...
    'Document 1B.md', ...
        {'Fiscal_Gov_Scope', 'Compute_Local_Rates_And_Infra_Dividend_Ledger.m', 'Plot_LocalRates_And_InfraDividend.m', 'LocalRates_And_InfraDividend_2023_2086_Dunedin_22.csv', '9.492B'}; ...
    'Document 1C.md', ...
        {'60.0%', '2.75x', '4,738', '5,858', 'UAGC'}; ...
    'Document 1D.md', ...
        {'Crown_Local_RevShare_Sched', 'UAGC', '5,858', 'Compute_Local_Rates_And_Infra_Dividend_Ledger.m'}; ...
    'Document 1E.md', ...
        {'4.0%', '96.0%', 'Sector 4B'}; ...
    'Document 2.md', ...
        {'Local_Government_Overlay', 'Local Council Rates Dividend'}; ...
    'Document 2A.md', ...
        {'Reactive_BreakFix_Cost_Mult', 'Local_Government_Overlay', 'tau_rates_prop_reg', 'ebar_UAGC_reg', 'Compute_Local_Rates_And_Infra_Dividend_Ledger.m'}; ...
    'Document 2B.md', ...
        {'Fiscal_Gov_Scope', 'getFiscalRibbonNarratives.m', 'Tiaki Wai', 'Compute_Local_Rates_And_Infra_Dividend_Ledger.m', 'Plot_LocalRates_And_InfraDividend.m', '9.492B'}; ...
    'Document 2E.md', ...
        {'Local_Government_Overlay', 'Compute_Local_Rates_And_Infra_Dividend_Ledger.m', 'Plot_LocalRates_And_InfraDividend.m', 'test_cr1_local_rates_schema_and_parity.m'}; ...
    'Finland_Twin_Validation.md', ...
        {'Local_Government_Overlay', 'Compute_Local_Rates_And_Infra_Dividend_Ledger.m', '58.0%', '96.0%', '4,158', 'Valtionosuudet'}; ...
    fullfile('docs', 'HANDOFF_COUNCIL_RATES_AND_INFRA_DIVIDEND.md'), ...
        {'- [x] **Wave CR1', '- [x] **Wave CR2', '- [x] **Wave CR3', '- [x] **Wave CR4', '- [x] **Wave CR5', 'Compute_Regional_Retention_Counterfactual_Ledger.m'}};

for r = 1:size(anchor_map, 1)
    rel_f = anchor_map{r, 1};
    toks  = anchor_map{r, 2};
    fp    = fullfile(repo_root, rel_f);
    assert(exist(fp, 'file') == 2, sprintf('Missing required Wave CR4 file: %s', rel_f));
    txt   = fileread(fp);

    for j = 1:numel(toks)
        assert(~isempty(strfind(txt, toks{j})), ...
            sprintf('Missing Wave CR4 anchor "%s" in %s.', toks{j}, rel_f));
    end

    % Strict GFM & MathJax hygiene check
    assert(isempty(strfind(txt, sprintf('\t'))), sprintf('Tab character in %s.', rel_f));
    assert(isempty(strfind(txt, '<sub>')) && isempty(strfind(txt, '<sup>')), ...
        sprintf('Raw HTML <sub>/<sup> tag in %s.', rel_f));
    assert(isempty(regexp(txt, '\\(operatorname|boldsymbol|bm|pmb|dfrac|tfrac)\>', 'once')), ...
        sprintf('Forbidden MathJax macro in %s.', rel_f));
    assert(isempty(regexp(txt, '(^|\n)\s*#{1,6}\s+[^\n]*\$`', 'once')), ...
        sprintf('Unrendered inline MathJax inside heading in %s.', rel_f));
    assert(isempty(regexp(txt, '(^|\n)\s*>[^\n]*(\$`|\$\$)', 'once')), ...
        sprintf('Unrendered MathJax inside blockquote in %s.', rel_f));

    if ~strcmp(rel_f, fullfile('docs', 'HANDOFF_COUNCIL_RATES_AND_INFRA_DIVIDEND.md'))
        lines = strsplit(txt, sprintf('\n'));
        in_fence = false;
        for ln = 1:numel(lines)
            L  = lines{ln};
            Ls = strtrim(L);
            if strncmp(Ls, '```', 3)
                in_fence = ~in_fence;
                continue;
            end
            if in_fence
                continue;
            end
            L_clean = regexprep(L, '\$`[^`]+`\$|`[^`]+`', '');
            assert(isempty(regexp(L_clean, '(^|[^\\])\$[0-9]', 'once')), ...
                sprintf('Bare currency dollar sign in %s (line %d).', rel_f, ln));
        end
    end
end
end
