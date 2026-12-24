# Multi-Wave Handoff: Unpriced Resilience Channel, `NDC`/`SDG` Stewardship, & 7-Shock Stress Tomography (`resilience-shocks`)

**Branch:** `resilience-shocks` (cut from `main` with `Enable_NDC` and Thirlwall BoP infrastructure merged)
**Target Deliverables:**
- **Code & Data (`Waves R1–R3`):** `profiles/*/sectors/resilience_and_shocks.yaml`, `src/data/Load_Resilience_And_Shock_Spec.m`, `src/ledgers/Compute_Resilience_Slack_And_SDG_Ledger.m`, `src/ledgers/Compute_Shock_Cascade_And_Ratchet_Ledger.m`, `src/ledgers/Eval_Resilience_Bellman_Tail_Check.m`, `plots/resilience_and_shocks/Plot_Doc1G_Resilience_Slack_And_Frontiers.m`, `plots/resilience_and_shocks/Plot_Doc1G_Decadal_Ratchet_And_OptionValue.m`, `SuiteOpts` hooks, and `USER_GUIDE.md`.
- **Monographs (`Waves R4–R6`):** `Document 1G.md` (policy/sustainability/Treaty audience), `Document 2R.md` (formal technical specification), `Document 4.md` (third canonical "Thick Number" governance application), `GLOSSARY.md` / `README.md` sync, and `python3 scripts/audit_doc_references.py` (`TOTAL ISSUES: 0`).
**Caution:** Don't be over-ambitious and try to deliver a wave in one fell swoop.  If the wave needs sub-waves to fit inside computational or output limits, please use subwaves.

---

## 1. Non-Negotiable Architectural & Repository Contracts

1. **Zero-ULP Pure-Economic Isolation:**
   - `Enable_Resilience` defaults to `false` in `SuiteOpts` (alongside `Enable_NDC = false` by default).
   - When `Enable_Resilience = false`, every existing steady-state (`SS0`, `SS1`, `SS2`), 60-year transition path, and exported audit table (`Tables 14–36`, local rates, regional retention, and Thirlwall diagnostics) must remain invariant to within `0-ULP` (`max |diff| < 1e-12`).
2. **Strict `1.0x` Bellman State-Space & Kronecker Invariance:**
   - `H1`–`H7` NEVER enter `n_z` via Cartesian Kronecker products. Per-age regional slices stay fixed at `[61, 7, 9, 7]` (`26,901` states; `726,327` states across `J = 27` cohorts per region).
   - **Macro/Regional Pulses:** Act through time-indexed `ParamPath` and `PricePath` trajectories (`t = 1...T`, `dt = 3` yrs).
   - **Household Scarring:** Acts through sparse, mass-conserving incidence operators pushing regional mass in `mu` across existing `a_grid` (`61`) and `h_grid` (`7`) rungs.
   - **Ex-Ante Precautionary Risk (Opt-In Referee Check):** Acts by reweighting off-diagonal left-tail transition hazards inside existing `pi_z` / `h` transition matrices (`1.0x` matrix size).
3. **Canonical Initialization & Zero Defensive Boilerplate:**
   - Every top-level script/ledger uses `Ensure_Workbench_Initialized`, `Resolve_IGW_OutputDir(Profile_ID)`, `IGW_UI_Style`, `igw_smart_incanvas_legend`, and `IGW_Log` directly—zero `if exist(..., 'file')` fallback ladders or `try/catch` wrappers around repository contracts.
   - Full dual-runtime compatibility across MATLAB (CUDA/CPU) and GNU Octave (`octave` fork of VFIToolkit).
4. **Cross-Twin Schema Parity & Inheritance:**
   - GNU Octave requires `addpath(fullfile(pwd, DIRNAME))`; `addpath(DIRNAME)` doesn't always do what's expected.
   - `NZ_GUiNZ2009` inherits from `NZ_Dunedin1972`; `FI_Peruskoulu1967` inherits from `FI_FBC1987` via `Inherits_From` in `profile.yaml` unless explicitly overridden.
   - Missing required keys in `resilience_and_shocks.yaml` must fail fast during validation.
5. **4-Tier Epistemic Discipline (`Zero-Tier-3` Floor):**
   - Strictly separate Tier 1/2 accounting, BoP, and actuarial balance-sheet mechanics from Tier 3 biophysical/ecological cascade gates so setting `Enable_Tier3_Cascades = false` isolates the `Zero-Tier-3` evidentiary floor.
