function SatOut = Compute_Wellbeing_Satellites(Arg1, Arg2, Arg3, Arg4, Arg5)
% COMPUTE_WELLBEING_SATELLITES Evaluates the 3 read-only downstream wellbeing satellites.
%
% Calling modes:
%   1. Fast context pass-through (zero duplicate upstream solves):
%      SatOut = Compute_Wellbeing_Satellites(PolCtx, BaseCtx, WBSpec, Catalog, Opts)
%   2. Standalone policy evaluation:
%      SatOut = Compute_Wellbeing_Satellites(ParamsOrProfileID, BundleSpec, Opts)
%
% Satellites (ordered as declared in Downstream_Satellites_3):
%   1. sat_gender_pay_gap     : Two-channel Oaxaca-Blinder occupational (C25, C09, S3)
%                               + Waring unpaid-care / Gate-1 ECE / Blau-Kahn dispersion wedge.
%   2. sat_pareto_top1_wealth : Spliced Pareto Type-I right-tail above p90 (s_1 = s_10 * (1/10)^(1 - 1/alpha))
%                               coupled to Hirano-Toda Q capitalization, LVT/estate levies, & YouthGrant.
%   3. sat_transit_250m_share : Regional effective 250m frequent-transit & active-corridor catchment
%                               with headway anti-ghost-stop gating and Topkis TOD infill supermodularity.

    if nargin >= 4 && isstruct(Arg1) && isfield(Arg1, 'Raw_28x4') && isfield(Arg1, 'P_State')
        PolCtx  = Arg1;
        BaseCtx = Arg2;
        WBSpec  = Arg3;
        Catalog = Arg4;
        if nargin < 5 || isempty(Arg5)
            Opts = struct();
        else
            Opts = Arg5;
        end
    else
        if nargin < 1 || isempty(Arg1)
            Params_In = Ensure_Workbench_Initialized();
        elseif ischar(Arg1) || isstring(Arg1)
            Params_In = Configure_Model_Params(struct('Profile_ID', char(Arg1)));
        elseif ~isfield(Arg1, 'Pop_Weights_4') || ~isfield(Arg1, 'Profile_ID')
            Params_In = Configure_Model_Params(Arg1);
        else
            Params_In = Arg1;
        end
        if nargin < 2 || isempty(Arg2)
            BundleSpec = 'baseline_2023';
        else
            BundleSpec = Arg2;
        end
        if nargin < 3 || isempty(Arg3)
            Opts = struct();
        else
            Opts = Arg3;
        end
        prof_id = char(Params_In.Profile_ID);
        WBSpec  = Load_Wellbeing_Projection_Spec(prof_id);
        Catalog = Load_Commitment_Catalog(prof_id);
        [PolCtx, BaseCtx] = build_standalone_contexts(Params_In, BundleSpec, WBSpec, Catalog, Opts);
    end

    Sat     = WBSpec.Satellites;
    Spatial = WBSpec.Spatial;
    BC      = WBSpec.Bridge_Config;

    if Sat.N_Satellites ~= 3
        error('IGWelfare:MissingSatelliteSpec', ...
            'Profile "%s" does not declare 3 Downstream_Satellites_3 entries.', WBSpec.Requested_Profile_ID);
    end

    sat_en_3 = resolve_sat_flags(Opts, Sat.Enabled_Defaults_3);

    % Evaluate baseline and policy states through the identical pure physical extractor
    ss0_opts = strip_policy_overrides(Opts);
    [Raw_SS0_3x4, Diag_SS0] = extract_satellite_raw_3x4(BaseCtx, BaseCtx, WBSpec, Catalog, ss0_opts);
    [Raw_Pol_3x4, Diag_Pol] = extract_satellite_raw_3x4(PolCtx,  BaseCtx, WBSpec, Catalog, Opts);

    Delta_Raw_3x4     = Raw_Pol_3x4 - Raw_SS0_3x4;
    DX_Tilde_Full_3x4 = Delta_Raw_3x4 ./ Sat.Channel_Scale_3;

    % Zero out disabled satellites in exported channel space (0-ULP downstream isolation)
    en_mask_3x4  = repmat(double(sat_en_3), 1, size(DX_Tilde_Full_3x4, 2));
    DX_Tilde_3x4 = DX_Tilde_Full_3x4 .* en_mask_3x4;

    % Functorial 4 -> 5 Rural split preserving DX_Tilde_3x5 * W_5to4 == DX_Tilde_3x4 (< 1e-15)
    w_rn_r = Spatial.Rural_North_In_Rural;
    w_rs_r = Spatial.Rural_South_In_Rural;
    ns_row = [w_rs_r, -w_rn_r, 0.0, 0.0, 0.0];

    DX_Tilde_Full_3x5 = (DX_Tilde_Full_3x4 * Spatial.E_4to5) ...
                      + ((DX_Tilde_Full_3x4(:, 1) .* Sat.NS_Rural_Wedge_3) * ns_row);
    DX_Tilde_3x5      = (DX_Tilde_3x4 * Spatial.E_4to5) ...
                      + ((DX_Tilde_3x4(:, 1) .* Sat.NS_Rural_Wedge_3) * ns_row);

    w_pop_4          = Spatial.Pop_Weights_4(:);
    w_pop_5          = Spatial.Pop_Weights_5(:);
    DX_Tilde_Nat_3x1 = DX_Tilde_3x4 * w_pop_4;
    DX_Full_Nat_3x1  = DX_Tilde_Full_3x4 * w_pop_4;

    % Regional link-space and natural-unit outcomes across [Rural_North..National] (8 columns)
    Delta_Eta_Full_3x5 = Sat.Self_Loading_3 .* DX_Tilde_Full_3x5;
    Eta_Full_3x5       = Sat.Eta_SS0_3x5 + Delta_Eta_Full_3x5;
    Y_Full_3x5         = eval_inv_link(Eta_Full_3x5, Sat.Link_Code_3);
    Y_Full_3x8         = Y_Full_3x5 * Spatial.W_Rollup_5x8;
    Delta_Y_Full_3x8   = Y_Full_3x8 - Sat.Y_SS0_3x8;

    % Direct national link evaluation (matching Table 44 convention)
    eta0_nat_3         = eval_fwd_link(Sat.SS0_Baseline_3, Sat.Link_Code_3);
    Delta_Eta_Nat_3x1  = Sat.Self_Loading_3 .* DX_Full_Nat_3x1;
    Y_Nat_Direct_3x1   = eval_inv_link(eta0_nat_3 + Delta_Eta_Nat_3x1, Sat.Link_Code_3);

    % Spatial conservation audit (< 1e-14 relative ULP gates across all 3 satellites)
    err_4to5 = max(max(abs((DX_Tilde_Full_3x5 * Spatial.W_5to4) - DX_Tilde_Full_3x4)));
    err_rur  = max(abs(w_rn_r * Y_Full_3x8(:, 1) + w_rs_r * Y_Full_3x8(:, 2) - Y_Full_3x8(:, 6)) ...
                   ./ max(1.0, abs(Y_Full_3x8(:, 6))));
    err_ru_n = max(abs(Spatial.Rural_Share * Y_Full_3x8(:, 6) + Spatial.Urban_Share * Y_Full_3x8(:, 7) - Y_Full_3x8(:, 8)) ...
                   ./ max(1.0, abs(Y_Full_3x8(:, 8))));
    y4_from5 = Y_Full_3x5 * Spatial.W_5to4;
    err_54n  = max(abs((y4_from5 * w_pop_4) - Y_Full_3x8(:, 8)) ./ max(1.0, abs(Y_Full_3x8(:, 8))));
    max_sp_e = max([err_4to5, err_rur, err_ru_n, err_54n]);

    if max_sp_e >= 1e-14
        error('IGWelfare:SatelliteSpatialConservationFailure', ...
            'Satellite 4<->5->8 spatial conservation residual %.3e exceeded 1e-14.', max_sp_e);
    end

    % Apply strict ker(H) = NaN masking on disabled satellites
    Delta_Eta_Masked_3x5 = Delta_Eta_Full_3x5;
    Y_Masked_3x8         = Y_Full_3x8;
    Delta_Y_Masked_3x8   = Delta_Y_Full_3x8;
    Y_Nat_Masked_3x1     = Y_Nat_Direct_3x1;

    off_m = ~sat_en_3;
    Delta_Eta_Masked_3x5(off_m, :) = NaN;
    Y_Masked_3x8(off_m, :)         = NaN;
    Delta_Y_Masked_3x8(off_m, :)   = NaN;
    Y_Nat_Masked_3x1(off_m)        = NaN;

    % Ring-2 daily commuting time companion diagnostic (CITY_02 minutes/workday)
    comm_min_ss0_1x4 = (Diag_SS0.Tot_Comm_HrWk_1x4 / BC.commute_workdays_per_wk) * 60;
    comm_min_pol_1x4 = (Diag_Pol.Tot_Comm_HrWk_1x4 / BC.commute_workdays_per_wk) * 60;
    comm_min_pol_1x5 = comm_min_pol_1x4 * Spatial.E_4to5;
    comm_min_pol_1x8 = comm_min_pol_1x5 * Spatial.W_Rollup_5x8;

    SatOut = struct();
    SatOut.Profile_ID             = WBSpec.Requested_Profile_ID;
    SatOut.Bundle_Label           = PolCtx.Bundle_Label;
    SatOut.Keys_3                 = Sat.Keys_3;
    SatOut.Planes_3               = Sat.Planes_3;
    SatOut.Units_3                = Sat.Unit_3;
    SatOut.Higher_Is_Better_3     = Sat.Higher_Is_Better_3;
    SatOut.Enabled_3              = sat_en_3;
    SatOut.SS0_Baseline_3         = Sat.SS0_Baseline_3;
    SatOut.Y_SS0_3x8              = Sat.Y_SS0_3x8;
    SatOut.Raw_SS0_3x4            = Raw_SS0_3x4;
    SatOut.Raw_Policy_3x4         = Raw_Pol_3x4;
    SatOut.Delta_Raw_3x4          = Delta_Raw_3x4;
    SatOut.DX_Tilde_3x4           = DX_Tilde_3x4;
    SatOut.DX_Tilde_3x5           = DX_Tilde_3x5;
    SatOut.DX_Tilde_Nat_3x1       = DX_Tilde_Nat_3x1;
    SatOut.DX_Tilde_Unmasked_3x4  = DX_Tilde_Full_3x4;
    SatOut.DX_Tilde_Unmasked_3x5  = DX_Tilde_Full_3x5;
    SatOut.DX_Tilde_Unmasked_3x1  = DX_Full_Nat_3x1;
    SatOut.Delta_Eta_3x5          = Delta_Eta_Masked_3x5;
    SatOut.Y_3x8                  = Y_Masked_3x8;
    SatOut.Delta_Y_3x8            = Delta_Y_Masked_3x8;
    SatOut.Y_Nat_Direct_3x1       = Y_Nat_Masked_3x1;
    SatOut.Y_Unmasked_3x8         = Y_Full_3x8;
    SatOut.Delta_Y_Unmasked_3x8   = Delta_Y_Full_3x8;
    SatOut.Err_4to5_LeftInv       = err_4to5;
    SatOut.Err_Rural_Split        = err_rur;
    SatOut.Err_Rural_Urban_Nat    = err_ru_n;
    SatOut.Err_5to4_To_National   = err_54n;
    SatOut.Max_Spatial_Rollup_Err = max_sp_e;
    SatOut.Diagnostics            = struct( ...
        'GPG_Occ_Wedge_1x4',             Diag_Pol.GPG_Occ_Wedge_1x4, ...
        'GPG_Care_Wedge_1x4',            Diag_Pol.GPG_Care_Wedge_1x4, ...
        'Pareto_Alpha_SS0',              Sat.Pareto_Alpha_SS0, ...
        'Pareto_Alpha_1x4',              Diag_Pol.Pareto_Alpha_1x4, ...
        'Pareto_Top10_Share_1x4',        Diag_Pol.Pareto_Top10_Share_1x4, ...
        'Pareto_Land_Top1_Share_1x4',    Diag_Pol.Pareto_Land_Top1_1x4, ...
        'Pareto_Equity_Top1_Share_1x4',  Diag_Pol.Pareto_Equity_Top1_1x4, ...
        'Transit_Corridor_Term_1x4',     Diag_Pol.Transit_Corridor_1x4, ...
        'Transit_Freq_Term_1x4',         Diag_Pol.Transit_Freq_1x4, ...
        'Transit_Infill_Term_1x4',       Diag_Pol.Transit_Infill_1x4, ...
        'Transit_TOD_Synergy_1x4',       Diag_Pol.Transit_TOD_Syn_1x4, ...
        'Commute_Min_Day_SS0_1x4',       comm_min_ss0_1x4, ...
        'Commute_Min_Day_Policy_1x4',    comm_min_pol_1x4, ...
        'Commute_Min_Day_Policy_1x8',    comm_min_pol_1x8);
