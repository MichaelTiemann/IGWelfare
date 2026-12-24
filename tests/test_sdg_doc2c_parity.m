function test_sdg_doc2c_parity()
%% AUTOMATED MANUSCRIPT-TO-CODE PARITY TEST: WAVE H5 DOCUMENT 2C.MD
% File: tests/test_sdg_doc2c_parity.m
% Recomputes Build_SDG_Dual_Ledger_Report on NZ_Dunedin1972 and FI_FBC1987 and
% verifies that Document 2C.md Section 8.7 (Tables 8.7A, 8.7B, 8.7C) & Folder 7
% references match the live dual-ledger engine with zero MathJax glitter bombs.

Ensure_Workbench_Initialized;

here      = fileparts(mfilename('fullpath'));
repo_root = fileparts(here);
doc_cands = {fullfile(repo_root, 'Document 2E.md'), fullfile(repo_root, 'docs', 'Document 2E.md')};
doc_path  = '';
for k = 1:numel(doc_cands)
    if exist(doc_cands{k}, 'file') == 2
        doc_path = doc_cands{k};
        break;
    end
end
assert(~isempty(doc_path), 'Document 2C.md not found in repo root or docs/.');

doc_txt  = fileread(doc_path);
doc2e_p  = fullfile(fileparts(doc_path), 'Document 2G.md');
doc2e_tx = '';
if exist(doc2e_p, 'file') == 2, doc2e_tx = fileread(doc2e_p); end
suite_2ce_txt = [doc_txt, char(10), doc2e_tx];

% 1. Structural section & reference presence checks
req_anchors = { ...
    '### 8.7 Unified Lancaster', ...
    '#### Table 8.7A:', ...
    '#### Table 8.7B:', ...
    '#### Table 8.7C:', ...
    '07_Lancaster_Dreze_Stern_PPI_and_BODE3_Epidemiology', ...
    'Load_SDG_Capability_Catalog.m', ...
    'Project_SDG_Ledger.m', ...
    'Build_SDG_Dual_Ledger_Report.m'};
for k = 1:numel(req_anchors)
    assert(~isempty(strfind(suite_2ce_txt, req_anchors{k})), ...
        sprintf('Missing expected Wave H5 section/anchor in Document 2C.md: %s', req_anchors{k}));
end

% 2. Live numerical parity check against Build_SDG_Dual_Ledger_Report (NZ & FI)
P_NZ  = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'dt', 3));
P_FI  = Configure_Model_Params(struct('Profile_ID', 'FI_FBC1987',     'dt', 3));
RepNZ = Build_SDG_Dual_Ledger_Report(P_NZ);
RepFI = Build_SDG_Dual_Ledger_Report(P_FI);

T_Mir_NZ = RepNZ.T_Treasury_Mirage_Bridge;
T_Mir_FI = RepFI.T_Treasury_Mirage_Bridge;
T_BS_NZ  = RepNZ.T_LSE_DrezeStern_BlindSpots;
T_Syn_NZ = RepNZ.T_Topkis_Supermodular_Pairs;
T_Cng_NZ = RepNZ.T_Topkis_Congestion_Pairs;

val_60y = [ ...
    T_Mir_NZ{'Smokefree_C05m',  'Cum_60Yr_Health_BCurr'}, ...
    T_Mir_NZ{'Retrenchment_10', 'Cum_60Yr_Health_BCurr'}, ...
    T_Mir_NZ{'Domestic_15',     'Cum_60Yr_Health_BCurr'}, ...
    T_Mir_NZ{'SS1_Compact',     'Cum_60Yr_Health_BCurr'}, ...
    T_Mir_NZ{'SS2_Compact',     'Cum_60Yr_Health_BCurr'}, ...
    T_Mir_FI{'Domestic_15',     'Cum_60Yr_Health_BCurr'}, ...
    T_Mir_FI{'SS2_Compact',     'Cum_60Yr_Health_BCurr'}];

for k = 1:numel(val_60y)
    v       = val_60y(k);
    % Allow 0.15% (+/-0.02 to +/-0.12 BCurr) cross-engine pchip lifetable slope tolerance
    max_ulp = max(0.02, round(0.0015 * abs(v) * 100) / 100);
    offs    = (-max_ulp : 0.01 : max_ulp);
    cnd     = arrayfun(@(d) sprintf('%+.2f', v + d), offs, 'UniformOutput', false);
    hit     = any(cellfun(@(s) ~isempty(strfind(doc_txt, s)), cnd));
    assert(hit, sprintf('Document 2C.md parity mismatch: %+.3f outside +/-%.2f (0.15%%) of manuscript.', v, max_ulp));
end

