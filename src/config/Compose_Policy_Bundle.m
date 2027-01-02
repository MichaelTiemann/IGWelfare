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
    is_core13 = (Catalog.Code_Nums >= 1) & (Catalog.Code_Nums <= 20);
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

N_reg_cpb    = numel(Regions);
HH_Names_4   = strcat('HH_',   Regions);
Firm_Names_4 = strcat('Firm_', Regions);
is_nz_prof   = strncmpi(get_def(Params_Out, 'Profile_ID', 'NZ_Dunedin1972'), 'NZ_', 3);
def_Q_row    = proj_1x4_to_nreg([1.03, 1.37, 2.00, 3.02], N_reg_cpb);
def_w_row    = proj_1x4_to_nreg([0.85, 0.93, 1.05, 1.18], N_reg_cpb);
def_e_row    = proj_1x4_to_nreg([0.048, 0.036, 0.022, 0.016], N_reg_cpb);
def_zf_mat_n = [proj_1x4_to_nreg([0.70, 0.75, 0.83, 0.90], N_reg_cpb); ...
                proj_1x4_to_nreg([1.15, 1.28, 1.50, 1.75], N_reg_cpb)];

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
        Params_Out.mu_rates_wedge_vec       = zeros(1, N_reg_cpb);
        if N_reg_cpb == 4
            Params_Out.Q_k_vec        = [1.03, 1.37, 2.00, 3.02];
            Params_Out.Q_reg_base_vec = [1.03, 1.37, 2.00, 3.02];
            Params_Out.w_k_vec        = [0.85, 0.93, 1.05, 1.18];
            Params_Out.ebar_k_vec     = [0.048, 0.036, 0.022, 0.016];
        else
            Q_prof_nz                 = ptype_to_row(get_def(Params_Out, 'Q_reg_base', get_def(Params_Out, 'Q_reg', struct())), HH_Names_4, def_Q_row);
            w_prof_nz                 = ptype_to_row(get_def(Params_Out, 'w_reg_base', get_def(Params_Out, 'w_reg', struct())), HH_Names_4, def_w_row);
            e_prof_nz                 = ptype_to_row(get_def(Params_Out, 'ebar_energy', struct()), HH_Names_4, def_e_row);
            Params_Out.Q_k_vec        = Q_prof_nz;
            Params_Out.Q_reg_base_vec = Q_prof_nz;
            Params_Out.w_k_vec        = w_prof_nz;
            Params_Out.ebar_k_vec     = e_prof_nz;
        end
        Params_Out.sj_base                  = Params_Out.sj;

        Params_Out.G_ECE_1                  = 0.045;
        Params_Out.G_ECE_2                  = 0.065;
        Params_Out.gbar_ece                 = 0.020;
        Params_Out.YouthGrant               = 0.030;
        Params_Out.M_mentor                 = 0.150;
        Params_Out.nu_kaiako                = 0.350;
        Params_Out.alpha_I                  = 0.090;
        Params_Out.delta_hc_mult            = 1.000;

        for r_i = 1:N_reg_cpb
            fn_z = ['z_f_', Regions{r_i}];
            if N_reg_cpb ~= 4 && isfield(Params_Out, 'z_firm_low_vec') && numel(Params_Out.z_firm_low_vec) == N_reg_cpb
                Params_Out.(fn_z) = [Params_Out.z_firm_low_vec(r_i), Params_Out.z_firm_high_vec(r_i)];
            else
                Params_Out.(fn_z) = def_zf_mat_n(:, r_i)';
            end
        end
        if N_reg_cpb ~= 4
            Params_Out.zh_ref_base_row = cellfun(@(r) Params_Out.(['z_f_', r])(2), Regions);
        end
    else
        Q_prof_row = ptype_to_row(get_def(Params_Out, 'Q_reg',       struct()), HH_Names_4, def_Q_row);
        w_prof_row = ptype_to_row(get_def(Params_Out, 'w_reg',       struct()), HH_Names_4, def_w_row);
        e_prof_row = ptype_to_row(get_def(Params_Out, 'ebar_energy', struct()), HH_Names_4, def_e_row);
        Params_Out.V_Abroad_SkillPrem_Shift = 0.000;
        Params_Out.mu_rates_wedge_vec       = zeros(1, N_reg_cpb);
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
        for r_i = 1:N_reg_cpb
            fn_z = ['z_f_', Regions{r_i}];
            ft_z = Firm_Names_4{r_i};
            if isfield(Params_Out, 'z_f_grid') && isfield(Params_Out.z_f_grid, ft_z)
                Params_Out.(fn_z) = Params_Out.z_f_grid.(ft_z)(:)';
            elseif isfield(Params_Out, 'z_firm_low_vec') && numel(Params_Out.z_firm_low_vec) == N_reg_cpb
                Params_Out.(fn_z) = [Params_Out.z_firm_low_vec(r_i), Params_Out.z_firm_high_vec(r_i)];
            else
                Params_Out.(fn_z) = def_zf_mat_n(:, r_i)';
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
tgeo_0    = ptype_to_row(get_def(Params_Out, 'Transfer_Geo', struct()), HH_Names_4, zeros(1, N_reg_cpb));
lam_col_0 = get_def(Params_Out, 'lambda_col',               1.800);
v_abr_s_0 = get_def(Params_Out, 'V_Abroad_SkillPrem_Shift', 0.000);
ups_h_0   = get_def(Params_Out, 'upsilon_h',                0.0095);
zl_sub_0  = get_def(Params_Out, 'z_l_subsidy_wedge',        0.000);
Q_0       = proj_1x4_to_nreg(get_def(Params_Out, 'Q_k_vec',                  ptype_to_row(get_def(Params_Out, 'Q_reg', struct()), HH_Names_4, def_Q_row)), N_reg_cpb);
w_0       = proj_1x4_to_nreg(get_def(Params_Out, 'w_k_vec',                  ptype_to_row(get_def(Params_Out, 'w_reg', struct()), HH_Names_4, def_w_row)), N_reg_cpb);
ebar_0    = proj_1x4_to_nreg(get_def(Params_Out, 'ebar_k_vec',               ptype_to_row(get_def(Params_Out, 'ebar_energy', struct()), HH_Names_4, def_e_row)), N_reg_cpb);
mu_wed_0  = proj_1x4_to_nreg(get_def(Params_Out, 'mu_rates_wedge_vec',       zeros(1, N_reg_cpb)), N_reg_cpb);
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
lam_psy_0 = proj_1x4_to_nreg(get_def(Params_Out, 'lambda_psy_vec',     0.38 * ones(1, N_reg_cpb)), N_reg_cpb);
club_0    = proj_1x4_to_nreg(get_def(Params_Out, 'psi_club_buffer_vec', ones(1, N_reg_cpb)),       N_reg_cpb);
zh_reg_0  = proj_1x4_to_nreg(get_def(Params_Out, 'Z_h_reg_mult',        ones(1, N_reg_cpb)),       N_reg_cpb);
v_abr_r_0 = proj_1x4_to_nreg(get_def(Params_Out, 'V_Abroad_Reg_Shift',  zeros(1, N_reg_cpb)),      N_reg_cpb);
coh_0     = get_def(Params_Out, 'Cohesion_Shock_Pts',       0.000);
rspr_0    = get_def(Params_Out, 'r_sov_spread',             0.000);
ndc_dr_0  = get_def(Params_Out, 'Offshore_NDC_Drain_BCurr', get_def(Params_Out, 'Offshore_NDC_Drain_BNZD', 0.000));
eps_e_0   = get_def(Params_Out, 'eps_h_energy',             0.350);

