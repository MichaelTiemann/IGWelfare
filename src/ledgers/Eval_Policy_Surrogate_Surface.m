function S = Eval_Policy_Surrogate_Surface(u_in, Opts)
%% UNIFIED 26-COMMITMENT TWO-CHANNEL POLICY SURROGATE ENGINE (C01..C18, C21..C28)
% File: src/ledgers/Eval_Policy_Surrogate_Surface.m
% Bit-for-bit MATLAB / GNU Octave mirror of IGW_ENGINE in igwelfare_policy_mirage_explorer.html:
%   - Strictly commutative multiplicative/additive operator composition (zero order dependence)
%   - Two-Channel Shock/Reform residual decomposition: R(u_shk) + [R(u_shk + u_ref) - R(u_shk)]
%   - Statutory SS1 Fiscal Rebalance (C23 > 0 closes post-2026 unbacked C09 structural bleed)
%   - Returns all 7 Public-Finance & ACC Actuarial Lenses, 4-Region state shifts,
%     2^m Active-Lane Shapley attributions, and Implied Steady-State CE (%) for Wave D GE audits.
%
% Input `u_in` may be:
%   - [26 x 1] dense catalog vector ordered [C01..C18, C21..C28]
%   - [18 x 1] shock/reform vector [C01..C18] (auto-padded with zeros on C21..C28)
%   - struct with fields 'C01'..'C28' or expression string ('full16', 'ss2', 'hole_ss2', '+c21, +c22')

if nargin < 2 || isempty(Opts), Opts = struct(); end
prof_tag  = get_opt(Opts, 'Profile_Tag', 'Dunedin_22');
audit_idx = get_opt(Opts, 'Audit_Idx',   6); % 1-based index into 2023:2065 -> 6 = 2028 (Yr 5), 16 = 2038, 43 = 2065
do_shap   = get_opt(Opts, 'Compute_Lane_Shapley', false);

Cat  = get_canonical_26_catalog();
uVec = normalize_u_input(u_in, Cat);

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

P0 = compose_bundle_26(zeros(26, 1), true, Cat, Opts);
S  = eval_core_vector(uVec, P0, Cat, yr, Debt_B0, Tax_B0, GDP_B, Comp_Mat, disc_25, disc_80, disc_srtp, prof_tag, audit_idx, Opts);

if do_shap
    [S.Active_Lanes, S.Silo_By_Lane_PV25, S.Shapley_4Lane_PV25, S.Silo_Sum_PV25] = ...
        compute_lane_shapley_pv25(uVec, P0, Cat, yr, Debt_B0, Tax_B0, GDP_B, Comp_Mat, disc_25, disc_80, disc_srtp, prof_tag, audit_idx, Opts);
    S.Additionality_Wedge_PV25 = S.PV25_BNZD - S.Silo_Sum_PV25;
end
end

%% ========================================================================
%  CORE VECTORIZED TWO-CHANNEL EVALUATOR (ZERO TIME LOOPS)
%  ========================================================================
function L = eval_core_vector(uVec, P0, Cat, yr, Debt_B0, Tax_B0, GDP_B, Comp_Mat, disc_25, disc_80, disc_srtp, prof_tag, audit_idx, Opts)
qAct   = uVec .* Cat.RefDir; % >0 = 2024 Shock direction; <0 = +Reform / SS1 / SS2
wAct   = abs(uVec) .* Cat.Claimed;
sumW   = sum(wAct);

uShk     = uVec .* double(qAct > 0);
wShk     = abs(uShk) .* Cat.Claimed;
wRef     = abs(uVec) .* double(qAct < 0) .* Cat.Claimed;
shockWt  = sum(wShk);
reformWt = sum(wRef);

tauShk = 5.5; if shockWt  > 0, tauShk = sum(wShk .* Cat.Tau) / shockWt;  end
tauRef = 9.5; if reformWt > 0, tauRef = sum(wRef .* Cat.Tau) / reformWt; end

lsNeg = zeros(4, 1); lsPos = zeros(4, 1);
isRefPos = (Cat.RefDir == -1);
for ln = 1:4
    mL = (Cat.Lane == ln);
    lsNeg(ln) = sum(isRefPos(mL) .* max(0.0, -uVec(mL)) + (~isRefPos(mL)) .* max(0.0,  uVec(mL)));
    lsPos(ln) = sum(isRefPos(mL) .* max(0.0,  uVec(mL)) + (~isRefPos(mL)) .* max(0.0, -uVec(mL)));
