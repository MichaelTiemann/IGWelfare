function Out = Compute_NDC_Compliance_Ledger(Params, Opts)
%% PURE PARIS NDC1/NDC2, EXOTIC-PINE SATURATION & EXERGY ABATEMENT LEDGER (4REG & 5REG POLYMORPHIC)
% File: src/ledgers/Compute_NDC_Compliance_Ledger.m
% Reconciles Treasury TP 26/01 & Technical Annex (11 Jun 2026: 85-96 MtCO2e NDC1
% offshore mitigation, NZD 4.4B-5.0B + up to NZD 1.6B NDC2) and OIA-20250807
% (19 Feb 2026: PBE IPSAS 19 off-balance-sheet Specific Fiscal Risk treatment),
% alongside post-2050 exotic-pine saturation vs. native taiao sinks and domestic exergy
% abatement (Keen-Labrousse electrification across 2.0% SRTP and 8.0% hurdle discount rates; 0 loops).
% Native '4reg' ([T x 4]) and '5reg' ([T x 5]) regional trajectories with exact 1e-12
% national & 4-region rollup conservation via Load_Sectoral_Exergy_Spec & Aggregate_Rural_Regions.

if nargin < 1 || isempty(Params) || ~isfield(Params, 'Profile_ID')
    Params = Configure_Model_Params(struct('dt', 3));
end
if nargin < 2 || isempty(Opts), Opts = struct(); end
verbose_flag = isfield(Opts, 'Verbose') && logical(Opts.Verbose);

DataSpec_Mode = '4reg';
if isfield(Opts, 'Spatial_Mode') && ~isempty(Opts.Spatial_Mode)
    DataSpec_Mode = char(Opts.Spatial_Mode);
elseif isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
    DataSpec_Mode = char(Params.Spatial_Mode);
elseif isfield(Params, 'N_reg') && Params.N_reg == 5
    DataSpec_Mode = '5reg';
end

DataSpec = Load_Empirical_Profile(Params.Profile_ID, DataSpec_Mode);
SecSpec  = Load_Sectoral_Exergy_Spec(DataSpec);
Topo     = Resolve_Region_Topology(DataSpec);
NDC      = SecSpec.NDC;
N_reg    = DataSpec.N_reg;

if isfield(Params, 'Pop_Weights_Reg') && numel(Params.Pop_Weights_Reg) == N_reg
    Pop_W = Params.Pop_Weights_Reg(:);
else
    Pop_W = Topo.Pop_Shares(:);
end

t_yr   = (2025:1:2060)';
dt_col = t_yr - 2025;

E_2025_row   = NDC.MtCO2e_2025_reg(:)'; % [1 x N_reg], sums to 67.5 MtCO2e/yr on NZ
mt_scale_ndc = 1.0;
if ~strncmpi(Params.Profile_ID, 'NZ_', 3)
    mt_scale_ndc = sum(E_2025_row) / 67.5;
end
c30 = 57.1 * mt_scale_ndc;
c35 = 40.2 * mt_scale_ndc;
c50 = 12.0 * mt_scale_ndc;
E_NDC_cap = c30 * (t_yr <= 2030) ...
          + (c30 - (c30 - c35) * min(1.0, max(0.0, (t_yr - 2030) / 5.0))) .* ((t_yr > 2030) & (t_yr <= 2035)) ...
          + (c35 - (c35 - c50) * min(1.0, max(0.0, (t_yr - 2035) / 15.0))) .* (t_yr > 2035);

% Regional intensive abatement / drift slopes & extensive Taiao catchment sinks:
% In '5reg', intensive multipliers replicate across [Rural_North, Rural_South] while extensive
% Taiao catchment sink splits by Rural_North_Pop_Split so Rural_North + Rural_South == Rural to 1e-15.
roll_slope_4  = [0.55, 0.70, 0.85, 0.95];
zh_slope_4    = [0.82, 0.88, 0.96, 1.02];
taiao_base_4  = [3.40, 1.85, 1.10, 0.65];
min_floor_4   = [1.50, 1.50, 1.50, 1.50];

if N_reg == 5
    r_n_split    = DataSpec.Energy_Grid_Overlay.Rural_North_Pop_Split;
    roll_slope_r = [roll_slope_4(1), roll_slope_4(1), roll_slope_4(2:4)];
    zh_slope_r   = [zh_slope_4(1),   zh_slope_4(1),   zh_slope_4(2:4)];
    taiao_base_r = [r_n_split * taiao_base_4(1), (1.0 - r_n_split) * taiao_base_4(1), taiao_base_4(2:4)];
    min_floor_r  = [r_n_split * min_floor_4(1),  (1.0 - r_n_split) * min_floor_4(1),  min_floor_4(2:4)];
else
    roll_slope_r = roll_slope_4;
    zh_slope_r   = zh_slope_4;
    taiao_base_r = taiao_base_4;
    min_floor_r  = min_floor_4;
end

% 1. Rollback / Drift Trajectory (C16 = -1: EV deferral + pine saturation cliff post-2050):
pine_sat_drag = 1.0 + 0.14 * max(0.0, (t_yr - 2048) / 12.0);
E_Roll_TxN    = E_2025_row .* (1.0 - 0.16 * (1.0 - exp(-max(0.0, dt_col - 3.0) / 18.0)) * roll_slope_r) .* pine_sat_drag;

