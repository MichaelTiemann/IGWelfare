# Handoff: Policy-Circle Geometry Reconciliation & Reverse-Order PR Unstack

- **Date:** 2026-12-28
- **Active Branch Stack:** `main` <- `doc1-edits` (`da2340e`) <- `doc3-edits` (`85d8f80`) <- `doc4-edits` (`14e3ed3`, HEAD)
- **Status Entering Next Chat:**
  - Narrative metric-hygiene, horizon-discipline, and dual-tier provenance (`profiles/` + `output/`) passes are complete and green across `README.md`, `GLOSSARY.md`, `MONIAC_TO_TOMOGRAPHY.md`, `Document 1A-1I`, `Document 3.md`, `Document 4.md`, and `Document 5.md`.
  - Verification gates green at `14e3ed3`: `audit_doc_references.py` (0 issues), `validate_data_dictionary.py` (0 schema violations), Octave `--tier docs` (2/2), `test_cr4_monograph_parity`, and `test_e4_epistemic_stamp_and_charter`.
- **Objective of Next Chat:** Reconcile nested **policy-circle boundaries** (`announced`, `unannounced`, `C31`, `C32`, `C51` under `Enable_NDC = false/true`, `C33`, `full16`, `coalition_2026`, `coalition_2026 + C33`) strictly in **reverse order** (`Doc 2E -> Doc 4 -> Doc 3 -> Doc 1* -> Optional Explorer tooltip sync -> Unstack & Final PR into main`).

---

## 1. Locked Dual-State Policy-Circle Truth Table (`NZ_Dunedin1972`, `2023-2065`)

Computed live via `Eval_Policy_Surrogate_Surface(expr, struct('Profile_Tag','Dunedin_22','Include_OptionB_ViewC',true,'Skip_Actuarial',true,'Enable_NDC',flag))`. All monetary figures in `BNZD` (`PV25` at `2.5%` real).

| Policy Circle | Exact Catalog Codes | `n` | `Claim4` | `L1 Cash` (`NDC=0`) | `Silo L3` (`NDC=0`) | `GE Wedge` (`NDC=0`) | `L4 PV25` (`NDC=0`) | `L4 PV25` (`NDC=1`) | `dL4_NDC` | `View C PV25` (`NDC=0`) | `View C PV25` (`NDC=1`) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`announced`** | `C01..C11` | `11` | `29.30` | `-15.37` | `-145.57` | `-39.16` | **`-184.73`** | `-184.73` | `0.00` | **`-149.88`** | `-149.88` |
| **`unannounced`** *(Explorer)* | `C21..C29` | `9` | `6.32` | `+3.79` | `-101.21` | `-26.61` | **`-127.83`** | `-127.83` | `0.00` | **`-101.51`** | `-101.51` |
| **`C31` alone** *(NIWA)* | `-C31` | `1` | `0.42` | `+0.25` | `-13.71` | `0.00` | **`-13.71`** | `-13.71` | `0.00` | `-12.11` | `-12.11` |
| **`C32` alone** *(Cycleways)* | `-C32` | `1` | `0.48` | `+0.30` | `-9.14` | `0.00` | **`-9.14`** | `-9.14` | `0.00` | `-8.42` | `-8.42` |
| **`C51` alone** *(Paris NDC)* | `-C51` | `1` | `0.50` | `+0.22` | `-0.47` | `0.00` | `-0.47` | **`-23.13`** | **`-22.66`** | `-0.38` | **`-22.18`** |
| **`C33` alone** *(3% Defence)* | `-C33` | `1` | `8.00` | `-8.19` | `-71.65` | `0.00` | **`-71.65`** | `-71.65` | `0.00` | **`-78.54`** | `-78.54` |
| **Outer Triad** | `C31, C51, C33` | `3` | `8.92` | `-7.89` | `-85.83` | `-5.12` | `-90.95` | **`-116.91`** | `-25.96` | `-95.46` | **`-120.52`** |
| **`Doc 4` Panel B** | `C21..C29, C31, C32, C51` | `12` | `7.72` | `+4.46` | `-124.53` | `-36.59` | **`-161.13`** | **`-188.03`** | `-26.90` | **`-139.85`** | `-165.37` |
| **Surrogate `full16`** | `C01..11, C21..25, C27..29, C51` | `20` | — | — | — | — | `-310.05` | `-341.52` | `-31.47` | `-254.92` | `-284.62` |
| **`coalition_2026`** *(Default)* | `C01..11, C21..29, C31, C32, C51` | `23` | `37.02` | `-11.42` | `-270.11` | `-98.54` | **`-368.64`** | **`-400.14`** | **`-31.50`** | **`-306.93`** | **`-336.60`** |
| **`coalition_2026 + C33`** | Above `+ C33` | `24` | `45.02` | `-19.85` | `-341.75` | `-118.44` | **`-460.20`** | **`-493.34`** | **`-33.15`** | **`-403.57`** | **`-435.09`** |

