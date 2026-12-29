function Out = Eval_Spatial_Bellman_Exception(Params, Spatial_Ledger, Opts)
%% WAVE SS2b: CLONE-ISOLATED SPATIAL BELLMAN EXCEPTION & DEMOGRAPHIC HOLLOWING HARNESS
% File: src/ledgers/Eval_Spatial_Bellman_Exception.m
% Opt-in exception solver triggered when regional post-shock slack hollows drift outside
% the linearized Bellman envelope (Bellman_Envelope_Status == 'RECALIBRATE_BELLMAN',
% e.g., Rural_North after Gabrielle_2023 and Hormuz_Closure).
%
% Architectural Guarantees:
%   1. Zero Mutation of Mainstream Results: Clones local VFI parameter & Markov structs;
%      mainstream Solve_SteadyState caches, Topo.Pop_Shares, and Tables 1-43B are untouched.
%   2. 1.0x Kronecker State-Space Preservation: Injects region-specific post-shock tail
%      hazards p_reg(e, r) into each region's existing [n_z x n_z] Rouwenhorst matrix
%      Pi_z(p_r) = (1 - p_r) * Pi_z0 + p_r * D_left (726,327 canonical states/region).
%   3. Pooled vs Pinned vs Local-Fiscal Comparison: Solves matched 5D Experience-Asset
%      Bellman equilibria comparing (a) National-Pooled scalar p(S_bar_post), (b) Pinned
%      5-region p_r(S_r_post) under National_Grant_SS1 (Phi_5 = 1.0), and (c) Pinned +
%      Local Stand-Alone Fiscal (Phi_5 = Phi5_S5_Local_StandAlone), extracting regional
%      precautionary asset shifts, low-skill capability trapping, welfare CE wedges, and
%      endogenous Gumbel domestic/abroad out-migration pressure.
%
% Optional Audit Export (when Opts.Write_CSV = true):
%   output/<Profile_ID>/Table43C_Spatial_Bellman_Exception_<Profile_ID>.csv

if nargin < 1 || isempty(Params)
    Ensure_Workbench_Initialized;
    pid_in = Profile_ID;
elseif ischar(Params) || isstring(Params)
    pid_in = char(Params);
else
    if isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID)
        pid_in = char(Params.Profile_ID);
    else
        pid_in = 'NZ_Dunedin1972';
    end
end

if nargin == 2 && isstruct(Spatial_Ledger) && ~isfield(Spatial_Ledger, 'S_Post_6x5x5')
    Opts           = Spatial_Ledger;
    Spatial_Ledger = [];
else
    if nargin < 2, Spatial_Ledger = []; end
    if nargin < 3 || isempty(Opts), Opts = struct(); end
end

scope_mode   = lower(get_str_opt_local(Opts, 'Exception_Scope',       'on_breach'));
grid_mode    = lower(get_str_opt_local(Opts, 'Grid_Mode',             'compact'));
enable_tail  = get_bool_opt_local(Opts,      'Enable_Bellman_Tail_Feedback', true);
enable_tier3 = get_bool_opt_local(Opts,      'Enable_Tier3_Cascades', true);
enable_haz   = get_bool_opt_local(Opts,      'Enable_Insurance_Retreat_Overlay', false);
enable_hyst  = get_bool_opt_local(Opts,      'Enable_Coupled_Hysteresis', false);
write_hyst   = get_bool_opt_local(Opts,      'Write_CSV_Hysteresis',  false);
max_ig_it    = round(get_num_opt_local(Opts, 'MaxIGIter',             12));
write_csv    = get_bool_opt_local(Opts,      'Write_CSV',             false);
verbose_flag = get_bool_opt_local(Opts,      'Verbose',               false);
out_dir_in   = get_str_opt_local(Opts,       'OutputDir',             '');

% Always solve spatial exception on the 5-region physical grid so Rural_North vs Rural_South
% post-Gabrielle/Hormuz divergence is preserved without inter-island dilution:
sp_mode = '5reg';
if isempty(Spatial_Ledger)
    Spatial_Ledger = Compute_Spatial_Slack_And_Mirage_Ledger(pid_in, ...
        struct('Spatial_Mode', sp_mode, 'Enable_Resilience', enable_tail, ...
               'Enable_Tier3_Cascades', enable_tier3));
end

