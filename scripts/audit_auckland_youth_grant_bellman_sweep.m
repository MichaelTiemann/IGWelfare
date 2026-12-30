function Out = audit_auckland_youth_grant_bellman_sweep(Opts)
%% SUB-WAVE 2: EXACT 5D BELLMAN 2D SWEEP OVER (YouthGrant E x Q_Auckland)
% File: scripts/audit_auckland_youth_grant_bellman_sweep.m
% Hermetic, read-only diagnostic evaluating Age-20 Youth Capital Grant (E)
% necessity, marginal CE% ROI, Wedge-2 cross-partials d^2 CE / (dE d(-Q_Akl)),
% 20% LVR deposit clearance, Gate-4 Abroad retention, i_c = 0 corner buffering,
% and entrepreneurial z_h seed-equity accumulation across NZ_Dunedin1972 and NZ_GUiNZ2009.
% Zero writes to output/ or tests/output/; zero mutation of caller files.

if nargin < 1 || isempty(Opts)
    Opts = struct();
end

here_dir = fileparts(mfilename('fullpath'));
root_dir = fileparts(here_dir);
addpath(fullfile(root_dir, 'src', 'config'));

profiles     = get_cell_opt(Opts, 'Profiles', {'NZ_Dunedin1972', 'NZ_GUiNZ2009'});
dt_vfi       = get_num_opt(Opts, 'dt', 5);
nz_vfi       = round(get_num_opt(Opts, 'n_z_pts', 3));
grid_mode    = get_str_opt(Opts, 'Grid_Mode', 'fast61'); % 61-pt asset grid + [5,5] skill grid
max_ig_iter  = round(get_num_opt(Opts, 'MaxIGIter', 30));
iso_akl_only = get_bool_opt(Opts, 'Isolate_Auckland_Q', true);
do_canon_chk = get_bool_opt(Opts, 'Check_Canonical_Point', true);

[~, ~] = Ensure_Workbench_Initialized(struct(), struct());
enable_vfi_cpu_accel();

Out = struct();
Out.Meta = struct('dt_vfi', dt_vfi, 'n_z_pts', nz_vfi, 'Grid_Mode', grid_mode, ...
    'Isolate_Auckland_Q', iso_akl_only);
Out.Profiles = struct();

