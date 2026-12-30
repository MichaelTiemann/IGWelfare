# Handoff: Wave A (Read-Only Satellites & UN-31 Trajectory Bridge) -> Wave B (Four-Gate Spatial GE Feedback)

**Date:** December 2026
**Parent Dynamic-GE Branch:** `feat/dynamic-spatial-ge-transition` (`0f53742`)
**Wave A Branch:** `feat/wellbeing-satellites-and-un31-bridge`
**Recommended Wave B Branch:** `feat/satellite-spatial-ge-feedback` (branch from Wave A HEAD)

---

## 1. Completed Wave A Baseline (Read-Only Downstream, `0-ULP` Core Invariant)

Wave A promoted three quantitative indicators out of permanent observation nullspace into conservation-disciplined downstream satellites and coupled them to the UN *Counting What Counts* (May 2026) 31-indicator trajectory dashboard without mutating `Params`, `[61, 7, 9, 7]` Bellman grids, or `Tables 14-44C`:

1. **Declarative Schemas & Loaders (`Sub-Waves A1a & A1b`):**
   - `profiles/NZ_Dunedin1972/wellbeing/nz_wellbeing_projection.yaml` & `profiles/FI_FBC1987/wellbeing/fi_wellbeing_projection.yaml`: Added `Downstream_Satellites_3` (`sat_gender_pay_gap`, `sat_pareto_top1_wealth`, `sat_transit_250m_share`) with `0-ULP` frozen cross-twin scales (`[0.040; 0.035; 0.120]`), frozen self-loadings (`[0.42; 0.30; 0.54]`), `Enabled_Defaults_3 = false` on legacy 76-indicator calls, Newton Jensen-centered `5 -> 8` spatial rollups (`< 1e-14`), and 31 declarative `Policy_Bridge_Config` keys per twin.
   - `profiles/shared/wellbeing/un_beyond_gdp_31_projection.yaml` & `src/data/Load_UN31_Projection_Spec.m`: Encodes the 4 UN pillars (`5 + 14 + 6 + 6 = 31` indicators) over the `28 + 3 = 31` augmented channel basis (`18 / 10 / 3` Tier A/B/C split when satellites are enabled; collapses dynamically to `18 / 7 / 6` when disabled; raises `IGWelfare:ShadowPriceViolation` on permanent `ker(H)` tampering).
2. **Downstream Satellite Evaluator & Policy Bridge Hook (`Sub-Waves A2a & A2b`):**
   - `src/ledgers/Compute_Wellbeing_Satellites.m`:
     - `sat_gender_pay_gap`: Two-channel Oaxaca-Blinder occupational (`C25` Pay Equity / *Sote* wage cap, `C09` educator parity, `S3` retention) + Waring unpaid-care / `Gate 1` ECE / *kuia* care / Blau-Kahn dispersion wedge.
     - `sat_pareto_top1_wealth`: Spliced Pareto Type-I right-tail above p90 (`s_1 = s_10 * 0.10^(1 - 1/alpha_t)`) driven by Hirano-Toda `Q` capitalization, effective `LVT` + annualized estate rate net of trust leakage, stock-flow `r * d_tau_k`, and `YouthGrant` denominator lift.
     - `sat_transit_250m_share`: Regional effective 250m frequent-transit & active-corridor catchment combining corridor stock (`C32`, `S1`), anti-ghost-stop headway funding (`ebar`, municipal `mu_maint`), and Topkis supermodular TOD infill (`-dQ_rel x d_act_sh`), paired with `CITY_02` daily commute minutes from `Project_FourRing_Tomography.m` (`168.0 hr/wk` closure).
   - `src/ledgers/Project_Policy_To_Wellbeing.m`: Attaches `Out.Satellites` and `Out.Synergy.Satellites` while keeping `Out.Channels`, `Out.Wellbeing_Nat`, `Out.Wellbeing_Spatial`, `Out.Tier_Audit`, and `Out.Silos` `0-ULP` identical whether satellites are off or on.