end

%% ========================================================================
%  PURE PHYSICAL & DISTRIBUTIONAL SATELLITE EXTRACTOR ([3 x 4])
%  ========================================================================
function [Raw_3x4, Diag] = extract_satellite_raw_3x4(Ctx, BaseCtx, WBSpec, Catalog, Opts)
    BC       = WBSpec.Bridge_Config;
    Sat      = WBSpec.Satellites;
    Sc28     = WBSpec.Channel_Scale_28;
    P        = Ctx.P_State;
    P0       = BaseCtx.P_State;
    Regions  = P0.Regions;
    R        = numel(Regions);
    HH_Names = strcat('HH_', Regions);
    Fm_Names = strcat('Firm_', Regions);

    % 1. Upstream solved prices, fiscal rates, and Ring 1-5 channels
    Q0_row = ptype_row_local(P0.Q_reg, HH_Names);
    if isfield(Opts, 'Q_Mult_Override_1x4') && numel(Opts.Q_Mult_Override_1x4) == R
        Q_row = Q0_row .* reshape(double(Opts.Q_Mult_Override_1x4), 1, R);
    else
        Q_row = ptype_row_local(P.Q_reg, HH_Names);
    end
    dQ_rel_row = (Q_row - Q0_row) ./ max(1e-6, Q0_row);

    ebar_row  = ptype_row_local(P.ebar_energy,  HH_Names);
    ebar0_row = ptype_row_local(P0.ebar_energy, HH_Names);
    mu_row    = ptype_row_local(P.mu_maint,     HH_Names);
    mu0_row   = ptype_row_local(P0.mu_maint,    HH_Names);
    mu_wed    = mu_row - mu0_row;

    tau_a0 = extract_rate_local(P0, 'tau_a', HH_Names{1});
    tau_b0 = extract_rate_local(P0, 'tau_b', HH_Names{1});
    tau_k0 = double(P0.tau_k);
    yg0    = double(P0.YouthGrant);

    tau_a  = get_override_scalar(Opts, 'tau_a_Override',      extract_rate_local(P, 'tau_a', HH_Names{1}));
    tau_b  = get_override_scalar(Opts, 'tau_b_Override',      extract_rate_local(P, 'tau_b', HH_Names{1}));
    tau_k  = get_override_scalar(Opts, 'tau_k_Override',      double(P.tau_k));
    ygrant = get_override_scalar(Opts, 'YouthGrant_Override', double(P.YouthGrant));

    Raw28  = Ctx.Raw_28x4;
    Raw280 = BaseCtx.Raw_28x4;

    gini_d = Raw28(3,  :) - Raw280(3,  :);
    kuia_d = Raw28(10, :) - Raw280(10, :);
    g1_d   = Raw28(20, :) - Raw280(20, :);
    s1_d_n = (Raw28(24, :) - Raw280(24, :)) / Sc28(24);
    s3_d_n = (Raw28(25, :) - Raw280(25, :)) / Sc28(25);

    % Ring-2 168-hour time allocations from Project_FourRing_Tomography
    St_Pol  = Ctx.Tomo.State_Policy;
    St_SS0  = BaseCtx.Tomo.State_Policy;
    W_Pol   = St_Pol.W_Rx28;
    W_SS0   = St_SS0.W_Rx28;

    con_pol = reshape(sum(St_Pol.Time.Conscript_Hr_Rx28 .* W_Pol, 2), 1, R);
    con_ss0 = reshape(sum(St_SS0.Time.Conscript_Hr_Rx28 .* W_SS0, 2), 1, R);
    act_pol = reshape(sum(St_Pol.Time.Act_Comm_Rx28     .* W_Pol, 2), 1, R);
    act_ss0 = reshape(sum(St_SS0.Time.Act_Comm_Rx28     .* W_SS0, 2), 1, R);
    tot_pol = reshape(sum(St_Pol.Time.Tot_Comm_Rx28     .* W_Pol, 2), 1, R);
    tot_ss0 = reshape(sum(St_SS0.Time.Tot_Comm_Rx28     .* W_SS0, 2), 1, R);

    act_sh_pol = act_pol ./ max(1e-6, tot_pol);
    act_sh_ss0 = act_ss0 ./ max(1e-6, tot_ss0);
    d_act_sh   = act_sh_pol - act_sh_ss0;

    % --- Satellite 1: Gender Pay Gap (Oaxaca-Blinder Occupational + Care Wedge) ---
    u_c25 = extract_commitment_eff_dial(Ctx.u_eff_vec, Catalog, 'C25_');
    u_c09 = extract_commitment_eff_dial(Ctx.u_eff_vec, Catalog, 'C09_');

    gpg_occ_1x4  = (-BC.gpg_occ_c25_coeff * u_c25) ...
                 + (-BC.gpg_occ_c09_coeff * u_c09) ...
                 - (BC.gpg_s3_retention_coeff * s3_d_n);

    gpg_care_1x4 = (-BC.gpg_gate1_ece_coeff     * g1_d) ...
                 + (BC.gpg_conscript_care_coeff * ((con_pol - con_ss0) / BC.std_fte_hr_wk)) ...
                 - (BC.gpg_kuia_relief_coeff    * kuia_d) ...
                 + (BC.gpg_gini_structure_coeff * gini_d);

    raw_gpg_1x4  = Sat.SS0_Baseline_3(1) + gpg_occ_1x4 + gpg_care_1x4;

    % --- Satellite 2: Spliced Pareto Right-Tail Top-1% Net-Wealth Share ---
    s10_0      = BC.pareto_top10_share_ss0;
    land_w     = BC.pareto_land_prop_share_top1;
    trust_leak = BC.pareto_trust_shield_leakage;

    s10_raw = s10_0 ...
            - (BC.pareto_ygrant_top10_compress * (ygrant - yg0)) ...
            + (BC.pareto_gini_top10_weight     * gini_d) ...
            + (BC.pareto_q_top10_weight        * land_w * dQ_rel_row);
    s10_1x4 = min(1.0 - 1e-6, max(1e-6, s10_raw));

    gen_span_yr = max(1.0, double(P0.Jr) * double(P0.dt));
    d_tau_ab    = ((tau_a - tau_a0) + ((tau_b - tau_b0) / gen_span_yr)) * (1.0 - trust_leak);
    d_r_tau_k   = double(P0.r) * (tau_k - tau_k0);
    unpaired_k  = min(0.0, d_r_tau_k + d_tau_ab);

    d_alpha_1x4 = (BC.pareto_tau_ab_alpha_gain   * d_tau_ab) ...
                - (BC.pareto_q_alpha_gain        * land_w * dQ_rel_row) ...
                + (BC.pareto_tau_k_cut_alpha_drag * unpaired_k);

    alpha_1x4   = max(BC.pareto_alpha_floor, Sat.Pareto_Alpha_SS0 + d_alpha_1x4);
    tail_ratio  = (1.0 / 10.0) .^ (1.0 - (1.0 ./ alpha_1x4));
    raw_p1_1x4  = s10_1x4 .* tail_ratio;

    if isfield(Opts, 'zh_Share_Override_1x4') && numel(Opts.zh_Share_Override_1x4) == R
        zh_mult = reshape(double(Opts.zh_Share_Override_1x4), 1, R);
    else
        zh_pol  = reshape(cellfun(@(f) double(P.z_f_grid.(f)(2)),  Fm_Names), 1, R);
        zh_ss0  = reshape(cellfun(@(f) double(P0.z_f_grid.(f)(2)), Fm_Names), 1, R);
        zh_mult = zh_pol ./ max(1e-9, zh_ss0);
    end
    land_wt_dyn = min(1.0 - 1e-6, max(1e-6, ...
        (land_w * (1.0 + dQ_rel_row)) ./ max(1e-6, land_w * (1.0 + dQ_rel_row) + (1.0 - land_w) * zh_mult)));

    % --- Satellite 3: Intra-Urban 250m Frequent-Transit & Corridor Connectivity ---
    if R == 5
        morph_1xR = [BC.transit_morph_rural, BC.transit_morph_rural, ...
                     BC.transit_morph_small, BC.transit_morph_large, BC.transit_morph_primate];
    else
        morph_1xR = [BC.transit_morph_rural, BC.transit_morph_small, ...
                     BC.transit_morph_large, BC.transit_morph_primate];
    end

    tr_corr_1x4   = (BC.transit_act_corridor_gain * d_act_sh) + (BC.transit_s1_trunk_gain * s1_d_n);
    tr_freq_1x4   = (-BC.transit_ebar_freq_elast * ((ebar_row - ebar0_row) ./ max(1e-9, ebar0_row))) ...
                  - (BC.transit_mun_rates_freq_drag * mu_wed);
    tr_infill_1x4 = BC.transit_q_infill_gain * (-dQ_rel_row);
    tr_tod_1x4    = BC.transit_tod_synergy_gain * max(0.0, -dQ_rel_row) .* max(0.0, d_act_sh);

    raw_tr_1x4 = Sat.SS0_Baseline_3(3) ...
               + morph_1xR .* (tr_corr_1x4 + tr_freq_1x4 + tr_infill_1x4 + tr_tod_1x4);

    Raw_3x4 = [raw_gpg_1x4; raw_p1_1x4; raw_tr_1x4];

    Diag = struct( ...
        'GPG_Occ_Wedge_1x4',     gpg_occ_1x4, ...
        'GPG_Care_Wedge_1x4',    gpg_care_1x4, ...
        'Pareto_Alpha_1x4',      alpha_1x4, ...
        'Pareto_Top10_Share_1x4',s10_1x4, ...
        'Pareto_Land_Top1_1x4',  raw_p1_1x4 .* land_wt_dyn, ...
        'Pareto_Equity_Top1_1x4',raw_p1_1x4 .* (1.0 - land_wt_dyn), ...
        'Transit_Corridor_1x4',  morph_1xR .* tr_corr_1x4, ...
        'Transit_Freq_1x4',      morph_1xR .* tr_freq_1x4, ...
        'Transit_Infill_1x4',    morph_1xR .* tr_infill_1x4, ...
        'Transit_TOD_Syn_1x4',   morph_1xR .* tr_tod_1x4, ...
        'Tot_Comm_HrWk_1x4',     tot_pol);
