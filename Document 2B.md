# Document 2B: Intergenerational Welfare Technical Specification — Part B: Finite-Horizon Household Problem & Intergenerational Migration Operators
*A GPU-Accelerated Mixed Finite/Infinite-Horizon 5-Region + Abroad Spatial Overlapping Generations & 2-Node HVDC Exergy Framework (With Exact 4-Region `Rural` Rollup Parity; Sections 3–4)*

**Author:** Michael Tiemann ([mdtiemann@gmail.com](mailto:mdtiemann@gmail.com))  
**Date:** December 2026 | **Code & Replication Repository:** [github.com/MichaelTiemann/IGWelfare](https://github.com/MichaelTiemann/IGWelfare)  
*Companion to [Document 2](Document%202.md) (MONIAC to Tomography & Master Index), [Document 2A](Document%202A.md) (`§0–2`: Architecture, Firms & Exergy SOE), [Document 2B](Document%202B.md) (`§3–4`: 5D Household & Intergen/Migration), [Document 2C](Document%202C.md) (`§5–6`: Fiscal Ledgers & SMM Calibration), [Document 2D](Document%202D.md) (`§7`: Transition Dynamics & Referee Ledgers), [Document 2E](Document%202E.md) (`§8–9`: Policy Algebra, Clearinghouse & 7D Audit), [Document 2F](Document%202F.md) (`§10A`: 8D Fertility DAG), [Document 2G](Document%202G.md) (`§10B–12`: Contributions, Synthesis, Manifest & References), [Document 2T](Document%202T.md) (`T1–T8` Tutorial), [Document 2R](Document%202R.md) (`§1–7`: Resilience & Shocks), [Document 2W](Document%202W.md) (`§1–7`: Wellbeing Tomography), [Document 1A](Document%201A.md)–[Document 1I](Document%201I.md), [Document 3](Document%203.md), [Document 4](Document%204.md), and [Document 5](Document%205.md)*

*Disclaimer:* No people nor organizations mentioned herein have endorsed this work unless stated otherwise. This is the work of the author, and all errors and omissions are his alone.

---

## 3. Finite-Horizon Household Problem Across Aspects 1, 2, and 3

### 3.1 State Vector, Decision Grids, & Return Function Signature

In the canonical 5D GPU experience-asset specification (`Solve_IGW_Baseline_SteadyState.m`, `ReturnFn_SpatialHH.m`, and `HumanCapital_Lifecycle_aprimeFn.m`), a household in region *k* at age bracket $`j \in \lbrace 1, \dots, J \rbrace`$ has endogenous state vector $`(a, h, \theta_c)`$, exogenous productivity state *z*, and chooses decision vector $`d = (\ell, I_h, i_c)`$:

* **`d_grid` (`n_d = [4, 3, 7]`, 84 composite decision states):**
  * $`\ell \in \lbrace 0, 0.5, 0.8, 1.0 \rbrace`$ ($`n_{d_1} = 4`$, extensive and intensive margin market labor supply).
  * $`I_h \in \mathrm{linspace}(0, 0.30, 3)^{\top}`$ ($`n_{d_2} = 3`$, adult Ben-Porath on-the-job training time, constrained by $`I_h = 0`$ when $`\ell = 0`$ and evolving via $`h_{\mathrm{exp}} = (1 - \delta_{hc})h + \mathbb{I}_{\ell > 0}(0.14 \, \mathrm{scale\_dt}) I_h^{\alpha_I} h^{\alpha_H}`$ for $`j < J_r`$).
  * $`i_c \in \lbrack 0, 0.50 \rbrack`$ ($`n_{d_3} = 7`$, private early/school child skill investment, placed last in `n_d` as the experience-asset control). To prevent working families in the residual after-housing-costs (AHC) squeeze (**Node 2**) from being artificially rounded down to the `i_c = 0` corner—which occurs under linear spacing where the first positive rung sits at `0.0833` (~NZD 7,917/yr)—`d_grid_ic` uses a convex power grid:

$$
d_{\mathrm{grid,ic}} = 0.50 \times \left(\mathrm{linspace}(0, 1, 7)\right)^{1.8} = \lbrack 0, 0.0203, 0.0706, 0.1460, 0.2456, 0.3649, 0.5000 \rbrack^{\top}
$$

    providing accessible interior rungs at $`i_{c,2} = 0.0203`$ (~NZD 1,929/yr) and $`i_{c,3} = 0.0706`$ (~NZD 6,707/yr) while matching the 7-tier resolution of *h* and *z*.
* **`a_grid` (`n_a = [61, 7, 9]`, 3,843 endogenous states; `26,901` total states per cohort across `n_z = 7`):**
  * $`a \in \lbrack 0, 25 \rbrack`$ ($`n_{a_1} = 61`$, household liquid net worth spaced cubically via $`25 \times (\mathrm{linspace}(0, 1, 61))^3`$, concentrating 17 grid nodes below $`a = 0.48`$ [~NZD 45k] to resolve regional housing thresholds $`Q_k`$ via continuous sub-grid linear cell interpolation).
  * $`h \in \lbrace 0.45, 0.65, 0.85, 1.00, 1.20, 1.45, 1.80 \rbrace`$ ($`n_{a_2} = 7`$, canonical adult human capital tiers $`h_1 \dots h_7`$: $`h_1\text{--}h_2`$ Struggling, $`h_3\text{--}h_5`$ Core, $`h_6\text{--}h_7`$ Thriving).
  * $`\theta_c \in \mathrm{linspace}(0.45, 1.85, 9)^{\top}`$ ($`n_{a_3} = 9`$, continuous-interpolation child skill experience asset governed by `HumanCapital_Lifecycle_aprimeFn.m`, placed last in `n_a`).
* **`z_grid` (`n_z = 7`):** $`z \in \mathcal{Z}_{hh}`$ ($`n_z = 7`$, 7-point Rouwenhorst idiosyncratic earnings shock [Kopecky & Suen, 2010] with $`\rho_z = 0.85`$ and region-specific drift $`\mu_k`$ and volatility $`\sigma_k \in \lbrack 0.11, 0.24 \rbrack`$, where $`i_z \in \lbrace 1, 2 \rbrace`$ denotes unemployment or severe low-wage distress).

### 3.2 Budget Constraint, Stone-Geary Subsistence, LVR Housing User Cost, & Period Flow Utility

During working life ($`j < J_r`$), gross labor earnings are $`y_{\mathrm{lab}} = w_k h z \ell`$ (with training time $`I_h`$ entering convex time disutility alongside market work $`\ell`$), while retirees ($`j \ge J_r`$, where $`\ell = I_h = i_c = 0`$) receive universal New Zealand Superannuation $`p_{\mathrm{super}}`$ protected by annualized consumption floor $`\underline{c}`$ (`c_floor`). Letting $`\varsigma_{\Delta t} = \Delta t / 5`$ (`scale_dt`) scale 5-year flow variables relative to unscaled balance-sheet stocks (`a`, `aprime`, and age-20 `YouthGrant` *E*), the Labrousse–Perdereau spatial transfer $`T_{\mathrm{geo}}`$, credit-constrained subsistence energy floor $`\bar{e}_{\mathrm{eff},k}`$, and annualized net-of-GST expenditure $`c_{\mathrm{eff}}`$ in `ReturnFn_SpatialHH.m` are:

$$
T_{\mathrm{geo}}\left(y_{\mathrm{lab}}, k\right) = T_k \exp\left(-\left(2.35 - 0.65 K_{\mathrm{wh\bar{a}nau},k}\right) y_{\mathrm{lab}}\right), \qquad \bar{e}_{\mathrm{eff},k}\left(a\right) = \bar{e}_k \left(1 + 0.15 \, \mathbb{I}\left(a < 0.12 Q_k\right)\right)
$$

$$
c_{\mathrm{budget}} = \left(1 - \tau_a\right)^{\Delta t} a + r\left(\Delta t\right)\left(1 - \tau_k\right) a - a^{\prime} + \mathbb{I}_{\lbrace j = 1 \rbrace} E + \varsigma_{\Delta t} \left\lbrack \left(1 - \tau_l\right) y_{\mathrm{lab}} + T_{\mathrm{geo}} + \mathbb{I}_{\lbrace j \ge J_r \rbrace} p_{\mathrm{super}} - \mathbb{I}_{\lbrace j \in \mathcal{J}_{c,1} \cup \mathcal{J}_{c,2} \rbrace}\left(1 - s_{\mathrm{sub}}\right) i_c - \bar{e}_{\mathrm{eff},k}\left(a\right) - \mathrm{Drag}_{\mathrm{sandwich}} \right\rbrack
$$

$$
c_{\mathrm{eff}} = \frac{1}{\varsigma_{\Delta t}} \max\left(\varsigma_{\Delta t} \, \underline{c}, \frac{c_{\mathrm{budget}}}{1 + \tau_c}\right)
$$

Adapted from Kiyotaki, Michaelides, and Nikolov (2024), floored regional rental and owner user costs $`rr_k = \max\left(0.010 Q_k, (1 + \mu_{\mathrm{maint}} - G_k / R_{\mathrm{ann}}) Q_k\right)`$ and $`rh_k = \max\left(0.008 Q_k, (1 + \mu_{\mathrm{maint}} - \upsilon_h - G_k / R_{\mathrm{ann}}) Q_k\right)`$ (where $`R_{\mathrm{ann}} = (1 + r)^{1/\Delta t}`$) induce the baseline regional tenure benchmark $`\xi_{\mathrm{reg},k} = \min\left(1, \frac{1}{\bar{\chi}} \frac{rr_k}{rh_k}\right)`$. Conditioning on the 20% LVR deposit threshold ($`0.20 Q_k`$), skill-capitalized `YouthGrant` access $`E_{\mathrm{cap}}(h, j) = \mathbb{I}_{\lbrace j=1 \rbrace} E \min(1.20, \max(0.35, h^{0.75}))`$, and the comonotonic eviction/transience tail ($`a < 0.08 Q_k \land z < 0.85`$) yields state-contingent housing user cost $`p_H(a, h, z, Q_k, j)`$:

$$
\xi_{\mathrm{hh}}\left(a, h, Q_k, j\right) = \min\left(1.0, \xi_{\mathrm{reg},k} \left\lbrack 0.94 + 0.10 \min\left(1.0, \max\left(0.0, \frac{a + E_{\mathrm{cap}}(h, j)}{0.20 Q_k}\right)\right) \right\rbrack\right)
$$

$$
p_H\left(a, h, z, Q_k, j\right) = \begin{cases}
\left(\xi_{\mathrm{hh}} \, rh_k + \left(1 - \xi_{\mathrm{hh}}\right) \frac{rr_k}{0.5 \bar{\chi}}\right)\left(1 + 0.04 \, \mathbb{I}\left(a < 0.08 Q_k \land z < 0.85\right)\right) & \mathrm{if}\ j < J_r \\
rh_k & \mathrm{if}\ j \ge J_r
\end{cases}
$$

Under the schema-validated 10-key `Local_Government_Overlay` in `Apply_Empirical_Data.m`, baseline `SS0` asset levy $`\tau_a`$ and regional incompressible overhead $`\bar{e}_k`$ decompose **iso-Bellman** (`1e-12` preservation of solved `SS0` value functions and policies across both `5reg` and `4reg` topologies, `tests/test_cr1_local_rates_schema_and_parity.m`) into **Crown wealth/land tax + Local Council ad-valorem property rates** ($`\tau_a = \tau_{a,\mathrm{Crown}} + \tau_{\mathrm{rates,prop},k}`$, governed by `Local_PropTax_Share_Of_tau_a_SS0` and `Regional_Rates_Intensity_5x1`) and **non-rates energy/transport subsistence + regressive fixed council/water charges** ($`\bar{e}_k = \bar{e}_{\mathrm{nonUAGC},k} + \bar{e}_{\mathrm{UAGC},k}`$, governed by `UAGC_Fixed_Share_SS0`). Optimal non-durable consumption $`c_{nd} = \phi_{nd} c_{\mathrm{eff}}`$ and housing services $`c_H = (1 - \phi_{nd}) c_{\mathrm{eff}} / p_H`$ combine in the Cobb-Douglas composite $`u_{\mathrm{comp}} = c_{\mathrm{eff}} \, \phi_{nd}^{\phi_{nd}} (1 - \phi_{nd})^{1 - \phi_{nd}} p_H^{\phi_{nd} - 1}`$ (while `Transfer_Geo` surges in `SS1` to `[0.038, 0.031, 0.025, 0.028]` and retires by $`\psi_{\mathrm{retire},T} = 85\%`$ in `SS2` to `[0.018, 0.013, 0.008, 0.004]` as regional `z_l` to `z_h` jobs take over, funding an additional `-0.64 pp` PAYE cut down to $`\tau_l = 18.25\%`$ [Ref 49, 56]). Period flow utility combines CRRA curvature $`\eta_c = 2.0`$ (`-1 / u_comp`) with skill-conditioned post-65 manual wear disutility $`\psi_{\mathrm{wear}}(h, j) = 1.0 + 0.35 \mathbb{I}(\mathrm{age}_j \ge 65 \land j < J_r)\max(0, (1.00 - h)/0.55)`$:

$$
u_{\mathrm{flow}} = \varsigma_{\Delta t} \left\lbrack -\frac{1}{u_{\mathrm{comp}}} - 0.85 \, \psi_{\mathrm{wear}}\left(h, j\right) \frac{\left(\ell + I_h\right)^{1.6}}{1.6} \right\rbrack
$$

#### 3.2.1 Discretization of Early Childhood Investment (`d_grid_ic`)
In the baseline VFI configuration (`Solve_IGW_Baseline_SteadyState.m`), household liquid assets $`a \in \lbrack 0, 25 \rbrack`$ use cubic spacing (`25 * linspace(0, 1, 61).^3`), providing high resolution across low-wealth states ($`a_1 \dots a_{17}`$ span `0` to `0.4741`, or NZD 0 to NZD 45,040 at the NZD 95,000 base scale). However, when the early childhood investment decision grid `d_grid_ic` ($`n_{ic} = 7`$ points on $`\lbrack 0, 0.50 \rbrack`$) is spaced linearly (`linspace(0, 0.50, 7)'`), the first positive investment rung sits at $`i_{c,2} = 0.0833`$ (~NZD 7,917/yr of private out-of-pocket expenditure).

For households in **Node 2 (Residual AHC Squeeze & Paper Support)** whose optimal private cash investment lies between NZD 1,500 and NZD 5,000/yr ($`i_c \in \lbrack 0.015, 0.055 \rbrack`$), a linear decision grid offers no interior point between `0` and `0.0833`, artificially rounding their policy choice down to the `i_c = 0` corner. Replacing linear spacing with a convex power grid of identical dimension ($`n_{ic} = 7`$, incurring zero additional GPU memory or Bellman iteration cost):

$$
d_{\mathrm{grid,ic}} = 0.50 \times \left(\mathrm{linspace}(0, 1, 7)\right)^{1.8} = \lbrack 0, 0.0203, 0.0706, 0.1460, 0.2456, 0.3649, 0.5000 \rbrack^{\top}
$$

introduces an accessible first positive rung at $`i_{c,2} = 0.0203`$ (~NZD 1,929/yr) and second rung at $`i_{c,3} = 0.0706`$ (~NZD 6,707/yr). This allows squeezed working families in Node 2 to register modest positive investments rather than pooling synthetically at `i_c = 0`.

#### 3.2.2 Continuous Sub-Grid Cell Interpolation for Regional Housing Thresholds
Because regional housing price multipliers $`Q_{\mathrm{reg}}(k)`$ span a threefold range (`Rural` `= 1.05` to `Auckland` `= 3.10`), hard boolean asset cutoffs such as $`a < \tau_1 Q_{\mathrm{reg}}`$ can fall near a grid node boundary in one region while sitting mid-interval in another. To prevent step-function discretization jumps when housing supply reforms ($`Q_{\mathrm{mult}}`$) shift $`Q_{\mathrm{reg}}`$, the 18-node Sankey aggregation evaluates continuous linear cell-fraction weights over the cubic asset grid $`a_1 < a_2 < \dots < a_{61}`$:

$$
w_{\mathrm{cell}}\left(a_i; \tau Q_{\mathrm{reg}}\right) = \min\left(1, \max\left(0, \frac{\tau Q_{\mathrm{reg}} - a_{i-1}}{a_i - a_{i-1}}\right)\right)
$$

with $`a_0 \equiv a_1 - (a_2 - a_1)`$. This ensures that marginal changes in regional housing costs ($`Q_{\mathrm{reg}}`$) and alloparental buffering ($`K_{\mathrm{wh\bar{a}nau}}`$) map smoothly into cohort population shares across all four regions.

---

### 3.3 Adolescent Family Unemployment Stress, Unbanked Skill Fade-Out, Bidirectional Montessori / Tuakana–Teina Mentoring (`M_mentor`), and the Importance of Whānau

In the two-stage Cunha–Heckman–Schennach skill technology (`HumanCapital_Lifecycle_aprimeFn.m`), childhood skill $`\theta_c`$ evolves across Stage 1 (ages 0–5, $`n_{s1}`$ steps with $`w_1 = 1 / n_{s1}`$ and $`\varphi_1 = 0.35 > 0`$) and Stage 2 (ages 6–17, $`n_{s2}`$ steps with $`w_2 = 1 / n_{s2}`$ and $`\varphi_2 = -0.95 < 0`$). Nominal public inputs $`G_{\mathrm{ECE},s}`$ are first converted into real regional educator staffing via the two-component *Kaiako* housing deflator $`\kappa_{\mathrm{kaiako}}(Q_k) = (1.65 / \max(0.80, Q_k))^{0.34} (\max(0.50, Q_{k,0}) / \max(0.50, Q_k))^{0.35}`$, inducing active mentoring reach $`M_{\mathrm{mentor}} = \min(1, \max(0, 0.173 + 20.0(\kappa_{\mathrm{kaiako}} G_{\mathrm{ECE},2} - 0.065)))`$ and *whānau*-trust-gated efficacy $`M_{\mathrm{trust}} = M_{\mathrm{mentor}} \lbrack 0.45 + 0.55 \min(1, K_{\mathrm{wh\bar{a}nau}}^{+} / 0.35) \rbrack`$:

$$
\theta_{c,\mathrm{ret}} = \max\left(10^{-4}, \theta_c - 0.14 w_2 \left(1 - M_{\mathrm{trust}}\right)\max\left(0, \theta_c - 0.78\right)\right)
$$

$$
I_{\mathrm{tot},1} = 0.52 + 1.15 \left\lbrack 0.35 i_c + \kappa_{\mathrm{kaiako}} G_{\mathrm{ECE},1}\left(1 + 0.15 M_{\mathrm{mentor}}\right) + \left(0.110 + 0.035 \mathbb{I}_{0.005 \le i_c < 0.035}\right) K_{\mathrm{wh\bar{a}nau}}^{+} + \bar{g}_{\mathrm{ECE}} \right\rbrack
$$

$$
I_{\mathrm{tot},2} = 0.66 + 1.10 \left\lbrack 0.35 i_c + \kappa_{\mathrm{kaiako}} G_{\mathrm{ECE},2} + 0.105 K_{\mathrm{wh\bar{a}nau}}^{+} + \bar{g}_{\mathrm{ECE}} \right\rbrack
$$

$$
\Theta_s\left(\tilde{\theta}_c\right) = \left\lbrack \gamma_{s,\mathrm{self}} \tilde{\theta}_c^{\varphi_s} + \gamma_{s,\mathrm{inv}} I_{\mathrm{tot},s}^{\varphi_s} + \gamma_{s,\mathrm{par}} \bar{h}_p^{\varphi_s} \right\rbrack^{1/\varphi_s}
$$

$$
\theta_c^{\prime} = \begin{cases}
\left(1 - w_1\right)\theta_c + w_1 \Theta_1\left(\theta_c\right) & \mathrm{if}\; j \in \mathcal{J}_{c,1} \\
\left(1 - w_2\right)\theta_{c,\mathrm{ret}} + w_2 \Theta_2\left(\theta_{c,\mathrm{ret}}\right)\exp\left(\Psi_{\mathrm{adolescent}}\right) & \mathrm{if}\; j \in \mathcal{J}_{c,2} \\
\theta_c & \mathrm{otherwise}
\end{cases}
$$

(Inside `ReturnFn_SpatialHH.m`, intra-period parental altruism $`u_{\mathrm{child}}`$ evaluates the corresponding log perceived skill increment $`(\omega_{ic} / n_{s}) \ln(\Theta_s)`$ alongside the continuation value $`V_{j+1}(a^{\prime}, h^{\prime}, \theta_c^{\prime}, z^{\prime})`$). Because Stage 2 exhibits strong dynamic complementarity ($`\sigma_2 = \frac{1}{1 - \varphi_2} = 0.51 < 1`$) and unbanked gain depreciation $`\delta_{\theta,\mathrm{fade}} = 0.14 w_2 > 0`$ above $`\theta_{\mathrm{base}} = 0.78`$ (Bailey et al., 2017; Rea & Burton, 2019; Lillard, 2005), early skill gains erode during middle childhood and early adolescence (`J = 5`, child ages 12–14) if children transition into passive schooling or if Stage-2 socio-emotional stability collapses. We formalize two countervailing mechanisms operating at this gate:

*1. Compounded Two-Tier Household Stress & Adolescent Psychosocial Morbidity Shock ($`\mathcal{D}_{\mathrm{ic}}, \lambda_{\mathrm{psy}}`$):* Following the empirical job-displacement and *Family Stress Model* literature (Conger et al., 1992; Coelli, 2011) alongside contemporary Aotearoa longitudinal evidence on early-adolescent peer victimization, algorithmic compulsion, sexual harm, and depressive escalation (*Growing Up in New Zealand* "Now We Are Twelve", Morton et al., 2023/2024; *Youth19*, Fleming et al., 2020; ACC ISSC actuarial valuations), disengagement at the ages 12–14 gate (`J = 5`, **Node 7**) is driven by two interacting channels: (i) two-tier household corner/AHC-squeeze vulnerability $`\mathcal{D}_{\mathrm{ic}}(i_c) = \mathbb{I}(i_c < 0.005) + 0.55 \mathbb{I}(0.005 \le i_c < 0.035)`$ (where $`K_{\mathrm{wh\bar{a}nau}}^{\mathrm{net}} = K_{\mathrm{wh\bar{a}nau},k} - 0.28 \mathbb{I}_{\mathrm{Super}>65} \mathcal{D}_{\mathrm{ic}}(i_c)`$), and (ii) a cross-income psychosocial relational hazard $`\lambda_{\mathrm{psy}}(M_{\mathrm{trust}}, K_{\mathrm{wh\bar{a}nau}}^{+})`$ that erodes executive function across all socioeconomic tiers while compounding multiplicatively when household buffers are depleted (retaining a conservative 38% clinical persistence floor $`0.22 \times 0.38 = 0.0836`$ for acute CAMHS/ACC trauma):

$$
\lambda_{\mathrm{psy}} = \max\left(0.0836, 0.22 \left(1 - 0.52 M_{\mathrm{trust}}\right)\left(1 - 0.35 \min\left(1.0, \frac{K_{\mathrm{wh\bar{a}nau}}^{+}}{0.38}\right)\right)\right)
$$

$$
\Psi_{\mathrm{adolescent}} = -0.033 \left\lbrack \mathcal{D}_{\mathrm{ic}}\left(i_c\right) + \lambda_{\mathrm{psy}}\left(1 + 0.65 \mathcal{D}_{\mathrm{ic}}\left(i_c\right)\right) \right\rbrack \max\left\lbrace 0.38\left(0.35 \mathbb{I}_{i_c < 0.005} + \lambda_{\mathrm{psy}}\right), \max\left(0, \left(1 - 0.55 K_{\mathrm{wh\bar{a}nau}}^{\mathrm{net}}\right)\left(1 - 0.80 M_{\mathrm{trust}}\right)\right) \right\rbrace + 0.036 \max\left(0, M_{\mathrm{trust}} - 0.173\right)
$$

**2. Bidirectional Montessori / *Tuakana–Teina* Cross-Age Mentoring ($`M_{\mathrm{mentor}} \in \lbrack 0, 1 \rbrack`$):** While Stage 2 cognitive investment productivity is low ($`\gamma_{2,C,3} = 0.044`$), non-cognitive malleability remains more than twice as high ($`\gamma_{2,N,3} = 0.104`$, Cunha et al., 2010). Synthesizing indigenous *Tuakana–Teina* and *Ako* reciprocal *whānau* in *Kura Kaupapa Māori* and bilingual units, the Graeme Dingle Foundation's *Stars / Te Kāhui Whetū* and *Project K* peer-mentoring programs, CEFS *Food Youth Initiative (FYI)* and *GrowingChange* youth-led agricultural enterprises (92% non-recidivism [Ref 56]), high-agency vertical-*whānau* state schools, and Montessori's multi-age *Erdkinder* pedagogy (Lillard, 2005; Lillard & Else-Quest, 2006; Agostinelli, Saharkhiz, & Wiswall, 2024; Resnjanskij et al., 2024), structured cross-age mentoring where adolescents at `J = 5` mentor younger children at `J = 2..3` generates a **two-way intra-generational spillover** without adding an endogenous state variable:
- *Downward Scaffolding Multiplier on Stage 1 ($`\kappa_{\mathrm{down}} = 0.15 > 0`$):* Near-peer tutoring and role-modeling by the *tuakana* adolescent cohort augment the effective productivity of public early childhood investments (including fresh *Ka Ora, Ka Ako* and NC State CEFS *Farm-to-ECE* nutrition: +24%–33% vegetable intake, $`d = 1.20`$, +26.6 pp parent nutrition crowding-in, and 46% take-home garden produce [Ref 56]) for younger *teina*:

$$
G_{\mathrm{ECE},1}^{\mathrm{eff}} = \left(\kappa_{\mathrm{kaiako}} G_{\mathrm{ECE},1}\right)\left(1 + \kappa_{\mathrm{down}} M_{\mathrm{mentor}}\right) + \left(0.110 + 0.035 \mathbb{I}_{0.005 \le i_c < 0.035}\right) K_{\mathrm{wh\bar{a}nau}}^{+}
$$

- *Upward "Protégé Effect", Zero Fade-Out, & Stress Buffer on Stage 2 ($`\kappa_{\mathrm{up}} = 0.036 > 0`$):* Serving as a high-agency *tuakana* mentor builds adolescent executive function, self-regulation, and *mana*, driving unbanked Stage-1 skill fade-out $`(1 - M_{\mathrm{trust}})\delta_{\theta,\mathrm{fade}} \to 0`$ when *whānau* trust is intact and directly lifting $`\Psi_{\mathrm{adolescent}}`$ via `+0.036 max(0, M_trust - 0.173)`.

- *Intergenerational Adult Launch Projection & Vectorized Sub-Grid Crowding Operator:* Defining the threshold vector $`\tau_{\mathrm{cuts}} = \lbrack 0.025, 0.050, 0.080, 0.160 \rbrack`$ and the $`\lbrack n_{a_1} \times 4 \rbrack`$ sub-grid weight matrix $`W_{\mathrm{cell}}(a_i; \tau_{\mathrm{cuts}} Q_k) = \min(1, \max(0, (Q_k \tau_{\mathrm{cuts}} - a_{i-1}) / \Delta a_i))`$, `Build_IntergenTransitionMatrix.m` and `Plot_ChildFates_SSankey.m` evaluate the two-tier Waring-buffered housing crowding vector $`\mathrm{crowd}_{1D}(a_p; k) = W_{\mathrm{cell},3} \psi_{\mathrm{crowd,sev}} + (W_{\mathrm{cell},4} - W_{\mathrm{cell},3})(0.35 \psi_{\mathrm{crowd,ahc}})`$ and induce the anchored log-skill transition mean across the 7-point adult human capital grid $`h_{\mathrm{child}} \in \mathcal{H}`$:

$$
\mu_{\ln h}\left(h_p, i_c, z_p, a_p; k\right) = \rho_{hc} \ln\left(h_p^{\mathrm{eff}}\right) + \gamma_{ic} \ln\left(\frac{i_c^{\mathrm{eff}} + G_{\mathrm{ECE},1}^{\mathrm{eff}} + \bar{g}_{\mathrm{ECE}}}{\bar{i}_c + G_{\mathrm{ECE,base}} + \bar{g}_{\mathrm{ECE}}}\right) - \mathrm{crowd}_{1D}\left(a_p; k\right) + \Psi_{J=5}\left(z_p, i_c, M_{\mathrm{mentor}}, K_{\mathrm{wh\bar{a}nau}}\right) + \alpha_{\mathrm{grid}}
$$

**3. The Endogenous Pension–*Whānau* Coupling Operator ($`K_{\mathrm{wh\bar{a}nau}}^{\mathrm{eff}}(k)`$):** To make New Zealand Superannuation parameters ($`A_{\mathrm{super}}, p_{\mathrm{super}}`$) and regional housing user costs (*Q_k*) endogenously legible to the younger parenting generation without expanding the 5D GPU state vector $`(a, h, \theta_c, z, j)`$, `Configure_TimeGrid_Params.m`, `HumanCapital_Lifecycle_aprimeFn.m`, `ReturnFn_SpatialHH.m`, and `Build_IntergenTransitionMatrix.m` evaluate effective regional *whānau* capacity $`K_{\mathrm{wh\bar{a}nau}}^{\mathrm{eff}}(k) = K_{\mathrm{wh\bar{a}nau},0}(k) \cdot \Phi_{\mathrm{super}}(k)`$ from baseline proximity $`K_{\mathrm{wh\bar{a}nau},0} = \lbrack 0.42, 0.38, 0.32, 0.28 \rbrack`$ (`[Rural, Small, Large, Auckland]`) and the **Elder Time & Housing Stability Factor** $`\Phi_{\mathrm{super}}(k) \in \lbrack 0.45, 1.25 \rbrack`$:

$$
\Phi_{\mathrm{super}}(k) = \underbrace{\Phi_{\mathrm{time}}\left(A_{\mathrm{super}}\right)}_{\mathrm{Kuia~/~Aunty~time~availability}} \times \underbrace{\min\left(1.15, \max\left(0.50, \frac{p_{\mathrm{super}}}{0.18} \cdot \left(\frac{Q_{k,0}}{Q_k}\right)^{0.35}\right)\right)}_{\mathrm{Elder~neighborhood~tenure~stability}}
$$

- *Downstream Channels:* Where $`\Phi_{\mathrm{time}}(A_{\mathrm{super}}) = \exp(-\eta_{\mathrm{elder}}(A_{\mathrm{super}} - 65))`$ for $`A_{\mathrm{super}} \ge 65`$ ($`\eta_{\mathrm{elder}} = 0.09\text{ yr}^{-1}`$, yielding a -36.2% loss at Age 70: $`K_{\mathrm{wh\bar{a}nau}}^{\mathrm{eff}} \to [0.27, 0.24, 0.20, 0.18]`$) and $`\Phi_{\mathrm{time}}(A_{\mathrm{super}}) = 1 + 0.16 \tanh((65 - A_{\mathrm{super}})/1.80)`$ for $`A_{\mathrm{super}} < 65`$ (+8.1% boost at Age 64). In turn, $`K_{\mathrm{wh\bar{a}nau}}^{\mathrm{eff}}(k)`$ feeds directly into (i) Stage-1 informal *whānau* care and pooled *whānau* human capital $`\bar{h}_p`$, (ii) Stage-2 fade-out retention (`fade_residual`) and adolescent crisis buffering $`\Psi_{J=5}`$ (`psi_unemp_step`), and (iii) domestic youth retention (`whanau_stay_pull`) in $`\Pi_{\mathrm{mig}}`$.

**4. De Nardi (2004) Luxury Warm-Glow Bequest Motive (with Skill-Conditioned Mortality Gradient):** Evaluated for $`j \ge J_r`$ in `ReturnFn_SpatialHH.m` at CRRA curvature $`\eta_c = 2.0`$, weighting end-of-period net estate $`(1 - \tau_b)\max(0, a^{\prime})`$ by skill-conditioned mortality probability $`1 - s_j^{\mathrm{eff}}(h, j) = \min(0.99, \max(0.01, (1 - s_j)\exp(0.05(1.05 - h))))`$:

$$
u_{\mathrm{beq}}\left(a^{\prime}, h, j; \tau_b\right) = \mathbb{I}_{\lbrace j \ge J_r \rbrace} \left(1 - s_j^{\mathrm{eff}}(h, j)\right) b_1 \left(-\frac{1}{b_2 + \left(1 - \tau_b\right)\max\left(0, a^{\prime}\right)}\right)
$$

**5. Relational Altruism, Social Cohesion Utility ($`u_{\mathrm{rel}}`$), & Transparency International CPI Calibration:** Captures the utility gain experienced by citizens and aging parents when the struggling launch share ($`\mathrm{Frac}_{\mathrm{struggling}}`$) is compressed and domestic social cohesion ($`S_t`$, `S_cohesion`) rises as educated youth remain in New Zealand:

$$
u_{\mathrm{rel}}\left(\mathrm{Frac}_{\mathrm{struggling}}, S_t\right) = \chi_{\mathrm{rel}} \left\lbrack \left(0.285 - \mathrm{Frac}_{\mathrm{struggling}}\right) + 0.015 \left(S_t - 100\right) \right\rbrack
$$

- *Macro Social Cohesion Law of Motion:* Along the transition path, the macro **Social Cohesion Index** $`S_t`$ evolves endogenously as a linear functional of struggling-launch compression, youth brain-drain closure (`Nat_Emig_Abroad_Pct`), and moderated replacement-migration turnover (`Churn_Rate`):

$$
S_t = 100.0 + \zeta_{\mathrm{hardship}} \left(0.220 - \mathrm{Frac}_{\mathrm{struggling},t}\right) + \zeta_{\mathrm{ret}} \left(0.1093 - \mathrm{Emig}_{\mathrm{Nat},t}\right) - \zeta_{\mathrm{churn}} \max\left(0, \mathrm{Churn}_t - \overline{\mathrm{Churn}}\right)
$$

- *Empirical CPI Anchor:* Empirically, $`S_t`$ is anchored to New Zealand's sovereign **Transparency International Corruption Perceptions Index (CPI)** ("Social Credit Rating"), which declined from **96/100** (2004 peak) and **88/100** (#1 equal globally in 2021) to a 30-year low of **81/100** (#4 equal in the 2025/2026 release, behind **#1 Denmark at 89, #2 Finland at 88, and #3 Singapore at 84**; Office of the Controller and Auditor-General, *New Zealand's Integrity Inheritance*, 2026; TI-NZ *National Integrity System Gap Analysis*, 2026). Compressing $`\mathrm{Frac}_{\mathrm{struggling}}`$ from 0.220 to 0.015 and cutting $`\mathrm{Emig}_{\mathrm{Nat}}`$ from 10.93% to 7.60% lifts $`S_t`$ from 100.0 (*SS0*) to 118.4 (*SS1*) and 126.0 (*SS2*).