6. **Zero Magic Numbers (YAML Data or Live Canonical Calculation Only):**
   - Do not invent, estimate, or pre-calculate numbers in your head, and never embed ad-hoc scalar multipliers or logistic/exponential curve-fits in `.m` code to approximate a solved trajectory.
   - **Empirical & Institutional Primitives:** Every external data anchor, threshold, or calibrated parameter must live in a validated `profiles/<Profile_ID>/*.yaml` file with a legible source comment.
   - **Derived & Equilibrium Quantities:** Every model-implied quantity (value functions, stationary distributions, transition paths, fiscal/actuarial multipliers) must be computed visibly at runtime by calling the repository's canonical VFI Toolkit / `UFHorz` solvers and pure accounting ledgers—never by writing a standalone miniature toy Bellman loop or hardcoded surrogate formula.

---

## 2. Theoretical Positioning (Why Unpriced Resilience Slack Matters)

1. **Beyond Hulten's Theorem Across Non-Market Modalities:** Extends Baqaee & Farhi (2019) second-order complementarity blow-ups (`u / (1 - u)` as capacity utilization `u -> 1`) out of static market input-output tables and across `IGWelfare`'s four native-unit planes (`Asset` in `NZD`, `Activity-Time` in `168.0 hr/wk`, `Nature` in `PJ`/`UN SEEA-EA`, `Innovation` in `kFTE`) without collapsing physical buffers into a 1D shadow-price nullspace (`ker H`).
2. **Resolving the Small-Country `NDC` Paradox:** Global IAMs (`DICE`, `REMIND`) make small-country mitigation look irrational because 0.17% of global emissions barely moves global temperature `Delta T`. In `IGWelfare`, domestic `NDC` strategy governs local absorptive slack: outsourcing `NDC1`/`NDC2` to off-balance-sheet offshore credits (`TP 26/01`, `NDC_Outflow_BNZD_t`) and steep-country monoculture exotic pine drains foreign exchange, tightens the Harrod-Thirlwall growth ceiling (`g_B`), and amplifies flood-slash/fire vulnerability (`H1`/`H3`), whereas closing `NDC` domestically via `CERF` (`e_N = 0.88`), conditioned compute (`phi_DC -> 1`), and `Taiao` native catchments simultaneously retires treaty debt and severs `~NZD 14B/yr` of imported oil exposure.
3. **The Transition Deferral Paradox (`H7 -> H1/H2/H3`):** Refusing a schedulable `H7` Treaty/Technology transition (e.g., continuing benthic bottom trawling instead of transitioning to selective harvesting/restorative aquaculture, or mining soil/catchment buffers) quietly strips natural-system resilience (`S_2`), trading a finite capital-adjustment cost for nonlinear ecological regime collapse (`H3`) when marine heatwaves, droughts, or cyclones hit.
4. **OLG Cohort Hysteresis vs. Representative-Agent Mean Reversion:** Unlike DSGE disaster models (`IMF DIGNAD`), shocks hitting low-slack households push cohorts across irreversible lifecycle cliffs (`Gates 1–4`, `i_c = 0` hardship corner, `20%` LVR gate, `Abroad` emigration), locking in 25-year ACC-style `OCL` remediation liabilities and treasury's observed `~10% GDP/decade` fiscal debt ratchet.

---

## 3. Formal Channel Specification: 5 Slack Stocks x 7 Orthogonal Shocks

### 3.1 Five Native-Unit Absorptive Slack / Autonomy Stocks `S_t in (0, 1]^5`