end

%% ========================================================================
%  STANDALONE CONTEXT BUILDER & PURE LINK / CATALOG HELPERS
%  ========================================================================
function [PolCtx, BaseCtx] = build_standalone_contexts(Params_In, BundleSpec, WBSpec, Catalog, Opts)
    wb_opts = struct('Write_CSV', false, 'Evaluate_Pair_Synergy', false, 'Attach_Satellites', false);
    if isfield(Opts, 'Core13Scale') && ~isempty(Opts.Core13Scale)
        wb_opts.Core13Scale = Opts.Core13Scale;
    end
    if isfield(Opts, 'DirectScale') && ~isempty(Opts.DirectScale)
        wb_opts.DirectScale = Opts.DirectScale;
    end

    Out0   = Project_Policy_To_Wellbeing(Params_In, 'baseline_2023', wb_opts);
    OutPol = Project_Policy_To_Wellbeing(Params_In, BundleSpec, wb_opts);

    cpb_opts = struct('Attach_SDG_Ledger', false, 'Enable_SDG_Feedback', false, ...
                      'Attach_FourRing_Tomography', false, 'Enable_Tomography_Feedback', false);
    if isfield(wb_opts, 'Core13Scale'), cpb_opts.Core13Scale = wb_opts.Core13Scale; end
    if isfield(wb_opts, 'DirectScale'), cpb_opts.DirectScale = wb_opts.DirectScale; end

    [P_SS0, ~, Meta_SS0] = Compose_Policy_Bundle(Params_In, struct(), 'baseline_2023', cpb_opts, struct());
    if all(abs(OutPol.u_raw_vec) == 0.0)
        P_Pol    = P_SS0;
        Meta_Pol = Meta_SS0;
    else
        [P_Pol, ~, Meta_Pol] = Compose_Policy_Bundle(P_SS0, struct(), OutPol.Raw_Dials, cpb_opts, struct());
    end

    BaseCtx = struct( ...
        'Bundle_Label', Out0.Bundle_Label, ...
        'P_State',      P_SS0, ...
        'Meta',         Meta_SS0, ...
        'Tomo',         Out0.Tomography, ...
        'u_raw_vec',    Out0.u_raw_vec, ...
        'u_eff_vec',    Out0.u_eff_vec, ...
        'Raw_28x4',     Out0.Channels.Raw_SS0_28x4);

    PolCtx = struct( ...
        'Bundle_Label', OutPol.Bundle_Label, ...
        'P_State',      P_Pol, ...
        'Meta',         Meta_Pol, ...
        'Tomo',         OutPol.Tomography, ...
        'u_raw_vec',    OutPol.u_raw_vec, ...
        'u_eff_vec',    OutPol.u_eff_vec, ...
        'Raw_28x4',     OutPol.Channels.Raw_Policy_28x4);
    if isempty(WBSpec) || isempty(Catalog)
        error('IGWelfare:MissingSatelliteContext', 'WBSpec and Catalog must be non-empty.');
    end
