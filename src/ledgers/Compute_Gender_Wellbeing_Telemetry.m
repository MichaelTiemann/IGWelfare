function Out = Compute_Gender_Wellbeing_Telemetry(DecompOut, Grids5D, PhaseCode, Opts)
%% PURE READ-ONLY DOWNSTREAM GENDERED 2W WELLBEING, KIWISAVER & 168-HR CARE TELEMETRY (WAVE G4.1)
% File: src/ledgers/Compute_Gender_Wellbeing_Telemetry.m
% Evaluates three read-only downstream diagnostics over solved Pattern C gender states
% with 0-ULP mutation of Params, DataSpec, or Bellman V/Policy solutions and zero
% magic floating-point literals (all benchmarks & 168-hr time bounds owned by YAML):
%   1. Horizon-normalized 2W female vs. male CEW (T1 3-stage, T2 quintile, T3 tenure/age)
%      and population-weighted national welfare gaps.
%   2. Simulated retirement-entry (Jr_int / age-65) payroll-compounded KiwiSaver / DC
%      retirement balance gap from solved Bellman working-age earnings (plus companion
%      voluntary precautionary total-liquid-wealth a1(Jr) longevity wedge), benchmarked
%      against YAML-owned 2026 Te Ara Ahunga Ora / MJW bounds.
%   3. ICATUS/HETUS 168-hr unpaid care-time (ic, omega_ic) incidence using vectorized
%      accumarray policy binning (zero 5D float tensor expansion) and exact 168-hr closure.

if nargin < 3 || isempty(PhaseCode)
    PhaseCode = DecompOut.Reform_Phase_Specs(end).Code;
else
    PhaseCode = char(PhaseCode);
end
if nargin < 4 || isempty(Opts)
    Opts = struct();
end

P0      = DecompOut.Params_SS0;
Regions = DecompOut.Regions;
N_reg   = numel(Regions);
PhObj   = DecompOut.PhaseObjects.(PhaseCode);
Pm      = PhObj.Params;

DS = Load_Empirical_Profile(P0.Profile_ID);
GP = DS.Gender_PType;
TL = DS.Time_Ledger_Baseline;

ref_f = ['HH_', Regions{1}, '_F'];
ref_m = ['HH_', Regions{1}, '_M'];
gender_active = isfield(P0, 'Enable_Gender_PType') && logical(P0.Enable_Gender_PType) ...
             && isfield(DecompOut.StatDist_SS0, ref_f) && isfield(DecompOut.StatDist_SS0, ref_m) ...
             && isfield(PhObj.StatDist, ref_f) && isfield(PhObj.StatDist, ref_m);

if ~gender_active
    Out = build_inactive_gender_telemetry(P0, Regions, PhaseCode, GP);
    return;
end

%% 1. REGIONAL & SEX POPULATION WEIGHTS (ZERO MUTATION)
[wF_ss0, wM_ss0, wReg_ss0] = extract_sex_reg_weights(P0, DecompOut.StatDist_SS0, N_reg);
[wF_pol, wM_pol, wReg_pol] = extract_sex_reg_weights(Pm, PhObj.StatDist,         N_reg);

%% 2. HORIZON-NORMALIZED 2W GENDERED CEW (T1 STAGE, T2 QUINTILE, T3 TENURE)
WR_m = DecompOut.WelfareResults.(PhaseCode);
BG_m = WR_m.ByGender;

CE_Stage_F  = BG_m.Female.CE_Stage;
CE_Stage_M  = BG_m.Male.CE_Stage;
CE_Quint_F  = BG_m.Female.CE_Quint;
CE_Quint_M  = BG_m.Male.CE_Quint;
CE_Tenure_F = BG_m.Female.CE_Tenure;
CE_Tenure_M = BG_m.Male.CE_Tenure;

CE_Stage_Gap  = CE_Stage_F  - CE_Stage_M;
CE_Quint_Gap  = CE_Quint_F  - CE_Quint_M;
CE_Tenure_Gap = CE_Tenure_F - CE_Tenure_M;

wF_norm0 = wF_ss0 ./ max(1e-15, sum(wF_ss0));
wM_norm0 = wM_ss0 ./ max(1e-15, sum(wM_ss0));
wR_norm0 = wReg_ss0 ./ max(1e-15, sum(wReg_ss0));

CE_Stage_Nat_F   = CE_Stage_F  * wF_norm0;
CE_Stage_Nat_M   = CE_Stage_M  * wM_norm0;
CE_Stage_Nat_All = WR_m.T1_Stage{:, :} * wR_norm0;

CE_Quint_Nat_F   = CE_Quint_F  * wF_norm0;
CE_Quint_Nat_M   = CE_Quint_M  * wM_norm0;
CE_Tenure_Nat_F  = CE_Tenure_F * wF_norm0;
CE_Tenure_Nat_M  = CE_Tenure_M * wM_norm0;

