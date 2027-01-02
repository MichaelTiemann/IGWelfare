function test_wave_g1_gender_ptype_schema()
%% WAVE G1 VERIFICATION: FLAT GENDER_PTYPE SCHEMA, INHERITANCE, DT ROUTING & LITERAL AUDIT
% Verifies:
%   1. All 8 profiles (NZ, FI, SE roots/children + NZ_Ardern2017 2-hop + TEMPLATE_Profile)
%      load & validate all 20 flat Gender_PType keys in 4reg and 5reg modes with default-off gates.
%   2. 0-bit DataSpec.Digest invariance and cohort-override inheritance contrasts.
%   3. Apply_Empirical_Data flat Params routing (zero non-PType sub-structs), caller-override
%      preservation, and dt-invariant survival / age-earnings interpolation (dt=5 vs dt=2).
%   4. Strict load-time rejection of malformed Gender_PType configs in tempname() scratch profiles.
%   5. Zero unapproved floating-point magic literals in Wave G1 code blocks.

here = fileparts(mfilename('fullpath'));
root = fileparts(here);
run(fullfile(root, 'setup_igw_paths.m'));
clear Load_Empirical_Profile;

req_gp = {'Source_Anchor', 'Enable_Gender_PType', 'Gender_Pop_Share_F', 'Gender_Pop_Share_M', ...
          'GE_Predictor_Tol', 'sj_F', 'sj_M', 'eta_age_F', 'eta_age_M', ...
          'omega_ic_mult_F', 'omega_ic_mult_M', 'Weekly_Hours_Endowment', ...
          'Parenting_Care_Max_HrWk', 'DC_Contribution_Rate', ...
          'Retirement_Asset_Gap_Target_Pct', 'Retirement_Asset_Gap_Bounds_2x1', ...
          'Enable_Phase4_Couples_Widowhood', 'Super_Single_To_Couple_Ratio', ...
          'Share_Coupled_At_Jr_F', 'Share_Coupled_At_Jr_M'};

exclude_digest = {'Profile_Dir', 'Parent_Profile_Dir', 'Inheritance_Chain', 'Profile_Dir_Chain', ...
    'Spatial_Mode', 'Energy_Grid_Overlay', 'Local_Government_Overlay', 'PAYE_Schedule_Overlay', ...
    'Educator_Workforce_Overlay', 'Lifecycle_Migration', 'Gender_PType', 'Spatial_5Reg', ...
    'Spatial_4Reg', 'Infrastructure_Baseline', 'Headline_Targets', 'Sankey_Priors', ...
    'Time_Ledger_Baseline', 'Nature_Ledger_Baseline', 'Innovation_Ledger_Baseline', ...
    'Historical_T2009', 'Digest'};

profiles = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'NZ_Ardern2017', ...
            'FI_Peruskoulu1967', 'FI_FBC1987', ...
            'SE_Grundskola1962', 'SE_SCB1987', 'TEMPLATE_Profile'};
modes = {'4reg', '5reg'};

