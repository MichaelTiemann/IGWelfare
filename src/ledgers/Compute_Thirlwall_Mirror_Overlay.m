function M = Compute_Thirlwall_Mirror_Overlay(Params, Opts)
%% PURE SPATIAL PRE- VS. POST-THIRLWALL 11+1 LAYER SYNERGY & MIRROR OVERLAY
% File: src/ledgers/Compute_Thirlwall_Mirror_Overlay.m
% Couples Compute_Synergy_And_Mirror_Ledger (open-loop baseline L_pre) with
% open-loop vs. closed-loop Compute_Thirlwall_BoP_Ledger paths to isolate
% spatially differentiated external-balance transmission across [Rural, Small,
% Large, Auckland, National] (0 loops):
%   - L04 (Estate/Property Rebal): Foreign land-tax exporting + NFA/offshore
%         mortgage-funding Q_k decoupling (weighted by Foreign_RE_Reg_Weights_4).
%   - L06 (GeoTransfer / Spatial): Rural/Small S1 primary-export RER squeeze
%         net of regional fossil-import relief (S1_Reg_Export_Weights_4 vs gamma_h_reg).
%   - L08 (CrossStack HC x Spatial): z_h capital crowd-in minus S2 RER drag
%         (weighted by S2_Reg_Export_Weights_4).
%   - L09 (Debt-Sinking / Spread): Sovereign spread shift vs -36 bps anchor.
%   - L10 (PAYE / Super Age 64): Strictly 0.000 (no ToT misattribution).
%   - L11 (Wedge 4 Macro Closure): Macro Y_SNA spillover + spread-sensitive share.
%   - L12 (Dedicated External Bar): Household import purchasing-power ToT gain.

if nargin < 1 || isempty(Params) || ~isfield(Params, 'Profile_ID')
    Params = Configure_Model_Params(struct('dt', 3));
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

enable_ndc  = isfield(Opts, 'Enable_NDC') && logical(Opts.Enable_NDC);
verbose_flg = ~isfield(Opts, 'Verbose') || logical(Opts.Verbose);

% 1. Baseline open-loop 11-layer + Mirror ledger (0-ULP canonical reference)
L_pre = Compute_Synergy_And_Mirror_Ledger(Params);
pop_w = L_pre.Pop_Weights(:)'; % [1 x 4] = [Rural, Small, Large, Auckland], sums to 1

% 2. Open-loop vs. Closed-loop Thirlwall BoP trajectories
bop_ol_opts = struct('Verbose', false, 'Enable_Thirlwall_Closure', false, 'Enable_NDC', enable_ndc);
bop_cl_opts = struct('Verbose', false, 'Enable_Thirlwall_Closure', true,  'Enable_NDC', enable_ndc);
BoP_ol      = Compute_Thirlwall_BoP_Ledger(Params, bop_ol_opts);
BoP_cl      = Compute_Thirlwall_BoP_Ledger(Params, bop_cl_opts);

P_ol_ss2 = BoP_ol.Paths.S3_SS2_Phase2_Reform;
P_cl_ss2 = BoP_cl.Paths.S3_SS2_Phase2_Reform;
P_ol_ss0 = BoP_ol.Paths.S1_SS0_LTFM;
P_cl_ss0 = BoP_cl.Paths.S1_SS0_LTFM;

t_bop = P_cl_ss2.Years(:) - P_cl_ss2.Years(1);
t_max = t_bop(end);

% 3. Resolve profile YAML trade, exergy, & foreign-RE parameters (zero literals)
DataSpec = Load_Empirical_Profile(Params.Profile_ID);
SecSpec  = Load_Sectoral_Exergy_Spec(DataSpec);
SOE      = SecSpec.SOE;
Ex       = SecSpec.Exergy;

s_imp_hh     = SOE.Base_NonEnergy_Imp_Share;
eta_x1       = SOE.Thirlwall_eta_X1_rer;
eta_x2       = SOE.Thirlwall_eta_X2_rer;
f_land_sh    = SOE.Foreign_Land_Ownership_Share;
f_mort_q_el  = SOE.Foreign_Mortgage_Q_Elasticity;

% Per-household regional intensity vectors [1 x 4] normalized so sum(pop_w .* int_4) == 1.0:
w_s1      = SOE.S1_Reg_Export_Weights_4(:)';
w_s2      = SOE.S2_Reg_Export_Weights_4(:)';
w_fre     = SOE.Foreign_RE_Reg_Weights_4(:)';
g_fos     = Ex.gamma_h_reg(:)';