zf_0_mat  = zeros(2, N_reg_cpb);
zfg_in    = get_def(Params_Out, 'z_f_grid', struct());
for r_i = 1:N_reg_cpb
    fn_z = ['z_f_', Regions{r_i}];
    if isfield(Params_Out, fn_z) && numel(Params_Out.(fn_z)) >= 2
        zf_0_mat(:, r_i) = Params_Out.(fn_z)(1:2);
    elseif isstruct(zfg_in) && isfield(zfg_in, Firm_Names_4{r_i}) && numel(zfg_in.(Firm_Names_4{r_i})) >= 2
        zf_0_mat(:, r_i) = zfg_in.(Firm_Names_4{r_i})(1:2);
    elseif isfield(Params_Out, 'z_firm_low_vec') && numel(Params_Out.z_firm_low_vec) == N_reg_cpb
        zf_0_mat(:, r_i) = [Params_Out.z_firm_low_vec(r_i); Params_Out.z_firm_high_vec(r_i)];
    else
        zf_0_mat(:, r_i) = def_zf_mat_n(:, r_i);
    end
end
if ~isfield(Params_Out, 'zh_ref_base_row') || numel(Params_Out.zh_ref_base_row) ~= N_reg_cpb
    Params_Out.zh_ref_base_row = zf_0_mat(2, :);
end

debt_add   = 0.0; tau_l_add  = 0.0; tau_k_add  = 0.0; tau_af_add = 0.0; tau_b_add = 0.0;
r_add      = 0.0; sup_age_add= 0.0; yg_add     = 0.0;
tgeo_add   = zeros(1, N_reg_cpb);
lam_add    = 0.0; v_abr_s_add= 0.0; ups_h_add  = 0.0; zl_sub_add = 0.0;
morb_add   = 0.0; coh_add    = 0.0; rspr_add   = 0.0; ndc_add    = 0.0; eps_e_add = 0.0;
mu_wed_add = zeros(1, N_reg_cpb);
ebar_add   = zeros(1, N_reg_cpb);
v_abr_r_add= zeros(1, N_reg_cpb);

Q_mult       = ones(1, N_reg_cpb);
w_mult       = ones(1, N_reg_cpb);
ebar_mult    = ones(1, N_reg_cpb);
zfl_mult     = ones(1, N_reg_cpb);
zfh_mult     = ones(1, N_reg_cpb);
zh_reg_mult  = ones(1, N_reg_cpb);
lam_psy_mult = ones(1, N_reg_cpb);
club_mult    = ones(1, N_reg_cpb);

G1_mult   = 1.0; G2_mult   = 1.0; gbar_mult = 1.0; yg_mult   = 1.0;
ment_mult = 1.0; alpI_mult = 1.0; dhc_mult  = 1.0; hosp_mult = 1.0;
adol_mult = 1.0; sj_mult   = 1.0;

