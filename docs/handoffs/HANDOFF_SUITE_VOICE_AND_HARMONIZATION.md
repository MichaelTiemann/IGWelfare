# Handoff: Full-Suite Voice, Epistemic Firewall & Cross-Volume Harmonization

* **Branch Stack:** `doc1-voice-and-suite-harmonization` stacked directly on `fiduciary-governance-suite` (do not merge either branch to `main` until the full suite reads cleanly end-to-end and passes all CI gates).
* **Baseline Verified On `fiduciary-governance-suite`:**
  * Live CUDA VRAM polling, centralized `Backend.SelectLowMemory5D` (`src/utils/Resolve_Compute_Backend.m`), and completed VFI vectorization pass with updated wall-clock benchmark timings already synced into `Document 2F.md` (`107` automated tests).
  * Full-grid 4-twin CSVs materialized and synced across all 3 HTML explorers (`NZ_Dunedin1972`, `NZ_GUiNZ2009`, `FI_FBC1987`, `SE_SCB1987`; `311` schema-validated CSVs in [`docs/DATA_DICTIONARY.md`](../DATA_DICTIONARY.md)).
  * Reorganized `plots/` (6 thematic subfolders) and `docs/` (`docs/fiduciary/`, `docs/notes/`, `docs/handoffs/archive/`).
  * Anchor voice exemplars already drafted and verified: **[Document 1B](../../Document%201B.md)** (*Ego / Agency Policy Brief*), **[Document 1I](../../Document%201I.md)** (*Compounding Capability*), and **[Document 5](../../Document%205.md)** (*Superego / Fiduciary Stewardship Treatise*).

---

## 1. Editorial Compass (Non-Negotiable Register Rules)

Every edit on this branch follows the six-shelf audience and epistemic separation established across `Document 1B`, `Document 1I`, and `Document 5`:

### A. Six-Shelf Audience, Epistemic & Register Architecture

| Shelf | Primary Audience | Epistemic Role | Register & Craft Standard |
| :--- | :--- | :---: | :--- |
| **`Document 1A–1I`** (*Ego / Agency & Common Cause*) | Conscientious practitioners—Ministers, MPs, mayors, advisors, directors, university & `CRI`/`PRO` builders, founders, educators, and civic coalitions—working to deliver better outcomes for their communities. | Plain-English translation of `[E1–E4]` *(confidence key, not front-loaded taxonomy)* | **Orientation, Resolution, Context, and Common Cause.** Invite readers to use the browser explorers, spot hidden traps, and ally across silos. Banish inline code-variable speed-bumps (`tau_a`, `pi_CGPI`, `Omega_FP`, `Phi_5`, `0-ULP`, `ker(H)`) from narrative sentences; translate elasticities into 4-function-calculator arithmetic (`0.85%/yr` is roughly `20%` over a generation); explain every accounting jump (`0.0B` excess emergency-backlog drag, never unexplained "magic tricks"); introduce `[E1]`–`[E4]` naturally as a plain-English confidence key. |
| **`Document 3`** (*The Supermodularity & GDP Bridge*) | **MBIE**, **MPI**, the **Commerce Commission**, **NZGCP**, **EDNZ**, and economic-development agencies operating primarily or ultimately in GDP, productivity, market-structure, and growth-capital terms. | Bridge from `[E1–E2]` growth ledgers to `[E3]` cross-sector synergy | **Constructive Growth-Agency Bridge.** Details the practical superpowers of supermodularity—bridging the coalition encouragement of `Document 1A` (and `1B`/`1I`) directly to the formal operator, attribution, and policy-composition rigor of `Document 2D` and `Document 2E` (integrating `Table 46` onshore capital retention, `Table 47` `M1–M4` scorecards, and `Table 49` three-twin comparisons). |
| **`Document 4`** (*The Practice Paradigm: Tomography & Telemetry*) | **The Treasury**, **Ministry of Finance**, and the specialist advisory ecosystem (**Motu**, **Infometrics**, **NZIER**, and fiscal consultancies). | Practical synthesis of `Document 2T` across `[E1–E4]` | **New Operating Paradigm for Fiscal Practice.** Practical synthesis of `Document 2T` across finance, budgeting, and fiscal stewardship—justifying **economic tomography and economic telemetry** as the standard professional paradigm replacing thin single-scalar `OBEGAL` and representative-agent baselines. |
| **`Document 5`** (*Superego / Kaupapa & Kaitiakitanga*) | Cabinet, Treasury/Auditor-General/Integrity Branch stewards, Institute of Directors fellows, constitutional scholars, and *Te Tiriti* co-designers. | Constitutional spine across `[E1–E4]` *(explicit `[E1+E2]` firewall)* | **Composed Institutional Register.** Unites Westminster collective responsibility, `§ 131` / IoD **Governance Equipoise** (never "Boardroom Equipoise"), and *kaupapa* / *kaitiakitanga*. Zero colloquial interjections or casual analogies (no sports metaphors, no calculus-derivative metaphors, no `"--voila!--"`). Tasteful, compact MathJax glimpses only; heavy derivations route to `Document 2`. |
| **`Document 2` & `Document 2A–2G`** (*Scientific Core*) | Academic economists, OLG/VFI researchers, econometricians, and journal referees. | **`[E1–E2]` Academic Foundations** | **Full-Throated Scientific Engagement.** Research question, testable hypothesis, structural process, empirical register results, and complete literature references. Positions `IGWelfare` as disciplined users of established theories making credible, peer-reviewable incremental advances: our `[E1–E2]` foundations expressed in formal academic terms. |
| **`Document 2T`, `Document 2R`, & `Document 2W`** (*Frontier Syntheses & Provocations*) | Interdisciplinary macro, risk, resilience, wellbeing, and mechanism-design scholars invited into peer review and collaboration. | **`[E3]` Syntheses & `[E4]` Experiments / Provocations** | **Bolder Multi-Front Technical Claims.** Heavily backed by theory, proofs, and rigorous open-source computation, yet moving the ball farther in more directions than a typical single-step journal paper—explicitly framing thick-number conditioning (`2T`), compound shock resolvents (`2R`), and multi-plane wellbeing observation (`2W`) as `[E3]` syntheses and `[E4]` promising experiments and provocations inviting academic review and collaboration. |