3. **Time-Indexed UN-31 Transition Trajectory (`Sub-Wave A3`):**
   - `src/ledgers/Compute_UN31_Transition_Trajectory.m`: Couples `Solve_Spatial_GE_Transition.m` (`Q_mult_TxN`, `w_mult_TxN`, `zh_eq_share_TxN`) across `2026-2086` (`dt = 3` yr knots) comparing `SS0_BAU`, `SS1_Foundation` (Generation 1 foundation), and `SS1_to_SS2_Ref` (illustrative Generation 2 reference option) against contemporaneous 2026 `NZ` and `FI` baselines, enforcing `0.00e+00` pre-unlock Two-Key MIT causality (`Anticipate_SS2 = false`) and `< 1e-14` relative 5-plane & `5 -> 8` spatial conservation (`Table44_UN31_Transition_<Profile_ID>.csv`).
   - Verified tests: `test_wellbeing_satellite_spec`, `test_un31_projection_spec`, `test_wellbeing_satellites`, `test_policy_wellbeing_satellites_bridge`, `test_un31_transition_trajectory`.

---

## 2. Wave B Scope: Opt-In Four-Gate Spatial GE & `CE%` Feedback

Wave B tests and quantifies how promoting the active physical channels of `sat_transit_250m_share` and `sat_gender_pay_gap` into closed-loop Tier-2 Spatial GE feedback shifts dynamic factor prices, housing capitalization, brain drain, and solved `SS1` / `SS2` `CE%`—while preserving `1.0x` `[61, 7, 9, 7]` Bellman dimensionality and `0-ULP` baseline parity when disabled.

### Sub-Wave B1: `250m` Frequent-Transit Spatial GE & Household `ebar` Feedback
- **Gate Flag:** `Opts.Enable_Transit250m_GE_Feedback` (default `false`; `0-ULP` collapse when `false`).
- **Hook Points (inspect before patching):**
  1. `src/models/Solve_Spatial_GE_Transition.m` & `src/models/Solve_Spatial_GE_Loop.m`:
     - Effective urban job-accessible land-supply expansion from $\Delta A_{r,t}^{\mathrm{250m}}$ moderating Hirano-Toda `Q_mult_TxN` (testing amplification of Wedge-2 `YouthGrant E x -Q_Akl` complementarity and `20%-LVR` exclusion compression).
     - `FactorPath.L_rel_TxN` and `FactorPath.K_pub_rel_TxN` lift from freed Ring-2 commute/chauffeur hours (`Tot_Comm_Rx28`, `d_chauff_R` in `src/models/Project_FourRing_Tomography.m`) and metropolitan matching density.
  2. Household non-housing expenditure floor `ebar_energy` & `S4` exergy resilience:
     - Second-vehicle / fuel outlay compression lowering regional `ebar_energy` in VFI / surrogate welfare (`SS1` and `SS2` `CE%` delta) and shrinking `H5` / `Hormuz_Closure` imported-fuel exposure (`Document 2R`).

### Sub-Wave B2: Gender Gap / Care-Bandwidth `L_rel_TxN`, Retention, & Fiscal-Spread Loop
- **Gate Flag:** `Opts.Enable_GenderGap_GE_Feedback` (default `false`; `0-ULP` collapse when `false`).
- **Hook Points:**
  1. Care-penalty compression (`Gate 1` ECE, *kuia* care, Finnish *Kotihoidontuki* repeal) -> effective female labour hours in `FactorPath.L_rel_TxN`.
  2. `C25` Pay Equity / *Sote* wage parity + `C09` educator parity -> `Sector 4A` clinical/educator retention (`Emig_Rate_Path` in `Compute_Spatial_Transition_Path.m` and `S3` clinical slack).
  3. Upfront `C25` / `C09` OPEX routed honestly through Crown net debt and `r_sov_spread` so early debt-spread effects on Day-0 `Q` capitalization are weighed against medium-term `L_rel_TxN` and `Gate 1` capability payback.

