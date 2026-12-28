# Document 1A–1I Narrative Finish-Line Handoff (`doc1-edits`)

**Date:** 2026-12-28  
**Branch:** `doc1-edits` (unified tip incorporating `doc3-edits` + `doc4-edits` + `Document 2E`/`2T`/`3`/`4` passes and re-rendered MATLAB figures)  
**Verification Status at Handoff:** `scripts/audit_doc_references.py` (`TOTAL ISSUES: 0` across 31 Markdown files); Octave parity gates (`test_e4_epistemic_stamp_and_charter`, `test_doc2t_four_ring_parity`, `test_sdg_doc2c_parity`, `test_ns5_monograph_parity`, `test_cr4_monograph_parity`, `test_spec_doc_parity`) all PASS.

---

## 1. Completed Before This Handoff

1. **Suite-Wide Technical & Policy-Circle Sync:**
   - Reconciled commitment codes (`C31` = NIWA telemetry; `C33` = `3.0%` GDP defence) and dual-state policy circles (`full16`, `coalition_2026` `n=23`, `coalition_2026 + C33` `n=24`, `Enable_NDC = false/true`) against `Document 2E §8.2 Table 8.2B`.
   - Zero stale `Archetype`, `C31`-for-defence, or `2T`-operator-mechanics leaks remain across `Document 1A–1I`, `Document 5`, `GLOSSARY.md`, `README.md`, or `MONIAC_TO_TOMOGRAPHY.md`.
2. **`Document 4.md` (Operational Fiscal Practice Field Guide):**
   - Reframed around thick numbers vs. thin scalars and three fiscal diagnoses (`Diagnosis I / II / III`), re-rendering `output/NZ_Dunedin1972/Fig_Doc4_ViewC_Tomographic_Triad_Dunedin_22.png` in Windows MATLAB.
   - Installed the calm institutional four-stage frontier arc across `§3.1 -> §6`: taking stock after `Table 4.1` / `Figures 4.2–4.3` (budget defence to strategic navigation), breaking the 40-year *omit vs. fake shadow-dollar* impasse in `§4`, testing boundary resilience in `§5`, and closing back to lived human wellbeing with explicit `ker H = NaN` humility in `§6`.
3. **`Document 3.md` (Strategic Coalition Bridge):**
   - Tightened Executive Overview and Parts I–II into a *Great Lesson* opening (four funded policy silos + emergent `+1` Arts & Civic ring), removing defensive early citation walls and statistical gunfire.
   - Replaced the dense Regimes 1–5 bullet wall with a 5-row table, gave Trajectory 8 rhythmic payoff beats, framed `Tables A.3–A.4` as live Policy Mirage Explorer snapshots (including `phi_DC_N` HVDC firming, rates-cap regimes, and `Enable_NDC`), and elevated `Table A.5` as the headline NZ vs. Nordic Twins benchmark.
   - Fixed Panel A label overlap (`Yr 25: Phase 2 (SS2)` vs. `Default Wedges`) in `plots/hero_and_sankey/Plot_Counterfactuals_And_MirrorInvestments.m` and re-rendered `output/NZ_Dunedin1972/Fig_Counterfactual_8Scenarios_SS1_SS2_Dunedin_22.png` in Windows MATLAB.
4. **Branch Collapse (Option B):**
   - Merged `doc3-edits` (`51a247a`) into `doc4-edits`, resolved both `Document 3.md` hunks cleanly, and fast-forwarded `doc1-edits` onto the unified tip.

---

## 2. Editorial Lessons to Carry Forward Across `Document 1A–1I`

Apply these six narrative principles during the human-led read-through of `Document 1A–1I` (plus `Document 5` and `GLOSSARY.md` touchups as needed):

