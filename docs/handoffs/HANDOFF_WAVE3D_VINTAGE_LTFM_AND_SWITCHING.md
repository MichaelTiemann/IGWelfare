# Handoff — Wave 3D: Dynamic Switching-Cost Telemetry, Key/English Split & Vintage LTFMs (2006–2025)

## Status: COMPLETED & VERIFIED (`126/126` MATLAB/Octave + `17/17` Python Explorer Tests)
- **Branch:** `policies-2008-2017-2023` in `/mnt/c/GitHub/IGWelfare`
- **Python on WSL:** `/home/mdtiemann/miniforge3/bin/python`

## Delivered Sub-Waves

### Sub-Wave 3D-1b (Switching-Cost CSV Completeness & Live Transition Telemetry) — DONE
1. Completed 39-row `profiles/NZ_Dunedin1972/policies/commitment_switching_costs.csv` across all historical-era `E01..E05`, `K01..K05` (including `K02_roads_of_national_significance` corridor/contract re-pivoting), `A01..A06`, and flipping `C01..C51` commitments (`C01`, `C05..C09`, `C25`, `C28`, `C29`, `C51`).
2. Added pure Layer-2 `evaluateLiveEraSwitchingTelemetry(activeEraId, uActive)` in `web/core/mirage_core.js` and live two-line rendering in `web/views/mirage/mirage_ui.js`:
   - **Line 1 (Active Era Transition):** Evaluates `u_prior -> u_active` with live signed deltas vs. `u_prior -> u_enacted` across Startup Sunk, Wind-Down / Break Fees, Displaced FTEs, and Churn Ratchet.
   - **Line 2 (Live Multi-Era Path Through Active Selection):** Substitutes `u_active` at the active era slot inside `Pre-2008 -> ... -> Active Era Selection -> SS1`, updating live Whipsaw Excess and Avoidable Sunk / FTE / Ratchet vs. the durable path.

### Sub-Wave 3D-2 (Split Key vs. English Eras + Core Vintage Treasury LTFMs) — DONE
1. Split Fifth National into two chronological eras (`52 x 5` `Era_Matrix` in `policy_bundles.yaml`, preserving backward alias resolution for `KeyEnglish_2008_2017` -> `era_english_2013_2017`):
   - `era_key_2008_2012` (`Key_2008_2012`): `E01, K01, K02, K04, K05` anchored to `NZ_GUiNZ2009` + **`LTFM_2006`**.
   - `era_english_2013_2017` (`English_2013_2017`): adds `E02, E03, E04, E05, K03` + pre-2013 carryover anchored to `NZ_GUiNZ2009` + **`LTFM_2013`**.
   - `era_ardern_2017_2023` & `era_ardern_keep2017_counterfactual`: anchored to `NZ_Ardern2017` + **`LTFM_2016`**.
   - `era_luxon_coalition_2023_2026`: anchored to `NZ_Dunedin1972` + **`LTFM_2025`** (*He Tirohanga Mokopuna 2025*).
2. Created declarative `profiles/NZ_Dunedin1972/policies/ltfm_vintages.yaml` + `src/data/Load_LTFM_Vintages.m` with `Baked_Carryover_Commitments` (`u_eff = u - u_baked` prevents pre-vintage double-counting while preserving counterfactual repeal losses when toggled `Off`).
3. Added `#chkEraMatchLtfm` (`Match Era LTFM` vs. `Lock 2025 LTFM`) alongside `Match Era Profile` in the Policy Mirage Era Explorer bar.

### Sub-Wave 3D-3 (Mid-Era Macro-Shock LTFM Selectors: 2009 GFC/Quakes & 2021 COVID) — DONE
1. Added **`LTFM_2009`** (`2006 Pre-Shock` <-> `2009 Post-GFC Shock` on Key) and **`LTFM_2021`** (`2016 Pre-COVID` <-> `2021 Post-COVID Shock` paired with `A06_covid_wage_subsidy_flp_impulse` on Ardern / Keep-2017) to `ltfm_vintages.yaml`, `Evaluate_Historical_Era_Transitions.m` (`Opts.Use_Mid_Era_Shock_LTFM`), and `#eraMidShockToggleWrap` in the HTML5 explorer.
2. Verified zero-magic-literal audits, `126/126` MATLAB/Octave tests, `17/17` Python/Node explorer tests, and `scripts/audit_doc_references.py --sync-test-count`.