### Sub-Wave B3: Top-1% Pareto Revenue/Collateral Audit & Cross-Suite Monograph Sync
- Keep `sat_pareto_top1_wealth` out of direct newborn `CE%` utility weights; add an opt-in trust-leakage & land-vs.-Guvenen-equity (`a_f_grid`) diagnostic against `Compute_Cohort_Incidence_And_TaxBase_Ledger.m` (`Table 30` approval & `Table 31` `Omega_reinv` invariance).
- Export Wave B comparison ledger (`Baseline OFF` vs. `B1 Transit ON` vs. `B1+B2 Joint ON` across `NZ_Dunedin1972`, `NZ_GUiNZ2009`, and `FI_FBC1987`), update cross-suite headlines (`Document 2W`, `2T`, `2R`, `1E`, `1G`, `1H`, `1A`, `4`, `5`, `GLOSSARY.md`), and verify `python3 scripts/audit_doc_references.py` (`TOTAL ISSUES: 0`).

---

## 3. Hard Guardrails for Wave B Session

1. **Strict Micro-Waves:** One self-contained sub-wave (1-2 files, <= 250 lines) per turn with an Octave/MATLAB test gate before advancing.
2. **Zero Magic Numbers:** All feedback elasticities reside in profile YAML with comment-stripped float-literal test scanners.
3. **Protect `tests/output/` Golden Master:** Direct all test CSV/PNG writes to `tempname()` directories; never delete or overwrite `tests/output/`.
4. **Shell & Fence Safety:** Always write files via `cat <<'EOF'`, avoid `!` in double-quoted commands, and construct Markdown code fences programmatically (`chr(96) * 3`) in Python generators.

### Suggested Initial Read-Only Probe for Wave B1
~~~bash
git status -sb
sed -n '66,185p' src/models/Solve_Spatial_GE_Transition.m
grep -nE "L_rel_TxN|K_pub_rel_TxN|Q_mult|ebar" src/models/Solve_Spatial_GE_Loop.m src/models/Compute_Spatial_Transition_Path.m
~~~

---

## Wave B Completion & Verification Record (`feat/satellite-spatial-ge-feedback`)

* **Sub-Wave B0 (`Spatial_GE_Feedback_Config`):** Declarative YAML parameters, inheritance across `NZ` and `FI` twins, and fail-fast schema bounds verified (`tests/test_wave_b0_ge_feedback_spec.m`).
* **Sub-Waves B1b & B1c (`Enable_Transit250m_GE_Feedback`):** Hirano–Toda accessible-land `Q_stat` moderation, Ring-2 freed commute/chauffeur `L_rel`, agglomeration `K_pub_rel`, household `Params.ebar_energy` compression, `H5` (`Hormuz_Closure`) imported-fuel relief, and `UN-31` trajectory coupling verified (`tests/test_wave_b1b_transit_spatial_ge.m`, `tests/test_wave_b1c_transit_ebar_and_s4.m`).
* **Sub-Waves B2a & B2b (`Enable_GenderGap_GE_Feedback`):** Care-bandwidth female `L_rel`, occupational/`S3` `Emig_Rate_Path` retention and `S3` clinical slack, directional `C25`/`C09` `OPEX -> Debt -> r_sov_spread` routing, Two-Key `MIT` `0.00e+00` pre-unlock causality, and joint `B1+B2` `% CE` superposition verified (`tests/test_wave_b2a_gendergap_spatial_ge.m`, `tests/test_wave_b2b_retention_ce_and_un31.m`).
* **Sub-Waves B3a & B3b (`Enable_ParetoTaxBase_Audit` & Monograph Sync):** `0-ULP` isolation of newborn `% CE`, `Table 30` approval, and `Table 31` `Omega_reinv`; top-1% trust-leakage & Guvenen `a_f_grid` `z_h` equity-rotation audit; 3-twin `Table 45` comparison ledger (`tests/test_wave_b3a_pareto_audit_and_comparison.m`); and `Document 2W.md`, `Document 2R.md`, `USER_GUIDE.md`, and `GLOSSARY.md` synchronized at `0` cross-reference issues (`scripts/audit_doc_references.py`).
