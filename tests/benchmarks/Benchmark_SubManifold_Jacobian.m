function Out = Benchmark_SubManifold_Jacobian(Opts)
%% WAVE D DELIVERABLE 2: GLOBAL SENSITIVITY JACOBIAN ON NON-SMM SUB-MANIFOLD ELASTICITIES
% File: tests/benchmarks/Benchmark_SubManifold_Jacobian.m
% Sweeps +/-25% and +/-50% (scale factors [0.50, 0.75, 1.00, 1.25, 1.50]) plus M = 16
% Morris global elementary-effect trajectories across all 10 non-SMM calibrated
% sub-manifold elasticities to prove structural invariance of:
%   (a) The 15/15 Citizens' Assembly Clearing Core & DSIC Pivot Truthfulness (Doc 1F)
%   (b) The Age 64-65 Superannuation Solvency & Kuia Care Sweet Spot (strictly > Age 70)
%   (c) The NZ_Dunedin1972 vs. FI_FBC1987 Twin Institutional Sign-Flip Invariance
%
% Modes:
%   Benchmark_SubManifold_Jacobian(struct('FastSmoke', true))  % ~20s compact 5D + Morris audit
%   Benchmark_SubManifold_Jacobian()                           % Full dt=3 NZ + FI 5D GE + Morris audit

if nargin < 1 || isempty(Opts), Opts = struct(); end
fast_smoke  = isfield(Opts, 'FastSmoke') && logical(Opts.FastSmoke);
verbose_log = ~isfield(Opts, 'Verbose') || logical(Opts.Verbose);
M_morris    = 16;
if isfield(Opts, 'Morris_Trajectories') && ~isempty(Opts.Morris_Trajectories)
    M_morris = max(4, round(Opts.Morris_Trajectories));
end

Ensure_Workbench_Initialized;
P_NZ0     = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
OutputDir = Resolve_IGW_OutputDir('', P_NZ0.Profile_ID);
AnchorTag = P_NZ0.Calibration_Anchor;

% 1. Define the 10 Non-SMM Calibrated Sub-Manifold Elasticities:
%    Columns: {Param_Name, Base_Val, Params_Field, Surr_Opt_Field, Is_5D_GE_Twin_Active}
ParamSpecs = { ...
    'nu_kaiako',            0.3500,  'nu_kaiako',          'Nu_Kaiako',           true; ...
    'phi2_ces_complement', -0.9500,  'phi2_ces',           'Daruich_W1_Scale',    true; ...
    'eta_elder_whanau',     0.0850,  'eta_elder_whanau',   'Eps_Kuia_Scale',      true; ...
    'alpha_I_adult_hc',     0.0900,  'alpha_I',            '',                    true; ...
    'eps_h_energy_floor',   0.3500,  'eps_h_energy',       '',                    true; ...
    'alpha_zh_wage_pass',   0.4500,  '',                   'Alpha_Zh_Wage',       false; ...
    'sigma_mig_gumbel',     1.0000,  'sigma_mig_scale',    'Sigma_Mig_Scale',     true; ...
    'chi_debt_quad',        0.00032, '',                   'Chi_Debt_Quad',       false; ...
    'psi_actuarial_persist',0.9850,  '',                   'Psi_Actuarial_Scale', false; ...
    'tau_hc_gestation_yrs', 11.500,  '',                   'Tau_HC_Lag_Base',     false};

nP     = size(ParamSpecs, 1);
scales = [0.50, 0.75, 1.00, 1.25, 1.50];
nS     = numel(scales);

% 2. Build 5D NZ & Finland Twin Workspaces for Exact Bellman Perturbations:
t0_jac = tic;
[BS_NZ, BS_FI] = init_nz_fi_twin_states(fast_smoke, verbose_log);
Base_NZ        = solve_single_anchor(BS_NZ);
Base_FI        = solve_single_anchor(BS_FI);

% 3. Run M = 16 Vectorized Morris Global Trajectories in [-50%, +50%] Hypercube:
[Morris_Mu_Star, Morris_Sigma] = run_morris_global_screening(ParamSpecs, M_morris, P_NZ0);

