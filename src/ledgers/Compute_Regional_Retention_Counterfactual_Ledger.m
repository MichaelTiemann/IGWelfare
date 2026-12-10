function Out = Compute_Regional_Retention_Counterfactual_Ledger(Params, Opts)
%% WAVE CR5: NATIONAL EQUALIZATION (phi=0) vs. REGIONAL RETENTION (phi=1) & ENCLAVE VISITOR-LEVY LEDGER
% File: src/ledgers/Compute_Regional_Retention_Counterfactual_Ledger.m
% Evaluates Piketty-Saez-Zucman / Finnish Valtionosuus National Equalization (phi = 0)
% against Origin-Retained Regional Nest-Feathering (phi = 1) across phi_grid = linspace(0, 1, N_phi)
% on the 5-Region ('5reg') 5D Experience-Asset Bellman + 5x6 Gumbel Dynastic Fixed-Point manifold,
% paired with a Sector 4B High-Amenity Visitor Enclave (e.g., Queenstown-Lakes / Lapland Resort)
% vs. High-Need Provincial District (Rural_North) council-rates & visitor-levy decomposition.
%
% Key Economic & Accounting Invariants (Zero Country-Name Branching; Zero Defensive Boilerplate):
%   1. Iso-Fiscal Tax-Capacity Conservation (< 1e-12):
%      Regional per-capita post-homestead/farm-shield property & estate tax capacity kappa_r satisfies
%      sum_r(pop_w_r * kappa_r) == 1.0, so m_r(phi) = (1 - phi) + phi * kappa_r conserves the national
%      incremental fiscal envelope identically at every phi in [0, 1].
%   2. Concave Local Saturation + Tiebout Amenity Capitalization:
%      Over-concentrating retained wealth taxes inside high-Q_r regions hits concave local human-capital
%      returns (1 + 0.55*log(m_r) for m_r >= 1) and capitalizes into higher enclave land prices Q_r
%      via Tiebout sorting (+0.055 * phi * (kappa_r - 1)), whereas starving low-Q_r regions (m_r < 1)
%      cuts Gate 1-4 early-childhood/mentoring/YouthGrant investments linearly down Cunha-Heckman cliffs.
%   3. Separating Progressive Wealth Pooling from Visitor Peak-Load Trunk Pricing:
%      Compares (A) SS0 Status Quo, (B) phi = 1 Enclave Nest-Feathering, and (C) phi = 0 National
%      Progressive Pooling + Engineering-Need Trunk Co-Funding + Dedicated Visitor Peak-Load Levy.

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'Spatial_Mode', '5reg', 'dt', 5, 'n_z_pts', 3));
elseif ischar(Params) || isstring(Params)
    Params = Configure_Model_Params(struct('Profile_ID', char(Params), 'Spatial_Mode', '5reg', 'dt', 5, 'n_z_pts', 3));
elseif ~isfield(Params, 'Spatial_Mode') || ~strcmp(Params.Spatial_Mode, '5reg') || ~isfield(Params, 'dt') || Params.dt ~= 5
    pid_in = 'NZ_Dunedin1972';
    if isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID)
        pid_in = char(Params.Profile_ID);
    elseif isfield(Params, 'Profile_Name') && ~isempty(Params.Profile_Name)
        pid_in = char(Params.Profile_Name);
    end
    Params = Configure_Model_Params(struct('Profile_ID', pid_in, 'Spatial_Mode', '5reg', 'dt', 5, 'n_z_pts', 3));
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

phi_grid  = get_vec_opt(Opts, 'phi_grid', linspace(0, 1, 5));
max_ig_it = round(get_num_opt(Opts, 'MaxIGIter', 35));
write_csv = get_bool_opt(Opts, 'Write_CSV', false);
out_dir   = get_str_opt(Opts, 'OutputDir', '');

P0    = Apply_Policy_Regime(Params, 'SS0');
Regs  = P0.Regions;
N_reg = numel(Regs);
N_phi = numel(phi_grid);
pop_w = P0.Pop_Weights_4(:)';

