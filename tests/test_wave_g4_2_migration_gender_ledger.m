function test_wave_g4_2_migration_gender_ledger()
%% WAVE G4.2 INTEGRATION TEST: GENDERED PUSH/PULL, K_WHANAU & OE RETURN SLICES IN MIGRATION DISRUPTION LEDGER
% Exercises Compute_Migration_Disruption_Ledger strictly on the real IGWelfare 5D Bellman
% + sparse forward-mixing + Compose_Policy_Bundle / Apply_Policy_Regime stack:
%   1. Automated zero-magic-number literal audit on Compute_Migration_Disruption_Ledger.m
%      & platform-contract hygiene (zero gpuArray(, zero bsxfun().
%   2. 0-ULP unisex backward preservation (Enable_Gender_PType == false -> no ByGender mutation)
%      and Symmetry Identity (F == M -> Female == Male == 4-PType unisex to < 1e-12).
%   3. Asymmetric empirical gender calibration (NZ_Dunedin1972) with Migration + Tier-2
%      Newcomer K_whanau ramp + Wave M8 OE Diaspora Return across constructive SS1 and
%      Super-70 austerity (solve_debt_first_super70):
%      - Exact per-sex Push + Pull == Incremental_Movers (< 1e-14) and Net_Push + Net_Pull
%        == Delta_Mover_Share (< 1e-14) at every seam (Launch, PreParenting, Midlife, Retirement).
%      - Exact population-weighted (w_F, w_M) aggregation consistency (< 1e-14) across
%        Push, Pull, Gross_Mover_Share, Disruption_Cost_Pop_CE_Pct, Option_Value_Lift_Pop_CE_Pct,
%        Whanau_Buffer_Penalty_CE_Pct, and OE_Return_Pop_Flow.
%      - Asymmetric female > male PreParenting Whanau_Buffer_Penalty_Cohort_CE_Pct under
%        higher female unpaid care weight (omega_ic_mult_F > omega_ic_mult_M), positive
%        per-sex OE_Return_Pop_Flow, and dynamic Retirement seam Push under Super-70.
%   4. Nordic twins (FI_FBC1987, SE_SCB1987) & 10x currency-scale invariance (< 1e-12).

Ensure_Workbench_Initialized;
[~, vec_guard] = enable_vfi_cpu_accel('', {'FORCE_VECTORIZED'}); %#ok<NASGU>

here = fileparts(mfilename('fullpath'));
root = fileparts(here);

%% 1. AUTOMATED LITERAL AUDIT & PLATFORM CONTRACT HYGIENE
allowed_lit = {'0', '0.0', '1', '1.0', '2', '3', '4', '5', '100.0', '1e-12', '1e-15'};
mdl_file    = fullfile(root, 'src', 'ledgers', 'Compute_Migration_Disruption_Ledger.m');
raw_src     = fileread(mdl_file);
lines       = strsplit(raw_src, sprintf('\n'));
clean_l     = cell(size(lines));
for k = 1:numel(lines)
    ln = regexprep(lines{k}, '''[^'']*''', '''''');
    ln = regexprep(ln, '%.*$', '');
    clean_l{k} = ln;
end
code_no_ids = regexprep(strjoin(clean_l, ' '), '(?<![0-9\.])[A-Za-z_][A-Za-z0-9_]*', ' ');
num_tokens  = regexp(code_no_ids, '(?<![A-Za-z0-9_\.])\d+(\.\d+)?([eE][+-]?\d+)?', 'match');
unapproved  = setdiff(unique(num_tokens), allowed_lit);
assert(isempty(unapproved), ...
    'Unapproved numeric literal(s) in Compute_Migration_Disruption_Ledger.m: %s', strjoin(unapproved, ', '));

gpu_tok = ['gpu', 'Array('];
bsx_tok = ['bsx', 'fun('];
assert(isempty(strfind(raw_src, gpu_tok)) && isempty(strfind(raw_src, bsx_tok)), ...
    'Platform contract violation in Compute_Migration_Disruption_Ledger.m.');

%% 2. BUILD REAL COMPACT 5D EXPERIENCE-ASSET GRIDS (RETURN_FN_SPATIALHH + HUMAN_CAPITAL_APRIMEFN + FIRM)
P0 = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), 5);
[Grids_15, ~, P0] = Build_Resilience_VFI_Grids5D(P0, 'compact');
G7  = coarsen_compact_asset_rungs(Grids_15, P0, 7);
jD7 = build_init_jdist_from_grids(G7, P0.Regions);

