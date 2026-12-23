function test_cr2_infra_backlog_and_rates_dividend()
%% WAVE CR2 REGRESSION GATE: T0=2023 PRE- vs POST-COALITION 2026 ANCHOR, BACKLOG DECAY & RATES DIVIDEND
% File: tests/test_cr2_infra_backlog_and_rates_dividend.m
% Verifies across all 4 empirical profiles (NZ_Dunedin1972, NZ_GUiNZ2009,
% FI_Peruskoulu1967, FI_FBC1987) and both '4reg' / '5reg' spatial topologies:
%   1. Exact T0 = 2023..2086 (64-year) grid & 2023 -> 2026 pre- vs. post-coalition shock bridge:
%      - Year 2023 starts at a lower pre-shock backlog & council rates bill than post-shock Year 2026.
%      - Year 2026 post-coalition SS0 & Reform_2026 hit profile.yaml's exact 2026 empirical anchors:
%          Backlog_Pct_t(Idx_2026)            == Renewal_Backlog_Pct (< 1e-11)
%          Delivery_Efficiency_t(Idx_2026)    == Delivery_Efficiency_Base (< 1e-12)
%          Local_Rates_Bill_BCurr_t(Idx_2026) == (Local_Rev_PctGDP_SS0 / 100) * GDP_Base_Billions (< 1e-11)
%      - Post-shock 2026 rates & backlog strictly exceed the unshocked PreCoalition_2023 track at 2026,
%        and delaying reform from 2023 to 2026 carries a strictly positive 2026 rates cost vs Reform_From_2023.
%   2. Exact Sector 4B additive SNA conservation in Compute_5Sector_Exergy_Equilibrium (< 1e-13)
%      and default Start_Year = 2026 [61 x 1] backward compatibility for all legacy Wave 6 / NS2 callers.
%   3. Exact 5-Region -> 4-Region & Report6 Spatial Commutation via Aggregate_Rural_Regions (< 1e-10).
%   4. Excess Backlog Compression above Backlog_SteadyState_Target_Pct (works cleanly for both 60% NZ
%      and lower-backlog historical FI_Peruskoulu1967 / modern FI_FBC1987!), reactive break-fix savings,
%      UAGC regressivity relief, delta_H housing supply unlock, and positive $/yr/HH & PV2/PV8 dividend.
%   5. Cross-Jurisdiction NZ vs. Finland Fiscal Compact Contrast & CSV Export Contract.

here = fileparts(mfilename('fullpath'));
root = fileparts(here);
run(fullfile(root, 'setup_igw_paths.m'));

profiles = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_Peruskoulu1967', 'FI_FBC1987'};
Led5_Map = struct();

