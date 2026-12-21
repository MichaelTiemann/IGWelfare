function test_h2b_rates_cap_three_waters_sidecar()
%% WAVE H2-B VERIFICATION: STATUTORY RATES CAP, THREE-WATERS CARVE-OUT & LITERAL AUDIT
% File: tests/test_h2b_rates_cap_three_waters_sidecar.m

this_dir = fileparts(mfilename('fullpath'));
root_dir = fileparts(this_dir);
addpath(root_dir);
setup_igw_paths();

fprintf('=== Running Wave H2-B Statutory Rates-Cap & Water Carve-Out Sidecar Tests ===\n');

%% 1. Twin YAML Schema, Inheritance & Digest Determinism
profs_all = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987', 'FI_Peruskoulu1967'};
Specs_4   = struct();
for k = 1:numel(profs_all)
    pid = profs_all{k};
    DS4 = Load_Empirical_Profile(pid, '4reg');
    DS5 = Load_Empirical_Profile(pid, '5reg');
    S4  = Load_Resilience_And_Shock_Spec(DS4);
    S5  = Load_Resilience_And_Shock_Spec(DS5);
    assert(isfield(S4, 'Rates_Cap') && isstruct(S4.Rates_Cap), ...
        sprintf('Missing Spec.Rates_Cap for %s.', pid));
    assert(~logical(S4.Rates_Cap.Enable_Rates_Cap_Default), ...
        sprintf('Enable_Rates_Cap_Default must be false for %s.', pid));
    assert(strcmp(S4.Digest, S5.Digest), ...
        sprintf('4reg vs 5reg Spec.Digest mismatch for %s.', pid));
    Specs_4.(pid) = S4;
end
assert(strcmp(Specs_4.NZ_Dunedin1972.Digest, Specs_4.NZ_GUiNZ2009.Digest), ...
    'NZ_GUiNZ2009 must inherit identical resilience_and_shocks.yaml digest from NZ_Dunedin1972.');
assert(strcmp(Specs_4.FI_FBC1987.Digest, Specs_4.FI_Peruskoulu1967.Digest), ...
    'FI_Peruskoulu1967 must inherit identical resilience_and_shocks.yaml digest from FI_FBC1987.');
fprintf('  [PASS] Gate 1: Twin YAML schema, inheritance, and 4reg/5reg Spec.Digest parity verified.\n');

%% 2. Strict 0-ULP Baseline Invariance (Enable_Rates_Cap_Sidecar = false vs true)
L_off = Compute_Local_Rates_And_Infra_Dividend_Ledger('NZ_Dunedin1972');
L_on  = Compute_Local_Rates_And_Infra_Dividend_Ledger('NZ_Dunedin1972', ...
    struct('Enable_Rates_Cap_Sidecar', true));

assert(~isfield(L_off, 'Rates_Cap_Sidecar'), 'Default call must not attach Rates_Cap_Sidecar.');
assert(isfield(L_on, 'Rates_Cap_Sidecar') && isstruct(L_on.Rates_Cap_Sidecar), ...
    'Opt-in call must attach Rates_Cap_Sidecar.');

max_ulp_diff = max_struct_numeric_diff(L_off, rmfield(L_on, 'Rates_Cap_Sidecar'));
assert(max_ulp_diff == 0.0, sprintf('0-ULP baseline invariance violated (max diff = %.3e).', max_ulp_diff));
fprintf('  [PASS] Gate 2: Exact 0-ULP baseline invariance on all Wave CR2 fields (max diff = %.1e).\n', max_ulp_diff);