%% 3. UNISEX BACKWARD PRESERVATION & SYMMETRY IDENTITY (F == M -> < 1e-12 ZERO GAP)
P_uni = P0;
P_uni.Enable_Lifecycle_Internal_Migration = true;
P_uni.Enable_Newcomer_Whanau_Ramp         = true;
P_uni.Enable_OE_Return_Migration          = true;
P_uni.Enable_Gender_PType                 = false;
P_uni = Apply_Policy_Regime(P_uni, 'SS0');

Base_uni = solve_real_stack_mig_state(P_uni, G7, jD7);
cpb_opts = struct('Attach_SDG_Ledger', false);
[P_uni_pol, pz_u, ~, zg_u] = Compose_Policy_Bundle(P_uni, G7.pi_z, 'ss1_clean_base', cpb_opts, G7.z_grid);
P_uni_pol.Enable_Lifecycle_Internal_Migration = true;
P_uni_pol.Enable_Newcomer_Whanau_Ramp         = true;
P_uni_pol.Enable_OE_Return_Migration          = true;
P_uni_pol.Enable_Gender_PType                 = false;
G_u = G7; G_u.pi_z = pz_u; G_u.z_grid = zg_u;
Pol_uni = solve_real_stack_mig_state(P_uni_pol, G_u, Base_uni.jequaloneDist);

Led_uni = Compute_Migration_Disruption_Ledger(Pol_uni, Base_uni);
assert(~isfield(Led_uni, 'ByGender'), 'Unisex state must leave Ledger schema untouched without ByGender.');

P_sym = P_uni;
P_sym.Enable_Gender_PType = true;
P_sym.sj_F                = P_uni.sj;
P_sym.sj_M                = P_uni.sj;
P_sym.eta_age_F           = ones(1, P_uni.J);
P_sym.eta_age_M           = ones(1, P_uni.J);
P_sym.omega_ic_mult_F     = 1;
P_sym.omega_ic_mult_M     = 1;

Base_sym = solve_real_stack_mig_state(P_sym, G7, jD7);
[P_sym_pol, pz_s, ~, zg_s] = Compose_Policy_Bundle(P_sym, G7.pi_z, 'ss1_clean_base', cpb_opts, G7.z_grid);
P_sym_pol.Enable_Lifecycle_Internal_Migration = true;
P_sym_pol.Enable_Newcomer_Whanau_Ramp         = true;
P_sym_pol.Enable_OE_Return_Migration          = true;
P_sym_pol.Enable_Gender_PType                 = true;
P_sym_pol.sj_F                                = P_sym_pol.sj;
P_sym_pol.sj_M                                = P_sym_pol.sj;
P_sym_pol.eta_age_F                           = ones(1, P_sym_pol.J);
P_sym_pol.eta_age_M                           = ones(1, P_sym_pol.J);
P_sym_pol.omega_ic_mult_F                     = 1;
P_sym_pol.omega_ic_mult_M                     = 1;
G_s = G7; G_s.pi_z = pz_s; G_s.z_grid = zg_s;
Pol_sym = solve_real_stack_mig_state(P_sym_pol, G_s, Base_sym.jequaloneDist);

Pol_sym_snap  = Pol_sym;
Base_sym_snap = Base_sym;
Led_sym       = Compute_Migration_Disruption_Ledger(Pol_sym, Base_sym);
assert(isequaln(Pol_sym, Pol_sym_snap) && isequaln(Base_sym, Base_sym_snap), ...
    'Compute_Migration_Disruption_Ledger mutated gendered input state structs.');
assert(isfield(Led_sym, 'ByGender') && Led_sym.ByGender.Enabled, ...
    'Expected ByGender.Enabled == true on gendered migration states.');