for p_i = 1:numel(profiles)
    pid = profiles{p_i};
    P4  = Apply_Empirical_Data(Configure_Grid_And_Prefs(struct('Profile_ID', pid, 'Spatial_Mode', '4reg')));
    P5  = Apply_Empirical_Data(Configure_Grid_And_Prefs(struct('Profile_ID', pid, 'Spatial_Mode', '5reg')));

    % Default Compute_5Sector_Exergy_Equilibrium backward-compatibility check ([61 x 1], 2026..2086)
    Eq_Def61 = Compute_5Sector_Exergy_Equilibrium(P5, 'Phase2_Reform');
    assert(numel(Eq_Def61.Years) == 61 && Eq_Def61.Years(1) == 2026 && Eq_Def61.Years(end) == 2086, ...
        sprintf('[%s] Default Compute_5Sector_Exergy_Equilibrium must remain 2026..2086 [61x1].', pid));

    % Wave CR2 Ledger default T0 = 2023 -> 2026 (Reform launch) -> 2086 ([64 x 1])
    L4 = Compute_Local_Rates_And_Infra_Dividend_Ledger(P4, struct('Write_CSV', false));
    L5 = Compute_Local_Rates_And_Infra_Dividend_Ledger(P5, struct('Write_CSV', false));
    Led5_Map.(pid) = L5;

    assert(L5.T0_Year == 2023 && L5.Reform_Launch_Year == 2026 && numel(L5.Years) == 64 && ...
           L5.Years(L5.Idx_2023) == 2023 && L5.Years(L5.Idx_2026) == 2026 && L5.Years(end) == 2086, ...
        sprintf('[%s] Expected T0=2023, Reform_Launch_Year=2026, End=2086 [64x1] grid.', pid));

    i23  = L5.Idx_2023;
    i26  = L5.Idx_2026;
    iy30 = L5.Idx_Yr30_PostLaunch; % Year 2056 (30 yrs post-2026 launch)
    iy60 = L5.Idx_Yr60_PostLaunch; % Year 2086 (60 yrs post-2026 launch)

    %% 1. Sector 4B Additive SNA Conservation
    for eq_cell = {L4.Exergy_PreCoalition_2023, L4.Exergy_SS0, L4.Exergy_Reform, L4.Exergy_Reform_From_2023, ...
                   L5.Exergy_PreCoalition_2023, L5.Exergy_SS0, L5.Exergy_Reform, L5.Exergy_Reform_From_2023}
        Eq = eq_cell{1};
        s4b_sum = Eq.Y_S4B_Preventive_BCurr_t + Eq.Y_S4B_Reactive_BreakFix_BCurr_t;
        assert(max(abs(s4b_sum - Eq.Y_Sector_SNA_Tx6(:, 5))) < 1e-13, ...
            sprintf('[%s|%s] Sector 4B preventive + reactive != Y_Sector_SNA_Tx6(:,5).', pid, Eq.RegimeCode));
        assert(all(Eq.Y_S4B_Preventive_BCurr_t > 0) && all(Eq.Y_S4B_Reactive_BreakFix_BCurr_t > 0) && ...
               all(Eq.Y_S4B_Effective_Cap_BCurr_t > 0) && all(isfinite(Eq.Y_S4B_Effective_Cap_BCurr_t)), ...
            sprintf('[%s|%s] Non-positive or non-finite Sector 4B decomposition.', pid, Eq.RegimeCode));
    end

    %% 2. 2023 Pre-Coalition vs. 2026 Post-Coalition Bridge & Exact 2026 Calibration Anchor
    CS = L5.Coalition_2023_to_2026_Summary;
    assert(CS.Backlog_2023_PreShock_Pct < CS.Backlog_2026_PostCoalitionShock_Pct && ...
           CS.Backlog_2026_NoCoalitionShock_Pct < CS.Backlog_2026_PostCoalitionShock_Pct && ...
           CS.Backlog_Coalition_Wedge_2026_pp > 0, ...
        sprintf('[%s] Expected 2023->2026 coalition shock to raise 2026 backlog above 2023 & unshocked 2026.', pid));
    assert(CS.Rates_Per_HH_2023_Nat_Curr < CS.Rates_Per_HH_2026_PostShock_Nat_Curr && ...
           CS.Rates_Per_HH_2026_NoShock_Nat_Curr < CS.Rates_Per_HH_2026_PostShock_Nat_Curr && ...
           CS.Delay_Cost_2026_vs_2023_Reform_CurrPerHH_at_2026 > 0, ...
        sprintf('[%s] Expected 2023->2026 real council rates jump and positive 3-yr reform delay cost at 2026.', pid));

    for led_cell = {L4, L5}
        L = led_cell{1};
        prof_rev26_b = (P5.Local_Rev_PctGDP_SS0 / 100.0) * P5.GDP_Base_Billions;
        assert(abs(L.SS0.Backlog_Pct_t(i26) - P5.Infra_Renewal_Backlog_Pct) < 1e-11 && ...
               abs(L.Reform.Backlog_Pct_t(i26) - P5.Infra_Renewal_Backlog_Pct) < 1e-11, ...
            sprintf('[%s|%s] Year-2026 backlog %.6f != profile Renewal_Backlog_Pct %.6f.', ...
            pid, L.Spatial_Mode, L.SS0.Backlog_Pct_t(i26), P5.Infra_Renewal_Backlog_Pct));
        assert(abs(L.SS0.Delivery_Efficiency_t(i26) - P5.Delivery_Efficiency_Base) < 1e-12 && ...
               abs(L.Reform.Delivery_Efficiency_t(i26) - P5.Delivery_Efficiency_Base) < 1e-12, ...
            sprintf('[%s|%s] Year-2026 delivery efficiency mismatch.', pid, L.Spatial_Mode));
        assert(abs(L.SS0.Local_Rates_Bill_BCurr_t(i26) - prof_rev26_b) < 1e-11 && ...
               abs(L.Reform.Local_Rates_Bill_BCurr_t(i26) - prof_rev26_b) < 1e-11, ...
            sprintf('[%s|%s] Year-2026 Local_Rates_Bill_BCurr_t mismatch vs Local_Rev_PctGDP_SS0.', pid, L.Spatial_Mode));

        % Historical pre-launch window (2023..2026): SS0 and 2026-Launch Reform match identically (dividend == 0)
        assert(max(max(abs(L.Rates_Dividend_Per_HH_Reg_TxN(1:i26, :)))) < 1e-10 && ...
               max(abs(L.Rates_Dividend_Per_HH_Nat_t(1:i26))) < 1e-10, ...
            sprintf('[%s|%s] Expected zero SS0 vs Reform_2026 dividend on shared 2023..2026 history.', pid, L.Spatial_Mode));

        pop_nat_ss0 = L.Rates_Per_HH_SS0_Reg_TxN * L.Pop_Shares(:);
        pop_nat_ref = L.Rates_Per_HH_Reform_Reg_TxN * L.Pop_Shares(:);
        pop_div_nat = L.Rates_Dividend_Per_HH_Reg_TxN * L.Pop_Shares(:);
        assert(max(abs(pop_nat_ss0 - L.Rates_Per_HH_SS0_Nat_t)) < 1e-10 && ...
               max(abs(pop_nat_ref - L.Rates_Per_HH_Reform_Nat_t)) < 1e-10 && ...
               max(abs(pop_div_nat - L.Rates_Dividend_Per_HH_Nat_t)) < 1e-10, ...
            sprintf('[%s|%s] Population-weighted regional per-HH rates != National trajectory.', pid, L.Spatial_Mode));

        agg_chk_b = (L.Rates_Dividend_Per_HH_Nat_t .* L.HH_Count_Millions_t) / 1000.0;
        assert(max(abs(agg_chk_b - L.Aggregate_Rates_Dividend_BCurr_t)) < 1e-11, ...
            sprintf('[%s|%s] Aggregate_Rates_Dividend_BCurr_t accounting identity drift.', pid, L.Spatial_Mode));
    end

    %% 3. Exact 5-Region <-> 4-Region & Report6 Commutation
    assert(max(max(abs(L5.Rates_Dividend_Per_HH_4Reg_Tx4 - L4.Rates_Dividend_Per_HH_Reg_TxN))) < 1e-10, ...
        sprintf('[%s] 5reg->4reg Rates_Dividend_Per_HH rollup mismatch.', pid));
    assert(max(max(abs(L5.Rates_Dividend_Per_HH_Report6_Tx6 - L4.Rates_Dividend_Per_HH_Report6_Tx6))) < 1e-10, ...
        sprintf('[%s] 5reg vs 4reg Report6 dividend matrix mismatch.', pid));
    assert(max(abs(L5.Rates_Dividend_Per_HH_Rural_t - L4.Rates_Dividend_Per_HH_Rural_t)) < 1e-10 && ...
           max(abs(L5.Rates_Dividend_Per_HH_Urban_t - L4.Rates_Dividend_Per_HH_Urban_t)) < 1e-10, ...
        sprintf('[%s] 5reg vs 4reg Rural/Urban dividend trajectory mismatch.', pid));
    assert(max(abs(L5.PV2_Dividend_Per_HH_Report6_1x6 - L4.PV2_Dividend_Per_HH_Report6_1x6)) < 1e-9, ...
        sprintf('[%s] 5reg vs 4reg PV2 Report6 dividend mismatch.', pid));

    %% 4. Excess Backlog Compression Above Target, Reactive Savings, UAGC Relief & Positive Dividend
    bl_tgt      = P5.Backlog_SteadyState_Target_Pct;
    exc_2026    = max(0.0, L5.Reform.Backlog_Pct_t(i26)  - bl_tgt);
    exc_yr30    = max(0.0, L5.Reform.Backlog_Pct_t(iy30) - bl_tgt);
    exc_yr60    = max(0.0, L5.Reform.Backlog_Pct_t(iy60) - bl_tgt);

    assert(L5.SS0.Backlog_Pct_t(end) > L5.SS0.Backlog_Pct_t(i26) + 3.0, ...
        sprintf('[%s] Expected SS0 renewal backlog to worsen post-2026 under deferred maintenance.', pid));
    assert(exc_yr30 < 0.35 * exc_2026 + 0.25 && exc_yr60 <= exc_yr30 + 1e-9 && ...
           L5.Reform.Backlog_Pct_t(end) < L5.SS0.Backlog_Pct_t(end) - 5.0, ...
        sprintf('[%s] Expected Reform excess backlog above %.1f%% target to compress >65%% by 2056 (got %.2f%% -> %.2f%% -> %.2f%%).', ...
        pid, bl_tgt, L5.Reform.Backlog_Pct_t(i26), L5.Reform.Backlog_Pct_t(iy30), L5.Reform.Backlog_Pct_t(iy60)));
    assert(L5.Reform.Reactive_Share_S4B_t(end) < 0.65 * L5.SS0.Reactive_Share_S4B_t(end), ...
        sprintf('[%s] Expected Reform reactive break-fix cost share to fall well below SS0.', pid));

    idx_y15 = i26 + 15;
    assert(all(L5.Rates_Dividend_Per_HH_Reg_TxN(idx_y15, :) > 0) && ...
           all(L5.Rates_Dividend_Per_HH_Reg_TxN(iy30, :) > 0) && ...
           all(L5.Rates_Dividend_Per_HH_Reg_TxN(iy60, :) > 0), ...
        sprintf('[%s] Expected strictly positive Rates_Dividend_Per_HH across all 5 regions at +15, +30, +60 yrs.', pid));
    assert(all(L5.PV2_Dividend_Per_HH_Reg_1xN > 0) && all(L5.PV8_Dividend_Per_HH_Reg_1xN > 0), ...
        sprintf('[%s] Expected strictly positive PV2 & PV8 Rates Dividend across all 5 regions.', pid));
    assert(L5.PV2_Reactive_Waste_Saved_BCurr > 0, ...
        sprintf('[%s] Expected strictly positive 60-yr PV of saved Sector 4B reactive break-fix waste.', pid));

    assert(L5.Yr30_Dividend_Per_HH_Rural_Curr > L5.Yr30_Dividend_Per_HH_Urban_Curr && ...
           L5.Rates_Dividend_Per_HH_Reg_TxN(iy30, 1) > L5.Rates_Dividend_Per_HH_Reg_TxN(iy30, 5), ...
        sprintf('[%s] Expected Rural / Rural_North rates dividend > Urban / Primate.', pid));

    assert(L5.UAGC_Regressive_Burden_Reform_PctAHC_Nat_t(iy30) < 0.25 * L5.UAGC_Regressive_Burden_SS0_PctAHC_Nat_t(iy30), ...
        sprintf('[%s] Expected Reform LVT + rev-share transition to cut Q1 UAGC burden by >75%% by 2056.', pid));
    assert(L5.Reform.delta_H_Unlock_Mult_Nat_t(iy30) > 1.15 && ...
           L5.Reform.delta_H_Unlock_Mult_Nat_t(iy30) > L5.SS0.delta_H_Unlock_Mult_Nat_t(iy30) + 0.15, ...
        sprintf('[%s] Expected trunk renewal + Crown-Local rev-share to unlock >15%% delta_H housing elasticity.', pid));
