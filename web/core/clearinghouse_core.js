/* Layer 2 Pure Mathematical & Auction-Theoretic Core for the IGWelfare Clearinghouse Explorer.
 * Zero DOM calls (no document.* / window.*) and zero HTML/SVG string templates.
 */
(function(root) {
  "use strict";

  const ASM_META = [
    { code: "A1", name: "Early Potential & Teen Mentoring", short: "Gates 1–2 ECE + Tuakana" },
    { code: "A2", name: "Housing, Whānau & Super-64",       short: "Rent Cool, Grant E, Super-64" },
    { code: "A3", name: "Civic Mycelium & Joiner Passport", short: "Clubs, Arts, 1 NZD Leases" },
    { code: "A4", name: "Enterprise Tax Shift & z_h Jobs",  short: "LVT->Corp Cut & Food Hubs" },
    { code: "A5", name: "Sovereign Stewardship & 50/50",    short: "13-Wave Pacing & Infra/Debt" }
  ];

  const H_RAW = [
    [0.00, 2.40, 1.85, 3.10, 1.45],
    [2.40, 0.00, 1.10, 2.85, 1.30],
    [1.85, 1.10, 0.00, 0.95, 1.20],
    [3.10, 2.85, 0.95, 0.00, 2.15],
    [1.45, 1.30, 1.20, 2.15, 0.00]
  ];
  let RAW_SUM = 0.0;
  for (let i = 0; i < 5; i++) {
    for (let j = 0; j < 5; j++) RAW_SUM += H_RAW[i][j];
  }

  const C_CASH_YR3 = [-3.40, -2.90, -0.35, +1.85, +1.10];
  const C_HELP = [
    [0.00, 0.34, 0.22, 0.16, 0.28],
    [0.32, 0.00, 0.14, 0.42, 0.22],
    [0.20, 0.25, 0.00, 0.24, 0.18],
    [0.38, 0.28, 0.12, 0.00, 0.30],
    [0.35, 0.30, 0.22, 0.36, 0.00]
  ];
  const U_CRIT_2026 = [0.56, 0.52, 0.48, 0.55, 0.53];

  const SHOCK_MULT_THIN  = [1.15, 0.85, 0.90, 0.82, 0.65];
  const SHOCK_MULT_THICK = [1.35, 1.55, 1.25, 1.30, 1.05];
  const SHOCK_SHORT_LBL  = ["S1 Export", "S2 Oil/Exergy", "S3 Poaching", "S4 Lag/Hydro", "S5 Defence+Poly"];

  const CONTRACTS = [
    { id: "K01", from: 1, to: 0, title: "A2→A1 Kaiako Rent Relief",      amber: "Index Sector 4A retention parity on high-rent Q_k sub-manifold." },
    { id: "K02", from: 2, to: 0, title: "A3→A1 After-School Club Hubs",  amber: "Prioritize Joiner Passport capitation in high-deprivation wards." },
    { id: "K03", from: 4, to: 0, title: "A5→A1 Anti-Stop-Go Shield",     amber: "Ring-fence Gate 1/2 multi-term CBAx appropriation from cash cuts." },
    { id: "K04", from: 0, to: 1, title: "A1→A2 Mentored Age-20 Pool",    amber: "Hold Grant E on Early-Adopter mentored bridge (17.3% -> Waves 7-13)." },
    { id: "K05", from: 3, to: 1, title: "A4→A2 LVT Cooling & z_h Jobs",  amber: "Maintain 10-yr +0.15%/yr LVT ramp + provincial food-hub multipliers." },
    { id: "K06", from: 1, to: 4, title: "A2→A5 85% Geo-Transfer Retire", amber: "Step down T_k strictly as verified regional z_l->z_h wages clear." },
    { id: "K07", from: 1, to: 2, title: "A2→A3 Kuia & Whānau Free Time", amber: "Preserve Super-64/65 alloparental care buffer (avoid sandwich drag)." },
    { id: "K08", from: 0, to: 3, title: "A1→A4 65% Thriving Graduates",  amber: "Fast-track Tuakana-Teina technical & micro-enterprise cohorts." },
    { id: "K09", from: 1, to: 3, title: "A2→A4 Graduate Retention",      amber: "Pair LVR cooling with Grant E home/enterprise seed equity." },
    { id: "K10", from: 3, to: 2, title: "A4→A3 Peppercorn Lease Offset", amber: "Activate vacant-commercial LVT stewardship rebate for local clubs." },
    { id: "K11", from: 2, to: 4, title: "A3→A5 -1.4 Yr Breakeven Lift",  amber: "Scale low-overhead voucher capitation to compress CAMHS/truancy." },
    { id: "K12", from: 4, to: 3, title: "A5→A4 -60 bps Enterprise Credit", amber: "Tilt post-breakeven surplus split to 70/30 Sovereign Debt-Sinking." },
    { id: "K13", from: 3, to: 4, title: "A4→A5 Dual-Speed LVT/Estate",   amber: "Lock 1-to-1 enterprise tax rotation + CERF 14.5B/yr FX savings." },
    { id: "K14", from: 0, to: 4, title: "A1→A5 IDI Hardship Exit Audit", amber: "Require Sustain_Steps >= 2 IDI cohort audit before SS2 unlock." },
    { id: "K15", from: 4, to: 1, title: "A5→A2 Two-Key PAYE & Infra",    amber: "Auto-defer Phase-2 PAYE cut (Yrs 27-32) while keeping 50% pipe pool." }
  ];

  const PRESET_META = {
    sortition:  { rowIdx: 6,  label: "Balanced Sortition",        thinMode: "Mixed Cash Squeeze",   desc: "Representative citizen draw: cooperative majority clears effortlessly in Thick (15/15), but 3-yr OBEGAL rationing starves A1/A2 in Thin once ψ ≥ 1/2x." },
    laggards:   { rowIdx: 0,  label: "1. Custodians",             thinMode: "Status-Quo Drift",     desc: "Incrementalist Custodians (low α ≈ 0.04): cautious status-quo posture stalls Thin below critical K-gates; Thick Topkis synergies pull bids above threshold unless CBAx haircut hits 50%." },
    silo:       { rowIdx: 1,  label: "2. Mandate Advocates",      thinMode: "Mode 2 Silo Fracture", desc: "Sectoral Mandate Advocates: push strong Yr-1 social/housing expansion (A1–A3) without A4/A5 revenue & pacing shields—spiking Yr-1 Thin attainment to ~88% before fracturing at Year 2." },
    hawks:      { rowIdx: 2,  label: "3. Cash-Rule Hawks",        thinMode: "Mode 1 Cash Mirage",   desc: "Cash-Rule Fiscal Hawks: enforce strict 3-yr nominal OBEGAL caps—generating 'Fool's Gold' cash closure (~100% forecast) while omitted liabilities erode real attainment below zero." },
    dereg:      { rowIdx: 3,  label: "4. Supply-Side Dereg.",     thinMode: "Mode 1 Tax-Cut Gap",   desc: "Supply-Side Deregulators: prioritize A4 enterprise/tax cuts while rationing A1–A3 social gates—creating unbridged cohort bottlenecks in Thin, whereas Thick pairs A4 LVT->Corp shift with A1 human capital." },
    populists:  { rowIdx: 4,  label: "5. CoL Populists",          thinMode: "Mode 2 Relief Surge",  desc: "Cost-of-Living Populists: front-load immediate household & rent relief without structural supply/FX anchors—producing a brief Year-1 sugar rush that breaks under Year-2 FX/credit strain in Thin." },
    innovators: { rowIdx: 5,  label: "6. Polycentric Stewards",   thinMode: "Late-Backlog Squeeze", desc: "Polycentric Stewards: high α and cooperative weights sustain Thin compacts furthest into the 1980s/1990s (~1/4x), yet 2026 cash caps still force Thin failure while Thick achieves peak +CE%." },
    wellington: { rowIdx: -1, label: "Compound Cuts (u < 0)",     thinMode: "Mode 1 Deep Erosion",  desc: "Compound Omitted-Liability Cuts (2024→2026 Outturn): active retrenchment (u < 0) passes nominal cash targets while compounding ER, truancy, and SME arrears to −60 attainment by Year 4." }
  };

  const PRESETS = {
    sortition: [
      { alpha: 0.48, silo: 0.28, hawk: 0.30, coop: 0.42, dereg: 0.16, pop: 0.16 },
      { alpha: 0.42, silo: 0.32, hawk: 0.33, coop: 0.35, dereg: 0.16, pop: 0.18 },
      { alpha: 0.52, silo: 0.25, hawk: 0.25, coop: 0.50, dereg: 0.14, pop: 0.16 },
      { alpha: 0.40, silo: 0.30, hawk: 0.38, coop: 0.32, dereg: 0.22, pop: 0.14 },
      { alpha: 0.38, silo: 0.20, hawk: 0.45, coop: 0.35, dereg: 0.20, pop: 0.14 }
    ],
    laggards: [
      { alpha: 0.04, silo: 0.25, hawk: 0.50, coop: 0.25, dereg: 0.20, pop: 0.15 },
      { alpha: 0.00, silo: 0.30, hawk: 0.48, coop: 0.22, dereg: 0.20, pop: 0.18 },
      { alpha: 0.08, silo: 0.22, hawk: 0.46, coop: 0.32, dereg: 0.18, pop: 0.15 },
      { alpha: 0.02, silo: 0.28, hawk: 0.52, coop: 0.20, dereg: 0.24, pop: 0.14 },
      { alpha: 0.05, silo: 0.20, hawk: 0.55, coop: 0.25, dereg: 0.22, pop: 0.12 }
    ],
    silo: [
      { alpha: 0.68, silo: 0.72, hawk: 0.14, coop: 0.14, dereg: 0.06, pop: 0.38 },
      { alpha: 0.85, silo: 0.78, hawk: 0.10, coop: 0.12, dereg: 0.05, pop: 0.44 },
      { alpha: 0.70, silo: 0.70, hawk: 0.15, coop: 0.15, dereg: 0.06, pop: 0.36 },
      { alpha: 0.34, silo: 0.65, hawk: 0.25, coop: 0.10, dereg: 0.12, pop: 0.22 },
      { alpha: 0.28, silo: 0.55, hawk: 0.35, coop: 0.10, dereg: 0.10, pop: 0.20 }
    ],
    hawks: [
      { alpha: 0.24, silo: 0.15, hawk: 0.65, coop: 0.20, dereg: 0.34, pop: 0.06 },
      { alpha: 0.20, silo: 0.15, hawk: 0.70, coop: 0.15, dereg: 0.36, pop: 0.06 },
      { alpha: 0.26, silo: 0.12, hawk: 0.68, coop: 0.20, dereg: 0.34, pop: 0.06 },
      { alpha: 0.35, silo: 0.18, hawk: 0.64, coop: 0.18, dereg: 0.42, pop: 0.06 },
      { alpha: 0.25, silo: 0.10, hawk: 0.75, coop: 0.15, dereg: 0.38, pop: 0.05 }
    ],
    dereg: [
      { alpha: 0.18, silo: 0.12, hawk: 0.66, coop: 0.22, dereg: 0.66, pop: 0.06 },
      { alpha: 0.22, silo: 0.14, hawk: 0.64, coop: 0.22, dereg: 0.60, pop: 0.08 },
      { alpha: 0.15, silo: 0.12, hawk: 0.68, coop: 0.20, dereg: 0.62, pop: 0.06 },
      { alpha: 0.72, silo: 0.20, hawk: 0.45, coop: 0.35, dereg: 0.74, pop: 0.05 },
      { alpha: 0.36, silo: 0.15, hawk: 0.58, coop: 0.27, dereg: 0.58, pop: 0.08 }
    ],
    populists: [
      { alpha: 0.44, silo: 0.48, hawk: 0.22, coop: 0.30, dereg: 0.06, pop: 0.68 },
      { alpha: 0.66, silo: 0.56, hawk: 0.16, coop: 0.28, dereg: 0.05, pop: 0.74 },
      { alpha: 0.46, silo: 0.46, hawk: 0.22, coop: 0.32, dereg: 0.06, pop: 0.62 },
      { alpha: 0.14, silo: 0.28, hawk: 0.48, coop: 0.24, dereg: 0.10, pop: 0.62 },
      { alpha: 0.20, silo: 0.34, hawk: 0.42, coop: 0.24, dereg: 0.08, pop: 0.64 }
    ],
    innovators: [
      { alpha: 0.82, silo: 0.15, hawk: 0.20, coop: 0.65, dereg: 0.15, pop: 0.12 },
      { alpha: 0.78, silo: 0.15, hawk: 0.22, coop: 0.63, dereg: 0.15, pop: 0.12 },
      { alpha: 0.85, silo: 0.12, hawk: 0.18, coop: 0.70, dereg: 0.12, pop: 0.12 },
      { alpha: 0.80, silo: 0.18, hawk: 0.22, coop: 0.60, dereg: 0.18, pop: 0.10 },
      { alpha: 0.76, silo: 0.12, hawk: 0.28, coop: 0.60, dereg: 0.16, pop: 0.10 }
    ],
    wellington: [
      { alpha: -0.18, silo: 0.26, hawk: 0.64, coop: 0.10, dereg: 0.48, pop: 0.04 },
      { alpha: -0.15, silo: 0.24, hawk: 0.66, coop: 0.10, dereg: 0.46, pop: 0.04 },
      { alpha: -0.20, silo: 0.20, hawk: 0.70, coop: 0.10, dereg: 0.48, pop: 0.04 },
      { alpha: -0.08, silo: 0.32, hawk: 0.58, coop: 0.10, dereg: 0.54, pop: 0.04 },
      { alpha: -0.18, silo: 0.20, hawk: 0.72, coop: 0.08, dereg: 0.50, pop: 0.04 }
    ]
  };

  const ARCH_NAMES = [
    "1. Incrementalist Custodians",
    "2. Sectoral Mandate Advocates",
    "3. Cash-Rule Fiscal Hawks",
    "4. Supply-Side Deregulators",
    "5. Cost-of-Living Populists",
    "6. Polycentric Stewards",
    "ALL COHORTS (Population Mean)"
  ];

  // Deterministic PRNG (Mulberry32)
  function mulberry32(a) {
    return function() {
      let t = a += 0x6D2B79F5;
      t = Math.imul(t ^ (t >>> 15), t | 1);
      t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  let sharedCohortCache = { seed: null, draws: [] };

  function getMcCohortPool(seed) {
    if (sharedCohortCache.seed === seed && sharedCohortCache.draws.length === 1000) {
      return sharedCohortCache.draws;
    }
    const rand = mulberry32(seed);
    const N_MC = 1000;
    const draws = new Array(N_MC);
    for (let t = 0; t < N_MC; t++) {
      const ag = [];
      let mAlpha = 0, mW = [0, 0, 0, 0, 0];
      for (let m = 0; m < 5; m++) {
        const al = -0.15 + 1.15 * rand();
        const g1 = -Math.log(Math.max(1e-9, rand()));
        const g2 = -Math.log(Math.max(1e-9, rand()));
        const g3 = -Math.log(Math.max(1e-9, rand()));
        const g4 = -Math.log(Math.max(1e-9, rand()));
        const g5 = -Math.log(Math.max(1e-9, rand()));
        const gs = g1 + g2 + g3 + g4 + g5;
        const w1 = g1 / gs, w2 = g2 / gs, w3 = g3 / gs, w4 = g4 / gs, w5 = g5 / gs;
        const silo = w1 + 0.55 * w4;
        const hawk = w2 + 0.65 * w3 + 0.20 * w4;
        const coop = w5 + 0.35 * w3 + 0.25 * w4;
        ag.push({ alpha: al, silo, hawk, coop, dereg: w3, pop: w4 });
        mAlpha += al / 5;
        mW[0] += w1 / 5; mW[1] += w2 / 5; mW[2] += w3 / 5; mW[3] += w4 / 5; mW[4] += w5 / 5;
      }
      let domIdx = 0;
      for (let c = 1; c < 5; c++) { if (mW[c] > mW[domIdx]) domIdx = c; }
      let arch = domIdx + 1;
      if (mAlpha < 0.16) arch = 0;
      draws[t] = { arch, ag };
    }
    sharedCohortCache = { seed, draws };
    return draws;
  }

  function cloneAgents(agList) {
    return JSON.parse(JSON.stringify(agList));
  }

  function rebalanceAgentSimplex(agent, field, val) {
    if (field === "alpha") {
      agent.alpha = val;
      return agent;
    }
    agent[field] = val;
    const others = ["silo", "hawk", "coop"].filter(k => k !== field);
    const rem = Math.max(0.04, 1.0 - val);
    const oSum = Math.max(0.01, agent[others[0]] + agent[others[1]]);
    agent[others[0]] = rem * (agent[others[0]] / oSum);
    agent[others[1]] = rem - agent[others[0]];
    agent.dereg = Math.max(0.05, Math.min(0.75, 0.70 * agent.hawk - 0.25 * agent.silo));
    agent.pop   = Math.max(0.05, Math.min(0.75, 0.75 * agent.silo - 0.20 * agent.hawk));
    return agent;
  }

  function computePersonaMeans(agList) {
    let mA = 0, mS = 0, mH = 0, mC = 0;
    const n = Math.max(1, agList.length);
    for (let i = 0; i < agList.length; i++) {
      mA += agList[i].alpha / n;
      mS += agList[i].silo  / n;
      mH += agList[i].hawk  / n;
      mC += agList[i].coop  / n;
    }
    return { mA, mS, mH, mC };
  }

  function createClearinghouseEngine(chProfiles) {
    const CH_PROFILES = chProfiles;
    let activeChProfile = "NZ_Dunedin1972";
    let sdgFeedbackOn = false;
    let synergyHaircut = 0.0;
    let phiDcN = 0.00;
    let phiDcS = 0.00;

    let W_ISO = CH_PROFILES[activeChProfile].wIso.slice();
    let H_SYN = H_RAW.map(row => row.map(v => v * (2.0 * CH_PROFILES[activeChProfile].synSumPp / RAW_SUM)));
    let V_ACTUARIAL = CH_PROFILES[activeChProfile].vActuarial.slice();
    let CROSS_SAV_MULT = CH_PROFILES[activeChProfile].crossSavMult;

    let mcHomotopyCache = { key: "", logGrid: [], bucketsByGrid: [] };

    function syncChProfileAndSdgWeights(profIdOpt, sdgOnOpt) {
      if (profIdOpt && CH_PROFILES[profIdOpt]) activeChProfile = profIdOpt;
      if (sdgOnOpt !== undefined && sdgOnOpt !== null) sdgFeedbackOn = !!sdgOnOpt;
      const P = CH_PROFILES[activeChProfile];
      const sdgOn = sdgFeedbackOn;
      const ceLift = sdgOn ? (P.bode3CeLiftPp || 0.224) : 0.0;
      const solvLift = sdgOn ? (P.bode3AnnSolvB || 1.05) : 0.0;
      const wShares = [0.34, 0.26, 0.22, 0.08, 0.10];
      const vShares = [0.36, 0.22, 0.18, 0.08, 0.16];
      W_ISO = P.wIso.map((w, m) => w + 0.72 * ceLift * wShares[m]);
      const effSynPp = P.synSumPp + (sdgOn ? 0.28 * ceLift : 0.0);
      H_SYN = H_RAW.map(row => row.map(v => v * (2.0 * effSynPp / RAW_SUM)));
      V_ACTUARIAL = P.vActuarial.map((v, m) => v + solvLift * vShares[m]);
      CROSS_SAV_MULT = P.crossSavMult * (sdgOn ? 1.035 : 1.0);
    }

    function setDcConditionality(pN, pS) {
      if (pN !== undefined && pN !== null) phiDcN = Math.min(1.0, Math.max(0.0, Number(pN)));
      if (pS !== undefined && pS !== null) phiDcS = Math.min(1.0, Math.max(0.0, Number(pS)));
    }

    function getDcConditionality() {
      return { phiDcN, phiDcS };
    }

    function setSynergyHaircut(hcVal) {
      synergyHaircut = Math.min(1.0, Math.max(0.0, Number(hcVal) || 0.0));
    }

    function getSynergyHaircut() {
      return synergyHaircut;
    }

    function getActiveProfileId() {
      return activeChProfile;
    }

    function getActiveProfileSpec() {
      return CH_PROFILES[activeChProfile];
    }

    function computeChDcWedge() {
      const isSe = (activeChProfile === "SE_SCB1987");
      const isFi = (activeChProfile === "FI_FBC1987");
      const isN2S = isFi || isSe;
      const scN = isSe ? 0.092 : (isFi ? 0.048 : 0.082);
      const scS = isSe ? 0.082 : (isFi ? 0.094 : 0.034);
      const unbN = (1.0 - phiDcN) * scN, unbS = (1.0 - phiDcS) * scS;
      const bckN = phiDcN * scN,         bckS = phiDcS * scS;
      const congHvdc = isN2S ? Math.max(0.0, unbS - 0.35 * bckN) : Math.max(0.0, unbN - 0.35 * bckS);
      const s3Amp = Math.max(-0.08, Math.min(0.65, 3.10 * (unbN + unbS) + 1.45 * congHvdc - 0.32 * (bckN + bckS)));
      const baselineAmp = isSe ? 0.650 : (isFi ? 0.481 : 0.378);
      // Relative delta vs baseline (phi_N=0, phi_S=0) so initial load is 0-ULP identical while phi -> 1 expands shock buffer:
      const deltaAmp = s3Amp - baselineAmp;
      const ySna2050 = isSe ? 10450.0 : (isFi ? 464.0 : 711.2);
      const dcEnclaveB = 0.32 * (1.0 - 0.15 * 0.5 * (phiDcN + phiDcS)) * (scN + scS) * ySna2050;
      const yExDc2050 = ySna2050 - dcEnclaveB;
      return { s3Amp, deltaAmp, congHvdc, ySna2050, yExDc2050, dcEnclaveB };
    }

    function effShockMult(isThick, sIdx) {
      const base = isThick ? SHOCK_MULT_THICK[sIdx] : SHOCK_MULT_THIN[sIdx];
      const wVec = [0.38, 0.82, 0.28, 1.05, 0.68];
      const w = (wVec[sIdx] !== undefined) ? wVec[sIdx] : 0.40;
      const dc = computeChDcWedge();
      return base * Math.max(0.60, 1.0 - w * (isThick ? 0.85 : 1.05) * dc.deltaAmp);
    }

    // Core Single-Cohort Auction Solver (with Persona dereg/pop channels & CBAx Synergy Haircut)
    function runSingleAuction(agList, psiB, isThick, seqFlag, waveOverride, fireOverride, haircutOverride) {
      const hc = (haircutOverride === undefined || haircutOverride === null) ? synergyHaircut : haircutOverride;
      const synScale = Math.max(0.0, 1.0 - hc);
      const R_MAX = 28;
      const stepGain = seqFlag ? 0.39 : 0.46;
      const dcWedge = computeChDcWedge();
      const dcRelief = -dcWedge.deltaAmp;
      const uCrit = U_CRIT_2026.map((uc, m) => Math.max(0.04, (0.05 + (uc - 0.05) * Math.pow(psiB, 0.85)) - ((m >= 3) ? 0.11 * dcRelief * psiB : 0.03 * dcRelief * psiB)));
      const cashCapTh = -3.90 + 2.35 * psiB;
      const solvReqB  = (-0.20 + 4.20 * psiB) * (CH_PROFILES[activeChProfile].solvScale / 0.6907);
      const ceReqPp   = (0.85  + 6.15 * psiB) * (CH_PROFILES[activeChProfile].ss2CePct / 17.99);

      let meanAlpha = 0, meanCoop = 0, meanHawk = 0, meanSilo = 0, meanDereg = 0, meanPop = 0;
      for (let m = 0; m < 5; m++) {
        meanAlpha += agList[m].alpha / 5;
        meanCoop  += agList[m].coop  / 5;
        meanHawk  += agList[m].hawk  / 5;
        meanSilo  += agList[m].silo  / 5;
        meanDereg += (agList[m].dereg !== undefined ? agList[m].dereg : 0.35 * agList[m].hawk) / 5;
        meanPop   += (agList[m].pop   !== undefined ? agList[m].pop   : 0.35 * agList[m].silo) / 5;
      }

      let useWaveBridge = isThick
        ? (((meanCoop + 0.65 * meanHawk >= 0.30) && (meanAlpha > -0.02)) ? 1.0 : 0.0)
        : ((meanCoop > 0.68 && meanSilo < 0.22) ? 1.0 : 0.0);
      if (waveOverride !== null && waveOverride !== undefined) {
        useWaveBridge = waveOverride ? (isThick ? 1.0 : 0.35) : 0.0;
      }

      let fireSale = 0.0;
      if (!isThick) {
        if (fireOverride === true) fireSale = (psiB > 0.12) ? 1.0 : 0.35;
        else if (fireOverride === false) fireSale = 0.0;
        else if ((meanHawk + 0.45 * meanDereg > 0.52) && meanAlpha < 0.48 && psiB > 0.28) fireSale = 1.0;
      }

      let U = agList.map((a, m) => {
        const dg = a.dereg !== undefined ? a.dereg : 0.25 * a.hawk;
        const pp = a.pop   !== undefined ? a.pop   : 0.25 * a.silo;
        const tilt = (m === 3 ? 0.16 * dg - 0.10 * pp : (m <= 2 ? 0.14 * pp - 0.10 * dg : 0.0));
        return Math.min(1.0, Math.max(-0.32, 0.55 * a.alpha + 0.10 * (a.silo - a.hawk) + tilt));
      });

      const trajMeanU = [];
      const trajMinU  = [];
      const trajMaxU  = [];
      let stepNorm = 0;

      function bestResp(currU) {
        const Upos = currU.map(v => Math.max(0.0, v));
        const out = new Array(5);
        if (!isThick) {
          let dotCash = 0;
          for (let m = 0; m < 5; m++) dotCash += currU[m] * C_CASH_YR3[m];
          const cashCrowd = 0.20 + 0.80 * psiB;
          const totDrain = Math.max(0.0, -dotCash - 1.35 * fireSale - 0.45 * useWaveBridge - 1.40 * (1.0 - psiB));
          for (let m = 0; m < 5; m++) {
            const dg = agList[m].dereg !== undefined ? agList[m].dereg : 0.25 * agList[m].hawk;
            const pp = agList[m].pop   !== undefined ? agList[m].pop   : 0.25 * agList[m].silo;
            const ownIso = W_ISO[m] / Math.max(2.5, W_ISO[0]);
            const cDrag  = Math.max(0.15, -C_CASH_YR3[m] / 3.40);
            const deregTilt = (m === 3) ? +0.26 * dg : ((m <= 2) ? -0.22 * dg * psiB : -0.06 * dg);
            const popTilt   = (m <= 2)  ? +0.24 * pp * (1.0 - 0.35 * cashCrowd) : -0.24 * pp * psiB;
            const seqPenalty = seqFlag ? (0.045 * m * psiB) : 0.0;

            const brSilo = Math.min(1.0, 0.72 * agList[m].alpha + 0.34 - 0.15 * cashCrowd * totDrain + popTilt - seqPenalty);
            const brHawk = (0.14 * (1.0 - psiB) - 0.09 * psiB) + 0.42 * agList[m].alpha
                           - 0.27 * cashCrowd * totDrain * cDrag + 0.14 * fireSale + deregTilt - seqPenalty;
            const brCoop = 0.58 * agList[m].alpha + 0.26 * ownIso - 0.15 * cashCrowd * totDrain + 0.08 * useWaveBridge - 0.5 * seqPenalty;
            const dcThinBoost = ((m >= 3) ? 0.10 : 0.03) * dcRelief;
            const uStar  = agList[m].silo * brSilo + agList[m].hawk * brHawk + agList[m].coop * brCoop + dcThinBoost;
            out[m] = Math.min(1.0, Math.max(-0.35, uStar));
          }
        } else {
          for (let m = 0; m < 5; m++) {
            let synLift = 0, costRel = 0;
            for (let j = 0; j < 5; j++) {
              synLift += Upos[j] * H_SYN[j][m] * synScale;
              costRel += Upos[j] * C_HELP[m][j] * (0.35 + 0.65 * synScale);
            }
            synLift /= Math.max(1.80, 0.5 * CH_PROFILES[activeChProfile].synSumPp);
            const actGain = V_ACTUARIAL[m] / Math.max(1.0, V_ACTUARIAL[0]);
            const wShield = 0.21 * useWaveBridge;
            const seqDrag = seqFlag ? (0.055 * (4 - m) * (1.0 - synScale * 0.55) * psiB) : 0.0;
            const dg = agList[m].dereg !== undefined ? agList[m].dereg : 0.20 * agList[m].hawk;
            const pp = agList[m].pop   !== undefined ? agList[m].pop   : 0.20 * agList[m].silo;
            const dcBrBoost = ((m === 3) ? 0.18 : ((m === 4) ? 0.15 : 0.05)) * dcRelief;
            const thickAlign = 0.06 * (dg + pp) * synScale + dcBrBoost;

            const brSilo  = Math.min(1.0, 0.48 * agList[m].alpha + 0.28 + 0.44 * synLift + thickAlign - seqDrag);
            const brHawk  = Math.min(1.0, 0.26 * agList[m].alpha + 0.25 * actGain + 0.50 * costRel + wShield + thickAlign - seqDrag);
            const brCoop  = Math.min(1.0, 0.46 * agList[m].alpha + 0.27 + 0.55 * synLift + 0.24 * costRel + 0.5 * wShield - 0.5 * seqDrag);
            const uStar   = agList[m].silo * brSilo + agList[m].hawk * brHawk + agList[m].coop * brCoop;
            out[m] = Math.min(1.0, Math.max(-0.35, uStar));
          }
        }
        return out;
      }

      for (let r = 1; r <= R_MAX; r++) {
        const Uprev = U.slice();
        if (seqFlag) {
          for (let m = 0; m < 5; m++) {
            const br = bestResp(U);
            U[m] = Math.min(1.0, Math.max(-0.35, (1.0 - stepGain) * U[m] + stepGain * br[m]));
          }
        } else {
          const br = bestResp(U);
          let dotCash = 0;
          for (let m = 0; m < 5; m++) dotCash += U[m] * C_CASH_YR3[m];
          const cBreach = Math.max(0.0, -(dotCash + 1.15 * fireSale) + cashCapTh);
          const signR = (r % 2 === 0) ? 1.0 : -1.0;
          for (let m = 0; m < 5; m++) {
            const osc = !isThick ? signR * 0.095 * psiB * Math.min(1.1, cBreach) * (agList[m].silo - agList[m].hawk) : 0.0;
            U[m] = Math.min(1.0, Math.max(-0.35, (1.0 - stepGain) * U[m] + stepGain * br[m] + osc));
          }
        }
        stepNorm = 0;
        let sumU = 0, minU = 99, maxU = -99;
        for (let m = 0; m < 5; m++) {
          stepNorm = Math.max(stepNorm, Math.abs(U[m] - Uprev[m]));
          sumU += U[m];
          if (U[m] < minU) minU = U[m];
          if (U[m] > maxU) maxU = U[m];
        }
        trajMeanU.push(sumU / 5.0);
        trajMinU.push(minU);
        trajMaxU.push(maxU);
      }

      const Upos = U.map(v => Math.max(0.0, v));
      const Uneg = U.map(v => Math.min(0.0, v));
      let isoTerm = 0, synPos = 0, synNeg = 0, actSum = 0, crossSav = 0, prodCavity = 1.0, meanAbsNeg = 0;
      let subFracMean = 0, allKClear = true, dotCash = 0;

      for (let m = 0; m < 5; m++) {
        isoTerm += U[m] * W_ISO[m];
        actSum  += Upos[m] * V_ACTUARIAL[m];
        dotCash += U[m] * C_CASH_YR3[m];
        prodCavity *= (1.0 - 0.65 * Upos[m]);
        meanAbsNeg += Math.abs(Uneg[m]) / 5.0;
        subFracMean += Math.max(0.0, Math.min(1.0, Upos[m] / Math.max(0.05, uCrit[m]))) / 5.0;
        if (U[m] < uCrit[m]) allKClear = false;
        for (let j = 0; j < 5; j++) {
          synPos   += 0.5 * Upos[j] * (H_SYN[j][m] * synScale) * Upos[m];
          synNeg   += Math.abs(Uneg[j]) * H_SYN[j][m] * Math.abs(Uneg[m]);
          crossSav += CROSS_SAV_MULT * Upos[j] * C_HELP[m][j] * (0.40 + 0.60 * synScale) * Upos[m];
        }
      }
      synPos *= (0.35 + 0.65 * psiB);
      synNeg *= (-0.65 * psiB);

      const unbridgedGap = (Math.max(0.0, Upos[1] - Upos[0]) + 0.65 * Math.max(0.0, Upos[3] - Upos[0])) * (1.0 - useWaveBridge);
      const siloUnfunded = !isThick ? Math.max(0.0, 0.5 * (Upos[0] + Upos[1]) - 0.5 * (Upos[3] + Upos[4])) : 0.0;
      const bchCE  = -2.40 * psiB * unbridgedGap - 1.85 * psiB * siloUnfunded;
      const bchB   = -3.80 * psiB * unbridgedGap - 3.40 * psiB * siloUnfunded;
      const privCE = -4.80 * fireSale;
      const privB  = -6.50 * fireSale;

      const dcCeLift = (isThick ? 3.85 : 1.65) * dcRelief * (0.45 + 0.55 * Math.max(0.0, 0.5 * (Upos[3] + Upos[4]))) * (CH_PROFILES[activeChProfile].ss2CePct / 17.99);
      const trueCE = isoTerm + synPos * subFracMean + synNeg + bchCE + privCE + dcCeLift;
      const solvSc = CH_PROFILES[activeChProfile].solvScale / 0.6907;
      const cavityB = (-4.20 * psiB * prodCavity - 5.50 * psiB * meanAbsNeg) * solvSc;
      const dcSolvLift = (isThick ? 8.40 : 3.20) * dcRelief * (0.40 + 0.60 * Math.max(0.0, 0.5 * (Upos[3] + Upos[4]))) * solvSc;
      const trueSolvB = actSum + crossSav + cavityB + bchB * solvSc + privB * solvSc + dcSolvLift;

      const isConv = (stepNorm < 0.034);
      const yr3CashPerc = dotCash * (1.0 - 0.55 * useWaveBridge) + 2.75 * fireSale + 0.55 * meanHawk;
      const nominalClosed = !isThick
        ? ((isConv || fireSale > 0.5) && yr3CashPerc >= cashCapTh)
        : (isConv && allKClear && trueSolvB >= solvReqB);
      const viableClosed = isConv && allKClear && (trueSolvB >= solvReqB) && (trueCE >= ceReqPp);

      return {
        U, uCrit, trajMeanU, trajMinU, trajMaxU, isConv, allKClear, nominalClosed, viableClosed,
        foolsGold: nominalClosed && !viableClosed,
        trueCE, trueSolvB, useWaveBridge, fireSale, synScale,
        meanAlpha, meanSilo, meanHawk, meanCoop, meanDereg, meanPop, siloUnfunded, yr3CashPerc, cashCapTh
      };
    }

    // Evaluate K01..K15 Contract Status under Shock (sIdx, lam)
    function evalContractZones(res, isThick, psiB, sIdx, lam) {
      const mult = effShockMult(isThick, sIdx);
      const solvNorm = Math.max(12.0, 25.0 * (CH_PROFILES[activeChProfile].solvScale / 0.6907));
      const hcFactor = 0.45 + 0.55 * res.synScale;
      return CONTRACTS.map((c, idx) => {
        const uUp = res.U[c.from];
        const uDn = res.U[c.to];
        const crit = res.uCrit[c.from];
        const pairMin = Math.max(0.0, Math.min(uUp, 0.7 * uUp + 0.3 * uDn));
        const vOk = (uUp >= crit && res.viableClosed) ? 1.0 : 0.0;
        const waveNudge = 0.04 * ((idx % 3) - 1);

        let rigLim, contLim;
        if (isThick) {
          rigLim  = Math.max(0.0, (0.34 + 0.92 * pairMin * hcFactor + 0.34 * (res.trueSolvB / solvNorm) + waveNudge) * mult);
          contLim = rigLim + (0.58 * res.useWaveBridge + 0.26) * hcFactor * mult;
          if (uUp < crit) { rigLim = -0.01; contLim = -0.01; }
        } else {
          const baseR = 0.48 * pairMin + 0.28 * (1.0 - psiB) + 0.14 * Math.max(0.0, res.trueSolvB / (0.72 * solvNorm))
                        - 0.32 * res.fireSale - 0.28 * res.siloUnfunded + waveNudge;
          rigLim  = Math.max(0.02, baseR * (0.18 + 0.82 * vOk)) * mult * (1.0 - 0.55 * psiB);
          contLim = rigLim + (0.12 * res.useWaveBridge + 0.06 * (1.0 - psiB)) * mult;
          if (!res.viableClosed && psiB > 0.45) {
            rigLim  = Math.max(0.02, 0.11 * (1.0 - 0.75 * psiB) * mult);
            contLim = Math.max(0.05, 0.22 * (1.0 - 0.68 * psiB) * mult);
          }
          if (uUp < crit * 0.70) { rigLim = -0.01; contLim = 0.03 * vOk; }
        }

        let zone = "RED";
        if (lam <= rigLim && uUp >= crit) zone = "GREEN";
        else if (lam <= contLim && (isThick ? uUp >= crit : (res.viableClosed || (res.nominalClosed && lam <= 0.28 * (1.0 - 0.5 * psiB))))) zone = "AMBER";

        return { ...c, zone, uUp, crit, rigLim, contLim };
      });
    }

    // Compute Two-Term Stated Ambition vs Outturn Trajectories (Yr 0 = 2024 .. Yr 6 = 2030, Doc 2T Panel D)
    function computeOutturnSeries(rThin, rThick, rThick30, psiB, sIdx, lam) {
      const yrs = [0, 1, 2, 3, 4, 5, 6];
      const shockDragTk = Math.max(0.0, lam - 1.15 * effShockMult(true, sIdx)) * 14.0;
      const shockDragTh = lam * (18.0 / Math.max(0.55, effShockMult(false, sIdx))) * (0.35 + 0.65 * psiB);

      const cashMirage = yrs.map(t => {
        const base = rThin.nominalClosed ? 100.0 : (72.0 + 18.0 * rThin.fireSale);
        return base + 1.1 * Math.min(t, 4) + 3.5 * rThin.fireSale * (t <= 3 ? 1 : -0.5);
      });

      function thickCurve(res, extraHc) {
        const ceRatio = Math.min(1.0, Math.max(0.0, res.trueCE / Math.max(6.0, CH_PROFILES[activeChProfile].ss2CePct)));
        const targetAsym = (res.viableClosed ? Math.min(100.0, 68.0 + 32.0 * ceRatio) : Math.max(22.0, 68.0 * ceRatio)) * (1.0 - 0.18 * extraHc);
        const start0 = 54.0 + 10.0 * res.useWaveBridge;
        return yrs.map(t => {
          const ramp = 1.0 - Math.exp(-0.56 * t);
          const waveDip = (1.0 - res.useWaveBridge) * (t >= 2 ? -9.5 * psiB : 0.0);
          const sHit = (t >= 2) ? -shockDragTk * (1.0 + 0.7 * extraHc) * Math.min(1.0, (t - 1) / 2.5) : 0.0;
          return Math.min(100.0, Math.max(0.0, start0 + (targetAsym - start0) * ramp + waveDip + sHit));
        });
      }
      const thickActive = thickCurve(rThick, synergyHaircut);
      const thick30Ref  = thickCurve(rThick30, 0.30);

      const meanU = rThin.U.reduce((a, b) => a + b, 0) / 5.0;
      const spendPush = Math.max(0.0, 0.5 * (rThin.U[0] + rThin.U[1]) + 0.35 * rThin.meanPop + 0.25 * rThin.meanSilo);
      const cutSeverity = Math.max(0.0, -meanU) * 1.65 + Math.max(0.0, rThin.meanHawk + 0.55 * rThin.meanDereg - 0.42) * 0.85;
      const isSiloMode = (spendPush > 0.42 && rThin.siloUnfunded > 0.08) || (rThin.meanSilo + rThin.meanPop > 0.78 && meanU > 0.15);

      const thinActive = yrs.map(t => {
        if (psiB <= 0.18 && rThin.viableClosed) {
          const asym = 78.0 + 16.0 * (1.0 - psiB);
          return 56.0 + (asym - 56.0) * (1.0 - Math.exp(-0.50 * t)) - (t >= 2 ? 0.55 * shockDragTh : 0.0);
        }
        if (isSiloMode) {
          const launch = 78.0 + 18.0 * Math.min(1.0, spendPush) + 8.0 * rThin.fireSale;
          if (t === 0) return launch - 4.0;
          if (t === 1) return launch + 5.0 * (1.0 - 0.3 * psiB);
          const postBreak = launch - (34.0 + 38.0 * psiB + 0.85 * shockDragTh) * (1.0 - Math.exp(-0.72 * (t - 1.15)))
                            - 11.0 * rThin.fireSale * Math.max(0, t - 2);
          return Math.max(-55.0, postBreak);
        }
        const y0 = 76.0 - 22.0 * Math.max(0, -meanU) + 10.0 * rThin.fireSale;
        const sugar = rThin.fireSale * (t === 1 ? 9.0 : (t === 2 ? 2.0 : -14.0 * Math.min(1, (t - 2) / 2)));
        const posCushion = 1.0 - 0.35 * Math.min(1.0, Math.max(0.0, meanU));
        const dropMag = (46.0 * posCushion + 82.0 * cutSeverity) * psiB + 0.90 * shockDragTh;
        const val = y0 - dropMag * (1.0 - Math.exp(-0.78 * t)) + sugar;
        return Math.max(-68.0, val);
      });

      const ghostMode2 = [84, 89, 55 - 0.35 * shockDragTh, 18 - 0.5 * shockDragTh, 1 - 0.55 * shockDragTh, -9 - 0.6 * shockDragTh, -14 - 0.6 * shockDragTh];
      const ghostMode1 = [86, 15 - 0.25 * shockDragTh, -48 - 0.4 * shockDragTh, -60 - 0.4 * shockDragTh, -64 - 0.4 * shockDragTh, -65 - 0.4 * shockDragTh, -66 - 0.4 * shockDragTh];

      return { yrs, cashMirage, thickActive, thick30Ref, thinActive, ghostMode1, ghostMode2, isSiloMode };
    }

    function getMcHomotopySeries(opts) {
      const mcSeed  = opts.mcSeed;
      const isSeq   = !!opts.isSeq;
      const waveChk = !!opts.waveChk;
      const fireChk = !!opts.fireChk;
      const key = `${mcSeed}|${activeChProfile}|${isSeq ? 1 : 0}|${waveChk ? 1 : 0}|${fireChk ? 1 : 0}|${sdgFeedbackOn ? 1 : 0}|${phiDcN.toFixed(2)}|${phiDcS.toFixed(2)}`;
      if (mcHomotopyCache.key === key && mcHomotopyCache.logGrid.length > 0) {
        return mcHomotopyCache;
      }
      const draws = getMcCohortPool(mcSeed);
      const logGrid = [];
      for (let lp = -4.0; lp <= 0.001; lp += 0.25) logGrid.push(parseFloat(lp.toFixed(2)));

      const bucketsByGrid = logGrid.map(lp => {
        const p = Math.pow(2, lp);
        const bkts = [0, 1, 2, 3, 4, 5, 6].map(() => ({ n: 0, tk0: 0, tk30: 0, tk50: 0, thNom: 0, thViab: 0 }));
        for (let t = 0; t < draws.length; t++) {
          const d = draws[t];
          const rTk0  = runSingleAuction(d.ag, p, true,  isSeq, waveChk, fireChk, 0.00);
          const rTk30 = runSingleAuction(d.ag, p, true,  isSeq, waveChk, fireChk, 0.30);
          const rTk50 = runSingleAuction(d.ag, p, true,  isSeq, waveChk, fireChk, 0.50);
          const rTh   = runSingleAuction(d.ag, p, false, isSeq, waveChk, fireChk, 0.00);

          const bA = bkts[d.arch], bAll = bkts[6];
          bA.n++; bAll.n++;
          if (rTk0.viableClosed)  { bA.tk0++;    bAll.tk0++; }
          if (rTk30.viableClosed) { bA.tk30++;   bAll.tk30++; }
          if (rTk50.viableClosed) { bA.tk50++;   bAll.tk50++; }
          if (rTh.nominalClosed)  { bA.thNom++;  bAll.thNom++; }
          if (rTh.viableClosed)   { bA.thViab++; bAll.thViab++; }
        }
        return bkts;
      });

      mcHomotopyCache = { key, logGrid, bucketsByGrid };
      return mcHomotopyCache;
    }

    function evalPersonaEnsembleRate(baseAgents, psiB, isThick, hcVal, sIdx, lam, applyShockFilter, opts) {
      const rand = mulberry32(918273);
      const N = 84;
      const isSeq   = !!(opts && opts.isSeq);
      const waveChk = !!(opts && opts.waveChk);
      const fireChk = !!(opts && opts.fireChk);
      let passCount = 0;
      let nomCount = 0;

      for (let k = 0; k < N; k++) {
        const ag = baseAgents.map(a => {
          const jA = (rand() - 0.5) * 0.28;
          const jS = (rand() - 0.5) * 0.16;
          const jH = (rand() - 0.5) * 0.16;
          let s = Math.max(0.04, a.silo + jS);
          let h = Math.max(0.04, a.hawk + jH);
          let c = Math.max(0.04, a.coop - 0.5 * (jS + jH));
          const tot = s + h + c;
          s /= tot; h /= tot; c /= tot;
          return {
            alpha: Math.min(1.0, Math.max(-0.30, a.alpha + jA)),
            silo: s, hawk: h, coop: c,
            dereg: Math.max(0.03, Math.min(0.85, (a.dereg || 0.2) + (rand() - 0.5) * 0.16)),
            pop:   Math.max(0.03, Math.min(0.85, (a.pop   || 0.2) + (rand() - 0.5) * 0.16))
          };
        });
        const res = runSingleAuction(ag, psiB, isThick, isSeq, waveChk, fireChk, hcVal);
        if (res.nominalClosed) nomCount++;
        if (res.viableClosed) {
          if (!applyShockFilter || lam <= 0.001) {
            passCount++;
          } else {
            const kz = evalContractZones(res, isThick, psiB, sIdx, lam);
            if (kz.every(z => z.zone !== "RED")) passCount++;
          }
        }
      }
      return {
        viablePct: (100.0 * passCount) / N,
        nominalPct: (100.0 * nomCount) / N
      };
    }

    function evalShockEnvelopeSeries(baseAgents, psiB, sIdx, opts) {
      const lamGrid = [];
      for (let l = 0.0; l <= 2.501; l += 0.125) lamGrid.push(parseFloat(l.toFixed(3)));

      const rand = mulberry32(445566);
      const N = 72;
      const isSeq   = !!(opts && opts.isSeq);
      const waveChk = !!(opts && opts.waveChk);
      const fireChk = !!(opts && opts.fireChk);

      const drawCohorts = [];
      for (let k = 0; k < N; k++) {
        const ag = baseAgents.map(a => {
          const jA = (rand() - 0.5) * 0.26;
          const jS = (rand() - 0.5) * 0.15;
          const jH = (rand() - 0.5) * 0.15;
          let s = Math.max(0.04, a.silo + jS), h = Math.max(0.04, a.hawk + jH), c = Math.max(0.04, a.coop - 0.5 * (jS + jH));
          const tot = s + h + c;
          return {
            alpha: Math.min(1.0, Math.max(-0.30, a.alpha + jA)),
            silo: s / tot, hawk: h / tot, coop: c / tot,
            dereg: a.dereg || 0.2, pop: a.pop || 0.2
          };
        });
        drawCohorts.push({
          tkAct: runSingleAuction(ag, psiB, true,  isSeq, waveChk, fireChk, synergyHaircut),
          tk30:  runSingleAuction(ag, psiB, true,  isSeq, waveChk, fireChk, 0.30),
          thAct: runSingleAuction(ag, psiB, false, isSeq, waveChk, fireChk, synergyHaircut),
          thQtr: runSingleAuction(ag, 0.25, false, isSeq, waveChk, fireChk, synergyHaircut)
        });
      }

      const greenCurve = [], survCurve = [], tk30Curve = [], thQtrCurve = [], thActCurve = [];
      lamGrid.forEach(l => {
        let nGrn = 0, nSurv = 0, nTk30 = 0, nQtr = 0, nTh = 0;
        for (let k = 0; k < N; k++) {
          const d = drawCohorts[k];
          if (d.tkAct.viableClosed) {
            const z = evalContractZones(d.tkAct, true, psiB, sIdx, l);
            if (z.every(x => x.zone === "GREEN")) nGrn++;
            if (z.every(x => x.zone !== "RED"))   nSurv++;
          }
          if (d.tk30.viableClosed) {
            const z30 = evalContractZones(d.tk30, true, psiB, sIdx, l);
            if (z30.every(x => x.zone !== "RED")) nTk30++;
          }
          if (d.thQtr.viableClosed) {
            const zQ = evalContractZones(d.thQtr, false, 0.25, sIdx, l);
            if (zQ.every(x => x.zone !== "RED")) nQtr++;
          }
          if (d.thAct.viableClosed) {
            const zT = evalContractZones(d.thAct, false, psiB, sIdx, l);
            if (zT.every(x => x.zone !== "RED")) nTh++;
          }
        }
        greenCurve.push({ l, y: (100 * nGrn) / N });
        survCurve.push({ l, y: (100 * nSurv) / N });
        tk30Curve.push({ l, y: (100 * nTk30) / N });
        thQtrCurve.push({ l, y: (100 * nQtr) / N });
        thActCurve.push({ l, y: (100 * nTh) / N });
      });

      return { lamGrid, greenCurve, survCurve, tk30Curve, thQtrCurve, thActCurve };
    }

    function runMonteCarloSimulation(opts) {
      const psiB      = opts.psiB;
      const mcSeed    = opts.mcSeed;
      const isSeq     = !!opts.isSeq;
      const waveChk   = !!opts.waveChk;
      const fireChk   = !!opts.fireChk;
      const shockIdx  = opts.shockIdx || 0;
      const lambdaVal = opts.lambdaVal || 0.0;

      const draws = getMcCohortPool(mcSeed);
      const buckets = [0, 1, 2, 3, 4, 5, 6].map(() => ({
        n: 0, thNom: 0, thViab: 0, thMir: 0, tkViab: 0, thCE: 0, tkCE: 0, tkSurv: 0
      }));

      for (let t = 0; t < draws.length; t++) {
        const ag = draws[t].ag;
        const arch = draws[t].arch;
        const rTh = runSingleAuction(ag, psiB, false, isSeq, waveChk, fireChk, synergyHaircut);
        const rTk = runSingleAuction(ag, psiB, true,  isSeq, waveChk, fireChk, synergyHaircut);
        const kTk = evalContractZones(rTk, true, psiB, shockIdx, lambdaVal);
        const survives = rTk.viableClosed && kTk.every(k => k.zone !== "RED");

        [arch, 6].forEach(bi => {
          const b = buckets[bi];
          b.n++;
          if (rTh.nominalClosed) b.thNom++;
          if (rTh.viableClosed)  b.thViab++;
          if (rTh.foolsGold)     b.thMir++;
          if (rTk.viableClosed)  b.tkViab++;
          b.thCE += rTh.trueCE;
          b.tkCE += rTk.trueCE;
          if (survives) b.tkSurv++;
        });
      }

      const csvLines = ["Archetype,Profile,Psi_Backlog,CBAx_Haircut_Pct,WaveBridge,FireSale,Shock_Lambda,Trials,Thin_Nominal_Pct,Thin_Viable_Pct,Thin_FoolsGold_Pct,Thick_Viable_Pct,Thin_Mean_CE_pp,Thick_Mean_CE_pp,Thick_ShockSurvive_Pct"];
      const rows = buckets.map((b, i) => {
        const denom = Math.max(1, b.n);
        const pNom  = (100 * b.thNom  / denom).toFixed(1);
        const pThV  = (100 * b.thViab / denom).toFixed(1);
        const pMir  = (100 * b.thMir  / denom).toFixed(1);
        const pTkV  = (100 * b.tkViab / denom).toFixed(1);
        const cTh   = (b.thCE / denom).toFixed(2);
        const cTk   = (b.tkCE / denom).toFixed(2);
        const pSurv = (100 * b.tkSurv / denom).toFixed(1);
        csvLines.push(`"${ARCH_NAMES[i]}",${activeChProfile},${psiB.toFixed(4)},${Math.round(synergyHaircut * 100)},${waveChk ? 1 : 0},${fireChk ? 1 : 0},${lambdaVal.toFixed(2)},${b.n},${pNom},${pThV},${pMir},${pTkV},${cTh},${cTk},${pSurv}`);
        return { name: ARCH_NAMES[i], n: b.n, pNom, pThV, pMir, pTkV, cTh, cTk, pSurv };
      });

      return { buckets, rows, csvText: csvLines.join("\n") };
    }

    return {
      CH_PROFILES,
      syncChProfileAndSdgWeights,
      setDcConditionality,
      getDcConditionality,
      setSynergyHaircut,
      getSynergyHaircut,
      getActiveProfileId,
      getActiveProfileSpec,
      computeChDcWedge,
      effShockMult,
      runSingleAuction,
      evalContractZones,
      computeOutturnSeries,
      getMcHomotopySeries,
      evalPersonaEnsembleRate,
      evalShockEnvelopeSeries,
      runMonteCarloSimulation
    };
  }

  const IGW_CLEARINGHOUSE_CORE = {
    ASM_META,
    H_RAW,
    RAW_SUM,
    C_CASH_YR3,
    C_HELP,
    U_CRIT_2026,
    SHOCK_MULT_THIN,
    SHOCK_MULT_THICK,
    SHOCK_SHORT_LBL,
    CONTRACTS,
    PRESET_META,
    PRESETS,
    ARCH_NAMES,
    mulberry32,
    getMcCohortPool,
    cloneAgents,
    rebalanceAgentSimplex,
    computePersonaMeans,
    createClearinghouseEngine
  };

  root.IGW_CLEARINGHOUSE_CORE = IGW_CLEARINGHOUSE_CORE;
  if (typeof module !== "undefined" && module.exports) {
    module.exports = IGW_CLEARINGHOUSE_CORE;
  }
})(typeof globalThis !== "undefined" ? globalThis : this);