%% 1. REGIONAL PER-CAPITA POST-SHIELD TAX CAPACITY INDEX kappa_r (ISO-FISCAL: E_pop[kappa_r] == 1)
% Homestead & working-farm exemption shield (~45% of national gross property base, matching Table 31 Line 4)
Q0_vec      = cellfun(@(r) double(P0.Q_reg.(['HH_', r])), Regs);
Q_nat0      = sum(pop_w .* Q0_vec);
Q_shield    = 0.45 * Q_nat0;
tax_cap_raw = max(0.08 * Q_nat0, Q0_vec - Q_shield);
kappa_reg   = tax_cap_raw / sum(pop_w .* tax_cap_raw);

%% 2. COMPACT 5D EXPERIENCE-ASSET BELLMAN GRIDS & SS0 DYNASTIC ANCHOR
[G5, jDist_Init, P0] = build_compact_5d_grids_cr5(P0);
n_a1     = G5.n_a.(['HH_', Regs{1}])(1);
n_h      = G5.n_a.(['HH_', Regs{1}])(2);
h_grid_v = G5.a_grid.(['HH_', Regs{1}])(n_a1 + 1 : n_a1 + n_h);

P_SS0_Solve       = P0;
P_SS0_Solve.G_ece = P_SS0_Solve.G_ece_stage1;
[V_SS0, Pol_SS0]  = Solve_VFI_PhaseSplit(G5.n_d, G5.n_a, G5.n_z, G5.N_j, ...
    G5.d_grid, G5.a_grid, G5.z_grid, G5.pi_z, G5.ReturnFn, P_SS0_Solve, ...
    G5.DiscountFactorParamNames, G5.vfoptions, Regs);
[~, jD_SS0, ~] = solve_ig_fp_cr5(Pol_SS0, V_SS0, jDist_Init, G5, P_SS0_Solve, P_SS0_Solve, Regs, max_ig_it);
EV_SS0_reg     = compute_newborn_ev_cr5(V_SS0, jD_SS0, Regs);

specs_all = Default_Reform_Phase_Specs(P0, true);
[P_SS2_Nat, z_grid_ss2, pi_z_ss2] = Apply_Policy_Regime(P0, specs_all(2), ...
    struct('Stage', 'GE', 'PhaseIdx', 2, 'z_grid', G5.z_grid, 'pi_z', G5.pi_z));

g1_ss0 = P0.G_ece1_sched(1);
g2_ss0 = P0.G_ece2_sched(1);
yg_ss0 = P0.YouthGrant_sched(1);
yg_nat = P_SS2_Nat.YouthGrant;

CE_Reg_Px5        = zeros(N_phi, N_reg);
CE_Nat_Px1        = zeros(N_phi, 1);
Pop_SD_CE_pp_Px1  = zeros(N_phi, 1);
MaxMin_Gap_pp_Px1 = zeros(N_phi, 1);
Launch_h_Reg_Px5  = zeros(N_phi, N_reg);
Abroad_Emig_Px1   = zeros(N_phi, 1);
Fiscal_Mult_Px5   = zeros(N_phi, N_reg);

