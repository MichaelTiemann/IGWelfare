function test_vfitoolkit_interfaces()
%TEST_VFITOOLKIT_INTERFACES Contract test for all 8 public & internal VFIToolkit
%   interfaces used across IGWelfare (solvers, ledgers, calibration, and Precompute_HH_StationaryCache).

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(repo_root);
setup_igw_paths(true);

required_fns = { ...
    'discretizeAR1_Rouwenhorst', ...
    'getAnonymousFnInputNames', ...
    'CreateVectorFromParams', ...
    'ValueFnIter_MixHorz_PType', ...
    'StationaryDist_MixHorz_PType', ...
    'HeteroAgentStationaryEqm_MixHorz_PType', ...
    'StationaryDist_Case1_FHorz_PType', ...
    'EvalFnOnAgentDist_AggVars_FHorz_Case1_PType'};

mode    = strtrim(getenv('IGWELFARE_TEST_MODE'));
Backend = Resolve_Compute_Backend();

for k = 1:numel(required_fns)
    if exist(required_fns{k}, 'file') == 0
        % In Octave, CreateaprimePolicyExperienceAsset lives in VFIToolkit-matlab
        % and is only called when Backend.UseGPU == true.
        if Backend.IsOctave && strcmp(required_fns{k}, 'CreateaprimePolicyExperienceAsset')
            continue;
        end
        if isempty(mode)
            error('tests:skip', '%s not on path (interactive run)', required_fns{k});
        else
            error('tests:fail', 'Required VFIToolkit function %s missing in CI mode %s', required_fns{k}, mode);
        end
    end
end

%% 1. Contract: discretizeAR1_Rouwenhorst(mew, rho, sigma, znum)
%   Used in pipelines/Solve_IGW_Baseline_SteadyState.m & src/ledgers/Compute_Finland_OutOfSample_Validation.m
rho_z   = 0.85;
mu_logz = 0.12;
sig_z   = 0.20;
n_z_pts = 3; % Intentionally ~= N_reg (2) so N_i ~= prod(n_z)
[z_log, pi_z_rw] = discretizeAR1_Rouwenhorst(mu_logz * (1 - rho_z), rho_z, sig_z, n_z_pts);
check(isequal(size(z_log), [n_z_pts, 1]), 'discretizeAR1_Rouwenhorst z_grid must be [n_z_pts x 1]');
check(isequal(size(pi_z_rw), [n_z_pts, n_z_pts]), 'discretizeAR1_Rouwenhorst pi_z must be [n_z_pts x n_z_pts]');
check(max(abs(sum(pi_z_rw, 2) - 1.0)) < 1e-12 && all(pi_z_rw(:) >= 0), ...
    'discretizeAR1_Rouwenhorst pi_z must be row-stochastic');
