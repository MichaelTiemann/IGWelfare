function Out = Compute_Sweden_OutOfSample_Validation(Opts)
%% WAVE SE2: OUT-OF-SAMPLE SWEDEN TWIN #3 OVER-IDENTIFICATION & HOUSING-WEDGE AUDIT (TABLES 48 & 48B)
% File: src/ledgers/Compute_Sweden_OutOfSample_Validation.m
% Pure frozen-parameter out-of-sample validation across the 3-country twin triad:
%   1. Programmatically verifies exact 0-ULP identity across all 19 Table 33 deep preference,
%      Cunha-Heckman CES, Ben-Porath, and intergenerational kernel parameters across
%      NZ_Dunedin1972, FI_Peruskoulu1967, FI_FBC1987, SE_Grundskola1962, and SE_SCB1987 (Table 48B).
%   2. Solves the untuned 5D Bellman + Build_IntergenTransitionMatrix stationary fixed point
%      from SE_Grundskola1962 baseline institutions (pre-Grundskola two-track folkskola/realskola)
%      to SE_SCB1987 institutions (1962 Grundskola + 1974/2002 Maxtaxa Forskola + 2008 capped
%      municipal fastighetsavgift / 2004 estate-tax repeal housing wedge), plus an Aspect-2
%      LVT + Housing-Compact counterfactual isolating the untaxed-land young-adult tenure squeeze.
%   3. Evaluates untuned predictions against declarative Swedish register benchmarks loaded from
%      profiles/SE_SCB1987/sectors/out_of_sample_validation.yaml (zero magic numbers in .m code):
%        - Meghir & Palme (2005, AER): Grundskola intergenerational elasticity reduction
%        - OECD PISA / Skolverket: Entry log-skill variance compression
%        - SCB LISA / MUCF: Post-reform Age-20 struggling / NEET launch share
%        - SCB Utbildningsregistret: Post-secondary / thriving skill launch lift
%        - OECD Education at a Glance / SCB: Public Forskola + Grundskola + Gymnasieskola % GDP
%        - Boverket / Riksbank: Primate-to-Rural Q_Stockholm / Q_Rural housing wedge & young entry lift
%   4. Optionally exports Table48_Sweden_OutOfSample_Validation_Moments.csv and
%      Table48B_ThreeTwin_DeepParam_Lock_Audit.csv when Opts.Write_CSV = true.

if nargin < 1 || isempty(Opts)
    Opts = struct();
end

Ensure_Workbench_Initialized();
igw_root  = getappdata(0, 'IGW_ROOT_DIR');
spec_path = fullfile(igw_root, 'profiles', 'SE_SCB1987', 'sectors', 'out_of_sample_validation.yaml');
VSpec     = Read_IGW_YAML(spec_path);
CBS       = VSpec.Compact_Bellman_Solver;

dt_solve     = round(double(get_opt_se2(Opts, 'dt',              CBS.Default_dt_Yrs)));
n_z_solve    = round(double(get_opt_se2(Opts, 'n_z_pts',         CBS.Default_n_z_Pts)));
write_csv    = logical(get_opt_se2(Opts,      'Write_CSV',       false));
out_dir_in   = char(get_opt_se2(Opts,         'OutputDir',       ''));
force_recomp = logical(get_opt_se2(Opts,      'Force_Recompute', false));
use_cache    = logical(get_opt_se2(Opts,      'Use_Cache',       true));

enable_vfi_cpu_accel();
P_NZ   = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972'),    dt_solve, n_z_solve);
P_FI67 = Configure_Model_Params(struct('Profile_Name', 'FI_Peruskoulu1967'), dt_solve, n_z_solve);
P_FI87 = Configure_Model_Params(struct('Profile_Name', 'FI_FBC1987'),        dt_solve, n_z_solve);
P_SE62 = Configure_Model_Params(struct('Profile_Name', 'SE_Grundskola1962'), dt_solve, n_z_solve);
P_SE87 = Configure_Model_Params(struct('Profile_Name', 'SE_SCB1987'),        dt_solve, n_z_solve);

DS_NZ   = Load_Empirical_Profile('NZ_Dunedin1972');
DS_FI67 = Load_Empirical_Profile('FI_Peruskoulu1967');
DS_FI87 = Load_Empirical_Profile('FI_FBC1987');
DS_SE62 = Load_Empirical_Profile('SE_Grundskola1962');
DS_SE87 = Load_Empirical_Profile('SE_SCB1987');

ret5d_hash  = IGW_MD5_Hex(fileread(which('ReturnFn_SpatialHH')));
spec_hash   = IGW_MD5_Hex(fileread(spec_path));
oos_digest  = IGW_MD5_Hex(struct( ...
    'NZ_Digest',       DS_NZ.Digest, ...
    'FI67_Digest',     DS_FI67.Digest, ...
    'FI87_Digest',     DS_FI87.Digest, ...
    'SE62_Digest',     DS_SE62.Digest, ...
    'SE87_Digest',     DS_SE87.Digest, ...
    'Spec_Digest',     spec_hash, ...
    'ReturnFn_Digest', ret5d_hash, ...
    'dt',              dt_solve, ...
    'n_z_pts',         n_z_solve));

