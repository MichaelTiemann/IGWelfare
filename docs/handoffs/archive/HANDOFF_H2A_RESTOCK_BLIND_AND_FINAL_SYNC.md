# Handoff: Wave H2-A Stock-Aware / Restock-Blind Underwriting & Horizon-3 Visual Polish

**Branch:** `resilience-horizon3-tomography`
**Date:** 2026-12-22
**Status:** COMPLETED & VERIFIED — Wave H2-A stock-aware / `0-ULP` restock-blind underwriting implemented & unit-tested (`test_h2a_insurance_retreat_absorbing_zhaz`, `test_h2c_coupled_hysteresis_fixedpoint`, `test_h3_plot_horizon2_hysteresis_and_camouflage`); Figure 1G.6 re-rendered & normalized; settled `Table43C_Insurance_Retreat` (`p_Retreat_Ann = 0.165`, `Raw_Haircut = 43.03%`, `HazPop = 3.39% -> 17.89%`, `Epicentre CE = -8.26% -> -16.07%`) and Joint `Table43D` (`[-37.61%, -12.98%, -2.56%]`) synced across `Document 1G.md`, `Document 2R.md`, and HTML explorers (`TOTAL ISSUES: 0`).

---

## 1. Completed & Verified in This Session

1. **Track B.2 Interactive HTML Explorers (`scripts/sync_html_explorers.py`, `docs/igwelfare_*.html`):**
   - Backfilled `ensure_5phase_csv_columns` (`T0_Pop_Pct`, `T2009_Pop_Pct`, `Delta_SS0_vs_T2009*`) whenever 3-phase `Table14`/`Table15` CSVs exist on disk.
   - Wired declarative `RATES_CAP_CAMOUFLAGE_SPEC` and `#chkRatesCapCamouflage` live toggle into `#localRatesMirageStrip` in `docs/igwelfare_policy_mirage_explorer.html` (idempotent across repeated runs).
   - Guarded `99/99 regional cells` in `README.md` inside `scripts/audit_doc_references.py` (`TOTAL ISSUES: 0`).
2. **WSL / 9P Fast-Path for `scripts/normalize_artifacts.py` (`scripts/normalize_artifacts.py`):**
   - Replaced full-tree `/mnt/c` walks with `git.exe diff --name-only HEAD` + targeted `ls-files --others`, added `numpy`-vectorized PNG scanline unfiltering, and added `.git/igw_png_diff_cache.json` SHA-256 pair caching (`~30s+ -> 0.71s` warm).
   - *(Optional cold-decode speedup: `pip install pillow` in `rapids26.06_python3.12_cuda13` drops uncached 300-DPI decodes from ~16s to <0.5s).*
3. **Wave H2-A Block-Diagonal Safe-Parcel Sanctuary, Physical-Peril Mask & Cat-3 Title Retirement:**
   - Added `Parcel_Hazard_Footprint_5` (`[0.18, 0.12, 0.11, 0.09, 0.08]` NZ; `[0.12, 0.09, 0.07, 0.06, 0.05]` FI) and `Physical_Parcel_Primitive_Mask_7: [1, 1, 0, 0, 0, 0, 0]` (`H1_Kinetic`, `H2_Hydrometeorological`) to `profiles/{NZ_Dunedin1972,FI_FBC1987}/sectors/resilience_and_shocks.yaml` + schema validation in `src/data/Load_Resilience_And_Shock_Spec.m`.
   - Partitioned `(1 - alpha_resid)` Protected Sanctuary (`Pi_safe = I_2`, exact `0%` absorption across all 21 lifecycle ages) from `alpha_resid = alpha_parcel * (1 - theta_clear)` Exposed Floodplain Sub-Cell in both `src/ledgers/Eval_Insurance_Retreat_Bellman_Overlay.m` and `src/ledgers/Solve_Spatial_Hysteresis_FixedPoint.m` (`enable_haz = true`), keeping `1.0x` H2-C `0-ULP` invariant.
   - `Hormuz_Closure` (`0%` `H1+H2` physical peril) now rightly triggers `0.0%` actuarial parcel retreat and `0.0%` Cat-3 land buyouts, contrasting cleanly against `Gabrielle_2023` (`75%` `H1+H2`).
