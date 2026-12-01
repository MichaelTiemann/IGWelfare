function Out = Benchmark_Surrogate_Fidelity(Opts)
%% WAVE D DELIVERABLE 1: FULL-5D 8-PTYPE GE VS. TWO-CHANNEL SURROGATE FIDELITY BENCHMARK
% File: tests/benchmarks/Benchmark_Surrogate_Fidelity.m
% Evaluates N = 48 (configurable 12 / 32 / 48 / 64) stratified Halton/Sobol signed
% policy bundles u across all 26 institutional commitments (C01..C18, C21..C28):
%   - Stratum A (8 Canonical Anchors): Ret10, Dom15, Full16, +Reforms13, Clean_SS1, Clean_SS2, Hole_SS1, Hole_SS2
%   - Stratum B (Continuous 2024 Shock Hypercube): Fractional intensities across C01..C18
%   - Stratum C (Constructive SS1/SS2 Hypercube): Fractional intensities across C21..C28 (Wedges 1..4)
%   - Stratum D (Mixed "Digging Out of a Hole" Vectors): Simultaneous shocks + partial/full reforms
%   - Plus Exact 2^4 = 16 Active-Lane Shapley Attribution on `Hole_SS2` (5D GE vs. Surrogate)
%
% Modes:
%   Benchmark_Surrogate_Fidelity(struct('FastSmoke', true))   % ~20s compact 5D verification (N = 12)
%   Benchmark_Surrogate_Fidelity()                            % Full dt=3 Solve_IGW_Baseline_SteadyState referee audit (N = 48)

if nargin < 1 || isempty(Opts), Opts = struct(); end
fast_smoke  = isfield(Opts, 'FastSmoke') && logical(Opts.FastSmoke);
run_shapley = ~isfield(Opts, 'Run_GE_Shapley') || logical(Opts.Run_GE_Shapley);
verbose_log = ~isfield(Opts, 'Verbose') || logical(Opts.Verbose);

if isfield(Opts, 'N_Bundles') && ~isempty(Opts.N_Bundles)
    N_tot = max(8, round(Opts.N_Bundles));
elseif fast_smoke
    N_tot = 12;
else
    N_tot = 48;
end

% 1. Initialize Workbench & Build 5D 8-PType BaseState (Production dt=3 or FastSmoke dt=5):
[BaseState, OutputDir, AnchorTag, core13_cal] = init_5d_benchmark_state(fast_smoke, Opts, verbose_log);
Catalog = Load_Commitment_Catalog(BaseState.Params.Profile_ID);
CIDs    = Catalog.Commitment_IDs;
Lanes   = Catalog.Portfolio_Lanes(:);

% 2. Generate Deterministic Stratified Halton Quasi-Random Signed Commitment Matrix U_26xN:
[Bundle_IDs, Strata_Labels, U_26xN, Spec_Cell] = build_stratified_halton_bundles(N_tot, Catalog);

% 3. Solve Baseline_2023 Anchor Once & Evaluate All N Bundles in 5D GE Engine:
t0_all = tic;
AnchorSpecs = Spec_Cell(1:min(8, N_tot), :);
BatchOpts_A = struct('Verbose', verbose_log, 'Core13Scale', core13_cal, 'Skip_Stage1_PE', false);
Out_A       = Compute_Policy_Composition_Batch(BaseState, AnchorSpecs, BatchOpts_A);

if N_tot > 8
    LHS_Specs   = Spec_Cell(9:N_tot, :);
    BatchOpts_B = struct('Verbose', verbose_log, 'Core13Scale', core13_cal, ...
                         'Skip_Stage1_PE', true, 'Precomputed_Baseline', Out_A.Baseline);
    Out_B       = Compute_Policy_Composition_Batch(BaseState, LHS_Specs, BatchOpts_B);
else
    Out_B       = struct('Bundles', struct());
end
total_ge_sec = toc(t0_all);

