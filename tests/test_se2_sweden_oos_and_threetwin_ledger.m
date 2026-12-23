function test_se2_sweden_oos_and_threetwin_ledger()
%% WAVE SE2 CONTRACT TEST: SWEDEN OUT-OF-SAMPLE 5D BELLMAN VALIDATION (TABLES 48/48B) & THREE-TWIN LEDGER (TABLE 49)
% File: tests/test_se2_sweden_oos_and_threetwin_ledger.m
% Verifies:
%   1. Compute_Sweden_OutOfSample_Validation (Tables 48 & 48B):
%      - Exact 0-ULP deep structural lock across all 19 Table 33 parameters simultaneously across
%        5 profiles (NZ_Dunedin1972, FI_Peruskoulu1967, FI_FBC1987, SE_Grundskola1962, SE_SCB1987).
%      - Untuned 5D Bellman + stationary intergenerational transition from SE_Grundskola1962 -> SE_SCB1987
%        compresses IGE (< 0), compresses entry log-skill variance (< 0), cuts Age-20 struggling share,
%        lifts thriving launches (> 0), and diagnoses the post-2008 no-LVT urban housing-entry squeeze
%        relieved by the Aspect-2 LVT + Housing-Compact counterfactual.
%      - Deterministic MD5 cache round-trip parity and isolated tempname() CSV export.
%   2. Compute_ThreeTwin_Comparative_Ledger (Table 49):
%      - Side-by-side NZ_Dunedin1972 (NZD, S2N) x FI_FBC1987 (EUR, N2S) x SE_SCB1987 (SEK, N2S)
%        validation across floating-currency shock cushioning, < 1e-12 quadruple-entry 4-Sector SFC,
%        Estonian vs Blanket CIT FDI dividend retention, and M4 Mandate dominance across all 3 twins.
%   3. Automated numeric-literal & zero-tab audit across new Wave SE2 modules.

Ensure_Workbench_Initialized();
igw_root = getappdata(0, 'IGW_ROOT_DIR');

fprintf('Running test_se2_sweden_oos_and_threetwin_ledger...\n');

tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_tmp = onCleanup(@() rmdir(tmp_dir, 's'));

%% Gate 1: Sweden Out-of-Sample 5D Bellman Validation & 5-Profile 19/19 0-ULP Lock (Tables 48 & 48B)
OOS_SE = Compute_Sweden_OutOfSample_Validation(struct( ...
    'dt', 5, 'n_z_pts', 5, 'Force_Recompute', true, 'Use_Cache', true, ...
    'Write_CSV', true, 'OutputDir', tmp_dir));

assert(OOS_SE.All_Deep_Params_Locked && OOS_SE.Max_Deep_Param_Diff == 0.0 && height(OOS_SE.Table48B) == 19, ...
    'Table 48B 5-profile (NZ x FI67 x FI87 x SE62 x SE87) 19-parameter 0-ULP lock failed.');
assert(exist(OOS_SE.CSV_Path_Table48, 'file') == 2 && exist(OOS_SE.CSV_Path_Table48B, 'file') == 2, ...
    'Table 48 / 48B CSV export missing in scratch sandbox.');
assert(height(OOS_SE.Table48) == 6 && all(isfinite(OOS_SE.Table48.Model_Untuned_Pred)), ...
    'Table 48 must report 6 finite untuned Swedish validation moments.');

% Directional & register-consistency invariants on untuned 1962 -> 1987/2025 5D Bellman swap:
assert(OOS_SE.Delta_IGE_Pct < -8.0, ...
    sprintf('Untuned Grundskola/Maxtaxa Bellman swap must reduce IGE by >8%% (got %.2f%%).', OOS_SE.Delta_IGE_Pct));
assert(OOS_SE.Delta_VarLogSkill_Pct < -8.0, ...
    sprintf('Untuned Grundskola/Maxtaxa Bellman swap must compress Var(ln h) by >8%% (got %.2f%%).', OOS_SE.Delta_VarLogSkill_Pct));
assert(OOS_SE.Struggling_Post_Pct < OOS_SE.Struggling_Pre_Pct && OOS_SE.Thriving_Lift_pp > 5.0, ...
    'Untuned Swedish Bellman swap must cut struggling launches and lift thriving launches.');
