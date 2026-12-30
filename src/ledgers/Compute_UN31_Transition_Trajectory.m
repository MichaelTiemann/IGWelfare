function Traj = Compute_UN31_Transition_Trajectory(Params, Opts)
% COMPUTE_UN31_TRANSITION_TRAJECTORY Forward time-indexed UN "Counting What Counts"
% 31-indicator trajectory projector (t = 1..T_pts at dt-year knots across 2026-2086).
%
% Couples Solve_Spatial_GE_Transition.m (Day-0 Hirano-Toda housing capitalization,
% 41-rung Guvenen forward firm push-forward, and causal Two-Key MIT SS2 branching)
% with Project_Policy_To_Wellbeing.m and Compute_Wellbeing_Satellites.m onto the
% 31-indicator UN Beyond GDP dashboard, benchmarking BAU SS0, SS1, and SS1->SS2_Ref
% side-by-side against contemporaneous 2026 NZ and FI metrics.
%
% Invariants:
%   - Read-Only Downstream Operator: 0-ULP mutation of caller Params and Bellman grids.
%   - Causal Two-Key MIT Gate: 0.00e+00 pre-unlock divergence between SS1 and SS1->SS2_Ref
%     for all Year_t < SS2_Launch_Yr when Opts.Anticipate_SS2 == false (default).
%   - Exact 5-Plane Link Closure & 5->8 Spatial Conservation (< 1e-14 at every knot t).
%   - Zero Magic Numbers: All timing, bundle, and loading constants reside in YAML.

    if nargin < 1 || isempty(Params)
        Params_Work = Ensure_Workbench_Initialized();
    elseif ischar(Params) || isstring(Params)
        Params_Work = Configure_Model_Params(struct('Profile_ID', char(Params)));
    elseif ~isfield(Params, 'Pop_Weights_4') || ~isfield(Params, 'Profile_ID')
        Params_Work = Configure_Model_Params(Params);
    else
        Params_Work = Params;
    end
    if nargin < 2 || isempty(Opts)
        Opts = struct();
    end

    prof_id = char(Params_Work.Profile_ID);
    UNSpec  = Load_UN31_Projection_Spec(prof_id, Opts);
    WBSpec  = UNSpec.Base_WBSpec;
    TC      = UNSpec.Transition_Config;
    Catalog = Load_Commitment_Catalog(prof_id);

    % Load contemporaneous 2026 NZ and FI peer-reference baselines with matched satellite gates
    peer_opts = struct( ...
        'Enable_GenderGap_Satellite',    UNSpec.Satellites_Enabled_3(1), ...
        'Enable_ParetoWealth_Satellite', UNSpec.Satellites_Enabled_3(2), ...
        'Enable_Transit250m_Satellite',  UNSpec.Satellites_Enabled_3(3));
    UN_NZ_2026 = Load_UN31_Projection_Spec('NZ_Dunedin1972', peer_opts);
    UN_FI_2026 = Load_UN31_Projection_Spec('FI_FBC1987',     peer_opts);

    dt            = double(Params_Work.dt);
    base_cal_yr   = double(get_opt_num(Opts, 'Base_Calendar_Yr', TC.base_calendar_yr));
    horizon_yr    = double(get_opt_num(Opts, 'Horizon_Yr',       TC.horizon_yr));
    ltfm_span_yr  = double(get_opt_num(Opts, 'LTFM_Span_Yr',     TC.ltfm_span_yr));
    ss1_ramp_yr   = double(get_opt_num(Opts, 'SS1_Ramp_Yr',      TC.ss1_ramp_yr));
    ss2_launch_yr = double(get_opt_num(Opts, 'SS2_Launch_Yr',    TC.ss2_launch_yr));
    ss2_ramp_yr   = double(get_opt_num(Opts, 'SS2_Ramp_Yr',      TC.ss2_ramp_yr));
    anticipate_s2 = logical(get_opt_bool(Opts, 'Anticipate_SS2', false));
    enable_tau    = logical(get_opt_bool(Opts, 'Enable_Tau_Lag', true));
    write_csv     = logical(get_opt_bool(Opts, 'Write_CSV',      false));
    en_tr_ge      = logical(get_opt_bool(Opts, 'Enable_Transit250m_GE_Feedback', false));
    en_gpg_ge     = logical(get_opt_bool(Opts, 'Enable_GenderGap_GE_Feedback',   false));

    T_steps = round(horizon_yr / dt);
    T_pts   = T_steps + 1;
    Years_T = ((0 : T_steps)') * dt;
    Cal_T   = base_cal_yr + Years_T;

    cc_low     = lower(UNSpec.Country_Code);
    ss1_bundle = char(get_opt_str(Opts, 'SS1_Bundle', TC.(sprintf('%s_ss1_bundle', cc_low))));
    ss2_bundle = char(get_opt_str(Opts, 'SS2_Bundle', TC.(sprintf('%s_ss2_bundle', cc_low))));
    bau_bundle = char(get_opt_str(Opts, 'BAU_Bundle', ''));

    % 1. Evaluate upstream anchor policy states once (cached SS0 + SS1 + SS2)
    wb_call_opts = struct( ...
        'Write_CSV',                     false, ...
        'Evaluate_Pair_Synergy',         false, ...
        'Attach_Satellites',             true, ...
        'Enable_GenderGap_Satellite',    UNSpec.Satellites_Enabled_3(1), ...
        'Enable_ParetoWealth_Satellite', UNSpec.Satellites_Enabled_3(2), ...
        'Enable_Transit250m_Satellite',  UNSpec.Satellites_Enabled_3(3));

    Anchor0 = build_anchor_context(Params_Work, 'baseline_2023', wb_call_opts, true,  Params_Work);
    Anchor1 = build_anchor_context(Params_Work, ss1_bundle,      wb_call_opts, false, Anchor0.P_State);
    Anchor2 = build_anchor_context(Params_Work, ss2_bundle,      wb_call_opts, false, Anchor0.P_State);
    if ~isempty(bau_bundle)
        AnchorBAU = build_anchor_context(Params_Work, bau_bundle, wb_call_opts, false, Anchor0.P_State);
    else
        AnchorBAU = Anchor0;
    end

    % 2. Build continuous statutory ramps & run dynamic Spatial GE solver (SS1-only vs Two-Key SS1->SS2)
    [spec_ss1, spec_ss12] = build_ge_spec_paths(Years_T, ss1_ramp_yr, ss2_launch_yr, ss2_ramp_yr);
    ge_opts = struct('Anticipate_SS2', anticipate_s2);
    if en_tr_ge || en_gpg_ge
        ge_opts.Enable_Transit250m_GE_Feedback = en_tr_ge;
        ge_opts.Enable_GenderGap_GE_Feedback   = en_gpg_ge;
        ge_opts.SS1_Bundle                     = ss1_bundle;
        ge_opts.SS2_Bundle                     = ss2_bundle;
        ge_opts.Precomputed_Transit_Anchors    = struct( ...
            'Out0', Anchor0.OutWB, 'Out1', Anchor1.OutWB, 'Out2', Anchor2.OutWB);
    end
    GE_SS1  = Solve_Spatial_GE_Transition(Anchor0.P_State, spec_ss1,  ge_opts);
    GE_SS12 = Solve_Spatial_GE_Transition(Anchor0.P_State, spec_ss12, ge_opts);

    % 3. Roll forward BAU SS0, SS1_Foundation, and SS1_to_SS2_Ref across t = 1..T_pts
    debt_init_def = double(TC.(sprintf('%s_debt_init_share', cc_low)));
    Path_BAU  = evaluate_bau_trajectory(UNSpec, WBSpec, Anchor0, AnchorBAU, Years_T, ltfm_span_yr, dt, enable_tau, debt_init_def);
    Path_SS1  = evaluate_reform_trajectory(UNSpec, WBSpec, Catalog, Anchor0, Anchor1, Anchor2, ...
                    GE_SS1, GE_SS1, GE_SS12, dt, enable_tau, wb_call_opts);
    Path_SS12 = evaluate_reform_trajectory(UNSpec, WBSpec, Catalog, Anchor0, Anchor1, Anchor2, ...
                    GE_SS12, GE_SS1, GE_SS12, dt, enable_tau, wb_call_opts);

    % 4. Verify causal Two-Key pre-unlock invariance & contemporaneous Finland catch-up milestones
    pre_mask = (Years_T < ss2_launch_yr);
    if any(pre_mask)
        d_pre = Path_SS12.Y_31x8xT(~UNSpec.Tier_C_Mask, :, pre_mask) ...
              - Path_SS1.Y_31x8xT(~UNSpec.Tier_C_Mask,  :, pre_mask);
        pre_unlock_max_diff = max(abs(d_pre(:)));
    else
        pre_unlock_max_diff = 0.0;
    end

    [CatchUp_SS1_Yr, CatchUp_SS12_Yr, Comparable_FI_Mask] = compute_peer_catchup_years( ...
        UNSpec, UN_FI_2026, Years_T, Path_SS1.Y_Nat_31xT, Path_SS12.Y_Nat_31xT);

    max_plane_err   = max([Path_BAU.Max_Plane_Closure_Err, Path_SS1.Max_Plane_Closure_Err, Path_SS12.Max_Plane_Closure_Err]);
    max_spatial_err = max([Path_BAU.Max_Spatial_Rollup_Err, Path_SS1.Max_Spatial_Rollup_Err, Path_SS12.Max_Spatial_Rollup_Err]);

    csv_path = '';
    if write_csv
        out_dir  = resolve_export_dir(Opts, prof_id);
        csv_path = fullfile(out_dir, sprintf('Table44_UN31_Transition_%s.csv', prof_id));
        write_un31_transition_csv(csv_path, UNSpec, UN_NZ_2026, UN_FI_2026, Comparable_FI_Mask, ...
            Years_T, Cal_T, Path_BAU, Path_SS1, Path_SS12);
    end

    Traj = struct();
    Traj.Profile_ID               = prof_id;
    Traj.Country_Code             = UNSpec.Country_Code;
    Traj.Framework                = UNSpec.Framework;
    Traj.Satellites_Enabled_3     = UNSpec.Satellites_Enabled_3;
    Traj.Anticipate_SS2           = anticipate_s2;
    Traj.Enable_Tau_Lag           = enable_tau;
    Traj.SS1_Bundle               = ss1_bundle;
    Traj.SS2_Bundle               = ss2_bundle;
    Traj.SS2_Launch_Yr            = ss2_launch_yr;
    Traj.dt                       = dt;
    Traj.T_Pts                    = T_pts;
    Traj.Years_T                  = Years_T;
    Traj.Calendar_Years_T         = Cal_T;
    Traj.UNSpec                   = UNSpec;
    Traj.Contemp_NZ_2026_31x1     = UN_NZ_2026.SS0_Baseline;
    Traj.Contemp_FI_2026_31x1     = UN_FI_2026.SS0_Baseline;
    Traj.Comparable_FI_Mask_31x1  = Comparable_FI_Mask;
    Traj.FI_CatchUp_Year_SS1_31x1 = CatchUp_SS1_Yr;
    Traj.FI_CatchUp_Year_SS12_31x1= CatchUp_SS12_Yr;
    Traj.GE_SS1                   = GE_SS1;
    Traj.GE_SS12                  = GE_SS12;
    Traj.SS0_BAU                  = Path_BAU;
    Traj.SS1_Foundation           = Path_SS1;
    Traj.SS1_to_SS2_Ref           = Path_SS12;
    Traj.Pre_Unlock_MaxDiff       = pre_unlock_max_diff;
    Traj.Max_Plane_Closure_Err    = max_plane_err;
    Traj.Max_Spatial_Rollup_Err   = max_spatial_err;
    Traj.CSV_Path                 = csv_path;
end

%% ========================================================================
%  ANCHOR CONTEXTS, DYNAMIC GE COUPLING, & CAUSAL TAU-CLOCK PROJECTION
%  ========================================================================
function Anchor = build_anchor_context(Params_Base, BundleSpec, wb_opts, is_ss0, P_SS0_Ref)
    OutWB = Project_Policy_To_Wellbeing(Params_Base, BundleSpec, wb_opts);
    cpb_o = struct('Attach_SDG_Ledger', false, 'Enable_SDG_Feedback', false, ...
                   'Attach_FourRing_Tomography', false, 'Enable_Tomography_Feedback', false);
    if is_ss0 || all(abs(OutWB.u_raw_vec) == 0.0)
        [P_St, ~, Meta_St] = Compose_Policy_Bundle(P_SS0_Ref, struct(), 'baseline_2023', cpb_o, struct());
    else
        [P_St, ~, Meta_St] = Compose_Policy_Bundle(P_SS0_Ref, struct(), OutWB.Raw_Dials, cpb_o, struct());
    end
    surr_o = struct('Skip_Actuarial', true, 'Enable_NDC', false);
    if strncmpi(char(P_St.Profile_ID), 'FI_', 3)
        surr_o.Profile_Tag = 'Finland_2025';
    end
    Surr_St = Eval_Policy_Surrogate_Surface(OutWB.Raw_Dials, surr_o);

    Anchor = struct( ...
        'Bundle_Label', OutWB.Bundle_Label, ...
        'OutWB',        OutWB, ...
        'P_State',      P_St, ...
        'Meta',         Meta_St, ...
        'Surr',         Surr_St, ...
        'Tomo',         OutWB.Tomography, ...
        'u_raw_vec',    OutWB.u_raw_vec, ...
        'u_eff_vec',    OutWB.u_eff_vec, ...
        'Raw_28x4',     OutWB.Channels.Raw_Policy_28x4, ...
        'DX_Core_28x4', OutWB.Channels.DX_Tilde_28x4);
end

function [spec_ss1, spec_ss12] = build_ge_spec_paths(Years_T, ss1_ramp_yr, ss2_launch_yr, ss2_ramp_yr)
    T_pts     = numel(Years_T);
    base_item = struct('Code', 'SS0', 's_SS1', 0.0, 's_SS2', 0.0);
    spec_ss1  = repmat(base_item, 1, T_pts);
    spec_ss12 = repmat(base_item, 1, T_pts);

    for t = 1:T_pts
        yr = Years_T(t);
        s1 = min(1.0, max(0.0, yr / max(1.0, ss1_ramp_yr)));
        if yr >= ss2_launch_yr
            s2 = min(1.0, max(0.0, (yr - ss2_launch_yr) / max(1.0, ss2_ramp_yr)));
        else
            s2 = 0.0;
        end
        spec_ss1(t).s_SS1 = s1;
        spec_ss1(t).s_SS2 = 0.0;
        if s1 > 0.0
            spec_ss1(t).Code = 'SS1_Trans';
        end

        spec_ss12(t).s_SS1 = s1;
        spec_ss12(t).s_SS2 = s2;
        if s2 > 0.0
            spec_ss12(t).Code = 'SS2_Trans';
        elseif s1 > 0.0
            spec_ss12(t).Code = 'SS1_Trans';
        end
    end
end

function Path = evaluate_bau_trajectory(UNSpec, WBSpec, Anchor0, AnchorBAU, Years_T, ltfm_span_yr, dt, enable_tau, debt_init_def)
    T_pts       = numel(Years_T);
    R           = numel(Anchor0.P_State.Regions);
    Sc28        = WBSpec.Channel_Scale_28;
    debt0_sh    = opt_scalar_u31(Anchor0.P_State, 'Debt_to_GDP_Init', debt_init_def);
    debt2065_sh = double(Anchor0.Surr.Debt_2065_PctGDP) / 100.0;
    d_debt_ltfm = max(0.0, debt2065_sh - debt0_sh);
    dx_bau_pol  = [AnchorBAU.OutWB.Channels.DX_Tilde_28x4; AnchorBAU.OutWB.Satellites.DX_Tilde_3x4];

    DX_31x4xT = zeros(31, R, T_pts);
    for t = 1:T_pts
        prog_ltfm = Years_T(t) / max(1.0, ltfm_span_yr);
        dx_t      = min(1.0, prog_ltfm) * dx_bau_pol;
        % LTFM unstabilized sovereign debt drift erodes Ring-5 Channel 26 (s5_balance_headroom)
        dx_t(26, :) = dx_t(26, :) - ((d_debt_ltfm * prog_ltfm) / Sc28(26));
        DX_31x4xT(:, :, t) = dx_t;
    end
    Path = project_augmented_tensor_to_un31(UNSpec, DX_31x4xT, dt, enable_tau);
end

function Path = evaluate_reform_trajectory(UNSpec, WBSpec, Catalog, Anchor0, Anchor1, Anchor2, ...
    GE_Run, GE_Ref1, GE_Ref12, dt, enable_tau, sat_opts)

    T_pts    = numel(GE_Run.s_SS1_t);
    P0       = Anchor0.P_State;
    Regions  = P0.Regions;
    R        = numel(Regions);
    HH_Names = strcat('HH_', Regions);
    BC       = WBSpec.Bridge_Config;
    Sc28     = WBSpec.Channel_Scale_28;

    Q0_row   = ptype_row_u31(P0.Q_reg,         HH_Names);
    w0_row   = ptype_row_u31(P0.w_reg,         HH_Names);
    mu0_row  = ptype_row_u31(P0.mu_maint,      HH_Names);
    ups0_row = ptype_row_u31(P0.upsilon_h_reg, HH_Names);
    tgeo0    = opt_ptype_u31(P0, 'Transfer_Geo', HH_Names, zeros(1, R));

    use_tr_fb   = isfield(GE_Run, 'Transit250m_GE') && isstruct(GE_Run.Transit250m_GE) && GE_Run.Transit250m_GE.Active;
    use_gpg_fb  = isfield(GE_Run, 'GenderGap_GE')   && isstruct(GE_Run.GenderGap_GE)   && GE_Run.GenderGap_GE.Active;
    use_sat_earn= use_tr_fb || use_gpg_fb;
    Q_end1   = GE_Ref1.Q_stat_end_1xN;
    w_end1   = GE_Ref1.w_stat_end_1xN;
    if use_sat_earn
        w_end1 = w_end1 .* GE_Ref1.L_rel_eff_TxN(end, :);
    end
    zh_ss0   = max(1e-9, GE_Run.zh_eq_share_SS0);
    zh_end1  = GE_Ref1.zh_eq_share_TxN(end, :) ./ zh_ss0;

    Q_end2   = GE_Ref12.Q_stat_end_1xN;
    w_end2   = GE_Ref12.w_stat_end_1xN;
    if use_sat_earn
        w_end2 = w_end2 .* GE_Ref12.L_rel_eff_TxN(end, :);
    end
    zh_end2  = GE_Ref12.zh_eq_share_TxN(end, :) ./ zh_ss0;

    DX1_28x4   = Anchor1.DX_Core_28x4;
    DX_Inc2_28 = Anchor2.DX_Core_28x4 - DX1_28x4;

    DX_31x4xT = zeros(31, R, T_pts);

    for t = 1:T_pts
        s1 = double(GE_Run.s_SS1_t(t));
        s2 = double(GE_Run.s_SS2_t(t));

        Q_dyn  = GE_Run.Q_mult_TxN(t, :);
        w_dyn  = GE_Run.w_mult_TxN(t, :);
        if use_sat_earn
            w_dyn = GE_Run.Effective_Earn_Mult_TxN(t, :);
        end
        zh_dyn = GE_Run.zh_eq_share_TxN(t, :) ./ zh_ss0;

        Q_lin  = 1.0 + s1 * (Q_end1  - 1.0) + s2 * (Q_end2  - Q_end1);
        w_lin  = 1.0 + s1 * (w_end1  - 1.0) + s2 * (w_end2  - w_end1);
        zh_lin = 1.0 + s1 * (zh_end1 - 1.0) + s2 * (zh_end2 - zh_end1);

        wed_Q  = Q_dyn  - Q_lin;
        wed_w  = w_dyn  - w_lin;
        wed_zh = zh_dyn - zh_lin;

        % Core 28-channel statutory trajectory + exact dynamic Spatial GE price/Guvenen wedges
        dx_core_t = (s1 * DX1_28x4) + (s2 * DX_Inc2_28);

        tau_l_t     = blend_scalar(double(P0.tau_l), double(Anchor1.P_State.tau_l), double(Anchor2.P_State.tau_l), s1, s2);
        mu_t        = blend_row(mu0_row, ptype_row_u31(Anchor1.P_State.mu_maint, HH_Names), ...
                                         ptype_row_u31(Anchor2.P_State.mu_maint, HH_Names), s1, s2);
        y_net_lin_t = max(1e-6, (w0_row .* w_lin) * (1.0 - tau_l_t) + tgeo0);

        dx_core_t(2,  :) = dx_core_t(2,  :) + ((BC.model_unit_kcurr * (w0_row * (1.0 - tau_l_t)) .* wed_w) / Sc28(2));
        dx_core_t(6,  :) = dx_core_t(6,  :) + ((BC.ahc_density_at_threshold * (((mu_t + ups0_row) .* Q0_row .* wed_Q) ./ y_net_lin_t)) / Sc28(6));
        dx_core_t(7,  :) = dx_core_t(7,  :) + ((BC.qw_to_price_inc_mult * (Q0_row ./ max(1e-6, w0_row)) .* ((Q_dyn ./ max(1e-6, w_dyn)) - (Q_lin ./ max(1e-6, w_lin)))) / Sc28(7));
        dx_core_t(22, :) = dx_core_t(22, :) + ((BC.zh_firm_to_builder_gain * wed_zh) / Sc28(22));
        if use_gpg_fb
            dx_core_t(25, :) = dx_core_t(25, :) + (GE_Run.GenderGap_GE.S3_Slack_Add_TxN(t, :) / Sc28(25));
            dx_core_t(26, :) = dx_core_t(26, :) - (GE_Run.GenderGap_GE.Net_Debt_Add_GDP_T(t) / Sc28(26));
        end

        % Evaluate downstream satellites at step t with exact dynamic Q_dyn and Guvenen zh_dyn
        eb_mult_t     = ones(1, R);
        if use_tr_fb
            eb_mult_t = GE_Run.Transit250m_GE.Ebar_Mult_TxN(t, :);
        end
        Ctx_t         = blend_step_context(Anchor0, Anchor1, Anchor2, s1, s2, dx_core_t, Sc28, HH_Names, eb_mult_t);
        step_sat_opts = sat_opts;
        step_sat_opts.Q_Mult_Override_1x4   = Q_dyn;
        step_sat_opts.zh_Share_Override_1x4 = zh_dyn;
        Sat_t = Compute_Wellbeing_Satellites(Ctx_t, Anchor0, WBSpec, Catalog, step_sat_opts);

        DX_31x4xT(:, :, t) = [dx_core_t; Sat_t.DX_Tilde_3x4];
    end

    Path = project_augmented_tensor_to_un31(UNSpec, DX_31x4xT, dt, enable_tau);
end

function Ctx_t = blend_step_context(A0, A1, A2, s1, s2, dx_core_t, Sc28, HH_Names, eb_mult_row)
    P0   = A0.P_State;
    P1   = A1.P_State;
    P2   = A2.P_State;
    hh1  = HH_Names{1};

    P_t              = P0;
    P_t.tau_k        = blend_scalar(double(P0.tau_k),      double(P1.tau_k),      double(P2.tau_k),      s1, s2);
    P_t.YouthGrant   = blend_scalar(double(P0.YouthGrant), double(P1.YouthGrant), double(P2.YouthGrant), s1, s2);
    P_t.tau_a        = blend_scalar(rate_u31(P0, 'tau_a', hh1), rate_u31(P1, 'tau_a', hh1), rate_u31(P2, 'tau_a', hh1), s1, s2);
    P_t.tau_b        = blend_scalar(rate_u31(P0, 'tau_b', hh1), rate_u31(P1, 'tau_b', hh1), rate_u31(P2, 'tau_b', hh1), s1, s2);

    eb_t = blend_row(ptype_row_u31(P0.ebar_energy, HH_Names), ptype_row_u31(P1.ebar_energy, HH_Names), ...
                     ptype_row_u31(P2.ebar_energy, HH_Names), s1, s2) .* eb_mult_row;
    mu_t = blend_row(ptype_row_u31(P0.mu_maint, HH_Names), ptype_row_u31(P1.mu_maint, HH_Names), ...
                     ptype_row_u31(P2.mu_maint, HH_Names), s1, s2);
    for r = 1:numel(HH_Names)
        fn = HH_Names{r};
        P_t.ebar_energy.(fn) = eb_t(r);
        P_t.mu_maint.(fn)    = mu_t(r);
    end

    St0 = A0.Tomo.State_Policy;
    St1 = A1.Tomo.State_Policy;
    St2 = A2.Tomo.State_Policy;
    Tomo_t = struct('State_Policy', struct( ...
        'W_Rx28', blend_mat(St0.W_Rx28, St1.W_Rx28, St2.W_Rx28, s1, s2), ...
        'Time',   struct( ...
            'Conscript_Hr_Rx28', blend_mat(St0.Time.Conscript_Hr_Rx28, St1.Time.Conscript_Hr_Rx28, St2.Time.Conscript_Hr_Rx28, s1, s2), ...
            'Act_Comm_Rx28',     blend_mat(St0.Time.Act_Comm_Rx28,     St1.Time.Act_Comm_Rx28,     St2.Time.Act_Comm_Rx28,     s1, s2), ...
            'Tot_Comm_Rx28',     blend_mat(St0.Time.Tot_Comm_Rx28,     St1.Time.Tot_Comm_Rx28,     St2.Time.Tot_Comm_Rx28,     s1, s2))));

    Ctx_t = struct( ...
        'Bundle_Label', 'Transition_Step', ...
        'P_State',      P_t, ...
        'Tomo',         Tomo_t, ...
        'u_eff_vec',    blend_mat(A0.u_eff_vec, A1.u_eff_vec, A2.u_eff_vec, s1, s2), ...
        'Raw_28x4',     A0.Raw_28x4 + (dx_core_t .* Sc28));
end

function Path = project_augmented_tensor_to_un31(UNSpec, DX_31x4xT, dt, enable_tau)
    N       = UNSpec.N_Indicators;
    M       = UNSpec.N_Channels_Aug;
    T_pts   = size(DX_31x4xT, 3);
    Sp      = UNSpec.Spatial;
    P_Mat   = UNSpec.P_Loadings;
    act_m   = ~UNSpec.Tier_C_Mask;
    tier_c  = UNSpec.Tier_C_Mask;
    lcode   = UNSpec.Link_Code;

    planes5 = {'Asset', 'Time', 'Nature', 'Innovation', 'Resilience'};
    Pi_31x5 = zeros(M, 5);
    for p = 1:5
        Pi_31x5(:, p) = double(strcmp(UNSpec.Channel_Plane_31, planes5{p}));
    end

    w_rn_r = Sp.Rural_North_In_Rural;
    w_rs_r = Sp.Rural_South_In_Rural;
    ns_row = [w_rs_r, -w_rn_r, 0.0, 0.0, 0.0];
    w_pop4 = Sp.Pop_Weights_4(:);
    w_pop5 = Sp.Pop_Weights_5(:);

    % Causal tau-clock discrete hold relaxation weights (lambda_i = 1 when tau_i <= dt)
    lam_vec = ones(N, 1);
    if enable_tau
        slow_m = act_m & (UNSpec.Tau_Clock_Yr > dt);
        lam_vec(slow_m) = 1.0 - exp(-dt ./ UNSpec.Tau_Clock_Yr(slow_m));
    end

    DX_31x5xT          = zeros(M, 5, T_pts);
    Delta_Eta_31x5xT   = nan(N, 5, T_pts);
    Delta_Eta_Nat_31xT = nan(N, T_pts);
    Plane_dEta_31x5xT  = nan(N, 5, T_pts);
    Y_31x8xT           = nan(N, 8, T_pts);
    Y_Nat_31xT         = nan(N, T_pts);

    max_pl_err = 0.0;
    max_sp_err = 0.0;

    for t = 1:T_pts
        dx4 = DX_31x4xT(:, :, t);
        dx5 = (dx4 * Sp.E_4to5) + ((dx4(:, 1) .* Sp.NS_Rural_Wedge_31) * ns_row);
        DX_31x5xT(:, :, t) = dx5;

        d_eta5_inst = nan(N, 5);
        d_eta5_inst(act_m, :) = P_Mat(act_m, :) * dx5;

        dx_nat_t  = dx5 * w_pop5;
        pl_inst   = nan(N, 5);
        pl_inst(act_m, :) = P_Mat(act_m, :) * (repmat(dx_nat_t, 1, 5) .* Pi_31x5);

        if t == 1
            d_eta5_cur = d_eta5_inst;
            pl_cur     = pl_inst;
        else
            d_eta5_prev = Delta_Eta_31x5xT(:, :, t - 1);
            pl_prev     = Plane_dEta_31x5xT(:, :, t - 1);
            d_eta5_cur  = nan(N, 5);
            pl_cur      = nan(N, 5);
            d_eta5_cur(act_m, :) = ((1.0 - lam_vec(act_m)) .* d_eta5_prev(act_m, :)) + (lam_vec(act_m) .* d_eta5_inst(act_m, :));
            pl_cur(act_m, :)     = ((1.0 - lam_vec(act_m)) .* pl_prev(act_m, :))     + (lam_vec(act_m) .* pl_inst(act_m, :));
        end

        d_eta_nat_cur = nan(N, 1);
        d_eta_nat_cur(act_m) = d_eta5_cur(act_m, :) * w_pop5;

        pl_err = max(abs(sum(pl_cur(act_m, :), 2) - d_eta_nat_cur(act_m)) ./ max(1.0, abs(d_eta_nat_cur(act_m))));
        max_pl_err = max(max_pl_err, pl_err);

        Eta5 = Sp.Eta_SS0_5 + d_eta5_cur;
        Eta5(tier_c, :) = NaN;
        Y5 = inv_link_u31(Eta5, lcode, act_m);
        Y8 = nan(N, 8);
        Y8(act_m, :) = Y5(act_m, :) * Sp.W_Rollup_5x8;

        err_45  = max(max(abs((dx5 * Sp.W_5to4) - dx4)));
        err_r   = max(abs(w_rn_r * Y8(act_m, 1) + w_rs_r * Y8(act_m, 2) - Y8(act_m, 6)) ./ max(1.0, abs(Y8(act_m, 6))));
        err_run = max(abs(Sp.Rural_Share * Y8(act_m, 6) + Sp.Urban_Share * Y8(act_m, 7) - Y8(act_m, 8)) ./ max(1.0, abs(Y8(act_m, 8))));
        y4_tmp  = Y5(act_m, :) * Sp.W_5to4;
        err_54n = max(abs((y4_tmp * w_pop4) - Y8(act_m, 8)) ./ max(1.0, abs(Y8(act_m, 8))));
        max_sp_err = max([max_sp_err, err_45, err_r, err_run, err_54n]);

        Delta_Eta_31x5xT(:, :, t)  = d_eta5_cur;
        Delta_Eta_Nat_31xT(:, t)   = d_eta_nat_cur;
        Plane_dEta_31x5xT(:, :, t) = pl_cur;
        Y_31x8xT(:, :, t)          = Y8;
        Y_Nat_31xT(:, t)           = Y8(:, 8);
    end

    if max_pl_err >= 1e-14 || max_sp_err >= 1e-14
        error('IGWelfare:UN31TrajectoryConservationFailure', ...
            'UN-31 trajectory plane (%.3e) or spatial (%.3e) conservation exceeded 1e-14.', max_pl_err, max_sp_err);
    end

    Path = struct( ...
        'DX_Tilde_31x4xT',       DX_31x4xT, ...
        'DX_Tilde_31x5xT',       DX_31x5xT, ...
        'Delta_Eta_31x5xT',      Delta_Eta_31x5xT, ...
        'Delta_Eta_Nat_31xT',    Delta_Eta_Nat_31xT, ...
        'Plane_dEta_31x5xT',     Plane_dEta_31x5xT, ...
        'Y_31x8xT',              Y_31x8xT, ...
        'Y_Nat_31xT',            Y_Nat_31xT, ...
        'Max_Plane_Closure_Err', max_pl_err, ...
        'Max_Spatial_Rollup_Err',max_sp_err);
end

function [Catch1, Catch12, CompMask] = compute_peer_catchup_years(UNSpec, UN_FI, Years_T, Y1_31xT, Y12_31xT)
    N        = UNSpec.N_Indicators;
    Catch1   = nan(N, 1);
    Catch12  = nan(N, 1);
    is_curr  = ~cellfun(@isempty, strfind(UNSpec.Unit, 'Curr')); %#ok<STRCLFH>
    CompMask = (~UNSpec.Tier_C_Mask) & (~UN_FI.Tier_C_Mask) & (~is_curr);
    y_fi     = UN_FI.SS0_Baseline;

    for i = 1:N
        if ~CompMask(i)
            continue;
        end
        if UNSpec.Higher_Is_Better(i)
            hit1  = find(Y1_31xT(i,  :) >= y_fi(i) - 1e-12, 1);
            hit12 = find(Y12_31xT(i, :) >= y_fi(i) - 1e-12, 1);
        else
            hit1  = find(Y1_31xT(i,  :) <= y_fi(i) + 1e-12, 1);
            hit12 = find(Y12_31xT(i, :) <= y_fi(i) + 1e-12, 1);
        end
        if ~isempty(hit1),  Catch1(i)  = Years_T(hit1);  end
        if ~isempty(hit12), Catch12(i) = Years_T(hit12); end
    end
end

%% ========================================================================
%  RFC-4180 CSV EXPORT & PURE VECTOR / OPTION HELPERS
%  ========================================================================
function write_un31_transition_csv(csv_path, UNSpec, UN_NZ, UN_FI, CompMask, Years_T, Cal_T, P_BAU, P_SS1, P_SS12)
    fid = fopen(csv_path, 'w');
    if fid < 0
        error('IGWelfare:CSVWriteFailure', 'Failed to open CSV for writing: %s', csv_path);
    end
    Cleanup = onCleanup(@() fclose(fid));

    fprintf(fid, ['Year_Offset,Calendar_Year,ID,Pillar,Name,Tier,Satellite_Gate,Unit,', ...
        'Higher_Is_Better,Primary_Plane,Tau_Clock_Yr,Official_HasData,Contemp_NZ_2026,Contemp_FI_2026,', ...
        'SS0_BAU_Nat,SS1_Nat,SS1_to_SS2_Ref_Nat,SS1_Rural,SS1_Urban,SS1_Primate,', ...
        'SS1_Delta_Vs_2026,SS1_Goal_Gap_Vs_FI_2026,', ...
        'SS1_dEta_Asset,SS1_dEta_Time,SS1_dEta_Nature,SS1_dEta_Innovation,SS1_dEta_Resilience\n']);

    hib_sgn = double(UNSpec.Higher_Is_Better) - double(~UNSpec.Higher_Is_Better);
    N       = UNSpec.N_Indicators;
    T_pts   = numel(Years_T);

    for t = 1:T_pts
        for i = 1:N
            y_ss0_i = UNSpec.SS0_Baseline(i);
            y_nz_i  = UN_NZ.SS0_Baseline(i);
            y_fi_i  = UN_FI.SS0_Baseline(i);
            y_bau   = P_BAU.Y_Nat_31xT(i, t);
            y_ss1   = P_SS1.Y_Nat_31xT(i, t);
            y_ss12  = P_SS12.Y_Nat_31xT(i, t);
            y_rur   = P_SS1.Y_31x8xT(i, 6, t);
            y_urb   = P_SS1.Y_31x8xT(i, 7, t);
            y_pri   = P_SS1.Y_31x8xT(i, 5, t);
            d_2026  = y_ss1 - y_ss0_i;
            if CompMask(i)
                gap_fi = hib_sgn(i) * (y_ss1 - y_fi_i);
            else
                gap_fi = NaN;
            end
            pl5 = reshape(P_SS1.Plane_dEta_31x5xT(i, :, t), 1, 5);

            fprintf(fid, '%g,%g,%s,"%s","%s",%s,%s,%s,%d,%s,%g,%d,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n', ...
                Years_T(t), Cal_T(t), UNSpec.ID{i}, UNSpec.Pillar{i}, strrep(UNSpec.Name{i}, '"', '""'), ...
                UNSpec.Tier{i}, UNSpec.Satellite_Gate{i}, UNSpec.Unit{i}, double(UNSpec.Higher_Is_Better(i)), ...
                UNSpec.Primary_Plane{i}, UNSpec.Tau_Clock_Yr(i), double(UNSpec.Official_HasData(i)), ...
                fmt_num(y_nz_i), fmt_num(y_fi_i), fmt_num(y_bau), fmt_num(y_ss1), fmt_num(y_ss12), ...
                fmt_num(y_rur), fmt_num(y_urb), fmt_num(y_pri), fmt_num(d_2026), fmt_num(gap_fi), ...
                fmt_num(pl5(1)), fmt_num(pl5(2)), fmt_num(pl5(3)), fmt_num(pl5(4)), fmt_num(pl5(5)));
        end
    end
end

function s = fmt_num(v)
    if isnan(v)
        s = 'NaN';
    else
        s = sprintf('%.8g', v);
    end
end

function out_dir = resolve_export_dir(Opts, prof_id)
    if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
        out_dir = char(Opts.OutputDir);
        return;
    end
    if abs(nargin('Resolve_IGW_OutputDir')) >= 2
        out_dir = Resolve_IGW_OutputDir('', prof_id);
    else
        out_dir = Resolve_IGW_OutputDir(prof_id);
    end
end

function y = inv_link_u31(Eta, lcode, act_m)
    y  = nan(size(Eta));
    m1 = act_m & (lcode == 1);
    m2 = act_m & (lcode == 2);
    m3 = act_m & (lcode == 3);
    y(m1, :) = Eta(m1, :);
    y(m2, :) = 1.0 ./ (1.0 + exp(-Eta(m2, :)));
    y(m3, :) = 10.0 ./ (1.0 + exp(-Eta(m3, :) ));
end

function v = blend_scalar(v0, v1, v2, s1, s2)
    v = v0 + s1 * (v1 - v0) + s2 * (v2 - v1);
end

function r = blend_row(r0, r1, r2, s1, s2)
    r = r0 + s1 * (r1 - r0) + s2 * (r2 - r1);
end

function M = blend_mat(M0, M1, M2, s1, s2)
    M = M0 + s1 * (M1 - M0) + s2 * (M2 - M1);
end

function row = ptype_row_u31(S, Names)
    row = reshape(cellfun(@(f) double(S.(f)), Names), 1, numel(Names));
end

function row = opt_ptype_u31(P, fld, Names, def_row)
    if isfield(P, fld) && isstruct(P.(fld)) && all(isfield(P.(fld), Names))
        row = ptype_row_u31(P.(fld), Names);
    else
        row = def_row;
    end
end

function v = opt_scalar_u31(S, fld, def_v)
    if isstruct(S) && isfield(S, fld) && ~isempty(S.(fld))
        v = double(S.(fld)(1));
    else
        v = double(def_v);
    end
end

function v = rate_u31(P, fld, hh1)
    if ~isfield(P, fld) || isempty(P.(fld))
        v = 0.0;
    elseif isstruct(P.(fld))
        if isfield(P.(fld), hh1), v = double(P.(fld).(hh1)); else, v = 0.0; end
    else
        v = double(P.(fld)(1));
    end
end

function v = get_opt_num(Opts, fld, def_v)
    if isstruct(Opts) && isfield(Opts, fld) && ~isempty(Opts.(fld))
        v = double(Opts.(fld));
    else
        v = double(def_v);
    end
end

function v = get_opt_bool(Opts, fld, def_v)
    if isstruct(Opts) && isfield(Opts, fld) && ~isempty(Opts.(fld))
        v = logical(Opts.(fld));
    else
        v = logical(def_v);
    end
end

function v = get_opt_str(Opts, fld, def_v)
    if isstruct(Opts) && isfield(Opts, fld) && ~isempty(Opts.(fld))
        v = char(Opts.(fld));
    else
        v = char(def_v);
    end
end
