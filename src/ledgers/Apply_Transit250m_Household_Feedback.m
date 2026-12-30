function Out = Apply_Transit250m_Household_Feedback(Params_SS0, Opts)
% APPLY_TRANSIT250M_HOUSEHOLD_FEEDBACK Applies opt-in Wave B1 (250m frequent-transit
% household ebar_energy compression) and/or Wave B2 (gender-gap care L_rel, Sector 4A
% retention, and C25/C09 r_sov_spread) shifters and evaluates closed-loop SS1 / SS2 CE%.
%
% Invariants:
%   - Default OFF: 0-ULP mutation of Params_SS0 and 0.00e+00 CE% delta when disabled.
%   - Zero magic numbers: all elasticities and bundle anchors come from declarative YAML.

    if nargin < 1 || isempty(Params_SS0)
        Params_Work = Ensure_Workbench_Initialized();
    elseif ischar(Params_SS0) || isstring(Params_SS0)
        Params_Work = Configure_Model_Params(struct('Profile_ID', char(Params_SS0)));
    else
        Params_Work = Params_SS0;
    end
    if nargin < 2 || isempty(Opts)
        Opts = struct();
    end

    en_tr   = isfield(Opts, 'Enable_Transit250m_GE_Feedback') && logical(Opts.Enable_Transit250m_GE_Feedback);
    en_gpg  = isfield(Opts, 'Enable_GenderGap_GE_Feedback')   && logical(Opts.Enable_GenderGap_GE_Feedback);
    en_any  = en_tr || en_gpg;

    prof_id = char(Params_Work.Profile_ID);
    UNSpec  = Load_UN31_Projection_Spec(prof_id);
    WBSpec  = UNSpec.Base_WBSpec;
    TC      = UNSpec.Transition_Config;
    Sp      = WBSpec.Spatial;
    cc_low  = lower(UNSpec.Country_Code);

    ss1_bundle = TC.(sprintf('%s_ss1_bundle', cc_low));
    ss2_bundle = TC.(sprintf('%s_ss2_bundle', cc_low));
    if isfield(Opts, 'SS1_Bundle') && ~isempty(Opts.SS1_Bundle), ss1_bundle = char(Opts.SS1_Bundle); end
    if isfield(Opts, 'SS2_Bundle') && ~isempty(Opts.SS2_Bundle), ss2_bundle = char(Opts.SS2_Bundle); end

    fb_opts            = Opts;
    fb_opts.SS1_Bundle = ss1_bundle;
    fb_opts.SS2_Bundle = ss2_bundle;

    Tr1  = Resolve_Transit250m_Spatial_GE_Feedback(Params_Work, 1.0, 0.0, fb_opts);
    Tr2  = Resolve_Transit250m_Spatial_GE_Feedback(Params_Work, 1.0, 1.0, fb_opts);
    Gpg1 = Resolve_GenderGap_Spatial_GE_Feedback(Params_Work,   1.0, 0.0, [], fb_opts);
    Gpg2 = Resolve_GenderGap_Spatial_GE_Feedback(Params_Work,   1.0, 1.0, [], fb_opts);

    P_SS1 = apply_ebar_mult_to_params(Params_Work, Tr1.Ebar_Mult_TxN(1, :), en_tr);
    P_SS2 = apply_ebar_mult_to_params(Params_Work, Tr2.Ebar_Mult_TxN(1, :), en_tr);

    % Build 4-region stationary GE ratios (ON vs OFF) for surrogate welfare evaluation
    n4 = numel(Sp.Pop_Weights_4);
    if numel(Params_Work.Regions) == n4
        P4 = Params_Work;
    else
        P4 = Configure_Model_Params(struct('Profile_ID', prof_id));
    end
    RPS = Default_Reform_Phase_Specs(P4, true);

    GE1_Off = Solve_Spatial_GE_Loop(P4, RPS(1), struct('PhaseIdx', 1));
    GE2_Off = Solve_Spatial_GE_Loop(P4, RPS(2), struct('PhaseIdx', 2));

    ge1_o = struct('PhaseIdx', 1, 'Enable_Transit250m_GE_Feedback', en_tr, ...
                   'Enable_GenderGap_GE_Feedback', en_gpg, 'SS1_Bundle', ss1_bundle, 'SS2_Bundle', ss2_bundle);
    ge2_o = ge1_o;
    ge2_o.PhaseIdx = 2;

    GE1_Run = Solve_Spatial_GE_Loop(P4, RPS(1), ge1_o);
    GE2_Run = Solve_Spatial_GE_Loop(P4, RPS(2), ge2_o);

    Tr1_4  = Resolve_Transit250m_Spatial_GE_Feedback(P4, 1.0, 0.0, fb_opts);
    Tr2_4  = Resolve_Transit250m_Spatial_GE_Feedback(P4, 1.0, 1.0, fb_opts);
    Gpg1_4 = Resolve_GenderGap_Spatial_GE_Feedback(P4,   1.0, 0.0, [], fb_opts);
    Gpg2_4 = Resolve_GenderGap_Spatial_GE_Feedback(P4,   1.0, 1.0, [], fb_opts);

    wb_min = struct('Write_CSV', false, 'Evaluate_Pair_Synergy', false, 'Attach_Satellites', false);
    WB1    = Project_Policy_To_Wellbeing(P4, ss1_bundle, wb_min);
    WB2    = Project_Policy_To_Wellbeing(P4, ss2_bundle, wb_min);

    surr_base = struct('Skip_Actuarial', true, 'Enable_NDC', false, 'Profile_Tag', resolve_surrogate_tag(prof_id));
    S1_Base   = Eval_Policy_Surrogate_Surface(WB1.Raw_Dials, surr_base);
    S2_Base   = Eval_Policy_Surrogate_Surface(WB2.Raw_Dials, surr_base);

    if ~en_any
        S1_Run = S1_Base;
        S2_Run = S2_Base;
        SGF1   = struct('Active', false);
        SGF2   = struct('Active', false);
    else
        SGF1 = pack_surrogate_ge_shifters(GE1_Run, GE1_Off, Tr1_4, Gpg1_4);
        SGF2 = pack_surrogate_ge_shifters(GE2_Run, GE2_Off, Tr2_4, Gpg2_4);
        s1_o = surr_base; s1_o.Satellite_GE_Feedback = SGF1;
        s2_o = surr_base; s2_o.Satellite_GE_Feedback = SGF2;
        S1_Run = Eval_Policy_Surrogate_Surface(WB1.Raw_Dials, s1_o);
        S2_Run = Eval_Policy_Surrogate_Surface(WB2.Raw_Dials, s2_o);
    end

    Out = struct( ...
        'Active',                 en_any, ...
        'Transit_Active',         en_tr, ...
        'GenderGap_Active',       en_gpg, ...
        'Profile_ID',             prof_id, ...
        'Params_SS1_Ebar',        P_SS1, ...
        'Params_SS2_Ebar',        P_SS2, ...
        'Transit_SS1',            Tr1, ...
        'Transit_SS2',            Tr2, ...
        'GenderGap_SS1',          Gpg1, ...
        'GenderGap_SS2',          Gpg2, ...
        'Surrogate_GE_SS1',       SGF1, ...
        'Surrogate_GE_SS2',       SGF2, ...
        'CE_SS1_Baseline_Pct',    double(S1_Base.Implied_SS_CE_Pct), ...
        'CE_SS1_Feedback_Pct',    double(S1_Run.Implied_SS_CE_Pct), ...
        'Delta_CE_SS1_Pct',       double(S1_Run.Implied_SS_CE_Pct) - double(S1_Base.Implied_SS_CE_Pct), ...
        'CE_SS2_Baseline_Pct',    double(S2_Base.Implied_SS_CE_Pct), ...
        'CE_SS2_Feedback_Pct',    double(S2_Run.Implied_SS_CE_Pct), ...
        'Delta_CE_SS2_Pct',       double(S2_Run.Implied_SS_CE_Pct) - double(S2_Base.Implied_SS_CE_Pct));
