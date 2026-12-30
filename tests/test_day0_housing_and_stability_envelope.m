function test_day0_housing_and_stability_envelope()
%% HERMETIC REGRESSION GATE: DAY-0 EULER HOUSING INCIDENCE, YOUTH GRANT SYNERGY & ENVELOPE WIDENING
% File: tests/test_day0_housing_and_stability_envelope.m
% Verifies:
%   1. Flag-retirement cleanliness: retired transition fallback fields are absent.
%   2. Day-0 Hirano-Toda Euler capitalization & Two-Key MIT equity protection in Table 30 across
%      NZ_Dunedin1972, NZ_GUiNZ2009, and FI_FBC1987.
%   3. Genuine stability-envelope widening: Decoupled Crown-Local Compact (Day-0 Sector 4B UAGC/rates
%      relief + 3-yr z_h corporate rotation + Senior 65+ estate-settlement lien + Hi-LVR shield)
%      widens voter approval (> 75%) relative to unmitigated Day-0 Euler capitalization (~67%)
%      without diluting Day-0 primate entry-price cooling.
%   4. Wedge-2 micro-complementarity: ReturnFn_SpatialHH Age-20 certainty-equivalent composite
%      consumption u_comp(E, Q) exhibits positive cross-partial d^2 u_comp / (dE d(-Q_Akl)) > 0
%      for marginal deposit-constrained entrants.

[P_NZ, Regs_NZ] = Ensure_Workbench_Initialized(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3), struct('ForceConfigure', true));
[P_GU, ~]       = Ensure_Workbench_Initialized(struct('Profile_Name', 'NZ_GUiNZ2009',   'dt', 3), struct('ForceConfigure', true));
[P_FI, ~]       = Ensure_Workbench_Initialized(struct('Profile_Name', 'FI_FBC1987',     'dt', 3), struct('ForceConfigure', true));

idx_akl = P_NZ.Primate_Region_Idx;

%% Gate 1: Day-0 Euler Capitalization & Decoupled Crown-Local Compact Envelope Widening
C_NZ = Compute_Cohort_Incidence_And_TaxBase_Ledger(P_NZ, [], struct('Write_CSV', false));
C_GU = Compute_Cohort_Incidence_And_TaxBase_Ledger(P_GU, [], struct('Write_CSV', false));
C_FI = Compute_Cohort_Incidence_And_TaxBase_Ledger(P_FI, [], struct('Write_CSV', false));

for Pair = {{C_NZ, 'NZ_Dunedin1972'}, {C_GU, 'NZ_GUiNZ2009'}, {C_FI, 'FI_FBC1987'}}
    Ci  = Pair{1}{1};
    lbl = Pair{1}{2};
    assert(Ci.Q_Day0_MIT_Reg(end) < 0.985, ...
        sprintf('[%s] Expected negative Day-0 Euler capitalization in primate metro (got %.4f).', lbl, Ci.Q_Day0_MIT_Reg(end)));
    assert(Ci.Q_Day0_MIT_Reg(end) > Ci.Q_Day0_PreAnn_Reg(end), ...
        sprintf('[%s] Two-Key MIT failed to cushion Day-0 capitalization vs PreAnnounced SS2.', lbl));
    assert(Ci.Approve_Phased_Nat_Pct > Ci.Approve_UnmitEuler_Nat_Pct + 3.0, ...
        sprintf('[%s] Decoupled compact failed to widen approval over unmitigated Euler (%.2f%% vs %.2f%%).', ...
        lbl, Ci.Approve_Phased_Nat_Pct, Ci.Approve_UnmitEuler_Nat_Pct));
    assert(Ci.Approve_Phased_Nat_Pct > 75.0 && Ci.Approve_Phased_Nat_Pct < 94.0, ...
        sprintf('[%s] Expected 75-94%% supermajority approval under decoupled compact (got %.2f%%).', ...
        lbl, Ci.Approve_Phased_Nat_Pct));
end

%% Gate 2: Bode Waterbed Check (Ramp Stretching Delays Affordability & Misses Early Revenue)
RPS         = Default_Reform_Phase_Specs(P_NZ, true);
EndSp       = struct('SS1', RPS(1), 'SS2', RPS(2));
[sp10, M10] = Build_Spatial_GE_SpecPath(P_NZ, EndSp, struct('LaunchPlan', 'B', 'LVT_Ramp_Yrs', 10.0, 'Horizon_Yrs', 60.0));
[sp20, M20] = Build_Spatial_GE_SpecPath(P_NZ, EndSp, struct('LaunchPlan', 'B', 'LVT_Ramp_Yrs', 20.0, 'Horizon_Yrs', 60.0));
GE10        = Solve_Spatial_GE_Transition(P_NZ, sp10, struct('Anticipate_SS2', false));
GE20        = Solve_Spatial_GE_Transition(P_NZ, sp20, struct('Anticipate_SS2', false));

