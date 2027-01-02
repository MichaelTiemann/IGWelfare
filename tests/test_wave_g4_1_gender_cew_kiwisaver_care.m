function test_wave_g4_1_gender_cew_kiwisaver_care()
%% WAVE G4.1 INTEGRATION TEST: GENDERED 2W CEW, KIWISAVER BALANCE GAP & 168-HR CARE INCIDENCE
% Exercises Compute_Spatial_Welfare_Decomposition & Compute_Gender_Wellbeing_Telemetry
% strictly on the real IGWelfare 5D Bellman + Two-Stage Predictor-Corrector GE stack:
%   1. Zero-Magic-Number Floating-Point Literal Audit on Compute_Gender_Wellbeing_Telemetry.m
%      & Platform-Contract Hygiene (zero gpuArray(, zero bsxfun().
%   2. 0-ULP Baseline Gate Identity when Enable_Gender_PType == false.
%   3. Symmetry Identity (F == M): < 1e-12 zero gender CEW gap (T1/T2/T3), < 1e-12 zero
%      KiwiSaver retirement-entry asset gap, < 1e-12 zero unpaid care-time gap, and match
%      to 4-PType unisex CE tables.
%   4. Empirical Asymmetric Calibration (NZ_Dunedin1972 + FI_FBC1987 + SE_SCB1987 twins):
%      - Simulated age-65 (Jr_int) male-to-female liquid asset / KiwiSaver balance gap lies
%        strictly positive and inside YAML-owned 2026 Te Ara Ahunga Ora / MJW benchmark bounds.
%      - ICATUS/HETUS 168-hr unpaid care-time incidence satisfies exact 168-hr closure
%        (< 1e-13) with strictly positive female-minus-male fertile care-time wedge.
%      - 10x currency-scale invariance (< 1e-12) and 0-ULP non-mutation of DecompOut.

Ensure_Workbench_Initialized;
[~, vec_guard] = enable_vfi_cpu_accel('', {'FORCE_VECTORIZED'}); %#ok<NASGU>

here = fileparts(mfilename('fullpath'));
root = fileparts(here);

%% 1. AUTOMATED ZERO-MAGIC-NUMBER LITERAL AUDIT & PLATFORM HYGIENE
led_file  = fullfile(root, 'src', 'ledgers', 'Compute_Gender_Wellbeing_Telemetry.m');
raw_lines = strsplit(fileread(led_file), sprintf('\n'));
code_only = '';
for k = 1:numel(raw_lines)
    ln = regexprep(raw_lines{k}, '%.*$', '');
    ln = regexprep(ln, '''[^'']*''', '');
    code_only = [code_only, ' ', ln]; %#ok<AGROW>
end
dec_tokens = regexp(code_only, '(?<![A-Za-z0-9_])\d+\.\d+([eE][+-]?\d+)?', 'match');
assert(isempty(dec_tokens), ...
    'Unapproved magic floating-point literal(s) in Compute_Gender_Wellbeing_Telemetry.m: %s', ...
    strjoin(dec_tokens, ', '));

chk_files = { ...
    led_file, ...
    fullfile(root, 'src', 'models', 'Compute_Spatial_Welfare_Decomposition.m')};
gpu_tok = ['gpu', 'Array('];
bsx_tok = ['bsx', 'fun('];
for kf = 1:numel(chk_files)
    fsrc = fileread(chk_files{kf});
    assert(isempty(strfind(fsrc, gpu_tok)) && isempty(strfind(fsrc, bsx_tok)), ...
        'Platform contract violation in %s.', chk_files{kf});
end

%% 2. BUILD REAL COMPACT 5D EXPERIENCE-ASSET GRIDS ON NZ_Dunedin1972
P_base = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), 5);
[Grids_15, jDist_15, P_base] = Build_Resilience_VFI_Grids5D(P_base, 'compact');
Grids_7 = coarsen_compact_asset_rungs(Grids_15, P_base, 7);
jDist_7 = build_init_jdist_from_grids(Grids_7, P_base.Regions);

%% 3. DISABLED GATE (Enable_Gender_PType == false) & SYMMETRY IDENTITY (F == M -> < 1e-12 ZERO GAP)
P_uni = P_base;
P_uni.Enable_Lifecycle_Internal_Migration = true;
P_uni.Enable_Newcomer_Whanau_Ramp         = true;
P_uni.Enable_OE_Return_Migration          = true;
P_uni.Enable_Educator_Supply_Wedge        = true;
P_uni.Enable_Gender_PType                 = false;
P_uni = Apply_Policy_Regime(P_uni, 'SS0');