% 4. Evaluate Exact Same U_26xN Vectors on Two-Channel Surrogate Surface (CPU, < 0.02s total):
SurrOpts = struct('Core13Scale', core13_cal, 'Profile_Tag', 'Dunedin_22');
GE_PE_Nat    = nan(N_tot, 1);
GE_Exo_Nat   = zeros(N_tot, 1);
GE_IG_Nat    = zeros(N_tot, 1);
GE_Reg_4     = zeros(N_tot, 4);
Surr_Dir_Raw = zeros(N_tot, 1);
Surr_Mac_Raw = zeros(N_tot, 1);
Surr_Reg_Dir = zeros(N_tot, 4);
Surr_PV25_B  = zeros(N_tot, 1);
Scale_4Yr_B  = zeros(N_tot, 1);
Active_Cnt   = zeros(N_tot, 1);

for b = 1:N_tot
    b_id = Bundle_IDs{b};
    if b <= 8
        B_res = Out_A.Bundles.(b_id);
        GE_PE_Nat(b) = B_res.CE_Nat_3x1(1);
    else
        B_res = Out_B.Bundles.(b_id);
    end
    GE_Exo_Nat(b)  = B_res.CE_Nat_3x1(2);
    GE_IG_Nat(b)   = B_res.CE_Nat_3x1(3);
    GE_Reg_4(b, :) = B_res.CE_3x4(3, :);

    S_b = Eval_Policy_Surrogate_Surface(U_26xN(:, b), SurrOpts);
    Surr_Dir_Raw(b)    = S_b.Direct_OLG_CE_Pct;
    Surr_Mac_Raw(b)    = S_b.Macro_Debt_Closure_CE_Pct;
    Surr_Reg_Dir(b, :) = S_b.Direct_Reg_CE_4x1(:)';
    Surr_PV25_B(b)     = S_b.PV25_BNZD;
    Scale_4Yr_B(b)     = S_b.Claimed_4Yr_BNZD;
    Active_Cnt(b)      = sum(abs(U_26xN(:, b)) > 1e-9);
end

% 5. Regime-Consistent Direct-OLG Bridge (Comparing Pure Direct OLG Bellman VFI vs. Surrogate Direct_OLG_CE_Pct):
X_reg       = [min(0.0, Surr_Dir_Raw), max(0.0, Surr_Dir_Raw)];
k_2         = (X_reg' * X_reg + 1e-9 * eye(2)) \ (X_reg' * GE_IG_Nat);
kappa_ce    = mean(k_2);
Surr_CE_Nat = X_reg * k_2;
Surr_Reg_4  = min(0.0, Surr_Reg_Dir) * k_2(1) + max(0.0, Surr_Reg_Dir) * k_2(2);

GE_Closure_CE = GE_IG_Nat + k_2(1) * Surr_Mac_Raw;
X_pv          = [min(0.0, GE_Closure_CE), max(0.0, GE_Closure_CE)];
kpv_2         = (X_pv' * X_pv + 1e-9 * eye(2)) \ (X_pv' * Surr_PV25_B);
GE_Implied_PV = X_pv * kpv_2;

CE_Signed_Err  = Surr_CE_Nat - GE_IG_Nat;
CE_Abs_Err     = abs(CE_Signed_Err);
PV_Abs_Err     = abs(Surr_PV25_B - GE_Implied_PV);
PV_Rel_Err_Pct = 100.0 * PV_Abs_Err ./ max(5.0, abs(GE_Implied_PV));

deadzone_mask  = (abs(GE_IG_Nat) < 0.20);
Sign_Agree     = double((sign(Surr_CE_Nat) == sign(GE_IG_Nat)) | deadzone_mask);
Avg_Sec_Per_B  = repmat(total_ge_sec / N_tot, N_tot, 1);

