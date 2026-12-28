# Handoff 1: Explorer-Sync Modularization, Presentation Simplification & Data Dictionary

**Starting State:** Post-`sweden-twin3-scaffold` merge (107 passing tests across MATLAB R2025+ & GNU Octave; 4 canonical profiles: `NZ_Dunedin1972`, `NZ_GUiNZ2009`, `FI_FBC1987`, `SE_SCB1987`; zero `bsxfun`; zero unapproved numeric literals; `TOTAL ISSUES: 0` in `scripts/audit_doc_references.py`).

**Core Problem:** `scripts/sync_html_explorers.py` has grown to ~7,930 lines of stateful regex patching (`re.sub`) directly against three large standalone HTML files in `docs/` (`igwelfare_sankey_explorer.html`, `igwelfare_policy_mirage_explorer.html`, `igwelfare_clearinghouse_explorer.html`). Data assembly, JavaScript calculation logic, and UX markup are interleaved, making UI simplification fragile and adding future country twins tedious.

---

## Fresh Chat 1 Objective: Simplify Explorer-Sync & Separate Stable JS Core from UX

1. **Zero-Bundler 3-Layer Split (No Node/npm Required):**
   - **Layer 1 (`scripts/explorers/`):** Split data extraction out of `sync_html_explorers.py` into small, testable Python modules (`profiles_loader.py`, `sankey_builder.py`, `mirage_builder.py`, `clearinghouse_builder.py`) that read `output/` CSVs + `profiles/` YAMLs and emit validated JSON.
   - **Layer 2 (`web/core/*.js`):** Extract all mathematical/accounting JS engines (Sankey matrix algebra, Policy Mirage trajectory & SDG dual-ledger evaluation, Rates-Cap camouflage & View F SFC math, Clearinghouse shock/outturn math) into pure, DOM-free vanilla JS modules. Zero `document.*` calls, zero HTML string templates.
   - **Layer 3 (`web/views/*`):** Extract HTML templates, CSS stylesheets, and thin UI controller JS (DOM bindings, canvas/SVG rendering, tooltips, guided drawers) per explorer.
   - **Deterministic Linker (`scripts/build_explorers.py`):** Replace regex patching with clean `{{INJECT_*}}` assembly that outputs the exact same zero-dependency offline `docs/igwelfare_*.html` artifacts.

2. **Incremental, Lossless Migration Rules:**
   - Snapshot current embedded JSON payloads and key computed JS outputs before refactoring so every extracted explorer passes a strict parity diff (zero silent regression on `verify_zero_stale_anchors`, `test_se3_sweden_explorers_and_charter`, or existing View A–F / SDG / Kaupapa hooks).
   - Migrate in waves: Wave S1 (modularize Python data builders + JSON parity test) -> Wave S2 (extract `web/core/*.js` + `web/views/` for one explorer first as a pilot) -> Wave S3 (remaining two explorers + retire legacy regex blocks) -> Wave S4 (presentation pruning: cleaner entry navigation and reduced visual clutter in UX layer without touching `web/core/`).
   - Keep `tests/output/` golden-master fixtures strictly untouched.

---

## Fresh Chat 2 Objective: Organize the Canonical Data Dictionary

Build a single authoritative, machine-checked **Data Dictionary** bridging the MATLAB/Octave model, profile YAMLs, exported CSV ledgers, and Layer 1 explorer JSON payloads:

1. **Declarative Schema Registry (`schemas/data_dictionary.yaml` + generated `docs/DATA_DICTIONARY.md`):**
   - **Profile Layer (`profiles/<Profile_ID>/`):** Every YAML file, field name, unit, scaling basis (`Currency_Base_Scale`, `GDP_Base_Billions`), `5reg <-> 4reg` topology contract, and inheritance rule (`Parent_Profile`).
   - **Ledger CSV Layer (`output/<Profile_ID>/Table*.csv`):** Canonical registry of Tables 1–49 (filename pattern, producer `.m` file, primary keys, column units, epistemic tier `[E1]`–`[E4]`, and which explorers/documents consume it).
   - **Explorer JSON Payload Contract (`html_explorer_payload.json` & embedded `<script type="application/json">` blocks):** Exact key names, types, array shapes, and allowed profile/currency enums (`NZD`, `EUR`, `SEK`, future twins).
2. **Automated Schema Validator (`scripts/validate_data_dictionary.py`):**
   - Runs in <2 seconds in Python to confirm all 4 canonical profiles (`NZ_Dunedin1972`, `NZ_GUiNZ2009`, `FI_FBC1987`, `SE_SCB1987`) and Layer 1 explorer payloads conform to `schemas/data_dictionary.yaml`, catching missing keys before HTML assembly or MATLAB runs.
3. **Zero-Drift Rule:** Auto-generate human-readable `docs/DATA_DICTIONARY.md` from `schemas/data_dictionary.yaml` and register any cross-references cleanly with `scripts/audit_doc_references.py`.

---

## First Action in Chat 1

