# Document 2F: Endogenous & Unplanned Fertility, 2D `(j, f)` Sub-Manifold Bellman Recursion, and Two-Generation Dynasty Closure

**Date:** December 2026 | **Code & Replication Repository:** [github.com/MichaelTiemann/IGWelfare](https://github.com/MichaelTiemann/IGWelfare)

> **Monograph Suite Navigation:** [Document 2](Document%202.md) | [Document 2A](Document%202A.md) | [Document 2B](Document%202B.md) | [Document 2C](Document%202C.md) | [Document 2D](Document%202D.md) | [Document 2E](Document%202E.md) | **Document 2F (8D Fertility DAG & `UFHorz` Engine)** | [Document 2G](Document%202G.md) | [Document 2T](Document%202T.md) | [Document 2R](Document%202R.md) | [Document 2W](Document%202W.md)

---

## 1. Motivation: The Partial-GE Wedge-2 Puzzle and Biological Non-Substitutability

*Epistemic Placement (`Tier 1 — Micro-Solved OLG Core`):* This volume documents the graduation of endogenous and unplanned fertility from a `Tier 3` satellite into a `Tier 1` micro-solved state variable inside `IGWelfare`'s **Multi-Modal Economic Tomography** stack, following the 4-step Mode-0 parity and frozen-parameter twin protocol in [Document 2A §0.3](Document%202A.md) and [Document 2G §1.0](Document%202G.md).

In the 7D `[Tenure, Health]` semi-exogenous audit ([Document 2E](Document%202E.md), Section 9.4, Table 9.2), promoting housing tenure and adult health from age-imputed expectations to explicit semi-exogenous Markov states resolved the 5D young-renter selection artifact (`YngRent_7D = +0.66%` in `NZ_Dunedin1972`, `+0.94%` in `FI_FBC1987`) and demonstrated that raising retirement eligibility to age 70 (`Super-70`) backfires even when ~91% of `h1-h2` workers are healthy. Yet in partial general equilibrium, the **Wedge-2 housing-and-youth synergy** (`W2c_Joint_LVT_E` minus the sum of `W2a_LVT_Only` and `W2b_GrantE_Only`) relaxed toward zero (`-0.007 pp` in Auckland and `-0.240 pp` in Helsinki at `dt = 3`).

The mathematical diagnosis is structural: when active parenting ages are exogenously fixed (`j_s1_start` through `j_s2_end`) under exponential discounting, Land Value Taxation (`LVT`, cooling house prices $`Q_k`$) and universal Youth Inheritance Grants (`Grant E`, augmenting liquid equity $`E_{\text{cap}}`$) relax the **exact same scalar Loan-to-Value gate**:

$$
a + E_{\text{cap}} \ge \theta_{\text{LVR}} \, Q_k
$$

Across 15 triennial lifecycle draws, the two instruments behave as intertemporal substitutes because delaying homeownership from age 23 to age 29 or 35 carries **zero demographic or intergenerational penalty** in a fixed-fertility-window model:
1. **Zero Tempo-to-Quantum Biological Cliff:** Waiting until the mid-to-late 30s to clear the LVR hurdle causes no decline in biological fecundability and no involuntary childlessness.
2. **Zero Precarity-Induced Unplanned Birth Hazard:** Young renters trapped at `(a = 0, h1-h2, Renter)` face zero risk of mistimed conception (`GUiNZ` ~40% unplanned pregnancy baseline) interrupting early Ben-Porath skill accumulation (`Ih`) and liquid down-payment saving.
3. **Zero Grandparental (`Kaumatua`) Morbidity Collision:** Delaying first birth by 9 to 12 years does not push grandparents up the 7D `Impaired` morbidity curve during grandchildren's Stage-1 and Stage-2 developmental windows, leaving extended-family childcare capacity `K_whanau_net` artificially invariant to parental age at birth.

Upgrading the household Bellman problem to **8D** by promoting lifecycle fertility phase $`f \in \lbrace 0, 1, 2, 3 \rbrace`$ to an endogenous semi-exogenous state restores all three real-world clocks simultaneously—while a **2D `(j, f)` Directed Acyclic Graph (DAG) sub-manifold solver** built on the arbitrary-arity `UFHorz` architecture eliminates ~77% of 3-asset Bellman operations.

---

## 2. The 8D Semi-Exogenous State and Decision Lattice

### 2.1 State Vector and Block-Contiguous `semiz` Indexing

At calendar age index $`j \in \lbrace 1, \dots, J \rbrace`$ corresponding to physical age $`\text{age}(j) = \text{age}_0 + (j - 1)\Delta t`$ ($`\text{age}_0 = 20`$), a household's maximum state vector is 8-dimensional (plus regional index `r`):

$$
s = \big(a, h, \theta_c, \text{ten}, \text{hlth}, f, z, j\big)
$$

where:
* **Endogenous Standard Assets (`n_ah = [61, 7]`, `N_ah = 427`):** Liquid financial wealth $`a \in \mathcal{G}_a`$ and adult Ben-Porath human capital $`h \in \mathcal{G}_h`$.
* **State-Conditional Experience Asset (`n_th = 9` on `f in {1, 2}`; inactive `n_th = 1` on `f in {0, 3}`):** Child developmental skill stock $`\theta_c \in \mathcal{G}_{\theta_c}`$.
* **Semi-Exogenous Lattice (`n_semiz = [2, 2, 4]`, `N_semiz = 16`):**
  * Housing tenure: `ten in {1: Renter, 2: Owner}`
  * Adult health status: `hlth in {1: Healthy, 2: Impaired}`
  * Lifecycle fertility phase: `f in {0: Pre-Child, 1: Stage-1 Early Childhood, 2: Stage-2 Schooling/Youth, 3: Launched/Completed}`
* **Exogenous Labor Productivity (`n_z = 7`):** Persistent Markov shock $`z \in \mathcal{G}_z`$ with transition matrix $`\pi_z(z^{\prime} \mid z, j)`$.

Under column-major linear indexing $`s_{\text{sz}} = i_{\text{ten}} + 2(i_{\text{hlth}} - 1) + 4 f \in \lbrace 1, \dots, 16 \rbrace`$, each fertility phase $`f \in \lbrace 0, 1, 2, 3 \rbrace`$ occupies a contiguous 4-state `[Tenure, Health]` slice $`s_{\text{TH}} \in \lbrace 1, 2, 3, 4 \rbrace`$.

### 2.2 Decision Vector Without Combinatorial `l_d` Ceilings (`UFHorz`)

Across the full lifecycle, the model encompasses five distinct household control variables:
1. `l` (`n_l = 4`): Market labor supply on $`\mathcal{G}_l`$.
2. `Ih` (`n_Ih = 3`): Adult Ben-Porath human capital investment on $`\mathcal{G}_{I_h}`$.
3. `ic` (`n_ic = 7` on `f in {1, 2}`; `1` on `f in {0, 3}`): Early-childhood and youth developmental investment (`Gate 1` / Cunha-Heckman input) on $`\mathcal{G}_{i_c}`$.
4. `d_bid in {0, 1}`: Endogenous tenure-transition / mortgage-entry bid.
5. `d_fert in {0, 1}` (active on fertile `f = 0`; `1` on `f in {1, 2, 3}`): Intended family-formation / conception choice.

Rather than squeezing controls into stock `VFHorz`'s combinatorial `l_d <= 4` switch trees, the `UFHorz` engine (`Setup_UFHorz` + `UnKronUFHorz`) flattens any arbitrary tuple of standard controls into a single Kronecker decision axis $`N_{d,\text{std}}`$, separating experience-asset controls (`ic`) and semi-exogenous transition controls (`d_semiz`) cleanly so future margins (such as parity-2 spacing, parental-leave sharing, or preventive health effort) require zero kernel branching.

---

## 3. Exact 4-State Fertility Transition Operator: Planned Fecundity and Unplanned Precarity Hazard

### 3.1 Factored `[Tenure, Health] x Fertility` Law

Conditional on end-of-period standard assets $`(a^{\prime}, h^{\prime})`$, current states $`(s_{\text{TH}}, f, z)`$, semi-exogenous controls $`(d_{\text{bid}}, d_{\text{fert}})`$, age `j`, and policy bundle $`\mathbf{u}`$, the 16-state transition factors into the verified 7D `[Tenure, Health]` Markov kernel $`\Pi_{\text{TH}}`$ and an upper-bidiagonal fertility DAG matrix $`P_F`$:

$$
\Pi_{8\text{D}}\big((s^{\prime}_{\text{TH}}, f^{\prime}) \mid (s_{\text{TH}}, f), a^{\prime}, h^{\prime}, z, d_{\text{bid}}, d_{\text{fert}}, j; \mathbf{u}\big) = \Pi_{\text{TH}}\big(s^{\prime}_{\text{TH}} \mid s_{\text{TH}}, d_{\text{bid}}, j; \mathbf{u}\big) \cdot P_F\big(f^{\prime} \mid f, a^{\prime}, h^{\prime}, s_{\text{TH}}, z, d_{\text{fert}}, j; \mathbf{u}\big)
$$

where $`P_F`$ admits only forward lifecycle progression $`0 \to 1 \to 2 \to 3`$:

$$
P_F(j) = \begin{pmatrix}
1 - p_{01}(s, d_{\text{fert}}, j; \mathbf{u}) & p_{01}(s, d_{\text{fert}}, j; \mathbf{u}) & 0 & 0 \\
0 & 1 - p_{12}(j) & p_{12}(j) & 0 \\
0 & 0 & 1 - p_{23}(j) & p_{23}(j) \\
0 & 0 & 0 & 1
\end{pmatrix}
$$

### 3.2 Biological Fecundity Cliff `p_fec(j)` (`d_fert = 1`)

Following demographic fecundability schedules (Leridon, 2004; Dunson et al., 2002), continuous-time conception-to-live-birth hazard $`h_{\text{fec}}(\text{age})`$ follows a logistic age-inflection curve truncated at biological menopause $`\text{age}_{\text{fec,max}} = 44`$:

$$
h_{\text{fec}}(\text{age}) = \begin{cases}
\bar{\lambda}_{\text{fec}} \left\lbrack 1 + \exp\left(\frac{\text{age} - \text{age}_{\text{cliff}}}{\tau_{\text{fec}}}\right) \right\rbrack^{-1}, & \text{age} < \text{age}_{\text{fec,max}} \\
0, & \text{age} \ge \text{age}_{\text{fec,max}}
\end{cases}
$$

Converting to a $`\Delta t`$-year discrete transition probability yields:

$$
p_{\text{fec}}(j) = 1 - \exp\big(-\Delta t \cdot h_{\text{fec}}(\text{age}(j))\big)
$$

Under Wave F2 calibrated demographic parameters ($`\bar{\lambda}_{\text{fec}} = 0.42\,\text{yr}^{-1}`$, $`\text{age}_{\text{cliff}} = 35.8`$, $`\tau_{\text{fec}} = 2.6\,\text{yr}`$ at $`\Delta t = 3`$, paired with renter family-space crowding $`\psi_{\text{rent,fam}} = 0.26`$, pre-26 career/tenure readiness $`\psi_{\text{early}} = 0.090`$, and mature dynastic fulfillment $`\vartheta_{\text{child}} = 0.1125`$ in NZ / $`0.1195`$ in Finland), intended triennial birth probability sits in $`p_{\text{fec}} \in \lbrack 0.64, 0.71 \rbrack`$ across ages 20–32, declines across age 35 (`0.52`) and age 38 (`0.32`), falls to `0.14` at age 41, and hits zero at age 44 (`j >= 9`). Consequently, housing-induced tenure delays into the late 30s map directly into cumulative involuntary childlessness (**tempo-to-quantum erosion**).

### 3.3 State- and Policy-Contingent Unplanned Hazard `p_unplan(s; u)` (`d_fert = 0`)

Anchored to *Growing Up in New Zealand* (`GUiNZ`, ~40% unplanned pregnancies concentrated under rental and financial stress) and the scarcity-tunneling / mistimed-fertility literature (Mullainathan & Shafir, 2013; Kearney & Levine, 2012; Sawhill, 2014), households choosing `d_fert = 0` while in `f = 0` face a non-zero floor hazard:

$$
\lambda_{\text{unplan}}(a^{\prime}, h^{\prime}, s_{\text{TH}}, z, j; \mathbf{u}) = \lambda_{0,\text{unplan}} \cdot \phi_{\text{age}}(\text{age}(j)) \cdot \Phi_{\text{prec}}(a^{\prime}, h^{\prime}, s_{\text{TH}}, z; \mathbf{u}) \cdot \Phi_{\text{pol}}(\mathbf{u})
$$

with three multiplicative channels:
1. **Partnership-Age Unplanned Exposure:** Rising linearly from age-20 single/student exposure $`\phi_{20} = 0.18`$ to peak cohabitation hazard at $`\text{age}_{\text{peak}} = 27.5`$, followed by exponential decline across established adult ages:

$$
\phi_{\text{age}}(\text{age}) = \begin{cases}
\phi_{20} + (1 - \phi_{20}) \frac{\text{age} - 20}{\text{age}_{\text{peak}} - 20}, & \text{age} < \text{age}_{\text{peak}} \\
\exp\big(-(\text{age} - \text{age}_{\text{peak}}) / \tau_{\text{unplan,age}}\big), & \text{age} \ge \text{age}_{\text{peak}}
\end{cases}
$$

2. **Financial Scarcity & Rental Precarity Multiplier:** Let liquid-buffer scarcity be $`\sigma_a(a^{\prime}) = \exp(-a^{\prime} / a_{\text{buf}})`$, skill scarcity $`\sigma_h(h^{\prime}) = \exp(-(h^{\prime} - h_1)/\Delta h_{\text{ref}})`$, and earnings scarcity $`\sigma_z(z) = \mathbf{1}\lbrace z \le z_{\text{med}} \rbrace \frac{z_{\text{med}} - z}{z_{\text{med}} - z_1}`$. Then:

$$
\Phi_{\text{prec}} = \Big(\kappa_{\text{own}} + (1 - \kappa_{\text{own}})\,\mathbf{1}\lbrace \text{ten} = \text{Renter} \rbrace\big(1 - \beta_{\text{qh}}\, u_{\text{QH}}\big)\Big)\Big(1 + \gamma_a \sigma_a(a^{\prime}) + \gamma_h \sigma_h(h^{\prime}) + \gamma_z \sigma_z(z) + \gamma_{\text{hlth}}\,\mathbf{1}\lbrace \text{hlth} = \text{Impaired} \rbrace\Big)
$$

Conditioning on end-of-period $`(a^{\prime}, h^{\prime})`$ aligns directly with the row axis of next-period continuation value $`V_{j+1}(a^{\prime}, h^{\prime}, \cdot)`$—requiring zero extra dimension expansion in `ReturnFn` while allowing young renters who accumulate emergency savings `a' > 0` or human capital `h' > h_1` at `j = 1` to endogenously lower mistimed conception risk.
3. **Adolescent Agency, Social Cohesion & Perinatal Health Compression (`C72`, `C29`, `S03`):**

$$
\Phi_{\text{pol}}(\mathbf{u}) = \exp\big(-\eta_{\text{C72}}\, u_{\text{C72}} - \eta_{\text{C29}}\, u_{\text{C29}} - \eta_{\text{S03}}\, u_{\text{S03}}\big)
$$

Bounding the discrete hazard by biological fecundity gives the unified `0 -> 1` transition law:

$$
p_{\text{unplan}}(s, j; \mathbf{u}) = \min\Big(p_{\text{fec}}(j), 1 - \exp\big(-\Delta t \cdot \lambda_{\text{unplan}}(s, j; \mathbf{u})\big)\Big)
$$

$$
p_{01}(s, d_{\text{fert}}, j; \mathbf{u}) = d_{\text{fert}} \cdot p_{\text{fec}}(j) + (1 - d_{\text{fert}}) \cdot p_{\text{unplan}}(s, j; \mathbf{u})
$$

### 3.4 Calvo Developmental Phase Progression (`1 -> 2 -> 3`) and Mode-0 Determinism

* **Mode 1 (Endogenous Fertility):** Active parenting phases advance via Calvo-Markov duration rates calibrated to exact Stage-1 ($`D_1 = 6\,\text{yr}`$, $`p_{12} = \Delta t / D_1 = 0.50`$ at $`\Delta t = 3`$) and Stage-2 ($`D_2 = 12\,\text{yr}`$, $`p_{23} = \Delta t / D_2 = 0.25`$ at $`\Delta t = 3`$) developmental windows, with deterministic upper-age ceilings $`p_{12}(j) = 1`$ at $`\text{age}(j) \ge \text{age}_{\text{fec,max}} + D_1 - \Delta t`$ and $`p_{23}(j) = 1`$ at $`\text{age}(j) \ge \text{age}_{\text{fec,max}} + D_1 + D_2 - \Delta t`$ so active parenting strictly terminates before retirement. Because expected residence times $`D_1/\Delta t`$ and $`D_2/\Delta t`$ match the 7D fixed window lengths identically, Cunha-Heckman CES skill accumulation parameters $`(\gamma_1, \gamma_2, \phi_1, \phi_2)`$ require zero rescaling.
* **Mode 0 (Exact 7D Parity Gate):** Setting `SemizFertMode = 0` sets $`p_{01}(j_{\text{s1,start}} - 1) = 1`$ (for all `d_fert`), $`p_{12}(j_{\text{s2,start}} - 1) = 1`$, $`p_{23}(j_{\text{s2,end}}) = 1`$, and zeros all transitions elsewhere, collapsing reachable fertility support at every age `j` to the exact 7D deterministic phase trajectory $`f_{\text{det}}(j)`$.

---

## 4. 2D `(j, f)` DAG Sub-Manifold Bellman and Forward Kolmogorov Theory

### 4.1 Proposition 1: Experience-Asset Contraction and Cross-Phase Expectation Linearity

A naive monolithic 8D `ExpAssetSemiExo` call across `J = 27` ages would evaluate `N_a = 61 x 7 x 9 = 3,843` asset states, `N_d = 4 x 3 x 7 x 4 = 336` controls, and `N_semiz = 16` semi-exogenous states at every age (`27 x 4 = 108` heavy 7D-equivalent age-slices). Instead, backward induction at age `j` given solved $`V_{j+1}^{(f^{\prime})}`$ across $`f^{\prime} \in \lbrace 0, 1, 2, 3 \rbrace`$ decomposes into four compact sub-manifolds:

1. **Absorbing Launched Sub-Manifold (`f = 3`, `j = 1..J`):** Since $`P_F(3 \mid 3) \equiv 1`$ and children are launched (`theta_c` and `ic` inactive), $`V^{(3)}`$ solves in a **single batched 2-asset `[a, h]` call** (`N_ah = 427`, `N_semiz = 4`, **63x smaller** than 3-asset active parenting).
2. **Post-Fecund Childless Sub-Manifold (`f = 0`, `j > j_fec_max`):** Since `p_fec(j) = p_unplan(j) = 0` for `age(j) >= 44`, post-fecund childless households also form an absorbing 2-asset `[a, h]` sub-manifold solved in a single batched call—naturally distinguishing parent dynastic bequest motives (`f = 3`) from childless retirement (`f = 0`).
3. **Active Parenting Sub-Manifolds (`f in {2, 1}`) via Cross-Phase Expectation Linearity:** Because developmental progression probabilities $`p_{23}(j)`$ and $`p_{12}(j)`$ do **not** depend on housing bid `d_bid`, expected continuation values factor *prior* to the `[Tenure, Health]` Markov expectation:

$$
\widetilde{V}_{j+1}^{(2)}(a^{\prime}, h^{\prime}, \theta_c^{\prime}, s^{\prime}_{\text{TH}}, z^{\prime}) = \big(1 - p_{23}(j)\big)\, V_{j+1}^{(2)}(a^{\prime}, h^{\prime}, \theta_c^{\prime}, s^{\prime}_{\text{TH}}, z^{\prime}) + p_{23}(j)\,\Big(V_{j+1}^{(3)}(a^{\prime}, h^{\prime}, s^{\prime}_{\text{TH}}, z^{\prime}) + \nu_{\text{dyn}}\,\Phi_{\text{dyn}}(\theta_c^{\prime})\Big)
$$

$$
\widetilde{V}_{j+1}^{(1)}(a^{\prime}, h^{\prime}, \theta_c^{\prime}, s^{\prime}_{\text{TH}}, z^{\prime}) = \big(1 - p_{12}(j)\big)\, V_{j+1}^{(1)}(a^{\prime}, h^{\prime}, \theta_c^{\prime}, s^{\prime}_{\text{TH}}, z^{\prime}) + p_{12}(j)\, V_{j+1}^{(2)}(a^{\prime}, h^{\prime}, \theta_c^{\prime}, s^{\prime}_{\text{TH}}, z^{\prime})
$$

Each active parenting step therefore executes at **`N_semiz = 4`** (identical memory footprint to the 7D solver) on active fertile/parenting ages only (`j <= 14` for `f = 2`, `j <= 10` for `f = 1` at `dt = 3`).
4. **Fertile Pre-Child Sub-Manifold (`f = 0`, `j = 1..j_fec_max`):** Projecting Stage-1 continuation across initial newborn skill $`\pi_{\theta_{c,0}}(k \mid h^{\prime}, s^{\prime}_{\text{TH}}; \mathbf{u})`$ contracts the 3-asset tensor to a 2-asset `[a, h]` target:

$$
\overline{V}_{j+1}^{(1)}(a^{\prime}, h^{\prime}, s^{\prime}_{\text{TH}}, z^{\prime}) = \sum_{k=1}^{n_{\theta_c}} \pi_{\theta_{c,0}}(k \mid h^{\prime}, s^{\prime}_{\text{TH}}; \mathbf{u})\, V_{j+1}^{(1)}(a^{\prime}, h^{\prime}, \theta_{c,k}, s^{\prime}_{\text{TH}}, z^{\prime})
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

Under `SemizFertMode = 0`, parenthood psychic flow utility $`\vartheta_{\text{child}} = 0`$, grandparental support follows the fixed 7D vector `K_whanau(j)`, newborn skill initializes at point mass $`\mathbf{e}_{k_0}`$, and $`p_{01}, p_{12}, p_{23} \in \lbrace 0, 1 \rbrace`$ switch deterministically at $`(j_{\text{s1,start}}-1, j_{\text{s2,start}}-1, j_{\text{s2,end}})`$. By induction from `j = J` down to `1`, every floating-point `ReturnFn` evaluation, `aprimeFn` linear interpolation weight, and `[Tenure, Health]` Markov contraction along $`(j, f_{\text{det}}(j))`$ is algebraically and numerically identical to `Solve_HH_7D_SemiExo_SteadyState.m`, yielding:

$$
\max_{j, s} \Big\vert V_{8\text{D}}\big(a, h, \theta_c, s_{\text{TH}}, f_{\text{det}}(j), z, j\big) - V_{7\text{D}}\big(a, h, \theta_c, s_{\text{TH}}, z, j\big) \Big\vert < 10^{-13}
$$

and identical stationary-distribution parity $`\max \vert \mu_{8\text{D}} - \mu_{7\text{D}} \vert < 10^{-13}`$.

### 4.3 Forward Chapman-Kolmogorov DAG and Cohort Fertility Accounting

Forward push-forward (`StationaryDist_8D_Fertility_DAG.m`) propagates cohort probability mass $`\mu_f(j)`$ from `j = 1` to `J` on CPU sparse/tensor operators while satisfying exact per-age conservation $`\sum_{f=0}^3 \sum_s \mu_f(s, j) = 1`$ (`tol < 1e-14`) and recording four structural demographic ledgers without Monte Carlo simulation noise:
1. **Planned Conception Flux:** $`\mathcal{B}_{\text{plan}}(j) = \sum_{s : d_{\text{fert}}^*(s,j)=1} \mu_0(s, j)\, p_{\text{fec}}(j)`$.
2. **Unplanned Precarity Conception Flux:** $`\mathcal{B}_{\text{unplan}}(j) = \sum_{s : d_{\text{fert}}^*(s,j)=0} \mu_0(s, j)\, p_{\text{unplan}}(s, j; \mathbf{u})`$.
3. **Unplanned Share of Cohort Births:** $`\Omega_{\text{unplan}} = \frac{\sum_j \mathcal{B}_{\text{unplan}}(j)}{\sum_j \lbrack \mathcal{B}_{\text{plan}}(j) + \mathcal{B}_{\text{unplan}}(j) \rbrack}`$ (calibrated against `GUiNZ` ~40% baseline).
4. **Completed Childlessness at Menopause:** $`\Omega_{\text{childless}} = \sum_s \mu_0(s, j_{\text{fec,max}} + 1)`$.

---

## 5. Grandparental `K_whanau` Morbidity Alignment and Two-Generation Dynasty Closure

### 5.1 Coupling Fertility Tempo to the 7D `Kaumatua` Health Curve

When active parenting ($`f \in \lbrace 1, 2 \rbrace`$) occurs at parent calendar age `age(j)`, grandparents (`kaumatua`) are at calendar age $`\text{age}_{\text{gp}}(j) = \text{age}(j) + \Delta_{\text{gen,gp}}`$ ($`\Delta_{\text{gen,gp}} \approx 28\,\text{yr}`$). Evaluating the stationary 7D healthy-adult share $`S_{\text{hlth}}(\text{age}_{\text{gp}})`$ and survival $`\omega_{\text{alive}}(\text{age}_{\text{gp}})`$ from `Build_SemiExo_TenureHealth_Pi.m` yields endogenous extended-family childcare capacity:

$$
K_{\text{whanau,net}}(j, f; \mathbf{u}) = \bar{K}_{\text{whanau}}(f; \mathbf{u}) \cdot \omega_{\text{alive}}(\text{age}_{\text{gp}}(j)) \cdot \max\Big(0, S_{\text{hlth}}(\text{age}_{\text{gp}}(j)) - \chi_{\text{care}}\big(1 - S_{\text{hlth}}(\text{age}_{\text{gp}}(j))\big)\Big)
$$

Parents launching children at ages 26–32 draw on 54–60-year-old grandparents (~85%–90% `Healthy`), relieving Stage-1 `Gate 1` childcare wedges; couples delayed by high LVR hurdles into ages 38–44 encounter 66–72-year-old grandparents entering `Impaired` morbidity, simultaneously losing informal childcare relief and absorbing elder-care time drains ($`\chi_{\text{care}} > 0`$).

### 5.2 Two-Generation Dynasty Operator (`Build_IntergenTransitionMatrix.m`)

At every age `j` where Stage-2 youth launch into adulthood (`f = 2 -> 3` with hazard $`p_{23}(j)`$), the forward DAG harvests the outflow skill measure:

$$
M_{\text{launch}}(\theta_c^{\prime}) = \frac{\sum_{j=1}^{j_{\text{s2,max}}} \sum_{a, h, s_{\text{TH}}, z} \mu_2(a, h, \theta_c, s_{\text{TH}}, z, j)\, p_{23}(j)\, \mathbf{1}\lbrace \theta_c^*(a, h, \theta_c, s_{\text{TH}}, z, j) = \theta_c^{\prime} \rbrace}{\sum_{j=1}^{j_{\text{s2,max}}} \sum_{a, h, s_{\text{TH}}, z} \mu_2(a, h, \theta_c, s_{\text{TH}}, z, j)\, p_{23}(j)}
$$

Mapping $`M_{\text{launch}}(\theta_c^{\prime})`$ into Generation-2 age-20 initial human capital $`h_0`$ closes the dynastic fixed point: policies that combine **Wedge-2 housing access** (`LVT + Grant E`) with **adolescent agency and social cohesion** (`C72 + C29 + S03`) compress mistimed `(a = 0, h1, Renter)` births in Generation 1, unlock timely intended `(Owner, h4+)` launches while `kaumatua` remain healthy, and shrink Generation-2 newborn vulnerability inflows before downstream remediation is required.

---

## 6. Three-Backend `UFHorz` Execution Architecture and Empirical Audit Scaffold

### 6.1 Unified `VFIToolkit-octave` (`UFHorz`) Shadowing Across GPU, CI CPU, and Octave

To eliminate divergence between stock `VFIToolkit-matlab` (`VFHorz`) and CPU shims, the 8D DAG solver routes **all three execution targets** through the `UFHorz` kernel family (`Setup_UFHorz`, `UnKronUFHorz`, `ValueFnIter_UFHorz_raw`, `ValueFnIter_UFHorz_ExpAsset_raw`), governed exclusively by `Resolve_Compute_Backend.m` (`tests/test_wave4_platform_contracts.m`):
1. **MATLAB + CUDA GPU (`parallel == 2`, RTX 5090):** Implicit GPU tensor broadcasting (`vfi_arrayfun`, zero `repelem`) across arbitrary `l_d` and state-contingent `pi_semiz_az`.
2. **Headless MATLAB CPU (`parallel == 0/1`, GitHub Actions CI):** Identical `UFHorz` vectorized array path without requiring GPU runners.
3. **GNU Octave (`M5Max` macOS & 64-thread Linux RAMDisk workers):** Native broadcast + `pararrayfun_vfi` persistent worker execution.

### 6.2 Gate-0 Parity Verification & Empirical Calibration Ledgers

#### Table 2D.1: Wave F1 Gate-0 Mode-0 Parity & Three-Backend Runtime Audit (`8D (j, f)` DAG vs. `7D [Tenure, Health]`)

| Cohort Profile & Resolution | Backend (`UFHorz` Engine) | 7D VFI Time | 8D DAG VFI Time | $`\max \vert V_{8\text{D}} - V_{7\text{D}} \vert`$ | $`\max \vert \mu_{8\text{D}} - \mu_{7\text{D}} \vert`$ | Age Mass Error $`\max_j \vert \sum \mu_j - 1 \vert`$ |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| **`NZ_Dunedin1972` (`Auckland`, `dt = 5`, `J = 16`)** | MATLAB CUDA (`RTX 5090`) | `2.19 s` | `2.15 s` | `0.000e+00` | `3.253e-19` | `6.661e-16` |
| **`FI_FBC1987` (`Helsinki`, `dt = 5`, `J = 16`)** | MATLAB CUDA (`RTX 5090`) | `1.46 s` | `1.35 s` | `0.000e+00` | `1.626e-19` | `6.661e-16` |
| **`NZ_Dunedin1972` (`Auckland`, `dt = 3`, `J = 27`)** | MATLAB CUDA (`RTX 5090`) | `2.48 s` | `2.26 s` | `0.000e+00` | `2.711e-19` | `8.882e-16` |
| **`FI_FBC1987` (`Helsinki`, `dt = 3`, `J = 27`)** | MATLAB CUDA (`RTX 5090`) | `2.66 s` | `2.15 s` | `0.000e+00` | `2.168e-19` | `8.882e-16` |
| **`NZ_Dunedin1972` (`Auckland`, `dt = 5`, `J = 16`)** | MATLAB Host CPU (`ForceCPU`) | — | `3.12 s` | `7.105e-15` *(vs GPU)* | `3.253e-19` | `6.661e-16` |
| **`NZ_Dunedin1972` (`Auckland`, `dt = 5`, `J = 16`)** | GNU Octave (`16` Ryzen workers) | `40.08 s` | `46.34 s` | `0.000e+00` | `1.897e-18` | `5.218e-15` |

#### Table 2D.2: Wave F2 Mode-1 Endogenous Demographic & `K_whanau` Calibration Audit (`dt = 3`, `J = 27`)

| Cohort Profile & Primate Metro | Parous Share ($`1 - \Omega_{\text{childless}}`$) | Childless at 44+ ($`\Omega_{\text{childless}}`$) | Unplanned Birth Share ($`\Omega_{\text{unplan}}`$) | Stratified Unplanned (`h1-h2` Renter vs. `h5-h7` Owner) | Mean Age at 1st Birth (Plan / Unplan) | `K_whanau` (`Age 26` to `Age 38`, Active Mean) | Gen-2 Launch $`\bar{\theta}_c^{\prime}`$ (Low-Tail `<= 0.80`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`NZ_Dunedin1972` (`Auckland`)** | `80.6%` | `19.4%` | `36.4%` | `100.0%` vs. `20.5%` | `29.11 yr` (`29.8` / `27.9`) | `0.289` to `0.217` (`-25.1%`, mean `0.199`) | `0.8284` (`72.9%`) |
| **`NZ_GUiNZ2009` (`Auckland`)** | `79.5%` | `20.5%` | `38.9%` | `100.0%` vs. `22.1%` | `29.29 yr` (`30.1` / `28.0`) | `0.258` to `0.193` (`-25.1%`, mean `0.177`) | `0.8260` (`73.7%`) |
| **`FI_FBC1987` (`Helsinki`)** | `79.0%` | `21.0%` | `18.6%` | `100.0%` vs. `8.9%` | `28.99 yr` (`29.2` / `28.1`) | `0.308` to `0.236` (`-23.5%`, mean `0.218`) | `0.8796` (`53.9%`) |

* Empirical Target Bands (`Auckland` / `GUiNZ` & Stats NZ; `Helsinki` / THL `FBC-1987`): Cohort Parous Share `79%–84%` ($`\Omega_{\text{childless}} \in \lbrack 16\%, 21\% \rbrack`$), `GUiNZ` Unplanned Share `36%–42%` (Nordic universal reproductive/Neuvola baseline `< 22%`), Mean Age at First Birth `28.5–30.5 yr`. Out-of-sample 5D frozen-parameter register parity now extends to Sweden Twin #3 (`SE_SCB1987`, `Tables 48, 48B, & 49`), establishing the direct Nordic register anchor for extending this 8D fertility audit to floating-currency Sweden.

---

### 6.3 Restoration of Wedge-2 (`LVT x Grant E`) and Social Cohesion (`C72 + C29 + S03`) Supermodularity

In the fixed-calendar 7D `[Tenure, Health]` benchmark ([Document 2E](Document%202E.md), Table 9.2), Partial-GE Wedge-2 interaction (`W2c_Joint_LVT_E` minus the sum of `W2a_LVT_Only` and `W2b_GrantE_Only`) relaxed slightly below zero (`-0.007 pp` in Auckland and `-0.240 pp` in Helsinki at `dt = 3`) because parenting windows were locked exogenously regardless of whether households cleared the Kiyotaki LVR threshold $`0.15 Q_k`$.

Promoting fertility phase $`f \in \lbrace 0, 1, 2, 3 \rbrace`$ to an explicit endogenous DAG state restores **strictly positive Wedge-2 supermodularity** across all three cohort profiles in both Partial-GE (`MaxIG = 1`) and two-generation Dynasty-Closed equilibrium (`MaxIG = 5`, `pipelines/Audit_8D_Counterfactual_Synergy.m`):
1. **LVR-Clearance x Fertility Tempo (`W2c - (W2a + W2b) > 0`):** Cooling `Q_reg` via `LVT` lowers the LVR entry hurdle while age-20 `YouthGrant` (`Params.YouthGrant_sched(2)`) capitalizes liquid equity *prior* to early-20s precarity exposure, generating `+0.013 pp` to `+0.016 pp` Partial-GE synergy and **`+0.042 pp` (`NZ_Dunedin1972`), `+0.037 pp` (`NZ_GUiNZ2009`), and `+0.018 pp` (`FI_FBC1987`)** Dynasty CEV supermodularity.
2. **Two-Generation Compression of Mistimed Births (`Joint_W2_Cohesion`):** Pairing `W2c` with adolescent agency, reproductive access, and civic cohesion (`u_C72 = u_C29 = u_S03 = u_QH = 1.0`) compresses Auckland unplanned births $`\Omega_{\text{unplan}}`$ from `36.4%` to `17.4%` (`-19.1 pp`) in `NZ_Dunedin1972` and from `38.9%` to `18.7%` (`-20.2 pp`) in `NZ_GUiNZ2009`—converging New Zealand onto the Nordic baseline (`18.6%`) while raising Generation-2 mean launch skill $`\bar{\theta}_c^{\prime}`$ by `+0.0232` to `+0.0235` and cutting the low-skill launch tail (`<= 0.80`) by `-8.9 pp` to `-9.0 pp`.

#### Table 2D.3: Wave F3 Wedge-2 (`LVT x Grant E`) & Social Cohesion (`C72 + C29 + S03`) Supermodularity Audit (`dt = 3`, `J = 27`)

| Cohort Profile & Regime | PE Newborn CEV | Dynasty CEV (`MaxIG=5`) | Young Renter CEV (`h1-h2`) | Unplanned Share $`\Omega_{\text{unplan}}`$ ($`\Delta`$ pp) | Childless $`\Omega_{\text{childless}}`$ | Mean Age 1st Birth | Gen-2 $`\bar{\theta}_c^{\prime}`$ (Low-Tail `<= 0.80`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`NZ_Dunedin1972` — `BM_Baseline`** | `+0.00%` | `+0.00%` | `+0.00%` | `36.4%` (`+0.0 pp`) | `19.4%` | `29.11 yr` | `0.8284` (`72.9%`) |
| **`NZ_Dunedin1972` — `W2a_LVT_Only`** | `+1.50%` | `+1.47%` | `+1.44%` | `34.9%` (`-1.5 pp`) | `19.8%` | `29.19 yr` | `0.8296` (`72.5%`) |
| **`NZ_Dunedin1972` — `W2b_GrantE_Only`** | `+1.13%` | `+0.99%` | `+0.41%` | `35.6%` (`-0.8 pp`) | `19.1%` | `29.11 yr` | `0.8287` (`72.8%`) |
| **`NZ_Dunedin1972` — `W2c_Joint_LVT_E`** | `+2.65%` | `+2.50%` | `+1.86%` | `34.1%` (`-2.4 pp`) | `19.5%` | `29.18 yr` | `0.8300` (`72.4%`) |
| **`NZ_Dunedin1972` — `SC_Cohesion_Only`** | `+0.95%` | `+0.22%` | `+0.53%` | `19.0%` (`-17.5 pp`) | `26.9%` | `29.57 yr` | `0.8504` (`64.4%`) |
| **`NZ_Dunedin1972` — `Joint_W2_Cohesion`** | `+3.57%` | `+2.84%` | `+2.37%` | `17.4%` (`-19.1 pp`) | `25.5%` | `29.52 yr` | `0.8516` (`64.0%`) |
| *`NZ_Dunedin1972` Wedge-2 Synergy `W2c - (W2a + W2b)`* | *`+0.014 pp`* | *`+0.042 pp`* | *`+0.009 pp`* | — | — | — | *`+0.0000` (`-0.01 pp` tail)* |
| **`NZ_GUiNZ2009` — `BM_Baseline`** | `+0.00%` | `+0.00%` | `+0.00%` | `38.9%` (`+0.0 pp`) | `20.5%` | `29.29 yr` | `0.8260` (`73.7%`) |
| **`NZ_GUiNZ2009` — `W2a_LVT_Only`** | `+1.59%` | `+1.45%` | `+1.53%` | `37.2%` (`-1.7 pp`) | `21.0%` | `29.39 yr` | `0.8274` (`73.2%`) |
| **`NZ_GUiNZ2009` — `W2b_GrantE_Only`** | `+1.15%` | `+0.98%` | `+0.42%` | `38.0%` (`-0.9 pp`) | `20.3%` | `29.29 yr` | `0.8264` (`73.5%`) |
| **`NZ_GUiNZ2009` — `W2c_Joint_LVT_E`** | `+2.76%` | `+2.47%` | `+1.95%` | `36.3%` (`-2.6 pp`) | `20.7%` | `29.38 yr` | `0.8278` (`73.1%`) |
| **`NZ_GUiNZ2009` — `SC_Cohesion_Only`** | `+0.98%` | `+0.21%` | `+0.55%` | `20.2%` (`-18.7 pp`) | `28.1%` | `29.72 yr` | `0.8482` (`65.1%`) |
| **`NZ_GUiNZ2009` — `Joint_W2_Cohesion`** | `+3.70%` | `+2.77%` | `+2.47%` | `18.7%` (`-20.2 pp`) | `27.2%` | `29.66 yr` | `0.8495` (`64.7%`) |
| *`NZ_GUiNZ2009` Wedge-2 Synergy `W2c - (W2a + W2b)`* | *`+0.016 pp`* | *`+0.037 pp`* | *`-0.000 pp`* | — | — | — | *`-0.0001` (`+0.02 pp` tail)* |
| **`FI_FBC1987` — `BM_Baseline`** | `+0.00%` | `+0.00%` | `+0.00%` | `18.6%` (`+0.0 pp`) | `21.0%` | `28.99 yr` | `0.8796` (`53.9%`) |
| **`FI_FBC1987` — `W2a_LVT_Only`** | `+1.31%` | `+1.30%` | `+1.23%` | `17.1%` (`-1.5 pp`) | `20.7%` | `28.94 yr` | `0.8831` (`52.2%`) |
| **`FI_FBC1987` — `W2b_GrantE_Only`** | `+1.16%` | `+1.21%` | `+0.45%` | `17.6%` (`-1.1 pp`) | `20.2%` | `28.96 yr` | `0.8799` (`53.8%`) |
| **`FI_FBC1987` — `W2c_Joint_LVT_E`** | `+2.49%` | `+2.53%` | `+1.69%` | `16.2%` (`-2.4 pp`) | `19.9%` | `28.92 yr` | `0.8833` (`52.1%`) |
| **`FI_FBC1987` — `SC_Cohesion_Only`** | `+0.83%` | `+0.54%` | `+0.38%` | `8.8%` (`-9.8 pp`) | `23.4%` | `29.05 yr` | `0.9016` (`44.9%`) |
| **`FI_FBC1987` — `Joint_W2_Cohesion`** | `+3.27%` | `+3.22%` | `+2.05%` | `7.6%` (`-11.0 pp`) | `20.9%` | `28.95 yr` | `0.9052` (`43.3%`) |
| *`FI_FBC1987` Wedge-2 Synergy `W2c - (W2a + W2b)`* | *`+0.013 pp`* | *`+0.018 pp`* | *`+0.009 pp`* | — | — | — | *`-0.0001` (`+0.02 pp` tail)* |

---

### 6.4 Policy Box & Iso-Budget Swap Audit: Ex-Ante `YouthGrant` Launch vs. Work-Tested Ex-Post Baby Bonus ("Kiwi Kids Grant")

To test whether launching young adults into housing and career readiness outperforms an ex-post cash rebate paid after childbirth, `Audit_8D_Counterfactual_Synergy.m` conducts an exact **budget-neutral iso-fiscal horse-race** anchored to the August 2026 New Zealand First **"Kiwi Kids Grant"** proposal (`NZD 5,000/yr` tax-free per child across ages `0–3`, `~NZD 400M/yr` steady-state fiscal cost, gated by a paid-work eligibility test `l > 0`) and contemporaneous critiques regarding unaddressed metro rents and work-test exclusion (Sepuloni & Tuiono, August 2026; Koi Tu, April 2026).

Under the real 2025 NZD numeraire ($`1.0 = \text{NZD } 95,000`$), a `NZD 5,000/yr` transfer across the 3-year infancy window corresponds to $`\Delta T_{\text{KKG}} = (5000 / 95000) \times 0.50 = 0.026316`$ units/yr averaged over the 6-year `f = 1` Stage-1 state, gated in `ReturnFn_SpatialHH_SemiExo8D.m` by `double(l > 0)`. Both instruments are evaluated across three exact iso-budget tiers (financed in every experiment by the endogenous budget-clearing $`\Delta \tau_l`$):

1. **Tier A — `NZD 400M/yr` Wellbeing Silo Horse-Race (`0.00141–0.00143` Numeraire/Capita):**
   * `1_Silo_KKG_400M` delivers only **`+0.37%`** Dynasty CEV (`+0.07%` `h1-h2` Young Renter CEV) in `NZ_GUiNZ2009` (`+0.44%` / `+0.07%` in `NZ_Dunedin1972`) and slightly *erodes* Generation-2 launch skill (`-0.0001` to `-0.0003`). Because intended births and paid work concentrate after tenure transition, **`90.5%` to `91.3%` of Kiwi Kids Grant dollars flow as intramarginal windfalls to existing `ten = 2` homeowners**, while non-employed (`l = 0`) distressed Stage-1 mothers are excluded by the work test.
   * Redirecting the **exact same `0.00141` numeraire/capita** into an age-20 `YouthGrant` (`2_Silo_YouthGrant_400M`) generates **`+4.10%` (`GUiNZ`) to `+4.11%` (`Dunedin1972`) Dynasty CEV** (`11.1x` and `9.3x` higher welfare per fiscal dollar) and **`+1.42%` to `+1.44%` Young Renter CEV** (`20x` higher), with nearly `70%` of recipients still in the `ten = 1` renter state prior to the Kiyotaki LVR gate.
2. **Tier B — Canonical `SS1` Scale (`0.00056` Numeraire/Capita) & Wedge-2 Swap (`LVT` Cooling x Instrument):**
   * At the canonical `YouthGrant_sched(2)` budget (`0.00056`/cap), `3_Silo_YouthGrant_SS1` outperforms `4_Silo_KKG_IsoSS1` by **`+0.91%` vs. `+0.12%`** in `NZ_GUiNZ2009` (`+0.93%` vs. `+0.18%` in `NZ_Dunedin1972`) and **`+0.37%` vs. `+0.03%`** for `h1-h2` Young Renters (`12x`).
   * Swapping `YouthGrant` out for the iso-budget Baby Bonus inside Wedge-2 (`6_W2_LVT_plus_KKG` vs. `5_W2_LVT_plus_GrantE`) drops `NZ_GUiNZ2009` Dynasty CEV from `+2.39%` to `+1.58%` and collapses Wedge-2 supermodularity eight-fold from **`+0.037 pp` to `+0.005 pp`**, because post-birth cash arrives *after* conception and cannot help young renters clear pre-birth LVR deposits.
3. **Tier C — Full `SS1` (`Te Kahui Waka`) Systemic Complementarity Swap (`0.00055` Numeraire/Capita):**
   * Adding `YouthGrant` (`8_SS1_with_YouthGrant`) to the grant-free `SS1` backbone (`7_SS1_NoGrant_Backbone`, `+8.82%` in `GUiNZ` / `+8.87%` in `Dunedin1972`) lifts Dynasty CEV to **`+10.64%` (`+1.83 pp` marginal gain)** and **`+10.70%` (`+1.83 pp` marginal gain)**—generating **`+0.922 pp` (`GUiNZ`) and `+0.908 pp` (`Dunedin1972`) of pure cross-stack complementarity** above its isolated silo return (`+0.91%` / `+0.93%`).
   * Replacing `YouthGrant` inside `SS1` with an identical-budget Baby Bonus (`9_SS1_swap_KKG`, where `94.0%–94.2%` of recipients are already homeowners) lifts `SS1` from `+8.82%` to just **`+8.95%`** (`+0.017 pp` synergy in `GUiNZ`; `-0.063 pp` anti-synergy in `Dunedin1972`), forfeiting **`+1.69 pp` to `+1.72 pp` of permanent Dynasty CEV** and `+0.69 pp` of Young Renter CEV.

#### Table 2D.4: Iso-Budget Swap & Complementarity Horse-Race — Age-20 `YouthGrant` Launch vs. Work-Tested Ex-Post Baby Bonus ("Kiwi Kids Grant", `dt = 3`)

| Profile & Iso-Budget Experiment | Annual Grant Cost (Numeraire/cap) | Overall Dynasty CEV | `h1-h2` Young Renter CEV | Non-Employed (`l = 0`) Stage-1 Mother CEV | Homeowner (`ten = 2`) Recipient Share | $`\Delta \Omega_{\text{unplan}}`$ ($`\Delta \Omega_{\text{childless}}`$) | Gen-2 $`\Delta \bar{\theta}_c^{\prime}`$ (Low-Tail `<= 0.80`) | Wedge / `SS1` Synergy (`pp`) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`NZ_GUiNZ2009` — `1_Silo_KKG_400M`** | `0.00141` | `+0.37%` | `+0.07%` | `+0.06%` | `90.5%` | `-4.3 pp` (`-3.3 pp`) | `-0.0001` (`73.6%`) | — |
| **`NZ_GUiNZ2009` — `2_Silo_YouthGrant_400M`** | `0.00141` | `+4.10%` | `+1.42%` | `-0.06%` | `30.2%` | `-3.9 pp` (`-1.8 pp`) | `+0.0013` (`73.3%`) | — |
| **`NZ_GUiNZ2009` — `3_Silo_YouthGrant_SS1`** | `0.00056` | `+0.91%` | `+0.37%` | `-0.03%` | `28.9%` | `-0.9 pp` (`-0.1 pp`) | `+0.0004` (`73.5%`) | — |
| **`NZ_GUiNZ2009` — `4_Silo_KKG_IsoSS1`** | `0.00056` | `+0.12%` | `+0.03%` | `+0.02%` | `90.2%` | `-1.5 pp` (`-1.1 pp`) | `-0.0000` (`73.6%`) | — |
| **`NZ_GUiNZ2009` — `5_W2_LVT_plus_GrantE`** | `0.00056` | `+2.39%` | `+1.90%` | `+1.65%` | `29.5%` | `-2.6 pp` (`+0.2 pp`) | `+0.0017` (`73.1%`) | `+0.037 pp` |
| **`NZ_GUiNZ2009` — `6_W2_LVT_plus_KKG`** | `0.00056` | `+1.58%` | `+1.56%` | `+1.69%` | `91.8%` | `-3.4 pp` (`-0.6 pp`) | `+0.0013` (`73.2%`) | `+0.005 pp` |
| **`NZ_GUiNZ2009` — `7_SS1_NoGrant_Backbone`** | `0.00000` | `+8.82%` | `+6.50%` | `+4.50%` | `0.0%` | `-26.3 pp` (`-4.3 pp`) | `+0.0426` (`57.4%`) | — |
| **`NZ_GUiNZ2009` — `8_SS1_with_YouthGrant`** | `0.00055` | `+10.64%` | `+7.20%` | `+4.47%` | `30.6%` | `-26.9 pp` (`-5.1 pp`) | `+0.0429` (`57.3%`) | `+0.922 pp` |
| **`NZ_GUiNZ2009` — `9_SS1_swap_KKG`** | `0.00055` | `+8.95%` | `+6.51%` | `+4.51%` | `94.2%` | `-26.9 pp` (`-5.8 pp`) | `+0.0423` (`57.5%`) | `+0.017 pp` |
| **`NZ_Dunedin1972` — `1_Silo_KKG_400M`** | `0.00143` | `+0.44%` | `+0.07%` | `+0.07%` | `91.3%` | `-4.8 pp` (`-3.8 pp`) | `-0.0003` (`73.0%`) | — |
| **`NZ_Dunedin1972` — `2_Silo_YouthGrant_400M`** | `0.00143` | `+4.11%` | `+1.44%` | `-0.06%` | `30.9%` | `-3.6 pp` (`-1.9 pp`) | `+0.0011` (`72.6%`) | — |
| **`NZ_Dunedin1972` — `3_Silo_YouthGrant_SS1`** | `0.00056` | `+0.93%` | `+0.36%` | `-0.03%` | `29.7%` | `-0.8 pp` (`-0.3 pp`) | `+0.0003` (`72.8%`) | — |
| **`NZ_Dunedin1972` — `4_Silo_KKG_IsoSS1`** | `0.00056` | `+0.18%` | `+0.03%` | `+0.02%` | `91.0%` | `-1.7 pp` (`-1.4 pp`) | `-0.0000` (`72.9%`) | — |
| **`NZ_Dunedin1972` — `5_W2_LVT_plus_GrantE`** | `0.00056` | `+2.44%` | `+1.81%` | `+1.57%` | `30.3%` | `-2.4 pp` (`+0.1 pp`) | `+0.0016` (`72.4%`) | `+0.047 pp` |
| **`NZ_Dunedin1972` — `6_W2_LVT_plus_KKG`** | `0.00056` | `+1.69%` | `+1.47%` | `+1.62%` | `92.2%` | `-3.8 pp` (`-1.5 pp`) | `+0.0011` (`72.5%`) | `+0.044 pp` |
| **`NZ_Dunedin1972` — `7_SS1_NoGrant_Backbone`** | `0.00000` | `+8.87%` | `+6.36%` | `+4.44%` | `0.0%` | `-25.2 pp` (`-5.3 pp`) | `+0.0444` (`55.8%`) | — |
| **`NZ_Dunedin1972` — `8_SS1_with_YouthGrant`** | `0.00055` | `+10.70%` | `+7.07%` | `+4.42%` | `31.4%` | `-25.8 pp` (`-6.0 pp`) | `+0.0446` (`55.8%`) | `+0.908 pp` |
| **`NZ_Dunedin1972` — `9_SS1_swap_KKG`** | `0.00055` | `+8.98%` | `+6.38%` | `+4.46%` | `94.0%` | `-25.7 pp` (`-6.3 pp`) | `+0.0441` (`55.9%`) | `-0.063 pp` |

---

<!-- BEGIN_SECTION_6_5_SPEEDUP_ABLATION -->
### 6.5 Computational Architecture & Four-Layer Speedup Ablation (`Table 2D.5`)

Solving the calibrated 27-period ($`J = 27`$, `dt = 3`, ages 20--98) 8D endogenous-fertility Bellman and Kolmogorov problem $`\lbrack a, h, \theta_c, \text{ten}, \text{hlth}, f, z, j \rbrack`$ (`[61, 7, 9, 2, 2, 4, 7, 27]`, $`430,416`$ states per period and $`l_d = 5`$ simultaneous discrete controls) across `66` full dynasty-closed general-equilibrium counterfactuals is intractable in unfactored dynamic programming toolkits. Upstream Stock `VFIToolkit-matlab` cannot condition semi-exogenous Markov transitions on continuous next-period liquid wealth $`a^{\prime}`$ (`pi_semiz_az`); folding `[ten, hlth, f]` (`16` states) into the standard endogenous grid multiplies single-slice `ReturnMatrix` memory and FLOPs by $`16^2 = 256\times`$ (`282.3 GB` per slice). Even after granting a semi-exogenous `lowmemory = 2` baseline (`R00`), an unsplit $`N_d = 336`$ evaluation requires `23.5 GB` of transient GDDR VRAM (crashing 8--16 GB GPUs) and $`1.667 \times 10^{12}`$ scalar `ReturnFn` evaluations per solve.

#### Table 2D.5: Multi-Backend Computational Speedup Ablation (`NZ_GUiNZ2009`, `Auckland`, `dt = 3`, `5`-IG Dynasty)

| Rung | Architectural Optimization Layer | `matlab_cuda` (`RTX 5090`, 32 GB) | `matlab_cpu` (`M5Max` Headless) | `octave_pool` (`M5Max`, 16 Workers) | Bellman Parity $`\max \vert V - V_{\text{R4}} \vert`$ |
| :--- | :--- | :---: | :---: | :---: | :---: |
| `R00` | Stock `VFIToolkit` (`lowmem=2`): unsplit $`N_d = 336`$ (`4.41 GB`/slice) + `repelem` EV + unpruned Dist | 5,661.28s† (**1.0x**, 103.79 h) | 8,704,115s† (**1.0x**, 18.2 yr) | 226,874,696s† (**1.0x**, 474.5 yr) | $`\le 1.42 \times 10^{-14}`$ |
| `R0` | + `UFHorz` outer-decision split (`1.10 GB`/slice) + implicit `pi_semiz_az` EV + reachability-pruned Dist | 4,466.95s† (**1.3x**, 81.89 h) | 8,092,564s† (**1.08x**, 16.9 yr) | 227,514,875s† (**1.00x**, 475.8 yr) | `0.00e+00` |
| `R1` | + **Layer 1:** 1D Calendar `PhaseSplit` (`2`-asset `[a, h]` post-parenting & retirement pruning) | 2,547.68s† (**2.2x**, 46.71 h) | 4,287,231s† (**2.0x**, 9.0 yr) | 119,476,788s† (**1.9x**, 249.9 yr) | `0.00e+00` |
| `R2` | + **Layer 2:** 2D $`(j, f)`$ Sub-Manifold DAG + Proposition 1 Cross-Phase Linearity ($`N_{\text{semiz}}: 16 \to 4`$) | 581.16s (**9.7x**, 10.65 h) | 825,124s† (**10.5x**, 1.7 yr) | 22,775,289s† (**10.0x**, 47.6 yr) | `0.00e+00` |
| `R3a` | + **Layer 3a:** Factored Implicit-Broadcast `ReturnFn` (`vfi_arrayfun_broadcast` + L2 tile, `1` CPU core) | n/a (fused in `R3`) | n/a (fused in `R3`) | 1,271.37s† (**178,449x**, 23.31 h) | `0.00e+00` |
| `R3` / `R3b` | + **Layer 3b:** Device Hierarchy (`GDDR7` L2 Scalar-Shock Guard / Multi-Core JIT / `16`-Worker RAMDisk Pool) | 108.67s (**52.1x**, 1.99 h) | 83.51s (**104,232x**, 1.53 h) | 392.00s (**578,766x**, 7.19 h) | `0.00e+00` |
| `R4` | + **Layer 4:** Sparse Perron--Frobenius Tan Push-Forward (`StationaryDist_8D_Fertility_DAG`) = **Production** | **14.63s** (**386.9x**, **0.27 h**) | **47.61s** (**182,825x**, **0.87 h**) | **117.62s** (**1,928,935x**, **2.16 h**) | Reference (`0.00e+00`) |
| `R5_RetireDC` | Exploratory: `R4` + Choice-Conditional `DC2A` on Strictly Monotone Retirement ($`j = 16 \dots 27`$) | 15.84s (**357.4x**, 0.29 h) | 47.91s (**181,677x**, 0.88 h) | 118.68s (**1,911,721x**, 2.18 h) | `0.00e+00` (`0-ULP`) |
| `R5_All2ADC` | Exploratory: `R4` + Choice-Conditional `DC2A` Across All `2`-Asset Sub-Manifolds | 17.61s (**321.5x**, 0.32 h) | 48.08s (**181,029x**, 0.88 h) | 143.45s (**1,581,547x**, 2.63 h) | `0.00e+00` (`0-ULP`) |

*Notes:* Generated by `pipelines/Benchmark_4Layer_Speedup_Ablation.m` and gated by `tests/test_speedup_ablation_parity.m`. Each cell reports `Total Solve Time (Cumulative Speedup vs. R00, Implied 66-Solve Suite Wall-Clock)`; `R4` VFI vs. 5-IG Kolmogorov splits are `10.35s + 4.28s` (`matlab_cuda`, `480.8x` VFI / `159.7x` Kolmogorov; Leave-One-Out penalties `3.96x` `LOO_No2DDAG`, `33.29x` `LOO_NoVec`, and `7.58x` `LOO_NoSparse`), `46.42s + 1.19s` (`matlab_cpu`, `187,515x` VFI / `228.9x` Kolmogorov; Leave-One-Out penalties `4.97x` `LOO_No2DDAG`, `18,536x` `LOO_NoVec`, and `1.74x` `LOO_NoSparse`), and `113.25s + 4.36s` (`octave_pool`, `2,003,220x` VFI / `732.4x` Kolmogorov; Leave-One-Out penalties `4.30x` `LOO_No2DDAG`, `192,420x` `LOO_NoVec`, and `3.33x` `LOO_NoSparse`). Entries marked `†` scale live-measured `UFHorz` kernel slices across exact integer lifecycle multiplicities (`0.00e+00` column parity verified on every probed slice).

Four structural diagnostics emerge from the multi-backend ablation:

* **Zero-Approximation Compression Across Six Orders of Magnitude:** The four-layer stack compresses the 66-solve empirical suite from **103.8 hours (`4.3 days`) to 16.1 minutes (`0.27 h`)** on an NVIDIA `RTX 5090`, from **18.2 yr to 0.87 hours (`52.4 min`)** on headless `M5Max` MATLAB CPU, and from **474.5 yr to 2.16 hours** on open-source GNU Octave (`16` `/Volumes/VFI_RAMDisk` workers), closing Octave's `26.1x` scalar-interpreter deficit at `R00` down to a `2.47x` gap behind commercial MATLAB on identical Apple Silicon.
* **Choice-Conditional vs. Unconditional Policy Monotonicity (`R5_RetireDC` & `R5_All2ADC`):** Enforcing the Hubbard--Skinner--Zeldes (1995) consumption-floor asset test (`valid_budg`) in full retirement ($`j = 16 \dots 27`$) yields **strict unconditional policy monotonicity across all `2,540,160` retirement transitions** (`0` violating edges on `f3_Launched_Retire` and `f0_PostFecund_Retire`), whereas working and fertile sub-manifolds ($`j = 1 \dots 15`$) exhibit `1`-grid-point unconditional sawtooth steps (`0.02%--0.05%` of edges) at discrete `(l, Ih, ic, d_bid)` regime switches. Because `UFHorz`'s `DC2A` brackets monotonicity *conditional* on each `(d, h^{\prime})` choice tuple prior to taking the discrete envelope, both `R5_RetireDC` and `R5_All2ADC` achieve **`0.00e+00` (`0-ULP`) Bellman and Kolmogorov parity** across all three backends—while confirming that with the adaptive `B_z = 1` scalar-shock L2/SLC residency guard and `16`-worker `pi_semiz_az` RAMDisk pooling active, fused full-grid `R4` matches or outpaces `DC2A` across every backend (`10.35s` vs. `13.38s` VFI on `matlab_cuda`, `46.42s` vs. `46.95s` on `matlab_cpu`, and `113.25s` vs. `139.51s` on `octave_pool`) without Stage-2 `maxgap` bracketing overhead.
* **Zero-Variance Perron--Frobenius vs. Monte Carlo Cohort Simulation:** Forward sparse Tan push-forward (`R4`) conserves cohort probability mass to $`\le 3.8 \times 10^{-15}`$ in `0.24--0.87s` per pass across all three backends, whereas a $`10^5`$-agent Monte Carlo panel requires `0.33--0.99s` per pass while retaining $`L_1`$ distribution sampling noise of `0.116--0.118` (`> 11` percentage points across age-state cells), swamping subtle Wedge-2 supermodularity cross-differences.
* **Minimal Stock `VFIToolkit` General-Equilibrium Benchmark:** A standalone 8-PType (`4 Rolled-Up NZ Regions x 2 Skill Tiers`, `dt = 3`, $`J = 27`$; complementing the full `10-PType` 5-Region `MixHorz` core) general-equilibrium replication built strictly in unmodified Stock `VFIToolkit-matlab` (`ValueFnIter_Case1_FHorz_PType` + `StationaryDist_Case1_FHorz_PType`) independently confirms the directional superiority of an iso-budget Age-20 `YouthGrant` (`+1.22%` CEV) over the work-tested `NZFirst_KKG` Baby Bonus (`+0.34%` CEV, `55.4%` high-skill capture), while proving that amputating Age-20 Ben-Porath human-capital training ($`I_h \to h^{\prime}`$), wealth-contingent `pi_semiz_az` precarity hazards, and two-stage CES child skill $`\theta_c^{\prime}`$ understates the full 8D `YouthGrant` welfare gain (`+4.10%` Silo / `+10.64%` `SS1`) by more than three-fold.
<!-- END_SECTION_6_5_SPEEDUP_ABLATION -->

---

### Navigation to Companion Volumes
* **Back to [Document 2E (Sections 8–9)](Document%202E.md):** *Part E — Compositional Policy Algebra, Combinatorial Citizens' Assembly Clearinghouse, & 7D `[Tenure, Health]` Sufficiency Audit.*
* **Continue to [Document 2G](Document%202G.md):** *Part G — 12 Unified Literature Contributions, `NZ x FI x SE` Three-Twin Synthesis (`Tables 32–33, 48–49`), Codebase Manifest, & Master Reference Library.*
* **Front Door & Master Index:** [Document 2](Document%202.md) | **Frontier Volumes (`[E3–E4]`):** [Document 2T (`Sections T1–T8`)](Document%202T.md) · [Document 2R (`§1–7`)](Document%202R.md) · [Document 2W (`§1–7`)](Document%202W.md) | **Practice & Constitutional Synthesis:** [Document 4](Document%204.md) · [Document 5](Document%205.md)