* **Standalone Flagship Overture ([`docs/notes/MONIAC_TO_TOMOGRAPHY.md`](../notes/MONIAC_TO_TOMOGRAPHY.md), 4-page / 3-sheet A3 print brief):** Creates demand for honest economic measurement through Bill Phillips's 1949 MONIAC lineage and seven core operators (keeping Governance & Democratic Permission in `Document 5` / `Document 1F`). Its *"What `IGWelfare` Delivers"* blockquote—framing `IGWelfare` as **an impartial proving ground, yet uncompromisingly honest about fiscal, human, and physical reality** (avoiding passive *"policy-agnostic"* wording)—serves as our canonical identity anchor across `README.md`, `Document 1C.md`, and `Document 4.md`.

### B. Shared Structural Invariants Across All Volumes

1. **Strict `[E1 + E2]` Firewall (`Zero-Tier-3` Bedrock vs. `[E3]` Stress Envelope):** Never blur `[E2]` and `[E3]` into a single pillar or row label. `[E1 + E2]` (quadruple-entry `SFC` conservation + calibrated 5D Bellman + `19/19` frozen-parameter `NZ x FI x SE` register validation) constitute the locked `Zero-Tier-3` evidentiary bedrock (`NZD 362.3B` direct resilience floor, `NZD 664.4B` onshore corporate dividend retention, `NZD 4,227/HH` Year-30 rates-cap camouflage). `[E3]` sits strictly above that firewall (`NZD 1,077.3B` cascaded option value, `394.1%` vs. `16.4%` Year-75 shocked debt, `10.9% -> 55.4%` regional employer survival). `[E4]` covers institutional governance and `15/15` Citizens' Assembly Core clearing.
2. **Aotearoa New Zealand Vernacular & 100% Workforce Scope:** Use natural NZ phrasing (*post-school*, *tertiary, vocational, and applied-science*, *apprenticeships, polytechnics, wānanga, universities*; never UK *"Post-18"*). Keep domestic analogies close to home (never remote US real-estate anecdotes). Ensure capability narratives explicitly cover `100%` of the working population—early childhood/youth, trades/vocational mastery, university graduates, and `TRL 5–9` applied translation (including high-temperature superconductors, fusion energy, biomedicine, clean-exergy grids, biosecurity, and dual-use resilience).
3. **Constitutional & Statutory Precision:** Frame real-terms balance-sheet discipline as constitutional division of labour (leaving inflation targeting to the Reserve Bank and sovereign risk pricing to international credit markets), not a modeling shortcut. Use statutory section symbols (`§ 131`, `§ 9`, `§§ 32–37`).
4. **Silent Interior Architecture:** Apply `Observe -> Know/Infer -> Model/Audit -> Decide -> Implement` as an editorial check on every paragraph's authority and trajectory—never as mechanical section-heading labels.
5. **No Unverified External Claims:** Keep `[To verify ...]` / `[Verify primary source: ...]` placeholders intact until verified against primary sources (especially the Callaghan Innovation / Gracefield / Hutt City QV / MBIE figures in `Document 1B` and `Document 1I`).
6. **Parity-Test & GFM Hygiene Discipline:** Never introduce tabs, raw `<sub>`/`<sup>`, forbidden MathJax macros, MathJax inside headings/blockquotes, or bare `$` currency signs. Before deleting or rephrasing a technical token in any volume, check the parity-test anchor tables (`test_cr4_monograph_parity.m`, `test_ns5_monograph_parity.m`, `test_sdg_doc2c_parity.m`, `test_doc2t_four_ring_parity.m`, `test_e4_epistemic_stamp_and_charter.m`, `test_se3_sweden_explorers_and_charter.m`, `test_spec_doc_parity.m`).

