function test_lifecycle_migration_schema_and_parity()
%% WAVE M1 UNIT TEST: LIFECYCLE MIGRATION SCHEMA, PARAMS INVARIANT, RESOLVER & LITERAL AUDIT
% Verifies:
%   1. Declarative YAML loading & inheritance across all live NZ, FI, and SE profiles (4reg & 5reg).
%   2. Strict Params invariant: zero non-PType structs on Params (only 'HH_*' / 'Firm_*').
%   3. 0-ULP baseline gate inactivation when Enable_Lifecycle_Internal_Migration == false.
%   4. Dynamic dt = 3 & dt = 5 seam resolution, Midlife_Seam_Age sensitivity, EmptyNest slot,
%      and C78 policy-endogenous Retirement (Params.Jr) tracking with terminal Retirement(end).
%   5. Automated zero-magic-number literal audit on src/vfi/Resolve_Migration_Seam_Indices.m.

Ensure_Workbench_Initialized;
clear Load_Empirical_Profile;
igw_root = getappdata(0, 'IGW_ROOT_DIR');
vfi_dir  = fullfile(igw_root, 'src', 'vfi');
if isempty(which('Resolve_Migration_Seam_Indices')) && exist(vfi_dir, 'dir') == 7
    addpath(vfi_dir);
end

profiles = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'NZ_Ardern2017', ...
            'FI_Peruskoulu1967', 'FI_FBC1987', 'SE_Grundskola1962'};

%% 1. MULTI-PROFILE SCHEMA, 4REG/5REG MATRICES & ZERO NON-PTYPE STRUCT INVARIANT
for p = 1:numel(profiles)
    pid = profiles{p};
    for m = {'4reg', '5reg'}
        smode = m{1};
        P_in  = struct('Profile_ID', pid, 'Spatial_Mode', smode);
        P     = Configure_TimeGrid_Params(P_in, 3);

        % Every struct field on Params must be exclusively PType-keyed ('HH_*' / 'Firm_*')
        p_fields = fieldnames(P);
        for kf = 1:numel(p_fields)
            val = P.(p_fields{kf});
            if isstruct(val)
                sub_fn = fieldnames(val);
                is_pt  = cellfun(@(s) strncmp(s, 'HH_', 3) || strncmp(s, 'Firm_', 5), sub_fn);
                assert(all(is_pt), ...
                    'Non-PType struct detected on Params.%s in %s (%s).', p_fields{kf}, pid, smode);
            end
        end

        % All epistemic gates must default to false
        assert(~P.Enable_Lifecycle_Internal_Migration, 'Master gate must default to false');
        assert(~P.Enable_Newcomer_Whanau_Ramp,         'Tier 2 gate must default to false');
        assert(~P.Enable_Seam1_QuasiHyperbolic_Bias,   'Wave M6 gate must default to false');
        assert(~P.Enable_Hazard_Retreat_Migration,     'Wave M7 gate must default to false');
        assert(~P.Enable_OE_Return_Migration,          'Wave M8 OE return gate must default to false');
        assert(P.Adult_Launch_Age_Yrs == 20,           'Adult launch age must resolve to 20 from Demography_5yr');

        % Disabled master gate yields zero active internal seams
        Plan0 = Resolve_Migration_Seam_Indices(P);
        assert(~Plan0.Master_Enabled && Plan0.N_Active_Internal == 0, 'Disabled plan must have 0 active seams');
        assert(all(Plan0.Seam_At_Enter_Age == 0) && all(Plan0.Seam_After_Step == 0), 'Disabled age maps must be all 0');
        assert(strcmp(Plan0.Configured_Internal_Seams(end).Seam_ID, 'Retirement'), 'Terminal configured seam must be Retirement');
    end
end

% Verify derived-profile YAML inheritance overrides
DS_dun = Load_Empirical_Profile('NZ_Dunedin1972', '4reg');
DS_gui = Load_Empirical_Profile('NZ_GUiNZ2009',   '4reg');
assert(DS_gui.Lifecycle_Migration.Seams.PreParenting.Target_5Yr_Move_Rate > ...
       DS_dun.Lifecycle_Migration.Seams.PreParenting.Target_5Yr_Move_Rate, ...
       'NZ_GUiNZ2009 must override PreParenting Target_5Yr_Move_Rate');
assert(isequal(DS_gui.Lifecycle_Migration.Seams.Midlife.Disruption_Utility_4x4, ...
               DS_dun.Lifecycle_Migration.Seams.Midlife.Disruption_Utility_4x4), ...
       'NZ_GUiNZ2009 must inherit Midlife Disruption_Utility_4x4 from NZ_Dunedin1972');

