function test_un31_transition_trajectory()
% TEST_UN31_TRANSITION_TRAJECTORY Verifies Compute_UN31_Transition_Trajectory.m:
%   1. Comment-stripped zero-magic-number float literal audit
%   2. 0-ULP caller Params immutability, <1e-14 5-plane & 5->8 spatial conservation at all knots
%   3. Day-0 Hirano-Toda capitalization jump on UN_EQ_02 (top-1% wealth) & UN_EQ_03 (AHC poverty)
%   4. 0.00e+00 pre-unlock Two-Key MIT causality vs. PreAnnounced (Anticipate_SS2 = true)
%   5. Contemporaneous 2026 Finland catch-up milestones, currency hygiene, & tempname() CSV export

    % 1. Comment-stripped float-literal hygiene audit
    allowed_floats = {'0.0', '1.0', '10.0', '100.0', '1e-6', '1e-9', '1e-12', '1e-14', '1e-15'};
    float_pat = '(?<![A-Za-z0-9_.])(\d+\.\d+(?:[eE][+-]?\d+)?|\d+\.(?![A-Za-z_0-9])|\.\d+(?:[eE][+-]?\d+)?|\d+[eE][+-]?\d+)';
    src_path  = which('Compute_UN31_Transition_Trajectory');
    assert(~isempty(src_path), 'Could not locate Compute_UN31_Transition_Trajectory.m on path.');
    src_lines = regexp(fileread(src_path), '\r\n|\n|\r', 'split');
    for ln = 1:numel(src_lines)
        code_ln = regexprep(src_lines{ln}, '''[^'']*''', '');
        code_ln = regexprep(code_ln, '%.*$', '');
        toks    = regexp(code_ln, float_pat, 'match');
        for k = 1:numel(toks)
            assert(ismember(lower(toks{k}), allowed_floats), ...
                sprintf('Unapproved float literal "%s" at line %d of Compute_UN31_Transition_Trajectory.m.', toks{k}, ln));
        end
    end

    tmp_dir = tempname();
    mkdir(tmp_dir);
    Cleanup = onCleanup(@() cleanup_temp_dir(tmp_dir));

    P_NZ   = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972'));
    P_Snap = P_NZ;

    % 2. Default MIT causal run with tempname() CSV export
    Traj_NZ = Compute_UN31_Transition_Trajectory(P_NZ, struct('Write_CSV', true, 'OutputDir', tmp_dir));
    assert(isequaln(P_NZ, P_Snap), 'Caller Params mutated by Compute_UN31_Transition_Trajectory.');
    assert(Traj_NZ.T_Pts == 21 && Traj_NZ.Calendar_Years_T(1) == 2026 && Traj_NZ.Calendar_Years_T(end) == 2086);
    assert(Traj_NZ.Max_Plane_Closure_Err < 1e-14 && Traj_NZ.Max_Spatial_Rollup_Err < 1e-14, ...
        'UN-31 trajectory plane or spatial conservation exceeded 1e-14.');

    % Permanent ker(H) rows must remain NaN across every time knot and spatial column
    tc = Traj_NZ.UNSpec.Tier_C_Mask;
    assert(sum(tc) == 3 && all(all(all(isnan(Traj_NZ.SS1_Foundation.Y_31x8xT(tc, :, :))))), ...
        'Permanent Tier C ker(H) rows must remain NaN across all 31x8x21 cells.');

    % 3. Day-0 Hirano-Toda capitalization jump at t = 1 (Year 0) vs slow cohort stocks at t = 1
    idx_top1 = find(strcmp(Traj_NZ.UNSpec.ID, 'UN_EQ_02'), 1);
    idx_ahc  = find(strcmp(Traj_NZ.UNSpec.ID, 'UN_EQ_03'), 1);
    idx_pisa = find(strcmp(Traj_NZ.UNSpec.ID, 'UN_CW_06'), 1);
    assert(Traj_NZ.SS1_Foundation.Y_31x8xT(idx_top1, 5, 1) < Traj_NZ.UNSpec.Spatial.Y_SS0_8(idx_top1, 5), ...
        'Day-0 Hirano-Toda Auckland capitalization must compress top-1% wealth at t=1 (Year 0).');
    assert(Traj_NZ.SS1_Foundation.Y_31x8xT(idx_ahc, 5, 1) < Traj_NZ.UNSpec.Spatial.Y_SS0_8(idx_ahc, 5), ...
        'Day-0 Hirano-Toda Auckland capitalization must reduce AHC poverty pressure at t=1.');
    assert(abs(Traj_NZ.SS1_Foundation.Y_Nat_31xT(idx_pisa, 1) - Traj_NZ.UNSpec.SS0_Baseline(idx_pisa)) < 1e-12, ...
        'Slow cohort PISA stock must not jump prematurely on Day 0.');

    % 4. Exact 0.00e+00 Two-Key pre-unlock causality (Anticipate_SS2 = false) vs PreAnnounced
    assert(Traj_NZ.Pre_Unlock_MaxDiff == 0.0, ...
        sprintf('Expected 0.00e+00 pre-unlock SS2 leakage under MIT, got %.3e.', Traj_NZ.Pre_Unlock_MaxDiff));
    Traj_Pre = Compute_UN31_Transition_Trajectory(P_NZ, struct('Anticipate_SS2', true));
    assert(Traj_Pre.Pre_Unlock_MaxDiff > 1e-5, ...
        'Anticipate_SS2=true must induce pre-unlock forward-looking capitalization.');

    % 5. End-of-horizon SS1/SS2 improvement, BAU SS0 erosion, currency hygiene, & CSV integrity
    act      = ~tc;
    hib_sgn  = double(Traj_NZ.UNSpec.Higher_Is_Better(act)) - double(~Traj_NZ.UNSpec.Higher_Is_Better(act));
    goal_ss1 = hib_sgn .* Traj_NZ.SS1_Foundation.Delta_Eta_Nat_31xT(act, end);
    goal_s12 = hib_sgn .* Traj_NZ.SS1_to_SS2_Ref.Delta_Eta_Nat_31xT(act, end);
    assert(sum(goal_ss1 > 0.0) >= 22 && mean(goal_s12) > mean(goal_ss1), ...
        sprintf('Expected >=22/28 improved under SS1 (got %d) and strictly higher mean goal dEta under SS1->SS2.', sum(goal_ss1 > 0.0)));

    idx_trust = find(strcmp(Traj_NZ.UNSpec.ID, 'UN_SR_05'), 1);
    assert(Traj_NZ.SS0_BAU.Y_Nat_31xT(idx_trust, end) < Traj_NZ.UNSpec.SS0_Baseline(idx_trust), ...
        'BAU SS0 LTFM debt drift must erode institutional/fiscal stewardship score over time.');

    idx_inc = find(strcmp(Traj_NZ.UNSpec.ID, 'UN_CW_01'), 1);
    assert(~Traj_NZ.Comparable_FI_Mask_31x1(idx_inc) && isnan(Traj_NZ.FI_CatchUp_Year_SS1_31x1(idx_inc)), ...
        'Cross-currency kNZD vs kEUR level row UN_CW_01 must be excluded from raw level catch-up.');
    assert(sum(isfinite(Traj_NZ.FI_CatchUp_Year_SS12_31x1)) >= 8, ...
        'Expected NZ SS1->SS2_Ref to match or surpass contemporaneous 2026 Finland on >=8 non-currency UN indicators.');

    assert(isfile(Traj_NZ.CSV_Path), 'Expected Table44_UN31_Transition CSV in tempname() dir.');
    csv_lines = regexp(strtrim(fileread(Traj_NZ.CSV_Path)), '\r\n|\n|\r', 'split');
    assert(numel(csv_lines) == 1 + 31 * 21, 'Expected 1 header + 651 rows in UN-31 transition CSV.');

    % 6. Out-of-sample Finnish twin trajectory verification (no Peruskoulu double-count)
    Traj_FI = Compute_UN31_Transition_Trajectory('FI_FBC1987');
    assert(Traj_FI.Pre_Unlock_MaxDiff == 0.0 && Traj_FI.Max_Plane_Closure_Err < 1e-14 && ...
           Traj_FI.Max_Spatial_Rollup_Err < 1e-14, ...
        'Finnish UN-31 trajectory failed causality or <1e-14 conservation.');

    fprintf('[PASS] test_un31_transition_trajectory: literal audit, Day-0 GE jump, 0-ULP MIT causality, FI catch-up, & CSV verified.\n');
end

function cleanup_temp_dir(d)
    if isfolder(d)
        files = dir(fullfile(d, '*'));
        for k = 1:numel(files)
            if ~files(k).isdir
                delete(fullfile(d, files(k).name));
            end
        end
        rmdir(d);
    end
end
