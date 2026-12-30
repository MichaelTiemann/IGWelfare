# Document 2D: Intergenerational Welfare Technical Specification — Part D: Multiphase Transition Dynamics, Actuarial Valuation, Supermodular Attribution, & Referee Defense Ledgers
*A GPU-Accelerated Mixed Finite/Infinite-Horizon 5-Region + Abroad Spatial Overlapping Generations & 2-Node HVDC Exergy Framework (With Exact 4-Region `Rural` Rollup Parity; Section 7)*

**Author:** Michael Tiemann ([mdtiemann@gmail.com](mailto:mdtiemann@gmail.com))  
**Date:** December 2026 | **Code & Replication Repository:** [github.com/MichaelTiemann/IGWelfare](https://github.com/MichaelTiemann/IGWelfare)  
*Companion to [Document 2](Document%202.md) (MONIAC to Tomography & Master Index), [Document 2A](Document%202A.md) (`§0–2`: Architecture, Firms & Exergy SOE), [Document 2B](Document%202B.md) (`§3–4`: 5D Household & Intergen/Migration), [Document 2C](Document%202C.md) (`§5–6`: Fiscal Ledgers & SMM Calibration), [Document 2D](Document%202D.md) (`§7`: Transition Dynamics & Referee Ledgers), [Document 2E](Document%202E.md) (`§8–9`: Policy Algebra, Clearinghouse & 7D Audit), [Document 2F](Document%202F.md) (`§10A`: 8D Fertility DAG), [Document 2G](Document%202G.md) (`§10B–12`: Contributions, Synthesis, Manifest & References), [Document 2T](Document%202T.md) (`T1–T8` Tutorial), [Document 2R](Document%202R.md) (`§1–7`: Resilience & Shocks), [Document 2W](Document%202W.md) (`§1–7`: Wellbeing Tomography), [Document 1A](Document%201A.md)–[Document 1I](Document%201I.md), [Document 3](Document%203.md), [Document 4](Document%204.md), and [Document 5](Document%205.md)*

*Disclaimer:* No people nor organizations mentioned herein have endorsed this work unless stated otherwise. This is the work of the author, and all errors and omissions are his alone.

---

## 7. Multiphase Transition Path, Actuarial Continuation Valuation, Credibility Blending, & Web SVG Architecture

### 7.1 Exact Multiphase Parameter Vector (`SS0 -> SS1 -> SS2` in `Run_Welfare_Decomposition.m`)

| Parameter Field | Symbol | *SS0* (Status Quo) | *SS1* (Incubation & Reallocation) | *SS2* (2050 Actuarial & Super-64 Harvest) | Structural Role in `ReturnFn_SpatialHH` & `Build_IntergenTransitionMatrix` |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `G_ece` / `G_ece_stage1` | $`G_{\mathrm{ECE},1}`$ | `0.045` | `0.110` | `0.130` | Universal First-2,000-Days in-kind wraparound input; eliminates `i_c = 0` corners |
| `G_ece_stage2` | $`G_{\mathrm{ECE},2}`$ | `0.045` | `0.085` | `0.105` | Universal Stage-2 Montessori / *Tuakana–Teina* & Graeme Dingle mentoring (`J = 5`) |
| `YouthGrant` | *E* | `0.030` | `0.065` | `0.080` | Age-20 (`j = 1`) universal capital endowment relaxing young-adult deposit constraint |
| `super_age` (`Jr`) | $`A_{\mathrm{super}}`$ | `65.0` | `65.0` | **`64.0`** *(or 60..75)* | Statutory NZ Superannuation age (`64.0` global welfare peak, releasing `+8.1%` *Kuia* time boost) |
| `tau_l` (`tau_l_delta`) | $`\tau_l`$ ($`\Delta \tau_l`$) | `0.220` (`0.000`) | `0.220` (`0.000`) | **`0.1825` (`-0.0375`)** | Working-age PAYE labor tax rate (`18.25%` at Super Age 64 incl. `-0.64 pp` from 85% `Transfer_Geo` retirement) |
| `tau_b` | $`\tau_b`$ | `0.150` | `0.180–0.250` | `0.180` | Estate/bequest levy on the NZD 1.6T intergenerational property transfer wave |
| `r_delta` | $`\Delta r`$ | `0.000` | `-0.004` | `-0.006` | Reduction in domestic real interest rate from 50% Sovereign Debt-Sinking Fund |
| `w_mult_vec` *(Endog.)* | $`w_k / w_{k,\mathrm{SS0}}`$ | `[1, 1, 1, 1]` | *Solved (`~1.045–1.048`)* | *Solved (`~1.090–1.097`)* | Endogenous `Solve_Spatial_GE_Loop.m` MPL clearing from Guvenen firm $`Z_k(\Gamma_k)`$, SOE spread cut, & Arrow/exergy lift |
| `Q_mult_vec` *(Endog.)* | $`Q_k / Q_{k,\mathrm{SS0}}`$ | `[1, 1, 1, 1]` | *Solved (`[0.989..0.924]`)* | *Solved (`[0.986..0.902]`)* | Endogenous `Solve_Spatial_GE_Loop.m` Hirano–Toda land capitalization governed by regional `delta_H` & $`\tau_a = 0.015`$ |
| `Frac_struggling` | $`\mathrm{Frac}_{\mathrm{struggling}}`$ | `0.220` | `0.045` | `0.015` | Reduction of $`h_1\text{--}h_2`$ struggling launch share (lifting relational utility $`u_{\mathrm{rel}}`$) |
| `Transfer_Geo` | $`T_k`$ | `[0.015, 0.010, 0.005, 0.000]` | `[0.038, 0.031, 0.025, 0.028]` | **`[0.018, 0.013, 0.008, 0.004]`** | Labrousse–Perdereau *Income* $`\times`$ *Geography* transfer (surges in `SS1`, retires by 85% in `SS2` as `z_l` to `z_h` jobs take over) [Ref 23, 49, 56] |
| `z_mean_shift` | $`\Delta \mu_{z,k}`$ | `[0.000, 0.000, 0.000, 0.000]` | `[+0.024, +0.018, +0.010, +0.006]` | **`[+0.041, +0.031, +0.017, +0.010]`** | Regional `z_l` to `z_h` labor productivity shift from competition reform & `1.60x–2.16x` local food-hub procurement [Ref 49, 56] |

* **Core OLG `SS0` Steady State vs. Pre-Shock `SS0_2023` Policy-Mirage Re-Anchor (`Compose_Policy_Bundle.m`):** Table 6.1 and Table 7.1 report the canonical `NZ_Dunedin1972` general-equilibrium steady-state vector (`Q_k = [1.05, 1.40, 2.05, 3.10]`, `lambda_col = 2.50`, `tau_b = 0.150`, `G_ece_stage2 = 0.045`, `gbar_ece = 0.032`). When scoring incremental `2024–2026` announced and unannounced fiscal commitments (`C01`–`C51` in [Document 2E, Section 8](Document%202E.md)), `Compose_Policy_Bundle(..., 'baseline_2023')` initializes from New Zealand's pre-shock `FY2023` statutory anchor (`Debt_to_GDP_Init = 0.405`, `Q_k_vec = [1.03, 1.37, 2.00, 3.02]`, `lambda_col = 1.800`, `tau_k = 0.250`, `tau_b = 0.000`, `G_ECE_2 = 0.065`, `gbar_ece = 0.020`) so zero-estate-tax and pre-shock debt baselines match `BEFU 2023` exactly.

### 7.2 Post-Hoc Transition Integrals & Actuarial Continuation Valuation Operators (`Plot_CumulativeTransitionPayoffs.m` & `Plot_ActuarialContinuationValuation.m`)

At each transition period $`t = 1, \dots, T_{\mathrm{trans}}`$ ($`\Delta t \in \lbrace 5, 3, 2 \rbrace`$ years spanning 60 years), `Plot_CumulativeTransitionPayoffs.m` integrates four regional and national annual flow series from `StationaryDist_t` ($`\mu_{k,t}`$) and $`\Gamma_{k,t}`$:

$$
\mathcal{I}_{k,t} = \Lambda_{\mathrm{NZD}} \omega_{HH,k,t} \left\lbrack \int_{j \in \mathcal{J}_{c,1} \cup \mathcal{J}_{c,2}} \left(\Delta G_{\mathrm{ECE},k} + s_{\mathrm{sub}} i_{c,t}\right) d\mu_{k,t} + \int_{j=1} E d\mu_{1,k,t} \right\rbrack
$$

$$
\mathcal{S}_{k,t} = \max\left(0, B_{k,SS0}^{\mathrm{acute}} - \Lambda_{\mathrm{NZD}} \omega_{HH,k,t} \left\lbrack c_{\mathrm{acute,Dunedin}} \sum_{j=1}^{J_r-1} \sum_{ih=1}^{2} \int_{a,z} d\mu_{k,t}\left(a, h_{ih}, z, j\right) + \int T_{k,t} d\mu_{k,t} \right\rbrack\right)
$$

$$
\Delta Y_{k,t} = \max\left(0, \Lambda_{\mathrm{NZD}}\left\lbrack Z_{k,t}\left(\Gamma_{k,t}\right) K_{k,t}^{\alpha_k} H_{k,t}^{1-\alpha_k} - Y_{k,SS0} \right\rbrack\right), \qquad \mathcal{F}_{k,t}^{\mathrm{tot}} = \mathcal{S}_{k,t} + \Delta\mathcal{T}_{k,t}
$$

To align transition reporting with New Zealand's Accident Compensation Corporation (ACC) forward liability valuation and New Zealand Treasury Circular 2024/15 Cost-Benefit Analysis (`CBAx`) incidence accounting, `Plot_ActuarialContinuationValuation.m` projects each region's annual flows onto a 1-year `pchip` grid $`y \in \lbrace 0, 1, \dots, 100 \rbrace`$ and evaluates the rolling $`H = 25`$-year **Conditional Continuation Valuation Operator**:

$$
\mathcal{V}_{k,t_0}^{(L)}\left(H; r_{\mathrm{disc}}, \mathcal{A}\right) = \mathcal{C}_{k,\mathrm{realized}}^{(L)}\left(t_0; \mathcal{A}\right) + \left(1 - \alpha_{\mathrm{attr}}\right)\Phi_{\mathrm{pipe}}\left(t_0\right) \sum_{s=1}^{H} \left(\frac{1 + g_{\mathrm{cost}}}{1 + r_{\mathrm{disc}}}\right)^s \left(\psi_{k,0}\right)^s f_{k,t_0+s}^{(L)}\left(\mathcal{A}\right)
$$

with dual Treasury discount rates $`r_{\mathrm{disc}} \in \lbrace 0.020, 0.080 \rbrace`$, real cost-base growth $`g_{\mathrm{cost}} = 0.015`$, attribution haircut $`\alpha_{\mathrm{attr}} = 0.30`$, pipeline maturity $`\Phi_{\mathrm{pipe}}(t_0) = \min(1, t_0 / 15)`$, and regional Markov skill retention $`\lbrack \psi_{\mathrm{Rural},0}, \psi_{\mathrm{Small},0}, \psi_{\mathrm{Large},0}, \psi_{\mathrm{Auckland},0} \rbrack = \lbrack 0.984, 0.984, 0.986, 0.987 \rbrack`$.

Inside the unified policy explorer (`igwelfare_policy_mirage_explorer.html`) and `Plot_LTFM_Coalition_Shock_Mirage.m`, these actuarial continuation series sit alongside standard discounted cash and welfare integrals to form a unified **7-Framework Public-Finance & Actuarial Accounting Translator** (`Lenses 1–7`) evaluated across any active policy subset $`S \subseteq \mathcal{C}`$:

| Framework (`Lens`) | Horizon & Valuation Basis | Discount Schedule | Cross-Lane GE Wedges? | What It Reveals (and What Orthodox Cash Accounting Misses) |
| :--- | :--- | :--- | :---: | :--- |
| **`Lens 1`: 4-Yr `OBEGALx` Cash** (`BEFU` / `PREFU`) | 4-year Crown operating cash window (`FY2024–FY2027`; zero weight beyond Year 4) | Nominal cash | No | Scores the 12 public retrenchments as `+NZD 7.69B` of "fiscal savings" while recording upfront `SS1`/`SS2` investments (`-NZD 5.30B`) purely as short-term deficits |
| **`Lens 2`: Commercial Hurdle `CBA`** | 42-year flow integral (`2024–2065`) | Flat 8.0% real | No (Partial-Eq. Silos) | Erases 71% of multi-decade human-capital and health tails (`-NZD 65.2B` on Full-16 Shocks; `+NZD 61.4B` on Clean `SS2`) |
| **`Lens 3`: Agency Social `CBAx`** | 42-year flow integral (`2024–2065`) | Flat 2.5% real | No (Partial-Eq. Silos) | Exposes isolated long-horizon tails (`-NZD 225.4B` on Full-16 Shocks; `+NZD 260.4B` on Clean `SS2`), but misses all cross-ministry feedbacks |
| **`Lens 4`: Canonical `IGWelfare` GE** | 42-year coupled general-equilibrium integral (`2024–2065`) | Flat 2.5% real | **Yes** (`+30.6%` Shock / `+54%` `SS2` Wedges) | Captures *Kaiako* rent pass-through, Cunha–Heckman dual-gate synergy, Gumbel youth migration, and quadratic debt/PAYE closure (`-NZD 294.4B` Full-16 vs. `+NZD 567.8B` Clean `SS2`) |
| **`Lens 5`: Official NZ Treasury `SRTP` GE** | 42-year coupled general-equilibrium integral (`2024–2065`) | 2.0% real (Yrs 1–30), 1.5% real (Yrs 31+) | **Yes** | Applies official non-commercial Treasury time preference to the coupled GE path (`-NZD 339.4B` Full-16 vs. `+NZD 661.2B` Clean `SS2`) |
| **`Lens 6`: ACC Actuarial Crown Fiscal** (`Circular 2024/15`) | Realized cash to audit year $`t_0`$ (`2028`, `2038`, or `2065`) + rolling $`H = 25`$-yr continuation $`\mathcal{V}_{t_0}^{(\mathrm{Fisc})}`$ | 2.0% real central (8.0% sensitivity; 30% haircut) | **Yes** | Books verified forward remediation cost avoidance plus endogenous tax-base expansion (`+NZD 38.6B` at Year-5 `2028` audit on Clean `SS2` vs. `-NZD 47.4B` on Full-16 Shocks) |
| **`Lens 7`: ACC Economy-Wide `WideGDP`** | Realized output to audit year $`t_0`$ + rolling $`H = 25`$-yr output continuation $`\mathcal{V}_{t_0}^{(\mathrm{GDP})}`$ | 2.0% real central (8.0% sensitivity; 30% haircut) | **Yes** | Quantifies the economy-wide productive output prize net of the 30% causal attribution haircut (`+NZD 108.4B` at Year-5 `2028` audit on Clean `SS2` vs. `-NZD 86.2B` on Full-16 Shocks) |

### 7.3 Multiphase Policy Announcements, Credibility-Weighted Belief Blending, and Logistic Seam Smoothing (`Solve_IGW_Transition_Path.m`)

At each transition period $`t \in \{1, \dots, T_1 - 1\}`$ prior to the Phase-2 (*SS2*) enactment date `T_1` (Year 25), households and firms evaluate the **credibility-blended continuation value** $`\tilde{V}_{k,t+1}`$ inside the backward-induction Bellman operator:

$$
V_{k,t}\left(a, h, z, j\right) = \max_{d_t \in \mathcal{D}} \left\lbrace u_k\left(d_t, a, h, z, j; \Phi(t)\right) + s_j \beta_{hh} \mathbb{E}_{z^{\prime}\mid z}\left\lbrack\tilde{V}_{k,t+1}\left(a^{\prime}, h^{\prime}, z^{\prime}, j+1\right)\right\rbrack + \left(1 - s_j\right) u_{\mathrm{beq}}\left(a^{\prime}; \tau_b(t)\right) \right\rbrace
$$

$$
\tilde{V}_{k,t+1}\left(a^{\prime}, h^{\prime}, z^{\prime}, j+1\right) = \left(1 - \lambda_{\mathrm{cred}}(t)\right) V_{k,t+1}^{\mathrm{perm,SS1}}\left(a^{\prime}, h^{\prime}, z^{\prime}, j+1\right) + \lambda_{\mathrm{cred}}(t) V_{k,t+1}^{\mathrm{full,SS2}}\left(a^{\prime}, h^{\prime}, z^{\prime}, j+1\right)
$$

Under endogenous actuarial credibility updating, $`\lambda_{\mathrm{cred}}^{\mathrm{actuarial}}(t)`$ updates as a function of the audited ratio of recognised actuarial fiscal return $`\mathcal{V}_{\mathrm{National},t}^{(\mathrm{Fiscal})}(H; r_{0.02})`$ to cumulative investment outlay $`\mathcal{C}_{\mathrm{National,realized}}^{(\mathrm{Inv})}(t)`$:

$$
\lambda_{\mathrm{cred}}^{\mathrm{actuarial}}\left(t\right) = \min\left\lbrace 1, \bar{\lambda}_0 + \left(1 - \bar{\lambda}_0\right)\max\left(0, \frac{\mathcal{V}_{\mathrm{National},t}^{(\mathrm{Fiscal})}\left(H; r_{0.02}\right) / \mathcal{C}_{\mathrm{National,realized}}^{(\mathrm{Inv})}\left(t\right) - 1}{\bar{\chi}_{\mathrm{target}} - 1}\right) \right\rbrace
$$

where $`\bar{\chi}_{\mathrm{target}} = 3.50`$. Because the Year 5 Parliamentary Audit (`t = 1`) already achieves an actuarial coverage multiple of $`35.25 / 9.19 = 3.84 > \bar{\chi}_{\mathrm{target}}`$, publishing the ACC-style actuarial audit at Year 5 drives $`\lambda_{\mathrm{cred}}^{\mathrm{actuarial}}(t) \to 1`$. Finally, to prevent step-function tax arbitrage at seam `T_1`, continuous policy levers follow a logistic phase-in ramp:

$$
\Phi(t) = \Phi_1 + \frac{\Phi_2 - \Phi_1}{1 + \exp\left(-\xi_{\mathrm{ramp}}\left(t - T_1\right)\right)}
$$

**Endogenous Dynamic Spatial GE Transition Coupling (`Compute_Spatial_Transition_Path.m`):** `Compute_Spatial_Transition_Path.m` drives transitional housing prices `Q_path`, cohort welfare (`CE_Cohort`, `CE_Cohort_MIT`), and Gate-4 brain-drain closure (`Emig_Rate_Path`) directly from `Build_Spatial_GE_SpecPath.m` and `Solve_Spatial_GE_Transition.m` ([Document 2A §2.2.2](Document%202A.md)) across both the unannounced Two-Key MIT branch (`Anticipate_SS2 = false`) and the pre-announced branch (`Anticipate_SS2 = true`, blended by $`\lambda_{\mathrm{cred}}(t)`$ under `'EarnedCred'`). Backward Hirano–Toda Euler pricing shifts LVT capitalization onto Day-0 regional house prices (`-0.53%` `Rural` to `-4.03%` `Auckland` under Plan B MIT at zero spread delta, or `-5.30%` including `SS1` debt-spread compression; `-0.75%` to `-5.55%`/`-5.91%` under `'PreAnnounced'`), while normalized forward-Guvenen wage/equity progress removes early-`SS1` and `SS2`-launch quasi-static overstatement and enforces strict node-timestamp pre-unlock causality (`0.00e+00` leakage prior to `T_phase2_yr` across both Plan A Year 15 and Plan B Year 20) alongside `PreAnnounced >= EarnedCred >= Unannounced_MIT` ordering. `Spatial_GE_Mode = 'QuasiStatic'` enables same-schedule static-vs.-dynamic ablation, and `Couple_Demog_MPL = true` activates transitional demographic MPL labor-dilution feedback (`FactorPath.L_rel_TxN`).

### 7.4 Constructive 11-Layer Supermodular Attribution, End-to-End Wedge Mechanics, & 3D LTFM Sinkhole Surface (`Plot_Counterfactuals_And_MirrorInvestments.m` & `Plot_Doc3_CoalitionSynergies_And_LTFMSinkhole.m`)

To decompose the multiphase Consumption-Equivalent welfare trajectory (`T1` rows `SS1_1..3` and `SS2_1..3`) into its underlying isolated policy levers and non-linear dynamic complementarity wedges across cohort entry years $`c \in \lbrack -10, +60 \rbrack`$ and regions $`k \in \lbrace \mathrm{Rural}, \mathrm{Small}, \mathrm{Large}, \mathrm{Auckland}, \mathrm{National} \rbrace`$, `Plot_Counterfactuals_And_MirrorInvestments.m` evaluates a sequential Topkis (1998) supermodular policy lattice over the three-tier structural parameter vector:

$$
\Phi = \left(\Phi_{\mathrm{HC}}, \Phi_{\mathrm{Spatial}}, \Phi_{\mathrm{Fiscal}}\right)
$$

Let $`W_k(\Phi)`$ denote the expected lifetime Consumption-Equivalent welfare functional of a newborn cohort launching in region *k* relative to the *SS0* baseline $`\Phi_0`$ (at CRRA curvature $`\eta_c = 2.0`$ in `ReturnFn_SpatialHH.m`):

$$
\mathrm{CE}_k\left(\Phi\right) = \left( \frac{\int V_k\left(a_1, h_1, \theta_{c,1}, z_1, j=1; \Phi\right) d\mu_{1,k}\left(\Phi\right)}{\int V_k\left(a_1, h_1, \theta_{c,1}, z_1, j=1; \Phi_0\right) d\mu_{1,k}\left(\Phi_0\right)} \right)^{\frac{1}{\phi_{nd}\left(1 - \eta_c\right)}} - 1
$$

Rather than relying on an arbitrary path-dependent Shapley residual, `Plot_Counterfactuals_And_MirrorInvestments.m` constructs an **11-Layer Supermodular Hierarchy** (`Table 19` & `Table 19E`, rationalized under the 50/50 surplus rule with zero cross-stack double-counting) by evaluating the **7 Isolated Policy Factors** standalone (where equilibrium prices and the newborn distribution respond only to lever *m*) and interleaving the **4 Named Dynamic Complementarity Wedges**:

$$
\Delta \mathrm{CE}_{k,m}^{\mathrm{iso}} \equiv \mathrm{CE}_k\left(\Phi_0 + \Delta \Phi_m\right), \qquad \Delta_{\mathrm{syn},w} \equiv \mathrm{CE}_k\left(A_w \cup B_w\right) - \mathrm{CE}_k\left(A_w\right) - \mathrm{CE}_k\left(B_w\right) > 0
$$

$$
\mathrm{CE}_k^{\mathrm{SS2}} = \underbrace{\sum_{m \in \lbrace 1,2,4,5,6,9,10 \rbrace} \Delta \mathrm{CE}_{k,m}^{\mathrm{iso}}}_{\mathrm{7~Isolated~Factors~(+12.28~pp,~68.3\%~core~share)}} + \underbrace{\sum_{w \in \lbrace 3,7,8,11 \rbrace} \Delta \mathrm{CE}_{k,w}^{\mathrm{wedge}}}_{\mathrm{4~Synergy~Wedges~(+5.71~pp,~31.7\%~core~share)}} = +20.19\,\mathrm{pp~CE~(NZ~Core~50/50;~+22.06~pp~w/~Arts;~+20.34~pp~FI)}
$$

#### 7.4.1 Proposition `[2B-Prop-Wedge1]`: Breakdown of Hulten Cost-Share Sufficiency and the Wedge Additionality Identity

Let aggregate steady-state output (or certainty-equivalent welfare) $`Y`$ be generated by a twice-continuously differentiable constant-elasticity-of-substitution (CES) operator over converted factor services $`\mathbf{X} = (X_1, \dots, X_K)`$ with elasticity of substitution $`\sigma \in (0, \infty)`$:

$$
Y(\mathbf{X}) = A \left( \sum_{k=1}^{K} \omega_k X_k^{\frac{\sigma - 1}{\sigma}} \right)^{\frac{\sigma}{\sigma - 1}}, \qquad \sum_{k=1}^{K} \omega_k = 1, \quad \omega_k > 0
$$

Suppose policy lever $`k`$ governs a nominal budget outlay $`B_k = P_k Q_k`$ with baseline output expenditure share $`s_{B,k} = B_k / Y > 0`$, purchasing raw input quantity $`Q_k`$ at unit price/cost index $`P_k`$, which maps into effective factor throughput via a structural conversion multiplier $`\varepsilon_k > 0`$ (capturing thermodynamic conversion efficiency, pedagogical throughput, or unpaid Waring/civic volunteer amplification):

$$
X_k = \varepsilon_k Q_k = \frac{\varepsilon_k B_k}{P_k}
$$

Let $`\eta_k = \frac{\partial \ln Y}{\partial \ln X_k}`$ denote the structural output elasticity of converted factor $`X_k`$, and define the **shadow-to-market wedge** $`\mu_k \ge 0`$ as the ratio of the social marginal product of raw input $`Q_k`$ to its nominal market/fiscal unit price $`P_k`$:

$$
\mu_k = \frac{\varepsilon_k (\partial Y / \partial X_k)}{P_k}
$$

Then:

1. **Exact First-Order Wedge Additionality Identity:** Along any local policy perturbation $`(d B_k, d P_k, d \varepsilon_k)`$ holding $`X_{-k}`$ fixed, the **Hulten Leverage Ratio** $`\Lambda_k^Y = d Y / d B_k = (d \ln Y) / (s_{B,k} \, d \ln B_k)`$ satisfies:

$$
\Lambda_k^Y = \left( \frac{\eta_k}{s_{B,k}} \right) \left( 1 + \frac{d \ln \varepsilon_k - d \ln P_k}{d \ln B_k} \right) = \mu_k \left( 1 + \frac{d \ln \varepsilon_k - d \ln P_k}{d \ln B_k} \right)
$$

2. **Three Degenerate vs. Super-Unitary Regimes:**
   * **Neoclassical Cost-Share Benchmark (Hulten Sufficiency):** If pricing reflects social marginal product ($`\mu_k = 1`$) and both conversion efficiency and unit input prices are invariant to nominal spend ($`d \ln \varepsilon_k = d \ln P_k = 0`$), then $`\eta_k = s_{B,k}`$ and $`\Lambda_k^Y = 1`$.
   * **Baumol / Rent-Capture Attenuation:** Under inelastic factor supply or regional cost-of-living absorption where nominal spending inflates unit prices ($`d \ln P_k / d \ln B_k = \kappa_k \in \lbrack 0, 1 \rbrack`$) without raising conversion efficiency ($`d \ln \varepsilon_k = 0`$), leverage collapses to $`\Lambda_k^Y = \mu_k (1 - \kappa_k)`$, vanishing identically ($`\Lambda_k^Y \to 0`$) under complete price capture ($`\kappa_k \to 1`$).
   * **Complementarity-Amplified Bottleneck & Second-Order Synergy Wedge:** Under strict factor complementarity ($`\sigma < 1`$), for any rationed public or biophysical bottleneck $`X_k`$ undersupplied relative to unconstrained optimum, $`\eta_k > s_{B,k}`$ ($`\mu_k > 1`$), and every pair of distinct bottlenecks $`j \neq k`$ exhibits strictly supermodular cross-partial synergy:

$$
\frac{\partial^2 Y}{\partial X_j \partial X_k} = \frac{1}{\sigma} \frac{\eta_j \eta_k Y}{X_j X_k} > 0
$$

Consequently, simultaneous expansion across complementary bottlenecks $`\mathcal{S} \subseteq \lbrace 1, \dots, K \rbrace`$ generates a strictly positive **Constructive Synergy Wedge** ($`\Delta Y_{\mathcal{S}} - \sum_{k \in \mathcal{S}} \Delta Y_{\lbrace k \rbrace} > 0`$) whose magnitude scales inversely with $`\sigma`$.

---

##### Proof of `[2B-Prop-Wedge1]`

**Part 1 (First-Order Identity and Shadow Wedge Equivalence).**
Differentiating the CES aggregator $`Y(\mathbf{X})`$ with respect to $`X_k`$ yields:

$$
\frac{\partial Y}{\partial X_k} = A^{\frac{\sigma - 1}{\sigma}} \omega_k \left( \frac{Y}{X_k} \right)^{\frac{1}{\sigma}} \Rightarrow \eta_k = \frac{X_k}{Y} \frac{\partial Y}{\partial X_k} = A^{\frac{\sigma - 1}{\sigma}} \omega_k \left( \frac{X_k}{Y} \right)^{\frac{\sigma - 1}{\sigma}}
$$

Substituting $`X_k = \varepsilon_k B_k / P_k`$ and $`s_{B,k} = B_k / Y`$ into the ratio $`\eta_k / s_{B,k}`$ establishes exact equivalence with the shadow-to-market wedge $`\mu_k`$:

$$
\frac{\eta_k}{s_{B,k}} = \frac{(X_k / Y)(\partial Y / \partial X_k)}{B_k / Y} = \frac{(\varepsilon_k B_k / P_k)(\partial Y / \partial X_k)}{B_k} = \frac{\varepsilon_k (\partial Y / \partial X_k)}{P_k} = \mu_k
$$

Now take the logarithmic differential of $`X_k = \varepsilon_k B_k P_k^{-1}`$:

$$
d \ln X_k = d \ln \varepsilon_k + d \ln B_k - d \ln P_k
$$

Holding $`X_{-k}`$ constant, $`d \ln Y = \eta_k \, d \ln X_k`$. Dividing both sides by $`s_{B,k} \, d \ln B_k`$ and noting that $`(d \ln Y) / (s_{B,k} \, d \ln B_k) = (d Y / Y) / (d B_k / Y) = d Y / d B_k = \Lambda_k^Y`$ yields:

$$
\Lambda_k^Y = \frac{\eta_k}{s_{B,k}} \frac{d \ln X_k}{d \ln B_k} = \left( \frac{\eta_k}{s_{B,k}} \right) \left( 1 + \frac{d \ln \varepsilon_k - d \ln P_k}{d \ln B_k} \right) = \mu_k \left( 1 + \frac{d \ln \varepsilon_k - d \ln P_k}{d \ln B_k} \right)
$$

**Part 2 (Regime Limits and Supermodular Synergy Wedge).**
1. Under competitive marginal-product pricing ($`P_k = \varepsilon_k \, \partial Y / \partial X_k`$), $`\mu_k = 1 \Leftrightarrow \eta_k = s_{B,k}`$ [Ref 9, 33, 60]. Setting $`d \ln \varepsilon_k = d \ln P_k = 0`$ immediately gives $`\Lambda_k^Y = 1`$.
2. Setting $`d \ln \varepsilon_k = 0`$ and $`d \ln P_k = \kappa_k \, d \ln B_k`$ gives $`\Lambda_k^Y = \mu_k (1 - \kappa_k)`$, which equals $`0`$ at $`\kappa_k = 1`$.
3. Under strict complementarity ($`0 < \sigma < 1`$), the exponent $`\frac{\sigma - 1}{\sigma} < 0`$. Thus $`\eta_k = A^{\frac{\sigma - 1}{\sigma}} \omega_k (X_k / Y)^{\frac{\sigma - 1}{\sigma}}`$ is strictly decreasing in $`X_k / Y`$: as any rationed input $`X_k`$ becomes scarce relative to aggregate output ($`X_k / Y \to 0`$), its structural elasticity $`\eta_k \to 1`$ even as its nominal budget share $`s_{B,k} = P_k Q_k / Y`$ remains bounded or small under statutory rationing or unpriced Waring/volunteer inputs, forcing $`\eta_k / s_{B,k} = \mu_k \gg 1`$.

Finally, differentiating $`\partial Y / \partial X_k = \eta_k Y / X_k`$ with respect to $`X_j`$ ($`j \neq k`$) using $`\partial \ln \eta_k / \partial \ln X_j = -\frac{\sigma - 1}{\sigma} \eta_j`$:

$$
\frac{\partial^2 Y}{\partial X_j \partial X_k} = \frac{Y}{X_k} \frac{\partial \eta_k}{\partial X_j} + \frac{\eta_k}{X_k} \frac{\partial Y}{\partial X_j} = \frac{\eta_j \eta_k Y}{X_j X_k} \left( 1 - \frac{\sigma - 1}{\sigma} \right) = \frac{1}{\sigma} \frac{\eta_j \eta_k Y}{X_j X_k} > 0
$$

By Topkis's Monotonicity / Taylor's Theorem on $`\mathbb{R}_{++}^K`$, strict positivity of all off-diagonal Hessians guarantees that joint policy activation over $`\mathcal{S}`$ ($`\vert \mathcal{S} \vert \ge 2`$) strictly exceeds the sum of isolated single-lever perturbations:

$$
\Delta Y_{\mathcal{S}} - \sum_{k \in \mathcal{S}} \Delta Y_{\lbrace k \rbrace} = \sum_{{j, k \in \mathcal{S}, j < k}} \int_{0}^{1} \int_{0}^{1} \frac{\partial^2 Y(\mathbf{X}_0 + u \Delta \mathbf{X}_{\lbrace j \rbrace} + v \Delta \mathbf{X}_{\lbrace k \rbrace})}{\partial X_j \partial X_k} \Delta X_j \Delta X_k \, du \, dv + \mathcal{O}(\Vert \Delta \mathbf{X} \Vert^3) > 0
$$

with first-order cross-synergy scaling proportionally to $`1 / \sigma`$. $`\mathrm{Q.E.D.}`$

#### 7.4.2 Tier-by-Tier Decomposition of the Rationalized 11-Layer Hierarchy (`Table 19` & `Table 19E`)

* **1. Tier 1 — Dual-Gate Human Capital Stack (+5.85% CE Nat.) & Wedge 1 (`L03_WEDGE1_DualGate_HC_Synergy` = +1.51% CE Nat., 8.4% Core Share):**
   * *Isolated Factors:* Layer 1 evaluates Gate 1 First-2,000-Days wraparound alone ($`G_{\mathrm{ECE},1}: 0.045 \to 0.130`$ with unscaled mentoring, yielding **+2.65% CE**). Layer 2 evaluates Gate 2 Montessori / *Tuakana–Teina* mentoring alone ($`G_{\mathrm{ECE},2}: 0.045 \to 0.105`$ and $`M_{\mathrm{mentor}} \to 1`$ at baseline $`G_{\mathrm{ECE},1} = 0.045`$, yielding **+1.69% CE**).
   * *Structural Complementarity Mechanism:* In `HumanCapital_Lifecycle_aprimeFn.m`, Stage 1 exhibits high substitutability ($`\varphi_1 = +0.35`$, $`\sigma_1 = 1.54 > 1`$) while Stage 2 operates as a Cunha–Heckman harmonic-mean bottleneck ($`\varphi_2 = -0.95`$, $`\sigma_2 = 0.513 < 1`$) subject to per-step unbanked skill depreciation $`\delta_{\theta,\mathrm{fade}} = 0.14 w_2`$ above $`\theta_{\mathrm{base}} = 0.78`$ alongside the `0.22` adolescent psychosocial/distress hazard base (`lambda_psy_raw` / `Delta_Adol`). The cross-partial derivative of Stage-2 CES skill output $`\theta_c^{\mathrm{ces},2}`$ with respect to retained early skill $`\theta_{c,\mathrm{ret}}`$ and Stage-2 inputs $`X_m \in \lbrace I_{\mathrm{tot},2}, h_p^{\mathrm{safe}} \rbrace`$ is strictly positive:

$$
\frac{\partial^2 \theta_c^{\mathrm{ces},2}}{\partial \theta_{c,\mathrm{ret}} \partial X_m} = \left(1 - \varphi_2\right) \gamma_{2,\mathrm{self}} \gamma_{2,m} \left(\theta_c^{\mathrm{ces},2}\right)^{1 - 2\varphi_2} \left(\theta_{c,\mathrm{ret}} X_m\right)^{\varphi_2 - 1} > 0 \qquad \left(1 - \varphi_2 = 1.95\right)
$$

   * Deploying Layer 1 without Layer 2 (`P0_Early_0to5` in `Counterfactuals_LeeSeshadri_4Region.m`) erodes unbanked early skill gains above $`\theta_{\mathrm{base}}`$ across Stage 2 (`delta_theta_fade = 0.14 w_2` per step; ~22% cumulative adolescent gate erosion) and leaves household/psychosocial distress shocks unbuffered. Deploying Layer 2 without Layer 1 (`P1P2_Late_6to17`) feeds a depleted baseline $`\theta_{c,\mathrm{ret}}`$ from the **25.79%** $`i_c^{\star} = 0`$ birth corner into the $`\varphi_2 = -0.95`$ bottleneck. Deploying both gates jointly arrests unbanked fade-out ($`(1 - M_{\mathrm{trust}})\delta_{\theta,\mathrm{fade}} \to 0`$), activates the downward *tuakana* scaffolding multiplier ($`\kappa_{\mathrm{down}} = 0.15`$), and generates the supermodular residual:

$$
G_{\mathrm{ECE},1}^{\mathrm{eff}} = \left(\kappa_{\mathrm{kaiako}} G_{\mathrm{ECE},1}\right)\left(1 + \kappa_{\mathrm{down}} M_{\mathrm{mentor}}\right) + w_{\mathrm{wh\bar{a}nau},1} K_{\mathrm{wh\bar{a}nau}}^{+}
$$

$$
\Delta \mathrm{CE}_{k,\mathrm{Wedge1}} = \mathrm{CE}_k\left(\Delta G_{\mathrm{ECE},1}, \Delta G_{\mathrm{ECE},2}\right) - \Delta \mathrm{CE}_{k,\mathrm{ECE1}}^{\mathrm{iso}} - \Delta \mathrm{CE}_{k,\mathrm{Tuakana}}^{\mathrm{iso}} = +1.51\,\mathrm{pp~CE~(NZ)},\quad +1.08\,\mathrm{pp~CE~(FI)}
$$

* **2. Tier 2 — Spatial, LVR & Enterprise Stack (+4.62% CE Nat.) & Wedge 2 (`L07_WEDGE2_LVR_Whanau_Synergy` = +1.03% CE Nat., 5.7% Core Share):**
   * *Isolated Factors:* Layer 4 ($`\tau_a = 0.015`$ and $`\tau_b: 0.25 \to 0.18`$, yielding **+2.44% CE**), Layer 5 (universal Age-20 Youth Capital Grant $`E: 0.065 \to 0.080`$, yielding **+0.99% CE**), and Layer 6 (Labrousse–Perdereau spatial transfer $`T_k`$, yielding **+0.16% CE after 82%–85% SS2 transfer retirement** via $`T_k^{\mathrm{SS2}} = T_k^{\mathrm{SS0}} + (1 - \psi_{\mathrm{retire},T})(T_k^{\mathrm{SS1}} - T_k^{\mathrm{SS0}})`$ with $`\psi_{\mathrm{retire},T} = 0.850`$, recycling `-0.64 pp` of PAYE relief into Layer 10 [Ref 49, 56]).
   * *Structural Complementarity Mechanism:* In `ReturnFn_SpatialHH.m` and post-hoc tenure ledgers, young households achieve full LVR deposit access ($`\ell_{\mathrm{LVR}} = 1`$) and transition onto homeowner user cost $`rh_k`$ once initial net worth plus skill-capitalized grant equity clears the Kiyotaki et al. (2024) 20% down-payment hurdle:

$$
a_1 + E_{\mathrm{cap}}\left(h_1, j=1\right) \ge \xi_k Q_k\left(\tau_a, \tau_b\right), \qquad \xi_k = 0.20
$$

   * In high-cost metropolitan markets ($`Q_{\mathrm{Auckland}} = 3.10`$ in *SS0*, requiring $`\xi_k Q_k = 0.620`$), providing $`E = 0.080`$ alone leaves cash-poor young adults below the deposit cliff, while cooling *Q_k* by **-10.5%** via $`\tau_a`$ and $`\tau_b`$ alone lowers the hurdle to `0.555` without supplying the seed equity to cross it. Simultaneously, cooling *Q_k* raises the elder housing stability multiplier $`\Phi_{\mathrm{home}}(p_{\mathrm{super}}, Q_k) = (p_{\mathrm{super}}/0.180)(Q_{k,0}/Q_k)^{0.35} > 1`$, anchoring *kaumātua* and aunties in urban neighborhoods and cutting childhood rental transience. Wedge 2 measures the mass of young households pushed across $`\xi_k Q_k`$ and anchored near extended *whānau* by the joint operation of Layers 4, 5, and 6:

$$
\Delta \mathrm{CE}_{k,\mathrm{Wedge2}} = \mathrm{CE}_k\left(\Phi_{\mathrm{Spatial}}\right) - \left(\Delta \mathrm{CE}_{k,\mathrm{TaxRebal}}^{\mathrm{iso}} + \Delta \mathrm{CE}_{k,E}^{\mathrm{iso}} + \Delta \mathrm{CE}_{k,T}^{\mathrm{iso}}\right) = +1.03\,\mathrm{pp~CE~(NZ)},\quad +0.73\,\mathrm{pp~CE~(FI)}
$$

* **3. Tier 3 — Cross-Stack Human Capital × Spatial/Enterprise Interaction (`L08_WEDGE3_CrossStack_HC_x_Spatial` = +2.15% CE Nat., +2.24% Small / +2.18% Akl, 12.0% Core Share):**
   * *Structural Complementarity Mechanism:* Wedge 3 is the single largest complementarity term in the model, capturing four general-equilibrium cross-derivatives between the Dual-Gate Human Capital Stack ($`\Phi_{\mathrm{HC}}`$, expanding the thriving $`h_6\text{--}h_7`$ launch share from **23.5% to 65.0%**) and the Spatial/Enterprise Stack ($`\Phi_{\mathrm{Spatial}}`$, shifting the infinite-horizon firm distribution $`\Gamma_k(a_f, z_f)`$ toward high-productivity enterprises $`z_{h,k}`$ and cooling *Q_k*): (i) *Firm–Worker Assortative Matching* in `Solve_Spatial_GE_Loop.m`, where $`\frac{\partial^2 Y_k}{\partial Z_k \partial H_k} = (1 - \alpha_k) K_k^{\alpha_k} H_k^{-\alpha_k} > 0`$; (ii) *Domestic Graduate Retention* in the 4 × 5 Gumbel sorting operator $`\Pi_{\mathrm{mig}}`$, where coupling $`\Phi_{\mathrm{HC}}`$ with $`\Phi_{\mathrm{Spatial}}`$ raises domestic continuation values $`V_{m,t}(a_1 + E - \kappa_{k \to m}, h_1, \theta_{c,1}, z_1, 1)`$ relative to $`V_{\mathrm{Abroad},t}`$, cutting national youth emigration from **10.93% to 7.60%** (~3,550 skilled graduates/yr retained); (iii) *Relief of the Kaiako Housing-Affordability Supply Deflator* $`G_{\mathrm{ECE},s}^{\mathrm{eff}}(Q_k)`$ (formalized in [Document 2T](Document%202T.md)); and (iv) **Regional `z_l` to `z_h` Job Upgrading & Monopsony Relief** ($`\Delta \mu_{z,k} > 0`$, [Ref 49, 56]), where breaking farm-gate wholesale monopsony and anchoring `1.60x–2.16x` local food-hub procurement multipliers shifts rural and provincial workers from low-wage `z_l` draws into high-productivity `z_h` enterprises ($`\frac{\partial^2 Y_k}{\partial \mu_{z,k} \partial H_k} > 0`$), allowing 82%–85% of the SS1 geographic transfer to retire.

$$
\Delta \mathrm{CE}_{k,\mathrm{Wedge3}} = \mathrm{CE}_k\left(\Phi_{\mathrm{HC}} \cup \Phi_{\mathrm{Spatial}}\right) - \mathrm{CE}_k\left(\Phi_{\mathrm{HC}}\right) - \mathrm{CE}_k\left(\Phi_{\mathrm{Spatial}}\right) = +2.15\,\mathrm{pp~CE~(NZ~Nat.)},\quad +1.53\,\mathrm{pp~CE~(FI~Nat.)}
$$

* **4. Tier 4 — Fiscal, Super-64 & 2nd-Generation Dynastic Harvest Stack (+5.36% CE Nat.) & Wedge 4 (`L11_WEDGE4_Fiscal_TFR_2ndGen_Closure` = +1.01% CE Nat., 5.6% Core Share):**
   * *Isolated Factors:* Layer 9 evaluates the domestic sovereign spread compression ($`\Delta r = -36\ \mathrm{to}\ -60\ \mathrm{bps}`$) from the 50% Sovereign Debt-Sinking allocation $`\Omega_{\mathrm{debt},t} = 0.50 \Omega_{\mathrm{reform},t}`$ in the national asset-market clearing condition:

$$
\sum_{k=1}^{4} \omega_{F,k} \int \left(k_k\left(a_f, z_f\right) - a_f\right) d\Gamma_{k,t} + B_{\mathrm{gov},t} = \sum_{k=1}^{4} \omega_{HH,k,t} \int a_{\mathrm{fin}} d\mu_{k,t} + B_t^{\ast}
$$

   yielding **+0.98% CE**. Layer 10 evaluates the **-3.75 pp** working-age PAYE tax cut ($`\tau_l: 0.2200 \to 0.1825`$, including `-0.64 pp` funded by retiring 85% of the SS1 geographic transfer) paired with lowering universal NZ Superannuation to Age 64 ($`\Phi_{\mathrm{time}}(64) = 1.081`$, yielding **+3.37% CE**).
   * *Structural Complementarity Mechanism:* Wedge 4 captures the closed-loop dynastic and demographic fixed point at $`t \ge 25`$ (`Jump 2` in `T1` row `SS2_3_LongRun_GE_EndoIntergen`): (i) in `FertilityBargaining_Module.m`, combining universal ECE ($`G_{\mathrm{ECE},1}`$), lower housing user costs ($`Q_k \downarrow`$), the **-3.75 pp** PAYE cut, and the **+8.1%** Age-64 *Kuia/Koroua* time boost lifts cooperative marital bargaining surplus $`S_f(n_f)`$ under hyperbolic discounting ($`\beta_{\mathrm{hyp}} = 0.72`$), raising realized national TFR from **1.66 to 1.87** and stabilizing the OLG fiscal dependency ratio $`D_{\mathrm{super},t}`$; and (ii) in `Build_IntergenTransitionMatrix.m`, the first reformed cohort enters parenthood with stationary distribution $`\mu_{1,k}^{\mathrm{SS2}}`$, transmitting higher parental human capital $`h_p^{\mathrm{safe}}`$ and lower distress incidence into the second generation via $`T_{\mathrm{IG}}: Q_h \times Q_a \times \Pi_{\mathrm{mig}}`$.

Finally, `Plot_Doc3_CoalitionSynergies_And_LTFMSinkhole.m` (`Tables 21 & 22` in [Document 3](Document%203.md)) maps this 11-layer system onto (i) the **3D Macroeconomic Welfare Surface** over Net Core Crown Debt ($`B_{\mathrm{gov}}/Y`$ from **15% to 200%** of GDP) and working-age PAYE tax rates ($`\tau_l`$ from **17% to 34%**) — contrasting the endogenous Treasury LTFM sinkhole (**-16.21% CE** at **185%** debt / **28.2%** PAYE) and an unfunded **3.0%-of-GDP** (**+1.8%** of GDP / **+NZD 8.0B/yr**) defense commitment (**-21.69% CE**) against the rationalized 50/50 *SS1* → *SS2* trajectory (**+20.19% CE** Core / **+22.06% CE** w/ Arts & Civic, or **+14.47% CE** while sustaining the **3.0%** GDP defense commitment) — and (ii) the 4 × 4 **Coalition Complementarity Matrix** (`Table 22`), where the **+6.39% CE** core sequential wedge total partitions into **+1.51% CE** of intra-Coalition-1 dual-gate synergy (`Wedge 1`) and **+4.19% CE** of off-diagonal inter-coalition wedges (`Wedges 2, 3, and 4`).

### 7.5 Zero-Dependency Interactive HTML5 Explorers: SVG Sankey Serialization (`exportSankeyToHTML.m`) & 5-View Policy Mirage / Actuarial Workbench (`igwelfare_policy_mirage_explorer.html`)
When the external MATLAB File Exchange `SSankey.m` class (Zhaoxu Liu / `slandarer`, FEX #75813; optional plotting dependency) renders gradient ribbons on an axes where `set(ax, 'YDir', 'normal')` is applied post-draw, the internal $`4 \times N_{\mathrm{strips}}`$ normal-offset quad vertices invert the vertical tangent sign $`(-dy, dx)`$, which causes direct vertex polygon exports to exhibit sub-pixel vertical striping and mid-span bowtie pinching on steep diagonal ribbons. `exportSankeyToHTML.m` eliminates both artifacts by extracting only the exact left and right block attachment spans $`\lbrack y_{L,\mathrm{bot}}, y_{L,\mathrm{top}} \rbrack`$ at $`x_L`$ and $`\lbrack y_{R,\mathrm{bot}}, y_{R,\mathrm{top}} \rbrack`$ at $`x_R`$, and reconstructing parallel upper and lower rails over $`\tau \in \lbrack 0, 1 \rbrack`$ via the smooth cosine S-curve $`s(\tau) = \frac{1}{2}(1 - \cos(\pi \tau))`$:

$$
y_{\mathrm{top}}\left(\tau\right) = y_{L,\mathrm{top}} + s\left(\tau\right)\left(y_{R,\mathrm{top}} - y_{L,\mathrm{top}}\right), \qquad y_{\mathrm{bot}}\left(\tau\right) = y_{L,\mathrm{bot}} + s\left(\tau\right)\left(y_{R,\mathrm{bot}} - y_{L,\mathrm{bot}}\right)
$$

Because the vertical thickness at every horizontal station $`\tau \in \lbrack 0, 1 \rbrack`$ satisfies $`y_{\mathrm{top}}(\tau) - y_{\mathrm{bot}}(\tau) = (1 - s(\tau)) H_L + s(\tau) H_R > 0`$, every web SVG `<path>` is strictly non-self-intersecting, smooth, and 10x smaller in file size, while supporting interactive click inspection, collision-avoiding narrative callout placement, and 2-level (`Gate -> Block`) keyboard arrow-key traversal across the full 72-panel (`2 Profiles x 3 Modes x 6 Regions x 2 Ledgers`) `igwelfare_sankey_explorer.html` workbench.

Complementing the cross-sectional Sankey explorer (`docs/igwelfare_sankey_explorer.html`—which exposes live `Consolidated General-Gov` vs. `Crown-Only` scope switching and embedded 64-year `Local Council Rates & Sector 4B Maintenance Dividend` profiles across NZ and Finland) and Citizens' Assembly Clearinghouse explorer (`docs/igwelfare_clearinghouse_explorer.html`, synced headlessly via `scripts/sync_html_explorers.py`), the standalone client-side HTML5 + Canvas workbench **`docs/igwelfare_policy_mirage_explorer.html`** features collapsible policy-block sidebars (keeping the Energy & `NDC` block adjacent to target charts), continuous **North/South Datacenter Conditionality Sliders (`phi_DC_N`, `phi_DC_S` in `[0%, 100%]`)**, the complete Convention-2 policy algebra, the lower-triangular `LTFM` snowball debt operator, the exact $`2^m`$ active-lane Shapley–Owen decomposition, and the regional ACC / Treasury Circular 2024/15 continuation valuation operator in zero-dependency JavaScript across five synchronized analytical views: (**View A**) Individual & Logical-Group Multipliers, (**View B**) Colon-Split Sequential Additionality Waterfall & Order-Invariant $`2^m`$ Shapley Attribution, (**View C**) `2023–2065` `LTFM` Debt-Crossover & Welfare Trajectories (contrasting Clean-Base `SS1`/`SS2` against post-2024 "digging out of a hole" recovery paths), (**View D**) the 7-Framework Public-Finance & Actuarial Translator, and (**View E**) Live Policy-Driven Regional & National ACC Actuarial Fiscal and `WideGDP` Continuation Curves.

### 7.6 The 13-Wave *Te Kāhui Waka* Schedule, Coase–North Commissioning Friction, Lucas–Hayashi Adjustment Costs, & Arrow–Deming Learning (`Configure_TimeGrid_Params.m` & `Plot_Doc1D_TeKahuiWakaSequencing.m`)

To evaluate realistic implementation constraints alongside the Decadal Orbital Launch Windows in **Document 1D**, Section 8 of `Configure_TimeGrid_Params.m` and `Plot_Doc1D_TeKahuiWakaSequencing.m` parameterize three operational frictions governing the deployment of program $`m \in \lbrace \mathrm{ECE}_1, \mathrm{Mentor}_2, \mathrm{Grant}_E, \mathrm{Elec}_{\bar{e}} \rbrace`$ across region $`k \in \lbrace \mathrm{Rural}, \mathrm{Small}, \mathrm{Large}, \mathrm{Auckland} \rbrace`$:

1. **Coase–North Commissioning Friction ($`\tau_{\mathrm{fric}}(t)`$) & Arrow (1962) / Deming (1986) Inter-Wave Learning ($`\gamma_{\mathrm{learn}} = 0.45`$):** Let $`\mathcal{L}_m(t - 1) = \sum_{\tau=1}^{t-1} \sum_{k^{\prime}} \omega_{k^{\prime}} s_{k^{\prime},m}(\tau)`$ denote cumulative national operational experience accumulated across prior regional waves up to year $`t - 1`$. Commissioning overhead decays exponentially from its Day-1 uncalibrated level $`\tau_{\mathrm{fric},0} = 0.280`$ toward the mature *Whānau Ora* high-trust floor $`\tau_{\mathrm{fric},\min} = 0.035`$ as vanguard waves debug contracting, curriculum translation, and IDI data-sharing protocols.
2. **Lucas (1967) / Hayashi (1982) Quadratic Workforce Bottleneck Penalty ($`\phi_{\mathrm{adj}} = 0.18`$):** Attempting to hire and certify $`\Delta s_{k,m}(t)`$ of a region's *kaiako* and *Tuakana* mentoring workforce in a single year against an inelastic 3-year tertiary training pipeline imposes a quadratic surge penalty $`\phi_{\mathrm{adj}}(\Delta s_{k,m}(t))^2`$.
3. **Consecutive Front-Loading of Electrification Grants (`ebar_elec_relief_share = [0.28, 0.25, 0.18, 0.14]`):** Because `Rural` ($`\bar{e}_k = 0.048`$) and `Small` ($`\bar{e}_k = 0.036`$) households face mandatory transport and energy subsistence floors 2.25x to 3.00x higher than `Auckland` ($`\bar{e}_k = 0.016`$) while `Large` and `Auckland` possess deep private home-equity capital for early adopters to self-fund electrification, public *Rewiring Aotearoa* grants [Ref 46] are deployed in **three consecutive waves to `Rural + Small` first (`Waves 1–3`, reaching 100% provincial coverage at Year 3)**, then **`Large` (`Waves 4–6`)**, and finally **`Auckland` (`Waves 7–9`)**.

Combining local adoption maturation $`(1 - \delta_{\mathrm{adopt}} \exp(-\lambda_{\mathrm{adopt}}(t - t_{k,m}^0)))`$, inter-wave learning, and quadratic bottleneck relief yields the **Effective Delivery Multiplier** $`\eta_{k,m}(t) \in (0, 1\rbrack`$ applied to the statutory reform increments in `Configure_TimeGrid_Params.m` and `Run_Welfare_Decomposition.m`:

$$
\eta_{k,m}\left(t\right) = \left(1 - \delta_{\mathrm{adopt}} e^{-\lambda_{\mathrm{adopt}}\left(t - t_{k,m}^0\right)}\right) \cdot \left\lbrack 1 - \tau_{\mathrm{fric},\min} - \left(\tau_{\mathrm{fric},0} - \tau_{\mathrm{fric},\min}\right) e^{-\gamma_{\mathrm{learn}} \mathcal{L}_m\left(t-1\right)} \right\rbrack \cdot \left\lbrack 1 - \phi_{\mathrm{adj}} \left(\Delta s_{k,m}\left(t\right)\right)^2 \right\rbrack
$$

| **`Params` Field Name** | **Symbol** | **Calibrated Value** | **Structural Role in `Configure_TimeGrid_Params.m` & `Run_Welfare_Decomposition.m`** |
| :--- | :---: | :---: | :--- |
| `Params.Rollout_Mode` | — | `'TeKahuiWaka'` | Toggles `'TeKahuiWaka'` (13-Wave phased rollout), `'SingleShot'` (penalized Day-1 step shock), or `'Frictionless_Textbook'`. |
| `Params.tau_friction_0` | $`\tau_{\mathrm{fric},0}`$ | `0.280` | Day-1 uncalibrated commissioning overhead before inter-wave PDSA learning (`Document 1B, Section 4`). |
| `Params.tau_friction_floor` | $`\tau_{\mathrm{fric},\min}`$ | `0.035` | Mature *Whānau Ora* / high-trust asymptotic commissioning friction floor. |
| `Params.gamma_learning` | $`\gamma_{\mathrm{learn}}`$ | `0.450` | Arrow–Deming inter-wave learning elasticity wrt cumulative wave experience $`\mathcal{L}_m(t - 1)`$. |
| `Params.phi_adj_bottleneck` | $`\phi_{\mathrm{adj}}`$ | `0.180` | Quadratic workforce surge penalty on $`(\Delta s_{k,m})^2`$ (`0.18` for Single-Shot $`\Delta s = 1`$ vs. `0.02` for *Te Kāhui Waka* $`\Delta s = 1/3`$, an **88.9% reduction**). |
| `Params.delta_adopt_ece` | $`\delta_{\mathrm{adopt}}`$ | `0.220` | Initial local cohort adoption lag amplitude upon wave activation ($`t = t_{k,m}^0`$), converging at rate `lambda_adopt_ece = 0.350`/yr. |
| `Params.ebar_elec_relief_share` | $`\Delta \bar{e}_{\mathrm{elec},k}`$ | `[0.28, 0.25, 0.18, 0.14]` | Net compression of mandatory `ebar_energy` from *Rewiring Aotearoa* electrification grants across `[Rural, Small, Large, Auckland]` [Ref 46]. |
| `Params.eta_delivery_SS1` | $`\eta_k^{\mathrm{SS1}}`$ | `[0.955, 0.955, 0.962, 0.968]` (`TeKahuiWaka`)<br>`[0.835, 0.825, 0.810, 0.795]` (`1Shot`) | Time-averaged Phase 1 delivery yield (`SingleShot` suffers an ~18.5% implementation haircut; *Te Kāhui Waka* recovers >96% yield via PDSA learning). |
| `Params.eta_delivery_SS2` | $`\eta_k^{\mathrm{SS2}}`$ | `[0.985, 0.985, 0.988, 0.990]` (`TeKahuiWaka`)<br>`[0.910, 0.905, 0.895, 0.885]` (`1Shot`) | Time-averaged Phase 2 delivery yield in `SS2`. |
| `Params.s_active_ece_vec` | $`s_{k,\mathrm{ece}}(t)`$ | `{0, 1/3, 2/3, 1}` | Active regional coverage share for Dual-Gate ECE & Mentoring (Waves 1–9), driving convex operator mixing in `Build_IntergenTransitionMatrix.m`. |
| `Params.s_active_ygr_vec` | $`s_{k,\mathrm{ygr}}(t)`$ | `{0, 1/3, 2/3, 1}` | Active regional coverage share for Age-20 Youth Grant *E* (Waves 7–13, launching in Year 7 as Wave-1 adolescent mentees turn Age 20). |
| `Params.s_active_elec_vec` | $`s_{k,\mathrm{elec}}(t)`$ | `{0, 1/3, 2/3, 1}` | Active regional coverage share for Electrification Grants (`Rural+Small` Waves 1–3, `Large` Waves 4–6, `Auckland` Waves 7–9). |

---

### 7.7 Referee Defense Stress-Tests (`Tables 27–35`) & Core-Selecting Clearinghouse Verification (`Run_MATLAB_Test_And_Regen.m`)

To subject every general-equilibrium, fiscal, and political-economy link to hostile referee stress-testing across `NZ_Dunedin1972`, `FI_FBC1987`, and floating-currency Sweden Twin #3 (`SE_SCB1987`), `Run_MATLAB_Test_And_Regen.m` executes five core referee verification ledgers (`Tables 27–35`), extended by four-sector `SFC`, `M1–M4` mandate, and three-twin register parity ledgers (`Tables 46–49`) alongside the Citizens' Assembly Core-Selecting Pivot proof (`[2B-Prop-Core1]`):

1. **Infrastructure Springboard, Katz–Murphy 3-Tier Skill Absorption, & Brain-Drain Closure (`Compute_JobCreation_And_SkillAbsorption_Ledger.m`, `Tables 27–28B`):** Couples a 3-tier Katz–Murphy CES regional skill-demand system (`Struggling`, `Core Trades`, `Thriving Graduates`) with the public-capital frontier $`K_{\mathrm{pub}}^{\eta_G}`$ and Gumbel $`5 \times 6`$ (rolled up via `Aggregate_Rural_Regions.m` to canonical $`4 \times 5`$) emigration fixed point across five policy regimes:
   * *Supply-Only Human Capital (`Stack 1` Alone, `I_pub = 4.87%` GDP):* Expanding graduate supply without domestic `z_h` capital rotation or infrastructure renewal depresses graduate relative wages (`w_Thriving = 0.795`), spikes high-skill emigration to **`26.1%`** (`15.9%` in FI), and loses **`-58.9 kFTE`** domestic jobs (`+3.97% CE`).
   * *Unreformed `9.6%` GDP Megaproject Boom:* Doubling civil capex without procurement/capacity discipline collapses unit delivery yield to `0.260` (`74.0%` import and cost-blowout leakage), inflicting **`-313.3 kFTE`** crowding-out and **`-5.07% CE`** (`-4.79% CE` at `8.4%` GDP in FI).
   * *Synchronized Springboard (`I_pub = 6.65%` GDP NZ / `5.89%` GDP FI + `z_h` Rotation, Optimal `I_pub = 6.25%` GDP):* Lifts unit delivery yield to `0.751`, expands `z_h` productive equity to `62.2%`, compresses high-skill emigration to `10.35%` (`7.30%` FI), and creates **`+319.7 kFTE` (NZ)** and **`+180.2 kFTE` (FI)** net domestic jobs (`\vert \Delta\mathrm{OCR} \vert \le 19.6\ \mathrm{bps}`).
2. **SOE Interest-Rate Floor, Taylor-Rule `OCR` Gauge, & Pure Stack-1 Efficacy Sweep (`Compute_Referee_Macro_StressTests.m`, `Table 29`):**
   * *Block 1 (Horizontal SOE `r*` Stress):* Shutting off sovereign debt-spread compression entirely (`0 bps` pure small-open-economy horizontal `r*`) still delivers **`+8.80% CE` (`SS1`)** and **`+15.36% CE` (`SS2`)** at `18.80%` required PAYE (`+19.33% CE` under `-54 bps` net-creditor spread).
   * *Block 2 (RBNZ Taylor-Rule Peak `OCR` Impulse, `Eval_SOE_TaylorRule_Impulse.m`):* Unfunded Day-1 big-bang spending (`+248.5 bps`), upfront tax cuts (`+108.8 bps`), or unprioritized `9.6%` GDP civil wish-lists (`+529.8 bps`) trigger severe monetary crowding-out, whereas the synchronized 13-wave *Te Kāhui Waka* + dual-speed tax ramp bounds peak Taylor `OCR` response to **`15.3 bps`** (`8.2 bps` mean).
   * *Block 3 (Pure Stack-1 `CBAx` Isolation & Efficacy Breakeven `psi*_2pct`):* Setting Stack-2 enterprise/land engineering strictly to zero (`eng_A = 0`) isolates pure Stack-1 human-capital investment: `BCR_2 = 2.26x` at full fidelity (`3.83x` Whole-Compact memo), **`1.42x`** under a 50% Quebec scaling haircut (`psi = 0.50`, `+12.95% CE`), and breaks even (`BCR_2 = 1.00x` at `2%` real `SRTP`) at **`psi*_2pct = 0.28` (`28.1%` efficacy, `+10.73% CE`) in NZ** and **`0.27` in Finland**.
3. **61-Point Transition Cohort Incidence, Dual-Track `0A/0B`, & 18-Line Crown-Local Tax-Base Meters (`Compute_Cohort_Incidence_And_TaxBase_Ledger.m` & `Plot_LocalRates_And_InfraDividend.m`, `Tables 30–31`):** Evaluates balance-sheet revaluation across 22 birth/age cohorts (`Age 85` down to `Newborn` at $`t_0`$) across all 5 domestic regions (`13` columns in 5-region `Table 30`). Whereas an unphased Day-1 land-tax shock inflicts severe losses on 65-to-85-year-olds (`~10.4%` voter approval) and an unmitigated Day-0 backward-Euler LVT announcement reduces approval to `~67.1%` (`~50.4%` in Auckland), the **Decoupled Crown-Local Compact** (10-year phased LVT + `P80`/farm shield paired with co-announced Day-0 `Sector 4B` `UAGC`/rates relief, 3-year `z_h` corporate tax rotation, senior Ages 65+ estate-settlement deferral lien, and grandfathered Day-0 high-LVR transition shield) widens the dynamically stable operating envelope to **`> 75%` (`~76%` NZ / `> 78%` FI; `87.3%` inside `P0–P80`)** population-weighted living-cohort approval without diluting Day-0 primate entry-price cooling for Age-20 youth (`Omega_reinv = NZD 22.62B–22.73B/wave`) while `Table 31` (`18` lines: `12` core post-capitalization lines preserved to `1e-12` + `6` Consolidated Crown-Local MEMO lines) decomposes booked `tau_a` (`NZD 12.490B/yr` NZ / `EUR 5.585B/yr` FI) into baseline local ad-valorem property-rates replacement (`NZD 2.998B` / `EUR 0.938B`) + incremental Crown revenue (`NZD 9.492B` / `EUR 4.647B`) alongside Year-30 `Sector 4B` household rates dividends (`+NZD 12.345B/yr` NZ / `+EUR 7.557B/yr` FI) and localized Auckland Age 65–75 land-heavy adjustments (`-0.30%` to `-1.03% CE`). Complementing `Tables 30–31`, `Compute_Regional_Retention_Counterfactual_Ledger.m` (`Regional_Retention_Counterfactual_<Anchor>.csv`) sweeps iso-fiscal regional wealth-tax retention $`\phi_{\mathrm{retain}} \in \lbrack 0, 1 \rbrack`$ on the 5-region 5D Bellman manifold, proving that Piketty / *Valtionosuus* national pooling ($`\phi = 0`$) dominates origin-retained regional nest-feathering ($`\phi = 1`$) by **`+3.88 pp` (`NZ_Dunedin1972`), `+4.47 pp` (`NZ_GUiNZ2009`), and `+1.40 pp` (`FI_FBC1987`)** in national `CE%` welfare while preventing Tiebout house-price capitalization in high-amenity visitor enclaves.
4. **Frozen-Parameter Finland & Sweden Out-of-Sample Register Validation (`Compute_Finland_OutOfSample_Validation.m`, `Compute_Sweden_OutOfSample_Validation.m`, & `Compute_ThreeTwin_Comparative_Ledger.m`; `Tables 32–33, 48, 48B, & 49`):** Locking **`19/19`** deep structural parameters at `NZ_Dunedin1972` values (`0-ULP` drift) and feeding only 1967 -> 2025 Finnish institutional schedules passes **`5/5` empirical register 95% confidence intervals** (`\vert Z \vert \le 1.74`): simulated `Delta IGE = -26.1%` vs. Pekkarinen et al. (2009) `-23.0%` (`[-34%, -12%]`), entry skill variance `-19.8%` vs. `-24.0%`, `FBC1987` struggling/NEET share `5.56%` vs. `7.2%` (`[5.5%, 9.2%]`), tertiary skill lift `+16.7 pp` vs. `+15.0 pp`, and public ECEC + *peruskoulu* spend `5.54%` vs. `5.8%` GDP. Applying the identical `19/19` frozen-parameter lock to floating-currency Sweden (`SE_Grundskola1962 -> SE_SCB1987`, `Tables 48 & 48B`) clears **`4/6` Swedish `SCB` register 95% CIs**—matching *Grundskola* mobility (`-23.4%` modeled vs. `-18.5%` empirical) and Stockholm's `2.91x` housing-price multiple over rural Sweden (`2.91x` modeled vs. `2.91x` empirical under capped municipal property fees)—while leaving the two unmodeled post-1977 tertiary/applied-translation residuals unadjusted (`5.01%` vs. `7.40%` youth labour-entry struggle; `+9.25 pp` vs. `+15.50 pp` thriving launch lift reflecting Sweden's *högskolereformen* and `3.51%`-GDP `RISE`/`SciLifeLab` ecosystem; [Document 1I](Document%201I.md) and [Document 5](Document%205.md)).
5. **5D Bellman vs. Surrogate Fidelity (`Eval_Policy_Surrogate_Surface.m`, `Tables 34–35` & `Benchmark_Surrogate_Fidelity.m`):** Along canonical interior policy bundles (`Table 35`), the calibrated `Tier 2` two-channel response surface matches `Tier 1` 5D Bellman GE within **`RMSE = 0.25 pp`** and **`R^2 = 0.9963`**; across wider $`N = 48`$ Halton off-manifold stress sweeps (`Benchmark_Surrogate_Fidelity.m`), sign agreement remains **`100.0%`** ($`R^2 = 0.9625`$ on Stage-3 `CE%`, $`R^2 = 0.9835`$ on 42-year PV welfare).
6. **Proposition `[2B-Prop-Core1]` — Minimax-Incentive-Compatible Vickrey-Nearest-Core Clearing & Sub-Manifold Jacobian (`Compute_Assembly_Clearinghouse_Ledger.m` & `Benchmark_SubManifold_Jacobian.m`):** Across all $`2^5 = 32`$ Citizens' Assembly sub-coalitions ($`v(\mathcal{A}) = +38.10\ \mathrm{BNZD}`$), the **Vickrey-Nearest-Core Pivot Rule** (Day & Milgrom, 2008; Day & Cramton, 2012) minimizes maximum unilateral misreporting incentives and drives unilateral floor-shading profit on the audited 15-contract lattice to zero ($`\delta_r^{\ast} = 0`$, $`\max_{\delta_r > 0} \Delta V_r^{\mathrm{core}}(\delta_r) = 0.000\ \mathrm{BNZD}`$) with **`0/30` blocking sub-coalitions**, invariant across $`\pm 25\%`$ to $`\pm 50\%`$ Morris screening of all 10 non-SMM structural elasticities. Whereas naive split-the-slack ("Nash-style") surplus division invites **`+NZD 1.06B–1.53B`** in Myerson–Satterthwaite (1983) strategic floor-shading rents, collapses on `2026` non-convex Topkis cliffs (`0.0%` scalar Nash [1950b] viability vs. `88.0%–96.4%` cash-`OBEGAL` mirages), and rewards Nash (1953) variable-threat sabotage and pairwise *Nash-in-Nash* (Horn & Wolinsky, 1988) holdouts, pairing the Ausubel–Milgrom (2002) / Day–Cramton (2012) / Milgrom–Wilson (2020) core-selecting package pivot with public `Stats NZ IDI` telemetry restores **`98.8%–99.9%` viable closure** (`88.0%–96.3%` under Treasury's `-30%` `CBAx` haircut; formal mechanism-design comparison in [Document 2E, Section 9.3](Document%202E.md), backlog homotopy in [Document 2T, Section T6.3](Document%202T.md), sortition compact in [Document 1F, Part I](Document%201F.md), and cross-mandate / three-twin clearinghouse parity (`15/15` Core clearing across `NZ_Dunedin1972`, `FI_FBC1987`, and `SE_SCB1987`) in `Tables 47 & 49` and [Document 5](Document%205.md)).

