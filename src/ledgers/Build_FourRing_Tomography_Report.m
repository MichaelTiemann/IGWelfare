function Rep = Build_FourRing_Tomography_Report(Params, BundleSpecs, Opts)
%% MULTI-BUNDLE 4-RING TOMOGRAPHY DASHBOARD, 4-STAGE WATERFALL & MIRAGE REPORTER
% File: src/ledgers/Build_FourRing_Tomography_Report.m
% Synthesizes native-unit Asset, Time, Nature, and Innovation ledgers across a
% portfolio of statutory and counterfactual policy bundles, generating:
%   1. T_FourRing_Native_Dashboard : Native-unit outcomes across all 4 rings
%   2. T_Tomography_4Stage_Waterfall: Closed-loop [A] -> [A,T] -> [A,T,N] -> [A,T,N,I]
%   3. T_CrossRing_Mirage_Audit    : Time-strip-mining, ecological, sensor-darkening,
%                                    and zero-cash seed-bank-raid mirage flags
%   4. T_Boolean_8Cube_Audit       : Exact modularity check across all 2^3 = 8 ring masks
%   5. Additionality_Synergies     : Within-Time (J_tau), Paneke Poneke x Clubs,
%                                    Within-Nature (H_NN), and 3-Ring Woods->Innov wedges.

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct());
elseif ~isfield(Params, 'dt') || ~isfield(Params, 'Pop_Weights_4')
    Params = Configure_Model_Params(Params);
end
if nargin < 3 || isempty(Opts)
    Opts = struct();
end

SDGCat = Load_SDG_Capability_Catalog(Params);
if nargin < 2 || isempty(BundleSpecs)
    BundleSpecs = default_tomography_bundles(SDGCat);
end

en_NDC = logical(get_opt(Opts, 'Enable_NDC', get_def(Params, 'Enable_NDC', false)));
nB     = size(BundleSpecs, 1);
codes  = BundleSpecs(:, 1);
labels = BundleSpecs(:, 3);

ob4_col      = zeros(nB, 1);
pv25_a_col   = zeros(nB, 1);
pv25_all_col = zeros(nB, 1);
dle20_col    = zeros(nB, 1);
d_eff_hr_col = zeros(nB, 1);
d_act_cm_col = zeros(nB, 1);
d_burn_col   = zeros(nB, 1);
d_nat_col    = zeros(nB, 1);
sig_obs_col  = zeros(nB, 1);
blind_col    = zeros(nB, 1);
d_inn_pct_col= zeros(nB, 1);
gerd_eff_col = zeros(nB, 1);

wf_s0 = zeros(nB, 1);
wf_s1 = zeros(nB, 1);
wf_s2 = zeros(nB, 1);
wf_s3 = zeros(nB, 1);

mir_time = zeros(nB, 1);
mir_ecol = zeros(nB, 1);
mir_sens = zeros(nB, 1);
mir_seed = zeros(nB, 1);

Bundles = struct();

% WAVE_T3C_REPORT_MULTIMASK_BATCH: Resolve Compose_Policy_Bundle & Surr_Base once per unique bundle
masks_wf = [false, false, false; ...
            true,  false, false; ...
            true,  true,  false; ...
            true,  true,  true];
fb_wf    = [false; true; true; true];

