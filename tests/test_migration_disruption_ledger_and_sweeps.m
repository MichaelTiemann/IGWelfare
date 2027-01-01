function test_migration_disruption_ledger_and_sweeps()
%% WAVE M4 UNIT & COMPARATIVE SWEEP TEST: COMPUTE_MIGRATION_DISRUPTION_LEDGER
% Verifies:
%   1. Strict read-only non-mutation of PolState and BaseState (isequaln).
%   2. Zero-perturbation baseline identity (PolState == BaseState -> < 1e-14 wedges).
%   3. Exact Push (Forced) + Pull (Opportunity) == Incremental Movers (< 1e-14) at every seam
%      across C01, C09/C74 (Kaiako & YouthGrant), C73..C75, Austerity Super 70 (-C78), and Super 64 (+C78).
%   4. Dynamic Retirement seam tracking under Super 70 (j_Pol > j_SS0) with matched-age Push scoring.
%   5. Midlife_Seam_Age sensitivity sweep (36.0 5D Phase-2 vs. 42.0 default vs. 45.0 late adolescence).
%   6. Automated zero-magic-number literal audit on src/ledgers/Compute_Migration_Disruption_Ledger.m.

Ensure_Workbench_Initialized;

P_base = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), 3);
P_base = Apply_Policy_Regime(P_base, 'SS0');
P_base.Enable_Lifecycle_Internal_Migration = true;

[G, jd_init, P_base] = build_m4_fixture(P_base);

% Solve SS0 baseline once and cache Firm_* solutions for fast policy sweeps
BaseState = solve_m4_state(P_base, G, jd_init, []);
V_firms   = struct();
Pol_firms = struct();
for r = 1:numel(P_base.Regions)
    ft = ['Firm_', P_base.Regions{r}];
    V_firms.(ft)   = BaseState.V.(ft);
    Pol_firms.(ft) = BaseState.Policy.(ft);
end
firm_cache = struct('V', V_firms, 'Policy', Pol_firms);

%% 1. READ-ONLY NON-MUTATION & ZERO-PERTURBATION IDENTITY
BaseCopy1 = BaseState;
BaseCopy2 = BaseState;
Led0 = Compute_Migration_Disruption_Ledger(BaseState, BaseState);
assert(isequaln(BaseState, BaseCopy1) && isequaln(BaseState, BaseCopy2), ...
    'Compute_Migration_Disruption_Ledger mutated input state struct');
assert(isequal(Led0.Seam_IDs, {'Launch', 'PreParenting', 'Midlife', 'Retirement'}));

for s = 1:numel(Led0.Seam_IDs)
    S0 = Led0.BySeam.(Led0.Seam_IDs{s});
    assert(max(abs(S0.Delta_Cohort_Flow_Dom(:))) < 1e-14, 'Zero-perturbation flow wedge must be < 1e-14');
    assert(abs(S0.Delta_Mover_Share_Cohort) < 1e-14 && abs(S0.Gross_Induced_Movers_Cohort) < 1e-14);
    assert(abs(S0.Net_Push_Wedge_Cohort) < 1e-14 && abs(S0.Net_Pull_Wedge_Cohort) < 1e-14);
    assert(abs(sum(S0.Net_Inflow_Dom_Pol)) < 1e-14, 'Regional net inflows must sum to 0');
    if ~strcmp(S0.Seam_ID, 'Launch')
        assert(S0.Pecuniary_Friction_PctGDP > 0 && S0.Pecuniary_Friction_BCurr_Yr > 0);
        assert(abs(S0.Pecuniary_Friction_BCurr_Yr / P_base.GDP_Base_Billions * 100.0 - S0.Pecuniary_Friction_PctGDP) < 1e-13);
        assert(S0.Disruption_Cost_Pop_CE_Pct > 0 && S0.Option_Value_Lift_Pop_CE_Pct > 0);
    end
end

