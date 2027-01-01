# Handoff — Wave 3D: Dynamic Switching-Cost Telemetry, Key/English Split & Vintage LTFMs (2006–2025)

## Branch & Verified Baseline
- **Branch:** `policies-2008-2017-2023` in `/mnt/c/GitHub/IGWelfare`
- **Python on WSL:** `/home/mdtiemann/miniforge3/bin/python`
- **Completed through Wave 3D-1:**
  - Waves 1–3 (`Evaluate_Historical_Era_Transitions.m`, 52-commitment catalog, HTML5 explorer integration) passing `126/126` in `run_all_tests()` and `17/17` in Python `test_explorers_*.py`.
  - Zero-reflow CSS grid/ellipsis lock and polarity-centered `[Shock | Off | +Reform]` row pills with `Prior / Enacted / Next` provenance pips (`getRowPolarityOptions`) and strict single-row click locality.

## Remaining Sub-Waves for New Chat

### Sub-Wave 3D-1b (Switching-Cost CSV Completeness & Live Transition Telemetry Fix)
1. Audit and populate `profiles/NZ_Dunedin1972/policies/commitment_switching_costs.csv` across all material historical `E01..E05`, `K01..K05` (including `K02_roads_of_national_significance` contract/corridor re-pivoting), and `A01..A06` commitments.
2. Make `#eraSwitchingTelemetryStrip` in `mirage_core.js` / `mirage_ui.js` fully dynamic:
   - **Line 1 (Active Era Transition):** Evaluate `u_prior -> u_active` (with live delta vs. `u_prior -> u_enacted`) so changing `K02` or `E03` away from an era's enacted repeal/semi-repeal immediately updates Wind-Down / Break Fees, Startup Sunk Cost, Displaced FTEs, and Churn Ratchet.
   - **Line 2 (Live Multi-Era Path Through Active Selection):** Substitute `u_active` at the active era slot inside the cumulative chain (`Pre-2008 -> ... -> Active Era Selection -> SS1`) so both era switches and single-policy toggles update live whipsaw excess vs. the durable path.

### Sub-Wave 3D-2 (Split Key vs. English Eras + 4 Core Vintage Treasury LTFMs)
1. Split `era_key_english_2008_2017` into two distinct chronological eras in `policy_bundles.yaml` (updating `Era_Preset_Order`, `Evaluate_Historical_Era_Transitions.m`, `mirage_builder.py`, and tests):
   - `era_key_2008_2012` (Fifth National Term 1 / early Term 2): anchored to **2006 LTFM** baseline (`E01`, `K01`, `K02`, `K04`, `K05`).
   - `era_english_2013_2017` (Post-quake consolidation & Social Investment era): anchored to **2013 LTFM** baseline + `NZ_GUiNZ2009` (`E02`, `K03`, `E03`, `E04`, `E05` + pre-2013 carryover).
   - `era_ardern_2017_2023` (+ `era_ardern_keep2017_counterfactual`): anchored to **2016 LTFM** baseline + `NZ_Ardern2017`.
   - `era_luxon_coalition_2023_2026`: anchored to **2025 LTFM** (*He Tirohanga Mokopuna 2025*) baseline + `NZ_Dunedin1972`.
2. Declarative vintage LTFM spec (`profiles/NZ_Dunedin1972/policies/ltfm_vintages.yaml`) defining initial net debt (`Debt_B0`), tax share (`Tax_B0`), real GDP scale (`GDP_B0`), bond-yield / growth trajectory, and `Baked_Carryover_Commitments` (preventing double-counting of pre-vintage enacted policies while preserving counterfactual repeal losses when toggled `Off`).
3. Add `Match Era LTFM` vs. `Lock 2025 LTFM` toggle alongside `Match Era Profile`.

### Sub-Wave 3D-3 (Optional Mid-Era Macro-Shock LTFM Selectors: 2009 GFC/Quakes & 2021 COVID)
1. Add the two mid-era Treasury shock LTFM vintages to `ltfm_vintages.yaml` and the Era bar:
   - **`LTFM_2009` (GFC + Canterbury Quake Shock)** on the Key era (`2006 Pre-Shock` <-> `2009 Post-GFC Shock`).
   - **`LTFM_2021` (COVID-19 Shock, paired with `A06`)** on the Ardern era (`2016 Pre-COVID` <-> `2021 Post-COVID Shock`).
2. Verify all unit tests, zero-magic-literal audits, and `audit_doc_references.py --sync-test-count`.
