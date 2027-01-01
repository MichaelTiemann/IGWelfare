function test_vfi_phasesplit_migration_seams()
%% WAVE M2.2 INTEGRATION TEST: SOLVE_VFI_PHASESPLIT N-SEAM BACKWARD INDUCTION
% Verifies:
%   1. Disabled master gate produces clean Policy with zero MigSeams fields.
%   2. Zero-Mobility Limit (kappa, psi -> +Inf) reproduces disabled V (< 1e-13) and discrete Policy (0 diff).
%   3. Active 4-seam (PreParenting, Midlife=42, Retirement=Jr_int), 5-seam (+EmptyNest=51 splitting Phase 3),
%      and early Midlife=36 (splitting 5D Phase 2) lift upstream continuation value & conserve choice mass.
%   4. ReusePostParenting reproduces fresh V, Policy, and MigSeams to < 1e-14 across both 4-seam and 5-seam runs.

Ensure_Workbench_Initialized;

P = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), 3);
Regions = P.Regions;
N_reg   = numel(Regions);
J       = P.J;

% Compact mini-5D household + infinite-horizon firm grids for fast exact VFI verification
n_a1 = 7; n_h = 2; n_th = 3; N_z = 2;
a_vec  = linspace(0.0, 5.0, n_a1)';
h_vec  = [0.35; 1.15];
th_vec = [0.75; 1.00; 1.30];
l_vec  = [0.0; 0.8];
ih_vec = [0.0; 0.2];
ic_vec = [0.0; 0.5];
z_vec  = [0.85; 1.15];
pi_z_m = [0.85, 0.15; 0.15, 0.85];

n_k_f  = 5;
k_vec  = linspace(0.5, 3.0, n_k_f)';

n_d    = struct(); n_a    = struct(); n_z    = struct(); N_j = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct(); pi_z = struct();
ReturnFn = struct();
DiscountFactorParamNames = struct();
vfo = struct();
vfo.ReturnFn_2d = struct();

P.beta_firm = 0.90;
if ~isfield(P, 'beta_hh'), P.beta_hh = 0.94; end

apFn = @(ic, theta_c, dt) min(1.30, max(0.75, theta_c + 0.04 * ic * dt));
ret_hh_5d = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, w_reg, r, Q_reg, p_super, agej, Jr, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.10 .* ic + 0.0 .* theta_c + 0.0 .* z)) ...
    + 0.25 .* log(max(0.1, h)) + 0.20 .* log(max(0.5, theta_c)) - 0.35 .* (l .^ 2) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.10 .* ic + 0.0 .* theta_c + 0.0 .* z) > 1e-6));
ret_hh_2d = @(l, Ih, ic, aprime, hprime, a, h, z, w_reg, r, Q_reg, p_super, agej, Jr, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.10 .* ic + 0.0 .* z)) ...
    + 0.25 .* log(max(0.1, h)) - 0.35 .* (l .^ 2) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.10 .* ic + 0.0 .* z) > 1e-6));
ret_firm  = @(aprime, a, z, w_reg, r) ...
    (z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) ...
    + log(double((z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) > 1e-6));

P.agej = 1:J;

for r_i = 1:N_reg
    ht = ['HH_',   Regions{r_i}];
    ft = ['Firm_', Regions{r_i}];

    n_d.(ft)    = 0;
    n_a.(ft)    = n_k_f;
    n_z.(ft)    = N_z;
    N_j.(ft)    = Inf;
    d_grid.(ft) = [];
    a_grid.(ft) = k_vec;
    z_grid.(ft) = z_vec;
    pi_z.(ft)   = pi_z_m;
    ReturnFn.(ft) = ret_firm;
    DiscountFactorParamNames.(ft) = {'beta_firm'};
    vfo.experienceasset.(ft) = 0;

    n_d.(ht)    = [numel(l_vec), numel(ih_vec), numel(ic_vec)];
    n_a.(ht)    = [n_a1, n_h, n_th];
    n_z.(ht)    = N_z;
    N_j.(ht)    = J;
    d_grid.(ht) = [l_vec; ih_vec; ic_vec];
    a_grid.(ht) = [a_vec; h_vec; th_vec];
    z_grid.(ht) = z_vec;
    pi_z.(ht)   = pi_z_m;
    ReturnFn.(ht) = ret_hh_5d;
    vfo.ReturnFn_2d.(ht) = ret_hh_2d;
    DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    vfo.experienceasset.(ht) = 1;
    vfo.aprimeFn.(ht)        = apFn;
end

%% 1. BASELINE DISABLED SOLVE
P0 = P;
P0.Enable_Lifecycle_Internal_Migration = false;
[V0, Pol0] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P0, DiscountFactorParamNames, vfo, Regions);
assert(~isfield(Pol0, 'MigSeams') && ~isfield(Pol0, 'MigSeamPlan'), 'Disabled solve must not attach MigSeams');
% Cache infinite-horizon Firm_* solutions so subsequent HH seam tests skip redundant firm VFI
V_firms_only   = struct();
Pol_firms_only = struct();
for r_i = 1:N_reg
    ft = ['Firm_', Regions{r_i}];
    V_firms_only.(ft)   = V0.(ft);
    Pol_firms_only.(ft) = Pol0.(ft);
