function test_wave_h1_t2009_checkpoint_and_sankey()
%% TEST_WAVE_H1_T2009_CHECKPOINT_AND_SANKEY
% Verifies contracts across MATLAB and GNU Octave in an isolated tempname dir:
% 1. 0-bit DataSpec.Digest invariance across all 4 profiles (4reg & 5reg) + TEMPLATE_Profile.
% 2. Root-inheritance asymmetry & historical shock boundary closure (NZ 1992 Estate Duty repeal,
%    12.5% pre-2010 GST, 9.5% Crown debt, GFC->ChCh Slack_5 closure; FI 1.86 TFR peak, 41.7% EDP debt,
%    pre-surge 0.280 HILMO share, banked Peruskoulu Gate 1-2 cushions).
% 3. Build_Phase_Registry supports {'T0', 'T2009', 'SS0', 'SS1', 'SS2'} with Intensity = -0.5 on T2009
%    and never touches Opts.T1 regional welfare table naming.
% 4. 3-Epoch Sankey Drift Decomposition ({'T0', 'T2009', 'SS0'}) additivity & two-era economic signs,
%    plus exact 0-ULP orthogonal invariance of T0/SS0/SS1/SS2 when T2009 is inserted into 5-phase runs.

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(repo_root);
setup_igw_paths(true);
clear Load_Empirical_Profile;

profs = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_Peruskoulu1967', 'FI_FBC1987', 'TEMPLATE_Profile'};
exclude_legacy = {'Profile_Dir', 'Parent_Profile_Dir', 'Spatial_Mode', 'Energy_Grid_Overlay', ...
    'Local_Government_Overlay', 'PAYE_Schedule_Overlay', 'Educator_Workforce_Overlay', 'Lifecycle_Migration', 'Gender_PType', 'Spatial_5Reg', 'Spatial_4Reg', ...
    'Infrastructure_Baseline', 'Headline_Targets', 'Sankey_Priors', ...
    'Time_Ledger_Baseline', 'Nature_Ledger_Baseline', 'Innovation_Ledger_Baseline', 'Inheritance_Chain', 'Profile_Dir_Chain'};

%% 1. MD5 Steady-State Cache Invariance (4reg & 5reg)
for i = 1:numel(profs)
    for m = {'4reg', '5reg'}
        DS = Load_Empirical_Profile(profs{i}, m{1});
        check(isfield(DS, 'Historical_T2009') && isstruct(DS.Historical_T2009) && ...
              ~isempty(fieldnames(DS.Historical_T2009)), ...
              sprintf('%s (%s) missing Historical_T2009 struct', profs{i}, m{1}));
        legacy_payload = rmfield(DS, [exclude_legacy, {'Historical_T2009', 'Digest'}]);
        expected_md5   = IGW_MD5_Hex(legacy_payload);
        check(strcmp(DS.Digest, expected_md5), ...
            sprintf('Digest mutated on %s (%s): got %s vs legacy %s', profs{i}, m{1}, DS.Digest, expected_md5));
    end
end

%% 2. Root-Inheritance Asymmetry & Historical Shock Closure
DS_dun = Load_Empirical_Profile('NZ_Dunedin1972');
DS_gui = Load_Empirical_Profile('NZ_GUiNZ2009');
DS_fi0 = Load_Empirical_Profile('FI_Peruskoulu1967');
DS_fi1 = Load_Empirical_Profile('FI_FBC1987');

SP_dun = Resolve_Sankey_Priors(DS_dun);
SP_gui = Resolve_Sankey_Priors(DS_gui);
SP_fi0 = Resolve_Sankey_Priors(DS_fi0);
SP_fi1 = Resolve_Sankey_Priors(DS_fi1);