end
pairNeg = lsNeg(1)*lsNeg(2) + lsNeg(1)*lsNeg(3) + lsNeg(2)*lsNeg(3) + 0.65 * sum(lsNeg(1:3)) * lsNeg(4);
pairPos = lsPos(1)*lsPos(2) + lsPos(1)*lsPos(3) + lsPos(2)*lsPos(3) + 0.65 * sum(lsPos(1:3)) * lsPos(4);

u05 = u_by_code(uVec, Cat, 5); u08 = u_by_code(uVec, Cat, 8);
cgNeg = min(0.32, 0.016 * pairNeg + 0.14 * max(0.0, -u05) * max(0.0, -u08));
cgPos = min(0.36, 0.018 * pairPos + 0.14 * max(0.0,  u05) * max(0.0,  u08));
mShk  = 1.0 + cgNeg;
mRef  = 1.0 + cgPos;

P1   = compose_bundle_26(uVec, false, Cat, Opts);
RAll = extract_raw_coefs(P1, P0, uVec, Cat);
RZero = struct('dTauL',0,'dTauK',0,'hRaw',0,'cRaw',0,'sRaw',0,'oRaw',0,'u13',0);

if shockWt > 0 && reformWt > 0
    PShk = compose_bundle_26(uShk, false, Cat, Opts);
    RShk = extract_raw_coefs(PShk, P0, uShk, Cat);
    RRem = struct('dTauL', RAll.dTauL - RShk.dTauL, 'dTauK', RAll.dTauK - RShk.dTauK, ...
                  'hRaw',  RAll.hRaw  - RShk.hRaw,  'cRaw',  RAll.cRaw  - RShk.cRaw, ...
                  'sRaw',  RAll.sRaw  - RShk.sRaw,  'oRaw',  RAll.oRaw  - RShk.oRaw, ...
                  'u13',   RAll.u13   - RShk.u13);
elseif shockWt > 0
    RShk = RAll; RRem = RZero;
else
    RShk = RZero; RRem = RAll;
end

scGdp = GDP_B / 452.2;
kMir  = double(yr >= 2024) .* exp(-max(0.0, yr - 2027.5) / 4.5);
kStr  = double(yr >= 2024) .* (0.48 + 0.52 * exp(-max(0.0, yr - 2028.0) / 10.0)) .* scGdp;

% Vectorized [43 x 26] Upfront Cash Kernel Matrix:
ms_row    = Cat.MirageSign(:)';                                    % [1 x 26]
K_43x26   = kMir * double(ms_row >= 0) + kStr * double(ms_row < 0);% [43 x 26]
amp_26x1  = qAct .* Cat.MirageSign .* (Cat.Claimed / 4.0);         % [26 x 1]

u23Act = min(1.0, max(0.0, u_by_code(uVec, Cat, 23)));
posC09 = find(Cat.CodeNum == 9, 1);
if qAct(posC09) > 0 && u23Act > 0
    closeRamp = double(yr >= 2027) .* min(1.0, max(0.0, (yr - 2026.0) / 2.0));
    K_43x26(:, posC09) = K_43x26(:, posC09) .* (1.0 - 0.92 * u23Act * closeRamp);
end

upfrontB = K_43x26 * amp_26x1 ...
         - 0.35 * max(0.0, -u_by_code(uVec, Cat, 4)) * double(yr == 2024 | yr == 2025);
geoRet   = max(0.0, u_by_code(uVec, Cat, 25)) * max(0.0, u_by_code(uVec, Cat, 26));
if geoRet > 0
    upfrontB = upfrontB + double(yr >= 2036) .* (0.85 * 0.42 * geoRet ./ (1.0 + exp(-(yr - 2040.0) / 2.5))) .* scGdp;
end

onShk = double(yr >= 2024) .* (1.0 - exp(-max(0.0, yr - 2024.0) / tauShk));
onRef = double(yr >= 2024) .* (1.0 - exp(-max(0.0, yr - 2024.0) / tauRef));

hTail = (mShk * RShk.hRaw * onShk + mRef * RRem.hRaw * onRef) .* scGdp;
cTail = (mShk * RShk.cRaw * onShk + mRef * RRem.cRaw * onRef) .* scGdp;
sTail = (mShk * RShk.sRaw * onShk + mRef * RRem.sRaw * onRef) .* scGdp;
oTail = (mShk * RShk.oRaw * onShk + mRef * RRem.oRaw * onRef) .* scGdp;
u13Tl = (RShk.u13 * onShk + RRem.u13 * onRef) .* scGdp;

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