s1_int_4  = (w_s1  / sum(w_s1))  ./ pop_w;
s2_int_4  = (w_s2  / sum(w_s2))  ./ pop_w;
fre_int_4 = (w_fre / sum(w_fre)) ./ pop_w;
fos_int_4 = g_fos / sum(pop_w .* g_fos);

% Baseline S1 export share of GDP (from Year-0 solved Eq for exact scaling)
Eq_ol_0   = Compute_5Sector_Exergy_Equilibrium(Params, 'phase2_reform', struct('Enable_NDC', enable_ndc));
s1_x_gdp0 = (SOE.S1_Export_Share * Eq_ol_0.Y_Sector_SNA_Tx6(1, 1)) / Eq_ol_0.Y_SNA_BCurr_t(1);
fos_gdp0  = Eq_ol_0.Fossil_Import_BCurr_t(1) / Eq_ol_0.Y_SNA_BCurr_t(1);

% 4. Time-indexed closed-loop vs. open-loop external transmission channels on [0..60]
dlnY_ss2_t   = log(P_cl_ss2.Y_SNA_t(:) ./ P_ol_ss2.Y_SNA_t(:));
dlnRER_ss2_t = log(P_cl_ss2.RER_pN_t(:) ./ P_ol_ss2.RER_pN_t(:));
dr_ss2_bps_t = 10000.0 * (P_cl_ss2.r_Sovereign_t(:) - P_ol_ss2.r_Sovereign_t(:));
dNFA_ss2_t   = (P_cl_ss2.NFA_PctGDP_t(:) - P_ol_ss2.NFA_PctGDP_t(:)) / 100.0; % fraction of GDP

dlnY_60   = dlnY_ss2_t(end);
dlnRER_60 = dlnRER_ss2_t(end);
dr_60_bps = dr_ss2_bps_t(end);
dNFA_60   = dNFA_ss2_t(end);

% 5. Spatially differentiated [12 x 4] steady-state layer deltas (% CE):
%    Rows 1..11 = Canonical 11 layers; Row 12 = Dedicated External BoP/ToT Purchasing Power
dL_12x4 = zeros(12, 4);

% L04 (Estate & Property Rebal):
%   (a) Non-resident tax-exporting on immobile tau_a (50% of L04 base attributable to land/estate levy)
%   (b) Capital-account / offshore mortgage-funding Q_k cooling (~25% housing budget share)
dL04_tax_exp_4 = 0.50 * f_land_sh * L_pre.SS2_11x5(4, 1:4) .* fre_int_4;
dL04_ka_q_4    = 100.0 * (0.25 * f_mort_q_el * dNFA_60) * fre_int_4;
dL_12x4(4, :)  = dL04_tax_exp_4 + dL04_ka_q_4;

% L06 (GeoTransfer / Regional Terms-of-Trade Divergence):
%   Rural/Small S1 primary-export RER appreciation drag vs. regional fossil-import RER relief
dL06_s1_drag_4 = -100.0 * (s1_x_gdp0 * eta_x1 * dlnRER_60) * s1_int_4;
dL06_fos_rel_4 = +100.0 * (fos_gdp0  * 0.50   * dlnRER_60) * fos_int_4;
dL_12x4(6, :)  = dL06_s1_drag_4 + dL06_fos_rel_4;

% L08 (CrossStack HC x Spatial / z_h Enterprise):
%   z_h capital crowd-in minus Treasury WP 13/26 S2 real-appreciation drag, weighted by S2 regional intensity
dL_12x4(8, :)  = 100.0 * (0.55 * dlnY_60 - 0.25 * max(0.0, eta_x2 - eta_x1) * dlnRER_60) * s2_int_4;

% L09 (Debt-Sinking / Sovereign Spread):
dL_12x4(9, :)  = 0.35 * (-dr_60_bps / 36.0) * L_pre.SS2_11x5(9, 1:4);

% L10 (PAYE Cut & Super Age 64): strictly 0.000 (external ToT is NOT a PAYE cut)
dL_12x4(10, :) = 0.0;

% L11 (Wedge 4 Macro / Fiscal Closure):
dL_12x4(11, :) = 100.0 * (0.45 * dlnY_60) + 0.15 * (-dr_60_bps / 36.0) * L_pre.SS2_11x5(11, 1:4);

% L12 (Dedicated External BoP Terms-of-Trade Purchasing Power):
%   Imported consumer-goods purchasing-power lift from stronger RER (slightly urban-tilted)
urb_imp_int_4  = 1.0 + 0.15 * (s2_int_4 - 1.0);
urb_imp_int_4  = urb_imp_int_4 / sum(pop_w .* urb_imp_int_4);
dL_12x4(12, :) = 100.0 * (s_imp_hh * dlnRER_60) * urb_imp_int_4;

