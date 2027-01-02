function test_wave_m5_newcomer_whanau_vfi()
%% WAVE M5.1 UNIT & INTEGRATION TEST: TIER-2 PHASE-2 ANCHORED VS. NEWCOMER K_WHANAU RAMP
% Verifies:
%   1. Profile schema & default false gate across NZ, FI, and SE twins.
%   2. 0-ULP Tier-1 identity when Enable_Newcomer_Whanau_Ramp == false.
%   3. Newcomer_Whanau_Init_Retention == 1.0 reproduces Tier-1 V, Policy, and Choice_Prob (< 1e-13)
%      with zero top-level _Anchored/_Newcomer PType struct pollution.
%   4. Strict Phase-2 newcomer attenuation (rho_init < 1.0), mover reset at PreParenting & intra-Phase-2
%      Midlife, stayer retention lift, counterfactual V_Mig_NoWhanauLoss wedge, and half-life monotonicity.
%   5. ReusePostParenting parity (< 1e-13) and zero raw GPU constructor tokens in modified solvers.

Ensure_Workbench_Initialized;
[~, vec_guard] = enable_vfi_cpu_accel('', {'FORCE_VECTORIZED'}); %#ok<NASGU>

%% 1. PROFILE SCHEMA & DEFAULT GATE INVARIANTS ACROSS COUNTRY TWINS
prof_list = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_Peruskoulu1967', 'SE_Grundskola1962'};
for kp = 1:numel(prof_list)
    DS = Load_Empirical_Profile(prof_list{kp});
    assert(isfield(DS, 'Lifecycle_Migration') && isfield(DS.Lifecycle_Migration, 'Structural_Lock'), ...
        'Missing Lifecycle_Migration.Structural_Lock on %s.', prof_list{kp});
    SL = DS.Lifecycle_Migration.Structural_Lock;
    assert(isfield(SL, 'Enable_Newcomer_Whanau_Ramp') && ~logical(SL.Enable_Newcomer_Whanau_Ramp), ...
        'Enable_Newcomer_Whanau_Ramp must default to false on %s.', prof_list{kp});
    assert(isfield(SL, 'Newcomer_Whanau_Init_Retention') && isfinite(SL.Newcomer_Whanau_Init_Retention) ...
        && SL.Newcomer_Whanau_Init_Retention >= 0.0 && SL.Newcomer_Whanau_Init_Retention <= 1.0, ...
        'Invalid Newcomer_Whanau_Init_Retention on %s.', prof_list{kp});
    assert(isfield(SL, 'Newcomer_Whanau_Rebuild_HalfLife_Yrs') && isfinite(SL.Newcomer_Whanau_Rebuild_HalfLife_Yrs) ...
        && SL.Newcomer_Whanau_Rebuild_HalfLife_Yrs > 0.0, ...
        'Invalid Newcomer_Whanau_Rebuild_HalfLife_Yrs on %s.', prof_list{kp});
end

%% 2. COMPACT MINI-5D FIXTURE (DT = 3, SELF-CONTAINED INLINE HANDLES FOR OCTAVE_POOL)
P_base  = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), 3);
Regions = P_base.Regions;
N_reg   = numel(Regions);
J       = P_base.J;

P_base.Enable_Lifecycle_Internal_Migration = true;
P_base.Enable_Newcomer_Whanau_Ramp         = false;
P_base.agej      = 1:J;
P_base.beta_firm = 0.90;
if ~isfield(P_base, 'beta_hh')
    P_base.beta_hh = 0.94;
end

DS_nz = Load_Empirical_Profile('NZ_Dunedin1972');
SL_nz = DS_nz.Lifecycle_Migration.Structural_Lock;
if ~isfield(P_base, 'Newcomer_Whanau_Init_Retention')
    P_base.Newcomer_Whanau_Init_Retention = double(SL_nz.Newcomer_Whanau_Init_Retention);
end
if ~isfield(P_base, 'Newcomer_Whanau_Rebuild_HalfLife_Yrs')
    P_base.Newcomer_Whanau_Rebuild_HalfLife_Yrs = double(SL_nz.Newcomer_Whanau_Rebuild_HalfLife_Yrs);
end

n_a1 = 7; n_h = 2; n_th = 3; N_z = 2;
a_vec  = linspace(0.0, 5.0, n_a1)';
h_vec  = [0.35; 1.15];
th_vec = [0.75; 1.00; 1.30];
l_vec  = [0.0; 0.8];
ih_vec = [0.0; 0.2];
ic_vec = [0.0; 0.5];
z_vec  = [0.85; 1.15];
pi_z_m = [0.85, 0.15; 0.15, 0.85];

n_k_f = 5;
k_vec = linspace(0.5, 3.0, n_k_f)';