% Implied Steady-State Consumption-Equivalent Welfare Delta (%) at 2065 Maturity:
% Household consumption base = 0.58 * GDP_B; literature-rationalized 4-region OLG pass-through
% aligns Clean SS2 with +15.80% / +17.65% CE (Daruich / Lee-Seshadri empirical range):
ce_dir_2065  = 100.0 * (dirOlgB(end)    / (0.58 * GDP_B(end)));
ce_mac_2065  = 100.0 * (macroSurfB(end) / (0.58 * GDP_B(end)));
ce_raw_2065  = ce_dir_2065 + ce_mac_2065;
reg_dir_4x1  = compute_regional_ce_proxy(P1, P0, ce_dir_2065);
reg_tot_4x1  = compute_regional_ce_proxy(P1, P0, ce_raw_2065);
[actNat, actReg] = compute_actuarial_ledgers(yr, upfrontB, netObegalB, welfareFlowB, prof_tag, Opts);
ce_mult_surr = 2.84;

L = struct( ...
    'u_vec_26',                  uVec, ...
    'Years',                     yr, ...
    'Params_State',              P1, ...
    'Claimed_4Yr_BNZD',          sumW, ...
    'Lens1_OBEGAL4Yr_BNZD',      obegal4Yr, ...
    'Lens2_PV80_BNZD',           pv80, ...
    'Lens4_PV25_BNZD',           pv25, ...
    'PV25_BNZD',                 pv25, ...
    'Lens5_SRTP_BNZD',           pvSrtp, ...
    'Lens6_ActFisc_BNZD',        actNat.bkFisc2(audit_idx), ...
    'Lens7_WideGDP_BNZD',        actNat.bkGdp2(audit_idx), ...
    'Debt_2065_PctGDP',          debtShock(end), ...
    'Debt_Shock_Path',           debtShock, ...
    'Net_OBEGAL_Path_B',         netObegalB, ...
    'Welfare_Flow_Path_B',       welfareFlowB, ...
    'Cum_PV25_Path_B',           cumPV25B, ...
    'Direct_OLG_CE_Pct',         ce_dir_2065 * ce_mult_surr, ...
    'Direct_Reg_CE_4x1',         reg_dir_4x1 * ce_mult_surr, ...
    'Macro_Debt_Closure_CE_Pct', ce_mac_2065 * ce_mult_surr, ...
    'Implied_SS_CE_Pct',         ce_raw_2065 * ce_mult_surr, ...
    'Implied_Reg_CE_4x1',        reg_tot_4x1 * ce_mult_surr, ...
    'Actuarial_Nat',             actNat, ...
    'Actuarial_Reg',             actReg);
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
%  STRICTLY COMMUTATIVE 26-COMMITMENT OPERATOR COMPOSER
%  ========================================================================
function P = compose_bundle_26(uVecIn, isReanchor, Cat, Opts)
s_core13  = get_opt(Opts, 'Core13Scale',   0.5915);
nu_kaiako = get_opt(Opts, 'Nu_Kaiako',     0.350);
alp_zh_w  = get_opt(Opts, 'Alpha_Zh_Wage', 0.450);
scale_dt  = 0.6;
Jr        = 16;
J_max     = 24;

eff = uVecIn .* (double(Cat.CodeNum <= 13) * s_core13 + double(Cat.CodeNum > 13));
eC  = @(cn) u_by_code(eff, Cat, cn);

debtAdd = 0; tauLAdd = 0; tauKAdd = 0; lamAdd = 0;
vAbrSkillAdd = 0; upsHAdd = 0; cohAdd = 0; rsprAdd = 0; ndcAdd = 0; epsEAdd = 0;
sjMult = 1; G1Mult = 1; G2Mult = 1; gbarMult = 1; ygMult = 1; mentMult = 1; alpIMult = 1;
dhcMult = 1; hospMult = 1; morbidAdd = 0; adolMult = 1;

muRatesAdd = zeros(4,1); QMult = ones(4,1); wMult = ones(4,1);
ebarMult = ones(4,1); ebarAdd = zeros(4,1); pubsecHaz = zeros(4,1);
zflMult = ones(4,1); zfhMult = ones(4,1); zhRegMult = ones(4,1); vAbrRegAdd = zeros(4,1);