% Catalog-driven baseline skilled & metro migration elasticity vector product (zero magic numbers):
% Excludes C71..C90 pillars (handled in explicit SS1/SS2 Topkis wedges below) and C29 (two-sided regional weights)
GP = Catalog.Gate_Params;
CI = Catalog.Channel_Impacts;
non_compact_mask = ~((Catalog.Code_Nums >= 71) & (Catalog.Code_Nums <= 90));
c29_mask         = (Catalog.Code_Nums == 29);
v_abr_s_add = v_abr_s_add - sum(eff_u(non_compact_mask) .* Catalog.Skill_Emig_Elast(non_compact_mask));
metro_wt_n  = proj_1x4_to_nreg([GP.Metro_Emig_Wt_Rural, GP.Metro_Emig_Wt_Small, GP.Metro_Emig_Wt_Large, GP.Metro_Emig_Wt_Primate], N_reg_cpb);
v_abr_r_add = v_abr_r_add - sum(eff_u(non_compact_mask & ~c29_mask) .* Catalog.Metro_Emig_Elast(non_compact_mask & ~c29_mask)) * metro_wt_n;

%% --- TABLE-DRIVEN CHANNEL & TOPKIS WEDGE OPERATOR EVALUATION (ZERO MAGIC NUMBERS) ---
% All linear/piecewise elasticities for C01..C78, bordered C33, and Topkis wedges W1..W4
% are loaded from profiles/<Profile_ID>/policies/commitment_channel_impacts.csv
% and commitment_gate_params.csv via Load_Commitment_Catalog.
u06 = eC(6);  u11 = eC(11); u24 = eC(24); u29 = eC(29);
u30 = eC(30); u31 = eC(31); u32 = eC(32); u33 = eC(33); u51 = eC(51);
u71 = eC(71); u72 = eC(72); u73 = eC(73); u74 = eC(74);
u75 = eC(75); u76 = eC(76); u77 = eC(77); u78 = eC(78);

% Diagnostic & downstream metadata flags preserved identically on Params_Out:
if u29 < 0
    Params_Out.Civic_Hysteresis_Mult = 1.08;
elseif u29 > 0
    Params_Out.Civic_Commitment_Scale = u29;
    Params_Out.Enable_Arts_Civic      = true;
end
if abs(u30) > 0, Params_Out.Asset_Stewardship_Dial         = u30; end
if abs(u31) > 0, Params_Out.Public_Science_Telemetry_Dial  = u31; end
if abs(u32) > 0, Params_Out.Active_Transport_Cycleway_Dial = u32; end

clean_exergy_scale = max(0.0, 0.5 * max(0.0, u11) + 0.5 * max(0.0, u51));
if u51 > 0
    Params_Out.Clean_Exergy_Scale = clean_exergy_scale;
end
if u33 > 0
    Params_Out.Defence_Posture_Dial = u33;
    Params_Out.Defence_PctGDP       = 0.012 + u33 * 0.018;
elseif u33 < 0
    Params_Out.Defence_Posture_Dial = u33;
    Params_Out.Defence_PctGDP       = 0.012;
end

% Source vector [1..90 = C01..C90; 91..94 = Topkis wedges W1..W4; >=101 = K/E/A/I commitments]
max_src = max([94; Catalog.Code_Nums(:); CI.Source_Code(:)]);
src_94  = zeros(max_src, 1);
for idx_c = 1:numel(Catalog.Code_Nums)
    cn_i = Catalog.Code_Nums(idx_c);
    if cn_i >= 1 && (cn_i <= 90 || cn_i >= 101)
        src_94(cn_i) = eff_u(idx_c);
    end
end
st1_hc = 0.5 * (max(0.0, u71) + max(0.0, u72));
st2_sp = 0.5 * (max(0.0, u73) + max(0.0, u74));
src_94(91) = max(0.0, u71) * max(0.0, u72);
src_94(92) = max(0.0, u73) * max(0.0, u74) * (1.0 + GP.W2_C75_Boost_Coeff * max(0.0, u75));
src_94(93) = st1_hc * st2_sp * max(0.0, u76);
src_94(94) = st1_hc * max(0.0, u76) * 0.5 * (max(0.0, u77) + max(0.0, u78));

% Cross-commitment gate vector [1..13 matching CI.Gate_Vocab]
c06_tax_persist = 1.0 - double(u06 > 0) * GP.C06_C73_TaxPersist_Offset * min(1.0, max(0.0, u73));
enable_ndc_c51  = logical(get_opt(Opts, 'Enable_NDC', get_def(Params_Out, 'Enable_NDC', false)));
if enable_ndc_c51
    ndc_mode = lower(strtrim(char(get_opt(Opts, 'NDC_Settlement_Mode', 'hybrid'))));
    w_pay    = double(strcmp(ndc_mode, 'offshore_pay')) + 0.5 * double(strcmp(ndc_mode, 'hybrid'));
    w_def    = double(strcmp(ndc_mode, 'default_fta_penalty')) + 0.5 * double(strcmp(ndc_mode, 'hybrid'));
else
    w_pay = 0.0; w_def = 0.0;
end
dyn_ss2_ledger = logical(get_opt(Opts, 'DynamicSS2Ledger', false));
theta_ss1_cap  = min(1.0, (st1_hc + st2_sp + max(0.0, u76)) / 3.0);
ss2_stat_gate  = double(~dyn_ss2_ledger) * theta_ss1_cap;
retire_t_share = GP.C75_SS2_GeoRetire_Share * min(1.0, max(0.0, u76) * max(0.0, u78));
def_tax_gate   = 1.0;
if u33 > 0
    def_tax_gate = (u33 * 0.0175 - GP.C33_CleanExergy_Tax_Offset * clean_exergy_scale) / (u33 * 0.0175);