%% 3 & 4. Pre-Cap Anchor, Dollar Conservation & Two-Margin Economic Physics (NZ & FI Twins)
twin_roots = {'NZ_Dunedin1972', 'FI_FBC1987'};
for kt = 1:numel(twin_roots)
    pid = twin_roots{kt};
    L4  = Compute_Local_Rates_And_Infra_Dividend_Ledger( ...
        struct('Profile_ID', pid, 'Spatial_Mode', '4reg'), ...
        struct('Enable_Rates_Cap_Sidecar', true));
    SC4 = L4.Rates_Cap_Sidecar;
    S0  = SC4.SS0_Capped;
    SR  = SC4.Reform_Capped;

    m_pre = (SC4.Years < SC4.Cap_Transition_Start_Year);
    assert(max(abs(S0.Water_CarveOut_Surcharge_Per_HH_Nat_t(m_pre))) < 1e-12, ...
        sprintf('%s pre-cap water carve-out must be zero.', pid));
    assert(max(abs(S0.Preventive_Cannibalized_Nat_BCurr_t(m_pre))) < 1e-12, ...
        sprintf('%s pre-cap preventive cannibalization must be zero.', pid));
    assert(max(abs(S0.Consolidated_Levy_Per_HH_Nat_t(m_pre) - S0.Uncapped_Total_Rates_Per_HH_Nat_t(m_pre))) < 1e-12, ...
        sprintf('%s pre-cap consolidated levy must match uncapped baseline.', pid));
    assert(SC4.Max_Budget_Conservation_Resid < 1e-11, ...
        sprintf('%s budget conservation residual too large (%.3e).', pid, SC4.Max_Budget_Conservation_Resid));

    assert(S0.Headline_Capped_General_Per_HH_Nat_t(end) < S0.Uncapped_Total_Rates_Per_HH_Nat_t(end), ...
        sprintf('%s SS0 headline general rates must sit below uncapped total rates.', pid));
    assert(SC4.PV_SRTP_WaterCarve_SS0_PerHH_Nat_Curr > 0.0, ...
        sprintf('%s SS0 must exhibit positive Water/Utility carve-out surcharge.', pid));
    assert(SC4.Yr30_SS0_Q1_Regressive_Wedge_pp_Nat > 0.0, ...
        sprintf('%s SS0 water carve-out must raise Q1 regressive fixed-levy %% AHC incidence.', pid));
    assert(SC4.PV_SRTP_Cannibalized_SS0_BCurr > 0.0, ...
        sprintf('%s SS0 must cannibalize Sector 4B preventive renewal under cap squeeze.', pid));
    assert(SC4.Yr60_SS0_Backlog_Penalty_pp_Nat > 0.0 && ...
           S0.S1_Effective_Capped_Nat_t(end) < S0.S1_Effective_Base_Nat_t(end), ...
        sprintf('%s SS0 cannibalization must widen physical backlog and erode S1.', pid));
    assert(SC4.PV_SRTP_AnnualOpLoss_SS0_BCurr > SC4.PV_SRTP_Cannibalized_SS0_BCurr, ...
        sprintf('%s SS0 annual operating drag must exceed raw deferred preventive capex.', pid));

    assert(SC4.PV_SRTP_Cannibalized_Reform_BCurr < SC4.PV_SRTP_Cannibalized_SS0_BCurr, ...
        sprintf('%s Phase2_Reform must attenuate preventive renewal cannibalization vs SS0.', pid));
    assert(SR.Effective_Q1_FixedLevy_PctAHC_Nat_t(end) < S0.Effective_Q1_FixedLevy_PctAHC_Nat_t(end), ...
        sprintf('%s Phase2_Reform must lower Q1 regressive fixed-levy %% AHC burden vs SS0.', pid));

    L5   = Compute_Local_Rates_And_Infra_Dividend_Ledger( ...
        struct('Profile_ID', pid, 'Spatial_Mode', '5reg'), ...
        struct('Enable_Rates_Cap_Sidecar', true));
    S0_5 = L5.Rates_Cap_Sidecar.SS0_Capped;
    comm_err = max([ ...
        max(abs(S0_5.Headline_Capped_General_Per_HH_4Reg_Tx4(:) - S0.Headline_Capped_General_Per_HH_Reg_TxN(:))), ...
        max(abs(S0_5.Uncapped_Water_CCO_Per_HH_4Reg_Tx4(:)      - S0.Uncapped_Water_CCO_Per_HH_Reg_TxN(:))), ...
        max(abs(S0_5.Water_CarveOut_Surcharge_Per_HH_4Reg_Tx4(:)- S0.Water_CarveOut_Surcharge_Per_HH_Reg_TxN(:))), ...
        max(abs(S0_5.Consolidated_Levy_Per_HH_4Reg_Tx4(:)       - S0.Consolidated_Levy_Per_HH_Reg_TxN(:))), ...
        max(abs(S0_5.Effective_Q1_FixedLevy_PctAHC_4Reg_Tx4(:)  - S0.Effective_Q1_FixedLevy_PctAHC_Reg_TxN(:)))]);
    assert(comm_err < 1e-11, sprintf('%s 5reg <-> 4reg commutation error too large (%.3e).', pid, comm_err));
    fprintf('  [PASS] Gate 3-5 (%s): Budget resid=%.2e, 5reg/4reg comm=%.2e, Yr30 Camouflage=%.0f/HH, Q1 Wedge=+%.3f pp, Yr60 BacklogPen=+%.2f pp.\n', ...
        pid, SC4.Max_Budget_Conservation_Resid, comm_err, ...
        SC4.Yr30_SS0_Headline_Camouflage_PerHH_Nat, ...
        SC4.Yr30_SS0_Q1_Regressive_Wedge_pp_Nat, ...
        SC4.Yr60_SS0_Backlog_Penalty_pp_Nat);
end

%% 5B. Local_StandAlone Disaster Debt-Service Squeeze Amplification & Scratch CSV Export
tmp_dir = tempname();
mkdir(tmp_dir);
SC5_Base = Compute_Statutory_Rates_Cap_Sidecar( ...
    struct('Profile_ID', 'NZ_Dunedin1972', 'Spatial_Mode', '5reg'), [], [], ...
    struct('Emergency_Phi5_Mode', 'none'));