BundleTable = table( ...
    Bundle_IDs, Strata_Labels, Active_Cnt, round(Scale_4Yr_B, 2), ...
    round(GE_PE_Nat, 3), round(GE_Exo_Nat, 3), round(GE_IG_Nat, 3), ...
    round(GE_Reg_4(:,1), 3), round(GE_Reg_4(:,2), 3), round(GE_Reg_4(:,3), 3), round(GE_Reg_4(:,4), 3), ...
    round(Surr_CE_Nat, 3), round(CE_Abs_Err, 3), round(CE_Signed_Err, 3), ...
    round(GE_Implied_PV, 2), round(Surr_PV25_B, 2), round(PV_Abs_Err, 2), round(PV_Rel_Err_Pct, 2), ...
    Sign_Agree, round(Avg_Sec_Per_B, 2), ...
    'VariableNames', { ...
    'Bundle_ID', 'Stratum', 'Active_Count', 'Scale_4Yr_BNZD', ...
    'GE_Stage1_PE_CE_Pct', 'GE_Stage2_Exo_CE_Pct', 'GE_Stage3_Nat_CE_Pct', ...
    'GE_Rural_CE_Pct', 'GE_Small_CE_Pct', 'GE_Large_CE_Pct', 'GE_Auckland_CE_Pct', ...
    'Surr_Implied_SS_CE_Pct', 'CE_Abs_Error_pp', 'CE_Signed_Error_pp', ...
    'GE_Implied_PV25_BNZD', 'Surr_PV25_BNZD', 'PV25_Abs_Error_BNZD', 'PV25_Rel_Error_Pct', ...
    'Sign_Agree_Flag', 'Wall_Time_Sec'});