n_d    = struct(); n_a    = struct(); n_z    = struct(); N_j  = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct(); pi_z = struct();
ReturnFn = struct();
DiscountFactorParamNames = struct();
vfo = struct();
vfo.experienceasset = struct();
vfo.aprimeFn        = struct();
vfo.ReturnFn_2d     = struct();

apFn = @(ic, theta_c, dt) min(1.30, max(0.75, theta_c + 0.04 * ic * dt));
ret_hh_5d = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, w_reg, r, Q_reg, p_super, K_whanau, agej, Jr, j_s1_start, j_s2_end, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - (0.12 ./ (1.0 + ((agej >= j_s1_start) & (agej <= j_s2_end)) .* K_whanau)) .* ic + 0.0 .* theta_c + 0.0 .* z)) ...
    + 0.25 .* log(max(0.1, h)) + 0.20 .* log(max(0.5, theta_c)) ...
    + ((agej >= j_s1_start) & (agej <= j_s2_end)) .* (0.35 .* log(1.0 + max(0.0, K_whanau))) ...
    - 0.35 .* (l .^ 2) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - (0.12 ./ (1.0 + ((agej >= j_s1_start) & (agej <= j_s2_end)) .* K_whanau)) .* ic + 0.0 .* theta_c + 0.0 .* z) > 1e-6));
ret_hh_2d = @(l, Ih, ic, aprime, hprime, a, h, z, w_reg, r, Q_reg, p_super, agej, Jr, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.12 .* ic + 0.0 .* z)) ...
    + 0.25 .* log(max(0.1, h)) - 0.35 .* (l .^ 2) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.12 .* ic + 0.0 .* z) > 1e-6));
ret_firm  = @(aprime, a, z, w_reg, r) ...
    (z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) ...
    + log(double((z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) > 1e-6));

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
    DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    vfo.experienceasset.(ht) = 1;
    vfo.aprimeFn.(ht)        = apFn;
    vfo.ReturnFn_2d.(ht)     = ret_hh_2d;

    assert(isfield(P_base, 'K_whanau') && isfield(P_base.K_whanau, ht) && all(P_base.K_whanau.(ht) > 0.0), ...
        'Expected positive calibrated K_whanau.%s on NZ_Dunedin1972.', ht);
end

%% 3. 0-ULP TIER-1 IDENTITY WHEN Enable_Newcomer_Whanau_Ramp == false
[V_t1, Pol_t1] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_base, DiscountFactorParamNames, vfo, Regions);

P_num0 = P_base;
P_num0.Enable_Newcomer_Whanau_Ramp = 0;
[V_om, Pol_om] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_num0, DiscountFactorParamNames, vfo, Regions);

assert(~isfield(Pol_t1, 'MigNewcomer'), 'Policy.MigNewcomer must be omitted when Tier-2 gate is false.');
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    assert(isequal(double(gather(V_t1.(ht))), double(gather(V_om.(ht)))), ...
        '0-ULP Tier-1 V parity failed for %s when Enable_Newcomer_Whanau_Ramp is false.', ht);
    assert(isequal(double(gather(Pol_t1.(ht))), double(gather(Pol_om.(ht)))), ...
        '0-ULP Tier-1 Policy parity failed for %s when Enable_Newcomer_Whanau_Ramp is false.', ht);
end
seam_flds = fieldnames(Pol_t1.MigSeams);
for ks = 1:numel(seam_flds)
    sf = seam_flds{ks};
    assert(~Pol_t1.MigSeams.(sf).Has_Newcomer_Whanau_Wedge, ...
        'Tier-1 seam %s must report Has_Newcomer_Whanau_Wedge == false.', sf);
end

%% 4. RHO_INIT == 1.0 REPRODUCES TIER-1 V, POLICY & SEAM PROBS TO < 1e-13
P_rho1 = P_base;
P_rho1.Enable_Newcomer_Whanau_Ramp    = true;
P_rho1.Newcomer_Whanau_Init_Retention = 1.0;

[V_r1, Pol_r1] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_rho1, DiscountFactorParamNames, vfo, Regions);

assert(isfield(Pol_r1, 'MigNewcomer') && Pol_r1.MigNewcomer.Enabled, ...
    'Policy.MigNewcomer must be populated when Enable_Newcomer_Whanau_Ramp is true.');
assert(max(abs(Pol_r1.MigNewcomer.Retention_By_J - 1.0)) == 0.0, ...
    'Retention_By_J must equal 1.0 everywhere when rho_init == 1.0.');
assert(numel(fieldnames(V_r1)) == 2 * N_reg, ...
    'Top-level V must contain strictly 4 Firm + 4 HH fields (no _Anchored/_Newcomer pollution).');