SC5_Loc  = Compute_Statutory_Rates_Cap_Sidecar( ...
    struct('Profile_ID', 'NZ_Dunedin1972', 'Spatial_Mode', '5reg'), [], [], ...
    struct('Emergency_Phi5_Mode', 'Local_StandAlone', 'Write_CSV_Rates_Cap', true, 'OutputDir', tmp_dir));

rn_idx  = find(strcmp(SC5_Loc.Regions, 'Rural_North'), 1, 'first');
m_recw  = (SC5_Loc.Years >= 2029) & (SC5_Loc.Years <= 2040);
sq_base = SC5_Base.SS0_Capped.Water_CarveOut_Surcharge_Per_HH_Reg_TxN(m_recw, rn_idx) ...
        + SC5_Base.SS0_Capped.Preventive_Cannibalized_Per_HH_Reg_TxN(m_recw, rn_idx);
sq_loc  = SC5_Loc.SS0_Capped.Water_CarveOut_Surcharge_Per_HH_Reg_TxN(m_recw, rn_idx) ...
        + SC5_Loc.SS0_Capped.Preventive_Cannibalized_Per_HH_Reg_TxN(m_recw, rn_idx);
assert(mean(sq_loc) > mean(sq_base), ...
    'Local_StandAlone municipal disaster debt service must amplify Rural_North cap squeeze.');
assert(~isempty(SC5_Loc.CSV_Path) && exist(SC5_Loc.CSV_Path, 'file') == 2, ...
    'Expected temporary sidecar CSV file was not written.');
delete(SC5_Loc.CSV_Path);
rmdir(tmp_dir);
fprintf('  [PASS] Gate 5B: Rural_North Local_StandAlone debt-service squeeze amplification & isolated temp CSV verified.\n');

%% 6. Vectorized Zero-Magic-Number Literal Audit
sidecar_file = fullfile(root_dir, 'src', 'ledgers', 'Compute_Statutory_Rates_Cap_Sidecar.m');
bad_literals = audit_unapproved_numeric_literals_vec(sidecar_file);
assert(isempty(bad_literals), ...
    sprintf('Unapproved numeric literals found in Compute_Statutory_Rates_Cap_Sidecar.m: %s', ...
    strjoin(bad_literals, ', ')));
fprintf('  [PASS] Gate 6: Zero unapproved numeric literals in Compute_Statutory_Rates_Cap_Sidecar.m.\n');
fprintf('=== ALL WAVE H2-B TESTS PASSED ===\n');
end

function dmax = max_struct_numeric_diff(A, B)
dmax = 0.0;
if isnumeric(A) && isnumeric(B)
    if isempty(A) && isempty(B)
        return;
    end
    assert(isequal(size(A), size(B)), 'Numeric array size mismatch.');
    dmax = max(abs(double(A(:)) - double(B(:))));
elseif islogical(A) && islogical(B)
    dmax = double(any(A(:) ~= B(:)));
elseif istable(A) && istable(B)
    vn = A.Properties.VariableNames;
    assert(isequal(vn, B.Properties.VariableNames), 'Table column mismatch.');
    for k = 1:numel(vn)
        dmax = max(dmax, max_struct_numeric_diff(A.(vn{k}), B.(vn{k})));
    end
elseif isstruct(A) && isstruct(B)
    fns = fieldnames(A);
    assert(isequal(sort(fns), sort(fieldnames(B))), 'Struct field mismatch.');
    for k = 1:numel(fns)
        dmax = max(dmax, max_struct_numeric_diff(A.(fns{k}), B.(fns{k})));
    end
elseif iscell(A) && iscell(B)
    assert(isequal(size(A), size(B)), 'Cell size mismatch.');
    for k = 1:numel(A)
        dmax = max(dmax, max_struct_numeric_diff(A{k}, B{k}));
    end
elseif (ischar(A) || isstring(A)) && (ischar(B) || isstring(B))
    dmax = double(~strcmp(char(A), char(B)));
end
end

function bad = audit_unapproved_numeric_literals_vec(mfile_path)
raw_txt   = fileread(mfile_path);
clean_src = regexprep(raw_txt, '((?<=[A-Za-z0-9_)\]}])'')|(''(''''|[^''\r\n])*'')|(%[^\r\n]*)', ' ');
num_toks  = regexp(clean_src, '(?<![A-Za-z0-9_])([0-9]+(\.[0-9]*)?|\.[0-9]+)([eE][+-]?[0-9]+)?', 'match');
approved  = [0, 1, 2, 3, 4, 10, 100, 1e-6, 1e-9, 1e-11, 1e-12, 1e-13, 1e-14, 1e-15];
if isempty(num_toks)
    bad = {};
    return;
end
vals  = str2double(num_toks(:));
is_ok = any(abs(vals - approved) <= 1e-20, 2);
bad   = unique(num_toks(~is_ok), 'stable');
end