end

gate_13 = [ ...
    1.0; ...                                                                   %  1: none
    c06_tax_persist; ...                                                       %  2: c06_persist
    GP.C06_SunkDebt_BaseShare + (1.0 - GP.C06_SunkDebt_BaseShare) * c06_tax_persist; ... %  3: c06_debt
    w_pay; ...                                                                 %  4: ndc_pay
    w_def; ...                                                                 %  5: ndc_def
    1.0; ...                                                                   %  6: w1_scale (1.0 in structural VFI)
    1.0 - retire_t_share; ...                                                  %  7: c75_retire
    ss2_stat_gate; ...                                                         %  8: ss2_stat_gate
    double(~dyn_ss2_ledger); ...                                               %  9: no_dyn_ss2
    1.0; ...                                                                   % 10: kuia_scale
    (0.0311 + GP.C78_GeoRetire_PAYE_Bonus * max(0.0, u75) * max(0.0, u76)) / 0.0311; ... % 11: c78_georet
    max(0.0, 1.0 - GP.C33_CleanExergy_FX_Shield * clean_exergy_scale); ...     % 12: def_fx_pos
    def_tax_gate];                                                             % 13: def_tax_pos

% Evaluate all VFI-scoped rows in commitment_channel_impacts.csv
sc_acc  = [zeros(1, 10), ones(1, 9), 0.0, 1.0, zeros(1, 6)]; % Channels 1..27 (11..19 & 21 mult; 20 morb_add = 0)
vec_acc = [zeros(1, N_reg_cpb); ones(3, N_reg_cpb); zeros(2, N_reg_cpb); ones(3, N_reg_cpb); zeros(1, N_reg_cpb); ones(2, N_reg_cpb); zeros(1, N_reg_cpb)]; % Channels 28..40 (13 x N_reg)

en_edu_wedge_cpb = logical(get_opt(Opts, 'Enable_Educator_Supply_Wedge', get_def(Params_Out, 'Enable_Educator_Supply_Wedge', false)));
vfi_rows = find(CI.Is_VFI);
for k_r = 1:numel(vfi_rows)
    r  = vfi_rows(k_r);
    if en_edu_wedge_cpb && CI.Source_Code(r) == 9 && (CI.Channel_ID(r) == 12 || CI.Channel_ID(r) == 13)
        continue;
    end
    u  = src_94(CI.Source_Code(r));
    sb = CI.Sign_Code(r);
    if sb == 0
        if abs(u) == 0.0, continue; end
        act = u;
    elseif sb > 0
        if u <= 0.0, continue; end
        act = u;
    else
        if u >= 0.0, continue; end
        act = -u;
    end
    eff_act = act * gate_13(CI.Gate_ID(r));
    cid     = CI.Channel_ID(r);
    op      = CI.Op_Code(r);
    fl      = CI.Floor(r);
    c4      = CI.Coefs_4(r, :);

    if cid <= 27
        c0 = c4(1);
        if op == 1
            sc_acc(cid) = sc_acc(cid) + eff_act * c0;
        elseif op == 2
            fac = 1.0 + eff_act * c0;
            if isfinite(fl), fac = max(fl, fac); end
            sc_acc(cid) = sc_acc(cid) * fac;
        else
            fac = 1.0 + eff_act * c0;
            if isfinite(fl), fac = max(fl, fac); end
            sc_acc(cid) = sc_acc(cid) * (fac ^ scale_dt);
        end
    else
        vid = cid - 27;
        c_n = proj_1x4_to_nreg(c4, N_reg_cpb);
        if op == 1
            vec_acc(vid, :) = vec_acc(vid, :) + eff_act * c_n;
        else
            fac4 = 1.0 + eff_act * c_n;
            if isfinite(fl), fac4 = max(fl, fac4); end
            vec_acc(vid, :) = vec_acc(vid, :) .* fac4;
        end
    end
end

% Unpack canonical accumulators
debt_add    = debt_add    + sc_acc(1);
tau_l_add   = tau_l_add   + sc_acc(2);
tau_k_add   = tau_k_add   + sc_acc(3);
lam_add     = lam_add     + sc_acc(4);
v_abr_s_add = v_abr_s_add + sc_acc(5);
ups_h_add   = ups_h_add   + sc_acc(6);
coh_add     = coh_add     + sc_acc(7);
rspr_add    = rspr_add    + sc_acc(8);
ndc_add     = ndc_add     + sc_acc(9);
eps_e_add   = eps_e_add   + sc_acc(10);
sj_mult     = sj_mult     * sc_acc(11);
G1_mult     = G1_mult     * sc_acc(12);
G2_mult     = G2_mult     * sc_acc(13);
gbar_mult   = gbar_mult   * sc_acc(14);
yg_mult     = yg_mult     * sc_acc(15);
ment_mult   = ment_mult   * sc_acc(16);
alpI_mult   = alpI_mult   * sc_acc(17);
dhc_mult    = dhc_mult    * sc_acc(18);
hosp_mult   = hosp_mult   * sc_acc(19);
morb_add    = morb_add    + sc_acc(20);
adol_mult   = adol_mult   * sc_acc(21);
zl_sub_add  = zl_sub_add  + sc_acc(22);
tau_af_add  = tau_af_add  + sc_acc(23);
tau_b_add   = tau_b_add   + sc_acc(24);
if abs(sc_acc(25)) > 0.0
    yg_span = max(0.22, get_sched_span(Params_Out, 'YouthGrant_sched', 0.25));
    yg_add  = yg_add + sc_acc(25) * yg_span;