[eig_V, eig_D] = eig(pi_z_rw');
[~, idx1] = min(abs(diag(eig_D) - 1.0));
stat_z = real(eig_V(:, idx1)) / sum(real(eig_V(:, idx1)));
check(abs(stat_z' * z_log - mu_logz) < 1e-10, ...
    'discretizeAR1_Rouwenhorst unconditional mean drifted from mu_logz');

%% 2. Contract: Internal SubCodes Used by Precompute_HH_StationaryCache.m
%   - getAnonymousFnInputNames(apFn)
%   - CreateVectorFromParams(Params_reg, apParamNames, jj)
apFn = @(ic, theta_c, agej, phi1_ces, gamma1_self, gamma1_inv, gamma1_par, G_ece_stage1, ...
    phi2_ces, gamma2_self, gamma2_inv, gamma2_par, G_ece_stage2, gbar_ece, h_par_mean, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg, Q_reg_base, K_whanau, Jr, dt) ...
    HumanCapital_Lifecycle_aprimeFn(ic, theta_c, agej, phi1_ces, gamma1_self, gamma1_inv, gamma1_par, G_ece_stage1, ...
    phi2_ces, gamma2_self, gamma2_inv, gamma2_par, G_ece_stage2, gbar_ece, h_par_mean, ...
    j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
    Q_reg, Q_reg_base, K_whanau, Jr, dt);

fn_args = getAnonymousFnInputNames(apFn);
check(iscell(fn_args) && numel(fn_args) == 26 && strcmp(fn_args{1}, 'ic') && strcmp(fn_args{3}, 'agej'), ...
    'getAnonymousFnInputNames failed to parse 26 input names from apFn');

J  = 5;
dt = 15.0;
Params = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', dt, 'n_z_pts', n_z_pts));
Params.J              = J;
Params.Jr             = 4;
Params.agej           = 1:J;
Params.sj             = 0.98 * ones(1, J);
Params.mewj           = (0.98 .^ (0:(J-1)))';
Params.mewj           = Params.mewj / sum(Params.mewj);
Params.j_s1_start     = 2; Params.j_s1_end = 2;
Params.j_s2_start     = 3; Params.j_s2_end = 3;
Params.n_stage1_steps = 1; Params.n_stage2_steps = 1;
Params.h_par_mean     = 1.00;

Params_rur = Params;
flds = fieldnames(Params);
for kf = 1:numel(flds)
    v = Params.(flds{kf});
    if isstruct(v) && isfield(v, 'HH_Rural')
        Params_rur.(flds{kf}) = v.HH_Rural;
    end
end
apParamNames = fn_args(3:end);
apVec_j2 = CreateVectorFromParams(Params_rur, apParamNames, 2);
check(isnumeric(apVec_j2) && numel(apVec_j2) == 24 && apVec_j2(1) == 2, ...
    'CreateVectorFromParams failed age-sliced parameter extraction at jj=2');

n_d_hh    = [2, 2, 3];
d_grid_hh = [0.0; 1.0;  0.0; 0.15;  0.0; 0.05; 0.20];
n_a_hh    = [4, 3, 3];
a_grid_hh = [[0.0; 0.8; 2.5; 6.0]; [0.65; 1.00; 1.45]; [0.70; 1.00; 1.35]];
N_a_hh    = prod(n_a_hh);

%% 3. Build Miniature 2-Region MixHorz + 5D Experience-Asset Fixture
Regions    = {'Rural', 'Auckland'};
N_reg      = numel(Regions);
Names_HH   = cellfun(@(r) ['HH_', r],   Regions, 'UniformOutput', false);
Names_Firm = cellfun(@(r) ['Firm_', r], Regions, 'UniformOutput', false);
Names_All  = [Names_HH, Names_Firm];
Params.PTypeWeights = [0.90 * [0.40; 0.60]; 0.10 * [0.35; 0.65]];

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

firmFn = @(aprime, a, z, w_reg, r, alpha_k, lambda_col, delta_k, tau_k, tau_a, dt) ...
    ReturnFn_Firm(aprime, a, z, w_reg, r, alpha_k, lambda_col, delta_k, tau_k, tau_a, dt);

n_d = struct(); n_a = struct(); n_z = struct(); N_j = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct(); pi_z = struct();
ReturnFn = struct(); DiscountFactorParamNames = struct(); jequaloneDist = struct();
vfoptions = struct('verbose', 0, 'vectorized', 1, 'tolerance', 1e-7, 'maxiter', 200);
simoptions = struct('verbose', 0);

for r_idx = 1:N_reg
    ht = Names_HH{r_idx};
    ft = Names_Firm{r_idx};

    N_j.(ht) = J;             N_j.(ft) = Inf;
    n_d.(ht) = n_d_hh;        n_d.(ft) = 0;
    d_grid.(ht) = d_grid_hh;  d_grid.(ft) = [];
    n_a.(ht) = n_a_hh;        n_a.(ft) = 5;
    a_grid.(ht) = a_grid_hh;  a_grid.(ft) = linspace(0.2, 6.0, 5)';
    n_z.(ht) = n_z_pts;       n_z.(ft) = 2;
    z_grid.(ht) = exp(z_log); z_grid.(ft) = [0.85; 1.25];
    pi_z.(ht) = pi_z_rw;      pi_z.(ft) = [0.85, 0.15; 0.15, 0.85];

    ReturnFn.(ht) = hh5dFn;   ReturnFn.(ft) = firmFn;
    DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    DiscountFactorParamNames.(ft) = {'beta_firm'};

    vfoptions.experienceasset.(ht)  = 1;
    vfoptions.aprimeFn.(ht)         = apFn;
    vfoptions.experienceasset.(ft)  = 0;
    simoptions.experienceasset.(ht) = 1;
    simoptions.aprimeFn.(ht)        = apFn;
    simoptions.experienceasset.(ft) = 0;

    jd0 = linspace(0.5, 1.5, prod([n_a_hh, n_z_pts]));
    jequaloneDist.(ht) = reshape(jd0 / sum(jd0), [n_a_hh, n_z_pts]);
end
simoptions.d_grid = d_grid;
simoptions.a_grid = a_grid;

%% 4. Contract: ValueFnIter_MixHorz_PType vs Solve_VFI_PhaseSplit
[V_direct, Pol_direct] = ValueFnIter_MixHorz_PType(n_d, n_a, n_z, N_j, Names_All, ...
    d_grid, a_grid, z_grid, pi_z, ReturnFn, Params, DiscountFactorParamNames, vfoptions);
[V_split, Pol_split] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, ...
    d_grid, a_grid, z_grid, pi_z, ReturnFn, Params, DiscountFactorParamNames, vfoptions, Regions);

for k = 1:numel(Names_All)
    nm = Names_All{k};
    v_diff = max(abs(double(gather(V_direct.(nm)(:))) - double(gather(V_split.(nm)(:)))));
    check(v_diff < 1e-10, sprintf('ValueFnIter_MixHorz_PType vs Solve_VFI_PhaseSplit mismatch on %s: %.3e', nm, v_diff));
end

%% 5. Contract: StationaryDist_MixHorz_PType on InfHorz Firms with empty struct() jequaloneDist
%   Exercises exact call pattern at pipelines/Solve_IGW_Baseline_SteadyState.m:205
Params_Firm = Params;
Params_Firm.PTypeWeights = [0.35; 0.65];
StatDist_Firm = StationaryDist_MixHorz_PType(struct(), {'mewj'}, {'PTypeWeights'}, ...
    Pol_split, n_d, n_a, n_z, N_j, Names_Firm, pi_z, Params_Firm, simoptions);
for r_idx = 1:N_reg
    ft = Names_Firm{r_idx};
    Df = double(gather(StatDist_Firm.(ft)));
    check(isequal(size(Df), [n_a.(ft), n_z.(ft)]), sprintf('StationaryDist_MixHorz_PType %s shape mismatch', ft));
    check(abs(sum(Df(:)) - 1.0) < 1e-10, sprintf('StationaryDist_MixHorz_PType %s mass ~= 1', ft));
end
check(isfield(StatDist_Firm, 'ptweights'), 'StationaryDist_MixHorz_PType missing .ptweights field');

%% 6. Contract: StationaryDist_Case1_FHorz_PType vs Precompute_HH_StationaryCache Parity
%   Exercises exact call pattern in src/calibration/Calibrate_Profile_Moments.m
Params_HH = Params;
Params_HH.PTypeWeights = [0.40; 0.60];
StatDist_VFI = StationaryDist_Case1_FHorz_PType(jequaloneDist, {'mewj'}, {'PTypeWeights'}, ...
    Pol_direct, n_d, n_a, n_z, N_j, Names_HH, pi_z, Params_HH, simoptions);

HH_Cache = Precompute_HH_StationaryCache( ...
    Pol_direct, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, Params_HH, simoptions, Regions);
StatDist_Fast = PushForward_HH_Dist(struct(), jequaloneDist, HH_Cache, Regions);

for r_idx = 1:N_reg
    ht = Names_HH{r_idx};
    D_vfi  = double(gather(StatDist_VFI.(ht)));
    D_fast = double(gather(StatDist_Fast.(ht)));
    check(isequal(size(D_vfi), [n_a_hh, n_z_pts, J]), ...
        sprintf('StationaryDist_Case1_FHorz_PType %s shape mismatch', ht));
    max_d_diff = max(abs(D_vfi(:) - D_fast(:)));
    check(max_d_diff < 1e-11, ...
        sprintf('StationaryDist_Case1_FHorz_PType drifted from PushForward_HH_Dist on %s: %.3e', ht, max_d_diff));
end

%% 7. Contract: EvalFnOnAgentDist_AggVars_FHorz_Case1_PType (Signature, .Mean Struct, & PType Integral)
FnsToEval = struct();
FnsToEval.UnitMass  = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z) 1.0;
FnsToEval.L_FTE     = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z) double(l >= 0.99);
FnsToEval.AssetMean = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z) a;

