function test_clearinghouse_incentive_core()
%% UNIT TEST: CITIZENS' ASSEMBLY 15/15 CLEARING CORE & SEC 7.7.6 MINIMAX-IC CORE PIVOT RULE
% File: tests/test_clearinghouse_incentive_core.m
% Verifies in < 0.05s (pure vectorized CPU algebra):
%   1) Unified 5-Assembly Compact clears 15/15 ranged contracts while partisan/cherry-picked splits fail.
%   2) 2^5 = 32 coalitional characteristic function v(C) has a strictly non-empty Core (0/30 blocking coalitions)
%      and efficient grand-coalition allocation sum(x_core) == +38.10 BNZD.
%   3) Naive Split-Slack Bargaining is vulnerable to strategic input-floor shading (Max_Gain_Naive > 0),
%      whereas the Vickrey-Nearest-Core Pivot Rule (Day & Milgrom, 2008; Day & Cramton, 2012)
%      eliminates unilateral floor-shading gains (delta* = 0) on the 15-contract lattice.

Ensure_Workbench_Initialized;
P0  = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
Out = Compute_Assembly_Clearinghouse_Ledger(P0, struct('Verbose', false));

% 1. Verify Part 1 Plenary Clearance Counts:
assert(Out.ClearinghouseTable.Contracts_Passed(1) == 15, ...
    'Expected Unified 5-Assembly Compact to pass 15/15 ranged contracts.');
assert(all(Out.ClearinghouseTable.Contracts_Passed(2:4) < 15), ...
    'Expected unsequenced/cherry-picked/50pct regimes to breach >= 1 ranged contract.');

% 2. Verify Part 3 Coalitional Core Efficiency & Zero Blocking Sub-Coalitions:
IC = Out.IncentiveCoreAudit;
assert(abs(sum(IC.Core_Payoff_5x1) - 38.10) < 1e-9, ...
    'Expected Core payoff vector x_core to sum identically to Grand Coalition value +38.10 BNZD.');
assert(IC.Blocking_Coalitions_Count == 0 && IC.Min_Core_Surplus_Margin >= -1e-9, ...
    sprintf('Expected 0/30 blocking sub-coalitions in Core, found %d (min margin = %.4f).', ...
    IC.Blocking_Coalitions_Count, IC.Min_Core_Surplus_Margin));
assert(all(IC.Core_Payoff_5x1 <= IC.Vickrey_Marginal_5x1 + 1e-9), ...
    'Core allocation violated Vickrey marginal contribution upper bound M_r = v(N) - v(N \\ {r}).');

% 3. Verify Strategic Input-Floor Shading Vulnerability (Naive) vs. Truthfulness (Pivot Core):
T_Core = Out.CoreShadingTable;
assert(any(T_Core.Max_Gain_Naive_Rule_BNZD > 0.05), ...
    'Expected Naive Concession Bargaining to exhibit strictly positive shading gain when slack > 0.');
assert(all(T_Core.Max_Gain_Pivot_Core_Rule_BNZD <= 1e-12), ...
    'Expected Pivot Core-Selecting Rule to yield zero extractable surplus across all 5 Assemblies.');
assert(all(T_Core.Optimal_Shading_Delta_Core == 0) && IC.Is_DSIC_Truthful, ...
    'Expected truthful input-floor revelation (delta* = 0) to be strictly optimal for all 5 Assemblies.');

% 4. Verify Strict Monotonic Penalty when Shading Forces an Artificial Contract Breach (eta = 2.0):
assert(all(IC.Gain_Pivot_Core_15x201(:, end) < -1.0), ...
    'Expected artificial floor breaches (2x slack scale) to incur strict Pivot Charge penalties.');

fprintf('  [PASS] test_clearinghouse_incentive_core: 15/15 compact, 0/30 blocking coalitions, minimax-IC unilateral delta*=0 verified.\n');
end