#### 3.3.1 Proposition `[2A-Prop-Factor2]`: Observational Equivalence Failure in Aggregate Public Skill Outlays — Metropolitan Cost-of-Living Deflation vs. Frontier Saturation

In the two-stage Cunha–Heckman–Schennach skill operator (`Section 3.3`), childhood human capital in stage $`s \in \lbrace 1, 2 \rbrace`$ evolves via:

$$
\Theta_s\left(\tilde{\theta}_c\right) = \left\lbrack \gamma_{s,\mathrm{self}} \tilde{\theta}_c^{\varphi_s} + \gamma_{s,\mathrm{inv}} I_{s,k}^{\varphi_s} + \gamma_{s,\mathrm{par}} \bar{h}_p^{\varphi_s} \right\rbrack^{\frac{1}{\varphi_s}}, \qquad I_{s,k} = i_c + G_{\mathrm{ECE},s}^{\mathrm{eff}}(k) + \bar{g}_{\mathrm{ECE}}
$$

with Stage-1 substitutability $`\varphi_1 \in (0, 1)`$ ($`\sigma_1 = \frac{1}{1 - \varphi_1} > 1`$), Stage-2 complementarity $`\varphi_2 < 0`$ ($`\sigma_2 = \frac{1}{1 - \varphi_2} \in (0, 1)`$), and unbanked Stage-1 skill fade-out $`\theta_{c,\mathrm{ret}} = \theta_c - \delta_{\theta,\mathrm{fade}}(1 - M_{\mathrm{mentor}})\max(0, \theta_c - \theta_{\mathrm{base}})`$ [Ref 11, 15]. Suppose region $`k`$ allocates nominal per-child public education expenditure $`B_{\mathrm{edu},s,k}`$ financed by working-age labor tax $`\tau_l`$, decomposed into educator wage cost $`W_{\mathrm{teach},k}(Q_k) = w_{\mathrm{base}} \left(Q_k / Q_{\mathrm{ref}}\right)^{\nu_Q}`$ (with housing cost-of-living pass-through $`\nu_Q > 0`$ and commercial lease/overhead share $`\xi_{\mathrm{ovh},k} \in \lbrack 0, 1)`$) times real educator throughput $`\mathrm{FTE}_{s,k}`$, augmented by pedagogical/mentoring conversion efficiency $`\varepsilon_{\mathrm{ped},s,k} > 0`$ (`daruich_mult` and $`1 + \kappa_{\mathrm{down}} M_{\mathrm{mentor}} \bar{\theta}_{J=5}`$):

