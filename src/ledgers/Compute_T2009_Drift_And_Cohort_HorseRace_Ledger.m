function Out = Compute_T2009_Drift_And_Cohort_HorseRace_Ledger(Opts)
%% WAVE H2: SYNCHRONIZED T2009 TWO-ERA DRIFT & COHORT REPRESENTATIVENESS HORSE-RACE LEDGER
% File: src/ledgers/Compute_T2009_Drift_And_Cohort_HorseRace_Ledger.m
% 100% CPU-Vectorized pure upstream accounting & cohort-ablation router (zero loops, zero magic numbers):
%   1. Two-Era Historical Drift Decomposition (T0 [1967/1972] -> T2009 [2009] -> SS0 [2026])
%      across Aotearoa New Zealand (NZ_Dunedin1972) and Finland (FI_Peruskoulu1967 -> FI_FBC1987).
%   2. Cohort Representativeness Horse-Race (NZ_Dunedin1972 vs. NZ_GUiNZ2009; FI_Peruskoulu1967 vs. FI_FBC1987):
%      Tests how much of 2026 regional cohort distress is explained by pushing the frozen 1972 Dunedin kernel
%      through observed 1972->2009->2026 price/tax/shock history (including Table 43B causal shock + AHC squeeze)
%      versus the modern cohort-specific residual in NZ_GUiNZ2009.

if nargin < 1 || isempty(Opts)
    Opts = struct();
end

Ensure_Workbench_Initialized();

write_csv = isfield(Opts, 'Write_CSV') && logical(Opts.Write_CSV);
if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    out_dir = char(Opts.OutputDir);
else
    out_dir = Resolve_IGW_OutputDir('', 'NZ_Dunedin1972');
end

DS_Dun = Load_Empirical_Profile('NZ_Dunedin1972',    '4reg');
DS_Gui = Load_Empirical_Profile('NZ_GUiNZ2009',      '4reg');
DS_Fi0 = Load_Empirical_Profile('FI_Peruskoulu1967', '4reg');
DS_Fi1 = Load_Empirical_Profile('FI_FBC1987',        '4reg');

P_Dun  = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972',    'Spatial_Mode', '4reg'));
P_Gui  = Configure_Model_Params(struct('Profile_ID', 'NZ_GUiNZ2009',      'Spatial_Mode', '4reg'));
P_Fi1  = Configure_Model_Params(struct('Profile_ID', 'FI_FBC1987',        'Spatial_Mode', '4reg'));

SP_Dun = Resolve_Sankey_Priors(DS_Dun);
SP_Gui = Resolve_Sankey_Priors(DS_Gui);
SP_Fi0 = Resolve_Sankey_Priors(DS_Fi0);
SP_Fi1 = Resolve_Sankey_Priors(DS_Fi1);

L43_NZ = Compute_Historical_Shock_Validation_Ledger(P_Dun, ...
    struct('Enable_Resilience', true, 'Enable_Tier3_Cascades', true, 'Write_CSV', false));
GB_NZ  = L43_NZ.GUiNZ_Cohort_Bridge;

%% 1. SYNCHRONIZED TWO-ERA DRIFT ANATOMY: NZ (1972 -> 2009 -> 2026) & FI (1967 -> 2009 -> 2026)
NZ_Era = build_two_era_country_summary(DS_Dun, DS_Dun, P_Dun, SP_Dun, SP_Dun);
FI_Era = build_two_era_country_summary(DS_Fi0, DS_Fi1, P_Fi1, SP_Fi0, SP_Fi1);

%% 2. COHORT REPRESENTATIVENESS HORSE-RACE: FROZEN 1972 DUNEDIN + SHOCKS VS. 2009 GUiNZ
w_nz_4 = double(DS_Dun.Pop_Shares(:));
w_nz_4 = w_nz_4 / sum(w_nz_4);

