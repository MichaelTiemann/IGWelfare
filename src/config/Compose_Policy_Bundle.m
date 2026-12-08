function [Params_Out, pi_z_Out, BundleMeta, z_grid_Out] = Compose_Policy_Bundle(Params_In, pi_z_In, BundleSpecOrName, Opts, z_grid_In)
%% COMPOSITIONAL POLICY ALGEBRA OVER ATOMIC INSTITUTIONAL COMMITMENTS (C01..C90)
% File: src/config/Compose_Policy_Bundle.m
% Maps any named bundle, legacy preset alias, signed set expression, or arbitrary
% vector/struct of signed institutional commitment dials u_c onto VFI-ready (Params, pi_z, z_grid):
%
%   - Block A (C01..C20): Announced Manifesto Commitments (Landlord C01, PubSec C02, 2yo ECE C03,
%                         Fees-Free C04, Smokefree C05, Tax Brackets C06, Investor Visa C07,
%                         20% Expensing C08, Kaiako Pay C09, Three Waters C10, Clean Car EV C11)
%   - Block B (C21..C40): Unannounced, Urgency & Operational Shocks (Callaghan C21, Marsden/Endeavour C22,
%                         iReX Ferries/Ports C23, Dunedin Hospital C24, 33 Pay Equity Claims C25,
%                         Ka Ora Ka Ako $3 School Lunches C26, Kainga Ora Housing Freeze C27,
%                         KiwiSaver Match C28, Arts/Civic Doc 1E C29, Grid Privatization C30,
%                         NIWA/PRO Telemetry C31, Paneke Poneke Active Transport/Cycleways C32)
%   - Block F (C33):      Geopolitical & Sovereign Security Boundary (3% GDP Defence Posture C33)
%   - Block C (C41..C50): Behavioral & Hyperbolically-Discounted Policy Traps (Asset-Sweating/Ordeal C41)
%   - Block D (C51..C70): Climate, Biophysical Exergy & Paris NDC Policies (Paris NDC & CERF C51)
%   - Block E (C71..C90): Constructive SS1 & SS2 Generational Compact Pillars (C71 First-2000-Days ECE,
%                         C72 Tuakana Mentoring, C73 1.5% Land & Estate Rebalance, C74 Youth Grant E,
%                         C75 Geo Bridge T_k, C76 Productive z_h & Food Hubs, C77 50/50 Debt-Sinking,
%                         C78 PAYE Cut & Super-64 Kuia Care)

if nargin < 2, pi_z_In = struct(); end
if nargin < 3 || isempty(BundleSpecOrName)
    BundleSpecOrName = 'domestic_15_bundle';
end
if nargin < 4 || isempty(Opts)
    Opts = struct();
end
if nargin < 5
    z_grid_In = struct();
end

if ~isfield(Params_In, 'Pop_Weights_4') || ~isfield(Params_In, 'Profile_ID')
    Params_In = Configure_Model_Params(Params_In);
end

if isfield(Params_In, 'DataSpec') && isstruct(Params_In.DataSpec)
    prof_ref = Params_In.DataSpec;
elseif isfield(Params_In, 'Profile_ID') && ~isempty(Params_In.Profile_ID)
    prof_ref = Params_In.Profile_ID;
elseif isfield(Params_In, 'Profile_Name') && ~isempty(Params_In.Profile_Name)
    prof_ref = Params_In.Profile_Name;
else
    prof_ref = 'NZ_Dunedin1972';
end
Catalog = Load_Commitment_Catalog(prof_ref);
CIDs    = Catalog.Commitment_IDs;

% 1. Resolve BundleSpecOrName (supports single name, cell array, signed set expression, or custom struct)
[u_vec, is_reanchor, resolved_label] = resolve_dial_vector(BundleSpecOrName, Catalog, Opts);

% Separate pass-through scales via Catalog.PassThrough_Regimes (or strict block split via Opts.UseBlockPassThrough)
s_direct = get_opt(Opts, 'ShockScale',  get_opt(Opts, 'DirectScale', 1.0000));
s_core13 = get_opt(Opts, 'Core13Scale', Catalog.Default_Core13_PassThrough * s_direct);
if logical(get_opt(Opts, 'UseBlockPassThrough', false))
    is_core13 = (Catalog.Code_Nums <= 20);
else
    is_core13 = strcmpi(Catalog.PassThrough_Regimes, 'core13');
end

eff_u = u_vec;
eff_u(is_core13)  = u_vec(is_core13)  * s_core13;
eff_u(~is_core13) = u_vec(~is_core13) * s_direct;

Params_Out = Params_In;
pi_z_Out   = pi_z_In;
z_grid_Out = z_grid_In;
Regions    = Params_Out.Regions;
scale_dt   = Params_Out.dt / 5.0;

