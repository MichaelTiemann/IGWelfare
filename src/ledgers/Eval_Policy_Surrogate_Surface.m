function S = Eval_Policy_Surrogate_Surface(u_in, Opts)
%% UNIFIED 32-COMMITMENT TWO-CHANNEL POLICY SURROGATE ENGINE (C01..C90)
% File: src/ledgers/Eval_Policy_Surrogate_Surface.m
% Bit-for-bit MATLAB / GNU Octave mirror of IGW_ENGINE in igwelfare_policy_mirage_explorer.html:
%   - Strictly commutative multiplicative/additive operator composition (zero order dependence)
%   - Two-Channel Shock/Reform residual decomposition: R(u_shk) + [R(u_shk + u_ref) - R(u_shk)]
%   - Statutory SS1 Fiscal Rebalance (C73 > 0 closes post-2026 unbacked C06 structural bleed)
%   - Returns all 7 Public-Finance & ACC Actuarial Lenses, 4-Region state shifts,
%     LTFM Net Migration (+/- %), 2^m Active-Lane Shapley attributions, and Implied SS CE (%).
%
% Input `u_in` may be:
%   - [32 x 1] dense catalog vector ordered across C01..C11, C21..C31, C41, C51, C71..C78
%   - [26 x 1] or [18 x 1] legacy vector (auto-mapped losslessly onto the 32 atomic commitments)
%   - struct with fields 'C01'..'C78' or expression string ('full16', 'coalition_2026', 'ss2', 'hole_ss2', '+c71, +c72')

% Cache invariant 34-bill catalog, 43x43 Comp_Mat & P0 anchor
persistent StaticCtx;
if isempty(StaticCtx)
    StaticCtx = build_static_surrogate_ctx();
end

if nargin < 2 || isempty(Opts), Opts = struct(); end
prof_tag  = get_opt(Opts, 'Profile_Tag', 'Dunedin_22');
audit_idx = get_opt(Opts, 'Audit_Idx',   6); % 1-based index into 2023:2065 -> 6 = 2028 (Yr 5), 16 = 2038, 43 = 2065
do_shap   = get_opt(Opts, 'Compute_Lane_Shapley', false);

Cat       = StaticCtx.Cat;
uVecRaw   = normalize_u_input(u_in, Cat);
nC        = StaticCtx.nC;
yr        = StaticCtx.yr;
[uVec, Debt_B0, Tax_B0, GDP_B, Comp_Mat, Opts] = ...
    resolve_surrogate_ltfm_vintage(uVecRaw, yr, StaticCtx, Opts);
disc_25   = StaticCtx.disc_25;
disc_80   = StaticCtx.disc_80;
disc_srtp = StaticCtx.disc_srtp;

has_dc_surr = isfield(Opts, 'Couple_DC_Exergy') || isfield(Opts, 'phi_DC_N') || isfield(Opts, 'phi_DC_S') ...
           || isfield(Opts, 'DC_Load_Sched_N')  || isfield(Opts, 'DC_Load_Sched_S');
if abs(get_opt(Opts, 'Nu_Kaiako', 0.350) - 0.350) < 1e-15 && ~has_dc_surr
    P0 = StaticCtx.P0_def;
else
    P0 = compose_bundle_32(zeros(nC, 1), true, Cat, Opts);
end
S  = eval_core_vector(uVec, P0, Cat, yr, Debt_B0, Tax_B0, GDP_B, Comp_Mat, disc_25, disc_80, disc_srtp, prof_tag, audit_idx, Opts);

if do_shap
    [S.Active_Lanes, S.Silo_By_Lane_PV25, S.Shapley_4Lane_PV25, S.Silo_Sum_PV25] = ...
        compute_lane_shapley_pv25(uVec, P0, Cat, yr, Debt_B0, Tax_B0, GDP_B, Comp_Mat, disc_25, disc_80, disc_srtp, prof_tag, audit_idx, Opts);
    S.Additionality_Wedge_PV25 = S.PV25_BNZD - S.Silo_Sum_PV25;
end
if logical(get_opt(Opts, 'Include_OptionB_ViewC', false))
    S.ViewC = eval_viewc_optionb(uVec, P0, Cat, yr, Debt_B0, Tax_B0, GDP_B, disc_25, prof_tag, Opts);
end
end

%% ========================================================================
%  CORE VECTORIZED TWO-CHANNEL EVALUATOR (ZERO TIME LOOPS)
%  ========================================================================
function L = eval_core_vector(uVec, P0, Cat, yr, Debt_B0, Tax_B0, GDP_B, Comp_Mat, disc_25, disc_80, disc_srtp, prof_tag, audit_idx, Opts)
qAct     = uVec .* Cat.RefDir; % >0 = 2024-26 Shock direction; <0 = +Reform / SS1 / SS2
clmEff   = double(qAct >= 0) .* Cat.Claimed + double(qAct < 0) .* Cat.ClaimedPos;
wAct     = abs(uVec) .* clmEff;
sumW     = sum(wAct);

uShk     = uVec .* double(qAct > 0);
wShk     = abs(uShk) .* Cat.Claimed;
wRef     = abs(uVec) .* double(qAct < 0) .* Cat.ClaimedPos;
shockWt  = sum(wShk);
reformWt = sum(wRef);

tauShk = 5.5; if shockWt  > 0, tauShk = sum(wShk .* Cat.Tau)    / shockWt;  end
tauRef = 9.5; if reformWt > 0, tauRef = sum(wRef .* Cat.TauPos) / reformWt; end

lsNeg = zeros(4, 1); lsPos = zeros(4, 1);
isRefPos = Cat.IsRefPos;
vNegAll  = isRefPos .* max(0.0, -uVec) + (~isRefPos) .* max(0.0,  uVec) .* Cat.PairScale;
vPosAll  = isRefPos .* max(0.0,  uVec) + (~isRefPos) .* max(0.0, -uVec) .* Cat.PairScale;
for ln = 1:4
    idxL      = Cat.LaneIdx{ln};
    lsNeg(ln) = sum(vNegAll(idxL));
    lsPos(ln) = sum(vPosAll(idxL));
end
pairNeg = lsNeg(1)*lsNeg(2) + lsNeg(1)*lsNeg(3) + lsNeg(2)*lsNeg(3) + 0.65 * sum(lsNeg(1:3)) * lsNeg(4);
pairPos = lsPos(1)*lsPos(2) + lsPos(1)*lsPos(3) + lsPos(2)*lsPos(3) + 0.65 * sum(lsPos(1:3)) * lsPos(4);

u24_hosp = u_by_code(uVec, Cat, 24); u05_tob = u_by_code(uVec, Cat, 5);
cgNeg = min(0.32, 0.016 * pairNeg + 0.14 * max(0.0, -u24_hosp) * max(0.0, -u05_tob));
cgPos = min(0.36, 0.018 * pairPos + 0.14 * max(0.0,  u24_hosp) * max(0.0,  u05_tob));
mShk  = 1.0 + cgNeg;
mRef  = 1.0 + cgPos;

P1    = compose_bundle_32(uVec, false, Cat, Opts);
RAll  = extract_raw_coefs(P1, P0, uVec, Cat);
RZero = struct('dTauL',0,'dTauK',0,'hRaw',0,'cRaw',0,'sRaw',0,'oRaw',0,'uRetSoc',0);

if shockWt > 0 && reformWt > 0
    PShk = compose_bundle_32(uShk, false, Cat, Opts);
    RShk = extract_raw_coefs(PShk, P0, uShk, Cat);
    RRem = struct('dTauL',   RAll.dTauL   - RShk.dTauL,   'dTauK', RAll.dTauK - RShk.dTauK, ...
                  'hRaw',    RAll.hRaw    - RShk.hRaw,    'cRaw',  RAll.cRaw  - RShk.cRaw, ...
                  'sRaw',    RAll.sRaw    - RShk.sRaw,    'oRaw',  RAll.oRaw  - RShk.oRaw, ...
                  'uRetSoc', RAll.uRetSoc - RShk.uRetSoc);
elseif shockWt > 0
    RShk = RAll; RRem = RZero;
else
    RShk = RZero; RRem = RAll;
end

scGdp = GDP_B / 452.2;
kMir  = double(yr >= 2024) .* exp(-max(0.0, yr - 2027.5) / 4.5);
kStr  = double(yr >= 2024) .* (0.48 + 0.52 * exp(-max(0.0, yr - 2028.0) / 10.0)) .* scGdp;

% Vectorized [43 x nC] Upfront Cash Kernel Matrix (35 domestic cube + C33 boundary):
ms_row     = Cat.MirageSign(:)';                                     % [1 x nC]
K_43x32    = kMir * double(ms_row >= 0) + kStr * double(ms_row < 0); % [43 x nC]
signed_mir = double(qAct >= 0) .* (qAct .* Cat.MirageSign) + double(qAct < 0) .* ((-qAct) .* Cat.MiragePosSign);
amp_32x1   = signed_mir .* (clmEff / 4.0);                           % [nC x 1]

% Statutory SS1 Fiscal Rebalance (C73 > 0) closes post-2026 unbacked C06 income-tax bleed:
u73Act = min(1.0, max(0.0, u_by_code(uVec, Cat, 73)));
posC06 = find(Cat.CodeNum == 6, 1);
if qAct(posC06) > 0 && u73Act > 0
    closeRamp = double(yr >= 2027) .* min(1.0, max(0.0, (yr - 2026.0) / 2.0));
    K_43x32(:, posC06) = K_43x32(:, posC06) .* (1.0 - 0.92 * u73Act * closeRamp);
end

% C23 (iReX Ferry break fee in FY24-25) & C75 x C76 self-retiring Geo-Bridge post-2036:
upfrontB = K_43x32 * amp_32x1 ...
         - 0.35 * max(0.0, -u_by_code(uVec, Cat, 23)) * double(yr == 2024 | yr == 2025);
geoRet   = max(0.0, u_by_code(uVec, Cat, 75)) * max(0.0, u_by_code(uVec, Cat, 76));
if geoRet > 0
    upfrontB = upfrontB + double(yr >= 2036) .* (0.85 * 0.42 * geoRet ./ (1.0 + exp(-(yr - 2040.0) / 2.5))) .* scGdp;
end

onShk = double(yr >= 2024) .* (1.0 - exp(-max(0.0, yr - 2024.0) / tauShk));
onRef = double(yr >= 2024) .* (1.0 - exp(-max(0.0, yr - 2024.0) / tauRef));

hTail = (mShk * RShk.hRaw    * onShk + mRef * RRem.hRaw    * onRef) .* scGdp;
cTail = (mShk * RShk.cRaw    * onShk + mRef * RRem.cRaw    * onRef) .* scGdp;
sTail = (mShk * RShk.sRaw    * onShk + mRef * RRem.sRaw    * onRef) .* scGdp;
oTail = (mShk * RShk.oRaw    * onShk + mRef * RRem.oRaw    * onRef) .* scGdp;
u13Tl = (RShk.uRetSoc * onShk + RRem.uRetSoc * onRef) .* scGdp;

netObegalB  = upfrontB + hTail + cTail + sTail;
fiscFlowPct = -(netObegalB ./ GDP_B) * 100.0;
debtShock   = Debt_B0 + Comp_Mat * fiscFlowPct;

chi_debt = get_opt(Opts, 'Chi_Debt_Quad', 0.00032);
clRamp   = 1.0 ./ (1.0 + exp(-(yr - 2033.0) / 3.2));
dDebt    = debtShock - Debt_B0;
payeDiv  = double(reformWt > 0) * (0.035 * min(0.0, dDebt) .* clRamp);
taxShk   = Tax_B0 + RAll.dTauL * (1.0 - 0.72 * clRamp) + 0.060 * max(0.0, dDebt) .* clRamp + payeDiv;

dCeSurf    = eval_doc3_surf(debtShock, taxShk, chi_debt) - eval_doc3_surf(Debt_B0, Tax_B0, chi_debt);
macroSurfB = 0.28 * (dCeSurf / 100.0) .* (0.58 * GDP_B);
dirOlgB    = (-0.095 * RAll.dTauK) * double(yr >= 2025) .* scGdp ...
           + 0.68 * u13Tl + 1.20 * hTail + 1.25 * cTail + 1.15 * sTail + oTail;

welfareFlowB = macroSurfB + dirOlgB;
cumPV25B     = cumtrapz(yr, disc_25 .* welfareFlowB);
pv25         = cumPV25B(end);
pv80         = trapz(yr, disc_80   .* welfareFlowB);
pvSrtp       = trapz(yr, disc_srtp .* welfareFlowB);
obegal4Yr    = sum(netObegalB(yr >= 2024 & yr <= 2027));