if ~isReanchor
    u01 = eC(1);
    if abs(u01) > 0
        upsHAdd = upsHAdd + u01 * 0.0035;
        QMult   = QMult .* max(0.50, 1.0 - u01 * [0.025; 0.035; 0.052; 0.068]);
        debtAdd = debtAdd - u01 * 0.007;
    end
    u02 = eC(2);
    if abs(u02) > 0
        zflMult      = zflMult .* max(0.50, 1.0 - u02 * [0.020; 0.025; 0.035; 0.045]);
        zfhMult      = zfhMult .* max(0.50, 1.0 + u02 * [0.015; 0.025; 0.075; 0.068]);
        vAbrSkillAdd = vAbrSkillAdd - u02 * 0.085;
    end
    u03 = eC(3);
    if abs(u03) > 0
        adolMult  = adolMult * max(0.40, 1.0 - u03 * 0.15);
        pubsecHaz = pubsecHaz + (-u03) * [0.004; 0.008; 0.028; 0.015];
    end
    u04 = eC(4);
    if abs(u04) > 0
        debtAdd  = debtAdd - min(0.0, u04) * 0.0035;
        ebarMult = ebarMult .* max(0.50, 1.0 - u04 * [0.065; 0.055; 0.040; 0.015]);
        wMult    = wMult    .* max(0.50, 1.0 + u04 * [0.011; 0.009; 0.008; 0.002]);
    end
    u05 = eC(5);
    if abs(u05) > 0
        dhcMult  = dhcMult  * max(0.60, 1.0 - u05 * 0.085);
        hospMult = hospMult * max(0.50, 1.0 - u05 * 0.140);
        ebarAdd  = ebarAdd  + (-u05) * [0.0012; 0.0010; 0.0018; 0.0008];
    end
    u06 = eC(6);
    if abs(u06) > 0
        G1Mult   = G1Mult   * max(0.25, 1.0 + u06 * 0.220);
        G2Mult   = G2Mult   * max(0.25, 1.0 + u06 * 0.160);
        gbarMult = gbarMult * max(0.20, 1.0 - u06 * 0.200);
        mentMult = mentMult * max(0.20, 1.0 + u06 * 0.250);
        wMult    = wMult   .* max(0.50, 1.0 + u06 * [0.006; 0.010; 0.012; 0.008]);
    end
    u07 = eC(7);
    if abs(u07) > 0
        ygMult   = ygMult   * max(0.15, 1.0 + u07 * 0.350);
        alpIMult = alpIMult * max(0.30, 1.0 + u07 * 0.075);
    end
    u08 = eC(8);
    if abs(u08) > 0
        hospMult  = hospMult * max(0.50, 1.0 - u08 * 0.045);
        morbidAdd = morbidAdd - u08 * 0.008;
        sjMult    = sjMult * (max(0.50, 1.0 + u08 * 0.008) ^ scale_dt);
    end
    u09 = eC(9); u23 = eC(23);
    if abs(u09) > 0
        c09Persist = 1.0 - double(u09 > 0) * 0.85 * min(1.0, max(0.0, u23));
        tauLAdd    = tauLAdd - u09 * 0.012 * c09Persist;
        debtAdd    = debtAdd + u09 * 0.024 * (0.45 + 0.55 * c09Persist);
    end
    u10 = eC(10);
    if abs(u10) > 0
        lamAdd     = lamAdd + u10 * 0.045;
        QMult      = QMult .* max(0.50, 1.0 + u10 * [0.012; 0.010; 0.008; 0.018]);
        zfhMult(3) = zfhMult(3) * max(0.50, 1.0 + u10 * 0.012);
        zfhMult(4) = zfhMult(4) * max(0.50, 1.0 + u10 * 0.018);
    end
    u11 = eC(11);
    if abs(u11) > 0
        tauKAdd = tauKAdd - u11 * 0.022;
        debtAdd = debtAdd + u11 * 0.011;
    end
    u12 = eC(12);
    if abs(u12) > 0
        G1Mult       = G1Mult * max(0.30, 1.0 + u12 * 0.065);
        G2Mult       = G2Mult * max(0.30, 1.0 + u12 * 0.080);
        vAbrSkillAdd = vAbrSkillAdd - u12 * 0.025;
    end
    u13 = eC(13);
    if abs(u13) > 0
        ygMult   = ygMult   * max(0.20, 1.0 + u13 * 0.150);
        gbarMult = gbarMult * max(0.20, 1.0 - u13 * 0.085);
    end
    u14 = eC(14);
    if abs(u14) > 0
        muRatesAdd = muRatesAdd - u14 * [0.0022; 0.0030; 0.0042; 0.0026];
    end
    u15 = eC(15);
    if u15 < 0
        q  = -u15; rw = [0.75; 0.85; 2.10; 1.35];
        debtAdd    = debtAdd - q * 0.0004;
        G2Mult     = G2Mult  * max(0.30, 1.0 - q * 0.038);
        zhRegMult  = zhRegMult  .* max(0.60, 1.0 - q * 0.011 * rw);
        vAbrRegAdd = vAbrRegAdd + q * 0.018 * rw;
        cohAdd     = cohAdd - q * 4.80;
    elseif u15 > 0
        debtAdd    = debtAdd + u15 * 0.00077;
        G2Mult     = G2Mult  * (1.0 + u15 * 0.075);
        zhRegMult  = zhRegMult  .* (1.0 + u15 * 0.020 * [0.85; 0.95; 1.25; 1.28]);
        vAbrRegAdd = vAbrRegAdd - u15 * 0.032 * [0.80; 0.90; 1.30; 1.25];
        cohAdd     = cohAdd + u15 * 8.50;
    end
    u16 = eC(16);
    cleanExergy = max(0.0, u16);
    enableNdc16 = double(logical(get_opt(Opts, 'Enable_NDC', false)));
    if u16 < 0
        q       = -u16;
        epsEAdd = epsEAdd - q * 0.120;
        ebarMult  = ebarMult  .* (1.0 + q * [0.065; 0.052; 0.030; 0.022]);
        zhRegMult = zhRegMult .* max(0.60, 1.0 - q * 0.5 * enableNdc16 * [0.034; 0.024; 0.008; 0.006]);
        ndcQ    = q * 0.5 * 1.45 * enableNdc16; rsprQ = q * 0.5 * 0.0022 * enableNdc16;
        debtAdd = debtAdd + q * 0.5 * 0.0185 * enableNdc16;
        ndcAdd  = ndcAdd  + ndcQ;
        rsprAdd = rsprAdd + rsprQ;
        tauLAdd = tauLAdd + 0.0025 * (ndcQ / 0.725) + 0.80 * rsprQ;
    elseif u16 > 0
        epsEAdd   = epsEAdd + u16 * 0.300;
        ebarMult  = ebarMult  .* max(0.45, 1.0 - u16 * [0.220; 0.190; 0.140; 0.110]);
        zhRegMult = zhRegMult .* (1.0 + u16 * [0.045; 0.030; 0.012; 0.008]);
        rsprAdd   = rsprAdd - u16 * 0.0015;
    end
    u17 = eC(17);
    if u17 < 0
        q = -u17;
        debtAdd    = debtAdd - q * 0.018;
        ebarMult   = ebarMult   .* (1.0 + q * [0.140; 0.125; 0.105; 0.095]);
        muRatesAdd = muRatesAdd + q * [0.0028; 0.0032; 0.0038; 0.0034];
        zhRegMult  = zhRegMult  .* max(0.65, 1.0 - q * [0.028; 0.026; 0.024; 0.022]);
        cohAdd     = cohAdd - q * 3.20;
    elseif u17 > 0
        ebarMult   = ebarMult   .* max(0.55, 1.0 - u17 * [0.085; 0.080; 0.070; 0.065]);
        muRatesAdd = muRatesAdd - u17 * [0.0018; 0.0020; 0.0024; 0.0020];
        zhRegMult  = zhRegMult  .* (1.0 + u17 * [0.022; 0.020; 0.018; 0.016]);
        cohAdd     = cohAdd + u17 * 2.40;
    end
    u18 = eC(18);
    if abs(u18) > 0
        netFx   = double(u18 > 0) * max(0.0, u18 * (1.0 - 0.65 * cleanExergy)) + double(u18 <= 0) * u18;
        debtAdd = debtAdd + netFx * 0.028;
        rsprAdd = rsprAdd + netFx * 0.0018;
        tauLAdd = tauLAdd + u18 * 0.0175 - double(u18 > 0) * 0.0040 * cleanExergy;
    end

    % Constructive SS1 & SS2 Pillars (C21..C28) + Explicit Topkis Wedges:
    u21 = eC(21); u22 = eC(22); u24 = eC(24); u25 = eC(25); u26 = eC(26); u27 = eC(27); u28 = eC(28);
    kuia_mult = get_opt(Opts, 'Eps_Kuia_Scale', 1.0);
    w1_scale  = get_opt(Opts, 'Daruich_W1_Scale', 1.0);

    if u21 > 0
        G1Mult   = G1Mult   * (1.0 + u21 * 0.720);
        gbarMult = gbarMult * max(0.25, 1.0 - u21 * 0.340);
        hospMult = hospMult * max(0.55, 1.0 - u21 * 0.115);
        cohAdd   = cohAdd   + u21 * 4.20;
    end
    if u22 > 0
        G2Mult   = G2Mult   * (1.0 + u22 * 0.420);
        mentMult = mentMult * (1.0 + u22 * 0.780);
        adolMult = adolMult * max(0.35, 1.0 - u22 * 0.250);
        cohAdd   = cohAdd   + u22 * 3.10;
    end
    w1Syn = w1_scale * max(0.0, u21) * max(0.0, u22);
    if w1Syn > 0
        G1Mult   = G1Mult   * (1.0 + w1Syn * 0.420);
        G2Mult   = G2Mult   * (1.0 + w1Syn * 0.350);
        mentMult = mentMult * (1.0 + w1Syn * 0.600);
        dhcMult  = dhcMult  * max(0.55, 1.0 - w1Syn * 0.135);
        hospMult = hospMult * max(0.50, 1.0 - w1Syn * 0.115);
        cohAdd   = cohAdd   + w1Syn * 5.40;
    end
    if u23 > 0
        QMult   = QMult .* max(0.60, 1.0 - u23 * [0.020; 0.045; 0.075; 0.105]);
        debtAdd = debtAdd - u23 * 0.012;
        cohAdd  = cohAdd  + u23 * 3.20;
    end
    if u24 > 0
        ygMult   = ygMult   * (1.0 + u24 * 0.550);
        alpIMult = alpIMult * (1.0 + u24 * 0.065);
    end
    if u25 > 0
        gbarMult = gbarMult * max(0.25, 1.0 - u25 * 0.120);
        adolMult = adolMult * max(0.40, 1.0 - u25 * 0.080);
        cohAdd   = cohAdd   + u25 * 2.20;
    end
    w2Syn = max(0.0, u23) * max(0.0, u24) * (1.0 + 0.25 * max(0.0, u25));
    if w2Syn > 0
        ygMult       = ygMult * (1.0 + w2Syn * 0.680);
        vAbrSkillAdd = vAbrSkillAdd - w2Syn * 0.075;
        cohAdd       = cohAdd + w2Syn * 4.80;
    end
    if u26 > 0
        tauKAdd   = tauKAdd - u26 * 0.038;
        lamAdd    = lamAdd  + u26 * 0.085;
        zhRegMult = zhRegMult .* (1.0 + u26 * [0.065; 0.068; 0.062; 0.058]);
        wMult     = wMult     .* (1.0 + u26 * [0.028; 0.026; 0.022; 0.020]);
    end
    st1   = 0.5 * (max(0.0, u21) + max(0.0, u22));
    st2   = 0.5 * (max(0.0, u23) + max(0.0, u24));
    w3Syn = st1 * st2 * max(0.0, u26);
    if w3Syn > 0
        zhRegMult    = zhRegMult .* (1.0 + w3Syn * [0.085; 0.082; 0.075; 0.072]);
        vAbrSkillAdd = vAbrSkillAdd - w3Syn * 0.110;
        cohAdd       = cohAdd + w3Syn * 5.50;
    end
    if u27 > 0
        debtAdd   = debtAdd - u27 * 0.028;
        rsprAdd   = rsprAdd - u27 * 0.0065;
        ebarMult  = ebarMult  .* max(0.55, 1.0 - u27 * [0.105; 0.095; 0.082; 0.072]);
        zhRegMult = zhRegMult .* (1.0 + u27 * [0.038; 0.038; 0.040; 0.042]);
    end
    if u28 > 0
        geoRetBonus = 0.0064 * max(0.0, u25) * max(0.0, u26);
        tauLAdd     = tauLAdd  - u28 * (0.0311 + geoRetBonus);
        G1Mult      = G1Mult   * (1.0 + u28 * 0.120 * kuia_mult);
        hospMult    = hospMult * max(0.55, 1.0 - u28 * 0.055 * kuia_mult);
        sjMult      = sjMult   * ((1.0 + u28 * 0.006 * kuia_mult) ^ scale_dt);
        cohAdd      = cohAdd   + u28 * 5.20 * kuia_mult;
    elseif u28 < 0
        q28      = -u28;
        debtAdd  = debtAdd  + q28 * 0.012;
        hospMult = hospMult * (1.0 + q28 * 0.185 * kuia_mult);
        adolMult = adolMult * (1.0 + q28 * 0.280 * kuia_mult);
        G1Mult   = G1Mult   * max(0.40, 1.0 - q28 * 0.200 * kuia_mult);
        cohAdd   = cohAdd   - q28 * 8.40 * kuia_mult;
    end
    w4Syn = st1 * max(0.0, u26) * 0.5 * (max(0.0, u27) + max(0.0, u28));
    if w4Syn > 0
        debtAdd   = debtAdd - w4Syn * 0.024;
        zhRegMult = zhRegMult .* (1.0 + w4Syn * [0.048; 0.048; 0.044; 0.042]);
        cohAdd    = cohAdd + w4Syn * 4.50;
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
dStrug = max(-0.205, -0.38 * (P.G_ECE_1_eff - 0.045) + 0.045 * (P.Q_k_vec - P.Q_base) + 0.15 * (P.tau_l - 0.220));
dEmig_raw = mig_scale * (0.32 * (P.V_Abroad_SkillPrem_Shift + P.V_Abroad_Reg_Shift) ...
       + 0.042 * (P.Q_k_vec - P.Q_base) - 0.45 * (P.YouthGrant - 0.030) ...
       + 0.35 * (P.tau_l - 0.220) + 0.18 * (P.tau_k - 0.250) - 0.06 * (P.zf_high - zhRef));