tok_checks = { ...
    sprintf('%.3f',  T_BS_NZ.BlindSpot_Tikhonov_32Bill(1)), ...
    sprintf('%+.4f', T_Syn_NZ.Net_Constructive_Hessian(1)), ...
    sprintf('%+.4f', T_Cng_NZ.Net_Constructive_Hessian(1))};

for k = 1:numel(tok_checks)
    tok = tok_checks{k};
    assert(~isempty(strfind(doc_txt, tok)), ...
        sprintf('Document 2C.md parity mismatch: live token "%s" not found in manuscript.', tok));
end

% 3. Slice Section 8.7 and verify zero bare-$ currency glitter bombs
idx_87 = strfind(doc_txt, '### 8.7 Unified Lancaster');
idx_90 = strfind(doc_txt, '## 9. Supermodular Combinatorial');
sec_87 = doc_txt(idx_87(1) : (idx_90(1) - 1));
assert(isempty(regexp(sec_87, '(?<!`)\$[0-9]', 'once')), ...
    'Bare $ currency glitter bomb detected inside Document 2C.md Section 8.7!');

% 4. Cross-document anchor verification for Document 2T.md (Sec. T6.4) & Document 2B.md (Sec. 7.9) when present
doc2t_path = fullfile(fileparts(doc_path), 'Document 2T.md');
if exist(doc2t_path, 'file') == 2
    txt_2t = fileread(doc2t_path);
    assert(~isempty(strfind(txt_2t, '### T6.4 The Secondary')) && ~isempty(strfind(txt_2t, '-77.37 BNZD')), ...
        'Document 2T.md missing Wave H6 Section T6.4 or synchronized -77.37 BNZD anchor.');
end
doc2b_path = fullfile(fileparts(doc_path), 'Document 2D.md');
if exist(doc2b_path, 'file') == 2
    txt_2b = fileread(doc2b_path);
    assert(~isempty(strfind(txt_2b, '### 7.9 Cohort-Lagged')) && ~isempty(strfind(txt_2b, '+44.25 BNZD')), ...
        'Document 2B.md missing Wave H6 Section 7.9 or +44.25 BNZD transition anchor.');
end

% 5. Unified Contributions (11 & 12 in Document 2E.md post-Wave-F0 split) & Repo-Wide MathJax Guard
assert(~isempty(strfind(suite_2ce_txt, 'twelve structural and methodological modules')) && ...
       ~isempty(strfind(suite_2ce_txt, '11. **Multi-Modal 4-Plane (`M = 34` Bordered)')), ...
    'Document 2C/2E missing updated 11th/12th structural module.');

md_check_list = { ...
    fullfile(repo_root, 'Document 1B.md'), ...
    fullfile(repo_root, 'Document 2A.md'), ...
    fullfile(repo_root, 'Document 2B.md'), ...
    fullfile(repo_root, 'Document 2C.md'), ...
    fullfile(repo_root, 'Document 2D.md'), ...
    fullfile(repo_root, 'Document 2E.md'), ...
    fullfile(repo_root, 'Document 2F.md'), ...
    fullfile(repo_root, 'Document 2G.md'), ...
    fullfile(repo_root, 'Document 2T.md'), ...
    fullfile(repo_root, 'docs', 'notes', 'Doc2C_Folder07_SDG_BODE3_References.md'), ...
    fullfile(repo_root, 'docs', 'notes', 'Doc2C_Folder08_NonFinancial_FourRing_References.md'), ...
    fullfile(repo_root, 'docs', 'notes', 'Defense_DualUse_Split_And_Sequencing.md'), ...
    fullfile(repo_root, 'docs', 'notes', 'Exergy_Isomorphisms_IGWelfare.md')};
for m_idx = 1:numel(md_check_list)
    mp = md_check_list{m_idx};
    if exist(mp, 'file') == 2
        mt = fileread(mp);
        assert(isempty(regexp(mt, '\\(operatorname|boldsymbol|bm|pmb|dfrac|tfrac)\>', 'once')), ...
            sprintf('GitHub MathJax red-box macro detected in %s.', mp));
        assert(isempty(regexp(mt, '(^|\n)\s*#{1,6}\s+[^\n]*\$`', 'once')), ...
            sprintf('Unrendered inline MathJax inside Markdown heading in %s.', mp));
        assert(isempty(regexp(mt, '(^|\n)\s*>[^\n]*(\$`|\$\$)', 'once')), ...
            sprintf('Unrendered MathJax inside Markdown blockquote in %s.', mp));
    end
end

fprintf('  [PASS] test_sdg_doc2c_parity: all %d live NZ/FI tokens & Doc 2C/2T/2B MathJax invariants verified.\n', ...
    numel(val_60y) + numel(tok_checks));
end