%% 2. COMPARATIVE POLICY SWEEPS (C01, C09+C74 YOUTHGRANT, C73..C75, SUPER 70 vs SUPER 64)
cpb_opts = struct('Attach_SDG_Ledger', false);
sweep_specs = { ...
    'Landlord_C01_Neg',   '-C01'; ...
    'YouthGrant_Kaiako',  '+C09, +C74'; ...
    'Spatial_C73_C75',    '+C73..C75'; ...
    'Super64_C78_Pos',    '+C78'; ...
    'Super70_Austerity',  'austerity70'};

Led_Map = struct();
for k = 1:size(sweep_specs, 1)
    tag  = sweep_specs{k, 1};
    expr = sweep_specs{k, 2};
    [P_pol, pi_z_pol, ~, z_g_pol] = Compose_Policy_Bundle(P_base, G.pi_z, expr, cpb_opts, G.z_grid);
    P_pol.Enable_Lifecycle_Internal_Migration = true;
    G_pol        = G;
    G_pol.pi_z   = pi_z_pol;
    G_pol.z_grid = z_g_pol;

    St_pol = solve_m4_state(P_pol, G_pol, BaseState.jequaloneDist, firm_cache);
    Led_k  = Compute_Migration_Disruption_Ledger(St_pol, BaseState);
    Led_Map.(tag) = Led_k;

    % Verify exact Push + Pull conservation at every seam on every policy
    for s = 1:numel(Led_k.Seam_IDs)
        Sk = Led_k.BySeam.(Led_k.Seam_IDs{s});
        assert(abs((Sk.Induced_Push_Cohort + Sk.Induced_Pull_Cohort) - Sk.Gross_Induced_Movers_Cohort) < 1e-14, ...
            sprintf('Induced Push+Pull balance violated in %s at %s', tag, Sk.Seam_ID));
        assert(abs((Sk.Net_Push_Wedge_Cohort + Sk.Net_Pull_Wedge_Cohort) - Sk.Delta_Mover_Share_Cohort) < 1e-14, ...
            sprintf('Net Push+Pull balance violated in %s at %s', tag, Sk.Seam_ID));
        assert(abs(sum(Sk.Cohort_Flow_Dom_Pol(:)) - 1.0) < 1e-13, 'Cohort domestic flow matrix must sum to 1');
        assert(abs(sum(Sk.Delta_Net_Inflow_Dom)) < 1e-13, 'Delta net regional inflows must sum to 0');
    end
end

% Economic directionality checks across comparative sweeps:
% (a) YouthGrant + Kaiako (+C09, +C74) lowers Youth Abroad Emigration at Launch and is Pull-dominated
assert(Led_Map.YouthGrant_Kaiako.BySeam.Launch.Abroad_Emig_Share_Pol < ...
       Led_Map.YouthGrant_Kaiako.BySeam.Launch.Abroad_Emig_Share_SS0, ...
       'YouthGrant (+C74) must reduce Age-20 Abroad emigration share');
assert(Led_Map.YouthGrant_Kaiako.BySeam.PreParenting.Induced_Pull_Cohort >= ...
       Led_Map.YouthGrant_Kaiako.BySeam.PreParenting.Induced_Push_Cohort, ...
       'Constructive YouthGrant + Kaiako expansion must be Pull-dominated at PreParenting');

% (b) Spatial Compact (+C73..C75) generates positive Opportunity/Pull share across internal seams
assert(Led_Map.Spatial_C73_C75.Aggregate.Total_Induced_Pull_pp_Sum > ...
       Led_Map.Spatial_C73_C75.Aggregate.Total_Induced_Push_pp_Sum, ...
       '+C73..C75 spatial rebalance must generate Pull-dominated mobility');

% (c) Super 70 Austerity shifts Retirement seam dynamically to higher Jr_int and triggers Push displacement
Ret_70 = Led_Map.Super70_Austerity.BySeam.Retirement;
assert(Ret_70.j_idx_Pol > Ret_70.j_idx_SS0 && Ret_70.Grid_Age_Yrs_Pol > Ret_70.Grid_Age_Yrs_SS0, ...
    'Super 70 must dynamically shift terminal Retirement seam to higher age index Jr_int');
assert(Ret_70.Induced_Push_Cohort > Ret_70.Induced_Pull_Cohort, ...
    'Super 70 matched-age valuation at Retirement must classify induced relocation as Forced/Push');

