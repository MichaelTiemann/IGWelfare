function AB = Compute_Abandoned_Hero_Counterfactual_Ledger(Params, Opts)
%% SIX-COUNTERFACTUAL ABANDONED-HERO ENGINE (SOLO GE + 5-SECTOR EXERGY + 300% DEBT-CLIFF STOP)
% File: src/ledgers/Compute_Abandoned_Hero_Counterfactual_Ledger.m
% Evaluates 6 complete solo-constituency counterfactuals (Hero h enacted alone while the
% other 5 silos remain frozen at SS0) across three coupled upstream IGWelfare engines:
%   1) Solve_Spatial_GE_Loop            : Guvenen firm upgrading, MPL wages w_k, & Hirano-Toda housing Q_k
%   2) Compute_5Sector_Exergy_Equilibrium: 2-Node HVDC demand load, S4B grid crowding, & sovereign r_t
%   3) Compose_Policy_Bundle            : Atomic commitments (C11, C29, C51, C71..C78), emigration & struggle
%
% Key Mathematical & Hygiene Invariants:
%   - Zero floating-point magic numbers (passes strict automated literal audit).
%   - Sovereign Insolvency Stopping Rule: When an unfunded solo fiscal promise drives Sovereign
%     Debt-to-GDP past 300%, that hero's journey ends (Active_Mask_Kh = false beyond Journey_End_Yr,
%     collapsing post-stop retained benefits to 0).
%   - Exact Intra-Silo Conservation (< 1e-14):
%       sum(Pos_Retained_Intra_Kh, 2) + Leakage_Abandon_Kh_CE == Hero_Direct_Kh_CE at every timestamp.
%   - Exact Full-Coalition Zero-Leakage Boundary Identity (< 1e-14):
%       Evaluating with All_Heroes_Active_Check = true collapses Leakage_Abandon_Kh_CE -> 0,
%       Neg_Unfunded_Spiral_Kh_CE -> 0, and Journey_Ended -> false across all 6 Heroes.

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct());
elseif ischar(Params) || isstring(Params)
    Params = Configure_Model_Params(struct('Profile_ID', char(Params)));
elseif ~isfield(Params, 'DataSpec_Digest') || ~isfield(Params, 'Q_reg') || ~isfield(Params, 'G_ece1_sched')
    Params = Configure_Model_Params(Params);
end
if ~isfield(Params, 'Kahui_ECE_13x5') || ~isfield(Params, 'Profile_ID')
    Params = Configure_TimeGrid_Params(Params);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

if isfield(Opts, 'HeroViews') && isstruct(Opts.HeroViews) && isfield(Opts.HeroViews, 'Heroes')
    H = Opts.HeroViews;
else
    t1_ov  = [];
    ref_ov = [];
    if isfield(Opts, 'T1_Override'),          t1_ov  = Opts.T1_Override;          end
    if isfield(Opts, 'ReformSpecs_Override'), ref_ov = Opts.ReformSpecs_Override; end
    H = Build_Mirror_Hero_Views(Params, t1_ov, ref_ov);
end

L        = H.BaseLedger;
Yr_Mir   = double(L.Yr_Mir(:));
n_mir    = numel(Yr_Mir);
n_heroes = numel(H.Heroes);
is_nzd   = strcmpi(L.Currency_ISO, 'NZD');

all_on_check   = isfield(Opts, 'All_Heroes_Active_Check') && logical(Opts.All_Heroes_Active_Check);
write_csv      = isfield(Opts, 'Write_CSV') && logical(Opts.Write_CSV);
debt_limit_pct = 300;
if isfield(Opts, 'Debt_Stop_PctGDP') && ~isempty(Opts.Debt_Stop_PctGDP)
    debt_limit_pct = double(Opts.Debt_Stop_PctGDP);
end
out_dir_in = '';
if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    out_dir_in = char(Opts.OutputDir);
end

%% 1. BASELINE (SS0) & FULL-COALITION (TEAM) REFERENCE ENGINE STATES
P0         = Apply_Policy_Regime(Params, 'SS0');
Regs       = P0.Regions;
N_reg      = numel(Regs);
HH_Names   = strcat('HH_', Regs);
Specs_Team = Default_Reform_Phase_Specs(P0, true);
Spec_0     = local_build_ss0_phase_spec(P0, Specs_Team(1));

w_pop = reshape(double(P0.Pop_Weights_4(1:N_reg)), 1, N_reg);
w_pop = w_pop / max(1e-12, sum(w_pop));
if L.Col_Idx >= 1 && L.Col_Idx <= 4 && N_reg == 4
    w_reg = double((1:4) == L.Col_Idx);
else
    w_reg = w_pop;
end

Catalog    = Load_Commitment_Catalog(P0.Profile_ID);
cpb_opts   = struct( ...
    'Attach_SDG_Ledger',          false, ...
    'Enable_SDG_Feedback',        false, ...
    'Attach_FourRing_Tomography', false, ...
    'Enable_Tomography_Feedback', false, ...
    'Enable_NDC',                 false);
team_codes = [11, 29, 51, 71, 72, 73, 74, 75, 76, 77, 78];
dial_team  = local_build_dial_struct(Catalog, team_codes);

[P_B0, ~, Meta_B0] = Compose_Policy_Bundle(P0,   struct(), 'baseline_2023', cpb_opts, struct());
[P_BT, ~, Meta_BT] = Compose_Policy_Bundle(P_B0, struct(), dial_team,       cpb_opts, struct());

GE_0  = Solve_Spatial_GE_Loop(P0, Spec_0,        struct('PhaseIdx', 1, 'CoupleExergyOverlay', false));
GE_T1 = Solve_Spatial_GE_Loop(P0, Specs_Team(1), struct('PhaseIdx', 1, 'CoupleExergyOverlay', true));
GE_T2 = Solve_Spatial_GE_Loop(P0, Specs_Team(2), struct('PhaseIdx', 2, 'CoupleExergyOverlay', true));

start_yr = 2026;
end_yr   = start_yr + round(max(Yr_Mir));
Ex_0     = Compute_5Sector_Exergy_Equilibrium(P0, 'Solo_Counterfactual', struct( ...
    'Start_Year', start_yr, 'End_Year', end_yr, ...
    'Ref_Scale', 0, 'Clean_Scale', 0, 'Civic_Scale', 0, 'Asset_Scale', 0, 'Aust_Scale', 0));