1. **Calm Institutional Voice & *Great Lesson* Pacing:** Lead with the clear structural invitation and human/institutional stakes before introducing statistics; never front-load defensive citation walls or statistical gunfire. Earn curiosity first, then route interested readers to formal proofs.
2. **Clean Suite Division of Labor:**
   - `Document 2A–2G`: Locked `[E1–E2]` core economic theory (`Document 2E §8–§9` owns formal operator-semigroup mechanics, asymmetric regimes, and clearinghouse proofs).
   - `Document 2T`: Thick-number projections (`§T1–§T4`) and the Four-Plane Native-Unit Matrix Stack (`§T7`, `[E3–E4]`).
   - `Document 3`: Strategic coalition bridge (`4 × 4` funded silos + emergent `+1` Arts & Civic ring).
   - `Document 4`: Operational fiscal practice field guide.
   - `Document 5`: Statutory fiduciary treatise (`§ 131` Governance Equipoise).
3. **Tomography vs. Telemetry Discipline:** Keep the clean distinction—**economic tomography** diagnoses coupled multi-plane mechanisms; **economic telemetry** calibrates the operating envelope and tracks live physical/actuarial indicators (`Year-5 ACC`, `NIWA`, regional floors).
4. **Rhythmic Payoffs & Metric Hygiene:** One beat per statistic; two-tier precision without double-clutch prose (`~20%`, never `~20% (exact 20.19%)`); annual flows (`NZD B/yr`, `% of GDP/yr`, `NZD/HH/yr`) over undiscounted 60-year sums; `SS1` (Generation 1, 20–30 yr foundation enacted today) unlocking a portfolio of options for future Parliaments with `SS2` as one audited reference option.
5. **Non-Market Breakthrough & Epistemic Humility:** Where non-market domains appear (`Doc 1E`, `1G`, `1H`), calmly highlight the third door—native-unit co-registration with zero fabricated `CBAx` shadow dollars—and respect the `ker H = NaN` boundary where economics steps back for human judgment.
6. **Interactive Explorer Invitations & Three-Twin Motivation:** Frame tabular policy readouts as snapshots of what readers can test, combine, and prioritize live in the browser Explorers, and use `NZ vs. FI & SE` comparisons as both proof of possibility and competitive motivation.

---

## 3. Recommended Finish-Line Sequence for the Fresh Chat

1. **Read-through & Narrative Polish Pass on `doc1-edits`:** Walk through `Document 1A` through `Document 1I` in the user's preferred order (starting with the public front doors `1C` / `1A` / `1B`, then execution and frontier briefs `1D`–`1I`), checking openings, transitions, statistical pacing, figure legibility, and `Document 1I.md:L093` (`C31` context check).
2. **Pre-PR Verification Gate:**
   - Run `python3 scripts/audit_doc_references.py` (`TOTAL ISSUES: 0`).
   - Run `python3 scripts/normalize_artifacts.py` if any MATLAB figures are re-rendered.
   - Run full Octave/MATLAB verification (`run_tests_parallel.py` / `107/107` tests; never delete `tests/output/` golden-master fixtures).
3. **Final PR to `main`:** Open / merge the clean `doc1-edits -> main` PR and retire the superseded `doc3-edits` and `doc4-edits` branches once merged.

---

## 4. Deferred Post-PR Backlog (Do Not Scope-Creep Into `doc1-edits`)

- **GitHub Issue #76 — Cross-Twin Commitment Translator:** Target-Parity vs. Proportional-Step counterfactuals across `NZ_Dunedin1972`, `FI_FBC1987`, and `SE_SCB1987` (`Translate_Commitment_Across_Twins.m` + Explorer three-twin card).
- **`Document 2T §T5–§T6` De-Duplication:** Tighten formal operator/clearinghouse sections in `2T` into concise pedagogical summaries deferring formally to `Document 2E §8–§9`, preserving `2T §T7` as the flagship Four-Plane specification.
- **`Table 9.2` / Graphical Visibility Backlog:** Continue queued items in `docs/handoffs/GRAPHICAL_VISIBILITY_BACKLOG.md` after `doc1-edits` merges to `main`.