end
r_add       = r_add       + sc_acc(26);
sup_age_add = sup_age_add + sc_acc(27);

mu_wed_add   = mu_wed_add   + vec_acc(1, :);
Q_mult       = Q_mult      .* vec_acc(2, :);
w_mult       = w_mult      .* vec_acc(3, :);
ebar_mult    = ebar_mult   .* vec_acc(4, :);
ebar_add     = ebar_add     + vec_acc(5, :);
hazard_shift_vec = vec_acc(6, :);
zfl_mult     = zfl_mult    .* vec_acc(7, :);
zfh_mult     = zfh_mult    .* vec_acc(8, :);
zh_reg_mult  = zh_reg_mult .* vec_acc(9, :);
v_abr_r_add  = v_abr_r_add  + vec_acc(10, :);
lam_psy_mult = lam_psy_mult .* vec_acc(11, :);
club_mult    = club_mult   .* vec_acc(12, :);
tgeo_add     = tgeo_add     + vec_acc(13, :);

if abs(u24) > 0
    Params_Out.G_Health_Regional_Drag = vec_acc(5, :);
end
if any(abs(hazard_shift_vec) > 0)
    z1_sh = GP.C02_PubSec_Haz_Z1_Share;
    for r_idx = 1:numel(Regions)
        hh_type = ['HH_', Regions{r_idx}];
        if isstruct(pi_z_Out) && isfield(pi_z_Out, hh_type)
            P_mat = pi_z_Out.(hh_type);
            sh    = hazard_shift_vec(r_idx);
            nz_r  = size(P_mat, 2);
            if nz_r >= 4
                P_mat(:, 1)      = max(1e-5, P_mat(:, 1) + z1_sh * sh);
                P_mat(:, 2)      = max(1e-5, P_mat(:, 2) + (1.0 - z1_sh) * sh);
                P_mat(:, 3:nz_r) = max(1e-5, P_mat(:, 3:nz_r) - sh / (nz_r - 2));
                P_mat            = P_mat ./ sum(P_mat, 2);
                pi_z_Out.(hh_type) = P_mat;
            end
        end
    end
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
    Params_Out.tau_a = row_to_ptype(repmat(max(0.0, tau_a_0), 1, N_reg_cpb), HH_Names_4);
    for rr = 1:N_reg_cpb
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

for r_i = 1:N_reg_cpb
    Params_Out.(['z_f_', Regions{r_i}]) = [zf_0_mat(1, r_i) * zfl_mult(r_i), zf_0_mat(2, r_i) * zfh_mult(r_i)];
end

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
    if isfield(Spec, cid) && isnumeric(Spec.(cid)) && ~isempty(Spec.(cid))
        u_vec(i) = double(Spec.(cid));
    end
end
spec_fns = fieldnames(Spec);
for f_i = 1:numel(spec_fns)
    fn_s = spec_fns{f_i};
    if any(strcmpi(fn_s, CIDs)) || any(strcmpi(fn_s, {'Label', 'Legacy_Alias', 'Reanchor_2023', 'Profile_Anchor', 'LTFM_Vintage', 'Shock_LTFM_Vintage'}))
        continue;
    end
    cn_s = Parse_Commitment_Code(fn_s);
    if cn_s >= 1 && cn_s <= numel(c2pos) && c2pos(cn_s) > 0 && isnumeric(Spec.(fn_s)) && ~isempty(Spec.(fn_s))
        u_vec(c2pos(cn_s)) = double(Spec.(fn_s));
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

if ischar(Spec) || (isstring(Spec) && isscalar(Spec))
    s_legacy = strtrim(char(Spec));
    if strcmpi(s_legacy, 'KeyEnglish_2008_2017') || strcmpi(s_legacy, 'era_key_english_2008_2017')
        Spec = 'era_english_2013_2017';
    end
