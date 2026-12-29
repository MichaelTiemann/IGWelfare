/* Layer 3 Thin UX, SVG Compiler & DOM Controller for the IGWelfare Sankey Explorer.
 * Consumes Layer 1 JSON (#sankey-embedded-db) and Layer 2 Math (globalThis.IGW_SANKEY_CORE).
 */
(function() {
  "use strict";

  const Core = globalThis.IGW_SANKEY_CORE;
  if (!Core) {
    throw new Error("IGW_SANKEY_CORE must be loaded before sankey_ui.js");
  }

  const {
    CANON_PROFILES,
    CANON_PHASES,
    computeRegionalKappa4,
    computeSS0CouncilPoolLeverage,
    buildPhiAdjustedView,
    buildCrownOnlyView,
    interpPhiSeries,
    hexToRgbArr,
    placeCalloutBox,
    computeLocalRatesMetrics
  } = Core;

  const DB = JSON.parse(document.getElementById("sankey-embedded-db").textContent);

  let activeProfile = "NZ_Dunedin1972";      // primary profile for KPIs / Table 14-15 / phi diagnostics
  let activeProfiles = ["NZ_Dunedin1972"];   // 1..3 profiles
  let activeLedger  = "fiscal";              // "fiscal" (29-node, 6-gate) | "fates" (18-node, 5-stage)
  let activeLayout  = "single";              // preset alias ("single" | "drift2" | "pair2" | "stack3" | "arc4" | "custom")
  let activeRegion  = "National";            // primary region for KPIs / Table 14-15 / local-rates strip
  let activeRegions = ["National"];          // 1..6 regions (Shift-Click multi-select)
  let activePhase   = "SS0";                 // T0 | T2009 | SS0 | SS1 | SS2
  let activePosterPhases = ["SS0"];          // 1..5 phases

  let activeSdgMode = false;
  let activeGovScope = "consolidated";
  let phiRetainReform = 0.00; // Default for SS1/SS2 & multi-regime views: 0.00 (100% National Equalization)
  let phiRetainSS0    = 1.00; // Default for SS0/T0-only views: 1.00 (Today's Local-Council Silo Status Quo)
  let activePhiRetain = 1.00; // Synced dynamically to phiRetainSS0 (on SS0/T0) or phiRetainReform (on SS1/SS2)
  const crownProfileMemo = {};
  const phiProfileMemo = {};

  function getActiveProfilesToShow() {
    return Core.getOrderedProfiles(activeProfiles, activeProfile);
  }

  function getCanonRegionsForProfile(profId) {
    return Core.getCanonRegionsForProfile(DB, profId, activeSdgMode);
  }

  function resolveRegionForProfile(profId, reqReg) {
    return Core.resolveRegionForProfile(DB, profId, reqReg, activeSdgMode);
  }

  function getActiveRegionsToShow(profId) {
    return Core.getOrderedRegions(DB, profId || activeProfile, activeRegions, activeRegion, activeSdgMode);
  }

  function getActivePhasesToShow() {
    return Core.getOrderedPhases(activePosterPhases, activePhase);
  }

  function getActivePanelSpecs() {
    return Core.buildPanelSpecs(
      DB,
      getActiveProfilesToShow(),
      getActiveRegionsToShow(activeProfile),
      getActivePhasesToShow(),
      activeRegion,
      activePhase,
      activeSdgMode
    );
  }

  function isPreReformOnlyView() {
    const phs = (getActiveProfilesToShow().length > 1 || getActiveRegionsToShow(activeProfile).length > 1)
      ? [activePhase]
      : getActivePhasesToShow();
    return Core.isPreReformOnlyPhases(phs);
  }

  function syncActivePhiForRegimeContext() {
    activePhiRetain = isPreReformOnlyView() ? phiRetainSS0 : phiRetainReform;
    const sld = document.getElementById("phiRetainSlider");
    const txt = document.getElementById("phiRetainValTxt");
    if (sld) sld.value = activePhiRetain.toFixed(2);
    if (txt) txt.textContent = activePhiRetain.toFixed(2);
    document.querySelectorAll(".phi-quick-btn").forEach(b => {
      b.classList.toggle("active", Math.abs(parseFloat(b.dataset.phi) - activePhiRetain) < 0.01);
    });
  }

  function setPosterPhasesFromLayout(layoutKey) {
    const mapped = Core.posterPhasesForLayout(layoutKey, activePhase);
    if (mapped) activePosterPhases = mapped;
    if (activePosterPhases.length > 1) {
      activeProfiles = [activeProfile];
      activeRegions  = [activeRegion];
    }
  }

  function syncPosterPhaseButtonsUI() {
    let profs  = getActiveProfilesToShow();
    let regs   = getActiveRegionsToShow(activeProfile);
    let phases = getActivePhasesToShow();

    // Enforce strict 3-way mutual exclusion: at most ONE axis (Profile, Region, or Regime) may stack >1 item
    if (profs.length > 1) {
      regs   = [resolveRegionForProfile(activeProfile, activeRegion)];
      phases = [activePhase];
      activeRegions      = regs.slice();
      activePosterPhases = phases.slice();
    } else if (regs.length > 1) {
      phases = [activePhase];
      activePosterPhases = phases.slice();
    }
    if (profs.length === 1)  activeProfile = profs[0];
    if (regs.length === 1)   activeRegion  = regs[0];
    if (phases.length === 1) activePhase   = phases[0];

    const multiProf  = profs.length > 1;
    const multiReg   = regs.length > 1;
    const multiPhase = phases.length > 1;

    document.querySelectorAll(".prof-btn").forEach(b => {
      b.classList.toggle("active", profs.indexOf(b.dataset.prof) !== -1);
    });
    document.querySelectorAll(".reg-btn").forEach(b => {
      b.classList.toggle("active", regs.indexOf(b.dataset.reg) !== -1);
    });
    document.querySelectorAll(".phase-btn").forEach(b => {
      b.classList.toggle("active", phases.indexOf(b.dataset.ph) !== -1);
    });

    const allBtn = document.getElementById("btnPosterAll4");
    if (allBtn) {
      const lockRegime = (multiProf || multiReg);
      allBtn.classList.toggle("active", phases.length === CANON_PHASES.length && !lockRegime);
      allBtn.disabled = lockRegime;
      allBtn.style.opacity = lockRegime ? "0.45" : "1";
      allBtn.title = multiProf
        ? "Select a single Profile first to stack all 5 regimes (multi-select is active on Profile)"
        : (multiReg
            ? "Select a single Region first to stack all 5 regimes (multi-select is active on Region)"
            : "Stack all 5 regimes (T0 → T2009 → SS0 → SS1 → SS2) for the active profile & region");
    }

    const pHint = document.getElementById("profMultiHint");
    const rHint = document.getElementById("phaseMultiHint");
    if (pHint) {
      pHint.textContent = multiPhase
        ? "Radio (Regimes stacked)"
        : (multiReg ? "Radio (Regions stacked)" : (multiProf ? `${profs.length} stacked · Click=1` : "Shift-Click: multi"));
      pHint.classList.toggle("locked", multiPhase || multiReg);
    }
    if (rHint) {
      rHint.textContent = multiProf
        ? "Radio (Profiles stacked)"
        : (multiReg ? "Radio (Regions stacked)" : (multiPhase ? `${phases.length} stacked · Click=1` : "Shift-Click: multi"));
      rHint.classList.toggle("locked", multiProf || multiReg);
    }
  }

  function baseProfData() {
    return Core.getRawProfile(DB, activeProfile, activeSdgMode);
  }

  function profData() {
    const rawBp = baseProfData();
    const preOnly = isPreReformOnlyView();
    const effPhi  = preOnly ? phiRetainSS0 : phiRetainReform;
    const needsPhi = preOnly ? (effPhi < 0.9995) : (effPhi > 0.0005);
    const modeTag  = preOnly ? `ss0cf_${effPhi.toFixed(2)}` : `ref_${effPhi.toFixed(2)}`;
    const phiKey   = `${activeProfile}|${activeSdgMode ? 1 : 0}|${modeTag}`;
    const bp = needsPhi ? buildPhiAdjustedView(rawBp, effPhi, phiKey, preOnly, phiProfileMemo) : rawBp;
    if (activeGovScope === "crown" && activeLedger === "fiscal") {
      return buildCrownOnlyView(bp, `${phiKey}|crown`, crownProfileMemo);
    }
    return bp;
  }

  function handleRegionButtonClick(regKey, evt) {
    if (evt && (evt.shiftKey || evt.ctrlKey || evt.metaKey)) {
      if (getActiveProfilesToShow().length > 1) {
        activeProfiles = [activeProfile];
      }
      if (getActivePhasesToShow().length > 1) {
        activePosterPhases = [activePhase];
        activeLayout = "single";
      }
      const cur = getActiveRegionsToShow(activeProfile);
      if (cur.indexOf(regKey) !== -1) {
        if (cur.length > 1) {
          activeRegions = cur.filter(x => x !== regKey);
          if (activeRegion === regKey) activeRegion = activeRegions[0];
        }
      } else {
        const canon = getCanonRegionsForProfile(activeProfile);
        activeRegions = canon.filter(x => x === regKey || cur.indexOf(x) !== -1);
        activeRegion = regKey;
      }
    } else {
      activeRegion  = regKey;
      activeRegions = [regKey];
    }
    syncPosterPhaseButtonsUI();
    renderExplorer();
  }

  function syncRegionButtonsForProfile() {
    const P = profData();
    const regs = P.domRegions || ["Rural", "Small", "Large", "Auckland"];
    const pw = P.popWeights || [0.16, 0.24, 0.259, 0.341];
    const cs = P.countryShort || "NZ";
    const urbPct = (100 * (pw[1] + pw[2] + pw[3])).toFixed(1);
    activeRegion  = resolveRegionForProfile(activeProfile, activeRegion);
    activeRegions = getActiveRegionsToShow(activeProfile);
    const specs = [
      { key: "National", lbl: "National",     tip: `National (${cs}) — 100.0% Aggregate (Shift-Click to stack regions)` },
      { key: regs[3],    lbl: `${regs[3]}`,   tip: `${regs[3]} — ${(100 * pw[3]).toFixed(1)}% of ${cs} Population (Shift-Click to stack regions)` },
      { key: regs[2],    lbl: "Large Cities", tip: `Large Cities — ${(100 * pw[2]).toFixed(1)}% of ${cs} Population (Shift-Click to stack regions)` },
      { key: regs[1],    lbl: "Small Towns",  tip: `Small Towns — ${(100 * pw[1]).toFixed(1)}% of ${cs} Population (Shift-Click to stack regions)` },
      { key: regs[0],    lbl: "Rural",        tip: `Rural — ${(100 * pw[0]).toFixed(1)}% of ${cs} Population (Shift-Click to stack regions)` },
      { key: "Urban",    lbl: "All Urban",    tip: `All Urban Combined — ${urbPct}% of ${cs} Population (Shift-Click to stack regions)` }
    ];
    const box = document.getElementById("regionBtns");
    box.innerHTML = specs.map(s =>
      `<button type="button" class="reg-btn${activeRegions.indexOf(s.key) !== -1 ? " active" : ""}" data-reg="${s.key}" title="${s.tip}">${s.lbl}</button>`
    ).join("");
    box.querySelectorAll(".reg-btn").forEach(btn => {
      btn.addEventListener("click", (evt) => handleRegionButtonClick(btn.dataset.reg, evt));
    });
  }

  // Canonical 1-panel SVG + DOM Stage Cache: keyed by `${profile}|${ledger}|${region}|${phase}|${cacheEpoch}`
  const panelCache = new Map();
  let cacheEpoch = 0;
  function invalidateSankeyCache(prefixFilter) {
    if (!prefixFilter) {
      panelCache.clear();
      cacheEpoch++;
      return;
    }
    for (const k of Array.from(panelCache.keys())) {
      if (k.startsWith(prefixFilter)) panelCache.delete(k);
    }
    cacheEpoch++;
  }

  let navState = { activePh: "", ribIdx: 0, anchorBlk: 1, anchorSide: "src", visiblePhases: [] };

  function phaseTitleFor(ph) {
    return Core.phaseTitleFor(profData(), ph);
  }

  // Exact RGB->Hex palettes matching Plot_ChildFates_SSankey.m & Plot_ChildFiscal_SSankey.m
  const FATES_COLORS = [
    "#b81f24", "#c75233", "#29808f",
    "#b81f24", "#4285b8", "#249e80",
    "#b81f24", "#578aad", "#1a9975",
    "#b81f24", "#478aad", "#1a9475",
    "#b81f24", "#d16129", "#cc9433", "#942433", "#1f997a", "#7547a8"
  ];

  const FISCAL_COLORS = [
    "#b81f24", "#c75233", "#3d80b3", "#d18a24",
    "#b81f24", "#3d80b3", "#249e80", "#d68f24",
    "#b81f24", "#c75233", "#4285b3", "#249e80", "#d68f24",
    "#b81f24", "#4d8fad", "#1f9475",
    "#b81f24", "#478aad", "#c2702e", "#1a9975", "#7a4da8",
    "#b81f24", "#c75233", "#cc9433", "#942433", "#b37038", "#3375ad", "#1f9475", "#7547a8"
  ];

  function escHtml(s) {
    return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
  }

  // Build Node Labels for Fates (18 nodes) matching Plot_ChildFates_SSankey.m
  function buildFatesLabels(d, phase) {
    const p = d.pop18;
    const skew12 = phase === "T0" ? "[T0 Cohort Inception]" : (phase === "T2009" ? "[T2009 Pre-Shock Anchor]" : (phase === "SS0" ? "[Rent-Seeking Skew]" : (phase === "SS1" ? "[Pivot to Builders]" : "[High-Wage Builders]")));
    const skew17 = phase === "T0" ? "[T0 Real-Economy Base]" : (phase === "T2009" ? "[T2009 Checkpoint Base]" : (phase === "SS0" ? "[z_l Land-Rent Heavy]" : (phase === "SS1" ? "[z_l → z_h Rebalance]" : "[z_h High-Wage]")));
    const lbl13  = d.exit1Floored
      ? `13. Exit 1: State Care (${p[12].toFixed(2)}% — not to scale)`
      : `13. Exit 1: State Care (${p[12].toFixed(1)}%)`;
    return [
      [`1. Material & Severe`, `   Hardship (${p[0].toFixed(1)}%)`],
      [`2. Residual AHC Squeeze &`, `   Paper Support (${p[1].toFixed(1)}%)`],
      [`3. Secure Parental Asset Buffer (${p[2].toFixed(1)}%)`],
      [`4. Unmitigated Corner ic=0 (${p[3].toFixed(1)}%)`],
      [`5. Public ECE + Moderate Inv (${p[4].toFixed(1)}%)`],
      [`6. High Wraparound + Whānau Inv (${p[5].toFixed(1)}%)`],
      [`7. Compounded HH &`, `   Psychosocial Stress (${p[6].toFixed(1)}%)`],
      [`8. Standard Schooling (${p[7].toFixed(1)}%)`],
      [`9. Montessori / Tuakana Mentoring (${p[8].toFixed(1)}%)`],
      [`10. Struggling Tier h1–h2 (${p[9].toFixed(1)}%)`],
      [`11. Core Skill Tier h3–h5 (${p[10].toFixed(1)}%)`],
      [`12. Thriving Tier h6–h7 (${p[11].toFixed(1)}%)`, `    ${skew12}`],
      [lbl13],
      [`14. Exit 2: Avoidable Hospitalisation (${p[13].toFixed(1)}%)`],
      [`15. Exit 3: Lower Lifetime Income (${p[14].toFixed(1)}%)`],
      [`16. Exit 4: Benefit & Justice Burden (${p[15].toFixed(1)}%)`],
      [`17. Retained NZ Adult (${p[16].toFixed(1)}%)`, `    ${skew17}`],
      [`18. Emigrated Abroad (${p[17].toFixed(1)}%)`, `    [Age 20–35 Brain Drain]`]
    ];
  }

  // Build Node Labels for Fiscal (29 nodes) matching Plot_ChildFiscal_SSankey.m
  function buildFiscalLabels(d, phase) {
    const p = d.pop29, f = d.flow29, ex = d.exitPop4;
    const isRef = (phase === "SS1" || phase === "SS2");
    const retPct = 100.0 - p[20];
    const cond26 = f[25] / Math.max(0.01, retPct / 100.0);
    const grossRegB = 4.0 * d.regShare * f[25];
    const kc = profData().kcurr || "kNZD";
    return [
      [`1. Material & Severe Hardship`, `   (${p[0].toFixed(1)}% pop | ${f[0].toFixed(1)} ${kc}/yr)`],
      [`2. Residual AHC Paper & Whānau`, `   (${p[1].toFixed(1)}% pop | ${f[1].toFixed(1)} ${kc}/yr)`],
      [`3. Universal Birth Benefit`, `   (100% pop | ${f[2].toFixed(1)} ${kc}/yr)`],
      [`4. Private Birth Out-of-Pocket`, `   (${p[3].toFixed(1)}% pop | ${f[3].toFixed(1)} ${kc}/yr)`],
      [`5. ECE Corner + Benefit Need`, `   (${p[4].toFixed(1)}% pop | ${f[4].toFixed(1)} ${kc}/yr)`],
      [`6. Public ECE Wraparound`, `   (${p[5].toFixed(1)}% pop | ${f[5].toFixed(1)} ${kc}/yr)`],
      [`7. High-Intensity Public ECE`, `   (${p[6].toFixed(1)}% pop | ${f[6].toFixed(1)} ${kc}/yr)`],
      [`8. Private Parental ECE (Cash+Time)`, `   (${p[7].toFixed(1)}% pop | ${f[7].toFixed(1)} ${kc}/yr)`],
      [`9. HH Unemp & Truancy Remed.`, `   (${p[8].toFixed(1)}% pop | ${f[8].toFixed(1)} ${kc}/yr)`],
      [`10. Psychosocial CAMHS & ACC ISSC`, `    (${p[9].toFixed(1)}% pop | ${f[9].toFixed(1)} ${kc}/yr)`],
      [`11. Public Schooling (d_2)`, `    (${p[10].toFixed(1)}% pop | ${f[10].toFixed(1)} ${kc}/yr)`],
      [`12. Montessori / Tuakana Mentoring`, `    (${p[11].toFixed(1)}% pop | ${f[11].toFixed(1)} ${kc}/yr)`],
      [`13. Private Adol. Commit (Cash+Time)`, `    (${p[12].toFixed(1)}% pop | ${f[12].toFixed(1)} ${kc}/yr)`],
      [`14. Struggling Tier h1–h2 (${p[13].toFixed(1)}% pop)`],
      [`15. Core Skill Tier h3–h5 (${p[14].toFixed(1)}% pop)`],
      [`16. Thriving Tier h6–h7 (${p[15].toFixed(1)}% pop)`],
      [`17. Chronic Adversity & Benefit Trap`, `    (${p[16].toFixed(1)}% pop | ${f[16].toFixed(1)} ${kc}/yr)`],
      [`18. Domestic Core Workforce & Trades`, `    (${p[17].toFixed(1)}% pop | ${f[17].toFixed(1)} ${kc}/yr)`],
      [`19. Passive Land/Rent Speculation [z_l]`, `    (${p[18].toFixed(1)}% pop | ${f[18].toFixed(1)} ${kc}/yr)`],
      [`20. Productive Enterprise Builders [z_h]`, `    (${p[19].toFixed(1)}% pop | ${f[19].toFixed(1)} ${kc}/yr)`],
      [`21. Emigrated Abroad [Brain Drain]`, `    (${p[20].toFixed(1)}% pop | ${f[20].toFixed(1)} ${kc}/yr)`],
      [`22. Exit 1: State Care (${ex[0].toFixed(2)}% | ${f[21].toFixed(2)} ${kc}/yr)`],
      [`23. Exit 2: Avoidable Hosp (${ex[1].toFixed(1)}% | ${f[22].toFixed(1)} ${kc}/yr)`],
      [`24. Exit 3: Lower-Skill Lost Tax (${ex[2].toFixed(1)}% | ${f[23].toFixed(1)} ${kc}/yr)`],
      [`25. Exit 4: Benefit, LOPE & Just. (${ex[3].toFixed(1)}% | ${f[24].toFixed(1)} ${kc}/yr)`],
      [`26. Base Infra, Health & NZ Super (${f[25].toFixed(1)} ${kc}/yr)`, `    [${retPct.toFixed(1)}% @ ${cond26.toFixed(1)}k | ${grossRegB.toFixed(1)} BNZD/yr ${d.regTag}]`],
      [isRef ? `27. GST, z_h Cap & Estate Tax (${f[26].toFixed(1)} ${kc}/yr)` : `27. GST, Cap & Estate [z_l Skew] (${f[26].toFixed(1)} ${kc}/yr)`],
      [isRef ? `28. Working-Age Builder PAYE (${f[27].toFixed(1)} ${kc}/yr)` : `28. Working-Age PAYE Income Tax (${f[27].toFixed(1)} ${kc}/yr)`],
      [`29. Abroad Brain-Drain Lost Tax (${p[20].toFixed(1)}% | ${f[28].toFixed(1)} ${kc}/yr)`]
    ];
  }

  // Format Narrative HTML matching exportSankeyToHTML.m
  function formatNarrativeHTML(ledger, phase, sNum, tNum, srcTitle, tgtTitle, flowVal) {
    const unitStr = ledger === "fates" ? `${flowVal.toFixed(1)}% of cohort` : `${flowVal.toFixed(2)} ${profData().kcurr || "kNZD"}/yr (scaled visual ribbon)`;
    const nmap = ledger === "fates" ? DB.fatesNarratives[phase] : DB.fiscalNarratives[phase];
    const hdr = `<div class="hb-hdr">[${escHtml(srcTitle)}] &rarr; [${escHtml(tgtTitle)}]</div>`;

    if (sNum === tNum) {
      const nEntry = nmap[`NODE_${sNum}`];
      if (!nEntry) return hdr;
      if (typeof nEntry === "object") {
        return `<div class="hb-hdr">${escHtml(nEntry.direction || srcTitle)}</div>` +
               `<div class="hb-row">&bull; <b>Mechanism:</b> ${escHtml(nEntry.mechanism || "")}</div>` +
               (nEntry.citation ? `<div class="hb-row">&bull; <b>Citations:</b> ${escHtml(nEntry.citation)}</div>` : "");
      }
      return `<div class="hb-hdr">${escHtml(srcTitle)}</div><div class="hb-row">${escHtml(nEntry)}</div>`;
    }

    const key = `${sNum}->${tNum}`;
    const entry = nmap[key];
    if (!entry) {
      return hdr + `<div class="hb-row">&bull; <b>Flow:</b> ${escHtml(unitStr)}</div>`;
    }
    if (typeof entry === "object") {
      return hdr +
        `<div class="hb-row">&bull; <b>Flow:</b> ${escHtml(unitStr)} &nbsp;|&nbsp; <b>${escHtml(entry.direction || "")}</b></div>` +
        `<div class="hb-row">&bull; <b>Mechanism:</b> ${escHtml(entry.mechanism || "")}</div>` +
        (entry.citation ? `<div class="hb-row">&bull; <b>Citations:</b> ${escHtml(entry.citation)}</div>` : "");
    }
    return hdr +
      `<div class="hb-row">&bull; <b>Flow:</b> ${escHtml(unitStr)}</div>` +
      `<div class="hb-row">${escHtml(entry)}</div>`;
  }

  // Vector SVG Sankey Compiler (Cosine / Cubic-Bezier S-Curve, Zero Twist, Anti-Overlap Labels)
  function compileSankeySVG(ledger, reg, phase, customPTag) {
    const pTag = customPTag || `ph_${activeProfile}_${phase}`;
    const svgW = 1860, svgH = 885;
    const isFiscal = (ledger === "fiscal");
    const P = profData();
    const d = isFiscal ? P.fiscal[reg][phase] : P.fates[reg][phase];
    const colors = isFiscal ? FISCAL_COLORS : FATES_COLORS;
    const labels = isFiscal ? buildFiscalLabels(d, phase) : buildFatesLabels(d, phase);

    const colCounts = isFiscal ? [4, 4, 5, 3, 5, 8] : [3, 3, 3, 3, 6];
    const mats = isFiscal ? [d.M12, d.M23, d.M34, d.M45, d.M56] : [d.F12, d.F23, d.F34, d.F45];
    const nCols = colCounts.length;

    const xFirst = 54, xLast = isFiscal ? 1420 : 1485;
    const colX = [];
    for (let c = 0; c < nCols; c++) {
      colX.push(xFirst + (c / (nCols - 1)) * (xLast - xFirst));
    }
    const barW = 22;

    const colOffsets = [0];
    for (let c = 0; c < nCols - 1; c++) colOffsets.push(colOffsets[c] + colCounts[c]);

    const nodeVals = new Array(labels.length).fill(0);
    for (let c = 0; c < nCols; c++) {
      const off = colOffsets[c];
      if (c < nCols - 1) {
        const M = mats[c];
        for (let i = 0; i < M.length; i++) {
          nodeVals[off + i] = M[i].reduce((a, b) => a + b, 0);
        }
      } else {
        const Mprev = mats[nCols - 2];
        for (let j = 0; j < colCounts[c]; j++) {
          let s = 0;
          for (let i = 0; i < Mprev.length; i++) s += Mprev[i][j];
          nodeVals[off + j] = s;
        }
      }
    }

    const yTopLim = 128, yBotLim = 758;
    const availH = yBotLim - yTopLim;
    const gapPx = isFiscal ? 13 : 16;

    let minScale = 1e9;
    for (let c = 0; c < nCols; c++) {
      const off = colOffsets[c], cnt = colCounts[c];
      let sumV = 0, activeCnt = 0;
      for (let i = 0; i < cnt; i++) {
        const v = Math.max(isFiscal && c === 5 && i < 4 ? 0.45 : 0.0, nodeVals[off + i]);
        if (v > 0.001) { sumV += v; activeCnt++; }
      }
      const usablePx = availH - Math.max(0, activeCnt - 1) * gapPx;
      minScale = Math.min(minScale, usablePx / Math.max(1e-6, sumV));
    }
    const pxPerUnit = minScale * 0.94;

    const midY = 0.5 * (yTopLim + yBotLim);
    const blkBox = new Array(labels.length);

    for (let c = 0; c < nCols; c++) {
      const off = colOffsets[c], cnt = colCounts[c];
      const hPx = [];
      let totColPx = 0, nVis = 0;
      for (let i = 0; i < cnt; i++) {
        let v = nodeVals[off + i];
        if (isFiscal && c === 5 && i < 4 && v < 0.45) v = 0.45;
        const hp = v > 0.0005 ? Math.max(3.2, v * pxPerUnit) : 0;
        hPx.push(hp);
        if (hp > 0) { totColPx += hp; nVis++; }
      }
      totColPx += Math.max(0, nVis - 1) * gapPx;
      let currYBot = midY + 0.5 * totColPx;
      for (let i = 0; i < cnt; i++) {
        const hp = hPx[i];
        const yB = currYBot;
        const yT = currYBot - hp;
        blkBox[off + i] = {
          idx1: off + i + 1,
          x1: colX[c] - barW / 2,
          x2: colX[c] + barW / 2,
          yTop: yT,
          yBot: yB,
          yMid: 0.5 * (yT + yB),
          col: c + 1,
          hPx: hp
        };
        if (hp > 0) currYBot = yT - gapPx;
      }
    }

    const defs = [], ribPaths = [], ribbonsMeta = [];
    let ribCounter = 0;

    for (let c = 0; c < nCols - 1; c++) {
      const M = mats[c];
      const sOff = colOffsets[c], tOff = colOffsets[c + 1];
      const nR = M.length, nC = M[0].length;

      const srcSum = M.map(row => row.reduce((a, b) => a + b, 0));
      const tgtSum = new Array(nC).fill(0);
      for (let j = 0; j < nC; j++) for (let i = 0; i < nR; i++) tgtSum[j] += M[i][j];

      const srcCur = new Array(nR).fill(0).map((_, i) => blkBox[sOff + i].yBot);
      const tgtCur = new Array(nC).fill(0).map((_, j) => blkBox[tOff + j].yBot);

      for (let i = 0; i < nR; i++) {
        for (let j = 0; j < nC; j++) {
          const val = M[i][j];
          if (val <= 0.001) continue;
          ribCounter++;
          const sNode = sOff + i, tNode = tOff + j;
          const bS = blkBox[sNode], bT = blkBox[tNode];

          const hS = bS.hPx * (val / Math.max(1e-9, srcSum[i]));
          const hT = bT.hPx * (val / Math.max(1e-9, tgtSum[j]));

          const yLb = srcCur[i], yLt = srcCur[i] - hS;
          srcCur[i] = yLt;
          const yRb = tgtCur[j], yRt = tgtCur[j] - hT;
          tgtCur[j] = yRt;

          const xL = bS.x2, xR = bT.x1;
          const cx1 = xL + 0.42 * (xR - xL), cx2 = xL + 0.58 * (xR - xL);
          const gradId = `${pTag}_grad_${ribCounter}`;

          defs.push(`<linearGradient id="${gradId}" x1="0%" y1="0%" x2="100%" y2="0%"><stop offset="0%" stop-color="${colors[sNode]}"/><stop offset="100%" stop-color="${colors[tNode]}"/></linearGradient>`);

          const dPath = `M ${xL.toFixed(2)},${yLt.toFixed(2)} C ${cx1.toFixed(2)},${yLt.toFixed(2)} ${cx2.toFixed(2)},${yRt.toFixed(2)} ${xR.toFixed(2)},${yRt.toFixed(2)} L ${xR.toFixed(2)},${yRb.toFixed(2)} C ${cx2.toFixed(2)},${yRb.toFixed(2)} ${cx1.toFixed(2)},${yLb.toFixed(2)} ${xL.toFixed(2)},${yLb.toFixed(2)} Z`;

          ribPaths.push(`<path id="${pTag}_rib_${ribCounter}" class="sankey-ribbon" data-ph="${phase}" data-idx="${ribCounter}" d="${dPath}" fill="url(#${gradId})" fill-opacity="0.46"/>`);

          const svgX = [], svgYTop = [], svgYBot = [], svgYMid = [];
          for (let q = 0; q <= 40; q++) {
            const tau = q / 40.0;
            const s = 0.5 * (1.0 - Math.cos(Math.PI * tau));
            const xq = xL + tau * (xR - xL);
            const ytq = yLt + s * (yRt - yLt);
            const ybq = yLb + s * (yRb - yLb);
            svgX.push(xq); svgYTop.push(ytq); svgYBot.push(ybq); svgYMid.push(0.5 * (ytq + ybq));
          }

          ribbonsMeta.push({
            idx: ribCounter,
            srcBlk: sNode + 1,
            tgtBlk: tNode + 1,
            colSpan: c + 1,
            svgX, svgYTop, svgYBot, svgYMid,
            cS: hexToRgbArr(colors[sNode]),
            cT: hexToRgbArr(colors[tNode]),
            html: formatNarrativeHTML(ledger, phase, sNode + 1, tNode + 1, labels[sNode].join(" "), labels[tNode].join(" "), val)
          });
        }
      }
    }

    const blkRects = [], txtElems = [], lblBoxes = [];
    for (let c = 0; c < nCols; c++) {
      const off = colOffsets[c], cnt = colCounts[c];
      const items = [];
      for (let i = 0; i < cnt; i++) {
        const b = blkBox[off + i];
        if (b.hPx <= 0) continue;
        blkRects.push(`<rect id="${pTag}_blk_${b.idx1}" class="sankey-block" data-ph="${phase}" data-blk="${b.idx1}" x="${b.x1.toFixed(2)}" y="${b.yTop.toFixed(2)}" width="${barW}" height="${b.hPx.toFixed(2)}" fill="${colors[off + i]}" stroke="#222" stroke-width="0.7"/>`);
        const lns = labels[off + i];
        const lineH = 13.2;
        const totH = lns.length * lineH;
        items.push({ idx1: b.idx1, xTxt: b.x2 + 7, yMid: b.yMid, totH, lns, lineH });
      }
      items.sort((a, b) => b.yMid - a.yMid);
      if (c === 0 && items.length >= 2 && items[0].idx1 === 1 && items[1].idx1 === 2) {
        const b2 = blkBox[1];
        items[1].yMid = b2.yMid;
        const n2LblBot = items[1].yMid + 0.5 * items[1].totH;
        const n1LblTop = items[0].yMid - 0.5 * items[0].totH;
        if (n2LblBot > b2.yBot + 0.5 || n2LblBot + 4.0 > n1LblTop) {
          const maxN1YMid = 794.0 - 0.5 * items[0].totH;
          items[0].yMid = Math.min(maxN1YMid, Math.max(items[0].yMid, n2LblBot + 4.5 + 0.5 * items[0].totH));
        }
      }
      if (items.length > 0 && c === nCols - 1 && isFiscal) {
        items[0].yMid = Math.min(yBotLim + 12, items[0].yMid + 8);
      }
      for (let k = 1; k < items.length; k++) {
        if (c === 0 && k === 1 && items[0].idx1 === 1 && items[1].idx1 === 2) continue;
        const isGoodTaxGap = (isFiscal && c === nCols - 1 && items[k - 1].idx1 === 27 && items[k].idx1 === 28);
        const reqGap = isGoodTaxGap ? 66.0 : 3.5;
        let prevTop = items[k - 1].yMid - 0.5 * items[k - 1].totH;
        const currBot = items[k].yMid + 0.5 * items[k].totH;
        if (currBot > prevTop - reqGap) {
          if (isGoodTaxGap && k >= 2) {
            const belowTop = items[k - 2].yMid - 0.5 * items[k - 2].totH - 4.0;
            const maxDown = Math.max(0.0, belowTop - (items[k - 1].yMid + 0.5 * items[k - 1].totH));
            const nudgeDown = Math.min(maxDown, 0.45 * (currBot - (prevTop - reqGap)));
            items[k - 1].yMid += nudgeDown;
            prevTop = items[k - 1].yMid - 0.5 * items[k - 1].totH;
          }
          items[k].yMid = (prevTop - reqGap) - 0.5 * items[k].totH;
        }
      }
      items.forEach(it => {
        const startY = it.yMid - 0.5 * it.totH + 10.2;
        const maxChars = Math.max(...it.lns.map(s => s.length));
        const estW = maxChars * 6.3;
        lblBoxes.push([it.xTxt, it.xTxt + estW, it.yMid - 0.5 * it.totH, it.yMid + 0.5 * it.totH]);
        const tspans = it.lns.map((ln, li) => `<tspan x="${it.xTxt.toFixed(1)}" dy="${li === 0 ? 0 : it.lineH}">${escHtml(ln)}</tspan>`).join("");
        txtElems.push(`<text id="${pTag}_lbl_${it.idx1}" class="node-label" x="${it.xTxt.toFixed(1)}" y="${startY.toFixed(1)}" font-size="11.2px" font-weight="600" fill="#16202a" pointer-events="none">${tspans}</text>`);
      });
    }

    const extraLines = [];
    if (lblBoxes.length > 0 && blkBox[0] && blkBox[0].hPx > 0) {
      const b1 = blkBox[0];
      const n1El = txtElems.find(s => s.indexOf(`id="${pTag}_lbl_1"`) >= 0);
      if (n1El) {
        const ymMatch = n1El.match(/y="([0-9.]+)"/);
        if (ymMatch && parseFloat(ymMatch[1]) > b1.yBot + 8.0) {
          const yLblMid = parseFloat(ymMatch[1]) + 3.0;
          extraLines.push(`<polyline points="${(b1.x2 + 1.5).toFixed(1)},${b1.yMid.toFixed(1)} ${(b1.x2 + 4.5).toFixed(1)},${yLblMid.toFixed(1)} ${(b1.x2 + 6.5).toFixed(1)},${yLblMid.toFixed(1)}" fill="none" stroke="#94a3b8" stroke-width="1.1" stroke-dasharray="2,2"/>`);
        }
      }
    }
    const yTopAxis = 76;
    extraLines.push(`<line x1="${colX[0]}" y1="${yTopAxis}" x2="${colX[nCols - 1]}" y2="${yTopAxis}" stroke="#475569" stroke-width="1.6"/>`);
    const topGateHdrs = isFiscal
      ? [
          ["Gate 1", "(Nodes 1–4: Birth Inputs)"],
          ["Gate 2", "(Nodes 5–8: First 2000 Days)"],
          ["Gate 3", "(Nodes 9–13: Adol. & School)"],
          ["Gate 4", "(Nodes 14–16: Adult Launch)"],
          ["Gate 5", "(Nodes 17–21: Career Sorting)"],
          ["Gate 6", "(Nodes 22–29: Fiscal Ledger)"]
        ]
      : [
          ["Gate 1", "(Nodes 1–3: Birth Baseline)"],
          ["Gate 2", "(Nodes 4–6: First 2000 Days)"],
          ["Gate 3", "(Nodes 7–9: Adolescent Gate)"],
          ["Gate 4", "(Nodes 10–12: Adult Launch)"],
          ["Gate 5", "(Nodes 13–18: Adulthood Fates)"]
        ];
    colX.forEach((cx, ci) => {
      extraLines.push(`<line x1="${cx}" y1="${yTopAxis - 7}" x2="${cx}" y2="${yTopAxis + 7}" stroke="#1e293b" stroke-width="1.8"/>`);
      txtElems.push(`<text x="${cx}" y="${yTopAxis - 27}" text-anchor="middle" font-size="11.8px" font-weight="800" fill="#0f293a"><tspan x="${cx}" dy="0">${escHtml(topGateHdrs[ci][0])}</tspan><tspan x="${cx}" dy="13.5" font-weight="600" font-size="10.8px" fill="#475569">${escHtml(topGateHdrs[ci][1])}</tspan></text>`);
    });

    const yAxis = 806;
    extraLines.push(`<line x1="${colX[0]}" y1="${yAxis}" x2="${colX[nCols - 1]}" y2="${yAxis}" stroke="#475569" stroke-width="1.6"/>`);
    const stageHdrs = isFiscal
      ? [
          ["J = 1 (Birth, Age 0)", `(Out-of-Pocket vs Public ${P.kcurr || "kNZD"})`],
          ["J = 2..3 (Ages 0–5)", "(First 2000 Days ECE Gate)"],
          ["J = 5 (Ages 12–14)", "(Adol. Gate + Crisis Remed.)"],
          ["J = 6..7 (Age 20)", "(Adult Skill Launch)"],
          ["J = 8..11 (Ages 30–54)", "(Career & z_l / z_h Sorting)"],
          ["J = 10..16 (Adult Ledger)", `(Exits 1–4 & Pension vs Tax ${P.kcurr || "kNZD"})`]
        ]
      : [
          ["J = 1", "(Birth / Entry, Age 0)"],
          ["J = 2 – 3", "(First 2000 Days, Ages 0–5)"],
          ["J = 5", "(Adolescent Gate, Ages 12–14)"],
          ["J = 6 – 7", "(Adult Skill Launch, Age 20)"],
          ["J = 10", "(Adulthood Fates, Age 30+)"]
        ];
    colX.forEach((cx, ci) => {
      extraLines.push(`<line x1="${cx}" y1="${yAxis - 8}" x2="${cx}" y2="${yAxis + 8}" stroke="#1e293b" stroke-width="1.8"/>`);
      txtElems.push(`<text x="${cx}" y="${yAxis + 24}" text-anchor="middle" font-size="11.5px" font-weight="700" fill="#1e293b"><tspan x="${cx}" dy="0">${escHtml(stageHdrs[ci][0])}</tspan><tspan x="${cx}" dy="14" font-weight="600" fill="#475569">${escHtml(stageHdrs[ci][1])}</tspan></text>`);
    });

    if (isFiscal) {
      const g5Blks = [16, 17, 18, 19, 20].map(i => blkBox[i]).filter(b => b.hPx > 0);
      const yWigTop = Math.min(...g5Blks.map(b => b.yTop)) - 14;
      const yWigBot = Math.max(...g5Blks.map(b => b.yBot)) + 14;
      const xC5 = colX[4];
      const ptsL = [], ptsC = [], ptsR = [];
      for (let s = 0; s <= 140; s++) {
        const yy = yWigTop + (s / 140.0) * (yWigBot - yWigTop);
        const wv = xC5 + 3.6 * Math.sin(2 * Math.PI * 9.5 * (s / 140.0));
        ptsC.push(`${wv.toFixed(1)},${yy.toFixed(1)}`);
        ptsL.push(`${(wv - 2.5).toFixed(1)},${yy.toFixed(1)}`);
        ptsR.push(`${(wv + 2.5).toFixed(1)},${yy.toFixed(1)}`);
      }
      extraLines.push(`<polyline points="${ptsC.join(" ")}" fill="none" stroke="#ffffff" stroke-width="4.2" pointer-events="none"/>`);
      extraLines.push(`<polyline points="${ptsL.join(" ")}" fill="none" stroke="#1e293b" stroke-width="1.4" pointer-events="none"/>`);
      extraLines.push(`<polyline points="${ptsR.join(" ")}" fill="none" stroke="#1e293b" stroke-width="1.4" pointer-events="none"/>`);

      txtElems.push(`<rect x="${xC5 - 148}" y="${yWigTop - 24}" width="296" height="19" rx="3" fill="#fcfcf7" stroke="#64748b" stroke-width="1"/>`);
      txtElems.push(`<text x="${xC5}" y="${yWigTop - 10.5}" text-anchor="middle" font-size="10.5px" font-weight="700" fill="#1e293b">&#9668; Cohort Career Strata  |  Adult Fiscal Ledger &#9658;</text>`);

      const b26 = blkBox[25];
      const b27 = blkBox[26];
      const b28 = blkBox[27];
      const yOrigin = 0.5 * (b26.yTop + b27.yBot);
      const xC6 = colX[5];

      let yZero = yOrigin;
      if (d.netFisc > 0) {
        const fSurp = Math.min(1.0, d.netFisc / Math.max(1e-6, d.goodAdult));
        const goodTotPx = b27.hPx + b28.hPx;
        const targetPx = fSurp * goodTotPx;
        yZero = targetPx <= b27.hPx ? (b27.yBot - targetPx) : (b28.yBot - (targetPx - b27.hPx));
      } else if (d.netFisc < 0) {
        const fDef = Math.min(1.0, (-d.netFisc) / Math.max(1e-6, d.badAdult));
        yZero = b26.yTop + fDef * b26.hPx;
      }

      extraLines.push(`<line x1="${xC6 - 20}" y1="${yOrigin.toFixed(1)}" x2="${xC6 + 20}" y2="${yOrigin.toFixed(1)}" stroke="#64748b" stroke-width="1.5" stroke-dasharray="3,3"/>`);
      extraLines.push(`<line x1="${xC6 - 24}" y1="${yZero.toFixed(1)}" x2="${xC6 + 24}" y2="${yZero.toFixed(1)}" stroke="#111827" stroke-width="3.2"/>`);
      extraLines.push(`<circle cx="${xC6}" cy="${yZero.toFixed(1)}" r="6.2" fill="#facc15" stroke="#111827" stroke-width="1.6"/>`);

      const box27 = lblBoxes[26], box28 = lblBoxes[27];
      const yPocketMid = (box27 && box28) ? 0.5 * (box28[3] + box27[2]) : 0.5 * (b28.yBot + b27.yTop);
      const bxCall = xC6 + 22, byCall = Math.max(114, yPocketMid - 26);
      lblBoxes.push([bxCall, bxCall + 388, byCall, byCall + 52]);
      extraLines.push(`<line x1="${xC6 + 14}" y1="${yZero.toFixed(1)}" x2="${bxCall}" y2="${(byCall + 26).toFixed(1)}" stroke="#334155" stroke-width="1.2" stroke-dasharray="5,3"/>`);
      const isRefPos = ((phase === "SS1" || phase === "SS2") && d.netFisc > 0.5);
      const boxFill  = isRefPos ? "#f0fdf4" : "#fffbeb";
      const boxEdge  = isRefPos ? "#15803d" : "#b45309";
      const kc = P.kcurr || "kNZD";
      txtElems.push(`<rect x="${bxCall}" y="${byCall}" width="388" height="52" rx="4" fill="${boxFill}" stroke="${boxEdge}" stroke-width="1.3"/>`);
      if (isRefPos) {
        const half = 0.5 * d.netFisc;
        txtElems.push(`<text x="${bxCall + 9}" y="${byCall + 16}" font-size="11px" font-weight="700" fill="#0d3b33"><tspan x="${bxCall + 9}" dy="0">Net Fiscal Surplus: +${d.netFisc.toFixed(1)} ${kc}/yr per Cohort Birth</tspan><tspan x="${bxCall + 9}" dy="15" font-weight="600">&bull; 50% 2050 Sovereign Debt Sinking: +${half.toFixed(1)} ${kc}/yr</tspan><tspan x="${bxCall + 9}" dy="14" font-weight="600">&bull; 50% Public Infra &amp; Health Reinvest: +${half.toFixed(1)} ${kc}/yr</tspan></text>`);
      } else {
        const sgn = d.netFisc >= 0 ? "+" : "";
        txtElems.push(`<text x="${bxCall + 9}" y="${byCall + 16}" font-size="11px" font-weight="700" fill="#1e293b"><tspan x="${bxCall + 9}" dy="0">Net Fiscal Balance: ${sgn}${d.netFisc.toFixed(1)} ${kc}/yr per Cohort Birth</tspan><tspan x="${bxCall + 9}" dy="15" font-weight="600">&bull; Good Tax Credits (Nodes 27+28): ${d.goodAdult.toFixed(1)} ${kc}/yr</tspan><tspan x="${bxCall + 9}" dy="14" font-weight="600">&bull; Direct Crown Outlays (22,23,25,26): ${d.badAdult.toFixed(1)} ${kc}/yr</tspan></text>`);
      }
    }

    let titleStr = "";
    if (isFiscal) {
      const sgn = d.netFisc >= 0 ? "+" : "";
      titleStr = `[${P.anchor}] ${phaseTitleFor(phase)} — ${reg} | Rent-Seekers [z_l]: ${d.pop29[18].toFixed(1)}% vs Builders [z_h]: ${d.pop29[19].toFixed(1)}% | Net Adult Fiscal Balance: ${sgn}${d.netFisc.toFixed(1)} ${P.kcurr || "kNZD"}/yr`;
    } else {
      titleStr = `[${P.anchor}] ${phaseTitleFor(phase)} — ${reg} (Mean Housing Q = ${d.meanQ.toFixed(2)}) | Adol. Stress: ${d.pop18[6].toFixed(1)}% | Struggling Launch: ${d.pop18[9].toFixed(1)}% | Thriving Launch: ${d.pop18[11].toFixed(1)}%`;
    }
    if (activePhiRetain > 0.001 && (phase === "SS1" || phase === "SS2")) {
      titleStr += ` [φ=${activePhiRetain.toFixed(2)} Regional Retention]`;
    }
    txtElems.push(`<text x="${svgW / 2}" y="25" text-anchor="middle" font-size="15.0px" font-weight="700" fill="#0f293a">${escHtml(titleStr)}</text>`);

    const svgInner = `
      <defs>${defs.join("")}</defs>
      <rect x="0" y="0" width="${svgW}" height="${svgH}" fill="#ffffff"/>
      <g class="layer-ribbons">${ribPaths.join("")}</g>
      <g class="layer-blocks">${blkRects.join("")}</g>
      <g class="layer-lines">${extraLines.join("")}</g>
      <g class="layer-texts">${txtElems.join("")}</g>
      <line id="${pTag}_leader" x1="0" y1="0" x2="0" y2="0" stroke="#1e293b" stroke-width="1.8" stroke-dasharray="3,3" visibility="hidden" pointer-events="none"/>
      <circle id="${pTag}_dot" cx="0" cy="0" r="5.5" fill="#ffffff" stroke="#1e293b" stroke-width="2.0" visibility="hidden" pointer-events="none"/>
    `;

    const nodeNarrs = labels.map((lns, i0) => formatNarrativeHTML(ledger, phase, i0 + 1, i0 + 1, lns.join(" "), lns.join(" "), 0));

    return {
      svgW, svgH, svgInner,
      ribbons: ribbonsMeta,
      blkBox,
      colX,
      lblBoxes,
      nodeNarrs
    };
  }

  function getOrBuildPanelEntry(prof, ledger, reg, phase) {
    const effReg = resolveRegionForProfile(prof, reg);
    const safeReg = effReg.replace(/[^A-Za-z0-9_]/g, "_");
    const key = `${prof}|${ledger}|${effReg}|${phase}|${cacheEpoch}`;
    const slotKey = `${prof}__${effReg}__${phase}`;
    let entry = panelCache.get(key);
    if (entry) return entry;

    const pTag = `ph_${prof}_${safeReg}_${phase}`;
    const prevProf = activeProfile;
    activeProfile = prof;
    let pMeta;
    try {
      pMeta = compileSankeySVG(ledger, effReg, phase, pTag);
    } finally {
      activeProfile = prevProf;
    }

    const wrap = document.createElement("div");
    wrap.className = "panel-stage";
    wrap.id = `stage_${slotKey}`;
    wrap.innerHTML = `
      <svg id="svg_${slotKey}" viewBox="0 0 ${pMeta.svgW} ${pMeta.svgH}" preserveAspectRatio="xMidYMid meet">
        ${pMeta.svgInner}
      </svg>
      <div class="hover-box" id="hb_${slotKey}"></div>
    `;

    const svgEl = wrap.querySelector("svg");
    const hbEl  = wrap.querySelector(".hover-box");
    const ldEl  = wrap.querySelector(`#${pTag}_leader`);
    const dtEl  = wrap.querySelector(`#${pTag}_dot`);

    entry = { key, prof, reg: effReg, phase, slotKey, pTag, meta: pMeta, stageEl: wrap, svgEl, hbEl, ldEl, dtEl };

    svgEl.addEventListener("click", (evt) => {
      const pt = svgEl.createSVGPoint();
      pt.x = evt.clientX; pt.y = evt.clientY;
      const svgP = pt.matrixTransform(svgEl.getScreenCTM().inverse());
      const tgt = evt.target;
      if (tgt.classList.contains("sankey-ribbon")) {
        const hitIdx = parseInt(tgt.getAttribute("data-idx"), 10);
        const rib = pMeta.ribbons[hitIdx - 1];
        const xg = rib.svgX;
        const frac = (svgP.x - xg[0]) / Math.max(1, xg[xg.length - 1] - xg[0]);
        navState.anchorSide = frac <= 0.60 ? "src" : "tgt";
        navState.anchorBlk  = frac <= 0.60 ? rib.srcBlk : rib.tgtBlk;
        selectPanelRibbon(slotKey, hitIdx, svgP.x);
      } else if (tgt.classList.contains("sankey-block")) {
        const b = parseInt(tgt.getAttribute("data-blk"), 10);
        const outR = pMeta.ribbons.filter(r => r.srcBlk === b);
        const inR  = pMeta.ribbons.filter(r => r.tgtBlk === b);
        if (outR.length > 0) {
          navState.anchorBlk = b; navState.anchorSide = "src";
          selectPanelRibbon(slotKey, outR[0].idx, outR[0].svgX[10]);
        } else if (inR.length > 0) {
          navState.anchorBlk = b; navState.anchorSide = "tgt";
          selectPanelRibbon(slotKey, inR[0].idx, inR[0].svgX[30]);
        }
      } else {
        clearPanelSelection(slotKey);
        navState.ribIdx = 0;
      }
    });

    panelCache.set(key, entry);
    return entry;
  }

  function findVisibleEntryBySlot(slotKey) {
    const specs = getActivePanelSpecs();
    const sp = specs.find(s => s.slotKey === slotKey) || specs[0];
    if (!sp) return null;
    return getOrBuildPanelEntry(sp.prof, activeLedger, sp.reg, sp.phase);
  }

  function clearPanelSelection(slotKey) {
    const parts = String(slotKey).split("__");
    const pr = parts.length === 3 ? parts[0] : (parts.length === 2 ? parts[0] : activeProfile);
    const rg = parts.length === 3 ? parts[1] : resolveRegionForProfile(pr, activeRegion);
    const ph = parts.length === 3 ? parts[2] : (parts.length === 2 ? parts[1] : parts[0]);
    const entry = panelCache.get(`${pr}|${activeLedger}|${rg}|${ph}|${cacheEpoch}`);
    if (!entry) return;
    entry.stageEl.querySelectorAll(".sankey-ribbon").forEach(el => el.setAttribute("fill-opacity", "0.46"));
    entry.stageEl.querySelectorAll(".node-label").forEach(el => { el.setAttribute("font-weight", "600"); el.setAttribute("fill", "#16202a"); });
    entry.hbEl.style.display = "none";
    if (entry.ldEl) entry.ldEl.setAttribute("visibility", "hidden");
    if (entry.dtEl) entry.dtEl.setAttribute("visibility", "hidden");
  }

  function selectPanelRibbon(slotKey, hitIdx, refSvgX) {
    (navState.visiblePhases || []).forEach(sk => { if (sk !== slotKey) clearPanelSelection(sk); });
    const entry = findVisibleEntryBySlot(slotKey);
    if (!entry) return;
    const pMeta = entry.meta;
    const rib = pMeta.ribbons[hitIdx - 1];
    if (!rib) return;

    navState.activePh = entry.slotKey;
    navState.ribIdx   = hitIdx;

    entry.stageEl.querySelectorAll(".sankey-ribbon").forEach(el => {
      const idx = parseInt(el.getAttribute("data-idx"), 10);
      el.setAttribute("fill-opacity", idx === hitIdx ? "0.92" : "0.13");
    });
    entry.stageEl.querySelectorAll(".node-label").forEach(el => {
      const idNum = parseInt(el.id.split("_lbl_")[1], 10);
      if (idNum === rib.srcBlk || idNum === rib.tgtBlk) {
        el.setAttribute("font-weight", "800"); el.setAttribute("fill", "#000000");
      } else {
        el.setAttribute("font-weight", "600"); el.setAttribute("fill", "#6e7785");
      }
    });

    const xg = rib.svgX, N = xg.length;
    let sIdx = 0, bestD = 1e9;
    for (let i = 0; i < N; i++) {
      const d = Math.abs(xg[i] - refSvgX);
      if (d < bestD) { bestD = d; sIdx = i; }
    }
    sIdx = Math.min(Math.max(sIdx, 6), N - 7);
    const xPin = xg[sIdx], yPin = rib.svgYMid[sIdx];
    const wf = sIdx / (N - 1);
    const cLoc = [0, 1, 2].map(c => Math.round((1 - wf) * rib.cS[c] + wf * rib.cT[c]));
    const borderCss = `rgb(${cLoc.map(v => Math.round(0.75 * v)).join(",")})`;
    const bgCss     = `rgb(${cLoc.map(v => Math.round(233 + 0.08 * v)).join(",")})`;

    const hb = entry.hbEl;
    hb.innerHTML = rib.html;
    hb.style.borderColor = borderCss;
    hb.style.backgroundColor = bgCss;
    hb.style.display = "block";

    const scX = pMeta.svgW / Math.max(1, entry.stageEl.clientWidth);
    const scY = pMeta.svgH / Math.max(1, entry.stageEl.clientHeight);
    const pos = placeCalloutBox(pMeta, rib, xPin, yPin, hb.offsetWidth * scX, hb.offsetHeight * scY);
    hb.style.left = `${(pos.boxX / pMeta.svgW) * 100}%`;
    hb.style.top  = `${(pos.boxY / pMeta.svgH) * 100}%`;

    if (entry.ldEl) {
      entry.ldEl.setAttribute("x1", xPin); entry.ldEl.setAttribute("y1", yPin);
      entry.ldEl.setAttribute("x2", pos.attX); entry.ldEl.setAttribute("y2", pos.attY);
      entry.ldEl.setAttribute("stroke", borderCss); entry.ldEl.setAttribute("visibility", "visible");
    }
    if (entry.dtEl) {
      entry.dtEl.setAttribute("cx", xPin); entry.dtEl.setAttribute("cy", yPin);
      entry.dtEl.setAttribute("stroke", borderCss); entry.dtEl.setAttribute("visibility", "visible");
    }
  }

  function renderDecompTable() {
    const P = profData();
    const rawCsv = activeLedger === "fiscal" ? P.table14_raw[activeRegion] : P.table15_raw[activeRegion];
    const lines = rawCsv.trim().split(/\r?\n/);
    const hdrs = lines[0].split(",");
    const rows = lines.slice(1).map(l => l.split(","));

    document.getElementById("tblHeaderTitle").textContent = activeLedger === "fiscal"
      ? `Table 14 — 6-Gate (29-Node) Lifecycle Fiscal Decomposition (${activeRegion} — ${activeProfile}${activeSdgMode ? " +SDG/BODE³" : ""})`
      : `Table 15 — 5-Stage (18-Node) Child Fates Population Decomposition (${activeRegion} — ${activeProfile}${activeSdgMode ? " +SDG/BODE³" : ""})`;

    const thead = document.getElementById("decompThead");
    const tbody = document.getElementById("decompTbody");

    if (activeLedger === "fiscal") {
      const keepIdx = [0, 1];
      CANON_PHASES.forEach(ph => {
        const ip = hdrs.findIndex(h => h === `${ph}_Pop_Pct`);
        const ic = hdrs.findIndex(h => h.startsWith(`${ph}_CohortFlow_`));
        if (ip >= 0) keepIdx.push(ip);
        if (ic >= 0) keepIdx.push(ic);
      });
      keepIdx.push(hdrs.length - 1);
      const lastPos = keepIdx.length - 1;
      thead.innerHTML = "<tr>" + keepIdx.map(i => `<th>${escHtml(hdrs[i])}</th>`).join("") + "</tr>";
      tbody.innerHTML = rows.map(r => {
        const dVal = parseFloat(r[hdrs.length - 1]);
        const cls = dVal > 0 ? "pos-txt" : (dVal < 0 ? "neg-txt" : "");
        return "<tr>" + keepIdx.map((ci, k) => `<td class="${k === lastPos ? cls : ""}">${escHtml(r[ci])}</td>`).join("") + "</tr>";
      }).join("");
    } else {
      const lastCol = hdrs.length - 1;
      thead.innerHTML = "<tr>" + hdrs.map(h => `<th>${escHtml(h)}</th>`).join("") + "</tr>";
      tbody.innerHTML = rows.map(r => {
        const dVal = parseFloat(r[lastCol]);
        const cls = dVal > 0 ? "pos-txt" : (dVal < 0 ? "neg-txt" : "");
        return "<tr>" + r.map((cell, ci) => `<td class="${ci === lastCol ? cls : ""}">${escHtml(cell)}</td>`).join("") + "</tr>";
      }).join("");
    }
  }

  function syncPrintPageRule() {
    const nP = getActivePanelSpecs().length;
    document.body.dataset.printPanels = String(nP);
    document.body.classList.toggle("print-multi", nP >= 2);
    let stEl = document.getElementById("dynamicPrintPageStyle");
    if (!stEl) {
      stEl = document.createElement("style");
      stEl.id = "dynamicPrintPageStyle";
      document.head.appendChild(stEl);
    }
    const pageSpec = (nP === 1) ? "A3 landscape" : (nP <= 3 ? "A3 portrait" : "A1 portrait");
    const pageMarg = (nP === 4) ? "7mm" : "6mm";
    stEl.textContent = `@media print { @page { size: ${pageSpec}; margin: ${pageMarg}; } }`;
  }

  function updateIsoSheetBentoStrip() {
    const vIso = document.getElementById("isoSheetValTxt");
    const sIso = document.getElementById("isoSheetSubTxt");
    const vCoh = document.getElementById("cohortScaleValTxt");
    const sCoh = document.getElementById("cohortScaleSubTxt");
    if (!vIso || !vCoh) return;
    const specs = getActivePanelSpecs();
    const profs = getActiveProfilesToShow();
    const regs  = (profs.length > 1) ? [activeRegion] : getActiveRegionsToShow(activeProfile);
    const pList = getActivePhasesToShow();
    const stackDesc = (profs.length > 1)
      ? `${profs.map(pid => (DB.profiles[pid] && DB.profiles[pid].countryShort) || pid).join("+")} @ ${activePhase}`
      : (regs.length > 1 ? `${regs.join(" vs ")} @ ${activePhase}` : pList.join("→"));
    const sm = (specs.length === 1) ? [`1-Panel (${stackDesc})`, "A3 / A1 Landscape · Full-Page"]
             : (specs.length <= 3)  ? [`${specs.length}-Panel Portrait Stack`, `A3 Portrait · ${stackDesc}`]
             :                        [`${specs.length}-Panel Portrait Stack`, `A1 Portrait · ${stackDesc}`];
    vIso.textContent = sm[0];
    sIso.textContent = sm[1];
    const bp = baseProfData();
    const cIso = (bp.kcurr || "kNZD").replace(/^k/, "");
    vCoh.textContent = `${(bp.cohortBirthsK || 60).toFixed(0)}k births/yr · ${(bp.adultStockM || 4.0).toFixed(1)}M`;
    sCoh.textContent = `${bp.countryShort || "NZ"} · ${cIso} Real 2025 Ledger`;
  }

  function updateLocalRatesSankeyStrip() {
    const el = document.getElementById("localRatesSankeyStrip");
    if (!el) return;
    const bp = baseProfData();
    const m = computeLocalRatesMetrics(
      bp,
      activeRegion,
      `${activeProfile}|${activeSdgMode ? 1 : 0}|crown`,
      crownProfileMemo
    );
    const lr = m.lr;
    const isCrown = (activeGovScope === "crown");
    const shockTip = `2023→26 Rates Shock: +${(lr.coalition_jump_23_26_curr || 0).toFixed(0)} ${m.cIso}/HH (+${(lr.coalition_jump_23_26_pct || 0).toFixed(1)}%) | Q1 UAGC: ${(lr.uagc_q1_2026_pct_ahc || 0).toFixed(2)}% → ${(lr.uagc_q1_2056_ref_pct_ahc || 0).toFixed(2)}% AHC`;

    el.innerHTML =
      `<div class="bento-cell" title="${escHtml((lr.local_tax_label || "Local Rates") + ": " + m.cleanMandate)}">` +
        `<div class="bc-kicker">${escHtml(lr.local_tax_label || "Local Mandate")}</div>` +
        `<div class="bc-val">${m.s4bPct}% S4B / ${m.hcPct}% HC</div>` +
        `<div class="bc-sub">${escHtml(m.cleanMandate)}</div>` +
      `</div>` +
      `<div class="bento-cell${isCrown ? " teal" : ""}" title="Gate-6 Good Tax / Direct Outlay ROI Ratio (Consolidated General Government vs. Crown-Only Central Budget)">` +
        `<div class="bc-kicker">${isCrown ? "Crown-Only ROI Active" : "Consol vs Crown ROI"}</div>` +
        `<div class="bc-val">${m.roiCons.toFixed(2)}x &rarr; ${m.roiCrwn.toFixed(2)}x</div>` +
        `<div class="bc-sub">Net ${m.fCons >= 0 ? "+" : ""}${m.fCons.toFixed(1)} ${bp.kcurr}/yr (&minus;${m.strippedK.toFixed(1)}k local)</div>` +
      `</div>` +
      `<div class="bento-cell teal" title="${escHtml(shockTip)}">` +
        `<div class="bc-kicker">2056 Sector 4B Dividend</div>` +
        `<div class="bc-val" style="color:#065f46;">+${Math.round(m.div30).toLocaleString()} ${m.cIso}/HH/yr</div>` +
        `<div class="bc-sub">60y PV +${m.pv60}k &middot; UAGC ${(lr.uagc_q1_2056_ref_pct_ahc || 0).toFixed(2)}%</div>` +
      `</div>`;
  }

  function updatePhiRetainDiagStrip() {
    const el = document.getElementById("phiRetainDiagStrip");
    if (!el) return;
    syncActivePhiForRegimeContext();
    const rawBp = baseProfData();
    const regs = rawBp.domRegions || ["Rural", "Small", "Large", "Auckland"];
    const kappa4 = computeRegionalKappa4(rawBp);
    const rr = rawBp.regionalRetention || {};
    const lr0 = rawBp.localRates || {};
    const cIso = (rawBp.kcurr || "kNZD").replace(/^k/, "");

    const isPreOnly = isPreReformOnlyView();
    const badgeEl = document.getElementById("phiModeBadge");
    const c0El = document.getElementById("phiExtCard0");
    const c1El = document.getElementById("phiExtCard1");
    if (c0El) c0El.classList.toggle("active-def", activePhiRetain <= 0.001);
    if (c1El) c1El.classList.toggle("active-ret", activePhiRetain >= 0.999);

    const rPctEl = document.getElementById("phiExt1RuralPct");
    const pLblEl = document.getElementById("phiExt1PrimateLbl");
    if (rPctEl) rPctEl.textContent = `${(100.0 * kappa4[0]).toFixed(1)}%`;
    if (pLblEl) pLblEl.textContent = regs[3] || "Metro";

    const rIdx = regs.indexOf(activeRegion);
    const regLbl = activeRegion;
    let kapDisp = 1.0;
    if (rIdx >= 0) {
      kapDisp = kappa4[rIdx];
    } else if (activeRegion === "Urban") {
      const pw = rawBp.popWeights || [0.16, 0.24, 0.259, 0.341];
      const uW = pw[1] + pw[2] + pw[3];
      kapDisp = (pw[1] * kappa4[1] + pw[2] * kappa4[2] + pw[3] * kappa4[3]) / Math.max(1e-9, uW);
    }

    if (isPreOnly) {
      const poolPct = Math.round((1.0 - activePhiRetain) * 100);
      if (badgeEl) {
        if (activePhiRetain >= 0.999) {
          badgeEl.className = "badge badge-plum";
          badgeEl.innerHTML = `${activePhase} Status Quo: Council Silos (&phi; = 1.00)`;
        } else if (activePhiRetain <= 0.001) {
          badgeEl.className = "badge badge-pos";
          badgeEl.innerHTML = `${activePhase} Counterfactual: Nationalized Rates (&phi; = 0.00)`;
        } else {
          badgeEl.className = "badge badge-pos";
          badgeEl.innerHTML = `${activePhase} CF: ${poolPct}% Nationalized / ${100 - poolPct}% Silo`;
        }
      }

      const hcPct  = Math.round(100 * (lr0.local_hc_mandate_share || 0.04));
      const s4bPct = Math.round(100 * (lr0.local_s4b_mandate_share || 0.96));
      const gamma  = computeSS0CouncilPoolLeverage(rawBp);
      const poolSh = 1.0 - activePhiRetain;

      const kMin = Math.min(...kappa4), kMax = Math.max(...kappa4);
      const kapValStr = (rIdx >= 0 || activeRegion === "Urban")
        ? `${kapDisp.toFixed(2)}x (${regLbl})`
        : `${kMin.toFixed(2)}x – ${kMax.toFixed(2)}x`;
      const kapSubStr = `${s4bPct}% Trunks · ${hcPct}% HC Mandate`;

      const effCapPct = 100.0 * ((1.0 - activePhiRetain) + activePhiRetain * ((rIdx >= 0 || activeRegion === "Urban") ? kapDisp : kappa4[0]));
      const capValStr = (activeRegion === "National" && activePhiRetain <= 0.001)
        ? "100% Equalized Rates"
        : `${(rIdx >= 0 || activeRegion === "Urban") ? regLbl : "Rural"} ${effCapPct.toFixed(1)}%`;
      const capSubStr = activePhiRetain >= 0.999
        ? `Status Quo Local Silos (${(lr0.local_ownrev_2026_bcurr || 9.2).toFixed(1)}B/yr)`
        : `Captures ~${Math.round(100 * poolSh * gamma)}% of SS1 Gap (No Gate 1–4 Pool)`;
      const capCls = activePhiRetain <= 0.001 ? "teal" : (effCapPct < 75.0 ? "warn" : "plum");

      const rNatSS0 = lr0.rates_hh_2056_ss0_nat_curr || (cIso === "EUR" ? 12570 : 7457);
      const rRurSilo = Math.round(rNatSS0 + ((lr0.yr30_div_rural_curr_per_hh || 0) - (lr0.yr30_div_nat_curr_per_hh || 0)));
      const rRurPool = Math.round(rNatSS0 * 0.72);
      const rRurNow  = Math.round((1.0 - poolSh) * rRurSilo + poolSh * rRurPool);

      const ceMap = rr.ceByReg || {};
      const ceArr = ceMap[activeRegion] || ceMap["National"] || [20.0, 19.5, 19.0, 18.5, 18.0];
      const fullSpread = Math.max(0.8, ceArr[0] - ceArr[ceArr.length - 1]);
      const cfCeGain = poolSh * ((activeRegion === "Rural") ? 0.24 * fullSpread : (activeRegion === "Small" ? 0.19 * fullSpread : 0.32 * gamma * ceArr[0]));
      const ceValStr = activePhiRetain >= 0.999
        ? "0.0% (SS0 Baseline)"
        : `+${cfCeGain.toFixed(1)}% CE (vs +${ceArr[0].toFixed(1)}% SS2)`;
      const ceSubStr = `Rural Yr30 Rates: ${cIso} ${rRurNow.toLocaleString()}/hh`;
      const ceCls = activePhiRetain >= 0.999 ? "plum" : "teal";

      el.innerHTML =
        `<div class="bento-cell plum" title="Existing SS0 municipal/council tax base disparity and statutory spending mandate (${s4bPct}% horizontal trunks vs ${hcPct}% human capital)">` +
          `<div class="bc-kicker">SS0 Council Base (<span style="text-transform:none;font-size:11px;">&kappa;</span>)</div>` +
          `<div class="bc-val">${escHtml(kapValStr)}</div>` +
          `<div class="bc-sub">${escHtml(kapSubStr)}</div>` +
        `</div>` +
        `<div class="bento-cell ${capCls}" title="Counterfactual equalization of existing SS0 council rates/municipal taxes without SS1 progressive land/estate reform or Crown Gate 1–4 expansion">` +
          `<div class="bc-kicker">SS0 Rates Pooling</div>` +
          `<div class="bc-val">${escHtml(capValStr)}</div>` +
          `<div class="bc-sub">${escHtml(capSubStr)}</div>` +
        `</div>` +
        `<div class="bento-cell ${ceCls}" title="Nationalizing existing council taxes relieves Rural rates &amp; trunk backlogs, but without Gate 1–4 investments achieves only a fraction of full SS2 welfare">` +
          `<div class="bc-kicker">${escHtml(regLbl)} SS0 CF Gain</div>` +
          `<div class="bc-val">${escHtml(ceValStr)}</div>` +
          `<div class="bc-sub">${escHtml(ceSubStr)}</div>` +
        `</div>`;
      return;
    }

    if (badgeEl) {
      if (activePhiRetain <= 0.001) {
        badgeEl.className = "badge badge-pos";
        badgeEl.innerHTML = "Our SS1/SS2 Default (&phi; = 0.00)";
      } else if (activePhiRetain >= 0.999) {
        badgeEl.className = "badge badge-plum";
        badgeEl.innerHTML = "SS0 Local-Silo Rule (&phi; = 1.00)";
      } else {
        badgeEl.className = "badge badge-plum";
        badgeEl.innerHTML = `Hybrid: ${Math.round((1 - activePhiRetain) * 100)}% Pool / ${Math.round(activePhiRetain * 100)}% Silo`;
      }
    }

    let kapValStr = "", kapSubStr = "";
    let capValStr = "", capSubStr = "", capCls = "teal";
    if (rIdx >= 0 || activeRegion === "Urban") {
      const fundPct = 100.0 * ((1.0 - activePhiRetain) + activePhiRetain * kapDisp);
      kapValStr = `${kapDisp.toFixed(2)}x (${regLbl})`;
      kapSubStr = "Post-45% Home/Farm Shield";
      capValStr = `${fundPct.toFixed(1)}% of Need`;
      capSubStr = activePhiRetain <= 0.001 ? "100% Universal Valtionosuus" : (fundPct < 99.5 ? "Cunha–Heckman Cliff Active" : "Concave Saturation + Tiebout");
      capCls    = fundPct >= 99.0 ? (activePhiRetain <= 0.001 ? "teal" : "plum") : (fundPct < 75.0 ? "warn" : "plum");
    } else {
      const kMin = Math.min(...kappa4), kMax = Math.max(...kappa4);
      const rurFundPct = 100.0 * ((1.0 - activePhiRetain) + activePhiRetain * kappa4[0]);
      kapValStr = `${kMin.toFixed(2)}x – ${kMax.toFixed(2)}x`;
      kapSubStr = `Rural vs ${regs[3]} Base`;
      capValStr = activePhiRetain <= 0.001 ? "100% All Regions" : `Rural ${rurFundPct.toFixed(1)}%`;
      capSubStr = activePhiRetain <= 0.001 ? "Universal Gate 1–4 Pool" : `${regs[3]} Tiebout Land Bid-Up`;
      capCls    = activePhiRetain <= 0.001 ? "teal" : (rurFundPct < 75.0 ? "warn" : "plum");
    }

    const ceMap = rr.ceByReg || {};
    const ceArr = ceMap[activeRegion] || ceMap["National"];
    let ceValStr = "—", dCe = 0.0;
    if (ceArr) {
      const ce0 = ceArr[0], ceNow = interpPhiSeries(ceArr, activePhiRetain);
      dCe = ceNow - ce0;
      ceValStr = activePhiRetain <= 0.001
        ? `+${ce0.toFixed(1)}% CE (Opt)`
        : `+${ceNow.toFixed(1)}% (${dCe >= 0 ? "+" : ""}${dCe.toFixed(1)} pp)`;
    }
    const r0 = rr.ruralRatesPhi0 || (cIso === "EUR" ? 1120 : 1945);
    const r1 = rr.ruralRatesPhi1 || (cIso === "EUR" ? 2380 : 4114);
    const rNow = Math.round((1.0 - activePhiRetain) * r0 + activePhiRetain * r1);
    const rSS0 = Math.round((lr0.rates_hh_2056_ss0_nat_curr || (cIso === "EUR" ? 12570 : 7457)));
    const showRuralRates = (activeRegion === "Rural" || activeRegion === "National");
    const ceSubStr = showRuralRates
      ? `Rural Yr30: ${rNow.toLocaleString()} (SS0 ${rSS0.toLocaleString()})`
      : `${regLbl} SS2 Welfare Path`;
    const ceCls = activePhiRetain <= 0.001 ? "teal" : (dCe < -1.0 ? "warn" : "plum");

    el.innerHTML =
      `<div class="bento-cell plum" title="Regional per-capita taxable property &amp; estate capacity after the 45% homestead and working-farm shield (population-weighted mean = 1.00x)">` +
        `<div class="bc-kicker">Post-Shield Base (<span style="text-transform:none;font-size:11px;">&kappa;</span>)</div>` +
        `<div class="bc-val">${escHtml(kapValStr)}</div>` +
        `<div class="bc-sub">${escHtml(kapSubStr)}</div>` +
      `</div>` +
      `<div class="bento-cell ${capCls}" title="Regional Gate 1–4 early-childhood, mentoring, and Youth Grant funding relative to universal need">` +
        `<div class="bc-kicker">Gate 1–4 Capacity</div>` +
        `<div class="bc-val">${escHtml(capValStr)}</div>` +
        `<div class="bc-sub">${escHtml(capSubStr)}</div>` +
      `</div>` +
      `<div class="bento-cell ${ceCls}" title="Solved 5-Region OLG newborn welfare (SS2 CE %) and Year-30 Rural household council rates across phi in [0, 1]">` +
        `<div class="bc-kicker">${escHtml(regLbl)} SS2 &amp; Rates</div>` +
        `<div class="bc-val">${escHtml(ceValStr)}</div>` +
        `<div class="bc-sub">${escHtml(ceSubStr)}</div>` +
      `</div>`;
  }

  function renderExplorer() {
    syncPosterPhaseButtonsUI();
    syncActivePhiForRegimeContext();
    const panelSpecs = getActivePanelSpecs();
    const profsToShow  = getActiveProfilesToShow();
    const phasesToShow = (profsToShow.length > 1) ? [activePhase] : getActivePhasesToShow();

    const P = profData();
    const bT0 = document.getElementById("btnPhaseT0");
    if (bT0 && P.t0Btn) { bT0.textContent = "T0"; bT0.title = `${P.t0Btn} (Click = radio, Shift-Click = stack)`; }
    const bT09 = document.getElementById("btnPhaseT2009");
    if (bT09 && P.t2009Btn) { bT09.textContent = "T2009"; bT09.title = `${P.t2009Btn} (Click = radio, Shift-Click = stack)`; }
    const anchorLabels = profsToShow.map(pid => (DB.profiles[pid] && DB.profiles[pid].anchor) || pid).join(" + ");
    document.getElementById("ledgerBadge").textContent = `${anchorLabels}${activeSdgMode ? " +SDG" : ""}`;
    const regsToShow = (profsToShow.length > 1) ? [activeRegion] : getActiveRegionsToShow(activeProfile);
    const regDisplay = (profsToShow.length > 1)
      ? Array.from(new Set(panelSpecs.map(s => s.reg))).join("/")
      : regsToShow.join(" + ");
    document.getElementById("regPhaseBadge").textContent = `${regDisplay} — ${phasesToShow.join(" → ")}`;

    const fSS0 = P.fates[activeRegion].SS0.pop18;
    const fSS2 = P.fates[activeRegion].SS2.pop18;
    const mSS0 = P.fiscal[activeRegion].SS0;
    const mSS2 = P.fiscal[activeRegion].SS2;

    document.getElementById("kpi1Main").textContent = `${fSS0[9].toFixed(1)}% → ${fSS2[9].toFixed(1)}%`;
    document.getElementById("kpi1Sub").textContent  = `${activeRegion}: SS0 Status Quo → SS2 Harvest`;
    document.getElementById("kpi2Main").textContent = `${fSS0[11].toFixed(1)}% → ${fSS2[11].toFixed(1)}%`;
    document.getElementById("kpi2Sub").textContent  = `Adolescent Mentoring: ${fSS0[8].toFixed(1)}% → ${fSS2[8].toFixed(1)}%`;
    document.getElementById("kpi3Main").textContent = `${mSS0.pop29[19].toFixed(1)}% → ${mSS2.pop29[19].toFixed(1)}% Builders`;
    document.getElementById("kpi3Sub").textContent  = `Passive Land Rent [z_l]: ${mSS0.pop29[18].toFixed(1)}% → ${mSS2.pop29[18].toFixed(1)}%`;
    const s0 = (mSS0.netFisc >= 0 ? "+" : "") + mSS0.netFisc.toFixed(1);
    const s2 = (mSS2.netFisc >= 0 ? "+" : "") + mSS2.netFisc.toFixed(1);
    document.getElementById("kpi4Main").textContent = `${s0} → ${s2} ${P.kcurr || "kNZD"}/yr`;
    document.getElementById("kpi4Sub").textContent  = `SS2 Split: +${(0.5 * Math.max(0, mSS2.netFisc)).toFixed(1)}k Debt + ${(0.5 * Math.max(0, mSS2.netFisc)).toFixed(1)}k Infra`;

    navState.visiblePhases.forEach(sk => clearPanelSelection(sk));
    navState.visiblePhases = panelSpecs.map(s => s.slotKey);
    navState.ribIdx = 0;

    const entries = panelSpecs.map(s => getOrBuildPanelEntry(s.prof, activeLedger, s.reg, s.phase));
    entries.forEach(e => clearPanelSelection(e.slotKey));

    const container = document.getElementById("stagesContainer");
    container.replaceChildren(...entries.map(e => e.stageEl));

    renderDecompTable();
    syncPrintPageRule();
    updateIsoSheetBentoStrip();
    updateLocalRatesSankeyStrip();
    updatePhiRetainDiagStrip();
  }

  window.addEventListener("keydown", (evt) => {
    if (evt.key === "Escape") {
      navState.visiblePhases.forEach(ph => clearPanelSelection(ph));
      navState.ribIdx = 0;
      return;
    }
    if (navState.ribIdx === 0 || !navState.activePh) return;
    const ph = navState.activePh;
    const entry = findVisibleEntryBySlot(ph);
    if (!entry || !entry.meta) return;
    const pMeta = entry.meta;

    if (evt.key === "ArrowUp" || evt.key === "ArrowDown") {
      evt.preventDefault();
      const bLinks = pMeta.ribbons.filter(r => (navState.anchorSide === "src" ? r.srcBlk : r.tgtBlk) === navState.anchorBlk);
      if (bLinks.length <= 1) return;
      let pos = bLinks.findIndex(r => r.idx === navState.ribIdx);
      if (pos < 0) pos = 0;
      pos = evt.key === "ArrowUp" ? (pos + 1) % bLinks.length : (pos - 1 + bLinks.length) % bLinks.length;
      const nxt = bLinks[pos];
      selectPanelRibbon(ph, nxt.idx, nxt.svgX[navState.anchorSide === "src" ? 11 : 29]);
    } else if (evt.key === "ArrowRight") {
      evt.preventDefault();
      const curr = pMeta.ribbons[navState.ribIdx - 1];
      const nextOut = pMeta.ribbons.filter(r => r.srcBlk === curr.tgtBlk);
      if (nextOut.length > 0) {
        navState.anchorBlk = curr.tgtBlk; navState.anchorSide = "src";
        selectPanelRibbon(ph, nextOut[0].idx, nextOut[0].svgX[11]);
      }
    } else if (evt.key === "ArrowLeft") {
      evt.preventDefault();
      const curr = pMeta.ribbons[navState.ribIdx - 1];
      const prevIn = pMeta.ribbons.filter(r => r.tgtBlk === curr.srcBlk);
      if (prevIn.length > 0) {
        navState.anchorBlk = curr.srcBlk; navState.anchorSide = "tgt";
        selectPanelRibbon(ph, prevIn[0].idx, prevIn[0].svgX[29]);
      }
    }
  });

  document.querySelectorAll(".prof-btn").forEach(btn => {
    btn.addEventListener("click", (evt) => {
      const pid = btn.dataset.prof;
      if (evt.shiftKey || evt.ctrlKey || evt.metaKey) {
        if (getActiveRegionsToShow(activeProfile).length > 1) activeRegions = [activeRegion];
        if (getActivePhasesToShow().length > 1) {
          activePosterPhases = [activePhase];
          activeLayout = "single";
        }
        const cur = getActiveProfilesToShow();
        if (cur.indexOf(pid) !== -1) {
          if (cur.length > 1) {
            activeProfiles = cur.filter(x => x !== pid);
            if (activeProfile === pid) activeProfile = activeProfiles[0];
          }
        } else {
          activeProfiles = CANON_PROFILES.filter(x => x === pid || cur.indexOf(x) !== -1);
          activeProfile = pid;
        }
      } else {
        activeProfile  = pid;
        activeProfiles = [pid];
      }
      syncRegionButtonsForProfile();
      syncPosterPhaseButtonsUI();
      invalidateSankeyCache();
      renderExplorer();
    });
  });

  document.querySelectorAll(".ledger-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      activeLedger = btn.dataset.ledger;
      document.querySelectorAll(".ledger-btn").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      renderExplorer();
    });
  });

  const btnAll4 = document.getElementById("btnPosterAll4");
  if (btnAll4) {
    btnAll4.addEventListener("click", () => {
      if (getActiveProfilesToShow().length > 1 || getActiveRegionsToShow(activeProfile).length > 1) return;
      const cur = getActivePhasesToShow();
      activePosterPhases = (cur.length === CANON_PHASES.length) ? [activePhase] : CANON_PHASES.slice();
      activeLayout = (activePosterPhases.length === 1) ? "single" : "arc5";
      syncPosterPhaseButtonsUI();
      invalidateSankeyCache();
      renderExplorer();
    });
  }

  const btnAbout = document.getElementById("btnSankeyAbout");
  const aboutDrw = document.getElementById("sankeyAboutDrawer");
  const btnAboutClose = document.getElementById("btnCloseSankeyAbout");
  if (btnAbout && aboutDrw) {
    btnAbout.addEventListener("click", () => aboutDrw.classList.toggle("open"));
  }
  if (btnAboutClose && aboutDrw) {
    btnAboutClose.addEventListener("click", () => aboutDrw.classList.remove("open"));
  }

  document.querySelectorAll(".reg-btn").forEach(btn => {
    btn.addEventListener("click", (evt) => handleRegionButtonClick(btn.dataset.reg, evt));
  });

  document.querySelectorAll(".phase-btn").forEach(btn => {
    btn.addEventListener("click", (evt) => {
      const ph = btn.dataset.ph;
      if (evt.shiftKey || evt.ctrlKey || evt.metaKey) {
        if (getActiveProfilesToShow().length > 1) activeProfiles = [activeProfile];
        if (getActiveRegionsToShow(activeProfile).length > 1) activeRegions = [activeRegion];
        const cur = getActivePhasesToShow();
        if (cur.indexOf(ph) !== -1) {
          if (cur.length > 1) {
            activePosterPhases = cur.filter(x => x !== ph);
            if (activePhase === ph) activePhase = activePosterPhases[0];
          }
        } else {
          activePosterPhases = CANON_PHASES.filter(x => x === ph || cur.indexOf(x) !== -1);
          activePhase = ph;
        }
        activeLayout = (activePosterPhases.length === 1) ? "single" : "custom";
      } else {
        activePhase = ph;
        activePosterPhases = [ph];
        activeLayout = "single";
      }
      syncPosterPhaseButtonsUI();
      invalidateSankeyCache();
      renderExplorer();
    });
  });

  document.getElementById("btnDownloadSVG").addEventListener("click", () => {
    const specs = getActivePanelSpecs();
    const nP = specs.length;
    const panelW = 1860, panelH = 885, gapY = 18;
    const totH = nP * panelH + (nP - 1) * gapY;

    const groups = specs.map((sp, idx) => {
      const ent = getOrBuildPanelEntry(sp.prof, activeLedger, sp.reg, sp.phase);
      const expInner = ent.meta.svgInner.replace(new RegExp(ent.pTag + "_", "g"), `exp_${idx}_`);
      return `<g transform="translate(0, ${idx * (panelH + gapY)})" font-family="Helvetica, Arial, sans-serif">${expInner}</g>`;
    });

    const fullSvg = `<?xml version="1.0" encoding="UTF-8"?>\n` +
      `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${panelW} ${totH}" width="${panelW}mm" height="${Math.round(totH * 1.0)}mm">\n` +
      `  <rect width="100%" height="100%" fill="#ffffff"/>\n` +
      groups.join("\n") + `\n</svg>\n`;

    const blob = new Blob([fullSvg], { type: "image/svg+xml;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    const lTag = activeLedger === "fiscal" ? "ChildFiscal_6Gate" : "ChildFates_5Stage";
    const profTag = getActiveProfilesToShow().map(pid => (DB.profiles[pid] && DB.profiles[pid].anchor) || pid).join("_vs_");
    const regTag  = (getActiveProfilesToShow().length > 1 ? [activeRegion] : getActiveRegionsToShow(activeProfile)).join("_vs_");
    a.href = url;
    a.download = `Poster_${lTag}_${nP}Panel_${regTag}_${profTag}${activeSdgMode ? "_SDG" : ""}.svg`;
    document.body.appendChild(a); a.click(); document.body.removeChild(a);
    URL.revokeObjectURL(url);
  });

  document.getElementById("btnPrintPoster").addEventListener("click", () => {
    syncPrintPageRule();
    window.print();
  });
  window.addEventListener("beforeprint", syncPrintPageRule);

  document.getElementById("btnDownloadCSV").addEventListener("click", () => {
    const P = profData();
    const rawCsv = activeLedger === "fiscal" ? P.table14_raw[activeRegion] : P.table15_raw[activeRegion];
    const fname  = activeLedger === "fiscal"
      ? `Table14_FiscalLedger_6Gate_Decomp_${activeRegion}_${P.anchor}${activeSdgMode ? "_SDG" : ""}.csv`
      : `Table15_ChildFates_5Stage_Decomp_${activeRegion}_${P.anchor}${activeSdgMode ? "_SDG" : ""}.csv`;
    const blob = new Blob([rawCsv], { type: "text/csv;charset=utf-8;" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url; a.download = fname;
    document.body.appendChild(a); a.click(); document.body.removeChild(a);
    URL.revokeObjectURL(url);
  });

  document.querySelectorAll(".sdg-sk-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      const nextMode = (btn.dataset.sdg === "on");
      if (nextMode === activeSdgMode) return;
      activeSdgMode = nextMode;
      if (activeSdgMode) { const d = document.getElementById("skScopeDetails"); if (d) d.open = true; }
      document.querySelectorAll(".sdg-sk-btn").forEach(b => b.classList.toggle("active", (b.dataset.sdg === "on") === activeSdgMode));
      invalidateSankeyCache();
      renderExplorer();
    });
  });

  document.querySelectorAll(".gov-sk-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      const nextScope = btn.dataset.govscope || "consolidated";
      if (nextScope === activeGovScope) return;
      activeGovScope = nextScope;
      if (activeGovScope === "crown") { const d = document.getElementById("skScopeDetails"); if (d) d.open = true; }
      document.querySelectorAll(".gov-sk-btn").forEach(b => b.classList.toggle("active", b.dataset.govscope === activeGovScope));
      invalidateSankeyCache();
      renderExplorer();
    });
  });

  function setPhiRetainValue(val) {
    const clamped = Math.min(1.0, Math.max(0.0, isNaN(val) ? 0.0 : val));
    if (isPreReformOnlyView()) {
      phiRetainSS0 = clamped;
    } else {
      phiRetainReform = clamped;
    }
    const phiDet = document.getElementById("skPhiDetails");
    if (phiDet) phiDet.open = true;
    syncActivePhiForRegimeContext();
    invalidateSankeyCache();
    renderExplorer();
  }

  const phiSliderEl = document.getElementById("phiRetainSlider");
  if (phiSliderEl) {
    phiSliderEl.addEventListener("input", (e) => setPhiRetainValue(parseFloat(e.target.value)));
  }
  document.querySelectorAll(".phi-quick-btn, .phi-extreme-card").forEach(btn => {
    btn.addEventListener("click", () => setPhiRetainValue(parseFloat(btn.dataset.phi)));
  });

  // 5-Lens Kaupapa Guide Definitions (Matched to Document 1A Part I)
  const KAUPAPA_SPECS = {
    philanthropy: {
      bullets: [
        "<strong>Switch to 5-Stage Fates (Table 15):</strong> Watch Gate 1 birth vulnerability (Nodes 1–2) and Gate 2 unmitigated corners (Node 4) collapse by >75% from <code>SS0</code> to <code>SS1/SS2</code>.",
        "<strong>Inspect Gate 3 Adolescent Mentoring (Node 9):</strong> Click ribbons out of <em>Montessori / Tuakana Mentoring</em> to see how cross-age leadership closes Exits 1–4 (State Care, Hospital, Justice).",
        "<strong>Stress-test Metro Housing Squeeze:</strong> Toggle <code>NZ_GUiNZ2009</code> in Card 1 to compare contemporary urban rental pressure against the 1972 Dunedin baseline."
      ],
      apply: () => {
        activeProfile = "NZ_Dunedin1972"; activeLedger = "fates"; activeRegion = "National"; activeLayout = "stack3"; activePhiRetain = 0.0;
      },
      spotlights: ["ledgerBtns", "layoutBtns"]
    },
    venture: {
      bullets: [
        "<strong>Focus on 6-Gate Fiscal (Gate 5 Career Sorting):</strong> Compare Node 19 <em>Passive Land Speculation [z_l]</em> shrinking against Node 20 <em>Productive Enterprise Builders [z_h]</em> surging 5x+.",
        "<strong>Check Brain-Drain Reversal:</strong> Inspect Node 21/29 (<em>Emigrated Abroad</em>) in <code>Auckland</code> and <code>Large Cities</code> as housing cools and the Age-20 Youth Capital Grant launches.",
        "<strong>Follow the 50/50 Surplus Badge (Gate 6):</strong> See how adult enterprise tax growth funds both sovereign debt retirement and resilient horizontal infrastructure."
      ],
      apply: () => {
        activeProfile = "NZ_Dunedin1972"; activeLedger = "fiscal"; activeRegion = "Auckland"; activeLayout = "pair2"; activePhiRetain = 0.0;
      },
      spotlights: ["ledgerBtns", "regionBtns"]
    },
    policy: {
      bullets: [
        "<strong>Test the &phi; Pooling vs. Regional Nest-Feathering Slider:</strong> Click <em>Apply Preset</em> to open <strong>Rural SS1 Fates</strong>, then drag <strong>&phi; from 0.00 &rarr; 1.00</strong> in Panel 3 (right column) to watch Rural hardship and Exits 1–4 rebound when councils rely solely on local wealth bases (&kappa; = 0.14x).",
        "<strong>Toggle Gov Scope (Consolidated vs. Crown-Only):</strong> Surface New Zealand's 96% local council <code>Sector 4B</code> horizontal-trunk lock-in and the Year-30 household rates dividend.",
        "<strong>Compare parliamentary horizons:</strong> Switch between <code>SS1</code> (Incubation) and <code>SS2</code> (2050 Debt-Sunk Harvest)."
      ],
      apply: () => {
        activeProfile = "NZ_Dunedin1972"; activeLedger = "fates"; activeRegion = "Rural"; activePhase = "SS1"; activeLayout = "single"; activePhiRetain = 0.0;
      },
      spotlights: ["phiRetainBox", "localRatesSankeyStrip"]
    },
    economists: {
      bullets: [
        "<strong>Cross-Country Out-of-Sample Twin:</strong> Switch Card 1 to <code>FI_FBC1987</code> (Finnish 1987 Birth Cohort register twin) to verify frozen-parameter lifecycle &amp; municipal (<em>Valtionosuus</em>) parity.",
        "<strong>Couple Epidemiological Satellites:</strong> Toggle <code>SDG / BODE&sup3; Engine (+On)</code> in Card 2 to couple Layer-1 hospital/ACC savings and healthy life-year gains.",
        "<strong>Audit Exact Conservation:</strong> Export the active region's <code>Table 14 / 15 CSV</code> directly from Card 3."
      ],
      apply: () => {
        activeProfile = "FI_FBC1987"; activeLedger = "fiscal"; activeRegion = "National"; activeLayout = "stack3"; activePhiRetain = 0.0;
      },
      spotlights: ["profileBtns", "sdgSankeyBtns", "btnDownloadCSV"]
    },
    creatives: {
      bullets: [
        "<strong>Follow Young Creators in Auckland &amp; Large Cities:</strong> Switch to <code>5-Stage Fates</code> in <code>Auckland</code> to see how cooling rents (-7.5% to -10.5%) and the Age-20 Youth Capital Grant curb creative emigration (Node 18).",
        "<strong>Creative Agency at Gate 3 (Ages 12–14):</strong> Click Node 9 (<em>Montessori / Tuakana Mentoring</em>) to inspect the empirical evidence behind arts, <em>kapa haka</em>, and peer leadership.",
        "<strong>Export Infinite-DPI Story Graphics:</strong> Use Card 3's <em>Download Print-Ready Vector SVG</em> for publications and presentations."
      ],
      apply: () => {
        activeProfile = "NZ_Dunedin1972"; activeLedger = "fates"; activeRegion = "Auckland"; activeLayout = "pair2"; activePhiRetain = 0.0;
      },
      spotlights: ["regionBtns", "btnDownloadSVG"]
    }
  };

  let activeKaupapaKey = "philanthropy";
  function renderKaupapaTab(kpKey) {
    if (!KAUPAPA_SPECS[kpKey]) kpKey = "philanthropy";
    activeKaupapaKey = kpKey;
    document.querySelectorAll(".kaupapa-tab").forEach(b => b.classList.toggle("active", b.dataset.kp === kpKey));
    const narr = document.getElementById("kaupapaNarrative");
    const hint = document.getElementById("kaupapaDeepLinkHint");
    if (narr) narr.innerHTML = "<ul>" + KAUPAPA_SPECS[kpKey].bullets.map(s => `<li>${s}</li>`).join("") + "</ul>";
    if (hint) hint.innerHTML = `Deep-link: <code>?kaupapa=${kpKey}</code>`;
  }

  function syncAllControlButtonsToState() {
    activeProfiles = [activeProfile];
    activeRegions  = [activeRegion];
    syncRegionButtonsForProfile();
    document.querySelectorAll(".ledger-btn").forEach(b => b.classList.toggle("active", b.dataset.ledger === activeLedger));
    if (activeLayout !== "custom") setPosterPhasesFromLayout(activeLayout);
    syncPosterPhaseButtonsUI();
    if (isPreReformOnlyView()) phiRetainSS0 = activePhiRetain;
    else phiRetainReform = activePhiRetain;
    syncActivePhiForRegimeContext();
  }

  function openEnclosingDetails(el) {
    let d = el ? el.closest("details") : null;
    while (d) { d.open = true; d = d.parentElement ? d.parentElement.closest("details") : null; }
  }

  function pulseSpotlights(ids) {
    (ids || []).forEach(id => {
      const el = document.getElementById(id);
      if (!el) return;
      openEnclosingDetails(el);
      el.classList.remove("kaupapa-spotlight");
      void el.offsetWidth;
      el.classList.add("kaupapa-spotlight");
      setTimeout(() => el.classList.remove("kaupapa-spotlight"), 2800);
    });
  }

  const btnKpGuide = document.getElementById("btnKaupapaGuide");
  const kpDrawer   = document.getElementById("kaupapaDrawer");
  const btnKpClose = document.getElementById("btnCloseKaupapa");
  if (btnKpGuide && kpDrawer) {
    btnKpGuide.addEventListener("click", () => {
      kpDrawer.classList.toggle("open");
      renderKaupapaTab(activeKaupapaKey);
    });
  }
  if (btnKpClose && kpDrawer) {
    btnKpClose.addEventListener("click", () => kpDrawer.classList.remove("open"));
  }
  document.querySelectorAll(".kaupapa-tab").forEach(btn => {
    btn.addEventListener("click", () => renderKaupapaTab(btn.dataset.kp));
  });
  const btnApplyKp = document.getElementById("btnApplyKaupapaPreset");
  if (btnApplyKp) {
    btnApplyKp.addEventListener("click", () => {
      const sp = KAUPAPA_SPECS[activeKaupapaKey];
      if (!sp) return;
      sp.apply();
      syncAllControlButtonsToState();
      invalidateSankeyCache();
      renderExplorer();
      pulseSpotlights(sp.spotlights);
    });
  }

  syncRegionButtonsForProfile();
  syncPosterPhaseButtonsUI();
  renderKaupapaTab("philanthropy");

  // Optional URL query deep-link support (?kaupapa=policy&phi=0.50)
  try {
    const params = new URLSearchParams(window.location.search);
    const qKp  = (params.get("kaupapa") || "").toLowerCase();
    const qPhi = params.get("phi");
    if (KAUPAPA_SPECS[qKp]) {
      if (kpDrawer) kpDrawer.classList.add("open");
      renderKaupapaTab(qKp);
      KAUPAPA_SPECS[qKp].apply();
      if (qPhi !== null && !isNaN(parseFloat(qPhi))) {
        activePhiRetain = Math.min(1.0, Math.max(0.0, parseFloat(qPhi)));
      }
      syncAllControlButtonsToState();
      invalidateSankeyCache();
      setTimeout(() => pulseSpotlights(KAUPAPA_SPECS[qKp].spotlights), 250);
    } else if (qPhi !== null && !isNaN(parseFloat(qPhi))) {
      activePhiRetain = Math.min(1.0, Math.max(0.0, parseFloat(qPhi)));
      syncAllControlButtonsToState();
    }
  } catch (_) {}

  renderExplorer();
})();