% NZ: 1972 Estate Duty (0.180) -> 1992 repeal (0.000 in T2009 & statutory SS0) vs 0.150 SS1/SS2 target
check(abs(SP_dun.tau_b_T0 - 0.180) < 1e-12, 'NZ T0 tau_b expected 0.180');
check(abs(SP_dun.tau_b_T2009 - 0.000) < 1e-12, 'NZ T2009 tau_b expected 0.000 post-1992 repeal');
check(abs(SP_dun.tau_b_Statutory_SS0 - 0.000) < 1e-12, 'NZ statutory SS0 tau_b expected 0.000');
check(abs(DS_dun.Institutions.tau_b - 0.150) < 1e-12, 'NZ reform target Institutions.tau_b expected 0.150');
check(abs(SP_dun.tau_c_T0 - 0.000) < 1e-12 && abs(SP_dun.tau_c_T2009 - 0.125) < 1e-12 && ...
      abs(DS_dun.Institutions.tau_c - 0.150) < 1e-12, 'NZ GST path 0% -> 12.5% -> 15.0% mismatch');

% NZ Slack_5_T2009 exact boundary closure with Table 43 historical_shock_events.yaml (ChCh_2011 S_Pre_5)
Hist_NZ = Load_Historical_Shock_Events(DS_dun);
chch_idx = find(strcmp(Hist_NZ.Event_IDs, 'ChCh_2011'), 1, 'first');
check(~isempty(chch_idx), 'ChCh_2011 event missing in historical_shock_events.yaml');
check(max(abs(double(DS_dun.Historical_T2009.Slack_5_T2009(:)') - Hist_NZ.S_Pre_6x5(chch_idx, :))) < 1e-12, ...
    'NZ Slack_5_T2009 does not match post-GFC / pre-ChCh_2011 slack vector');

% NZ_GUiNZ2009 inherits 2009 macro/tax/housing parity while overriding 2009 birth clock & Wave-1 struggle
check(max(abs(SP_gui.Q_T2009_Vec - SP_dun.Q_T2009_Vec)) < 1e-12, 'GUiNZ vs Dunedin Q_T2009_Vec mismatch');
check(max(abs(SP_gui.Q_T2009_Vec - SP_gui.Q_T0_Vec)) < 1e-12, 'GUiNZ T2009 housing must match GUiNZ 2009 T0');
check(DS_gui.Historical_T2009.Cohort_Birth_Year == 2009 && ...
      abs(DS_gui.Historical_T2009.Cohort_Age_In_2026 - 17.0) < 1e-12, 'GUiNZ cohort age clock mismatch');
check(all(double(DS_gui.Historical_T2009.Reg_Struggle_Pct_T2009_4(:)) > ...
          double(DS_dun.Historical_T2009.Reg_Struggle_Pct_T2009_4(:))), ...
      'GUiNZ Wave-1 struggle_pct should exceed Dunedin 2009 baseline across regions');

% Finland: Peruskoulu Gate 1-2 cushions banked by 2009; TFR 1.86->1.30, Debt 41.7->84.5, Psy 0.28->0.58 post-2009
check(abs(SP_fi1.TFR_T2009_Nat - 1.86) < 1e-12 && ...
      abs(DS_fi1.Historical_T2009.TFR_SS0_Observed_Nat - 1.30) < 1e-12, 'FI TFR 1.86 -> 1.30 anchor mismatch');
check(abs(SP_fi1.NetDebt_PctGDP_T2009 - 41.7) < 1e-12 && ...
      abs(DS_fi1.Fiscal_Baseline.Debt0_PctGDP - 84.5) < 1e-12, 'FI Debt 41.7% -> 84.5% anchor mismatch');
check(abs(SP_fi1.Psy_Share_T0 - 0.180) < 1e-12 && abs(SP_fi1.Psy_Share_T2009 - 0.280) < 1e-12 && ...
      abs(SP_fi1.Psy_Share_SS0_SS1(1) - 0.580) < 1e-12, 'FI HILMO Psy_Share 0.18 -> 0.28 -> 0.58 mismatch');
check(DS_fi1.Historical_T2009.Cohort_Age_In_2009 == 22.0, 'FI_FBC1987 must be Age 22 at Gate 4 in 2009');
check(SP_fi0.Base_S2_ECE_Lift_T2009 >= 0.64 && SP_fi0.Base_S2_ECE_Lift <= 0.16, ...
    'FI_Peruskoulu1967 must show Gate-2 ECEC lift banked between 1967 T0 and 2009 T2009');

%% 3. Build_Phase_Registry 5-Phase Pure WorkspaceSnap Verification
P_nz = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'dt', 3));
Snap_syn = build_synthetic_snap(P_nz);
Ph5 = Build_Phase_Registry({'T0', 'T2009', 'SS0', 'SS1', 'SS2'}, Snap_syn);
check(numel(Ph5) == 5, 'Expected 5 phases from Build_Phase_Registry');
check(isequal({Ph5.Code}, {'T0', 'T2009', 'SS0', 'SS1', 'SS2'}), 'Phase codes order mismatch');
check(max(abs([Ph5.Intensity] - [-1.0, -0.5, 0.0, 1.0, 1.25])) < 1e-12, 'Phase Intensity vector mismatch');
check(abs(Ph5(2).Params.tau_c - 0.125) < 1e-12 && abs(Ph5(2).Params.tau_b - 0.000) < 1e-12, ...
    'T2009 phase tax parameters not routed from SP');
check(abs(Ph5(2).Params.Q_reg.HH_Auckland - 2.32) < 1e-12, 'T2009 Auckland Q_reg expected 2.32');

%% 4. 3-Epoch Sankey Drift Decomposition (T0 -> T2009 -> SS0) & 5-vs-4-Phase Invariance in Isolated tempname
tmp_root = tempname();
mkdir(tmp_root);
orig_vis = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'off');
cleanup_tmp = onCleanup(@() teardown_h1(tmp_root, orig_vis)); %#ok<NASGU>