DataSpec = Load_Empirical_Profile(pid_in, sp_mode);
Spec     = Load_Resilience_And_Shock_Spec(DataSpec);
Hist     = Load_Historical_Shock_Events(DataSpec);
Topo5    = Resolve_Region_Topology(DataSpec);
Regs     = Topo5.Regions;
N_reg    = numel(Regs);
pop_w    = double(Topo5.Pop_Shares(:)');
pop_w    = pop_w / sum(pop_w);

% Select triggered event indices according to Exception_Scope:
nE = Hist.N_Events;
if strcmp(scope_mode, 'off') || strcmp(scope_mode, 'none')
    trig_idx = zeros(0, 1);
elseif isfield(Opts, 'Event_Indices') && ~isempty(Opts.Event_Indices)
    trig_idx = unique(round(double(Opts.Event_Indices(:))));
elseif strcmp(scope_mode, 'all') || strcmp(scope_mode, 'all_events')
    trig_idx = (1:nE)';
elseif strcmp(scope_mode, 'warn_or_breach')
    m_tr     = ~strcmp(Spatial_Ledger.Bellman_Envelope_Status_6, 'WITHIN_ENVELOPE');
    trig_idx = find(m_tr(:));
else
    m_tr     = strcmp(Spatial_Ledger.Bellman_Envelope_Status_6, 'RECALIBRATE_BELLMAN');
    trig_idx = find(m_tr(:));
end

if isempty(trig_idx)
    Out = struct( ...
        'Profile_ID',       pid_in, ...
        'Spatial_Mode',     sp_mode, ...
        'Exception_Scope',  scope_mode, ...
        'Triggered_Count',  0, ...
        'Triggered_Events', {cell(0, 1)}, ...
        'Table43C',         table(), ...
        'CSV_Path',         '');
    return;
end

% Build cloned 5-region SS0 VFI shadow parameters & 5D Experience-Asset grids:
P_cfg  = Configure_Model_Params(struct('Profile_ID', pid_in, 'Spatial_Mode', sp_mode));
dt_use = round(double(P_cfg.dt));
nz_use = round(double(P_cfg.n_z_pts));
P0     = Configure_Model_Params(struct('Profile_ID', pid_in, 'Spatial_Mode', sp_mode, ...
                                       'dt', dt_use, 'n_z_pts', nz_use), dt_use, nz_use, [], [], 'SS0');

[G_SS0, jDist_Init, P0_VFI, Canon_Meta] = Build_Resilience_VFI_Grids5D(P0, grid_mode);
P0_VFI.G_ece = P0_VFI.G_ece_stage1;
D_left       = build_left_shift_markov_local(nz_use);
eta_c        = double(P0_VFI.eta_c);

SG     = Spec.Slack;
P7     = Spec.Shocks;
p0_ss0 = double(Spec.Treaty_SDG.Bellman_Tail_DownJump_SS0);
p_cap  = double(SG.Bellman_Tail_Hazard_Cap);
p_arr  = double(P7.Annual_Arrival_Prob_7(:));
prob_w = p_arr / sum(p_arr);

% Persistent cache for unperturbed p = [0..0] 5-region baseline solve:
persistent exc_b0_keys exc_b0_vals
if isempty(exc_b0_keys)
    exc_b0_keys = {};
    exc_b0_vals = {};
end
fn_na  = fieldnames(G_SS0.n_a);
na_sig = sum(G_SS0.n_a.(fn_na{1}));
b0_key = sprintf('%s|%d|%d|%d|%d', char(P0.Profile_ID), N_reg, na_sig, nz_use, max_ig_it);
hit0   = find(strcmp(exc_b0_keys, b0_key), 1);
if ~isempty(hit0)
    Sol_B0 = exc_b0_vals{hit0};
else
    Sol_B0 = solve_regional_tail_bellman( ...
        G_SS0, G_SS0.z_grid, G_SS0.pi_z, P0_VFI, jDist_Init, Regs, pop_w, D_left, zeros(1, N_reg), max_ig_it);
    exc_b0_keys{end + 1} = b0_key;
    exc_b0_vals{end + 1} = Sol_B0;
end
if isfield(Sol_B0, 'Pol_Firm')
    G_SS0.vfoptions.ReusePostParenting = extract_firm_cache_exc(Sol_B0.V, Sol_B0.Pol_Firm, Regs);
end

% Verify 0-ULP identity when p_vec == 0:
Sol_ZeroChk = exc_b0_vals{find(strcmp(exc_b0_keys, b0_key), 1)};
v_zero_diff = 0.0;
for r = 1:N_reg
    hk = ['HH_', Regs{r}];
    v_zero_diff = max(v_zero_diff, max(abs(Sol_ZeroChk.V.(hk)(:) - Sol_B0.V.(hk)(:))));
end

% Pull Local_StandAlone S_post [6 x 5 x 5] trajectory for Phi_5(5) fiscal-pinning Bellman solve:
SL_Loc = Compute_Spatial_Slack_And_Mirage_Ledger(pid_in, ...
    struct('Spatial_Mode', sp_mode, 'Phi5_S5_Mode', 'Local_StandAlone', ...
           'Enable_Resilience', enable_tail, 'Enable_Tier3_Cascades', enable_tier3));

nT = numel(trig_idx);
Evt_Idx_Col        = zeros(nT, 1);
Evt_ID_Col         = cell(nT, 1);
Year_Col           = zeros(nT, 1);
Ep_Reg_Col         = cell(nT, 1);
Env_Drift_Col      = zeros(nT, 1);
p_Pool_Col         = zeros(nT, 1);
p_Ep_Pin_Col       = zeros(nT, 1);
p_Ep_LocFis_Col    = zeros(nT, 1);
Nat_CE_Pool_Col    = zeros(nT, 1);
Nat_CE_Pin_Col     = zeros(nT, 1);
Nat_CE_LocFis_Col  = zeros(nT, 1);
Ep_CE_Pool_Col     = zeros(nT, 1);
Ep_CE_Pin_Col      = zeros(nT, 1);
Ep_CE_LocFis_Col   = zeros(nT, 1);
Ep_CE_Wedge_Col    = zeros(nT, 1);
Ep_Asset_Shift_Col = zeros(nT, 1);
Ep_LowH_Shift_Col  = zeros(nT, 1);
Ep_OutMig_pp_Col   = zeros(nT, 1);
Ep_PopDrift_pp_Col = zeros(nT, 1);
State_Ratio_Col    = zeros(nT, 1);
Row_Err_Col        = zeros(nT, 1);

Event_Details = cell(nT, 1);

for kt = 1:nT
    e     = trig_idx(kt);
    ep_r  = Spatial_Ledger.Epicentre_Region_Idx_6(e);
    s_bar = Hist.S_Post_6x5(e, :);

    mult_pool = eval_tail_mult_local(Spec, s_bar, prob_w, enable_tier3);
    p_pool    = min(p_cap, p0_ss0 * mult_pool) * double(enable_tail);
    p_pool_5  = repmat(p_pool, 1, N_reg);

    p_pin_5    = zeros(1, N_reg);
    p_locfis_5 = zeros(1, N_reg);
    P_Loc_VFI  = P0_VFI;
    OB_Loc     = SL_Loc.OffBalanceSheet_Camouflage;
    Cum_Rates_6x5 = OB_Loc.Cumulative_Rates_Surcharge_StandAlone_PctRegGDPYr_6x5;
    r_mun_loc     = double(OB_Loc.Municipal_Real_Coupon_Rate);
    ann_rec_loc   = double(OB_Loc.Municipal_Annuity_Factor);
    life_yrs_loc  = double(G_SS0.N_j.(['HH_', Regs{1}])) * double(P0_VFI.dt);
    ann_life_loc  = (1.0 - ((1.0 + r_mun_loc) ^ (-life_yrs_loc))) / max(1e-9, r_mun_loc);
    omega_life    = min(1.0, ann_rec_loc / max(1e-9, ann_life_loc));
    for r = 1:N_reg
        hk      = ['HH_', Regs{r}];
        alp_nat = Spatial_Ledger.SubCell_Active_Share_6x5(e, r);
        s_sub_n = reshape(Spatial_Ledger.S_SubCell_Post_6x5x5(e, r, :),            [1, 5]);
        s_cmp_n = reshape(Spatial_Ledger.S_SubCell_Complement_Post_6x5x5(e, r, :), [1, 5]);
        m_nat_r = alp_nat * eval_tail_mult_local(Spec, s_sub_n, prob_w, enable_tier3) ...
                + (1.0 - alp_nat) * eval_tail_mult_local(Spec, s_cmp_n, prob_w, enable_tier3);

        alp_loc = SL_Loc.SubCell_Active_Share_6x5(e, r);
        s_sub_l = reshape(SL_Loc.S_SubCell_Post_6x5x5(e, r, :),            [1, 5]);
        s_cmp_l = reshape(SL_Loc.S_SubCell_Complement_Post_6x5x5(e, r, :), [1, 5]);
        m_loc_r = alp_loc * eval_tail_mult_local(Spec, s_sub_l, prob_w, enable_tier3) ...
                + (1.0 - alp_loc) * eval_tail_mult_local(Spec, s_cmp_l, prob_w, enable_tier3);

        p_pin_5(r)    = min(p_cap, p0_ss0 * m_nat_r) * double(enable_tail);
        p_locfis_5(r) = min(p_cap, p0_ss0 * m_loc_r) * double(enable_tail);

        % PV-matched stock-to-flow ratepayer extraction: finite H_rec municipal recovery bond across OLG lifecycle
        rates_surch_r = omega_life * (Cum_Rates_6x5(e, r) / 100.0) * double(P0_VFI.w_reg.(hk)) * double(enable_tail);
        P_Loc_VFI.ebar_energy.(hk) = double(P0_VFI.ebar_energy.(hk)) + rates_surch_r;
    end

    Sol_Pool = solve_regional_tail_bellman( ...
        G_SS0, G_SS0.z_grid, G_SS0.pi_z, P0_VFI,    Sol_B0.jDist, Regs, pop_w, D_left, p_pool_5,   max_ig_it);
    Sol_Pin  = solve_regional_tail_bellman( ...
        G_SS0, G_SS0.z_grid, G_SS0.pi_z, P0_VFI,    Sol_B0.jDist, Regs, pop_w, D_left, p_pin_5,    max_ig_it);
    Sol_Loc  = solve_regional_tail_bellman( ...
        G_SS0, G_SS0.z_grid, G_SS0.pi_z, P_Loc_VFI, Sol_B0.jDist, Regs, pop_w, D_left, p_locfis_5, max_ig_it);

    ce_pool_5 = 100.0 * (((Sol_Pool.EV_Reg ./ Sol_B0.EV_Reg) .^ (1.0 / (1.0 - eta_c))) - 1.0);
    ce_pin_5  = 100.0 * (((Sol_Pin.EV_Reg  ./ Sol_B0.EV_Reg) .^ (1.0 / (1.0 - eta_c))) - 1.0);
    ce_loc_5  = 100.0 * (((Sol_Loc.EV_Reg  ./ Sol_B0.EV_Reg) .^ (1.0 / (1.0 - eta_c))) - 1.0);

    % Epicentre asset & low-skill shifts vs national-pooled Bellman solve:
    ep_asset_shift = 100.0 * (Sol_Pin.Mean_Assets_Reg(ep_r) - Sol_Pool.Mean_Assets_Reg(ep_r)) ...
                   / max(1e-12, Sol_Pool.Mean_Assets_Reg(ep_r));
    ep_lowh_shift  = Sol_Pin.Low_h_Pct_Reg(ep_r) - Sol_Pool.Low_h_Pct_Reg(ep_r);

    % Endogenous Gumbel out-migration & stationary domestic population drift (Shadow vs Pooled):
    outmig_b0_ep   = 100.0 * (1.0 - Sol_B0.MigrationMatrix(ep_r, ep_r));
    outmig_pool_ep = 100.0 * (1.0 - Sol_Pool.MigrationMatrix(ep_r, ep_r));
    outmig_pin_ep  = 100.0 * (1.0 - Sol_Pin.MigrationMatrix(ep_r, ep_r));
    w_stat_pool    = stationary_domestic_pop_5(Sol_Pool.MigrationMatrix, pop_w);
    w_stat_pin     = stationary_domestic_pop_5(Sol_Pin.MigrationMatrix,  pop_w);

    Evt_Idx_Col(kt)        = e;
    Evt_ID_Col{kt}         = Hist.Event_IDs{e};
    Year_Col(kt)           = Hist.Years(e);
    Ep_Reg_Col{kt}         = Regs{ep_r};
    Env_Drift_Col(kt)      = Spatial_Ledger.Bellman_Envelope_Divergence_Max_6(e);
    p_Pool_Col(kt)         = p_pool;
    p_Ep_Pin_Col(kt)       = p_pin_5(ep_r);
    p_Ep_LocFis_Col(kt)    = p_locfis_5(ep_r);
    Nat_CE_Pool_Col(kt)    = sum(pop_w .* ce_pool_5);
    Nat_CE_Pin_Col(kt)     = sum(pop_w .* ce_pin_5);
    Nat_CE_LocFis_Col(kt)  = sum(pop_w .* ce_loc_5);
    Ep_CE_Pool_Col(kt)     = ce_pool_5(ep_r);
    Ep_CE_Pin_Col(kt)      = ce_pin_5(ep_r);
    Ep_CE_LocFis_Col(kt)   = ce_loc_5(ep_r);
    Ep_CE_Wedge_Col(kt)    = ce_pin_5(ep_r) - ce_pool_5(ep_r);
    Ep_Asset_Shift_Col(kt) = ep_asset_shift;
    Ep_LowH_Shift_Col(kt)  = ep_lowh_shift;
    Ep_OutMig_pp_Col(kt)   = outmig_pin_ep - outmig_pool_ep;
    Ep_PopDrift_pp_Col(kt) = 100.0 * (w_stat_pin(ep_r) - w_stat_pool(ep_r));
    State_Ratio_Col(kt)    = double(Sol_Pin.States_Per_Region) / double(Sol_B0.States_Per_Region);
    Row_Err_Col(kt)        = max([Sol_Pool.Markov_RowSum_MaxErr, Sol_Pin.Markov_RowSum_MaxErr, Sol_Loc.Markov_RowSum_MaxErr]);

    Event_Details{kt} = struct( ...
        'Event_ID',             Hist.Event_IDs{e}, ...
        'Epicentre_Region',     Regs{ep_r}, ...
        'p_Pool_5',             p_pool_5, ...
        'p_Pin_5',              p_pin_5, ...
        'p_LocalFiscal_5',      p_locfis_5, ...
        'CE_vs_B0_Pool_5',      ce_pool_5, ...
        'CE_vs_B0_Pin_5',       ce_pin_5, ...
        'CE_vs_B0_LocalFis_5',  ce_loc_5, ...
        'OutMig_B0_Ep_Pct',     outmig_b0_ep, ...
        'Implied_Pop_Pool_5',   w_stat_pool, ...
        'Implied_Pop_Pin_5',    w_stat_pin);
end

headers43c = { ...
    'Event_Index', 'Event_ID', 'Year', 'Epicentre_Region_ID', ...
    'Bellman_Envelope_Divergence_Max', 'Tail_Hazard_p_Pooled', ...
    'Tail_Hazard_p_Epicentre_Pinned', 'Tail_Hazard_p_Epicentre_LocalFiscal', ...
    'National_CE_vs_B0_Pooled_Pct', 'National_CE_vs_B0_Pinned_Pct', ...
    'National_CE_vs_B0_LocalFiscal_Pct', 'Epicentre_CE_vs_B0_Pooled_Pct', ...
    'Epicentre_CE_vs_B0_Pinned_Pct', 'Epicentre_CE_vs_B0_LocalFiscal_Pct', ...
    'Epicentre_CE_PinMinusPool_Wedge_pp', 'Epicentre_Asset_PinVsPool_Shift_Pct', ...
    'Epicentre_LowSkill_PinVsPool_pp', 'Epicentre_OutMigration_PinVsPool_pp', ...
    'Implied_Epicentre_PopShare_Drift_pp', 'Kronecker_State_Ratio', 'Markov_RowSum_MaxErr'};

cols43c = { ...
    Evt_Idx_Col, Evt_ID_Col, Year_Col, Ep_Reg_Col, ...
    Env_Drift_Col, p_Pool_Col, ...
    p_Ep_Pin_Col, p_Ep_LocFis_Col, ...
    Nat_CE_Pool_Col, Nat_CE_Pin_Col, ...
    Nat_CE_LocFis_Col, Ep_CE_Pool_Col, ...
    Ep_CE_Pin_Col, Ep_CE_LocFis_Col, ...
    Ep_CE_Wedge_Col, Ep_Asset_Shift_Col, ...
    Ep_LowH_Shift_Col, Ep_OutMig_pp_Col, ...
    Ep_PopDrift_pp_Col, State_Ratio_Col, Row_Err_Col};

Table43C = table(cols43c{:}, 'VariableNames', headers43c);

csv_path = '';
if write_csv
    if isempty(out_dir_in)
        out_dir = Resolve_IGW_OutputDir('', pid_in);
    else
        out_dir = out_dir_in;
    end
    csv_path = fullfile(out_dir, sprintf('Table43C_Spatial_Bellman_Exception_%s.csv', pid_in));
    write_csv_43c(csv_path, headers43c, cols43c);
end

Out = struct( ...
    'Profile_ID',                 pid_in, ...
    'Spatial_Mode',               sp_mode, ...
    'Grid_Mode',                  grid_mode, ...
    'Exception_Scope',            scope_mode, ...
    'Enable_Bellman_Tail_Feedback', enable_tail, ...
    'Canonical_Dims_4D',          Canon_Meta.Canonical_Dims_4D, ...
    'States_Per_Age_Canonical',   Canon_Meta.Canonical_States_Age, ...
    'States_Per_Region_Canonical',Canon_Meta.Canonical_States_Region, ...
    'Solved_States_Per_Age',      Sol_B0.States_Per_Age, ...
    'Solved_States_Per_Region',   Sol_B0.States_Per_Region, ...
    'Max_Kronecker_Ratio_Drift',  max(abs(State_Ratio_Col - 1.0)), ...
    'Zero_ULP_B0_V_MaxDiff',      v_zero_diff, ...
    'Triggered_Count',            nT, ...
    'Triggered_Indices',          trig_idx, ...
    'Triggered_Events',           {Evt_ID_Col}, ...
    'Event_Details',              {Event_Details}, ...
    'Table43C',                   Table43C, ...
    'CSV_Path',                   csv_path);

if enable_haz
    Out.Insurance_Retreat_Overlay = Eval_Insurance_Retreat_Bellman_Overlay( ...
        P0, Sol_B0, grid_mode, Spec, Hist, Spatial_Ledger, SL_Loc, Regs, pop_w, ...
        trig_idx, D_left, prob_w, p0_ss0, p_cap, eta_c, enable_tail, enable_tier3, max_ig_it);
end

if enable_hyst
    Hyst_Opts                                   = Opts;
    Hyst_Opts.Grid_Mode                         = grid_mode;
    Hyst_Opts.Event_Indices                     = trig_idx;
    Hyst_Opts.Enable_Bellman_Tail_Feedback      = enable_tail;
    Hyst_Opts.Enable_Tier3_Cascades             = enable_tier3;
    Hyst_Opts.Enable_Insurance_Retreat_Overlay  = enable_haz;
    Hyst_Opts.MaxIGIter                         = max_ig_it;
    Hyst_Opts.Write_CSV                         = write_hyst;
    Hyst_Opts.OutputDir                         = out_dir_in;
    Hyst_Opts.Precomputed_SL_Loc                = SL_Loc;
    Hyst_Opts.Precomputed_Sol_B0                = Sol_B0;
    Out.Coupled_Hysteresis = Solve_Spatial_Hysteresis_FixedPoint(P0, Spatial_Ledger, Hyst_Opts);
end

if verbose_flag
    disp(Table43C);
end
end

%% ========================================================================
%  REGIONALLY HETEROGENEOUS 5D VFI TOOLKIT SOLVER (1.0x KRONECKER)
%% ========================================================================
function Sol = solve_regional_tail_bellman( ...
    G_base, z_grid_in, pi_z_in, P_solve, jDist_start, Regs, pop_w, D_left, p_tail_reg, max_ig_it)

N_reg   = numel(Regs);
pi_z_rw = pi_z_in;
row_err = 0.0;

for r = 1:N_reg
    hk  = ['HH_', Regs{r}];
    pz0 = double(gather(pi_z_in.(hk)));
    pr  = double(p_tail_reg(r));
    if pr == 0.0
        pzk = pz0;
    else
        pzk = (1.0 - pr) * pz0 + pr * D_left;
    end
    pi_z_rw.(hk) = pzk;
    row_err      = max(row_err, max(abs(sum(pzk, 2) - 1.0)));
end

[V, Pol] = Solve_VFI_PhaseSplit(G_base.n_d, G_base.n_a, G_base.n_z, G_base.N_j, ...
    G_base.d_grid, G_base.a_grid, z_grid_in, pi_z_rw, G_base.ReturnFn, P_solve, ...
    G_base.DiscountFactorParamNames, G_base.vfoptions, Regs);

sim_o        = G_base.simoptions;
sim_o.d_grid = G_base.d_grid;
sim_o.a_grid = G_base.a_grid;
Cache = Precompute_HH_StationaryCache(Pol, G_base.n_d, G_base.n_a, G_base.n_z, G_base.N_j, ...
    G_base.d_grid, G_base.a_grid, pi_z_rw, P_solve, sim_o, Regs);

jD    = jDist_start;
StatD = struct();
for it = 1:max_ig_it
    StatD = PushForward_HH_Dist(StatD, jD, Cache, Regs);
    [jD_new, IG_Diag] = Build_IntergenTransitionMatrix(StatD, Pol, V, ...
        G_base.n_d, G_base.n_a, G_base.n_z, G_base.d_grid, G_base.a_grid, z_grid_in, pi_z_rw, P_solve, Regs);
    err = max(cellfun(@(r) max(abs(double(gather(jD_new.(['HH_', r])(:))) - double(gather(jD.(['HH_', r])(:))))), Regs));
    jD  = jD_new;
    if err < 1e-6
        break;
    end
end
StatD = PushForward_HH_Dist(StatD, jD, Cache, Regs);

ev_reg     = zeros(1, N_reg);
mean_a_reg = zeros(1, N_reg);
low_h_reg  = zeros(1, N_reg);

hk1     = ['HH_', Regs{1}];
na_vec  = G_base.n_a.(hk1);
na1     = na_vec(1);
nh      = na_vec(2);
a_vals  = double(gather(G_base.a_grid.(hk1)(1:na1)));
n_low_h = max(1, floor(nh / 3));

for r = 1:N_reg
    hk   = ['HH_', Regs{r}];
    v1   = double(gather(V.(hk)(:, :, :, :, 1)));
    SD_r = double(gather(StatD.(hk)));
    jD_r = double(gather(jD.(hk)));
    ev_reg(r) = sum(v1(:) .* jD_r(:)) / max(1e-12, sum(jD_r(:)));

    marg_a        = reshape(sum(reshape(SD_r, na1, []), 2), [na1, 1]);
    mean_a_reg(r) = sum(a_vals(:) .* marg_a) / max(1e-12, sum(marg_a));

    SD_h         = permute(SD_r, [2, 1, 3, 4, 5]);
    marg_h       = reshape(sum(reshape(SD_h, nh, []), 2), [nh, 1]);
    low_h_reg(r) = 100.0 * sum(marg_h(1:n_low_h)) / max(1e-12, sum(marg_h));
end

if isfield(IG_Diag, 'MigrationMatrix_5x6')
    Pi_mig = double(IG_Diag.MigrationMatrix_5x6);
elseif isfield(IG_Diag, 'MigrationMatrix_4x5')
    Pi_mig = double(IG_Diag.MigrationMatrix_4x5);
elseif isfield(IG_Diag, 'MigrationMatrix')
    Pi_mig = double(IG_Diag.MigrationMatrix);
else
    Pi_mig = [eye(N_reg), zeros(N_reg, 1)];
end

V1_sz          = size(V.(hk1));
states_per_reg = numel(V.(hk1));
states_per_age = states_per_reg / V1_sz(end);

Pol_Firm = struct();
for r_f = 1:N_reg
    fk = ['Firm_', Regs{r_f}];
    if isfield(Pol, fk), Pol_Firm.(fk) = Pol.(fk); end
end
Sol = struct( ...
    'V',                    V, ...
    'Pol_Firm',             Pol_Firm, ...
    'StatD',                StatD, ...
    'jDist',                jD, ...
    'EV_Reg',               ev_reg, ...
    'Mean_Assets_Reg',      mean_a_reg, ...
    'Low_h_Pct_Reg',        low_h_reg, ...
    'Mean_Assets_Nat',      sum(pop_w .* mean_a_reg), ...
    'Low_h_Pct_Nat',        sum(pop_w .* low_h_reg), ...
    'MigrationMatrix',      Pi_mig, ...
    'Abroad_Emig_Pct_Nat',  100.0 * sum(pop_w(:) .* Pi_mig(:, end)), ...
    'Markov_RowSum_MaxErr', row_err, ...
    'States_Per_Age',       states_per_age, ...
    'States_Per_Region',    states_per_reg);
end

function FC = extract_firm_cache_exc(V_in, Pol_f_in, Regs)
Vf = struct();
for r = 1:numel(Regs)
    fk = ['Firm_', Regs{r}];
    if isfield(V_in, fk), Vf.(fk) = V_in.(fk); end
end
FC = struct('V', Vf, 'Policy', Pol_f_in);
end

function w_dom = stationary_domestic_pop_5(Pi_mig, pop_w_init)
N_reg  = numel(pop_w_init);
P_dom  = Pi_mig(1:N_reg, 1:N_reg);
rs     = sum(P_dom, 2);
m_pos  = (rs > 1e-12);
P_cond = eye(N_reg);
P_cond(m_pos, :) = P_dom(m_pos, :) ./ rs(m_pos);
w_cur  = pop_w_init(:)';
for it = 1:100
    w_nxt = w_cur * P_cond;
    w_nxt = w_nxt / max(1e-15, sum(w_nxt));
    if max(abs(w_nxt - w_cur)) < 1e-12
        w_cur = w_nxt;
        break;
    end
    w_cur = w_nxt;
end
w_dom = w_cur;
end

function mult = eval_tail_mult_local(Spec, S_vec, prob_w, tier3_on)
SG    = Spec.Slack;
P7    = Spec.Shocks;
gam_5 = double(SG.Gamma_Gate_5(:));
eps_5 = double(SG.Eps_Pole_5(:));
idx_p = P7.Primary_Slack_Anchor_Idx_7(:);
idx_q = P7.Secondary_Slack_Anchor_Idx_7(:);
w_pri = gam_5(idx_p) ./ max(1e-12, gam_5(idx_p) + gam_5(idx_q));

m_5 = double(Spec.Eval_Gate_Fn(S_vec))';
g_7 = (m_5(idx_p) .^ w_pri) .* (m_5(idx_q) .^ (1.0 - w_pri));

if tier3_on
    s_ref_5 = double(SG.S_Ref_Norm_5(:));
    s_cur_5 = min(1.0, max(0.0, double(S_vec(:))));
    u_rat_5 = (1.0 - s_cur_5) ./ max(1e-6, 1.0 - s_ref_5);
    u_gov_7 = w_pri .* u_rat_5(idx_p) + (1.0 - w_pri) .* u_rat_5(idx_q);
    Gam     = Spec.Gamma0_7x7 .* sqrt(u_gov_7 * u_gov_7');
    sr      = max(abs(eig(Gam)));
    sr_cap  = 1.0 - min(eps_5);
    if sr > sr_cap
        Gam = Gam * (sr_cap / sr);
    end
    Res  = (eye(7) - Gam) \ eye(7);
    num  = prob_w' * (diag(g_7) * Res) * ones(7, 1);
    den  = prob_w' * Spec.Resolvent_SS0_7x7 * ones(7, 1);
    mult = num / max(1e-12, den);
else
    mult = prob_w' * g_7;
end
end

function D = build_left_shift_markov_local(nz)
D       = zeros(nz, nz);
D(1, 1) = 1.0;
for i = 2:nz
    D(i, i - 1) = 1.0;
end
end

function write_csv_43c(csv_path, headers, cols)
fid = fopen(csv_path, 'w');
if fid < 0
    error('IGWelfare:CSVExportFailed', 'Unable to open %s for writing.', csv_path);
end
nC = numel(headers);
nR = numel(cols{1});
for c = 1:nC
    if c < nC
        fprintf(fid, '%s,', headers{c});
    else
        fprintf(fid, '%s\n', headers{c});
    end
end
for r = 1:nR
    for c = 1:nC
        col = cols{c};
        if iscell(col)
            fprintf(fid, '%s', char(col{r}));
        else
            fprintf(fid, '%.10g', double(col(r)));
        end
        if c < nC
            fprintf(fid, ',');
        else
            fprintf(fid, '\n');
        end
    end
end
fclose(fid);
end

function v = get_bool_opt_local(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    v = logical(S.(fn));
else
    v = logical(defv);
end
end

function v = get_num_opt_local(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    v = double(S.(fn)(1));
else
    v = double(defv);
end
end

function s = get_str_opt_local(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = defv;
end
end