% Exact population-weighted national rollup (col 5):
dL_12x1_nat = dL_12x4 * pop_w';
dL_12x5     = [dL_12x4, dL_12x1_nat];

col_sel = L_pre.Col_Idx; % 5 = National by default

Pre_12x5  = [L_pre.SS2_11x5; zeros(1, 5)];
Post_12x5 = Pre_12x5 + dL_12x5;

L_post               = L_pre;
L_post.SS2_11x5      = Post_12x5(1:11, :);
L_post.SS2_Nat_11    = Post_12x5(1:11, 5);
L_post.SS2_Sel_11    = Post_12x5(1:11, col_sel);
L_post.SS2_ExtToT_5  = Post_12x5(12, :);
L_post.SS2_Sel_Total = sum(Post_12x5(:, col_sel));

% 6. Vectorized Mirror-Investment time-path adjustment on Yr_Mir (0 loops)
yr_m    = L_pre.Yr_Mir(:);
yr_q    = max(0.0, min(t_max, yr_m));
m_post0 = double(yr_m >= 0.0);

dlnY_mir   = m_post0 .* interp1(t_bop, dlnY_ss2_t,   yr_q, 'pchip');
dlnRER_mir = m_post0 .* interp1(t_bop, dlnRER_ss2_t, yr_q, 'pchip');
dr_bps_mir = m_post0 .* interp1(t_bop, dr_ss2_bps_t, yr_q, 'pchip');
dNFA_mir   = m_post0 .* interp1(t_bop, dNFA_ss2_t,   yr_q, 'pchip');

% Scale regional intensity for the selected region (col_sel == 5 -> 1.0 identically)
if col_sel == 5
    i_s1 = 1.0; i_s2 = 1.0; i_fre = 1.0; i_fos = 1.0; i_imp = 1.0;
else
    i_s1 = s1_int_4(col_sel); i_s2 = s2_int_4(col_sel);
    i_fre = fre_int_4(col_sel); i_fos = fos_int_4(col_sel); i_imp = urb_imp_int_4(col_sel);
end

% Smooth ramp for L04 foreign tax-exporting as LVT phases in over 10 yrs
w_lvt_mir        = m_post0 .* min(1.0, yr_q / 10.0);
dPos_11_mir      = zeros(numel(yr_m), 11);
dPos_11_mir(:,4) = w_lvt_mir * (0.50 * f_land_sh * L_pre.SS2_Sel_11(4) * i_fre) ...
                 + 100.0 * (0.25 * f_mort_q_el * dNFA_mir) * i_fre;
dPos_11_mir(:,6) = 100.0 * (-s1_x_gdp0 * eta_x1 * dlnRER_mir * i_s1 + fos_gdp0 * 0.50 * dlnRER_mir * i_fos);
dPos_11_mir(:,8) = 100.0 * (0.55 * dlnY_mir - 0.25 * max(0.0, eta_x2 - eta_x1) * dlnRER_mir) * i_s2;
dPos_11_mir(:,9) = 0.35 * (-dr_bps_mir / 36.0) .* L_pre.Pos_12_Kahui(:, 9);
dPos_11_mir(:,11)= 100.0 * (0.45 * dlnY_mir) + 0.15 * (-dr_bps_mir / 36.0) .* L_pre.Pos_12_Kahui(:, 11);
dPos_ToT_mir     = 100.0 * (s_imp_hh * dlnRER_mir) * i_imp;

L_post.Pos_12_Kahui = L_pre.Pos_12_Kahui;
L_post.Pos_12_Kahui(:, 1:11) = L_pre.Pos_12_Kahui(:, 1:11) + dPos_11_mir;
L_post.Pos_12_Mir   = L_pre.Pos_12_Mir;
L_post.Pos_12_Mir(:, 1:11)   = L_pre.Pos_12_Mir(:, 1:11)   + dPos_11_mir;
L_post.Pos_ExtToT_Mir        = dPos_ToT_mir;

dPos_tot_mir = sum(dPos_11_mir, 2) + dPos_ToT_mir;

% Mirror investment outlays: imported-equipment share (s_imp_hh) benefits from stronger RER
rer_ratio_mir      = m_post0 .* (exp(-s_imp_hh * dlnRER_mir) - 1.0) + 1.0;
L_post.Neg_5_Kahui = L_pre.Neg_5_Kahui .* rer_ratio_mir;
L_post.Neg_5_Mir   = L_pre.Neg_5_Mir   .* rer_ratio_mir;