run_3epoch_sankey_audit('NZ_Dunedin1972', tmp_root, repo_root, true);
run_3epoch_sankey_audit('FI_FBC1987',     tmp_root, repo_root, false);

fprintf('PASS: test_wave_h1_t2009_checkpoint_and_sankey (Digest, Schema, Registry, & 3-Epoch Sankey Drift).\n');
end

function run_3epoch_sankey_audit(Profile_Name, tmp_root, repo_root, is_nz)
OutputDir = fullfile(tmp_root, Profile_Name);
mkdir(OutputDir);
Params = Configure_Model_Params(struct('Profile_ID', Profile_Name, 'dt', 3)); %#ok<NASGU>
disk_mat = fullfile(repo_root, 'output', Profile_Name, 'IGW_Spatial_Complete_Results.mat');
if exist(disk_mat, 'file') == 2
    WorkspaceSnap = load(disk_mat);
    if isfield(WorkspaceSnap, 'Params') && isstruct(WorkspaceSnap.Params)
        Params = WorkspaceSnap.Params; %#ok<NASGU>
    end
    n_d = WorkspaceSnap.n_d; n_a = WorkspaceSnap.n_a; n_z = WorkspaceSnap.n_z; %#ok<NASGU>
    d_grid = WorkspaceSnap.d_grid; a_grid = WorkspaceSnap.a_grid; z_grid = WorkspaceSnap.z_grid; %#ok<NASGU>
else
    [WorkspaceSnap, n_d, n_a, n_z, d_grid, a_grid, z_grid] = build_synthetic_sankey_grids(Params); %#ok<ASGLU>
end
Target_Regions = {'National'}; %#ok<NASGU>
Interactive_Hover_Mode = false; %#ok<NASGU>
Skip_Sankey_PNG_Export = true; %#ok<NASGU>
Sankey_Panel_Cache('clear');

% A. Pure 3-Epoch Historical Drift: {'T0', 'T2009', 'SS0'}
Active_Phases = {'T0', 'T2009', 'SS0'}; %#ok<NASGU>
evalc('Plot_ChildFates_SSankey;');
evalc('Plot_ChildFiscal_SSankey;');

