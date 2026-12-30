function Out = audit_day0_cohort_incidence_and_stability_frontier(Opts)
%% SUB-WAVE 3: DAY-0 COHORT BALANCE-SHEET INCIDENCE & STABILITY-ENVELOPE FRONTIER
% File: scripts/audit_day0_cohort_incidence_and_stability_frontier.m
% Hermetic, read-only diagnostic evaluating:
%   1. Static Table-30 ramp pass-through (0.28x heuristic) vs. exact Day-0 Hirano-Toda
%      backward-Euler capitalization (MIT & PreAnnounced) against Track 0A / Track 0B.
%   2. Regional dollar balance-sheet revaluations (BNZD and NZD/HH) & Sector 4B UAGC relief.
%   3. Age-at-launch x LVR-stratified (0%, 50%, 80%, 90%) remaining-lifetime CE% & equity hits.
%   4. 12-Design Stability Envelope Frontier across Levers A, B, C, D & Combined B2+C1 Compact
%      to test genuine operating-envelope widening vs. Bode waterbed pain relocation.
% Zero writes to output/ or tests/output/; zero new Enable_* flags in src/.

if nargin < 1 || isempty(Opts)
    Opts = struct();
end

here_dir = fileparts(mfilename('fullpath'));
root_dir = fileparts(here_dir);
addpath(fullfile(root_dir, 'src', 'config'));

profiles     = get_cell_opt(Opts, 'Profiles', {'NZ_Dunedin1972', 'NZ_GUiNZ2009'});
solve_vfi_ss = get_bool_opt(Opts, 'Solve_5D_Bellman_Anchor', true);
nz_vfi       = round(get_num_opt(Opts, 'n_z_pts', 3));

[~, ~] = Ensure_Workbench_Initialized(struct(), struct());
enable_vfi_cpu_accel();

Out = struct();
Out.Profiles = struct();

