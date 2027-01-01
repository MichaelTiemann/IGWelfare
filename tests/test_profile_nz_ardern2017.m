function test_profile_nz_ardern2017()
% Verify NZ_Ardern2017 loads cleanly in 4reg and 5reg modes via Load_Empirical_Profile
% using multi-level inheritance (NZ_Ardern2017 -> NZ_GUiNZ2009 -> NZ_Dunedin1972),
% resolves its legacy alias, preserves exact 5reg->4reg Rural rollups, routes output
% cleanly via Resolve_IGW_OutputDir, initializes via Ensure_Workbench_Initialized,
% and preserves u = 0 baseline identity (< 1e-14) under Apply_Policy_Regime('SS0').

setup_igw_paths();
clear Load_Empirical_Profile;

DS4  = Load_Empirical_Profile('NZ_Ardern2017', '4reg');
DS5  = Load_Empirical_Profile('NZ_Ardern2017', '5reg');
DSal = Load_Empirical_Profile('Ardern_2017',   '4reg');
DSdu = Load_Empirical_Profile('NZ_Dunedin1972', '4reg');
DSgu = Load_Empirical_Profile('NZ_GUiNZ2009',   '4reg');

assert(strcmp(DS4.Profile_ID, 'NZ_Ardern2017'), 'Profile_ID mismatch.');
assert(strcmp(DS4.Digest, DSal.Digest), 'Legacy alias Ardern_2017 digest mismatch.');
assert(~strcmp(DS4.Digest, DSdu.Digest), 'NZ_Ardern2017 digest collided with NZ_Dunedin1972.');
assert(~strcmp(DS4.Digest, DSgu.Digest), 'NZ_Ardern2017 digest collided with NZ_GUiNZ2009.');

% Verify 3-level inheritance chain (child -> parent -> grandparent)
expected_chain = {'NZ_Ardern2017', 'NZ_GUiNZ2009', 'NZ_Dunedin1972'};
assert(isequal(DS4.Inheritance_Chain, expected_chain), ...
    'Expected Inheritance_Chain NZ_Ardern2017 -> NZ_GUiNZ2009 -> NZ_Dunedin1972.');

% Verify level-1 inheritance from NZ_GUiNZ2009 (post-RMA canopy loss & metro commute drag)
assert(abs(DS4.Nature_Ledger_Baseline.E_Canopy_Base_4x1(4) - 0.24) < 1e-12, ...
    'Expected Auckland canopy 0.24 inherited from NZ_GUiNZ2009.');
assert(abs(DS4.Time_Ledger_Baseline.Commute_Subsistence_Drag_HrWk(4) - 11.4) < 1e-12, ...
    'Expected Auckland commute drag 11.4 inherited from NZ_GUiNZ2009.');

% Verify level-2 inheritance from NZ_Dunedin1972 (monetary, GST, and base CSV matrices)
assert(strcmp(DS4.Monetary.Currency_ISO, 'NZD'), 'Expected Currency_ISO NZD from NZ_Dunedin1972.');
assert(abs(DS4.Institutions.tau_c - 0.150) < 1e-12, 'Expected 15pct GST inherited from NZ_Dunedin1972.');
assert(isequal(size(DS4.u_target_mig), [4, 5]), 'Expected 4x5 migration matrix inherited from NZ_Dunedin1972.');
assert(isequal(size(DS5.u_target_mig), [5, 6]), 'Expected 5x6 migration matrix inherited from NZ_Dunedin1972.');

% Verify local NZ_Ardern2017 overrides
assert(abs(DS4.Fiscal_Baseline.Debt0_PctGDP - 21.7) < 1e-12, 'Debt0_PctGDP mismatch.');
assert(numel(DS4.PAYE_Schedule_Overlay.Bracket_Thresholds_Curr) == 4, 'Expected 4-bracket 2017 PAYE.');
assert(abs(sum(DS4.Demography_5yr.fj) - 1.75) < 1e-12, 'Expected TFR sum(fj) == 1.75.');
assert(abs(sum(DS4.Pop_Shares) - 1.0) < 1e-12, '4reg Pop_Shares must sum to 1.');
assert(abs(sum(DS5.Pop_Shares) - 1.0) < 1e-12, '5reg Pop_Shares must sum to 1.');