for b = 1:nB
    bc   = codes{b};
    bsp  = BundleSpecs{b, 2};

    % Stage 0 [A], Stage 1 [A,T], Stage 2 [A,T,N], Stage 3 [A,T,N,I] in single-pass batch:
    TWF = Project_FourRing_Tomography(Params, bsp, struct('Label', bc, 'Enable_NDC', en_NDC, ...
        'RingMasks_Kx3', masks_wf, 'FeedbackFlags_Kx1', fb_wf));
    T0 = TWF{1}; T1 = TWF{2}; T2 = TWF{3}; T3 = TWF{4};

    ob4_col(b)       = T3.Asset.OBEGAL_4Yr_BCurr;
    pv25_a_col(b)    = T0.Asset.PV25_AssetOnly_BCurr;
    pv25_all_col(b)  = T3.Asset.PV25_ClosedLoop_BCurr;
    dle20_col(b)     = T3.Asset.LifeExp20_Delta_Yrs;
    d_eff_hr_col(b)  = T3.Time.Delta_Eff_Total_Nat_HrWk;
    d_act_cm_col(b)  = T3.Time.Delta_Act_Comm_Nat_HrWk;
    d_burn_col(b)    = T3.Time.Delta_Burnout_Thick_Pct;
    d_nat_col(b)     = T3.Nature.Delta_Composite_Nat;
    sig_obs_col(b)   = T3.Nature.Sigma_Obs_Rel_Pct;
    blind_col(b)     = T3.Nature.Blindness_Gap_Nat;
    d_inn_pct_col(b) = T3.Innovation.Rel_Idea_Flow_Pct;
    gerd_eff_col(b)  = T3.Innovation.GERD_Eff_PctGDP;

    wf_s0(b) = T0.Asset.PV25_ClosedLoop_BCurr;
    wf_s1(b) = T1.Asset.PV25_ClosedLoop_BCurr;
    wf_s2(b) = T2.Asset.PV25_ClosedLoop_BCurr;
    wf_s3(b) = T3.Asset.PV25_ClosedLoop_BCurr;

    mir_time(b) = double(T3.Mirages.Time_Strip_Mine_Mirage);
    mir_ecol(b) = double(T3.Mirages.Ecological_Liquidation_Mirage);
    mir_sens(b) = double(T3.Mirages.Sensor_Darkening_Mirage);
    mir_seed(b) = double(T3.Mirages.Seed_Bank_Raid_Mirage);

    Bundles.(bc) = struct('Stage0_A', T0, 'Stage1_AT', T1, 'Stage2_ATN', T2, 'Stage3_ATNI', T3);
end

T_FourRing_Native_Dashboard = table( ...
    labels, ob4_col, pv25_a_col, pv25_all_col, dle20_col, ...
    d_eff_hr_col, d_act_cm_col, d_burn_col, ...
    d_nat_col, sig_obs_col, d_inn_pct_col, gerd_eff_col, ...
    'RowNames', codes, ...
    'VariableNames', {'Bundle_Description', 'OBEGAL_4Yr_BCurr', 'PV25_AssetOnly_BCurr', ...
    'PV25_4Ring_Closed_BCurr', 'BODE3_dLE20_Yrs', 'Delta_EffTime_HrWk', ...
    'Delta_ActCommute_HrWk', 'Delta_ThickBurnout_Pct', 'Delta_SEEA_Nature_Idx', ...
    'Sensor_Noise_Shift_Pct', 'Delta_Innov_Flow_Pct', 'Implied_GERD_PctGDP'});

T_Tomography_4Stage_Waterfall = table( ...
    labels, wf_s0, wf_s1, wf_s1 - wf_s0, wf_s2, wf_s2 - wf_s1, wf_s3, wf_s3 - wf_s2, wf_s3 - wf_s0, ...
    'RowNames', codes, ...
    'VariableNames', {'Bundle_Description', 'Stage0_A_PV25', 'Stage1_AT_PV25', 'Inc_Time_BCurr', ...
    'Stage2_ATN_PV25', 'Inc_Nature_BCurr', 'Stage3_ATNI_PV25', 'Inc_Innov_BCurr', 'Total_Schur_Lift_BCurr'});

T_CrossRing_Mirage_Audit = table( ...
    labels, ob4_col, mir_time, mir_ecol, mir_sens, mir_seed, blind_col, ...
    'RowNames', codes, ...
    'VariableNames', {'Bundle_Description', 'OBEGAL_4Yr_BCurr', 'Time_Strip_Mine_Mirage', ...
    'Ecol_Liquidation_Mirage', 'Sensor_Darkening_Mirage', 'Seed_Bank_Raid_Mirage', 'Unmonitored_Blind_Gap'});

% Evaluate all 2^3 = 8 boolean combinations on FocusBundle (default: SS2_Full_Stewardship)
foc_spec = get_opt(Opts, 'FocusBundleSpec', {'ss2_clean_base', '+c29', '+c31', '+c32', '+c51'});
T_Boolean_8Cube_Audit = eval_8cube_table(Params, foc_spec, en_NDC);