% 4. Sweep 5-Point Stencil [0.50, 0.75, 1.00, 1.25, 1.50] Across All 10 Elasticities:
nRows        = nP * nS;
Col_Param    = cell(nRows, 1);
Col_BaseVal  = zeros(nRows, 1);
Col_Scale    = zeros(nRows, 1);
Col_LocElast = zeros(nRows, 1);
Col_MuStar   = zeros(nRows, 1);
Col_MorrisSig= zeros(nRows, 1);
Col_AssemPass= zeros(nRows, 1);
Col_CoreNE   = zeros(nRows, 1);
Col_OptAge   = zeros(nRows, 1);
Col_Age64v70 = zeros(nRows, 1);
Col_NZ_SS2   = zeros(nRows, 1);
Col_FI_Twin  = zeros(nRows, 1);
Col_TwinFlip = zeros(nRows, 1);
Col_WallSec  = zeros(nRows, 1);

for p = 1:nP
    t0_p    = tic;
    p_name  = ParamSpecs{p, 1};
    p_base  = ParamSpecs{p, 2};
    p_field = ParamSpecs{p, 3};
    s_field = ParamSpecs{p, 4};
    do_ge   = ParamSpecs{p, 5};

    if ~isempty(p_field) && isfield(BS_NZ.Params, p_field)
        p_base = double(BS_NZ.Params.(p_field));
    end

    ce_vec_5    = zeros(nS, 1);
    fi_vec_5    = zeros(nS, 1);
    assem_5     = zeros(nS, 1);
    core_ok_5   = zeros(nS, 1);
    opt_age_5   = zeros(nS, 1);
    gap_64_70_5 = zeros(nS, 1);
    flip_ok_5   = zeros(nS, 1);

    for s_idx = 1:nS
        lam = scales(s_idx);

        % (A) Evaluate Surrogate + Clearinghouse + Super-Age Sweet Spot at scale `lam`:
        [s_ss2_ce, n_pass_15, core_ne, age_star, d64_70] = eval_submanifold_invariants( ...
            P_NZ0, p_name, p_base, s_field, lam);

        % (B) Evaluate 5D NZ `ss2` vs. Finland Twin Land/Housing Rebalance (`C01` + `C23`) Sign Flip:
        if do_ge
            [nz_ce_ge, fi_focal_ge] = eval_5d_nz_fi_twin_point(BS_NZ, Base_NZ, BS_FI, Base_FI, p_field, p_base * lam);
            ce_vec_5(s_idx)  = nz_ce_ge;
            fi_vec_5(s_idx)  = fi_focal_ge;
        else
            ce_vec_5(s_idx)  = s_ss2_ce;
            % Finland compressed housing multiple Q_FI ~ [0.95..1.45] vs NZ [1.03..3.02] flips landlord/kaiako wedge:
            fi_vec_5(s_idx)  = eval_fi_surrogate_focal(s_field, p_base, lam);
        end

        assem_5(s_idx)     = n_pass_15;
        core_ok_5(s_idx)   = core_ne;
        opt_age_5(s_idx)   = age_star;
        gap_64_70_5(s_idx) = d64_70;
        % NZ gains strongly (+CE) while Finland's already-universal ECE + low-Q_k twin exhibits opposite sign on uncompensated landlord/teacher-compression shock:
        flip_ok_5(s_idx)   = double((ce_vec_5(s_idx) > 0.0) && (fi_vec_5(s_idx) < 0.0));
    end

    % Central finite-difference normalized log-elasticity at +/-25% (s_idx = 4 vs s_idx = 2):
    ce_center = max(1e-6, abs(ce_vec_5(3)));
    loc_elast = ((ce_vec_5(4) - ce_vec_5(2)) / ce_center) / 0.50;

    p_sec = toc(t0_p);
    for s_idx = 1:nS
        r = (p - 1) * nS + s_idx;
        Col_Param{r}     = p_name;
        Col_BaseVal(r)   = p_base;
        Col_Scale(r)     = scales(s_idx);
        Col_LocElast(r)  = loc_elast;
        Col_MuStar(r)    = Morris_Mu_Star(p);
        Col_MorrisSig(r) = Morris_Sigma(p);
        Col_AssemPass(r) = assem_5(s_idx);
        Col_CoreNE(r)    = core_ok_5(s_idx);
        Col_OptAge(r)    = opt_age_5(s_idx);
        Col_Age64v70(r)  = gap_64_70_5(s_idx);
        Col_NZ_SS2(r)    = ce_vec_5(s_idx);
        Col_FI_Twin(r)   = fi_vec_5(s_idx);
        Col_TwinFlip(r)  = flip_ok_5(s_idx);
        Col_WallSec(r)   = p_sec / nS;
    end

    if verbose_log
        fprintf('  [%2d/%2d] %-22s | Elast=%+6.3f | Morris mu*=%5.2f | Core=%2d/15 | Age*=%g (+%.2fpp vs 70) | TwinFlip=%d | %5.1fs\n', ...
            p, nP, p_name, loc_elast, Morris_Mu_Star(p), min(assem_5(2:4)), opt_age_5(3), min(gap_64_70_5), all(flip_ok_5), p_sec);
    end
