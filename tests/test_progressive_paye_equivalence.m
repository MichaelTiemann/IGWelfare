function test_progressive_paye_equivalence()
%% VERIFICATION SUITE: ISO-BELLMAN PROGRESSIVE PAYE EQUIVALENCE LEDGER (TABLES 37 & 38)
% File: tests/test_progressive_paye_equivalence.m

here     = fileparts(mfilename('fullpath'));
igw_root = fileparts(here);
addpath(igw_root);
setup_igw_paths();
clear Load_Empirical_Profile;

profiles = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_Peruskoulu1967', 'FI_FBC1987'};
modes    = {'4reg', '5reg'};

fprintf('=== Running test_progressive_paye_equivalence ===\n');

%% 1. PROFILE SCHEMA & DATASPEC.DIGEST 0-BIT CACHE INVARIANCE CHECK
for p_i = 1:numel(profiles)
    pid = profiles{p_i};
    for m_i = 1:numel(modes)
        spm = modes{m_i};
        DS  = Load_Empirical_Profile(pid, spm);
        assert(isfield(DS, 'PAYE_Schedule_Overlay') && isstruct(DS.PAYE_Schedule_Overlay), ...
            'Missing PAYE_Schedule_Overlay on %s (%s).', pid, spm);

        % Verify DataSpec.Digest is 100% invariant to PAYE_Schedule_Overlay removal:
        excl_leg = {'Profile_Dir', 'Parent_Profile_Dir', 'Inheritance_Chain', 'Profile_Dir_Chain', 'Spatial_Mode', 'Energy_Grid_Overlay', ...
            'Local_Government_Overlay', 'PAYE_Schedule_Overlay', 'Educator_Workforce_Overlay', 'Lifecycle_Migration', 'Gender_PType', 'Spatial_5Reg', 'Spatial_4Reg', ...
            'Infrastructure_Baseline', 'Headline_Targets', 'Sankey_Priors', ...
            'Time_Ledger_Baseline', 'Nature_Ledger_Baseline', 'Innovation_Ledger_Baseline', ...
            'Historical_T2009', 'Digest'};
        payload_ref = rmfield(DS, excl_leg);
        digest_ref  = IGW_MD5_Hex(payload_ref);
        assert(strcmp(DS.Digest, digest_ref), ...
            'DataSpec.Digest drifted on %s (%s): got %s vs expected %s.', pid, spm, DS.Digest, digest_ref);
    end
end
% Verify TEMPLATE_Profile manifest also carries valid PAYE_Schedule_Overlay:
tpl_yaml = Read_IGW_YAML(fullfile(igw_root, 'profiles', 'TEMPLATE_Profile', 'profile.yaml'));
assert(isfield(tpl_yaml, 'PAYE_Schedule_Overlay') && isfield(tpl_yaml.PAYE_Schedule_Overlay, 'Bracket_Thresholds_Curr'), ...
    'TEMPLATE_Profile missing PAYE_Schedule_Overlay.');
fprintf('  [PASS] All 4 empirical profiles + TEMPLATE_Profile load PAYE_Schedule_Overlay with 0-bit DataSpec.Digest invariance.\n');

%% 2. EXACT FISCAL EQUIVALENCE, NON-NEGATIVITY & PROGRESSIVITY ACROSS PROFILES
tmp_out = tempname();
mkdir(tmp_out);
cleanup_paye = onCleanup(@() local_cleanup_paye(tmp_out)); %#ok<NASGU>