ce_dir_2065  = 100.0 * (dirOlgB(end)    / (0.58 * GDP_B(end)));
ce_mac_2065  = 100.0 * (macroSurfB(end) / (0.58 * GDP_B(end)));
ce_raw_2065  = ce_dir_2065 + ce_mac_2065;
reg_dir_4x1  = compute_regional_ce_proxy(P1, P0, ce_dir_2065);
reg_tot_4x1  = compute_regional_ce_proxy(P1, P0, ce_raw_2065);
if logical(get_opt(Opts, 'Skip_Actuarial', false))
    actNat    = struct();
    actReg    = struct();
    actReg5   = struct();
    lens6_val = NaN;
    lens7_val = NaN;
else
    [actNat, actReg, actReg5] = compute_actuarial_ledgers(yr, upfrontB, netObegalB, welfareFlowB, prof_tag, Opts);
    lens6_val = actNat.bkFisc2(audit_idx);
    lens7_val = actNat.bkGdp2(audit_idx);
end
ce_mult_surr = 2.84;
[reg_dir_5x1, reg_tot_5x1, dc_overlay] = compute_5reg_and_dc_surrogate_diag( ...
    P1, P0, reg_dir_4x1 * ce_mult_surr, reg_tot_4x1 * ce_mult_surr, yr, GDP_B, prof_tag, Opts);

% LTFM Net Migration (+/- %) Diagnostic:
isFiProf     = strcmpi(prof_tag, 'Finland_2025') || strncmpi(prof_tag, 'FI_', 3);
ltfmBaseK    = get_opt(Opts, 'LTFM_Net_Mig_Base_k', 30.5 + 0.7 * double(isFiProf));
mobPoolK     = 420.0 - 30.0 * double(isFiProf);
emigOutCap   = get_opt(Opts, 'Emig_Outflow_Rate_Cap', 0.040);
dEmigRawNat  = P1.Emig_Nat - P0.Emig_Nat;
dEmigNat     = double(dEmigRawNat <= 0.0) .* dEmigRawNat + double(dEmigRawNat > 0.0) .* (emigOutCap * tanh(dEmigRawNat / emigOutCap));
u07Eff       = u_by_code(uVec, Cat, 7) * 0.5915;
netMigDeltaK = -mobPoolK * dEmigNat + 1.20 * u07Eff;
netMigPctLtfm= 100.0 * (netMigDeltaK / ltfmBaseK);

L = struct( ...
    'u_vec_32',                  uVec, ...
    'u_vec_26',                  uVec, ...
    'Years',                     yr, ...
    'Params_State',              P1, ...
    'Claimed_4Yr_BNZD',          sumW, ...
    'Lens1_OBEGAL4Yr_BNZD',      obegal4Yr, ...
    'Lens2_PV80_BNZD',           pv80, ...
    'Lens4_PV25_BNZD',           pv25, ...
    'PV25_BNZD',                 pv25, ...
    'Lens5_SRTP_BNZD',           pvSrtp, ...
    'Lens6_ActFisc_BNZD',        lens6_val, ...
    'Lens7_WideGDP_BNZD',        lens7_val, ...
    'Debt_2065_PctGDP',          debtShock(end), ...
    'Debt_Shock_Path',           debtShock, ...
    'Net_OBEGAL_Path_B',         netObegalB, ...
    'Welfare_Flow_Path_B',       welfareFlowB, ...
    'Cum_PV25_Path_B',           cumPV25B, ...
    'Net_Mig_Delta_k',           netMigDeltaK, ...
    'Net_Mig_Pct_vs_LTFM',       netMigPctLtfm, ...
    'Direct_OLG_CE_Pct',         ce_dir_2065 * ce_mult_surr, ...
    'Direct_Reg_CE_4x1',         reg_dir_4x1 * ce_mult_surr, ...
    'Macro_Debt_Closure_CE_Pct', ce_mac_2065 * ce_mult_surr, ...
    'Implied_SS_CE_Pct',         ce_raw_2065 * ce_mult_surr, ...
    'Implied_Reg_CE_4x1',        reg_tot_4x1 * ce_mult_surr, ...
    'Direct_Reg_CE_5x1',         reg_dir_5x1, ...
    'Implied_Reg_CE_5x1',        reg_tot_5x1, ...
    'Regions_4',                 {{'Rural', 'Small', 'Large', 'Auckland'}}, ...
    'Regions_5',                 {{'Rural_North', 'Rural_South', 'Small', 'Large', 'Auckland'}}, ...
    'DC_Overlay',                dc_overlay, ...
    'Actuarial_Nat',             actNat, ...
    'Actuarial_Reg',             actReg, ...
    'Actuarial_Reg_5',           actReg5);
end

function ce = eval_doc3_surf(D, T, chi_debt)
dEx = max(0.0, D - 42.0);
tEx = max(0.0, T - 22.0);
ce  = -0.045 * dEx - chi_debt * (dEx .^ 2) - 0.920 * (T - 22.0) - 0.038 * (tEx .^ 2);
end

function reg_ce = compute_regional_ce_proxy(P1, P0, ce_nat_raw)
pop_w   = [0.160; 0.240; 0.259; 0.341];
d_ln_w  = (P1.w_ge_vec - P0.w_ge_vec) ./ P0.w_ge_vec;
d_Q     = P1.Q_k_vec - P0.Q_base;
d_ebar  = P1.ebar_k_vec - P0.ebar_k_vec;
d_G     = (P1.G_ECE_1_eff - P0.G_ECE_1_eff) + (P1.G_ECE_2_eff - P0.G_ECE_2_eff);
tilt    = 2.4 * d_ln_w - 0.38 * d_Q - 4.2 * d_ebar + 2.8 * d_G;
tilt_0  = tilt - sum(tilt .* pop_w);
reg_ce  = ce_nat_raw + tilt_0;
end

%% ========================================================================
%  STRICTLY COMMUTATIVE 32-COMMITMENT OPERATOR COMPOSER (C01..C90)
%  ========================================================================
function P = compose_bundle_32(uVecIn, isReanchor, Cat, Opts)
s_core13  = get_opt(Opts, 'Core13Scale',   0.5915);
nu_kaiako = get_opt(Opts, 'Nu_Kaiako',     0.350);
alp_zh_w  = get_opt(Opts, 'Alpha_Zh_Wage', 0.450);
scale_dt  = 0.6;
Jr        = 16;
J_max     = 24;

eff = uVecIn .* (Cat.IsCore13 * s_core13 + (~Cat.IsCore13));
eC  = @(cn) u_by_code(eff, Cat, cn);

debtAdd = 0; tauLAdd = 0; tauKAdd = 0; lamAdd = 0;
vAbrSkillAdd = 0; upsHAdd = 0; cohAdd = 0; rsprAdd = 0; ndcAdd = 0; epsEAdd = 0;
sjMult = 1; G1Mult = 1; G2Mult = 1; gbarMult = 1; ygMult = 1; mentMult = 1; alpIMult = 1;
dhcMult = 1; hospMult = 1; morbidAdd = 0; adolMult = 1;

muRatesAdd = zeros(4,1); QMult = ones(4,1); wMult = ones(4,1);
ebarMult = ones(4,1); ebarAdd = zeros(4,1); pubsecHaz = zeros(4,1);
zflMult = ones(4,1); zfhMult = ones(4,1); zhRegMult = ones(4,1); vAbrRegAdd = zeros(4,1);

if ~isReanchor
    % Catalog-driven baseline skilled & metro migration elasticity vector product (zero magic numbers):
    GP = Cat.Gate_Params;
    CI = Cat.Channel_Impacts;
    non_comp     = ~((Cat.CodeNum >= 71) & (Cat.CodeNum <= 90));
    not_c29      = (Cat.CodeNum ~= 29);
    vAbrSkillAdd = vAbrSkillAdd - sum(eff(non_comp) .* Cat.SkillEmig(non_comp));
    vAbrRegAdd   = vAbrRegAdd   - sum(eff(non_comp & not_c29) .* Cat.MetroEmig(non_comp & not_c29)) * ...
                   [GP.Metro_Emig_Wt_Rural; GP.Metro_Emig_Wt_Small; GP.Metro_Emig_Wt_Large; GP.Metro_Emig_Wt_Primate];

    % Table-driven evaluation over commitment_channel_impacts.csv (Is_Surrogate scope)
    u06 = eC(6);  u11 = eC(11); u33 = eC(33); u51 = eC(51);
    u71 = eC(71); u72 = eC(72); u73 = eC(73); u74 = eC(74);
    u75 = eC(75); u76 = eC(76); u77 = eC(77); u78 = eC(78);

    max_src = max([94; Cat.CodeNum(:); CI.Source_Code(:)]);
    src_94  = zeros(max_src, 1);
    for idx_c = 1:numel(Cat.CodeNum)
        cn_i = Cat.CodeNum(idx_c);
        if cn_i >= 1 && (cn_i <= 90 || cn_i >= 101)
            src_94(cn_i) = eff(idx_c);
        end
    end
    st1 = 0.5 * (max(0.0, u71) + max(0.0, u72));
    st2 = 0.5 * (max(0.0, u73) + max(0.0, u74));
    src_94(91) = max(0.0, u71) * max(0.0, u72);
    src_94(92) = max(0.0, u73) * max(0.0, u74) * (1.0 + GP.W2_C75_Boost_Coeff * max(0.0, u75));
    src_94(93) = st1 * st2 * max(0.0, u76);
    src_94(94) = st1 * max(0.0, u76) * 0.5 * (max(0.0, u77) + max(0.0, u78));

    cleanExergy = max(0.0, 0.5 * max(0.0, u11) + 0.5 * max(0.0, u51));
    c06Persist  = 1.0 - double(u06 > 0) * GP.C06_C73_TaxPersist_Offset * min(1.0, max(0.0, u73));
    enableNdc51 = double(logical(get_opt(Opts, 'Enable_NDC', false)));
    kuia_mult   = get_opt(Opts, 'Eps_Kuia_Scale', 1.0);
    w1_scale    = get_opt(Opts, 'Daruich_W1_Scale', 1.0);
    def_tax_g   = 1.0;
    if u33 > 0
        def_tax_g = (u33 * 0.0175 - GP.C33_CleanExergy_Tax_Offset * cleanExergy) / (u33 * 0.0175);
    end

    gate_13 = [ ...
        1.0; ...                                                                   %  1: none
        c06Persist; ...                                                            %  2: c06_persist
        GP.C06_SunkDebt_BaseShare + (1.0 - GP.C06_SunkDebt_BaseShare) * c06Persist;%  3: c06_debt
        0.5 * enableNdc51; ...                                                     %  4: ndc_pay (hybrid 0.5)
        0.5 * enableNdc51; ...                                                     %  5: ndc_def (hybrid 0.5)
        w1_scale; ...                                                              %  6: w1_scale
        1.0; ...                                                                   %  7: c75_retire
        1.0; ...                                                                   %  8: ss2_stat_gate
        1.0; ...                                                                   %  9: no_dyn_ss2
        kuia_mult; ...                                                             % 10: kuia_scale
        (0.0311 + GP.C78_GeoRetire_PAYE_Bonus * max(0.0, u75) * max(0.0, u76)) / 0.0311; ... % 11: c78_georet
        max(0.0, 1.0 - GP.C33_CleanExergy_FX_Shield * cleanExergy); ...            % 12: def_fx_pos
        def_tax_g];                                                                % 13: def_tax_pos

    sc_acc  = [zeros(1, 10), ones(1, 9), 0.0, 1.0, zeros(1, 6)];
    vec_acc = [zeros(1, 4); ones(3, 4); zeros(2, 4); ones(3, 4); zeros(1, 4); ones(2, 4); zeros(1, 4)];

    surr_rows = find(CI.Is_Surrogate);
    for k_r = 1:numel(surr_rows)
        r  = surr_rows(k_r);
        u  = src_94(CI.Source_Code(r));
        sb = CI.Sign_Code(r);
        if sb == 0
            if abs(u) == 0.0, continue; end
            act = u;
        elseif sb > 0
            if u <= 0.0, continue; end
            act = u;
        else
            if u >= 0.0, continue; end
            act = -u;
        end
        eff_act = act * gate_13(CI.Gate_ID(r));
        cid     = CI.Channel_ID(r);
        op      = CI.Op_Code(r);
        fl      = CI.Floor(r);
        c4      = CI.Coefs_4(r, :);

        if cid <= 27
            c0 = c4(1);
            if op == 1
                sc_acc(cid) = sc_acc(cid) + eff_act * c0;
            elseif op == 2
                fac = 1.0 + eff_act * c0;
                if isfinite(fl), fac = max(fl, fac); end
                sc_acc(cid) = sc_acc(cid) * fac;
            else
                fac = 1.0 + eff_act * c0;
                if isfinite(fl), fac = max(fl, fac); end
                sc_acc(cid) = sc_acc(cid) * (fac ^ scale_dt);
            end
        else
            vid = cid - 27;
            if op == 1
                vec_acc(vid, :) = vec_acc(vid, :) + eff_act * c4;
            else
                fac4 = 1.0 + eff_act * c4;
                if isfinite(fl), fac4 = max(fl, fac4); end
                vec_acc(vid, :) = vec_acc(vid, :) .* fac4;
            end
        end
    end

    debtAdd      = debtAdd      + sc_acc(1);
    tauLAdd      = tauLAdd      + sc_acc(2);
    tauKAdd      = tauKAdd      + sc_acc(3);
    lamAdd       = lamAdd       + sc_acc(4);
    vAbrSkillAdd = vAbrSkillAdd + sc_acc(5);
    upsHAdd      = upsHAdd      + sc_acc(6);
    cohAdd       = cohAdd       + sc_acc(7);
    rsprAdd      = rsprAdd      + sc_acc(8);
    ndcAdd       = ndcAdd       + sc_acc(9);
    epsEAdd      = epsEAdd      + sc_acc(10);
    sjMult       = sjMult       * sc_acc(11);
    G1Mult       = G1Mult       * sc_acc(12);
    G2Mult       = G2Mult       * sc_acc(13);
    gbarMult     = gbarMult     * sc_acc(14);
    ygMult       = ygMult       * sc_acc(15);
    mentMult     = mentMult     * sc_acc(16);
    alpIMult     = alpIMult     * sc_acc(17);
    dhcMult      = dhcMult      * sc_acc(18);
    hospMult     = hospMult     * sc_acc(19);
    morbidAdd    = morbidAdd    + sc_acc(20);
    adolMult     = adolMult     * sc_acc(21);

    muRatesAdd = muRatesAdd + vec_acc(1, :)';
    QMult      = QMult     .* vec_acc(2, :)';
    wMult      = wMult     .* vec_acc(3, :)';
    ebarMult   = ebarMult  .* vec_acc(4, :)';
    ebarAdd    = ebarAdd    + vec_acc(5, :)';
    pubsecHaz  = pubsecHaz  + vec_acc(6, :)';
    zflMult    = zflMult   .* vec_acc(7, :)';
    zfhMult    = zfhMult   .* vec_acc(8, :)';
    zhRegMult  = zhRegMult .* vec_acc(9, :)';
    vAbrRegAdd = vAbrRegAdd + vec_acc(10, :)';

    % Optional Tier-2 Closed-Loop 4-Ring Tomography Residual Coupling (zero effect unless Opts.Tomography_ResVFI supplied)
    if isfield(Opts, 'Tomography_ResVFI') && isstruct(Opts.Tomography_ResVFI)
        TR = Opts.Tomography_ResVFI;
        dhcMult      = dhcMult * mean(TR.Time_DeltaHC_Mult_4x1(:));
        G1Mult       = G1Mult   * mean(TR.Time_Whanau_Mult_4x1(:));
        adolMult     = adolMult * mean(TR.Time_Adol_Mult_4x1(:));
        ebarAdd      = ebarAdd + TR.Nature_Ebar_Add_4x1(:);
        muRatesAdd   = muRatesAdd + TR.Nature_Rates_Add_4x1(:);
        zhRegMult    = zhRegMult .* TR.Innov_Zh_Mult_4x1(:);
        vAbrSkillAdd = vAbrSkillAdd + TR.Innov_SkillEmig_Add;
    end

    % Optional Closed-Loop Satellite Spatial GE Feedback (0-ULP unless Opts.Satellite_GE_Feedback supplied)
    if isfield(Opts, 'Satellite_GE_Feedback') && isstruct(Opts.Satellite_GE_Feedback)
        SGF = Opts.Satellite_GE_Feedback;
        if isfield(SGF, 'Q_Mult_4x1') && ~isempty(SGF.Q_Mult_4x1)
            QMult = QMult .* SGF.Q_Mult_4x1(:);
        end
        if isfield(SGF, 'W_Earn_Mult_4x1') && ~isempty(SGF.W_Earn_Mult_4x1)
            wMult = wMult .* SGF.W_Earn_Mult_4x1(:);
        end
        if isfield(SGF, 'Ebar_Mult_4x1') && ~isempty(SGF.Ebar_Mult_4x1)
            ebarMult = ebarMult .* SGF.Ebar_Mult_4x1(:);
        end
        if isfield(SGF, 'Emig_Reg_Add_4x1') && ~isempty(SGF.Emig_Reg_Add_4x1)
            vAbrRegAdd = vAbrRegAdd + SGF.Emig_Reg_Add_4x1(:);
        end
        if isfield(SGF, 'Sov_Spread_Add') && ~isempty(SGF.Sov_Spread_Add)
            rsprAdd = rsprAdd + double(SGF.Sov_Spread_Add);
        end
    end
