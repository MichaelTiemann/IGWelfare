function test_wave_h2_cohort_horserace()
%% TEST_WAVE_H2_COHORT_HORSERACE
% Verifies Wave H2 pure-upstream ledger, literal audit, exact additivity, and headless A3 plot:
%   1. Zero unapproved magic floating-point literals in Compute_T2009_Drift_And_Cohort_HorseRace_Ledger.m.
%   2. Exact (< 1e-12) 4-way additive conservation of Dunedin 1972 -> T2009 -> SS0 + Shocks -> GUiNZ 2026
%      and Finland 1967 -> T2009 -> FBC1987 2026 across all 4 regions + National.
%   3. Economic findings: high spatial correlation r > 0.90 on NZ 4-region struggle, positive metro GUiNZ
%      cohort residual in Auckland/Large, and > 90% of Finland's Gate 1-2 struggle compression banked by 2009.
%   4. Headless ISO A3_landscape figure & CSV export in isolated tempname() directory.

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(repo_root);
setup_igw_paths(true);

%% 1. Automated Literal & Zero-For-Loop Vectorization Audit (Rule 8.3 & Vectorization Skill)
ledger_file = fullfile(repo_root, 'src', 'ledgers', 'Compute_T2009_Drift_And_Cohort_HorseRace_Ledger.m');
plot_file   = fullfile(repo_root, 'plots', 'hero_and_sankey', 'Plot_T2009_Drift_And_Cohort_HorseRace.m');
audit_zero_magic_literals(ledger_file);
bpr_file    = fullfile(repo_root, 'src', 'config', 'Build_Phase_Registry.m');
audit_zero_for_loops(ledger_file);
audit_zero_for_loops(plot_file);
audit_max_for_loops(bpr_file, 1);

%% 2. Pure Upstream Ledger Conservation & Two-Era Findings
tmp_dir = tempname();
mkdir(tmp_dir);
orig_vis = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'off');
cleanup_h2 = onCleanup(@() teardown_h2(tmp_dir, orig_vis)); %#ok<NASGU>

Led = Compute_T2009_Drift_And_Cohort_HorseRace_Ledger( ...
    struct('Write_CSV', true, 'OutputDir', tmp_dir));

check(exist(Led.CSV_EraDrift,  'file') == 2, 'Table45A EraDrift CSV missing');
check(exist(Led.CSV_HorseRace, 'file') == 2, 'Table45B HorseRace CSV missing');

NZH = Led.NZ_HorseRace;
FIH = Led.FI_HorseRace;

check(NZH.Additivity_Residual_pp < 1e-12, ...
    sprintf('NZ horse-race additivity residual %.3e >= 1e-12', NZH.Additivity_Residual_pp));
check(FIH.Additivity_Residual_pp < 1e-12, ...
    sprintf('FI horse-race additivity residual %.3e >= 1e-12', FIH.Additivity_Residual_pp));

% NZ: Unshocked 1972 Dunedin SS0 has inverse rural-heavy gradient (r < -0.80 vs GUiNZ);
% propagating post-2009 shocks + urban AHC squeeze flips level correlation positive (r_level > 0.85)
% and matches the 4-region cohort shift with r_delta > 0.98.
check(NZH.Spatial_Pearson_Unshocked_r < -0.80, ...
    sprintf('Expected unshocked Dunedin vs GUiNZ spatial r < -0.80, got %.4f', NZH.Spatial_Pearson_Unshocked_r));
check(NZH.Spatial_Pearson_Level_r > 0.85, ...
    sprintf('Expected shocked Dunedin vs GUiNZ level spatial r > 0.85, got %.4f', NZH.Spatial_Pearson_Level_r));
check(NZH.Spatial_Pearson_Delta_r > 0.98, ...
    sprintf('Expected NZ cohort-shift delta spatial correlation r > 0.98, got %.4f', NZH.Spatial_Pearson_Delta_r));
check(NZH.Explained_Share_1972_2026_Pct_5(5) > 50.0 && NZH.Explained_Share_1972_2026_Pct_5(5) < 98.0, ...
    'Expected NZ national 1972->2026 price/shock explained share in (50%, 98%)');
check(NZH.Modern_Cohort_Residual_pp_5(4) > NZH.Modern_Cohort_Residual_pp_5(1), ...
    'Expected Auckland modern GUiNZ cohort residual to exceed Rural residual');

% Finland: > 95% of 1967->2026 struggle compression was already banked by T2009, while debt & HILMO came post-2009
check(FIH.Pre2009_Banked_Share_Pct_5(5) > 95.0, ...
    sprintf('Expected >95%% of FI struggle compression banked by 2009, got %.2f%%', FIH.Pre2009_Banked_Share_Pct_5(5)));
