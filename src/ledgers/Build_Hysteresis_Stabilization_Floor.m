function Stab = Build_Hysteresis_Stabilization_Floor(Params_Base, Spec, Regime_Mode, Opts)
%% WAVE H2-C1 / FG3: PURE UPSTREAM DUAL-USE PROCUREMENT & RING-4 CLEAN-EXERGY STABILIZATION ADAPTER
% File: src/ledgers/Build_Hysteresis_Stabilization_Floor.m
% Extracts normalized [1 x N_reg] Dual-Use capability procurement and Ring-4 clean-exergy /
% innovation stabilization signals directly from Apply_Policy_Regime,
% Compute_5Sector_Exergy_Equilibrium, and Compute_Defense_DualUse_And_Sequencing_Ledger
% (zero magic numbers; zero regional loops; 0-ULP at SS0 and full SS2).
%
% Seam 5a (Dual-Use R&D Bench Gate):
%   Scales dual_cap_01 by theta_dom(Phi_bench) / theta_dom(Phi_bench_SS2) from
%   Compute_Defense_DualUse_And_Sequencing_Ledger.m. At full SS2 ('P6_Coupled_DualUse_3Pct'),
%   Phi_bench == Phi_bench_SS2 so the ratio equals 1.0 identically (0-ULP parity), whereas
%   cutting the domestic R&D/telemetry bench (-C21/-C22/-C31 in 'Unbacked_DualUse_NoBench' or
%   'Order_A_Offshore_First') prevents unfunded dual-use mandates from stabilizing provincial
%   anchors for free.

if nargin < (2 + 2) || isempty(Opts)
    Opts = struct();
end

CH     = Spec.Coupled_Hysteresis;
SG     = Spec.Slack;
Regs   = Params_Base.Regions;
N_reg  = numel(Regs);
mode_s = lower(strtrim(char(Regime_Mode)));

is_full_ss2  = strcmp(mode_s, 'integrated_stewardship_floor') || ...
               strcmp(mode_s, 'stewardship_floor') || ...
               strcmp(mode_s, 'dualuse_ring4_floor');
is_nobench   = strcmp(mode_s, 'unbacked_dualuse_nobench');
is_order_a   = strcmp(mode_s, 'order_a_offshore_first');
is_floor_act = is_full_ss2 || is_nobench || is_order_a;

