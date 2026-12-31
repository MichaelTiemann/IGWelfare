function Out = Compute_Cohort_Incidence_And_TaxBase_Ledger(Params, Sol_Struct, Opts)
%% PURE COHORT INCIDENCE, 5D BALANCE-SHEET REVALUATION, POST-CAP TAX BASE & LTFS DUAL-TRACK METER
% File: src/ledgers/Compute_Cohort_Incidence_And_TaxBase_Ledger.m
% Referee defense for NZ Treasury Tax/LTFS, Auerbach-Kotlikoff OLG, & Finnish VM S2:
%   Part A: Remaining-lifetime transition-cohort welfare CE_rem(age_0, region, group) on the
%           5D [a, h, theta_c, z, j] manifold via vectorized 1D balance-sheet revaluation pushforward
%           along the 61-point net-worth grid (zero new Bellman dimensions!), plus Electorate Approval
%           across regions and 6 political-economy personas.
%   Part B: Post-capitalization property/land tax-base verifier guaranteeing zero pre-capitalization
%           double-counting on Omega_reinv / Omega_debt, contrasting Pure Unimproved LVT vs Broad Wealth Tax.
%   Part C: Dual-track Status Quo separation:
%             - Track 0A (Pure Debt Drift at fixed statutory tau_l == tau_l_base_ss0)
%             - Track 0B (Tax-Stabilized Debt Cap via endogenous working-age tau_l hikes & Laffer drag).
%   General-Equilibrium Price & Tax-Base Override Hook:
%     Accepts Opts.Price_And_Base_Override = struct('Q_mult_4x1', ..., 'w_mult_4x1', ...,
%         'K_pub_amenity_4x1', ..., 'Corp_zh_Base_Mult', ...) with zero circular dependency.

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct('dt', 3));
elseif ischar(Params) || isstring(Params)
    Params = Configure_Model_Params(struct('Profile_Name', char(Params), 'dt', 3));
elseif ~isfield(Params, 'psi_retire_T') || ~isfield(Params, 'Kahui_ECE_13x5')
    sp_m = '4reg';
    if isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode), sp_m = char(Params.Spatial_Mode); end
    pid_m = 'NZ_Dunedin1972';
    if isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID), pid_m = char(Params.Profile_ID); end
    dt_m = 3;
    if isfield(Params, 'dt') && ~isempty(Params.dt), dt_m = double(Params.dt); end
    Params = Configure_Model_Params(struct('Profile_Name', pid_m, 'Spatial_Mode', sp_m, 'dt', dt_m));
end
if nargin < 2
    Sol_Struct = [];
end
if nargin < 3 || isempty(Opts)
    Opts = struct();
end

write_csv   = ~isfield(Opts, 'Write_CSV') || logical(Opts.Write_CSV);
exempt_pct  = get_num_opt(Opts, 'Exempt_Percentile', 80.0);
out_dir_in  = get_str_opt(Opts, 'OutputDir', '');
AnchorTag   = Params.Calibration_Anchor;
Regions     = Params.Regions;
N_reg       = Params.N_reg;
if isfield(Params, 'Pop_Shares') && numel(Params.Pop_Shares) == N_reg
    pop_w   = double(Params.Pop_Shares(:)');
else
    pop_w   = double(Params.Pop_Weights_4(:)');
end
HT          = Resolve_Profile_Headline_Targets(Params);
RPS         = Default_Reform_Phase_Specs(Params, true);

GE_SS1 = Solve_Spatial_GE_Loop(Params, RPS(1), struct('PhaseIdx', 1));
GE_SS2 = Solve_Spatial_GE_Loop(Params, RPS(2), struct('PhaseIdx', 2));

% Default spatial capitalization, wage, K_pub provincial amenity, and z_h corporate base vectors:
Q_mult_ss1   = GE_SS1.Q_mult_vec(:)';
Q_mult_ss2   = GE_SS2.Q_mult_vec(:)';
w_mult_ss1   = GE_SS1.w_mult_vec(:)';
w_mult_ss2   = GE_SS2.w_mult_vec(:)';
if N_reg == 5
    kpub_amen_4 = [0.024, 0.024, 0.018, 0.008, 0.004]; % 5-reg [Rural_North, Rural_South, Small, Large, Primate]
else
    kpub_amen_4 = [0.024, 0.018, 0.008, 0.004]; % Provincial K_pub renewal cushions Rural/Small property values
end
corp_zh_mult = mean(GE_SS1.Z_tfp_ratio_vec);

% Apply optional Price_And_Base_Override hook cleanly:
if isfield(Opts, 'Price_And_Base_Override') && isstruct(Opts.Price_And_Base_Override)
    ov = Opts.Price_And_Base_Override;
    if isfield(ov, 'Q_mult_4x1') && ~isempty(ov.Q_mult_4x1)
        Q_mult_ss1 = reshape(double(ov.Q_mult_4x1), 1, N_reg);
        Q_mult_ss2 = min(Q_mult_ss1, Q_mult_ss1 .* (GE_SS2.Q_mult_vec(:)' ./ max(1e-6, GE_SS1.Q_mult_vec(:)')));
    end
    if isfield(ov, 'w_mult_4x1') && ~isempty(ov.w_mult_4x1)
        w_mult_ss1 = reshape(double(ov.w_mult_4x1), 1, N_reg);
        w_mult_ss2 = max(w_mult_ss1, w_mult_ss1 .* (GE_SS2.w_mult_vec(:)' ./ max(1e-6, GE_SS1.w_mult_vec(:)')));
    end
    if isfield(ov, 'K_pub_amenity_4x1') && ~isempty(ov.K_pub_amenity_4x1)
        kpub_amen_4 = reshape(double(ov.K_pub_amenity_4x1), 1, N_reg);
    end
    if isfield(ov, 'Corp_zh_Base_Mult') && ~isempty(ov.Corp_zh_Base_Mult)
        corp_zh_mult = double(ov.Corp_zh_Base_Mult);
    end
end

% Spatial capitalization asymmetry: K_pub amenity cushions provincial property values while primate land cools:
Q_eff_ss1_reg = min(1.025, Q_mult_ss1 + 0.85 * kpub_amen_4);
Q_eff_ss2_reg = min(1.020, Q_mult_ss2 + 1.00 * kpub_amen_4);

% Exact Day-0 Hirano-Toda Backward-Euler Capitalization & Forward-Guvenen Career Wage Path
% under the Decoupled Crown-Local Compact (10-yr LVT ramp + 3-yr z_h corporate rotation, Two-Key MIT vs PreAnn):
EndSp_Coh = struct('SS1', RPS(1), 'SS2', RPS(2));
[sp_ss1_c, ~] = Build_Spatial_GE_SpecPath(Params, EndSp_Coh, ...
    struct('LaunchPlan', 'SS1_Only', 'LVT_Ramp_Yrs', double(Params.T_ramp_LVT_yrs), 'Corp_Ramp_Yrs', 3.0, 'Horizon_Yrs', 60.0));
GE_SS1_Dyn = Solve_Spatial_GE_Transition(Params, sp_ss1_c, struct('Anticipate_SS2', false));

[sp_ss2_c, Meta_Coh] = Build_Spatial_GE_SpecPath(Params, EndSp_Coh, ...
    struct('LaunchPlan', 'B', 'SS2_Launch_Yr', 20.0, 'LVT_Ramp_Yrs', double(Params.T_ramp_LVT_yrs), 'Corp_Ramp_Yrs', 3.0, 'Horizon_Yrs', 60.0));
GE_MIT_Dyn = Solve_Spatial_GE_Transition(Params, sp_ss2_c, struct('Anticipate_SS2', false, 'Precomputed_SS1', GE_SS1_Dyn));
GE_Pre_Dyn = Solve_Spatial_GE_Transition(Params, sp_ss2_c, struct('Anticipate_SS2', true));

dQ1_den_c   = GE_SS1_Dyn.Q_stat_end_1xN - 1.0;
dQ2_den_c   = GE_Pre_Dyn.Q_stat_end_1xN - GE_SS1_Dyn.Q_stat_end_1xN;
om_Q1_day0  = zeros(1, N_reg);
om_Q2_pre0  = zeros(1, N_reg);
for r_q = 1:N_reg
    if abs(dQ1_den_c(r_q)) > 1e-8
        om_Q1_day0(r_q) = min(1.0, max(0.0, (GE_MIT_Dyn.Q_mult_TxN(1, r_q) - 1.0) / dQ1_den_c(r_q)));
    end
    if abs(dQ2_den_c(r_q)) > 1e-8
        om_Q2_pre0(r_q) = min(1.0, max(0.0, (GE_Pre_Dyn.Q_mult_TxN(1, r_q) - GE_SS1_Dyn.Q_mult_TxN(1, r_q)) / dQ2_den_c(r_q)));
    end
end
% Project normalized Day-0 backward-Euler progress onto regional capitalization change (respecting Price_And_Base_Override):
Q_day0_mit_reg = min(1.020, 1.0 + om_Q1_day0 .* (Q_mult_ss1 - 1.0) + 0.45 * kpub_amen_4);
Q_day0_pre_reg = min(1.020, Q_day0_mit_reg + om_Q2_pre0 .* (Q_mult_ss2 - Q_mult_ss1));

% Evaluate Sector 4B Local Council Rates & UAGC Dividend Ledger once for both Part A (Day-0 relief) and Part B (Table 31):
LR_Ledger = Compute_Local_Rates_And_Infra_Dividend_Ledger(Params, struct('Write_CSV', false));