end

% Optional 2-Node HVDC & Datacenter Conditionality Wedge (phi_DC_N, phi_DC_S in [0, 1]^2):
% Inactive by default (0-ULP change when Couple_DC_Exergy is omitted/false and phi_DC_* not passed).
% When active, unbacked DC load ((1 - phi_DC)*DC_SS2) raises nodal subsistence energy burden (ebarAdd),
% crowds out S4B municipal/grid infrastructure (muRatesAdd), and widens external fossil/FX spread (rsprAdd),
% whereas phi_DC -> 1 developer PPA renewable firming + interruptibility relieves nodal scarcity and boosts z_h.
dc_cfg = resolve_surrogate_dc_config(Opts);
if dc_cfg.Active
    unb_N = (1.0 - dc_cfg.phi_DC_N) * dc_cfg.DC_SS2_N;
    unb_S = (1.0 - dc_cfg.phi_DC_S) * dc_cfg.DC_SS2_S;
    bck_N = dc_cfg.phi_DC_N * dc_cfg.DC_SS2_N;
    bck_S = dc_cfg.phi_DC_S * dc_cfg.DC_SS2_S;
    cong_hvdc = double(~dc_cfg.Unbinding_HVDC) * max(0.0, unb_N + 0.35 * bck_N - 0.45 * bck_S);

    % Map [North, South] nodal wedges onto 4 canonical regions [Rural, Small, Large, Auckland]
    % using r_n_split for Rural and l_n_share for Large:
    rn = dc_cfg.Rural_North_Split;
    ln = dc_cfg.Large_North_Share;
    w_node_N_4 = [rn; 1.0; ln; 1.0];
    w_node_S_4 = [1.0 - rn; 0.0; 1.0 - ln; 0.0];

    ebar_N  = 0.042 * unb_N + 0.028 * cong_hvdc - 0.008 * bck_N;
    ebar_S  = 0.036 * unb_S + 0.012 * cong_hvdc - 0.010 * bck_S;
    rates_N = 0.018 * unb_N + 0.014 * cong_hvdc - 0.003 * bck_N;
    rates_S = 0.015 * unb_S + 0.005 * cong_hvdc - 0.004 * bck_S;

    if ~isReanchor
        ebarAdd    = ebarAdd    + w_node_N_4 * ebar_N  + w_node_S_4 * ebar_S;
        muRatesAdd = muRatesAdd + w_node_N_4 * rates_N + w_node_S_4 * rates_S;
        rsprAdd    = rsprAdd    + 0.012 * (unb_N + unb_S) + 0.008 * cong_hvdc - 0.0025 * (bck_N + bck_S);
        zhRegMult  = zhRegMult .* (1.0 + w_node_N_4 * (0.14 * bck_N - 0.10 * unb_N) ...
                                       + w_node_S_4 * (0.16 * bck_S - 0.08 * unb_S));
    end
end

pop_w   = [0.160; 0.240; 0.259; 0.341];
QBase   = [1.03; 1.37; 2.00; 3.02];
wBase   = [0.85; 0.93; 1.05; 1.18];
eBase   = [0.048; 0.036; 0.022; 0.016];
zflBase = [0.70; 0.75; 0.83; 0.90];
zhRef   = [1.15; 1.28; 1.50; 1.75];
j_idx   = (0:(J_max - 2))';
sj_base = 0.995 + (0.695 - 0.995) * (j_idx / (J_max - 2));
is_ret  = (j_idx >= (Jr - 1));

P = struct();
P.Debt_to_GDP_Init        = 0.405 + debtAdd;
P.tau_l                   = max(0.05, 0.220 + tauLAdd);
P.tau_k                   = max(0.05, 0.250 + tauKAdd);
P.lambda_col              = max(1.10, 1.800 + lamAdd);
P.V_Abroad_SkillPrem_Shift= vAbrSkillAdd;
P.upsilon_h               = 0.0095 + upsHAdd;
P.mu_rates_wedge_vec      = max(-0.02, muRatesAdd);
P.Q_base                  = QBase;
P.Q_k_vec                 = QBase .* QMult;
P.w_k_vec                 = wBase .* wMult;
P.ebar_k_vec              = max(0.004, eBase .* ebarMult + ebarAdd);
P.sj                      = (~is_ret) .* sj_base + is_ret .* min(0.995, max(0.05, sj_base * sjMult));
P.G_ECE_1                 = 0.045 * G1Mult;
P.G_ECE_2                 = 0.065 * G2Mult;
P.gbar_ece                = 0.020 * gbarMult;
P.YouthGrant              = 0.030 * ygMult;
P.M_mentor                = 0.150 * mentMult;
P.nu_kaiako               = nu_kaiako;
P.alpha_I                 = 0.090 * alpIMult;
P.zf_low                  = zflBase .* zflMult;
P.zf_high                 = zhRef   .* zfhMult .* zhRegMult;
P.Exit2_Hosp_Mult         = hospMult;
P.Senescence_Morbid_Add   = max(-0.02, morbidAdd);
P.psi_unemp_adol          = 0.220 * adolMult;
P.V_Abroad_Reg_Shift      = vAbrRegAdd;
P.Cohesion_Shock_Pts      = cohAdd;
P.r_sov_spread            = max(-0.015, rsprAdd);
P.Offshore_NDC_Drain_BNZD = ndcAdd;
P.pubsec_hazard_shift     = pubsecHaz;

kDefl = (P.Q_base ./ P.Q_k_vec) .^ P.nu_kaiako;
if isReanchor
    P.w_ge_vec = P.w_k_vec;
else
    dLnZh  = (P.zf_high - zhRef) ./ zhRef;
    geCap  = -0.28 * (P.tau_k - 0.250) + 0.08 * (P.lambda_col - 1.800) - 1.20 * P.r_sov_spread;
    P.w_ge_vec = P.w_k_vec .* (1.0 + geCap + alp_zh_w * dLnZh);
end
P.G_ECE_1_eff = P.G_ECE_1 * kDefl;
P.G_ECE_2_eff = P.G_ECE_2 * kDefl;
P.delta_hc    = 1.0 - ((1.0 - min(0.45, 0.087 * dhcMult)) ^ scale_dt);

mig_scale = get_opt(Opts, 'Sigma_Mig_Scale', 1.0);
dStrug    = max(-0.205, -0.38 * (P.G_ECE_1_eff - 0.045) + 0.045 * (P.Q_k_vec - P.Q_base) + 0.15 * (P.tau_l - 0.220));
dEmig_raw = mig_scale * (0.32 * (P.V_Abroad_SkillPrem_Shift + P.V_Abroad_Reg_Shift) ...
          + 0.042 * (P.Q_k_vec - P.Q_base) - 0.45 * (P.YouthGrant - 0.030) ...
          + 0.35 * (P.tau_l - 0.220) + 0.18 * (P.tau_k - 0.250) - 0.06 * (P.zf_high - zhRef));
emig_reg  = max(0.005, [0.018; 0.091; 0.234; 0.070] + dEmig_raw);
dEmig     = emig_reg - [0.018; 0.091; 0.234; 0.070];
dChurn    = max(0.0, 0.65 * dEmig);
cw        = [0.75; 0.85; 2.10; 1.35];
coh_sc    = get_opt(Opts, 'Phi_Cohesion_Scale', 1.0);
StReg     = 100.0 - coh_sc * (125.0 * dStrug + 160.0 * dEmig + 85.0 * dChurn) + P.Cohesion_Shock_Pts * (cw / sum(cw .* pop_w));

