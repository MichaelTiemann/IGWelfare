function test_sustaining_persistence()
%TEST_SUSTAINING_PERSISTENCE Verify flow-matched sustaining OPEX outlays vs. 6-yr Pilot & Pull decay.
Ensure_Workbench_Initialized;

Cat = Load_Commitment_Catalog('NZ_Dunedin1972');
assert(isfield(Cat, 'Sustained_Share') && isfield(Cat, 'Persistence_Archetypes'), ...
    'Load_Commitment_Catalog must expose Persistence_Archetypes and Sustained_Share.');
p21 = Cat.Code_To_Pos(21);
p22 = Cat.Code_To_Pos(22);
assert(abs(Cat.Sustained_Share(p21) - 1.0) < 1e-12 && abs(Cat.Sustained_Share(p22) - 1.0) < 1e-12, ...
    'Callaghan (C21) and Marsden (C22) must be 100%% sustained OPEX commitments.');

Params   = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
tmp_dir  = tempname;
mkdir(tmp_dir);
clean_up = onCleanup(@() rmdir(tmp_dir, 's'));
opts_off = struct('Visible', 'off', 'OutputDir', tmp_dir, 'ComputeOnly', true);

% 1. Callaghan + Marsden (+C21, +C22) under Sustained vs. 6-Yr Pilot & Pull:
Out_Sust = Plot_LTFM_Coalition_Shock_Mirage('+c21, +c22, sustained', Params, opts_off);
Out_Pil6 = Plot_LTFM_Coalition_Shock_Mirage('+c21, +c22, pilot6',    Params, opts_off);
Out_Pil3 = Plot_LTFM_Coalition_Shock_Mirage('+c21, +c22, pilot3',    Params, opts_off);

LS = Out_Sust.BundleLedger;
L6 = Out_Pil6.BundleLedger;
L3 = Out_Pil3.BundleLedger;

% Lifetime PV25 outlay must reflect ~35.6 discounted GDP-growing years (not a 4-year pulse):
assert(LS.PV_Scale_B > 4.5 * LS.Claimed_4Yr_B, ...
    'Sustained OPEX 42-yr PV_Scale_B must be >4.5x the 4-yr budget window scale.');
assert(LS.PV_Multiplier > 0.5 && LS.PV_Multiplier < 6.0, ...
    'Sustained Callaghan+Marsden PV_Multiplier per lifetime PV dollar must be realistic (0.5x to 6.0x).');

% Pulling sustaining funding after 6 yrs or 3 yrs must sharply erode long-run PV welfare:
assert(LS.PV_Delta_B > 3.5 * L6.PV_Delta_B && L6.PV_Delta_B > L3.PV_Delta_B, ...
    'Expected strict PV ordering: Sustained >> 6-Yr Pilot & Pull > 3-Yr Sunset.');

% 2. Premature Pilot & Pull on SS1 while keeping statutory SS2 scheduled at 2044 causes unbacked SS2 deficit:
Out_SS2_Sust = Plot_LTFM_Coalition_Shock_Mirage('ss2, sustained', Params, opts_off);
Out_SS2_Pil6 = Plot_LTFM_Coalition_Shock_Mirage('ss2, pilot6',    Params, opts_off);
assert(Out_SS2_Sust.BundleLedger.SS2_Funded_Share >= 0.90, ...
    'Sustained SS1->SS2 must retain >=90%% earned surplus backing.');
assert(Out_SS2_Pil6.BundleLedger.SS2_Funded_Share < 0.25 && Out_SS2_Pil6.BundleLedger.PV_Delta_B < 0, ...
    'Defunding SS1 after 6 years (pilot6) must starve the 2044 SS2 harvest and yield negative PV.');
% 3. Two-sided Shock reversal (-C22 Marsden Cut: Sustained vs. 6-Yr Repeal vs. 3-Yr Repeal):
Out_Shk_Sust = Plot_LTFM_Coalition_Shock_Mirage('-c22, sustained', Params, opts_off);
Out_Shk_Pil6 = Plot_LTFM_Coalition_Shock_Mirage('-c22, pilot6',    Params, opts_off);
Out_Shk_Pil3 = Plot_LTFM_Coalition_Shock_Mirage('-c22, pilot3',    Params, opts_off);
assert(Out_Shk_Sust.BundleLedger.PV_Delta_B < Out_Shk_Pil6.BundleLedger.PV_Delta_B && ...
       Out_Shk_Pil6.BundleLedger.PV_Delta_B < Out_Shk_Pil3.BundleLedger.PV_Delta_B && ...
       Out_Shk_Pil3.BundleLedger.PV_Delta_B < -0.5, ...
       'Shock reversal must reduce cumulative damage while retaining permanent hysteresis scar (< 0).');
end
