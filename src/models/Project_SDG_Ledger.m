function Ledger = Project_SDG_Ledger(Params, SpecOrPath, Opts)
%% PURE LANCASTER-TOPKIS / BODE3 / DREZE-STERN DUAL-LEDGER EVALUATOR
% File: src/models/Project_SDG_Ledger.m
% Projects 32 real statutory commitments (zero ghost policies) onto the unified
% K=16 UN SDG & BODE3 Layer-1 capability lattice over (age j, region r, factor k, period t):
%   1. Exact dt-invariant Lexis-diagonal cohort convolution (0 scalar loops over j, r, k, t)
%   2. BODE3 proportional-hazards survival sj(j,r,t), IDI morbidity delta_hc, OOP drag, &
%      prevalent + proximity-to-death Crown health/ACC outlays (BNZD/yr or BEUR/yr)
%   3. Strict Residual-Orthogonal VFI deltas (never double-counting C05, C24, Wedge 1, C78)
%   4. Dreze-Stern cotangent policy shadow prices lambda_U(u) & Tikhonov / Coalition
%      orthogonal blind-spot vectors r_Tikh(u), r_Coalition_Orth(u).

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct());
elseif ~isfield(Params, 'dt') || ~isfield(Params, 'Pop_Weights_4')
    Params = Configure_Model_Params(Params);
end
if nargin < 2
    SpecOrPath = [];
end
if nargin < 3 || isempty(Opts)
    Opts = struct();
end

if isfield(Params, 'DataSpec') && isstruct(Params.DataSpec)
    prof_ref = Params.DataSpec;
elseif isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID)
    prof_ref = Params.Profile_ID;
else
    prof_ref = 'NZ_Dunedin1972';
end

SDGCat  = Load_SDG_Capability_Catalog(prof_ref);
K       = SDGCat.K;
M       = SDGCat.M;
Regions = Params.Regions;
R       = numel(Regions);
dt      = double(Params.dt);
J       = double(Params.J);

% 1. Resolve commitment matrix U_Mat [M x T], Mode ('stationary' vs 'transition'), & time grid
[U_Mat, mode_str, Trans_Years, Pop_Path_TxR, u_init_vec, resolved_lbl] = ...
    resolve_policy_trajectory(Params, SpecOrPath, SDGCat, Opts);
T = size(U_Mat, 2);

% Optional diagnostic sub-lens filter (default: 'All_Unified_16')
lens_name = char(get_opt(Opts, 'Lens', 'All_Unified_16'));
if ~isfield(SDGCat.LensMasks, lens_name)
    error('IGWelfare:UnknownSDGLens', 'Unknown SDG lens "%s".', lens_name);
end
lens_mask = double(SDGCat.LensMasks.(lens_name)(:)); % [K x 1]

% 2. Build dt-invariant birth-to-max-age exposure & clinical incidence operators
J_pre       = max(1, round(20.0 / dt));
J_tot       = J_pre + J;
idx_tot_col = (1:J_tot)';
age_hi_tot  = 20.0 + (idx_tot_col - J_pre) * dt;
age_lo_tot  = age_hi_tot - dt;
age_mid_ad  = age_hi_tot((J_pre + 1):J_tot) - 0.5 * dt; % [J x 1] adult bin midpoints

frac_0_max  = min(1.0, max(0.0, (age_hi_tot - max(0.0, age_lo_tot)) / dt));
frac_0_11   = min(1.0, max(0.0, (min(age_hi_tot, 11.0) - max(0.0, age_lo_tot)) / dt));
frac_15_70  = min(1.0, max(0.0, (min(age_hi_tot, 70.0) - max(15.0, age_lo_tot)) / dt));

M_Exp_JK       = repmat(frac_0_max, 1, K);
M_Exp_JK(:, 3) = 1.55 * frac_0_11;                          % S03: First 1000-2000d & primary rheumatic window
M_Exp_JK(:, 6) = 0.35 * frac_0_max + 0.65 * frac_15_70;     % S06: Working-age occupational + active mobility

onset_row  = SDGCat.Age_Onset_Yrs(:)';                      % [1 x K]
peak_row   = SDGCat.Age_Peak_Yrs(:)';                       % [1 x K]
slope_row  = max(3.0, 0.35 * (peak_row - onset_row));       % [1 x K]
Phi_Clin_JK = 0.20 + 0.80 ./ (1.0 + exp(-(age_mid_ad - onset_row) ./ slope_row)); % [J x K]

% Normalize regional exposure weights so baseline national population-weighted mean == 1.0
w_pop_0  = Params.Pop_Weights_4(:);
w_pop_0  = w_pop_0 / sum(w_pop_0);                          % [R x 1]
W_Raw_KR = SDGCat.Reg_Weights_Kx4;                          % [K x 4] or [K x R]
if size(W_Raw_KR, 2) == 4 && R == 5
    W_Raw_KR = W_Raw_KR(:, [1, 1, 2, 3, 4]);                % Project Rural intensive incidence onto [Rural_North, Rural_South]