---

## 2. Sub-Wave Cadence & Execution Discipline

Treat Waves `2.1`–`2.5` as **organizational containers**, not single-session quotas. Splitting large edits into small, self-contained sub-waves protects prose quality, prevents context truncation, and keeps every Git commit reviewable:

1. **One Volume per Narrative Sub-Wave:** Tackle **one document per sub-wave** (`2.1a`, `2.1b`, etc.) for every narrative or bridge volume (`1A–1I`, `3`, `4`, `5`, `2T`, `2R`, `2W`). Follow a deliberate five-step rhythm: **(a) Read & audit current text -> (b) Agree editorial targets & claims -> (c) Apply idempotent patch -> (d) Run `audit_doc_references.py` + targeted parity test(s) -> (e) Commit & tick the sub-wave checkbox.**
2. **Split Within Long Documents When Needed:** If a single monograph (`Document 1A.md` or `Document 1G.md`) spans multiple distinct parts or audiences, split it further (`2.1b.1` executive/audience briefings, `2.1b.2` empirical sections & calls to action) rather than rushing a 750-line rewrite in one turn.
3. **Separate Mechanical Syncs From Prose Craft:** Only batch multiple files in one sub-wave when performing strictly mechanical synchronization in `Wave 2.5b` (updating `plots/<subfolder>/` paths, `107`-test manifest counts, and `SE_SCB1987` / `Table 46–49` cross-links).
4. **Fresh-Chat Friendly Checkpoints:** Because each sub-wave leaves the repository green (`TOTAL ISSUES: 0`) and updates the checklist below, spin up a fresh chat whenever a conversation approaches heavy context—no state is lost between sub-waves.

---

## 3. Phased Sub-Wave Roadmap

### Wave 2.0 — Baseline Diagnostic & Parity-Token Inventory
* [x] **Sub-wave 2.0a:** Run `~/igw_handoffs/audit_suite_voice_baseline.py` to produce `~/igw_handoffs/suite_voice_baseline.txt` (word counts, parameter-jargon density, 2-twin vs. 3-twin references, `s NN` citations, and parity-test locked tokens per file).

### Wave 2.1 — Front Door & Master Monograph (`Document 1C.md`, `Document 1A.md`)
* [x] **Sub-wave 2.1a (`Document 1C.md`):** Refresh the 6-page front door to incorporate the full `1A–1I` + `3/4/5` suite map, `NZ x FI x SE` three-twin proof, 4-sector `SFC` Headline Camouflage, and browser explorer calls to action.
* [x] **Sub-wave 2.1b (`Document 1A.md` — split into `2.1b.1` / `2.1b.2` if helpful):** Smooth narrative flow to the `1B`/`1I` practitioner standard, add Sweden Twin #3 alongside Finland, weave `Document 1I` (post-school capability) and `Document 5` (fiduciary stewardship) cleanly into the multi-audience briefings, and verify `test_cr4` / `test_ns5` anchor tokens.

### Wave 2.2 — Delivery, Civic & Deliberative Trio (`Document 1D.md`, `Document 1E.md`, `Document 1F.md`)
* [x] **Sub-wave 2.2a (`Document 1D.md`):** Align *Te Kāhui Waka* 13-wave sequencing with `Document 5` Governance Equipoise, `Order B` `TRL 5–9` pacing, and `Table 47` (`M1–M4`); clear residual inline variable speed-bumps.
* [x] **Sub-wave 2.2b (`Document 1E.md`):** Refine grassroots civic-capacity prose, confirm `[E1 + E2]` vs. `[E3]` hatched arts/civic bounds (`Table 19E`), and align explorer calls to action.
* [x] **Sub-wave 2.2c (`Document 1F.md`):** Harmonize Five Contingent Citizens' Assemblies (`A1–A5`, `K01–K15`) with `Document 5` Governance Equipoise, `Table 47` (`15/15` clearing, `NZD 0.000B` shading), and `Table 49` three-twin clearinghouse parity.

### Wave 2.3 — Resilience & Wellbeing Pair (`Document 1G.md`, `Document 1H.md`)
* [x] **Sub-wave 2.3a (`Document 1G.md`):** Elevate narrative clarity to the `1B`/`1I` standard while keeping `[E1 + E2]` `Zero-Tier-3` (`NZD 362.3B`) strictly firewalled from `[E3]` (`NZD 1,077.3B`, `394.1% -> 16.4%` shocked debt) and syncing `Table 43D`/`47`/`49` three-twin symmetry.
* [x] **Sub-wave 2.3b (`Document 1H.md`):** Polish practitioner voice on `1 + 3 + 1` Five-Ring wellbeing tomography, keeping `ker(H)` nullspace honesty clear in plain English and routing technical equations to `Document 2W.md`.