CEW = struct( ...
    'CE_Stage_F',              CE_Stage_F, ...
    'CE_Stage_M',              CE_Stage_M, ...
    'CE_Stage_Gap_F_Minus_M',  CE_Stage_Gap, ...
    'CE_Quint_F',              CE_Quint_F, ...
    'CE_Quint_M',              CE_Quint_M, ...
    'CE_Quint_Gap_F_Minus_M',  CE_Quint_Gap, ...
    'CE_Tenure_F',             CE_Tenure_F, ...
    'CE_Tenure_M',             CE_Tenure_M, ...
    'CE_Tenure_Gap_F_Minus_M', CE_Tenure_Gap, ...
    'CE_Stage_Nat_F',          CE_Stage_Nat_F, ...
    'CE_Stage_Nat_M',          CE_Stage_Nat_M, ...
    'CE_Stage_Nat_All',        CE_Stage_Nat_All, ...
    'CE_Stage_Nat_Gap',        CE_Stage_Nat_F - CE_Stage_Nat_M, ...
    'CE_Quint_Nat_F',          CE_Quint_Nat_F, ...
    'CE_Quint_Nat_M',          CE_Quint_Nat_M, ...
    'CE_Quint_Nat_Gap',        CE_Quint_Nat_F - CE_Quint_Nat_M, ...
    'CE_Tenure_Nat_F',         CE_Tenure_Nat_F, ...
    'CE_Tenure_Nat_M',         CE_Tenure_Nat_M, ...
    'CE_Tenure_Nat_Gap',       CE_Tenure_Nat_F - CE_Tenure_Nat_M, ...
    'T1_Stage_F',              BG_m.Female.T1_Stage, ...
    'T1_Stage_M',              BG_m.Male.T1_Stage, ...
    'T1_Stage_Gap',            BG_m.Gap_F_Minus_M.T1_Stage, ...
    'T2_Quintile_F',           BG_m.Female.T2_Quintile, ...
    'T2_Quintile_M',           BG_m.Male.T2_Quintile, ...
    'T2_Quintile_Gap',         BG_m.Gap_F_Minus_M.T2_Quintile, ...
    'T3_Tenure_F',             BG_m.Female.T3_Tenure, ...
    'T3_Tenure_M',             BG_m.Male.T3_Tenure, ...
    'T3_Tenure_Gap',           BG_m.Gap_F_Minus_M.T3_Tenure);

%% 3. SIMULATED RETIREMENT-ENTRY (Jr_int / AGE-65) KIWISAVER / DC BALANCE GAP & LIQUID WEALTH
KS_SS0 = eval_retirement_entry_asset_gap(DecompOut.StatDist_SS0, DecompOut.Policy_SS0, Grids5D, P0, Regions, wF_ss0, wM_ss0, GP, TL);
KS_Pol = eval_retirement_entry_asset_gap(PhObj.StatDist,         PhObj.Policy,         Grids5D, Pm, Regions, wF_pol, wM_pol, GP, TL);

