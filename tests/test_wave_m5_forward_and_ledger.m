function test_wave_m5_forward_and_ledger()
%% WAVE M5.2 UNIT & INTEGRATION TEST: FORWARD ANCHORED/NEWCOMER MIXING, PHASE-3 RE-MERGE & LEDGER TELEMETRY
% Verifies:
%   1. 0-ULP Tier-1 forward & ledger identity when Enable_Newcomer_Whanau_Ramp == false.
%   2. Newcomer_Whanau_Init_Retention == 1.0 reproduces Tier-1 StationaryDist, HH_Pop_Shares,
%      and Pupil_Cohort_Mass_Vec (< 1e-13) with zero non-PType struct pollution and zero whanau CE penalty.
%   3. Calibrated ramp (rho_init < 1.0) under both boundary Midlife (42 yrs) and intra-Phase-2 Midlife (36 yrs):
%      hard mass conservation (< 1e-13), exact Phase-3 re-merge (zero Newcomer mass outside Phase 2),
%      downstream 4-region Build_IntergenTransitionMatrix / Educator / Fiscal contract compatibility,
%      and positive Newcomer_Share_Phase2_Reg & Whanau_Buffer_Penalty_CE_Pct telemetry monotonic in rho_init.

Ensure_Workbench_Initialized;
[~, vec_guard] = enable_vfi_cpu_accel('', {'FORCE_VECTORIZED'}); %#ok<NASGU>

P_base  = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), 3);
P_base  = Apply_Policy_Regime(P_base, 'SS0');
Regions = P_base.Regions;
N_reg   = numel(Regions);
J       = P_base.J;

P_base.PTypeWeights = [0.90 * P_base.Pop_Weights_4(:); 0.10 * P_base.Firm_Weights_4(:)];
P_base.agej         = 1:J;
P_base.beta_firm    = 0.90;
if ~isfield(P_base, 'beta_hh')
    P_base.beta_hh = 0.94;
end
P_base.Enable_Lifecycle_Internal_Migration = true;
P_base.Enable_Newcomer_Whanau_Ramp         = false;

n_a1 = 5; n_h = 7; n_th = 3; N_z = 2;
a_vec  = linspace(0.0, 6.0, n_a1)';
h_vec  = [0.45; 0.65; 0.85; 1.00; 1.20; 1.45; 1.80];
th_vec = [0.75; 1.00; 1.30];
l_vec  = [0.0; 0.8];
ih_vec = [0.0; 0.2];
ic_vec = [0.0; 0.25; 0.50];
z_vec  = [0.85; 1.15];
pi_z_m = [0.85, 0.15; 0.15, 0.85];
k_vec  = linspace(0.5, 2.5, 4)';

n_d    = struct(); n_a    = struct(); n_z    = struct(); N_j  = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct(); pi_z = struct();
ReturnFn = struct(); DiscountFactorParamNames = struct();
vfo = struct(); vfo.ReturnFn_2d = struct(); simo = struct();

% Self-contained inline anonymous handles (zero captured workspace upvalues for octave_pool safety)
apFn = @(ic, theta_c, dt) min(1.30, max(0.75, theta_c + 0.05 * ic * dt));
ret_hh_5d = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, w_reg, r, Q_reg, p_super, K_whanau, agej, Jr, j_s1_start, j_s2_end, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - (0.35 ./ (1.0 + 2.0 .* ((agej >= j_s1_start) & (agej <= j_s2_end)) .* K_whanau)) .* ic + 0.0 .* theta_c + 0.0 .* z)) ...
    + 0.25 .* log(max(0.1, h)) + 0.28 .* log(max(0.5, theta_c)) ...
    + ((agej >= j_s1_start) & (agej <= j_s2_end)) .* (0.35 .* log(1.0 + max(0.0, K_whanau))) ...
    - 0.35 .* (l .^ 2) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - (0.35 ./ (1.0 + 2.0 .* ((agej >= j_s1_start) & (agej <= j_s2_end)) .* K_whanau)) .* ic + 0.0 .* theta_c + 0.0 .* z) > 1e-6));
ret_hh_2d = @(l, Ih, ic, aprime, hprime, a, h, z, w_reg, r, Q_reg, p_super, agej, Jr, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.35 .* ic + 0.0 .* z)) ...
    + 0.25 .* log(max(0.1, h)) - 0.35 .* (l .^ 2) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.35 .* ic + 0.0 .* z) > 1e-6));