P.Frac_Struggling    = sum(max(0.005, [0.198; 0.182; 0.156; 0.143] + dStrug) .* pop_w);
P.Emig_Nat           = sum(emig_reg .* pop_w);
P.Social_Cohesion_St = sum(StReg .* pop_w);
P.DC_Config          = dc_cfg;
end

function R = extract_raw_coefs(P1, P0, uVec, Cat)
pop_w  = [0.160; 0.240; 0.259; 0.341];
dTauL  = (P1.tau_l - P0.tau_l) * 100.0;
dTauK  = (P1.tau_k - P0.tau_k) * 100.0;
dHosp  = P1.Exit2_Hosp_Mult - P0.Exit2_Hosp_Mult;
dMorb  = P1.Senescence_Morbid_Add - P0.Senescence_Morbid_Add;
dDHC   = P1.delta_hc - P0.delta_hc;
dStrg  = P1.Frac_Struggling - P0.Frac_Struggling;
dEmig  = P1.Emig_Nat - P0.Emig_Nat;
dCoh   = P1.Social_Cohesion_St - P0.Social_Cohesion_St;
dQ     = sum((P1.Q_k_vec - P0.Q_k_vec) .* pop_w);
dLnW   = sum(((P1.w_ge_vec - P0.w_ge_vec) ./ P0.w_ge_vec) .* pop_w);
dEbar  = sum((P1.ebar_k_vec - P0.ebar_k_vec) .* pop_w);
dRates = sum((P1.mu_rates_wedge_vec - P0.mu_rates_wedge_vec) .* pop_w);
dGEff  = sum(((P1.G_ECE_1_eff - P0.G_ECE_1_eff) + (P1.G_ECE_2_eff - P0.G_ECE_2_eff)) .* pop_w);
dHaz   = sum(P1.pubsec_hazard_shift .* pop_w);
dAdol  = P1.psi_unemp_adol - P0.psi_unemp_adol;
dGbar  = P1.gbar_ece - P0.gbar_ece;
dMent  = P1.M_mentor - P0.M_mentor;
dAlpI  = P1.alpha_I - P0.alpha_I;
dYG    = P1.YouthGrant - P0.YouthGrant;
dSurv  = mean(P1.sj(16:23) - P0.sj(16:23));
dRspr  = P1.r_sov_spread - P0.r_sov_spread;
dNdc   = P1.Offshore_NDC_Drain_BNZD - P0.Offshore_NDC_Drain_BNZD;

R = struct( ...
    'dTauL',   dTauL, 'dTauK', dTauK, ...
    'hRaw',   -(0.85 * dHosp + 11.5 * dMorb + 20.0 * dDHC), ...
    'cRaw',   -(14.0 * dStrg + 6.5 * dEmig - 5.8 * dLnW - 16.0 * dGEff + 36.0 * dGbar - 3.5 * dMent - 15.0 * dAlpI - 24.0 * dYG), ...
    'sRaw',   -(135.0 * dEbar + 48.0 * dRates + 15.5 * dHaz + 4.8 * dAdol + 0.34 * dNdc + 55.0 * dRspr), ...
    'oRaw',    (22.0 * dSurv - 2.35 * dQ - 38.0 * dRates + 0.024 * dCoh), ...
    'uRetSoc', 0.5 * (u_by_code(uVec, Cat, 27) + u_by_code(uVec, Cat, 28)));
end

%% ========================================================================
%  VECTORIZED ACTUARIAL CONTINUATION & 2^m LANE SHAPLEY HELPERS
%  ========================================================================
function [actNat, actReg, actReg5] = compute_actuarial_ledgers(yr, upfrontB, netObegalB, welfareFlowB, prof_tag, Opts)
isGuinz = strcmpi(prof_tag, 'MetroSqueeze_GUiNZ') || strcmpi(prof_tag, 'NZ_GUiNZ2009');
savMult = 1.0 + 0.18 * double(isGuinz);
gdpMult = 1.0 + 0.10 * double(isGuinz);
if isGuinz
    wInv = [0.15, 0.23, 0.26, 0.36]; wSav = [0.16, 0.22, 0.26, 0.36]; wGdp = [0.13, 0.21, 0.27, 0.39];
else
    wInv = [0.18, 0.25, 0.25, 0.32]; wSav = [0.21, 0.26, 0.25, 0.28]; wGdp = [0.14, 0.22, 0.27, 0.37];
end
annInvNat = double(yr >= 2024) .* (-upfrontB);
annSavNat = double(yr >= 2024) .* (netObegalB - upfrontB) * savMult;
annGdpNat = double(yr >= 2024) .* welfareFlowB * gdpMult;

regNames = {'Rural', 'Small', 'Large', 'Auckland'};
psiBase  = [0.984, 0.984, 0.986, 0.987] * get_opt(Opts, 'Psi_Actuarial_Scale', 1.0);
alphaAtt = get_opt(Opts, 'Alpha_Haircut', 0.30);

nT    = numel(yr);
H     = 25;
s_row = 1:H;
i_col = (0:(nT - 1))';
pm    = min(1.0, i_col / 15.0);
pm(1) = 0.0;
K_idx = i_col + 1 + s_row;

actReg = struct();
flds   = {'cumInv','cumSav','cumFisc','cumGdp','bkSav2','bkSav8','bkFisc2','bkFisc8','bkGdp2','bkGdp8'};
actNat = struct();
for f = 1:numel(flds), actNat.(flds{f}) = zeros(nT, 1); end

for r = 1:4
    rn   = regNames{r};
    rInv = annInvNat * wInv(r);
    rSav = annSavNat * wSav(r);
    rGdp = annGdpNat * wGdp(r);
    rFis = rSav + 0.288 * rGdp;

    savExt = [rSav; repmat(rSav(end), 30, 1)];
    fisExt = [rFis; repmat(rFis(end), 30, 1)];
    gdpExt = [rGdp; repmat(rGdp(end), 30, 1)];

    psi_s = min(0.999, psiBase(r)) .^ s_row;
    W2    = (1.0 - alphaAtt) * (pm * (((1.015 / 1.020) .^ s_row) .* psi_s));
    W8    = (1.0 - alphaAtt) * (pm * (((1.015 / 1.080) .^ s_row) .* psi_s));

    AR = struct();
    AR.cumInv  = cumtrapz(rInv);
    AR.cumSav  = cumtrapz(rSav);
    AR.cumFisc = cumtrapz(rFis);
    AR.cumGdp  = cumtrapz(rGdp);
    AR.bkSav2  = AR.cumSav  + sum(W2 .* savExt(K_idx), 2);
    AR.bkSav8  = AR.cumSav  + sum(W8 .* savExt(K_idx), 2);
    AR.bkFisc2 = AR.cumFisc + sum(W2 .* fisExt(K_idx), 2);
    AR.bkFisc8 = AR.cumFisc + sum(W8 .* fisExt(K_idx), 2);
    AR.bkGdp2  = AR.cumGdp  + sum(W2 .* gdpExt(K_idx), 2);
    AR.bkGdp8  = AR.cumGdp  + sum(W8 .* gdpExt(K_idx), 2);

    actReg.(rn) = AR;
    for f = 1:numel(flds)
        actNat.(flds{f}) = actNat.(flds{f}) + AR.(flds{f});
    end
end
r_n_sh  = get_opt(Opts, 'Rural_North_Pop_Split', 0.625);
actReg5 = struct();
AR_RN   = struct();
AR_RS   = struct();
for f = 1:numel(flds)
    fn = flds{f};
    AR_RN.(fn) = r_n_sh       * actReg.Rural.(fn);
    AR_RS.(fn) = (1 - r_n_sh) * actReg.Rural.(fn);
end
actReg5.Rural_North = AR_RN;
actReg5.Rural_South = AR_RS;
actReg5.Small       = actReg.Small;
actReg5.Large       = actReg.Large;
actReg5.Auckland    = actReg.Auckland;
end

function [actLanes, silo4, shap4, totSilo] = compute_lane_shapley_pv25(uVec, P0, Cat, yr, Debt_B0, Tax_B0, GDP_B, Comp_Mat, d25, d80, dsrtp, ptag, aidx, Opts)
nC       = numel(uVec);
silo4    = zeros(4, 1);
shap4    = zeros(4, 1);
act_idx  = find(abs(uVec) > 1e-12);
for k = 1:numel(act_idx)
    ix = act_idx(k);
    ui = zeros(nC, 1); ui(ix) = uVec(ix);
    Li = eval_core_vector(ui, P0, Cat, yr, Debt_B0, Tax_B0, GDP_B, Comp_Mat, d25, d80, dsrtp, ptag, aidx, Opts);
    silo4(Cat.Lane(ix)) = silo4(Cat.Lane(ix)) + Li.PV25_BNZD;