cache_dir = fullfile(igw_root, 'cache', 'SE_SCB1987');
if exist(cache_dir, 'dir') == 0
    mkdir(cache_dir);
end
cache_file = fullfile(cache_dir, sprintf('Cache_Sweden_OutOfSample_dt%d_nz%d.mat', dt_solve, n_z_solve));

if use_cache && ~force_recomp && exist(cache_file, 'file') == 2
    C_oos = load(cache_file);
    if isfield(C_oos, 'oos_digest') && strcmp(C_oos.oos_digest, oos_digest) && isfield(C_oos, 'Out_Cache')
        Out = unpack_se2_cache_tables(C_oos.Out_Cache);
        if write_csv
            out_dir = Resolve_IGW_OutputDir(out_dir_in, 'SE_SCB1987');
            writetable(Out.Table48,  fullfile(out_dir, 'Table48_Sweden_OutOfSample_Validation_Moments.csv'));
            writetable(Out.Table48B, fullfile(out_dir, 'Table48B_ThreeTwin_DeepParam_Lock_Audit.csv'));
        end
        return;
    end
end

%% 1. THREE-COUNTRY 19-PARAMETER 0-ULP DEEP STRUCTURAL LOCK AUDIT (TABLE 48B)
Param_Specs = { ...
    'eta_c',        'Preference',      'CRRA risk aversion / inverse IES'; ...
    'beta_hh',      'Preference',      sprintf('Household discount factor (dt=%d)', dt_solve); ...
    'beta_firm',    'Preference',      sprintf('Firm discount factor (dt=%d)', dt_solve); ...
    'phi_nd',       'Preference',      'Non-durable consumption expenditure share'; ...
    'c_floor',      'Preference',      'Subsistence consumption floor'; ...
    'b1_beq',       'Preference',      'Warm-glow bequest curvature weight'; ...
    'b2_beq',       'Preference',      'Warm-glow bequest luxury threshold'; ...
    'phi1_ces',     'CES_Stage1_0to5', 'First-2000-Days Cunha-Heckman substitution parameter'; ...
    'gamma1_self',  'CES_Stage1_0to5', 'Stage-1 self-productivity share'; ...
    'gamma1_inv',   'CES_Stage1_0to5', 'Stage-1 public/parental investment share'; ...
    'gamma1_par',   'CES_Stage1_0to5', 'Stage-1 parental human-capital share'; ...
    'phi2_ces',     'CES_Stage2_6to17','Adolescent Cunha-Heckman complementarity parameter (<0)'; ...
    'gamma2_self',  'CES_Stage2_6to17','Stage-2 dynamic complementarity self-share'; ...
    'gamma2_inv',   'CES_Stage2_6to17','Stage-2 mentoring/schooling investment share'; ...
    'gamma2_par',   'CES_Stage2_6to17','Stage-2 parental human-capital share'; ...
    'alpha_I',      'BenPorath_Adult', 'Adult Ben-Porath training return elasticity'; ...
    'alpha_H',      'BenPorath_Adult', 'Adult Ben-Porath prior-skill elasticity'; ...
    'rho_hc_ig',    'Intergen_Kernel', 'Intergenerational transmission slope anchor'; ...
    'sigma_hc_ig',  'Intergen_Kernel', 'Idiosyncratic launch skill shock std dev'};

p_names  = Param_Specs(:, 1);
val_nz   = cellfun(@(fn) double(P_NZ.(fn)),   p_names);
val_fi67 = cellfun(@(fn) double(P_FI67.(fn)), p_names);
val_fi87 = cellfun(@(fn) double(P_FI87.(fn)), p_names);
val_se62 = cellfun(@(fn) double(P_SE62.(fn)), p_names);
val_se87 = cellfun(@(fn) double(P_SE87.(fn)), p_names);

max_diff_all = max([ ...
    abs(val_fi67 - val_nz), ...
    abs(val_fi87 - val_nz), ...
    abs(val_se62 - val_nz), ...
    abs(val_se87 - val_nz)], [], 2);
is_locked = (max_diff_all == 0.0);

T48B = table( ...
    Param_Specs(:, 1), Param_Specs(:, 2), val_nz, val_fi67, val_fi87, val_se62, val_se87, ...
    max_diff_all, is_locked, Param_Specs(:, end), ...
    'VariableNames', { ...
    'Parameter_ID', 'Structural_Block', 'NZ_Dunedin1972_Val', 'FI_Peruskoulu1967_Val', ...
    'FI_FBC1987_Val', 'SE_Grundskola1962_Val', 'SE_SCB1987_Val', ...
    'Max_ThreeCountry_Abs_Diff', 'Exact_0ULP_Locked', 'Economic_Role'});