for p_idx = 1:numel(profiles)
    prof_id = char(profiles{p_idx});
    t_prof  = tic;

    % 1. Exact dt = 3 dynamic GE housing capitalization anchors (~34 ms):
    P_ge3 = Ensure_Workbench_Initialized(struct( ...
        'Profile_ID', prof_id, 'Profile_Name', prof_id, 'Spatial_Mode', '4reg', 'dt', 3), ...
        struct('ForceConfigure', true));
    RPS_3 = Default_Reform_Phase_Specs(P_ge3, true);
    EndSp = struct('SS1', RPS_3(1), 'SS2', RPS_3(2));
    [sp_planB, ~] = Build_Spatial_GE_SpecPath(P_ge3, EndSp, ...
        struct('LaunchPlan', 'B', 'SS2_Launch_Yr', 20.0, 'Horizon_Yrs', 60.0));
    GE_MIT = Solve_Spatial_GE_Transition(P_ge3, sp_planB, struct('Anticipate_SS2', false));
    GE_Pre = Solve_Spatial_GE_Transition(P_ge3, sp_planB, struct('Anticipate_SS2', true));

    % 2. Initialize 5D Bellman workbench for this profile:
    [P_raw, Regs, pop_sh] = Ensure_Workbench_Initialized(struct( ...
        'Profile_ID', prof_id, 'Profile_Name', prof_id, 'Spatial_Mode', '4reg', ...
        'dt', dt_vfi, 'n_z_pts', nz_vfi), struct('ForceConfigure', true));
    pop_w   = pop_sh(:)';
    pop_w   = pop_w / sum(pop_w);
    idx_akl = P_raw.Primate_Region_Idx;
    reg_akl = Regs{idx_akl};
    hk_akl  = ['HH_', reg_akl];

    [G5, jDist_Init, P0] = build_bellman_sweep_grids(P_raw, grid_mode);
    P0.G_ece = P0.G_ece_stage1;

    yg_sched = double(P0.YouthGrant_sched(:)');
    yg_ref   = yg_sched(2);
    yg_ss2   = yg_sched(min(3, numel(yg_sched)));
    if isfield(Opts, 'E_grid') && ~isempty(Opts.E_grid)
        E_grid = double(Opts.E_grid(:)');
    else
        E_cand = [0.000, yg_sched(1), 0.50 * yg_ref, 0.75 * yg_ref, 0.85 * yg_ref, ...
                  0.95 * yg_ref, yg_ref, yg_ss2, 1.50 * yg_ss2, max(0.080, 2.00 * yg_ss2)];
        E_grid = unique(round(E_cand, 6));
    end

    q_mit_reg = GE_MIT.Q_mult_TxN(1, :);
    q_pre_reg = GE_Pre.Q_mult_TxN(1, :);
    q_ss1_ge  = GE_MIT.Q_stat_TxN(end, :);
    q_ss1_par = double(P_ge3.Q_mult_SS1(:)');
    q_ss2_par = double(P_ge3.Q_mult_SS2(:)');

    Q_Labels = {'SS0_Base', 'Day0_MIT', 'Day0_PreAnn', 'SS1_Cool', 'SS2_Cool'};
    Q_Reg_Mat = [ ...
        ones(1, numel(Regs)); ...
        q_mit_reg; ...
        q_pre_reg; ...
        q_ss1_par; ...
        q_ss2_par];
    if iso_akl_only
        Q_Use_Mat = ones(size(Q_Reg_Mat));
        Q_Use_Mat(:, idx_akl) = Q_Reg_Mat(:, idx_akl);
    else
        Q_Use_Mat = Q_Reg_Mat;
    end
    Q_Akl_Mult = Q_Use_Mat(:, idx_akl)';
    Q0_akl     = double(P0.Q_reg_base.(hk_akl));

    N_E = numel(E_grid);
    N_Q = numel(Q_Akl_Mult);

    nd_hh  = G5.n_d.(hk_akl);
    na_hh  = G5.n_a.(hk_akl);
    n_a1   = na_hh(1);
    n_h    = na_hh(2);
    n_th   = na_hh(3);
    n_z1   = prod(G5.n_z.(hk_akl));
    J      = P0.J;

    a_all  = double(gather(G5.a_grid.(hk_akl)));
    a_vec  = a_all(1:n_a1);
    h_vec  = a_all(n_a1 + 1 : n_a1 + n_h);
    d_all  = double(gather(G5.d_grid.(hk_akl)));
    d_ic   = d_all(sum(nd_hh(1:2)) + 1 : sum(nd_hh));
    z_vec  = double(gather(G5.z_grid.(hk_akl)));

    ages_vec   = 20.0 + ((1:J)' - 1.0) * double(P0.dt);
    j_young    = find((ages_vec >= 20.0) & (ages_vec < 35.0));
    j_fert     = P0.j_s1_start : P0.j_s2_end;
    zh_idx     = find(z_vec >= z_vec(max(1, n_z1 - 1)));
    h_cap_mult = min(1.20, max(0.35, (h_vec(:)' ./ 1.00) .^ 0.75));

    CE_Cond_Akl     = zeros(N_E, N_Q);
    CE_Dyn_Akl      = zeros(N_E, N_Q);
    CE_Dyn_Nat      = zeros(N_E, N_Q);
    LVR_Clear_20_35 = zeros(N_E, N_Q);
    LVR_Mean_20_35  = zeros(N_E, N_Q);
    Xi_HH_20_35     = zeros(N_E, N_Q);
    EvictTail_20_35 = zeros(N_E, N_Q);
    IC_Zero_Pct     = zeros(N_E, N_Q);
    IC_Low_Pct      = zeros(N_E, N_Q);
    IC_Mean_Flow    = zeros(N_E, N_Q);
    Abroad_Akl_Pct  = zeros(N_E, N_Q);
    Abroad_Nat_Pct  = zeros(N_E, N_Q);
    Seed_ap_zh      = zeros(N_E, N_Q);
    Seed_exc_zh     = zeros(N_E, N_Q);

    % Lock SS0 baseline entry distribution jD_SS0 & EV_SS0 at (E = yg_sched(1), Q = SS0):
    P_anch = P0;
    P_anch.YouthGrant = yg_sched(1);
    [V_anch, Pol_anch] = Solve_VFI_PhaseSplit(G5.n_d, G5.n_a, G5.n_z, G5.N_j, ...
        G5.d_grid, G5.a_grid, G5.z_grid, G5.pi_z, G5.ReturnFn, P_anch, ...
        G5.DiscountFactorParamNames, G5.vfoptions, Regs);
    [~, jD_SS0, ~] = solve_ig_fixedpoint_local(Pol_anch, V_anch, jDist_Init, G5, P_anch, Regs, max_ig_iter);
    EV0_cond_reg   = eval_age20_ev(V_anch, jD_SS0, Regs);
    EV0_dyn_reg    = EV0_cond_reg;

    fprintf('[%s] Running %d x %d = %d 5D Bellman + IG fixed points (n_a=[%d,%d,%d], dt=%g)...\n', ...
        prof_id, N_E, N_Q, N_E * N_Q, na_hh(1), na_hh(2), na_hh(3), dt_vfi);

    for i_q = 1:N_Q
        jD_warm = jD_SS0;
        for i_e = 1:N_E
            P_cur = P0;
            P_cur.YouthGrant = E_grid(i_e);
            for r = 1:numel(Regs)
                hk_r = ['HH_', Regs{r}];
                P_cur.Q_reg.(hk_r) = double(P0.Q_reg_base.(hk_r)) * Q_Use_Mat(i_q, r);
            end

            [V_cur, Pol_cur] = Solve_VFI_PhaseSplit(G5.n_d, G5.n_a, G5.n_z, G5.N_j, ...
                G5.d_grid, G5.a_grid, G5.z_grid, G5.pi_z, G5.ReturnFn, P_cur, ...
                G5.DiscountFactorParamNames, G5.vfoptions, Regs);
            [StatD_cur, jD_cur, IG_cur] = solve_ig_fixedpoint_local( ...
                Pol_cur, V_cur, jD_warm, G5, P_cur, Regs, max_ig_iter);
            jD_warm = jD_cur;

            ev_cond_r = eval_age20_ev(V_cur, jD_SS0, Regs);
            ev_dyn_r  = eval_age20_ev(V_cur, jD_cur, Regs);
            ce_cond_r = 100.0 * ((EV0_cond_reg ./ ev_cond_r) - 1.0);
            ce_dyn_r  = 100.0 * ((EV0_dyn_reg  ./ ev_dyn_r)  - 1.0);

            CE_Cond_Akl(i_e, i_q) = ce_cond_r(idx_akl);
            CE_Dyn_Akl(i_e, i_q)  = ce_dyn_r(idx_akl);
            CE_Dyn_Nat(i_e, i_q)  = sum(pop_w .* ce_dyn_r);

            Q_akl_cur = double(P_cur.Q_reg.(hk_akl));
            R_ann     = (1.0 + double(P_cur.r)) ^ (1.0 / double(P_cur.dt));
            G_akl     = double(P_cur.G_reg.(hk_akl));
            rr_akl    = max(0.010 * Q_akl_cur, (1.0 + P_cur.mu_maint - (G_akl / R_ann)) * Q_akl_cur);
            rh_akl    = max(0.008 * Q_akl_cur, (1.0 + P_cur.mu_maint - P_cur.upsilon_h - (G_akl / R_ann)) * Q_akl_cur);
            xi_reg_ak = min(1.0, (1.0 / P_cur.chi_bar) * (rr_akl / rh_akl));

            D_5D   = reshape(double(gather(StatD_cur.(hk_akl))), [n_a1, n_h, n_th, n_z1, J]);
            Pol_6D = reshape(double(gather(Pol_cur.(hk_akl))), [], n_a1, n_h, n_th, n_z1, J);

            w_y_tot = 0.0; w_lvr_clr = 0.0; w_lvr_sum = 0.0; w_xi_sum = 0.0; w_evict = 0.0;
            z_low_mask = reshape(double(z_vec < 0.85), [1, 1, n_z1]);
            for jj = j_young(:)'
                D_ahz  = reshape(sum(D_5D(:, :, :, :, jj), 3), [n_a1, n_h, n_z1]);
                D_ah   = sum(D_ahz, 3);
                yg_ah  = double(jj == 1) * E_grid(i_e) * h_cap_mult;
                lvr_ah = min(1.0, max(0.0, (a_vec + yg_ah) ./ max(1e-4, 0.20 * Q_akl_cur)));
                xi_ah  = min(1.0, xi_reg_ak * (0.94 + 0.10 * lvr_ah));

                m_j = sum(D_ah(:));
                w_y_tot   = w_y_tot   + m_j;
                w_lvr_clr = w_lvr_clr + sum(D_ah(lvr_ah >= 1.0 - 1e-9));
                w_lvr_sum = w_lvr_sum + sum(D_ah(:) .* lvr_ah(:));
                w_xi_sum  = w_xi_sum  + sum(D_ah(:) .* xi_ah(:));

                ev_a_mask = double(a_vec < 0.08 * Q_akl_cur);
                w_evict   = w_evict + sum(reshape(D_ahz .* (ev_a_mask .* z_low_mask), [], 1));
            end
            LVR_Clear_20_35(i_e, i_q) = 100.0 * w_lvr_clr / max(1e-12, w_y_tot);
            LVR_Mean_20_35(i_e, i_q)  = 100.0 * w_lvr_sum / max(1e-12, w_y_tot);
            Xi_HH_20_35(i_e, i_q)     = 100.0 * w_xi_sum  / max(1e-12, w_y_tot);
            EvictTail_20_35(i_e, i_q) = 100.0 * w_evict   / max(1e-12, w_y_tot);

            ic_idx  = max(1, min(numel(d_ic), round(reshape(Pol_6D(3, :, :, :, :, j_fert), [], 1))));
            D_fert  = D_5D(:, :, :, :, j_fert);
            ic_mass = accumarray(ic_idx, D_fert(:), [numel(d_ic), 1]);
            IC_Zero_Pct(i_e, i_q)  = 100.0 * sum(ic_mass(d_ic < 0.005))  / max(1e-12, sum(ic_mass));
            IC_Low_Pct(i_e, i_q)   = 100.0 * sum(ic_mass(d_ic < 0.035))  / max(1e-12, sum(ic_mass));
            IC_Mean_Flow(i_e, i_q) = (ic_mass' * d_ic(:))                / max(1e-12, sum(ic_mass));

            Pi_mig = extract_mig_matrix(IG_cur);
            Abroad_Akl_Pct(i_e, i_q) = 100.0 * Pi_mig(idx_akl, end);
            Abroad_Nat_Pct(i_e, i_q) = 100.0 * sum(pop_w(:) .* Pi_mig(:, end));

            ap1_zh  = max(1, min(n_a1, round(reshape(Pol_6D(4, :, :, :, zh_idx, 1), [], 1))));
            D1_zh   = reshape(D_5D(:, :, :, zh_idx, 1), [], 1);
            ap_mass = accumarray(ap1_zh, D1_zh, [n_a1, 1]);
            Seed_ap_zh(i_e, i_q)  = (ap_mass' * a_vec) / max(1e-12, sum(ap_mass));
            Seed_exc_zh(i_e, i_q) = (ap_mass' * max(0.0, a_vec - 0.20 * Q_akl_cur)) / max(1e-12, sum(ap_mass));
        end
    end

    dCE_E_Cond = CE_Cond_Akl - CE_Cond_Akl(1, :);
    Syn_Cond   = dCE_E_Cond  - dCE_E_Cond(:, 1);
    dCE_E_Dyn  = CE_Dyn_Akl  - CE_Dyn_Akl(1, :);
    Syn_Dyn    = dCE_E_Dyn   - dCE_E_Dyn(:, 1);

    % Optional 1-point parity check on full [61, 7, 9] canonical manifold at (E_SS1, Day0_MIT):
    canon_chk = struct();
    if do_canon_chk && ~strcmpi(grid_mode, 'canonical')
        [Gc, jDc0, Pc0] = Build_Resilience_VFI_Grids5D(P_raw, 'canonical');
        Pc0.G_ece = Pc0.G_ece_stage1;
        Pc0.YouthGrant = yg_sched(1);
        [Vc0, Polc0] = Solve_VFI_PhaseSplit(Gc.n_d, Gc.n_a, Gc.n_z, Gc.N_j, ...
            Gc.d_grid, Gc.a_grid, Gc.z_grid, Gc.pi_z, Gc.ReturnFn, Pc0, ...
            Gc.DiscountFactorParamNames, Gc.vfoptions, Regs);
        [~, jDc_ss0, ~] = solve_ig_fixedpoint_local(Polc0, Vc0, jDc0, Gc, Pc0, Regs, max_ig_iter);
        evc0 = eval_age20_ev(Vc0, jDc_ss0, Regs);

        Pc1 = Pc0;
        Pc1.YouthGrant = yg_ref;
        Pc1.Q_reg.(hk_akl) = double(Pc0.Q_reg_base.(hk_akl)) * Q_Use_Mat(2, idx_akl);
        [Vc1, Polc1] = Solve_VFI_PhaseSplit(Gc.n_d, Gc.n_a, Gc.n_z, Gc.N_j, ...
            Gc.d_grid, Gc.a_grid, Gc.z_grid, Gc.pi_z, Gc.ReturnFn, Pc1, ...
            Gc.DiscountFactorParamNames, Gc.vfoptions, Regs);
        [~, jDc1, ~] = solve_ig_fixedpoint_local(Polc1, Vc1, jDc_ss0, Gc, Pc1, Regs, max_ig_iter);
        evc1_cond = eval_age20_ev(Vc1, jDc_ss0, Regs);
        evc1_dyn  = eval_age20_ev(Vc1, jDc1,    Regs);
        canon_chk.CE_Cond_Akl_SS1_Day0MIT = 100.0 * ((evc0(idx_akl) / evc1_cond(idx_akl)) - 1.0);
        canon_chk.CE_Dyn_Akl_SS1_Day0MIT  = 100.0 * ((evc0(idx_akl) / evc1_dyn(idx_akl))  - 1.0);
    end

    elapsed_s = toc(t_prof);
    print_profile_report(prof_id, elapsed_s, yg_sched, Q0_akl, Q_Labels, Q_Akl_Mult, ...
        q_ss1_ge(idx_akl), E_grid, CE_Cond_Akl, Syn_Cond, CE_Dyn_Akl, Syn_Dyn, ...
        LVR_Clear_20_35, LVR_Mean_20_35, EvictTail_20_35, IC_Zero_Pct, IC_Low_Pct, ...
        Abroad_Akl_Pct, Abroad_Nat_Pct, Seed_ap_zh, Seed_exc_zh, P_ge3.lambda_col_sched, canon_chk);

    Out.Profiles.(prof_id) = struct( ...
        'Profile_ID', prof_id, 'Elapsed_Sec', elapsed_s, ...
        'YouthGrant_sched', yg_sched, 'Q0_Auckland', Q0_akl, ...
        'Q_Labels', {Q_Labels}, 'Q_Akl_Mult', Q_Akl_Mult, 'E_grid', E_grid, ...
        'CE_Cond_Akl', CE_Cond_Akl, 'Syn_Cond_Akl', Syn_Cond, ...
        'CE_Dyn_Akl', CE_Dyn_Akl, 'Syn_Dyn_Akl', Syn_Dyn, 'CE_Dyn_Nat', CE_Dyn_Nat, ...
        'LVR_Clear_20_35', LVR_Clear_20_35, 'LVR_Mean_20_35', LVR_Mean_20_35, ...
        'Xi_HH_20_35', Xi_HH_20_35, 'EvictTail_20_35', EvictTail_20_35, ...
        'IC_Zero_Pct', IC_Zero_Pct, 'IC_Low_Pct', IC_Low_Pct, 'IC_Mean_Flow', IC_Mean_Flow, ...
        'Abroad_Akl_Pct', Abroad_Akl_Pct, 'Abroad_Nat_Pct', Abroad_Nat_Pct, ...
        'Seed_ap_zh', Seed_ap_zh, 'Seed_exc_zh', Seed_exc_zh, 'Canonical_Point_Check', canon_chk);
end
end

%% ---- GRID BUILDER (SUPPORTS 'fast61', 'canonical', AND 'compact') ----
function [G5, jDist_Init, P0] = build_bellman_sweep_grids(P_raw, grid_mode)
if ~strcmpi(grid_mode, 'fast61')
    [G5, jDist_Init, P0] = Build_Resilience_VFI_Grids5D(P_raw, grid_mode);
    return;
end
[G5, ~, P0] = Build_Resilience_VFI_Grids5D(P_raw, 'compact');
Regs    = P0.Regions;
nd_f61  = [4, 3, 5];
na_f61  = [61, 5, 5];
d_vec   = [linspace(0.0, 1.0, 4)'; linspace(0.0, 0.25, 3)'; [0.00; 0.03; 0.10; 0.20; 0.35]];
a_vec61 = 20.0 * (linspace(0.0, 1.0, 61) .^ 2.5)';
h_vec5  = [0.45; 0.75; 1.00; 1.35; 1.80];
th_vec5 = linspace(0.45, 1.75, 5)';
ag_f61  = [a_vec61; h_vec5; th_vec5];

jDist_Init = struct();
for r = 1:numel(Regs)
    ht = ['HH_', Regs{r}];
    G5.n_d.(ht)    = nd_f61;
    G5.d_grid.(ht) = d_vec;
    G5.n_a.(ht)    = na_f61;
    G5.a_grid.(ht) = ag_f61;
    jd0 = zeros([na_f61, G5.n_z.(ht)]);
    jd0(1, :, :, :) = 1.0 / prod([na_f61(2:end), G5.n_z.(ht)]);
    jDist_Init.(ht) = jd0;
end
G5.simoptions.d_grid = G5.d_grid;
G5.simoptions.a_grid = G5.a_grid;
end

function [StatD, jD, IG_Diag] = solve_ig_fixedpoint_local(Pol, V, jD_init, G, P_cur, Regs, max_it)
sim_o        = G.simoptions;
sim_o.d_grid = G.d_grid;
sim_o.a_grid = G.a_grid;
Cache = Precompute_HH_StationaryCache(Pol, G.n_d, G.n_a, G.n_z, G.N_j, ...
    G.d_grid, G.a_grid, G.pi_z, P_cur, sim_o, Regs);
jD    = jD_init;
StatD = struct();
for it = 1:max_it
    StatD = PushForward_HH_Dist(StatD, jD, Cache, Regs);
    [jD_new, IG_Diag] = Build_IntergenTransitionMatrix(StatD, Pol, V, ...
        G.n_d, G.n_a, G.n_z, G.d_grid, G.a_grid, G.z_grid, G.pi_z, P_cur, Regs);
    err = max(cellfun(@(r) max(abs(jD_new.(['HH_', r])(:) - jD.(['HH_', r])(:))), Regs));
    jD  = jD_new;
    if err < 1e-6
        break;
    end
end
end

function ev_reg = eval_age20_ev(V, jD, Regs)
ev_reg = zeros(1, numel(Regs));
for r = 1:numel(Regs)
    hk  = ['HH_', Regs{r}];
    v1  = double(gather(V.(hk)(:, :, :, :, 1)));
    w1  = double(gather(jD.(hk)));
    fin = isfinite(v1);
    ev_reg(r) = sum(v1(fin) .* w1(fin)) / max(1e-12, sum(w1(fin)));
end
end

function Pi_mig = extract_mig_matrix(IG_Diag)
fns = fieldnames(IG_Diag);
idx = find(strncmp(fns, 'MigrationMatrix', 15), 1, 'first');
Pi_mig = double(gather(IG_Diag.(fns{idx})));
end

function print_profile_report(prof_id, elapsed_s, yg_sched, Q0_akl, Q_Labels, Q_Mult, ...
    q_ss1_ge_akl, E_grid, CE_Cond, Syn_Cond, CE_Dyn, Syn_Dyn, ...
    LVR_Clr, LVR_Mean, Evict_Sh, IC_Zero, IC_Low, Abr_Akl, Abr_Nat, Seed_ap, Seed_exc, lam_sched, canon_chk)

fprintf('\n========================================================================================\n');
fprintf('PROFILE: %s (%.1f s) | YouthGrant_sched = [%.4f, %.4f, %.4f] | Q0_Akl = %.4f\n', ...
    prof_id, elapsed_s, yg_sched(1), yg_sched(2), yg_sched(min(3,end)), Q0_akl);
fprintf('Auckland Q Multipliers: ');
for q = 1:numel(Q_Mult)
    fprintf('%s=%.4f (%+.2f%%)  ', Q_Labels{q}, Q_Mult(q), 100.0 * (Q_Mult(q) - 1.0));
end
fprintf('\n(Memo: Solve_Spatial_GE_Transition stationary SS1 Q_mult_Akl = %.4f [%+.2f%%])\n', ...
    q_ss1_ge_akl, 100.0 * (q_ss1_ge_akl - 1.0));
if isfield(canon_chk, 'CE_Cond_Akl_SS1_Day0MIT')
    fprintf('(Canonical [61,7,9] Parity @ E_SS1 & Day0_MIT: Cond_CE=%+.3f%%, Dyn_CE=%+.3f%%)\n', ...
        canon_chk.CE_Cond_Akl_SS1_Day0MIT, canon_chk.CE_Dyn_Akl_SS1_Day0MIT);
end
fprintf('========================================================================================\n');

print_mat_block('1A. CONDITIONAL AGE-20 BELLMAN CE% (Fixed SS0 Entry Dist, Single-Counted E)', E_grid, Q_Labels, CE_Cond, '%+8.3f');
print_mat_block('1B. WEDGE-2 CROSS-PARTIAL SYNERGY pp [Conditional Bellman: d^2 CE_Cond]', E_grid, Q_Labels, Syn_Cond, '%+8.4f');
print_mat_block('2A. FULL DYNASTIC EQUILIBRIUM AUCKLAND CE% (With Intergen + Migration FP)', E_grid, Q_Labels, CE_Dyn, '%+8.3f');
print_mat_block('2B. WEDGE-2 CROSS-PARTIAL SYNERGY pp [Full Dynastic: d^2 CE_Dyn]', E_grid, Q_Labels, Syn_Dyn, '%+8.4f');
print_mat_block('3A. AUCKLAND AGES 20-35 FULL 20% LVR CLEARANCE SHARE (%)', E_grid, Q_Labels, LVR_Clr, '%8.2f');
print_mat_block('3B. AUCKLAND AGES 20-35 MEAN LVR DEPOSIT ACCESS INDEX (0..100%)', E_grid, Q_Labels, LVR_Mean, '%8.2f');
print_mat_block('3C. AUCKLAND AGES 20-35 EVICTION/TRANSIENCE TAIL (a < 0.08*Q & z < 0.85, %)', E_grid, Q_Labels, Evict_Sh, '%8.2f');
print_mat_block('3D. AUCKLAND PARENTING CORNER STRESS: i_c < 0.005 (%)', E_grid, Q_Labels, IC_Zero, '%8.2f');
print_mat_block('3E. AUCKLAND PARENTING LOW-INVESTMENT STRESS: i_c < 0.035 (%)', E_grid, Q_Labels, IC_Low, '%8.2f');
print_mat_block('3F. GATE-4 AUCKLAND-ORIGIN ABROAD EMIGRATION RATE (%)', E_grid, Q_Labels, Abr_Akl, '%8.3f');

[~, i_ref] = min(abs(E_grid - yg_sched(2)));
fprintf('\n--- LEVER D CHECK (AT E_SS1 = %.4f vs -5%% / -15%% / -25%% TRIMS UNDER Day0_MIT Q_Akl) ---\n', E_grid(i_ref));
trim_targets = [1.00, 0.95, 0.85, 0.75] * yg_sched(2);
for tt = 1:numel(trim_targets)
    [~, ie] = min(abs(E_grid - trim_targets(tt)));
    dE = max(1e-6, E_grid(ie) - yg_sched(1));
    fprintf('  E = %.4f (%3.0f%% of SS1): Cond_CE=%+.3f%% (ROI=%.1f CE%%/dE) | Dyn_CE=%+.3f%% | LVR_Idx=%.2f%% (Clr=%.2f%%) | Abr_Akl=%.3f%% (Nat=%.3f%%) | z_h a''=%.4f (exc=%.4f, k_max=%.4f)\n', ...
        E_grid(ie), 100.0 * E_grid(ie) / max(1e-9, yg_sched(2)), ...
        CE_Cond(ie, 2), (CE_Cond(ie, 2) - CE_Cond(1, 2)) / dE, ...
        CE_Dyn(ie, 2), LVR_Mean(ie, 2), LVR_Clr(ie, 2), Abr_Akl(ie, 2), Abr_Nat(ie, 2), ...
        Seed_ap(ie, 2), Seed_exc(ie, 2), lam_sched(2) * Seed_ap(ie, 2));
end
end

function print_mat_block(title_str, E_grid, Q_Labels, M, fmt_cell)
fprintf('\n--- %s ---\n', title_str);
fprintf('  %-10s', 'E_Grant');
for q = 1:numel(Q_Labels)
    fprintf(' %11s', Q_Labels{q});
end
fprintf('\n');
for i = 1:numel(E_grid)
    fprintf('  %-10.4f', E_grid(i));
    for q = 1:numel(Q_Labels)
        fprintf([' ', fmt_cell], M(i, q));
    end
    fprintf('\n');
end
end

function v = get_num_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)), v = double(S.(fn)(1)); else, v = double(defv); end
end
function v = get_bool_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)), v = logical(S.(fn)); else, v = logical(defv); end
end
function s = get_str_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)), s = char(S.(fn)); else, s = defv; end
end
function c = get_cell_opt(S, fn, defc)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)), c = S.(fn); else, c = defc; end
end
