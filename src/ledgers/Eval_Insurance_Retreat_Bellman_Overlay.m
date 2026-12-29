function Ov = Eval_Insurance_Retreat_Bellman_Overlay( ...
    P0, Sol_B0_Canon, grid_mode, Spec, Hist, Spatial_Ledger, SL_Loc, Regs, pop_w, ...
    trig_idx, D_left, prob_w, p0_ss0, p_cap, eta_c, enable_tail, enable_tier3, max_ig_it)
%% WAVE H2-A: CLONE-ISOLATED ABSORBING HAZARD-ZONE (z_haz) BELLMAN & COLLATERAL LOCK-IN SOLVER
% File: src/ledgers/Eval_Insurance_Retreat_Bellman_Overlay.m
% Solves the 2.0x-Kronecker [n_a1, n_h, n_thetac, 2*n_z, J] Experience-Asset Bellman equilibrium
% under an exact block-diagonal spatial parcel partition:
%   - Protected Sanctuary Block (1 - alpha_parcel_r): Pi_safe = I_2 (0% absorption at all ages),
%     experiencing regional macro tail risk and shared municipal recovery rate surcharges.
%   - Exposed Hazard Sub-Cell Block (alpha_parcel_r): Absorbing Pi_Haz_2x2xR ([1-p_sub, p_sub; 0, 1]),
%     experiencing LVR collateral tightening, uninsured carry, and sparse block-diagonal exit haircuts.

N_reg   = numel(Regs);
nz_base = round(double(P0.n_z_pts));
dt_yrs  = double(P0.dt);
SG      = Spec.Slack;

Haz_Init = struct('Enable_Insurance_Retreat_Overlay', true, 'p_Retreat_Period_Reg', zeros(1, N_reg));
[G_Haz0, jDist_Haz0, P0_Haz, ~] = Build_Resilience_VFI_Grids5D(P0, grid_mode, Haz_Init);
P0_Haz.G_ece   = P0_Haz.G_ece_stage1;
P0_Haz.n_z_pts = 2 * nz_base;

q_reg_5 = cellfun(@(r) double(P0_Haz.Q_reg.(['HH_', r])), Regs);
pz0_7_c = cellfun(@(r) subsref_clean_pz(double(gather(G_Haz0.pi_z.(['HH_', r]))), nz_base), Regs, 'UniformOutput', false);