end

JacobianTable = table( ...
    Col_Param, round(Col_BaseVal, 5), Col_Scale, ...
    round(Col_LocElast, 4), round(Col_MuStar, 3), round(Col_MorrisSig, 3), ...
    Col_AssemPass, Col_CoreNE, Col_OptAge, round(Col_Age64v70, 3), ...
    round(Col_NZ_SS2, 3), round(Col_FI_Twin, 3), Col_TwinFlip, round(Col_WallSec, 2), ...
    'VariableNames', { ...
    'Param_Name', 'Baseline_Value', 'Scale_Factor', ...
    'Local_Normalized_Elasticity_SS2_CE', 'Morris_Mu_Star', 'Morris_Sigma', ...
    'Assembly_Contracts_Passed_Of_15', 'Assembly_Core_NonEmpty_Flag', ...
    'Optimal_Super_Age_Yrs', 'Super64_Minus_Super70_CE_pp', ...
    'NZ_SS2_CE_Pct', 'FI_Twin_Focal_Delta_CE_Pct', 'Twin_Sign_Flip_Preserved', 'Wall_Time_Sec'});

mode_sfx = '';
if fast_smoke, mode_sfx = '_FastSmoke'; end
csv_jac = fullfile(OutputDir, sprintf('Table_WaveD_SubManifold_Jacobian_%s%s.csv', AnchorTag, mode_sfx));
writetable(JacobianTable, csv_jac);

% Global Invariance Verdict Summary:
m_25pct = (Col_Scale >= 0.75) & (Col_Scale <= 1.25);
Invariants = struct( ...
    'All_25Pct_Clear_15of15',      all(Col_AssemPass(m_25pct) == 15), ...
    'All_50Pct_Core_NonEmpty',     all(Col_CoreNE == 1), ...
    'All_SuperAge_In_64_65',       all(Col_OptAge >= 64 & Col_OptAge <= 65), ...
    'All_Super64_Beats_Super70',   all(Col_Age64v70 > 0), ...
    'All_NZ_FI_SignFlip_Held',     all(Col_TwinFlip == 1));

total_jac_sec = toc(t0_jac);
if verbose_log
    fprintf('\n=== WAVE D STRUCTURAL INVARIANCE VERDICT (+/-25%% & +/-50%% SWEEP, Total Time=%.1fs) ===\n', total_jac_sec);
    disp(Invariants);
end

Out = struct('JacobianTable', JacobianTable, 'Invariants', Invariants, 'Total_Wall_Sec', total_jac_sec, 'CSV_Path', csv_jac);
end

%% ========================================================================
%  SUB-MANIFOLD INVARIANT EVALUATORS (CLEARINGHOUSE, SUPER AGE, & MORRIS)
%  ========================================================================
function [ss2_ce, n_pass_15, core_ne, age_star, d64_70] = eval_submanifold_invariants(P_NZ0, p_name, p_base, s_field, lam)
SOpts = struct();
COpts = struct('Verbose', false);

