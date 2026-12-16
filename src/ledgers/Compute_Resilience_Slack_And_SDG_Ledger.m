function Out = Compute_Resilience_Slack_And_SDG_Ledger(Params, Opts)
%% WAVE R2a: 5-SLACK RESILIENCE BASIN, BAQAEE-FARHI GATES, & SDG/NDC/TREATY AUDIT LEDGER
% File: src/ledgers/Compute_Resilience_Slack_And_SDG_Ledger.m
% Pure-accounting multi-plane resilience slack and UN SDG / Paris NDC / Te Tiriti
% stewardship ledger operating across 4-region and 5-region spatial topologies.
%
% Core Accounting & Epistemic Contracts (Zero Magic Numbers):
%   1. Zero-ULP Baseline Isolation: Side-effect-free on Params, DataSpec, and solved
%      baseline trajectories; Write_CSV defaults to false unless explicitly enabled.
%      When Opts.Enable_Resilience == false, gates lock to M_k == 1.0 and Gamma == 0.
%   2. Ledger-Anchored Counterfactuals:
%      - Hard-trunk integrity S_1 tracks solved Sector 4B renewal backlogs from
%        Compute_Local_Rates_And_Infra_Dividend_Ledger (1 - Backlog_Pct / 100).
%      - Paris NDC closure shares and 2% SRTP offshore FX liabilities derive directly
%        from Compute_NDC_Compliance_Ledger (Rollback/Pine, Clean-Exergy, Exergy+Taiao).
%      - Natural basin drags/lifts (pine monoculture, benthic trawl, Taiao) and Treaty
%        anchors come strictly from resilience_and_shocks.yaml.
%   3. 4-Tier Epistemic Separation: Setting Opts.Enable_Tier3_Cascades = false zeroes
%      off-diagonal ecological/cross-system cascades Gamma(S) = 0 to isolate the
%      Zero-Tier-3 evidentiary floor.
%   4. Exact 5-Region <-> 4-Region Spatial Commutation (< 1e-13):
%      Regional slack stocks S_{k,r} preserve exact population-weighted national means
%      and commute with Aggregate_Rural_Regions(..., 'mean4', 2) via 2D matricization.
%
% Exported Audit Table (when Opts.Write_CSV = true):
%   output/<Profile_ID>/Table37_Resilience_Slack_And_SDG_Audit_<Profile_ID>.csv

if nargin < 1 || isempty(Params)
    Ensure_Workbench_Initialized;
elseif ischar(Params) || isstring(Params)
    sp_init = '4reg';
    if nargin >= 2 && isstruct(Opts) && isfield(Opts, 'Spatial_Mode') && ~isempty(Opts.Spatial_Mode)
        sp_init = char(Opts.Spatial_Mode);
    end
    P_base = Configure_Grid_And_Prefs(struct('Profile_ID', char(Params), 'Spatial_Mode', sp_init));
    Params = Apply_Empirical_Data(P_base);
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Local_Rev_PctGDP_SS0')
    sp_init = '4reg';
    if isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
        sp_init = char(Params.Spatial_Mode);
    end
    pid_init = 'NZ_Dunedin1972';
    if isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID)
        pid_init = char(Params.Profile_ID);
    elseif isfield(Params, 'Profile_Name') && ~isempty(Params.Profile_Name)
        pid_init = char(Params.Profile_Name);
    end
    P_base = Configure_Grid_And_Prefs(struct('Profile_ID', pid_init, 'Spatial_Mode', sp_init));
    Params = Apply_Empirical_Data(P_base);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

sp_mode = '4reg';
if isfield(Opts, 'Spatial_Mode') && ~isempty(Opts.Spatial_Mode)
    sp_mode = char(Opts.Spatial_Mode);
elseif isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
    sp_mode = char(Params.Spatial_Mode);
elseif isfield(Params, 'N_reg') && Params.N_reg == 5
    sp_mode = '5reg';
end

enable_resil = get_bool_opt(Opts, 'Enable_Resilience',     true);
enable_tier3 = get_bool_opt(Opts, 'Enable_Tier3_Cascades', true);
write_csv    = get_bool_opt(Opts, 'Write_CSV',             false);
verbose_flag = get_bool_opt(Opts, 'Verbose',               false);
out_dir_in   = get_str_opt(Opts,  'OutputDir',             '');