for ks = 1:numel(Led_sym.Seam_IDs)
    sid = Led_sym.Seam_IDs{ks};
    SF  = Led_sym.ByGender.Female.BySeam.(sid);
    SM  = Led_sym.ByGender.Male.BySeam.(sid);
    SA  = Led_sym.BySeam.(sid);
    SU  = Led_uni.BySeam.(sid);
    assert(abs(SF.Push - SM.Push) < 1e-12 && abs(SF.Pull - SM.Pull) < 1e-12 && ...
           abs(SF.Gross_Mover_Share - SM.Gross_Mover_Share) < 1e-12 && ...
           abs(SF.Disruption_Cost_Pop_CE_Pct - SM.Disruption_Cost_Pop_CE_Pct) < 1e-12 && ...
           abs(SF.Option_Value_Lift_Pop_CE_Pct - SM.Option_Value_Lift_Pop_CE_Pct) < 1e-12 && ...
           abs(SF.Whanau_Buffer_Penalty_CE_Pct - SM.Whanau_Buffer_Penalty_CE_Pct) < 1e-12 && ...
           abs(SF.OE_Return_Pop_Flow - SM.OE_Return_Pop_Flow) < 1e-12, ...
        'Symmetry (F == M) violated at seam %s.', sid);
    assert(abs(SA.Gross_Mover_Share_Cohort_Pol - SU.Gross_Mover_Share_Cohort_Pol) < 1e-11 && ...
           abs(SA.Induced_Push_Cohort - SU.Induced_Push_Cohort) < 1e-11 && ...
           abs(SA.Induced_Pull_Cohort - SU.Induced_Pull_Cohort) < 1e-11 && ...
           abs(SA.Whanau_Buffer_Penalty_CE_Pct - SU.Whanau_Buffer_Penalty_CE_Pct) < 1e-11 && ...
           abs(SA.OE_Return_Pop_Flow_Pol - SU.OE_Return_Pop_Flow_Pol) < 1e-11, ...
        'Symmetric Gender ledger drifted from 4-PType unisex at seam %s.', sid);
end

%% 4. EMPIRICAL ASYMMETRIC GENDER CALIBRATION (NZ_Dunedin1972: SS1 COMPACT & SUPER-70 AUSTERITY)
P_nz = P0;
P_nz.Enable_Lifecycle_Internal_Migration = true;
P_nz.Enable_Newcomer_Whanau_Ramp         = true;
P_nz.Enable_OE_Return_Migration          = true;
P_nz.Enable_Gender_PType                 = true;
P_nz = Apply_Policy_Regime(P_nz, 'SS0');

Base_nz = solve_real_stack_mig_state(P_nz, G7, jD7);

% Zero-perturbation gendered baseline check (PolState == BaseState -> < 1e-14 Push/Pull wedges)
Led_nz0 = Compute_Migration_Disruption_Ledger(Base_nz, Base_nz);
assert_gender_seam_conservation_and_agg(Led_nz0, 'NZ_ZeroPerturb');
for ks = 1:numel(Led_nz0.Seam_IDs)
    sid = Led_nz0.Seam_IDs{ks};
    assert(abs(Led_nz0.ByGender.Female.BySeam.(sid).Incremental_Movers) < 1e-14 && ...
           abs(Led_nz0.ByGender.Male.BySeam.(sid).Incremental_Movers)   < 1e-14, ...
        'Zero-perturbation gendered incremental movers must be < 1e-14 at %s.', sid);
end

% Policy A: Constructive SS1 Generational Compact ('ss1_clean_base')
[P_ss1, pz_1, ~, zg_1] = Compose_Policy_Bundle(P_nz, G7.pi_z, 'ss1_clean_base', cpb_opts, G7.z_grid);
P_ss1.Enable_Lifecycle_Internal_Migration = true;
P_ss1.Enable_Newcomer_Whanau_Ramp         = true;
P_ss1.Enable_OE_Return_Migration          = true;
P_ss1.Enable_Gender_PType                 = true;
G_1 = G7; G_1.pi_z = pz_1; G_1.z_grid = zg_1;
Pol_ss1 = solve_real_stack_mig_state(P_ss1, G_1, Base_nz.jequaloneDist);
Led_ss1 = Compute_Migration_Disruption_Ledger(Pol_ss1, Base_nz);
assert_gender_seam_conservation_and_agg(Led_ss1, 'NZ_SS1_Compact');