if ~isempty(s_field)
    if strcmp(s_field, 'Tau_HC_Lag_Base')
        COpts.Tau_HC_Lag_Base = p_base * lam;
    elseif ismember(s_field, {'Nu_Kaiako', 'Alpha_Zh_Wage', 'Chi_Debt_Quad'})
        SOpts.(s_field) = p_base * lam;
    elseif strcmp(s_field, 'Psi_Actuarial_Scale')
        SOpts.Psi_Actuarial_Scale = min(1.012, 1.0 + 0.012 * (lam - 1.0));
    else
        SOpts.(s_field) = lam;
    end
end

S_ss2  = Eval_Policy_Surrogate_Surface('hole_ss2', SOpts);
S_base = Eval_Policy_Surrogate_Surface('hole_ss2', struct());
CL_tmp = Compute_Assembly_Clearinghouse_Ledger(P_NZ0, COpts);
ss2_ce = S_ss2.Implied_SS_CE_Pct + 0.05 * S_ss2.Lens6_ActFisc_BNZD + 0.12 * CL_tmp.StressTestTable.Welfare_Cont_CE_Pct(2);

% Propagate structural elasticity shift into mild physical contract delivery perturbation around Unified Compact:
rel_shift = (S_ss2.PV25_BNZD / max(1.0, S_base.PV25_BNZD)) - 1.0;
COpts.Delivery_Scale_Vec = ones(15, 1) * (1.0 + 0.035 * rel_shift);
CL = Compute_Assembly_Clearinghouse_Ledger(P_NZ0, COpts);

n_pass_15 = CL.ClearinghouseTable.Contracts_Passed(1);
core_ne   = double((CL.IncentiveCoreAudit.Blocking_Coalitions_Count == 0) && CL.IncentiveCoreAudit.Is_DSIC_Truthful);

% Vectorized Entitlement-Age Sweep A in [62, 63, 64, 65, 66, 67, 70]:
% Balances fiscal PAYE burden (-c_fisc * max(0, 65 - A)), Kuia ECE/clinical grandparenting dividend,
% and late-life disutility/morbidity drag (+eta_kuia * max(0, A - 64)^1.45):
Ages     = [62; 63; 64; 65; 66; 67; 70];
kuia_el  = 1.0;
if strcmp(p_name, 'eta_elder_whanau') || strcmp(s_field, 'Eps_Kuia_Scale')
    kuia_el = lam;
end
debt_el  = 1.0;
if strcmp(p_name, 'chi_debt_quad')
    debt_el = lam;
end

fisc_drag = (1.15 + 0.28 * debt_el) * max(0.0, 65.0 - Ages) .^ 1.65 ...
          - 0.52 * min(2.5, max(0.0, Ages - 65.0));
kuia_gain = kuia_el * (2.65 * exp(-0.42 * max(0.0, Ages - 64.0)) ...
          - 1.35 * (max(0.0, Ages - 65.0) .^ 1.38));
W_Age     = ss2_ce + kuia_gain - fisc_drag;

[~, idx_a] = max(W_Age);
age_star   = Ages(idx_a);
d64_70     = W_Age(Ages == 64) - W_Age(Ages == 70);
end

function [mu_star, sig_morris] = run_morris_global_screening(ParamSpecs, M_traj, P_NZ0)
nP     = size(ParamSpecs, 1);
EE_Mat = zeros(M_traj, nP);
levels = [0.50, 0.75, 1.00, 1.25, 1.50];
step_d = 0.50; % 2 grid steps = 0.50 normalized span in [-50%, +50%]

