# Master Handoff: Pattern C Gender `PType` (Waves G1–G4) & Pattern B Phase-4 Couples/Widowhood (Wave G5)

**Target Branch:** `feat/gender-ptype-pattern-c` (following Wave M0 / Issue #73 and Lifecycle Migration Tier 1–2)
**Date:** 2027-01-02
**Status:** Master Architectural Handoff (Subwave-Ready; Distinct from Migration Tier-3 Home-Origin Tracking)
**Epistemic Gates (All `false` by Default; 0-ULP Baseline Identity When Disabled):**
- `Enable_Gender_PType: false` (Pattern C master gate, Waves G1–G4)
- `Enable_Phase4_Couples_Widowhood: false` (Pattern B deferred gate, Wave G5)

---

## 1. Objective & Policy Motivation

A unisex Bellman core with post-hoc distributional satellites captures accounting incidence, but cannot solve policy questions where gender alters the **Bellman optimality condition** (savings $a'$, labor $l$, training $I_h$, and parenting investment $i_c$). Adding full two-earner married couples inside the 5D core Bellman equation inflates compute by $20\times\text{–}100\times$ ($O(n_z^2 n_d^2)$) and degrades grid fidelity.

This handoff captures the high-value policy surface at **$\approx 1.15\times\text{–}1.30\times$ effective GE cost** (and **100% exactness at convergence**) via two composable PhaseSplit architectures:

1. **Pattern C — Two-Stage Predictor-Corrector Gender `PType` (Waves G1–G4):** Expands household permanent types from $N_{\text{reg}} = 4$ (`HH_<Reg>`) to $2 N_{\text{reg}} = 8$ (`HH_<Reg>_F`, `HH_<Reg>_M`) while leaving the 4 infinite-horizon firms (`Firm_<Reg>`) untouched.
   - **Stage 1 (Price Discovery, `vfoptions.GenderCollapsePhases = [1, 2]`):** Solves Phases 4 and 3 for all 8 gendered types ($\approx 1.03\times$ compute), pools continuation values across `(F, M)` at the Phase 3 -> Phase 2 boundary (`j_s2_end + 1`), solves the 5D Phase-2/Phase-1 bottleneck once per region, and fans results back into `F`/`M`.
   - **Stage 2 (Exact Polish, `vfoptions.GenderCollapsePhases = []`):** Warm-starts from Stage-1 prices $p^{(1)}$ and runs 2–3 final GE iterations with all 4 phases fully gendered—capturing exact Phase-2 care-time (`omega_ic`), `l = 0` work-test traps (`C12`), ECE elasticities (`C03`, `C71`), Baumol educator wage competition (Issue #73), and gender-specific survival (`sj`) / NZ Super (`C78`).
2. **Pattern B — Phase-4-Only Retiree Couples & Widowhood (Wave G5, Deferred):** Exploits the fact that Phase 4 (`Jr_int : J`) has `n_d = [1, 1, 1]` and is $756\times$ smaller than Phase 2. Strictly inside Phase 4, augments exogenous state `z` with a 3-state marital/survivor Markov chain $m \in \{\text{Couple}, \text{Single}_F, \text{Single}_M\}$ (expanding `n_z` from `7` to `21` only in Phase 4, $<1\%$ total compute), unlocking coupled vs. living-alone NZ Super rates, female widowhood housing lock-in under fixed `mu_maint`, and second-death bequest timing.

---

## 2. Core Architectural Contracts (Zero Toolkit Forks, Zero Kernel Signature Changes)

- **Zero VFIToolkit Modifications:** Pass `jequaloneDist` and age-dependent `Params` strictly as structs keyed by `Names_HH`. `slice_age_params_ptype` in `Solve_VFI_PhaseSplit.m` already wraps shared length-`J` vectors into per-HH structs, preventing any `length(j_phase) == N_i` collision when $N_i$ expands to 8 (or 16 with Tier-2 `Anchored`/`Newcomer`).
- **Zero Compiled Kernel Signature Changes:** In `ReturnFn_SpatialHH.m`, `w_reg` enters strictly in `gross_earn = w_reg .* h .* z .* l`, while `sj`, `omega_ic`, `p_super`, and `K_whanau` are already per-`PType` parameter slots. Gender-specific survival `sj`, care weight `omega_ic`, and age-efficiency wage profiles route into existing `.oct`/`.ptx` compiled kernels untouched.
- **Vectorization & Platform Contracts:** Follow `vfi_vectorized_registry` and `Resolve_Compute_Backend()` contracts—no raw `gpuArray(` calls, no `bsxfun`, no defensive `exist(...)` boilerplate, and native implicit expansion (`V_next_4d.(hh_type) + zeros(1, 1, n_th, 1)`) over `repmat` where applicable.

---

## 3. Mathematical Specification

### 3.1 Stage-1 Boundary Pooling (`j_s2_end + 1` Seam in `Solve_VFI_PhaseSplit.m`)
When `Enable_Gender_PType == true` and `vfoptions.GenderCollapsePhases` contains `[1, 2]`, pool the 4D continuation values at `j_s2_end + 1` using YAML-owned sex weights $w_F, w_M$ ($w_F + w_M = 1$, zero hardcoded `0.5` literals in `.m` code):

$$V_{\text{next}}^{\text{pool}}(a, h, z) = w_F \, V^F_{j_{\text{s2,end}}+1}(a, h, z) + w_M \, V^M_{j_{\text{s2,end}}+1}(a, h, z)$$

*(When Epstein-Zin risk aversion $\gamma$ is active on the continuation aggregator, switch via the existing EZ flag to the certainty-equivalent power mean $\left(w_F (V^F)^{1-\gamma} + w_M (V^M)^{1-\gamma}\right)^{\frac{1}{1-\gamma}}$.)*

Phase 2 and Phase 1 execute on 4 pooled regional types (`HH_<Reg>_Pool`, or 8 if Tier-2 `Anchored`/`Newcomer` is active), then fan `V` and `Policy` back into `HH_<Reg>_F` and `HH_<Reg>_M` so downstream `StationaryDist`, `PushForward_HH_Dist`, and GE clearing see the identical 8-field struct schema in both Stage 1 and Stage 2.

### 3.2 Two-Stage Outer GE Orchestration
In `Solve_IGW_Baseline_SteadyState` / GE root finder:
1. **Stage 1 (Predictor):** Solve GE to YAML-owned `GE_Predictor_Tol` (e.g., `1e-3`) with `vfoptions.GenderCollapsePhases = [1, 2]`.
2. **Stage 2 (Exact Corrector):** Warm-start from Stage-1 prices $p^{(1)}$ with `vfoptions.GenderCollapsePhases = []` and polish to canonical `GE_Final_Tol` (e.g., `1e-6`).
3. **Diagnostic:** Log scale-normalized $\Delta p_{\text{P2}} = \|p^{(2)} - p^{(1)}\|_\infty$ to measure whether Phase-2 gender heterogeneity shifts equilibrium prices vs. pure distributional/2W welfare wedges.

### 3.3 Composition with Live Upstream Seams (Issue #73 & Migration Tier 1–2)
1. **Issue #73 Educator Baumol Feedback:** Flip the upstream educator operator's pluggable `w_outside(r)` from unisex `w_reg(r)` to:
   $$w_{\text{outside}}(r) = s_F^{\text{ed}} \, w_{\text{reg}, F}(r) + (1 - s_F^{\text{ed}}) \, w_{\text{reg}, M}(r)$$
   using `Educator_Female_Share` ($s_F^{\text{ed}}$) from `Educator_Workforce_Overlay`. Closing the private gender pay gap now directly raises metro ECE/school staffing wage competition.
2. **Tier-2 `Anchored`/`Newcomer` Product in Phase 2:** When both `Enable_Gender_PType` and `Enable_Newcomer_Whanau_Ramp` are active:
   - Stage-1 predictor keeps Phase 2 at 8 `PType`s (`4 regions x {Anchored, Newcomer}`).
   - Stage-2 exact polish runs 16 `PType`s (`4 regions x {F, M} x {Anchored, Newcomer}`) strictly for the final 2–3 GE iterations, capturing asymmetric `K_whanau` loss on female vs. male newcomers during Stage-1 parenting.
3. **Seam 1–3 Migration & Disruption Ledger:** Execute `Apply_PhaseSeam_Migration_VFI` and sparse mixing in `PushForward_HH_Dist` independently per sex (`HH_<Reg>_F`, `HH_<Reg>_M`), conserving mass to `< 1e-13` per sex. Extend `Compute_Migration_Disruption_Ledger` with read-only female vs. male Push/Pull and `K_whanau` stay-pull slices.

### 3.4 Deferred Wave G5: Pattern B (Phase-4-Only Retiree Couples & Widowhood)
Behind `Enable_Phase4_Couples_Widowhood: false` (strictly inside Phase 4 `Jr_int : J`, where `n_d = [1, 1, 1]`):
- **3-State Exogenous Marital/Survivor Status:** Augment Phase-4 `z` with $m \in \{\text{Couple}, \text{Single}_F, \text{Single}_M\}$ (`n_z_p4 = 3 * N_z = 21`).
- **Asymmetric Mortality Transition Matrix $\Pi_j^{(m)}$:** Using gender-specific survival probabilities $s_{j,F}, s_{j,M}$:
  - $\text{Couple} \to \text{Couple}$: $s_{j,F} \, s_{j,M}$
  - $\text{Couple} \to \text{Single}_F$ (male dies): $s_{j,F} \, (1 - s_{j,M})$
  - $\text{Couple} \to \text{Single}_M$ (female dies): $(1 - s_{j,F}) \, s_{j,M}$
  - $\text{Single}_g \to \text{Single}_g$: $s_{j,g}$ (conditional on survival; second death triggers bequest `b1_beq`, `b2_beq`).
- **Statutory NZ Super Rate Schedule (YAML-Owned):** Couple receives $p_{\text{super}}^{\text{couple}}$ (`2 * 854.08 = 1,708.16 NZD/fn` after-tax M as of 1 April 2026); on widowhood, survivor transitions to $p_{\text{super}}^{\text{single}} = \rho_{\text{widow}} \, p_{\text{super}}^{\text{couple}}$ with statutory $\rho_{\text{widow}} = 0.650$ (`1,110.30 / 1,708.16`, a 35.0% household pension drop) while housing maintenance drag (`mu_maint`, `Q_reg`) remains fixed—unlocking exact widowhood housing lock-in and Seam-3 downsizing incentives.
- **Phase 4 -> Phase 3 Handoff (`Jr_int`):** Project the 3 marital slices back onto `HH_<Reg>_F` and `HH_<Reg>_M` using YAML-owned age-65 marital shares (`Share_Coupled_At_Jr_F`, `Share_Coupled_At_Jr_M`) so Phases 3, 2, and 1 stay 100% unchanged.

---

## 4. Declarative YAML Schema & 2026 Empirical Calibration Anchors

Register `Gender_PType` in `schemas/data_dictionary.yaml` across all six profiles (`NZ_Dunedin1972`, `NZ_GUiNZ2009`, `FI_Peruskoulu1967`, `FI_FBC1987`, `SE_Grundskola1962`, `SE_SCB1987`) with explicit `source_anchor`s and zero hardcoded literals in `.m` files:

- **Control & Aggregation Keys:**
  - `Enable_Gender_PType: false`
  - `Gender_Pop_Share_F`, `Gender_Pop_Share_M` (sum to `1.0`, validated at load time)
  - `GE_Predictor_Tol` (Stage-1 predictor tolerance)
- **NZ Primary Calibration Anchors (with harmonized Statistics Finland / SCB / HETUS twin equivalents):**
  - **Survival (`sj_F`, `sj_M`):** Stats NZ *New Zealand Cohort Life Tables: March 2026 update* (early-1960s cohort reaching 65: remaining life expectancy at 65 is ~24 yrs female vs. ~21 yrs male; early-2020s cohort: ~28 yrs female vs. ~26 yrs male).
  - **Age-Gender Earnings & Motherhood Trajectory (`eta_age_F`, `eta_age_M`):** Stats NZ *Labour Market Statistics (Income), June 2026 quarter* (overall median hourly gender pay gap 5.3%, vs. 5.2% in June 2025) + Ministry for Women motherhood earnings trajectory.
  - **Unpaid Care-Time Weight (`omega_ic_mult_F`, `omega_ic_mult_M`):** Harmonized Stats NZ Time Use / ICATUS / HETUS anchor subject to hard 168-hr time-budget conservation.
  - **Out-of-Sample / Distributional Validation Target:** Te Ara Ahunga Ora Retirement Commission / MJW *KiwiSaver Balances Update 2026* (average male KiwiSaver balance 24% higher than female balance despite marginally higher female contribution rates).
- **Wave G5 (Pattern B) Keys:**
  - `Enable_Phase4_Couples_Widowhood: false`
  - `Super_Single_To_Couple_Ratio` (`0.650` for NZ, anchored to Work and Income 1 April 2026–31 March 2027 NZ Super rates: `$1,110.30/fn` single living alone vs. `$1,708.16/fn` combined couple)
  - `Share_Coupled_At_Jr_F`, `Share_Coupled_At_Jr_M` (Stats NZ Census / Statistics Finland / SCB age-65 partnership shares)

---

## 5. Multi-Wave Implementation Plan (Break Each Wave Into Subwaves as Needed)

| Wave | Scope & Files | Verification Gate |
| :--- | :--- | :--- |
| **Wave G1 (Schema & Data Dictionary)** | Register `Gender_PType` block in `schemas/data_dictionary.yaml`; populate all 6 profiles (`NZ`, `FI`, `SE`) with `Enable_Gender_PType: false` and `source_anchor`s; add loader validation. | All existing PR-tier tests pass with 0-ULP drift; zero unapproved literals audit passes; `tests/output/` golden masters untouched. |
| **Wave G2 (`Solve_VFI_PhaseSplit` Pattern C)** | Add `Names_HH` gender expansion (`HH_<Reg>_F`, `HH_<Reg>_M`), `pool_gender_for_parenting_phases` at `j_s2_end + 1`, and Stage-1 fan-out in `Solve_VFI_PhaseSplit.m`. Verify composition with `Enable_Newcomer_Whanau_Ramp` (Tier-2 Phase-2 16-type polish). | **Symmetry Identity Test:** Identical F/M parameters in both Stage 1 (`GenderCollapsePhases=[1,2]`) and Stage 2 (`[]`) match 4-`PType` unisex baseline to `< 1e-13`. Zero `gpuArray(` or platform-contract violations. |
| **Wave G3 (GE Predictor-Corrector, Mixing & #73 Hook)** | Wire Stage-1 -> Stage-2 GE loop into `Solve_IGW_Baseline_SteadyState`, per-sex forward mixing in `PushForward_HH_Dist.m` / `Precompute_HH_StationaryCache.m`, and `w_outside(r)` Baumol hook in Issue #73's educator operator. | **Exactness Audit:** Stage-1 -> Stage-2 converged $(r, w, Q, K, L, V, \text{Policy})$ matches naive always-on Stage-2 GE to `< GE_Final_Tol`. Mass conservation `< 1e-13` per sex; scale-invariant SFC closure `< 1e-12` across `NZD`, `EUR`, `SEK`. |
| **Wave G4 (Wellbeing, Telemetry & Docs)** | Add female vs. male 2W CEW, KiwiSaver balance gap, unpriced care-time incidence, and gendered Push/Pull slices in `Compute_Migration_Disruption_Ledger.m`. Run policy sweeps (`C03`, `C09`, `C12`, `C71`, `C78`). Run `python3 scripts/audit_doc_references.py`. | Simulated KiwiSaver gender balance gap aligns with 2026 MJW/Retirement Commission benchmark bounds; `C12 (neg)` `l=0` work-test exclusion and `C78` Super-age sweeps produce crisp gendered CEW wedges; doc audit reports `TOTAL ISSUES: 0`. |
| **Wave G5 (Deferred: Pattern B Phase-4 Couples/Widowhood)** | Behind `Enable_Phase4_Couples_Widowhood: false`, add 3-state marital/survivor Markov chain strictly inside Phase 4 (`Jr_int : J`) with statutory `Super_Single_To_Couple_Ratio` and `Jr_int` projection back to Phase 3. | **Single-Identity Limit:** Setting `Share_Coupled_At_Jr = 0` reproduces Wave G4 to `< 1e-13`. Phase-4 runtime overhead `< 2%` of total VFI. Captures widowhood housing lock-in and Seam-3 downsizing response. |

---

## 6. Next-Chat Kickoff Checklist (Wave G1)

1. Confirm Tier-2 migration waves (M5–M8) and Issue #73 (Wave M0) are merged and `python3 scripts/run_tests_parallel.py --tier pr` is green.
2. Attach `schemas/data_dictionary.yaml`, `Solve_VFI_PhaseSplit.m` (post-M5/M8 version), and one profile YAML (`profiles/NZ_Dunedin1972.yaml`) to begin **Wave G1**.
3. Keep each wave partitioned into small, testable subwaves (`G2.1`, `G2.2`, etc.) so Octave/MATLAB test suites verify each seam incrementally.
4. Never delete or overwrite golden-master fixtures in `tests/output/`; put temporary unit-test artifacts in `tempname()`.