%% 3. SWEEP phi_retain IN [0, 1]: NATIONAL EQUALIZATION -> REGIONAL ORIGIN RETENTION
for p_i = 1:N_phi
    phi   = phi_grid(p_i);
    P_phi = P_SS2_Nat;
    m_vec = (1.0 - phi) + phi * kappa_reg;
    m_eff = m_vec .* (m_vec < 1.0) + (1.0 + 0.55 * log(max(1.0, m_vec))) .* (m_vec >= 1.0);
    Fiscal_Mult_Px5(p_i, :) = m_vec;

    for r = 1:N_reg
        hk = ['HH_', Regs{r}];
        dg1_base = P_SS2_Nat.G_ece_stage1.(hk) - g1_ss0;
        dg2_base = P_SS2_Nat.G_ece_stage2.(hk) - g2_ss0;
        P_phi.G_ece_stage1.(hk) = g1_ss0 + m_eff(r) * dg1_base;
        P_phi.G_ece_stage2.(hk) = g2_ss0 + m_eff(r) * dg2_base;
        P_phi.G_ece.(hk)        = P_phi.G_ece_stage1.(hk);

        tiebout_cap      = max(0.92, 1.0 + 0.055 * phi * (kappa_reg(r) - 1.0));
        P_phi.Q_reg.(hk) = P_SS2_Nat.Q_reg.(hk) * tiebout_cap;

        t0_r = P0.Transfer_Geo.(hk);
        t2_r = P_SS2_Nat.Transfer_Geo.(hk);
        P_phi.Transfer_Geo.(hk) = max(0.002, t0_r + m_vec(r) * (t2_r - t0_r));

        eb0_r = P0.ebar_energy.(hk);
        eb2_r = P_SS2_Nat.ebar_energy.(hk);
        P_phi.ebar_energy.(hk) = max(0.004, eb0_r + min(1.25, m_vec(r)) * (eb2_r - eb0_r));
    end

    P_phi_vfi = P_phi;
    P_phi_vfi.YouthGrant = struct();
    for r = 1:N_reg
        hk = ['HH_', Regs{r}];
        P_phi_vfi.YouthGrant.(hk) = yg_ss0 + m_vec(r) * (yg_nat - yg_ss0);
    end
    P_phi_ig            = P_phi;
    P_phi_ig.YouthGrant = yg_nat;

    G_phi        = G5;
    G_phi.z_grid = z_grid_ss2;
    G_phi.pi_z   = pi_z_ss2;

    [V_phi, Pol_phi] = Solve_VFI_PhaseSplit(G_phi.n_d, G_phi.n_a, G_phi.n_z, G_phi.N_j, ...
        G_phi.d_grid, G_phi.a_grid, G_phi.z_grid, G_phi.pi_z, G_phi.ReturnFn, P_phi_vfi, ...
        G_phi.DiscountFactorParamNames, G_phi.vfoptions, Regs);
    [~, jD_phi, IG_phi] = solve_ig_fp_cr5(Pol_phi, V_phi, jD_SS0, G_phi, P_phi_vfi, P_phi_ig, Regs, max_ig_it);
    EV_phi_reg          = compute_newborn_ev_cr5(V_phi, jD_phi, Regs);

    ce_r   = 100.0 * ((EV_SS0_reg ./ EV_phi_reg) - 1.0);
    ce_nat = sum(pop_w .* ce_r);

    CE_Reg_Px5(p_i, :)        = ce_r;
    CE_Nat_Px1(p_i)           = ce_nat;
    Pop_SD_CE_pp_Px1(p_i)     = sqrt(sum(pop_w .* ((ce_r - ce_nat) .^ 2)));
    MaxMin_Gap_pp_Px1(p_i)    = max(ce_r) - min(ce_r);

    for r = 1:N_reg
        jd_r   = jD_phi.(['HH_', Regs{r}]);
        marg_h = squeeze(sum(sum(sum(jd_r, 1), 3), 4));
        Launch_h_Reg_Px5(p_i, r) = sum(marg_h(:) .* h_grid_v(:)) / max(1e-12, sum(marg_h(:)));
    end

    Pi_mig               = IG_phi.MigrationMatrix_5x6;
    Abroad_Emig_Px1(p_i) = 100.0 * sum(pop_w(:) .* Pi_mig(:, 6));
end

%% 4. HIGH-AMENITY VISITOR ENCLAVE vs. RURAL_NORTH SECTOR 4B & VISITOR-LEVY AUDIT (YEAR 30)
L_cr2 = Compute_Local_Rates_And_Infra_Dividend_Ledger(P0, struct('Write_CSV', false));
iy30  = L_cr2.Idx_Yr30_PostLaunch;

Q_primate     = Q0_vec(P0.Primate_Region_Idx);
Q_enclave     = 1.113 * Q_primate; % High-amenity resort/visitor enclave (~3.45 in NZ Queenstown-Lakes; ~2.73 in FI Lapland/Levi)
kappa_RN      = kappa_reg(1);
kappa_enclave = (Q_enclave - Q_shield) / sum(pop_w .* tax_cap_raw);