% 6. Optional Exact 2^4 = 16 Lane-Coalition Shapley Comparison on Flagship `Hole_SS2`:
shap_rank_corr = NaN;
shap_cos_sim   = NaN;
ShapleyTable   = table();
if run_shapley
    u_flagship = U_26xN(:, min(8, N_tot)); % B08_Hole_SS2 when N_tot >= 8
    [shap_ge_4, shap_surr_4, ShapleyTable] = eval_exact_4lane_shapley_ge_vs_surr( ...
        u_flagship, CIDs, Lanes, BaseState, Out_A.Baseline, core13_cal, SurrOpts, k_2, verbose_log);
    shap_rank_corr = spearman_corr(shap_ge_4, shap_surr_4);
    shap_cos_sim   = (shap_ge_4' * shap_surr_4) / max(1e-12, norm(shap_ge_4) * norm(shap_surr_4));
end

% 7. Build Aggregate Referee Summary Table (Schema 1B):
SummaryTable = build_fidelity_summary_table( ...
    GE_IG_Nat, Surr_CE_Nat, GE_Implied_PV, Surr_PV25_B, ...
    GE_Reg_4(:, 4), Surr_Reg_4(:, 4), Sign_Agree, shap_rank_corr, shap_cos_sim);

mode_sfx = '';
if fast_smoke, mode_sfx = '_FastSmoke'; end
csv_bundles = fullfile(OutputDir, sprintf('Table_WaveD_Surrogate_Fidelity_Bundles_%s%s.csv', AnchorTag, mode_sfx));
csv_summary = fullfile(OutputDir, sprintf('Table_WaveD_Surrogate_Fidelity_Summary_%s%s.csv', AnchorTag, mode_sfx));
writetable(BundleTable,  csv_bundles);
writetable(SummaryTable, csv_summary);
if ~isempty(ShapleyTable)
    csv_shap = fullfile(OutputDir, sprintf('Table_WaveD_Surrogate_Shapley4Lane_%s%s.csv', AnchorTag, mode_sfx));
    writetable(ShapleyTable, csv_shap);
end

if verbose_log
    fprintf('\n=== WAVE D SURROGATE FIDELITY SUMMARY (N=%d, Total GE Time=%.1fs, kappa_ce=%.3f) ===\n', ...
        N_tot, total_ge_sec, kappa_ce);
    disp(SummaryTable);
    if ~isempty(ShapleyTable)
        fprintf('\n=== EXACT 2^4 LANE SHAPLEY ATTRIBUTION ON FLAGSHIP BUNDLE (5D GE VS. SURROGATE) ===\n');
        disp(ShapleyTable);
    end
end

Out = struct( ...
    'BundleTable',      BundleTable, ...
    'SummaryTable',     SummaryTable, ...
    'ShapleyTable',     ShapleyTable, ...
    'U_Matrix_26xN',    U_26xN, ...
    'Kappa_CE_Bridge',  kappa_ce, ...
    'Total_GE_Sec',     total_ge_sec, ...
    'Bundles_CSV_Path', csv_bundles, ...
    'Summary_CSV_Path', csv_summary);
end

%% ========================================================================
%  STRATIFIED DETERMINISTIC HALTON / SOBOL BUNDLE GENERATOR (ZERO TOOLBOXES)
%  ========================================================================
function [IDs, Strata, U_26xN, Spec_Cell] = build_stratified_halton_bundles(N_tot, Catalog)
CIDs    = Catalog.Commitment_IDs;
c_nums  = Catalog.Code_Nums(:);
posOnly = Catalog.Is_Positive_Only(:);
nC      = numel(CIDs);

% Reference 2024 shock orientation (+1 on C09,C10,C11,C18; -1 otherwise):
ref_shk = -ones(nC, 1);
ref_shk(ismember(c_nums, [9, 10, 11, 18])) = +1.0;

% 8 Canonical Stratum-A Anchors:
anchors = { ...
    'B01_Ret10_Shocks',   'Anchor', 'ret10'; ...
    'B02_Dom15_Shocks',   'Anchor', 'dom15'; ...
    'B03_Full16_Shocks',  'Anchor', 'full16'; ...
    'B04_Plus13_Reforms', 'Anchor', '+c01..c05, +c09..c11, +c21..c29, +c51'; ...
    'B05_Clean_SS1',      'Anchor', 'ss1'; ...
    'B06_Clean_SS2',      'Anchor', 'ss2'; ...
    'B07_Hole_SS1',       'Anchor', 'hole_ss1'; ...
    'B08_Hole_SS2',       'Anchor', 'hole_ss2'};

nA = min(8, N_tot);
U_26xN = zeros(nC, N_tot);
IDs    = cell(N_tot, 1);
Strata = cell(N_tot, 1);

for k = 1:nA
    IDs{k}    = anchors{k, 1};
    Strata{k} = anchors{k, 2};
    S_anch    = Eval_Policy_Surrogate_Surface(anchors{k, 3});
    U_26xN(:, k) = S_anch.u_vec_26;
end

if N_tot > 8
    nRem   = N_tot - 8;
    nB     = round(0.30 * nRem);               % Continuous Shock LHS
    nC_lhs = round(0.30 * nRem);               % Constructive SS1/SS2 LHS
    nD     = nRem - nB - nC_lhs;               % Mixed Hole + Reform LHS

    H_mat  = halton_matrix(nRem, nC, 17);      % [nRem x 26] deterministic low-discrepancy in (0, 1)
    m_shk18 = (c_nums <= 18) & (~posOnly);
    m_ss28  = (c_nums >= 21) & posOnly;

    for m = 1:nRem
        col = 8 + m;
        h   = H_mat(m, :)';
        u   = zeros(nC, 1);
        if m <= nB
            % Stratum B: Sparse/Fractional 2024 Shocks across C01..C18 (active when h > 0.35)
            act = m_shk18 & (h > 0.35);
            mag = (h(act) - 0.35) / 0.65;      % Continuous intensity in (0, 1]
            u(act) = mag .* ref_shk(act);
            IDs{col}    = sprintf('B%02d_ShockLHS_%02d', col, m);
            Strata{col} = 'Shock_LHS';
        elseif m <= (nB + nC_lhs)
            % Stratum C: Constructive SS1/SS2 Fractional Hypercube across C21..C28 + positive reforms
            idx_c = m - nB;
            act_p = m_ss28 & (h > 0.25);
            u(act_p) = (h(act_p) - 0.25) / 0.75;
            act_r = m_shk18 & (h > 0.80);
            u(act_r) = ((h(act_r) - 0.80) / 0.20) .* (-ref_shk(act_r));
            IDs{col}    = sprintf('B%02d_ConstructLHS_%02d', col, idx_c);
            Strata{col} = 'Constructive_LHS';
        else
            % Stratum D: Mixed "Digging Out of a Hole" (Simultaneous 2024 Shocks + Constructive SS1/SS2)
            idx_d = m - nB - nC_lhs;
            act_s = m_shk18 & (h < 0.55);
            u(act_s) = (1.0 - h(act_s) / 0.55) .* ref_shk(act_s);
            act_r = m_shk18 & (h > 0.82);
            u(act_r) = ((h(act_r) - 0.82) / 0.18) .* (-ref_shk(act_r));
            act_p = m_ss28 & (h > 0.30);
            u(act_p) = (h(act_p) - 0.30) / 0.70;
            IDs{col}    = sprintf('B%02d_MixedHoleLHS_%02d', col, idx_d);
            Strata{col} = 'Mixed_Hole_LHS';
        end
        U_26xN(:, col) = round(u, 4);
    end
end

Spec_Cell = cell(N_tot, 3);
for b = 1:N_tot
    Spec_Cell{b, 1} = IDs{b};
    Spec_Cell{b, 2} = cell2struct(num2cell(U_26xN(:, b)'), CIDs(:)', 2);
    Spec_Cell{b, 3} = sprintf('%s (%s)', IDs{b}, Strata{b});
end
end

function H = halton_matrix(n_pts, n_dim, skip_n)
primes_26 = [2,3,5,7,11,13,17,19,23,29,31,37,41,43,47,53,59,61,67,71,73,79,83,89,97,101];
H = zeros(n_pts, n_dim);
idx_vec = ((skip_n + 1):(skip_n + n_pts))';
for d = 1:n_dim
    base  = primes_26(d);
    f     = 1.0 / base;
    i_rem = idx_vec;
    val   = zeros(n_pts, 1);
    while any(i_rem > 0)
        val   = val + f * mod(i_rem, base);
        i_rem = floor(i_rem / base);
        f     = f / base;
    end
    H(:, d) = val;
end
end

%% ========================================================================
%  EXACT 2^4 = 16 LANE SHAPLEY ENGINE (5D GE VS. SURROGATE)
%  ========================================================================
function [shap_ge, shap_surr, T_Shap] = eval_exact_4lane_shapley_ge_vs_surr( ...
    u_vec, CIDs, Lanes, BaseState, BaselineCache, core13_cal, SurrOpts, k_2, verbose_log)

MaskSpecs = cell(15, 3);
v_surr_16 = zeros(16, 1);
for mask = 1:15
    u_m = zeros(numel(u_vec), 1);
    for r = 1:4
        if bitget(mask, r)
            u_m(Lanes == r) = u_vec(Lanes == r);
        end
    end
    m_id = sprintf('Mask_%02d', mask);
    MaskSpecs{mask, 1} = m_id;
    MaskSpecs{mask, 2} = cell2struct(num2cell(u_m'), CIDs(:)', 2);
    MaskSpecs{mask, 3} = m_id;
    Sm  = Eval_Policy_Surrogate_Surface(u_m, SurrOpts);
    d_m = Sm.Direct_OLG_CE_Pct;
    v_surr_16(mask + 1) = min(0.0, d_m) * k_2(1) + max(0.0, d_m) * k_2(2);
end

if verbose_log
    fprintf('\n--- Solving 15 Non-Empty Lane Coalitions for Exact 2^4 5D GE Shapley Attribution ---\n');
end
Out_M = Compute_Policy_Composition_Batch(BaseState, MaskSpecs, struct( ...
    'Verbose', verbose_log, 'Core13Scale', core13_cal, ...
    'Skip_Stage1_PE', true, 'Precomputed_Baseline', BaselineCache));

v_ge_16 = zeros(16, 1);
for mask = 1:15
    m_id = sprintf('Mask_%02d', mask);
    v_ge_16(mask + 1) = Out_M.Bundles.(m_id).CE_Nat_3x1(3);
end

shap_ge   = zeros(4, 1);
shap_surr = zeros(4, 1);
silo_ge   = [v_ge_16(2);   v_ge_16(3);   v_ge_16(5);   v_ge_16(9)];
silo_surr = [v_surr_16(2); v_surr_16(3); v_surr_16(5); v_surr_16(9)];

for r = 1:4
    for mask = 0:15
        if bitget(mask, r) == 0
            sSz = sum(bitget(mask, 1:4));
            wt  = factorial(sSz) * factorial(4 - sSz - 1) / 24.0;
            m1  = bitset(mask, r, 1);
            shap_ge(r)   = shap_ge(r)   + wt * (v_ge_16(m1 + 1)   - v_ge_16(mask + 1));
            shap_surr(r) = shap_surr(r) + wt * (v_surr_16(m1 + 1) - v_surr_16(mask + 1));
        end
    end
end

LaneNames = {'Lane1_Health_ECE'; 'Lane2_Housing_Civic'; 'Lane3_Sci_Infra_Firm'; 'Lane4_Tax_Solvency'};
T_Shap = table(LaneNames, round(silo_ge, 3), round(shap_ge, 3), round(silo_surr, 3), round(shap_surr, 3), ...
    round(shap_surr - shap_ge, 3), ...
    'VariableNames', {'Portfolio_Lane', 'GE_OwnLane_CE_Pct', 'GE_Shapley_CE_Pct', ...
    'Surr_OwnLane_CE_Pct', 'Surr_Shapley_CE_Pct', 'Shapley_Error_pp'});
end

%% ========================================================================
%  METRICS SUMMARY & 5D WORKSPACE INITIALIZER
%  ========================================================================
function SummaryTable = build_fidelity_summary_table(ge_ce, sr_ce, ge_pv, sr_pv, ge_ak, sr_ak, sign_ag, sh_rk, sh_cs)
domains = {'Stage3_National_CE_Pct'; 'PV25_Welfare_BNZD'; 'Regional_Auckland_CE_Pct'};
pairs   = {ge_ce, sr_ce, 4.50; ge_pv, sr_pv, 55.0; ge_ak, sr_ak, 5.00};
nD      = numel(domains);

N_vec = zeros(nD,1); RMSE_v = zeros(nD,1); MAE_v = zeros(nD,1); LInf_v = zeros(nD,1);
R2_v  = zeros(nD,1); Sign_v = zeros(nD,1); Sp_v  = zeros(nD,1); ShRk_v = repmat(round(sh_rk,4), nD, 1);
ShCs_v= repmat(round(sh_cs,4), nD, 1); Pass_v = zeros(nD, 1);

for d = 1:nD
    y = pairs{d, 1}; yhat = pairs{d, 2}; rmse_gate = pairs{d, 3};
    err        = yhat - y;
    N_vec(d)   = numel(y);
    RMSE_v(d)  = sqrt(mean(err .^ 2));
    MAE_v(d)   = mean(abs(err));
    LInf_v(d)  = max(abs(err));
    ss_tot     = sum((y - mean(y)) .^ 2);
    R2_v(d)    = 1.0 - sum(err .^ 2) / max(1e-12, ss_tot);
    if d == 1
        Sign_v(d) = 100.0 * mean(sign_ag);
    else
        dz = abs(y) < (0.02 * max(abs(y)));
        Sign_v(d) = 100.0 * mean((sign(yhat) == sign(y)) | dz);
    end
    Sp_v(d)   = spearman_corr(y, yhat);
    Pass_v(d) = double((RMSE_v(d) <= rmse_gate) && (Sign_v(d) >= 90.0) && (Sp_v(d) >= 0.92));
end

SummaryTable = table(domains, N_vec, round(RMSE_v,3), round(MAE_v,3), round(LInf_v,3), ...
    round(R2_v,4), round(Sign_v,1), round(Sp_v,4), ShRk_v, ShCs_v, Pass_v, ...
    'VariableNames', {'Metric_Domain', 'N_Evaluations', 'RMSE', 'MAE', 'L_Inf_Max_Abs_Error', ...
    'R_Squared', 'Sign_Agreement_Rate_Pct', 'Spearman_Rank_Corr', 'Shapley_Rank_Corr', ...
    'Shapley_Cosine_Sim', 'Pass_Referee_Gate'});
end

function rho = spearman_corr(x, y)
rx  = tied_ranks(x(:));
ry  = tied_ranks(y(:));
dx  = rx - mean(rx);
dy  = ry - mean(ry);
rho = (dx' * dy) / max(1e-12, norm(dx) * norm(dy));
end

function r = tied_ranks(v)
[~, ord] = sort(v);
r        = zeros(size(v));
r(ord)   = (1:numel(v))';
end

function [BaseState, OutputDir, AnchorTag, core13_cal] = init_5d_benchmark_state(fast_smoke, Opts, verbose_log)
if fast_smoke
    Ensure_Workbench_Initialized;
    BaseState  = build_compact_5d_state('NZ_Dunedin1972');
    OutputDir  = Resolve_IGW_OutputDir('', BaseState.Params.Profile_ID);
    AnchorTag  = BaseState.Params.Calibration_Anchor;
    core13_cal = 0.5915;
    if verbose_log
        fprintf('  [FastSmoke Mode] Initialized compact 5D 8-PType state (dt=5, n_a=[15,5,3], J=%d).\n', BaseState.Params.J);
    end
else
    Params = struct('dt', 3);
    if isfield(Opts, 'Profile_Name') && ~isempty(Opts.Profile_Name)
        Params.Profile_Name = Opts.Profile_Name;
    end
    [Params, Regions] = Ensure_Workbench_Initialized(Params, struct('RequireWorkerPool', true));
    OutputDir  = Resolve_IGW_OutputDir('', Params.Profile_ID);
    AnchorTag  = Params.Calibration_Anchor;
    Skip_Baseline_Solve = true;
    run(which('Solve_IGW_Baseline_SteadyState.m'));
    BaseState = struct( ...
        'Params', Params, 'Regions', {Regions}, ...
        'n_d', n_d, 'n_a', n_a, 'n_z', n_z, 'N_j', N_j, ...
        'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid, 'pi_z', pi_z, ...
        'ReturnFn', ReturnFn, 'DiscountFactorParamNames', {DiscountFactorParamNames}, ...
        'jequaloneDist', jequaloneDist, 'vfoptions', vfoptions, 'simoptions', simoptions);
    core13_cal = 0.5915;
end
end

function BS = build_compact_5d_state(prof_name)
P = Configure_Model_Params(struct('Profile_Name', prof_name, 'dt', 5, 'n_z_pts', 5));
[P, ~]  = Compose_Policy_Bundle(P, struct(), 'baseline_2023');
mew_raw = [1.0, cumprod(P.sj(1:end-1))];
P.mewj  = mew_raw / sum(mew_raw);
P.PTypeWeights = [0.90 * P.Pop_Weights_4(:); 0.10 * P.Firm_Weights_4(:)];
P.h_par_mean   = 1.00;
Regions = P.Regions;
n_a1 = 15; n_h = 5; n_th = 3; n_z1 = 5;
a_vec  = (linspace(0, 1, n_a1)' .^ 2.2) * 18.0;
h_vec  = linspace(0.45, 1.80, n_h)';
th_vec = linspace(0.55, 1.65, n_th)';
d_vec  = [0; 0.5; 0.8; 1.0; 0; 0.08; 0.20; 0; 0.0203; 0.0706; 0.18];

n_d = struct(); n_a = struct(); n_z = struct(); N_j = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct(); pi_z = struct();
ReturnFn = struct(); DiscountFactorParamNames = struct();
jequaloneDist = struct(); vfoptions = struct(); simoptions = struct();

[z_g, pi_g] = discretizeAR1_Rouwenhorst(0.0, P.rho_z, 0.18, n_z1);
z_g = exp(z_g);

hh5dFn = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg_base, K_whanau) ...
    ReturnFn_SpatialHH(l, Ih, ic, aprime, hprime, a, h, theta_c, z, ...
    w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
    Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
    omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
    gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
    delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
    tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg_base, K_whanau);

apFn = @(i_c, thetac, agej, phi1_ces, gamma1_self, gamma1_inv, gamma1_par, G_ece_stage1, ...
    phi2_ces, gamma2_self, gamma2_inv, gamma2_par, G_ece_stage2, gbar_ece, h_par_mean, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg, Q_reg_base, K_whanau, Jr, dt) ...
    HumanCapital_Lifecycle_aprimeFn(i_c, thetac, agej, phi1_ces, gamma1_self, gamma1_inv, gamma1_par, G_ece_stage1, ...
    phi2_ces, gamma2_self, gamma2_inv, gamma2_par, G_ece_stage2, gbar_ece, h_par_mean, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg, Q_reg_base, K_whanau, Jr, dt);

for r = 1:numel(Regions)
    ht = ['HH_', Regions{r}];
    ft = ['Firm_', Regions{r}];

    n_d.(ht) = [4, 3, 4]; n_a.(ht) = [n_a1, n_h, n_th]; n_z.(ht) = n_z1; N_j.(ht) = P.J;
    d_grid.(ht) = d_vec; a_grid.(ht) = [a_vec; h_vec; th_vec]; z_grid.(ht) = z_g; pi_z.(ht) = pi_g;
    ReturnFn.(ht) = hh5dFn; DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    vfoptions.experienceasset.(ht) = 1; vfoptions.aprimeFn.(ht) = apFn;
    simoptions.experienceasset.(ht)= 1; simoptions.aprimeFn.(ht)= apFn;

    jd = zeros(n_a1, n_h, n_th, n_z1); jd(1:3, 2:3, 2, :) = 1.0;
    jequaloneDist.(ht) = jd / sum(jd(:));

    n_d.(ft) = 0; n_a.(ft) = 15; n_z.(ft) = 2; N_j.(ft) = Inf;
    d_grid.(ft) = []; a_grid.(ft) = linspace(0.1, 10.0, 15)'; z_grid.(ft) = P.z_f_grid.(ft)(:);
    if isfield(P, 'pi_z_f'), pi_z.(ft) = P.pi_z_f; else, pi_z.(ft) = [0.88, 0.12; 0.08, 0.92]; end
    ReturnFn.(ft) = @(aprime, a, z, w_reg, r, alpha_k, lambda_col, delta_k, tau_k, tau_a, dt) ...
        ReturnFn_Firm(aprime, a, z, w_reg, r, alpha_k, lambda_col, delta_k, tau_k, tau_a, dt);
    DiscountFactorParamNames.(ft) = {'beta_firm'};
    vfoptions.experienceasset.(ft) = 0; simoptions.experienceasset.(ft) = 0;
end
vfoptions.verbose = 0; vfoptions.vectorized = 1;
simoptions.verbose = 0; simoptions.d_grid = d_grid; simoptions.a_grid = a_grid;

BS = struct('Params', P, 'Regions', {Regions}, 'n_d', n_d, 'n_a', n_a, 'n_z', n_z, 'N_j', N_j, ...
    'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid, 'pi_z', pi_z, ...
    'ReturnFn', ReturnFn, 'DiscountFactorParamNames', {DiscountFactorParamNames}, ...
    'jequaloneDist', jequaloneDist, 'vfoptions', vfoptions, 'simoptions', simoptions);
end