emig_reg = max(0.005, [0.018; 0.091; 0.234; 0.070] + dEmig_raw);
dEmig    = emig_reg - [0.018; 0.091; 0.234; 0.070];
dChurn = max(0.0, 0.65 * dEmig);
cw     = [0.75; 0.85; 2.10; 1.35];
coh_sc = get_opt(Opts, 'Phi_Cohesion_Scale', 1.0);
StReg  = 100.0 - coh_sc * (125.0 * dStrug + 160.0 * dEmig + 85.0 * dChurn) + P.Cohesion_Shock_Pts * (cw / sum(cw .* pop_w));

P.Frac_Struggling    = sum(max(0.005, [0.198; 0.182; 0.156; 0.143] + dStrug) .* pop_w);
P.Emig_Nat           = sum(emig_reg .* pop_w);
P.Social_Cohesion_St = sum(StReg .* pop_w);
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
    'dTauL', dTauL, 'dTauK', dTauK, ...
    'hRaw', -(0.85 * dHosp + 11.5 * dMorb + 20.0 * dDHC), ...
    'cRaw', -(14.0 * dStrg + 6.5 * dEmig - 5.8 * dLnW - 16.0 * dGEff + 36.0 * dGbar - 3.5 * dMent - 15.0 * dAlpI - 24.0 * dYG), ...
    'sRaw', -(135.0 * dEbar + 48.0 * dRates + 15.5 * dHaz + 4.8 * dAdol + 0.34 * dNdc + 55.0 * dRspr), ...
    'oRaw',  (22.0 * dSurv - 2.35 * dQ - 38.0 * dRates + 0.024 * dCoh), ...
    'u13',    u_by_code(uVec, Cat, 13));