end

function P_Out = apply_ebar_mult_to_params(P_In, ebar_mult_1xN, en_tr)
    P_Out = P_In;
    if ~en_tr
        return;
    end
    Regs = P_In.Regions;
    for r = 1:numel(Regs)
        hk = ['HH_', Regs{r}];
        P_Out.ebar_energy.(hk) = double(P_In.ebar_energy.(hk)) * double(ebar_mult_1xN(r));
    end
end

function SGF = pack_surrogate_ge_shifters(GE_On, GE_Off, Tr4, Gpg4)
    l_mult = Tr4.L_rel_mult_TxN(1, :) .* Gpg4.L_rel_mult_TxN(1, :);
    q_rat  = reshape(GE_On.Q_mult_vec ./ max(1e-12, GE_Off.Q_mult_vec), [], 1);
    w_rat  = reshape((GE_On.w_mult_vec .* l_mult) ./ max(1e-12, GE_Off.w_mult_vec), [], 1);
    e_rat  = reshape(Tr4.Ebar_Mult_TxN(1, :), [], 1);
    em_add = reshape(Gpg4.Emig_Rate_Delta_TxN(1, :), [], 1);
    rs_add = double(Gpg4.r_sov_spread_add_T(1));
    SGF    = struct( ...
        'Active',           true, ...
        'Q_Mult_4x1',       q_rat, ...
        'W_Earn_Mult_4x1',  w_rat, ...
        'Ebar_Mult_4x1',    e_rat, ...
        'Emig_Reg_Add_4x1', em_add, ...
        'Sov_Spread_Add',   rs_add);
end

function tag = resolve_surrogate_tag(prof_id)
    if strncmpi(prof_id, 'FI_', 1 + 2)
        tag = 'Finland_2025';
    elseif ~isempty(strfind(prof_id, 'GUiNZ')) %#ok<STREMP>
        tag = 'MetroSqueeze_GUiNZ';
    else
        tag = 'Dunedin_22';
    end
end