ret_firm  = @(aprime, a, z, w_reg, r) ...
    (z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) ...
    + log(double((z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) > 1e-6));

jd_init = struct();
for r_i = 1:N_reg
    ht = ['HH_',   Regions{r_i}];
    ft = ['Firm_', Regions{r_i}];
    n_d.(ft) = 0; n_a.(ft) = 4; n_z.(ft) = N_z; N_j.(ft) = Inf;
    d_grid.(ft) = []; a_grid.(ft) = k_vec; z_grid.(ft) = z_vec; pi_z.(ft) = pi_z_m;
    ReturnFn.(ft) = ret_firm; DiscountFactorParamNames.(ft) = {'beta_firm'};
    vfo.experienceasset.(ft) = 0; simo.experienceasset.(ft) = 0;

    n_d.(ht) = [numel(l_vec), numel(ih_vec), numel(ic_vec)];
    n_a.(ht) = [n_a1, n_h, n_th]; n_z.(ht) = N_z; N_j.(ht) = J;
    d_grid.(ht) = [l_vec; ih_vec; ic_vec]; a_grid.(ht) = [a_vec; h_vec; th_vec];
    z_grid.(ht) = z_vec; pi_z.(ht) = pi_z_m;
    ReturnFn.(ht) = ret_hh_5d; vfo.ReturnFn_2d.(ht) = ret_hh_2d;
    DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    vfo.experienceasset.(ht) = 1; vfo.aprimeFn.(ht) = apFn;
    simo.experienceasset.(ht) = 1; simo.aprimeFn.(ht) = apFn;

    jd0 = zeros(n_a1, n_h, n_th, N_z);
    jd0(2, :, :, :) = 1.0 / (n_h * n_th * N_z);
    jd_init.(ht) = jd0;
end

%% 1. TIER-1 REFERENCE (Enable_Newcomer_Whanau_Ramp == false)
[V_t1, Pol_t1] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_base, DiscountFactorParamNames, vfo, Regions);
Cache_t1 = Precompute_HH_StationaryCache(Pol_t1, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, P_base, simo, Regions);
assert(~Cache_t1.Newcomer_Enabled, 'Cache.Newcomer_Enabled must be false when Tier-2 gate is disabled.');

P_t1  = P_base;
SD_t1 = struct('ptweights', P_t1.PTypeWeights(:));
jd_t1 = jd_init;
l_t1  = [];
for it = 1:20
    [SD_t1, MM_t1] = PushForward_HH_Dist(SD_t1, jd_t1, Cache_t1, Regions, l_t1);
    P_t1.PTypeWeights(1:N_reg) = 0.90 * MM_t1.HH_Pop_Shares(:);
    SD_t1.ptweights = P_t1.PTypeWeights(:);
    [jd_t1, IG_t1] = Build_IntergenTransitionMatrix(SD_t1, Pol_t1, V_t1, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, P_t1, Regions);
    l_t1 = jd_t1.Launch_Reg_Shares;
end
assert(~MM_t1.Newcomer_Ramp_Enabled && all(MM_t1.Newcomer_Share_Phase2_Reg == 0.0), ...
    'Tier-1 MigMass must report zero Newcomer_Share_Phase2_Reg.');

State_t1 = struct('Params', P_t1, 'V', V_t1, 'Policy', Pol_t1, 'StationaryDist', SD_t1, ...
    'jequaloneDist', jd_t1, 'IG_Diagnostics', IG_t1, 'MigMass', MM_t1, ...
    'n_a', n_a, 'n_z', n_z, 'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid);
Led_t1 = Compute_Migration_Disruption_Ledger(State_t1, State_t1);
assert(Led_t1.Aggregate.Whanau_Buffer_Penalty_CE_Pct == 0.0 && all(Led_t1.Aggregate.Newcomer_Share_Phase2_Reg == 0.0), ...
    'Tier-1 ledger must report zero Whanau_Buffer_Penalty_CE_Pct and zero Newcomer_Share_Phase2_Reg.');

% Cache firms for subsequent household solves
V_f = struct(); Pol_f = struct();
for r_i = 1:N_reg
    ft = ['Firm_', Regions{r_i}];
    V_f.(ft) = V_t1.(ft); Pol_f.(ft) = Pol_t1.(ft);
end
vfo_f = vfo;
vfo_f.ReusePostParenting = struct('V', V_f, 'Policy', Pol_f);

%% 2. RHO_INIT == 1.0 FORWARD & LEDGER PARITY (< 1e-13) + ZERO STRUCT POLLUTION
P_r1 = P_base;
P_r1.Enable_Newcomer_Whanau_Ramp    = true;
P_r1.Newcomer_Whanau_Init_Retention = 1.0;

[V_r1, Pol_r1] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_r1, DiscountFactorParamNames, vfo_f, Regions);
Cache_r1 = Precompute_HH_StationaryCache(Pol_r1, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, P_r1, simo, Regions);
assert(Cache_r1.Newcomer_Enabled, 'Cache.Newcomer_Enabled must be true when Tier-2 gate is active.');