%% 3. MIDLIFE_SEAM_AGE SENSITIVITY SWEEP (36.0 vs. 42.0 vs. 45.0)
mid_ages = [36.0, 42.0, 45.0];
mid_j    = zeros(1, numel(mid_ages));
for m_i = 1:numel(mid_ages)
    P_m = P_base;
    P_m.Midlife_Seam_Age = mid_ages(m_i);
    St_m  = solve_m4_state(P_m, G, BaseState.jequaloneDist, firm_cache);
    Led_m = Compute_Migration_Disruption_Ledger(St_m, St_m);
    mid_j(m_i) = Led_m.BySeam.Midlife.j_idx_Pol;
    assert(Led_m.BySeam.Midlife.Option_Value_Lift_Pop_CE_Pct > 0);
end
assert(all(diff(mid_j) > 0), 'Midlife_Seam_Age 36 -> 42 -> 45 must strictly advance Midlife seam j_idx');

%% 4. AUTOMATED ZERO-MAGIC-NUMBER LITERAL AUDIT ON COMPUTE_MIGRATION_DISRUPTION_LEDGER.M
allowed_lit = {'0', '0.0', '1', '1.0', '2', '3', '4', '5', '100.0', '1e-12', '1e-15'};
fpath       = which('Compute_Migration_Disruption_Ledger');
raw_src     = fileread(fpath);
lines       = strsplit(raw_src, sprintf('\n'));
clean_l     = cell(size(lines));
for k = 1:numel(lines)
    ln = regexprep(lines{k}, '''[^'']*''', '''''');
    ln = regexprep(ln, '%.*$', '');
    clean_l{k} = ln;
end
code_no_ids = regexprep(strjoin(clean_l, ' '), '(?<![0-9\.])[A-Za-z_][A-Za-z0-9_]*', ' ');
num_tokens  = regexp(code_no_ids, '(?<![A-Za-z0-9_\.])\d+(\.\d+)?([eE][+-]?\d+)?', 'match');
unapproved  = setdiff(unique(num_tokens), allowed_lit);
assert(isempty(unapproved), ...
    'Unapproved numeric literal(s) in Compute_Migration_Disruption_Ledger.m: %s', strjoin(unapproved, ', '));

fprintf('PASS: test_migration_disruption_ledger_and_sweeps (read-only, Push+Pull conservation, C01/C09+C74/C73-75/C78 sweeps, Midlife sensitivity & literal audit).\n');
end

%% ---- FAST VECTORIZED TEST FIXTURE HELPERS ----
function [G, jd_init, P] = build_m4_fixture(P)
Regions = P.Regions;
N_reg   = numel(Regions);
J       = P.J;
P.PTypeWeights = [0.90 * P.Pop_Weights_4(:); 0.10 * P.Firm_Weights_4(:)];
P.agej         = 1:J;
if ~isfield(P, 'beta_firm'), P.beta_firm = 0.90; end
if ~isfield(P, 'beta_hh'),   P.beta_hh   = 0.94; end

n_a1 = 7; n_h = 4; n_th = 3; N_z = 2;
a_vec  = linspace(0.0, 6.0, n_a1)';
h_vec  = [0.45; 0.85; 1.25; 1.75];
th_vec = [0.70; 1.00; 1.35];
l_vec  = [0.0; 0.8];
ih_vec = [0.0; 0.2];
ic_vec = [0.0; 0.4];
k_vec  = linspace(0.5, 2.5, 4)';

n_d = struct(); n_a = struct(); n_z = struct(); N_j = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct(); pi_z = struct();
ReturnFn = struct(); DiscountFactorParamNames = struct();
vfo = struct(); vfo.ReturnFn_2d = struct(); simo = struct();

apFn = @(ic, theta_c, G_ece_stage1, G_ece_stage2, K_whanau, dt) ...
    min(1.35, max(0.70, theta_c + (0.03 * ic + 0.12 * (G_ece_stage1 + G_ece_stage2) + 0.02 * K_whanau) * dt));

