function Out = Compute_5Sector_Exergy_Equilibrium(Params, RegimeCode, Opts)
%% PURE 5-SECTOR SMALL OPEN ECONOMY, 2-NODE HVDC BIOPHYSICAL EXERGY & EXTERNAL BALANCE SOLVER
% File: src/models/Compute_5Sector_Exergy_Equilibrium.m
% Implements Unified 5-Sector SOE & 2-Node North/South Exergy Outer-Loop Closure
% (Document 2A §2.3-2.5, 100% vectorized, 0 time loops):
%   - Keen, Ayres & Standish (2019) Second-Law exergy activation (e_N = 0.88 vs e_F = 0.30, sigma_KL_X = 0.07)
%   - Labrousse & Perdereau (2026) multi-region dual-fuel substitution & fossil import bill
%   - 2-Node (North, South) electricity/exergy balance coupled across a capacity-constrained
%     inter-island / trunk HVDC corridor (T_S_to_N, quadratic loss, shadow price mu_HVDC >= 0),
%     SS0 hyperscale datacenter load schedules (DC_Load_Sched_N, DC_Load_Sched_S), and
%     independent regional conditionality sliders (phi_DC_N, phi_DC_S in [0, 1]^2) governing
%     developer-funded renewable firming additionality and dry-year interruptibility.
%   - Exact Zero-Wedge / Unbinding-HVDC Parity Invariant: setting DC_Load_Sched_N = 0,
%     DC_Load_Sched_S = 0, and HVDC_Cap = Inf recovers the 1-node exergy equilibrium to 1e-12.
%   - 5-Sector output & labor allocation (S1 Primary, S2 Weightless z_h, S3 Market Non-Tradable & Grid,
%     S4A Capacitating vs Reactive Civic Co-Production, S4B Waters/Roads Capital, S5 Sovereign Defence)
%   - Balance of Payments, Real Exchange Rate (p_N_rel), & Schmitt-Grohe/Uribe debt-elastic spread r_t.
%   - Sub-Wave 7C Exogenous Shock & Contingent Stabilizer Coupling:
%       Opts.ExogShocks = struct('HC_Realization_Lag', 0, 'S4A_Poaching_Shock', 0, ...
%           'World_Fossil_Spike', 0, 'Dry_Hydro_Shock', 0, 'Export_ToT_Hit', 0, 'World_Rate_Shock_bps', 0)
%       Opts.Enable_Contingent_Stabilizers (logical, default false when unshocked; attenuates shocks via K01..K15 remedies)

if nargin < 1 || isempty(Params) || ~isfield(Params, 'Profile_ID')
    Params = Configure_Model_Params(struct('dt', 3));
end
if nargin < 2 || isempty(RegimeCode)
    RegimeCode = 'Phase2_Reform';
end
if nargin < 3 || isempty(Opts)
    Opts = struct();
end

DataSpec_Mode = '4reg';
if isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
    DataSpec_Mode = char(Params.Spatial_Mode);
end
DataSpec_Ref = Load_Empirical_Profile(Params.Profile_ID, DataSpec_Mode);
SecSpec      = Load_Sectoral_Exergy_Spec(DataSpec_Ref);
Ex           = SecSpec.Exergy;
NDC          = SecSpec.NDC;
SOE          = SecSpec.SOE;
MT           = SecSpec.MacroSector_Table;

% Resolve spatial topology & 2-node (North=1, South=2) incidence weights:
if isfield(Params, 'Regions') && ~isempty(Params.Regions)
    Topo = Resolve_Region_Topology(Params);
else
    Topo = Resolve_Region_Topology(DataSpec_Ref);
end

% Parse optional exogenous shocks (all 0.0 by default -> exact Wave 6 baseline when DC wedge = 0 & HVDC = Inf):
Shk      = get_substruct(Opts, 'ExogShocks');
s_hc     = max(0.0, get_val(Shk, 'HC_Realization_Lag',   0.0)); % 1.0 = 35% slower cohort skill exit
s_staff  = max(0.0, get_val(Shk, 'S4A_Poaching_Shock',   0.0)); % 1.0 = severe trans-Tasman S4A staffing raid
s_oil    = max(0.0, get_val(Shk, 'World_Fossil_Spike',   0.0)); % 1.0 = +60% world oil/gas price spike
s_hydro  = max(0.0, get_val(Shk, 'Dry_Hydro_Shock',      0.0)); % 1.0 = multi-year dry-hydro thermal peaking surge
s_tot    = max(0.0, get_val(Shk, 'Export_ToT_Hit',       0.0)); % 1.0 = -12% Sector 1 commodity / CBAM terms-of-trade hit
s_rbps   = max(0.0, get_val(Shk, 'World_Rate_Shock_bps', 0.0)); % e.g. 180 = +180 bps world interest rate shock

stab_on    = logical(get_val(Opts, 'Enable_Contingent_Stabilizers', 0.0));
enable_ndc = logical(get_val(Opts, 'Enable_NDC', get_val(Params, 'Enable_NDC', 0.0)));

% Automatic stabilizer attenuation factors when Two-Key + K01..K15 remedies are active:
eff_hc    = s_hc    * (1.0 - 0.42 * stab_on); % K02/K07 Tuakana & Joiner coaching surge
eff_staff = s_staff * (1.0 - 0.62 * stab_on); % K04 S4A Kaiako/nurse rent & pay parity indexing
eff_oil   = s_oil   * (1.0 - 0.45 * stab_on); % K12 accelerated CERF heat-pump/EV substitution
eff_hydro = s_hydro * (1.0 - 0.58 * stab_on); % K12/K15 front-loaded K_N renewable overbuild & demand response
eff_tot   = s_tot   * (1.0 - 0.48 * stab_on); % K12 S1->S2 weightless export & Clean-Green diversification
eff_rbps  = s_rbps  * (1.0 - 0.40 * stab_on); % K15 70/30 Sovereign Debt-Sinking buffer

% Column time vector [T x 1] (default 2026..2086 for backward-compatible [61x1] callers;
% Opts.Start_Year = 2023 enables 2023 pre-coalition vs. 2026 post-coalition [64x1] window):
start_yr  = round(get_val(Opts, 'Start_Year', 2026.0));
end_yr    = round(get_val(Opts, 'End_Year',   2086.0));
launch_yr = round(get_val(Opts, 'Reform_Launch_Year', start_yr));
Years     = (start_yr:1:end_yr)';
T_len     = numel(Years);
t_col     = Years - start_yr;
t_ref_col = max(0.0, Years - launch_yr);
tau_60    = t_col / 60.0;

% Shock time-profiles [T x 1] (multi-year macro episodes + persistent structural tail):
oil_pulse   = eff_oil   * (0.45 + 0.55 * exp(-((t_col - 6.5)  / 4.5) .^ 2));
hydro_pulse = eff_hydro * (0.40 + 0.60 * exp(-((t_col - 6.0)  / 3.8) .^ 2));
tot_pulse   = eff_tot   * (0.55 + 0.45 * exp(-((t_col - 10.0) / 6.0) .^ 2));
rate_pulse  = (eff_rbps / 10000.0) * (0.50 + 0.50 * exp(-((t_col - 12.0) / 6.5) .^ 2));

% Resolve regime dials [ref_prog, clean_prog, civic_dial, def_dial, priv_dial, aust_drag]:
[ref_s, clean_s, civic_s, def_s, priv_s, aust_s] = resolve_regime_dials(RegimeCode, Params, Opts);

