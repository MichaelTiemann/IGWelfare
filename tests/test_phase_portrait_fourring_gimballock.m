function test_phase_portrait_fourring_gimballock()
%% UNIT TEST: WAVE 2 1+3+1 GIMBAL-LOCK & BOOLEAN 8-CUBE PHASE PORTRAIT
% Verifies:
%   1. Exact 1D observability collapse (NIWA_ZeroCash_Swap has |OBEGAL_4Yr| < 1e-6 while PV25 < 0)
%   2. Accounting mirage inversions: NIWA_Cut_C31m & Super70_Trap book positive 4-yr cash
%      while destroying closed-loop 4-ring PV25 and triggering Sensor/Time mirage flags
%   3. Positive supermodular Schur lift across the Boolean 2^3 = 8 attitude lattice
%   4. Deterministic PNG & CSV export into isolated tempname() dir + FI_FBC1987 twin parity.

Ensure_Workbench_Initialized();

tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_tmp = onCleanup(@() cleanup_dir_safe(tmp_dir));

% --- 1. Full HG2 Render & Invariant Audit on Default NZ Profile ---
Params_NZ = Load_Empirical_Profile('NZ_Dunedin1972');
Params_NZ = Configure_Model_Params(Params_NZ);

Out_NZ = Plot_PhasePortrait_FourRing_GimbalLock(Params_NZ, ...
    struct('OutputDir', tmp_dir, 'Write_CSV', true, 'ComputeOnly', false));

assert(exist(Out_NZ.FigurePath, 'file') == 2, 'Expected Wave 2 PNG export to exist.');
assert(exist(Out_NZ.CSVPath, 'file') == 2,    'Expected Wave 2 CSV export to exist.');

% Index lookup across FocusKeys:
[~, i_c31m] = ismember('NIWA_Cut_C31m',       Out_NZ.FocusKeys);
[~, i_swap] = ismember('NIWA_ZeroCash_Swap',  Out_NZ.FocusKeys);
[~, i_pair] = ismember('Cycleway_Clubs_Pair', Out_NZ.FocusKeys);
[~, i_s70]  = ismember('Super70_Trap',        Out_NZ.FocusKeys);

% 1. Exact zero-cash gimbal lock on NIWA_ZeroCash_Swap (-C31 + alpha*C08):
assert(abs(Out_NZ.PanelA_XYZ(i_swap, 1)) < 1e-6, ...
    'NIWA_ZeroCash_Swap must project onto 0.00 on the 1D 4-Yr OBEGAL cash rail.');
assert(Out_NZ.PanelA_XYZ(i_swap, 3) < 0.0, ...
    'NIWA_ZeroCash_Swap must have negative closed-loop 4-ring PV25 despite zero 4-yr cash impact.');

% 2. Inverted cash mirages on NIWA_Cut_C31m and Super70_Trap:
assert(Out_NZ.PanelA_XYZ(i_c31m, 1) > 0.0 && Out_NZ.PanelA_XYZ(i_c31m, 3) < 0.0, ...
    'NIWA_Cut_C31m must show positive 4-yr OBEGAL cash vs. negative closed-loop PV25.');
assert(Out_NZ.PanelA_MirageFlags(i_c31m, 3) == 1, ...
    'NIWA_Cut_C31m must trigger Sensor_Darkening_Mirage flag.');

assert(Out_NZ.PanelA_XYZ(i_s70, 1) > 0.0 && Out_NZ.PanelA_XYZ(i_s70, 3) < 0.0, ...
    'Super70_Trap must show positive 4-yr OBEGAL cash vs. negative closed-loop PV25.');
assert(Out_NZ.PanelA_MirageFlags(i_s70, 1) == 1, ...
    'Super70_Trap must trigger Time_Strip_Mine_Mirage flag.');

% 3. Constructive +C32 +C29 joint-production lift:
assert(Out_NZ.PanelA_XYZ(i_pair, 2) > 0.0 && Out_NZ.PanelA_XYZ(i_pair, 3) > 0.0, ...
    'Cycleway_Clubs_Pair must lift both Ring 2 effective time and closed-loop PV25.');

% 4. Boolean 2^3 = 8 Attitude Lattice non-degeneracy & positive closed-loop Schur lift:
assert(size(Out_NZ.PanelB_XYZ, 1) == 8, 'Expected 8 vertices in Boolean attitude cube.');
assert(all(max(Out_NZ.PanelB_XYZ, [], 1) > min(Out_NZ.PanelB_XYZ, [], 1)), ...
    'All 3 native gimbal axes of Panel B must span non-degenerate ranges.');
pv_wf = Out_NZ.PanelB_PV25(Out_NZ.Waterfall_Idx);
assert(pv_wf(end) > pv_wf(1), ...
    'Full [A,T,N,I] closed-loop attitude vertex must exceed asset-only [A] PV25.');

% --- 2. Out-of-Sample Finnish Twin Topology Parity (ComputeOnly fast gate) ---
Params_FI = Load_Empirical_Profile('FI_FBC1987');
Params_FI = Configure_Model_Params(Params_FI);

Out_FI = Plot_PhasePortrait_FourRing_GimbalLock(Params_FI, ...
    struct('OutputDir', tmp_dir, 'Write_CSV', false, 'ComputeOnly', true));

assert(abs(Out_FI.PanelA_XYZ(i_swap, 1)) < 1e-6 && Out_FI.PanelA_XYZ(i_swap, 3) < 0.0, ...
    'Finnish twin must preserve exact 0.00 cash projection vs. negative PV25 on ZeroCash_Swap.');
pv_wf_fi = Out_FI.PanelB_PV25(Out_FI.Waterfall_Idx);
assert(pv_wf_fi(end) > pv_wf_fi(1), ...
    'Finnish twin must preserve positive 3-gimbal closed-loop Schur lift.');

fprintf('PASS: test_phase_portrait_fourring_gimballock verified (NZ Schur lift = %+.1f BNZD, FI = %+.1f BEUR).\n', ...
    pv_wf(end) - pv_wf(1), pv_wf_fi(end) - pv_wf_fi(1));
end

function cleanup_dir_safe(d)
    if exist(d, 'dir') == 7
        rmdir(d, 's');
    end
end
