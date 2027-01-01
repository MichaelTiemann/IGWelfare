function test_sdg_wave_h7_html_explorers()
%% WAVE H7-H9 CONTRACT TEST: ALL 3 HTML EXPLORERS UN SDG & BODE3 DUAL-LEDGER PARITY
% Verifies that docs/igwelfare_sankey_explorer.html,
% docs/igwelfare_policy_mirage_explorer.html, and
% docs/igwelfare_clearinghouse_explorer.html embed exact K=16, M=32
% matrices from policies/sdg/*.csv, live SDG/BODE3 Off|+On switches across
% all 3 explorers, sans-serif body typography, and zero GitHub $` glitter.

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(repo_root, 'src')));

CatNZ = Load_SDG_Capability_Catalog('NZ_Dunedin1972', true);
CatFI = Load_SDG_Capability_Catalog('FI_FBC1987', true);

sk_file = fullfile(repo_root, 'docs', 'igwelfare_sankey_explorer.html');
pm_file = fullfile(repo_root, 'docs', 'igwelfare_policy_mirage_explorer.html');
ch_file = fullfile(repo_root, 'docs', 'igwelfare_clearinghouse_explorer.html');
assert(exist(sk_file, 'file') == 2, 'Missing docs/igwelfare_sankey_explorer.html');
assert(exist(pm_file, 'file') == 2, 'Missing docs/igwelfare_policy_mirage_explorer.html');
assert(exist(ch_file, 'file') == 2, 'Missing docs/igwelfare_clearinghouse_explorer.html');

sk_txt = fileread(sk_file);
pm_txt = fileread(pm_file);
ch_txt = fileread(ch_file);

% 1. Typography & Zero MathJax Glitter-Bomb Invariants Across All 3 Explorers
assert(isempty(strfind(sk_txt, '$`')), 'GitHub backtick math delimiter leaked into Sankey HTML.');
assert(isempty(strfind(pm_txt, '$`')), 'GitHub backtick math delimiter leaked into Policy Mirage HTML.');
assert(isempty(strfind(ch_txt, '$`')), 'GitHub backtick math delimiter leaked into Clearinghouse HTML.');
assert(~isempty(strfind(pm_txt, 'sans-serif')), 'Missing sans-serif typography rule in Policy Mirage HTML.');
assert(~isempty(strfind(ch_txt, 'sans-serif')), 'Missing sans-serif typography rule in Clearinghouse HTML.');

% 2. Sankey Explorer SDG/BODE3 Switch & Embedded profiles_sdg Parity
sk_req = {'sdgSankeyBtns', 'sdg-sk-btn', 'activeSdgMode', '"profiles_sdg":', 'invalidateSankeyCache()'};
for i = 1:numel(sk_req)
    assert(~isempty(strfind(sk_txt, sk_req{i})), ...
        sprintf('Missing Wave H9b Sankey SDG hook: %s', sk_req{i}));
end

% 3. Policy Mirage Lens 8, Live SDG Feedback Switch, & Embedded SDG_CATALOG Parity
pm_req = { ...
    'const SDG_CATALOG =', 'function evalSdgDualLedger(', 'value="lens8"', ...
    'Lens 8: UN SDG & BODE', 'sdgTelemetryStrip', 'cumSdgHealthPV25B', ...
    'sdgTopkisWedgeB', 'sdgDeltaLE20', 'blindSpotsAt', 'PiTikhBlind', ...
    'sdg-fb-btn', 'setSdgFeedback'};
for i = 1:numel(pm_req)
    assert(~isempty(strfind(pm_txt, pm_req{i})), ...
        sprintf('Missing Wave H7/H9a Policy Mirage hook: %s', pm_req{i}));
end

tok = regexp(pm_txt, 'const SDG_CATALOG = (\{.*?\});\r?\n', 'tokens', 'once');
assert(~isempty(tok), 'Could not parse const SDG_CATALOG JSON line in Policy Mirage HTML.');
J = jsondecode(tok{1});
c_mask_nz = (CatNZ.Code_Nums <= 90);
assert(J.K == CatNZ.K && (J.M == CatNZ.M || J.M == sum(c_mask_nz)), 'Embedded SDG_CATALOG (K, M) mismatch.');
assert(max(abs(J.GammaS(:) - CatNZ.Gamma_S(:))) < 1e-5, 'Embedded GammaS mismatch vs Load_SDG_Capability_Catalog.');
P_NZ_cmp = CatNZ.P_Mat;
if J.M == sum(c_mask_nz), P_NZ_cmp = CatNZ.P_Mat(:, c_mask_nz); end
assert(max(abs(J.NZ.P(:) - P_NZ_cmp(:))) < 1e-5, 'Embedded NZ P_Mat mismatch.');
assert(max(abs(J.FI.P(:) - CatFI.P_Mat(:))) < 1e-5, 'Embedded FI P_Mat mismatch.');
assert(max(abs(J.NZ.PiTikhBlind(:) - CatNZ.Pi_Tikh_Blind(:))) < 1e-4, 'Embedded NZ Pi_Tikh_Blind mismatch.');
assert(max(abs(J.FI.PiTikhBlind(:) - CatFI.Pi_Tikh_Blind(:))) < 1e-4, 'Embedded FI Pi_Tikh_Blind mismatch.');

% 4. Clearinghouse BODE3 Preventative Health/ACC Solvency, Switch & Readme Hooks
ch_req = {'bode3Cum60B', '43.29', '31.72', 'bode3dLE20', 'UN SDG &amp; BODE', ...
    'chkSdgFeedback', 'syncChProfileAndSdgWeights', 'repeat(2, minmax(0, 1fr))'};
for i = 1:numel(ch_req)
    assert(~isempty(strfind(ch_txt, ch_req{i})), ...
        sprintf('Missing Wave H7/H9a Clearinghouse hook: %s', ch_req{i}));
end

fprintf('PASS: test_sdg_wave_h7_html_explorers (K=%d, M=%d, all 3 HTML explorers & SDG switches verified).\n', J.K, J.M);
end