%% 1. SCHEMA COMPLETENESS, DEMOGRAPHIC CLOSURE & 0-BIT DIGEST INVARIANCE
for ip = 1:numel(profiles)
    pid = profiles{ip};
    for im = 1:numel(modes)
        spm = modes{im};
        DS  = Load_Empirical_Profile(pid, spm);
        assert(isfield(DS, 'Gender_PType') && isstruct(DS.Gender_PType), ...
            'Missing Gender_PType struct on %s (%s).', pid, spm);
        gp = DS.Gender_PType;
        assert(isequal(sort(fieldnames(gp))', sort(req_gp)), ...
            'Gender_PType field set mismatch on %s (%s).', pid, spm);

        % Epistemic default-off gates
        assert(islogical(gp.Enable_Gender_PType) && ~gp.Enable_Gender_PType, ...
            'Enable_Gender_PType must default to false on %s.', pid);
        assert(islogical(gp.Enable_Phase4_Couples_Widowhood) && ~gp.Enable_Phase4_Couples_Widowhood, ...
            'Enable_Phase4_Couples_Widowhood must default to false on %s.', pid);

        % Population share & demographic survival / wage closure against unisex baseline
        wf = gp.Gender_Pop_Share_F;
        wm = gp.Gender_Pop_Share_M;
        assert(abs((wf + wm) - 1) <= 1e-12, 'Sex shares must sum to 1 on %s.', pid);
        sj_uni = DS.Demography_5yr.sj(:)';
        assert(all(gp.sj_M(1:15) < sj_uni(1:15)) && all(sj_uni(1:15) < gp.sj_F(1:15)), ...
            'Expected sj_M < sj < sj_F across non-terminal 5-yr bins on %s.', pid);
        assert(max(abs(wf .* gp.sj_F + wm .* gp.sj_M - sj_uni)) <= 1e-3, ...
            'Weighted gender survival must close to unisex Demography_5yr.sj on %s.', pid);
        assert(max(abs(wf .* gp.eta_age_F + wm .* gp.eta_age_M - 1)) <= 1e-3, ...
            'Weighted gender age-efficiency must close to unity on %s.', pid);
        assert(gp.omega_ic_mult_F > 1 && gp.omega_ic_mult_M < 1 && ...
               abs((wf * gp.omega_ic_mult_F + wm * gp.omega_ic_mult_M) - 1) <= 1e-2, ...
            'Care-time multipliers must bracket 1 and conserve mean weight on %s.', pid);

        % 0-bit MD5 steady-state cache invariance
        ref_payload = rmfield(DS, exclude_digest);
        ref_md5     = IGW_MD5_Hex(ref_payload);
        assert(strcmp(DS.Digest, ref_md5), ...
            'DataSpec.Digest mutated on %s (%s): %s vs %s.', pid, spm, DS.Digest, ref_md5);
    end
end

%% 2. COHORT OVERRIDE & MULTI-HOP INHERITANCE CHECKS
DS_nz72 = Load_Empirical_Profile('NZ_Dunedin1972');
DS_nz09 = Load_Empirical_Profile('NZ_GUiNZ2009');
DS_nz17 = Load_Empirical_Profile('NZ_Ardern2017');
assert(abs(DS_nz72.Gender_PType.Super_Single_To_Couple_Ratio - 0.650) <= 1e-12, ...
    'NZ Super statutory single-to-couple ratio must match 0.650 anchor.');
assert(~isequal(DS_nz72.Gender_PType.sj_M, DS_nz09.Gender_PType.sj_M), ...
    'NZ_GUiNZ2009 should override older-cohort survival gap from NZ_Dunedin1972.');
assert(isequal(DS_nz17.Gender_PType, DS_nz09.Gender_PType), ...
    '2-hop child NZ_Ardern2017 must inherit NZ_GUiNZ2009 Gender_PType cleanly.');

%% 3. APPLY_EMPIRICAL_DATA FLAT ROUTING, DT SCALING & CALLER OVERRIDE SAFETY
P5 = Configure_Grid_And_Prefs(struct('dt', 5));
P5 = Apply_Empirical_Data(P5, 'NZ_Dunedin1972');
assert(~P5.Enable_Gender_PType && ~P5.Enable_Phase4_Couples_Widowhood, ...
    'Params boolean gender gates must remain false by default.');
assert(isequal(P5.sj_F, DS_nz72.Gender_PType.sj_F) && isequal(P5.sj_M, DS_nz72.Gender_PType.sj_M), ...
    'dt=5 Params.sj_F/sj_M must match 16-bin YAML vectors verbatim.');

% Strict invariant: zero non-PType sub-structs on Params
p_flds = fieldnames(P5);
for kf = 1:numel(p_flds)
    val = P5.(p_flds{kf});
    if isstruct(val)
        sub_fn = fieldnames(val);
        for ks = 1:numel(sub_fn)
            assert(strncmp(sub_fn{ks}, 'HH_', 3) || strncmp(sub_fn{ks}, 'Firm_', 5), ...
                'Non-PType struct field %s.%s detected on Params.', p_flds{kf}, sub_fn{ks});
        end
    end
end

% Finer time step (dt = 2 -> J = 40) interpolation & caller override preservation
P2_in = Configure_Grid_And_Prefs(struct('dt', 2));
P2_in.Enable_Gender_PType = true;
P2_in.GE_Predictor_Tol    = 5e-4;
P2 = Apply_Empirical_Data(P2_in, 'SE_SCB1987');
assert(P2.Enable_Gender_PType && abs(P2.GE_Predictor_Tol - 5e-4) <= 1e-15, ...
    'Apply_Empirical_Data must preserve caller overrides on Gender_PType fields.');
assert(numel(P2.sj_F) == P2.J && numel(P2.sj_M) == P2.J && ...
       numel(P2.eta_age_F) == P2.J && numel(P2.eta_age_M) == P2.J, ...
    'dt=2 interpolated sj_F, sj_M, eta_age_F, eta_age_M must have length J=%d.', P2.J);
assert(all(P2.sj_M(1:end-1) < P2.sj_F(1:end-1)) && P2.sj_F(end) == 0 && P2.sj_M(end) == 0, ...
    'dt=2 interpolated sj_F and sj_M must preserve strict ordering and terminal 0.');

%% 4. NEGATIVE VALIDATION GATES (SCRATCH PROFILE IN TEMPNAME, CLEANED UP)
tmp_root = tempname();
tmp_prof = fullfile(tmp_root, 'profiles', 'ZZ_BadGender');
mkdir(tmp_prof);
cleanup_obj = onCleanup(@() rmdir(tmp_root, 's'));

src_prof_dir = fullfile(root, 'profiles', 'NZ_Dunedin1972');
copy_list = {'profile.yaml', 'regions.csv', 'demography_5yr.csv', 'migration_utility.csv', ...
             'target_moments.csv', 'transition_sorting.csv', 'regions_5reg.csv', ...
             'migration_utility_5x6.csv', 'transition_sorting_5x5.csv'};
for kc = 1:numel(copy_list)
    copyfile(fullfile(src_prof_dir, copy_list{kc}), fullfile(tmp_prof, copy_list{kc}));
end
base_txt = fileread(fullfile(tmp_prof, 'profile.yaml'));
base_txt = strrep(base_txt, 'Profile_ID: NZ_Dunedin1972', 'Profile_ID: ZZ_BadGender');
base_txt = strrep(base_txt, 'Legacy_Alias: Dunedin_22', 'Legacy_Alias: ZZ_BadGender_Alias');

prev_root = getappdata(0, 'IGW_ROOT_DIR');
root_restore = onCleanup(@() setappdata(0, 'IGW_ROOT_DIR', prev_root));
setappdata(0, 'IGW_ROOT_DIR', tmp_root);

% Case A: Sex shares do not sum to 1.0
assert_bad_yaml(tmp_prof, strrep(base_txt, 'Gender_Pop_Share_F: 0.494', 'Gender_Pop_Share_F: 0.520'), ...
    'IGWelfare:InvalidGenderPType');
% Case B: Super_Single_To_Couple_Ratio > 1.0
assert_bad_yaml(tmp_prof, strrep(base_txt, 'Super_Single_To_Couple_Ratio: 0.650', 'Super_Single_To_Couple_Ratio: 1.250'), ...
    'IGWelfare:InvalidGenderPType');
% Case C: Missing required key omega_ic_mult_F
base_lines = strsplit(base_txt, char(10));
keep_mask  = cellfun(@(s) isempty(strfind(s, 'omega_ic_mult_F:')), base_lines);
missing_key_txt = strjoin(base_lines(keep_mask), char(10));
assert_bad_yaml(tmp_prof, missing_key_txt, 'IGWelfare:IncompleteProfileSchema');

setappdata(0, 'IGW_ROOT_DIR', prev_root);
clear Load_Empirical_Profile;

%% 5. AUTOMATED MAGIC-NUMBER LITERAL AUDIT ON WAVE G1 CODE BLOCKS
audit_wave_g1_literals( ...
    fullfile(root, 'src', 'data', 'Load_Empirical_Profile.m'), ...
    'function validate_gender_ptype_overlay(', 'function tf = is_bool_scalar(');
audit_wave_g1_literals( ...
    fullfile(root, 'src', 'config', 'Apply_Empirical_Data.m'), ...
    '% Flat Gender_PType Overlay fields', '% Flat Local_Government_Overlay parameters');

fprintf('PASS: test_wave_g1_gender_ptype_schema (8 profiles x 2 modes, 0-ULP digest, dt scaling, negative bounds & literal audit).\n');
end

function assert_bad_yaml(prof_dir, bad_yaml_txt, expected_err_id)
fid = fopen(fullfile(prof_dir, 'profile.yaml'), 'w');
assert(fid > 0, 'Failed to open scratch profile.yaml for writing.');
fwrite(fid, bad_yaml_txt);
fclose(fid);
clear Load_Empirical_Profile;
caught = false;
try
    Load_Empirical_Profile('ZZ_BadGender');
catch ME
    caught = true;
    assert(strcmp(ME.identifier, expected_err_id), ...
        'Expected error %s, got %s (%s).', expected_err_id, ME.identifier, ME.message);
end
assert(caught, 'Expected Load_Empirical_Profile to reject malformed Gender_PType (%s).', expected_err_id);
end

function audit_wave_g1_literals(file_path, start_anchor, end_anchor)
src = fileread(file_path);
i1  = strfind(src, start_anchor);
i2  = strfind(src, end_anchor);
assert(~isempty(i1) && ~isempty(i2) && i2(1) > i1(1), ...
    'Literal audit anchors not found in %s.', file_path);
blk = src(i1(1):(i2(1) - 1));
lines = strsplit(blk, char(10));
clean_lines = cell(size(lines));
for k = 1:numel(lines)
    ln = regexprep(lines{k}, '''[^'']*''', '');
    pct = find(ln == '%', 1, 'first');
    if ~isempty(pct)
        ln = ln(1:(pct - 1));
    end
    ln = regexprep(ln, '(?<![0-9.])[A-Za-z_][A-Za-z0-9_]*', ' ');
    clean_lines{k} = ln;
end
code_only = strjoin(clean_lines, ' ');
toks = regexp(code_only, '(?<![A-Za-z0-9_.])([0-9]+(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?)(?![A-Za-z0-9_])', 'tokens');
approved = [0, 1, 2, 5, 10, 100, 168, 1e-6, 1e-12, 1e-13, 1e-14, 1e-15];
for k = 1:numel(toks)
    v = str2double(toks{k}{1});
    assert(any(abs(v - approved) <= 1e-18), ...
        'Unapproved numeric literal %s in Wave G1 block of %s.', toks{k}{1}, file_path);
end
end