assert(OOS_SE.Public_Edu_PctGDP > 4.5 && OOS_SE.Public_Edu_PctGDP < 8.0, ...
    sprintf('Swedish public education GDP share out of realistic bounds: %.2f%%.', OOS_SE.Public_Edu_PctGDP));

% Aspect-2 Housing/LVT counterfactual diagnosis on modern SE_SCB1987:
HW = OOS_SE.Housing_Wedge_Diagnostics;
assert(HW.Q_Ratio_Stockholm_Rural_Aspect2 < HW.Q_Ratio_Stockholm_Rural_SS0 && ...
       HW.Struggling_Share_Aspect2_SS2_Pct <= HW.Struggling_Share_2025_Obs_Pct, ...
    'Aspect-2 LVT + Housing-Compact counterfactual must cool Stockholm/Rural Q wedge and struggling launches.');

% Cache hit round-trip check:
OOS_SE_Cached = Compute_Sweden_OutOfSample_Validation(struct( ...
    'dt', 5, 'n_z_pts', 5, 'Force_Recompute', false, 'Use_Cache', true, 'Write_CSV', false));
assert(max(abs(OOS_SE.Table48.Model_Untuned_Pred - OOS_SE_Cached.Table48.Model_Untuned_Pred)) < 1e-12, ...
    'MD5 cache round-trip drift detected in Compute_Sweden_OutOfSample_Validation.');
fprintf('  [PASS] Gate 1: Sweden 5D Bellman OOS validation (dIGE=%.1f%%, dVar=%.1f%%, Edu=%.2f%% GDP) & 5-profile 0-ULP lock verified.\n', ...
    OOS_SE.Delta_IGE_Pct, OOS_SE.Delta_VarLogSkill_Pct, OOS_SE.Public_Edu_PctGDP);

%% Gate 2: Three-Twin (NZ x FI x SE) Comparative Fiduciary Ledger (Table 49)
TT = Compute_ThreeTwin_Comparative_Ledger(struct( ...
    'Hysteresis_Grid_Mode', 'compact', 'Write_CSV', true, 'OutputDir', tmp_dir));
T49 = TT.Table49;

assert(height(T49) == 3 && exist(TT.CSV_Path, 'file') == 2, 'Table 49 3-twin export failed.');
assert(isequal(T49.Currency_ISO(:), {'NZD'; 'EUR'; 'SEK'}) && ...
       isequal(T49.Primate_Region(:), {'Auckland'; 'Helsinki'; 'Stockholm'}) && ...
       isequal(T49.Hydro_Export_Dir(:), {'S2N'; 'N2S'; 'N2S'}), ...
    'Table 49 currency, primate-city, or hydro-direction triad mismatch.');

% Cross-twin structural & fiduciary invariants across all 3 jurisdictions:
assert(all(T49.SFC_QuadrupleEntry_MaxRelErr < 1e-12), ...
    'All 3 twins must satisfy < 1e-12 GDP-normalized quadruple-entry SFC closure.');
assert(all(T49.Estonian_vs_Blanket_FDISaved_PctGDP0 > 0.0), ...
    'Estonian 0% retained z_h expensing must reduce FDI dividend leakage across NZ, FI, and SE.');
assert(all(T49.M4_Epicentre_Firm_OmegaFP > T49.M1_Epicentre_Firm_OmegaFP) && ...
       all(T49.M1_Parcel_Retreat_PctYr > 0.0) && ...
       all(T49.M4_Parcel_Retreat_PctYr == 0.0) && ...
       all(T49.M4_Shocked_Debt_Yr75_PctGDP < T49.M1_Shocked_Debt_Yr75_PctGDP) && ...
       all(T49.M4_Terminal_Fossil_Cut_Pct > 0.0) && ...
       all(T49.M4_E4_Contracts_Cleared == T49.M4_E4_Contracts_Total), ...
    'Mandate M4 stewardship dominance must hold invariant across NZ, FI, and SE twins.');