end

%% ========================================================================
%  VECTORIZED ACTUARIAL CONTINUATION & 2^m LANE SHAPLEY HELPERS
%  ========================================================================
function [actNat, actReg] = compute_actuarial_ledgers(yr, upfrontB, netObegalB, welfareFlowB, prof_tag, Opts)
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
s_row = 1:H;                                            % [1 x 25]
i_col = (0:(nT - 1))';                                  % [43 x 1]
pm    = min(1.0, i_col / 15.0);                         % [43 x 1]
pm(1) = 0.0;
K_idx = i_col + 1 + s_row;                              % [43 x 25] indices into extended 73-yr series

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

    psi_s = min(0.999, psiBase(r)) .^ s_row;            % [1 x 25]
    W2    = (1.0 - alphaAtt) * (pm * (((1.015 / 1.020) .^ s_row) .* psi_s)); % [43 x 25]
    W8    = (1.0 - alphaAtt) * (pm * (((1.015 / 1.080) .^ s_row) .* psi_s)); % [43 x 25]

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
end

function [actLanes, silo4, shap4, totSilo] = compute_lane_shapley_pv25(uVec, P0, Cat, yr, Debt_B0, Tax_B0, GDP_B, Comp_Mat, d25, d80, dsrtp, ptag, aidx, Opts)
silo4    = zeros(4, 1);
shap4    = zeros(4, 1);
act_idx  = find(abs(uVec) > 1e-12);
for k = 1:numel(act_idx)
    ix = act_idx(k);
    ui = zeros(26, 1); ui(ix) = uVec(ix);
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
    uSub = zeros(26, 1);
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
%  CANONICAL 26-COMMITMENT CATALOG & FLEXIBLE INPUT NORMALIZER
%  ========================================================================
function Cat = get_canonical_26_catalog()
% [CodeNum, Lane, Claimed_4Yr_BNZD, MirageSign, Tau_Yrs, RefDir, PosOnly]
M = [ ...
     1, 2,  2.90, -1.00,  5.5, -1, 0; ...
     2, 3,  0.65, +1.00,  7.5, -1, 0; ...
     3, 3,  1.50, +1.00,  4.5, -1, 0; ...
     4, 3,  0.80, +0.35,  5.5, -1, 0; ...
     5, 1,  0.55, +1.00,  6.5, -1, 0; ...
     6, 1,  1.40, +1.00, 10.0, -1, 0; ...
     7, 1,  0.85, +1.00,  6.5, -1, 0; ...
     8, 1,  0.30, +1.00,  8.0, -1, 0; ...
     9, 4, 14.70, -1.00,  3.5, +1, 0; ...
    10, 3,  4.40, +0.08,  6.0, +1, 0; ...
    11, 3,  1.70, -1.00,  4.5, +1, 0; ...
    12, 1,  0.75, +1.00,  9.0, -1, 0; ...
    13, 2,  2.60, +1.00, 10.5, -1, 0; ...
    14, 2,  1.20, +0.80,  7.0, -1, 0; ...
    15, 2,  0.35, +1.00,  8.5, -1, 0; ...
    16, 3,  0.95, +0.45,  5.5, -1, 0; ...
    17, 2,  3.20, +1.00,  6.5, -1, 0; ...
    18, 4,  8.00, -1.00,  3.0, +1, 0; ...
    21, 1,  5.20, +1.00, 11.0, -1, 1; ...
    22, 1,  3.20, +1.00,  9.5, -1, 1; ...
    23, 2,  6.40, -0.58,  8.0, -1, 1; ...
    24, 2,  3.80, +0.85, 10.0, -1, 1; ...
    25, 2,  2.20, +0.75,  6.0, -1, 1; ...
    26, 3,  3.40, +0.35,  9.5, -1, 1; ...
    27, 4,  4.00, -0.10, 12.0, -1, 1; ...
    28, 4,  4.60, +0.15, 13.5, -1, 1];