KiwiSaver = struct( ...
    'Source_Anchor',               char(GP.Source_Anchor), ...
    'DC_Contribution_Rate',        double(GP.DC_Contribution_Rate), ...
    'Target_Male_Advantage_Pct',   double(GP.Retirement_Asset_Gap_Target_Pct), ...
    'Benchmark_Bounds_Pct_2x1',    double(GP.Retirement_Asset_Gap_Bounds_2x1(:)'), ...
    'SS0',                         KS_SS0, ...
    'Policy',                      KS_Pol, ...
    'Delta_Male_Advantage_pp',     KS_Pol.Male_Advantage_Nat_Pct - KS_SS0.Male_Advantage_Nat_Pct, ...
    'Delta_F_To_M_Ratio',          KS_Pol.Female_To_Male_Nat_Ratio - KS_SS0.Female_To_Male_Nat_Ratio, ...
    'SS0_Within_Benchmark_Bounds', KS_SS0.Within_Benchmark_Bounds);

%% 4. ICATUS / HETUS 168-HR UNPAID CARE-TIME (ic, omega_ic) INCIDENCE & CLOSURE
Care_SS0 = eval_care_time_168hr_incidence(DecompOut.StatDist_SS0, DecompOut.Policy_SS0, Grids5D, P0, Regions, wF_ss0, wM_ss0, GP, TL);
Care_Pol = eval_care_time_168hr_incidence(PhObj.StatDist,         PhObj.Policy,         Grids5D, Pm, Regions, wF_pol, wM_pol, GP, TL);

CareTime = struct( ...
    'Source_Survey_Label',            char(TL.Source_Survey_Label), ...
    'Weekly_Hours_Endowment',         double(GP.Weekly_Hours_Endowment), ...
    'Parenting_Care_Max_HrWk',        double(GP.Parenting_Care_Max_HrWk), ...
    'SS0',                            Care_SS0, ...
    'Policy',                         Care_Pol, ...
    'Delta_Fertile_ic_F_ByReg',       Care_Pol.Mean_ic_Fertile_F_ByReg - Care_SS0.Mean_ic_Fertile_F_ByReg, ...
    'Delta_Fertile_ic_M_ByReg',       Care_Pol.Mean_ic_Fertile_M_ByReg - Care_SS0.Mean_ic_Fertile_M_ByReg, ...
    'Delta_Fertile_Labor_F_ByReg',    Care_Pol.Mean_Labor_Fertile_F_ByReg - Care_SS0.Mean_Labor_Fertile_F_ByReg, ...
    'Delta_Fertile_Labor_M_ByReg',    Care_Pol.Mean_Labor_Fertile_M_ByReg - Care_SS0.Mean_Labor_Fertile_M_ByReg, ...
    'Delta_UnpaidCare_HrWk_F_Nat',    Care_Pol.UnpaidCare_Fertile_HrWk_F_Nat - Care_SS0.UnpaidCare_Fertile_HrWk_F_Nat, ...
    'Delta_UnpaidCare_HrWk_M_Nat',    Care_Pol.UnpaidCare_Fertile_HrWk_M_Nat - Care_SS0.UnpaidCare_Fertile_HrWk_M_Nat, ...
    'Delta_CareGap_F_Minus_M_HrWk',   Care_Pol.CareGap_Fertile_F_Minus_M_HrWk_Nat - Care_SS0.CareGap_Fertile_F_Minus_M_HrWk_Nat, ...
    'Max_168Hr_Closure_Resid',        max(Care_SS0.Max_168Hr_Closure_Resid, Care_Pol.Max_168Hr_Closure_Resid));

%% 5. SUMMARY TABLE ACROSS REGIONS + NATIONAL
reg_rows = [Regions(:); {'National'}];
T_Summary = table( ...
    [CE_Stage_F(end, :)';  CE_Stage_Nat_F(end)], ...
    [CE_Stage_M(end, :)';  CE_Stage_Nat_M(end)], ...
    [CE_Stage_Gap(end, :)'; CE_Stage_Nat_F(end) - CE_Stage_Nat_M(end)], ...
    [KS_SS0.Male_Advantage_ByReg_Pct; KS_SS0.Male_Advantage_Nat_Pct], ...
    [KS_Pol.Male_Advantage_ByReg_Pct; KS_Pol.Male_Advantage_Nat_Pct], ...
    [Care_SS0.UnpaidCare_Fertile_HrWk_F_ByReg; Care_SS0.UnpaidCare_Fertile_HrWk_F_Nat], ...
    [Care_SS0.UnpaidCare_Fertile_HrWk_M_ByReg; Care_SS0.UnpaidCare_Fertile_HrWk_M_Nat], ...
    [Care_Pol.UnpaidCare_Fertile_HrWk_F_ByReg; Care_Pol.UnpaidCare_Fertile_HrWk_F_Nat], ...
    [Care_Pol.UnpaidCare_Fertile_HrWk_M_ByReg; Care_Pol.UnpaidCare_Fertile_HrWk_M_Nat], ...
    'RowNames', reg_rows, ...
    'VariableNames', {'CE_Stage3_F_Pct', 'CE_Stage3_M_Pct', 'CE_Stage3_Gap_F_Minus_M_pp', ...
                      'KiwiSaver_MaleAdv_SS0_Pct', 'KiwiSaver_MaleAdv_Pol_Pct', ...
                      'UnpaidCare_Fertile_SS0_F_HrWk', 'UnpaidCare_Fertile_SS0_M_HrWk', ...
                      'UnpaidCare_Fertile_Pol_F_HrWk', 'UnpaidCare_Fertile_Pol_M_HrWk'});

Out = struct( ...
    'Enabled',           true, ...
    'Profile_ID',        char(P0.Profile_ID), ...
    'Currency_ISO',      char(P0.Currency_ISO), ...
    'Phase_Code',        PhaseCode, ...
    'Regions',           {Regions}, ...
    'Pop_Weights_F_SS0', wF_ss0(:)', ...
    'Pop_Weights_M_SS0', wM_ss0(:)', ...
    'Pop_Weights_F_Pol', wF_pol(:)', ...
    'Pop_Weights_M_Pol', wM_pol(:)', ...
    'CEW',               CEW, ...
    'KiwiSaver',         KiwiSaver, ...
    'CareTime',          CareTime, ...
    'Table_Summary',     T_Summary, ...
    'Opts_Used',         Opts);
end


function [wF_col, wM_col, wReg_col] = extract_sex_reg_weights(P, SD, N_reg)
wReg_col = reshape(double(Resolve_Effective_HH_Pop_Shares(P, SD)), [N_reg, 1]);
if isfield(SD, 'Gender_HH_Pop_Shares') && numel(SD.Gender_HH_Pop_Shares) == 2 * N_reg
    w8     = reshape(double(SD.Gender_HH_Pop_Shares), [2 * N_reg, 1]);
    wF_col = w8(1:N_reg);
    wM_col = w8((N_reg + 1):(2 * N_reg));
else
    sF     = double(P.Gender_Pop_Share_F);
    sM     = double(P.Gender_Pop_Share_M);
    wF_col = sF .* wReg_col;
    wM_col = sM .* wReg_col;
end
end


function KS = eval_retirement_entry_asset_gap(SD, Policy, Grids5D, P, Regions, wF_col, wM_col, GP, TL)
N_reg     = numel(Regions);
J         = P.J;
ref_hb    = ['HH_', Regions{1}];
j_ret     = min(J, max(1, round(resolve_ptype_scalar(P.Jr, ref_hb))));
j_work    = 1:max(1, j_ret - 1);
j_fert    = max(1, P.j_s1_start):min(J, P.j_s2_end);
dc_rate   = double(GP.DC_Contribution_Rate);
care_max  = double(GP.Parenting_Care_Max_HrWk);
dt_yrs    = double(P.dt);
eta_F     = reshape(double(P.eta_age_F), [1, J]);
eta_M     = reshape(double(P.eta_age_M), [1, J]);
om_mult_F = double(P.omega_ic_mult_F);
om_mult_M = double(P.omega_ic_mult_M);
paid_ref  = expand_reg_vec(TL.Paid_Work_Ref_HrWk,  N_reg);
oth_base  = expand_reg_vec(TL.Tau_Others_Base_HrWk, N_reg);
slf_base  = expand_reg_vec(TL.Tau_Self_Base_HrWk,   N_reg);
civ_base  = expand_reg_vec(TL.Tau_Civic_Base_HrWk,  N_reg);
nat_base  = expand_reg_vec(TL.Tau_Nature_Base_HrWk, N_reg);
flex_pool = paid_ref + slf_base + civ_base + nat_base;
sig_paid  = paid_ref ./ max(1e-12, flex_pool);

KS_ret_F  = zeros(N_reg, 1);
KS_ret_M  = zeros(N_reg, 1);
KS_wrk_F  = zeros(N_reg, 1);
KS_wrk_M  = zeros(N_reg, 1);
A_ret_F   = zeros(N_reg, 1);
A_ret_M   = zeros(N_reg, 1);
A_wrk_F   = zeros(N_reg, 1);
A_wrk_M   = zeros(N_reg, 1);
A_life_F  = zeros(N_reg, 1);
A_life_M  = zeros(N_reg, 1);
Earn_w_F  = zeros(N_reg, 1);
Earn_w_M  = zeros(N_reg, 1);
m_ret_F   = zeros(N_reg, 1);
m_ret_M   = zeros(N_reg, 1);

for r = 1:N_reg
    hb   = ['HH_', Regions{r}];
    hf   = [hb, '_F'];
    hm   = [hb, '_M'];
    nd   = Grids5D.n_d.(hb);
    na   = Grids5D.n_a.(hb);
    Nz   = prod(Grids5D.n_z.(hb));
    dg      = double(gather(Grids5D.d_grid.(hb)(:)));
    ag      = double(gather(Grids5D.a_grid.(hb)(:)));
    zg      = abs(double(gather(Grids5D.z_grid.(hb)(:))));
    l_v     = dg(1:nd(1));
    ic_v    = dg((nd(1) + nd(2) + 1):(nd(1) + nd(2) + nd(3)));
    a1_v    = ag(1:na(1));
    h_v     = ag((na(1) + 1):(na(1) + na(2)));
    w_r     = resolve_ptype_scalar(P.w_reg, hb);
    r_r     = resolve_ptype_scalar(P.r, hb);
    tk_r    = resolve_ptype_scalar(P.tau_k, hb);
    R_per_r = 1 + r_r * (1 - tk_r);

    [KS_ret_F(r), KS_wrk_F(r), Earn_w_F(r), A_ret_F(r), A_wrk_F(r), A_life_F(r), m_ret_F(r)] = ...
        dc_and_liquid_asset_slices(SD.(hf), Policy.(hf), nd, na, Nz, J, l_v, ic_v, a1_v, h_v, zg, ...
            w_r .* eta_F, R_per_r, dc_rate * dt_yrs, j_ret, j_work, j_fert, om_mult_F, paid_ref(r), oth_base(r), care_max, sig_paid(r));
    [KS_ret_M(r), KS_wrk_M(r), Earn_w_M(r), A_ret_M(r), A_wrk_M(r), A_life_M(r), m_ret_M(r)] = ...
        dc_and_liquid_asset_slices(SD.(hm), Policy.(hm), nd, na, Nz, J, l_v, ic_v, a1_v, h_v, zg, ...
            w_r .* eta_M, R_per_r, dc_rate * dt_yrs, j_ret, j_work, j_fert, om_mult_M, paid_ref(r), oth_base(r), care_max, sig_paid(r));
end

wF_ret = wF_col .* m_ret_F;
wM_ret = wM_col .* m_ret_M;
KS_ret_F_nat = (wF_ret' * KS_ret_F) / max(1e-15, sum(wF_ret));
KS_ret_M_nat = (wM_ret' * KS_ret_M) / max(1e-15, sum(wM_ret));
KS_wrk_F_nat = (wF_col' * KS_wrk_F) / max(1e-15, sum(wF_col));
KS_wrk_M_nat = (wM_col' * KS_wrk_M) / max(1e-15, sum(wM_col));
Earn_F_nat   = (wF_col' * Earn_w_F) / max(1e-15, sum(wF_col));
Earn_M_nat   = (wM_col' * Earn_w_M) / max(1e-15, sum(wM_col));

A_ret_F_nat  = (wF_ret' * A_ret_F)  / max(1e-15, sum(wF_ret));
A_ret_M_nat  = (wM_ret' * A_ret_M)  / max(1e-15, sum(wM_ret));
A_wrk_F_nat  = (wF_col' * A_wrk_F)  / max(1e-15, sum(wF_col));
A_wrk_M_nat  = (wM_col' * A_wrk_M)  / max(1e-15, sum(wM_col));
A_life_F_nat = (wF_col' * A_life_F) / max(1e-15, sum(wF_col));
A_life_M_nat = (wM_col' * A_life_M) / max(1e-15, sum(wM_col));

curr_sc     = double(P.Currency_Base_Scale);
adv_reg     = 100 * (KS_ret_M - KS_ret_F) ./ max(1e-12, KS_ret_F);
adv_nat     = 100 * (KS_ret_M_nat - KS_ret_F_nat) / max(1e-12, KS_ret_F_nat);
adv_wrk_nat = 100 * (KS_wrk_M_nat - KS_wrk_F_nat) / max(1e-12, KS_wrk_F_nat);
rat_reg     = KS_ret_F ./ max(1e-12, KS_ret_M);
rat_nat     = KS_ret_F_nat / max(1e-12, KS_ret_M_nat);
liq_f_m_pct = 100 * (A_ret_F_nat - A_ret_M_nat) / max(1e-12, A_ret_M_nat);

bnd_2 = double(GP.Retirement_Asset_Gap_Bounds_2x1(:)');
in_bd = (adv_nat >= bnd_2(1)) && (adv_nat <= bnd_2(2));

KS = struct( ...
    'j_Retirement_Entry',                       j_ret, ...
    'Mean_Asset_Jr_F_ByReg',                    KS_ret_F, ...
    'Mean_Asset_Jr_M_ByReg',                    KS_ret_M, ...
    'Mean_Asset_Jr_F_Nat',                      KS_ret_F_nat, ...
    'Mean_Asset_Jr_M_Nat',                      KS_ret_M_nat, ...
    'Mean_Asset_Jr_F_kCurr_Nat',                curr_sc * KS_ret_F_nat, ...
    'Mean_Asset_Jr_M_kCurr_Nat',                curr_sc * KS_ret_M_nat, ...
    'Mean_DC_Balance_Work_F_Nat',               KS_wrk_F_nat, ...
    'Mean_DC_Balance_Work_M_Nat',               KS_wrk_M_nat, ...
    'Male_Advantage_WorkAvg_Nat_Pct',           adv_wrk_nat, ...
    'Mean_GrossEarn_Work_F_Nat',                Earn_F_nat, ...
    'Mean_GrossEarn_Work_M_Nat',                Earn_M_nat, ...
    'Male_Advantage_ByReg_Pct',                 adv_reg, ...
    'Male_Advantage_Nat_Pct',                   adv_nat, ...
    'Female_To_Male_ByReg_Ratio',               rat_reg, ...
    'Female_To_Male_Nat_Ratio',                 rat_nat, ...
    'TotalLiquid_Jr_F_ByReg',                   A_ret_F, ...
    'TotalLiquid_Jr_M_ByReg',                   A_ret_M, ...
    'TotalLiquid_Jr_F_Nat',                     A_ret_F_nat, ...
    'TotalLiquid_Jr_M_Nat',                     A_ret_M_nat, ...
    'TotalLiquid_Work_F_Nat',                   A_wrk_F_nat, ...
    'TotalLiquid_Work_M_Nat',                   A_wrk_M_nat, ...
    'TotalLiquid_Life_F_Nat',                   A_life_F_nat, ...
    'TotalLiquid_Life_M_Nat',                   A_life_M_nat, ...
    'Precautionary_Longevity_Liq_F_Minus_M_Pct',liq_f_m_pct, ...
    'Within_Benchmark_Bounds',                  in_bd);
end


function [ks_ret, ks_wrk, earn_wrk, a_ret, a_wrk, a_life, mass_ret] = dc_and_liquid_asset_slices( ...
    D_raw, Pol_raw, nd, na, Nz, J, l_v, ic_v, a1_v, h_v, z_v, ...
    w_age_row, R_per, contrib_mult, j_ret, j_work, j_fert, om_mult, paid_ref_r, oth_base_r, care_max, sig_paid_r)

n_a1   = na(1);
n_h    = na(2);
n_th   = na(3);
ic_max = max(1e-12, max(ic_v));
D_5d   = reshape(double(gather(D_raw)),   [n_a1, n_h, n_th, Nz, J]);
P_6d   = reshape(double(gather(Pol_raw)), [size(Pol_raw, 1), n_a1, n_h, n_th, Nz, J]);

D_aj     = reshape(sum(D_5d, [2, 3, 4]), [n_a1, J]);
mj_vec   = reshape(sum(D_aj, 1), [J, 1]);
mass_ret = mj_vec(j_ret);
a_ret    = (D_aj(:, j_ret)' * a1_v) / max(1e-15, mass_ret);

w_wrk = sum(D_aj(:, j_work), 2);
a_wrk = (w_wrk' * a1_v) / max(1e-15, sum(w_wrk));

w_all  = sum(D_aj, 2);
a_life = (w_all' * a1_v) / max(1e-15, sum(w_all));

is_fert_j = false(J, 1);
is_fert_j(j_fert) = true;

% Folded 2D [n_h x Nz] BLAS earnings contraction + 168-hr unpaid-care FTE substitution across j = 1 .. j_ret - 1:
hz_2d  = h_v(:) * (z_v(:)');
earn_j = zeros(j_ret, 1);
B_j    = zeros(j_ret, 1);
for jj = j_work
    Dj     = reshape(D_5d(:, :, :, :, jj), [n_a1, n_h, n_th, Nz]);
    mj_cur = max(1e-15, mj_vec(jj));
    l_idx  = max(1, min(nd(1), round(reshape(P_6d(1, :, :, :, :, jj), [n_a1, n_h, n_th, Nz]))));
    l_4d   = reshape(l_v(l_idx), [n_a1, n_h, n_th, Nz]);
    dl_hz  = reshape(sum(Dj .* l_4d, [1, 3]), [n_h, Nz]);
    raw_earn_jj = w_age_row(jj) * sum(sum(dl_hz .* hz_2d)) / mj_cur;

    fte_mult_jj = 1;
    if is_fert_j(jj)
        l_bar_jj    = sum(Dj(:) .* l_4d(:)) / mj_cur;
        ic_idx_jj   = max(1, min(nd(3), round(reshape(P_6d(3, :, :, :, :, jj), [], 1))));
        w_ic_jj     = accumarray(ic_idx_jj, Dj(:), [nd(3), 1]);
        ic_bar_jj   = (w_ic_jj' * ic_v) / mj_cur;
        care_raw_jj = om_mult * (oth_base_r + care_max * (ic_bar_jj / ic_max));
        d_care_jj   = care_raw_jj - oth_base_r;
        paid_raw_jj = paid_ref_r * l_bar_jj;
        paid_eff_jj = min(paid_ref_r, max(0, paid_raw_jj - sig_paid_r * d_care_jj));
        if paid_raw_jj > 1e-12
            fte_mult_jj = paid_eff_jj / paid_raw_jj;
        else
            fte_mult_jj = 0;
        end
    end
    earn_j(jj)  = raw_earn_jj * fte_mult_jj;
    B_j(jj + 1) = R_per * B_j(jj) + contrib_mult * earn_j(jj);
end
ks_ret   = B_j(j_ret);
m_upto   = mj_vec(1:j_ret);
ks_wrk   = (m_upto' * B_j) / max(1e-15, sum(m_upto));
m_wonly  = mj_vec(j_work);
earn_wrk = (m_wonly' * earn_j(j_work)) / max(1e-15, sum(m_wonly));
end


function CT = eval_care_time_168hr_incidence(SD, Policy, Grids5D, P, Regions, wF_col, wM_col, GP, TL)
N_reg  = numel(Regions);
J      = P.J;
j_ret  = min(J, max(1, round(resolve_ptype_scalar(P.Jr, ['HH_', Regions{1}]))));
j_work = 1:max(1, j_ret - 1);
j_s1   = max(1, P.j_s1_start):min(J, P.j_s1_end);
j_fert = max(1, P.j_s1_start):min(J, P.j_s2_end);

wk_endow  = double(GP.Weekly_Hours_Endowment);
care_max  = double(GP.Parenting_Care_Max_HrWk);
sleep_hr  = double(TL.Sleep_Personal_Maint_HrWk);
paid_ref  = expand_reg_vec(TL.Paid_Work_Ref_HrWk, N_reg);
comm_ref  = expand_reg_vec(TL.Commute_Subsistence_Drag_HrWk, N_reg);
oth_base  = expand_reg_vec(TL.Tau_Others_Base_HrWk, N_reg);
slf_base  = expand_reg_vec(TL.Tau_Self_Base_HrWk,   N_reg);
civ_base  = expand_reg_vec(TL.Tau_Civic_Base_HrWk,  N_reg);
nat_base  = expand_reg_vec(TL.Tau_Nature_Base_HrWk, N_reg);
sig_paid  = paid_ref ./ max(1e-12, paid_ref + slf_base + civ_base + nat_base);
om_mult_F = double(P.omega_ic_mult_F);
om_mult_M = double(P.omega_ic_mult_M);

l_fert_F  = zeros(N_reg, 1); l_fert_M  = zeros(N_reg, 1);
l_work_F  = zeros(N_reg, 1); l_work_M  = zeros(N_reg, 1);
ih_fert_F = zeros(N_reg, 1); ih_fert_M = zeros(N_reg, 1);
ic_fert_F = zeros(N_reg, 1); ic_fert_M = zeros(N_reg, 1);
ic_s1_F   = zeros(N_reg, 1); ic_s1_M   = zeros(N_reg, 1);
c0_s1_F   = zeros(N_reg, 1); c0_s1_M   = zeros(N_reg, 1);
l0_fert_F = zeros(N_reg, 1); l0_fert_M = zeros(N_reg, 1);
ic_max_v  = ones(N_reg, 1);

for r = 1:N_reg
    hb = ['HH_', Regions{r}];
    hf = [hb, '_F'];
    hm = [hb, '_M'];
    nd = Grids5D.n_d.(hb);
    na = Grids5D.n_a.(hb);
    Nz = prod(Grids5D.n_z.(hb));
    dg = double(gather(Grids5D.d_grid.(hb)(:)));

    l_grid  = dg(1:nd(1));
    ih_grid = dg((nd(1) + 1):(nd(1) + nd(2)));
    ic_grid = dg((nd(1) + nd(2) + 1):(nd(1) + nd(2) + nd(3)));
    ic_max_v(r) = max(1e-12, max(ic_grid));

    [l_fert_F(r), ih_fert_F(r), ic_fert_F(r), l0_fert_F(r), ~] = ...
        accumarray_policy_moments(SD.(hf), Policy.(hf), nd, na, Nz, J, l_grid, ih_grid, ic_grid, j_fert);
    [l_fert_M(r), ih_fert_M(r), ic_fert_M(r), l0_fert_M(r), ~] = ...
        accumarray_policy_moments(SD.(hm), Policy.(hm), nd, na, Nz, J, l_grid, ih_grid, ic_grid, j_fert);

    [l_work_F(r), ~, ~, ~, ~] = ...
        accumarray_policy_moments(SD.(hf), Policy.(hf), nd, na, Nz, J, l_grid, ih_grid, ic_grid, j_work);
    [l_work_M(r), ~, ~, ~, ~] = ...
        accumarray_policy_moments(SD.(hm), Policy.(hm), nd, na, Nz, J, l_grid, ih_grid, ic_grid, j_work);

    [~, ~, ic_s1_F(r), ~, c0_s1_F(r)] = ...
        accumarray_policy_moments(SD.(hf), Policy.(hf), nd, na, Nz, J, l_grid, ih_grid, ic_grid, j_s1);
    [~, ~, ic_s1_M(r), ~, c0_s1_M(r)] = ...
        accumarray_policy_moments(SD.(hm), Policy.(hm), nd, na, Nz, J, l_grid, ih_grid, ic_grid, j_s1);
end

% Exact 168-hour physical weekly time-budget closure per sex & region during fertile parenting window:
care_raw_F = om_mult_F .* (oth_base + care_max .* (ic_fert_F ./ ic_max_v));
care_raw_M = om_mult_M .* (oth_base + care_max .* (ic_fert_M ./ ic_max_v));
d_care_F   = care_raw_F - oth_base;
d_care_M   = care_raw_M - oth_base;

paid_mkt_F = min(paid_ref, max(0, paid_ref .* l_fert_F - sig_paid .* d_care_F));
paid_mkt_M = min(paid_ref, max(0, paid_ref .* l_fert_M - sig_paid .* d_care_M));
paid_F     = paid_mkt_F + paid_ref .* ih_fert_F;
paid_M     = paid_mkt_M + paid_ref .* ih_fert_M;
comm_F     = comm_ref .* (paid_mkt_F ./ max(1e-12, paid_ref));
comm_M     = comm_ref .* (paid_mkt_M ./ max(1e-12, paid_ref));
avail_F    = max(0, wk_endow - sleep_hr - paid_F - comm_F);
avail_M    = max(0, wk_endow - sleep_hr - paid_M - comm_M);
civ_nat_r  = civ_base + nat_base;

tot_disc_F = care_raw_F + civ_nat_r;
tot_disc_M = care_raw_M + civ_nat_r;
sc_F       = min(1, avail_F ./ max(1e-12, tot_disc_F));
sc_M       = min(1, avail_M ./ max(1e-12, tot_disc_M));

care_F    = care_raw_F .* sc_F;
care_M    = care_raw_M .* sc_M;
civnat_F  = civ_nat_r  .* sc_F;
civnat_M  = civ_nat_r  .* sc_M;
self_F    = avail_F - (care_F + civnat_F);
self_M    = avail_M - (care_M + civnat_M);

tot_168_F = sleep_hr + paid_F + comm_F + care_F + civnat_F + self_F;
tot_168_M = sleep_hr + paid_M + comm_M + care_M + civnat_M + self_M;
resid_168 = max([abs(tot_168_F - wk_endow); abs(tot_168_M - wk_endow)]);

wF_n = wF_col ./ max(1e-15, sum(wF_col));
wM_n = wM_col ./ max(1e-15, sum(wM_col));

care_F_nat = wF_n' * care_F;
care_M_nat = wM_n' * care_M;
paid_F_nat = wF_n' * paid_F;
paid_M_nat = wM_n' * paid_M;
self_F_nat = wF_n' * self_F;
self_M_nat = wM_n' * self_M;

CT = struct( ...
    'omega_ic_mult_F',                     om_mult_F, ...
    'omega_ic_mult_M',                     om_mult_M, ...
    'Mean_Labor_Fertile_F_ByReg',          l_fert_F, ...
    'Mean_Labor_Fertile_M_ByReg',          l_fert_M, ...
    'Mean_Labor_Work_F_ByReg',             l_work_F, ...
    'Mean_Labor_Work_M_ByReg',             l_work_M, ...
    'Mean_Training_Fertile_F_ByReg',       ih_fert_F, ...
    'Mean_Training_Fertile_M_ByReg',       ih_fert_M, ...
    'Mean_ic_Fertile_F_ByReg',             ic_fert_F, ...
    'Mean_ic_Fertile_M_ByReg',             ic_fert_M, ...
    'Mean_ic_Stage1_F_ByReg',              ic_s1_F, ...
    'Mean_ic_Stage1_M_ByReg',              ic_s1_M, ...
    'Zero_Labor_Share_Fertile_F_ByReg',    l0_fert_F, ...
    'Zero_Labor_Share_Fertile_M_ByReg',    l0_fert_M, ...
    'Corner_ic0_Share_Stage1_F_ByReg',     c0_s1_F, ...
    'Corner_ic0_Share_Stage1_M_ByReg',     c0_s1_M, ...
    'Mean_ic_Fertile_F_Nat',               wF_n' * ic_fert_F, ...
    'Mean_ic_Fertile_M_Nat',               wM_n' * ic_fert_M, ...
    'Mean_Labor_Fertile_F_Nat',            wF_n' * l_fert_F, ...
    'Mean_Labor_Fertile_M_Nat',            wM_n' * l_fert_M, ...
    'Zero_Labor_Share_Fertile_F_Nat',      wF_n' * l0_fert_F, ...
    'Zero_Labor_Share_Fertile_M_Nat',      wM_n' * l0_fert_M, ...
    'PaidWork_Fertile_HrWk_F_ByReg',       paid_F, ...
    'PaidWork_Fertile_HrWk_M_ByReg',       paid_M, ...
    'Commute_Fertile_HrWk_F_ByReg',        comm_F, ...
    'Commute_Fertile_HrWk_M_ByReg',        comm_M, ...
    'UnpaidCare_Fertile_HrWk_F_ByReg',     care_F, ...
    'UnpaidCare_Fertile_HrWk_M_ByReg',     care_M, ...
    'CivicNature_Fertile_HrWk_F_ByReg',    civnat_F, ...
    'CivicNature_Fertile_HrWk_M_ByReg',    civnat_M, ...
    'ResidualSelf_Fertile_HrWk_F_ByReg',   self_F, ...
    'ResidualSelf_Fertile_HrWk_M_ByReg',   self_M, ...
    'Total_168Hr_F_ByReg',                 tot_168_F, ...
    'Total_168Hr_M_ByReg',                 tot_168_M, ...
    'PaidWork_Fertile_HrWk_F_Nat',         paid_F_nat, ...
    'PaidWork_Fertile_HrWk_M_Nat',         paid_M_nat, ...
    'UnpaidCare_Fertile_HrWk_F_Nat',       care_F_nat, ...
    'UnpaidCare_Fertile_HrWk_M_Nat',       care_M_nat, ...
    'ResidualSelf_Fertile_HrWk_F_Nat',     self_F_nat, ...
    'ResidualSelf_Fertile_HrWk_M_Nat',     self_M_nat, ...
    'CareGap_Fertile_F_Minus_M_HrWk_Nat',  care_F_nat - care_M_nat, ...
    'TotalWork_PaidPlusCare_HrWk_F_Nat',   paid_F_nat + care_F_nat, ...
    'TotalWork_PaidPlusCare_HrWk_M_Nat',   paid_M_nat + care_M_nat, ...
    'Max_168Hr_Closure_Resid',             resid_168);
end


function [l_bar, ih_bar, ic_bar, l0_share, ic0_share] = accumarray_policy_moments( ...
    D_raw, Pol_raw, nd, na, Nz, J, l_grid, ih_grid, ic_grid, j_slice)

N_st = na(1) * na(2) * na(3) * Nz;
D_2d = reshape(double(gather(D_raw)), [N_st, J]);
P_3d = reshape(double(gather(Pol_raw)), [size(Pol_raw, 1), N_st, J]);

w_vec = reshape(D_2d(:, j_slice), [], 1);
w_sum = max(1e-15, sum(w_vec));

l_idx  = max(1, min(nd(1), round(reshape(P_3d(1, :, j_slice), [], 1))));
ih_idx = max(1, min(nd(2), round(reshape(P_3d(2, :, j_slice), [], 1))));
ic_idx = max(1, min(nd(3), round(reshape(P_3d(3, :, j_slice), [], 1))));

w_l  = accumarray(l_idx,  w_vec, [nd(1), 1]);
w_ih = accumarray(ih_idx, w_vec, [nd(2), 1]);
w_ic = accumarray(ic_idx, w_vec, [nd(3), 1]);

l_bar     = (w_l'  * l_grid)  / w_sum;
ih_bar    = (w_ih' * ih_grid) / w_sum;
ic_bar    = (w_ic' * ic_grid) / w_sum;
l0_share  = w_l(1)  / w_sum;
ic0_share = w_ic(1) / w_sum;
end


function v_out = expand_reg_vec(v_in, N_reg)
v = double(v_in(:));
if numel(v) == N_reg
    v_out = v;
elseif numel(v) == 4 && N_reg == 5
    v_out = [v(1); v(1); v(2); v(3); v(4)];
else
    v_out = repmat(v(1), [N_reg, 1]);
end
end


function v = resolve_ptype_scalar(x, ht)
if isstruct(x)
    if isfield(x, ht)
        v = mean(double(x.(ht)(:)));
    else
        fns = fieldnames(x);
        v   = mean(double(x.(fns{1})(:)));
    end
else
    v = mean(double(x(:)));
end
end


function Out = build_inactive_gender_telemetry(P0, Regions, PhaseCode, GP)
Out = struct( ...
    'Enabled',        false, ...
    'Profile_ID',     char(P0.Profile_ID), ...
    'Currency_ISO',   char(P0.Currency_ISO), ...
    'Phase_Code',     PhaseCode, ...
    'Regions',        {Regions}, ...
    'Source_Anchor',  char(GP.Source_Anchor));
end