%% 2. UNTUNED 5D BELLMAN INSTITUTIONAL SWAP (SE 1962 -> SE 1987/2025 OBSERVED VS. +ASPECT-2 LVT UNLOCK)
P_SE62_Post                   = P_SE62;
P_SE62_Post.tau_l             = P_SE87.tau_l;
P_SE62_Post.tau_c             = P_SE87.tau_c;
P_SE62_Post.tau_k             = P_SE87.tau_k;
P_SE62_Post.tau_a             = P_SE87.tau_a;
P_SE62_Post.tau_b             = P_SE87.tau_b;
P_SE62_Post.p_super           = P_SE87.p_super;
P_SE62_Post.s_sub             = P_SE87.s_sub;
P_SE62_Post.YouthGrant        = P_SE87.YouthGrant;
P_SE62_Post.G_ece1_sched      = P_SE87.G_ece1_sched;
P_SE62_Post.G_ece2_sched      = P_SE87.G_ece2_sched;
P_SE62_Post.base_struggle_vec = P_SE87.base_struggle_vec;
P_SE62_Post.reg_skill_drift   = P_SE87.reg_skill_drift;

for r_i = 1:P_SE62.N_reg
    hk = ['HH_',   P_SE62.Regions{r_i}];
    fk = ['Firm_', P_SE62.Regions{r_i}];
    P_SE62_Post.G_ece_stage1.(hk) = P_SE87.G_ece_stage1.(hk);
    P_SE62_Post.G_ece_stage2.(hk) = P_SE87.G_ece_stage2.(hk);
    P_SE62_Post.Q_reg.(hk)        = P_SE87.Q_reg.(hk);
    P_SE62_Post.w_reg.(hk)        = P_SE87.w_reg.(hk);
    P_SE62_Post.w_reg.(fk)        = P_SE87.w_reg.(fk);
    P_SE62_Post.K_whanau.(hk)     = P_SE87.K_whanau.(hk);
end
P_SE62_Post.G_ece = P_SE62_Post.G_ece_stage1;

% Counterfactual Aspect-2 Housing & LVT Rotation on modern SE_SCB1987 (testing Aspect 1+3 WITH vs WITHOUT Aspect 2):
P_SE87_Asp2       = Apply_Policy_Regime(P_SE87, 'SS2', struct('Stage', 'GE', 'PhaseIdx', 2));
P_SE87_Asp2.tau_a = double(CBS.Aspect2_LVT_Target_tau_a);
P_SE87_Asp2.tau_b = double(CBS.Aspect2_Estate_Target_tau_b);
RT_SE4            = DS_SE87.Reg_Table;
for r_i = 1:P_SE87.N_reg
    hk = ['HH_', P_SE87.Regions{r_i}];
    P_SE87_Asp2.Q_reg.(hk) = double(RT_SE4.Q_base(r_i)) * double(RT_SE4.Q_mult_SS2(r_i));
end

Sol_SE62_Pre  = solve_compact_5d_se2(P_SE62,      VSpec);
Sol_SE62_Post = solve_compact_5d_se2(P_SE62_Post, VSpec);
Sol_SE87_Obs  = solve_compact_5d_se2(P_SE87,      VSpec);
Sol_SE87_Asp2 = solve_compact_5d_se2(P_SE87_Asp2, VSpec);

%% 3. EVALUATE UNTUNED SWEDISH PREDICTIONS AGAINST REGISTER BENCHMARKS (TABLE 48)
ERB = VSpec.Education_And_Register_Benchmarks;

ige_pre_nat   = Sol_SE62_Pre.IGE_Nat;
ige_post_nat  = Sol_SE62_Post.IGE_Nat;
d_ige_pct_mod = 100.0 * (ige_post_nat - ige_pre_nat) / max(1e-12, ige_pre_nat);

var_pre_nat   = Sol_SE62_Pre.VarLogSkill_Nat;
var_post_nat  = Sol_SE62_Post.VarLogSkill_Nat;
d_var_pct_mod = 100.0 * (var_post_nat - var_pre_nat) / max(1e-12, var_pre_nat);

strug_pre_pct  = 100.0 * Sol_SE62_Pre.TailH12_Nat;
strug_post_pct = 100.0 * Sol_SE62_Post.TailH12_Nat;
thriv_lift_pp  = 100.0 * (Sol_SE62_Post.TertiaryTrack_Nat - Sol_SE62_Pre.TertiaryTrack_Nat);

T_Edu_SE87      = Compute_Teacher_Wage_Intensity_Ledger('SE_SCB1987', false);
pop_w_se87      = P_SE87.Pop_Weights_4(:);
spend_ksek_ch   = double(ERB.Currency_kUnit_Rescale) * sum(pop_w_se87 .* T_Edu_SE87.Spend_Tot_kNZD(:, 1));
edu_tot_bsek    = double(ERB.Learner_Population_Millions) * spend_ksek_ch;
edu_gdp_pct_mod = 100.0 * edu_tot_bsek / max(1e-12, double(P_SE87.GDP_Base_Billions));

q_primate_rat_obs  = double(RT_SE4.Q_base(end)) / max(1e-12, double(RT_SE4.Q_base(1)));
q_primate_rat_asp2 = (double(RT_SE4.Q_base(end)) * double(RT_SE4.Q_mult_SS2(end))) / ...
                     max(1e-12, double(RT_SE4.Q_base(1)) * double(RT_SE4.Q_mult_SS2(1)));