s_ss0_Rx5 = repmat(double(SG.S_SS0_Init_5(:)'), N_reg, 1);
Hz_Zero   = Compute_Insurance_Retreat_Spec_And_Markov( ...
    Spec, s_ss0_Rx5, s_ss0_Rx5, ones(N_reg, 1), prob_w', q_reg_5, double(SG.Phi5_S5_National_Grant_SS1), dt_yrs);

Sol_Haz_B0 = solve_hazard_retreat_bellman_local( ...
    G_Haz0, pz0_7_c, P0_Haz, jDist_Haz0, Regs, pop_w, D_left, zeros(1, N_reg), Hz_Zero, nz_base, max_ig_it);
G_Haz0.vfoptions.ReusePostParenting = extract_firm_cache_haz(Sol_Haz_B0.V, Sol_Haz_B0.Pol_Firm, Regs);

% Clean z_haz = 0 slice parity against canonical 1.0x Sol_B0_Canon (< 1e-13 BLAS DGEMM FMA parity):
v_b0_slice_diff = max(cellfun(@(r) max(reshape(abs( ...
    double(gather(Sol_Haz_B0.V.(['HH_', r])(:, :, :, 1:nz_base, :))) - ...
    double(gather(Sol_B0_Canon.V.(['HH_', r])))), [], 1)), Regs));

OB_Loc        = SL_Loc.OffBalanceSheet_Camouflage;
Cum_Rates_6x5 = OB_Loc.Cumulative_Rates_Surcharge_StandAlone_PctRegGDPYr_6x5;
r_mun_loc     = double(OB_Loc.Municipal_Real_Coupon_Rate);
ann_rec_loc   = double(OB_Loc.Municipal_Annuity_Factor);
life_yrs_loc  = double(G_Haz0.N_j.(['HH_', Regs{1}])) * dt_yrs;
ann_life_loc  = (1.0 - ((1.0 + r_mun_loc) ^ (-life_yrs_loc))) / max(1e-9, r_mun_loc);
omega_life    = min(1.0, ann_rec_loc / max(1e-9, ann_life_loc));
w_reg_0_row   = cellfun(@(r) double(P0_Haz.w_reg.(['HH_', r])), Regs);

phi_nat_val = double(SG.Phi5_S5_National_Grant_SS1);
phi_loc_val = double(SG.Phi5_S5_Local_StandAlone);

nT = numel(trig_idx);
Evt_ID_Col             = cell(nT, 1);
Ep_Reg_Col             = cell(nT, 1);
p_Ret_Ep_Cat3_Col      = zeros(nT, 1);
p_Ret_Ep_Loc_Col       = zeros(nT, 1);
dQ_Raw_Ep_Loc_Pct_Col  = zeros(nT, 1);
dQ_Net_Ep_Cat3_Pct_Col = zeros(nT, 1);
dQ_Net_Ep_Loc_Pct_Col  = zeros(nT, 1);
HazPop_Ep_Cat3_Pct_Col = zeros(nT, 1);
HazPop_Ep_Loc_Pct_Col  = zeros(nT, 1);
Lock_Ep_Cat3_Pct_Col   = zeros(nT, 1);
Lock_Ep_Loc_Pct_Col    = zeros(nT, 1);
HazMig_Ep_Cat3_Pct_Col = zeros(nT, 1);
HazMig_Ep_Loc_Pct_Col  = zeros(nT, 1);
Ep_CE_Cat3_Pct_Col     = zeros(nT, 1);
Ep_CE_LocRet_Pct_Col   = zeros(nT, 1);
Nat_CE_Cat3_Pct_Col    = zeros(nT, 1);
Nat_CE_LocRet_Pct_Col  = zeros(nT, 1);
State_Ratio_Col        = zeros(nT, 1);
Row_Err_Col            = zeros(nT, 1);
Abs_Z21_Col            = zeros(nT, 1);
Details_Cell           = cell(nT, 1);

for kt = 1:nT
    e     = trig_idx(kt);
    ep_r  = Spatial_Ledger.Epicentre_Region_Idx_6(e);
    w_ray = double(Hist.Shock_Mix_Weights_6x7(e, :));

    S_sub_nat  = reshape(Spatial_Ledger.S_SubCell_Post_6x5x5(e, :, :),            [N_reg, 5]);
    S_cmp_nat  = reshape(Spatial_Ledger.S_SubCell_Complement_Post_6x5x5(e, :, :), [N_reg, 5]);
    S_tsub_und = reshape(Spatial_Ledger.S_SubCell_Trough_6x5x5(e, :, :),          [N_reg, 5]);
    S_tcmp_und = reshape(Spatial_Ledger.S_SubCell_Complement_6x5x5(e, :, :),      [N_reg, 5]);
    alp_nat    = double(Spatial_Ledger.SubCell_Active_Share_6x5(e, :)');

    S_sub_loc = reshape(SL_Loc.S_SubCell_Post_6x5x5(e, :, :),            [N_reg, 5]);
    S_cmp_loc = reshape(SL_Loc.S_SubCell_Complement_Post_6x5x5(e, :, :), [N_reg, 5]);
    alp_loc   = double(SL_Loc.SubCell_Active_Share_6x5(e, :)');

    m_nat_col  = alp_nat .* eval_tail_mult_haz_batch(Spec, S_sub_nat, prob_w, enable_tier3) ...
               + (1.0 - alp_nat) .* eval_tail_mult_haz_batch(Spec, S_cmp_nat, prob_w, enable_tier3);
    m_loc_col  = alp_loc .* eval_tail_mult_haz_batch(Spec, S_sub_loc, prob_w, enable_tier3) ...
               + (1.0 - alp_loc) .* eval_tail_mult_haz_batch(Spec, S_cmp_loc, prob_w, enable_tier3);

    p_pin_5    = (min(p_cap, p0_ss0 * m_nat_col') * double(enable_tail));
    p_locfis_5 = (min(p_cap, p0_ss0 * m_loc_col') * double(enable_tail));

    surch_row  = omega_life * (double(Cum_Rates_6x5(e, :)) / 100.0) .* w_reg_0_row * double(enable_tail);
    P_Loc_Haz  = P0_Haz;
    for r = 1:N_reg
        hk = ['HH_', Regs{r}];
        P_Loc_Haz.ebar_energy.(hk) = double(P0_Haz.ebar_energy.(hk)) + surch_row(r);
    end

    % Stock-aware, restock-blind private underwriting: evaluate at realized event-trough slack
    % (S_Pre - S_Drawdown before ex-post S_Rebuilt(Phi_5)) for both Cat-3 Buyout and Local_StandAlone:
    Hz_Cat3 = Compute_Insurance_Retreat_Spec_And_Markov( ...
        Spec, S_tsub_und, S_tcmp_und, alp_nat, w_ray, q_reg_5, phi_nat_val, dt_yrs);
    Hz_Loc  = Compute_Insurance_Retreat_Spec_And_Markov( ...
        Spec, S_tsub_und, S_tcmp_und, alp_nat, w_ray, q_reg_5, phi_loc_val, dt_yrs);

    Sol_Cat3 = solve_hazard_retreat_bellman_local( ...
        G_Haz0, pz0_7_c, P0_Haz,    Sol_Haz_B0.jDist, Regs, pop_w, D_left, p_pin_5,    Hz_Cat3, nz_base, max_ig_it);
    Sol_LocR = solve_hazard_retreat_bellman_local( ...
        G_Haz0, pz0_7_c, P_Loc_Haz, Sol_Haz_B0.jDist, Regs, pop_w, D_left, p_locfis_5, Hz_Loc,  nz_base, max_ig_it);

    ce_cat3_5 = 100.0 * (((Sol_Cat3.EV_Reg ./ Sol_Haz_B0.EV_Reg) .^ (1.0 / (1.0 - eta_c))) - 1.0);
    ce_locr_5 = 100.0 * (((Sol_LocR.EV_Reg ./ Sol_Haz_B0.EV_Reg) .^ (1.0 / (1.0 - eta_c))) - 1.0);

    Evt_ID_Col{kt}             = Hist.Event_IDs{e};
    Ep_Reg_Col{kt}             = Regs{ep_r};
    p_Ret_Ep_Cat3_Col(kt)      = Hz_Cat3.p_Retreat_SubCell_Annual_Reg(ep_r);
    p_Ret_Ep_Loc_Col(kt)       = Hz_Loc.p_Retreat_SubCell_Annual_Reg(ep_r);
    dQ_Raw_Ep_Loc_Pct_Col(kt)  = 100.0 * Hz_Loc.Raw_Collateral_Haircut_Reg(ep_r);
    dQ_Net_Ep_Cat3_Pct_Col(kt) = 100.0 * Hz_Cat3.Net_Collateral_Haircut_Reg(ep_r);
    dQ_Net_Ep_Loc_Pct_Col(kt)  = 100.0 * Hz_Loc.Net_Collateral_Haircut_Reg(ep_r);
    HazPop_Ep_Cat3_Pct_Col(kt) = Sol_Cat3.Haz_Zone_Pop_Pct_Reg(ep_r);
    HazPop_Ep_Loc_Pct_Col(kt)  = Sol_LocR.Haz_Zone_Pop_Pct_Reg(ep_r);
    Lock_Ep_Cat3_Pct_Col(kt)   = Sol_Cat3.Locked_In_Haz_Pct_Reg(ep_r);
    Lock_Ep_Loc_Pct_Col(kt)    = Sol_LocR.Locked_In_Haz_Pct_Reg(ep_r);
    HazMig_Ep_Cat3_Pct_Col(kt) = Sol_Cat3.Haz_OutMig_Pct_Reg(ep_r);
    HazMig_Ep_Loc_Pct_Col(kt)  = Sol_LocR.Haz_OutMig_Pct_Reg(ep_r);
    Ep_CE_Cat3_Pct_Col(kt)     = ce_cat3_5(ep_r);
    Ep_CE_LocRet_Pct_Col(kt)   = ce_locr_5(ep_r);
    Nat_CE_Cat3_Pct_Col(kt)    = sum(pop_w .* ce_cat3_5);
    Nat_CE_LocRet_Pct_Col(kt)  = sum(pop_w .* ce_locr_5);
    State_Ratio_Col(kt)        = double(Sol_LocR.States_Per_Region) / double(Sol_B0_Canon.States_Per_Region);
    Row_Err_Col(kt)            = max([Sol_Cat3.Markov_RowSum_MaxErr, Sol_LocR.Markov_RowSum_MaxErr]);
    Abs_Z21_Col(kt)            = max([Hz_Cat3.Pi_Haz_LowerLeft_MaxAbs, Hz_Loc.Pi_Haz_LowerLeft_MaxAbs]);

    Details_Cell{kt} = struct( ...
        'Event_ID',            Hist.Event_IDs{e}, ...
        'Epicentre_Region',    Regs{ep_r}, ...
        'Hz_Cat3_Buyout',      Hz_Cat3, ...
        'Hz_Local_StandAlone', Hz_Loc, ...
        'CE_Cat3_Buyout_5',    ce_cat3_5, ...
        'CE_Local_Retreat_5',  ce_locr_5, ...
        'Sol_Cat3_Summary',    rmfield(Sol_Cat3, {'V', 'Pol_Firm', 'StatD'}), ...
        'Sol_LocRet_Summary',  rmfield(Sol_LocR, {'V', 'Pol_Firm', 'StatD'}));
end

Table43C_Haz = table( ...
    Evt_ID_Col, Ep_Reg_Col, ...
    p_Ret_Ep_Cat3_Col, p_Ret_Ep_Loc_Col, ...
    dQ_Raw_Ep_Loc_Pct_Col, dQ_Net_Ep_Cat3_Pct_Col, dQ_Net_Ep_Loc_Pct_Col, ...
    HazPop_Ep_Cat3_Pct_Col, HazPop_Ep_Loc_Pct_Col, ...
    Lock_Ep_Cat3_Pct_Col, Lock_Ep_Loc_Pct_Col, ...
    HazMig_Ep_Cat3_Pct_Col, HazMig_Ep_Loc_Pct_Col, ...
    Ep_CE_Cat3_Pct_Col, Ep_CE_LocRet_Pct_Col, ...
    Nat_CE_Cat3_Pct_Col, Nat_CE_LocRet_Pct_Col, ...
    State_Ratio_Col, Row_Err_Col, Abs_Z21_Col, ...
    'VariableNames', { ...
    'Event_ID', 'Epicentre_Region_ID', ...
    'p_Retreat_Ann_Cat3', 'p_Retreat_Ann_LocalStandAlone', ...
    'Raw_Haircut_Epicentre_Pct', 'Net_Haircut_Cat3_Pct', 'Net_Haircut_LocalStandAlone_Pct', ...
    'HazZone_PopShare_Cat3_Pct', 'HazZone_PopShare_LocalStandAlone_Pct', ...
    'Collateral_Locked_Cat3_Pct', 'Collateral_Locked_LocalStandAlone_Pct', ...
    'HazZone_OutMig_Cat3_Pct', 'HazZone_OutMig_LocalStandAlone_Pct', ...
    'Epicentre_CE_Cat3_Buyout_Pct', 'Epicentre_CE_LocalRetreat_Pct', ...
    'National_CE_Cat3_Buyout_Pct', 'National_CE_LocalRetreat_Pct', ...
    'Kronecker_State_Ratio_vs_4D', 'Markov_RowSum_MaxErr', 'Pi_Haz_LowerLeft_MaxAbs'});

Ov = struct( ...
    'Zero_ULP_B0_CleanSlice_MaxDiff', v_b0_slice_diff, ...
    'B0_HazZone_Pop_MaxPct',          max(Sol_Haz_B0.Haz_Zone_Pop_Pct_Reg), ...
    'B0_MigrationMatrix',             Sol_Haz_B0.MigrationMatrix, ...
    'Kronecker_State_Ratio_vs_Canon', mean(State_Ratio_Col), ...
    'Max_Markov_RowSum_Err',          max(Row_Err_Col), ...
    'Max_Pi_Haz_LowerLeft_Abs',       max(Abs_Z21_Col), ...
    'Epistemic_Content',              struct( ...
        'Primary_Band',         'E2_Calibrated_Structural', ...
        'Badge_Short',          '[E2 Calibrated Structural: Parcel-Partitioned Absorbing z_haz & Haircut]', ...
        'E1_Solid_Scope',       'Block-diagonal safe-parcel immunity, Markov row-sum conservation, absorbing lower-left zero, and UN SNA stock-flow separation', ...
        'E2_Sensible_Scope',    'Sub-cell insurer-retreat threshold, parcel hazard footprint, collateral haircut priors, LVR lock-in, and buyout cost-sharing', ...
        'E3_Exploratory_Scope', 'Forward chokepoint stress ray when included in triggered event set'), ...
    'Event_Details',                  {Details_Cell}, ...
    'Table43C_Insurance_Retreat',     Table43C_Haz);
end

function pz = subsref_clean_pz(pz_full, nz0)
pz = pz_full(1:nz0, 1:nz0);
end

%% ========================================================================
%  2.0x-KRONECKER BLOCK-DIAGONAL BELLMAN (PROTECTED SANCTUARY + SUB-CELL)
%% ========================================================================
function Sol = solve_hazard_retreat_bellman_local( ...
    G_haz, pz0_7_c, P_in, jDist_start, Regs, pop_w, D_left, p_tail_reg, Hz, nz_base, max_ig_it)

N_reg    = numel(Regs);
P_solve  = P_in;
pi_z_sub = G_haz.pi_z;
pi_z_saf = G_haz.pi_z;
pi_z_ig  = G_haz.pi_z;
row_err  = Hz.Pi_Haz_RowSum_MaxErr;
alp_row  = min(1.0, max(0.0, double(Hz.SubCell_Active_Footprint_Reg(:)')));
has_ret  = (double(Hz.p_Retreat_Period_Reg(:)') > 0.0) & (alp_row > 0.0);

for r = 1:N_reg
    hk  = ['HH_', Regs{r}];
    pz0 = pz0_7_c{r};
    pr  = double(p_tail_reg(r));
    if pr == 0.0
        pz_prod = pz0;
    else
        pz_prod = (1.0 - pr) * pz0 + pr * D_left;
    end
    P2_abs        = Hz.Pi_Haz_2x2xR(:, :, r);
    pzk_sub       = kron(P2_abs, pz_prod);
    pzk_saf       = kron(eye(2), pz_prod);
    pi_z_sub.(hk) = pzk_sub;
    pi_z_saf.(hk) = pzk_saf;
    pi_z_ig.(hk)  = kron([1.0, 0.0; 1.0, 0.0], pz_prod);
    row_err       = max([row_err, max(abs(sum(pzk_sub, 2) - 1.0)), max(abs(sum(pzk_saf, 2) - 1.0))]);

    P_solve.mu_maint_haz_add.(hk) = double(Hz.mu_maint_haz_add_Reg(r));
    P_solve.chi_bar_haz_mult.(hk) = double(Hz.chi_bar_haz_mult_Reg(r));
    P_solve.ebar_haz_add.(hk)     = double(Hz.ebar_haz_add_Reg(r));
end

% 1. Solve protected-sanctuary Bellman (Pi_safe = I_2 -> 0% absorption into z_haz = 1 at all ages):
[V_saf, Pol_saf] = Solve_VFI_PhaseSplit(G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.N_j, ...
    G_haz.d_grid, G_haz.a_grid, G_haz.z_grid, pi_z_saf, G_haz.ReturnFn, P_solve, ...
    G_haz.DiscountFactorParamNames, G_haz.vfoptions, Regs);

sim_o        = G_haz.simoptions;
sim_o.d_grid = G_haz.d_grid;
sim_o.a_grid = G_haz.a_grid;
Cache_saf = Precompute_HH_StationaryCache(Pol_saf, G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.N_j, ...
    G_haz.d_grid, G_haz.a_grid, pi_z_saf, P_solve, sim_o, Regs);

% 2. For regions with active sub-cell retreat, solve exposed-parcel Bellman (Pi_Haz_2x2xR):
V_sub     = V_saf;
Pol_sub   = Pol_saf;
Cache_sub = Cache_saf;
if any(has_ret)
    Regs_act = Regs(has_ret);
    [V_act, Pol_act] = Solve_VFI_PhaseSplit(G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.N_j, ...
        G_haz.d_grid, G_haz.a_grid, G_haz.z_grid, pi_z_sub, G_haz.ReturnFn, P_solve, ...
        G_haz.DiscountFactorParamNames, G_haz.vfoptions, Regs_act);
    Cache_act = Precompute_HH_StationaryCache(Pol_act, G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.N_j, ...
        G_haz.d_grid, G_haz.a_grid, pi_z_sub, P_solve, sim_o, Regs_act);
    for ka = 1:numel(Regs_act)
        hk_a = ['HH_', Regs_act{ka}];
        V_sub.(hk_a)     = V_act.(hk_a);
        Pol_sub.(hk_a)   = Pol_act.(hk_a);
        Cache_sub.(hk_a) = Cache_act.(hk_a);
    end
end

% Block-diagonal parcel-weighted value function V_mix = (1 - alpha_r) V_safe + alpha_r V_sub:
V_mix = V_saf;
for r = 1:N_reg
    if has_ret(r)
        hk = ['HH_', Regs{r}];
        V_mix.(hk) = (1.0 - alp_row(r)) * V_saf.(hk) + alp_row(r) * V_sub.(hk);
    end
end

hk1    = ['HH_', Regs{1}];
na_vec = G_haz.n_a.(hk1);
na1    = na_vec(1);
nh     = na_vec(2);
nth    = na_vec(3);
nz_tot = 2 * nz_base;
J_age  = round(double(G_haz.N_j.(hk1)));
a_vals = double(gather(G_haz.a_grid.(hk1)(1:na1)));

jD        = jDist_start;
StatD_saf = struct();
StatD_sub = struct();
StatD     = struct();

for it = 1:max_ig_it
    [jD_saf_in, jD_sub_in] = split_block_jdist_haz(jD, Regs, nz_base, alp_row, has_ret);
    StatD_saf = PushForward_HH_Dist(StatD_saf, jD_saf_in, Cache_saf, Regs);
    StatD     = StatD_saf;
    if any(has_ret)
        Regs_act  = Regs(has_ret);
        StatD_sub = PushForward_HH_Dist(StatD_sub, jD_sub_in, Cache_sub, Regs_act);
        for r = 1:N_reg
            if has_ret(r)
                hk = ['HH_', Regs{r}];
                StatD.(hk) = (1.0 - alp_row(r)) * StatD_saf.(hk) + alp_row(r) * StatD_sub.(hk);
            end
        end
    end

    [jD_base, IG_Diag] = Build_IntergenTransitionMatrix(StatD, Pol_saf, V_mix, ...
        G_haz.n_d, G_haz.n_a, G_haz.n_z, G_haz.d_grid, G_haz.a_grid, G_haz.z_grid, pi_z_ig, P_solve, Regs);

    [jD_new, Pi_mig_eff, haz_outmig_5, haz_pop_pct_5, lock_haz_pct5, mig_r_err] = ...
        apply_exit_haircut_and_lockin_vec(StatD, jD_base, IG_Diag, Regs, pop_w, a_vals, na1, nh, nth, nz_base, J_age, Hz);
    row_err = max(row_err, mig_r_err);

    err = max(cellfun(@(r) max(abs(double(gather(jD_new.(['HH_', r])(:))) - double(gather(jD.(['HH_', r])(:))))), Regs));
    jD  = jD_new;
    if err < 1e-6
        break;
    end
end

[jD_saf_in, jD_sub_in] = split_block_jdist_haz(jD, Regs, nz_base, alp_row, has_ret);
StatD_saf = PushForward_HH_Dist(StatD_saf, jD_saf_in, Cache_saf, Regs);
StatD     = StatD_saf;
if any(has_ret)
    Regs_act  = Regs(has_ret);
    StatD_sub = PushForward_HH_Dist(StatD_sub, jD_sub_in, Cache_sub, Regs_act);
    for r = 1:N_reg
        if has_ret(r)
            hk = ['HH_', Regs{r}];
            StatD.(hk) = (1.0 - alp_row(r)) * StatD_saf.(hk) + alp_row(r) * StatD_sub.(hk);
        end
    end
end
[~, Pi_mig_eff, haz_outmig_5, haz_pop_pct_5, lock_haz_pct5, mig_r_err] = ...
    apply_exit_haircut_and_lockin_vec(StatD, jD, IG_Diag, Regs, pop_w, a_vals, na1, nh, nth, nz_base, J_age, Hz);
row_err = max(row_err, mig_r_err);

V1_saf_5d = stack_reg_v1_tensors(V_saf,      Regs, na1, nh, nth, nz_tot);
V1_sub_5d = stack_reg_v1_tensors(V_sub,      Regs, na1, nh, nth, nz_tot);
jD_saf_5d = stack_reg_4d_tensors(jD_saf_in,  Regs, na1, nh, nth, nz_tot);
jD_sub_5d = stack_reg_4d_tensors(jD_sub_in,  Regs, na1, nh, nth, nz_tot);

ev_saf = sum(reshape(V1_saf_5d, [], N_reg) .* reshape(jD_saf_5d, [], N_reg), 1) ./ max(1e-12, sum(reshape(jD_saf_5d, [], N_reg), 1));
ev_sub = sum(reshape(V1_sub_5d, [], N_reg) .* reshape(jD_sub_5d, [], N_reg), 1) ./ max(1e-12, sum(reshape(jD_sub_5d, [], N_reg), 1));
ev_reg = (1.0 - alp_row) .* ev_saf + alp_row .* ev_sub;

SD_6d      = stack_reg_5d_tensors(StatD, Regs, na1, nh, nth, nz_tot, J_age);
Marg_a_all = reshape(sum(reshape(SD_6d, [na1, nh * nth * nz_tot * J_age, N_reg]), 2), [na1, N_reg]);
mean_a_reg = (a_vals(:)' * Marg_a_all) ./ max(1e-12, sum(Marg_a_all, 1));

states_per_age = na1 * nh * nth * nz_tot;
states_per_reg = states_per_age * J_age;

Pol_Firm = struct();
for r_f = 1:N_reg
    fk = ['Firm_', Regs{r_f}];
    if isfield(Pol_saf, fk), Pol_Firm.(fk) = Pol_saf.(fk); end
end
Sol = struct( ...
    'V',                     V_mix, ...
    'Pol_Firm',              Pol_Firm, ...
    'StatD',                 StatD, ...
    'jDist',                 jD, ...
    'EV_Reg',                ev_reg, ...
    'Mean_Assets_Reg',       mean_a_reg, ...
    'Haz_Zone_Pop_Pct_Reg',  haz_pop_pct_5, ...
    'Locked_In_Haz_Pct_Reg', lock_haz_pct5, ...
    'Haz_OutMig_Pct_Reg',    haz_outmig_5, ...
    'MigrationMatrix',       Pi_mig_eff, ...
    'Markov_RowSum_MaxErr',  row_err, ...
    'States_Per_Age',        states_per_age, ...
    'States_Per_Region',     states_per_reg);
end

function [jD_saf, jD_sub] = split_block_jdist_haz(jD_in, Regs, nz0, alp_row, has_ret)
% Route 100% of z_haz = 0 clean newborn slice into jD_saf (0% in z_haz = 1),
% while concentrating inherited un-cleared z_haz = 1 parcels strictly inside the alpha_r sub-cell block.
jD_saf = jD_in;
jD_sub = jD_in;
for r = 1:numel(Regs)
    hk   = ['HH_', Regs{r}];
    jd_r = double(gather(jD_in.(hk)));
    c_sl = jd_r(:, :, :, 1:nz0);
    h_sl = jd_r(:, :, :, (nz0 + 1):(2 * nz0));
    z_sl = zeros(size(c_sl));

    c_sum   = max(1e-15, sum(c_sl(:)));
    c_clean = c_sl / c_sum;
    jD_saf.(hk) = cat(4, c_clean, z_sl);

    if has_ret(r) && alp_row(r) > 0.0
        sh_h1_tot = min(alp_row(r), sum(h_sl(:)));
        sh_h1_sub = min(1.0, sh_h1_tot / alp_row(r));
        h_sum     = sum(h_sl(:));
        if h_sum > 1e-15
            h_norm = h_sl / h_sum;
        else
            h_norm = c_clean;
        end
        sub_4d      = cat(4, (1.0 - sh_h1_sub) * c_clean, sh_h1_sub * h_norm);
        jD_sub.(hk) = sub_4d / max(1e-15, sum(sub_4d(:)));
    else
        jD_sub.(hk) = jD_saf.(hk);
    end
end
end

function [jD_out, Pi_mig_eff, haz_outmig_pct_5, haz_pop_pct_5, lock_cond_pct_5, mig_row_err] = ...
    apply_exit_haircut_and_lockin_vec(StatD, jD_base, IG_Diag, Regs, pop_w, a_vals, na1, nh, nth, nz0, J_age, Hz)

N_reg  = numel(Regs);
nz_tot = 2 * nz0;
if isfield(IG_Diag, 'MigrationMatrix_5x6')
    Pi_mig0 = double(IG_Diag.MigrationMatrix_5x6);
elseif isfield(IG_Diag, 'MigrationMatrix_4x5')
    Pi_mig0 = double(IG_Diag.MigrationMatrix_4x5);
else
    Pi_mig0 = [eye(N_reg), zeros(N_reg, 1)];
end

SD_6d    = stack_reg_5d_tensors(StatD, Regs, na1, nh, nth, nz_tot, J_age);
SD_h1_6d = SD_6d(:, :, :, (nz0 + 1):nz_tot, :, :);

tot_m_row = max(1e-15, sum(reshape(SD_6d,    [], N_reg), 1));
haz_m_row = sum(reshape(SD_h1_6d, [], N_reg), 1);
alp_cap_r = min(1.0, max(0.0, double(Hz.SubCell_Active_Footprint_Reg(:)')));
s_haz_row = min(alp_cap_r, max(0.0, haz_m_row ./ tot_m_row));

% Deposit-anchored negative-equity lock-in intensity across [na1 x N_reg] (zero loops):
Marg_a_h1  = reshape(sum(reshape(SD_h1_6d, [na1, nh * nth * nz0 * J_age, N_reg]), 2), [na1, N_reg]);
dA_row     = max(0.0, double(Hz.Exit_Equity_Haircut_Stock_Reg(:)'));
dep_row    = max(1e-12, double(Hz.LVR_Deposit_Buffer_Stock_Reg(:)'));
a_col      = a_vals(:);
Lock_grid  = min(1.0, dA_row ./ max(dep_row, a_col));
m_has_haz  = double(haz_m_row > 1e-15);
s_lock_row = m_has_haz .* (sum(Marg_a_h1 .* Lock_grid, 1) ./ max(1e-15, haz_m_row));

% Vectorized Gumbel migration row attenuation across all [N_reg x (N_reg + 1)] cells:
lam_col    = double(Hz.LockIn_Mobility_Penalty) * (s_lock_row(:));
att_col    = exp(-lam_col);
eye_ext    = [eye(N_reg), zeros(N_reg, 1)];
Pi_mig_haz = Pi_mig0 .* ((1.0 - eye_ext) .* att_col + eye_ext);
Pi_mig_haz = Pi_mig_haz ./ max(1e-15, sum(Pi_mig_haz, 2));

sh_col     = s_haz_row(:);
Pi_mig_eff = (1.0 - sh_col) .* Pi_mig0 + sh_col .* Pi_mig_haz;
Pi_mig_eff = Pi_mig_eff ./ max(1e-15, sum(Pi_mig_eff, 2));

haz_outmig_pct_5 = 100.0 * (1.0 - diag(Pi_mig_haz(:, 1:N_reg))');
haz_pop_pct_5    = 100.0 * s_haz_row;
lock_cond_pct_5  = 100.0 * s_lock_row;
mig_row_err      = max(max(abs(sum(Pi_mig_eff, 2) - 1.0)), max(abs(sum(Pi_mig_haz, 2) - 1.0)));

if all(sh_col == 0.0)
    jD_out = jD_base;
    return;
end

% Exact origin-lump weights matching Build_IntergenTransitionMatrix (zero double-mixing of jD_base):
w_lump = ones(N_reg, 1);
if N_reg == 5
    Topo_l = Resolve_Region_Topology(struct('Regions', {Regs}, 'Pop_Shares', pop_w(:)'));
    irn    = Topo_l.Idx_Rural_North;
    irs    = Topo_l.Idx_Rural_South;
    w_rsum = max(1e-15, pop_w(irn) + pop_w(irs));
    w_lump(irn) = pop_w(irn) / w_rsum;
    w_lump(irs) = pop_w(irs) / w_rsum;
end

Pi_dom0   = Pi_mig0(:, 1:N_reg)    ./ max(1e-15, sum(Pi_mig0(:, 1:N_reg), 2));
Pi_dom_h1 = Pi_mig_haz(:, 1:N_reg) ./ max(1e-15, sum(Pi_mig_haz(:, 1:N_reg), 2));

theta_cl = double(Hz.Cat3_Exit_Clearance_Share);
I_reg    = eye(N_reg);
In_c_OD  = (w_lump .* (1.0 - sh_col)) .* Pi_dom0;
In_h_OD  = (w_lump .* sh_col)         .* Pi_dom_h1;
In_tot_r = max(1e-15, sum(In_c_OD + In_h_OD, 1));

sh_c_row = sum(In_c_OD, 1) ./ In_tot_r;
W_hair   = (In_h_OD .* ((1.0 - I_reg) + theta_cl * I_reg)) ./ In_tot_r;
sh_h1_r  = ((diag(In_h_OD)') * (1.0 - theta_cl)) ./ In_tot_r;

jD_5d    = stack_reg_4d_tensors(jD_base, Regs, na1, nh, nth, nz_tot);
K_sub    = nh * nth * nz0;
Clean_3d = reshape(jD_5d(:, :, :, 1:nz0, :), [na1, K_sub, N_reg]);
Clean_3d = Clean_3d ./ max(1e-15, sum(sum(Clean_3d, 1), 2));

Out_c_3d = apply_exit_haircut_batch_sparse(Clean_3d, a_col, dA_row, sh_c_row, W_hair);
Out_h_3d = Clean_3d .* reshape(sh_h1_r, [1, 1, N_reg]);

Out_5d   = cat(4, reshape(Out_c_3d, [na1, nh, nth, nz0, N_reg]), ...
                  reshape(Out_h_3d, [na1, nh, nth, nz0, N_reg]));
norm_5d  = reshape(max(1e-15, sum(reshape(Out_5d, [], N_reg), 1)), [1, 1, 1, 1, N_reg]);
Out_5d   = Out_5d ./ norm_5d;

jD_out = jD_base;
for r_d = 1:N_reg
    jD_out.(['HH_', Regs{r_d}]) = Out_5d(:, :, :, :, r_d);
end
end

function Out_c_3d = apply_exit_haircut_batch_sparse(Clean_3d, a_col, dA_row, sh_c_row, W_hair)
[na, K_sub, N_reg] = size(Clean_3d);

A_post  = min(a_col(na), max(a_col(1), a_col - dA_row));
Idx_f   = interp1(a_col, (1:na)', A_post, 'linear', 1.0);
B_lo    = min(na - 1, max(1, floor(Idx_f)));
B_hi    = B_lo + 1;
W_hi    = min(1.0, max(0.0, (A_post - a_col(B_lo)) ./ max(1e-12, a_col(B_hi) - a_col(B_lo))));
W_lo    = 1.0 - W_hi;

Src_mat = (1:na)' * ones(1, N_reg);
Reg_mat = ones(na, 1) * (1:N_reg);
lin_lo  = B_lo + (Src_mat - 1) * na;
lin_hi  = B_hi + (Src_mat - 1) * na;

T_orig_flat = accumarray([lin_lo(:), Reg_mat(:); lin_hi(:), Reg_mat(:)], ...
                         [W_lo(:);   W_hi(:)], [na * na, N_reg]);

I_flat      = reshape(eye(na), [na * na, 1]);
T_dest_flat = I_flat * sh_c_row + T_orig_flat * W_hair;

[r_sub, c_sub] = ndgrid(1:na, 1:na);
off_row        = (0:(N_reg - 1)) * na;
R_idx          = reshape(r_sub(:), [na * na, 1]) + off_row;
C_idx          = reshape(c_sub(:), [na * na, 1]) + off_row;
T_blk          = sparse(R_idx(:), C_idx(:), T_dest_flat(:), na * N_reg, na * N_reg);

Clean_stack = reshape(permute(Clean_3d, [1, 3, 2]), [na * N_reg, K_sub]);
Out_stack   = full(T_blk * Clean_stack);
Out_c_3d    = permute(reshape(Out_stack, [na, N_reg, K_sub]), [1, 3, 2]);
end

function T_6d = stack_reg_5d_tensors(S_struct, Regs, d1, d2, d3, d4, d5)
N_reg = numel(Regs);
c_row = cellfun(@(r) reshape(double(gather(S_struct.(['HH_', r]))), [d1, d2, d3, d4, d5]), ...
    Regs, 'UniformOutput', false);
T_6d  = cell2mat(reshape(c_row, [1, 1, 1, 1, 1, N_reg]));
end

function FC = extract_firm_cache_haz(V_in, Pol_f_in, Regs)
Vf = struct();
for r = 1:numel(Regs)
    fk = ['Firm_', Regs{r}];
    if isfield(V_in, fk), Vf.(fk) = V_in.(fk); end
end
FC = struct('V', Vf, 'Policy', Pol_f_in);
end

function T_5d = stack_reg_v1_tensors(V_struct, Regs, d1, d2, d3, d4)
N_reg = numel(Regs);
T_5d  = zeros(d1, d2, d3, d4, N_reg);
for r = 1:N_reg
    T_5d(:, :, :, :, r) = reshape(double(gather(V_struct.(['HH_', Regs{r}])(:, :, :, :, 1))), [d1, d2, d3, d4]);
end
end

function T_5d = stack_reg_4d_tensors(S_struct, Regs, d1, d2, d3, d4)
N_reg = numel(Regs);
c_row = cellfun(@(r) reshape(double(gather(S_struct.(['HH_', r]))), [d1, d2, d3, d4]), ...
    Regs, 'UniformOutput', false);
T_5d  = cell2mat(reshape(c_row, [1, 1, 1, 1, N_reg]));
end

function mult_col = eval_tail_mult_haz_batch(Spec, S_mat_Rx5, prob_w, tier3_on)
SG    = Spec.Slack;
P7    = Spec.Shocks;
gam_5 = double(SG.Gamma_Gate_5(:));
eps_5 = double(SG.Eps_Pole_5(:));
idx_p = P7.Primary_Slack_Anchor_Idx_7(:);
idx_q = P7.Secondary_Slack_Anchor_Idx_7(:);
w_pri = gam_5(idx_p) ./ max(1e-12, gam_5(idx_p) + gam_5(idx_q));

M_Rx5 = double(Spec.Eval_Gate_Fn(S_mat_Rx5));
w_row = w_pri';
G_Rx7 = (M_Rx5(:, idx_p) .^ w_row) .* (M_Rx5(:, idx_q) .^ (1.0 - w_row));

if ~tier3_on
    mult_col = G_Rx7 * prob_w;
    return;
end

N_r      = size(S_mat_Rx5, 1);
s_ref_r  = double(SG.S_Ref_Norm_5(:)');
S_cur    = min(1.0, max(0.0, double(S_mat_Rx5)));
U_rat    = (1.0 - S_cur) ./ max(1e-6, 1.0 - s_ref_r);
U_gov    = U_rat(:, idx_p) .* w_row + U_rat(:, idx_q) .* (1.0 - w_row);
sr_cap   = 1.0 - min(eps_5);
den_ss0  = max(1e-12, prob_w' * Spec.Resolvent_SS0_7x7 * ones(7, 1));
I_7      = eye(7);
o_7      = ones(7, 1);
mult_col = zeros(N_r, 1);

for r = 1:N_r
    ug  = U_gov(r, :)';
    Gam = Spec.Gamma0_7x7 .* sqrt(ug * ug');
    sr  = max(abs(eig(Gam)));
    if sr > sr_cap
        Gam = Gam * (sr_cap / sr);
    end
    Res         = (I_7 - Gam) \ I_7;
    mult_col(r) = (prob_w' * ((G_Rx7(r, :)' .* Res) * o_7)) / den_ss0;
end
end