% Floating-SEK vs Eurozone-EUR crisis cushion & net-creditor external balance check:
assert(T49.NFA0_PctGDP(3) > 0.0 && T49.NFA0_PctGDP(1) < 0.0, ...
    'SE_SCB1987 must reflect net-creditor NFA/GDP (>0) vs net-debtor NZ_Dunedin1972 (<0).');
assert(abs(T49.Worst_Historical_PeakGDPHit_Pct(3)) < abs(T49.Worst_Historical_PeakGDPHit_Pct(2)), ...
    'Floating-SEK Sweden peak historical GDP trough (-5.1%) must be milder than bilateral/Euro-locked Finland (-10.5%).');
fprintf('  [PASS] Gate 2: Table 49 Three-Twin (NZ x FI x SE) Comparative Fiduciary Ledger verified.\n');

%% Gate 3: Automated Numeric-Literal & Zero-Tab Audit Across Wave SE2 Modules
tab_ch = char(9);
audit_mfiles = { ...
    fullfile(igw_root, 'src', 'ledgers', 'Compute_Sweden_OutOfSample_Validation.m'), ...
    fullfile(igw_root, 'src', 'ledgers', 'Compute_ThreeTwin_Comparative_Ledger.m')};

for kf = 1:numel(audit_mfiles)
    fpath = audit_mfiles{kf};
    txt_f = fileread(fpath);
    assert(isempty(strfind(txt_f, tab_ch)), sprintf('Literal tab found in %s', fpath));
    bad_lits = audit_unapproved_numeric_literals_se2(fpath);
    [~, fn_s, ext_s] = fileparts(fpath);
    assert(isempty(bad_lits), sprintf('Unapproved numeric literals in %s%s: %s', ...
        fn_s, ext_s, strjoin(bad_lits, ', ')));
end

yaml_se2  = fullfile(igw_root, 'profiles', 'SE_SCB1987', 'sectors', 'out_of_sample_validation.yaml');
self_file = fullfile(igw_root, 'tests', 'test_se2_sweden_oos_and_threetwin_ledger.m');
assert(isempty(strfind(fileread(yaml_se2), tab_ch)) && isempty(strfind(fileread(self_file), tab_ch)), ...
    'Literal tab character found in SE2 YAML or test file.');
fprintf('  [PASS] Gate 3: Zero unapproved numeric literals and zero tabs across Wave SE2 modules.\n');

fprintf('[PASS] test_se2_sweden_oos_and_threetwin_ledger passed all gates.\n');
end

function bad = audit_unapproved_numeric_literals_se2(mfile_path)
raw_txt = fileread(mfile_path);
lines   = strsplit(raw_txt, char(10));
allowed = {'0', '0.0', '1', '1.0', '2', '2.0', '10', '10.0', '100', '100.0', ...
           '1e-5', '1e-6', '1e-12', '1e-13', '1e-14', '1e-15'};
bad_set = {};
for i = 1:numel(lines)
    sc = strip_comment_and_strings_se2(lines{i});
    toks = regexp(sc, '(?<![A-Za-z0-9_])(\d+\.?\d*(?:[eE][+-]?\d+)?)(?![A-Za-z0-9_])', 'match');
    for k = 1:numel(toks)
        tk = toks{k};
        if ~ismember(lower(tk), allowed)
            bad_set{end + 1} = sprintf('L%d:%s', i, tk); %#ok<AGROW>
        end
    end
end
bad = unique(bad_set, 'stable');
end

function out = strip_comment_and_strings_se2(ln)
chars  = char(ln);
n      = numel(chars);
buf    = repmat(' ', 1, n);
in_str = false;
idx    = 1;
while idx <= n
    ch = chars(idx);
    if ~in_str && ch == '%'
        break;
    elseif ch == ''''
        prev_ok = (idx == 1) || ~isempty(regexp(chars(idx - 1), '[\s\(\[\{,=;:~&|\+\-\*/<>]', 'once'));
        if ~in_str && prev_ok
            in_str = true;
        elseif in_str
            if idx < n && chars(idx + 1) == ''''
                idx = idx + 1;
            else
                in_str = false;
            end
        else
            buf(idx) = ch;
        end
    elseif ~in_str
        buf(idx) = ch;
    end
    idx = idx + 1;
end
out = buf;
end