% Stack [7 x 4] regional cohort/shock matrix and append National column via single matrix-vector multiply (* w_nz_4):
M_nz_7x4 = [ ...
    double(DS_Dun.Historical_T2009.Reg_Struggle_Pct_T0_4(:)'); ...
    double(DS_Dun.Historical_T2009.Reg_Struggle_Pct_T2009_4(:)'); ...
    double(P_Dun.base_struggle_vec(:)'); ...
    double(DS_Gui.Historical_T2009.Reg_Struggle_Pct_T2009_4(:)'); ...
    double(P_Gui.base_struggle_vec(:)'); ...
    double(GB_NZ.Mod_Reg4_PhysOnly_Delta_2024_1x4(:)'); ...
    double(GB_NZ.Mod_Reg4_Struggle_Delta_2024_1x4(:)')];
M_nz_7x5 = [M_nz_7x4, M_nz_7x4 * w_nz_4];

dun_t0_5    = M_nz_7x5(1, :);
dun_t2009_5 = M_nz_7x5(2, :);
dun_ss0_5   = M_nz_7x5(3, :);
gui_t2009_5 = M_nz_7x5(4, :);
gui_ss0_5   = M_nz_7x5(5, :);
shk_phys_5  = M_nz_7x5(6, :);
shk_tot_5   = M_nz_7x5(7, :);
shk_ahc_5   = shk_tot_5 - shk_phys_5;

% Exact 4-way additive decomposition of (GUiNZ_SS0_2026 - Dunedin_T0_1972):
era1_5       = dun_t2009_5 - dun_t0_5;
era2_base_5  = dun_ss0_5   - dun_t2009_5;
pred_dun26_5 = dun_ss0_5   + shk_tot_5;
coh_resid_5  = gui_ss0_5   - pred_dun26_5;
tot_72_26_5  = gui_ss0_5   - dun_t0_5;
gap_2026_5   = gui_ss0_5   - dun_ss0_5;

explained_72_26_pct_5 = 100.0 * (pred_dun26_5 - dun_t0_5) ./ tot_72_26_5;
explained_2026_pct_5  = 100.0 * shk_tot_5 ./ gap_2026_5;
add_resid_nz          = max(abs((era1_5 + era2_base_5 + shk_tot_5 + coh_resid_5) - tot_72_26_5));

r_spatial_unshocked_nz = pearson_corr_vec(dun_ss0_5(1:4),    gui_ss0_5(1:4));
r_spatial_level_nz     = pearson_corr_vec(pred_dun26_5(1:4), gui_ss0_5(1:4));
r_spatial_delta_nz     = pearson_corr_vec(shk_tot_5(1:4),    gap_2026_5(1:4));

NZ_HorseRace = struct( ...
    'Region_Labels_5',                {[DS_Dun.Regions, {'National'}]}, ...
    'Pop_Weights_4',                  w_nz_4(:)', ...
    'Dunedin_T0_1972_Pct_5',          dun_t0_5, ...
    'Dunedin_T2009_Pct_5',            dun_t2009_5, ...
    'Dunedin_SS0_2026_Pct_5',         dun_ss0_5, ...
    'GUiNZ_T2009_Wave1_Pct_5',        gui_t2009_5, ...
    'GUiNZ_SS0_2026_Obs_Pct_5',       gui_ss0_5, ...
    'Era1_1972_to_2009_pp_5',         era1_5, ...
    'Era2_2009_to_2026_Base_pp_5',    era2_base_5, ...
    'Shock_Phys_Propagator_pp_5',     shk_phys_5, ...
    'Shock_UrbanAHC_Propagator_pp_5', shk_ahc_5, ...
    'Shock_Total_Propagator_pp_5',    shk_tot_5, ...
    'Frozen1972_Plus_Shocks_2026_5',  pred_dun26_5, ...
    'Modern_Cohort_Residual_pp_5',    coh_resid_5, ...
    'Total_1972_to_GUiNZ2026_pp_5',   tot_72_26_5, ...
    'CrossSec_2026_GUiNZ_Minus_Dun_5',gap_2026_5, ...
    'Explained_Share_1972_2026_Pct_5',explained_72_26_pct_5, ...
    'Explained_Share_2026_Gap_Pct_5', explained_2026_pct_5, ...
    'Spatial_Pearson_Unshocked_r',    r_spatial_unshocked_nz, ...
    'Spatial_Pearson_Level_r',        r_spatial_level_nz, ...
    'Spatial_Pearson_Delta_r',        r_spatial_delta_nz, ...
    'Spatial_Pearson_r',              r_spatial_delta_nz, ...
    'Additivity_Residual_pp',         add_resid_nz);

%% 3. FINLAND TWIN HORSE-RACE: 1967 PRE-PERUSKOULU -> 2009 PEAK -> 2026 FBC1987 SS0
w_fi_4 = double(DS_Fi1.Pop_Shares(:));
w_fi_4 = w_fi_4 / sum(w_fi_4);

M_fi_4x4 = [ ...
    double(DS_Fi0.Historical_T2009.Reg_Struggle_Pct_T0_4(:)'); ...
    double(DS_Fi1.Historical_T2009.Reg_Struggle_Pct_T0_4(:)'); ...
    double(DS_Fi0.Historical_T2009.Reg_Struggle_Pct_T2009_4(:)'); ...
    double(P_Fi1.base_struggle_vec(:)')];
M_fi_4x5 = [M_fi_4x4, M_fi_4x4 * w_fi_4];

fi_t0_5    = M_fi_4x5(1, :);
fi_fbc87_5 = M_fi_4x5(2, :);
fi_t2009_5 = M_fi_4x5(3, :);
fi_ss0_5   = M_fi_4x5(4, :);

fi_era1_5  = fi_t2009_5 - fi_t0_5;
fi_era2_5  = fi_ss0_5   - fi_t2009_5;
fi_tot_5   = fi_ss0_5   - fi_t0_5;
fi_pre09_banked_pct_5 = 100.0 * fi_era1_5 ./ fi_tot_5;
add_resid_fi = max(abs((fi_era1_5 + fi_era2_5) - fi_tot_5));

FI_HorseRace = struct( ...
    'Region_Labels_5',             {[DS_Fi1.Regions, {'National'}]}, ...
    'Pop_Weights_4',               w_fi_4(:)', ...
    'Peruskoulu_T0_1967_Pct_5',    fi_t0_5, ...
    'FBC1987_T0_Inception_Pct_5',  fi_fbc87_5, ...
    'Finland_T2009_Peak_Pct_5',    fi_t2009_5, ...
    'FBC1987_SS0_2026_Obs_Pct_5',  fi_ss0_5, ...
    'Era1_1967_to_2009_pp_5',      fi_era1_5, ...
    'Era2_2009_to_2026_pp_5',      fi_era2_5, ...
    'Total_1967_to_2026_pp_5',     fi_tot_5, ...
    'Pre2009_Banked_Share_Pct_5',  fi_pre09_banked_pct_5, ...
    'Additivity_Residual_pp',      add_resid_fi);

%% 4. ASSEMBLE AUDIT TABLES & OPTIONAL CSV EXPORT
Table_EraDrift  = build_era_drift_table(NZ_Era, FI_Era);
Table_HorseRace = build_horserace_table(NZ_HorseRace, FI_HorseRace, SP_Gui);

csv_era_path = '';
csv_hr_path  = '';
if write_csv
    csv_era_path = fullfile(out_dir, 'Table45A_T2009_TwoEra_Historical_Drift_NZ_vs_FI.csv');
    csv_hr_path  = fullfile(out_dir, 'Table45B_Dunedin_vs_GUiNZ_And_Finland_Cohort_HorseRace.csv');
    writetable(Table_EraDrift,  csv_era_path);
    writetable(Table_HorseRace, csv_hr_path);
end

Out = struct();
Out.NZ_Era          = NZ_Era;
Out.FI_Era          = FI_Era;
Out.NZ_HorseRace    = NZ_HorseRace;
Out.FI_HorseRace    = FI_HorseRace;
Out.Table_EraDrift  = Table_EraDrift;
Out.Table_HorseRace = Table_HorseRace;
Out.CSV_EraDrift    = csv_era_path;
Out.CSV_HorseRace   = csv_hr_path;
end

%% --- INTERNAL PURE UPSTREAM HELPERS (ZERO SCALAR LOOPS) ---
function S = build_two_era_country_summary(DS_T0, DS_SS0, P_SS0, SP_T0, SP_SS0)
h09   = DS_T0.Historical_T2009;
W_3x4 = [ ...
    double(DS_T0.Pop_Shares(:)'); ...
    double(h09.Reg_Pop_Share_T2009_4(:)'); ...
    double(DS_SS0.Pop_Shares(:)')];
W_3x4 = W_3x4 ./ sum(W_3x4, 2);

Q_3x4 = [ ...
    double(SP_T0.Q_T0_Vec(:)'); ...
    double(SP_T0.Q_T2009_Vec(:)'); ...
    cellfun(@(r) double(P_SS0.Q_reg_base.(['HH_', r])), DS_SS0.Regions)];

Strug_3x4 = [ ...
    double(h09.Reg_Struggle_Pct_T0_4(:)'); ...
    double(h09.Reg_Struggle_Pct_T2009_4(:)'); ...
    double(P_SS0.base_struggle_vec(:)')];

primate_idx = DS_SS0.Primate_Region_Idx;

S = struct();
S.Country_Name       = DS_SS0.Country_Name;
S.Country_Short      = SP_SS0.Country_Short;
S.T0_Year            = double(h09.T0_Reference_Year);
S.T2009_Year         = double(h09.Anchor_Year);
S.SS0_Year           = double(DS_SS0.Monetary.Base_Year) + 1.0;

S.Primate_Q_3        = Q_3x4(:, primate_idx)';
S.Mean_Q_3           = sum(Q_3x4 .* W_3x4, 2)';
S.Nat_Struggle_Pct_3 = sum(Strug_3x4 .* W_3x4, 2)';
S.NetDebt_PctGDP_3   = [double(h09.NetDebt_T0_PctGDP), double(h09.NetDebt_PctGDP), double(DS_SS0.Fiscal_Baseline.Debt0_PctGDP)];
S.TFR_Nat_3          = [double(h09.TFR_T0_Nat), double(h09.TFR_T2009_Nat), double(h09.TFR_SS0_Observed_Nat)];
S.Psy_Share_Pct_3    = 100.0 * [double(SP_T0.Psy_Share_T0), double(SP_T0.Psy_Share_T2009), double(SP_SS0.Psy_Share_SS0_SS1(1))];
S.tau_c_Pct_3        = 100.0 * [double(SP_T0.tau_c_T0), double(SP_T0.tau_c_T2009), double(DS_SS0.Institutions.tau_c)];
S.tau_b_Stat_Pct_3   = 100.0 * [double(SP_T0.tau_b_T0), double(SP_T0.tau_b_T2009), double(SP_SS0.tau_b_Statutory_SS0)];
S.Thriving_zl_Pct_3  = 100.0 * [double(SP_T0.P_Ret_T0(3, 3)), double(SP_T0.P_Ret_T2009(3, 3)), double(SP_SS0.P_Ret_SS0(3, 3))];
S.Thriving_zh_Pct_3  = 100.0 * [double(SP_T0.P_Ret_T0(3, 4)), double(SP_T0.P_Ret_T2009(3, 4)), double(SP_SS0.P_Ret_SS0(3, 4))];
end

function T = build_era_drift_table(NZ, FI)
metric_ids = { ...
    'Primate_Housing_Q'; ...
    'Nat_Struggle_Pct'; ...
    'Sovereign_Debt_PctGDP'; ...
    'National_TFR'; ...
    'Gate3_Psychosocial_Pct'; ...
    'Consumption_Tax_tau_c_Pct'; ...
    'Statutory_Estate_tau_b_Pct'; ...
    'Thriving_RentSeeker_zl_Pct'; ...
    'Thriving_Builder_zh_Pct'};
n_m = numel(metric_ids);

V_NZ_9x3 = [ ...
    NZ.Primate_Q_3; ...
    NZ.Nat_Struggle_Pct_3; ...
    NZ.NetDebt_PctGDP_3; ...
    NZ.TFR_Nat_3; ...
    NZ.Psy_Share_Pct_3; ...
    NZ.tau_c_Pct_3; ...
    NZ.tau_b_Stat_Pct_3; ...
    NZ.Thriving_zl_Pct_3; ...
    NZ.Thriving_zh_Pct_3];

V_FI_9x3 = [ ...
    FI.Primate_Q_3; ...
    FI.Nat_Struggle_Pct_3; ...
    FI.NetDebt_PctGDP_3; ...
    FI.TFR_Nat_3; ...
    FI.Psy_Share_Pct_3; ...
    FI.tau_c_Pct_3; ...
    FI.tau_b_Stat_Pct_3; ...
    FI.Thriving_zl_Pct_3; ...
    FI.Thriving_zh_Pct_3];

V_18x3 = [V_NZ_9x3; V_FI_9x3];
D_2    = diff(V_18x3, 1, 2);
Val_T0             = V_18x3(:, 1);
Val_T2009          = V_18x3(:, 2);
Val_SS0_2026       = V_18x3(:, 3);
Delta_Pre2009      = D_2(:, 1);
Delta_Post2009     = D_2(:, 2);
Delta_Total        = Val_SS0_2026 - Val_T0;
nz_mask            = abs(Delta_Total) > 1e-9;
Post2009_Share_Pct = zeros(size(Delta_Total));
Post2009_Share_Pct(nz_mask) = 100.0 * Delta_Post2009(nz_mask) ./ Delta_Total(nz_mask);

Jurisdiction = [repmat({NZ.Country_Short}, n_m, 1); repmat({FI.Country_Short}, n_m, 1)];
Metric_ID    = [metric_ids; metric_ids];

T = table(Jurisdiction, Metric_ID, Val_T0, Val_T2009, Val_SS0_2026, ...
    Delta_Pre2009, Delta_Post2009, Delta_Total, Post2009_Share_Pct);
end

function T = build_horserace_table(NZH, FIH, SP_Gui)
n5 = numel(NZH.Region_Labels_5);
Jurisdiction = [repmat({SP_Gui.Country_Short}, n5, 1); repmat({'FI'}, n5, 1)];
Region       = [NZH.Region_Labels_5(:); FIH.Region_Labels_5(:)];

T0_Pct             = [NZH.Dunedin_T0_1972_Pct_5(:);        FIH.Peruskoulu_T0_1967_Pct_5(:)];
T2009_Pct          = [NZH.Dunedin_T2009_Pct_5(:);          FIH.Finland_T2009_Peak_Pct_5(:)];
FrozenKernel_SS0   = [NZH.Dunedin_SS0_2026_Pct_5(:);       FIH.Finland_T2009_Peak_Pct_5(:)];
Shock_Propagator   = [NZH.Shock_Total_Propagator_pp_5(:);  zeros(n5, 1)];
Predicted_2026_Pct = [NZH.Frozen1972_Plus_Shocks_2026_5(:);FIH.Finland_T2009_Peak_Pct_5(:)];
Observed_Modern_26 = [NZH.GUiNZ_SS0_2026_Obs_Pct_5(:);     FIH.FBC1987_SS0_2026_Obs_Pct_5(:)];
Cohort_Residual_pp = [NZH.Modern_Cohort_Residual_pp_5(:);  FIH.Era2_2009_to_2026_pp_5(:)];
Explained_Pct      = [NZH.Explained_Share_1972_2026_Pct_5(:); FIH.Pre2009_Banked_Share_Pct_5(:)];

T = table(Jurisdiction, Region, T0_Pct, T2009_Pct, FrozenKernel_SS0, ...
    Shock_Propagator, Predicted_2026_Pct, Observed_Modern_26, ...
    Cohort_Residual_pp, Explained_Pct);
end

function r = pearson_corr_vec(x, y)
dx = double(x(:)) - mean(double(x(:)));
dy = double(y(:)) - mean(double(y(:)));
denom = sqrt(sum(dx .^ 2) * sum(dy .^ 2));
r = (denom > 1e-15) * (sum(dx .* dy) / max(1e-15, denom));
end
