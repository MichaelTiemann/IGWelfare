# Document 2D: Endogenous & Unplanned Fertility, 2D `(j, f)` Sub-Manifold Bellman Recursion, and Two-Generation Dynasty Closure

**Date:** December 2026 | **Code & Replication Repository:** [github.com/MichaelTiemann/IGWelfare](https://github.com/MichaelTiemann/IGWelfare)

**Monograph Suite Navigation:** [Document 2A](Document%202A.md) (5D Core Spatial OLG & Wedges) | [Document 2B](Document%202B.md) (Calibration, Fiscal Ledgers & GE Portfolio) | [Document 2C](Document%202C.md) (Referee Audits, 7D `[Tenure, Health]` Sufficiency & SDG/BODE3 Lattices) | **Document 2D (8D Fertility DAG & `UFHorz` Engine)** | [Document 2E](Document%202E.md) (Unified Contributions, Codebase Manifest & Master References) | [Document 2T](Document%202T.md) (Technical Tutorial)

---

## 1. Motivation: The Partial-GE Wedge-2 Puzzle and Biological Non-Substitutability

In the 7D `[Tenure, Health]` semi-exogenous audit ([Document 2C](Document%202C.md), Section 9.4, Table 9.2), promoting housing tenure and adult health from age-imputed expectations to explicit semi-exogenous Markov states resolved the 5D young-renter selection artifact (`YngRent_7D = +0.66%` in `NZ_Dunedin1972`, `+0.94%` in `FI_FBC1987`) and proved that raising retirement eligibility to age 70 (`Super-70`) backfires even when ~91% of `h1-h2` workers are healthy. Yet in partial general equilibrium, the **Wedge-2 housing-and-youth synergy** (`W2c_Joint_LVT_E` minus the sum of `W2a_LVT_Only` and `W2b_GrantE_Only`) relaxed toward zero (`-0.007 pp` in Auckland and `-0.240 pp` in Helsinki at `dt = 3`).

The mathematical diagnosis is structural: when active parenting ages are exogenously fixed (`j_s1_start` through `j_s2_end`) under exponential discounting, Land Value Taxation (`LVT`, cooling house prices $`Q_k`$) and universal Youth Inheritance Grants (`Grant E`, augmenting liquid equity $`E_{\mathrm{cap}}`$) relax the **exact same scalar Loan-to-Value gate**:

$$
a + E_{\mathrm{cap}} \ge \theta_{\mathrm{LVR}} \, Q_k
$$

Across 15 triennial lifecycle draws, the two instruments behave as intertemporal substitutes because delaying homeownership from age 23 to age 29 or 35 carries **zero demographic or intergenerational penalty** in a fixed-fertility-window model:
1. **Zero Tempo-to-Quantum Biological Cliff:** Waiting until the mid-to-late 30s to clear the LVR hurdle causes no decline in biological fecundability and no involuntary childlessness.
2. **Zero Precarity-Induced Unplanned Birth Hazard:** Young renters trapped at `(a = 0, h1-h2, Renter)` face zero risk of mistimed conception (`GUiNZ` ~40% unplanned pregnancy baseline) interrupting early Ben-Porath skill accumulation (`Ih`) and liquid down-payment saving.
3. **Zero Grandparental (`Kaumatua`) Morbidity Collision:** Delaying first birth by 9 to 12 years does not push grandparents up the 7D `Impaired` morbidity curve during grandchildren's Stage-1 and Stage-2 developmental windows, leaving extended-family childcare capacity `K_whanau_net` artificially invariant to parental age at birth.

Upgrading the household Bellman problem to **8D** by promoting lifecycle fertility phase $`f \in \lbrace 0, 1, 2, 3 \rbrace`$ to an endogenous semi-exogenous state restores all three real-world clocks simultaneously—while a **2D `(j, f)` Directed Acyclic Graph (DAG) sub-manifold solver** built on the arbitrary-arity `UFHorz` architecture eliminates ~77% of 3-asset Bellman operations.

---

## 2. The 8D Semi-Exogenous State and Decision Lattice

### 2.1 State Vector and Block-Contiguous `semiz` Indexing

At calendar age index $`j \in \lbrace 1, \dots, J \rbrace`$ corresponding to physical age $`\mathrm{age}(j) = \mathrm{age}_0 + (j - 1)\Delta t`$ ($`\mathrm{age}_0 = 20`$), a household's maximum state vector is 8-dimensional (plus regional index `r`):

$$
s = \big(a, h, \theta_c, \mathrm{ten}, \mathrm{hlth}, f, z, j\big)
$$

where:
* **Endogenous Standard Assets (`n_ah = [61, 7]`, `N_ah = 427`):** Liquid financial wealth $`a \in \mathcal{G}_a`$ and adult Ben-Porath human capital $`h \in \mathcal{G}_h`$.
* **State-Conditional Experience Asset (`n_th = 9` on `f in {1, 2}`; inactive `n_th = 1` on `f in {0, 3}`):** Child developmental skill stock $`\theta_c \in \mathcal{G}_{\theta_c}`$.
* **Semi-Exogenous Lattice (`n_semiz = [2, 2, 4]`, `N_semiz = 16`):**
  * Housing tenure: `ten in {1: Renter, 2: Owner}`
  * Adult health status: `hlth in {1: Healthy, 2: Impaired}`
  * Lifecycle fertility phase: `f in {0: Pre-Child, 1: Stage-1 Early Childhood, 2: Stage-2 Schooling/Youth, 3: Launched/Completed}`
* **Exogenous Labor Productivity (`n_z = 7`):** Persistent Markov shock $`z \in \mathcal{G}_z`$ with transition matrix $`\pi_z(z^{\prime} \mid z, j)`$.

Under column-major linear indexing $`s_{\mathrm{sz}} = i_{\mathrm{ten}} + 2(i_{\mathrm{hlth}} - 1) + 4 f \in \lbrace 1, \dots, 16 \rbrace`$, each fertility phase $`f \in \lbrace 0, 1, 2, 3 \rbrace`$ occupies a contiguous 4-state `[Tenure, Health]` slice $`s_{\mathrm{TH}} \in \lbrace 1, 2, 3, 4 \rbrace`$.

### 2.2 Decision Vector Without Combinatorial `l_d` Ceilings (`UFHorz`)

Across the full lifecycle, the model encompasses five distinct household control variables:
1. `l` (`n_l = 4`): Market labor supply on $`\mathcal{G}_l`$.
2. `Ih` (`n_Ih = 3`): Adult Ben-Porath human capital investment on $`\mathcal{G}_{I_h}`$.
3. `ic` (`n_ic = 7` on `f in {1, 2}`; `1` on `f in {0, 3}`): Early-childhood and youth developmental investment (`Gate 1` / Cunha-Heckman input) on $`\mathcal{G}_{i_c}`$.
4. `d_bid in {0, 1}`: Endogenous tenure-transition / mortgage-entry bid.
5. `d_fert in {0, 1}` (active on fertile `f = 0`; `1` on `f in {1, 2, 3}`): Intended family-formation / conception choice.

Rather than squeezing controls into stock `VFHorz`'s combinatorial `l_d <= 4` switch trees, the `UFHorz` engine (`Setup_UFHorz` + `UnKronUFHorz`) flattens any arbitrary tuple of standard controls into a single Kronecker decision axis $`N_{d,\mathrm{std}}`$, separating experience-asset controls (`ic`) and semi-exogenous transition controls (`d_semiz`) cleanly so future margins (such as parity-2 spacing, parental-leave sharing, or preventive health effort) require zero kernel branching.

---

## 3. Exact 4-State Fertility Transition Operator: Planned Fecundity and Unplanned Precarity Hazard

### 3.1 Factored `[Tenure, Health] x Fertility` Law

Conditional on end-of-period standard assets $`(a^{\prime}, h^{\prime})`$, current states $`(s_{\mathrm{TH}}, f, z)`$, semi-exogenous controls $`(d_{\mathrm{bid}}, d_{\mathrm{fert}})`$, age `j`, and policy bundle $`\mathbf{u}`$, the 16-state transition factors into the verified 7D `[Tenure, Health]` Markov kernel $`\Pi_{\mathrm{TH}}`$ and an upper-bidiagonal fertility DAG matrix $`P_F`$:

$$
\Pi_{8\mathrm{D}}\big((s^{\prime}_{\mathrm{TH}}, f^{\prime}) \mid (s_{\mathrm{TH}}, f), a^{\prime}, h^{\prime}, z, d_{\mathrm{bid}}, d_{\mathrm{fert}}, j; \mathbf{u}\big) = \Pi_{\mathrm{TH}}\big(s^{\prime}_{\mathrm{TH}} \mid s_{\mathrm{TH}}, d_{\mathrm{bid}}, j; \mathbf{u}\big) \cdot P_F\big(f^{\prime} \mid f, a^{\prime}, h^{\prime}, s_{\mathrm{TH}}, z, d_{\mathrm{fert}}, j; \mathbf{u}\big)
$$

where $`P_F`$ admits only forward lifecycle progression $`0 \to 1 \to 2 \to 3`$:

$$
P_F(j) = \begin{pmatrix}
1 - p_{01}(s, d_{\mathrm{fert}}, j; \mathbf{u}) & p_{01}(s, d_{\mathrm{fert}}, j; \mathbf{u}) & 0 & 0 \\
0 & 1 - p_{12}(j) & p_{12}(j) & 0 \\
0 & 0 & 1 - p_{23}(j) & p_{23}(j) \\
0 & 0 & 0 & 1
\end{pmatrix}
$$

### 3.2 Biological Fecundity Cliff `p_fec(j)` (`d_fert = 1`)

Following demographic fecundability schedules (Leridon, 2004; Dunson et al., 2002), continuous-time conception-to-live-birth hazard $`h_{\mathrm{fec}}(\mathrm{age})`$ follows a logistic age-inflection curve truncated at biological menopause $`\mathrm{age}_{\mathrm{fec,max}} = 44`$:

$$
h_{\mathrm{fec}}(\mathrm{age}) = \begin{cases}
\bar{\lambda}_{\mathrm{fec}} \left\lbrack 1 + \exp\left(\frac{\mathrm{age} - \mathrm{age}_{\mathrm{cliff}}}{\tau_{\mathrm{fec}}}\right) \right\rbrack^{-1}, & \mathrm{age} < \mathrm{age}_{\mathrm{fec,max}} \\
0, & \mathrm{age} \ge \mathrm{age}_{\mathrm{fec,max}}
\end{cases}
$$

Converting to a $`\Delta t`$-year discrete transition probability yields:

$$
p_{\mathrm{fec}}(j) = 1 - \exp\big(-\Delta t \cdot h_{\mathrm{fec}}(\mathrm{age}(j))\big)
$$

Under Wave F2 calibrated demographic parameters ($`\bar{\lambda}_{\mathrm{fec}} = 0.42\,\mathrm{yr}^{-1}`$, $`\mathrm{age}_{\mathrm{cliff}} = 35.8`$, $`\tau_{\mathrm{fec}} = 2.6\,\mathrm{yr}`$ at $`\Delta t = 3`$, paired with renter family-space crowding $`\psi_{\mathrm{rent,fam}} = 0.26`$, pre-26 career/tenure readiness $`\psi_{\mathrm{early}} = 0.090`$, and mature dynastic fulfillment $`\vartheta_{\mathrm{child}} = 0.1125`$ in NZ / $`0.1195`$ in Finland), intended triennial birth probability sits in $`p_{\mathrm{fec}} \in \lbrack 0.64, 0.71 \rbrack`$ across ages 20–32, declines across age 35 (`0.52`) and age 38 (`0.32`), falls to `0.14` at age 41, and hits zero at age 44 (`j >= 9`). Consequently, housing-induced tenure delays into the late 30s map directly into cumulative involuntary childlessness (**tempo-to-quantum erosion**).

### 3.3 State- and Policy-Contingent Unplanned Hazard `p_unplan(s; u)` (`d_fert = 0`)

Anchored to *Growing Up in New Zealand* (`GUiNZ`, ~40% unplanned pregnancies concentrated under rental and financial stress) and the scarcity-tunneling / mistimed-fertility literature (Mullainathan & Shafir, 2013; Kearney & Levine, 2012; Sawhill, 2014), households choosing `d_fert = 0` while in `f = 0` face a non-zero floor hazard:

$$
\lambda_{\mathrm{unplan}}(a^{\prime}, h^{\prime}, s_{\mathrm{TH}}, z, j; \mathbf{u}) = \lambda_{0,\mathrm{unplan}} \cdot \phi_{\mathrm{age}}(\mathrm{age}(j)) \cdot \Phi_{\mathrm{prec}}(a^{\prime}, h^{\prime}, s_{\mathrm{TH}}, z; \mathbf{u}) \cdot \Phi_{\mathrm{pol}}(\mathbf{u})
$$

with three multiplicative channels:
1. **Partnership-Age Unplanned Exposure:** Rising linearly from age-20 single/student exposure $`\phi_{20} = 0.18`$ to peak cohabitation hazard at $`\mathrm{age}_{\mathrm{peak}} = 27.5`$, followed by exponential decline across established adult ages:

$$
\phi_{\mathrm{age}}(\mathrm{age}) = \begin{cases}
\phi_{20} + (1 - \phi_{20}) \frac{\mathrm{age} - 20}{\mathrm{age}_{\mathrm{peak}} - 20}, & \mathrm{age} < \mathrm{age}_{\mathrm{peak}} \\
\exp\big(-(\mathrm{age} - \mathrm{age}_{\mathrm{peak}}) / \tau_{\mathrm{unplan,age}}\big), & \mathrm{age} \ge \mathrm{age}_{\mathrm{peak}}
\end{cases}
$$

2. **Financial Scarcity & Rental Precarity Multiplier:** Let liquid-buffer scarcity be $`\sigma_a(a^{\prime}) = \exp(-a^{\prime} / a_{\mathrm{buf}})`$, skill scarcity $`\sigma_h(h^{\prime}) = \exp(-(h^{\prime} - h_1)/\Delta h_{\mathrm{ref}})`$, and earnings scarcity $`\sigma_z(z) = \mathbf{1}\lbrace z \le z_{\mathrm{med}} \rbrace \frac{z_{\mathrm{med}} - z}{z_{\mathrm{med}} - z_1}`$. Then:

$$
\Phi_{\mathrm{prec}} = \Big(\kappa_{\mathrm{own}} + (1 - \kappa_{\mathrm{own}})\,\mathbf{1}\lbrace \mathrm{ten} = \mathrm{Renter} \rbrace\big(1 - \beta_{\mathrm{qh}}\, u_{\mathrm{QH}}\big)\Big)\Big(1 + \gamma_a \sigma_a(a^{\prime}) + \gamma_h \sigma_h(h^{\prime}) + \gamma_z \sigma_z(z) + \gamma_{\mathrm{hlth}}\,\mathbf{1}\lbrace \mathrm{hlth} = \mathrm{Impaired} \rbrace\Big)
$$

Conditioning on end-of-period $`(a^{\prime}, h^{\prime})`$ aligns directly with the row axis of next-period continuation value $`V_{j+1}(a^{\prime}, h^{\prime}, \cdot)`$—requiring zero extra dimension expansion in `ReturnFn` while allowing young renters who accumulate emergency savings `a' > 0` or human capital `h' > h_1` at `j = 1` to endogenously lower mistimed conception risk.
3. **Adolescent Agency, Social Cohesion & Perinatal Health Compression (`C72`, `C29`, `S03`):**

$$
\Phi_{\mathrm{pol}}(\mathbf{u}) = \exp\big(-\eta_{\mathrm{C72}}\, u_{\mathrm{C72}} - \eta_{\mathrm{C29}}\, u_{\mathrm{C29}} - \eta_{\mathrm{S03}}\, u_{\mathrm{S03}}\big)
$$

Bounding the discrete hazard by biological fecundity gives the unified `0 -> 1` transition law:

$$
p_{\mathrm{unplan}}(s, j; \mathbf{u}) = \min\Big(p_{\mathrm{fec}}(j), 1 - \exp\big(-\Delta t \cdot \lambda_{\mathrm{unplan}}(s, j; \mathbf{u})\big)\Big)
$$

$$
p_{01}(s, d_{\mathrm{fert}}, j; \mathbf{u}) = d_{\mathrm{fert}} \cdot p_{\mathrm{fec}}(j) + (1 - d_{\mathrm{fert}}) \cdot p_{\mathrm{unplan}}(s, j; \mathbf{u})
$$

### 3.4 Calvo Developmental Phase Progression (`1 -> 2 -> 3`) and Mode-0 Determinism

* **Mode 1 (Endogenous Fertility):** Active parenting phases advance via Calvo-Markov duration rates calibrated to exact Stage-1 ($`D_1 = 6\,\mathrm{yr}`$, $`p_{12} = \Delta t / D_1 = 0.50`$ at $`\Delta t = 3`$) and Stage-2 ($`D_2 = 12\,\mathrm{yr}`$, $`p_{23} = \Delta t / D_2 = 0.25`$ at $`\Delta t = 3`$) developmental windows, with deterministic upper-age ceilings $`p_{12}(j) = 1`$ at $`\mathrm{age}(j) \ge \mathrm{age}_{\mathrm{fec,max}} + D_1 - \Delta t`$ and $`p_{23}(j) = 1`$ at $`\mathrm{age}(j) \ge \mathrm{age}_{\mathrm{fec,max}} + D_1 + D_2 - \Delta t`$ so active parenting strictly terminates before retirement. Because expected residence times $`D_1/\Delta t`$ and $`D_2/\Delta t`$ match the 7D fixed window lengths identically, Cunha-Heckman CES skill accumulation parameters $`(\gamma_1, \gamma_2, \phi_1, \phi_2)`$ require zero rescaling.
* **Mode 0 (Exact 7D Parity Gate):** Setting `SemizFertMode = 0` sets $`p_{01}(j_{\mathrm{s1,start}} - 1) = 1`$ (for all `d_fert`), $`p_{12}(j_{\mathrm{s2,start}} - 1) = 1`$, $`p_{23}(j_{\mathrm{s2,end}}) = 1`$, and zeros all transitions elsewhere, collapsing reachable fertility support at every age `j` to the exact 7D deterministic phase trajectory $`f_{\mathrm{det}}(j)`$.

---

## 4. 2D `(j, f)` DAG Sub-Manifold Bellman and Forward Kolmogorov Theory

### 4.1 Proposition 1: Experience-Asset Contraction and Cross-Phase Expectation Linearity

A naive monolithic 8D `ExpAssetSemiExo` call across `J = 27` ages would evaluate `N_a = 61 x 7 x 9 = 3,843` asset states, `N_d = 4 x 3 x 7 x 4 = 336` controls, and `N_semiz = 16` semi-exogenous states at every age (`27 x 4 = 108` heavy 7D-equivalent age-slices). Instead, backward induction at age `j` given solved $`V_{j+1}^{(f^{\prime})}`$ across $`f^{\prime} \in \lbrace 0, 1, 2, 3 \rbrace`$ decomposes into four compact sub-manifolds:

1. **Absorbing Launched Sub-Manifold (`f = 3`, `j = 1..J`):** Since $`P_F(3 \mid 3) \equiv 1`$ and children are launched (`theta_c` and `ic` inactive), $`V^{(3)}`$ solves in a **single batched 2-asset `[a, h]` call** (`N_ah = 427`, `N_semiz = 4`, **63x smaller** than 3-asset active parenting).
2. **Post-Fecund Childless Sub-Manifold (`f = 0`, `j > j_fec_max`):** Since `p_fec(j) = p_unplan(j) = 0` for `age(j) >= 44`, post-fecund childless households also form an absorbing 2-asset `[a, h]` sub-manifold solved in a single batched call—naturally distinguishing parent dynastic bequest motives (`f = 3`) from childless retirement (`f = 0`).
3. **Active Parenting Sub-Manifolds (`f in {2, 1}`) via Cross-Phase Expectation Linearity:** Because developmental progression probabilities $`p_{23}(j)`$ and $`p_{12}(j)`$ do **not** depend on housing bid `d_bid`, expected continuation values factor *prior* to the `[Tenure, Health]` Markov expectation:

$$
\widetilde{V}_{j+1}^{(2)}(a^{\prime}, h^{\prime}, \theta_c^{\prime}, s^{\prime}_{\mathrm{TH}}, z^{\prime}) = \big(1 - p_{23}(j)\big)\, V_{j+1}^{(2)}(a^{\prime}, h^{\prime}, \theta_c^{\prime}, s^{\prime}_{\mathrm{TH}}, z^{\prime}) + p_{23}(j)\,\Big(V_{j+1}^{(3)}(a^{\prime}, h^{\prime}, s^{\prime}_{\mathrm{TH}}, z^{\prime}) + \nu_{\mathrm{dyn}}\,\Phi_{\mathrm{dyn}}(\theta_c^{\prime})\Big)
$$

$$
\widetilde{V}_{j+1}^{(1)}(a^{\prime}, h^{\prime}, \theta_c^{\prime}, s^{\prime}_{\mathrm{TH}}, z^{\prime}) = \big(1 - p_{12}(j)\big)\, V_{j+1}^{(1)}(a^{\prime}, h^{\prime}, \theta_c^{\prime}, s^{\prime}_{\mathrm{TH}}, z^{\prime}) + p_{12}(j)\, V_{j+1}^{(2)}(a^{\prime}, h^{\prime}, \theta_c^{\prime}, s^{\prime}_{\mathrm{TH}}, z^{\prime})
$$

Each active parenting step therefore executes at **`N_semiz = 4`** (identical memory footprint to the 7D solver) on active fertile/parenting ages only (`j <= 14` for `f = 2`, `j <= 10` for `f = 1` at `dt = 3`).
4. **Fertile Pre-Child Sub-Manifold (`f = 0`, `j = 1..j_fec_max`):** Projecting Stage-1 continuation across initial newborn skill $`\pi_{\theta_{c,0}}(k \mid h^{\prime}, s^{\prime}_{\mathrm{TH}}; \mathbf{u})`$ contracts the 3-asset tensor to a 2-asset `[a, h]` target:

$$
\overline{V}_{j+1}^{(1)}(a^{\prime}, h^{\prime}, s^{\prime}_{\mathrm{TH}}, z^{\prime}) = \sum_{k=1}^{n_{\theta_c}} \pi_{\theta_{c,0}}(k \mid h^{\prime}, s^{\prime}_{\mathrm{TH}}; \mathbf{u})\, V_{j+1}^{(1)}(a^{\prime}, h^{\prime}, \theta_{c,k}, s^{\prime}_{\mathrm{TH}}, z^{\prime})
$$

Stacking $`\big\lbrack V_{j+1}^{(0)}, \overline{V}_{j+1}^{(1)} \big\rbrack`$ into an 8-state local pair solves fertile `f = 0` on the **63x-smaller** 2-asset `[a, h]` grid with state-contingent `pi_semiz_az` transitions.

| Sub-Manifold Slice | Age Span (`dt = 3`, `J = 27`) | Asset Grid | Control Grid | Local `N_semiz` | 7D-Equivalent Heavy Slices |
| :--- | :--- | :--- | :--- | :---: | :---: |
| **`f = 3` (`Launched`)** | `j = 1..27` (batched) | `[61, 7]` | `[4, 3, 2]` | `4` | `0.43` |
| **`f = 0` (`Post-Fecund`)** | `j = 9..27` (batched) | `[61, 7]` | `[4, 3, 2]` | `4` | `0.30` |
| **`f = 2` (`Stage-2`)** | `j = 14:-1:1` | `[61, 7, 9]` | `[4, 3, 7, 2]` | `4` | `14.00` |
| **`f = 1` (`Stage-1`)** | `j = 10:-1:1` | `[61, 7, 9]` | `[4, 3, 7, 2]` | `4` | `10.00` |
| **`f = 0` (`Fertile`)** | `j = 8:-1:1` | `[61, 7]` | `[4, 3, 2, 2]` | `8` | `0.25` |
| **Total 8D DAG Cost** | **Full Lifecycle** | **Heterogeneous** | **Arbitrary `l_d`** | **Peak `4` (3-asset)** | **`24.98` (vs. `108` unsplit = `-76.9%`)** |

### 4.2 Proposition 2: Mode-0 IEEE-754 Isomorphism to the 7D `[Tenure, Health]` Solver

Under `SemizFertMode = 0`, parenthood psychic flow utility $`\vartheta_{\mathrm{child}} = 0`$, grandparental support follows the fixed 7D vector `K_whanau(j)`, newborn skill initializes at point mass $`\mathbf{e}_{k_0}`$, and $`p_{01}, p_{12}, p_{23} \in \lbrace 0, 1 \rbrace`$ switch deterministically at $`(j_{\mathrm{s1,start}}-1, j_{\mathrm{s2,start}}-1, j_{\mathrm{s2,end}})`$. By induction from `j = J` down to `1`, every floating-point `ReturnFn` evaluation, `aprimeFn` linear interpolation weight, and `[Tenure, Health]` Markov contraction along $`(j, f_{\mathrm{det}}(j))`$ is algebraically and numerically identical to `Solve_HH_7D_SemiExo_SteadyState.m`, yielding:

$$
\max_{j, s} \Big\vert V_{8\mathrm{D}}\big(a, h, \theta_c, s_{\mathrm{TH}}, f_{\mathrm{det}}(j), z, j\big) - V_{7\mathrm{D}}\big(a, h, \theta_c, s_{\mathrm{TH}}, z, j\big) \Big\vert < 10^{-13}
$$

and identical stationary-distribution parity $`\max \vert \mu_{8\mathrm{D}} - \mu_{7\mathrm{D}} \vert < 10^{-13}`$.

### 4.3 Forward Chapman-Kolmogorov DAG and Cohort Fertility Accounting

Forward push-forward (`StationaryDist_8D_Fertility_DAG.m`) propagates cohort probability mass $`\mu_f(j)`$ from `j = 1` to `J` on CPU sparse/tensor operators while satisfying exact per-age conservation $`\sum_{f=0}^3 \sum_s \mu_f(s, j) = 1`$ (`tol < 1e-14`) and recording four structural demographic ledgers without Monte Carlo simulation noise:
1. **Planned Conception Flux:** $`\mathcal{B}_{\mathrm{plan}}(j) = \sum_{s : d_{\mathrm{fert}}^*(s,j)=1} \mu_0(s, j)\, p_{\mathrm{fec}}(j)`$.
2. **Unplanned Precarity Conception Flux:** $`\mathcal{B}_{\mathrm{unplan}}(j) = \sum_{s : d_{\mathrm{fert}}^*(s,j)=0} \mu_0(s, j)\, p_{\mathrm{unplan}}(s, j; \mathbf{u})`$.
3. **Unplanned Share of Cohort Births:** $`\Omega_{\mathrm{unplan}} = \frac{\sum_j \mathcal{B}_{\mathrm{unplan}}(j)}{\sum_j \lbrack \mathcal{B}_{\mathrm{plan}}(j) + \mathcal{B}_{\mathrm{unplan}}(j) \rbrack}`$ (calibrated against `GUiNZ` ~40% baseline).
4. **Completed Childlessness at Menopause:** $`\Omega_{\mathrm{childless}} = \sum_s \mu_0(s, j_{\mathrm{fec,max}} + 1)`$.

---

## 5. Grandparental `K_whanau` Morbidity Alignment and Two-Generation Dynasty Closure

### 5.1 Coupling Fertility Tempo to the 7D `Kaumatua` Health Curve

When active parenting ($`f \in \lbrace 1, 2 \rbrace`$) occurs at parent calendar age `age(j)`, grandparents (`kaumatua`) are at calendar age $`\mathrm{age}_{\mathrm{gp}}(j) = \mathrm{age}(j) + \Delta_{\mathrm{gen,gp}}`$ ($`\Delta_{\mathrm{gen,gp}} \approx 28\,\mathrm{yr}`$). Evaluating the stationary 7D healthy-adult share $`S_{\mathrm{hlth}}(\mathrm{age}_{\mathrm{gp}})`$ and survival $`\omega_{\mathrm{alive}}(\mathrm{age}_{\mathrm{gp}})`$ from `Build_SemiExo_TenureHealth_Pi.m` yields endogenous extended-family childcare capacity:

$$
K_{\mathrm{whanau,net}}(j, f; \mathbf{u}) = \bar{K}_{\mathrm{whanau}}(f; \mathbf{u}) \cdot \omega_{\mathrm{alive}}(\mathrm{age}_{\mathrm{gp}}(j)) \cdot \max\Big(0, S_{\mathrm{hlth}}(\mathrm{age}_{\mathrm{gp}}(j)) - \chi_{\mathrm{care}}\big(1 - S_{\mathrm{hlth}}(\mathrm{age}_{\mathrm{gp}}(j))\big)\Big)
$$

Parents launching children at ages 26–32 draw on 54–60-year-old grandparents (~85%–90% `Healthy`), relieving Stage-1 `Gate 1` childcare wedges; couples delayed by high LVR hurdles into ages 38–44 encounter 66–72-year-old grandparents entering `Impaired` morbidity, simultaneously losing informal childcare relief and absorbing elder-care time drains ($`\chi_{\mathrm{care}} > 0`$).

### 5.2 Two-Generation Dynasty Operator (`Build_IntergenTransitionMatrix.m`)

At every age `j` where Stage-2 youth launch into adulthood (`f = 2 -> 3` with hazard $`p_{23}(j)`$), the forward DAG harvests the outflow skill measure:

$$
M_{\mathrm{launch}}(\theta_c^{\prime}) = \frac{\sum_{j=1}^{j_{\mathrm{s2,max}}} \sum_{a, h, s_{\mathrm{TH}}, z} \mu_2(a, h, \theta_c, s_{\mathrm{TH}}, z, j)\, p_{23}(j)\, \mathbf{1}\lbrace \theta_c^*(a, h, \theta_c, s_{\mathrm{TH}}, z, j) = \theta_c^{\prime} \rbrace}{\sum_{j=1}^{j_{\mathrm{s2,max}}} \sum_{a, h, s_{\mathrm{TH}}, z} \mu_2(a, h, \theta_c, s_{\mathrm{TH}}, z, j)\, p_{23}(j)}
$$

Mapping $`M_{\mathrm{launch}}(\theta_c^{\prime})`$ into Generation-2 age-20 initial human capital $`h_0`$ closes the dynastic fixed point: policies that combine **Wedge-2 housing access** (`LVT + Grant E`) with **adolescent agency and social cohesion** (`C72 + C29 + S03`) compress mistimed `(a = 0, h1, Renter)` births in Generation 1, unlock timely intended `(Owner, h4+)` launches while `kaumatua` remain healthy, and shrink Generation-2 newborn vulnerability inflows before downstream remediation is required.

---

## 6. Three-Backend `UFHorz` Execution Architecture and Empirical Audit Scaffold

### 6.1 Unified `VFIToolkit-octave` (`UFHorz`) Shadowing Across GPU, CI CPU, and Octave

To eliminate divergence between stock `VFIToolkit-matlab` (`VFHorz`) and CPU shims, the 8D DAG solver routes **all three execution targets** through the `UFHorz` kernel family (`Setup_UFHorz`, `UnKronUFHorz`, `ValueFnIter_UFHorz_raw`, `ValueFnIter_UFHorz_ExpAsset_raw`), governed exclusively by `Resolve_Compute_Backend.m` (`tests/test_wave4_platform_contracts.m`):
1. **MATLAB + CUDA GPU (`parallel == 2`, RTX 5090):** Implicit GPU tensor broadcasting (`vfi_arrayfun`, zero `repelem`) across arbitrary `l_d` and state-contingent `pi_semiz_az`.
2. **Headless MATLAB CPU (`parallel == 0/1`, GitHub Actions CI):** Identical `UFHorz` vectorized array path without requiring GPU runners.
3. **GNU Octave (`M5Max` macOS & 64-thread Linux RAMDisk workers):** Native broadcast + `pararrayfun_vfi` persistent worker execution.

### 6.2 Gate-0 Parity Verification & Empirical Calibration Ledgers

#### Table 2D.1: Wave F1 Gate-0 Mode-0 Parity & Three-Backend Runtime Audit (`8D (j, f)` DAG vs. `7D [Tenure, Health]`)

| Cohort Profile & Resolution | Backend (`UFHorz` Engine) | 7D VFI Time | 8D DAG VFI Time | $`\max \vert V_{8\mathrm{D}} - V_{7\mathrm{D}} \vert`$ | $`\max \vert \mu_{8\mathrm{D}} - \mu_{7\mathrm{D}} \vert`$ | Age Mass Error $`\max_j \vert \sum \mu_j - 1 \vert`$ |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **`NZ_Dunedin1972` (`Auckland`, `dt = 5`, `J = 16`)** | MATLAB CUDA (`RTX 5090`) | `2.19 s` | `2.15 s` | `0.000e+00` | `3.253e-19` | `6.661e-16` |
| **`FI_FBC1987` (`Helsinki`, `dt = 5`, `J = 16`)** | MATLAB CUDA (`RTX 5090`) | `1.46 s` | `1.35 s` | `0.000e+00` | `1.626e-19` | `6.661e-16` |
| **`NZ_Dunedin1972` (`Auckland`, `dt = 3`, `J = 27`)** | MATLAB CUDA (`RTX 5090`) | `2.48 s` | `2.26 s` | `0.000e+00` | `2.711e-19` | `8.882e-16` |
| **`FI_FBC1987` (`Helsinki`, `dt = 3`, `J = 27`)** | MATLAB CUDA (`RTX 5090`) | `2.66 s` | `2.15 s` | `0.000e+00` | `2.168e-19` | `8.882e-16` |
| **`NZ_Dunedin1972` (`Auckland`, `dt = 5`, `J = 16`)** | MATLAB Host CPU (`ForceCPU`) | — | `3.12 s` | `7.105e-15` *(vs GPU)* | `3.253e-19` | `6.661e-16` |
| **`NZ_Dunedin1972` (`Auckland`, `dt = 5`, `J = 16`)** | GNU Octave (`16` Ryzen workers) | `40.08 s` | `46.34 s` | `0.000e+00` | `1.897e-18` | `5.218e-15` |

#### Table 2D.2: Wave F2 Mode-1 Endogenous Demographic & `K_whanau` Calibration Audit (`dt = 3`, `J = 27`)

| Cohort Profile & Primate Metro | Parous Share ($`1 - \Omega_{\mathrm{childless}}`$) | Childless at 44+ ($`\Omega_{\mathrm{childless}}`$) | Unplanned Birth Share ($`\Omega_{\mathrm{unplan}}`$) | Stratified Unplanned (`h1-h2` Renter vs. `h5-h7` Owner) | Mean Age at 1st Birth (Plan / Unplan) | `K_whanau` (`Age 26` to `Age 38`, Active Mean) | Gen-2 Launch $`\bar{\theta}_c^{\prime}`$ (Low-Tail `<= 0.80`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`NZ_Dunedin1972` (`Auckland`)** | `82.6%` | `17.4%` | `36.8%` | `100.0%` vs. `20.7%` | `30.06 yr` (`31.5` / `27.6`) | `0.289` to `0.217` (`-25.1%`, mean `0.194`) | `0.8810` (`51.6%`) |
| **`NZ_GUiNZ2009` (`Auckland`)** | `81.2%` | `18.8%` | `39.0%` | `100.0%` vs. `22.1%` | `30.04 yr` (`31.5` / `27.8`) | `0.258` to `0.193` (`-25.1%`, mean `0.173`) | `0.8791` (`52.4%`) |
| **`FI_FBC1987` (`Helsinki`)** | `80.3%` | `19.7%` | `18.5%` | `99.2%` vs. `8.6%` | `29.35 yr` (`29.7` / `27.9`) | `0.308` to `0.236` (`-23.5%`, mean `0.216`) | `0.9129` (`36.6%`) |

* Empirical Target Bands (`Auckland` / `GUiNZ` & Stats NZ; `Helsinki` / THL `FBC-1987`): Cohort Parous Share `80%–84%` ($`\Omega_{\mathrm{childless}} \in \lbrack 16\%, 20\% \rbrack`$), `GUiNZ` Unplanned Share `38%–42%` (Nordic universal reproductive/Neuvola baseline `< 22%`), Mean Age at First Birth `28.5–30.5 yr`.
* **Table 2D.3 *(Populated in Wave F3)*:** Restoration of Partial- & General-Equilibrium **Wedge-2 (`LVT x Grant E`)** and **Social Cohesion (`C72 + C29 + S03`)** Supermodularity Across Generation 1 and Generation 2, plus **NZ First `NZD 5,000/yr` Kiwi Kids Grant (`NZD 400M/yr`) vs. Equal-Budget Gate-1 ECE/Renter Stability vs. `SS1` (`Te Kahui Waka`)**.