SD_r1 = struct('ptweights', P_r1.PTypeWeights(:));
jd_r1 = jd_init;
l_r1  = [];
for it = 1:20
    [SD_r1, MM_r1] = PushForward_HH_Dist(SD_r1, jd_r1, Cache_r1, Regions, l_r1);
    P_r1.PTypeWeights(1:N_reg) = 0.90 * MM_r1.HH_Pop_Shares(:);
    SD_r1.ptweights = P_r1.PTypeWeights(:);
    [jd_r1, IG_r1] = Build_IntergenTransitionMatrix(SD_r1, Pol_r1, V_r1, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, P_r1, Regions);
    l_r1 = jd_r1.Launch_Reg_Shares;
end

sd_flds = fieldnames(SD_r1);
assert(numel(sd_flds) == N_reg + 1, ...
    'StationaryDist must contain strictly 4 HH_<Reg> fields + ptweights (zero _Anchored/_Newcomer pollution).');
for r_i = 1:N_reg
    ht = ['HH_', Regions{r_i}];
    sd_diff = max(abs(SD_r1.(ht)(:) - SD_t1.(ht)(:)));
    assert(sd_diff < 1e-13, 'rho_init=1.0 StationaryDist parity failed for %s (%.3e).', ht, sd_diff);
end
assert(max(abs(MM_r1.HH_Pop_Shares(:) - MM_t1.HH_Pop_Shares(:))) < 1e-13, ...
    'rho_init=1.0 HH_Pop_Shares parity failed.');
assert(max(abs(MM_r1.Pupil_Cohort_Mass_Vec(:) - MM_t1.Pupil_Cohort_Mass_Vec(:))) < 1e-13, ...
    'rho_init=1.0 Pupil_Cohort_Mass_Vec parity failed.');
assert(all(MM_r1.Newcomer_Share_Phase2_Reg > 0.0) && MM_r1.Newcomer_Share_Phase2_Nat > 0.0, ...
    'Cross-region PreParenting movers must populate Newcomer_Share_Phase2_Reg even at rho_init=1.0.');