opts_sym = struct( ...
    'Verbose',                      false, ...
    'Enable_PredictorCorrector_GE', true, ...
    'Enable_Endog_HH_Factor_GE',    true, ...
    'MaxIGIter_SS0',                60, ...
    'MaxIGIter_SSm',                60, ...
    'GE_Predictor_Tol',             2e-3, ...
    'GE_Final_Tol',                 1e-12, ...
    'MaxGEIter_Stage1',             5, ...
    'MaxGEIter_Stage2',             16);

D_uni = Compute_Spatial_Welfare_Decomposition(P_uni, Grids_7, jDist_7, opts_sym);
assert(~isfield(D_uni, 'CE_Stage_F') && ~isfield(D_uni.WelfareResults.SS1, 'ByGender'), ...
    'Unisex Enable_Gender_PType == false must leave DecompOut schema untouched.');
Tel_off = Compute_Gender_Wellbeing_Telemetry(D_uni, Grids_7);
assert(~Tel_off.Enabled, 'Telemetry must report Enabled == false when Enable_Gender_PType == false.');

P_sym = P_uni;
P_sym.Enable_Gender_PType = true;
P_sym.sj_F                = P_uni.sj;
P_sym.sj_M                = P_uni.sj;
P_sym.eta_age_F           = ones(1, P_uni.J);
P_sym.eta_age_M           = ones(1, P_uni.J);
P_sym.omega_ic_mult_F     = 1;
P_sym.omega_ic_mult_M     = 1;
P_sym = Apply_Policy_Regime(P_sym, 'SS0');

D_sym   = Compute_Spatial_Welfare_Decomposition(P_sym, Grids_7, jDist_7, opts_sym);
D_snap  = D_sym;
Tel_sym = Compute_Gender_Wellbeing_Telemetry(D_sym, Grids_7, 'SS1');

assert(isequaln(D_sym, D_snap), 'Compute_Gender_Wellbeing_Telemetry mutated input DecompOut struct.');
assert(Tel_sym.Enabled, 'Telemetry must be enabled when Enable_Gender_PType == true.');

assert(max(abs(Tel_sym.CEW.CE_Stage_Gap_F_Minus_M(:)))  < 1e-12 && ...
       max(abs(Tel_sym.CEW.CE_Quint_Gap_F_Minus_M(:)))  < 1e-12 && ...
       max(abs(Tel_sym.CEW.CE_Tenure_Gap_F_Minus_M(:))) < 1e-12, ...
    'Symmetry (F == M) must yield < 1e-12 zero gender CEW gap across Stage, Quintile, and Tenure.');

assert(abs(Tel_sym.KiwiSaver.SS0.Male_Advantage_Nat_Pct)    < 1e-12 && ...
       abs(Tel_sym.KiwiSaver.Policy.Male_Advantage_Nat_Pct) < 1e-12 && ...
       max(abs(Tel_sym.KiwiSaver.SS0.Male_Advantage_ByReg_Pct)) < 1e-12, ...
    'Symmetry (F == M) must yield < 1e-12 zero retirement-entry KiwiSaver asset gap.');

assert(abs(Tel_sym.CareTime.SS0.CareGap_Fertile_F_Minus_M_HrWk_Nat)    < 1e-12 && ...
       abs(Tel_sym.CareTime.Policy.CareGap_Fertile_F_Minus_M_HrWk_Nat) < 1e-12 && ...
       Tel_sym.CareTime.Max_168Hr_Closure_Resid < 1e-13, ...
    'Symmetry (F == M) must yield < 1e-12 zero care-time gap and < 1e-13 168-hr closure.');

assert(max(abs(D_sym.CE_Stage_F(:)  - D_uni.CE_Stage(:))) < 1e-8 && ...
       max(abs(D_sym.CE_Quint_F(:)  - D_uni.CE_Quint(:))) < 1e-8 && ...
       max(abs(D_sym.CE_Tenure_F(:) - D_uni.CE_Ten(:)))   < 1e-8, ...
    'Symmetric Gender F/M CE tables drifted vs 4-PType unisex.');

%% 4. EMPIRICAL KIWISAVER RETIREMENT-ENTRY ASSET GAP & 168-HR CARE INCIDENCE ON 15-PT COMPACT GRID
P_nz = P_base;
P_nz.Enable_Lifecycle_Internal_Migration = true;
P_nz.Enable_Educator_Supply_Wedge        = true;
P_nz.Enable_Gender_PType                 = true;
P_nz = Apply_Policy_Regime(P_nz, 'SS0');