| Index | Slack Stock | Native-Unit Anchor in `IGWelfare` | `SS0` -> `SS2` Structural Shift (NZ Benchmark) |
| :--- | :--- | :--- | :--- |
| **`S_1`** | **Hard-Trunk Integrity** (`S_trunk`) | `Sector 4B` preventive renewal vs. deferred backlog (`Compute_Local_Rates_And_Infra_Dividend_Ledger.m`) | Backlog `60.0% -> 15.6%`; neutralizes `2.75x` break-fix emergency multiplier & insurance retreat |
| **`S_2`** | **Natural & Biophysical Basin** (`S_nat`) | `UN SEEA-EA` catchment, soil & marine benthic condition (`Taiao` hubs vs. pine monoculture / trawl pressure) | Rebuilds sponge catchments & marine nursery buffers; curbs slash, wildfire, drought & stock-collapse amplification |
| **`S_3`** | **Soft-Infra, Clinical & Civic Surge** (`S_care`) | `Sector 4A` staff freed from chronic remediation (`~65k`) + `79k FTE` Waring volunteers + Age-64 *kuia/koroua* care + 6 Civic Pillars | Expands offline community/clinical triage & mentoring buffer across `168.0 hr/wk` time budgets |
| **`S_4`** | **Exergy, Staple & Trade Autonomy** (`S_aut`) | Clean end-use share (`32% -> 78%+`), `mu_HVDC` headroom, `phi_DC` firming, `Mara Kai` food tables, `Sector 2` (`z_h`) export share | Cuts oil bill `~NZD 19.5B -> 5.5B/yr`; diversifies FX earnings & lowers Thirlwall arc import elasticity `pi_hat` |
| **`S_5`** | **Balance-Sheet Headroom** (`S_bal`) | Household distance from `Node 1–2` hardship/AHC squeeze & `20%` LVR cliff + Core Crown Debt (`% GDP`) & `NFA_to_GDP_t` | Vulnerable births `25.1% -> 1.5%–4.0%`, `Q_Akl -10.5%`, `E = 0.080` Youth Grant, Crown debt `21%–22% GDP` |

**Normalized Multiplicative Gate Operator:**
$$M_k(S_{k,t}) = \left( \frac{\epsilon_k + S_{k,t}}{\epsilon_k + S_{k,\text{ref}}} \right)^{-\gamma_k}, \quad M_k(S_{k,\text{ref}}) = 1$$
where $\epsilon_k > 0$ sets the queueing-pole margin near zero slack ($u \to 1$) and $\gamma_k \ge 0$ governs convexity (`gamma_k = 0` recovers linear/unamplified shocks).

### 3.2 Orthogonal 7-Shock Basis (`H1`–`H7`) & Cascade Matrix `Gamma_{m -> n}(S_t)`

1. **`H1` — Kinetic Physical Risk** *(seismic rupture, cyclonic deluge, hard-infra collapse)*: Destroys regional `Sector 4B` trunks and private housing/plant; triggers `2.75x` council break-fix surges, `Sector 3` construction crowd-out (`pi_NT_pp_t`), and insurance haircuts. Cascades into `H4` (hospital/freight paralysis) and `H6` (debt/collateral crunch) when `S_1` or `S_2` (exotic-pine slash) is low.
2. **`H2` — Hydrometeorological Drought** *(coincident pastoral drought + dry-year South Island hydro)*: Compresses `Sector 1` rural output while draining hydro lakes, saturating Cook Strait HVDC (`mu_HVDC > 0`), and forcing `0.45 * dry_share` fossil peaking (worsened when `phi_DC = 0`). Cascades into `H6` (FX drop + inflation) and `H7` (`NDC` thermal emissions breach) when `S_2` and `S_4` are low.
3. **`H3` — Biological / One Health** *(human pandemic, livestock FMD/biosecurity, marine/native species die-off, chronic endemic wasting)*: Inflicts acute or persistent multi-cohort `h`-capability decay, `Sector 1` export embargoes or trophic stock collapse, exotic-pine blight, and `168.0 hr/wk` Waring family-care surges. Cascades into `H4` (`Te Whatu Ora`/school collapse) and `H5`/`H6` when `S_2` and `S_3` are low.
4. **`H4` — Soft-Infrastructure & Service Collapse** *(health-system burnout, domestic warehouses/cold-chain, inter-island ferries, cyber/dispatch outage)*: Physical stock stays intact, but throughput seizes up via `Sector 4A` staff exit (`Abroad`), `Exits 1–2` triage failure, and `Sector 3` distribution markups. Cascades into `H3` (untreated morbidity becoming endemic) and `H6` (stagflationary bottlenecks + brain drain) when `S_3` and `S_4` are low.
5. **`H5` — Oceanic Isolation** *(maritime blockade/chokepoint on diesel, fertilizer, pharmaceuticals, grid spares, and physical export clearance)*: Combines `p_F_mult` fuel rationing, critical `NonEnergy_Imp_t` input starvation, and `Sector 5` (`1.2% -> 3.0% GDP`) maritime-security FX load. Cascades into `H4` (freight/clinical supply stall) and `H2`-like agricultural yield drops when `S_4` is low.
6. **`H6` — Financial & Balance-Sheet Risk** *(sovereign credit downgrade, `NZD` slide, stagflationary rate-property crunch, equity/KiwiSaver drawdown)*: Spikes `r_dom_t` spreads and `OCR` rates against falling `Q_reg` (`20%` LVR cliff, `z_l` leveraged land unwind) and retirement/saver equity losses. Cascades into `H4` via forced `Track 0B` fiscal austerity or distressed `Sector 4B` privatization (`-24%` monopoly markup drag) when `S_5` is low.
7. **`H7` — Transition: Treaty & Technology** *(`NDC1`/`NDC2` offshore settlement bills, `CBAM`/FTA environmental & bottom-trawling rules, synthetic protein substitution, AI/unconditioned DC dislocation)*: Triggers `NDC_Outflow_BNZD_t` FX bleed (`Enable_NDC = true`), `Pi_trade_S1` market-access penalties, and legacy quota/pine/land stranding; deferring `H7` degrades `S_2` and `S_4`, amplifying future `H1`, `H2`, `H3`, and `H6` shocks.