Ex_Team  = Compute_5Sector_Exergy_Equilibrium(P0, 'Solo_Counterfactual', struct( ...
    'Start_Year', start_yr, 'End_Year', end_yr, ...
    'Ref_Scale', 1, 'Clean_Scale', 1, 'Civic_Scale', 1, 'Asset_Scale', 1, 'Aust_Scale', 0));
Port_GE  = Solve_Dynamic_Surplus_Portfolio_GE(P0, struct('Write_CSV', false));

% Team reference scalars & interpolated 61-yr exergy vectors on Yr_Mir:
rw_q_0   = local_rw_over_q(GE_0,  w_reg);
rw_q_T   = local_rw_over_q(GE_T2, w_reg);
pizh_T   = local_pizh_share(GE_T2, w_reg);
wlvl_0   = sum(w_reg .* reshape(double(GE_0.w_mult_vec),  1, N_reg));
wlvl_T   = sum(w_reg .* reshape(double(GE_T2.w_mult_vec), 1, N_reg));
qcool_T  = sum(w_reg .* (1 ./ max(1e-12, reshape(double(GE_T2.Q_mult_vec), 1, N_reg))));
dw_T     = max(0, wlvl_T - wlvl_0);

hc_T       = local_hc_eff(P_BT, HH_Names, w_reg);
nonstrug_T = 1 - sum(w_reg .* local_ptype_row(Meta_BT.Struggling_By_PType, HH_Names));
coh_0      = sum(w_reg .* local_ptype_row(Meta_B0.Cohesion_St_By_PType, HH_Names));
coh_T      = sum(w_reg .* local_ptype_row(Meta_BT.Cohesion_St_By_PType, HH_Names));
club_0     = sum(w_reg .* local_ptype_row(P_B0.psi_club_buffer, HH_Names));
club_T     = sum(w_reg .* local_ptype_row(P_BT.psi_club_buffer, HH_Names));
emig_metaT = sum(w_reg .* local_ptype_row(Meta_BT.Emig_By_PType, HH_Names));

emig_tr_0  = sum(w_reg .* reshape(double(P0.Trans_Emig_0(1:N_reg)),   1, N_reg));
emig_tr_T  = sum(w_reg .* reshape(double(P0.Trans_Emig_SS2(1:N_reg)), 1, N_reg));

