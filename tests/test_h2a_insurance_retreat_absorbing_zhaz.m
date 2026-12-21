function test_h2a_insurance_retreat_absorbing_zhaz()
%% WAVE H2-A VERIFICATION: ABSORBING HAZARD-ZONE STATE (z_haz), CAT-3 BUYOUT & LITERAL AUDIT
% File: tests/test_h2a_insurance_retreat_absorbing_zhaz.m

this_dir = fileparts(mfilename('fullpath'));
root_dir = fileparts(this_dir);
addpath(root_dir);
setup_igw_paths();

fprintf('=== Running Wave H2-A Endogenous Insurance Retreat & Absorbing z_haz Tests ===\n');

%% 1. Twin YAML Schema, SS0 Zero-Retreat Invariant & Absorbing Pi_Haz_2x2xR(2, 1, :) == 0
profs_all = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987', 'FI_Peruskoulu1967'};
for k = 1:numel(profs_all)
    pid = profs_all{k};
    DS5 = Load_Empirical_Profile(pid, '5reg');
    Sp5 = Load_Resilience_And_Shock_Spec(DS5);
    assert(isfield(Sp5, 'Insurance_Retreat') && isstruct(Sp5.Insurance_Retreat), ...
        sprintf('Missing Spec.Insurance_Retreat for %s.', pid));
    assert(~logical(Sp5.Insurance_Retreat.Enable_Insurance_Retreat_Default), ...
        sprintf('Enable_Insurance_Retreat_Default must be false for %s.', pid));

    s_ss0_mat = repmat(double(Sp5.Slack.S_SS0_Init_5(:)'), 5, 1);
    w_eq      = ones(1, 7) / 7.0;
    Hz0 = Compute_Insurance_Retreat_Spec_And_Markov( ...
        Sp5, s_ss0_mat, s_ss0_mat, ones(5, 1), w_eq, ones(5, 1), double(Sp5.Slack.Phi5_S5_Local_StandAlone), 3.0);
    assert(max(abs(Hz0.p_Retreat_Period_Reg)) == 0.0, ...
        sprintf('%s must have exact zero retreat probability at unperturbed SS0 slack.', pid));
    assert(Hz0.Pi_Haz_LowerLeft_MaxAbs == 0.0 && Hz0.Pi_Haz_RowSum_MaxErr < 1e-14, ...
        sprintf('%s Pi_Haz_2x2xR Markov conservation/absorbing check failed.', pid));

    s_low_mat = s_ss0_mat;
    s_low_mat(1, 1:2) = 0.08;
    Hz_Loc = Compute_Insurance_Retreat_Spec_And_Markov( ...
        Sp5, s_low_mat, s_ss0_mat, 0.35 * ones(5, 1), w_eq, 2.0 * ones(5, 1), double(Sp5.Slack.Phi5_S5_Local_StandAlone), 3.0);
    Hz_Cat = Compute_Insurance_Retreat_Spec_And_Markov( ...
        Sp5, s_low_mat, s_ss0_mat, 0.35 * ones(5, 1), w_eq, 2.0 * ones(5, 1), double(Sp5.Slack.Phi5_S5_National_Grant_SS1), 3.0);
    assert(Hz_Loc.p_Retreat_Period_Reg(1) > 0.0 && Hz_Loc.Pi_Haz_2x2xR(2, 1, 1) == 0.0, ...
        sprintf('%s stressed sub-cell must activate absorbing retreat with Pi_Haz_2x2xR(2,1,1)==0.', pid));
    assert(Hz_Cat.Net_Collateral_Haircut_Reg(1) < Hz_Loc.Net_Collateral_Haircut_Reg(1), ...
        sprintf('%s Cat-3 buyout (Phi_5=1) must reduce net collateral haircut vs Local_StandAlone.', pid));
end
fprintf('  [PASS] Gate 1: Twin YAML schema, SS0 zero-retreat invariant, and 3D absorbing Pi_Haz_2x2xR(2,1,:)==0 verified.\n');

%% 2. Grid Builder 1.0x Preservation vs 2.0x Kronecker Expansion (NZ & FI)
for kt = 1:2
    pid = profs_all{2 * kt - 1};
    P_c = Configure_Model_Params(struct('Profile_ID', pid, 'Spatial_Mode', '5reg'));
    P0  = Configure_Model_Params(struct('Profile_ID', pid, 'Spatial_Mode', '5reg', ...
        'dt', round(double(P_c.dt)), 'n_z_pts', round(double(P_c.n_z_pts))), ...
        round(double(P_c.dt)), round(double(P_c.n_z_pts)), [], [], 'SS0');
    [G_off, ~,     ~, Meta_off] = Build_Resilience_VFI_Grids5D(P0, 'compact');
    [G_on,  jD_on, ~, ~]        = Build_Resilience_VFI_Grids5D(P0, 'compact', ...
        struct('Enable_Insurance_Retreat_Overlay', true, 'p_Retreat_Period_Reg', [0.15, 0, 0, 0, 0]));
    hk1 = ['HH_', P0.Regions{1}];
    assert(isequal(Meta_off.Canonical_Dims_4D, [61, 7, 9, 7]), 'Canonical_Dims_4D drift.');
    assert(G_on.n_z.(hk1) == 2 * G_off.n_z.(hk1), 'Expected 2.0x exogenous z state count when enabled.');
    assert(abs(sum(jD_on.(hk1)(:)) - 1.0) < 1e-14, 'jDist_Init mass conservation breach.');
    jd_haz_slice = jD_on.(hk1)(:, :, :, (G_off.n_z.(hk1) + 1):end);
    assert(max(abs(jd_haz_slice(:))) == 0.0, 'Initial pre-shock newborn distribution must have 0 mass in z_haz=1.');
end
fprintf('  [PASS] Gate 2: 1.0x [61, 7, 9, 7] baseline & 2.0x absorbing Kronecker grid expansion verified (NZ & FI).\n');

%% 3 & 4. Bellman Exception 0-ULP Invariance, Clean-Slice Parity & Collateral Lock-In Physics
Out_Base = Eval_Spatial_Bellman_Exception('NZ_Dunedin1972', ...
    struct('Grid_Mode', 'compact', 'Exception_Scope', 'on_breach'));
Out_Haz  = Eval_Spatial_Bellman_Exception('NZ_Dunedin1972', ...
    struct('Grid_Mode', 'compact', 'Exception_Scope', 'on_breach', ...
           'Enable_Insurance_Retreat_Overlay', true));

assert(~isfield(Out_Base, 'Insurance_Retreat_Overlay'), ...
    'Default Eval_Spatial_Bellman_Exception must not attach Insurance_Retreat_Overlay.');
assert(isfield(Out_Haz, 'Insurance_Retreat_Overlay'), ...
    'Opt-in Eval_Spatial_Bellman_Exception must attach Insurance_Retreat_Overlay.');

ulp_43c = max_table_numeric_diff(Out_Base.Table43C, Out_Haz.Table43C);
assert(ulp_43c == 0.0, sprintf('Table 43C 0-ULP baseline invariance breached (diff = %.3e).', ulp_43c));

Ov = Out_Haz.Insurance_Retreat_Overlay;
TH = Ov.Table43C_Insurance_Retreat;
assert(Ov.Zero_ULP_B0_CleanSlice_MaxDiff < 1e-13, ...
    sprintf('Clean z_haz=0 slice at p_retreat=0 must match 1.0x Sol_B0 within BLAS FMA tol < 1e-13 (got %.3e).', ...
    Ov.Zero_ULP_B0_CleanSlice_MaxDiff));
assert(Ov.B0_HazZone_Pop_MaxPct == 0.0, ...
    'Unperturbed B0 solve must have exact 0%% population in z_haz = 1.');
assert(abs(Ov.Kronecker_State_Ratio_vs_Canon - 2.0) < 1e-12, ...
    'Expected 2.0x Kronecker state ratio relative to 4D baseline.');
assert(Ov.Max_Markov_RowSum_Err < 1e-13 && Ov.Max_Pi_Haz_LowerLeft_Abs == 0.0, ...
    'Markov row-sum or absorbing Pi_Haz_2x2xR(2,1,:)==0 violated.');

for r = 1:height(TH)
    assert(TH.HazZone_PopShare_LocalStandAlone_Pct(r) > TH.HazZone_PopShare_Cat3_Pct(r) && ...
           TH.HazZone_PopShare_Cat3_Pct(r) > 0.0, ...
        sprintf('Event %s must exhibit higher trapped hazard-zone occupancy under Local_StandAlone vs Cat-3 Buyout.', ...
        TH.Event_ID{r}));
    assert(TH.Collateral_Locked_LocalStandAlone_Pct(r) > TH.Collateral_Locked_Cat3_Pct(r), ...
        sprintf('Event %s must exhibit stronger underwater collateral lock-in under Local_StandAlone vs Cat-3 Buyout.', ...
        TH.Event_ID{r}));
    assert(TH.HazZone_OutMig_LocalStandAlone_Pct(r) < TH.HazZone_OutMig_Cat3_Pct(r), ...
        sprintf('Event %s collateral lock-in must attenuate z_haz=1 out-migration vs funded Cat-3 Buyout.', ...
        TH.Event_ID{r}));
    assert(TH.Epicentre_CE_LocalRetreat_Pct(r) < TH.Epicentre_CE_Cat3_Buyout_Pct(r), ...
        sprintf('Event %s epicentre welfare must be worse under uncompensated Local_StandAlone retreat than Cat-3 Buyout.', ...
        TH.Event_ID{r}));
    assert(TH.Epicentre_CE_LocalRetreat_Pct(r) < Out_Base.Table43C.Epicentre_CE_vs_B0_LocalFiscal_Pct(r), ...
        sprintf('Event %s endogenous insurance retreat must deepen epicentre CE loss beyond Horizon-1 LocalFiscal alone.', ...
        TH.Event_ID{r}));
    fprintf('  [PASS] Gate 3-4 (%s | %s): B0SliceDiff=%.2e, HazPop=%.1f%% (Loc) vs %.1f%% (Cat3), HazOutMig=%.2f%% vs %.2f%%, CE=%.2f%% (LocRet) vs %.2f%% (H1-LocFis) vs %.2f%% (Cat3).\n', ...
        TH.Event_ID{r}, TH.Epicentre_Region_ID{r}, Ov.Zero_ULP_B0_CleanSlice_MaxDiff, ...
        TH.HazZone_PopShare_LocalStandAlone_Pct(r), TH.HazZone_PopShare_Cat3_Pct(r), ...
        TH.HazZone_OutMig_LocalStandAlone_Pct(r), TH.HazZone_OutMig_Cat3_Pct(r), ...
        TH.Epicentre_CE_LocalRetreat_Pct(r), Out_Base.Table43C.Epicentre_CE_vs_B0_LocalFiscal_Pct(r), ...
        TH.Epicentre_CE_Cat3_Buyout_Pct(r));
end

%% 5. Vectorized Zero-Magic-Number Literal Audit on All New Wave H2-A Modules
h2a_files = { ...
    fullfile(root_dir, 'src', 'ledgers', 'ReturnFn_SpatialHH_HazardRetreat.m'), ...
    fullfile(root_dir, 'src', 'ledgers', 'Compute_Insurance_Retreat_Spec_And_Markov.m'), ...
    fullfile(root_dir, 'src', 'ledgers', 'Eval_Insurance_Retreat_Bellman_Overlay.m')};

for kf = 1:numel(h2a_files)
    bad_lits = audit_unapproved_numeric_literals_vec(h2a_files{kf});
    [~, fn_short, ext_s] = fileparts(h2a_files{kf});
    assert(isempty(bad_lits), ...
        sprintf('Unapproved numeric literals in %s%s: %s', fn_short, ext_s, strjoin(bad_lits, ', ')));
end
fprintf('  [PASS] Gate 5: Zero unapproved numeric literals across all 3 Wave H2-A modules.\n');
fprintf('=== ALL WAVE H2-A TESTS PASSED ===\n');
end

function dmax = max_table_numeric_diff(T1, T2)
dmax = 0.0;
vn = T1.Properties.VariableNames;
assert(isequal(vn, T2.Properties.VariableNames), 'Table column mismatch.');
for k = 1:numel(vn)
    c1 = T1.(vn{k});
    c2 = T2.(vn{k});
    if isnumeric(c1)
        dmax = max(dmax, max(abs(double(c1(:)) - double(c2(:)))));
    elseif iscell(c1)
        assert(isequal(c1, c2), sprintf('Cell column %s mismatch.', vn{k}));
    end
end
end

function bad = audit_unapproved_numeric_literals_vec(mfile_path)
raw_txt   = fileread(mfile_path);
clean_src = regexprep(raw_txt, '((?<=[A-Za-z0-9_)\]}])'')|(''(''''|[^''\r\n])*'')|(%[^\r\n]*)', ' ');
num_toks  = regexp(clean_src, '(?<![A-Za-z0-9_])([0-9]+(\.[0-9]*)?|\.[0-9]+)([eE][+-]?[0-9]+)?', 'match');
approved  = [0, 1, 2, 3, 4, 5, 7, 10, 100, 1e-6, 1e-9, 1e-11, 1e-12, 1e-13, 1e-14, 1e-15];
if isempty(num_toks)
    bad = {};
    return;
end
vals  = str2double(num_toks(:));
is_ok = any(abs(vals - approved) <= 1e-20, 2);
bad   = unique(num_toks(~is_ok), 'stable');
end
