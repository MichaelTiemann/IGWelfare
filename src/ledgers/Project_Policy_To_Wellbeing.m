function Out = Project_Policy_To_Wellbeing(Params, BundleSpec, Opts)
%% PROJECT_POLICY_TO_WELLBEING (1+3+1 FIVE-RING POLICY -> [28x4] -> [28x5] -> [76x8] BRIDGE)
% File: src/ledgers/Project_Policy_To_Wellbeing.m
% Pure, read-only downstream observation bridge mapping any atomic commitment (C01..C90),
% signed commitment expression ('+C26', '-C26', '+C32 +C29'), legacy alias ('5A', '5B'),
% or named bundle in policy_bundles.yaml onto:
%   1. [28 x 4] normalized regional source channels (Rural, Small, Large, Auckland)
%   2. [28 x 5] functorially disaggregated channels (Rural_North, Rural_South, Small, Large, Auckland)
%   3. [76 x 1] Table 44 national wellbeing ledger with 5-plane additive link attribution
%   4. [76 x 8] Table 44B spatial wellbeing rollup across 18 Nga Tutohu Aotearoa domains
%   5. Silo L1 (4-yr OBEGAL cash) & Silo L2 (25-yr PV / CE%) rank-reversal & pair-synergy audit.
%
% Epistemic & Hygiene Invariants:
%   - Read-Only Downstream Tomography: Enable_Tomography_Feedback defaults to false; caller
%     Params and Tier-1/Tier-2 core Bellman primitives remain 0-ULP untouched.
%   - Zero Magic Numbers: Every unit conversion and coupling anchor is read declaratively
%     from Spec.Bridge_Config and Spec.Channel_Scale_28 in nz_wellbeing_projection.yaml.
%   - Exact SS0 Zero-Perturbation Identity: Baseline ('baseline_2023' / u == 0) yields
%     max(abs(DX_Tilde_28x4(:))) == 0 (< 1e-15) by pure subtraction (X_pol - X_ss0) ./ scale.

    persistent BaseCache;
    if isempty(BaseCache)
        BaseCache = struct();
    end

    if nargin < 1 || isempty(Params)
        Params_Work = Ensure_Workbench_Initialized();
    elseif ischar(Params) || isstring(Params)
        Params_Work = Configure_Model_Params(struct('Profile_ID', char(Params)));
    elseif ~isfield(Params, 'Pop_Weights_4') || ~isfield(Params, 'Profile_ID')
        Params_Work = Configure_Model_Params(Params);
    else
        Params_Work = Params;
    end
    if nargin < 2 || isempty(BundleSpec)
        BundleSpec = 'baseline_2023';
    end
    if nargin < 3 || isempty(Opts)
        Opts = struct();
    end

    prof_id   = char(Params_Work.Profile_ID);
    Spec      = Load_Wellbeing_Projection_Spec(prof_id);
    BC        = Spec.Bridge_Config;
    Catalog   = Load_Commitment_Catalog(prof_id);
    write_csv  = logical(get_opt_local(Opts, 'Write_CSV', false));
    eval_syn   = logical(get_opt_local(Opts, 'Evaluate_Pair_Synergy', false));
    attach_sat = logical(get_opt_local(Opts, 'Attach_Satellites', true));

    en_T   = logical(get_opt_local(Opts, 'Enable_Time',               true));
    en_N   = logical(get_opt_local(Opts, 'Enable_Nature',             true));
    en_I   = logical(get_opt_local(Opts, 'Enable_Innovation',         true));
    en_NDC = logical(get_opt_local(Opts, 'Enable_NDC',                false));
    fb_all = logical(get_opt_local(Opts, 'Enable_Tomography_Feedback', false));

    % 1. Resolve or retrieve cached SS0_2023 baseline state across all 1+3+1 engines
    ckey = make_ss0_cache_key(prof_id, Params_Work.dt, en_T, en_N, en_I, en_NDC, fb_all, Opts, Catalog.Digest);
    has_custom_dist = isfield(Opts, 'StationaryDist') && ~isempty(Opts.StationaryDist);
    if ~has_custom_dist && isfield(BaseCache, ckey)
        BaseCtx = BaseCache.(ckey);
    else
        BaseCtx = evaluate_policy_engine_state(Params_Work, 'baseline_2023', Catalog, Spec, ...
                      en_T, en_N, en_I, en_NDC, fb_all, Opts, true);
        if ~has_custom_dist
            BaseCache.(ckey) = BaseCtx;
        end
    end

    % 2. Handle optional 2-component supermodular pair decomposition {SpecA, SpecB}
    pair_specs = {};
    if eval_syn
        [pair_specs, BundleSpec] = normalize_pair_spec(BundleSpec, Catalog, Spec);
    end

    % 3. Evaluate target policy state on identical SS0 anchor
    [norm_spec, custom_lbl, is_zero_spec] = normalize_policy_spec_input(BundleSpec, Catalog, Spec, Opts);
    if is_zero_spec
        PolCtx = BaseCtx;
        if ~isempty(custom_lbl)
            PolCtx.Bundle_Label = custom_lbl;
        end
    else
        PolCtx = evaluate_policy_engine_state(BaseCtx.P_State, norm_spec, Catalog, Spec, ...
                     en_T, en_N, en_I, en_NDC, fb_all, Opts, false);
        if ~isempty(custom_lbl)
            PolCtx.Bundle_Label = custom_lbl;
        end
    end

    % 4. Pure subtraction & declarative scale normalization -> [28 x 4] -> [28 x 5]
    Raw_SS0_28x4   = BaseCtx.Raw_28x4;
    Raw_Pol_28x4   = PolCtx.Raw_28x4;
    Delta_Raw_28x4 = Raw_Pol_28x4 - Raw_SS0_28x4;
    DX_Tilde_28x4  = Delta_Raw_28x4 ./ Spec.Channel_Scale_28;

    w_pop_4 = Spec.Spatial.Pop_Weights_4(:);
    w_pop_5 = Spec.Spatial.Pop_Weights_5(:);

    sp_opts = struct('Write_CSV', write_csv, 'Regime_Label', PolCtx.Bundle_Label);
    if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
        sp_opts.OutputDir = Opts.OutputDir;
    end
    [S_Res, S_Tbl] = Compute_Wellbeing_Spatial_Rollup(prof_id, DX_Tilde_28x4, sp_opts);
    DX_Tilde_28x5  = S_Res.DX_5;
    DX_Nat_28x1    = DX_Tilde_28x4 * w_pop_4;

    nat_opts = struct('Write_CSV', write_csv, 'Regime_Label', PolCtx.Bundle_Label);
    if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
        nat_opts.OutputDir = Opts.OutputDir;
    end
    [W_Res, W_Tbl] = Compute_Wellbeing_Projection_Ledger(prof_id, [], DX_Nat_28x1, nat_opts);

    % 5. Assemble 18-domain & Tier A/B/C epistemic audit + Silo L1 vs L2 vs Wellbeing Diagnostics
    [DomSum, TierAud] = build_domain_and_tier_audit(Spec, W_Res, S_Res);
    Silos             = build_silo_comparison_summary(PolCtx, BaseCtx, TierAud, BC);
    if attach_sat
        Sat_Res = Compute_Wellbeing_Satellites(PolCtx, BaseCtx, Spec, Catalog, Opts);
    else
        Sat_Res = struct();
    end

    Out = struct();
    Out.Profile_ID        = prof_id;
    Out.Bundle_Label      = PolCtx.Bundle_Label;
    Out.Raw_Dials         = PolCtx.Meta.Raw_Dials;
    Out.Effective_Dials   = PolCtx.Meta.Effective_Dials;
    Out.u_raw_vec         = PolCtx.u_raw_vec;
    Out.u_eff_vec         = PolCtx.u_eff_vec;
    Out.Regions_4         = Spec.Spatial.Regions_4;
    Out.Regions_5         = Spec.Spatial.Regions_5;
    Out.Rollup_Labels_8   = Spec.Spatial.Rollup_Labels_8;
    Out.Pop_Weights_4     = w_pop_4;
    Out.Pop_Weights_5     = w_pop_5;
    Out.Silos             = Silos;
    Out.Channels          = struct( ...
        'Keys_28',          {Spec.Source_Channels_28}, ...
        'Planes_28',        {Spec.Channel_Plane_28}, ...
        'Units_28',         {Spec.Channel_Unit_28}, ...
        'Scales_28',        Spec.Channel_Scale_28, ...
        'SS2_Dir_28',       Spec.Channel_SS2_Dir_28, ...
        'Raw_SS0_28x4',     Raw_SS0_28x4, ...
        'Raw_Policy_28x4',  Raw_Pol_28x4, ...
        'Delta_Raw_28x4',   Delta_Raw_28x4, ...
        'DX_Tilde_28x4',    DX_Tilde_28x4, ...
        'DX_Tilde_28x5',    DX_Tilde_28x5, ...
        'DX_Tilde_Nat_28x1',DX_Nat_28x1);
    Out.Wellbeing_Nat     = W_Res;
    Out.Wellbeing_Tbl44   = W_Tbl;
    Out.Wellbeing_Spatial = S_Res;
    Out.Wellbeing_Tbl44B  = S_Tbl;
    Out.Domain_Summary    = DomSum;
    Out.Tier_Audit        = TierAud;
    Out.Tomography         = PolCtx.Tomo;
    Out.Satellites        = Sat_Res;
    Out.Synergy           = struct();

    % 6. Optional exact supermodular pair decomposition: Delta(A+B) - Delta(A) - Delta(B)
    if eval_syn && numel(pair_specs) == 2
        sub_opts                       = Opts;
        sub_opts.Write_CSV             = false;
        sub_opts.Evaluate_Pair_Synergy = false;
        OutA = Project_Policy_To_Wellbeing(Params_Work, pair_specs{1}, sub_opts);
        OutB = Project_Policy_To_Wellbeing(Params_Work, pair_specs{2}, sub_opts);

        dx_syn_4   = DX_Tilde_28x4 - OutA.Channels.DX_Tilde_28x4 - OutB.Channels.DX_Tilde_28x4;
        dx_syn_5   = DX_Tilde_28x5 - OutA.Channels.DX_Tilde_28x5 - OutB.Channels.DX_Tilde_28x5;
        dx_syn_nat = DX_Nat_28x1   - OutA.Channels.DX_Tilde_Nat_28x1 - OutB.Channels.DX_Tilde_Nat_28x1;

        d_eta_syn_5 = S_Res.Delta_Eta_5 - OutA.Wellbeing_Spatial.Delta_Eta_5 - OutB.Wellbeing_Spatial.Delta_Eta_5;
        d_y_syn_8   = S_Res.Delta_Y_8   - OutA.Wellbeing_Spatial.Delta_Y_8   - OutB.Wellbeing_Spatial.Delta_Y_8;

        hib_sgn     = double(Spec.Higher_Is_Better) - double(~Spec.Higher_Is_Better);
        act_m       = ~Spec.Tier_C_Mask;
        goal_syn_5  = nan(Spec.N_Indicators, 5);
        goal_syn_5(act_m, :) = d_eta_syn_5(act_m, :) .* hib_sgn(act_m);

        if attach_sat
            dx_sat_syn_4    = Sat_Res.DX_Tilde_3x4     - OutA.Satellites.DX_Tilde_3x4     - OutB.Satellites.DX_Tilde_3x4;
            dx_sat_syn_5    = Sat_Res.DX_Tilde_3x5     - OutA.Satellites.DX_Tilde_3x5     - OutB.Satellites.DX_Tilde_3x5;
            dx_sat_syn_nat  = Sat_Res.DX_Tilde_Nat_3x1 - OutA.Satellites.DX_Tilde_Nat_3x1 - OutB.Satellites.DX_Tilde_Nat_3x1;
            d_eta_sat_syn_5 = Sat_Res.Delta_Eta_3x5    - OutA.Satellites.Delta_Eta_3x5    - OutB.Satellites.Delta_Eta_3x5;
            d_y_sat_syn_8   = Sat_Res.Delta_Y_3x8      - OutA.Satellites.Delta_Y_3x8      - OutB.Satellites.Delta_Y_3x8;
            hib_sat_sgn     = double(Sat_Res.Higher_Is_Better_3) - double(~Sat_Res.Higher_Is_Better_3);
            goal_sat_syn_5  = d_eta_sat_syn_5 .* hib_sat_sgn;
            d_comm_ab       = Sat_Res.Diagnostics.Commute_Min_Day_Policy_1x4 - Sat_Res.Diagnostics.Commute_Min_Day_SS0_1x4;
            d_comm_a        = OutA.Satellites.Diagnostics.Commute_Min_Day_Policy_1x4 - OutA.Satellites.Diagnostics.Commute_Min_Day_SS0_1x4;
            d_comm_b        = OutB.Satellites.Diagnostics.Commute_Min_Day_Policy_1x4 - OutB.Satellites.Diagnostics.Commute_Min_Day_SS0_1x4;
            sat_syn = struct( ...
                'Keys_3',                   {Sat_Res.Keys_3}, ...
                'Enabled_3',                Sat_Res.Enabled_3, ...
                'DX_Tilde_Syn_3x4',         dx_sat_syn_4, ...
                'DX_Tilde_Syn_3x5',         dx_sat_syn_5, ...
                'DX_Tilde_Syn_Nat_3x1',     dx_sat_syn_nat, ...
                'Delta_Eta_Syn_3x5',        d_eta_sat_syn_5, ...
                'Goal_Signed_dEta_3x5',     goal_sat_syn_5, ...
                'Delta_Y_Syn_3x8',          d_y_sat_syn_8, ...
                'Commute_Min_Day_Syn_1x4',  d_comm_ab - d_comm_a - d_comm_b);
        else
            sat_syn = struct();
        end

        Out.Synergy = struct( ...
            'Label_A',               OutA.Bundle_Label, ...
            'Label_B',               OutB.Bundle_Label, ...
            'Label_Joint',           Out.Bundle_Label, ...
            'Out_A',                 OutA, ...
            'Out_B',                 OutB, ...
            'L1_OBEGAL_4Yr_Syn',     Silos.L1_OBEGAL_4Yr_BCurr - OutA.Silos.L1_OBEGAL_4Yr_BCurr - OutB.Silos.L1_OBEGAL_4Yr_BCurr, ...
            'L2_PV25_Asset_Syn',     Silos.L2_PV25_Asset_BCurr - OutA.Silos.L2_PV25_Asset_BCurr - OutB.Silos.L2_PV25_Asset_BCurr, ...
            'DX_Tilde_Syn_28x4',     dx_syn_4, ...
            'DX_Tilde_Syn_28x5',     dx_syn_5, ...
            'DX_Tilde_Syn_Nat_28x1', dx_syn_nat, ...
            'Delta_Eta_Syn_76x5',    d_eta_syn_5, ...
            'Goal_Signed_dEta_76x5', goal_syn_5, ...
            'Delta_Y_Syn_76x8',      d_y_syn_8, ...
            'Satellites',            sat_syn);
    end