end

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
    if any(name_in == ',') || ~isempty(regexp(name_in, '^[+\-]?[cCkKeEaAiI]?\d+\s*(\.\.|:)', 'once'))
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
    tok_c = regexp(b_name, '^([+\-]?)([cCkKeEaAiI]\d+)$', 'tokens', 'once');
    if ~isempty(tok_c)
        sg_str = tok_c{1};
        cn     = Parse_Commitment_Code(tok_c{2});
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
    active_tags = regexp(CIDs(keep_mask), '^[CKEAI]\d+', 'match', 'once');
    lbl = sprintf('%s [%s]', lbl, strjoin(active_tags(:)', '+'));
elseif isfield(Opts, 'ActiveIdx') && ~isempty(Opts.ActiveIdx)
    keep_mask = false(nC, 1);
    keep_mask(Opts.ActiveIdx(:)) = true;
    u_vec(~keep_mask) = 0.0;
    active_tags = regexp(CIDs(keep_mask), '^[CKEAI]\d+', 'match', 'once');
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
    rng_m = regexp(core, '^([ckeai]?)0*(\d+)(?:\.\.|:|-)([ckeai]?)0*(\d+)$', 'tokens', 'once');
    if ~isempty(rng_m)
        pf1 = rng_m{1}; if isempty(pf1), pf1 = 'c'; end
        pf2 = rng_m{3}; if isempty(pf2), pf2 = pf1; end
        a   = Parse_Commitment_Code([pf1, rng_m{2}]);
        b   = Parse_Commitment_Code([pf2, rng_m{4}]);
        if a > 0 && b > 0
            for cn = min(a, b):max(a, b)
                if cn >= 1 && cn <= numel(c2pos) && c2pos(cn) > 0
                    pi = c2pos(cn);
                    if cn >= 101
                        if has_minus, u_vec(pi) = -1.0; else, u_vec(pi) = +1.0; end
                    elseif has_plus || (posOnly(pi) && ~has_minus)
                        u_vec(pi) = -shock_u(pi);
                    else
                        u_vec(pi) = shock_u(pi);
                    end
                end
            end
        end
        continue;
    end
    num_m = regexp(core, '^([ckeai]?)0*(\d+)$', 'tokens', 'once');
    if ~isempty(num_m)
        pf1 = num_m{1}; if isempty(pf1), pf1 = 'c'; end
        cn  = Parse_Commitment_Code([pf1, num_m{2}]);
        if cn >= 1 && cn <= numel(c2pos) && c2pos(cn) > 0
            pi = c2pos(cn);
            if cn >= 101
                if has_minus, u_vec(pi) = -1.0; else, u_vec(pi) = +1.0; end
            elseif has_plus || (posOnly(pi) && ~has_minus)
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
if isstruct(Bundles)
    bfns = fieldnames(Bundles);
    for bi = 1:numel(bfns)
        bf = bfns{bi};
        if strcmpi(bf, name_in)
            b_name = bf;
            return;
        end
        B_i = Bundles.(bf);
        if isstruct(B_i) && isfield(B_i, 'Legacy_Alias') && strcmpi(strtrim(char(B_i.Legacy_Alias)), name_in)
            b_name = bf;
            return;
        end
    end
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

            ebar_cur     = proj_1x4_to_nreg(get_def(P, 'ebar_k_vec', ptype_to_row(get_def(P, 'ebar_energy', struct()), HH_Names, proj_1x4_to_nreg([0.048, 0.036, 0.022, 0.016], numel(Regions)))), numel(Regions));
            P.ebar_k_vec = max(0.002, ebar_cur + ResVFI.OOP_Drag_Add_RT(:, 1)');
        else
            P.sj_reg_mat            = repmat(double(P.sj(:)), 1, numel(Regions));
            P.delta_hc_reg_mult_vec = ones(1, numel(Regions));
        end
    end
end

% Opt-In 4-Ring Bordered Tomography ([Asset, Time, Nature, Innovation]) Shadow & Tier-2 Feedback:
fb_tomo_all = logical(get_opt(Opts, 'Enable_Tomography_Feedback',  get_def(P, 'Enable_Tomography_Feedback',  false)));
fb_time     = logical(get_opt(Opts, 'Enable_Time_Feedback',       get_def(P, 'Enable_Time_Feedback',       fb_tomo_all)));
fb_nat      = logical(get_opt(Opts, 'Enable_Nature_Feedback',     get_def(P, 'Enable_Nature_Feedback',     fb_tomo_all)));
fb_inn      = logical(get_opt(Opts, 'Enable_Innovation_Feedback', get_def(P, 'Enable_Innovation_Feedback', fb_tomo_all)));
any_tomo_fb = fb_time || fb_nat || fb_inn;
attach_tomo = logical(get_opt(Opts, 'Attach_FourRing_Tomography', false)) || any_tomo_fb;
Tomo_Out    = [];
if attach_tomo
    en_t_ring = logical(get_opt(Opts, 'Enable_Time',       true)) || fb_time;
    en_n_ring = logical(get_opt(Opts, 'Enable_Nature',     true)) || fb_nat;
    en_i_ring = logical(get_opt(Opts, 'Enable_Innovation', true)) || fb_inn;
    u_raw_tel = cellfun(@(c) double(Meta.Raw_Dials.(c)), Catalog.Commitment_IDs(:));
    u_tomo_col = double(~is_reanchor) * u_raw_tel;
    tomo_opts  = struct('Label', Meta.Bundle_Label, ...
                       'Enable_Time', en_t_ring, 'Enable_Nature', en_n_ring, 'Enable_Innovation', en_i_ring, ...
                       'Enable_Time_Feedback', fb_time, 'Enable_Nature_Feedback', fb_nat, 'Enable_Innovation_Feedback', fb_inn, ...
                       'Enable_NDC', get_opt(Opts, 'Enable_NDC', get_def(P, 'Enable_NDC', false)));
    Tomo_Out  = Project_FourRing_Tomography(P, u_tomo_col, tomo_opts);
    if any_tomo_fb && ~is_reanchor
        ActSh = Tomo_Out.Active_VFI_Shift;
        n_reg_sd = numel(Regions);
        tdhc_row = proj_1x4_to_nreg(ActSh.Time_DeltaHC_Mult_4x1(:)', n_reg_sd);
        twh_row  = proj_1x4_to_nreg(ActSh.Time_Whanau_Mult_4x1(:)',  n_reg_sd);
        nebar_row= proj_1x4_to_nreg(ActSh.Nature_Ebar_Add_4x1(:)',   n_reg_sd);
        nrat_row = proj_1x4_to_nreg(ActSh.Nature_Rates_Add_4x1(:)',  n_reg_sd);
        izh_row  = proj_1x4_to_nreg(ActSh.Innov_Zh_Mult_4x1(:)',     n_reg_sd);
        P.delta_hc_mult            = max(0.45, get_def(P, 'delta_hc_mult', 1.000) * (tdhc_row * w_hh_col));
        P.G_ECE_1                  = get_def(P, 'G_ECE_1', P.G_ece1_sched(1)) * (twh_row * w_hh_col);
        ebar_t                     = proj_1x4_to_nreg(get_def(P, 'ebar_k_vec', ptype_to_row(get_def(P, 'ebar_energy', struct()), HH_Names, proj_1x4_to_nreg([0.048, 0.036, 0.022, 0.016], n_reg_sd))), n_reg_sd);
        P.ebar_k_vec               = max(0.002, ebar_t + nebar_row);
        mu_t                       = proj_1x4_to_nreg(get_def(P, 'mu_rates_wedge_vec', zeros(1, n_reg_sd)), n_reg_sd);
        P.mu_rates_wedge_vec       = max(-0.02, mu_t + nrat_row);
        zh_t                       = proj_1x4_to_nreg(get_def(P, 'Z_h_reg_mult', ones(1, n_reg_sd)), n_reg_sd);
        P.Z_h_reg_mult             = zh_t .* izh_row;
        P.V_Abroad_SkillPrem_Shift = get_def(P, 'V_Abroad_SkillPrem_Shift', 0.0) + ActSh.Innov_SkillEmig_Add;
    end
end

n_reg_sd = numel(Regions);
if isfield(P, 'Q_reg_base_vec') && ~isempty(P.Q_reg_base_vec)
    Q_base_row = proj_1x4_to_nreg(P.Q_reg_base_vec(:)', n_reg_sd);
else
    Q_base_row = ptype_to_row(get_def(P, 'Q_reg_base', struct()), HH_Names, proj_1x4_to_nreg([1.03, 1.37, 2.00, 3.02], n_reg_sd));
end
Q_now_row = proj_1x4_to_nreg(get_def(P, 'Q_k_vec', ptype_to_row(get_def(P, 'Q_reg', struct()), HH_Names, Q_base_row)), n_reg_sd);
nu_k      = get_def(P, 'nu_kaiako', 0.350);

P.Kaiako_Deflator_Vec = (Q_base_row ./ Q_now_row) .^ nu_k;
P.Kaiako_Deflator     = row_to_ptype(P.Kaiako_Deflator_Vec, HH_Names);

[P, z_grid_Out] = sync_regional_ptypes(P, Regions, HH_Names, Firm_Names, Q_base_row, Q_now_row, scale_dt, z_grid_Out, is_reanchor);

en_edu_sd   = logical(get_opt(Opts, 'Enable_Educator_Supply_Wedge', get_def(P, 'Enable_Educator_Supply_Wedge', false)));
att_edu_sd  = logical(get_opt(Opts, 'Attach_Educator_Workforce', false)) || en_edu_sd;
Edu_Out_CPB = [];
if att_edu_sd
    P.Enable_Educator_Supply_Wedge = en_edu_sd;
    edu_opts = get_opt(Opts, 'Educator_Opts', struct());
    edu_opts.Enable_Educator_Supply_Wedge = en_edu_sd && ~is_reanchor;
    edu_opts.C09_Dial = double(~is_reanchor) * get_eff_by_code(eff_u, Catalog.Code_To_Pos, 9);
    edu_opts.C71_Dial = double(~is_reanchor) * get_eff_by_code(eff_u, Catalog.Code_To_Pos, 71);
    edu_opts.C72_Dial = double(~is_reanchor) * get_eff_by_code(eff_u, Catalog.Code_To_Pos, 72);
    [P, Edu_Out_CPB]  = Eval_Educator_Workforce_Operator(P, edu_opts);
    if en_edu_sd && ~is_reanchor
        P.nu_kaiako           = Edu_Out_CPB.Housing_Supply_Exponent;
        P.Kaiako_Deflator_Vec = (Q_base_row ./ Q_now_row) .^ P.nu_kaiako;
        P.Kaiako_Deflator     = row_to_ptype(P.Kaiako_Deflator_Vec, HH_Names);
        g1_wedged_row         = ptype_to_row(P.G_ece_stage1, HH_Names, repmat(P.G_ece1_sched(1), 1, n_reg_sd));
        g2_wedged_row         = ptype_to_row(P.G_ece_stage2, HH_Names, repmat(P.G_ece2_sched(1), 1, n_reg_sd));
        P.G_ECE_1_eff         = row_to_ptype(g1_wedged_row .* P.Kaiako_Deflator_Vec, HH_Names);
        P.G_ECE_2_eff         = row_to_ptype(g2_wedged_row .* P.Kaiako_Deflator_Vec, HH_Names);
    end
end

g1_sched0  = P.G_ece1_sched(1);
ygr_sched0 = P.YouthGrant_sched(1);

G1_eff_row = ptype_to_row(P.G_ECE_1_eff,  HH_Names, repmat(g1_sched0, 1, n_reg_sd));
Q_reg_row  = ptype_to_row(P.Q_reg,        HH_Names, Q_base_row);
v_abr_row  = ptype_to_row(P.V_Abroad_Add, HH_Names, zeros(1, n_reg_sd));
zh_now_row = cellfun(@(f) P.z_f_grid.(f)(2), Firm_Names);
zh_ref_row = proj_1x4_to_nreg(get_def(P, 'zh_ref_base_row', [1.15, 1.28, 1.50, 1.75]), n_reg_sd);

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

base_strug_row = 0.01 * proj_1x4_to_nreg(get_def(P, 'base_struggle_vec', [19.8, 18.2, 15.6, 14.3]), n_reg_sd);
if isfield(P, 'u_target_4x5') && isequal(size(P.u_target_4x5), [n_reg_sd, n_reg_sd + 1])
    exp_u         = exp(P.u_target_4x5);
    base_emig_row = (exp_u(:, n_reg_sd + 1) ./ sum(exp_u, 2))';
else
    base_emig_row = proj_1x4_to_nreg([0.018, 0.091, 0.234, 0.070], n_reg_sd);
end
base_emig_nat = base_emig_row * w_hh_col;

civ_raw_row    = proj_1x4_to_nreg([0.75, 0.85, 2.10, 1.35], n_reg_sd);
civic_norm_row = civ_raw_row / (civ_raw_row * w_hh_col);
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
if ~isempty(Tomo_Out)
    Meta.FourRing_Tomography         = Tomo_Out;
    Meta.Tomography_Feedback_Enabled = any_tomo_fb;
end
if ~isempty(Edu_Out_CPB)
    Meta.Educator_Workforce             = Edu_Out_CPB;
    Meta.Educator_Supply_Wedge_Enabled  = en_edu_sd;
    Meta.Educator_Female_Pay_Parity_Vec = Edu_Out_CPB.Educator_Female_Pay_Parity_Vec(:)';
end
end

function [P, z_grid_Out] = sync_regional_ptypes(P, Regions, HH_Names, Firm_Names, Q_base_row, Q_vec, scale_dt, z_grid_Out, is_reanchor)
n_reg_sp     = numel(Regions);
w_direct_vec = proj_1x4_to_nreg(get_def(P, 'w_k_vec',            ptype_to_row(get_def(P, 'w_reg',       struct()), HH_Names, proj_1x4_to_nreg([0.85, 0.93, 1.05, 1.18], n_reg_sp))), n_reg_sp);
ebar_vec     = proj_1x4_to_nreg(get_def(P, 'ebar_k_vec',         ptype_to_row(get_def(P, 'ebar_energy', struct()), HH_Names, proj_1x4_to_nreg([0.048, 0.036, 0.022, 0.016], n_reg_sp))), n_reg_sp);
mu_base      = get_def(P, 'mu_maint_base',      0.0400);
mu_wedge_vec = proj_1x4_to_nreg(get_def(P, 'mu_rates_wedge_vec', zeros(1, n_reg_sp)), n_reg_sp);
k_defl       = proj_1x4_to_nreg(get_def(P, 'Kaiako_Deflator_Vec',ones(1, n_reg_sp)),  n_reg_sp);
G1_base      = get_def(P, 'G_ECE_1',            P.G_ece1_sched(1));
G2_base      = get_def(P, 'G_ECE_2',            P.G_ece2_sched(1));
zh_reg_mult  = proj_1x4_to_nreg(get_def(P, 'Z_h_reg_mult',       ones(1, n_reg_sp)),  n_reg_sp);
v_abr_vec    = proj_1x4_to_nreg(get_def(P, 'V_Abroad_Reg_Shift', zeros(1, n_reg_sp)), n_reg_sp);
lam_psy_vec  = proj_1x4_to_nreg(get_def(P, 'lambda_psy_vec',     0.38 * ones(1, n_reg_sp)), n_reg_sp);
club_vec     = proj_1x4_to_nreg(get_def(P, 'psi_club_buffer_vec',ones(1, n_reg_sp)),  n_reg_sp);

def_zf_mat    = [proj_1x4_to_nreg([0.70, 0.75, 0.83, 0.90], n_reg_sp); ...
                 proj_1x4_to_nreg([1.15, 1.28, 1.50, 1.75], n_reg_sp)];
zh_ref_vec    = proj_1x4_to_nreg(get_def(P, 'zh_ref_base_row', [1.15, 1.28, 1.50, 1.75]), n_reg_sp);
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
if isfield(P, 'Edu_G1_Prog_Vec')
    P.Edu_G1_Prog_Vec = repmat(G1_base, 1, numel(Regions));
end
if isfield(P, 'Edu_G2_Prog_Vec')
    P.Edu_G2_Prog_Vec = repmat(G2_base, 1, numel(Regions));
end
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

function out_row = proj_1x4_to_nreg(in_vec, n_reg_target)
row_in = double(in_vec(:)');
if numel(row_in) == n_reg_target
    out_row = row_in;
elseif numel(row_in) == 4 && n_reg_target == 5
    out_row = row_in([1, 1, 2, 3, 4]);
elseif numel(row_in) == 1
    out_row = repmat(row_in, 1, n_reg_target);
else
    out_row = row_in(1:min(numel(row_in), n_reg_target));
    if numel(out_row) < n_reg_target
        out_row = [out_row, repmat(out_row(end), 1, n_reg_target - numel(out_row))];
    end
end
end
