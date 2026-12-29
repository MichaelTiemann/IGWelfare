function test_spatial_bellman_exception()
%% WAVE SS2b UNIT TEST: CLONE-ISOLATED SPATIAL BELLMAN EXCEPTION & DEMOGRAPHIC DRIFT
% File: tests/test_spatial_bellman_exception.m

Ensure_Workbench_Initialized;

fprintf('[TEST] Wave SS2b Spatial Bellman Exception Overlay (Clone Isolation & 1.0x Kronecker)...\n');

%% 1. Default 'off' Mode Must Add Zero VFI Calls & Keep Tables 41 / 43 / 43B 0-ULP Invariant
L41_Before = Eval_Resilience_Bellman_Tail_Check('NZ_Dunedin1972', ...
    struct('Spatial_Mode', '4reg', 'Grid_Mode', 'compact', 'Write_CSV', false));

Out_Default = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972', ...
    struct('Spatial_Mode', '5reg', 'Write_CSV', false));
assert(strcmp(Out_Default.Bellman_Exception_Overlay.Exception_Scope, 'off') && ...
       Out_Default.Bellman_Exception_Overlay.Triggered_Count == 0, ...
    'Default Bellman_Exception_Mode must be off with zero VFI solves.');
assert(isequal(Out_Default.Bellman_Exception_Overlay.Candidate_Events(:), ...
       {'Gabrielle_2023'; 'Hormuz_Closure'}), ...
    'Candidate breach events must identify Gabrielle_2023 and Hormuz_Closure.');

%% 2. Opt-In 'on_breach' Shadow Solve on Gabrielle_2023 & Hormuz_Closure
tmp_dir = tempname();
mkdir(tmp_dir);
Out_Exc = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972', ...
    struct('Spatial_Mode', '5reg', 'Bellman_Exception_Mode', 'on_breach', ...
           'Write_CSV', true, 'OutputDir', tmp_dir));

BE   = Out_Exc.Bellman_Exception_Overlay;
T43C = BE.Table43C;

% Verify 0-ULP mainstream invariance between 'off' and 'on_breach' on Table 43 & Table 43B:
assert(isequaln(Out_Default.Table43, Out_Exc.Table43), ...
    'Opt-in Bellman_Exception_Mode mutated mainstream Table 43.');
assert(isequaln(Out_Default.Table43B, Out_Exc.Table43B), ...
    'Opt-in Bellman_Exception_Mode mutated mainstream Table 43B.');

% Verify Table 43C dimensions, CSV export, 1.0x Kronecker ratio, & Markov row sums:
assert(BE.Triggered_Count == 2 && size(T43C, 1) == 2 && size(T43C, 2) == 21, ...
    'Table 43C must have 2 triggered rows x 21 columns.');
assert(exist(Out_Exc.CSV_Path_Table43C, 'file') == 2, 'Table 43C CSV file missing.');
assert(BE.States_Per_Age_Canonical == 26901 && BE.States_Per_Region_Canonical == 726327 && ...
       BE.Max_Kronecker_Ratio_Drift == 0.0 && BE.Zero_ULP_B0_V_MaxDiff == 0.0, ...
    '1.0x Kronecker state-space or 0-ULP B0 anchor breached in Eval_Spatial_Bellman_Exception.');
assert(max(T43C.Markov_RowSum_MaxErr) < 1e-14, 'Markov row-sum stochasticity breached.');

% Verify economic & spatial signs on Rural_North epicentre:
assert(all(T43C.Tail_Hazard_p_Epicentre_Pinned > T43C.Tail_Hazard_p_Pooled), ...
    'Epicentre pinned tail hazard must exceed national-pooled tail hazard on breached events.');
assert(all(T43C.Tail_Hazard_p_Epicentre_LocalFiscal >= T43C.Tail_Hazard_p_Epicentre_Pinned), ...
    'Stand-alone local S5 regime must raise or match epicentre tail hazard vs national grant pooling.');
assert(all(T43C.Epicentre_CE_vs_B0_Pinned_Pct < T43C.Epicentre_CE_vs_B0_Pooled_Pct) && ...
       all(T43C.Epicentre_CE_PinMinusPool_Wedge_pp < 0.0), ...
    'Pinned epicentre welfare CE must be strictly worse than pooled Bellman approximation predicts.');
assert(all(T43C.Epicentre_CE_vs_B0_LocalFiscal_Pct <= T43C.Epicentre_CE_vs_B0_Pinned_Pct + 1e-12), ...
    'Devolved local fiscal stand-alone regime must hurt epicentre welfare at least as much as national grants.');
assert(all(T43C.Epicentre_OutMigration_PinVsPool_pp > 0.0) && ...
       all(T43C.Implied_Epicentre_PopShare_Drift_pp < 0.0), ...
    'Pinned post-shock hollowing must induce positive Gumbel out-migration and negative implied pop drift.');