---

### 7.8 Dynamic Surplus Portfolio GE Trajectories (`Solve_Dynamic_Surplus_Portfolio_GE.m` & `Table 36`)

Applying the 16,275-node Safeguarded Newton + Kuhn–Tucker solver formalized in [Document 2A, Section 2.7](Document%202A.md) (`Plot_Dynamic_Surplus_Portfolio_GE.m`) generates the 60-year state-contingent surplus trajectories in `Table36_Dynamic_Surplus_Portfolio_GE_<Anchor>.csv`:

| Jurisdiction & Initial Fiscal/Physical State (`Year 0`) | Kuhn–Tucker Phase I (`Years 0–11`) | Long-Run Portfolio Optimum (`s_infra*` / `s_debt*`) | Statutory `50/50` Rule Comparison (`Year 60`) |
| :--- | :--- | :---: | :--- |
| **`NZ_Dunedin1972`**<br>`Debt_0 = 42.0%` GDP, `Backlog_0 = 60.0%` | `R_infra` (`9.95% -> 12.79%`) `> R_debt` (`7.05% -> 7.25%`) $`\Rightarrow`$ **`s_infra* = 100%`** renewal sprint | **`55.2%` Infra / `44.8%` Debt**<br>(`I_pub* = 6.57%` GDP) | Statutory **`50/50`** captures within **`+0.098 pp` CE** of unconstrained GE optimum; blocks `9.6%` wish-list waste |
| **`FI_FBC1987`**<br>`Debt_0 = 84.5%` GDP, `Backlog_0 = 32.5%` | `R_debt` (`10.19%`) `> R_infra` (`9.20%`) in Yrs 0–4 (`s_debt* = 100%`); interior `10.30%` arbitrage at Yr 5 | **`19.0%` Infra / `81.0%` Debt**<br>(`I_pub* = 5.05%–5.21%` GDP) | Drives Year-60 debt to **`56.8%` GDP** (`<60%` EU `SGP` ceiling), vs. **`68.5%` GDP** under naive `50/50` |

