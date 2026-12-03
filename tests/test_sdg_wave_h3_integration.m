function test_sdg_wave_h3_integration()
%% INTEGRATION & REGRESSION TEST: WAVE H3 COMPOSE_POLICY_BUNDLE & TRANSITION PATH
% File: tests/test_sdg_wave_h3_integration.m
% Verifies:
%   1. Zero-regression bit-for-bit Params invariance when Enable_SDG_Feedback == false (default)
%   2. Automatic BundleMeta.SDG_Ledger & scalar BODE3/Dreze-Stern attachment across NZ & FI
%   3. Zero-double-counting under Enable_SDG_Feedback == true on standalone -C05 and -C24
%   4. Active residual BODE3 lifetable feedback on +C10, +C26, SS2, & Coalition_2026 + ReturnFn check
%   5. 60-year Compute_Spatial_Transition_Path T_SDG_Path, NDC clean-air/water coupling, & SS2 sink
%   6. Finnish twin (FI_FBC1987) 60-year transition path parity.

Ensure_Workbench_Initialized;

P0 = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'dt', 3));
[P_Base, ~, Meta_Base] = Compose_Policy_Bundle(P0, struct(), 'baseline_2023');

% 1. Bit-for-bit Params invariance between Attach_SDG_Ledger=false and default (Enable_SDG_Feedback=false)
for b_cell = {'baseline_2023', 'coalition_2026', 'ss1_clean_base', 'ss2_clean_base'}
    b_name = b_cell{1};
    [P_def, ~, M_def] = Compose_Policy_Bundle(P_Base, struct(), b_name);
    [P_raw, ~, M_raw] = Compose_Policy_Bundle(P_Base, struct(), b_name, struct('Attach_SDG_Ledger', false));
    assert(isequaln(P_def, P_raw), sprintf('Default Compose_Policy_Bundle mutated Params on %s!', b_name));
    assert(isfield(M_def, 'SDG_Ledger') && ~isfield(M_raw, 'SDG_Ledger'), 'Attach_SDG_Ledger toggle failed.');
    assert(~M_def.SDG_Feedback_Enabled, 'SDG_Feedback_Enabled must default to false.');
end
assert(abs(Meta_Base.BODE3_Fiscal_Save_BCurr_Yr) < 1e-15 && abs(Meta_Base.SDG_Potential_Phi) < 1e-15, ...
    'Baseline 2023 BundleMeta SDG scalars must equal zero.');

% 2. BundleMeta scalar handles on Coalition 2026 vs SS2 Compact
[~, ~, M_coal] = Compose_Policy_Bundle(P_Base, struct(), 'coalition_2026');
[~, ~, M_ss2]  = Compose_Policy_Bundle(P_Base, struct(), 'ss2_clean_base');
assert(M_coal.BODE3_Fiscal_Save_BCurr_Yr < -0.50 && M_coal.BODE3_LifeExp20_Delta_Yrs < -0.50, ...
    'Coalition 2026 must register negative long-run BODE3 fiscal & life-expectancy impacts.');
assert(M_ss2.BODE3_Fiscal_Save_BCurr_Yr > 0.50 && M_ss2.SDG_Topkis_Fiscal_Wedge_Yr > 0.01, ...
    'SS2 Compact must register positive BODE3 fiscal savings and positive Topkis synergy wedge.');

% 3. Strict zero-double-counting under Opts.Enable_SDG_Feedback = true on standalone -C05 and -C24
fb_on  = struct('Enable_SDG_Feedback', true);
fb_off = struct('Enable_SDG_Feedback', false);

[P_c05_off, ~] = Compose_Policy_Bundle(P_Base, struct(), '-c05', fb_off);
[P_c05_on,  ~] = Compose_Policy_Bundle(P_Base, struct(), '-c05', fb_on);
assert(max(abs(P_c05_on.sj(:) - P_c05_off.sj(:))) < 1e-15, ...
    'Enable_SDG_Feedback double-counted standalone -C05 survival sj!');
assert(P_c05_on.delta_hc > P_c05_off.delta_hc, ...
    'Standalone -C05 with feedback should capture unmodeled working-age smoking morbidity in delta_hc.');

[P_c24_off, ~] = Compose_Policy_Bundle(P_Base, struct(), '-c24', fb_off);
[P_c24_on,  ~] = Compose_Policy_Bundle(P_Base, struct(), '-c24', fb_on);
assert(abs(P_c24_on.delta_hc - P_c24_off.delta_hc) < 1e-15 && ...
       max(abs(P_c24_on.ebar_k_vec - P_c24_off.ebar_k_vec)) < 1e-15, ...
       'Enable_SDG_Feedback double-counted standalone -C24 delta_hc or ebar_k_vec!');