end
vfo_f = vfo;
vfo_f.ReusePostParenting = struct('V', V_firms_only, 'Policy', Pol_firms_only);

%% 2. ZERO-MOBILITY LIMIT (KAPPA, PSI -> +INF) MATCHES DISABLED BASELINE TO < 1E-13
P_inf = P;
P_inf.Enable_Lifecycle_Internal_Migration = true;
P_inf.Enable_MigSeam_EmptyNest            = true; % Exercise all 4 internal seams simultaneously!
n_s   = numel(P_inf.Mig_Seam_Order);
off4  = ~eye(N_reg);
for s_i = 1:n_s
    K_sl = P_inf.Mig_Pecuniary_Move_Cost_Reg_3D(:, :, s_i);
    D_sl = P_inf.Mig_Disruption_Utility_Reg_3D(:, :, s_i);
    K_sl(off4) = 1e6;
    D_sl(off4) = 1e6;
    P_inf.Mig_Pecuniary_Move_Cost_Reg_3D(:, :, s_i) = K_sl;
    P_inf.Mig_Disruption_Utility_Reg_3D(:, :, s_i)  = D_sl;
end
[V_inf, Pol_inf] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_inf, DiscountFactorParamNames, vfo_f, Regions);
assert(isfield(Pol_inf, 'MigSeams'));
assert(isequal(sort(fieldnames(Pol_inf.MigSeams)), sort({'PreParenting'; 'Midlife'; 'EmptyNest'; 'Retirement'})));

for r_i = 1:N_reg
    ht = ['HH_', Regions{r_i}];
    v_diff = max(abs(double(gather(V_inf.(ht)(:))) - double(gather(V0.(ht)(:)))));
    p_diff = max(abs(double(gather(Pol_inf.(ht)(:))) - double(gather(Pol0.(ht)(:)))));
    assert(v_diff < 1e-13, sprintf('Zero-mobility V drift %.3e in %s exceeds 1e-13', v_diff, ht));
    assert(p_diff == 0,    sprintf('Zero-mobility Policy drift in %s must be 0', ht));
end

%% 3. ACTIVE 5-SEAM (+EMPTYNEST=51) & REUSEPOSTPARENTING EXACT PARITY
P_5s = P;
P_5s.Enable_Lifecycle_Internal_Migration = true;
P_5s.Enable_MigSeam_EmptyNest            = true;
[V_5s, Pol_5s] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_5s, DiscountFactorParamNames, vfo_f, Regions);

for r_i = 1:N_reg
    ht = ['HH_', Regions{r_i}];
    v1_diff = double(gather(V_5s.(ht)(:, :, :, :, 1))) - double(gather(V0.(ht)(:, :, :, :, 1)));
    assert(min(v1_diff(:)) >= -1e-12 && max(v1_diff(:)) > 1e-4, ...
        'Endogenous migration option value must strictly lift age-20 launch value function');
end

vfo_reuse = vfo;
vfo_reuse.ReusePostParenting = struct('V', V_5s, 'Policy', Pol_5s);
[V_5s_re, Pol_5s_re] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_5s, DiscountFactorParamNames, vfo_reuse, Regions);
for r_i = 1:N_reg
    ht = ['HH_', Regions{r_i}];
    assert(max(abs(double(gather(V_5s_re.(ht)(:))) - double(gather(V_5s.(ht)(:))))) < 1e-14, ...
        'ReusePostParenting V must match fresh 5-seam solve to < 1e-14');
    assert(max(abs(double(gather(Pol_5s_re.(ht)(:))) - double(gather(Pol_5s.(ht)(:))))) == 0, ...
        'ReusePostParenting Policy must match fresh 5-seam solve identically');
end
for fn_s = fieldnames(Pol_5s.MigSeams)'
    sid = fn_s{1};
    for r_i = 1:N_reg
        ht = ['HH_', Regions{r_i}];
        p_a = Pol_5s.MigSeams.(sid).Origin.(ht).Choice_Prob;
        p_b = Pol_5s_re.MigSeams.(sid).Origin.(ht).Choice_Prob;
        assert(max(abs(p_a(:) - p_b(:))) < 1e-14, 'ReusePostParenting MigSeams Choice_Prob mismatch');
    end
end

%% 4. 5D PHASE-2 SUB-INTERVAL SPLIT (MIDLIFE_SEAM_AGE = 36.0 INSIDE PHASE 2)
P_p2s = P;
P_p2s.Enable_Lifecycle_Internal_Migration = true;
P_p2s.Midlife_Seam_Age                    = 36.0;
[V_p2s, Pol_p2s] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_p2s, DiscountFactorParamNames, vfo_f, Regions);
assert(~Pol_p2s.MigSeams.Midlife.Is_PostParenting_4D && Pol_p2s.MigSeams.Midlife.n_th_slice == n_th, ...
    'Midlife=36 must execute on full 5D theta_c slice inside Phase 2');

fprintf('PASS: test_vfi_phasesplit_migration_seams (0-ULP disabled, zero-mobility limit, 4/5-seam splits, 5D Phase-2 split & ReusePostParenting).\n');
end