$$
B_{\mathrm{edu},s,k} = \frac{W_{\mathrm{teach},k}(Q_k) \cdot \mathrm{FTE}_{s,k}}{1 - \xi_{\mathrm{ovh},k}} \Rightarrow G_{\mathrm{ECE},s}^{\mathrm{eff}}(k) = \varepsilon_{\mathrm{ped},s,k} \, \mathrm{FTE}_{s,k} = \frac{\varepsilon_{\mathrm{ped},s,k} \left(1 - \xi_{\mathrm{ovh},k}\right)}{w_{\mathrm{base}} \left(Q_k / Q_{\mathrm{ref}}\right)^{\nu_Q}} B_{\mathrm{edu},s,k}
$$

Then nominal expenditure $`B_{\mathrm{edu},s,k}`$ fails observational equivalence as a sufficient statistic for human-capital formation across three structural regimes:

1. **Non-Identifiability of Equal Nominal Outlays:** Two jurisdictions or reform paths with identical statutory per-child spending ($`B_{\mathrm{edu},s,A} = B_{\mathrm{edu},s,B}`$) generate divergent real skill increments ($`\Delta \Theta_{s,A} \neq \Delta \Theta_{s,B}`$) whenever metropolitan land overvaluation ($`Q_k`$), overhead leakage ($`\xi_{\mathrm{ovh},k}`$), or pedagogical autonomy ($`\varepsilon_{\mathrm{ped},s,k}`$) differ.
2. **Primate-City *Kaiako* Cost-of-Living Attenuation (`Auckland` vs. `Helsinki`):** Under uniform national nominal capitation ($`\bar{B}_{\mathrm{edu},s}`$) without regional land-value cooling ($`Q_{\mathrm{Auckland}} \gg Q_{\mathrm{Rural}}`$), real delivered instructional input decays strictly with $`Q_k`$:

$$
\frac{\partial \ln G_{\mathrm{ECE},s}^{\mathrm{eff}}(k)}{\partial \ln Q_k}\bigg\vert_{B_{\mathrm{edu},s,k} = \bar{B}_{\mathrm{edu},s}} = -\nu_Q < 0
$$

   Simultaneously, high $`Q_k`$ pushes liquidity-constrained renter parents onto the $`i_c = 0`$ corner (`Section 3.2`), starving $`I_{2,k}`$ inside the Stage-2 bottleneck ($`\varphi_2 < 0`$) and compressing metropolitan long-run earnings elasticities relative to provincial regions unless coupled with land-tax cooling ($`\tau_a > 0 \Rightarrow \Delta Q_k < 0`$).
3. **Concave Stage-1 Frontier Saturation vs. Starved Bottlenecks (`FI_FBC1987` vs. `NZ_Dunedin1972` on `P0_Early_0to5`):** Let $`\mathrm{MVPF}_{s,k}`$ denote the net welfare change of a tax-financed increment $`d B_{\mathrm{edu},1,k} > 0`$ holding Stage-2 mentoring fixed ($`M_{\mathrm{mentor}} = 0`$), where $`\mathrm{MCF}(\tau_l) > 1`$ is the marginal cost of public funds at labor wedge $`\tau_l`$. The marginal Stage-1 skill yield with respect to nominal spending is:

$$
\frac{\partial \Theta_1}{\partial B_{\mathrm{edu},1,k}} = \gamma_{1,\mathrm{inv}} \left(\frac{\Theta_1}{I_{1,k}}\right)^{1 - \varphi_1} \frac{\partial G_{\mathrm{ECE},1}^{\mathrm{eff}}(k)}{\partial B_{\mathrm{edu},1,k}}, \qquad \mathrm{retained~at~Gate~3~by}\ \left(1 - \delta_{\theta,\mathrm{fade}}\right)
$$

   * **Starved Baseline (`NZ_Dunedin1972`):** When baseline $`G_{\mathrm{ECE},1,0}`$ is low and a large birth share sits at $`i_c = 0`$ ($`I_{1,k} \to \bar{g}_{\mathrm{ECE}}`$ small) with moderate $`\tau_l = 0.220`$, $`(\Theta_1 / I_{1,k})^{1 - \varphi_1}`$ is large and net welfare $`d \mathrm{CE}_{\mathrm{LR}} / d B_{\mathrm{edu},1,k} > 0`$.
   * **Saturated Stage-1 Frontier (`FI_FBC1987`):** Because $`1 - \varphi_1 > 0`$, $`\partial \Theta_1 / \partial I_{1,k}`$ is strictly decreasing in $`I_{1,k}`$ ($`\partial^2 \Theta_1 / \partial I_{1,k}^2 < 0`$). When universal *Neuvola* and Nordic `ECEC` already situate $`I_{1,k}`$ near the concave frontier while unmentored Stage-2 fade-out ($`1 - \delta_{\theta,\mathrm{fade}}`$) and a high baseline labor tax wedge ($`\tau_l = 0.325 \Rightarrow \mathrm{MCF}(\tau_l)`$ high) remain binding, there exists a finite saturation threshold $`I_1^{\star}(\tau_l, \delta_{\theta,\mathrm{fade}})`$ above which standalone tax-financed Stage-1 spending reduces net welfare ($`d \mathrm{CE}_{\mathrm{LR}} / d B_{\mathrm{edu},1,k} < 0`$) unless coupled with Stage-2 mentoring (`C72`) and `Aspects 2 & 3` tax/land rebalancing (`C73`–`C76`).

---

##### Proof of `[2A-Prop-Factor2]`

**Parts 1 and 2 (Observational Non-Equivalence & Regional `Q_k` Deflation).**
Substituting $`G_{\mathrm{ECE},s}^{\mathrm{eff}}(k) = \varepsilon_{\mathrm{ped},s,k} (1 - \xi_{\mathrm{ovh},k}) w_{\mathrm{base}}^{-1} (Q_k / Q_{\mathrm{ref}})^{-\nu_Q} B_{\mathrm{edu},s,k}`$ into $`I_{s,k}`$ shows directly that the mapping $`B_{\mathrm{edu},s,k} \mapsto I_{s,k}`$ is non-injective over $`(\varepsilon_{\mathrm{ped},s,k}, \xi_{\mathrm{ovh},k}, Q_k)`$. Taking logs at fixed $`B_{\mathrm{edu},s,k} = \bar{B}_{\mathrm{edu},s}`$ gives $`\partial \ln G_{\mathrm{ECE},s}^{\mathrm{eff}}(k) / \partial \ln Q_k = -\nu_Q < 0`$. In Stage 2 (`Section 3.3`), because $`\varphi_2 = -0.95 < 0`$, differentiating $`\Theta_2`$ yields:

$$
\frac{\partial \Theta_2}{\partial G_{\mathrm{ECE},2}^{\mathrm{eff}}(k)} = \gamma_{2,\mathrm{inv}} \left(\frac{\Theta_2}{I_{2,k}}\right)^{1 - \varphi_2} = \gamma_{2,\mathrm{inv}} \left(\frac{\Theta_2}{i_c(Q_k) + G_{\mathrm{ECE},2}^{\mathrm{eff}}(k) + \bar{g}_{\mathrm{ECE}}}\right)^{1.95}
$$

In a primate city with uncooled $`Q_{\mathrm{Auckland}} = 3.10`$, a nominal schooling increment $`\Delta B_{\mathrm{edu},2,\mathrm{Akl}}`$ delivers only fraction $`(Q_{\mathrm{Akl}} / Q_{\mathrm{Rural}})^{-\nu_Q} < 1`$ of real `FTE` mentoring relative to `Rural`, attenuating $`\Delta \Theta_2`$ (`+1.38%` `Ebar_LR` in `Auckland` vs. `+2.04%` in `Rural` in `Table 5`), whereas uniform national *peruskoulu* conversion with moderated regional dispersion in `FI_FBC1987` yields near-uniform regional `Ebar_LR` (`+1.67%` to `+1.76%` across all four Finnish regions).

**Part 3 (Stage-1 Concavity and Tax-Financed Saturation Sign Flip).**
Differentiating $`\Theta_1`$ twice with respect to total Stage-1 investment $`I_{1,k}`$ for $`\varphi_1 \in (0, 1)`$:

$$
\frac{\partial \Theta_1}{\partial I_{1,k}} = \gamma_{1,\mathrm{inv}} \left(\frac{\Theta_1}{I_{1,k}}\right)^{1 - \varphi_1} > 0, \qquad \frac{\partial^2 \Theta_1}{\partial I_{1,k}^2} = -\left(1 - \varphi_1\right) \frac{\gamma_{1,\mathrm{inv}}}{I_{1,k}} \left(\frac{\Theta_1}{I_{1,k}}\right)^{1 - \varphi_1} \left(1 - \eta_{I,1,k}\right) < 0
$$

where $`\eta_{I,1,k} = \gamma_{1,\mathrm{inv}} (I_{1,k} / \Theta_1)^{\varphi_1} \in (0, 1)`$, confirming strict concavity and $`\lim_{I_{1,k} \to \infty} \partial \Theta_1 / \partial I_{1,k} = \gamma_{1,\mathrm{inv}}^{1/\varphi_1}`$ (or $`0`$ on marginal gain relative to self/parental anchors). Propagating $`d I_{1,k}`$ through Stage-2 fade-out ($`M_{\mathrm{mentor}} = 0`$) and adult discounted earnings PV $`\Pi_w`$ yields social marginal benefit per dollar of nominal `P0` spend:

$$
\mathrm{MB}_{1,k}\left(I_{1,k}\right) = \Pi_w \left(1 - \delta_{\theta,\mathrm{fade}}\right) \frac{\partial \Theta_2}{\partial \theta_{c,\mathrm{ret}}} \frac{\partial \Theta_1\left(I_{1,k}\right)}{\partial I_{1,k}} \frac{\partial G_{\mathrm{ECE},1}^{\mathrm{eff}}(k)}{\partial B_{\mathrm{edu},1,k}}
$$

which decreases strictly and continuously with baseline $`I_{1,k}`$, whereas the marginal welfare cost of labor-tax financing $`\mathrm{MCF}(\tau_l) = \frac{1}{1 - \tau_l - \tau_l \varepsilon_{\mathrm{ETI}} / (1 - \tau_l)}`$ increases strictly and convexly with $`\tau_l`$ [Ref 6]. Define $`I_1^{\star}(\tau_l, \delta_{\theta,\mathrm{fade}})`$ by $`\mathrm{MB}_{1,k}(I_1^{\star}) = \mathrm{MCF}(\tau_l)`$. For `NZ_Dunedin1972` ($`I_{1,0} < I_1^{\star}`$, $`\tau_l = 0.220`$), $`\mathrm{MB}_{1,k} > \mathrm{MCF}(\tau_l) \Rightarrow \Delta \mathrm{CE}_{\mathrm{LR}} > 0`$ (`+0.83%` to `+0.89%`). For `FI_FBC1987` ($`I_{1,0} > I_1^{\star}`$, $`\tau_l = 0.325`$), $`\mathrm{MB}_{1,k} < \mathrm{MCF}(\tau_l) \Rightarrow \Delta \mathrm{CE}_{\mathrm{LR}} < 0`$ (`-0.04%` to `-0.05%`), until Stage-2 mentoring (`M_mentor -> 1`) and `Grant E` / `tau_a` rebalancing lift $`\partial \Theta_2 / \partial \theta_{c,\mathrm{ret}}`$ and lower $`\tau_l`$ (`P0_Plus_GrantE` = `+3.61%` to `+4.81%` CE). $`\mathrm{Q.E.D.}`$

---

### 3.4 Paid vs. Unpaid Care, the Time-Energy Squeeze (Marilyn Waring), & Zero-State-Expansion Conditioning

Completing the household micro-foundation, Marilyn Waring's (1988 [Ref 47]) critique of national-accounts invisibility is formalized via a Becker–Gronau household time trichotomy [Ref 28], splitting the normalized period time endowment ($`T = 1`$) into **market labor ($`\ell_m`$)**, **unpaid household/*whānau* and community volunteer production ($`\ell_u = \ell_{u,\mathrm{home}} + \ell_{u,\mathrm{civic}}`$)**, and **pure leisure ($`1 - \ell_m - \ell_u`$)** [Ref 28, 30, 50]:

* Market non-energy goods and services ($`c_m`$, notably `Sector 3` private non-tradables priced at $`p_t^N`$) combine with unpaid home production ($`c_u = A_u \ell_{u,\mathrm{home}}^{\theta_u}`$) via a high-substitutability CES aggregator ($`\sigma_c > 1`$), while unpaid family and community hours feed directly into child skill transitions (`HumanCapital_Lifecycle_aprimeFn.m`), regional `K_whanau`, and `Sector 4A` polycentric co-production $`L_{u,\mathrm{civic},k}`$ [Ref 11, 29, 30, 47].
* When `Rural` and low-income urban families face high incompressible fossil/electricity bills $`\bar{e}(k)`$ and elevated rents $`r_{h,k}`$, adults must work extra survival market hours $`\ell_m`$, crowding out $`\ell_u`$ and triggering Stage-2 dynamic-complementarity losses ($`\varphi_2 = -0.95`$) ([Document 2T](Document%202T.md) [Ref 11, 23, 46]). Household electrification [Ref 46] and `Sector 4A` universal ECE relieve budget poverty and time poverty simultaneously.

#### Table 3.1: Zero-State-Expansion Conditioning Matrix Across VFI Toolkit Modules

Maintaining strict separation between the **inner backward-induction household state space** ($`N_a \times N_z`$) and **outer general-equilibrium clearing**, all four open-economy, exergy, dual-fuel, and Waring-care blocks incur **zero additional endogenous household state variables**:

| Architectural Block | Target Code / Solver Location | Mathematical Formulation & Calibration Hook | Grid / Compute Impact |
| :--- | :--- | :--- | :--- |
| **Block A: 2-Node HVDC Spatial Exergy & Datacenter Wedge (Keen + Labrousse Firm Side)** | Outer GE Firm & Grid Block (`Compute_5Sector_Exergy_Equilibrium.m` + `Solve_IGW_Transition_Path.m`) | Partition physical capital into regional productive ($`K_{Y,k,t}`$), public network ($`K_{G,k,t}`$), and 2-node (`North`/`South`) renewable grid/firming capacity ($`K_{N,n,t}`$). Clear Cook Strait HVDC flow $`T_{\mathrm{S}\to\mathrm{N},t}`$ (`mu_HVDC`), exogenous `SS0` datacenter load $`D_{\mathrm{DC},n,t}`$, conditionality $`\phi_{\mathrm{DC},n}`$, near-Leontief $`\sigma_{KL,X} \in \lbrack 0.05, 0.10 \rbrack`$ [Ref 9, 10, 23], dry-year peaking $`F_{N,n,t}`$, and gentailer markup $`M_{\mathrm{olig}}`$ [Ref 39]. | **1.0x** VFI states & `d`-grid; fast 2-node outer HVDC price solve ($`p_{N,N,t}, p_{N,S,t}, \mu_{\mathrm{HVDC},t}`$). |
| **Block B: 5-Sector SOE, Civic/Defence Clearing & Debt-Elastic $`r_t`$** | Outer GE Sectoral, Labor & BoP Clearing (`Compute_5Sector_Exergy_Equilibrium.m` + opt-in [`NDC Compliance`](src/ledgers/Compute_NDC_Compliance_Ledger.m) [`Enable_NDC = true`]) | Clear **Sec 1** (Primary + `NDC` wedge [Ref 40]), **Sec 2** (Knowledge $`z_h`$ + Arrow spillover [Ref 10]), **Sec 3** (Private Non-Tradables $`p_t^N`$), **Sec 4A/4B** (Polycentric Civic Co-Production $`Y_{G,k}^{\mathrm{dev}} - Y_{G,k}^{\mathrm{rem}}`$ + Waters/Roads $`K_{G,k}`$ [Ref 29, 30, 36]), and **Sec 5** (Defence $`H_{D,k}, M_{D,t}^{\ast}`$ [Ref 59]) against BoP $`\mathrm{Exports}_t - p_F^{\ast} F_t - M_{D,t}^{\ast} = \Delta \mathrm{NFA}_t - r_t \mathrm{NFA}_{t-1}`$ [Ref 10, 23]. | **1.0x** VFI states; fast outer equilibrium solve. |
| **Block C: Analytical Dual-Fuel Household Demand** | Intra-period expenditure block inside `ReturnFn_SpatialHH.m` | Replace scalar regional subsistence with dual-fuel Stone-Geary incompressible exergy $`\bar{e}(k)`$ (lowered by `Sec 4B` PT/water & household electrification [Ref 46]) and CES utility over $`(e_N N_h, e_F F_h)`$ [Ref 9, 23], solved analytically in closed form and calibrated to Stats NZ HES [Ref 50]. | **1.0x** VFI states; **1.0x** `d`-grid (~1.1x arithmetic ops in `ReturnFn`). |
| **Block D: Waring Paid vs. Unpaid Care & Volunteer Co-Production** | Intra-period FOC in `ReturnFn_SpatialHH.m` + [`Three Tier National Accounts`](src/ledgers/Compute_ThreeTier_NationalAccounts_Ledger.m) | Split household time into $`(\ell_m, \ell_u, 1 - \ell_m - \ell_u)`$ [Ref 28, 47], feeding aggregate regional $`L_{u,k,t}`$ into `K_whanau` and `Sec 4A` volunteer co-production (`79,000 FTEs`), calibrated to Stats NZ TUS & JBWere 2026 [Ref 30, 50]. | **1.0x** VFI states; full 60-yr suite solves in **~1.3–4.5 mins**. |
| **Block E: Iso-Bellman Local Council Rates (`UAGC`) & `Sector 4B` Dividend Overlay** | `Apply_Empirical_Data.m` + [`Local Rates & Infra`](src/ledgers/Compute_Local_Rates_And_Infra_Dividend_Ledger.m) + `Compute_5Sector_Exergy_Equilibrium.m` | Decompose `SS0` $`\tau_a`$ and $`\bar{e}_k`$ into Crown vs. Local Council ad-valorem rates (`tau_rates_prop_reg`) and regressive fixed `UAGC`/water charges (`ebar_UAGC_reg`) with `1e-12` `SS0` Bellman invariance; track 64-yr (`2023–2086`) `Sector 4B` preventive vs. `2.75x` reactive break-fix OPEX, backlog decay (`60% -> 15.6%` NZ), and `+/yr/HH` Rates Dividend across `5reg` and `4reg` (`Aggregate_Rural_Regions.m` parity `< 1e-10`). | **1.0x** VFI states; `0.000e+00` `SS0` cache drift. |

---

## 4. 100% GPU-Vectorized Intergenerational & 5 × 6 (IIA 4 × 5 Rollup) Spatial Migration Operators (`Build_IntergenTransitionMatrix.m`)

To eliminate CPU nested loops, `Build_IntergenTransitionMatrix.m` executes all three intergenerational operators via 4D/5D GPU tensor broadcasting and `accumarray` projection, mapping the stationary distribution $`\mu_k\left(a, h, z, j\right)`$ and policy arrays `Policy` into the newborn adult distribution `jequaloneDist` ($`\mu_{1,k}\left(a_1, h_1, z_1\right)`$).

### 4.1 Stage 1 Operator (`Q_h`): Two-Stage Childhood Skill & Montessori / Tuakana–Teina Gate

For fertile parental cohorts in Stage 1 ($`\mathcal{J}_{c,1}`$) and Stage 2 ($`\mathcal{J}_{c,2}`$), expected log pre-labor-market skill $`\ln(\hat{h}_{\mathrm{child}})`$ integrates Stage-1 private and public investment $`(i_{c,1}, G_{\mathrm{ECE},1})`$, housing crowding penalties, and the **Gate 3 (`J = 5`, Ages 12–14) Montessori / *Tuakana–Teina* & Graeme Dingle Foundation Mentoring Operator**:

$$
\ln(\hat{h}_{\mathrm{child}}) = \rho_{hc} \ln(h_p) + \gamma_{ic} \ln\left(1 + i_{c,\mathrm{eff}} + G_{\mathrm{ECE,eff}}\right) - \psi_{\mathrm{crowd}} \ln(Q_k) \mathbb{I}_{\mathrm{hard}} + \Delta_{\mathrm{Adol}}(z_p, M_{\mathrm{Tuakana}}) + \eta_h
$$

where the Adolescent Gate (`J = 5`) transition term $`\Delta_{\mathrm{Adol}}(z_p, M_{\mathrm{Tuakana}})`$ captures both family unemployment vulnerability (`iz == 1`) and the reciprocal *Tuakana–Teina* / *Ako* / Montessori *Erdkinder* mentoring dividend:

$$
\Delta_{\mathrm{Adol}}\left(z_p, M_{\mathrm{Tuakana}}\right) = \begin{cases}
-0.22 & \mathrm{if}\ z_p = z_1\ \mathrm{and~unbuffered}\ \left(M_{\mathrm{Tuakana}} = 0\right) \\
0.00 & \mathrm{if~standard~schooling}\ \left(z_p > z_1, M_{\mathrm{Tuakana}} = 0\right) \\
+0.05\ \left(\mathrm{SS0}\right),\ +0.11\ \left(\mathrm{SS1}\right),\ +0.14\ \left(\mathrm{SS2}\right) & \mathrm{if~mentored}\ \left(M_{\mathrm{Tuakana}} = 1\right)
\end{cases}
$$

### 4.2 Stage 2 Operator (`Q_a`): The NZD 1.6T Property Estate Wave & Youth Capital Grant *E*
Dying retirees ($`j \ge J_r`$, weighted by mortality $`1 - s_j`$) in region *k* leave net-of-tax estates $`\left(1 - \tau_b\right) a^{\prime *}\left(a, h, z, j; k\right)`$. Adding the universal age-20 Youth Capital Grant *E* (`YouthGrant`) induces the initial young-adult asset distribution $`P_{a,k}\left(a_1\right)`$ over `a_grid`.

### 4.3 Stage 3 Operator (`Pi_mig`): The 5 × 6 (and IIA-Equivalent 4 × 5) Domestic & International (`Abroad`) Gumbel Youth Sorting Matrix
Upon launching at `j = 1` (age 20) in origin region $`k \in \lbrace 1, \dots, N_{\mathrm{reg}} \rbrace`$ ($`N_{\mathrm{reg}} = 5`$ in 5-region mode with `Rural_North` and `Rural_South`; $`N_{\mathrm{reg}} = 4`$ in rolled-up mode) with state $`(a_1, h_1, z_1)`$, young adults evaluate all $`N_{\mathrm{reg}}`$ domestic regions $`m \in \lbrace 1, \dots, N_{\mathrm{reg}} \rbrace`$ (incurring moving/entry cost $`\kappa_{k \to m}`$ and origin-destination amenity shifter $`\nu_{k \to m}`$) against the **$`(N_{\mathrm{reg}} + 1)`$-th outside option: emigrating to `Abroad` (Australia/OECD)** with continuation value $`V_{\mathrm{Abroad},t}\left(a_1, h_1, z_1, 1\right)`$ and Gumbel scale parameter $`\varrho_{\mathrm{mig}} > 0`$:

$$
P_t\left(k \to m \middle\vert a_1, h_1, z_1\right) = \frac{\exp\left(\left\lbrack V_{m,t}\left(\max\left(a_{\min}, a_1 - \kappa_{k \to m}\right), h_1, z_1, 1\right) + \nu_{k \to m} \right\rbrack / \varrho_{\mathrm{mig}}\right)}{\exp\left(V_{\mathrm{Abroad},t}\left(a_1, h_1, z_1, 1\right) / \varrho_{\mathrm{mig}}\right) + \sum_{r=1}^{N_{\mathrm{reg}}} \exp\left(\left\lbrack V_{r,t}\left(\max\left(a_{\min}, a_1 - \kappa_{k \to r}\right), h_1, z_1, 1\right) + \nu_{k \to r} \right\rbrack / \varrho_{\mathrm{mig}}\right)}
$$

$$
P_{\mathrm{emig},t}\left(k \to \mathrm{Abroad} \middle\vert a_1, h_1, z_1\right) = 1 - \sum_{m=1}^{N_{\mathrm{reg}}} P_t\left(k \to m \middle\vert a_1, h_1, z_1\right)
$$