assert(mean(P_c24_on.sj(1:end-1)) < mean(P_c24_off.sj(1:end-1)), ...
    'Standalone -C24 with feedback should capture surgical/oncology bottleneck mortality in sj.');

% 4. Unmodeled health commitments (+C10 water, +C26 school lunches) & ReturnFn compatibility
[P_c26_off, ~] = Compose_Policy_Bundle(P_Base, struct(), '+c26', fb_off);
[P_c26_on,  ~] = Compose_Policy_Bundle(P_Base, struct(), '+c26', fb_on);
assert(mean(P_c26_on.sj(1:end-1)) > mean(P_c26_off.sj(1:end-1)) && ...
       P_c26_on.delta_hc < P_c26_off.delta_hc && ...
       all(P_c26_on.ebar_k_vec < P_c26_off.ebar_k_vec), ...
       '+C26 (Ka Ora, Ka Ako) with feedback must improve survival, lower delta_hc, and ease OOP ebar.');

[P_ss2_off, ~]          = Compose_Policy_Bundle(P_Base, struct(), 'ss2_clean_base', fb_off);
[P_ss2_on,  ~, M_ss2_on] = Compose_Policy_Bundle(P_Base, struct(), 'ss2_clean_base', fb_on);
assert(M_ss2_on.SDG_Feedback_Enabled && isequal(size(P_ss2_on.sj), size(P_Base.sj)), ...
    'P.sj vector shape must remain invariant for downstream VFI solvers.');

% Evaluate ReturnFn_SpatialHH at feasible Stage-1 parenting age (j_s1_start) & retirement age (J - 2):
hh1    = ['HH_', P_ss2_on.Regions{1}];
j_s1   = P_ss2_on.j_s1_start;
j_ret  = P_ss2_on.J - 2;
eval_rf = @(P, l_v, Ih_v, ic_v, j_v) ReturnFn_SpatialHH( ...
    l_v, Ih_v, ic_v, 0.50, 1.00, 0.50, 1.00, 1.00, 1.00, ...
    P.w_reg.(hh1), P.r, P.Q_reg.(hh1), scalar_or_pt(P.G_reg, hh1), ...
    P.phi_nd, P.mu_maint.(hh1), P.upsilon_h_reg.(hh1), ...
    P.chi_bar, P.ebar_energy.(hh1), P.Transfer_Geo.(hh1), ...
    P.p_super, P.c_floor, P.G_ece_stage1.(hh1), P.G_ece_stage2.(hh1), ...
    P.gbar_ece, P.s_sub, P.omega_ic, ...
    P.gamma1_self, P.gamma1_inv, P.gamma1_par, P.phi1_ces, ...
    P.gamma2_self, P.gamma2_inv, P.gamma2_par, P.phi2_ces, ...
    P.delta_hc, P.alpha_I, P.alpha_H, P.b1_beq, P.b2_beq, ...
    P.YouthGrant, P.tau_l, P.tau_c, P.tau_k, ...
    scalar_or_pt(P.tau_a, hh1), P.tau_b, j_v, P.Jr, P.sj(j_v), P.dt, ...
    P.j_s1_start, P.j_s1_end, P.j_s2_start, P.j_s2_end, ...
    P.n_stage1_steps, P.n_stage2_steps, P.Q_reg_base.(hh1), P.K_whanau.(hh1));

u_s1_off  = eval_rf(P_ss2_off, 0.8, 0.05, 0.02, j_s1);
u_s1_on   = eval_rf(P_ss2_on,  0.8, 0.05, 0.02, j_s1);
u_ret_off = eval_rf(P_ss2_off, 0.0, 0.00, 0.00, j_ret);
u_ret_on  = eval_rf(P_ss2_on,  0.0, 0.00, 0.00, j_ret);
assert(isfinite(u_s1_on) && isfinite(u_ret_on), ...
    'ReturnFn_SpatialHH returned non-finite utility under Enable_SDG_Feedback=true.');
assert(u_s1_on > u_s1_off && u_ret_on > u_ret_off, ...
    'SS2 residual BODE3 OOP & survival feedback must strictly raise working & retirement utility.');