Cat = struct();
Cat.CodeNum    = M(:, 1);
Cat.Codes      = arrayfun(@(n) sprintf('C%02d', n), M(:, 1), 'UniformOutput', false);
Cat.Lane       = M(:, 2);
Cat.Claimed    = M(:, 3);
Cat.MirageSign = M(:, 4);
Cat.Tau        = M(:, 5);
Cat.RefDir     = M(:, 6);
Cat.PosOnly    = logical(M(:, 7));
end

function u = normalize_u_input(u_in, Cat)
u = zeros(26, 1);
if isnumeric(u_in)
    v = double(u_in(:));
    if numel(v) == 26
        u = v;
    elseif numel(v) == 18
        u(1:18) = v;
    else
        error('Eval_Policy_Surrogate_Surface:InvalidVectorLength', 'Expected length 26 or 18 numeric vector, got %d.', numel(v));
    end
elseif isstruct(u_in)
    fns = fieldnames(u_in);
    for k = 1:numel(fns)
        m = regexp(fns{k}, '^C0*(\d+)', 'tokens', 'once');
        if ~isempty(m)
            pos = find(Cat.CodeNum == str2double(m{1}), 1);
            if ~isempty(pos), u(pos) = double(u_in.(fns{k})); end
        end
    end
elseif ischar(u_in) || (isstring(u_in) && isscalar(u_in))
    s = lower(strtrim(char(u_in)));
    st = zeros(26, 1); % -1 = Shock, +1 = +Reform/SS1/SS2
    if strcmp(s, 'ss0') || strcmp(s, 'clear') || isempty(s), return; end
    toks = regexp(regexprep(s, '[\{\}\[\]\(\)]', ' '), '[,;\s]+', 'split');
    for t = 1:numel(toks)
        tok = strtrim(toks{t});
        if isempty(tok), continue; end
        hasPlus = (tok(1) == '+'); hasMinus = (tok(1) == '-');
        sgn = -1; if hasPlus, sgn = +1; end
        if hasPlus || hasMinus, tok = tok(2:end); end
        if any(strcmp(tok, {'full16', 'all'})),       st(1:16) = sgn; continue; end
        if strcmp(tok, 'dom15'),                      st(1:15) = sgn; continue; end
        if strcmp(tok, 'ret10'),                      st([1:8, 12:13]) = sgn; continue; end
        if strcmp(tok, 'cuts12'),                     st([2:8, 12:16]) = sgn; continue; end
        if strcmp(tok, 'ss1'),                        st(19:24) = +1; continue; end
        if any(strcmp(tok, {'ss2', 'compact'})),      st(19:26) = +1; continue; end
        if strcmp(tok, 'hole_ss1'),                   st(:) = 0; st(1:16) = -1; st(19:24) = +1; continue; end
        if strcmp(tok, 'hole_ss2'),                   st(:) = 0; st(1:16) = -1; st(19:26) = +1; continue; end
        if strcmp(tok, 'debtfirst'),                  st([6, 12, 26]) = -1; continue; end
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

function val = u_by_code(vec, Cat, cn)
pos = find(Cat.CodeNum == cn, 1);
if isempty(pos), val = 0.0; else, val = vec(pos); end
end

function v = get_opt(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn)), v = S.(fn); else, v = defv; end
end