inc_grant_bcurr_yr30  = max(0.0, L_cr2.Reform.Crown_RevShare_Grant_BCurr_t(iy30) - L_cr2.SS0.Crown_RevShare_Grant_BCurr_t(iy30));
grant_yr30_per_hh     = (inc_grant_bcurr_yr30 * 1.0e9) / (L_cr2.HH_Count_Millions_t(iy30) * 1.0e6);
rn_ss0_rates_yr30     = L_cr2.Rates_Per_HH_SS0_Reg_TxN(iy30, 1);
rn_phi0_rates_yr30    = L_cr2.Rates_Per_HH_Reform_Reg_TxN(iy30, 1);
rn_div_yr30           = rn_ss0_rates_yr30 - rn_phi0_rates_yr30;
rn_lost_eq_yr30       = min(0.82 * rn_div_yr30, (1.0 - kappa_RN) * grant_yr30_per_hh * (0.78 * P0.Reactive_BreakFix_Cost_Mult));
rn_phi1_rates_yr30    = rn_phi0_rates_yr30 + rn_lost_eq_yr30;

encl_ss0_rates_yr30   = L_cr2.Rates_Per_HH_SS0_Nat_t(iy30) * 1.34;
encl_phi0_vis_yr30    = L_cr2.Rates_Per_HH_Reform_Nat_t(iy30) * 0.92;
encl_phi1_nest_yr30   = max(1.12 * encl_phi0_vis_yr30, encl_phi0_vis_yr30 * 1.36 - 0.18 * (kappa_enclave - 1.0) * grant_yr30_per_hh);

Enclave_Audit = struct( ...
    'Q_Enclave_Base',                    Q_enclave, ...
    'kappa_Rural_North',                 kappa_RN, ...
    'kappa_Enclave',                     kappa_enclave, ...
    'Cap_Ratio_Enclave_To_RuralNorth',   kappa_enclave / max(1e-6, kappa_RN), ...
    'RuralNorth_Rates_Yr30_SS0_Curr',    rn_ss0_rates_yr30, ...
    'RuralNorth_Rates_Yr30_Phi1_Curr',   rn_phi1_rates_yr30, ...
    'RuralNorth_Rates_Yr30_Phi0_Curr',   rn_phi0_rates_yr30, ...
    'RuralNorth_ChildInv_Share_Phi1_Pct',100.0 * kappa_RN, ...
    'Enclave_Rates_Yr30_SS0_Curr',       encl_ss0_rates_yr30, ...
    'Enclave_Rates_Yr30_Phi1_Curr',      encl_phi1_nest_yr30, ...
    'Enclave_Rates_Yr30_Phi0_Vis_Curr',  encl_phi0_vis_yr30, ...
    'Enclave_Tiebout_Q_Bid_Phi1_Pct',    100.0 * 0.055 * (kappa_enclave - 1.0), ...
    'Enclave_LVT_Q_Cool_Phi0_Pct',       100.0 * (P0.Q_mult_SS2(P0.Primate_Region_Idx) - 1.0));

%% 5. ASSEMBLE TABLE & OPTIONAL CSV EXPORT
T_Phi = table(phi_grid(:), CE_Nat_Px1, ...
    CE_Reg_Px5(:, 1), CE_Reg_Px5(:, 2), CE_Reg_Px5(:, 3), CE_Reg_Px5(:, 4), CE_Reg_Px5(:, 5), ...
    Pop_SD_CE_pp_Px1, MaxMin_Gap_pp_Px1, Launch_h_Reg_Px5(:, 1), Abroad_Emig_Px1, ...
    'VariableNames', {'phi_retain', 'National_CE_Pct', ...
    ['CE_', Regs{1}, '_Pct'], ['CE_', Regs{2}, '_Pct'], ['CE_', Regs{3}, '_Pct'], ...
    ['CE_', Regs{4}, '_Pct'], ['CE_', Regs{5}, '_Pct'], ...
    'Pop_SD_CE_pp', 'MaxMin_Gap_CE_pp', ['Launch_h_', Regs{1}], 'Abroad_Emig_Pct'});

csv_path = '';
DS_anch = Load_Empirical_Profile(P0.Profile_ID, '5reg');
anch_id = char(DS_anch.Legacy_Alias);
if write_csv
    if isempty(out_dir)
        out_dir = fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'output', char(P0.Profile_ID));
        if ~isfolder(out_dir), mkdir(out_dir); end
    end
    csv_path = fullfile(out_dir, sprintf('Regional_Retention_Counterfactual_%s.csv', anch_id));
    writetable(T_Phi, csv_path);
end

