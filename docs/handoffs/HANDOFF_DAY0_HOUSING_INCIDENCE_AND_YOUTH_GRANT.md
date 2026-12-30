# Handoff Brief: Day-0 Auckland Housing Capitalization, Youth Grant (`E`) Bellman Sweeps, & Transition Stability Audit

**Created:** 2026-12-31
**Repository:** `IGWelfare` (`main`, post-merge of `feat/dynamic-spatial-ge-transition`)
**Status:** Completed (`feat/bellman-lvt-stability` — Bellman sweeps, Stability Frontier, `Table 30` Euler promotion, & legacy shim retirement)

---

## 1. Context & Verified Baseline (Post-Merge)

PR `feat/dynamic-spatial-ge-transition` replaced exogenous exponential housing/welfare transition ramps and static year-by-year GE assumptions with two vectorized CPU solvers (`~34 ms/solve`) wired into `Compute_Spatial_Transition_Path.m` directly (with legacy `Enable_Dynamic_Spatial_GE` and `DynamicGuvenenBellman` fallback shims retired prior to push):

- `src/models/Build_Spatial_GE_SpecPath.m`: Cell-averaged, `dt`-invariant statutory ramps (`LVT`, corporate, estate, 13-wave `SS1`, Two-Key Plan `A/B/C` `SS2` unlocks; `dt=3` vs `dt=5` LVT integral diff `7.11e-15`).
- `src/models/Solve_Spatial_GE_Transition.m`:
  - **Fix #1 (Backward Hirano-Toda Euler):** `dt`-invariant no-arbitrage recursion recovering Day-0 LVT announcement capitalization while matching `Solve_Spatial_GE_Loop.m` to `< 1e-15` at endpoints.
  - **Fix #2 (Backward Guvenen Bellman + Forward Equity Push-Forward):** Eliminates stationary `Gamma_k*` teleportation along `k_f <= lambda_col(t) * a_f`.
  - **Cleanups #3 & #4:** Optional `FactorPath` (`L_rel_TxN`, `K_pub_rel_TxN`) MPL dilution/lift and time-indexed Duffy/ComCom kernels.
  - **Two-Key Causality:** `Anticipate_SS2 = false` (default) enforces `0.00e+00` pre-unlock leakage across both Plan A (Yr 15) and Plan B (Yr 20).
- **Test suite:** `109/109` passing (`tests/test_spatial_ge_transition.m` and `tests/test_compute_spatial_transition_ge.m` added as hermetic top-level functions); `audit_doc_references.py` passes with `TOTAL ISSUES: 0`; `Solve_Spatial_GE_Loop.m` and `tests/output/` golden masters untouched.

### Key Verified Magnitudes (`NZ` 4-Region, `dt = 3`, Plan B Yr-20 Launch)

| Region | Day-0 `Q` Jump (MIT) | Day-0 `Q` Jump (PreAnn) | Peak `SS1` QS TFP Overst. | Peak `SS1` QS Wage Overst. | Yr-20 `SS2`-Launch Wage Overst. |
| :--- | :---: | :---: | :---: | :---: | :---: |
| **Rural** | `-0.53%` | `-0.75%` | `+1.43%` | `+0.59%` | `+0.22%` |
| **Small** | `-1.34%` | — | `+1.69%` | `+0.71%` | `+0.26%` |
| **Large** | `-2.68%` | — | `+1.79%` | `+0.79%` | `+0.41%` |
| **Auckland** | `-4.03%` | `-5.55%` | `+2.29%` | `+1.06%` | `+0.35%` |

---

## 2. Core Research Questions for This Session

A `-4.03%` Day-0 Auckland dwelling-price drop (`-5.55%` if `SS2` is pre-announced; roughly `-4.7%` to `-6.5%` on underlying unimproved land given `theta_land_Akl`) is comparable in scale to a major FX devaluation (e.g., Hormuz NZD shock), yet arrives **before** Guvenen firm equity, regional wages, and human-capital gains materialize. This session should answer three quantitative questions with explicit equations and solved Bellman/ledger numbers:

1. **Youth Grant (`E`) Necessity & Complementarity in Auckland:**
   - How much does the `-4.0%` Day-0 Auckland housing jump (and full `-7.6%` `SS1` / `-10.5%` `SS2` cooling) change the optimal size, timing, and marginal `CE%` ROI of Age-20 Youth Capital Grants (`E`) in Auckland across `NZ_Dunedin1972` and `NZ_GUiNZ2009`?
   - Compute the exact 2D Bellman surface over `(E, Q_Akl)` and verify the sign and magnitude of the `Wedge 2` cross-partial `d^2 CE / (dE d(-Q_Akl))` (complements vs. substitutes), decomposing impacts across:
     - `20%` LVR deposit clearance & homeownership rate (Ages 20–35),
     - `Gate 4` Trans-Tasman `Abroad` youth retention,
     - `i_c = 0` / rental-precarity & unplanned-fertility buffering (`GUiNZ`),
     - Entrepreneurial `z_h` seed-equity threshold (`k_f <= lambda_col * a_f`).

2. **Contextualized Magnitudes of Winnings & Losses Across Cohorts (`Table 30` Balance-Sheet Incidence):**
   - Wire `Q_path(1, :)` (Day-0 backward-Euler jump) into an opt-in diagnostic mode of `Compute_Cohort_Incidence_And_TaxBase_Ledger.m` (`Table 30`, `0-ULP` default isolation when disabled) to compare:
     - **Static / Smooth LVT Ramp** vs. **Day-0 Rational-Expectations Jump (MIT & PreAnnounced)**,
     - **Dual-Track `0A` (LTFM drift)** vs. **Track `0B` (tax-cap austerity)** baselines,
     - **Age-at-launch (`t0`, 61-point grid)** AND **LVR-stratified incumbent cohorts** (`LVR = 0%, 50%, 80%, 90%`, where `dNW / NW = (1 / (1 - LVR_0)) * (dQ_0 / Q_0)`).
   - Quantify the shift in population-weighted cohort approval (vs. `86.1%` NZ baseline), worst-case loser tail (older land-heavy Ages 65–75 vs. recent high-LVR 2021–2026 entrants Ages 30–40), and dollar balance-sheet transfers (`NZD/HH` and aggregate `BNZD`) per region.

3. **Genuine Stability vs. "Different Place Along the Race-Course to Pitch-Pole":**
   - Test formally whether `IGWelfare` can **widen the dynamically stable operating envelope** or merely obeys a Bode-style **waterbed conservation of pain** (pushing Day-0 pain into Year-10 drag or vice versa).
   - Evaluate four concrete stabilization geometries against the baseline `10-yr` LVT ramp + universal `E`:
     - **Lever A (Ramp Horizon / Curvature):** `LVT_Ramp_Yrs` in `{10, 15, 20}` and convex vs. linear phase-in—measure how much Day-0 `Q_Akl(0)` actually softens (present-value discounting limits how much delay helps!) vs. lost `Wedge 2` & `CE%`.
     - **Lever B (Homestead Exemption & Senior / High-LVR Deferral Lien):** Protecting primary residences below `P80` or allowing deferred-at-sale LVT accrual for Ages 65+ and `LVR > 75%` recent buyers—measure whether this breaks the waterbed by separating passive `z_l` land-banking capitalization from vulnerable owner-occupier balance sheets.
     - **Lever C (Day-0 Counter-Actuator Pairing):** Co-announcing `Sector 4B` local council `UAGC`/rates relief (`Compute_Local_Rates_And_Infra_Dividend_Ledger.m`) and corporate/reinvested-earnings relief on Day 0 to offset incumbent cash-flow/equity shock inside the `Years 0–6` NMP stern-kick window.
     - **Lever D (Youth Grant Resizing/Targeting):** Holding `E` constant vs. trimming early-bridge `E` by `5%–25%` in Auckland—check whether trimming `E` saves meaningful fiscal risk or degrades `Gate 4` retention and `Wedge 2` lift.
   - Report a unified **Stability Envelope Frontier**: `(Worst-Cohort CE%, High-LVR Equity Drawdown %, Cohort Approval %, Peak Debt % GDP, Long-Run National CE%, Auckland Wedge-2 Synergy pp)` across all designs.