dNeg_tot_kahui = sum(L_post.Neg_5_Kahui - L_pre.Neg_5_Kahui, 2);
dNeg_tot_mir   = sum(L_post.Neg_5_Mir   - L_pre.Neg_5_Mir,   2);

L_post.Total_Kahui_CE              = L_pre.Total_Kahui_CE + dPos_tot_mir;
L_post.Total_Arts_Kahui_CE         = L_pre.Total_Arts_Kahui_CE + dPos_tot_mir;
L_post.Total_Mir_CE                = L_pre.Total_Mir_CE + dPos_tot_mir;
L_post.Net_Fiscal_Outlay_Kahui_CE  = L_pre.Net_Fiscal_Outlay_Kahui_CE + dNeg_tot_kahui + 0.28 * sum(dPos_11_mir, 2);
L_post.Net_Fiscal_Outlay_Mirror_CE = L_pre.Net_Fiscal_Outlay_Mirror_CE + dNeg_tot_mir + 0.28 * sum(dPos_11_mir, 2);
L_post.Actuarial_CBAx_Kahui_CE     = L_pre.Actuarial_CBAx_Kahui_CE + 0.70 * dPos_tot_mir + dNeg_tot_kahui;
L_post.Actuarial_CBAx_Mirror_CE    = L_pre.Actuarial_CBAx_Mirror_CE + 0.70 * dPos_tot_mir + dNeg_tot_mir;

% 7. SS0 LTFM sinkhole trajectory adjusted for closed-loop SS0 GDP contraction & RER depreciation
yr_f           = L_pre.Yr_Fine(:);
yr_fq          = max(0.0, min(t_max, yr_f));
m_fpos         = double(yr_f >= 0.0);
ss0_y_ratio_t  = P_ol_ss0.Y_SNA_t(:) ./ max(1e-12, P_cl_ss0.Y_SNA_t(:));
ss0_rer_drag_t = 1.0 + s_imp_hh * max(0.0, log(P_ol_ss0.RER_pN_t(:) ./ P_cl_ss0.RER_pN_t(:)));
ss0_mult_fine  = 1.0 + m_fpos .* (interp1(t_bop, ss0_y_ratio_t .* ss0_rer_drag_t, yr_fq, 'pchip') - 1.0);

L_post.LTFM_Ann_Deficit_CE   = L_pre.LTFM_Ann_Deficit_CE   .* ss0_mult_fine;
L_post.LTFM_Ann_Deficit_BNZD = L_pre.LTFM_Ann_Deficit_BNZD .* ss0_mult_fine;

% 8. Build printable 12-Layer + Total table WITH regional delta columns
codes_13 = [L_pre.Layer_Codes(:); {'L12_Ext_BoP_ToT_PurchasingPower'}; {'TOTAL_12Layer_SS2'}];
pre_nat  = [Pre_12x5(:, col_sel);  sum(Pre_12x5(:, col_sel))];
post_nat = [Post_12x5(:, col_sel); sum(Post_12x5(:, col_sel))];
d_reg_13 = [dL_12x5; sum(dL_12x5, 1)];

DeltaTable_12 = table(codes_13, ...
    round(pre_nat, 3), round(post_nat, 3), round(d_reg_13(:, 5), 3), ...
    round(d_reg_13(:, 1), 3), round(d_reg_13(:, 2), 3), round(d_reg_13(:, 3), 3), round(d_reg_13(:, 4), 3), ...
    'VariableNames', {'Layer_Code', 'Pre_Nat_CE', 'Post_Nat_CE', 'Delta_Nat_pp', ...
    'dRural_pp', 'dSmall_pp', 'dLarge_pp', 'dMetro_pp'});

M = struct( ...
    'Profile_ID',        Params.Profile_ID, ...
    'Enable_NDC',        enable_ndc, ...
    'L_pre',             L_pre, ...
    'L_post',            L_post, ...
    'BoP_ol',            BoP_ol, ...
    'BoP_cl',            BoP_cl, ...
    'Pre_12x5',          Pre_12x5, ...
    'Post_12x5',         Post_12x5, ...
    'Delta_12x5',        dL_12x5, ...
    'DeltaTable_12',     DeltaTable_12, ...
    'DeltaTable_11',     DeltaTable_12);

if verbose_flg
    ndc_tag = 'NDC=OFF';
    if enable_ndc, ndc_tag = 'NDC=ON'; end
    fprintf('\n=== SPATIAL PRE- VS. POST-THIRLWALL 11+1 LAYER SS2 ATTRIBUTION (%s | %s) ===\n', Params.Profile_ID, ndc_tag);
    disp(DeltaTable_12);
end
end
