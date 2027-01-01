function test_phase_seam_migration_operator()
%% WAVE M2.1 UNIT TEST: APPLY_PHASESEAM_MIGRATION_VFI BOUNDARY OPERATOR & LITERAL AUDIT
% Verifies:
%   1. Exact probability conservation (< 1e-14) across both 4D [n_a1, n_h, 1, N_z]
%      and 5D [n_a1, n_h, n_th, N_z] continuation value slices.
%   2. Zero-Mobility Limit (kappa, psi -> +Inf): V_mig matches V_stay to < 1e-13
%      and P(r' == r) == 1.0 to < 1e-14.
%   3. Symmetry Limit (identical regions, Q, V, and tau_tx = kappa = psi = 0):
%      P(r' | r) == 1/N_reg to < 1e-14 and V_mig - V_stay == sigma * log(N_reg) to < 1e-13.
%   4. Liquidity-Cliff Safety: asset-poor rural households unable to afford high-Q metro
%      h_min >= a_min assign P(metro) == 0 while stayer option keeps V_mig finite everywhere.
%   5. Tier-2 Hook: V_move < V_stay strictly lowers off-diagonal relocation probabilities.
%   6. Automated zero-magic-number literal audit on Apply_PhaseSeam_Migration_VFI.m.

Ensure_Workbench_Initialized;
igw_root = getappdata(0, 'IGW_ROOT_DIR');

P = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), 3);
P.Enable_Lifecycle_Internal_Migration = true;
Plan    = Resolve_Migration_Seam_Indices(P);
Regions = P.Regions;
N_reg   = numel(Regions);
Backend = struct('use_gpu', false);

n_a1 = 15; n_h = 4; n_th = 5; N_z = 3;
a_vec = linspace(0.0, 6.0, n_a1)';
h_vec = [0.25; 0.60; 1.10; 1.80];
th_v  = linspace(0.6, 1.4, n_th)';

n_a    = struct();
n_z    = struct();
a_grid = struct();
V_5d   = struct();
V_4d   = struct();