Dials = cell2struct(num2cell(u_vec(:)'), CIDs(:)', 2);
Eff   = cell2struct(num2cell(eff_u(:)'), CIDs(:)', 2);

BundleMeta = struct();
BundleMeta.Bundle_Label     = resolved_label;
BundleMeta.Raw_Dials        = Dials;
BundleMeta.Effective_Dials  = Eff;
BundleMeta.Code_Nums        = Catalog.Code_Nums;
BundleMeta.Core13Scale      = s_core13;
BundleMeta.DirectScale      = s_direct;
BundleMeta.Catalog_Digest   = Catalog.Digest;

HH_Names_4   = strcat('HH_',   Regions);
Firm_Names_4 = strcat('Firm_', Regions);
zf4_field    = ['z_f_', Regions{4}];
is_nz_prof   = strncmpi(get_def(Params_Out, 'Profile_ID', 'NZ_Dunedin1972'), 'NZ_', 3);

%% ========================================================================
%  ANCHOR MODE: PRE-SHOCK 2023 BASELINE ECONOMY (SS0_2023)
%  ========================================================================
if is_reanchor
    if is_nz_prof
        Params_Out.Debt_to_GDP_Init         = 0.405;
        Params_Out.tau_l                    = 0.220;
        Params_Out.tau_k                    = 0.250;
        Params_Out.tau_a                    = 0.000;
        Params_Out.tau_b                    = 0.000;
        Params_Out.lambda_col               = 1.800;
        Params_Out.V_Abroad_SkillPrem_Shift = 0.000;

        Params_Out.upsilon_h                = 0.0095;
        Params_Out.mu_maint_base            = 0.0400;
        Params_Out.mu_rates_wedge_vec       = [0.0, 0.0, 0.0, 0.0];
        Params_Out.Q_k_vec                  = [1.03, 1.37, 2.00, 3.02];
        Params_Out.Q_reg_base_vec           = [1.03, 1.37, 2.00, 3.02];
        Params_Out.w_k_vec                  = [0.85, 0.93, 1.05, 1.18];
        Params_Out.ebar_k_vec               = [0.048, 0.036, 0.022, 0.016];
        Params_Out.sj_base                  = Params_Out.sj;

        Params_Out.G_ECE_1                  = 0.045;
        Params_Out.G_ECE_2                  = 0.065;
        Params_Out.gbar_ece                 = 0.020;
        Params_Out.YouthGrant               = 0.030;
        Params_Out.M_mentor                 = 0.150;
        Params_Out.nu_kaiako                = 0.350;
        Params_Out.alpha_I                  = 0.090;
        Params_Out.delta_hc_mult            = 1.000;

        Params_Out.z_f_Rural                = [0.70, 1.15];
        Params_Out.z_f_Small                = [0.75, 1.28];
        Params_Out.z_f_Large                = [0.83, 1.50];
        Params_Out.z_f_Auckland             = [0.90, 1.75];
    else
        Q_prof_row = ptype_to_row(get_def(Params_Out, 'Q_reg',       struct()), HH_Names_4, [1.03, 1.37, 2.00, 3.02]);
        w_prof_row = ptype_to_row(get_def(Params_Out, 'w_reg',       struct()), HH_Names_4, [0.85, 0.93, 1.05, 1.18]);
        e_prof_row = ptype_to_row(get_def(Params_Out, 'ebar_energy', struct()), HH_Names_4, [0.048, 0.036, 0.022, 0.016]);
        Params_Out.V_Abroad_SkillPrem_Shift = 0.000;
        Params_Out.mu_rates_wedge_vec       = [0.0, 0.0, 0.0, 0.0];
        Params_Out.Q_k_vec                  = Q_prof_row;
        Params_Out.Q_reg_base_vec           = Q_prof_row;
        Params_Out.w_k_vec                  = w_prof_row;
        Params_Out.ebar_k_vec               = e_prof_row;
        Params_Out.sj_base                  = Params_Out.sj;
        Params_Out.tau_l_base_anchor        = get_def(Params_Out, 'tau_l', 0.220);
        Params_Out.tau_k_base_anchor        = get_def(Params_Out, 'tau_k', 0.250);
        Params_Out.G_ECE_1                  = Params_Out.G_ece1_sched(1);
        Params_Out.G_ECE_2                  = Params_Out.G_ece2_sched(1);
        Params_Out.YouthGrant               = Params_Out.YouthGrant_sched(1);
        Params_Out.delta_hc_mult            = 1.000;
        def_zf = [0.70, 0.75, 0.83, 0.90; 1.15, 1.28, 1.50, 1.75];
        for r_i = 1:4
            fn_z = ['z_f_', Regions{r_i}];
            ft_z = Firm_Names_4{r_i};
            if isfield(Params_Out, 'z_f_grid') && isfield(Params_Out.z_f_grid, ft_z)
                Params_Out.(fn_z) = Params_Out.z_f_grid.(ft_z)(:)';
            else
                Params_Out.(fn_z) = def_zf(:, r_i)';
            end
        end
        Params_Out.zh_ref_base_row = cellfun(@(r) Params_Out.(['z_f_', r])(2), Regions);
    end

    Params_Out.Cohesion_Shock_Pts       = 0.000;
    Params_Out.r_sov_spread             = 0.000;
    Params_Out.Offshore_NDC_Drain_BCurr = 0.000;
    Params_Out.Offshore_NDC_Drain_BNZD  = 0.000;

    [Params_Out, BundleMeta, z_grid_Out] = sync_and_diagnose(Params_Out, Regions, BundleMeta, z_grid_Out, true, Catalog, eff_u, Opts);
    return;
end

%% ========================================================================
%  STRICTLY COMMUTATIVE ACCUMULATION OVER ATOMIC COMMITMENTS (C01..C90)
%  ========================================================================
c2pos = Catalog.Code_To_Pos;
eC    = @(cn) get_eff_by_code(eff_u, c2pos, cn);

debt_0    = get_def(Params_Out, 'Debt_to_GDP_Init',         0.405);
tau_l_0   = get_def(Params_Out, 'tau_l',                    0.220);
tau_k_0   = get_def(Params_Out, 'tau_k',                    0.250);
tau_a_0   = scalar_or_ptype_val(get_def(Params_Out, 'tau_a', 0.000), HH_Names_4{1}, 0.000);
tau_af_0  = scalar_or_ptype_val(get_def(Params_Out, 'tau_a', 0.000), Firm_Names_4{1}, tau_a_0);
tau_b_0   = get_def(Params_Out, 'tau_b',                    0.000);
r_base_0  = get_def(Params_Out, 'r',                        0.035);
sup_age_0 = get_def(Params_Out, 'super_age',                65.0);
tgeo_0    = ptype_to_row(get_def(Params_Out, 'Transfer_Geo', struct()), HH_Names_4, [0.0, 0.0, 0.0, 0.0]);
lam_col_0 = get_def(Params_Out, 'lambda_col',               1.800);
v_abr_s_0 = get_def(Params_Out, 'V_Abroad_SkillPrem_Shift', 0.000);
ups_h_0   = get_def(Params_Out, 'upsilon_h',                0.0095);
zl_sub_0  = get_def(Params_Out, 'z_l_subsidy_wedge',        0.000);
Q_0       = get_def(Params_Out, 'Q_k_vec',                  ptype_to_row(get_def(Params_Out, 'Q_reg', struct()), HH_Names_4, [1.03, 1.37, 2.00, 3.02]));
w_0       = get_def(Params_Out, 'w_k_vec',                  ptype_to_row(get_def(Params_Out, 'w_reg', struct()), HH_Names_4, [0.85, 0.93, 1.05, 1.18]));
ebar_0    = get_def(Params_Out, 'ebar_k_vec',               ptype_to_row(get_def(Params_Out, 'ebar_energy', struct()), HH_Names_4, [0.048, 0.036, 0.022, 0.016]));
mu_wed_0  = get_def(Params_Out, 'mu_rates_wedge_vec',       [0.0, 0.0, 0.0, 0.0]);
sj_ref    = get_def(Params_Out, 'sj_base',                  Params_Out.sj);
G1_0      = get_def(Params_Out, 'G_ECE_1',                  Params_Out.G_ece1_sched(1));
G2_0      = get_def(Params_Out, 'G_ECE_2',                  Params_Out.G_ece2_sched(1));
gbar_0    = get_def(Params_Out, 'gbar_ece',                 0.020);
yg_0      = get_def(Params_Out, 'YouthGrant',               Params_Out.YouthGrant_sched(1));
if ~isfield(Params_Out, 'Q_reg_base_vec') || isempty(Params_Out.Q_reg_base_vec)
    Params_Out.Q_reg_base_vec = Q_0;
end
if ~isfield(Params_Out, 'tau_l_base_anchor') || isempty(Params_Out.tau_l_base_anchor)
    Params_Out.tau_l_base_anchor = tau_l_0;
end
if ~isfield(Params_Out, 'tau_k_base_anchor') || isempty(Params_Out.tau_k_base_anchor)
    Params_Out.tau_k_base_anchor = tau_k_0;
end
ment_0    = get_def(Params_Out, 'M_mentor',                 0.150);
alpI_0    = get_def(Params_Out, 'alpha_I',                  0.090);
dhc_0     = get_def(Params_Out, 'delta_hc_mult',            1.000);
hosp_0    = get_def(Params_Out, 'Exit2_Hosp_Mult',          1.000);
morb_0    = get_def(Params_Out, 'Senescence_Morbid_Add',    0.000);
adol_0    = get_def(Params_Out, 'psi_unemp_adol',           0.220);
lam_psy_0 = get_def(Params_Out, 'lambda_psy_vec',           [0.38, 0.38, 0.38, 0.38]);
club_0    = get_def(Params_Out, 'psi_club_buffer_vec',      [1.0, 1.0, 1.0, 1.0]);
zh_reg_0  = get_def(Params_Out, 'Z_h_reg_mult',             [1.0, 1.0, 1.0, 1.0]);
v_abr_r_0 = get_def(Params_Out, 'V_Abroad_Reg_Shift',       [0.0, 0.0, 0.0, 0.0]);
coh_0     = get_def(Params_Out, 'Cohesion_Shock_Pts',       0.000);
rspr_0    = get_def(Params_Out, 'r_sov_spread',             0.000);
ndc_dr_0  = get_def(Params_Out, 'Offshore_NDC_Drain_BCurr', get_def(Params_Out, 'Offshore_NDC_Drain_BNZD', 0.000));
eps_e_0   = get_def(Params_Out, 'eps_h_energy',             0.350);

zf_R_0 = get_def(Params_Out, 'z_f_Rural',    get_def(get_def(Params_Out, 'z_f_grid', struct()), Firm_Names_4{1}, [0.70, 1.15]));
zf_S_0 = get_def(Params_Out, 'z_f_Small',    get_def(get_def(Params_Out, 'z_f_grid', struct()), Firm_Names_4{2}, [0.75, 1.28]));
zf_L_0 = get_def(Params_Out, 'z_f_Large',    get_def(get_def(Params_Out, 'z_f_grid', struct()), Firm_Names_4{3}, [0.83, 1.50]));
zf_A_0 = get_def(Params_Out, zf4_field,      get_def(get_def(Params_Out, 'z_f_grid', struct()), Firm_Names_4{4}, [0.90, 1.75]));
if ~isfield(Params_Out, 'zh_ref_base_row') || isempty(Params_Out.zh_ref_base_row)
    Params_Out.zh_ref_base_row = [zf_R_0(2), zf_S_0(2), zf_L_0(2), zf_A_0(2)];
end

debt_add   = 0.0; tau_l_add  = 0.0; tau_k_add  = 0.0; tau_af_add = 0.0; tau_b_add = 0.0;
r_add      = 0.0; sup_age_add= 0.0; yg_add     = 0.0;
tgeo_add   = [0.0, 0.0, 0.0, 0.0];
lam_add    = 0.0; v_abr_s_add= 0.0; ups_h_add  = 0.0; zl_sub_add = 0.0;
morb_add   = 0.0; coh_add    = 0.0; rspr_add   = 0.0; ndc_add    = 0.0; eps_e_add = 0.0;
mu_wed_add = [0.0, 0.0, 0.0, 0.0];
ebar_add   = [0.0, 0.0, 0.0, 0.0];
v_abr_r_add= [0.0, 0.0, 0.0, 0.0];

Q_mult       = [1.0, 1.0, 1.0, 1.0];
w_mult       = [1.0, 1.0, 1.0, 1.0];
ebar_mult    = [1.0, 1.0, 1.0, 1.0];
zfl_mult     = [1.0, 1.0, 1.0, 1.0];
zfh_mult     = [1.0, 1.0, 1.0, 1.0];
zh_reg_mult  = [1.0, 1.0, 1.0, 1.0];
lam_psy_mult = [1.0, 1.0, 1.0, 1.0];
club_mult    = [1.0, 1.0, 1.0, 1.0];

G1_mult   = 1.0; G2_mult   = 1.0; gbar_mult = 1.0; yg_mult   = 1.0;
ment_mult = 1.0; alpI_mult = 1.0; dhc_mult  = 1.0; hosp_mult = 1.0;
adol_mult = 1.0; sj_mult   = 1.0;

% Catalog-driven baseline skilled & metro migration elasticity vector product (zero magic numbers):
% Excludes C71..C90 pillars (handled in explicit SS1/SS2 Topkis wedges below) and C29 (two-sided regional weights)
non_compact_mask = (Catalog.Code_Nums < 70);
c29_mask         = (Catalog.Code_Nums == 29);
v_abr_s_add = v_abr_s_add - sum(eff_u(non_compact_mask) .* Catalog.Skill_Emig_Elast(non_compact_mask));
metro_wt_4  = [0.25, 0.45, 1.85, 1.15];
v_abr_r_add = v_abr_r_add - sum(eff_u(non_compact_mask & ~c29_mask) .* Catalog.Metro_Emig_Elast(non_compact_mask & ~c29_mask)) * metro_wt_4;

%% --- BLOCK A: ANNOUNCED MANIFESTO COMMITMENTS (C01..C20) ---
% C01: Landlord Interest Deductibility
u01 = eC(1);
if abs(u01) > 0
    ups_h_add  = ups_h_add  + u01 * 0.0035;
    Q_mult     = Q_mult    .* max(0.50, 1.0 - u01 * [0.025, 0.035, 0.052, 0.068]);
    zl_sub_add = zl_sub_add - u01 * 0.045;
    debt_add   = debt_add   - u01 * 0.007;
end

% C02: Core Public Service Workforce Cuts
u02 = eC(2);
if abs(u02) > 0
    hazard_shift_vec = (-u02) * [0.004, 0.008, 0.028, 0.015];
    for r_idx = 1:numel(Regions)
        hh_type = ['HH_', Regions{r_idx}];
        if isstruct(pi_z_Out) && isfield(pi_z_Out, hh_type)
            P_mat = pi_z_Out.(hh_type);
            sh    = hazard_shift_vec(r_idx);
            nz_r  = size(P_mat, 2);
            if nz_r >= 4
                P_mat(:, 1)      = max(1e-5, P_mat(:, 1) + 0.45 * sh);
                P_mat(:, 2)      = max(1e-5, P_mat(:, 2) + 0.55 * sh);
                P_mat(:, 3:nz_r) = max(1e-5, P_mat(:, 3:nz_r) - sh / (nz_r - 2));
                P_mat            = P_mat ./ sum(P_mat, 2);
                pi_z_Out.(hh_type) = P_mat;
            end
        end
    end
    adol_mult = adol_mult * max(0.40, 1.0 - u02 * 0.15);
end

% C03: 2-Year-Old 20-Hours ECE Repeal & FamilyBoost Friction (split from old C06)
u03 = eC(3);
if abs(u03) > 0
    G1_mult   = G1_mult   * max(0.25, 1.0 + u03 * 0.220);
    gbar_mult = gbar_mult * max(0.20, 1.0 - u03 * 0.200);
end

% C04: Tertiary Fees-Free Repeal & Adult Upskilling Squeeze (was C07)
u04 = eC(4);
if abs(u04) > 0
    yg_mult   = yg_mult   * max(0.15, 1.0 + u04 * 0.350);
    alpI_mult = alpI_mult * max(0.30, 1.0 + u04 * 0.075);
end

% C05: Smokefree Repeal & Heated-Tobacco Tax Cut (was C08; zero migration)
u05 = eC(5);
if abs(u05) > 0
    hosp_mult = hosp_mult * max(0.50, 1.0 - u05 * 0.045);
    morb_add  = morb_add  - u05 * 0.008;
    sj_mult   = sj_mult   * (max(0.50, 1.0 + u05 * 0.008) ^ scale_dt);
end

% C06: Working-Age Income Tax Threshold Relief (was C09; closed post-2026 when C73 Land/Estate active)
u06 = eC(6);
u73 = eC(73);
if abs(u06) > 0
    c06_tax_persist = 1.0;
    if u06 > 0
        c06_tax_persist = 1.0 - 0.85 * min(1.0, max(0.0, u73));
    end
    tau_l_add = tau_l_add - u06 * 0.012 * c06_tax_persist;
    debt_add  = debt_add  + u06 * 0.024 * (0.45 + 0.55 * c06_tax_persist);
end

% C07: Active Investor Plus Visa Inflow (was C10)
u07 = eC(7);
if abs(u07) > 0
    lam_add     = lam_add + u07 * 0.045;
    Q_mult      = Q_mult .* max(0.50, 1.0 + u07 * [0.012, 0.010, 0.008, 0.018]);
    zfh_mult(3) = zfh_mult(3) * max(0.50, 1.0 + u07 * 0.012);
    zfh_mult(4) = zfh_mult(4) * max(0.50, 1.0 + u07 * 0.018);
end

% C08: 20% Immediate Business Asset Expensing (was C11)
u08 = eC(8);
if abs(u08) > 0
    tau_k_add = tau_k_add - u08 * 0.022;
    debt_add  = debt_add  + u08 * 0.011;
end

% C09: Educator / Kaiako Real Remuneration Squeeze (was C12)
u09 = eC(9);
if abs(u09) > 0
    G1_mult = G1_mult * max(0.30, 1.0 + u09 * 0.065);
    G2_mult = G2_mult * max(0.30, 1.0 + u09 * 0.080);
end

% C10: Three Waters Repeal & Municipal Rates Cap (was C14)
u10 = eC(10);
if abs(u10) > 0
    mu_wed_add = mu_wed_add - u10 * [0.0022, 0.0030, 0.0042, 0.0026];
end

% C11: Domestic Clean Car EV Feebate Repeal (decoupled domestic half of old C16)
u11 = eC(11);
if u11 < 0
    q_ev      = -u11;
    eps_e_add = eps_e_add - q_ev * 0.120;
    ebar_mult = ebar_mult .* (1.0 + q_ev * [0.065, 0.052, 0.030, 0.022]);
elseif u11 > 0
    eps_e_add   = eps_e_add + u11 * 0.160;
    ebar_mult   = ebar_mult   .* max(0.55, 1.0 - u11 * [0.115, 0.100, 0.075, 0.060]);
    zh_reg_mult = zh_reg_mult .* (1.0 + u11 * [0.020, 0.014, 0.006, 0.004]);
end

% C12: NZ First $5k Work-Tested Kiwi Kids Grant (u12 < 0) vs. Iso-Budget ($400M/yr) Age-20 Youth Launch Grant (u12 > 0)
u12 = eC(12);
if u12 < 0
    q12       = -u12;
    Q_mult    = Q_mult   .* (1.0 + q12 * [0.003, 0.005, 0.008, 0.012]);
    gbar_mult = gbar_mult * (1.0 + q12 * 0.015);
    alpI_mult = alpI_mult * max(0.50, 1.0 - q12 * 0.006);
    coh_add   = coh_add   - q12 * 0.80;
elseif u12 > 0
    yg_mult   = yg_mult   * (1.0 + u12 * 0.245);
    alpI_mult = alpI_mult * (1.0 + u12 * 0.032);
    gbar_mult = gbar_mult * max(0.30, 1.0 - u12 * 0.045);
    coh_add   = coh_add   + u12 * 1.80;
end

%% --- BLOCK B: UNANNOUNCED, URGENCY & OPERATIONAL SHOCKS (C21..C40) ---
% C21: Callaghan Innovation Commercialization Abolition (translational half of old C02)
u21 = eC(21);
if abs(u21) > 0
    zfh_mult = zfh_mult .* max(0.60, 1.0 + u21 * [0.007, 0.012, 0.035, 0.033]);
    zfl_mult = zfl_mult .* max(0.60, 1.0 - u21 * [0.010, 0.012, 0.017, 0.022]);
end

% C22: Marsden & Endeavour Pure/Mission Science Cuts (discovery half of old C02; C21*C22 = exact old C02)
u22 = eC(22);
if abs(u22) > 0
    zfh_mult = zfh_mult .* max(0.60, 1.0 + u22 * [0.008, 0.013, 0.040, 0.035]);
    zfl_mult = zfl_mult .* max(0.60, 1.0 - u22 * [0.010, 0.013, 0.018, 0.023]);
end

% C23: iReX Rail-Ferry & Port Civil Cancellation (was C04; civil engineer brain drain via Catalog)
u23 = eC(23);
if abs(u23) > 0
    debt_add  = debt_add - min(0.0, u23) * 0.0035;
    ebar_mult = ebar_mult .* max(0.50, 1.0 - u23 * [0.065, 0.055, 0.040, 0.015]);
    w_mult    = w_mult    .* max(0.50, 1.0 + u23 * [0.011, 0.009, 0.008, 0.002]);
end

% C24: Dunedin Hospital Deferral & Clinical Hiring Freeze (was C05; clinical brain drain via Catalog)
u24 = eC(24);
if abs(u24) > 0
    dhc_mult  = dhc_mult  * max(0.60, 1.0 - u24 * 0.085);
    hosp_mult = hosp_mult * max(0.50, 1.0 - u24 * 0.140);
    Params_Out.G_Health_Regional_Drag = (-u24) * [0.0012, 0.0010, 0.0018, 0.0008];
    ebar_add  = ebar_add  + Params_Out.G_Health_Regional_Drag;
end

% C25: Urgent Repeal of 33 Pay Equity Claims & Care Wraparound (care/equity half of old C06)
u25 = eC(25);
if abs(u25) > 0
    G2_mult   = G2_mult   * max(0.25, 1.0 + u25 * 0.160);
    ment_mult = ment_mult * max(0.20, 1.0 + u25 * 0.250);
    w_mult    = w_mult   .* max(0.50, 1.0 + u25 * [0.006, 0.010, 0.012, 0.008]);
end

% C26: Ka Ora, Ka Ako $3 School Lunch Outsourcing & Local Food System Cut (NEW; FI twin: 1948 Kouluruokailu)
u26 = eC(26);
if abs(u26) > 0
    G2_mult     = G2_mult     * max(0.35, 1.0 + u26 * 0.095);
    gbar_mult   = gbar_mult   * max(0.25, 1.0 - u26 * 0.115);
    hosp_mult   = hosp_mult   * max(0.60, 1.0 - u26 * 0.040);
    zh_reg_mult = zh_reg_mult .* max(0.70, 1.0 + u26 * [0.022, 0.018, 0.008, 0.006]);
    club_mult   = club_mult   .* max(0.65, 1.0 + u26 * [0.045, 0.038, 0.020, 0.015]);
    debt_add    = debt_add    + u26 * 0.0012;
    coh_add     = coh_add     + u26 * 2.85;
end

% C27: Kainga Ora Public Housing Build Freeze & Social Rent Squeeze (social-housing half of old C13; FI twin: 2025 ARA freeze)
u27 = eC(27);
if abs(u27) > 0
    gbar_mult = gbar_mult * max(0.20, 1.0 - u27 * 0.085);
    Q_mult    = Q_mult   .* max(0.65, 1.0 - u27 * [0.008, 0.012, 0.018, 0.024]);
    adol_mult = adol_mult * max(0.45, 1.0 - u27 * 0.065);
    hosp_mult = hosp_mult * max(0.65, 1.0 - u27 * 0.035);
end

% C28: KiwiSaver Government Match Halving (retirement-saving half of old C13)
u28 = eC(28);
if abs(u28) > 0
    yg_mult = yg_mult * max(0.20, 1.0 + u28 * 0.150);
end

% C29: Grassroots Arts, Sport & Civic Commons (was C15; two-sided Doc 1E Joiner Passport)
u29 = eC(29);
if u29 < 0
    q_cut        = -u29;
    reg_civic_wt = [0.75, 0.85, 2.10, 1.35];
    debt_add     = debt_add - q_cut * 0.0004;
    G2_mult      = G2_mult  * max(0.30, 1.0 - q_cut * 0.038);
    lam_psy_mult = lam_psy_mult .* (1.0 + q_cut * 0.085 * reg_civic_wt);
    club_mult    = club_mult    .* max(0.50, 1.0 - q_cut * 0.065 * [1.15, 1.10, 1.45, 0.95]);
    zh_reg_mult  = zh_reg_mult  .* max(0.60, 1.0 - q_cut * 0.011 * reg_civic_wt);
    v_abr_r_add  = v_abr_r_add  + q_cut * 0.018 * reg_civic_wt;
    Params_Out.Civic_Hysteresis_Mult = 1.08;
    coh_add      = coh_add - q_cut * 4.80;
elseif u29 > 0
    reg_pos_wt   = [1.05, 1.08, 1.18, 1.20];
    Params_Out.Civic_Commitment_Scale = u29;
    Params_Out.Enable_Arts_Civic      = true;
    debt_add     = debt_add + u29 * 0.00077;
    G2_mult      = G2_mult  * (1.0 + u29 * 0.075);
    lam_psy_mult = lam_psy_mult .* max(0.25, 1.0 - u29 * 0.160 * reg_pos_wt);
    club_mult    = club_mult    .* (1.0 + u29 * 0.125 * [1.22, 1.18, 1.06, 1.02]);
    zh_reg_mult  = zh_reg_mult  .* (1.0 + u29 * 0.020 * [0.85, 0.95, 1.25, 1.28]);
    v_abr_r_add  = v_abr_r_add  - u29 * 0.032 * [0.80, 0.90, 1.30, 1.25];
    coh_add      = coh_add + u29 * 8.50;
end

% C30: Distressed Public Network & Grid Asset Privatization (was C17)
u30 = eC(30);
if abs(u30) > 0
    Params_Out.Asset_Stewardship_Dial = u30;
    if u30 < 0
        q_priv      = -u30;
        debt_add    = debt_add   - q_priv * 0.018;
        ebar_mult   = ebar_mult   .* (1.0 + q_priv * [0.140, 0.125, 0.105, 0.095]);
        mu_wed_add  = mu_wed_add + q_priv * [0.0028, 0.0032, 0.0038, 0.0034];
        zh_reg_mult = zh_reg_mult .* max(0.65, 1.0 - q_priv * [0.028, 0.026, 0.024, 0.022]);
        coh_add     = coh_add    - q_priv * 3.20;
    else
        ebar_mult   = ebar_mult   .* max(0.55, 1.0 - u30 * [0.085, 0.080, 0.070, 0.065]);
        mu_wed_add  = mu_wed_add - u30 * [0.0018, 0.0020, 0.0024, 0.0020];
        zh_reg_mult = zh_reg_mult .* (1.0 + u30 * [0.022, 0.020, 0.018, 0.016]);
        coh_add     = coh_add    + u30 * 2.40;
    end
end

% C31: Public-Good Earth/Bioeconomy Science, Open Telemetry & CRI-University Field Pipeline (NIWA/GNS/SYKE)
u31 = eC(31);
if abs(u31) > 0
    Params_Out.Public_Science_Telemetry_Dial = u31;
    if u31 < 0
        q31      = -u31;
        debt_add = debt_add - q31 * 0.0010;
    else
        debt_add = debt_add + u31 * 0.0022;
    end
    zfh_mult    = zfh_mult    .* max(0.60, 1.0 + u31 * [0.009, 0.010, 0.022, 0.012]);
    zh_reg_mult = zh_reg_mult .* max(0.65, 1.0 + u31 * [0.010, 0.009, 0.012, 0.006]);
    mu_wed_add  = mu_wed_add  - u31 * [0.0004, 0.0005, 0.0007, 0.0004];
    ebar_mult   = ebar_mult   .* max(0.60, 1.0 - u31 * [0.008, 0.007, 0.006, 0.005]);
    alpI_mult   = alpI_mult   * max(0.40, 1.0 + u31 * 0.025);
    coh_add     = coh_add     + u31 * 2.10;
end

% C32: Protected Urban Cycleways, Safe School Routes & Multimodal Corridors (Paneke Poneke / LGWM / Baana)
u32 = eC(32);
if abs(u32) > 0
    Params_Out.Active_Transport_Cycleway_Dial = u32;
    cyc_wt_4 = [0.35, 0.65, 1.85, 1.45]; % Strongest in compact metro Wellington/Chch (Large) & Auckland
    if u32 < 0
        q32          = -u32;
        debt_add     = debt_add - q32 * 0.0011;
        ebar_mult    = ebar_mult    .* (1.0 + q32 * [0.006, 0.010, 0.022, 0.018]);
        eps_e_add    = eps_e_add    - q32 * 0.045;
        dhc_mult     = dhc_mult     * (1.0 + q32 * 0.018);
        hosp_mult    = hosp_mult    * (1.0 + q32 * 0.025);
        lam_psy_mult = lam_psy_mult .* (1.0 + q32 * 0.035 * cyc_wt_4);
        club_mult    = club_mult    .* max(0.65, 1.0 - q32 * 0.030 * cyc_wt_4);
        zh_reg_mult  = zh_reg_mult  .* max(0.75, 1.0 - q32 * [0.003, 0.005, 0.012, 0.010]);
        coh_add      = coh_add      - q32 * 2.40;
    else
        debt_add     = debt_add + u32 * 0.0014;
        ebar_mult    = ebar_mult    .* max(0.60, 1.0 - u32 * [0.008, 0.014, 0.028, 0.022]);
        eps_e_add    = eps_e_add    + u32 * 0.065;
        dhc_mult     = dhc_mult     * max(0.65, 1.0 - u32 * 0.022);
        hosp_mult    = hosp_mult    * max(0.60, 1.0 - u32 * 0.032);
        lam_psy_mult = lam_psy_mult .* max(0.40, 1.0 - u32 * 0.055 * cyc_wt_4);
        club_mult    = club_mult    .* (1.0 + u32 * 0.048 * cyc_wt_4);
        zh_reg_mult  = zh_reg_mult  .* (1.0 + u32 * [0.004, 0.007, 0.015, 0.012]);
        coh_add      = coh_add      + u32 * 3.40;
    end
end

% C34: Budget 2026 $100k Donation Tax Credit Cap (u34 < 0) vs. Bloomsbury 50% Credit + 5-Yr Carry-Forward (u34 > 0)
u34 = eC(34);
if u34 < 0
    q34         = -u34;
    hosp_mult   = hosp_mult   * (1.0 + q34 * 0.016);
    gbar_mult   = gbar_mult   * (1.0 + q34 * 0.024);
    ment_mult   = ment_mult   * max(0.40, 1.0 - q34 * 0.035);
    club_mult   = club_mult   .* max(0.65, 1.0 - q34 * [0.035, 0.032, 0.025, 0.022]);
    zh_reg_mult = zh_reg_mult .* max(0.75, 1.0 - q34 * [0.003, 0.003, 0.002, 0.002]);
    coh_add     = coh_add     - q34 * 1.85;
elseif u34 > 0
    hosp_mult   = hosp_mult   * max(0.60, 1.0 - u34 * 0.065);
    gbar_mult   = gbar_mult   * max(0.30, 1.0 - u34 * 0.095);
    ment_mult   = ment_mult   * (1.0 + u34 * 0.145);
    G2_mult     = G2_mult     * (1.0 + u34 * 0.045);
    club_mult   = club_mult   .* (1.0 + u34 * [0.085, 0.080, 0.068, 0.062]);
    zh_reg_mult = zh_reg_mult .* (1.0 + u34 * [0.014, 0.013, 0.010, 0.009]);
    ebar_mult   = ebar_mult   .* max(0.65, 1.0 - u34 * [0.018, 0.015, 0.010, 0.008]);
    coh_add     = coh_add     + u34 * 5.80;
end

%% --- BLOCK C: BEHAVIORAL & HYPERBOLICALLY DISCOUNTED POLICY WEDGES (C41..C50) ---
% C41: Hyperbolic Asset-Sweating & Administrative Ordeal Trap
u41 = eC(41);
if abs(u41) > 0
    debt_add   = debt_add   + u41 * 0.0045;
    mu_wed_add = mu_wed_add - u41 * [0.0018, 0.0020, 0.0022, 0.0018];
    hosp_mult  = hosp_mult  * max(0.65, 1.0 - u41 * 0.055);
    gbar_mult  = gbar_mult  * max(0.30, 1.0 - u41 * 0.075);
    coh_add    = coh_add    + u41 * 1.90;
end

%% --- BLOCK D: CLIMATE, BIOPHYSICAL EXERGY & PARIS NDC (C51..C70) ---
% C51: Paris NDC Offshore Liability & CERF Upgrade (decoupled international half of old C16)
u51 = eC(51);
clean_exergy_scale = max(0.0, 0.5 * max(0.0, u11) + 0.5 * max(0.0, u51));
enable_ndc_c51 = logical(get_opt(Opts, 'Enable_NDC', get_def(Params_Out, 'Enable_NDC', false)));
if u51 < 0
    q_ndc = -u51;
    if enable_ndc_c51
        ndc_mode = lower(strtrim(char(get_opt(Opts, 'NDC_Settlement_Mode', 'hybrid'))));
        w_pay    = double(strcmp(ndc_mode, 'offshore_pay')) + 0.5 * double(strcmp(ndc_mode, 'hybrid'));
        w_def    = double(strcmp(ndc_mode, 'default_fta_penalty')) + 0.5 * double(strcmp(ndc_mode, 'hybrid'));
    else
        w_pay    = 0.0;
        w_def    = 0.0;
    end
    ndc_q       = q_ndc * w_pay * 1.45;
    rspr_q      = q_ndc * w_def * 0.0022;
    debt_add    = debt_add  + q_ndc * w_pay * 0.0185;
    ndc_add     = ndc_add   + ndc_q;
    zh_reg_mult = zh_reg_mult .* max(0.60, 1.0 - q_ndc * w_def * [0.034, 0.024, 0.008, 0.006]);
    rspr_add    = rspr_add  + rspr_q;
    tau_l_add   = tau_l_add + 0.0025 * (ndc_q / 0.725) + 0.80 * rspr_q;
elseif u51 > 0
    eps_e_add   = eps_e_add + u51 * 0.140;
    ebar_mult   = ebar_mult   .* max(0.55, 1.0 - u51 * [0.115, 0.100, 0.070, 0.055]);
    zh_reg_mult = zh_reg_mult .* (1.0 + u51 * [0.025, 0.016, 0.006, 0.004]);
    rspr_add    = rspr_add  - u51 * 0.0015;
    Params_Out.Clean_Exergy_Scale = clean_exergy_scale;
end

%% --- BLOCK F: GEOPOLITICAL & SOVEREIGN SECURITY BOUNDARY (C33) ---
% C33: Sovereign Defence Capability Posture (moved from C31 outside the 32-commit domestic cube; was legacy C18)
u33 = eC(33);
if u33 > 0
    Params_Out.Defence_Posture_Dial = u33;
    Params_Out.Defence_PctGDP       = 0.012 + u33 * 0.018;
    net_fx_strain = max(0.0, u33 * (1.0 - 0.65 * clean_exergy_scale));
    debt_add      = debt_add  + net_fx_strain * 0.028;
    rspr_add      = rspr_add  + net_fx_strain * 0.0018;
    tau_l_add     = tau_l_add + u33 * 0.0175 - 0.0040 * clean_exergy_scale;
elseif u33 < 0
    q_ref = -u33;
    Params_Out.Defence_Posture_Dial = u33;
    Params_Out.Defence_PctGDP       = 0.012;
    ebar_mult   = ebar_mult   .* max(0.60, 1.0 - q_ref * [0.032, 0.038, 0.042, 0.030]);
    zh_reg_mult = zh_reg_mult .* (1.0 + q_ref * [0.008, 0.014, 0.018, 0.015]);
    v_abr_s_add = v_abr_s_add - q_ref * 0.018;
    rspr_add    = rspr_add    - q_ref * 0.00045;
end

%% --- BLOCK E: CONSTRUCTIVE SS1 & SS2 PILLARS (C71..C78) + SYNERGY WEDGES 1..4 ---
u71 = eC(71); u72 = eC(72); u74 = eC(74); u75 = eC(75);
u76 = eC(76); u77 = eC(77); u78 = eC(78);

% C71 [SS1 Lane 1]: First-2,000-Days Universal ECE & Farm-to-ECE
if u71 > 0
    G1_mult   = G1_mult   * (1.0 + u71 * 0.720);
    gbar_mult = gbar_mult * max(0.25, 1.0 - u71 * 0.340);
    hosp_mult = hosp_mult * max(0.55, 1.0 - u71 * 0.115);
    coh_add   = coh_add   + u71 * 4.20;
end

% C72 [SS1 Lane 1]: Adolescent Tuakana-Teina, Montessori & FYI Mentoring
if u72 > 0
    G2_mult   = G2_mult   * (1.0 + u72 * 0.420);
    ment_mult = ment_mult * (1.0 + u72 * 0.780);
    adol_mult = adol_mult * max(0.35, 1.0 - u72 * 0.250);
    coh_add   = coh_add   + u72 * 3.10;
end

% ★ WEDGE 1 (Intra-Lane 1: Cunha-Heckman phi_2 = -0.95 Dual-Gate Synergy, C71 x C72)
w1_syn = max(0.0, u71) * max(0.0, u72);
if w1_syn > 0
    G1_mult   = G1_mult   * (1.0 + w1_syn * 0.420);
    G2_mult   = G2_mult   * (1.0 + w1_syn * 0.350);
    ment_mult = ment_mult * (1.0 + w1_syn * 0.600);
    dhc_mult  = dhc_mult  * max(0.55, 1.0 - w1_syn * 0.135);
    hosp_mult = hosp_mult * max(0.50, 1.0 - w1_syn * 0.115);
    coh_add   = coh_add   + w1_syn * 5.40;
end

% C73 [SS1 Lane 2]: 1.5% Commercial/SpeculativLand & 18% Progressive Estate Rebalance + Base Floor
if u73 > 0
    tau_af_add = tau_af_add + u73 * 0.015;
    tau_b_add  = tau_b_add  + u73 * 0.180;
    Q_mult     = Q_mult    .* max(0.60, 1.0 - u73 * [0.020, 0.045, 0.075, 0.105]);
    tgeo_add   = tgeo_add   + u73 * [0.022, 0.020, 0.016, 0.014];
    w_mult     = w_mult    .* (1.0 + u73 * [0.018, 0.016, 0.014, 0.012]);
    debt_add   = debt_add   - u73 * 0.012;
    coh_add    = coh_add    + u73 * 3.20;
end

% C74 [SS1 Lane 2]: Universal Age-20 Youth Capital Grant (E)
if u74 > 0
    yg_span   = max(0.22, get_sched_span(Params_Out, 'YouthGrant_sched', 0.25));
    yg_add    = yg_add    + u74 * 0.72 * yg_span;
    alpI_mult = alpI_mult * (1.0 + u74 * 0.065);
end

% C75 [SS1 Lane 2]: Income x Geography Household Bridge (85% retired in SS2 when C76 & C78 active)
if u75 > 0
    retire_t_share = 0.85 * min(1.0, max(0.0, u76) * max(0.0, u78));
    tgeo_add  = tgeo_add  + u75 * (1.0 - retire_t_share) * [0.042, 0.036, 0.024, 0.018];
    gbar_mult = gbar_mult * max(0.25, 1.0 - u75 * 0.120);
    adol_mult = adol_mult * max(0.40, 1.0 - u75 * 0.080);
    coh_add   = coh_add   + u75 * 2.20;
end

% ★ WEDGE 2 (Intra-Lane 2: 20% Kiyotaki LVR Cliff Clearance & Whanau Anchoring, C73 x C74 [x C75])
w2_syn = max(0.0, u73) * max(0.0, u74) * (1.0 + 0.25 * max(0.0, u75));
if w2_syn > 0
    yg_span     = max(0.22, get_sched_span(Params_Out, 'YouthGrant_sched', 0.25));
    yg_add      = yg_add      + w2_syn * 0.28 * yg_span;
    v_abr_s_add = v_abr_s_add - w2_syn * 0.075;
    coh_add   = coh_add     + w2_syn * 4.80;
end

% C76 [SS1 Lane 3]: Productive z_l -> z_h Firm Tax Shift & Local Food-Hub Procurement
if u76 > 0
    tau_k_add   = tau_k_add   - u76 * 0.038;
    lam_add     = lam_add     + u76 * 0.085;
    zh_reg_mult = zh_reg_mult .* (1.0 + u76 * [0.065, 0.068, 0.062, 0.058]);
    w_mult      = w_mult      .* (1.0 + u76 * [0.028, 0.026, 0.022, 0.020]);
end

% ★ WEDGE 3 (Cross-Stack L1 x L2 x L3: Thriving Talent Pool x Land De-Hoarding x Regional z_h Builders)
st1_hc = 0.5 * (max(0.0, u71) + max(0.0, u72));
st2_sp = 0.5 * (max(0.0, u73) + max(0.0, u74));
w3_syn = st1_hc * st2_sp * max(0.0, u76);
if w3_syn > 0
    zh_reg_mult = zh_reg_mult .* (1.0 + w3_syn * [0.085, 0.082, 0.075, 0.072]);
    v_abr_s_add = v_abr_s_add - w3_syn * 0.110;
    coh_add     = coh_add     + w3_syn * 5.50;
end

% C77 [SS2 Lane 4]: 2050 50/50 Sovereign Debt-Sinking (-36 bps OECD spread) & 1.65x Infrastructure Pool
% Stationary OLG mode gates debt/spread reduction on SS1 fiscal capacity theta_ss1 (preserving ss2_clean_base = 1.0
% while blocking unbacked SS0 + C77 free lunches); DynamicSS2Ledger mode defers spread/debt to realized dDebt(t) < 0.
dyn_ss2_ledger = logical(get_opt(Opts, 'DynamicSS2Ledger', false));
theta_ss1_cap  = min(1.0, (st1_hc + st2_sp + max(0.0, u76)) / 3.0);
ss2_stat_gate  = double(~dyn_ss2_ledger) * theta_ss1_cap;
if u77 > 0
    r_add       = r_add       - u77 * 0.0036 * ss2_stat_gate;
    debt_add    = debt_add    - u77 * 0.028  * ss2_stat_gate;
    rspr_add    = rspr_add    - u77 * 0.0065 * ss2_stat_gate;
    ebar_mult   = ebar_mult   .* max(0.55, 1.0 - u77 * [0.105, 0.095, 0.082, 0.072]);
    zh_reg_mult = zh_reg_mult .* (1.0 + u77 * [0.038, 0.038, 0.040, 0.042]);
end

% C78 [SS2 Lane 4]: -3.75pp PAYE Cut (18.25%) & Super Age-64 Kuia Dividend vs u78 < 0 Super-70 Trap
if u78 > 0
    geo_ret_bonus = 0.0064 * max(0.0, u75) * max(0.0, u76);
    tau_l_add     = tau_l_add   - u78 * (0.0311 + geo_ret_bonus);
    sup_age_add   = sup_age_add - u78 * 1.0;
    G1_mult       = G1_mult     * (1.0 + u78 * 0.120);
    hosp_mult     = hosp_mult   * max(0.55, 1.0 - u78 * 0.055);
    sj_mult       = sj_mult     * ((1.0 + u78 * 0.006) ^ scale_dt);
    coh_add       = coh_add     + u78 * 5.20;
elseif u78 < 0
    q78         = -u78;
    sup_age_add = sup_age_add + q78 * 5.0;
    debt_add    = debt_add    + q78 * 0.012;
    hosp_mult   = hosp_mult   * (1.0 + q78 * 0.185);
    adol_mult   = adol_mult   * (1.0 + q78 * 0.280);
    G1_mult     = G1_mult     * max(0.40, 1.0 - q78 * 0.200);
    coh_add     = coh_add     - q78 * 8.40;
end

% ★ WEDGE 4 (All-4-Coalition Solvency, Replacement TFR & 2nd-Gen Closure)
w4_syn = st1_hc * max(0.0, u76) * 0.5 * (max(0.0, u77) + max(0.0, u78));
if w4_syn > 0
    debt_add    = debt_add    - w4_syn * 0.024 * double(~dyn_ss2_ledger);
    zh_reg_mult = zh_reg_mult .* (1.0 + w4_syn * [0.048, 0.048, 0.044, 0.042]);
    coh_add     = coh_add     + w4_syn * 4.50;
end

%% ========================================================================
%  SINGLE-PASS DOMAIN CLOSURE (ORDER-INVARIT)
%  ========================================================================
Params_Out.Debt_to_GDP_Init         = debt_0 + debt_add;
Params_Out.r                        = max(0.005, r_base_0 + r_add);
Params_Out.super_age                = min(72.0, max(60.0, sup_age_0 + sup_age_add));
Params_Out.Jr                       = 1 + (Params_Out.super_age - 20.0) / Params_Out.dt;
Params_Out.tau_l                    = max(0.05, tau_l_0 + tau_l_add);
Params_Out.tau_k                    = max(0.05, tau_k_0 + tau_k_add);
if abs(tau_af_add) > 1e-12 || isstruct(Params_In.tau_a)
    Params_Out.tau_a = row_to_ptype(repmat(max(0.0, tau_a_0), 1, 4), HH_Names_4);
    for rr = 1:4
        Params_Out.tau_a.(Firm_Names_4{rr}) = max(0.0, tau_af_0 + tau_af_add);
    end
else
    Params_Out.tau_a = max(0.00, tau_a_0);
end
Params_Out.tau_b                    = max(0.00, tau_b_0 + tau_b_add);
Params_Out.Transfer_Geo             = row_to_ptype(max(0.0, tgeo_0 + tgeo_add), HH_Names_4);
Params_Out.lambda_col               = max(1.10, lam_col_0 + lam_add);
Params_Out.V_Abroad_SkillPrem_Shift = v_abr_s_0 + v_abr_s_add;
Params_Out.upsilon_h                = ups_h_0 + ups_h_add;
Params_Out.z_l_subsidy_wedge        = zl_sub_0 + zl_sub_add;
Params_Out.mu_rates_wedge_vec       = max(-0.02, mu_wed_0 + mu_wed_add);
Params_Out.Q_k_vec                  = Q_0 .* Q_mult;
Params_Out.w_k_vec                  = w_0 .* w_mult;
Params_Out.ebar_k_vec               = max(0.004, ebar_0 .* ebar_mult + ebar_add);

sj_new           = sj_ref;
ret_span         = max(1, round(Params_Out.Jr)) : (Params_Out.J - 1);
sj_new(ret_span) = min(0.995, max(0.05, sj_ref(ret_span) .* sj_mult));
Params_Out.sj    = sj_new;

Params_Out.G_ECE_1                  = G1_0   * G1_mult;
Params_Out.G_ECE_2                  = G2_0   * G2_mult;
Params_Out.gbar_ece                 = gbar_0 * gbar_mult;
Params_Out.YouthGrant               = yg_0   * yg_mult + yg_add;
Params_Out.M_mentor                 = ment_0 * ment_mult;
Params_Out.alpha_I                  = alpI_0 * alpI_mult;
Params_Out.delta_hc_mult            = dhc_0  * dhc_mult;
Params_Out.Exit2_Hosp_Mult          = hosp_0 * hosp_mult;
Params_Out.Senescence_Morbid_Add    = max(-0.02, morb_0 + morb_add);
Params_Out.psi_unemp_adol           = adol_0 * adol_mult;

Params_Out.z_f_Rural                = [zf_R_0(1) * zfl_mult(1), zf_R_0(2) * zfh_mult(1)];
Params_Out.z_f_Small                = [zf_S_0(1) * zfl_mult(2), zf_S_0(2) * zfh_mult(2)];
Params_Out.z_f_Large                = [zf_L_0(1) * zfl_mult(3), zf_L_0(2) * zfh_mult(3)];
Params_Out.(zf4_field)              = [zf_A_0(1) * zfl_mult(4), zf_A_0(2) * zfh_mult(4)];

Params_Out.lambda_psy_vec           = min(0.65, max(0.16, lam_psy_0 .* lam_psy_mult));
Params_Out.psi_club_buffer_vec      = club_0   .* club_mult;
Params_Out.Z_h_reg_mult             = zh_reg_0 .* zh_reg_mult;
Params_Out.V_Abroad_Reg_Shift       = v_abr_r_0 + v_abr_r_add;
Params_Out.Cohesion_Shock_Pts       = coh_0 + coh_add;
Params_Out.r_sov_spread             = max(-0.015, rspr_0 + rspr_add);
Params_Out.Offshore_NDC_Drain_BCurr = ndc_dr_0 + ndc_add;
Params_Out.Offshore_NDC_Drain_BNZD  = ndc_dr_0 + ndc_add;
Params_Out.eps_h_energy             = min(0.95, max(0.15, eps_e_0 + eps_e_add));

[Params_Out, BundleMeta, z_grid_Out] = sync_and_diagnose(Params_Out, Regions, BundleMeta, z_grid_Out, false, Catalog, eff_u, Opts);

end

%% ========================================================================
%  SPARSE CODE LOOKUP & DIAL RESOLVER (WITH LEGACY STRUCT ALIAS SUPPORT)
%  ========================================================================
function val = get_eff_by_code(eff_u, c2pos, cn)
if cn >= 1 && cn <= numel(c2pos) && c2pos(cn) > 0
    val = eff_u(c2pos(cn));
else
    val = 0.0;
end
end

function u_vec = apply_struct_dials_with_legacy_aliases(u_vec, Spec, CIDs, c2pos)
for i = 1:numel(CIDs)
    cid = CIDs{i};
    if isfield(Spec, cid) && ~isempty(Spec.(cid))
        u_vec(i) = double(Spec.(cid));
    end
end
% Backward-compatible legacy Commitment_ID struct field mapping:
leg_struct = { ...
    'C01_tenure_tax_neutrality',                   [1]; ...
    'C02_public_rd_and_science_capacity',          [21, 22]; ...
    'C03_core_public_service_workforce',           [2]; ...
    'C04_interisland_rail_ferry_corridor',         [23]; ...
    'C05_acute_hospital_and_clinical_capacity',    [24]; ...
    'C06_early_years_and_care_pay_equity',         [3, 25]; ...
    'C07_tertiary_access_and_adult_upskilling',    [4]; ...
    'C08_smokefree_public_health_excise',          [5]; ...
    'C09_working_age_tax_threshold_relief',        [6]; ...
    'C10_investor_visa_capital_inflow',            [7]; ...
    'C11_accelerated_business_asset_expensing',    [8]; ...
    'C12_educator_real_remuneration_parity',       [9]; ...
    'C13_retirement_match_and_social_rent_buffer', [27, 28]; ...
    'C14_national_water_balance_sheet_stewardship',[10]; ...
    'C15_grassroots_arts_sport_and_civic_commons', [29]; ...
    'C16_paris_ndc_and_clean_energy_transition',   [11, 51]; ...
    'C17_public_network_asset_stewardship',        [30]; ...
    'C18_sovereign_defence_capability_posture',    [33]; ...
    'C21_ss1_first_2000_days_universal_ece',       [71]; ...
    'C22_ss1_adolescent_tuakana_mentoring',        [72]; ...
    'C23_ss1_land_estate_fiscal_rebalance',        [73]; ...
    'C24_ss1_age20_youth_capital_grant',           [74]; ...
    'C25_ss1_income_geography_bridge',             [75]; ...
    'C26_ss1_productive_zh_firm_and_foodhubs',     [76]; ...
    'C27_ss2_sovereign_debt_sinking_and_infra',    [77]; ...
    'C28_ss2_paye_cut_and_super64_kuia_care',      [78]};
for r = 1:size(leg_struct, 1)
    fn = leg_struct{r, 1};
    if isfield(Spec, fn) && ~isempty(Spec.(fn))
        cns = leg_struct{r, 2};
        for cn = cns
            if cn <= numel(c2pos) && c2pos(cn) > 0
                u_vec(c2pos(cn)) = double(Spec.(fn));
            end
        end
    end
end
end

function [u_vec, is_reanchor, lbl] = resolve_dial_vector(Spec, Catalog, Opts)
CIDs        = Catalog.Commitment_IDs;
c2pos       = Catalog.Code_To_Pos;
nC          = numel(CIDs);
u_vec       = zeros(nC, 1);
is_reanchor = false;

if iscell(Spec)
    parts = cell(1, numel(Spec));
    for k = 1:numel(Spec)
        [uk, rk, lk] = resolve_dial_vector(Spec{k}, Catalog, struct());
        u_vec       = u_vec + uk;
        is_reanchor = is_reanchor || rk;
        parts{k}    = lk;
    end
    lbl = strjoin(parts, ' + ');
elseif isstruct(Spec)
    lbl   = 'Custom_Commitment_Vector';
    u_vec = apply_struct_dials_with_legacy_aliases(u_vec, Spec, CIDs, c2pos);
else
    name_in = strtrim(char(Spec));
    if any(name_in == ',') || ~isempty(regexp(name_in, '^[+\-]?[cC]?\d+\s*(\.\.|:)', 'once'))
        u_vec = parse_set_expression(name_in, Catalog);
        lbl   = name_in;
        return;
    end

    b_name = map_alias_to_bundle(name_in, Catalog.Bundles);
    if strcmpi(b_name, 'custom')
        lbl   = 'Custom_Legacy_Opts';
        u_vec = map_legacy_bool_opts(Opts, c2pos, nC);
        return;
    end

    cid_idx = find(strcmpi(CIDs, b_name), 1);
    if ~isempty(cid_idx)
        u_vec(cid_idx) = 1.0;
        lbl = CIDs{cid_idx};
        return;
    end
    tok_c = regexp(b_name, '^([+\-]?)c0*(\d+)$', 'tokens', 'ignorecase', 'once');
    if ~isempty(tok_c)
        sg_str = tok_c{1};
        cn     = str2double(tok_c{2});
        if cn >= 1 && cn <= numel(c2pos) && c2pos(cn) > 0
            pos_i = c2pos(cn);
            if strcmp(sg_str, '-')
                u_vec(pos_i) = -1.0;
            else
                u_vec(pos_i) = +1.0;
            end
            lbl = sprintf('%s%s', sg_str, CIDs{pos_i});
            return;
        end
    end

    if ~isfield(Catalog.Bundles, b_name)
        error('IGWelfare:UnknownPolicyBundle', 'Unknown policy bundle or commitment ID: "%s".', name_in);
    end
    B = Catalog.Bundles.(b_name);
    if isfield(B, 'Label'), lbl = B.Label; else, lbl = b_name; end
    if isfield(B, 'Reanchor_2023') && logical(B.Reanchor_2023)
        is_reanchor = true;
        return;
    end
    u_vec = apply_struct_dials_with_legacy_aliases(u_vec, B, CIDs, c2pos);
end

if isfield(Opts, 'Dials') && isstruct(Opts.Dials)
    u_vec = apply_struct_dials_with_legacy_aliases(u_vec, Opts.Dials, CIDs, c2pos);
end

if isfield(Opts, 'ActiveCodes') && ~isempty(Opts.ActiveCodes)
    keep_mask = ismember(Catalog.Code_Nums, Opts.ActiveCodes(:));
    u_vec(~keep_mask) = 0.0;
    active_tags = regexp(CIDs(keep_mask), '^C\d+', 'match', 'once');
    lbl = sprintf('%s [%s]', lbl, strjoin(active_tags(:)', '+'));
elseif isfield(Opts, 'ActiveIdx') && ~isempty(Opts.ActiveIdx)
    keep_mask = false(nC, 1);
    keep_mask(Opts.ActiveIdx(:)) = true;
    u_vec(~keep_mask) = 0.0;
    active_tags = regexp(CIDs(keep_mask), '^C\d+', 'match', 'once');
    lbl = sprintf('%s [%s]', lbl, strjoin(active_tags(:)', '+'));
end
end

function u_vec = parse_set_expression(expr_str, Catalog)
% Parses explorer-compatible sparse expressions (e.g. 'c01..c29, +c71..c78' or '+c71, +c72')
nC      = numel(Catalog.Commitment_IDs);
c2pos   = Catalog.Code_To_Pos;
posOnly = Catalog.Is_Positive_Only;
u_vec   = zeros(nC, 1);
% Reference 2024-26 shock sign in Convention-2 u_i space (+1 for C06,C07,C08,C33; -1 otherwise)
shock_u = -ones(nC, 1);
for cn_pos = [6, 7, 8, 33]
    if cn_pos <= numel(c2pos) && c2pos(cn_pos) > 0
        shock_u(c2pos(cn_pos)) = +1.0;
    end
end

tokens = regexp(lower(strtrim(expr_str)), '[,;\s]+', 'split');
for k = 1:numel(tokens)
    tok = tokens{k};
    if isempty(tok), continue; end
    has_plus  = (tok(1) == '+');
    has_minus = (tok(1) == '-');
    if has_plus || has_minus
        core = tok(2:end);
    else
        core = tok;
    end
    if any(strcmp(core, {'harv15','harv20','harv25','sched_a','sched_b','sched_c','ss2_15','ss2_20','ss2_25','15y','20y','25y','sustained','permanent','pilot6','pilot','sunset6','boombust','pilot3','sunset3','1term'}))
        continue;
    end
    rng_m = regexp(core, '^c?0*(\d+)(?:\.\.|:|-)c?0*(\d+)$', 'tokens', 'once');
    if ~isempty(rng_m)
        a = str2double(rng_m{1}); b = str2double(rng_m{2});
        for cn = min(a, b):max(a, b)
            if cn >= 1 && cn <= numel(c2pos) && c2pos(cn) > 0
                pi = c2pos(cn);
                if has_plus || (posOnly(pi) && ~has_minus)
                    u_vec(pi) = -shock_u(pi);
                else
                    u_vec(pi) = shock_u(pi);
                end
            end
        end
        continue;
    end
    num_m = regexp(core, '^c?0*(\d+)$', 'tokens', 'once');
    if ~isempty(num_m)
        cn = str2double(num_m{1});
        if cn >= 1 && cn <= numel(c2pos) && c2pos(cn) > 0
            pi = c2pos(cn);
            if has_plus || (posOnly(pi) && ~has_minus)
                u_vec(pi) = -shock_u(pi);
            else
                u_vec(pi) = shock_u(pi);
            end
        end
    end
end
end

function b_name = map_alias_to_bundle(name_in, Bundles)
if isfield(Bundles, name_in)
    b_name = name_in;
    return;
end
low = lower(name_in);
switch low
    case {'reanchor_2023', 'ss0_2023', 'ss0'}
        b_name = 'baseline_2023';
    case {'announced', 'announced_only', 'manifesto'}
        b_name = 'announced_manifesto_11';
    case {'unannounced', 'unannounced_only', 'urgency_shocks'}
        b_name = 'unannounced_urgency_shocks';
    case {'coalition_2026', 'baseline_2026', 'full_2026'}
        b_name = 'baseline_2026_coalition_all';
    case {'road_not_taken', 'inverted_2026', 'what_could_have_been'}
        b_name = 'inverted_2026_road_not_taken';
    case {'austerity_landlord_only', 'retrenchment_only', 'ret10'}
        b_name = 'retrenchment_and_tenure_10';
    case {'pro_growth_only', 'tax_and_capital_relief'}
        b_name = 'tax_visa_expensing_3';
    case {'first_13_shocks', 'coalition_13_shocks', 'full_13_shocks', 'apply_coalition_shocks'}
        b_name = 'combined_13_commitments';
    case {'rates_cap_3_waters'}
        b_name = 'water_stewardship_shift';
    case {'arts_and_civic_cuts'}
        b_name = 'civic_commons_contraction';
    case {'arts_and_civic_investment', 'doc1e_civic'}
        b_name = 'civic_commons_expansion_doc1e';
    case {'all_but_ndc', 'full_15_shocks', 'dom15'}
        b_name = 'domestic_15_bundle';
    case 'ndc'
        b_name = 'ndc_clean_energy_rollback';
    case {'ndc_clean_green', 'cerf_ndc_upgrade'}
        b_name = 'ndc_clean_exergy_upgrade';
    case {'full_16_shocks', 'full16'}
        b_name = 'full_16_commitments';
    case 'wedge1'
        b_name = 'wedge1_dualgate_hc';
    case 'wedge2'
        b_name = 'wedge2_lvr_whanau_spatial';
    case {'ss1', 'ss1_2023'}
        b_name = 'ss1_clean_base';
    case {'ss2', 'ss2_2023', 'compact'}
        b_name = 'ss2_clean_base';
    case {'debtfirst', 'austerity70'}
        b_name = 'solve_debt_first_super70';
    case {'hole_ss1', 'post2024_ss1'}
        b_name = 'hole_2024_plus_ss1';
    case {'hole_ss2', 'post2024_ss2'}
        b_name = 'hole_2024_plus_ss2';
    case {'hole_2026_ss1', 'ss1_2026'}
        b_name = 'hole_2026_plus_ss1';
    case {'inverted_ss1', 'road_not_taken_ss1'}
        b_name = 'inverted_2026_plus_ss1';
    case {'niwa', 'niwa_restructuring', 'earth_telemetry_cuts'}
        b_name = 'niwa_earth_telemetry_restructuring';
    case {'niwa_restore', 'open_earth_telemetry'}
        b_name = 'public_science_telemetry_restore';
    case {'science_triple', 'science_all_cuts'}
        b_name = 'science_triple_kill';
    case {'cycleway_cuts', 'lgwm_repeal', 'active_transport_cuts'}
        b_name = 'wellington_cycleway_active_cuts';
    case {'paneke_poneke', 'wellington_cycleways', 'active_transport', 'cycleways_build'}
        b_name = 'paneke_poneke_active_mobility_build';
    case 'custom'
        b_name = 'custom';
    otherwise
        b_name = name_in;
end
end

function u_vec = map_legacy_bool_opts(Opts, c2pos, nC)
u_vec = zeros(nC, 1);
legacy_map = { ...
    'LandlordTaxBreak',                [1],      -1.0; ...
    'ScienceCallaghanCuts',            [21, 22], -1.0; ...
    'CallaghanAbolition',              [21],     -1.0; ...
    'MarsdenEndeavourCuts',            [22],     -1.0; ...
    'PublicSectorLayoffs',             [2],      -1.0; ...
    'CancelFerriesPorts',              [23],     -1.0; ...
    'DunedinHospitalDelays',           [24],     -1.0; ...
    'CancelPayEquity_OT_ECE',          [3, 25],  -1.0; ...
    'SchoolLunchOutsource',            [26],     -1.0; ...
    'KaingaOraBuildFreeze',            [27],     -1.0; ...
    'TertiaryFeesFreeCut',             [4],      -1.0; ...
    'TobaccoTaxFreeze',                [5],      -1.0; ...
    'IncomeTaxBracketCut',             [6],      +1.0; ...
    'ActiveInvestorVisa',              [7],      +1.0; ...
    'InvestmentBoost20Pct',            [8],      +1.0; ...
    'TeacherKaiakoPaySqueeze',         [9],      -1.0; ...
    'KiwiSaverMatchCut',               [27, 28], -1.0; ...
    'ThreeWatersRatesWedge',           [10],     -1.0; ...
    'ArtsCivicWCCSqueeze',             [29],     -1.0; ...
    'ParisNDCLiabilityAndEVRollback',  [11, 51], -1.0};
for r = 1:size(legacy_map, 1)
    fn  = legacy_map{r, 1};
    cns = legacy_map{r, 2};
    sg  = legacy_map{r, 3};
    if isfield(Opts, fn) && ~isempty(Opts.(fn))
        for cn = cns
            if cn <= numel(c2pos) && c2pos(cn) > 0
                u_vec(c2pos(cn)) = sg * double(Opts.(fn));
            end
        end
    end
end
end

%% ========================================================================
%  CROSS-COMMITMENT COUPLING, LTFM MIGRATION & COHESION DIAGNOSTICS
%  ========================================================================
function [P, Meta, z_grid_Out] = sync_and_diagnose(P, Regions, Meta, z_grid_Out, is_reanchor, Catalog, eff_u, Opts)
if nargin < 8 || isempty(Opts), Opts = struct(); end
HH_Names   = strcat('HH_',   Regions);
Firm_Names = strcat('Firm_', Regions);
dt_val     = get_def(P, 'dt', 3);
scale_dt   = dt_val / 5.0;

w_hh_row = P.Pop_Weights_4(:)' / sum(P.Pop_Weights_4);
w_hh_col = w_hh_row(:);

% Secondary K=16 UN SDG & BODE3 Dual-Ledger Projection + Opt-In Residual VFI Feedback:
attach_sdg    = logical(get_opt(Opts, 'Attach_SDG_Ledger', true));
enable_sdg_fb = logical(get_opt(Opts, 'Enable_SDG_Feedback', get_def(P, 'Enable_SDG_Feedback', false)));
SDG_Led       = [];
if attach_sdg || enable_sdg_fb
    u_sdg_col = double(~is_reanchor) * eff_u(:);
    sdg_opts  = struct('Mode',  'stationary', ...
                       'Label', Meta.Bundle_Label, ...
                       'Lens',  get_opt(Opts, 'SDG_Lens', 'All_Unified_16'));
    SDG_Led   = Project_SDG_Ledger(P, u_sdg_col, sdg_opts);

    if enable_sdg_fb
        P.Enable_SDG_Feedback = true;
        if ~is_reanchor
            ResVFI    = SDG_Led.Residual_For_VFI;
            j_act     = 1:(P.J - 1);
            res_haz_j = ResVFI.sj_LogHaz_Mult_JRT(j_act, :, 1) * w_hh_col;
            sj_sub    = double(P.sj(j_act));
            mort_raw  = max(0.0, 1.0 - sj_sub(:));
            lo_cur    = min(0.001, mort_raw);
            hi_cur    = max(0.950, mort_raw);
            mort_upd  = min(hi_cur, max(lo_cur, max(1e-4, mort_raw) .* res_haz_j));
            no_shft   = (abs(res_haz_j - 1.0) < 1e-15);
            mort_upd(no_shft) = mort_raw(no_shft);
            P.sj(j_act) = reshape(1.0 - mort_upd, size(sj_sub));

            P.sj_reg_mat            = SDG_Led.Full_BODE3.sj_JRT(:, :, 1);
            P.delta_hc_mult         = max(0.45, get_def(P, 'delta_hc_mult', 1.000) * ResVFI.DeltaHC_Mult_Nat_T(1));
            P.delta_hc_reg_mult_vec = ResVFI.DeltaHC_Mult_RT(:, 1)';

            ebar_cur     = get_def(P, 'ebar_k_vec', ptype_to_row(get_def(P, 'ebar_energy', struct()), HH_Names, [0.048, 0.036, 0.022, 0.016]));
            P.ebar_k_vec = max(0.002, ebar_cur + ResVFI.OOP_Drag_Add_RT(:, 1)');
        else
            P.sj_reg_mat            = repmat(double(P.sj(:)), 1, numel(Regions));
            P.delta_hc_reg_mult_vec = ones(1, numel(Regions));
        end
    end
end

% Opt-In 4-Ring Bordered Telescope ([Asset, Time, Nature, Innovation]) Shadow & Tier-2 Feedback:
fb_tele_all = logical(get_opt(Opts, 'Enable_Telescope_Feedback',  get_def(P, 'Enable_Telescope_Feedback',  false)));
fb_time     = logical(get_opt(Opts, 'Enable_Time_Feedback',       get_def(P, 'Enable_Time_Feedback',       fb_tele_all)));
fb_nat      = logical(get_opt(Opts, 'Enable_Nature_Feedback',     get_def(P, 'Enable_Nature_Feedback',     fb_tele_all)));
fb_inn      = logical(get_opt(Opts, 'Enable_Innovation_Feedback', get_def(P, 'Enable_Innovation_Feedback', fb_tele_all)));
any_tele_fb = fb_time || fb_nat || fb_inn;
attach_tele = logical(get_opt(Opts, 'Attach_FourRing_Telescope', false)) || any_tele_fb;
Tele_Out    = [];
if attach_tele
    en_t_ring = logical(get_opt(Opts, 'Enable_Time',       true)) || fb_time;
    en_n_ring = logical(get_opt(Opts, 'Enable_Nature',     true)) || fb_nat;
    en_i_ring = logical(get_opt(Opts, 'Enable_Innovation', true)) || fb_inn;
    u_raw_tel = cellfun(@(c) double(Meta.Raw_Dials.(c)), Catalog.Commitment_IDs(:));
    u_tel_col = double(~is_reanchor) * u_raw_tel;
    tel_opts  = struct('Label', Meta.Bundle_Label, ...
                       'Enable_Time', en_t_ring, 'Enable_Nature', en_n_ring, 'Enable_Innovation', en_i_ring, ...
                       'Enable_Time_Feedback', fb_time, 'Enable_Nature_Feedback', fb_nat, 'Enable_Innovation_Feedback', fb_inn, ...
                       'Enable_NDC', get_opt(Opts, 'Enable_NDC', get_def(P, 'Enable_NDC', false)));
    Tele_Out  = Project_FourRing_Telescope(P, u_tel_col, tel_opts);
    if any_tele_fb && ~is_reanchor
        ActSh = Tele_Out.Active_VFI_Shift;
        P.delta_hc_mult            = max(0.45, get_def(P, 'delta_hc_mult', 1.000) * (ActSh.Time_DeltaHC_Mult_4x1(:)' * w_hh_col));
        P.G_ECE_1                  = get_def(P, 'G_ECE_1', P.G_ece1_sched(1)) * (ActSh.Time_Whanau_Mult_4x1(:)' * w_hh_col);
        ebar_t                     = get_def(P, 'ebar_k_vec', ptype_to_row(get_def(P, 'ebar_energy', struct()), HH_Names, [0.048, 0.036, 0.022, 0.016]));
        P.ebar_k_vec               = max(0.002, ebar_t + ActSh.Nature_Ebar_Add_4x1(:)');
        mu_t                       = get_def(P, 'mu_rates_wedge_vec', [0.0, 0.0, 0.0, 0.0]);
        P.mu_rates_wedge_vec       = max(-0.02, mu_t + ActSh.Nature_Rates_Add_4x1(:)');
        zh_t                       = get_def(P, 'Z_h_reg_mult', [1.0, 1.0, 1.0, 1.0]);
        P.Z_h_reg_mult             = zh_t .* (ActSh.Innov_Zh_Mult_4x1(:)');
        P.V_Abroad_SkillPrem_Shift = get_def(P, 'V_Abroad_SkillPrem_Shift', 0.0) + ActSh.Innov_SkillEmig_Add;
    end
end

if isfield(P, 'Q_reg_base_vec') && ~isempty(P.Q_reg_base_vec)
    Q_base_row = P.Q_reg_base_vec(:)';
else
    Q_base_row = ptype_to_row(get_def(P, 'Q_reg_base', struct()), HH_Names, [1.03, 1.37, 2.00, 3.02]);
end
Q_now_row = get_def(P, 'Q_k_vec', ptype_to_row(get_def(P, 'Q_reg', struct()), HH_Names, Q_base_row));
nu_k      = get_def(P, 'nu_kaiako', 0.350);

P.Kaiako_Deflator_Vec = (Q_base_row ./ Q_now_row) .^ nu_k;
P.Kaiako_Deflator     = row_to_ptype(P.Kaiako_Deflator_Vec, HH_Names);

[P, z_grid_Out] = sync_regional_ptypes(P, Regions, HH_Names, Firm_Names, Q_base_row, Q_now_row, scale_dt, z_grid_Out, is_reanchor);

g1_sched0  = P.G_ece1_sched(1);
ygr_sched0 = P.YouthGrant_sched(1);

G1_eff_row = ptype_to_row(P.G_ECE_1_eff,  HH_Names, repmat(g1_sched0, 1, 4));
Q_reg_row  = ptype_to_row(P.Q_reg,        HH_Names, Q_base_row);
v_abr_row  = ptype_to_row(P.V_Abroad_Add, HH_Names, zeros(1, 4));
zh_now_row = cellfun(@(f) P.z_f_grid.(f)(2), Firm_Names);
zh_ref_row = get_def(P, 'zh_ref_base_row', [1.15, 1.28, 1.50, 1.75]);

tau_l_ref   = get_def(P, 'tau_l_base_anchor', 0.220);
tau_k_ref   = get_def(P, 'tau_k_base_anchor', 0.250);
tau_l_now   = get_def(P, 'tau_l', tau_l_ref);
tau_k_now   = get_def(P, 'tau_k', tau_k_ref);
v_abroad_sc = get_def(P, 'V_Abroad_SkillPrem_Shift', 0.0);
y_grant     = get_def(P, 'YouthGrant', ygr_sched0);
coh_direct  = get_def(P, 'Cohesion_Shock_Pts', 0.0);

d_Strug_row = max(-0.205, -0.38 * (G1_eff_row - g1_sched0) ...
    + 0.045 * (Q_reg_row - Q_base_row) ...
    + 0.15  * (tau_l_now - tau_l_ref));

d_Emig_row  = max(-0.050,  0.32  * (v_abroad_sc + v_abr_row) ...
    + 0.042 * (Q_reg_row  - Q_base_row) ...
    - 0.45  * (y_grant    - ygr_sched0) ...
    + 0.35  * (tau_l_now  - tau_l_ref) ...
    + 0.18  * (tau_k_now  - tau_k_ref) ...
    - 0.06  * (zh_now_row - zh_ref_row));
d_Churn_row = max(0.0, 0.65 * d_Emig_row);

base_strug_row = 0.01 * get_def(P, 'base_struggle_vec', [19.8, 18.2, 15.6, 14.3]);
if isfield(P, 'u_target_4x5') && isequal(size(P.u_target_4x5), [4, 5])
    exp_u         = exp(P.u_target_4x5);
    base_emig_row = (exp_u(:, 5) ./ sum(exp_u, 2))';
else
    base_emig_row = [0.018, 0.091, 0.234, 0.070];
end
base_emig_nat = base_emig_row * w_hh_col;

civic_norm_row = [0.75, 0.85, 2.10, 1.35] / ([0.75, 0.85, 2.10, 1.35] * w_hh_col);
St_reg_row     = 100.0 - 125.0 * d_Strug_row - 160.0 * d_Emig_row - 85.0 * d_Churn_row + coh_direct * civic_norm_row;

strug_bounded_row            = max(0.005, base_strug_row + d_Strug_row);
emig_bounded_row             = max(0.005, base_emig_row  + d_Emig_row);
Meta.Struggling_By_PType     = row_to_ptype(strug_bounded_row, HH_Names);
Meta.Emig_By_PType           = row_to_ptype(emig_bounded_row,  HH_Names);
Meta.Cohesion_St_By_PType    = row_to_ptype(St_reg_row,        HH_Names);
Meta.Frac_Struggling_Imputed = strug_bounded_row * w_hh_col;
Meta.Emig_Nat_Imputed        = emig_bounded_row  * w_hh_col;
Meta.Social_Cohesion_St      = St_reg_row * w_hh_col;
Meta.TI_Social_Credit_CPI    = min(100.0, 81.0 + 0.423 * (Meta.Social_Cohesion_St - 100.0));

% LTFM Net Migration (+/- %) Diagnostic (Treasury AN 26/01 LTFM 30.5k/yr NZ; Stats FI 31.2k/yr FI):
is_fi_prof        = strncmpi(get_def(P, 'Profile_ID', 'NZ_Dunedin1972'), 'FI_', 3);
ltfm_net_mig_k    = get_def(P, 'LTFM_Net_Mig_Base_k', 30.5 + 0.7 * double(is_fi_prof));
mobile_stock_k    = get_def(P, 'Mobile_Labor_Pool_k', 420.0 - 30.0 * double(is_fi_prof));
u07_visa          = get_eff_by_code(eff_u, Catalog.Code_To_Pos, 7);
d_emig_nat        = Meta.Emig_Nat_Imputed - base_emig_nat;
d_skilled_flow_k  = -mobile_stock_k * d_emig_nat;
d_visa_inflow_k   = double(~is_reanchor) * (1.20 * u07_visa);
Meta.Net_Skilled_Citizen_Flow_k = d_skilled_flow_k;
Meta.LTFM_Net_Mig_Base_k        = ltfm_net_mig_k;
Meta.Net_Mig_Delta_k            = d_skilled_flow_k + d_visa_inflow_k;
Meta.Net_Mig_Pct_vs_LTFM        = 100.0 * (Meta.Net_Mig_Delta_k / max(1.0, ltfm_net_mig_k));

if attach_sdg && ~isempty(SDG_Led)
    Meta.SDG_Feedback_Enabled       = enable_sdg_fb;
    Meta.SDG_Ledger                 = SDG_Led;
    Meta.BODE3_Fiscal_Save_BCurr_Yr = SDG_Led.Full_BODE3.Fiscal_Save_Nat_T(end);
    Meta.BODE3_LifeExp20_Delta_Yrs  = SDG_Led.Full_BODE3.LifeExp20_Delta_Nat_T(end);
    Meta.SDG_Potential_Phi          = SDG_Led.Dreze_Stern.Potential_Phi_T(end);
    Meta.SDG_Topkis_Fiscal_Wedge_Yr = SDG_Led.Topkis_Fiscal_Wedge_BCurr_Yr(end);
end
if ~isempty(Tele_Out)
    Meta.FourRing_Telescope         = Tele_Out;
    Meta.Telescope_Feedback_Enabled = any_tele_fb;
end
end

function [P, z_grid_Out] = sync_regional_ptypes(P, Regions, HH_Names, Firm_Names, Q_base_row, Q_vec, scale_dt, z_grid_Out, is_reanchor)
w_direct_vec = get_def(P, 'w_k_vec',            ptype_to_row(get_def(P, 'w_reg',       struct()), HH_Names, [0.85, 0.93, 1.05, 1.18]));
ebar_vec     = get_def(P, 'ebar_k_vec',         ptype_to_row(get_def(P, 'ebar_energy', struct()), HH_Names, [0.048, 0.036, 0.022, 0.016]));
mu_base      = get_def(P, 'mu_maint_base',      0.0400);
mu_wedge_vec = get_def(P, 'mu_rates_wedge_vec', [0.0, 0.0, 0.0, 0.0]);
k_defl       = get_def(P, 'Kaiako_Deflator_Vec',[1, 1, 1, 1]);
G1_base      = get_def(P, 'G_ECE_1',            P.G_ece1_sched(1));
G2_base      = get_def(P, 'G_ECE_2',            P.G_ece2_sched(1));
zh_reg_mult  = get_def(P, 'Z_h_reg_mult',       [1, 1, 1, 1]);
v_abr_vec    = get_def(P, 'V_Abroad_Reg_Shift', [0, 0, 0, 0]);
lam_psy_vec  = get_def(P, 'lambda_psy_vec',     [0.38, 0.38, 0.38, 0.38]);
club_vec     = get_def(P, 'psi_club_buffer_vec',[1, 1, 1, 1]);

def_zf_mat    = [0.70, 0.75, 0.83, 0.90; 1.15, 1.28, 1.50, 1.75];
zh_ref_vec    = get_def(P, 'zh_ref_base_row', [1.15, 1.28, 1.50, 1.75]);
tau_k_ref     = get_def(P, 'tau_k_base_anchor', 0.250);
tau_k_delta   = get_def(P, 'tau_k', tau_k_ref)  - tau_k_ref;
lam_col_delta = get_def(P, 'lambda_col', 1.800) - 1.800;
r_spread_ann  = get_def(P, 'r_sov_spread', 0.0);
w_ge_vec      = w_direct_vec;

for k = 1:numel(Regions)
    zf_field = ['z_f_', Regions{k}];
    firm_tp  = Firm_Names{k};
    if isfield(P, zf_field) && numel(P.(zf_field)) >= 2
        zf_pair = P.(zf_field)(:);
    elseif isfield(P, 'z_f_grid') && isfield(P.z_f_grid, firm_tp)
        zf_pair = P.z_f_grid.(firm_tp)(:);
    else
        zf_pair = def_zf_mat(:, k);
    end
    zf_pair(2)           = zf_pair(2) * zh_reg_mult(k);
    P.z_f_grid.(firm_tp) = zf_pair;
    if isstruct(z_grid_Out)
        z_grid_Out.(firm_tp) = zf_pair;
    end
    if ~is_reanchor
        d_ln_zh     = (zf_pair(2) - zh_ref_vec(k)) / zh_ref_vec(k);
        ge_cap_lift = -0.28 * tau_k_delta + 0.08 * lam_col_delta - 1.20 * r_spread_ann;
        ge_tfp_lift = 0.45 * d_ln_zh;
        w_ge_vec(k) = w_direct_vec(k) * (1.0 + ge_cap_lift + ge_tfp_lift);
    end
end

P.Q_reg_base      = row_to_ptype(Q_base_row,             HH_Names);
P.Q_reg           = row_to_ptype(Q_vec,                  HH_Names);
P.w_reg           = row_to_ptype(w_ge_vec,               HH_Names, Firm_Names);
P.ebar_energy     = row_to_ptype(ebar_vec,               HH_Names);
P.mu_maint        = row_to_ptype(mu_base + mu_wedge_vec, HH_Names);
P.upsilon_h_reg   = row_to_ptype(repmat(get_def(P, 'upsilon_h', 0.0095), 1, numel(Regions)), HH_Names);
P.gbar_ece        = get_def(P, 'gbar_ece', 0.020);
P.gbar_ECE        = P.gbar_ece;

P.G_ece_stage1    = row_to_ptype(repmat(G1_base, 1, numel(Regions)), HH_Names);
P.G_ece_stage2    = row_to_ptype(repmat(G2_base, 1, numel(Regions)), HH_Names);
P.G_ece           = P.G_ece_stage1;
P.G_ECE_1_eff     = row_to_ptype(G1_base * k_defl, HH_Names);
P.G_ECE_2_eff     = row_to_ptype(G2_base * k_defl, HH_Names);

P.V_Abroad_Add    = row_to_ptype(v_abr_vec,   HH_Names);
P.lambda_psy      = row_to_ptype(lam_psy_vec, HH_Names);
P.psi_club_buffer = row_to_ptype(club_vec,    HH_Names);

hc_mult    = get_def(P, 'delta_hc_mult', 1.000);
P.delta_hc = 1 - (1 - min(0.45, 0.087 * hc_mult)) ^ scale_dt;

super_age_eff = get_def(P, 'super_age', 20 + (P.Jr - 1) * P.dt);
if super_age_eff >= 65.0
    elder_time_mult = exp(-P.eta_elder_whanau * (super_age_eff - 65.0));
else
    elder_time_mult = 1.0 + 0.16 * (P.eta_elder_whanau / max(0.01, 0.085)) * tanh((65.0 - super_age_eff) / 1.8);
end
for k = 1:numel(Regions)
    hh_tp           = HH_Names{k};
    psup_ref_b      = get_def(P, 'p_super_whanau_ref', 0.18);
    elder_home_mult = min(1.15, max(0.50, (P.p_super / psup_ref_b) * ((Q_base_row(k) / Q_vec(k)) ^ 0.35)));
    club_mult       = 1.0;
    if ~is_reanchor
        club_mult = club_vec(k);
    end
    P.K_whanau.(hh_tp) = P.K_whanau_base.(hh_tp) * elder_time_mult * elder_home_mult * club_mult;
end
end

function val = get_opt(S, fname, defval)
if isstruct(S) && isfield(S, fname) && ~isempty(S.(fname))
    val = S.(fname);
else
    val = defval;
end
end

function val = get_def(S, fname, defval)
if isstruct(S) && isfield(S, fname) && ~isempty(S.(fname))
    val = S.(fname);
else
    val = defval;
end
end

function row_vec = ptype_to_row(S, FieldNames, def_row)
if isstruct(S) && all(isfield(S, FieldNames))
    row_vec = cellfun(@(f) S.(f), FieldNames);
    row_vec = row_vec(:)';
else
    row_vec = def_row(:)';
end
end

function S = row_to_ptype(row_vec, PrimaryNames, SecondaryNames)
S = cell2struct(num2cell(row_vec(:)'), PrimaryNames, 2);
if nargin >= 3 && ~isempty(SecondaryNames)
    for k = 1:numel(SecondaryNames)
        S.(SecondaryNames{k}) = row_vec(k);
    end
end
end

function v = scalar_or_ptype_val(x, fld, def_v)
if isstruct(x)
    if isfield(x, fld), v = double(x.(fld)); else, v = def_v; end
elseif ~isempty(x)
    v = double(x(1));
else
    v = def_v;
end
end

function sp = get_sched_span(P, fld, def_sp)
if isfield(P, fld) && numel(P.(fld)) >= 2
    sp = max(0.0, double(P.(fld)(2) - P.(fld)(1)));
else
    sp = def_sp;
end
end
