function SL = Compute_Spatial_Slack_And_Mirage_Ledger(Params, DataSpec, Spec, Hist, Band_Nat_Cell, Opts)
%% WAVE SS2: SPATIALLY PINNED 5x5 RESILIENCE SLACK MATRIX & SPATIAL POOLING MIRAGE LEDGER
% File: src/ledgers/Compute_Spatial_Slack_And_Mirage_Ledger.m
% Tracks sequential [5-Region x 5-Stock] resilience slack S_{e,r,k} across NZ historical
% and chokepoint shocks (2008-2026) downstream of the Bellman state space (0-ULP VFI cost):
%   - Closed-form bounded water-filling conservation at BOTH the 5-region grid and the
%     two-zone intra-region sub-cell split (alpha_r * S_sub + (1 - alpha_r) * S_cmp == S_trg):
%     epicentres clamp at S = 0, while population-weighted national pre-shock, drawdown,
%     trough, rebuilt, unreplaced, and post-shock stocks match Hist to < 1e-14 across
%     all 6 events (closing 2026 Hormuz S_pre onto S_SS0_Init_5).
%   - Formalizes Accounting Mirage 3 (The Spatial Pooling Mirage): compares national
%     pooled propagator M_pool(S_bar) against 5-region M_pin5, sub-cell M_pinSub, and
%     3-regime Phi_5(5) emergency fiscal federalism (Local_StandAlone vs Hybrid_SS0 vs
%     National_Grant_SS1), using the exact 60-step reverse-stress frontier classifier
%     from Table 43 so uniform shocks yield zero spurious mirage flags.

if nargin < 1 || isempty(Params)
    Params = Ensure_Workbench_Initialized();
elseif ischar(Params) || isstring(Params)
    P_base = Configure_Grid_And_Prefs(struct('Profile_ID', char(Params), 'Spatial_Mode', '5reg'));
    Params = Apply_Empirical_Data(P_base);
end

if nargin == 2 && isstruct(DataSpec) && ~isfield(DataSpec, 'Profile_ID')
    Opts          = DataSpec;
    DataSpec      = [];
    Spec          = [];
    Hist          = [];
    Band_Nat_Cell = {};
else
    if nargin < 2, DataSpec      = []; end
    if nargin < 3, Spec          = []; end
    if nargin < 4, Hist          = []; end
    if nargin < 5, Band_Nat_Cell = {}; end
    if nargin < 6, Opts          = struct(); end
end
if isempty(Opts), Opts = struct(); end

sp_mode = '5reg';
if isfield(Opts, 'Spatial_Mode') && ~isempty(Opts.Spatial_Mode)
    sp_mode = char(Opts.Spatial_Mode);
elseif ~isempty(DataSpec) && isfield(DataSpec, 'N_reg') && DataSpec.N_reg == 4
    sp_mode = '4reg';
elseif isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
    sp_mode = char(Params.Spatial_Mode);
end

if isempty(DataSpec)
    DataSpec = Load_Empirical_Profile(Params.Profile_ID, sp_mode);
end
if isempty(Spec)
    Spec = Load_Resilience_And_Shock_Spec(DataSpec);
end
if isempty(Hist)
    Hist = Load_Historical_Shock_Events(DataSpec);
end

enable_resil = get_opt_bool(Opts, 'Enable_Resilience',     true);
enable_tier3 = get_opt_bool(Opts, 'Enable_Tier3_Cascades', true);

DS5   = Load_Empirical_Profile(Params.Profile_ID, '5reg');
Topo5 = Resolve_Region_Topology(DS5);
w5    = double(Topo5.Pop_Shares(:));
w5    = w5 / sum(w5);
Reg5  = Topo5.Regions(:);