end

%% ========================================================================
%  PURE UPSTREAM 1+3+1 ENGINE EVALUATOR & 28-CHANNEL PHYSICAL EXTRACTOR
%  ========================================================================
function Ctx = evaluate_policy_engine_state(Params_Anchor, SpecIn, Catalog, WBSpec, ...
    en_T, en_N, en_I, en_NDC, fb_all, Opts, is_ss0_call)

    cpb_opts = struct( ...
        'Attach_SDG_Ledger',         true, ...
        'Enable_SDG_Feedback',       false, ...
        'Attach_FourRing_Tomography', false, ...
        'Enable_Tomography_Feedback', fb_all, ...
        'Enable_NDC',                en_NDC);
    if isfield(Opts, 'Core13Scale') && ~isempty(Opts.Core13Scale)
        cpb_opts.Core13Scale = Opts.Core13Scale;
    end
    if isfield(Opts, 'DirectScale') && ~isempty(Opts.DirectScale)
        cpb_opts.DirectScale = Opts.DirectScale;
    end

    if is_ss0_call
        [P_St, ~, Meta_St] = Compose_Policy_Bundle(Params_Anchor, struct(), 'baseline_2023', cpb_opts, struct());
        CIDs      = Catalog.Commitment_IDs(:);
        u_raw_vec = zeros(numel(CIDs), 1);
        u_eff_vec = zeros(numel(CIDs), 1);
        dials_raw = cell2struct(num2cell(u_raw_vec'), CIDs', 2);
    else
        [P_St, ~, Meta_St] = Compose_Policy_Bundle(Params_Anchor, struct(), SpecIn, cpb_opts, struct());
        CIDs      = Catalog.Commitment_IDs(:);
        u_raw_vec = cellfun(@(c) double(Meta_St.Raw_Dials.(c)),       CIDs);
        u_eff_vec = cellfun(@(c) double(Meta_St.Effective_Dials.(c)), CIDs);
        dials_raw = Meta_St.Raw_Dials;
    end

    tomo_opts = struct( ...
        'Label',                      Meta_St.Bundle_Label, ...
        'Enable_Time',                en_T, ...
        'Enable_Nature',              en_N, ...
        'Enable_Innovation',          en_I, ...
        'Enable_NDC',                 en_NDC, ...
        'Enable_Tomography_Feedback',  fb_all);
    if isfield(Opts, 'StationaryDist') && ~isempty(Opts.StationaryDist)
        tomo_opts.StationaryDist = Opts.StationaryDist;
    end
    if is_ss0_call
        Tomo_St = Project_FourRing_Tomography(P_St, 'baseline_2023', tomo_opts);
    else
        Tomo_St = Project_FourRing_Tomography(Params_Anchor, dials_raw, tomo_opts);
    end

    surr_opts = struct('Skip_Actuarial', true, 'Enable_NDC', en_NDC);
    if strncmpi(char(P_St.Profile_ID), 'FI_', 3)
        surr_opts.Profile_Tag = 'Finland_2025';
    end
    if isfield(Opts, 'Core13Scale') && ~isempty(Opts.Core13Scale)
        surr_opts.Core13Scale = Opts.Core13Scale;
    end
    if fb_all && ~is_ss0_call
        surr_opts.Tomography_ResVFI = Tomo_St.Active_VFI_Shift;
    end
    Surr_St = Eval_Policy_Surrogate_Surface(dials_raw, surr_opts);

    if is_ss0_call
        P_Ref = P_St;
    else
        P_Ref = Params_Anchor;
    end

    Raw_28x4 = extract_channel_levels_28x4(P_St, P_Ref, Meta_St, Surr_St, Tomo_St, WBSpec, Opts, is_ss0_call);

    Ctx = struct( ...
        'Bundle_Label', Meta_St.Bundle_Label, ...
        'P_State',      P_St, ...
        'Meta',         Meta_St, ...
        'Surr',         Surr_St, ...
        'Tomo',         Tomo_St, ...
        'u_raw_vec',    u_raw_vec, ...
        'u_eff_vec',    u_eff_vec, ...
        'Raw_28x4',     Raw_28x4);
end

function X_28x4 = extract_channel_levels_28x4(P, P0, Meta, Surr, Tomo, WBSpec, Opts, is_ss0_call)
    BC         = WBSpec.Bridge_Config;
    Regions    = P0.Regions;
    R          = numel(Regions);
    HH_Names   = strcat('HH_',   Regions);
    Firm_Names = strcat('Firm_', Regions);

    Q_row     = ptype_row(P.Q_reg,            HH_Names);
    Q0_row    = ptype_row(P0.Q_reg,           HH_Names);
    w_row     = ptype_row(P.w_reg,            HH_Names);
    w0_row    = ptype_row(P0.w_reg,           HH_Names);
    ebar_row  = ptype_row(P.ebar_energy,      HH_Names);
    ebar0_row = ptype_row(P0.ebar_energy,     HH_Names);
    mu_row    = ptype_row(P.mu_maint,         HH_Names);
    mu0_row   = ptype_row(P0.mu_maint,        HH_Names);
    ups_row   = ptype_row(P.upsilon_h_reg,    HH_Names);
    G1_row    = ptype_row(P.G_ECE_1_eff,      HH_Names);
    G10_row   = ptype_row(P0.G_ECE_1_eff,     HH_Names);
    G2_row    = ptype_row(P.G_ECE_2_eff,      HH_Names);
    G20_row   = ptype_row(P0.G_ECE_2_eff,     HH_Names);
    psy_row   = ptype_row(P.lambda_psy,       HH_Names);
    psy0_row  = ptype_row(P0.lambda_psy,      HH_Names);
    club_row  = ptype_row(P.psi_club_buffer,  HH_Names);
    club0_row = ptype_row(P0.psi_club_buffer, HH_Names);
    kwh_row   = ptype_row(P.K_whanau,         HH_Names);
    kwhb_row  = ptype_row(P0.K_whanau_base,   HH_Names);

    strug_row = ptype_row(Meta.Struggling_By_PType,  HH_Names);
    emig_row  = ptype_row(Meta.Emig_By_PType,        HH_Names);
    coh_row   = ptype_row(Meta.Cohesion_St_By_PType, HH_Names);

    tgeo_row  = optional_ptype_row(P,  'Transfer_Geo', HH_Names, zeros(1, R));
    tgeo0_row = optional_ptype_row(P0, 'Transfer_Geo', HH_Names, zeros(1, R));
    zh_row    = cellfun(@(f) double(P.z_f_grid.(f)(2)),  Firm_Names);
    zh0_row   = cellfun(@(f) double(P0.z_f_grid.(f)(2)), Firm_Names);
    zh_row    = reshape(zh_row,  1, R);
    zh0_row   = reshape(zh0_row, 1, R);

    tau_l     = double(P.tau_l);
    tau_l0    = double(P0.tau_l);
    tau_k     = double(P.tau_k);
    tau_a_hh  = extract_tau_a_hh(P, HH_Names{1});
    gbar      = double(P.gbar_ece);
    gbar0     = double(P0.gbar_ece);
    ygrant    = double(P.YouthGrant);
    mentor    = optional_scalar(P, 'M_mentor', optional_bc_scalar(BC, 'm_mentor_ss0', 0.0));
    alp_I     = double(P.alpha_I);
    rspr      = double(P.r_sov_spread);
    ndc_dr    = double(P.Offshore_NDC_Drain_BCurr);
    hosp_m    = optional_scalar(P, 'Exit2_Hosp_Mult',       1.0);
    morb_a    = optional_scalar(P, 'Senescence_Morbid_Add', 0.0);
    adol_u    = optional_scalar(P, 'psi_unemp_adol',        BC.psi_unemp_adol_ss0);
    adol_u0   = optional_scalar(P0,'psi_unemp_adol',        BC.psi_unemp_adol_ss0);
    eps_e     = optional_scalar(P, 'eps_h_energy',          BC.eps_h_energy_ss0);

    St1   = Tomo.State_Policy;
    W_R28 = St1.W_Rx28;

    % Ring 1 [Asset, Income, Inequality & Housing]: Channels 1..8
    % Route Direct_Reg_CE_4x1 (static-SS0 OLG welfare) rather than Implied_Reg_CE_4x1 so
    % Macro_Debt_Closure_CE_Pct stays orthogonal to Ring 5 Channel 26 (s5_balance_headroom).
    if ~is_ss0_call && isfield(Opts, 'Solved_Reg_CE_4x1') && numel(Opts.Solved_Reg_CE_4x1) == R
        ce_row = reshape(double(Opts.Solved_Reg_CE_4x1), 1, R);
    else
        ce_row = reshape(double(Surr.Direct_Reg_CE_4x1), 1, R);
    end

    y_net_row  = w_row  * (1.0 - tau_l)  + tgeo_row  - (gbar - gbar0) - (ebar_row - ebar0_row);
    y_net0_row = w0_row * (1.0 - tau_l0) + tgeo0_row;
    y_disp_k   = BC.model_unit_kcurr * y_net_row;

    mu_wed_row = mu_row - mu0_row;
    if ~is_ss0_call && isfield(Opts, 'Solved_Gini_4x1') && numel(Opts.Solved_Gini_4x1) == R
        gini_row = reshape(double(Opts.Solved_Gini_4x1), 1, R);
    else
        gini_row = compute_strata_gini_1x4(W_R28, w_row, w0_row, Q_row, ebar_row, ...
                       tgeo_row, mu_wed_row, tau_l, tau_k, tau_a_hh, double(P.r), ygrant, gbar, BC);
    end

    net_worth_k = (BC.youth_grant_cap_mult * BC.model_unit_kcurr * ygrant) ...
                + (BC.disp_inc_wealth_mult * y_disp_k) ...
                - (BC.home_equity_entry_kcurr * strug_row);

    ahc_ratio_row = (((mu_row + ups_row) .* Q_row) + ebar_row) ./ max(1e-6, y_net_row);
    ahc_sq_row    = BC.ahc_density_at_threshold * ahc_ratio_row;

    dep17_row = BC.strug_to_dep17_share * strug_row ...
              + BC.gbar_to_dep17_elast  * (gbar / max(1e-9, gbar0)) ...
              + BC.ahc_to_dep17_weight  * ahc_sq_row;

    q_to_inc_row = BC.qw_to_price_inc_mult * (Q_row ./ max(1e-6, w_row));

    lvt_rel_row = BC.uagc_lvt_relief_coeff * max(0.0, -((Q_row - Q0_row) ./ max(1e-6, Q0_row)) - (tau_l - tau_l0));
    uagc_row    = ((mu_row .* Q0_row) / BC.q1_retiree_inc_model_units) - lvt_rel_row;

    % Ring 2 [Marilyn Waring 168-Hr Thick Time]: Channels 9..13
    eff_reg_4x4 = Tomo.Time.Eff_Reg_Rx4_HrWk;
    tau_self_r  = reshape(eff_reg_4x4(:, 2), 1, R);
    tau_civ_r   = reshape(eff_reg_4x4(:, 3), 1, R);
    tau_nat_r   = reshape(eff_reg_4x4(:, 4), 1, R);
    burn_r      = reshape(St1.Time.Burn_Thick_R, 1, R);

    conscript_r = reshape(sum(St1.Time.Conscript_Hr_Rx28 .* W_R28, 2), 1, R);
    chauff_r    = reshape(St1.Time.Chauffeur_Rel_R, 1, R);
    act_comm_r  = reshape(sum(St1.Time.Act_Comm_Rx28  .* W_R28, 2), 1, R);
    tot_comm_r  = reshape(sum(St1.Time.Tot_Comm_Rx28  .* W_R28, 2), 1, R);
    dead_comm_r = reshape(sum(St1.Time.Dead_Comm_Rx28 .* W_R28, 2), 1, R);
    act_share_r = act_comm_r ./ max(1e-6, tot_comm_r);

    kuia_sh_row   = BC.kuia_baseline_share * (kwh_row ./ max(1e-9, kwhb_row));
    vol_hrs_row   = tau_civ_r + tau_nat_r + (BC.kuia_hrs_wk_equiv * (kuia_sh_row / max(1e-9, BC.kuia_baseline_share)));
    waring_fte_r  = vol_hrs_row * (BC.active_civic_participants_k / BC.std_fte_hr_wk);
    parent_enr_r  = -conscript_r + chauff_r;

    % Ring 3 [UN SEEA-EA Biophysical Nature & Exergy]: Channels 14..17
    E_true_4x4  = Tomo.Nature.E_True_Rx4;
    wt_seea_4   = [BC.seea_wt_biodiv; BC.seea_wt_water; BC.seea_wt_canopy; BC.seea_wt_soil];
    E_comp_row  = reshape(E_true_4x4 * wt_seea_4, 1, R);
    E_wat_row   = reshape(E_true_4x4(:, 2), 1, R);
    E_can_row   = reshape(E_true_4x4(:, 3), 1, R);
    blind_mean  = reshape(mean(St1.Nature.Blind_Gap_Rx4, 2), 1, R);
    sig_rel_row = reshape(St1.Nature.Sigma_Obs_R / max(1e-9, St1.Nature.Sigma_Obs_0), 1, R);

    clean_ex_row = -BC.ebar_clean_elast          * ((ebar_row - ebar0_row) ./ max(1e-9, ebar0_row)) ...
                 +  BC.act_comm_exergy_weight    * act_share_r ...
                 -  BC.eps_energy_clean_weight   * eps_e ...
                 +  BC.nature_canopy_exergy_weight * E_can_row;

    fossil_m_row = -BC.fossil_from_clean_share * clean_ex_row ...
                 +  BC.ndc_drain_fossil_coeff  * ndc_dr ...
                 +  BC.dead_comm_fossil_coeff  * dead_comm_r;

    s2_slack_row = BC.seea_to_s2_slack_gain * E_comp_row;

    h7_def_row   = -BC.s2_to_h7_deferral_gain  * s2_slack_row ...
                 +  BC.sensor_blindness_h7_gain * blind_mean ...
                 +  BC.sigma_obs_h7_gain        * sig_rel_row ...
                 +  BC.ndc_drain_h7_gain        * ndc_dr;

    % Ring 4 [Human Capability, Productive z_h & Civic Mycelium]: Channels 18..23
    h_strug_row = strug_row ...
                - BC.gate2_strug_shield * (G2_row - G20_row) ...
                + BC.gbar_strug_elast   * (gbar / max(1e-9, gbar0)) ...
                + BC.adol_strug_weight  * adol_u;

    h_thriv_row = BC.gate1_thriving_gain * G1_row ...
                + BC.gate2_thriving_gain * G2_row ...
                + BC.mentor_thriving_gain * mentor ...
                + BC.alpha_I_thriving_gain * alp_I ...
                - BC.emig_thriving_drain * emig_row;

    g1_yield_row = G1_row;
    g2_yield_row = G2_row + (BC.mentor_to_g2_equiv * mentor);

    idea_rel_row = reshape(Tomo.Innovation.Idea_Flow_R ./ max(1e-9, Tomo.Innovation.Idea_Flow_Base_R), 1, R);
    zh_rel_row   = zh_row ./ max(1e-9, zh0_row);
    zh_build_row = (BC.zh_firm_to_builder_gain * zh_rel_row) ...
                 + (BC.idea_flow_to_builder_gain * idea_rel_row);

    joiner_row   = (BC.club_to_joiner_gain         * club_row) ...
                 + (BC.cohesion_pts_to_joiner_gain * coh_row) ...
                 + (BC.civic_hrs_to_joiner_gain    * tau_civ_r);

    % Ring 5 [Systemic Resilience & Tail-Exit Slack]: Channels 24..28
    SDG_Led     = Meta.SDG_Ledger;
    sj_pol_JR   = SDG_Led.Full_BODE3.sj_JRT(:, :, end);
    surv_pol_JR = [ones(1, R); cumprod(sj_pol_JR(1:end-1, :), 1)];
    le20_row    = sum(surv_pol_JR, 1) * double(P0.dt);

    s1_trunk_row = -BC.rates_wedge_to_s1_drag * mu_wed_row ...
                 +  BC.water_sponge_to_s1_gain * E_wat_row ...
                 -  BC.commute_drag_to_s1_loss * dead_comm_r ...
                 +  BC.infra_pv_to_s1_gain     * double(Tomo.Asset.PV25_AssetOnly_BCurr);

    psy_rel_row  = psy_row ./ max(1e-9, psy0_row);
    s3_clin_row  = -BC.hosp_mult_to_s3_drag  * hosp_m ...
                 -  BC.morbid_to_s3_drag     * morb_a ...
                 +  BC.bode3_le20_to_s3_gain * le20_row ...
                 -  BC.psy_to_s3_triage_drag * psy_rel_row;

    debt_2065_sh = double(Surr.Debt_2065_PctGDP) / 100.0;
    s5_bal_row   = -debt_2065_sh ...
                 - (BC.sov_spread_to_s5_drag * rspr) ...
                 - (BC.rates_to_s5_local_drag * mu_wed_row);

    exit12_row   = (BC.psy_to_exit12_weight     * psy_rel_row) ...
                 + (BC.gbar_to_exit12_weight    * (gbar / max(1e-9, gbar0))) ...
                 + (BC.hosp_to_exit12_weight    * hosp_m) ...
                 + (BC.burnout_to_exit12_weight * burn_r) ...
                 - (BC.dual_gate_exit12_shield  * (G1_row + G2_row));

    exit4_row    = (BC.adol_to_exit4_weight        * (adol_u / max(1e-9, adol_u0))) ...
                 + (BC.hosp_morbid_to_exit4_weight * (hosp_m + morb_a)) ...
                 - (BC.act_comm_safety_shield      * act_comm_r) ...
                 + (BC.psy_club_to_exit4_weight    * (psy_rel_row - (club_row ./ max(1e-9, club0_row)))) ...
                 - (BC.gate2_to_exit4_shield       * G2_row);

    X_28x4 = [ ...
        ce_row; ...
        y_disp_k; ...
        gini_row; ...
        net_worth_k; ...
        dep17_row; ...
        ahc_sq_row; ...
        q_to_inc_row; ...
        uagc_row; ...
        waring_fte_r; ...
        kuia_sh_row; ...
        tau_self_r; ...
        burn_r; ...
        parent_enr_r; ...
        clean_ex_row; ...
        fossil_m_row; ...
        s2_slack_row; ...
        h7_def_row; ...
        h_strug_row; ...
        h_thriv_row; ...
        g1_yield_row; ...
        g2_yield_row; ...
        zh_build_row; ...
        joiner_row; ...
        s1_trunk_row; ...
        s3_clin_row; ...
        s5_bal_row; ...
        exit12_row; ...
        exit4_row];
end

function gini_1x4 = compute_strata_gini_1x4(W_Rx28, w_row, w0_row, Q_row, ebar_row, ...
    tgeo_row, mu_wed_row, tau_l, tau_k, tau_a_hh, r_int, ygrant, gbar, BC)

    R     = size(W_Rx28, 1);
    a_4   = [BC.gini_wealth_q1_ratio; BC.gini_wealth_q2_ratio; BC.gini_wealth_mid_ratio; BC.gini_wealth_top_ratio];
    z_idx = (-3:3);
    z_7   = exp(BC.gini_z_step_log * z_idx);
    [A_g, Z_g] = ndgrid(a_4, z_7);
    a_1x28 = reshape(A_g, 1, 28);
    z_1x28 = reshape(Z_g, 1, 28);

    r_net  = max(0.0, r_int * (1.0 - tau_k) - tau_a_hh);
    Y_4x28 = max(1e-6, ((w_row(:) * (1.0 - tau_l)) * z_1x28) ...
           + ((r_net * BC.base_asset_inc_ratio * w0_row(:)) * a_1x28) ...
           + tgeo_row(:) + (BC.youth_grant_flow_share * ygrant) ...
           - gbar - ebar_row(:) - (mu_wed_row(:) .* Q_row(:)));

    gini_1x4 = zeros(1, R);
    for r = 1:R
        [y_s, ord] = sort(Y_4x28(r, :), 'ascend');
        w_s        = W_Rx28(r, ord);
        w_s        = w_s / max(1e-12, sum(w_s));
        cy         = cumsum(w_s .* y_s);
        cy_norm    = cy / max(1e-12, cy(end));
        cy_prev    = [0.0, cy_norm(1:end-1)];
        gini_1x4(r)= 1.0 - sum(w_s .* (cy_prev + cy_norm));
    end
end

%% ========================================================================
%  DOMAIN, TIER A/B/C, & SILO L1/L2 AUDIT SUMMARIES
%  ========================================================================
function [DomSum, TierAud] = build_domain_and_tier_audit(Spec, W_Res, S_Res)
    act_m   = ~Spec.Tier_C_Mask;
    hib_sgn = double(Spec.Higher_Is_Better) - double(~Spec.Higher_Is_Better);

    d_eta_nat  = W_Res.Delta_Eta(:, 1);
    d_eta_5    = S_Res.Delta_Eta_5;
    goal_nat   = nan(Spec.N_Indicators, 1);
    goal_5     = nan(Spec.N_Indicators, 5);
    goal_nat(act_m)  = d_eta_nat(act_m)  .* hib_sgn(act_m);
    goal_5(act_m, :) = d_eta_5(act_m, :) .* hib_sgn(act_m);

    imp_m  = act_m & (goal_nat >  1e-12);
    wor_m  = act_m & (goal_nat < -1e-12);
    flat_m = act_m & ~(imp_m | wor_m);

    % Preserve YAML domain encounter order across the 18 Nga Tutohu Aotearoa domains
    dom_list = {};
    for i = 1:Spec.N_Indicators
        di = Spec.Domain{i};
        if ~ismember(di, dom_list)
            dom_list{end + 1, 1} = di; %#ok<AGROW>
        end
    end
    nD = numel(dom_list);

    N_Ind      = zeros(nD, 1);
    N_TierA    = zeros(nD, 1);
    N_TierB    = zeros(nD, 1);
    N_TierC    = zeros(nD, 1);
    N_NoData   = zeros(nD, 1);
    N_Improved = zeros(nD, 1);
    N_Worsened = zeros(nD, 1);
    Goal_Nat_D = zeros(nD, 1);
    Goal_5_D   = zeros(nD, 5);
    Plane_D    = zeros(nD, 5);

    for d = 1:nD
        md = strcmp(Spec.Domain, dom_list{d});
        ma = md & act_m;
        N_Ind(d)      = sum(md);
        N_TierA(d)    = sum(md & Spec.Tier_A_Mask);
        N_TierB(d)    = sum(md & Spec.Tier_B_Mask);
        N_TierC(d)    = sum(md & Spec.Tier_C_Mask);
        N_NoData(d)   = sum(ma & (~Spec.StatsNZ_HasData));
        N_Improved(d) = sum(md & imp_m);
        N_Worsened(d) = sum(md & wor_m);
        if any(ma)
            Goal_Nat_D(d)   = mean(goal_nat(ma));
            Goal_5_D(d, :)  = mean(goal_5(ma, :), 1);
            pl_sub          = W_Res.Delta_Eta_By_Plane_76x5(ma, :) .* hib_sgn(ma);
            Plane_D(d, :)   = mean(pl_sub, 1);
        end
    end

    DomSum = struct( ...
        'Domain',                     {dom_list}, ...
        'N_Indicators',               N_Ind, ...
        'N_TierA',                    N_TierA, ...
        'N_TierB',                    N_TierB, ...
        'N_TierC_Nullspace',          N_TierC, ...
        'N_NoData_Illuminated',       N_NoData, ...
        'N_Improved',                 N_Improved, ...
        'N_Worsened',                 N_Worsened, ...
        'Mean_Goal_Signed_dEta_Nat',  Goal_Nat_D, ...
        'Mean_Goal_Signed_dEta_5Reg', Goal_5_D, ...
        'Mean_Goal_Plane_dEta_Dx5',   Plane_D);

    mA = Spec.Tier_A_Mask;
    mB = Spec.Tier_B_Mask;
    mC = Spec.Tier_C_Mask;
    mDarkIllum = act_m & (~Spec.StatsNZ_HasData);

    TierAud = struct( ...
        'N_Active_Total',              sum(act_m), ...
        'N_Moved_Total',               sum(imp_m | wor_m), ...
        'N_Improved_Total',            sum(imp_m), ...
        'N_Worsened_Total',            sum(wor_m), ...
        'N_Unchanged_Total',           sum(flat_m), ...
        'TierA_N',                     sum(mA), ...
        'TierA_Improved',              sum(mA & imp_m), ...
        'TierA_Worsened',              sum(mA & wor_m), ...
        'TierA_Mean_Goal_dEta',        mean(goal_nat(mA)), ...
        'TierB_N',                     sum(mB), ...
        'TierB_Improved',              sum(mB & imp_m), ...
        'TierB_Worsened',              sum(mB & wor_m), ...
        'TierB_Mean_Goal_dEta',        mean(goal_nat(mB)), ...
        'TierC_Nullspace_N',           sum(mC), ...
        'TierC_Strictly_NaN',          all(isnan(W_Res.Delta_Y(mC))) && all(all(isnan(S_Res.Delta_Y_8(mC, :)))), ...
        'DarkSensors_Illuminated_N',   sum(mDarkIllum), ...
        'DarkSensors_Improved',        sum(mDarkIllum & imp_m), ...
        'DarkSensors_Worsened',        sum(mDarkIllum & wor_m), ...
        'DarkSensors_Mean_Goal_dEta',  mean(goal_nat(mDarkIllum)), ...
        'Goal_Signed_dEta_By_Plane_5', mean(W_Res.Delta_Eta_By_Plane_76x5(act_m, :) .* hib_sgn(act_m), 1));
end

function Silos = build_silo_comparison_summary(PolCtx, BaseCtx, TierAud, BC)
    l1_ob4   = double(PolCtx.Tomo.Asset.OBEGAL_4Yr_BCurr);
    debt_def = optional_bc_scalar(BC, 'debt_init_cpb_ss0', 0.0);
    l1_ddebt = optional_scalar(PolCtx.P_State, 'Debt_to_GDP_Init', debt_def) - optional_scalar(BaseCtx.P_State, 'Debt_to_GDP_Init', debt_def);
    l2_pv25  = double(PolCtx.Tomo.Asset.PV25_AssetOnly_BCurr);
    l2_pv_cl = double(PolCtx.Tomo.Asset.PV25_ClosedLoop_BCurr);
    l2_srtp  = double(PolCtx.Surr.Lens5_SRTP_BNZD) - double(BaseCtx.Surr.Lens5_SRTP_BNZD);
    l2_ce_n  = double(PolCtx.Surr.Implied_SS_CE_Pct) - double(BaseCtx.Surr.Implied_SS_CE_Pct);
    l2_ce_4  = double(PolCtx.Surr.Implied_Reg_CE_4x1(:)) - double(BaseCtx.Surr.Implied_Reg_CE_4x1(:));
    l2_d2065 = double(PolCtx.Surr.Debt_2065_PctGDP) - double(BaseCtx.Surr.Debt_2065_PctGDP);

    n_mov    = TierAud.N_Moved_Total;
    imp_sh   = 0.0;
    if n_mov > 0
        imp_sh = TierAud.N_Improved_Total / n_mov;
    end
    enough_m = (n_mov >= BC.mirage_min_active_moved);

    austerity_mirage  = enough_m && (l1_ob4 >=  BC.mirage_cash_pos_thresh_bcurr) && (imp_sh <= BC.mirage_improve_share_lo);
    invest_blindspot  = enough_m && (l1_ob4 <= -BC.mirage_cash_pos_thresh_bcurr) && (imp_sh >= BC.mirage_improve_share_hi);

    Mir = PolCtx.Tomo.Mirages;
    Mir.Austerity_Wellbeing_Mirage    = austerity_mirage;
    Mir.Investment_Cash_BlindSpot     = invest_blindspot;
    Mir.Silo_L1_Vs_Wellbeing_Reversal = austerity_mirage || invest_blindspot;

    Silos = struct( ...
        'L1_OBEGAL_4Yr_BCurr',      l1_ob4, ...
        'L1_Debt_Init_Add_Share',   l1_ddebt, ...
        'L2_PV25_Asset_BCurr',      l2_pv25, ...
        'L2_PV25_ClosedLoop_BCurr', l2_pv_cl, ...
        'L2_PV_SRTP_BNZD',          l2_srtp, ...
        'L2_Implied_CE_Nat_Pct',    l2_ce_n, ...
        'L2_Implied_CE_Reg_4x1',    l2_ce_4, ...
        'L2_Debt_2065_Delta_pp',    l2_d2065, ...
        'Wellbeing_Improve_Share',  imp_sh, ...
        'Mirages',                  Mir);
end

%% ========================================================================
%  POLICY EXPRESSION & PAIR-SYNERGY NORMALIZATION HELPERS
%  ========================================================================
function [norm_spec, custom_lbl, is_zero] = normalize_policy_spec_input(BundleSpec, Catalog, Spec, Opts)
    custom_lbl = char(get_opt_local(Opts, 'Label', ''));
    is_zero    = false;

    if isempty(BundleSpec)
        norm_spec = 'baseline_2023';
        is_zero   = true;
        return;
    end
    if ischar(BundleSpec) || isstring(BundleSpec)
        s = strtrim(char(BundleSpec));
        if isempty(s) || strcmpi(s, 'baseline_2023') || strcmpi(s, 'SS0_Baseline') || strcmp(s, '0')
            norm_spec = 'baseline_2023';
            is_zero   = true;
            return;
        end
        s = resolve_declarative_alias(s, Spec);
        % Parse explicit signed atomic expressions such as '+C26', '-C26', '+C32 +C29', '+C32, +C29'
        [tf_expr, dials_s, expr_lbl, all_z] = try_parse_signed_atomic_expr(s, Catalog);
        if tf_expr
            norm_spec = dials_s;
            is_zero   = all_z;
            if isempty(custom_lbl)
                custom_lbl = expr_lbl;
            end
            return;
        end
        norm_spec = s;
        return;
    end
    if isnumeric(BundleSpec)
        u_in = double(BundleSpec(:));
        if numel(u_in) ~= numel(Catalog.Commitment_IDs)
            error('IGWelfare:InvalidCommitmentVector', ...
                'Numeric commitment vector length (%d) must match catalog size (%d).', ...
                numel(u_in), numel(Catalog.Commitment_IDs));
        end
        is_zero   = all(abs(u_in) == 0.0);
        norm_spec = cell2struct(num2cell(u_in'), Catalog.Commitment_IDs(:)', 2);
        return;
    end
    norm_spec = BundleSpec;
end

function [pair_specs, joint_spec] = normalize_pair_spec(BundleSpec, Catalog, Spec)
    if iscell(BundleSpec) && numel(BundleSpec) == 2
        pair_specs = BundleSpec;
        [~, dA, lblA, ~] = resolve_any_to_dials(BundleSpec{1}, Catalog, Spec);
        [~, dB, lblB, ~] = resolve_any_to_dials(BundleSpec{2}, Catalog, Spec);
        CIDs = Catalog.Commitment_IDs(:)';
        uJ   = cellfun(@(c) double(dA.(c)) + double(dB.(c)), CIDs);
        joint_spec = cell2struct(num2cell(uJ), CIDs, 2);
        if isempty(lblA), lblA = 'SpecA'; end
        if isempty(lblB), lblB = 'SpecB'; end
        return;
    end
    if ischar(BundleSpec) || isstring(BundleSpec)
        s = strtrim(char(BundleSpec));
        toks = regexp(s, '([+-]\s*[Cc]\d{1,2}(?:_[A-Za-z0-9_]+)?)', 'tokens');
        if numel(toks) == 2
            pair_specs = {strtrim(toks{1}{1}), strtrim(toks{2}{1})};
            joint_spec = s;
            return;
        end
    end
    error('IGWelfare:InvalidPairSynergyInput', ...
        'Opts.Evaluate_Pair_Synergy requires a 2-element cell {SpecA, SpecB} or 2-term signed expression "+C32 +C29".');
end

function [tf, dials_s, lbl, all_zero] = resolve_any_to_dials(SpecItem, Catalog, Spec)
    [tf, dials_s, lbl, all_zero] = deal(true, struct(), '', false);
    if ischar(SpecItem) || isstring(SpecItem)
        SpecItem = resolve_declarative_alias(strtrim(char(SpecItem)), Spec);
        [tf_e, d_e, l_e, az_e] = try_parse_signed_atomic_expr(SpecItem, Catalog);
        if tf_e
            dials_s  = d_e;
            lbl      = l_e;
            all_zero = az_e;
            return;
        end
    end
    cpb_min = struct('Attach_SDG_Ledger', false, 'Enable_SDG_Feedback', false, 'Attach_FourRing_Tomography', false);
    [~, ~, Meta_tmp] = Compose_Policy_Bundle(struct(), struct(), SpecItem, cpb_min, struct());
    dials_s  = Meta_tmp.Raw_Dials;
    lbl      = Meta_tmp.Bundle_Label;
    u_v      = cellfun(@(c) double(dials_s.(c)), Catalog.Commitment_IDs(:));
    all_zero = all(abs(u_v) == 0.0);
end

function [tf, dials_s, expr_lbl, all_zero] = try_parse_signed_atomic_expr(s, Catalog)
    tf       = false;
    dials_s  = struct();
    expr_lbl = '';
    all_zero = false;

    % Match strings composed strictly of signed commitment codes like '+C26', '-C29', '+C32 +C29', '+C32, +C29'
    rem_s = regexprep(s, '[+-]\s*[Cc]\d{1,2}(?:_[A-Za-z0-9_]+)?', '');
    rem_s = regexprep(rem_s, '[\s,;]+', '');
    if ~isempty(rem_s)
        return;
    end
    toks = regexp(s, '([+-])\s*[Cc](\d{1,2})(?:_[A-Za-z0-9_]+)?', 'tokens');
    if isempty(toks)
        return;
    end

    CIDs  = Catalog.Commitment_IDs(:)';
    u_vec = zeros(1, numel(CIDs));
    c2p   = Catalog.Code_To_Pos;
    parts = cell(1, numel(toks));

    for k = 1:numel(toks)
        sgn_ch = toks{k}{1};
        cn     = round(str2double(toks{k}{2}));
        if cn < 1 || cn > numel(c2p) || c2p(cn) <= 0
            error('IGWelfare:UnknownCommitmentCode', ...
                'Commitment code C%02d not present in profile catalog.', cn);
        end
        pos = c2p(cn);
        if sgn_ch == '-'
            u_vec(pos) = u_vec(pos) - 1.0;
        else
            u_vec(pos) = u_vec(pos) + 1.0;
        end
        parts{k} = sprintf('%sC%02d', sgn_ch, cn);
    end

    tf       = true;
    all_zero = all(abs(u_vec) == 0.0);
    dials_s  = cell2struct(num2cell(u_vec), CIDs, 2);
    expr_lbl = strjoin(parts, ' ');
end

function s_out = resolve_declarative_alias(s_in, Spec)
    s_out = s_in;
    if isfield(Spec, 'Shorthand_Alias_Keys') && ~isempty(Spec.Shorthand_Alias_Keys)
        idx = find(strcmpi(s_in, Spec.Shorthand_Alias_Keys), 1);
        if ~isempty(idx)
            s_out = Spec.Shorthand_Alias_Targets{idx};
        end
    end
end

function row = ptype_row(S, Names)
    row = cellfun(@(f) double(S.(f)), Names);
    row = reshape(row, 1, numel(Names));
end

function row = optional_ptype_row(P, fld, Names, def_row)
    if isfield(P, fld) && isstruct(P.(fld)) && all(isfield(P.(fld), Names))
        row = ptype_row(P.(fld), Names);
    else
        row = def_row;
    end
end

function v = optional_scalar(P, fld, def_val)
    if isfield(P, fld) && ~isempty(P.(fld))
        v = double(P.(fld)(1));
    else
        v = def_val;
    end
end

function v = optional_bc_scalar(BC, fld, def_val)
    if isstruct(BC) && isfield(BC, fld) && ~isempty(BC.(fld))
        v = double(BC.(fld)(1));
    else
        v = def_val;
    end
end

function v = extract_tau_a_hh(P, hh_first)
    if ~isfield(P, 'tau_a') || isempty(P.tau_a)
        v = 0.0;
    elseif isstruct(P.tau_a)
        if isfield(P.tau_a, hh_first)
            v = double(P.tau_a.(hh_first));
        else
            v = 0.0;
        end
    else
        v = double(P.tau_a(1));
    end
end

function v = get_opt_local(S, fld, def_v)
    if isstruct(S) && isfield(S, fld) && ~isempty(S.(fld))
        v = S.(fld);
    else
        v = def_v;
    end
end

function ckey = make_ss0_cache_key(prof_id, dt_val, en_T, en_N, en_I, en_NDC, fb_all, Opts, cat_dig)
    c13_tag = 'def';
    if isfield(Opts, 'Core13Scale') && ~isempty(Opts.Core13Scale)
        c13_tag = sprintf('%.6g', double(Opts.Core13Scale));
    end
    raw = sprintf('B_%s_dt%g_T%dN%dI%d_NDC%d_FB%d_c13%s_%s', ...
        prof_id, double(dt_val), double(en_T), double(en_N), double(en_I), ...
        double(en_NDC), double(fb_all), c13_tag, char(cat_dig(1:min(10, numel(cat_dig)))));
    raw = regexprep(raw, '[^A-Za-z0-9_]', '_');
    if numel(raw) > 60
        raw = raw(1:60);
    end
    ckey = raw;
end
