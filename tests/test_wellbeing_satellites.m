function test_wellbeing_satellites()
% TEST_WELLBEING_SATELLITES Verifies Compute_Wellbeing_Satellites.m across NZ & FI twins:
%   1. Zero-magic-number float-literal hygiene audit
%   2. 0-ULP caller immutability, ker(H) = NaN disabled default, & exact SS0 zero identity
%   3. Gender Pay Gap: NZ C25 Pay Equity polarity & FI Kotihoidontuki care-penalty compression
%   4. Pareto Top-1% Wealth: Day-0 Hirano-Toda Q capitalization & SS1 LVT/estate tail compression
%   5. 250m Transit Connectivity: Topkis TOD supermodularity (+C32 +C73) & <1e-14 5->8 rollup

    % 1. Comment-stripped float-literal hygiene audit (ignoring struct.field names like P0.r)
    allowed_floats = {'0.0', '1.0', '10.0', '100.0', '1e-6', '1e-9', '1e-12', '1e-14', '1e-15'};
    float_pat = '(?<![A-Za-z0-9_.])(\d+\.\d+(?:[eE][+-]?\d+)?|\d+\.(?![A-Za-z_0-9])|\.\d+(?:[eE][+-]?\d+)?|\d+[eE][+-]?\d+)';
    src_path  = which('Compute_Wellbeing_Satellites');
    assert(~isempty(src_path), 'Could not locate Compute_Wellbeing_Satellites.m on path.');
    src_lines = regexp(fileread(src_path), '\r\n|\n|\r', 'split');
    for ln = 1:numel(src_lines)
        code_ln = regexprep(src_lines{ln}, '''[^'']*''', '');
        code_ln = regexprep(code_ln, '%.*$', '');
        toks    = regexp(code_ln, float_pat, 'match');
        for k = 1:numel(toks)
            assert(ismember(lower(toks{k}), allowed_floats), ...
                sprintf('Unapproved float literal "%s" at line %d of Compute_Wellbeing_Satellites.m.', toks{k}, ln));
        end
    end

    P_NZ      = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972'));
    P_NZ_Snap = P_NZ;
    en_opts   = struct('Enable_Satellites', true);

    % 2. Default dormant ker(H) = NaN behavior vs. enabled SS0 zero-perturbation identity
    Sat_Off = Compute_Wellbeing_Satellites(P_NZ, 'ss1_clean_base');
    assert(isequaln(P_NZ, P_NZ_Snap), 'Caller Params struct mutated by Compute_Wellbeing_Satellites.');
    assert(isequal(Sat_Off.Enabled_3, false(3, 1)), 'Satellites must default to disabled.');
    assert(max(abs(Sat_Off.DX_Tilde_3x4(:))) == 0.0 && all(isnan(Sat_Off.Y_3x8(:))), ...
        'Disabled satellites must emit zero DX_Tilde and NaN natural-unit outcomes.');

    Sat_SS0 = Compute_Wellbeing_Satellites(P_NZ, 'baseline_2023', en_opts);
    assert(max(abs(Sat_SS0.DX_Tilde_3x4(:))) < 1e-15 && max(abs(Sat_SS0.Delta_Y_3x8(:))) < 1e-14, ...
        'Enabled SS0 baseline call must produce zero perturbation (< 1e-14).');
    assert(Sat_SS0.Max_Spatial_Rollup_Err < 1e-14, 'SS0 4<->5->8 spatial rollup exceeded 1e-14.');

    % 3. Satellite 1 (Gender Pay Gap): NZ C25 Pay Equity repeal vs. settlement & FI Kotihoidontuki
    Sat_C25_Cut = Compute_Wellbeing_Satellites(P_NZ, '-C25', en_opts);
    Sat_C25_Set = Compute_Wellbeing_Satellites(P_NZ, '+C25', en_opts);
    assert(Sat_C25_Cut.Delta_Y_3x8(1, 8) > 0.0 && all(Sat_C25_Cut.Diagnostics.GPG_Occ_Wedge_1x4 > 0.0), ...
        'Repealing 33 Pay Equity claims (-C25) must widen NZ gender pay gap.');
    assert(Sat_C25_Set.Delta_Y_3x8(1, 8) < 0.0 && all(Sat_C25_Set.Diagnostics.GPG_Occ_Wedge_1x4 < 0.0), ...
        'Settling Pay Equity claims (+C25) must compress NZ gender pay gap.');

    P_FI     = Configure_Model_Params(struct('Profile_ID', 'FI_FBC1987'));
    Sat_Koti = Compute_Wellbeing_Satellites(P_FI, 'fi25_repeal_kotihoidontuki_only', en_opts);
    assert(Sat_Koti.Delta_Y_3x8(1, 8) < 0.0 && all(Sat_Koti.Diagnostics.GPG_Care_Wedge_1x4 < 0.0), ...
        'Repealing Finnish Kotihoidontuki must compress gender earnings gap via care-penalty channel.');

    % 4. Satellite 2 (Pareto Top-1% Wealth): Day-0 Hirano-Toda capitalization & SS1 tail compression
    T_ge = 21;
    spec_path = repmat(struct('Code', 'SS1_Trans', 's_SS1', 0.0, 's_SS2', 0.0), 1, T_ge);
    for t = 1:T_ge
        spec_path(t).s_SS1 = min(1.0, (t - 1) / 5.0);
    end
    GE_Path  = Solve_Spatial_GE_Transition(P_NZ, spec_path);
    day0_opt = struct('Enable_Satellites', true, 'Q_Mult_Override_1x4', GE_Path.Q_mult_TxN(1, :));
    Sat_Day0 = Compute_Wellbeing_Satellites(P_NZ, 'baseline_2023', day0_opt);
    assert(GE_Path.Q_mult_TxN(1, 4) < 1.0 && Sat_Day0.Delta_Y_3x8(2, 5) < 0.0, ...
        'Day-0 Hirano-Toda Auckland housing capitalization must immediately compress top-1% wealth share.');

    Sat_SS1 = Compute_Wellbeing_Satellites(P_NZ, 'ss1_clean_base', en_opts);
    Sat_SS2 = Compute_Wellbeing_Satellites(P_NZ, 'ss2_clean_base', en_opts);
    assert(all(Sat_SS1.Diagnostics.Pareto_Alpha_1x4 > Sat_SS1.Diagnostics.Pareto_Alpha_SS0) && ...
           Sat_SS1.Delta_Y_3x8(2, 8) < 0.0, ...
        'SS1 LVT/estate/YouthGrant compact must raise Pareto alpha and compress top-1% wealth share.');
    assert(Sat_SS1.Delta_Y_3x8(2, 5) < Sat_SS1.Delta_Y_3x8(2, 6), ...
        'Auckland top-1% wealth share compression must exceed Rural under SS1.');

    % 5. Satellite 3 (250m Transit): Topkis TOD supermodularity (+C32 +C73) & daily commute relief
    Sat_32   = Compute_Wellbeing_Satellites(P_NZ, '+C32', en_opts);
    Sat_73   = Compute_Wellbeing_Satellites(P_NZ, '+C73', en_opts);
    Sat_3273 = Compute_Wellbeing_Satellites(P_NZ, '+C32 +C73', en_opts);
    tod_syn  = Sat_3273.DX_Tilde_3x4(3, :) - Sat_32.DX_Tilde_3x4(3, :) - Sat_73.DX_Tilde_3x4(3, :);
    assert(tod_syn(3) > 1e-4 && tod_syn(4) > 1e-4 && tod_syn(4) > tod_syn(1), ...
        'Joint +C32 +C73 must exhibit positive urban Topkis TOD supermodularity on 250m transit.');
    assert(Sat_32.Delta_Y_3x8(3, 7) > Sat_32.Delta_Y_3x8(3, 6) && ...
           Sat_32.Diagnostics.Commute_Min_Day_Policy_1x4(4) < Sat_32.Diagnostics.Commute_Min_Day_SS0_1x4(4), ...
        '+C32 must lift Urban 250m transit more than Rural and cut Auckland daily commute minutes.');

    % 6. Monotonic SS0 -> SS1 -> SS2 improvement & <1e-14 spatial conservation across NZ & FI
    Sat_FI_SS2 = Compute_Wellbeing_Satellites(P_FI, 'FI_SS2', en_opts);
    assert(Sat_SS1.Max_Spatial_Rollup_Err < 1e-14 && Sat_SS2.Max_Spatial_Rollup_Err < 1e-14 && ...
           Sat_FI_SS2.Max_Spatial_Rollup_Err < 1e-14, ...
        '4<->5->8 spatial conservation exceeded 1e-14 under SS1/SS2.');
    assert(all(Sat_SS2.Delta_Y_3x8(1, :) < 0.0) && all(Sat_SS2.Delta_Y_3x8(2, :) < 0.0) && ...
           all(Sat_SS2.Delta_Y_3x8(3, :) > 0.0), ...
        'NZ SS2 must improve all 3 satellites across all 8 spatial columns.');
    assert(all(Sat_FI_SS2.Delta_Y_3x8(1, :) < 0.0) && all(Sat_FI_SS2.Delta_Y_3x8(2, :) < 0.0) && ...
           all(Sat_FI_SS2.Delta_Y_3x8(3, :) > 0.0), ...
        'FI SS2 must improve all 3 satellites across all 8 spatial columns.');

    fprintf('[PASS] test_wellbeing_satellites: literal audit, C25/Kotihoidontuki, Day-0 Pareto Q, TOD synergy, and <1e-14 rollup verified.\n');
end