end
W_Norm_RK = (W_Raw_KR ./ max(1e-8, W_Raw_KR * w_pop_0))';   % [R x K]

alpha_row = exp(-SDGCat.Lambda_Decay_Yr(:)' * dt);          % [1 x K] step retention

% 3. Direct Lancaster Exposure X_KT [K x T] + Non-Double-Counted Biophysical NDC Coupling
X_Pol_KT = SDGCat.P_Mat * U_Mat;                            % [K x T]
X_Bio_KT = compute_biophysical_ndc_residual(U_Mat, SDGCat, Opts, T);
X_Tot_KT = (X_Pol_KT + X_Bio_KT) .* lens_mask;              % [K x T]

% 4. Zero-Loop Lexis-Diagonal Cohort Stock S_Ad_JRKT [J x R x K x T]
if strcmp(mode_str, 'stationary')
    S_Tot_JRK  = eval_stationary_lexis(X_Tot_KT(:, 1), M_Exp_JK, W_Norm_RK, alpha_row);
    S_Ad_JRKT  = reshape(S_Tot_JRK((J_pre + 1):J_tot, :, :), [J, R, K, 1]);
else
    X_Init_K   = (SDGCat.P_Mat * u_init_vec) .* lens_mask;
    S_Pre0_JRK = eval_stationary_lexis(X_Init_K, M_Exp_JK, W_Norm_RK, alpha_row);
    S_Tot_JRKT = eval_transition_lexis(X_Tot_KT, S_Pre0_JRK, M_Exp_JK, W_Norm_RK, alpha_row);
    S_Ad_JRKT  = S_Tot_JRKT((J_pre + 1):J_tot, :, :, :);
end

% Clinical expression & signed directional Topkis multimorbidity/capability synergy
S_Clin_JRKT    = S_Ad_JRKT .* reshape(Phi_Clin_JK, [J, 1, K, 1]);
dS_Topkis_JRKT = compute_directional_topkis_wedge(S_Clin_JRKT, SDGCat.Gamma_OffDiag);
S_Eff_JRKT     = S_Clin_JRKT + dS_Topkis_JRKT;

% 5. BODE3 Layer-1 Lifetable, IDI Morbidity, OOP & Proximity-to-Death Fiscal Channels
sj_base_col = double(get_def(Params, 'sj_base', Params.sj));
sj_base_col = sj_base_col(:);                               % [J x 1]
surv_cum    = [1.0; cumprod(sj_base_col(1:end-1))];         % [J x 1]
age_wt_col  = surv_cum / sum(surv_cum);                     % [J x 1] stationary survivorship share
mort_0_col  = max(1e-4, 1.0 - sj_base_col);                 % [J x 1]
mort_wt_col = (mort_0_col .* age_wt_col) / sum(mort_0_col .* age_wt_col); % [J x 1] proximity-to-death weight
is_work_col = (age_mid_ad < 65.0 - 1e-4);
if ~any(is_work_col), is_work_col(1) = true; end
work_wt_col = (age_wt_col .* double(is_work_col)) / sum(age_wt_col .* double(is_work_col));

Full_BODE3  = map_bode3_channels(S_Eff_JRKT, SDGCat, sj_base_col, surv_cum, ...
    age_wt_col, mort_wt_col, work_wt_col, Pop_Path_TxR, dt);
Linear_Only = map_bode3_channels(S_Clin_JRKT, SDGCat, sj_base_col, surv_cum, ...
    age_wt_col, mort_wt_col, work_wt_col, Pop_Path_TxR, dt);

% 6. Residual-Orthogonal VFI Shifters (strips linear overlap with C05, C24, Wedge 1, C78)
Residual_For_VFI = compute_vfi_residual_channels(U_Mat, u_init_vec, X_Bio_KT, dS_Topkis_JRKT, ...
    SDGCat, mode_str, lens_mask, M_Exp_JK, W_Norm_RK, Phi_Clin_JK, alpha_row, ...
    J_pre, J_tot, sj_base_col, surv_cum, age_wt_col, mort_wt_col, work_wt_col, Pop_Path_TxR, dt);

% 7. Dreze-Stern Shadow Prices & Tikhonov / Coalition Blind-Spot Vectors
Dreze_Stern = compute_dreze_stern_shadow_ledger(S_Ad_JRKT, U_Mat, SDGCat, age_wt_col, Pop_Path_TxR);

% 8. Pack Clean Output Contract & Ready-to-Print Diagnostic Tables (at terminal slice T)
t_end = T;
T_SDG_Summary = table( ...
    SDGCat.SDG_IDs, SDGCat.Blocks, SDGCat.UN_SDG_Targets, SDGCat.Short_Labels, ...
    Dreze_Stern.S_Nat_AgeWeighted_KT(:, t_end), ...
    Full_BODE3.Fiscal_Save_Total_KT(:, t_end), ...
    Dreze_Stern.Marginal_SDG_Shadow_KT(:, t_end), ...
    Dreze_Stern.BlindSpot_Tikhonov_KT(:, t_end), ...
    Dreze_Stern.BlindSpot_Coalition_KT(:, t_end), ...
    'VariableNames', {'SDG_ID', 'Block', 'UN_Targets', 'Label', ...
    'Nat_Capability_Stock', 'Fiscal_Save_BCurr_Yr', ...
    'Marginal_Shadow_dPhi', 'BlindSpot_Tikhonov', 'BlindSpot_Coalition_Orth'});

T_Policy_Shadow = table( ...
    SDGCat.Commitment_IDs, U_Mat(:, t_end), ...
    Dreze_Stern.Policy_Shadow_Lambda_MT(:, t_end), ...
    Dreze_Stern.Policy_Topkis_Synergy_MT(:, t_end), ...
    Dreze_Stern.Policy_Congestion_MT(:, t_end), ...
    'VariableNames', {'Commitment_ID', 'Effective_Dial_u', ...
    'Dreze_Stern_Shadow_Lambda', 'Cross_SDG_Topkis_Gain', 'Within_SDG_Congestion'});

Ledger = struct();
Ledger.Label             = resolved_lbl;
Ledger.Mode              = mode_str;
Ledger.Jurisdiction      = SDGCat.Jurisdiction;
Ledger.Catalog_Digest    = SDGCat.Digest;
Ledger.Lens              = lens_name;
Ledger.Regions           = Regions;
Ledger.dt                = dt;
Ledger.J                 = J;
Ledger.K                 = K;
Ledger.M                 = M;
Ledger.T                 = T;
Ledger.Trans_Years       = Trans_Years;
Ledger.Age_Mid_Yrs       = age_mid_ad;
Ledger.U_Mat             = U_Mat;
Ledger.X_Pol_KT          = X_Pol_KT;
Ledger.X_Bio_Residual_KT = X_Bio_KT;
Ledger.S_Cohort_JRKT     = S_Ad_JRKT;
Ledger.S_Clinical_JRKT   = S_Clin_JRKT;
Ledger.dS_Topkis_JRKT    = dS_Topkis_JRKT;
Ledger.S_Effective_JRKT  = S_Eff_JRKT;
Ledger.Full_BODE3        = Full_BODE3;
Ledger.Linear_Only_BODE3 = Linear_Only;
Ledger.Topkis_Fiscal_Wedge_BCurr_Yr = Full_BODE3.Fiscal_Save_Nat_T - Linear_Only.Fiscal_Save_Nat_T;
Ledger.Topkis_LifeExp20_Wedge_Yrs   = Full_BODE3.LifeExp20_Delta_Nat_T - Linear_Only.LifeExp20_Delta_Nat_T;
Ledger.Residual_For_VFI  = Residual_For_VFI;
Ledger.Dreze_Stern       = Dreze_Stern;
Ledger.T_SDG_Summary     = T_SDG_Summary;
Ledger.T_Policy_Shadow   = T_Policy_Shadow;
end

%% ========================================================================
%  PURE VECTORIZED LEXIS-DIAGONAL & TOPKIS KERNELS (ZERO SCALAR LOOPS)
%  ========================================================================
function S_Tot_JRK = eval_stationary_lexis(x_k_col, M_Exp_JK, W_Norm_RK, alpha_row)
J_tot = size(M_Exp_JK, 1);
R     = size(W_Norm_RK, 1);
K     = numel(x_k_col);

% I_SS [J_tot x R x K]
rk_mat = W_Norm_RK .* (x_k_col(:)');                        % [R x K]
I_SS   = reshape(M_Exp_JK, [J_tot, 1, K]) .* reshape(rk_mat, [1, R, K]);

j_col  = (1:J_tot)';                                        % [J_tot x 1]
m_row  = 1:J_tot;                                           % [1 x J_tot]
valid  = double(m_row <= j_col);                            % [J_tot x J_tot]
lags   = max(0, j_col - m_row);                             % [J_tot x J_tot]

a_3d   = reshape(alpha_row, [1, 1, K]);
W_Lex  = (a_3d .^ lags) .* (1.0 - a_3d) .* valid;           % [J_tot x J_tot x K]

% Contract over m_row (dim 2 of W_Lex against dim 1 of I_SS):
S_4d      = reshape(W_Lex, [J_tot, J_tot, 1, K]) .* reshape(I_SS, [1, J_tot, R, K]);
S_Tot_JRK = reshape(sum(S_4d, 2), [J_tot, R, K]);
end

function S_Tot_JRKT = eval_transition_lexis(X_KT, S_Pre0_JRK, M_Exp_JK, W_Norm_RK, alpha_row)
J_tot = size(M_Exp_JK, 1);
R     = size(W_Norm_RK, 1);
K     = size(X_KT, 1);
T     = size(X_KT, 2);
L_max = min(J_tot, T);

% Build 4D exposure flow I_Tot [J_tot x R x K x T] via outer broadcast
I_Tot = reshape(M_Exp_JK, [J_tot, 1, K, 1]) ...
     .* reshape(W_Norm_RK, [1, R, K, 1]) ...
     .* reshape(X_KT, [1, 1, K, T]);

j_1 = reshape(1:J_tot,     [J_tot, 1, 1]);
t_1 = reshape(1:T,         [1, T, 1]);
s_0 = reshape(0:(L_max-1), [1, 1, L_max]);

valid_lag = double((s_0 <= (j_1 - 1)) & (s_0 <= (t_1 - 1))); % [J_tot x T x L_max]
j_src     = max(1, j_1 - s_0);
t_src     = max(1, t_1 - s_0);
lin_idx   = j_src + (t_src - 1) * J_tot;                     % Column-major into [J_tot x T]

I_JT_RK   = reshape(permute(I_Tot, [1, 4, 2, 3]), [J_tot * T, R * K]);
I_Gath_5D = reshape(I_JT_RK(lin_idx(:), :), [J_tot, T, L_max, R, K]) .* valid_lag;

s_col     = (0:(L_max - 1))';
w_sk      = (alpha_row .^ s_col) .* (1.0 - alpha_row);       % [L_max x K]
S_Flow    = reshape(sum(I_Gath_5D .* reshape(w_sk, [1, 1, L_max, 1, K]), 3), [J_tot, T, R, K]);

% Propagate pre-t=1 initial cohort stocks along upper Lexis diagonals (j >= t + 1)
j2        = (1:J_tot)';
t2        = 1:T;
has_pre   = double(j2 >= (t2 + 1));                          % [J_tot x T]
j_pre_src = max(1, j2 - t2);                                 % [J_tot x T]
S_Pre_2D  = reshape(S_Pre0_JRK, [J_tot, R * K]);
Pre_Gath  = reshape(S_Pre_2D(j_pre_src(:), :), [J_tot, T, R, K]);
Decay_Pre = reshape(alpha_row, [1, 1, 1, K]) .^ reshape(t2, [1, T, 1, 1]);

S_Tot_JRKT = permute(S_Flow + Pre_Gath .* Decay_Pre .* has_pre, [1, 3, 4, 2]);
end

function dS_JRKT = compute_directional_topkis_wedge(S_Clin_JRKT, Gamma_OffDiag)
[J, R, K, T] = size(S_Clin_JRKT);
N_slices     = J * R * T;
S_Perm       = permute(S_Clin_JRKT, [1, 2, 4, 3]);           % [J x R x T x K]
S_2D         = reshape(S_Perm, [N_slices, K]);

Sp_2D   = max(0.0,  S_2D);
Sm_2D   = max(0.0, -S_2D);
dS_2D   = Sp_2D .* (Sp_2D * Gamma_OffDiag') - Sm_2D .* (Sm_2D * Gamma_OffDiag');
dS_JRKT = permute(reshape(dS_2D, [J, R, T, K]), [1, 2, 4, 3]);
end

function BOut = map_bode3_channels(S_In_JRKT, SDGCat, sj_base_col, surv_cum_0, ...
    age_wt_col, mort_wt_col, work_wt_col, Pop_Path_TxR, dt)
[J, R, K, T] = size(S_In_JRKT);
S_JRT_K      = reshape(permute(S_In_JRKT, [1, 2, 4, 3]), [J * R * T, K]);

% 1. Proportional-hazards conditional survival sj(j, r, t)
log_haz_jrt = reshape(S_JRT_K * SDGCat.Elast_Surv_LogHaz, [J, R, T]);
mort_raw    = max(0.0, 1.0 - sj_base_col);
lo_mort     = min(0.001, mort_raw);
hi_mort     = max(0.950, mort_raw);
mort_jrt    = min(hi_mort, max(lo_mort, max(1e-4, mort_raw) .* exp(-log_haz_jrt)));
zero_haz    = (abs(log_haz_jrt) < 1e-15);
mort_raw_3d = repmat(mort_raw, [1, R, T]);
mort_jrt(zero_haz) = mort_raw_3d(zero_haz);
sj_jrt      = 1.0 - mort_jrt;

% Implied adult life expectancy shift at age 20 (years): sum_j (l_j_new - l_j_0) * dt
sj_trim     = sj_jrt(1:end-1, :, :);
surv_new    = cat(1, ones(1, R, T), cumprod(sj_trim, 1));
le0_yrs     = sum(surv_cum_0) * dt;
le_new_rt   = reshape(sum(surv_new, 1) * dt, [R, T]);
d_le20_rt   = le_new_rt - le0_yrs;

% 2. Working-age BODE3 IDI morbidity -> Ben-Porath delta_hc_mult(r, t)
hc_shift_jrt = reshape(S_JRT_K * SDGCat.Elast_HC_Deprec, [J, R * T]);
dhc_mult_rt  = max(0.60, min(1.45, 1.0 - reshape(work_wt_col' * hc_shift_jrt, [R, T])));

% 3. Household Out-of-Pocket medical/dental budget drag d_ebar(r, t) (>0 drag, <0 relief)
oop_ben_jrt  = reshape(S_JRT_K * SDGCat.Elast_OOP_Drag, [J, R * T]);
oop_drag_rt  = -reshape(age_wt_col' * oop_ben_jrt, [R, T]);

% 4. Crown Health + ACC Fiscal Savings (Prevalent + Proximity-to-Death, BCurr/yr)
S_J_RKT      = reshape(S_In_JRKT, [J, R * K * T]);
S_Prev_RKT   = reshape(age_wt_col'  * S_J_RKT, [R, K, T]);
S_Last_RKT   = reshape(mort_wt_col' * S_J_RKT, [R, K, T]);

pop_r_1_t    = reshape(Pop_Path_TxR', [R, 1, T]);
S_Nat_Prev_KT= reshape(sum(S_Prev_RKT .* pop_r_1_t, 1), [K, T]);
S_Nat_Last_KT= reshape(sum(S_Last_RKT .* pop_r_1_t, 1), [K, T]);

Fisc_Prev_KT = SDGCat.Fiscal_Prev_BCurr_Yr   .* S_Nat_Prev_KT;
Fisc_Last_KT = SDGCat.Fiscal_LastYr_BCurr_Yr .* S_Nat_Last_KT;
Fisc_Tot_KT  = Fisc_Prev_KT + Fisc_Last_KT;

pop_rt       = Pop_Path_TxR';                                % [R x T]
BOut = struct();
BOut.sj_JRT                 = sj_jrt;
BOut.LifeExp20_Delta_RT     = d_le20_rt;
BOut.LifeExp20_Delta_Nat_T  = sum(d_le20_rt  .* pop_rt, 1);
BOut.DeltaHC_Mult_RT        = dhc_mult_rt;
BOut.DeltaHC_Mult_Nat_T     = sum(dhc_mult_rt .* pop_rt, 1);
BOut.OOP_Drag_Add_RT        = oop_drag_rt;
BOut.OOP_Drag_Add_Nat_T     = sum(oop_drag_rt .* pop_rt, 1);
BOut.Fiscal_Save_Prev_KT    = Fisc_Prev_KT;
BOut.Fiscal_Save_LastYr_KT  = Fisc_Last_KT;
BOut.Fiscal_Save_Total_KT   = Fisc_Tot_KT;
BOut.Fiscal_Save_Prev_Nat_T = sum(Fisc_Prev_KT, 1);
BOut.Fiscal_Save_Last_Nat_T = sum(Fisc_Last_KT, 1);
BOut.Fiscal_Save_Nat_T      = sum(Fisc_Tot_KT,  1);
end

function ResOut = compute_vfi_residual_channels(U_Mat, u_init_vec, X_Bio_KT, dS_Topkis_JRKT, ...
    SDGCat, mode_str, lens_mask, M_Exp_JK, W_Norm_RK, Phi_Clin_JK, alpha_row, ...
    J_pre, J_tot, sj_base_col, surv_cum_0, age_wt_col, mort_wt_col, work_wt_col, Pop_Path_TxR, dt)
% Strips linear single-bill terms already wired in Compose_Policy_Bundle.m:
%   - C05 & C78 (>0) already shift Params.sj on ret_span
%   - C24 already shifts Params.delta_hc_mult & Params.G_Health_Regional_Drag (ebar_add)
% Retains 100% of all unmodeled commitments + 100% of cross-SDG Topkis synergy dS_Topkis_JRKT!

c2p = SDGCat.Code_To_Pos;
J   = numel(sj_base_col);
R   = size(W_Norm_RK, 1);
K   = SDGCat.K;

U_Surv_Res = U_Mat;
u0_surv    = u_init_vec;
if c2p(5) > 0
    U_Surv_Res(c2p(5), :) = 0.0;
    u0_surv(c2p(5))       = 0.0;
end
if c2p(78) > 0
    pos78 = (U_Surv_Res(c2p(78), :) > 0);
    U_Surv_Res(c2p(78), pos78) = 0.0;
    if u0_surv(c2p(78)) > 0, u0_surv(c2p(78)) = 0.0; end
end

U_HCD_Res = U_Mat;
u0_hcd    = u_init_vec;
if c2p(24) > 0
    U_HCD_Res(c2p(24), :) = 0.0;
    u0_hcd(c2p(24))       = 0.0;
end

X_Surv_KT = ((SDGCat.P_Mat * U_Surv_Res) + X_Bio_KT) .* lens_mask;
X_HCD_KT  = ((SDGCat.P_Mat * U_HCD_Res)  + X_Bio_KT) .* lens_mask;

if strcmp(mode_str, 'stationary')
    S_Surv_Tot = eval_stationary_lexis(X_Surv_KT(:, 1), M_Exp_JK, W_Norm_RK, alpha_row);
    S_HCD_Tot  = eval_stationary_lexis(X_HCD_KT(:, 1),  M_Exp_JK, W_Norm_RK, alpha_row);
    S_Surv_Ad  = reshape(S_Surv_Tot((J_pre + 1):J_tot, :, :), [J, R, K, 1]);
    S_HCD_Ad   = reshape(S_HCD_Tot((J_pre + 1):J_tot, :, :),  [J, R, K, 1]);
else
    S0_Surv    = eval_stationary_lexis(((SDGCat.P_Mat * u0_surv) .* lens_mask), M_Exp_JK, W_Norm_RK, alpha_row);
    S0_HCD     = eval_stationary_lexis(((SDGCat.P_Mat * u0_hcd)  .* lens_mask), M_Exp_JK, W_Norm_RK, alpha_row);
    ST_Surv    = eval_transition_lexis(X_Surv_KT, S0_Surv, M_Exp_JK, W_Norm_RK, alpha_row);
    ST_HCD     = eval_transition_lexis(X_HCD_KT,  S0_HCD,  M_Exp_JK, W_Norm_RK, alpha_row);
    S_Surv_Ad  = ST_Surv((J_pre + 1):J_tot, :, :, :);
    S_HCD_Ad   = ST_HCD((J_pre + 1):J_tot,  :, :, :);
end

Phi_4D     = reshape(Phi_Clin_JK, [J, 1, K, 1]);
S_Surv_Eff = (S_Surv_Ad .* Phi_4D) + dS_Topkis_JRKT;
S_HCD_Eff  = (S_HCD_Ad  .* Phi_4D) + dS_Topkis_JRKT;

B_Surv = map_bode3_channels(S_Surv_Eff, SDGCat, sj_base_col, surv_cum_0, ...
    age_wt_col, mort_wt_col, work_wt_col, Pop_Path_TxR, dt);
B_HCD  = map_bode3_channels(S_HCD_Eff,  SDGCat, sj_base_col, surv_cum_0, ...
    age_wt_col, mort_wt_col, work_wt_col, Pop_Path_TxR, dt);

ResOut = struct();
T_res        = size(S_Surv_Eff, 4);
lh_res_jrt   = reshape(reshape(permute(S_Surv_Eff, [1, 2, 4, 3]), [J * R * T_res, K]) * SDGCat.Elast_Surv_LogHaz, [J, R, T_res]);
haz_mult_res = (1.0 - B_Surv.sj_JRT) ./ max(1e-6, 1.0 - sj_base_col);
haz_mult_res(abs(lh_res_jrt) < 1e-15) = 1.0;
ResOut.sj_LogHaz_Mult_JRT  = haz_mult_res;
ResOut.sj_JRT              = B_Surv.sj_JRT;
ResOut.LifeExp20_Delta_RT  = B_Surv.LifeExp20_Delta_RT;
ResOut.DeltaHC_Mult_RT     = B_HCD.DeltaHC_Mult_RT;
ResOut.DeltaHC_Mult_Nat_T  = B_HCD.DeltaHC_Mult_Nat_T;
ResOut.OOP_Drag_Add_RT     = B_HCD.OOP_Drag_Add_RT;
ResOut.OOP_Drag_Add_Nat_T  = B_HCD.OOP_Drag_Add_Nat_T;
end

function DS = compute_dreze_stern_shadow_ledger(S_Ad_JRKT, U_Mat, SDGCat, age_wt_col, Pop_Path_TxR)
[J, R, K, T] = size(S_Ad_JRKT);
S_J_RKT      = reshape(S_Ad_JRKT, [J, R * K * T]);
S_Age_RKT    = reshape(age_wt_col' * S_J_RKT, [R, K, T]);
pop_r_1_t    = reshape(Pop_Path_TxR', [R, 1, T]);
S_Bar_KT     = reshape(sum(S_Age_RKT .* pop_r_1_t, 1), [K, T]); % [K x T]

g0_col       = SDGCat.Baseline_Shadow_Val(:);                   % [K x 1]
Phi_Lin_T    = g0_col' * S_Bar_KT;                              % [1 x T]
Phi_Cng_T    = 0.5 * sum(S_Bar_KT .* (SDGCat.Gamma_Diag    * S_Bar_KT), 1);
Phi_Top_T    = 0.5 * sum(S_Bar_KT .* (SDGCat.Gamma_OffDiag * S_Bar_KT), 1);
Phi_Tot_T    = Phi_Lin_T + Phi_Cng_T + Phi_Top_T;

Grad_S_KT    = g0_col + SDGCat.Gamma_S * S_Bar_KT;              % [K x T]
Lambda_U_MT  = SDGCat.P_Mat' * Grad_S_KT;                       % [M x T]
Pol_Top_MT   = SDGCat.P_Mat' * (SDGCat.Gamma_OffDiag * S_Bar_KT);
Pol_Cng_MT   = SDGCat.P_Mat' * (SDGCat.Gamma_Diag    * S_Bar_KT);

Blind_Tikh_KT = SDGCat.Pi_Tikh_Blind * Grad_S_KT;               % [K x T]

% Coalition-orthogonal nullspace shadow price at terminal/steady-state slice & across T:
u_ref_col     = U_Mat(:, end);
act_mask      = (abs(u_ref_col) > 1e-12);
if any(act_mask)
    P_act         = SDGCat.P_Mat(:, act_mask);
    Pi_Coal_Orth  = eye(K) - P_act * pinv(P_act);
else
    Pi_Coal_Orth  = eye(K);
end
Blind_Coal_KT = Pi_Coal_Orth * Grad_S_KT;

DS = struct();
DS.S_Nat_AgeWeighted_KT     = S_Bar_KT;
DS.Potential_Phi_T          = Phi_Tot_T;
DS.Phi_Linear_T             = Phi_Lin_T;
DS.Phi_Congest_T            = Phi_Cng_T;
DS.Phi_Topkis_T             = Phi_Top_T;
DS.Marginal_SDG_Shadow_KT   = Grad_S_KT;
DS.Policy_Shadow_Lambda_MT  = Lambda_U_MT;
DS.Policy_Topkis_Synergy_MT = Pol_Top_MT;
DS.Policy_Congestion_MT     = Pol_Cng_MT;
DS.BlindSpot_Tikhonov_KT    = Blind_Tikh_KT;
DS.BlindSpot_Coalition_KT   = Blind_Coal_KT;
DS.Pi_Coalition_Orth        = Pi_Coal_Orth;
end

function X_Bio_KT = compute_biophysical_ndc_residual(U_Mat, SDGCat, Opts, T)
K        = SDGCat.K;
X_Bio_KT = zeros(K, T);
if ~isfield(Opts, 'TransPath') || ~isstruct(Opts.TransPath)
    return;
end
if ~logical(get_opt(Opts, 'Couple_Biophysical_NDC', true))
    return;
end
TP = Opts.TransPath;
if ~isfield(TP, 'E_gross_path') || numel(TP.E_gross_path) ~= T
    return;
end

c2p     = SDGCat.Code_To_Pos;
u11_row = zeros(1, T);
u51_row = zeros(1, T);
if c2p(11) > 0, u11_row = max(0.0, U_Mat(c2p(11), :)); end
if c2p(51) > 0, u51_row = max(0.0, U_Mat(c2p(51), :)); end

abate_path  = max(0.0, 1.0 - double(TP.E_gross_path(:))');
already_s01 = 0.35 * u11_row + 0.33 * u51_row;
resid_abate = max(0.0, abate_path - already_s01);

s_nat_row = zeros(1, T);
if isfield(TP, 'S_native_path') && numel(TP.S_native_path) == T
    s_nat_row = max(0.0, double(TP.S_native_path(:))');
end
th_ag_row = zeros(1, T);
if isfield(TP, 'T_NDC_Path') && istable(TP.T_NDC_Path) && height(TP.T_NDC_Path) == T
    th_ag_row = max(0.0, double(TP.T_NDC_Path.Theta_Ag(:))');
end
riparian_path = s_nat_row + 0.25 * th_ag_row;
already_s02   = 0.39 * u51_row;
resid_riparian= max(0.0, riparian_path - already_s02);

X_Bio_KT(1, :) = 0.18 * resid_abate;    % S01_CleanAir_SmokeFree
X_Bio_KT(2, :) = 0.22 * resid_riparian; % S02_SafeWater_NitrateWASH
end

%% ========================================================================
%  TRAJECTORY & BUNDLE RESOLVER (STATIONARY + DYNAMIC TRANSITION MODES)
%  ========================================================================
function [U_Mat, mode_str, Trans_Years, Pop_Path_TxR, u_init_vec, lbl] = ...
    resolve_policy_trajectory(Params, SpecOrPath, SDGCat, Opts)

M       = SDGCat.M;
CIDs    = SDGCat.Commitment_IDs;
Regions = Params.Regions;
R       = numel(Regions);
dt      = double(Params.dt);

w0_row = Params.Pop_Weights_4(:)';
w0_row = w0_row / sum(w0_row);

if isfield(Opts, 'u_Init') && ~isempty(Opts.u_Init)
    u_init_vec = resolve_single_u_vec(Params, Opts.u_Init, CIDs, Opts);
else
    u_init_vec = zeros(M, 1);
end

has_tp = isfield(Opts, 'TransPath') && isstruct(Opts.TransPath) && isfield(Opts.TransPath, 'T_trans');
T_req  = double(get_opt(Opts, 'T_trans', 0));
if has_tp && T_req <= 0
    T_req = double(Opts.TransPath.T_trans);
end

req_mode = lower(strtrim(char(get_opt(Opts, 'Mode', 'auto'))));

% Case A: Explicit [M x T] numeric trajectory matrix (T >= 2)
if isnumeric(SpecOrPath) && ~isempty(SpecOrPath) && size(SpecOrPath, 1) == M && size(SpecOrPath, 2) >= 2
    U_Mat    = double(SpecOrPath);
    T        = size(U_Mat, 2);
    mode_str = 'transition';
    lbl      = char(get_opt(Opts, 'Label', 'Custom_Trajectory_Path'));
% Case B: Two-phase {Spec_SS1, Spec_SS2} cell pair with TransPath / T_phase2_yr
elseif iscell(SpecOrPath) && numel(SpecOrPath) == 2 && (has_tp || T_req >= 2 || strcmp(req_mode, 'transition')) && ...
       logical(get_opt(Opts, 'TwoPhasePair', false))
    if T_req < 2, T_req = round(60.0 / dt); end
    T      = T_req;
    [u1, lbl1] = resolve_single_u_vec(Params, SpecOrPath{1}, CIDs, Opts);
    [u2, lbl2] = resolve_single_u_vec(Params, SpecOrPath{2}, CIDs, Opts);
    yrs_t      = ((0:(T - 1))' * dt);
    if has_tp && isfield(Opts.TransPath, 'Trans_Years')
        yrs_t = double(Opts.TransPath.Trans_Years(:));
    end
    t_p2   = double(get_opt(Opts, 'T_phase2_yr', 20.0));
    if has_tp && isfield(Opts.TransPath, 'T_phase2_yr')
        t_p2 = double(Opts.TransPath.T_phase2_yr);
    end
    is_p2  = double(yrs_t(:)' >= t_p2);
    U_Mat  = u1 .* (1.0 - is_p2) + u2 .* is_p2;
    mode_str = 'transition';
    lbl      = sprintf('%s -> %s', lbl1, lbl2);
else
    % Resolve single [M x 1] commitment vector
    [u_col, lbl] = resolve_single_u_vec(Params, SpecOrPath, CIDs, Opts);
    if strcmp(req_mode, 'transition') || has_tp || T_req >= 2
        if T_req < 2, T_req = round(60.0 / dt); end
        T        = T_req;
        ramp_w   = reshape(get_opt(Opts, 'RampWeights', ones(1, T)), [1, T]);
        U_Mat    = u_init_vec + (u_col - u_init_vec) .* ramp_w;
        mode_str = 'transition';
    else
        T        = 1;
        U_Mat    = u_col;
        mode_str = 'stationary';
    end
end

if has_tp && isfield(Opts.TransPath, 'Trans_Years') && numel(Opts.TransPath.Trans_Years) == T
    Trans_Years = double(Opts.TransPath.Trans_Years(:));
else
    Trans_Years = (0:(T - 1))' * dt;
end

if has_tp && isfield(Opts.TransPath, 's_HH_path') && isequal(size(Opts.TransPath.s_HH_path), [T, R])
    Pop_Path_TxR = double(Opts.TransPath.s_HH_path);
    Pop_Path_TxR = Pop_Path_TxR ./ sum(Pop_Path_TxR, 2);
else
    Pop_Path_TxR = repmat(w0_row, T, 1);
end
end

function [u_col, lbl] = resolve_single_u_vec(Params, Spec, CIDs, Opts)
M = numel(CIDs);
if isempty(Spec)
    u_col = zeros(M, 1);
    lbl   = 'Baseline_Zero';
    return;
end
if isnumeric(Spec)
    if numel(Spec) ~= M
        error('IGWelfare:InvalidUVector', 'Numeric policy vector must have length M=%d (got %d).', M, numel(Spec));
    end
    u_col = double(Spec(:));
    lbl   = char(get_opt(Opts, 'Label', 'Numeric_Commitment_Vector'));
    return;
end
if isstruct(Spec)
    if isfield(Spec, 'Effective_Dials') && isstruct(Spec.Effective_Dials)
        u_col = cellfun(@(c) double(Spec.Effective_Dials.(c)), CIDs(:));
        lbl   = char(get_opt(Spec, 'Bundle_Label', 'BundleMeta_Struct'));
        return;
    elseif all(isfield(Spec, CIDs))
        u_col = cellfun(@(c) double(Spec.(c)), CIDs(:));
        lbl   = char(get_opt(Opts, 'Label', 'Direct_Dials_Struct'));
        return;
    end
end
opts_no_led                     = Opts;
opts_no_led.Attach_SDG_Ledger   = false;
opts_no_led.Enable_SDG_Feedback = false;
[~, ~, Meta] = Compose_Policy_Bundle(Params, struct(), Spec, opts_no_led, struct());
u_col        = cellfun(@(c) double(Meta.Effective_Dials.(c)), CIDs(:));
lbl          = Meta.Bundle_Label;
end

function val = get_opt(S, fname, defval)
if isstruct(S) && isfield(S, fname) && ~isempty(S.(fname))
    val = S.(fname);
else
    val = defval;
end
end

function val = get_def(S, fname, defval)
if isstruct(S) && isfield(S, fname) && ~isempty(S.(fname))
    val = S.(fname);
else
    val = defval;
end
end