PP_F = Led_ss1.ByGender.Female.BySeam.PreParenting;
PP_M = Led_ss1.ByGender.Male.BySeam.PreParenting;
fprintf('  [DIAG G4.2 NZ PreParenting SS1] F: Push=%.3f%% Pull=%.3f%% WhanauPen=%.4f%% OE_Ret=%.4f | M: Push=%.3f%% Pull=%.3f%% WhanauPen=%.4f%% OE_Ret=%.4f\n', ...
    100 * PP_F.Push, 100 * PP_F.Pull, PP_F.Whanau_Buffer_Penalty_Cohort_CE_Pct, PP_F.OE_Return_Pop_Flow, ...
    100 * PP_M.Push, 100 * PP_M.Pull, PP_M.Whanau_Buffer_Penalty_Cohort_CE_Pct, PP_M.OE_Return_Pop_Flow);

assert(PP_F.Whanau_Buffer_Penalty_Cohort_CE_Pct > PP_M.Whanau_Buffer_Penalty_Cohort_CE_Pct && ...
       PP_M.Whanau_Buffer_Penalty_Cohort_CE_Pct > 0, ...
    'Higher female care weight omega_ic_mult_F > omega_ic_mult_M must induce larger PreParenting K_whanau newcomer loss for females.');
assert(PP_F.OE_Return_Pop_Flow > 0 && PP_M.OE_Return_Pop_Flow > 0, ...
    'Expected positive per-sex OE diaspora return flow at PreParenting.');

% Policy B: Super-70 Early Austerity ('solve_debt_first_super70')
[P_s70, pz_70, ~, zg_70] = Compose_Policy_Bundle(P_nz, G7.pi_z, 'solve_debt_first_super70', cpb_opts, G7.z_grid);
P_s70.Enable_Lifecycle_Internal_Migration = true;
P_s70.Enable_Newcomer_Whanau_Ramp         = true;
P_s70.Enable_OE_Return_Migration          = true;
P_s70.Enable_Gender_PType                 = true;
G_70 = G7; G_70.pi_z = pz_70; G_70.z_grid = zg_70;
Pol_s70 = solve_real_stack_mig_state(P_s70, G_70, Base_nz.jequaloneDist);
Led_s70 = Compute_Migration_Disruption_Ledger(Pol_s70, Base_nz);
assert_gender_seam_conservation_and_agg(Led_s70, 'NZ_Super70_Austerity');

Ret_F70  = Led_s70.ByGender.Female.BySeam.Retirement;
Ret_M70  = Led_s70.ByGender.Male.BySeam.Retirement;
Ret_Fss1 = Led_ss1.ByGender.Female.BySeam.Retirement;
assert(Ret_F70.j_idx_Pol > Ret_F70.j_idx_SS0 && Ret_M70.j_idx_Pol > Ret_M70.j_idx_SS0, ...
    'Super-70 austerity must advance Retirement seam index Jr_int for both sexes.');
assert(Ret_F70.Push > 0 && Ret_M70.Push > 0 && Ret_F70.Net_Push > 0 && Ret_M70.Net_Push > 0, ...
    'Super-70 austerity at Retirement must induce strictly positive Push and Net_Push displacement for both sexes.');
assert(Ret_F70.Push > Ret_M70.Push && Ret_F70.Net_Push > Ret_M70.Net_Push && Ret_F70.Push > Ret_Fss1.Push, ...
    'Super-70 austerity must generate larger forced Retirement Push displacement for females than for males and SS1.');

