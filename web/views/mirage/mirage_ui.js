/* Layer 3 Thin UX, HiDPI Canvas Views A-E, View F Mandate Table & DOM Controller for Policy Mirage.
 * Consumes Layer 1 JSON blocks and Layer 2 Math (globalThis.IGW_MIRAGE_CORE).
 */
(function() {
  "use strict";

  const Core = globalThis.IGW_MIRAGE_CORE;
  if (!Core) {
    throw new Error("IGW_MIRAGE_CORE must be loaded before mirage_ui.js");
  }
  const eraScriptEl = document.getElementById("mirage-era-catalog-data");
  const IGW_ENGINE = Core.createMirageEngine({
    profileSpecs: JSON.parse(document.getElementById("mirage-profile-specs-data").textContent),
    channelImpacts: JSON.parse(document.getElementById("mirage-channel-impacts-data").textContent),
    eraCatalog: eraScriptEl ? JSON.parse(eraScriptEl.textContent) : null,
    ratesCapSpec: JSON.parse(document.getElementById("mirage-rates-cap-data").textContent),
    sdgCatalog: JSON.parse(document.getElementById("mirage-sdg-catalog-data").textContent)
  });

  const CAT = IGW_ENGINE.CATALOG;
  const LANE_META = IGW_ENGINE.LANE_META;
  const YEARS = IGW_ENGINE.YEARS;

  // Tri-state array for C01..C18:
  //   -1 = 2024-26 Shock Direction (u_i = refDir)
  //    0 = Off (u_i = 0)
  //   +1 = Symmetric Positive Reform Direction (u_i = -refDir)
  const INIT_2026_CODES = [1,2,3,4,5,6,7,8,9,10,11,21,22,23,24,25,26,27,28,29,51];
  let itemState = CAT.map(c => (INIT_2026_CODES.includes(c.codeNum) ? -1 : 0)); // Default: 2026 Enacted Coalition
  let activeProfile  = "Dunedin_22"; // "Dunedin_22" | "MetroSqueeze_GUiNZ" | "Finland_2025"
  let activeHarvYrs     = 20;          // 15 = Schedule A (2039), 20 = Schedule B (2044), 25 = Schedule C (2049)
  let activePersistMode = "sustained"; // "sustained" | "pilot6" | "pilot3" 
  let activeAuditIdx = 42;           // 5 = Yr 5 (2028), 15 = Yr 15 (2038), 42 = Full Horizon (2065)
  let activeLens     = "lens4";      // lens1..lens7
  let activeView     = "multipliers";
  let activeTrajRefMode = "level";
  let activePayeArm  = 2;
  let activePage = 1; // 1 = Contemporary Policy Explorer (Cxx), 2 = Historical Era & Whipsaw (52-row), 3 = Policy Algebra Lessons
  let lastExplorerPage = 1;
  let activeReferenceEra = "";
  let activeMidEraShockMode = "pre"; // "pre" | "shock"
  let activeLtfmVintageId = IGW_ENGINE.CANONICAL_LTFM_ID || "LTFM_2025";
  let eraRefUVec = new Array(CAT.length).fill(0.0);
  let sidebarDelegatedBound = false;
  const HIST_CHAINS_SUMMARY = IGW_ENGINE.evaluateCanonicalHistoricalChains();
  const collapsedLanes = new Set(); // multipliers | wedges | trajectory | lenses | actuarial
  let lastExportCSV = "";
  let lastExportName = "IGWelfare_Policy_Mirage_Export.csv";

  function isRowVisibleOnPage(c, pageOpt) {
    const pg = (pageOpt === undefined) ? activePage : pageOpt;
    return pg === 1 ? (c.codeNum < 100) : true;
  }

  const DEFAULT_HIST_ERA_ID = (IGW_ENGINE.resolveEraPresetMeta && IGW_ENGINE.resolveEraPresetMeta("era_key_2008_2012"))
    ? "era_key_2008_2012"
    : "";
  const DEFAULT_HIST_META = DEFAULT_HIST_ERA_ID ? IGW_ENGINE.resolveEraPresetMeta(DEFAULT_HIST_ERA_ID) : null;
  const DEFAULT_HIST_UVEC = DEFAULT_HIST_ERA_ID ? IGW_ENGINE.getEraUVec(DEFAULT_HIST_ERA_ID) : new Array(CAT.length).fill(0.0);

  const pageSnapshots = {
    contemporary: {
      itemState: CAT.map(c => (c.codeNum < 100 && INIT_2026_CODES.includes(c.codeNum) ? -1 : 0)),
      activeProfile: "Dunedin_22",
      activeLens: "lens4",
      activeAuditIdx: 42,
      activeHarvYrs: 20,
      activePersistMode: "sustained",
      activeView: "multipliers",
      activePresetExpr: "coalition_2026"
    },
    historical: {
      itemState: DEFAULT_HIST_ERA_ID
        ? IGW_ENGINE.uVecToStateArr(DEFAULT_HIST_UVEC)
        : CAT.map(c => (INIT_2026_CODES.includes(c.codeNum) ? -1 : 0)),
      activeEraId: DEFAULT_HIST_ERA_ID,
      midEraShockMode: "pre",
      activeEnvMode: "",
      matchEraProfile: true,
      matchEraLtfm: true,
      activeLtfmVintageId: (DEFAULT_HIST_META && DEFAULT_HIST_META.ltfmVintage)
        ? DEFAULT_HIST_META.ltfmVintage
        : (IGW_ENGINE.CANONICAL_LTFM_ID || "LTFM_2025"),
      activeProfile: (DEFAULT_HIST_META && DEFAULT_HIST_META.explorerProfileTag)
        ? DEFAULT_HIST_META.explorerProfileTag
        : "Dunedin_22",
      activeLens: "lens4",
      activeAuditIdx: 42,
      activeHarvYrs: 20,
      activePersistMode: "sustained",
      activeView: "multipliers",
      activePresetExpr: DEFAULT_HIST_ERA_ID ? "" : "coalition_2026"
    }
  };

  const LENS_INFO = {
    lens1: { tag: "Lens 1: 4-Yr OBEGALx", short: "4-Yr OBEGALx Cash (FY24–27)", isSilo: false,
      desc: "<strong>Lens 1 (4-Year OBEGALx Cash Horizon):</strong> Scores only FY2024–FY2027 Crown operating cash flows and assigns literally zero weight to Years 5–42. Public service, ECE, health, and Smokefree cuts appear as green 'surplus improvements' (+NZ$7.69B across the 12 cuts)." },
    lens2: { tag: "Lens 2: 8.0% Silo CBA", short: "8.0% Commercial Hurdle (Siloed)", isSilo: true,
      desc: "<strong>Lens 2 (8.0% Commercial Hurdle, Partial Equilibrium):</strong> Evaluates each commitment in isolation at an 8.0% real discount rate—erasing 71% of generational health/skill tails and ignoring all cross-portfolio synergies." },
    lens3: { tag: "Lens 3: 2.5% Silo CBAx", short: "2.5% Social Rate (Siloed CBAx)", isSilo: true,
      desc: "<strong>Lens 3 (2.5% Social Rate, Siloed Agency CBAx):</strong> Extends horizon to 2065 at 2.5% real, exposing -NZ$225.61B in isolated losses, but holds housing rents Q_k, wages, migration, and Debt² curvature fixed across ministries (zero cross-lane wedges)." },
    lens4: { tag: "Lens 4: 2.5% Full GE", short: "2.5% Real Full GE IGWelfare", isSilo: false,
      desc: "<strong>Lens 4 (Canonical IGWelfare General Equilibrium):</strong> Couples all 4 portfolio lanes over 2023–2065 at 2.5% real, capturing Kaiako rent pass-through, Cunha-Heckman skill gates, Gumbel youth migration, and convex Debt²/PAYE² closure." },
    lens5: { tag: "Lens 5: Treasury SRTP GE", short: "2.0%/1.5% NZ Treasury SRTP (Full GE)", isSilo: false,
      desc: "<strong>Lens 5 (Official NZ Treasury Non-Commercial SRTP, Full GE):</strong> Applies the Treasury's 2.0% real rate (Years 1–30) and 1.5% real rate (Years 31+) to the exact same GE flows—valuing the 16-shock sinkhole at -NZ$339.74B." },
    lens6: { tag: "Lens 6: ACC Actuarial Fiscal", short: "ACC Actuarial Crown Fiscal (2% Real, 30% Haircut)", isSilo: false,
      desc: "<strong>Lens 6 (ACC / Treasury Circular 2024/15 Actuarial Crown Fiscal Valuation):</strong> Books realized cash plus the rolling H = 25-year forward Crown fiscal continuation value (direct remediation savings + endogenous tax shift at 2.0% real, net of 30% causal attribution haircut) at the selected Parliamentary Audit horizon." },
    lens7: { tag: "Lens 7: ACC WideGDP Prize", short: "ACC Economy-Wide GDP Prize (2% Real, 30% Haircut)", isSilo: false,
      desc: "<strong>Lens 7 (ACC / Treasury Circular 2024/15 Economy-Wide GDP Continuation Valuation):</strong> Books realized output/welfare gains plus the rolling H = 25-year forward WideGDP continuation prize (at 2.0% real, net of 30% causal attribution haircut) at the selected Parliamentary Audit horizon." },
    lens8: { tag: "Lens 8: UN SDG & BODE³", short: "UN SDG & BODE³ Lifetable PV (2.5% Real, K=16)", isSilo: false,
      desc: "<strong>Lens 8 (UN SDG &amp; BODE³ Layer-1 Cohort Lifetable Ledger, Doc 2C §8.7):</strong> Projects the 32 statutory commitments through the full-rank 16×32 Lancaster incidence matrix and negative-definite Stieltjes Topkis M-matrix onto cohort-lagged BODE³ prevalent + proximity-to-death Crown health/ACC savings (2.5% real PV), adult life-expectancy shift \(\\Delta e_{20}\), and Drèze–Stern Tikhonov/Coalition blind spots." }
  };

  function stateToUVec(stArr) {
    return IGW_ENGINE.stateToUVec(stArr);
  }

  function lensSeriesFromLedger(L, lensKey) {
    return IGW_ENGINE.lensSeriesFromLedger(L, lensKey);
  }

  function lensValueFromLedger(L, lensKey, idxOverride) {
    return IGW_ENGINE.lensValueFromLedger(L, lensKey, (idxOverride !== undefined) ? idxOverride : activeAuditIdx);
  }

  function evalLensTrajectory(idx0List, stArr, lensKey, forceGE) {
    return IGW_ENGINE.evalLensTrajectory(idx0List, stArr, lensKey, forceGE, activeProfile, activeHarvYrs, activePersistMode);
  }

  function evalSubset(idx0List, stArr, lensKey, forceGE) {
    return IGW_ENGINE.evalSubset(idx0List, stArr, lensKey, forceGE, activeProfile, activeHarvYrs, activePersistMode, activeAuditIdx);
  }

  const C2P = IGW_ENGINE.CODE_TO_POS;
  const { ANN_POS, UNA_POS, F16_POS, C26_POS, DOM_POS, RET_POS, CUTS_POS, SS1_POS, SS2_POS } = IGW_ENGINE.PRESET_POS;
  function codesToPos(codeNums) {
    return IGW_ENGINE.codesToPos(codeNums);
  }

  function hasExplicitHistoricalToken(exprRaw) {
    const s = String(exprRaw || "").trim().toLowerCase();
    if (!s) return false;
    if (/\bera_[a-z0-9_]+\b/.test(s)) return true;
    if (/(?:^|[\s,;+|&()-])(?:[kea]0?[1-9]\d*|c[1-9]\d{2})(?=$|[\s,;+|&).-])/.test(s)) return true;
    return false;
  }

  function applyExpressionString(exprRaw) {
    const parsedProbe = IGW_ENGINE.parsePolicyExpression(exprRaw, itemState, activeHarvYrs, activePersistMode);
    const activatesHistRows = !parsedProbe.onlyScheduleChanged &&
      parsedProbe.itemState.some((s, i) => CAT[i].codeNum >= 100 && Math.abs(s) > 1e-9);
    const isHistExpr = hasExplicitHistoricalToken(exprRaw) || activatesHistRows;
    let switchedFromPage1 = false;

    if (activePage === 1 && isHistExpr) {
      switchedFromPage1 = true;
      switchToPage(2, true);
    }

    const cleanTok = String(exprRaw || "").trim().toLowerCase();
    if (activePage === 2 && /^[a-z0-9_]+$/.test(cleanTok) && IGW_ENGINE.resolveEraPresetMeta) {
      const eraMeta = IGW_ENGINE.resolveEraPresetMeta(cleanTok);
      if (eraMeta && eraMeta.eraId) {
        setReferenceEraMode(eraMeta.eraId);
        return;
      }
    }

    if (switchedFromPage1 && activeReferenceEra) {
      activeReferenceEra = "";
      activeMidEraShockMode = "pre";
      eraRefUVec = new Array(CAT.length).fill(0.0);
      document.querySelectorAll(".era-ref-btn").forEach(b => b.classList.toggle("active", (b.dataset.era || "") === ""));
      syncEraLtfmSelection(false);
      buildSidebar();
    }

    const parsed = switchedFromPage1
      ? IGW_ENGINE.parsePolicyExpression(exprRaw, itemState, activeHarvYrs, activePersistMode)
      : parsedProbe;
    activeHarvYrs = parsed.harvYrs;
    activePersistMode = parsed.persistMode;
    if (parsed.onlyScheduleChanged) {
      document.querySelectorAll(".harv-sched-btn").forEach(b => b.classList.toggle("active", parseInt(b.dataset.yrs, 10) === activeHarvYrs));
      document.querySelectorAll(".persist-mode-btn").forEach(b => b.classList.toggle("active", b.dataset.pmode === activePersistMode));
      return;
    }
    itemState = (activePage === 1)
      ? parsed.itemState.map((s, i) => (CAT[i].codeNum >= 100 ? 0 : s))
      : parsed.itemState;
    if (activePage === 2) {
      document.querySelectorAll(".era-env-btn").forEach(b => b.classList.remove("active"));
    }
  }

  function stateToCanonicalExpr(stArr) {
    return IGW_ENGINE.stateToCanonicalExpr(stArr);
  }

  // Build Sidebar UI Grouped by Portfolio Lanes 1..4
  function buildSidebar() {
    const container = document.getElementById("lanesSidebarContainer");
    container.innerHTML = "";
    const showEraUi = (activePage === 2 && Boolean(activeReferenceEra));
    [1, 2, 3, 4].forEach(laneId => {
      const members = CAT.filter(c => c.lane === laneId && isRowVisibleOnPage(c));
      const grp = document.createElement("div");
      grp.className = "lane-group" + (collapsedLanes.has(laneId) ? " collapsed" : "");
      grp.id = `laneGrp_${laneId}`;
      grp.innerHTML = `
        <div class="lane-hdr">
          <span class="lane-hdr-title lane-collapse-btn" data-lane="${laneId}" title="Click to minimize or expand ${LANE_META[laneId].full}">
            <span class="lane-chev">&#9662;</span>
            <span>${LANE_META[laneId].full}</span>
            <span class="lane-cnt-pill" id="laneCnt_${laneId}">0/${members.length}</span>
          </span>
          <span style="display:flex; gap:4px;">
            ${showEraUi ? `<button type="button" class="lane-era-restore" data-lane="${laneId}" title="Restore commitments in this lane to the active Reference Era enacted settings" style="padding:2px 5px;font-size:10px;">&#9679; Era</button>` : ""}
            <button type="button" class="lane-bulk" data-lane="${laneId}" data-s="-1" title="Set all non-pillar commitments in this lane to Shock (-)" style="padding:2px 5px;font-size:10px;">Shocks</button>
            <button type="button" class="lane-bulk" data-lane="${laneId}" data-s="0"  title="Turn all commitments in this lane Off (u = 0)" style="padding:2px 5px;font-size:10px;">Off</button>
            <button type="button" class="lane-bulk" data-lane="${laneId}" data-s="1"  title="Activate all +Reforms & SS1/SS2 Pillars in this lane" style="padding:2px 5px;font-size:10px;">All +On</button>
          </span>
        </div>
      `;
      members.forEach(c => {
        const i0 = c.pos;
        const row = document.createElement("div");
        row.className = "c-row";
        row.id = `crow_${i0}`;
        const stepTargetsForBuild = showEraUi ? IGW_ENGINE.getEraStepperTargets(activeReferenceEra) : null;
        const rowOpts = IGW_ENGINE.getRowPolarityOptions(i0, stepTargetsForBuild, itemState[i0]);
        const btnsHtml = rowOpts.map(opt => {
          const pips = (opt.isPrior ? "&#9664;" : "") + (opt.isEnact ? "&#9679;" : "") + (opt.isNext ? "&#9654;" : "");
          const pipSpan = pips ? `<span class="era-pip">${pips}</span>` : "";
          return `<button type="button" data-v="${opt.sVal}">${pipSpan}${opt.baseLbl}</button>`;
        }).join("");
        const pillHtml = `<div class="tri-pill" id="cpill_${i0}" data-i0="${i0}">${btnsHtml}</div>`;
        row.innerHTML = `
          <div>
            <div class="c-title">${c.code} <span style="font-weight:500;color:var(--muted);">(${c.grp} · ${fmtSignedB(c.claimed, 2).slice(1)})</span><span class="c-era-delta" id="cdelta_${i0}" style="display:none;"></span></div>
            <div class="c-sub" id="csub_${i0}">${c.posOnly ? c.reformLbl : c.shockLbl}</div>
          </div>
          ${pillHtml}
        `;
        grp.appendChild(row);
      });
      container.appendChild(grp);
    });

    if (!sidebarDelegatedBound) {
      sidebarDelegatedBound = true;
      container.addEventListener("click", e => {
        const btn = e.target.closest(".tri-pill button");
        if (!btn || !container.contains(btn)) return;
        const pill = btn.closest(".tri-pill");
        if (!pill) return;
        const i0 = parseInt(pill.dataset.i0, 10);
        const v  = parseFloat(btn.dataset.v);
        if (Number.isNaN(i0) || Number.isNaN(v)) return;
        if (activePage === 1 && CAT[i0].codeNum >= 100) return;
        itemState[i0] = v;
        document.querySelectorAll(".preset-set-btn").forEach(b => b.classList.remove("active"));
        document.querySelectorAll(".era-env-btn").forEach(b => b.classList.remove("active"));
        syncUIAndRender();
      });
    }

    container.querySelectorAll(".lane-collapse-btn").forEach(hdrEl => {
      hdrEl.addEventListener("click", () => {
        const ln = parseInt(hdrEl.dataset.lane, 10);
        if (collapsedLanes.has(ln)) collapsedLanes.delete(ln);
        else collapsedLanes.add(ln);
        const grpEl = document.getElementById(`laneGrp_${ln}`);
        if (grpEl) grpEl.classList.toggle("collapsed", collapsedLanes.has(ln));
      });
    });

    container.querySelectorAll(".lane-bulk").forEach(btn => {
      btn.addEventListener("click", e => {
        const ln = parseInt(e.target.dataset.lane, 10);
        const s  = parseFloat(e.target.dataset.s);
        CAT.forEach((c, i0) => {
          if (c.lane === ln && isRowVisibleOnPage(c)) {
            itemState[i0] = (s < 0 && c.posOnly) ? 0 : s;
          } else if (activePage === 1 && c.codeNum >= 100) {
            itemState[i0] = 0;
          }
        });
        document.querySelectorAll(".preset-set-btn").forEach(b => b.classList.remove("active"));
        document.querySelectorAll(".era-env-btn").forEach(b => b.classList.remove("active"));
        syncUIAndRender();
      });
    });

    container.querySelectorAll(".lane-era-restore").forEach(btn => {
      btn.addEventListener("click", e => {
        if (!activeReferenceEra) return;
        const ln = parseInt(e.currentTarget.dataset.lane, 10);
        CAT.forEach((c, i0) => {
          if (c.lane === ln) itemState[i0] = IGW_ENGINE.uDialToState(eraRefUVec[i0], i0);
        });
        document.querySelectorAll(".preset-set-btn").forEach(b => b.classList.remove("active"));
        document.querySelectorAll(".era-env-btn").forEach(b => b.classList.remove("active"));
        syncUIAndRender();
      });
    });
  }

  function syncSidebarVisuals() {
    const stepTargets = (activePage === 2 && activeReferenceEra) ? IGW_ENGINE.getEraStepperTargets(activeReferenceEra) : null;
    const hdrBadge = document.getElementById("sidebarModeHdrBadge");
    if (hdrBadge) {
      hdrBadge.textContent = stepTargets
        ? "Shock | Off | +Ref  (◀Prior · ●Era · ▶Next)"
        : "Shock | Off | +Reform";
    }
    const resetEraBtn = document.getElementById("btnEraResetEnacted");
    if (resetEraBtn) {
      resetEraBtn.style.display = stepTargets ? "inline-block" : "none";
    }

    CAT.forEach((c, i0) => {
      const s = itemState[i0];
      const uVal = (Math.abs(s) <= 1e-9) ? 0.0 : ((-s) * c.refDir);
      const row = document.getElementById(`crow_${i0}`);
      const sub = document.getElementById(`csub_${i0}`);
      const pill = document.getElementById(`cpill_${i0}`);
      const dBadge = document.getElementById(`cdelta_${i0}`);
      if (!row || !sub || !pill) return;
      row.className = "c-row" + (s < -1e-9 ? " state-shock" : (s > 1e-9 ? " state-reform" : ""));

      const rowOpts = IGW_ENGINE.getRowPolarityOptions(i0, stepTargets, s);
      let btns = pill.querySelectorAll("button");
      const needRebuild = (btns.length !== rowOpts.length) ||
        Array.from(btns).some((b, bi) => Math.abs(parseFloat(b.dataset.v) - rowOpts[bi].sVal) > 1e-6);
      if (needRebuild) {
        pill.innerHTML = rowOpts.map(opt => {
          const pips = (opt.isPrior ? "&#9664;" : "") + (opt.isEnact ? "&#9679;" : "") + (opt.isNext ? "&#9654;" : "");
          const pipSpan = pips ? `<span class="era-pip">${pips}</span>` : "";
          return `<button type="button" data-v="${opt.sVal}">${pipSpan}${opt.baseLbl}</button>`;
        }).join("");
        btns = pill.querySelectorAll("button");
      }

      rowOpts.forEach((opt, bi) => {
        const b = btns[bi];
        if (!b) return;
        const isSel = Math.abs(s - opt.sVal) < 1e-6;
        let cls = "";
        if (isSel) {
          cls = (opt.sVal < -1e-9) ? "sel-shock" : (opt.sVal > 1e-9 ? "sel-reform" : "sel-off");
        }
        if (opt.isEnact) {
          cls = (cls ? cls + " " : "") + "era-enacted-ring";
        }
        b.className = cls;

        const uStr = (opt.uVal >= 0 ? "+" : "") + opt.uVal.toFixed(1);
        const polDesc = (Math.abs(opt.sVal) < 1e-9)
          ? `Off (u = 0.0)`
          : ((opt.sVal > 0 ? c.reformLbl : c.shockLbl) + ` (u = ${uStr})`);
        const tags = [];
        if (stepTargets) {
          if (opt.isPrior) tags.push(`◀ Prior (${stepTargets.priorLabel})`);
          if (opt.isEnact) tags.push(`● Enacted (${stepTargets.shortLabel})`);
          if (opt.isNext)  tags.push(`▶ Next (${stepTargets.nextChronId.replace(/^era_/, "")})`);
        }
        b.title = tags.length > 0 ? `${polDesc} · ${tags.join(" | ")}` : polDesc;
      });

      if (c.posOnly && !stepTargets) {
        const harvTag = `[SS2 ${2024 + activeHarvYrs} · ${activeHarvYrs}y]`;
        const dynRefLbl = (c.codeNum === 77)
          ? `${harvTag} 50/50 Debt-Sinking (-60 bps) & 1.65x Infra`
          : (c.codeNum === 78 ? `${harvTag} -3.75pp PAYE Cut (18.25%) & Super Age-64 Kuia Care` : c.reformLbl);
        sub.textContent = (s < -1e-9) ? c.shockLbl : dynRefLbl;
      } else if (stepTargets) {
        sub.textContent = (s > 1e-9) ? c.reformLbl : (s < -1e-9 ? c.shockLbl : `Off (0): ${c.reformLbl}`);
      } else {
        sub.textContent = (s > 1e-9) ? c.reformLbl : c.shockLbl;
      }
      sub.title = sub.textContent;
      sub.style.color = (s > 1e-9) ? "var(--pos)" : (s < -1e-9 ? "#991b1b" : "var(--muted)");

      if (dBadge) {
        if (stepTargets) {
          const du = uVal - stepTargets.uEnacted[i0];
          dBadge.style.display = "inline-block";
          dBadge.textContent = (Math.abs(du) > 1e-9)
            ? `u=${uVal >= 0 ? "+" : ""}${uVal.toFixed(1)} (Δ${du >= 0 ? "+" : ""}${du.toFixed(1)})`
            : `u=${uVal >= 0 ? "+" : ""}${uVal.toFixed(1)}`;
          dBadge.style.background = (Math.abs(du) > 1e-9) ? "#dcfce7" : "#f1f5f9";
          dBadge.style.color = (Math.abs(du) > 1e-9) ? "#065f46" : "#475569";
        } else {
          dBadge.style.display = "none";
        }
      }
    });
    [1, 2, 3, 4].forEach(ln => {
      const members = CAT.filter(c => c.lane === ln && isRowVisibleOnPage(c));
      const nActLn  = members.filter(c => Math.abs(itemState[c.pos]) > 1e-9).length;
      const pillEl  = document.getElementById(`laneCnt_${ln}`);
      if (pillEl) {
        pillEl.textContent = `${nActLn}/${members.length}`;
        pillEl.style.background = nActLn > 0 ? "#d1fae5" : "#e2e8f0";
        pillEl.style.color      = nActLn > 0 ? "#065f46" : "#475569";
      }
      const grpEl = document.getElementById(`laneGrp_${ln}`);
      if (grpEl) grpEl.classList.toggle("collapsed", collapsedLanes.has(ln));
    });
  }
  // High-DPI Canvas Setup Helper
  function prepCanvas(cvs, logicalW, logicalH) {
    const dpr = Math.min(2.5, window.devicePixelRatio || 1);
    cvs.width  = Math.round(logicalW * dpr);
    cvs.height = Math.round(logicalH * dpr);
    cvs.style.height = logicalH + "px";
    const ctx = cvs.getContext("2d");
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, logicalW, logicalH);
    ctx.fillStyle = "#ffffff";
    ctx.fillRect(0, 0, logicalW, logicalH);
    return ctx;
  }

  const PRE_RUNUP_IDX_YEARS = [2017, 2018, 2019, 2020, 2021, 2022, 2023];
  const FI_PRE6_DEBT_PCT = [75.4, 72.8, 72.1, 79.8, 78.6, 81.2, 84.5];
  const FI_PRE6_OBEGAL_PCT = [-0.7, -0.9, -0.9, -5.5, -2.8, -0.4, -2.9];
  const SE_PRE6_OFFSETS_PP = [-0.8, -2.4, -4.6, +1.5, -1.2, -0.9, 0.0];
  const SE_PRE6_OBEGAL_PCT = [1.4, 0.8, 0.6, -2.8, 0.0, 1.2, -0.6];

  function getActiveLtfmDisplayCtx(LActOpt) {
    const pSpec = (IGW_ENGINE.PROFILE_SPECS && IGW_ENGINE.PROFILE_SPECS[activeProfile]) || null;
    const jur = (pSpec && pSpec.jur) ? pSpec.jur : "NZ";
    const isNz = (jur === "NZ");
    const vSpec = (isNz && IGW_ENGINE.getLtfmVintageSpec) ? IGW_ENGINE.getLtfmVintageSpec() : null;
    const v2025 = (IGW_ENGINE.LTFM_VINTAGES && IGW_ENGINE.LTFM_VINTAGES.LTFM_2025) || null;
    const isCanon2025 = !isNz || !vSpec || Boolean(vSpec.isCanonical2025);

    let shortLabel = "2025 LTFM";
    let fullLabel = "Table 21 SS0 (2025 NZ Treasury LTFM)";
    let baseShortTag = "SS0";
    let dashedLegendLbl = "Dashed: SS0 (Table 21)";
    let jurName = "New Zealand (Dunedin 1972 Anchor)";
    if (jur === "FI") {
      shortLabel = "FI 2025 LTFM";
      fullLabel = "Finland MoF Long-Term Sustainability Baseline (SS0)";
      baseShortTag = "SS0 (FI)";
      dashedLegendLbl = "Dashed: SS0 (FI Base)";
      jurName = "Finland (FBC 1987 Cohort)";
    } else if (jur === "SE") {
      shortLabel = "SE 2025 LTFM";
      fullLabel = "Sweden Fiscal Framework Sustainability Baseline (SS0)";
      baseShortTag = "SS0 (SE)";
      dashedLegendLbl = "Dashed: SS0 (SE Base)";
      jurName = "Sweden (SCB 1987 Cohort)";
    } else {
      if (activeProfile === "MetroSqueeze_GUiNZ") {
        jurName = "New Zealand (GUiNZ 2009 MetroSqueeze)";
      }
      if (!isCanon2025 && vSpec) {
        shortLabel = vSpec.shortLabel || "LTFM";
        fullLabel = vSpec.label || `${shortLabel} Baseline`;
        baseShortTag = shortLabel;
        dashedLegendLbl = `Dashed: ${shortLabel} Base`;
      }
    }

    const yStart = (isNz && !isCanon2025 && vSpec) ? (Number(vSpec.displayStartYear) || 2023) : 2023;
    const yShift = yStart - 2023;
    const yPreStart = yStart - 6;
    const yEnd = yStart + 42;
    const yZoomEnd = yStart + 22;
    const y60 = yStart + 60;
    const fy1 = String((yStart + 1) % 100).padStart(2, "0");
    const fy4 = String((yStart + 4) % 100).padStart(2, "0");
    const shiftYr = y => (y === null || y === undefined ? y : (y + yShift));

    const d0Now = (LActOpt && LActOpt.debtBase && LActOpt.debtBase.length > 0)
      ? LActOpt.debtBase[0]
      : ((vSpec && isNz) ? vSpec.debtInitPct : (jur === "FI" ? 84.5 : 38.8));
    let pre6DebtPct;
    let pre6ObegalPct;
    let pre6GdpGrowthYr = 0.020;
    if (jur === "FI") {
      const dShift = d0Now - FI_PRE6_DEBT_PCT[6];
      pre6DebtPct = FI_PRE6_DEBT_PCT.map(v => v + dShift);
      pre6ObegalPct = FI_PRE6_OBEGAL_PCT.slice();
      pre6GdpGrowthYr = 0.0125;
    } else if (jur === "SE") {
      pre6DebtPct = SE_PRE6_OFFSETS_PP.map(dv => Math.max(5.0, d0Now + dv));
      pre6ObegalPct = SE_PRE6_OBEGAL_PCT.slice();
      pre6GdpGrowthYr = 0.0185;
    } else {
      const srcV = (!isCanon2025 && vSpec) ? vSpec : v2025;
      if (srcV && Array.isArray(srcV.pre6YrDebtPct) && srcV.pre6YrDebtPct.length === 7) {
        const dShift = d0Now - srcV.pre6YrDebtPct[6];
        pre6DebtPct = srcV.pre6YrDebtPct.map(v => v + dShift);
        pre6GdpGrowthYr = Number(srcV.pre6YrGdpGrowthYr) || 0.024;
      } else {
        pre6DebtPct = [d0Now, d0Now, d0Now, d0Now, d0Now, d0Now, d0Now];
      }
      pre6ObegalPct = (srcV && Array.isArray(srcV.pre6YrObegalPct) && srcV.pre6YrObegalPct.length === 7)
        ? srcV.pre6YrObegalPct.slice()
        : [0, 0, 0, 0, 0, 0, 0];
    }
    const gdp0Now = (LActOpt && LActOpt.gdpBaseB && LActOpt.gdpBaseB.length > 0)
      ? LActOpt.gdpBaseB[0]
      : ((vSpec && isNz) ? vSpec.gdpB0 : 427.0);
    const pre6ObegalB = pre6ObegalPct.map((op, kk) => (op / 100.0) * gdp0Now * Math.pow(1.0 + pre6GdpGrowthYr, kk - 6));

    return {
      jur,
      isNz,
      isCanon2025,
      jurName,
      shortLabel,
      fullLabel,
      baseShortTag,
      dashedLegendLbl,
      yPreStart,
      yStart,
      yShift,
      yEnd,
      yZoomEnd,
      y60,
      fyRange: `FY${fy1}–${fy4}`,
      pre6IdxYears: PRE_RUNUP_IDX_YEARS,
      pre6DebtPct,
      pre6ObegalPct,
      pre6ObegalB,
      pre6GdpGrowthYr,
      shiftYr
    };
  }

  function drawPreEraRunUpBand(ctx, x0, y0, w, h, xOf, yOf, ltfmCtx, preValuesOpt, strokeColOpt, asFlowBarsOpt) {
    const xPre0 = xOf(2017);
    const xOnset = xOf(2023);
    if (xOnset > xPre0 + 1) {
      ctx.save();
      ctx.fillStyle = "rgba(148, 163, 184, 0.13)";
      ctx.fillRect(xPre0 + 0.5, y0 + 1, xOnset - xPre0, h - 2);

      if (Array.isArray(preValuesOpt) && preValuesOpt.length === 7) {
        ctx.save();
        ctx.beginPath();
        ctx.rect(xPre0 + 0.5, y0 + 1, xOnset - xPre0 - 0.5, h - 2);
        ctx.clip();
        const yMapPre = asFlowBarsOpt
          ? (pct => y0 + (0.5 - Math.max(-9.6, Math.min(9.6, pct)) / 20.0) * h)
          : yOf;
        if (asFlowBarsOpt) {
          const bwPre = (w / 49.0) * 0.52;
          const yZ = yMapPre(0);
          PRE_RUNUP_IDX_YEARS.forEach((yrIdx, k) => {
            const v = preValuesOpt[k];
            const py = yMapPre(v);
            ctx.fillStyle = v >= 0 ? "rgba(15, 112, 92, 0.28)" : "rgba(180, 83, 9, 0.28)";
            ctx.fillRect(xOf(yrIdx) - bwPre / 2, Math.min(py, yZ), bwPre, Math.max(1, Math.abs(py - yZ)));
          });
        }
        ctx.strokeStyle = strokeColOpt || "#475569";
        ctx.lineWidth = asFlowBarsOpt ? 1.65 : 2.0;
        ctx.beginPath();
        PRE_RUNUP_IDX_YEARS.forEach((yrIdx, k) => {
          const px = xOf(yrIdx), py = yMapPre(preValuesOpt[k]);
          if (k === 0) ctx.moveTo(px, py);
          else ctx.lineTo(px, py);
        });
        ctx.stroke();
        ctx.restore();
      }

      ctx.strokeStyle = "#64748b";
      ctx.lineWidth = 1.15;
      ctx.setLineDash([3, 2.5]);
      ctx.beginPath();
      ctx.moveTo(xOnset, y0 + 1);
      ctx.lineTo(xOnset, y0 + h - 1);
      ctx.stroke();
      ctx.setLineDash([]);

      ctx.fillStyle = "#475569";
      ctx.font = "bold 8.5px sans-serif";
      ctx.textAlign = "center";
      const endObPct = (asFlowBarsOpt && Array.isArray(preValuesOpt)) ? preValuesOpt[6] : 0;
      const preLbl = asFlowBarsOpt ? `Hist: ${endObPct >= 0 ? "+" : ""}${endObPct.toFixed(1)}% GDP` : "6y Run-Up";
      ctx.fillText(preLbl, (xPre0 + xOnset) * 0.5, y0 + h - 6);
      ctx.restore();
    }
  }

  function drawPreEraObegalMiniPanel(ctx, x0, y0, wPre, h, ltfmCtx) {
    const vals = ltfmCtx.pre6ObegalPct;
    const yLim = Math.max(4.0, Math.max(...vals.map(Math.abs)) * 1.26);
    const xPreOf = yrIdx => x0 + 10 + ((yrIdx - 2017) / 6.0) * (wPre - 20);
    const yPreOf = pct => y0 + (0.5 - pct / (2.0 * yLim)) * h;
    const yZ = yPreOf(0);

    ctx.save();
    ctx.fillStyle = "#f8fafc";
    ctx.fillRect(x0, y0, wPre, h);
    ctx.strokeStyle = "#cbd5e1";
    ctx.lineWidth = 1;
    ctx.strokeRect(x0, y0, wPre, h);

    ctx.strokeStyle = "#475569";
    ctx.lineWidth = 1.05;
    ctx.beginPath();
    ctx.moveTo(x0, yZ);
    ctx.lineTo(x0 + wPre, yZ);
    ctx.stroke();

    const bw = ((wPre - 20) / 7.0) * 0.58;
    PRE_RUNUP_IDX_YEARS.forEach((yrIdx, k) => {
      const v = vals[k];
      const py = yPreOf(v);
      ctx.fillStyle = v >= 0 ? "rgba(71, 85, 105, 0.36)" : "rgba(185, 28, 28, 0.34)";
      ctx.fillRect(xPreOf(yrIdx) - bw / 2, Math.min(py, yZ), bw, Math.max(1, Math.abs(py - yZ)));
    });

    ctx.strokeStyle = "#334155";
    ctx.lineWidth = 1.85;
    ctx.beginPath();
    PRE_RUNUP_IDX_YEARS.forEach((yrIdx, k) => {
      const px = xPreOf(yrIdx), py = yPreOf(vals[k]);
      if (k === 0) ctx.moveTo(px, py);
      else ctx.lineTo(px, py);
    });
    ctx.stroke();

    const endV = vals[6];
    ctx.fillStyle = endV >= 0 ? "#334155" : "#991b1b";
    ctx.beginPath();
    ctx.arc(xPreOf(2023), yPreOf(endV), 3.4, 0, Math.PI * 2);
    ctx.fill();

    ctx.fillStyle = "#475569";
    ctx.font = "bold 8.7px sans-serif";
    ctx.textAlign = "left";
    ctx.fillText("Total (% GDP)", x0 + 5, y0 + 12);
    ctx.textAlign = "center";
    ctx.fillText(`${ltfmCtx.yStart}: ${endV >= 0 ? "+" : ""}${endV.toFixed(1)}%`, x0 + wPre * 0.5, y0 + h - 6);

    ctx.fillStyle = "#0f293a";
    ctx.font = "bold 10.6px sans-serif";
    ctx.fillText("Pre-Onset OBEGAL", x0 + wPre * 0.5, y0 - 10);

    ctx.fillStyle = "#64748b";
    ctx.font = "9.8px sans-serif";
    ctx.textAlign = "right";
    [-yLim * 0.8, 0, yLim * 0.8].forEach(v => {
      ctx.fillText((v > 0 ? "+" : (v < 0 ? "-" : "")) + Math.abs(v).toFixed(1) + "%", x0 - 4, yPreOf(v) + 3.5);
    });

    ctx.font = "10px sans-serif";
    ctx.textAlign = "left";
    ctx.fillText(String(ltfmCtx.yPreStart), x0 + 2, y0 + h + 15);
    ctx.textAlign = "right";
    ctx.fillText(String(ltfmCtx.yStart), x0 + wPre - 1, y0 + h + 15);
    ctx.restore();
  }

  function fmtSignedB(v, dec) {
    const d = (dec === undefined) ? 2 : dec;
    const sym = (IGW_ENGINE.PROFILE_SPECS && IGW_ENGINE.PROFILE_SPECS[activeProfile]) ? IGW_ENGINE.PROFILE_SPECS[activeProfile].currSym : "NZ$";
    return (v >= 0 ? "+" + sym : "-" + sym) + Math.abs(v).toFixed(d) + "B";
  }

  function fmtMult(v) {
    return (v >= 0 ? "+$" : "-$") + Math.abs(v).toFixed(2) + "/$1";
  }

  // ==========================================================================
  // VIEW A: SHOCK/REFORM MULTIPLIERS & LOGICAL GROUPINGS
  // ==========================================================================
  function renderMultipliersView(activeIdx0) {
    const cvs = document.getElementById("mainVizCanvas");
    if (activeIdx0.length === 0) {
      const ctx = prepCanvas(cvs, 1020, 320);
      ctx.fillStyle = "#64748b"; ctx.font = "bold 15px sans-serif"; ctx.textAlign = "center";
      ctx.fillText("No commitments active — toggle any commitment in the left sidebar or select a preset bundle above.", 510, 160);
      return;
    }

    const vaIdx = (activeLens === "lens1") ? 4 : activeAuditIdx;
    const vaYr  = YEARS[vaIdx];
    const flowAtIdx = (resObj) => (resObj && resObj.ledger && resObj.ledger.welfareFlowB) ? resObj.ledger.welfareFlowB[vaIdx] : 0.0;
    const obegAtIdx = (resObj) => (resObj && resObj.ledger && resObj.ledger.obegalCurrB)  ? resObj.ledger.obegalCurrB[vaIdx]  : 0.0;

    // 1. Evaluate each individual active item under activeLens
    const rows = activeIdx0.map(i0 => {
      const c = CAT[i0];
      const s = itemState[i0];
      const r = evalSubset((CAT[i0].code === 78 && IGW_ENGINE.CODE_TO_POS[77] !== undefined && itemState[IGW_ENGINE.CODE_TO_POS[77]] === +1) ? [IGW_ENGINE.CODE_TO_POS[77], i0] : [i0], itemState, activeLens, false);
      const clm4 = (s === +1 && c.claimedPos !== undefined) ? c.claimedPos : c.claimed;
      const effSc = (activeLens === "lens1") ? clm4 : r.pvScale;
      const lbl = `${c.code} (${s === +1 ? (c.posOnly ? (c.codeNum <= 76 ? "+SS1" : "+SS2") : "+Reform") : "Shock"}): ${s === +1 ? c.reformLbl : c.shockLbl}`;
      return { label: lbl, claimed: effSc, claim4: clm4, annWf: flowAtIdx(r), annOb: obegAtIdx(r), ob4: r.obegal4, val: r.val, mult: r.val / Math.max(0.05, effSc), isGroup: false, state: s, cat: c.cat };
    });

    // 2. Build Logical Sub-Groupings + Combined Set
    const isFull2026Shk = (activeIdx0.length === C26_POS.length && C26_POS.every(p => itemState[p] === -1));
    const isFull2026Ref = (activeIdx0.length === C26_POS.length && C26_POS.every(p => itemState[p] === +1));
    const grpRows = [];

    if (isFull2026Shk || isFull2026Ref) {
      const pfx = isFull2026Ref ? "+ROAD NOT TAKEN" : "COMBINED";
      [
        { lbl: `${pfx}: Announced Manifesto C01–C11 (GE)`, idxs: ANN_POS },
        { lbl: `${pfx}: Unannounced & Urgency C21–C29 (GE)`, idxs: UNA_POS },
        { lbl: `${pfx}: Full 2026 Coalition Vector (GE)`, idxs: C26_POS }
      ].forEach(g => {
        const rg = evalSubset(g.idxs, itemState, activeLens, false);
        const gSc = (activeLens === "lens1") ? rg.claimed : rg.pvScale;
        grpRows.push({ label: g.lbl, claimed: gSc, claim4: rg.claimed, annWf: flowAtIdx(rg), annOb: obegAtIdx(rg), ob4: rg.obegal4, val: rg.val, mult: rg.val / Math.max(0.05, gSc), isGroup: true, state: 0, cat: 4 });
      });
    } else if (activeIdx0.length >= 2) {
      [1, 2, 3, 4].forEach(ln => {
        const sub = activeIdx0.filter(i0 => CAT[i0].lane === ln);
        if (sub.length >= 2 && sub.length < activeIdx0.length) {
          const rg = evalSubset(sub, itemState, activeLens, false);
          const codes = sub.length <= 4 ? sub.map(i0 => CAT[i0].code).join("+") : `${sub.length} items`;
          const gSc = (activeLens === "lens1") ? rg.claimed : rg.pvScale;
          grpRows.push({ label: `GROUP: ${LANE_META[ln].short} (${codes})`, claimed: gSc, claim4: rg.claimed, annWf: flowAtIdx(rg), annOb: obegAtIdx(rg), ob4: rg.obegal4, val: rg.val, mult: rg.val / Math.max(0.05, gSc), isGroup: true, state: 0, cat: 4 });
        }
      });
      const rAll = evalSubset(activeIdx0, itemState, activeLens, false);
      const sDesc = activeIdx0.length <= 5 ? activeIdx0.map(i0 => (itemState[i0] === 1 ? "+" : "") + CAT[i0].code).join(", ") : `${activeIdx0.length} Active Commitments`;
      const aSc = (activeLens === "lens1") ? rAll.claimed : rAll.pvScale;
      grpRows.push({ label: `COMBINED SET: ${sDesc}`, claimed: aSc, claim4: rAll.claimed, annWf: flowAtIdx(rAll), annOb: obegAtIdx(rAll), ob4: rAll.obegal4, val: rAll.val, mult: rAll.val / Math.max(0.05, aSc), isGroup: true, state: 0, cat: 4 });
    }

    const allRows = rows.concat(grpRows);
    const nB = allRows.length;
    const H = Math.max(420, 115 + nB * 29);
    const W = 1020;
    const ctx = prepCanvas(cvs, W, H);

    const padT = 54, padB = 42;
    const xL1 = 278, xR1 = 620;
    const xL2 = 665, xR2 = 995;
    const plotH = H - padT - padB;
    const rowStep = plotH / nB;
    const barH = Math.min(20, rowStep * 0.72);

    // Titles (SNA / CBAx stock-flow separation: annual flows vs discounted welfare-flow PV)
    ctx.fillStyle = "#0f293a"; ctx.font = "bold 12.6px sans-serif"; ctx.textAlign = "center";
    ctx.fillText(activeLens === "lens1" ? "A. 4-Yr Cash per $1 of 4-Yr Scale" : "A. Matched-Horizon Outcome per $1 of Program Outlay", (xL1 + xR1) / 2, 22);
    ctx.fillText(activeLens === "lens1" ? "B. 4-Yr OBEGALx Cash Impact (B)" : `B. Discounted Welfare-Flow PV (${LENS_INFO[activeLens].tag})`, (xL2 + xR2) / 2, 22);

    // Panel A range
    const mVals = allRows.map(r => r.mult);
    const mMin = Math.min(-2.0, Math.min(...mVals) * 1.32);
    const mMax = Math.max(+2.0, Math.max(...mVals) * 1.32);
    const xMap1 = v => xL1 + ((v - mMin) / (mMax - mMin)) * (xR1 - xL1);

    // Panel B range
    const vVals = allRows.map(r => r.val);
    const cVals = allRows.map(r => r.claimed);
    const bMin = Math.min(-10.0, Math.min(...vVals, 0) * 1.34);
    const bMax = Math.max(+10.0, Math.max(...vVals, ...cVals) * 1.34);
    const xMap2 = v => xL2 + ((v - bMin) / (bMax - bMin)) * (xR2 - xL2);

    // Borders & Grids
    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1;
    ctx.strokeRect(xL1, padT, xR1 - xL1, plotH);
    ctx.strokeRect(xL2, padT, xR2 - xL2, plotH);

    // Zero lines
    [ [xMap1(0), xL1, xR1], [xMap2(0), xL2, xR2] ].forEach(([zx, xl, xr]) => {
      if (zx >= xl && zx <= xr) {
        ctx.strokeStyle = "#1e293b"; ctx.lineWidth = 1.2;
        ctx.beginPath(); ctx.moveTo(zx, padT); ctx.lineTo(zx, padT + plotH); ctx.stroke();
      }
    });

    // Separator above groups
    if (grpRows.length > 0) {
      const ySep = padT + rows.length * rowStep;
      ctx.strokeStyle = "#334155"; ctx.lineWidth = 1.4; ctx.setLineDash([3, 3]);
      ctx.beginPath(); ctx.moveTo(12, ySep); ctx.lineTo(xR2, ySep); ctx.stroke();
      ctx.setLineDash([]);
    }

    function barColor(r) {
      if (r.isGroup) return "#3d1f5c";
      if (r.val >= 0) return "#0f705c";
      if (r.cat === 2) return "#d97706";
      if (r.cat === 3) return "#2b6cb0";
      return "#b91c1c";
    }

    allRows.forEach((r, idx) => {
      const yc = padT + (idx + 0.5) * rowStep;
      const col = barColor(r);

      // Y-axis label on left
      ctx.fillStyle = r.isGroup ? "#3d1f5c" : "#16202a";
      ctx.font = (r.isGroup ? "bold " : "600 ") + "11px sans-serif";
      ctx.textAlign = "right";
      const cleanLbl = r.label.length > 41 ? r.label.slice(0, 40) + "…" : r.label;
      ctx.fillText(cleanLbl, xL1 - 7, yc + 3.5);

      // Panel A bar
      const z1 = xMap1(0), x1 = xMap1(r.mult);
      ctx.fillStyle = col;
      ctx.fillRect(Math.min(z1, x1), yc - barH / 2, Math.max(1.5, Math.abs(x1 - z1)), barH);
      ctx.font = "bold 10.2px sans-serif";
      if (r.mult >= 0) {
        ctx.textAlign = "left"; ctx.fillText(fmtMult(r.mult), x1 + 4, yc + 3.5);
      } else {
        ctx.textAlign = "right"; ctx.fillText(fmtMult(r.mult), x1 - 4, yc + 3.5);
      }

      // Panel B bars: light slate outline for 4-Yr Scale, solid bar for Active Lens Valuation
      const z2 = xMap2(0), xVal = xMap2(r.val);
      ctx.fillStyle = col;
      ctx.fillRect(Math.min(z2, xVal), yc - barH / 2, Math.max(1.5, Math.abs(xVal - z2)), barH);
      ctx.font = "bold 10.2px sans-serif";
      if (r.val >= 0) {
        ctx.textAlign = "left"; ctx.fillText(`+${r.val.toFixed(1)}B`, xVal + 4, yc + 3.5);
      } else {
        ctx.textAlign = "right"; ctx.fillText(`${r.val.toFixed(1)}B`, xVal - 4, yc + 3.5);
      }
    });

    // Axis footers
    ctx.fillStyle = "#334155"; ctx.font = "bold 11.2px sans-serif"; ctx.textAlign = "center";
    ctx.fillText(activeLens === "lens1" ? `4-Yr Cash per $1 of 4-Yr Scale` : `Outcome per $1 of Matched PV Outlay (${LENS_INFO[activeLens].short})`, (xL1 + xR1) / 2, H - 12);
    ctx.fillText(`Discounted Welfare-Flow Present Value (${LENS_INFO[activeLens].short})`, (xL2 + xR2) / 2, H - 12);

    // Populate Table & CSV with Annual Flows ($B/yr) alongside 4-Yr Budget Scale & Discounted Flow-PV
    const thead = document.getElementById("ledgerThead");
    const tbody = document.getElementById("ledgerTbody");
    const scHdr = (activeLens === "lens1") ? "4-Yr Budget Scale" : "4-Yr Scale (Matched PV)";
    thead.innerHTML = `<tr>
      <th>Commitment or Logical Group</th>
      <th>Direction</th>
      <th>${scHdr}</th>
      <th>@ ${vaYr} Welfare Flow (/yr)</th>
      <th>@ ${vaYr} OBEGAL Cash (/yr)</th>
      <th>Discounted Flow-PV (${LENS_INFO[activeLens].tag})</th>
      <th>Outcome per $1</th>
    </tr>`;
    const csvRows = [`Item,Direction,Scale_4Yr_Cash_B,Scale_Matched_PV_B,Annual_Welfare_Flow_${vaYr}_Byr,Annual_OBEGAL_Cash_${vaYr}_Byr,Discounted_FlowPV_${activeLens}_B,Matched_Horizon_Ratio`];
    tbody.innerHTML = allRows.map(r => {
      const dirStr = r.isGroup ? "Bundle / Group" : (r.state === +1 ? "+Reform" : "2024 Shock");
      const cls   = r.val >= 0 ? "pos-txt" : "neg-txt";
      const wfCls = r.annWf >= 0 ? "pos-txt" : "neg-txt";
      const obCls = r.annOb >= 0 ? "pos-txt" : "neg-txt";
      const scCell = (activeLens === "lens1") ? `${r.claim4.toFixed(2)}B` : `${r.claim4.toFixed(2)}B <span style="color:#64748b;font-size:10.5px;">(${r.claimed.toFixed(1)}B PV)</span>`;
      csvRows.push(`"${r.label}",${dirStr},${r.claim4.toFixed(2)},${r.claimed.toFixed(2)},${r.annWf.toFixed(3)},${r.annOb.toFixed(3)},${r.val.toFixed(2)},${r.mult.toFixed(2)}`);
      return `<tr ${r.isGroup ? 'style="background:#f8fafc;font-weight:700;"' : ""}>
        <td>${r.label}</td>
        <td>${dirStr}</td>
        <td>${scCell}</td>
        <td class="${wfCls}"><strong>${fmtSignedB(r.annWf)}/yr</strong></td>
        <td class="${obCls}">${fmtSignedB(r.annOb)}/yr</td>
        <td class="${cls}">${fmtSignedB(r.val)}</td>
        <td class="${cls}">${fmtMult(r.mult)}</td>
      </tr>`;
    }).join("");
    lastExportCSV = csvRows.join("\n");
    lastExportName = `Table_PolicyMirage_Multipliers_${activeLens}.csv`;
  }

  // ==========================================================================
  // VIEW B: DYNAMIC LOGICAL WEDGES BRIDGE & ACTIVE-LANE 2^m SHAPLEY
  // ==========================================================================
  function compactLaneCodes(posList, stArr) {
    const groups = [];
    posList.forEach(i0 => {
      const cn = CAT[i0].codeNum, s = stArr[i0];
      const prev = groups[groups.length - 1];
      if (prev && prev.s === s && cn === prev.b + 1) prev.b = cn;
      else groups.push({ a: cn, b: cn, s });
    });
    return groups.map(g => {
      const pfx = g.s === 1 ? "+" : "";
      const ca = pfx + "C" + String(g.a).padStart(2, "0");
      if (g.a === g.b) return ca;
      const cb = String(g.b).padStart(2, "0");
      return g.b === g.a + 1 ? `${ca},${pfx}C${cb}` : `${ca}..${cb}`;
    });
  }

  function renderWedgesView(activeIdx0) {
    const cvs = document.getElementById("mainVizCanvas");
    if (activeIdx0.length === 0) {
      renderMultipliersView(activeIdx0);
      return;
    }

    // Active portfolio lanes
    const actLanes = [1, 2, 3, 4].filter(ln => activeIdx0.some(i0 => CAT[i0].lane === ln));
    const mL = actLanes.length;
    const laneMembers = {};
    const siloM = [], valM = [], cntM = [];

    actLanes.forEach(ln => {
      const sub = activeIdx0.filter(i0 => CAT[i0].lane === ln);
      laneMembers[ln] = sub;
      cntM.push(sub.length);
      let sSum = 0.0;
      sub.forEach(i0 => { sSum += evalSubset((CAT[i0].code === 78 && IGW_ENGINE.CODE_TO_POS[77] !== undefined && itemState[IGW_ENGINE.CODE_TO_POS[77]] === +1) ? [IGW_ENGINE.CODE_TO_POS[77], i0] : [i0], itemState, activeLens, false).val; });
      siloM.push(sSum);
      valM.push(evalSubset(sub, itemState, activeLens, false).val);
    });

    const totSilo = siloM.reduce((a, b) => a + b, 0.0);
    const wfSteps = [];
    actLanes.forEach((ln, r) => {
      const rhs = LANE_META[ln].short.split(": ")[1];
      wfSteps.push({ name: `Silo L${ln}: ${rhs}`, lines: [`Silo L${ln}:`, rhs], val: siloM[r], isTot: false, kind: "silo" });
    });
    wfSteps.push({ name: "SILO SUM", lines: ["SILO SUM"], val: totSilo, isTot: true, kind: "sub" });

    const wIntra = valM.reduce((acc, v, r) => acc + (v - siloM[r]), 0.0);
    if (cntM.some(c => c >= 2)) {
      wfSteps.push({ name: "Wedge 1: Intra-Lane", lines: ["Wedge 1:", "Intra-Lane"], val: wIntra, isTot: false, kind: "intra" });
    }

    let cumIdx = laneMembers[actLanes[0]].slice();
    let valCum = valM[0];
    for (let r = 1; r < mL; r++) {
      const lnNext = actLanes[r];
      const nextIdx = cumIdx.concat(laneMembers[lnNext]);
      const valNext = evalSubset(nextIdx, itemState, activeLens, false).val;
      const wCross  = valNext - valCum - valM[r];
      const prevStr = actLanes.slice(0, r).map(x => "L" + x).join("+");
      wfSteps.push({ name: `Wedge: (${prevStr})×L${lnNext}`, lines: ["Wedge:", `(${prevStr})×L${lnNext}`], val: wCross, isTot: false, kind: "cross" });
      cumIdx = nextIdx;
      valCum = valNext;
    }
    wfSteps.push({ name: "FULL BUNDLE", lines: ["FULL BUNDLE"], val: valCum, isTot: true, kind: "tot" });

    // Exact 2^mL Shapley over active lanes
    const nMasks = (1 << mL);
    const vMask = new Array(nMasks).fill(0.0);
    for (let mask = 1; mask < nMasks; mask++) {
      let sub = [];
      for (let r = 0; r < mL; r++) {
        if ((mask >> r) & 1) sub = sub.concat(laneMembers[actLanes[r]]);
      }
      vMask[mask] = evalSubset(sub, itemState, activeLens, false).val;
    }
    const fact = [1, 1, 2, 6, 24];
    const shapM = new Array(mL).fill(0.0);
    for (let r = 0; r < mL; r++) {
      for (let mask = 0; mask < nMasks; mask++) {
        if (((mask >> r) & 1) === 0) {
          let sSz = 0;
          for (let b = 0; b < mL; b++) if ((mask >> b) & 1) sSz++;
          const wt = (fact[sSz] * fact[mL - sSz - 1]) / fact[mL];
          shapM[r] += wt * (vMask[mask | (1 << r)] - vMask[mask]);
        }
      }
    }

    // Expanded chart widths now that Lane labels break cleanly on the colon!
    const W = 1020, H = 540;
    const ctx = prepCanvas(cvs, W, H);
    const padT = 50, padB = 78;
    const p1L = 56, p1R = 566, p2L = 686, p2R = 1004;
    const plotH = H - padT - padB;

    ctx.fillStyle = "#0f293a"; ctx.font = "bold 13px sans-serif"; ctx.textAlign = "center";
    ctx.fillText(`A. Logical Additionality Waterfall (${wfSteps.length} Steps)`, (p1L + p1R) / 2, 24);
    ctx.fillText(`B. Order-Invariant Shapley Attribution (${mL} Active Lane${mL > 1 ? "s" : ""})`, (p2L + p2R) / 2, 24);

    // Waterfall coordinates
    let run = 0.0;
    const y0 = [], y1 = [];
    wfSteps.forEach(st => {
      if (st.isTot) { y0.push(0.0); y1.push(st.val); run = st.val; }
      else { y0.push(run); y1.push(run + st.val); run += st.val; }
    });
    const allY = y0.concat(y1, [0]);
    const yMin = Math.min(-5.0, Math.min(...allY) * 1.22);
    const yMax = Math.max(+5.0, Math.max(...allY) * 1.22);
    const yOf1 = v => padT + (1.0 - (v - yMin) / (yMax - yMin)) * plotH;

    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1;
    ctx.strokeRect(p1L, padT, p1R - p1L, plotH);
    const zY1 = yOf1(0);
    ctx.strokeStyle = "#1e293b"; ctx.lineWidth = 1.2;
    ctx.beginPath(); ctx.moveTo(p1L, zY1); ctx.lineTo(p1R, zY1); ctx.stroke();

    // Y-axis ticks on Waterfall
    ctx.fillStyle = "#64748b"; ctx.font = "10px sans-serif"; ctx.textAlign = "right";
    for (let s = 0; s <= 4; s++) {
      const vv = yMin + (s / 4.0) * (yMax - yMin);
      ctx.fillText((vv >= 0 ? "+" : "") + vv.toFixed(0) + "B", p1L - 5, yOf1(vv) + 3.5);
    }

    const stepW = (p1R - p1L) / wfSteps.length;
    const bw = Math.min(38, stepW * 0.66);
    wfSteps.forEach((st, i) => {
      const xc = p1L + (i + 0.5) * stepW;
      const py0 = yOf1(y0[i]), py1 = yOf1(y1[i]);
      let col = "#576b82";
      if (st.kind === "sub") col = "#2b3e50";
      else if (st.kind === "tot") col = "#3d1f5c";
      else if (st.kind === "intra") col = st.val >= 0 ? "#10b981" : "#d97706";
      else if (st.kind === "cross") col = st.val >= 0 ? "#0f705c" : "#b91c1c";

      ctx.fillStyle = col;
      ctx.fillRect(xc - bw / 2, Math.min(py0, py1), bw, Math.max(2, Math.abs(py1 - py0)));
      if (i < wfSteps.length - 1) {
        const nx = p1L + (i + 1.5) * stepW;
        ctx.strokeStyle = "#64748b"; ctx.setLineDash([2, 2]);
        ctx.beginPath(); ctx.moveTo(xc + bw / 2, py1); ctx.lineTo(nx - bw / 2, py1); ctx.stroke();
        ctx.setLineDash([]);
      }
      ctx.fillStyle = "#16202a"; ctx.font = "bold 9.8px sans-serif"; ctx.textAlign = "center";
      const lblY = (st.val >= 0) ? Math.min(py0, py1) - 5 : Math.max(py0, py1) + 12;
      ctx.fillText(`${st.val >= 0 ? "+" : ""}${st.val.toFixed(1)}B`, xc, lblY);

      // Colon-broken 2-line X-axis label (zero left-edge clipping & compact bottom height!)
      ctx.save();
      ctx.translate(xc + 4, padT + plotH + 10);
      ctx.rotate(-0.36);
      ctx.textAlign = "right";
      st.lines.forEach((lnTxt, li) => {
        ctx.font = (li === 0 ? "bold " : "600 ") + "9.6px sans-serif";
        ctx.fillStyle = li === 0 ? "#0f293a" : "#334155";
        ctx.fillText(lnTxt, 0, li * 11.2);
      });
      ctx.restore();
    });

    // Panel B: Shapley Horizontal Bars (expanded width p2L..p2R = 318px!)
    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1;
    ctx.strokeRect(p2L, padT, p2R - p2L, plotH);
    const sMin = Math.min(-5.0, Math.min(...shapM, ...siloM, 0) * 1.38);
    const sMax = Math.max(+5.0, Math.max(...shapM, ...siloM, 0) * 1.38);
    const xOf2 = v => p2L + ((v - sMin) / (sMax - sMin)) * (p2R - p2L);
    const zX2  = xOf2(0);
    ctx.strokeStyle = "#1e293b"; ctx.lineWidth = 1.2;
    ctx.beginPath(); ctx.moveTo(zX2, padT); ctx.lineTo(zX2, padT + plotH); ctx.stroke();

    const rStep = plotH / mL;
    const bh2 = Math.min(36, rStep * 0.50);
    actLanes.forEach((ln, r) => {
      const yc = padT + (r + 0.5) * rStep;
      const sBase = siloM[r], sTot = shapM[r];
      const xSilo = xOf2(sBase), xTot = xOf2(sTot);

      ctx.fillStyle = "#576b82";
      ctx.fillRect(Math.min(zX2, xSilo), yc - bh2 / 2, Math.max(1.5, Math.abs(xSilo - zX2)), bh2);
      ctx.fillStyle = (sTot - sBase) >= 0 ? "#0f705c" : "#b91c1c";
      ctx.fillRect(Math.min(xSilo, xTot), yc - bh2 / 2, Math.max(1, Math.abs(xTot - xSilo)), bh2);

      // Colon-broken Lane Label in middle gutter (never crosses p1R = 566!)
      const [lnHead, lnDesc] = LANE_META[ln].short.split(": ");
      const compactParts = compactLaneCodes(laneMembers[ln], itemState);
      const codeFull = "(" + compactParts.join(",") + ")";

      ctx.textAlign = "right";
      ctx.fillStyle = "#0f293a"; ctx.font = "bold 10.6px sans-serif";
      ctx.fillText(lnHead + ":", p2L - 7, yc - 12);
      ctx.fillStyle = "#1e293b"; ctx.font = "600 10px sans-serif";
      ctx.fillText(lnDesc, p2L - 7, yc);

      ctx.fillStyle = "#64748b"; ctx.font = "9.2px sans-serif";
      if (codeFull.length <= 21 || compactParts.length <= 2) {
        ctx.fillText(codeFull, p2L - 7, yc + 12);
      } else {
        const mid = Math.ceil(compactParts.length / 2);
        ctx.fillText("(" + compactParts.slice(0, mid).join(",") + ",", p2L - 7, yc + 11);
        ctx.fillText(compactParts.slice(mid).join(",") + ")", p2L - 7, yc + 21);
      }

      // Bar value callout: keep strictly inside Panel B (never cross p2L into the Lane title!)
      ctx.fillStyle = sTot >= 0 ? "#0f705c" : "#991b1b";
      ctx.font = "bold 10.2px sans-serif";
      const valTxt = `${sTot >= 0 ? "+" : ""}${sTot.toFixed(1)}B`;
      const leftEdge = Math.min(xSilo, xTot);
      const rightEdge = Math.max(zX2, xSilo, xTot);
      if (sTot >= 0) {
        ctx.textAlign = "left";
        ctx.fillText(valTxt, Math.min(p2R - 38, rightEdge + 4), yc + 3.5);
      } else if (leftEdge - 38 >= p2L + 3) {
        ctx.textAlign = "right";
        ctx.fillText(valTxt, leftEdge - 4, yc + 3.5);
      } else {
        ctx.textAlign = "left";
        ctx.fillText(valTxt, zX2 + 5, yc + 3.5);
      }
    });

    // Populate Table & CSV
    const thead = document.getElementById("ledgerThead");
    const tbody = document.getElementById("ledgerTbody");
    thead.innerHTML = `<tr><th>Waterfall / Shapley Component</th><th>Role</th><th>Valuation (${LENS_INFO[activeLens].tag})</th><th>Share of Bundle</th></tr>`;
    const csvRows = ["Step,Role,Valuation_BNZD,Share_Pct"];
    tbody.innerHTML = wfSteps.map(st => {
      const sh = Math.abs(valCum) > 1e-6 ? ((st.val / valCum) * 100).toFixed(1) + "%" : "—";
      csvRows.push(`"${st.name}",${st.kind},${st.val.toFixed(2)},${sh}`);
      return `<tr ${st.isTot ? 'style="background:#f8fafc;font-weight:700;"' : ""}>
        <td>${st.name}</td>
        <td>${st.kind.toUpperCase()}</td>
        <td class="${st.val >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(st.val)}</td>
        <td>${sh}</td>
      </tr>`;
    }).join("");
    lastExportCSV = csvRows.join("\n");
    lastExportName = `Table_PolicyMirage_Wedges_${activeLens}.csv`;
  }
  // ==========================================================================
  // Smart quadrant crossover callout: places label below rising curves / above falling curves,
  // shifts left/right for early vs. late crossovers, checks clearance against all plotted series,
  // and draws a short leader tick + clean white halo pill.
  function drawSmartCrossoverCallout(ctx, opts) {
    const {
      cx, cy, label, dotCol, textCol, font, dotR,
      x0, y0, w, h, seriesPts, kIdx, legendTopH
    } = opts;
    ctx.save();
    const rDot = dotR || 4.6;
    ctx.fillStyle = dotCol || "#b91c1c";
    ctx.beginPath();
    ctx.arc(cx, cy, rDot, 0, Math.PI * 2);
    ctx.fill();
    ctx.lineWidth = 1.2;
    ctx.strokeStyle = "#ffffff";
    ctx.stroke();

    ctx.font = font || "bold 9.8px sans-serif";
    const tw = ctx.measureText(label).width;
    const th = 12;
    const padX = 4, padY = 2;
    const boxW = tw + 2 * padX, boxH = th + 2 * padY;

    const topKeepOut = y0 + (legendTopH !== undefined ? legendTopH : 21);
    const minX = x0 + 4, maxX = x0 + w - 4;
    const minY = topKeepOut, maxY = y0 + h - 4;

    // Early crossover (left 55% of plot) -> prefer extending right (+1); Late -> prefer extending left (-1)
    const isLate = (cx > x0 + w * 0.55);
    const prefH  = isLate ? -1 : +1;

    // Measure local screen-Y slope of primary series (seriesPts[0]) in the horizontal direction hDir:
    // Note: in Canvas coordinates, smaller py = higher value on chart ("up").
    const prim = (seriesPts && seriesPts[0]) ? seriesPts[0] : [];
    const slopeForDir = (hDir) => {
      if (!prim.length) return -1; // default assume rising value -> place below
      const i0 = Math.max(0, Math.min(prim.length - 1, kIdx));
      const i1 = Math.max(0, Math.min(prim.length - 1, kIdx + (hDir > 0 ? 3 : -3)));
      const iPrev = Math.max(0, Math.min(prim.length - 1, kIdx + (hDir > 0 ? -1 : 1)));
      // Value change as we move from cx toward the label's horizontal side:
      // If target side has higher screen-Y (lower chart value), dyScreen > 0; if higher chart value (up-and-right), dyScreen < 0.
      const dySide = prim[i1].y - prim[i0].y;
      const dyTrend = prim[Math.min(prim.length - 1, kIdx + 2)].y - prim[Math.max(0, kIdx - 1)].y;
      return (Math.abs(dySide) > 1.5) ? dySide : (hDir * dyTrend);
    };

    // Sample series screen-Y at arbitrary screen-X by piecewise linear interpolation
    const sampleYAtX = (pts, qx) => {
      if (!pts || pts.length === 0) return null;
      if (qx <= pts[0].x) return pts[0].y;
      if (qx >= pts[pts.length - 1].x) return pts[pts.length - 1].y;
      for (let m = 1; m < pts.length; m++) {
        const p0 = pts[m - 1], p1 = pts[m];
        if (qx >= p0.x && qx <= p1.x) {
          const t = (qx - p0.x) / Math.max(1e-6, p1.x - p0.x);
          return p0.y + t * (p1.y - p0.y);
        }
      }
      return null;
    };

    const candidates = [];
    [+1, -1].forEach(hDir => {
      // dySide < 0 means curve goes UP into this horizontal side -> prefer BELOW (+1).
      // dySide > 0 means curve goes DOWN into this horizontal side -> prefer ABOVE (-1).
      const dySide = slopeForDir(hDir);
      const prefVForH = (dySide <= 0) ? +1 : -1;
      [+1, -1].forEach(vDir => {
        const offX = 9, offY = 12;
        let bx0 = (hDir > 0) ? (cx + offX) : (cx - offX - boxW);
        let by0 = (vDir > 0) ? (cy + offY) : (cy - offY - boxH);

        // Measure how much clamping was needed (penalize out-of-bounds quadrants!)
        let oobPenalty = 0;
        if (bx0 < minX) { oobPenalty += (minX - bx0) * 2.5; bx0 = minX; }
        if (bx0 + boxW > maxX) { oobPenalty += (bx0 + boxW - maxX) * 2.5; bx0 = maxX - boxW; }
        if (by0 < minY) { oobPenalty += (minY - by0) * 3.0; by0 = minY; }
        if (by0 + boxH > maxY) { oobPenalty += (by0 + boxH - maxY) * 3.0; by0 = maxY - boxH; }

        const bx1 = bx0 + boxW, by1 = by0 + boxH;
        const bMidY = 0.5 * (by0 + by1);

        // Compute minimum vertical clearance between label box and ALL plotted series across [bx0-3, bx1+3]
        let minClear = 999;
        const nSamples = 7;
        for (let s = 0; s <= nSamples; s++) {
          const sx = (bx0 - 3) + (s / nSamples) * (boxW + 6);
          (seriesPts || []).forEach(pts => {
            const sy = sampleYAtX(pts, sx);
            if (sy === null) return;
            let dist = 0;
            if (sy < by0) dist = by0 - sy;
            else if (sy > by1) dist = sy - by1;
            else dist = -14 + Math.min(Math.abs(sy - by0), Math.abs(by1 - sy)) * 0.2; // line slices inside box!
            if (dist < minClear) minClear = dist;
          });
        }
        // Also ensure box doesn't sit right over the dot itself
        if (cx >= bx0 - 3 && cx <= bx1 + 3 && cy >= by0 - 3 && cy <= by1 + 3) {
          minClear = Math.min(minClear, -20);
        }

        const hBonus = (hDir === prefH) ? 14 : 0;
        const vBonus = (vDir === prefVForH) ? 18 : 0;
        const clearScore = Math.min(28, minClear) * 2.4;
        const score = clearScore + hBonus + vBonus - oobPenalty;
        candidates.push({ hDir, vDir, bx0, by0, bx1, by1, bMidY, minClear, score });
      });
    });

    candidates.sort((a, b) => b.score - a.score);
    const best = candidates[0];

    // Leader tick from dot rim to nearest edge of label pill
    const lx1 = (cx < best.bx0) ? best.bx0 : (cx > best.bx1 ? best.bx1 : cx);
    const ly1 = (cy < best.by0) ? best.by0 : (cy > best.by1 ? best.by1 : best.bMidY);
    const dx = lx1 - cx, dy = ly1 - cy;
    const dLen = Math.hypot(dx, dy);
    if (dLen > rDot + 2.5) {
      ctx.strokeStyle = dotCol || "#64748b";
      ctx.lineWidth = 1.15;
      ctx.beginPath();
      ctx.moveTo(cx + (dx / dLen) * (rDot + 1.0), cy + (dy / dLen) * (rDot + 1.0));
      ctx.lineTo(lx1, ly1);
      ctx.stroke();
    }

    // Translucent white pill backing so gridlines or distant fills never muddy text
    ctx.fillStyle = "rgba(255, 255, 255, 0.88)";
    ctx.strokeStyle = "rgba(148, 163, 184, 0.45)";
    ctx.lineWidth = 0.8;
    ctx.beginPath();
    if (ctx.roundRect) ctx.roundRect(best.bx0, best.by0, boxW, boxH, 3.5);
    else ctx.rect(best.bx0, best.by0, boxW, boxH);
    ctx.fill();
    ctx.stroke();

    ctx.fillStyle = textCol || "#16202a";
    ctx.textAlign = "left";
    ctx.textBaseline = "middle";
    ctx.fillText(label, best.bx0 + padX, best.by0 + boxH / 2 + 0.5);
    ctx.restore();
  }

  // VIEW C: 2023–2065 LTFM CROSSOVER TRAJECTORY (ACTIVE VS. MIRROR COUNTERFACTUAL)
  // ==========================================================================
  // VIEW_C_DEBT_COMPARATOR_START
  function evalCulpritSplit(L, idx) {
    return IGW_ENGINE.evalCulpritSplit(L, idx);
  }

  function fmtCulpritBarHtml(L, idx, compact) {
    const c = evalCulpritSplit(L, idx);
    if (Math.abs(c.dNum) + Math.abs(c.dDen) < 0.15) return "";
    const bad = (c.tot > 0);
    const numCol = (c.dNum > 0.05) ? "#b91c1c" : "#0f705c";
    const denCol = (c.dDen > 0.05) ? "#d97706" : "#0284c7";
    const numWt  = c.debtDom ? "font-weight:800; font-size:11.3px; text-decoration:underline; text-underline-offset:2px;" : "font-weight:500; font-size:10.4px; opacity:0.86;";
    const denWt  = !c.debtDom ? "font-weight:800; font-size:11.3px; text-decoration:underline; text-underline-offset:2px;" : "font-weight:500; font-size:10.4px; opacity:0.86;";
    const sgn = v => (v >= 0 ? "+" : "&minus;") + Math.abs(v).toFixed(1) + " pp";
    const roleLbl = bad ? (c.debtDom ? "DEBT-DRIVEN" : "GDP-SHRINK-DRIVEN") : (c.debtDom ? "CASH-PAYDOWN-LED" : "GDP-GROWTH-LED");
    const roleBg  = bad ? (c.debtDom ? "#fee2e2;color:#991b1b;border:1px solid #fca5a5" : "#fef3c7;color:#92400e;border:1px solid #fcd34d")
                        : (c.debtDom ? "#dcfce7;color:#065f46;border:1px solid #86efac" : "#e0f2fe;color:#075985;border:1px solid #7dd3fc");
    const barW = compact ? 74 : 112;
    const wN = Math.max(8, Math.min(92, c.shNum));
    const barHtml = `<span style="display:inline-flex;width:${barW}px;height:8px;border-radius:4px;overflow:hidden;vertical-align:middle;margin:0 5px;border:1px solid #94a3b8;" title="Numerator (Debt Stock ΔD): ${sgn(c.dNum)} (${c.shNum}%) | Denominator (Real GDP ΔY): ${sgn(c.dDen)} (${c.shDen}%)"><span style="width:${wN}%;background:${numCol};"></span><span style="width:${100 - wN}%;background:${denCol};"></span></span>`;
    if (compact) {
      return `<br><span style="display:inline-block;margin-top:2px;"><span style="font-size:9.6px;font-weight:800;padding:1px 4px;border-radius:3px;background:${roleBg};">${roleLbl}</span>${barHtml}<span style="${numWt};color:${numCol};">Debt ${c.shNum}%</span> &middot; <span style="${denWt};color:${denCol};">GDP ${c.shDen}%</span></span>`;
    }
    return ` <span style="display:inline-flex;align-items:center;flex-wrap:wrap;gap:3px;margin-left:4px;padding:1px 7px;background:#ffffff;border:1px solid #cbd5e1;border-radius:5px;"><span style="font-size:9.8px;font-weight:800;padding:1px 5px;border-radius:3px;background:${roleBg};">${roleLbl} @ ${getActiveLtfmDisplayCtx().shiftYr(c.yr)}</span>${barHtml}<span style="${numWt};color:${numCol};">Debt &Delta;D: ${sgn(c.dNum)} (${c.shNum}%)</span><span style="color:#94a3b8;">|</span><span style="${denWt};color:${denCol};">GDP &Delta;Y: ${sgn(c.dDen)} (${c.shDen}%)</span></span>`;
  }

  function renderTrajectoryView(activeIdx0) {
    const cvs = document.getElementById("mainVizCanvas");
    const pSp  = (IGW_ENGINE.PROFILE_SPECS && IGW_ENGINE.PROFILE_SPECS[activeProfile]) ? IGW_ENGINE.PROFILE_SPECS[activeProfile] : { currSym: "NZ$", currIso: "NZD" };
    const sym  = pSp.currSym || "NZ$";
    const iso  = pSp.currIso || "NZD";
    const uAct = stateToUVec(itemState);
    const hasPolicy  = (activeIdx0.length > 0);
    const hasPosOnly = activeIdx0.some(i0 => CAT[i0].posOnly && itemState[i0] === +1);
    const hasShocks  = activeIdx0.some(i0 => !CAT[i0].posOnly && itemState[i0] < -1e-9);

    let stRef, refLabel, refCol;
    if (!hasPolicy) {
      stRef = new Array(CAT.length).fill(0);
      refLabel = `${getActiveLtfmDisplayCtx().baseShortTag} Drift (No Policy)`;
      refCol = "#64748b";
    } else if (hasPosOnly && hasShocks) {
      stRef = itemState.map((s, i) => CAT[i].posOnly ? s : 0);
      refLabel = "Clean-Base SS1/SS2 (No 2024 Hole)";
      refCol = "#0284c7";
    } else if (hasPosOnly) {
      stRef = CAT.map((_, i) => C26_POS.includes(i) ? -1 : 0);
      refLabel = "2026 Coalition Shocks Sinkhole";
      refCol = "#b91c1c";
    } else {
      stRef = itemState.map(s => -s);
      refLabel = "Symmetric Mirror Counterfactual";
      refCol = "#0f705c";
    }

    const uMir = stateToUVec(stRef);
    const LAct = IGW_ENGINE.evalVectorLedger(uAct, activeProfile, activeHarvYrs, activePersistMode);
    const LMir = IGW_ENGINE.evalVectorLedger(uMir, activeProfile, activeHarvYrs, activePersistMode);
    const lensCurveAct = evalLensTrajectory(activeIdx0, itemState, activeLens, false);
    const lensCurveGE  = evalLensTrajectory(activeIdx0, itemState, activeLens, true);
    const effIdx = (activeLens === "lens1") ? 4 : activeAuditIdx;
    const lTag = LENS_INFO[activeLens].tag;
    const ltfmCtx = getActiveLtfmDisplayCtx(LAct);
    const dispEffYr = ltfmCtx.shiftYr(YEARS[effIdx]);
    const dispInsYr = ltfmCtx.shiftYr(LAct.insolvencyYear);
    const dispZeroYr = ltfmCtx.shiftYr(LAct.zeroDebtYear);
    const dispPrudYr = ltfmCtx.shiftYr(LAct.prudentGoalYear);
    const dispCovYr  = ltfmCtx.shiftYr(LAct.debtServCoverYear);

    // Update trajectory sub-bar summary telemetry, terminal milestone banner, and expandable plain-English guide
    const sumEl = document.getElementById("trajCoverSummaryTxt");
    const extEl = document.getElementById("trajExtrapBanner");
    const gdeEl = document.getElementById("trajPlainGuideDrawer");
    const idxEnd = LAct.years.length - 1;
    const ds0AtH = LAct.debtServBaseB[effIdx];
    const ds1AtH = LAct.debtServActB[effIdx];
    const d0AtH  = LAct.debtBaseB[effIdx];
    const d1AtH  = Math.min(2.50 * LAct.gdpActB[effIdx], Math.max(0.0, LAct.debtActB[effIdx]));
    const wfAtH  = LAct.welfareFlowB[effIdx];
    const cumAtH = lensCurveAct[effIdx];

    if (sumEl) {
      const yr60StockTxt = LAct.insolvencyYear ? `250% Market-Closure Cap @ ${dispInsYr}` : ((LAct.zeroDebtYear !== null) ? `0% Goal Achieved ${dispZeroYr}` : `${sym}${LAct.debtActYr60B.toFixed(0)}B`);
      const yr60Badge = ` &middot; <strong>${ltfmCtx.yEnd}: ${Math.min(250.0, Math.max(0.0, LAct.debtShock[idxEnd])).toFixed(1)}% &rarr; Yr 60 (${ltfmCtx.y60}): ${LAct.debtYr60Pct.toFixed(1)}% GDP</strong> (${yr60StockTxt} | ${ltfmCtx.baseShortTag} ${LAct.debtBaseYr60Pct.toFixed(1)}%)`;
      if (activeTrajRefMode === "level") {
        const dPctH  = Math.min(250.0, Math.max(0.0, LAct.debtShock[effIdx]));
        const dFixH  = Math.min(250.0, Math.max(0.0, LAct.debtFixedGdpPct[effIdx]));
        const d0PctH = LAct.debtBase[effIdx];
        const wdgH   = dPctH - d0PctH;
        const preSlope = ltfmCtx.pre6DebtPct[6] - ltfmCtx.pre6DebtPct[0];
        sumEl.innerHTML = `<strong>6y Run-Up (${ltfmCtx.yPreStart}&rarr;${ltfmCtx.yStart}):</strong> ${ltfmCtx.pre6DebtPct[0].toFixed(1)}%&rarr;${ltfmCtx.pre6DebtPct[6].toFixed(1)}% (${preSlope >= 0 ? "+" : "&minus;"}${Math.abs(preSlope).toFixed(1)} pp) &middot; <strong>@ ${dispEffYr}:</strong> Debt/GDP <strong>${dPctH.toFixed(1)}%</strong> (Fixed-Y<sub>0</sub> ${dFixH.toFixed(1)}% | ${ltfmCtx.baseShortTag} ${d0PctH.toFixed(1)}% | Wedge <strong>${wdgH >= 0 ? "+" : "&minus;"}${Math.abs(wdgH).toFixed(1)} pp</strong>)${yr60Badge}`;
      } else if (activeTrajRefMode === "service") {
        const covRatio = ds1AtH > 0.01 ? (wfAtH / ds1AtH) : 0.0;
        const covTxt = ds1AtH <= 0.01 ? "<strong>Zero Interest (Debt Extinguished)</strong>" : (LAct.debtServCoverYear ? `Overtakes Interest in <strong>${dispCovYr}</strong>` : (wfAtH >= 0 ? "Below Annual Interest" : "Adds Interest + Loss"));
        sumEl.innerHTML = `<strong>@ ${dispEffYr}:</strong> Flow <strong>${fmtSignedB(wfAtH)}/yr</strong> vs Interest <strong>${sym}${ds1AtH.toFixed(1)}B/yr</strong> (${ltfmCtx.baseShortTag} ${sym}${ds0AtH.toFixed(1)}B/yr${ds1AtH > 0.01 ? `, <strong>${covRatio >= 0 ? "+" : ""}${covRatio.toFixed(2)}x</strong>` : ""} &middot; ${covTxt})${yr60Badge}`;
      } else if (activeTrajRefMode === "stock") {
        const dRetAtH = d0AtH - d1AtH;
        const stkRatioTxt = d1AtH > 0.5
          ? `<strong>${(dRetAtH / d1AtH) >= 0 ? "+" : ""}${((dRetAtH / d1AtH) * 100.0).toFixed(1)}% of Remaining Debt</strong>`
          : `<strong>Net Asset / Debt-Free</strong>`;
        sumEl.innerHTML = `<strong>@ ${dispEffYr} (Balance-Sheet Positions):</strong> Net Debt Reduction vs ${ltfmCtx.baseShortTag} <strong>${fmtSignedB(dRetAtH)}</strong> (Cumul. OBEGAL <strong>${fmtSignedB(LAct.cumObegalAllB[effIdx])}</strong>) vs Policy Net Debt <strong>${sym}${d1AtH.toFixed(0)}B</strong> (${ltfmCtx.baseShortTag} ${sym}${d0AtH.toFixed(0)}B, ${stkRatioTxt}) &middot; <span style="color:#475569;">Social CBA Flow-PV Memo (${lTag}): ${fmtSignedB(cumAtH)}</span>${yr60Badge}`;
      } else {
        const wdgH = Math.min(250.0, Math.max(0.0, LAct.debtShock[effIdx])) - LAct.debtBase[effIdx];
        sumEl.innerHTML = `<strong>@ ${dispEffYr}:</strong> Debt Wedge <strong>${wdgH >= 0 ? "+" : ""}${wdgH.toFixed(1)} pp GDP</strong> (${Math.min(250.0, Math.max(0.0, LAct.debtShock[effIdx])).toFixed(1)}% vs ${LAct.debtBase[effIdx].toFixed(1)}% ${ltfmCtx.baseShortTag})${yr60Badge}`;
      }
      if (hasPolicy) {
        const culpIdx = (LAct.insolvencyYear && LAct.insolvencyYear <= YEARS[effIdx])
          ? Math.max(1, YEARS.indexOf(LAct.insolvencyYear))
          : effIdx;
        sumEl.innerHTML += fmtCulpritBarHtml(LAct, culpIdx, false);
      }
    }

    // Terminal Policy-Goal Milestone & Unclosed Mathematical Extrapolation Warning Banner
    if (extEl) {
      if (!hasPolicy) {
        extEl.style.display = "none";
      } else if (LAct.zeroDebtYear !== null && LAct.isUnclosedExtrap) {
        const prudTxt = LAct.prudentGoalYear ? `Prudent <strong>&le;${LAct.prudentTargetPct.toFixed(0)}% Debt/GDP</strong> achieved in <strong>${dispPrudYr}</strong>; ` : "";
        extEl.style.display = "block";
        extEl.style.background = "#fffbeb";
        extEl.style.border = "1px solid #f59e0b";
        extEl.style.color = "#78350f";
        const preZeroNote = (LAct.zeroDebtYear > 2065) ? `${ltfmCtx.yEnd} Debt reaches <strong>${LAct.debtShock[idxEnd].toFixed(1)}% GDP (${sym}${LAct.debtActB[idxEnd].toFixed(0)}B)</strong> and hits <strong>0.0% in ${dispZeroYr}</strong>; post-${dispZeroYr} unallocated surpluses (<code>+${sym}${(LAct.unallocYr60B || 0).toFixed(0)}B</code> by Yr 60)` : `Displayed Sovereign Debt stops at <strong>0.0% GDP (${sym}0B)</strong> from <strong>${dispZeroYr}</strong> onward; post-${dispZeroYr} unallocated surpluses (<code>+${sym}${Math.max(0, -LAct.debtActB[idxEnd]).toFixed(0)}B</code> by ${ltfmCtx.yEnd} &rarr; <code>+${sym}${(LAct.unallocYr60B || 0).toFixed(0)}B</code> by Yr 60)`;
        extEl.innerHTML = `<strong>&#127919; Terminal Debt Goal Achieved in ${dispZeroYr} (0.0% Sovereign Debt):</strong> ${prudTxt}${preZeroNote} are <em>unclosed mathematical extrapolations</em>: without activating <strong>SS2 Two-Key Harvest (C77+C78)</strong> or a Sovereign Wealth Fund payout rule, the model has no feedback tension to stop uncut baseline PAYE rates from hoarding surpluses.`;
      } else if (LAct.insolvencyYear !== null) {
        extEl.style.display = "block";
        extEl.style.background = "#fef2f2";
        extEl.style.border = "1px solid #ef4444";
        extEl.style.color = "#7f1d1d";
        extEl.innerHTML = `<strong>&#128680; Sovereign Market-Closure Ceiling Breached in ${dispInsYr} (250.0% Net Debt/GDP &mdash; &ldquo;Trading While Insolvent&rdquo;):</strong> Voluntary sovereign bond-market access closes once net public debt crosses <strong>250.0% GDP</strong> in <strong>${dispInsYr}</strong>. Displayed Sovereign Debt is capped at <strong>250.0% GDP</strong> from <strong>${dispInsYr}</strong> onward; uncapped mechanical runouts (<code>${LAct.debtShock[idxEnd].toFixed(0)}%</code> in ${ltfmCtx.yEnd} &rarr; <code>${(LAct.rawYr60Pct || LAct.debtYr60Pct).toFixed(0)}%</code> in Yr 60; <code>+${sym}${(LAct.insolvExYr60B || 0).toFixed(0)}B</code> unfinanced deficit overhang) represent unclosed mathematical extrapolations where forced IMF/statutory restructuring or inflationary monetization intervenes.`;
      } else if (LAct.prudentGoalYear !== null || (LAct.ss2FundedShare > 0.05 && LAct.debtYr60Pct <= LAct.prudentTargetPct + 6.0)) {
        const goalYrTxt = LAct.prudentGoalYear ? `achieves the <strong>&le;${LAct.prudentTargetPct.toFixed(0)}% Debt/GDP</strong> prudent anchor in <strong>${dispPrudYr}</strong> and ` : "";
        extEl.style.display = "block";
        extEl.style.background = "#ecfdf5";
        extEl.style.border = "1px solid #10b981";
        extEl.style.color = "#064e3b";
        extEl.innerHTML = `<strong>&#10003; Closed Two-Key Equilibrium:</strong> Active policy ${goalYrTxt}stabilizes smoothly at <strong>${LAct.debtShock[idxEnd].toFixed(1)}% GDP in ${ltfmCtx.yEnd} &rarr; ${LAct.debtYr60Pct.toFixed(1)}% GDP (${sym}${LAct.debtActYr60B.toFixed(0)}B) in Yr 60 (${ltfmCtx.y60})</strong> (${Math.round(100 * LAct.ss2FundedShare)}% Two-Key surplus-backed harvest recycles ongoing surpluses into household PAYE &amp; infrastructure relief rather than open-ended asset hoarding).`;
      } else {
        extEl.style.display = "none";
      }
    }

    // Populate Collapsible Plain-English Elaboration Drawer (Kaupapa-style guide to all shorthand & numbers)
    if (gdeEl) {
      let sumDirB = 0.0, sumTaxB = 0.0, sumIntB = 0.0;
      for (let t = 1; t <= idxEnd; t++) {
        sumDirB += LAct.directPrimCurrB[t];
        sumTaxB += LAct.macroTaxCurrB[t];
        sumIntB += LAct.intSavedCurrB[t];
      }
      const numDropPp = LAct.debtBase[idxEnd] - LAct.debtFixedGdpPct[idxEnd];
      const denDropPp = LAct.debtFixedGdpPct[idxEnd] - LAct.debtShock[idxEnd];
      const jurName   = ltfmCtx.jurName;
      const goalCardBody = !hasPolicy
        ? `No policy commitments are active. You are viewing the pure <strong>${ltfmCtx.fullLabel}</strong>: aging demographics and healthcare/superannuation drift push net public debt from <strong>${LAct.debtBase[0].toFixed(1)}% (${sym}${LAct.debtBaseB[0].toFixed(0)}B)</strong> in ${ltfmCtx.yStart} to <strong>${LAct.debtBase[idxEnd].toFixed(1)}% (${sym}${LAct.debtBaseB[idxEnd].toFixed(0)}B)</strong> in ${ltfmCtx.yEnd} and <strong>${LAct.debtBaseYr60Pct.toFixed(1)}%</strong> by Year 60 (${ltfmCtx.y60}).`
        : (LAct.zeroDebtYear !== null && LAct.isUnclosedExtrap
            ? `<strong>Why does Yr 60 say ${LAct.debtYr60Pct.toFixed(1)}% GDP when ${ltfmCtx.yEnd} is only ${sym}${LAct.debtActB[idxEnd].toFixed(0)}B (${LAct.debtShock[idxEnd].toFixed(1)}%)?</strong> Because the chart ends at <strong>${ltfmCtx.yEnd} (Year 42)</strong>&mdash;just after gross debt hits zero in <strong>${dispZeroYr}</strong>. Over Years 43&ndash;60 (${ltfmCtx.yEnd + 1}&ndash;${ltfmCtx.y60}), keeping <code>SS2</code> (<code>C77+C78</code>) switched OFF leaves high baseline PAYE tax rates running on a <strong>+${LAct.gdpDeltaPct[idxEnd].toFixed(1)}%</strong> larger economy with <strong>${sym}0B/yr</strong> debt service. That banks ~${sym}${((LAct.debtActB[idxEnd] - LAct.debtActYr60B) / 18.0).toFixed(0)}B/yr for 18 more years, reaching <strong>${sym}${LAct.debtActYr60B.toFixed(0)}B</strong> (a <strong>${Math.abs(LAct.debtYr60Pct).toFixed(1)}% of GDP</strong> Sovereign Wealth Fund) on <strong>${sym}${LAct.gdpActYr60B.toFixed(0)}B</strong> of ${ltfmCtx.y60} real GDP. <em>Because SS1-Only includes no tax-cut or dividend-payout feedback tension to arrest surplus hoarding, post-${dispZeroYr} values are mechanical extrapolations.</em>`
            : `<strong>Model Closure Status:</strong> ${LAct.prudentGoalYear ? `Crosses prudent <strong>&le;${LAct.prudentTargetPct.toFixed(0)}% GDP</strong> threshold in <strong>${dispPrudYr}</strong>. ` : ""}By <strong>${ltfmCtx.yEnd} (Year 42)</strong>, net debt stands at <strong>${sym}${LAct.debtActB[idxEnd].toFixed(0)}B (${LAct.debtShock[idxEnd].toFixed(1)}% of ${sym}${LAct.gdpActB[idxEnd].toFixed(0)}B Real GDP)</strong>, continuing over Years 43&ndash;60 (${ltfmCtx.yEnd + 1}&ndash;${ltfmCtx.y60}) to <strong>${sym}${LAct.debtActYr60B.toFixed(0)}B (${LAct.debtYr60Pct.toFixed(1)}% of ${sym}${LAct.gdpActYr60B.toFixed(0)}B Real GDP)</strong>.`);

      const baseGlossLine = (ltfmCtx.isNz && !ltfmCtx.isCanon2025)
        ? `&bull; <strong><code>${ltfmCtx.shortLabel} Base</code> (No New Policy):</strong> Contemporary ${ltfmCtx.fullLabel} with pre-vintage carryover baked in (<code>${LAct.debtBase[0].toFixed(1)}%</code> in ${ltfmCtx.yStart} &rarr; <code>${LAct.debtBase[idxEnd].toFixed(1)}%</code> in ${ltfmCtx.yEnd} &rarr; <code>${LAct.debtBaseYr60Pct.toFixed(1)}%</code> in Yr 60). Uncheck <em>Match Era LTFM</em> to lock canonical <code>SS0 (2025 LTFM, Table 21)</code>.<br>`
        : `&bull; <strong><code>${ltfmCtx.baseShortTag}</code> (Status-Quo Drift):</strong> ${ltfmCtx.fullLabel} with zero reforms (<code>${LAct.debtBase[0].toFixed(1)}%</code> in ${ltfmCtx.yStart} &rarr; <code>${LAct.debtBase[idxEnd].toFixed(1)}%</code> in ${ltfmCtx.yEnd} &rarr; <code>${LAct.debtBaseYr60Pct.toFixed(1)}%</code> in Yr 60).<br>`;

      gdeEl.innerHTML = `
        <div style="display:flex; justify-content:space-between; align-items:baseline; margin-bottom:7px; border-bottom:1px solid #e2e8f0; padding-bottom:5px;">
          <strong style="font-size:12.2px; color:#0f293a;">Plain-English Guide to the Double-Entry Sovereign Debt &amp; Fiscal Ledger (${jurName} &middot; ${ltfmCtx.shortLabel})</strong>
          <span style="font-size:10.5px; color:#64748b;">All dollar figures in constant 2023 ${iso} (${sym}B = billions)</span>
        </div>
        <div style="display:grid; grid-template-columns:repeat(auto-fit, minmax(235px, 1fr)); gap:9px 13px;">
          <div style="background:#f8fafc; padding:8px 10px; border-radius:5px; border:1px solid #e2e8f0;">
            <strong style="color:#0f293a;">1. Glossary &amp; 6-Year Run-Up</strong><br>
            &bull; <strong><code>6y Run-Up (${ltfmCtx.yPreStart}&ndash;${ltfmCtx.yStart})</code>:</strong> Shaded historical debt trajectory inherited at policy onset (exposes true Stern-kick inflections vs. 4-yr OBEGAL mirages).<br>
            ${baseGlossLine}
            &bull; <strong><code>Fixed-Y0 (Dt / Y0)</code> &amp; <code>Endog. Dt / Yt</code>:</strong> Pure cash paydown on unchanged GDP vs. true Debt/GDP.<br>
            &bull; <strong><code>Yr 60 (${ltfmCtx.y60})</code>:</strong> 60-year generational horizon (18 years beyond ${ltfmCtx.yEnd}).
          </div>
          <div style="background:#f8fafc; padding:8px 10px; border-radius:5px; border:1px solid #e2e8f0;">
            <strong style="color:#0f293a;">2. Three Non-Double-Counted Cash Channels (${ltfmCtx.yStart + 1}&ndash;${ltfmCtx.yEnd})</strong><br>
            Cumulative OBEGAL change (<code>${fmtSignedB(LAct.cumObegalAllB[idxEnd], 1)}</code>) equals exact debt-stock reduction (<code>${ltfmCtx.baseShortTag} ${sym}${LAct.debtBaseB[idxEnd].toFixed(0)}B &minus; Policy ${sym}${LAct.debtActB[idxEnd].toFixed(0)}B</code>):<br>
            &bull; <strong>Direct Primary Cash:</strong> <code>${fmtSignedB(sumDirB, 1)}</code> (net departmental outlays &amp; direct fiscal savings after stripping macro tax feedback).<br>
            &bull; <strong>Macro Tax Buoyancy (<code>&tau;_net &middot; &Delta;Y_t</code>):</strong> <code>${fmtSignedB(sumTaxB, 1)}</code> (automatic revenue feedback).<br>
            &bull; <strong>Sovereign Interest Saved:</strong> <code>${fmtSignedB(sumIntB, 1)}</code> (compounding coupon savings &amp; earned spread compression).
          </div>
          <div style="background:#f8fafc; padding:8px 10px; border-radius:5px; border:1px solid #e2e8f0;">
            <strong style="color:#0f293a;">3. Numerator vs. Denominator Split (@ ${ltfmCtx.yEnd})</strong><br>
            &bull; <strong>Starting ${ltfmCtx.baseShortTag} ${ltfmCtx.yEnd} Baseline:</strong> <code>${LAct.debtBase[idxEnd].toFixed(1)}% GDP</code> (<code>${sym}${LAct.debtBaseB[idxEnd].toFixed(0)}B</code> debt on <code>${sym}${LAct.gdpBaseB[idxEnd].toFixed(0)}B</code> baseline GDP).<br>
            &bull; <strong>Step A &mdash; Fiscal Numerator (<code>&Delta;D_t</code>):</strong> Moves ratio by <strong>${numDropPp >= 0 ? "&minus;" : "+"}${Math.abs(numDropPp).toFixed(1)} pp</strong> to <code>${LAct.debtFixedGdpPct[idxEnd].toFixed(1)}%</code>.<br>
            &bull; <strong>Step B &mdash; Denominator Feedback (<code>&Delta;Y_t</code>):</strong> Shifts ratio a further <strong>${denDropPp >= 0 ? "&minus;" : "+"}${Math.abs(denDropPp).toFixed(1)} pp</strong> to <strong><code>${LAct.debtShock[idxEnd].toFixed(1)}% GDP</code></strong>.<br>
            &bull; <strong>Two-Key Backing (<code>C77+C78</code>):</strong> <strong>${Math.round(100 * LAct.ss2FundedShare)}%</strong> surplus-backed.
          </div>
          <div style="background:#fefce8; padding:8px 10px; border-radius:5px; border:1px solid #fde68a;">
            <strong style="color:#78350f;">4. Terminal Goal Date &amp; Extrapolation Boundary</strong><br>
            ${goalCardBody}
          </div>
        </div>`;
    }

    const W = 1020, H = 600;
    const ctx = prepCanvas(cvs, W, H);

    if (activeTrajRefMode === "level") {
      drawDebtGdpLevelPanel(ctx, 66,  44, 410, 215, YEARS, LAct, false, effIdx, hasPolicy);
      drawDebtGdpLevelPanel(ctx, 552, 44, 404, 215, YEARS, LAct, true,  effIdx, hasPolicy);
      drawDoubleEntryDecompPanel(ctx, 66, 328, 890, 228, YEARS, LAct, effIdx, sym, hasPolicy);
    } else if (activeTrajRefMode === "zero") {
      drawDebtPanel(ctx, 66,  44, 410, 215, YEARS, LAct, LMir, false, refLabel, refCol, effIdx);
      drawDebtPanel(ctx, 552, 44, 404, 215, YEARS, LAct, LMir, true,  refLabel, refCol, effIdx);
      drawFlowsPanel(ctx, 66, 328, 890, 228, YEARS, LAct, lensCurveAct, lensCurveGE, effIdx);
    } else if (activeTrajRefMode === "service") {
      drawDebtLevelComparePanel(ctx, 66,  44, 410, 215, YEARS, LAct.debtServBaseB, LAct.debtServActB, false, effIdx, sym, "service", hasPolicy);
      drawDebtLevelComparePanel(ctx, 552, 44, 404, 215, YEARS, LAct.debtServBaseB, LAct.debtServActB, true,  effIdx, sym, "service", hasPolicy);
      drawImpactVsDebtBenchmarkPanel(ctx, 66, 328, 890, 228, YEARS, LAct, lensCurveAct, effIdx, sym, "service", hasPolicy);
    } else {
      drawDebtLevelComparePanel(ctx, 66,  44, 410, 215, YEARS, LAct.debtBaseB, LAct.debtActB.map((v, ii) => Math.min(2.50 * LAct.gdpActB[ii], Math.max(0, v))), false, effIdx, sym, "stock", hasPolicy);
      drawDebtLevelComparePanel(ctx, 552, 44, 404, 215, YEARS, LAct.debtBaseB, LAct.debtActB.map((v, ii) => Math.min(2.50 * LAct.gdpActB[ii], Math.max(0, v))), true,  effIdx, sym, "stock", hasPolicy);
      drawImpactVsDebtBenchmarkPanel(ctx, 66, 328, 890, 228, YEARS, LAct, lensCurveAct, effIdx, sym, "stock", hasPolicy);
    }

    const thead = document.getElementById("ledgerThead");
    const tbody = document.getElementById("ledgerTbody");
    const tblSubEl = document.getElementById("tableHeaderSub");
    if (tblSubEl) {
      tblSubEl.textContent = `${ltfmCtx.yPreStart}–${ltfmCtx.yStart} Pre-Policy Run-Up + ${ltfmCtx.yStart}–${ltfmCtx.yEnd} ${ltfmCtx.shortLabel} Outrun (Constant 2023 ${iso} Billions)`;
    }
    const sampleYrs = [2023, 2024, 2026, 2027, 2028, 2030, 2033, 2038, 2045, 2050, 2055, 2060, 2065];
    if (!sampleYrs.includes(YEARS[effIdx])) sampleYrs.push(YEARS[effIdx]);
    sampleYrs.sort((a, b) => a - b);

    const optBCsvHeader = `Year,Real_GDP_SS0_B${iso},Real_GDP_Policy_B${iso},Real_GDP_Delta_Pct,Direct_Primary_Cash_B${iso},Macro_Tax_Buoyancy_B${iso},Sov_Interest_Saved_B${iso},Annual_OBEGAL_B${iso},Cumul_OBEGAL_B${iso},SS0_Debt_PctGDP,FixedGDP_Debt_PctGDP,Policy_Debt_PctGDP`;
    const optBCsvPrefix = (i) => `${ltfmCtx.shiftYr(YEARS[i])},${LAct.gdpBaseB[i].toFixed(3)},${LAct.gdpActB[i].toFixed(3)},${LAct.gdpDeltaPct[i].toFixed(3)},${LAct.directPrimCurrB[i].toFixed(3)},${LAct.macroTaxCurrB[i].toFixed(3)},${LAct.intSavedCurrB[i].toFixed(3)},${LAct.obegalCurrB[i].toFixed(3)},${LAct.cumObegalAllB[i].toFixed(3)},${LAct.debtBase[i].toFixed(2)},${LAct.debtFixedGdpPct[i].toFixed(2)},${LAct.debtShock[i].toFixed(2)}`;

    const preD0 = ltfmCtx.pre6DebtPct[0];
    const preD6 = ltfmCtx.pre6DebtPct[6];
    const preSlope = preD6 - preD0;
    const preSlopeTxt = `${preSlope >= 0 ? "+" : "&minus;"}${Math.abs(preSlope).toFixed(1)} pp over 6y (${preSlope >= 0.5 ? "Rising Debt Run-Up" : (preSlope <= -0.5 ? "Surplus Paydown Run-Up" : "Flat Pre-Era Consolidation")})`;

    if (activeTrajRefMode === "level") {
      thead.innerHTML = `<tr><th>Year</th><th>${ltfmCtx.baseShortTag} Debt (% GDP)</th><th>Fixed-Y<sub>0</sub> Debt (% Y<sub>0</sub>)</th><th>Endog. Debt (% Y<sub>t</sub>)</th><th>Net Debt Wedge (vs ${ltfmCtx.baseShortTag})</th><th>Direct Primary (${sym}B/yr)</th><th>Tax Buoyancy + Int. Saved</th></tr>`;
      const csvRows = [`${optBCsvHeader},SS0_TotalDebt_B${iso},Policy_TotalDebt_B${iso},ActiveLens_${activeLens}_B${iso}`];
      YEARS.forEach((_, i) => {
        csvRows.push(`${optBCsvPrefix(i)},${LAct.debtBaseB[i].toFixed(2)},${LAct.debtActB[i].toFixed(2)},${lensCurveAct[i].toFixed(3)}`);
      });
      const preRowHtml = `<tr style="background:#f8fafc;color:#475569;border-bottom:1.5px dashed #94a3b8;">
        <td><strong>${ltfmCtx.yPreStart}&rarr;${ltfmCtx.yStart} (6y Run-Up)</strong></td>
        <td>${preD0.toFixed(1)}% &rarr; ${preD6.toFixed(1)}%</td>
        <td>&mdash;</td>
        <td><strong>${preD6.toFixed(1)}%</strong></td>
        <td colspan="3" style="font-size:11px;color:#334155;">Inherited 6-Yr Slope: <strong>${preSlopeTxt}</strong> into ${ltfmCtx.yStart} Policy Onset</td>
      </tr>`;
      tbody.innerHTML = preRowHtml + YEARS.map((y, i) => {
        if (!sampleYrs.includes(y)) return "";
        const isMark = (i === effIdx);
        const isOnset = (i === 0);
        const buoyPlusInt = LAct.macroTaxCurrB[i] + LAct.intSavedCurrB[i];
        const dDiff = LAct.debtShock[i] - LAct.debtBase[i];
        const wedgeSgn = (dDiff > 1e-4) ? "+" : (dDiff < -1e-4 ? "&minus;" : "&plusmn;");
        return `<tr ${isMark ? 'style="background:#eef6f4;font-weight:700;"' : ""}>
          <td><strong>${ltfmCtx.shiftYr(y)}${isOnset ? " (Onset)" : ""}${isMark ? " ★" : ""}</strong></td>
          <td>${LAct.debtBase[i].toFixed(1)}%</td>
          <td>${LAct.debtFixedGdpPct[i].toFixed(1)}%</td>
          <td class="${dDiff <= 1e-4 ? "pos-txt" : "neg-txt"}"><strong>${LAct.debtShock[i].toFixed(1)}%</strong></td>
          <td class="${dDiff <= 1e-4 ? "pos-txt" : "neg-txt"}"><strong>${wedgeSgn}${Math.abs(dDiff).toFixed(1)} pp</strong></td>
          <td class="${LAct.directPrimCurrB[i] >= -1e-4 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.directPrimCurrB[i])}/yr</td>
          <td class="${buoyPlusInt >= -1e-4 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.macroTaxCurrB[i])} + ${fmtSignedB(LAct.intSavedCurrB[i])}</td>
        </tr>`;
      }).join("") + `<tr style="background:#f1f5f9;font-weight:700;border-top:2px solid #94a3b8;">
        <td><strong>${ltfmCtx.y60} (Yr 60)</strong></td>
        <td>${LAct.debtBaseYr60Pct.toFixed(1)}%</td>
        <td>${LAct.debtFixedYr60Pct.toFixed(1)}%</td>
        <td class="${LAct.debtYr60Pct <= LAct.debtBaseYr60Pct + 1e-4 ? "pos-txt" : "neg-txt"}"><strong>${LAct.debtYr60Pct.toFixed(1)}%</strong></td>
        <td colspan="3" style="color:#334155;">Yr 60 Stock: <strong>${sym}${LAct.debtActYr60B.toFixed(0)}B</strong>${LAct.debtActYr60B < -0.5 ? " (Net Crown Asset / Unclosed Extrap.)" : ""} on <strong>${sym}${LAct.gdpActYr60B.toFixed(0)}B</strong> Real GDP</td>
      </tr>`;
      lastExportCSV = csvRows.join("\n");
      lastExportName = `Table_PolicyMirage_OptionB_DebtGDP_${activeProfile}_${ltfmCtx.shiftYr(YEARS[effIdx])}.csv`;
    } else if (activeTrajRefMode === "service") {
      thead.innerHTML = `<tr><th>Year</th><th>${ltfmCtx.baseShortTag} Debt Service (${sym}B/yr)</th><th>Active Policy Debt Service (${sym}B/yr)</th><th>Annual Interest Saved/Added</th><th>Annual OBEGAL Impact</th><th>Annual Welfare Impact</th><th>Welfare / Debt-Service Cover</th></tr>`;
      const csvRows = [`${optBCsvHeader},SS0_DebtService_B${iso},Policy_DebtService_B${iso},Annual_Welfare_B${iso},DebtService_Cover_Ratio`];
      YEARS.forEach((_, i) => {
        const cov  = LAct.debtServActB[i] > 0.01 ? (LAct.welfareFlowB[i] / LAct.debtServActB[i]) : 0.0;
        csvRows.push(`${optBCsvPrefix(i)},${LAct.debtServBaseB[i].toFixed(3)},${LAct.debtServActB[i].toFixed(3)},${LAct.welfareFlowB[i].toFixed(3)},${cov.toFixed(3)}`);
      });
      tbody.innerHTML = YEARS.map((y, i) => {
        if (!sampleYrs.includes(y)) return "";
        const isMark = (i === effIdx);
        const iSav = LAct.debtServBaseB[i] - LAct.debtServActB[i];
        const cov  = LAct.debtServActB[i] > 0.01 ? (LAct.welfareFlowB[i] / LAct.debtServActB[i]) : 0.0;
        return `<tr ${isMark ? 'style="background:#eef6f4;font-weight:700;"' : ""}>
          <td><strong>${ltfmCtx.shiftYr(y)}${isMark ? " ★" : ""}</strong></td>
          <td>${sym}${LAct.debtServBaseB[i].toFixed(2)}B/yr</td>
          <td>${sym}${LAct.debtServActB[i].toFixed(2)}B/yr</td>
          <td class="${iSav >= -1e-4 ? "pos-txt" : "neg-txt"}">${fmtSignedB(iSav)}/yr</td>
          <td class="${LAct.obegalCurrB[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.obegalCurrB[i])}/yr</td>
          <td class="${LAct.welfareFlowB[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.welfareFlowB[i])}/yr</td>
          <td class="${cov >= 1.0 ? "pos-txt" : (cov >= 0 ? "mir-txt" : "neg-txt")}">${LAct.debtServActB[i] <= 0.01 ? "0% Debt" : ((cov >= 0 ? "+" : "") + cov.toFixed(2) + "x")}</td>
        </tr>`;
      }).join("");
      lastExportCSV = csvRows.join("\n");
      lastExportName = `Table_PolicyMirage_VsDebtService_${activeProfile}_${ltfmCtx.shiftYr(YEARS[effIdx])}.csv`;
    } else if (activeTrajRefMode === "stock") {
      thead.innerHTML = `<tr><th>Year</th><th>${ltfmCtx.baseShortTag} Net Debt (${sym}B)</th><th>Policy Net Debt (${sym}B)</th><th>Balance-Sheet Debt Retired</th><th>Cumul. OBEGAL Change</th><th>% Debt Extinguished</th><th>Active Lens PV (${lTag})</th></tr>`;
      const csvRows = [`${optBCsvHeader},SS0_NetDebt_B${iso},Policy_NetDebt_B${iso},Debt_Retired_B${iso},"ActiveLens_${activeLens}_B${iso}"`];
      YEARS.forEach((_, i) => {
        const dPolCapped = Math.min(2.50 * LAct.gdpActB[i], Math.max(0.0, LAct.debtActB[i]));
        const dRed = LAct.debtBaseB[i] - dPolCapped;
        csvRows.push(`${optBCsvPrefix(i)},${LAct.debtBaseB[i].toFixed(2)},${dPolCapped.toFixed(2)},${dRed.toFixed(2)},${lensCurveAct[i].toFixed(3)}`);
      });
      tbody.innerHTML = YEARS.map((y, i) => {
        if (!sampleYrs.includes(y)) return "";
        const isMark = (i === effIdx);
        const dPolCapped = Math.min(2.50 * LAct.gdpActB[i], Math.max(0.0, LAct.debtActB[i]));
        const dRed = LAct.debtBaseB[i] - dPolCapped;
        const pctD = LAct.debtBaseB[i] > 0.1 ? (100.0 * dRed / LAct.debtBaseB[i]) : 0.0;
        return `<tr ${isMark ? 'style="background:#eef6f4;font-weight:700;"' : ""}>
          <td><strong>${ltfmCtx.shiftYr(y)}${isMark ? " ★" : ""}</strong></td>
          <td>${sym}${LAct.debtBaseB[i].toFixed(1)}B</td>
          <td><strong>${sym}${dPolCapped.toFixed(1)}B</strong></td>
          <td class="${dRed >= -1e-4 ? "pos-txt" : "neg-txt"}">${fmtSignedB(dRed, 1)}</td>
          <td class="${LAct.cumObegalAllB[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.cumObegalAllB[i], 1)}</td>
          <td class="${pctD >= 100 ? "pos-txt" : (pctD >= 0 ? "mir-txt" : "neg-txt")}">${dPolCapped <= 0.5 ? "Debt-Free" : ((pctD >= 0 ? "+" : "") + pctD.toFixed(1) + "%")}</td>
          <td style="color:#475569;">${fmtSignedB(lensCurveAct[i], 1)}</td>
        </tr>`;
      }).join("");
      lastExportCSV = csvRows.join("\n");
      lastExportName = `Table_PolicyMirage_VsTotalDebt_${activeProfile}_${ltfmCtx.shiftYr(YEARS[effIdx])}.csv`;
    } else {
      const baseColHdr = (ltfmCtx.isNz && !ltfmCtx.isCanon2025) ? `${ltfmCtx.shortLabel} Base Debt (% GDP)` : `${ltfmCtx.baseShortTag} LTFM Debt (% GDP)`;
      thead.innerHTML = `<tr><th>Year</th><th>${baseColHdr}</th><th>Active Set Debt (% GDP)</th><th>${refLabel} Debt</th><th>Annual OBEGAL Delta</th><th>Annual Welfare Flow</th><th>Active Lens Trajectory (${lTag})</th></tr>`;
      const csvRows = [`${optBCsvHeader},"Counterfactual_${refLabel.replace(/\s+/g,"_")}_PctGDP",Annual_Welfare_B${iso},"ActiveLens_${activeLens}_B${iso}"`];
      YEARS.forEach((_, i) => {
        csvRows.push(`${optBCsvPrefix(i)},${LMir.debtShock[i].toFixed(2)},${LAct.welfareFlowB[i].toFixed(3)},${lensCurveAct[i].toFixed(3)}`);
      });
      tbody.innerHTML = YEARS.map((y, i) => {
        if (!sampleYrs.includes(y)) return "";
        const isMark = (i === effIdx);
        return `<tr ${isMark ? 'style="background:#eef6f4;font-weight:700;"' : ""}>
          <td><strong>${ltfmCtx.shiftYr(y)}${isMark ? " ★" : ""}</strong></td>
          <td>${LAct.debtBase[i].toFixed(1)}%</td>
          <td>${LAct.debtShock[i].toFixed(1)}%</td>
          <td>${LMir.debtShock[i].toFixed(1)}%</td>
          <td class="${LAct.obegalCurrB[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.obegalCurrB[i])}</td>
          <td class="${LAct.welfareFlowB[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.welfareFlowB[i])}</td>
          <td class="${lensCurveAct[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(lensCurveAct[i])}</td>
        </tr>`;
      }).join("");
      lastExportCSV = csvRows.join("\n");
      lastExportName = `Table_PolicyMirage_Trajectory_${activeProfile}_${activeLens}_${ltfmCtx.shiftYr(YEARS[effIdx])}.csv`;
    }
  }

  function drawDebtGdpLevelPanel(ctx, x0, y0, w, h, yrs, LAct, isZoom, effIdx, hasPolicy) {
    const ltfmCtx = getActiveLtfmDisplayCtx(LAct);
    const maxYr = isZoom ? 2045 : 2065;
    const idxs = yrs.map((y, i) => y <= maxYr ? i : -1).filter(i => i >= 0);
    const bSub = idxs.map(i => LAct.debtBase[i]);
    const fSub = idxs.map(i => Math.min(250.0, Math.max(0.0, LAct.debtFixedGdpPct[i])));
    const aSub = idxs.map(i => Math.min(250.0, Math.max(0.0, LAct.debtShock[i])));
    const allVals = (hasPolicy ? [...bSub, ...fSub, ...aSub] : bSub).concat(ltfmCtx.pre6DebtPct);
    const yMax = Math.max(100.0, Math.max(...allVals) * 1.14);
    const yMin = Math.min(0.0, Math.min(...allVals) * 1.12);
    const span = Math.max(10.0, yMax - yMin);

    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1; ctx.strokeRect(x0, y0, w, h);
    const xOf = y => x0 + ((y - 2017) / (maxYr - 2017)) * w;
    const yOf = v => y0 + (1.0 - (v - yMin) / span) * h;
    drawPreEraRunUpBand(ctx, x0, y0, w, h, xOf, yOf, ltfmCtx, ltfmCtx.pre6DebtPct, "#475569");

    // Horizontal reference gridlines + 0% floor when net-asset territory (<0%) is reached
    ctx.strokeStyle = "#f1f5f9"; ctx.lineWidth = 1;
    [30, 60, 90, 120, 150, 200, 250].filter(v => v > yMin + 4 && v < yMax - 4).forEach(v => {
      const gy = yOf(v);
      ctx.beginPath(); ctx.moveTo(x0, gy); ctx.lineTo(x0 + w, gy); ctx.stroke();
    });
    if (yMin < 0) {
      ctx.strokeStyle = "#94a3b8"; ctx.lineWidth = 1; ctx.setLineDash([3, 3]);
      ctx.beginPath(); ctx.moveTo(x0, yOf(0)); ctx.lineTo(x0 + w, yOf(0)); ctx.stroke();
      ctx.setLineDash([]);
    }

    const endSaved = bSub[bSub.length - 1] - aSub[aSub.length - 1];
    const actCol = !hasPolicy ? "#0f705c" : (endSaved >= -1e-4 ? "#0f705c" : "#b91c1c");

    // Shaded wedge: Numerator effect (SS0 -> Fixed-GDP) + Denominator growth effect (Fixed-GDP -> Endogenous Y_t)
    if (hasPolicy) {
      const endNumBad = (fSub[fSub.length - 1] > bSub[bSub.length - 1]);
      const endDenBad = (LAct.gdpDeltaPct[idxs[idxs.length - 1]] < 0.0);
      // Band 1: Fiscal Debt Numerator Wedge (SS0 <-> Fixed-Y0)
      ctx.fillStyle = endNumBad ? "rgba(185, 28, 28, 0.14)" : "rgba(15, 112, 92, 0.13)";
      ctx.beginPath();
      idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(bSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      for (let k = idxs.length - 1; k >= 0; k--) ctx.lineTo(xOf(yrs[idxs[k]]), yOf(fSub[k]));
      ctx.closePath(); ctx.fill();
      // Band 2: Real-GDP Denominator Wedge (Fixed-Y0 <-> Endog Dt/Yt)
      ctx.fillStyle = endDenBad ? "rgba(217, 119, 6, 0.24)" : "rgba(2, 132, 199, 0.18)";
      ctx.beginPath();
      idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(fSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      for (let k = idxs.length - 1; k >= 0; k--) ctx.lineTo(xOf(yrs[idxs[k]]), yOf(aSub[k]));
      ctx.closePath(); ctx.fill();
    }

    // Active Horizon vertical marker
    const markYr = yrs[effIdx];
    if (markYr <= maxYr) {
      const mx = xOf(markYr);
      ctx.strokeStyle = "#3d1f5c"; ctx.lineWidth = 1.25; ctx.setLineDash([3, 3]);
      ctx.beginPath(); ctx.moveTo(mx, y0); ctx.lineTo(mx, y0 + h); ctx.stroke();
      ctx.setLineDash([]);
    }

    // 1. SS0 Table 21 LTFM Baseline (Dashed Slate)
    ctx.strokeStyle = "#475569"; ctx.lineWidth = 2.1; ctx.setLineDash([5, 3]);
    ctx.beginPath();
    idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(bSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
    ctx.stroke(); ctx.setLineDash([]);

    // 2. Fixed-GDP Numerator-Only D_t(u)/Y_0(t) (Dotted Sky Blue)
    if (hasPolicy) {
      ctx.strokeStyle = "#0284c7"; ctx.lineWidth = 1.9; ctx.setLineDash([2.5, 2.5]);
      ctx.beginPath();
      idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(fSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      ctx.stroke(); ctx.setLineDash([]);

      // 3. Full Endogenous Option B D_t(u)/Y_t(u) (Solid Teal/Crimson)
      ctx.strokeStyle = actCol; ctx.lineWidth = 2.8;
      ctx.beginPath();
      idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(aSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      ctx.stroke();
    }

    // Mark Terminal Goal Achievement Dot (0% Debt Extinguished or Prudent Anchor) on Panel A/B if achieved within chart window
    if (hasPolicy) {
      const goalYr = (LAct.insolvencyYear && LAct.insolvencyYear <= maxYr) ? LAct.insolvencyYear : ((LAct.zeroDebtYear && LAct.zeroDebtYear <= maxYr) ? LAct.zeroDebtYear : ((LAct.prudentGoalYear && LAct.prudentGoalYear <= maxYr) ? LAct.prudentGoalYear : null));
      if (goalYr !== null) {
        const gi = yrs.indexOf(goalYr);
        if (gi >= 0) {
          const gx = xOf(goalYr), gy = yOf(Math.min(250.0, Math.max(0.0, LAct.debtShock[gi])));
          ctx.fillStyle = (LAct.insolvencyYear === goalYr) ? "#b91c1c" : ((LAct.zeroDebtYear === goalYr) ? "#d97706" : "#0f705c");
          ctx.beginPath(); ctx.arc(gx, gy, 4.8, 0, Math.PI * 2); ctx.fill();
          ctx.font = "bold 9.3px sans-serif";
          const alR = gx > x0 + w * 0.56;
          ctx.textAlign = alR ? "right" : "left";
          const dGoalYr = ltfmCtx.shiftYr(goalYr);
          const gTxt = (LAct.insolvencyYear === goalYr)
            ? `250% Insolvency Cap (${dGoalYr})`
            : ((LAct.zeroDebtYear === goalYr) ? `0% Debt Goal (${dGoalYr} · Capped)` : `<=${LAct.prudentTargetPct.toFixed(0)}% Goal (${dGoalYr})`);
          ctx.fillText(gTxt, gx + (alR ? -7 : 7), Math.min(y0 + h - 8, gy + 13));
        }
      }
    }

    // Terminal / Yr-60 annotation badge in Panel A (2023-2065)
    if (!isZoom) {
      const endY = aSub[aSub.length - 1];
      const pyEnd = Math.max(y0 + 28, Math.min(y0 + h - 10, yOf(endY)));
      ctx.fillStyle = hasPolicy ? actCol : "#334155";
      ctx.font = "bold 9.6px sans-serif";
      ctx.textAlign = "right";
      const lbl60 = hasPolicy
        ? `${ltfmCtx.yEnd}: ${endY.toFixed(1)}% (Yr 60: ${LAct.debtYr60Pct.toFixed(1)}%)`
        : `${ltfmCtx.baseShortTag} ${ltfmCtx.yEnd}: ${bSub[bSub.length - 1].toFixed(1)}% (Yr 60: ${LAct.debtBaseYr60Pct.toFixed(1)}%)`;
      ctx.fillText(lbl60, x0 + w - 7, pyEnd - 6);
    } else if (hasPolicy) {
      // Detect crossover vs. SS0 on Zoom panel with exact linear interpolation & quadrant placement
      for (let k = 2; k < aSub.length; k++) {
        if ((aSub[1] > bSub[1] + 0.05 && aSub[k] <= bSub[k]) || (aSub[1] < bSub[1] - 0.05 && aSub[k] >= bSub[k])) {
          const dPrev = aSub[k - 1] - bSub[k - 1], dCurr = aSub[k] - bSub[k];
          const frac = (Math.abs(dPrev - dCurr) > 1e-9 && dPrev * dCurr <= 0) ? (dPrev / (dPrev - dCurr)) : 1.0;
          const xCrossYr = yrs[idxs[k - 1]] + frac * (yrs[idxs[k]] - yrs[idxs[k - 1]]);
          const yCrossVal = aSub[k - 1] + frac * (aSub[k] - aSub[k - 1]);
          const aPts = idxs.map((ii, kk) => ({ x: xOf(yrs[ii]), y: yOf(aSub[kk]) }));
          const bPts = idxs.map((ii, kk) => ({ x: xOf(yrs[ii]), y: yOf(bSub[kk]) }));
          drawSmartCrossoverCallout(ctx, {
            cx: xOf(xCrossYr), cy: yOf(yCrossVal),
            label: `Crossover (${Math.round(ltfmCtx.shiftYr(xCrossYr))})`,
            dotCol: actCol, textCol: "#16202a", font: "bold 9.6px sans-serif", dotR: 4.5,
            x0, y0, w, h, kIdx: k, legendTopH: 20,
            seriesPts: [aPts, bPts, idxs.map((ii, kk) => ({ x: xOf(yrs[ii]), y: yOf(fSub[kk]) }))]
          });
          break;
        }
      }
    }

    // Legend top-left
    ctx.font = "bold 9.2px sans-serif"; ctx.textAlign = "left";
    ctx.fillStyle = "#475569"; ctx.fillRect(x0 + 7, y0 + 8, 11, 2.5);
    ctx.fillStyle = "#334155"; ctx.fillText(ltfmCtx.dashedLegendLbl, x0 + 21, y0 + 11.5);
    if (hasPolicy) {
      ctx.fillStyle = "#0284c7"; ctx.fillRect(x0 + 143, y0 + 8, 11, 2.5);
      ctx.fillStyle = "#0369a1"; ctx.fillText("Dotted: Fixed Y0 (Dt/Y0)", x0 + 157, y0 + 11.5);
      ctx.fillStyle = actCol; ctx.fillRect(x0 + 291, y0 + 8, 11, 3);
      ctx.fillStyle = "#1e293b"; ctx.fillText("Solid: Endog. Dt/Yt", x0 + 305, y0 + 11.5);
    }

    ctx.fillStyle = "#0f293a"; ctx.font = "bold 11.6px sans-serif"; ctx.textAlign = "center";
    ctx.fillText(isZoom ? `B. ${ltfmCtx.yPreStart}–${ltfmCtx.yZoomEnd} Run-Up, Stern-Kick & Harvest Zoom (% GDP)` : `A. ${ltfmCtx.yPreStart}–${ltfmCtx.yEnd} Run-Up & ${ltfmCtx.shortLabel} Debt-to-GDP Trajectory (% GDP)`, x0 + w / 2, y0 - 10);

    ctx.fillStyle = "#64748b"; ctx.font = "10.2px sans-serif";
    (isZoom ? [2018, 2023, 2027, 2031, 2035, 2040, 2045] : [2018, 2023, 2028, 2035, 2045, 2055, 2065]).filter(y => y <= maxYr).forEach(y => ctx.fillText(String(ltfmCtx.shiftYr(y)), xOf(y), y0 + h + 15));
    ctx.textAlign = "right";
    const yTicks = [yMin < -5 ? Math.round(yMin * 0.75) : 0, Math.round(0.45 * yMax), Math.round(0.88 * yMax)];
    yTicks.forEach(v => ctx.fillText(`${v}%`, x0 - 5, yOf(v) + 3.5));
  }

  function drawDoubleEntryDecompPanel(ctx, x0, y0, w, h, yrs, LAct, effIdx, sym, hasPolicy) {
    const ltfmCtx = getActiveLtfmDisplayCtx(LAct);
    const wPre = 92, gutter = 64;
    drawPreEraObegalMiniPanel(ctx, x0, y0, wPre, h, ltfmCtx);
    x0 = x0 + wPre + gutter;
    w  = w - wPre - gutter;
    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1; ctx.strokeRect(x0, y0, w, h);

    const dpArr  = LAct.directPrimCurrB;
    const txArr  = LAct.macroTaxCurrB;
    const intArr = LAct.intSavedCurrB;
    const totArr = LAct.obegalCurrB;
    const cumArr = LAct.cumObegalAllB;

    const maxF = Math.max(1.2, Math.max(
      ...totArr.map(Math.abs),
      ...yrs.map((_, i) => Math.abs(Math.max(0, dpArr[i]) + Math.max(0, txArr[i]) + Math.max(0, intArr[i]))),
      ...yrs.map((_, i) => Math.abs(Math.min(0, dpArr[i]) + Math.min(0, txArr[i]) + Math.min(0, intArr[i])))
    ) * 1.22);
    const maxCum = Math.max(5.0, Math.max(...cumArr.map(Math.abs)) * 1.22);

    const xOf  = y => x0 + ((y - 2023) / (2065 - 2023)) * w;
    const yOf  = v => y0 + (0.5 - v / (2 * maxF)) * h;
    const yOfC = c => y0 + (0.5 - c / (2 * maxCum)) * h;

    const mx = xOf(yrs[effIdx]);
    if (effIdx < yrs.length - 1) {
      ctx.fillStyle = "rgba(148, 163, 184, 0.10)";
      ctx.fillRect(mx, y0 + 1, x0 + w - mx - 1, h - 2);
    }

    // Zero axis
    const yZero = yOf(0);
    ctx.strokeStyle = "#1e293b"; ctx.lineWidth = 1.1;
    ctx.beginPath(); ctx.moveTo(x0, yZero); ctx.lineTo(x0 + w, yZero); ctx.stroke();

    // Stacked Double-Entry OBEGAL channels: Direct Primary Cash (Teal/Amber), Macro Tax Buoyancy (Sky Blue), Sovereign Interest Saved (Plum)
    const bw = (w / yrs.length) * 0.58;
    const colsPos = ["rgba(15, 112, 92, 0.62)", "rgba(2, 132, 199, 0.65)", "rgba(124, 58, 237, 0.60)"];
    const colsNeg = ["rgba(217, 119, 6, 0.64)", "rgba(185, 28, 28, 0.58)", "rgba(153, 27, 27, 0.55)"];
    yrs.forEach((y, i) => {
      const parts = [dpArr[i], txArr[i], intArr[i]];
      let posAcc = 0.0, negAcc = 0.0;
      parts.forEach((v, k) => {
        if (Math.abs(v) < 1e-6) return;
        if (v >= 0) {
          const yTopS = yOf(posAcc + v), yBotS = yOf(posAcc);
          ctx.fillStyle = colsPos[k];
          ctx.fillRect(xOf(y) - bw / 2, yTopS, bw, Math.max(1, yBotS - yTopS));
          posAcc += v;
        } else {
          const yTopS = yOf(negAcc), yBotS = yOf(negAcc + v);
          ctx.fillStyle = colsNeg[k];
          ctx.fillRect(xOf(y) - bw / 2, yTopS, bw, Math.max(1, yBotS - yTopS));
          negAcc += v;
        }
      });
    });

    // Net Annual OBEGAL envelope (Solid Dark Slate) & Cumulative OBEGAL Debt Paydown (Dashed Emerald/Crimson on Right Axis)
    if (hasPolicy) {
      ctx.strokeStyle = "#0f172a"; ctx.lineWidth = 2.0;
      ctx.beginPath();
      yrs.forEach((y, i) => { const px = xOf(y), py = yOf(totArr[i]); i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      ctx.stroke();

      const cCol = cumArr[effIdx] >= 0 ? "#047857" : "#b91c1c";
      ctx.strokeStyle = cCol; ctx.lineWidth = 2.7; ctx.setLineDash([6, 3]);
      ctx.beginPath();
      yrs.forEach((y, i) => { const px = xOf(y), py = yOfC(cumArr[i]); i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      ctx.stroke(); ctx.setLineDash([]);

      const cyH = yOfC(cumArr[effIdx]);
      ctx.fillStyle = cCol;
      ctx.beginPath(); ctx.arc(mx, cyH, 4.8, 0, Math.PI * 2); ctx.fill();
    }

    // Horizon vertical marker
    ctx.strokeStyle = "#3d1f5c"; ctx.lineWidth = 1.3; ctx.setLineDash([4, 3]);
    ctx.beginPath(); ctx.moveTo(mx, y0); ctx.lineTo(mx, y0 + h); ctx.stroke();
    ctx.setLineDash([]);

    // Inline legend strip top-left (sized cleanly for 734px post-onset panel)
    const lgY = y0 + 12;
    ctx.font = "bold 9.0px sans-serif"; ctx.textAlign = "left";
    ctx.fillStyle = "rgba(15, 112, 92, 0.75)"; ctx.fillRect(x0 + 8, lgY - 6, 9, 8);
    ctx.fillStyle = "#1e293b"; ctx.fillText("Direct Primary Δ", x0 + 20, lgY);
    ctx.fillStyle = "rgba(2, 132, 199, 0.78)"; ctx.fillRect(x0 + 120, lgY - 6, 9, 8);
    ctx.fillText("Tax Buoyancy (τ·ΔYt)", x0 + 132, lgY);
    ctx.fillStyle = "rgba(124, 58, 237, 0.75)"; ctx.fillRect(x0 + 260, lgY - 6, 9, 8);
    ctx.fillText("Interest Saved", x0 + 272, lgY);
    ctx.fillStyle = "#0f172a"; ctx.fillRect(x0 + 368, lgY - 4, 12, 2.5);
    ctx.fillText("Solid: Policy ΔOBEGAL/yr", x0 + 384, lgY);
    ctx.fillStyle = "#047857"; ctx.fillRect(x0 + 534, lgY - 4, 12, 2.5);
    ctx.fillText("Dashed (R): Cumul. ΔOBEGAL", x0 + 550, lgY);

    // Left & Right Y-axis ticks
    ctx.fillStyle = "#64748b"; ctx.font = "9.9px sans-serif"; ctx.textAlign = "right";
    [-maxF * 0.8, 0, maxF * 0.8].forEach(v => ctx.fillText((v > 0 ? "+" : (v < 0 ? "-" : "")) + sym + Math.abs(v).toFixed(maxF < 15 ? 1 : 0) + "B/y", x0 - 5, yOf(v) + 3.5));
    ctx.fillStyle = "#047857"; ctx.textAlign = "left";
    [-maxCum * 0.8, 0, maxCum * 0.8].forEach(c => ctx.fillText((c > 0 ? "+" : (c < 0 ? "-" : "")) + sym + Math.abs(c).toFixed(0) + "B", x0 + w + 4, yOfC(c) + 3.5));

    ctx.fillStyle = "#0f293a"; ctx.font = "bold 11.3px sans-serif"; ctx.textAlign = "center";
    const obAtH = totArr[effIdx], cumAtH = cumArr[effIdx];
    ctx.fillText(`C. ${ltfmCtx.yStart}–${ltfmCtx.yEnd} Policy ΔOBEGAL vs. ${ltfmCtx.baseShortTag} (Left: ${fmtSignedB(obAtH)}/yr @ ${ltfmCtx.shiftYr(yrs[effIdx])}) & Cumul. Paydown (Right: ${fmtSignedB(cumAtH, 1)})`, x0 + w / 2, y0 - 10);
    ctx.fillStyle = "#64748b"; ctx.font = "10.2px sans-serif";
    [2023, 2028, 2033, 2040, 2048, 2056, 2065].forEach(y => ctx.fillText(String(ltfmCtx.shiftYr(y)), xOf(y), y0 + h + 15));
  }

  function drawDebtLevelComparePanel(ctx, x0, y0, w, h, yrs, baseArr, actArr, isZoom, effIdx, sym, mode, hasPolicy) {
    const ltfmCtx = getActiveLtfmDisplayCtx();
    const maxYr = isZoom ? 2045 : 2065;
    const idxs = yrs.map((y, i) => y <= maxYr ? i : -1).filter(i => i >= 0);
    const bSub = idxs.map(i => baseArr[i]);
    const aSub = idxs.map(i => actArr[i]);
    const pre6ScaleArr = ltfmCtx.pre6DebtPct.map((dp, kk) => baseArr[0] * (dp / Math.max(1.0, ltfmCtx.pre6DebtPct[6])) * Math.pow(1.0 + ltfmCtx.pre6GdpGrowthYr, kk - 6));
    const yTop = Math.max(5.0, Math.max(...bSub, ...aSub, ...pre6ScaleArr) * 1.18);
    const yMin = Math.min(0.0, Math.min(...bSub, ...aSub, ...pre6ScaleArr) * 1.15);
    const span = Math.max(5.0, yTop - yMin);

    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1; ctx.strokeRect(x0, y0, w, h);
    const xOf = y => x0 + ((y - 2017) / (maxYr - 2017)) * w;
    const yOf = v => y0 + (1.0 - (v - yMin) / span) * h;
    drawPreEraRunUpBand(ctx, x0, y0, w, h, xOf, yOf, ltfmCtx, pre6ScaleArr, "#475569");

    // Subtle horizontal gridlines
    ctx.strokeStyle = "#f1f5f9"; ctx.lineWidth = 1;
    [0.25, 0.50, 0.75].forEach(fr => {
      const gy = y0 + (1.0 - fr) * h;
      ctx.beginPath(); ctx.moveTo(x0, gy); ctx.lineTo(x0 + w, gy); ctx.stroke();
    });
    if (yMin < 0) {
      ctx.strokeStyle = "#94a3b8"; ctx.lineWidth = 1; ctx.setLineDash([3, 3]);
      ctx.beginPath(); ctx.moveTo(x0, yOf(0)); ctx.lineTo(x0 + w, yOf(0)); ctx.stroke();
      ctx.setLineDash([]);
    }

    const endSaved = bSub[bSub.length - 1] - aSub[aSub.length - 1];
    const actCol = !hasPolicy ? "#0f705c" : (endSaved >= -1e-4 ? "#0f705c" : "#b91c1c");

    // Shaded wedge between SS0 Baseline Debt/Interest and Active Policy Debt/Interest
    if (hasPolicy) {
      ctx.fillStyle = endSaved >= 0 ? "rgba(15, 112, 92, 0.13)" : "rgba(185, 28, 28, 0.12)";
      ctx.beginPath();
      idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(bSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      for (let k = idxs.length - 1; k >= 0; k--) ctx.lineTo(xOf(yrs[idxs[k]]), yOf(aSub[k]));
      ctx.closePath(); ctx.fill();
    }

    // Active Horizon vertical marker
    const markYr = yrs[effIdx];
    if (markYr <= maxYr) {
      const mx = xOf(markYr);
      ctx.strokeStyle = "#3d1f5c"; ctx.lineWidth = 1.25; ctx.setLineDash([3, 3]);
      ctx.beginPath(); ctx.moveTo(mx, y0); ctx.lineTo(mx, y0 + h); ctx.stroke();
      ctx.setLineDash([]);
    }

    // SS0 LTFM Baseline Curve (Dashed Slate)
    ctx.strokeStyle = "#475569"; ctx.lineWidth = 2.2; ctx.setLineDash([5, 3]);
    ctx.beginPath();
    idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(bSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
    ctx.stroke(); ctx.setLineDash([]);

    // Active Policy Curve (Solid Green or Crimson)
    if (hasPolicy) {
      ctx.strokeStyle = actCol; ctx.lineWidth = 2.8;
      ctx.beginPath();
      idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(aSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      ctx.stroke();
    }

    // Detect debt/interest crossover vs. SS0 with exact interpolation & quadrant placement
    for (let k = 3; k < aSub.length; k++) {
      if ((aSub[2] > bSub[2] + 0.02 && aSub[k] <= bSub[k]) || (aSub[2] < bSub[2] - 0.02 && aSub[k] >= bSub[k])) {
        const dPrev = aSub[k - 1] - bSub[k - 1], dCurr = aSub[k] - bSub[k];
        const frac = (Math.abs(dPrev - dCurr) > 1e-9 && dPrev * dCurr <= 0) ? (dPrev / (dPrev - dCurr)) : 1.0;
        const xCrossYr = yrs[idxs[k - 1]] + frac * (yrs[idxs[k]] - yrs[idxs[k - 1]]);
        const yCrossVal = aSub[k - 1] + frac * (aSub[k] - aSub[k - 1]);
        const aPts = idxs.map((ii, kk) => ({ x: xOf(yrs[ii]), y: yOf(aSub[kk]) }));
        const bPts = idxs.map((ii, kk) => ({ x: xOf(yrs[ii]), y: yOf(bSub[kk]) }));
        drawSmartCrossoverCallout(ctx, {
          cx: xOf(xCrossYr), cy: yOf(yCrossVal),
          label: `Below ${ltfmCtx.baseShortTag} (${Math.round(ltfmCtx.shiftYr(xCrossYr))})`,
          dotCol: actCol, textCol: "#16202a", font: "bold 9.8px sans-serif", dotR: 4.6,
          x0, y0, w, h, kIdx: k, legendTopH: 20,
          seriesPts: [aPts, bPts]
        });
        break;
      }
    }

    // Legend top-left
    ctx.fillStyle = "#475569"; ctx.fillRect(x0 + 8, y0 + 8, 12, 2.5);
    ctx.fillStyle = "#334155"; ctx.font = "bold 9.5px sans-serif"; ctx.textAlign = "left";
    ctx.fillText(mode === "service" ? `Dashed: ${ltfmCtx.baseShortTag} Debt Service` : `Dashed: ${ltfmCtx.baseShortTag} Total Debt`, x0 + 24, y0 + 12);
    if (hasPolicy) {
      ctx.fillStyle = actCol; ctx.fillRect(x0 + 196, y0 + 8, 12, 3);
      ctx.fillStyle = "#1e293b";
      ctx.fillText(mode === "service" ? "Solid: Policy Debt Service" : "Solid: Policy Total Debt", x0 + 212, y0 + 12);
    }

    const uSuf = mode === "service" ? `${sym}B/yr` : `${sym}B`;
    ctx.fillStyle = "#0f293a"; ctx.font = "bold 11.6px sans-serif"; ctx.textAlign = "center";
    if (mode === "service") {
      ctx.fillText(isZoom ? `B. ${ltfmCtx.yPreStart}–${ltfmCtx.yZoomEnd} Annual Debt Service Zoom (${uSuf})` : `A. ${ltfmCtx.yPreStart}–${ltfmCtx.yEnd} Annual Sovereign Debt Service: ${ltfmCtx.baseShortTag} vs. Policy (${uSuf})`, x0 + w / 2, y0 - 10);
    } else {
      ctx.fillText(isZoom ? `B. ${ltfmCtx.yPreStart}–${ltfmCtx.yZoomEnd} Sovereign Debt Stock Zoom (${uSuf})` : `A. ${ltfmCtx.yPreStart}–${ltfmCtx.yEnd} Total Sovereign Debt Level: ${ltfmCtx.baseShortTag} vs. Policy (${uSuf})`, x0 + w / 2, y0 - 10);
    }

    ctx.fillStyle = "#64748b"; ctx.font = "10.2px sans-serif";
    (isZoom ? [2018, 2023, 2027, 2031, 2035, 2040, 2045] : [2018, 2023, 2028, 2035, 2045, 2055, 2065]).filter(y => y <= maxYr).forEach(y => ctx.fillText(String(ltfmCtx.shiftYr(y)), xOf(y), y0 + h + 15));
    ctx.textAlign = "right";
    [yMin < -5 ? yMin * 0.75 : 0, 0.5 * yTop, 0.9 * yTop].forEach(v => {
      const dec = yTop < 25 ? 1 : 0;
      ctx.fillText((v < 0 ? "-" : "") + `${sym}${Math.abs(v).toFixed(dec)}B`, x0 - 5, yOf(v) + 3.5);
    });
  }

  function drawImpactVsDebtBenchmarkPanel(ctx, x0, y0, w, h, yrs, LAct, lensCurveAct, effIdx, sym, mode, hasPolicy) {
    const ltfmCtx = getActiveLtfmDisplayCtx(LAct);
    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1; ctx.strokeRect(x0, y0, w, h);

    const isServ  = (mode === "service");
    const refSS0  = isServ ? LAct.debtServBaseB : LAct.debtBaseB;
    const refPol  = isServ ? LAct.debtServActB  : LAct.debtActB.map((v, ii) => Math.min(2.50 * LAct.gdpActB[ii], Math.max(0, v)));
    const pre6Bench = ltfmCtx.pre6DebtPct.map((dp, kk) => refSS0[0] * (dp / Math.max(1.0, ltfmCtx.pre6DebtPct[6])) * Math.pow(1.0 + ltfmCtx.pre6GdpGrowthYr, kk - 6));
    const polLine = isServ ? LAct.welfareFlowB : refSS0.map((d0, ii) => d0 - refPol[ii]);
    const polBars = isServ ? LAct.obegalCurrB  : LAct.cumObegalAllB;

    const maxPos = Math.max(5.0, Math.max(...polLine, ...polBars, ...refSS0, ...refPol, ...pre6Bench, 0) * 1.15);
    const minNeg = Math.min(-2.0, Math.min(...polLine, ...polBars, ...refPol, 0) * 1.18);
    const span   = Math.max(1.0, maxPos - minNeg);

    const xOf = y => x0 + ((y - 2017) / (2065 - 2017)) * w;
    const yOf = v => y0 + (1.0 - (v - minNeg) / span) * h;
    drawPreEraRunUpBand(ctx, x0, y0, w, h, xOf, yOf, ltfmCtx, pre6Bench, "#475569");

    const mx = xOf(yrs[effIdx]);
    if (effIdx < yrs.length - 1) {
      ctx.fillStyle = "rgba(148, 163, 184, 0.10)";
      ctx.fillRect(mx, y0 + 1, x0 + w - mx - 1, h - 2);
    }

    // Zero baseline
    ctx.strokeStyle = "#1e293b"; ctx.lineWidth = 1.15;
    ctx.beginPath(); ctx.moveTo(x0, yOf(0)); ctx.lineTo(x0 + w, yOf(0)); ctx.stroke();

    // Fiscal cash bars (Annual OBEGAL or Cumulative OBEGAL)
    const bw = (w / 49.0) * 0.56;
    yrs.forEach((y, i) => {
      const v = polBars[i];
      const py = yOf(v), pz = yOf(0);
      const inWin = (i <= effIdx);
      ctx.fillStyle = v >= 0
        ? (inWin ? "rgba(22, 128, 74, 0.46)" : "rgba(22, 128, 74, 0.18)")
        : (inWin ? "rgba(217, 119, 6, 0.48)" : "rgba(217, 119, 6, 0.18)");
      ctx.fillRect(xOf(y) - bw / 2, Math.min(py, pz), bw, Math.max(1, Math.abs(py - pz)));
    });

    // SS0 Debt Service / Total Debt Hurdle Curve (Dashed Slate)
    ctx.strokeStyle = "#475569"; ctx.lineWidth = 2.0; ctx.setLineDash([5, 3]);
    ctx.beginPath();
    yrs.forEach((y, i) => { const px = xOf(y), py = yOf(refSS0[i]); i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
    ctx.stroke(); ctx.setLineDash([]);

    // Active Policy Debt Service / Total Debt Hurdle Curve (Dotted Plum)
    if (hasPolicy) {
      ctx.strokeStyle = "#7c3aed"; ctx.lineWidth = 2.2; ctx.setLineDash([3, 3]);
      ctx.beginPath();
      yrs.forEach((y, i) => { const px = xOf(y), py = yOf(refPol[i]); i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      ctx.stroke(); ctx.setLineDash([]);
    }

    // Policy Gain / Loss Curve (Solid Teal or Crimson)
    const polCol = polLine[effIdx] >= 0 ? "#0f705c" : "#b91c1c";
    ctx.strokeStyle = polCol; ctx.lineWidth = 2.9;
    ctx.beginPath();
    yrs.forEach((y, i) => { const px = xOf(y), py = yOf(polLine[i]); i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
    ctx.stroke();

    // Mark exact Overtake / Coverage Crossover where Policy Gain >= Active Policy Debt Benchmark!
    for (let i = 2; i < yrs.length; i++) {
      if (hasPolicy && polLine[i - 1] < refPol[i - 1] && polLine[i] >= refPol[i] && refPol[i] > 0.05) {
        const dPrev = polLine[i - 1] - refPol[i - 1], dCurr = polLine[i] - refPol[i];
        const frac = (Math.abs(dPrev - dCurr) > 1e-9 && dPrev * dCurr <= 0) ? (dPrev / (dPrev - dCurr)) : 1.0;
        const xCrossYr = yrs[i - 1] + frac * (yrs[i] - yrs[i - 1]);
        const yCrossVal = polLine[i - 1] + frac * (polLine[i] - polLine[i - 1]);
        const tagTxt = isServ ? `Covers Debt Service (${Math.round(ltfmCtx.shiftYr(xCrossYr))})` : `Debt Reduction >= Net Debt (${Math.round(ltfmCtx.shiftYr(xCrossYr))})`;
        const pPts = yrs.map((yy, ii) => ({ x: xOf(yy), y: yOf(polLine[ii]) }));
        const rPts = yrs.map((yy, ii) => ({ x: xOf(yy), y: yOf(refPol[ii]) }));
        drawSmartCrossoverCallout(ctx, {
          cx: xOf(xCrossYr), cy: yOf(yCrossVal),
          label: tagTxt,
          dotCol: "#0f705c", textCol: "#064e3b", font: "bold 10.1px sans-serif", dotR: 5.0,
          x0, y0, w, h, kIdx: i, legendTopH: 20,
          seriesPts: [pPts, rPts]
        });
        break;
      }
    }

    // Horizon vertical marker
    ctx.strokeStyle = "#3d1f5c"; ctx.lineWidth = 1.3; ctx.setLineDash([4, 3]);
    ctx.beginPath(); ctx.moveTo(mx, y0); ctx.lineTo(mx, y0 + h); ctx.stroke();
    ctx.setLineDash([]);

    // Inline legend strip top-left
    const lgY = y0 + 12;
    ctx.font = "bold 9.6px sans-serif"; ctx.textAlign = "left";
    ctx.fillStyle = polCol; ctx.fillRect(x0 + 10, lgY - 4, 13, 3);
    ctx.fillStyle = "#16202a";
    ctx.fillText(isServ ? "Solid: Annual Welfare Flow ($B/y)" : "Solid: Net Debt Reduction vs SS0 ($B)", x0 + 27, lgY);
    ctx.fillStyle = "rgba(22, 128, 74, 0.55)"; ctx.fillRect(x0 + 226, lgY - 6, 10, 8);
    ctx.fillStyle = "#334155";
    ctx.fillText(isServ ? "Bars: Annual OBEGAL Cash" : "Bars: Cumul. OBEGAL Cash", x0 + 240, lgY);
    ctx.fillStyle = "#475569"; ctx.fillRect(x0 + 404, lgY - 4, 13, 2.5);
    ctx.fillText(isServ ? "Dashed: SS0 Annual Debt Service" : "Dashed: SS0 Total Debt Stock", x0 + 421, lgY);
    if (hasPolicy) {
      ctx.fillStyle = "#7c3aed"; ctx.fillRect(x0 + 622, lgY - 4, 13, 2.5);
      ctx.fillStyle = "#5b21b6";
      ctx.fillText(isServ ? "Dotted: Policy Annual Debt Service" : "Dotted: Policy Total Debt Stock", x0 + 639, lgY);
    }

    // Y-axis ticks (Single Unified Same-Unit Scale)
    const uLbl = isServ ? `${sym}B/y` : `${sym}B`;
    ctx.fillStyle = "#64748b"; ctx.font = "10px sans-serif"; ctx.textAlign = "right";
    [minNeg * 0.75, 0, maxPos * 0.45, maxPos * 0.85].forEach(v => {
      if (Math.abs(v) < 0.5 && v !== 0) return;
      const dec = maxPos < 25 ? 1 : 0;
      ctx.fillText((v > 0 ? "+" : (v < 0 ? "-" : "")) + sym + Math.abs(v).toFixed(dec) + (isServ ? "B/y" : "B"), x0 - 5, yOf(v) + 3.5);
    });

    const pAtH = polLine[effIdx], dAtH = refPol[effIdx], d0AtH = refSS0[effIdx];
    const dispH = ltfmCtx.shiftYr(yrs[effIdx]);
    ctx.fillStyle = "#0f293a"; ctx.font = "bold 11.8px sans-serif"; ctx.textAlign = "center";
    if (isServ) {
      ctx.fillText(`C. ${ltfmCtx.yPreStart}–${ltfmCtx.yEnd} Same-Scale (${uLbl}): Annual Policy Impact (${fmtSignedB(pAtH)}/yr @ ${dispH}) vs. Debt Service (Policy ${sym}${dAtH.toFixed(1)}B/yr | ${ltfmCtx.baseShortTag} ${sym}${d0AtH.toFixed(1)}B/yr)`, x0 + w / 2, y0 - 10);
    } else {
      ctx.fillText(`C. ${ltfmCtx.yPreStart}–${ltfmCtx.yEnd} Same-Scale (${uLbl}): Balance-Sheet Debt Retired (${fmtSignedB(pAtH, 0)} @ ${dispH}) vs. Net Debt (Policy ${sym}${dAtH.toFixed(0)}B | ${ltfmCtx.baseShortTag} ${sym}${d0AtH.toFixed(0)}B)`, x0 + w / 2, y0 - 10);
    }
    ctx.fillStyle = "#64748b"; ctx.font = "10.5px sans-serif";
    [2018, 2023, 2028, 2035, 2045, 2055, 2065].forEach(y => ctx.fillText(String(ltfmCtx.shiftYr(y)), xOf(y), y0 + h + 15));
  }

  function drawDebtPanel(ctx, x0, y0, w, h, yrs, LAct, LMir, isZoom, refLabel, refCol, effIdx) {
    const ltfmCtx = getActiveLtfmDisplayCtx(LAct);
    const maxYr = isZoom ? 2045 : 2065;
    const idxs = yrs.map((y, i) => y <= maxYr ? i : -1).filter(i => i >= 0);
    const dAct = idxs.map(i => LAct.debtShock[i] - LAct.debtBase[i]);
    const dMir = idxs.map(i => LMir.debtShock[i] - LMir.debtBase[i]);
    const yLim = Math.max(0.09, Math.max(...dAct.map(Math.abs), ...dMir.map(Math.abs)) * 1.25);

    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1; ctx.strokeRect(x0, y0, w, h);
    const xOf = y => x0 + ((y - 2017) / (maxYr - 2017)) * w;
    const yOf = v => y0 + (0.5 - v / (2 * yLim)) * h;
    drawPreEraRunUpBand(ctx, x0, y0, w, h, xOf, yOf, ltfmCtx, [0, 0, 0, 0, 0, 0, 0], "#64748b");

    ctx.strokeStyle = "#475569"; ctx.setLineDash([4, 3]);
    ctx.beginPath(); ctx.moveTo(x0, yOf(0)); ctx.lineTo(x0 + w, yOf(0)); ctx.stroke();
    ctx.setLineDash([]);

    // Reference / Counterfactual curve (dashed)
    ctx.strokeStyle = refCol; ctx.lineWidth = 2.1; ctx.setLineDash([5, 3]);
    ctx.beginPath();
    idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(dMir[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
    ctx.stroke(); ctx.setLineDash([]);

    // Active Horizon vertical marker
    const markYr = yrs[effIdx];
    if (markYr <= maxYr) {
      const mx = xOf(markYr);
      ctx.strokeStyle = "#3d1f5c"; ctx.lineWidth = 1.25; ctx.setLineDash([3, 3]);
      ctx.beginPath(); ctx.moveTo(mx, y0); ctx.lineTo(mx, y0 + h); ctx.stroke();
      ctx.setLineDash([]);
    }

    // Active curve (solid)
    const actCol = LAct.pv25 >= 0 ? "#0f705c" : "#b91c1c";
    ctx.strokeStyle = actCol; ctx.lineWidth = 2.8;
    ctx.beginPath();
    idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(dAct[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
    ctx.stroke();

    // Detect sign-flip Debt Crossover on BOTH Full Horizon & Zoom Panel
    for (let k = 3; k < dAct.length; k++) {
      if ((dAct[2] < 0 && dAct[k] >= 0) || (dAct[2] > 0 && dAct[k] <= 0)) {
        const dPrev = dAct[k - 1], dCurr = dAct[k];
        const frac = (Math.abs(dPrev - dCurr) > 1e-9 && dPrev * dCurr <= 0) ? (dPrev / (dPrev - dCurr)) : 1.0;
        const xCrossYr = yrs[idxs[k - 1]] + frac * (yrs[idxs[k]] - yrs[idxs[k - 1]]);
        const aPts = idxs.map((ii, kk) => ({ x: xOf(yrs[ii]), y: yOf(dAct[kk]) }));
        const zPts = idxs.map((ii) => ({ x: xOf(yrs[ii]), y: yOf(0) }));
        drawSmartCrossoverCallout(ctx, {
          cx: xOf(xCrossYr), cy: yOf(0),
          label: `Debt Crossover (${Math.round(ltfmCtx.shiftYr(xCrossYr))})`,
          dotCol: actCol, textCol: "#16202a", font: "bold 9.8px sans-serif", dotR: 4.8,
          x0, y0, w, h, kIdx: k, legendTopH: 20,
          seriesPts: [aPts, zPts]
        });
        break;
      }
    }

    // Mini Legend inside panel top-left
    ctx.fillStyle = actCol; ctx.fillRect(x0 + 8, y0 + 7, 12, 3);
    ctx.fillStyle = "#1e293b"; ctx.font = "bold 9.5px sans-serif"; ctx.textAlign = "left";
    ctx.fillText("Active Selection", x0 + 24, y0 + 11.5);
    ctx.fillStyle = refCol; ctx.fillRect(x0 + 122, y0 + 7, 12, 3);
    ctx.fillStyle = "#475569"; ctx.fillText(`Dashed: ${refLabel}`, x0 + 138, y0 + 11.5);

    ctx.fillStyle = "#0f293a"; ctx.font = "bold 11.8px sans-serif"; ctx.textAlign = "center";
    ctx.fillText(isZoom ? `B. ${ltfmCtx.yPreStart}–${ltfmCtx.yZoomEnd} Tactical Mirage / Incubation Crossover (pp GDP)` : `A. ${ltfmCtx.yPreStart}–${ltfmCtx.yEnd} Net Debt Wedge vs. ${ltfmCtx.shortLabel} Base (pp GDP)`, x0 + w / 2, y0 - 10);
    ctx.fillStyle = "#64748b"; ctx.font = "10.3px sans-serif";
    (isZoom ? [2018, 2023, 2027, 2031, 2035, 2040, 2045] : [2018, 2023, 2028, 2035, 2045, 2055, 2065]).filter(y => y <= maxYr).forEach(y => {
      ctx.fillText(String(ltfmCtx.shiftYr(y)), xOf(y), y0 + h + 15);
    });
    ctx.textAlign = "right";
    [-yLim * 0.8, 0, yLim * 0.8].forEach(v => {
      ctx.fillText((v >= 0 ? "+" : "") + v.toFixed(yLim < 1 ? 2 : 1), x0 - 5, yOf(v) + 3.5);
    });
  }
  function drawFlowsPanel(ctx, x0, y0, w, h, yrs, LAct, lensCurveAct, lensCurveGE, effIdx) {
    const ltfmCtx = getActiveLtfmDisplayCtx(LAct);
    const wPre = 92, gutter = 64;
    drawPreEraObegalMiniPanel(ctx, x0, y0, wPre, h, ltfmCtx);
    x0 = x0 + wPre + gutter;
    w  = w - wPre - gutter;
    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1; ctx.strokeRect(x0, y0, w, h);
    const maxF = Math.max(0.15, Math.max(...LAct.obegalCurrB.map(Math.abs), ...LAct.welfareFlowB.map(Math.abs)) * 1.25);
    const maxC = Math.max(0.20, Math.max(...lensCurveAct.map(Math.abs), ...lensCurveGE.map(Math.abs)) * 1.18);
    const scaleR = maxC / maxF;

    const xOf = y => x0 + ((y - 2023) / (2065 - 2023)) * w;
    const yOf = v => y0 + (0.5 - v / (2 * maxF)) * h;

    // Shade post-horizon tail lightly so the active evaluation window stands out visually
    const mx = xOf(yrs[effIdx]);
    if (effIdx < yrs.length - 1) {
      ctx.fillStyle = "rgba(148, 163, 184, 0.11)";
      ctx.fillRect(mx, y0 + 1, x0 + w - mx - 1, h - 2);
    }

    ctx.strokeStyle = "#1e293b"; ctx.lineWidth = 1.1;
    ctx.beginPath(); ctx.moveTo(x0, yOf(0)); ctx.lineTo(x0 + w, yOf(0)); ctx.stroke();

    // Annual Policy ΔOBEGAL bars
    const bw = (w / yrs.length) * 0.58;
    yrs.forEach((y, i) => {
      const v = LAct.obegalCurrB[i];
      const py = yOf(v), pz = yOf(0);
      const inWin = (i <= effIdx);
      ctx.fillStyle = v >= 0
        ? (inWin ? "rgba(22, 128, 74, 0.56)" : "rgba(22, 128, 74, 0.22)")
        : (inWin ? "rgba(217, 119, 6, 0.56)" : "rgba(217, 119, 6, 0.22)");
      ctx.fillRect(xOf(y) - bw / 2, Math.min(py, pz), bw, Math.max(1, Math.abs(py - pz)));
    });

    // Annual Social Welfare Flow (solid)
    const flowCol = lensCurveAct[effIdx] >= 0 ? "#0f705c" : "#b91c1c";
    ctx.strokeStyle = flowCol; ctx.lineWidth = 2.3;
    ctx.beginPath();
    yrs.forEach((y, i) => { const px = xOf(y), py = yOf(LAct.welfareFlowB[i]); i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
    ctx.stroke();

    // If a Siloed Lens (Lens 2 or 3) is active, also show the Coupled GE reference faintly so the wedge is visible
    if (LENS_INFO[activeLens].isSilo) {
      ctx.strokeStyle = "rgba(61, 31, 92, 0.35)"; ctx.lineWidth = 1.8; ctx.setLineDash([2, 3]);
      ctx.beginPath();
      yrs.forEach((y, i) => { const px = xOf(y), py = yOf(lensCurveGE[i] / scaleR); i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      ctx.stroke(); ctx.setLineDash([]);
    }

    // Active Lens Cumulative / Continuation Trajectory (dashed plum, right-axis scaled)
    ctx.strokeStyle = "#3d1f5c"; ctx.lineWidth = 2.9; ctx.setLineDash([6, 3]);
    ctx.beginPath();
    yrs.forEach((y, i) => { const px = xOf(y), py = yOf(lensCurveAct[i] / scaleR); i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
    ctx.stroke(); ctx.setLineDash([]);

    // Horizon / Audit Vertical Marker + Plum Valuation Dot
    const valAtH = lensCurveAct[effIdx];
    const dispH  = ltfmCtx.shiftYr(yrs[effIdx]);
    const my = yOf(valAtH / scaleR);
    ctx.strokeStyle = "#3d1f5c"; ctx.lineWidth = 1.5; ctx.setLineDash([4, 3]);
    ctx.beginPath(); ctx.moveTo(mx, y0); ctx.lineTo(mx, y0 + h); ctx.stroke();
    ctx.setLineDash([]);
    ctx.fillStyle = "#3d1f5c";
    ctx.beginPath(); ctx.arc(mx, my, 5.2, 0, Math.PI * 2); ctx.fill();
    ctx.fillStyle = "#3d1f5c"; ctx.font = "bold 10.5px sans-serif";
    const alignRight = mx > x0 + w * 0.72;
    ctx.textAlign = alignRight ? "right" : "left";
    ctx.fillText(`${dispH}: ${fmtSignedB(valAtH)}`, mx + (alignRight ? -8 : 8), Math.max(y0 + 14, Math.min(y0 + h - 8, my - 7)));

    // Left & Right Y-axis ticks
    ctx.fillStyle = "#64748b"; ctx.font = "10px sans-serif"; ctx.textAlign = "right";
    [-maxF * 0.8, 0, maxF * 0.8].forEach(v => ctx.fillText((v >= 0 ? "+" : "") + v.toFixed(1) + "B/y", x0 - 5, yOf(v) + 3.5));
    ctx.fillStyle = "#3d1f5c"; ctx.textAlign = "left";
    [-maxC * 0.8, 0, maxC * 0.8].forEach(v => ctx.fillText((v >= 0 ? "+" : "") + v.toFixed(0) + "B", x0 + w + 4, yOf(v / scaleR) + 3.5));

    const lTag = LENS_INFO[activeLens].tag;
    ctx.fillStyle = "#0f293a"; ctx.font = "bold 11.3px sans-serif"; ctx.textAlign = "center";
    ctx.fillText(`C. ${ltfmCtx.yStart}–${ltfmCtx.yEnd} Policy ΔOBEGAL Bars & Welfare Flow (Left) vs. ${lTag} @ ${dispH} = ${fmtSignedB(valAtH)} (Right)`, x0 + w / 2, y0 - 10);
    ctx.fillStyle = "#64748b"; ctx.font = "10.2px sans-serif";
    [2023, 2028, 2033, 2040, 2048, 2056, 2065].forEach(y => ctx.fillText(String(ltfmCtx.shiftYr(y)), xOf(y), y0 + h + 15));
  }

  // ==========================================================================
  // VIEW D: 5-FRAMEWORK ACCOUNTING LENS TRANSLATOR ON ACTIVE SET + BENCHMARKS
  // ==========================================================================
  function renderLensesView(activeIdx0) {
    const cvs = document.getElementById("mainVizCanvas");
    const auditLbl = activeAuditIdx === 5 ? "Yr5" : (activeAuditIdx === 15 ? "Yr15" : String(getActiveLtfmDisplayCtx().yEnd));
    const lensKeys = ["lens1", "lens2", "lens3", "lens4", "lens5", "lens6", "lens7", "lens8"];
    const hSuf = activeAuditIdx === 42 ? "" : `(${auditLbl})`;
    const lensShort = [
      "1. 4Y OBEGALx",
      `2. 8% Silo${hSuf}`,
      `3. 2.5% Silo${hSuf}`,
      `4. 2.5% GE${hSuf}`,
      `5. SRTP GE${hSuf}`,
      `6. Act.Fisc(${auditLbl})`,
      `7. WideGDP(${auditLbl})`,
      `8. SDG/BODE³${hSuf}`
    ];

    const activeVals = lensKeys.map(lk => evalSubset(activeIdx0, itemState, lk, false).val);
    const ss2Idxs    = SS2_POS;
    const ss2St      = CAT.map((_, i) => (ss2Idxs.includes(i) ? +1 : 0));
    const ss2Vals    = lensKeys.map(lk => evalSubset(ss2Idxs, ss2St, lk, false).val);
    const full16Idxs = C26_POS;
    const full16St   = CAT.map((_, i) => (C26_POS.includes(i) ? -1 : 0));
    const full16Vals = lensKeys.map(lk => evalSubset(full16Idxs, full16St, lk, false).val);

    const W = 1020, H = 520;
    const ctx = prepCanvas(cvs, W, H);
    const padL = 70, padR = 28, padT = 62, padB = 68;
    const pw = W - padL - padR, ph = H - padT - padB;

    const allV = activeVals.concat(ss2Vals, full16Vals, [35, -35]);
    const yMin = Math.min(...allV) * 1.15, yMax = Math.max(...allV) * 1.16;
    const yOf = v => padT + (1.0 - (v - yMin) / (yMax - yMin)) * ph;

    ctx.fillStyle = "rgba(230, 245, 241, 0.55)";
    ctx.fillRect(padL, padT, pw, Math.max(0, yOf(0) - padT));
    ctx.strokeStyle = "#cbd5e1"; ctx.strokeRect(padL, padT, pw, ph);
    ctx.strokeStyle = "#16202a"; ctx.lineWidth = 1.3;
    ctx.beginPath(); ctx.moveTo(padL, yOf(0)); ctx.lineTo(padL + pw, yOf(0)); ctx.stroke();

    // Vertical divider separating Discounted Cash/Welfare Lenses (1..5) from ACC Actuarial Continuation Lenses (6..7)
    const xSplit = padL + (5.0 / lensKeys.length) * pw;
    ctx.strokeStyle = "#64748b"; ctx.lineWidth = 1.2; ctx.setLineDash([5, 4]);
    ctx.beginPath(); ctx.moveTo(xSplit, padT); ctx.lineTo(xSplit, padT + ph); ctx.stroke();
    ctx.setLineDash([]);

    const grpW = pw / lensKeys.length, bw = grpW * 0.24;
    lensKeys.forEach((lk, j) => {
      const xc = padL + (j + 0.5) * grpW;
      const trio = [
        { v: activeVals[j], col: "#2563eb", dx: -bw * 1.08 },
        { v: ss2Vals[j],    col: "#0f705c", dx: 0 },
        { v: full16Vals[j], col: "#b91c1c", dx: +bw * 1.08 }
      ];
      trio.forEach(b => {
        const py = yOf(b.v), pz = yOf(0);
        ctx.fillStyle = b.col;
        ctx.fillRect(xc + b.dx - bw / 2, Math.min(py, pz), bw, Math.max(2, Math.abs(py - pz)));
        ctx.fillStyle = "#16202a"; ctx.font = "bold 8.8px sans-serif"; ctx.textAlign = "center";
        ctx.fillText(`${b.v >= 0 ? "+" : ""}${b.v.toFixed(0)}`, xc + b.dx, b.v >= 0 ? py - 4 : py + 11);
      });
      ctx.fillStyle = lk === activeLens ? "#0d3b33" : "#334155";
      ctx.font = (lk === activeLens ? "800 " : "700 ") + "10.3px sans-serif";
      ctx.textAlign = "center";
      ctx.fillText(lensShort[j], xc, padT + ph + 20);
    });

    // Top Title + Legend Bar
    ctx.fillStyle = "#0f293a"; ctx.font = "bold 12.8px sans-serif"; ctx.textAlign = "center";
    ctx.fillText(`8-Framework Translator (${activeProfile}): Active Selection (Blue) vs. ★ SS1→SS2 Compact (Green) vs. 2024 Full-16 Shocks (Red)`, W / 2, 22);
    const lgItems = [
      ["#2563eb", "Active Selection"],
      ["#0f705c", "★ SS1→SS2 Full Generational Compact"],
      ["#b91c1c", "2024 Full-16 Shocks Benchmark"]
    ];
    let lx = 215;
    lgItems.forEach(([c, lb]) => {
      ctx.fillStyle = c; ctx.fillRect(lx, 33, 12, 10);
      ctx.fillStyle = "#1e293b"; ctx.font = "bold 10.5px sans-serif"; ctx.textAlign = "left";
      ctx.fillText(lb, lx + 16, 42);
      lx += lb.length * 6.3 + 42;
    });

    // Y-axis ticks
    ctx.fillStyle = "#64748b"; ctx.font = "10.2px sans-serif"; ctx.textAlign = "right";
    for (let s = 0; s <= 4; s++) {
      const vv = yMin + (s / 4.0) * (yMax - yMin);
      ctx.fillText((vv >= 0 ? "+" : "") + vv.toFixed(0) + "B", padL - 6, yOf(vv) + 3.5);
    }

    const thead = document.getElementById("ledgerThead");
    const tbody = document.getElementById("ledgerTbody");
    thead.innerHTML = `<tr><th>Accounting Lens (${activeProfile}, Audit=${YEARS[activeAuditIdx]})</th><th>Active Selection</th><th>★ SS1→SS2 Compact Ref</th><th>2024 Full-16 Shocks Ref</th></tr>`;
    const csvRows = [`Lens,Profile,Audit_Year,Active_Set_BNZD,Ref_SS1_SS2_Compact_BNZD,Ref_Full16_Shocks_BNZD`];
    tbody.innerHTML = lensShort.map((nm, j) => {
      csvRows.push(`"${nm}",${activeProfile},${YEARS[activeAuditIdx]},${activeVals[j].toFixed(2)},${ss2Vals[j].toFixed(2)},${full16Vals[j].toFixed(2)}`);
      return `<tr ${lensKeys[j] === activeLens ? 'style="background:#eef6f4;font-weight:700;"' : ""}>
        <td>${nm}</td>
        <td class="${activeVals[j] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(activeVals[j])}</td>
        <td class="${ss2Vals[j] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(ss2Vals[j])}</td>
        <td class="${full16Vals[j] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(full16Vals[j])}</td>
      </tr>`;
    }).join("");
    lastExportCSV = csvRows.join("\n");
    lastExportName = `Table_PolicyMirage_8Lenses_${activeProfile}_${auditLbl}.csv`;
  }
  // ==========================================================================
  // VIEW E: LIVE POLICY-DRIVEN ACC / TREASURY CIRCULAR 2024/15 ACTUARIAL & WIDEGDP
  // Replaces Plot_ActuarialContinuationValuation.m across National, 4 Regions,
  // 2x2 All-Regions Grid, and Parliamentary Audit-Year Regional Bars!
  // ==========================================================================
  let activeActScope = "National"; // National | Auckland | Large | Small | Rural | All4Grid | AuditBars

  function renderActuarialView(activeIdx0) {
    const cvs = document.getElementById("mainVizCanvas");
    if (activeIdx0.length === 0) {
      renderMultipliersView(activeIdx0);
      return;
    }

    const uAct = stateToUVec(itemState);
    const LFull = IGW_ENGINE.evalVectorLedger(uAct, activeProfile, activeHarvYrs, activePersistMode);
    const regNames = IGW_ENGINE.ACT_REGIONS;
    const iy = activeAuditIdx;
    const auditCalYr = YEARS[iy];

    if (activeActScope === "AuditBars") {
      const W = 1020, H = 540;
      const ctx = prepCanvas(cvs, W, H);
      drawActuarialAuditBars(ctx, LFull, regNames, iy, auditCalYr, W, H);
      populateActuarialAuditTable(LFull, regNames, iy, auditCalYr);
      return;
    }

    if (activeActScope === "All4Grid") {
      const W = 1020, H = 660;
      const ctx = prepCanvas(cvs, W, H);
      const coords = [
        ["Rural",    58,  52, 416, 236],
        ["Small",   558,  52, 424, 236],
        ["Large",    58, 366, 416, 236],
        ["Auckland",558, 366, 424, 236]
      ];
      coords.forEach(([rn, x0, y0, pw, ph]) => {
        drawSingleActuarialCurvePanel(
          ctx, x0, y0, pw, ph, LFull.actReg[rn], iy,
          `${rn}: Crown Actuarial Fiscal vs. WideGDP (${activeProfile})`, "both"
        );
      });
      populateActuarialAuditTable(LFull, regNames, iy, auditCalYr);
      return;
    }

    // Single Scope (National or specific Region): 2-Panel Side-by-Side (Left = Crown Actuarial Fiscal, Right = WideGDP Prize)
    const W = 1020, H = 545;
    const ctx = prepCanvas(cvs, W, H);
    const A = (activeActScope === "National") ? LFull.actNat : LFull.actReg[activeActScope];
    const tag = `${activeActScope} (${activeProfile})`;

    drawSingleActuarialCurvePanel(ctx, 60,  58, 414, 420, A, iy, `A. Crown Actuarial Fiscal Ledger: ${tag}`, "fiscal");
    drawSingleActuarialCurvePanel(ctx, 558, 58, 424, 420, A, iy, `B. Economy-Wide GDP Prize (WideGDP): ${tag}`, "gdp");

    // Populate Horizon Table + CSV Export
    const thead = document.getElementById("ledgerThead");
    const tbody = document.getElementById("ledgerTbody");
    thead.innerHTML = `<tr>
      <th>Calendar Year</th>
      <th>Cum. Upfront Outlay/Cut</th>
      <th>Wait-As-You-Go Cash</th>
      <th>Booked Direct Sav (2%)</th>
      <th>Actuarial Fiscal (8% Sens.)</th>
      <th>Actuarial Fiscal (2%, 30% Haircut)</th>
      <th>WideGDP Prize (2%, 30% Haircut)</th>
    </tr>`;
    const csvRows = ["Year,Scope,Profile,Cum_Upfront_BNZD,Cash_Fiscal_BNZD,Booked_DirectSav_2pct_BNZD,Actuarial_Fiscal_8pct_BNZD,Actuarial_Fiscal_2pct_BNZD,WideGDP_2pct_BNZD"];
    const showYrs = [2024, 2026, 2028, 2030, 2033, 2038, 2043, 2048, 2055, 2060, 2065];
    if (!showYrs.includes(auditCalYr)) showYrs.push(auditCalYr);
    showYrs.sort((a, b) => a - b);

    YEARS.forEach((cy, i) => {
      csvRows.push(`${cy},${activeActScope},${activeProfile},${A.cumInv[i].toFixed(2)},${A.cumFisc[i].toFixed(2)},${A.bkSav2[i].toFixed(2)},${A.bkFisc8[i].toFixed(2)},${A.bkFisc2[i].toFixed(2)},${A.bkGdp2[i].toFixed(2)}`);
    });

    tbody.innerHTML = YEARS.map((cy, i) => {
      if (!showYrs.includes(cy)) return "";
      const isAud = (i === iy);
      return `<tr ${isAud ? 'style="background:#eef6f4;font-weight:700;"' : ""}>
        <td>${cy}${isAud ? " ★ Audit" : ""}</td>
        <td>${fmtSignedB(A.cumInv[i])}</td>
        <td class="${A.cumFisc[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(A.cumFisc[i])}</td>
        <td class="${A.bkSav2[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(A.bkSav2[i])}</td>
        <td class="${A.bkFisc8[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(A.bkFisc8[i])}</td>
        <td class="${A.bkFisc2[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(A.bkFisc2[i])}</td>
        <td class="${A.bkGdp2[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(A.bkGdp2[i])}</td>
      </tr>`;
    }).join("");
    lastExportCSV = csvRows.join("\n");
    lastExportName = `Table_Actuarial_WideGDP_${activeActScope}_${activeProfile}.csv`;
  }

  function populateActuarialAuditTable(LFull, regNames, iy, auditCalYr) {
    const thead = document.getElementById("ledgerThead");
    const tbody = document.getElementById("ledgerTbody");
    thead.innerHTML = `<tr>
      <th>Region (${auditCalYr} Audit, ${activeProfile})</th>
      <th>Cum. Upfront Outlay/Cut</th>
      <th>Realized Cash Fiscal</th>
      <th>Booked Direct Sav (2%)</th>
      <th>Actuarial Fiscal (8%)</th>
      <th>Actuarial Fiscal (2%)</th>
      <th>Audit Multiple vs Outlay</th>
      <th>WideGDP Prize (2%)</th>
    </tr>`;
    const csvRows = ["Region,Audit_Year,Profile,Cum_Upfront_BNZD,Cash_Fiscal_BNZD,Booked_DirectSav_2pct_BNZD,Actuarial_Fiscal_8pct_BNZD,Actuarial_Fiscal_2pct_BNZD,Audit_Multiple_2pct,WideGDP_2pct_BNZD"];
    const scopes = regNames.concat(["National"]);
    tbody.innerHTML = scopes.map(rn => {
      const A = (rn === "National") ? LFull.actNat : LFull.actReg[rn];
      const inv = A.cumInv[iy];
      const mult = A.bkFisc2[iy] / Math.max(0.05, Math.abs(inv));
      csvRows.push(`${rn},${auditCalYr},${activeProfile},${inv.toFixed(2)},${A.cumFisc[iy].toFixed(2)},${A.bkSav2[iy].toFixed(2)},${A.bkFisc8[iy].toFixed(2)},${A.bkFisc2[iy].toFixed(2)},${mult.toFixed(2)},${A.bkGdp2[iy].toFixed(2)}`);
      return `<tr ${rn === "National" ? 'style="background:#f8fafc;font-weight:700;"' : ""}>
        <td>${rn}</td>
        <td>${fmtSignedB(inv)}</td>
        <td class="${A.cumFisc[iy] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(A.cumFisc[iy])}</td>
        <td class="${A.bkSav2[iy] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(A.bkSav2[iy])}</td>
        <td class="${A.bkFisc8[iy] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(A.bkFisc8[iy])}</td>
        <td class="${A.bkFisc2[iy] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(A.bkFisc2[iy])}</td>
        <td class="${mult >= 0 ? "pos-txt" : "neg-txt"}">${mult >= 0 ? "+" : ""}${mult.toFixed(2)}x</td>
        <td class="${A.bkGdp2[iy] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(A.bkGdp2[iy])}</td>
      </tr>`;
    }).join("");
    lastExportCSV = csvRows.join("\n");
    lastExportName = `Table_Actuarial_RegionalAudit_${auditCalYr}_${activeProfile}.csv`;
  }

  function drawSingleActuarialCurvePanel(ctx, x0, y0, w, h, A, iy, titleStr, mode) {
    // mode: "fiscal" | "gdp" | "both" (used in 2x2 All4Grid)
    const xMin = YEARS[0], xMax = YEARS[YEARS.length - 1];
    const b2   = (mode === "gdp") ? A.bkGdp2 : A.bkFisc2;
    const b8   = (mode === "gdp") ? A.bkGdp8 : A.bkFisc8;
    const cash = (mode === "gdp") ? A.cumGdp : A.cumFisc;
    const extra = (mode === "both") ? A.bkGdp2 : (mode === "fiscal" ? A.bkSav2 : []);
    const allV = A.cumInv.concat(b2, b8, cash, extra, [2, -2]);
    const yMin = Math.min(0.0, Math.min(...allV) * 1.16);
    const yMax = Math.max(0.0, Math.max(...allV) * 1.16);
    const spanY = Math.max(1.0, yMax - yMin);

    const xOf = cy => x0 + ((cy - xMin) / (xMax - xMin)) * w;
    const yOf = v  => y0 + (1.0 - (v - yMin) / spanY) * h;

    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1; ctx.strokeRect(x0, y0, w, h);
    ctx.strokeStyle = "#334155"; ctx.lineWidth = 1.1;
    ctx.beginPath(); ctx.moveTo(x0, yOf(0)); ctx.lineTo(x0 + w, yOf(0)); ctx.stroke();

    const isNetPos = b2[YEARS.length - 1] >= 0;
    ctx.fillStyle = isNetPos ? "rgba(134, 209, 156, 0.34)" : "rgba(252, 165, 165, 0.32)";
    ctx.beginPath();
    YEARS.forEach((cy, i) => { i === 0 ? ctx.moveTo(xOf(cy), yOf(b8[i])) : ctx.lineTo(xOf(cy), yOf(b8[i])); });
    for (let i = YEARS.length - 1; i >= 0; i--) ctx.lineTo(xOf(YEARS[i]), yOf(b2[i]));
    ctx.closePath(); ctx.fill();

    // Selected Parliamentary Audit vertical line
    const xAud = xOf(YEARS[iy]);
    ctx.strokeStyle = isNetPos ? "#0f705c" : "#b91c1c"; ctx.lineWidth = 1.3; ctx.setLineDash([4, 3]);
    ctx.beginPath(); ctx.moveTo(xAud, y0); ctx.lineTo(xAud, y0 + h); ctx.stroke();
    ctx.setLineDash([]);

    function strokeSeries(arr, col, lw, dash) {
      ctx.strokeStyle = col; ctx.lineWidth = lw; ctx.setLineDash(dash || []);
      ctx.beginPath();
      YEARS.forEach((cy, i) => { i === 0 ? ctx.moveTo(xOf(cy), yOf(arr[i])) : ctx.lineTo(xOf(cy), yOf(arr[i])); });
      ctx.stroke(); ctx.setLineDash([]);
    }

    const colMain2 = isNetPos ? "#065f46" : "#991b1b";
    const colSens8 = isNetPos ? "#2f855a" : "#dc2626";

    strokeSeries(A.cumInv, "#d97706", 2.1, [5, 3]);
    strokeSeries(cash,     "#0284c7", 1.9, [7, 3, 2, 3]);
    if (mode === "fiscal") strokeSeries(A.bkSav2, "#4f46e5", 2.0, []);
    if (mode === "both")   strokeSeries(A.bkGdp2, "#3d1f5c", 2.3, [6, 3]);
    strokeSeries(b8, colSens8, 1.7, [4, 3]);
    strokeSeries(b2, colMain2, 2.8, []);

    // Audit Callout Box (placed automatically away from curves & clamped inside panel)
    const boxW = mode === "both" ? 196 : 216;
    const boxH = mode === "fiscal" ? 76 : 64;
    const bx = (xAud + boxW + 12 <= x0 + w) ? (xAud + 7) : Math.max(x0 + 6, xAud - boxW - 7);
    const by = isNetPos ? (y0 + 10) : (y0 + h - boxH - 10);
    ctx.fillStyle = isNetPos ? "rgba(240, 253, 244, 0.94)" : "rgba(254, 242, 242, 0.94)";
    ctx.strokeStyle = colMain2; ctx.lineWidth = 1.15;
    ctx.fillRect(bx, by, boxW, boxH); ctx.strokeRect(bx, by, boxW, boxH);

    const invY = A.cumInv[iy], mult = b2[iy] / Math.max(0.05, Math.abs(invY));
    ctx.fillStyle = isNetPos ? "#064e3b" : "#7f1d1d";
    ctx.font = "bold 9.8px sans-serif"; ctx.textAlign = "left";
    ctx.fillText(`Audit @ ${YEARS[iy]} (Yr ${iy}):`, bx + 6, by + 14);
    ctx.font = "600 9.3px sans-serif";
    ctx.fillText(`• Upfront: ${fmtSignedB(invY, 1)} | Cash: ${fmtSignedB(cash[iy], 1)}`, bx + 6, by + 28);
    if (mode === "both") {
      ctx.fillText(`• Fisc 2%: ${fmtSignedB(A.bkFisc2[iy], 1)} (${mult >= 0 ? "+" : ""}${mult.toFixed(1)}x)`, bx + 6, by + 42);
      ctx.fillText(`• WideGDP 2% (Plum): ${fmtSignedB(A.bkGdp2[iy], 1)}`, bx + 6, by + 56);
    } else {
      ctx.fillText(`• Booked 2%: ${fmtSignedB(b2[iy], 2)} (${mult >= 0 ? "+" : ""}${mult.toFixed(2)}x)`, bx + 6, by + 42);
      ctx.fillText(`• Booked 8%: ${fmtSignedB(b8[iy], 2)}`, bx + 6, by + 56);
      if (mode === "fiscal") ctx.fillText(`• Direct Sav (2%): ${fmtSignedB(A.bkSav2[iy], 2)}`, bx + 6, by + 70);
    }

    // Panel Header & Compact Legend Strip
    ctx.fillStyle = "#0f293a"; ctx.font = "bold 11.8px sans-serif"; ctx.textAlign = "center";
    ctx.fillText(titleStr, x0 + w / 2, y0 - 27);
    ctx.fillStyle = "#f8fafc"; ctx.strokeStyle = "#cbd5e1";
    ctx.fillRect(x0, y0 - 21, w, 17); ctx.strokeRect(x0, y0 - 21, w, 17);
    const lg = mode === "gdp"
      ? [ ["#d97706","Upfront",8], ["#0284c7","Cash GDP",86], [colSens8,"WideGDP 8%",178], [colMain2,"WideGDP 2% (25y)",278] ]
      : (mode === "both"
          ? [ ["#d97706","Upfront",8], ["#0284c7","Cash",80], [colMain2,"Fisc 2%",145], ["#3d1f5c","WideGDP 2%",232] ]
          : [ ["#d97706","Upfront",8], ["#0284c7","Cash",76], ["#4f46e5","Direct Sav",142], [colMain2,"Act. Fisc 2% (30% Haircut)",232] ]);
    lg.forEach(([c, lb, dx]) => {
      ctx.fillStyle = c; ctx.fillRect(x0 + dx, y0 - 16, 10, 7);
      ctx.fillStyle = "#1e293b"; ctx.font = "bold 9.1px sans-serif"; ctx.textAlign = "left";
      ctx.fillText(lb, x0 + dx + 13, y0 - 9.5);
    });

    ctx.fillStyle = "#64748b"; ctx.font = "10px sans-serif"; ctx.textAlign = "center";
    [2024, 2030, 2040, 2050, 2060, 2065].forEach(cy => ctx.fillText(String(cy), xOf(cy), y0 + h + 15));
    if (h > 300) ctx.fillText("Calendar Year (Rolling H = 25-Yr Continuation Valuation, 30% Haircut)", x0 + w / 2, y0 + h + 32);
    ctx.textAlign = "right";
    for (let s = 0; s <= 4; s++) {
      const vv = yMin + (s / 4.0) * spanY;
      ctx.fillText((vv >= 0 ? "+" : "") + vv.toFixed(0) + "B", x0 - 5, yOf(vv) + 3.5);
    }
  }

  function drawActuarialAuditBars(ctx, LFull, regNames, iy, auditCalYr, W, H) {
    const panels = [
      { x0: 60,  w: 414, title: `A. ${auditCalYr} Crown Actuarial Fiscal by Region (${activeProfile})`, keys: ["cumInv","cumFisc","bkSav2","bkFisc8","bkFisc2"], cols: ["#d97706","#0284c7","#4f46e5","#2f855a","#065f46"], lbls: ["Upfront","Cash","Sav 2%","Fisc 8%","Fisc 2%"] },
      { x0: 558, w: 424, title: `B. ${auditCalYr} Economy-Wide GDP Prize by Region (${activeProfile})`, keys: ["cumInv","cumGdp","bkGdp8","bkGdp2"], cols: ["#d97706","#0284c7","#2f855a","#065f46"], lbls: ["Upfront","Cash","WideGDP 8%","WideGDP 2%"] }
    ];
    panels.forEach(P => {
      const y0 = 58, h = 415;
      const vals = [1, -1];
      regNames.forEach(rn => P.keys.forEach(k => vals.push(LFull.actReg[rn][k][iy])));
      const yMin = Math.min(0.0, Math.min(...vals) * 1.20);
      const yMax = Math.max(0.0, Math.max(...vals) * 1.20);
      const spanY = Math.max(1.0, yMax - yMin);
      const yOf = v => y0 + (1.0 - (v - yMin) / spanY) * h;

      ctx.strokeStyle = "#cbd5e1"; ctx.strokeRect(P.x0, y0, P.w, h);
      ctx.strokeStyle = "#1e293b"; ctx.beginPath(); ctx.moveTo(P.x0, yOf(0)); ctx.lineTo(P.x0 + P.w, yOf(0)); ctx.stroke();

      const grpW = P.w / 4.0, bw = (grpW * 0.76) / P.keys.length;
      regNames.forEach((rn, rIdx) => {
        const gLeft = P.x0 + rIdx * grpW + grpW * 0.12;
        P.keys.forEach((k, kIdx) => {
          const v = LFull.actReg[rn][k][iy], py = yOf(v), pz = yOf(0);
          let col = P.cols[kIdx];
          if (kIdx >= 2 && v < 0) col = (kIdx === P.keys.length - 1) ? "#991b1b" : "#dc2626";
          ctx.fillStyle = col;
          ctx.fillRect(gLeft + kIdx * bw, Math.min(py, pz), bw - 1.5, Math.max(1.5, Math.abs(py - pz)));
        });
        ctx.fillStyle = "#1e293b"; ctx.font = "bold 11px sans-serif"; ctx.textAlign = "center";
        ctx.fillText(rn, P.x0 + (rIdx + 0.5) * grpW, y0 + h + 18);
      });

      ctx.fillStyle = "#0f293a"; ctx.font = "bold 11.8px sans-serif"; ctx.textAlign = "center";
      ctx.fillText(P.title, P.x0 + P.w / 2, y0 - 27);
      ctx.fillStyle = "#f8fafc"; ctx.strokeStyle = "#cbd5e1";
      ctx.fillRect(P.x0, y0 - 21, P.w, 17); ctx.strokeRect(P.x0, y0 - 21, P.w, 17);
      P.lbls.forEach((lb, li) => {
        const lx = P.x0 + 8 + li * (P.w / P.lbls.length);
        ctx.fillStyle = P.cols[li]; ctx.fillRect(lx, y0 - 16, 10, 7);
        ctx.fillStyle = "#1e293b"; ctx.font = "bold 9.1px sans-serif"; ctx.textAlign = "left";
        ctx.fillText(lb, lx + 13, y0 - 9.5);
      });
      ctx.fillStyle = "#64748b"; ctx.font = "10px sans-serif"; ctx.textAlign = "right";
      for (let s = 0; s <= 4; s++) {
        const vv = yMin + (s / 4.0) * spanY;
        ctx.fillText((vv >= 0 ? "+" : "") + vv.toFixed(1) + "B", P.x0 - 5, yOf(vv) + 3.5);
      }
    });
  }

  // Master Sync & Render
  function syncUIAndRender() {
    if (activePage === 1) {
      if (activeReferenceEra) {
        activeReferenceEra = "";
        eraRefUVec = new Array(CAT.length).fill(0.0);
      }
      if (IGW_ENGINE.setActiveLtfmVintage) {
        IGW_ENGINE.setActiveLtfmVintage("LTFM_2025");
        activeLtfmVintageId = "LTFM_2025";
      }
      for (let i0 = 0; i0 < CAT.length; i0++) {
        if (CAT[i0].codeNum >= 100 && itemState[i0] !== 0) itemState[i0] = 0;
      }
    }
    syncSidebarVisuals();
    const pSpecAct = (IGW_ENGINE.PROFILE_SPECS && IGW_ENGINE.PROFILE_SPECS[activeProfile]) || null;
    const isNzAct  = !pSpecAct || !pSpecAct.jur || pSpecAct.jur === "NZ";
    const vSpecAct = (isNzAct && IGW_ENGINE.getLtfmVintageSpec) ? IGW_ENGINE.getLtfmVintageSpec() : null;
    const bakedMapAct = (vSpecAct && !vSpecAct.isCanonical2025 && vSpecAct.bakedByCodeNum) ? vSpecAct.bakedByCodeNum : null;
    const uActTop  = stateToUVec(itemState);
    const activeIdx0 = [];
    itemState.forEach((_, i0) => {
      const bVal = bakedMapAct ? (Number(bakedMapAct[String(CAT[i0].codeNum)]) || 0.0) : 0.0;
      if (Math.abs(uActTop[i0] - bVal) > 1e-9) activeIdx0.push(i0);
    });

    const baseExpr = stateToCanonicalExpr(itemState);
    const hasSS2Active = activeIdx0.some(i0 => (CAT[i0].codeNum === 77 || CAT[i0].codeNum === 78) && itemState[i0] === 1);
    const extraTags = [];
    if (hasSS2Active && activeHarvYrs !== 20) extraTags.push(`harv${activeHarvYrs}`);
    if (activePersistMode !== "sustained") extraTags.push(activePersistMode);
    const exprCanonical = extraTags.length > 0 ? `${baseExpr}, ${extraTags.join(", ")}` : baseExpr;
    document.querySelectorAll(".persist-mode-btn").forEach(b => b.classList.toggle("active", b.dataset.pmode === activePersistMode));
    document.getElementById("setExprInput").value = exprCanonical;
    document.getElementById("setCardBadge").textContent = `${activeIdx0.length} Active`;
    document.getElementById("cliPreviewTxt").innerHTML = `CLI: <code>Plot_LTFM_Coalition_Shock_Mirage('${exprCanonical}')</code>`;
    document.getElementById("cliPreviewTxt").title = document.getElementById("cliPreviewTxt").textContent;
    document.querySelectorAll(".harv-sched-btn").forEach(b => b.classList.toggle("active", parseInt(b.dataset.yrs, 10) === activeHarvYrs));

    const actLanes = [1, 2, 3, 4].filter(ln => activeIdx0.some(i0 => CAT[i0].lane === ln));
    document.getElementById("activeLanesBadge").textContent = `${actLanes.length} Active Lane${actLanes.length === 1 ? "" : "s"}`;

    const lInfo = LENS_INFO[activeLens];
    const isFixed4Yr = (activeLens === "lens1") && (activeView !== "actuarial") && (activeView !== "lenses");
    const isActLens  = (activeLens === "lens6" || activeLens === "lens7" || activeView === "actuarial");
    const hLblEl   = document.getElementById("horizonCtrlLbl");
    const hFixedEl = document.getElementById("horizonFixedBadge");
    const lCtxTop = getActiveLtfmDisplayCtx();
    document.querySelectorAll(".audit-yr-btn").forEach(b => {
      b.style.display = isFixed4Yr ? "none" : "inline-block";
      const bIdx = parseInt(b.dataset.idx, 10);
      if (bIdx === 5) b.textContent = `Yr 5 (${lCtxTop.shiftYr(2028)})`;
      else if (bIdx === 15) b.textContent = `Yr 15 (${lCtxTop.shiftYr(2038)})`;
      else if (bIdx === 42) b.textContent = `${lCtxTop.yEnd} Full`;
    });
    if (hFixedEl) {
      hFixedEl.style.display = isFixed4Yr ? "inline-block" : "none";
      hFixedEl.textContent = `Fixed ${lCtxTop.fyRange} Window`;
    }
    const btnViewCEl = document.getElementById("btnViewCTraj");
    if (btnViewCEl) {
      btnViewCEl.textContent = `View C: ${lCtxTop.yStart}–${String(lCtxTop.yEnd).slice(-2)} ${lCtxTop.isCanon2025 ? "LTFM" : lCtxTop.shortLabel}`;
    }
    if (hLblEl) {
      hLblEl.textContent = isFixed4Yr ? "Horizon:" : (isActLens ? "Audit Year (25y Roll):" : "PV Horizon:");
    }

    const horizonBadgeSuffix = (activeLens === "lens1")
      ? " (FY24–27)"
      : (activeAuditIdx === 42 ? " (to 2065)" : ` (@ ${YEARS[activeAuditIdx]})`);
    document.getElementById("lensTagBadge").textContent = lInfo.tag + horizonBadgeSuffix;
    document.getElementById("lensDescTxt").innerHTML = lInfo.desc;

    // Evaluate KPI Strip consistently under Active Lens & Active Horizon!
    // Siloed sum under the SAME discount/actuarial lens vs. Coupled GE under the SAME lens:
    let siloSumSameLens = 0.0;
    [1, 2, 3, 4].forEach(lnId => {
      const laneSub = activeIdx0.filter(i0 => CAT[i0].lane === lnId);
      if (laneSub.length > 0) {
        siloSumSameLens += evalSubset(laneSub, itemState, activeLens, false).val;
      }
    });
    const rLens   = evalSubset(activeIdx0, itemState, activeLens, false);
    const rCoupledSameLens = evalSubset(activeIdx0, itemState, activeLens, true);
    const wedgeSameLens = rCoupledSameLens.val - siloSumSameLens;
    const wedgePct = Math.abs(siloSumSameLens) > 1e-6 ? ((rCoupledSameLens.val / siloSumSameLens - 1.0) * 100.0) : 0.0;
    const effDebtYr = (activeLens === "lens1") ? 2027 : YEARS[activeAuditIdx];
    const effDebtIdx = (activeLens === "lens1") ? 4 : activeAuditIdx;
    const debtAtH = rCoupledSameLens.ledger ? rCoupledSameLens.ledger.debtShock[effDebtIdx] : IGW_ENGINE.DEBT_B0[effDebtIdx];
    const baseDebtAtH = IGW_ENGINE.DEBT_B0[effDebtIdx];

    const elOb = document.getElementById("kpiObegalMain");
    elOb.textContent = fmtSignedB(rCoupledSameLens.obegal4);
    elOb.style.color = rCoupledSameLens.obegal4 >= 0 ? "var(--pos)" : "var(--mirage)";
    const pvScaleNow = rCoupledSameLens.ledger ? rCoupledSameLens.ledger.cumPVScale25B[activeAuditIdx] : rCoupledSameLens.claimed;
    const denomScale = (activeLens === "lens1") ? rCoupledSameLens.claimed : pvScaleNow;
    const denomTag   = (activeLens === "lens1") ? "4Y" : "PV Outlay";
    document.getElementById("kpiObegalSub").innerHTML = `4Y Window: ${fmtSignedB(rCoupledSameLens.claimed).slice(1)}<br>${activeAuditIdx}Y PV: ${fmtSignedB(pvScaleNow).slice(1)}`;

    const annWfAtH = rCoupledSameLens.ledger && rCoupledSameLens.ledger.welfareFlowB ? rCoupledSameLens.ledger.welfareFlowB[effDebtIdx] : 0.0;
    const annObAtH = rCoupledSameLens.ledger && rCoupledSameLens.ledger.obegalCurrB  ? rCoupledSameLens.ledger.obegalCurrB[effDebtIdx]  : 0.0;

    const elSi = document.getElementById("kpiSiloMain");
    elSi.textContent = fmtSignedB(siloSumSameLens);
    elSi.style.color = siloSumSameLens >= 0 ? "var(--pos)" : "var(--neg)";
    document.getElementById("kpiSiloSub").innerHTML = `${fmtMult(siloSumSameLens / Math.max(0.05, denomScale))} ${denomTag}<br>4-Lane Silos (Isolated CBAx PV)`;

    const elGe = document.getElementById("kpiGeMain");
    elGe.textContent = (activeLens === "lens1")
      ? fmtSignedB(rLens.val)
      : `${fmtSignedB(annWfAtH)}/yr`;
    elGe.style.color = ((activeLens === "lens1") ? rLens.val : annWfAtH) >= 0 ? "var(--pos)" : "var(--plum)";
    const lCtxKpi = getActiveLtfmDisplayCtx();
    const dispEffDebtYr = lCtxKpi.shiftYr(effDebtYr);
    const kpiObTitleEl = document.getElementById("kpiObegalTitle");
    if (kpiObTitleEl) kpiObTitleEl.textContent = `4-Yr OBEGALx Crown Cash (${lCtxKpi.fyRange})`;
    const kpiWdTitleEl = document.getElementById("kpiWedgeTitle");
    if (kpiWdTitleEl) kpiWdTitleEl.textContent = `Cross-Gate Additionality & ${dispEffDebtYr} / Yr-60 Debt`;
    const kpiMgTitleEl = document.getElementById("kpiMigTitle");
    if (kpiMgTitleEl) kpiMgTitleEl.textContent = `Net Migration vs. ${lCtxKpi.shortLabel} Baseline`;

    document.getElementById("kpiGeSub").innerHTML = (activeLens === "lens1")
      ? `${fmtMult(rLens.val / Math.max(0.05, denomScale))} ${denomTag}<br>${lInfo.tag}`
      : `@ ${dispEffDebtYr} (${fmtSignedB(annObAtH)}/yr OBEGAL)<br>Discounted Flow-PV (${lInfo.tag}): <strong>${fmtSignedB(rLens.val)}</strong> (${fmtMult(rLens.val / Math.max(0.05, denomScale))})`;

    const pBadgeEl = document.getElementById("persistBadge");
    if (pBadgeEl) {
      if (activePersistMode === "sustained") {
        pBadgeEl.className = "badge badge-pos";
        pBadgeEl.textContent = "Flow-Matched Baseline";
      } else {
        pBadgeEl.className = "badge badge-neg";
        pBadgeEl.textContent = activePersistMode === "pilot6" ? "Reversed @ 2030 (Decay + Scar)" : "Reversed @ 2027 (1-Term Scar)";
      }
    }

    const elWd = document.getElementById("kpiWedgeMain");
    const siloRefWd = rLens.val - wedgeSameLens;
    const absSiloWd = Math.abs(siloRefWd);
    const wdMagPct  = absSiloWd > 1e-6 ? (100.0 * Math.abs(wedgeSameLens) / absSiloWd) : 0.0;
    const wdPctTag  = absSiloWd <= 1e-6
      ? "0.0%"
      : (siloRefWd < 0 && rLens.val > 0
          ? `Sign-Flip +${wdMagPct.toFixed(1)}%`
          : (siloRefWd < 0 && wedgeSameLens < 0
              ? `Loss +${wdMagPct.toFixed(1)}%`
              : `${wedgeSameLens >= 0 ? "+" : "-"}${wdMagPct.toFixed(1)}%`));
    elWd.textContent = `${fmtSignedB(wedgeSameLens)} (${wdPctTag})`;
    elWd.style.color = wedgeSameLens >= 0 ? "var(--pos)" : "var(--neg)";
    // WAVE_OPTB_KPI4_START
    window.igwJumpToViewC = window.igwJumpToViewC || function() {
      const btnC = document.querySelector('.view-btn[data-view="trajectory"]');
      if (btnC) btnC.click();
    };
    const Lkpi = IGW_ENGINE.evalVectorLedger(stateToUVec(itemState), activeProfile, activeHarvYrs, activePersistMode);
    const pSymKpi = (IGW_ENGINE.PROFILE_SPECS && IGW_ENGINE.PROFILE_SPECS[activeProfile]) ? IGW_ENGINE.PROFILE_SPECS[activeProfile].currSym : "NZ$";
    const trueBaseAtH = (Lkpi.debtBase && Lkpi.debtBase[effDebtIdx] !== undefined) ? Lkpi.debtBase[effDebtIdx] : baseDebtAtH;
    const trueActAtH  = Math.min(250.0, Math.max(0.0, (Lkpi.debtShock && Lkpi.debtShock[effDebtIdx] !== undefined) ? Lkpi.debtShock[effDebtIdx] : debtAtH));
    const yr60ActPct  = (Lkpi.debtYr60Pct !== undefined) ? Lkpi.debtYr60Pct : trueActAtH;
    const yr60BasePct = (Lkpi.debtBaseYr60Pct !== undefined) ? Lkpi.debtBaseYr60Pct : trueBaseAtH;
    const yr60Col     = (yr60ActPct <= yr60BasePct + 1e-4) ? "var(--pos)" : "var(--neg)";
    const dsActAtH = Lkpi.debtServActB ? Lkpi.debtServActB[effDebtIdx] : 0.0;
    const ds0AtH   = Lkpi.debtServBaseB ? Lkpi.debtServBaseB[effDebtIdx] : 0.0;
    const wfFlowH  = Lkpi.welfareFlowB ? Lkpi.welfareFlowB[effDebtIdx] : 0.0;

    const kpiRowStyle = "display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;line-height:1.38;";
    const kpiLine1 = `<span style="${kpiRowStyle}">${dispEffDebtYr} Net Debt: <strong>${trueActAtH.toFixed(1)}% GDP</strong> (vs ${trueBaseAtH.toFixed(1)}% ${lCtxKpi.baseShortTag})</span>`;
    const kpiLine2 = `<span style="${kpiRowStyle}">Yr 60 (${lCtxKpi.y60}): <strong style="color:${yr60Col};">${yr60ActPct.toFixed(1)}% GDP</strong> (vs ${yr60BasePct.toFixed(1)}% ${lCtxKpi.baseShortTag})</span>`;
    let kpiLine3Txt = "";
    if (activeIdx0.length === 0) {
      kpiLine3Txt = `${lCtxKpi.baseShortTag} Debt Service: <strong>${pSymKpi}${ds0AtH.toFixed(1)}B/yr</strong>`;
    } else if (dsActAtH > 0.01) {
      const covX = wfFlowH / dsActAtH;
      const covCol = covX >= 1.0 ? "var(--pos)" : (covX >= 0.0 ? "var(--mirage)" : "var(--neg)");
      const yrNote = Lkpi.debtServCoverYear ? ` (Covers ${lCtxKpi.shiftYr(Lkpi.debtServCoverYear)})` : "";
      kpiLine3Txt = `Debt-Serv Cover: <strong style="color:${covCol};">${covX >= 0 ? "+" : ""}${covX.toFixed(2)}x</strong> vs ${pSymKpi}${dsActAtH.toFixed(1)}B/y${yrNote}`;
    } else {
      kpiLine3Txt = `Debt Service: <strong style="color:var(--pos);">${pSymKpi}0.0B/yr</strong> (0% from ${lCtxKpi.shiftYr(Lkpi.zeroDebtYear || effDebtYr)})`;
    }
    const kpiLine3 = `<span style="${kpiRowStyle}">${kpiLine3Txt}</span>`;

    // Reserved fixed-height Row 4 status & View C shortcut (identical box height at Baseline and Active)
    const kpiCulpIdx = (Lkpi.insolvencyYear && Lkpi.insolvencyYear <= effDebtYr) ? Math.max(1, YEARS.indexOf(Lkpi.insolvencyYear)) : effDebtIdx;
    const cSplit = (activeIdx0.length > 0 && typeof evalCulpritSplit === "function") ? evalCulpritSplit(Lkpi, kpiCulpIdx) : null;
    const hasSplit = (cSplit !== null && (Math.abs(cSplit.dNum) + Math.abs(cSplit.dDen) >= 0.15));
    let chipBg = "#f1f5f9;color:#475569;border:1px solid #cbd5e1;";
    let chipTxt = `${lCtxKpi.baseShortTag} Baseline Trajectory &middot; View C &#8599;`;
    let chipTitle = `Open View C (${lCtxKpi.yPreStart}-${lCtxKpi.yEnd} ${lCtxKpi.shortLabel} Debt & Fiscal Trajectory)`;
    if (activeIdx0.length > 0) {
      const splitTag = hasSplit ? ` &middot; ${cSplit.shNum}% &Delta;D / ${cSplit.shDen}% &Delta;Y` : "";
      if (Lkpi.insolvencyYear) {
        const dInsYr = lCtxKpi.shiftYr(Lkpi.insolvencyYear);
        chipBg = "#fee2e2;color:#991b1b;border:1px solid #fca5a5;";
        chipTxt = `&#128680; 250% Cap (${dInsYr})${splitTag} &middot; View C &#8599;`;
        chipTitle = `Sovereign 250% GDP market-closure cap breached in ${dInsYr}. Click to inspect View C.`;
      } else if (Lkpi.zeroDebtYear !== null && Lkpi.isUnclosedExtrap) {
        const dZeroYr = lCtxKpi.shiftYr(Lkpi.zeroDebtYear);
        chipBg = "#fef3c7;color:#92400e;border:1px solid #fcd34d;";
        chipTxt = `0% Debt (${dZeroYr})${splitTag} &middot; View C &#8599;`;
        chipTitle = `Gross sovereign debt reaches 0% in ${dZeroYr}. Click to inspect View C.`;
      } else if (Lkpi.prudentGoalYear) {
        const dPrudYr = lCtxKpi.shiftYr(Lkpi.prudentGoalYear);
        chipBg = "#dcfce7;color:#065f46;border:1px solid #86efac;";
        chipTxt = `&#10003; &le;${Lkpi.prudentTargetPct.toFixed(0)}% (${dPrudYr})${splitTag} &middot; View C &#8599;`;
        chipTitle = `Achieves prudent <=${Lkpi.prudentTargetPct.toFixed(0)}% Debt/GDP target in ${dPrudYr}. Click to inspect View C.`;
      } else if (hasSplit) {
        const bad = (cSplit.tot > 0);
        const roleShort = bad ? (cSplit.debtDom ? "Debt-Driven" : "GDP-Shrink") : (cSplit.debtDom ? "Paydown-Led" : "Growth-Led");
        chipBg = bad
          ? (cSplit.debtDom ? "#fee2e2;color:#991b1b;border:1px solid #fca5a5;" : "#fef3c7;color:#92400e;border:1px solid #fcd34d;")
          : (cSplit.debtDom ? "#dcfce7;color:#065f46;border:1px solid #86efac;" : "#e0f2fe;color:#075985;border:1px solid #7dd3fc;");
        chipTxt = `${roleShort}: ${cSplit.shNum}% &Delta;D / ${cSplit.shDen}% &Delta;Y &middot; View C &#8599;`;
        chipTitle = `Numerator ΔD: ${cSplit.dNum >= 0 ? "+" : "-"}${Math.abs(cSplit.dNum).toFixed(1)} pp (${cSplit.shNum}%) | Denominator ΔY: ${cSplit.dDen >= 0 ? "+" : "-"}${Math.abs(cSplit.dDen).toFixed(1)} pp (${cSplit.shDen}%). Click for View C.`;
      } else {
        chipTxt = "Near-Baseline Trajectory &middot; View C &#8599;";
      }
    }
    const kpiLine4 = `<span style="display:block;margin-top:2px;height:19px;line-height:19px;white-space:nowrap;overflow:hidden;"><span onclick="window.igwJumpToViewC()" title="${chipTitle}" style="display:inline-block;max-width:100%;overflow:hidden;text-overflow:ellipsis;vertical-align:top;height:18px;line-height:16px;box-sizing:border-box;font-size:9.9px;font-weight:700;padding:0 6px;border-radius:4px;cursor:pointer;background:${chipBg}">${chipTxt}</span></span>`;
    document.getElementById("kpiWedgeSub").innerHTML = `${kpiLine1}${kpiLine2}${kpiLine3}${kpiLine4}`;
    // WAVE_OPTB_KPI4_END

    const ss2BadgeEl = document.getElementById("ss2BackingBadge");
    if (ss2BadgeEl) {
      const Lchk = rCoupledSameLens.ledger;
      if (!Lchk || !Lchk.hasSS2Pos) {
        ss2BadgeEl.className = "badge badge-plum";
        ss2BadgeEl.textContent = `SS2 Off (${lCtxKpi.shiftYr(2024 + activeHarvYrs)} Gate)`;
      } else {
        const pctBk = Math.round(100 * Lchk.ss2FundedShare);
        if (Lchk.ss2FundedShare >= 0.95) {
          ss2BadgeEl.className = "badge badge-pos";
          ss2BadgeEl.textContent = `Earned Harvest (${pctBk}% Backed @ ${lCtxKpi.shiftYr(Lchk.yHarv)})`;
        } else if (Lchk.ss2FundedShare >= 0.25) {
          ss2BadgeEl.className = "badge badge-mirage";
          ss2BadgeEl.textContent = `Partial Backing (${pctBk}% @ ${lCtxKpi.shiftYr(Lchk.yHarv)})`;
        } else {
          ss2BadgeEl.className = "badge badge-neg";
          ss2BadgeEl.textContent = `Unfunded Giveaway (${pctBk}% Backed — Debt Blowout)`;
        }
      }
    }
    const LgeMig = rCoupledSameLens.ledger || IGW_ENGINE.evalVectorLedger(new Array(CAT.length).fill(0.0), activeProfile, activeHarvYrs, activePersistMode);
    const migPct = LgeMig.netMigPctLtfm || 0.0;
    const migK   = LgeMig.netMigDeltaK || 0.0;
    const baseK  = LgeMig.ltfmBaseK || 30.5;
    const elMg   = document.getElementById("kpiMigMain");
    if (elMg) {
      elMg.textContent = `${migPct >= 0 ? "+" : ""}${migPct.toFixed(1)}% vs ${lCtxKpi.shortLabel}`;
      elMg.style.color = Math.abs(migPct) < 0.05 ? "var(--slate)" : (migPct > 0 ? "var(--pos)" : "var(--neg)");
      const impMigK = baseK + migK;
      document.getElementById("kpiMigSub").innerHTML = `Policy &Delta;: ${migK >= 0 ? "+" : ""}${migK.toFixed(1)}k/yr (Net ${impMigK >= 0 ? "+" : ""}${impMigK.toFixed(1)}k/yr)<br>vs +${baseK.toFixed(1)}k/yr (${lCtxKpi.shortLabel} Base)`;
    }
    const lrLeftEl = document.getElementById("lrMirageLeftTxt");
    const lrRightEl = document.getElementById("lrMirageRightTxt");
    if (lrLeftEl && lrRightEl) {
      const mLr = IGW_ENGINE.computeLocalRatesAndCamouflageMetrics(activeProfile, itemState);
      if (mLr) {
        const { lr, sym, effDiv30, effPv60, bkl26, bkl56, rcSpec, rcOn, sqzWt, head56, cons56, camo56, drag56, bklCap, q1Wdg } = mLr;
        const colDiv = effDiv30 >= 0 ? "var(--pos)" : "var(--neg)";
        const sgnDiv = effDiv30 >= 0 ? "+" : "-";
        if (rcOn) {
          lrLeftEl.innerHTML =
            `<span class="badge badge-mirage" style="font-size:10.5px;">Rates-Cap Camouflage (${rcSpec.capNominalFloorPctYr.toFixed(0)}–${rcSpec.capNominalCeilingPctYr.toFixed(0)}%/yr &minus; ${rcSpec.referenceCpiInflationPctYr.toFixed(0)}% CPI)</span>` +
            `<span><strong>2056 Headline Capped:</strong> ${sym}${head56.toFixed(0)}/HH vs <strong>Consolidated (+${rcSpec.waterUtilityLabel}):</strong> <span class="neg-txt">${sym}${cons56.toFixed(0)}/HH</span> (+${sym}${camo56.toFixed(0)}/HH off-cap)</span>`;
          lrRightEl.innerHTML =
            `<span><strong>Backlog Liability:</strong> ${bkl26.toFixed(0)}% &rarr; <strong class="${sqzWt > 0.25 ? "neg-txt" : "pos-txt"}">${bklCap.toFixed(1)}%</strong></span>` +
            `<span><strong>Reopened Break-Fix (${rcSpec.matchedHorizonAnnualOpLossRatio.toFixed(1)}:1):</strong> <span class="neg-txt">${sym}${drag56.toFixed(2)}B/yr</span> &middot; <strong>Q1 Fixed Wedge:</strong> +${q1Wdg.toFixed(2)} pp AHC</span>`;
        } else {
          lrLeftEl.innerHTML =
            `<span class="badge badge-pos" style="font-size:10.5px;">${lr.local_tax_label || "Council Rates"} &amp; Sector 4B</span>` +
            `<span><strong>2026 Annual Bill:</strong> ${sym}${(lr.local_ownrev_2026_bcurr || 0).toFixed(2)}B/yr (${Math.round(100 * (lr.local_s4b_mandate_share || 0))}% S4B Trunks)</span>` +
            `<span><strong>Backlog Liability:</strong> ${bkl26.toFixed(0)}% &rarr; <strong>${bkl56.toFixed(1)}%</strong></span>`;
          lrRightEl.innerHTML =
            `<span><strong>2056 Annual HH Rates Saving:</strong> <span style="color:${colDiv};font-weight:800;">${sgnDiv}${sym}${Math.abs(effDiv30).toFixed(0)}/yr/HH</span> (Full SS2: +${sym}${(lr.yr30_div_nat_curr_per_hh || 0).toFixed(0)}/yr, Rural +${sym}${(lr.yr30_div_rural_curr_per_hh || 0).toFixed(0)}/yr)</span>` +
            `<span style="color:var(--muted);">60-Yr SRTP Flow-PV Memo: ${sgnDiv}${sym}${Math.abs(effPv60).toFixed(1)}k/HH</span>`;
        }
      }
    }
    const payeDetEl = document.getElementById("payeMirageDetailTxt");
    if (payeDetEl) {
      const mPe = IGW_ENGINE.computePayeArmMetrics(activeProfile, itemState, LgeMig, activePayeArm);
      if (mPe) {
        const { pe, sym, ss2CutPp, c06CutPp, refCutPp, sc, yB, cutPp, r1New, ratesNew, cArr, lifts } = mPe;
        const modePrefix = (ss2CutPp > 0.01)
          ? `<strong>Active Bundle (&Delta;&tau;<sub>l</sub> = &minus;${refCutPp.toFixed(2)} pp, ${sym}${(pe.dividend_ss2_bcurr * sc).toFixed(2)}B/yr):</strong> `
          : (Math.abs(c06CutPp) > 0.01
              ? `<strong>SS2 Benchmark Ref</strong> (C06 Shock = ${c06CutPp > 0 ? "&minus;" : "+"}${Math.abs(c06CutPp).toFixed(2)} pp unbacked; Full SS2 = &minus;${pe.delta_tau_l_pp.toFixed(2)} pp / ${sym}${pe.dividend_ss2_bcurr.toFixed(2)}B/yr): `
              : `<strong>SS2 Harvest Ceiling (&Delta;&tau;<sub>l</sub> = &minus;${pe.delta_tau_l_pp.toFixed(2)} pp, ${sym}${pe.dividend_ss2_bcurr.toFixed(2)}B/yr):</strong> `);
        const rNewStr = ratesNew.map(r => r.toFixed(2) + "%").join(" / ");
        let rateSummary = "", takeHomeSummary = "";
        if (activePayeArm === 1) {
          rateSummary = `<span style="color:var(--pos);font-weight:800;">&minus;${cutPp.toFixed(2)} pp</span> all brackets &rarr; <code>[${rNewStr}]</code>`;
          takeHomeSummary = `${sym}${Math.round(yB[0] / 1000)}k: <strong>+${sym}${cArr[0]}/yr</strong> (+${lifts[0].toFixed(1)}%) | ${sym}${Math.round(yB[1] / 1000)}k: <strong>+${sym}${cArr[1]}/yr</strong> (+${lifts[1].toFixed(1)}%)`;
        } else if (activePayeArm === 2) {
          rateSummary = `<span style="color:var(--pos);font-weight:800;">&minus;${cutPp.toFixed(2)} pp</span> &le; ${sym}${Math.round(pe.mid_cap_curr / 1000)}k &rarr; <code>[${rNewStr}]</code>`;
          takeHomeSummary = `${sym}${Math.round(yB[0] / 1000)}k: <strong>+${sym}${cArr[0]}/yr</strong> (+${lifts[0].toFixed(1)}%) | ${sym}${Math.round(yB[1] / 1000)}k: <strong>+${sym}${cArr[1]}/yr</strong> (+${lifts[1].toFixed(1)}%)`;
        } else {
          rateSummary = `0–${sym}${(pe.first_thr_curr / 1000).toFixed(1)}k &rarr; <span style="color:var(--pos);font-weight:800;">${r1New.toFixed(2)}%</span> (&minus;${cutPp.toFixed(2)} pp mid) <code>[${rNewStr}]</code>`;
          takeHomeSummary = `${sym}${Math.round(yB[0] / 1000)}k: <strong>+${sym}${cArr[0]}/yr</strong> (+${lifts[0].toFixed(1)}% take-home) | ${sym}${Math.round(yB[1] / 1000)}k: <strong>+${sym}${cArr[1]}/yr</strong>`;
        }
        payeDetEl.innerHTML = `<span>${modePrefix}${rateSummary}</span><span>${takeHomeSummary}</span>`;
      }
    }
    const dcBadgeEl = document.getElementById("pmDcTelemetryBadge");
    if (dcBadgeEl && LgeMig && LgeMig.dcDiag) {
      const D = LgeMig.dcDiag;
      const sym = (IGW_ENGINE.PROFILE_SPECS && IGW_ENGINE.PROFILE_SPECS[activeProfile]) ? IGW_ENGINE.PROFILE_SPECS[activeProfile].currSym : "NZ$";
      if (!D.active) {
        dcBadgeEl.className = "badge badge-plum";
        dcBadgeEl.textContent = `2050 Y_ExDC ${sym}${D.yExDc2050.toFixed(1)}B (Enclave ${sym}${D.dcEnclave2050.toFixed(1)}B | Uncoupled)`;
      } else {
        dcBadgeEl.className = (D.phiDcN + D.phiDcS >= 1.2) ? "badge badge-pos" : "badge badge-mirage";
        const tiltSgn = D.ruralNsTiltPp >= 0 ? "+" : "";
        dcBadgeEl.textContent = `Y_ExDC ${sym}${D.yExDc2050.toFixed(1)}B vs Y_SNA ${sym}${D.ySna2050.toFixed(1)}B | Rural N-S: ${tiltSgn}${D.ruralNsTiltPp.toFixed(2)}pp`;
      }
    }
    const satDrwEl = document.getElementById("pmSatelliteTelemetryDrawer");
    if (satDrwEl && (activeLens === "lens8" || (IGW_ENGINE.getSdgFeedback && IGW_ENGINE.getSdgFeedback()) || (IGW_ENGINE.getRatesCapCamouflage && IGW_ENGINE.getRatesCapCamouflage()))) {
      satDrwEl.open = true;
    }
    const morePreEl = document.getElementById("pmMorePresetsDetails");
    if (morePreEl && morePreEl.querySelector(".preset-set-btn.active")) {
      morePreEl.open = true;
    }
    const sdgStripEl = document.getElementById("sdgTelemetryStrip");
    if (sdgStripEl && LgeMig && LgeMig.sdgOut) {
      const effSdgIdx = (activeLens === "lens1") ? 4 : activeAuditIdx;
      const S = LgeMig.sdgOut;
      const pvAtH  = S.cumSdgHealthPV25B[effSdgIdx];
      const topAtH = S.cumSdgTopkisPV25B[effSdgIdx];
      const flAtH  = S.sdgHealthFlowB[effSdgIdx];
      const prvAtH = S.sdgPrevFlowB[effSdgIdx];
      const lstAtH = S.sdgLastFlowB[effSdgIdx];
      const leAtH  = S.sdgDeltaLE20[effSdgIdx];
      const bs     = S.blindSpotsAt(effSdgIdx);
      const colPv  = pvAtH >= 0 ? "var(--pos)" : "var(--neg)";
      const colTop = topAtH >= 0 ? "var(--pos)" : "var(--neg)";
      const colLe  = leAtH >= 0 ? "var(--pos)" : "var(--neg)";
      document.getElementById("sdgKpiPvTxt").innerHTML =
        `<strong>BODE³ Health/ACC PV (@ ${YEARS[effSdgIdx]}):</strong> <span style="color:${colPv};font-weight:800;">${fmtSignedB(pvAtH)}</span> <span style="color:var(--muted);">(${fmtSignedB(flAtH)}/yr)</span>`;
      document.getElementById("sdgKpiSplitTxt").textContent =
        `Prev: ${fmtSignedB(prvAtH)}/yr | Last-Yr: ${fmtSignedB(lstAtH)}/yr`;
      document.getElementById("sdgKpiTopkisTxt").innerHTML =
        `<strong>Topkis Wedge:</strong> <span style="color:${colTop};font-weight:700;">${fmtSignedB(topAtH)}</span>`;
      document.getElementById("sdgKpiLeTxt").innerHTML =
        `<strong>Adult ΔLE₂₀:</strong> <span style="color:${colLe};font-weight:700;">${leAtH >= 0 ? "+" : ""}${leAtH.toFixed(2)}y</span>`;
      document.getElementById("sdgBlindSpotTxt").innerHTML =
        `<span><strong>Drèze–Stern Blind Spots:</strong> Tikhonov #1 <code>${bs.topTikhCode}</code> (${bs.topTikhLabel}, ${bs.topTikhVal >= 0 ? "+" : ""}${bs.topTikhVal.toFixed(2)}) &nbsp;|&nbsp; Coalition-Orth #1 <code>${bs.topCoalCode}</code> (${bs.topCoalLabel}, ${bs.topCoalVal >= 0 ? "+" : ""}${bs.topCoalVal.toFixed(2)})</span>`;
    }
  // --- WAVE FG4: VIEW F HEADLINE VS. CONSOLIDATED REALITY & 4+1+E4 SCORECARD ---
  let fg4TwoPriceOn = true;
  let fg4CorpMode = "estonian";

  function getConsolidatedRealityPayload() {
    const el = document.getElementById("fg4-consolidated-reality-data");
    if (!el) return null;
    try { return JSON.parse(el.textContent); } catch (_e) { return null; }
  }

  function ensureConsolidatedRealityPane() {
    let pane = document.getElementById("consolidatedRealityPane");
    const hdr = document.getElementById("canvasHeaderTitle");
    const card = hdr ? hdr.closest(".card") : null;
    const cv = card ? card.querySelector("canvas") : document.querySelector("canvas");
    if (!pane && cv && cv.parentNode) {
      pane = document.createElement("div");
      pane.id = "consolidatedRealityPane";
      pane.style.cssText = 'display:none; padding:12px 4px 6px 4px; font-family:-apple-system,BlinkMacSystemFont,"Inter","Segoe UI",Roboto,Helvetica,Arial,sans-serif; color:#0f293a;';
      cv.parentNode.insertBefore(pane, cv.nextSibling);
    }
    return { pane, cv };
  }

  function toggleConsolidatedRealityCanvas(isConsol) {
    const { pane, cv } = ensureConsolidatedRealityPane();
    if (cv) cv.style.display = isConsol ? "none" : "";
    if (pane) pane.style.display = isConsol ? "block" : "none";
  }

  function renderConsolidatedRealityView() {
    const { pane } = ensureConsolidatedRealityPane();
    const db = getConsolidatedRealityPayload();
    if (!pane || !db || !db.profiles || !db.profiles[activeProfile]) return;
    const P = db.profiles[activeProfile];
    const sym = P.currencySym;
    const iso = P.currencyIso;

    const phiNEl = document.getElementById("pmPhiDcNSlider");
    const phiSEl = document.getElementById("pmPhiDcSSlider");
    const phiN = phiNEl ? parseFloat(phiNEl.value || "0") : 0.0;
    const phiS = phiSEl ? parseFloat(phiSEl.value || "0") : 0.0;
    const vf = IGW_ENGINE.computeConsolidatedRealityMetrics(db, activeProfile, fg4TwoPriceOn, fg4CorpMode, phiN, phiS);
    if (!vf) return;
    const { phiMean, capRateShow, capErosShow, fdiSel, capSel, fdiSaved, capGain } = vf;
    lastExportCSV = vf.csvText;
    lastExportName = vf.exportName;

    const rowsHtml = P.mandates.map((m, idx) => {
      const isM4 = (idx === 3);
      const rowBg = isM4 ? "background:#ecfdf5; font-weight:600;" : (idx % 2 === 1 ? "background:#f8fafc;" : "");
      const ceCol = m.epCePct >= -1.5 ? "#0f705c" : "#b91c1c";
      const dCol = m.debt75PctGdp <= 50.0 ? "#0f705c" : "#b91c1c";
      const kCol = (m.kCleared === m.kTotal) ? "#0f705c" : "#9a3412";
      return `<tr style="${rowBg} border-bottom:1px solid #e2e8f0;">
        <td style="padding:7px 8px; white-space:nowrap;">${m.short}</td>
        <td style="padding:7px 6px; text-align:right;">${sym}${m.camPerHh.toLocaleString()}</td>
        <td style="padding:7px 6px; text-align:right;">${m.fdiLeakB.toFixed(1)}B</td>
        <td style="padding:7px 6px; text-align:right;">${m.onshoreS5Pct.toFixed(1)}%</td>
        <td style="padding:7px 6px; text-align:right;">${m.omegaFp.toFixed(3)}</td>
        <td style="padding:7px 6px; text-align:right; color:${ceCol};">${m.epCePct >= 0 ? "+" : ""}${m.epCePct.toFixed(2)}%</td>
        <td style="padding:7px 6px; text-align:right;">${(100.0 * m.retreatAnn).toFixed(2)}%/yr (${m.netHaircutPct.toFixed(1)}%)</td>
        <td style="padding:7px 6px; text-align:right; color:${dCol};">${m.debt75PctGdp.toFixed(1)}%</td>
        <td style="padding:7px 6px; text-align:right;">${m.fossilEndPctGdp.toFixed(2)}% / ${m.ndcDomPct.toFixed(0)}%</td>
        <td style="padding:7px 6px; text-align:right;">${m.zt3FloorB > 0 ? "+" + m.zt3FloorB.toFixed(1) + "B" : "0.0B"}</td>
        <td style="padding:7px 8px; text-align:right; color:${kCol}; white-space:nowrap;">${m.kCleared}/${m.kTotal} &middot; ${m.shadingRent}</td>
      </tr>`;
    }).join("");

    pane.innerHTML = `
      <div style="display:flex; flex-wrap:wrap; justify-content:space-between; align-items:center; gap:8px; padding:8px 10px; background:#f1f5f9; border:1px solid #cbd5e1; border-radius:8px; margin-bottom:10px; font-size:12px;">
        <div style="display:flex; flex-wrap:wrap; align-items:center; gap:12px;">
          <label style="display:inline-flex; align-items:center; gap:5px; cursor:pointer; font-weight:600;">
            <input type="checkbox" id="chkFg4TwoPrice" ${fg4TwoPriceOn ? "checked" : ""}>
            Two-Price Civil-Construction Wedge (&pi;<sub>CGPI</sub> &minus; &pi;<sub>CPI</sub> = +${P.cgpiDriftPctYr}%/yr)
          </label>
          <span style="color:#64748b;">|</span>
          <span><strong>Tier-2 Corporate Tax Lens:</strong></span>
          <button type="button" class="fg4-corp-btn" data-cmode="estonian" style="padding:2px 8px; font-size:11.5px; border-radius:5px; border:1px solid #0f705c; cursor:pointer; background:${fg4CorpMode === "estonian" ? "#0f705c" : "#ffffff"}; color:${fg4CorpMode === "estonian" ? "#ffffff" : "#0f293a"};">Estonian 0% Retained z_h</button>
          <button type="button" class="fg4-corp-btn" data-cmode="blanket" style="padding:2px 8px; font-size:11.5px; border-radius:5px; border:1px solid #9a3412; cursor:pointer; background:${fg4CorpMode === "blanket" ? "#9a3412" : "#ffffff"}; color:${fg4CorpMode === "blanket" ? "#ffffff" : "#0f293a"};">Blanket 12% CIT Cut</button>
        </div>
        <span style="font-size:11px; color:#334155;">3-Twin Basis: <code>NZ</code> &times; <code>FI</code> &times; <code>SE (Sweden Twin #3)</code> &middot; Benchmarks: <code>EE</code>, <code>DK</code></span>
      </div>

      <div style="display:grid; grid-template-columns:repeat(auto-fit, minmax(235px, 1fr)); gap:10px; margin-bottom:12px;">
        <div style="border:1px solid #cbd5e1; border-left:4px solid #b91c1c; border-radius:8px; padding:9px 11px; background:#ffffff;">
          <div style="font-size:11px; font-weight:700; text-transform:uppercase; color:#991b1b;">1. Headline Rates Cap vs. Consolidated Water/Trunk Reality</div>
          <div style="font-size:13px; margin-top:4px;">Headline Capped (2056): <strong>${sym}${P.headlineCapped2056PerHh.toLocaleString()}/HH</strong> vs. Consolidated: <strong style="color:#b91c1c;">${sym}${P.consolidated2056PerHh.toLocaleString()}/HH</strong></div>
          <div style="font-size:11.5px; color:#334155; margin-top:3px;">Hidden ${P.waterUtilityLabel} wedge: <strong>+${sym}${P.camouflageWedge2056PerHh.toLocaleString()}/HH</strong> (+${P.reopenedOpLoss2056BCurrYr}B ${iso}/yr ${P.opLossRatio.toFixed(1)}:1 break-fix drag). Real cap binding rate: <strong>${capRateShow.toFixed(2)}%/yr</strong> (${capErosShow.toFixed(1)}% Yr-30 CGPI purchasing-power erosion vs. ${P.cgpiErosion30YrSs2Pct}% in SS2; Reform consolidated: <strong style="color:#0f705c;">${sym}${P.reformConsolidated2056PerHh.toLocaleString()}/HH</strong>).</div>
        </div>

        <div style="border:1px solid #cbd5e1; border-left:4px solid #0f705c; border-radius:8px; padding:9px 11px; background:#ffffff;">
          <div style="font-size:11px; font-weight:700; text-transform:uppercase; color:#0f705c;">2. Quadruple-Entry 4-Sector SFC &amp; FDI Leakage (Table 46)</div>
          <div style="font-size:13px; margin-top:4px;">60-Yr FDI Dividend Leak: <strong>${fdiSel.toFixed(1)}B ${iso}</strong> &middot; Onshore CapEx: <strong>${capSel.toFixed(1)}B ${iso}</strong></div>
          <div style="font-size:11.5px; color:#334155; margin-top:3px;">Piercing corporate veil (&phi;<sub>FDI</sub> = ${P.phiFdiMeanPrivPct}% private mean): Estonian 0% retained expensing saves <strong style="color:#0f705c;">${fdiSaved}B ${iso}</strong> in offshore dividend leakage and adds <strong style="color:#0f705c;">+${capGain}B ${iso}</strong> onshore CapEx vs. blanket 12% CIT cut. Unified &theta;<sub>comm</sub> = ${P.thetaCommPct}% (S3 pass-through ${P.s3PassThroughPct}% vs. S1 ${P.s1PassThroughPct}%); offshore catastrophe reinsurance = ${P.offshoreReinsurancePct}%.</div>
        </div>

        <div style="border:1px solid #cbd5e1; border-left:4px solid #1d4ed8; border-radius:8px; padding:9px 11px; background:#ffffff;">
          <div style="font-size:11px; font-weight:700; text-transform:uppercase; color:#1e40af;">3. Headline Y_SNA Compute vs. Exergy &amp; HVDC Reality (Axis 4)</div>
          <div style="font-size:13px; margin-top:4px;">Useful-Work Ratio e<sub>N</sub>/e<sub>F</sub>: <strong>${P.exergyUsefulWorkRatio}x</strong> &middot; Live &phi;<sub>DC</sub> Mean: <strong>${phiMean.toFixed(2)}</strong></div>
          <div style="font-size:11.5px; color:#334155; margin-top:3px;">Unconditioned hyperscale enclaves (&phi;<sub>DC</sub> = 0) inflate headline <code>Y_SNA</code> while tightening trunk <code>&mu;_HVDC</code> congestion and fuel-chokepoint exposure. Conditioned firming (&phi;<sub>DC</sub> &rarr; 1) + CERF cuts fossil imports from <strong>${P.fossilImportSs0PctGdp}%</strong> to <strong style="color:#0f705c;">${P.fossilImportSs2PctGdp}% GDP</strong> and closes <strong>${P.ndcDomesticClosureSs2Pct}%</strong> of Paris NDC domestically.</div>
        </div>

        <div style="border:1px solid #cbd5e1; border-left:4px solid #7c3aed; border-radius:8px; padding:9px 11px; background:#ffffff;">
          <div style="font-size:11px; font-weight:700; text-transform:uppercase; color:#6d28d9;">4. Restock-Blind Bailouts vs. Pre-Shock SS2 Buffers (Table 43D)</div>
          <div style="font-size:13px; margin-top:4px;">SS0 Retreat: <strong style="color:#b91c1c;">${(100.0 * P.mandates[0].retreatAnn).toFixed(2)}%/yr</strong> vs. Pre-Shock SS2: <strong style="color:#0f705c;">0.00%/yr</strong></div>
          <div style="font-size:11.5px; color:#334155; margin-top:3px;">Private underwriting is stock-aware yet restock-blind once SS0 troughs breach threshold (${P.mandates[0].netHaircutPct}% raw haircut; provincial &omega;<sub>FP</sub> drops to ${P.mandates[0].omegaFp}). Pre-emptive SS2 slack keeps sub-cells above retreat threshold (0% buyout liability; &omega;<sub>FP</sub> = ${P.mandates[3].omegaFp}).</div>
        </div>
      </div>

      <div style="overflow-x:auto; border:1px solid #cbd5e1; border-radius:8px; background:#ffffff;">
        <table style="width:100%; border-collapse:collapse; font-size:11.6px; font-variant-numeric:tabular-nums;">
          <thead>
            <tr style="background:#0f293a; color:#ffffff; text-align:right;">
              <th style="padding:7px 8px; text-align:left;">Canonical Mandate (Table 47)</th>
              <th style="padding:7px 6px;" title="Axis 1: Year-30 Rates-Cap Water/Utility Camouflage Wedge per Household">Ax1: Cap Wedge</th>
              <th style="padding:7px 6px;" title="Axis 1: 60-Year Cumulative Foreign FDI Dividend Outflow">Ax1: FDI Leak</th>
              <th style="padding:7px 6px;" title="Axis 1: Onshore Dual-Use Security Retention Share">Ax1: Onshore S5</th>
              <th style="padding:7px 6px;" title="Axis 2: Post-Shock Epicentre High-Productivity Firm Share">Ax2: Firm &omega;<sub>FP</sub></th>
              <th style="padding:7px 6px;" title="Axis 2: Epicentre Consumption-Equivalent Welfare Shift">Ax2: Epicentre CE</th>
              <th style="padding:7px 6px;" title="Axis 3: Annual Regional Parcel Retreat Rate &amp; Net Uncompensated Haircut">Ax3: Retreat (Haircut)</th>
              <th style="padding:7px 6px;" title="Axis 3: Year-75 Decadal-Shocked Net Public Debt (% GDP)">Ax3: Yr-75 Debt</th>
              <th style="padding:7px 6px;" title="Axis 4: Terminal Fossil Import Bill (% GDP) / Domestic NDC Closure Share">Ax4: Fossil / NDC</th>
              <th style="padding:7px 6px;" title="Axis 5: Conservative Zero-Tier-3 Direct Gate Resilience Option Value Floor (PV 2%)">Ax5: Zero-T3 Floor</th>
              <th style="padding:7px 8px;" title="Layer E4: Citizens Assembly K01-K15 Contracts Cleared &amp; Strategic Floor-Shading Rent">E4: K01–K15 &amp; Core</th>
            </tr>
          </thead>
          <tbody>${rowsHtml}</tbody>
        </table>
      </div>
      <div style="margin-top:6px; font-size:11px; color:#475569; display:flex; justify-content:space-between; flex-wrap:wrap; gap:6px;">
        <span>${db.epistemicStamp}</span>
        <span>Quadruple-Entry HH + Firm + Consolidated Gov + RoW Closure Error &lt; 10<sup>&minus;12</sup></span>
      </div>
    `;

    const chkTp = document.getElementById("chkFg4TwoPrice");
    if (chkTp) {
      chkTp.addEventListener("change", () => {
        fg4TwoPriceOn = chkTp.checked;
        renderConsolidatedRealityView();
      });
    }
    pane.querySelectorAll(".fg4-corp-btn").forEach(b => {
      b.addEventListener("click", () => {
        fg4CorpMode = b.dataset.cmode;
        renderConsolidatedRealityView();
      });
    });
  }
  // --- END WAVE FG4 VIEW F ---

    // Dispatch View
    const shortLensDyn = (activeLens === "lens1") ? `4-Yr OBEGALx Cash (${lCtxKpi.fyRange})` : lInfo.short;
    document.getElementById("canvasHeaderSub").textContent = `[${activeProfile} · ${lCtxKpi.shortLabel}] Evaluated under ${lInfo.tag}${horizonBadgeSuffix.replace(String(YEARS[activeAuditIdx]), String(lCtxKpi.shiftYr(YEARS[activeAuditIdx])))} (${shortLensDyn})`;
    toggleConsolidatedRealityCanvas(activeView === "consolidated");
    if (activeView === "multipliers") {
      document.getElementById("canvasHeaderTitle").textContent = "View A — Individual & Logical Group Outcomes";
      renderMultipliersView(activeIdx0);
    } else if (activeView === "wedges") {
      document.getElementById("canvasHeaderTitle").textContent = "View B — Set-Algebraic Additionality Bridge & Shapley Attribution";
      renderWedgesView(activeIdx0);
    } else if (activeView === "trajectory") {
      document.getElementById("canvasHeaderTitle").textContent = `View C — ${lCtxKpi.yPreStart}–${lCtxKpi.yStart} Run-Up & ${lCtxKpi.yStart}–${lCtxKpi.yEnd} ${lCtxKpi.shortLabel} Trajectory`;
      renderTrajectoryView(activeIdx0);
    } else if (activeView === "lenses") {
      document.getElementById("canvasHeaderTitle").textContent = "View D — 8-Framework Public-Finance, Actuarial & UN SDG/BODE³ Translator";
      renderLensesView(activeIdx0);
    } else if (activeView === "consolidated") {
      document.getElementById("canvasHeaderTitle").textContent = "View F — Headline vs. Consolidated Reality & 4+1+E4 Fiduciary Scorecard";
      document.getElementById("canvasHeaderSub").textContent = `[${activeProfile}] Quadruple-Entry 4-Sector SFC (Table 46), Two-Price CGPI Cap & Mandates M1–M4 (Table 47)`;
      renderConsolidatedRealityView();
    } else {
      document.getElementById("canvasHeaderTitle").textContent = `View E — ACC Actuarial Crown Fiscal & WideGDP Valuation (${lCtxKpi.shiftYr(YEARS[activeAuditIdx])} Audit)`;
      document.getElementById("canvasHeaderSub").textContent = `[${activeProfile}] Rolling H = 25-Yr Continuation Valuation (2.0% Central vs. 8.0% Sens., 30% Attribution Haircut)`;
      renderActuarialView(activeIdx0);
    }
    const trajSub = document.getElementById("trajectorySubBar");
    if (trajSub) trajSub.style.display = (activeView === "trajectory") ? "block" : "none";
    const actSub = document.getElementById("actuarialSubBar");
    if (actSub) actSub.style.display = (activeView === "actuarial") ? "block" : "none";
    if (activePage === 2) {
      renderEraSwitchingTelemetry();
    }
  }

  function renderEraSwitchingTelemetry() {
    const stepEl = document.getElementById("eraSwStepSummaryTxt");
    const chainEl = document.getElementById("eraSwChainSummaryTxt");
    if (!stepEl || !chainEl) return;
    const sym = (IGW_ENGINE.PROFILE_SPECS && IGW_ENGINE.PROFILE_SPECS[activeProfile])
      ? IGW_ENGINE.PROFILE_SPECS[activeProfile].currSym
      : "NZ$";
    const uAct = stateToUVec(itemState);
    const swLive = IGW_ENGINE.evaluateLiveEraSwitchingTelemetry(activeReferenceEra, uAct);
    const tr = swLive.activeStep;
    const dE = swLive.deltaVsEnacted;
    const showDelta = swLive.hasReferenceEra && swLive.isModifiedFromEnacted;

    const fmtDeltaB = val => {
      if (!showDelta || Math.abs(val) < 0.0005) return "";
      const col = val < 0 ? "var(--pos)" : "var(--neg)";
      const sgn = val > 0 ? "+" : "-";
      return ` <span style="color:${col};font-size:10.5px;font-weight:700;">(${sgn}${sym}${Math.abs(val).toFixed(2)}B vs Enacted)</span>`;
    };
    const fmtDeltaFte = val => {
      if (!showDelta || Math.abs(val) < 0.5) return "";
      const col = val < 0 ? "var(--pos)" : "var(--neg)";
      const sgn = val > 0 ? "+" : "-";
      return ` <span style="color:${col};font-size:10.5px;font-weight:700;">(${sgn}${Math.round(Math.abs(val)).toLocaleString()} vs Enacted)</span>`;
    };
    const fmtDeltaRat = val => {
      if (!showDelta || Math.abs(val) < 0.0005) return "";
      const col = val < 0 ? "var(--pos)" : "var(--neg)";
      const sgn = val > 0 ? "+" : "-";
      return ` <span style="color:${col};font-size:10.5px;font-weight:700;">(${sgn}${Math.abs(val).toFixed(3)})</span>`;
    };

    const vSpecNow = IGW_ENGINE.getLtfmVintageSpec ? IGW_ENGINE.getLtfmVintageSpec() : null;
    const ltfmTagNow = vSpecNow ? vSpecNow.shortLabel : "2025 LTFM";
    const ltfmBadgeEl = document.getElementById("eraActiveLtfmBadge");
    if (ltfmBadgeEl) {
      ltfmBadgeEl.textContent = ltfmTagNow;
      ltfmBadgeEl.className = (vSpecNow && !vSpecNow.isCanonical2025) ? "badge badge-pos" : "badge badge-plum";
      ltfmBadgeEl.title = vSpecNow ? vSpecNow.label : "2025 Treasury LTFM";
    }
    const stepBadgeTxt = swLive.hasReferenceEra
      ? `${swLive.priorLabel} &rarr; ${swLive.eraShortLabel}${swLive.isModifiedFromEnacted ? " (Edited)" : ""} (${swLive.profileAnchor} &middot; ${ltfmTagNow})`
      : `${swLive.priorLabel} &rarr; Active Selection (${ltfmTagNow})`;

    stepEl.innerHTML =
      `<span class="badge badge-pos" style="font-size:10.3px;">Transition: ${stepBadgeTxt}</span> ` +
      `<span><strong>Startup Sunk:</strong> ${sym}${tr.totalStartupSunkB.toFixed(2)}B${fmtDeltaB(dE.startupSunkB)}</span> &middot; ` +
      `<span><strong>Wind-Down / Break Fees:</strong> <span style="color:${tr.totalWindDownSunkB > 0.001 ? "var(--neg)" : "inherit"};font-weight:700;">${sym}${tr.totalWindDownSunkB.toFixed(2)}B</span>${fmtDeltaB(dE.windDownSunkB)}</span> &middot; ` +
      `<span><strong>Displaced Staff:</strong> <span style="color:${tr.totalJobLossFte > 0.5 ? "var(--neg)" : "inherit"};font-weight:700;">${Math.round(tr.totalJobLossFte).toLocaleString()} FTE</span>${fmtDeltaFte(dE.jobLossFte)}</span> &middot; ` +
      `<span><strong>Churn Ratchet:</strong> ${tr.totalChurnRatchet.toFixed(3)}${fmtDeltaRat(dE.churnRatchet)}</span>`;

    const L = swLive.liveRebuildChain;
    const pathStr = swLive.pathShortLabels.join("&rarr;");
    const avSunk = swLive.liveAvoidableSunkB;
    const avFte = swLive.liveAvoidableFte;
    const avRat = swLive.liveAvoidableChurnRatchet;
    const avCol = (avSunk > 0.005) ? "var(--neg)" : "var(--pos)";
    const avSgn = (avSunk >= -0.0005) ? "+" : "-";
    const dChain = swLive.deltaChainWhipsawVsEraEnactedB;
    const chainDeltaHtml = (showDelta && Math.abs(dChain) >= 0.005)
      ? ` <span style="color:${dChain < 0 ? "var(--pos)" : "var(--neg)"};font-weight:700;">(${dChain > 0 ? "+" : "-"}${sym}${Math.abs(dChain).toFixed(2)}B vs Era Enacted)</span>`
      : "";

    chainEl.innerHTML =
      `<strong>Path (${pathStr}):</strong> ` +
      `Whipsaw Excess <strong style="color:${L.totalWhipsawExcessB > 0.005 ? "var(--neg)" : "var(--pos)"};">+${sym}${L.totalWhipsawExcessB.toFixed(2)}B</strong>${chainDeltaHtml} &middot; ` +
      `vs ${swLive.durableLabel}: ` +
      `Avoidable Sunk <strong style="color:${avCol};">${avSgn}${sym}${Math.abs(avSunk).toFixed(2)}B</strong> &middot; ` +
      `Avoidable Churn <strong style="color:${avFte > 0.5 ? "var(--neg)" : "var(--pos)"};">${Math.round(avFte).toLocaleString()} FTE</strong> ` +
      `(Ratchet ${avRat >= 0 ? "+" : ""}${avRat.toFixed(3)})`;
  }

  const CONTEMP_BLOCKS_HINT_HTML =
    'Blocks: <code>C01–11</code> Announced | <code>C21–31</code> Unannounced/Urgency | <code>C41</code> Hyperbolic | <code>C51</code> NDC | <code>+C71–78</code> <code>SS1</code>/<code>SS2</code> (<code>harv15</code>/<code>20</code>/<code>25</code>).';
  const HIST_BLOCKS_HINT_HTML =
    CONTEMP_BLOCKS_HINT_HTML.slice(0, -1) +
    ' | Historical: <code>K01–05</code>, <code>E01–05</code>, <code>A01–06</code> &amp; <code>era_*</code>.';

  function getActivePresetExprFromDom() {
    const actBtn = document.querySelector(".preset-set-btn.active");
    return actBtn ? (actBtn.dataset.expr || "") : "";
  }

  function getActiveEnvModeFromDom() {
    const actEnv = document.querySelector(".era-env-btn.active");
    return actEnv ? (actEnv.dataset.env || "") : "";
  }

  function savePageSnapshot(pageNum) {
    if (pageNum === 1) {
      pageSnapshots.contemporary = {
        itemState: itemState.map((s, i) => (CAT[i].codeNum >= 100 ? 0 : s)),
        activeProfile,
        activeLens,
        activeAuditIdx,
        activeHarvYrs,
        activePersistMode,
        activeView,
        activePresetExpr: getActivePresetExprFromDom()
      };
    } else if (pageNum === 2) {
      const chkProf = document.getElementById("chkEraMatchProfile");
      const chkLtfm = document.getElementById("chkEraMatchLtfm");
      pageSnapshots.historical = {
        itemState: itemState.slice(),
        activeEraId: activeReferenceEra || "",
        midEraShockMode: activeMidEraShockMode || "pre",
        activeEnvMode: getActiveEnvModeFromDom(),
        matchEraProfile: chkProf ? Boolean(chkProf.checked) : true,
        matchEraLtfm: chkLtfm ? Boolean(chkLtfm.checked) : true,
        activeLtfmVintageId: activeLtfmVintageId || (IGW_ENGINE.CANONICAL_LTFM_ID || "LTFM_2025"),
        activeProfile,
        activeLens,
        activeAuditIdx,
        activeHarvYrs,
        activePersistMode,
        activeView,
        activePresetExpr: getActivePresetExprFromDom()
      };
    }
  }

  function syncSharedControlButtonsToState(presetExpr, envMode) {
    document.querySelectorAll(".prof-lens-btn").forEach(b => b.classList.toggle("active", b.dataset.prof === activeProfile));
    const lensSel = document.getElementById("lensSelect");
    if (lensSel) lensSel.value = activeLens;
    document.querySelectorAll(".audit-yr-btn").forEach(b => b.classList.toggle("active", parseInt(b.dataset.idx, 10) === activeAuditIdx));
    document.querySelectorAll(".harv-sched-btn").forEach(b => b.classList.toggle("active", parseInt(b.dataset.yrs, 10) === activeHarvYrs));
    document.querySelectorAll(".persist-mode-btn").forEach(b => b.classList.toggle("active", b.dataset.pmode === activePersistMode));
    document.querySelectorAll(".view-btn").forEach(b => b.classList.toggle("active", b.dataset.view === activeView));
    document.querySelectorAll(".preset-set-btn").forEach(b => b.classList.toggle("active", Boolean(presetExpr) && b.dataset.expr === presetExpr));
    document.querySelectorAll(".era-env-btn").forEach(b => b.classList.toggle("active", Boolean(envMode) && b.dataset.env === envMode));
  }

  function restorePageSnapshot(pageNum) {
    if (pageNum === 1) {
      const s = pageSnapshots.contemporary;
      itemState = s.itemState.map((v, i) => (CAT[i].codeNum >= 100 ? 0 : v));
      activeProfile = s.activeProfile;
      activeLens = s.activeLens;
      activeAuditIdx = s.activeAuditIdx;
      activeHarvYrs = s.activeHarvYrs;
      activePersistMode = s.activePersistMode;
      activeView = s.activeView;
      activeReferenceEra = "";
      activeMidEraShockMode = "pre";
      eraRefUVec = new Array(CAT.length).fill(0.0);
      activeLtfmVintageId = "LTFM_2025";
      if (IGW_ENGINE.setActiveLtfmVintage) {
        IGW_ENGINE.setActiveLtfmVintage("LTFM_2025");
      }
      syncSharedControlButtonsToState(s.activePresetExpr, "");
    } else if (pageNum === 2) {
      const s = pageSnapshots.historical;
      itemState = s.itemState.slice();
      activeReferenceEra = s.activeEraId || "";
      activeMidEraShockMode = s.midEraShockMode || "pre";
      eraRefUVec = activeReferenceEra ? IGW_ENGINE.getEraUVec(activeReferenceEra) : new Array(CAT.length).fill(0.0);
      activeProfile = s.activeProfile;
      activeLens = s.activeLens;
      activeAuditIdx = s.activeAuditIdx;
      activeHarvYrs = s.activeHarvYrs;
      activePersistMode = s.activePersistMode;
      activeView = s.activeView;
      const chkProf = document.getElementById("chkEraMatchProfile");
      if (chkProf) chkProf.checked = Boolean(s.matchEraProfile);
      const chkLtfm = document.getElementById("chkEraMatchLtfm");
      if (chkLtfm) chkLtfm.checked = Boolean(s.matchEraLtfm);
      document.querySelectorAll(".era-ref-btn").forEach(b => b.classList.toggle("active", (b.dataset.era || "") === activeReferenceEra));
      syncEraLtfmSelection(false);
      syncSharedControlButtonsToState(s.activePresetExpr, s.activeEnvMode);
    }
  }

  function applyPageVisibilityAndHeaders() {
    document.querySelectorAll(".nav-tab").forEach(t => {
      const p = parseInt(t.dataset.page || "1", 10);
      t.classList.toggle("active", p === activePage);
    });
    const wbPane = document.getElementById("workbenchPane");
    const rmPane = document.getElementById("readmePane");
    if (wbPane) wbPane.classList.toggle("active", activePage === 1 || activePage === 2);
    if (rmPane) rmPane.classList.toggle("active", activePage === 3);

    const eraCard = document.getElementById("pmEraExplorerCard");
    if (eraCard) eraCard.style.display = (activePage === 2) ? "" : "none";

    const sbTitle = document.getElementById("sidebarCatalogHdrTitle");
    if (sbTitle) {
      sbTitle.innerHTML = (activePage === 2)
        ? 'Accumulated Era Catalog by Lane (<code>C01–78</code>, <code>K01–05</code>, <code>E01–05</code>, <code>A01–06</code>)'
        : 'Atomic Commitments by Lane (<code>C01–C78</code>)';
    }
    const blkHint = document.getElementById("pmCard1BlocksHint");
    if (blkHint) {
      blkHint.innerHTML = (activePage === 2) ? HIST_BLOCKS_HINT_HTML : CONTEMP_BLOCKS_HINT_HTML;
    }
  }

  function switchToPage(targetPage, skipRender) {
    const nextPg = (targetPage === 2 || targetPage === 3) ? targetPage : 1;
    if (nextPg === activePage) {
      applyPageVisibilityAndHeaders();
      if (nextPg !== 3 && !skipRender) syncUIAndRender();
      return;
    }
    if (activePage === 1 || activePage === 2) {
      savePageSnapshot(activePage);
      lastExplorerPage = activePage;
    }
    activePage = nextPg;
    if (activePage === 1 || activePage === 2) {
      lastExplorerPage = activePage;
      restorePageSnapshot(activePage);
      applyPageVisibilityAndHeaders();
      buildSidebar();
      if (!skipRender) syncUIAndRender();
    } else {
      applyPageVisibilityAndHeaders();
      if (window.MathJax && window.MathJax.typesetPromise) window.MathJax.typesetPromise();
    }
  }

  // Event Listeners
  document.querySelectorAll(".nav-tab").forEach(tab => {
    tab.addEventListener("click", () => {
      const targetPg = parseInt(tab.dataset.page || (tab.dataset.tab === "readmePane" ? "3" : "1"), 10);
      switchToPage(targetPg, false);
    });
  });

  document.querySelectorAll(".readme-return-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      const targetPg = parseInt(btn.dataset.returnPage || String(lastExplorerPage || 1), 10);
      switchToPage(targetPg, false);
    });
  });

  document.querySelectorAll(".preset-set-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      document.querySelectorAll(".preset-set-btn").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      applyExpressionString(btn.dataset.expr);
      const nAct = itemState.filter(s => s !== 0).length;
      if (nAct === 1) {
        activeView = "trajectory";
        document.querySelectorAll(".view-btn").forEach(v => v.classList.toggle("active", v.dataset.view === "trajectory"));
      }
      syncUIAndRender();
    });
  });

  document.getElementById("btnApplyExpr").addEventListener("click", () => {
    document.querySelectorAll(".preset-set-btn").forEach(b => b.classList.remove("active"));
    applyExpressionString(document.getElementById("setExprInput").value);
    syncUIAndRender();
  });

  document.getElementById("setExprInput").addEventListener("keydown", e => {
    if (e.key === "Enter") document.getElementById("btnApplyExpr").click();
  });

  document.getElementById("btnInvertSigns").addEventListener("click", () => {
    itemState = itemState.map((s, i) => {
      if (!isRowVisibleOnPage(CAT[i])) return 0;
      if (CAT[i].posOnly) return Math.abs(s) > 1e-9 ? +1 : 0;
      return Math.abs(s) < 1e-9 ? 0 : -s;
    });
    document.querySelectorAll(".preset-set-btn").forEach(b => b.classList.remove("active"));
    document.querySelectorAll(".era-env-btn").forEach(b => b.classList.remove("active"));
    syncUIAndRender();
  });

  document.getElementById("lensSelect").addEventListener("change", e => {
    const prevLens = activeLens;
    activeLens = e.target.value;
    if ((activeLens === "lens6" || activeLens === "lens7") && prevLens !== "lens6" && prevLens !== "lens7" && activeAuditIdx === 42) {
      activeAuditIdx = 5; // Default ParliamentaryYr-5 (2028) Audit when entering ACC Actuarial lenses
      document.querySelectorAll(".audit-yr-btn").forEach(b => b.classList.toggle("active", parseInt(b.dataset.idx, 10) === activeAuditIdx));
    }
    syncUIAndRender();
  });

  document.querySelectorAll(".sdg-fb-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      const onFlag = (btn.dataset.sdgfb === "on");
      if (IGW_ENGINE.setSdgFeedback) IGW_ENGINE.setSdgFeedback(onFlag);
      document.querySelectorAll(".sdg-fb-btn").forEach(b => b.classList.toggle("active", (b.dataset.sdgfb === "on") === onFlag));
      const fbBadge = document.getElementById("sdgFbBadge");
      if (fbBadge) {
        fbBadge.className = onFlag ? "badge badge-pos" : "badge badge-plum";
        fbBadge.textContent = onFlag ? "+Health/ACC & Morb." : "Lenses 1–7 Floor";
      }
      syncUIAndRender();
    });
  });

  document.querySelectorAll(".view-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      activeView = btn.dataset.view;
      document.querySelectorAll(".view-btn").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      syncUIAndRender();
    });
  });

  document.getElementById("btnExportCSV").addEventListener("click", () => {
    const blob = new Blob([lastExportCSV], { type: "text/csv;charset=utf-8;" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url; a.download = lastExportName;
    document.body.appendChild(a); a.click(); document.body.removeChild(a);
    URL.revokeObjectURL(url);
  });

  document.getElementById("btnCopyCLI").addEventListener("click", () => {
    const expr = stateToCanonicalExpr(itemState);
    const cmd = `Plot_LTFM_Coalition_Shock_Mirage('${expr}');`;
    if (navigator.clipboard) navigator.clipboard.writeText(cmd);
    const btn = document.getElementById("btnCopyCLI");
    const orig = btn.textContent;
    btn.textContent = "Copied CLI!";
    setTimeout(() => { btn.textContent = orig; }, 1400);
  });

  window.addEventListener("resize", () => {
    if (document.getElementById("workbenchPane").classList.contains("active")) syncUIAndRender();
  });

  document.querySelectorAll(".persist-mode-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      activePersistMode = btn.dataset.pmode;
      document.querySelectorAll(".persist-mode-btn").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      syncUIAndRender();
    });
  });

  document.querySelectorAll(".harv-sched-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      activeHarvYrs = parseInt(btn.dataset.yrs, 10);
      document.querySelectorAll(".harv-sched-btn").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      syncUIAndRender();
    });
  });

  document.querySelectorAll(".prof-lens-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      activeProfile = btn.dataset.prof;
      document.querySelectorAll(".prof-lens-btn").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      syncUIAndRender();
    });
  });

  document.querySelectorAll(".audit-yr-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      activeAuditIdx = parseInt(btn.dataset.idx, 10);
      document.querySelectorAll(".audit-yr-btn").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      syncUIAndRender();
    });
  });

  document.querySelectorAll(".act-reg-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      activeActScope = btn.dataset.reg;
      document.querySelectorAll(".act-reg-btn").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      syncUIAndRender();
    });
  });

  // Wave NS4 Dual (phi_DC_N, phi_DC_S) Slider & Coupling Listeners
  const chkPmDc = document.getElementById("chkPmDcCouple");
  const sldPmN  = document.getElementById("pmPhiDcNSlider");
  const sldPmS  = document.getElementById("pmPhiDcSSlider");
  function syncPmDcControls(autoEnable) {
    if (!chkPmDc || !sldPmN || !sldPmS) return;
    if (autoEnable && !chkPmDc.checked) chkPmDc.checked = true;
    const pN = parseFloat(sldPmN.value);
    const pS = parseFloat(sldPmS.value);
    document.getElementById("pmPhiDcNTxt").textContent = pN.toFixed(2);
    document.getElementById("pmPhiDcSTxt").textContent = pS.toFixed(2);
    if (IGW_ENGINE.setDcConditionality) IGW_ENGINE.setDcConditionality(chkPmDc.checked, pN, pS);
    syncUIAndRender();
  }
  if (chkPmDc) chkPmDc.addEventListener("change", () => syncPmDcControls(false));
  if (sldPmN)  sldPmN.addEventListener("input",  () => syncPmDcControls(true));
  if (sldPmS)  sldPmS.addEventListener("input",  () => syncPmDcControls(true));

  const btnExpLanes = document.getElementById("btnExpandAllLanes");
  const btnFocLanes = document.getElementById("btnFocusEnergyLanes");
  const btnColLanes = document.getElementById("btnCollapseAllLanes");
  function applyLaneSet(toCollapse) {
    collapsedLanes.clear();
    toCollapse.forEach(ln => collapsedLanes.add(ln));
    [1, 2, 3, 4].forEach(ln => {
      const g = document.getElementById(`laneGrp_${ln}`);
      if (g) g.classList.toggle("collapsed", collapsedLanes.has(ln));
    });
    if (btnFocLanes) btnFocLanes.classList.toggle("active", collapsedLanes.has(1) && collapsedLanes.has(2) && !collapsedLanes.has(3));
  }
  if (btnExpLanes) btnExpLanes.addEventListener("click", () => applyLaneSet([]));
  if (btnFocLanes) btnFocLanes.addEventListener("click", () => {
    const alreadyFocused = collapsedLanes.has(1) && collapsedLanes.has(2) && !collapsedLanes.has(3);
    applyLaneSet(alreadyFocused ? [] : [1, 2]);
  });
  if (btnColLanes) btnColLanes.addEventListener("click", () => applyLaneSet([1, 2, 3, 4]));

  document.querySelectorAll(".paye-arm-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      activePayeArm = parseInt(btn.dataset.arm, 10) || 2;
      document.querySelectorAll(".paye-arm-btn").forEach(b => b.classList.toggle("active", parseInt(b.dataset.arm, 10) === activePayeArm));
      syncUIAndRender();
    });
  });

  document.querySelectorAll(".traj-ref-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      activeTrajRefMode = btn.dataset.tmode || "level";
      document.querySelectorAll(".traj-ref-btn").forEach(b => b.classList.toggle("active", b.dataset.tmode === activeTrajRefMode));
      syncUIAndRender();
    });
  });
  const trajGuideBtn = document.getElementById("trajGuideToggleBtn");
  if (trajGuideBtn) {
    trajGuideBtn.addEventListener("click", () => {
      const drw = document.getElementById("trajPlainGuideDrawer");
      if (!drw) return;
      const isOpen = (drw.style.display !== "none");
      drw.style.display = isOpen ? "none" : "block";
      trajGuideBtn.innerHTML = isOpen
        ? "&#128214; Explain Ledger &amp; Shorthand &#9662;"
        : "&#128214; Hide Ledger Explanation &#9652;";
      trajGuideBtn.style.background = isOpen ? "#e2e8f0" : "#ccebe3";
    });
  }

  const chkRcCam = document.getElementById("chkRatesCapCamouflage");
  if (chkRcCam) {
    chkRcCam.addEventListener("change", () => {
      IGW_ENGINE.setRatesCapCamouflage(chkRcCam.checked);
      syncUIAndRender();
    });
  }
    function syncEraLtfmSelection(pairCommitmentOnShock) {
      const chkLtfm = document.getElementById("chkEraMatchLtfm");
      const lblLtfm = document.getElementById("lblEraMatchLtfmTxt");
      const wrapShk = document.getElementById("eraMidShockToggleWrap");
      const btnPre  = document.getElementById("btnEraLtfmPre");
      const btnShk  = document.getElementById("btnEraLtfmShock");
      const matchOn = (!chkLtfm || chkLtfm.checked);
      if (lblLtfm) {
        lblLtfm.textContent = matchOn ? "Match Era LTFM" : "Lock 2025 LTFM";
      }
      const meta = activeReferenceEra ? IGW_ENGINE.resolveEraPresetMeta(activeReferenceEra) : null;
      const hasShockVin = Boolean(meta && meta.shockLtfmVintage && IGW_ENGINE.LTFM_VINTAGES && IGW_ENGINE.LTFM_VINTAGES[meta.shockLtfmVintage]);
      if (wrapShk && btnPre && btnShk) {
        if (matchOn && hasShockVin) {
          const vPre = IGW_ENGINE.LTFM_VINTAGES[meta.ltfmVintage];
          const vShk = IGW_ENGINE.LTFM_VINTAGES[meta.shockLtfmVintage];
          wrapShk.style.display = "inline-flex";
          btnPre.textContent = (vPre && vPre.toggleLabel) ? vPre.toggleLabel : "Pre-Shock";
          btnPre.title = vPre ? vPre.label : "";
          btnShk.textContent = (vShk && vShk.toggleLabel) ? vShk.toggleLabel : "Post-Shock";
          btnShk.title = vShk ? vShk.label : "";
          const isShk = (activeMidEraShockMode === "shock");
          btnPre.classList.toggle("active", !isShk);
          btnShk.classList.toggle("active", isShk);
          btnPre.style.background = !isShk ? "#0f705c" : "transparent";
          btnPre.style.color = !isShk ? "#ffffff" : "#334155";
          btnShk.style.background = isShk ? "#b91c1c" : "transparent";
          btnShk.style.color = isShk ? "#ffffff" : "#334155";
        } else {
          wrapShk.style.display = "none";
        }
      }
      if (!IGW_ENGINE.setActiveLtfmVintage) return;
      if (activePage === 1) {
        activeLtfmVintageId = "LTFM_2025";
        IGW_ENGINE.setActiveLtfmVintage("LTFM_2025");
        return;
      }
      if (activeReferenceEra && matchOn && meta) {
        const chosenVid = (hasShockVin && activeMidEraShockMode === "shock")
          ? meta.shockLtfmVintage
          : (meta.ltfmVintage || IGW_ENGINE.CANONICAL_LTFM_ID);
        activeLtfmVintageId = chosenVid;
        IGW_ENGINE.setActiveLtfmVintage(chosenVid);
        if (pairCommitmentOnShock && hasShockVin && activeMidEraShockMode === "shock") {
          const vShk = IGW_ENGINE.LTFM_VINTAGES[chosenVid];
          if (vShk && vShk.pairedShockCodeNum > 0) {
            const pPair = IGW_ENGINE.CODE_TO_POS[vShk.pairedShockCodeNum];
            if (pPair !== undefined && Math.abs(itemState[pPair]) < 1e-9) {
              const uEnactPair = eraRefUVec[pPair] || 1.0;
              itemState[pPair] = IGW_ENGINE.uDialToState(uEnactPair, pPair);
            }
          }
        }
      } else {
        activeLtfmVintageId = IGW_ENGINE.CANONICAL_LTFM_ID || "LTFM_2025";
        IGW_ENGINE.setActiveLtfmVintage(activeLtfmVintageId);
      }
    }

    function setReferenceEraMode(eraId) {
      activeReferenceEra = eraId || "";
      activeMidEraShockMode = "pre";
      document.querySelectorAll(".era-ref-btn").forEach(b => b.classList.toggle("active", (b.dataset.era || "") === activeReferenceEra));
      document.querySelectorAll(".era-env-btn").forEach(b => b.classList.remove("active"));
      if (activeReferenceEra) {
        const meta = IGW_ENGINE.resolveEraPresetMeta(activeReferenceEra);
        eraRefUVec = IGW_ENGINE.getEraUVec(activeReferenceEra);
        itemState = IGW_ENGINE.uVecToStateArr(eraRefUVec);
        document.querySelectorAll(".preset-set-btn").forEach(b => b.classList.remove("active"));
        const chkMatch = document.getElementById("chkEraMatchProfile");
        if (meta && (!chkMatch || chkMatch.checked) && meta.explorerProfileTag) {
          activeProfile = meta.explorerProfileTag;
          document.querySelectorAll(".prof-lens-btn").forEach(b => b.classList.toggle("active", b.dataset.prof === activeProfile));
        }
      } else {
        eraRefUVec = new Array(CAT.length).fill(0.0);
        itemState = CAT.map(c => (INIT_2026_CODES.includes(c.codeNum) ? -1 : 0));
        document.querySelectorAll(".preset-set-btn").forEach(b => b.classList.toggle("active", b.dataset.expr === "coalition_2026"));
      }
      syncEraLtfmSelection();
      buildSidebar();
      syncUIAndRender();
    }

    const chkEraLtfmEl = document.getElementById("chkEraMatchLtfm");
    if (chkEraLtfmEl) {
      chkEraLtfmEl.addEventListener("change", () => {
        syncEraLtfmSelection(false);
        syncUIAndRender();
      });
    }
    document.querySelectorAll(".era-ltfm-shock-btn").forEach(btn => {
      btn.addEventListener("click", () => {
        activeMidEraShockMode = (btn.dataset.ltfmmode === "shock") ? "shock" : "pre";
        syncEraLtfmSelection(true);
        syncUIAndRender();
      });
    });
    const chkEraProfEl = document.getElementById("chkEraMatchProfile");
    if (chkEraProfEl) {
      chkEraProfEl.addEventListener("change", () => {
        if (chkEraProfEl.checked && activeReferenceEra) {
          const meta = IGW_ENGINE.resolveEraPresetMeta(activeReferenceEra);
          if (meta && meta.explorerProfileTag) {
            activeProfile = meta.explorerProfileTag;
            document.querySelectorAll(".prof-lens-btn").forEach(b => b.classList.toggle("active", b.dataset.prof === activeProfile));
            syncUIAndRender();
          }
        }
      });
    }

    document.querySelectorAll(".era-ref-btn").forEach(btn => {
      btn.addEventListener("click", () => setReferenceEraMode(btn.dataset.era || ""));
    });

    const btnEraOff = document.getElementById("btnEraAllOff");
    if (btnEraOff) {
      btnEraOff.addEventListener("click", () => {
        itemState = CAT.map(() => 0);
        document.querySelectorAll(".preset-set-btn").forEach(b => b.classList.remove("active"));
        document.querySelectorAll(".era-env-btn").forEach(b => b.classList.remove("active"));
        syncUIAndRender();
      });
    }

    const btnEraReset = document.getElementById("btnEraResetEnacted");
    if (btnEraReset) {
      btnEraReset.addEventListener("click", () => {
        if (!activeReferenceEra) return;
        itemState = IGW_ENGINE.uVecToStateArr(eraRefUVec);
        document.querySelectorAll(".preset-set-btn").forEach(b => b.classList.remove("active"));
        document.querySelectorAll(".era-env-btn").forEach(b => b.classList.remove("active"));
        syncUIAndRender();
      });
    }

    document.querySelectorAll(".era-env-btn").forEach(btn => {
      btn.addEventListener("click", () => {
        const envMode = btn.dataset.env || "max";
        const uEnv = IGW_ENGINE.getEraEnvelopeUVec(envMode);
        if (activeReferenceEra) {
          activeReferenceEra = "";
          syncEraLtfmSelection();
          document.querySelectorAll(".era-ref-btn").forEach(b => b.classList.toggle("active", (b.dataset.era || "") === ""));
          buildSidebar();
        }
        eraRefUVec = new Array(CAT.length).fill(0.0);
        itemState = IGW_ENGINE.uVecToStateArr(uEnv);
        document.querySelectorAll(".preset-set-btn").forEach(b => b.classList.remove("active"));
        document.querySelectorAll(".era-env-btn").forEach(b => b.classList.toggle("active", b === btn));
        syncUIAndRender();
      });
    });

    if (IGW_ENGINE.setActiveLtfmVintage) {
      IGW_ENGINE.setActiveLtfmVintage("LTFM_2025");
      activeLtfmVintageId = "LTFM_2025";
    }
    applyPageVisibilityAndHeaders();
    buildSidebar();

  // Wave 8: 5-Lens Kaupapa Guide Drawer & Deep-Link Router (?kaupapa=...)
  const KAUPAPA_ALIASES = { iwi: "philanthropy", community: "philanthropy", directors: "venture", founders: "venture", treasury: "policy", econ: "economists", research: "economists", arts: "creatives", civic: "creatives" };
  function clickPmView(vKey) {
    const btn = Array.from(document.querySelectorAll("#viewBtnsRow button")).find(
      b => ((b.dataset.view || b.dataset.v || "").toLowerCase() === vKey)
    );
    if (btn) btn.click();
    else activeView = vKey;
  }
  function setPmExpr(expr) {
    const inp = document.getElementById("setExprInput");
    const btn = document.getElementById("btnApplyExpr");
    if (inp && btn) { inp.value = expr; btn.click(); }
    else applyExpressionString(expr);
  }
  function setPmLens(lKey) {
    const sel = document.getElementById("lensSelect");
    if (sel) { sel.value = lKey; sel.dispatchEvent(new Event("change")); }
  }
  function clickPmSel(sel) {
    const el = document.querySelector(sel);
    if (el) el.click();
  }

  const KAUPAPA_SPECS = {
    philanthropy: {
      bullets: [
        "<strong>Compare Reactive Cuts vs. Front-Loaded Care (Card 1):</strong> Click <code>-C26</code> (<em>Ka Ora, Ka Ako</em> school lunch cut) vs. <code>+C12</code> (Ex-Ante First-2000-Days wraparound) and <code>+C34</code> (Bloomsbury 50% Donation Tax Credit) to see how small 4-yr cash savings create 5x–12x downstream liabilities.",
        "<strong>Switch Lens 1 &rarr; Lens 6 (Card 2):</strong> Move from <code>Lens 1 (4-Yr OBEGALx Cash)</code> to <code>Lens 6 (ACC Actuarial Crown Fiscal)</code> to see verified Gate 1–2 cohort transitions unlock Year-5 Crown breakeven (3.84x BCR).",
        "<strong>Test Grant Cliffs vs. Sustained Stewardship (Card 4):</strong> Toggle <code>6-Yr Pilot Sunset</code> vs. <code>Sustained</code> to see why 3-year funding cliffs erode 39% of early childhood gains before Age 20."
      ],
      apply: () => {
        clickPmSel('.nav-tab[data-tab="workbenchPane"]');
        clickPmSel('.prof-lens-btn[data-prof="Dunedin_22"]');
        clickPmSel('.sdg-fb-btn[data-sdgfb="off"]');
        setPmExpr("ss1");
        setPmLens("lens6");
        clickPmSel('.audit-yr-btn[data-idx="42"]');
        clickPmView("actuarial");
      },
      spotlights: ["pmCard1", "lensSelect", "pmCard4"]
    },
    venture: {
      bullets: [
        "<strong>Audit R&amp;D Pipeline Cuts vs. Enterprise Rebalance (Card 1):</strong> Contrast <code>-C21, -C22</code> (Callaghan &amp; Marsden science cuts) against <code>ss2</code> (<code>+C71..C78</code> land-to-enterprise tax rotation &amp; Age-20 Youth Capital Grant).",
        "<strong>Compare Statutory PAYE Relief Arms (PAYE Strip):</strong> Toggle <code>Arm 1 (-3.75 pp all brackets)</code>, <code>Arm 2 (-6.04 pp &le; NZ$78.1k)</code>, and <code>Arm 3 (0% first NZ$15.6k)</code> funded by SS2 enterprise growth.",
        "<strong>Price Datacenter &amp; Grid Firming (Card 4):</strong> Enable 2-Node HVDC coupling and drag <code>&phi;<sub>DC,N</sub></code> / <code>&phi;<sub>DC,S</sub></code> (0.00 &rarr; 1.00) to protect industrial power and <code>Y_ExDC</code>."
      ],
      apply: () => {
        clickPmSel('.nav-tab[data-tab="workbenchPane"]');
        clickPmSel('.prof-lens-btn[data-prof="Dunedin_22"]');
        setPmExpr("ss2");
        setPmLens("lens4");
        clickPmSel('.paye-arm-btn[data-arm="2"]');
        clickPmView("wedges");
      },
      spotlights: ["pmCard1", "payeEquivMirageStrip", "pmDcStrip"]
    },
    policy: {
      bullets: [
        "<strong>Expose the 4-Year OBEGAL Mirage (Cards 1 &amp; 2):</strong> Compare <code>coalition_2026</code> under <code>Lens 1 (4-Yr OBEGALx Cash)</code> vs. <code>Lens 5 (Official NZ Treasury SRTP 2.0%/1.5% GE)</code> to see symmetric balance-sheet <em>equipoise</em> in action.",
        "<strong>Verify Year-5 Parliamentary Audit (Card 2):</strong> Apply <code>hole_2026_ss2</code> (or <code>ss2</code>), toggle <code>PV Horizon: Yr 5 (2028)</code> vs. <code>2065 Full</code>, and inspect the 8-Lens Matrix view.",
        "<strong>Track Local Council Rates &amp; SS2 Harvest Pacing:</strong> Inspect the <code>Sector 4B</code> household rates dividend (+NZ$5,858/HH/yr by 2056) and test SS2 harvest dates (2039 / 2044 / 2049) in Card 4."
      ],
      apply: () => {
        clickPmSel('.nav-tab[data-tab="workbenchPane"]');
        clickPmSel('.prof-lens-btn[data-prof="Dunedin_22"]');
        setPmExpr("hole_2026_ss2");
        setPmLens("lens5");
        clickPmSel('.audit-yr-btn[data-idx="42"]');
        clickPmView("lenses");
      },
      spotlights: ["lensSelect", "horizonCtrlWrap", "localRatesMirageStrip"]
    },
    economists: {
      bullets: [
        "<strong>Isolate Topkis Complementarity Wedges (Cards 2 &amp; 3):</strong> Switch between <code>Lens 3 (Siloed CBAx, zero cross-lane wedges)</code> and <code>Lens 4 (Full GE + Synergy Wedges)</code> in the <em>Synergy Wedges</em> view.",
        "<strong>Out-of-Sample Twin &amp; Housing-Squeeze Profiles (Card 2):</strong> Toggle <code>NZ: Dunedin_22</code>, <code>NZ: MetroSqueeze_GUiNZ</code>, and <code>FI: FBC1987</code> (Finland register twin) under frozen structural parameters.",
        "<strong>Couple K=16 Epidemiological Lifetables:</strong> Enable <code>SDG / BODE&sup3; (+On)</code> and select <code>Lens 8</code> to inspect <code>#sdgTelemetryStrip</code> shadow-price blind spots, or open Page 3 for the Policy Algebra &amp; Accounting lessons."
      ],
      apply: () => {
        clickPmSel('.nav-tab[data-tab="workbenchPane"]');
        clickPmSel('.prof-lens-btn[data-prof="Dunedin_22"]');
        clickPmSel('.sdg-fb-btn[data-sdgfb="on"]');
        setPmExpr("ss2");
        setPmLens("lens8");
        clickPmView("wedges");
      },
      spotlights: ["lensSelect", "viewBtnsRow", "sdgTelemetryStrip"]
    },
    creatives: {
      bullets: [
        "<strong>Dramatize 'The Road Not Taken' (Card 1):</strong> Toggle <code>coalition_2026</code> against <code>road_not_taken</code>—or click <strong>Flip &plusmn; Signs</strong>—to see what symmetric cultural, civic, and youth investment unlocks on the same national books.",
        "<strong>Explore Civic, Active-Street &amp; Cultural Multipliers:</strong> Inspect <code>+C32</code> (<em>Paneke P&#333;neke</em> safe school &amp; active routes) and <code>+C34</code> (50% philanthropic/cultural donation credit) in the sidebar lanes.",
        "<strong>Follow Young Creator Retention (KPI 5):</strong> Watch net skilled youth migration (<code>#kpiBox5</code>) reverse from trans-Tasman brain drain into domestic creative vitality."
      ],
      apply: () => {
        clickPmSel('.nav-tab[data-tab="workbenchPane"]');
        clickPmSel('.prof-lens-btn[data-prof="Dunedin_22"]');
        setPmExpr("road_not_taken");
        setPmLens("lens4");
        clickPmView("trajectory");
      },
      spotlights: ["btnInvertSigns", "kpiBox5", "viewBtnsRow"]
    }
  };

  let activePmKaupapa = "policy";
  function renderPmKaupapaTab(kpKey) {
    kpKey = KAUPAPA_ALIASES[kpKey] || kpKey;
    if (!KAUPAPA_SPECS[kpKey]) kpKey = "policy";
    activePmKaupapa = kpKey;
    document.querySelectorAll("#kaupapaTabs .kaupapa-tab").forEach(b => b.classList.toggle("active", b.dataset.kp === kpKey));
    const narr = document.getElementById("kaupapaNarrative");
    const hint = document.getElementById("kaupapaDeepLinkHint");
    if (narr) narr.innerHTML = "<ul>" + KAUPAPA_SPECS[kpKey].bullets.map(s => `<li>${s}</li>`).join("") + "</ul>";
    if (hint) hint.innerHTML = `Deep-link: <code>?kaupapa=${kpKey}</code>`;
  }
  function openEnclosingPmDetails(el) {
    let d = el ? el.closest("details") : null;
    while (d) { d.open = true; d = d.parentElement ? d.parentElement.closest("details") : null; }
  }

  function pulsePmSpotlights(ids) {
    (ids || []).forEach(id => {
      const el = document.getElementById(id);
      if (!el) return;
      openEnclosingPmDetails(el);
      el.classList.remove("kaupapa-spotlight");
      void el.offsetWidth;
      el.classList.add("kaupapa-spotlight");
      setTimeout(() => el.classList.remove("kaupapa-spotlight"), 2800);
    });
  }
  const btnPmKp = document.getElementById("btnKaupapaGuide");
  const drwPmKp = document.getElementById("kaupapaDrawer");
  const clsPmKp = document.getElementById("btnCloseKaupapa");
  if (btnPmKp && drwPmKp) {
    btnPmKp.addEventListener("click", () => {
      if (activePage === 3) switchToPage(lastExplorerPage || 1, false);
      drwPmKp.classList.toggle("open");
      renderPmKaupapaTab(activePmKaupapa);
    });
  }
  if (clsPmKp && drwPmKp) clsPmKp.addEventListener("click", () => drwPmKp.classList.remove("open"));
  document.querySelectorAll("#kaupapaTabs .kaupapa-tab").forEach(b => {
    b.addEventListener("click", () => renderPmKaupapaTab(b.dataset.kp));
  });
  const appPmKp = document.getElementById("btnApplyKaupapaPreset");
  if (appPmKp) {
    appPmKp.addEventListener("click", () => {
      const sp = KAUPAPA_SPECS[activePmKaupapa];
      if (!sp) return;
      sp.apply();
      syncUIAndRender();
      pulsePmSpotlights(sp.spotlights);
    });
  }
  renderPmKaupapaTab("policy");
  try {
    const qRaw = (new URLSearchParams(window.location.search).get("kaupapa") || "").toLowerCase();
    const qKey = KAUPAPA_ALIASES[qRaw] || qRaw;
    if (KAUPAPA_SPECS[qKey]) {
      if (drwPmKp) drwPmKp.classList.add("open");
      renderPmKaupapaTab(qKey);
      KAUPAPA_SPECS[qKey].apply();
      setTimeout(() => pulsePmSpotlights(KAUPAPA_SPECS[qKey].spotlights), 250);
    }
  } catch (_) {}

  syncUIAndRender();
})();
