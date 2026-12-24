# Handoff: Horizon-3 Visuals & Explorers, GPU Allocation Profiling, and `VFIToolkit` `MixHorz` GE Alignment

**Baseline Anchor:** Post-`resilience-horizon2-hysteresis` (`99/99` automated test suites passing; `python3 scripts/audit_doc_references.py` `TOTAL ISSUES: 0` across all Markdown volumes).

---

## 1. Settled Horizon-2 Baseline & Architectural Invariants

Horizon 2 landed three opt-in spatial feedback overlays declaratively parameterized in `profiles/{NZ_Dunedin1972,FI_FBC1987}/sectors/resilience_and_shocks.yaml` (inherited by `NZ_GUiNZ2009` and `FI_Peruskoulu1967`) and validated at load time by `src/data/Load_Resilience_And_Shock_Spec.m`. All three flags default to `false`, preserving `0-ULP` baseline invariance on `Tables 1–43C`, `DataSpec.Digest`, and the canonical `1.0x` `[61, 7, 9, 7]` Bellman state space when disabled:

1. **Wave H2-B — Statutory Non-Water Rates Cap & Water Utility Carve-Out Sidecar (`src/ledgers/Compute_Statutory_Rates_Cap_Sidecar.m`):**
   * Hooked opt-in via `Opts.Enable_Rates_Cap_Sidecar = true` inside `src/ledgers/Compute_Local_Rates_And_Infra_Dividend_Ledger.m` (`0` VFI cost, `0` time/region loops).
   * Splits binding post-2029 municipal squeezes across uncapped Three-Waters / `Vesihuolto` fee carve-outs (`NZD 3,383/HH` NZ and `EUR 2,349/HH` FI Year-30 headline-vs.-consolidated camouflage; `+4.394 pp` NZ and `+5.065 pp` FI regressive `Q1` `% AHC` wedge) and `Sector 4B` preventive renewal rationing (`+77.23 pp` NZ and `+62.04 pp` FI 60-year cumulative backlog penalty, compounding the `8.0:1` NZ / `5.8:1` FI annual operating loss ratio), with `< 3.7e-12` budget and `5reg <-> 4reg` `mean4` spatial commutation.
2. **Wave H2-A — Endogenous Private Insurance Retreat & Absorbing `z_haz` Collateral State (`src/ledgers/Compute_Insurance_Retreat_Spec_And_Markov.m`, `ReturnFn_SpatialHH_HazardRetreat.m`, `Eval_Insurance_Retreat_Bellman_Overlay.m`):**
   * Hooked opt-in via `Opts.Enable_Insurance_Retreat_Overlay = true` inside `src/ledgers/Eval_Spatial_Bellman_Exception.m` and `src/ledgers/Build_Resilience_VFI_Grids5D.m` (using `vfoptions.ReturnFn_2d` in `src/solvers/Solve_VFI_PhaseSplit.m` so `ReturnFn_SpatialHH.m` and `Build_IntergenTransitionMatrix.m` remain untouched).
   * Partitions each region block-diagonally into an immune protected sanctuary ($\mathbf{\Pi}_{\mathrm{safe}} = \mathbf{I}_2$, `0%` absorption) and an exposed physical-peril (`H1+H2`) parcel sub-cell (`Parcel_Hazard_Footprint_5`, retired by funded Category-3 buyouts $\Phi_5 = 1.0$), expanding exogenous `n_z` by `2.0x` via $\mathbf{\Pi}_{z \times \mathrm{haz},r} = \mathbf{\Pi}_{\mathrm{haz},r} \otimes \mathbf{\Pi}_{z,r}$ ($\Pi_{\mathrm{haz},r}(2,1) = 0$). Actuarial pricing evaluates realized event-trough slack ($S_{\mathrm{pre}} - \Delta S_{\mathrm{drawdown}}$) so underwriting is stock-aware yet `0-ULP` restock-blind across $\Phi_5$ (`Gabrielle_2023`: `p_Retreat_Ann = 0.165`, `Raw_Haircut = 43.03%`, `HazPop = 3.39%` Cat-3 vs. `17.89%` Loc, `HazMig = 34.06%` vs. `22.71%`, `Epicentre CE = -8.26%` vs. `-16.07%`; `Hormuz_Closure`: `0.0%` parcel retreat; `< 1e-13` BLAS clean-slice parity at zero retreat).