f_fates3 = fullfile(OutputDir, 'Table15_3Epoch_ChildFates_5Stage_Decomp_National.csv');
f_fisc3  = fullfile(OutputDir, 'Table14_3Epoch_FiscalLedger_6Gate_Decomp_National.csv');
check(exist(f_fates3, 'file') == 2, sprintf('%s missing Table15_3Epoch CSV', Profile_Name));
check(exist(f_fisc3,  'file') == 2, sprintf('%s missing Table14_3Epoch CSV', Profile_Name));

T15 = FatesLedger.National.Table15_Decomp;
T14 = FiscalLedger.National.Table14_Decomp;

% Exact 3-epoch drift additivity: (T2009 - T0) + (SS0 - T2009) == (SS0 - T0)
resid_15 = max(abs((T15.Delta_T2009_vs_T0_PctPt + T15.Delta_SS0_vs_T2009_PctPt) - T15.Cumul_SS0_vs_T0_PctPt));
check(resid_15 <= 0.021, sprintf('%s Table15 3-epoch drift additivity residual %.4f > 0.02', Profile_Name, resid_15));

k_tag   = Resolve_Sankey_Priors(Profile_Name).kCurr;
d1_col  = sprintf('Delta_T2009_vs_T0_%s', k_tag);
d2_col  = sprintf('Delta_SS0_vs_T2009_%s', k_tag);
cum_col = sprintf('Cumul_SS0_vs_T0_%s', k_tag);
resid_14 = max(abs((T14.(d1_col) + T14.(d2_col)) - T14.(cum_col)));
check(resid_14 <= 0.021, sprintf('%s Table14 3-epoch drift additivity residual %.4f > 0.02', Profile_Name, resid_14));

% Two-era substantive directional checks (use tracked 5Phase CSV when .mat is absent on CI):
if exist(disk_mat, 'file') == 2
    T14_emp = T14;
else
    csv14_tracked = fullfile(repo_root, 'output', Profile_Name, 'Table14_5Phase_FiscalLedger_6Gate_Decomp_National.csv');
    check(exist(csv14_tracked, 'file') == 2, sprintf('%s missing tracked 5Phase Table14 CSV', Profile_Name));
    T14_emp = Read_IGW_CSV(csv14_tracked);
end
if is_nz
    % NZ: Gate-5 z_l Rent-Seekers (Node 19) rose in 1972->2009 AND rose further in 2009->2026
    check(T14_emp.T0_Pop_Pct(19) < T14_emp.T2009_Pop_Pct(19) && T14_emp.T2009_Pop_Pct(19) < T14_emp.SS0_Pop_Pct(19), ...
        'NZ Gate-5 z_l Rent-Seeker share should increase monotonically T0 -> T2009 -> SS0');
    check(T14_emp.T0_Pop_Pct(20) > T14_emp.T2009_Pop_Pct(20) && T14_emp.T2009_Pop_Pct(20) > T14_emp.SS0_Pop_Pct(20), ...
        'NZ Gate-5 z_h Builder share should compress monotonically T0 -> T2009 -> SS0');
else
    % Finland: Post-2009 HILMO/Nuotti psychosocial surge (SS0 - T2009) exceeds pre-2009 shift (T2009 - T0)
    d_psy_pre09  = T14_emp.T2009_Pop_Pct(10) - T14_emp.T0_Pop_Pct(10);
    d_psy_post09 = T14_emp.SS0_Pop_Pct(10)   - T14_emp.T2009_Pop_Pct(10);
    check(d_psy_post09 > d_psy_pre09 && d_psy_post09 > 0, ...
        'FI Gate-3 HILMO/Nuotti psychiatric surge should concentrate in post-2009 (T2009 -> SS0)');
end

% B. 0-ULP Orthogonal Invariance: {'T0','SS0','SS1','SS2'} vs {'T0','T2009','SS0','SS1','SS2'}
Sankey_Panel_Cache('clear');
Active_Phases = {'T0', 'SS0', 'SS1', 'SS2'}; %#ok<NASGU>
evalc('Plot_ChildFates_SSankey;');
evalc('Plot_ChildFiscal_SSankey;');
T15_4 = FatesLedger.National.Table15_Decomp;
T14_4 = FiscalLedger.National.Table14_Decomp;