d_debt_fi_pre  = Led.FI_Era.NetDebt_PctGDP_3(2) - Led.FI_Era.NetDebt_PctGDP_3(1);
d_debt_fi_post = Led.FI_Era.NetDebt_PctGDP_3(3) - Led.FI_Era.NetDebt_PctGDP_3(2);
d_psy_fi_pre   = Led.FI_Era.Psy_Share_Pct_3(2)  - Led.FI_Era.Psy_Share_Pct_3(1);
d_psy_fi_post  = Led.FI_Era.Psy_Share_Pct_3(3)  - Led.FI_Era.Psy_Share_Pct_3(2);
check(d_debt_fi_post > d_debt_fi_pre && d_psy_fi_post > 2.0 * d_psy_fi_pre, ...
    'Expected Finland post-2009 EDP debt & HILMO psychiatric surge to exceed pre-2009 shift');

%% 3. Headless ISO A3_landscape Figure Export Verification
POut = Plot_T2009_Drift_And_Cohort_HorseRace( ...
    struct('OutputDir', tmp_dir, 'Write_CSV', false));
check(exist(POut.FigurePath, 'file') == 2, 'Wave H2 figure PNG not exported');
d_png = dir(POut.FigurePath);
check(~isempty(d_png) && d_png(1).bytes > 20000, 'Exported PNG unexpectedly small');

POut3E = Plot_T2009_3Epoch_Sankey_Drift_Forensic(struct('OutputDir', tmp_dir));
check(exist(POut3E.FigurePath, 'file') == 2, 'Wave H 3-Epoch Sankey Drift Forensic PNG not exported');

sk_html = fileread(fullfile(repo_root, 'docs', 'igwelfare_sankey_explorer.html'));
check(~isempty(strfind(sk_html, 'id="btnPhaseT2009"')) && ...
      ~isempty(strfind(sk_html, 'T2009_Pop_Pct')) && ...
      ~isempty(strfind(sk_html, '"t2009Title"')), ...
      'docs/igwelfare_sankey_explorer.html missing T2009 button or 5-phase embedded payload');

fprintf('PASS: test_wave_h2_cohort_horserace (Literal Audit, Conservation, NZ/FI Horse-Race, & Headless A3 PNG).\n');
end

function audit_zero_magic_literals(fpath)
raw = fileread(fpath);
lines = strsplit(raw, char(10));
allowed = [0, 1, -1, 2, 3, 4, 5, 10, 100, 1e-6, 1e-9, 1e-12, 1e-13, 1e-14, 1e-15];
for k = 1:numel(lines)
    ln = lines{k};
    pct_ix = find(ln == '%', 1, 'first');
    if ~isempty(pct_ix)
        ln = ln(1:(pct_ix - 1));
    end
    % Strip quoted strings
    ln = regexprep(ln, '''[^'']*''', '');
    toks = regexp(ln, '(?<![A-Za-z0-9_])([0-9]+\.[0-9]+([eE][+-]?[0-9]+)?|[0-9]+[eE][+-]?[0-9]+)', 'match');
    for t = 1:numel(toks)
        val = str2double(toks{t});
        if ~any(abs(val - allowed) <= 1e-15)
            error('IGW:LiteralAudit', ...
                'Unapproved floating-point literal "%s" on line %d of %s', toks{t}, k, fpath);
        end
    end
end
end

function teardown_h2(tmp_dir, orig_vis)
set(0, 'DefaultFigureVisible', orig_vis);
if exist(tmp_dir, 'dir') == 7
    rmdir(tmp_dir, 's');
end
end

function check(cond, msg)
if ~cond
    error('IGW:TestFailure', 'test_wave_h2_cohort_horserace: %s', msg);
end
end

function audit_zero_for_loops(fpath)
raw = fileread(fpath);
lines = strsplit(raw, char(10));
for k = 1:numel(lines)
    ln = lines{k};
    pct_ix = find(ln == '%', 1, 'first');
    if ~isempty(pct_ix), ln = ln(1:(pct_ix - 1)); end
    ln = regexprep(ln, '''[^'']*''', '');
    if ~isempty(regexp(ln, '(^|[^A-Za-z0-9_])(for|while)\s+[A-Za-z_]', 'once'))
        error('IGW:VectorizationAudit', ...
            'Scalar for/while loop detected on line %d of %s (must be 100%% vectorized)', k, fpath);
    end
end
end

function audit_max_for_loops(fpath, max_allowed)
raw = fileread(fpath);
lines = strsplit(raw, char(10));
n_loops = 0;
for k = 1:numel(lines)
    ln = lines{k};
    pct_ix = find(ln == '%', 1, 'first');
    if ~isempty(pct_ix), ln = ln(1:(pct_ix - 1)); end
    ln = regexprep(ln, '''[^'']*''', '');
    if ~isempty(regexp(ln, '(^|[^A-Za-z0-9_])(for|while)\s+[A-Za-z_]', 'once'))
        n_loops = n_loops + 1;
    end
end
if n_loops > max_allowed
    error('IGW:VectorizationAudit', ...
        'Detected %d for/while loops in %s (max allowed = %d)', n_loops, fpath, max_allowed);
end
end