### 7.9 Cohort-Lagged `BODE³` Lifetable & `K = 16` UN `SDG` Transition Accounting (`Compute_Spatial_Transition_Path.m` & `Project_SDG_Ledger.m`)

To capture decadal epidemiological latencies and biophysical health co-benefits along the 60-year `SS0 -> SS1 -> SS2` transition path without expanding the 5D household `VFI` state space, Section 6 of `Compute_Spatial_Transition_Path.m` couples dynamic regional population sorting (`s_HH_path`) and non-double-counted `T_NDC_Path` decarbonization/riparian trajectories (`1 - E_gross_path` into `S01_CleanAir_SmokeFree`; `S_native_path + 0.25 * Theta_Ag` into `S02_SafeWater_NitrateWASH`) directly into `Project_SDG_Ledger.m` (full `K = 16` Stieltjes M-matrix specification and `Tables 8.7A–8.7C` in [Document 2E, Section 8.7](Document%202E.md); pedagogical operator derivation in [Document 2T, Section T6.4](Document%202T.md)):

- **Residual-Orthogonal `VFI` Lifetable Shifters (`Opts.Enable_SDG_Feedback`):** Strips standalone linear channels already parameterized in `Compose_Policy_Bundle.m` (`C05` and `C78 > 0` retirement `sj_mult`, `C24` `delta_hc_mult` and `G_Health_Regional_Drag`) while feeding 100% of unmodeled health determinants (`C10` safe water, `C26` *Ka Ora, Ka Ako* nutrition, `C27` warm public housing, `C29` civic mental-health protection) and 100% of cross-`SDG` Topkis multimorbidity wedges into conditional survival `sj`, adult Ben-Porath depreciation `delta_hc`, and household out-of-pocket medical/dental `ebar_energy`.
- **60-Year Prevalent & Proximity-to-Death Fiscal Harvest (`T_SDG_Path` & `DynamicSS2_DebtSink_Health_Path`):** Along the two-phase `SS0 -> SS1 -> SS2` transition (`T_phase2_yr = 20`), national `BODE³` health and `ACC` savings compound along cohort Lexis diagonals from `+0.15 BNZD/yr` (`Yr 0`) to `+0.98 BNZD/yr` (`Yr 57`), accumulating **`+44.25 BNZD`** (`+31.00 BEUR` in `FI_FBC1987`) over 60 years, lifting adult life expectancy at age 20 by **`+0.69 yrs`**, and contributing **`+0.35` to `+0.49 BNZD/yr`** directly into the post-Year-20 `50/50` sovereign debt-sinking pool (`SS2_DebtSink_Health_BCurr_Yr`).


---

### Navigation to Part C, Part E, & Companion Volumes
* **Back to [Document 2C (Sections 5–6)](Document%202C.md):** *Part C — 6-Gate Fiscal Sankey, Statutory Fiscal Rules, Fertility Bargaining, 10-Tier Wealth Incidence, & Two-Stage SMM Calibration.*
* **Continue to [Document 2E (Sections 8–9)](Document%202E.md):** *Part E — Compositional Policy Algebra (`C01`–`C90`), Non-Minimum-Phase Trim-Tab Control, Milgrom–Topkis Combinatorial Citizens' Assembly Clearinghouse (`K01`–`K15`), & 5D-vs.-7D `[Tenure, Health]` Sufficiency Audit.*
* **Front Door & Master Index:** [Document 2](Document%202.md) | **Frontier Volumes (`[E3–E4]`):** [Document 2T (`Sections T1–T8`)](Document%202T.md) · [Document 2R (`§1–7`)](Document%202R.md) · [Document 2W (`§1–7`)](Document%202W.md) | **Practice & Constitutional Synthesis:** [Document 4](Document%204.md) · [Document 5](Document%205.md)
