function TrFB = Resolve_Transit250m_Spatial_GE_Feedback(Params_SS0, s1_vec, s2_vec, Opts)
% RESOLVE_TRANSIT250M_SPATIAL_GE_FEEDBACK Opt-in Tier-2 Spatial GE shifter adapter for
% sat_transit_250m_share and Ring-2 freed commute/chauffeur hours (Sub-Wave B1).
%
% Invariants:
%   - Default OFF (0-ULP identity when Opts.Enable_Transit250m_GE_Feedback is false/omitted).
%   - Zero magic numbers: all elasticities and bounds reside in Spatial_GE_Feedback_Config.
%   - Scale & topology invariant across 4-region and 5-region spatial modes and NZ / FI twins.

    if nargin < 4 || isempty(Opts)
        Opts = struct();
    end

    s1_col = reshape(double(s1_vec), [], 1);
    s2_col = reshape(double(s2_vec), [], 1);
    T_pts  = numel(s1_col);
    N_reg  = numel(Params_SS0.Regions);

    en_tr = isfield(Opts, 'Enable_Transit250m_GE_Feedback') && logical(Opts.Enable_Transit250m_GE_Feedback);
    if ~en_tr
        TrFB = struct( ...
            'Active',               false, ...
            'dA_250m_TxN',          zeros(T_pts, N_reg), ...
            'Freed_Comm_FTE_TxN',   zeros(T_pts, N_reg), ...
            'Q_supply_div_TxN',     ones(T_pts, N_reg), ...
            'L_rel_mult_TxN',       ones(T_pts, N_reg), ...
            'K_pub_rel_mult_TxN',   ones(T_pts, N_reg), ...
            'Ebar_Mult_TxN',        ones(T_pts, N_reg), ...
            'Imported_Fuel_Mult_T', ones(T_pts, 1));
        return;
    end

    prof_id = char(Params_SS0.Profile_ID);
    Entry   = resolve_cached_transit_anchors(Params_SS0, prof_id, Opts);
    WBSpec  = Entry.WBSpec;
    GF      = WBSpec.GE_Feedback.Params;
    Sp      = WBSpec.Spatial;

    n4 = numel(Sp.Pop_Weights_4);
    n5 = numel(Sp.Pop_Weights_5);
    if N_reg == n5
        dA1_1xN    = Entry.dA1_1x5;
        dA2_1xN    = Entry.dA2_1x5;
        freed1_1xN = Entry.Freed_HrWk1_1x4 * Sp.E_4to5;
        freed2_1xN = Entry.Freed_HrWk2_1x4 * Sp.E_4to5;
        w_pop_N    = Sp.Pop_Weights_5(:);
    elseif N_reg == n4
        dA1_1xN    = Entry.dA1_1x4;
        dA2_1xN    = Entry.dA2_1x4;
        freed1_1xN = Entry.Freed_HrWk1_1x4;
        freed2_1xN = Entry.Freed_HrWk2_1x4;
        w_pop_N    = Sp.Pop_Weights_4(:);
    else
        error('IGWelfare:UnsupportedRegionCount', ...
            'Unsupported region count %d in Resolve_Transit250m_Spatial_GE_Feedback.', N_reg);
    end

    % Native implicit expansion across [T_pts x 1] rollout weights and [1 x N_reg] anchors
    dA_TxN        = s1_col .* dA1_1xN    + s2_col .* (dA2_1xN    - dA1_1xN);
    freed_hr_TxN  = s1_col .* freed1_1xN + s2_col .* (freed2_1xN - freed1_1xN);
    freed_fte_TxN = freed_hr_TxN / GF.fte_hours_per_wk;

    min_rat          = GF.transit_ge_ebar_min_ratio;
    Q_supply_div_TxN = max(min_rat, 1.0 + GF.transit_ge_land_supply_elast * dA_TxN);
    L_rel_mult_TxN   = max(min_rat, 1.0 + GF.transit_ge_commute_l_elast   * freed_fte_TxN);
    K_pub_mult_TxN   = max(min_rat, 1.0 + GF.transit_ge_agglom_kpub_elast * dA_TxN);
    Ebar_Mult_TxN    = max(min_rat, 1.0 - GF.transit_ge_ebar_compression_elast * max(0.0, dA_TxN));

    dA_nat_T   = dA_TxN * w_pop_N;
    imp_fuel_T = max(0.0, 1.0 - GF.transit_ge_imported_fuel_relief_elast * max(0.0, dA_nat_T));

    TrFB = struct( ...
        'Active',               true, ...
        'Profile_ID',           prof_id, ...
        'SS1_Bundle',           Entry.SS1_Bundle, ...
        'SS2_Bundle',           Entry.SS2_Bundle, ...
        'dA_250m_TxN',          dA_TxN, ...
        'Freed_Comm_FTE_TxN',   freed_fte_TxN, ...
        'Q_supply_div_TxN',     Q_supply_div_TxN, ...
        'L_rel_mult_TxN',       L_rel_mult_TxN, ...
        'K_pub_rel_mult_TxN',   K_pub_mult_TxN, ...
        'Ebar_Mult_TxN',        Ebar_Mult_TxN, ...
        'Imported_Fuel_Mult_T', imp_fuel_T);