---

## 3. Target Files to Inspect First (Read-Only Probe)

1. `src/ledgers/Compute_Cohort_Incidence_And_TaxBase_Ledger.m` (61-point age-at-launch revaluation, homestead exemptions, `Table 30` / `Table 31`)
2. `src/models/ReturnFn_SpatialHH.m` & `src/models/Compute_Welfare_And_Stats.m` (how `Q_reg`, `20%` LVR gate, and Age-20 grant `E` enter the 5D household Bellman problem)
3. `src/models/Solve_Spatial_GE_Transition.m` & `src/models/Build_Spatial_GE_SpecPath.m` (ramp curvature and Day-0 `Q_mult_TxN(1, :)` hooks)
4. `src/ledgers/Compute_Local_Rates_And_Infra_Dividend_Ledger.m` (Day-0/Year-30 council rates offset magnitudes for Lever C)

---

## 4. Recommended Sub-Wave Execution Plan

Keep each sub-wave self-contained and fast so responses never choke:

- **Sub-Wave 1 (Probe & Mathematical Formulation):** Read-only inspection of `Compute_Cohort_Incidence_And_TaxBase_Ledger.m` and `ReturnFn_SpatialHH.m` to pin exact variable names, baseline `E`, `Q_reg`, LVR threshold, and `Table 30` revaluation equations; lay out the exact math in context before coding.
- **Sub-Wave 2 (2D Bellman `E x Q_Akl` Sweep):** Write a hermetic standalone diagnostic function `scripts/audit_auckland_youth_grant_bellman_sweep.m` running exact 5D Bellman sweeps over `E` (e.g. `0.00` to `0.080`) x `Q_Akl` (`SS0`, Day-0 `-4.03%`, `SS1`, `SS2`) on `NZ_Dunedin1972` and `NZ_GUiNZ2009`, printing the `Wedge 2` cross-partial, LVR/homeownership clearance, `Abroad` retention, and `CE%` table.
- **Sub-Wave 3 (Cohort Balance-Sheet & Stability-Envelope Frontier):** Add an opt-in `Enable_Day0_Euler_Reval = false` (default `0-ULP` parity) diagnostic hook or standalone audit script evaluating `Table 30` across LVR tiers and Levers A–D to directly test **envelope stabilization vs. Bode waterbed relocation**.
- **Sub-Wave 4 (Synthesis & Optional Doc/Ledger Wiring):** Decide based on the numbers whether any stabilization design (or `Table 30` Day-0 incidence column) warrants promotion into production ledgers and Doc 1A/1B/2D updates.

---

## 5. Repository Guardrails (Do Not Violate)

- **Contract headers:** Always initialize via `[Params, Regions] = Ensure_Workbench_Initialized(struct(), struct());`—no defensive `exist()` / `try-catch` boilerplate.
- **Hermetic functions:** Any new `tests/test_*.m` must declare a top-level `function` header (`test_wave4_platform_contracts` enforces this).
- **Golden-master protection:** NEVER delete, overwrite, or `rm -rf` `tests/output/`. All exploratory sweeps stay in-memory or write only to `tempname()` unless explicitly promoted.
- **Default `0-ULP` isolation:** Any new feedback or revaluation option added to an existing ledger defaults to `false` so existing `109/109` tests and golden masters stay bit-for-bit intact.
- **Shell safety:** Emit all `.m`/`.py` files via single-quoted heredocs (`cat <<'EOF' > ...`), never nested `python3 -c '...'`, never `!` inside double quotes, and run `python3 scripts/audit_doc_references.py` after any `.md` edits.

---

## 6. Completed Quantitative Findings & Production Promotions (`2026-12-31`)