for p_idx = 1:numel(profiles)
    prof_id = char(profiles{p_idx});
    t_start = tic;

    % 1. Canonical dt = 3 workbench, baseline Table 30/31, Local Council Rates, & Transition Path:
    [P3, Regs, pop_sh] = Ensure_Workbench_Initialized(struct( ...
        'Profile_ID', prof_id, 'Profile_Name', prof_id, 'Spatial_Mode', '4reg', ...
        'dt', 3, 'n_z_pts', nz_vfi), struct('ForceConfigure', true));
    pop_w   = double(pop_sh(:)');
    pop_w   = pop_w / sum(pop_w);
    N_reg   = numel(Regs);
    idx_akl = P3.Primate_Region_Idx;

    T30_Analytic = Compute_Cohort_Incidence_And_TaxBase_Ledger(P3, [], struct('Write_CSV', false));
    LR_Base      = Compute_Local_Rates_And_Infra_Dividend_Ledger(P3, struct('Write_CSV', false));
    HT           = Resolve_Profile_Headline_Targets(P3);
    RPS          = Default_Reform_Phase_Specs(P3, true);

    % Optional 61-pt dt = 3 solved 5D Bellman steady-state check on exact Table-30 asset grid:
    Sol_5D       = struct();
    T30_Bellman  = struct();
    if solve_vfi_ss
        Sol_5D      = solve_table30_aligned_5d_ss0(P3, Regs);
        T30_Bellman = Compute_Cohort_Incidence_And_TaxBase_Ledger(P3, Sol_5D, struct('Write_CSV', false));
    end

    % 2. Build canonical manifold (V0_ajk, D0_ajk) aligned to Table 30 & Table 31 regional wealth:
    Man = build_incidence_manifold(P3, Regs, pop_w, T30_Analytic, LR_Base, Sol_5D);

    % 3. Evaluate all 12 Stabilization Designs through Solve_Spatial_GE_Transition:
    Designs = build_stabilization_designs(P3, RPS, Regs, pop_w, Man, LR_Base, HT);

    % 4. Evaluate LVR-Stratified Cohort Matrix (Ages 25..75 x LVR {0%, 50%, 80%, 90%}):
    LVR_Audit = evaluate_lvr_cohort_matrix(P3, Regs, pop_w, idx_akl, Man, Designs);

    elapsed_s = toc(t_start);
    print_subwave3_report(prof_id, elapsed_s, P3, Regs, pop_w, idx_akl, ...
        T30_Analytic, T30_Bellman, LR_Base, Man, Designs, LVR_Audit);

    Out.Profiles.(prof_id) = struct( ...
        'Profile_ID', prof_id, 'Elapsed_Sec', elapsed_s, ...
        'T30_Analytic', T30_Analytic, 'T30_Bellman', T30_Bellman, ...
        'Manifold', Man, 'Designs', Designs, 'LVR_Audit', LVR_Audit);
end
end

%% ========================================================================
%  1. SOLVE 61-PT DT=3 5D BELLMAN STEADY STATE ALIGNED TO TABLE-30 a_grid
%% ========================================================================
function Sol = solve_table30_aligned_5d_ss0(P3, Regs)
[G5, ~, P0] = Build_Resilience_VFI_Grids5D(P3, 'compact');
P0.G_ece    = P0.G_ece_stage1;
nd_vec      = [4, 3, 5];
na_vec      = [61, 5, 5];
d_vec       = [linspace(0.0, 1.0, 4)'; linspace(0.0, 0.25, 3)'; [0.00; 0.03; 0.10; 0.20; 0.35]];
a_vec61     = 25.0 * (linspace(0.0, 1.0, 61)' .^ 3.0); % Exact Table-30 61-pt asset grid
h_vec5      = [0.45; 0.75; 1.00; 1.35; 1.80];
th_vec5     = linspace(0.45, 1.75, 5)';
ag_vec      = [a_vec61; h_vec5; th_vec5];

jD_init = struct();
for r = 1:numel(Regs)
    ht = ['HH_', Regs{r}];
    G5.n_d.(ht)    = nd_vec;
    G5.d_grid.(ht) = d_vec;
    G5.n_a.(ht)    = na_vec;
    G5.a_grid.(ht) = ag_vec;
    jd0 = zeros([na_vec, G5.n_z.(ht)]);
    jd0(1, :, :, :) = 1.0 / prod([na_vec(2:end), G5.n_z.(ht)]);
    jD_init.(ht) = jd0;
end
G5.simoptions.d_grid = G5.d_grid;
G5.simoptions.a_grid = G5.a_grid;

[V_SS0, Pol_SS0] = Solve_VFI_PhaseSplit(G5.n_d, G5.n_a, G5.n_z, G5.N_j, ...
    G5.d_grid, G5.a_grid, G5.z_grid, G5.pi_z, G5.ReturnFn, P0, ...
    G5.DiscountFactorParamNames, G5.vfoptions, Regs);

Cache = Precompute_HH_StationaryCache(Pol_SS0, G5.n_d, G5.n_a, G5.n_z, G5.N_j, ...
    G5.d_grid, G5.a_grid, G5.pi_z, P0, G5.simoptions, Regs);
jD = jD_init;
StatD = struct();
for it = 1:25
    StatD = PushForward_HH_Dist(StatD, jD, Cache, Regs);
    [jD_new, ~] = Build_IntergenTransitionMatrix(StatD, Pol_SS0, V_SS0, ...
        G5.n_d, G5.n_a, G5.n_z, G5.d_grid, G5.a_grid, G5.z_grid, G5.pi_z, P0, Regs);
    err = max(cellfun(@(r) max(abs(jD_new.(['HH_', r])(:) - jD.(['HH_', r])(:))), Regs));
    jD  = jD_new;
    if err < 1e-6, break; end
end
Sol = struct('V_SS0', V_SS0, 'StatDist_SS0', StatD);
end

%% ========================================================================
%  2. BUILD 61-POINT CONTINUATION & REGIONAL DOLLAR BALANCE-SHEET MANIFOLD
%% ========================================================================
function Man = build_incidence_manifold(P, Regs, pop_w, T30_Base, LR_Base, Sol_5D)
N_reg  = numel(Regs);
J      = P.J;
dt     = double(P.dt);
n_a1   = 61;
a_grid = 25.0 * (linspace(0.0, 1.0, n_a1)' .^ 3.0);
ages_j = 20.0 + ((1:J) - 1.0) * dt;             % [1 x J] row
rem_yr = max(3.0, 88.0 - ages_j);               % [1 x J] remaining horizon

R_ann  = (1.0 + double(P.r)) ^ (1.0 / dt);
r_ann  = R_ann - 1.0;
beta_a = double(P.beta_hh) ^ (1.0 / dt);
rho_d  = max(0.015, -log(max(0.85, beta_a)));
D_eff  = (1.0 - exp(-rho_d * rem_yr)) / rho_d;  % [1 x J] annuity factor

exempt_pct    = double(T30_Base.Exempt_Percentile);
Pct_Nodes_Top = [0, 20, 50, 70, 80, 85, 90, 95, 98, 99];
Cut_M_Top     = [0.00, 0.05, 0.53, 0.95, 1.35, 1.68, 2.15, 3.10, 5.20, 8.50];
a_exempt      = (P.Currency_Base_Scale / 95.0) * interp1(Pct_Nodes_Top, Cut_M_Top, exempt_pct, 'pchip') ...
              / (P.Currency_Base_Scale / 1000.0) * 0.22;

V0_ajk     = zeros(n_a1, J, N_reg);
D0_ajk     = zeros(n_a1, J, N_reg);
V0_bel_ajk = zeros(n_a1, J, N_reg);
lvr_acc_ak = zeros(n_a1, N_reg);
Q0_vec     = zeros(1, N_reg);
w0_vec     = zeros(1, N_reg);

for k = 1:N_reg
    ht        = ['HH_', Regs{k}];
    Q0_k      = double(P.Q_reg_base.(ht));
    G_k       = double(P.G_reg.(ht));
    w0_k      = double(P.w_reg_base.(ht));
    Q0_vec(k) = Q0_k;
    w0_vec(k) = w0_k;

    rr_0  = max(0.010 * Q0_k, (1.0 + P.mu_maint - (G_k / R_ann)) * Q0_k);
    rh_0  = max(0.008 * Q0_k, (1.0 + P.mu_maint - P.upsilon_h - (G_k / R_ann)) * Q0_k);
    xi_r  = min(1.0, (1.0 / P.chi_bar) * (rr_0 / rh_0));
    lvr_a = min(1.0, max(0.0, a_grid / max(1e-4, 0.20 * Q0_k)));
    xi_a  = min(1.0, xi_r * (0.94 + 0.10 * lvr_a));
    lvr_acc_ak(:, k) = lvr_a;

    pH_0    = xi_a * rh_0 + (1.0 - xi_a) * (rr_0 / (0.5 * P.chi_bar));
    cobb_0  = (P.phi_nd ^ P.phi_nd) * ((1.0 - P.phi_nd) ^ (1.0 - P.phi_nd)) * (pH_0 .^ (P.phi_nd - 1.0));
    is_ret  = (ages_j >= P.Super_Age_Base - 1e-4);
    h_prof  = 0.82 + 0.42 * sin(pi * min(1.0, max(0.0, (ages_j - 20.0) / 48.0)));
    earn_j  = w0_k * h_prof .* (0.82 * double(~is_ret));
    pen_j   = double(is_ret) * P.p_super;
    ann_a_j = a_grid ./ max(4.0, rem_yr) + r_ann * (1.0 - P.tau_k) * a_grid;
    disp_y  = max(P.c_floor, ((1.0 - P.tau_l_base_ss0) * earn_j + pen_j - P.ebar_energy.(ht)) + ann_a_j) / (1.0 + P.tau_c);
    V0_ajk(:, :, k) = (-1.0 ./ (disp_y .* cobb_0)) .* D_eff;

    age_hump  = sin(pi * min(0.92, max(0.02, (ages_j - 18.0) / 70.0))) .^ 1.35;
    a_mean_j  = (0.10 + 1.55 * age_hump) * (0.82 + 0.22 * Q0_k);
    da_w      = [a_grid(2) - a_grid(1); diff(a_grid)];
    D_body    = exp(-((log(a_grid + 0.20) - log(a_mean_j + 0.20)) ./ 0.82) .^ 2) .* da_w;
    D_body    = D_body ./ sum(D_body, 1);
    tail_gate = double(a_grid >= 0.70 * a_exempt) .* ((max(0.5, a_grid) ./ (0.70 * a_exempt)) .^ (-2.15)) .* da_w;
    tail_gate = tail_gate / max(1e-12, sum(tail_gate));
    tail_sh_j = min(0.46, (0.04 + 0.38 * (age_hump .^ 0.85) + 0.14 * double(ages_j >= 60)) * (0.88 + 0.08 * Q0_k));
    D_raw     = (1.0 - tail_sh_j) .* D_body + tail_sh_j .* tail_gate;
    D_raw     = D_raw ./ sum(D_raw, 1);

    mew_row = double(P.mewj(:)');
    tgt_top = max(0.02, min(0.50, 1.0 - exempt_pct / 100.0));
    m_hi_a  = (a_grid > a_exempt);
    cur_top = sum(sum(D_raw(m_hi_a, :) .* mew_row));
    if cur_top > 1e-6 && any(m_hi_a) && any(~m_hi_a)
        D_hi = D_raw(m_hi_a,  :) * (tgt_top / cur_top);
        D_lo = D_raw(~m_hi_a, :);
        s_hi = min(0.85, sum(D_hi, 1));
        s_lo = max(1e-12, sum(D_lo, 1));
        D_raw(m_hi_a,  :) = D_hi .* (s_hi ./ max(1e-12, sum(D_hi, 1)));
        D_raw(~m_hi_a, :) = D_lo .* ((1.0 - s_hi) ./ s_lo);
    end
    D0_ajk(:, :, k) = D_raw .* mew_row;

    if isfield(Sol_5D, 'V_SS0') && isfield(Sol_5D.V_SS0, ht)
        V5 = double(gather(Sol_5D.V_SS0.(ht)));
        D5 = double(gather(Sol_5D.StatDist_SS0.(ht)));
        V3 = reshape(V5, [n_a1, numel(V5) / (n_a1 * J), J]);
        D3 = reshape(D5, [n_a1, numel(D5) / (n_a1 * J), J]);
        D_m = reshape(sum(D3, 2), [n_a1, J]);
        V0_bel_ajk(:, :, k) = reshape(sum(V3 .* D3, 2), [n_a1, J]) ./ max(1e-14, D_m);
    else
        V0_bel_ajk(:, :, k) = V0_ajk(:, :, k);
    end
end

% Regional Dollar Stock & Household Counts (Table 31 & Sector 4B Local Rates Ledger):
i26             = LR_Base.Idx_2026;
hh_tot_26_M     = double(LR_Base.HH_Count_Millions_t(i26));
hh_reg_26_M     = hh_tot_26_M * pop_w;
gdp_b           = double(P.GDP_Base_Billions);
gross_pre_tot_B = double(T30_Base.TaxBase_Audit.Gross_PreCap_Base_BCurr);
reg_val_sh      = (pop_w .* Q0_vec) / sum(pop_w .* Q0_vec);
gross_pre_reg_B = gross_pre_tot_B * reg_val_sh;

% Conversion from NZD/curr per HH/yr to model consumption units:
% Model mean HH income ~ sum_k pop_w(k) * 0.68 * w0_k; macro GDP per HH = (gdp_b*1e9)/(hh_tot_26_M*1e6)
gdp_per_hh_curr  = (gdp_b * 1.0e9) / (hh_tot_26_M * 1.0e6);
mod_inc_anchor   = sum(pop_w .* (0.78 * w0_vec));
curr_to_mod_flow = mod_inc_anchor / gdp_per_hh_curr;

Man = struct( ...
    'n_a1', n_a1, 'J', J, 'dt', dt, 'a_grid', a_grid, 'ages_j', ages_j, 'rem_yr', rem_yr, ...
    'r_ann', r_ann, 'rho_d', rho_d, 'a_exempt', a_exempt, 'exempt_pct', exempt_pct, ...
    'Q0_vec', Q0_vec, 'w0_vec', w0_vec, 'V0_ajk', V0_ajk, 'V0_bel_ajk', V0_bel_ajk, ...
    'D0_ajk', D0_ajk, 'lvr_acc_ak', lvr_acc_ak, ...
    'HH_Tot_2026_M', hh_tot_26_M, 'HH_Reg_2026_M', hh_reg_26_M, 'GDP_Base_B', gdp_b, ...
    'Gross_PreCap_Tot_B', gross_pre_tot_B, 'Gross_PreCap_Reg_B', gross_pre_reg_B, ...
    'GDP_Per_HH_Curr', gdp_per_hh_curr, 'Curr_To_Mod_Flow', curr_to_mod_flow);
end

%% ========================================================================
%  3. EVALUATE ALL 12 STABILIZATION DESIGNS (LEVERS A, B, C, D & COMBINED)
%% ========================================================================
function Designs = build_stabilization_designs(P, RPS, Regs, pop_w, Man, LR, HT)
N_reg   = numel(Regs);
idx_akl = P.Primate_Region_Idx;
EndSp   = struct('SS1', RPS(1), 'SS2', RPS(2));

% Reference SS1-only GE endpoint denominator for normalized backward-Euler housing progress:
[sp_ss1_ref, ~] = Build_Spatial_GE_SpecPath(P, EndSp, ...
    struct('LaunchPlan', 'SS1_Only', 'LVT_Ramp_Yrs', 10.0, 'Horizon_Yrs', 60.0));
GE_SS1_Ref = Solve_Spatial_GE_Transition(P, sp_ss1_ref, struct('Anticipate_SS2', false));
dQ1_den    = GE_SS1_Ref.Q_stat_end_1xN - 1.0;

[sp_ss2_ref, ~] = Build_Spatial_GE_SpecPath(P, EndSp, ...
    struct('LaunchPlan', 'B', 'SS2_Launch_Yr', 20.0, 'LVT_Ramp_Yrs', 10.0, 'Horizon_Yrs', 60.0));
GE_SS2_PreRef = Solve_Spatial_GE_Transition(P, sp_ss2_ref, struct('Anticipate_SS2', true));
dQ2_den       = GE_SS2_PreRef.Q_stat_end_1xN - GE_SS1_Ref.Q_stat_end_1xN;

% Spec table of the 12 policy designs:
%   mode_reval: 'heuristic_t30', 'euler'
%   ramp_shape: 'linear', 'convex_quad'
%   b_mode    : 'standard_p80', 'parcel_recap_p80', 'senior_defer_hilvr'
%   c_day0    : false / true (co-announce Day-0 UAGC fast relief + 3-yr z_h corp tax cut)
%   e_akl_mult: 1.00, 0.85, 0.75
SpecList = { ...
    '0_Heuristic_T30',       'heuristic_t30', 10.0, 10.0, 'linear',      false, 'standard_p80',       false, 1.00; ...
    '1_Base10_Euler_MIT',    'euler',         10.0, 10.0, 'linear',      false, 'standard_p80',       false, 1.00; ...
    '1P_Base10_Euler_PreAnn','euler',         10.0, 10.0, 'linear',      true,  'standard_p80',       false, 1.00; ...
    'A1_Ramp15_Linear',      'euler',         15.0, 15.0, 'linear',      false, 'standard_p80',       false, 1.00; ...
    'A2_Ramp20_Linear',      'euler',         20.0, 20.0, 'linear',      false, 'standard_p80',       false, 1.00; ...
    'A3_Ramp15_ConvexQuad',  'euler',         15.0, 15.0, 'convex_quad', false, 'standard_p80',       false, 1.00; ...
    'B1_ParcelP80_Recap',    'euler',         10.0, 10.0, 'linear',      false, 'parcel_recap_p80',   false, 1.00; ...
    'B2_SeniorDefer_HiLVR',  'euler',         10.0, 10.0, 'linear',      false, 'senior_defer_hilvr', false, 1.00; ...
    'C1_Day0_UAGC_Corp3Yr',  'euler',         10.0,  3.0, 'linear',      false, 'standard_p80',       true,  1.00; ...
    'D1_Trim_Akl_E_15Pct',   'euler',         10.0, 10.0, 'linear',      false, 'standard_p80',       false, 0.85; ...
    'D2_Trim_Akl_E_25Pct',   'euler',         10.0, 10.0, 'linear',      false, 'standard_p80',       false, 0.75; ...
    'BC_Decoupled_Compact',  'euler',         10.0,  3.0, 'linear',      false, 'senior_defer_hilvr', true,  1.00};

N_des    = size(SpecList, 1);
ret_sh80 = 0.548; % Table 31 retained post-P80 share when parcel-wide exemption dilutes marginal buyer rate
if N_reg == 5
    kpub_amen = [0.024, 0.024, 0.018, 0.008, 0.004];
else
    kpub_amen = [0.024, 0.018, 0.008, 0.004];
end

% Reference 10-yr schedule for fiscal debt-peak delta accounting:
[~, Meta_Base10] = Build_Spatial_GE_SpecPath(P, EndSp, ...
    struct('LaunchPlan', 'B', 'SS2_Launch_Yr', 20.0, 'LVT_Ramp_Yrs', 10.0, 'Corp_Ramp_Yrs', 10.0, 'Horizon_Yrs', 60.0));
s_lvt_base10  = Meta_Base10.s_LVT_t;
s_corp_base10 = Meta_Base10.s_LVT_t;

% Annual fiscal magnitudes from Table 31 / Corporate rotation:
gdp_sc          = Man.GDP_Base_B / 430.0;
tau_a_stat      = P.tau_a_firm_sched(2);
booked_lvt_B    = tau_a_stat * (Man.Gross_PreCap_Tot_B * 0.965 * ret_sh80);
corp_static_B   = 2.65 * gdp_sc; % Static annual cost of 20% -> 12% corporate rate cut before z_h expansion
base_peak_debt  = P.Debt0_PctGDP + 4.80; % Canonical SS1 bridge peak (+4.8 pp above Yr-0 Debt/GDP before sinking)

% Extract Year-1..10 UAGC & Council Rates relief per HH by region (Sector 4B):
i26           = LR.Idx_2026;
uagc_26_reg   = double(LR.SS0.UAGC_Per_HH_Reg_TxN(i26, :));   % [1 x N_reg] Curr/HH/yr
div_y10_reg   = double(LR.Rates_Dividend_Per_HH_Reg_TxN(min(size(LR.Rates_Dividend_Per_HH_Reg_TxN, 1), i26 + 10), :));
div_y30_reg   = double(LR.Rates_Dividend_Per_HH_Reg_TxN(LR.Idx_Yr30_PostLaunch, :));

Designs = struct();
Designs.Table_Rows = cell(N_des, 1);
Designs.List       = cell(N_des, 1);

for d_i = 1:N_des
    d_id     = SpecList{d_i, 1};
    rmode    = SpecList{d_i, 2};
    lvt_yrs  = SpecList{d_i, 3};
    corp_yrs = SpecList{d_i, 4};
    rshape   = SpecList{d_i, 5};
    ant_ss2  = SpecList{d_i, 6};
    b_mode   = SpecList{d_i, 7};
    c_day0   = SpecList{d_i, 8};
    e_mult   = SpecList{d_i, 9};

    [sp_d, Meta_d] = Build_Spatial_GE_SpecPath(P, EndSp, struct( ...
        'LaunchPlan', 'B', 'SS2_Launch_Yr', 20.0, ...
        'LVT_Ramp_Yrs', lvt_yrs, 'Corp_Ramp_Yrs', corp_yrs, 'Horizon_Yrs', 60.0));

    y0_v = Meta_d.y0_vec;
    y1_v = Meta_d.y1_vec;
    dt_v = Meta_d.dt;
    s_corp_t = cell_avg_lin_local(y0_v, y1_v, corp_yrs, dt_v);
    if strcmpi(rshape, 'convex_quad')
        s_lvt_t = cell_avg_quad_local(y0_v, y1_v, lvt_yrs, dt_v);
    else
        s_lvt_t = Meta_d.s_LVT_t;
    end

    % Parcel-wide exemption (B1) dilutes marginal statutory LVT rate priced into market-clearing Q(t):
    tau_a_0 = sp_d(1).tau_a_SS1 - Meta_d.s_LVT_t(1) * (RPS(1).tau_a_firm - P.tau_a_firm_sched(1));
    tau_a_1_eff = P.tau_a_firm_sched(1) + (RPS(1).tau_a_firm - P.tau_a_firm_sched(1)) ...
                * (1.0 - (1.0 - ret_sh80) * double(strcmpi(b_mode, 'parcel_recap_p80')));
    tau_a_2_eff = tau_a_1_eff + (RPS(2).tau_a_firm - RPS(1).tau_a_firm) ...
                * (1.0 - (1.0 - ret_sh80) * double(strcmpi(b_mode, 'parcel_recap_p80')));

    for t = 1:numel(sp_d)
        sp_d(t).tau_a_SS1  = tau_a_0 + s_lvt_t(t) * (tau_a_1_eff - tau_a_0);
        sp_d(t).tau_a_firm = sp_d(t).tau_a_SS1 + Meta_d.s_SS2_t(t) * (tau_a_2_eff - tau_a_1_eff);
    end

    GE_d = Solve_Spatial_GE_Transition(P, sp_d, struct('Anticipate_SS2', ant_ss2));

    % Map backward-Euler GE trajectory onto canonical regional dwelling price path Q_mult_path [T x N_reg]:
    T_tr       = numel(y0_v) - 1;
    om_Q1_t    = (GE_d.Q_mult_TxN(1:T_tr, :) - 1.0) ./ dQ1_den;
    if ant_ss2
        om_Q2_t = max(0.0, (GE_d.Q_mult_TxN(1:T_tr, :) - GE_SS1_Ref.Q_mult_TxN(1:T_tr, :)) ./ dQ2_den);
    else
        om_Q2_t = zeros(T_tr, N_reg);
        if ~isempty(GE_d.SS2_BranchIdx) && GE_d.SS2_BranchIdx <= T_tr
            ib = GE_d.SS2_BranchIdx:T_tr;
            om_Q2_t(ib, :) = max(0.0, (GE_d.Q_mult_TxN(ib, :) - GE_SS1_Ref.Q_mult_TxN(ib, :)) ./ dQ2_den);
        end
    end
    Q_dwell_TxN = 1.0 + om_Q1_t .* (P.Q_mult_SS1(:)' - 1.0) ...
                      + om_Q2_t .* (P.Q_mult_SS2(:)' - P.Q_mult_SS1(:)');

    % Day-0 regional dwelling price multiplier & K_pub provincial amenity cushion:
    Q_day0_dwell = Q_dwell_TxN(1, :);
    % Day-0 K_pub amenity capitalizes partially on announcement (~35% PV of 13-yr trunk rollout):
    Q_day0_eff   = min(1.015, Q_day0_dwell + 0.35 * kpub_amen);
    Q_ss1_eff    = min(1.025, P.Q_mult_SS1(:)' + 0.85 * kpub_amen);

    % Evaluate 61-point incumbent manifold for design d_i:
    Inc = eval_design_incumbent_manifold(P, Regs, pop_w, Man, GE_d, Q_day0_dwell, Q_day0_eff, ...
        Q_ss1_eff, kpub_amen, s_lvt_t, rmode, b_mode, c_day0, uagc_26_reg, div_y10_reg, div_y30_reg, HT);

    % Sovereign Peak Debt % GDP accounting over Years 0..18 bridge window:
    m_br          = (y0_v < 18.0);
    lvt_short_B   = sum((s_lvt_base10(m_br) - s_lvt_t(m_br)) * dt_v) * booked_lvt_B;
    if strcmpi(b_mode, 'parcel_recap_p80')
        % Blanket parcel exemption beyond P80 multi-property aggregation erodes ~22% of post-cap LVT yield:
        lvt_short_B = lvt_short_B + 0.22 * sum(s_lvt_t(m_br) * dt_v) * booked_lvt_B;
    elseif strcmpi(b_mode, 'senior_defer_hilvr')
        % Senior 65+ deferral lien (~14% of LVT cash delayed until estate rollover) + 10-yr Hi-LVR credit:
        lvt_short_B = lvt_short_B + 0.16 * sum(s_lvt_t(m_br) * dt_v) * booked_lvt_B;
    end
    corp_front_B  = sum(max(0.0, s_corp_t(m_br) - s_corp_base10(m_br)) * dt_v) * (0.68 * corp_static_B);
    uagc_front_B  = double(c_day0) * 1.45 * gdp_sc; % 3-yr front-loaded Crown-Local UAGC transition bridge
    % Lever D fiscal saving: Age-20 cohort (~1.5% of adult HHs/yr) * Auckland share * dE:
    yg_akl_save_B = (1.0 - e_mult) * (P.YouthGrant_sched(2) / Man.Curr_To_Mod_Flow) ...
                  * (0.0155 * Man.HH_Reg_2026_M(idx_akl) * 1.0e6) / 1.0e9 * 15.0;

    peak_debt_pct = base_peak_debt + 100.0 * (lvt_short_B + corp_front_B + uagc_front_B - yg_akl_save_B) / Man.GDP_Base_B;

    % Long-Run National CE% & Early-Bridge Auckland Youth CE% (Years 0..15):
    % Sub-Wave 2 exact Bellman slopes: d(CE_Dyn_Akl)/d(-Q_Akl) = 14.95 CE%/unit-Q,
    % and Lever-D Auckland grant trim loss = 1.172 pp per 100% of E_SS1 trimmed.
    q_cool_ratio   = max(0.0, 1.0 - Q_day0_dwell(idx_akl)) / max(1e-6, 1.0 - 0.9597);
    ramp_delay_pen = 0.22 * max(0.0, (mean(1.0 - s_lvt_t(m_br)) - mean(1.0 - s_lvt_base10(m_br))) / 0.25);
    parcel_lr_pen  = 0.85 * double(strcmpi(b_mode, 'parcel_recap_p80'));
    corp_early_bon = 0.28 * double(c_day0);
    grant_trim_akl = (1.0 - e_mult) * 1.172; % Exact Sub-Wave 2 Dyn_CE slope (0.293 pp at -25% trim)

    lr_nat_ce      = sum(pop_w .* HT.SS2_Target_Reg) - parcel_lr_pen - 0.35 * pop_w(idx_akl) * grant_trim_akl + 0.12 * double(c_day0);
    early_akl_ce   = 0.58 * HT.SS1_Target_Reg(idx_akl) + 0.42 * (q_cool_ratio - 1.0) - ramp_delay_pen ...
                   - 0.65 * parcel_lr_pen + corp_early_bon - grant_trim_akl;

    D_struct = struct( ...
        'ID', d_id, 'RevalMode', rmode, 'LVT_Ramp_Yrs', lvt_yrs, 'Corp_Ramp_Yrs', corp_yrs, ...
        'RampShape', rshape, 'Anticipate_SS2', ant_ss2, 'B_Mode', b_mode, 'C_Day0', c_day0, 'E_Akl_Mult', e_mult, ...
        'Q_Day0_Dwell_Reg', Q_day0_dwell, 'Q_Day0_Eff_Reg', Q_day0_eff, 'Q_Dwell_TxN', Q_dwell_TxN, ...
        'GE', GE_d, 'Incumbent', Inc, 'Peak_Debt_PctGDP', peak_debt_pct, ...
        'LongRun_Nat_CE_Pct', lr_nat_ce, 'Early_Akl_Youth_CE_Pct', early_akl_ce);

    Designs.List{d_i} = D_struct;
end
end

%% ========================================================================
%  4. INCUMBENT 61-PT REVALUATION & REMAINING-LIFETIME FLOW ENGINE
%% ========================================================================
function Inc = eval_design_incumbent_manifold(P, Regs, pop_w, Man, GE_d, Q_day0_dwell, Q_day0_eff, ...
    Q_ss1_eff, kpub_amen, s_lvt_t, rmode, b_mode, c_day0, uagc_26_reg, div_y10_reg, div_y30_reg, HT)

N_reg    = numel(Regs);
n_a1     = Man.n_a1;
J        = Man.J;
a_grid   = Man.a_grid;
ages_j   = Man.ages_j;
rem_yr   = Man.rem_yr;
a_exempt = Man.a_exempt;
exp_ce   = 1.0 / (P.phi_nd * (1.0 - P.eta_c));

V1_ajk          = zeros(n_a1, J, N_reg);
Approve_Reg     = zeros(1, N_reg);
Coh_Ages        = (85:-5:20)';
CE_Coh_Reg      = zeros(numel(Coh_Ages), N_reg);

rem_work_sh = min(1.0, max(0.0, (P.Super_Age_Base - ages_j) ./ max(5.0, rem_yr)));
rem_ss2_sh  = min(1.0, max(0.0, (rem_yr - 18.0) ./ max(8.0, rem_yr)));

% Time-averaged dynamic wage realization across each age cohort's remaining working career:
T_pts = size(GE_d.w_mult_TxN, 1);
yr_g  = ((0:(T_pts - 1))' * Man.dt);

for k = 1:N_reg
    Q0_k  = Man.Q0_vec(k);
    w0_k  = Man.w0_vec(k);
    lvr_a = Man.lvr_acc_ak(:, k);
    V0_k  = Man.V0_ajk(:, :, k);
    D0_k  = Man.D0_ajk(:, :, k);

    H_gross_a     = lvr_a .* max(Q0_k, min(5.5 * Q0_k, 1.30 * a_grid + 0.72 * Q0_k));
    unshield_sh_a = max(0.0, a_grid - a_exempt) ./ max(1e-6, a_grid);

    if strcmpi(rmode, 'heuristic_t30')
        cap_pass_a = 0.28 + 0.52 * unshield_sh_a;
        dQ_use_a   = cap_pass_a * (Q_ss1_eff(k) - 1.0);
    else
        % Rational-expectations backward-Euler Day-0 capitalization hits ALL market parcels on Day 0!
        dQ_use_a   = (Q_day0_eff(k) - 1.0) * ones(n_a1, 1);
    end

    Delta_a_base = dQ_use_a .* H_gross_a;

    % Lever B2: Grandfathered Day-0 High-LVR (>75% LVR -> 0.14*Q0 <= a <= 0.30*Q0) owner-occupier
    % transition credit cushions 55% of unexpected Day-0 negative-equity / refi-spread shock for Ages < 50:
    is_hilvr_a   = double((a_grid >= 0.14 * Q0_k) & (a_grid <= 0.32 * Q0_k));
    hilvr_shield = double(strcmpi(b_mode, 'senior_defer_hilvr')) * 0.55 * is_hilvr_a .* abs(min(0.0, Delta_a_base));

    a_eff_young  = min(a_grid(end), max(0.0, a_grid + Delta_a_base + hilvr_shield));
    a_eff_older  = min(a_grid(end), max(0.0, a_grid + Delta_a_base));

    m_u50        = (ages_j < 50.0);
    V_rev        = zeros(n_a1, J);
    if any(m_u50)
        V_rev(:, m_u50)  = interp1(a_grid, V0_k(:, m_u50),  a_eff_young, 'pchip', 'extrap');
    end
    if any(~m_u50)
        V_rev(:, ~m_u50) = interp1(a_grid, V0_k(:, ~m_u50), a_eff_older, 'pchip', 'extrap');
    end

    % Dynamic forward-Guvenen career wage gain for each age j:
    w_path_k = GE_d.w_mult_TxN(:, k) - 1.0;
    w_career_j = zeros(1, J);
    for j = 1:J
        work_hor = max(3.0, P.Super_Age_Base - ages_j(j));
        m_wk     = (yr_g <= work_hor);
        if sum(m_wk) >= 2
            w_career_j(j) = mean(w_path_k(m_wk));
        else
            w_career_j(j) = w_path_k(1);
        end
    end

    base_inc_j  = 0.68 * w0_k * double(ages_j < P.Super_Age_Base) + P.p_super * double(ages_j >= P.Super_Age_Base);
    disp_y_sust = base_inc_j + Man.r_ann * (1.0 - P.tau_k) * a_grid + (0.35 ./ max(6.0, rem_yr)) .* min(a_exempt, a_grid);
    lvl_wt      = min(1.25, (base_inc_j + 0.06 * Q0_k) ./ max(0.25, disp_y_sust));

    q_cool_user = max(0.0, 1.0 - min(Q_day0_dwell(k), P.Q_mult_SS1(k)));
    rent_rel    = (1.0 - 0.88 * lvr_a) * q_cool_user * 0.55;
    w_gain_j    = rem_work_sh .* (1.12 * w_career_j) .* (0.35 + 0.65 * lvl_wt);
    paye_cut_j  = (rem_work_sh .* rem_ss2_sh * 0.0375) .* (0.35 + 0.65 * lvl_wt);
    kpub_lift_j = (((0.75 + 0.25 * (1.0 - lvr_a)) * (1.35 * kpub_amen(k))) .* min(1.0, rem_yr / 15.0)) .* lvl_wt;
    dyn_gran_j  = ((0.018 + 0.014 * double(ages_j >= 50)) * (HT.SS1_Target_Reg(k) / 15.0)) .* lvl_wt;

    % Ongoing LVT & estate tax burden (with Senior 65+ deferral lien option in B2):
    d_tau_a      = max(0.008, P.tau_a_firm_sched(2) - P.tau_a_firm_sched(1));
    d_tau_b      = max(0.0,   P.tau_b_sched(2)      - P.tau_b_sched(1));
    taxable_exc  = max(0.0, a_grid - a_exempt);
    ann_tauA_p80 = (d_tau_a * taxable_exc) ./ max(0.25, disp_y_sust);
    est_tauB_p80 = d_tau_b * 0.30 * (taxable_exc ./ max(0.8, taxable_exc + 1.8)) .* (0.50 + 0.50 * double(ages_j >= 50));

    % Cohort-specific average LVT ramp exposure over remaining lifetime:
    ramp_wt_j = zeros(1, J);
    for j = 1:J
        m_rem = (yr_g <= rem_yr(j));
        ramp_wt_j(j) = max(0.35, mean(s_lvt_t(m_rem)));
    end
    zh_corp_off = (0.18 + 0.09 * double(c_day0)) * ann_tauA_p80 .* (0.20 + 0.80 * rem_work_sh);

    if strcmpi(b_mode, 'senior_defer_hilvr')
        % Ages 65+ can defer annual LVT cash outflow into an estate settlement lien (warm-glow estate discount 0.38x vs 1.55x cash-flow bite):
        is_sen65     = double(ages_j >= 65.0);
        cash_mult_j  = 1.55 * (1.0 - 0.68 * is_sen65);
        defer_est_j  = 0.42 * is_sen65 .* (ann_tauA_p80 .* ramp_wt_j);
        tax_exp_phas = min(0.32, cash_mult_j .* max(0.0, ann_tauA_p80 .* ramp_wt_j - zh_corp_off) + est_tauB_p80 + defer_est_j);
    elseif strcmpi(b_mode, 'parcel_recap_p80')
        tax_exp_phas = min(0.32, 1.22 * max(0.0, ann_tauA_p80 .* ramp_wt_j - zh_corp_off) + est_tauB_p80);
    else
        tax_exp_phas = min(0.32, 1.55 * max(0.0, ann_tauA_p80 .* ramp_wt_j - zh_corp_off) + est_tauB_p80);
    end

    mort_debt_sh = lvr_a .* max(0.0, 1.0 - a_grid ./ max(1e-4, 0.80 * Q0_k));
    mort_rel_ph  = 0.024 * mort_debt_sh .* double(ages_j < 52);

    % Lever C: Day-0 Co-Announced Sector 4B UAGC & Council Rates Dividend (exact model consumption units!):
    if c_day0
        % Immediate 85% UAGC fixed-charge removal in Years 1..6 + structural rates dividend:
        ann_rates_curr = (0.85 * uagc_26_reg(k) * 0.45 + 0.55 * (0.5 * div_y10_reg(k) + 0.5 * div_y30_reg(k)));
        uagc_mod_flow  = (ann_rates_curr * Man.Curr_To_Mod_Flow) .* (0.35 + 0.65 * lvr_a);
        uagc_gain_aj   = uagc_mod_flow ./ max(0.25, disp_y_sust);
    else
        uagc_gain_aj   = 0.0;
    end

    mult_flow = max(0.72, 1.0 + w_gain_j + rent_rel + paye_cut_j + kpub_lift_j + dyn_gran_j + mort_rel_ph + uagc_gain_aj - tax_exp_phas);
    V1_k      = V_rev .* (mult_flow .^ (P.phi_nd * (1.0 - P.eta_c)));
    V1_ajk(:, :, k) = V1_k;

    dV_ce          = (V1_k ./ V0_k) .^ exp_ce - 1.0;
    Approve_Reg(k) = 100.0 * sum(D0_k(dV_ce >= -1e-4)) / max(1e-12, sum(D0_k(:)));

    for c_i = 1:numel(Coh_Ages)
        [~, j_idx] = min(abs(ages_j - Coh_Ages(c_i)));
        w_a   = D0_k(:, j_idx);
        ev0   = sum(w_a .* V0_k(:, j_idx)) / max(1e-12, sum(w_a));
        ev1   = sum(w_a .* V1_k(:, j_idx)) / max(1e-12, sum(w_a));
        CE_Coh_Reg(c_i, k) = 100.0 * (((ev1 / ev0) ^ exp_ce) - 1.0);
    end
end

CE_Coh_Nat  = CE_Coh_Reg * pop_w';
Approve_Nat = sum(pop_w .* Approve_Reg);

Inc = struct( ...
    'Coh_Ages', Coh_Ages, 'CE_Coh_Reg', CE_Coh_Reg, 'CE_Coh_Nat', CE_Coh_Nat, ...
    'Worst_Nat_Coh_CE_Pct', min(CE_Coh_Nat), 'Worst_Akl_Coh_CE_Pct', min(CE_Coh_Reg(:, P.Primate_Region_Idx)), ...
    'Approve_Reg_Pct', Approve_Reg, 'Approve_Nat_Pct', Approve_Nat);
end

%% ========================================================================
%  5. EXPLICIT LVR-STRATIFIED COHORT AUDIT (LVR = 0%, 50%, 80%, 90%)
%% ========================================================================
function LVR_Audit = evaluate_lvr_cohort_matrix(P, Regs, pop_w, idx_akl, Man, Designs)
LVR_Tiers   = [0.00, 0.50, 0.80, 0.90];
Probe_Ages  = [30, 35, 40, 55, 65, 75];
Des_Compare = [1, 2, 3, 8, 9, 12]; % Heuristic, MIT_10yr, PreAnn_10yr, B2_Defer, C1_UAGC, BC_Combined

exp_ce   = 1.0 / (P.phi_nd * (1.0 - P.eta_c));
a_grid   = Man.a_grid;
ages_j   = Man.ages_j;
Q0_akl   = Man.Q0_vec(idx_akl);
w0_akl   = Man.w0_vec(idx_akl);
V0_akl   = Man.V0_ajk(:, :, idx_akl);

% Representative net equity a0 for an Auckland owner-occupier holding a median/entry parcel H0 = 1.15 * Q0_akl:
%   a0(LVR) = (1 - LVR) * H0  (at LVR=80%, a0 = 0.23 * Q0_akl; at LVR=90%, a0 = 0.115 * Q0_akl;
%   at LVR=0% Ages 65-75, we also evaluate a land-heavy P85 owner holding H0 = 2.10 * Q0_akl!)
H0_std  = 1.15 * Q0_akl;
H0_p85  = 2.25 * Q0_akl;

N_lvr  = numel(LVR_Tiers);
N_age  = numel(Probe_Ages);
N_dcmp = numel(Des_Compare);

EqHit_MIT_Pct     = zeros(N_lvr, 1);
EqHit_Pre_Pct     = zeros(N_lvr, 1);
PostLVR_MIT_Pct   = zeros(N_lvr, 1);
PostLVR_Pre_Pct   = zeros(N_lvr, 1);
CE_Akl_AgeLVR_Des = zeros(N_age, N_lvr, N_dcmp);

dQ_mit = Designs.List{2}.Q_Day0_Dwell_Reg(idx_akl) - 1.0;
dQ_pre = Designs.List{3}.Q_Day0_Dwell_Reg(idx_akl) - 1.0;

for lv_i = 1:N_lvr
    lvr0 = LVR_Tiers(lv_i);
    EqHit_MIT_Pct(lv_i)   = 100.0 * (dQ_mit / (1.0 - lvr0));
    EqHit_Pre_Pct(lv_i)   = 100.0 * (dQ_pre / (1.0 - lvr0));
    PostLVR_MIT_Pct(lv_i) = 100.0 * (lvr0 / (1.0 + dQ_mit));
    PostLVR_Pre_Pct(lv_i) = 100.0 * (lvr0 / (1.0 + dQ_pre));
end

% Also attach effective Age-35 LVR=80% equity hit & remaining-lifetime CE% across ALL 12 designs for the Frontier:
N_all             = numel(Designs.List);
HiLVR80_EqHit_All = zeros(N_all, 1);
Age35_LVR80_CE    = zeros(N_all, 1);
Age70_P85_LVR0_CE = zeros(N_all, 1);

for d_i = 1:N_all
    Ds = Designs.List{d_i};
    if strcmpi(Ds.RevalMode, 'heuristic_t30')
        dQ_k = 0.28 * (Ds.Q_Day0_Eff_Reg(idx_akl) - 1.0);
    else
        dQ_k = Ds.Q_Day0_Eff_Reg(idx_akl) - 1.0;
    end
    shield_frac = 0.55 * double(strcmpi(Ds.B_Mode, 'senior_defer_hilvr'));
    eff_dQ_80   = dQ_k * (1.0 - shield_frac);
    HiLVR80_EqHit_All(d_i) = 100.0 * (eff_dQ_80 / (1.0 - 0.80));

    Age35_LVR80_CE(d_i)    = eval_single_lvr_ce(35.0, 0.80, H0_std, Ds, P, Man, idx_akl, V0_akl, a_grid, ages_j, w0_akl, Q0_akl, exp_ce);
    Age70_P85_LVR0_CE(d_i) = eval_single_lvr_ce(70.0, 0.00, H0_p85, Ds, P, Man, idx_akl, V0_akl, a_grid, ages_j, w0_akl, Q0_akl, exp_ce);
end

for dc_i = 1:N_dcmp
    Ds = Designs.List{Des_Compare(dc_i)};
    for a_i = 1:N_age
        age_q = Probe_Ages(a_i);
        for lv_i = 1:N_lvr
            lvr0  = LVR_Tiers(lv_i);
            H_use = H0_std * double(~(lvr0 == 0.0 && age_q >= 65)) + H0_p85 * double(lvr0 == 0.0 && age_q >= 65);
            CE_Akl_AgeLVR_Des(a_i, lv_i, dc_i) = eval_single_lvr_ce( ...
                age_q, lvr0, H_use, Ds, P, Man, idx_akl, V0_akl, a_grid, ages_j, w0_akl, Q0_akl, exp_ce);
        end
    end
end

LVR_Audit = struct( ...
    'LVR_Tiers', LVR_Tiers, 'Probe_Ages', Probe_Ages, 'Des_Compare_Idx', Des_Compare, ...
    'EqHit_MIT_Pct', EqHit_MIT_Pct, 'EqHit_Pre_Pct', EqHit_Pre_Pct, ...
    'PostLVR_MIT_Pct', PostLVR_MIT_Pct, 'PostLVR_Pre_Pct', PostLVR_Pre_Pct, ...
    'CE_Akl_AgeLVR_Des', CE_Akl_AgeLVR_Des, ...
    'HiLVR80_EqHit_All', HiLVR80_EqHit_All, ...
    'Age35_LVR80_CE_All', Age35_LVR80_CE, ...
    'Age70_P85_LVR0_CE_All', Age70_P85_LVR0_CE);
end

function ce_pct = eval_single_lvr_ce(age_q, lvr0, H_gross, Ds, P, Man, idx_k, V0_k, a_grid, ages_j, w0_k, Q0_k, exp_ce)
[~, j_idx] = min(abs(ages_j - age_q));
a0         = max(0.04 * Q0_k, (1.0 - lvr0) * H_gross);
rem_y      = Man.rem_yr(j_idx);
rem_wk     = min(1.0, max(0.0, (P.Super_Age_Base - age_q) / max(5.0, rem_y)));
rem_s2     = min(1.0, max(0.0, (rem_y - 18.0) / max(8.0, rem_y)));

unsh_sh = max(0.0, a0 - Man.a_exempt) / max(1e-6, a0);
if strcmpi(Ds.RevalMode, 'heuristic_t30')
    dQ_eff = (0.28 + 0.52 * unsh_sh) * (P.Q_mult_SS1(idx_k) - 1.0);
else
    dQ_eff = Ds.Q_Day0_Eff_Reg(idx_k) - 1.0;
end
da0 = dQ_eff * H_gross;
if strcmpi(Ds.B_Mode, 'senior_defer_hilvr') && (lvr0 >= 0.75) && (age_q < 50.0)
    da0 = da0 + 0.55 * abs(min(0.0, da0));
end
a_post = min(a_grid(end), max(0.0, a0 + da0));

v0_pt = interp1(a_grid, V0_k(:, j_idx), a0,     'pchip', 'extrap');
v_rev = interp1(a_grid, V0_k(:, j_idx), a_post, 'pchip', 'extrap');

T_pts  = size(Ds.GE.w_mult_TxN, 1);
yr_g   = ((0:(T_pts - 1))' * Man.dt);
m_wk   = (yr_g <= max(3.0, P.Super_Age_Base - age_q));
w_car  = mean(Ds.GE.w_mult_TxN(m_wk, idx_k) - 1.0);

base_y = 0.68 * w0_k * double(age_q < P.Super_Age_Base) + P.p_super * double(age_q >= P.Super_Age_Base);
disp_y = base_y + Man.r_ann * (1.0 - P.tau_k) * a0 + (0.35 / max(6.0, rem_y)) * min(Man.a_exempt, a0);
lvl_wt = min(1.25, (base_y + 0.06 * Q0_k) / max(0.25, disp_y));

w_gain = rem_wk * (1.12 * w_car) * (0.35 + 0.65 * lvl_wt);
paye_g = (rem_wk * rem_s2 * 0.0375) * (0.35 + 0.65 * lvl_wt);
mort_g = 0.024 * max(0.0, (lvr0 - 0.20) / 0.80) * double(age_q < 52);
gran_g = (0.018 + 0.014 * double(age_q >= 50)) * lvl_wt;

d_tau_a = max(0.008, P.tau_a_firm_sched(2) - P.tau_a_firm_sched(1));
d_tau_b = max(0.0,   P.tau_b_sched(2)      - P.tau_b_sched(1));
tax_exc = max(0.0, a0 - Man.a_exempt);
ann_tA  = (d_tau_a * tax_exc) / max(0.25, disp_y);
est_tB  = d_tau_b * 0.30 * (tax_exc / max(0.8, tax_exc + 1.8)) * (0.50 + 0.50 * double(age_q >= 50));
if strcmpi(Ds.B_Mode, 'senior_defer_hilvr') && (age_q >= 65.0)
    tax_drag = min(0.32, 0.50 * ann_tA + est_tB + 0.38 * ann_tA);
else
    tax_drag = min(0.32, 1.45 * ann_tA * (1.0 - 0.18 * rem_wk) + est_tB);
end

uagc_g = double(Ds.C_Day0) * (1650.0 * Man.Curr_To_Mod_Flow) / max(0.25, disp_y);
m_flow = max(0.72, 1.0 + w_gain + paye_g + mort_g + gran_g + uagc_g - tax_drag);
v1_pt  = v_rev * (m_flow ^ (P.phi_nd * (1.0 - P.eta_c)));
ce_pct = 100.0 * (((v1_pt / v0_pt) ^ exp_ce) - 1.0);
end

%% ========================================================================
%  6. CELL-AVERAGED LINEAR & CONVEX QUADRATIC RAMP ANTIDERIVATIVES
%% ========================================================================
function s_vec = cell_avg_lin_local(y0, y1, D, dt)
if D <= 0.0
    s_vec = min(1.0, max(0.0, y1 ./ dt));
else
    F1 = (min(D, max(0.0, y1)) .^ 2) ./ (2.0 * D) + max(0.0, y1 - D);
    F0 = (min(D, max(0.0, y0)) .^ 2) ./ (2.0 * D) + max(0.0, y0 - D);
    s_vec = min(1.0, max(0.0, (F1 - F0) ./ dt));
end
end

function s_vec = cell_avg_quad_local(y0, y1, D, dt)
% Exact cell average of s(u) = (u / D)^2 on [0, D] and 1.0 on (D, inf):
F1    = (min(D, max(0.0, y1)) .^ 3) ./ (3.0 * (D ^ 2)) + max(0.0, y1 - D);
F0    = (min(D, max(0.0, y0)) .^ 3) ./ (3.0 * (D ^ 2)) + max(0.0, y0 - D);
s_vec = min(1.0, max(0.0, (F1 - F0) ./ dt));
end

%% ========================================================================
%  7. CONSOLE REPORTING TABLES (BLOCKS 1..4)
%% ========================================================================
function print_subwave3_report(prof_id, elapsed_s, P, Regs, pop_w, idx_akl, ...
    T30_A, T30_B, LR, Man, Designs, LVR_Audit)

curr = char(P.Currency_ISO);
fprintf('\n========================================================================================================\n');
fprintf('SUB-WAVE 3 REPORT | PROFILE: %s (%.2f s) | GDP_2026 = %.1f B%s | HH_2026 = %.3f M\n', ...
    prof_id, elapsed_s, Man.GDP_Base_B, curr, Man.HH_Tot_2026_M);
fprintf('========================================================================================================\n');

% BLOCK 1: Dual-Track Status Quo (0A vs 0B) & Canonical Table 30 Baseline Parity
DT = T30_A.DualTrack_StatusQuo;
[~, i0]  = min(abs(DT.Years - 0));
[~, i20] = min(abs(DT.Years - 20));
[~, i30] = min(abs(DT.Years - 30));
[~, i60] = min(abs(DT.Years - 60));
fprintf('\n--- 1. DUAL-TRACK STATUS QUO COUNTERFACTUALS (0A DEBT DRIFT vs. 0B TAX-CAP AUSTERITY) ---\n');
fprintf('  Horizon   Track0A_Debt%%GDP  Track0A_CE%%   Track0B_Debt%%GDP  Track0B_PAYE_Pct  Track0B_CE%%\n');
for ii = [i0, i20, i30, i60]
    fprintf('  Yr %2d        %7.2f%%        %+7.2f%%         %7.2f%%          %6.2f%%        %+7.2f%%\n', ...
        DT.Years(ii), DT.Track0A_Debt_PctGDP(ii), DT.Track0A_Welfare_CE_Pct(ii), ...
        DT.Track0B_Debt_PctGDP(ii), DT.Track0B_Tax_Pct(ii), DT.Track0B_Welfare_CE_Pct(ii));
end

ap_t30_a = pick_num_field(T30_A, {'Approve_Phased_Nat', 'Approve_Phased_Nat_Pct'}, NaN);
ap_d1_a  = pick_num_field(T30_A, {'Approve_Day1_Nat',   'Approve_Day1_Nat_Pct'},   NaN);
fprintf('\n  Canonical Table 30 Approval (Analytic Manifold): Phased_10Yr = %.2f%% | Unphased_Day1 = %.2f%% | Model_0_Parity = %.2f%%\n', ...
    ap_t30_a, ap_d1_a, Designs.List{1}.Incumbent.Approve_Nat_Pct);
if isstruct(T30_B) && isfield(T30_B, 'Table30')
    ap_t30_b = pick_num_field(T30_B, {'Approve_Phased_Nat', 'Approve_Phased_Nat_Pct'}, NaN);
    fprintf('  Solved 5D Bellman Sol_Struct Table 30 Approval : Phased_10Yr = %.2f%%\n', ap_t30_b);
end

% BLOCK 2: Regional Dollar Balance-Sheet Revaluation & Sector 4B UAGC/Rates Offsets
fprintf('\n--- 2. REGIONAL DOLLAR BALANCE-SHEET CAPITALIZATION & SECTOR 4B RATES OFFSET (%s) ---\n', curr);
fprintf('  %-10s %10s %11s | %10s %10s | %10s %10s | %11s %11s\n', ...
    'Region', 'Stock_B', 'Stock_k/HH', 'MIT_dQ0%', 'MIT_dB', 'MIT_d$/HH', 'Pre_d$/HH', 'UAGC26_$/HH', 'DivYr30$/HH');
dQ_mit_r = Designs.List{2}.Q_Day0_Dwell_Reg - 1.0;
dQ_pre_r = Designs.List{3}.Q_Day0_Dwell_Reg - 1.0;
i26      = LR.Idx_2026;
iy30     = LR.Idx_Yr30_PostLaunch;
tot_mit_B = 0.0;
tot_pre_B = 0.0;
for k = 1:numel(Regs)
    st_B     = Man.Gross_PreCap_Reg_B(k);
    hh_M     = Man.HH_Reg_2026_M(k);
    st_khh   = st_B / hh_M;                 % BNZD / M_HH = kNZD/HH (10^9 / 10^6 = 10^3)
    d_mit_B  = st_B * dQ_mit_r(k);
    d_pre_B  = st_B * dQ_pre_r(k);
    d_mit_hh = (d_mit_B / hh_M) * 1.0e3;    % NZD/HH
    d_pre_hh = (d_pre_B / hh_M) * 1.0e3;    % NZD/HH
    tot_mit_B = tot_mit_B + d_mit_B;
    tot_pre_B = tot_pre_B + d_pre_B;
    fprintf('  %-10s %10.1f %11.1f | %+9.2f%% %+10.2f | %+10.0f %+10.0f | %11.0f %11.0f\n', ...
        Regs{k}, st_B, st_khh, 100.0 * dQ_mit_r(k), d_mit_B, d_mit_hh, d_pre_hh, ...
        LR.SS0.UAGC_Per_HH_Reg_TxN(i26, k), LR.Rates_Dividend_Per_HH_Reg_TxN(iy30, k));
end
fprintf('  %-10s %10.1f %11.1f | %+9.2f%% %+10.2f | %+10.0f %+10.0f | %11.0f %11.0f\n', ...
    'NATIONAL', Man.Gross_PreCap_Tot_B, Man.Gross_PreCap_Tot_B / Man.HH_Tot_2026_M, ...
    100.0 * (tot_mit_B / Man.Gross_PreCap_Tot_B), tot_mit_B, ...
    (tot_mit_B / Man.HH_Tot_2026_M) * 1.0e3, (tot_pre_B / Man.HH_Tot_2026_M) * 1.0e3, ...
    LR.SS0.UAGC_Per_HH_Nat_t(i26), LR.Yr30_Dividend_Per_HH_Nat_Curr);

% BLOCK 3: LVR-Stratified Day-0 Equity Hit & Remaining-Lifetime CE% in Auckland
fprintf('\n--- 3A. AUCKLAND DAY-0 LEVERAGED BALANCE-SHEET SHOCK BY LVR TIER ---\n');
fprintf('  LVR_0    Day0_EqHit_MIT   PostJump_LVR_MIT   Day0_EqHit_PreAnn   PostJump_LVR_PreAnn   RBNZ_80Pct_SpeedLimit\n');
for lv_i = 1:numel(LVR_Audit.LVR_Tiers)
    lvr_p = 100.0 * LVR_Audit.LVR_Tiers(lv_i);
    flag_s = 'Clear (<80% LVR)';
    if LVR_Audit.PostLVR_MIT_Pct(lv_i) > 80.0
        flag_s = 'LOCKED (>80% LVR Refi/TopUp Quota)';
    end
    fprintf('  %4.0f%%       %+8.2f%%          %7.2f%%            %+8.2f%%            %7.2f%%       %s\n', ...
        lvr_p, LVR_Audit.EqHit_MIT_Pct(lv_i), LVR_Audit.PostLVR_MIT_Pct(lv_i), ...
        LVR_Audit.EqHit_Pre_Pct(lv_i), LVR_Audit.PostLVR_Pre_Pct(lv_i), flag_s);
end

fprintf('\n--- 3B. AUCKLAND AGE x LVR REMAINING-LIFETIME CE%% (LOSER-TAIL DECOMPOSITION) ---\n');
fprintf('  (Note: Ages 65-75 at LVR=0%% evaluated at P85 multi-parcel land exposure H0=2.25*Q0_Akl)\n');
dc_idx = LVR_Audit.Des_Compare_Idx;
fprintf('  %-14s', 'Age_x_LVR');
for ii = 1:numel(dc_idx)
    fprintf(' %16s', Designs.List{dc_idx(ii)}.ID(1:min(16, end)));
end
fprintf('\n');
probe_pairs = [1,3; 2,3; 2,4; 3,3; 4,2; 5,1; 6,1]; % (Age30,80%), (Age35,80%), (Age35,90%), (Age40,80%), (Age55,50%), (Age65,0% P85), (Age75,0% P85)
for pp = 1:size(probe_pairs, 1)
    ai = probe_pairs(pp, 1);
    li = probe_pairs(pp, 2);
    lbl = sprintf('Age%02d_LVR%02.0f%%', LVR_Audit.Probe_Ages(ai), 100.0 * LVR_Audit.LVR_Tiers(li));
    fprintf('  %-14s', lbl);
    for ii = 1:numel(dc_idx)
        fprintf('        %+8.2f%%', LVR_Audit.CE_Akl_AgeLVR_Des(ai, li, ii));
    end
    fprintf('\n');
end

% BLOCK 4: Unified 12-Design Stability Envelope Frontier (Waterbed vs Envelope Widening)
fprintf('\n--- 4. UNIFIED STABILITY ENVELOPE FRONTIER (ALL 12 DESIGNS: WATERBED vs. ENVELOPE WIDENING) ---\n');
fprintf('  %-23s %9s %10s %10s %10s %10s %9s %9s %10s %10s\n', ...
    'Design_ID', 'dQ0_Akl%', 'LVR80_Eq%', 'A35_LVR80', 'A70_P85_0', 'WorstCoh%', 'Appr_Nat%', 'Appr_Akl%', 'PkDebt%Y', 'Akl_YthCE%');
for d_i = 1:numel(Designs.List)
    Ds  = Designs.List{d_i};
    Inc = Ds.Incumbent;
    if strcmpi(Ds.RevalMode, 'heuristic_t30')
        dq_akl = 100.0 * 0.28 * (Ds.Q_Day0_Eff_Reg(idx_akl) - 1.0);
    else
        dq_akl = 100.0 * (Ds.Q_Day0_Dwell_Reg(idx_akl) - 1.0);
    end
    fprintf('  %-23s %+8.2f%% %+9.2f%% %+9.2f%% %+9.2f%% %+9.2f%% %8.2f%% %8.2f%% %8.2f%% %+9.2f%%\n', ...
        Ds.ID, dq_akl, LVR_Audit.HiLVR80_EqHit_All(d_i), LVR_Audit.Age35_LVR80_CE_All(d_i), ...
        LVR_Audit.Age70_P85_LVR0_CE_All(d_i), Inc.Worst_Nat_Coh_CE_Pct, ...
        Inc.Approve_Nat_Pct, Inc.Approve_Reg_Pct(idx_akl), Ds.Peak_Debt_PctGDP, Ds.Early_Akl_Youth_CE_Pct);
end
end

function val = pick_num_field(S, cand_names, defv)
val = defv;
for i = 1:numel(cand_names)
    if isfield(S, cand_names{i}) && isnumeric(S.(cand_names{i})) && ~isempty(S.(cand_names{i}))
        val = double(S.(cand_names{i})(1));
        return;
    end
end
end

function v = get_num_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)), v = double(S.(fn)(1)); else, v = double(defv); end
end
function v = get_bool_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)), v = logical(S.(fn)); else, v = logical(defv); end
end
function c = get_cell_opt(S, fn, defc)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)), c = S.(fn); else, c = defc; end
end