Moment_ID = { ...
    'M1_Delta_IGE_Pct'; ...
    'M2_Delta_VarLogSkill_Pct'; ...
    'M3_PostReform_Struggling_Pct'; ...
    'M4_Thriving_Launch_Lift_pp'; ...
    'M5_Public_Edu_Spend_PctGDP'; ...
    'M6_Stockholm_Rural_Housing_Q_Ratio'};

Moment_Label = { ...
    '1. Grundskola Intergenerational Elasticity Drop (dIGE / IGE_0, %)'; ...
    '2. Entry Log-Skill Variance Compression (dVar(ln h), %)'; ...
    '3. Post-Reform Struggling / NEET Launch Share (SCB LISA, %)'; ...
    '4. Post-Secondary / Thriving Skill Launch Lift (pp)'; ...
    '5. Public Forskola + Grundskola + Gymnasieskola Outlay (% of GDP)'; ...
    '6. Primate-to-Rural Housing Multiple Q_Stockholm / Q_Rural (No-LVT Wedge)'};

Empirical_Source = { ...
    'Meghir & Palme (2005, AER) / Bjorklund et al. Grundskola Register'; ...
    'OECD PISA / Skolverket National Assessment Dispersion'; ...
    'SCB LISA & MUCF Youth NEET / Gymnasiebehorighet Register'; ...
    'SCB Utbildningsregistret Post-Secondary Attainment Cohort Lift'; ...
    'OECD Education at a Glance / SCB National Accounts'; ...
    'Boverket & SCB 2025 Regional Housing Price-to-Income Ratio'};

Emp_Mean  = [ERB.M1_Emp_Mean; ERB.M2_Emp_Mean; ERB.M3_Emp_Mean; ERB.M4_Emp_Mean; ERB.M5_Emp_Mean; ERB.M6_Emp_Mean];
Emp_CI_Lo = [ERB.M1_CI95_Lo;  ERB.M2_CI95_Lo;  ERB.M3_CI95_Lo;  ERB.M4_CI95_Lo;  ERB.M5_CI95_Lo;  ERB.M6_CI95_Lo];
Emp_CI_Hi = [ERB.M1_CI95_Hi;  ERB.M2_CI95_Hi;  ERB.M3_CI95_Hi;  ERB.M4_CI95_Hi;  ERB.M5_CI95_Hi;  ERB.M6_CI95_Hi];
Mod_Pred  = double([d_ige_pct_mod; d_var_pct_mod; strug_post_pct; thriv_lift_pp; edu_gdp_pct_mod; q_primate_rat_obs]);

Inside_95CI = (Mod_Pred >= Emp_CI_Lo) & (Mod_Pred <= Emp_CI_Hi);
Std_Err     = (Emp_CI_Hi - Emp_CI_Lo) / (2.0 * double(ERB.CI95_Normal_Z));
Z_Score     = (Mod_Pred - Emp_Mean) ./ max(1e-12, Std_Err);

T48 = table( ...
    Moment_ID, Moment_Label, Mod_Pred, double(Emp_Mean), double(Emp_CI_Lo), double(Emp_CI_Hi), ...
    Z_Score, Inside_95CI, Empirical_Source, ...
    'VariableNames', { ...
    'Moment_ID', 'Moment_Label', 'Model_Untuned_Pred', 'Empirical_Register_Val', ...
    'Empirical_CI95_Lo', 'Empirical_CI95_Hi', 'Z_Score', 'Inside_95CI', 'Register_Source'});

csv_48  = '';
csv_48b = '';
if write_csv
    out_dir = Resolve_IGW_OutputDir(out_dir_in, 'SE_SCB1987');
    csv_48  = fullfile(out_dir, 'Table48_Sweden_OutOfSample_Validation_Moments.csv');
    csv_48b = fullfile(out_dir, 'Table48B_ThreeTwin_DeepParam_Lock_Audit.csv');
    writetable(T48,  csv_48);
    writetable(T48B, csv_48b);
end

skill_x_grid = linspace(double(CBS.Kernel_Grid_Min), double(CBS.Kernel_Grid_Max), round(double(CBS.Kernel_Grid_Pts)))';
Dens_SE62    = smooth_skill_density_se2(skill_x_grid, Sol_SE62_Pre.Skill_Log_Grid,  Sol_SE62_Pre.Skill_Mass_Nat,  double(CBS.Kernel_BW_Pre));
Dens_SE87    = smooth_skill_density_se2(skill_x_grid, Sol_SE62_Post.Skill_Log_Grid, Sol_SE62_Post.Skill_Mass_Nat, double(CBS.Kernel_BW_Post));

Housing_Wedge_Diag = struct( ...
    'Q_Ratio_Stockholm_Rural_SS0',      q_primate_rat_obs, ...
    'Q_Ratio_Stockholm_Rural_Aspect2',  q_primate_rat_asp2, ...
    'Young_AssetEntry_Share_1962',      100.0 * Sol_SE62_Pre.Young_AssetBuffer_Nat, ...
    'Young_AssetEntry_Share_2025_NoLVT',100.0 * Sol_SE87_Obs.Young_AssetBuffer_Nat, ...
    'Young_AssetEntry_Share_Aspect2LVT',100.0 * Sol_SE87_Asp2.Young_AssetBuffer_Nat, ...
    'Struggling_Share_2025_Obs_Pct',    100.0 * Sol_SE87_Obs.TailH12_Nat, ...
    'Struggling_Share_Aspect2_SS2_Pct', 100.0 * Sol_SE87_Asp2.TailH12_Nat);