%% 5. NORDIC TWINS (FI_FBC1987, SE_SCB1987) & 10x CURRENCY-SCALE INVARIANCE
twin_ids = {'FI_FBC1987', 'SE_SCB1987'};
for kt = 1:numel(twin_ids)
    Pt = Configure_TimeGrid_Params(struct('Profile_ID', twin_ids{kt}), 5);
    [Gt_raw, ~, Pt] = Build_Resilience_VFI_Grids5D(Pt, 'compact');
    Gt  = coarsen_compact_asset_rungs(Gt_raw, Pt, 7);
    jDt = build_init_jdist_from_grids(Gt, Pt.Regions);

    Pt.Enable_Lifecycle_Internal_Migration = true;
    Pt.Enable_Newcomer_Whanau_Ramp         = true;
    Pt.Enable_OE_Return_Migration          = true;
    Pt.Enable_Gender_PType                 = true;
    Pt = Apply_Policy_Regime(Pt, 'SS0');

    Bt_1 = solve_real_stack_mig_state(Pt, Gt, jDt);
    [Pt_pol, pzt, ~, zgt] = Compose_Policy_Bundle(Pt, Gt.pi_z, 'ss1_clean_base', cpb_opts, Gt.z_grid);
    Pt_pol.Enable_Lifecycle_Internal_Migration = true;
    Pt_pol.Enable_Newcomer_Whanau_Ramp         = true;
    Pt_pol.Enable_OE_Return_Migration          = true;
    Pt_pol.Enable_Gender_PType                 = true;
    Gt_p = Gt; Gt_p.pi_z = pzt; Gt_p.z_grid = zgt;
    St_1 = solve_real_stack_mig_state(Pt_pol, Gt_p, Bt_1.jequaloneDist);

    Lt_1 = Compute_Migration_Disruption_Ledger(St_1, Bt_1);
    assert_gender_seam_conservation_and_agg(Lt_1, twin_ids{kt});

    % 10x currency rescaling leaves real shares & CE% invariant (< 1e-12) and scales BCurr_Yr by 10x
    Bt_10 = Bt_1;
    St_10 = St_1;
    Bt_10.Params.Currency_Base_Scale   = 10 * Bt_1.Params.Currency_Base_Scale;
    Bt_10.Params.GDP_Base_Billions     = 10 * Bt_1.Params.GDP_Base_Billions;
    Bt_10.Params.CE_Monetary_Scale_Nat = 10 * Bt_1.Params.CE_Monetary_Scale_Nat;
    St_10.Params.Currency_Base_Scale   = 10 * St_1.Params.Currency_Base_Scale;
    St_10.Params.GDP_Base_Billions     = 10 * St_1.Params.GDP_Base_Billions;
    St_10.Params.CE_Monetary_Scale_Nat = 10 * St_1.Params.CE_Monetary_Scale_Nat;

    Lt_10 = Compute_Migration_Disruption_Ledger(St_10, Bt_10);
    for ks = 1:numel(Lt_1.Seam_IDs)
        sid = Lt_1.Seam_IDs{ks};
        assert(abs(Lt_10.ByGender.Female.BySeam.(sid).Push - Lt_1.ByGender.Female.BySeam.(sid).Push) < 1e-12 && ...
               abs(Lt_10.ByGender.Male.BySeam.(sid).Pull   - Lt_1.ByGender.Male.BySeam.(sid).Pull)   < 1e-12 && ...
               abs(Lt_10.ByGender.Female.BySeam.(sid).Pecuniary_Friction_PctGDP - Lt_1.ByGender.Female.BySeam.(sid).Pecuniary_Friction_PctGDP) < 1e-12 && ...
               abs(Lt_10.ByGender.Female.BySeam.(sid).Pecuniary_Friction_BCurr_Yr - 10 * Lt_1.ByGender.Female.BySeam.(sid).Pecuniary_Friction_BCurr_Yr) < 1e-11, ...
            '10x currency-scale invariance violated on %s at seam %s.', twin_ids{kt}, sid);
    end
end

fprintf('PASS: test_wave_g4_2_migration_gender_ledger (ByGender Female/Male Push+Pull <1e-14, F+M aggregation, K_whanau & OE slices).\n');
end