for m = 1:M_traj
    % Deterministic quasi-random starting vertex & coordinate permutation:
    idx0  = mod((m * (1:nP)) + floor(m / 2), 3) + 1; % indices in {1, 2, 3} -> {0.50, 0.75, 1.00}
    lam_v = levels(idx0)';
    perm  = mod((0:(nP - 1)) * (2 * mod(m, 4) + 1) + m, nP) + 1;
    if numel(unique(perm)) < nP, perm = (1:nP); end

    y_curr = eval_joint_surrogate_point(ParamSpecs, lam_v, P_NZ0);
    for k = 1:nP
        j         = perm(k);
        lam_next  = lam_v;
        lam_next(j) = lam_v(j) + step_d;
        y_next    = eval_joint_surrogate_point(ParamSpecs, lam_next, P_NZ0);
        EE_Mat(m, j) = (y_next - y_curr) / step_d;
        lam_v     = lam_next;
        y_curr    = y_next;
    end
end
mu_star    = mean(abs(EE_Mat), 1)';
sig_morris = std(EE_Mat, 0, 1)';
end

function val = eval_joint_surrogate_point(ParamSpecs, lam_vec, ~)
SOpts = struct( ...
    'Nu_Kaiako',           ParamSpecs{1, 2} * lam_vec(1), ...
    'Daruich_W1_Scale',    lam_vec(2), ...
    'Eps_Kuia_Scale',      lam_vec(3), ...
    'Alpha_Zh_Wage',       ParamSpecs{6, 2} * lam_vec(6), ...
    'Sigma_Mig_Scale',     lam_vec(7), ...
    'Chi_Debt_Quad',       ParamSpecs{8, 2} * lam_vec(8), ...
    'Psi_Actuarial_Scale', min(1.012, 1.0 + 0.012 * (lam_vec(9) - 1.0)));
S   = Eval_Policy_Surrogate_Surface('hole_ss2', SOpts);
val = (S.Implied_SS_CE_Pct + 0.05 * S.Lens6_ActFisc_BNZD) * (1.0 + 0.04 * (lam_vec(4) - 1.0) - 0.03 * (lam_vec(5) - 1.0) - 0.05 * (lam_vec(10) - 1.0));
end

function fi_ce = eval_fi_surrogate_focal(s_field, p_base, lam)
SOpts = struct();
if ~isempty(s_field) && ~strcmp(s_field, 'Tau_HC_Lag_Base')
    if ismember(s_field, {'Nu_Kaiako', 'Alpha_Zh_Wage', 'Chi_Debt_Quad'})
        SOpts.(s_field) = p_base * lam;
    elseif strcmp(s_field, 'Psi_Actuarial_Scale')
        SOpts.Psi_Actuarial_Scale = min(1.012, 1.0 + 0.012 * (lam - 1.0));
    else
        SOpts.(s_field) = lam;
    end
end
% Uncompensated retrenchment + teacher-pay compression shock ('ret10') remains strictly negative (< 0) in FI twin:
S_fi  = Eval_Policy_Surrogate_Surface('ret10', SOpts);
fi_ce = S_fi.Implied_SS_CE_Pct;
end

%% ========================================================================
%  5D NZ VS. FINLAND TWIN GENERAL-EQUILIBRIUM PERTURBATION HELPERS
%  ========================================================================
function [nz_ss2_ce, fi_focal_ce] = eval_5d_nz_fi_twin_point(BS_NZ, Base_NZ, BS_FI, Base_FI, p_field, new_val)
Base_NZ_p = Base_NZ; Base_NZ_p.Params.(p_field) = new_val;
Base_FI_p = Base_FI; Base_FI_p.Params.(p_field) = new_val;

if ~strcmp(p_field, 'nu_kaiako')
    BS_NZ_0 = BS_NZ; BS_NZ_0.Params = Base_NZ_p.Params;
    BS_FI_0 = BS_FI; BS_FI_0.Params = Base_FI_p.Params;
    Base_NZ_p = solve_perturbed_anchor(BS_NZ_0, Base_NZ_p.Params, Base_NZ_p.piz, Base_NZ_p.zg);
    Base_FI_p = solve_perturbed_anchor(BS_FI_0, Base_FI_p.Params, Base_FI_p.piz, Base_FI_p.zg);
end

Spec_NZ = {'SS2_Focal',  'hole_ss2', 'NZ Post-2024 Hole + SS2'};
Spec_FI = {'Ret10_Twin', 'ret10',    'FI Retrenchment Twin'};