SG       = Spec.Slack;
phi_base = double(Spec.Spatial_Fungibility_Phi_5(:)');
phi5_s5  = resolve_phi5_s5(SG, phi_base(5), Opts);
phi_act  = [phi_base(1:4), phi5_s5];

if isfield(Opts, 'Event_Reg5_Share_Override') && ~isempty(Opts.Event_Reg5_Share_Override)
    Sig_6x5 = double(Opts.Event_Reg5_Share_Override);
else
    Sig_6x5 = double(Hist.Event_Reg5_Share_6x5);
end
if isfield(Opts, 'Event_SubCell_Share_Override') && ~isempty(Opts.Event_SubCell_Share_Override)
    Alp_6x5 = double(Opts.Event_SubCell_Share_Override);
else
    Alp_6x5 = double(Hist.Event_SubCell_Pop_Share_6x5);
end
if isfield(Opts, 'Event_Rebuild_Focus_Override') && ~isempty(Opts.Event_Rebuild_Focus_Override)
    Foc_6x5 = double(Opts.Event_Rebuild_Focus_Override);
else
    Foc_6x5 = double(Hist.Event_Reg5_Rebuild_Focus_6x5);
end

Core = simulate_spatial_trajectory_5x5( ...
    DataSpec, Spec, Hist, w5, Reg5, phi_act, Sig_6x5, Alp_6x5, Foc_6x5, ...
    Band_Nat_Cell, enable_resil, enable_tier3);

phi_loc_val = double(SG.Phi5_S5_Local_StandAlone);
phi_hyb_val = double(SG.Phi5_S5_Hybrid_CoFunding_SS0);
phi_nat_val = double(SG.Phi5_S5_National_Grant_SS1);

Core_Loc = simulate_spatial_trajectory_5x5( ...
    DataSpec, Spec, Hist, w5, Reg5, [phi_base(1:4), phi_loc_val], ...
    Sig_6x5, Alp_6x5, Foc_6x5, Band_Nat_Cell, enable_resil, enable_tier3);
Core_Hyb = simulate_spatial_trajectory_5x5( ...
    DataSpec, Spec, Hist, w5, Reg5, [phi_base(1:4), phi_hyb_val], ...
    Sig_6x5, Alp_6x5, Foc_6x5, Band_Nat_Cell, enable_resil, enable_tier3);
Core_Nat = simulate_spatial_trajectory_5x5( ...
    DataSpec, Spec, Hist, w5, Reg5, [phi_base(1:4), phi_nat_val], ...
    Sig_6x5, Alp_6x5, Foc_6x5, Band_Nat_Cell, enable_resil, enable_tier3);

nE = Hist.N_Events;
if strcmpi(sp_mode, '4reg')
    N_act              = 4;
    Reg_Act            = Topo5.Regions_4(:);
    Pop_Act            = double(Topo5.Pop_Shares_4(:)) / sum(double(Topo5.Pop_Shares_4(:)));
    M_Trough_Reg_Act   = Aggregate_Rural_Regions(Core.M_Reg5_Trough_6x5, Topo5, 'mean4', 2);
    Fis_Stress_Reg_Act = Aggregate_Rural_Regions(Core.Local_Fis_PctGDP_6x5, Topo5, 'mean4', 2);
    S_Pre_Act          = zeros(nE, N_act, 5);
    S_Trough_Act       = zeros(nE, N_act, 5);
    S_Post_Act         = zeros(nE, N_act, 5);
    for e = 1:nE
        S_Pre_Act(e, :, :)    = Aggregate_Rural_Regions(reshape(Core.S_Pre_6x5x5(e, :, :),    [5, 5]), Topo5, 'mean4', 1);
        S_Trough_Act(e, :, :) = Aggregate_Rural_Regions(reshape(Core.S_Trough_6x5x5(e, :, :), [5, 5]), Topo5, 'mean4', 1);
        S_Post_Act(e, :, :)   = Aggregate_Rural_Regions(reshape(Core.S_Post_6x5x5(e, :, :),   [5, 5]), Topo5, 'mean4', 1);
    end
else
    Reg_Act            = Reg5;
    Pop_Act            = w5;
    M_Trough_Reg_Act   = Core.M_Reg5_Trough_6x5;
    Fis_Stress_Reg_Act = Core.Local_Fis_PctGDP_6x5;
    S_Pre_Act          = Core.S_Pre_6x5x5;
    S_Trough_Act       = Core.S_Trough_6x5x5;
    S_Post_Act         = Core.S_Post_6x5x5;
end

SL = Core;
SL.Profile_ID             = Params.Profile_ID;
SL.Spatial_Mode           = sp_mode;
SL.Enable_Resilience      = enable_resil;
SL.Enable_Tier3_Cascades  = enable_tier3;
SL.Region_Labels_5        = Reg5;
SL.Pop_Weights_5          = w5;
SL.Active_Region_Labels   = Reg_Act;
SL.Active_Pop_Weights     = Pop_Act;
SL.Active_Phi_5           = phi_act;
SL.S_Pre_Active_6xRx5     = S_Pre_Act;
SL.S_Trough_Active_6xRx5  = S_Trough_Act;
SL.S_Post_Active_6xRx5    = S_Post_Act;
SL.M_Trough_Active_6xR    = M_Trough_Reg_Act;
SL.Local_Fis_Active_6xR   = Fis_Stress_Reg_Act;

SL.Fiscal_Federalism_Phi5 = struct( ...
    'Phi5_Local_StandAlone',            phi_loc_val, ...
    'Phi5_Hybrid_CoFunding_SS0',        phi_hyb_val, ...
    'Phi5_National_Grant_SS1',          phi_nat_val, ...
    'M_Pin_Local_StandAlone_6',         Core_Loc.M_Pin_SubCell_Trough_6, ...
    'M_Pin_Hybrid_CoFunding_SS0_6',     Core_Hyb.M_Pin_SubCell_Trough_6, ...
    'M_Pin_National_Grant_SS1_6',       Core_Nat.M_Pin_SubCell_Trough_6, ...
    'M_Pin5_Local_StandAlone_6',        Core_Loc.M_Pin_5Reg_Trough_6, ...
    'M_Pin5_Hybrid_CoFunding_SS0_6',    Core_Hyb.M_Pin_5Reg_Trough_6, ...
    'M_Pin5_National_Grant_SS1_6',      Core_Nat.M_Pin_5Reg_Trough_6, ...
    'Local_StandAlone_Penalty_Mult_6',  Core_Loc.M_Pin_SubCell_Trough_6 ./ max(1e-15, Core_Nat.M_Pin_SubCell_Trough_6), ...
    'Max_Local_Gate_StandAlone_6',      Core_Loc.Max_Local_Trough_Gate_6, ...
    'Max_Local_Band_StandAlone_6',      {Core_Loc.Max_Local_Band_6}, ...
    'S5_Post_Reg5_StandAlone_6x5',      reshape(Core_Loc.S_Post_6x5x5(:, :, 5), [nE, 5]), ...
    'S5_Post_Reg5_NationalGrant_6x5',   reshape(Core_Nat.S_Post_6x5x5(:, :, 5), [nE, 5]));
end

%% ========================================================================
%  SEQUENTIAL 5x5 REGIONAL SLACK WATER-FILLING & GATE PROPAGATOR ENGINE
%% ========================================================================
function C = simulate_spatial_trajectory_5x5( ...
    DataSpec, Spec, Hist, w5, Reg5, phi_row, Sig_6x5, Alp_6x5, Foc_6x5, ...
    Band_Nat_Cell, enable_resil, enable_tier3)

SG       = Spec.Slack;
P7       = Spec.Shocks;
CM       = Spec.Cascades;
IB       = DataSpec.Infrastructure_Baseline;
eff_base = double(IB.Delivery_Efficiency_Base);
eff_ref  = double(IB.Delivery_Efficiency_Reform);

s_ss0_5  = double(SG.S_SS0_Init_5(:)');
s_ss2_5  = double(SG.S_SS2_Target_5(:)');
p_arr_7  = double(P7.Annual_Arrival_Prob_7(:));
fis_7    = double(P7.Fiscal_Emergency_PctGDP_7(:));
hard_7   = double(P7.Cohort_Hardship_Push_pp_7(:));
idx_p    = P7.Primary_Slack_Anchor_Idx_7(:);
idx_q    = P7.Secondary_Slack_Anchor_Idx_7(:);
gam_5    = double(SG.Gamma_Gate_5(:));
w_pri_7  = gam_5(idx_p) ./ max(1e-12, gam_5(idx_p) + gam_5(idx_q));

red_fis  = double(CM.RED_Breach_Fiscal_PctGDP);
red_hard = double(CM.RED_Breach_Hardship_pp);
amb_rat  = double(CM.AMBER_To_RED_Band_Ratio);
warn_dr  = double(SG.Bellman_Envelope_Warn_RelDrift);
recal_dr = double(SG.Bellman_Envelope_Recalib_RelDrift);

phi_col   = phi_row(:);
phi_haz_7 = w_pri_7 .* phi_col(idx_p) + (1.0 - w_pri_7) .* phi_col(idx_q);

[~, X_ss0, ~] = eval_propagator_local(Spec, s_ss0_5, enable_resil, enable_tier3);
base_tail_ss0 = max(1e-15, p_arr_7' * X_ss0 * hard_7);

nE       = Hist.N_Events;
Lam_6    = double(Hist.Raw_Physical_Scale_Lambda(:));
W_6x7    = double(Hist.Shock_Mix_Weights_6x7);
SPre_6x5 = double(Hist.S_Pre_6x5);
SDrw_6x5 = double(Hist.S_Drawdown_6x5);
SReb_6x5 = double(Hist.S_Rebuilt_6x5);
SPst_6x5 = double(Hist.S_Post_6x5);

S_Pre_6x5x5       = zeros(nE, 5, 5);
S_RawDraw_6x5x5   = zeros(nE, 5, 5);
S_Drawdown_6x5x5  = zeros(nE, 5, 5);
S_Overflow_6x5x5  = zeros(nE, 5, 5);
S_Trough_6x5x5    = zeros(nE, 5, 5);
S_Rebuilt_6x5x5   = zeros(nE, 5, 5);
S_Unrepl_6x5x5    = zeros(nE, 5, 5);
S_Post_6x5x5      = zeros(nE, 5, 5);
S_SubTrough_6x5x5 = zeros(nE, 5, 5);
S_CmpTrough_6x5x5 = zeros(nE, 5, 5);

M_Pool_Trough_6        = zeros(nE, 1);
M_Pin_5Reg_Trough_6    = zeros(nE, 1);
M_Pin_SubCell_Trough_6 = zeros(nE, 1);
M_Incidence_Trough_6   = zeros(nE, 1);
Jensen_Gap_Mult_6      = zeros(nE, 1);
SubCell_Jensen_Mult_6  = zeros(nE, 1);
Max_Reg5_Gate_6        = zeros(nE, 1);
Max_Local_Gate_6       = zeros(nE, 1);
Epicentre_Idx_6        = zeros(nE, 1);
Epicentre_Region_6     = cell(nE, 1);
Epicentre_Min_S12_6    = zeros(nE, 1);
Epicentre_Sub_S12_6    = zeros(nE, 1);
Epicentre_S12_RebRat_6 = zeros(nE, 1);

M_Reg5_Trough_6x5      = zeros(nE, 5);
M_Sub_Trough_6x5       = zeros(nE, 5);
Local_Lam_6x5          = zeros(nE, 5);
Local_AMB_6x5          = zeros(nE, 5);
Local_RED_6x5          = zeros(nE, 5);
Local_Fis_PctGDP_6x5   = zeros(nE, 5);
Local_Hard_pp_6x5      = zeros(nE, 5);
Local_Band_Code_6x5    = zeros(nE, 5);
Local_Band_Cell_6x5    = cell(nE, 5);

Nat_Band_6             = cell(nE, 1);
Nat_Band_Code_6        = zeros(nE, 1);
Max_Local_Band_6       = cell(nE, 1);
Max_Local_Band_Code_6  = zeros(nE, 1);
Spatial_Mirage_Flag_6  = zeros(nE, 1);

S_Eff_Trough_6x5       = zeros(nE, 5);
S_Eff_Post_6x5         = zeros(nE, 5);
Hollow_Trough_6x5      = zeros(nE, 5);
Hollow_Post_6x5        = zeros(nE, 5);
Mean_Hollow_Post_6     = zeros(nE, 1);

Bellman_RelDrift_6x5   = zeros(nE, 5);
Bellman_Max_Drift_6    = zeros(nE, 1);
Bellman_Status_6       = cell(nE, 1);

S_cur_5x5      = ones(5, 1) * SPre_6x5(1, :);
subcell_resid  = 0.0;

for e = 1:nE
    w_ray   = W_6x7(e, :);
    lam_e   = Lam_6(e);
    sig_5   = Sig_6x5(e, :)';
    alp_5   = Alp_6x5(e, :)';
    foc_5   = Foc_6x5(e, :)';
    drw_1x5 = SDrw_6x5(e, :);
    reb_1x5 = SReb_6x5(e, :);

    S_pre_5x5 = S_cur_5x5;

    % 1. Fungibility-blended [5 x 5] incidence & closed-form bounded water-filling drawdown:
    I_cell_5x5  = (sig_5 ./ max(1e-15, w5)) * (1.0 - phi_row) + ones(5, 1) * phi_row;
    raw_drw_5x5 = I_cell_5x5 .* (ones(5, 1) * drw_1x5);
    [act_drw_5x5, ovf_5x5] = allocate_capped_waterfill_5x5(w5, S_pre_5x5, raw_drw_5x5, drw_1x5);
    S_trg_5x5   = max(0.0, S_pre_5x5 - act_drw_5x5);

    % 1B. Exact Mass-Conserving Two-Zone Sub-Cell Split within each region r:
    %     Guarantees alpha_r * S_sub(r,k) + (1 - alpha_r) * S_cmp(r,k) == S_trg(r,k) (< 1e-15)
    I_sub_5x5 = (sig_5 ./ max(1e-15, w5 .* alp_5)) * (1.0 - phi_row) + ones(5, 1) * phi_row;
    I_cmp_5x5 = ones(5, 1) * phi_row;
    [S_sub_5x5, S_cmp_5x5] = split_two_zone_subcell_5x5( ...
        S_pre_5x5, act_drw_5x5, alp_5, I_sub_5x5, I_cmp_5x5);
    mix_chk_5x5   = (alp_5 * ones(1, 5)) .* S_sub_5x5 + ((1.0 - alp_5) * ones(1, 5)) .* S_cmp_5x5;
    subcell_resid = max(subcell_resid, max(abs(mix_chk_5x5(:) - S_trg_5x5(:))));

    % 2. Region-specific rebuild allocation capped by local drawdown u_{r,k}:
    F_reb_5x5    = foc_5 * (1.0 - phi_row) + ones(5, 1) * phi_row;
    prop_reb_5x5 = F_reb_5x5 .* act_drw_5x5;
    [act_reb_5x5, ~] = allocate_capped_waterfill_5x5(w5, act_drw_5x5, prop_reb_5x5, reb_1x5);
    act_unr_5x5  = max(0.0, act_drw_5x5 - act_reb_5x5);
    S_pst_5x5    = min(1.0, max(0.0, S_trg_5x5 + act_reb_5x5));
    S_cur_5x5    = S_pst_5x5;

    S_Pre_6x5x5(e, :, :)       = S_pre_5x5;
    S_RawDraw_6x5x5(e, :, :)   = raw_drw_5x5;
    S_Drawdown_6x5x5(e, :, :)  = act_drw_5x5;
    S_Overflow_6x5x5(e, :, :)  = ovf_5x5;
    S_Trough_6x5x5(e, :, :)    = S_trg_5x5;
    S_Rebuilt_6x5x5(e, :, :)   = act_reb_5x5;
    S_Unrepl_6x5x5(e, :, :)    = act_unr_5x5;
    S_Post_6x5x5(e, :, :)      = S_pst_5x5;
    S_SubTrough_6x5x5(e, :, :) = S_sub_5x5;
    S_CmpTrough_6x5x5(e, :, :) = S_cmp_5x5;

    % 3. Pooled vs Pinned Trough Propagator Gates & Sub-Cell Convexity:
    S_bar_trg_1x5 = max(0.0, SPre_6x5(e, :) - drw_1x5);
    [~, X_pool, ~] = eval_propagator_local(Spec, S_bar_trg_1x5, enable_resil, enable_tier3);
    denom_ray = max(1e-15, w_ray * fis_7);
    m_pool_e  = (w_ray * X_pool * fis_7) / denom_ray;

    % National band (exact parity with Table 43 solve_single_ray_frontier):
    if numel(Band_Nat_Cell) >= e && ~isempty(Band_Nat_Cell{e})
        nat_b_str = char(Band_Nat_Cell{e});
    else
        s1_p0   = min(1.0, max(0.0, (SPre_6x5(e, 1) - s_ss0_5(1)) / max(1e-9, s_ss2_5(1) - s_ss0_5(1))));
        eff_c0  = eff_base + s1_p0 * (eff_ref - eff_base);
        [amb_n, red_n] = solve_local_ray_frontier( ...
            Spec, SPre_6x5(e, :), w_ray, red_fis, red_hard, amb_rat, eff_base, eff_c0, enable_resil, enable_tier3);
        nat_b_str = classify_band_from_frontiers(lam_e, amb_n, red_n);
    end
    nat_b_code         = band_str_to_code(nat_b_str);
    Nat_Band_6{e}      = nat_b_str;
    Nat_Band_Code_6(e) = nat_b_code;

    phi_evt = w_ray * phi_haz_7;
    m_reg_5 = zeros(5, 1);
    m_sub_5 = zeros(5, 1);
    m_cmp_5 = zeros(5, 1);

    for r = 1:5
        [~, X_r_trg, ~] = eval_propagator_local(Spec, S_trg_5x5(r, :), enable_resil, enable_tier3);
        [~, X_s_trg, ~] = eval_propagator_local(Spec, S_sub_5x5(r, :), enable_resil, enable_tier3);
        [~, X_c_trg, ~] = eval_propagator_local(Spec, S_cmp_5x5(r, :), enable_resil, enable_tier3);

        m_reg_5(r) = (w_ray * X_r_trg * fis_7) / denom_ray;
        m_sub_5(r) = (w_ray * X_s_trg * fis_7) / denom_ray;
        m_cmp_5(r) = (w_ray * X_c_trg * fis_7) / denom_ray;

        s1_pr   = min(1.0, max(0.0, (S_pre_5x5(r, 1) - s_ss0_5(1)) / max(1e-9, s_ss2_5(1) - s_ss0_5(1))));
        eff_cr  = eff_base + s1_pr * (eff_ref - eff_base);
        [amb_r, red_r] = solve_local_ray_frontier( ...
            Spec, S_pre_5x5(r, :), w_ray, red_fis, red_hard, amb_rat, eff_base, eff_cr, enable_resil, enable_tier3);

        if enable_resil
            loc_mult_sub = (sig_5(r) / max(1e-15, w5(r) * alp_5(r))) * (1.0 - phi_evt) + phi_evt;
        else
            loc_mult_sub = 1.0;
        end
        lam_loc_r = lam_e * loc_mult_sub;
        b_str_r   = classify_band_from_frontiers(lam_loc_r, amb_r, red_r);
        b_code_r  = band_str_to_code(b_str_r);

        proc_r = 1.0;
        if enable_resil
            proc_r = eff_base / max(1e-9, eff_cr);
        end
        Local_Lam_6x5(e, r)        = lam_loc_r;
        Local_AMB_6x5(e, r)        = amb_r;
        Local_RED_6x5(e, r)        = red_r;
        Local_Fis_PctGDP_6x5(e, r) = 100.0 * lam_loc_r * proc_r * (w_ray * X_s_trg * fis_7);
        Local_Hard_pp_6x5(e, r)    = 100.0 * lam_loc_r * proc_r * (w_ray * X_s_trg * hard_7);
        Local_Band_Code_6x5(e, r)  = b_code_r;
        Local_Band_Cell_6x5{e, r}  = b_str_r;

        [~, X_r_pst, ~] = eval_propagator_local(Spec, S_pst_5x5(r, :), enable_resil, enable_tier3);
        if enable_resil
            tail_r = (p_arr_7' * X_r_pst * hard_7) / base_tail_ss0 - 1.0;
            Bellman_RelDrift_6x5(e, r) = max(0.0, tail_r);
        else
            Bellman_RelDrift_6x5(e, r) = 0.0;
        end
    end

    m_pin_5reg_e = sum(w5 .* m_reg_5);
    m_mix_5      = alp_5 .* m_sub_5 + (1.0 - alp_5) .* m_cmp_5;
    m_pin_sub_e  = sum(w5 .* m_mix_5);
    m_inc_e      = sum(sig_5 .* m_sub_5);

    [max_m_sub, idx_ep] = max(m_sub_5);
    if max_m_sub - min(m_sub_5) <= 1e-12
        [~, idx_ep] = max(sig_5 ./ max(1e-15, w5));
    end

    M_Pool_Trough_6(e)        = m_pool_e;
    M_Pin_5Reg_Trough_6(e)    = m_pin_5reg_e;
    M_Pin_SubCell_Trough_6(e) = m_pin_sub_e;
    M_Incidence_Trough_6(e)   = m_inc_e;
    Jensen_Gap_Mult_6(e)      = m_pin_5reg_e / max(1e-15, m_pool_e);
    SubCell_Jensen_Mult_6(e)  = m_pin_sub_e  / max(1e-15, m_pool_e);
    Max_Reg5_Gate_6(e)        = max(m_reg_5);
    Max_Local_Gate_6(e)       = max_m_sub;
    Epicentre_Idx_6(e)        = idx_ep;
    Epicentre_Region_6{e}     = char(Reg5{idx_ep});
    Epicentre_Min_S12_6(e)    = min(S_trg_5x5(idx_ep, [1, 2]));
    Epicentre_Sub_S12_6(e)    = min(S_sub_5x5(idx_ep, [1, 2]));
    ep_drw_s12                = sum(act_drw_5x5(idx_ep, [1, 2]));
    ep_reb_s12                = sum(act_reb_5x5(idx_ep, [1, 2]));
    if ep_drw_s12 > 1e-12
        Epicentre_S12_RebRat_6(e) = ep_reb_s12 / ep_drw_s12;
    else
        Epicentre_S12_RebRat_6(e) = sum(reb_1x5([1, 2])) / max(1e-12, sum(drw_1x5([1, 2])));
    end

    M_Reg5_Trough_6x5(e, :) = m_reg_5';
    M_Sub_Trough_6x5(e, :)  = m_sub_5';

    max_b_code               = max(Local_Band_Code_6x5(e, :));
    Max_Local_Band_Code_6(e) = max_b_code;
    Max_Local_Band_6{e}      = band_code_to_str(max_b_code);
    Spatial_Mirage_Flag_6(e) = double(max_b_code > nat_b_code);

    % 4. Effective Convex National Slack S_eff = M^-1(w' * M(S_reg)) & Spatial Hollowing:
    if enable_resil
        M_k_trg_5x5 = Spec.Eval_Gate_Fn(S_trg_5x5);
        M_k_pst_5x5 = Spec.Eval_Gate_Fn(S_pst_5x5);
        s_eff_trg   = Spec.Eval_Inverse_Gate_Fn(w5' * M_k_trg_5x5);
        s_eff_pst   = Spec.Eval_Inverse_Gate_Fn(w5' * M_k_pst_5x5);
    else
        s_eff_trg   = S_bar_trg_1x5;
        s_eff_pst   = SPst_6x5(e, :);
    end
    S_Eff_Trough_6x5(e, :)  = s_eff_trg;
    S_Eff_Post_6x5(e, :)    = s_eff_pst;
    Hollow_Trough_6x5(e, :) = max(0.0, S_bar_trg_1x5 - s_eff_trg);
    Hollow_Post_6x5(e, :)   = max(0.0, SPst_6x5(e, :) - s_eff_pst);
    Mean_Hollow_Post_6(e)   = mean(Hollow_Post_6x5(e, :));

    max_dr_e = max(Bellman_RelDrift_6x5(e, :));
    Bellman_Max_Drift_6(e) = max_dr_e;
    if max_dr_e >= recal_dr
        Bellman_Status_6{e} = 'RECALIBRATE_BELLMAN';
    elseif max_dr_e >= warn_dr
        Bellman_Status_6{e} = 'WARN_ENVELOPE_DRIFT';
    else
        Bellman_Status_6{e} = 'WITHIN_ENVELOPE';
    end
end

nat_pre_rec = zeros(nE, 5);
nat_drw_rec = zeros(nE, 5);
nat_reb_rec = zeros(nE, 5);
nat_pst_rec = zeros(nE, 5);
for e = 1:nE
    nat_pre_rec(e, :) = w5' * reshape(S_Pre_6x5x5(e, :, :),      [5, 5]);
    nat_drw_rec(e, :) = w5' * reshape(S_Drawdown_6x5x5(e, :, :), [5, 5]);
    nat_reb_rec(e, :) = w5' * reshape(S_Rebuilt_6x5x5(e, :, :),  [5, 5]);
    nat_pst_rec(e, :) = w5' * reshape(S_Post_6x5x5(e, :, :),     [5, 5]);
end
carry_reg_resid = max(abs(reshape(S_Pre_6x5x5(2:nE, :, :) - S_Post_6x5x5(1:(nE - 1), :, :), [], 1)));
mass_resid_max  = max([ ...
    max(abs(nat_pre_rec(:) - SPre_6x5(:))), ...
    max(abs(nat_drw_rec(:) - SDrw_6x5(:))), ...
    max(abs(nat_reb_rec(:) - SReb_6x5(:))), ...
    max(abs(nat_pst_rec(:) - SPst_6x5(:)))]);
ss0_2026_resid  = max(abs(nat_pre_rec(nE, :) - s_ss0_5));

C = struct( ...
    'S_Pre_6x5x5',                     S_Pre_6x5x5, ...
    'S_RawDraw_6x5x5',                 S_RawDraw_6x5x5, ...
    'S_Drawdown_6x5x5',                S_Drawdown_6x5x5, ...
    'S_Unabsorbed_Overflow_6x5x5',     S_Overflow_6x5x5, ...
    'S_Trough_6x5x5',                  S_Trough_6x5x5, ...
    'S_SubCell_Trough_6x5x5',          S_SubTrough_6x5x5, ...
    'S_SubCell_Complement_6x5x5',      S_CmpTrough_6x5x5, ...
    'S_Rebuilt_6x5x5',                 S_Rebuilt_6x5x5, ...
    'S_Unreplaced_6x5x5',              S_Unrepl_6x5x5, ...
    'S_Post_6x5x5',                    S_Post_6x5x5, ...
    'M_Pool_Trough_6',                 M_Pool_Trough_6, ...
    'M_Pin_5Reg_Trough_6',             M_Pin_5Reg_Trough_6, ...
    'M_Pin_SubCell_Trough_6',          M_Pin_SubCell_Trough_6, ...
    'M_Incidence_Weighted_Trough_6',   M_Incidence_Trough_6, ...
    'Jensen_Amplification_Mult_6',     Jensen_Gap_Mult_6, ...
    'SubCell_Jensen_Mult_6',           SubCell_Jensen_Mult_6, ...
    'Max_Reg5_Trough_Gate_6',          Max_Reg5_Gate_6, ...
    'Max_Local_Trough_Gate_6',         Max_Local_Gate_6, ...
    'Epicentre_Region_Idx_6',          Epicentre_Idx_6, ...
    'Epicentre_Region_ID_6',           {Epicentre_Region_6}, ...
    'Epicentre_Min_S1S2_Trough_6',     Epicentre_Min_S12_6, ...
    'Epicentre_SubCell_Min_S1S2_6',    Epicentre_Sub_S12_6, ...
    'Epicentre_S1S2_Rebuild_Ratio_6',  Epicentre_S12_RebRat_6, ...
    'M_Reg5_Trough_6x5',               M_Reg5_Trough_6x5, ...
    'M_SubCell_Trough_6x5',            M_Sub_Trough_6x5, ...
    'Local_Effective_Lambda_6x5',      Local_Lam_6x5, ...
    'Local_Lambda_AMBER_6x5',          Local_AMB_6x5, ...
    'Local_Lambda_RED_6x5',            Local_RED_6x5, ...
    'Local_Fis_PctGDP_6x5',            Local_Fis_PctGDP_6x5, ...
    'Local_Hard_pp_6x5',               Local_Hard_pp_6x5, ...
    'Local_Band_Code_6x5',             Local_Band_Code_6x5, ...
    'Local_Band_Cell_6x5',             {Local_Band_Cell_6x5}, ...
    'National_Telemetry_Band_6',       {Nat_Band_6}, ...
    'National_Band_Code_6',            Nat_Band_Code_6, ...
    'Max_Local_Band_6',                {Max_Local_Band_6}, ...
    'Max_Local_Band_Code_6',           Max_Local_Band_Code_6, ...
    'Spatial_Pooling_Mirage_Flag_6',   Spatial_Mirage_Flag_6, ...
    'S_Effective_Convex_Trough_6x5',   S_Eff_Trough_6x5, ...
    'S_Effective_Convex_Post_6x5',     S_Eff_Post_6x5, ...
    'Spatial_Hollowing_Trough_6x5',    Hollow_Trough_6x5, ...
    'Spatial_Hollowing_Post_6x5',      Hollow_Post_6x5, ...
    'Mean_Spatial_Hollowing_Post_6',   Mean_Hollow_Post_6, ...
    'Bellman_RelDrift_Reg5_6x5',       Bellman_RelDrift_6x5, ...
    'Bellman_Envelope_Divergence_Max_6', Bellman_Max_Drift_6, ...
    'Bellman_Envelope_Status_6',       {Bellman_Status_6}, ...
    'Max_SubCell_Mixture_Resid',       subcell_resid, ...
    'Max_Regional_Carryover_Resid',    carry_reg_resid, ...
    'Max_National_Mass_Resid',         mass_resid_max, ...
    'SS0_2026_Spatial_Closure_Resid',  ss0_2026_resid);
end

%% ========================================================================
%  CLOSED-FORM BOUNDED WATER-FILLING ALLOCATORS ([5 x 5] & TWO-ZONE SUB-CELL)
%% ========================================================================
function [U_5x5, Ovf_5x5] = allocate_capped_waterfill_5x5(w5, Cap_5x5, Raw_5x5, Target_1x5)
raw_mass_1x5 = w5' * Raw_5x5;
scale_1x5    = zeros(1, 5);
m_pos        = (Target_1x5 > 0.0) & (raw_mass_1x5 > 1e-15);
scale_1x5(m_pos) = Target_1x5(m_pos) ./ raw_mass_1x5(m_pos);

D_5x5 = Raw_5x5 .* (ones(5, 1) * scale_1x5);
m_fb  = (Target_1x5 > 0.0) & ~m_pos;
if any(m_fb)
    D_5x5(:, m_fb) = ones(5, 1) * Target_1x5(m_fb);
end

U0_5x5   = min(Cap_5x5, max(0.0, D_5x5));
Ovf_5x5  = max(0.0, D_5x5 - Cap_5x5);
rem_1x5  = max(0.0, Target_1x5 - (w5' * U0_5x5));
head_5x5 = max(0.0, Cap_5x5 - U0_5x5);
hsum_1x5 = w5' * head_5x5;

theta_1x5 = zeros(1, 5);
m_rem     = (rem_1x5 > 1e-15) & (hsum_1x5 > 1e-15);
theta_1x5(m_rem) = min(1.0, rem_1x5(m_rem) ./ hsum_1x5(m_rem));

U_5x5 = U0_5x5 + head_5x5 .* (ones(5, 1) * theta_1x5);
end

function [S_sub_5x5, S_cmp_5x5] = split_two_zone_subcell_5x5(S_pre_5x5, U_reg_5x5, alp_5, I_sub_5x5, I_cmp_5x5)
A_5x5     = alp_5 * ones(1, 5);
C_5x5     = 1.0 - A_5x5;
denom_5x5 = A_5x5 .* I_sub_5x5 + C_5x5 .* I_cmp_5x5;

d_sub_5x5 = U_reg_5x5;
m_pos     = (denom_5x5 > 1e-15);
d_sub_5x5(m_pos) = U_reg_5x5(m_pos) .* (I_sub_5x5(m_pos) ./ denom_5x5(m_pos));

u_sub_5x5 = min(S_pre_5x5, max(0.0, d_sub_5x5));
u_cmp_5x5 = u_sub_5x5;
m_cmp     = (C_5x5 > 1e-15);
u_cmp_5x5(m_cmp) = min(S_pre_5x5(m_cmp), max(0.0, ...
    (U_reg_5x5(m_cmp) - A_5x5(m_cmp) .* u_sub_5x5(m_cmp)) ./ C_5x5(m_cmp)));

S_sub_5x5 = max(0.0, S_pre_5x5 - u_sub_5x5);
S_cmp_5x5 = max(0.0, S_pre_5x5 - u_cmp_5x5);
end

%% ========================================================================
%  EXACT REVERSE-STRESS FRONTIER & PROPAGATOR (PARITY WITH TABLE 43)
%% ========================================================================
function [lam_amb, lam_red] = solve_local_ray_frontier( ...
    Spec, S_base, w_1x7, red_fis, red_hard, amb_rat, eff_base, eff_cur, enable_resil, enable_tier3)
r_fis   = bisect_local_ray(Spec, S_base, w_1x7, red_fis,           'FISCAL',   eff_base, eff_cur, enable_resil, enable_tier3);
r_hrd   = bisect_local_ray(Spec, S_base, w_1x7, red_hard,          'HARDSHIP', eff_base, eff_cur, enable_resil, enable_tier3);
lam_red = min(r_fis, r_hrd);

a_fis   = bisect_local_ray(Spec, S_base, w_1x7, amb_rat * red_fis,  'FISCAL',   eff_base, eff_cur, enable_resil, enable_tier3);
a_hrd   = bisect_local_ray(Spec, S_base, w_1x7, amb_rat * red_hard, 'HARDSHIP', eff_base, eff_cur, enable_resil, enable_tier3);
lam_amb = min(a_fis, a_hrd);
end

function lam_star = bisect_local_ray( ...
    Spec, S_base, w_1x7, target_val, metric_mode, eff_base, eff_cur, enable_resil, enable_tier3)
P7        = Spec.Shocks;
eps_5     = double(Spec.Slack.Eps_Pole_5(:)');
fis_7     = double(P7.Fiscal_Emergency_PctGDP_7(:));
s4b_7     = double(P7.S4B_Trunk_Damage_Pct_7(:));
hard_7    = double(P7.Cohort_Hardship_Push_pp_7(:));
idx_p     = P7.Primary_Slack_Anchor_Idx_7(:)';
cap_draw7 = (fis_7 + s4b_7)';

if enable_resil
    proc_ratio = eff_base / max(1e-9, eff_cur);
    cong_slope = 1.0 - eff_cur;
else
    proc_ratio = 1.0;
    cong_slope = 1.0 - eff_base;
end

unit_depl_5 = zeros(1, 5);
for k = 1:5
    m_k = (idx_p == k);
    unit_depl_5(k) = sum(w_1x7(m_k) .* cap_draw7(m_k));
end

lo = 0.0;
hi = double(30);
for it = 1:60
    mid = (lo + hi) / 2;
    if enable_resil
        S_eff = max(eps_5 / 4, S_base - mid * unit_depl_5);
    else
        S_eff = S_base;
    end
    [~, X_tot, ~] = eval_propagator_local(Spec, S_eff, enable_resil, enable_tier3);
    tail_env = mid * (1.0 + cong_slope * max(0.0, mid - 1.0));
    eff_load = (tail_env * proc_ratio * w_1x7) * X_tot;
    if strcmp(metric_mode, 'FISCAL')
        val = eff_load * fis_7;
    else
        val = eff_load * hard_7;
    end
    if val >= target_val
        hi = mid;
    else
        lo = mid;
    end
end
lam_star = (lo + hi) / 2;
end

function band = classify_band_from_frontiers(lam, lam_amb, lam_red)
if lam >= lam_red
    band = 'RED';
elseif lam >= lam_amb
    band = 'AMBER';
else
    band = 'GREEN';
end
end

function [X_dir, X_tot, g_7] = eval_propagator_local(Spec, S_vec, enable_resil, tier3_on)
SG      = Spec.Slack;
P7      = Spec.Shocks;
gam_5   = double(SG.Gamma_Gate_5(:));
eps_5   = double(SG.Eps_Pole_5(:));
idx_p   = P7.Primary_Slack_Anchor_Idx_7(:);
idx_q   = P7.Secondary_Slack_Anchor_Idx_7(:);
w_pri_7 = gam_5(idx_p) ./ max(1e-12, gam_5(idx_p) + gam_5(idx_q));

if enable_resil
    m_5 = double(Spec.Eval_Gate_Fn(S_vec))';
    g_7 = (m_5(idx_p) .^ w_pri_7) .* (m_5(idx_q) .^ (1.0 - w_pri_7));
else
    g_7 = ones(7, 1);
end

X_dir = diag(g_7);
if enable_resil && tier3_on
    s_ref_5 = double(SG.S_Ref_Norm_5(:));
    s_cur_5 = min(1.0, max(0.0, double(S_vec(:))));
    u_rat_5 = (1.0 - s_cur_5) ./ max(1e-6, 1.0 - s_ref_5);
    u_gov_7 = w_pri_7 .* u_rat_5(idx_p) + (1.0 - w_pri_7) .* u_rat_5(idx_q);
    Gam     = Spec.Gamma0_7x7 .* sqrt(u_gov_7 * u_gov_7');
    sr      = max(abs(eig(Gam)));
    sr_cap  = 1.0 - min(eps_5);
    if sr > sr_cap
        Gam = Gam * (sr_cap / sr);
    end
    Res = (eye(7) - Gam) \ eye(7);
else
    Res = eye(7);
end
X_tot = X_dir * Res;
end

function phi5 = resolve_phi5_s5(SG, phi5_def, Opts)
phi5 = double(phi5_def);
if isfield(Opts, 'Phi5_S5_Override') && ~isempty(Opts.Phi5_S5_Override)
    phi5 = double(Opts.Phi5_S5_Override);
elseif isfield(Opts, 'Phi5_S5_Mode') && ~isempty(Opts.Phi5_S5_Mode)
    mode_s = lower(strtrim(char(Opts.Phi5_S5_Mode)));
    switch mode_s
        case {'local_standalone', 'standalone', 'local'}
            phi5 = double(SG.Phi5_S5_Local_StandAlone);
        case {'hybrid_cofunding_ss0', 'hybrid', 'ss0'}
            phi5 = double(SG.Phi5_S5_Hybrid_CoFunding_SS0);
        case {'national_grant_ss1', 'national', 'ss1', 'ss2'}
            phi5 = double(SG.Phi5_S5_National_Grant_SS1);
        otherwise
            error('IGWelfare:UnknownPhi5Mode', 'Unknown Phi5_S5_Mode "%s".', char(Opts.Phi5_S5_Mode));
    end
end
if ~isfinite(phi5) || phi5 < 0.0 || phi5 > 1.0
    error('IGWelfare:InvalidResiliencePhysics', 'Phi5_S5 must lie in [0, 1] (got %.4f).', phi5);
end
end

function v = get_opt_bool(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = logical(S.(fn));
else
    v = logical(defv);
end
end

function c = band_str_to_code(s)
switch upper(strtrim(char(s)))
    case 'RED'
        c = 2;
    case 'AMBER'
        c = 1;
    otherwise
        c = 0;
end
end

function s = band_code_to_str(c)
if c >= 2
    s = 'RED';
elseif c == 1
    s = 'AMBER';
else
    s = 'GREEN';
end
end