end

function Entry = resolve_cached_transit_anchors(Params_SS0, prof_id, Opts)
    persistent AnchorCache;
    if isempty(AnchorCache)
        AnchorCache = struct('Key', {}, 'Entry', {});
    end

    UNSpec  = Load_UN31_Projection_Spec(prof_id);
    WBSpec  = UNSpec.Base_WBSpec;
    TC      = UNSpec.Transition_Config;
    cc_low  = lower(UNSpec.Country_Code);

    ss1_b = TC.(sprintf('%s_ss1_bundle', cc_low));
    ss2_b = TC.(sprintf('%s_ss2_bundle', cc_low));
    if isfield(Opts, 'SS1_Bundle') && ~isempty(Opts.SS1_Bundle)
        ss1_b = char(Opts.SS1_Bundle);
    end
    if isfield(Opts, 'SS2_Bundle') && ~isempty(Opts.SS2_Bundle)
        ss2_b = char(Opts.SS2_Bundle);
    end

    if isfield(Opts, 'Precomputed_Transit_Anchors') && isstruct(Opts.Precomputed_Transit_Anchors)
        PA    = Opts.Precomputed_Transit_Anchors;
        Entry = pack_anchor_entry(WBSpec, ss1_b, ss2_b, PA.Out0, PA.Out1, PA.Out2);
        return;
    end

    ckey = sprintf('%s__%s__%s', prof_id, ss1_b, ss2_b);
    hit  = find(strcmp({AnchorCache.Key}, ckey), 1, 'first');
    if ~isempty(hit)
        Entry = AnchorCache(hit).Entry;
        return;
    end

    n4 = numel(WBSpec.Spatial.Pop_Weights_4);
    if numel(Params_SS0.Regions) == n4
        P_WB = Params_SS0;
    else
        P_WB = Configure_Model_Params(struct('Profile_ID', prof_id));
    end

    wb_o = struct( ...
        'Write_CSV',                    false, ...
        'Evaluate_Pair_Synergy',        false, ...
        'Attach_Satellites',            true, ...
        'Enable_Transit250m_Satellite', true);

    Out0  = Project_Policy_To_Wellbeing(P_WB, 'baseline_2023', wb_o);
    Out1  = Project_Policy_To_Wellbeing(P_WB, ss1_b,           wb_o);
    Out2  = Project_Policy_To_Wellbeing(P_WB, ss2_b,           wb_o);
    Entry = pack_anchor_entry(WBSpec, ss1_b, ss2_b, Out0, Out1, Out2);

    AnchorCache(end + 1) = struct('Key', ckey, 'Entry', Entry);
end

function Entry = pack_anchor_entry(WBSpec, ss1_b, ss2_b, Out0, Out1, Out2)
    idx_tr = find(strcmp(WBSpec.Satellites.Keys_3, 'sat_transit_250m_share'), 1, 'first');
    sc_tr  = WBSpec.Satellites.Channel_Scale_3(idx_tr);

    dA1_1x4 = Out1.Satellites.Delta_Raw_3x4(idx_tr, :);
    dA2_1x4 = Out2.Satellites.Delta_Raw_3x4(idx_tr, :);
    dA1_1x5 = Out1.Satellites.DX_Tilde_Unmasked_3x5(idx_tr, :) * sc_tr;
    dA2_1x5 = Out2.Satellites.DX_Tilde_Unmasked_3x5(idx_tr, :) * sc_tr;

    [comm0, chauf0] = extract_ring2_commute_chauffeur(Out0.Tomography.State_Policy);
    [comm1, chauf1] = extract_ring2_commute_chauffeur(Out1.Tomography.State_Policy);
    [comm2, chauf2] = extract_ring2_commute_chauffeur(Out2.Tomography.State_Policy);

    freed1_1x4 = max(0.0, comm0 - comm1) + max(0.0, chauf1 - chauf0);
    freed2_1x4 = max(0.0, comm0 - comm2) + max(0.0, chauf2 - chauf0);

    Entry = struct( ...
        'WBSpec',          WBSpec, ...
        'SS1_Bundle',      ss1_b, ...
        'SS2_Bundle',      ss2_b, ...
        'dA1_1x4',         dA1_1x4, ...
        'dA2_1x4',         dA2_1x4, ...
        'dA1_1x5',         dA1_1x5, ...
        'dA2_1x5',         dA2_1x5, ...
        'Freed_HrWk1_1x4', freed1_1x4, ...
        'Freed_HrWk2_1x4', freed2_1x4);
end

function [comm_1x4, chauf_1x4] = extract_ring2_commute_chauffeur(St)
    R         = size(St.W_Rx28, 1);
    comm_1x4  = reshape(sum(St.Time.Tot_Comm_Rx28 .* St.W_Rx28, 2), 1, R);
    chauf_1x4 = reshape(double(St.Time.Chauffeur_Rel_R), 1, R);
end