### Wave 2.4 — Agency Bridges, Practice Paradigm Field Guide & Feedback Fold-In
* [ ] **Sub-wave 2.4a (`Document 1B.md`, `Document 1I.md`, & `Document 5.md` feedback pass):** Verify primary-source Gracefield / Callaghan Innovation / MBIE / Hutt City QV figures to replace placeholders in `1B` and `1I`, and fold in external reader feedback collected on `1B`, `1I`, and `5`.
* [x] **Sub-wave 2.4b (`Document 3.md` — MBIE, MPI, Commerce Commission, NZGCP, EDNZ):** Sharpen the GDP/supermodularity bridge connecting `Document 1A`/`1B`/`1I` encouragement into `Document 2D`/`2E` rigor (incorporating `Table 46` onshore capital retention, `Table 47` `M1–M4` scorecards, `Table 49` three-twin proof, and `Document 1I` capability allies).
* [x] **Sub-wave 2.4c (`Document 4.md` — The Treasury, Ministry of Finance, Motu, Infometrics, fiscal consultancies):** Synthesize `Document 2T` across finance, budgeting, and fiscal stewardship (`[E1 + E2]` firewall, `View F: Consolidated Reality`, `SE_SCB1987` workflows) to justify economic tomography and economic telemetry as the standard paradigm of fiscal practice.

### Wave 2.5a — Frontier `[E3–E4]` Syntheses & Academic Provocations (`Document 2T`, `2R`, `2W`)
* [x] **Sub-wave 2.5a.1 (`Document 2T.md`):** Frame explicitly as a rigorously backed multi-front `[E3]`/`[E4]` synthesis inviting academic review and collaboration; align cross-links into `Document 4.md` and `Document 5.md`.
* [x] **Sub-wave 2.5a.2 (`Document 2R.md`):** Sync `SE_SCB1987` (`Tables 48, 48B, 49`), `Tables 46 & 47`, and frontier `[E3]`/`[E4]` positioning.
* [x] **Sub-wave 2.5a.3 (`Document 2W.md`):** Sync `Document 4`/`5` links, `[E3]`/`[E4]` peer-review framing, and `SE_SCB1987` telemetry context.

### Wave 2.5b — Scientific `[E1–E2]` Core & Reference Layer (`Document 2`, `2A–2G`, `GLOSSARY`, `USER_GUIDE`, `README`, `Finland_Twin_Validation`)
* [x] **Sub-wave 2.5b.1 (Mechanical Path, Benchmark & Manifest Sync):** Synchronize reorganized `plots/<subfolder>/` and `docs/notes/` paths, updated VFI wall-clock benchmark timings from `Document 2F.md`, and live `107`-test counts across `README.md`, `USER_GUIDE.md`, `Document 2.md`, and `Document 2G.md`.
* [ ] **Sub-wave 2.5b.2 (`[E1–E2]` Scientific Core & Twin #3 Alignment):** Preserve full-throated scientific literature engagement (`research -> hypothesis -> process -> results -> references`) across `Document 2A–2G`, `GLOSSARY.md`, and `Finland_Twin_Validation.md` while aligning `SE_SCB1987` (`Tables 48, 48B, 49`) and `Tables 46–47` cross-references.

### Wave 2.6 — Final Pre-Merge Verification Across Stacked Branches
* [ ] **Sub-wave 2.6a:** Zero-issue pan-document audit (`python3 scripts/audit_doc_references.py`), zero-violation data-dictionary audit (`python3 scripts/validate_data_dictionary.py`), and full `107/107` regression verification on macOS Octave and Windows MATLAB CUDA (`run('tests/run_all_tests.m')`).
* [ ] **Sub-wave 2.6b:** Merge `fiduciary-governance-suite` -> `main`, rebase/verify `doc1-voice-and-suite-harmonization`, and merge -> `main`.

---

## 4. Exact Fresh-Session Kickoff Prompt

> Please load `user:multi-wave-refactoring-workflow` and read `docs/handoffs/HANDOFF_SUITE_VOICE_AND_HARMONIZATION.md` alongside the uploaded `suite_voice_baseline.txt`. We are on stacked branch `doc1-voice-and-suite-harmonization` (above `fiduciary-governance-suite`). Let's review the Wave 2.0 diagnostic and start **Sub-wave 2.1a (`Document 1C.md`)**—working one volume per sub-wave with a clean audit and commit at the end of each sub-wave.
