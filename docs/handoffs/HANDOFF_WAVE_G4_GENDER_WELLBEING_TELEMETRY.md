# Wave G4 Handoff: Gendered 2W Wellbeing, KiwiSaver & Care-Time Telemetry, Migration Push/Pull Slices, and Policy Sweeps

**Active Branch:** `feat/lifecycle-internal-migration` (implementing Pattern C from `docs/handoffs/HANDOFF_GENDER_PTYPE_PATTERN_C.md`)
**Base Commit (Wave G3 Complete):** `43bce8a` (`feat(gender-ge): wire Pattern C two-stage predictor-corrector GE, per-sex mixing, and #73 Baumol hook (Wave G3)`)
**Date:** 2027-01-02
**Live Test Count at Handoff:** 142 tests (`python3 scripts/audit_doc_references.py` -> `TOTAL ISSUES: 0`)
**Master Gate:** `Enable_Gender_PType: false` by default (0-ULP baseline identity when disabled)

---

## 1. Locked Wave G1-G3 State & SHA-256 Chain of Custody

Waves G1 (schema & 6-profile YAML calibration), G2 (`Solve_VFI_PhaseSplit.m` Pattern C Stage-1 pooling at `j_s2_end + 1` and Tier-2 `Anchored`/`Newcomer` 16-PType composition), and G3 (real-stack Two-Stage Predictor-Corrector GE, per-sex forward mixing, and Issue #73 Educator Baumol `w_outside(r)` hook) are complete and committed at `43bce8a`.

| File | Locked SHA-256 (12-char) |
| :--- | :--- |
| `src/solvers/Precompute_HH_StationaryCache.m` | `6b7088c77cff` |
| `src/solvers/PushForward_HH_Dist.m` | `8fbcd772203d` |
| `src/solvers/Build_IntergenTransitionMatrix.m` | `38d525b86906` |
| `src/solvers/Resolve_Effective_HH_Pop_Shares.m` | `2f3530ab5f19` |
| `src/models/Eval_Educator_Workforce_Operator.m` | `402b9b49b630` |
| `src/models/Solve_Spatial_GE_Loop.m` | `aace6ec14624` |
| `src/config/Apply_Policy_Regime.m` | `52bc7c3703c5` |
| `pipelines/Solve_IGW_Baseline_SteadyState.m` | `1df2d16bedc1` |
| `src/models/Compute_Spatial_Welfare_Decomposition.m` | `b1f1a287a93c` |
| `src/utils/eval_super_age_point.m` | `815a4c3def3e` |
| `tests/test_wave_g3_gender_ge_and_mixing.m` | `82be06577ea8` |

### Hard Architectural Guardrails Learned in Wave G3
1. **Use the Real `IGWelfare` Solver Stack Only:** Do **not** build standalone Walrasian cobweb proxies or toy `log(c)` anonymous test utilities. Every GE and Bellman test routes through `Build_Resilience_VFI_Grids5D` (`ReturnFn_SpatialHH`, `HumanCapital_Lifecycle_aprimeFn`, `ReturnFn_Firm`), `Apply_Policy_Regime`, `Solve_Spatial_GE_Loop`, `Eval_Educator_Workforce_Operator`, and `Compute_Spatial_Welfare_Decomposition`.
2. **Unique Patch Revision Banners & Pre-Flight Digest Checks:** Every Python patch script prints `=== [PATCH G4.<subwave>-R<N> | PRE-FLIGHT SHA-256 CHAIN AUDIT] ===` and verifies input SHA-256 digests before writing changes, followed by post-flight SHA-256 digests.
3. **Catalog Disambiguation for Wave G4 Policy Sweeps:**
   - Commitment dials `C03` (2yo ECE), `C09` (Kaiako Pay parity), `C12` (`l = 0` work-test sanction / exclusion), `C71` (First-2000-Days ECE), and `C78` (PAYE cut & Super-64 Kuia Care vs. `C78 = -1` Super-70 austerity) are defined in **`Load_Commitment_Catalog.m` / `Compose_Policy_Bundle.m`** (note `edu_opts.C09_Dial` and `edu_opts.C71_Dial` at `Compose_Policy_Bundle.m:1022-1023`).
   - Do **not** confuse those codes with the legacy 26-row capability names inside `Load_SDG_Capability_Catalog.m` (`C03_core_public_service_workforce`, `C09_working_age_tax_threshold_relief`, etc.).
4. **Platform & Repository Hygiene:** Zero `gpuArray(`, zero `bsxfun(`, zero `exist(...)` fallback spaghetti, zero unapproved numeric literals in `.m` ledgers/bridges (all benchmarks/weights owned by profile YAML), single-quoted `cat <<'EOF'` scripts only (no `!` in double quotes, no nested triple-backticks), and `tests/output/` golden-master fixtures strictly protected.

---

## 2. Wave G4 Scope & 4-Subwave Execution Plan

Partition Wave G4 into four focused, independently verified subwaves:

| Subwave | Target Files | Deliverables & Verification Gate |
| :--- | :--- | :--- |
| **Subwave G4.1 (Gendered 2W CEW, KiwiSaver Balance Gap & Unpaid Care-Time Incidence)** | `src/models/Compute_Spatial_Welfare_Decomposition.m`, `src/ledgers/Compute_Gender_Wellbeing_Telemetry.m` (or existing satellite hook in `Compute_Wellbeing_Satellites.m`), `tests/test_wave_g4_1_gender_cew_kiwisaver_care.m` | Read-only female vs. male 2W horizon-normalized CEW (`CE_Stage_F`, `CE_Stage_M`, `CE_Quint_F`, `CE_Quint_M`, `CE_Tenure_F`, `CE_Tenure_M`), simulated retirement-entry (`Jr_int` / age-65) liquid asset / KiwiSaver male-to-female balance gap benchmarked against YAML-owned 2026 Te Ara Ahunga Ora / MJW bounds (~24% male advantage), and ICATUS/HETUS 168-hr unpaid care-time (`ic`, `omega_ic`) incidence. Symmetry (`F == M`) yields `< 1e-12` zero gender gap; `Enable_Gender_PType == false` is 0-ULP untouched. |
| **Subwave G4.2 (Gendered Push/Pull & `K_whanau` Slices in Migration Disruption Ledger)** | `src/ledgers/Compute_Migration_Disruption_Ledger.m`, `tests/test_wave_g4_2_migration_gender_ledger.m` | Extend `Compute_Migration_Disruption_Ledger.m` with read-only `ByGender.Female` and `ByGender.Male` seam slices (`Push`, `Pull`, `Gross_Mover_Share`, `Disruption_Cost_Pop_CE_Pct`, `Option_Value_Lift_Pop_CE_Pct`, `Whanau_Buffer_Penalty_CE_Pct`, and `OE_Return_Pop_Flow`) when `HH_<Reg>_F` / `HH_<Reg>_M` are present on solved states. Verify per-sex `Push + Pull == Incremental Movers` to `< 1e-14` and population-weighted F+M aggregation consistency. |
| **Subwave G4.3 (Bellman Policy Sweeps: `C03`, `C09`, `C12`, `C71`, `C78`)** | `src/ledgers/` sweep runner or `Compose_Policy_Bundle` -> Bellman/GE adapter, `tests/test_wave_g4_3_gender_policy_sweeps.m` | Execute compact real-stack Bellman/GE sweeps across `C03` & `C71` (Stage-1 ECE expansion lifting female Phase-2 labor & CEW), `C09` (Kaiako pay parity via Issue #73 Baumol hook), `C12 (neg)` (`l = 0` work-test sanction disproportionately hitting high-`omega_ic` Phase-2 mothers), and `C78` (`+1` Super-64 Kuia Care vs. `-1` Age-70 austerity shifting female retirement horizon & `K_whanau` stay-pull). Verify directional comparative statics, literal audit, and currency-scale invariance across `NZ_Dunedin1972`, `FI_FBC1987`, and `SE_SCB1987`. |
| **Subwave G4.4 (Monograph Docs, `USER_GUIDE.md` & Reference Audit)** | `Document 2.md`, `Document 2G.md`, `Document 2W.md`, `USER_GUIDE.md`, `README.md` | Document Pattern C two-stage GE orchestration, gendered 2W CEW / KiwiSaver / care-time telemetry, and gendered migration Push/Pull slices. Run `python3 scripts/audit_doc_references.py --sync-test-count` (`TOTAL ISSUES: 0`) and `python3 scripts/run_tests_parallel.py --tier pr` (0 failures). |

---

## 3. Kickoff Read-Only Probe for the New Wave G4 Chat

Run this read-only probe at the start of the Wave G4 chat and paste its output:

```bash
echo "=== [PROBE G4-INIT | GIT HEAD & LOCKED WAVE-G3 STATUS] ==="
git log -n 2 --oneline
git status --short
echo "=== [PROBE G4-INIT | PROFILE YAML PATHS & GENDER_PTYPE SCHEMA] ==="
find . -maxdepth 3 -name "NZ_Dunedin1972.yaml" -o -name "data_dictionary.yaml" | sort
grep -rn -A 28 "Gender_PType" schemas/ data/ profiles/ 2>/dev/null | head -n 70
echo "=== [PROBE G4-INIT | DECOMP CEW & WELLBEING SATELLITE INTERFACES] ==="
sed -n '355,435p' src/models/Compute_Spatial_Welfare_Decomposition.m
head -n 95 src/ledgers/Compute_Wellbeing_Satellites.m
echo "=== [PROBE G4-INIT | MIGRATION DISRUPTION LEDGER SEAM EVALUATOR] ==="
sed -n '121,235p' src/ledgers/Compute_Migration_Disruption_Ledger.m
echo "=== [END PROBE G4-INIT] ==="
```

---

## 4. Wave G4 Completion Summary (`G4.1`–`G4.4` Verified)

- **Subwave G4.1 (`Compute_Gender_Wellbeing_Telemetry.m`, `Compute_Spatial_Welfare_Decomposition.m`, `test_wave_g4_1_gender_cew_kiwisaver_care.m`):** Read-only survival-horizon-normalized female/male 2W CEW (`CE_Stage`, `CE_Quint`, `CE_Tenure`), simulated retirement-entry (`Jr`) KiwiSaver/liquid-asset male balance advantage benchmarked against YAML-owned bounds, and `168.0 hr/wk` ICATUS/HETUS Phase-2 unpaid care-time telemetry (`0-ULP` baseline isolation when `Enable_Gender_PType = false`; `< 1e-12` `F == M` symmetry).
- **Subwave G4.2 (`Compute_Migration_Disruption_Ledger.m`, `test_wave_g4_2_migration_gender_ledger.m`):** Read-only `ByGender.Female` and `ByGender.Male` seam slices (`Push`, `Pull`, `Gross_Mover_Share`, `Disruption_Cost_Pop_CE_Pct`, `Option_Value_Lift_Pop_CE_Pct`, `Whanau_Buffer_Penalty_Cohort_CE_Pct`, `OE_Return_Pop_Flow`) with `< 1e-14` per-sex `Push + Pull == Incremental Movers` closure and population-weighted F+M aggregation parity.
- **Subwave G4.3 (`Compute_Gender_Policy_Sweep_Ledger.m`, `Compose_Policy_Bundle.m`, `test_wave_g4_3_gender_policy_sweeps.m`):** Real-stack 5D Bellman + sparse mixing + Two-Stage true-residual secant GE sweeps (`C03`, `C09`, `C12`, `C71`, `C78`) across `NZ_Dunedin1972`, `FI_FBC1987`, and `SE_SCB1987` (0 decimal magic literals, `< 1e-13` `u = 0` identity, `< 1e-5` undamped GE residual, `< 1e-12` `10x` currency-scale invariance).
- **Subwave G4.4 (`Document 2.md`, `Document 2B.md`, `Document 2G.md`, `Document 2W.md`, `USER_GUIDE.md`, `README.md`):** Monograph specification, enable-flag tables, and `145`-test suite counts synchronized (`python3 scripts/audit_doc_references.py --sync-test-count` -> `TOTAL ISSUES: 0`).
