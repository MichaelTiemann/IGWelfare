function GpgFB = Resolve_GenderGap_Spatial_GE_Feedback(Params_SS0, s1_vec, s2_vec, yr_vec, Opts)
% RESOLVE_GENDERGAP_SPATIAL_GE_FEEDBACK Opt-in Tier-2 Spatial GE shifter adapter for
% sat_gender_pay_gap care-bandwidth L_rel, Sector 4A C25/C09 retention & S3 slack,
% and honest upfront OPEX -> Crown net debt -> r_sov_spread routing (Sub-Wave B2).
%
% Invariants:
%   - Default OFF (0-ULP identity when Opts.Enable_GenderGap_GE_Feedback is false/omitted).
%   - Zero magic numbers: all elasticities and OPEX/spread rates reside in YAML.
%   - Causal Two-Key MIT isolation when evaluated on SS1-only vs SS1->SS2 legs.

    if nargin < 5 || isempty(Opts)
        Opts = struct();
    end

    s1_col = reshape(double(s1_vec), [], 1);
    s2_col = reshape(double(s2_vec), [], 1);
    T_pts  = numel(s1_col);
    N_reg  = numel(Params_SS0.Regions);

    has_yr_in = (nargin >= 4) && ~isempty(yr_vec);
    if has_yr_in
        yr_col = reshape(double(yr_vec), [], 1);
    else
        yr_col = ((0:(T_pts - 1))') * double(Params_SS0.dt);
    end

    en_gpg = isfield(Opts, 'Enable_GenderGap_GE_Feedback') && logical(Opts.Enable_GenderGap_GE_Feedback);
    if ~en_gpg
        GpgFB = struct( ...
            'Active',              false, ...
            'Care_Comp_TxN',       zeros(T_pts, N_reg), ...
            'Occ_Comp_TxN',        zeros(T_pts, N_reg), ...
            'L_rel_mult_TxN',      ones(T_pts, N_reg), ...
            'Emig_Rate_Delta_TxN', zeros(T_pts, N_reg), ...
            'S3_Slack_Add_TxN',    zeros(T_pts, N_reg), ...
            'OPEX_GDP_Flow_T',     zeros(T_pts, 1), ...
            'Net_Debt_Add_GDP_T',  zeros(T_pts, 1), ...
            'r_sov_spread_add_T',  zeros(T_pts, 1));
        return;
    end

    prof_id = char(Params_SS0.Profile_ID);
    Entry   = resolve_cached_gpg_anchors(Params_SS0, prof_id, Opts);
    WBSpec  = Entry.WBSpec;
    GF      = WBSpec.GE_Feedback.Params;
    Sp      = WBSpec.Spatial;

    n4 = numel(Sp.Pop_Weights_4);
    n5 = numel(Sp.Pop_Weights_5);
    if N_reg == n5
        care1_1xN = Entry.CareComp1_1x4 * Sp.E_4to5;
        care2_1xN = Entry.CareComp2_1x4 * Sp.E_4to5;
        occ1_1xN  = Entry.OccComp1_1x4  * Sp.E_4to5;
        occ2_1xN  = Entry.OccComp2_1x4  * Sp.E_4to5;
    elseif N_reg == n4
        care1_1xN = Entry.CareComp1_1x4;
        care2_1xN = Entry.CareComp2_1x4;
        occ1_1xN  = Entry.OccComp1_1x4;
        occ2_1xN  = Entry.OccComp2_1x4;
    else
        error('IGWelfare:UnsupportedRegionCount', ...
            'Unsupported region count %d in Resolve_GenderGap_Spatial_GE_Feedback.', N_reg);
    end

    % 1. Care-penalty compression -> female L_rel hours; Occupational compression -> retention & S3 slack
    care_TxN = s1_col .* care1_1xN + s2_col .* (care2_1xN - care1_1xN);
    occ_TxN  = s1_col .* occ1_1xN  + s2_col .* (occ2_1xN  - occ1_1xN);

    min_rat        = GF.transit_ge_ebar_min_ratio;
    L_rel_mult_TxN = max(min_rat, 1.0 + GF.gpg_ge_care_l_elast * care_TxN);
    emig_delta_TxN = -GF.gpg_ge_occ_emig_relief_elast * occ_TxN;
    s3_add_TxN     =  GF.gpg_ge_s3_slack_gain        * occ_TxN;

    % 2. Honest upfront C25 + C09 OPEX -> Crown net debt -> r_sov_spread loop
    opex1 = GF.gpg_ge_opex_gdp_c25_full * max(0.0, Entry.u_c25_1) ...
          + GF.gpg_ge_opex_gdp_c09_full * max(0.0, Entry.u_c09_1);
    opex2 = GF.gpg_ge_opex_gdp_c25_full * max(0.0, Entry.u_c25_2) ...
          + GF.gpg_ge_opex_gdp_c09_full * max(0.0, Entry.u_c09_2);

    opex_flow_T = s1_col * opex1 + s2_col * (opex2 - opex1);
    tau_pay     = GF.gpg_ge_debt_payback_tau_yrs;

    if T_pts == 1
        % Stationary snapshot evaluated at YAML characteristic payback horizon (1*tau_pay for SS1, 2*tau_pay for SS2)
        if has_yr_in
            t_eval = max(0.0, yr_col(1));
        else
            t_eval = tau_pay * (s1_col(1) + s2_col(1));
        end
        eff_yr      = tau_pay * (1.0 - exp(-t_eval / tau_pay)) * exp(-t_eval / (2.0 * tau_pay));
        debt_add_T  = opex_flow_T * eff_yr;
    else
        % Causal trapezoidal accumulation with capability & female-L_rel tax-base payback decay
        dt_vec     = [0.0; max(0.0, diff(yr_col))];
        decay_step = exp(-dt_vec / tau_pay);
        debt_add_T = zeros(T_pts, 1);
        for t = 2:T_pts
            opex_mid      = (opex_flow_T(t - 1) + opex_flow_T(t)) / 2.0;
            debt_add_T(t) = debt_add_T(t - 1) * decay_step(t) + opex_mid * dt_vec(t) * sqrt(decay_step(t));
        end
    end

    rspr_add_T = GF.gpg_ge_sov_spread_bps_per_debt_pct * debt_add_T;

    GpgFB = struct( ...
        'Active',              true, ...
        'Profile_ID',          prof_id, ...
        'SS1_Bundle',          Entry.SS1_Bundle, ...
        'SS2_Bundle',          Entry.SS2_Bundle, ...
        'Care_Comp_TxN',       care_TxN, ...
        'Occ_Comp_TxN',        occ_TxN, ...
        'L_rel_mult_TxN',      L_rel_mult_TxN, ...
        'Emig_Rate_Delta_TxN', emig_delta_TxN, ...
        'S3_Slack_Add_TxN',    s3_add_TxN, ...
        'OPEX_GDP_Flow_T',     opex_flow_T, ...
        'Net_Debt_Add_GDP_T',  debt_add_T, ...
        'r_sov_spread_add_T',  rspr_add_T);
end

function Entry = resolve_cached_gpg_anchors(Params_SS0, prof_id, Opts)
    persistent GPGCache;
    if isempty(GPGCache)
        GPGCache = struct('Key', {}, 'Entry', {});
    end

    UNSpec  = Load_UN31_Projection_Spec(prof_id);
    WBSpec  = UNSpec.Base_WBSpec;
    TC      = UNSpec.Transition_Config;
    Catalog = Load_Commitment_Catalog(prof_id);
    cc_low  = lower(UNSpec.Country_Code);

    ss1_b = TC.(sprintf('%s_ss1_bundle', cc_low));
    ss2_b = TC.(sprintf('%s_ss2_bundle', cc_low));
    if isfield(Opts, 'SS1_Bundle') && ~isempty(Opts.SS1_Bundle), ss1_b = char(Opts.SS1_Bundle); end
    if isfield(Opts, 'SS2_Bundle') && ~isempty(Opts.SS2_Bundle), ss2_b = char(Opts.SS2_Bundle); end

    if isfield(Opts, 'Precomputed_Transit_Anchors') && isstruct(Opts.Precomputed_Transit_Anchors)
        PA    = Opts.Precomputed_Transit_Anchors;
        Entry = pack_gpg_entry(WBSpec, Catalog, ss1_b, ss2_b, PA.Out0, PA.Out1, PA.Out2);
        return;
    end

    ckey = sprintf('%s__%s__%s', prof_id, ss1_b, ss2_b);
    hit  = find(strcmp({GPGCache.Key}, ckey), 1, 'first');
    if ~isempty(hit)
        Entry = GPGCache(hit).Entry;
        return;
    end

    n4 = numel(WBSpec.Spatial.Pop_Weights_4);
    if numel(Params_SS0.Regions) == n4
        P_WB = Params_SS0;
    else
        P_WB = Configure_Model_Params(struct('Profile_ID', prof_id));
    end

    wb_o = struct( ...
        'Write_CSV',                  false, ...
        'Evaluate_Pair_Synergy',      false, ...
        'Attach_Satellites',          true, ...
        'Enable_GenderGap_Satellite', true);

    Out0  = Project_Policy_To_Wellbeing(P_WB, 'baseline_2023', wb_o);
    Out1  = Project_Policy_To_Wellbeing(P_WB, ss1_b,           wb_o);
    Out2  = Project_Policy_To_Wellbeing(P_WB, ss2_b,           wb_o);
    Entry = pack_gpg_entry(WBSpec, Catalog, ss1_b, ss2_b, Out0, Out1, Out2);

    GPGCache(end + 1) = struct('Key', ckey, 'Entry', Entry);
end

function Entry = pack_gpg_entry(WBSpec, Catalog, ss1_b, ss2_b, Out0, Out1, Out2)
    % Extract exact Oaxaca-Blinder occupational vs Waring/ECE care wedges via Diagnostics
    D0 = extract_gpg_diag(Out0, WBSpec);
    D1 = extract_gpg_diag(Out1, WBSpec);
    D2 = extract_gpg_diag(Out2, WBSpec);

    CareComp1_1x4 = -(D1.Care_1x4 - D0.Care_1x4);
    CareComp2_1x4 = -(D2.Care_1x4 - D0.Care_1x4);
    OccComp1_1x4  = -(D1.Occ_1x4  - D0.Occ_1x4);
    OccComp2_1x4  = -(D2.Occ_1x4  - D0.Occ_1x4);

    u_c25_1 = find_dial_prefix(Out1.u_eff_vec, Catalog, 'C25_') - find_dial_prefix(Out0.u_eff_vec, Catalog, 'C25_');
    u_c09_1 = find_dial_prefix(Out1.u_eff_vec, Catalog, 'C09_') - find_dial_prefix(Out0.u_eff_vec, Catalog, 'C09_');
    u_c25_2 = find_dial_prefix(Out2.u_eff_vec, Catalog, 'C25_') - find_dial_prefix(Out0.u_eff_vec, Catalog, 'C25_');
    u_c09_2 = find_dial_prefix(Out2.u_eff_vec, Catalog, 'C09_') - find_dial_prefix(Out0.u_eff_vec, Catalog, 'C09_');

    Entry = struct( ...
        'WBSpec',        WBSpec, ...
        'SS1_Bundle',    ss1_b, ...
        'SS2_Bundle',    ss2_b, ...
        'CareComp1_1x4', CareComp1_1x4, ...
        'CareComp2_1x4', CareComp2_1x4, ...
        'OccComp1_1x4',  OccComp1_1x4, ...
        'OccComp2_1x4',  OccComp2_1x4, ...
        'u_c25_1',       u_c25_1, ...
        'u_c09_1',       u_c09_1, ...
        'u_c25_2',       u_c25_2, ...
        'u_c09_2',       u_c09_2);
end

function D = extract_gpg_diag(OutWB, WBSpec)
    Sat = OutWB.Satellites;
    if isfield(Sat, 'Diagnostics') && isfield(Sat.Diagnostics, 'Policy') && ...
       isfield(Sat.Diagnostics.Policy, 'GPG_Care_Wedge_1x4')
        DP = Sat.Diagnostics.Policy;
        D  = struct('Care_1x4', double(DP.GPG_Care_Wedge_1x4), 'Occ_1x4', double(DP.GPG_Occ_Wedge_1x4));
        return;
    end
    if isfield(Sat, 'Diag_Policy') && isfield(Sat.Diag_Policy, 'GPG_Care_Wedge_1x4')
        DP = Sat.Diag_Policy;
        D  = struct('Care_1x4', double(DP.GPG_Care_Wedge_1x4), 'Occ_1x4', double(DP.GPG_Occ_Wedge_1x4));
        return;
    end
    % Fallback decomposition from total GPG delta and Raw_Policy_28x4 Gate-1 / S3 channels
    BC     = WBSpec.Bridge_Config;
    Sc28   = WBSpec.Channel_Scale_28;
    Raw28  = OutWB.Channels.Raw_Policy_28x4;
    Raw280 = OutWB.Channels.Raw_SS0_28x4;
    s3_dn  = (Raw28(end - 3, :) - Raw280(end - 3, :)) / Sc28(end - 3);
    occ_est= -BC.gpg_s3_retention_coeff * s3_dn;
    tot_d  = double(Sat.Delta_Raw_3x4(1, :));
    D      = struct('Care_1x4', tot_d - occ_est, 'Occ_1x4', occ_est);
end

function u_val = find_dial_prefix(u_eff_vec, Catalog, prefix_str)
    m = strncmp(Catalog.Commitment_IDs(:), prefix_str, numel(prefix_str));
    if any(m)
        idx   = find(m, 1);
        u_val = double(u_eff_vec(idx));
    else
        u_val = 0.0;
    end
end