end

function sat_en = resolve_sat_flags(Opts, def_3)
    sat_en = logical(def_3(:));
    if isfield(Opts, 'Enable_Satellites') && ~isempty(Opts.Enable_Satellites)
        tf = logical(Opts.Enable_Satellites);
        sat_en = [tf; tf; tf];
    end
    if isfield(Opts, 'Enable_GenderGap_Satellite') && ~isempty(Opts.Enable_GenderGap_Satellite)
        sat_en(1) = logical(Opts.Enable_GenderGap_Satellite);
    end
    if isfield(Opts, 'Enable_ParetoWealth_Satellite') && ~isempty(Opts.Enable_ParetoWealth_Satellite)
        sat_en(2) = logical(Opts.Enable_ParetoWealth_Satellite);
    end
    if isfield(Opts, 'Enable_Transit250m_Satellite') && ~isempty(Opts.Enable_Transit250m_Satellite)
        sat_en(3) = logical(Opts.Enable_Transit250m_Satellite);
    end
end

function ss0_opts = strip_policy_overrides(Opts)
    ss0_opts = Opts;
    ov_flds  = {'Q_Mult_Override_1x4', 'zh_Share_Override_1x4', ...
                'tau_a_Override', 'tau_b_Override', 'tau_k_Override', 'YouthGrant_Override'};
    for k = 1:numel(ov_flds)
        if isfield(ss0_opts, ov_flds{k})
            ss0_opts = rmfield(ss0_opts, ov_flds{k});
        end
    end