### Key Structural Identities to Preserve Everywhere
1. **`C31` vs. `C33`:** In `commitment_catalog.csv` and `Eval_Policy_Surrogate_Surface.m`, `C31` = NIWA Restructuring & Telemetry Cuts (`-NZD 13.71B` L4), while `C33` = Unfunded `3.0%` GDP Defence Posture (`-NZD 71.65B` siloed; `-NZD 91.56B` L4 / `-NZD 93.20B` at `NDC=1` incremental swing atop `coalition_2026`, including `~NZD 20B` cross-gate additionality).
2. **`Enable_NDC` Separability (`C51`):** `Enable_NDC` defaults to `false` (strict pure-economic isolation; `C51` alone = `-NZD 0.47B`). Switching `Enable_NDC = true` activates `ndc_pay` and `ndc_def`, swinging `C51` alone by `-NZD 22.66B` (`-23.13B` total) and `coalition_2026` by **`-NZD 31.50B`** (`-368.64B -> -400.14B`, including `-8.84B` cross-gate additionality).
3. **Why Interior Areas Differed by `> NZD 100B`:** Neither `announced` (`C01..C11`) nor `unannounced` (`C21..C29`) contains `C31`, `C32`, `C51`, or `C33`. Meanwhile `coalition_2026` (`n=23`) includes `C31, C32, C51` (default `Enable_NDC = false`) and excludes `C33`. Adding the outer triad (`C31 + C51 [NDC=1] + C33`) adds `-NZD 116.91B` standalone and pushes `Ann+Unann (n=20, -331.19B)` out to `-NZD 493.34B` (`n=24, NDC=1`).

---

## 2. Reverse-Order Reconciliation Checklist (`Doc 2E -> Doc 4 -> Doc 3 -> Doc 1* -> PR`)

### Wave R1: `Document 2E.md` (Technical Ground Truth First)
- Fix `C31` -> `C33` for `3.0%` GDP Defence in `§8.1-§8.2` (`L019`, `L065`, `L067-L068`) and add `C31` (NIWA) & `C32` (cycleways) to Block B catalog enumeration so `Doc 2E` matches `commitment_catalog.csv` and `Doc 2T`.
- Add the **Canonical Nested Policy-Circle Table** (from Section 1 above) right next to `L080-L087`, explicitly distinguishing:
  - Legacy pre-expansion 16-bill snapshot (`Plot_LTFM_Coalition_Shock_Mirage.m`, `-NZD 294.67B`) vs. current `Eval_Policy_Surrogate_Surface` `full16` (`n=20`, `-310.05B` / `-341.52B`), `coalition_2026` (`n=23`, `-368.64B` / `-400.14B`), and `coalition_2026 + C33` (`n=24`, `-460.20B` / `-493.34B`).
  - Explain `Enable_NDC = false` vs. `Enable_NDC = true` cleanly.
- Tag `L024` (`1.60x-2.16x` regional food-hub multiplier) as an out-of-sample US CEFS benchmark `[Ref 56]`.
- Keep all parity locks intact (`test_ns5_monograph_parity`, `test_sdg_doc2c_parity`, `test_spec_doc_parity`, `test_doc2t_four_ring_parity`).