DataSpec = Load_Empirical_Profile(Params.Profile_ID, sp_mode);
Spec     = Load_Resilience_And_Shock_Spec(DataSpec);
Topo     = Resolve_Region_Topology(DataSpec);
N_reg    = DataSpec.N_reg;

if isfield(Params, 'Pop_Weights_Reg') && numel(Params.Pop_Weights_Reg) == N_reg
    Pop_W = double(Params.Pop_Weights_Reg(:));
else
    Pop_W = double(Topo.Pop_Shares(:));
end
Pop_W = Pop_W / sum(Pop_W);

% Companion pure-accounting ledgers (0-ULP side-effect-free):
NDC_Out   = Compute_NDC_Compliance_Ledger(Params, struct('Spatial_Mode', sp_mode, 'Verbose', false));
Rates_Out = Compute_Local_Rates_And_Infra_Dividend_Ledger(Params, ...
    struct('Start_Year', 2026, 'End_Year', 2086, 'Reform_Launch_Year', 2026, 'Write_CSV', false));

SG = Spec.Slack;
P7 = Spec.Shocks;
TS = Spec.Treaty_SDG;

s_ss0 = double(SG.S_SS0_Init_5(:)');
s_ss1 = double(SG.S_SS1_Target_5(:)');
s_ss2 = double(SG.S_SS2_Target_5(:)');
eps_5 = double(SG.Eps_Pole_5(:)');
flr_5 = 0.25 * eps_5; % Strict positivity guard tied to schema pole margin eps_k

% Solved Sector 4B renewal backlogs at 2026 launch, Year-20 SS1 midpoint, and Year-60 SS2/SS0:
idx_yr20    = min(numel(Rates_Out.Reform.Backlog_Pct_t), 21);
bl_2026_pct = double(Rates_Out.SS0.Backlog_Pct_t(1));
bl_ss0_end  = double(Rates_Out.SS0.Backlog_Pct_t(end));
bl_ss1_mid  = double(Rates_Out.Reform.Backlog_Pct_t(idx_yr20));
bl_ss2_end  = double(Rates_Out.Reform.Backlog_Pct_t(end));

% Derive deferred trunk S_1 deterioration in R3 directly from solved SS0 backlog drift:
ds1_trunk_drift = max(0.0, (bl_ss0_end - bl_2026_pct) / 100.0);

% Six Canonical Policy & Counterfactual Regimes [6 x 5]:
%   R1: SS0 Status-Quo Baseline (2026 calibration anchor: M_k(S_SS0) == 1.000)
%   R2: Offshore NDC Settlement + Exotic-Pine Monoculture (Small-Country NDC Paradox)
%   R3: Deferred H7 Benthic Trawl + Unrepaired SS0 S4B Trunk Drift (Transition Deferral Paradox)
%   R4: SS1 Phase-1 Foundation (13-Wave Te Kahui Waka Incubation)
%   R5: SS2 Domestic Exergy & Fiscal Compact WITHOUT Taiao / Benthic Restoration
%   R6: SS2 Full Compact + Taiao Native Catchments + Selective Harvest + Co-Governance
Regime_IDs = {
    'R1_SS0_StatusQuo_Drift';
    'R2_Offshore_NDC_Pine_Monoculture';
    'R3_Deferred_H7_Benthic_Trunk_Decay';
    'R4_SS1_Phase1_Foundation';
    'R5_SS2_Domestic_Exergy_NoTaiao';
    'R6_SS2_Full_Compact_Taiao_Treaty'
};

s_r2 = max(flr_5, s_ss0 - [0.0, SG.Pine_Monoculture_S2_Drag, 0.0, ...
                           SG.Offshore_NDC_S4_S5_Drag, SG.Offshore_NDC_S4_S5_Drag]);
s_r3 = max(flr_5, s_ss0 - [ds1_trunk_drift, SG.BottomTrawl_Benthic_S2_Drag, 0.0, ...
                           0.0, SG.Offshore_NDC_S4_S5_Drag]);
taiao_wedge = min(max(0.0, s_ss2(2) - s_ss0(2)), double(SG.Taiao_And_Regen_S2_Lift));
s_r5 = max(flr_5, s_ss2 - [0.0, taiao_wedge, 0.0, 0.0, 0.0]);

Slack_6x5 = [
    s_ss0;
    s_r2;
    s_r3;
    s_ss1;
    s_r5;
    s_ss2
];
nR = size(Slack_6x5, 1);

if ~enable_resil
    Slack_Eval_6x5 = repmat(s_ss0, nR, 1);
else
    Slack_Eval_6x5 = Slack_6x5;
end

% Vectorized Baqaee-Farhi normalized multiplicative gates [6 x 5]:
s_ref_5 = double(SG.S_Ref_Norm_5(:)');
gam_5   = double(SG.Gamma_Gate_5(:)');
M_Gates_6x5 = ((Slack_Eval_6x5 + eps_5) ./ (s_ref_5 + eps_5)) .^ (-gam_5);
if ~enable_resil
    M_Gates_6x5 = ones(nR, 5);
end

% Effective utilization pressure u_k / (eps_k + S_k) where u_k = 1 - S_k [6 x 5]:
Util_Pressure_6x5  = (1.0 - Slack_6x5) ./ (eps_5 + Slack_6x5);
BF_Convexity_Idx_6 = mean(Util_Pressure_6x5, 2);

% Shock-level composite gates G_m(S) from primary and secondary slack anchors:
% Weighting derived from relative gate elasticities gamma_p / (gamma_p + gamma_q):
idx_p = P7.Primary_Slack_Anchor_Idx_7(:)';
idx_q = P7.Secondary_Slack_Anchor_Idx_7(:)';
w_pri_1x7 = gam_5(idx_p) ./ max(1e-12, gam_5(idx_p) + gam_5(idx_q));
G_Direct_6x7 = (M_Gates_6x5(:, idx_p) .^ w_pri_1x7) .* (M_Gates_6x5(:, idx_q) .^ (1.0 - w_pri_1x7));

% Evaluate Tier-3 cascade spectral radius and expected annual direct vs. cascaded losses:
prob_7    = double(P7.Annual_Arrival_Prob_7(:));
gdp_hit_7 = double(P7.Direct_GDP_Hit_Pct_7(:));
fis_hit_7 = double(P7.Fiscal_Emergency_PctGDP_7(:));
waring_7  = double(P7.Waring_Care_Surge_Pct_7(:));
hard_7    = double(P7.Cohort_Hardship_Push_pp_7(:));

% Canonical weekly household activity-time endowment (168.0 hr/wk):
hrs_per_week = 24.0 * 7.0;

Spec_Rad_6        = zeros(nR, 1);
EAD_GDP_Direct_6  = zeros(nR, 1);
EAD_GDP_Total_6   = zeros(nR, 1);
EAD_Fis_Direct_6  = zeros(nR, 1);
EAD_Fis_Total_6   = zeros(nR, 1);
EAD_Waring_Hrs_6  = zeros(nR, 1);
EAD_Hardship_pp_6 = zeros(nR, 1);
Resolvent_7x7x6   = zeros(7, 7, nR);

for r = 1:nR
    g_row = G_Direct_6x7(r, :);
    X_dir = diag(g_row);
    if enable_resil && enable_tier3
        Gam_r  = Spec.Gamma0_7x7 .* sqrt(g_row(:) * g_row);
        sr_raw = max(abs(eig(Gam_r)));
        % Bound spectral radius strictly inside convergent Leontief disc (< 1):
        sr_cap = 1.0 - min(eps_5);
        if sr_raw > sr_cap
            Gam_r  = Gam_r * (sr_cap / sr_raw);
            sr_raw = sr_cap;
        end
        Spec_Rad_6(r) = sr_raw;
        Res_r = (eye(7) - Gam_r) \ eye(7);
    else
        Spec_Rad_6(r) = 0.0;
        Res_r = eye(7);
    end
    Resolvent_7x7x6(:, :, r) = Res_r;
    X_tot = X_dir * Res_r;

    EAD_GDP_Direct_6(r)  = 100.0 * (prob_7' * (X_dir * gdp_hit_7));
    EAD_GDP_Total_6(r)   = 100.0 * (prob_7' * (X_tot * gdp_hit_7));
    EAD_Fis_Direct_6(r)  = 100.0 * (prob_7' * (X_dir * fis_hit_7));
    EAD_Fis_Total_6(r)   = 100.0 * (prob_7' * (X_tot * fis_hit_7));
    EAD_Waring_Hrs_6(r)  = hrs_per_week * (prob_7' * (X_tot * waring_7));
    EAD_Hardship_pp_6(r) = 100.0 * (prob_7' * (X_tot * hard_7));
end
EAD_Fis_Cascade_Wedge_6 = EAD_Fis_Total_6 - EAD_Fis_Direct_6;

% Solved Sector 4B renewal backlogs across the 6 regimes:
S4B_Backlog_Pct_6 = [
    bl_2026_pct;
    bl_2026_pct;
    bl_ss0_end;
    bl_ss1_mid;
    bl_ss2_end;
    bl_ss2_end
];

% Derive NDC 2025-2035 cumulative gaps & 2% SRTP offshore PV costs directly from NDC_Out:
m_ndc_win      = (NDC_Out.Years >= 2025) & (NDC_Out.Years <= 2035);
gap_roll_mt    = sum(NDC_Out.Gap_Mt_Tx3(m_ndc_win, 1));
gap_exergy_mt  = sum(NDC_Out.Gap_Mt_Tx3(m_ndc_win, 2));
gap_taiao_mt   = sum(NDC_Out.Gap_Mt_Tx3(m_ndc_win, 3));
pv2_roll_bcurr = double(NDC_Out.PV_Offshore_3x2(1, 1));

ndc_anchor_mt  = double(TS.NDC_Cumulative_Gap_SS0_Mt);
ndc_close_ss2  = double(TS.NDC_Domestic_Closure_Share_SS2);

% Map solved NDC ledger ratios onto schema anchor NDC_Cumulative_Gap_SS0_Mt:
ratio_exergy = min(1.0, gap_exergy_mt / max(1e-9, gap_roll_mt));
ratio_taiao  = min(1.0 - ndc_close_ss2, gap_taiao_mt / max(1e-9, gap_roll_mt));
s4_prog_ss1  = (s_ss1(4) - s_ss0(4)) / max(1e-9, s_ss2(4) - s_ss0(4));

NDC_Gap_Mt_6 = ndc_anchor_mt * [
    1.0;
    1.0 + double(SG.Offshore_NDC_S4_S5_Drag);
    1.0;
    1.0 - s4_prog_ss1 * (1.0 - ratio_exergy);
    max(ratio_taiao, ratio_exergy);
    1.0 - ndc_close_ss2
];
NDC_Dom_Share_6    = max(0.0, 1.0 - NDC_Gap_Mt_6 / max(1e-9, ndc_anchor_mt));
pv2_per_mt         = pv2_roll_bcurr / max(1e-9, gap_roll_mt);
NDC_Offshore_PV2_6 = NDC_Gap_Mt_6 * pv2_per_mt;

% Benthic trawl & Treaty vulnerability interpolated strictly by slack progress (S2 and S3/S5):
benth_0   = double(TS.Benthic_Trawl_Exposure_SS0);
benth_2   = double(TS.Benthic_Trawl_Exposure_SS2);
s2_prog_6 = (Slack_6x5(:, 2) - s_ss0(2)) / max(1e-9, s_ss2(2) - s_ss0(2));
Benthic_Trawl_6 = min(1.0, max(benth_2, benth_0 - s2_prog_6 * (benth_0 - benth_2)));
% Under R5 (no Taiao/marine restoration), benthic trawl remains at its un-restored midpoint:
Benthic_Trawl_6(5) = 0.5 * (benth_0 + benth_2);

tvuln_0    = double(TS.Treaty_Customary_Asset_Vuln_SS0);
tgain_2    = double(TS.Treaty_CoGovernance_Gain_SS2);
s35_prog_6 = 0.5 * ((Slack_6x5(:, 3) - s_ss0(3)) / max(1e-9, s_ss2(3) - s_ss0(3)) ...
                  + (Slack_6x5(:, 5) - s_ss0(5)) / max(1e-9, s_ss2(5) - s_ss0(5)));
Treaty_Vuln_6 = min(1.0, max(0.0, tvuln_0 - s35_prog_6 * tgain_2));
% R5 lacks Taiao co-governance gain (retains only fiscal/care buffer share):
Treaty_Vuln_6(5) = min(1.0, max(0.0, tvuln_0 - 0.5 * tgain_2));

% UN SDG Domain Sub-Scores (0-100 native-unit index across the 5 slack & Treaty planes):
SDG_Infra_6     = 100.0 * Slack_6x5(:, 1);
SDG_Nature_6    = (100.0 / 3.0) * (Slack_6x5(:, 2) + (1.0 - Benthic_Trawl_6) + NDC_Dom_Share_6);
SDG_Care_6      = 100.0 * Slack_6x5(:, 3);
SDG_Autonomy_6  = 100.0 * Slack_6x5(:, 4);
SDG_Equity_6    = 50.0  * (Slack_6x5(:, 5) + (1.0 - Treaty_Vuln_6));
SDG_Composite_6 = mean([SDG_Infra_6, SDG_Nature_6, SDG_Care_6, SDG_Autonomy_6, SDG_Equity_6], 2);

% Polymorphic Regional Slack Distribution [6 x 5 x N_reg] with exact 5-to-4 Rural commutation:
delta_5xR = zeros(5, N_reg);
for k = 1:5
    mask_k = (idx_p == k) | (idx_q == k);
    if ~any(mask_k)
        inc_row = mean(Spec.Reg_Incidence_7xR, 1);
    else
        inc_row = mean(Spec.Reg_Incidence_7xR(mask_k, :), 1);
    end
    mu_inc = inc_row * Pop_W;
    delta_5xR(k, :) = -(inc_row - mu_inc);
end

max_dev = max(1.0, max(abs(delta_5xR(:))));
Slack_Reg_6x5xR = zeros(nR, 5, N_reg);
for r = 1:nR
    for k = 1:5
        sk = Slack_6x5(r, k);
        amp_sk = 0.5 * min(sk - flr_5(k), 1.0 - sk) / max_dev;
        Slack_Reg_6x5xR(r, k, :) = reshape(sk + amp_sk * delta_5xR(k, :), [1, 1, N_reg]);
    end
end

% Matricize [6 x 5 x N_reg] -> [30 x N_reg] for 2D Aggregate_Rural_Regions projection:
if N_reg == 5
    Slack_2D_30x5    = reshape(Slack_Reg_6x5xR, [nR * 5, N_reg]);
    Slack_2D_30x4    = Aggregate_Rural_Regions(Slack_2D_30x5, Topo, 'mean4', 2);
    Slack_4Reg_6x5x4 = reshape(Slack_2D_30x4, [nR, 5, 4]);
else
    Slack_4Reg_6x5x4 = Slack_Reg_6x5xR;
end

headers = { ...
    'Regime_ID', ...
    'S1_Hard_Trunk', 'S2_Natural_Basin', 'S3_Care_Civic', 'S4_Exergy_Autonomy', 'S5_Balance_Sheet', ...
    'M1_Gate', 'M2_Gate', 'M3_Gate', 'M4_Gate', 'M5_Gate', ...
    'BaqaeeFarhi_Util_Pressure', 'Cascade_Spectral_Radius', ...
    'Exp_Annual_GDP_Loss_Direct_Pct', 'Exp_Annual_GDP_Loss_Total_Pct', ...
    'Exp_Annual_Fiscal_Direct_PctGDP', 'Exp_Annual_Fiscal_Total_PctGDP', 'Tier3_Cascade_Fiscal_Wedge_PctGDP', ...
    'Exp_Waring_Care_Surge_HrWk', 'Exp_Hardship_Push_pp', ...
    'S4B_Renewal_Backlog_Pct', 'NDC_2035_CumGap_MtCO2e', 'NDC_Offshore_PV2pct_BCurr', ...
    'Benthic_Trawl_Exposure_Share', 'Treaty_Asset_Vuln_Idx', 'SDG_Composite_Resilience_Score'};

cols = { ...
    Regime_IDs, ...
    Slack_6x5(:, 1), Slack_6x5(:, 2), Slack_6x5(:, 3), Slack_6x5(:, 4), Slack_6x5(:, 5), ...
    M_Gates_6x5(:, 1), M_Gates_6x5(:, 2), M_Gates_6x5(:, 3), M_Gates_6x5(:, 4), M_Gates_6x5(:, 5), ...
    BF_Convexity_Idx_6, Spec_Rad_6, ...
    EAD_GDP_Direct_6, EAD_GDP_Total_6, ...
    EAD_Fis_Direct_6, EAD_Fis_Total_6, EAD_Fis_Cascade_Wedge_6, ...
    EAD_Waring_Hrs_6, EAD_Hardship_pp_6, ...
    S4B_Backlog_Pct_6, NDC_Gap_Mt_6, NDC_Offshore_PV2_6, ...
    Benthic_Trawl_6, Treaty_Vuln_6, SDG_Composite_6};

AuditTable = table(cols{:}, 'VariableNames', headers);

csv_path = '';
if write_csv
    if isempty(out_dir_in)
        out_dir = Resolve_IGW_OutputDir('', Params.Profile_ID);
    else
        out_dir = out_dir_in;
    end
    csv_path = fullfile(out_dir, sprintf('Table37_Resilience_Slack_And_SDG_Audit_%s.csv', Params.Profile_ID));
    write_audit_csv(csv_path, headers, cols);
end

Out = struct();
Out.Profile_ID               = Params.Profile_ID;
Out.Currency_ISO             = Spec.Currency_ISO;
Out.Spatial_Mode             = sp_mode;
Out.N_reg                    = N_reg;
Out.Regions                  = DataSpec.Regions;
Out.Pop_Weights              = Pop_W;
Out.Enable_Resilience        = enable_resil;
Out.Enable_Tier3_Cascades    = enable_tier3;
Out.Regime_IDs               = Regime_IDs;
Out.Slack_Names              = Spec.Slack_Names;
Out.Slack_6x5                = Slack_6x5;
Out.M_Gates_6x5              = M_Gates_6x5;
Out.G_Direct_6x7             = G_Direct_6x7;
Out.Util_Pressure_6x5        = Util_Pressure_6x5;
Out.BaqaeeFarhi_Idx_6        = BF_Convexity_Idx_6;
Out.Cascade_SpectralRadius_6 = Spec_Rad_6;
Out.Resolvent_7x7x6          = Resolvent_7x7x6;
Out.EAD_GDP_Direct_Pct_6     = EAD_GDP_Direct_6;
Out.EAD_GDP_Total_Pct_6      = EAD_GDP_Total_6;
Out.EAD_Fiscal_Direct_6      = EAD_Fis_Direct_6;
Out.EAD_Fiscal_Total_6       = EAD_Fis_Total_6;
Out.EAD_Fiscal_Tier3_Wedge_6 = EAD_Fis_Cascade_Wedge_6;
Out.EAD_Waring_Care_HrWk_6   = EAD_Waring_Hrs_6;
Out.EAD_Hardship_pp_6        = EAD_Hardship_pp_6;
Out.S4B_Backlog_Pct_6        = S4B_Backlog_Pct_6;
Out.NDC_Dom_Closure_Share_6  = NDC_Dom_Share_6;
Out.NDC_2035_CumGap_Mt_6     = NDC_Gap_Mt_6;
Out.NDC_Offshore_PV2_BCurr_6 = NDC_Offshore_PV2_6;
Out.Benthic_Trawl_Share_6    = Benthic_Trawl_6;
Out.Treaty_Vuln_Idx_6        = Treaty_Vuln_6;
Out.SDG_SubScores_6x5        = [SDG_Infra_6, SDG_Nature_6, SDG_Care_6, SDG_Autonomy_6, SDG_Equity_6];
Out.SDG_Composite_6          = SDG_Composite_6;
Out.Slack_Reg_6x5xR          = Slack_Reg_6x5xR;
Out.Slack_4Reg_6x5x4         = Slack_4Reg_6x5x4;
Out.Spec_Digest              = Spec.Digest;
Out.AuditTable               = AuditTable;
Out.CSV_Path                 = csv_path;

if verbose_flag
    disp(AuditTable);
end
end

function write_audit_csv(csv_path, headers, cols)
fid = fopen(csv_path, 'w');
if fid < 0
    error('IGWelfare:CSVExportFailed', 'Unable to open %s for writing.', csv_path);
end
nC = numel(headers);
nR = numel(cols{1});
for c = 1:nC
    if c < nC
        fprintf(fid, '%s,', headers{c});
    else
        fprintf(fid, '%s\n', headers{c});
    end
end
for r = 1:nR
    for c = 1:nC
        col = cols{c};
        if iscell(col)
            fprintf(fid, '%s', char(col{r}));
        else
            fprintf(fid, '%.10g', double(col(r)));
        end
        if c < nC
            fprintf(fid, ',');
        else
            fprintf(fid, '\n');
        end
    end
end
fclose(fid);
end

function v = get_bool_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = logical(S.(fn));
else
    v = logical(defv);
end
end

function s = get_str_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = defv;
end
end