end

function u_val = extract_commitment_eff_dial(u_eff_vec, Catalog, prefix_str)
    m = strncmp(Catalog.Commitment_IDs(:), prefix_str, numel(prefix_str));
    if any(m)
        idx   = find(m, 1);
        u_val = double(u_eff_vec(idx));
    else
        u_val = 0.0;
    end
end

function row = ptype_row_local(S, Names)
    row = reshape(cellfun(@(f) double(S.(f)), Names), 1, numel(Names));
end

function v = extract_rate_local(P, fld, hh_first)
    if ~isfield(P, fld) || isempty(P.(fld))
        v = 0.0;
    elseif isstruct(P.(fld))
        if isfield(P.(fld), hh_first)
            v = double(P.(fld).(hh_first));
        else
            v = 0.0;
        end
    else
        v = double(P.(fld)(1));
    end
end

function v = get_override_scalar(Opts, fld, def_v)
    if isstruct(Opts) && isfield(Opts, fld) && ~isempty(Opts.(fld))
        v = double(Opts.(fld)(1));
    else
        v = def_v;
    end
end

function eta = eval_fwd_link(y, link_code)
    eta = nan(size(y));
    m1  = (link_code == 1);
    m2  = (link_code == 2);
    m3  = (link_code == 3);
    eta(m1, :) = y(m1, :);
    eta(m2, :) = log(y(m2, :) ./ (1.0 - y(m2, :)));
    eta(m3, :) = log((y(m3, :) / 10.0) ./ (1.0 - y(m3, :) / 10.0));
end

function y = eval_inv_link(eta, link_code)
    y  = nan(size(eta));
    m1 = (link_code == 1);
    m2 = (link_code == 2);
    m3 = (link_code == 3);
    y(m1, :) = eta(m1, :);
    y(m2, :) = 1.0 ./ (1.0 + exp(-eta(m2, :)));
    y(m3, :) = 10.0 ./ (1.0 + exp(-eta(m3, :)));
end
