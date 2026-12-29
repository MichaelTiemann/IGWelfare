# Multi-Wave Handoff: DATA_DICTIONARY.md — Dimensional Atlas, Entity-Relationship Map, & Schema Registry

**Target Branch:** `docs-data-dictionary-atlas` (cut from current `resilience-horizon3-tomography` or `main` once merged)
**Workstream Independence:** Pure documentation, read-only inventory extraction, and cross-reference hygiene. Makes **zero** edits to structural `.m` solvers, YAML physics, or `tests/output/` golden-master fixtures, and is intentionally decoupled from the **Fiduciary Governance / Citizens' Assembly Mandate Scorecard** workstream so both branches can evolve and merge in either order.

---

## 1. Mission & The Three-Document Reference Triad

As `IGWelfare` has grown across 5 domestic regions + `Abroad`, 5 production sectors, 2-node HVDC exergy, 5 resilience slack stocks, 7 orthogonal shocks, Horizon-2 spatial feedbacks (`H2-A`, `H2-B`, `H2-C`), dual-use R&D sequencing, and `1+3+1` Five-Ring wellbeing tomography, readers need a fast, authoritative way to decode any short code (`S5`, `H7`, `E4`/`Exit 4`, `SS2`, `Phi_5`, `phi_DC`, `C26`, `K15`, `R6`) and trace how dimensions, taxes, spending lanes, and ledgers join together.

Rather than bloating `USER_GUIDE.md` or `GLOSSARY.md`, establish a clean **three-document reference triad** with non-overlapping roles:

1. **`USER_GUIDE.md` — Operational Runbook (*How to Run It*):**
   * Standalone HTML5 explorers, MATLAB/Octave CLI setup, `SuiteOpts` flags, caching tiers, directory layout, and test execution.
2. **`GLOSSARY.md` — Institutional & Conceptual Lexicon (*What It Means*):**
   * Plain-language definitions for citizens, Treasury analysts, iwi/community leaders, and economists (`OBEGAL`, `CBAx`, ACC `OCL`, Nobel Prize foundations, *Te Kāhui Waka* & foiling control metaphors, and international peer benchmarks).
3. **`DATA_DICTIONARY.md` (NEW) — Dimensional Atlas, ER Map, & Schema Registry (*How Everything Joins*):**
   * Instant alphabetical symbol decoder & namespace-collision disambiguator, Entity-Relationship (ER) diagrams across all major model joins, canonical dimension catalog, `SS0`/`SS1`/`SS2` tax-and-spending-lane crosswalk, live `C01–C90` commitment catalog, YAML/CSV schema ownership index, and master Ledger -> Table -> Figure -> Monograph registry.

---

## 2. Known Documentation & Taxonomy Debt to Resolve During This Wave

Before writing prose, programmatically verify and resolve four concrete inconsistencies already flagged across the current repository:

1. **Overloaded Short-Code Namespaces (Disambiguate Without Breaking Legacy `.m`/YAML Field Names):**
   * **`S1`–`S5` (3-way overload):**
     1. *Production Sectors:* `S1` Primary, `S2` Knowledge/Clean-Exergy, `S3` Non-Tradables/CRE, `S4A` Human Co-Production & `S4B` Public Network Trunks, `S5` Sovereign Defence (`Compute_5Sector_Exergy_Equilibrium.m`).
     2. *Resilience Absorptive Slack Stocks:* `S1` Hard-Trunk Integrity, `S2` Biophysical Basin, `S3` Soft-Civic Surge, `S4` Exergy/Trade Autonomy, `S5` Balance-Sheet Headroom (`resilience_and_shocks.yaml`, `Tables 37–43D`).
     3. *Citizens' Assembly SOE Risk Channels:* `S1` Stock Formation Lag, `S2` `Sector 4A` Retention, `S3` Dry-Year Hydro/HVDC/DC, `S4` Export ToT/`CBAM`, `S5` Credit Spread Spike (+ `S6` Compound Polycrisis, `Compute_Assembly_Clearinghouse_Ledger.m`).
   * **`phi` / `Phi_5` / `phi_DC` (3-way overload):**
     1. `Phi_5(5)`: Emergency Fiscal Federalism share (`0.25` Local Stand-Alone, `0.80` Hybrid, `1.00` National Grant / Cat-3 Buyout).
     2. `phi`: Regional Tax Retention vs. National Equalization (`0` Piketty/*Valtionosuus* pooling vs. `1` local nest-feathering).
     3. `phi_DC_N`, `phi_DC_S`: North/South datacenter renewable firming & dry-year interruptibility conditionality in `[0, 1]`.
   * **`E1`–`E3` vs. `Exit 1`–`Exit 4` (`E4`) vs. `Tier 1`–`Tier 4` vs. `E`:**
     * Clarify explicitly that **Epistemic Content Stamps** have **3 bands only** (`[E1]` Accounting/Statutory, `[E2]` Calibrated Structural, `[E3]` Scenario Synthesis — there is no `E4`), whereas 4-level schemes are **Epistemic Model Tiers (`Tier 1–4`)** and **Sankey Adverse Lifecycle Exits (`Exit 1–4`)**, and scalar `E` is the Age-20 Youth Capital Grant (`0.065` `SS1` -> `0.080` `SS2`).
   * **`R1`–`R6` vs. `Ring 1`–`Ring 5`:**
     * `R1–R6` are the six Resilience Regimes (`Table 37`), whereas `Ring 1–5` are the `1+3+1` Wellbeing Tomography planes (`Asset`, `Time`, `Nature`, `Innovation`, `Resilience` in `Tables 44–44C`).
   * *Convention Rule for `DATA_DICTIONARY.md`:* Establish clean prose disambiguation tags (e.g., `Sec1–Sec5`, `Slack S1–S5`, `Risk S1–S5`) while always printing the exact underlying MATLAB/YAML identifier in inline code so engineers can grep directly into source files.
2. **Table-Numbering Collision on `Tables 37–38`:**
   * `Document 1F.md` (Executive Summary, Assembly 5, and Example 3) cites `Tables 37–38` for `Compute_Progressive_PAYE_Equivalence_Ledger.m` (progressive IRD `PAYE` Arms 1–3), whereas `Document 1G.md`, `Document 2R.md`, and `GLOSSARY.md` assign `Table 37` to `Table37_Resilience_Slack_And_SDG_Audit` and `Table 38` to `Table38_H1_H7_Impulse_Decomposition`.
   * Inspect actual CSV filenames written by `Compute_Progressive_PAYE_Equivalence_Ledger.m` and in `output/NZ_Dunedin1972/` during Wave `DD1`, document the exact truth in `DATA_DICTIONARY.md`, and fix any misnumbered citation in `Document 1F.md` (keeping `audit_doc_references.py` at `TOTAL ISSUES: 0`).
3. **Missing Ledgers in `GLOSSARY.md` Section 1.1:**
   * Audit every `src/ledgers/*.m` file on disk against `GLOSSARY.md` Section 1.1 (for example, `Compute_Defense_DualUse_And_Sequencing_Ledger.m` and `Compute_Progressive_PAYE_Equivalence_Ledger.m` are currently absent from Section 1.1). Either promote the authoritative full ledger-to-table registry into `DATA_DICTIONARY.md` Section 7 and link `GLOSSARY.md` Section 1 to it, or sync both cleanly with zero drift.
4. **Stale Region-Count & Test-Count Drift:**
   * Update stale `"4-Region + Abroad"` prose in `GLOSSARY.md` Section 1 opening sentence (aligned with the 5-domestic-region + `Abroad` topology and 4-region `Rural` rollup) and stale `(86/86 tests)` / `99/99` references via `python3 scripts/audit_doc_references.py --sync-test-count`.

---

## 3. Target Structure of `DATA_DICTIONARY.md`

### Section 1: Instant Alphabetical Symbol Decoder & Namespace Disambiguator
* Compact, scannable master lookup table covering every prefix and shorthand (`A1–A5`, `B0–B5`, `C01–C90`, `D_base`, `E`, `E1–E3`, `Exit 1–4`, `G_ece`, `H1–H9`, `h1–h7`, `K01–K15`, `ker H`, `L1–L8` lenses, `M_k(S_k)`, `NFA`, `OCL`, `Phi_5`/`phi`/`phi_DC`, `Plans A–C`, `Q_reg`, `R1–R6`, `Ring 1–5`, `ROV`, `S1–S5` [3x], `S_eff`, `SS0–SS2`, `T_k`, `Tier 1–4`, `TT1–TT4`, `UAGC`, `W0–W7`, `Y_SNA`/`Y_AW`, `z_l`/`z_h`/`z_haz`).
* Every row provides: **Symbol**, **Subsystem**, **Plain-English Meaning**, **Exact Code/YAML Field**, and **Deep-Dive Link** (`Document *.md` + `GLOSSARY.md`).

### Section 2: Entity-Relationship (ER) Diagrams & Meaningful Cross-Domain Joins
Use GitHub-native **Mermaid** diagrams (`erDiagram` / `flowchart`, verified clean in GitHub Markdown) paired with concise join-key tables explaining **what keys join**, **what conservation law holds**, and **whether feedback is two-way or read-only (`0-ULP`)**:
1. **ER-1 (Macro System Map):** Three-Layer Config Stack (`DataSpec`, `RolloutSpec`, `ContingencySpec`) -> 5D Spatial OLG Bellman Core -> 5-Sector SOE & 2-Node HVDC -> Resilience & Horizon-2 Opt-In Overlays -> Read-Only Downstream Tomography & HTML5 Explorers.
2. **ER-2 (Spatial & Exergy Join):** `5reg` (`Rural_North`, `Rural_South`, `Small`, `Large`, `Auckland`) + `Abroad` <-> `4reg` (`Rural` rollup via `Aggregate_Rural_Regions.m`) <-> 2-Node (`North`/`South`) HVDC (`Large_North_Energy_Share`, `mu_HVDC`, `phi_DC_N`, `phi_DC_S`) <-> Local Council `Sector 4B` & `5x5` Spatial Slack Water-Filling.
3. **ER-3 (Fiscal, Tax-Base & Horizon-2 Hysteresis Join):** Crown Taxes + `Local_Government_Overlay` (`tau_rates_prop_reg`, `ebar_UAGC_reg`) -> `Wave H2-B` Rates-Cap Carve-Out -> `Wave H2-A` Stock-Aware/Restock-Blind `2.0x` Absorbing `z_haz` (`Parcel_Hazard_Footprint_5`, `Phi_5`) -> `Wave H2-C` Coupled Dixit–Pindyck Firm Exit (`Firm_r`, `1 / D_base`) & `5x6` Gumbel Migration Fixed Point (`Table 43D`).
4. **ER-4 (Resilience Stock-to-Shock & Historical Carryover Join):** `S1–S5` Slack Stocks x `H1–H7` (+ `H8–H9`) Shocks -> Queueing Gates `M_k(S_k)` & Sub-Critical Resolvent `(I_7 - Gamma(S))^-1` -> `Zero-Tier-3` vs. Full Tier-3 -> Sequential Event Carryover `S_pre(e+1) = S_post(e)` & `Dunedin1972 -> GUiNZ2009` Cohort Bridge.
5. **ER-5 (Read-Only `1+3+1` Five-Ring Wellbeing & Policy Mirage Join):** Atomic Commitments (`C01–C90`) + Bundles + `SS0/SS1/SS2` -> 28 Five-Ring Native States (`Asset`, `Time`, `Nature`, `Innovation`, `Resilience`) -> Frozen `[76 x 28]` `P_Loadings` -> 76 Indicators (`30` Tier A, `33` Tier B, `13` Tier C `ker H = NaN` guard) across `NZ_*` and `FI_*` twins.

### Section 3: Canonical Dimension & State-Space Catalog
* Exact primary keys, cardinality, grid values, native units, and invariants for:
  * **Jurisdiction Profiles:** `NZ_Dunedin1972`, `NZ_GUiNZ2009`, `FI_Peruskoulu1967`, `FI_FBC1987`, `TEMPLATE_Profile` (with `Inherits_From` lineage).
  * **5D Bellman State Slice:** `[n_a=61, n_h=7, n_thetac=9, n_z=7] = 26,901` states/age/region x `J=27` (`dt=3`) = `726,327` states/region (`1.0x` baseline vs. `2.0x` absorbing `z_haz` exception).
  * **Production Sectors (`S1–S5`, `4A/4B`)**, **Resilience Slack Stocks (`S1–S5`)**, **Orthogonal Shocks (`H1–H9`)**, **Human Capital Rungs (`h1–h7`)**, **Early Hardship Nodes (`1–3`)**, **Adverse Exits (`Exit 1–4`)**, and **Epistemic Taxonomy (`E1–E3` stamps vs. `Tier 1–4` model tiers)**.

### Section 4: Statutory Regime & Policy-Lane Crosswalk (`SS0` -> `SS1` -> `SS2`, `Plans A–C`)
* One unified matrix answering *"What exactly makes up `SS1` and `SS2`?"*:
  * **Revenue / Tax Rotations:** Unimproved LVT/wealth (`0% -> 1.50%` over 10 yrs, exemptions), Estate/CGT (`25%` over 3 yrs), Corporate tax cut (`20% -> 12%`), Working-age `PAYE` cut (`22.0% -> 18.25%` across progressive IRD Arms 1–3), Local Council `UAGC` retirement, Crown–Local trunk revenue sharing (`0% -> 35% -> 50%` NZ; `28% -> 36% -> 42%` FI).
  * **Spending & Capability Lanes:** Lane 1 (Gates 1–3 Early Potential & *Tuakana* Mentoring), Lane 2 (Housing Cooling, Age-20 Youth Grant `E`, Transitional `T_k` retirement, Age-64 Super), Lane 3 (Joiner Passport & 6 Civic Pillars), Lane 4 (`CERF` Electrification, `phi_DC`, `Sector 4B` Preventive Renewal, `Taiao` Catchments, `C21/C22/C31` R&D & Telemetry Bench), Lane 5 (ACC Actuarial Accounting, Two-Key `Plans A/B/C`, `50/50` Debt/Infra Rule).
  * Every line linked to its exact YAML/code parameter name (`profile.yaml` `Regime_Schedules`, `Apply_Policy_Regime.m`) and Citizens' Assembly owner (`A1–A5`, `K01–K15`).

### Section 5: Atomic Commitment Catalog (`C01`–`C90`) & Named Policy Bundles
* Auto-extracted from `profiles/NZ_Dunedin1972/policies/commitment_catalog.csv` and `policy_bundles.yaml` (plus Finnish twin notes): Commitment ID, Block (`A–E`), Plain Name, Signed Convention-2 Polarity, Target Model Channels, Persistence Archetype, and Explorer Preset Membership.

### Section 6: Declarative YAML & CSV Schema Ownership Index
* File-by-file map of `profiles/<Profile_ID>/*.yaml`, `*.csv`, and `sectors/*.yaml` -> authoritative loader (`src/data/Load_*.m`) -> validation guard -> inheritance rule -> zero-magic-number literal-audit test (`tests/test_*.m`).

### Section 7: Master Ledger -> CSV Table -> Plot -> Monograph Registry
* Exhaustive, script-verified registry mapping every `src/ledgers/*.m` module to its exact exported `Table*.csv` filename(s), `plots/Plot_*.m` consumer(s), `Document *.md` anchor(s), opt-in flag (`Enable_*` default), and `[E1|E2|E3]` / `Tier 1–4` epistemic tag.

---

## 4. Bite-Sized 4-Wave Execution Plan (`DD1`–`DD4`)

### Wave DD1: Read-Only Live Repository Extraction (Zero Guessing)
* Write a standalone read-only extractor `scripts/extract_data_dictionary_inventory.py` (emitted via a single-quoted heredoc) that inspects the live repo and prints a concise digest to `/tmp/dd_inventory.md`:
  1. All `src/ledgers/*.m` modules + their `Table*` / `*.csv` write patterns + `Epistemic_Content` badges.
  2. All `profiles/NZ_Dunedin1972/` and `profiles/FI_FBC1987/` YAML top-level sections, key counts, and `commitment_catalog.csv` / `policy_bundles.yaml` / `citizens_assembly_contracts.csv` rows.
  3. Exact filename/numbering check for `Compute_Progressive_PAYE_Equivalence_Ledger.m` vs. `Table37`/`Table38` citations in `Document 1F.md` and `output/NZ_Dunedin1972/`.
  4. All `plots/Plot_*.m` -> `Fig_*.png` outputs and `tests/test_*.m` count.
* Review `/tmp/dd_inventory.md` before authoring a single line of `DATA_DICTIONARY.md`.

### Wave DD2: Author `DATA_DICTIONARY.md` (Sections 1–4: Symbol Decoder, ER Diagrams, Dimensions, & `SS0/SS1/SS2` Crosswalk)
* Emit Sections 1–4 of `DATA_DICTIONARY.md` cleanly via a single-quoted heredoc.
* Verify every Mermaid ER diagram uses valid GitHub Mermaid syntax (no unescaped special characters inside node labels) and every mathematical expression follows GFM/MathJax rules checked by `scripts/audit_doc_references.py`.

### Wave DD3: Complete `DATA_DICTIONARY.md` (Sections 5–7: `C01–C90` Catalog, Schema Index, & Master Ledger Registry)
* Append Sections 5–7 populated verbatim from Wave `DD1`'s live extraction (zero invented IDs, filenames, or YAML keys).
* Verify `DATA_DICTIONARY.md` resolves the `Tables 37–38` ambiguity cleanly.

### Wave DD4: Triad Cross-Linking, Debt Cleanup, & Pan-Suite Audit (`TOTAL ISSUES: 0`)
* Add cross-links to `DATA_DICTIONARY.md` from `README.md`, `USER_GUIDE.md`, and `GLOSSARY.md`.
* Clean up the concrete debt items in `GLOSSARY.md` (sync missing ledgers or link Section 1 cleanly to `DATA_DICTIONARY.md` Section 7; fix stale `"4-Region + Abroad"` intro text), `USER_GUIDE.md` (fix stale `86/86` comment), and `Document 1F.md` (if `Tables 37–38` citations need aligning to the actual PAYE table identifiers).
* Run the pan-document reference audit from the repo root (adding `--sync-test-count` if needed) and verify `TOTAL ISSUES: 0` plus clean `git status --short` with zero changes inside `tests/output/`:

    python3 scripts/audit_doc_references.py

---

## 5. Non-Negotiable Guardrails for the Fresh Chat

1. **Zero Invented Identifiers:** Never guess YAML keys, CSV filenames, or commitment descriptions from memory—always extract them programmatically in Wave `DD1`.
2. **Shell-Safe Tooling & Fence Discipline:** Emit all `.py` and `.md` files via single-quoted heredocs without nesting triple-backtick fences inside an outer triple-backtick shell block. Never wrap multi-line code in `python3 -c '...'` and never put exclamation marks inside double-quoted shell strings.
3. **Protect `tests/output/`:** Never delete or alter anything in `tests/output/` (the repository golden master).
4. **Decoupled Scope:** Do **not** mix Fiduciary Governance policy-mandate synthesis or MATLAB solver/YAML refactors into this branch; log any deeper code/parameter discrepancies discovered during extraction into a short punch-list appendix so they can be handled separately.
5. **Audit Gate:** Finish with `python3 scripts/audit_doc_references.py` reporting `TOTAL ISSUES: 0`.

---

## 6. Kickoff Prompt for the Fresh `DATA_DICTIONARY` Chat

Paste the following into a new chat to start Wave `DD1` immediately:

> Please load `user:multi-wave-refactoring-workflow` and read `docs/handoffs/archive/HANDOFF_DATA_DICTIONARY_AND_ER_ATLAS.md`. We are executing **Wave DD1** on an independent documentation branch to build `DATA_DICTIONARY.md` (Dimensional Atlas, ER Diagrams, Symbol Disambiguator, `SS0/SS1/SS2` & `C01–C90` Crosswalk, and Master Ledger/Schema Registry) cleanly decoupled from the Fiduciary Governance workstream. Let's start by emitting a read-only Python inventory script (`scripts/extract_data_dictionary_inventory.py`) to inspect the live `profiles/`, `src/data/`, `src/ledgers/`, `plots/`, `output/NZ_Dunedin1972/`, and `Document 1F.md` `Tables 37–38` citations so every entry in `DATA_DICTIONARY.md` is grounded 100% in repository truth.