3. **Wave H2-C — Coupled Dixit–Pindyck Firm Exit, Tax-Base Denominator & Gumbel Demographic Fixed Point (`src/ledgers/Compute_Coupled_Hysteresis_Step.m`, `Build_Hysteresis_Stabilization_Floor.m`, `Solve_Spatial_Hysteresis_FixedPoint.m`):**
   * Hooked opt-in via `Opts.Enable_Coupled_Hysteresis = true` inside `src/ledgers/Eval_Spatial_Bellman_Exception.m`, exporting `Table 43D`.
   * Solves $(w_{\mathrm{pop},r}, L_{\mathrm{skill},r}, \omega_{\mathrm{firm},r})$ via safeguarded Walker–Ni Anderson acceleration (`tol = 1e-6`), coupling Dixit–Pindyck sunk-cost deadband firm transitions, shared commercial/residential fixed-cost denominator $1 / D_{\mathrm{base},r}$, `5x6` Gumbel migration, and the upstream Dual-Use (`Apply_Policy_Regime`) + Ring-4 `phi_DC = 1` clean-exergy (`Compute_5Sector_Exergy_Equilibrium`) stabilization floor.
   * Settled compact-grid `Rural_North` benchmarks (`Table 43D`):
     * `NZ_Dunedin1972` `Gabrielle_2023` (`1.0x`): $\omega_{\mathrm{FP}} = [0.108, 0.190, 0.534]$, PopDrift $= [-1.44, -1.10, -0.03]\text{ pp}$, Epicentre CE $= [-35.35\%, -12.45\%, -2.12\%]$.
     * `NZ_Dunedin1972` `Hormuz_Closure` (`1.0x`): $\omega_{\mathrm{FP}} = [0.088, 0.172, 0.531]$, PopDrift $= [-1.54, -1.23, -0.04]\text{ pp}$, Epicentre CE $= [-42.81\%, -16.46\%, -2.38\%]$.
     * `NZ_Dunedin1972` `Gabrielle_2023` Joint `H2-A+B+C` (`2.0x` `z_haz`, parcel-partitioned, restock-blind underwriting): $\omega_{\mathrm{FP}} = [0.102, 0.187, 0.533]$, PopDrift $= [-1.59, -1.15, -0.08]\text{ pp}$, Epicentre CE $= [-37.61\%, -12.98\%, -2.56\%]$, Iters $= [12, 8, 5]$.
     * `FI_FBC1987` `FI_EasternCorridor_Stress` (`1.0x`): $\omega_{\mathrm{FP}} = [0.198, 0.477, 0.535]$, PopDrift $= [-4.05, -0.13, -0.01]\text{ pp}$, Epicentre CE $= [-29.89\%, -4.31\%, -2.28\%]$.
4. **Epistemic Content Metadata & Formatter (`src/utils/igw_epistemic_stamp.m`):**
   * Horizon-2 ledgers attach `Out.Epistemic_Content` (`E1` Accounting & Statutory, `E2` Calibrated Structural, `E3` Scenario Synthesis), documented in `Document 4.md` (§2.1), `Document 2R.md` (§6.3), `Document 2A.md` (§0), `Document 2G.md` (§1.0), and `Document 2W.md` (§1.3).

---

## 2. Next-Chunk Workstreams (Modular Tracks)

These three tracks are orthogonal and can be executed in any order depending on active hardware (Windows/WSL + CUDA GPU workstation vs. M5Max MacBook Pro).

### Track A — GPU `gpuArray` Allocation Profiling & Upstream `VFIToolkit` `MixHorz` GE Alignment
*Best run on the Windows/WSL + CUDA GPU workstation (with cross-check on M5Max MATLAB CPU & GNU Octave).*

1. **GPU Allocation & Host-Device Transfer Audit (`matlab_cuda` Backend):**
   * Profile `Solve_VFI_PhaseSplit.m`, `Precompute_HH_StationaryCache.m`, `PushForward_HH_Dist.m`, `Build_IntergenTransitionMatrix.m`, `ReturnFn_SpatialHH_HazardRetreat.m`, and `Solve_Spatial_Hysteresis_FixedPoint.m` under `Resolve_Compute_Backend()` on GPU.
   * Audit all `zeros(...)`, `ones(...)`, `eye(...)`, `accumarray(...)`, and `sparse(...)` calls to ensure hot inner-loop arrays stay on `gpuArray` where beneficial (avoiding accidental implicit `gather` or repeated host-to-device copies) while small `[5 x 5]` / `[2 x 2 x 5]` outer Markov and linear-solve steps stay cleanly on CPU without mixed-type indexing penalties.
2. **Upstream `VFIToolkit-matlab` (`MixHorz_PType` GE, commit `681cd040`) & `VFIToolkit-octave` Sync:**
   * Review Robert Kirkby's `HeteroAgentStationaryEqm_MixHorz_PType` Stage-0 updates (`prod(n_semiz) > 0` guard, `cprintf -> fprintf`, `fminalgo = 9` Anderson acceleration, `countGEsolves`, no cross-`PType` conditional `AggVars` mutation, `GEptype` `N_i`-row per-type price equations and `PriceHistory` width splitting, cell-array `PTypeDistParamNames`, and `min` sum-of-squares on `n_p` price grids).
   * Mirror relevant interface/bug fixes into `VFIToolkit-octave` (`octave` + MATLAB no-GPU shim branch) and evaluate where `Solve_Spatial_GE_Loop.m` can simplify custom outer loops using native `MixHorz_PType` per-region GE equations while preserving `0-ULP` / `< 1e-12` parity tests (`test_ns3_5region_ge_parity.m`, `test_endogenous_spatial_ge.m`).