% Smooth transition S-curves [T x 1]:
% When launch_yr == start_yr (default 2026), t_ref_col == t_col identically (zero drift vs Wave 6/NS2!).
% When start_yr == 2023 and launch_yr == 2026, reform S-curves stay 0 during 2023..2025 while pre-2026
% coalition austerity/stop-go shocks (Opts.PreLaunch_Coalition_Shock) accumulate into the 2026 starting state.
tau_p1     = 11.0 * (1.0 + 0.35 * eff_hc + 0.25 * eff_staff);
ss2_lag    = 20.0 + 4.5 * eff_hc + 3.0 * eff_staff + 2.5 * (eff_rbps / 180.0) * stab_on;
w_p1_hist  = 1.0 - exp(-t_col / tau_p1);
w_p1_ref   = (Years >= launch_yr) .* (1.0 - exp(-t_ref_col / tau_p1));
w_p2_ref   = (t_ref_col >= ss2_lag) .* (1.0 - exp(-max(0.0, t_ref_col - ss2_lag) / 9.5));
if launch_yr == start_yr
    w_p1       = w_p1_hist;
    w_p2       = (t_col >= ss2_lag) .* (1.0 - exp(-max(0.0, t_col - ss2_lag) / 9.5));
    w_ref      = ref_s   * (0.55 * w_p1 + 0.45 * w_p2);
    w_clean    = clean_s * (1.0 ./ (1.0 + exp(-(t_col - 7.5) / 4.2))) .* (1.0 + 0.14 * stab_on * min(1.5, s_oil + s_hydro));
    w_def      = def_s   * (1.0 - exp(-t_col / 4.5));
    aust_eff_t = aust_s  * ones(T_len, 1);
else
    % Pre-launch history (Years <= launch_yr) shares exact SS0_LTFM (aust = 0.45, policy = 0) path
    % so SS0 and Reform_2026 are bit-identical (0.000e+00) across 2023..2026!
    w_p1       = w_p1_ref;
    w_p2       = w_p2_ref;
    w_ref      = ref_s * (0.55 * w_p1_ref + 0.45 * w_p2_ref);
    w_clean    = (Years > launch_yr) .* clean_s .* (1.0 ./ (1.0 + exp(-(t_ref_col - 7.5) / 4.2))) ...
               .* (1.0 + 0.14 * stab_on * min(1.5, s_oil + s_hydro));
    w_def      = def_s * (1.0 - exp(-t_ref_col / 4.5));
    w_post_bl  = 1.0 - exp(-t_ref_col / 6.0);
    aust_eff_t = 0.45 + (aust_s - 0.45) * w_post_bl;
end
w_clean = min(1.12, w_clean);

%% 1A. RESOLVE 2-NODE HVDC & DATACENTER OVERLAY PARAMETERS (Opts overrides -> Params -> DataSpec)
eg_ds = DataSpec_Ref.Energy_Grid_Overlay;
if isfield(Params, 'Grid_Node_Labels') && ~isempty(Params.Grid_Node_Labels)
    node_labels = Params.Grid_Node_Labels(:)';
else
    node_labels = eg_ds.Grid_Node_Labels(:)';
end
if isfield(Opts, 'Primary_Hydro_Export_Direction') && ~isempty(Opts.Primary_Hydro_Export_Direction)
    hydro_dir = upper(strtrim(char(Opts.Primary_Hydro_Export_Direction)));
elseif isfield(Params, 'Primary_Hydro_Export_Direction') && ~isempty(Params.Primary_Hydro_Export_Direction)
    hydro_dir = upper(strtrim(char(Params.Primary_Hydro_Export_Direction)));
else
    hydro_dir = upper(strtrim(char(eg_ds.Primary_Hydro_Export_Direction)));
end

dc_sched_N = expand_dc_sched(get_vec_override(Opts, Params, eg_ds, 'DC_Load_Sched_N'));
dc_sched_S = expand_dc_sched(get_vec_override(Opts, Params, eg_ds, 'DC_Load_Sched_S'));
phi_DC_N   = min(1.0, max(0.0, get_scalar_override(Opts, Params, eg_ds, 'phi_DC_N')));
phi_DC_S   = min(1.0, max(0.0, get_scalar_override(Opts, Params, eg_ds, 'phi_DC_S')));

cap_s2n_0  = max(0.0, get_scalar_override(Opts, Params, eg_ds, 'HVDC_Cap_S2N_Share'));
cap_n2s_0  = max(0.0, get_scalar_override(Opts, Params, eg_ds, 'HVDC_Cap_N2S_Share'));
if isfield(Opts, 'HVDC_Cap_MW') && ~isempty(Opts.HVDC_Cap_MW) && isinf(double(Opts.HVDC_Cap_MW))
    cap_s2n_0 = Inf;
    cap_n2s_0 = Inf;
end
hvdc_loss_quad = max(0.0, get_scalar_override(Opts, Params, eg_ds, 'HVDC_Loss_Quad'));

% Exogenous hyperscale & AI-compute load trajectories [T x 1] (as shares of base national grid capacity):
% Smoothly interpolates [SS0_2026, Mid_2046, SS2_2086] anchor schedule regardless of policy regime!
w_dc_mid   = 1.0 - exp(-t_col / 9.0);
w_dc_late  = (t_col >= 18.0) .* (1.0 - exp(-max(0.0, t_col - 18.0) / 14.0));
DC_Share_N = max(0.0, dc_sched_N(1) + (dc_sched_N(2) - dc_sched_N(1)) * w_dc_mid + (dc_sched_N(3) - dc_sched_N(2)) * w_dc_late);
DC_Share_S = max(0.0, dc_sched_S(1) + (dc_sched_S(2) - dc_sched_S(1)) * w_dc_mid + (dc_sched_S(3) - dc_sched_S(2)) * w_dc_late);
DC_Share_Tot_t = DC_Share_N + DC_Share_S;

% Decompose datacenter load into developer-backed firming additionality (phi_DC * DC)
% vs. unbacked grid-riding demand ((1 - phi_DC) * DC), plus dry-year interruptibility:
DC_Backed_N_t   = phi_DC_N * DC_Share_N;
DC_Backed_S_t   = phi_DC_S * DC_Share_S;
DC_Unbacked_N_t = (1.0 - phi_DC_N) * DC_Share_N;
DC_Unbacked_S_t = (1.0 - phi_DC_S) * DC_Share_S;
DC_Backed_Tot_t   = DC_Backed_N_t   + DC_Backed_S_t;
DC_Unbacked_Tot_t = DC_Unbacked_N_t + DC_Unbacked_S_t;

% Interruptible compute load shed during dry-hydro episodes when phi_DC > 0:
dry_ep_mask      = min(1.0, 0.25 + 0.75 * hydro_pulse);
DC_Interrupt_N_t = 0.55 * phi_DC_N * DC_Share_N .* dry_ep_mask .* (0.35 + 0.65 * hydro_pulse);
DC_Interrupt_S_t = 0.55 * phi_DC_S * DC_Share_S .* dry_ep_mask .* (0.35 + 0.65 * hydro_pulse);

%% 1B. BIOPHYSICAL EXERGY, 2-NODE SUPPLY/DEMAND & CAPACITY-CONSTRAINED HVDC EQUILIBRIUM
e_N       = Ex.e_N_elec;
e_F       = Ex.e_F_fossil;
K_N_base  = Ex.K_N_Grid_Init_BCurr * (1.0 + 1.15 * w_clean + 0.25 * w_ref ...
          + 0.18 * stab_on * min(1.5, s_hydro + s_oil) * w_p1 - 0.18 * max(0, -priv_s) * w_p1);

% Developer-funded PPA renewable firming additionality (adds dedicated K_N at e_N without S4B fiscal crowd-out):
dK_N_DC_N_t = Ex.K_N_Grid_Init_BCurr * (1.08 * DC_Backed_N_t);
dK_N_DC_S_t = Ex.K_N_Grid_Init_BCurr * (1.08 * DC_Backed_S_t);
K_N_t       = K_N_base + dK_N_DC_N_t + dK_N_DC_S_t;

% Nodal baseline demand shares from regional population & firm activity mapped onto [North, South]
% (uses separate Pop & Firm incidence matrices so 4reg and 5reg conserve nodal demand to 1e-16
% even when Rural_North_Pop_Split != Rural_North_Firm_Split):
node_pop_sh  = (Topo.Node_Incidence_2xN      * Topo.Pop_Shares(:))';
node_firm_sh = (Topo.Node_Firm_Incidence_2xN * Topo.Firm_Shares(:))';
node_dem_sh  = 0.55 * node_pop_sh + 0.45 * node_firm_sh;
node_dem_sh  = node_dem_sh / sum(node_dem_sh); % [1 x 2] = [d_N0, d_S0], sums to 1
d_N0         = node_dem_sh(1);
d_S0         = node_dem_sh(2);