ret_hh_5d = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, ...
    w_reg, r, Q_reg, Transfer_Geo, p_super, ebar_energy, YouthGrant, K_whanau, tau_l, tau_a, agej, Jr, dt) ...
    (-1.0 ./ max(1e-6, ((1.0 + r) .* a + ((~(agej >= Jr)) .* ((1.0 - tau_l) .* w_reg .* z .* h .* ((1.0 - 0.65 .* ((20.0 + (agej - 1.0) .* dt) >= 65.0)) .* l)) + (agej >= Jr) .* p_super + Transfer_Geo + (agej == 1) .* YouthGrant) - aprime - Q_reg .* (hprime - (1.0 - 0.03 * dt) .* h) - ((tau_a + 0.03) .* Q_reg .* h + ebar_energy) - 0.12 .* Ih - (0.10 ./ (0.5 + K_whanau)) .* ic + 0.0 .* theta_c + 0.0 .* z)) - 0.25 ./ max(0.1, h) - 0.15 ./ max(0.5, theta_c) - (0.25 + 2.50 .* ((20.0 + (agej - 1.0) .* dt) >= 65.0)) .* (l .^ 2)) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* ((1.0 - tau_l) .* w_reg .* z .* h .* ((1.0 - 0.65 .* ((20.0 + (agej - 1.0) .* dt) >= 65.0)) .* l)) + (agej >= Jr) .* p_super + Transfer_Geo + (agej == 1) .* YouthGrant) - aprime - Q_reg .* (hprime - (1.0 - 0.03 * dt) .* h) - ((tau_a + 0.03) .* Q_reg .* h + ebar_energy) - 0.12 .* Ih - (0.10 ./ (0.5 + K_whanau)) .* ic + 0.0 .* theta_c + 0.0 .* z) > 1e-4));

ret_hh_2d = @(l, Ih, ic, aprime, hprime, a, h, z, ...
    w_reg, r, Q_reg, Transfer_Geo, p_super, ebar_energy, YouthGrant, K_whanau, tau_l, tau_a, agej, Jr, dt) ...
    (-1.0 ./ max(1e-6, ((1.0 + r) .* a + ((~(agej >= Jr)) .* ((1.0 - tau_l) .* w_reg .* z .* h .* ((1.0 - 0.65 .* ((20.0 + (agej - 1.0) .* dt) >= 65.0)) .* l)) + (agej >= Jr) .* p_super + Transfer_Geo + (agej == 1) .* YouthGrant) - aprime - Q_reg .* (hprime - (1.0 - 0.03 * dt) .* h) - ((tau_a + 0.03) .* Q_reg .* h + ebar_energy) - 0.12 .* Ih - (0.10 ./ (0.5 + K_whanau)) .* ic + 0.0 .* z)) - 0.25 ./ max(0.1, h) - 0.15 - (0.25 + 2.50 .* ((20.0 + (agej - 1.0) .* dt) >= 65.0)) .* (l .^ 2)) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* ((1.0 - tau_l) .* w_reg .* z .* h .* ((1.0 - 0.65 .* ((20.0 + (agej - 1.0) .* dt) >= 65.0)) .* l)) + (agej >= Jr) .* p_super + Transfer_Geo + (agej == 1) .* YouthGrant) - aprime - Q_reg .* (hprime - (1.0 - 0.03 * dt) .* h) - ((tau_a + 0.03) .* Q_reg .* h + ebar_energy) - 0.12 .* Ih - (0.10 ./ (0.5 + K_whanau)) .* ic + 0.0 .* z) > 1e-4));

ret_firm  = @(aprime, a, z, w_reg, r) ...
    (z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) ...
    + log(double((z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) > 1e-6));