%% 3. Verify Enable_Bellman_Tail_Feedback = false Collapses All Wedges to Exact Zero
BE_Off = Eval_Spatial_Bellman_Exception('NZ_Dunedin1972', Out_Default.Spatial_Slack_Ledger, ...
    struct('Exception_Scope', 'on_breach', 'Enable_Bellman_Tail_Feedback', false));
assert(max(abs(BE_Off.Table43C.Epicentre_CE_PinMinusPool_Wedge_pp)) == 0.0 && ...
       max(abs(BE_Off.Table43C.Epicentre_OutMigration_PinVsPool_pp)) == 0.0, ...
    'Enable_Bellman_Tail_Feedback=false must collapse all Bellman exception wedges to 0-ULP.');

%% 4. Verify Mainstream Table 41 Cache/Output Invariance & Automated Zero-Magic-Number Audit
L41_After = Eval_Resilience_Bellman_Tail_Check('NZ_Dunedin1972', ...
    struct('Spatial_Mode', '4reg', 'Grid_Mode', 'compact', 'Write_CSV', false));
assert(isequaln(L41_Before.Table41, L41_After.Table41), ...
    'Table 41 drifted after running Eval_Spatial_Bellman_Exception.');

igw_root = fileparts(fileparts(mfilename('fullpath')));
exc_file = fullfile(igw_root, 'src', 'ledgers', 'Eval_Spatial_Bellman_Exception.m');
audit_exc_no_magic_floats(exc_file, [0, 1, 2, 10, 100, 1e-6, 1e-9, 1e-12, 1e-13, 1e-14, 1e-15]);

delete(Out_Exc.CSV_Path);
delete(Out_Exc.CSV_Path_Table43B);
delete(Out_Exc.CSV_Path_Table43C);
rmdir(tmp_dir);

fprintf('  [SUMMARY] Table 43C Shadow Bellman Exception (Rural_North Breaches):\n');
for k = 1:size(T43C, 1)
    fprintf('    %-15s | p_pool=%.3f -> p_ep=%.3f (LocFis=%.3f) | Ep CE: Pool=%+.2f%% -> Pin=%+.2f%% (LocFis=%+.2f%%) | OutMig=%+.2f pp | PopDrift=%+.2f pp\n', ...
        T43C.Event_ID{k}, T43C.Tail_Hazard_p_Pooled(k), ...
        T43C.Tail_Hazard_p_Epicentre_Pinned(k), T43C.Tail_Hazard_p_Epicentre_LocalFiscal(k), ...
        T43C.Epicentre_CE_vs_B0_Pooled_Pct(k), T43C.Epicentre_CE_vs_B0_Pinned_Pct(k), ...
        T43C.Epicentre_CE_vs_B0_LocalFiscal_Pct(k), ...
        T43C.Epicentre_OutMigration_PinVsPool_pp(k), T43C.Implied_Epicentre_PopShare_Drift_pp(k));
end
fprintf('[PASS] test_spatial_bellman_exception: Clone isolation, 1.0x Kronecker, Table 43C & literal audit passed.\n');
end

function audit_exc_no_magic_floats(fpath, allowed_vals)
fid = fopen(fpath, 'r');
assert(fid > 0, sprintf('Could not open %s for literal audit.', fpath));
raw = char(fread(fid, '*uint8')');
fclose(fid);

lines = strsplit(strrep(raw, sprintf('\r\n'), sprintf('\n')), sprintf('\n'));
for i = 1:numel(lines)
    ln = lines{i};
    t  = strtrim(ln);
    if isempty(t) || t(1) == '%'
        continue;
    end
    ln_clean = strip_str_and_comments(ln);
    matches  = regexp(ln_clean, '(?<![A-Za-z0-9_])([0-9]+\.[0-9]+([eE][+-]?[0-9]+)?|[0-9]+[eE][+-]?[0-9]+)(?![A-Za-z0-9_])', 'match');
    for m = 1:numel(matches)
        val = str2double(matches{m});
        if ~any(abs(val - allowed_vals) <= 1e-15 * max(1.0, allowed_vals))
            error('IGWelfare:MagicLiteralDetected', ...
                'Unapproved floating-point literal "%s" on line %d of %s.', matches{m}, i, fpath);
        end
    end
end
end

function out = strip_str_and_comments(ln)
out    = ln;
in_str = false;
n      = numel(ln);
k      = 1;
while k <= n
    ch = ln(k);
    if ~in_str
        if ch == '%'
            out = out(1:(k - 1));
            return;
        elseif ch == ''''
            is_transpose = (k > 1) && ~isempty(regexp(ln(k - 1), '[A-Za-z0-9_.)\]}]', 'once'));
            if ~is_transpose
                in_str = true;
                out(k) = ' ';
            end
        end
    else
        out(k) = ' ';
        if ch == ''''
            if k < n && ln(k + 1) == ''''
                out(k + 1) = ' ';
                k = k + 1;
            else
                in_str = false;
            end
        end
    end
    k = k + 1;
end
end