**Exact Gumbel IIA Split Compensation (`migration_utility_5x6.csv`):** When `Rural` splits into sub-regions `Rural_North` and `Rural_South` with base population shares $`\omega_N + \omega_S = 1`$ ($`0.60`$ and $`0.40`$ in NZ), offsetting sub-regional destination utilities by $`\varrho_{\mathrm{mig}} \ln(\omega_r)`$ guarantees by the multinomial-logit Independence of Irrelevant Alternatives (`IIA`) property that $`P_t(k \to \mathrm{Rural\_North}) + P_t(k \to \mathrm{Rural\_South}) = P_t^{4\mathrm{reg}}(k \to \mathrm{Rural})`$ to IEEE-754 machine precision (`< 1e-13`, verified across all four NZ and Finnish profiles in `tests/test_ns3_5region_ge_parity.m`).

**Calibration of the Gumbel Scale Parameter ($`\rho_G = 0.10`$ in Labrousse & Perdereau, 2025, Table 8 → $`\varrho_{\mathrm{mig}} = 0.180`$ in `Calibrate_Profile_Moments.m`):** In Table 8 (p. 51 of ECB Working Paper No. 3104) of Labrousse and Perdereau (2025), their baseline Gumbel shock variance/scale parameter is calibrated to $`\rho_G = 0.10`$ to match France's 5-year inter-regional stay rate of 85% (3% annual mobility). In our New Zealand model (`Calibrate_Profile_Moments.m`), $`\varrho_{\mathrm{mig}} = 0.180`$ is higher than France's 0.10 because under the 1973 Trans-Tasman Travel Arrangement (TTTA), New Zealand citizens have visa-free labor-market access to Australia and exhibit the highest cross-border skilled mobility rate in the OECD. Calibrating $`\varrho_{\mathrm{mig}}`$ in SMM (Table 6.1, Row 13) to match New Zealand's observed 10.93% national (and 19.29%–23.41% Auckland/Large-city) age 20–35 trans-Tasman/OECD departure rate uniquely pins down $`\varrho_{\mathrm{mig}} = 0.180`$.

### 4.4 Convex Transition Operator Mixing for Phased *Te Kāhui Waka* Rollouts (Waiters vs. Active Participants)

When the Phase 1 (`SS1`) reform suite is deployed across 13 annual regional waves (`Document 1D, Section 3` and `Document 2D, Section 7.6`) rather than as an instantaneous Day-1 step shock, at any transition period *t* inside the rollout window a fraction $`s_{k,m}(t) \in \lbrace 0, 1/3, 2/3, 1 \rbrace`$ of eligible households in region *k* are **Active Participants** receiving effective delivered policy intensity $`G_{k,m}^{\mathrm{eff}}(t)`$, while the remaining $`1 - s_{k,m}(t)`$ are **Waiters** facing the baseline status-quo intensity $`G_{m,0}`$.

* **1. Avoiding Jensen's Inequality Aggregation Bias on Concave CES & LVR Sub-Manifolds:** A naive representative-input approximation replaces the phased wave with the population-weighted mean parameter $`\bar{G}_{k,m}(t) = (1 - s_{k,m}(t))G_{m,0} + s_{k,m}(t)G_{k,m}^{\mathrm{eff}}(t)`$ inside the skill production operator (**Section 3.3**) and the age-20 bequest/grant operator (**Section 4.2**). However, because the Stage-2 Cunha–Heckman CES technology exhibits strong dynamic complementarity ($`\varphi_2 = -0.95 < 0`$, $`\sigma_2 = 0.513 < 1`$) and the Kiyotaki et al. (2024) 20% LVR deposit rule ($`a_1 + E \ge 0.20 Q_k`$) is a non-linear threshold, evaluating the transition laws at the blended parameter $`\bar{G}_{k,m}(t)`$ violates Jensen's Inequality:

$$
f_{\mathrm{CES}}\left(\theta_c, i_c, \left(1 - s_{k,m}\right) G_{m,0} + s_{k,m} G_{k,m}^{\mathrm{eff}}\right) > \left(1 - s_{k,m}\right) f_{\mathrm{CES}}\left(\theta_c, i_c, G_{m,0}\right) + s_{k,m} f_{\mathrm{CES}}\left(\theta_c, i_c, G_{k,m}^{\mathrm{eff}}\right)
$$

  Giving 100% of adolescents one-third of a *Tuakana–Teina* mentor or 100% of 20-year-olds one-third of a Youth Capital Grant *E* fails to clear either the harmonic-mean skill bottleneck or the 20% metropolitan deposit cliff; whereas giving one-third of the cohort full wraparound mentoring and the full grant lifts that one-third cleanly across the threshold while leaving the waiting two-thirds on the baseline trajectory until their wave arrives.

* **2. Dimension-Free Isomorphism via Convex Operator Mixing (`Build_IntergenTransitionMatrix.m`):** Adding an explicit binary state variable $`\omega \in \lbrace 0\ (\mathrm{Waiter}), 1\ (\mathrm{Active}) \rbrace`$ to the household state vector $`(a, h, \theta_c, z, \omega, j)`$ would double the size of all value, policy, and stationary distribution tensors (`61 x 7 x 9 x 7 x 2 x J`). Instead, by linearity of the Perron–Frobenius push-forward operator, `Build_IntergenTransitionMatrix.m` evaluates the pure **Active Participant transition kernel** $`\mathbf{T}_k^{\mathrm{Active}}(G_{k,m}^{\mathrm{eff}}(t))`$ (`pdf_5D_act` and `Prob_a_act`) and the pure **Waiter transition kernel** $`\mathbf{T}_k^{\mathrm{Waiter}}(G_{m,0})`$ (`pdf_5D_wait` and `Prob_a_wait`) separately on the GPU and mixes their resulting probability measures:

$$
\mathbf{T}_{k,t}^{\mathrm{Mix}} = \left(1 - s_{k,m}(t)\right) \mathbf{T}_{k}^{\mathrm{Waiter}}\left(G_{m,0}\right) + s_{k,m}(t) \mathbf{T}_{k}^{\mathrm{Active}}\left(G_{k,m}^{\mathrm{eff}}(t)\right)
$$

  This convex combination of pure operators reproduces the exact cross-sectional marginal distribution of the augmented state space $`(a, h, \theta_c, z, \omega)`$ on the existing grid (`n_a = [61, 7, 9]`, `n_z = 7`) at **zero additional GPU memory or Bellman iteration cost**.

* **3. Intertemporal Wave Convolution into Phase 2 (`SS2` Generational Echo):** Because each regional echelon $`w \in \lbrace 1, \dots, 13 \rbrace`$ enters treatment at calendar year $`t = w`$ with incremental national share $`\Delta s_m(w) = s_m(w) - s_m(w - 1)`$, the second-generation dynastic skill and enterprise-sorting harvest (`Jump 2` in `Run_Welfare_Decomposition.m` and `Traj_11` in `Plot_Counterfactuals_And_MirrorInvestments.m`) is governed not by a single step-function exponential at $`t = 25`$, but by the discrete convolution of the `SS1` wave increments $`\Delta s_m(w)`$ with the cohort maturation kernel $`K_{\mathrm{mat}}(t - w - T_{\mathrm{gen},m})`$. This preserves exact phase continuity between the `SS1` rollout (`Years 1–13`) and the `SS2` dynastic harvest (`Years 21.5–35`).


### 4.5 Opt-In Tier-1 N-Seam Lifecycle Internal Migration & Forced vs. Opportunity Telemetry

To capture mid-lifecycle inter-regional sorting without adding a permanent migration-history state variable to the canonical 5D household tensor, an opt-in Tier-1 N-seam architecture (`Enable_Lifecycle_Internal_Migration = false` by default, guaranteeing `0-ULP` baseline invariance) inserts discrete Gumbel relocation seams across `Solve_VFI_PhaseSplit.m`, `Precompute_HH_StationaryCache.m`, `PushForward_HH_Dist.m`, and `Build_IntergenTransitionMatrix.m`.

* **1. Dynamic $`\Delta t`$-Invariant Seam Resolution (`Resolve_Migration_Seam_Indices.m`):** Maps declarative YAML seam parameters (`Lifecycle_Migration` in `profile.yaml`) onto exact cohort indices $`j_s`$ across both $`\Delta t = 3`$ and $`\Delta t = 5`$ grids (`PreParenting` at $`j_{s1,\mathrm{start}}`$, `Midlife` at default $`j_{s2,\mathrm{end}} + 1`$ or sensitivity-swept Phase-2 ages, optional `EmptyNest`, and dynamic `Retirement` tracking $`J_r`$ across pension-age reforms) while preserving `ReusePostParenting` cache boundaries.
* **2. Housing-Liquidation Seam Bellman Operator (`Apply_PhaseSeam_Migration_VFI.m`):** At each active internal seam $`s`$ entering age $`j_s`$, a household in origin region $`r`$ with state $`(a, h, \theta_c, z)`$ either stays in $`r`$ or liquidates regional housing $`Q_r h`$ net of transaction rate $`\tau_{\mathrm{tx}}`$ and pecuniary moving cost $`\kappa_{r \to r^{\prime}}^{(s)}`$, selects discrete destination housing $`h^{\prime}`$ at $`Q_{r^{\prime}}`$ subject to borrowing/liquidity feasibility, and interpolates liquid assets $`a_{\mathrm{conv}}`$ on the destination continuation surface while holding child skill $`\theta_c`$ and productivity rank $`i_z`$ fixed:

$$
a_{\mathrm{conv}}\left(a, h, h^{\prime}; r \to r^{\prime}, s\right) = a + \left(1 - \tau_{\mathrm{tx}}\right) Q_r h - Q_{r^{\prime}} h^{\prime} - \kappa_{r \to r^{\prime}}^{(s)}
$$

$$
V_r^{\mathrm{mig}}(x, j_s) = \varrho_s \ln \left( \exp\!\left(\frac{V_r^{\mathrm{stay}}(x, j_s)}{\varrho_s}\right) + \sum_{r^{\prime} \neq r} \exp\!\left(\frac{\max_{h^{\prime} \in \mathcal{F}} V_{r^{\prime}}\left(a_{\mathrm{conv}}, h^{\prime}, \theta_c, z, j_s\right) - \psi_{r \to r^{\prime}}^{(s)}}{\varrho_s}\right) \right)
$$

  In the zero-mobility limit ($`\kappa^{(s)}, \psi^{(s)} \to +\infty`$ for $`r^{\prime} \neq r`$), the inclusive-value surface collapses cleanly to the disabled baseline value function (`< 1e-13`) and identical discrete policies.
