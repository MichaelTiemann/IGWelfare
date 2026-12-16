# Technical Specification: Unpriced Resilience Slack, Orthogonal Shock Physics, and Stress Tomography

**Document 2R: Formal Equations, `0-ULP` & `1.0x` State-Space Invariants, Sub-Critical Cascade Resolvent, Bisection Stress Frontiers, 75-Year Decadal Ratchet (`ROV`), and Precautionary 5D Bellman Check**

**Author:** Michael Tiemann (`mdtiemann@gmail.com`)  
**Date:** December 2026 | **Code & Replication Repository:** [github.com/MichaelTiemann/IGWelfare](https://github.com/MichaelTiemann/IGWelfare)

**Companion Suite Navigation:** [Document 1A (Master Monograph)](./Document%201A.md) | [Document 1G (All-Hazards Resilience)](./Document%201G.md) | [Document 2 (Technical Overview)](./Document%202.md) | [Document 2C (Model Architecture)](./Document%202C.md) | [Document 2T (State-Constrained Theorems)](./Document%202T.md) | [Document 3 (Leaving Our Silos)](./Document%203.md) | [Document 4 (Thick Numbers Governance)](./Document%204.md)

**Disclaimer:** No people nor organizations mentioned herein have endorsed this work unless stated otherwise. This is the work of the author, and all errors and omissions are his alone.

---

## Executive Summary & Broad-Circulation Abstract

*A formal reference specification for Quantitative Macroeconomists, Computational Numerical Engineers, Actuarial & Risk Modelers, Climate/`NDC` Analysts, and Replication Auditors*

> **Before You Dive In (Premise & Goal — Exact Numerical & Structural Guarantees):**
> * **What we presume you already accept:** You have read the policy and stewardship findings in [Document 1G](./Document%201G.md) and know `IGWelfare`'s core Overlapping Generations (`OLG`) and four-plane accounting architecture from [Document 2C](./Document%202C.md) and [Document 2T](./Document%202T.md).
> * **What this document delivers:** The complete mathematical, algorithmic, and schema specification for the `resilience-shocks` suite (`Waves R1–R3`, exporting `Tables 37–41` and `Fig_Doc1G_*`), including exact `0-ULP` baseline isolation proofs (`max |diff| < 1e-12`), `1.0x` Bellman state-space preservation (`[61, 7, 9, 7]` per age-region slice), queueing-pole gate operators $`M_k(S_k)`$, Leontief-Neumann cascade resolvents $`(\mathbf{I}_7 - \mathbf{\Gamma}(S_t))^{-1}`$, bisection reverse stress-test solvers across rays `H1`–`H9`, 75-year (`25 x 3-yr`) decadal debt-ratchet and Real-Option Value (`ROV`) accounting, and the opt-in precautionary 5D Bellman tail-risk check.
> * **Clear-water routing:** Need the policy, *Te Tiriti*, `NDC`/`SDG`, and primary-sector transition synthesis? See [Document 1G](./Document%201G.md). Need the canonical Thick-Numbers governance comparison? Go to [Document 4](./Document%204.md).

**Document 2R** specifies the formal mathematical and computational contracts implemented across `profiles/*/sectors/resilience_and_shocks.yaml`, `src/data/Load_Resilience_And_Shock_Spec.m`, `src/ledgers/Compute_Resilience_Slack_And_SDG_Ledger.m`, `src/ledgers/Compute_Shock_Cascade_And_Ratchet_Ledger.m`, `src/ledgers/Eval_Resilience_Bellman_Tail_Check.m`, and `plots/Plot_Doc1G_*.m` (producing `Tables 37–41`).

The specification enforces five hard engineering invariants:

1. **Strict `0-ULP` Pure-Economic Isolation:** With `Enable_Resilience = false` and `Enable_NDC = false` by default in `SuiteOpts`, every baseline steady state (`SS0`, `SS1`, `SS2`), transition trajectory, and audit table (`Tables 14–36`, local rates, regional retention, and Thirlwall diagnostics) remains identical to machine precision (`max |diff| < 1e-12`).
2. **Strict `1.0x` Bellman State-Space & Kronecker Invariance:** Shock rays `H1`–`H9` and cascade couplings **never** expand `n_z` via Cartesian Kronecker products. Per-age regional slices stay fixed at `[61, 7, 9, 7]` (`26,901` states per age-region slice; `726,327` across `J = 27` cohorts per region). Macro/regional shocks act via `ParamPath` and `PricePath` (`t = 1 \dots T`, `dt = 3` yrs); household scarring acts via sparse, mass-conserving incidence operators across existing `a_grid` (`61`) and `h_grid` (`7`) rungs; and precautionary tail risk acts by reweighting off-diagonal left-tail transitions inside existing `pi_z` / `h` matrices (`1.0x` size).
3. **Four-Tier Epistemic Separation & `Zero-Tier-3` Floor:** Tiers 1–2 (national accounts, `Harrod-Thirlwall` BoP, `2.75x` council break-fix, 25-year `OCL` cohort scarring, and direct slack-gated impulses) are cleanly separated from Tier 3 (`Gamma` cross-hazard cascades; toggleable via `Enable_Tier3_Cascades`) and Tier 4 (deep Knightian uncertainty evaluated solely via reverse stress-test frontiers `H1`–`H9` rather than subjective point probabilities).
4. **Zero Defensive Boilerplate & Dual MATLAB/Octave Parity:** Top-level scripts/ledgers call `Ensure_Workbench_Initialized`, `Resolve_IGW_OutputDir`, `IGW_UI_Style`, `igw_smart_incanvas_legend`, and `IGW_Log` directly without `exist(...)` fallback ladders or `try/catch` wrappers, using `addpath(fullfile(pwd, DIRNAME))` for Octave path parity and fail-fast YAML schema validation.
5. **Zero Magic Numbers:** All empirical anchors and calibrated parameters reside in validated `profiles/<Profile_ID>/sectors/resilience_and_shocks.yaml` files with source comments, while all derived equilibrium, cascade, stress-frontier, ratchet, and Bellman quantities are computed at runtime rather than approximated by hardcoded curves or toy Bellman loops.

---

## 1. Architectural Invariants, `0-ULP` Isolation, and `1.0x` State-Space Preservation

### 1.1 Pure-Economic Isolation Contract (`Enable_Resilience = false`)

When `SuiteOpts.Enable_Resilience` is `false` (the default), the resilience loader returns a passive specification handle and every downstream fiscal, OLG, local-rate, regional-retention, and Balance-of-Payments solver executes its pre-resilience code path without modification. Let $`\Theta_{\mathrm{base}}`$ denote any output vector or matrix produced by the baseline engine and $`\Theta_{\mathrm{resil}}(\mathrm{Enable\_Resilience}=\mathrm{false})`$ denote the corresponding quantity when the resilience module is loaded in inactive mode. The suite enforces:

$$
\max_{i} \left\vert \Theta_{\mathrm{resil},i}(\mathrm{false}) - \Theta_{\mathrm{base},i} \right\vert < 10^{-12}
$$

across all steady states (`SS0`, `SS1`, `SS2`), 60-year transition paths (`dt = 3` yrs), and exported audit tables (`Tables 14–36`).

### 1.2 Why Shock Rays `H1`–`H9` Never Inflate the 5D Bellman State Space

A naive extension of a heterogeneous-agent `OLG` model to seven orthogonal shocks (`H1`–`H7`) plus compound rays (`H8`, `H9`) would append shock-regime indicators onto the exogenous shock grid `n_z`, multiplying the Markov transition matrix and value-function arrays by `7x` to `9x`—an immediate memory and runtime blowout across `J = 27` cohorts and multiple regions.

`IGWelfare` preserves exact `1.0x` state-space dimensionality by routing each channel through its structurally native operator:

* **Per-Age Regional Slice Shape:** Remains strictly `[n_a, n_h, n_z, n_other] = [61, 7, 9, 7]` (`26,901` states per age-region slice; `726,327` states across `J = 27` cohorts).
* **Macro & Regional Pulse Trajectory (`ParamPath`, `PricePath`):** Aggregate and regional shocks (`H1`–`H7`) map onto time-indexed paths `t = 1 \dots T` (`dt = 3` yrs) affecting factor prices, sovereign spreads, housing valuation `Q_reg`, energy/import terms, and regional output incidence without enlarging `n_z`.
* **Mass-Conserving Household Scarring Operator:** Cohort displacement across `a_grid` (`61` points) and `h_grid` (`7` points) is applied via a sparse, column-stochastic (mass-conserving) redistribution matrix $`\mathbf{P}_{\mathrm{scar}}`$ (`1^T \mathbf{P}_{\mathrm{scar}} \mu = 1^T \mu`) that captures `i_c = 0` hardship transitions and multi-decade `OCL` capability scarring while keeping total cohort mass invariant.
* **Ex-Ante Precautionary Tail Reweighting (`Eval_Resilience_Bellman_Tail_Check.m`):** Instead of adding states, `Enable_Bellman_Tail_Feedback = true` reweights off-diagonal left-tail entries of the existing capability/idiosyncratic transition kernels (`pi_z` and `h` transitions) while preserving row-stochasticity ($\sum_j \tilde{\pi}_{ij}(p) = 1$) and exact `[61, 7, 9, 7]` array dimensions.

---

## 2. Native-Unit Slack Stocks (`S1`–`S5`), Queueing-Pole Gates $`M_k(S_k)`$, and `SDG`/`NDC` Audit (`Table 37`)

### 2.1 Five Slack Stocks and Normalized Queueing-Convexity Gate Operator

Each regime $`r`$ (and each transition step $`t`$) is characterized by five native-unit absorptive slack / autonomy stocks:

$$
\mathbf{S}_t = \left( S_{1,t}, S_{2,t}, S_{3,t}, S_{4,t}, S_{5,t} \right) \in (0, 1\rbrack^5
$$

corresponding to:
1. $`S_1`$: **Hard-Trunk Integrity** (`1 - Backlog_S4B`, anchored to `Sector 4B` preventive renewal vs. deferred backlog, where reactive break-fix carries a `2.75x` cost multiplier).
2. $`S_2`$: **Natural & Biophysical Basin** (`UN SEEA-EA` watershed sponge, soil, and marine benthic nursery health, adjusted for steep-country exotic-pine slash drag, benthic bottom-trawl pressure, and `Taiao` / regenerative restoration).
3. $`S_3`$: **Soft-Infra, Clinical & Civic Surge** (`Sector 4A` clinical/education capacity freed from chronic remediation plus unpaid Waring family/volunteer care surge capacity and six-pillar civic institutions).
4. $`S_4`$: **Exergy, Staple & Trade Autonomy** (clean domestic end-use energy share, `mu_HVDC` transmission headroom, demand-conditioned compute firming $`\phi_{\mathrm{DC}}`$, staple food resilience, and `Sector 2` `z_h` export/FX diversification, less offshore-`NDC` FX drain).
5. $`S_5`$: **Balance-Sheet Headroom** (household distance from `Node 1–2` `AHC` hardship and `20%` LVR cliffs, youth capital cushion `E`, and sovereign net debt / `NFA` headroom).

For each slack index $`k \in \lbrace 1, 2, 3, 4, 5 \rbrace`$, given queueing-pole margin $`\epsilon_k > 0`$, convexity exponent $`\gamma_k \ge 0`$, and reference slack $`S_{k,\mathrm{ref}} \in (0, 1\rbrack`$ (anchored to `S_SS0_Init_5` in `Table 37` so $`M_k(S_{k,\mathrm{ref}}) = 1`$), the multiplicative gate operator is:

$$
M_k(S_{k,t}) = \left( \frac{\epsilon_k + S_{k,t}}{\epsilon_k + S_{k,\mathrm{ref}}} \right)^{-\gamma_k}, \qquad M_k(S_{k,\mathrm{ref}}) = 1
$$

Setting $`\gamma_k = 0`$ recovers unamplified/linear shock scaling; positive $`\gamma_k > 0`$ captures Baqaee-Farhi second-order complementarity and queueing-pole blow-up as $`S_{k,t}`$ erodes toward zero, bounded smoothly by $`\epsilon_k > 0`$.

### 2.2 `BaqaeeFarhi_Util_Pressure`, `NDC` Offshore `PV2%`, and `SDG_Composite_Resilience_Score` (`Table 37`)

`Compute_Resilience_Slack_And_SDG_Ledger.m` exports `Table37_Resilience_Slack_And_SDG_Audit_<Profile_ID>.csv` across the six regimes `R1`–`R6`:
* **Baqaee-Farhi Utilization Pressure (`BaqaeeFarhi_Util_Pressure`):** Aggregates slack-complementarity tension $`u_k / (1 - u_k)`$ across active slack channels ($`u_k = 1 - S_k`$), rising from `1.161` in `R1_SS0` and `1.485` in `R2_Offshore_NDC_Pine_Monoculture` down to `0.239` in `R5_SS2_Domestic_Exergy_NoTaiao` and `0.161` in `R6_SS2_Full_Compact_Taiao_Treaty` (`NZ_Dunedin1972`).
* **Expected Annual GDP & Fiscal Losses (`Exp_Annual_GDP_Loss_*`, `Exp_Annual_Fiscal_*`, `Tier3_Cascade_Fiscal_Wedge_PctGDP`):** Combines shock arrival weights, slack gates $`M_k(S_k)`$, and—when `Enable_Tier3_Cascades = true`—the Leontief-Neumann cascade resolvent (`Tier3_Cascade_Fiscal_Wedge_PctGDP = Exp_Annual_Fiscal_Total_PctGDP - Exp_Annual_Fiscal_Direct_PctGDP`). Setting `Enable_Tier3_Cascades = false` isolates the `Zero-Tier-3` direct floor.
* **`NDC` Cumulative Gap & Offshore `PV2%` (`NDC_2035_CumGap_MtCO2e`, `NDC_Offshore_PV2pct_BCurr`):** Maps residual 2026–2035 `NDC1`/`NDC2` emissions shortfalls (`Mt CO2-e`) into discounted present-value (`2%/yr` real `PV2%`) external settlement exposure in currency billions (`B NZD` for NZ twins; `B EUR` for FI twins).
* **`SDG_Composite_Resilience_Score`:** Composite `[0, 100]` resilience score integrating physical/infrastructure slack, ecological/benthic stewardship (`Benthic_Trawl_Exposure_Share`), `NDC` domestic closure, Treaty asset security (`Treaty_Asset_Vuln_Idx`), and household hardship protection.

---

## 3. Orthogonal 7-Shock Basis (`H1`–`H7`), Sub-Critical Cascade Resolvent, and `Table 38`

### 3.1 Basis Shocks and Regional Incidence (`5-Region` to `4-Region Rural` Rollup)

The seven orthogonal unit shocks (`H1`–`H7`) are indexed by $`m \in \lbrace 1, \dots, 7 \rbrace`$:
* `H1`: `H1_Kinetic_Physical`
* `H2`: `H2_Hydrometeorological_Drought`
* `H3`: `H3_Biological_OneHealth`
* `H4`: `H4_SoftInfra_Service_Collapse`
* `H5`: `H5_Oceanic_Isolation`
* `H6`: `H6_Financial_BalanceSheet`
* `H7`: `H7_Transition_Treaty_Tech`

For each shock $`m`$, a 4-element incidence vector $`\mathbf{w}^{(m)}_4 = (w^{(m)}_{\mathrm{Rur}}, w^{(m)}_{\mathrm{Sml}}, w^{(m)}_{\mathrm{Lrg}}, w^{(m)}_{\mathrm{Akl}})`$ governs regional exposure across canonical 4-Region `Rural`, `Small`, `Large`, and `Auckland`. When operating on the 5-region grid (`Rural_North`, `Rural_South`, `Small`, `Large`, `Auckland`), `Rural` splits into `Rural_North` and `Rural_South` using strictly positive relative weight $`\rho_s = \mathrm{Rural\_South\_Rel\_Weight\_7}(m) > 0`$ so rural rollup aggregates are conserved identically across 4-region and 5-region runs.

### 3.2 Sub-Critical Cascade Coupling Matrix $`\mathbf{\Gamma}(\mathbf{S}_t)`$ and Resolvent

Let $`\mathbf{d}_t \in \mathbb{R}^7_{\ge 0}`$ denote the direct slack-gated shock vector at slack state $`\mathbf{S}_t`$. Under Tier-3 cascade coupling (`Enable_Tier3_Cascades = true`), off-diagonal contagion between shock $`m`$ and downstream channel $`n`$ is governed by the `7x7` coupling matrix $`\mathbf{\Gamma}(\mathbf{S}_t)`$ (with zero diagonal or self-damped entries calibrated in `resilience_and_shocks.yaml` and modulated by slack deficits). Provided the spectral radius satisfies:

$$
\rho\left( \mathbf{\Gamma}(\mathbf{S}_t) \right) < 1
$$

the Neumann series converges to the exact cascade resolvent:

$$
\mathbf{c}_t = \left( \mathbf{I}_7 - \mathbf{\Gamma}(\mathbf{S}_t) \right)^{-1} \mathbf{d}_t = \sum_{q=0}^{\infty} \mathbf{\Gamma}(\mathbf{S}_t)^q \mathbf{d}_t
$$

In `Table 37` and `Table 38`, `Cascade_Spectral_Radius` reports $`\rho(\mathbf{\Gamma})`$ (`0.496` in NZ `R1_SS0`, `0.588` in degraded `R2`, and `0.246` in `R6_SS2`), confirming strict sub-criticality ($`\rho < 1`$) across all regimes. `Compute_Shock_Cascade_And_Ratchet_Ledger.m` exports `Table38_H1_H7_Impulse_Decomposition_<Profile_ID>.csv` (Mode A), reporting for each regime (`SS0_StatusQuo`, `SS1_Phase1`, `SS2_Compact`) and shock (`H1`–`H7`): `Direct_Slack_Gate`, `Recovery_HalfLife_Yrs`, `Direct_GDP_Hit_Pct`, `Cascaded_GDP_Hit_Pct`, `Direct_Fiscal_PctGDP`, `Cascaded_Fiscal_PctGDP`, `Tier3_Cascade_Fiscal_Wedge_PctGDP`, `Induced_25Yr_OCL_PctGDP`, `Cum_PV2pct_GDP_Loss_PctYr`, `S4B_BreakFix_Surge_Pct`, `S1_Primary_Export_Hit_Pct`, `S2_Knowledge_Hit_Pct`, `Waring_Care_Surge_HrWk`, `Cohort_Hardship_Push_pp`, `Housing_Q_Haircut_Pct`, `Sov_Spread_Jump_bps`, `Rural_GDP_Hit_Pct`, and `Primate_Metro_GDP_Hit_Pct`.
---

## 4. Mode B: Bisection Reverse Stress-Test Survival Frontiers (`H1`–`H9`, `Table 39`)

### 4.1 Nine Stress Rays (`H1`–`H7` Basis + `H8`–`H9` Compound Polycrisis Rays)

To evaluate Tier-4 deep Knightian tail resilience without assuming subjective point probabilities for extreme events, Mode B of `Compute_Shock_Cascade_And_Ratchet_Ledger.m` defines a `9 x 7` ray matrix $`\mathbf{R} \in \mathbb{R}^{9 \times 7}_{\ge 0}`$:

* **Rays `H1`–`H7`:** The `7 x 7` identity basis $`\mathbf{I}_7`$, testing each orthogonal hazard independently.
* **Ray `H8` (`H8_Compound_Climate_Bio_Supply`):** Arrival-weighted compound ray across physical-climate-biological channels (`H1`–`H3`), normalized to unit `L1` arrival weight.
* **Ray `H9` (`H9_AllHazards_ArrivalWeighted_Polycrisis`):** Arrival-weighted simultaneous polycrisis ray spanning all seven channels (`H1`–`H7`).

### 4.2 60-Step Bisection Solver for `AMBER` and `RED` Breaking-Point Multiples

For any slack vector $`\mathbf{S}`$, ray $`\mathbf{r} \in \mathbb{R}^7_{\ge 0}`$, scalar shock multiple $`\lambda \ge 0`$, and cascade toggle `Enable_Tier3_Cascades`, let $`F(\lambda; \mathbf{S}, \mathbf{r})`$ denote the induced acute fiscal shock burden (`% GDP`) and $`H(\lambda; \mathbf{S}, \mathbf{r})`$ denote the induced `i_c = 0` cohort hardship surge (`pp`). Given statutory `RED` breaking limits $`(F_{\mathrm{RED}}, H_{\mathrm{RED}})`$ and `AMBER` auto-remedy ratio $`\alpha_{\mathrm{AMBER}} \in (0, 1)`$, `bisect_rays` solves for the exact continuous breaking-point multiples on $`\lambda \in \lbrack 0, 30.0 \rbrack`$ via 60-step bisection (`tolerance < 1e-15`):

$$
\lambda^{\ast}_{\mathrm{RED}}(\mathbf{S}, \mathbf{r}) = \min \left\lbrace \lambda_{\mathrm{RED,FISCAL}}(\mathbf{S}, \mathbf{r}), \, \lambda_{\mathrm{RED,HARDSHIP}}(\mathbf{S}, \mathbf{r}) \right\rbrace
$$

$$
\lambda^{\ast}_{\mathrm{AMBER}}(\mathbf{S}, \mathbf{r}) = \min \left\lbrace \lambda_{\mathrm{AMBER,FISCAL}}(\mathbf{S}, \mathbf{r}), \, \lambda_{\mathrm{AMBER,HARDSHIP}}(\mathbf{S}, \mathbf{r}) \right\rbrace
$$

The solver records the active `Binding_Margin` (`Cohort_Hardship` vs. `Fiscal_Capacity`) for both `SS0` and `SS2`, evaluates the `Zero-Tier-3` frontier $`\lambda^{\ast}_{\mathrm{RED,SS2,ZT3}}`$ by setting `Enable_Tier3_Cascades = false`, and reports the dimensionless expansion ratio $`\lambda^{\ast}_{\mathrm{RED,SS2}} / \lambda^{\ast}_{\mathrm{RED,SS0}}`$ in `Table39_Reverse_Stress_Frontiers_<Profile_ID>.csv`.

Across both `NZ_Dunedin1972` and `FI_FBC1987`, `Cohort_Hardship` is the binding margin on all nine rays—confirming that heterogeneous household hardship cliffs break well before sovereign bond markets close.

---

## 5. Mode C: 75-Year Decadal Debt Ratchet and Real-Option Value (`Table 40`)

### 5.1 Anchored Unshocked Trajectories and Decadal Multi-Hazard Pulses

Mode C of `Compute_Shock_Cascade_And_Ratchet_Ledger.m` simulates a `T = 25` step horizon (`75` years at `dt = 3` yrs, `2025–2097`) comparing `SS0` drift against the `SS0 -> SS1 -> SS2` transition. Unshocked sovereign debt (`Debt_PctGDP_*_Unshocked`) and certainty-equivalent welfare (`CE_Pct_*_Unshocked`) are anchored directly to `Fiscal_Baseline`, `Solve_Dynamic_Surplus_Portfolio_GE`, and `Compute_Divergence_Trajectory_Ledger`—zero hardcoded surrogate curves.

At each decadal shock arrival step (`Decadal_Shock_Arrival = 1`, calibrated to `Historical_Decadal_Shock_PctGDP = 0.100` from NZ Treasury *He Tirohanga Mokopuna 2025* [Ref 1]):
1. **Slack-Gated Fiscal Pulse:** The wave shock $`\Delta B_t`$ scales inversely with current slack $`\mathbf{S}_t`$ through $`M_k(S_{k,t})`$ and (when `Enable_Tier3_Cascades = true`) the cascade resolvent $`(\mathbf{I}_7 - \mathbf{\Gamma}(\mathbf{S}_t))^{-1}`$.
2. **Overlapping 25-Year `OCL` Scarring Overhang:** Each shock adds a decaying 25-year ACC-style cohort-scarring liability (`Active_OCL_Scarring_*_PctGDP`), which stacks across waves in `SS0` (`9.74%–10.89%` of GDP) while remaining bounded below `2.85%` of GDP in `SS2`.
3. **Endogenous Slack Erosion vs. Stabilization:** In `SS0`, unrecovered shocks erode mean slack (`0.400 -> 0.276` in NZ), causing debt to ratchet from `228.3%` (unshocked) to `394.1%` of GDP (`+165.8 pp` ratchet wedge; `206.6% -> 291.2%` in Finland). In `SS2`, rising slack (`0.400 -> 0.844`) and automatic fiscal stabilizers retire each temporary emergency debt bulge completely (`16.4%` unshocked vs. `16.4%` shocked in NZ; `40.9%` vs. `40.9%` in Finland).

### 5.2 Real-Option Value (`ROV`) and `Zero-Tier-3` Floor Equations

Let $`\Delta \mathrm{CE}^{\mathrm{drag}}_{\mathrm{SS0},t}`$ and $`\Delta \mathrm{CE}^{\mathrm{drag}}_{\mathrm{SS2},t}`$ denote the shock-induced certainty-equivalent welfare drag (`pp CE`) at step $`t`$, and let $`d_t = (1 + r_{\mathrm{SRTP}})^{-t \cdot \mathrm{dt}}`$ denote the `2%/yr` real social rate of time preference (`SRTP`) discount factor. The flow option value, discounted mean `ROV` (`pp CE`), and present-value avoided macro/fiscal destruction (`B` local currency) are:

$$
\mathrm{ROV}^{\mathrm{flow}}_t = \Delta \mathrm{CE}^{\mathrm{drag}}_{\mathrm{SS0},t} - \Delta \mathrm{CE}^{\mathrm{drag}}_{\mathrm{SS2},t}
$$

$$
\overline{\mathrm{ROV}}_{\mathrm{CE}} = \frac{\sum_{t=1}^{T} d_t \, \mathrm{ROV}^{\mathrm{flow}}_t}{\sum_{t=1}^{T} d_t}, \qquad \mathrm{ROV}_{\mathrm{PV2}} = \mathrm{dt} \sum_{t=1}^{T} d_t \left( \frac{\mathrm{ROV}^{\mathrm{flow}}_t}{100} \cdot \mathrm{GDP}_t \right)
$$

Running the identical loop with `Enable_Tier3_Cascades = false` yields the `Zero-Tier-3` evidentiary floor (`NZ_Dunedin1972`: `ROV = 6.42 pp CE` / `NZD 1,077.3B`, `ZT3 = 2.16 pp CE` / `NZD 362.3B`; `FI_FBC1987`: `ROV = 4.27 pp CE` / `EUR 463.8B`, `ZT3 = 1.54 pp CE` / `EUR 167.1B`), exported to `Table40_Decadal_Ratchet_And_OptionValue_<Profile_ID>.csv`.

---

## 6. Opt-In Precautionary 5D Bellman Tail-Risk Referee Check (`Table 41`)

### 6.1 Exact $`O(1)`$-Kronecker Left-Tail Reweighting on the VFI Toolkit Manifold

`Eval_Resilience_Bellman_Tail_Check.m` executes the authentic VFI Toolkit 5D Experience-Asset Bellman pipeline (`Solve_VFI_PhaseSplit`, `ReturnFn_SpatialHH`, `HumanCapital_Lifecycle_aprimeFn`, `Precompute_HH_StationaryCache`, `PushForward_HH_Dist`, and `Build_IntergenTransitionMatrix`) across six benchmark cases (`B0`–`B5`) without adding a single state variable.

Given each region's baseline `[n_z x n_z]` Rouwenhorst productivity transition matrix $`\mathbf{\Pi}_{z,0}`$ and a regime-specific left-tail down-jump hazard $`p \in \lbrack 0, 1 )`$ (anchored to `Bellman_Tail_DownJump_SS0` and scaled by the regime's slack gate), the perturbed transition matrix is:

$$
\mathbf{\Pi}_z(p) = (1 - p) \, \mathbf{\Pi}_{z,0} + p \, \mathbf{D}_{\mathrm{left}}, \qquad \mathbf{\Pi}_z(p) \, \mathbf{1} = \mathbf{1}
$$

where $`\mathbf{D}_{\mathrm{left}}`$ is a row-stochastic left-tail shift matrix concentrating probability mass onto lower productivity rungs.

* **Exact `1.0x` State-Space Ratio:** Canonical production grids preserve `[61, 7, 9, 7] = 26,901` states per age-region slice (`726,327` states per region across `J = 27` cohorts at `dt = 3`) with Kronecker expansion ratio identically `1.0`. (`Grid_Mode = 'compact'` provides fast 4-region CPU/Octave sweeps at `dt = 3`, `J = 27`, `n_z = 7`; `Grid_Mode = 'canonical'` runs the full `[61, 7, 9, 7]` GPU/cluster grid.)
* **Exact `0-ULP` Reduction (`p = 0`):** When `Enable_Bellman_Tail_Feedback = false` (`B0` and `B4`), $`\mathbf{\Pi}_z(0) = \mathbf{\Pi}_{z,0}`$ identically, producing `0-ULP` drift against the unperturbed baseline value function `V` and stationary distribution `StatDist`.
* **Exported Audit Table:** `Table41_Resilience_Bellman_Precautionary_Check_<Profile_ID>.csv` reports `Tail_DownJump_Hazard_p`, `Tail_Induced_Asset_Shift_Pct`, `Abroad_Emigration_Pct`, and `Welfare_CE_vs_B0_Pct` across `B0`–`B5`.

---

## 7. Schema Validation, Cross-Twin Inheritance, Spatial Commutation, and Plot Contracts

### 7.1 Cross-Twin Inheritance & Fail-Fast YAML Validation (`Load_Resilience_And_Shock_Spec.m`)

`Load_Resilience_And_Shock_Spec(DataSpecOrID)` resolves `profiles/<Profile_ID>/sectors/resilience_and_shocks.yaml` using deterministic inheritance:
1. Check `<Profile_ID>/sectors/resilience_and_shocks.yaml`.
2. If absent, follow `Inherits_From` / `Parent_Profile_ID` (so `NZ_GUiNZ2009` inherits `NZ_Dunedin1972` and `FI_Peruskoulu1967` inherits `FI_FBC1987` unless explicitly overridden).
3. Fail fast on any missing required YAML key, non-positive queueing pole $`\epsilon_k \le 0`$, negative convexity $`\gamma_k < 0`$, or super-critical cascade spectral radius $`\rho(\mathbf{\Gamma}) \ge 1`$.
4. Compute a deterministic MD5 `Spec.Digest` for replication auditing.

### 7.2 Exact 5-Region to 4-Region Spatial Commutation (`< 1e-13`)

In both `Compute_Resilience_Slack_And_SDG_Ledger.m` and `Compute_Shock_Cascade_And_Ratchet_Ledger.m`, 5-region (`Rural_North`, `Rural_South`, `Small`, `Large`, `Auckland`) slack stocks and shock incidences preserve exact population-weighted national means and commute with `Aggregate_Rural_Regions(..., 'mean4', 2)` to within `< 1e-13`, verified by `tests/test_resilience_shock_spec.m` across all four NZ/FI profiles.

### 7.3 Publication Figure Contracts (`plots/Plot_Doc1G_*.m`)

Two publication-grade plot modules consume `Tables 37–41` via `Resolve_IGW_OutputDir(Profile_ID)`, `IGW_UI_Style`, and `igw_smart_incanvas_legend` (sans-serif `'Helvetica'`/`'Arial'` typography across MATLAB and GNU Octave):

* `plots/Plot_Doc1G_Resilience_Slack_And_Frontiers.m` -> `output/<Profile_ID>/Fig_Doc1G_Resilience_Slack_And_Frontiers_<AnchorTag>.png`
* `plots/Plot_Doc1G_Decadal_Ratchet_And_OptionValue.m` -> `output/<Profile_ID>/Fig_Doc1G_Decadal_Ratchet_And_OptionValue_<AnchorTag>.png`

---

## References

* **[Ref 1]** New Zealand Treasury (*Te Tai Ōhanga*) (2025). *He Tirohanga Mokopuna 2025: The Treasury's Combined Statement on the Long-Term Fiscal Position and Long-Term Insights Briefing*. Wellington.
* **[Ref 2]** Baqaee, D. R., & Farhi, E. (2019). "The Macroeconomic Impact of Microeconomic Shocks: Beyond Hulten's Theorem." *Econometrica*, 87(4), 1155–1203.
* **[Ref 3]** Kirkby, R. (2017–2025). *VFI Toolkit for MATLAB and GNU Octave (`UFHorz` / Experience-Asset OLG Solvers)*. `github.com/vfitoolkit`.
* **[Ref 4]** Network for Greening the Financial System (`NGFS`) & Bank for International Settlements (`BIS`) (2023–2025). *Reverse Stress-Testing and Compound Polycrisis Methodologies*. Basel / Paris.
* **[Ref 5]** Dixit, A. K., & Pindyck, R. S. (1994). *Investment under Uncertainty*. Princeton University Press.