for p_i = 1:numel(profiles)
    pid = profiles{p_i};
    P   = Configure_Model_Params(struct('Profile_Name', pid, 'Spatial_Mode', '4reg', 'dt', 3));
    Out = Compute_Progressive_PAYE_Equivalence_Ledger(P, [], struct('Write_CSV', true, 'OutputDir', tmp_out));

    % (a) SS0 effective rate reconciliation
    ss0_cred = Out.Credit_Reconciliation;
    assert(Out.Delta_tau_l > 0.01, 'Expected positive SS2 Delta_tau_l cut on %s.', pid);
    assert(Out.Max_Fiscal_Parity_Err_BCurr < 1e-12, ...
        'Fiscal parity error %.3e BCurr on %s exceeds 1e-12.', Out.Max_Fiscal_Parity_Err_BCurr, pid);

    % (b) Statutory rates must stay strictly within [0, r_SS0]
    assert(all(Out.Rates_SS2_Arm1_Uniform   >= -1e-15) && all(Out.Rates_SS2_Arm1_Uniform   <= Out.Rates_SS0 + 1e-15), 'Arm 1 rate bounds failed on %s.', pid);
    assert(all(Out.Rates_SS2_Arm2_Middle    >= -1e-15) && all(Out.Rates_SS2_Arm2_Middle    <= Out.Rates_SS0 + 1e-15), 'Arm 2 rate bounds failed on %s.', pid);
    assert(all(Out.Rates_SS2_Arm3_ZeroFirst >= -1e-15) && all(Out.Rates_SS2_Arm3_ZeroFirst <= Out.Rates_SS0 + 1e-15), 'Arm 3 rate bounds failed on %s.', pid);

    % (c) Uniform Arm 1 cuts every bracket by identical Delta_tau_l when r_1 > Delta_tau_l
    if Out.Rates_SS0(1) > Out.Delta_tau_l + 1e-9
        assert(max(abs(Out.Rate_Cuts_Arm1_pp - Out.Delta_tau_l_pp)) < 1e-10, ...
            'Arm 1 uniform pp cut mismatch on %s.', pid);
    end

    % (d) Arm 2 concentrates a strictly larger pp cut on working/middle brackets than Arm 1
    assert(Out.Rate_Cuts_Arm2_pp(1) > Out.Rate_Cuts_Arm1_pp(1) + 0.10, ...
        'Expected Arm 2 middle-targeted cut to exceed Arm 1 uniform cut on %s.', pid);
    assert(abs(Out.Rate_Cuts_Arm2_pp(end)) < 1e-12, ...
        'Expected Arm 2 top bracket rate change to be 0.00 pp on %s.', pid);

    % (e) Reynolds-Smolensky redistributive progressivity ordering
    rs_mono = Out.Progressivity.Monolithic_Flat_TauL.Reynolds_Smolensky_RS;
    rs_a1   = Out.Progressivity.SS2_Arm1_Uniform.Reynolds_Smolensky_RS;
    rs_a2   = Out.Progressivity.SS2_Arm2_Middle.Reynolds_Smolensky_RS;
    rs_a3   = Out.Progressivity.SS2_Arm3_ZeroFirst.Reynolds_Smolensky_RS;
    assert(abs(rs_mono) < 1e-13, 'Monolithic flat tau_l must have RS == 0 (got %.3e).', rs_mono);
    assert(rs_a1 > 0.01 && rs_a2 > rs_a1 && rs_a3 >= rs_a1, ...
        'Progressivity ordering violated on %s: mono=%.4f, A1=%.4f, A2=%.4f, A3=%.4f.', pid, rs_mono, rs_a1, rs_a2, rs_a3);

    % (f) CSV export check for Tables 37 & 38
    assert(~isempty(Out.CSV37_Path) && isfile_compat(Out.CSV37_Path), 'Missing Table 37 CSV for %s.', pid);
    assert(~isempty(Out.CSV38_Path) && isfile_compat(Out.CSV38_Path), 'Missing Table 38 CSV for %s.', pid);

    fprintf('  [PASS] %-18s | tau_l: %.2f%% -> %.2f%% (%.2f pp, %.2f B%s/yr) | Arm1: -%.2f pp | Arm2(mid): -%.2f pp | Arm3(r1): %.2f%% -> %.2f%% | rawSS0=%.2f%%\n', ...
        pid, 100*Out.tau_l_SS0, 100*Out.tau_l_SS2, -Out.Delta_tau_l_pp, Out.SS2_PAYE_Dividend_BCurr_Yr, ...
        Out.Currency_ISO, Out.Rate_Cuts_Arm1_pp(1), Out.Rate_Cuts_Arm2_pp(1), ...
        100*Out.Rates_SS0(1), 100*Out.Rates_SS2_Arm3_ZeroFirst(1), 100*ss0_cred.Raw_Gross_AvgRate_SS0);
end

%% 3. 5-REGION DISAGGREGATION & SOLVED 5D VFI TENSOR PATH CHECK
P5   = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'Spatial_Mode', '5reg', 'dt', 3));
Out5 = Compute_Progressive_PAYE_Equivalence_Ledger(P5, [], struct('Write_CSV', false));
assert(numel(Out5.Regions) == 5 && Out5.Max_Fiscal_Parity_Err_BCurr < 1e-12, ...
    '5reg PAYE equivalence check failed.');

% Synthetic 5D [61, 7, 9, 7, J] Phases struct array matching Build_Phase_Registry & Solve_VFI_PhaseSplit:
P4 = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'Spatial_Mode', '4reg', 'dt', 3));
[P4_ss0, ~, ~] = Compose_Policy_Bundle(P4,     struct(), 'ss0_2023');
[P4_ss2, ~, ~] = Compose_Policy_Bundle(P4_ss0, struct(), 'ss2_clean_base');
Dist_Syn = struct();
Pol_Syn  = struct();
sz5      = [61, 7, 9, 7, P4.J];
for r_k = 1:numel(P4.Regions)
    ht = ['HH_', P4.Regions{r_k}];
    d5 = ones(sz5);
    d5(:, :, :, :, P4.Jr:end) = 0.15;
    d5 = d5 / sum(d5(:));
    p5 = ones([5, sz5]);
    p5(1, :, :, :, :, 1:(P4.Jr - 1)) = 3; % Working-age l_idx = 3
    p5(1, :, 5:7, :, 5:7, 1:(P4.Jr - 1)) = 4; % Full-time high-skill l_idx = 4
    p5(1, :, :, :, :, P4.Jr:end) = 1; % Retired l_idx = 1 (l == 0)
    Dist_Syn.(ht) = d5;
    Pol_Syn.(ht)  = p5;
end
Phases_Syn = struct( ...
    'Code',   {'SS0', 'SS2'}, ...
    'Dist',   {Dist_Syn, Dist_Syn}, ...
    'Pol',    {Pol_Syn,  Pol_Syn}, ...
    'Params', {P4_ss0,   P4_ss2});

Out_VFI = Compute_Progressive_PAYE_Equivalence_Ledger(P4, Phases_Syn, struct('Write_CSV', false));
assert(strcmp(Out_VFI.Source_Distribution_Mode, 'Solved_Bellman_VFI_Tensors'), ...
    'Expected Solved_Bellman_VFI_Tensors mode when Phases struct carries 5D tensors.');
assert(Out_VFI.Max_Fiscal_Parity_Err_BCurr < 1e-12, ...
    '5D VFI tensor fiscal parity error %.3e exceeds 1e-12.', Out_VFI.Max_Fiscal_Parity_Err_BCurr);

fprintf('  [PASS] 5-region disaggregation & 5D VFI Phases tensor extraction verified (< 1e-12 BCurr parity).\n');
fprintf('=== ALL test_progressive_paye_equivalence CHECKS PASSED ===\n');
end

function tf = isfile_compat(p)
d = dir(p);
tf = ~isempty(d) && ~d(1).isdir;
end

function local_cleanup_paye(d)
if isfolder(d), rmdir(d, 's'); end
end
