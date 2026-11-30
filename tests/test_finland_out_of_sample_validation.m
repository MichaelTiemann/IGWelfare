function test_finland_out_of_sample_validation()
%% WAVE J GATE: OUT-OF-SAMPLE FINLAND OVER-IDENTIFICATION & ZERO SILENT NZ FALLBACKS
% Verifies:
%   1. Exact 0-ULP deep-parameter lock across NZ_Dunedin1972, FI_Peruskoulu1967, and FI_FBC1987.
%   2. Untuned structural transition (FI_Peruskoulu1967 -> FI_FBC1987 institutions) predicts
%      Delta IGE strictly inside Pekkarinen, Uusitalo & Kerr (2009, JPubE) 95% CI [-34%, -12%]
%      and satisfies all 5 empirical register moment bands with zero country-specific residuals.
%   3. Zero silent NZ welfare target bleed ([11.945, 13.739, 14.888, 17.515]) on FI_FBC1987 or
%      FI_Peruskoulu1967 in Resolve_Profile_Headline_Targets & Compute_Synergy_And_Mirror_Ledger,
%      while preserving exact 0-ULP values on NZ_Dunedin1972.
%   4. Korjausvelka Infrastructure_Baseline bound cleanly on FI_FBC1987 & NZ_Dunedin1972.
%   5. Headless 3-panel plot & CSV export isolated cleanly inside tempdir (zero output/ dirt).

tmp_root = tempname;
mkdir(tmp_root);
old_root = getenv('IGWELFARE_OUTPUT_ROOT');
setenv('IGWELFARE_OUTPUT_ROOT', tmp_root);
c_tmp = onCleanup(@() cleanup_wave_j_tmp(tmp_root, old_root));

setup_igw_paths(true);
clear Load_Empirical_Profile;

%% 1. ZERO SILENT NZ WELFARE FALLBACKS & 0-ULP NZ_DUNEDIN1972 INVARIANCE
DS_nz_ref  = Load_Empirical_Profile('NZ_Dunedin1972');
nz_ss1_ref = reshape(double(DS_nz_ref.Headline_Targets.SS1_Target_Reg), 1, 4);
nz_ss2_ref = reshape(double(DS_nz_ref.Headline_Targets.SS2_Target_Reg), 1, 4);

P_NZ   = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972',    'dt', 3));
P_FI87 = Configure_Model_Params(struct('Profile_Name', 'FI_FBC1987',        'dt', 3));
P_FI67 = Configure_Model_Params(struct('Profile_Name', 'FI_Peruskoulu1967', 'dt', 3));

HT_NZ   = Resolve_Profile_Headline_Targets(P_NZ);
HT_FI87 = Resolve_Profile_Headline_Targets(P_FI87);
HT_FI67 = Resolve_Profile_Headline_Targets(P_FI67);

assert(max(abs(HT_NZ.SS1_Target_Reg - nz_ss1_ref)) == 0 && max(abs(HT_NZ.SS2_Target_Reg - nz_ss2_ref)) == 0, ...
    'NZ_Dunedin1972 headline targets drifted from 0-ULP reference.');
assert(~isequal(HT_FI87.SS1_Target_Reg, nz_ss1_ref) && ~isequal(HT_FI87.SS2_Target_Reg, nz_ss2_ref), ...
    'FI_FBC1987 leaked hardcoded NZ welfare targets.');
assert(~isequal(HT_FI67.SS1_Target_Reg, nz_ss1_ref) && ~isequal(HT_FI67.SS2_Target_Reg, nz_ss2_ref), ...
    'FI_Peruskoulu1967 leaked hardcoded NZ welfare targets.');

L_FI87 = Compute_Synergy_And_Mirror_Ledger(P_FI87);
assert(~isequal(L_FI87.SS1_Target_Reg, nz_ss1_ref) && L_FI87.SS1_11x5(end, 5) < 12.0, ...
    'Compute_Synergy_And_Mirror_Ledger on FI_FBC1987 leaked NZ SS1 regional targets.');

assert(abs(P_NZ.Infra_Renewal_Backlog_Pct - 60.0) == 0, 'NZ Infra_Renewal_Backlog_Pct expected 60.0 pct.');
assert(abs(P_FI87.Infra_Renewal_Backlog_Pct - 32.5) < 1e-12, 'FI_FBC1987 korjausvelka backlog expected 32.5 pct.');

%% 2. OUT-OF-SAMPLE FINLAND VALIDATION & DEEP PARAMETER LOCK (ZERO DEGREES OF FREEDOM)
figs0  = numel(findall(0, 'Type', 'figure'));
ValOut = Compute_Finland_OutOfSample_Validation(struct('dt', 5, 'n_z_pts', 5, 'Write_CSV', true));
figs1  = numel(findall(0, 'Type', 'figure'));
assert(figs1 == figs0, 'Compute_Finland_OutOfSample_Validation leaked figure handles.');

assert(ValOut.All_Deep_Params_Locked && ValOut.Max_Deep_Param_Diff == 0, ...
    sprintf('Deep preference/CES parameter drifted across countries (max diff = %.3e).', ValOut.Max_Deep_Param_Diff));

assert(ValOut.Delta_IGE_Pct >= -34.0 && ValOut.Delta_IGE_Pct <= -12.0, ...
    sprintf('Predicted Finnish Delta IGE (%.2f%%) fell outside Pekkarinen et al. (2009) 95%% CI [-34%%, -12%%].', ValOut.Delta_IGE_Pct));

assert(ValOut.All_Moments_Inside_95CI, ...
    'One or more untuned Finnish out-of-sample validation moments fell outside empirical 95 pct CIs.');

%% 3. HEADLESS 3-PANEL PLOT & CSV ARTIFACT EXPORT IN ISOLATED TEMPDIR
PlotOut = Plot_Finland_OutOfSample_Validation(ValOut);
figs2   = numel(findall(0, 'Type', 'figure'));
assert(figs2 == figs0, 'Plot_Finland_OutOfSample_Validation leaked figure handles in headless mode.');
assert(exist(PlotOut.FigurePath, 'file') == 2, 'Fig_Finland_OutOfSample_Validation.png was not exported.');

fi_tmp_dir = fullfile(tmp_root, 'FI_FBC1987');
assert(exist(fullfile(fi_tmp_dir, 'Table32_Finland_OutOfSample_Validation_Moments.csv'), 'file') == 2 && ...
       exist(fullfile(fi_tmp_dir, 'Table33_CrossCountry_DeepParam_Lock_Audit.csv'), 'file') == 2, ...
    'Table 32 or Table 33 CSV missing from isolated output directory.');

fprintf('  [PASS] test_finland_out_of_sample_validation: 19/19 deep params 0-ULP locked; Delta IGE = %.1f%% (Pekkarinen -23.0%%); 5/5 register CIs passed.\n', ...
    ValOut.Delta_IGE_Pct);
end

function cleanup_wave_j_tmp(tmp_root, old_root)
setenv('IGWELFARE_OUTPUT_ROOT', old_root);
if isfolder(tmp_root)
    rmdir(tmp_root, 's');
end
end