opts_nz = struct( ...
    'Verbose',                   false, ...
    'MaxIGIter_SS0',             40, ...
    'MaxIGIter_SSm',             40, ...
    'Enable_Endog_HH_Factor_GE', true, ...
    'GE_Predictor_Tol',          2e-3, ...
    'GE_Final_Tol',              1e-6, ...
    'MaxGEIter_Stage1',          4, ...
    'MaxGEIter_Stage2',          6);

D_nz   = Compute_Spatial_Welfare_Decomposition(P_nz, Grids_15, jDist_15, opts_nz);
Tel_nz = Compute_Gender_Wellbeing_Telemetry(D_nz, Grids_15, 'SS1');

fprintf('  [DIAG G4.1 NZ_Dunedin1972] Age-65 KiwiSaver Male Advantage: SS0=%.2f%% (target=%.1f%%, bounds=[%.1f%%, %.1f%%]) -> SS1=%.2f%% | Care Gap F-M: SS0=%.2f hr/wk -> SS1=%.2f hr/wk | Stage3 CE F=%.2f%% vs M=%.2f%%\n', ...
    Tel_nz.KiwiSaver.SS0.Male_Advantage_Nat_Pct, ...
    Tel_nz.KiwiSaver.Target_Male_Advantage_Pct, ...
    Tel_nz.KiwiSaver.Benchmark_Bounds_Pct_2x1(1), ...
    Tel_nz.KiwiSaver.Benchmark_Bounds_Pct_2x1(2), ...
    Tel_nz.KiwiSaver.Policy.Male_Advantage_Nat_Pct, ...
    Tel_nz.CareTime.SS0.CareGap_Fertile_F_Minus_M_HrWk_Nat, ...
    Tel_nz.CareTime.Policy.CareGap_Fertile_F_Minus_M_HrWk_Nat, ...
    Tel_nz.CEW.CE_Stage_Nat_F(end), ...
    Tel_nz.CEW.CE_Stage_Nat_M(end));

assert(Tel_nz.KiwiSaver.SS0.Male_Advantage_Nat_Pct > 0 && ...
       Tel_nz.KiwiSaver.SS0_Within_Benchmark_Bounds, ...
    'NZ_Dunedin1972 simulated age-65 male retirement-asset advantage (%.2f%%) fell outside YAML benchmark bounds [%.1f%%, %.1f%%].', ...
    Tel_nz.KiwiSaver.SS0.Male_Advantage_Nat_Pct, ...
    Tel_nz.KiwiSaver.Benchmark_Bounds_Pct_2x1(1), ...
    Tel_nz.KiwiSaver.Benchmark_Bounds_Pct_2x1(2));
assert(Tel_nz.KiwiSaver.SS0.Precautionary_Longevity_Liq_F_Minus_M_Pct > 0, ...
    'Higher female post-65 longevity sj_F > sj_M should induce positive voluntary precautionary liquid wealth wedge on NZ_Dunedin1972.');

assert(Tel_nz.CareTime.SS0.CareGap_Fertile_F_Minus_M_HrWk_Nat > 0 && ...
       Tel_nz.CareTime.Max_168Hr_Closure_Resid < 1e-13, ...
    'Expected positive female-minus-male unpaid care-time gap and < 1e-13 168-hr closure on NZ_Dunedin1972.');

assert(all(isfinite(Tel_nz.CEW.CE_Stage_F(:))) && all(isfinite(Tel_nz.CEW.CE_Stage_M(:))) && ...
       all(isfinite(Tel_nz.CEW.CE_Quint_F(:))) && all(isfinite(Tel_nz.CEW.CE_Quint_M(:))) && ...
       all(isfinite(Tel_nz.CEW.CE_Tenure_F(:))) && all(isfinite(Tel_nz.CEW.CE_Tenure_M(:))), ...
    'Non-finite gendered CEW entries on NZ_Dunedin1972.');