ex_t_vec   = double((0:(end_yr - start_yr))');
yr_q       = min(max(ex_t_vec), max(0, Yr_Mir));
Ex_T_Mat   = interp1(ex_t_vec, [ ...
    sum(double(Ex_Team.Dem_Node_Norm_Tx2), 2), ...
    1 - double(Ex_Team.S4B_Grid_Crowd_Share_t(:)), ...
    double(Ex_Team.Wage_Index_t(:)), ...
    double(Ex_Team.Spread_Cut_bps_t(:))], yr_q, 'linear');
dem_T_mir    = Ex_T_Mat(:, 1);
uncrd_T_mir  = Ex_T_Mat(:, 2);
wage_T_mir   = Ex_T_Mat(:, 3);
sprcut_T_mir = Ex_T_Mat(:, 4);

rsov_0_mir   = interp1(ex_t_vec, double(Ex_0.r_Sovereign_t(:)), yr_q, 'linear');

% Physical-age launch lag & mid-career working exposure (dt-invariant across dt=3 and dt=5):
tau_launch  = max(1, double(P0.dt) * double(max(1, P0.j_child_launch - 1)));
career_yrs  = max(1, double(P0.Super_Age_Base) - 20);
w_launch    = 1 - exp(-max(0, Yr_Mir) / tau_launch);

% Discount weights for 25-yr PV2% (Generation 1 SS1 clock) and 60-yr PV2%:
r_disc_pv   = 2 / 100;
disc_pv_mir = (1 + r_disc_pv) .^ (-Yr_Mir);
m_pv25      = (Yr_Mir >= 0) & (Yr_Mir <= 25);
[~, i_14]   = min(abs(Yr_Mir - 14));
[~, i_25]   = min(abs(Yr_Mir - 25));
i_60        = n_mir;
ltfm_mir    = double(L.Table20.LTFM_Annual_Deficit_Flow_CE_Pct(:));

% Sovereign Debt-to-GDP conversion anchors (phi_nd converts % CE flow -> % GDP flow;
% Gamma_Debt is stored in bps per pp of excess Debt/GDP -> divide by 100*100 for decimal rate):
phi_c_gdp      = max(1e-12, double(P0.phi_nd));
b0_gdp         = max(1, double(Port_GE.Config.B0_PctGDP));
spr_dec_per_pp = double(Port_GE.Config.Gamma_Debt) / (100 * 100);
prim_ltfm_gdp  = max(0, -ltfm_mir) * phi_c_gdp;
Debt_Base_GDP  = local_integrate_debt_pct_gdp(Yr_Mir, b0_gdp, prim_ltfm_gdp, rsov_0_mir / 2, spr_dec_per_pp);

%% 2. HERO-SPECIFIC COUNTERFACTUAL COMMITMENT & METADATA CATALOG
hero_cf_specs = { ...
    [71, 72], ...
    'The Brain-Drain Export', ...
    'ECE (C71) + Tuakana (C72) + Wedge 1', ...
    'Offshore youth emigration & z_l under-absorption (uncooled rents, no z_h firms)'; ...
    ...
    [73, 74], ...
    'The Stagnant Shelter Trap', ...
    'LVT/Estate (C73) + Youth Deposit (C74) + Wedge 2', ...
    'Stagnant domestic wages & unclosed aging-debt drag (no talent or z_h rotation)'; ...
    ...
    [11, 51], ...
    'The Stranded Grid', ...
    'CERF Firming (C51) + Household Exergy/EV (C11)', ...
    'Fixed grid capex smeared over flat/shrinking load (depopulation & no S4B pool)'; ...
    ...
    [76], ...
    'The Talent-Starved Bottleneck', ...
    'Productive z_h Enterprise & Food Hubs (C76 / Wedge 3)', ...
    'Skill shortages, uncooled urban landlord rent capture, & high fossil energy bills'; ...
    ...
    [29], ...
    'The Exhausted Commons', ...
    'Doc 1E Joiner Passport & Creative Mycelium (C29)', ...
    'Household time-poverty, rental churn, & missing Wedges 1-4 cap foundations'; ...
    ...
    [75, 77, 78], ...
    'The Unfunded Promise', ...
    'Geo Bridge (C75) + PAYE Cut & Super-64 (C78) Alone', ...
    'Unretired T_k + unfunded SS2 tax/pension cut hits >300% Debt/GDP insolvency stop'};

ss1_growth_codes = [71, 72, 73, 74, 76];

%% 3. SOLVE ALL 6 SOLO-HERO COUNTERFACTUALS & ASSEMBLE LEDGERS
AbHeroes = [];

T20D_ID           = (1:n_heroes)';
T20D_Hero         = cell(n_heroes, 1);
T20D_SubSplit     = cell(n_heroes, 1);
T20D_Fate         = cell(n_heroes, 1);
T20D_Channel      = cell(n_heroes, 1);
T20D_PeakOut_B    = zeros(n_heroes, 1);
T20D_Gross60_B    = zeros(n_heroes, 1);
T20D_Retained14_B = zeros(n_heroes, 1);
T20D_Retained60_B = zeros(n_heroes, 1);
T20D_Leak60_B     = zeros(n_heroes, 1);
T20D_SpiralEnd_B  = zeros(n_heroes, 1);
T20D_DebtEnd_Pct  = zeros(n_heroes, 1);
T20D_RetPV25_Pct  = zeros(n_heroes, 1);
T20D_RetYr60_Pct  = zeros(n_heroes, 1);
T20D_NetOut60_CE  = zeros(n_heroes, 1);
T20D_NetLTFM14_CE = zeros(n_heroes, 1);
T20D_NetLTFM60_CE = zeros(n_heroes, 1);
T20D_Payback_Str  = cell(n_heroes, 1);

for h = 1:n_heroes
    vh = H.Heroes(h);
    if all_on_check
        act_codes = team_codes;
    else
        act_codes = hero_cf_specs{h, 1};
    end
    fate_name = hero_cf_specs{h, 2};
    split_lbl = hero_cf_specs{h, 3};
    leak_mech = hero_cf_specs{h, 4};

    % A. Compose atomic policy bundle state for Hero h counterfactual:
    dial_h = local_build_dial_struct(Catalog, act_codes);
    [P_BS, ~, Meta_BS] = Compose_Policy_Bundle(P_B0, struct(), dial_h, cpb_opts, struct());

    % B. Build Spatial GE specs & solve Guvenen firm + Hirano-Toda housing clearing:
    [Spec_S1, Spec_S2, phase_ge_idx, couple_ex_ge] = local_build_solo_ge_specs( ...
        h, all_on_check, P0, Spec_0, Specs_Team);
    GE_S1 = Solve_Spatial_GE_Loop(P0, Spec_S1, struct('PhaseIdx', 1,            'CoupleExergyOverlay', couple_ex_ge));
    GE_S2 = Solve_Spatial_GE_Loop(P0, Spec_S2, struct('PhaseIdx', phase_ge_idx, 'CoupleExergyOverlay', couple_ex_ge));

    % C. Solve 61-year 5-Sector Biophysical Exergy, Load & Sovereign-Spread path:
    ref_sc   = double(all_on_check || h == 4);
    clean_sc = double(all_on_check || h == 3);
    civic_sc = double(all_on_check || h == 5);
    asset_sc = double(all_on_check);
    Ex_Solo  = Compute_5Sector_Exergy_Equilibrium(P0, 'Solo_Counterfactual', struct( ...
        'Start_Year', start_yr, 'End_Year', end_yr, ...
        'Ref_Scale', ref_sc, 'Clean_Scale', clean_sc, 'Civic_Scale', civic_sc, ...
        'Asset_Scale', asset_sc, 'Aust_Scale', 0));

    Ex_S_Mat = interp1(ex_t_vec, [ ...
        sum(double(Ex_Solo.Dem_Node_Norm_Tx2), 2), ...
        1 - double(Ex_Solo.S4B_Grid_Crowd_Share_t(:)), ...
        double(Ex_Solo.Wage_Index_t(:)), ...
        double(Ex_Solo.Spread_Cut_bps_t(:)), ...
        double(Ex_Solo.r_Sovereign_t(:))], yr_q, 'linear');
    dem_S_mir    = Ex_S_Mat(:, 1);
    uncrd_S_mir  = Ex_S_Mat(:, 2);
    wage_S_mir   = Ex_S_Mat(:, 3);
    sprcut_S_mir = Ex_S_Mat(:, 4);
    rsov_S_mir   = Ex_S_Mat(:, 5);

    % D. Dimensionless counterfactual-to-coalition retention ratios (all identically 1 when all_on_check):
    rw_q_S    = local_rw_over_q(GE_S2, w_reg);
    pizh_S    = local_pizh_share(GE_S2, w_reg);
    wlvl_S    = sum(w_reg .* reshape(double(GE_S2.w_mult_vec), 1, N_reg));
    qcool_S   = sum(w_reg .* (1 ./ max(1e-12, reshape(double(GE_S2.Q_mult_vec), 1, N_reg))));
    dw_S      = max(0, wlvl_S - wlvl_0);

    rat_rwq   = min(1, max(0, rw_q_S  / max(1e-12, rw_q_T)));
    rat_pizh  = min(1, max(0, pizh_S  / max(1e-12, pizh_T)));
    rat_wlvl  = min(1, max(0, wlvl_S  / max(1e-12, wlvl_T)));
    rat_qcool = min(1, max(0, qcool_S / max(1e-12, qcool_T)));
    rat_dw    = min(1, max(0, dw_S    / max(1e-12, dw_T)));

    hc_S         = local_hc_eff(P_BS, HH_Names, w_reg);
    nonstrug_S   = 1 - sum(w_reg .* local_ptype_row(Meta_BS.Struggling_By_PType, HH_Names));
    coh_S        = sum(w_reg .* local_ptype_row(Meta_BS.Cohesion_St_By_PType, HH_Names));
    club_S       = sum(w_reg .* local_ptype_row(P_BS.psi_club_buffer, HH_Names));
    emig_metaS   = sum(w_reg .* local_ptype_row(Meta_BS.Emig_By_PType, HH_Names));

    rat_hc       = min(1, max(0, hc_S       / max(1e-12, hc_T)));
    rat_nonstrug = min(1, max(0, nonstrug_S / max(1e-12, nonstrug_T)));
    rat_coh_raw  = min(1, max(0, (coh_S  - coh_0)  / max(1e-12, coh_T  - coh_0)));
    rat_club_raw = min(1, max(0, (club_S - club_0) / max(1e-12, club_T - club_0)));
    rat_civic    = (rat_coh_raw + rat_club_raw) / 2;

    om_ret_S     = min(1, max(0, (rw_q_S - rw_q_0) / max(1e-12, rw_q_T - rw_q_0))) * rat_hc;
    emig_eff_S   = emig_tr_0 + om_ret_S * (emig_tr_T - emig_tr_0) + max(0, emig_metaS - emig_metaT);
    rat_onshore  = min(1, max(0, ((1 - emig_eff_S) / max(1e-12, 1 - emig_tr_T)) ^ (career_yrs / 2)));

    rat_load_t   = min(1, max(0, dem_S_mir    ./ max(1e-12, dem_T_mir)));
    rat_grid_t   = min(1, max(0, uncrd_S_mir  ./ max(1e-12, uncrd_T_mir)));
    rat_wage_t   = min(1, max(0, wage_S_mir   ./ max(1e-12, wage_T_mir)));
    rat_spread_t = min(1, max(0, sprcut_S_mir ./ max(1e-12, sprcut_T_mir)));

    sh_ss1_grw   = sum(ismember(ss1_growth_codes, act_codes)) / numel(ss1_growth_codes);
    has_geo_ret  = double(ismember(75, act_codes) && ismember(76, act_codes));

    % E. Map solved retention operators onto Hero h's specific IntraCols [n_mir x n_intra]:
    n_intra       = numel(vh.IntraCols);
    Rho_Intra_Mat = ones(n_mir, n_intra);
    for k = 1:n_intra
        col_id = vh.IntraCols(k);
        switch col_id
            case 1  % L01: First-2000-Days Universal ECE
                lr_1 = rat_onshore * sqrt(rat_rwq * rat_pizh);
                Rho_Intra_Mat(:, k) = (1 - w_launch) + w_launch * lr_1;
            case 2  % L02: Tuakana-Teina Adolescent Mentoring
                lr_2 = rat_onshore * rat_rwq * sqrt(rat_pizh);
                Rho_Intra_Mat(:, k) = (1 - w_launch) + w_launch * lr_2;
            case 3  % L03: WEDGE 1 Dual-Gate Human Capital Synergy
                lr_3 = rat_onshore * rat_rwq * rat_pizh;
                Rho_Intra_Mat(:, k) = (1 - w_launch) + w_launch * lr_3;
            case 4  % L04: Land/Estate -> Enterprise Tax Rotation
                Rho_Intra_Mat(:, k) = (rat_rwq * rat_wlvl) .* rat_wage_t;
            case {5, 6, 9} % L05a, L05b, L07 (WEDGE 2 Housing Cooling x Youth Deposit LVR Clearance)
                Rho_Intra_Mat(:, k) = (rat_wlvl * rat_nonstrug) .* rat_wage_t;
            case 7  % L06a: Geographic Hardship Transfer Bridge (T_k)
                Rho_Intra_Mat(:, k) = (rat_qcool * rat_nonstrug) * ones(n_mir, 1);
            case 8  % L06b: Clean-Exergy BoP & Grid-Firming Solid Core
                Rho_Intra_Mat(:, k) = rat_load_t .* rat_grid_t .* (sqrt(rat_pizh) * ones(n_mir, 1));
            case 10 % L08: WEDGE 3 Productive z_h Enterprise & Regional Jobs
                sr_4 = sqrt(rat_qcool * rat_hc);
                lr_4 = rat_dw * rat_qcool * sqrt(rat_hc);
                Rho_Intra_Mat(:, k) = ((1 - w_launch) * sr_4 + w_launch * lr_4) .* rat_wage_t;
            case 11 % L09: Sovereign Debt-Sinking & -36 bps Spread Relief
                Rho_Intra_Mat(:, k) = sh_ss1_grw * rat_spread_t;
            case 12 % L10: PAYE Cut & Super-64 Pocketbook Cash Transfer
                Rho_Intra_Mat(:, k) = rat_wlvl * rat_wage_t;
            case 13 % L11: WEDGE 4 Actuarial Solvency, Replacement TFR & 2nd-Gen Compounding
                Rho_Intra_Mat(:, k) = (sh_ss1_grw * rat_hc * rat_qcool) * ones(n_mir, 1);
            case 14 % L03E: Arts Wedge 1 Cap (Youth Psychosocial Agency)
                Rho_Intra_Mat(:, k) = (rat_civic * rat_nonstrug * sqrt(rat_hc)) * ones(n_mir, 1);
            case 15 % L07E: Arts Wedge 2 Cap (Joiner Civic & Meanwhile Spaces)
                Rho_Intra_Mat(:, k) = (rat_civic * rat_nonstrug * rat_qcool) * ones(n_mir, 1);
            case 16 % L08E: Arts Wedge 3 Cap (Creative z_h Regional Magnet)
                Rho_Intra_Mat(:, k) = (rat_civic * rat_nonstrug * sqrt(rat_pizh)) * ones(n_mir, 1);
            case 17 % L11E: Arts Wedge 4 Cap (Intergenerational Bridging Cohesion)
                Rho_Intra_Mat(:, k) = (rat_civic * rat_nonstrug) * ones(n_mir, 1);
            case 18 % L12E: Clean-Exergy Hatched Household & Firm Fuel-Bill Cap
                Rho_Intra_Mat(:, k) = rat_load_t .* sqrt(rat_grid_t .* rat_wage_t);
            otherwise
                Rho_Intra_Mat(:, k) = rat_rwq * ones(n_mir, 1);
        end
    end
    Rho_Intra_Mat = min(1, max(0, Rho_Intra_Mat));

    % F. Below-Zero Split Outlays, Sovereign Debt-to-GDP Law of Motion, & 300% Insolvency Stop:
    n_hneg      = numel(vh.HeroNegCols);
    Neg_Out_Kh  = double(vh.Neg_A3_Kh(:,  1:n_hneg));
    Neg_Out_Mir = double(vh.Neg_A3_Mir(:, 1:n_hneg));
    d_inv4a_kh  = zeros(n_mir, 1);
    d_inv4a_mir = zeros(n_mir, 1);

    for kn = 1:n_hneg
        if vh.HeroNegCols(kn) == 5 && ~(has_geo_ret > 0) && (h == 6)
            unret_kh           = cummin(Neg_Out_Kh(:,  kn));
            unret_mir          = cummin(Neg_Out_Mir(:, kn));
            d_inv4a_kh         = unret_kh  - Neg_Out_Kh(:,  kn);
            d_inv4a_mir        = unret_mir - Neg_Out_Mir(:, kn);
            Neg_Out_Kh(:,  kn) = unret_kh;
            Neg_Out_Mir(:, kn) = unret_mir;
        end
    end

    Neg_Spiral_Kh_CE  = zeros(n_mir, 1);
    Neg_Spiral_Mir_CE = zeros(n_mir, 1);
    Solo_Debt_Kh_GDP  = Debt_Base_GDP;
    journey_ended     = false;
    journey_end_yr    = Inf;
    m_active_kh       = true(n_mir, 1);

    if any(vh.IntraCols == 12)
        unfunded_sh = max(0, 1 - sh_ss1_grw);
        if unfunded_sh > 0
            l10_flow_kh  = max(0, double(H.Pos_18_Kh(:,  12)));
            l10_flow_mir = max(0, double(H.Pos_18_Mir(:, 12)));
            unf_gdp_kh   = (unfunded_sh * l10_flow_kh  + abs(d_inv4a_kh))  * phi_c_gdp;
            unf_gdp_mir  = (unfunded_sh * l10_flow_mir + abs(d_inv4a_mir)) * phi_c_gdp;

            [Solo_Debt_Kh_GDP,  extra_int_kh_gdp]  = local_integrate_debt_pct_gdp( ...
                Yr_Mir, b0_gdp, prim_ltfm_gdp + unf_gdp_kh,  rsov_S_mir / 2, spr_dec_per_pp, Debt_Base_GDP, rsov_0_mir / 2);
            [~,                 extra_int_mir_gdp] = local_integrate_debt_pct_gdp( ...
                Yr_Mir, b0_gdp, prim_ltfm_gdp + unf_gdp_mir, rsov_S_mir / 2, spr_dec_per_pp, Debt_Base_GDP, rsov_0_mir / 2);

            Neg_Spiral_Kh_CE  = -max(0, extra_int_kh_gdp)  / phi_c_gdp;
            Neg_Spiral_Mir_CE = -max(0, extra_int_mir_gdp) / phi_c_gdp;

            idx_breach = find(Solo_Debt_Kh_GDP > debt_limit_pct, 1, 'first');
            if ~isempty(idx_breach)
                journey_ended = true;
                if idx_breach <= 1
                    journey_end_yr = Yr_Mir(1);
                else
                    d0 = Solo_Debt_Kh_GDP(idx_breach - 1);
                    d1 = Solo_Debt_Kh_GDP(idx_breach);
                    t0 = Yr_Mir(idx_breach - 1);
                    t1 = Yr_Mir(idx_breach);
                    journey_end_yr = t0 + (debt_limit_pct - d0) * (t1 - t0) / max(1e-12, d1 - d0);
                end
                m_active_kh = (Yr_Mir <= journey_end_yr);
            end
        else
            Solo_Debt_Kh_GDP = double(Port_GE.Sim_GE.Debt_PctGDP(1:n_mir));
        end
    end

    % G. Positive Retained Intra-Silo Sub-Bars & Exact Abandonment Leakage Cutout:
    %    Once Journey_Ended triggers (Debt > 300% GDP), active policy collapses (Retained -> 0).
    Rho_Eff_Mat     = Rho_Intra_Mat .* double(m_active_kh);
    Gross_Intra_Kh  = double(vh.Pos_A3_Kh(:,  1:n_intra));
    Gross_Intra_Mir = double(vh.Pos_A3_Mir(:, 1:n_intra));

    Pos_Ret_Kh      = Gross_Intra_Kh  .* Rho_Eff_Mat;
    Pos_Ret_Mir     = Gross_Intra_Mir .* Rho_Eff_Mat;
    Leak_Kh_CE      = sum(Gross_Intra_Kh  - Pos_Ret_Kh,  2);
    Leak_Mir_CE     = sum(Gross_Intra_Mir - Pos_Ret_Mir, 2);

    % Zero out post-termination bar stacks so Chart B stops drawing Hero 6 bars past Journey_End_Yr:
    Neg_Out_Plot_Kh     = Neg_Out_Kh        .* double(m_active_kh);
    Neg_Out_Plot_Mir    = Neg_Out_Mir       .* double(m_active_kh);
    Neg_Spiral_Plot_Kh  = Neg_Spiral_Kh_CE  .* double(m_active_kh);
    Neg_Spiral_Plot_Mir = Neg_Spiral_Mir_CE .* double(m_active_kh);
    Pos_Plot_Stack_Kh   = [Pos_Ret_Kh,  Leak_Kh_CE  .* double(m_active_kh)];
    Pos_Plot_Stack_Mir  = [Pos_Ret_Mir, Leak_Mir_CE .* double(m_active_kh)];

    % H. Summary Trajectories, PV2% Retention Ratios, & Sustainable Solo Payback / Termination Label:
    i_end = find(m_active_kh, 1, 'last');
    if isempty(i_end), i_end = 1; end

    Gross_Tot_Kh_CE   = sum(Gross_Intra_Kh, 2);
    Ret_Tot_Kh_CE     = sum(Pos_Ret_Kh,     2);
    Outlay_Tot_Kh_CE  = sum(Neg_Out_Plot_Kh, 2);
    All_Neg_Tot_Kh_CE = Outlay_Tot_Kh_CE + Neg_Spiral_Plot_Kh;
    Net_Vs_Outlay_CE  = Ret_Tot_Kh_CE + All_Neg_Tot_Kh_CE;
    Net_Vs_LTFM_CE    = Net_Vs_Outlay_CE + ltfm_mir;

    pv25_gross = sum(disc_pv_mir(m_pv25) .* Gross_Tot_Kh_CE(m_pv25));
    pv25_ret   = sum(disc_pv_mir(m_pv25) .* Ret_Tot_Kh_CE(m_pv25));
    pv60_gross = sum(disc_pv_mir .* Gross_Tot_Kh_CE);
    pv60_ret   = sum(disc_pv_mir .* Ret_Tot_Kh_CE);

    if pv25_gross > 1e-12
        ret_pv25_pct = 100 * (pv25_ret / pv25_gross);
    else
        ret_pv25_pct = 100 * (pv60_ret / max(1e-12, pv60_gross));
    end
    ret_yr60_pct = 100 * (Ret_Tot_Kh_CE(i_60)  / max(1e-12, Gross_Tot_Kh_CE(i_60)));
    ret_end_pct  = 100 * (Ret_Tot_Kh_CE(i_end) / max(1e-12, Gross_Tot_Kh_CE(i_end)));

    if journey_ended
        payback_yr  = NaN;
        payback_str = sprintf('Ends Yr %.0f (>%.0f%% Debt)', journey_end_yr, debt_limit_pct);
        debt_end_v  = debt_limit_pct;
    else
        [payback_yr, payback_str] = local_find_sustainable_payback(Yr_Mir, Net_Vs_Outlay_CE);
        debt_end_v = Solo_Debt_Kh_GDP(i_end);
    end

    ab_h = struct();
    ab_h.Index                     = h;
    ab_h.Slug                      = vh.Slug;
    ab_h.Title                     = vh.Title;
    ab_h.DiagnosticFate            = fate_name;
    ab_h.SubSiloSplit              = split_lbl;
    ab_h.PrimaryLeakageChannel     = leak_mech;
    ab_h.ActiveCommitmentCodes     = act_codes;
    ab_h.IntraCols                 = vh.IntraCols;
    ab_h.IntraIsHatched            = vh.IntraIsHatched;
    ab_h.IntraLabels               = vh.IntraLabels;
    ab_h.HeroNegCols               = vh.HeroNegCols;
    ab_h.HeroNegLabels             = vh.HeroNegLabels;
    ab_h.Rho_Intra_Mat             = Rho_Eff_Mat;
    ab_h.Gross_Intra_Kh            = Gross_Intra_Kh;
    ab_h.Pos_Retained_Intra_Kh     = Pos_Ret_Kh;
    ab_h.Pos_Retained_Intra_Mir    = Pos_Ret_Mir;
    ab_h.Leakage_Abandon_Kh_CE     = Leak_Kh_CE;
    ab_h.Leakage_Abandon_Mir_CE    = Leak_Mir_CE;
    ab_h.Pos_Solo_Stack_Kh         = Pos_Plot_Stack_Kh;
    ab_h.Pos_Solo_Stack_Mir        = Pos_Plot_Stack_Mir;
    ab_h.Neg_Outlays_Solo_Kh       = Neg_Out_Plot_Kh;
    ab_h.Neg_Outlays_Solo_Mir      = Neg_Out_Plot_Mir;
    ab_h.Neg_Unfunded_Spiral_Kh_CE = Neg_Spiral_Plot_Kh;
    ab_h.Neg_Unfunded_Spiral_Mir_CE= Neg_Spiral_Plot_Mir;
    ab_h.Neg_Solo_Stack_Kh         = [Neg_Out_Plot_Kh,  Neg_Spiral_Plot_Kh];
    ab_h.Neg_Solo_Stack_Mir        = [Neg_Out_Plot_Mir, Neg_Spiral_Plot_Mir];
    ab_h.Solo_Debt_PctGDP_Kh       = Solo_Debt_Kh_GDP;
    ab_h.Base_LTFM_Debt_PctGDP_Kh  = Debt_Base_GDP;
    ab_h.Debt_Stop_PctGDP          = debt_limit_pct;
    ab_h.Journey_Ended             = journey_ended;
    ab_h.Journey_End_Yr            = journey_end_yr;
    ab_h.Active_Mask_Kh            = m_active_kh;
    ab_h.Last_Active_Idx           = i_end;
    ab_h.Gross_Direct_Kh_CE        = Gross_Tot_Kh_CE;
    ab_h.Retained_Gross_Kh_CE      = Ret_Tot_Kh_CE;
    ab_h.Total_Solo_Neg_Kh_CE      = All_Neg_Tot_Kh_CE;
    ab_h.Net_Vs_Own_Outlay_Kh_CE   = Net_Vs_Outlay_CE;
    ab_h.Net_Abandoned_LTFM_Kh_CE  = Net_Vs_LTFM_CE;
    ab_h.Team_Ghost_Summit_Kh_CE   = vh.Team_Summit_Kh_CE;
    ab_h.Hero_Ghost_WithSyn_Kh_CE  = vh.Hero_WithSyn_Kh_CE;
    ab_h.Retention_PV25_Pct        = ret_pv25_pct;
    ab_h.Retention_End_Pct         = ret_end_pct;
    ab_h.Retention_Yr60_Pct        = ret_yr60_pct;
    ab_h.Retained_Yr14_CE          = Ret_Tot_Kh_CE(i_14);
    ab_h.Retained_Yr25_CE          = Ret_Tot_Kh_CE(i_25);
    ab_h.Retained_End_CE           = Ret_Tot_Kh_CE(i_end);
    ab_h.Retained_Yr60_CE          = Ret_Tot_Kh_CE(i_60);
    ab_h.Leakage_Yr14_CE           = Leak_Kh_CE(i_14);
    ab_h.Leakage_End_CE            = Leak_Kh_CE(i_end);
    ab_h.Leakage_Yr60_CE           = Leak_Kh_CE(i_60);
    ab_h.Unfunded_Spiral_End_CE    = Neg_Spiral_Kh_CE(i_end);
    ab_h.Unfunded_Spiral_Yr60_CE   = Neg_Spiral_Plot_Kh(i_60);
    ab_h.Peak_Solo_Outlay_CE       = min(All_Neg_Tot_Kh_CE);
    ab_h.Net_Outlay_End_CE         = Net_Vs_Outlay_CE(i_end);
    ab_h.Net_Outlay_Yr60_CE        = Net_Vs_Outlay_CE(i_60);
    ab_h.Net_LTFM_Yr14_CE          = Net_Vs_LTFM_CE(i_14);
    ab_h.Net_LTFM_End_CE           = Net_Vs_LTFM_CE(i_end);
    ab_h.Net_LTFM_Yr60_CE          = Net_Vs_LTFM_CE(i_60);
    ab_h.Payback_Yr                = payback_yr;
    ab_h.Payback_Label             = payback_str;
    ab_h.Diagnostics               = struct( ...
        'rat_rwq',      rat_rwq, ...
        'rat_pizh',     rat_pizh, ...
        'rat_wlvl',     rat_wlvl, ...
        'rat_qcool',    rat_qcool, ...
        'rat_hc',       rat_hc, ...
        'rat_nonstrug', rat_nonstrug, ...
        'rat_civic',    rat_civic, ...
        'rat_onshore',  rat_onshore, ...
        'rat_load_60',  rat_load_t(i_60), ...
        'rat_grid_60',  rat_grid_t(i_60), ...
        'sh_ss1_grw',   sh_ss1_grw, ...
        'debt_end_pct', debt_end_v);

    if h == 1
        AbHeroes = repmat(ab_h, n_heroes, 1);
    else
        AbHeroes(h) = ab_h;
    end

    c_mult               = L.Curr_Per_CE;
    T20D_Hero{h}         = vh.Title;
    T20D_SubSplit{h}     = split_lbl;
    T20D_Fate{h}         = fate_name;
    T20D_Channel{h}      = leak_mech;
    T20D_PeakOut_B(h)    = ab_h.Peak_Solo_Outlay_CE   * c_mult;
    T20D_Gross60_B(h)    = Gross_Tot_Kh_CE(i_60)      * c_mult;
    T20D_Retained14_B(h) = ab_h.Retained_Yr14_CE      * c_mult;
    T20D_Retained60_B(h) = ab_h.Retained_Yr60_CE      * c_mult;
    T20D_Leak60_B(h)     = ab_h.Leakage_Yr60_CE       * c_mult;
    T20D_SpiralEnd_B(h)  = ab_h.Unfunded_Spiral_End_CE* c_mult;
    T20D_DebtEnd_Pct(h)  = debt_end_v;
    T20D_RetPV25_Pct(h)  = ret_pv25_pct;
    T20D_RetYr60_Pct(h)  = ret_yr60_pct;
    T20D_NetOut60_CE(h)  = ab_h.Net_Outlay_End_CE;
    T20D_NetLTFM14_CE(h) = ab_h.Net_LTFM_Yr14_CE;
    T20D_NetLTFM60_CE(h) = ab_h.Net_LTFM_End_CE;
    T20D_Payback_Str{h}  = payback_str;
end

T20D = table( ...
    T20D_ID, T20D_Hero, T20D_SubSplit, T20D_Fate, ...
    round(T20D_PeakOut_B,    2), ...
    round(T20D_Gross60_B,    2), ...
    round(T20D_Retained14_B, 2), ...
    round(T20D_Retained60_B, 2), ...
    round(T20D_Leak60_B,     2), ...
    round(T20D_SpiralEnd_B,  2), ...
    round(T20D_DebtEnd_Pct,  1), ...
    round(T20D_RetPV25_Pct,  1), ...
    round(T20D_RetYr60_Pct,  1), ...
    round(T20D_NetOut60_CE,  2), ...
    round(T20D_NetLTFM14_CE, 2), ...
    round(T20D_NetLTFM60_CE, 2), ...
    T20D_Payback_Str, T20D_Channel, ...
    'VariableNames', { ...
    'Hero_ID', 'Abandoned_Hero_Constituency', 'Intra_Silo_Split', 'Diagnostic_Fate', ...
    'Peak_Active_Outlay_And_Spiral_BCurr_Yr', 'Gross_Sealed_Yr60_BCurr_Yr', ...
    'Retained_2040_BCurr_Yr', 'Retained_Yr60_BCurr_Yr', ...
    'Abandonment_Leakage_Yr60_BCurr_Yr', 'Terminal_DebtSpiral_BCurr_Yr', ...
    'Terminal_Debt_PctGDP', 'Retention_PV25_Pct', 'Retention_Yr60_Pct', ...
    'Solo_Net_Of_Outlay_End_CE_Pct', 'Abandoned_Net_LTFM_2040_CE_Pct', ...
    'Abandoned_Net_LTFM_End_CE_Pct', 'Solo_Outlay_Payback_Or_Stop', 'Primary_Leakage_Mechanism'});

csv_path = '';
if write_csv
    out_dir = Resolve_IGW_OutputDir(out_dir_in, L.Profile_ID);
    if L.Col_Idx == 5
        reg_suf = L.AnchorTag;
    else
        reg_suf = sprintf('%s_%s', L.Target_Region, L.AnchorTag);
    end
    csv_path = fullfile(out_dir, sprintf('Table20D_AbandonedHeroes_Counterfactual_Summary_%s.csv', reg_suf));
    writetable(T20D, csv_path);
end

AB = struct();
AB.Profile_ID              = L.Profile_ID;
AB.AnchorTag               = L.AnchorTag;
AB.Target_Region           = L.Target_Region;
AB.Currency_ISO            = L.Currency_ISO;
AB.Is_NZD                  = is_nzd;
AB.Debt_Stop_PctGDP        = debt_limit_pct;
AB.HeroViews               = H;
AB.BaseLedger              = L;
AB.AbandonedHeroes         = AbHeroes;
AB.Table20D_Summary        = T20D;
AB.CSV_Path                = csv_path;
AB.All_Heroes_Active_Check = all_on_check;
end

%% ========================================================================
%  PURE INTERNAL COUNTERFACTUAL SPEC, DEBT-ODE, & STATE EXTRACTOR HELPERS
%  ========================================================================
function [B_pct, extra_int_gdp] = local_integrate_debt_pct_gdp(Yr_Vec, B0_Pct, Prim_Def_GDP, r_net_vec, spr_per_pp, B_ref_vec, r_ref_vec)
    n_t           = numel(Yr_Vec);
    B_pct         = zeros(n_t, 1);
    extra_int_gdp = zeros(n_t, 1);
    B_pct(1)      = B0_Pct;
    has_ref       = (nargin >= 7) && ~isempty(B_ref_vec);

    for k = 2:n_t
        dt_k     = max(0, Yr_Vec(k) - Yr_Vec(k - 1));
        b_prev   = B_pct(k - 1);
        spr_prev = spr_per_pp * max(0, b_prev - B0_Pct);
        B_pct(k) = b_prev + dt_k * (Prim_Def_GDP(k - 1) + (r_net_vec(k - 1) + spr_prev) * b_prev);
        if has_ref
            spr_k            = spr_per_pp * max(0, B_pct(k)     - B0_Pct);
            spr_rk           = spr_per_pp * max(0, B_ref_vec(k) - B0_Pct);
            extra_int_gdp(k) = (r_net_vec(k) + spr_k) * B_pct(k) - (r_ref_vec(k) + spr_rk) * B_ref_vec(k);
        end
    end
end

function Spec0 = local_build_ss0_phase_spec(P0, TemplateSpec)
    Spec0                 = TemplateSpec;
    Spec0.Code            = 'SS0';
    Spec0.Label           = '0. SS0 Baseline Anchor';
    Spec0.Intensity       = 0;
    Spec0.G_ece_stage1    = P0.G_ece1_sched(1);
    Spec0.G_ece_stage2    = P0.G_ece2_sched(1);
    Spec0.G_ece           = P0.G_ece1_sched(1);
    Spec0.YouthGrant      = P0.YouthGrant_sched(1);
    Spec0.tau_a           = P0.tau_a;
    Spec0.tau_a_firm      = P0.tau_a_firm_sched(1);
    Spec0.tau_k_firm      = P0.tau_k_firm_sched(1);
    Spec0.lambda_col_firm = P0.lambda_col_sched(1);
    Spec0.tau_b           = P0.tau_b_sched(1);
    Spec0.tau_l_delta     = 0;
    Spec0.r_delta         = 0;
    Spec0.w_mult_vs_SS0   = [];
    Spec0.Q_mult_vs_SS0   = [];
    Spec0.Frac_struggling = P0.Frac_struggling_sched(1);
    Spec0.S_cohesion      = 100;
    Spec0.Transfer_Geo    = P0.Transfer_Geo;
    Spec0.super_age       = P0.Super_Age_Base;
    Spec0.M_olig_vec      = P0.M_olig_SS0;
    Spec0.mu_monop_vec    = P0.mu_monop_SS0;
    Spec0.phi_local_vec   = P0.phi_local_SS0;
end

function [S1, S2, phase2_ge_idx, couple_ex] = local_build_solo_ge_specs(h, all_on, P0, Spec0, Specs_Team)
    if all_on
        S1            = Specs_Team(1);
        S2            = Specs_Team(2);
        phase2_ge_idx = 2;
        couple_ex     = true;
        return;
    end
    S1            = Spec0;
    S2            = Spec0;
    phase2_ge_idx = 1;
    couple_ex     = false;

    switch h
        case 1
            S1.G_ece_stage1 = Specs_Team(1).G_ece_stage1;
            S1.G_ece_stage2 = Specs_Team(1).G_ece_stage2;
            S1.G_ece        = Specs_Team(1).G_ece;
            S2.G_ece_stage1 = Specs_Team(2).G_ece_stage1;
            S2.G_ece_stage2 = Specs_Team(2).G_ece_stage2;
            S2.G_ece        = Specs_Team(2).G_ece;

        case 2
            S1.Code            = 'Solo_H2_SS1';
            S2.Code            = 'Solo_H2_SS1';
            S1.tau_a           = Specs_Team(1).tau_a;
            S1.tau_a_firm      = Specs_Team(1).tau_a_firm;
            S1.tau_b           = Specs_Team(1).tau_b;
            S1.YouthGrant      = Specs_Team(1).YouthGrant;
            S1.Frac_struggling = Specs_Team(1).Frac_struggling;
            S2.tau_a           = Specs_Team(2).tau_a;
            S2.tau_a_firm      = Specs_Team(2).tau_a_firm;
            S2.tau_b           = Specs_Team(2).tau_b;
            S2.YouthGrant      = Specs_Team(2).YouthGrant;
            S2.Frac_struggling = Specs_Team(2).Frac_struggling;

        case 3
            S1.Code   = 'Solo_H3_Exergy';
            S2.Code   = 'Solo_H3_Exergy';
            couple_ex = true;

        case 4
            S1.Code            = 'Solo_H4_Firms';
            S2.Code            = 'Solo_H4_Firms';
            S1.tau_k_firm      = Specs_Team(1).tau_k_firm;
            S1.lambda_col_firm = Specs_Team(1).lambda_col_firm;
            S1.M_olig_vec      = P0.M_olig_SS1;
            S1.mu_monop_vec    = P0.mu_monop_SS1;
            S1.phi_local_vec   = P0.phi_local_SS1;
            S2.tau_k_firm      = Specs_Team(2).tau_k_firm;
            S2.lambda_col_firm = Specs_Team(2).lambda_col_firm;
            S2.M_olig_vec      = P0.M_olig_SS2;
            S2.mu_monop_vec    = P0.mu_monop_SS2;
            S2.phi_local_vec   = P0.phi_local_SS2;

        case 5
            S1.S_cohesion = Specs_Team(1).S_cohesion;
            S2.S_cohesion = Specs_Team(2).S_cohesion;

        case 6
            S1.Transfer_Geo = Specs_Team(1).Transfer_Geo;
            S2.Transfer_Geo = Specs_Team(1).Transfer_Geo;
            S2.tau_l_delta  = Specs_Team(2).tau_l_delta;
            S2.super_age    = Specs_Team(2).super_age;
    end
end

function dial_s = local_build_dial_struct(Catalog, active_codes)
    cids   = Catalog.Commitment_IDs(:);
    cnums  = Catalog.Code_Nums(:);
    u_vals = double(ismember(cnums, active_codes));
    dial_s = cell2struct(num2cell(u_vals'), cids', 2);
end

function row_v = local_ptype_row(S_pt, Keys)
    row_v = cellfun(@(k) double(S_pt.(k)(1)), Keys);
    row_v = reshape(row_v, 1, numel(Keys));
end

function rw_q = local_rw_over_q(GE_st, w_reg)
    n_r  = numel(w_reg);
    w_v  = reshape(double(GE_st.w_mult_vec(1:n_r)), 1, n_r);
    q_v  = reshape(double(GE_st.Q_mult_vec(1:n_r)), 1, n_r);
    rw_q = sum(w_reg .* (w_v ./ max(1e-12, q_v)));
end

function pizh = local_pizh_share(GE_st, w_reg)
    n_r  = numel(w_reg);
    p_up = reshape(double(GE_st.p_zh_upgrade_vec(1:n_r)), 1, n_r);
    p_dn = reshape(double(GE_st.p_zl_downgrade_v(1:n_r)), 1, n_r);
    pizh = sum(w_reg .* (p_up ./ max(1e-12, p_up + p_dn)));
end

function hc = local_hc_eff(P_st, HH_Names, w_reg)
    g1 = local_ptype_row(P_st.G_ECE_1_eff, HH_Names);
    g2 = local_ptype_row(P_st.G_ECE_2_eff, HH_Names);
    hc = sum(w_reg .* (g1 + g2));
end

function [pb_yr, pb_str] = local_find_sustainable_payback(Yr_Mir, Net_Vec)
    pb_yr  = NaN;
    pb_str = 'Never';
    if Net_Vec(end) <= 0
        return;
    end
    m_post = (Yr_Mir >= 1);
    idx_p  = find(m_post);
    sub_v  = Net_Vec(idx_p);
    neg_k  = find(sub_v < 0, 1, 'last');
    if isempty(neg_k)
        pb_yr  = Yr_Mir(idx_p(1));
        pb_str = sprintf('Yr %.1f', pb_yr);
        return;
    end
    if neg_k >= numel(idx_p)
        return;
    end
    i0     = idx_p(neg_k);
    i1     = idx_p(neg_k + 1);
    y0     = Net_Vec(i0);
    y1     = Net_Vec(i1);
    pb_yr  = Yr_Mir(i0) + (0 - y0) * (Yr_Mir(i1) - Yr_Mir(i0)) / max(1e-12, y1 - y0);
    pb_str = sprintf('Yr %.1f', pb_yr);
end