1. **Q1 — 2D `(E x Q_Akl)` 5D Bellman Sweep (`scripts/audit_auckland_youth_grant_bellman_sweep.m`):**
   - Verified across `NZ_Dunedin1972` and `NZ_GUiNZ2009` on `[61, 7, 9]` and `[61, 5, 5]` grids (`E` in `[0.00, 0.16]`): `-Q_Akl` and `YouthGrant` (`E`) are strictly complementary (`d^2 CE_Cond > 0` everywhere, `+0.0041` to `+0.0045 pp` at `(E_SS1 = 0.065, Day0_MIT)` and `+0.0082` to `+0.0084 pp` at `SS2_Cool`), with invariant marginal conditional ROI (`8.9–9.1 CE%/unit-E`).
   - Day-0 price cooling alone leaves zero-asset youth below `0.20*Q` and `0.08*Q`; `E_SS1 = 0.065` cuts `GUiNZ` Ages 20–35 LVR exclusion roughly in half (`4.57% -> 2.18%`), cuts eviction-tail precarity by `~77%` (`0.18% -> 0.04%`), and pairs additively with housing cooling to reduce Auckland-origin `Abroad` emigration (`7.43% -> 6.53% -> 5.61%`, reaching `5.04%` at `SS2`).
2. **Q2 — Day-0 Leveraged Balance-Sheet Incidence (`Table 30` & LVR Stratification):**
   - At `-5.30%` MIT (`-5.91%` Pre-Announced) Day-0 Auckland capitalization (`-64,385 NZD/HH` MIT; `-42.84 BNZD` Auckland / `-62.58 BNZD` National), `80% LVR` owner-occupiers absorb a `-26.5%` paper equity shock (`LVR_0+ = 84.5%`, entering the RBNZ `>80%` high-LVR top-up quota without margin calls on performing loans) yet retain `+6.7% to +8.3% CE` remaining-lifetime welfare gains from 25–35 career years of wage and PAYE gains (vs. `-2.8% to -4.8% CE` under `Track 0B` austerity). The true welfare loser tail is unencumbered `P85+` Ages 65–75 multi-parcel landowners (`-14.9% to -16.5% CE` unmitigated).
3. **Q3 — Bode Waterbed vs. Envelope Widening (`scripts/audit_day0_cohort_incidence_and_stability_frontier.m`):**
   - **Waterbed levers:** Ramp stretching/convexity (`15–20 yr`, `A1–A3`) adds `+14.5 to +14.8 pp` to Peak Debt/GDP (`61.3%–61.6%`) while softening Day-0 `Q_Akl` to only `-3.83%..-4.04%`; parcel-wide exemption dilution (`B1`) re-capitalizes into higher house prices (`-3.32%`) and hurts youth most (`-0.76 pp`); trimming Auckland `E` by `25%` (`D2`) saves just `0.16 pp` Peak Debt while degrading youth `CE%` (`-0.30 pp`) and retention (`+0.22 pp` emigration).
   - **Envelope wideners:** Co-announcing Day-0 `Sector 4B` `UAGC`/rates relief + 3-yr `z_h` corporate rotation (`C1`) and decoupling incumbent liquidity via Senior 65+ estate-settlement deferral liens + grandfathered Day-0 `>75% LVR` transition shields (`BC_Decoupled_Compact`) lift national approval from `67.1%` (unmitigated Euler) to **`75.8%–76.1%`** (`87.3%` inside `P0–P80`), cut `Age70_P85` losses by `~40%` (`-14.9% -> -9.0%`) and `80% LVR` effective drawdown to `-11.6%`, and preserve full `-5.30%` entry-price cooling (`+6.75%` early Auckland youth `CE%`).
4. **Production Wiring & Flag Hygiene:**
   - Promoted Day-0 Hirano-Toda Euler capitalization + the Decoupled Crown-Local Compact directly into `src/ledgers/Compute_Cohort_Incidence_And_TaxBase_Ledger.m` (`Table 30`) with zero new `Enable_*` flags.
   - Retired `Enable_Dynamic_Spatial_GE`, `eval_legacy_transition_curves`, and `DynamicGuvenenBellman` prior to branch push, and added `tests/test_day0_housing_and_stability_envelope.m`.