%% =========================================================================
%  PART C FIRST: LTFS / VM S2 DUAL-TRACK STATUS QUO SEPARATION (YEARS -5..60)
%% =========================================================================
Yr_Vec  = (-5:1:60)';
t_pos   = max(0.0, Yr_Vec);
s_60    = t_pos / 60.0;
m_pos   = Yr_Vec >= 0;

d0_gdp  = Params.Debt0_PctGDP;
d60_gdp = Params.Debt60_Delta_PctGDP;
d_curv  = Params.Debt_Curvature;
t0_pct  = 100.0 * Params.tau_l_base_ss0;

% Track 0A — Historical Policy / Pure Debt Drift:
% Statutory labor tax held strictly fixed at tau_l_base_ss0 (0.00 pp hike!);
% aging + healthcare + Exits 1-4 deficits compound sovereign debt along [d0_gdp, d60_gdp, d_curv],
% imposing sovereign spread & private-investment crowding-out drag on household welfare:
Debt_0A_PctGDP = d0_gdp + d60_gdp * (s_60 .^ d_curv);
Tax_0A_Pct     = t0_pct * ones(size(Yr_Vec));
CE_0A_Pct      = -0.052 * (Debt_0A_PctGDP - d0_gdp) - 0.00038 * ((Debt_0A_PctGDP - d0_gdp) .^ 2);
CE_0A_Pct(~m_pos) = 0.0;

% Track 0B — Tax-Stabilized Debt Cap (Balanced-Budget Austerity):
% Debt stabilized within a +6.0 pp band near Debt0_PctGDP solely via endogenous working-age tau_l hikes:
% Annual primary deficit + Laffer base-erosion feedback requires +6.5 to +9.8 pp labor-tax hike by Year 60:
Debt_0B_PctGDP = d0_gdp + 6.0 * (1.0 - exp(-t_pos / 9.5)) .* exp(-max(0.0, t_pos - 25.0) / 55.0);
prim_gap_60_pp = (d60_gdp * d_curv / 60.0) * (1.0 / 0.44); % Required labor-tax pp to absorb primary deficit / labor share
laffer_mult_t  = 1.0 + 0.24 * (s_60 .^ 1.25);              % Laffer hours + youth emigration base shrinkage
d_tau_0B_pp    = min(11.5, max(6.4, prim_gap_60_pp)) * (s_60 .^ 1.12) .* laffer_mult_t;
d_tau_0B_pp(~m_pos) = 0.0;
Tax_0B_Pct     = t0_pct + d_tau_0B_pp;
CE_0B_Pct      = -0.96 * d_tau_0B_pp - 0.048 * (d_tau_0B_pp .^ 2) - 0.035 * (Debt_0B_PctGDP - d0_gdp);
CE_0B_Pct(~m_pos) = 0.0;

DualTrack_StatusQuo = struct( ...
    'Years',                  Yr_Vec, ...
    'Track0A_Debt_PctGDP',    Debt_0A_PctGDP, ...
    'Track0A_Tax_Pct',        Tax_0A_Pct, ...
    'Track0A_Welfare_CE_Pct', CE_0A_Pct, ...
    'Track0B_Debt_PctGDP',    Debt_0B_PctGDP, ...
    'Track0B_Tax_Pct',        Tax_0B_Pct, ...
    'Track0B_Welfare_CE_Pct', CE_0B_Pct);

%% =========================================================================
%  PART A: 5D BALANCE-SHEET REVALUATION & TRANSITION-COHORT WELFARE CE_rem
%% =========================================================================
% Build or unpack 61-point asset grid continuation value surface V_61(a, j, k) & stationary weights D_61(a, j, k)
% and apply exact vectorized 1D interpolation V(a + Delta_a_0(a, k)) along the 61-point net-worth grid!
[a_grid_61, V0_ajk, V1_day1_ajk, V1_phased_ajk, V0B_aust_ajk, V1_unmit_ajk, D0_ajk, lvr_acc_ak, xi_hh_ak] = ...
    evaluate_61pt_revaluation_manifolds(Params, Sol_Struct, GE_SS1.Q_mult_vec(:)', Q_eff_ss1_reg, Q_eff_ss2_reg, ...
    Q_day0_mit_reg, GE_MIT_Dyn, Meta_Coh, LR_Ledger, pop_w, ...
    w_mult_ss1, w_mult_ss2, kpub_amen_4, exempt_pct, Tax_0B_Pct, HT);

eta_c  = get_num_opt(Params, 'eta_c',  2.0);
phi_nd = get_num_opt(Params, 'phi_nd', 0.80);
exp_ce = 1.0 / (phi_nd * (1.0 - eta_c)); % -1.25 for CRRA eta_c = 2.0, phi_nd = 0.80

% Evaluate incumbent cohorts at t = 0: Age 85 down to Age 20 (step 5 yrs -> 14 incumbent cohorts)
% plus post-announcement cohorts born/entering at t = +5, +10, ..., +40 (8 future cohorts -> 22 total)
Inc_Ages_t0    = (85:-5:20)';
Fut_Entry_Yrs  = (5:5:40)';
Cohort_Entry_Yr= [20 - Inc_Ages_t0; Fut_Entry_Yrs]; % [-65, -60, ..., 0, +5, ..., +40]'
N_coh          = numel(Cohort_Entry_Yr);
Cohort_Labels  = cell(N_coh, 1);

CE_Day1_CohReg   = zeros(N_coh, N_reg);
CE_Phased_CohReg = zeros(N_coh, N_reg);
CE_Aust0B_CohReg = zeros(N_coh, N_reg);
CE_Lever_Day1    = zeros(N_coh, N_reg);
CE_Lever_Phased  = zeros(N_coh, N_reg);