% Baseline nodal hydro/renewable generation shares aligned with Primary_Hydro_Export_Direction:
% Under zero DC wedge and unbinding HVDC, structural baseline flow carries the natural hydro surplus
% (S2N across Cook Strait in NZ; N2S from Kemijoki/Oulujoki to Southern Finland in FI):
is_s2n_primary = strcmp(hydro_dir, 'S2N');
if is_s2n_primary
    struct_cap_0  = double(eg_ds.HVDC_Cap_S2N_Share(1));
    nat_surplus_0 = min(0.82 * (1.0 - d_S0), 0.78 * struct_cap_0);
    g_S0 = min(0.92, d_S0 + nat_surplus_0);
    g_N0 = 1.0 - g_S0;
else
    struct_cap_0  = double(eg_ds.HVDC_Cap_N2S_Share(1));
    nat_surplus_0 = min(0.82 * (1.0 - d_N0), 0.78 * struct_cap_0);
    g_N0 = min(0.92, d_N0 + nat_surplus_0);
    g_S0 = 1.0 - g_N0;
end

% Dry-hydro inflows disproportionately hit the primary hydro-exporting island unless diversified by w_clean + phi_DC:
hydro_hit_exp = 0.16 * hydro_pulse .* (1.0 - 0.45 * min(1.0, w_clean));
if is_s2n_primary
    Gen_N_norm_t = g_N0 * (K_N_base / Ex.K_N_Grid_Init_BCurr) .* (1.0 + 0.10 * min(1.0, w_clean)) + (dK_N_DC_N_t / Ex.K_N_Grid_Init_BCurr);
    Gen_S_norm_t = g_S0 * (K_N_base / Ex.K_N_Grid_Init_BCurr) .* max(0.55, 1.0 - hydro_hit_exp - 0.10 * (g_N0 / max(0.10, g_S0)) * min(1.0, w_clean)) ...
                 + (dK_N_DC_S_t / Ex.K_N_Grid_Init_BCurr);
else
    Gen_S_norm_t = g_S0 * (K_N_base / Ex.K_N_Grid_Init_BCurr) .* (1.0 + 0.10 * min(1.0, w_clean)) + (dK_N_DC_S_t / Ex.K_N_Grid_Init_BCurr);
    Gen_N_norm_t = g_N0 * (K_N_base / Ex.K_N_Grid_Init_BCurr) .* max(0.55, 1.0 - hydro_hit_exp - 0.10 * (g_S0 / max(0.10, g_N0)) * min(1.0, w_clean)) ...
                 + (dK_N_DC_N_t / Ex.K_N_Grid_Init_BCurr);
end
Gen_Tot_norm_t = Gen_N_norm_t + Gen_S_norm_t;

% Nodal electricity demand (normalized to base grid scale, incorporating electrification + net DC load):
base_elec_grow_t = 1.0 + 0.85 * min(1.05, w_clean) + 0.22 * w_ref;
Dem_NonDC_N_t    = d_N0 * base_elec_grow_t;
Dem_NonDC_S_t    = d_S0 * base_elec_grow_t;
Dem_N_norm_t     = Dem_NonDC_N_t + max(0.0, DC_Share_N - DC_Interrupt_N_t);
Dem_S_norm_t     = Dem_NonDC_S_t + max(0.0, DC_Share_S - DC_Interrupt_S_t);
Dem_Tot_norm_t   = Dem_N_norm_t + Dem_S_norm_t;

% Desired unconstrained South-to-North transfer to equalize nodal reserve margins:
%   Gen_S - T_des / Gen_Tot == Dem_S / Dem_Tot  =>  T_des_S2N = Gen_S - Gen_Tot * (Dem_S / Dem_Tot)
T_des_S2N_t = Gen_S_norm_t - Gen_Tot_norm_t .* (Dem_S_norm_t ./ max(1e-12, Dem_Tot_norm_t));

% HVDC transfer capacities expand modestly under Phase 2 clean-grid & public stewardship upgrades:
hvdc_upgrade_mult = 1.0 + 0.35 * min(1.0, w_clean) + 0.12 * max(0.0, priv_s) * w_p1 - 0.10 * aust_eff_t .* tau_60;
Cap_S2N_t         = cap_s2n_0 * hvdc_upgrade_mult;
Cap_N2S_t         = cap_n2s_0 * hvdc_upgrade_mult;

% Capacity-constrained HVDC dispatch & complementary-slackness shadow price mu_HVDC_t >= 0:
T_S2N_t       = min(Cap_S2N_t, max(-Cap_N2S_t, T_des_S2N_t));
cong_S2N_t    = max(0.0,  T_des_S2N_t - Cap_S2N_t);   % > 0 only when S->N link is saturated (T_S2N == +Cap_S2N)
cong_N2S_t    = max(0.0, -T_des_S2N_t - Cap_N2S_t);   % > 0 only when N->S link is saturated (T_S2N == -Cap_N2S)
cong_excess_t = cong_S2N_t + cong_N2S_t;

% Quadratic transmission line losses along active HVDC flow:
finite_cap_ref = Cap_S2N_t;
if ~all(isfinite(finite_cap_ref))
    HVDC_Loss_t = zeros(T_len, 1);
else
    HVDC_Loss_t = hvdc_loss_quad * ((T_S2N_t .^ 2) ./ max(0.05, 0.5 * (Cap_S2N_t + Cap_N2S_t)));
end

% Shadow price on HVDC capacity (mu_HVDC_t == 0 whenever |T_des_S2N| <= Cap; strictly > 0 when binding):
psi_hvdc_shadow = 0.85;
mu_HVDC_t       = psi_hvdc_shadow * cong_excess_t .* (1.0 + 0.65 * hydro_pulse);

% Activate HVDC / DC congestion wedges strictly in proportion to realized congestion excess or active DC load
% so that DC_Load_Sched = 0 & Cap = Inf recovers the 1-node Wave 6 trajectory to exact machine zero (0.00e+00)!
dc_active_flag = double(any(DC_Share_Tot_t > 0));
Nodal_Deficit_N_t = cong_S2N_t + DC_Unbacked_N_t .* (1.0 + 0.80 * hydro_pulse) + 0.5 * dc_active_flag * HVDC_Loss_t;
Nodal_Deficit_S_t = cong_N2S_t + DC_Unbacked_S_t .* (1.0 + 0.80 * hydro_pulse) + 0.5 * dc_active_flag * HVDC_Loss_t;

% Gentailer / grid oligopoly markup trajectory (1-node baseline + nodal scarcity & unbacked DC pressure):
m_grid0      = Ex.M_olig_grid_schedule(1);
m_grid2      = Ex.M_olig_grid_schedule(3);
M_olig_1node = m_grid0 + min(1.0, w_ref) * (m_grid2 - m_grid0) ...
             + 0.14 * hydro_pulse .* (1.0 - 0.55 * min(1.0, w_clean)) ...
             + max(0, -priv_s) * 0.24 * w_p1 - max(0, priv_s) * 0.12 * w_p1;

M_olig_N_t     = M_olig_1node + 0.52 * Nodal_Deficit_N_t + 0.22 * cong_S2N_t - DC_Backed_N_t .* (0.12 + 0.06 * min(1.0, w_clean));
M_olig_S_t     = M_olig_1node + 0.52 * Nodal_Deficit_S_t + 0.22 * cong_N2S_t - DC_Backed_S_t .* (0.12 + 0.06 * min(1.0, w_clean));
M_Olig_Node_Tx2 = [M_olig_N_t, M_olig_S_t];
M_olig_t       = d_N0 * M_olig_N_t + d_S0 * M_olig_S_t;

% Sector 4B public transmission/substation crowd-out from unbacked datacenter connections:
S4B_Grid_Crowd_t = min(0.35, 1.25 * DC_Unbacked_Tot_t + 0.40 * cong_excess_t);