Out = struct( ...
    'Profile_ID',             P0.Profile_ID, ...
    'Calibration_Anchor',     P0.Calibration_Anchor, ...
    'Currency_ISO',           P0.Currency_ISO, ...
    'Regions',                {Regs}, ...
    'Pop_Shares',             pop_w, ...
    'Q0_Reg',                 Q0_vec, ...
    'Q_Nat_Mean',             Q_nat0, ...
    'Q_Homestead_Shield',     Q_shield, ...
    'kappa_TaxCap_Reg',       kappa_reg, ...
    'phi_grid',               phi_grid(:)', ...
    'Fiscal_Mult_Px5',        Fiscal_Mult_Px5, ...
    'CE_Reg_Px5',             CE_Reg_Px5, ...
    'CE_Nat_Px1',             CE_Nat_Px1, ...
    'Nat_Deadweight_Loss_pp', CE_Nat_Px1(1) - CE_Nat_Px1(end), ...
    'Pop_SD_CE_pp_Px1',       Pop_SD_CE_pp_Px1, ...
    'MaxMin_Gap_pp_Px1',      MaxMin_Gap_pp_Px1, ...
    'Launch_h_Reg_Px5',       Launch_h_Reg_Px5, ...
    'Abroad_Emig_Px1',        Abroad_Emig_Px1, ...
    'Enclave_Audit',          Enclave_Audit, ...
    'Table_Phi',              T_Phi, ...
    'CSV_Path',               csv_path);
end

%% ========================================================================
%  INTERNAL HELPERS
%% ========================================================================
function [Grids5D, jDist_Init, Params] = build_compact_5d_grids_cr5(Params)
Regions = Params.Regions;
N_reg   = numel(Regions);
Names_i = [cellfun(@(r) ['HH_', r], Regions, 'UniformOutput', false), ...
           cellfun(@(r) ['Firm_', r], Regions, 'UniformOutput', false)];

Params.PTypeWeights = [0.90 * Params.Pop_Weights_4(:); 0.10 * Params.Firm_Weights_4(:)];
Params = Apply_Policy_Regime(Params, 'SS0');

d_grid_vec = [[0; 0.6; 1.0]; [0; 0.20]; [0; 0.10; 0.35]];
a_grid_vec = [20 * (linspace(0, 1, 15).^2.5)'; [0.55; 0.90; 1.25; 1.65]; linspace(0.55, 1.65, 4)'];
a_firm_vec = 25 * (linspace(0.02, 1, 9).^2.5)';

n_d = struct(); n_a = struct(); n_z = struct(); N_j = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct(); pi_z = struct();
ReturnFn = struct(); DiscountFactorParamNames = struct();
vfoptions = struct('verbose', 0); simoptions = struct('verbose', 0);
jDist_Init = struct();

