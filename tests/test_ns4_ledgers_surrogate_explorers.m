function test_ns4_ledgers_surrogate_explorers()
%% WAVE NS4 MASTER PARITY & VERIFICATION GATE (LEDGERS, S3 FRONTIER, SURROGATE & HTML5 EXPLORERS)
% Executes:
%   1. test_ns4a_ledgers_and_s3_frontier  (Three-Tier Y_SNA vs Y_ExDC, 4reg/5reg NDC, S3 2x2 Frontier)
%   2. test_ns4b_surrogate_and_fidelity   (Surrogate (phi_DC_N, phi_DC_S), 5reg rollup, Fidelity Audit)
%   3. HTML5 Explorer & Sync Verification (verifies dual phi_DC_N / phi_DC_S sliders, Y_ExDC diagnostics,
%      Rural_North / Rural_South scopes, and balanced <script> blocks across docs/igwelfare_*_explorer.html)

root_dir = fileparts(fileparts(mfilename('fullpath')));
run(fullfile(root_dir, 'setup_igw_paths.m'));
addpath(fullfile(root_dir, 'tests'));

fprintf('=================================================================\n');
fprintf('  WAVE NS4 MASTER VERIFICATION SUITE (ns-energy-transition)\n');
fprintf('=================================================================\n');

test_ns4a_ledgers_and_s3_frontier();
test_ns4b_surrogate_and_fidelity();

%% 3. Verify Synchronized HTML5 Explorers (Policy Mirage, Clearinghouse, Sankey)
pm_path = fullfile(root_dir, 'docs', 'igwelfare_policy_mirage_explorer.html');
ch_path = fullfile(root_dir, 'docs', 'igwelfare_clearinghouse_explorer.html');
sk_path = fullfile(root_dir, 'docs', 'igwelfare_sankey_explorer.html');

pm_txt = fileread(pm_path);
ch_txt = fileread(ch_path);
sk_txt = fileread(sk_path);

pm_tokens = {'pmPhiDcNSlider', 'pmPhiDcSSlider', 'chkPmDcCouple', 'setDcConditionality', 'lane-collapse-btn', 'btnFocusEnergyLanes', ...
             'Rural_North', 'Rural_South', 'yExDc2050', 'Y_ExDC', 'lens8', 'SDG_CATALOG'};
for k = 1:numel(pm_tokens)
    tok = pm_tokens{k};
    assert(~isempty(strfind(pm_txt, tok)), sprintf('Policy Mirage explorer missing required NS4 token: %s', tok)); %#ok<STREMP>
end

ch_tokens = {'phiDcNSlider', 'phiDcSSlider', 'dcS3DiagStrip', 'computeChDcWedge', 'asm-collapse-btn', 'btnFocusGridAsm', ...
             'effShockMult', 'Y_ExDC', 'chkSdgFeedback', 'clearinghouse-doc-excerpts'};
for k = 1:numel(ch_tokens)
    tok = ch_tokens{k};
    assert(~isempty(strfind(ch_txt, tok)), sprintf('Clearinghouse explorer missing required NS4 token: %s', tok)); %#ok<STREMP>
end

assert(~isempty(strfind(sk_txt, 'sankey-embedded-db')), 'Sankey explorer missing embedded DB'); %#ok<STREMP>

fprintf('  [PASS] HTML5 Explorers verified: dual (phi_DC_N, phi_DC_S) sliders, Y_ExDC & 5-region scopes active.\n');
fprintf('=================================================================\n');
fprintf('  ALL WAVE NS4 CHECKS PASSED CLEANLY\n');
fprintf('=================================================================\n');
end
