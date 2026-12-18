function Tomo = Project_FourRing_Tomography(Params, SpecOrBundle, Opts)
%% BORDERED 4-RING TOMOGRAPHY ENGINE: [ASSET, TIME, NATURE, INNOVATION]
% File: src/models/Project_FourRing_Tomography.m
% Evaluates any policy commitment bundle across the 4-Ring Partitioned Matrix:
%   - Ring 1 [A]: Asset, Fiscal & BODE3 Lifetable Core (NZD/EUR, CE%, dLE20)
%   - Ring 2 [T]: Marilyn Waring Thick Time Ledger (168 hr/wk closure, J_tau joint
%                 production, Paneke Poneke active-commute conversion, & tail burnout)
%   - Ring 3 [N]: UN SEEA-EA Biophysical Nature Ledger ([0,1]^4 condition across
%                 biodiv/water/canopy/soil, H_NN percolation/hydrology Topkis wedges,
%                 tiakitanga co-production, & NIWA sensor-darkening Sigma_obs)
%   - Ring 4 [I]: Weitzman-Kaplan-Mullainathan Innovation Ledger (recombinant idea
%                 flow I_k, anti-tunneling bandwidth gate B_slack, & walk-in-the-woods
%                 biomimetic supermodularity H_{TN->I}).
%
% Enforces the Normalized Multiplicative Gate Invariant across all 2^3 = 8 boolean
% states of (Enable_Time, Enable_Nature, Enable_Innovation): when any ring is false,
% its state clamps to SS0 baseline, its outgoing multipliers equal 1.0 (additive 0.0),
% and the 4x4 coupling operator collapses to its leading principal submatrix.

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct());
elseif ~isfield(Params, 'dt') || ~isfield(Params, 'Pop_Weights_4')
    Params = Configure_Model_Params(Params);
end
if nargin < 2 || isempty(SpecOrBundle)
    SpecOrBundle = 'baseline_2023';
end
if nargin < 3 || isempty(Opts)
    Opts = struct();
end

if isfield(Params, 'DataSpec') && isstruct(Params.DataSpec) && isfield(Params.DataSpec, 'Time_Ledger_Baseline')
    DataSpec = Params.DataSpec;
elseif isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID)
    DataSpec = Load_Empirical_Profile(Params.Profile_ID);
else
    DataSpec = Load_Empirical_Profile('NZ_Dunedin1972');
end

SDGCat  = Load_SDG_Capability_Catalog(DataSpec);
CIDs    = SDGCat.Commitment_IDs;
M       = SDGCat.M;
Regions = Params.Regions;
R       = numel(Regions);

% WAVE_T3C_TOMOGRAPHY_ANCHOR_AND_BATCH: Persistent SS0 anchor + multi-mask [K x 3] batch evaluation
persistent AnchorCache;
if isempty(AnchorCache)
    AnchorCache = struct();
end

en_T0  = logical(get_opt(Opts, 'Enable_Time',       get_def(Params, 'Enable_Time_Ledger',       true)));
en_N0  = logical(get_opt(Opts, 'Enable_Nature',     get_def(Params, 'Enable_Nature_Ledger',     true)));
en_I0  = logical(get_opt(Opts, 'Enable_Innovation', get_def(Params, 'Enable_Innovation_Ledger', true)));
en_NDC = logical(get_opt(Opts, 'Enable_NDC',        get_def(Params, 'Enable_NDC',               false)));

is_batch_masks = isfield(Opts, 'RingMasks_Kx3') && ~isempty(Opts.RingMasks_Kx3);
if is_batch_masks
    masks_Kx3 = logical(Opts.RingMasks_Kx3);
else
    masks_Kx3 = [en_T0, en_N0, en_I0];
end
nMasks = size(masks_Kx3, 1);

% 1. Clean SS0 Anchor & Reference State (cached per profile/params/NDC signature)
clean_opts = struct('Attach_SDG_Ledger', true, 'Enable_SDG_Feedback', false, ...
                    'Attach_FourRing_Tomography', false, 'Enable_Tomography_Feedback', false, ...
                    'Enable_Time_Feedback', false, 'Enable_Nature_Feedback', false, ...
                    'Enable_Innovation_Feedback', false, 'Enable_NDC', en_NDC);

has_custom_dist = isfield(Opts, 'StationaryDist') && ~isempty(Opts.StationaryDist);
force_anchor    = logical(get_opt(Opts, 'ForceReloadAnchor', false));

if isfield(Opts, 'AnchorCtx') && isstruct(Opts.AnchorCtx)
    AnchorCtx = Opts.AnchorCtx;
else
    anchor_key = make_anchor_cache_key(Params, DataSpec, SDGCat, en_NDC);
    if ~has_custom_dist && ~force_anchor && isfield(AnchorCache, anchor_key)
        AnchorCtx = AnchorCache.(anchor_key);
    else
        [P_SS0_new, ~, Meta_SS0_new] = Compose_Policy_Bundle(Params, struct(), 'baseline_2023', clean_opts, struct());
        SecSpec_new   = Load_Sectoral_Exergy_Spec(DataSpec.Profile_ID);
        BaseRings_new = build_base_ring_anchors(P_SS0_new, Meta_SS0_new, DataSpec, SDGCat, en_NDC);
        BaseRings_new.Defence_Import_Share = SecSpec_new.SOE.Defence_Import_Share;
        u_zero        = zeros(M, 1);
        W_SS0_Rx28    = build_household_strata_weights(P_SS0_new, P_SS0_new, Meta_SS0_new, strcat('HH_', DataSpec.Regions), Opts);
        State_0_new   = eval_coupled_rings(u_zero, P_SS0_new, P_SS0_new, DataSpec, SDGCat, ...
                            true, true, true, en_NDC, BaseRings_new, W_SS0_Rx28);
        AnchorCtx     = struct('P_SS0', P_SS0_new, 'Meta_SS0', Meta_SS0_new, ...
                               'BaseRings', BaseRings_new, 'State_0', State_0_new);
        if ~has_custom_dist
            AnchorCache.(anchor_key) = AnchorCtx;
        end
    end
end

P_SS0     = AnchorCtx.P_SS0;
Meta_SS0  = AnchorCtx.Meta_SS0;
BaseRings = AnchorCtx.BaseRings;
State_0   = AnchorCtx.State_0;

% 2. Single-Pass Policy Structural & Base Surrogate Evaluation Across All Requested Ring Masks
surr_opts = struct('Profile_Tag', DataSpec.Profile_ID, 'Enable_NDC', en_NDC, 'Skip_Actuarial', true);

if isfield(Opts, 'PrecomputedBundle') && isstruct(Opts.PrecomputedBundle)
    PB           = Opts.PrecomputedBundle;
    P_Pol        = PB.P_Pol;
    Meta_Pol     = PB.Meta_Pol;
    u_raw_col    = PB.u_raw_col;
    u_eff_col    = PB.u_eff_col;
    is_zero_u    = PB.is_zero_u;
    dials_s      = PB.dials_s;
    Surr_Base    = PB.Surr_Base;
    resolved_lbl = char(get_opt(Opts, 'Label', PB.resolved_lbl));