* **3. Sparse Age-Outer Forward Mixing & Unit-Mass PType Factorization (`Precompute_HH_StationaryCache.m` & `PushForward_HH_Dist.m`):** Sparse cross-region transition blocks $`\lbrace \mathbf{M}_{r \to r^{\prime}}^{(s)} \rbrace`$ are pre-assembled once per VFI solve so forward distribution propagation steps age $`j = 1, \dots, J - 1`$ as the outer loop and conserves national cohort mass across all regions to `< 1e-13` at every age. Tracking unconditional joint mass $`M_r(x, j) = m_j \tilde{\mu}_{r,j}(x)`$ with endogenous regional household shares $`W_r^{\mathrm{HH}} = \sum_{x,j} M_r(x, j)`$ stores unit-normalized `StationaryDist.(HH_r)` $`= M_r / W_r^{\mathrm{HH}}`$ paired with `ptweights(1:N_reg)` $`= w_{\mathrm{HH,tot}} W^{\mathrm{HH}}`$, preserving exact VFI Toolkit PType aggregation (`Resolve_Effective_HH_Pop_Shares.m`), propagating post-`Launch` regional shares from `Build_IntergenTransitionMatrix.m`, and feeding post-migration Stage-1 and Stage-2 `Pupil_Cohort_Mass_Vec` directly into `Eval_Educator_Workforce_Operator.m`.
* **4. Read-Only Forced (`Push`) vs. Opportunity (`Pull`) Telemetry (`Compute_Migration_Disruption_Ledger.m`):** Evaluates gross and net inter-regional flow matrices $`M_{r \to r^{\prime}}^{(s)}`$, pecuniary transaction/moving frictions (`% GDP` and `BCurr/yr`), non-pecuniary disruption (`% CE`), and option-value lifts across all active seams with zero mutation of solved states. Using matched-age stay continuation values $`\Delta V_r^{\mathrm{stay}}(x, j_{\mathrm{ref}})`$ (preventing horizon distortion when pension-age sweeps shift $`J_r`$), every incremental mover is partitioned additively into **Forced (`Push`, $`\Delta V_r^{\mathrm{stay}} < 0`$)** versus **Opportunity (`Pull`, $`\Delta V_r^{\mathrm{stay}} \ge 0`$)** with `< 1e-14` balance closure.
* **5. Opt-In Pattern C Gender `PType`, Tier-2 Newcomer *Whānau* Ramp, `OE` Return Flows, & Per-Sex `Push`/`Pull` Slices (`Enable_Gender_PType`, `Enable_Newcomer_Whanau_Ramp`, `Enable_OE_Return_Migration`):** When `Enable_Gender_PType = true` (default `false` for `0-ULP` baseline identity), household permanent types expand from `N_reg` (`HH_<Reg>`) to `2 * N_reg` (`HH_<Reg>_F`, `HH_<Reg>_M`—or `4 * N_reg` when composed with Tier-2 `Anchored`/`Newcomer` social-capital states) without altering compiled 5D Bellman kernel signatures. `Solve_VFI_PhaseSplit.m` executes a **Two-Stage Predictor-Corrector** schedule: Stage 1 (`vfoptions.GenderCollapsePhases = [1, 2]`) solves Phases 4 and 3 per sex, pools continuation values across `(F, M)` at `j_s2_end + 1` to solve the 5D Phase-2/Phase-1 bottleneck once per region during initial price discovery, and Stage 2 (`vfoptions.GenderCollapsePhases = []`) runs exact uncollapsed per-sex Bellman recursion, seam relocation (`Apply_PhaseSeam_Migration_VFI.m`), sparse forward mixing (`PushForward_HH_Dist.m`), overseas-experience (`OE`) `Abroad` return hazards, and Issue #73 Gender Baumol educator outside-option wage coupling (`Eval_Educator_Workforce_Operator.m`). Downstream, `Compute_Migration_Disruption_Ledger.m` attaches read-only `ByGender.Female` and `ByGender.Male` seam slices (`Push`, `Pull`, `Gross_Mover_Share`, `Disruption_Cost_Pop_CE_Pct`, `Option_Value_Lift_Pop_CE_Pct`, `Whanau_Buffer_Penalty_Cohort_CE_Pct`, and `OE_Return_Pop_Flow`) satisfying per-sex `Push + Pull == Incremental Movers` to `< 1e-14`.

### 4.6 Read-Only Backward Linear Adjoint (Feynman–Kac) Kinematic & Wellbeing Telemetry

Because `Precompute_HH_StationaryCache.m` and `Build_IntergenTransitionMatrix.m` already assemble the sparse within-phase Tan transition operators $`\mathbf{\Gamma}_{r,j}^{\top}`$, cross-region seam operators $`\lbrace \mathbf{M}_{r \to r^{\prime}}^{(s)} \rbrace`$, and the Age-20 `Launch` Jacobian $`\mathcal{J}_{\mathrm{dynastic}}`$, `IGWelfare` supports a **strictly read-only downstream backward linear adjoint** (zero mutation of solved states and **zero extra Bellman solves**) that attributes today's cross-sectional GDP and lifetime wellbeing back to the cohort potentials that formed them.

* **1. Kinetic SNA Output Integral (Mass $`\times`$ Velocity):** In the solved cross-section, annual SNA output $`Y(t)`$ aggregates working-age headcount (**active mass** $`M_{\mathrm{work}, r, j} = W_r m_j`$) times regional firm TFP and effective labor supply (**velocity** $`Z_r(\Gamma_{f,r}) h z \ell`$):

$$
Y(t) = \sum_{r=1}^{N_{\mathrm{reg}}} W_r(t) \sum_{j=1}^{J_r - 1} m_j \int \underbrace{Z_r\!\left(\Gamma_{f,r}(t)\right)}_{\mathrm{Firm~TFP~Field}} \cdot \underbrace{h \, z \, \ell(x, r, j)}_{\mathrm{Effective~Labor~Velocity}} \, d\mu_{r,j}(x, t)
$$

  Changes in regional kinetic momentum $`p_r = M_{\mathrm{work}, r} \bar{v}_r`$ separate **propulsion forces** (Ben-Porath training $`I_h`$, freshly launched Age-20 skill $`h_1 = \psi(\theta_{c,\mathrm{launch}})`$, onshore OE returners, and Guvenen $`z_l \to z_h`$ capital deepening) from **drag forces** (skill depreciation $`\delta_{hc}`$ amplified by `BODE³` morbidity, subsistence shelter/energy overhead $`Q_r, \bar{e}_r`$, and `Push`-driven seam liquidity cliffs).
* **2. Backward Feynman–Kac Shadow-GDP & Shadow-Wellbeing Adjoint:** Prior to Age-20 `Launch`, childhood skill $`\theta_c`$ produces zero instantaneous kinetic output ($`y_{\mathrm{kinetic},r} = 0`$ on child states) while accumulating **stored potential energy**. Stepping backward from $`j = J`$ to $`j = 1`$ via pure sparse transpose matrix-vector products evaluates the shadow-GDP surface $`Y_r^{\mathrm{shadow}}(x, j)`$:

$$
Y_r^{\mathrm{shadow}}(x, j) = y_{\mathrm{kinetic}, r}(x, j) + \beta_{\mathrm{disc}} s_j \sum_{r^{\prime}} \mathbb{E}\!\left\lbrack Y_{r^{\prime}}^{\mathrm{shadow}}(x^{\prime}, j+1) \,\middle\vert\, x, r, j \right\rbrack + \mathbf{1}_{\lbrace j = j_{\mathrm{launch}} \rbrace} \, \mathcal{J}_{\mathrm{dynastic}}\!\left(\theta_c \to h_1, \, 1 - \pi_{r \to \mathrm{Abroad}}\right)
$$

  At $`\beta_{\mathrm{disc}} = 1`$, exact linear duality requires $`\langle \mu_1, Y^{\mathrm{shadow}}(\cdot, 1) \rangle = \sum_{r,j} \langle M_{r,j}, y_{\mathrm{kinetic},r,j} \rangle`$ to machine precision (`< 1e-13`). Replacing $`y_{\mathrm{kinetic},r}(x, j)`$ on the identical backward operator with household flow utility plus native-unit four-ring (`Time`, `Nature`, `BODE³`) felicity flows yields the companion **Shadow-Wellbeing** surface $`W_r^{\mathrm{shadow}}(x, j)`$, isolating **GDP Mirages** where near-term kinetic output rises while dynastic `% CE` and *whānau* capacity erode.
* **3. Policy Turbo Lag ($`\tau_{\mathrm{lag}}`$) & Turbo Power ($`G_{\mathrm{boost}}`$):** Along any transition path perturbation $`\mathbf{u}`$, **Turbo Lag** measures the elapsed years until net kinetic output turns persistently positive ($`\tau_{\mathrm{lag}}(\mathbf{u}) = \inf \lbrace t \ge 0 : \Delta Y(t; \mathbf{u}) > 0 \rbrace`$, typically `1–3 yr` for housing/OE/exergy levers vs. `15–20 yr` for early-years/educator coils), while **Turbo Power** measures discounted cumulative kinetic output per unit of discounted public outlay ($`G_{\mathrm{boost}}(\mathbf{u}) = \Delta \mathrm{PV}_{2\%}(Y) / \Delta \mathrm{PV}_{2\%}(\mathrm{Outlay})`$).

---

### Navigation to Part A, Part C, & Companion Volumes
* **Back to [Document 2A (Sections 0–2)](Document%202A.md):** *Part A — Multi-Modal Economic Tomography, Spatial Taxonomy, Infinite-Horizon Guvenen Firms, 5-Sector & 2-Node HVDC Exergy SOE, & Dynamic Surplus Portfolio GE (`Table 36`).*
* **Continue to [Document 2C (Sections 5–6)](Document%202C.md):** *Part C — Post-Hoc Lifecycle Operators, 6-Gate Fiscal Sankey, Fertility Bargaining, 10-Tier Wealth Incidence, & Two-Stage SMM Calibration.*
* **Continue to [Document 2D (Section 7)](Document%202D.md):** *Part D — Multiphase Transition Path, Actuarial Continuation Valuation, 11-Layer Supermodular Attribution, & Referee Defense Ledgers (`Tables 27–36`).*
* **Front Door & Master Index:** [Document 2](Document%202.md) | **Frontier Volumes (`[E3–E4]`):** [Document 2T (`Sections T1–T8`)](Document%202T.md) · [Document 2R (`§1–7`)](Document%202R.md) · [Document 2W (`§1–7`)](Document%202W.md) | **Practice & Constitutional Synthesis:** [Document 4](Document%204.md) · [Document 5](Document%205.md)