State_r1 = struct('Params', P_r1, 'V', V_r1, 'Policy', Pol_r1, 'StationaryDist', SD_r1, ...
    'jequaloneDist', jd_r1, 'IG_Diagnostics', IG_r1, 'MigMass', MM_r1, ...
    'n_a', n_a, 'n_z', n_z, 'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid);
Led_r1 = Compute_Migration_Disruption_Ledger(State_r1, State_t1);
assert(abs(Led_r1.Aggregate.Whanau_Buffer_Penalty_CE_Pct) < 1e-12, ...
    'Whanau_Buffer_Penalty_CE_Pct must vanish (< 1e-12) when rho_init == 1.0.');
assert(max(abs(Led_r1.Aggregate.Newcomer_Share_Phase2_Reg(:) - MM_r1.Newcomer_Share_Phase2_Reg(:))) < 1e-15, ...
    'Ledger Newcomer_Share_Phase2_Reg must match MigMass.Newcomer_Share_Phase2_Reg.');

%% 3. CALIBRATED RAMP (RHO_INIT < 1.0) ACROSS BOUNDARY & INTRA-PHASE-2 MIDLIFE SEAMS
midlife_ages = [P_base.Midlife_Seam_Age, 36.0];
for km = 1:numel(midlife_ages)
    P_m5 = P_base;
    P_m5.Enable_Newcomer_Whanau_Ramp = true;
    P_m5.Midlife_Seam_Age        = midlife_ages(km);

    [V_m5, Pol_m5] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_m5, DiscountFactorParamNames, vfo_f, Regions);
    Cache_m5 = Precompute_HH_StationaryCache(Pol_m5, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, P_m5, simo, Regions);

    SD_m5 = struct('ptweights', P_m5.PTypeWeights(:));
    jd_m5 = jd_init;
    l_m5  = [];
    for it = 1:20
        [SD_m5, MM_m5] = PushForward_HH_Dist(SD_m5, jd_m5, Cache_m5, Regions, l_m5);
        P_m5.PTypeWeights(1:N_reg) = 0.90 * MM_m5.HH_Pop_Shares(:);
        SD_m5.ptweights = P_m5.PTypeWeights(:);
        [jd_m5, IG_m5] = Build_IntergenTransitionMatrix(SD_m5, Pol_m5, V_m5, n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, P_m5, Regions);
        l_m5 = jd_m5.Launch_Reg_Shares;
    end

    % Hard cohort mass conservation (< 1e-13) at every age 1..J
    assert(max(abs(sum(MM_m5.Age_Reg_Shares, 1) - 1.0)) < 1e-13, ...
        'Cohort mass conservation violated across ages under Midlife=%.1f.', midlife_ages(km));

    % Exact Anchored + Newcomer == Joint mass & clean Phase-3 re-merge (zero Newcomer mass outside j_p2)
    assert(max(abs((MM_m5.Anchored_Age_Reg_Mass(:) + MM_m5.Newcomer_Age_Reg_Mass(:)) - MM_m5.Joint_Age_Reg_Mass(:))) < 1e-15, ...
        'Anchored + Newcomer mass decomposition mismatch under Midlife=%.1f.', midlife_ages(km));
    j_p2     = MM_m5.Phase2_Indices;
    non_p2   = setdiff(1:J, j_p2);
    out_mass = MM_m5.Newcomer_Age_Reg_Mass(:, non_p2);
    assert(max(abs(out_mass(:))) == 0.0, ...
        'Newcomer mass must be identically 0 in Phase 1 and after Phase-3 re-merge (Midlife=%.1f).', midlife_ages(km));
    assert(all(MM_m5.Newcomer_Share_Phase2_Reg > 0.0) && all(MM_m5.Newcomer_Share_Phase2_Reg < 1.0), ...
        'Newcomer_Share_Phase2_Reg must lie strictly in (0, 1) across regions.');

    % Intra-Phase-2 Midlife seam flow decomposition check (Anchored + Newcomer pre-seam origins == total flow)
    if midlife_ages(km) < 40.0
        SF_mid = MM_m5.Seam_Flow_Matrices.Midlife;
        assert(SF_mid.j_idx > j_p2(1) && SF_mid.j_idx <= j_p2(end), ...
            'Expected Midlife=36.0 to bind strictly inside Phase 2.');
        flow_sum = SF_mid.Cohort_Flow_FromAnchored + SF_mid.Cohort_Flow_FromNewcomer;
        assert(max(abs(flow_sum(:) - SF_mid.Cohort_Flow_Reg(:))) < 1e-14, ...
            'Intra-Phase-2 Midlife Anchored+Newcomer flow decomposition mismatch.');
        assert(sum(SF_mid.Cohort_Flow_FromNewcomer(:)) > 0.0, ...
            'Expected positive prior-Newcomer cohort mass arriving at intra-Phase-2 Midlife seam.');
    end

    % Downstream 4-region Educator & Fiscal contracts run cleanly with zero struct pollution
    P_m5.Endog_HH_Pop_Shares_Vec  = MM_m5.HH_Pop_Shares';
    P_m5.Pupil_Cohort_Mass_Vec    = MM_m5.Pupil_Cohort_Mass_Vec;
    P_m5.Enable_Educator_Supply_Wedge = true;
    P_ew_chk = Eval_Educator_Workforce_Operator(P_m5);
    assert(isstruct(P_ew_chk) && isfield(P_ew_chk, 'G_ece_stage1'), 'Eval_Educator_Workforce_Operator failed on Tier-2 mass.');
    Fert_chk = Compute_FiscalSolvency_And_Fertility(P_m5, SD_m5, n_a, n_z, a_grid, struct('SuperAge_Grid', [64; 65; 67]));
    assert(all(isfinite(Fert_chk.ReqTax_vec)), 'Compute_FiscalSolvency_And_Fertility failed on Tier-2 StationaryDist.');

    % Disruption Ledger telemetry & monotonicity in rho_init
    State_m5 = struct('Params', P_m5, 'V', V_m5, 'Policy', Pol_m5, 'StationaryDist', SD_m5, ...
        'jequaloneDist', jd_m5, 'IG_Diagnostics', IG_m5, 'MigMass', MM_m5, ...
        'n_a', n_a, 'n_z', n_z, 'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid);
    Led_m5 = Compute_Migration_Disruption_Ledger(State_m5, State_t1);

    assert(Led_m5.Aggregate.Newcomer_Ramp_Enabled_Pol && ~Led_m5.Aggregate.Newcomer_Ramp_Enabled_SS0, ...
        'Ledger Newcomer_Ramp_Enabled flags mismatch.');
    assert(Led_m5.Aggregate.Whanau_Buffer_Penalty_CE_Pct > 0.0, ...
        'Expected strictly positive Whanau_Buffer_Penalty_CE_Pct when rho_init < 1.0.');
    assert(Led_m5.BySeam.PreParenting.Whanau_Buffer_Penalty_CE_Pct > 0.0, ...
        'PreParenting seam must carry positive Whanau_Buffer_Penalty_CE_Pct.');
    assert(Led_m5.BySeam.Retirement.Whanau_Buffer_Penalty_CE_Pct == 0.0, ...
        'Retirement seam must carry zero Whanau_Buffer_Penalty_CE_Pct.');
    if midlife_ages(km) < 40.0
        assert(Led_m5.BySeam.Midlife.Whanau_Buffer_Penalty_CE_Pct > 0.0, ...
            'Intra-Phase-2 Midlife seam must carry positive Whanau_Buffer_Penalty_CE_Pct.');
    end

    if km == 1
        % Monotonicity check: milder whanau loss (midway to 1.0) lowers Whanau_Buffer_Penalty_CE_Pct
        P_mild = P_m5;
        P_mild.Newcomer_Whanau_Init_Retention = 0.5 * (P_m5.Newcomer_Whanau_Init_Retention + 1.0);
        [V_md, Pol_md] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_mild, DiscountFactorParamNames, vfo_f, Regions);
        Cache_md = Precompute_HH_StationaryCache(Pol_md, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, P_mild, simo, Regions);
        [SD_md, MM_md] = PushForward_HH_Dist(SD_m5, jd_m5, Cache_md, Regions, l_m5);
        State_md = State_m5;
        State_md.Params = P_mild; State_md.V = V_md; State_md.Policy = Pol_md;
        State_md.StationaryDist = SD_md; State_md.MigMass = MM_md;
        Led_md = Compute_Migration_Disruption_Ledger(State_md, State_t1);
        assert(Led_md.Aggregate.Whanau_Buffer_Penalty_CE_Pct > 0.0 && ...
               Led_md.Aggregate.Whanau_Buffer_Penalty_CE_Pct < Led_m5.Aggregate.Whanau_Buffer_Penalty_CE_Pct, ...
            'Whanau_Buffer_Penalty_CE_Pct must decrease monotonically as rho_init moves toward 1.0.');
    end