% Electrification & Second-Law exergy multiplier (national & nodal):
fossil_mult_t  = max(0.12, 1.0 - 0.72 * min(1.05, w_clean) + 0.12 * aust_eff_t .* w_p1_hist + 0.18 * DC_Unbacked_Tot_t);
elec_share_inc = max(0.0, 1.0 - fossil_mult_t);
curtail_drag_N = 0.065 * hydro_pulse + 0.045 * oil_pulse .* fossil_mult_t + 0.16 * Nodal_Deficit_N_t;
curtail_drag_S = 0.065 * hydro_pulse + 0.045 * oil_pulse .* fossil_mult_t + 0.16 * Nodal_Deficit_S_t;
curtail_drag   = d_N0 * curtail_drag_N + d_S0 * curtail_drag_S;

exergy_gain_N_t = max(0.72, 1.0 + 0.16 * ((e_N / e_F - 1.0) * elec_share_inc) ./ M_olig_N_t - 0.09 * aust_eff_t .* w_p1_hist - curtail_drag_N);
exergy_gain_S_t = max(0.72, 1.0 + 0.16 * ((e_N / e_F - 1.0) * elec_share_inc) ./ M_olig_S_t - 0.09 * aust_eff_t .* w_p1_hist - curtail_drag_S);
Exergy_Node_Tx2 = [exergy_gain_N_t, exergy_gain_S_t];
exergy_gain_t   = max(0.72, 1.0 + 0.16 * ((e_N / e_F - 1.0) * elec_share_inc) ./ M_olig_t ...
                - 0.09 * aust_eff_t .* w_p1_hist - curtail_drag);

% Map 2-node scarcity markups & exergy gains back onto domestic regions [T x N_reg] via Topo.Node_Incidence_2xN:
M_Olig_Reg_TxN      = M_Olig_Node_Tx2 * Topo.Node_Incidence_2xN;
Exergy_Gain_Reg_TxN = Exergy_Node_Tx2 * Topo.Node_Incidence_2xN;

% Dry-year thermal peaking & imported coal/gas/diesel FX bill (unbacked DC + HVDC congestion force thermal firming;
% conditional phi_DC > 0 sheds compute load in dry years and brings renewable firming):
dry_dc_wedge_t = 0.85 * (d_N0 * Nodal_Deficit_N_t + d_S0 * Nodal_Deficit_S_t) ...
               - 0.35 * (DC_Interrupt_N_t + DC_Interrupt_S_t);
dry_share_t    = max(0.0, (Ex.DryYear_Thermal_Share_SS0 * (1.0 - min(1.0, w_clean)) + Ex.DryYear_Thermal_Share_SS2 * min(1.0, w_clean)) ...
               .* (1.0 + 1.35 * hydro_pulse) + dry_dc_wedge_t);
p_F_mult_t     = 1.0 + 0.60 * oil_pulse;
Fossil_Bill_t  = Ex.Fossil_Import_Bill_SS0_BCurr * p_F_mult_t .* fossil_mult_t .* (1.0 + 0.45 * dry_share_t);

%% 2. PARIS NDC NET EMISSIONS, PINE SATURATION CLIFF (YR 25), & CLEAN-GREEN VS CBAM TERMS-OF-TRADE
e_ndc_1     = NDC.E_NDC_schedule(2);
e_ndc_2     = NDC.E_NDC_schedule(3);
E_NDC_cap_t = 1.00 - (1.00 - e_ndc_1) * (1.0 - exp(-t_col / 8.0)) ...
            - (e_ndc_1 - e_ndc_2) * (t_col >= 10.0) .* (1.0 - exp(-max(0, t_col - 10.0) / 12.0));
kp0         = NDC.kappa_pine_schedule(1);
kappa_pine  = max(0.0, kp0 * (1.0 - 0.75 * min(1.0, w_clean) - 0.25 * w_p2));
S_pine_t    = 0.18 * kappa_pine .* exp(-0.085 * max(0.0, t_col - 25.0));
S_native_t  = (0.14 * min(1.0, w_clean) + 0.06 * max(0, civic_s) * w_p1) .* min(1.0, t_col / 22.0);
E_gross_t   = 1.00 * (0.35 + 0.65 * fossil_mult_t) .* (1.0 - 0.22 * min(1.0, w_clean)) ...
            + 0.05 * hydro_pulse + 0.12 * max(0.0, dry_dc_wedge_t);
E_net_t     = max(0.10, E_gross_t - S_pine_t - S_native_t);
ndc_gap_t   = double(enable_ndc) * max(0.0, E_net_t - E_NDC_cap_t);

theta_ag_t = min(1.0, w_clean);
if Topo.Is_5Reg
    tot_reg_w  = [0.120, 0.120, 0.095, 0.045, 0.030];
    r_n_sh     = Topo.Rural_North_Pop_Split;
    s1_reg_w   = [0.46 * r_n_sh; 0.46 * (1.0 - r_n_sh); 0.30; 0.14; 0.10];
else
    tot_reg_w  = [0.120, 0.095, 0.045, 0.030];
    s1_reg_w   = [0.46; 0.30; 0.14; 0.10];
end
Pi_trade_TxN = max(0.68, 1.0 + theta_ag_t * NDC.pi_green_reg(:)' - ndc_gap_t * NDC.chi_CBAM_reg(:)' ...
             - tot_pulse * tot_reg_w);
