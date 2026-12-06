function AuditSummary = Audit_8D_Fertility_Baseline(Opts)
%% AUDIT_8D_FERTILITY_BASELINE (WAVE F2 MODE-1 EMPIRICAL DEMOGRAPHIC & K_WHANAU AUDIT)
% File: pipelines/Audit_8D_Fertility_Baseline.m
% Solves the calibrated Mode-1 8D [Tenure, Health, Fertility] DAG across:
%   1. NZ_Dunedin1972 (Auckland, dt = 3, J = 27)
%   2. NZ_GUiNZ2009   (Auckland Metro Rental Squeeze, dt = 3, J = 27)
%   3. FI_FBC1987     (Helsinki Nordic Lifecycle Twin, dt = 3, J = 27)
%
% Audits:
%   - Cohort Parous Birth Rate (1 - Omega_childless), Completed Childlessness Omega_childless,
%     Unplanned Birth Share Omega_unplan, and Mean Age at First Birth (overall, planned, unplanned).
%   - Socioeconomic & Tenure Fertility Stratification: Unplanned share & intended d_fert == 1 uptake
%     for Low-Skill Renters (h1-h2, Renter) vs. High-Skill Owners (h5-h7, Owner).
%   - Grandparental (Kaumatua) Morbidity Erosion: K_whanau_net(j, f=1) at timely (age 26) vs.
%     housing-delayed (age 38) parenting, plus birth-weighted active K_whanau utilization.
%   - Generation-2 Launch Skill Distribution M_launch(theta_c'): mean launched skill and low-skill
%     tail share (theta_c' <= 0.80).
%
% Exports:
%   - output/Table_2D_2_Fertility_Calibration.csv
%   - output/Table_2D_2_Markdown.md

if nargin < 1 || isempty(Opts), Opts = struct(); end

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(repo_root);
setup_igw_paths(true);

dt_audit = 3;
if isfield(Opts, 'dt'), dt_audit = Opts.dt; end
max_ig = 5;
if isfield(Opts, 'MaxIGIter'), max_ig = Opts.MaxIGIter; end

Profiles = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987'};
n_prof   = numel(Profiles);
Rows     = cell(n_prof, 1);

fprintf('\n====================================================================================================\n');
fprintf('  WAVE F2 DEMOGRAPHIC & K_WHANAU AUDIT: 8D (j, f) ENDOGENOUS FERTILITY DAG (dt = %d)\n', dt_audit);
fprintf('====================================================================================================\n');

for p = 1:n_prof
    prof_id = Profiles{p};
    [P_c, G_c, reg_c, jDist5_c] = load_profile_primate_case_local(prof_id, dt_audit);
    SolveOpts = struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', max_ig);
    Out = Solve_HH_8D_Fertility_DAG(P_c, G_c, reg_c, jDist5_c, SolveOpts);

    R = extract_demographic_metrics_local(prof_id, reg_c, Out, G_c);
    Rows{p} = R;

    fprintf('\n[%s | %s | VFI %.2fs (ig=%d) | mass_err=%.2e]\n', ...
        R.Profile_ID, R.Region, R.VFI_Sec, R.IG_Iters, R.MassErr);
    fprintf('  Cohort Parous Share: %5.1f%% | Childless (44+): %5.1f%% | Unplanned Share: %5.1f%%\n', ...
        100 * R.ParousShare, 100 * R.Omega_Childless, 100 * R.Omega_Unplan);
    fprintf('  Mean Age 1st Birth : %5.2f yr (Planned: %5.2f yr | Unplanned: %5.2f yr)\n', ...
        R.MeanAge1st, R.MeanAgePlan, R.MeanAgeUnplan);
    fprintf('  Stratified Unplanned Share : h1-h2 Renter = %5.1f%% | h5-h7 Owner = %5.1f%%\n', ...
        100 * R.UnplanShare_RentLoH, 100 * R.UnplanShare_OwnHiH);
    fprintf('  Intended d_fert=1 (26-35y) : h1-h2 Renter = %5.1f%% | h5-h7 Owner = %5.1f%%\n', ...
        100 * R.dFert26_35_RentLoH, 100 * R.dFert26_35_OwnHiH);
    fprintf('  Kaumatua K_whanau_f1       : Age 26 = %.4f -> Age 38 = %.4f (%+5.1f%%) | Active Mean = %.4f\n', ...
        R.Kwh_Age26, R.Kwh_Age38, 100 * (R.Kwh_Age38 / max(1e-8, R.Kwh_Age26) - 1.0), R.Kwh_ActiveMean);
    fprintf('  Gen-2 Launch Skill theta_c : Mean = %.4f | Low-Skill Tail (<=0.80) = %5.1f%%\n', ...
        R.LaunchMeanTheta, 100 * R.LaunchLowTailShare);

    fprintf('  Age-Phase Shares mu_f(j) [f=0 Pre-Child | f=1 Stage-1 | f=2 Stage-2 | f=3 Launched]:\n');
    for jj = [1, 3, 4, 5, 7, 9, 11]
        if jj <= size(R.PhaseShares, 1)
            age_y = 20 + (jj - 1) * dt_audit;
            sh    = R.PhaseShares(jj, :);
            fprintf('    j=%2d (Age %2d): f0=%5.1f%% | f1=%5.1f%% | f2=%5.1f%% | f3=%5.1f%%\n', ...
                jj, age_y, 100*sh(1), 100*sh(2), 100*sh(3), 100*sh(4));
        end
    end
end

out_root = fullfile(repo_root, 'output');
csv_path = fullfile(out_root, 'Table_2D_2_Fertility_Calibration.csv');
md_path  = fullfile(out_root, 'Table_2D_2_Markdown.md');

write_audit_csv_local(csv_path, Rows);
write_table_2d2_markdown_local(md_path, Rows);

fprintf('\n====================================================================================================\n');
fprintf('  EXPORTED: %s\n', csv_path);
fprintf('  EXPORTED: %s\n', md_path);
fprintf('====================================================================================================\n');

AuditSummary = struct('Rows', {Rows}, 'CSVPath', csv_path, 'MarkdownPath', md_path);
end

%% ---- LOCAL METRIC EXTRACTION ----
function R = extract_demographic_metrics_local(prof_id, reg, Out, Grids5D)
FL   = Out.FertLedger;
FS   = Out.FertSpec;
hh_t = ['HH_', reg];

n_a_vec = Grids5D.n_a.(hh_t);
n_a1 = n_a_vec(1); n_h = n_a_vec(2); n_th = n_a_vec(3);
N_ah = n_a1 * n_h;
N_z  = prod(Grids5D.n_z.(hh_t));
J    = Grids5D.N_j.(hh_t);
dt   = Out.P_reg.dt;
mewj = double(gather(Out.P_reg.mewj(:)));
k0   = FS.k0_idx;

a_g     = double(gather(Grids5D.a_grid.(hh_t)));
th_grid = reshape(a_g(n_a1 + n_h + 1 : n_a1 + n_h + n_th), [n_th, 1]);

ages_start = 20.0 + ((1:J)' - 1.0) * dt;
ages_mid   = ages_start + 0.5 * dt;

age_plan   = sum(FL.B_plan_vec   .* ages_mid) / max(1e-14, sum(FL.B_plan_vec));
age_unplan = sum(FL.B_unplan_vec .* ages_mid) / max(1e-14, sum(FL.B_unplan_vec));

% Stratified births & d_fert uptake across Low-Skill Renters (h1-h2, ten=1) vs High-Skill Owners (h5-h7, ten=2)
B_plan_rlo = 0.0; B_unp_rlo = 0.0;
B_plan_ohi = 0.0; B_unp_ohi = 0.0;
df_num_rlo = 0.0; df_den_rlo = 0.0;
df_num_ohi = 0.0; df_den_ohi = 0.0;

mask_rlo_4d = false(n_a1, n_h, 4, N_z);
mask_rlo_4d(:, 1:2, [1, 3], :) = true; % ten == 1 (s_TH in {1, 3}), h in 1..2
mask_ohi_4d = false(n_a1, n_h, 4, N_z);
mask_ohi_4d(:, 5:n_h, [2, 4], :) = true; % ten == 2 (s_TH in {2, 4}), h in 5..7

mask_rlo_ah = reshape(mask_rlo_4d, [N_ah, 4, N_z]);
mask_ohi_ah = reshape(mask_ohi_4d, [N_ah, 4, N_z]);
II_thz      = repmat(reshape(1:(4 * N_z), [1, 4, N_z]), [N_ah, 1, 1]);

for jj = 1:FS.j_fec_max
    SD_j   = Out.StatDist(:, :, :, :, :, :, :, jj) / max(1e-15, mewj(jj));
    mu0_2a = reshape(sum(SD_j(:, :, :, :, :, 1, :), 3), [N_ah, 4, N_z]);
    Pol0   = reshape(Out.Policy(:, :, :, k0, :, :, 1, :, jj), [7, N_ah, 4, N_z]);
    a1p    = reshape(Pol0(6, :, :, :), [N_ah, 4, N_z]) + n_a1 * (reshape(Pol0(7, :, :, :), [N_ah, 4, N_z]) - 1);
    dfert  = reshape(Pol0(5, :, :, :), [N_ah, 4, N_z]); % 1 (d_fert=0) or 2 (d_fert=1)

    if ages_start(jj) >= 26.0 - 1e-6 && ages_start(jj) <= 35.0 + 1e-6
        m_r = mu0_2a(mask_rlo_ah); d_r = double(dfert(mask_rlo_ah) == 2);
        m_o = mu0_2a(mask_ohi_ah); d_o = double(dfert(mask_ohi_ah) == 2);
        df_num_rlo = df_num_rlo + sum(m_r .* d_r);
        df_den_rlo = df_den_rlo + sum(m_r);
        df_num_ohi = df_num_ohi + sum(m_o .* d_o);
        df_den_ohi = df_den_ohi + sum(m_o);
    end

    p_fec_j = FS.p_fec_vec(jj);
    p_unp_j = FS.p_unplan_az(:, :, :, jj);

    % Push each group forward (a, h) -> (a', h') to evaluate exact state-contingent conception flux
    for grp = 1:2
        if grp == 1
            m_g = mu0_2a .* double(mask_rlo_ah);
        else
            m_g = mu0_2a .* double(mask_ohi_ah);
        end
        m_pl  = m_g .* double(dfert == 2);
        m_unp = m_g .* double(dfert == 1);
        mid_unp = reshape(accumarray([a1p(:), II_thz(:)], m_unp(:), [N_ah, 4 * N_z]), [N_ah, 4, N_z]);
        b_pl  = sum(m_pl(:)) * p_fec_j;
        b_un  = sum(sum(sum(mid_unp .* p_unp_j)));
        if grp == 1
            B_plan_rlo = B_plan_rlo + b_pl;
            B_unp_rlo  = B_unp_rlo  + b_un;
        else
            B_plan_ohi = B_plan_ohi + b_pl;
            B_unp_ohi  = B_unp_ohi  + b_un;
        end
    end
end

% Active Stage-1/Stage-2 mass-weighted K_whanau utilization
f12_mass_j = FL.PhaseSharesByAge(:, 2) + FL.PhaseSharesByAge(:, 3);
kwh_active = sum(f12_mass_j .* FS.K_whanau_jf(:, 2)) / max(1e-14, sum(f12_mass_j));
[~, j26]   = min(abs(ages_start - 26.0));
[~, j38]   = min(abs(ages_start - 38.0));

R = struct( ...
    'Profile_ID',          prof_id, ...
    'Region',              reg, ...
    'VFI_Sec',             Out.vfi_sec, ...
    'IG_Iters',            Out.ig_iters, ...
    'MassErr',             FL.MaxMassConservationErr, ...
    'ParousShare',         FL.TotalBirthRateCohort, ...
    'Omega_Childless',     FL.Omega_childless, ...
    'Omega_Unplan',        FL.Omega_unplan, ...
    'MeanAge1st',          FL.MeanAgeFirstBirth, ...
    'MeanAgePlan',         age_plan, ...
    'MeanAgeUnplan',       age_unplan, ...
    'UnplanShare_RentLoH', B_unp_rlo / max(1e-14, B_plan_rlo + B_unp_rlo), ...
    'UnplanShare_OwnHiH',  B_unp_ohi / max(1e-14, B_plan_ohi + B_unp_ohi), ...
    'dFert26_35_RentLoH',  df_num_rlo / max(1e-14, df_den_rlo), ...
    'dFert26_35_OwnHiH',   df_num_ohi / max(1e-14, df_den_ohi), ...
    'Kwh_Age26',           FS.K_whanau_jf(j26, 2), ...
    'Kwh_Age38',           FS.K_whanau_jf(j38, 2), ...
    'Kwh_ActiveMean',      kwh_active, ...
    'LaunchMeanTheta',     sum(FL.M_launch_theta .* th_grid), ...
    'LaunchLowTailShare',  sum(FL.M_launch_theta(th_grid <= 0.80 + 1e-6)), ...
    'PhaseShares',         FL.PhaseSharesByAge);
end

function write_audit_csv_local(csv_path, Rows)
fid = fopen(csv_path, 'w');
cleanupObj = onCleanup(@() fclose(fid));
fprintf(fid, 'Profile_ID,Region,Parous_Share,Omega_Childless,Omega_Unplan,MeanAge1st_Yr,MeanAgePlan_Yr,MeanAgeUnplan_Yr,Unplan_Rent_h1h2,Unplan_Own_h5h7,dFert26_35_Rent_h1h2,dFert26_35_Own_h5h7,Kwh_Age26,Kwh_Age38,Kwh_ActiveMean,LaunchMeanTheta,LaunchLowTailShare,VFI_Sec,MassErr\n');
for k = 1:numel(Rows)
    R = Rows{k};
    fprintf(fid, '%s,%s,%.6f,%.6f,%.6f,%.4f,%.4f,%.4f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.3f,%.3e\n', ...
        R.Profile_ID, R.Region, R.ParousShare, R.Omega_Childless, R.Omega_Unplan, ...
        R.MeanAge1st, R.MeanAgePlan, R.MeanAgeUnplan, R.UnplanShare_RentLoH, R.UnplanShare_OwnHiH, ...
        R.dFert26_35_RentLoH, R.dFert26_35_OwnHiH, R.Kwh_Age26, R.Kwh_Age38, R.Kwh_ActiveMean, ...
        R.LaunchMeanTheta, R.LaunchLowTailShare, R.VFI_Sec, R.MassErr);
end
end

function write_table_2d2_markdown_local(md_path, Rows)
fid = fopen(md_path, 'w');
cleanupObj = onCleanup(@() fclose(fid));
fprintf(fid, '#### Table 2D.2: Wave F2 Mode-1 Endogenous Demographic & `K_whanau` Calibration Audit (`dt = 3`, $J = 27$)\n\n');
fprintf(fid, '| Cohort Profile & Primate Metro | Parous Share ($1 - \\Omega_{\\mathrm{childless}}$) | Childless at 44+ ($\\Omega_{\\mathrm{childless}}$) | Unplanned Birth Share ($\\Omega_{\\mathrm{unplan}}$) | Stratified Unplanned (`h1–h2` Renter vs. `h5–h7` Owner) | Mean Age at 1st Birth (Plan / Unplan) | `K_whanau` (`Age 26` $\\to$ `Age 38`, Active Mean) | Gen-2 Launch $\\bar{\\theta}_c''$ (Low-Tail $\\le 0.80$) |\n');
fprintf(fid, '| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |\n');
for k = 1:numel(Rows)
    R = Rows{k};
    kwh_drop = 100.0 * (R.Kwh_Age38 / max(1e-8, R.Kwh_Age26) - 1.0);
    fprintf(fid, '| **`%s` (`%s`)** | `%.1f%%` | `%.1f%%` | `%.1f%%` | `%.1f%%` vs. `%.1f%%` | `%.2f yr` (`%.1f` / `%.1f`) | `%.3f` $\\to$ `%.3f` (`%+.1f%%`, mean `%.3f`) | `%.4f` (`%.1f%%`) |\n', ...
        R.Profile_ID, R.Region, 100*R.ParousShare, 100*R.Omega_Childless, 100*R.Omega_Unplan, ...
        100*R.UnplanShare_RentLoH, 100*R.UnplanShare_OwnHiH, ...
        R.MeanAge1st, R.MeanAgePlan, R.MeanAgeUnplan, ...
        R.Kwh_Age26, R.Kwh_Age38, kwh_drop, R.Kwh_ActiveMean, ...
        R.LaunchMeanTheta, 100*R.LaunchLowTailShare);
end
fprintf(fid, '\n* Empirical Target Bands (`Auckland` / `GUiNZ` & Stats NZ; `Helsinki` / THL `FBC-1987`): Cohort Parous Share `80%%–84%%` ($\\Omega_{\\mathrm{childless}} \\in [16\\%%, 20\\%%]$), `GUiNZ` Unplanned Share `38%%–42%%` (Nordic universal reproductive/Neuvola baseline `< 22%%`), Mean Age at First Birth `28.5–30.5 yr`.\n');
end

function [Params_out, Grids5D, reg, jDist_init] = load_profile_primate_case_local(Profile_ID, dt_run)
Params = struct('dt', dt_run, 'Profile_ID', Profile_ID);
Skip_Baseline_Solve = true;
Solve_IGW_Baseline_SteadyState;
reg  = Regions{end};
hh_t = ['HH_', reg];

Params_out = Params;
Params_out.G_ece = Params_out.G_ece_stage1;
reg_idx = find(strcmp(fieldnames(Params.Q_reg), hh_t), 1);
Params_out.PTypeWeights = 1.0;
Params_out.u_target_4x5 = [0.0, Params.u_target_4x5(reg_idx, end)];

Grids5D = struct( ...
    'n_d',                      n_d, ...
    'n_a',                      n_a, ...
    'n_z',                      n_z, ...
    'N_j',                      N_j, ...
    'Names_i',                  {Names_i}, ...
    'd_grid',                   d_grid, ...
    'a_grid',                   a_grid, ...
    'z_grid',                   z_grid, ...
    'pi_z',                     pi_z, ...
    'ReturnFn',                 ReturnFn, ...
    'DiscountFactorParamNames', {DiscountFactorParamNames}, ...
    'vfoptions',                vfoptions, ...
    'simoptions',               simoptions);

jDist_init = jequaloneDist.(hh_t);
end