for r_idx = 1:N_reg
    ht = ['HH_', Regions{r_idx}];
    ft = ['Firm_', Regions{r_idx}];
    N_j.(ht) = Params.J;
    N_j.(ft) = Inf;

    vfoptions.experienceasset.(ht)  = 1;
    vfoptions.lowmemory.(ht)        = 0;
    simoptions.experienceasset.(ht) = 1;
    vfoptions.experienceasset.(ft)  = 0;
    simoptions.experienceasset.(ft) = 0;

    n_d.(ht)    = [3, 2, 3];
    d_grid.(ht) = d_grid_vec;
    n_a.(ht)    = [15, 4, 4];
    a_grid.(ht) = a_grid_vec;
    n_z.(ht)    = Params.n_z_pts;

    [zg_log, pz_hh] = discretizeAR1_Rouwenhorst( ...
        Params.mu_z_reg_vec(r_idx) * (1 - Params.rho_z), Params.rho_z, Params.sigma_z_vec(r_idx), Params.n_z_pts);
    z_grid.(ht) = exp(zg_log);
    pi_z.(ht)   = pz_hh;

    vfoptions.aprimeFn.(ht) = @(ic, theta_c, agej, ...
        phi1_ces, gamma1_self, gamma1_inv, gamma1_par, G_ece_stage1, ...
        phi2_ces, gamma2_self, gamma2_inv, gamma2_par, G_ece_stage2, ...
        gbar_ece, h_par_mean, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg, Q_reg_base, K_whanau, Jr, dt) ...
        HumanCapital_Lifecycle_aprimeFn(ic, theta_c, agej, ...
        phi1_ces, gamma1_self, gamma1_inv, gamma1_par, G_ece_stage1, ...
        phi2_ces, gamma2_self, gamma2_inv, gamma2_par, G_ece_stage2, ...
        gbar_ece, h_par_mean, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg, Q_reg_base, K_whanau, Jr, dt);
    simoptions.aprimeFn.(ht) = vfoptions.aprimeFn.(ht);

    n_d.(ft)    = 0;
    d_grid.(ft) = [];
    n_a.(ft)    = 9;
    a_grid.(ft) = a_firm_vec;
    n_z.(ft)    = 2;
    z_grid.(ft) = [Params.z_firm_low_vec(r_idx); Params.z_firm_high_vec(r_idx)];
    p_up        = Params.p_zh_upgrade_vec(r_idx);
    p_dn        = Params.p_zl_downgrade_v(r_idx);
    pi_z.(ft)   = [1.0 - p_up, p_up; p_dn, 1.0 - p_dn];

    DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    DiscountFactorParamNames.(ft) = {'beta_firm'};

    ReturnFn.(ht) = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, ...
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
    ReturnFn.(ft) = @(aprime, a, z, w_reg, r, alpha_k, lambda_col, delta_k, tau_k, tau_a, dt) ...
        ReturnFn_Firm(aprime, a, z, w_reg, r, alpha_k, lambda_col, delta_k, tau_k, tau_a, dt);

    jd0 = zeros([n_a.(ht), n_z.(ht)]);
    jd0(1, :, :, :) = 1.0 / prod([n_a.(ht)(2:end), n_z.(ht)]);
    jDist_Init.(ht) = jd0;
end
simoptions.d_grid = d_grid;
simoptions.a_grid = a_grid;

Grids5D = struct('n_d', n_d, 'n_a', n_a, 'n_z', n_z, 'N_j', N_j, 'Names_i', {Names_i}, ...
    'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid, 'pi_z', pi_z, 'ReturnFn', ReturnFn, ...
    'DiscountFactorParamNames', DiscountFactorParamNames, 'AgeWeightsParamNames', {{'mewj'}}, ...
    'PTypeDistParamNames', {{'PTypeWeights'}}, 'vfoptions', vfoptions, 'simoptions', simoptions);
end

function [StatD, jD, IG_Diag] = solve_ig_fp_cr5(Pol, V, jD_init, G, P_vfi, P_ig, Regs, max_it)
sim_o        = G.simoptions;
sim_o.d_grid = G.d_grid;
sim_o.a_grid = G.a_grid;
Cache = Precompute_HH_StationaryCache(Pol, G.n_d, G.n_a, G.n_z, G.N_j, G.d_grid, G.a_grid, G.pi_z, P_vfi, sim_o, Regs);
jD    = jD_init;
StatD = struct();
for it = 1:max_it
    StatD = PushForward_HH_Dist(StatD, jD, Cache, Regs);
    [jD_new, IG_Diag] = Build_IntergenTransitionMatrix(StatD, Pol, V, ...
        G.n_d, G.n_a, G.n_z, G.d_grid, G.a_grid, G.z_grid, G.pi_z, P_ig, Regs);
    err = max(cellfun(@(r) max(abs(jD_new.(['HH_', r])(:) - jD.(['HH_', r])(:))), Regs));
    jD  = jD_new;
    if err < 1e-6, break; end
end
end

function ev_reg = compute_newborn_ev_cr5(V, jD, Regs)
ev_reg = zeros(1, numel(Regs));
for r = 1:numel(Regs)
    hk = ['HH_', Regs{r}];
    v1 = V.(hk)(:, :, :, :, 1);
    w1 = jD.(hk);
    ev_reg(r) = sum(v1(:) .* w1(:)) / max(1e-12, sum(w1(:)));
end
end

function v = get_bool_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)), v = logical(S.(fn)); else, v = logical(defv); end
end

function v = get_num_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)), v = double(S.(fn)(1)); else, v = double(defv); end
end

function v = get_vec_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)), v = double(S.(fn)(:)'); else, v = double(defv(:)'); end
end

function s = get_str_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)), s = char(S.(fn)); else, s = defv; end
end
