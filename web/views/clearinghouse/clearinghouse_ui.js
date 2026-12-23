/* Layer 3 Thin UX, Canvas 2D Telemetry, Doc Reader Modal & DOM Controller for Clearinghouse Explorer.
 * Consumes Layer 1 JSON (#clearinghouse-profiles-data, #clearinghouse-doc-excerpts) and Layer 2 Math (IGW_CLEARINGHOUSE_CORE).
 */
(function() {
  "use strict";

  const Core = globalThis.IGW_CLEARINGHOUSE_CORE;
  if (!Core) {
    throw new Error("IGW_CLEARINGHOUSE_CORE must be loaded before clearinghouse_ui.js");
  }

  const {
    ASM_META,
    SHOCK_SHORT_LBL,
    PRESET_META,
    PRESETS,
    cloneAgents,
    rebalanceAgentSimplex,
    computePersonaMeans,
    createClearinghouseEngine
  } = Core;

  const CH_PROFILES = JSON.parse(document.getElementById("clearinghouse-profiles-data").textContent);
  const Engine = createClearinghouseEngine(CH_PROFILES);

  let activePresetKey = "sortition";
  let agents = cloneAgents(PRESETS.sortition);
  let log2Psi = 0.0;
  let isSeq = false;
  let shockIdx = 0;
  let lambdaVal = 0.60;
  let kViewMode = "thick";
  const collapsedAssemblies = new Set([1, 2, 3, 4]);
  let mcSeed = 20261124;
  let lastHomotopyCSV = "";

  function syncChProfileAndSdgWeights() {
    const sdgChkEl = document.getElementById("chkSdgFeedback");
    const sdgOn = !!(sdgChkEl && sdgChkEl.checked);
    Engine.syncChProfileAndSdgWeights(Engine.getActiveProfileId(), sdgOn);
  }

  function currentControlFlags() {
    const waveEl = document.getElementById("chkWaveBridge");
    const fireEl = document.getElementById("chkAllowFireSale");
    return {
      mcSeed,
      isSeq,
      waveChk: !!(waveEl && waveEl.checked),
      fireChk: !!(fireEl && fireEl.checked)
    };
  }

  function prepCanvas(id) {
    const cvs = document.getElementById(id);
    const dpr = Math.min(window.devicePixelRatio || 1, 2.5);
    const rect = cvs.getBoundingClientRect();
    const cssW = Math.max(300, Math.round(rect.width || 520));
    const cssH = Math.max(200, Math.round(rect.height || 248));
    const targetW = Math.round(cssW * dpr);
    const targetH = Math.round(cssH * dpr);
    if (cvs.width !== targetW || cvs.height !== targetH) {
      cvs.width = targetW;
      cvs.height = targetH;
    }
    const ctx = cvs.getContext("2d");
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.clearRect(0, 0, cssW, cssH);
    return { ctx, W: cssW, H: cssH };
  }

  const asmContainer = document.getElementById("assembliesContainer");
  function buildAssemblyControls() {
    asmContainer.innerHTML = "";
    ASM_META.forEach((m, idx) => {
      const div = document.createElement("div");
      div.className = "assembly-item" + (collapsedAssemblies.has(idx) ? " collapsed" : "");
      div.id = `asmItem_${idx}`;
      div.innerHTML = `
        <div class="asm-head">
          <span class="asm-collapse-btn" data-aidx="${idx}" title="Click to minimize or expand ${m.code}: ${m.name}"><span class="asm-chev">&#9662;</span><span>${m.code}: ${m.name}</span></span>
          <span class="asm-bids" id="bidTxt_${idx}">Thin: 0.00 | Thick: 0.00</span>
        </div>
        <div class="asm-sliders">
          <div class="mini-s">
            <span class="lbl">Posture α</span>
            <input type="range" min="-0.20" max="1.00" step="0.02" value="${agents[idx].alpha}" data-idx="${idx}" data-f="alpha">
            <span class="v" id="val_alpha_${idx}">${agents[idx].alpha.toFixed(2)}</span>
          </div>
          <div class="mini-s">
            <span class="lbl">Coop</span>
            <input type="range" min="0.05" max="0.90" step="0.05" value="${agents[idx].coop}" data-idx="${idx}" data-f="coop">
            <span class="v" id="val_coop_${idx}">${Math.round(agents[idx].coop * 100)}%</span>
          </div>
          <div class="mini-s">
            <span class="lbl">Silo</span>
            <input type="range" min="0.05" max="0.90" step="0.05" value="${agents[idx].silo}" data-idx="${idx}" data-f="silo">
            <span class="v" id="val_silo_${idx}">${Math.round(agents[idx].silo * 100)}%</span>
          </div>
          <div class="mini-s">
            <span class="lbl">Hawk</span>
            <input type="range" min="0.05" max="0.90" step="0.05" value="${agents[idx].hawk}" data-idx="${idx}" data-f="hawk">
            <span class="v" id="val_hawk_${idx}">${Math.round(agents[idx].hawk * 100)}%</span>
          </div>
        </div>
      `;
      asmContainer.appendChild(div);
    });

    asmContainer.querySelectorAll(".asm-collapse-btn").forEach(hdr => {
      hdr.addEventListener("click", () => {
        const idx = parseInt(hdr.dataset.aidx, 10);
        if (collapsedAssemblies.has(idx)) collapsedAssemblies.delete(idx);
        else collapsedAssemblies.add(idx);
        const itemEl = document.getElementById(`asmItem_${idx}`);
        if (itemEl) itemEl.classList.toggle("collapsed", collapsedAssemblies.has(idx));
      });
    });

    asmContainer.querySelectorAll("input[type='range']").forEach(inp => {
      inp.addEventListener("input", (e) => {
        const i = parseInt(e.target.dataset.idx, 10);
        const f = e.target.dataset.f;
        const v = parseFloat(e.target.value);
        rebalanceAgentSimplex(agents[i], f, v);
        activePresetKey = "custom";
        syncAgentLabels();
        document.querySelectorAll(".preset-btn").forEach(b => b.classList.remove("active"));
        refreshAll(false);
      });
    });
  }

  function syncAgentLabels() {
    agents.forEach((a, i) => {
      const elA = document.getElementById(`val_alpha_${i}`);
      if (!elA) return;
      elA.textContent = a.alpha.toFixed(2);
      document.getElementById(`val_coop_${i}`).textContent = Math.round(a.coop * 100) + "%";
      document.getElementById(`val_silo_${i}`).textContent = Math.round(a.silo * 100) + "%";
      document.getElementById(`val_hawk_${i}`).textContent = Math.round(a.hawk * 100) + "%";
      const box = asmContainer.children[i];
      box.querySelector('[data-f="alpha"]').value = a.alpha;
      box.querySelector('[data-f="coop"]').value  = a.coop;
      box.querySelector('[data-f="silo"]').value  = a.silo;
      box.querySelector('[data-f="hawk"]').value  = a.hawk;
    });
  }

  function syncPersonaButtonTooltips() {
    document.querySelectorAll(".preset-btn[data-preset]").forEach(btn => {
      const pk = btn.dataset.preset;
      const pm = PRESET_META[pk] || null;
      const ag = PRESETS[pk] || null;
      if (!pm || !ag || !ag.length) return;
      const { mA, mS, mH, mC } = computePersonaMeans(ag);
      const plainDesc = String(pm.desc || "").replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim();
      btn.title =
        `${pm.label} (mean α=${mA >= 0 ? "+" : ""}${mA.toFixed(2)} | Silo ${Math.round(100 * mS)}% · Hawk ${Math.round(100 * mH)}% · Coop ${Math.round(100 * mC)}%)\n` +
        `${plainDesc}\n` +
        `3-Yr Thin Cash Outturn Mode: ${pm.thinMode}`;
    });
  }

  function updateEraText(psiB) {
    const badge = document.getElementById("eraBadge");
    const valTxt = document.getElementById("psiValTxt");
    valTxt.textContent = psiB.toFixed(3) + "x";

    let eraIdx = 4;
    if (psiB <= 0.08) {
      eraIdx = 0; badge.textContent = "1/16x (1972 Dunedin)";
    } else if (psiB <= 0.16) {
      eraIdx = 1; badge.textContent = "1/8x (~1982 Drift)";
    } else if (psiB <= 0.33) {
      eraIdx = 2; badge.textContent = "1/4x (~1995 Gaps)";
    } else if (psiB <= 0.68) {
      eraIdx = 3; badge.textContent = "1/2x (~2010 Squeeze)";
    } else {
      eraIdx = 4; badge.textContent = "1.0x (2026 LTFM)";
    }
    document.querySelectorAll("#eraDescStack .era-desc-item").forEach(el => {
      el.classList.toggle("active", parseInt(el.dataset.era, 10) === eraIdx);
    });
  }

  function drawHomotopyCanvas(activePsi) {
    const { ctx, W, H } = prepCanvas("canvasHomotopy");
    const pad = { l: 42, r: 16, t: 14, b: 32 };
    const pw = W - pad.l - pad.r, ph = H - pad.t - pad.b;

    const pMeta = PRESET_META[activePresetKey];
    const mcRowIdx = (pMeta && pMeta.rowIdx !== undefined) ? pMeta.rowIdx : -1;
    const flags = currentControlFlags();
    const synergyHaircut = Engine.getSynergyHaircut();

    const ptsTk0 = [], ptsTk30 = [], ptsTk50 = [], ptsThinV = [], ptsThinNom = [];
    if (mcRowIdx >= 0) {
      const HMC = Engine.getMcHomotopySeries(flags);
      HMC.logGrid.forEach((lp, gi) => {
        const b = HMC.bucketsByGrid[gi][mcRowIdx];
        const denom = Math.max(1, b.n);
        ptsTk0.push({ lp, y: (100.0 * b.tk0) / denom });
        ptsTk30.push({ lp, y: (100.0 * b.tk30) / denom });
        ptsTk50.push({ lp, y: (100.0 * b.tk50) / denom });
        ptsThinV.push({ lp, y: (100.0 * b.thViab) / denom });
        ptsThinNom.push({ lp, y: (100.0 * b.thNom) / denom });
      });
    } else {
      const logGrid = [];
      for (let lp = -4.0; lp <= 0.001; lp += 0.25) logGrid.push(parseFloat(lp.toFixed(2)));
      logGrid.forEach(lp => {
        const p = Math.pow(2, lp);
        const e0  = Engine.evalPersonaEnsembleRate(agents, p, true,  0.00, shockIdx, 0.0, false, flags);
        const e30 = Engine.evalPersonaEnsembleRate(agents, p, true,  0.30, shockIdx, 0.0, false, flags);
        const e50 = Engine.evalPersonaEnsembleRate(agents, p, true,  0.50, shockIdx, 0.0, false, flags);
        const eTh = Engine.evalPersonaEnsembleRate(agents, p, false, 0.00, shockIdx, 0.0, false, flags);
        ptsTk0.push({ lp, y: e0.viablePct });
        ptsTk30.push({ lp, y: e30.viablePct });
        ptsTk50.push({ lp, y: e50.viablePct });
        ptsThinV.push({ lp, y: eTh.viablePct });
        ptsThinNom.push({ lp, y: eTh.nominalPct });
      });
    }

    const xOf = lp => pad.l + ((lp + 4.0) / 4.0) * pw;
    const yOf = val => pad.t + (1.0 - val / 104.0) * ph;

    ctx.strokeStyle = "#e2e8f0"; ctx.lineWidth = 1;
    [0, 25, 50, 75, 100].forEach(yv => {
      const py = yOf(yv);
      ctx.beginPath(); ctx.moveTo(pad.l, py); ctx.lineTo(W - pad.r, py); ctx.stroke();
      ctx.fillStyle = "#64748b"; ctx.font = "10.5px sans-serif"; ctx.textAlign = "right";
      ctx.fillText(yv + "%", pad.l - 5, py + 3.5);
    });

    const ticks = [
      { lp: -4, lbl: "1/16x ('72)" },
      { lp: -3, lbl: "1/8x ('82)" },
      { lp: -2, lbl: "1/4x ('95)" },
      { lp: -1, lbl: "1/2x ('10)" },
      { lp:  0, lbl: "1.0x ('26)" }
    ];
    ticks.forEach(t => {
      const px = xOf(t.lp);
      ctx.beginPath(); ctx.moveTo(px, pad.t); ctx.lineTo(px, H - pad.b); ctx.stroke();
      ctx.fillStyle = "#475569"; ctx.font = "10.5px sans-serif"; ctx.textAlign = "center";
      ctx.fillText(t.lbl, px, H - 10);
    });

    const activeTkPts = (synergyHaircut >= 0.45) ? ptsTk50 : (synergyHaircut >= 0.20 ? ptsTk30 : ptsTk0);
    ctx.fillStyle = "rgba(15, 112, 92, 0.11)";
    ctx.beginPath();
    activeTkPts.forEach((p, i) => i === 0 ? ctx.moveTo(xOf(p.lp), yOf(p.y)) : ctx.lineTo(xOf(p.lp), yOf(p.y)));
    for (let i = ptsThinV.length - 1; i >= 0; i--) ctx.lineTo(xOf(ptsThinV[i].lp), yOf(ptsThinV[i].y));
    ctx.closePath(); ctx.fill();

    function strokeCurve(pts, col, w, dash, drawDots) {
      ctx.strokeStyle = col; ctx.lineWidth = w; ctx.setLineDash(dash);
      ctx.beginPath();
      pts.forEach((p, i) => i === 0 ? ctx.moveTo(xOf(p.lp), yOf(p.y)) : ctx.lineTo(xOf(p.lp), yOf(p.y)));
      ctx.stroke();
      ctx.setLineDash([]);
      if (drawDots) {
        pts.filter((_, idx) => idx % 2 === 0 || idx === pts.length - 1).forEach(p => {
          ctx.fillStyle = col;
          ctx.beginPath(); ctx.arc(xOf(p.lp), yOf(p.y), 2.5, 0, Math.PI * 2); ctx.fill();
        });
      }
    }

    strokeCurve(ptsThinNom, "#d68812", 1.9, [2.5, 2.5], false);
    strokeCurve(ptsTk50, "#475569", synergyHaircut >= 0.45 ? 2.7 : 1.6, [4, 3], synergyHaircut >= 0.45);
    strokeCurve(ptsTk30, "#2b6cb0", (synergyHaircut >= 0.20 && synergyHaircut < 0.45) ? 2.7 : 1.8, [6, 3], synergyHaircut >= 0.20 && synergyHaircut < 0.45);
    strokeCurve(ptsThinV, "#c7332e", 2.5, [7, 4], true);
    strokeCurve(ptsTk0, "#0f705c", synergyHaircut < 0.20 ? 2.8 : 1.9, [], synergyHaircut < 0.20);

    const curX = xOf(Math.log2(activePsi));
    ctx.strokeStyle = "#0f172a"; ctx.lineWidth = 1.4; ctx.setLineDash([2, 2]);
    ctx.beginPath(); ctx.moveTo(curX, pad.t); ctx.lineTo(curX, H - pad.b); ctx.stroke();
    ctx.setLineDash([]);

    const lx = pad.l + 6, ly = H - pad.b - 74;
    ctx.fillStyle = "rgba(255,255,255,0.93)"; ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1;
    ctx.fillRect(lx, ly, 232, 68); ctx.strokeRect(lx, ly, 232, 68);
    ctx.font = "10.2px sans-serif"; ctx.textAlign = "left";
    ctx.fillStyle = "#0f705c"; ctx.fillText("— Thick Canonical (0% Haircut)", lx + 6, ly + 13);
    ctx.fillStyle = "#2b6cb0"; ctx.fillText("-- Thick w/ 30% CBAx Haircut", lx + 6, ly + 26);
    ctx.fillStyle = "#475569"; ctx.fillText("-- Thick w/ 50% Severe Haircut", lx + 6, ly + 39);
    ctx.fillStyle = "#d68812"; ctx.fillText("··· Thin Nominal ('Fool's Gold' Cash)", lx + 6, ly + 52);
    ctx.fillStyle = "#c7332e"; ctx.fillText("-- Thin Viable Closure (%)", lx + 6, ly + 64);
  }

  function drawShockCanvas(psiB) {
    const { ctx, W, H } = prepCanvas("canvasShock");
    const pad = { l: 42, r: 16, t: 14, b: 32 };
    const pw = W - pad.l - pad.r, ph = H - pad.t - pad.b;

    const env = Engine.evalShockEnvelopeSeries(agents, psiB, shockIdx, currentControlFlags());
    const { greenCurve, survCurve, tk30Curve, thQtrCurve, thActCurve } = env;

    const xOf = l => pad.l + (l / 2.5) * pw;
    const yOf = val => pad.t + (1.0 - val / 104.0) * ph;

    ctx.fillStyle = "rgba(31, 157, 85, 0.18)";
    ctx.beginPath();
    ctx.moveTo(xOf(0), yOf(0));
    greenCurve.forEach(p => ctx.lineTo(xOf(p.l), yOf(p.y)));
    ctx.lineTo(xOf(2.5), yOf(0));
    ctx.closePath(); ctx.fill();

    ctx.fillStyle = "rgba(217, 130, 11, 0.20)";
    ctx.beginPath();
    survCurve.forEach((p, i) => i === 0 ? ctx.moveTo(xOf(p.l), yOf(p.y)) : ctx.lineTo(xOf(p.l), yOf(p.y)));
    for (let i = greenCurve.length - 1; i >= 0; i--) ctx.lineTo(xOf(greenCurve[i].l), yOf(greenCurve[i].y));
    ctx.closePath(); ctx.fill();

    ctx.strokeStyle = "#e2e8f0"; ctx.lineWidth = 1;
    [0, 25, 50, 75, 100].forEach(yv => {
      const py = yOf(yv);
      ctx.beginPath(); ctx.moveTo(pad.l, py); ctx.lineTo(W - pad.r, py); ctx.stroke();
      ctx.fillStyle = "#64748b"; ctx.font = "10.5px sans-serif"; ctx.textAlign = "right";
      ctx.fillText(yv + "%", pad.l - 5, py + 3.5);
    });
    [0, 0.5, 1.0, 1.5, 2.0, 2.5].forEach(lv => {
      const px = xOf(lv);
      ctx.beginPath(); ctx.moveTo(px, pad.t); ctx.lineTo(px, H - pad.b); ctx.stroke();
      ctx.fillStyle = "#475569"; ctx.font = "10.5px sans-serif"; ctx.textAlign = "center";
      ctx.fillText(lv.toFixed(1) + "σ", px, H - 10);
    });

    function drawLine(pts, col, w, dash) {
      ctx.strokeStyle = col; ctx.lineWidth = w; ctx.setLineDash(dash);
      ctx.beginPath();
      pts.forEach((p, i) => i === 0 ? ctx.moveTo(xOf(p.l), yOf(p.y)) : ctx.lineTo(xOf(p.l), yOf(p.y)));
      ctx.stroke();
      ctx.setLineDash([]);
    }

    drawLine(thQtrCurve, "#7c3aed", 1.9, [2.5, 2.5]);
    drawLine(thActCurve, "#c7332e", 2.5, [7, 4]);
    drawLine(tk30Curve,  "#2b6cb0", 1.9, [5, 3]);
    drawLine(survCurve,  "#0f705c", 2.8, []);

    const curX = xOf(lambdaVal);
    ctx.strokeStyle = "#0f172a"; ctx.lineWidth = 1.5; ctx.setLineDash([2, 2]);
    ctx.beginPath(); ctx.moveTo(curX, pad.t); ctx.lineTo(curX, H - pad.b); ctx.stroke();
    ctx.setLineDash([]);

    ctx.font = "bold 10.2px sans-serif"; ctx.textAlign = "left";
    ctx.fillStyle = "#15803d"; ctx.fillText("GREEN: Self-Clearing", pad.l + 8, pad.t + 16);
    ctx.fillStyle = "#b45309"; ctx.fillText("AMBER: 2-Key Remedy", pad.l + 128, pad.t + 16);

    const lx = pad.l + 6, ly = H - pad.b - 60;
    ctx.fillStyle = "rgba(255,255,255,0.92)"; ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1;
    ctx.fillRect(lx, ly, 224, 54); ctx.strokeRect(lx, ly, 224, 54);
    ctx.font = "10.1px sans-serif";
    ctx.fillStyle = "#0f705c"; ctx.fillText("— Thick Green+Amber Survival (%)", lx + 6, ly + 13);
    ctx.fillStyle = "#2b6cb0"; ctx.fillText("-- Thick (-30% CBAx Haircut)", lx + 6, ly + 25);
    ctx.fillStyle = "#7c3aed"; ctx.fillText("··· Thin (1/4x ~1995 Shock Decay)", lx + 6, ly + 37);
    ctx.fillStyle = "#c7332e"; ctx.fillText(`-- Thin (Active ${psiB.toFixed(2)}x Collapse)`, lx + 6, ly + 49);
  }

  function drawOutturnCanvas(rThin, rThick, psiB) {
    const { ctx, W, H } = prepCanvas("canvasOutturn");
    const pad = { l: 42, r: 16, t: 14, b: 32 };
    const pw = W - pad.l - pad.r, ph = H - pad.t - pad.b;

    const flags = currentControlFlags();
    const rThick30 = Engine.runSingleAuction(agents, psiB, true, isSeq, flags.waveChk, flags.fireChk, 0.30);
    const S = Engine.computeOutturnSeries(rThin, rThick, rThick30, psiB, shockIdx, lambdaVal);

    const xOf = yr => pad.l + (yr / 6.0) * pw;
    const yOf = val => pad.t + ((124.0 - val) / 196.0) * ph;

    [-60, -30, 0, 30, 60, 100].forEach(yv => {
      const py = yOf(yv);
      ctx.strokeStyle = (yv === 0) ? "#64748b" : "#e2e8f0";
      ctx.lineWidth = (yv === 0) ? 1.3 : 1;
      ctx.beginPath(); ctx.moveTo(pad.l, py); ctx.lineTo(W - pad.r, py); ctx.stroke();
      ctx.fillStyle = (yv < 0) ? "#b91c1c" : "#64748b";
      ctx.font = "10.3px sans-serif"; ctx.textAlign = "right";
      ctx.fillText(yv.toString(), pad.l - 5, py + 3.5);
    });

    const xLbls = ["Yr 0", "Yr 1", "Yr 2 ('26)", "Yr 3 (Elec)", "Yr 4", "Yr 5 (Audit)", "Yr 6"];
    S.yrs.forEach((yr, idx) => {
      const px = xOf(yr);
      if (yr === 2) {
        ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1.1; ctx.setLineDash([3, 3]);
        ctx.beginPath(); ctx.moveTo(px, pad.t); ctx.lineTo(px, H - pad.b); ctx.stroke();
        ctx.setLineDash([]);
      }
      ctx.fillStyle = "#475569"; ctx.font = "10px sans-serif"; ctx.textAlign = "center";
      ctx.fillText(xLbls[idx], px, H - 10);
    });

    function plotYrs(arr, col, w, dash) {
      ctx.strokeStyle = col; ctx.lineWidth = w; ctx.setLineDash(dash);
      ctx.beginPath();
      arr.forEach((v, i) => i === 0 ? ctx.moveTo(xOf(i), yOf(v)) : ctx.lineTo(xOf(i), yOf(v)));
      ctx.stroke();
      ctx.setLineDash([]);
    }

    if (psiB > 0.30) {
      if (S.isSiloMode) plotYrs(S.ghostMode1, "rgba(199, 51, 46, 0.22)", 1.3, [4, 4]);
      else              plotYrs(S.ghostMode2, "rgba(124, 58, 237, 0.28)", 1.4, [4, 3]);
    }

    plotYrs(S.cashMirage, "#d68812", 2.0, [2.5, 2.5]);
    plotYrs(S.thick30Ref, "#2b6cb0", 1.7, [5, 3]);

    const thinViableHere = (psiB <= 0.22 && rThin.viableClosed && S.thinActive[6] >= 50.0);
    const thinCol = thinViableHere ? "#1f9d55" : "#c7332e";
    const thinDash = S.isSiloMode ? [9, 3] : [7, 4];
    plotYrs(S.thinActive, thinCol, 2.6, thinDash);

    const thickCol = (rThick.viableClosed && S.thickActive[6] >= 55.0) ? "#0f705c" : "#c7332e";
    plotYrs(S.thickActive, thickCol, 2.8, []);

    const y2Val = S.thinActive[2];
    ctx.fillStyle = thinCol;
    ctx.beginPath(); ctx.arc(xOf(2), yOf(y2Val), 3.6, 0, Math.PI * 2); ctx.fill();

    const lx = W - pad.r - 232, ly = H - pad.b - 62;
    ctx.fillStyle = "rgba(255,255,255,0.92)"; ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1;
    ctx.fillRect(lx, ly, 228, 56); ctx.strokeRect(lx, ly, 228, 56);
    ctx.font = "10px sans-serif"; ctx.textAlign = "left";
    ctx.fillStyle = thickCol; ctx.fillText(`— Thick Outturn (Yr 6: ${S.thickActive[6].toFixed(0)}%)`, lx + 6, ly + 13);
    ctx.fillStyle = "#2b6cb0"; ctx.fillText("-- Thick w/ 30% CBAx Haircut", lx + 6, ly + 25);
    ctx.fillStyle = "#d68812"; ctx.fillText("··· Stated Cash Forecast (Mirage)", lx + 6, ly + 37);
    ctx.fillStyle = thinCol;
    const modeTag = thinViableHere ? "Thin Viable Outturn" : (S.isSiloMode ? "Mode 2 Silo Fracture" : "Mode 1 Cuts / Erosion");
    ctx.fillText(`-- Thin Outturn: ${modeTag} (${S.thinActive[6].toFixed(0)})`, lx + 6, ly + 49);

    return S;
  }

  function drawRoundsCanvas(rThin, rThick) {
    const { ctx, W, H } = prepCanvas("canvasRounds");
    const pad = { l: 42, r: 16, t: 14, b: 32 };
    const pw = W - pad.l - pad.r, ph = H - pad.t - pad.b;

    const xOf = r => pad.l + ((r - 1) / 27.0) * pw;
    const yOf = u => pad.t + ((1.05 - u) / 1.42) * ph;

    [-0.2, 0.0, 0.2, 0.4, 0.6, 0.8, 1.0].forEach(uv => {
      const py = yOf(uv);
      ctx.strokeStyle = uv === 0 ? "#94a3b8" : "#e2e8f0";
      ctx.lineWidth = 1;
      ctx.beginPath(); ctx.moveTo(pad.l, py); ctx.lineTo(W - pad.r, py); ctx.stroke();
      ctx.fillStyle = "#64748b"; ctx.font = "10.5px sans-serif"; ctx.textAlign = "right";
      ctx.fillText(uv.toFixed(1), pad.l - 5, py + 3.5);
    });

    [1, 5, 10, 15, 20, 25, 28].forEach(rv => {
      const px = xOf(rv);
      ctx.fillStyle = "#475569"; ctx.font = "10.5px sans-serif"; ctx.textAlign = "center";
      ctx.fillText("R" + rv, px, H - 10);
    });

    function drawSpread(minArr, maxArr, fillCol) {
      ctx.fillStyle = fillCol;
      ctx.beginPath();
      maxArr.forEach((u, i) => i === 0 ? ctx.moveTo(xOf(i + 1), yOf(u)) : ctx.lineTo(xOf(i + 1), yOf(u)));
      for (let i = minArr.length - 1; i >= 0; i--) ctx.lineTo(xOf(i + 1), yOf(minArr[i]));
      ctx.closePath(); ctx.fill();
    }
    drawSpread(rThin.trajMinU,  rThin.trajMaxU,  "rgba(199, 51, 46, 0.10)");
    drawSpread(rThick.trajMinU, rThick.trajMaxU, "rgba(15, 112, 92, 0.12)");

    const meanCrit = rThick.uCrit.reduce((a, b) => a + b, 0) / 5.0;
    const yCrit = yOf(meanCrit);
    ctx.strokeStyle = "#8e42ad"; ctx.lineWidth = 1.6; ctx.setLineDash([4, 4]);
    ctx.beginPath(); ctx.moveTo(pad.l, yCrit); ctx.lineTo(W - pad.r, yCrit); ctx.stroke();
    ctx.setLineDash([]);
    ctx.fillStyle = "#8e42ad"; ctx.font = "bold 10.3px sans-serif"; ctx.textAlign = "right";
    ctx.fillText(`Min K-Gate (${meanCrit.toFixed(2)})`, W - pad.r - 4, yCrit - 4);

    ctx.strokeStyle = "#c7332e"; ctx.lineWidth = 2.5; ctx.setLineDash([7, 4]);
    ctx.beginPath();
    rThin.trajMeanU.forEach((u, i) => i === 0 ? ctx.moveTo(xOf(i + 1), yOf(u)) : ctx.lineTo(xOf(i + 1), yOf(u)));
    ctx.stroke();

    ctx.strokeStyle = "#0f705c"; ctx.lineWidth = 2.8; ctx.setLineDash([]);
    ctx.beginPath();
    rThick.trajMeanU.forEach((u, i) => i === 0 ? ctx.moveTo(xOf(i + 1), yOf(u)) : ctx.lineTo(xOf(i + 1), yOf(u)));
    ctx.stroke();

    const lx = pad.l + 6, ly = H - pad.b - 42;
    ctx.fillStyle = "rgba(255,255,255,0.92)"; ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1;
    ctx.fillRect(lx, ly, 232, 36); ctx.strokeRect(lx, ly, 232, 36);
    ctx.font = "10.2px sans-serif"; ctx.textAlign = "left";
    ctx.fillStyle = "#0f705c"; ctx.fillText("— Thick Mean u(r) & A1–A5 Band", lx + 6, ly + 14);
    ctx.fillStyle = "#c7332e"; ctx.fillText("-- Thin Mean u(r) & A1–A5 Band", lx + 6, ly + 28);
  }

  function refreshInteractive() {
    const psiB = Math.pow(2, log2Psi);
    updateEraText(psiB);

    const flags = currentControlFlags();
    const synergyHaircut = Engine.getSynergyHaircut();

    const rThin  = Engine.runSingleAuction(agents, psiB, false, isSeq, flags.waveChk, flags.fireChk, synergyHaircut);
    const rThick = Engine.runSingleAuction(agents, psiB, true,  isSeq, flags.waveChk, flags.fireChk, synergyHaircut);

    for (let m = 0; m < 5; m++) {
      document.getElementById(`bidTxt_${m}`).innerHTML =
        `<span style="color:var(--thin);">Thin: ${rThin.U[m].toFixed(2)}</span> | <span style="color:var(--thick);">Thick: ${rThick.U[m].toFixed(2)}</span>`;
    }

    drawHomotopyCanvas(psiB);
    drawShockCanvas(psiB);
    const outSeries = drawOutturnCanvas(rThin, rThick, psiB);
    drawRoundsCanvas(rThin, rThick);

    const pMeta = PRESET_META[activePresetKey] || {
      label: "Custom Agent Blend",
      thinMode: outSeries.isSiloMode ? "Mode 2 Silo Fracture" : "Mode 1 Cash Squeeze",
      desc: "Custom individual assembly posture & simplex weights."
    };

    const hcPct = Math.round(synergyHaircut * 100);
    const mcRowA = (PRESET_META[activePresetKey] && PRESET_META[activePresetKey].rowIdx !== undefined) ? PRESET_META[activePresetKey].rowIdx : -1;
    const mcN = (mcRowA >= 0) ? Engine.getMcHomotopySeries(flags).bucketsByGrid[0][mcRowA].n : 84;
    document.getElementById("subPanelA").textContent = (mcRowA === 6) ? `All Cohorts (N=${mcN} MC)` : `${pMeta.label} (N=${mcN}${mcRowA >= 0 ? " MC" : " Local"})`;
    document.getElementById("subPanelB").textContent = `${SHOCK_SHORT_LBL[shockIdx]} at ψ=${psiB.toFixed(2)}x (${hcPct}% Haircut)`;
    document.getElementById("subPanelC").textContent = `${pMeta.label}: Yr-6 Thin ${outSeries.thinActive[6].toFixed(0)} vs Thick ${outSeries.thickActive[6].toFixed(0)}`;
    document.getElementById("subPanelD").textContent = `${isSeq ? "Sequential A1→A5" : "Simultaneous"} | ${flags.waveChk ? "13-Wave Bridge ON" : "No Wave Bridge"}`;

    syncPersonaButtonTooltips();
    document.getElementById("personaDiagBox").innerHTML =
      `<strong>Active Persona — ${pMeta.label}:</strong> ${pMeta.desc} ` +
      `<br><span style="color:#0f705c; font-weight:700;">Yr-6 Thick Attainment: ${outSeries.thickActive[6].toFixed(1)}%</span> &nbsp;|&nbsp; ` +
      `<span style="color:#c7332e; font-weight:700;">Yr-6 Thin Outturn: ${outSeries.thinActive[6].toFixed(1)} (${pMeta.thinMode})</span>`;

    const kThick = Engine.evalContractZones(rThick, true,  psiB, shockIdx, lambdaVal);
    const kThin  = Engine.evalContractZones(rThin,  false, psiB, shockIdx, lambdaVal);
    const nRedTk = kThick.filter(k => k.zone === "RED").length;
    const nAmbTk = kThick.filter(k => k.zone === "AMBER").length;

    const elTh = document.getElementById("kpiThinStatus");
    const elThSub = document.getElementById("kpiThinSub");
    const nRedTh = kThin.filter(k => k.zone === "RED").length;
    const nAmbTh = kThin.filter(k => k.zone === "AMBER").length;
    if (rThin.viableClosed && nRedTh === 0) {
      if (nAmbTh === 0) {
        elTh.innerHTML = `<span style="color:var(--green);">VIABLE (15/15 Green)</span>`;
      } else {
        elTh.innerHTML = `<span style="color:var(--green);">VIABLE</span> <span style="color:var(--amber);">(${nAmbTh} Amber)</span>`;
      }
      elThSub.textContent = `Yr-6 Outturn ${outSeries.thinActive[6].toFixed(0)}% | Survives λ=${lambdaVal.toFixed(2)}σ`;
    } else if (rThin.foolsGold) {
      elTh.innerHTML = `<span style="color:var(--red);">FAILED: CASH MIRAGE</span>`;
      elThSub.innerHTML = `<span style="color:var(--mirage); font-weight:700;">Nominal Yr-3 Cash OK</span> → Real Outturn ${outSeries.thinActive[6].toFixed(0)} (<span style="color:var(--red); font-weight:700;">${nRedTh}/15 K-Red</span>)`;
    } else {
      elTh.innerHTML = `<span style="color:var(--red);">${outSeries.isSiloMode ? "YR-2 SILO FRACTURE" : "DEADLOCK / EROSION"}</span>`;
      elThSub.innerHTML = `Real Outturn ${outSeries.thinActive[6].toFixed(0)} (<span style="color:var(--red); font-weight:700;">${nRedTh}/15 K-Red</span>)`;
    }

    const elTk = document.getElementById("kpiThickStatus");
    const elTkSub = document.getElementById("kpiThickSub");
    if (rThick.viableClosed && nRedTk === 0) {
      if (nAmbTk === 0) {
        elTk.innerHTML = `<span style="color:var(--thick);">VIABLE (15/15 Green)</span>`;
      } else if (nAmbTk === 15) {
        elTk.innerHTML = `<span style="color:var(--thick);">VIABLE</span> <span style="color:var(--amber);">(${nAmbTk}/15 Amber)</span>`;
      } else {
        elTk.innerHTML = `<span style="color:var(--thick);">VIABLE</span> <span style="color:var(--amber);">(${nAmbTk} Amber)</span>`;
      }
      elTkSub.textContent = hcPct > 0
        ? `Clears w/ -${hcPct}% CBAx Haircut & λ=${lambdaVal.toFixed(2)}σ`
        : `Topkis Fixed Point Holds at λ=${lambdaVal.toFixed(2)}σ`;
    } else if (rThick.viableClosed && nRedTk > 0) {
      elTk.textContent = `PLENARY RECALL (${nRedTk} Red)`;
      elTk.style.color = "var(--red)";
      elTkSub.textContent = `Severe shock λ=${lambdaVal.toFixed(2)}σ exceeds Amber buffer`;
    } else {
      elTk.textContent = "BELOW GATE THRESHOLD";
      elTk.style.color = "var(--red)";
      elTkSub.textContent = hcPct > 0
        ? `-${hcPct}% Haircut + Low α stalls K01–K15`
        : "Extreme retrenchment blocks K01–K15";
    }

    const P = Engine.getActiveProfileSpec();
    const fmtS = v => (v >= 0 ? "+" : "") + v.toFixed(1);
    document.getElementById("kpiCECompare").textContent = `${fmtS(rThin.trueCE)}% Thin → ${fmtS(rThick.trueCE)}% Thick`;
    document.getElementById("kpiCESub").textContent = `Active Synergy: +${(P.synSumPp * (1 - synergyHaircut)).toFixed(2)} pp (${P.anchor}, -${hcPct}% HC)`;
    document.getElementById("kpiSolvCompare").textContent = `${fmtS(rThin.trueSolvB)}B Thin vs ${fmtS(rThick.trueSolvB)}B Thick`;
    document.getElementById("kpiSolvSub").textContent = `Net Harvest & BODE³ Health/ACC (+${P.bode3Cum60B.toFixed(2)} ${P.bcurr} 60y, +${P.bode3dLE20.toFixed(2)}y LE₂₀)`;

    const chPayeEl = document.getElementById("chPayeEquivStrip");
    if (chPayeEl && P && P.payeEquiv) {
      const pe = P.payeEquiv;
      const cIso = P.currIso || "NZD";
      const sym = (cIso === "EUR") ? "€" : "$";
      const u5 = Math.max(0.0, Math.min(1.0, rThick.U[4]));
      const sc = rThick.viableClosed ? (0.35 + 0.65 * u5) : (0.25 * u5);
      const effPp = pe.delta_tau_l_pp * sc;
      const midPp = pe.arm2_mid_cut_pp * sc;
      const r1Arm3 = Math.max(0.0, pe.rates_ss0_pct[0] - (pe.rates_ss0_pct[0] - pe.rates_arm3_pct[0]) * sc);
      chPayeEl.innerHTML =
        `<strong>K15 Two-Key PAYE (Tables 37–38):</strong> &minus;${effPp.toFixed(2)} pp &tau;<sub>l</sub> = ` +
        `<strong>&minus;${effPp.toFixed(2)} pp</strong> all brackets | ` +
        `<strong style="color:#6d28d9;">&minus;${midPp.toFixed(2)} pp</strong> &le; ${sym}${Math.round(pe.mid_cap_curr / 1000)}k | ` +
        `<strong>${r1Arm3.toFixed(1)}%</strong> on first ${sym}${(pe.first_thr_curr / 1000).toFixed(1)}k`;
    }

    const chLrEl = document.getElementById("chLocalRatesStrip");
    if (chLrEl && P && P.localRates) {
      const lr = P.localRates;
      const cIso = P.currIso || "NZD";
      const divScale = 0.35 + 0.65 * psiB;
      const tkDiv = (lr.yr30_div_nat_curr_per_hh || 0) * divScale;
      const rurDiv = (lr.yr30_div_rural_curr_per_hh || 0) * divScale;
      chLrEl.innerHTML =
        `<strong>${lr.local_tax_label || "Council Rates"} (A2&times;A5):</strong> ` +
        `${Math.round(100 * (lr.local_s4b_mandate_share || 0))}% S4B / ${Math.round(100 * (lr.local_hc_mandate_share || 0))}% HC &rarr; ` +
        `Thick 2056 Dividend: <strong style="color:#065f46;">+${tkDiv.toFixed(0)} ${cIso}/yr/HH</strong> (Rural +${rurDiv.toFixed(0)}; Backlog ${(lr.backlog_2026_pct || 0).toFixed(0)}% &rarr; ${(lr.backlog_2056_ref_pct || 0).toFixed(1)}%)`;
    }

    const dcStripEl = document.getElementById("dcS3DiagStrip");
    if (dcStripEl) {
      const dcW = Engine.computeChDcWedge();
      const { phiDcN, phiDcS } = Engine.getDcConditionality();
      const bcurr = P.bcurr;
      const ampSgn = dcW.s3Amp >= 0 ? "+" : "";
      dcStripEl.innerHTML = `<strong>2-Node HVDC &amp; DC Wedge:</strong> &phi;<sub>N</sub>=${phiDcN.toFixed(2)}, &phi;<sub>S</sub>=${phiDcS.toFixed(2)} &rarr; S3/Hydro Amp: <strong>${ampSgn}${dcW.s3Amp.toFixed(3)}</strong> | 2050 Y_ExDC: ${dcW.yExDc2050.toFixed(1)} vs Y_SNA ${dcW.ySna2050.toFixed(1)} ${bcurr}`;
    }

    const zBadge = document.getElementById("shockZoneBadge");
    if (nRedTk > 0) {
      zBadge.textContent = `THICK: RED (${nRedTk} Recall Plenary)`;
      zBadge.style.background = "var(--red-bg)"; zBadge.style.color = "var(--red)";
    } else if (nAmbTk > 0) {
      zBadge.textContent = `THICK: AMBER (${nAmbTk} Auto-Remedy)`;
      zBadge.style.background = "var(--amber-bg)"; zBadge.style.color = "var(--amber)";
    } else {
      zBadge.textContent = "THICK: GREEN (15/15 Self-Clear)";
      zBadge.style.background = "var(--green-bg)"; zBadge.style.color = "var(--green)";
    }

    const activeK = (kViewMode === "thick") ? kThick : kThin;
    const kGrid = document.getElementById("kGrid");
    kGrid.innerHTML = activeK.map(k => {
      let note = "";
      if (k.zone === "GREEN") {
        note = `Self-clears at λ=${lambdaVal.toFixed(2)}σ (Green limit ${Math.max(0, k.rigLim).toFixed(2)}σ). Bid u=${k.uUp.toFixed(2)} ≥ ${k.crit.toFixed(2)}.`;
      } else if (k.zone === "AMBER") {
        note = `<strong>Auto-Remedy Active (≤${k.contLim.toFixed(2)}σ):</strong> ${k.amber}`;
      } else {
        note = k.uUp < k.crit
          ? `<strong>Contract Unmet:</strong> Upstream bid u=${k.uUp.toFixed(2)} below gate ${k.crit.toFixed(2)}.`
          : `<strong>Circuit-Breaker (&gt;${Math.max(0, k.contLim).toFixed(2)}σ):</strong> Reconvene 30-delegate Citizen Plenary.`;
      }
      return `
        <div class="k-tile ${k.zone}">
          <div class="k-top"><span>${k.id}</span><span class="pill ${k.zone}">${k.zone}</span></div>
          <div class="k-name">${k.title}</div>
          <div class="k-note">${note}</div>
        </div>
      `;
    }).join("");
  }

  function runMonteCarlo() {
    const psiB = Math.pow(2, log2Psi);
    const flags = currentControlFlags();
    const mcRes = Engine.runMonteCarloSimulation({
      psiB,
      mcSeed: flags.mcSeed,
      isSeq: flags.isSeq,
      waveChk: flags.waveChk,
      fireChk: flags.fireChk,
      shockIdx,
      lambdaVal
    });

    const activeRow = (PRESET_META[activePresetKey] || {}).rowIdx;
    const tbody = document.getElementById("mcTbody");
    tbody.innerHTML = mcRes.rows.map((r, i) => {
      const rowCls = (i === activeRow) ? 'class="active-arch-row"' : (i === 6 ? 'style="background:#f8fafc; font-weight:700;"' : "");
      return `
        <tr ${rowCls}>
          <td>${r.name}${i === activeRow ? " ★" : ""}</td>
          <td>${r.n}</td>
          <td>${r.pNom}%</td>
          <td class="neg">${r.pThV}%</td>
          <td class="warn">${r.pMir}%</td>
          <td class="pos">${r.pTkV}%</td>
          <td>${Number(r.cTh) >= 0 ? "+" : ""}${r.cTh}</td>
          <td class="pos">${Number(r.cTk) >= 0 ? "+" : ""}${r.cTk}</td>
          <td class="pos">${r.pSurv}%</td>
        </tr>
      `;
    }).join("");
    lastHomotopyCSV = mcRes.csvText;
  }

  let mcTimer = null;
  function refreshAll(immediateMC) {
    refreshInteractive();
    if (mcTimer) clearTimeout(mcTimer);
    if (immediateMC) {
      runMonteCarlo();
    } else {
      mcTimer = setTimeout(runMonteCarlo, 90);
    }
  }

  document.getElementById("psiSlider").addEventListener("input", (e) => {
    log2Psi = parseFloat(e.target.value);
    document.querySelectorAll(".era-btn").forEach(b => {
      b.classList.toggle("active", Math.abs(parseFloat(b.dataset.logpsi) - log2Psi) < 0.08);
    });
    refreshAll(false);
  });

  document.querySelectorAll(".era-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      log2Psi = parseFloat(btn.dataset.logpsi);
      document.getElementById("psiSlider").value = log2Psi;
      document.querySelectorAll(".era-btn").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      refreshAll(true);
    });
  });

  document.querySelectorAll(".preset-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      const key = btn.dataset.preset;
      activePresetKey = key;
      agents = cloneAgents(PRESETS[key]);
      document.querySelectorAll(".preset-btn").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      syncAgentLabels();
      refreshAll(true);
    });
  });

  document.querySelectorAll(".haircut-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      Engine.setSynergyHaircut(parseFloat(btn.dataset.hc));
      if (Engine.getSynergyHaircut() > 0.001) { const d = document.getElementById("chProtocolStressDetails"); if (d) d.open = true; }
      document.querySelectorAll(".haircut-btn").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      refreshAll(true);
    });
  });

  document.querySelectorAll("input[name='seqMode']").forEach(rad => {
    rad.addEventListener("change", (e) => {
      isSeq = (e.target.value === "seq");
      document.getElementById("protoBadge").textContent = isSeq ? "Sequential A1→A5" : "Simultaneous A1–A5";
      refreshAll(true);
    });
  });

  document.getElementById("chkWaveBridge").addEventListener("change", () => refreshAll(true));
  document.getElementById("chkAllowFireSale").addEventListener("change", () => refreshAll(true));

  document.getElementById("shockSelect").addEventListener("change", (e) => {
    shockIdx = parseInt(e.target.value, 10);
    refreshAll(true);
  });

  const sldChPhiN = document.getElementById("phiDcNSlider");
  const sldChPhiS = document.getElementById("phiDcSSlider");
  if (sldChPhiN) {
    sldChPhiN.addEventListener("input", (e) => {
      const pN = parseFloat(e.target.value);
      Engine.setDcConditionality(pN, null);
      if (pN > 0.001) { const d = document.getElementById("chCrossLedgerDetails"); if (d) d.open = true; }
      document.getElementById("phiDcNValTxt").textContent = pN.toFixed(2);
      refreshAll(false);
    });
  }
  if (sldChPhiS) {
    sldChPhiS.addEventListener("input", (e) => {
      const pS = parseFloat(e.target.value);
      Engine.setDcConditionality(null, pS);
      if (pS > 0.001) { const d = document.getElementById("chCrossLedgerDetails"); if (d) d.open = true; }
      document.getElementById("phiDcSValTxt").textContent = pS.toFixed(2);
      refreshAll(false);
    });
  }

  document.getElementById("lamSlider").addEventListener("input", (e) => {
    lambdaVal = parseFloat(e.target.value);
    document.getElementById("lamValTxt").textContent = lambdaVal.toFixed(2) + " σ";
    refreshAll(false);
  });

  document.querySelectorAll("input[name='kViewMode']").forEach(rad => {
    rad.addEventListener("change", (e) => {
      kViewMode = e.target.value;
      refreshInteractive();
    });
  });

  document.getElementById("btnRunMC").addEventListener("click", () => {
    mcSeed = (mcSeed + 104729) >>> 0;
    drawHomotopyCanvas(Math.pow(2, log2Psi));
    runMonteCarlo();
  });

  document.getElementById("btnExportCSV").addEventListener("click", () => {
    const blob = new Blob([lastHomotopyCSV], { type: "text/csv;charset=utf-8;" });
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = `Table_ThickVsThin_Explorer_${Engine.getActiveProfileId()}_Psi_${Math.pow(2, log2Psi).toFixed(3)}.csv`;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
  });

  document.querySelectorAll(".ch-prof-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      const sdgChkEl = document.getElementById("chkSdgFeedback");
      const sdgOn = !!(sdgChkEl && sdgChkEl.checked);
      Engine.syncChProfileAndSdgWeights(btn.dataset.prof, sdgOn);
      document.querySelectorAll(".ch-prof-btn").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      refreshAll(true);
    });
  });

  window.addEventListener("resize", () => refreshInteractive());

  const sdgChkInit = document.getElementById("chkSdgFeedback");
  if (sdgChkInit) {
    sdgChkInit.addEventListener("change", () => {
      syncChProfileAndSdgWeights();
      refreshInteractive();
      runMonteCarlo();
    });
  }

  // Monograph Section Reader Modal Controller (GFM-Safe MathJax v3 + Cross-Doc Links + Fresh-Tab Pop-Out)
  function mapHrefToDocKey(href) {
    const dec = decodeURIComponent(href || "").toLowerCase();
    if (dec.includes("document 2t")) return "doc2t";
    if (dec.includes("document 2b") || dec.includes("document 2d")) return "doc2b";
    if (dec.includes("document 2c") || dec.includes("document 2e")) return "doc2c";
    if (dec.includes("document 1f")) return "doc1f";
    return "";
  }

  function renderInlineMarkdown(textStr) {
    const codeSlots = [];
    const mathSlots = [];
    const linkSlots = [];
    const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

    let src = String(textStr || "").replace(/\$\s*`([^`\n]+?)`\$/g, (_, m) => "\\(" + m.trim() + "\\)");
    const stashMath = m => {
      const id = mathSlots.length;
      mathSlots.push('<span class="mjx-src">' + esc(m) + "</span>");
      return "@@IGWMATH" + id + "@@";
    };
    src = src.replace(/\\\[[\s\S]+?\\\]/g, stashMath);
    src = src.replace(/\\\([\s\S]+?\\\)/g, stashMath);

    src = src.replace(/`([^`\n]+)`/g, (_, c) => {
      const id = codeSlots.length;
      codeSlots.push("<code>" + esc(c) + "</code>");
      return "@@IGWCODE" + id + "@@";
    });

    src = src.replace(/\[([^\]]+)\]\(([^)]+)\)/g, (_, lbl, href) => {
      const id = linkSlots.length;
      const dKey = mapHrefToDocKey(href);
      const innerLbl = esc(lbl)
        .replace(/@@IGWCODE(\d+)@@/g, (__, i) => codeSlots[Number(i)])
        .replace(/@@IGWMATH(\d+)@@/g, (__, i) => mathSlots[Number(i)]);
      if (dKey) {
        linkSlots.push('<button type="button" class="doc-ref-link" data-doc="' + dKey + '">' + innerLbl + "</button>");
      } else {
        linkSlots.push('<a href="' + esc(href) + '" target="_blank" rel="noopener" style="color:var(--thick);font-weight:700;">' + innerLbl + "</a>");
      }
      return "@@IGWLINK" + id + "@@";
    });

    return esc(src)
      .replace(/\*\*([^*]+)\*\*/g, "<strong>$1</strong>")
      .replace(/\*([^*]+)\*/g, "<em>$1</em>")
      .replace(/@@IGWLINK(\d+)@@/g, (_, i) => linkSlots[Number(i)])
      .replace(/@@IGWMATH(\d+)@@/g, (_, i) => mathSlots[Number(i)])
      .replace(/@@IGWCODE(\d+)@@/g, (_, i) => codeSlots[Number(i)]);
  }

  function renderLiteMarkdown(mdText) {
    const fenceSlots = [];
    const dispMathSlots = [];
    const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

    let src = String(mdText || "").replace(/```([\s\S]*?)```/g, (_, c) => {
      const id = fenceSlots.length;
      fenceSlots.push('<pre style="background:#f1f5f9;padding:8px 10px;border-radius:6px;overflow-x:auto;"><code>' + esc(c.trim()) + "</code></pre>");
      return "\n\n@@IGWFENCE" + id + "@@\n\n";
    });

    src = src.replace(/\\\[([\s\S]+?)\\\]/g, (full) => {
      const id = dispMathSlots.length;
      dispMathSlots.push('<div style="margin:10px 0;overflow-x:auto;">' + esc(full) + "</div>");
      return "\n\n@@IGWDISP" + id + "@@\n\n";
    });

    const blocks = src.split(/\n\s*\n/);
    return blocks.map(blk => {
      const trimmed = blk.trim();
      if (!trimmed) return "";
      const mFence = trimmed.match(/^@@IGWFENCE(\d+)@@$/);
      if (mFence) return fenceSlots[Number(mFence[1])];
      const mDisp = trimmed.match(/^@@IGWDISP(\d+)@@$/);
      if (mDisp) return dispMathSlots[Number(mDisp[1])];

      const lines = trimmed.split("\n");
      if (lines.length >= 2 && lines[0].includes("|") && /^\s*\|?\s*:?-+:?\s*(\|\s*:?-+:?\s*)+\|?\s*$/.test(lines[1])) {
        const splitRow = r => r.trim().replace(/^\|/, "").replace(/\|$/, "").split("|").map(c => renderInlineMarkdown(c.trim()));
        const hdrCells = splitRow(lines[0]).map(c => '<th style="text-align:left;padding:5px 8px;background:#f1f5f9;border-bottom:1.5px solid #cbd5e1;">' + c + "</th>").join("");
        const bodyRows = lines.slice(2).filter(r => r.trim()).map(r =>
          "<tr>" + splitRow(r).map(c => '<td style="text-align:left;padding:5px 8px;border-bottom:1px solid #e2e8f0;">' + c + "</td>").join("") + "</tr>"
        ).join("");
        return '<div style="overflow-x:auto;margin:8px 0;"><table style="width:100%;border-collapse:collapse;font-size:12px;"><thead><tr>' + hdrCells + "</tr></thead><tbody>" + bodyRows + "</tbody></table></div>";
      }
      if (lines.every(l => /^[-*]\s+/.test(l.trim()))) {
        const items = lines.map(l => "<li>" + renderInlineMarkdown(l.trim().replace(/^[-*]\s+/, "")) + "</li>").join("");
        return "<ul>" + items + "</ul>";
      }
      if (lines.every(l => /^\d+\.\s+/.test(l.trim()))) {
        const items = lines.map(l => "<li>" + renderInlineMarkdown(l.trim().replace(/^\d+\.\s+/, "")) + "</li>").join("");
        return '<ol style="margin:4px 0 9px 0;padding-left:20px;">' + items + "</ol>";
      }
      return "<p>" + lines.map(renderInlineMarkdown).join("<br>") + "</p>";
    }).join("");
  }

  function typesetModalElements(els) {
    const valid = (els || []).filter(Boolean);
    if (!valid.length) return;
    const runTypeset = () => {
      if (!window.MathJax || !window.MathJax.typesetPromise) return;
      const basePromise = (window.MathJax.startup && window.MathJax.startup.promise)
        ? window.MathJax.startup.promise
        : Promise.resolve();
      const chained = basePromise.then(() => {
        if (window.MathJax.typesetClear) window.MathJax.typesetClear(valid);
        return window.MathJax.typesetPromise(valid);
      }).catch(err => console.error("MathJax modal typeset error:", err));
      if (window.MathJax.startup) window.MathJax.startup.promise = chained;
    };
    if (window.MathJax && window.MathJax.typesetPromise) {
      runTypeset();
    } else {
      const mjScript = document.getElementById("MathJax-script");
      if (mjScript) {
        mjScript.addEventListener("load", runTypeset, { once: true });
      }
    }
  }

  function popOutDocFreshTab(docKey) {
    const dbEl = document.getElementById("clearinghouse-doc-excerpts");
    if (!dbEl) return;
    const docDB = JSON.parse(dbEl.textContent);
    const entry = docDB[docKey] || docDB.doc2t;
    if (!entry) return;

    const secsHtml = entry.sections.map((sec, idx) =>
      '<section style="margin-bottom:24px;padding-bottom:18px;border-bottom:1px solid #e2e8f0;" id="sec_' + idx + '">' +
        '<h2 style="font-size:17px;color:#0d3b33;margin:0 0 10px 0;">' + renderInlineMarkdown(sec.heading) + "</h2>" +
        renderLiteMarkdown(sec.body_md) +
      "</section>"
    ).join("");

    const tabHtml = '<!DOCTYPE html><html lang="en"><head><meta charset="UTF-8">' +
      "<title>" + entry.title.replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</title>" +
      '<script>window.MathJax={tex:{inlineMath:[["\\\\(","\\\\)"]],displayMath:[["\\\\[","\\\\]"]],processEscapes:true}};<' + "/script>" +
      '<script async src="https://cdn.jsdelivr.net/npm/mathjax@3/es5/tex-chtml.js"><' + "/script>" +
      '<style>body{font-family:-apple-system,BlinkMacSystemFont,"Inter","Segoe UI",Roboto,sans-serif;background:#f6f8fa;color:#16202a;margin:0;padding:28px 20px;line-height:1.62;}' +
      ".page{max-width:960px;margin:0 auto;background:#fff;border:1px solid #d8e0e8;border-radius:12px;padding:28px 36px;box-shadow:0 2px 8px rgba(15,23,42,0.05);}" +
      "h1{font-size:22px;color:#0d3b33;margin:0 0 6px 0;} .sub{font-size:12.5px;color:#52606d;margin-bottom:22px;padding-bottom:12px;border-bottom:2px solid #27a386;}" +
      "code{background:#f1f5f9;padding:1.5px 5px;border-radius:4px;font-size:12.5px;}" +
      ".doc-ref-link{background:none;border:none;padding:0;color:#0f705c;font-weight:700;font-size:inherit;text-decoration:underline;}</style></head><body>" +
      '<div class="page"><h1>' + entry.title.replace(/&/g, "&amp;").replace(/</g, "&lt;") + "</h1>" +
      '<div class="sub"><strong>' + entry.themeBadge.replace(/&/g, "&amp;") + "</strong> &nbsp;&bull;&nbsp; " + entry.sourceMode.replace(/&/g, "&amp;") + "</div>" +
      secsHtml + "</div></body></html>";

    const blob = new Blob([tabHtml], { type: "text/html;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    window.open(url, "_blank", "noopener");
  }

  let activeModalDocKey = "doc2t";
  function openDocReaderModal(docKey) {
    const dbEl = document.getElementById("clearinghouse-doc-excerpts");
    if (!dbEl) return;
    const docDB = JSON.parse(dbEl.textContent);
    const entry = docDB[docKey] || docDB.doc2t;
    if (!entry) return;
    activeModalDocKey = entry.key;

    document.getElementById("docModalTitle").textContent = entry.title;
    document.getElementById("docModalSourceSub").textContent = entry.themeBadge + "  \u2022  " + entry.sourceMode;
    const rawLink = document.getElementById("docModalRawLink");
    if (rawLink) {
      rawLink.href = "#";
      rawLink.textContent = "Pop Out Fresh Tab \u2197";
    }

    document.querySelectorAll("#docModalTabBtns .doc-tab-btn").forEach(b => {
      if (docDB[b.dataset.doc]) {
        b.textContent = docDB[b.dataset.doc].pillLabel;
      }
      b.classList.toggle("active", b.dataset.doc === entry.key);
    });

    const contentEl = document.getElementById("docModalContent");
    contentEl.innerHTML = entry.sections.map((sec, idx) =>
      '<div class="doc-sec-block" id="docSec_' + idx + '">' +
        "<h4>" + renderInlineMarkdown(sec.heading) + "</h4>" +
        renderLiteMarkdown(sec.body_md) +
      "</div>"
    ).join("");
    contentEl.scrollTop = 0;

    contentEl.querySelectorAll(".doc-ref-link").forEach(btn => {
      btn.addEventListener("click", (e) => {
        if (e.metaKey || e.ctrlKey || e.shiftKey) popOutDocFreshTab(btn.dataset.doc);
        else openDocReaderModal(btn.dataset.doc);
      });
    });

    const tocEl = document.getElementById("docModalTocList");
    const secButtons = entry.sections.map((sec, idx) =>
      '<button type="button" class="doc-toc-item' + (idx === 0 ? " active" : "") + '" data-secidx="' + idx + '">' +
        renderInlineMarkdown(sec.heading) +
      "</button>"
    ).join("");
    const fullOutline = (entry.toc && entry.toc.length > entry.sections.length)
      ? '<div style="margin-top:12px; padding-top:10px; border-top:1px solid #e2e8f0; color:#64748b; font-size:10.8px;">' +
          '<strong style="display:block; margin-bottom:4px; color:#475569;">Full Document H2 Outline:</strong>' +
          entry.toc.map(h => '<div style="padding:2px 0;">\u2022 ' + renderInlineMarkdown(h) + "</div>").join("") +
        "</div>"
      : "";
    tocEl.innerHTML = secButtons + fullOutline;

    tocEl.querySelectorAll(".doc-toc-item").forEach(btn => {
      btn.addEventListener("click", () => {
        tocEl.querySelectorAll(".doc-toc-item").forEach(x => x.classList.remove("active"));
        btn.classList.add("active");
        const target = document.getElementById("docSec_" + btn.dataset.secidx);
        if (target) target.scrollIntoView({ behavior: "smooth", block: "start" });
      });
    });

    document.getElementById("docModalBackdrop").classList.add("open");
    typesetModalElements([contentEl, tocEl]);
  }

  function closeDocReaderModal() {
    const bd = document.getElementById("docModalBackdrop");
    if (bd) bd.classList.remove("open");
  }

  const readmeSummaryEl = document.querySelector("#assemblyReadmeCard > summary");
  if (readmeSummaryEl) {
    readmeSummaryEl.addEventListener("click", (e) => {
      const pill = e.target.closest(".readme-doc-pill");
      if (pill && pill.dataset.doc) {
        e.preventDefault();
        e.stopPropagation();
        if (e.metaKey || e.ctrlKey || e.shiftKey) {
          popOutDocFreshTab(pill.dataset.doc);
        } else {
          openDocReaderModal(pill.dataset.doc);
        }
      }
    });
  }
  const popRawLinkEl = document.getElementById("docModalRawLink");
  if (popRawLinkEl) {
    popRawLinkEl.addEventListener("click", (e) => {
      e.preventDefault();
      popOutDocFreshTab(activeModalDocKey);
    });
  }
  document.querySelectorAll(".doc-ref-link").forEach(btn => {
    btn.addEventListener("click", (e) => {
      if (e.metaKey || e.ctrlKey || e.shiftKey) popOutDocFreshTab(btn.dataset.doc);
      else openDocReaderModal(btn.dataset.doc);
    });
  });
  document.querySelectorAll("#docModalTabBtns .doc-tab-btn").forEach(btn => {
    btn.addEventListener("click", () => openDocReaderModal(btn.dataset.doc));
  });
  const closeBtnEl = document.getElementById("docModalCloseBtn");
  if (closeBtnEl) closeBtnEl.addEventListener("click", closeDocReaderModal);
  const bdEl = document.getElementById("docModalBackdrop");
  if (bdEl) {
    bdEl.addEventListener("click", (e) => { if (e.target === bdEl) closeDocReaderModal(); });
  }
  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape") closeDocReaderModal();
  });

  function applyAsmCollapseSet(idxList) {
    collapsedAssemblies.clear();
    idxList.forEach(i => collapsedAssemblies.add(i));
    for (let i = 0; i < 5; i++) {
      const el = document.getElementById(`asmItem_${i}`);
      if (el) el.classList.toggle("collapsed", collapsedAssemblies.has(i));
    }
    const focBtn = document.getElementById("btnFocusGridAsm");
    if (focBtn) focBtn.classList.toggle("active", collapsedAssemblies.has(0) && collapsedAssemblies.has(1) && collapsedAssemblies.has(2) && !collapsedAssemblies.has(3));
  }
  const btnExpAsm = document.getElementById("btnExpandAllAsm");
  const btnFocAsm = document.getElementById("btnFocusGridAsm");
  const btnColAsm = document.getElementById("btnCollapseAllAsm");
  if (btnExpAsm) btnExpAsm.addEventListener("click", () => applyAsmCollapseSet([]));
  if (btnFocAsm) btnFocAsm.addEventListener("click", () => {
    const isFoc = collapsedAssemblies.has(0) && collapsedAssemblies.has(1) && collapsedAssemblies.has(2) && !collapsedAssemblies.has(3);
    applyAsmCollapseSet(isFoc ? [] : [0, 1, 2]);
  });
  if (btnColAsm) btnColAsm.addEventListener("click", () => applyAsmCollapseSet([0, 1, 2, 3, 4]));

  // Initialize
  buildAssemblyControls();

  // Wave 8: 5-Lens Kaupapa Guide Drawer & Deep-Link Router (?kaupapa=...)
  const KAUPAPA_ALIASES = { iwi: "philanthropy", community: "philanthropy", directors: "venture", founders: "venture", treasury: "policy", econ: "economists", research: "economists", arts: "creatives", civic: "creatives" };
  function setChProfileKey(profId) {
    const btn = Array.from(document.querySelectorAll("#chProfileBtns button")).find(
      b => (b.dataset.prof === profId || b.dataset.chprof === profId || (b.textContent || "").indexOf(profId) >= 0)
    );
    if (btn) btn.click();
  }
  function setChPsiLog2(v) {
    const sld = document.getElementById("psiSlider");
    if (sld) { sld.value = String(v); sld.dispatchEvent(new Event("input")); }
    else log2Psi = v;
  }
  function setChPersona(pKey) {
    const btn = Array.from(document.querySelectorAll("button[data-preset]")).find(b => b.dataset.preset === pKey);
    if (btn) btn.click();
    else if (PRESETS[pKey]) { activePresetKey = pKey; agents = cloneAgents(PRESETS[pKey]); buildAssemblyControls(); }
  }
  function setChCheckbox(id, flag) {
    const el = document.getElementById(id);
    if (el && el.checked !== !!flag) { el.checked = !!flag; el.dispatchEvent(new Event("change")); }
  }
  function setChHaircut(hcVal) {
    const el = Array.from(document.querySelectorAll("[data-hc], input[name='hcMode'], input[type='radio']")).find(
      x => Math.abs(parseFloat(x.dataset.hc !== undefined ? x.dataset.hc : x.value) - hcVal) < 0.01
    );
    if (el) {
      if (el.tagName === "INPUT") { el.checked = true; el.dispatchEvent(new Event("change")); }
      else el.click();
    } else {
      Engine.setSynergyHaircut(hcVal);
    }
  }

  const KAUPAPA_SPECS = {
    philanthropy: {
      bullets: [
        "<strong>See Why Assemblies <code>A1</code> (Early Years) &amp; <code>A2</code> (Wh&#257;nau/Housing) Escape 3-Year Rationing:</strong> Compare <em>Thin Cash</em> (which slashes A1/A2 due to 3-yr cash drain) against <em>Thick Clearinghouse</em> (where 25-yr contracts <code>K01–K15</code> fund universal Gate 1–2 wraparound).",
        "<strong>Couple Lifetable &amp; Hospital Prevention (Card 2):</strong> Check <code>+UN SDG &amp; BODE&sup3;</code> to credit frontline childhood &amp; community care with downstream hospital/ACC savings.",
        "<strong>Protect Capacity Pacing (Card 2):</strong> Toggle <code>13-Wave Early-Adopter Bridge</code> on/off to see why steady <em>Te K&#257;hui Waka</em> pacing prevents early workforce bottlenecks."
      ],
      apply: () => {
        setChProfileKey("NZ_Dunedin1972");
        setChPsiLog2(0.0);
        setChPersona("sortition");
        setChHaircut(0.0);
        setChCheckbox("chkWaveBridge", true);
        setChCheckbox("chkAllowFireSale", false);
        setChCheckbox("chkSdgFeedback", true);
      },
      spotlights: ["chkWaveBridge", "chkSdgFeedback", "kGrid"]
    },
    venture: {
      bullets: [
        "<strong>Trace Assembly <code>A4</code> (Enterprise Shift) &times; <code>A1/A2</code> Contracts (<code>K01–K15</code>):</strong> Watch <code>Panel D</code> round-by-round convergence as <code>z_l &rarr; z_h</code> tax rotation pairs with domestic talent retention.",
        "<strong>Stress-Test Energy &amp; Dry-Hydro Shocks (Card 3):</strong> Select <code>S2 (Exergy / Grid)</code> or <code>S4 (Dry-Hydro)</code>, raise shock severity <code>&lambda;</code>, and drag Datacenter PPA sliders <code>&phi;<sub>N</sub>, &phi;<sub>S</sub></code> (0.00 &rarr; 1.00) to expand <code>Panel B</code> survival zones.",
        "<strong>Audit Asset Stewardship vs. Fire-Sales (Card 2):</strong> Toggle <code>Allow Asset Fire-Sales</code> to see how short-term privatization cash bookings erode long-run balance-sheet solvency in <code>Panel C</code>."
      ],
      apply: () => {
        setChProfileKey("NZ_Dunedin1972");
        setChPsiLog2(0.0);
        setChPersona("sortition");
        setChCheckbox("chkAllowFireSale", false);
        const shSel = document.getElementById("shockSelect");
        if (shSel) { shSel.value = "1"; shSel.dispatchEvent(new Event("change")); }
        const lamEl = document.getElementById("lamSlider");
        if (lamEl) { lamEl.value = "0.65"; lamEl.dispatchEvent(new Event("input")); }
      },
      spotlights: ["shockSelect", "phiDcNSlider", "subPanelB"]
    },
    policy: {
      bullets: [
        "<strong>Drag the 1972 &rarr; 2026 Backlog Homotopy Slider (<code>&psi;</code>, Card 1):</strong> Move <code>&psi;</code> from <code>1/16x (1972 Dunedin)</code> to <code>1.00x (2026 LTFM)</code> to watch 3-yr <em>Thin</em> viability collapse from ~79% to &lt;6% while 25-yr <em>Thick</em> clearing holds above 85% (<code>Panel A</code>).",
        "<strong>Watch Fiscal Hawks Flip from Brake to Enabler (Card 2):</strong> Switch personas to <em>Fiscal Hawks</em>—under Thin cash rules they trigger Mode-1 liability erosion (<code>Panel C</code>), whereas under Thick 25-yr <code>V_ACTUARIAL</code> rules they back full investment.",
        "<strong>Apply Treasury/ACC 30% Attribution Haircuts:</strong> Test <code>0% / 30% / 50%</code> synergy haircuts while tracking Crown–Local <code>Sector 4B</code> rates relief and <code>K15</code> Two-Key PAYE harvests in Card 3."
      ],
      apply: () => {
        setChProfileKey("NZ_Dunedin1972");
        setChPsiLog2(0.0);
        setChPersona("sortition");
        setChHaircut(0.30);
        setChCheckbox("chkWaveBridge", true);
        setChCheckbox("chkAllowFireSale", false);
      },
      spotlights: ["psiSlider", "subPanelA", "subPanelC"]
    },
    economists: {
      bullets: [
        "<strong>Simultaneous Vickrey-Nearest-Core vs. Sequential <code>A1&rarr;A5</code> Clearing (Card 2):</strong> Toggle protocol order to measure hold-up and submodular truncation when cross-assembly Topkis supermodularity (<code>H_SYN</code>) is not priced jointly.",
        "<strong>Run 1,000-Trial Dirichlet-Simplex Monte Carlo:</strong> Click <strong>Re-Run 1,000-Trial Monte Carlo</strong> to audit Thin Nominal vs. Thin Viable vs. Thick Viable closure across all 6 citizen archetype buckets, and export CSV.",
        "<strong>Cross-Country Twin &amp; Inline MathJax Proofs:</strong> Switch Card 1 to <code>FI_FBC1987</code> (Finland twin) and click the <code>Doc 2T / 2B / 2C / 1F</code> pills in the Guide bar below to inspect the formal theorems."
      ],
      apply: () => {
        setChProfileKey("FI_FBC1987");
        setChPsiLog2(0.0);
        setChPersona("sortition");
        setChHaircut(0.0);
      },
      spotlights: ["chProfileBtns", "btnRunMC", "assemblyReadmeCard"]
    },
    creatives: {
      bullets: [
        "<strong>Explore Assembly <code>A3</code> (Civic Mycelium &amp; Joiner Passport):</strong> Expand the 5 Assembly cards and adjust <code>A3</code>'s sliders to see how grassroots arts, clubs, and <em>kapa haka</em> (<code>K03, K08, K12</code>) cushion macro shocks across all five lanes.",
        "<strong>Compare Ordinary Kiwis vs. Polarized Silos (Card 2):</strong> Switch between <em>Citizens' Sortition</em>, <em>Mandate Silos</em>, and <em>CoL Populists</em> to see why representative citizens equipped with honest long-horizon ledgers outperform partisan silos.",
        "<strong>Read the Citizens' Assembly Blueprint (<code>Doc 1F</code>):</strong> Click the <code>Doc 1F</code> pill on the Guide bar below to open the deliberative sortition compact."
      ],
      apply: () => {
        setChProfileKey("NZ_Dunedin1972");
        setChPsiLog2(0.0);
        setChPersona("sortition");
        const expBtn = document.getElementById("btnExpandAllAsm");
        if (expBtn) expBtn.click();
      },
      spotlights: ["chAsmFoldBar", "assembliesContainer", "kGrid"]
    }
  };

  let activeChKaupapa = "policy";
  function renderChKaupapaTab(kpKey) {
    kpKey = KAUPAPA_ALIASES[kpKey] || kpKey;
    if (!KAUPAPA_SPECS[kpKey]) kpKey = "policy";
    activeChKaupapa = kpKey;
    document.querySelectorAll("#kaupapaTabs .kaupapa-tab").forEach(b => b.classList.toggle("active", b.dataset.kp === kpKey));
    const narr = document.getElementById("kaupapaNarrative");
    const hint = document.getElementById("kaupapaDeepLinkHint");
    if (narr) narr.innerHTML = "<ul>" + KAUPAPA_SPECS[kpKey].bullets.map(s => `<li>${s}</li>`).join("") + "</ul>";
    if (hint) hint.innerHTML = `Deep-link: <code>?kaupapa=${kpKey}</code>`;
  }
  function openEnclosingChDetails(el) {
    let d = el ? el.closest("details") : null;
    while (d) { d.open = true; d = d.parentElement ? d.parentElement.closest("details") : null; }
  }

  function pulseChSpotlights(ids) {
    (ids || []).forEach(id => {
      const el = document.getElementById(id);
      if (!el) return;
      openEnclosingChDetails(el);
      el.classList.remove("kaupapa-spotlight");
      void el.offsetWidth;
      el.classList.add("kaupapa-spotlight");
      setTimeout(() => el.classList.remove("kaupapa-spotlight"), 2800);
    });
  }

  const btnAucGuide = document.getElementById("btnAuctionGuide");
  const drwAucGuide = document.getElementById("auctionGuideDrawer");
  const btnCloseAuc = document.getElementById("btnCloseAuctionGuide");
  if (btnAucGuide && drwAucGuide) {
    btnAucGuide.addEventListener("click", () => {
      const willOpen = !drwAucGuide.classList.contains("open");
      drwAucGuide.classList.toggle("open", willOpen);
      const kpDrw = document.getElementById("kaupapaDrawer");
      if (willOpen && kpDrw) kpDrw.classList.remove("open");
    });
  }
  if (btnCloseAuc && drwAucGuide) {
    btnCloseAuc.addEventListener("click", () => drwAucGuide.classList.remove("open"));
  }

  const btnChKp = document.getElementById("btnKaupapaGuide");
  const drwChKp = document.getElementById("kaupapaDrawer");
  const clsChKp = document.getElementById("btnCloseKaupapa");
  if (btnChKp && drwChKp) {
    btnChKp.addEventListener("click", () => {
      const willOpenKp = !drwChKp.classList.contains("open");
      drwChKp.classList.toggle("open", willOpenKp);
      const aDrw = document.getElementById("auctionGuideDrawer");
      if (willOpenKp && aDrw) aDrw.classList.remove("open");
      renderChKaupapaTab(activeChKaupapa);
    });
  }
  if (clsChKp && drwChKp) clsChKp.addEventListener("click", () => drwChKp.classList.remove("open"));
  document.querySelectorAll("#kaupapaTabs .kaupapa-tab").forEach(b => {
    b.addEventListener("click", () => renderChKaupapaTab(b.dataset.kp));
  });
  const appChKp = document.getElementById("btnApplyKaupapaPreset");
  if (appChKp) {
    appChKp.addEventListener("click", () => {
      const sp = KAUPAPA_SPECS[activeChKaupapa];
      if (!sp) return;
      sp.apply();
      refreshAll(true);
      pulseChSpotlights(sp.spotlights);
    });
  }
  renderChKaupapaTab("policy");
  try {
    const qRaw = (new URLSearchParams(window.location.search).get("kaupapa") || "").toLowerCase();
    const qKey = KAUPAPA_ALIASES[qRaw] || qRaw;
    if (KAUPAPA_SPECS[qKey]) {
      if (drwChKp) drwChKp.classList.add("open");
      renderChKaupapaTab(qKey);
      KAUPAPA_SPECS[qKey].apply();
      setTimeout(() => pulseChSpotlights(KAUPAPA_SPECS[qKey].spotlights), 250);
    }
  } catch (_) {}

  refreshAll(true);
})();
