/* Layer 2 Pure Mathematical & Accounting Core for the IGWelfare Policy Mirage Explorer.
 * Zero DOM calls (no document.* / window.*) and zero HTML/SVG string templates.
 */
(function(root) {
  "use strict";

  function createMirageEngine(payloads) {

  const PROFILE_SPECS = payloads.profileSpecs;
  const CH_SPEC = payloads.channelImpacts;
  const ERA_SPEC = payloads.eraCatalog || { eraPresetOrder: [], eras: [], historicalCatalogRows: [], switchingCostsByCodeNum: {} };
  const POP_W = [0.160, 0.240, 0.259, 0.341]; // Default 4-region weights
  const DT = 3.0, SCALE_DT = 0.6, JR = 16, J_MAX = 24;
  const YEARS = [];
  for (let y = 2023; y <= 2065; y++) YEARS.push(y);
  const T_LEN = YEARS.length; // 43 years (2023..2065)

  // Exact PCHIP interpolation on [2023, 2024, 2025, 2026] -> [38.8, 41.2, 41.8, 41.3]
  const DEBT_HIST_MAP = { 2023: 38.8, 2024: 41.2, 2025: 41.8, 2026: 41.3 };
  const DEBT_B0 = YEARS.map(y => {
    if (y <= 2026) return DEBT_HIST_MAP[y];
    const tp = (y - 2026.0) / (2065.0 - 2026.0);
    return 41.3 + 48.0 * tp + 110.7 * Math.pow(tp, 2.35);
  });
  const TAX_B0 = YEARS.map(y => 22.0 + 6.2 * Math.pow(Math.max(0.0, (y - 2026.0) / 60.0), 1.20));
  const GDP_B  = YEARS.map(y => 452.2 * Math.pow(1.019, y - 2026.0));

  // Discount vectors anchored at 2024
  const DISC_25 = YEARS.map(y => Math.pow(1.025, -Math.max(0.0, y - 2024.0)));
  const DISC_80 = YEARS.map(y => Math.pow(1.080, -Math.max(0.0, y - 2024.0)));
  const DISC_SRTP = YEARS.map(y => {
    if (y <= 2024) return 1.0;
    if (y <= 2054) return Math.pow(1.020, -(y - 2024.0));
    return Math.pow(1.020, -30.0) * Math.pow(1.015, -(y - 2054.0));
  });

  function evalDoc3Surf(D, T) {
    const dEx = Math.max(0.0, D - 42.0);
    const tEx = Math.max(0.0, T - 22.0);
    return -0.045 * dEx - 0.00032 * dEx * dEx - 0.920 * (T - 22.0) - 0.038 * tEx * tEx;
  }
  const CE_SURF_B0 = YEARS.map((_, i) => evalDoc3Surf(DEBT_B0[i], TAX_B0[i]));

  // Canonical 18 Commitments (Convention-2 Catalog + Symmetric Reform Meanings)
  // state s_i in {-1 (2024-26 Shock), 0 (Off), +1 (Symmetric Positive Reform)}:
  // Notice: actual Convention-2 dial u_i = (-s_i) * refDir!
  //   - When user selects "Shock", q_act = +1 -> u_i = refDir (reproduces 2024-26 shock!).
  //   - When user selects "+Reform", q_act = -1 -> u_i = -refDir (reproduces symmetric positive investment!).
  const RAW_CATALOG = [
    // --- BLOCK A: C01..C20 ANNOUNCED CAMPAIGN / MANIFESTO COMMITMENTS ---
    { codeNum: 1,  code: "C01", grp: "Announced", lane: 2, cat: 2, claimed: 2.90, mirageSign: -1.00, tau: 5.5,  refDir: -1, posOnly: false, isCore13: true,  skillEmig: 0.005, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Landlord Interest Deductibility",       reformLbl: "Owner-Occupier Neutrality & LVR Cool",
      aliases: ["c01", "landlord", "deductibility"] },
    { codeNum: 2,  code: "C02", grp: "Announced", lane: 3, cat: 1, claimed: 1.50, mirageSign: +1.00, tau: 4.5,  refDir: -1, posOnly: false, isCore13: true,  skillEmig: 0.010, metroEmig: 0.022, pairScale: 1.0,
      shockLbl: "Core Public Service Redundancies",      reformLbl: "Stabilize Analytical & Regional Delivery",
      aliases: ["c02", "pubsec", "layoffs"] },
    { codeNum: 3,  code: "C03", grp: "Announced", lane: 1, cat: 1, claimed: 0.55, mirageSign: +1.00, tau: 10.5, refDir: -1, posOnly: false, isCore13: true,  skillEmig: 0.008, metroEmig: 0.000, pairScale: 0.5,
      shockLbl: "2yo ECE Repeal & FamilyBoost Friction", reformLbl: "Universal Age-2 ECE Fee Removal",
      aliases: ["c03", "ece2yo", "familyboost"] },
    { codeNum: 4,  code: "C04", grp: "Announced", lane: 1, cat: 1, claimed: 0.85, mirageSign: +1.00, tau: 6.5,  refDir: -1, posOnly: false, isCore13: true,  skillEmig: 0.020, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "First-Year Fees-Free Repeal",           reformLbl: "Targeted Apprenticeship & STEM Entry",
      aliases: ["c04", "tertiary", "feesfree"] },
    { codeNum: 5,  code: "C05", grp: "Announced", lane: 1, cat: 1, claimed: 0.30, mirageSign: +1.00, tau: 8.0,  refDir: -1, posOnly: false, isCore13: true,  skillEmig: 0.000, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Tobacco Cut & Smokefree Repeal",        reformLbl: "Generational Smokefree Endgame",
      aliases: ["c05", "tobacco", "smokefree"] },
    { codeNum: 6,  code: "C06", grp: "Announced", lane: 4, cat: 2, claimed: 14.70, mirageSign: -1.00, tau: 3.5, refDir: +1, posOnly: false, isCore13: true,  skillEmig: 0.000, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Working-Age Tax Threshold Relief",      reformLbl: "Revenue-Paired Progressive Tax Base",
      aliases: ["c06", "taxcut", "brackets"] },
    { codeNum: 7,  code: "C07", grp: "Announced", lane: 3, cat: 3, claimed: 4.40, mirageSign: +0.08, tau: 6.0,  refDir: +1, posOnly: false, isCore13: true,  skillEmig: 0.000, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Active Investor Plus Visa Inflow",      reformLbl: "Productive Venture Visa Screen",
      aliases: ["c07", "aip", "visa"] },
    { codeNum: 8,  code: "C08", grp: "Announced", lane: 3, cat: 3, claimed: 1.70, mirageSign: -1.00, tau: 4.5,  refDir: +1, posOnly: false, isCore13: true,  skillEmig: 0.000, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "20% Immediate Asset Expensing",         reformLbl: "Targeted R&D & Clean-Plant Expensing",
      aliases: ["c08", "expensing", "investboost"] },
    { codeNum: 9,  code: "C09", grp: "Announced", lane: 1, cat: 1, claimed: 0.75, mirageSign: +1.00, tau: 9.0,  refDir: -1, posOnly: false, isCore13: true,  skillEmig: 0.025, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Teacher & Kaiako Pay Compression",      reformLbl: "Trans-Tasman Educator Pay Parity",
      aliases: ["c09", "teacher", "kaiako"] },
    { codeNum: 10, code: "C10", grp: "Announced", lane: 2, cat: 1, claimed: 1.20, mirageSign: +0.80, tau: 7.0,  refDir: -1, posOnly: false, isCore13: false, skillEmig: 0.018, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Three Waters Repeal & Rates Cap",       reformLbl: "Ring-Fenced National Water Balance Sheet",
      aliases: ["c10", "water", "3waters"] },
    { codeNum: 11, code: "C11", grp: "Announced", lane: 3, cat: 1, claimed: 0.45, mirageSign: +0.45, tau: 5.0,  refDir: -1, posOnly: false, isCore13: false, skillEmig: 0.000, metroEmig: 0.000, pairScale: 0.5,
      shockLbl: "Clean Car EV Feebate Repeal",           reformLbl: "Distributed EV & Clean Exergy Feebate",
      aliases: ["c11", "ev", "cleancar"] },
    { codeNum: 12, code: "C12", grp: "Proposal",  lane: 1, cat: 2, claimed: 1.60, claimedPos: 1.60, mirageSign: -1.00, miragePosSign: -1.00, tau: 6.5, tauPos: 9.5, refDir: -1, posOnly: false, isCore13: false, skillEmig: 0.005, metroEmig: 0.000, pairScale: 0.5,
      shockLbl: "NZ First $5k Work-Tested Baby Bonus",   reformLbl: "Iso-Budget ($400M/yr) Age-20 Youth Launch",
      aliases: ["c12", "kiwikids", "babybonus", "nzfirst5k"] },

    // --- BLOCK B: C21..C40 UNANNOUNCED, URGENCY & OPERATIONAL SHOCKS ---
    { codeNum: 21, code: "C21", grp: "Unannounced", lane: 3, cat: 1, claimed: 0.30, mirageSign: +1.00, tau: 5.5,  refDir: -1, posOnly: false, isCore13: true,  skillEmig: 0.035, metroEmig: 0.000, pairScale: 0.5,
      shockLbl: "Callaghan Innovation Abolition",        reformLbl: "Translational Deep-Tech Commercialization",
      aliases: ["c21", "callaghan"] },
    { codeNum: 22, code: "C22", grp: "Unannounced", lane: 3, cat: 1, claimed: 0.35, mirageSign: +1.00, tau: 9.5,  refDir: -1, posOnly: false, isCore13: true,  skillEmig: 0.050, metroEmig: 0.000, pairScale: 0.5,
      shockLbl: "Marsden & Endeavour Science Cuts",      reformLbl: "Frontier Marsden + CRI Lab Buildout",
      aliases: ["c22", "marsden", "endeavour", "science"] },
    { codeNum: 23, code: "C23", grp: "Unannounced", lane: 3, cat: 1, claimed: 0.80, mirageSign: +0.35, tau: 5.5,  refDir: -1, posOnly: false, isCore13: true,  skillEmig: 0.045, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "iReX Ferry & Port Civil Cancellation",  reformLbl: "Rail-Enabled Cook Strait Corridor",
      aliases: ["c23", "irex", "ferry", "ports"] },
    { codeNum: 24, code: "C24", grp: "Unannounced", lane: 1, cat: 1, claimed: 0.55, mirageSign: +1.00, tau: 6.5,  refDir: -1, posOnly: false, isCore13: true,  skillEmig: 0.055, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Dunedin Hospital & Clinical Freeze",    reformLbl: "Full Acute Clinical & Hospital Build",
      aliases: ["c24", "dunedin", "hospital"] },
    { codeNum: 25, code: "C25", grp: "Unannounced", lane: 1, cat: 1, claimed: 0.85, mirageSign: +1.00, tau: 9.5,  refDir: -1, posOnly: false, isCore13: true,  skillEmig: 0.025, metroEmig: 0.000, pairScale: 0.5,
      shockLbl: "Urgent Repeal of 33 Pay Equity Claims", reformLbl: "Care Pay Equity & OT Prevention",
      aliases: ["c25", "payequity"] },
    { codeNum: 26, code: "C26", grp: "Unannounced", lane: 1, cat: 1, claimed: 0.52, mirageSign: +0.86, tau: 8.5,  refDir: -1, posOnly: false, isCore13: false, skillEmig: 0.002, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Ka Ora, Ka Ako $3 Lunch Outsourcing",   reformLbl: "Universal Hot School Meals & Local Kai",
      aliases: ["c26", "lunches", "schoollunch", "koka", "compass"] },
    { codeNum: 27, code: "C27", grp: "Unannounced", lane: 2, cat: 1, claimed: 1.30, mirageSign: +1.00, tau: 9.0,  refDir: -1, posOnly: false, isCore13: true,  skillEmig: 0.030, metroEmig: 0.000, pairScale: 0.5,
      shockLbl: "Kainga Ora Housing Freeze & Trades Bust",reformLbl: "Counter-Cyclical Public Housing Pipeline",
      aliases: ["c27", "kaingaora", "socialhousing", "ara"] },
    { codeNum: 28, code: "C28", grp: "Unannounced", lane: 2, cat: 1, claimed: 1.30, mirageSign: +1.00, tau: 11.5, refDir: -1, posOnly: false, isCore13: true,  skillEmig: 0.008, metroEmig: 0.000, pairScale: 0.5,
      shockLbl: "KiwiSaver Govt Match Halving",          reformLbl: "Matched Youth & Low-Income KiwiSaver",
      aliases: ["c28", "kiwisaver"] },
    { codeNum: 29, code: "C29", grp: "Unannounced", lane: 2, cat: 1, claimed: 0.35, mirageSign: +1.00, tau: 8.5,  refDir: -1, posOnly: false, isCore13: false, skillEmig: 0.005, metroEmig: 0.018, pairScale: 1.0,
      shockLbl: "Grassroots Arts, Sport & Civic Cuts",   reformLbl: "Doc 1E Joiner Passport & Creative Hubs",
      aliases: ["c29", "civic", "arts", "wcc", "doc1e"] },
    { codeNum: 30, code: "C30", grp: "Unannounced", lane: 2, cat: 1, claimed: 3.20, mirageSign: +1.00, tau: 6.5,  refDir: -1, posOnly: false, isCore13: false, skillEmig: 0.010, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Distressed Network/Grid Privatization", reformLbl: "Ostrom Public Grid Turnaround",
      aliases: ["c30", "privatize", "grid", "caruna"] },
        { codeNum: 31, code: "C31", grp: "Unannounced", lane: 3, cat: 1, claimed: 0.42, mirageSign: +0.88, tau: 11.5, refDir: -1, posOnly: false, isCore13: false, skillEmig: 0.032, metroEmig: 0.010, pairScale: 0.5,
      shockLbl: "NIWA Restructuring & Telemetry Cuts",   reformLbl: "Open Earth Telemetry & Field Science",
      aliases: ["c31", "niwa", "telemetry", "cri", "esnz"] },
    { codeNum: 32, code: "C32", grp: "Unannounced", lane: 2, cat: 1, claimed: 0.48, mirageSign: +0.85, tau: 7.5,  refDir: -1, posOnly: false, isCore13: false, skillEmig: 0.006, metroEmig: 0.010, pairScale: 0.5,
      shockLbl: "LGWM Dissolution & Cycleway Freeze",    reformLbl: "Paneke Poneke Cycleways & Safe Streets",
      aliases: ["c32", "cycleways", "paneke", "lgwm", "bikes"] },
    { codeNum: 34, code: "C34", grp: "Unannounced", lane: 2, cat: 1, claimed: 0.08, claimedPos: 1.66, mirageSign: +0.95, miragePosSign: -1.00, tau: 6.5, tauPos: 8.5, refDir: -1, posOnly: false, isCore13: false, skillEmig: 0.004, metroEmig: 0.004, pairScale: 0.5,
      shockLbl: "$100k Charitable Donation Credit Cap",  reformLbl: "50% Donation Tax Credit & 5-Yr Carry-Forward",
      aliases: ["c34", "charitycap", "donations", "bloomsbury", "philanthropy"] },

    // --- BLOCK C: C41..C50 BEHAVIORAL & HYPERBOLICALLY DISCOUNTED POLICY WEDGES ---
    { codeNum: 41, code: "C41", grp: "Behavioral", lane: 2, cat: 1, claimed: 0.90, mirageSign: +1.00, tau: 11.0, refDir: -1, posOnly: false, isCore13: false, skillEmig: 0.012, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Hyperbolic Asset-Sweating & Ordeal Trap",reformLbl: "Statutory Asset Renewal & Auto-Enrollment",
      aliases: ["c41", "hyperbolic", "ordeal", "maintenance"] },

    // --- BLOCK D: C51..C70 CLIMATE, BIOPHYSICAL EXERGY & PARIS NDC ---
    { codeNum: 51, code: "C51", grp: "Climate", lane: 3, cat: 1, claimed: 0.50, mirageSign: +0.45, tau: 6.0,  refDir: -1, posOnly: false, isCore13: false, skillEmig: 0.005, metroEmig: 0.000, pairScale: 0.5,
      shockLbl: "Paris NDC Shortfall & Offshore Liability", reformLbl: "CERF Electrification & Domestic Sink",
      aliases: ["c51", "ndc", "paris", "cerf"] },

    // --- BLOCK E: C71..C90 CONSTRUCTIVE SS1 & SS2 PILLARS (+50 from legacy C21..C28) ---
    { codeNum: 71, code: "C71", grp: "SS1", lane: 1, cat: 1, claimed: 5.20, mirageSign: +1.00, tau: 11.0, refDir: -1, posOnly: true, isCore13: false, skillEmig: 0.000, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Baseline ECE Only (22% Corner Trap)",    reformLbl: "[SS1 L1] First-2000-Days Universal ECE & Farm-to-ECE",
      aliases: ["c71", "ece2000", "farm2ece", "korowai"] },
    { codeNum: 72, code: "C72", grp: "SS1", lane: 1, cat: 1, claimed: 3.20, mirageSign: +1.00, tau: 9.5,  refDir: -1, posOnly: true, isCore13: false, skillEmig: 0.000, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Unmentored Adol. Fade-Out (delta=0.22)", reformLbl: "[SS1 L1] Tuakana-Teina, Montessori & FYI Mentoring",
      aliases: ["c72", "tuakana", "mentoring", "erdkinder", "fyi"] },
    { codeNum: 73, code: "C73", grp: "SS1", lane: 2, cat: 1, claimed: 6.40, mirageSign: -0.58, tau: 8.0,  refDir: -1, posOnly: true, isCore13: false, skillEmig: 0.000, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Untaxed 1.6T Land Hoarding Skew",        reformLbl: "[SS1 L2] 1.5% Land & 25% Estate Tax Rebalance (Cool Q_k)",
      aliases: ["c73", "landtax", "estatetax", "rebalance"] },
    { codeNum: 74, code: "C74", grp: "SS1", lane: 2, cat: 1, claimed: 3.80, mirageSign: +0.85, tau: 10.0, refDir: -1, posOnly: true, isCore13: false, skillEmig: 0.025, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "No Age-20 Endowment (20% LVR Cliff)",    reformLbl: "[SS1 L2] Universal Age-20 Youth Capital Grant (E)",
      aliases: ["c74", "youthgrant", "endowment"] },
    { codeNum: 75, code: "C75", grp: "SS1", lane: 2, cat: 1, claimed: 2.20, mirageSign: +0.75, tau: 6.0,  refDir: -1, posOnly: true, isCore13: false, skillEmig: 0.000, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Unbuffered Regional Cost Squeeze",       reformLbl: "[SS1 L2] Income × Geography Bridge (85% Retired in SS2)",
      aliases: ["c75", "geotransfer", "geobridge"] },
    { codeNum: 76, code: "C76", grp: "SS1", lane: 3, cat: 1, claimed: 3.40, mirageSign: +0.35, tau: 9.5,  refDir: -1, posOnly: true, isCore13: false, skillEmig: 0.020, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Passive Rent Skew (z_l > z_h)",          reformLbl: "[SS1 L3] Productive z_h Firm Shift & Food-Hub Procurement",
      aliases: ["c76", "zhbuilders", "foodhubs", "growthnz"] },
    { codeNum: 77, code: "C77", grp: "SS2", lane: 4, cat: 1, claimed: 4.00, mirageSign: -0.10, tau: 12.0, refDir: -1, posOnly: true, isCore13: false, skillEmig: 0.000, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "No Statutory 50/50 Sinking Fund",        reformLbl: "[SS2 L4] 2050 50/50 Debt-Sinking (-60 bps) & 1.65x Infra",
      aliases: ["c77", "debtsink", "infra5050"] },
    { codeNum: 78, code: "C78", grp: "SS2", lane: 4, cat: 1, claimed: 4.60, mirageSign: +0.15, tau: 13.5, refDir: -1, posOnly: true, isCore13: false, skillEmig: 0.000, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Solve-Debt-First: Raise NZ Super to 70", reformLbl: "[SS2 L4] -3.75pp PAYE Cut (18.25%) & Super Age-64 Kuia Care",
      aliases: ["c78", "super64", "payecut", "kuia"] },
    // --- BLOCK F: C33 SOVEREIGN SECURITY & GEOPOLITICAL BOUNDARY ---
{ codeNum: 33, code: "C33", grp: "Unannounced", lane: 4, cat: 1, claimed: 8.00, mirageSign: -1.00, tau: 3.0,  refDir: +1, posOnly: false, isCore13: false, skillEmig: 0.000, metroEmig: 0.000, pairScale: 1.0,
      shockLbl: "Unfunded 3.0% GDP Defence Posture",     reformLbl: "Onshore Dual-Use Civil/Maritime Resilience",
      aliases: ["c33", "defence", "defense", "nato"] }
  ];
  const PERSIST_META = {"1": {"arch": "STAT_TAX", "sustShare": 0.55, "decayRate": 0.35, "hystMult": 1.0}, "2": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.16, "hystMult": 1.12}, "3": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.14, "hystMult": 1.1}, "4": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.16, "hystMult": 1.08}, "5": {"arch": "EXCISE", "sustShare": 0.45, "decayRate": 0.14, "hystMult": 1.05}, "6": {"arch": "STAT_TAX", "sustShare": 0.55, "decayRate": 0.35, "hystMult": 1.0}, "7": {"arch": "STAT_TAX", "sustShare": 0.25, "decayRate": 0.25, "hystMult": 1.0}, "8": {"arch": "STAT_TAX", "sustShare": 0.55, "decayRate": 0.3, "hystMult": 1.0}, "9": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.15, "hystMult": 1.18}, "10": {"arch": "CAPEX_OM", "sustShare": 0.3, "decayRate": 0.06, "hystMult": 1.05}, "11": {"arch": "CAPEX_OM", "sustShare": 0.25, "decayRate": 0.1, "hystMult": 1.0}, "21": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.18, "hystMult": 1.22}, "22": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.14, "hystMult": 1.25}, "23": {"arch": "CAPEX_OM", "sustShare": 0.22, "decayRate": 0.05, "hystMult": 1.15}, "24": {"arch": "CAPEX_OM", "sustShare": 0.55, "decayRate": 0.14, "hystMult": 1.2}, "25": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.15, "hystMult": 1.18}, "26": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.18, "hystMult": 1.12}, "27": {"arch": "CAPEX_OM", "sustShare": 0.35, "decayRate": 0.06, "hystMult": 1.1}, "28": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.12, "hystMult": 1.05}, "29": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.16, "hystMult": 1.18}, "30": {"arch": "STAT_TAX", "sustShare": 0.0, "decayRate": 0.02, "hystMult": 1.0}, "31": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.12, "hystMult": 1.3}, "41": {"arch": "CAPEX_OM", "sustShare": 0.35, "decayRate": 0.08, "hystMult": 1.08}, "51": {"arch": "CAPEX_OM", "sustShare": 0.25, "decayRate": 0.08, "hystMult": 1.05}, "71": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.12, "hystMult": 1.15}, "72": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.14, "hystMult": 1.15}, "73": {"arch": "STAT_TAX", "sustShare": 0.85, "decayRate": 0.3, "hystMult": 1.0}, "74": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.12, "hystMult": 1.1}, "75": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.22, "hystMult": 1.05}, "76": {"arch": "STAT_TAX", "sustShare": 0.5, "decayRate": 0.15, "hystMult": 1.1}, "77": {"arch": "SS2_SCHED", "sustShare": 1.0, "decayRate": 0.08, "hystMult": 1.0}, "78": {"arch": "SS2_SCHED", "sustShare": 1.0, "decayRate": 0.2, "hystMult": 1.0}, "12": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.14, "hystMult": 1.1}, "32": {"arch": "CAPEX_OM", "sustShare": 0.35, "decayRate": 0.06, "hystMult": 1.12}, "34": {"arch": "STAT_TAX", "sustShare": 1.0, "decayRate": 0.18, "hystMult": 1.15}, "33": {"arch": "OPEX", "sustShare": 1.0, "decayRate": 0.2, "hystMult": 1.0}};
  const HIST_RAW_ROWS = Array.isArray(ERA_SPEC.historicalCatalogRows) ? ERA_SPEC.historicalCatalogRows : [];
  const ALL_RAW_CATALOG = RAW_CATALOG.concat(HIST_RAW_ROWS);
  const SW_BY_CODE = ERA_SPEC.switchingCostsByCodeNum || {};
  const CODE_TO_POS = {};
  const CATALOG = ALL_RAW_CATALOG.map((item, pos) => {
    CODE_TO_POS[item.codeNum] = pos;
    const pm = PERSIST_META[String(item.codeNum)] || {
      arch: item.arch || "OPEX",
      sustShare: (item.sustShare !== undefined) ? item.sustShare : 1.0,
      decayRate: (item.decayRate !== undefined) ? item.decayRate : 0.14,
      hystMult: (item.hystMult !== undefined) ? item.hystMult : 1.0
    };
    const sw = SW_BY_CODE[String(item.codeNum)] || {
      startupSunkB: 0.0,
      windDownSunkB: 0.0,
      windDownFte: 0.0,
      churnRatchet: 0.0,
      sourceNote: ""
    };
    const constructiveOrient = -item.refDir;
    return Object.assign({ pos, idx: pos + 1, constructiveOrient, switchingCost: sw }, pm, item);
  });
  function uByCode(vec, cnum) {
    const p = CODE_TO_POS[cnum];
    return (p === undefined) ? 0.0 : (vec[p] || 0.0);
  }

  const LANE_META = {
    1: { id: 1, short: "Lane 1: Health, ECE, Kai & Edu",  full: "1. Children, Lunches, Health & Education" },
    2: { id: 2, short: "Lane 2: Housing, KO, KS & Civic", full: "2. Housing, Kainga Ora, Water & Civic" },
    3: { id: 3, short: "Lane 3: Sci, Ferries & NDC/EV",   full: "3. Callaghan, Marsden, Infra & Climate" },
    4: { id: 4, short: "Lane 4: Tax, Defence & Harvest",  full: "4. Working-Age Tax, Defence & Solvency" }
  };

  const SJ_BASE = [];
  for (let j = 0; j < J_MAX - 1; j++) {
    SJ_BASE.push(0.995 + (0.695 - 0.995) * (j / (J_MAX - 2)));
  }

  function dot4(a, b) { return a[0]*b[0] + a[1]*b[1] + a[2]*b[2] + a[3]*b[3]; }
  function reformWtCheck(uV) { let s=0, r=0; for(let i=0;i<CATALOG.length;i++){ const q=uV[i]*CATALOG[i].refDir; if(q>0) s+=Math.abs(uV[i])*CATALOG[i].claimed; else if(q<0) r+=Math.abs(uV[i])*CATALOG[i].claimed; } return r > s; }

  function composePolicyBundle(uVecIn, isReanchor, profileTagOpt) {
    const uPad = CATALOG.map((_, i) => (uVecIn && uVecIn[i] !== undefined ? Number(uVecIn[i]) || 0.0 : 0.0));
    const eff = uPad.map((u, i) => (CATALOG[i].isCore13 ? u * 0.5915 : u));
    const eC = cn => uByCode(eff, cn);

    let debtAdd = 0.0, tauLAdd = 0.0, tauKAdd = 0.0, lamAdd = 0.0;
    let vAbrSkillAdd = 0.0, upsHAdd = 0.0, cohAdd = 0.0, rsprAdd = 0.0, ndcAdd = 0.0, epsEAdd = 0.0;
    let sjMult = 1.0, G1Mult = 1.0, G2Mult = 1.0, gbarMult = 1.0, ygMult = 1.0, mentMult = 1.0, alpIMult = 1.0;
    let dhcMult = 1.0, hospMult = 1.0, morbidAdd = 0.0, adolMult = 1.0;

    const muRatesAdd = [0, 0, 0, 0], QMult = [1, 1, 1, 1], wMult = [1, 1, 1, 1];
    const ebarMult = [1, 1, 1, 1], ebarAdd = [0, 0, 0, 0], pubsecHaz = [0, 0, 0, 0];
    const zflMult = [1, 1, 1, 1], zfhMult = [1, 1, 1, 1], zhRegMult = [1, 1, 1, 1], vAbrRegAdd = [0, 0, 0, 0];

    if (!isReanchor) {
      // WAVE_2B_CHANNEL_IMPACTS_START (Synchronized from profiles/NZ_Dunedin1972/policies/commitment_channel_impacts.csv)
      const GP = CH_SPEC.gates;
      const metroWt4 = [GP.Metro_Emig_Wt_Rural, GP.Metro_Emig_Wt_Small, GP.Metro_Emig_Wt_Large, GP.Metro_Emig_Wt_Primate];
      for (let i = 0; i < CATALOG.length; i++) {
        const c = CATALOG[i];
        if (c.codeNum < 70 || c.codeNum >= 101) {
          vAbrSkillAdd -= eff[i] * c.skillEmig;
          if (c.codeNum !== 29 && c.metroEmig > 0) {
            for (let k = 0; k < 4; k++) vAbrRegAdd[k] -= eff[i] * c.metroEmig * metroWt4[k];
          }
        }
      }
      const u06 = eC(6), u11 = eC(11), u33 = eC(33), u51 = eC(51);
      const u71 = eC(71), u72 = eC(72), u73 = eC(73), u74 = eC(74), u75 = eC(75), u76 = eC(76), u77 = eC(77), u78 = eC(78);
      const st1 = 0.5 * (Math.max(0.0, u71) + Math.max(0.0, u72));
      const st2 = 0.5 * (Math.max(0.0, u73) + Math.max(0.0, u74));
      const srcVal = { 91: Math.max(0.0, u71) * Math.max(0.0, u72), 92: Math.max(0.0, u73) * Math.max(0.0, u74) * (1.0 + GP.W2_C75_Boost_Coeff * Math.max(0.0, u75)), 93: st1 * st2 * Math.max(0.0, u76), 94: st1 * Math.max(0.0, u76) * 0.5 * (Math.max(0.0, u77) + Math.max(0.0, u78)) };
      for (let i = 0; i < CATALOG.length; i++) srcVal[CATALOG[i].codeNum] = eff[i];
      const cleanExergy = Math.max(0.0, 0.5 * Math.max(0.0, u11) + 0.5 * Math.max(0.0, u51));
      const c06p = (u06 > 0) ? (1.0 - GP.C06_C73_TaxPersist_Offset * Math.min(1.0, Math.max(0.0, u73))) : 1.0;
      const gateMap = {
        none: 1.0,
        c06_persist: c06p,
        c06_debt: GP.C06_SunkDebt_BaseShare + (1.0 - GP.C06_SunkDebt_BaseShare) * c06p,
        ndc_pay: 0.5,
        ndc_def: 0.5,
        w1_scale: 1.0,
        kuia_scale: 1.0,
        c78_georet: (0.0311 + GP.C78_GeoRetire_PAYE_Bonus * Math.max(0.0, u75) * Math.max(0.0, u76)) / 0.0311,
        def_fx_pos: Math.max(0.0, 1.0 - GP.C33_CleanExergy_FX_Shield * cleanExergy),
        def_tax_pos: (u33 > 0) ? ((u33 * 0.0175 - GP.C33_CleanExergy_Tax_Offset * cleanExergy) / (u33 * 0.0175)) : 1.0
      };
      const scBox = { debt_add:0, tau_l_add:0, tau_k_add:0, lam_add:0, v_abr_s_add:0, ups_h_add:0, coh_add:0, rspr_add:0, ndc_add:0, eps_e_add:0, sj_mult:1, G1_mult:1, G2_mult:1, gbar_mult:1, yg_mult:1, ment_mult:1, alpI_mult:1, dhc_mult:1, hosp_mult:1, morb_add:0, adol_mult:1 };
      const vecBox = { mu_wed_add:muRatesAdd, Q_mult:QMult, w_mult:wMult, ebar_mult:ebarMult, ebar_add:ebarAdd, pubsec_haz:pubsecHaz, zfl_mult:zflMult, zfh_mult:zfhMult, zh_reg_mult:zhRegMult, v_abr_r_add:vAbrRegAdd };
      for (let r = 0; r < CH_SPEC.rows.length; r++) {
        const [scode, sb, ch, op, fl, c4, grule] = CH_SPEC.rows[r];
        const u = srcVal[scode] || 0.0;
        let act = 0.0;
        if (sb === 0) { if (Math.abs(u) === 0.0) continue; act = u; }
        else if (sb > 0) { if (u <= 0.0) continue; act = u; }
        else { if (u >= 0.0) continue; act = -u; }
        const effAct = act * (gateMap[grule] !== undefined ? gateMap[grule] : 1.0);
        if (vecBox[ch] !== undefined) {
          const arr = vecBox[ch];
          for (let k = 0; k < 4; k++) {
            if (op === 1) arr[k] += effAct * c4[k];
            else {
              const fac = 1.0 + effAct * c4[k];
              arr[k] *= (fl !== null) ? Math.max(fl, fac) : fac;
            }
          }
        } else {
          const c0 = c4[0];
          if (op === 1) scBox[ch] += effAct * c0;
          else if (op === 2) {
            const fac = 1.0 + effAct * c0;
            scBox[ch] *= (fl !== null) ? Math.max(fl, fac) : fac;
          } else {
            const fac = 1.0 + effAct * c0;
            scBox[ch] *= Math.pow((fl !== null) ? Math.max(fl, fac) : fac, SCALE_DT);
          }
        }
      }
      debtAdd += scBox.debt_add; tauLAdd += scBox.tau_l_add; tauKAdd += scBox.tau_k_add; lamAdd += scBox.lam_add;
      vAbrSkillAdd += scBox.v_abr_s_add; upsHAdd += scBox.ups_h_add; cohAdd += scBox.coh_add; rsprAdd += scBox.rspr_add;
      ndcAdd += scBox.ndc_add; epsEAdd += scBox.eps_e_add; sjMult *= scBox.sj_mult; G1Mult *= scBox.G1_mult;
      G2Mult *= scBox.G2_mult; gbarMult *= scBox.gbar_mult; ygMult *= scBox.yg_mult; mentMult *= scBox.ment_mult;
      alpIMult *= scBox.alpI_mult; dhcMult *= scBox.dhc_mult; hospMult *= scBox.hosp_mult; morbidAdd += scBox.morb_add;
      adolMult *= scBox.adol_mult;
      // WAVE_2B_CHANNEL_IMPACTS_END
      // WAVE_NS4_DC_BUNDLE_WEDGE_START
      const dcCfg = resolveDcConfigJS(profileTagOpt || "Dunedin_22");
      if (dcCfg.active) {
        const unbN = (1.0 - dcCfg.phiN) * dcCfg.dcSS2N;
        const unbS = (1.0 - dcCfg.phiS) * dcCfg.dcSS2S;
        const bckN = dcCfg.phiN * dcCfg.dcSS2N;
        const bckS = dcCfg.phiS * dcCfg.dcSS2S;
        const congHvdc = Math.max(0.0, unbN + 0.35 * bckN - 0.45 * bckS);
        const wNodeN4 = [dcCfg.rn, 1.0, dcCfg.ln, 1.0];
        const wNodeS4 = [1.0 - dcCfg.rn, 0.0, 1.0 - dcCfg.ln, 0.0];
        const ebarN  = 0.042 * unbN + 0.028 * congHvdc - 0.008 * bckN;
        const ebarS  = 0.036 * unbS + 0.012 * congHvdc - 0.010 * bckS;
        const ratesN = 0.018 * unbN + 0.014 * congHvdc - 0.003 * bckN;
        const ratesS = 0.015 * unbS + 0.005 * congHvdc - 0.004 * bckS;
        for (let k = 0; k < 4; k++) {
          ebarAdd[k]    += wNodeN4[k] * ebarN  + wNodeS4[k] * ebarS;
          muRatesAdd[k] += wNodeN4[k] * ratesN + wNodeS4[k] * ratesS;
          zhRegMult[k]  *= (1.0 + wNodeN4[k] * (0.14 * bckN - 0.10 * unbN) + wNodeS4[k] * (0.16 * bckS - 0.08 * unbS));
        }
        rsprAdd += 0.012 * (unbN + unbS) + 0.008 * congHvdc - 0.0025 * (bckN + bckS);
      }
      // WAVE_NS4_DC_BUNDLE_WEDGE_END
    }

    const QBase = [1.03, 1.37, 2.00, 3.02];
    const wBase = [0.85, 0.93, 1.05, 1.18];
    const eBase = [0.048, 0.036, 0.022, 0.016];
    const zflBase = [0.70, 0.75, 0.83, 0.90];
    const zhRef = [1.15, 1.28, 1.50, 1.75];

    const P = {
      Debt_to_GDP_Init: 0.405 + debtAdd,
      tau_l: Math.max(0.05, 0.220 + tauLAdd),
      tau_k: Math.max(0.05, 0.250 + tauKAdd),
      lambda_col: Math.max(1.10, 1.800 + lamAdd),
      V_Abroad_SkillPrem_Shift: vAbrSkillAdd,
      upsilon_h: 0.0095 + upsHAdd,
      mu_rates_wedge_vec: [0,1,2,3].map(k => Math.max(-0.02, muRatesAdd[k])),
      Q_base: QBase,
      Q_k_vec: [0,1,2,3].map(k => QBase[k] * QMult[k]),
      w_k_vec: [0,1,2,3].map(k => wBase[k] * wMult[k]),
      ebar_k_vec: [0,1,2,3].map(k => Math.max(0.004, eBase[k] * ebarMult[k] + ebarAdd[k])),
      sj: SJ_BASE.map((s0, j) => (j >= JR - 1 ? Math.min(0.995, Math.max(0.05, s0 * sjMult)) : s0)),
      G_ECE_1: 0.045 * G1Mult,
      G_ECE_2: 0.065 * G2Mult,
      gbar_ece: 0.020 * gbarMult,
      YouthGrant: 0.030 * ygMult,
      M_mentor: 0.150 * mentMult,
      nu_kaiako: 0.350,
      alpha_I: 0.090 * alpIMult,
      delta_hc_mult: dhcMult,
      zf_low: [0,1,2,3].map(k => zflBase[k] * zflMult[k]),
      zf_high: [0,1,2,3].map(k => zhRef[k] * zfhMult[k] * zhRegMult[k]),
      Exit2_Hosp_Mult: hospMult,
      Senescence_Morbid_Add: Math.max(-0.02, morbidAdd),
      psi_unemp_adol: 0.220 * adolMult,
      V_Abroad_Reg_Shift: vAbrRegAdd,
      Cohesion_Shock_Pts: cohAdd,
      r_sov_spread: Math.max(-0.015, rsprAdd),
      Offshore_NDC_Drain_BNZD: ndcAdd,
      eps_h_energy: Math.min(0.95, Math.max(0.15, 0.350 + epsEAdd)),
      pubsec_hazard_shift: pubsecHaz
    };

    const kDefl = [0, 1, 2, 3].map(k => Math.pow(P.Q_base[k] / P.Q_k_vec[k], P.nu_kaiako));
    P.w_ge_vec = [0, 1, 2, 3].map(k => {
      if (isReanchor) return P.w_k_vec[k];
      const dLnZh = (P.zf_high[k] - zhRef[k]) / zhRef[k];
      const geCap = -0.28 * (P.tau_k - 0.250) + 0.08 * (P.lambda_col - 1.800) - 1.20 * P.r_sov_spread;
      return P.w_k_vec[k] * (1.0 + geCap + 0.45 * dLnZh);
    });
    P.G_ECE_1_eff = kDefl.map(kd => P.G_ECE_1 * kd);
    P.G_ECE_2_eff = kDefl.map(kd => P.G_ECE_2 * kd);
    P.delta_hc = 1.0 - Math.pow(1.0 - Math.min(0.45, 0.087 * P.delta_hc_mult), SCALE_DT);

    const baseStrug = [0.198, 0.182, 0.156, 0.143], baseEmig = [0.018, 0.091, 0.234, 0.070];
    const dStrug = [0, 1, 2, 3].map(k => Math.max(-0.205,
      -0.38 * (P.G_ECE_1_eff[k] - 0.045) + 0.045 * (P.Q_k_vec[k] - P.Q_base[k]) + 0.15 * (P.tau_l - 0.220)));
    const dEmigRaw = [0, 1, 2, 3].map(k =>
      0.32 * (P.V_Abroad_SkillPrem_Shift + P.V_Abroad_Reg_Shift[k]) + 0.042 * (P.Q_k_vec[k] - P.Q_base[k])
      - 0.45 * (P.YouthGrant - 0.030) + 0.35 * (P.tau_l - 0.220) + 0.18 * (P.tau_k - 0.250) - 0.06 * (P.zf_high[k] - zhRef[k]));
    const emigReg = [0, 1, 2, 3].map(k => Math.max(0.005, baseEmig[k] + Math.max(-0.050, dEmigRaw[k])));
    const dEmig   = [0, 1, 2, 3].map(k => emigReg[k] - baseEmig[k]);
    const dChurn  = dEmig.map(e => Math.max(0.0, 0.65 * e));
    const cw = [0.75, 0.85, 2.10, 1.35], cwNorm = dot4(cw, POP_W);
    const StReg = [0, 1, 2, 3].map(k => 100.0 - 125.0 * dStrug[k] - 160.0 * dEmig[k] - 85.0 * dChurn[k] + P.Cohesion_Shock_Pts * (cw[k] / cwNorm));

    P.Frac_Struggling    = dot4([0,1,2,3].map(k => Math.max(0.005, baseStrug[k] + dStrug[k])), POP_W);
    P.Emig_Nat           = dot4(emigReg, POP_W);
    P.Social_Cohesion_St = dot4(StReg, POP_W);
    return P;
  }

  const P0 = composePolicyBundle(new Array(CATALOG.length).fill(0.0), true);

  function extractRawStateCoefs(P1, uVec) {
    const dTauL = (P1.tau_l - P0.tau_l) * 100.0;
    const dTauK = (P1.tau_k - P0.tau_k) * 100.0;
    const dHosp = P1.Exit2_Hosp_Mult - P0.Exit2_Hosp_Mult;
    const dMorb = P1.Senescence_Morbid_Add - P0.Senescence_Morbid_Add;
    const dDHC  = P1.delta_hc - P0.delta_hc;
    const dStrg = P1.Frac_Struggling - P0.Frac_Struggling;
    const dEmig = P1.Emig_Nat - P0.Emig_Nat;
    const dCoh  = P1.Social_Cohesion_St - P0.Social_Cohesion_St;

    const dQ     = dot4([0,1,2,3].map(k => P1.Q_k_vec[k] - P0.Q_k_vec[k]), POP_W);
    const dLnW   = dot4([0,1,2,3].map(k => (P1.w_ge_vec[k] - P0.w_ge_vec[k]) / P0.w_ge_vec[k]), POP_W);
    const dLnZh  = dot4([0,1,2,3].map(k => (P1.zf_high[k] - P0.zf_high[k]) / P0.zf_high[k]), POP_W);
    const dEbar  = dot4([0,1,2,3].map(k => P1.ebar_k_vec[k] - P0.ebar_k_vec[k]), POP_W);
    const dRates = dot4([0,1,2,3].map(k => P1.mu_rates_wedge_vec[k] - P0.mu_rates_wedge_vec[k]), POP_W);
    const dGEff  = dot4([0,1,2,3].map(k => (P1.G_ECE_1_eff[k] - P0.G_ECE_1_eff[k]) + (P1.G_ECE_2_eff[k] - P0.G_ECE_2_eff[k])), POP_W);
    const dHaz   = dot4(P1.pubsec_hazard_shift, POP_W);
    const dAdol  = P1.psi_unemp_adol - P0.psi_unemp_adol;
    const dGbar  = P1.gbar_ece - P0.gbar_ece;
    const dMent  = P1.M_mentor - P0.M_mentor;
    const dAlpI  = P1.alpha_I - P0.alpha_I;
    const dYG    = P1.YouthGrant - P0.YouthGrant;
    let sumSjDiff = 0.0;
    for (let j = JR - 1; j < J_MAX - 1; j++) sumSjDiff += (P1.sj[j] - P0.sj[j]);
    const dSurv  = sumSjDiff / (J_MAX - JR);
    const dRspr  = P1.r_sov_spread - P0.r_sov_spread;
    const dNdc   = P1.Offshore_NDC_Drain_BNZD - P0.Offshore_NDC_Drain_BNZD;

    return {
      dTauL,
      dTauK,
      hRaw: -(0.85 * dHosp + 11.5 * dMorb + 20.0 * dDHC),
      cRaw: -(14.0 * dStrg + 6.5 * dEmig - 5.8 * dLnW - 16.0 * dGEff + 36.0 * dGbar - 3.5 * dMent - 15.0 * dAlpI - 24.0 * dYG),
      sRaw: -(135.0 * dEbar + 48.0 * dRates + 15.5 * dHaz + 4.8 * dAdol + 0.34 * dNdc + 55.0 * dRspr - 3.5 * dLnZh),
      oRaw: (22.0 * dSurv - 2.35 * dQ - 38.0 * dRates + 0.024 * dCoh),
      uRetSoc: 0.5 * (uByCode(uVec, 27) + uByCode(uVec, 28))
    };
  }

  const ACT_REGIONS = ["Rural", "Small", "Large", "Auckland"];
  const ACT_PSI     = [0.984, 0.984, 0.986, 0.987];

  function cumTrapzUnit(yArr) {
    const out = new Array(yArr.length).fill(0.0);
    for (let i = 1; i < yArr.length; i++) out[i] = out[i - 1] + 0.5 * (yArr[i - 1] + yArr[i]);
    return out;
  }

  function computeSingleActuarialLedger(annInv, annSav, annFisc, annGdp, psiAnn) {
    const H = 25, alphaAtt = 0.30, gCost = 0.015, r2 = 0.020, r8 = 0.080;
    const nPts = annInv.length;
    const cumInv  = cumTrapzUnit(annInv);
    const cumSav  = cumTrapzUnit(annSav);
    const cumFisc = cumTrapzUnit(annFisc);
    const cumGdp  = cumTrapzUnit(annGdp);

    const savExt = annSav.slice(), fiscExt = annFisc.slice(), gdpExt = annGdp.slice();
    for (let e = 0; e < 30; e++) {
      savExt.push(annSav[nPts - 1]);
      fiscExt.push(annFisc[nPts - 1]);
      gdpExt.push(annGdp[nPts - 1]);
    }

    const bkSav2 = new Array(nPts).fill(0.0), bkSav8 = new Array(nPts).fill(0.0);
    const bkFisc2 = new Array(nPts).fill(0.0), bkFisc8 = new Array(nPts).fill(0.0);
    const bkGdp2 = new Array(nPts).fill(0.0), bkGdp8 = new Array(nPts).fill(0.0);

    for (let i = 1; i < nPts; i++) {
      const pm = Math.min(1.0, i / 15.0);
      let sSav2 = 0, sSav8 = 0, sFisc2 = 0, sFisc8 = 0, sGdp2 = 0, sGdp8 = 0;
      for (let s = 1; s <= H; s++) {
        const pPers = Math.pow(psiAnn, s) * pm;
        const d2 = Math.pow((1.0 + gCost) / (1.0 + r2), s) * pPers;
        const d8 = Math.pow((1.0 + gCost) / (1.0 + r8), s) * pPers;
        const k = i + s;
        sSav2  += d2 * savExt[k];  sSav8  += d8 * savExt[k];
        sFisc2 += d2 * fiscExt[k]; sFisc8 += d8 * fiscExt[k];
        sGdp2  += d2 * gdpExt[k];  sGdp8  += d8 * gdpExt[k];
      }
      bkSav2[i]  = cumSav[i]  + (1.0 - alphaAtt) * sSav2;
      bkSav8[i]  = cumSav[i]  + (1.0 - alphaAtt) * sSav8;
      bkFisc2[i] = cumFisc[i] + (1.0 - alphaAtt) * sFisc2;
      bkFisc8[i] = cumFisc[i] + (1.0 - alphaAtt) * sFisc8;
      bkGdp2[i]  = cumGdp[i]  + (1.0 - alphaAtt) * sGdp2;
      bkGdp8[i]  = cumGdp[i]  + (1.0 - alphaAtt) * sGdp8;
    }
    return { cumInv, cumSav, cumFisc, cumGdp, bkSav2, bkSav8, bkFisc2, bkFisc8, bkGdp2, bkGdp8 };
  }

  function diffRawCoefs(A, B) {
    return {
      dTauL:   A.dTauL   - B.dTauL,
      dTauK:   A.dTauK   - B.dTauK,
      hRaw:    A.hRaw    - B.hRaw,
      cRaw:    A.cRaw    - B.cRaw,
      sRaw:    A.sRaw    - B.sRaw,
      oRaw:    A.oRaw    - B.oRaw,
      uRetSoc: A.uRetSoc - B.uRetSoc
    };
  }

  // WAVE_NS4_DC_ENGINE_START
  const RATES_CAP_CAMOUFLAGE_SPEC = payloads.ratesCapSpec || {};
  let ratesCapCamouflageEnabled = false;
  function setRatesCapCamouflage(flag) { ratesCapCamouflageEnabled = !!flag; }
  function getRatesCapCamouflage() { return ratesCapCamouflageEnabled; }
  let dcCoupleEnabled = false;
  let phiDcN = 0.00;
  let phiDcS = 0.00;
  function setDcConditionality(enabled, pN, pS) {
    dcCoupleEnabled = !!enabled;
    if (pN !== undefined && pN !== null) phiDcN = Math.min(1.0, Math.max(0.0, Number(pN)));
    if (pS !== undefined && pS !== null) phiDcS = Math.min(1.0, Math.max(0.0, Number(pS)));
  }
  function getDcConditionality() {
    return { enabled: dcCoupleEnabled, phiDcN, phiDcS };
  }
  function resolveDcConfigJS(profileTag) {
    const isSe = (profileTag === "Sweden_2025");
    const isFi = (profileTag === "Finland_2025");
    const scN  = isSe ? [0.016, 0.058, 0.092] : (isFi ? [0.008, 0.026, 0.048] : [0.014, 0.048, 0.082]);
    const scS  = isSe ? [0.014, 0.052, 0.082] : (isFi ? [0.018, 0.056, 0.094] : [0.004, 0.018, 0.034]);
    const rn   = isSe ? 0.340 : (isFi ? 0.480 : 0.625);
    const ln   = isSe ? 0.140 : (isFi ? 0.350 : 0.580);
    return { active: dcCoupleEnabled, phiN: phiDcN, phiS: phiDcS, scN, scS, dcSS2N: scN[2], dcSS2S: scS[2], rn, ln };
  }
  // WAVE_NS4_DC_ENGINE_END

  // WAVE_H7_SDG_ENGINE_START
  let sdgFeedbackEnabled = false;
  const LTFM_VINTAGES = ERA_SPEC.ltfmVintages || {};
  const CANONICAL_LTFM_ID = ERA_SPEC.canonicalLockVintage || "LTFM_2025";
  let activeLtfmVintageId = CANONICAL_LTFM_ID;

  function setActiveLtfmVintage(vintageId) {
    const vid = String(vintageId || "").trim();
    activeLtfmVintageId = (vid && LTFM_VINTAGES[vid]) ? vid : CANONICAL_LTFM_ID;
    return activeLtfmVintageId;
  }

  function getActiveLtfmVintage() {
    return activeLtfmVintageId;
  }

  function getLtfmVintageSpec(vintageIdOpt) {
    const vid = (vintageIdOpt && LTFM_VINTAGES[vintageIdOpt]) ? vintageIdOpt : activeLtfmVintageId;
    return LTFM_VINTAGES[vid] || null;
  }

  function buildVintageLtfmCurves(vSpec) {
    const dInit = vSpec.debtInitPct;
    const dYr3  = vSpec.debtYr3Pct;
    const dEnd  = vSpec.debtYr42Pct;
    const dPow  = vSpec.debtPower;
    const debtCurve = YEARS.map(y => {
      if (y <= 2026) {
        return dInit + (dYr3 - dInit) * ((y - 2023.0) / 3.0);
      }
      const tp = (y - 2026.0) / (2065.0 - 2026.0);
      const lin = 0.30 * (dEnd - dYr3);
      return dYr3 + lin * tp + (dEnd - dYr3 - lin) * Math.pow(tp, dPow);
    });
    const taxCurve = YEARS.map(y => vSpec.taxInitPct + vSpec.taxDrift60Pp * Math.pow(Math.max(0.0, (y - 2026.0) / 60.0), vSpec.taxPower));
    const gdpCurve = YEARS.map(y => vSpec.gdpB0 * Math.pow(1.0 + vSpec.realGdpGrowthYr, y - 2026.0));
    const ceSurfCurve = YEARS.map((_, i) => evalDoc3Surf(debtCurve[i], taxCurve[i]));
    return { debtCurve, taxCurve, gdpCurve, ceSurfCurve };
  }
  function setSdgFeedback(flag) { sdgFeedbackEnabled = !!flag; }
  function getSdgFeedback() { return sdgFeedbackEnabled; }
  const SDG_CATALOG = payloads.sdgCatalog;

  function solveSymPosDef(A, b) {
    const n = b.length;
    const M = A.map((row, i) => row.slice().concat([b[i]]));
    for (let c = 0; c < n; c++) {
      let piv = c;
      for (let r = c + 1; r < n; r++) {
        if (Math.abs(M[r][c]) > Math.abs(M[piv][c])) piv = r;
      }
      if (piv !== c) { const tmp = M[c]; M[c] = M[piv]; M[piv] = tmp; }
      const div = Math.abs(M[c][c]) > 1e-12 ? M[c][c] : 1e-12;
      for (let j = c; j <= n; j++) M[c][j] /= div;
      for (let r = 0; r < n; r++) {
        if (r !== c) {
          const fac = M[r][c];
          if (Math.abs(fac) > 1e-15) {
            for (let j = c; j <= n; j++) M[r][j] -= fac * M[c][j];
          }
        }
      }
    }
    return M.map(row => row[n]);
  }

  const SDG_STATIC_OP = (function() {
    const K = SDG_CATALOG.K;
    const J_PRE = 20, J_AD = 63, J_TOT = 83;
    const mExp = [], phiClin = { "NZ": [], "FI": [] };
    for (let j = 0; j < J_TOT; j++) {
      const ageHi = 20.0 + (j + 1 - J_PRE);
      const ageLo = ageHi - 1.0;
      const fAll = Math.min(1.0, Math.max(0.0, ageHi - Math.max(0.0, ageLo)));
      const f011 = Math.min(1.0, Math.max(0.0, Math.min(ageHi, 11.0) - Math.max(0.0, ageLo)));
      const f1570 = Math.min(1.0, Math.max(0.0, Math.min(ageHi, 70.0) - Math.max(15.0, ageLo)));
      const row = new Array(K).fill(fAll);
      row[2] = 1.55 * f011;
      row[5] = 0.35 * fAll + 0.65 * f1570;
      mExp.push(row);
    }
    ["NZ", "FI"].forEach(jur => {
      const JCat = SDG_CATALOG[jur];
      for (let ja = 0; ja < J_AD; ja++) {
        const ageMid = 20.5 + ja;
        const prow = new Array(K);
        for (let k = 0; k < K; k++) {
          const slope = Math.max(3.0, 0.35 * (JCat.agePeak[k] - JCat.ageOnset[k]));
          prow[k] = 0.20 + 0.80 / (1.0 + Math.exp(-(ageMid - JCat.ageOnset[k]) / slope));
        }
        phiClin[jur].push(prow);
      }
    });
    const sj1 = new Array(J_AD).fill(0.0);
    for (let ja = 0; ja < J_AD - 1; ja++) {
      const s3 = 0.995 + (0.695 - 0.995) * ((ja / 3.0) / 19.0);
      sj1[ja] = Math.pow(Math.max(0.05, Math.min(0.9995, s3)), 1.0 / 3.0);
    }
    const survCum = new Array(J_AD).fill(1.0);
    for (let ja = 1; ja < J_AD; ja++) survCum[ja] = survCum[ja - 1] * sj1[ja - 1];
    const sumSurv = survCum.reduce((a, b) => a + b, 0.0);
    const ageWt = survCum.map(v => v / sumSurv);
    const mort0 = sj1.map(s => Math.max(1e-4, 1.0 - s));
    const rawMortWt = mort0.map((m, ja) => m * ageWt[ja]);
    const sumMortWt = rawMortWt.reduce((a, b) => a + b, 0.0);
    const mortWt = rawMortWt.map(v => v / sumMortWt);
    return { J_PRE, J_AD, J_TOT, mExp, phiClin, sj1, survCum, sumSurv, ageWt, mort0, mortWt };
  })();

  function evalSdgDualLedger(uVec, pSpec, yHarv, isPilot, ySunset) {
    const jur = (pSpec && pSpec.jur === "FI") ? "FI" : "NZ";
    const sdgScale = (pSpec && pSpec.sdgScale) ? pSpec.sdgScale : 1.0;
    const JCat = SDG_CATALOG[jur];
    const hasHistActive = (jur === "NZ" && Array.isArray(JCat.codeNumsAll) && CATALOG.some((c, idx) => c.codeNum >= 101 && Math.abs((uVec && uVec[idx]) || 0.0) > 1e-12));
    const activeCodeNums = hasHistActive ? JCat.codeNumsAll : SDG_CATALOG.codeNums;
    const activePMat = hasHistActive ? JCat.PAll : JCat.P;
    const K = SDG_CATALOG.K, M = activeCodeNums.length;
    const popW = (pSpec && pSpec.popW) ? pSpec.popW : POP_W;
    const sumPop = popW.reduce((a, b) => a + b, 0.0);
    const wPop = popW.map(w => w / sumPop);

    const wNormRK = [[], [], [], []];
    for (let k = 0; k < K; k++) {
      const rw = JCat.regWeights[k];
      const meanW = Math.max(1e-8, rw[0]*wPop[0] + rw[1]*wPop[1] + rw[2]*wPop[2] + rw[3]*wPop[3]);
      for (let r = 0; r < 4; r++) wNormRK[r][k] = rw[r] / meanW;
    }
    const alphaK = JCat.halfLife.map(hl => Math.exp(-Math.LN2 / hl));
    const oneMinusAlpha = alphaK.map(a => 1.0 - a);

    const { J_PRE, J_AD, J_TOT, mExp, sj1, sumSurv, ageWt, mort0, mortWt } = SDG_STATIC_OP;
    const phiJK = SDG_STATIC_OP.phiClin[jur];
    const GammaOff = SDG_CATALOG.GammaOff;
    const GammaS = SDG_CATALOG.GammaS;

    const sdgHealthFlowB = new Array(T_LEN).fill(0.0);
    const sdgPrevFlowB   = new Array(T_LEN).fill(0.0);
    const sdgLastFlowB   = new Array(T_LEN).fill(0.0);
    const sdgTopkisWedgeB= new Array(T_LEN).fill(0.0);
    const cumSdgHealthPV25B = new Array(T_LEN).fill(0.0);
    const cumSdgTopkisPV25B = new Array(T_LEN).fill(0.0);
    const sdgDeltaLE20   = new Array(T_LEN).fill(0.0);
    const sBarHistory    = new Array(T_LEN);

    let SPrev = Array.from({ length: J_TOT }, () => Array.from({ length: 4 }, () => new Array(K).fill(0.0)));

    for (let t = 0; t < T_LEN; t++) {
      const y = YEARS[t];
      const uAtT = new Array(M).fill(0.0);
      if (y >= 2024) {
        for (let m = 0; m < M; m++) {
          const cn = activeCodeNums[m];
          const pos = CODE_TO_POS[cn];
          const ui = (pos === undefined) ? 0.0 : (uVec[pos] || 0.0);
          if (Math.abs(ui) < 1e-12) continue;
          if ((cn === 77 || cn === 78) && ui > 0.0) {
            uAtT[m] = (y >= yHarv) ? ui * Math.min(1.0, (y - yHarv + 1.0) / 2.0) : 0.0;
          } else {
            let mult = 1.0;
            const cMeta = CATALOG[pos];
            if (isPilot && cn !== 30 && y >= ySunset) {
              const dec = cMeta ? cMeta.decayRate : 0.14;
              const rec = Math.exp(-0.75 * dec * (y - ySunset + 0.5));
              const isShkDir = cMeta ? (ui * cMeta.refDir > 0) : false;
              const scar = isShkDir ? (0.14 * (1.0 - rec)) : 0.0;
              mult = rec + scar;
            }
            uAtT[m] = ui * mult;
          }
        }
      }

      const xK = new Array(K).fill(0.0);
      for (let k = 0; k < K; k++) {
        const pk = activePMat[k];
        let acc = 0.0;
        for (let m = 0; m < M; m++) acc += pk[m] * uAtT[m];
        xK[k] = acc;
      }

      const SCurr = Array.from({ length: J_TOT }, () => Array.from({ length: 4 }, () => new Array(K).fill(0.0)));
      for (let j = 0; j < J_TOT; j++) {
        const mj = mExp[j];
        for (let r = 0; r < 4; r++) {
          const wr = wNormRK[r];
          const dst = SCurr[j][r];
          const src = (j > 0) ? SPrev[j - 1][r] : null;
          for (let k = 0; k < K; k++) {
            const flow = mj[k] * wr[k] * xK[k] * oneMinusAlpha[k];
            dst[k] = (src ? src[k] * alphaK[k] : 0.0) + flow;
          }
        }
      }
      SPrev = SCurr;

      const sNatPrev = new Array(K).fill(0.0);
      const sNatLast = new Array(K).fill(0.0);
      const sLinPrev = new Array(K).fill(0.0);
      const sLinLast = new Array(K).fill(0.0);
      const sBarK    = new Array(K).fill(0.0);
      let dLeNat     = 0.0;

      for (let r = 0; r < 4; r++) {
        const wrPop = wPop[r];
        let survRun = 1.0, leSumR = 0.0;
        for (let ja = 0; ja < J_AD; ja++) {
          const sAd = SCurr[J_PRE + ja][r];
          const phi = phiJK[ja];
          const aw  = ageWt[ja] * wrPop;
          const mw  = mortWt[ja] * wrPop;
          const sClin = new Array(K);
          for (let k = 0; k < K; k++) {
            sClin[k] = sAd[k] * phi[k];
            sBarK[k] += aw * sAd[k];
          }
          let logHaz = 0.0;
          for (let k = 0; k < K; k++) {
            let synPos = 0.0, synNeg = 0.0;
            const gRow = GammaOff[k];
            if (sClin[k] > 0.0) {
              for (let l = 0; l < K; l++) if (sClin[l] > 0.0) synPos += gRow[l] * sClin[l];
            } else if (sClin[k] < 0.0) {
              for (let l = 0; l < K; l++) if (sClin[l] < 0.0) synNeg += gRow[l] * (-sClin[l]);
            }
            const dTop = (sClin[k] > 0.0 ? sClin[k] * synPos : 0.0) - (sClin[k] < 0.0 ? (-sClin[k]) * synNeg : 0.0);
            const sEff = sClin[k] + dTop;
            sNatPrev[k] += aw * sEff;
            sNatLast[k] += mw * sEff;
            sLinPrev[k] += aw * sClin[k];
            sLinLast[k] += mw * sClin[k];
            logHaz += sEff * JCat.elastSurv[k];
          }
          leSumR += survRun;
          if (ja < J_AD - 1) {
            const mortNew = Math.min(0.950, Math.max(0.001, mort0[ja] * Math.exp(-logHaz)));
            survRun *= (1.0 - mortNew);
          }
        }
        dLeNat += wrPop * (leSumR - sumSurv);
      }

      let prevB = 0.0, lastB = 0.0, linB = 0.0;
      for (let k = 0; k < K; k++) {
        prevB += JCat.fiscalPrev[k]   * sNatPrev[k];
        lastB += JCat.fiscalLastYr[k] * sNatLast[k];
        linB  += JCat.fiscalPrev[k]   * sLinPrev[k] + JCat.fiscalLastYr[k] * sLinLast[k];
      }
      prevB *= sdgScale;
      lastB *= sdgScale;
      linB  *= sdgScale;
      const totB = prevB + lastB;

      sdgPrevFlowB[t]    = prevB;
      sdgLastFlowB[t]    = lastB;
      sdgHealthFlowB[t]  = totB;
      sdgTopkisWedgeB[t] = totB - linB;
      sdgDeltaLE20[t]    = dLeNat * (sdgScale > 1.0 ? 1.05 : 1.0);
      sBarHistory[t]     = sBarK;

      if (t > 0) {
        cumSdgHealthPV25B[t] = cumSdgHealthPV25B[t - 1] + 0.5 * (DISC_25[t - 1] * sdgHealthFlowB[t - 1] + DISC_25[t] * sdgHealthFlowB[t]);
        cumSdgTopkisPV25B[t] = cumSdgTopkisPV25B[t - 1] + 0.5 * (DISC_25[t - 1] * sdgTopkisWedgeB[t - 1] + DISC_25[t] * sdgTopkisWedgeB[t]);
      }
    }

    const actCols = [];
    for (let m = 0; m < M; m++) {
      const cn = SDG_CATALOG.codeNums[m];
      const pos = CODE_TO_POS[cn];
      if (pos !== undefined && Math.abs(uVec[pos] || 0.0) > 1e-12) actCols.push(m);
    }

    function blindSpotsAt(idxT) {
      const sb = sBarHistory[Math.max(0, Math.min(T_LEN - 1, idxT))];
      const gradS = new Array(K);
      for (let k = 0; k < K; k++) {
        let gs = JCat.baselineShadowVal[k];
        for (let l = 0; l < K; l++) gs += GammaS[k][l] * sb[l];
        gradS[k] = gs;
      }
      const rTikh = new Array(K).fill(0.0);
      for (let k = 0; k < K; k++) {
        let acc = 0.0;
        for (let l = 0; l < K; l++) acc += JCat.PiTikhBlind[k][l] * gradS[l];
        rTikh[k] = acc;
      }
      let rCoal = gradS.slice();
      if (actCols.length > 0) {
        const na = actCols.length;
        const G = Array.from({ length: na }, () => new Array(na).fill(0.0));
        const rhs = new Array(na).fill(0.0);
        for (let a = 0; a < na; a++) {
          const ma = actCols[a];
          for (let k = 0; k < K; k++) rhs[a] += JCat.P[k][ma] * gradS[k];
          for (let b = a; b < na; b++) {
            const mb = actCols[b];
            let s = 0.0;
            for (let k = 0; k < K; k++) s += JCat.P[k][ma] * JCat.P[k][mb];
            G[a][b] = s + (a === b ? 1e-8 : 0.0);
            G[b][a] = G[a][b];
          }
        }
        const coef = solveSymPosDef(G, rhs);
        for (let k = 0; k < K; k++) {
          let proj = 0.0;
          for (let a = 0; a < na; a++) proj += JCat.P[k][actCols[a]] * coef[a];
          rCoal[k] = gradS[k] - proj;
        }
      }
      let bestTikh = 0, bestCoal = 0;
      for (let k = 1; k < K; k++) {
        if (Math.abs(rTikh[k]) > Math.abs(rTikh[bestTikh])) bestTikh = k;
        if (Math.abs(rCoal[k]) > Math.abs(rCoal[bestCoal])) bestCoal = k;
      }
      return {
        gradS,
        rTikh,
        rCoal,
        topTikhIdx: bestTikh,
        topTikhCode: SDG_CATALOG.sdgCodes[bestTikh],
        topTikhLabel: JCat.shortLabels[bestTikh],
        topTikhVal: rTikh[bestTikh],
        topCoalIdx: bestCoal,
        topCoalCode: SDG_CATALOG.sdgCodes[bestCoal],
        topCoalLabel: JCat.shortLabels[bestCoal],
        topCoalVal: rCoal[bestCoal]
      };
    }

    const sdgHhVfiFlowB = new Array(T_LEN).fill(0.0);
    const sdgCongestDragB = new Array(T_LEN).fill(0.0);
    for (let t = 0; t < T_LEN; t++) {
      const sb = sBarHistory[t];
      const scGdp = GDP_B[t] / 452.2;
      const gScale = (pSpec && pSpec.gdpScale) ? pSpec.gdpScale : 1.0;
      let hhLift = 0.0, cngDrag = 0.0;
      for (let k = 0; k < K; k++) {
        hhLift += (14.5 * JCat.elastHC[k] + 58.0 * JCat.elastOOP[k]) * sb[k];
        const sgn = sb[k] >= 0.0 ? 1.0 : -1.0;
        cngDrag += 0.5 * sgn * GammaS[k][k] * sb[k] * sb[k] * (JCat.fiscalPrev[k] + JCat.fiscalLastYr[k] + 6.0 * JCat.elastHC[k] + 0.35);
      }
      sdgHhVfiFlowB[t]   = hhLift * scGdp * gScale * sdgScale;
      sdgCongestDragB[t] = cngDrag * scGdp * gScale * sdgScale;
    }

    return {
      jur,
      sdgHealthFlowB,
      sdgPrevFlowB,
      sdgLastFlowB,
      sdgTopkisWedgeB,
      sdgHhVfiFlowB,
      sdgCongestDragB,
      cumSdgHealthPV25B,
      cumSdgTopkisPV25B,
      sdgDeltaLE20,
      sdgPV25: cumSdgHealthPV25B[T_LEN - 1],
      sdgUndisc42B: sdgHealthFlowB.reduce((a, b) => a + b, 0.0),
      blindSpotsAt
    };
  }
  // WAVE_H7_SDG_ENGINE_END

  function evalVectorLedger(uVecRaw, profileTag, harvYrsOpt, persistModeOpt, ltfmVintageOpt) {
    const pSpec   = PROFILE_SPECS[profileTag] || PROFILE_SPECS.Dunedin_22;
    const isNzJur = (pSpec.jur === "NZ");
    const reqVid  = (ltfmVintageOpt !== undefined && ltfmVintageOpt !== null && ltfmVintageOpt !== "")
      ? String(ltfmVintageOpt)
      : activeLtfmVintageId;
    const vSpec   = (isNzJur && LTFM_VINTAGES[reqVid] && !LTFM_VINTAGES[reqVid].isCanonical2025)
      ? LTFM_VINTAGES[reqVid]
      : null;
    const uVecIn  = CATALOG.map((_, i) => (uVecRaw && uVecRaw[i] !== undefined ? Number(uVecRaw[i]) || 0.0 : 0.0));
    const uVec    = vSpec
      ? CATALOG.map((c, i) => Math.max(-1.0, Math.min(1.0, uVecIn[i] - (Number(vSpec.bakedByCodeNum[String(c.codeNum)]) || 0.0))))
      : uVecIn;
    const harvYrs = (harvYrsOpt === 15 || harvYrsOpt === 20 || harvYrsOpt === 25) ? harvYrsOpt : 20;
    const yHarv   = 2024 + harvYrs;
    const persistMode = (persistModeOpt === "pilot6" || persistModeOpt === "pilot3") ? persistModeOpt : "sustained";
    const isPilot     = (persistMode !== "sustained");
    const pilotYrs    = persistMode === "pilot6" ? 6.0 : (persistMode === "pilot3" ? 3.0 : 999.0);
    const ySunset     = 2024.0 + pilotYrs;
    const profScale = pSpec.gdpScale * (reformWtCheck(uVec) ? pSpec.ceScale : 1.0);
    const qAct = uVec.map((u, i) => u * CATALOG[i].refDir);
    const effClaimedOf = (c, qv) => (qv < 0 && c.claimedPos !== undefined) ? c.claimedPos : c.claimed;
    const effTauOf     = (c, qv) => (qv < 0 && c.tauPos !== undefined) ? c.tauPos : c.tau;
    const wAct = uVec.map((u, i) => Math.abs(u) * effClaimedOf(CATALOG[i], qAct[i]));
    const sumW = wAct.reduce((a, b) => a + b, 0.0);

    const posC77 = CODE_TO_POS[77], posC78 = CODE_TO_POS[78];
    const u77Pos = Math.min(1.0, Math.max(0.0, uByCode(uVec, 77)));
    const u78Pos = Math.min(1.0, Math.max(0.0, uByCode(uVec, 78)));
    const hasSS2Pos = (u77Pos > 0.0 || u78Pos > 0.0);

    const uShk     = uVec.map((u, i) => (qAct[i] > 0 ? u : 0.0));
    const uPreSS2  = uVec.map((u, i) => (((i === posC77 || i === posC78) && u > 0) ? 0.0 : u));
    const wShk     = uShk.map((u, i) => Math.abs(u) * CATALOG[i].claimed);
    const wRef1    = uPreSS2.map((u, i) => (u * CATALOG[i].refDir < 0 ? Math.abs(u) * effClaimedOf(CATALOG[i], -1) : 0.0));
    const wRefAll  = uVec.map((u, i) => (qAct[i] < 0 ? Math.abs(u) * effClaimedOf(CATALOG[i], -1) : 0.0));
    const shockWt   = wShk.reduce((a, b) => a + b, 0.0);
    const baseRefWt = wRef1.reduce((a, b) => a + b, 0.0);
    const reformWt  = wRefAll.reduce((a, b) => a + b, 0.0);
    const tauShk    = shockWt   > 0 ? wShk.reduce((acc, w, i) => acc + w * CATALOG[i].tau, 0.0) / shockWt   : 5.5;
    const decShk    = shockWt   > 0 ? wShk.reduce((acc, w, i) => acc + w * CATALOG[i].decayRate, 0.0) / shockWt : 0.14;
    const hystShk   = shockWt   > 0 ? wShk.reduce((acc, w, i) => acc + w * CATALOG[i].hystMult, 0.0) / shockWt  : 1.10;
    const tauRef1   = baseRefWt > 0 ? wRef1.reduce((acc, w, i) => acc + w * effTauOf(CATALOG[i], -1), 0.0) / baseRefWt : 9.5;
    const decRef1   = baseRefWt > 0 ? wRef1.reduce((acc, w, i) => acc + w * CATALOG[i].decayRate, 0.0) / baseRefWt : 0.14;
    const hystRef1  = baseRefWt > 0 ? wRef1.reduce((acc, w, i) => acc + w * CATALOG[i].hystMult, 0.0) / baseRefWt  : 1.10;

    const lsNeg = [0, 0, 0, 0], lsPos1 = [0, 0, 0, 0], lsPosAll = [0, 0, 0, 0];
    for (let i = 0; i < CATALOG.length; i++) {
      const ln = CATALOG[i].lane - 1;
      const ps = CATALOG[i].pairScale;
      const isRefPos = (CATALOG[i].refDir === -1);
      lsNeg[ln]    += ps * (isRefPos ? Math.max(0.0, -uVec[i])    : Math.max(0.0,  uVec[i]));
      lsPos1[ln]   += ps * (isRefPos ? Math.max(0.0,  uPreSS2[i]) : Math.max(0.0, -uPreSS2[i]));
      lsPosAll[ln] += ps * (isRefPos ? Math.max(0.0,  uVec[i])    : Math.max(0.0, -uVec[i]));
    }
    const pairNeg  = lsNeg[0]*lsNeg[1] + lsNeg[0]*lsNeg[2] + lsNeg[1]*lsNeg[2] + 0.65*(lsNeg[0]+lsNeg[1]+lsNeg[2])*lsNeg[3];
    const pairPos1 = lsPos1[0]*lsPos1[1] + lsPos1[0]*lsPos1[2] + lsPos1[1]*lsPos1[2] + 0.65*(lsPos1[0]+lsPos1[1]+lsPos1[2])*lsPos1[3];
    const pairPosA = lsPosAll[0]*lsPosAll[1] + lsPosAll[0]*lsPosAll[2] + lsPosAll[1]*lsPosAll[2] + 0.65*(lsPosAll[0]+lsPosAll[1]+lsPosAll[2])*lsPosAll[3];
    const cgNeg    = Math.min(0.32, 0.016 * pairNeg  + 0.14 * Math.max(0.0, -uByCode(uVec, 24))    * Math.max(0.0, -uByCode(uVec, 5)));
    const cgPos1   = Math.min(0.36, 0.018 * pairPos1 + 0.14 * Math.max(0.0,  uByCode(uPreSS2, 24)) * Math.max(0.0,  uByCode(uPreSS2, 5)));
    const cgPosAll = Math.min(0.36, 0.018 * pairPosA + 0.14 * Math.max(0.0,  uByCode(uVec, 24))    * Math.max(0.0,  uByCode(uVec, 5)));
    const mShk     = 1.0 + cgNeg;
    const mRef1    = 1.0 + cgPos1;
    const mRefSS2  = 1.0 + cgPosAll;

    const zeroCoefs = { dTauL: 0, dTauK: 0, hRaw: 0, cRaw: 0, sRaw: 0, oRaw: 0, uRetSoc: 0 };
    const P1   = composePolicyBundle(uVec, false, profileTag);
    const RAll = extractRawStateCoefs(P1, uVec);
    const PPre = hasSS2Pos ? composePolicyBundle(uPreSS2, false, profileTag) : P1;
    const RPre = hasSS2Pos ? extractRawStateCoefs(PPre, uPreSS2)  : RAll;
    const RSS2 = hasSS2Pos ? diffRawCoefs(RAll, RPre)             : zeroCoefs;

    let RShk, RRef1;
    if (shockWt > 0 && baseRefWt > 0) {
      RShk  = extractRawStateCoefs(composePolicyBundle(uShk, false, profileTag), uShk);
      RRef1 = diffRawCoefs(RPre, RShk);
    } else if (shockWt > 0) {
      RShk  = RPre;
      RRef1 = zeroCoefs;
    } else {
      RShk  = zeroCoefs;
      RRef1 = RPre;
    }

    const upfrontB          = new Array(T_LEN).fill(0.0);
    const grossScaleB       = new Array(T_LEN).fill(0.0);
    const netObegalB        = new Array(T_LEN).fill(0.0);
    const directPrimaryB    = new Array(T_LEN).fill(0.0);
    const macroTaxBuoyB     = new Array(T_LEN).fill(0.0);
    const interestSavedB    = new Array(T_LEN).fill(0.0);
    const fiscFlowPct       = new Array(T_LEN).fill(0.0);
    const debtCommitArr     = new Array(T_LEN).fill(0.0);
    const debtShock         = new Array(T_LEN).fill(0.0);
    const debtFixedGdpPct   = new Array(T_LEN).fill(0.0);
    const gdpBaseNormB      = new Array(T_LEN).fill(0.0);
    const gdpActNormB       = new Array(T_LEN).fill(0.0);
    const gdpDeltaPct       = new Array(T_LEN).fill(0.0);
    const debtBaseNormB     = new Array(T_LEN).fill(0.0);
    const debtActNormB      = new Array(T_LEN).fill(0.0);
    const debtServBaseNormB = new Array(T_LEN).fill(0.0);
    const debtServActNormB  = new Array(T_LEN).fill(0.0);
    let lastEarnedSpreadCut = 0.0;
    let lastUnfundedSpreadAdd = 0.0;

    const NZ_T21_DEBT_B0 = [42.0, 42.3776, 43.0316, 43.8571, 44.8184, 45.8951, 47.0738, 48.3447, 49.7001, 51.1342, 52.6418, 54.219, 55.8621, 57.5681, 59.3341, 61.158, 63.0373, 64.9704, 66.9552, 68.9904, 71.0744, 73.2058, 75.3833, 77.6059, 79.8724, 82.1818, 84.5332, 86.9256, 89.3583, 91.8303, 94.3411, 96.8897, 99.4757, 102.0983, 104.7569, 107.4509, 110.1797, 112.9429, 115.74, 118.5703, 121.4335, 124.3291, 127.2566];
    const FI_T21_DEBT_B0 = [84.5, 84.9316, 85.5776, 86.3404, 87.1905, 88.112, 89.0948, 90.1317, 91.2172, 92.3471, 93.518, 94.727, 95.9718, 97.2502, 98.5605, 99.9011, 101.2707, 102.6679, 104.0917, 105.541, 107.015, 108.5127, 110.0335, 111.5765, 113.1411, 114.7268, 116.3329, 117.9589, 119.6043, 121.2686, 122.9514, 124.6522, 126.3706, 128.1064, 129.859, 131.6283, 133.4137, 135.2152, 137.0322, 138.8647, 140.7122, 142.5746, 144.4516];
    const isFiProf = (pSpec.jur === "FI");
    const vCurves  = vSpec ? buildVintageLtfmCurves(vSpec) : null;
    const effTaxB0 = vCurves ? vCurves.taxCurve : TAX_B0;
    const effGdpB0 = vCurves ? vCurves.gdpCurve : GDP_B;
    const effCompRate = vSpec ? (1.0 + vSpec.compoundRateYr) : 1.0165;
    const profDebtB0 = isFiProf
      ? FI_T21_DEBT_B0
      : (vCurves ? vCurves.debtCurve : YEARS.map((yy, ii) => (yy <= 2026) ? DEBT_B0[ii] : NZ_T21_DEBT_B0[ii]));
    const profCeSurfB0 = vCurves ? vCurves.ceSurfCurve : YEARS.map((_, ii) => evalDoc3Surf(profDebtB0[ii], TAX_B0[ii]));

    // Real sovereign interest schedule r_real(d_pct) = nominal coupon minus 2% CPI target,
    // with smooth Hill saturation at extreme distress so sovereign debt service remains bounded and numerically exact.
    const rRealBase  = isFiProf ? 0.0175 : (vSpec ? vSpec.realYieldBase : 0.0235);
    const rRealSlope = isFiProf ? 0.0052 : (vSpec ? vSpec.realYieldSlope : 0.0080);
    const rRealGamma = isFiProf ? 1.28 : (vSpec ? vSpec.realYieldGamma : 1.36);
    const rRealMaxEx = isFiProf ? 0.0480 : (vSpec ? vSpec.realYieldMaxEx : 0.0520);
    const rRealThresh = isFiProf ? 70.0 : (vSpec ? vSpec.realYieldThreshPct : 38.0);
    // Use baseRefWt (excluding scheduled C77/C78) so unbacked C77/C78 never leak a pre-harvest spread cut!
    const polSpreadProxy = 0.00025 * (shockWt - 0.65 * baseRefWt);
    function evalRealSovRate(dPct, extraSpread) {
      const dExcess = Math.max(0.0, dPct - rRealThresh);
      const rawEx   = rRealSlope * Math.pow(dExcess / 45.0, rRealGamma);
      const satEx   = (rRealMaxEx * rawEx) / (rRealMaxEx + rawEx);
      const boundedExtra = Math.max(-0.012, Math.min(0.025, extraSpread || 0.0));
      return Math.min(0.082, Math.max(0.006, rRealBase + satEx + boundedExtra));
    }

    // Net skilled retention impulse from active commitment skillEmig / metroEmig weights
    let netRetImpulse = 0.0;
    for (let ii = 0; ii < CATALOG.length; ii++) {
      const ui = uVec[ii] || 0.0;
      if (Math.abs(ui) < 1e-9) continue;
      const it = CATALOG[ii];
      const sDir = -ui * it.refDir;
      netRetImpulse += sDir * ((it.skillEmig || 0.0) + 0.5 * (it.metroEmig || 0.0));
    }

    const ring4Scale     = isFiProf ? (27.8339 / 29.9611) : (pSpec.id === "NZ_GUiNZ2009" ? 1.04 : 1.0);
    const dirPrimKeep    = isFiProf ? 0.520000 : 0.520000;
    const tauNetBuoy     = isFiProf ? 0.036758 : 0.124238;
    const ss2StabRecycle = isFiProf ? 0.451523 : 0.420117;
    const welfareFlowB = new Array(T_LEN).fill(0.0);
    const cumPV25B      = new Array(T_LEN).fill(0.0);
    const cumPVScale25B = new Array(T_LEN).fill(0.0);
    const cumPV80B     = new Array(T_LEN).fill(0.0);
    const cumPVSrtpB   = new Array(T_LEN).fill(0.0);
    const cumObegal4B  = new Array(T_LEN).fill(0.0);

    const u73Act = Math.min(1.0, Math.max(0.0, uByCode(uVec, 73)));
    const geoRet = Math.max(0.0, uByCode(uVec, 75)) * Math.max(0.0, uByCode(uVec, 76));
    const posC06 = CODE_TO_POS[6];
    const sdgOut = evalSdgDualLedger(uVec, pSpec, yHarv, isPilot, ySunset);
    const useSdgFb = sdgFeedbackEnabled;
    let sumFundedShare = 0.0, cntHarvYrs = 0;

    for (let t = 0; t < T_LEN; t++) {
      const y = YEARS[t];
      const scGdp = effGdpB0[t] / 452.2;
      const wRamp4Yr = Math.exp(-Math.max(0.0, y - 2027.5) / 4.5);

      // 1. Phase-1 (2024+) Sustaining vs. Pilot-and-Pull Cash Ledger (excludes scheduled SS2 C77/C78)
      let up = 0.0, grossAbs = 0.0;
      if (y >= 2024) {
        for (let i = 0; i < CATALOG.length; i++) {
          if ((i === posC77 || i === posC78) && uVec[i] > 0) continue;
          if (Math.abs(qAct[i]) < 1e-12) continue;
          const c = CATALOG[i];
          let kern = (wRamp4Yr + (1.0 - wRamp4Yr) * c.sustShare) * scGdp;
          const isReversible = (c.codeNum !== 30); // Distressed grid privatization (C30) is irreversible once sold
          if (isPilot && isReversible && y >= ySunset) {
            kern *= Math.exp(-(y - ySunset + 0.5) / 0.8);
          }
          const clmNow = effClaimedOf(c, qAct[i]);
          const signedMir = (qAct[i] < 0 && c.miragePosSign !== undefined)
            ? ((-qAct[i]) * c.miragePosSign)
            : (qAct[i] * c.mirageSign);
          let term = kern * (signedMir * (clmNow / 4.0));
          if (i === posC06 && qAct[i] > 0 && u73Act > 0 && y >= 2027) {
            const closeRamp = Math.min(1.0, (y - 2026.0) / 2.0);
            term *= (1.0 - 0.92 * u73Act * closeRamp);
          }
          up += term;
          grossAbs += Math.abs(qAct[i]) * kern * (clmNow / 4.0);
        }
      }
      if (y === 2024 || y === 2025) up -= 0.35 * Math.max(0.0, -uByCode(uVec, 23));
      if (y >= 2036 && geoRet > 0 && !isPilot) {
        up += 0.85 * 0.42 * geoRet * (1.0 / (1.0 + Math.exp(-(y - 2040.0) / 2.5))) * scGdp;
      }

      let onShk = 0.0;
      if (y >= 2024) {
        if (isPilot && y >= ySunset) {
          const peakShk  = 1.0 - Math.exp(-pilotYrs / tauShk);
          const recFac   = Math.exp(-0.55 * decShk * (y - ySunset + 0.5));
          const permScar = (0.35 * (hystShk - 1.0) + 0.12) * peakShk * (1.0 - recFac);
          onShk = peakShk * recFac + permScar;
        } else {
          onShk = 1.0 - Math.exp(-Math.max(0.0, y - 2024.0) / tauShk);
        }
      }
      let onRef1 = 0.0;
      if (y >= 2024) {
        if (isPilot && y >= ySunset) {
          const peakOn = 1.0 - Math.exp(-pilotYrs / tauRef1);
          const decFac = Math.exp(-decRef1 * (y - ySunset + 0.5));
          const scar   = 0.06 * (hystRef1 - 1.0) * (1.0 - decFac);
          onRef1 = peakOn * decFac - scar;
        } else {
          onRef1 = 1.0 - Math.exp(-Math.max(0.0, y - 2024.0) / tauRef1);
        }
      }
      const hTail1 = (mShk * RShk.hRaw * onShk + mRef1 * RRef1.hRaw * onRef1) * scGdp;
      const cTail1 = (mShk * RShk.cRaw * onShk + mRef1 * RRef1.cRaw * onRef1) * scGdp;
      const sTail1 = (mShk * RShk.sRaw * onShk + mRef1 * RRef1.sRaw * onRef1) * scGdp;
      const oTail1 = (mShk * RShk.oRaw * onShk + mRef1 * RRef1.oRaw * onRef1) * scGdp;
      const preSS2ObegalB = up + hTail1 + cTail1 + sTail1;

      // 2. Scheduled SS2 Harvest Ledger (Option B: Statutory Debits + Endogenous Debt-Sinking Spread)
      const debtPrev  = (t > 0) ? debtShock[t - 1] : profDebtB0[0];
      const dDebtPrev = (t > 0) ? (debtShock[t - 1] - profDebtB0[t - 1]) : 0.0;
      const gStatSS2  = (hasSS2Pos && y >= yHarv) ? Math.min(1.0, (y - yHarv + 1.0) / 2.0) : 0.0;
      const onSS2     = (hasSS2Pos && y >= yHarv) ? (1.0 - Math.exp(-(y - yHarv + 0.5) / 5.5)) : 0.0;

      // WAVE_OPTB_SS2_START
      // --- OPTION B STEP 1: Bottom Half of Debt/GDP — Endogenous Real GDP Trajectory Y_t(u) ---
      gdpBaseNormB[t] = isFiProf ? (452.2 * Math.pow(1.0112, y - 2026.0)) : effGdpB0[t];
      const scGdpOptB = gdpBaseNormB[t] / 452.2;
      const profGrowthRatio = scGdpOptB / Math.max(1e-9, scGdp);
      let gYPre = 0.0;
      if (y >= 2024) {
        let ln1Cap = 0.0, ln2Cap = 0.0, ln3Cap = 0.0, shkDrag = 0.0;
        for (let ii = 0; ii < CATALOG.length; ii++) {
          const ui = uVec[ii] || 0.0;
          if (Math.abs(ui) < 1e-9) continue;
          const it = CATALOG[ii];
          if (it.codeNum === 77 || it.codeNum === 78) continue;
          const sDir = -ui * it.refDir;
          const tauY = Math.max(5.5, (it.tau || 7.0) * 1.35);
          let gMat = Math.pow(1.0 - Math.exp(-(y - 2023.5) / tauY), 1.68);
          if (persistModeOpt !== "sustained") {
            const yCut = (persistModeOpt === "pilot3") ? 2027.0 : 2030.0;
            if (y >= yCut) {
              const gPeak = Math.pow(1.0 - Math.exp(-(yCut - 2023.5) / tauY), 1.68);
              gMat = gPeak * ((it.sustShare || 0.35) * 0.35 + (1.0 - (it.sustShare || 0.35) * 0.35) * Math.exp(-(it.decayRate || 0.14) * (y - yCut)));
            }
          }
          const clm = (sDir > 0 && it.claimedPos !== undefined) ? it.claimedPos : it.claimed;
          const isSS1Pillar = (it.codeNum >= 71 && it.codeNum <= 76);
          const prodBeta = 0.80 * (isSS1Pillar
            ? ((it.codeNum === 76) ? 0.0148 : ((it.codeNum === 71 || it.codeNum === 72) ? 0.0118 : ((it.codeNum === 73 || it.codeNum === 74) ? 0.0092 : 0.0045)))
            : ((it.codeNum === 33) ? 0.0018 : ((it.cat === 1) ? 0.0042 : ((it.cat === 3) ? 0.0022 : 0.0009))));
          const contrib = sDir * clm * prodBeta * gMat;
          if (sDir >= 0) {
            if (it.lane === 1) ln1Cap += contrib;
            else if (it.lane === 2) ln2Cap += contrib;
            else if (it.lane === 3) ln3Cap += contrib;
            else ln3Cap += 0.5 * contrib;
          } else {
            shkDrag += contrib;
          }
        }
        const posSum = ln1Cap + ln2Cap + ln3Cap;
        const posGeo = (ln1Cap > 0 && ln2Cap > 0 && ln3Cap > 0) ? Math.cbrt(ln1Cap * ln2Cap * ln3Cap) : 0.0;
        const cohesionSyn = 1.0 + 0.35 * ((posSum > 1e-9) ? (3.0 * posGeo / posSum) : 0.0);
        const migSlowRamp = Math.pow(1.0 - Math.exp(-(y - 2023.5) / 13.5), 1.60);
        const migBoost = 0.16 * netRetImpulse * migSlowRamp;
        const sdgHealthCap = useSdgFb ? (0.0025 * (sdgOut.sdgHealthFlowB[t] / Math.max(1.0, scGdp))) : 0.0;
        gYPre = ring4Scale * (posSum * cohesionSyn + 1.05 * shkDrag + migBoost + sdgHealthCap);
      }

      // Keep exact single-space `const sdgFiscAddB = ` token so Wave H7 guard in sync_html_explorers.py stays idempotent.
      const sdgFiscAddB = useSdgFb ? (0.68 * sdgOut.sdgHealthFlowB[t] + 0.50 * sdgOut.sdgCongestDragB[t]) : 0.0;
      const grossPosReturnB = preSS2ObegalB - up;
      const prePrimRawB = ((grossPosReturnB > 0.0) ? (up + dirPrimKeep * grossPosReturnB) : preSS2ObegalB) + sdgFiscAddB;
      const prePrimAdjB = prePrimRawB * profGrowthRatio;
      const preMacroTaxB = (y >= 2024) ? (tauNetBuoy * gYPre * gdpBaseNormB[t]) : 0.0;
      const preTotPrimaryB = prePrimAdjB + preMacroTaxB;

      // --- OPTION B STEP 2: Statutory Two-Key 50/50 Surplus Gate (Doc 2B Sec. 5.2 & Table 36) ---
      const sinkFrac    = Math.min(1.0, Math.max(0.0, -dDebtPrev / 25.0));
      const fullHSS2    = dirPrimKeep * mRefSS2 * RSS2.hRaw * onSS2 * scGdpOptB;
      const fullCSS2    = dirPrimKeep * mRefSS2 * RSS2.cRaw * onSS2 * scGdpOptB;
      const fullSSS2    = dirPrimKeep * mRefSS2 * RSS2.sRaw * onSS2 * scGdpOptB;
      const fullOSS2    = mRefSS2 * RSS2.oRaw * onSS2 * scGdp;

      const rawOutlay77B  = 1.25 * u77Pos * gStatSS2 * scGdpOptB;
      const rawOutlay78B  = (4.85 - 0.55 * geoRet) * u78Pos * gStatSS2 * scGdpOptB;
      const rawGrossSS2B  = rawOutlay77B + rawOutlay78B;
      const fullEndoFiscB = fullHSS2 + fullCSS2 + fullSSS2;
      const fullNetReqB   = Math.max(0.0, rawGrossSS2B - fullEndoFiscB);
      // Stern-kick-safe Two-Key Hole Guard on Option-B Debt/GDP (`debtShock[t-1]` vs `profDebtB0[t-1]`):
      // Phase-1 navigation is unrestricted; at harvest (y >= yHarv), hold C78 locked if active shocks leave Debt/GDP >= SS0.
      const optBHoleUnclosed = (t > 0 && y >= yHarv && shockWt > 0.0 && debtShock[t - 1] >= profDebtB0[t - 1]);
      const availSurplusB    = optBHoleUnclosed ? 0.0 : Math.max(0.0, preTotPrimaryB);
      const twoKeyGuarded = (u77Pos > 0.0);
      const maxTwoKeyNetB = 0.50 * availSurplusB;
      const gateOpen = (!hasSS2Pos || gStatSS2 <= 0.0)
        ? 0.0
        : (twoKeyGuarded
            ? ((fullNetReqB > 1e-6) ? Math.min(1.0, maxTwoKeyNetB / fullNetReqB) : ((availSurplusB > 1e-6) ? 1.0 : 0.0))
            : 1.0);

      const earnedSpreadCut = u77Pos * gateOpen * gStatSS2 * 0.0060 * sinkFrac;

      let gYSS2 = 0.0;
      if (y >= yHarv && hasSS2Pos) {
        const ss2Mat = 1.0 - Math.exp(-(y - yHarv + 1.0) / 8.5);
        const infraCapBoost = 0.032 * u77Pos * gateOpen * gStatSS2 * ss2Mat;
        const payeLabBoost  = (twoKeyGuarded ? 0.026 : 0.008) * u78Pos * gateOpen * gStatSS2 * ss2Mat;
        gYSS2 = ring4Scale * (infraCapBoost + payeLabBoost);
      }
      const gYTot = Math.max(-0.35, gYPre + gYSS2);
      gdpDeltaPct[t] = 100.0 * gYTot;
      gdpActNormB[t] = gdpBaseNormB[t] * (1.0 + gYTot);

      const outlay77B     = gateOpen * rawOutlay77B;
      const outlay78B     = gateOpen * rawOutlay78B;
      const grossSS2DrawB = outlay77B + outlay78B;
      const hSS2          = gateOpen * fullHSS2;
      const cSS2          = gateOpen * fullCSS2;
      const sSS2          = gateOpen * fullSSS2;
      const oSS2          = gateOpen * fullOSS2;

      const netSS2ReqB    = Math.max(0.0, grossSS2DrawB - (hSS2 + cSS2 + sSS2));
      const fundedShare   = twoKeyGuarded
        ? gateOpen
        : ((netSS2ReqB > 1e-6) ? Math.min(1.0, availSurplusB / netSS2ReqB) : 1.0);
      const unfundedDrawB = twoKeyGuarded ? 0.0 : Math.max(0.0, netSS2ReqB - availSurplusB);
      if (hasSS2Pos && y >= yHarv) { sumFundedShare += fundedShare; cntHarvYrs++; }

      const unfundedSpreadAdd = (unfundedDrawB > 0.0)
        ? (0.0012 * (unfundedDrawB / Math.max(0.2, scGdpOptB)) + 0.00018 * Math.max(0.0, dDebtPrev) * gStatSS2)
        : 0.0;
      const sinkFiscalDivB      = (55.0 * earnedSpreadCut * scGdp);
      const unfundedSpreadDragB = (55.0 * unfundedSpreadAdd * scGdp);
      lastEarnedSpreadCut   = earnedSpreadCut;
      lastUnfundedSpreadAdd = unfundedSpreadAdd;

      // --- OPTION B STEP 3: Top Half of Debt/GDP — Exact Double-Entry Sovereign Budget Constraint ---
      upfrontB[t]      = (up * profGrowthRatio) - grossSS2DrawB;
      grossScaleB[t]   = (grossAbs * profGrowthRatio) + grossSS2DrawB;
      macroTaxBuoyB[t] = (y >= 2024) ? (tauNetBuoy * (gdpActNormB[t] - gdpBaseNormB[t])) : 0.0;
      const baseDirectPrimB = (y >= 2024) ? (prePrimAdjB - grossSS2DrawB + hSS2 + cSS2 + sSS2) : 0.0;

      debtBaseNormB[t] = (profDebtB0[t] / 100.0) * gdpBaseNormB[t];
      if (t === 0 || y < 2024) {
        directPrimaryB[t] = 0.0;
        debtActNormB[t]   = debtBaseNormB[t];
        interestSavedB[t] = 0.0;
        netObegalB[t]     = 0.0;
      } else {
        const pb0NormB    = debtServBaseNormB[t - 1] - (debtBaseNormB[t] - debtBaseNormB[t - 1]);
        interestSavedB[t] = debtServBaseNormB[t - 1] - debtServActNormB[t - 1];
        const totalIncrementalGainB = (baseDirectPrimB + netSS2ReqB) + macroTaxBuoyB[t] + ((shockWt > 0.0) ? interestSavedB[t] : Math.max(0.0, interestSavedB[t]));
        const effStabShare    = (shockWt > 0.0) ? Math.min(ss2StabRecycle, 0.38) : ss2StabRecycle;
        const targetSS2ShareB = effStabShare * Math.max(0.0, totalIncrementalGainB);
        const ss2StabDivB = (twoKeyGuarded && u78Pos > 0.0 && gateOpen > 0.0 && y >= yHarv)
          ? Math.max(0.0, targetSS2ShareB - netSS2ReqB) * u78Pos * gateOpen * gStatSS2
          : 0.0;
        directPrimaryB[t]   = baseDirectPrimB - ss2StabDivB;
        const deltaPrimaryB = directPrimaryB[t] + macroTaxBuoyB[t];
        debtActNormB[t]     = debtActNormB[t - 1] + debtServActNormB[t - 1] - (pb0NormB + deltaPrimaryB);
        netObegalB[t]       = deltaPrimaryB + interestSavedB[t];
      }

      debtFixedGdpPct[t] = (debtActNormB[t] / Math.max(1.0, gdpBaseNormB[t])) * 100.0;
      debtShock[t]       = (debtActNormB[t] / Math.max(1.0, gdpActNormB[t])) * 100.0;

      const polOnT = (y >= 2024) ? (1.0 - Math.exp(-(y - 2024.0) / 4.5)) : 0.0;
      const r0T = evalRealSovRate(profDebtB0[t], 0.0);
      const r1T = evalRealSovRate(Math.max(0.0, debtShock[t]), polSpreadProxy * polOnT - earnedSpreadCut + unfundedSpreadAdd);
      debtServBaseNormB[t] = r0T * debtBaseNormB[t];
      debtServActNormB[t]  = r1T * Math.max(0.0, debtActNormB[t]);

      // Keep direct commitment perturbation path for calibrated evalDoc3Surf welfare surface
      const grossDrawSurfB = gateOpen * (1.25 * u77Pos + (4.85 - 0.55 * geoRet) * u78Pos) * gStatSS2 * scGdp;
      fiscFlowPct[t] = -(((y >= 2024 ? (preSS2ObegalB + sdgFiscAddB - grossDrawSurfB + (gateOpen * mRefSS2 * (RSS2.hRaw + RSS2.cRaw + RSS2.sRaw) * onSS2 * scGdp)) : 0.0) / effGdpB0[t])) * 100.0;
      let accCommitDebt = 0.0;
      for (let s = 0; s <= t; s++) accCommitDebt += Math.pow(effCompRate, t - s) * fiscFlowPct[s];
      debtCommitArr[t] = profDebtB0[t] + accCommitDebt;

      const clRamp    = 1.0 / (1.0 + Math.exp(-(y - 2033.0) / 3.2));
      const clRampSS2 = (hasSS2Pos && y >= yHarv) ? (1.0 / (1.0 + Math.exp(-(y - (yHarv + 4.0)) / 2.5))) : 0.0;
      const dDebt     = debtCommitArr[t] - profDebtB0[t];
      const dTauLPre  = RPre.dTauL * (1.0 - 0.72 * clRamp);
      const dTauLSS2  = (RSS2.dTauL * gateOpen) * gStatSS2 * (1.0 - 0.78 * (1.0 - (twoKeyGuarded ? 1.0 : fundedShare)) * clRampSS2);
      const payeDiv   = (baseRefWt > 0) ? (0.035 * (1.0 - u78Pos * gateOpen * gStatSS2) * Math.min(0.0, dDebt) * clRamp) : 0.0;
      const taxShk    = effTaxB0[t] + dTauLPre + dTauLSS2 + 0.060 * Math.max(0.0, dDebt) * clRamp + payeDiv;
      const dCeSurf   = evalDoc3Surf(debtCommitArr[t], taxShk) - profCeSurfB0[t];
      // WAVE_OPTB_SS2_END
      const macroSurfB = 0.28 * (dCeSurf / 100.0) * (0.58 * effGdpB0[t]) * profScale;

      const u13Tail = (RShk.uRetSoc * onShk + RRef1.uRetSoc * onRef1) * scGdp;
      const dirOlgPreB = (((-0.095 * RPre.dTauK) * (y >= 2025 ? 1.0 : 0.0) * scGdp)
                       + 0.68 * u13Tail
                       + 1.20 * hTail1 + 1.25 * cTail1 + 1.15 * sTail1 + oTail1) * profScale;

      const infraPrizeB = 1.65 * (outlay77B / Math.max(1e-9, profGrowthRatio)) * onSS2 * (twoKeyGuarded ? 1.0 : (0.35 + 0.65 * fundedShare));
      const ss2OlgB     = (infraPrizeB
                        + (1.20 * hSS2 + 1.25 * cSS2 + 1.15 * sSS2 - 0.85 * unfundedDrawB) / Math.max(1e-9, profGrowthRatio) + 1.15 * (sinkFiscalDivB - unfundedSpreadDragB) + oSS2) * profScale;

      const sdgWelfAddB = useSdgFb ? (sdgOut.sdgHhVfiFlowB[t] + 0.68 * sdgOut.sdgHealthFlowB[t] * profScale + sdgOut.sdgCongestDragB[t] * profScale) : 0.0;
      welfareFlowB[t] = macroSurfB + dirOlgPreB + ss2OlgB + sdgWelfAddB;
      if (t > 0) {
        cumPV25B[t]      = cumPV25B[t - 1]      + 0.5 * (DISC_25[t - 1] * welfareFlowB[t - 1] + DISC_25[t] * welfareFlowB[t]);
        cumPVScale25B[t] = cumPVScale25B[t - 1] + 0.5 * (DISC_25[t - 1] * grossScaleB[t - 1]  + DISC_25[t] * grossScaleB[t]);
        cumPV80B[t]    = cumPV80B[t - 1]    + 0.5 * (DISC_80[t - 1]   * welfareFlowB[t - 1] + DISC_80[t]   * welfareFlowB[t]);
        cumPVSrtpB[t]  = cumPVSrtpB[t - 1]  + 0.5 * (DISC_SRTP[t - 1] * welfareFlowB[t - 1] + DISC_SRTP[t] * welfareFlowB[t]);
        cumObegal4B[t] = cumObegal4B[t - 1] + ((YEARS[t] >= 2024 && YEARS[t] <= 2027) ? netObegalB[t] : 0.0);
      }
    }

    const obegal4Yr = cumObegal4B[T_LEN - 1];
    const pv25   = cumPV25B[T_LEN - 1];
    const pv80   = cumPV80B[T_LEN - 1];
    const pvSrtp = cumPVSrtpB[T_LEN - 1];
    const pvScale25 = cumPVScale25B[T_LEN - 1];
    const ss2FundedShare = cntHarvYrs > 0 ? (sumFundedShare / cntHarvYrs) : (hasSS2Pos ? 0.0 : 1.0);

    const savMult = pSpec.savMult, gdpMult = pSpec.gdpMult;
    const wInv = pSpec.wInv, wSav = pSpec.wSav, wGdp = pSpec.wGdp;

    const annInvNat = YEARS.map((y, t) => y >= 2024 ? -upfrontB[t] : 0.0);
    const annSavNat = YEARS.map((y, t) => y >= 2024 ? (netObegalB[t] - upfrontB[t]) * savMult : 0.0);
    const annGdpNat = YEARS.map((y, t) => y >= 2024 ? welfareFlowB[t] * gdpMult : 0.0);

    const actReg = {};
    ACT_REGIONS.forEach((rn, r) => {
      const rInv  = annInvNat.map(v => wInv[r] * v);
      const rSav  = annSavNat.map(v => wSav[r] * v);
      const rGdp  = annGdpNat.map(v => wGdp[r] * v);
      const rFisc = rSav.map((sv, idx) => sv + 0.288 * rGdp[idx]);
      actReg[rn]  = computeSingleActuarialLedger(rInv, rSav, rFisc, rGdp, ACT_PSI[r]);
    });

    const dcCfgOut = resolveDcConfigJS(profileTag);
    const rnSplit = dcCfgOut.rn;
    const scaleLedger = (src, wt) => {
      const out = {};
      Object.keys(src).forEach(fk => { out[fk] = src[fk].map(v => v * wt); });
      return out;
    };
    actReg["Rural_North"] = scaleLedger(actReg["Rural"], rnSplit);
    actReg["Rural_South"] = scaleLedger(actReg["Rural"], 1.0 - rnSplit);
    const ySna2050 = GDP_B[27] * pSpec.gdpScale;
    const dcShare2050 = (dcCfgOut.scN[0] + (dcCfgOut.scN[1] - dcCfgOut.scN[0]) * (1.0 - Math.exp(-24.0 / 9.0)) + (dcCfgOut.scN[2] - dcCfgOut.scN[1]) * (1.0 - Math.exp(-6.0 / 14.0)))
                      + (dcCfgOut.scS[0] + (dcCfgOut.scS[1] - dcCfgOut.scS[0]) * (1.0 - Math.exp(-24.0 / 9.0)) + (dcCfgOut.scS[2] - dcCfgOut.scS[1]) * (1.0 - Math.exp(-6.0 / 14.0)));
    const dcEnclave2050 = 0.32 * (1.0 - 0.15 * 0.5 * (dcCfgOut.phiN + dcCfgOut.phiS)) * dcShare2050 * ySna2050;
    const yExDc2050 = ySna2050 - dcEnclave2050;
    const unbN2 = (1.0 - dcCfgOut.phiN) * dcCfgOut.dcSS2N, unbS2 = (1.0 - dcCfgOut.phiS) * dcCfgOut.dcSS2S;
    const bckN2 = dcCfgOut.phiN * dcCfgOut.dcSS2N, bckS2 = dcCfgOut.phiS * dcCfgOut.dcSS2S;
    const congN2 = Math.max(0.0, unbN2 - 0.35 * bckS2);
    const ruralNsTiltPp = dcCfgOut.active ? (14.5 * ((bckN2 - 1.35 * unbN2 - 0.80 * congN2) - (bckS2 - 1.35 * unbS2))) : 0.0;
    const dcDiag = { active: dcCfgOut.active, phiDcN: dcCfgOut.phiN, phiDcS: dcCfgOut.phiS, ySna2050, yExDc2050, dcEnclave2050, ruralNsTiltPp, rnSplit };
    const sumAct = fld => YEARS.map((_, i) => ACT_REGIONS.reduce((acc, rn) => acc + actReg[rn][fld][i], 0.0));
    const actNat = {
      cumInv:  sumAct("cumInv"),
      cumSav:  sumAct("cumSav"),
      cumFisc: sumAct("cumFisc"),
      cumGdp:  sumAct("cumGdp"),
      bkSav2:  sumAct("bkSav2"),
      bkSav8:  sumAct("bkSav8"),
      bkFisc2: sumAct("bkFisc2"),
      bkFisc8: sumAct("bkFisc8"),
      bkGdp2:  sumAct("bkGdp2"),
      bkGdp8:  sumAct("bkGdp8")
    };

    // LTFM Net Migration (+/- % & k/yr) Diagnostic (unfunded SS2 giveaways earn zero skilled-retention bonus):
    const isFi = (profileTag === "Finland_2025");
    const ltfmBaseK = isFi ? 31.2 : (vSpec ? vSpec.ltfmNetMigBaseK : 30.5);
    const mobPoolK   = isFi ? 390.0 : 420.0;
    const emigOutCap = (vSpec && vSpec.emigOutflowRateCap)
      ? Number(vSpec.emigOutflowRateCap)
      : ((LTFM_VINTAGES.LTFM_2025 && Number(LTFM_VINTAGES.LTFM_2025.emigOutflowRateCap)) || 0.040);
    const dEmigPre    = PPre.Emig_Nat - P0.Emig_Nat;
    const dEmigSS2    = (P1.Emig_Nat - PPre.Emig_Nat) * ss2FundedShare + (hasSS2Pos ? 0.010 * (1.0 - ss2FundedShare) : 0.0);
    const dEmigRawNat = dEmigPre + dEmigSS2;
    const dEmigNat    = (dEmigRawNat > 0.0) ? (emigOutCap * Math.tanh(dEmigRawNat / emigOutCap)) : dEmigRawNat;
    const u07Eff      = uByCode(uVec, 7) * 0.5915;
    const skilledFlowK = -mobPoolK * dEmigNat;
    const netMigDeltaK = skilledFlowK + 1.20 * u07Eff;
    const netMigPctLtfm = 100.0 * (netMigDeltaK / ltfmBaseK);

    // WAVE_OPTB_BAL_START
    const gSc = pSpec.gdpScale;
    const gdpBaseB        = gdpBaseNormB.map(v => v * gSc);
    const gdpActB         = gdpActNormB.map(v => v * gSc);
    const debtBaseB       = debtBaseNormB.map(v => v * gSc);
    const debtActB        = debtActNormB.map(v => v * gSc);
    const debtServBaseB   = debtServBaseNormB.map(v => v * gSc);
    const debtServActB    = debtServActNormB.map(v => v * gSc);
    const directPrimCurrB = directPrimaryB.map(v => v * gSc);
    const macroTaxCurrB   = macroTaxBuoyB.map(v => v * gSc);
    const intSavedCurrB   = interestSavedB.map(v => v * gSc);
    const obegalCurrB     = netObegalB.map(v => v * gSc);
    const cumObegalAllB   = new Array(T_LEN).fill(0.0);
    const cumWelfareAllB  = new Array(T_LEN).fill(0.0);
    for (let t = 1; t < T_LEN; t++) {
      const y = YEARS[t];
      cumObegalAllB[t]  = cumObegalAllB[t - 1]  + ((y >= 2024) ? obegalCurrB[t] : 0.0);
      cumWelfareAllB[t] = cumWelfareAllB[t - 1] + ((y >= 2024) ? welfareFlowB[t] : 0.0);
    }
    // Continue exact double-entry stock-flow law of motion 18 more years (Yr 43..60 = 2066..2083) using profile-specific LTFM real GDP growth:
    const d0Yr60Target = isFiProf ? 180.50 : (vSpec ? vSpec.debtYr60Pct : 185.00);
    const gBaseExt     = isFiProf ? 1.0112 : (vSpec ? (1.0 + vSpec.realGdpGrowthYr) : 1.0190);
    let dBaseExt  = debtBaseNormB[T_LEN - 1];
    let dActExt   = debtActNormB[T_LEN - 1];
    let dsBaseExt = debtServBaseNormB[T_LEN - 1];
    let dsActExt  = debtServActNormB[T_LEN - 1];
    let gdp0Ext   = gdpBaseNormB[T_LEN - 1];
    const gRatioEnd = gdpActNormB[T_LEN - 1] / Math.max(1.0, gdpBaseNormB[T_LEN - 1]);
    const gateEnd   = Math.min(1.0, Math.max(0.0, ss2FundedShare));
    const stabOnEnd = (u77Pos > 0.0 && u78Pos > 0.0 && gateEnd > 0.05 && YEARS[T_LEN - 1] >= yHarv);
    const scOptEnd  = gdpBaseNormB[T_LEN - 1] / 452.2;
    const fullEndoEnd = dirPrimKeep * mRefSS2 * (RSS2.hRaw + RSS2.cRaw + RSS2.sRaw) * scOptEnd;
    const rawGrossEnd = (1.25 * u77Pos + (4.85 - 0.55 * geoRet) * u78Pos) * scOptEnd;
    const netReqEnd   = stabOnEnd ? (gateEnd * Math.max(0.0, rawGrossEnd - fullEndoEnd)) : 0.0;
    const intSavEnd   = Math.max(0.0, interestSavedB[T_LEN - 1]);
    const dpNetEnd    = directPrimaryB[T_LEN - 1] + macroTaxBuoyB[T_LEN - 1];
    const grossPreSS2End = stabOnEnd
      ? ((dpNetEnd + netReqEnd * (1.0 - u78Pos * gateEnd) + ss2StabRecycle * intSavEnd * u78Pos * gateEnd) / Math.max(0.08, 1.0 - ss2StabRecycle * u78Pos * gateEnd))
      : dpNetEnd;
    const grossPrimShare = grossPreSS2End / Math.max(1.0, gdpActNormB[T_LEN - 1]);
    const netReqShare    = netReqEnd / Math.max(1.0, gdpActNormB[T_LEN - 1]);

    const prudentTargetPct = isFiProf ? 60.0 : 30.0;
    const insolvencyCapPct = 250.0;
    let prudentGoalYear = null;
    let zeroDebtYear    = null;
    let insolvencyYear  = null;
    for (let t = 2; t < T_LEN; t++) {
      if (prudentGoalYear === null && debtShock[t - 1] > prudentTargetPct && debtShock[t] <= prudentTargetPct) {
        prudentGoalYear = YEARS[t];
      }
      if (zeroDebtYear === null && debtShock[t - 1] > 0.0 && debtShock[t] <= 0.0) {
        zeroDebtYear = YEARS[t];
      }
      if (insolvencyYear === null && debtShock[t - 1] < insolvencyCapPct && debtShock[t] >= insolvencyCapPct) {
        insolvencyYear = YEARS[t];
      }
    }

    for (let sExt = 1; sExt <= 18; sExt++) {
      const yExt = YEARS[T_LEN - 1] + sExt;
      const prevD1Pct = (sExt === 1) ? debtShock[T_LEN - 1] : ((dActExt / Math.max(1.0, gdp0Ext * (1.0 + (gRatioEnd - 1.0) * (1.0 + 0.003 * (sExt - 1))))) * 100.0);
      gdp0Ext *= gBaseExt;
      const gdp1Ext = gdp0Ext * (1.0 + (gRatioEnd - 1.0) * (1.0 + 0.003 * sExt));
      const d0PctExt = profDebtB0[T_LEN - 1] + (d0Yr60Target - profDebtB0[T_LEN - 1]) * Math.pow(sExt / 18.0, 1.12);
      const dBaseNext = (d0PctExt / 100.0) * gdp0Ext;
      const pb0Ext = dsBaseExt - (dBaseNext - dBaseExt);
      const intSavExt = (shockWt > 0.0) ? (dsBaseExt - dsActExt) : Math.max(0.0, dsBaseExt - dsActExt);
      const grossPrimExt = grossPrimShare * gdp1Ext;
      const reqExt = netReqShare * gdp1Ext;
      const totGainExt = grossPrimExt + intSavExt;
      const effStabExt = (shockWt > 0.0 && dActExt >= dBaseExt) ? 0.0 : ((shockWt > 0.0) ? Math.min(ss2StabRecycle, 0.38) : ss2StabRecycle);
      const stabDivExt = (stabOnEnd && totGainExt > 0.0)
        ? Math.max(0.0, effStabExt * totGainExt - reqExt) * u78Pos * gateEnd
        : 0.0;
      let effDrawExt = reqExt + stabDivExt;
      if (stabOnEnd && shockWt > 0.0 && prevD1Pct > prudentTargetPct) {
        const dNoSS2Next = dActExt + dsActExt - (pb0Ext + grossPrimExt);
        const maxHoldB   = (prevD1Pct / 100.0) * gdp1Ext;
        effDrawExt = Math.min(effDrawExt, 0.50 * Math.max(0.0, maxHoldB - dNoSS2Next));
      }
      const dPrimExt = grossPrimExt - effDrawExt;
      dActExt = dActExt + dsActExt - (pb0Ext + dPrimExt);
      dBaseExt = dBaseNext;
      const d1PctExt = (dActExt / Math.max(1.0, gdp1Ext)) * 100.0;
      if (prudentGoalYear === null && prevD1Pct > prudentTargetPct && d1PctExt <= prudentTargetPct) {
        prudentGoalYear = yExt;
      }
      if (zeroDebtYear === null && prevD1Pct > 0.0 && d1PctExt <= 0.0) {
        zeroDebtYear = yExt;
      }
      if (insolvencyYear === null && prevD1Pct < insolvencyCapPct && d1PctExt >= insolvencyCapPct) {
        insolvencyYear = yExt;
      }
      const sinkExt  = Math.min(1.0, Math.max(0.0, (d0PctExt - d1PctExt) / 25.0));
      const earnExt  = u77Pos * gateEnd * (YEARS[T_LEN - 1] >= yHarv ? 1.0 : 0.0) * 0.0060 * sinkExt;
      dsBaseExt = evalRealSovRate(d0PctExt, 0.0) * dBaseExt;
      dsActExt  = evalRealSovRate(Math.max(0.0, d1PctExt), polSpreadProxy - earnExt + lastUnfundedSpreadAdd) * Math.max(0.0, dActExt);
    }
    const gdpYr60Norm = gdp0Ext * (1.0 + (gRatioEnd - 1.0) * (1.0 + 0.003 * 18.0));
    const rawYr60Pct  = (dActExt / Math.max(1.0, gdpYr60Norm)) * 100.0;
    const debtYr60Pct = Math.min(insolvencyCapPct, Math.max(0.0, rawYr60Pct));
    const debtFixedYr60Pct = Math.min(insolvencyCapPct, Math.max(0.0, (dActExt / Math.max(1.0, gdp0Ext)) * 100.0));
    const debtBaseYr60Pct  = d0Yr60Target;
    const gdpActYr60B      = gdpYr60Norm * gSc;
    const debtActYr60B     = Math.min((insolvencyCapPct / 100.0) * gdpActYr60B, Math.max(0.0, dActExt * gSc));
    const unallocYr60B     = Math.max(0.0, -dActExt * gSc);
    const insolvExYr60B    = Math.max(0.0, (dActExt * gSc) - (insolvencyCapPct / 100.0) * gdpActYr60B);
    const isUnclosedExtrap = (zeroDebtYear !== null && (!stabOnEnd || rawYr60Pct < -2.0)) || (insolvencyYear !== null);

    let debtServCoverYear = null;
    for (let t = 2; t < T_LEN; t++) {
      if (welfareFlowB[t] >= debtServActB[t] && debtServActB[t] > 0.0) {
        debtServCoverYear = YEARS[t];
        break;
      }
    }
    // WAVE_OPTB_BAL_END
    const cgMult = reformWt >= shockWt ? mRefSS2 : mShk;
    return {
      years: YEARS,
      debtBase: profDebtB0.slice(),
      debtShock,
      upfrontB,
      netObegalB,
      welfareFlowB,
      cumObegal4B,
      cumPV25B,
      cumPV80B,
      cumPVSrtpB,
      obegal4Yr,
      pv25,
      pv80,
      pvSrtp,
      actNat,
      actReg,
      claimed4Yr: sumW,
      pvScale25,
      cumPVScale25B,
      persistMode,
      cgMult,
      harvYrs,
      yHarv,
      hasSS2Pos,
      ss2FundedShare,
      ltfmBaseK,
      skilledFlowK,
      netMigDeltaK,
      netMigPctLtfm,
      sdgOut,
      sdgHealthFlowB: sdgOut.sdgHealthFlowB,
      sdgPrevFlowB: sdgOut.sdgPrevFlowB,
      sdgLastFlowB: sdgOut.sdgLastFlowB,
      sdgTopkisWedgeB: sdgOut.sdgTopkisWedgeB,
      cumSdgHealthPV25B: sdgOut.cumSdgHealthPV25B,
      cumSdgTopkisPV25B: sdgOut.cumSdgTopkisPV25B,
      sdgDeltaLE20: sdgOut.sdgDeltaLE20,
      sdgPV25: sdgOut.sdgPV25,
      sdgUndisc42B: sdgOut.sdgUndisc42B,
      dcDiag,
      gdpBaseB,
      gdpActB,
      gdpDeltaPct,
      directPrimCurrB,
      macroTaxCurrB,
      intSavedCurrB,
      obegalCurrB,
      debtFixedGdpPct,
      debtBaseB,
      debtActB,
      debtServBaseB,
      debtServActB,
      cumObegalAllB,
      cumWelfareAllB,
      debtYr60Pct,
      debtActYr60B,
      unallocYr60B,
      gdpActYr60B,
      debtFixedYr60Pct,
      debtBaseYr60Pct,
      debtServCoverYear,
      prudentTargetPct,
      prudentGoalYear,
      zeroDebtYear,
      insolvencyCapPct,
      insolvencyYear,
      rawYr60Pct,
      insolvExYr60B,
      isUnclosedExtrap
    };
  }


  const LENS_META = {
    lens1: { tag: "Lens 1: 4-Yr OBEGALx",     short: "4-Yr OBEGALx Cash (FY24–27)",                     isSilo: false },
    lens2: { tag: "Lens 2: 8.0% Silo CBA",    short: "8.0% Commercial Hurdle (Siloed)",                 isSilo: true  },
    lens3: { tag: "Lens 3: 2.5% Silo CBAx",   short: "2.5% Social Rate (Siloed CBAx)",                  isSilo: true  },
    lens4: { tag: "Lens 4: 2.5% Full GE",     short: "2.5% Real Full GE IGWelfare",                     isSilo: false },
    lens5: { tag: "Lens 5: Treasury SRTP GE", short: "2.0%/1.5% NZ Treasury SRTP (Full GE)",            isSilo: false },
    lens6: { tag: "Lens 6: ACC Actuarial Fiscal", short: "ACC Actuarial Crown Fiscal (2% Real, 30% Haircut)", isSilo: false },
    lens7: { tag: "Lens 7: ACC WideGDP Prize", short: "ACC Economy-Wide GDP Prize (2% Real, 30% Haircut)",    isSilo: false },
    lens8: { tag: "Lens 8: UN SDG & BODE³",   short: "UN SDG & BODE³ Lifetable PV (2.5% Real, K=16)",   isSilo: false }
  };

  function stateToUVec(stArr) {
    return stArr.map((s, i) => (s === 0 ? 0.0 : (-s) * CATALOG[i].refDir));
  }

  function lensSeriesFromLedger(L, lensKey) {
    switch (lensKey) {
      case "lens1": return L.cumObegal4B;
      case "lens2": return L.cumPV80B;
      case "lens3": return L.cumPV25B;
      case "lens4": return L.cumPV25B;
      case "lens5": return L.cumPVSrtpB;
      case "lens6": return L.actNat.bkFisc2;
      case "lens7": return L.actNat.bkGdp2;
      case "lens8": return L.cumSdgHealthPV25B;
      default:      return L.cumPV25B;
    }
  }

  function lensValueFromLedger(L, lensKey, auditIdxOpt) {
    const idx = (auditIdxOpt !== undefined && auditIdxOpt !== null) ? auditIdxOpt : 42;
    if (lensKey === "lens1") return L.obegal4Yr;
    return lensSeriesFromLedger(L, lensKey)[idx];
  }

  function getBakedBaselineUVec(profileTagOpt) {
    const pTag = (profileTagOpt && PROFILE_SPECS[profileTagOpt]) ? profileTagOpt : "Dunedin_22";
    const isNzJur = ((PROFILE_SPECS[pTag] && PROFILE_SPECS[pTag].jur) || "NZ") === "NZ";
    const vSpec = (isNzJur && LTFM_VINTAGES[activeLtfmVintageId] && !LTFM_VINTAGES[activeLtfmVintageId].isCanonical2025)
      ? LTFM_VINTAGES[activeLtfmVintageId]
      : null;
    if (!vSpec || !vSpec.bakedByCodeNum) return new Array(CATALOG.length).fill(0.0);
    return CATALOG.map(c => Number(vSpec.bakedByCodeNum[String(c.codeNum)]) || 0.0);
  }

  function evalLensTrajectory(idx0List, stArr, lensKey, forceGE, profileTag, harvYrsOpt, persistModeOpt) {
    const meta = LENS_META[lensKey] || LENS_META.lens4;
    const useSilo = meta.isSilo && !forceGE;
    if (idx0List.length === 0) return new Array(YEARS.length).fill(0.0);
    const uBase = getBakedBaselineUVec(profileTag);
    if (useSilo) {
      const sumSeries = new Array(YEARS.length).fill(0.0);
      idx0List.forEach(i0 => {
        const uTarget = (-stArr[i0]) * CATALOG[i0].refDir;
        if (Math.abs(uTarget - uBase[i0]) < 1e-12) return;
        const ui = uBase.slice();
        ui[i0] = uTarget;
        const sArr = lensSeriesFromLedger(evalVectorLedger(ui, profileTag, harvYrsOpt, persistModeOpt), lensKey);
        for (let t = 0; t < YEARS.length; t++) sumSeries[t] += sArr[t];
      });
      return sumSeries;
    }
    const uSub = uBase.slice();
    idx0List.forEach(i0 => { uSub[i0] = (-stArr[i0]) * CATALOG[i0].refDir; });
    return lensSeriesFromLedger(evalVectorLedger(uSub, profileTag, harvYrsOpt, persistModeOpt), lensKey);
  }

  function evalSubset(idx0List, stArr, lensKey, forceGE, profileTag, harvYrsOpt, persistModeOpt, auditIdxOpt) {
    const auditIdx = (auditIdxOpt !== undefined && auditIdxOpt !== null) ? auditIdxOpt : 42;
    const meta = LENS_META[lensKey] || LENS_META.lens4;
    const useSilo = meta.isSilo && !forceGE;
    if (idx0List.length === 0) {
      return { val: 0.0, claimed: 0.0, pvScale: 0.0, obegal4: 0.0, pv25: 0.0, debt65: 200.0, ledger: null };
    }
    const uBase = getBakedBaselineUVec(profileTag);
    if (useSilo) {
      let sumVal = 0.0, sumClm = 0.0, sumPvSc = 0.0, sumOb4 = 0.0, sumPv25 = 0.0;
      idx0List.forEach(i0 => {
        const uTarget = (-stArr[i0]) * CATALOG[i0].refDir;
        if (Math.abs(uTarget - uBase[i0]) < 1e-12) return;
        const ui = uBase.slice();
        ui[i0] = uTarget;
        const Li = evalVectorLedger(ui, profileTag, harvYrsOpt, persistModeOpt);
        sumVal  += lensValueFromLedger(Li, lensKey, auditIdx);
        sumClm  += Li.claimed4Yr;
        sumPvSc += Li.cumPVScale25B[auditIdx];
        sumOb4  += Li.obegal4Yr;
        sumPv25 += Li.pv25;
      });
      const uFull = uBase.slice();
      idx0List.forEach(i0 => { uFull[i0] = (-stArr[i0]) * CATALOG[i0].refDir; });
      const Lge = evalVectorLedger(uFull, profileTag, harvYrsOpt, persistModeOpt);
      return { val: sumVal, claimed: sumClm, pvScale: sumPvSc, obegal4: sumOb4, pv25: sumPv25, debt65: Lge.debtShock[Lge.debtShock.length - 1], ledger: Lge };
    }
    const uSub = uBase.slice();
    idx0List.forEach(i0 => { uSub[i0] = (-stArr[i0]) * CATALOG[i0].refDir; });
    const L = evalVectorLedger(uSub, profileTag, harvYrsOpt, persistModeOpt);
    return {
      val: lensValueFromLedger(L, lensKey, auditIdx),
      claimed: L.claimed4Yr,
      pvScale: L.cumPVScale25B[auditIdx],
      obegal4: L.obegal4Yr,
      pv25: L.pv25,
      debt65: L.debtShock[L.debtShock.length - 1],
      ledger: L
    };
  }

  function codesToPos(codeNums) {
    return codeNums.map(cn => CODE_TO_POS[cn]).filter(p => p !== undefined);
  }

  const PRESET_POS = {
    ANN_POS:  codesToPos([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]),
    UNA_POS:  codesToPos([21, 22, 23, 24, 25, 26, 27, 28, 29]),
    F16_POS:  codesToPos([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 21, 22, 23, 24, 25, 27, 28, 29, 51]),
    C26_POS:  codesToPos([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 21, 22, 23, 24, 25, 26, 27, 28, 29, 31, 32, 51]),
    DOM_POS:  codesToPos([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 21, 22, 23, 24, 25, 27, 28, 29]),
    RET_POS:  codesToPos([1, 2, 3, 4, 5, 9, 21, 22, 23, 24, 25, 27, 28]),
    CUTS_POS: codesToPos([2, 3, 4, 5, 9, 10, 11, 21, 22, 23, 24, 25, 26, 27, 28, 29, 51]),
    SS1_POS:  codesToPos([71, 72, 73, 74, 75, 76]),
    SS2_POS:  codesToPos([71, 72, 73, 74, 75, 76, 77, 78])
  };

  function parsePolicyExpression(exprRaw, currentState, currentHarvYrs, currentPersistMode) {
    const { ANN_POS, UNA_POS, F16_POS, C26_POS, DOM_POS, RET_POS, CUTS_POS, SS1_POS, SS2_POS } = PRESET_POS;
    const s = (exprRaw || "").trim().toLowerCase();
    let harvYrs = (currentHarvYrs === 15 || currentHarvYrs === 20 || currentHarvYrs === 25) ? currentHarvYrs : 20;
    let persistMode = currentPersistMode || "sustained";
    const nextState = new Array(CATALOG.length).fill(0);
    if (!s || s === "none" || s === "clear" || s === "off" || s === "ss0" || s === "baseline") {
      return { itemState: nextState, harvYrs, persistMode, onlyScheduleChanged: false };
    }
    const tokens = s.replace(/[\{\}\[\]\(\)]/g, " ").split(/[,;\s]+/).filter(Boolean);
    const schedMap = {
      harv15: 15, sched_a: 15, ss2_15: 15, "15y": 15,
      harv20: 20, sched_b: 20, ss2_20: 20, "20y": 20,
      harv25: 25, sched_c: 25, ss2_25: 25, "25y": 25
    };
    const persistMap = {
      sustained: "sustained", permanent: "sustained",
      pilot6: "pilot6", pilot: "pilot6", sunset6: "pilot6", boombust: "pilot6",
      pilot3: "pilot3", sunset3: "pilot3", "1term": "pilot3"
    };
    const nonSchedTokens = tokens.filter(t => {
      const k = t.replace(/^[+-]/, "");
      return !(k in schedMap) && !(k in persistMap);
    });
    tokens.forEach(t => {
      const k = t.replace(/^[+-]/, "");
      if (k in schedMap) harvYrs = schedMap[k];
      if (k in persistMap) persistMode = persistMap[k];
    });
    if (nonSchedTokens.length === 0) {
      return {
        itemState: Array.isArray(currentState) ? currentState.slice() : nextState,
        harvYrs,
        persistMode,
        onlyScheduleChanged: true
      };
    }
    nonSchedTokens.forEach(tok => {
      const hasPlus  = tok.startsWith("+");
      const hasMinus = tok.startsWith("-");
      const signMode = hasPlus ? +1 : -1;
      const core = (hasPlus || hasMinus) ? tok.slice(1) : tok;

      if (core === "ss0" || core === "baseline") { nextState.fill(0); return; }
      if (core === "ss1" || core === "ss1_2023") { SS1_POS.forEach(p => { nextState[p] = +1; }); return; }
      if (core === "ss2" || core === "ss2_2023" || core === "compact") { SS2_POS.forEach(p => { nextState[p] = +1; }); return; }
      if (core === "announced" || core === "announced_only") { ANN_POS.forEach(p => { nextState[p] = signMode; }); return; }
      if (core === "unannounced" || core === "unannounced_only") { UNA_POS.forEach(p => { nextState[p] = signMode; }); return; }
      if (core === "coalition_2026" || core === "full_2026") { C26_POS.forEach(p => { nextState[p] = signMode; }); return; }
      if (core === "road_not_taken" || core === "inverted_2026") { C26_POS.forEach(p => { nextState[p] = +1; }); return; }
      if (core === "inverted_ss1") { nextState.fill(0); C26_POS.forEach(p => { nextState[p] = +1; }); SS1_POS.forEach(p => { nextState[p] = +1; }); return; }
      if (core === "hole_2026_ss1") { nextState.fill(0); C26_POS.forEach(p => { nextState[p] = -1; }); SS1_POS.forEach(p => { nextState[p] = +1; }); return; }
      if (core === "hole_2026_ss2") { nextState.fill(0); C26_POS.forEach(p => { nextState[p] = -1; }); SS2_POS.forEach(p => { nextState[p] = +1; }); return; }
      if (core === "hole_ss1" || core === "post2024_ss1") { nextState.fill(0); F16_POS.forEach(p => { nextState[p] = -1; }); SS1_POS.forEach(p => { nextState[p] = +1; }); return; }
      if (core === "hole_ss2" || core === "post2024_ss2") { nextState.fill(0); F16_POS.forEach(p => { nextState[p] = -1; }); SS2_POS.forEach(p => { nextState[p] = +1; }); return; }
      if (core === "debtfirst" || core === "austerity70") { codesToPos([3, 9, 25, 78]).forEach(p => { nextState[p] = -1; }); return; }
      if (core === "all" || core === "full16" || core === "full_16") { F16_POS.forEach(p => { nextState[p] = signMode; }); return; }
      if (core === "dom15" || core === "domestic15") { DOM_POS.forEach(p => { nextState[p] = signMode; }); return; }
      if (core === "ret10" || core === "retrenchment10") { RET_POS.forEach(p => { nextState[p] = signMode; }); return; }
      if (core === "cuts12") { CUTS_POS.forEach(p => { nextState[p] = signMode; }); return; }

      const eraHit = resolveEraPresetMeta(core);
      if (eraHit) {
        const uEra = getEraUVec(eraHit.id);
        for (let p = 0; p < CATALOG.length; p++) nextState[p] = uDialToState(uEra[p], p);
        return;
      }
      if (core === "era_max_edge" || core === "historical_max_edge") {
        const uMax = getEraEnvelopeUVec("max");
        for (let p = 0; p < CATALOG.length; p++) nextState[p] = uDialToState(uMax[p], p);
        return;
      }
      if (core === "era_min_edge" || core === "historical_min_edge") {
        const uMin = getEraEnvelopeUVec("min");
        for (let p = 0; p < CATALOG.length; p++) nextState[p] = uDialToState(uMin[p], p);
        return;
      }
      if (core === "era_durable_ss1" || core === "durable_max_plus_ss1") {
        const uDur = getEraEnvelopeUVec("durable_ss1");
        for (let p = 0; p < CATALOG.length; p++) nextState[p] = uDialToState(uDur[p], p);
        return;
      }
      const pfxM = core.match(/^([eka])0*(\d{1,2})$/);
      if (pfxM) {
        const baseOff = (pfxM[1] === "k") ? 100 : (pfxM[1] === "e" ? 200 : 300);
        const cnP = baseOff + parseInt(pfxM[2], 10);
        const p = CODE_TO_POS[cnP];
        if (p !== undefined) {
          const uTarget = hasPlus ? 1.0 : (hasMinus ? -1.0 : CATALOG[p].constructiveOrient);
          nextState[p] = uDialToState(uTarget, p);
        }
        return;
      }

      const rng = core.match(/^c?0*(\d+)(?:\.\.|-|:)c?0*(\d+)$/);
      if (rng) {
        const a = parseInt(rng[1], 10), b = parseInt(rng[2], 10);
        for (let cn = Math.min(a, b); cn <= Math.max(a, b); cn++) {
          const p = CODE_TO_POS[cn];
          if (p !== undefined) {
            nextState[p] = (CATALOG[p].posOnly && !hasMinus) ? +1 : (CATALOG[p].posOnly && cn !== 78 ? +1 : signMode);
          }
        }
        return;
      }
      const numM = core.match(/^c?0*(\d+)$/);
      if (numM) {
        const cn = parseInt(numM[1], 10);
        const p = CODE_TO_POS[cn];
        if (p !== undefined) {
          nextState[p] = (CATALOG[p].posOnly && !hasMinus) ? +1 : (CATALOG[p].posOnly && cn !== 78 ? +1 : signMode);
        }
        return;
      }
      const hit = CATALOG.find(c => c.aliases.includes(core));
      if (hit) {
        nextState[hit.pos] = (hit.posOnly && !hasMinus) ? +1 : (hit.posOnly && hit.codeNum !== 78 ? +1 : signMode);
      }
    });
    return { itemState: nextState, harvYrs, persistMode, onlyScheduleChanged: false };
  }

  function stateToCanonicalExpr(stArr) {
    const { ANN_POS, UNA_POS, F16_POS, C26_POS, SS1_POS, SS2_POS } = PRESET_POS;
    const shk = [], ref = [];
    stArr.forEach((s, i) => {
      const code = CATALOG[i].code.toLowerCase();
      if (Math.abs(s) <= 1e-9) return;
      const mag = Math.abs(s);
      const scalePrefix = (Math.abs(mag - 1.0) > 1e-6) ? (Number(mag.toFixed(2)) + "*") : "";
      if (s < -1e-9) shk.push("-" + scalePrefix + code);
      else if (s > 1e-9) ref.push("+" + scalePrefix + code);
    });
    const legacyShk = stArr.every(s => Math.abs(s) <= 1e-9 || Math.abs(Math.abs(s) - 1.0) <= 1e-6);
    if (legacyShk) {
      for (let k = 0; k < shk.length; k++) shk[k] = shk[k].replace(/^-/, "");
    }
    for (let ei = 0; ei < (ERA_SPEC.eras || []).length; ei++) {
      const em = ERA_SPEC.eras[ei];
      const uE = getEraUVec(em.id);
      if (stArr.every((s, idx) => Math.abs(((-s) * CATALOG[idx].refDir) - uE[idx]) < 1e-9)) {
        return em.id;
      }
    }
    const exactMatch = (posList, val) => posList.every(p => stArr[p] === val) && stArr.every((s, p) => posList.includes(p) || s === 0);
    if (exactMatch(C26_POS, -1)) return "coalition_2026";
    if (exactMatch(C26_POS, +1)) return "road_not_taken";
    if (exactMatch(ANN_POS, -1)) return "announced";
    if (exactMatch(UNA_POS, -1)) return "unannounced";
    if (exactMatch(F16_POS, -1)) return "full16";
    if (exactMatch(SS1_POS, +1)) return "ss1 (+c71..c76)";
    if (exactMatch(SS2_POS, +1)) return "ss2 (+c71..c78)";
    if (C26_POS.every(p => stArr[p] === -1) && SS1_POS.every(p => stArr[p] === +1) && shk.length === C26_POS.length && ref.length === SS1_POS.length) return "hole_2026_ss1";
    if (C26_POS.every(p => stArr[p] === -1) && SS2_POS.every(p => stArr[p] === +1) && shk.length === C26_POS.length && ref.length === SS2_POS.length) return "hole_2026_ss2";
    return shk.concat(ref).join(", ") || "ss0";
  }

  function evalCulpritSplit(L, idx) {
    const i = Math.max(0, Math.min(L.years.length - 1, idx));
    const ss0 = L.debtBase[i];
    const fix = L.debtFixedGdpPct[i];
    const raw = L.debtShock[i];
    const dNum = fix - ss0;
    const dDen = raw - fix;
    const tot  = raw - ss0;
    const aNum = Math.abs(dNum), aDen = Math.abs(dDen);
    const denom = Math.max(1e-6, aNum + aDen);
    const shNum = Math.round((aNum / denom) * 100);
    const shDen = 100 - shNum;
    return { yr: L.years[i], ss0, fix, raw, dNum, dDen, tot, shNum, shDen, debtDom: aNum >= aDen };
  }

  function computeLocalRatesAndCamouflageMetrics(profileTag, stArr) {
    const pSp = PROFILE_SPECS[profileTag];
    if (!pSp) return null;
    const lr = pSp.localRates || {};
    const sym = pSp.currSym || "NZ$";
    const iso = pSp.currIso || "NZD";
    let posWt = 0.0, shkWt = 0.0;
    CATALOG.forEach(c => {
      const s = stArr[c.pos] || 0;
      if (s * c.refDir > 0) shkWt += c.claimed;
      else if (s * c.refDir < 0) posWt += c.claimed;
    });
    const refShare = Math.min(1.0, posWt / 18.0);
    const shkShare = Math.min(1.0, shkWt / 16.0);
    const effDiv30 = (lr.yr30_div_nat_curr_per_hh || 0) * (refShare - 0.55 * shkShare);
    const effPv60  = ((lr.pv2_60yr_div_nat_curr_per_hh || 0) / 1000.0) * (refShare - 0.55 * shkShare);
    const bkl26    = (lr.backlog_2026_pct || 60.0);
    const bkl56    = bkl26 + ((lr.backlog_2056_ref_pct || 26.4) - bkl26) * refShare + ((lr.backlog_2056_ss0_pct || 63.1) - bkl26) * (1.0 - refShare);
    const rcSpec   = RATES_CAP_CAMOUFLAGE_SPEC[profileTag] || null;
    const rcOn     = !!(ratesCapCamouflageEnabled && rcSpec);
    const sqzWt    = Math.max(0.0, 1.0 - refShare);
    const head56   = rcSpec ? (rcSpec.ss0HeadlineCapped2056PerHh * sqzWt + rcSpec.refConsolidated2056PerHh * refShare) : 0.0;
    const cons56   = rcSpec ? (rcSpec.ss0Consolidated2056PerHh * sqzWt + rcSpec.refConsolidated2056PerHh * refShare) : 0.0;
    const camo56   = Math.max(0.0, cons56 - head56);
    const drag56   = rcSpec ? (rcSpec.ss0ReopenedBreakFixDrag2056BCurrYr * sqzWt) : 0.0;
    const bklCap   = rcSpec ? (bkl26 + ((lr.backlog_2056_ref_pct || 26.4) - bkl26) * refShare + (rcSpec.ss0BacklogCapped2056Pct - bkl26) * sqzWt) : bkl56;
    const q1Wdg    = rcSpec ? (rcSpec.ss0Q1RegressiveWedge2056Pp * sqzWt) : 0.0;
    return {
      lr, sym, iso, refShare, shkShare, effDiv30, effPv60, bkl26, bkl56,
      rcSpec, rcOn, sqzWt, head56, cons56, camo56, drag56, bklCap, q1Wdg
    };
  }

  function computePayeArmMetrics(profileTag, stArr, ledgerOpt, activePayeArm) {
    const pSp = PROFILE_SPECS[profileTag];
    if (!pSp || !pSp.payeEquiv) return null;
    const pe  = pSp.payeEquiv;
    const sym = pSp.currSym || "NZ$";
    const u78Act = (CODE_TO_POS[78] !== undefined && stArr[CODE_TO_POS[78]] === 1) ? 1 : 0;
    const u06Act = (CODE_TO_POS[6]  !== undefined) ? (stArr[CODE_TO_POS[6]] || 0) : 0;
    const u75Act = (CODE_TO_POS[75] !== undefined && stArr[CODE_TO_POS[75]] === 1) ? 1 : 0;
    const u76Act = (CODE_TO_POS[76] !== undefined && stArr[CODE_TO_POS[76]] === 1) ? 1 : 0;
    const backed = (ledgerOpt && ledgerOpt.hasSS2Pos) ? ledgerOpt.ss2FundedShare : 1.0;
    const ss2CutPp = u78Act ? ((u75Act && u76Act) ? pe.delta_tau_l_pp : pe.c78_base_pp) * (0.22 + 0.78 * backed) : 0.0;
    const c06CutPp = (u06Act === -1) ? 0.71 : ((u06Act === 1) ? -0.71 : 0.0);
    const refCutPp = (ss2CutPp > 0.01) ? ss2CutPp : pe.delta_tau_l_pp;
    const sc = refCutPp / Math.max(0.01, pe.delta_tau_l_pp);
    const yB = pe.bench_y_curr || [25000, 65000, 95000];
    let cutPp = 0.0, r1New = 0.0, ratesNew = [], cArr = [], lifts = [];
    if (activePayeArm === 1) {
      cutPp = pe.arm1_cut_pp * sc;
      ratesNew = pe.rates_ss0_pct.map(r => Math.max(0.0, r - cutPp));
      cArr = pe.bench_cut_arm1.map(v => Math.round(v * sc));
      lifts = pe.bench_lift_arm1_pct.map(v => v * sc);
    } else if (activePayeArm === 2) {
      cutPp = pe.arm2_mid_cut_pp * sc;
      ratesNew = pe.rates_ss0_pct.map((r, idx) => (pe.thresholds_curr[idx] < pe.mid_cap_curr ? Math.max(0.0, r - cutPp) : r));
      cArr = pe.bench_cut_arm2.map(v => Math.round(v * sc));
      lifts = pe.bench_lift_arm2_pct.map(v => v * sc);
    } else {
      r1New = Math.max(0.0, pe.rates_ss0_pct[0] - (pe.rates_ss0_pct[0] - pe.rates_arm3_pct[0]) * sc);
      cutPp = pe.arm3_mid_cut_pp * sc;
      ratesNew = pe.rates_ss0_pct.map((r, idx) => (idx === 0 ? r1New : (pe.thresholds_curr[idx] < pe.mid_cap_curr ? Math.max(0.0, r - cutPp) : r)));
      cArr = pe.bench_cut_arm3.map(v => Math.round(v * sc));
      lifts = pe.bench_lift_arm3_pct.map(v => v * sc);
    }
    return {
      pe, sym, ss2CutPp, c06CutPp, refCutPp, sc, yB,
      cutPp, r1New, ratesNew, cArr, lifts
    };
  }

  function computeConsolidatedRealityMetrics(crDb, profileTag, fg4TwoPriceOn, fg4CorpMode, phiN, phiS) {
    if (!crDb || !crDb.profiles || !crDb.profiles[profileTag]) return null;
    const P = crDb.profiles[profileTag];
    const phiMean = 0.5 * ((Number(phiN) || 0.0) + (Number(phiS) || 0.0));
    const capRateShow = fg4TwoPriceOn ? P.capInfraRealSs0PctYr : P.capCpiRealPctYr;
    const capErosShow = fg4TwoPriceOn ? P.cgpiErosion30YrSs0Pct : 0.0;
    const fdiSel = (fg4CorpMode === "estonian") ? P.cumFdiLeakEstonianB : P.cumFdiLeakBlanketB;
    const capSel = (fg4CorpMode === "estonian") ? P.cumCapexEstonianB : P.cumCapexBlanketB;
    const fdiSaved = (P.cumFdiLeakBlanketB - P.cumFdiLeakEstonianB).toFixed(1);
    const capGain = (P.cumCapexEstonianB - P.cumCapexBlanketB).toFixed(1);

    const csvLines = [
      "Profile_ID,Mandate_ID,Axis1_Camouflage_Yr30_PerHH,Axis1_Cum_FDI_Leak_BCurr,Axis1_DualUse_Onshore_Pct,Axis2_Phi5,Axis2_Epicentre_OmegaFP,Axis2_Epicentre_CE_Pct,Axis3_Retreat_Prob_Ann,Axis3_Net_Haircut_Pct,Axis3_Debt_Yr75_PctGDP,Axis3_ROV_PV2_BCurr,Axis4_Terminal_Fossil_PctGDP,Axis4_Dom_NDC_Pct,Axis5_ZeroTier3_Floor_BCurr,E4_Contracts_Cleared,E4_Contracts_Total,E4_Shading_Rent"
    ];
    P.mandates.forEach(m => {
      csvLines.push([
        P.profileId, m.id, m.camPerHh, m.fdiLeakB, m.onshoreS5Pct, m.phi5, m.omegaFp, m.epCePct,
        m.retreatAnn, m.netHaircutPct, m.debt75PctGdp, m.rovPv2B, m.fossilEndPctGdp, m.ndcDomPct,
        m.zt3FloorB, m.kCleared, m.kTotal, `"${m.shadingRent}"`
      ].join(","));
    });
    return {
      P,
      phiMean,
      capRateShow,
      capErosShow,
      fdiSel,
      capSel,
      fdiSaved,
      capGain,
      csvText: csvLines.join("\n"),
      exportName: `Table47_ConsolidatedReality_Scorecard_${P.profileId}.csv`
    };
  }

  // ==========================================================================
  // WAVE 3B: HISTORICAL ERA VECTORS, 3-POSITION STEPPER & SWITCHING-COST LEDGER
  // ==========================================================================
  function uDialToState(uVal, posIdx) {
    const u = Number(uVal) || 0.0;
    if (Math.abs(u) < 1e-12) return 0;
    return (-u) * CATALOG[posIdx].refDir;
  }

  function uVecToStateArr(uVec) {
    return CATALOG.map((_, i) => uDialToState(uVec[i] || 0.0, i));
  }

  function resolveEraPresetMeta(idOrAlias) {
    if (String(idOrAlias || "").toLowerCase() === "era_key_english_2008_2017" || String(idOrAlias || "").toLowerCase() === "keyenglish_2008_2017") { idOrAlias = "era_english_2013_2017"; }
    const key = String(idOrAlias || "").trim().toLowerCase();
    if (!key || !Array.isArray(ERA_SPEC.eras)) return null;
    return ERA_SPEC.eras.find(
      e => e.id.toLowerCase() === key || (e.legacyAlias && e.legacyAlias.toLowerCase() === key)
    ) || null;
  }

  function getEraUVec(idOrAlias) {
    const meta = resolveEraPresetMeta(idOrAlias);
    const u = new Array(CATALOG.length).fill(0.0);
    if (!meta || !meta.dialsByCodeNum) return u;
    Object.keys(meta.dialsByCodeNum).forEach(cnStr => {
      const p = CODE_TO_POS[parseInt(cnStr, 10)];
      if (p !== undefined) u[p] = Number(meta.dialsByCodeNum[cnStr]) || 0.0;
    });
    return u;
  }

  function getEraEnvelopeUVec(mode) {
    const erasList = (ERA_SPEC.eras || []).filter(e => !e.isCounterfactual);
    const cols = erasList.map(e => getEraUVec(e.id));
    const uOut = new Array(CATALOG.length).fill(0.0);
    if (cols.length === 0) return uOut;
    for (let i = 0; i < CATALOG.length; i++) {
      const cSgn = CATALOG[i].constructiveOrient;
      let best = cSgn * cols[0][i];
      for (let e = 1; e < cols.length; e++) {
        const score = cSgn * cols[e][i];
        best = (mode === "min") ? Math.min(best, score) : Math.max(best, score);
      }
      uOut[i] = CATALOG[i].posOnly ? Math.max(0.0, cSgn * best) : (cSgn * best);
    }
    if (mode === "durable_ss1") {
      PRESET_POS.SS1_POS.forEach(p => { uOut[p] = CATALOG[p].constructiveOrient; });
    }
    return uOut;
  }

  function getEraStepperTargets(idOrAlias) {
    const erasAll = ERA_SPEC.eras || [];
    const meta = resolveEraPresetMeta(idOrAlias);
    if (!meta) return null;
    const eRef = erasAll.findIndex(e => e.id === meta.id);
    const histIdx = erasAll.map((e, idx) => (e.isCounterfactual ? -1 : idx)).filter(idx => idx >= 0);

    let uPrior = new Array(CATALOG.length).fill(0.0);
    let priorId = "baseline_pre_2008";
    let priorLabel = "Pre-2008 Base (0)";

    if (meta.isCounterfactual) {
      const prevHist = histIdx.filter(ix => ix < eRef);
      if (prevHist.length >= 2) {
        const pIx = prevHist[prevHist.length - 2];
        uPrior = getEraUVec(erasAll[pIx].id);
        priorId = erasAll[pIx].id;
        priorLabel = erasAll[pIx].shortLabel;
      } else if (prevHist.length === 1) {
        const pIx = prevHist[0];
        uPrior = getEraUVec(erasAll[pIx].id);
        priorId = erasAll[pIx].id;
        priorLabel = erasAll[pIx].shortLabel;
      }
    } else {
      const posH = histIdx.indexOf(eRef);
      if (posH > 0) {
        const pIx = histIdx[posH - 1];
        uPrior = getEraUVec(erasAll[pIx].id);
        priorId = erasAll[pIx].id;
        priorLabel = erasAll[pIx].shortLabel;
      }
    }

    const uEnacted = getEraUVec(meta.id);
    const uNextSS1 = CATALOG.map(c => (c.posOnly ? Math.max(0.0, c.constructiveOrient) : c.constructiveOrient));

    let uNextChron = uNextSS1.slice();
    let nextChronId = "constructive_ss1_frontier";
    if (meta.isCounterfactual) {
      const nextHist = histIdx.filter(ix => ix > eRef);
      if (nextHist.length > 0) {
        uNextChron = getEraUVec(erasAll[nextHist[0]].id);
        nextChronId = erasAll[nextHist[0]].id;
      }
    } else {
      const posH = histIdx.indexOf(eRef);
      if (posH >= 0 && posH < histIdx.length - 1) {
        uNextChron = getEraUVec(erasAll[histIdx[posH + 1]].id);
        nextChronId = erasAll[histIdx[posH + 1]].id;
      }
    }

    return {
      eraId: meta.id,
      shortLabel: meta.shortLabel,
      profileAnchor: meta.profileAnchor,
      ltfmVintage: meta.ltfmVintage || CANONICAL_LTFM_ID,
      shockLtfmVintage: meta.shockLtfmVintage || "",
      explorerProfileTag: meta.explorerProfileTag,
      priorId,
      priorLabel,
      nextChronId,
      uPrior,
      uEnacted,
      uNextChron,
      uNextSS1
    };
  }

  function applyEraStepperPositions(idOrAlias, stepPosArr) {
    const T = getEraStepperTargets(idOrAlias);
    if (!T) return new Array(CATALOG.length).fill(0.0);
    return CATALOG.map((_, i) => {
      const sp = stepPosArr ? (stepPosArr[i] || 0) : 0;
      if (sp < 0) return T.uPrior[i];
      if (sp > 0) return T.uNextSS1[i];
      return T.uEnacted[i];
    });
  }

  function getRowPolarityOptions(posIdx, eraTargets, currentStateVal) {
    const c = CATALOG[posIdx];
    const curS = Number(currentStateVal) || 0.0;
    const baseVals = c.posOnly ? [0.0, 1.0] : [-1.0, 0.0, 1.0];
    const extraVals = [];
    if (!c.posOnly) {
      if (Math.abs(Math.abs(curS) - 0.5) < 1e-6) extraVals.push(curS > 0 ? 0.5 : -0.5);
      if (eraTargets) {
        [eraTargets.uPrior[posIdx], eraTargets.uEnacted[posIdx], eraTargets.uNextChron[posIdx]].forEach(uV => {
          const sV = uDialToState(uV, posIdx);
          if (Math.abs(Math.abs(sV) - 0.5) < 1e-6) extraVals.push(sV > 0 ? 0.5 : -0.5);
        });
      }
    }
    const merged = baseVals.concat(extraVals);
    const uniq = [];
    merged.sort((a, b) => a - b).forEach(v => {
      if (!uniq.some(x => Math.abs(x - v) < 1e-6)) uniq.push(v);
    });

    const sPrior = eraTargets ? uDialToState(eraTargets.uPrior[posIdx], posIdx) : null;
    const sEnact = eraTargets ? uDialToState(eraTargets.uEnacted[posIdx], posIdx) : null;
    const sNext  = eraTargets ? uDialToState(eraTargets.uNextChron[posIdx], posIdx) : null;

    return uniq.map(sVal => {
      const uVal = (Math.abs(sVal) < 1e-12) ? 0.0 : ((-sVal) * c.refDir);
      let baseLbl = "Off";
      if (c.posOnly) {
        baseLbl = (sVal > 1e-9) ? ("+On (" + (c.codeNum <= 76 ? "SS1" : "SS2") + ")") : "Off";
      } else if (Math.abs(sVal + 0.5) < 1e-6) {
        baseLbl = "-1/2";
      } else if (Math.abs(sVal - 0.5) < 1e-6) {
        baseLbl = "+1/2";
      } else if (sVal < -1e-9) {
        baseLbl = eraTargets ? "Shock" : "Shock";
      } else if (sVal > 1e-9) {
        baseLbl = eraTargets ? "+Ref" : "+Reform";
      }
      const isPrior = (sPrior !== null && Math.abs(sVal - sPrior) < 1e-6);
      const isEnact = (sEnact !== null && Math.abs(sVal - sEnact) < 1e-6);
      const isNext  = (sNext  !== null && Math.abs(sVal - sNext)  < 1e-6);
      return {
        sVal,
        uVal,
        baseLbl,
        isPrior,
        isEnact,
        isNext
      };
    });
  }

  function evaluateSwitchingChain(uWaypoints, labelsOpt) {
    const nC = CATALOG.length;
    const nW = Array.isArray(uWaypoints) ? uWaypoints.length : 0;
    if (nW < 2) {
      return {
        totalStartupSunkB: 0.0,
        totalWindDownSunkB: 0.0,
        totalSunkFiscalB: 0.0,
        totalWhipsawExcessB: 0.0,
        totalJobLossFte: 0.0,
        totalChurnRatchet: 0.0,
        steps: []
      };
    }
    const priorCumDown = new Array(nC).fill(0.0);
    const byCommitSunk = new Array(nC).fill(0.0);
    const byCommitFte = new Array(nC).fill(0.0);
    const byCommitChurn = new Array(nC).fill(0.0);
    const steps = [];

    let totalStartup = 0.0, totalWindDown = 0.0, totalFte = 0.0, totalChurn = 0.0;
    for (let s = 0; s < nW - 1; s++) {
      const uPrev = uWaypoints[s];
      const uNext = uWaypoints[s + 1];
      let stUp = 0.0, stDown = 0.0, stFte = 0.0, stChurn = 0.0;
      for (let i = 0; i < nC; i++) {
        const du = (uNext[i] || 0.0) - (uPrev[i] || 0.0);
        if (Math.abs(du) < 1e-15) continue;
        const dCon = CATALOG[i].constructiveOrient * du;
        const upImp = Math.max(0.0, dCon);
        const dnImp = Math.max(0.0, -dCon);
        const flipOverlap = Math.min(upImp, priorCumDown[i]);
        const sw = CATALOG[i].switchingCost;

        const cUp = sw.startupSunkB * upImp;
        const cDn = sw.windDownSunkB * dnImp;
        const cFte = sw.windDownFte * dnImp;
        const cRat = sw.churnRatchet * (dnImp + flipOverlap);

        priorCumDown[i] += dnImp;
        byCommitSunk[i] += cUp + cDn;
        byCommitFte[i] += cFte;
        byCommitChurn[i] += cRat;

        stUp += cUp;
        stDown += cDn;
        stFte += cFte;
        stChurn += cRat;
      }
      totalStartup += stUp;
      totalWindDown += stDown;
      totalFte += stFte;
      totalChurn += stChurn;
      const lblA = (labelsOpt && labelsOpt[s]) ? labelsOpt[s] : ("w" + s);
      const lblB = (labelsOpt && labelsOpt[s + 1]) ? labelsOpt[s + 1] : ("w" + (s + 1));
      steps.push({
        label: lblA + " -> " + lblB,
        startupSunkB: stUp,
        windDownSunkB: stDown,
        totalSunkB: stUp + stDown,
        jobLossFte: stFte,
        churnRatchet: stChurn
      });
    }

    let directSunk = 0.0;
    const u0 = uWaypoints[0], uEnd = uWaypoints[nW - 1];
    for (let i = 0; i < nC; i++) {
      const dNet = CATALOG[i].constructiveOrient * ((uEnd[i] || 0.0) - (u0[i] || 0.0));
      const sw = CATALOG[i].switchingCost;
      directSunk += sw.startupSunkB * Math.max(0.0, dNet) + sw.windDownSunkB * Math.max(0.0, -dNet);
    }

    return {
      totalStartupSunkB: totalStartup,
      totalWindDownSunkB: totalWindDown,
      totalSunkFiscalB: totalStartup + totalWindDown,
      totalWhipsawExcessB: (totalStartup + totalWindDown) - directSunk,
      totalJobLossFte: totalFte,
      totalChurnRatchet: totalChurn,
      byCommitSunk,
      byCommitFte,
      byCommitChurn,
      steps
    };
  }

  function evaluateCanonicalHistoricalChains() {
    const z0 = new Array(CATALOG.length).fill(0.0);
    const erasAll = ERA_SPEC.eras || [];
    const histEras = erasAll.filter(e => !e.isCounterfactual);
    const cfIdx = erasAll.findIndex(e => e.isCounterfactual);
    const cfEra = (cfIdx >= 0) ? erasAll[cfIdx] : null;
    const uDurSS1 = getEraEnvelopeUVec("durable_ss1");

    const enactedWaypoints = [z0].concat(histEras.map(e => getEraUVec(e.id)));
    const enactedLabels = ["baseline_pre_2008"].concat(histEras.map(e => e.id));
    const enactedChain = evaluateSwitchingChain(enactedWaypoints, enactedLabels);

    const enactedRebuildChain = evaluateSwitchingChain(
      enactedWaypoints.concat([uDurSS1]),
      enactedLabels.concat(["durable_max_plus_ss1"])
    );

    let durableWaypoints;
    let durableLabels;
    if (histEras.length > 0 && cfEra) {
      const prevHistBeforeCf = erasAll.slice(0, cfIdx).filter(e => !e.isCounterfactual);
      const durablePrefix = (prevHistBeforeCf.length >= 2)
        ? prevHistBeforeCf.slice(0, prevHistBeforeCf.length - 1)
        : [histEras[0]];
      durableWaypoints = [z0]
        .concat(durablePrefix.map(e => getEraUVec(e.id)))
        .concat([getEraUVec(cfEra.id), uDurSS1]);
      durableLabels = ["baseline_pre_2008"]
        .concat(durablePrefix.map(e => e.id))
        .concat([cfEra.id, "durable_max_plus_ss1"]);
    } else {
      durableWaypoints = [z0, getEraEnvelopeUVec("max"), uDurSS1];
      durableLabels = ["baseline_pre_2008", "historical_max_edge", "durable_max_plus_ss1"];
    }
    const durableChain = evaluateSwitchingChain(durableWaypoints, durableLabels);

    return {
      enactedChain,
      enactedRebuildChain,
      durableChain,
      avoidableSunkB: enactedRebuildChain.totalSunkFiscalB - durableChain.totalSunkFiscalB,
      avoidableFte: enactedRebuildChain.totalJobLossFte - durableChain.totalJobLossFte,
      avoidableChurnRatchet: enactedRebuildChain.totalChurnRatchet - durableChain.totalChurnRatchet
    };
  }

  function evaluateLiveEraSwitchingTelemetry(activeEraId, uActiveIn) {
    const nC = CATALOG.length;
    const z0 = new Array(nC).fill(0.0);
    const uAct = Array.isArray(uActiveIn)
      ? CATALOG.map((_, i) => Number(uActiveIn[i]) || 0.0)
      : z0.slice();
    const canon = evaluateCanonicalHistoricalChains();
    const erasAll = ERA_SPEC.eras || [];
    const histEras = erasAll.filter(e => !e.isCounterfactual);
    const cfIdx = erasAll.findIndex(e => e.isCounterfactual);
    const uDurSS1 = getEraEnvelopeUVec("durable_ss1");
    const directMonotoneChain = evaluateSwitchingChain(
      [z0, uDurSS1],
      ["baseline_pre_2008", "durable_max_plus_ss1"]
    );

    const meta = activeEraId ? resolveEraPresetMeta(activeEraId) : null;
    if (!meta) {
      const activeStep = evaluateSwitchingChain([z0, uAct], ["ss0_2023", "active_selection"]);
      const enactedStep = evaluateSwitchingChain([z0, z0], ["ss0_2023", "ss0_2023"]);
      let liveWaypoints;
      let liveLabels;
      let pathShortLabels;
      if (histEras.length > 0) {
        const lastHist = histEras[histEras.length - 1];
        const uLastEnacted = getEraUVec(lastHist.id);
        const uMerged = CATALOG.map((c, i) => {
          const isHistPrefix = (c.codeNum >= 100);
          if (isHistPrefix && Math.abs(uAct[i]) < 1e-12) {
            return uLastEnacted[i];
          }
          return uAct[i];
        });
        const prefixEras = histEras.slice(0, histEras.length - 1);
        liveWaypoints = [z0]
          .concat(prefixEras.map(e => getEraUVec(e.id)))
          .concat([uMerged, uDurSS1]);
        liveLabels = ["baseline_pre_2008"]
          .concat(prefixEras.map(e => e.id))
          .concat(["active_2023_2026_selection", "durable_max_plus_ss1"]);
        pathShortLabels = ["Pre-2008"]
          .concat(prefixEras.map(e => e.shortLabel))
          .concat(["Active Selection", "SS1"]);
      } else {
        liveWaypoints = [z0, uAct, uDurSS1];
        liveLabels = ["baseline_pre_2008", "active_selection", "durable_max_plus_ss1"];
        pathShortLabels = ["Pre-2008", "Active Selection", "SS1"];
      }
      const liveRebuildChain = evaluateSwitchingChain(liveWaypoints, liveLabels);
      const refDurable = canon.durableChain;
      return {
        hasReferenceEra: false,
        eraId: "",
        eraShortLabel: "Active Selection",
        profileAnchor: "NZ_Dunedin1972",
        priorId: "ss0_2023",
        priorLabel: "SS0 2023 Base",
        isModifiedFromEnacted: CATALOG.some((_, i) => Math.abs(uAct[i]) > 1e-9),
        activeStep,
        enactedStep,
        deltaVsEnacted: {
          startupSunkB: activeStep.totalStartupSunkB,
          windDownSunkB: activeStep.totalWindDownSunkB,
          totalSunkB: activeStep.totalSunkFiscalB,
          jobLossFte: activeStep.totalJobLossFte,
          churnRatchet: activeStep.totalChurnRatchet
        },
        pathShortLabels,
        liveRebuildChain,
        eraEnactedToSS1Chain: canon.enactedRebuildChain,
        durableChain: refDurable,
        durableLabel: "Durable Keep-2017 Path",
        liveAvoidableSunkB: liveRebuildChain.totalSunkFiscalB - refDurable.totalSunkFiscalB,
        liveAvoidableFte: liveRebuildChain.totalJobLossFte - refDurable.totalJobLossFte,
        liveAvoidableChurnRatchet: liveRebuildChain.totalChurnRatchet - refDurable.totalChurnRatchet,
        deltaChainWhipsawVsEraEnactedB: liveRebuildChain.totalWhipsawExcessB - canon.enactedRebuildChain.totalWhipsawExcessB,
        deltaChainSunkVsEraEnactedB: liveRebuildChain.totalSunkFiscalB - canon.enactedRebuildChain.totalSunkFiscalB
      };
    }

    const T = getEraStepperTargets(meta.id);
    const priorMeta = resolveEraPresetMeta(T.priorId);
    const priorShortLabel = priorMeta ? priorMeta.shortLabel : "Pre-2008 Base";
    const activeStep = evaluateSwitchingChain([T.uPrior, uAct], [T.priorId, "active_selection"]);
    const enactedStep = evaluateSwitchingChain([T.uPrior, T.uEnacted], [T.priorId, meta.id]);
    const isModifiedFromEnacted = CATALOG.some((_, i) => Math.abs(uAct[i] - (T.uEnacted[i] || 0.0)) > 1e-9);

    const deltaVsEnacted = {
      startupSunkB: activeStep.totalStartupSunkB - enactedStep.totalStartupSunkB,
      windDownSunkB: activeStep.totalWindDownSunkB - enactedStep.totalWindDownSunkB,
      totalSunkB: activeStep.totalSunkFiscalB - enactedStep.totalSunkFiscalB,
      jobLossFte: activeStep.totalJobLossFte - enactedStep.totalJobLossFte,
      churnRatchet: activeStep.totalChurnRatchet - enactedStep.totalChurnRatchet
    };

    const idxAll = erasAll.findIndex(e => e.id === meta.id);
    let prefixHist = [];
    if (meta.isCounterfactual) {
      const prevHistAll = erasAll.slice(0, idxAll).filter(e => !e.isCounterfactual);
      prefixHist = (prevHistAll.length >= 2) ? prevHistAll.slice(0, prevHistAll.length - 1) : [];
    } else {
      const posH = histEras.findIndex(e => e.id === meta.id);
      prefixHist = (posH > 0) ? histEras.slice(0, posH) : [];
    }

    const liveWaypoints = [z0]
      .concat(prefixHist.map(e => getEraUVec(e.id)))
      .concat([uAct, uDurSS1]);
    const liveLabels = ["baseline_pre_2008"]
      .concat(prefixHist.map(e => e.id))
      .concat([meta.id + (isModifiedFromEnacted ? "_active" : ""), "durable_max_plus_ss1"]);
    const pathShortLabels = ["Pre-2008"]
      .concat(prefixHist.map(e => e.shortLabel))
      .concat([meta.shortLabel + (isModifiedFromEnacted ? "*" : ""), "SS1"]);
    const liveRebuildChain = evaluateSwitchingChain(liveWaypoints, liveLabels);

    const eraEnactedWaypoints = [z0]
      .concat(prefixHist.map(e => getEraUVec(e.id)))
      .concat([T.uEnacted, uDurSS1]);
    const eraEnactedLabels = ["baseline_pre_2008"]
      .concat(prefixHist.map(e => e.id))
      .concat([meta.id, "durable_max_plus_ss1"]);
    const eraEnactedToSS1Chain = evaluateSwitchingChain(eraEnactedWaypoints, eraEnactedLabels);

    const ardernSiblingIdx = (cfIdx >= 1) ? (cfIdx - 1) : 0;
    const useKeep2017Durable = (cfIdx >= 0 && idxAll >= ardernSiblingIdx);
    const refDurable = useKeep2017Durable ? canon.durableChain : directMonotoneChain;
    const durableLabel = useKeep2017Durable ? "Durable Keep-2017 Path" : "Direct Durable SS1 Build";

    return {
      hasReferenceEra: true,
      eraId: meta.id,
      eraShortLabel: meta.shortLabel,
      profileAnchor: meta.profileAnchor,
      priorId: T.priorId,
      priorLabel: priorShortLabel,
      isModifiedFromEnacted,
      activeStep,
      enactedStep,
      deltaVsEnacted,
      pathShortLabels,
      liveRebuildChain,
      eraEnactedToSS1Chain,
      durableChain: refDurable,
      durableLabel,
      liveAvoidableSunkB: liveRebuildChain.totalSunkFiscalB - refDurable.totalSunkFiscalB,
      liveAvoidableFte: liveRebuildChain.totalJobLossFte - refDurable.totalJobLossFte,
      liveAvoidableChurnRatchet: liveRebuildChain.totalChurnRatchet - refDurable.totalChurnRatchet,
      deltaChainWhipsawVsEraEnactedB: liveRebuildChain.totalWhipsawExcessB - eraEnactedToSS1Chain.totalWhipsawExcessB,
      deltaChainSunkVsEraEnactedB: liveRebuildChain.totalSunkFiscalB - eraEnactedToSS1Chain.totalSunkFiscalB
    };
  }

    return {
      CATALOG,
      ERA_SPEC,
      CODE_TO_POS,
      PRESET_POS,
      PROFILE_SPECS,
      CH_SPEC,
      RATES_CAP_CAMOUFLAGE_SPEC,
      SDG_CATALOG,
      ACT_REGIONS,
      POP_W,
      LANE_META,
      LENS_META,
      YEARS,
      DEBT_B0,
      evalDoc3Surf,
      composePolicyBundle,
      computeSingleActuarialLedger,
      evalSdgDualLedger,
      evalVectorLedger,
      setSdgFeedback,
      getSdgFeedback,
      setDcConditionality,
      getDcConditionality,
      setRatesCapCamouflage,
      getRatesCapCamouflage,
      LTFM_VINTAGES,
      CANONICAL_LTFM_ID,
      setActiveLtfmVintage,
      getActiveLtfmVintage,
      getLtfmVintageSpec,
      stateToUVec,
      lensSeriesFromLedger,
      lensValueFromLedger,
      evalLensTrajectory,
      evalSubset,
      codesToPos,
      parsePolicyExpression,
      stateToCanonicalExpr,
      evalCulpritSplit,
      computeLocalRatesAndCamouflageMetrics,
      computePayeArmMetrics,
      computeConsolidatedRealityMetrics,
      uDialToState,
      uVecToStateArr,
      resolveEraPresetMeta,
      getEraUVec,
      getEraEnvelopeUVec,
      getEraStepperTargets,
      applyEraStepperPositions,
      getRowPolarityOptions,
      evaluateSwitchingChain,
      evaluateCanonicalHistoricalChains,
      evaluateLiveEraSwitchingTelemetry
    };
  }

  const IGW_MIRAGE_CORE = { createMirageEngine };
  root.IGW_MIRAGE_CORE = IGW_MIRAGE_CORE;
  if (typeof module !== "undefined" && module.exports) {
    module.exports = IGW_MIRAGE_CORE;
  }
})(typeof globalThis !== "undefined" ? globalThis : this);