[A4, H4, TH4, Z4] = ndgrid(a_vec, h_vec, th_v, linspace(-0.3, 0.3, N_z)');
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    n_a.(ht)    = [n_a1, n_h, n_th];
    n_z.(ht)    = N_z;
    a_grid.(ht) = [a_vec; h_vec; th_v];
    Q_r = P.Q_reg.(ht);
    w_r = P.w_reg.(ht);
    % Smooth concave continuation surface increasing in liquid wealth + housing equity + skill
    V_surf = 2.5 * log(1.0 + A4 + Q_r * H4) + 0.6 * w_r * (1.0 + Z4) + 0.4 * log(TH4);
    V_5d.(ht) = V_surf;
    V_4d.(ht) = V_surf(:, :, 1, :);
end

%% 1. PROBABILITY CONSERVATION & OPTION-VALUE MONOTONICITY (5D PREPARENTING & 4D RETIREMENT)
Seam_Pre = Plan.Active_Internal_Seams(1); % PreParenting (5D)
Seam_Ret = Plan.Active_Internal_Seams(end); % Retirement (4D)

[V_mig5, Meta5] = Apply_PhaseSeam_Migration_VFI(V_5d, [], Seam_Pre, n_a, n_z, a_grid, P, Regions, Backend);
[V_mig4, Meta4] = Apply_PhaseSeam_Migration_VFI(V_4d, [], Seam_Ret, n_a, n_z, a_grid, P, Regions, Backend);

for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    assert(isequal(size(V_mig5.(ht)), [n_a1, n_h, n_th, N_z]));
    assert(isequal(size(V_mig4.(ht)), [n_a1, n_h, 1, N_z]));
    assert(all(isfinite(V_mig5.(ht)(:))) && all(isfinite(V_mig4.(ht)(:))));

    % Inclusive value with non-negative option set containing stayer at 0 cost must satisfy V_mig >= V_stay
    assert(min(V_mig5.(ht)(:) - V_5d.(ht)(:)) >= -1e-14, 'Inclusive value must dominate stayer value');
    assert(min(V_mig4.(ht)(:) - V_4d.(ht)(:)) >= -1e-14, 'Inclusive value must dominate stayer value');

    p_sum5 = sum(Meta5.Origin.(ht).Choice_Prob, 5);
    p_sum4 = sum(Meta4.Origin.(ht).Choice_Prob, 5);
    assert(max(abs(p_sum5(:) - 1.0)) < 1e-14, '5D choice probabilities must sum to 1');
    assert(max(abs(p_sum4(:) - 1.0)) < 1e-14, '4D choice probabilities must sum to 1');
end

%% 2. ZERO-MOBILITY LIMIT (KAPPA, PSI -> +INF)
Seam_Inf = Seam_Pre;
off_diag = ~eye(N_reg);
Seam_Inf.Pecuniary_Move_Cost_Reg(off_diag) = 1e6;
Seam_Inf.Disruption_Utility_Reg(off_diag)  = 1e6;
[V_inf, Meta_Inf] = Apply_PhaseSeam_Migration_VFI(V_5d, [], Seam_Inf, n_a, n_z, a_grid, P, Regions, Backend);
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    assert(max(abs(V_inf.(ht)(:) - V_5d.(ht)(:))) < 1e-13, 'Zero-mobility limit must match V_stay to < 1e-13');
    P_stay = Meta_Inf.Origin.(ht).Choice_Prob(:, :, :, :, r);
    assert(max(abs(P_stay(:) - 1.0)) < 1e-14, 'Zero-mobility stayer probability must equal 1');
end

%% 3. SYMMETRY LIMIT (IDENTICAL REGIONS, ZERO FRICTIONS -> UNIFORM 1/N_REG & SIGMA*LOG(N_REG))
P_sym = P;
P_sym.Mig_Housing_Tx_Cost_Rate = 0.0;
V_sym = struct();
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    P_sym.Q_reg.(ht) = P.Q_reg.(['HH_', Regions{1}]);
    V_sym.(ht)       = V_5d.(['HH_', Regions{1}]);
end
Seam_Sym = Seam_Pre;
Seam_Sym.Pecuniary_Move_Cost_Reg(:) = 0.0;
Seam_Sym.Disruption_Utility_Reg(:)  = 0.0;
[V_sym_out, Meta_Sym] = Apply_PhaseSeam_Migration_VFI(V_sym, [], Seam_Sym, n_a, n_z, a_grid, P_sym, Regions, Backend);
expected_lift = Seam_Sym.Logit_Dispersion * log(N_reg);
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    % Check nodes where destination h' == h is exact on grid (a_conv == a_vec -> zero interpolation error)
    assert(max(abs((V_sym_out.(ht)(:) - V_sym.(ht)(:)) - expected_lift)) < 1e-13, ...
        'Symmetric zero-cost option value lift must equal sigma * log(N_reg)');
    assert(max(abs(Meta_Sym.Origin.(ht).Choice_Prob(:) - (1.0 / N_reg))) < 1e-13, ...
        'Symmetric zero-cost choice probabilities must equal 1/N_reg');
end

%% 4. LIQUIDITY-CLIFF SAFETY & TIER-2 (V_STAY vs V_MOVE) SEPARATION
% At (ia=1 -> a=0, ih=1 -> h=0.25) in Rural (Q ~ 1.0), net equity (1-tau)*1.0*0.25 - kappa < Q_Auckland * 0.25
ht_rur  = ['HH_', Regions{1}];
prim_ix = P.Primate_Region_Idx;
P_rur_to_prim_poor = Meta5.Origin.(ht_rur).Choice_Prob(1, 1, :, :, prim_ix);
assert(all(P_rur_to_prim_poor(:) == 0.0), 'Infeasible metro entry at (a=0, h_min) must receive exact 0 probability');

V_move_pen = struct();
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    V_move_pen.(ht) = V_5d.(ht) - 0.25; % Newcomer K_whanau penalty
end
[~, Meta_T2] = Apply_PhaseSeam_Migration_VFI(V_5d, V_move_pen, Seam_Pre, n_a, n_z, a_grid, P, Regions, Backend);
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    stay_t1 = Meta5.Origin.(ht).Choice_Prob(:, :, :, :, r);
    stay_t2 = Meta_T2.Origin.(ht).Choice_Prob(:, :, :, :, r);
    assert(all(stay_t2(:) >= stay_t1(:) - 1e-14) && mean(stay_t2(:)) > mean(stay_t1(:)), ...
        'Tier-2 V_move < V_stay must strictly increase stayer share');
end

%% 5. AUTOMATED ZERO-MAGIC-NUMBER LITERAL AUDIT ON APPLY_PHASESEAM_MIGRATION_VFI.M
op_path  = which('Apply_PhaseSeam_Migration_VFI');
raw_src  = fileread(op_path);
lines    = strsplit(raw_src, sprintf('\n'));
clean_ln = cell(size(lines));
for k = 1:numel(lines)
    ln = regexprep(lines{k}, '''[^'']*''', '''''');
    ln = regexprep(ln, '%.*$', '');
    clean_ln{k} = ln;
end
code_no_ids = regexprep(strjoin(clean_ln, ' '), '[A-Za-z_][A-Za-z0-9_]*', ' ');
num_tokens  = regexp(code_no_ids, '(?<![A-Za-z0-9_\.])\d+(\.\d+)?([eE][+-]?\d+)?', 'match');
% Only structural tensor dimension indices (1..4) and arg count (9) plus algebraic 0/1/1.0 allowed
allowed_lit = {'0', '0.0', '1', '1.0', '2', '3', '4', '9'};
unapproved  = setdiff(unique(num_tokens), allowed_lit);
assert(isempty(unapproved), ...
    'Unapproved numeric literal(s) in Apply_PhaseSeam_Migration_VFI.m: %s', strjoin(unapproved, ', '));

fprintf('PASS: test_phase_seam_migration_operator (conservation, zero-mobility, symmetry, liquidity cliff, Tier-2 hook & literal audit).\n');
end