for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    v_diff = max(abs(double(gather(V_r1.(ht)(:))) - double(gather(V_t1.(ht)(:)))));
    assert(v_diff < 1e-13, 'rho_init=1.0 V parity failed for %s (max diff = %.3e).', ht, v_diff);

    p_diff = max(abs(double(gather(Pol_r1.(ht)(:))) - double(gather(Pol_t1.(ht)(:)))));
    assert(p_diff == 0.0, 'rho_init=1.0 Anchored Policy parity failed for %s.', ht);

    pn_diff = max(abs(double(gather(Pol_r1.MigNewcomer.Policy_Full.(ht)(:))) - double(gather(Pol_t1.(ht)(:)))));
    assert(pn_diff == 0.0, 'rho_init=1.0 Newcomer Policy_Full parity failed for %s.', ht);
end

for ks = 1:numel(seam_flds)
    sf = seam_flds{ks};
    M1 = Pol_t1.MigSeams.(sf);
    M2 = Pol_r1.MigSeams.(sf);
    for r = 1:N_reg
        ht = ['HH_', Regions{r}];
        cp_diff = max(abs(M2.Origin.(ht).Choice_Prob(:) - M1.Origin.(ht).Choice_Prob(:)));
        assert(cp_diff < 1e-13, 'rho_init=1.0 Choice_Prob parity failed on %s/%s (%.3e).', sf, ht, cp_diff);
        if M2.Has_Newcomer_Whanau_Wedge
            nw_diff = max(abs(M2.Origin.(ht).V_Mig_NoWhanauLoss(:) - M2.Origin.(ht).V_Mig_Origin(:)));
            assert(nw_diff < 1e-13, 'rho_init=1.0 V_Mig_NoWhanauLoss parity failed on %s/%s.', sf, ht);
        end
    end
end

%% 5. RHO_INIT < 1.0 ATTENUATION, INTRA-PHASE-2 MIDLIFE RESET & HALF-LIFE MONOTONICITY
P_ramp = P_base;
P_ramp.Enable_Newcomer_Whanau_Ramp = true;
assert(P_ramp.Newcomer_Whanau_Init_Retention < 1.0, ...
    'Expected profile Newcomer_Whanau_Init_Retention < 1.0 for attenuation test.');

[V_m5, Pol_m5] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_ramp, DiscountFactorParamNames, vfo, Regions);

MN   = Pol_m5.MigNewcomer;
j_p2 = MN.j_p2;
rho0 = P_ramp.Newcomer_Whanau_Init_Retention;
hl0  = P_ramp.Newcomer_Whanau_Rebuild_HalfLife_Yrs;

% Verify dt-invariant exponential retention schedule and mover reset at every Phase-2 sub-range start
for sr = 1:numel(MN.p2_ranges)
    sub_j = MN.p2_ranges{sr};
    assert(abs(MN.Retention_By_J(sub_j(1)) - rho0) < 1e-15, ...
        'Newcomer retention must reset to rho_init at Phase-2 sub-range start j=%d.', sub_j(1));
    exp_rho = 1.0 - (1.0 - rho0) .* (2.0 .^ (-((sub_j - sub_j(1)) .* double(P_ramp.dt)) ./ hl0));
    assert(max(abs(MN.Retention_By_J(sub_j) - exp_rho)) < 1e-15, ...
        'Retention_By_J mismatch on sub-range starting at j=%d.', sub_j(1));
    if numel(sub_j) > 1
        assert(all(diff(MN.Retention_By_J(sub_j)) > 0.0), ...
            'Retention_By_J must strictly recover across multi-period Phase-2 sub-range.');
    end
end

% V_Newcomer must lie strictly below V_Anchored on all finite Phase-2 nodes
for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    V_anc_p2 = double(gather(V_m5.(ht)(:, :, :, :, j_p2)));
    V_new_p2 = double(gather(MN.V_Phase2.(ht)));
    fin_mask = isfinite(V_anc_p2(:)) & isfinite(V_new_p2(:));
    assert(any(fin_mask) && all(V_new_p2(fin_mask) < V_anc_p2(fin_mask)), ...
        'Expected V_Newcomer < V_Anchored across finite Phase-2 states for %s when rho_init < 1.', ht);
end