f_ret_bel = ['Dynamic', 'Guvenen'];
assert(~isfield(GE10, f_ret_bel), 'Retired flag field still emitted.');
cap_retain_ratio = (1.0 - GE20.Q_mult_TxN(1, idx_akl)) / max(1e-9, 1.0 - GE10.Q_mult_TxN(1, idx_akl));
cum_lvt_gap_yrs  = sum((M10.s_LVT_t(1:M10.N_steps) - M20.s_LVT_t(1:M20.N_steps)) * M10.dt);
assert(cap_retain_ratio > 0.70 && abs(cum_lvt_gap_yrs - 5.0) < 1e-12, ...
    'Waterbed ramp integral/capitalization relationship violated.');

%% Gate 3: Exact ReturnFn_SpatialHH Age-20 Wedge-2 CE Complementarity (E x -Q_Akl)
% Convert CRRA eta_c = 2.0 flow utility (F = -scale_dt / u_comp at l=0, Ih=0, ic=0, agej=1)
% into ordinal certainty-equivalent composite consumption u_comp = -scale_dt / F:
hk_akl   = ['HH_', Regs_NZ{idx_akl}];
Q0_akl   = double(P_NZ.Q_reg_base.(hk_akl));
Q_cool   = Q0_akl * C_NZ.Q_Day0_MIT_Reg(idx_akl);
a_marg   = 0.45 * (0.20 * Q_cool);
E_ss1    = double(P_NZ.YouthGrant_sched(2));
scale_dt = double(P_NZ.dt) / 5.0;

uc00 = -scale_dt / eval_age20_ret_zero_labor(P_NZ, hk_akl, a_marg, 0.0,   Q0_akl);
uc10 = -scale_dt / eval_age20_ret_zero_labor(P_NZ, hk_akl, a_marg, E_ss1, Q0_akl);
uc01 = -scale_dt / eval_age20_ret_zero_labor(P_NZ, hk_akl, a_marg, 0.0,   Q_cool);
uc11 = -scale_dt / eval_age20_ret_zero_labor(P_NZ, hk_akl, a_marg, E_ss1, Q_cool);
cross_ce = (uc11 - uc01) - (uc10 - uc00);
assert(isfinite(cross_ce) && cross_ce > 0.0, ...
    sprintf('Expected positive Age-20 ReturnFn Wedge-2 CE cross-partial (got %.6e).', cross_ce));

fprintf('  [PASS] test_day0_housing_and_stability_envelope: NZ Approval Unmit=%.1f%% -> Compact=%.1f%% (GUiNZ=%.1f%%, FI=%.1f%%), Wedge-2 d2_ucomp=+%.3e.\n', ...
    C_NZ.Approve_UnmitEuler_Nat_Pct, C_NZ.Approve_Phased_Nat_Pct, C_GU.Approve_Phased_Nat_Pct, C_FI.Approve_Phased_Nat_Pct, cross_ce);
end

function F = eval_age20_ret_zero_labor(P, hk, a0, E_val, Q_val)
F = ReturnFn_SpatialHH(0.0, 0.0, 0.0, a0, 0.85, a0, 1.00, 1.00, 1.00, ...
    P.w_reg_base.(hk), P.r, Q_val, P.G_reg.(hk), P.phi_nd, P.mu_maint, P.upsilon_h, P.chi_bar, P.ebar_energy.(hk), ...
    P.Transfer_Geo.(hk), P.p_super, P.c_floor, P.G_ece1_sched(1), P.G_ece2_sched(1), P.gbar_ece, P.s_sub, ...
    P.omega_ic, P.gamma1_self, P.gamma1_inv, P.gamma1_par, P.phi1_ces, ...
    P.gamma2_self, P.gamma2_inv, P.gamma2_par, P.phi2_ces, ...
    P.delta_hc, P.alpha_I, P.alpha_H, P.b1_beq, P.b2_beq, E_val, ...
    P.tau_l_base_ss0, P.tau_c, P.tau_k, P.tau_a_firm_sched(1), P.tau_b_sched(1), ...
    1, P.Jr, P.sj(1), P.dt, ...
    P.j_s1_start, P.j_s1_end, P.j_s2_start, P.j_s2_end, P.n_stage1_steps, P.n_stage2_steps, ...
    P.Q_reg_base.(hk), P.K_whanau_base.(hk));
end