Agg_Norm = EvalFnOnAgentDist_AggVars_FHorz_Case1_PType(StatDist_VFI, Pol_direct, FnsToEval, ...
    Params_HH, n_d, n_a, n_z, N_j, Names_HH, d_grid, a_grid, z_grid, simoptions);

check(isstruct(Agg_Norm) && isfield(Agg_Norm, 'UnitMass') && isfield(Agg_Norm.UnitMass, 'Mean'), ...
    'EvalFnOnAgentDist_AggVars_FHorz_Case1_PType output layout changed (expected AggVars.<Fn>.Mean)');
check(abs(double(gather(Agg_Norm.UnitMass.Mean)) - 1.0) < 1e-10, ...
    sprintf('AggVars UnitMass.Mean = %.12f (expected 1.0)', double(gather(Agg_Norm.UnitMass.Mean))));

a1_vec = reshape(a_grid_hh(1:n_a_hh(1)), [n_a_hh(1), 1, 1, 1, 1]);
manual_asset_mean = 0.40 * sum(double(gather(StatDist_VFI.HH_Rural))    .* a1_vec, 'all') ...
                  + 0.60 * sum(double(gather(StatDist_VFI.HH_Auckland)) .* a1_vec, 'all');
check(abs(double(gather(Agg_Norm.AssetMean.Mean)) - manual_asset_mean) < 1e-10, ...
    'EvalFnOnAgentDist_AggVars_FHorz_Case1_PType AssetMean.Mean disagrees with manual PType integral');