% 5. 60-year Compute_Spatial_Transition_Path integration (SS0 -> SS1 -> SS2 + Biophysical NDC coupling)
ce_cols = cellfun(@(r) [r, '_CE_Pct'], P0.Regions, 'UniformOutput', false);
T1_ss1  = array2table([2.1, 2.0, 1.8, 1.7; 8.5, 8.2, 7.9, 7.6; 14.2, 13.8, 13.1, 12.7], 'VariableNames', ce_cols);
T1_ss2  = array2table([3.4, 3.2, 3.0, 2.9; 12.1, 11.7, 11.2, 10.9; 18.5, 18.1, 17.6, 17.2], 'VariableNames', ce_cols);
WR_2ph  = struct('SS1', struct('T1_Stage', T1_ss1), 'SS2', struct('T1_Stage', T1_ss2));

TP_nz = Compute_Spatial_Transition_Path(P0, WR_2ph, [T1_ss1; T1_ss2], struct('T_phase2_yr', 20));
assert(istable(TP_nz.T_SDG_Path) && height(TP_nz.T_SDG_Path) == TP_nz.T_trans, 'T_SDG_Path height mismatch.');
assert(max(TP_nz.SDG_Ledger_Path.X_Bio_Residual_KT(1, :)) > 0.05 && ...
       max(TP_nz.SDG_Ledger_Path.X_Bio_Residual_KT(2, :)) > 0.04, ...
       '60-year transition path must couple NDC decarbonization & native sinks into S01 and S02.');
idx_pre_p2  = find(TP_nz.Trans_Years < 20);
idx_post_p2 = find(TP_nz.Trans_Years >= 20);
assert(all(TP_nz.DynamicSS2_DebtSink_Health_Path(idx_pre_p2) == 0) && ...
       all(TP_nz.DynamicSS2_DebtSink_Health_Path(idx_post_p2) > 0.25), ...
       'DynamicSS2_DebtSink_Health_Path must unlock strictly at yr >= T_phase2_yr.');
assert(TP_nz.Cum_BODE3_Fiscal_Save_Path(end) > 25.0 && TP_nz.Nat_LifeExp20_Delta_Path(end) > 0.50, ...
       '60-year cumulative BODE3 fiscal savings or life-expectancy gain unexpectedly low.');

% Custom negative shock trajectory check on Transition Path (Octave/MATLAB safe table negation)
T1_neg   = array2table(-T1_ss1{:,:}, 'VariableNames', ce_cols);
TP_shock = Compute_Spatial_Transition_Path(P0, struct('SS1', struct('T1_Stage', T1_neg)), T1_neg, ...
    struct('SDG_Spec', 'coalition_2026', 'Couple_Biophysical_NDC', false));
assert(TP_shock.BODE3_Fiscal_Save_Path(end) < -0.50 && TP_shock.Nat_LifeExp20_Delta_Path(end) < -0.50, ...
    'Coalition 2026 transition path must show compounding negative BODE3 fiscal & survival trajectory.');

% 6. Finnish Twin (FI_FBC1987) 60-year transition parity
P_FI  = Configure_Model_Params(struct('Profile_ID', 'FI_FBC1987', 'dt', 3));
ce_fi = cellfun(@(r) [r, '_CE_Pct'], P_FI.Regions, 'UniformOutput', false);
T1_fi1 = array2table(T1_ss1{:,:} * 0.72, 'VariableNames', ce_fi);
T1_fi2 = array2table(T1_ss2{:,:} * 0.72, 'VariableNames', ce_fi);
WR_fi  = struct('SS1', struct('T1_Stage', T1_fi1), 'SS2', struct('T1_Stage', T1_fi2));
TP_fi  = Compute_Spatial_Transition_Path(P_FI, WR_fi, [T1_fi1; T1_fi2], struct('T_phase2_yr', 20));
assert(strcmp(TP_fi.SDG_Ledger_Path.Jurisdiction, 'FI') && TP_fi.Cum_BODE3_Fiscal_Save_Path(end) > 15.0, ...
    'Finnish twin 60-year SDG transition path failed.');

fprintf('  [PASS] test_sdg_wave_h3_integration: 60y_CumHealth=%+.2f BNZD (%+.2f BEUR FI), Yr57_dLE20=%+.2fy\n', ...
    TP_nz.Cum_BODE3_Fiscal_Save_Path(end), TP_fi.Cum_BODE3_Fiscal_Save_Path(end), TP_nz.Nat_LifeExp20_Delta_Path(end));
end

function v = scalar_or_pt(x, fld)
if isstruct(x)
    v = x.(fld);
else
    v = x;
end
end