jd_init = struct();
for r_i = 1:N_reg
    ht = ['HH_',   Regions{r_i}];
    ft = ['Firm_', Regions{r_i}];
    n_d.(ft) = 0; n_a.(ft) = 4; n_z.(ft) = 2; N_j.(ft) = Inf;
    d_grid.(ft) = []; a_grid.(ft) = k_vec;
    z_grid.(ft) = [P.z_firm_low_vec(r_i); P.z_firm_high_vec(r_i)];
    pi_z.(ft)   = [0.85, 0.15; 0.15, 0.85];
    ReturnFn.(ft) = ret_firm; DiscountFactorParamNames.(ft) = {'beta_firm'};
    vfo.experienceasset.(ft) = 0; simo.experienceasset.(ft) = 0;

    n_d.(ht) = [2, 2, 2]; n_a.(ht) = [n_a1, n_h, n_th]; n_z.(ht) = N_z; N_j.(ht) = J;
    d_grid.(ht) = [l_vec; ih_vec; ic_vec]; a_grid.(ht) = [a_vec; h_vec; th_vec];
    [zg_l, pz_h] = discretizeAR1_Rouwenhorst(P.mu_z_reg_vec(r_i) * (1 - P.rho_z), P.rho_z, P.sigma_z_vec(r_i), N_z);
    z_grid.(ht) = exp(zg_l);
    pi_z.(ht)   = pz_h;
    ReturnFn.(ht) = ret_hh_5d; vfo.ReturnFn_2d.(ht) = ret_hh_2d;
    DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    vfo.experienceasset.(ht) = 1; vfo.aprimeFn.(ht) = apFn;
    simo.experienceasset.(ht) = 1; simo.aprimeFn.(ht) = apFn;

    jd0 = zeros(n_a1, n_h, n_th, N_z);
    jd0(1, :, :, :) = 1.0 / (n_h * n_th * N_z);
    jd_init.(ht) = jd0;
end
simo.d_grid = d_grid; simo.a_grid = a_grid;
G = struct('n_d', n_d, 'n_a', n_a, 'n_z', n_z, 'N_j', N_j, ...
    'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid, 'pi_z', pi_z, ...
    'ReturnFn', ReturnFn, 'DiscountFactorParamNames', DiscountFactorParamNames, ...
    'vfo', vfo, 'simo', simo);
end

function St = solve_m4_state(P, G, jd_start, firm_cache)
Regions = P.Regions;
N_reg   = numel(Regions);
vfo_use = G.vfo;
if ~isempty(firm_cache)
    vfo_use.ReusePostParenting = firm_cache;
end
[V, Pol] = Solve_VFI_PhaseSplit(G.n_d, G.n_a, G.n_z, G.N_j, ...
    G.d_grid, G.a_grid, G.z_grid, G.pi_z, G.ReturnFn, P, G.DiscountFactorParamNames, vfo_use, Regions);
Cache = Precompute_HH_StationaryCache(Pol, G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, G.pi_z, P, G.simo, Regions);

SD = struct('ptweights', P.PTypeWeights(:));
jd = jd_start;
for it = 1:22
    [SD, MM] = PushForward_HH_Dist(SD, jd, Cache, Regions);
    P.PTypeWeights(1:N_reg) = 0.90 * MM.HH_Pop_Shares(:);
    SD.ptweights            = P.PTypeWeights(:);
    [jd_new, IG] = Build_IntergenTransitionMatrix(SD, Pol, V, ...
        G.n_d, G.n_a, G.n_z, G.d_grid, G.a_grid, G.z_grid, G.pi_z, P, Regions);
    err = 0.0;
    for r = 1:N_reg
        ht  = ['HH_', Regions{r}];
        err = max(err, sum(abs(jd_new.(ht)(:) - jd.(ht)(:))));
    end
    jd = jd_new;
    if err < 1e-6, break; end
end
[SD, MM] = PushForward_HH_Dist(SD, jd, Cache, Regions);
P.PTypeWeights(1:N_reg)    = 0.90 * MM.HH_Pop_Shares(:);
P.Endog_HH_Pop_Shares_Vec  = MM.HH_Pop_Shares';
P.Pupil_Cohort_Mass_Vec    = MM.Pupil_Cohort_Mass_Vec;
SD.ptweights               = P.PTypeWeights(:);
IG.MigMass                 = MM;

St = struct('Params', P, 'V', V, 'Policy', Pol, 'StationaryDist', SD, ...
    'jequaloneDist', jd, 'IG_Diagnostics', IG, ...
    'n_a', G.n_a, 'n_z', G.n_z, 'd_grid', G.d_grid, 'a_grid', G.a_grid, 'z_grid', G.z_grid);
end