---

## 4. Six-Wave Execution Tracker

- [x] **Wave R1 — Schema, Calibration & Loader (`src/data/`, `profiles/`, `tests/`):**
  - `profiles/NZ_Dunedin1972/sectors/resilience_and_shocks.yaml`
  - `profiles/FI_FBC1987/sectors/resilience_and_shocks.yaml`
  - `src/data/Load_Resilience_And_Shock_Spec.m` (returns `Spec` with `.Slack`, `.Shocks`, `.Reg_Incidence_7x4`, `.Reg_Incidence_7xR`, `.Gamma0_7x7`, `.Cascade_SpectralRadius`, `.Resolvent_SS0_7x7`, `.Treaty_SDG`, `.Eval_Gate_Fn`, `.M_Gate_SS0_5`, `.M_Gate_SS1_5`, `.M_Gate_SS2_5`, `.Shock_Table`, `.Digest`)
  - `tests/test_resilience_shock_spec.m` (`[PASS]` across all 4 NZ/FI profiles, 5-reg strictly positive `rho_s = v_RS / v_RN` rural rollup conservation, and `0-ULP` baseline invariance).
- [x] **Wave R2 — Pure-Accounting Resilience, Reverse-Frontier & Ratchet Ledgers (`src/ledgers/`):**
  - `src/ledgers/Compute_Resilience_Slack_And_SDG_Ledger.m` -> `Table37_Resilience_Slack_And_SDG_Audit_*.csv`
  - `src/ledgers/Compute_Shock_Cascade_And_Ratchet_Ledger.m` (Modes A, B, C; `T = 25` 75-yr ratchet window) -> `Table38_H1_H7_Impulse_Decomposition_*.csv`, `Table39_Reverse_Stress_Frontiers_*.csv`, `Table40_Decadal_Ratchet_And_OptionValue_*.csv`
  - `src/ledgers/Eval_Resilience_Bellman_Tail_Check.m` -> `Table41_Resilience_Bellman_Precautionary_Check_*.csv`
- [x] **Wave R3 — Publication Figures, `SuiteOpts` Wiring & `USER_GUIDE.md` (`plots/`, root):**
  - `plots/resilience_and_shocks/Plot_Doc1G_Resilience_Slack_And_Frontiers.m`
  - `plots/resilience_and_shocks/Plot_Doc1G_Decadal_Ratchet_And_OptionValue.m`
  - Reentrant `SuiteOpts` integration (`Enable_Resilience`, `Enable_Tier3_Cascades`, `Enable_Bellman_Tail_Feedback`) + `USER_GUIDE.md`.
- [x] **Wave R4 — `Document 1G.md` (*Sustainability, Treaty Obligations, & All-Hazards Economic Resilience*):**
  - Complete policy/sustainability monograph answering `SDG`, `NDC`, *Te Tiriti*, primary-sector transition (forestry/fisheries/ag), and decadal debt-ratchet questions across `NZ_Dunedin1972` and `FI_FBC1987`.
- [x] **Wave R5 — `Document 2R.md` (*Technical Specification: Unpriced Resilience Slack, Orthogonal Shock Physics, & Stress Tomography*):**
  - Formal equations, literature positioning, $O(1)$ Kronecker proofs, reverse stress-test solver specification, and `Zero-Tier-3` bounds.
- [x] **Wave R6 — `Document 4.md` Third Canonical Thick-Number Application & Pan-Suite Audit:**
  - Add canonical application #3 (*Thin Scalar Risk/Carbon Accounting vs. Thick Multi-Plane Resilience Tomography*) to `Document 4.md`, update `README.md` & `GLOSSARY.md`, and clear `python3 scripts/audit_doc_references.py` to `TOTAL ISSUES: 0`.
