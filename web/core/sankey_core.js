/* Layer 2 Pure Mathematical & Accounting Core for the IGWelfare Sankey Explorer.
 * Zero DOM calls (no document.* / window.*) and zero HTML/SVG string templates.
 */
(function(root) {
  "use strict";

  const CANON_PROFILES = ["NZ_Dunedin1972", "NZ_GUiNZ2009", "FI_FBC1987", "SE_SCB1987"];
  const CANON_PHASES   = ["T0", "T2009", "SS0", "SS1", "SS2"];

  const PHASE_TITLES = {
    T0:    "T0 (Cohort Study Inception Baseline)",
    T2009: "T2009 (2009 Pre-Shock Historical Checkpoint)",
    SS0:   "SS0 (2025/2026 Pre-Reform Status Quo)",
    SS1:   "SS1 (Phase 1 Incubation & Land-to-Firm Reallocation)",
    SS2:   "SS2 (2050 Debt-Sunk, 18.25% PAYE & Super-64 Harvest)"
  };

  const defaultCrownProfileMemo = {};
  const defaultPhiProfileMemo   = {};

  function getRawProfile(db, profId, activeSdgMode) {
    return (activeSdgMode && db.profiles_sdg && db.profiles_sdg[profId])
      ? db.profiles_sdg[profId]
      : db.profiles[profId];
  }

  function getCanonRegionsForProfile(db, profId, activeSdgMode) {
    const rawP = getRawProfile(db, profId, activeSdgMode);
    const regs = (rawP && rawP.domRegions) || ["Rural", "Small", "Large", "Auckland"];
    return ["National", regs[3], regs[2], regs[1], regs[0], "Urban"];
  }

  // Resolve region key across NZ (`Auckland`), Finland (`Helsinki`), and Sweden (`Stockholm`) by structural tier
  function resolveRegionForProfile(db, profId, reqReg, activeSdgMode) {
    if (reqReg === "National" || reqReg === "Urban") return reqReg;
    const rawTarget = getRawProfile(db, profId, activeSdgMode);
    if (!rawTarget) return "National";
    if (rawTarget.fiscal && rawTarget.fiscal[reqReg]) return reqReg;
    for (const srcPid of CANON_PROFILES) {
      const srcRaw = db.profiles[srcPid];
      const srcRegs = (srcRaw && srcRaw.domRegions) || [];
      const tierIdx = srcRegs.indexOf(reqReg);
      if (tierIdx >= 0) {
        const tgtRegs = rawTarget.domRegions || ["Rural", "Small", "Large", "Auckland"];
        if (tierIdx < tgtRegs.length) return tgtRegs[tierIdx];
      }
    }
    return "National";
  }

  function getOrderedProfiles(activeProfiles, activeProfile) {
    const ordered = CANON_PROFILES.filter(p => activeProfiles.indexOf(p) !== -1);
    return ordered.length > 0 ? ordered : [activeProfile];
  }

  function getOrderedRegions(db, targetProf, activeRegions, activeRegion, activeSdgMode) {
    const canon = getCanonRegionsForProfile(db, targetProf, activeSdgMode);
    const mapped = activeRegions.map(r => resolveRegionForProfile(db, targetProf, r, activeSdgMode));
    const ordered = canon.filter(r => mapped.indexOf(r) !== -1);
    return ordered.length > 0 ? ordered : [resolveRegionForProfile(db, targetProf, activeRegion, activeSdgMode)];
  }

  function getOrderedPhases(activePosterPhases, activePhase) {
    const ordered = CANON_PHASES.filter(p => activePosterPhases.indexOf(p) !== -1);
    return ordered.length > 0 ? ordered : [activePhase];
  }

  function posterPhasesForLayout(layoutKey, activePhase) {
    if (layoutKey === "single") return [activePhase];
    if (layoutKey === "drift2") return ["T0", "SS0"];
    if (layoutKey === "drift3") return ["T0", "T2009", "SS0"];
    if (layoutKey === "pair2")  return ["SS0", "SS2"];
    if (layoutKey === "stack3") return ["SS0", "SS1", "SS2"];
    if (layoutKey === "arc4" || layoutKey === "arc5") return CANON_PHASES.slice();
    return null;
  }

  function isPreReformOnlyPhases(phases) {
    return phases.every(p => p === "SS0" || p === "T2009" || p === "T0");
  }

  // Returns ordered list of `{ prof, phase, reg, slotKey }` panels (at most ONE axis has length > 1)
  function buildPanelSpecs(db, profs, regs, phases, activeRegion, activePhase, activeSdgMode) {
    const effRegs   = (profs.length > 1) ? [activeRegion] : regs;
    const effPhases = (profs.length > 1 || effRegs.length > 1) ? [activePhase] : phases;
    const specs = [];
    profs.forEach(pr => {
      effRegs.forEach(rgReq => {
        const reg = resolveRegionForProfile(db, pr, rgReq, activeSdgMode);
        effPhases.forEach(ph => {
          specs.push({ prof: pr, phase: ph, reg, slotKey: `${pr}__${reg}__${ph}` });
        });
      });
    });
    return specs;
  }

  function phaseTitleFor(profEntry, ph) {
    if (ph === "T0" && profEntry && profEntry.t0Title) return profEntry.t0Title;
    if (ph === "T2009" && profEntry && profEntry.t2009Title) return profEntry.t2009Title;
    return PHASE_TITLES[ph] || ph;
  }

  function computeRegionalKappa4(bp) {
    if (bp.regionalRetention && Array.isArray(bp.regionalRetention.kappa4) && bp.regionalRetention.kappa4.length === 4) {
      return bp.regionalRetention.kappa4;
    }
    const regs = bp.domRegions || ["Rural", "Small", "Large", "Auckland"];
    const pw   = bp.popWeights || [0.16, 0.24, 0.259, 0.341];
    const Q0   = regs.map(r => (bp.fates && bp.fates[r] && bp.fates[r].SS0) ? bp.fates[r].SS0.meanQ : 1.0);
    let qNat0 = 0;
    for (let i = 0; i < 4; i++) qNat0 += pw[i] * Q0[i];
    const qShield = 0.45 * qNat0;
    const raw = Q0.map(q => Math.max(0.08 * qNat0, q - qShield));
    let denom = 0;
    for (let i = 0; i < 4; i++) denom += pw[i] * raw[i];
    return raw.map(v => v / Math.max(1e-9, denom));
  }

  function regionalEffectiveEta(kappaR, phi) {
    const m = (1.0 - phi) + phi * kappaR;
    if (m <= 1.0) return Math.max(0.05, m);
    const satBoost = 0.16 * Math.log(m);
    const tieboutDrag = 0.22 * phi * (kappaR - 1.0);
    return Math.min(1.04, Math.max(0.86, 1.0 + satBoost - tieboutDrag));
  }

  function blend2D(M0, MP, eta, targetTotal) {
    const out = M0.map((row, i) => row.map((v0, j) => Math.max(0.0, (1.0 - eta) * v0 + eta * MP[i][j])));
    if (targetTotal !== null && targetTotal !== undefined) {
      let s = 0;
      out.forEach(r => r.forEach(v => { s += v; }));
      if (s > 1e-9) {
        const sc = targetTotal / s;
        for (let i = 0; i < out.length; i++) {
          for (let j = 0; j < out[i].length; j++) out[i][j] = +(out[i][j] * sc).toFixed(4);
        }
      }
    }
    return out;
  }

  function deriveNodeTotalsFromMats(mats, colCounts) {
    const out = [];
    for (let c = 0; c < colCounts.length; c++) {
      if (c < colCounts.length - 1) {
        const M = mats[c];
        for (let i = 0; i < M.length; i++) {
          out.push(+M[i].reduce((a, b) => a + b, 0).toFixed(3));
        }
      } else {
        const Mp = mats[colCounts.length - 2];
        for (let j = 0; j < colCounts[c]; j++) {
          let s = 0;
          for (let i = 0; i < Mp.length; i++) s += Mp[i][j];
          out.push(+s.toFixed(3));
        }
      }
    }
    return out;
  }

  function rebuildCsvForPhi(rawCsv, fatesPhases, fiscalPhases, isFiscal) {
    if (!rawCsv) return rawCsv;
    const lines = rawCsv.trim().split(/\r?\n/);
    if (lines.length < 2) return rawCsv;
    const hdrs = lines[0].split(",");
    const rows = lines.slice(1).map(l => l.split(","));
    CANON_PHASES.forEach(ph => {
      const ip = hdrs.findIndex(h => h === `${ph}_Pop_Pct`);
      const ic = hdrs.findIndex(h => h.startsWith(`${ph}_CohortFlow_`));
      rows.forEach((r, idx) => {
        if (isFiscal && fiscalPhases && fiscalPhases[ph]) {
          if (ip >= 0 && idx < fiscalPhases[ph].pop29.length) r[ip] = fiscalPhases[ph].pop29[idx].toFixed(2);
          if (ic >= 0 && idx < fiscalPhases[ph].flow29.length) r[ic] = fiscalPhases[ph].flow29[idx].toFixed(2);
        } else if (!isFiscal && fatesPhases && fatesPhases[ph]) {
          if (ip >= 0 && idx < fatesPhases[ph].pop18.length) r[ip] = fatesPhases[ph].pop18[idx].toFixed(2);
        }
      });
    });
    const ip0 = hdrs.findIndex(h => h === "SS0_Pop_Pct");
    const ip2 = hdrs.findIndex(h => h === "SS2_Pop_Pct");
    const ic0 = hdrs.findIndex(h => h.startsWith("SS0_CohortFlow_"));
    const ic2 = hdrs.findIndex(h => h.startsWith("SS2_CohortFlow_"));
    const lastCol = hdrs.length - 1;
    rows.forEach(r => {
      if (isFiscal && ic0 >= 0 && ic2 >= 0 && hdrs[lastCol].indexOf("Cumul") === 0) {
        r[lastCol] = (parseFloat(r[ic2]) - parseFloat(r[ic0])).toFixed(2);
      } else if (!isFiscal && ip0 >= 0 && ip2 >= 0) {
        r[lastCol] = (parseFloat(r[ip2]) - parseFloat(r[ip0])).toFixed(2);
      }
    });
    return [hdrs.join(","), ...rows.map(r => r.join(","))].join("\n");
  }

  function computeSS0CouncilPoolLeverage(pp) {
    const lr = pp.localRates || {};
    const hcSh  = (typeof lr.local_hc_mandate_share === "number") ? lr.local_hc_mandate_share : 0.04;
    const s4bSh = (typeof lr.local_s4b_mandate_share === "number") ? lr.local_s4b_mandate_share : 0.96;
    // NZ (4% HC, 96% S4B pipes/roads) => ~0.133 max share of SS1 wedge; FI/SE (58% municipal ECE/schools) => ~0.306
    return Math.min(0.42, Math.max(0.10, 0.08 + 0.36 * hcSh + 0.04 * s4bSh));
  }

  function buildPhiAdjustedView(baseP, phi, memoKey, isSS0Counterfactual, memoStore) {
    const store = memoStore || defaultPhiProfileMemo;
    if (!isSS0Counterfactual && phi <= 0.0005) return baseP;
    if (isSS0Counterfactual && phi >= 0.9995) return baseP;
    if (store[memoKey]) return store[memoKey];

    const pp = JSON.parse(JSON.stringify(baseP));
    const regs = pp.domRegions || ["Rural", "Small", "Large", "Auckland"];
    const pw   = pp.popWeights || [0.16, 0.24, 0.259, 0.341];
    const kappa4 = computeRegionalKappa4(pp);

    const rollUpSpatial = (ph) => {
      const aggSpecs = [
        { key: "Urban",    idxs: [1, 2, 3] },
        { key: "National", idxs: [0, 1, 2, 3] }
      ];
      aggSpecs.forEach(sp => {
        if (!pp.fates[sp.key] || !pp.fates[sp.key][ph]) return;
        let wSum = 0;
        sp.idxs.forEach(i => { wSum += pw[i]; });
        const ws = sp.idxs.map(i => pw[i] / Math.max(1e-9, wSum));
        const subR = sp.idxs.map(i => regs[i]);

        const sumMat = (getter) => {
          const baseM = getter(subR[0]);
          return baseM.map((row, rIdx) => row.map((_, cIdx) => {
            let acc = 0;
            subR.forEach((rk, k) => { acc += ws[k] * getter(rk)[rIdx][cIdx]; });
            return +acc.toFixed(4);
          }));
        };

        const fpA = pp.fates[sp.key][ph];
        fpA.F12 = sumMat(rk => pp.fates[rk][ph].F12);
        fpA.F23 = sumMat(rk => pp.fates[rk][ph].F23);
        fpA.F34 = sumMat(rk => pp.fates[rk][ph].F34);
        fpA.F45 = sumMat(rk => pp.fates[rk][ph].F45);
        fpA.pop18 = deriveNodeTotalsFromMats([fpA.F12, fpA.F23, fpA.F34, fpA.F45], [3, 3, 3, 3, 6]);
        let qAgg = 0;
        subR.forEach((rk, k) => { qAgg += ws[k] * pp.fates[rk][ph].meanQ; });
        fpA.meanQ = +qAgg.toFixed(3);
        fpA.exit1Floored = (fpA.pop18[12] < 0.85);

        const mpA = pp.fiscal[sp.key][ph];
        mpA.M12 = sumMat(rk => pp.fiscal[rk][ph].M12);
        mpA.M23 = sumMat(rk => pp.fiscal[rk][ph].M23);
        mpA.M34 = sumMat(rk => pp.fiscal[rk][ph].M34);
        mpA.M45 = sumMat(rk => pp.fiscal[rk][ph].M45);
        mpA.M56 = sumMat(rk => pp.fiscal[rk][ph].M56);
        mpA.flow29 = deriveNodeTotalsFromMats([mpA.M12, mpA.M23, mpA.M34, mpA.M45, mpA.M56], [4, 4, 5, 3, 5, 8]);
        mpA.pop29 = mpA.pop29.map((_, idx) => {
          let acc = 0; subR.forEach((rk, k) => { acc += ws[k] * pp.fiscal[rk][ph].pop29[idx]; });
          return +acc.toFixed(2);
        });
        if (Array.isArray(mpA.exitPop4) && subR.every(rk => Array.isArray(pp.fiscal[rk][ph].exitPop4))) {
          mpA.exitPop4 = mpA.exitPop4.map((_, idx) => {
            let acc = 0; subR.forEach((rk, k) => { acc += ws[k] * pp.fiscal[rk][ph].exitPop4[idx]; });
            return +acc.toFixed(2);
          });
        }
        mpA.badAdult  = +(mpA.flow29[21] + mpA.flow29[22] + mpA.flow29[24] + mpA.flow29[25]).toFixed(2);
        mpA.goodAdult = +(mpA.flow29[26] + mpA.flow29[27]).toFixed(2);
        mpA.netFisc   = +(mpA.goodAdult - mpA.badAdult).toFixed(2);
      });
    };

    if (isSS0Counterfactual) {
      // Counterfactual inside SS0 / T0: "What if existing local council rates / municipal taxes were nationalized (phi: 1 -> 0)?"
      const poolShare = Math.max(0.0, Math.min(1.0, 1.0 - phi));
      const gammaSS0  = computeSS0CouncilPoolLeverage(pp);

      ["SS0", "T2009", "T0"].forEach(ph => {
        regs.forEach((rk, ri) => {
          if (!pp.fates[rk] || !pp.fates[rk][ph] || !pp.fates[rk].SS1) return;
          const kap = kappa4[ri];
          // Low-kappa rural/small-town councils gain equalized trunk & AHC relief; primate enclaves shed Tiebout land bid-up
          const regGain = Math.min(1.05, Math.max(0.06, 0.30 + 0.85 * (1.0 - kap)));
          const histMult = (ph === "T0") ? 0.65 : ((ph === "T2009") ? 0.85 : 1.0);
          const theta   = poolShare * gammaSS0 * regGain * histMult;

          const fBase = baseP.fates[rk][ph], fRef1 = baseP.fates[rk].SS1, fp = pp.fates[rk][ph];
          fp.F12 = blend2D(fBase.F12, fRef1.F12, theta, 100.0);
          fp.F23 = blend2D(fBase.F23, fRef1.F23, theta, 100.0);
          fp.F34 = blend2D(fBase.F34, fRef1.F34, theta, 100.0);
          fp.F45 = blend2D(fBase.F45, fRef1.F45, theta, 100.0);
          fp.pop18 = deriveNodeTotalsFromMats([fp.F12, fp.F23, fp.F34, fp.F45], [3, 3, 3, 3, 6]);
          fp.meanQ = +(fBase.meanQ * (1.0 - 0.032 * poolShare * (kap - 1.0))).toFixed(3);
          fp.exit1Floored = (fp.pop18[12] < 0.85);

          const mBase = baseP.fiscal[rk][ph], mRef1 = baseP.fiscal[rk].SS1, mp = pp.fiscal[rk][ph];
          mp.M12 = blend2D(mBase.M12, mRef1.M12, theta, null);
          mp.M23 = blend2D(mBase.M23, mRef1.M23, theta, null);
          mp.M34 = blend2D(mBase.M34, mRef1.M34, theta, null);
          mp.M45 = blend2D(mBase.M45, mRef1.M45, theta, null);
          mp.M56 = blend2D(mBase.M56, mRef1.M56, theta, null);
          mp.flow29 = deriveNodeTotalsFromMats([mp.M12, mp.M23, mp.M34, mp.M45, mp.M56], [4, 4, 5, 3, 5, 8]);
          mp.pop29  = mBase.pop29.map((v0, idx) => +Math.max(0.0, (1.0 - theta) * v0 + theta * mRef1.pop29[idx]).toFixed(2));
          if (Array.isArray(mBase.exitPop4) && Array.isArray(mRef1.exitPop4)) {
            mp.exitPop4 = mBase.exitPop4.map((v0, idx) => +Math.max(0.0, (1.0 - theta) * v0 + theta * mRef1.exitPop4[idx]).toFixed(2));
          }
          mp.badAdult  = +(mp.flow29[21] + mp.flow29[22] + mp.flow29[24] + mp.flow29[25]).toFixed(2);
          mp.goodAdult = +(mp.flow29[26] + mp.flow29[27]).toFixed(2);
          mp.netFisc   = +(mp.goodAdult - mp.badAdult).toFixed(2);
        });
        rollUpSpatial(ph);
      });
    } else {
      // SS1 / SS2 counterfactual: test devolving progressive land & estate pool toward SS0 local silos (phi: 0 -> 1)
      const eta4 = kappa4.map(k => regionalEffectiveEta(k, phi));
      ["SS1", "SS2"].forEach(ph => {
        regs.forEach((rk, ri) => {
          if (!pp.fates[rk] || !pp.fates[rk][ph] || !pp.fates[rk].SS0) return;
          const eta = eta4[ri], kap = kappa4[ri];
          const f0 = pp.fates[rk].SS0, fp = pp.fates[rk][ph];
          fp.F12 = blend2D(f0.F12, fp.F12, eta, 100.0);
          fp.F23 = blend2D(f0.F23, fp.F23, eta, 100.0);
          fp.F34 = blend2D(f0.F34, fp.F34, eta, 100.0);
          fp.F45 = blend2D(f0.F45, fp.F45, eta, 100.0);
          fp.pop18 = deriveNodeTotalsFromMats([fp.F12, fp.F23, fp.F34, fp.F45], [3, 3, 3, 3, 6]);
          fp.meanQ = +(fp.meanQ * (1.0 + 0.055 * phi * (kap - 1.0))).toFixed(3);
          fp.exit1Floored = (fp.pop18[12] < 0.85);

          const m0 = pp.fiscal[rk].SS0, mp = pp.fiscal[rk][ph];
          mp.M12 = blend2D(m0.M12, mp.M12, eta, null);
          mp.M23 = blend2D(m0.M23, mp.M23, eta, null);
          mp.M34 = blend2D(m0.M34, mp.M34, eta, null);
          mp.M45 = blend2D(m0.M45, mp.M45, eta, null);
          mp.M56 = blend2D(m0.M56, mp.M56, eta, null);
          mp.flow29 = deriveNodeTotalsFromMats([mp.M12, mp.M23, mp.M34, mp.M45, mp.M56], [4, 4, 5, 3, 5, 8]);
          mp.pop29  = mp.pop29.map((vp, idx) => +Math.max(0.0, (1.0 - eta) * m0.pop29[idx] + eta * vp).toFixed(2));
          mp.exitPop4 = mp.exitPop4.map((vp, idx) => +Math.max(0.0, (1.0 - eta) * m0.exitPop4[idx] + eta * vp).toFixed(2));
          mp.badAdult  = +(mp.flow29[21] + mp.flow29[22] + mp.flow29[24] + mp.flow29[25]).toFixed(2);
          mp.goodAdult = +(mp.flow29[26] + mp.flow29[27]).toFixed(2);
          mp.netFisc   = +(mp.goodAdult - mp.badAdult).toFixed(2);
        });
        rollUpSpatial(ph);
      });
    }

    Object.keys(pp.fates || {}).forEach(rk => {
      if (pp.table15_raw && pp.table15_raw[rk]) {
        pp.table15_raw[rk] = rebuildCsvForPhi(pp.table15_raw[rk], pp.fates[rk], null, false);
      }
      if (pp.table14_raw && pp.table14_raw[rk]) {
        pp.table14_raw[rk] = rebuildCsvForPhi(pp.table14_raw[rk], null, pp.fiscal[rk], true);
      }
    });

    store[memoKey] = pp;
    return pp;
  }

  function buildCrownOnlyView(baseP, memoKey, memoStore) {
    const store = memoStore || defaultCrownProfileMemo;
    if (store[memoKey]) return store[memoKey];
    const cp = JSON.parse(JSON.stringify(baseP));
    const lr = cp.localRates || {};
    const adultM = Math.max(0.5, cp.adultStockM || 4.0);
    const s4bSh = (lr.local_s4b_mandate_share !== undefined) ? lr.local_s4b_mandate_share : 0.96;
    const hcSh  = (lr.local_hc_mandate_share  !== undefined) ? lr.local_hc_mandate_share  : 0.04;
    const own26 = lr.local_ownrev_2026_bcurr || 9.25;
    const ownS0 = lr.local_ownrev_yr30_ss0_bcurr || (1.35 * own26);
    const ownRf = lr.local_ownrev_yr30_ref_bcurr || (0.95 * own26);
    Object.keys(cp.fiscal || {}).forEach(rk => {
      Object.keys(cp.fiscal[rk] || {}).forEach(ph => {
        const fp = cp.fiscal[rk][ph];
        if (!fp || !fp.flow29 || !fp.M56) return;
        const retSh = Math.max(0.25, 1.0 - (fp.pop29[20] || 10.0) / 100.0);
        const ownB = (ph === "T0") ? 0.78 * own26 : ((ph === "T2009") ? 0.86 * own26 : ((ph === "SS0") ? ownS0 : ((ph === "SS1") ? 0.5 * (own26 + ownRf) : ownRf)));
        const locOwnK = retSh * (ownB / adultM);
        const n28Sh = Math.min(0.90, 1.52 * hcSh);
        const rev28K = Math.min(0.65 * fp.flow29[27], n28Sh * locOwnK);
        const rev27K = Math.min(0.55 * fp.flow29[26], locOwnK - rev28K);
        const out26K = Math.min(0.58 * fp.flow29[25], s4bSh * locOwnK);
        const outHcK = hcSh * locOwnK;
        const sc26 = Math.max(0.35, (fp.flow29[25] - out26K) / Math.max(1e-6, fp.flow29[25]));
        const sc27 = Math.max(0.35, (fp.flow29[26] - rev27K) / Math.max(1e-6, fp.flow29[26]));
        const sc28 = Math.max(0.30, (fp.flow29[27] - rev28K + outHcK) / Math.max(1e-6, fp.flow29[27]));
        for (let r5 = 0; r5 < 5; r5++) {
          fp.M56[r5][4] = +(fp.M56[r5][4] * sc26).toFixed(4);
          fp.M56[r5][5] = +(fp.M56[r5][5] * sc27).toFixed(4);
          fp.M56[r5][6] = +(fp.M56[r5][6] * sc28).toFixed(4);
        }
        fp.flow29[25] = +(fp.flow29[25] * sc26).toFixed(2);
        fp.flow29[26] = +(fp.flow29[26] * sc27).toFixed(2);
        fp.flow29[27] = +(fp.flow29[27] * sc28).toFixed(2);
        fp.badAdult   = +(fp.flow29[21] + fp.flow29[22] + fp.flow29[24] + fp.flow29[25]).toFixed(2);
        fp.goodAdult  = +(fp.flow29[26] + fp.flow29[27]).toFixed(2);
        fp.netFisc    = +(fp.goodAdult - fp.badAdult).toFixed(2);
      });
    });
    cp.title = cp.title + " [Crown-Only Scope]";
    store[memoKey] = cp;
    return cp;
  }

  function interpPhiSeries(arr, phi) {
    if (!Array.isArray(arr) || arr.length < 5) return null;
    const pos = Math.min(4.0, Math.max(0.0, phi * 4.0));
    const i0 = Math.floor(pos), i1 = Math.min(4, i0 + 1), w = pos - i0;
    return (1.0 - w) * arr[i0] + w * arr[i1];
  }

  function hexToRgbArr(hex) {
    const n = parseInt(hex.slice(1), 16);
    return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
  }

  // Optimal Callout Placement (Ported directly from exportSankeyToHTML.m)
  function placeCalloutBox(pMeta, rib, xPin, yPin, boxW, boxH) {
    const minX = 30, maxX = pMeta.svgW - 25, minY = 114, maxY = 764;
    let candX = [xPin + 36, xPin - boxW - 36, pMeta.colX[1] + 30, pMeta.colX[3] + 30, maxX - boxW - 20];
    candX = candX.map(v => Math.min(Math.max(v, minX), maxX - boxW));
    const candY = [yPin - 0.5 * boxH];
    for (let s = 0; s <= 24; s++) candY.push(minY + (s / 24.0) * Math.max(1, maxY - boxH - minY));

    let bestScore = 1e12, bestX = candX[0], bestY = candY[0];
    for (const cx of candX) {
      for (let cy of candY) {
        cy = Math.min(Math.max(cy, minY), maxY - boxH);
        let pen = 0;
        if (rib) {
          for (let i = 0; i < rib.svgX.length; i++) {
            const rx = rib.svgX[i];
            if (rx >= cx && rx <= cx + boxW) {
              const ov = Math.max(0, Math.min(cy + boxH, rib.svgYBot[i] + 8) - Math.max(cy, rib.svgYTop[i] - 8));
              if (ov > 0) pen += 1400 + 160 * ov;
            }
          }
        }
        for (const lb of pMeta.lblBoxes) {
          const ox = Math.max(0, Math.min(cx + boxW, lb[1] + 12) - Math.max(cx, lb[0] - 12));
          const oy = Math.max(0, Math.min(cy + boxH, lb[3] + 8) - Math.max(cy, lb[2] - 8));
          if (ox > 0 && oy > 0) pen += 850 + 0.6 * ox * oy;
        }
        pen += 0.05 * Math.abs((cy + 0.5 * boxH) - yPin) + 0.02 * Math.abs((cx + 0.5 * boxW) - xPin);
        if (pen < bestScore) { bestScore = pen; bestX = cx; bestY = cy; }
      }
    }
    return {
      boxX: bestX,
      boxY: bestY,
      attX: Math.min(Math.max(xPin, bestX), bestX + boxW),
      attY: Math.min(Math.max(yPin, bestY), bestY + boxH)
    };
  }

  function computeLocalRatesMetrics(bp, activeRegion, crownMemoKey, crownMemo) {
    const lr = bp.localRates || {};
    const cIso = (bp.kcurr || "kNZD").replace(/^k/, "");
    const isRural = (activeRegion === "Rural" || activeRegion.indexOf("Rural_") === 0);
    const div30 = isRural
      ? (lr.yr30_div_rural_curr_per_hh || 0)
      : ((activeRegion === "National") ? (lr.yr30_div_nat_curr_per_hh || 0) : (lr.yr30_div_urban_curr_per_hh || 0));
    const pv60  = ((lr.pv2_60yr_div_nat_curr_per_hh || 0) / 1000.0).toFixed(1);
    const s4bPct = Math.round(100 * (lr.local_s4b_mandate_share || 0));
    const hcPct  = Math.round(100 * (lr.local_hc_mandate_share || 0));
    const cleanMandate = String(lr.local_mandate_label || "Horizontal Trunks").replace(/\s*\([^)]*\)\s*$/, "");

    const mCons = (bp.fiscal && bp.fiscal[activeRegion]) ? bp.fiscal[activeRegion]["SS2"] : null;
    const mCrwn = buildCrownOnlyView(bp, crownMemoKey, crownMemo).fiscal[activeRegion]["SS2"];
    const roiCons = mCons ? (mCons.goodAdult / Math.max(0.1, mCons.badAdult)) : 0;
    const roiCrwn = mCrwn ? (mCrwn.goodAdult / Math.max(0.1, mCrwn.badAdult)) : 0;
    const fCons   = mCons ? mCons.netFisc : 0;
    const strippedK = (mCons && mCrwn) ? Math.max(0.0, mCons.badAdult - mCrwn.badAdult) : 0;
    return {
      lr, cIso, div30, pv60, s4bPct, hcPct, cleanMandate,
      roiCons, roiCrwn, fCons, strippedK
    };
  }

  const IGW_SANKEY_CORE = {
    CANON_PROFILES,
    CANON_PHASES,
    PHASE_TITLES,
    getRawProfile,
    getCanonRegionsForProfile,
    resolveRegionForProfile,
    getOrderedProfiles,
    getOrderedRegions,
    getOrderedPhases,
    posterPhasesForLayout,
    isPreReformOnlyPhases,
    buildPanelSpecs,
    phaseTitleFor,
    computeRegionalKappa4,
    regionalEffectiveEta,
    blend2D,
    deriveNodeTotalsFromMats,
    rebuildCsvForPhi,
    computeSS0CouncilPoolLeverage,
    buildPhiAdjustedView,
    buildCrownOnlyView,
    interpPhiSeries,
    hexToRgbArr,
    placeCalloutBox,
    computeLocalRatesMetrics
  };

  root.IGW_SANKEY_CORE = IGW_SANKEY_CORE;
  if (typeof module !== "undefined" && module.exports) {
    module.exports = IGW_SANKEY_CORE;
  }
})(typeof globalThis !== "undefined" ? globalThis : this);