% Verify exact 5reg -> 4reg Rural rollup using Rural_North_Pop_Split = 0.625
p_rn = DS4.Energy_Grid_Overlay.Rural_North_Pop_Split;
q_weighted = p_rn * DS5.Reg_Table.Q_base(1) + (1.0 - p_rn) * DS5.Reg_Table.Q_base(2);
assert(abs(q_weighted - DS4.Reg_Table.Q_base(1)) < 1e-12, '5reg->4reg Rural Q_base rollup failed.');

% Verify profile-scoped output routing without touching tests/output/
tmp_root = tempname();
mkdir(tmp_root);
cleanup_obj = onCleanup(@() rmdir(tmp_root, 's'));
prev_env = getenv('IGWELFARE_OUTPUT_ROOT');
restore_env = onCleanup(@() setenv('IGWELFARE_OUTPUT_ROOT', prev_env));
setenv('IGWELFARE_OUTPUT_ROOT', tmp_root);
out_dir = Resolve_IGW_OutputDir('', DS4);
assert(strcmp(out_dir, fullfile(tmp_root, 'NZ_Ardern2017')), 'Resolve_IGW_OutputDir path mismatch.');
assert(exist(out_dir, 'dir') == 7, 'Resolve_IGW_OutputDir did not create profile directory.');

% Verify Ensure_Workbench_Initialized bootstrap & u = 0 SS0 baseline identity (< 1e-14)
[P_base, Regions, Reg_HH_Shares] = Ensure_Workbench_Initialized( ...
    struct('Profile_Name', 'NZ_Ardern2017'), struct('ForceConfigure', true));

assert(strcmp(P_base.DataSpec_Digest, DS4.Digest), 'Ensure_Workbench_Initialized DataSpec_Digest mismatch.');
assert(numel(Regions) == 4 && abs(sum(Reg_HH_Shares) - 1.0) < 1e-12, 'Workbench Regions/Reg_HH_Shares invalid.');
assert(abs(P_base.Debt0_PctGDP - 21.7) < 1e-12 && abs(P_base.Debt60_Delta_PctGDP - 98.0) < 1e-12, ...
    'Workbench Fiscal_Baseline mismatch for NZ_Ardern2017.');
assert(abs(P_base.GDP_2026_BNZD - 385.0) < 1e-12, 'Workbench GDP_Base_Billions mismatch for NZ_Ardern2017.');

P_sync = Apply_Policy_Regime(P_base, 'SYNC');
P_ss0  = Apply_Policy_Regime(P_base, 'SS0');
max_diff = max_numeric_struct_diff(P_sync, P_ss0);
assert(max_diff < 1e-14, ...
    sprintf('u = 0 SS0 vs SYNC baseline identity drift detected (max_diff=%.3e).', max_diff));

fprintf('PASS: test_profile_nz_ardern2017 (Digest=%s, 3-level chain, workbench & u=0 identity max_diff=%.2e).\n', ...
    DS4.Digest, max_diff);
end

function max_d = max_numeric_struct_diff(A, B)
max_d = 0.0;
fn = fieldnames(A);
for k = 1:numel(fn)
    f = fn{k};
    if ~isfield(B, f)
        continue;
    end
    va = A.(f);
    vb = B.(f);
    if isnumeric(va) && isnumeric(vb) && isequal(size(va), size(vb))
        d = max(abs(double(va(:)) - double(vb(:))));
        if ~isempty(d) && isfinite(d) && d > max_d
            max_d = d;
        end
    elseif isstruct(va) && isstruct(vb) && numel(va) == 1 && numel(vb) == 1
        d = max_numeric_struct_diff(va, vb);
        if d > max_d
            max_d = d;
        end
    end
end
end
