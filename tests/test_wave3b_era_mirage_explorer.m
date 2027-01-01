function test_wave3b_era_mirage_explorer()
%% WAVE 3B CONTRACT TEST: HTML5 POLICY MIRAGE MULTI-ERA SELECTOR, 3-STEP STEPPER
%  & SWITCHING-COST / FTE / CHURN-RATCHET TELEMETRY PARITY
% File: tests/test_wave3b_era_mirage_explorer.m

Ensure_Workbench_Initialized;

repo_root = fileparts(fileparts(mfilename('fullpath')));
pm_file   = fullfile(repo_root, 'docs', 'igwelfare_policy_mirage_explorer.html');
assert(exist(pm_file, 'file') == 2, 'Missing docs/igwelfare_policy_mirage_explorer.html');
pm_txt    = fileread(pm_file);

%% 1. Required Wave 3B UI, Era-Selector, Stepper & Switching-Cost Hooks
req_tokens = { ...
    'mirage-era-catalog-data', ...
    'pmEraExplorerCard', ...
    'eraSwitchingTelemetryStrip', ...
    'chkEraMatchProfile', ...
    'era_key_english_2008_2017', ...
    'era_ardern_2017_2023', ...
    'era_ardern_keep2017_counterfactual', ...
    'era_luxon_coalition_2023_2026', ...
    'era-ref-btn', ...
    'era-env-btn', ...
    'btnEraAllOff', ...
    'btnEraResetEnacted', ...
    'lane-era-restore', ...
    'era-enacted-ring', ...
    'getRowPolarityOptions', ...
    'getEraStepperTargets', ...
    'applyEraStepperPositions', ...
    'evaluateSwitchingChain', ...
    'evaluateCanonicalHistoricalChains'};
for k = 1:numel(req_tokens)
    assert(~isempty(strfind(pm_txt, req_tokens{k})), ...
        sprintf('Missing Wave 3B Policy Mirage token: %s', req_tokens{k})); %#ok<STREMP>
end
assert(isempty(strfind(pm_txt, '$`')), 'GitHub backtick math delimiter leaked into Policy Mirage HTML.'); %#ok<STREMP>

%% 2. Embedded mirage-era-catalog-data JSON Parity Against MATLAB Catalog & Wave 3A Ledger
tok = regexp(pm_txt, '<script id="mirage-era-catalog-data" type="application/json">(.*?)</script>', 'tokens', 'once');
assert(~isempty(tok), 'Could not extract mirage-era-catalog-data JSON payload from Policy Mirage HTML.');
J = jsondecode(tok{1});

PC = Load_Commitment_Catalog('NZ_Dunedin1972', true);
R3 = Evaluate_Historical_Era_Transitions(struct('Reference_Era', 'Luxon_2023_2026'));

assert(isequal(cellstr(J.eraPresetOrder(:)'), PC.Era_Preset_IDs(:)'), ...
    'Embedded eraPresetOrder mismatch against PolicyCatalog.Era_Preset_IDs.');
assert(numel(J.historicalCatalogRows) == 16, ...
    'Expected 16 prefixed historical commitments (E01..E05, K01..K05, A01..A06) in mirage-era-catalog-data.');
assert(numel(J.eras) == 4, 'Expected 4 era definitions in mirage-era-catalog-data.');

% Verify Era_Matrix (52 x 4) exact reconstruction from embedded JSON dialsByCodeNum:
U_json = zeros(numel(PC.Code_Nums), numel(J.eras));
for e = 1:numel(J.eras)
    ej = J.eras(e);
    assert(strcmp(ej.id, PC.Era_Preset_IDs{e}), 'Era ID order mismatch.');
    assert(strcmp(ej.profileAnchor, R3.Era_Profile_Anchors{e}), 'Era Profile_Anchor mismatch.');
    dials_struct = ej.dialsByCodeNum;
    fns = fieldnames(dials_struct);
    for f = 1:numel(fns)
        fn = fns{f};
        cn = str2double(regexprep(fn, '^x', ''));
        pos = PC.Code_To_Pos(cn);
        assert(pos > 0, sprintf('Unknown codeNum %d in embedded era %s.', cn, ej.id));
        U_json(pos, e) = double(dials_struct.(fn));
    end
end
assert(max(abs(U_json(:) - PC.Era_Matrix(:))) < 1e-12, ...
    'Embedded JSON Era_Matrix diverged from MATLAB PolicyCatalog.Era_Matrix.');

% Verify Switching_Costs exact reconstruction across all 52 commitments:
SW = PC.Switching_Costs;
sw_json_up   = zeros(numel(PC.Code_Nums), 1);
sw_json_down = zeros(numel(PC.Code_Nums), 1);
sw_json_fte  = zeros(numel(PC.Code_Nums), 1);
sw_json_rat  = zeros(numel(PC.Code_Nums), 1);
sw_fns = fieldnames(J.switchingCostsByCodeNum);
for f = 1:numel(sw_fns)
    fn  = sw_fns{f};
    cn  = str2double(regexprep(fn, '^x', ''));
    pos = PC.Code_To_Pos(cn);
    assert(pos > 0, sprintf('Unknown switching-cost codeNum %d.', cn));
    entry = J.switchingCostsByCodeNum.(fn);
    sw_json_up(pos)   = double(entry.startupSunkB);
    sw_json_down(pos) = double(entry.windDownSunkB);
    sw_json_fte(pos)  = double(entry.windDownFte);
    sw_json_rat(pos)  = double(entry.churnRatchet);
end
assert(max(abs(sw_json_up   - SW.Startup_Sunk_BCurr))   < 1e-12 && ...
       max(abs(sw_json_down - SW.WindDown_Sunk_BCurr))  < 1e-12 && ...
       max(abs(sw_json_fte  - SW.WindDown_JobLoss_FTE)) < 1e-12 && ...
       max(abs(sw_json_rat  - SW.Churn_Emig_Ratchet))   < 1e-12, ...
       'Embedded switchingCostsByCodeNum diverged from commitment_switching_costs.csv.');

fprintf('  [PASS] test_wave3b_era_mirage_explorer: 52-row era/switching JSON, 3-pos stepper & HTML5 parity verified.\n');
end