end
totSilo  = sum(silo4);
actLanes = find(arrayfun(@(ln) any(abs(uVec(Cat.Lane == ln)) > 1e-12), (1:4)'));
mL       = numel(actLanes);
if mL == 0, return; end

nMasks = bitshift(1, mL);
vMask  = zeros(nMasks, 1);
for mask = 1:(nMasks - 1)
    uSub = zeros(nC, 1);
    for r = 1:mL
        if bitget(mask, r)
            m_ln = (Cat.Lane == actLanes(r));
            uSub(m_ln) = uVec(m_ln);
        end
    end
    Lm = eval_core_vector(uSub, P0, Cat, yr, Debt_B0, Tax_B0, GDP_B, Comp_Mat, d25, d80, dsrtp, ptag, aidx, Opts);
    vMask(mask + 1) = Lm.PV25_BNZD;
end

for r = 1:mL
    acc = 0.0;
    for mask = 0:(nMasks - 1)
        if bitget(mask, r) == 0
            sSz = sum(bitget(mask, 1:mL));
            wt  = factorial(sSz) * factorial(mL - sSz - 1) / factorial(mL);
            acc = acc + wt * (vMask(bitset(mask, r, 1) + 1) - vMask(mask + 1));
        end
    end
    shap4(actLanes(r)) = acc;
end
end

%% ========================================================================
%  CANONICAL 32-COMMITMENT CATALOG & FLEXIBLE INPUT NORMALIZER
%  ========================================================================
function Cat = get_canonical_32_catalog()
% Loads canonical commitment catalog, channel impacts, and gate scalars directly from CSVs (zero hardcoded matrices):
PC = Load_Commitment_Catalog('NZ_Dunedin1972');
T  = PC.Catalog_Table;
nC = numel(PC.Code_Nums);

orient_str = cellstr(T.Orientation_Convention(:));
ref_dir    = -ones(nC, 1);
ref_dir(strcmp(orient_str, 'tax_and_capital_relief')) = +1.0;

pt_str     = cellstr(PC.PassThrough_Regimes(:));
is_core13  = strcmp(pt_str, 'core13');

pair_scale = ones(nC, 1);
half_codes = [3, 11, 12, 21, 22, 25, 27, 28, 31, 32, 34, 51];
pair_scale(ismember(PC.Code_Nums, half_codes)) = 0.5;

clm_shk = double(T.Claimed_4Yr_BCurr(:));
if isfield(T, 'Claimed_Pos_4Yr_BCurr')
    clm_pos = double(T.Claimed_Pos_4Yr_BCurr(:));
else
    clm_pos = clm_shk;
end
% Only asymmetric-scale proposals (C12, C34) override Claimed on +Reform in the surrogate ledger;
% legacy core commitments retain symmetric Claimed scale for bit-for-bit historical parity:
asym_mask = ismember(PC.Code_Nums, [12, 34]) | (PC.Code_Nums >= 101);
clm_pos_surr = clm_shk;
clm_pos_surr(asym_mask) = clm_pos(asym_mask);

mir_shk = double(T.Fiscal_Mirage_Sign(:));
mir_pos = -mir_shk;
if isfield(T, 'Mirage_Pos_Sign')
    mp_csv = double(T.Mirage_Pos_Sign(:));
    mir_pos(asym_mask) = mp_csv(asym_mask);
end

tau_shk = double(T.Tau_Onset_Yrs(:));
tau_pos = tau_shk;
if isfield(T, 'Tau_Pos_Yrs')
    tp_csv = double(T.Tau_Pos_Yrs(:));
    tau_pos(asym_mask) = tp_csv(asym_mask);
end

Cat = struct();
Cat.CodeNum         = double(PC.Code_Nums(:));
Cat.Codes           = PC.Code_Tags(:);
Cat.Commitment_IDs  = PC.Commitment_IDs(:);
Cat.Bundles         = PC.Bundles;
Cat.Lane            = double(PC.Portfolio_Lanes(:));
Cat.Claimed         = clm_shk;
Cat.ClaimedPos      = clm_pos_surr;
Cat.MirageSign      = mir_shk;
Cat.MiragePosSign   = mir_pos;
Cat.Tau             = tau_shk;
Cat.TauPos          = tau_pos;
Cat.RefDir          = ref_dir;
Cat.PosOnly         = logical(PC.Is_Positive_Only(:));
Cat.IsCore13        = is_core13;
Cat.SkillEmig       = double(PC.Skill_Emig_Elast(:));
Cat.MetroEmig       = double(PC.Metro_Emig_Elast(:));
Cat.PairScale       = pair_scale;
Cat.ClaimedPosFull  = clm_pos;
if isfield(T, 'Mirage_Pos_Sign'), Cat.MiragePosFull = double(T.Mirage_Pos_Sign(:)); else, Cat.MiragePosFull = -mir_shk; end
if isfield(T, 'Tau_Pos_Yrs'),     Cat.TauPosFull    = double(T.Tau_Pos_Yrs(:));     else, Cat.TauPosFull    = tau_shk;  end
if isfield(T, 'Sustained_Share'), Cat.SustShare     = double(T.Sustained_Share(:)); else, Cat.SustShare     = 0.35 * ones(nC, 1); end
if isfield(T, 'Decay_Rate_Yr'),   Cat.DecayRate     = double(T.Decay_Rate_Yr(:));   else, Cat.DecayRate     = 0.14 * ones(nC, 1); end
if isfield(T, 'Hysteresis_Mult'), Cat.HystMult      = double(T.Hysteresis_Mult(:)); else, Cat.HystMult      = 1.10 * ones(nC, 1); end
if isfield(T, 'Mirage_Category'), Cat.MirageCat     = double(T.Mirage_Category(:)); else, Cat.MirageCat     = ones(nC, 1); end
Cat.Channel_Impacts = PC.Channel_Impacts;
Cat.Gate_Params     = PC.Gate_Params;
end

function u = map_legacy_26_to_32(v26, Cat)
% Maps legacy 26-row vector [old C01..C18, old C21..C28] onto 32 atomic commitments:
u = zeros(numel(Cat.CodeNum), 1);
leg_map = { ...
     1, [1];       2, [21, 22];  3, [2];      4, [23];     5, [24];     6, [3, 25]; ...
     7, [4];       8, [5];       9, [6];     10, [7];     11, [8];     12, [9]; ...
    13, [27, 28]; 14, [10];     15, [29];    16, [11, 51]; 17, [30];   18, [33]; ...
    19, [71];     20, [72];     21, [73];    22, [74];    23, [75];    24, [76]; ...
    25, [77];     26, [78]};
for k = 1:size(leg_map, 1)
    val = v26(leg_map{k, 1});
    cns = leg_map{k, 2};
    for cn = cns
        pos = find(Cat.CodeNum == cn, 1);
        if ~isempty(pos), u(pos) = val; end
    end
end
end

function u = normalize_u_input(u_in, Cat)
nC = numel(Cat.CodeNum);
u  = zeros(nC, 1);
if isnumeric(u_in)
    v = double(u_in(:));
    is_c_block = (Cat.CodeNum <= 90);
    if numel(v) == nC
        u = v;
    elseif numel(v) == nC - 1 && nC > 36
        u(1:(nC - 1)) = v;
    elseif numel(v) == 36
        u(is_c_block) = v;
    elseif numel(v) == 35
        keep35 = is_c_block & (Cat.CodeNum ~= 33);
        u(keep35) = v;
    elseif numel(v) == 34
        keep34 = is_c_block & ~ismember(Cat.CodeNum, [12, 34]);
        u(keep34) = v;
    elseif numel(v) == 33
        keep33 = is_c_block & ~ismember(Cat.CodeNum, [12, 33, 34]);
        u(keep33) = v;
    elseif numel(v) == 32
        keep32 = is_c_block & ~ismember(Cat.CodeNum, [12, 32, 33, 34]);
        u(keep32) = v;
    elseif numel(v) == 26
        u = map_legacy_26_to_32(v, Cat);
    elseif numel(v) == 18
        v26 = zeros(26, 1); v26(1:18) = v;
        u = map_legacy_26_to_32(v26, Cat);
    else
        error('Eval_Policy_Surrogate_Surface:InvalidVectorLength', ...
            'Expected length %d, 36, 35, 34, 33, 32, 26, or 18 numeric vector, got %d.', nC, numel(v));
    end
elseif isstruct(u_in)
    fns    = fieldnames(u_in);
    c2p    = Cat.CodeToPos;
    max_cn = numel(c2p);
    for k = 1:numel(fns)
        fn = fns{k};
        if any(strcmpi(fn, {'Label', 'Legacy_Alias', 'Reanchor_2023', 'Profile_Anchor', 'LTFM_Vintage', 'Shock_LTFM_Vintage'}))
            continue;
        end
        cn = Parse_Commitment_Code(fn);
        if cn >= 1 && cn <= max_cn && c2p(cn) > 0 && isnumeric(u_in.(fn)) && ~isempty(u_in.(fn))
            u(c2p(cn)) = double(u_in.(fn));
        end
    end
elseif ischar(u_in) || (isstring(u_in) && isscalar(u_in))
    raw_s = strtrim(char(u_in));
    if strcmpi(raw_s, 'KeyEnglish_2008_2017') || strcmpi(raw_s, 'era_key_english_2008_2017')
        raw_s = 'era_english_2013_2017';
    end
    s     = lower(raw_s);
    st    = zeros(nC, 1); % -1 = Shock, +1 = +Reform/SS1/SS2
    if strcmp(s, 'ss0') || strcmp(s, 'clear') || isempty(s), return; end
    if isfield(Cat, 'Bundles') && isstruct(Cat.Bundles)
        bfns = fieldnames(Cat.Bundles);
        for bi = 1:numel(bfns)
            bf = bfns{bi};
            B_i = Cat.Bundles.(bf);
            is_match = strcmpi(bf, raw_s) || (isstruct(B_i) && isfield(B_i, 'Legacy_Alias') && strcmpi(strtrim(char(B_i.Legacy_Alias)), raw_s));
            if is_match && strncmpi(bf, 'era_', 4)
                u = normalize_u_input(B_i, Cat);
                return;
            end
        end
    end
    f16_cns  = [1:11, 21:25, 27:29, 51];
    d15_cns  = [1:10, 21:25, 27:29];
    ret_cns  = [1:5, 9, 21:25, 27:28];
    c26_cns  = [1:11, 21:29, 31, 32, 51];
    ss1_cns  = 71:76;
    ss2_cns  = 71:78;
    toks = regexp(regexprep(s, '[\{\}\[\]\(\)]', ' '), '[,;\s]+', 'split');
    for t = 1:numel(toks)
        tok = strtrim(toks{t});
        if isempty(tok), continue; end
        hasPlus = (tok(1) == '+'); hasMinus = (tok(1) == '-');
        sgn = -1; if hasPlus, sgn = +1; end
        if hasPlus || hasMinus, tok = tok(2:end); end
        if any(strcmp(tok, {'full16', 'all'})),       st(ismember(Cat.CodeNum, f16_cns)) = sgn; continue; end
        if any(strcmp(tok, {'coalition_2026', 'full_2026'})), st(ismember(Cat.CodeNum, c26_cns)) = -1; continue; end
        if any(strcmp(tok, {'road_not_taken', 'inverted_2026'})), st(ismember(Cat.CodeNum, c26_cns)) = +1; continue; end
        if any(strcmp(tok, {'announced', 'announced_only'})), st(ismember(Cat.CodeNum, 1:11)) = sgn; continue; end
        if any(strcmp(tok, {'unannounced', 'unannounced_only'})), st(ismember(Cat.CodeNum, 21:29)) = sgn; continue; end
        if strcmp(tok, 'dom15'),                      st(ismember(Cat.CodeNum, d15_cns)) = sgn; continue; end
        if strcmp(tok, 'ret10'),                      st(ismember(Cat.CodeNum, ret_cns)) = sgn; continue; end
        if any(strcmp(tok, {'ss1', 'ss1_2023'})),     st(ismember(Cat.CodeNum, ss1_cns)) = +1; continue; end
        if any(strcmp(tok, {'ss2', 'ss2_2023', 'compact'})), st(ismember(Cat.CodeNum, ss2_cns)) = +1; continue; end
        if strcmp(tok, 'hole_ss1'),                   st(:) = 0; st(ismember(Cat.CodeNum, f16_cns)) = -1; st(ismember(Cat.CodeNum, ss1_cns)) = +1; continue; end
        if strcmp(tok, 'hole_ss2'),                   st(:) = 0; st(ismember(Cat.CodeNum, f16_cns)) = -1; st(ismember(Cat.CodeNum, ss2_cns)) = +1; continue; end
        if strcmp(tok, 'hole_2026_ss1'),              st(:) = 0; st(ismember(Cat.CodeNum, c26_cns)) = -1; st(ismember(Cat.CodeNum, ss1_cns)) = +1; continue; end
        if strcmp(tok, 'debtfirst'),                  st(ismember(Cat.CodeNum, [3, 9, 25, 78])) = -1; continue; end
        rm = regexp(tok, '^c?0*(\d+)(?:\.\.|-|:)c?0*(\d+)$', 'tokens', 'once');
        if ~isempty(rm)
            a = str2double(rm{1}); b = str2double(rm{2});
            for cn = min(a,b):max(a,b)
                p = find(Cat.CodeNum == cn, 1);
                if ~isempty(p)
                    if Cat.PosOnly(p) && ~hasMinus, st(p) = +1; else, st(p) = sgn; end
                end
            end
            continue;
        end
        pm_kea = regexp(tok, '^([keai])0*(\d{1,2})$', 'tokens', 'once');
        if ~isempty(pm_kea)
            cn_kea = Parse_Commitment_Code([upper(pm_kea{1}), sprintf('%02d', str2double(pm_kea{2}))]);
            p_kea  = find(Cat.CodeNum == cn_kea, 1);
            if ~isempty(p_kea)
                if Cat.PosOnly(p_kea) && ~hasMinus, st(p_kea) = +1; else, st(p_kea) = sgn; end
                continue;
            end
        end
        nm = regexp(tok, '^c?0*(\d+)$', 'tokens', 'once');
        if ~isempty(nm)
            cn = str2double(nm{1});
            p  = find(Cat.CodeNum == cn, 1);
            if ~isempty(p)
                if Cat.PosOnly(p) && ~hasMinus, st(p) = +1; else, st(p) = sgn; end
            end
        end
    end
    u = (-st) .* Cat.RefDir;
end
end

function Ctx = build_static_surrogate_ctx()
Cat    = get_canonical_32_catalog();
nC     = numel(Cat.CodeNum);
max_cn = max(90, max(Cat.CodeNum));
c2p    = zeros(max_cn, 1);
c2p(Cat.CodeNum) = (1:nC)';
Cat.CodeToPos    = c2p;
Cat.IsRefPos     = (Cat.RefDir == -1);
Cat.LaneIdx      = {find(Cat.Lane == 1), find(Cat.Lane == 2), find(Cat.Lane == 3), find(Cat.Lane == 4)};

yr      = (2023:2065)';
tp      = max(0.0, (yr - 2026.0) / (2065.0 - 2026.0));
debt_h  = [38.8; 41.2; 41.8; 41.3];
Debt_B0 = (yr <= 2026) .* debt_h(min(4, max(1, yr - 2022))) ...
        + (yr >  2026) .* (41.3 + 48.0 * tp + 110.7 * (tp .^ 2.35));
Tax_B0  = 22.0 + 6.2 * (max(0.0, (yr - 2026.0) / 60.0) .^ 1.20);
GDP_B   = 452.2 * (1.019 .^ (yr - 2026.0));

u_disc    = max(0.0, yr - 2024.0);
disc_25   = 1.025 .^ (-u_disc);
disc_80   = 1.080 .^ (-u_disc);
disc_srtp = double(yr <= 2024) ...
          + double(yr > 2024 & yr <= 2054) .* (1.020 .^ (-(yr - 2024.0))) ...
          + double(yr > 2054) .* ((1.020 ^ (-30.0)) * (1.015 .^ (-(yr - 2054.0))));

dt_mat   = yr - yr';
Comp_Mat = double(dt_mat >= 0) .* (1.0165 .^ max(0.0, dt_mat));
P0_def   = compose_bundle_32(zeros(nC, 1), true, Cat, struct());

Ctx = struct('Cat', Cat, 'nC', nC, 'yr', yr, 'Debt_B0', Debt_B0, 'Tax_B0', Tax_B0, ...
             'GDP_B', GDP_B, 'disc_25', disc_25, 'disc_80', disc_80, 'disc_srtp', disc_srtp, ...
             'Comp_Mat', Comp_Mat, 'P0_def', P0_def);
end

function val = u_by_code(vec, Cat, cn)
if cn >= 1 && cn <= numel(Cat.CodeToPos) && Cat.CodeToPos(cn) > 0
    val = vec(Cat.CodeToPos(cn));
else
    val = 0.0;
end
end

function v = get_opt(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn)), v = S.(fn); else, v = defv; end
end

function dc_cfg = resolve_surrogate_dc_config(Opts)
has_dc = isfield(Opts, 'Couple_DC_Exergy') || isfield(Opts, 'phi_DC_N') || isfield(Opts, 'phi_DC_S') ...
      || isfield(Opts, 'DC_Load_Sched_N')  || isfield(Opts, 'DC_Load_Sched_S') || isfield(Opts, 'HVDC_Cap_MW');
active = false;
if isfield(Opts, 'Couple_DC_Exergy') && ~isempty(Opts.Couple_DC_Exergy)
    active = logical(Opts.Couple_DC_Exergy);
elseif has_dc
    active = true;
end

is_fi = false;
if isfield(Opts, 'Profile_Tag') && ~isempty(Opts.Profile_Tag)
    pt = char(Opts.Profile_Tag);
    is_fi = strncmpi(pt, 'FI_', 3) || strncmpi(pt, 'Finland', 7);
end

def_sched_N = [0.014, 0.048, 0.082];
def_sched_S = [0.004, 0.018, 0.034];
def_rn      = 0.625;
def_ln      = 0.580;
if is_fi
    def_sched_N = [0.008, 0.026, 0.048];
    def_sched_S = [0.018, 0.056, 0.094];
    def_rn      = 0.480;
    def_ln      = 0.350;
end

sc_N = get_opt(Opts, 'DC_Load_Sched_N', def_sched_N);
sc_S = get_opt(Opts, 'DC_Load_Sched_S', def_sched_S);
if isscalar(sc_N), sc_N = [sc_N, sc_N, sc_N]; end
if isscalar(sc_S), sc_S = [sc_S, sc_S, sc_S]; end

unb_hvdc = false;
if isfield(Opts, 'HVDC_Cap_MW') && ~isempty(Opts.HVDC_Cap_MW) && isinf(double(Opts.HVDC_Cap_MW))
    unb_hvdc = true;
end
if max(abs([sc_N(:); sc_S(:)])) <= 1e-14 && unb_hvdc
    active = false;
end

dc_cfg = struct( ...
    'Active',            active, ...
    'phi_DC_N',          min(1.0, max(0.0, double(get_opt(Opts, 'phi_DC_N', 0.0)))), ...
    'phi_DC_S',          min(1.0, max(0.0, double(get_opt(Opts, 'phi_DC_S', 0.0)))), ...
    'DC_Load_Sched_N',   double(sc_N(:)'), ...
    'DC_Load_Sched_S',   double(sc_S(:)'), ...
    'DC_SS2_N',          double(sc_N(end)), ...
    'DC_SS2_S',          double(sc_S(end)), ...
    'Unbinding_HVDC',    unb_hvdc, ...
    'Rural_North_Split', double(get_opt(Opts, 'Rural_North_Pop_Split', def_rn)), ...
    'Large_North_Share', double(get_opt(Opts, 'Large_North_Energy_Share', def_ln)));
end

function [reg_dir_5, reg_tot_5, dc_ov] = compute_5reg_and_dc_surrogate_diag(P1, P0, reg_dir_4, reg_tot_4, yr, GDP_B, prof_tag, Opts)
[~] = P0; [~] = prof_tag; [~] = Opts;
dc  = P1.DC_Config;
rn  = dc.Rural_North_Split;

% Split Rural CE into [Rural_North, Rural_South] while preserving exact population-weighted rollup:
%   rn * CE_Rural_North + (1 - rn) * CE_Rural_South == CE_Rural_4 identically to 1e-15.
% Nodal differential reflects asymmetric North vs South unbacked grid-riding vs PPA firming conditionality:
if dc.Active
    unb_N   = (1.0 - dc.phi_DC_N) * dc.DC_SS2_N;
    unb_S   = (1.0 - dc.phi_DC_S) * dc.DC_SS2_S;
    bck_N   = dc.phi_DC_N * dc.DC_SS2_N;
    bck_S   = dc.phi_DC_S * dc.DC_SS2_S;
    cong_N  = double(~dc.Unbinding_HVDC) * max(0.0, unb_N - 0.35 * bck_S);
    ns_diff = 14.5 * ((bck_N - 1.35 * unb_N - 0.80 * cong_N) - (bck_S - 1.35 * unb_S));
    % Zero nodal split when North & South shares and conditionality are symmetric:
    if abs(dc.phi_DC_N - dc.phi_DC_S) < 1e-14 && abs(dc.DC_SS2_N - dc.DC_SS2_S) < 1e-14 && dc.Unbinding_HVDC
        ns_diff = 0.0;
    end
else
    ns_diff = 0.0;
end

d_rn =  (1.0 - rn) * ns_diff;
d_rs = -rn         * ns_diff;

reg_dir_5 = [reg_dir_4(1) + d_rn; reg_dir_4(1) + d_rs; reg_dir_4(2:4)];
reg_tot_5 = [reg_tot_4(1) + d_rn; reg_tot_4(1) + d_rs; reg_tot_4(2:4)];

% Surrogate Y_SNA vs Y_ExDC GDP enclave accounting trajectory (2023..2065):
t_pos   = max(0.0, yr - 2026.0);
w_mid   = 1.0 - exp(-t_pos / 9.0);
w_late  = (t_pos >= 18.0) .* (1.0 - exp(-max(0.0, t_pos - 18.0) / 14.0));
scN     = dc.DC_Load_Sched_N;
scS     = dc.DC_Load_Sched_S;
dc_sh_N = max(0.0, scN(1) + (scN(2) - scN(1)) * w_mid + (scN(3) - scN(2)) * w_late);
dc_sh_S = max(0.0, scS(1) + (scS(2) - scS(1)) * w_mid + (scS(3) - scS(2)) * w_late);

if max(abs([scN(:); scS(:)])) <= 1e-14
    dc_enclave_B = zeros(size(yr));
else
    % Hardware depreciation + imported GPU lease value booked in Y_SNA (~0.32 * grid-share * GDP_B),
    % with domestic value-add retention modestly higher when phi_DC > 0:
    enclave_mult = 0.32 * (1.0 - 0.15 * (0.5 * (dc.phi_DC_N + dc.phi_DC_S)));
    dc_enclave_B = enclave_mult * (dc_sh_N + dc_sh_S) .* GDP_B;
end
Y_ExDC_B = GDP_B - dc_enclave_B;
idx_2050 = find(yr == 2050, 1);
if isempty(idx_2050), idx_2050 = numel(yr); end

dc_ov = struct( ...
    'Active',               dc.Active, ...
    'phi_DC_N',             dc.phi_DC_N, ...
    'phi_DC_S',             dc.phi_DC_S, ...
    'Rural_North_Split',    rn, ...
    'Rural_NS_CE_Wedge_pp', ns_diff, ...
    'Y_SNA_Path_BNZD',      GDP_B, ...
    'Y_ExDC_Path_BNZD',     Y_ExDC_B, ...
    'DC_Enclave_Path_BNZD', dc_enclave_B, ...
    'Y_SNA_2050_BNZD',      GDP_B(idx_2050), ...
    'Y_ExDC_2050_BNZD',     Y_ExDC_B(idx_2050), ...
    'DC_Enclave_2050_BNZD', dc_enclave_B(idx_2050));
end
%% ========================================================================
%  OPT-IN OPTION B VIEW-C TOMOGRAPHIC LEDGER (MIRRORS HTML evalVectorLedger)
%  ========================================================================
function V = eval_viewc_optionb(uVec, P0, Cat, yr, Debt_B0, Tax_B0, GDP_B, disc_25, prof_tag, Opts)
yr      = yr(:);
T_len   = numel(yr);
nC      = numel(Cat.CodeNum);
harvYrs = double(get_opt(Opts, 'Harvest_Yrs', 20));
yHarv   = 2024.0 + harvYrs;
isFi    = strcmpi(prof_tag, 'Finland_2025') || strncmpi(prof_tag, 'FI_', 3);

qAct      = uVec .* Cat.RefDir;
effClm    = double(qAct >= 0) .* Cat.Claimed + double(qAct < 0) .* Cat.ClaimedPosFull;
effTau    = double(qAct >= 0) .* Cat.Tau     + double(qAct < 0) .* Cat.TauPosFull;
posC77    = find(Cat.CodeNum == 77, 1);
posC78    = find(Cat.CodeNum == 78, 1);
posC06    = find(Cat.CodeNum == 6,  1);
u77Pos    = min(1.0, max(0.0, u_by_code(uVec, Cat, 77)));
u78Pos    = min(1.0, max(0.0, u_by_code(uVec, Cat, 78)));
hasSS2Pos = (u77Pos > 0.0 || u78Pos > 0.0);

uShk    = uVec .* double(qAct > 0);
uPreSS2 = uVec;
if ~isempty(posC77) && uVec(posC77) > 0, uPreSS2(posC77) = 0.0; end
if ~isempty(posC78) && uVec(posC78) > 0, uPreSS2(posC78) = 0.0; end

wShk      = abs(uShk) .* Cat.Claimed;
wRef1     = abs(uPreSS2) .* double(uPreSS2 .* Cat.RefDir < 0) .* Cat.ClaimedPosFull;
shockWt   = sum(wShk);
baseRefWt = sum(wRef1);
tauShk    = 5.5; if shockWt   > 0, tauShk  = sum(wShk  .* Cat.Tau)        / shockWt;   end
tauRef1   = 9.5; if baseRefWt > 0, tauRef1 = sum(wRef1 .* Cat.TauPosFull) / baseRefWt; end

isRefPos = Cat.IsRefPos;
vNegAll  = Cat.PairScale .* (isRefPos .* max(0.0, -uVec)    + (~isRefPos) .* max(0.0,  uVec));
vPos1    = Cat.PairScale .* (isRefPos .* max(0.0,  uPreSS2) + (~isRefPos) .* max(0.0, -uPreSS2));
vPosAll  = Cat.PairScale .* (isRefPos .* max(0.0,  uVec)    + (~isRefPos) .* max(0.0, -uVec));
lsNeg = zeros(4, 1); lsPos1 = zeros(4, 1); lsPosAll = zeros(4, 1);
for ln = 1:4
    idxL = Cat.LaneIdx{ln};
    lsNeg(ln)    = sum(vNegAll(idxL));
    lsPos1(ln)   = sum(vPos1(idxL));
    lsPosAll(ln) = sum(vPosAll(idxL));
end
pairNeg  = lsNeg(1)*lsNeg(2) + lsNeg(1)*lsNeg(3) + lsNeg(2)*lsNeg(3) + 0.65 * sum(lsNeg(1:3)) * lsNeg(4);
pairPos1 = lsPos1(1)*lsPos1(2) + lsPos1(1)*lsPos1(3) + lsPos1(2)*lsPos1(3) + 0.65 * sum(lsPos1(1:3)) * lsPos1(4);
pairPosA = lsPosAll(1)*lsPosAll(2) + lsPosAll(1)*lsPosAll(3) + lsPosAll(2)*lsPosAll(3) + 0.65 * sum(lsPosAll(1:3)) * lsPosAll(4);

cgNeg    = min(0.32, 0.016 * pairNeg  + 0.14 * max(0.0, -u_by_code(uVec, Cat, 24))    * max(0.0, -u_by_code(uVec, Cat, 5)));
cgPos1   = min(0.36, 0.018 * pairPos1 + 0.14 * max(0.0,  u_by_code(uPreSS2, Cat, 24)) * max(0.0,  u_by_code(uPreSS2, Cat, 5)));
cgPosAll = min(0.36, 0.018 * pairPosA + 0.14 * max(0.0,  u_by_code(uVec, Cat, 24))    * max(0.0,  u_by_code(uVec, Cat, 5)));
mShk     = 1.0 + cgNeg;
mRef1    = 1.0 + cgPos1;
mRefSS2  = 1.0 + cgPosAll;

zeroC = struct('dTauL', 0, 'dTauK', 0, 'hRaw', 0, 'cRaw', 0, 'sRaw', 0, 'oRaw', 0, 'uRetSoc', 0);
P1    = compose_bundle_32(uVec, false, Cat, Opts);
RAll  = extract_raw_coefs(P1, P0, uVec, Cat);
if hasSS2Pos
    PPre = compose_bundle_32(uPreSS2, false, Cat, Opts);
    RPre = extract_raw_coefs(PPre, P0, uPreSS2, Cat);
    RSS2 = diff_raw_coefs_local(RAll, RPre);
else
    RPre = RAll;
    RSS2 = zeroC;
end
if shockWt > 0 && baseRefWt > 0
    RShk  = extract_raw_coefs(compose_bundle_32(uShk, false, Cat, Opts), P0, uShk, Cat);
    RRef1 = diff_raw_coefs_local(RPre, RShk);
elseif shockWt > 0
    RShk  = RPre;
    RRef1 = zeroC;
else
    RShk  = zeroC;
    RRef1 = RPre;
end

NZ_T21_B0 = [42.0, 42.3776, 43.0316, 43.8571, 44.8184, 45.8951, 47.0738, 48.3447, 49.7001, 51.1342, ...
             52.6418, 54.219, 55.8621, 57.5681, 59.3341, 61.158, 63.0373, 64.9704, 66.9552, 68.9904, ...
             71.0744, 73.2058, 75.3833, 77.6059, 79.8724, 82.1818, 84.5332, 86.9256, 89.3583, 91.8303, ...
             94.3411, 96.8897, 99.4757, 102.0983, 104.7569, 107.4509, 110.1797, 112.9429, 115.74, ...
             118.5703, 121.4335, 124.3291, 127.2566]';
FI_T21_B0 = [84.5, 84.9316, 85.5776, 86.3404, 87.1905, 88.112, 89.0948, 90.1317, 91.2172, 92.3471, ...
             93.518, 94.727, 95.9718, 97.2502, 98.5605, 99.9011, 101.2707, 102.6679, 104.0917, 105.541, ...
             107.015, 108.5127, 110.0335, 111.5765, 113.1411, 114.7268, 116.3329, 117.9589, 119.6043, ...
             121.2686, 122.9514, 124.6522, 126.3706, 128.1064, 129.859, 131.6283, 133.4137, 135.2152, ...
             137.0322, 138.8647, 140.7122, 142.5746, 144.4516]';
if isFi
    profDebtB0 = FI_T21_B0;
    gdpBaseB   = 452.2 * (1.0112 .^ (yr - 2026.0));
else
    profDebtB0 = (yr <= 2026) .* Debt_B0(:) + (yr > 2026) .* NZ_T21_B0;
    gdpBaseB   = GDP_B(:);
end

chi_debt     = get_opt(Opts, 'Chi_Debt_Quad', 0.00032);
profCeSurfB0 = eval_doc3_surf(profDebtB0, Tax_B0(:), chi_debt);

rRealBase  = 0.0235 - 0.0060 * double(isFi);
rRealSlope = 0.0080 - 0.0028 * double(isFi);
rRealGamma = 1.36   - 0.08   * double(isFi);
rRealMaxEx = 0.0520 - 0.0040 * double(isFi);
dThresh    = 38.0   + 32.0   * double(isFi);
polSpread  = 0.00025 * (shockWt - 0.65 * baseRefWt);
evalSovR   = @(dPct, exSp) min(0.082, max(0.006, rRealBase ...
    + (rRealMaxEx * (rRealSlope * (max(0.0, dPct - dThresh) / 45.0) .^ rRealGamma)) ...
      ./ (rRealMaxEx + (rRealSlope * (max(0.0, dPct - dThresh) / 45.0) .^ rRealGamma)) ...
    + max(-0.012, min(0.025, exSp))));

sDirAll       = -uVec .* Cat.RefDir;
netRetImpulse = sum(sDirAll .* (Cat.SkillEmig + 0.5 * Cat.MetroEmig));
ring4Scale    = 1.0 + double(isFi) * ((27.8339 / 29.9611) - 1.0);
dirPrimKeep   = 0.520000;
tauNetBuoy    = 0.124238 + double(isFi) * (0.036758 - 0.124238);
ss2StabRec    = 0.420117 + double(isFi) * (0.451523 - 0.420117);
u73Act        = min(1.0, max(0.0, u_by_code(uVec, Cat, 73)));
geoRet        = max(0.0, u_by_code(uVec, Cat, 75)) * max(0.0, u_by_code(uVec, Cat, 76));

% Vectorized Phase-1 upfront cash & pre-SS2 GDP growth matrix across [T x nC]
scGdp         = GDP_B(:) / 452.2;
scGdpOptB     = gdpBaseB / 452.2;
profGdpRatio  = scGdpOptB ./ max(1e-9, scGdp);
wRamp4Yr      = exp(-max(0.0, yr - 2027.5) / 4.5);
activeMask    = double(yr >= 2024);

signedMir     = double(qAct >= 0) .* (qAct .* Cat.MirageSign) + double(qAct < 0) .* ((-qAct) .* Cat.MiragePosFull);
excludeSS2    = ((Cat.CodeNum == 77) | (Cat.CodeNum == 78)) & (uVec > 0);
kernMat       = (wRamp4Yr + (1.0 - wRamp4Yr) .* Cat.SustShare(:)') .* scGdp;     % [T x nC]
termMat       = kernMat .* (signedMir .* (effClm / 4.0))';
termMat(:, excludeSS2) = 0.0;
if ~isempty(posC06) && qAct(posC06) > 0 && u73Act > 0
    c06Mask = (yr >= 2027);
    closeR  = min(1.0, max(0.0, yr - 2026.0) / 2.0);
    termMat(c06Mask, posC06) = termMat(c06Mask, posC06) .* (1.0 - 0.92 * u73Act * closeR(c06Mask));
end
upVec = activeMask .* sum(termMat, 2);
upVec(yr == 2024 | yr == 2025) = upVec(yr == 2024 | yr == 2025) - 0.35 * max(0.0, -u_by_code(uVec, Cat, 23));
if geoRet > 0
    gMask = (yr >= 2036);
    upVec(gMask) = upVec(gMask) + 0.85 * 0.42 * geoRet * (1.0 ./ (1.0 + exp(-(yr(gMask) - 2040.0) / 2.5))) .* scGdp(gMask);
end

onShkVec  = activeMask .* (1.0 - exp(-max(0.0, yr - 2024.0) / tauShk));
onRef1Vec = activeMask .* (1.0 - exp(-max(0.0, yr - 2024.0) / tauRef1));
hTail1    = (mShk * RShk.hRaw * onShkVec + mRef1 * RRef1.hRaw * onRef1Vec) .* scGdp;
cTail1    = (mShk * RShk.cRaw * onShkVec + mRef1 * RRef1.cRaw * onRef1Vec) .* scGdp;
sTail1    = (mShk * RShk.sRaw * onShkVec + mRef1 * RRef1.sRaw * onRef1Vec) .* scGdp;
oTail1    = (mShk * RShk.oRaw * onShkVec + mRef1 * RRef1.oRaw * onRef1Vec) .* scGdp;
preSS2Ob  = upVec + hTail1 + cTail1 + sTail1;

% Vectorized pre-SS2 endogenous GDP growth gYPre(t)
tauY      = max(5.5, Cat.Tau * 1.35);
gMat      = (1.0 - exp(-max(0.0, yr - 2023.5) ./ tauY(:)')) .^ 1.68;            % [T x nC]
isSS1P    = (Cat.CodeNum >= 71) & (Cat.CodeNum <= 76);
prodBeta  = zeros(nC, 1);
for i = 1:nC
    cn = Cat.CodeNum(i);
    if isSS1P(i)
        if cn == 76, pb = 0.0148;
        elseif cn == 71 || cn == 72, pb = 0.0118;
        elseif cn == 73 || cn == 74, pb = 0.0092;
        else, pb = 0.0045;
        end
    else
        if cn == 33, pb = 0.0018;
        elseif Cat.MirageCat(i) == 1, pb = 0.0042;
        elseif Cat.MirageCat(i) == 3, pb = 0.0022;
        else, pb = 0.0009;
        end
    end
    prodBeta(i) = 0.80 * pb;
end
clmOptB   = double(sDirAll > 0) .* Cat.ClaimedPosFull + double(sDirAll <= 0) .* Cat.Claimed;
contribM  = gMat .* (sDirAll .* clmOptB .* prodBeta)';
contribM(:, (Cat.CodeNum == 77) | (Cat.CodeNum == 78)) = 0.0;
posMask   = double(sDirAll >= 0)';
negMask   = double(sDirAll <  0)';
ln1Cap    = sum(contribM .* posMask .* double(Cat.Lane == 1)', 2);
ln2Cap    = sum(contribM .* posMask .* double(Cat.Lane == 2)', 2);
ln3Cap    = sum(contribM .* posMask .* (double(Cat.Lane == 3)' + 0.5 * double(Cat.Lane == 4)'), 2);
shkDrag   = sum(contribM .* negMask, 2);
posSum    = ln1Cap + ln2Cap + ln3Cap;
posGeo    = ((ln1Cap > 0) & (ln2Cap > 0) & (ln3Cap > 0)) .* ((max(0.0, ln1Cap .* ln2Cap .* ln3Cap)) .^ (1.0/3.0));
cohSyn    = 1.0 + 0.35 * ((posSum > 1e-9) .* (3.0 * posGeo ./ max(1e-9, posSum)));
migBoost  = 0.16 * netRetImpulse * ((1.0 - exp(-max(0.0, yr - 2023.5) / 13.5)) .^ 1.60);
gYPre     = activeMask .* ring4Scale .* (posSum .* cohSyn + 1.05 * shkDrag + migBoost);

grossPosRet  = preSS2Ob - upVec;
prePrimRaw   = (grossPosRet > 0.0) .* (upVec + dirPrimKeep * grossPosRet) + (grossPosRet <= 0.0) .* preSS2Ob;
prePrimAdj   = prePrimRaw .* profGdpRatio;
preMacroTax  = activeMask .* (tauNetBuoy * gYPre .* gdpBaseB);
preTotPrim   = prePrimAdj + preMacroTax;

% Recursive sovereign budget constraint (debt_t depends on debt_{t-1})
debtBaseB    = (profDebtB0 / 100.0) .* gdpBaseB;
debtActB     = zeros(T_len, 1);
debtServ0B   = zeros(T_len, 1);
debtServ1B   = zeros(T_len, 1);
debtFixedPct = zeros(T_len, 1);
debtEndoPct  = zeros(T_len, 1);
gdpActB      = zeros(T_len, 1);
gdpDeltaPct  = zeros(T_len, 1);
netObegalB   = zeros(T_len, 1);
fiscFlowPct  = zeros(T_len, 1);
debtCommit   = zeros(T_len, 1);
welfareFlowB = zeros(T_len, 1);

twoKeyGuarded = (u77Pos > 0.0);
for t = 1:T_len
    y = yr(t);
    dDebtPrev = 0.0;
    if t > 1, dDebtPrev = debtEndoPct(t - 1) - profDebtB0(t - 1); end

    gStatSS2 = 0.0; onSS2 = 0.0;
    if hasSS2Pos && y >= yHarv
        gStatSS2 = min(1.0, (y - yHarv + 1.0) / 2.0);
        onSS2    = 1.0 - exp(-(y - yHarv + 0.5) / 5.5);
    end

    sinkFrac      = min(1.0, max(0.0, -dDebtPrev / 25.0));
    fullHSS2      = dirPrimKeep * mRefSS2 * RSS2.hRaw * onSS2 * scGdpOptB(t);
    fullCSS2      = dirPrimKeep * mRefSS2 * RSS2.cRaw * onSS2 * scGdpOptB(t);
    fullSSS2      = dirPrimKeep * mRefSS2 * RSS2.sRaw * onSS2 * scGdpOptB(t);
    fullOSS2      = mRefSS2 * RSS2.oRaw * onSS2 * scGdp(t);
    rawOut77      = 1.25 * u77Pos * gStatSS2 * scGdpOptB(t);
    rawOut78      = (4.85 - 0.55 * geoRet) * u78Pos * gStatSS2 * scGdpOptB(t);
    rawGrossSS2   = rawOut77 + rawOut78;
    fullNetReq    = max(0.0, rawGrossSS2 - (fullHSS2 + fullCSS2 + fullSSS2));
    holeUnclosed  = (t > 1 && y >= yHarv && shockWt > 0.0 && debtEndoPct(t - 1) >= profDebtB0(t - 1));
    availSurp     = (~holeUnclosed) * max(0.0, preTotPrim(t));

    if ~hasSS2Pos || gStatSS2 <= 0.0
        gateOpen = 0.0;
    elseif twoKeyGuarded
        if fullNetReq > 1e-6, gateOpen = min(1.0, (0.50 * availSurp) / fullNetReq);
        else, gateOpen = double(availSurp > 1e-6);
        end
    else
        gateOpen = 1.0;
    end

    earnedSpread = u77Pos * gateOpen * gStatSS2 * 0.0060 * sinkFrac;
    gYSS2 = 0.0;
    if y >= yHarv && hasSS2Pos
        ss2Mat = 1.0 - exp(-(y - yHarv + 1.0) / 8.5);
        gYSS2  = ring4Scale * (0.032 * u77Pos * gateOpen * gStatSS2 * ss2Mat ...
               + (0.008 + 0.018 * double(twoKeyGuarded)) * u78Pos * gateOpen * gStatSS2 * ss2Mat);
    end
    gYTot          = max(-0.35, gYPre(t) + gYSS2);
    gdpDeltaPct(t) = 100.0 * gYTot;
    gdpActB(t)     = gdpBaseB(t) * (1.0 + gYTot);

    out77       = gateOpen * rawOut77;
    out78       = gateOpen * rawOut78;
    grossDraw   = out77 + out78;
    hSS2        = gateOpen * fullHSS2;
    cSS2        = gateOpen * fullCSS2;
    sSS2        = gateOpen * fullSSS2;
    oSS2        = gateOpen * fullOSS2;
    netSS2Req   = max(0.0, grossDraw - (hSS2 + cSS2 + sSS2));
    if twoKeyGuarded
        fundedSh = gateOpen;
        unfundDr = 0.0;
    else
        if netSS2Req > 1e-6, fundedSh = min(1.0, availSurp / netSS2Req); else, fundedSh = 1.0; end
        unfundDr = max(0.0, netSS2Req - availSurp);
    end
    unfundSpread = double(unfundDr > 0.0) * (0.0012 * (unfundDr / max(0.2, scGdpOptB(t))) + 0.00018 * max(0.0, dDebtPrev) * gStatSS2);
    sinkDivB     = 55.0 * earnedSpread * scGdp(t);
    unfundDragB  = 55.0 * unfundSpread * scGdp(t);

    macroTaxB    = double(y >= 2024) * (tauNetBuoy * (gdpActB(t) - gdpBaseB(t)));
    baseDirPrimB = double(y >= 2024) * (prePrimAdj(t) - grossDraw + hSS2 + cSS2 + sSS2);

    if t == 1 || y < 2024
        debtActB(t)   = debtBaseB(t);
        netObegalB(t) = 0.0;
    else
        pb0B       = debtServ0B(t - 1) - (debtBaseB(t) - debtBaseB(t - 1));
        intSavedB  = debtServ0B(t - 1) - debtServ1B(t - 1);
        intPart    = intSavedB; if shockWt <= 0.0, intPart = max(0.0, intSavedB); end
        totIncGain = (baseDirPrimB + netSS2Req) + macroTaxB + intPart;
        effStab    = ss2StabRec; if shockWt > 0.0, effStab = min(ss2StabRec, 0.38); end
        ss2StabDiv = 0.0;
        if twoKeyGuarded && u78Pos > 0.0 && gateOpen > 0.0 && y >= yHarv
            ss2StabDiv = max(0.0, effStab * max(0.0, totIncGain) - netSS2Req) * u78Pos * gateOpen * gStatSS2;
        end
        dPrimB        = (baseDirPrimB - ss2StabDiv) + macroTaxB;
        debtActB(t)   = debtActB(t - 1) + debtServ1B(t - 1) - (pb0B + dPrimB);
        netObegalB(t) = dPrimB + intSavedB;
    end

    debtFixedPct(t) = (debtActB(t) / max(1.0, gdpBaseB(t))) * 100.0;
    debtEndoPct(t)  = (debtActB(t) / max(1.0, gdpActB(t)))  * 100.0;

    polOnT        = double(y >= 2024) * (1.0 - exp(-max(0.0, y - 2024.0) / 4.5));
    r0T           = evalSovR(profDebtB0(t), 0.0);
    r1T           = evalSovR(max(0.0, debtEndoPct(t)), polSpread * polOnT - earnedSpread + unfundSpread);
    debtServ0B(t) = r0T * debtBaseB(t);
    debtServ1B(t) = r1T * max(0.0, debtActB(t));

    grossDrawSurf = gateOpen * (1.25 * u77Pos + (4.85 - 0.55 * geoRet) * u78Pos) * gStatSS2 * scGdp(t);
    fiscFlowPct(t) = -(double(y >= 2024) * (preSS2Ob(t) - grossDrawSurf ...
                     + gateOpen * mRefSS2 * (RSS2.hRaw + RSS2.cRaw + RSS2.sRaw) * onSS2 * scGdp(t)) / GDP_B(t)) * 100.0;
    accC = sum((1.0165 .^ ((t - 1):-1:0)') .* fiscFlowPct(1:t));
    debtCommit(t) = profDebtB0(t) + accC;

    clRamp    = 1.0 / (1.0 + exp(-(y - 2033.0) / 3.2));
    clRampSS2 = double(hasSS2Pos && y >= yHarv) / (1.0 + exp(-(y - (yHarv + 4.0)) / 2.5));
    dDebtC    = debtCommit(t) - profDebtB0(t);
    dTauLPre  = RPre.dTauL * (1.0 - 0.72 * clRamp);
    dTauLSS2  = (RSS2.dTauL * gateOpen) * gStatSS2 * (1.0 - 0.78 * (1.0 - (double(twoKeyGuarded) + double(~twoKeyGuarded)*fundedSh)) * clRampSS2);
    payeDiv   = double(baseRefWt > 0) * (0.035 * (1.0 - u78Pos * gateOpen * gStatSS2) * min(0.0, dDebtC) * clRamp);
    taxShk    = Tax_B0(t) + dTauLPre + dTauLSS2 + 0.060 * max(0.0, dDebtC) * clRamp + payeDiv;
    dCeSurf   = eval_doc3_surf(debtCommit(t), taxShk, chi_debt) - profCeSurfB0(t);
    macroSfB  = 0.28 * (dCeSurf / 100.0) * (0.58 * GDP_B(t));

    u13Tail   = (RShk.uRetSoc * onShkVec(t) + RRef1.uRetSoc * onRef1Vec(t)) * scGdp(t);
    dirPreB   = (-0.095 * RPre.dTauK) * double(y >= 2025) * scGdp(t) ...
              + 0.68 * u13Tail + 1.20 * hTail1(t) + 1.25 * cTail1(t) + 1.15 * sTail1(t) + oTail1(t);
    infraPrB  = 1.65 * (out77 / max(1e-9, profGdpRatio(t))) * onSS2 * (double(twoKeyGuarded) + double(~twoKeyGuarded) * (0.35 + 0.65 * fundedSh));
    ss2OlgB   = infraPrB + (1.20 * hSS2 + 1.25 * cSS2 + 1.15 * sSS2 - 0.85 * unfundDr) / max(1e-9, profGdpRatio(t)) ...
              + 1.15 * (sinkDivB - unfundDragB) + oSS2;
    welfareFlowB(t) = macroSfB + dirPreB + ss2OlgB;
end

cumPV25B   = cumtrapz(yr, disc_25(:) .* welfareFlowB);
cumObegalB = cumsum(netObegalB);
idx250     = find(debtEndoPct >= 250.0, 1);
breachYr   = NaN;
if ~isempty(idx250), breachYr = yr(idx250); end

V = struct( ...
    'Years',           yr, ...
    'Debt_B0',         profDebtB0, ...
    'Debt_FixedY0',    debtFixedPct, ...
    'Debt_Endo',       debtEndoPct, ...
    'GDP_Delta_Pct',   gdpDeltaPct, ...
    'Net_OBEGAL_B',    netObegalB, ...
    'Cum_OBEGAL_B',    cumObegalB, ...
    'Cum_PV25_B',      cumPV25B, ...
    'OBEGAL4Yr_BNZD',  sum(netObegalB(yr >= 2024 & yr <= 2027)), ...
    'PV25_BNZD',       cumPV25B(end), ...
    'Breach_250_Year', breachYr);
end

function D = diff_raw_coefs_local(A, B)
D = struct( ...
    'dTauL',   A.dTauL   - B.dTauL, ...
    'dTauK',   A.dTauK   - B.dTauK, ...
    'hRaw',    A.hRaw    - B.hRaw, ...
    'cRaw',    A.cRaw    - B.cRaw, ...
    'sRaw',    A.sRaw    - B.sRaw, ...
    'oRaw',    A.oRaw    - B.oRaw, ...
    'uRetSoc', A.uRetSoc - B.uRetSoc);
end

function [u_eff, Debt_B0, Tax_B0, GDP_B, Comp_Mat, Opts_Out] = resolve_surrogate_ltfm_vintage(uVecIn, yr, StaticCtx, Opts)
Opts_Out = Opts;
vid_raw  = '';
if isstruct(Opts) && isfield(Opts, 'LTFM_Vintage_ID') && ~isempty(Opts.LTFM_Vintage_ID)
    vid_raw = strtrim(char(Opts.LTFM_Vintage_ID));
end
if isempty(vid_raw) || strcmpi(vid_raw, 'LTFM_2025') || strcmpi(vid_raw, 'lock_2025')
    u_eff    = uVecIn;
    Debt_B0  = StaticCtx.Debt_B0;
    Tax_B0   = StaticCtx.Tax_B0;
    GDP_B    = StaticCtx.GDP_B;
    Comp_Mat = StaticCtx.Comp_Mat;
    return;
end

LtfmSpec = Load_LTFM_Vintages('NZ_Dunedin1972');
if ~isfield(LtfmSpec.Vintages, vid_raw)
    error('Eval_Policy_Surrogate_Surface:UnknownLTFMVintage', ...
        'Unknown LTFM_Vintage_ID "%s".', vid_raw);
end
V = LtfmSpec.Vintages.(vid_raw);
if V.Is_Canonical_2025
    u_eff    = uVecIn;
    Debt_B0  = StaticCtx.Debt_B0;
    Tax_B0   = StaticCtx.Tax_B0;
    GDP_B    = StaticCtx.GDP_B;
    Comp_Mat = StaticCtx.Comp_Mat;
    return;
end

% Subtract pre-vintage carryover commitments already baked into the vintage baseline:
u_baked = zeros(numel(uVecIn), 1);
n_copy  = min(numel(uVecIn), numel(V.u_Baked_Carryover));
u_baked(1:n_copy) = double(V.u_Baked_Carryover(1:n_copy));
u_eff = max(-1.0, min(1.0, uVecIn - u_baked));

% Build 43-year vintage Debt_B0, Tax_B0, GDP_B, and Compounding Matrix:
T_len   = numel(yr);
Debt_B0 = zeros(T_len, 1);
d_init  = double(V.Debt_Init_PctGDP);
d_yr3   = double(V.Debt_Yr3_PctGDP);
d_end   = double(V.Debt_Yr42_PctGDP);
d_pow   = double(V.Debt_Power);
y0      = yr(1);
y3      = y0 + 3.0;
y_end   = yr(end);
for t = 1:T_len
    yt = yr(t);
    if yt <= y3
        w3 = (yt - y0) / max(1.0, (y3 - y0));
        Debt_B0(t) = d_init + (d_yr3 - d_init) * w3;
    else
        tp = (yt - y3) / max(1.0, (y_end - y3));
        lin_slope = 0.30 * (d_end - d_yr3);
        Debt_B0(t) = d_yr3 + lin_slope * tp + (d_end - d_yr3 - lin_slope) * (tp ^ d_pow);
    end
end

t_span  = max(0.0, (yr - y3) / 60.0);
Tax_B0  = double(V.Tax_Init_PctGDP) + double(V.Tax_Drift_60Yr_Pp) * (t_span .^ double(V.Tax_Power));
GDP_B   = double(V.GDP_B0) * ((1.0 + double(V.Real_GDP_Growth_Yr)) .^ (yr - y3));

r_comp   = double(V.Compound_Rate_Yr);
Comp_Mat = zeros(T_len, T_len);
for r_i = 1:T_len
    for c_i = 1:r_i
        Comp_Mat(r_i, c_i) = (1.0 + r_comp) ^ (r_i - c_i);
    end
end
if isfield(V, 'LTFM_Net_Mig_Base_k') && ~isfield(Opts_Out, 'LTFM_Net_Mig_Base_k')
    Opts_Out.LTFM_Net_Mig_Base_k = double(V.LTFM_Net_Mig_Base_k);
end
end