Run `python3 ~/igw_handoffs/probe_explorer_sync_inventory.py` from the repo root and attach `~/igw_handoffs/explorer_sync_inventory.txt` alongside this handoff file.

---

## Companion Tooling Ready in `~/igw_handoffs/`

- `~/igw_handoffs/run_tests_parallel.py`: LPT multi-worker parallel test runner for GNU Octave and MATLAB (single-thread BLAS/Accelerate pinning per worker, per-worker `TMPDIR` scratch isolation, empirical timing cache under `~/.cache/igwelfare/`, and `tests/output/` golden-master integrity check). Promoted into `scripts/run_tests_parallel.py` and documented in `USER_GUIDE.md`.
---

## Addendum (Chat 2 Data Dictionary): Sovereign Capability & Translation Chain

During the Data Dictionary audit (`schemas/data_dictionary.yaml`), inventory `Innovation_Ledger_Baseline` and Seam 5a (`DualUse_Procurement_Survival_Weight` / unfunded bench vs. parity) across all four canonical profiles (`NZ_Dunedin1972`, `NZ_GUiNZ2009`, `FI_FBC1987`, `SE_SCB1987`) to assess broadening and renaming the defense/dual-use seam into a unified **Sovereign Capability & Translation Chain**:

1. **Three-Stage Series Pipeline (Harmonized OECD Frascati Observables):**
   - **Stage 1 — TRL 1–4 (University & Blue-Sky Discovery):** Higher-education R&D capacity (`HERD` % GDP and tertiary research-intensity anchors).
   - **Stage 2 — TRL 5–8 (Dedicated Translation Infrastructure):** Mission-funded translation labs and applied research institutes bridging the Valley of Death (e.g., biomedical translation labs, Finland's VTT, Sweden's RISE and SciLifeLab — anchored to mission-funded `GOVERD` / RTO intensity).
   - **Stage 3 — TRL 8–9 (Sovereign Anchor Procurement & Scaling):** Demanding domestic anchor customer demand (dual-use defense, clean-exergy engineering, biosecurity, health-tech) paired with domestic scaling capital (`BERD` scaling ratios / domestic procurement share), decomposing the current single bench switch (`0.379` vs. `1.000`).
2. **Strict Architectural Guardrails (Zero Bellman Mutation):**
   - **Do NOT add universities or R&D as a new state variable in the 5D Bellman core.** Preserve the zero-degree-of-freedom `19/19` 0-ULP deep-parameter lock across NZ, Finland, and Sweden.
   - Keep any future decomposition strictly in declarative profile YAML (`Innovation_Ledger_Baseline` / Seam 5a overlay with explicit `source_anchor`s and zero magic numbers), defaulting to read-only downstream tomography (`Enable_*_Feedback = false`) unless explicitly promoted under the Four-Gate admission rule.
3. **Chat 2 Concrete Deliverable:**
   - Map every existing `Innovation_Ledger_Baseline` and Seam 5a field in `schemas/data_dictionary.yaml`, identify which OECD Frascati (`HERD` / `GOVERD` / `BERD`) anchors are already present versus missing across the NZ/FI/SE twins, and flag naming alignment opportunities before any `.m` code is written.
---

## Addendum (Chat 2 Data Dictionary): NDC Runtime Default & Literal Hygiene

When registering `sectors/exergy_and_ndc.yaml` in `schemas/data_dictionary.yaml`:
- Clarify the naming distinction between `Paris_NDC_And_Trade.Enable_NDC_Module: true` (profile capability/data-presence flag in YAML) and the MATLAB solver default `Enable_NDC = false` across `src/` so reviewers see immediately that core baseline solves remain 100% climate-agnostic unless `Enable_NDC = true` is explicitly passed.
- Log the inline `1.012 .^ t_col` international NDC price escalator in `src/models/Compute_5Sector_Exergy_Equilibrium.m:336` as a minor hardcoded literal candidate for future YAML migration.
---

## Addendum (Chat 2 Data Dictionary): Foreign-RE & Spatial Export Empirical Anchors

When auditing `sectors/exergy_and_ndc.yaml` across `NZ`, `FI`, and `SE` in `schemas/data_dictionary.yaml`:
- Flag the five Thirlwall/foreign-RE parameters still marked `# illustrative` / `# estimate` (`Thirlwall_pi_nonenergy`, `S2_Reg_Export_Weights_4`, `Foreign_RE_Reg_Weights_4`, `Foreign_Land_Ownership_Share`, `Foreign_Mortgage_Q_Elasticity`) with explicit verification status (`verify vs Stats NZ SNA / LINZ / RBNZ` for NZ; `Statistics Finland / Vero / BoF` for FI; `SCB / Riksbank` for SE).
- Log the two remaining inline weights in `src/ledgers/Compute_Thirlwall_Mirror_Overlay.m:93-94` (`0.50` land/estate share of `L04` and `0.25` housing budget share) so the L47 `(zero literals)` comment can be made strictly true in a future YAML cleanup.