%% 5. NORDIC TWINS (FI_FBC1987, SE_SCB1987) & 10x CURRENCY-SCALE INVARIANCE
twin_ids = {'FI_FBC1987', 'SE_SCB1987'};
for kt = 1:numel(twin_ids)
    Pt = Configure_TimeGrid_Params(struct('Profile_ID', twin_ids{kt}), 5);
    [Gt, jDt, Pt] = Build_Resilience_VFI_Grids5D(Pt, 'compact');
    Pt.Enable_Lifecycle_Internal_Migration = true;
    Pt.Enable_Educator_Supply_Wedge        = true;
    Pt.Enable_Gender_PType                 = true;
    Pt = Apply_Policy_Regime(Pt, 'SS0');

    Dt_1  = Compute_Spatial_Welfare_Decomposition(Pt, Gt, jDt, opts_nz);
    Tt_1  = Compute_Gender_Wellbeing_Telemetry(Dt_1, Gt, 'SS1');

    assert(Tt_1.KiwiSaver.SS0.Male_Advantage_Nat_Pct > 0 && ...
           Tt_1.KiwiSaver.SS0_Within_Benchmark_Bounds, ...
        'Twin %s simulated retirement-entry asset gap (%.2f%%) fell outside YAML bounds [%.1f%%, %.1f%%].', ...
        twin_ids{kt}, Tt_1.KiwiSaver.SS0.Male_Advantage_Nat_Pct, ...
        Tt_1.KiwiSaver.Benchmark_Bounds_Pct_2x1(1), Tt_1.KiwiSaver.Benchmark_Bounds_Pct_2x1(2));
    assert(Tt_1.CareTime.SS0.CareGap_Fertile_F_Minus_M_HrWk_Nat > 0 && ...
           Tt_1.CareTime.Max_168Hr_Closure_Resid < 1e-13, ...
        'Twin %s failed unpaid care-time positivity or 168-hr closure.', twin_ids{kt});

    % 10x currency rescaling leaves real CEW, percentage asset gaps, and 168-hr care hours invariant (< 1e-12)
    Gt7  = coarsen_compact_asset_rungs(Gt, Pt, 7);
    jDt7 = build_init_jdist_from_grids(Gt7, Pt.Regions);
    Dc_1 = Compute_Spatial_Welfare_Decomposition(Pt, Gt7, jDt7, opts_nz);
    Tc_1 = Compute_Gender_Wellbeing_Telemetry(Dc_1, Gt7, 'SS1');

    Pt_10 = Pt;
    Pt_10.Currency_Base_Scale = 10 * Pt.Currency_Base_Scale;
    Pt_10.GDP_Base_Billions   = 10 * Pt.GDP_Base_Billions;
    Dc_10 = Compute_Spatial_Welfare_Decomposition(Pt_10, Gt7, jDt7, opts_nz);
    Tc_10 = Compute_Gender_Wellbeing_Telemetry(Dc_10, Gt7, 'SS1');

    assert(max(abs(Tc_10.CEW.CE_Stage_F(:) - Tc_1.CEW.CE_Stage_F(:))) < 1e-12 && ...
           max(abs(Tc_10.CEW.CE_Stage_M(:) - Tc_1.CEW.CE_Stage_M(:))) < 1e-12 && ...
           abs(Tc_10.KiwiSaver.SS0.Male_Advantage_Nat_Pct - Tc_1.KiwiSaver.SS0.Male_Advantage_Nat_Pct) < 1e-12 && ...
           abs(Tc_10.CareTime.SS0.CareGap_Fertile_F_Minus_M_HrWk_Nat - Tc_1.CareTime.SS0.CareGap_Fertile_F_Minus_M_HrWk_Nat) < 1e-12, ...
        '10x currency-scale invariance violated on %s.', twin_ids{kt});
end

fprintf('PASS: test_wave_g4_1_gender_cew_kiwisaver_care (2W Gender CEW, KiwiSaver Jr gap, 168-hr care closure & literal audit).\n');
end


function G = coarsen_compact_asset_rungs(G_in, P, n_a1_new)
G       = G_in;
Regions = P.Regions;
a1_new  = 20 * (linspace(0, 1, n_a1_new) .^ (5 / 2))';
for r = 1:numel(Regions)
    ht     = ['HH_', Regions{r}];
    na_old = G_in.n_a.(ht);
    ag_old = G_in.a_grid.(ht);
    rest_g = ag_old((na_old(1) + 1):end);
    G.n_a.(ht)    = [n_a1_new, na_old(2), na_old(3)];
    G.a_grid.(ht) = [a1_new; rest_g];
end
G.simoptions.a_grid = G.a_grid;
end


function jD = build_init_jdist_from_grids(G, Regions)
jD = struct();
for r = 1:numel(Regions)
    ht  = ['HH_', Regions{r}];
    na  = G.n_a.(ht);
    nz  = prod(G.n_z.(ht));
    jd0 = zeros([na, nz]);
    jd0(1, :, :, :) = 1 / prod([na(2:end), nz]);
    jD.(ht) = jd0;
end
end