%% 8. Contract: HeteroAgentStationaryEqm_MixHorz_PType (GEptype + fminalgo=9 Anderson Acceleration)
P_ge0  = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
Specs0 = Default_Reform_Phase_Specs(P_ge0, true);
GE_dyn = Solve_Spatial_GE_Loop(P_ge0, Specs0(2), struct('PhaseIdx', 2, 'DynamicGuvenenBellman', true));
GE_tk  = Solve_Spatial_GE_Loop(P_ge0, Specs0(2), struct('PhaseIdx', 2, 'UseToolkitMixHorzGE', true));
check(GE_tk.Toolkit_MixHorzGE.Enabled && GE_tk.Toolkit_MixHorzGE.GESolveCount >= 2 ...
    && GE_tk.Toolkit_MixHorzGE.MaxGECondn < 1e-7, ...
    'HeteroAgentStationaryEqm_MixHorz_PType fminalgo=9 GEptype failed to converge');
check(max(abs(GE_dyn.w_mult_vec - GE_tk.w_mult_vec)) < 1e-9 ...
    && max(abs(GE_dyn.Z_tfp_ratio_vec - GE_tk.Z_tfp_ratio_vec)) < 1e-10 ...
    && max(abs(GE_dyn.zh_eq_share_Ref - GE_tk.zh_eq_share_Ref)) < 1e-10, ...
    sprintf('DynamicGuvenenBellman vs MixHorz_PType GEptype drift: %.3e', ...
    max(abs(GE_dyn.w_mult_vec - GE_tk.w_mult_vec))));
% Also verify CPU-path EvalFnOnAgentDist_AggVars_InfHorz normalization (parallel=1) on Firm_* PTypes:
sim_cpu_chk = simoptions;
sim_cpu_chk.parallel = 1;
FnsFirm = struct('MeanA', @(aprime, a, z) a);
AggFirm = EvalFnOnAgentDist_AggVars_MixHorz_Case1_PType(StatDist_Firm, Pol_split, FnsFirm, ...
    Params_Firm, n_d, n_a, n_z, N_j, Names_Firm, d_grid, a_grid, z_grid, sim_cpu_chk);
check(isfield(AggFirm, 'MeanA') && isfinite(double(gather(AggFirm.MeanA.Mean))), ...
    'EvalFnOnAgentDist_AggVars_MixHorz_Case1_PType CPU InfHorz path failed');

end

function check(cond, msg)
if ~cond
    error('IGW:TestFailure', 'test_vfitoolkit_interfaces: %s', msg);
end
end