% Explicit Within-Ring & Cross-Ring Additionality Checks
Synergies = eval_key_synergies(Params, en_NDC);

Rep = struct();
Rep.Profile_ID                   = get_def(Params, 'Profile_ID', 'NZ_Dunedin1972');
Rep.Jurisdiction                 = SDGCat.Jurisdiction;
Rep.T_FourRing_Native_Dashboard  = T_FourRing_Native_Dashboard;
Rep.T_Tomography_4Stage_Waterfall = T_Tomography_4Stage_Waterfall;
Rep.T_CrossRing_Mirage_Audit     = T_CrossRing_Mirage_Audit;
Rep.T_Boolean_8Cube_Audit        = T_Boolean_8Cube_Audit;
Rep.Additionality_Synergies      = Synergies;
Rep.Bundles                      = Bundles;
end

function Specs = default_tomography_bundles(SDGCat)
% Construct exact 4-year OBEGAL cash-neutral mandate swap: -C31 (NIWA cut) + alpha * C08 (20% expensing)
c2p      = SDGCat.Code_To_Pos;
i31      = c2p(31);
i08      = c2p(8);
sav_c31  = SDGCat.Claimed_4Yr_BCurr(i31) * SDGCat.Fiscal_Mirage_Sign(i31);
cost_c08 = abs(SDGCat.Claimed_4Yr_BCurr(i08) * SDGCat.Fiscal_Mirage_Sign(i08));
alpha_08 = sav_c31 / max(1e-6, cost_c08);

u_swap       = zeros(SDGCat.M, 1);
u_swap(i31)  = -1.0;
u_swap(i08)  = +alpha_08;

Specs = { ...
    'NIWA_Cut_C31m',        'niwa_restructuring',                                   '1. NIWA Restructuring & Earth Telemetry Cut Alone (C31 = -1)'; ...
    'NIWA_ZeroCash_Swap',   u_swap,                                                 '2. Cash-Neutral Mandate Shift: Cut NIWA (-C31) to Fund Expensing (+C08)'; ...
    'NIWA_Open_C31p',       'niwa_restore',                                         '3. Open Earth Telemetry & Joint CRI-University Field Schools (C31 = +1)'; ...
    'Cycleway_Cut_C32m',    'cycleway_cuts',                                        '4. LGWM Dissolution & NLTP Walking/Cycling Freeze Alone (C32 = -1)'; ...
    'Paneke_Poneke_C32p',   'paneke_poneke',                                        '5. Paneke Poneke Protected Cycleways & Safe School Routes Alone (C32 = +1)'; ...
    'Cycleway_Clubs_Pair',  {'paneke_poneke', 'civic_commons_expansion_doc1e'},     '6. Paneke Poneke Cycleways (+) Doc 1E Joiner Passport Clubs (+C32 +C29)'; ...
    'Super70_Trap',         'solve_debt_first_super70',                             '7. Solve-Debt-First Super-70 Austerity Trap (Conscripted Whanau Time)'; ...
    'Coalition_2026',       'coalition_2026',                                       '8. Complete 2024-2026 Enacted Coalition Baseline (Incl. C31 & C32)'; ...
    'SS1_Compact',          'ss1_clean_base',                                       '9A. Constructive SS1 Generational Compact (C71..C76)'; ...
    'SS2_Compact',          'ss2_clean_base',                                       '9B. Constructive SS2 Generational Compact (C71..C78)'; ...
    'SS2_Full_Stewardship', {'ss2_clean_base', '+c29', '+c31', '+c32', '+c51'},     '10. Full 4-Ring Stewardship Compact (SS2 + Civic + NIWA + Cycleways + CERF)'};
end

function T8 = eval_8cube_table(Params, foc_spec, en_NDC)
masks = [ ...
    0, 0, 0; ...
    1, 0, 0; ...
    0, 1, 0; ...
    0, 0, 1; ...
    1, 1, 0; ...
    1, 0, 1; ...
    0, 1, 1; ...
    1, 1, 1];
nM   = size(masks, 1);
sigs = cell(nM, 1);
pv_v = zeros(nM, 1);
dt_v = zeros(nM, 1);
dn_v = zeros(nM, 1);
di_v = zeros(nM, 1);