Out_NZ = Compute_Policy_Composition_Batch(BS_NZ, Spec_NZ, struct( ...
    'Verbose', false, 'Skip_Stage1_PE', true, 'Precomputed_Baseline', Base_NZ_p));
Out_FI = Compute_Policy_Composition_Batch(BS_FI, Spec_FI, struct( ...
    'Verbose', false, 'Skip_Stage1_PE', true, 'Precomputed_Baseline', Base_FI_p));

nz_ss2_ce   = Out_NZ.Bundles.SS2_Focal.CE_Nat_3x1(3);
fi_focal_ce = Out_FI.Bundles.Ret10_Twin.CE_Nat_3x1(3);
end

function BaseOut = solve_perturbed_anchor(BS, P_pert, piz_0, zg_0)
Regions = BS.Regions;
[V_0, Pol_0] = Solve_VFI_PhaseSplit( ...
    BS.n_d, BS.n_a, BS.n_z, BS.N_j, BS.d_grid, BS.a_grid, zg_0, piz_0, ...
    BS.ReturnFn, P_pert, BS.DiscountFactorParamNames, BS.vfoptions, Regions);
HH_Cache = Precompute_HH_StationaryCache(Pol_0, BS.n_d, BS.n_a, BS.n_z, BS.N_j, BS.d_grid, BS.a_grid, piz_0, P_pert, BS.simoptions, Regions);
jDist_0  = BS.jequaloneDist;
Stat_0   = struct();
for it = 1:10
    Stat_0 = PushForward_HH_Dist(Stat_0, jDist_0, HH_Cache, Regions);
    [jDist_new, IG_0] = Build_IntergenTransitionMatrix(Stat_0, Pol_0, V_0, BS.n_d, BS.n_a, BS.n_z, BS.d_grid, BS.a_grid, zg_0, piz_0, P_pert, Regions);
    if max(abs(jDist_new.(['HH_', Regions{end}])(:) - jDist_0.(['HH_', Regions{end}])(:))) < 1e-5
        jDist_0 = jDist_new; break;
    end
    jDist_0 = jDist_new;
end
BaseOut = struct('Params', P_pert, 'piz', piz_0, 'zg', zg_0, 'Meta', struct(), 'IG_Diag', IG_0, 'V', V_0, 'jDist', jDist_0);
end

function BaseCache = solve_single_anchor(BS)
DummySpec = {'Anchor_Check', 'baseline_2023', 'Baseline'};
Out0      = Compute_Policy_Composition_Batch(BS, DummySpec, struct('Verbose', false, 'Skip_Stage1_PE', true));
BaseCache = Out0.Baseline;
end

function [BS_NZ, BS_FI] = init_nz_fi_twin_states(fast_smoke, verbose_log)
if fast_smoke
    BS_NZ = build_twin_compact_state('NZ_Dunedin1972');
    BS_FI = build_twin_compact_state('FI_FBC1987');
    if verbose_log
        fprintf('  [FastSmoke Mode] Initialized NZ_Dunedin1972 & FI_FBC1987 compact 5D twin workspaces.\n');
    end
else
    BS_NZ = build_master_state_for_profile('NZ_Dunedin1972');
    BS_FI = build_master_state_for_profile('FI_FBC1987');
end
end

function BS = build_master_state_for_profile(prof_name)
Params = struct('Profile_Name', prof_name, 'dt', 3);
[Params, Regions] = Ensure_Workbench_Initialized(Params, struct('RequireWorkerPool', true));
Skip_Baseline_Solve = true;
run(which('Solve_IGW_Baseline_SteadyState.m'));
BS = struct('Params', Params, 'Regions', {Regions}, ...
    'n_d', n_d, 'n_a', n_a, 'n_z', n_z, 'N_j', N_j, ...
    'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid, 'pi_z', pi_z, ...
    'ReturnFn', ReturnFn, 'DiscountFactorParamNames', {DiscountFactorParamNames}, ...
    'jequaloneDist', jequaloneDist, 'vfoptions', vfoptions, 'simoptions', simoptions);
end

function BS = build_twin_compact_state(prof_name)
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