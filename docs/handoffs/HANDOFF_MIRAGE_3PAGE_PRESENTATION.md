# Handoff: 3-Page Presentation Layout for Policy Mirage Explorer

**Branch:** `policies-2008-2017-2023` (pre-merge polish commit on open PR)
**Target Artifact:** `docs/igwelfare_policy_mirage_explorer.html` (built from `web/views/mirage/template.html` + `web/views/mirage/mirage_ui.js` via `scripts/sync_html_explorers.py`)

## 1. Objective

Restructure the Policy Mirage Explorer from its current 2-page tab presentation into a **3-page presentation** inside the single `docs/igwelfare_policy_mirage_explorer.html` artifact (preserving Layer 1 `mirage_builder.py` and Layer 2 `web/core/mirage_core.js` unchanged, including all math fixes and View C 6-year run-ups):

1. **Page 1 — Contemporary Policy Explorer (`Cxx` + `SS1`/`SS2`):**
   - Renders the focused pre-PR explorer experience with only `Cxx` commitments (`c.codeNum < 100`, `C01..C78`) in the left sidebar (`Shock / Off / Reform` controls) plus the standard contemporary preset buttons (`Coalition 2026`, `Road Not Taken`, `SS1`, `SS2`, etc.).
   - Hides the `Historical Era & 3-Step Counterfactuals` card (era buttons, `Match Era Profile`, `Match Era LTFM`, shock vintage sub-toggles, and startup/wind-down/FTE whipsaw transition banner).
   - Evaluates against canonical `LTFM_2025` (`IGW_ENGINE.setActiveLtfmVintage("LTFM_2025")`), while retaining all Wave 3D math fixes and View C 6-year historical debt + split Pre-Onset OBEGAL (`% GDP`) run-ups (`2017-2023` into `2023-2065`).
2. **Page 2 — Historical Era & Whipsaw Explorer (`2008-2026`):**
   - Renders the `Historical Era & 3-Step Counterfactuals` card (`Tri-State (2023 Base)`, `Key (08-12)`, `English (13-17)`, `Ardern (17-23)`, `Ardern Keep-2017 (CF)`, `Luxon Coalition (23-26)`, `Match Era Profile`, `Match Era LTFM`, `Max Durable Edge`, `Min Adverse Edge`, `Max Edge + SS1`, and transition churn telemetry).
   - Renders the full 52-row accumulated catalog (`Cxx`, `Kxx`, `Exx`, `Axx`) in the sidebar with 3-position polarity-centered provenance steppers.
   - Shares the same single KPI strip and Views A-F canvas workspace DOM as Page 1 (no duplicated canvas/KPI DOM IDs).
3. **Page 3 — Policy Algebra Lessons:**
   - Moves the existing Page 2 Set-Algebraic / Policy Algebra lessons container to Page 3, updating top-bar tab labels and any internal "Page 2" / "Return to Explorer" links accordingly.

## 2. State Isolation Contract Between Page 1 and Page 2

To prevent historical rows (`codeNum >= 100`) or historical LTFM vintages (`LTFM_2006..LTFM_2021`) from leaking onto Page 1 when a user switches tabs:

- Maintain per-page state snapshots for Page 1 and Page 2:
  - `pageSnapshots.contemporary`: `{ itemState (zeroed for codeNum >= 100), activeProfile, activeLens, activeAuditIdx, activeHarvYrs, activePersistMode, activeView }` with `LTFM_2025` locked.
  - `pageSnapshots.historical`: `{ itemState (52-row), activeEraId, matchEraProfile, matchEraLtfm, activeLtfmVintageId, activeProfile, activeLens, activeAuditIdx, activeHarvYrs, activePersistMode, activeView }` (defaulting on first visit to `era_key_2008_2012` or `Tri-State (2023 Base)` as currently configured—verify current default in `mirage_ui.js`).
- On page switch (`1 <-> 2`), save the outgoing page's snapshot, restore the incoming page's snapshot, call `buildSidebar()` (filtered by `activePage === 1 ? (c => c.codeNum < 100) : (() => true)`), toggle visibility of the Historical Era card and shared workspace vs. Page 3 lessons container, and trigger `renderAll()`.
- If `parsePolicyExpression(...)` is invoked from the expression input box while on Page 1 with an explicit historical era token (e.g., `era_key_2008_2012` or `k01`/`e04`/`a01`), either auto-switch to Page 2 or guard cleanly so non-visible rows are not silently active on Page 1 (auto-switching to Page 2 on explicit historical tokens is preferred).

## 3. Two-Turn Execution Plan for Fresh Chat

### Turn 1 (Read-Only Inspection)
Inspect:
1. `web/views/mirage/template.html` (existing 2-page top tab bar, Historical Era card wrapper IDs, workspace wrapper IDs, and Algebra Lessons container IDs).
2. `web/views/mirage/mirage_ui.js` around page-tab event listeners, `buildSidebar()`, `syncSidebarVisuals()`, and initial bootstrap state.
3. `tests/test_explorers_ux_s4.py` and `tests/test_explorers_mirage_s3b.py` (check any assertions on page tabs, `<details>` tags, or Layer-1/Layer-2 freeze hashes).

### Turn 2 (Implementation & Full Verification)
1. Update `web/views/mirage/template.html` and `web/views/mirage/mirage_ui.js` (keep Layer 1 `mirage_builder.py` and Layer 2 `web/core/mirage_core.js` untouched so `test_layer1_and_layer2_frozen_and_pure` stays green, or check whether freeze hashes only lock Layer 1/2).
2. Rebuild HTML via `python scripts/sync_html_explorers.py`.
3. Add a unit test assertion verifying 3-page tab presence and `node --check` validity in `tests/test_explorers_mirage_s3b.py`.
4. Run full verification:
   - `python -m unittest discover -s tests -p "test_explorers_*.py" -v`
   - `octave --no-gui --quiet --eval "setup_igw_paths; test_wave2_historical_era_commitments; test_wave3a_era_transitions_and_stepper; test_wave3b_era_mirage_explorer;"`
   - `python scripts/audit_doc_references.py`