TCube = Project_FourRing_Tomography(Params, foc_spec, struct('Enable_NDC', en_NDC, ...
    'RingMasks_Kx3', logical(masks), 'FeedbackFlags_Kx1', true(nM, 1)));
for m = 1:nM
    Tm      = TCube{m};
    sigs{m} = Tm.Ring_Signature;
    pv_v(m) = Tm.Asset.PV25_ClosedLoop_BCurr;
    dt_v(m) = Tm.Time.Delta_Eff_Total_Nat_HrWk;
    dn_v(m) = Tm.Nature.Delta_Composite_Nat;
    di_v(m) = Tm.Innovation.Rel_Idea_Flow_Pct;
end

T8 = table(sigs, masks(:,1), masks(:,2), masks(:,3), pv_v, dt_v, dn_v, di_v, ...
    'VariableNames', {'Ring_Signature', 'Enable_Time', 'Enable_Nature', 'Enable_Innov', ...
    'ClosedLoop_PV25_BCurr', 'Delta_EffTime_HrWk', 'Delta_Nature_Idx', 'Delta_Innov_Pct'});
end

function Syn = eval_key_synergies(Params, en_NDC)
o_all = struct('Enable_Time', true, 'Enable_Nature', true, 'Enable_Innovation', true, ...
               'Enable_NDC', en_NDC, 'Enable_Tomography_Feedback', true);

% 1. Paneke Poneke (+C32) x Joiner Passport Clubs (+C29) Time & PV25 Synergy
T_c32  = Project_FourRing_Tomography(Params, '+c32', o_all);
T_c29  = Project_FourRing_Tomography(Params, '+c29', o_all);
T_pair = Project_FourRing_Tomography(Params, {'+c32', '+c29'}, o_all);

% 2. NIWA Telemetry (+C31) x CERF/Native Sinks (+C51) Within-Nature Percolation Synergy
T_c31  = Project_FourRing_Tomography(Params, '+c31', o_all);
T_c51  = Project_FourRing_Tomography(Params, '+c51', o_all);
T_natp = Project_FourRing_Tomography(Params, {'+c31', '+c51'}, o_all);

% 3. 3-Ring Supermodularity on Full Stewardship: [A,T,N,I] vs [A,T,I] + [A,N,I] - [A,I]
full_sp  = {'ss2_clean_base', '+c29', '+c31', '+c32', '+c51'};
masks_3r = [false, false, true; ...
            true,  false, true; ...
            false, true,  true; ...
            true,  true,  true];
T3R      = Project_FourRing_Tomography(Params, full_sp, struct('Enable_NDC', en_NDC, ...
               'RingMasks_Kx3', masks_3r, 'FeedbackFlags_Kx1', false(4, 1)));
T_AI = T3R{1}; T_ATI = T3R{2}; T_ANI = T3R{3}; T_ATNI = T3R{4};

Syn = struct();
Syn.Cycleway_x_Clubs_EffTime_Wedge_HrWk = T_pair.Time.Delta_Eff_Total_Nat_HrWk - (T_c32.Time.Delta_Eff_Total_Nat_HrWk + T_c29.Time.Delta_Eff_Total_Nat_HrWk);
Syn.Cycleway_x_Clubs_PV25_Wedge_BCurr   = T_pair.Asset.PV25_ClosedLoop_BCurr   - (T_c32.Asset.PV25_ClosedLoop_BCurr   + T_c29.Asset.PV25_ClosedLoop_BCurr);
Syn.NIWA_x_CERF_Nature_Wedge_Idx        = T_natp.Nature.Delta_Composite_Nat    - (T_c31.Nature.Delta_Composite_Nat    + T_c51.Nature.Delta_Composite_Nat);
Syn.ThreeRing_TimeNature_Innov_Wedge_Pct= T_ATNI.Innovation.Rel_Idea_Flow_Pct  - (T_ATI.Innovation.Rel_Idea_Flow_Pct  + T_ANI.Innovation.Rel_Idea_Flow_Pct - T_AI.Innovation.Rel_Idea_Flow_Pct);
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
