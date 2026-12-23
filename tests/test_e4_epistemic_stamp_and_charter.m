function test_e4_epistemic_stamp_and_charter()
%% WAVE FG2 CONTRACT TEST: LAYER E4 EPISTEMIC STAMP & FIDUCIARY GOVERNANCE CHARTER
% File: tests/test_e4_epistemic_stamp_and_charter.m
% Verifies:
%   1. Canonical E1-E4 shorthand expansion, bracketed token support, struct lookup,
%      and 3rd-output metadata struct in igw_epistemic_stamp.m.
%   2. Strict 0-diff backward-compatible passthrough on custom descriptive badges,
%      empty inputs, and headless invisible axis sub-caption stamping.
%   3. Presence, zero-tab hygiene, and structural anchors across
%      docs/FIDUCIARY_GOVERNANCE_AND_ASSEMBLY_CHARTER.md, Document 4.md (§2.1 E4),
%      and Document 1F.md (Sweden Twin #3, Estonia/Denmark benchmarks, Mandates M1-M4).

Ensure_Workbench_Initialized();
igw_root = getappdata(0, 'IGW_ROOT_DIR');

fprintf('Running test_e4_epistemic_stamp_and_charter...\n');

%% Gate 1: Canonical E1-E4 Shorthand & Struct Resolution
exp_badges = { ...
    'E1', '[E1: Accounting & Statutory]'; ...
    'E2', '[E2: Calibrated Structural]'; ...
    'E3', '[E3: Scenario Synthesis]'; ...
    'E4', '[E4: Institutional Governance & Democratic Permission]'};

for k = 1:size(exp_badges, 1)
    code_k  = exp_badges{k, 1};
    badge_k = exp_badges{k, 2};
    full_k  = ['Epistemic Basis: ', badge_k];

    [s_plain, h_empty, meta_k] = igw_epistemic_stamp(code_k);
    assert(isempty(h_empty), 'Single-arg call must return empty graphics handle.');
    assert(strcmp(s_plain, full_k), sprintf('Mismatch on shorthand %s: got %s', code_k, s_plain));
    assert(strcmp(meta_k.Band_Code, code_k), sprintf('Meta Band_Code mismatch on %s', code_k));
    assert(strcmp(meta_k.Badge_Short, badge_k), sprintf('Meta Badge_Short mismatch on %s', code_k));
    assert(numel(meta_k.Valid_Bands) == 4 && strcmp(meta_k.Valid_Bands{4}, 'E4'), 'Valid_Bands must list E1..E4.');

    s_brack = igw_epistemic_stamp(['[', lower(code_k), ']']);
    assert(strcmp(s_brack, full_k), sprintf('Bracketed case-insensitive lookup failed on %s', code_k));

    S_band = struct('Epistemic_Band', code_k);
    assert(strcmp(igw_epistemic_stamp(S_band), full_k), 'Epistemic_Band struct lookup failed.');

    S_nested = struct('Epistemic_Content', struct('Band', code_k));
    assert(strcmp(igw_epistemic_stamp(S_nested), full_k), 'Epistemic_Content.Band lookup failed.');
end
fprintf('  [PASS] Gate 1: Canonical E1-E4 shorthand, struct, and metadata resolution verified.\n');

%% Gate 2: Backward-Compatible Custom Badge Passthrough & Headless Axis Stamping
custom_badge = '[E2: Calibrated Structural | Coupled Hysteresis] + [E4: Assembly Gate]';
S_custom     = struct('Epistemic_Content', struct('Badge_Short', custom_badge));
[s_cust, ~, m_cust] = igw_epistemic_stamp(S_custom);
assert(strcmp(s_cust, ['Epistemic Basis: ', custom_badge]), 'Custom Badge_Short passthrough drifted.');
assert(strcmp(m_cust.Band_Code, 'E2+E4'), sprintf('Composite band inference expected E2+E4, got %s', m_cust.Band_Code));

assert(isempty(igw_epistemic_stamp('')), 'Empty string must return empty stamp.');
assert(isempty(igw_epistemic_stamp(struct())), 'Empty struct must return empty stamp.');
assert(strcmp(igw_epistemic_stamp('Epistemic Basis: [E4: Custom]'), 'Epistemic Basis: [E4: Custom]'), ...
    'Pre-prefixed Epistemic string must not double-prefix.');

fig = figure('Visible', 'off');
cleanup_fig = onCleanup(@() close(fig));
ax = axes('Parent', fig);
[s_ax, h_ax, m_ax] = igw_epistemic_stamp(ax, 'E4');
assert(~isempty(h_ax) && ishandle(h_ax), 'Axis stamp handle was not created.');
assert(strcmp(s_ax, 'Epistemic Basis: [E4: Institutional Governance & Democratic Permission]'), 'Axis stamp text mismatch.');
assert(strcmp(m_ax.Band_Code, 'E4'), 'Axis stamp metadata mismatch.');
fprintf('  [PASS] Gate 2: Legacy E1-E3 passthrough and headless E4 axis stamping verified.\n');

%% Gate 3: Fiduciary Charter, Document 4 §2.1 & Document 1F Anchors + Zero-Tab Hygiene
charter_file = fullfile(igw_root, 'docs', 'FIDUCIARY_GOVERNANCE_AND_ASSEMBLY_CHARTER.md');
doc4_file    = fullfile(igw_root, 'Document 4.md');
doc1f_file   = fullfile(igw_root, 'Document 1F.md');
stamp_file   = fullfile(igw_root, 'src', 'utils', 'igw_epistemic_stamp.m');

check_files = {charter_file, doc4_file, doc1f_file, stamp_file};
for kf = 1:numel(check_files)
    fp = check_files{kf};
    assert(exist(fp, 'file') == 2, sprintf('Missing required Wave FG2 file: %s', fp));
    txt = fileread(fp);
    assert(isempty(strfind(txt, sprintf('\t'))), sprintf('Literal tab character found in %s', fp));
end

txt_ch = fileread(charter_file);
req_ch_tokens = { ...
    '[E4: Institutional Governance & Democratic Permission]', ...
    'Axis 1', 'Axis 2', 'Axis 3', 'Axis 4', 'Axis 5', ...
    'Sweden', 'Locked Twin #3', 'Estonia', 'Denmark', ...
    'M1', 'M2', 'M3', 'M4', 'Table 46', 'Table 47', ...
    'Evidence Over Ideology', 'Frontier'};
for kt = 1:numel(req_ch_tokens)
    tok = req_ch_tokens{kt};
    assert(~isempty(strfind(txt_ch, tok)), sprintf('Charter missing required anchor token: %s', tok));
end

txt_d4 = fileread(doc4_file);
assert(~isempty(strfind(txt_d4, '### 2.1 How Composite Mechanisms Partition Across Tiers (`E1`, `E2`, `E3`, `E4`)')), ...
    'Document 4.md §2.1 heading missing E4.');
assert(~isempty(strfind(txt_d4, '**`E4` — Institutional Governance & Democratic Permission**')), ...
    'Document 4.md §2.1 table missing E4 row.');
assert(~isempty(strfind(txt_d4, 'docs/FIDUCIARY_GOVERNANCE_AND_ASSEMBLY_CHARTER.md')), ...
    'Document 4.md missing link to Fiduciary Governance Charter.');

txt_d1f = fileread(doc1f_file);
assert(~isempty(strfind(txt_d1f, 'docs/FIDUCIARY_GOVERNANCE_AND_ASSEMBLY_CHARTER.md')), ...
    'Document 1F.md missing link to Fiduciary Governance Charter.');
assert(~isempty(strfind(txt_d1f, 'Sweden')), ...
    'Document 1F.md missing locked Sweden Twin #3 reference.');
fprintf('  [PASS] Gate 3: Fiduciary Charter, Document 4 §2.1, and Document 1F anchors verified.\n');

fprintf('[PASS] test_e4_epistemic_stamp_and_charter passed all gates.\n');
end