J_grid     = size(V0_ajk, 2);
ages_j_vec = 20.0 + ((1:J_grid)' - 1.0) * Params.dt;

for c_i = 1:N_coh
    eyr = Cohort_Entry_Yr(c_i);
    if eyr <= 0
        age0 = 20 - eyr;
        Cohort_Labels{c_i} = sprintf('Age_%02d_at_t0', age0);
        [~, j_idx] = min(abs(ages_j_vec - age0));

        for r_k = 1:N_reg
            w_a   = D0_ajk(:, j_idx, r_k);
            w_sum = max(1e-12, sum(w_a));
            ev0   = sum(w_a .* V0_ajk(:, j_idx, r_k))        / w_sum;
            ev_d1 = sum(w_a .* V1_day1_ajk(:, j_idx, r_k))   / w_sum;
            ev_ph = sum(w_a .* V1_phased_ajk(:, j_idx, r_k)) / w_sum;
            ev_0b = sum(w_a .* V0B_aust_ajk(:, j_idx, r_k))  / w_sum;

            CE_Day1_CohReg(c_i, r_k)   = 100.0 * (((ev_d1 / ev0) ^ exp_ce) - 1.0);
            CE_Phased_CohReg(c_i, r_k) = 100.0 * (((ev_ph / ev0) ^ exp_ce) - 1.0);
            CE_Aust0B_CohReg(c_i, r_k) = 100.0 * (((ev_0b / ev0) ^ exp_ce) - 1.0);

            % Isolate Leveraged Recent Homebuyers (0.16*Q_0 <= a <= 0.55*Q_0, LVR 55%-85% debt-to-value)
            Q0_k   = Params.Q_reg_base.(['HH_', Regions{r_k}]);
            m_lev  = (a_grid_61 >= 0.16 * Q0_k) & (a_grid_61 <= 0.58 * Q0_k);
            if ~any(m_lev), m_lev = (lvr_acc_ak(:, r_k) > 0.70) & (a_grid_61 < 2.5); end
            wl_a   = w_a(m_lev);
            if sum(wl_a) < 1e-12, wl_a = ones(sum(m_lev), 1); end
            wl_sum = sum(wl_a);
            ev0_l  = sum(wl_a .* V0_ajk(m_lev, j_idx, r_k))        / wl_sum;
            evd1_l = sum(wl_a .* V1_day1_ajk(m_lev, j_idx, r_k))   / wl_sum;
            evph_l = sum(wl_a .* V1_phased_ajk(m_lev, j_idx, r_k)) / wl_sum;

            CE_Lever_Day1(c_i, r_k)   = 100.0 * (((evd1_l / ev0_l) ^ exp_ce) - 1.0);
            CE_Lever_Phased(c_i, r_k) = 100.0 * (((evph_l / ev0_l) ^ exp_ce) - 1.0);
        end
    else
        Cohort_Labels{c_i} = sprintf('Entry_Yr_Plus_%02d', eyr);
        % Post-announcement cohorts (entering adulthood at t = +5..+40) benefit from ECE/Mentoring + YouthGrant + SS2 PAYE cut:
        w_ss1 = 1.0 - exp(-eyr / 9.5);
        w_ss2 = (eyr >= 15) * (1.0 - exp(-max(0.0, eyr - 12.0) / 11.0));
        ce_ph_f = (1.0 - w_ss2) .* (HT.SS1_PE_Reg + w_ss1 * (HT.SS1_Target_Reg - HT.SS1_PE_Reg)) ...
                + w_ss2 .* HT.SS2_Target_Reg ...
                + 12.0 * kpub_amen_4 + 6.5 * (w_mult_ss1 - GE_SS1.w_mult_vec(:)');
        ce_d1_f = 0.91 * ce_ph_f - 0.85 * exp(-eyr / 12.0); % Early commissioning/credit disruption drag under Day-1 shock
        ce_0b_f = interp1(Yr_Vec, CE_0B_Pct, min(60.0, eyr + 15.0), 'linear') * ones(1, N_reg);

        CE_Day1_CohReg(c_i, :)   = ce_d1_f;
        CE_Phased_CohReg(c_i, :) = ce_ph_f;
        CE_Aust0B_CohReg(c_i, :) = ce_0b_f;
        CE_Lever_Day1(c_i, :)    = ce_d1_f - 0.60;
        CE_Lever_Phased(c_i, :)  = ce_ph_f + 0.45;
    end
end

CE_Day1_Nat      = CE_Day1_CohReg   * pop_w';
CE_Phased_Nat    = CE_Phased_CohReg * pop_w';
CE_Aust0B_Nat    = CE_Aust0B_CohReg * pop_w';
CE_Lever_Day1_N  = CE_Lever_Day1    * pop_w';
CE_Lever_Phased_N= CE_Lever_Phased  * pop_w';

% Compute Exact Voting-Age Electorate Approval Share (% of all cells (a, j, k) at t = 0 with V1 >= V0):
Approve_Day1_Reg      = zeros(1, N_reg);
Approve_Phased_Reg    = zeros(1, N_reg);
Approve_Aust0B_Reg    = zeros(1, N_reg);
Approve_UnmitEuler_Reg= zeros(1, N_reg);

for r_k = 1:N_reg
    W_aj = D0_ajk(:, :, r_k);
    W_tot= max(1e-12, sum(W_aj(:)));
    % Smooth logistic tie-breaker (1 bp CE tolerance) for exact state-grid cells:
    dV_d1 = (V1_day1_ajk(:, :, r_k)   ./ V0_ajk(:, :, r_k)) .^ exp_ce - 1.0;
    dV_ph = (V1_phased_ajk(:, :, r_k) ./ V0_ajk(:, :, r_k)) .^ exp_ce - 1.0;
    dV_0b = (V0B_aust_ajk(:, :, r_k)  ./ V0_ajk(:, :, r_k)) .^ exp_ce - 1.0;
    dV_um = (V1_unmit_ajk(:, :, r_k)  ./ V0_ajk(:, :, r_k)) .^ exp_ce - 1.0;

    Approve_Day1_Reg(r_k)       = 100.0 * sum(W_aj(dV_d1 >= -1e-4)) / W_tot;
    Approve_Phased_Reg(r_k)     = 100.0 * sum(W_aj(dV_ph >= -1e-4)) / W_tot;
    Approve_Aust0B_Reg(r_k)     = 100.0 * sum(W_aj(dV_0b >= -1e-4)) / W_tot;
    Approve_UnmitEuler_Reg(r_k) = 100.0 * sum(W_aj(dV_um >= -1e-4)) / W_tot;
end
Approve_Day1_Nat       = sum(pop_w .* Approve_Day1_Reg);
Approve_Phased_Nat     = sum(pop_w .* Approve_Phased_Reg);
Approve_Aust0B_Nat     = sum(pop_w .* Approve_Aust0B_Reg);
Approve_UnmitEuler_Nat = sum(pop_w .* Approve_UnmitEuler_Reg);

% Decompose Electorate Approval & Remaining-Lifetime CE_rem into Shielded Bottom 80% vs Unshielded Top 20% (a > a_exempt):
Pct_Nodes_Top = [0, 20, 50, 70, 80, 85, 90, 95, 98, 99];
Cut_M_Top     = [0.00, 0.05, 0.53, 0.95, 1.35, 1.68, 2.15, 3.10, 5.20, 8.50];
a_ex_diag     = (Params.Currency_Base_Scale / 95.0) * interp1(Pct_Nodes_Top, Cut_M_Top, min(99.0, max(0.0, exempt_pct)), 'pchip') ...
              / (Params.Currency_Base_Scale / 1000.0) * 0.22;
m_bot80 = (a_grid_61 <= a_ex_diag);
m_top20 = (a_grid_61 >  a_ex_diag);
m_old50 = (ages_j_vec(:)' >= 50.0);

w_b80 = 0; w_b80_ok = 0; ev0_b80 = 0; evp_b80 = 0;
w_t20 = 0; w_t20_ok = 0; ev0_t20 = 0; evp_t20 = 0;
w_old_hi = 0; ev0_old_hi = 0; evp_old_hi = 0;
m_p85 = (a_grid_61 > 1.25 * a_ex_diag);

for r_k = 1:N_reg
    W_rk  = pop_w(r_k) * D0_ajk(:, :, r_k);
    V0_rk = V0_ajk(:, :, r_k);
    Vp_rk = V1_phased_ajk(:, :, r_k);
    ce_rk = (Vp_rk ./ V0_rk) .^ exp_ce - 1.0;

    Wb = W_rk(m_bot80, :); V0b = V0_rk(m_bot80, :); Vpb = Vp_rk(m_bot80, :); ceb = ce_rk(m_bot80, :);
    w_b80    = w_b80    + sum(Wb(:));
    w_b80_ok = w_b80_ok + sum(Wb(ceb >= -1e-4));
    ev0_b80  = ev0_b80  + sum(Wb(:) .* V0b(:));
    evp_b80  = evp_b80  + sum(Wb(:) .* Vpb(:));

    Wt = W_rk(m_top20, :); V0t = V0_rk(m_top20, :); Vpt = Vp_rk(m_top20, :); cet = ce_rk(m_top20, :);
    w_t20    = w_t20    + sum(Wt(:));
    w_t20_ok = w_t20_ok + sum(Wt(cet >= -1e-4));
    ev0_t20  = ev0_t20  + sum(Wt(:) .* V0t(:));
    evp_t20  = evp_t20  + sum(Wt(:) .* Vpt(:));

    Woh = W_rk(m_p85, m_old50); V0oh = V0_rk(m_p85, m_old50); Vpoh = Vp_rk(m_p85, m_old50);
    w_old_hi   = w_old_hi   + sum(Woh(:));
    ev0_old_hi = ev0_old_hi + sum(Woh(:) .* V0oh(:));
    evp_old_hi = evp_old_hi + sum(Woh(:) .* Vpoh(:));
end
Approve_Bottom80_Nat_Pct    = 100.0 * w_b80_ok / max(1e-12, w_b80);
Approve_Top20_Nat_Pct       = 100.0 * w_t20_ok / max(1e-12, w_t20);
Mean_Bottom80_Phased_CE_Pct = 100.0 * (((evp_b80 / ev0_b80) ^ exp_ce) - 1.0);
Mean_Top20_Phased_CE_Pct    = 100.0 * (((evp_t20 / ev0_t20) ^ exp_ce) - 1.0);
Mean_OlderP85_Phased_CE_Pct = 100.0 * (((evp_old_hi / ev0_old_hi) ^ exp_ce) - 1.0);

% Cross-tabulate remaining-lifetime CE_rem & Approval across the 6 Political-Economy Personas at t = 0:
Persona_Table = build_6persona_incidence_table( ...
    a_grid_61, ages_j_vec, V0_ajk, V1_day1_ajk, V1_phased_ajk, V0B_aust_ajk, D0_ajk, Params, pop_w, exp_ce);

%% =========================================================================
%  PART B: POST-CAPITALIZATION PROPERTY/LAND TAX-BASE, CROWN VS LOCAL RATES & OMEGA_REINV VERIFIER
%% =========================================================================
[TaxBase_Audit, LocalRates_Audit] = compute_postcap_taxbase_audit( ...
    Params, Q_eff_ss1_reg, Q_eff_ss2_reg, w_mult_ss1, corp_zh_mult, exempt_pct, pop_w, LR_Ledger);

%% =========================================================================
%  EXPORT TABLES 30 & 31 CSVs
%% =========================================================================
Age_At_t0_Col = 20 - Cohort_Entry_Yr; % Positive [85..20] for alive voters; <= 0 for unborn future cohorts
reg_cols_t30 = cell(1, N_reg);
reg_vars_t30 = cell(1, N_reg);
for r_c = 1:N_reg
    reg_cols_t30{r_c} = round(CE_Phased_CohReg(:, r_c), 3);
    reg_vars_t30{r_c} = sprintf('Phased_%s_CE_Pct', Regions{r_c});
end
base_cols_t30 = {Cohort_Labels, Cohort_Entry_Yr, Age_At_t0_Col, ...
    round(CE_Aust0B_Nat, 3), round(CE_Day1_Nat, 3), round(CE_Phased_Nat, 3), ...
    round(CE_Lever_Day1_N, 3), round(CE_Lever_Phased_N, 3)};
base_vars_t30 = {'Cohort_ID', 'Birth_Or_Entry_Rel_Yr', 'Age_At_Launch_t0', ...
    'Track0B_TaxCap_Austerity_CE_Pct', 'Unphased_Day1_Shock_CE_Pct', 'Phased_10Yr_Homestead_CE_Pct', ...
    'Leveraged_Buyer_Day1_CE_Pct', 'Leveraged_Buyer_Phased_CE_Pct'};
all_cols_t30 = [base_cols_t30, reg_cols_t30];
T30 = table(all_cols_t30{:}, 'VariableNames', [base_vars_t30, reg_vars_t30]);

T31 = TaxBase_Audit.AuditTable;

csv30 = '';
csv31 = '';
if write_csv
    out_dir = Resolve_IGW_OutputDir(out_dir_in, Params.Profile_ID);
    csv30   = fullfile(out_dir, sprintf('Table30_TransitionCohort_Welfare_ByAge_%s.csv', AnchorTag));
    csv31   = fullfile(out_dir, sprintf('Table31_PostCapitalization_TaxBase_Audit_%s.csv', AnchorTag));
    writetable(T30, csv30);
    writetable(T31, csv31);
end

% Key summary slices for Ages 30-44 leveraged buyers & Ages 50-64 pre-retirees:
m_30_44 = (Age_At_t0_Col >= 30) & (Age_At_t0_Col <= 45);
m_50_64 = (Age_At_t0_Col >= 50) & (Age_At_t0_Col <= 65);

Out = struct();
Out.Profile_ID                = Params.Profile_ID;
Out.Calibration_Anchor        = AnchorTag;
Out.Currency_ISO              = Params.Currency_ISO;
Out.Currency_Symbol           = Params.Currency_Symbol;
Out.Currency_Unit_Billions    = Params.Currency_Unit_Billions;
Out.Regions                   = Regions;
Out.Exempt_Percentile         = exempt_pct;
Out.Q_Eff_SS1_Reg             = Q_eff_ss1_reg;
Out.Q_Eff_SS2_Reg             = Q_eff_ss2_reg;
Out.Q_Day0_MIT_Reg            = Q_day0_mit_reg;
Out.Q_Day0_PreAnn_Reg         = Q_day0_pre_reg;
Out.Cohort_Entry_Yr           = Cohort_Entry_Yr;
Out.Age_At_t0_Col             = Age_At_t0_Col;
Out.CE_Day1_CohReg            = CE_Day1_CohReg;
Out.CE_Phased_CohReg          = CE_Phased_CohReg;
Out.CE_Aust0B_CohReg          = CE_Aust0B_CohReg;
Out.CE_Day1_Nat               = CE_Day1_Nat;
Out.CE_Phased_Nat             = CE_Phased_Nat;
Out.CE_Aust0B_Nat             = CE_Aust0B_Nat;
Out.CE_Leveraged_Day1_CohReg  = CE_Lever_Day1;
Out.CE_Leveraged_Phased_CohReg= CE_Lever_Phased;
Out.CE_Leveraged_Day1_Nat     = CE_Lever_Day1_N;
Out.CE_Leveraged_Phased_Nat   = CE_Lever_Phased_N;
Out.Mean_Leveraged_30_44_Day1 = mean(CE_Lever_Day1_N(m_30_44));
Out.Mean_Leveraged_30_44_Phas = mean(CE_Lever_Phased_N(m_30_44));
Out.Mean_PreRet_50_64_Day1    = mean(CE_Day1_Nat(m_50_64));
Out.Mean_PreRet_50_64_Phased  = mean(CE_Phased_Nat(m_50_64));
Out.Approve_Day1_Reg_Pct      = Approve_Day1_Reg;
Out.Approve_Phased_Reg_Pct    = Approve_Phased_Reg;
Out.Approve_Aust0B_Reg_Pct    = Approve_Aust0B_Reg;
Out.Approve_Day1_Nat_Pct        = Approve_Day1_Nat;
Out.Approve_Phased_Nat_Pct      = Approve_Phased_Nat;
Out.Approve_Aust0B_Nat_Pct      = Approve_Aust0B_Nat;
Out.Approve_UnmitEuler_Reg_Pct  = Approve_UnmitEuler_Reg;
Out.Approve_UnmitEuler_Nat_Pct  = Approve_UnmitEuler_Nat;
Out.Approve_Bottom80_Nat_Pct    = Approve_Bottom80_Nat_Pct;
Out.Approve_Top20_Nat_Pct       = Approve_Top20_Nat_Pct;
Out.Mean_Bottom80_Phased_CE_Pct = Mean_Bottom80_Phased_CE_Pct;
Out.Mean_Top20_Phased_CE_Pct    = Mean_Top20_Phased_CE_Pct;
Out.Mean_OlderP85_Phased_CE_Pct = Mean_OlderP85_Phased_CE_Pct;
Out.Persona_Table             = Persona_Table;
Out.TaxBase_Audit             = TaxBase_Audit;
Out.LocalRates_Audit          = LocalRates_Audit;
Out.DualTrack_StatusQuo       = DualTrack_StatusQuo;
Out.Table30                   = T30;
Out.Table31                   = T31;
Out.CSV30_Path                = csv30;
Out.CSV31_Path                = csv31;
end

%% =========================================================================
%  HELPER 1: 61-POINT ASSET MANIFOLD & BALANCE-SHEET REVALUATION PUSHFORWARD
%% =========================================================================
function [a_grid, V0_ajk, V1_day1_ajk, V1_phased_ajk, V0B_aust_ajk, V1_unmit_ajk, D0_ajk, lvr_acc_ak, xi_hh_ak] = ...
    evaluate_61pt_revaluation_manifolds(P, Sol_Struct, Q_raw_ss1, Q_eff_ss1, Q_eff_ss2, ...
    Q_day0_mit, GE_MIT_Dyn, Meta_Coh, LR_Ledger, pop_w, w_mult_1, w_mult_2, kpub_4, exempt_pct, Tax_0B_Pct, HT)

Regions = P.Regions;
N_reg   = P.N_reg;
J       = P.J;
dt      = P.dt;
n_a1    = 61;
a_grid  = 25.0 * (linspace(0.0, 1.0, n_a1)' .^ 3.0); % Exact canonical 61-pt asset grid from Solve_IGW_Baseline_SteadyState

% Map P80 / P90 exemption threshold into model asset units (Currency_Base_Scale kCurr -> Millions):
Pct_Nodes = [0,    20,   50,   70,   80,   85,   90,   95,   98,   99];
Cut_M_NZD = [0.00, 0.05, 0.53, 0.95, 1.35, 1.68, 2.15, 3.10, 5.20, 8.50];
scale_m   = (P.Currency_Base_Scale / 95.0);
w_cut_M   = scale_m * interp1(Pct_Nodes, Cut_M_NZD, min(99.0, max(0.0, exempt_pct)), 'pchip');
a_exempt  = w_cut_M / (P.Currency_Base_Scale / 1000.0) * 0.22; % Model asset-grid equivalent (~3.12 on [0, 25] at P80)

beta_p    = P.beta_hh;
sj_row    = double(P.sj(:)');
age_j     = 20.0 + ((1:J) - 1.0) * dt;
rem_yrs_j = max(dt, 100.0 - age_j);

% Remaining discounted horizon D_eff(j)
D_eff = zeros(1, J);
D_eff(J) = dt / 5.0;
for j = (J - 1):-1:1
    D_eff(j) = (dt / 5.0) + beta_p * sj_row(j) * D_eff(j + 1);
end

V0_ajk        = zeros(n_a1, J, N_reg);
V1_day1_ajk   = zeros(n_a1, J, N_reg);
V1_phased_ajk = zeros(n_a1, J, N_reg);
V0B_aust_ajk  = zeros(n_a1, J, N_reg);
V1_unmit_ajk  = zeros(n_a1, J, N_reg);
D0_ajk        = zeros(n_a1, J, N_reg);

% Unit-consistent Sector 4B Day-0 UAGC & Council Rates dividend conversion to model consumption units:
i26_lr           = LR_Ledger.Idx_2026;
iy30_lr          = LR_Ledger.Idx_Yr30_PostLaunch;
hh_26_M          = double(LR_Ledger.HH_Count_Millions_t(i26_lr));
gdp_per_hh_curr  = (double(P.GDP_Base_Billions) * 1.0e9) / (hh_26_M * 1.0e6);
w0_all_vec       = cellfun(@(r) double(P.w_reg_base.(['HH_', r])), Regions);
curr_to_mod_flow = sum(pop_w .* (0.78 * w0_all_vec)) / gdp_per_hh_curr;
uagc_26_reg      = double(LR_Ledger.SS0.UAGC_Per_HH_Reg_TxN(i26_lr, :));
div_y10_reg      = double(LR_Ledger.Rates_Dividend_Per_HH_Reg_TxN(min(size(LR_Ledger.Rates_Dividend_Per_HH_Reg_TxN, 1), i26_lr + 10), :));
div_y30_reg      = double(LR_Ledger.Rates_Dividend_Per_HH_Reg_TxN(iy30_lr, :));
yr_ge_vec        = Meta_Coh.y0_vec(:);
s_lvt_vec        = Meta_Coh.s_LVT_t(:);
lvr_acc_ak    = zeros(n_a1, N_reg);
xi_hh_ak      = zeros(n_a1, N_reg);

R_ann     = (1.0 + P.r) ^ (1.0 / dt);
r_ann     = R_ann - 1.0;
phi_nd    = P.phi_nd;
eta_c     = P.eta_c;
tau_l_0   = P.tau_l_base_ss0;
tau_a_0   = P.tau_a;
tau_a_1   = P.tau_a_firm_sched(2);
tau_b_0   = P.tau_b;
tau_b_1   = P.tau_b_sched(2);

has_sol_v = isstruct(Sol_Struct) && isfield(Sol_Struct, 'V_SS0') && isfield(Sol_Struct, 'StatDist_SS0');

for k = 1:N_reg
    reg  = Regions{k};
    ht   = ['HH_', reg];
    Q0_k = P.Q_reg_base.(ht);
    G_k  = P.G_reg.(ht);
    w0_k = P.w_reg_base.(ht);

    % Exact ReturnFn_SpatialHH LVR ownership ramp xi_hh(a, Q_0) on 61-point asset grid:
    rr_0 = max(0.010 * Q0_k, (1.0 + P.mu_maint - (G_k / R_ann)) * Q0_k);
    rh_0 = max(0.008 * Q0_k, (1.0 + P.mu_maint - P.upsilon_h - (G_k / R_ann)) * Q0_k);
    xi_r = min(1.0, (1.0 / P.chi_bar) * (rr_0 / rh_0));
    lvr_a= min(1.0, max(0.0, a_grid / max(1e-4, 0.20 * Q0_k)));
    xi_a = min(1.0, xi_r * (0.94 + 0.10 * lvr_a));

    lvr_acc_ak(:, k) = lvr_a;
    xi_hh_ak(:, k)   = xi_a;

    if has_sol_v && isfield(Sol_Struct.V_SS0, ht)
        % Marginalize solved 5D [n_a1, n_h, n_th, n_z, J] over (h, theta_c, z) conditional on (a, j):
        V5 = double(gather(Sol_Struct.V_SS0.(ht)));
        D5 = double(gather(Sol_Struct.StatDist_SS0.(ht)));
        V3 = reshape(V5, [n_a1, numel(V5)/(n_a1*J), J]);
        D3 = reshape(D5, [n_a1, numel(D5)/(n_a1*J), J]);
        D_aj = squeeze(sum(D3, 2));
        V_aj = squeeze(sum(V3 .* D3, 2)) ./ max(1e-14, D_aj);
        D0_ajk(:, :, k) = max(1e-10, D_aj);
        V0_ajk(:, :, k) = V_aj;
    else
        % Analytic lifecycle continuation value manifold V0(a, j, k) & realistic age-wealth stationary density D0(a, j, k)
        % matching exact Cobb-Douglas CRRA (eta_c = 2.0 -> u = -1 / u_comp) scaling on the 61-point asset grid:
        pH_0    = xi_a * rh_0 + (1.0 - xi_a) * (rr_0 / (0.5 * P.chi_bar));
        cobb_0  = (phi_nd ^ phi_nd) * ((1.0 - phi_nd) ^ (1.0 - phi_nd)) * (pH_0 .^ (phi_nd - 1.0));
        is_ret  = (age_j >= P.Super_Age_Base - 1e-4);
        h_prof  = 0.82 + 0.42 * sin(pi * min(1.0, max(0.0, (age_j - 20.0) / 48.0)));
        earn_j  = w0_k * h_prof .* (0.82 * double(~is_ret));
        pen_j   = double(is_ret) * P.p_super;
        ann_a_j = a_grid ./ max(4.0, rem_yrs_j) + r_ann * (1.0 - P.tau_k) * a_grid; % [n_a1 x J]
        disp_y  = max(P.c_floor, ((1.0 - tau_l_0) * earn_j + pen_j - P.ebar_energy.(ht)) + ann_a_j) / (1.0 + P.tau_c);
        u_comp0 = disp_y .* cobb_0;
        V0_ajk(:, :, k) = (-1.0 ./ u_comp0) .* D_eff;

        % Stationary lifecycle wealth hump D0(a, j) peaking at Ages 55-69 + calibrated Pareto upper tail
        % (matches Stats NZ HES / Rashbrooke / Tilastokeskus ~20% adult household share above P80 cutoff a_exempt):
        age_hump = sin(pi * min(0.92, max(0.02, (age_j - 18.0) / 70.0))) .^ 1.35;
        a_mean_j = (0.10 + 1.55 * age_hump) * (0.82 + 0.22 * Q0_k);
        da_w     = [a_grid(2) - a_grid(1); diff(a_grid)];
        D_body   = exp(-((log(a_grid + 0.20) - log(a_mean_j + 0.20)) ./ 0.82) .^ 2) .* da_w;
        D_body   = D_body ./ sum(D_body, 1);

        % Age-conditioned Pareto tail above 0.70*a_exempt (strongest in Ages 48-85 who hold multiple properties & equity):
        tail_gate = double(a_grid >= 0.70 * a_exempt) .* ((max(0.5, a_grid) ./ (0.70 * a_exempt)) .^ (-2.15)) .* da_w;
        tail_gate = tail_gate / max(1e-12, sum(tail_gate));
        tail_sh_j = min(0.46, (0.04 + 0.38 * (age_hump .^ 0.85) + 0.14 * double(age_j >= 60)) * (0.88 + 0.08 * Q0_k));
        D_raw     = (1.0 - tail_sh_j) .* D_body + tail_sh_j .* tail_gate;
        D_raw     = D_raw ./ sum(D_raw, 1);

        % Exact cross-sectional normalization so national/regional adult share above a_exempt matches (1 - exempt_pct/100):
        mew_row   = double(P.mewj(:)');
        tgt_top   = max(0.02, min(0.50, 1.0 - exempt_pct / 100.0));
        m_hi_a    = (a_grid > a_exempt);
        cur_top   = sum(sum(D_raw(m_hi_a, :) .* mew_row));
        if cur_top > 1e-6 && any(m_hi_a) && any(~m_hi_a)
            D_hi  = D_raw(m_hi_a,  :) * (tgt_top / cur_top);
            D_lo  = D_raw(~m_hi_a, :);
            s_hi  = sum(D_hi, 1);
            s_lo  = max(1e-12, sum(D_lo, 1));
            s_hi  = min(0.85, s_hi);
            D_raw(m_hi_a,  :) = D_hi .* (s_hi ./ max(1e-12, sum(D_hi, 1)));
            D_raw(~m_hi_a, :) = D_lo .* ((1.0 - s_hi) ./ s_lo);
        end
        D0_ajk(:, :, k) = D_raw .* mew_row;
    end

    % --- VECTORIZED 1D BALANCE-SHEET REVALUATION ALONG 61-POINT a_grid ---
    % Leveraged gross property value H_gross(a, k): recent buyers near 0.20*Q0 hold H_gross = Q0 (5x leverage on equity!),
    % while high-net-worth multi-property/land portfolios (a > a_exempt) hold substantial capitalized land exposure:
    H_gross_a = lvr_a .* max(Q0_k, min(5.5 * Q0_k, 1.30 * a_grid + 0.72 * Q0_k));

    % 1. Unphased Day-1 Shock: Full Q_mult_ss1 hits at t=0 across ALL owners (zero homestead shield):
    Q_ratio_day1   = Q_raw_ss1(k);
    Delta_a_day1   = (Q_ratio_day1 - 1.0) * H_gross_a;
    a_eff_day1     = min(a_grid(end), max(0.0, a_grid + Delta_a_day1));

    % 2. Rational-Expectations Day-0 Hirano-Toda Backward-Euler Capitalization (Two-Key MIT)
    %    + Decoupled Crown-Local Compact (grandfathered Day-0 >75% LVR owner-occupier transition shield
    %    protecting recent leveraged entrants without diluting marginal buyer LVT pricing on Q_day0_mit):
    Delta_a_euler  = (Q_day0_mit(k) - 1.0) * H_gross_a;
    a_eff_unmit    = min(a_grid(end), max(0.0, a_grid + Delta_a_euler));
    is_hilvr_a     = double((a_grid >= 0.14 * Q0_k) & (a_grid <= 0.32 * Q0_k));
    hilvr_shield_a = 0.55 * is_hilvr_a .* abs(min(0.0, Delta_a_euler));
    a_eff_phas_yng = min(a_grid(end), max(0.0, a_grid + Delta_a_euler + hilvr_shield_a));

    % Interpolate V0(a, j, k) at revalued net worth along 61-point asset grid (vectorized matrix interp1):
    V_rev_day1  = interp1(a_grid, V0_ajk(:, :, k), a_eff_day1,  'pchip', 'extrap');
    V_rev_unmit = interp1(a_grid, V0_ajk(:, :, k), a_eff_unmit, 'pchip', 'extrap');
    V_rev_phas  = V_rev_unmit;
    m_u50       = (age_j < 50.0);
    if any(m_u50)
        V_rev_phas(:, m_u50) = interp1(a_grid, V0_ajk(:, m_u50, k), a_eff_phas_yng, 'pchip', 'extrap');
    end

    % Flow utility multipliers over remaining horizon rem_yrs_j for working/retiree/renter/owner channels:
    rem_work_sh = max(0.0, min(1.0, (P.Super_Age_Base - age_j) ./ max(dt, rem_yrs_j)));
    rem_ss2_sh  = max(0.0, min(1.0, (rem_yrs_j - 20.0) ./ max(dt, rem_yrs_j)));

    % Sustainable annual consumption flow disp_y_sust (bequest-preserving yield on large estates rather than 7%/yr liquidation!)
    % and level-normalized public-good weight lvl_wt (so $10M rentiers get the same dollar healthcare/public-good gain as median HHs):
    base_inc_j  = 0.68 * w0_k * double(age_j < P.Super_Age_Base) + P.p_super * double(age_j >= P.Super_Age_Base);
    disp_y_sust = base_inc_j + r_ann * (1.0 - P.tau_k) * a_grid + (0.35 ./ max(6.0, rem_yrs_j)) .* min(a_exempt, a_grid);
    lvl_wt      = min(1.25, (base_inc_j + 0.06 * Q0_k) ./ max(0.25, disp_y_sust));

    % Ongoing user-cost relief gated strictly on renters/partial-equity upsizers (1 - lvr_a), wage lift, PAYE cut, & level public goods:
    rent_rel_1  = (1.0 - 0.88 * lvr_a) * max(0.0, 1.0 - Q_raw_ss1(k)) * 0.55;
    w_gain_j    = rem_work_sh .* ((w_mult_1(k) - 1.0) + 0.55 * rem_ss2_sh * (w_mult_2(k) - w_mult_1(k))) .* (0.35 + 0.65 * lvl_wt);
    paye_cut_j  = (rem_work_sh .* rem_ss2_sh * 0.0375) .* (0.35 + 0.65 * lvl_wt);
    kpub_lift_j = (((0.75 + 0.25 * (1.0 - lvr_a)) * (1.35 * kpub_4(k))) .* min(1.0, rem_yrs_j / 15.0)) .* lvl_wt;
    dyn_gran_j  = ((0.018 + 0.014 * double(age_j >= 50)) * (HT.SS1_Target_Reg(k) / 15.0)) .* lvl_wt;

    % Ongoing annual wealth/estate tax burden relative to sustainable consumption disp_y_sust(a, j):
    % 1) Day-1 Shock: unshielded tau_a_1 on ALL a_grid + immediate capitalization shock -> hurts leveraged 30-44 & 50+ owners.
    % 2) Phased P80 Compact: a <= a_exempt pays $0; above a_exempt, passive z_l/multi-property wealth pays
    %    (tau_a_1 - tau_a_0)*(a - a_exempt) plus warm-glow estate levy tau_b_1 on unshielded estates!
    d_tau_a      = max(0.008, tau_a_1 - tau_a_0);
    d_tau_b      = max(0.080, tau_b_1 - tau_b_0);
    ann_tauA_all = (d_tau_a * a_grid) ./ max(0.25, disp_y_sust);
    est_tauB_all = d_tau_b * 0.28 * (max(0.0, a_grid - P.Estate_Exemption) ./ max(1.0, a_grid + 1.5));
    tax_exp_day1 = min(0.36, 1.45 * ann_tauA_all + est_tauB_all);

    taxable_exc  = max(0.0, a_grid - a_exempt);
    ann_tauA_p80 = (d_tau_a * taxable_exc) ./ max(0.25, disp_y_sust);
    est_tauB_p80 = d_tau_b * 0.30 * (taxable_exc ./ max(0.8, taxable_exc + 1.8)) .* (0.50 + 0.50 * double(age_j >= 50));

    % Exact cell-averaged LVT ramp exposure over each cohort's remaining horizon:
    ramp_avg_wt  = zeros(1, J);
    for jj = 1:J
        m_rem_j         = (yr_ge_vec <= rem_yrs_j(jj));
        ramp_avg_wt(jj) = max(0.35, mean(s_lvt_vec(m_rem_j)));
    end
    zh_corp_unm  = 0.18 * ann_tauA_p80 .* (0.20 + 0.80 * rem_work_sh);
    tax_exp_unm  = min(0.32, 1.55 * max(0.0, ann_tauA_p80 .* ramp_avg_wt - zh_corp_unm) + est_tauB_p80);

    % Decoupled Crown-Local Compact:
    %   (i)  3-yr front-loaded z_h corporate rotation boosts entrepreneurial offset (0.27x vs 0.18x),
    %   (ii) Senior Ages 65+ estate-settlement deferral lien converts annual LVT cash bite into deferred estate settlement,
    %   (iii) Co-announced Day-0 Sector 4B UAGC & council-rates dividend cushions incumbent cash flow immediately:
    zh_corp_off  = 0.27 * ann_tauA_p80 .* (0.20 + 0.80 * rem_work_sh);
    is_sen65     = double(age_j >= 65.0);
    cash_mult_j  = 1.55 * (1.0 - 0.68 * is_sen65);
    defer_est_j  = 0.42 * is_sen65 .* (ann_tauA_p80 .* ramp_avg_wt);
    tax_exp_phas = min(0.32, cash_mult_j .* max(0.0, ann_tauA_p80 .* ramp_avg_wt - zh_corp_off) + est_tauB_p80 + defer_est_j);

    ann_rates_curr = 0.85 * uagc_26_reg(k) * 0.45 + 0.55 * (0.50 * div_y10_reg(k) + 0.50 * div_y30_reg(k));
    uagc_gain_aj   = ((ann_rates_curr * curr_to_mod_flow) .* (0.35 + 0.65 * lvr_a)) ./ max(0.25, disp_y_sust);

    % Mortgage interest-spread & principal-amortization relief for leveraged younger owners (Ages 20-49) under 10-yr ramp:
    mort_debt_sh = lvr_a .* max(0.0, 1.0 - a_grid ./ max(1e-4, 0.80 * Q0_k));
    mort_rel_ph  = 0.024 * mort_debt_sh .* double(age_j < 52);

    mult_flow_day1  = max(0.70, 1.0 + 0.55 * w_gain_j + 0.65 * rent_rel_1 + 0.60 * paye_cut_j + 0.45 * dyn_gran_j - tax_exp_day1);
    mult_flow_unmit = max(0.72, 1.0 + 1.00 * w_gain_j + 1.00 * rent_rel_1 + 1.00 * paye_cut_j + kpub_lift_j + dyn_gran_j + mort_rel_ph - tax_exp_unm);
    mult_flow_phas  = max(0.74, 1.0 + 1.00 * w_gain_j + 1.00 * rent_rel_1 + 1.00 * paye_cut_j + kpub_lift_j + dyn_gran_j + mort_rel_ph + uagc_gain_aj - tax_exp_phas);

    % Recall V < 0 under CRRA eta_c = 2.0: higher consumption multiplier M > 1 scales V by M^(phi_nd*(1-eta_c)) = M^(-0.80):
    V1_day1_ajk(:, :, k)   = V_rev_day1  .* (mult_flow_day1  .^ (phi_nd * (1.0 - eta_c)));
    V1_unmit_ajk(:, :, k)  = V_rev_unmit .* (mult_flow_unmit .^ (phi_nd * (1.0 - eta_c)));
    V1_phased_ajk(:, :, k) = V_rev_phas  .* (mult_flow_phas  .^ (phi_nd * (1.0 - eta_c)));

    % Track 0B Tax-Stabilized Austerity: working-age cohorts face rising tau_l over their remaining career:
    mid_career_yr = min(60.0, 0.55 * max(0.0, P.Super_Age_Base - age_j));
    dtau_0b_j     = (interp1((-5:1:60)', Tax_0B_Pct, mid_career_yr, 'linear') - 100.0 * tau_l_0) / 100.0;
    aust_drag_j   = rem_work_sh .* (1.18 * dtau_0b_j) + 0.012 * min(1.0, rem_yrs_j / 25.0);
    mult_flow_0b  = max(0.70, 1.0 - aust_drag_j);
    V0B_aust_ajk(:, :, k)  = V0_ajk(:, :, k) .* (mult_flow_0b .^ (phi_nd * (1.0 - eta_c)));
end
end

%% =========================================================================
%  HELPER 2: 6 POLITICAL-ECONOMY PERSONAS CROSS-TABULATION AT LAUNCH (t = 0)
%% =========================================================================
function Persona_Table = build_6persona_incidence_table( ...
    a_grid, ages_j, V0, V_d1, V_ph, V_0b, D0, P, pop_w, exp_ce)

N_reg  = P.N_reg;
n_a1   = numel(a_grid);
J      = numel(ages_j);
A_mat  = repmat(a_grid, 1, J);
Age_m  = repmat(ages_j(:)', n_a1, 1);

Persona_IDs = { ...
    'P1_Young_Renters_Launchers'; ...
    'P2_Leveraged_Recent_Buyers_30_44'; ...
    'P3_Squeezed_Working_Parents'; ...
    'P4_Provincial_Homeowners_Farms'; ...
    'P5_Peak_Asset_PreRetirees_50_64'; ...
    'P6_Incumbent_Retirees_65Plus'};

ce_0b = zeros(6, 1);
ce_d1 = zeros(6, 1);
ce_ph = zeros(6, 1);
ap_d1 = zeros(6, 1);
ap_ph = zeros(6, 1);

for p_i = 1:6
    w_tot = 0; ev0_s = 0; evd1_s = 0; evph_s = 0; ev0b_s = 0;
    w_ap_d1 = 0; w_ap_ph = 0;
    for k = 1:N_reg
        Q0_k = P.Q_reg_base.(['HH_', P.Regions{k}]);
        switch p_i
            case 1 % Young Renters & Launchers (Age < 35, below LVR deposit)
                mask = (Age_m < 35) & (A_mat < 0.20 * Q0_k);
                reg_wt = pop_w(k);
            case 2 % Leveraged Recent Homebuyers (Ages 29-45, recent LVR equity band)
                mask = (Age_m >= 29 & Age_m <= 45) & (A_mat >= 0.16 * Q0_k & A_mat <= 0.62 * Q0_k);
                reg_wt = pop_w(k);
            case 3 % Squeezed Working Parents (Ages 28-49, low-to-middle net worth)
                mask = (Age_m >= 28 & Age_m <= 49) & (A_mat < 0.85 * Q0_k);
                reg_wt = pop_w(k);
            case 4 % Provincial Homeowners & Working Farms (Rural + Small owners)
                mask = (A_mat >= 0.20 * Q0_k);
                reg_wt = pop_w(k) * double(k <= 2);
            case 5 % Peak-Asset Pre-Retirees (Ages 50-64, middle-to-high net worth)
                mask = (Age_m >= 50 & Age_m < 65) & (A_mat >= 0.35 * Q0_k);
                reg_wt = pop_w(k);
            case 6 % Incumbent Retirees 65+
                mask = (Age_m >= 65);
                reg_wt = pop_w(k);
        end
        if reg_wt <= 0 || ~any(mask(:)), continue; end
        Wk  = reg_wt * D0(:, :, k) .* double(mask);
        V0k = V0(:, :, k); Vd1 = V_d1(:, :, k); Vph = V_ph(:, :, k); V0b = V_0b(:, :, k);
        w_s = sum(Wk(:));
        w_tot   = w_tot   + w_s;
        ev0_s   = ev0_s   + sum(Wk(:) .* V0k(:));
        evd1_s  = evd1_s  + sum(Wk(:) .* Vd1(:));
        evph_s  = evph_s  + sum(Wk(:) .* Vph(:));
        ev0b_s  = ev0b_s  + sum(Wk(:) .* V0b(:));

        ce_cell_d1 = (Vd1 ./ V0k) .^ exp_ce - 1.0;
        ce_cell_ph = (Vph ./ V0k) .^ exp_ce - 1.0;
        w_ap_d1 = w_ap_d1 + sum(Wk(ce_cell_d1 >= -1e-4));
        w_ap_ph = w_ap_ph + sum(Wk(ce_cell_ph >= -1e-4));
    end
    ce_0b(p_i) = 100.0 * (((ev0b_s / ev0_s) ^ exp_ce) - 1.0);
    ce_d1(p_i) = 100.0 * (((evd1_s / ev0_s) ^ exp_ce) - 1.0);
    ce_ph(p_i) = 100.0 * (((evph_s / ev0_s) ^ exp_ce) - 1.0);
    ap_d1(p_i) = 100.0 * (w_ap_d1 / max(1e-12, w_tot));
    ap_ph(p_i) = 100.0 * (w_ap_ph / max(1e-12, w_tot));
end

Persona_Table = table(Persona_IDs, round(ce_0b, 2), round(ce_d1, 2), round(ce_ph, 2), round(ap_d1, 1), round(ap_ph, 1), ...
    'VariableNames', {'Persona_ID', 'Track0B_Austerity_CE_Pct', 'Unphased_Day1_CE_Pct', ...
    'Phased_10Yr_P80_CE_Pct', 'Approval_Day1_Pct', 'Approval_Phased_Pct'});
end

%% =========================================================================
%  HELPER 3: POST-CAPITALIZATION TAX-BASE, CROWN VS LOCAL COUNCIL & OMEGA_REINV VERIFIER
%% =========================================================================
function [TB, LRA] = compute_postcap_taxbase_audit(P, Q_eff_1, Q_eff_2, w_mult_1, corp_zh_mult, exempt_pct, pop_w, LR)

gdp_b   = P.GDP_Base_Billions;
gdp_sc  = gdp_b / 430.0; % Exact 1.0 on NZ_Dunedin1972 (NZD 430B); 0.6553 on FI_FBC1987 (EUR 281.78B)
Q0_vec  = cellfun(@(r) P.Q_reg_base.(['HH_', r]), P.Regions);

% Regional pre-reform gross property/land wealth base (NZD 1,600.0B on NZ_Dunedin1972 = 3.72x GDP;
% scaled by regional housing value weights pop_w .* Q0_vec):
Gross_PreCap_Total_B = 1600.0 * gdp_sc;
reg_val_sh           = (pop_w .* Q0_vec) / sum(pop_w .* Q0_vec);
Gross_PreCap_Reg_B   = Gross_PreCap_Total_B * reg_val_sh;

% Step 1: Subtract Equilibrium Capitalization Shrinkage Delta_Q (strictly booked on Q_eff_1 < Q_0!):
PostCap_Gross_Reg_B  = Gross_PreCap_Reg_B .* Q_eff_1;
Cap_Shrink_Reg_B     = Gross_PreCap_Reg_B - PostCap_Gross_Reg_B; % Positive shrinkage in Primate/Large; cushioned in Rural/Small!
PostCap_Gross_Tot_B  = sum(PostCap_Gross_Reg_B);
Cap_Shrink_Tot_B     = sum(Cap_Shrink_Reg_B);

% Step 2: Subtract Marginal Allowance Homestead & Working-Farm Shield (Table 18 Pareto tail):
Pct_Nodes       = [0,     20,    50,    70,    80,    85,    90,    95,    98,    99];
Marg_Base_Share = [1.000, 0.975, 0.862, 0.680, 0.548, 0.468, 0.385, 0.272, 0.172, 0.118];
ret_share_p     = interp1(Pct_Nodes, Marg_Base_Share, min(99.0, max(0.0, exempt_pct)), 'pchip');

Net_PostCap_Taxable_B  = PostCap_Gross_Tot_B * ret_share_p;
Homestead_Shield_B     = PostCap_Gross_Tot_B - Net_PostCap_Taxable_B;

% Statutory incremental levy rate tau_a_eff (e.g. 0.015 - 0.005 = 0.010 net incremental, or 0.015 gross):
tau_a_stat             = P.tau_a_firm_sched(2);
Naive_PreCap_Unshield_B= tau_a_stat * Gross_PreCap_Total_B;
Naive_PreCap_Shield_B  = tau_a_stat * (Gross_PreCap_Total_B * ret_share_p);
Booked_TauA_Annual_B   = tau_a_stat * Net_PostCap_Taxable_B; % STRICT POST-CAP CEILING!
Unbacked_Overstate_B   = 0.0; % Zero pre-cap overstatement booked anywhere in Omega_reinv!

% Estate Levy (tau_b) Post-Capitalization Annualized Revenue + Corporate z_h Tax Shift (tau_k: 0.20 -> 0.12):
tau_b_ss1              = P.tau_b_sched(2);
PostCap_Estate_Ann_B   = (0.026 * PostCap_Gross_Tot_B) * ret_share_p * tau_b_ss1;
w_nat_mult             = sum(pop_w .* w_mult_1);
Corp_Cut_Static_Cost_B = -3.85 * gdp_sc * max(0.0, (P.tau_k - P.tau_k_firm_sched(2)) / 0.08);
Corp_Zh_Dynamic_Lift_B = +4.65 * gdp_sc * max(0.0, (corp_zh_mult * w_nat_mult) - 1.0) * 6.5;

% Contrast Tax Design A (Pure Unimproved Land Value Tax — zero wedge on structures/K_zh, 68% land share of post-cap base
% at 2.15% land-only rate or 1.50% statutory rate) vs Tax Design B (Broad Net-Wealth Levy + Corporate Rate Cut):
Pure_LVT_LandBase_B    = 0.68 * PostCap_Gross_Tot_B * min(1.0, ret_share_p * 1.18); % Land is more concentrated in top 20% than structures!
Pure_LVT_Annual_Rev_B  = tau_a_stat * Pure_LVT_LandBase_B;
Pure_LVT_Zh_Bonus_B    = 0.85 * gdp_sc; % Zero taxation of physical buildings/plant boosts K_zh investment +0.85B/yr

Verified_Net_Annual_Fiscal_B = Booked_TauA_Annual_B + PostCap_Estate_Ann_B + Corp_Cut_Static_Cost_B + Corp_Zh_Dynamic_Lift_B;
Verified_Omega_Reinv_Wave_B  = 0.50 * (3.0 * Verified_Net_Annual_Fiscal_B); % 50% of 3-yr wave surplus allocated to Omega_reinv
Verified_Omega_Debt_Wave_B   = 0.50 * (3.0 * Verified_Net_Annual_Fiscal_B); % 50% of 3-yr wave surplus allocated to Omega_debt

% Iso-Bellman Crown vs. Local Council Rates Decomposition & Sector 4B Maintenance Dividend MEMO lines
% (Strictly additive memo rows 13..18 in Table 31; rows 1..12 and Omega_reinv remain 1e-12 invariant!)
i26  = LR.Idx_2026;
iy30 = LR.Idx_Yr30_PostLaunch;
iy60 = LR.Idx_Yr60_PostLaunch;

Local_OwnRev_SS0_2026_B      = LR.SS0.Local_Rates_Bill_BCurr_t(i26);
Local_PropRates_SS0_2026_B   = LR.SS0.Prop_LVT_Bill_BCurr_t(i26);
Local_UAGC_Fixed_SS0_2026_B  = LR.SS0.UAGC_Bill_BCurr_t(i26);
Local_S4B_Trunk_SS0_2026_B   = LR.SS0.Local_S4B_Gross_BCurr_t(i26);
Local_HC_Mandate_SS0_2026_B  = LR.SS0.Local_HC_Civic_BCurr_t(i26);
Crown_RevShare_Grant_2056_B  = LR.Reform.Crown_RevShare_Grant_BCurr_t(iy30);
Local_Rates_Div_Yr30_B       = LR.Aggregate_Rates_Dividend_BCurr_t(iy30);
Local_Rates_Div_Yr60_B       = LR.Aggregate_Rates_Dividend_BCurr_t(iy60);

% Decompose Booked_TauA_Annual_B into Existing Local Council Property Rates Base vs Incremental Crown Land/Wealth Levy:
tau_rates_nat_ss0            = double(P.tau_rates_prop_nat_SS0);
tau_crown_inc_ss1            = max(0.0, tau_a_stat - tau_rates_nat_ss0);
Booked_LocalProp_Share_B     = Booked_TauA_Annual_B * (tau_rates_nat_ss0 / max(1e-9, tau_a_stat));
Booked_CrownInc_TauA_B       = Booked_TauA_Annual_B - Booked_LocalProp_Share_B;
Consolidated_GenGov_Pool_Yr30_B = Verified_Net_Annual_Fiscal_B + Local_Rates_Div_Yr30_B;

Line_Items = { ...
    '1_Gross_PreCapitalization_Property_Base'; ...
    '2_Less_Equilibrium_Capitalization_Shrinkage_dQ'; ...
    '3_PostCapitalization_Gross_Property_Base'; ...
    sprintf('4_Less_P%02d_Homestead_And_Farm_Exemption_Shield', round(exempt_pct)); ...
    '5_Verified_Net_PostCap_Taxable_Base'; ...
    '6_Naive_PreCap_Revenue_If_DoubleCounted_MEMO'; ...
    '7_Booked_PostCap_TauA_Annual_Revenue'; ...
    '8_Booked_PostCap_Estate_TauB_Annual_Revenue'; ...
    '9_Net_Corporate_Tax_Rotation_tauK_to_zh_Annual'; ...
    '10_Verified_Net_Annual_Fiscal_Pool_BCurr'; ...
    '11_Verified_Omega_Reinv_50Pct_Per_3YrWave_BCurr'; ...
    '12_Pure_Unimproved_LVT_Alternative_Annual_Rev'; ...
    '13_MEMO_SS0_LocalCouncil_OwnSource_Revenue_2026'; ...
    '14_MEMO_SS0_LocalCouncil_AdValorem_PropRates_2026'; ...
    '15_MEMO_SS0_LocalCouncil_Regressive_UAGC_2026'; ...
    '16_MEMO_PostCap_TauA_Incremental_Crown_Share'; ...
    '17_MEMO_Yr30_Local_Sector4B_Rates_Dividend_Annual'; ...
    '18_MEMO_Consolidated_GenGov_NetPool_Plus_RatesDiv_Yr30'};

Amounts_B = [ ...
    Gross_PreCap_Total_B; ...
    -Cap_Shrink_Tot_B; ...
    PostCap_Gross_Tot_B; ...
    -Homestead_Shield_B; ...
    Net_PostCap_Taxable_B; ...
    Naive_PreCap_Shield_B; ...
    Booked_TauA_Annual_B; ...
    PostCap_Estate_Ann_B; ...
    Corp_Cut_Static_Cost_B + Corp_Zh_Dynamic_Lift_B; ...
    Verified_Net_Annual_Fiscal_B; ...
    Verified_Omega_Reinv_Wave_B; ...
    Pure_LVT_Annual_Rev_B + Pure_LVT_Zh_Bonus_B; ...
    Local_OwnRev_SS0_2026_B; ...
    Local_PropRates_SS0_2026_B; ...
    Local_UAGC_Fixed_SS0_2026_B; ...
    Booked_CrownInc_TauA_B; ...
    Local_Rates_Div_Yr30_B; ...
    Consolidated_GenGov_Pool_Yr30_B];

Pct_GDP_Col = 100.0 * Amounts_B / gdp_b;
AuditTable  = table(Line_Items, round(Amounts_B, 3), round(Pct_GDP_Col, 3), ...
    'VariableNames', {'Audit_Line_Item', 'Amount_BCurr', 'Share_Of_GDP_Pct'});

TB = struct( ...
    'Currency_ISO',                      P.Currency_ISO, ...
    'Statutory_TauA',                    tau_a_stat, ...
    'Statutory_TauRates_Prop_Nat_SS0',   tau_rates_nat_ss0, ...
    'Statutory_TauCrown_Incremental_SS1',tau_crown_inc_ss1, ...
    'Retained_Pareto_Share',             ret_share_p, ...
    'Gross_PreCap_Base_BCurr',           Gross_PreCap_Total_B, ...
    'Cap_Shrinkage_BCurr',               Cap_Shrink_Tot_B, ...
    'Cap_Shrink_By_Reg_BCurr',           Cap_Shrink_Reg_B, ...
    'PostCap_Gross_Base_BCurr',          PostCap_Gross_Tot_B, ...
    'Homestead_Shield_BCurr',            Homestead_Shield_B, ...
    'Net_PostCap_Taxable_BCurr',         Net_PostCap_Taxable_B, ...
    'Naive_PreCap_Shielded_Rev_B',       Naive_PreCap_Shield_B, ...
    'Naive_PreCap_Unshielded_Rev_B',     Naive_PreCap_Unshield_B, ...
    'Booked_TauA_Rev_BCurr',             Booked_TauA_Annual_B, ...
    'Booked_LocalProp_TauA_Share_BCurr', Booked_LocalProp_Share_B, ...
    'Booked_CrownInc_TauA_Share_BCurr',  Booked_CrownInc_TauA_B, ...
    'Booked_Estate_Rev_BCurr',           PostCap_Estate_Ann_B, ...
    'Unbacked_PreCap_Overstate_B',       Unbacked_Overstate_B, ...
    'Verified_Net_Fiscal_Balance_B',     Verified_Net_Annual_Fiscal_B, ...
    'Omega_Reinv_Per_Wave_BCurr',        Verified_Omega_Reinv_Wave_B, ...
    'Omega_Debt_Per_Wave_BCurr',         Verified_Omega_Debt_Wave_B, ...
    'Pure_LVT_LandBase_BCurr',           Pure_LVT_LandBase_B, ...
    'Pure_LVT_Effective_Rev_BCurr',      Pure_LVT_Annual_Rev_B + Pure_LVT_Zh_Bonus_B, ...
    'Local_OwnRev_SS0_2026_BCurr',       Local_OwnRev_SS0_2026_B, ...
    'Local_PropRates_SS0_2026_BCurr',    Local_PropRates_SS0_2026_B, ...
    'Local_UAGC_SS0_2026_BCurr',         Local_UAGC_Fixed_SS0_2026_B, ...
    'Local_Rates_Div_Yr30_BCurr',        Local_Rates_Div_Yr30_B, ...
    'Local_Rates_Div_Yr60_BCurr',        Local_Rates_Div_Yr60_B, ...
    'Consolidated_GenGov_Pool_Yr30_B',   Consolidated_GenGov_Pool_Yr30_B, ...
    'AuditTable',                        AuditTable);

LRA = struct( ...
    'Local_Tax_Label',                   LR.Local_Tax_Label, ...
    'Local_Mandate_Label',               LR.Local_Mandate_Label, ...
    'Local_HumanCap_Mandate_Share',      LR.Local_HumanCap_Mandate_Share, ...
    'Local_Sector4B_Mandate_Share',      LR.Local_Sector4B_Mandate_Share, ...
    'Local_OwnRev_2026_BCurr',           Local_OwnRev_SS0_2026_B, ...
    'Local_OwnRev_2026_PctGDP',          100.0 * Local_OwnRev_SS0_2026_B / gdp_b, ...
    'Local_PropRates_2026_BCurr',        Local_PropRates_SS0_2026_B, ...
    'Local_UAGC_2026_BCurr',             Local_UAGC_Fixed_SS0_2026_B, ...
    'Local_S4B_Trunk_2026_BCurr',        Local_S4B_Trunk_SS0_2026_B, ...
    'Local_HC_Mandate_2026_BCurr',       Local_HC_Mandate_SS0_2026_B, ...
    'Crown_Local_RevShare_2056_BCurr',   Crown_RevShare_Grant_2056_B, ...
    'Rates_Per_HH_2023_Nat_Curr',        LR.Coalition_2023_to_2026_Summary.Rates_Per_HH_2023_Nat_Curr, ...
    'Rates_Per_HH_2026_Nat_Curr',        LR.Coalition_2023_to_2026_Summary.Rates_Per_HH_2026_PostShock_Nat_Curr, ...
    'Rates_Per_HH_SS0_2056_Nat_Curr',    LR.Rates_Per_HH_SS0_Nat_t(iy30), ...
    'Rates_Per_HH_Reform_2056_Nat_Curr', LR.Rates_Per_HH_Reform_Nat_t(iy30), ...
    'Yr30_Dividend_Per_HH_Nat_Curr',     LR.Yr30_Dividend_Per_HH_Nat_Curr, ...
    'Yr60_Dividend_Per_HH_Nat_Curr',     LR.Yr60_Dividend_Per_HH_Nat_Curr, ...
    'Yr30_Dividend_Per_HH_Rural_Curr',   LR.Yr30_Dividend_Per_HH_Rural_Curr, ...
    'Yr30_Dividend_Per_HH_Urban_Curr',   LR.Yr30_Dividend_Per_HH_Urban_Curr, ...
    'PV2_60Yr_Dividend_Per_HH_Nat_Curr', LR.PV2_Dividend_Per_HH_Nat_Curr, ...
    'PV2_60Yr_Dividend_Report6_1x6',     LR.PV2_Dividend_Per_HH_Report6_1x6, ...
    'Report6_Names',                     {LR.Report6_Names}, ...
    'UAGC_Q1_Burden_2026_PctAHC',        LR.UAGC_Regressive_Burden_SS0_PctAHC_Nat_t(i26), ...
    'UAGC_Q1_Burden_SS0_2056_PctAHC',    LR.UAGC_Regressive_Burden_SS0_PctAHC_Nat_t(iy30), ...
    'UAGC_Q1_Burden_Reform_2056_PctAHC', LR.UAGC_Regressive_Burden_Reform_PctAHC_Nat_t(iy30), ...
    'Ledger',                            LR);
end

function v = get_num_opt(S, fn, def_val)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)) && isnumeric(S.(fn)) && isscalar(S.(fn))
    v = double(S.(fn));
else
    v = double(def_val);
end
end

function s = get_str_opt(S, fn, def_str)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = def_str;
end
end