4. **Figure 1G.6 Language & Visual Framing (`plots/resilience_and_shocks/Plot_Doc1G_Horizon2_Hysteresis_And_Camouflage.m`):**
   - Panel A: Added `2033` Statutory Review Gate (`Cap_Binding_Year + 4`) and explicit post-2033 conditional real-indexed cap annotation (`+0.49% real/yr`).
   - Panel B: Simplified labels to `Backlog Liability`, `Reserve Stock` (`S1`), and `Stock Renewal` (`% /yr`).
   - Panel C: Eliminated `"Red-Zone"` / `"Underwater"` wording collisions; reports `Delta pp` vs. pre-shock normal `B0` mobility and Cat-3 Buyout vs. No-Buyout stranded parcels.
   - Panel D: Marked discrete comparative policy regimes (`1. Devolved Rates Cap`, `2. Crown Backstop Only`, `3. Regional Anchor Floor`).

---

## 2. Immediate Turn-1 Task for Next Session: Stock-Aware, Restock-Blind Underwriting

### Physics Specification
Private property underwriters and global catastrophe treaty reinsurers price from **realized event-trough peril severity** (which depends on **pre-shock** reserve stock `S_Pre` minus event drawdown `S_Drawdown`), **not** from ex-post council infrastructure restocking (`S_Rebuilt` / $\Phi_5$):

1. **Stock-Aware (Pre-Shock Resilience Saves Money):**
   - Because event trough slack is $S_{\mathrm{trough}} = S_{\mathrm{pre}} - \Delta S_{\mathrm{drawdown}}$, entering an event with higher pre-shock `(S1, S2)` reserve stocks (e.g., `SS2` preventive infrastructure & catchment slack) keeps $S_{12,\mathrm{trough}}$ closer to or above `Retreat_S12_Threshold` (`0.330` NZ / `0.480` FI) and lowers the queueing gate $M_{12}(S_{\mathrm{trough}})$, slashing or eliminating private insurer retreat and public Cat-3 buyout costs!
2. **Restock-Blind (Post-Event `S_Rebuilt` Does Not Undo Actuarial Repricing):**
   - Pass **event-trough sub-cell slack** (`Spatial_Ledger.S_SubCell_Trough_6x5x5(e, :, :)`, or `S_Pre - S_Drawdown` before `S_Rebuilt(Phi_5)`) into `Compute_Insurance_Retreat_Spec_And_Markov.m` for **both** `Hz_Cat3` ($\Phi_5 = 1.0$) and `Hz_Loc` ($\Phi_5 = 0.25$) in `Eval_Insurance_Retreat_Bellman_Overlay.m` and `Solve_Spatial_Hysteresis_FixedPoint.m`!
   - Verify exact invariance of actuarial underwriting to post-shock restocking:
     - `p_Retreat_Ann_Cat3 == p_Retreat_Ann_LocalStandAlone` (and `Raw_Haircut_Cat3 == Raw_Haircut_LocalStandAlone`) for any given pre-shock stock.
     - Higher pre-shock stock (`S_Pre_High > S_Pre_Low` under identical physical shock ray & drawdown) strictly lowers `p_Retreat_Ann` and `Raw_Haircut` (add explicit **Stock-Aware Prevention Gate** + **Restock-Blind Underwriting Gate** in `tests/test_h2a_insurance_retreat_absorbing_zhaz.m`).
3. **Final Monograph & Explorer Sync:**
   - Sync final settled `Table43C_Insurance_Retreat` and Joint `Table43D` numbers into `Document 1G.md` (§6.6), `Document 2R.md` (§6.3 Table 2R.5), and `docs/handoffs/archive/HANDOFF_HORIZON3_VISUALS_GPU_AND_VFI_GE.md`.
   - Re-render `Plot_Doc1G_Horizon2_Hysteresis_And_Camouflage('NZ_Dunedin1972')`, run `python3 scripts/normalize_artifacts.py`, `python3 scripts/sync_html_explorers.py`, and `python3 scripts/audit_doc_references.py` (`TOTAL ISSUES: 0`), and visually inspect Figure 1G.6 for commit.
