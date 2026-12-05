function test_ss2_harvest_schedules()
%TEST_SS2_HARVEST_SCHEDULES Verify Option B double-entry SS2 accounting & 15/20/25-yr schedules.
Ensure_Workbench_Initialized;

Params = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
pi0    = struct();
for r = 1:numel(Params.Regions)
    pi0.(['HH_', Params.Regions{r}]) = repmat([0.10, 0.20, 0.25, 0.25, 0.20], 5, 1);
end

% 1. Stationary Compose_Policy_Bundle guard:
%    - Unbacked {+C77, +C78} alone must NOT receive free debt or sovereign spread cuts.
%    - Full SS2 ('ss2_clean_base') retains 100% of its SS1-backed stationary spread/debt terms.
[P0, pi_b] = Compose_Policy_Bundle(Params, pi0, 'baseline_2023');
[P_Unbk, ~] = Compose_Policy_Bundle(P0, pi_b, '+c77, +c78');
[P_SS2,  ~] = Compose_Policy_Bundle(P0, pi_b, 'ss2_clean_base');

assert(abs(P_Unbk.Debt_to_GDP_Init - P0.Debt_to_GDP_Init) < 1e-12, ...
    'Unbacked +C77/+C78 must not reduce initial Debt_to_GDP_Init.');
assert(abs(P_Unbk.r_sov_spread - P0.r_sov_spread) < 1e-12, ...
    'Unbacked +C77/+C78 must not earn -65 bps sovereign spread compression without SS1.');
assert(P_SS2.r_sov_spread <= P0.r_sov_spread - 0.0060, ...
    'Full SS2 stationary bundle must retain its -65 bps sovereign spread compression.');

% 2. Dynamic 2023-2065 LTFM Option B trajectories across 15y (A), 20y (B), and 25y (C):
tmp_dir  = tempname;
mkdir(tmp_dir);
clean_up = onCleanup(@() rmdir(tmp_dir, 's'));
opts_off = struct('Visible', 'off', 'OutputDir', tmp_dir, 'ComputeOnly', true);
Out_Un15 = Plot_LTFM_Coalition_Shock_Mirage('+c77, +c78, harv15', Params, opts_off);
Out_Un20 = Plot_LTFM_Coalition_Shock_Mirage('+c77, +c78, harv20', Params, opts_off);
Out_Un25 = Plot_LTFM_Coalition_Shock_Mirage('+c77, +c78, harv25', Params, opts_off);

L15 = Out_Un15.BundleLedger;
L20 = Out_Un20.BundleLedger;
L25 = Out_Un25.BundleLedger;

% Unfunded SS2 giveaways must blow out 2065 debt (>200% base) and yield negative PV welfare,
% with earlier unfunded activation accumulating strictly more debt (D_15 > D_20 > D_25 > D_base).
d_base_2065 = L20.Debt_Base(end);
assert(L15.Debt_Shock(end) > L20.Debt_Shock(end) && L20.Debt_Shock(end) > L25.Debt_Shock(end), ...
    'Expected unfunded 2065 debt ordering D(15y) > D(20y) > D(25y).');
assert(L25.Debt_Shock(end) > d_base_2065 + 20.0, ...
    'Unbacked +C77/+C78 must raise 2065 Net Debt substantially above the 200% LTFM baseline.');
assert(L15.PV_Delta_B < -15.0 && L20.PV_Delta_B < -10.0 && L25.PV_Delta_B < -5.0, ...
    'Unbacked +C77/+C78 must produce negative PV25 social welfare across all three schedules.');
assert(L20.SS2_Funded_Share < 0.20, ...
    'Unbacked +C77/+C78 must report near-zero surplus backing.');
assert(all(abs(L20.Net_OBEGAL_B(L20.Years < 2044)) < 1e-12), ...
    'Scheduled SS2 (+C77/+C78 alone) must have identically zero OBEGAL impact prior to y_harv.');

% 3. Earned Harvest when SS1 (+C71..C76) precedes SS2 (+C77..C78):
Out_SS2_20 = Plot_LTFM_Coalition_Shock_Mirage('ss2, harv20', Params, opts_off);
Out_SS2_25 = Plot_LTFM_Coalition_Shock_Mirage('ss2, harv25', Params, opts_off);
LB20 = Out_SS2_20.BundleLedger;
LB25 = Out_SS2_25.BundleLedger;

assert(LB20.SS2_Funded_Share >= 0.95 && LB25.SS2_Funded_Share >= 0.95, ...
    'Clean-base SS1->SS2 must achieve >= 95% earned surplus backing.');
assert(LB20.PV_Delta_B > 350.0, ...
    'Clean-base SS1->SS2 (20y) must deliver > +NZ$350B PV25 welfare.');
assert(LB25.Debt_Shock(end) < LB20.Debt_Shock(end) && LB20.Debt_Shock(end) < d_base_2065 - 40.0, ...
    'Conservative 25y schedule must retire strictly more 2065 debt than 20y, both well below LTFM base.');
end
