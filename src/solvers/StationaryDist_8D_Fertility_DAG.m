function [StatDist_8d, FertLedger] = StationaryDist_8D_Fertility_DAG(Pol_8d, jDist_8d, n_d_5d, n_a_vec, N_z, J, d_g_5d, a_g_vec, pi_z_mat, P_reg, apFn, FertSpec)
%% STATIONARYDIST_8D_FERTILITY_DAG
% File: src/solvers/StationaryDist_8D_Fertility_DAG.m
% Forward Chapman-Kolmogorov DAG push-forward across [a, h, theta_c, ten, hlth, f, z, j]
% (Document 2D Section 4.3 & Section 5.2).
%
% Guarantees:
%   1. Exact per-age probability mass conservation sum_{s,f} mu_cond(s, f, j) == 1 (< 1e-14).
%   2. Bit-for-bit Mode-0 parity with Solve_HH_7D_SemiExo_SteadyState.m along f == f_det(j).
%   3. Zero-Monte-Carlo cohort fertility ledgers: Planned births B_plan(j), Unplanned births
%      B_unplan(j), Unplanned share Omega_unplan, Completed childlessness Omega_childless,
%      Mean age at first birth, and Stage-2 youth launch skill measure M_launch(theta_c').

n_a1  = n_a_vec(1);
n_h   = n_a_vec(2);
n_th  = n_a_vec(3);
N_a   = prod(n_a_vec);
N_ah  = n_a1 * n_h;
N_thz = 4 * N_z; % [ten, hlth, z]

d_ic_sub    = d_g_5d(sum(n_d_5d(1:2)) + 1 : sum(n_d_5d(1:3)));
a2_col      = a_g_vec((n_a1 + n_h + 1) : (n_a1 + n_h + n_th));
a2_vals_3a  = repelem(a2_col(:), N_ah, 1);
a2_griddiff = a2_col(2:end) - a2_col(1:end-1);

fn_args      = getAnonymousFnInputNames(apFn);
apParamNames = fn_args(3:end);

% Policy rows: [1:l, 2:Ih, 3:ic, 4:d_bid, 5:d_fert, 6:aprime, 7:hprime]
Pol_f = reshape(Pol_8d, [7, N_a, 4, 4, N_z, J]); % [7, N_a, N_th_sz=4, f=1..4, N_z, J]

DistCond = zeros(N_a, 4, 4, N_z, J);
DistCond(:, :, :, :, 1) = reshape(jDist_8d / sum(jDist_8d(:)), [N_a, 4, 4, N_z]);

B_plan_vec      = zeros(J, 1);
B_unplan_vec    = zeros(J, 1);
Launch_flux_th  = zeros(n_th, 1);
Launch_mass_tot = 0.0;
age_vec         = 20.0 + ((1:J)' - 1.0) * P_reg.dt;

k0 = FertSpec.k0_idx;
pi_th_J = FertSpec.pi_th_J;

for jj = 1:(J - 1)
    if FertSpec.FertMode <= 0.5
        apParamsVec  = double(gather(CreateVectorFromParams(P_reg, apParamNames, jj)));
        ParamCell    = num2cell(apParamsVec(:)');
        ParamCell_f1 = ParamCell;
        ParamCell_f2 = ParamCell;
        ParamCell_f3 = ParamCell;
    else
        P_loc1 = P_reg;
        P_loc1.K_whanau   = FertSpec.K_whanau_jf(:, 2);
        P_loc1.j_s1_start = 1;     P_loc1.j_s1_end = J;
        P_loc1.j_s2_start = J + 2; P_loc1.j_s2_end = J + 1;
        ParamCell_f1 = num2cell(reshape(double(gather(CreateVectorFromParams(P_loc1, apParamNames, jj))), 1, []));

        P_loc2 = P_reg;
        P_loc2.K_whanau   = FertSpec.K_whanau_jf(:, 3);
        P_loc2.j_s1_start = J + 2; P_loc2.j_s1_end = J + 1;
        P_loc2.j_s2_start = 1;     P_loc2.j_s2_end = J;
        ParamCell_f2 = num2cell(reshape(double(gather(CreateVectorFromParams(P_loc2, apParamNames, jj))), 1, []));

        P_loc3 = P_reg;
        P_loc3.K_whanau   = FertSpec.K_whanau_jf(:, 4);
        P_loc3.j_s1_start = J + 2; P_loc3.j_s1_end = J + 1;
        P_loc3.j_s2_start = J + 2; P_loc3.j_s2_end = J + 1;
        ParamCell_f3 = num2cell(reshape(double(gather(CreateVectorFromParams(P_loc3, apParamNames, jj))), 1, []));
        ParamCell    = ParamCell_f3;
    end

    pi_bz_bid0 = kron(pi_z_mat, pi_th_J(:, :, 1, jj)); % [4*N_z x 4*N_z]
    pi_bz_bid1 = kron(pi_z_mat, pi_th_J(:, :, 2, jj));

    next_f = zeros(N_a, 4, 4, N_z);

    %% --- A. F = 0 (f_idx = 1): PRE-CHILD -> {F = 0, F = 1} ---
    mu0_cur = reshape(DistCond(:, :, 1, :, jj), [N_a, N_thz]);
    if any(mu0_cur(:) > 0)
        if FertSpec.FertMode <= 0.5
            % Mode 0: Full 3-asset Tan push-forward (exact 7D Phase 1 parity)
            Pol0   = reshape(Pol_f(:, :, :, 1, :, jj), [7, N_a, N_thz]);
            mid0   = push_3asset_thz_local(mu0_cur, Pol0, d_ic_sub, apFn, ParamCell, a2_col, a2_vals_3a, a2_griddiff, n_a1, N_ah, n_th, N_a, N_thz, pi_bz_bid0, pi_bz_bid1);
            p01    = FertSpec.p_fec_vec(jj);
            B_plan_vec(jj) = p01 * sum(mu0_cur(:));
            if p01 < 1.0
                next_f(:, :, 1, :) = next_f(:, :, 1, :) + reshape((1.0 - p01) * mid0, [N_a, 4, 1, N_z]);
            end
            if p01 > 0.0
                next_f(:, :, 2, :) = next_f(:, :, 2, :) + reshape(p01 * mid0, [N_a, 4, 1, N_z]);
            end
        else
            % Mode 1: Collapse dummy theta_c onto 2-asset [a, h] marginal and apply state-contingent (p_fec, p_unplan)
            mu0_3a = reshape(DistCond(:, :, 1, :, jj), [N_ah, n_th, 4, N_z]);
            mu0_2a = reshape(sum(mu0_3a, 2), [N_ah, 4, N_z]); % [N_ah, 4, N_z]

            Pol0_2a = reshape(Pol_8d(:, :, :, k0, :, :, 1, :, jj), [7, N_ah, 4, N_z]);
            a1p_idx = reshape(Pol0_2a(6, :, :, :), [N_ah, 4, N_z]) + n_a1 * (reshape(Pol0_2a(7, :, :, :), [N_ah, 4, N_z]) - 1);
            dbid_0  = reshape(Pol0_2a(4, :, :, :), [N_ah, 4, N_z]); % 1 or 2
            dfert_0 = reshape(Pol0_2a(5, :, :, :), [N_ah, 4, N_z]); % 1 (d_fert=0) or 2 (d_fert=1)

            % Push (a, h) -> (a', h') for each (s_TH, z) column and split by d_bid and d_fert:
            if jj <= FertSpec.j_fec_max
                p_fec_j = FertSpec.p_fec_vec(jj);
                p_unp_j = FertSpec.p_unplan_az(:, :, :, jj); % [N_ah(a',h'), 4(s_TH), N_z]
            else
                p_fec_j = 0.0;
                p_unp_j = zeros(N_ah, 4, N_z);
            end

            stay_2a  = zeros(N_ah, 4, N_z);
            birth_2a = zeros(N_ah, 4, N_z);

            II_thz = repmat(reshape(1:N_thz, [1, 4, N_z]), [N_ah, 1, 1]);
            for df_i = 1:2
                for db_i = 1:2
                    m_sub = mu0_2a .* double((dfert_0 == df_i) & (dbid_0 == db_i));
                    if ~any(m_sub(:) > 0), continue; end

                    % Step 1: Endogenous asset transition (a, h) -> (a', h') holding (s_TH, z) fixed
                    mid_ah = reshape(accumarray([a1p_idx(:), II_thz(:)], m_sub(:), [N_ah, N_thz]), [N_ah, 4, N_z]);

                    % Step 2: Evaluate planned vs unplanned conception probability at (a', h', s_TH, z)
                    if df_i == 2
                        p01_arr = p_fec_j;
                        B_plan_vec(jj) = B_plan_vec(jj) + sum(mid_ah(:) * p_fec_j);
                    else
                        p01_arr = p_unp_j;
                        B_unplan_vec(jj) = B_unplan_vec(jj) + sum(sum(sum(mid_ah .* p_unp_j)));
                    end

                    m_stay_pre  = reshape(mid_ah .* (1.0 - p01_arr), [N_ah, N_thz]);
                    m_birth_pre = reshape(mid_ah .* p01_arr,         [N_ah, N_thz]);

                    if db_i == 1
                        pi_bz = pi_bz_bid0;
                    else
                        pi_bz = pi_bz_bid1;
                    end
                    stay_2a  = stay_2a  + reshape(m_stay_pre  * pi_bz, [N_ah, 4, N_z]);
                    birth_2a = birth_2a + reshape(m_birth_pre * pi_bz, [N_ah, 4, N_z]);
                end
            end

            % Place staying f' = 0 mass at k0 slot:
            stay_3a = zeros(N_ah, n_th, 4, N_z);
            stay_3a(:, k0, :, :) = stay_2a;
            next_f(:, :, 1, :) = next_f(:, :, 1, :) + reshape(stay_3a, [N_a, 4, 1, N_z]);

            % Lift newborn f' = 1 mass across initial skill distribution pi_th0(h', s'_TH, k):
            if any(birth_2a(:) > 0)
                birth_4d = reshape(birth_2a, [n_a1, n_h, 1, 4, N_z]);
                pi_th0_5d = permute(FertSpec.pi_th0, [4, 1, 3, 2, 5]); % [1, n_h, n_th, 4, 1]
                birth_3a = birth_4d .* pi_th0_5d; % [n_a1, n_h, n_th, 4, N_z]
                next_f(:, :, 2, :) = next_f(:, :, 2, :) + reshape(birth_3a, [N_a, 4, 1, N_z]);
            end
        end
    end

    %% --- B. F = 1 (f_idx = 2): STAGE-1 EARLY CHILDHOOD -> {F = 1, F = 2} ---
    mu1_cur = reshape(DistCond(:, :, 2, :, jj), [N_a, N_thz]);
    if any(mu1_cur(:) > 0)
        Pol1 = reshape(Pol_f(:, :, :, 2, :, jj), [7, N_a, N_thz]);
        mid1 = push_3asset_thz_local(mu1_cur, Pol1, d_ic_sub, apFn, ParamCell_f1, a2_col, a2_vals_3a, a2_griddiff, n_a1, N_ah, n_th, N_a, N_thz, pi_bz_bid0, pi_bz_bid1);
        p12  = FertSpec.p_12_vec(jj);
        if p12 < 1.0
            next_f(:, :, 2, :) = next_f(:, :, 2, :) + reshape((1.0 - p12) * mid1, [N_a, 4, 1, N_z]);
        end
        if p12 > 0.0
            next_f(:, :, 3, :) = next_f(:, :, 3, :) + reshape(p12 * mid1, [N_a, 4, 1, N_z]);
        end
    end

    %% --- C. F = 2 (f_idx = 3): STAGE-2 SCHOOLING/YOUTH -> {F = 2, F = 3} + LAUNCH LEDGER ---
    mu2_cur = reshape(DistCond(:, :, 3, :, jj), [N_a, N_thz]);
    if any(mu2_cur(:) > 0)
        Pol2 = reshape(Pol_f(:, :, :, 3, :, jj), [7, N_a, N_thz]);
        mid2 = push_3asset_thz_local(mu2_cur, Pol2, d_ic_sub, apFn, ParamCell_f2, a2_col, a2_vals_3a, a2_griddiff, n_a1, N_ah, n_th, N_a, N_thz, pi_bz_bid0, pi_bz_bid1);
        p23  = FertSpec.p_23_vec(jj);
        if p23 < 1.0
            next_f(:, :, 3, :) = next_f(:, :, 3, :) + reshape((1.0 - p23) * mid2, [N_a, 4, 1, N_z]);
        end
        if p23 > 0.0
            launch_slice = p23 * mid2; % [N_a, N_thz] containing exact end-of-Stage-2 theta_c' distribution!
            launch_4d    = reshape(launch_slice, [N_ah, n_th, N_thz]);
            Launch_flux_th  = Launch_flux_th + reshape(sum(sum(launch_4d, 1), 3), [n_th, 1]);
            Launch_mass_tot = Launch_mass_tot + sum(launch_slice(:));
            next_f(:, :, 4, :) = next_f(:, :, 4, :) + reshape(launch_slice, [N_a, 4, 1, N_z]);
        end
    end

    %% --- D. F = 3 (f_idx = 4): ABSORBING LAUNCHED -> F = 3 ---
    mu3_cur = reshape(DistCond(:, :, 4, :, jj), [N_a, N_thz]);
    if any(mu3_cur(:) > 0)
        Pol3 = reshape(Pol_f(:, :, :, 4, :, jj), [7, N_a, N_thz]);
        mid3 = push_3asset_thz_local(mu3_cur, Pol3, d_ic_sub, apFn, ParamCell_f3, a2_col, a2_vals_3a, a2_griddiff, n_a1, N_ah, n_th, N_a, N_thz, pi_bz_bid0, pi_bz_bid1);
        next_f(:, :, 4, :) = next_f(:, :, 4, :) + reshape(mid3, [N_a, 4, 1, N_z]);
    end

    DistCond(:, :, :, :, jj + 1) = next_f;
end

%% APPLY COHORT AGE WEIGHTS mewj & ASSEMBLE DEMOGRAPHIC LEDGERS
mewj_vec    = reshape(double(gather(P_reg.mewj)), [1, 1, 1, 1, J]);
StatDist_8d = reshape(DistCond .* mewj_vec, [n_a1, n_h, n_th, 2, 2, 4, N_z, J]);

age_masses = reshape(sum(sum(sum(sum(DistCond, 1), 2), 3), 4), [J, 1]);
f_shares_J = reshape(sum(sum(sum(DistCond, 1), 2), 4), [4, J])'; % [J x 4]

tot_plan   = sum(B_plan_vec);
tot_unplan = sum(B_unplan_vec);
tot_births = tot_plan + tot_unplan;
if tot_births > 1e-14
    unplan_share   = tot_unplan / tot_births;
    mean_birth_age = sum((B_plan_vec + B_unplan_vec) .* (age_vec + 0.5 * P_reg.dt)) / tot_births;
else
    unplan_share   = 0.0;
    mean_birth_age = NaN;
end

j_post_fec = min(J, FertSpec.j_fec_max + 1);
childless_share = f_shares_J(j_post_fec, 1);

if Launch_mass_tot > 1e-14
    M_launch = Launch_flux_th / Launch_mass_tot;
else
    M_launch = ones(n_th, 1) / n_th;
end

FertLedger = struct( ...
    'AgeMasses',          age_masses, ...
    'MaxMassConservationErr', max(abs(age_masses - 1.0)), ...
    'PhaseSharesByAge',   f_shares_J, ...
    'B_plan_vec',         B_plan_vec, ...
    'B_unplan_vec',       B_unplan_vec, ...
    'TotalBirthRateCohort', tot_births, ...
    'Omega_unplan',       unplan_share, ...
    'Omega_childless',    childless_share, ...
    'MeanAgeFirstBirth',  mean_birth_age, ...
    'M_launch_theta',     M_launch);

end

%% ---- LOCAL 3-ASSET TAN PUSH-FORWARD HELPER ----
function next_thz = push_3asset_thz_local(mu_cur, Pol_sub, d_ic_sub, apFn, ParamCell, a2_col, a2_vals_3a, a2_griddiff, n_a1, N_ah, n_th, N_a, N_thz, pi_bz_bid0, pi_bz_bid1)
ic_idx  = reshape(Pol_sub(3, :, :), [N_a, N_thz]);
ic_vals = reshape(d_ic_sub(ic_idx), [N_a, N_thz]);
ap_mat  = apFn(ic_vals, a2_vals_3a, ParamCell{:});
ap_vec  = ap_mat(:);

[~, upIdx] = max(a2_col(:) > ap_vec', [], 1);
loIdx      = max(1, upIdx(:) - 1);
offBot     = (ap_vec <= a2_col(1));
offTop     = (ap_vec >= a2_col(end));
loIdx(offBot) = 1;
loIdx(offTop) = n_th - 1;

prob = 1.0 - (ap_vec - a2_col(loIdx)) ./ a2_griddiff(loIdx);
prob(offBot) = 1.0;
prob(offTop) = 0.0;

apIdx  = reshape(loIdx, [N_a, N_thz]);
apProb = reshape(prob,  [N_a, N_thz]);

a1p    = reshape(Pol_sub(6, :, :), [N_a, N_thz]) + n_a1 * (reshape(Pol_sub(7, :, :), [N_a, N_thz]) - 1);
bz_off = N_a * (0:(N_thz - 1));
idx_lo = a1p + N_ah * (apIdx - 1) + bz_off;
idx_hi = idx_lo + N_ah;

II_base = repmat((1:(N_a * N_thz))', 2, 1);
GammaA  = sparse([idx_lo(:); idx_hi(:)], II_base, [apProb(:); 1.0 - apProb(:)], N_a * N_thz, N_a * N_thz);

m_b0 = double(reshape(Pol_sub(4, :, :), [N_a, N_thz]) == 1);
m_b1 = 1.0 - m_b0;

mid_b0   = reshape(GammaA * reshape(mu_cur .* m_b0, [], 1), [N_a, N_thz]);
mid_b1   = reshape(GammaA * reshape(mu_cur .* m_b1, [], 1), [N_a, N_thz]);
next_thz = mid_b0 * pi_bz_bid0 + mid_b1 * pi_bz_bid1;
end