else
    if isnumeric(SpecOrBundle) && numel(SpecOrBundle) == M
        u_raw_in = double(SpecOrBundle(:));
        dials_in = cell2struct(num2cell(u_raw_in'), CIDs(:)', 2);
        [P_Pol, ~, Meta_Pol] = Compose_Policy_Bundle(P_SS0, struct(), dials_in, clean_opts, struct());
        resolved_lbl = char(get_opt(Opts, 'Label', 'Numeric_Commitment_Vector'));
    else
        [P_Pol, ~, Meta_Pol] = Compose_Policy_Bundle(P_SS0, struct(), SpecOrBundle, clean_opts, struct());
        resolved_lbl = char(get_opt(Opts, 'Label', Meta_Pol.Bundle_Label));
    end

    u_raw_col = cellfun(@(c) double(Meta_Pol.Raw_Dials.(c)),       CIDs(:));
    u_eff_col = cellfun(@(c) double(Meta_Pol.Effective_Dials.(c)), CIDs(:));
    is_zero_u = (max(abs(u_eff_col)) < 1e-15);
    if is_zero_u
        P_Pol    = P_SS0;
        Meta_Pol = Meta_SS0;
    end
    dials_s = dials_struct_from_vec(u_raw_col, CIDs);
    if is_zero_u
        Surr_Base = struct('PV25_BNZD', 0.0, 'Implied_SS_CE_Pct', 0.0);
    else
        Surr_Base = Eval_Policy_Surrogate_Surface(dials_s, surr_opts);
    end
end

ob4_bcurr = compute_obegal_4yr_local(u_raw_col, SDGCat);
SDG_Led   = Meta_Pol.SDG_Ledger;
gdp_scale = DataSpec.Monetary.GDP_Base_Billions / 430.0;
w_pop     = Params.Pop_Weights_4(:);
w_pop     = w_pop / sum(w_pop);

if is_zero_u
    W_Pol_Rx28 = BaseRings.W_0x28;
else
    W_Pol_Rx28 = build_household_strata_weights(P_Pol, P_SS0, Meta_Pol, strcat('HH_', DataSpec.Regions), Opts);
end

has_fb_vec = isfield(Opts, 'FeedbackFlags_Kx1') && numel(Opts.FeedbackFlags_Kx1) == nMasks;
def_fb_T   = logical(get_opt(Opts, 'Enable_Time_Feedback',       false));
def_fb_N   = logical(get_opt(Opts, 'Enable_Nature_Feedback',     false));
def_fb_I   = logical(get_opt(Opts, 'Enable_Innovation_Feedback', false));
def_fb_all = logical(get_opt(Opts, 'Enable_Tomography_Feedback',  false));

Tomo_Cell = cell(nMasks, 1);

for m_idx = 1:nMasks
    en_T = masks_Kx3(m_idx, 1);
    en_N = masks_Kx3(m_idx, 2);
    en_I = masks_Kx3(m_idx, 3);

    % 3. Evaluate Policy State Under Requested Ring Mask (en_T, en_N, en_I)
    if is_zero_u
        State_1 = State_0;
    else
        State_1 = eval_coupled_rings(u_eff_col, P_Pol, P_SS0, DataSpec, SDGCat, ...
                      en_T, en_N, en_I, en_NDC, BaseRings, W_Pol_Rx28);
    end

    % 4. Residual-Orthogonal VFI / GE Feedback Shifters & Short-Circuited Surrogate Lift
    ResVFI = compute_tomography_vfi_residuals(State_1, State_0, en_T, en_N, en_I, u_eff_col, SDGCat);

    if has_fb_vec
        if logical(Opts.FeedbackFlags_Kx1(m_idx))
            fb_T = en_T; fb_N = en_N; fb_I = en_I;
        else
            fb_T = false; fb_N = false; fb_I = false;
        end
    else
        fb_T = def_fb_T; fb_N = def_fb_N; fb_I = def_fb_I;
        if def_fb_all
            fb_T = en_T; fb_N = en_N; fb_I = en_I;
        end
    end

    active_fb = (fb_T && en_T) || (fb_N && en_N) || (fb_I && en_I);
    ResActive = mask_vfi_residuals(ResVFI, fb_T && en_T, fb_N && en_N, fb_I && en_I);

    if ~active_fb || is_zero_u
        Surr_Active = Surr_Base;
    else
        surr_fb_opts = surr_opts;
        surr_fb_opts.Tomography_ResVFI = ResActive;
        Surr_Active = Eval_Policy_Surrogate_Surface(dials_s, surr_fb_opts);
    end

    % 5. Assemble Native-Unit Ring Summaries, 4x4 Coupling Matrix, & Mirage Detectors
    AssetRing = struct();
    AssetRing.OBEGAL_4Yr_BCurr         = ob4_bcurr;
    AssetRing.PV25_AssetOnly_BCurr     = Surr_Base.PV25_BNZD * gdp_scale;
    AssetRing.PV25_ClosedLoop_BCurr    = Surr_Active.PV25_BNZD * gdp_scale;
    AssetRing.PV25_SchurLift_BCurr     = AssetRing.PV25_ClosedLoop_BCurr - AssetRing.PV25_AssetOnly_BCurr;
    AssetRing.Implied_CE_AssetOnly_Pct = Surr_Base.Implied_SS_CE_Pct;
    AssetRing.Implied_CE_ClosedLoop_Pct= Surr_Active.Implied_SS_CE_Pct;
    AssetRing.BODE3_Save_BCurr_Yr      = SDG_Led.Full_BODE3.Fiscal_Save_Nat_T(end);
    AssetRing.LifeExp20_Delta_Yrs      = SDG_Led.Full_BODE3.LifeExp20_Delta_Nat_T(end);
    AssetRing.SDG_Potential_Phi        = SDG_Led.Dreze_Stern.Potential_Phi_T(end);
    AssetRing.Net_Skilled_Mig_Flow_k   = Meta_Pol.Net_Skilled_Citizen_Flow_k;

    TimeRing = pack_time_ring_summary(State_1, State_0, w_pop, en_T);
    NatRing  = pack_nature_ring_summary(State_1, State_0, w_pop, en_N, DataSpec);
    InnRing  = pack_innov_ring_summary(State_1, State_0, w_pop, en_I, DataSpec);

    Coupling_4x4 = build_4x4_coupling_matrix(AssetRing, TimeRing, NatRing, InnRing, State_1, State_0, en_T, en_N, en_I);
    Mirages      = detect_cross_ring_mirages(AssetRing, TimeRing, NatRing, InnRing, en_T, en_N, en_I);

    Ring_Tag = sprintf('[A%s%s%s]', ...
         ternary_str(en_T, ',T', ''), ternary_str(en_N, ',N', ''), ternary_str(en_I, ',I', ''));

    T_Ring_Summary = table( ...
        {'Ring1_Asset_BODE3'; 'Ring2_Thick_Time'; 'Ring3_SEEA_Nature'; 'Ring4_Recombinant_Innov'}, ...
        [true; en_T; en_N; en_I], ...
        {'BCurr_PV25'; 'Effective_HrWk'; 'SEEA_Condition_0to1'; 'Recombinant_Idx'}, ...
        [0.0; TimeRing.Eff_Total_Nat_Base_HrWk; NatRing.Composite_Nat_Base; InnRing.Idea_Flow_Nat_Base], ...
        [AssetRing.PV25_ClosedLoop_BCurr; TimeRing.Eff_Total_Nat_HrWk; NatRing.Composite_Nat; InnRing.Idea_Flow_Nat], ...
        [AssetRing.PV25_ClosedLoop_BCurr; TimeRing.Delta_Eff_Total_Nat_HrWk; NatRing.Delta_Composite_Nat; InnRing.Delta_Idea_Flow_Nat], ...
        'VariableNames', {'Ring_ID', 'Enabled', 'Native_Unit', 'SS0_Baseline', 'Policy_Level', 'Policy_Delta'});

    Tele_k = struct();
    Tele_k.Label              = resolved_lbl;
    Tele_k.Profile_ID         = DataSpec.Profile_ID;
    Tele_k.Jurisdiction       = SDGCat.Jurisdiction;
    Tele_k.Regions            = Regions;
    Tele_k.Ring_Signature     = Ring_Tag;
    Tele_k.Flags              = struct('Enable_Time', en_T, 'Enable_Nature', en_N, 'Enable_Innovation', en_I, ...
                                       'Enable_NDC', en_NDC, 'Feedback_Time', fb_T, 'Feedback_Nature', fb_N, 'Feedback_Innovation', fb_I);
    Tele_k.u_raw              = u_raw_col;
    Tele_k.u_eff              = u_eff_col;
    Tele_k.Asset              = AssetRing;
    Tele_k.Time               = TimeRing;
    Tele_k.Nature             = NatRing;
    Tele_k.Innovation         = InnRing;
    Tele_k.Coupling_4x4       = Coupling_4x4;
    Tele_k.Mirages            = Mirages;
    Tele_k.Residual_For_VFI   = ResVFI;
    Tele_k.Active_VFI_Shift   = ResActive;
    Tele_k.State_SS0          = State_0;
    Tele_k.State_Policy       = State_1;
    Tele_k.T_Ring_Summary     = T_Ring_Summary;
    Tomo_Cell{m_idx}          = Tele_k;
end

if is_batch_masks
    Tomo = Tomo_Cell;
else
    Tomo = Tomo_Cell{1};
end
end

%% ========================================================================
%  COUPLED 4-RING STATE EVALUATOR (NORMALIZED MULTIPLICATIVE GATE KERNEL)
%  ========================================================================
function BaseRings = build_base_ring_anchors(P_0, Meta_0, DataSpec, SDGCat, en_NDC)
R      = DataSpec.N_reg;
HH_4   = strcat('HH_', DataSpec.Regions);
W_0x28 = build_household_strata_weights(P_0, P_0, Meta_0, HH_4, struct());

NL     = DataSpec.Nature_Ledger_Baseline;
E0_Rx4 = [NL.E_Biodiv_Base_4x1(:), NL.E_Water_Base_4x1(:), NL.E_Canopy_Base_4x1(:), NL.E_Soil_Base_4x1(:)];

u_zero = zeros(SDGCat.M, 1);
TL_0   = eval_time_submanifold(u_zero, P_0, P_0, W_0x28, ones(R, 1), DataSpec, SDGCat);
tau_nat_eff_0_R = sum(squeeze_r_28(TL_0.Tilde_Tau_4xRx28, 4) .* W_0x28, 2);

Nat_0  = eval_nature_submanifold(u_zero, zeros(R, 1), false, en_NDC, E0_Rx4, DataSpec, SDGCat);
Inn_0  = eval_innov_submanifold(u_zero, P_0, P_0, W_0x28, W_0x28, TL_0, TL_0, ...
             Nat_0, E0_Rx4, false, false, en_NDC, DataSpec, SDGCat);

BaseRings = struct('W_0x28', W_0x28, 'E0_Rx4', E0_Rx4, 'TL_0', TL_0, ...
                   'tau_nat_eff_0_R', tau_nat_eff_0_R, 'Nat_0', Nat_0, 'Inn_0', Inn_0);
end

function St = eval_coupled_rings(u_eff, P_st, P_0, DataSpec, SDGCat, en_T, en_N, en_I, en_NDC, BaseRings, W_Pol_Rx28)
R               = DataSpec.N_reg;
c2p             = SDGCat.Code_To_Pos;
uC              = @(cn) get_code_val(u_eff, c2p, cn);
W_Rx28          = W_Pol_Rx28;
W_0x28          = BaseRings.W_0x28;
E0_Rx4          = BaseRings.E0_Rx4;
TL_0            = BaseRings.TL_0;
tau_nat_eff_0_R = BaseRings.tau_nat_eff_0_R;

% 3-pass vectorized Gauss-Seidel closure across Time <-> Nature (exact in < 0.1 ms)
r_tnat_R  = zeros(R, 1);
g_green_R = ones(R, 1);
n_iter    = 1 + 2 * double(en_T && en_N);

for it = 1:n_iter
    if en_N
        Nat_St    = eval_nature_submanifold(u_eff, r_tnat_R, en_T, en_NDC, E0_Rx4, DataSpec, SDGCat);
        num_g     = 0.65 * Nat_St.E_True_Rx4(:, 3) + 0.35 * Nat_St.E_True_Rx4(:, 2);
        den_g     = 0.65 * E0_Rx4(:, 3)            + 0.35 * E0_Rx4(:, 2);
        g_green_R = (num_g ./ max(1e-6, den_g)) .^ 0.30;
    else
        Nat_St    = BaseRings.Nat_0;
        g_green_R = ones(R, 1);
    end

    if en_T
        Time_St       = eval_time_submanifold(u_eff, P_st, P_0, W_Rx28, g_green_R, DataSpec, SDGCat);
        tau_nat_cur_R = sum(squeeze_r_28(Time_St.Tilde_Tau_4xRx28, 4) .* W_Rx28, 2);
        r_tnat_R      = (tau_nat_cur_R ./ max(1e-6, tau_nat_eff_0_R)) - 1.0;
    else
        Time_St  = TL_0;
        W_Rx28   = W_0x28;
        r_tnat_R = zeros(R, 1);
    end
end

if en_I
    Inn_St = eval_innov_submanifold(u_eff, P_st, P_0, W_Rx28, W_0x28, Time_St, TL_0, Nat_St, E0_Rx4, en_T, en_N, en_NDC, DataSpec, SDGCat);
else
    Inn_St = BaseRings.Inn_0;
end

St = struct('W_Rx28', W_Rx28, 'Time', Time_St, 'Nature', Nat_St, 'Innov', Inn_St, ...
            'g_green_R', g_green_R, 'r_tnat_R', r_tnat_R, 'u31', uC(31), 'u32', uC(32));
end

function W_Rx28 = build_household_strata_weights(P_st, P_0, Meta_st, HH_4, Opts)
R = numel(HH_4);
% Optional exact contraction of 5D VFI StationaryDist [n_a x n_h x n_th x n_z x J]
if isfield(Opts, 'StationaryDist') && isstruct(Opts.StationaryDist) && all(isfield(Opts.StationaryDist, HH_4))
    W_Rx28 = zeros(R, 28);
    for r = 1:R
        mu_r = double(Opts.StationaryDist.(HH_4{r}));
        na   = size(mu_r, 1);
        nz   = size(mu_r, 4);
        if nz == 7 && na >= 8
            mu_az = sum(sum(reshape(mu_r, [na, size(mu_r,2)*size(mu_r,3), 7, size(mu_r,5)]), 2), 4);
            mu_az = reshape(mu_az, [na, 7]);
            b1 = max(2, round(0.18 * na));
            b2 = max(b1+1, round(0.38 * na));
            b3 = max(b2+1, round(0.72 * na));
            tier_4x7 = [sum(mu_az(1:b1, :), 1); sum(mu_az((b1+1):b2, :), 1); ...
                        sum(mu_az((b2+1):b3, :), 1); sum(mu_az((b3+1):na, :), 1)];
            row_w = reshape(tier_4x7, [1, 28]);
            W_Rx28(r, :) = row_w / max(1e-12, sum(row_w));
        end
    end
    if all(sum(W_Rx28, 2) > 0.99)
        return;
    end
end

% Analytical comonotonic 4-wealth-tier x 7-Rouwenhorst-z joint density anchored to Params
Q_cur  = cellfun(@(f) double(P_st.Q_reg.(f)), HH_4);
Q_bas  = cellfun(@(f) double(P_0.Q_reg.(f)),  HH_4);
G1_cur = cellfun(@(f) double(P_st.G_ECE_1_eff.(f)), HH_4);
G1_bas = cellfun(@(f) double(P_0.G_ECE_1_eff.(f)),  HH_4);
yg_d   = double(P_st.YouthGrant - P_0.YouthGrant);

Q_rat  = (Q_cur(:) ./ max(0.30, Q_bas(:)));
p_z7   = [0.015625, 0.093750, 0.234375, 0.312500, 0.234375, 0.093750, 0.015625]; % Binomial(6, 0.5)
z_idx  = 1:7;

% Base conditional wealth-tier shares given z (comonotonic: low z concentrated in a_tier 1..2)
s_a1_z = max(0.02, min(0.75, 0.58 * exp(-0.48 * (z_idx - 1))));
s_a2_z = max(0.05, min(0.55, 0.28 * exp(-0.18 * abs(z_idx - 2.5))));
s_a4_z = max(0.02, min(0.75, 0.04 * exp( 0.46 * (z_idx - 1))));
s_a3_z = max(0.05, 1.0 - (s_a1_z + s_a2_z + s_a4_z));
S0_4x7 = [s_a1_z; s_a2_z; s_a3_z; s_a4_z];
S0_4x7 = S0_4x7 ./ sum(S0_4x7, 1);

W_Rx28 = zeros(R, 28);
for r = 1:R
    lvr_squeeze = 0.35 * (Q_rat(r) - 1.0) - 0.55 * yg_d - 0.65 * (G1_cur(r) - G1_bas(r));
    sh_12       = max(-0.14, min(0.22, lvr_squeeze));
    Sr_4x7      = S0_4x7;
    Sr_4x7(1,:) = max(0.01, S0_4x7(1,:) .* (1.0 + 1.35 * sh_12));
    Sr_4x7(2,:) = max(0.02, S0_4x7(2,:) .* (1.0 + 0.85 * sh_12));
    Sr_4x7(3,:) = max(0.04, S0_4x7(3,:) .* (1.0 - 0.70 * sh_12));
    Sr_4x7(4,:) = max(0.02, S0_4x7(4,:) .* (1.0 - 0.45 * sh_12));
    Sr_4x7      = Sr_4x7 ./ sum(Sr_4x7, 1);
    J_4x7       = Sr_4x7 .* p_z7;
    W_Rx28(r,:) = reshape(J_4x7, [1, 28]) / sum(J_4x7(:));
end
end

function TS = eval_time_submanifold(u_eff, P_st, P_0, W_Rx28, g_green_R, DataSpec, SDGCat)
R    = DataSpec.N_reg;
HH_4 = strcat('HH_', DataSpec.Regions);
TL   = DataSpec.Time_Ledger_Baseline;
c2p  = SDGCat.Code_To_Pos;
uC   = @(cn) get_code_val(u_eff, c2p, cn);

u02 = uC(2);  u03 = uC(3);  u09 = uC(9);  u11 = uC(11);
u23 = uC(23); u24 = uC(24); u25 = uC(25); u26 = uC(26);
u27 = uC(27); u29 = uC(29); u30 = uC(30); u31 = uC(31);
u32 = uC(32); u41 = uC(41); u51 = uC(51);
u71 = uC(71); u72 = uC(72); u73 = uC(73); u75 = uC(75);
u76 = uC(76); u77 = uC(77); u78 = uC(78);

% Stratum coordinate grids [1 x 28]: a_tier in 1..4, z_idx in 1..7
[a_grid, z_grid] = ndgrid(1:4, 1:7);
a_row  = reshape(a_grid, [1, 28]);
z_row  = reshape(z_grid, [1, 28]);

% Zero-mean stratum shape profiles (exact regional mean preservation at SS0)
w_ref_R = W_Rx28;
raw_paid_shape = -0.04 * double(z_row == 1) + 0.10 * double(a_row <= 2 & z_row == 2) + 0.02 * double(z_row >= 4);
paid_mult_Rx28 = 1.0 + (raw_paid_shape - sum(raw_paid_shape .* w_ref_R, 2));

raw_comm_shape = 0.38 * double(a_row == 1) + 0.20 * double(a_row == 2) - 0.10 * double(a_row == 3) - 0.24 * double(a_row == 4) ...
               + 1.35 * double(a_row <= 2 & z_row == 1) + 0.75 * double(a_row <= 2 & z_row == 2);
comm_mult_Rx28 = 1.0 + (raw_comm_shape - sum(raw_comm_shape .* w_ref_R, 2));

distress_Rx28  = double(a_row == 1 & z_row <= 2) + 0.55 * double(a_row == 2 & z_row <= 2) + 0.35 * double(a_row == 1 & z_row == 3);

% 1. Paid Market Hours [R x 28] (Super-64 trims elder market hours; Super-70 forces late-life work)
paid_base_R    = TL.Paid_Work_Ref_HrWk(:);
sup_age_st     = get_def(P_st, 'super_age', 20.0 + (P_st.Jr - 1.0) * P_st.dt);
sup_age_0      = get_def(P_0,  'super_age', 20.0 + (P_0.Jr  - 1.0) * P_0.dt);
sup_age_shift  = double(sup_age_st - sup_age_0);
paid_pol_R     = paid_base_R .* (1.0 + 0.011 * sup_age_shift - 0.008 * max(0.0, u76));
Paid_Rx28      = paid_pol_R .* paid_mult_Rx28;

% 2. Total Commute/Exergy Drag & Paneke Poneke Active-Commute Split [R x 28]
Q_cur_R    = cellfun(@(f) double(P_st.Q_reg.(f)), HH_4)';
Q_bas_R    = cellfun(@(f) double(P_0.Q_reg.(f)),  HH_4)';
ebar_cur_R = cellfun(@(f) double(P_st.ebar_energy.(f)), HH_4)';
ebar_bas_R = cellfun(@(f) double(P_0.ebar_energy.(f)),  HH_4)';

cyc_wt_R      = [0.35; 0.65; 1.85; 1.45];
act_sh_base_R = TL.Active_Commute_Share_Base_4x1(:);
% Compact urban land rebalance (C73) + cycleways (C32) supermodularly lift active mode share:
d_act_sh_R    = u32 * 0.085 * cyc_wt_R .* (1.0 + 0.25 * max(0.0, u73)) + 0.015 * max(0.0, u11);
act_sh_R      = min(0.65, max(0.01, act_sh_base_R + d_act_sh_R));

cong_elast    = TL.Congestion_Time_Relief_Elast;
chauff_base_R = TL.School_Run_Chauffeur_Relief_HrWk(:);
% Paneke Poneke safe school routes + Doc 1E Joiner Passport clubs (C32 x C29 > 0) release chauffeur hours:
d_chauff_R    = u32 * chauff_base_R .* (1.0 + 0.35 * max(0.0, u29) + 0.20 * max(0.0, u72));

comm_base_R   = TL.Commute_Subsistence_Drag_HrWk(:);
rent_drag_R   = 0.28 * ((Q_cur_R ./ max(0.30, Q_bas_R)) - 1.0);
exergy_drag_R = 0.22 * ((ebar_cur_R ./ max(0.004, ebar_bas_R)) - 1.0) - 0.04 * u23 - 0.03 * u77;
cong_rel_R    = -cong_elast * (act_sh_R - act_sh_base_R);

% 3. Exact 168-Hour Discretionary Stewardship Closure Across [Others, Self, Civic, Nature]
t_oth_0 = TL.Tau_Others_Base_HrWk(:);
t_slf_0 = TL.Tau_Self_Base_HrWk(:);
t_civ_0 = TL.Tau_Civic_Base_HrWk(:);
t_nat_0 = TL.Tau_Nature_Base_HrWk(:);
sum_d0  = t_oth_0 + t_slf_0 + t_civ_0 + t_nat_0;

% Anchor physiological sleep + routine personal/chore maintenance so SS0 matches TUS hours identically
sleep_hr       = 168.0 - paid_base_R - comm_base_R - sum_d0;
max_comm_Rx28  = max(2.0, 168.0 - sleep_hr - Paid_Rx28 - 10.5);
Tot_Comm_Rx28  = min(max_comm_Rx28, max(1.2, (comm_base_R .* (1.0 + rent_drag_R + exergy_drag_R + cong_rel_R) - 0.55 * d_chauff_R) .* comm_mult_Rx28));
Act_Comm_Rx28  = act_sh_R .* Tot_Comm_Rx28;
Dead_Comm_Rx28 = Tot_Comm_Rx28 - Act_Comm_Rx28;
Avail_Rx28     = 168.0 - sleep_hr - Paid_Rx28 - Tot_Comm_Rx28;

sh_oth_0 = t_oth_0 ./ sum_d0;
sh_slf_0 = t_slf_0 ./ sum_d0;
sh_civ_0 = t_civ_0 ./ sum_d0;
sh_nat_0 = t_nat_0 ./ sum_d0;

% Stratum tilt: distressed tail carries heavier unpaid care load and compressed self/nature hours
oth_str_Rx28 = sh_oth_0 .* (1.0 + 0.42 * (distress_Rx28 - sum(distress_Rx28 .* w_ref_R, 2)));
civ_str_Rx28 = sh_civ_0 .* (1.0 - 0.18 * (distress_Rx28 - sum(distress_Rx28 .* w_ref_R, 2)));
nat_str_Rx28 = sh_nat_0 .* (1.0 - 0.24 * (distress_Rx28 - sum(distress_Rx28 .* w_ref_R, 2)));
slf_str_Rx28 = max(0.08, 1.0 - (oth_str_Rx28 + civ_str_Rx28 + nat_str_Rx28));
norm_s       = oth_str_Rx28 + slf_str_Rx28 + civ_str_Rx28 + nat_str_Rx28;
oth_str_Rx28 = oth_str_Rx28 ./ norm_s;
slf_str_Rx28 = slf_str_Rx28 ./ norm_s;
civ_str_Rx28 = civ_str_Rx28 ./ norm_s;
nat_str_Rx28 = nat_str_Rx28 ./ norm_s;

% Policy conscripted care squeeze (>0 under Super-70, ECE/PayEquity/Hospital/Lunch cuts; <0 under SS1/SS2 wraparound)
conscript_sc = -0.85 * u03 - 0.75 * u25 - 0.55 * u26 - 0.65 * u24 - 0.45 * u09 + 0.50 * max(0.0, -u41) ...
             + 2.40 * max(0.0, -u78) - 1.35 * max(0.0, u71) - 0.85 * max(0.0, u78) - 0.45 * max(0.0, u75);
Conscript_Hr_Rx28 = conscript_sc * (0.45 + 1.45 * distress_Rx28) - 0.45 * d_chauff_R;

% Voluntary civic & nature stewardship impulses (Doc 1E C29, Tuakana C72, NIWA SHMAK/kaitiaki C31, CERF sinks C51, Cycleways C32)
d_civ_pol_R = (0.85 * u29 + 0.55 * max(0.0, u72) + 0.28 * u32 .* cyc_wt_R + 0.32 * max(0.0, u29) * max(0.0, u32) .* cyc_wt_R ...
             + 0.18 * u02) .* ones(R, 1);
d_nat_pol_R = (0.52 * u31 + 0.58 * u51 + 0.26 * u29 + 0.22 * u32 .* cyc_wt_R ...
             + 0.28 * max(0.0, u31) * max(0.0, u51)) .* [1.30; 1.15; 0.95; 0.80];

Tau_Oth_Rx28 = max(2.0, oth_str_Rx28 .* Avail_Rx28 + Conscript_Hr_Rx28);
Tau_Civ_Rx28 = max(0.3, civ_str_Rx28 .* Avail_Rx28 + d_civ_pol_R .* (1.0 - 0.30 * max(0.0, conscript_sc) * distress_Rx28));
Tau_Nat_Rx28 = max(0.2, nat_str_Rx28 .* Avail_Rx28 + d_nat_pol_R .* (1.0 - 0.30 * max(0.0, conscript_sc) * distress_Rx28));

% Enforce exact 168-hour physical budget conservation: Self absorbs residual slack (or suffers squeeze)
used_3       = Tau_Oth_Rx28 + Tau_Civ_Rx28 + Tau_Nat_Rx28;
scale_3      = min(1.0, (Avail_Rx28 - 2.5) ./ max(1e-6, used_3));
Tau_Oth_Rx28 = Tau_Oth_Rx28 .* scale_3;
Tau_Civ_Rx28 = Tau_Civ_Rx28 .* scale_3;
Tau_Nat_Rx28 = Tau_Nat_Rx28 .* scale_3;
Tau_Slf_Rx28 = Avail_Rx28 - (Tau_Oth_Rx28 + Tau_Civ_Rx28 + Tau_Nat_Rx28);

Tau_Raw_4xRx28 = zeros(4, R, 28);
Tau_Raw_4xRx28(1, :, :) = Tau_Oth_Rx28;
Tau_Raw_4xRx28(2, :, :) = Tau_Slf_Rx28;
Tau_Raw_4xRx28(3, :, :) = Tau_Civ_Rx28;
Tau_Raw_4xRx28(4, :, :) = Tau_Nat_Rx28;

% 4. Within-Time Joint-Production Operator J_tau(E_k) + Active-Commute Health Co-Benefit
jp = TL.Joint_Prod_Elast_7x1(:); % [J_oth_civ, J_self_oth, J_self_civ, J_self_nat, J_civ_oth, J_civ_nat, J_nat_civ]
eta_act_0 = TL.Active_Commute_Health_Yield;

Tilde_4xRx28 = zeros(4, R, 28);
J_tau_4x4xR  = zeros(4, 4, R);
Act_Health_Rx28 = zeros(R, 28);

for r = 1:R
    gg = g_green_R(r);
    Jr_mat = [1.0,    0.0, jp(1),       0.0; ...
              jp(2),  1.0, jp(3), jp(4)*gg; ...
              jp(5),  0.0,   1.0,     jp(6); ...
              0.0,    0.0, jp(7),       1.0];
    J_tau_4x4xR(:, :, r)   = Jr_mat;
    raw_r                  = reshape(Tau_Raw_4xRx28(:, r, :), [4, 28]);
    act_hlth_r             = (eta_act_0 * gg) * Act_Comm_Rx28(r, :);
    Act_Health_Rx28(r, :)  = act_hlth_r;
    eff_r                  = Jr_mat * raw_r;
    eff_r(2, :)            = eff_r(2, :) + act_hlth_r;
    Tilde_4xRx28(:, r, :)  = eff_r;
end

% 5. Thick vs Thin Burnout Tail Evaluation (Jensen's Inequality across 28 Strata)
Tilde_Self_Rx28 = squeeze_r_28(Tilde_4xRx28, 2);
tau_burn        = TL.Burnout_Floor_Self_HrWk + 4.20; % Includes baseline J_tau secondary restorative offset
sig_burn        = 1.25;

Burn_Prob_Rx28  = 1.0 ./ (1.0 + exp((Tilde_Self_Rx28 - tau_burn) / sig_burn));
Burn_Thick_R    = sum(Burn_Prob_Rx28 .* W_Rx28, 2);
Mean_Self_R     = sum(Tilde_Self_Rx28 .* W_Rx28, 2);
Burn_Thin_R     = 1.0 ./ (1.0 + exp((Mean_Self_R - tau_burn) / sig_burn));

TS = struct();
TS.Sleep_HrWk          = sleep_hr;
TS.Paid_Rx28           = Paid_Rx28;
TS.Tot_Comm_Rx28       = Tot_Comm_Rx28;
TS.Act_Comm_Rx28       = Act_Comm_Rx28;
TS.Dead_Comm_Rx28      = Dead_Comm_Rx28;
TS.Act_Health_Rx28     = Act_Health_Rx28;
TS.Conscript_Hr_Rx28   = Conscript_Hr_Rx28;
TS.Chauffeur_Rel_R     = d_chauff_R;
TS.Tau_Raw_4xRx28      = Tau_Raw_4xRx28;
TS.Tilde_Tau_4xRx28    = Tilde_4xRx28;
TS.J_tau_4x4xR         = J_tau_4x4xR;
TS.Burn_Thick_R        = Burn_Thick_R;
TS.Burn_Thin_R         = Burn_Thin_R;
TS.Jensen_Burn_Ratio_R = Burn_Thick_R ./ max(1e-6, Burn_Thin_R);
TS.Total_168_Check_Err = max(max(abs(sleep_hr + Paid_Rx28 + Tot_Comm_Rx28 + reshape(sum(Tau_Raw_4xRx28, 1), [R, 28]) - 168.0)));
end

function NS = eval_nature_submanifold(u_eff, r_tnat_R, en_T, en_NDC, E0_Rx4, DataSpec, SDGCat)
NL  = DataSpec.Nature_Ledger_Baseline;
IL  = DataSpec.Innovation_Ledger_Baseline;
c2p = SDGCat.Code_To_Pos;
uC  = @(cn) get_code_val(u_eff, c2p, cn);

u02 = uC(2);  u07 = uC(7);  u10 = uC(10); u11 = uC(11);
u23 = uC(23); u26 = uC(26); u27 = uC(27); u29 = uC(29); u30 = uC(30);
u31 = uC(31); u32 = uC(32); u33 = uC(33); u41 = uC(41); u51 = uC(51);
u73 = uC(73); u76 = uC(76); u77 = uC(77);

rur_tilt = [1.30; 1.12; 0.88; 0.76];
urb_tilt = [0.55; 0.78; 1.35; 1.42];
ndc_amp  = 1.0 + 0.18 * double(en_NDC);

% 1. Linear Biophysical Policy Impulses Across [biodiv, water, canopy, soil]
dE_bio_lin = (0.068 * u51 * ndc_amp + 0.046 * u31 + 0.022 * max(0.0, u73) + 0.020 * max(0.0, u76) ...
            + 0.012 * u29 - 0.014 * max(0.0, u07)) .* rur_tilt + 0.014 * u32 .* urb_tilt;

dE_wat_lin = (0.064 * u10 + 0.044 * u31 + 0.048 * u51 + 0.024 * u41 + 0.018 * max(0.0, u76) ...
            + 0.016 * max(0.0, u77)) .* [1.25; 1.15; 0.95; 0.85] + 0.022 * u32 .* urb_tilt;

dE_can_lin = 0.058 * u51 * ndc_amp .* rur_tilt + (0.038 * u32 + 0.030 * max(0.0, u73) ...
            + 0.024 * u29 + 0.016 * u31 - 0.018 * max(0.0, -u27)) .* urb_tilt;

dE_sol_lin = (0.052 * u51 * ndc_amp + 0.032 * max(0.0, u76) + 0.026 * u31 + 0.022 * u10 ...
            + 0.015 * u26) .* rur_tilt;

dE_Lin_Rx4 = [dE_bio_lin, dE_wat_lin, dE_can_lin, dE_sol_lin];
if u33 ~= 0
    if u33 > 0
        dE_Lin_Rx4 = dE_Lin_Rx4 - u33 * [0.008, 0.010, 0.004, 0.004];
    else
        q_ref33    = -u33;
        mar_syn_31 = 1.0 + 0.45 * max(0.0, u31);
        dE_Lin_Rx4 = dE_Lin_Rx4 + q_ref33 * mar_syn_31 * [0.014, 0.018, 0.006, 0.008];
    end
end

% 2. Within-Nature Topkis Supermodularity H_NN > 0 (Signed Directional Wedges)
%    (a) Trophic Corridor Percolation: Biosecurity/Pest Telemetry (C31) x Native Sinks/Land (C51, C73)
s_hab      = u51 + 0.45 * max(0.0, u73);
pair_perc  = max(0.0, u31) * max(0.0, s_hab) - max(0.0, -u31) * max(0.0, -s_hab);
w_perc_Rx4 = NL.Percolation_Topkis_Elast * pair_perc * ([0.095, 0.025, 0.065, 0.030] .* rur_tilt);

%    (b) Hydrological-Soil Storm Sponge: Municipal Water (C10) x Wetlands/Canopy/Cycleway Swales (C51, C32)
s_spng      = u51 + 0.45 * u32;
pair_hydro  = max(0.0, u10) * max(0.0, s_spng) - max(0.0, -u10) * max(0.0, -s_spng);
w_hydro_Rx4 = NL.Hydro_Soil_Topkis_Elast * pair_hydro * [0.020, 0.085, 0.035, 0.075];

dE_HNN_Rx4  = w_perc_Rx4 + w_hydro_Rx4;

% 3. Time -> Nature Tiakitanga Co-Production Multiplier H_TN (0 when Enable_Time == false or at SS0)
dE_HTN_Rx4 = zeros(size(E0_Rx4));
if en_T
    kaitiaki_kit_syn = 1.0 + 0.45 * max(0.0, u31); % NIWA SHMAK / Te Kuwaha citizen tools amplify volunteer hours
    tn_scale_R       = 0.085 * r_tnat_R .* kaitiaki_kit_syn;
    dE_HTN_Rx4       = tn_scale_R .* [1.15, 1.05, 1.20, 0.75];
end

E_Lin_Rx4  = min(0.98, max(0.05, E0_Rx4 + dE_Lin_Rx4));
E_True_Rx4 = min(0.98, max(0.05, E0_Rx4 + dE_Lin_Rx4 + dE_HNN_Rx4 + dE_HTN_Rx4));

% 4. Epistemic Telemetry Sensor Noise Sigma_obs & Sensor-Darkening Blindness (NIWA C31 < 0)
sig0         = IL.Telemetry_Obs_Noise_Base;
Sigma_Obs_R  = sig0 * exp(-0.55 * u31 - 0.15 * u02 - 0.18 * max(0.0, -u33)) * ones(DataSpec.N_reg, 1);
dark_mask_sc = min(0.65, 0.48 * max(0.0, -u31) + 0.12 * max(0.0, -u02));

dE_True_Rx4  = E_True_Rx4 - E0_Rx4;
% Darkened sensors fail to observe a fraction of ecological degradation, creating a false-green gap:
E_Rep_Rx4    = E0_Rx4 + dE_True_Rx4 .* (1.0 - dark_mask_sc * double(dE_True_Rx4 < 0));
Blind_Gap_Rx4= E_Rep_Rx4 - E_True_Rx4;

NS = struct();
NS.E0_Rx4        = E0_Rx4;
NS.E_Linear_Rx4  = E_Lin_Rx4;
NS.E_True_Rx4    = E_True_Rx4;
NS.E_Reported_Rx4= E_Rep_Rx4;
NS.dE_Lin_Rx4    = dE_Lin_Rx4;
NS.dE_HNN_Rx4    = dE_HNN_Rx4;
NS.dE_HTN_Rx4    = dE_HTN_Rx4;
NS.Blind_Gap_Rx4 = Blind_Gap_Rx4;
NS.Sigma_Obs_R   = Sigma_Obs_R;
NS.Sigma_Obs_0   = sig0;
end

function IS = eval_innov_submanifold(u_eff, P_st, P_0, W_Rx28, W_0x28, Time_St, TL_0, Nat_St, E0_Rx4, en_T, en_N, en_NDC, DataSpec, SDGCat)
R   = DataSpec.N_reg;
IL  = DataSpec.Innovation_Ledger_Baseline;
c2p = SDGCat.Code_To_Pos;
uC  = @(cn) get_code_val(u_eff, c2p, cn);

u04 = uC(4);  u07 = uC(7);  u08 = uC(8);  u10 = uC(10); u11 = uC(11);
u21 = uC(21); u22 = uC(22); u29 = uC(29); u30 = uC(30); u31 = uC(31);
u32 = uC(32); u33 = uC(33); u51 = uC(51); u71 = uC(71); u72 = uC(72); u74 = uC(74); u76 = uC(76);

I0_R       = IL.Idea_Flow_Base_4x1(:);
stem_pole  = [0.78; 0.88; 1.32; 1.24]; % Strongest CRI/university density in Large (Wellington/Chch/Dunedin) & Auckland

% 1. Institutional Discovery, Commercialization & Open Telemetry Pipeline Phi_pol (Asymmetric Lineage Hysteresis)
hyst_22 = 1.0 + 0.25 * double(u22 < 0);
hyst_31 = 1.0 + 0.30 * double(u31 < 0);

% Positive Topkis synergy across the 3 science pillars (Callaghan C21 x Marsden C22 x NIWA Telemetry C31),
% AND negative cross-partial when commercial tax breaks (C08) are paired with gutted public telemetry (C31 < 0):
sci_pos_syn  = 0.085 * (max(0.0, u21)*max(0.0, u22) + max(0.0, u22)*max(0.0, u31) + max(0.0, u21)*max(0.0, u31));
sci_neg_hole = -0.095 * (max(0.0, -u21)*max(0.0, -u22) + max(0.0, -u22)*max(0.0, -u31) + max(0.0, -u21)*max(0.0, -u31));
unbacked_exp = -0.065 * max(0.0, u08) * max(0.0, -u31) - 0.045 * max(0.0, u08) * max(0.0, -u22);

d_pol_R = (0.105 * u21 + 0.135 * hyst_22 * u22 + 0.145 * hyst_31 * u31 ...
         + sci_pos_syn + sci_neg_hole + unbacked_exp ...
         + 0.028 * u08 + 0.022 * u07 + 0.045 * u04) .* stem_pole ...
         + (0.115 * max(0.0, u76) + 0.055 * (0.5*max(0.0, u71) + 0.5*max(0.0, u72)) + 0.035 * max(0.0, u74));

Phi_Pol_R = max(0.35, 1.0 + d_pol_R);
if u33 ~= 0
    SecSpec_33  = Load_Sectoral_Exergy_Spec(DataSpec.Profile_ID);
    imp_sh_33   = SecSpec_33.SOE.Defence_Import_Share;
    dom_sh_33   = max(0.15, 1.0 - imp_sh_33);
    if u33 > 0
        unbacked_33 = 0.095 * u33 * (max(0.0, -u31) + 0.75 * max(0.0, -u22));
        d_def_R     = -(0.125 * imp_sh_33 * u33 + unbacked_33) .* stem_pole;
    else
        q_ref33     = -u33;
        dual_syn_33 = 0.085 * q_ref33 * (0.55 * max(0.0, u31) + 0.45 * max(0.0, 0.5*u21 + 0.5*u22));
        d_def_R     = ((0.090 + 0.095 * dom_sh_33) * q_ref33 + dual_syn_33) .* stem_pole;
    end
    Phi_Pol_R = max(0.28, Phi_Pol_R + d_def_R);
end

% 2. Hicks-Porter Cross-Domain Necessity Factor ("Necessity is the Mother of Invention" when Absorptive Capacity Exists)
need_drive = 0.055 * max(0.0, u51) * (1.0 + 0.25 * double(en_NDC)) + 0.040 * max(0.0, u11) ...
           + 0.032 * max(0.0, u10) + 0.025 * max(0.0, u30) + 0.025 * max(0.0, u32);
% Necessity sparks breakthroughs when discovery/telemetry (C22, C31) is intact, not when starved:
epist_cap  = max(0.25, 1.0 + 0.35 * u22 + 0.40 * u31 + 0.25 * max(0.0, u72));
Phi_Need_R = 1.0 + need_drive * epist_cap;

% 3. Mullainathan-Shafir Anti-Tunneling Bandwidth Gate B_slack [R x 28]
distress_mask = [1, 1, 0, 0,  1, 1, 0, 0,  0, 0, 0, 0,  0, 0, 0, 0,  0, 0, 0, 0,  0, 0, 0, 0,  0, 0, 0, 0] > 0;
tail_sh_cur_R = sum(W_Rx28(:, distress_mask), 2);
tail_sh_bas_R = sum(W_0x28(:, distress_mask), 2);
B_Asset_R     = max(0.75, 1.0 - 0.55 * (tail_sh_cur_R - tail_sh_bas_R));

if en_T
    slf_cur  = squeeze_r_28(Time_St.Tilde_Tau_4xRx28, 2);
    slf_bas  = squeeze_r_28(TL_0.Tilde_Tau_4xRx28,    2);
    civ_cur  = squeeze_r_28(Time_St.Tilde_Tau_4xRx28, 3);
    civ_bas  = squeeze_r_28(TL_0.Tilde_Tau_4xRx28,    3);
    bw_el    = IL.Anti_Tunneling_Bandwidth_Elast;
    B_Time_Rx28 = ((max(4.0, slf_cur) ./ max(4.0, slf_bas)) .^ bw_el) ...
               .* (1.0 + 0.14 * tanh(0.30 * (civ_cur - civ_bas)));
else
    B_Time_Rx28 = ones(R, 28);
end

% 4. "Walk in the Woods" + Weitzman Biomimetic Option Library Gate W_woods [R x 28]
if en_T
    nat_t_cur = squeeze_r_28(Time_St.Tilde_Tau_4xRx28, 4) + 0.35 * Time_St.Act_Comm_Rx28;
    nat_t_bas = squeeze_r_28(TL_0.Tilde_Tau_4xRx28,    4) + 0.35 * TL_0.Act_Comm_Rx28;
    r_walk_Rx28 = (nat_t_cur ./ max(0.4, nat_t_bas)) - 1.0;
else
    r_walk_Rx28 = zeros(R, 28);
end

if en_N
    bio_cur_R = 0.60 * Nat_St.E_True_Rx4(:, 1) + 0.40 * Nat_St.E_True_Rx4(:, 3);
    bio_bas_R = 0.60 * E0_Rx4(:, 1)            + 0.40 * E0_Rx4(:, 3);
    r_bio_R   = (bio_cur_R ./ max(0.1, bio_bas_R)) - 1.0;
else
    r_bio_R   = zeros(R, 1);
end

eta_w = IL.Nature_Walk_Insight_Elast;
eta_b = IL.Biomimetic_Library_Elast;

% Concave cognitive/biomimetic saturation (Celbis & Turkeli 2015 diminishing free-time patent returns):
r_walk_eff     = tanh(0.75 * r_walk_Rx28);
r_bio_eff      = tanh(0.85 * r_bio_R);
syn_3ring_Rx28 = 0.36 * max(0.0, r_walk_eff) .* max(0.0, r_bio_eff) ...
               - 0.28 * max(0.0, -r_walk_eff) .* max(0.0, -r_bio_eff);

W_Woods_Rx28 = max(0.50, (1.0 + eta_w * r_walk_eff) .* (1.0 + eta_b * r_bio_eff) .* (1.0 + syn_3ring_Rx28));

% Weight higher z/h strata with higher recombinant R&D incidence while keeping all strata active
[~, z_g]     = ndgrid(1:4, 1:7);
h_wt_1x28    = [0.45, 0.65, 0.85, 1.00, 1.20, 1.45, 1.80];
h_inc_1x28   = h_wt_1x28(reshape(z_g, [1, 28])) .^ 0.85;
W_Skill_Rx28 = (W_Rx28 .* h_inc_1x28) ./ sum(W_Rx28 .* h_inc_1x28, 2);
W_Sk0_Rx28   = (W_0x28 .* h_inc_1x28) ./ sum(W_0x28 .* h_inc_1x28, 2);

Micro_Mult_R = sum(W_Skill_Rx28 .* B_Time_Rx28 .* W_Woods_Rx28, 2) ./ max(1e-8, sum(W_Sk0_Rx28, 2));
Idea_Flow_R  = I0_R .* Phi_Pol_R .* Phi_Need_R .* B_Asset_R .* Micro_Mult_R;

rel_idea_tot = (sum(Idea_Flow_R) / sum(I0_R)) - 1.0;
GERD_Eff_Pct = max(0.55, IL.GERD_Base_PctGDP * (1.0 + 0.52 * rel_idea_tot));

IS = struct();
IS.I0_R         = I0_R;
IS.Idea_Flow_R  = Idea_Flow_R;
IS.Phi_Pol_R    = Phi_Pol_R;
IS.Phi_Need_R   = Phi_Need_R;
IS.B_Asset_R    = B_Asset_R;
IS.B_Time_mean_R= sum(W_Skill_Rx28 .* B_Time_Rx28, 2);
IS.W_Woods_mean_R= sum(W_Skill_Rx28 .* W_Woods_Rx28, 2);
IS.GERD_Base_Pct= IL.GERD_Base_PctGDP;
IS.GERD_Eff_Pct = GERD_Eff_Pct;
end

%% ========================================================================
%  TIER-2 CLOSED-LOOP VFI RESIDUAL SHIFTERS & MIRAGE / COUPLING PACKERS
%  ========================================================================
function Res = compute_tomography_vfi_residuals(St1, St0, en_T, en_N, en_I, u_eff, SDGCat)
R = size(St0.W_Rx28, 1);

% Ring 2 [Time -> Asset]: Burnout reduction & active-commute restoration lower working-age delta_hc
if en_T
    d_burn_R   = St1.Time.Burn_Thick_R - St0.Time.Burn_Thick_R;
    d_slf_R    = sum((squeeze_r_28(St1.Time.Tilde_Tau_4xRx28, 2) - squeeze_r_28(St0.Time.Tilde_Tau_4xRx28, 2)) .* St1.W_Rx28, 2);
    d_civ_R    = sum((squeeze_r_28(St1.Time.Tilde_Tau_4xRx28, 3) - squeeze_r_28(St0.Time.Tilde_Tau_4xRx28, 3)) .* St1.W_Rx28, 2);
    dhc_mult_R = max(0.78, min(1.25, 1.0 + 0.35 * d_burn_R - 0.0085 * d_slf_R));
    whanau_m_R = max(0.80, min(1.25, 1.0 - 0.25 * d_burn_R + 0.015 * St1.Time.Chauffeur_Rel_R));
    adol_m_R   = max(0.70, min(1.30, 1.0 - 0.085 * d_civ_R - 0.045 * St1.Time.Chauffeur_Rel_R));
else
    dhc_mult_R = ones(R, 1);
    whanau_m_R = ones(R, 1);
    adol_m_R   = ones(R, 1);
end

% Ring 3 [Nature -> Asset]: Wetland/canopy sponge lowers flood insurance/heat ebar & municipal stormwater rates
if en_N
    dE_Rx4      = St1.Nature.E_True_Rx4 - St0.Nature.E_True_Rx4;
    dE_comp_R   = dE_Rx4 * [0.20; 0.35; 0.25; 0.20];
    ebar_add_R  = -0.0065 * dE_comp_R;
    rates_add_R = -0.0032 * (0.55 * dE_Rx4(:, 2) + 0.45 * dE_Rx4(:, 4));
else
    ebar_add_R  = zeros(R, 1);
    rates_add_R = zeros(R, 1);
end

% Ring 4 [Innovation -> Asset]: Strip single-bill linear Z_h shifts already in C21/C22/C31/C76 by taking
% only the cross-ring bandwidth/woods/synergy residual + public-telemetry absorptive lift.
if en_I
    r_idea_R    = (St1.Innov.Idea_Flow_R ./ max(1e-6, St0.Innov.I0_R)) - 1.0;
    % Retain non-double-counted cross-ring & Topkis innovation lift (55% residual share):
    zh_mult_R   = max(0.80, min(1.30, 1.0 + 0.085 * r_idea_R));
    emig_shft   = -0.018 * mean(r_idea_R);
else
    zh_mult_R   = ones(R, 1);
    emig_shft   = 0.0;
end

Res = struct();
Res.Time_DeltaHC_Mult_4x1  = dhc_mult_R;
Res.Time_Whanau_Mult_4x1   = whanau_m_R;
Res.Time_Adol_Mult_4x1     = adol_m_R;
Res.Nature_Ebar_Add_4x1    = ebar_add_R;
Res.Nature_Rates_Add_4x1   = rates_add_R;
Res.Innov_Zh_Mult_4x1      = zh_mult_R;
Res.Innov_SkillEmig_Add    = emig_shft;
end

function ResM = mask_vfi_residuals(Res, on_T, on_N, on_I)
R    = numel(Res.Time_DeltaHC_Mult_4x1);
ResM = Res;
if ~on_T
    ResM.Time_DeltaHC_Mult_4x1 = ones(R, 1);
    ResM.Time_Whanau_Mult_4x1  = ones(R, 1);
    ResM.Time_Adol_Mult_4x1    = ones(R, 1);
end
if ~on_N
    ResM.Nature_Ebar_Add_4x1   = zeros(R, 1);
    ResM.Nature_Rates_Add_4x1  = zeros(R, 1);
end
if ~on_I
    ResM.Innov_Zh_Mult_4x1     = ones(R, 1);
    ResM.Innov_SkillEmig_Add   = 0.0;
end
end

function TR = pack_time_ring_summary(St1, St0, w_pop, en_T)
R = numel(w_pop);
raw0_R4 = zeros(R, 4); eff0_R4 = zeros(R, 4);
raw1_R4 = zeros(R, 4); eff1_R4 = zeros(R, 4);
for d = 1:4
    raw0_R4(:, d) = sum(squeeze_r_28(St0.Time.Tau_Raw_4xRx28,   d) .* St0.W_Rx28, 2);
    eff0_R4(:, d) = sum(squeeze_r_28(St0.Time.Tilde_Tau_4xRx28, d) .* St0.W_Rx28, 2);
    raw1_R4(:, d) = sum(squeeze_r_28(St1.Time.Tau_Raw_4xRx28,   d) .* St1.W_Rx28, 2);
    eff1_R4(:, d) = sum(squeeze_r_28(St1.Time.Tilde_Tau_4xRx28, d) .* St1.W_Rx28, 2);
end

TR = struct();
TR.Enabled                   = en_T;
TR.Domain_Names              = {'Others', 'Self', 'Civic', 'Nature'};
TR.Raw_Reg_Rx4_HrWk          = raw1_R4;
TR.Eff_Reg_Rx4_HrWk          = eff1_R4;
TR.Delta_Eff_Reg_Rx4_HrWk    = eff1_R4 - eff0_R4;
TR.Raw_Nat_1x4_HrWk          = (w_pop' * raw1_R4);
TR.Eff_Nat_1x4_HrWk          = (w_pop' * eff1_R4);
TR.Eff_Nat_Base_1x4_HrWk     = (w_pop' * eff0_R4);
TR.Delta_Eff_Nat_1x4_HrWk    = TR.Eff_Nat_1x4_HrWk - TR.Eff_Nat_Base_1x4_HrWk;
TR.Eff_Total_Nat_Base_HrWk   = sum(TR.Eff_Nat_Base_1x4_HrWk);
TR.Eff_Total_Nat_HrWk        = sum(TR.Eff_Nat_1x4_HrWk);
TR.Delta_Eff_Total_Nat_HrWk  = TR.Eff_Total_Nat_HrWk - TR.Eff_Total_Nat_Base_HrWk;
TR.Joint_Prod_Bonus_Nat_HrWk = TR.Eff_Total_Nat_HrWk - sum(TR.Raw_Nat_1x4_HrWk);
TR.Active_Commute_Nat_HrWk   = sum((sum(St1.Time.Act_Comm_Rx28 .* St1.W_Rx28, 2)) .* w_pop);
TR.Delta_Act_Comm_Nat_HrWk   = TR.Active_Commute_Nat_HrWk - sum((sum(St0.Time.Act_Comm_Rx28 .* St0.W_Rx28, 2)) .* w_pop);
TR.Dead_Commute_Nat_HrWk     = sum((sum(St1.Time.Dead_Comm_Rx28 .* St1.W_Rx28, 2)) .* w_pop);
TR.Delta_Dead_Comm_Nat_HrWk  = TR.Dead_Commute_Nat_HrWk - sum((sum(St0.Time.Dead_Comm_Rx28 .* St0.W_Rx28, 2)) .* w_pop);
TR.Chauffeur_Relief_Nat_HrWk = sum(St1.Time.Chauffeur_Rel_R .* w_pop);
TR.Burnout_Thick_Reg_R       = St1.Time.Burn_Thick_R;
TR.Burnout_Thin_Reg_R        = St1.Time.Burn_Thin_R;
TR.Burnout_Thick_Nat_Pct     = 100.0 * sum(St1.Time.Burn_Thick_R .* w_pop);
TR.Burnout_Thin_Nat_Pct      = 100.0 * sum(St1.Time.Burn_Thin_R  .* w_pop);
TR.Burnout_Thick_Base_Pct    = 100.0 * sum(St0.Time.Burn_Thick_R .* w_pop);
TR.Delta_Burnout_Thick_Pct   = TR.Burnout_Thick_Nat_Pct - TR.Burnout_Thick_Base_Pct;
TR.Total_168_Closure_Err     = St1.Time.Total_168_Check_Err;
end

function NR = pack_nature_ring_summary(St1, St0, w_pop, en_N, DataSpec)
wt_4 = [0.30; 0.30; 0.22; 0.18];
comp0_R = St0.Nature.E_True_Rx4 * wt_4;
comp1_R = St1.Nature.E_True_Rx4 * wt_4;
rep1_R  = St1.Nature.E_Reported_Rx4 * wt_4;

NR = struct();
NR.Enabled                   = en_N;
NR.Dimension_Names           = {'Biodiversity', 'Water_Sponge', 'Canopy_Shade', 'Soil_Carbon'};
NR.E_Base_Rx4                = St0.Nature.E_True_Rx4;
NR.E_True_Rx4                = St1.Nature.E_True_Rx4;
NR.E_Reported_Rx4            = St1.Nature.E_Reported_Rx4;
NR.Delta_E_True_Rx4          = St1.Nature.E_True_Rx4 - St0.Nature.E_True_Rx4;
NR.E_True_Nat_1x4            = (w_pop' * St1.Nature.E_True_Rx4);
NR.Delta_E_Nat_1x4           = (w_pop' * NR.Delta_E_True_Rx4);
NR.Composite_Nat_Base        = sum(comp0_R .* w_pop);
NR.Composite_Nat             = sum(comp1_R .* w_pop);
NR.Composite_Reported_Nat    = sum(rep1_R  .* w_pop);
NR.Delta_Composite_Nat       = NR.Composite_Nat - NR.Composite_Nat_Base;
NR.Within_Nature_HNN_Nat     = sum((St1.Nature.dE_HNN_Rx4 * wt_4) .* w_pop);
NR.Tiakitanga_HTN_Nat        = sum((St1.Nature.dE_HTN_Rx4 * wt_4) .* w_pop);
NR.Blindness_Gap_Nat         = NR.Composite_Reported_Nat - NR.Composite_Nat;
NR.Sigma_Obs_Nat             = sum(St1.Nature.Sigma_Obs_R .* w_pop);
NR.Sigma_Obs_Rel_Pct         = 100.0 * ((NR.Sigma_Obs_Nat / St0.Nature.Sigma_Obs_0) - 1.0);
NR.Water_Below_Swimmable_Reg = (St1.Nature.E_True_Rx4(:, 2) < DataSpec.Nature_Ledger_Baseline.Swimmable_Water_Floor);
end

function IR = pack_innov_ring_summary(St1, St0, w_pop, en_I, ~)
IR = struct();
IR.Enabled                   = en_I;
IR.Idea_Flow_Base_R          = St0.Innov.I0_R;
IR.Idea_Flow_R               = St1.Innov.Idea_Flow_R;
IR.Idea_Flow_Nat_Base        = sum(St0.Innov.I0_R        .* w_pop);
IR.Idea_Flow_Nat             = sum(St1.Innov.Idea_Flow_R .* w_pop);
IR.Delta_Idea_Flow_Nat       = IR.Idea_Flow_Nat - IR.Idea_Flow_Nat_Base;
IR.Rel_Idea_Flow_Pct         = 100.0 * (IR.Delta_Idea_Flow_Nat / max(1e-6, IR.Idea_Flow_Nat_Base));
IR.GERD_Base_PctGDP          = St1.Innov.GERD_Base_Pct;
IR.GERD_Eff_PctGDP           = St1.Innov.GERD_Eff_Pct;
IR.Bandwidth_Gate_Nat        = sum(St1.Innov.B_Time_mean_R  .* w_pop);
IR.Woods_Biomimetic_Gate_Nat = sum(St1.Innov.W_Woods_mean_R .* w_pop);
IR.Policy_Pipeline_Nat       = sum(St1.Innov.Phi_Pol_R      .* w_pop);
IR.Necessity_Drive_Nat       = sum(St1.Innov.Phi_Need_R     .* w_pop);
end

function C4 = build_4x4_coupling_matrix(A, T, N, I, St1, St0, en_T, en_N, en_I)
% Row = Source Ring [A, T, N, I], Col = Target Ring [A, T, N, I].
% Strictly collapses to leading/active principal submatrix when rings are disabled.
C4 = zeros(4, 4);
C4(1, 1) = A.PV25_AssetOnly_BCurr;
if en_T
    C4(1, 2) = -T.Delta_Dead_Comm_Nat_HrWk;
    C4(2, 1) = -10.0 * mean(St1.Time.Burn_Thick_R - St0.Time.Burn_Thick_R);
    C4(2, 2) = T.Delta_Eff_Total_Nat_HrWk;
end
if en_N
    C4(1, 3) = mean((St1.Nature.dE_Lin_Rx4) * [0.30; 0.30; 0.22; 0.18]);
    C4(3, 1) = -100.0 * mean(St1.Nature.E_True_Rx4(:, 2) - St0.Nature.E_True_Rx4(:, 2)) * (-0.15);
    C4(3, 3) = N.Delta_Composite_Nat;
end
if en_T && en_N
    C4(2, 3) = N.Tiakitanga_HTN_Nat;
    C4(3, 2) = mean(St1.g_green_R - 1.0);
end
if en_I
    C4(1, 4) = mean(St1.Innov.Phi_Pol_R - 1.0);
    C4(4, 1) = 0.085 * (I.Delta_Idea_Flow_Nat / max(1e-6, I.Idea_Flow_Nat_Base));
    C4(4, 4) = I.Delta_Idea_Flow_Nat;
    if en_T
        C4(2, 4) = I.Bandwidth_Gate_Nat - 1.0;
    end
    if en_N
        C4(3, 4) = I.Woods_Biomimetic_Gate_Nat - 1.0;
    end
end
end

function Mir = detect_cross_ring_mirages(A, T, N, I, en_T, en_N, en_I)
cash_nonneg = (A.OBEGAL_4Yr_BCurr >= -0.02);
Mir = struct();
Mir.Time_Strip_Mine_Mirage        = en_T && cash_nonneg && (T.Delta_Burnout_Thick_Pct > 0.35 || T.Delta_Eff_Nat_1x4_HrWk(2) < -0.25);
Mir.Ecological_Liquidation_Mirage = en_N && cash_nonneg && (N.Delta_Composite_Nat < -0.008);
Mir.Sensor_Darkening_Mirage       = en_N && (N.Sigma_Obs_Rel_Pct > 15.0) && (N.Blindness_Gap_Nat > 0.003);
Mir.Seed_Bank_Raid_Mirage         = en_I && cash_nonneg && (I.Rel_Idea_Flow_Pct < -4.0);
Mir.Any_CrossRing_Mirage          = Mir.Time_Strip_Mine_Mirage || Mir.Ecological_Liquidation_Mirage || ...
                                    Mir.Sensor_Darkening_Mirage || Mir.Seed_Bank_Raid_Mirage;
end

%% ========================================================================
%  PURE HELPERS
%  ========================================================================
function M_Rx28 = squeeze_r_28(Arr_4xRx28, d_idx)
R      = size(Arr_4xRx28, 2);
M_Rx28 = reshape(Arr_4xRx28(d_idx, :, :), [R, 28]);
end

function ob4 = compute_obegal_4yr_local(u_raw_col, SDGCat)
s_shk = SDGCat.Shock_Orient(:);
w_shk = max(0.0,  u_raw_col(:) .* s_shk);
w_con = max(0.0, -u_raw_col(:) .* s_shk);
ob4   = sum(w_shk .* SDGCat.Claimed_4Yr_BCurr     .* SDGCat.Fiscal_Mirage_Sign ...
          + w_con .* SDGCat.Claimed_Pos_4Yr_BCurr .* SDGCat.Mirage_Pos_Sign);
end

function S = dials_struct_from_vec(u_col, CIDs)
S = cell2struct(num2cell(u_col(:)'), CIDs(:)', 2);
end

function v = get_code_val(u_vec, c2p, cn)
if cn >= 1 && cn <= numel(c2p) && c2p(cn) > 0
    v = u_vec(c2p(cn));
else
    v = 0.0;
end
end

function s = ternary_str(cond, s_true, s_false)
if cond, s = s_true; else, s = s_false; end
end

function val = get_opt(S, fname, defval)
if isstruct(S) && isfield(S, fname) && ~isempty(S.(fname))
    val = S.(fname);
else
    val = defval;
end
end

function val = get_def(S, fname, defval)
if isstruct(S) && isfield(S, fname) && ~isempty(S.(fname))
    val = S.(fname);
else
    val = defval;
end
end

function akey = make_anchor_cache_key(Params, DataSpec, SDGCat, en_NDC)
nl = DataSpec.Nature_Ledger_Baseline;
tl = DataSpec.Time_Ledger_Baseline;
il = DataSpec.Innovation_Ledger_Baseline;
sig = sprintf('%s_dt%g_ndc%d_%s_tl%.6g_tk%.6g_yg%.6g_pw%.6g_ew%.6g_ts%.6g_gd%.6g', ...
    char(DataSpec.Profile_ID), double(Params.dt), double(en_NDC), char(SDGCat.Digest(1:min(12, end))), ...
    double(get_def(Params, 'tau_l', 0)), double(get_def(Params, 'tau_k', 0)), ...
    double(get_def(Params, 'YouthGrant', 0)), sum(double(Params.Pop_Weights_4(:))), ...
    sum(double(nl.E_Water_Base_4x1(:))), sum(double(tl.Tau_Self_Base_HrWk(:))), ...
    double(il.GERD_Base_PctGDP));
clean_s = regexprep(sig, '[^a-zA-Z0-9_]', '_');
if numel(clean_s) > 58
    % Compress tail via deterministic checksum so MATLAB/Octave field length <= 63
    tail_bytes = reshape(double(uint8(clean_s(45:end))), 1, []);
    idx_col    = reshape(1:numel(tail_bytes), [], 1);
    chk        = round(mod(tail_bytes * idx_col, 1000000007));
    clean_s    = sprintf('%s_%09.0f', clean_s(1:44), chk);
end
akey = ['A_', clean_s];
end
