function test_se3_sweden_explorers_and_charter()
%% WAVE SE3 CONTRACT TEST: SWEDEN TWIN #3 EXPLORER & FIDUCIARY CHARTER SYNC
% File: tests/test_se3_sweden_explorers_and_charter.m
% Verifies that SE_SCB1987 / Sweden_2025 is wired into scripts/sync_html_explorers.py,
% docs/igwelfare_policy_mirage_explorer.html, docs/igwelfare_clearinghouse_explorer.html,
% docs/igwelfare_sankey_explorer.html, and docs/FIDUCIARY_GOVERNANCE_AND_ASSEMBLY_CHARTER.md.

Ensure_Workbench_Initialized();
igw_root = getappdata(0, 'IGW_ROOT_DIR');

fprintf('Running test_se3_sweden_explorers_and_charter...\n');

sync_txt = fileread(fullfile(igw_root, 'scripts', 'sync_html_explorers.py'));
pm_txt   = fileread(fullfile(igw_root, 'docs', 'igwelfare_policy_mirage_explorer.html'));
ch_txt   = fileread(fullfile(igw_root, 'docs', 'igwelfare_clearinghouse_explorer.html'));
sk_txt   = fileread(fullfile(igw_root, 'docs', 'igwelfare_sankey_explorer.html'));
doc_txt  = fileread(fullfile(igw_root, 'docs', 'FIDUCIARY_GOVERNANCE_AND_ASSEMBLY_CHARTER.md'));

assert(~isempty(strfind(sync_txt, 'SE_SCB1987')) && ~isempty(strfind(sync_txt, 'Sweden_2025')), ...
    'sync_html_explorers.py missing SE_SCB1987 / Sweden_2025 registration.');
assert(~isempty(strfind(pm_txt, 'data-prof="Sweden_2025"')) && ...
       ~isempty(strfind(pm_txt, '"Sweden_2025"')) && ...
       ~isempty(strfind(pm_txt, 'data-view="consolidated"')), ...
    'Policy Mirage explorer missing Sweden_2025 button/spec or View F hook.');
assert(~isempty(strfind(ch_txt, 'data-prof="SE_SCB1987"')) && ...
       ~isempty(strfind(ch_txt, '"SE_SCB1987"')), ...
    'Clearinghouse explorer missing SE_SCB1987 button or CH_PROFILES/charter metadata.');
assert(~isempty(strfind(sk_txt, 'data-prof="SE_SCB1987"')) && ...
       ~isempty(strfind(sk_txt, '"Stockholm"')), ...
    'Sankey explorer missing SE_SCB1987 button or Stockholm regional payload.');
assert(~isempty(strfind(doc_txt, 'SE_Grundskola1962 -> SE_SCB1987')), ...
    'Fiduciary Charter missing Twin #3 status section.');

tab_ch   = char(9);
self_txt = fileread(fullfile(igw_root, 'tests', 'test_se3_sweden_explorers_and_charter.m'));
for s = {sync_txt, pm_txt, ch_txt, sk_txt, doc_txt, self_txt}
    assert(isempty(strfind(s{1}, tab_ch)), 'Literal tab found in Wave SE3 synced artifact.');
end

fprintf('[PASS] test_se3_sweden_explorers_and_charter passed all gates.\n');
end