function assert_gender_seam_conservation_and_agg(Led, tag)
w_F = Led.ByGender.Pop_Share_F_Pol;
w_M = Led.ByGender.Pop_Share_M_Pol;
assert(abs((w_F + w_M) - 1) < 1e-12, 'Gender population shares must sum to 1 in %s.', tag);

cum_oe_F = 0;
cum_oe_M = 0;
cum_oe_A = 0;

for ks = 1:numel(Led.Seam_IDs)
    sid = Led.Seam_IDs{ks};
    SA  = Led.BySeam.(sid);
    SF  = Led.ByGender.Female.BySeam.(sid);
    SM  = Led.ByGender.Male.BySeam.(sid);

    % Per-sex Push + Pull == Incremental Movers (< 1e-14) and Net_Push + Net_Pull == Delta_Mover_Share (< 1e-14)
    assert(abs((SF.Push + SF.Pull) - SF.Incremental_Movers) < 1e-14, ...
        'Female Push+Pull != Incremental_Movers in %s at %s.', tag, sid);
    assert(abs((SM.Push + SM.Pull) - SM.Incremental_Movers) < 1e-14, ...
        'Male Push+Pull != Incremental_Movers in %s at %s.', tag, sid);
    assert(abs((SA.Induced_Push_Cohort + SA.Induced_Pull_Cohort) - SA.Gross_Induced_Movers_Cohort) < 1e-14, ...
        'Aggregate Push+Pull != Gross_Induced_Movers in %s at %s.', tag, sid);

    assert(abs((SF.Net_Push + SF.Net_Pull) - SF.Delta_Mover_Share) < 1e-14 && ...
           abs((SM.Net_Push + SM.Net_Pull) - SM.Delta_Mover_Share) < 1e-14 && ...
           abs((SA.Net_Push_Wedge_Cohort + SA.Net_Pull_Wedge_Cohort) - SA.Delta_Mover_Share_Cohort) < 1e-14, ...
        'Net Push+Pull != Delta_Mover_Share in %s at %s.', tag, sid);

    exp_mass_F = 1 + (~strcmp(sid, 'Launch')) * cum_oe_F;
    exp_mass_M = 1 + (~strcmp(sid, 'Launch')) * cum_oe_M;
    exp_mass_A = 1 + (~strcmp(sid, 'Launch')) * cum_oe_A;
    assert(abs(sum(SF.Cohort_Flow_Dom_Pol(:)) - exp_mass_F) < 1e-13 && ...
           abs(sum(SM.Cohort_Flow_Dom_Pol(:)) - exp_mass_M) < 1e-13 && ...
           abs(sum(SA.Cohort_Flow_Dom_Pol(:)) - exp_mass_A) < 1e-13, ...
        'Domestic + cumulative OE boomerang cohort flow conservation violated in %s at %s.', tag, sid);
    assert(abs(sum(SF.Net_Inflow_Dom_Pol)) < 1e-14 && ...
           abs(sum(SM.Net_Inflow_Dom_Pol)) < 1e-14 && ...
           abs(sum(SA.Net_Inflow_Dom_Pol)) < 1e-14, ...
        'Regional net domestic inflows must sum to 0 in %s at %s.', tag, sid);

    if ~strcmp(sid, 'Launch')
        cum_oe_F = cum_oe_F + sum(SF.OE_Return_Flow_Reg_Pol);
        cum_oe_M = cum_oe_M + sum(SM.OE_Return_Flow_Reg_Pol);
        cum_oe_A = cum_oe_A + sum(SA.OE_Return_Flow_Reg_Pol);
    end

    % Population-weighted F+M aggregation consistency (< 1e-14)
    assert(abs((w_F * SF.Push + w_M * SM.Push) - SA.Induced_Push_Cohort) < 1e-14 && ...
           abs((w_F * SF.Pull + w_M * SM.Pull) - SA.Induced_Pull_Cohort) < 1e-14 && ...
           abs((w_F * SF.Gross_Mover_Share + w_M * SM.Gross_Mover_Share) - SA.Gross_Mover_Share_Cohort_Pol) < 1e-14 && ...
           abs((w_F * SF.Disruption_Cost_Pop_CE_Pct + w_M * SM.Disruption_Cost_Pop_CE_Pct) - SA.Disruption_Cost_Pop_CE_Pct) < 1e-14 && ...
           abs((w_F * SF.Option_Value_Lift_Pop_CE_Pct + w_M * SM.Option_Value_Lift_Pop_CE_Pct) - SA.Option_Value_Lift_Pop_CE_Pct) < 1e-14 && ...
           abs((w_F * SF.Whanau_Buffer_Penalty_CE_Pct + w_M * SM.Whanau_Buffer_Penalty_CE_Pct) - SA.Whanau_Buffer_Penalty_CE_Pct) < 1e-14 && ...
           abs((w_F * SF.OE_Return_Pop_Flow + w_M * SM.OE_Return_Pop_Flow) - SA.OE_Return_Pop_Flow_Pol) < 1e-14, ...
        'Population-weighted F+M aggregation mismatch in %s at %s.', tag, sid);