Pi_trade_S1  = Pi_trade_TxN * s1_reg_w;
if Topo.Is_5Reg
    Pi_trade_Tx4 = Pi_trade_TxN * (Topo.P_pop_to_4');
else
    Pi_trade_Tx4 = Pi_trade_TxN;
end

mt_base_tot        = sum(NDC.MtCO2e_2025_reg);
NDC_Outflow_BNZD_t = double(enable_ndc) * mt_base_tot * ndc_gap_t .* (NDC.p_NDC_intl_BCurr_per_Mt * (1.012 .^ t_col));

%% 3. FIVE-SECTOR LABOR REALLOCATION (INTERNAL SECTOR 4A REACTIVE -> CAPACITATING RELEASE) & OUTPUT [T x 6]
L0_row = MT.Paid_kFTE(:)';
Y0_row = MT.Annual_Spend_BCurr(:)';

ST        = SecSpec.SubSector_Table;
idx_hlth  = find(strcmp(ST.SubSector_ID, 'S4A1_Health_SocialCare'), 1);
idx_just  = find(strcmp(ST.SubSector_ID, 'S4A4_Justice_OT_Remed'),  1);
L_rem_0   = ST.Paid_Workforce_kFTE(idx_just) + SOE.Health_Reactive_Share_SS0 * ST.Paid_Workforce_kFTE(idx_hlth);
Y_rem_0   = ST.Annual_Spend_BCurr(idx_just)  + SOE.Health_Reactive_Share_SS0 * ST.Annual_Spend_BCurr(idx_hlth);

rem_compress_t  = min(1.35, max(0.22, 1.0 - 0.76 * w_ref ./ (1.0 + 0.28 * eff_hc + 0.22 * eff_staff) + 0.28 * aust_eff_t .* tau_60));
L_S4A_rem_t     = L_rem_0 * rem_compress_t;
L_released_t    = max(0.0, L_rem_0 - L_S4A_rem_t);

poach_drain_kfte = 34.0 * eff_staff * (1.0 - exp(-t_col / 6.0));
skill_pool_mult  = max(0.75, 1.0 + 0.24 * w_ref ./ (1.0 + 0.25 * eff_hc) ...
                 + 0.04 * max(0, civic_s) * w_p1 - 0.08 * eff_staff - 0.14 * aust_eff_t .* tau_60);

L_S5_t   = L0_row(6) * (1.0 + 0.95 * w_def);
def_pull = max(0.0, L_S5_t - L0_row(6));
unbuf_def_crowd = max(0.0, def_pull - 0.35 * L_released_t) .* (1.0 - 0.75 * w_ref);

L_S1_t   = L0_row(1) * (1.0 - 0.06 * tau_60 + 0.04 * w_ref - 0.03 * tot_pulse);
L_S2_t   = max(120.0, L0_row(2) * (1.0 + 0.62 * w_ref + 0.08 * max(0, civic_s) * w_p1 ...
         + 0.06 * stab_on * eff_tot * w_p1 - 0.12 * eff_hc - 0.22 * aust_eff_t .* tau_60) ...
         + 0.45 * L_released_t - 0.55 * unbuf_def_crowd - 0.35 * poach_drain_kfte);
L_S3_t   = L0_row(3) * (1.0 + 0.08 * tau_60 - 0.04 * w_ref);
L_S4A_cap_t = max(220.0, (L0_row(4) - L_rem_0) * (1.0 + 0.22 * w_ref - 0.12 * aust_eff_t .* w_p1_hist) ...
            + 0.45 * L_released_t - 0.65 * poach_drain_kfte);
L_S4A_t  = L_S4A_cap_t + L_S4A_rem_t;
% Unbacked datacenter transformer/substation works divert S4B civil-engineering capacity from Three Waters/roads:
L_S4B_t  = L0_row(5) * (1.0 + 0.18 * w_ref + 0.10 * max(0, priv_s) * w_p1 - 0.10 * aust_eff_t .* w_p1_hist) ...
         - 0.20 * unbuf_def_crowd;

Paid_kFTE_Tx6 = [L_S1_t, L_S2_t, L_S3_t, L_S4A_t, L_S4B_t, L_S5_t];

Vol_Civic_kFTE_t = SecSpec.Civic_Volunteer_kFTE * max(0.55, 1.0 + 0.18 * w_ref + 0.28 * civic_s * w_p1 ...
                 - 0.07 * (eff_oil + eff_staff) - 0.24 * aust_eff_t .* tau_60);
Care_Home_kFTE_t = SOE.Household_Unpaid_Care_kFTE_SS0 * max(0.65, 1.0 + 0.11 * w_ref + 0.06 * min(1.0, w_clean) ...
                 - 0.06 * eff_oil - 0.15 * aust_eff_t .* tau_60);

% Hyperscale datacenter enclave books capital-heavy SNA value-added in S3 (non-tradable colocation/power)
% and S2 (cloud compute), creating an explicit Y_SNA vs. domestic household welfare (Y_ExDC) divergence
% when phi_DC == 0 (high foreign profit/hardware import share, low domestic employment):
gdp_26_bcurr       = get_val(Params, 'GDP_2026_BCurr', get_val(Params, 'GDP_2026_BNZD', 430.0));
DC_Gross_VA_Raw_t  = 0.16 * gdp_26_bcurr * max(0.0, DC_Share_Tot_t - DC_Share_Tot_t(1));
DC_Local_Spill_t   = 0.35 * DC_Backed_Tot_t .* min(1.0, 0.30 + 0.70 * w_ref);

Y_S1_t  = Y0_row(1) * ((L_S1_t / L0_row(1)) .^ 0.68) .* Pi_trade_S1 .* exergy_gain_t .* (1.0 + 0.14 * w_ref);
Y_S2_t  = Y0_row(2) * ((L_S2_t / L0_row(2)) .^ (1.0 + SOE.Arrow_S2_Spillover_Eta)) .* skill_pool_mult ...
        .* exergy_gain_t .* (1.0 + DC_Local_Spill_t) + 0.45 * DC_Gross_VA_Raw_t;
Y_S3_t  = Y0_row(3) * (L_S3_t / L0_row(3)) .* exergy_gain_t .* (1.0 + 0.08 * w_ref - 0.06 * aust_eff_t .* tau_60) ...
        + 0.55 * DC_Gross_VA_Raw_t;

wage_idx_t    = max(0.78, 1.0 + 0.14 * w_ref + 0.04 * (exergy_gain_t - 1.0) - 0.04 * tot_pulse - 0.08 * aust_eff_t .* tau_60);
Y_S4A_cap_SNA = (Y0_row(4) - Y_rem_0) * (L_S4A_cap_t / (L0_row(4) - L_rem_0)) .* wage_idx_t;
Y_S4A_rem_SNA = Y_rem_0 * (L_S4A_rem_t / L_rem_0) .* wage_idx_t;
Y_S4A_SNA_t   = Y_S4A_cap_SNA + Y_S4A_rem_SNA;
Y_S4B_SNA_t   = Y0_row(5) * (L_S4B_t / L0_row(5)) .* wage_idx_t .* (1.0 + 0.15 * w_ref - 0.18 * S4B_Grid_Crowd_t);
Y_S5_SNA_t    = Y0_row(6) * (1.0 + 1.50 * w_def) .* (1.0 + 0.12 * w_ref);

Y_Sector_SNA_Tx6   = [Y_S1_t, Y_S2_t, Y_S3_t, Y_S4A_SNA_t, Y_S4B_SNA_t, Y_S5_SNA_t];
sna_scale          = gdp_26_bcurr / sum(Y_Sector_SNA_Tx6(1, :));
Y_Sector_SNA_Tx6   = Y_Sector_SNA_Tx6 * sna_scale;
Y_SNA_t            = sum(Y_Sector_SNA_Tx6, 2);
DC_Enclave_BCurr_t = DC_Gross_VA_Raw_t * sna_scale;
Y_ExDC_BCurr_t     = Y_SNA_t - DC_Enclave_BCurr_t;

ostrom_mult_t = (SOE.Ostrom_Omega_Paid + (1.0 - SOE.Ostrom_Omega_Paid) * ...
    ((Vol_Civic_kFTE_t / SecSpec.Civic_Volunteer_kFTE) .^ SOE.Ostrom_CoProd_Rho)) .^ (1.0 / SOE.Ostrom_CoProd_Rho);
Y_S4A_Cap_Outcome_t = (Y_S4A_cap_SNA * sna_scale) .* ostrom_mult_t .* (1.0 + 0.22 * w_ref + 0.12 * max(0, civic_s) * w_p1);
Y_S4A_Rem_Regret_t  = (Y_S4A_rem_SNA * sna_scale);

% Wave CR2 Sector 4B Preventive Stewardship vs. Reactive Break-Fix Decomposition
% (strictly additive partitioning of Y_Sector_SNA_Tx6(:, 5); zero mutation of macro SNA/BoP paths):
ib_ds        = DataSpec_Ref.Infrastructure_Baseline;
lg_ds        = DataSpec_Ref.Local_Government_Overlay;
bl0_pct      = get_scalar_override(Opts, Params, ib_ds, 'Renewal_Backlog_Pct');
bl_ss_pct    = get_scalar_override(Opts, Params, lg_ds, 'Backlog_SteadyState_Target_Pct');
bf_cost_mult = max(1.05, get_scalar_override(Opts, Params, lg_ds, 'Reactive_BreakFix_Cost_Mult'));
eta_del0     = get_scalar_override(Opts, Params, ib_ds, 'Delivery_Efficiency_Base');
eta_del_ref  = get_scalar_override(Opts, Params, ib_ds, 'Delivery_Efficiency_Reform');
rev_sh_sched = expand_dc_sched(get_vec_override(Opts, Params, lg_ds, 'Crown_Local_RevShare_Sched'));

pre_coal_shk     = max(0.0, get_val(Opts, 'PreLaunch_Coalition_Shock', 0.0));
coal_ramp_23_26  = pre_coal_shk * min(1.0, max(0.0, (Years - 2023.0) / 3.0));
% Persistent coalition stop-go shock accumulated during 2023..2026 decays only as post-launch stewardship ramps up:
coal_persist_t   = coal_ramp_23_26 .* (1.0 - 0.88 * min(1.0, w_ref));

steward_prog_t   = min(1.0, max(0.0, 0.80 * w_ref + 0.40 * max(0.0, priv_s) * w_p1_ref));
grid_crowd_inc_t = max(0.0, S4B_Grid_Crowd_t - S4B_Grid_Crowd_t(1));
defer_drift_t    = max(0.0, aust_eff_t .* (1.0 - 0.85 * w_ref)) .* (tau_60 .^ 1.18) ...
                 + 0.35 * max(0.0, -priv_s) .* w_p1 + 0.22 * grid_crowd_inc_t + 0.16 * coal_persist_t;
bl_decay_w_t     = 1.0 - exp(-((t_ref_col / 16.5) .^ 1.30));
S4B_Backlog_Pct_t = min(88.0, max(0.75 * bl_ss_pct, ...
    bl0_pct + (85.0 - bl0_pct) * 0.48 * defer_drift_t ...
    - (bl0_pct + (85.0 - bl0_pct) * 0.48 * defer_drift_t - bl_ss_pct) .* (steward_prog_t .* bl_decay_w_t)));
S4B_Backlog_Share_t = S4B_Backlog_Pct_t / 100.0;

S4B_Deliv_Eff_t = min(0.99, max(0.45, ...
    eta_del0 + (eta_del_ref - eta_del0) * steward_prog_t ...
    - 0.10 * max(0.0, aust_eff_t .* (1.0 - w_ref)) .* w_p1_hist - 0.08 * coal_persist_t - 0.12 * grid_crowd_inc_t));

Crown_Local_RevShare_t = min(0.85, max(0.0, ...
    rev_sh_sched(1) ...
    + (rev_sh_sched(2) - rev_sh_sched(1)) * (ref_s * w_p1_ref) ...
    + (rev_sh_sched(3) - rev_sh_sched(2)) * (ref_s * w_p2_ref)));

% Share of Sector 4B gross spend consumed by reactive emergency break-fix OPEX:
% increases convexly with unaddressed renewal backlog and Reactive_BreakFix_Cost_Mult
bl_excess_t       = max(0.0, S4B_Backlog_Share_t - 0.50 * (bl_ss_pct / 100.0));
bf_prem           = bf_cost_mult - 1.0;
react_hazard_t    = bf_prem * (S4B_Backlog_Share_t .^ 1.25) + 0.45 * bf_prem * (bl_excess_t .^ 1.60);
S4B_Reactive_Share_t = min(0.82, max(0.04, react_hazard_t ./ (0.52 + react_hazard_t + 0.55 * steward_prog_t)));

Y_S4B_Tot_BCurr_t        = Y_Sector_SNA_Tx6(:, 5);
Y_S4B_Reactive_BCurr_t   = Y_S4B_Tot_BCurr_t .* S4B_Reactive_Share_t;
Y_S4B_Preventive_BCurr_t = Y_S4B_Tot_BCurr_t - Y_S4B_Reactive_BCurr_t;
% Effective physical renewal & trunk capacity installed per year (penalized by 1/bf_cost_mult on break-fix spend):
Y_S4B_Effective_Cap_BCurr_t = S4B_Deliv_Eff_t .* (Y_S4B_Preventive_BCurr_t + (Y_S4B_Reactive_BCurr_t / bf_cost_mult));

%% 4. EXTERNAL BALANCE OF PAYMENTS, REAL EXCHANGE RATE (p_N_rel), & SCHMITT-GROHE/URIBE SPREAD r_t
% Resolve baseline trade-accounting shares & BoP closure parameters from exergy_and_ndc.yaml (SecSpec.SOE):
s1_exp_sh      = get_scalar_override(Opts, Params, SOE, 'S1_Export_Share');
s2_exp_sh      = get_scalar_override(Opts, Params, SOE, 'S2_Export_Share');
dc_exp_base    = get_scalar_override(Opts, Params, SOE, 'DC_Export_Share_Base');
dc_exp_gain    = get_scalar_override(Opts, Params, SOE, 'DC_Export_Share_PhiGain');
dc_imp_base    = get_scalar_override(Opts, Params, SOE, 'DC_Import_Leak_Base');
dc_imp_cut     = get_scalar_override(Opts, Params, SOE, 'DC_Import_Leak_PhiCut');
base_nonE_sh   = get_scalar_override(Opts, Params, SOE, 'Base_NonEnergy_Imp_Share');
nfa_tb_pass    = get_scalar_override(Opts, Params, SOE, 'NFA_TB_Passthrough');
nfa_floor      = get_scalar_override(Opts, Params, SOE, 'NFA_Floor_OpenLoop');
nfa_cap_ol     = get_scalar_override(Opts, Params, SOE, 'NFA_Cap_OpenLoop');
sp_exp_floor   = get_scalar_override(Opts, Params, SOE, 'Spread_NFA_Exp_Floor');
rer_tb_ol      = get_scalar_override(Opts, Params, SOE, 'RER_TB_Slope_OpenLoop');
rer_grid_slp   = get_scalar_override(Opts, Params, SOE, 'RER_GridMarkup_Slope');

% Foreign-owned GPU/server refresh & profit repatriation offset dc_imp_base of unbacked enclave SNA output
% unless domestic firming & sovereign AI/compute value-capture conditions (phi_DC > 0) are negotiated:
phi_dc_weighted    = (phi_DC_N * DC_Share_N + phi_DC_S * DC_Share_S) ./ max(1e-12, DC_Share_Tot_t);
phi_dc_weighted(DC_Share_Tot_t <= 0) = 0.0;
DC_HW_Import_FX_t  = DC_Enclave_BCurr_t .* (dc_imp_base - dc_imp_cut * phi_dc_weighted);
Def_Imports_BNZD_t = SOE.Defence_Import_Share * Y_Sector_SNA_Tx6(:, 6);

% 70/30 Sovereign Debt-Sinking buffer activates strictly in proportion to realized external shock magnitude:
ext_shk_mag        = min(1.8, 0.5*(s_oil + s_hydro) + s_tot + (s_rbps / 180.0));
debt_sink_shield   = 0.11 * stab_on * ext_shk_mag .* w_p1;

thirlwall_on = logical(get_val(Opts, 'Enable_Thirlwall_Closure', get_val(Params, 'Enable_Thirlwall_Closure', 0.0)));
if ~thirlwall_on
    % Canonical Wave-6 open-loop external block (exact 0-ULP parity):
    Exports_BNZD_t     = s1_exp_sh * Y_Sector_SNA_Tx6(:, 1) + s2_exp_sh * (Y_Sector_SNA_Tx6(:, 2) - 0.45 * DC_Enclave_BCurr_t) ...
                       + (dc_exp_base + dc_exp_gain * phi_dc_weighted) .* DC_Enclave_BCurr_t;
    Base_NonEnergy_t   = base_nonE_sh * Y_ExDC_BCurr_t;
    NonEnergy_Imp_t    = Base_NonEnergy_t + DC_HW_Import_FX_t;
    Trade_Bal_BNZD_t   = Exports_BNZD_t - (Fossil_Bill_t + Def_Imports_BNZD_t + NDC_Outflow_BNZD_t + NonEnergy_Imp_t);
    tb_gdp_delta_t     = (Trade_Bal_BNZD_t ./ Y_SNA_t) - (Trade_Bal_BNZD_t(1) / Y_SNA_t(1));
    NFA_to_GDP_t       = max(nfa_floor, min(nfa_cap_ol, SOE.NFA_to_GDP_Init + cumtrapz(t_col, nfa_tb_pass * tb_gdp_delta_t) ...
                       + debt_sink_shield - 0.14 * rate_pulse * 10.0 - 0.42 * aust_eff_t .* (tau_60 .^ 1.3)));
    r_dom_t            = SOE.r_dom_SS0 + rate_pulse ...
                       + SOE.psi_sov_spread * (exp(max(sp_exp_floor, SOE.NFA_to_GDP_Bar - NFA_to_GDP_t)) - 1.0) ...
                       - (0.0060 + 0.0022 * stab_on * min(1.5, ext_shk_mag)) * w_ref .* w_p2;
    RER_pN_t           = 1.0 + rer_tb_ol * tb_gdp_delta_t + rer_grid_slp * (M_olig_t - m_grid0);
    Thirlwall_Params   = struct('Active', false, 'Thirlwall_pi_nonenergy', 1.0, 'Thirlwall_eta_M_rer', 0.0, ...
                         'Thirlwall_eta_X1_rer', 0.0, 'Thirlwall_eta_X2_rer', 0.0, 'Thirlwall_rer_tb_slope', rer_tb_ol, ...
                         'Thirlwall_gamma_r_crowd', 0.0, 'Thirlwall_NFA_Cap_Upper', nfa_cap_ol);
else
    % Opt-in Closed-Loop Thirlwall SOE Trade Closure (profile-calibrated in exergy_and_ndc.yaml):
    pi_nonenergy  = get_scalar_override(Opts, Params, SOE, 'Thirlwall_pi_nonenergy');
    eta_M_rer     = get_scalar_override(Opts, Params, SOE, 'Thirlwall_eta_M_rer');
    eta_X1_rer    = get_scalar_override(Opts, Params, SOE, 'Thirlwall_eta_X1_rer');
    eta_X2_rer    = get_scalar_override(Opts, Params, SOE, 'Thirlwall_eta_X2_rer');
    rer_tb_slope  = get_scalar_override(Opts, Params, SOE, 'Thirlwall_rer_tb_slope');
    gamma_r_crowd = get_scalar_override(Opts, Params, SOE, 'Thirlwall_gamma_r_crowd');
    nfa_cap_hi    = get_scalar_override(Opts, Params, SOE, 'Thirlwall_NFA_Cap_Upper');

    Y_S2_pre      = Y_Sector_SNA_Tx6(:, 2);
    Y_S3_pre      = Y_Sector_SNA_Tx6(:, 3);
    Xdc_t         = (dc_exp_base + dc_exp_gain * phi_dc_weighted) .* DC_Enclave_BCurr_t;
    M_auton_t     = Fossil_Bill_t + Def_Imports_BNZD_t + NDC_Outflow_BNZD_t + DC_HW_Import_FX_t;
    rer_grid_adj  = rer_grid_slp * (M_olig_t - m_grid0);

    r_dom_t       = SOE.r_dom_SS0 * ones(T_len, 1);
    RER_pN_t      = ones(T_len, 1);

    for iter_out = 1:18
        % Sovereign-spread capital-formation feedback on S2 & S3 (invariant at t=1):
        dr_sp_t        = r_dom_t - r_dom_t(1);
        r_crowd_mult_t = max(0.75, min(1.15, exp(-gamma_r_crowd * dr_sp_t)));
        Y_Sector_SNA_Tx6(:, 2) = Y_S2_pre .* r_crowd_mult_t;
        Y_Sector_SNA_Tx6(:, 3) = Y_S3_pre .* r_crowd_mult_t;
        Y_SNA_t                = sum(Y_Sector_SNA_Tx6, 2);
        Y_ExDC_BCurr_t         = Y_SNA_t - DC_Enclave_BCurr_t;

        X1_0_t     = s1_exp_sh * Y_Sector_SNA_Tx6(:, 1);
        X2_0_t     = s2_exp_sh * (Y_Sector_SNA_Tx6(:, 2) - 0.45 * DC_Enclave_BCurr_t);
        M_base_0_t = base_nonE_sh * Y_ExDC_BCurr_t(1) * ((Y_ExDC_BCurr_t ./ max(1e-12, Y_ExDC_BCurr_t(1))) .^ pi_nonenergy);
        tb_gdp_0   = (X1_0_t(1) + X2_0_t(1) + Xdc_t(1) - (M_base_0_t(1) + M_auton_t(1))) / Y_SNA_t(1);

        % Vectorized Marshall-Lerner Newton solve for RER_pN_t (strictly monotone root, 0 time loops):
        R = RER_pN_t;
        for iter_ml = 1:10
            X_R    = X1_0_t .* (R .^ (-eta_X1_rer)) + X2_0_t .* (R .^ (-eta_X2_rer)) + Xdc_t;
            Mb_R   = M_base_0_t .* (R .^ eta_M_rer);
            TB_R   = X_R - (Mb_R + M_auton_t);
            dtb_R  = (TB_R ./ Y_SNA_t) - tb_gdp_0;
            F_R    = R - (1.0 + rer_tb_slope * dtb_R + rer_grid_adj);
            dTB_dR = -eta_X1_rer * X1_0_t .* (R .^ (-eta_X1_rer - 1.0)) ...
                     -eta_X2_rer * X2_0_t .* (R .^ (-eta_X2_rer - 1.0)) ...
                     -eta_M_rer  * M_base_0_t .* (R .^ (eta_M_rer - 1.0));
            dF_dR  = 1.0 - rer_tb_slope * (dTB_dR ./ Y_SNA_t);
            R_next = max(0.55, min(1.85, R - F_R ./ dF_dR));
            R_next(1) = 1.0;
            if max(abs(R_next - R)) < 1e-12
                R = R_next;
                break;
            end
            R = R_next;
        end
        RER_pN_t         = R;
        Exports_BNZD_t   = X1_0_t .* (R .^ (-eta_X1_rer)) + X2_0_t .* (R .^ (-eta_X2_rer)) + Xdc_t;
        Base_NonEnergy_t = M_base_0_t .* (R .^ eta_M_rer);
        NonEnergy_Imp_t  = Base_NonEnergy_t + DC_HW_Import_FX_t;
        Trade_Bal_BNZD_t = Exports_BNZD_t - (M_auton_t + Base_NonEnergy_t);
        tb_gdp_delta_t   = (Trade_Bal_BNZD_t ./ Y_SNA_t) - tb_gdp_0;

        NFA_to_GDP_t = max(nfa_floor, min(nfa_cap_hi, SOE.NFA_to_GDP_Init + cumtrapz(t_col, nfa_tb_pass * tb_gdp_delta_t) ...
                     + debt_sink_shield - 0.14 * rate_pulse * 10.0 - 0.42 * aust_eff_t .* (tau_60 .^ 1.3)));
        r_dom_new    = SOE.r_dom_SS0 + rate_pulse ...
                     + SOE.psi_sov_spread * (exp(max(sp_exp_floor, SOE.NFA_to_GDP_Bar - NFA_to_GDP_t)) - 1.0) ...
                     - (0.0060 + 0.0022 * stab_on * min(1.5, ext_shk_mag)) * w_ref .* w_p2;
        if max(abs(r_dom_new - r_dom_t)) < 1e-10
            r_dom_t = r_dom_new;
            break;
        end
        r_dom_t = 0.55 * r_dom_new + 0.45 * r_dom_t;
    end
    Thirlwall_Params = struct('Active', true, 'Thirlwall_pi_nonenergy', pi_nonenergy, 'Thirlwall_eta_M_rer', eta_M_rer, ...
                       'Thirlwall_eta_X1_rer', eta_X1_rer, 'Thirlwall_eta_X2_rer', eta_X2_rer, ...
                       'Thirlwall_rer_tb_slope', rer_tb_slope, 'Thirlwall_gamma_r_crowd', gamma_r_crowd, ...
                       'Thirlwall_NFA_Cap_Upper', nfa_cap_hi);
end

if is_s2n_primary
    T_primary_flow_t = T_S2N_t;
    Cap_primary_t    = Cap_S2N_t;
else
    T_primary_flow_t = -T_S2N_t;
    Cap_primary_t    = Cap_N2S_t;
end

Out = struct();
Out.RegimeCode              = RegimeCode;
Out.Years                   = Years;
Out.Macro_Sector_Names      = MT.Macro_Sector';
Out.Paid_kFTE_Tx6           = Paid_kFTE_Tx6;
Out.Vol_Civic_kFTE_t        = Vol_Civic_kFTE_t;
Out.Care_Home_kFTE_t        = Care_Home_kFTE_t;
Out.L_S4A_Released_kFTE     = L_released_t;
Out.Reactive_Compress_Pct   = 100.0 * (1.0 - rem_compress_t);
Out.Y_Sector_SNA_Tx6        = Y_Sector_SNA_Tx6;
Out.Currency_ISO            = SecSpec.Currency_ISO;
Out.Y_SNA_BCurr_t           = Y_SNA_t;
Out.Y_SNA_BNZD_t            = Y_SNA_t;
Out.Y_ExDC_BCurr_t          = Y_ExDC_BCurr_t;
Out.DC_Enclave_SNA_BCurr_t  = DC_Enclave_BCurr_t;
Out.Y_S4A_Cap_Outcome_t     = Y_S4A_Cap_Outcome_t;
Out.Y_S4A_Rem_Regret_t      = Y_S4A_Rem_Regret_t;
Out.S4B_Renewal_Backlog_Pct_t       = S4B_Backlog_Pct_t;
Out.S4B_Delivery_Efficiency_t       = S4B_Deliv_Eff_t;
Out.S4B_Reactive_Cost_Share_t       = S4B_Reactive_Share_t;
Out.Y_S4B_Preventive_BCurr_t        = Y_S4B_Preventive_BCurr_t;
Out.Y_S4B_Reactive_BreakFix_BCurr_t = Y_S4B_Reactive_BCurr_t;
Out.Y_S4B_Effective_Cap_BCurr_t     = Y_S4B_Effective_Cap_BCurr_t;
Out.Crown_Local_RevShare_t          = Crown_Local_RevShare_t;
Out.K_N_Grid_BCurr_t        = K_N_t;
Out.K_N_Grid_BNZD_t         = K_N_t;
Out.K_N_Grid_Base_BCurr_t   = K_N_base;
Out.dK_N_DC_Add_BCurr_Tx2   = [dK_N_DC_N_t, dK_N_DC_S_t];
Out.M_Olig_Grid_t           = M_olig_t;
Out.M_Olig_Node_Tx2         = M_Olig_Node_Tx2;
Out.M_Olig_Reg_TxN          = M_Olig_Reg_TxN;
Out.Exergy_Gain_Mult_t      = exergy_gain_t;
Out.Exergy_Gain_Node_Tx2    = Exergy_Node_Tx2;
Out.Exergy_Gain_Reg_TxN     = Exergy_Gain_Reg_TxN;
Out.Grid_Node_Labels        = node_labels;
Out.Primary_Hydro_Dir       = hydro_dir;
Out.Node_Demand_Weights_1x2 = node_dem_sh;
Out.phi_DC_N                = phi_DC_N;
Out.phi_DC_S                = phi_DC_S;
Out.DC_Load_Share_Tx2       = [DC_Share_N, DC_Share_S];
Out.DC_Backed_Share_Tx2     = [DC_Backed_N_t, DC_Backed_S_t];
Out.DC_Unbacked_Share_Tx2   = [DC_Unbacked_N_t, DC_Unbacked_S_t];
Out.DC_Interrupt_Share_Tx2  = [DC_Interrupt_N_t, DC_Interrupt_S_t];
Out.Gen_Node_Norm_Tx2       = [Gen_N_norm_t, Gen_S_norm_t];
Out.Dem_Node_Norm_Tx2       = [Dem_N_norm_t, Dem_S_norm_t];
Out.T_Desired_S2N_Share_t   = T_des_S2N_t;
Out.T_S_to_N_Share_t        = T_S2N_t;
Out.T_Primary_Flow_Share_t  = T_primary_flow_t;
Out.HVDC_Cap_S2N_Share_t    = Cap_S2N_t;
Out.HVDC_Cap_N2S_Share_t    = Cap_N2S_t;
Out.HVDC_Util_Primary_t     = abs(T_primary_flow_t) ./ max(1e-12, Cap_primary_t);
Out.HVDC_Loss_Share_t       = HVDC_Loss_t;
Out.HVDC_Cong_Excess_t      = cong_excess_t;
Out.mu_HVDC_t               = mu_HVDC_t;
Out.S4B_Grid_Crowd_Share_t  = S4B_Grid_Crowd_t;
Out.Dry_Thermal_Share_t     = dry_share_t;
Out.Fossil_Import_BCurr_t   = Fossil_Bill_t;
Out.Fossil_Import_BNZD_t    = Fossil_Bill_t;
Out.Def_Imports_BCurr_t     = Def_Imports_BNZD_t;
Out.Def_Imports_BNZD_t      = Def_Imports_BNZD_t;
Out.NDC_Outflow_BCurr_t     = NDC_Outflow_BNZD_t;
Out.NDC_Outflow_BNZD_t      = NDC_Outflow_BNZD_t;
Out.Base_NonEnergy_Imp_BCurr_t = Base_NonEnergy_t;
Out.DC_HW_Import_BCurr_t       = DC_HW_Import_FX_t;
Out.Thirlwall_Params           = Thirlwall_Params;
Out.Exports_BCurr_t            = Exports_BNZD_t;
Out.Exports_BNZD_t             = Exports_BNZD_t;
Out.Trade_Balance_BCurr_t   = Trade_Bal_BNZD_t;
Out.Trade_Balance_BNZD_t    = Trade_Bal_BNZD_t;
Out.NFA_to_GDP_t            = NFA_to_GDP_t;
Out.r_Sovereign_t           = r_dom_t;
Out.Spread_Cut_bps_t        = 10000.0 * ((SOE.r_dom_SS0 + rate_pulse) - r_dom_t);
Out.RER_NonTradable_t       = RER_pN_t;
Out.Pi_Trade_Tx4            = Pi_trade_Tx4;
Out.Pi_Trade_TxN            = Pi_trade_TxN;
Out.E_Net_Norm_t            = E_net_t;
Out.E_NDC_Cap_Norm_t        = E_NDC_cap_t;
Out.Wage_Index_t            = wage_idx_t;
Out.Enable_NDC              = enable_ndc;
Out.Topology                = Topo;
Out.SecSpec                 = SecSpec;
end

function [ref_s, clean_s, civic_s, def_s, priv_s, aust_s] = resolve_regime_dials(RegimeCode, Params, Opts)
ref_s = 0.0; clean_s = 0.0; civic_s = 0.0; def_s = 0.0; priv_s = 0.0; aust_s = 0.0;
switch lower(strtrim(char(RegimeCode)))
    case {'ss0', 'ss0_ltfm', 'baseline_2023'}
        aust_s = 0.45;
    case {'domestic_15', 'coalition_2024', 'full_16_commitments'}
        aust_s = 1.00; civic_s = -0.50; priv_s = -0.35;
    case {'ss0_defence_3pct', 'unfunded_defence_3pct'}
        aust_s = 0.55; def_s = 1.00;
    case {'phase2_reform', 'ss2_reform', 'foiling_aotearoa'}
        ref_s = 1.00; clean_s = 1.00; priv_s = 0.50;
    case {'phase2_civic_doc1e', 'arts_enabled_ss2'}
        ref_s = 1.00; clean_s = 1.00; civic_s = 1.00; priv_s = 0.65;
    case {'phase2_defence_3pct', 'reform_plus_defence_3pct'}
        ref_s = 1.00; clean_s = 1.00; civic_s = 0.50; def_s = 1.00; priv_s = 0.50;
    otherwise
        ref_s   = get_val(Opts, 'Ref_Scale',   get_val(Params, 'Reform_Intensity', 0.0));
        clean_s = get_val(Opts, 'Clean_Scale', get_val(Params, 'Clean_Exergy_Scale', ref_s));
        civic_s = get_val(Opts, 'Civic_Scale', get_val(Params, 'Civic_Commitment_Scale', 0.0));
        def_s   = get_val(Opts, 'Def_Scale',   get_val(Params, 'Defence_Posture_Dial', 0.0));
        priv_s  = get_val(Opts, 'Asset_Scale', get_val(Params, 'Asset_Stewardship_Dial', 0.0));
        aust_s  = get_val(Opts, 'Aust_Scale',  0.0);
end
end

function S_sub = get_substruct(S, fn)
if isstruct(S) && isfield(S, fn) && isstruct(S.(fn))
    S_sub = S.(fn);
else
    S_sub = struct();
end
end

function v = get_val(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = double(S.(fn));
else
    v = defv;
end
end

function v = get_scalar_override(Opts, Params, FallbackStruct, fn)
if isstruct(Opts) && isfield(Opts, fn) && ~isempty(Opts.(fn))
    v = double(Opts.(fn)(1));
elseif isstruct(Params) && isfield(Params, fn) && ~isempty(Params.(fn))
    v = double(Params.(fn)(1));
else
    v = double(FallbackStruct.(fn)(1));
end
end

function v = get_vec_override(Opts, Params, FallbackStruct, fn)
if isstruct(Opts) && isfield(Opts, fn) && ~isempty(Opts.(fn))
    v = double(Opts.(fn)(:)');
elseif isstruct(Params) && isfield(Params, fn) && ~isempty(Params.(fn))
    v = double(Params.(fn)(:)');
else
    v = double(FallbackStruct.(fn)(:)');
end
end

function sched3 = expand_dc_sched(raw_vec)
if isscalar(raw_vec)
    sched3 = [raw_vec, raw_vec, raw_vec];
elseif numel(raw_vec) == 3
    sched3 = raw_vec(:)';
else
    error('IGWelfare:InvalidDCLoadSchedule', 'DC_Load_Sched must be scalar or 1x3 [SS0, Mid, SS2], got %d elements.', numel(raw_vec));
end
end