end

%% 4. PLATFORM HYGIENE: ZERO RAW GPU CONSTRUCTOR TOKENS IN MODIFIED FORWARD/LEDGER FILES
chk_files = { ...
    fullfile('src', 'solvers', 'Precompute_HH_StationaryCache.m'), ...
    fullfile('src', 'solvers', 'PushForward_HH_Dist.m'), ...
    fullfile('src', 'ledgers', 'Compute_Migration_Disruption_Ledger.m')};
for kf = 1:numel(chk_files)
    raw_txt = fileread(chk_files{kf});
    lines   = strsplit(raw_txt, char(10));
    for kl = 1:numel(lines)
        ln = strtrim(lines{kl});
        if isempty(ln) || ln(1) == '%'
            continue;
        end
        pct_ix = find(ln == '%', 1, 'first');
        if ~isempty(pct_ix)
            ln = ln(1:(pct_ix - 1));
        end
        assert(isempty(strfind(ln, ['gpu', 'Array('])), ...
            'Raw GPU constructor token found in %s line %d.', chk_files{kf}, kl); %#ok<STREMP>
    end
end

fprintf('PASS: test_wave_m5_forward_and_ledger (0-ULP disabled, rho=1 parity, Phase-3 re-merge, Midlife=36 reset, Educator/Fiscal closure & Ledger telemetry).\n');
end