%% 2. DYNAMIC SEAM RESOLUTION ACROSS DT = 3 & DT = 5, MIDLIFE SWEEPS, EMPTYNEST & C78 (JR)
for dt_test = [3, 5]
    P = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), dt_test);
    P.Enable_Lifecycle_Internal_Migration = true;

    Plan = Resolve_Migration_Seam_Indices(P);
    assert(Plan.Master_Enabled && Plan.N_Active_Internal == 3, 'Expected 3 active internal seams');
    assert(isequal(Plan.Active_Seam_IDs, {'PreParenting', 'Midlife', 'Retirement'}));
    assert(isequal(Plan.All_Active_Seam_IDs, {'Launch', 'PreParenting', 'Midlife', 'Retirement'}));
    assert(Plan.Active_Internal_Seams(end).Is_Terminal_Retirement, 'seams(end) must be Retirement');

    j_vec = [Plan.Active_Internal_Seams.j_idx];
    assert(all(diff(j_vec) > 0), 'Active seam indices must strictly increase');
    assert(j_vec(1) == round(P.j_s1_start), 'PreParenting must bind to j_s1_start');
    assert(j_vec(2) > round(P.j_s1_start) && j_vec(2) < round(P.Jr), 'Midlife must lie strictly between PreParenting and Retirement');
    assert(j_vec(end) == round(P.Jr), 'Retirement must bind to round(Params.Jr)');
    assert(~Plan.Active_Internal_Seams(1).Is_PostParenting_4D);
    assert(Plan.Active_Internal_Seams(2).Is_PostParenting_4D, 'Default Midlife (42) sits at adolescent j_s2_end+1 4D boundary');
    assert(Plan.Active_Internal_Seams(end).Is_PostParenting_4D);
    assert(Plan.Active_Internal_Seams(end).Is_Cached_PostParenting);

    % Midlife_Seam_Age sensitivity sweep: 36 (5D Phase-2 childhood) < 42 (adolescent boundary) < 45 (late adolescence)
    P_early = P; P_early.Midlife_Seam_Age = 36.0;
    P_late  = P; P_late.Midlife_Seam_Age  = 45.0;
    Plan_early = Resolve_Migration_Seam_Indices(P_early);
    Plan_late  = Resolve_Migration_Seam_Indices(P_late);
    assert(~Plan_early.Active_Internal_Seams(2).Is_PostParenting_4D, 'Age 36 sweep must sit inside 5D Phase 2');
    assert(Plan_early.Active_Internal_Seams(2).j_idx < j_vec(2) && j_vec(2) < Plan_late.Active_Internal_Seams(2).j_idx, ...
        'Midlife_Seam_Age 36 -> 42 -> 45 must strictly advance j_midlife');

    % Activating reserved EmptyNest slot inserts seamlessly before Retirement without renumbering Retirement(end)
    P_en = P;
    P_en.Enable_MigSeam_EmptyNest = true;
    Plan_en = Resolve_Migration_Seam_Indices(P_en);
    assert(Plan_en.N_Active_Internal == 4, 'Enabling EmptyNest must yield 4 active internal seams');
    assert(isequal(Plan_en.Active_Seam_IDs, {'PreParenting', 'Midlife', 'EmptyNest', 'Retirement'}));
    assert(Plan_en.Active_Internal_Seams(end).Is_Terminal_Retirement);
    j_exp_en = round((P_en.EmptyNest_Seam_Age - P_en.Adult_Launch_Age_Yrs) / dt_test) + 1;
    assert(Plan_en.Active_Internal_Seams(3).j_idx == j_exp_en && Plan_en.Active_Internal_Seams(3).Grid_Age_Yrs == 50);

    % Policy-endogenous C78 shift (e.g. Super 70 raises Params.Jr)
    P_c78 = P;
    P_c78.Jr = P.Jr + (5.0 / dt_test);
    Plan_c78 = Resolve_Migration_Seam_Indices(P_c78);
    assert(Plan_c78.Active_Internal_Seams(end).j_idx > Plan.Active_Internal_Seams(end).j_idx, ...
        'Raising Params.Jr (Super 70) must shift terminal Retirement seam dynamically');
end

% Out-of-bounds Midlife_Seam_Age must fail fast with IGWelfare:InvalidMidlifeSeamAge
P_bad = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), 3);
P_bad.Enable_Lifecycle_Internal_Migration = true;
P_bad.Midlife_Seam_Age = 26.0;
threw_err = false;
try
    Resolve_Migration_Seam_Indices(P_bad);
catch ME
    threw_err = ~isempty(strfind(ME.identifier, 'InvalidMidlifeSeamAge')); %#ok<STREMP>
end
assert(threw_err, 'Out-of-bounds Midlife_Seam_Age must throw IGWelfare:InvalidMidlifeSeamAge');

%% 3. AUTOMATED ZERO-MAGIC-NUMBER LITERAL AUDIT ON RESOLVE_MIGRATION_SEAM_INDICES.M
res_path = fullfile(igw_root, 'src', 'vfi', 'Resolve_Migration_Seam_Indices.m');
raw_src  = fileread(res_path);
lines    = strsplit(raw_src, sprintf('\n'));
clean_ln = cell(size(lines));
for k = 1:numel(lines)
    ln = regexprep(lines{k}, '''[^'']*''', ''''''); % strip single-quoted strings
    ln = regexprep(ln, '%.*$', '');                 % strip comments
    clean_ln{k} = ln;
end
code_only = strjoin(clean_ln, ' ');
% Remove valid identifier tokens (e.g. j_s1_start, 4x4, 5Yr, 4D) before scanning standalone numeric literals
code_no_ids = regexprep(code_only, '[A-Za-z_][A-Za-z0-9_]*', ' ');
num_tokens  = regexp(code_no_ids, '(?<![A-Za-z0-9_\.])\d+(\.\d+)?([eE][+-]?\d+)?', 'match');
allowed_lit = {'0', '1', '2'};
unapproved  = setdiff(unique(num_tokens), allowed_lit);
assert(isempty(unapproved), ...
    'Unapproved numeric literal(s) in Resolve_Migration_Seam_Indices.m: %s', strjoin(unapproved, ', '));

fprintf('PASS: test_lifecycle_migration_schema_and_parity (all profiles, dt=3/5, PType invariant & literal audit).\n');
end
