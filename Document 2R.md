# Technical Specification: Unpriced Resilience Slack, Orthogonal Shock Physics, and Stress Tomography

**Document 2R: Formal Equations, `0-ULP` & `1.0x` State-Space Invariants, Sub-Critical Cascade Resolvent, Bisection Stress Frontiers, 75-Year Decadal Ratchet (`ROV`), and Precautionary 5D Bellman Check**

**Author:** Michael Tiemann (`mdtiemann@gmail.com`)  
**Date:** December 2026 | **Code & Replication Repository:** [github.com/MichaelTiemann/IGWelfare](https://github.com/MichaelTiemann/IGWelfare)

**Companion Suite Navigation:** *Frontier `[E3–E4]` Triad:* [Document 2T (Thick vs. Thin Numbers)](./Document%202T.md) | `Document 2R` (Resilience & Shock Physics) | [Document 2W (Five-Ring Wellbeing Tomography)](./Document%202W.md) · *`[E1–E2]` Scientific Core:* [Document 2 (MONIAC to Tomography & Master Index)](./Document%202.md) & [Document 2A](./Document%202A.md)–[Document 2G](./Document%202G.md) · *Practice/Governance Bridges:* [Document 3 (Supermodularity & GDP Bridge)](./Document%203.md) | [Document 4 (Fiscal Practice Paradigm)](./Document%204.md) | [Document 5 (Fiduciary Stewardship)](./Document%205.md) · *Practitioner Suite:* [Document 1A](./Document%201A.md), [Document 1G (All-Hazards Resilience)](./Document%201G.md), [Document 1H (Wellbeing)](./Document%201H.md), & [Document 1I (Compounding Capability)](./Document%201I.md)

**Disclaimer:** No people nor organizations mentioned herein have endorsed this work unless stated otherwise. This is the work of the author, and all errors and omissions are his alone.

> **Epistemic Scope & Invitation to Academic Review (Frontier `[E3]` Stress Synthesis & `[E4]` Knightian Frontiers):** `Document 2R` sits on the frontier technical shelf of `IGWelfare` alongside [Document 2T](./Document%202T.md) and [Document 2W](./Document%202W.md). While its direct slack-gated `Zero-Tier-3` floor (`NZD 362.3B` direct resilience value, `NZD 4,227/HH` Year-30 rates-cap camouflage, `Table 46`'s `NZD 664.4B` onshore corporate dividend retention, and `19/19` frozen-parameter validation across `NZ x FI x SE`) rests strictly inside the locked **`[E1 + E2]` evidentiary bedrock** ([Document 2A](./Document%202A.md)–[Document 2G](./Document%202G.md)), `Document 2R` deliberately pushes farther across multiple fronts than a conventional single-channel macro-risk paper: coupling queueing-pole slack amplification, sub-critical Leontief–Neumann hazard cascades (`NZD 1,077.3B` cascaded `ROV`, `394.1%` vs. `16.4%` Year-75 shocked debt), absorbing parcel-level insurance retreat, and Dixit–Pindyck / Gumbel spatial hysteresis (**`[E3]` stress envelope**) with probability-free reverse stress-test frontiers and parliamentary-gridlock sensitivity (**`[E4]` Knightian & institutional diagnostics**, linked to `Table 47`'s `M1–M4` scorecards and `15/15` Citizens' Assembly Core clearing). Every operator, YAML anchor, and `Zero-Tier-3` lower-bound toggle is published in open-source code specifically to invite macro-financial, actuarial, climate-risk, and computational economists into peer review, falsification, and collaboration. For constitutional duties and the `[E1 + E2]` fiduciary firewall, see [Document 5](./Document%205.md); for the operational fiscal-practice synthesis, see [Document 4](./Document%204.md).

---

## Executive Summary & Broad-Circulation Abstract

*A formal reference specification for Quantitative Macroeconomists, Computational Numerical Engineers, Actuarial & Risk Modelers, Climate/`NDC` Analysts, and Replication Auditors*

> **Before You Dive In (Premise & Goal — Exact Numerical & Structural Guarantees):**
> * **What we presume you already accept:** You have read the policy and stewardship findings in [Document 1G](./Document%201G.md) and know `IGWelfare`'s core Overlapping Generations (`OLG`) and four-plane accounting architecture from [Document 2C](./Document%202C.md) and [Document 2T](./Document%202T.md).
> * **What this document delivers:** The complete mathematical, algorithmic, and schema specification for the `resilience-shocks` and Horizon-2 spatial-hysteresis suites (`Waves R1–R3` & `H2-A/B/C`, exporting `Tables 37–43D` and `Fig_Doc1G_*`, extended across Sweden Twin #3 in `Tables 48, 48B, & 49`), including exact `0-ULP` baseline isolation proofs (`max |diff| < 1e-12`), `1.0x` Bellman state-space preservation (`[61, 7, 9, 7]` per age-region slice), queueing-pole gate operators `M_k(S_k)`, Leontief–Neumann cascade resolvents `(I_7 - Gamma(S_t))^{-1}`, bisection reverse stress-test solvers across rays `H1`–`H9`, 75-year (`25 x 3-yr`) decadal debt-ratchet and Real-Option Value (`ROV`) accounting, and the opt-in precautionary 5D Bellman tail-risk check.
> * **Clear-water routing:** Need the policy, *Te Tiriti*, `NDC`/`SDG`, and primary-sector transition synthesis? See [Document 1G](./Document%201G.md). Need the operational Treasury/advisory practice paradigm? Go to [Document 4](./Document%204.md). Need the `[E1 + E2]` constitutional firewall and fiduciary stewardship framing? See [Document 5](./Document%205.md). Need the `1 + 3 + 1` Five-Ring wellbeing bridge fed by `S1`–`S5`? See [Document 2W](./Document%202W.md).

**Document 2R** specifies the formal mathematical and computational contracts implemented across `profiles/*/sectors/resilience_and_shocks.yaml`, `src/data/Load_Resilience_And_Shock_Spec.m`, `src/ledgers/Compute_Resilience_Slack_And_SDG_Ledger.m`, `src/ledgers/Compute_Shock_Cascade_And_Ratchet_Ledger.m`, `src/ledgers/Eval_Resilience_Bellman_Tail_Check.m`, `src/ledgers/Compute_Spatial_Slack_And_Mirage_Ledger.m`, `src/ledgers/Solve_Spatial_Hysteresis_FixedPoint.m`, and `plots/resilience_and_shocks/Plot_Doc1G_*.m` (producing `Tables 37–43D`, paired with three-twin `SE_SCB1987` verification in `Tables 48, 48B, & 49` and fiduciary/coalition scorecards in `Tables 46 & 47`).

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
* **Ex-Ante Precautionary Tail Reweighting (`Eval_Resilience_Bellman_Tail_Check.m`):** Instead of adding states, `Enable_Bellman_Tail_Feedback = true` reweights off-diagonal left-tail entries of the existing capability/idiosyncratic transition kernels (`pi_z` and `h` transitions) while preserving row-stochasticity ($`\sum_j \tilde{\pi}_{ij}(p) = 1`$) and exact `[61, 7, 9, 7]` array dimensions.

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

Setting $`\gamma_k = 0`$ recovers unamplified/linear shock scaling. For any $`\gamma_k > 0`$ and $`\epsilon_k > 0`$, the gate is strictly decreasing, strictly convex, and smoothly bounded on $`S_{k,t} \in (0, 1\rbrack`$:

$$
M_k^{\prime}(S_{k,t}) = -\frac{\gamma_k}{\epsilon_k + S_{k,t}} M_k(S_{k,t}) < 0, \qquad M_k^{\prime\prime}(S_{k,t}) = \frac{\gamma_k (\gamma_k + 1)}{(\epsilon_k + S_{k,t})^2} M_k(S_{k,t}) > 0
$$

$$
1 \le M_k(S_{k,t}) < M_k(0^{+}) = \left( 1 + \frac{S_{k,\mathrm{ref}}}{\epsilon_k} \right)^{\gamma_k} < \infty \qquad \forall \; S_{k,t} \in (0, S_{k,\mathrm{ref}}\rbrack
$$

Strict convexity ($`M_k^{\prime\prime} > 0`$) is the exact operator-level mechanism behind Baqaee-Farhi nonlinear amplification: by Jensen's inequality, volatility in slack around a depleted baseline raises expected shock damage strictly above the mean-slack evaluation, while $`\epsilon_k > 0`$ guarantees finite, Lipschitz-continuous derivatives everywhere on the domain.

### 2.2 `BaqaeeFarhi_Util_Pressure`, `NDC` Offshore `PV2%`, and `SDG_Composite_Resilience_Score` (`Table 37`)

`Compute_Resilience_Slack_And_SDG_Ledger.m` exports `Table37_Resilience_Slack_And_SDG_Audit_<Profile_ID>.csv` across the six regimes `R1`–`R6`:
* **Baqaee-Farhi Utilization Pressure (`BaqaeeFarhi_Util_Pressure`):** Aggregates slack-complementarity tension $`u_k / (1 - u_k)`$ across active slack channels ($`u_k = 1 - S_k`$), rising from `1.161` in `R1_SS0` and `1.485` in `R2_Offshore_NDC_Pine_Monoculture` down to `0.239` in `R5_SS2_Domestic_Exergy_NoTaiao` and `0.161` in `R6_SS2_Full_Compact_Taiao_Treaty` (`NZ_Dunedin1972`).
* **Expected Annual GDP & Fiscal Losses (`Exp_Annual_GDP_Loss_*`, `Exp_Annual_Fiscal_*`, `Tier3_Cascade_Fiscal_Wedge_PctGDP`):** Combines shock arrival weights, slack gates $`M_k(S_k)`$, and—when `Enable_Tier3_Cascades = true`—the Leontief-Neumann cascade resolvent (`Tier3_Cascade_Fiscal_Wedge_PctGDP = Exp_Annual_Fiscal_Total_PctGDP - Exp_Annual_Fiscal_Direct_PctGDP`). Setting `Enable_Tier3_Cascades = false` isolates the `Zero-Tier-3` direct floor.
* **`NDC` Cumulative Gap & Offshore `PV2%` (`NDC_2035_CumGap_MtCO2e`, `NDC_Offshore_PV2pct_BCurr`):** Maps residual 2026–2035 `NDC1`/`NDC2` emissions shortfalls (`Mt CO2-e`) into discounted present-value (`2%/yr` real `PV2%`) external settlement exposure in currency billions (`B NZD` for NZ twins; `B EUR` for FI twins; `B SEK` for the third Nordic validation twin `SE_SCB1987` in `Tables 48, 48B, & 49`).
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

the Neumann series converges to the exact nonnegative cascade resolvent. Specifically, defining each slack channel's normalized deficit ratio $`u_{\mathrm{rat},k}(\mathbf{S}_t) = (1 - S_{k,t}) / (1 - S_{k,\mathrm{ref}})`$ and each shock's primary/secondary anchor blend $`u_{\mathrm{gov},m}(\mathbf{S}_t) = w_{\mathrm{pri},m} u_{\mathrm{rat},p(m)} + (1 - w_{\mathrm{pri},m}) u_{\mathrm{rat},q(m)}`$, the state-contingent coupling matrix scales the calibrated baseline matrix $`\mathbf{\Gamma}_0 \ge \mathbf{0}`$ by symmetric utilization congruence:

$$
\mathbf{\Gamma}(\mathbf{S}_t) = \kappa_t \left( \mathbf{\Gamma}_0 \odot \sqrt{\mathbf{u}_{\mathrm{gov}}(\mathbf{S}_t) \mathbf{u}_{\mathrm{gov}}(\mathbf{S}_t)^{\top}} \right), \qquad \kappa_t = \min\left\lbrace 1, \frac{1 - \min_k \epsilon_k}{\rho_{\mathrm{raw}}(\mathbf{S}_t)} \right\rbrace
$$

where $`\odot`$ denotes the Hadamard product and $`\kappa_t \in (0, 1\rbrack`$ enforces the strict sub-critical ceiling $`\rho(\mathbf{\Gamma}(\mathbf{S}_t)) \le 1 - \min_k \epsilon_k < 1`$. Because $`\mathbf{\Gamma}(\mathbf{S}_t) \ge \mathbf{0}`$ and $`\rho(\mathbf{\Gamma}(\mathbf{S}_t)) < 1`$, $`\mathbf{I}_7 - \mathbf{\Gamma}(\mathbf{S}_t)`$ is a nonsingular M-matrix whose inverse is entrywise nonnegative and bounded below by the identity:

$$
\mathbf{c}_t = \left( \mathbf{I}_7 - \mathbf{\Gamma}(\mathbf{S}_t) \right)^{-1} \mathbf{d}_t = \sum_{q=0}^{\infty} \mathbf{\Gamma}(\mathbf{S}_t)^q \mathbf{d}_t \ge \mathbf{d}_t
$$

This entrywise inequality ($`(\mathbf{I}_7 - \mathbf{\Gamma})^{-1} \ge \mathbf{I}_7`$) provides a formal mathematical proof that the `Zero-Tier-3` setting (`Enable_Tier3_Cascades = false`, $`\mathbf{\Gamma} = \mathbf{0}`$) is a strict lower bound on cascaded shock losses whenever $`\mathbf{d}_t \ge \mathbf{0}`$.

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

Across `NZ_Dunedin1972`, `FI_FBC1987`, and the third out-of-sample Nordic twin `SE_SCB1987` (`Tables 48, 48B, & 49`), `Cohort_Hardship` is the binding margin on all nine rays—confirming that heterogeneous household hardship cliffs break well before sovereign bond markets close.

---

## 5. Mode C: 75-Year Decadal Debt Ratchet and Real-Option Value (`Table 40`)

### 5.1 Anchored Unshocked Trajectories and Decadal Multi-Hazard Pulses

Mode C of `Compute_Shock_Cascade_And_Ratchet_Ledger.m` simulates a `T = 25` step horizon (`75` years at `dt = 3` yrs, `2025–2097`) comparing `SS0` drift against the `SS0 -> SS1 -> SS2` transition. Unshocked sovereign debt (`Debt_PctGDP_*_Unshocked`) and certainty-equivalent welfare (`CE_Pct_*_Unshocked`) are anchored directly to `Fiscal_Baseline`, `Solve_Dynamic_Surplus_Portfolio_GE`, and `Compute_Divergence_Trajectory_Ledger`—zero hardcoded surrogate curves.

At each decadal shock arrival step (`Decadal_Shock_Arrival = 1`, calibrated to `Historical_Decadal_Shock_PctGDP = 0.100` from NZ Treasury *He Tirohanga Mokopuna 2025* [Ref 31]):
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

Running the identical loop with `Enable_Tier3_Cascades = false` yields the `Zero-Tier-3` evidentiary floor (`NZ_Dunedin1972`: `ROV = 6.42 pp CE` / `NZD 1,077.3B`, `ZT3 = 2.16 pp CE` / `NZD 362.3B`; `FI_FBC1987`: `ROV = 4.27 pp CE` / `EUR 463.8B`, `ZT3 = 1.54 pp CE` / `EUR 167.1B`), exported to `Table40_Decadal_Ratchet_And_OptionValue_<Profile_ID>.csv` and replicated out of sample on Sweden Twin #3 (`SE_SCB1987`, `Tables 48, 48B, & 49`). In the suite's epistemic architecture ([Document 5](./Document%205.md)), the `Zero-Tier-3` floor (`NZD 362.3B`) belongs strictly inside the **`[E1 + E2]` evidentiary bedrock** alongside `Table 46`'s onshore corporate dividend retention (`NZD 664.4B`), whereas the cascaded `ROV` (`NZD 1,077.3B`) and Year-75 shocked-debt spread (`394.1%` vs. `16.4%`) sit explicitly above that firewall as the **`[E3]` compound-cascade stress envelope**.

### 5.3 Sequencing Non-Commutativity, Partial Closure, and Parliamentary Gridlock (`Mode D`, `Table 42`)

To quantify path-dependence and institutional execution risk directly on the Mode C debt-ratchet and `OCL` scarring physics, opt-in **`Mode = 'D'`** of `Compute_Shock_Cascade_And_Ratchet_Ledger.m` exports `Table42_Resilience_Sequencing_And_Closure_<Profile_ID>.csv` across three diagnostic blocks (all anchored to the `0-ULP` boundary condition $`\mathrm{ROV}(0) = 0`$ via the institutional-activation weight $`\alpha_{\mathrm{inst},t} \in \lbrack 0, 1 \rbrack`$):

1. **Before-vs.-After Shock Non-Commutativity ($`\lbrack \mathcal{H}, \mathcal{R} \rbrack \neq 0`$):** Let $`\mathcal{R}`$ denote the `SS0 -> SS2` resilience ramp and $`\mathcal{H}`$ denote the decadal shock propagator. Comparing pre-emptive enactment at Year 0 (**Order B**) against reactive enactment delayed until after Shock $`k \in \lbrace 1, 2, 3 \rbrace`$ (**Order $`\mathcal{A}_k`$**) under the identical decadal shock calendar isolates the permanent commutator loss:

$$
\Delta^{\mathrm{comm}}_k = \mathrm{ROV}_{\mathrm{PV2}}(\text{Order B}) - \mathrm{ROV}_{\mathrm{PV2}}(\text{Order } \mathcal{A}_k) > 0
$$

2. **Partial Assembly Closure Nonlinearity ($`\alpha \in \lbrace 0, 0.25, 0.50, 0.75, 1.00 \rbrace`$):** Evaluates incomplete slack and surplus closure against linear scaling $`\alpha \cdot \mathrm{ROV}_{\mathrm{PV2}}(1)`$, reporting the exact concavity wedge $`\Delta^{\mathrm{nl}}(\alpha) = \mathrm{ROV}_{\mathrm{PV2}}(\alpha) - \alpha \cdot \mathrm{ROV}_{\mathrm{PV2}}(1)`$. Because the queueing gate $`M_k(S_k)`$ is strictly convex near depleted slack, the first `50%` of closure yields disproportionate `ROV` relief (`+NZD 265.3B` above linear in NZ; `+EUR 92.3B` in FI), yet fails to retire the sovereign debt ratchet (`155.2%` GDP terminal debt in NZ; `136.3%` in FI).
3. **Stochastic Term-by-Term Closure Failure ($`p_{\mathrm{fail}} \in \lbrace 0\%, 15\%, 30\%, 50\%, 75\% \rbrace`$):** Uses a fixed-seed, pure-arithmetic Lehmer LCG (`N = 200` portable draws, `0-ULP` identical across MATLAB and GNU Octave) where each 3-year parliamentary term (`dt = 3`) stalls with probability $`p_{\mathrm{fail}}`$ while decadal shocks still arrive on schedule, tracking mean and `P10` `ROV` retention alongside mean and `P90` terminal debt and ratchet wedges.

#### Table 2R.1: Verified `Mode D` Sequencing Commutator, Partial-Closure, and Gridlock Audit (`Table 42`)

| Mode D Benchmark Case | `NZ_Dunedin1972` `ROV` (`B NZD`) | `NZ` Forgone Loss (`B NZD`) | `NZ` Term. Debt (`Mean / P90`) | `FI_FBC1987` `ROV` (`B EUR`) | `FI` Forgone Loss (`B EUR`) | `FI` Term. Debt (`Mean / P90`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Order B` (Pre-Emptive, Yr 0)** | `1,077.3` | `0.0` | `16.4%` | `463.8` | `0.0` | `40.9%` |
| **`Order A1` (After Shock 1, Yr 9)** | `908.1` | `-169.2` | `41.7%` (`+7.6 pp` rat.) | `392.8` | `-71.0` | `58.2%` (`0.0 pp` rat.) |
| **`Order A2` (After Shock 2, Yr 21)** | `675.9` | `-401.4` | `97.3%` (`+32.6 pp` rat.) | `294.5` | `-169.3` | `96.9%` (`+12.5 pp` rat.) |
| **`Order A3` (After Shock 3, Yr 33)** | `431.5` | `-645.8` | `176.0%` (`+75.6 pp` rat.) | `193.2` | `-270.6` | `150.5%` (`+36.4 pp` rat.) |
| **Partial Closure `alpha = 0.50`** | `804.0` (`74.6%`) | `-273.4` (`+265.3` vs lin.) | `155.2%` (`+32.9 pp` rat.) | `324.2` (`69.9%`) | `-139.6` (`+92.3` vs lin.) | `136.3%` (`+12.6 pp` rat.) |
| **Gridlock `p_fail = 30% / term`** | `974.7` (`P10: 884.1`) | `-102.7` | `100.2% / 140.3%` | `417.7` (`P10: 379.4`) | `-46.1` | `100.5% / 127.8%` |
| **Gridlock `p_fail = 50% / term`** | `841.2` (`P10: 706.1`) | `-236.2` | `166.1% / 204.4%` | `361.0` (`P10: 301.5`) | `-102.8` | `149.1% / 182.2%` |
| **Gridlock `p_fail = 75% / term`** | `535.1` (`P10: 288.6`) | `-542.3` | `274.6% / 327.8%` | `239.9` (`P10: 149.2`) | `-223.9` | `226.0% / 253.9%` |

*Scope Note on the Option Value of Waiting:* In classical real-options settings (Dixit & Pindyck, 1994 [Ref 92]), delaying an irreversible expenditure can occasionally pay off if the expenditure carries negative standalone returns and exogenous shocks arrive stochastically after a long dry spell. In `Mode D`, two explicit conditions govern the sign of delay: (i) the `SS2` compact is already net-positive along the *unshocked* trajectory (`16.4%` vs. `228.3%` NZ terminal debt), so waiting forfeits unshocked compounding rather than avoiding a sunk cost; and (ii) decadal shock waves are evaluated on a deterministic calendar schedule (`Mode C`). Modeling stochastic shock-free dry spells would require coupling a Poisson hazard clock to the `p_fail` draw. Geometrically, this discrete before-vs.-after path-ordering gap is the exact exterior curvature 2-form $`\Delta^{\mathrm{comm}} = \oint_{\partial \Sigma} \omega_{\mathrm{ROV}} = \int_{\Sigma} d\omega_{\mathrm{ROV}}`$ highlighted in [Document 2 (MONIAC to Tomography)](./Document%202.md), and its parliamentary-gridlock sensitivity connects directly to the `Table 47` (`M1–M4`) coalition scorecards (`15/15` Citizens' Assembly Core clearing, `NZD 0.000B` shading) and `Table 49` three-twin parity audited in [Document 3](./Document%203.md) and [Document 5](./Document%205.md).


### 5.4 Historical and Chokepoint Empirical Backtest, Causal `GUiNZ` Bridge, and Mirage Audit (`Tables 43–43B`)

`src/ledgers/Compute_Historical_Shock_Validation_Ledger.m` (consuming `src/data/Load_Historical_Shock_Events.m` and `profiles/NZ_Dunedin1972/sectors/historical_shock_events.yaml`, RFC-1321 MD5 `Digest` verified and `0-ULP` isolated from `Tables 37–42`) evaluates the exact queueing-pole gate $`M_k(S_k)`$, sub-critical resolvent $`(\mathbf{I}_7 - \mathbf{\Gamma}(\mathbf{S}))^{-1}`$ [Ref 9], 60-step reverse-stress bisection [Ref 91], and 25-year `OCL` operator across six empirical and chokepoint New Zealand events (`2008–2026`, [Ref 31]):

* **Sequential Slack Conservation & `2026` Boundary Closure:** For $`e \in \lbrace 1, \dots, 5 \rbrace`$, within-event conservation $`\mathbf{S}_{\mathrm{unrep}}(e) = \mathbf{S}_{\mathrm{used}}(e) - \mathbf{S}_{\mathrm{reb}}(e)`$ and inter-shock carryover $`\mathbf{S}_{\mathrm{pre}}(e+1) = \mathbf{S}_{\mathrm{post}}(e)`$ hold to `1.11e-16`, closing `2026` pre-shock slack identically onto `S_SS0_Init_5 = [0.400, 0.460, 0.380, 0.340, 0.420]` (`0.00e+00` residual).
* **Causal Non-Anticipative `Dunedin1972 -> GUiNZ2009` Operator (`Table 43B`):** Evaluating cohort persistence $`\bar{\psi}^{(t_{\mathrm{gate}} - t_e)/5}`$ ($`\bar{\psi} = 0.9855`$) strictly over $`t_e \le t_{\mathrm{gate}}`$ and applying the canonical `0.5` `T_h` human-capital down-jump share from `apply_mass_conserving_scarring_61x7` yields `+14.15 pp` national struggle carryover at `2024` (`94.1%` of the observed `+15.03 pp` `NZ_Dunedin1972 -> NZ_GUiNZ2009` shift) and reproduces the regional metro-squeeze inversion (`r = 0.9899`) with `1.78e-15` mass-conservation residual.
* **Broken-Window Denominator & Annual Operating-Ratio Operators (`Table 43B`):** Reconstruction `Y_SNA` churn $`\Delta Y_{e,\mathrm{churn}} = (\mathrm{Ins}_e + \mathrm{Fis}_e)/\max(\Delta t, h_{1/2,e})`$ quantifies the sustainable ex-churn debt wedge (`+2.03 pp` peak 3-year `BEFU` wedge in `ChCh_2011`; `+2.37 pp` in `COVID_2020`). Under SNA stock-flow separation, repealing steady-state `SS2` preventive `Sector 4B` renewal (`Annual_Preventive_Holding_PctGDPYr = 0.613%` GDP/yr, or `+1.84%` GDP over a `dt = 3` yr `OBEGAL` window) reopens `Reopened_Annual_Snapback_PctGDPYr = 4.90%` GDP/yr of expected annual shock, remediation, and `2.75x` reactive break-fix expenditure—yielding a matched-horizon **`SameYear_Annual_Operating_Ratio = 8.0:1`** (`-4.29%` GDP/yr net annual operating loss; `96.39%` GDP, or `52.4x` relative to the 3-year cash window, on a 25-year `2%` `SRTP` discounted `CBAx` flow-PV basis) [Ref 92].

*Opt-in `250m` Transit Imported-Fuel Coupling (`Wave B1c`, [Document 2W (§5.5)](Document%202W.md)):* When `Opts.Enable_Transit250m_GE_Feedback = true` (default `false`, preserving `0-ULP` `Table 43` parity), `Resolve_Live_Exergy_Chokepoint_Coupling.m` scales `SS2` motor-fuel import exposure (`Fossil_Import_Ratio_SS2`) by `Transit250m_Fuel_Mult_SS2`, shrinking `H5` (`Hormuz_Closure`) `S4` external-buffer drawdown in step with urban frequent-transit catchment expansion.

#### Table 2R.2: Verified Historical & Chokepoint NZ Shock Validation Summary (`Table 43`, `NZ_Dunedin1972`)

| Event (`Year`) | Epistemic Tag | $`\bar{S}_{\mathrm{pre}} \to \bar{S}_{\mathrm{post}}`$ | Rebuild Ratio | `ZT3` / `FT3` Fiscal (`% GDP`) | Empirical Fiscal (`% GDP`) | Residual (`FT3 - Emp`) | `CF SS2` Fiscal (`% GDP`) | End Debt `Actual` vs. `CF SS2` |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`GFC_2008`** (`2008`) | Out-of-Sample | `0.676 -> 0.636` | `44.4%` | `2.80%` / `3.71%` | `4.20%` | `-0.49%` | `2.67%` | `15.0%` vs. `13.8%` |
| **`ChCh_2011`** (`2011`) | Out-of-Sample | `0.636 -> 0.592` | `63.9%` | `6.59%` / `9.03%` | `8.80%` | `+0.23%` | `5.33%` | `25.4%` vs. `20.2%` |
| **`Kaikoura_Wlg_2016`** (`2016`) | Out-of-Sample | `0.592 -> 0.574` | `75.0%` | `0.83%` / `1.22%` | `1.10%` | `+0.12%` | `0.59%` | `21.8%` vs. `14.2%` |
| **`COVID_2020`** (`2020`) | Out-of-Sample | `0.574 -> 0.454` | `31.0%` | `8.60%` / `12.91%` | `18.50%` | `-5.59%` | `5.59%` | `38.5%` vs. `19.3%` |
| **`Gabrielle_2023`** (`2023`) | Calibration Anchor | `0.454 -> 0.400` | `44.9%` | `1.09%` / `2.06%` | `1.80%` | `+0.26%` | `0.59%` | `41.5%` vs. `18.1%` |
| **`Hormuz_Closure`** (`2026`) | Out-of-Sample (Live) | `0.400 -> 0.342` | `29.3%` | `1.60%` / `3.25%` | `2.80%` | `+0.45%` | `0.70%` | `43.7%` vs. `14.9%` |

---

#### Doing More With Less: Commutator Headroom and the Climate-Adaptation Cost Paradox

A primary reason climate adaptation and resilience investment stall in democratic legislatures is a **false additive framing**: finance ministries and voters already face heavy non-climate spending pressures (health, superannuation, core infrastructure, and debt service) and understandably balk at the prospect of *doubling* a fiscal bill they already feel unable to afford. The standalone counterfactual replay below (`Panel D` of `Fig_Doc1G_Historical_Shock_Validation`, exported for `NZ_Dunedin1972` alongside its `FI_FBC1987` Nordic twin ledgers) shows why that additive framing is inverted. Under `SS2`, pre-emptive slack is **not an extra cost stacked on top of `SS0`**—it is a **replacement posture that does more stabilization with less total fiscal outlay** by exploiting cross-stock commutators (`S1`–`S5`, `Sector 4B` preventive maintenance, and `S4` domestic electrification). Holding shocks on the flat portion of the queueing-convexity curve $`M_k(S_k)`$ compresses cumulative 2008–2026 Crown shock outlays by **`16.7%` of GDP** and `25-Yr OCL` cohort-scarring liabilities by **`15.9%` of GDP** (cutting the `2026` Hormuz fiscal hit by **`78.5%`**), while statutory between-shock surplus sinking retires debt rather than ratcheting it—opening **`28.8 pp` of sovereign debt headroom** (`14.9%` counterfactual vs. `43.7%` actual net Crown debt by `2026`). Spending wisely in the right commutator order *creates* the fiscal headroom that reactive crisis management destroys.

![Doing More With Less: Counterfactual SS0 vs. SS2 Replay, Avoided Debt Ratchet, and S4 Electrification Shield (NZ_Dunedin1972)](./output/NZ_Dunedin1972/Fig_Doc2R_SS2_DoingMoreWithLess_Dunedin_22.png)

*Companion standalone Panel D (`output/NZ_Dunedin1972/Fig_Doc2R_SS2_DoingMoreWithLess_Dunedin_22.png`; paired with the full 4-panel counter-clockwise validation dashboard in §7.3 and the `FI_FBC1987` Nordic twin comparisons in `Tables 37–42`). Each teal bar replaces the adjacent crimson `SS0` bar for the exact same physical shock, illustrating how pre-emptive buffers and cross-stock commutators shrink both acute fiscal outlays and long-horizon debt.*

### 5.5 Spatially Pinned 5x5 Slack Matrix, Sub-Cell Water-Filling, and Mirage 3 (`Table 43B`)

`src/ledgers/Compute_Spatial_Slack_And_Mirage_Ledger.m` disaggregates national slack trajectories onto the canonical 5-region physical grid (`Rural_North`, `Rural_South`, `Small`, `Large`, `Auckland`, with normalized population weights $`w_r`$, $`\sum_{r=1}^{5} w_r = 1`$) strictly downstream of the Bellman state space (`0-ULP` VFI invariance; exact collapse to `1.0` gates when `Enable_Resilience = false`).

1. **Fungibility-Blended Regional & Two-Zone Sub-Cell Incidence:** Given declarative stock fungibility $`\phi_k \in \lbrack 0, 1 \rbrack`$ (`Spatial_Fungibility_Phi_5`: $`\lbrack 0.00, 0.00, 0.35, 0.70, 1.00 \rbrack`$ NZ; $`\lbrack 0.00, 0.00, 0.45, 0.75, 1.00 \rbrack`$ FI), per-event regional shock shares $`\sigma_{e,r}`$ (`Event_Reg5_Share`, $`\sum_r \sigma_{e,r} = 1`$), and active sub-cell population fractions $`\alpha_{e,r} \in (0, 1\rbrack`$ (`Event_SubCell_Pop_Share_5`), each region splits into an active epicentre sub-cell (weight $`w_r \alpha_{e,r}`$) and an unhit regional complement (weight $`w_r (1 - \alpha_{e,r})`$) with intensity multipliers:

$$
I_{e,r,k}(\phi_k) = \frac{\sigma_{e,r}}{w_r} (1 - \phi_k) + \phi_k, \qquad I_{e,r,k}^{\mathrm{sub}}(\phi_k) = \frac{\sigma_{e,r}}{w_r \alpha_{e,r}} (1 - \phi_k) + \phi_k, \qquad I_{e,r,k}^{\mathrm{comp}}(\phi_k) = \phi_k
$$

Because $`\alpha_{e,r} I_{e,r,k}^{\mathrm{sub}}(\phi_k) + (1 - \alpha_{e,r}) I_{e,r,k}^{\mathrm{comp}}(\phi_k) = I_{e,r,k}(\phi_k)`$ and $`\sum_{r=1}^{5} w_r I_{e,r,k}(\phi_k) = 1`$ identically for every $`\phi_k \in \lbrack 0, 1 \rbrack`$, pre-clamp shock draws conserve national aggregate drain without leakage.

2. **Bounded Water-Filling Conservation & Sequential Regional Rebuild:** For each event $`e`$ and stock $`k`$, raw regional draws $`D_{e,r,k} = I_{e,r,k}(\phi_k) \Delta \bar{S}_{e,k}`$ are clamped at local available slack $`S_{e,r,k}^{\mathrm{pre}}`$ (recording local rationing overflow $`\Omega_{e,r,k}^{\mathrm{unabs}} = \max(0, D_{e,r,k} - S_{e,r,k}^{\mathrm{pre}})`$), while any residual national drawdown mass is absorbed proportionally across remaining regional headroom:

$$
U_{e,r,k} = U_{e,r,k}^{(0)} + \theta_{e,k} \left( S_{e,r,k}^{\mathrm{pre}} - U_{e,r,k}^{(0)} \right), \qquad U_{e,r,k}^{(0)} = \min\left( S_{e,r,k}^{\mathrm{pre}}, D_{e,r,k} \right), \qquad S_{e,r,k}^{\mathrm{trough}} = S_{e,r,k}^{\mathrm{pre}} - U_{e,r,k}
$$

The same bounded water-filling operator applies to intra-region sub-cell troughs and post-rebuild sub-cell states (enforcing $`\alpha_{e,r}^{\mathrm{act}} S_{e,r,k}^{\mathrm{sub}} + (1 - \alpha_{e,r}^{\mathrm{act}}) S_{e,r,k}^{\mathrm{comp}} = S_{e,r,k}`$ to `< 1e-14` at both trough and post-rebuild), with unreplaced intra-regional sub-cell deficits decaying across inter-shock elapsed years via the three-factor endogenous recovery half-life $`h_{1/2,e,r}^{\mathrm{eff}} = h_{1/2,e}^{\mathrm{phys}} \lbrack 1 + \eta_{\Lambda} \max(0, \Lambda_{e,r}^{\mathrm{loc}} / \Lambda_{e,r}^{\mathrm{RED}} - 1)^{\bar{\gamma}_e} \rbrack \max(\underline{\epsilon}, \rho_{\mathrm{reb},e,r})^{-\eta_{\mathrm{spend}}}`$. Under `National_Grant_SS1` ($`\phi_5 = 1`$), regional rebuilds weighted by `Event_Reg5_Rebuild_Focus` $`f_{e,r}`$ match national `Hist` to `< 1e-14` and 2026 `Hormuz_Closure` pre-shock slack closes onto `S_SS0_Init_5` to `< 1e-14`; under devolved fiscal regimes ($`\phi_5 < 1`$), binding local `S5` headroom rations local `S1`–`S3` physical rebuild by $`(S_{e,r,5}^{\mathrm{trough}} / \bar{S}_{e,5}^{\mathrm{trough}})^{\kappa_{\mathrm{cov}}(1 - \phi_5)}`$, leaving unbuilt local renewals as deferred regional backlog while conserving pinned regional event fiscal outlays (`sum_r w_r F_{e,r} == F_{e,\mathrm{nat}}^{\mathrm{pin}}`).

3. **Jensen Amplification, Effective Convex Slack, and Emergency Fiscal Federalism (`Phi_5(5)`):** Evaluating the full Tier-3 trough propagator $`M(S)`$ on scalar $`\bar{S}_e^{\mathrm{trough}}`$ versus regional and sub-cell troughs defines the **Spatial Pooling Mirage** metrics:

$$
J_{e}^{\mathrm{5reg}} = \frac{\sum_{r=1}^{5} w_r M(S_{e,r}^{\mathrm{trough}})}{M(\bar{S}_e^{\mathrm{trough}})} \ge 1, \qquad J_{e}^{\mathrm{sub}} = \frac{\sum_{r=1}^{5} w_r \lbrack \alpha_{e,r} M(S_{e,r}^{\mathrm{sub}}) + (1 - \alpha_{e,r}) M(S_{e,r}^{\mathrm{comp}}) \rbrack}{M(\bar{S}_e^{\mathrm{trough}})} \ge J_{e}^{\mathrm{5reg}}
$$

$$
S_{e,k}^{\mathrm{eff}} = M_k^{-1}\left( \sum_{r=1}^{5} w_r M_k(S_{e,r,k}) \right) \le \bar{S}_{e,k}, \qquad H_{e,k}^{\mathrm{hollow}} = \bar{S}_{e,k} - S_{e,k}^{\mathrm{eff}} \ge 0
$$

Because $`M_k`$ is strictly convex, uniform regional shocks ($`\sigma_{e,r} = w_r`$, $`\alpha_{e,r} = 1`$, $`f_{e,r} = 1`$) collapse identically to $`J_e = 1.000`$, $`H^{\mathrm{hollow}} = 0`$, and zero mirage flags (`< 1e-13`). Varying $`\phi_5`$ across declarative fiscal-federalism anchors (`Phi5_S5_Local_StandAlone = 0.25`, `Phi5_S5_Hybrid_CoFunding_SS0 = 0.80`, `Phi5_S5_National_Grant_SS1 = 1.00`) enforces monotone amplification $`M_{\mathrm{pin}}(\phi_5^{\mathrm{loc}}) \ge M_{\mathrm{pin}}(\phi_5^{\mathrm{hyb}}) \ge M_{\mathrm{pin}}(\phi_5^{\mathrm{nat}})`$.

#### Table 2R.3: Verified Spatial Pooling Mirage & `Phi_5(5)` Fiscal-Federalism Audit (`Table 43B`, `NZ_Dunedin1972`)

| Event (`Year`) | Nat -> Loc Band (`Mirage`) | Epicentre (`S1/S2` Sub Floor) | $`M_{\mathrm{pool}}`$ | $`J^{\mathrm{5reg}}`$ / $`J^{\mathrm{sub}}`$ | $`M_{\mathrm{ep}}^{\mathrm{sub}}`$ | Stand-Alone `Phi_5` Penalty | Max Bellman Drift $`\mathcal{D}_e`$ (`Status`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`GFC_2008`** (`2008`) | `AMBER -> AMBER` (`0`) | `Auckland` (`0.578`) | `0.98` | `1.00x` / `1.00x` | `0.98` | `1.00x` | `0.00` (`WITHIN_ENVELOPE`) |
| **`ChCh_2011`** (`2011`) | `RED -> RED` (`0`) | `Large` (`0.000`) | `1.34` | `1.24x` / `1.39x` | `5.64` | `1.19x` | `0.09` (`WITHIN_ENVELOPE`) |
| **`Kaikoura_Wlg_2016`** (`2016`) | `GREEN -> RED` (`1`) | `Rural_South` (`0.000`) | `1.32` | `1.08x` / `1.19x` | `3.90` | `1.21x` | `0.12` (`WITHIN_ENVELOPE`) |
| **`COVID_2020`** (`2020`) | `RED -> RED` (`0`) | `Rural_South` (`0.286`) | `1.98` | `1.02x` / `1.02x` | `2.60` | `1.22x` | `0.19` (`WITHIN_ENVELOPE`) |
| **`Gabrielle_2023`** (`2023`) | `GREEN -> RED` (`1`) | `Rural_North` (`0.000`) | `2.53` | `1.44x` / `1.46x` | `17.02` | `1.15x` | `1.03` (`RECALIBRATE_BELLMAN`) |
| **`Hormuz_Closure`** (`2026`) | `AMBER -> RED` (`1`) | `Rural_North` (`0.089`) | `3.27` | `1.04x` / `1.04x` | `5.83` | `1.23x` | `2.16` (`RECALIBRATE_BELLMAN`) |

---

## 6. Opt-In Precautionary 5D Bellman Tail-Risk Referee Check (`Table 41`)

### 6.1 Exact $`O(1)`$-Kronecker Left-Tail Reweighting on the VFI Toolkit Manifold

`Eval_Resilience_Bellman_Tail_Check.m` executes the authentic VFI Toolkit 5D Experience-Asset Bellman pipeline (`Solve_VFI_PhaseSplit`, `ReturnFn_SpatialHH`, `HumanCapital_Lifecycle_aprimeFn`, `Precompute_HH_StationaryCache`, `PushForward_HH_Dist`, and `Build_IntergenTransitionMatrix`) across six benchmark cases (`B0`–`B5`) without adding a single state variable.

Given each region's baseline `[n_z x n_z]` Rouwenhorst productivity transition matrix $`\mathbf{\Pi}_{z,0}`$ and a regime-specific left-tail down-jump hazard $`p \in \lbrack 0, 1 )`$ (anchored to `Bellman_Tail_DownJump_SS0` and scaled by the regime's slack gate), the perturbed transition matrix is:

$$
\mathbf{\Pi}_z(p) = (1 - p) \, \mathbf{\Pi}_{z,0} + p \, \mathbf{D}_{\mathrm{left}}, \qquad \mathbf{\Pi}_z(p) \, \mathbf{1} = \mathbf{1}
$$

where $`\mathbf{D}_{\mathrm{left}} \in \mathbb{R}^{n_z \times n_z}`$ is the parameter-free single-rung left-shift Markov operator:

$$
(\mathbf{D}_{\mathrm{left}})_{i,j} = \begin{cases} 1, & i = 1 \text{ and } j = 1 \\ 1, & i \ge 2 \text{ and } j = i - 1 \\ 0, & \text{otherwise} \end{cases}
$$

Because every row of $`\mathbf{D}_{\mathrm{left}}`$ shifts probability mass weakly leftward relative to any increasing-ordered Rouwenhorst matrix $`\mathbf{\Pi}_{z,0}`$, raising $`p`$ induces a strict first-order stochastic dominance (FOSD) deterioration in next-period productivity transitions; under monotone, concave CRRA household utility ($`\eta_c \neq 1`$), activating tail risk (`p > 0`) weakly lowers certainty-equivalent dynastic welfare relative to the matched `p = 0` deterministic anchor. Let $`\mathrm{EV}_{r}(k)`$ denote the stationary newborn expected value in region $`r`$ under benchmark case $`k`$, with population weights $`\omega_r`$. The national CE% lift of case $`k`$ against reference $`k_0`$ and the ex-ante precautionary dividend of `SS2` over `SS0` are evaluated exactly as:

$$
\mathrm{CE}(k \vert k_0) = 100 \sum_{r=1}^{N_{\mathrm{reg}}} \omega_r \left\lbrack \left( \frac{\mathrm{EV}_r(k)}{\mathrm{EV}_r(k_0)} \right)^{\frac{1}{1 - \eta_c}} - 1 \right\rbrack, \qquad \Delta^{\mathrm{prec}}_{\mathrm{SS2}} = \mathrm{CE}(\mathrm{B5} \vert \mathrm{B1}) - \mathrm{CE}(\mathrm{B4} \vert \mathrm{B0})
$$

* **Exact `1.0x` State-Space Ratio:** Canonical production grids preserve `[61, 7, 9, 7] = 26,901` states per age-region slice (`726,327` states per region across `J = 27` cohorts at `dt = 3`) with Kronecker expansion ratio identically `1.0`. (`Grid_Mode = 'compact'` provides fast 4-region CPU/Octave sweeps at `dt = 3`, `J = 27`, `n_z = 7`; `Grid_Mode = 'canonical'` runs the full `[61, 7, 9, 7]` GPU/cluster grid.)
* **Exact `0-ULP` Reduction (`p = 0`) & Matched 4-Regime `OFF`/`ON` Pairs:** When `Enable_Bellman_Tail_Feedback = false` (`p = 0`), $`\mathbf{\Pi}_z(0) = \mathbf{\Pi}_{z,0}`$ identically, producing `0-ULP` drift against the unperturbed baseline value function `V` and stationary distribution `StatDist`. Alongside the six canonical `Table 41` audit rows (`B0`–`B5`), `Eval_Resilience_Bellman_Tail_Check.m` also solves the matched deterministic `SS1` anchor (`SS1_TailFeedback_OFF_CE_Pct`) and exports `Regime_OFF_CE_4` / `Regime_ON_CE_4` across all four regimes (`SS0`, `Offshore NDC/Pine`, `SS1`, `SS2`; note that `Offshore NDC/Pine` shares `SS0`'s deterministic VFI parameters, so its exact `p = 0` anchor is `B0 = 0.00%`).
* **Exported Audit Table:** `Table41_Resilience_Bellman_Precautionary_Check_<Profile_ID>.csv` reports `Tail_DownJump_Hazard_p`, `Tail_Induced_Asset_Shift_Pct`, `Abroad_Emigration_Pct`, and `Welfare_CE_vs_B0_Pct` across `B0`–`B5`.

### 6.2 Clone-Isolated Spatial Bellman Exception & Demographic Hollowing Harness (`Table 43C`)

When a regional post-rebuild slack hollow drifts persistently below the `SS0` Bellman calibration anchor, the linearized sidecar flags the divergence via a dimensionless envelope-drift monitor:

$$
\mathcal{D}_{e,r} = \max\left( 0, \frac{\mathbf{p}_{\mathrm{arr}}^{\top} \mathbf{X}_{\mathrm{tot}}(S_{e,r}^{\mathrm{post}}) \, \mathbf{h}_{\mathrm{hard}}}{\mathbf{p}_{\mathrm{arr}}^{\top} \mathbf{X}_{\mathrm{tot}}(\mathbf{S}_{\mathrm{SS0}}) \, \mathbf{h}_{\mathrm{hard}}} - 1 \right), \qquad \mathcal{D}_e = \max_{r \in \lbrace 1, \dots, 5 \rbrace} \mathcal{D}_{e,r}
$$

classified against declarative YAML gates (`Bellman_Envelope_Warn_RelDrift = 0.25`, `Bellman_Envelope_Recalib_RelDrift = 0.50`). Mainstream ledger runs keep `Bellman_Exception_Mode = 'off'` by default (zero VFI cost; `0-ULP` invariance of `Tables 1–43B` and `Table 41`). When invoked with `Bellman_Exception_Mode = 'on_breach'`, `src/ledgers/Eval_Spatial_Bellman_Exception.m` (sharing the `1.0x`-Kronecker 5D Experience-Asset grid builder `src/ledgers/Build_Resilience_VFI_Grids5D.m`) clones local VFI structures and injects region-specific left-tail hazards $`p_r(S_{e,r}^{\mathrm{post}}) \le p_{\mathrm{cap}}`$ (`Bellman_Tail_Hazard_Cap = 0.49`) into each region's existing `[n_z x n_z]` Rouwenhorst matrix:

$$
\mathbf{\Pi}_{z,r}(p_r) = (1 - p_r) \, \mathbf{\Pi}_{z,0,r} + p_r \, \mathbf{D}_{\mathrm{left}}, \qquad \mathbf{\Pi}_{z,r}(p_r) \, \mathbf{1} = \mathbf{1}
$$

Comparing matched 5D Bellman equilibria across **(a) National-Pooled** $`p(\bar{S}_e^{\mathrm{post}})`$, **(b) Spatially Pinned (`Phi_5 = 1.00`)**, and **(c) Pinned + Stand-Alone Local Fiscal (`Phi_5 = 0.25`, incorporating both covenant-rationed local post-rebuild slack and PV-matched finite-horizon municipal recovery debt-service extraction via `ebar_energy`)** isolates the epicentre welfare wedge and endogenous Gumbel out-migration from `MigrationMatrix_5x6` without mutating mainstream steady-state caches:

#### Table 2R.4: Verified Clone-Isolated Shadow 5D Bellman Exception (`Table 43C`, `Rural_North` Breaches)

| Triggered Event (`Year`) | Drift $`\mathcal{D}_e`$ | $`p_{\mathrm{pool}} \to p_{\mathrm{ep}}`$ (`LocS5`) | `Rural_North` CE vs. `B0` (`Pool -> Pin -> LocS5`) | Pin-minus-Pool Wedge | Gumbel Out-Mig Shift | Implied Pop Share Drift |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`Gabrielle_2023`** (`2023`) | `1.03` | `0.065 -> 0.131` (`0.167`) | `-4.50% -> -7.82% -> -13.69%` | `-3.31 pp` | `+0.80 pp` | `-0.38 pp` |
| **`Hormuz_Closure`** (`2026`) | `2.16` | `0.084 -> 0.203` (`0.289`) | `-5.96% -> -11.51% -> -19.86%` | `-5.55 pp` | `+1.32 pp` | `-0.60 pp` |

### 6.3 Horizon-2 Endogenous Spatial Feedback Operators & Three-Band Epistemic Tags (`Waves H2-B, H2-A, & H2-C`; `Table 43D`)

Horizon 2 adds three opt-in, declaratively parameterized (`resilience_and_shocks.yaml`) feedback operators downstream of or clone-isolated from the baseline Bellman solver (`Enable_*_Default = false`, preserving `0-ULP` baseline invariance and attaching machine-readable `Epistemic_Content` structs across `E1` Accounting/Statutory, `E2` Calibrated Structural, and `E3` Scenario Synthesis):

1. **Statutory Non-Water Rates-Cap & Utility Carve-Out Sidecar (`Wave H2-B`, `Compute_Statutory_Rates_Cap_Sidecar.m`, `Statutory_Rates_Cap_Overlay`):** Partitions own-source municipal revenue into capped non-water general rates $`R_{\mathrm{gen}}^{\mathrm{req}}(t)`$ and uncapped ring-fenced water/utility charges $`W_{\mathrm{cco}}^{\mathrm{base}}(t)`$. Above the CPI-deflated statutory trajectory $`R_{\mathrm{gen}}^{\mathrm{cap}}(t)`$, the binding fiscal squeeze $`\Delta F_{\mathrm{sq},r}(t) = \max(0, R_{\mathrm{gen},r}^{\mathrm{req}}(t) - R_{\mathrm{gen},r}^{\mathrm{cap}}(t))`$ allocates across uncapped utility fee carve-outs $`\Delta W_{\mathrm{carve},r}(t) = \min(\bar{\mu}_W W_{\mathrm{cco},r}^{\mathrm{base}}, \alpha_{\mathrm{carve}} \Delta F_{\mathrm{sq},r})`$ and `Sector 4B` preventive renewal rationing $`\Delta I_{4B,r}^{\mathrm{cann}}(t)`$, conserving regional budgets (`< 3.7e-12`) and `5reg <-> 4reg` `mean4` commutation (`< 3.7e-12`) while accruing physical backlog via `cumtrapz` and annual operating drag `/yr` via $`M_1(S_1)`$ [Ref 9, Ref 31].
2. **Absorbing Hazard-Zone Collateral Markov Factor (`Wave H2-A`, `Compute_Insurance_Retreat_Spec_And_Markov.m`, `Eval_Insurance_Retreat_Bellman_Overlay.m`, `ReturnFn_SpatialHH_HazardRetreat.m`):** Rather than routing flood/coastal red-zoning through VFI Toolkit's memoryless i.i.d. `n_e` slot [Ref 88], `Enable_Insurance_Retreat_Overlay = true` partitions each region block-diagonally into an immune protected sanctuary $`1 - \alpha_{\mathrm{resid},r}(\Phi_5)`$ ($`\mathbf{\Pi}_{\mathrm{safe}} = \mathbf{I}_2`$, exact `0%` absorption) and an exposed parcel sub-cell $`\alpha_{\mathrm{resid},r}(\Phi_5) = \alpha_{\mathrm{parcel},r}(1 - \theta_{\mathrm{clear}}(\Phi_5))`$ governed by $`\mathbf{\Pi}_{z \times \mathrm{haz},r} = \mathbf{\Pi}_{\mathrm{haz},r}(S_{r,1}^{\mathrm{trough,sub}}, S_{r,2}^{\mathrm{trough,sub}}) \otimes \mathbf{\Pi}_{z,r}(p_r)`$ with absorbing lower-left zero $`\Pi_{\mathrm{haz},r}(2,1) \equiv 0`$. Because actuarial pricing evaluates physical-peril rays (`H1 + H2`) at realized **event-trough** slack ($`S_{\mathrm{pre}} - \Delta S_{\mathrm{drawdown}}`$), private retreat hazard $`p_{\mathrm{sub},r}`$ and raw parcel haircut $`\Delta Q_{\mathrm{raw},r}`$ are **stock-aware** (monotonically lowered or eliminated by pre-shock `SS2` stock) yet **restock-blind** (`0-ULP` invariant to ex-post `S_Rebuilt` / $`\Phi_5`$: `16.5%/yr` and `43.03%` on `Gabrielle_2023`, leaving `3.39%` vs. `17.89%` stranded and `-8.26%` vs. `-16.07%` epicentre `CE%` across `Cat-3` vs. `Local_StandAlone`, and exact `0.0%` on non-physical `Hormuz_Closure`). In-period $`z_{\mathrm{haz}} = 1`$ occupancy enters flow utility via LVR collateral tightening and uninsured carry, whereas $`\Delta A_{\mathrm{exit},r}(\Phi_5)`$ crystallizes once onto net worth `a` via a sparse block-diagonal mass-conserving projection upon relocation or funded Category-3 title retirement ($`z_{\mathrm{haz}}: 1 \to 0`$, `< 1e-13` BLAS clean-slice parity at $`p_{\mathrm{retreat}} = 0`$).
3. **Coupled Dixit–Pindyck Firm & Gumbel Demographic Fixed Point (`Wave H2-C`, `Compute_Coupled_Hysteresis_Step.m`, `Build_Hysteresis_Stabilization_Floor.m`, `Solve_Spatial_Hysteresis_FixedPoint.m`, `Table 43D`):** Solves a safeguarded Walker–Ni Anderson-accelerated fixed point (Walker & Ni, 2011, *SIAM J. Numer. Anal.*, 49(4), 1715–1735; `tol = 1e-6`) over stationary domestic population shares $`w_r`$, mobile skilled-cohort mass $`L_{\mathrm{skill},r}`$, and high-productivity regional firm share $`\omega_{\mathrm{firm},r} = p_{\mathrm{up},r} / (p_{\mathrm{up},r} + p_{\mathrm{dn},r})`$ [Ref 92]:

$$
p_{\mathrm{dn},r} = \min\!\left(\bar{p}_{\mathrm{dn}},\, p_{\mathrm{dn},r}^0 + \Delta p_{\mathrm{exit}} \max\!\left(0, \frac{S_{\mathrm{crit}} - S_{r,14}^{\mathrm{eff}}}{S_{\mathrm{crit}}}\right)^{\gamma_{\mathrm{exit}}}\right), \qquad
D_{\mathrm{base},r}(w_r, \omega_{\mathrm{firm},r}) = \max\!\left(\underline{D},\, \theta_{\mathrm{comm}}^0 \frac{\omega_{\mathrm{firm},r}}{\omega_{\mathrm{firm},r}^0} + (1 - \theta_{\mathrm{comm}}^0) \frac{w_r}{w_r^0}\right)
$$

   with sunk-cost re-entry deadband $`S_{\mathrm{crit}} + \Delta S_{\mathrm{hyst}} < S_{14,\mathrm{SS0}}`$ suppressing $`p_{\mathrm{up},r}`$ to $`\rho_{\mathrm{sunk}} p_{\mathrm{up},r}^0 \ll p_{\mathrm{dn},r}`$ after trough closures while concentrating municipal overhead and water carve-outs onto remaining households by $`1 / D_{\mathrm{base},r}`$.

#### Table 2R.5: Verified Horizon-2 Coupled Hysteresis Fixed-Point Benchmarks (`Table 43D`, Compact Grid)

| Twin & Triggered Event (`Epicentre`) | `Devolved_StatusQuo_Capped` ($`\omega_{\mathrm{FP}}`$ / Pop / `CE%`) `[E2]` | `Crown_Backstop_Only` ($`\omega_{\mathrm{FP}}`$ / Pop / `CE%`) `[E2]` | `Integrated_Stewardship_Floor` ($`\omega_{\mathrm{FP}}`$ / Pop / `CE%`) `[E3]` | Outer Anderson Iters (`MaxResid`) |
| :--- | :---: | :---: | :---: | :---: |
| **`NZ` `Gabrielle_2023`** (`Rural_North`, `1.0x`) | `0.108` / `-1.44 pp` / **`-35.35%`** | `0.190` / `-1.10 pp` / **`-12.45%`** | `0.534` / `-0.03 pp` / **`-2.12%`** | `[14, 8, 5]` (`< 1e-6`) |
| **`NZ` `Hormuz_Closure`** (`Rural_North`, `1.0x`) | `0.088` / `-1.54 pp` / **`-42.81%`** | `0.172` / `-1.23 pp` / **`-16.46%`** | `0.531` / `-0.04 pp` / **`-2.38%`** | `[13, 8, 5]` (`< 1e-6`) |
| **`NZ` `Gabrielle_2023` Joint `H2-A+B+C`** (`2.0x` `z_haz`) | `0.102` / `-1.59 pp` / **`-37.61%`** | `0.187` / `-1.15 pp` / **`-12.98%`** | `0.533` / `-0.08 pp` / **`-2.56%`** | `[12, 8, 5]` (`< 1e-6`) |
| **`FI` `FI_EasternCorridor_Stress`** (`Rural_North`, `1.0x`) | `0.198` / `-4.05 pp` / **`-29.89%`** | `0.477` / `-0.13 pp` / **`-4.31%`** | `0.535` / `-0.01 pp` / **`-2.28%`** | `[11, 6, 5]` (`< 1e-6`) |

*Epistemic Firewall Note (`[E1 + E2]` vs. `[E3]`):* Consistent with [Document 5](./Document%205.md) and [Document 4](./Document%204.md), statutory municipal rates-cap utility carve-outs (`Wave H2-B`, `NZD 4,227/HH` Year-30 household camouflage) and onshore corporate dividend retention (`Table 46`, `NZD 664.4B`) sit inside the locked **`[E1 + E2]` bedrock**, whereas coupled Dixit–Pindyck firm-exit and Gumbel demographic hysteresis (`Table 43D`, `10.9% -> 55.4%` regional employer survival across `Devolved_StatusQuo_Capped` vs. `Integrated_Stewardship_Floor`) are stamped explicitly as **`[E3]` frontier stress diagnostics** inviting empirical peer scrutiny across `NZ x FI x SE` (`Tables 48, 48B, & 49`).

---

## 7. Schema Validation, Cross-Twin Inheritance, Spatial Commutation, and Plot Contracts

### 7.1 Cross-Twin Inheritance & Fail-Fast YAML Validation (`Load_Resilience_And_Shock_Spec.m`)

`Load_Resilience_And_Shock_Spec(DataSpecOrID)` resolves `profiles/<Profile_ID>/sectors/resilience_and_shocks.yaml` using deterministic inheritance:
1. Check `<Profile_ID>/sectors/resilience_and_shocks.yaml`.
2. If absent, follow `Inherits_From` / `Parent_Profile_ID` (so `NZ_GUiNZ2009` inherits `NZ_Dunedin1972` and `FI_Peruskoulu1967` inherits `FI_FBC1987` unless explicitly overridden, while Sweden Twin #3 `SE_SCB1987` carries its own register-anchored specification validated across `Tables 48, 48B, & 49`).
3. Fail fast on any missing required YAML key, non-positive queueing pole $`\epsilon_k \le 0`$, negative convexity $`\gamma_k < 0`$, or super-critical cascade spectral radius $`\rho(\mathbf{\Gamma}) \ge 1`$.
4. Compute a deterministic MD5 `Spec.Digest` for replication auditing.

### 7.2 Exact 5-Region to 4-Region Spatial Commutation (`< 1e-13`)

Across `Compute_Resilience_Slack_And_SDG_Ledger.m`, `Compute_Shock_Cascade_And_Ratchet_Ledger.m`, and `Compute_Spatial_Slack_And_Mirage_Ledger.m`, 5-region (`Rural_North`, `Rural_South`, `Small`, `Large`, `Auckland`) slack stocks, trough gates, and shock incidences preserve exact population-weighted national means and commute with `Aggregate_Rural_Regions(..., 'mean4', 2)` to within `< 1e-13`, verified by `tests/test_resilience_shock_spec.m`, `tests/test_spatial_slack_spec.m`, and `tests/test_spatial_pooling_mirage_ledger.m`.

### 7.3 Publication Figure Contracts (`plots/resilience_and_shocks/Plot_Doc1G_*.m`)

Six publication-grade plot modules consume `Tables 37–43D` via `Resolve_IGW_OutputDir('', Profile_ID)`, `IGW_UI_Style`, `igw_smart_incanvas_legend`, and `igw_epistemic_stamp` (sans-serif `'Helvetica'`/`'Arial'` typography across MATLAB and GNU Octave):

* `plots/resilience_and_shocks/Plot_Doc1G_Resilience_Slack_And_Frontiers.m` -> `output/<Profile_ID>/Fig_Doc1G_Resilience_Slack_And_Frontiers_<AnchorTag>.png`
* `plots/resilience_and_shocks/Plot_Doc1G_Decadal_Ratchet_And_OptionValue.m` -> `output/<Profile_ID>/Fig_Doc1G_Decadal_Ratchet_And_OptionValue_<AnchorTag>.png`

![75-Year Decadal Debt Ratchet, Cohort Hysteresis, Unpriced Resilience Option Value, and Matched 4-Regime 1.0x Bellman Precautionary Check](output/NZ_Dunedin1972/Fig_Doc1G_Decadal_Ratchet_And_OptionValue_Dunedin_22.png)

* `plots/resilience_and_shocks/Plot_Doc1G_Sequencing_And_Closure_Sensitivity.m` -> `output/<Profile_ID>/Fig_Doc1G_Sequencing_And_Closure_Sensitivity_<AnchorTag>.png`

![Before-vs.-After Shock Non-Commutativity, Partial Assembly Closure Nonlinearity, and Stochastic Parliamentary Gridlock Sensitivity](output/NZ_Dunedin1972/Fig_Doc1G_Sequencing_And_Closure_Sensitivity_Dunedin_22.png)

* `plots/resilience_and_shocks/Plot_Doc1G_Historical_Shock_Validation.m` -> `output/<Profile_ID>/Fig_Doc1G_Historical_Shock_Validation_<AnchorTag>.png` + companion standalone `output/<Profile_ID>/Fig_Doc2R_SS2_DoingMoreWithLess_<AnchorTag>.png`

![Historical and Chokepoint NZ Shock Validation (Counter-Clockwise: A. 5-Slack Double Stack & Net Crown Debt; B. Crown Fiscal Backtest Tier-1+2 Direct + Tier-3 Cascade vs. Actual; C. Human-Capital Landing Stacked Physical + Urban AHC Squeeze vs. GUiNZ; D. Counterfactual SS0 vs. SS2 Replay & S4 Electrification Shield)](output/NZ_Dunedin1972/Fig_Doc1G_Historical_Shock_Validation_Dunedin_22.png)

* `plots/resilience_and_shocks/Plot_Doc1G_Spatial_Pooling_Mirage.m` -> `output/<Profile_ID>/Fig_Doc1G_Spatial_Pooling_Mirage_<AnchorTag>.png`

![Spatially Pinned 5x5 Resilience Slack Matrix, The Spatial Pooling Mirage, Phi_5(5) Emergency Fiscal Federalism, and Clone-Isolated Shadow Bellman Exception](output/NZ_Dunedin1972/Fig_Doc1G_Spatial_Pooling_Mirage_Dunedin_22.png)

* `plots/resilience_and_shocks/Plot_Doc1G_Horizon2_Hysteresis_And_Camouflage.m` -> `output/<Profile_ID>/Fig_Doc1G_Horizon2_Hysteresis_And_Camouflage_<AnchorTag>.png`

![Horizon-2 Statutory Council Rates-Cap Camouflage, Cannibalized Sector 4B Preventive Renewal, Absorbing Hazard-Zone Collateral Lock-In, and Coupled Dixit-Pindyck Demographic Hysteresis](output/NZ_Dunedin1972/Fig_Doc1G_Horizon2_Hysteresis_And_Camouflage_Dunedin_22.png)

---

## References

All citations in `Document 2R` map directly to the consolidated Master Reference Library in **[Document 2G (§4)](Document%202G.md)**:

* **[Ref 9]** (`Folder 1`): Baqaee & Farhi (2019), non-linear network shock amplification beyond Hulten's Theorem.
* **[Ref 31]** (`Folder 4`): New Zealand Treasury (*Te Tai Ōhanga*, 2025), *He Tirohanga Mokopuna 2025* (`10%` of GDP per-decade fiscal shock benchmark).
* **[Ref 88]** (`Folder 9`): Tiemann & Kirkby (2026), `VFIToolkit` / `UFHorz` experience-asset OLG solvers.
* **[Ref 91]** (`Folder 10`): `NGFS` & `BIS` (2023–2025), reverse stress-testing and compound polycrisis methodologies.
* **[Ref 92]** (`Folder 10`): Dixit & Pindyck (1994), *Investment under Uncertainty* (resilience real-option valuation).