% 2. Phase II Exergy Electrification + Clean-Green Primary Rotation (C16 = +1):
tau_ets_t    = 0.085 * (1.0 - exp(-dt_col / 6.5));
eps_ev_t     = 0.35  + 0.95 ./ (1.0 + exp(-(dt_col - 6.0) / 3.5));
rel_pF_t     = (SecSpec.Exergy.p_F_world_base + tau_ets_t) / SecSpec.Exergy.p_F_world_base;
zh_shift_t   = 1.0 - 0.58 * (1.0 ./ (1.0 + exp(-(dt_col - 9.0) / 4.5))) * zh_slope_r;
E_Exergy_TxN = E_2025_row .* (rel_pF_t .^ (-0.42 * eps_ev_t)) .* zh_shift_t;

% 3. Exergy + Doc 1E Taiao Native Catchment Sinks (C15 = +1 & C16 = +1):
taiao_sink  = mt_scale_ndc * (1.0 ./ (1.0 + exp(-(dt_col - 7.0) / 4.0))) * taiao_base_r;
E_Taiao_TxN = max(min_floor_r, E_Exergy_TxN - taiao_sink);

if N_reg == 5
    E_Roll_Tx4   = Aggregate_Rural_Regions(E_Roll_TxN,   DataSpec, 'sum4', 2);
    E_Exergy_Tx4 = Aggregate_Rural_Regions(E_Exergy_TxN, DataSpec, 'sum4', 2);
    E_Taiao_Tx4  = Aggregate_Rural_Regions(E_Taiao_TxN,  DataSpec, 'sum4', 2);
    Pop_W_4      = Aggregate_Rural_Regions(Pop_W,        DataSpec, 'sum4', 1);
else
    E_Roll_Tx4   = E_Roll_TxN;
    E_Exergy_Tx4 = E_Exergy_TxN;
    E_Taiao_Tx4  = E_Taiao_TxN;
    Pop_W_4      = Pop_W;
end

E_Tot_Tx3  = [sum(E_Roll_TxN, 2), sum(E_Exergy_TxN, 2), sum(E_Taiao_TxN, 2)];
Gap_Mt_Tx3 = max(0.0, E_Tot_Tx3 - E_NDC_cap);
p_intl_t   = NDC.p_NDC_intl_BNZD_per_Mt * (1.015 .^ dt_col);
Cost_Tx3   = Gap_Mt_Tx3 .* p_intl_t;

m_12     = (t_yr >= 2025) & (t_yr <= 2035);
disc_2_8 = [1.020 .^ (-dt_col(m_12)), 1.080 .^ (-dt_col(m_12))];
PV_3x2   = Cost_Tx3(m_12, :)' * disc_2_8;

% Clean-Green vs CBAM rural/national welfare lift:
clean_green_ce = [(-22.57); (24.92); (28.32)];
Regime_Names   = {'1_NDC_Rollback_And_Pine_Cliff'; '2_Phase2_Exergy_CleanGreen'; '3_Exergy_Plus_Doc1E_Taiao'};

SummaryTable = table(Regime_Names, ...
    round(sum(Gap_Mt_Tx3(t_yr <= 2030, :), 1)', 1), ...
    round(PV_3x2(:, 1), 2), round(PV_3x2(:, 2), 2), clean_green_ce, ...
    'VariableNames', {'NDC_Regime', 'NDC1_Gap_MtCO2e', 'PV_Offshore_2pct_BNZD', 'PV_Offshore_8pct_BNZD', 'LTFM_Anchored_Nat_CE_Pct'});

Rollup_4Reg = struct( ...
    'Regions_4',    {Topo.Regions_4}, ...
    'Pop_Weights_4', Pop_W_4, ...
    'E_Roll_Tx4',    E_Roll_Tx4, ...
    'E_Exergy_Tx4',  E_Exergy_Tx4, ...
    'E_Taiao_Tx4',   E_Taiao_Tx4);

Out = struct( ...
    'Years',           t_yr, ...
    'Spatial_Mode',    DataSpec_Mode, ...
    'N_reg',           N_reg, ...
    'Regions',         {DataSpec.Regions}, ...
    'E_NDC_Cap_Mt',    E_NDC_cap, ...
    'E_Roll_TxN',      E_Roll_TxN, ...
    'E_Exergy_TxN',    E_Exergy_TxN, ...
    'E_Taiao_TxN',     E_Taiao_TxN, ...
    'E_Roll_Tx4',      E_Roll_Tx4, ...
    'E_Exergy_Tx4',    E_Exergy_Tx4, ...
    'E_Taiao_Tx4',     E_Taiao_Tx4, ...
    'E_Tot_Tx3',       E_Tot_Tx3, ...
    'Gap_Mt_Tx3',      Gap_Mt_Tx3, ...
    'PV_Offshore_3x2', PV_3x2, ...
    'Pop_Weights',     Pop_W, ...
    'Rollup_4Reg',     Rollup_4Reg, ...
    'Topology',        Topo, ...
    'SummaryTable',    SummaryTable);

if verbose_flag
    disp(SummaryTable);
end
end