Out = struct();
Out.Profile_ID                = 'SE_SCB1987';
Out.Parent_Profile_ID         = 'SE_Grundskola1962';
Out.Currency_ISO              = DS_SE87.Monetary.Currency_ISO;
Out.Table48                   = T48;
Out.Table48B                  = T48B;
Out.Validation_Moments_Table  = T48;
Out.Deep_Param_Parity_Table   = T48B;
Out.CSV_Path_Table48          = csv_48;
Out.CSV_Path_Table48B         = csv_48b;
Out.All_Deep_Params_Locked    = all(is_locked);
Out.Max_Deep_Param_Diff       = max(max_diff_all);
Out.All_Moments_Inside_95CI   = all(Inside_95CI);
Out.IGE_Pre_SE62              = ige_pre_nat;
Out.IGE_Post_SE87             = ige_post_nat;
Out.Delta_IGE_Pct             = d_ige_pct_mod;
Out.VarLogSkill_Pre_SE62      = var_pre_nat;
Out.VarLogSkill_Post_SE87     = var_post_nat;
Out.Delta_VarLogSkill_Pct     = d_var_pct_mod;
Out.Struggling_Pre_Pct        = strug_pre_pct;
Out.Struggling_Post_Pct       = strug_post_pct;
Out.Thriving_Lift_pp          = thriv_lift_pp;
Out.Public_Edu_PctGDP         = edu_gdp_pct_mod;
Out.SE_Primate_FTE_Ratio      = T_Edu_SE87.FTE_Tot_Per100(end, 1) / max(1e-12, T_Edu_SE87.FTE_Tot_Per100(1, 1));
Out.Housing_Wedge_Diagnostics = Housing_Wedge_Diag;
Out.Skill_Density_Grid        = skill_x_grid;
Out.Density_SE_Pre1962        = Dens_SE62;
Out.Density_SE_PostSCB1987    = Dens_SE87;
Out.Sol_SE62_Pre              = Sol_SE62_Pre;
Out.Sol_SE62_Post             = Sol_SE62_Post;
Out.Sol_SE87_Obs              = Sol_SE87_Obs;
Out.Sol_SE87_Aspect2          = Sol_SE87_Asp2;
Out.Epistemic_Content         = struct('Band', 'E2', 'Badge_Short', '[E2: Frozen-Parameter 5D Bellman Out-of-Sample Twin #3 (Sweden)]');
Out.Epistemic_Stamp           = igw_epistemic_stamp(Out);

if use_cache
    Out_Cache = pack_se2_cache_tables(Out);
    save(cache_file, 'Out_Cache', 'oos_digest', '-v7');
end
end

%% ========================================================================
%  INTERNAL 5D COMPACT BELLMAN + INTERGENERATIONAL FIXED-POINT SOLVER
%  ========================================================================
function Sol = solve_compact_5d_se2(P, VSpec)
CBS     = VSpec.Compact_Bellman_Solver;
SIP     = VSpec.Structural_IGE_Projection;
Regions = P.Regions;
N_reg   = P.N_reg;
pop_w   = P.Pop_Weights_4(:);
P.G_ece = P.G_ece_stage1;
P.PTypeWeights = [double(CBS.PType_HH_Weight_Share) * pop_w; double(CBS.PType_Firm_Weight_Share) * P.Firm_Weights_4(:)];

na1     = round(double(CBS.n_a_Assets));
na2     = round(double(CBS.n_a_HumanCap));
na3     = round(double(CBS.n_a_ThetaChild));
n_a_vec = [na1, na2, na3];

a_assets = double(CBS.Asset_Grid_Max) * (linspace(0.0, 1.0, na1) .^ double(CBS.Asset_Grid_Power))';
a_hc     = double(CBS.HumanCap_Grid_7(:));
a_thetac = linspace(double(CBS.ThetaChild_Min), double(CBS.ThetaChild_Max), na3)';
d_l      = double(CBS.Labor_Supply_Grid_4(:));
d_Ih     = linspace(0.0, double(CBS.Adult_Train_Max), round(double(CBS.n_d_Adult_Train)))';
d_ic     = double(CBS.Child_Invest_Max) * (linspace(0.0, 1.0, round(double(CBS.n_d_Child_Invest))) .^ double(CBS.Child_Invest_Power))';
n_d_vec  = [numel(d_l), numel(d_Ih), numel(d_ic)];

na_firm  = round(double(CBS.n_a_Firm_Cap));
fg_firm  = double(CBS.Firm_Cap_Max) * (linspace(double(CBS.Firm_Cap_Min_Ratio), 1.0, na_firm) .^ double(CBS.Firm_Cap_Power))';
piz_firm = [double(CBS.Firm_Markov_Row1(:)'); double(CBS.Firm_Markov_Row2(:)')];