### Track B — Horizon-3 Visual Tomography, Explorer Sync & Wave-Paced Resilience Narrative
*Suitable for either M5Max (MATLAB HG2 for canonical PNG exports) or Windows/WSL.*

1. **4-Panel A3 Horizon-2 Companion Figure (`plots/resilience_and_shocks/Plot_Doc1G_Horizon2_Hysteresis_And_Camouflage.m`):**
   * Render the visual counterpart to `Document 1G.md` (§6.6) and `Document 2R.md` (§6.3) using `IGW_UI_Style`, `igw_smart_incanvas_legend`, and `igw_epistemic_stamp(ax, ...)`:
     * **Panel A (NW):** Wave H2-B statutory `2–4%/yr` general-rates cap vs. uncapped Three-Waters / `Vesihuolto` carve-out camouflage (`NZD 3,383/HH`) and `Q1` `% AHC` regressive shift (`[E1` solid cap/closure `|` `E2` dashed behavioral split`]`).
     * **Panel B (SW):** Wave H2-B cannibalized `Sector 4B` preventive renewal -> `+77.2 pp` 60-year cumulative backlog penalty and `8.0:1` annual operating drag (`/yr`, keeping UN SNA stock vs. flow separation explicit).
     * **Panel C (SE):** Wave H2-A absorbing `z_haz` (`Pi_21 = 0`) underwater collateral lock-in vs. funded Category-3 buyout (`Phi_5 = 1.0`) out-migration and epicentre `CE%` ablation ladder (`[E2 Calibrated Structural]`).
     * **Panel D (NE):** Wave H2-C `Table 43D` Dixit–Pindyck deadband hysteresis (`Devolved_StatusQuo_Capped` -> `Crown_Backstop_Only` `[E2]` dashed) vs. `Integrated_Stewardship_Floor` (`[E3 Scenario Synthesis]` dotted).
2. **Interactive HTML5 Camouflage & Rates-Cap View (`scripts/sync_html_explorers.py`):**
   * Expose an opt-in Municipal Rates-Cap & Spatial Camouflage inspection toggle in `docs/igwelfare_policy_mirage_explorer.html` (reading pre-exported declarative coefficients from YAML / `sync_html_explorers.py`, zero hardcoded JS magic numbers) so users can compare headline capped council rates against consolidated household rates + water fees + reopened reactive break-fix drag.
3. **Wave-Sequenced Resilience Integration into `Document 1D.md` (Deferred Until Characterization Feedback Settles):**
   * Once external/internal feedback on the resilience diagnosis and stabilization levers settles, add a focused section to `Document 1D.md` (*Te Kahui Waka Sequencing*) showing how `S1`–`S5` buffer rebuilding and provincial survival-floor anchoring sequence across the 13 waves without overloading `Documents 1A–1C`.

### Track C — Repository-Wide Test Scratch Isolation & Contract-Guard Hygiene
*Fast mechanical sweep (`< 10` minutes).*

1. **Audit All `99` Test Suites for `output/` or `tests/output/` Write Leakage:**
   * Write a static + runtime audit scanning `tests/test_*.m` for calls to plotting or `Write_CSV = true` ledger functions without an isolated `tempname()` `OutputDir` or `setappdata(0, 'IGW_OUTPUT_DIR', tmp_dir)` wrapper (following the pattern in `tests/test_mirror_hero_suite.m`).
   * Enforce the repository invariant that `run('tests/run_all_tests.m')` and standalone `test_*` invocations leave `git status --porcelain` empty while keeping all tracked `tests/output/` golden-master fixtures untouched (**never** delete `tests/output/`).
2. **Incremental Contract-Guard Cleanup:**
   * As solvers and ledgers are touched in Tracks A–B, strip remaining redundant `isstruct(Params)`, `isstruct(Opts)`, `isstruct(vfoptions)`, and defensive `exist(..., 'file')` checks on guaranteed repository contracts (`Ensure_Workbench_Initialized`, `Resolve_IGW_OutputDir`, `IGW_UI_Style`).

---

## 3. Guardrails Checklist for Incoming Sessions

* **MATLAB CLI Path on macOS `zsh` Non-Interactive Subshells:** Invoke `/Applications/MATLAB_R2026b.app/bin/matlab -batch "..."` directly (aliases in `~/.zshrc` do not expand inside `zsh /tmp/foo.sh`), and prefer MATLAB HG2 over Octave when regenerating tracked publication PNGs so in-canvas legends stay compact.
* **Shell-Safe File Generation:** Emit all `.py`, `.m`, and `.md` files strictly via single-quoted heredocs (`cat <<'EOF' > path` ... `EOF`); avoid `python3 -c '...'` wrappers and never place `!` inside double-quoted shell strings.
* **Zero Magic Numbers & Golden-Master Protection:** Keep all physical/institutional constants in profile YAML with automated literal-scanner coverage in unit tests, run `python3 scripts/normalize_artifacts.py` after intentional PNG updates, and run `python3 scripts/audit_doc_references.py` after any Markdown edit (`TOTAL ISSUES: 0`).