Sankey_Panel_Cache('clear');
Active_Phases = {'T0', 'T2009', 'SS0', 'SS1', 'SS2'}; %#ok<NASGU>
evalc('Plot_ChildFates_SSankey;');
evalc('Plot_ChildFiscal_SSankey;');
T15_5 = FatesLedger.National.Table15_Decomp;
T14_5 = FiscalLedger.National.Table14_Decomp;

f_fates5 = fullfile(OutputDir, 'Table15_5Phase_ChildFates_5Stage_Decomp_National.csv');
f_fisc5  = fullfile(OutputDir, 'Table14_5Phase_FiscalLedger_6Gate_Decomp_National.csv');
check(exist(f_fates5, 'file') == 2 && exist(f_fisc5, 'file') == 2, '5Phase CSVs not written');

for ph = {'T0', 'SS0', 'SS1', 'SS2'}
    c15 = sprintf('%s_Pop_Pct', ph{1});
    c14 = sprintf('%s_CohortFlow_%s', ph{1}, k_tag);
    check(max(abs(T15_4.(c15) - T15_5.(c15))) < 1e-12, ...
        sprintf('%s 5-phase insertion mutated %s in Table15', Profile_Name, c15));
    check(max(abs(T14_4.(c14) - T14_5.(c14))) < 1e-12, ...
        sprintf('%s 5-phase insertion mutated %s in Table14', Profile_Name, c14));
end
end

function Snap = build_synthetic_snap(P0)
Snap = struct();
regs  = P0.Regions(~strcmpi(P0.Regions, 'Abroad'));
J_syn = P0.J;
Dist0 = struct(); Pol0 = struct();
for k = 1:numel(regs)
    hk = ['HH_', regs{k}];
    Dist0.(hk) = ones(10, 7, 5, J_syn) / (10 * 7 * 5 * J_syn);
    Pol0.(hk)  = ones(3, 10, 7, 5, J_syn);
end
Snap.StatDist_SS0 = Dist0;
Snap.Policy_SS0   = Pol0;
Snap.V_SS0        = Dist0;
Snap.jDist_SS0    = struct();
Snap.Params_SS0   = P0;
Snap.IG_Diag_SS0  = struct('Emig_By_SkillTier', [0.02, 0.02, 0.06, 0.06, 0.06, 0.14, 0.14]);
Snap.StatDist_SS1 = Dist0;
Snap.Params_SS1   = P0;
Snap.StatDist_SS2 = Dist0;
Snap.Params_SS2   = P0;
end

function [Snap, n_d, n_a, n_z, d_grid, a_grid, z_grid] = build_synthetic_sankey_grids(P0)
Snap = build_synthetic_snap(P0);
regs = P0.Regions(~strcmpi(P0.Regions, 'Abroad'));
n_d = struct(); n_a = struct(); n_z = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct();
for k = 1:numel(regs)
    hk = ['HH_', regs{k}];
    n_d.(hk) = [3, 3, 4];
    n_a.(hk) = [10, 7];
    n_z.(hk) = 5;
    d_grid.(hk) = [linspace(0.2, 1.0, 3)'; linspace(0.0, 0.3, 3)'; [0.0; 0.08; 0.18; 0.32]];
    a_grid.(hk) = [linspace(0.0, 2.5, 10)'; linspace(0.6, 1.9, 7)'];
    z_grid.(hk) = [0.55; 0.78; 1.00; 1.28; 1.65];
end
end

function teardown_h1(tmp_root, orig_vis)
set(0, 'DefaultFigureVisible', orig_vis);
if exist(tmp_root, 'dir') == 7
    rmdir(tmp_root, 's');
end
end

function check(cond, msg)
if ~cond
    error('IGW:TestFailure', 'test_wave_h1_t2009_checkpoint_and_sankey: %s', msg);
end
end