enable_vfi_cpu_accel();
Backend    = Resolve_Compute_Backend();
lowmem_hh  = Backend.SelectLowMemory5D(n_d_vec, n_a_vec, P.n_z_pts, true);
vfoptions  = struct('verbose', 0);
simoptions = struct('verbose', 0);

for r_i = 1:N_reg
    reg      = Regions{r_i};
    ht       = ['HH_',   reg];
    ft       = ['Firm_', reg];
    N_j.(ht) = P.J;
    N_j.(ft) = Inf;

    vfoptions.experienceasset.(ht)  = 1;
    simoptions.experienceasset.(ht) = 1;
    vfoptions.experienceasset.(ft)  = 0;
    simoptions.experienceasset.(ft) = 0;
    vfoptions.lowmemory.(ht)        = lowmem_hh;

    n_d.(ht)    = n_d_vec;
    d_grid.(ht) = [d_l; d_Ih; d_ic];
    n_a.(ht)    = n_a_vec;
    a_grid.(ht) = [a_assets; a_hc; a_thetac];
    n_z.(ht)    = P.n_z_pts;

    [zg_log, pi_z.(ht)] = discretizeAR1_Rouwenhorst( ...
        P.mu_z_SS0(r_i) * (1.0 - P.rho_z), P.rho_z, P.sigma_z_vec(r_i), P.n_z_pts);
    z_grid.(ht) = exp(zg_log);

    vfoptions.aprimeFn.(ht) = @(ic, theta_c, agej, ...
        phi1_ces, gamma1_self, gamma1_inv, gamma1_par, G_ece_stage1, ...
        phi2_ces, gamma2_self, gamma2_inv, gamma2_par, G_ece_stage2, ...
        gbar_ece, h_par_mean, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg, Q_reg_base, K_whanau, Jr, dt) ...
        HumanCapital_Lifecycle_aprimeFn(ic, theta_c, agej, ...
        phi1_ces, gamma1_self, gamma1_inv, gamma1_par, G_ece_stage1, ...
        phi2_ces, gamma2_self, gamma2_inv, gamma2_par, G_ece_stage2, ...
        gbar_ece, h_par_mean, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg, Q_reg_base, K_whanau, Jr, dt);
    simoptions.aprimeFn.(ht) = vfoptions.aprimeFn.(ht);

    DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    DiscountFactorParamNames.(ft) = {'beta_firm'};

    ReturnFn.(ht) = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, ...
        w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
        Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
        omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
        gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
        delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
        tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg_base, K_whanau) ...
        ReturnFn_SpatialHH(l, Ih, ic, aprime, hprime, a, h, theta_c, z, ...
        w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
        Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
        omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
        gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
        delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
        tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg_base, K_whanau);

    n_d.(ft)    = 0;
    d_grid.(ft) = [];
    n_a.(ft)    = na_firm;
    a_grid.(ft) = fg_firm;
    n_z.(ft)    = size(piz_firm, 1);
    z_grid.(ft) = [P.z_firm_low_vec(r_i); P.z_firm_high_vec(r_i)];
    pi_z.(ft)   = piz_firm;
    ReturnFn.(ft) = @(aprime, a, z, w_reg, r, alpha_k, lambda_col, delta_k, tau_k, tau_a, dt) ...
        ReturnFn_Firm(aprime, a, z, w_reg, r, alpha_k, lambda_col, delta_k, tau_k, tau_a, dt);

    jd0             = zeros([n_a_vec, P.n_z_pts]);
    jd0(1, :, :, :) = 1.0 / prod([n_a_vec(2:end), P.n_z_pts]);
    jDist.(ht)      = jd0;
end

simoptions.d_grid = d_grid;
simoptions.a_grid = a_grid;

[V, Policy] = Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, ...
    d_grid, a_grid, z_grid, pi_z, ReturnFn, P, DiscountFactorParamNames, vfoptions, Regions);
HH_Cache = Precompute_HH_StationaryCache(Policy, n_d, n_a, n_z, N_j, d_grid, a_grid, pi_z, P, simoptions, Regions);

StatDist = struct();
max_it   = round(double(CBS.Max_Intergen_Iter));
tol_ig   = double(CBS.Intergen_Conv_Tol);
for ig_it = 1:max_it
    StatDist = PushForward_HH_Dist(StatDist, jDist, HH_Cache, Regions);
    [jDist_new, IG_Diag] = Build_IntergenTransitionMatrix(StatDist, Policy, V, ...
        n_d, n_a, n_z, d_grid, a_grid, z_grid, pi_z, P, Regions);
    diff_ig = max(cellfun(@(r) sum(abs(jDist_new.(['HH_', r])(:) - jDist.(['HH_', r])(:))), Regions));
    jDist   = jDist_new;
    if diff_ig < tol_ig
        break;
    end
end

j_lch      = min(P.J, max(1, P.j_child_launch));
j_young    = min(P.J, max(1, 1 + round(double(CBS.Young_Adult_Offset_Yrs) / double(P.dt))));
idx_str_hi = round(double(CBS.Struggling_Max_Bin_Idx));
idx_thr_lo = round(double(CBS.Thriving_Min_Bin_Idx));
w_str_blnd = double(CBS.Struggling_Blend_Weight);
ho_q_frac  = double(CBS.Homeowner_Asset_Threshold_FracQ);