for ks = 1:numel(seam_flds)
    sf  = seam_flds{ks};
    M_t = Pol_t1.MigSeams.(sf);
    M_5 = Pol_m5.MigSeams.(sf);
    if strcmp(sf, 'Retirement')
        assert(~M_5.Has_Newcomer_Whanau_Wedge, 'Retirement seam must not carry Phase-2 newcomer wedge.');
        for r = 1:N_reg
            ht = ['HH_', Regions{r}];
            assert(isequal(M_5.Origin.(ht).Choice_Prob, M_t.Origin.(ht).Choice_Prob), ...
                'Retirement Choice_Prob must be 0-ULP invariant to Phase-2 K_whanau ramp (%s).', ht);
        end
    elseif M_5.j_idx >= j_p2(1) && M_5.j_idx <= j_p2(end)
        assert(M_5.Has_Newcomer_Whanau_Wedge, ...
            'Phase-2 seam %s must carry Has_Newcomer_Whanau_Wedge == true.', sf);
        for r = 1:N_reg
            ht = ['HH_', Regions{r}];
            p_stay_t1 = M_t.Origin.(ht).Choice_Prob(:, :, :, :, r);
            p_stay_m5 = M_5.Origin.(ht).Choice_Prob(:, :, :, :, r);
            assert(mean(p_stay_m5(:)) > mean(p_stay_t1(:)), ...
                'Mean stayer probability must rise under newcomer K_whanau loss on %s/%s.', sf, ht);
            v_nowedge = M_5.Origin.(ht).V_Mig_NoWhanauLoss(:);
            v_actual  = M_5.Origin.(ht).V_Mig_Origin(:);
            fin_v     = isfinite(v_nowedge) & isfinite(v_actual);
            assert(any(fin_v) && all(v_nowedge(fin_v) >= v_actual(fin_v) - 1e-14) ...
                && mean(v_nowedge(fin_v) - v_actual(fin_v)) > 0.0, ...
                'Counterfactual V_Mig_NoWhanauLoss must exceed V_Mig_Origin on %s/%s.', sf, ht);
        end
    end
end

% Half-life monotonicity: faster rebuilding (0.5 * T_half) yields higher V_Newcomer than slower (2.0 * T_half)
if any(cellfun(@numel, MN.p2_ranges) > 1)
    P_fast = P_ramp;
    P_fast.Newcomer_Whanau_Rebuild_HalfLife_Yrs = 0.5 * hl0;
    P_slow = P_ramp;
    P_slow.Newcomer_Whanau_Rebuild_HalfLife_Yrs = 2.0 * hl0;

    [~, Pol_fast] = Solve_VFI_PhaseSplit( ...
        n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_fast, DiscountFactorParamNames, vfo, Regions);
    [~, Pol_slow] = Solve_VFI_PhaseSplit( ...
        n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_slow, DiscountFactorParamNames, vfo, Regions);

    for r = 1:N_reg
        ht = ['HH_', Regions{r}];
        vf_p2 = double(gather(Pol_fast.MigNewcomer.V_Phase2.(ht)));
        vs_p2 = double(gather(Pol_slow.MigNewcomer.V_Phase2.(ht)));
        fin_h = isfinite(vf_p2(:)) & isfinite(vs_p2(:));
        assert(any(fin_h) && all(vf_p2(fin_h) >= vs_p2(fin_h) - 1e-14) && mean(vf_p2(fin_h) - vs_p2(fin_h)) > 0.0, ...
            'Faster whanau rebuild half-life must increase Phase-2 Newcomer value in %s.', ht);
    end
end

%% 6. ReusePostParenting PARITY UNDER TIER-2 8-PTYPE PHASE-2 SPLIT
vfo_reuse = vfo;
vfo_reuse.ReusePostParenting = struct('V', V_m5, 'Policy', Pol_m5);
[V_reu, Pol_reu] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_ramp, DiscountFactorParamNames, vfo_reuse, Regions);

for r = 1:N_reg
    ht = ['HH_', Regions{r}];
    assert(max(abs(double(gather(V_reu.(ht)(:))) - double(gather(V_m5.(ht)(:))))) < 1e-13, ...
        'ReusePostParenting V parity failed under Tier-2 ramp for %s.', ht);
    assert(max(abs(double(gather(Pol_reu.MigNewcomer.V_Phase2.(ht)(:))) - double(gather(Pol_m5.MigNewcomer.V_Phase2.(ht)(:))))) < 1e-13, ...
        'ReusePostParenting Newcomer V_Phase2 parity failed for %s.', ht);
end

%% 7. PLATFORM HYGIENE: ZERO RAW GPU CONSTRUCTOR TOKENS IN MODIFIED SOLVERS
chk_files = { ...
    fullfile('src', 'solvers', 'Apply_PhaseSeam_Migration_VFI.m'), ...
    fullfile('src', 'solvers', 'Solve_VFI_PhaseSplit.m')};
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

fprintf('PASS: test_wave_m5_newcomer_whanau_vfi (schema, 0-ULP disabled, rho=1 parity, attenuation, Midlife reset, half-life & ReusePostParenting).\n');
end