end
end


function St = solve_real_stack_mig_state(P, G, jd_start)
Regions = P.Regions;
[V, Pol] = Solve_VFI_PhaseSplit(G.n_d, G.n_a, G.n_z, G.N_j, ...
    G.d_grid, G.a_grid, G.z_grid, G.pi_z, G.ReturnFn, P, G.DiscountFactorParamNames, G.vfoptions, Regions);
Cache = Precompute_HH_StationaryCache(Pol, G.n_d, G.n_a, G.n_z, G.N_j, ...
    G.d_grid, G.a_grid, G.pi_z, P, G.simoptions, Regions);

SD = struct();
jd = jd_start;
for it = 1:45
    [SD, MM] = PushForward_HH_Dist(SD, jd, Cache, Regions);
    [jd_new, IG] = Build_IntergenTransitionMatrix(SD, Pol, V, ...
        G.n_d, G.n_a, G.n_z, G.d_grid, G.a_grid, G.z_grid, G.pi_z, P, Regions);
    err = max(cellfun(@(r) sum(abs(jd_new.(['HH_', r])(:) - jd.(['HH_', r])(:))), Regions));
    jd  = jd_new;
    if err < 1e-12
        break;
    end
end
[SD, MM] = PushForward_HH_Dist(SD, jd, Cache, Regions);
P.Endog_HH_Pop_Shares_Vec = MM.HH_Pop_Shares(:)';
P.Pupil_Cohort_Mass_Vec   = MM.Pupil_Cohort_Mass_Vec;
IG.MigMass                = MM;

St = struct( ...
    'Params',         P, ...
    'V',              V, ...
    'Policy',         Pol, ...
    'StationaryDist', SD, ...
    'jequaloneDist',  jd, ...
    'IG_Diagnostics', IG, ...
    'MigMass',        MM, ...
    'n_a',            G.n_a, ...
    'n_z',            G.n_z, ...
    'd_grid',         G.d_grid, ...
    'a_grid',         G.a_grid, ...
    'z_grid',         G.z_grid);
end


function G = coarsen_compact_asset_rungs(G_in, P, n_a1_new)
G       = G_in;
Regions = P.Regions;
a1_new  = 20 * (linspace(0, 1, n_a1_new) .^ (5 / 2))';
for r = 1:numel(Regions)
    ht     = ['HH_', Regions{r}];
    na_old = G_in.n_a.(ht);
    ag_old = G_in.a_grid.(ht);
    rest_g = ag_old((na_old(1) + 1):end);
    G.n_a.(ht)    = [n_a1_new, na_old(2), na_old(3)];
    G.a_grid.(ht) = [a1_new; rest_g];
end
G.simoptions.a_grid = G.a_grid;
end


function jD = build_init_jdist_from_grids(G, Regions)
jD = struct();
for r = 1:numel(Regions)
    ht  = ['HH_', Regions{r}];
    na  = G.n_a.(ht);
    nz  = prod(G.n_z.(ht));
    jd0 = zeros([na, nz]);
    jd0(1, :, :, :) = 1 / prod([na(2:end), nz]);
    jD.(ht) = jd0;
end
end