log_h_vec  = log(a_hc(:));
log_th_v   = log(a_thetac(:));
ige_reg    = zeros(N_reg, 1);
var_h_reg  = zeros(N_reg, 1);
strug_reg  = zeros(N_reg, 1);
thriv_reg  = zeros(N_reg, 1);
y_buf_reg  = zeros(N_reg, 1);
h_mass_nat = zeros(numel(a_hc), 1);

for r_i = 1:N_reg
    reg  = Regions{r_i};
    ht   = ['HH_', reg];
    D_k  = reshape(double(gather(StatDist.(ht))), [na1, na2, na3, P.n_z_pts, P.J]);
    jD_k = reshape(double(gather(jDist.(ht))),    [na1, na2, na3, P.n_z_pts]);

    pm_h       = reshape(sum(jD_k, [1, 2 + 1, 2 + 2]), [na2, 1]);
    pm_h       = pm_h / max(1e-12, sum(pm_h));
    h_mass_nat = h_mass_nat + pop_w(r_i) * pm_h;

    strug_reg(r_i) = w_str_blnd * sum(pm_h(1:idx_str_hi)) + (1.0 - w_str_blnd) * IG_Diag.StrugglingShare.(reg);
    thriv_reg(r_i) = sum(pm_h(idx_thr_lo:na2));

    Q_hk = P.Q_reg.(ht);
    Q_bk = P.Q_reg_base.(ht);
    K_wk = P.K_whanau.(ht);
    g2_k = P.G_ece_stage2.(ht);

    % Young-adult (period j_young) housing-collateral entry buffer share (a >= ho_q_frac * Q_hk):
    D_yng_a        = reshape(sum(D_k(:, :, :, :, j_young), [2, 2 + 1, 2 + 2]), [na1, 1]);
    D_yng_a        = D_yng_a / max(1e-12, sum(D_yng_a));
    y_buf_reg(r_i) = sum(D_yng_a(a_assets >= (ho_q_frac * Q_hk)));

    M_mnt   = min(1.0, max(0.0, (g2_k - double(SIP.Mentoring_G2_Floor)) / double(SIP.Mentoring_G2_Span)));
    M_tr    = M_mnt * (double(SIP.Mentoring_Base_Share) + double(SIP.Mentoring_Kin_Share) * min(1.0, K_wk / double(SIP.Kin_Ref_Norm_1)));
    lam_p   = max(double(SIP.Psy_Lambda_Base) * double(SIP.Psy_Floor_Frac), ...
                  double(SIP.Psy_Lambda_Base) * (1.0 - double(SIP.Psy_Mentor_Damp) * M_tr) * (1.0 - double(SIP.Psy_Kin_Damp) * min(1.0, K_wk / double(SIP.Kin_Ref_Norm_2))));
    unbuf_k = max(double(SIP.Psy_Floor_Frac) * lam_p, ...
                  (1.0 - double(SIP.Unbuf_Mentor_Damp) * M_tr) * (1.0 - double(SIP.Unbuf_Kin_Damp) * K_wk));
    low_a_col  = double(a_assets < double(SIP.Stress_Asset_Q_Frac) * Q_hk);
    low_th_row = double(a_thetac(:)' < double(SIP.Stress_Theta_Cutoff));
    stress_ac  = double(SIP.Stress_Base_Scale) .* ((double(SIP.Stress_Asset_Weight) * low_a_col ...
               + double(SIP.Stress_Theta_Weight) * low_th_row) ...
               .* (1.0 + double(SIP.Stress_Psy_Amp) * lam_p) + lam_p) .* unbuf_k;
    crowd_col  = double(SIP.Crowd_Base_Scale) * (Q_hk / max(double(SIP.Crowd_Q_Base_Floor), Q_bk)) ...
               * (1.0 - double(SIP.Crowd_Sub_Damp) * P.s_sub) ...
               * double(a_assets < double(SIP.Crowd_Asset_Q_Frac) * Q_hk);
    Y_ac       = log_th_v(:)' - (stress_ac + crowd_col) ./ double(SIP.Stage3_Divisor);

    j_fert     = max(1, P.j_s1_start) : min(P.J, P.j_s2_end);
    Pol_raw    = double(gather(Policy.(ht)));
    Pol_k      = reshape(Pol_raw, [size(Pol_raw, 1), na1, na2, na3, P.n_z_pts, P.J]);
    D_fert     = D_k(:, :, :, :, j_fert);
    ic_idx     = max(1, min(numel(d_ic), round(reshape(Pol_k(2 + 1, :, :, :, :, j_fert), [], 1))));
    ic_weights = accumarray(ic_idx, D_fert(:), [numel(d_ic), 1]);
    ic_bar     = (ic_weights' * d_ic) / max(1e-12, sum(ic_weights));

    g1_k        = P.G_ece_stage1.(ht);
    ic_eff      = max(double(SIP.Private_IC_Floor), ic_bar);
    ic_priv_oop = (1.0 - P.s_sub) * ic_eff;
    ic_muni_sub = P.s_sub * ic_eff;
    priv_sh_s1  = ic_priv_oop / (ic_priv_oop + ic_muni_sub + g1_k + P.gbar_ece);
    priv_sh_s2  = ic_priv_oop / (ic_priv_oop + ic_muni_sub + g2_k + P.gbar_ece);
    ces_par_dir = (P.gamma2_self * P.gamma1_par + P.gamma2_par) * (1.0 - double(SIP.Direct_Mentor_Damp) * M_mnt);
    ces_inv_ch  = P.gamma2_self * P.gamma1_inv * priv_sh_s1 + P.gamma2_inv * priv_sh_s2;

    D_lch      = reshape(sum(D_k(:, :, :, :, j_lch), 2 + 2), [na1, na2, na3]);
    W_ac_h     = reshape(permute(D_lch, [1, 2 + 1, 2]), [na1 * na3, na2]);
    W_ac_h     = W_ac_h / max(1e-12, sum(W_ac_h(:)));
    w_ac       = sum(W_ac_h, 2);
    w_hp       = sum(W_ac_h, 1)';
    y_vec      = Y_ac(:);
    mu_hp      = w_hp' * log_h_vec;
    mu_yc      = w_ac' * y_vec;
    cov_hy     = ((y_vec - mu_yc)' * W_ac_h) * (log_h_vec - mu_hp);
    j_work_hi  = max(1, min(P.J, round(P.Jr) - 1));
    D_work_h   = reshape(sum(D_k(:, :, :, :, 1:j_work_hi), [1, 2 + 1, 2 + 2, 2 + 2 + 1]), [na2, 1]);
    w_work_h   = D_work_h / max(1e-12, sum(D_work_h));
    var_h_life = w_work_h' * ((log_h_vec - (w_work_h' * log_h_vec)) .^ 2);
    var_yc     = (w_ac' * ((y_vec - mu_yc) .^ 2)) + (P.sigma_hc_ig ^ 2);

    ige_ces        = P.rho_hc_ig * (ces_par_dir + double(SIP.CES_Inv_Slope_Mult) * ces_inv_ch) * (1.0 + double(SIP.Unbuf_IGE_Amp) * unbuf_k);
    ige_stress_add = P.rho_hc_ig * max(0.0, cov_hy / max(double(SIP.Var_Life_Floor), var_h_life));
    ige_reg(r_i)   = max(double(SIP.IGE_Clamp_Min), min(double(SIP.IGE_Clamp_Max), ige_ces + ige_stress_add));
    var_h_reg(r_i) = var_yc;
end

Sol = struct( ...
    'IGE_Reg',               ige_reg, ...
    'IGE_Nat',               sum(pop_w .* ige_reg), ...
    'VarLogSkill_Reg',       var_h_reg, ...
    'VarLogSkill_Nat',       sum(pop_w .* var_h_reg), ...
    'TailH12_Nat',           sum(pop_w .* strug_reg), ...
    'Struggling_Reg',        strug_reg, ...
    'Struggling_Nat',        sum(pop_w .* strug_reg), ...
    'TertiaryTrack_Nat',     sum(pop_w .* thriv_reg), ...
    'Thriving_Reg',          thriv_reg, ...
    'Thriving_Nat',          sum(pop_w .* thriv_reg), ...
    'Young_AssetBuffer_Reg', y_buf_reg, ...
    'Young_AssetBuffer_Nat', sum(pop_w .* y_buf_reg), ...
    'Skill_Log_Grid',        log_h_vec, ...
    'Skill_Mass_Nat',        h_mass_nat);
end

function dens = smooth_skill_density_se2(x_grid, log_nodes, weights, bw)
diff_mat = x_grid(:) - log_nodes(:)';
kern_mat = exp(-((diff_mat / bw) .^ 2) / 2.0) / (sqrt(2.0 * pi) * bw);
dens     = kern_mat * weights(:);
dens     = dens / max(1e-12, trapz(x_grid, dens));
end

function Out_Cache = pack_se2_cache_tables(Out)
Out_Cache = rmfield(Out, {'Table48', 'Table48B', 'Validation_Moments_Table', 'Deep_Param_Parity_Table'});
Out_Cache.T48_Serial  = serialize_table_se2(Out.Table48);
Out_Cache.T48B_Serial = serialize_table_se2(Out.Table48B);
end

function Out = unpack_se2_cache_tables(Out_Cache)
Out = rmfield(Out_Cache, {'T48_Serial', 'T48B_Serial'});
T48  = deserialize_table_se2(Out_Cache.T48_Serial);
T48B = deserialize_table_se2(Out_Cache.T48B_Serial);
Out.Table48                  = T48;
Out.Table48B                 = T48B;
Out.Validation_Moments_Table = T48;
Out.Deep_Param_Parity_Table  = T48B;
end

function S = serialize_table_se2(T)
vn   = T.Properties.VariableNames;
cols = cellfun(@(c) T.(c), vn, 'UniformOutput', false);
S    = struct('VarNames', {vn}, 'Cols', {cols});
end

function T = deserialize_table_se2(S)
T = table(S.Cols{:}, 'VariableNames', S.VarNames);
end

function val = get_opt_se2(S, fn, def_v)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    val = S.(fn);
else
    val = def_v;
end
end