### Wave R2: `Document 4.md` (Practice Guide Alignment)
- Clarify the exact boundary difference between **Figure 4.1 Panel B** (`Unannounced + Environment/Science n=12`: `C21-C29, C31, C32, C51` -> `-NZD 139.85B` View C at `Enable_NDC = false`) and **§7 Step 2 (`L210`)** (`Explorer unannounced preset n=9`: `C21-C29` -> `-NZD 101.51B` View C) so the same label never refers to two different circles.
- Add a one-line `Enable_NDC` and `+C33` boundary note in `L093` (`coalition_2026`, `n=23`, `Enable_NDC = false` default, excluding `C33` defence; cite `Doc 2E §8.2` for the `Enable_NDC = true` and `+C33` outer rings).
- Verify `test_e4_epistemic_stamp_and_charter` and zero-tab hygiene.

### Wave R3: `Document 3.md` (Coalition Bridge Alignment)
- Fix `C31` -> `C33` for `3.0%` GDP Defence on `L160` and `Appendix Table A.4 L361` (and update `L127` block summary `C21-C32, C34` + bordered `C33`).
- Reconcile `§2.4` (`L133`, `L142-L152`) and `Table A.4` against `Doc 2E`'s nested policy-circle table (explicitly labeling legacy `full16` `-294.67B` vs. current `coalition_2026` `-368.64B` [`NDC=0`] / `-400.14B` [`NDC=1`] and `+C33` `-460.20B` / `-493.34B`, and retiring the unverified `-357.94B` prose note if superseded by live `-368.64B` / `-400.14B`).

### Wave R4: `Document 1A.md` - `Document 1I.md` & `GLOSSARY.md` (Executive Front Door Check)
- Audit any Policy Mirage / coalition-hole dollar totals across `Document 1A-1I` (especially `Doc 1A`, `Doc 1B`, `Doc 1C`, `Doc 1G`) against the locked Truth Table so every headline number names its exact circle (`announced`, `unannounced`, `coalition_2026`, `Enable_NDC` state, and whether `C33` defence is inside or outside the circle).
- Optional UI polish check: inspect `docs/igwelfare_policy_mirage_explorer.html` (`L0588`, `L0627`, `L0810`, `L4896`) and `Plot_LTFM_Coalition_Shock_Mirage.m` to confirm no stale `C31`-for-defence labels or `C21-31` block badges remain.

### Wave R5: Branch Unstacking & Final PR Prep
- Review branch topology (`doc1-edits` <- `doc3-edits` <- `doc4-edits`) and decide whether to:
  1. Open a single consolidated PR from `doc4-edits` (or rename/squash-by-topic onto a clean PR branch) into `main`, OR
  2. Cherry-pick/unstack cleanly into sequential PRs (`PR 1: Octave perf + Doc 1 hygiene`, `PR 2: Policy-circle reconciliation + Doc 2E/3/4/GLOSSARY`).
- Final pre-PR gates:
  - `python3 scripts/audit_doc_references.py` (`TOTAL ISSUES: 0`)
  - `python3 scripts/validate_data_dictionary.py` (`STATUS: PASS`)
  - `python3 scripts/run_tests_parallel.py --runtime octave --tier pr` (or `--tier full` on Ryzen/Windows MATLAB)
  - Verify `tests/output/` golden-master fixtures are untouched (`git status tests/output`).

---

## 3. Suggested Opening Prompt for Next Chat

"Read `docs/handoffs/HANDOFF_POLICY_CIRCLES_AND_PR_UNSTACK.md` and begin **Wave R1 (`Document 2E.md`)** of our reverse-order policy-circle reconciliation (`Doc 2E -> Doc 4 -> Doc 3 -> Doc 1* -> PR unstack`). First inspect `Document 2E.md` lines `15-95` and `Plot_LTFM_Coalition_Shock_Mirage.m` (if present) so we can fix `C31 -> C33` and embed the verified `Enable_NDC = false/true` Policy-Circle Truth Table cleanly."