if ~is_floor_act
    Stab = struct( ...
        'Regime_Mode',             mode_s, ...
        'Is_Active',               false, ...
        'Phi_Bench',               1.0, ...
        'Phi_Bench_SS2',           1.0, ...
        'Theta_Dom_Bench',         0.0, ...
        'Theta_Dom_SS2',           0.0, ...
        'Bench_Gate_Ratio',        0.0, ...
        'DualUse_Signal_Row',      zeros(1, N_reg), ...
        'Ring4_Signal_Row',        zeros(1, N_reg), ...
        'S4B_Renewal_Closure_01',  0.0, ...
        'Survival_Floor_Lift_Row', zeros(1, N_reg), ...
        'S_Target_SS1_5',          double(SG.S_SS1_Target_5(:)'));
    return;
end

% 1. Regional Dual-Use local procurement progress from Apply_Policy_Regime ('SS2' vs 'SS0'):
phi_loc_0_row = double(Params_Base.phi_local_SS0(:)');
phi_loc_2_row = double(Params_Base.phi_local_SS2(:)');
if is_order_a
    phi_act_row = phi_loc_0_row;
else
    P_SS2       = Apply_Policy_Regime(Params_Base, 'SS2');
    phi_act_row = double(P_SS2.active_phi_local_vec(:)');
end
proc_prog_row = min(1.0, max(0.0, (phi_act_row - phi_loc_0_row) ./ max(1e-12, phi_loc_2_row - phi_loc_0_row)));

% 2. Upstream Cohen-Levinthal Absorptive R&D Bench Gate theta_dom(Phi_bench) / theta_dom(Phi_bench_SS2):
Dual_Out      = eval_cached_dualuse_bench_local(Params_Base);
Split_Tbl     = Dual_Out.Split_Active.Table;
phi_bench_ss2 = double(Split_Tbl{'P6_Coupled_DualUse_3Pct', 'Ring4_Bench_Phi'});

if isfield(Opts, 'Phi_Bench_Override') && ~isempty(Opts.Phi_Bench_Override)
    phi_bench_act = double(Opts.Phi_Bench_Override(1));
elseif isfield(Opts, 'Bench_Config_Key') && ~isempty(Opts.Bench_Config_Key)
    phi_bench_act = double(Split_Tbl{char(Opts.Bench_Config_Key), 'Ring4_Bench_Phi'});
elseif is_nobench
    phi_bench_act = double(Split_Tbl{'P5_DualUse_NoBench', 'Ring4_Bench_Phi'});
elseif is_order_a
    phi_bench_act = double(Split_Tbl{'P2_CutBench_Kinetic3Pct', 'Ring4_Bench_Phi'});
else
    phi_bench_act = phi_bench_ss2;
end

theta_dom_ss2 = double(Dual_Out.Eval_Absorptive_Retention_Fn(phi_bench_ss2));
if phi_bench_act == phi_bench_ss2
    theta_dom_act    = theta_dom_ss2;
    bench_gate_ratio = 1.0;
else
    theta_dom_act    = double(Dual_Out.Eval_Absorptive_Retention_Fn(phi_bench_act));
    bench_gate_ratio = min(1.0, max(0.0, theta_dom_act / max(1e-12, theta_dom_ss2)));
end

% 3. Upstream 5-Sector Dual-Use (Sector 5 + Sector 4B) & Ring-4 (phi_DC + Sector 2) gains:
Eq_SS0 = Compute_5Sector_Exergy_Equilibrium(Params_Base, 'SS0_LTFM');
if is_order_a
    Eq_Stab = Compute_5Sector_Exergy_Equilibrium(Params_Base, 'SS0_Defence_3Pct', ...
        struct('phi_DC_N', 0.0, 'phi_DC_S', 0.0));
else
    phi_dc_n = 1.0;
    phi_dc_s = 1.0;
    if isfield(Opts, 'phi_DC_N') && ~isempty(Opts.phi_DC_N), phi_dc_n = double(Opts.phi_DC_N(1)); end
    if isfield(Opts, 'phi_DC_S') && ~isempty(Opts.phi_DC_S), phi_dc_s = double(Opts.phi_DC_S(1)); end
    Eq_Stab = Compute_5Sector_Exergy_Equilibrium(Params_Base, 'Phase2_Defence_3Pct', ...
        struct('phi_DC_N', phi_dc_n, 'phi_DC_S', phi_dc_s));
end

hor_yr  = Eq_SS0.Years(1) + round(double(CH.Stabilization_Eval_Horizon_Yrs));
idx_hor = find(Eq_SS0.Years == hor_yr, 1, 'first');
if isempty(idx_hor)
    idx_hor = numel(Eq_SS0.Years);
end

MT_Names = Eq_SS0.SecSpec.MacroSector_Table.Macro_Sector;
idx_s2   = find(strcmp(MT_Names, 'Sector_2_Knowledge'), 1, 'first');
idx_s5   = find(strcmp(MT_Names, 'Sector_5_Defence'),   1, 'first');

d_exergy_row = max(0.0, (Eq_Stab.Exergy_Gain_Reg_TxN(idx_hor, :) ./ max(1e-12, Eq_SS0.Exergy_Gain_Reg_TxN(idx_hor, :))) - 1.0);
d_s2_innov   = max(0.0, (Eq_Stab.Y_Sector_SNA_Tx6(idx_hor, idx_s2) / max(1e-12, Eq_SS0.Y_Sector_SNA_Tx6(idx_hor, idx_s2))) - 1.0);
d_s5_dual    = max(0.0, (Eq_Stab.Y_Sector_SNA_Tx6(idx_hor, idx_s5) / max(1e-12, Eq_SS0.Y_Sector_SNA_Tx6(idx_hor, idx_s5))) - 1.0);
d_s4b_cap    = max(0.0, (Eq_Stab.Y_S4B_Effective_Cap_BCurr_t(idx_hor) / max(1e-12, Eq_SS0.Y_S4B_Effective_Cap_BCurr_t(idx_hor))) - 1.0);

dual_cap_raw = d_s5_dual / (1.0 + d_s5_dual);
dual_cap_01  = bench_gate_ratio * dual_cap_raw;
s2_innov_01  = d_s2_innov / (1.0 + d_s2_innov);
s4b_close_01 = d_s4b_cap  / (1.0 + d_s4b_cap);

if is_nobench
    proc_eff_row = bench_gate_ratio * proc_prog_row;
    s2_eff_01    = bench_gate_ratio * s2_innov_01;
else
    proc_eff_row = proc_prog_row;
    s2_eff_01    = s2_innov_01;
end

iota_row      = double(Params_Base.Regional_Rates_Intensity_Vec(:)');
dual_sig_row  = (proc_eff_row + iota_row * dual_cap_01) / 2.0;
ring4_sig_row = d_exergy_row + s2_eff_01 * ones(1, N_reg);

w_dual   = double(CH.DualUse_Procurement_Survival_Weight);
w_ring4  = double(CH.Ring4_CleanExergy_Survival_Weight);
lift_row = w_dual * dual_sig_row + w_ring4 * ring4_sig_row;

Stab = struct( ...
    'Regime_Mode',             mode_s, ...
    'Is_Active',               true, ...
    'Phi_Bench',               phi_bench_act, ...
    'Phi_Bench_SS2',           phi_bench_ss2, ...
    'Theta_Dom_Bench',         theta_dom_act, ...
    'Theta_Dom_SS2',           theta_dom_ss2, ...
    'Bench_Gate_Ratio',        bench_gate_ratio, ...
    'DualUse_Signal_Row',      dual_sig_row, ...
    'Ring4_Signal_Row',        ring4_sig_row, ...
    'S4B_Renewal_Closure_01',  s4b_close_01, ...
    'Survival_Floor_Lift_Row', lift_row, ...
    'S_Target_SS1_5',          double(SG.S_SS1_Target_5(:)'));
end
function Dual_Out = eval_cached_dualuse_bench_local(Params_In)
persistent bench_cache
if isempty(bench_cache)
    bench_cache = struct();
end
pid_c = char(Params_In.Profile_ID);
dt_c  = round(double(Params_In.dt));
ckey  = regexprep(sprintf('B_%s_dt%d', pid_c, dt_c), '[^A-Za-z0-9_]', '_');
if isfield(bench_cache, ckey)
    Dual_Out = bench_cache.(ckey);
    return;
end
P_4reg   = Configure_Model_Params(struct('Profile_ID', pid_c, 'Spatial_Mode', '4reg', 'dt', dt_c));
Dual_Out = Compute_Defense_DualUse_And_Sequencing_Ledger( ...
    P_4reg, struct('SaveCSV', false, 'ActiveOnly', true));
bench_cache.(ckey) = Dual_Out;
end