end

%% 5. Cross-Jurisdiction Fiscal Compact Contrast (NZ Vertical Mismatch vs. Finland Municipal Compact)
L_NZ = Led5_Map.NZ_Dunedin1972;
L_FI = Led5_Map.FI_FBC1987;

assert(L_NZ.Local_Sector4B_Mandate_Share > 0.90 && L_FI.Local_Sector4B_Mandate_Share < 0.50, ...
    'Expected NZ council mandate >90% Sector 4B horizontal trunks vs Finland <50% (58% ECEC/Peruskoulu).');
assert(L_NZ.SS0_Decade_Escalation_Pct > 12.0 && L_NZ.SS0_Decade_Escalation_Pct > L_FI.SS0_Decade_Escalation_Pct, ...
    sprintf('Expected NZ SS0 decade real rates escalation (%.2f%%) > 12%% and > Finland (%.2f%%).', ...
    L_NZ.SS0_Decade_Escalation_Pct, L_FI.SS0_Decade_Escalation_Pct));
assert(L_NZ.Coalition_2023_to_2026_Summary.Real_Rates_Jump_2023_to_2026_Pct > ...
       L_FI.Coalition_2023_to_2026_Summary.Real_Rates_Jump_2023_to_2026_Pct, ...
    'Expected NZ 2023->2026 real council rates shock (%) > Finland.');

tmp_out = tempname();
mkdir(tmp_out);
cleanup_cr2 = onCleanup(@() local_cleanup_cr2(tmp_out)); %#ok<NASGU>
P_csv = Apply_Empirical_Data(Configure_Grid_And_Prefs(struct('Profile_ID', 'NZ_Dunedin1972', 'Spatial_Mode', '5reg')));
L_csv = Compute_Local_Rates_And_Infra_Dividend_Ledger(P_csv, struct('Write_CSV', true, 'OutputDir', tmp_out));
assert(exist(L_csv.CSV_Trajectory_Path, 'file') == 2 && exist(L_csv.CSV_Report6_Path, 'file') == 2, ...
    'Expected trajectory and Report6 CSV files to be written cleanly.');

fprintf('[PASS] test_cr2_infra_backlog_and_rates_dividend: T0=2023->2026->2086 bridge, all 4 profiles (4reg & 5reg), S4B conservation & dividend checks passed.\n');
end

function local_cleanup_cr2(d)
if isfolder(d), rmdir(d, 's'); end
end
