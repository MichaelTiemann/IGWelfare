# Document 2A: Intergenerational Welfare Technical Specification — Part A: Methodological Architecture, Spatial Taxonomy, Firms, & Exergy SOE
*A GPU-Accelerated Mixed Finite/Infinite-Horizon 5-Region + Abroad Spatial Overlapping Generations & 2-Node HVDC Exergy Framework (With Exact 4-Region `Rural` Rollup Parity; Sections 0–2)*

**Author:** Michael Tiemann ([mdtiemann@gmail.com](mailto:mdtiemann@gmail.com))  
**Date:** December 2026 | **Code & Replication Repository:** [github.com/MichaelTiemann/IGWelfare](https://github.com/MichaelTiemann/IGWelfare)  
*Companion to [Document 2](Document%202.md) (MONIAC to Tomography & Master Index), [Document 2A](Document%202A.md) (`§0–2`: Architecture, Firms & Exergy SOE), [Document 2B](Document%202B.md) (`§3–4`: 5D Household & Intergen/Migration), [Document 2C](Document%202C.md) (`§5–6`: Fiscal Ledgers & SMM Calibration), [Document 2D](Document%202D.md) (`§7`: Transition Dynamics & Referee Ledgers), [Document 2E](Document%202E.md) (`§8–9`: Policy Algebra, Clearinghouse & 7D Audit), [Document 2F](Document%202F.md) (`§10A`: 8D Fertility DAG), [Document 2G](Document%202G.md) (`§10B–12`: Contributions, Synthesis, Manifest & References), [Document 2T](Document%202T.md) (`T1–T8` Tutorial), [Document 2R](Document%202R.md) (`§1–7`: Resilience & Shocks), [Document 2W](Document%202W.md) (`§1–7`: Wellbeing Tomography), [Document 1A](Document%201A.md)–[Document 1I](Document%201I.md), [Document 3](Document%203.md), [Document 4](Document%204.md), and [Document 5](Document%205.md)*

*Disclaimer:* No people nor organizations mentioned herein have endorsed this work unless stated otherwise. This is the work of the author, and all errors and omissions are his alone.

---

## 0. Methodological Architecture: Multi-Modal Economic Tomography, Telemetry, & Epistemic Boundaries

Standard public-finance models—static cost-benefit scorecards (`CBAx`) and representative-cohort debt projections (`LTFM`)—are calibrated for marginal policy adjustments near a benign steady state. Under structural transitions characterized by corner-clustered household hardship, binding unpaid-care ceilings, deferred physical infrastructure, and multi-decade payback lags, single-plane financial projections lose validity. `IGWelfare` extends the valid operating envelope of quantitative public-finance simulation through **Multi-Modal Economic Tomography** paired with **Economic Telemetry**: *economic tomography lets everyone see the same engine; economic telemetry lets everyone fly it inside its operating envelope.*

### 0.1 The 3+1 Economic Tomography Architecture

Rather than projecting heterogeneous household, physical, and institutional dynamics onto a single scalar dollar index via imputed shadow prices, `IGWelfare` reconstructs macroeconomic policy impact from four coupled structural layers:

1. **Evolving Distributional State:** Household trajectories are tracked as full probability distributions $`\mu_{k,t}`$ over compact per-region state manifolds (`26,901` states per age-region slice in the canonical 5D core, audited against `7D` `[Tenure, Health]` and `8D` `[Tenure, Health, Fertility]` DAG expansions) coupled to infinite-horizon collateral-constrained firms (`Gamma_k`). Downstream resilience and hysteresis checks preserve that `1.0x` `[61, 7, 9, 7]` grid via transition reweighting (`Tables 41, 43C, 43D`), expanding exogenous `n_z` by `2.0x` inside a clone-isolated exception harness only when irreversible parcel red-zoning (`Enable_Insurance_Retreat_Overlay = true`) requires an absorbing binary Markov factor $`z_{\mathrm{haz}} \in \lbrace 0, 1 \rbrace`$.
2. **Multi-Modal Native-Unit Measurement Planes:** Just as multi-messenger astrophysics co-registers incommensurable physical carriers (electromagnetic waves and gravitational waves) onto a single event without collapsing one into the other's units, policy incidence is recorded simultaneously across four native-unit modalities—**Asset** (`NZD`), **Activity-Time** (`168.0 hr/wk` paid, unpaid care, and civic allocation), **Nature** (`PJ` exergy and `UN SEEA-EA` physical condition floors), and **Innovation** (`kFTE` research bench capacity)—coupled via normalized multiplicative gates ($`M_{X \to Y}(\mathbf{0}) \equiv 1`$) and bordered in downstream shock and wellbeing tomography ([Document 2R](Document%202R.md), [Document 2W](Document%202W.md)) by five absorptive resilience slack stocks (`S1`–`S5`, forming the `1 + 3 + 1` observation bridge onto 76 *Ngā Tūtohu Aotearoa* indicators with 13 `ker(H) = NaN` nullspace domains fenced off from synthetic shadow-price monetization).
3. **Non-Commuting Policy Propagators & Control-Space Geometry:** Because lifecycle skill plasticity, housing LVR cliffs, and infrastructure renewal lags are state- and order-dependent, policy instruments exhibit non-minimum-phase observability lags (cash outlays rise before actuarial liabilities fall) and non-commuting rollout sequences evaluated across the full multi-plane control space.
4. **Economic Telemetry, Calibrated Observation Operator, & Dual Control:** Live operational **economic telemetry** and statistical monitoring (`C31`) enter explicitly as an observation operator $`\mathcal{H}(u_t)`$, streaming threshold signals (actuarial exits, debt apogee, Two-Key `Sustain_Steps`, and `GREEN`/`AMBER`/`RED` shock bands) while a reform is in flight. Because disinvesting in sensors (`-C31`) degrades detectability inside the policy feedback loop (breaking the LQG separation principle into **Dual Control**), austerity can induce a **self-confirming (Berk–Nash) equilibrium** in which degraded detectors mask ecological or social floor breaches while booking apparent short-run cash savings.

### 0.2 An Open-Source Proving Ground

`IGWelfare`, paired with the cross-platform `UFHorz` solver stack (`MATLAB CUDA`, headless CI `MATLAB CPU`, and `GNU Octave`), serves as a **Tier-Graduated Open-Source Proving Ground**. Competing policy claims—spanning land value taxation, early-childhood plasticity, work-tested baby bonuses, biophysical exergy bottlenecks, and unpaid grandparental care—are evaluated under symmetric evidentiary standards (**fiscal equipoise**) on the same micro-founded, three-country register-verified engine (`NZ_Dunedin1972`, `NZ_GUiNZ2009`, `FI_Peruskoulu1967`, `FI_FBC1987`, `SE_Grundskola1962`, and `SE_SCB1987`, holding `19/19` structural parameters frozen across `Tables 32–33, 48, 48B, & 49`).

### 0.3 Four-Tier Epistemic Boundaries (Tiers 1 to 4)

To ensure that skepticism regarding an outer-ring satellite elasticity cannot contaminate core structural equilibrium results—and to establish a transparent engineering path for satellite channels to graduate into micro-solved state variables—the architecture is partitioned into four explicit epistemic tiers (audited in full in [Document 2G, Section 1](Document%202G.md)):

1. **Tier 1 — Micro-Solved OLG Core (Structural Predictions):** Finite-horizon optimizing households (`5D`, `7D [Tenure, Health]`, and `8D [Tenure, Health, Fertility]`) and infinite-horizon collateral-constrained firms validated out-of-sample under `19/19` frozen deep parameters across New Zealand, Finland, and Sweden (`Tables 32–33, 48, 48B, & 49`).
2. **Tier 2 — GE Closure, Actuarial, & Capability Lattices (Structural + Actuarial):** Endogenous spatial wage and rent clearing, small-open-economy sovereign debt dynamics, quadruple-entry four-sector `SNA` stock-flow conservation (`Compute_4Sector_FlowOfFunds_Ledger.m`, `Table 46`, max residual `< 1e-12`), multi-mandate fiduciary scorecards (`Compute_Fiduciary_Mandate_Scorecard.m`, `Table 47`), statutory municipal rates-cap and water-utility ring-fence accounting (`Compute_Local_Rates_And_Infra_Dividend_Ledger.m`, `Compute_Statutory_Rates_Cap_Sidecar.m`), `CBAx`/`BODE³` actuarial lifetable ledgers, and Lancaster/Drèze–Stern `UN SDG` capability lattices loading onto Tier 1 distributions with zero synthetic ghost commitments.
3. **Tier 3 — Biophysical Exergy, Absorptive Resilience, & Native-Unit Satellites (Scenario-Calibrated):** Putty-clay exergy activation, `168.0 hr/wk` Activity-Time care and volunteer gearing, `UN SEEA-EA` ecological condition, nameplate-capped innovation, `S1`–`S5` queueing-pole shock/cascade tomography (`Tables 37–43B`), read-only `1 + 3 + 1` wellbeing link projections (`Tables 44–44C`), and clone-isolated envelope-breach exception physics (absorbing hazard-zone collateral $`z_{\mathrm{haz}}`$ and Dixit–Pindyck firm-exit / Gumbel demographic hysteresis in `Tables 43C–43D`, [Document 2R](Document%202R.md)). Opt-in overlays default to `false` (`0-ULP` baseline parity), while high-leverage channels graduate into Tier 1 via bit-exact Mode-0 parity—as demonstrated by the `5D -> 7D -> 8D [Fertility]` expansion ([Document 2F](Document%202F.md)) and scoped next for `Wave C1` unpaid care (`l_u`).
4. **Tier 4 — Political Economy, Deliberative Mechanism Design, & Cross-Domain Scenario Synthesis (Proof-of-Concept):** Endogenous core collapse (`Cash-Basis Mirage`), `15`-contract combinatorial clearinghouses (`K01–K15`), Byzantine-resilient sortition, and cross-portfolio stabilization syntheses (such as `Table 43D`'s `Integrated_Stewardship_Floor` coupling Dual-Use procurement and Ring-4 clean exergy into regional plant survival), framed explicitly as mechanism-design and scenario bounds (`E3` in [Document 4 §2.1](Document%204.md)).

---

## 1. Model Overview, Spatial Taxonomy, & Flexible Period Resolution (`dt in {5, 3, 2, 1}`)

### 1.1 Mixed-Horizon 10-PType (`5-Region`) & Canonical 8-PType (`4-Region` Rollup) GPU Architecture
We formulate a quantitative general-equilibrium Spatial Overlapping Generations (OLG) model of Aotearoa New Zealand (and its out-of-sample Finnish twin) implemented on the GPU and multi-core CPU via the VFI Toolkit mixed finite/infinite-horizon permanent-type engines (`ValueFnIter_MixHorz_PType` and `StationaryDist_MixHorz_PType`). Controlled polymorphically via `Resolve_Region_Topology.m` (`Region_Granularity in {'5reg', '4reg'}`) and rolled up losslessly via `Aggregate_Rural_Regions.m`, the domestic economy partitions into $`N_{\mathrm{reg}} = 5`$ geographic tiers indexed by $`k \in \lbrace 1, \dots, 5 \rbrace \equiv \lbrace \mathrm{Rural\_North}, \mathrm{Rural\_South}, \mathrm{Small}, \mathrm{Large}, \mathrm{Auckland} \rbrace`$ (rolling up cleanly to the canonical $`N_{\mathrm{reg}} = 4`$ publication tiers $`\lbrace \mathrm{Rural}, \mathrm{Small}, \mathrm{Large}, \mathrm{Auckland} \rbrace`$ where `Rural = Rural_North + Rural_South` and `Urban = Auckland + Large + Small`), augmented by an endogenous international outside option `Abroad` (skilled youth emigration to Australia and the wider OECD):
1. **`HH_Rural_North`, `HH_Rural_South` & `Firm_Rural_North`, `Firm_Rural_South` (Combined `Rural` Rollup = 16.0% Base Household Share [9.6% North, 6.4% South], 15.0% Firm Share [9.0% North, 6.0% South]):** North Island and South Island agricultural, primary-sector, hydro-catchment, and remote districts characterized by responsive land supply ($`Q_{\mathrm{Rural},\mathrm{SS0}} = 1.05`$) and elevated mandatory fuel/transport subsistence costs ($`\bar{e}_{\mathrm{Rural}} = 0.048`$). Disaggregating `Rural` across the Cook Strait HVDC boundary separates South Island hydro-surplus catchments from North Island thermal-peaking exposure while preserving machine-precision (`1e-12`) rollup parity when rural parameters are symmetric and HVDC is unbinding (`tests/test_ns1_profile_schema_and_rollup.m`, `tests/test_ns3_5region_ge_parity.m`). Baseline wholesale monopsony and retail duopoly markups [Ref 49] are overcome in SS1/SS2 via 1.60x–2.16x regional procurement multipliers [Ref 56] and `z_l` to `z_h` job upgrading.
2. **`HH_Small` & `Firm_Small` (24.0% Base Household Share, 23.0%–23.5% Firm Share):** Secondary provincial towns (population under 100,000) with moderate housing user costs ($`Q_{\mathrm{Small},\mathrm{SS0}} = 1.40`$) and compressed wage ceilings (upgraded in SS1/SS2 as local food-hub and enterprise value chains shift jobs from `z_l` to `z_h` and retire 85% of the SS1 geographic transfer top-up [Ref 49, 56]).
3. **`HH_Large` & `Firm_Large` (25.9% Base Household Share, 26.9% Firm Share):** Unified major regional metropolitan centers (population over 100,000: Wellington, Hamilton, and Tauranga on the North energy node; Christchurch and Dunedin on the South energy node—mapped onto the 2-node electricity overlay via `Large_North_Energy_Share`, `~0.58` in NZ) featuring tertiary university hubs, constrained urban land ($`Q_{\mathrm{Large},\mathrm{SS0}} = 2.05`$), and high outward youth turnover.
4. **`HH_Auckland` & `Firm_Auckland` (34.1% Base Household Share, 34.6%–35.1% Firm Share):** The primate North-node metropolitan agglomeration featuring the highest entrepreneurial productivity ceiling ($`z_{h,\mathrm{Akl}} = 1.75`$), the steepest land supply inelasticity ($`Q_{\mathrm{Auckland},\mathrm{SS0}} = 3.10`$), and severe young-renter crowd-out.

```text
+---------------------------------------------------------------------------------------+
|      10-PTYPE (5-REGION) / 8-PTYPE (4-REGION ROLLUP) MIXED-HORIZON ARCHITECTURE       |
|                                                                                       |
|  FINITE-HORIZON HOUSEHOLDS (Ages 20-99, J = round(80/dt), ExpAsset MixHorz)           |
|   * HH_Rural_North (9.6%) + HH_Rural_South (6.4%) [= HH_Rural 16.0%]                  |
|   * HH_Small (24.0%)      | HH_Large (25.9%)      | HH_Auckland (34.1%)               |
|   * 5D State Grid: (a, h, theta_c, z, j) + Outside Option: Emigration Abroad          |
|         |                                                           ^                 |
|         v (Supplies Effective Labor H_k, 2-Node N/S Exergy Load, & Estates)           |
|  INFINITE-HORIZON ENTREPRENEURIAL FIRMS (Guvenen et al. 2023, InfHorz)                |
|   * Firm_Rural_N + Firm_Rural_S [= 15.0%] | Firm_Small | Firm_Large | Firm_Auckland   |
|   * 2D Grid: (a_f, z_f) with Collateral Constraint k <= lambda_col * a_f              |
+---------------------------------------------------------------------------------------+
```

### 1.2 Exact Period-Length (`dt`) Scaling Laws (`Configure_TimeGrid_Params.m`)
Let $`\Delta t \in \lbrace 5, 3, 2, 1 \rbrace`$ denote the model period length in years (with $`\Delta t = 3`$ as the high-resolution developmental default and $`\Delta t = 5`$ as the fast benchmark). `Configure_TimeGrid_Params(Params, dt)` maps all annual flow rates, stocks, and lifecycle age indices so steady-state and transition magnitudes remain invariant across $`\Delta t`$:
* **Lifecycle Horizon & Age Brackets:** Adult biological ages span 20 to 99 (80 years), yielding $`J = \mathrm{round}(80 / \Delta t)`$ model periods (`J = 16` at $`\Delta t = 5`$; `J = 27` at $`\Delta t = 3`$). Retirement begins at age 65: $`J_r = \mathrm{round}(45 / \Delta t) + 1`$ (`Jr = 10` at $`\Delta t = 5`$; `Jr = 16` at $`\Delta t = 3`$).
* **Childhood Developmental Sub-Stages ($`\mathcal{J}_{c,1}`$ and $`\mathcal{J}_{c,2}`$):** Children are born when parents are age 26 ($`j_{\mathrm{birth}} = \mathrm{round}(6 / \Delta t) + 1`$).
  * **Stage 1 (First 2000 Days, Child Ages 0–5):** Spans $`n_{s1} = \mathrm{round}(6 / \Delta t)`$ parental periods $`\mathcal{J}_{c,1} = \lbrace j_{s1,\mathrm{start}}, \dots, j_{s1,\mathrm{end}} \rbrace`$ ($`j_p = 3`$ at $`\Delta t = 5`$; $`j_p \in \lbrace 3, 4 \rbrace`$ at $`\Delta t = 3`$).
  * **Stage 2 (Primary/Secondary Schooling & Adolescent Gate, Child Ages 6–17):** Spans $`n_{s2} = \mathrm{round}(12 / \Delta t)`$ parental periods $`\mathcal{J}_{c,2} = \lbrace j_{s2,\mathrm{start}}, \dots, j_{s2,\mathrm{end}} \rbrace`$ ($`j_p \in \lbrace 4, 5 \rbrace`$ at $`\Delta t = 5`$; $`j_p \in \lbrace 5, 6, 7, 8 \rbrace`$ at $`\Delta t = 3`$).
* **Compound Discounting & Flow Scaling (`scale_dt = dt / 5`):**

$$
\beta_{hh}\left(\Delta t\right) = \beta_{\mathrm{ann}}^{\Delta t}, \qquad r\left(\Delta t\right) = \left(1 + r_{\mathrm{ann}}\right)^{\Delta t} - 1, \qquad s_j\left(\Delta t\right) = \left(s_{j,\mathrm{5yr}}\right)^{\Delta t / 5}
$$

$$
G_{\mathrm{ECE}}\left(\Delta t\right) = \left(\frac{\Delta t}{5}\right) G_{\mathrm{ECE,5yr}}, \qquad T_k\left(\Delta t\right) = \left(\frac{\Delta t}{5}\right) T_{k,\mathrm{5yr}}, \qquad \bar{e}_k\left(\Delta t\right) = \left(\frac{\Delta t}{5}\right) \bar{e}_{k,\mathrm{5yr}}
$$

while stock endowments (`YouthGrant` *E*) and proportional tax rates ($`\tau_l, \tau_c, \tau_k, \tau_b`$) are invariant to $`\Delta t`$, and the book-value wealth tax compounds as $`(1 - \tau_a)^{\Delta t}`$.

---

## 2. Infinite-Horizon Entrepreneurial Firms, Biophysical Exergy, & the 5-Sector Small Open Economy (Aspect 3 & Outer GE Closure)

Following Guvenen, Kambourov, Kuruscu, Ocampo, and Chen (2023), each region *k* contains a unit measure of infinite-horizon entrepreneurial firms (`Firm_Rural`, `Firm_Small`, `Firm_Large`, `Firm_Auckland`) with state vector $`\left(a_f, z_f\right) \in \mathcal{A}_f \times \mathcal{Z}_{f,k}`$, where $`a_f`$ is firm book equity and $`z_f \in \lbrace z_{\ell,k}, z_{h,k} \rbrace`$ is idiosyncratic entrepreneurial productivity evolving via Markov matrix $`\Pi_{f,k}`$.

### 2.1 Collateral-Constrained Profit Maximization & "Use-It-Or-Lose-It" Return
Firms rent capital $`k_f \le \lambda_{\mathrm{col}} a_f`$ (with collateral multiplier $`\lambda_{\mathrm{col}} = 2.50`$) and hire regional effective labor $`\ell_f`$ at wage *w_k* to produce output $`y_f = z_f \left(k_f^{\alpha_k} \ell_f^{1 - \alpha_k}\right)^{1 - \nu_{\mathrm{span}}}`$. Integrating out static factor demands yields the gross-of-equity-tax rate of return on firm equity $`R_k\left(z_f; \Delta t\right)`$ (`ReturnFn_Firm.m`):

$$
R_k\left(z_f; \Delta t\right) = \left(1 - \tau_a\right)^{\Delta t} + \left(1 - \tau_k\right) \left\lbrack r\left(\Delta t\right) + \max\left\lbrace 0,  \pi_k^{*}\left(z_f, w_k\right) - \left(r\left(\Delta t\right) + \delta_k\left(\Delta t\right)\right) \right\rbrace \lambda_{\mathrm{col}} \right\rbrack
$$

$$
\pi_k^{*}\left(z_f, w_k\right) = \alpha_k \left(\frac{1 - \alpha_k}{w_k}\right)^{\frac{1 - \alpha_k}{\alpha_k}} z_f^{\frac{1}{\alpha_k}}
$$

### 2.2 Firm Bellman Equation & Stationary Equity Distribution (`Gamma_k`)
Each firm solves the infinite-horizon Bellman equation:

$$
V_{F,k}\left(a_f, z_f\right) = \max_{a_f^{\prime} \in \left\lbrack 0,  R_k\left(z_f; \Delta t\right) a_f \right\rbrack} \left\lbrace \ln\left(R_k\left(z_f; \Delta t\right) a_f - a_f^{\prime} + \varepsilon_c\right) + \beta_{\mathrm{firm}}\left(\Delta t\right) \sum_{z_f^{\prime}} \Pi_{f,k}\left(z_f^{\prime} \middle| z_f\right) V_{F,k}\left(a_f^{\prime}, z_f^{\prime}\right) \right\rbrace
$$

Replacing distortionary capital income taxation ($`\tau_k`$) with a book-value wealth/land tax ($`\tau_a = 0.015`$) penalizes low-productivity land-banking firms ($`z_{\ell,k}`$) while leaving high-productivity firms ($`z_{h,k}`$) with a higher marginal saving propensity, shifting the stationary equity distribution $`\Gamma_k\left(a_f, z_f\right)`$ toward $`z_{h,k}`$ and raising endogenous regional total factor productivity (reinforced in Rural and Small regions by breaking farm-gate wholesale monopsony and retail duopoly markups [Ref 49] and anchoring 1.60x–2.16x local food-hub procurement multipliers [Ref 56] that shift household labor draws from `z_l` toward `z_h`, $`\Delta \mu_{z,\mathrm{SS2}} = \lbrack +0.0408, +0.0307, +0.0170, +0.0102 \rbrack`$) $`Z_k(\Gamma_k)`$.

#### 2.2.1 Endogenous Spatial General-Equilibrium Price, Wage, & Competition Clearing (`Solve_Spatial_GE_Loop.m`)

Rather than imposing exogenous regional wage multipliers (`w_mult_SS1/2`), house-price schedules (`Q_mult_SS1/2`), or fixed Markov transition shifts, `Solve_Spatial_GE_Loop.m` solves four coupled regional equilibrium conditions simultaneously across $`k \in \lbrace 1, \dots, N_{\mathrm{reg}} \rbrace`$ in vectorized CPU arithmetic (`< 3 ms`, zero extra household state dimensions):

1. **Guvenen Firm Stationary Distribution & Effective TFP ($`Z_k(\Gamma_k)`$):** Under the reform corporate-to-land tax rotation ($`\tau_{a,\mathrm{firm}} = 0.015`$, $`\tau_{k,\mathrm{firm}} = 0.120`$, and expanded collateral multiplier $`\lambda_{\mathrm{col},m}`$), solving the `41 x 2` infinite-horizon firm Bellman operator and its exact Markov eigenvector $`\Gamma_{k,m}(a_f, z_f)`$ yields regional entrepreneurial equity share $`s_{z_h,k} = \int a_f \, d\Gamma_k(a_f, z_{h,k}) / \int a_f \, d\Gamma_k`$ and effective TFP:

$$
Z_k\left(\Gamma_{k,m}\right) = \left( \frac{\sum_{z_f \in \lbrace z_{\ell,k}, z_{h,k} \rbrace} \left(\int a_f \, d\Gamma_{k,m}(a_f, z_f)\right) z_f^{1 / \alpha_k}}{\int a_f \, d\Gamma_{k,m}(a_f, z_f)} \right)^{\alpha_k}
$$

2. **Damped Fixed-Point Regional Wage Clearing ($`w_{k,m}`$):** With span-of-control parameter $`\nu_{\mathrm{span}} = 0.15`$ ($`\alpha_{\mathrm{eff}} = \alpha_k (1 - \nu_{\mathrm{span}})`$), small-open-economy sovereign spread compression ($`r_{\mathrm{ann},m} = r_{\mathrm{ann},0} + \Delta r_m`$), Sector-2 Arrow learning-by-doing spillover ($`\eta_{\mathrm{Arrow}} = 0.140`$ weighted by observable regional productivity dispersion $`\max(0, z_{h,k}/z_{\ell,k} - 1.50)`$), and `Sector 4B` / exergy infrastructure lift $`\mathcal{I}_{\mathrm{infra},k,m}`$, competitive labor-market clearing solves the fixed point $`w_{k,m} = \mathcal{T}_{w,k}(w_{k,m})`$:

$$
\frac{w_{k,m}}{w_{k,0}} = \left(\frac{Z_k\left(\Gamma_{k,m}(w_{k,m})\right)}{Z_k\left(\Gamma_{k,0}(w_{k,0})\right)}\right)^{0.38} \left(\frac{r_{\mathrm{ann},0} + \delta_k}{r_{\mathrm{ann},m} + \delta_k}\right)^{\frac{\alpha_{\mathrm{eff}}}{1 - \alpha_{\mathrm{eff}}}} \left\lbrack 1 + 0.54 \eta_{\mathrm{Arrow}} s_{2,k} \Phi_m \left(1 + 2 \Delta s_{z_h,k}^{+}\right) \right\rbrack \left(1 + \mathcal{I}_{\mathrm{infra},k,m}\right)
$$

3. **Hirano–Toda (2025) & Supply-Elasticity ($`\delta_{H,k}`$) Regional Housing Capitalization ($`Q_{k,m} / Q_{k,0}`$):** Decomposing baseline dwelling value into elastic structure replacement and location land share $`\theta_{\mathrm{land},k} = \mathrm{clip}(1 - \kappa_{\mathrm{land}} \delta_{H,k}, 0.10, 0.85)`$ ($`\kappa_{\mathrm{land}} = 2.45`$ pinned by empirical supply elasticity `delta_H` in `regions.csv` [Ref 3, 25]), capitalizing the land/holding wedge $`r_{\mathrm{cap},m} = r_{\mathrm{ann},0} + \mu_{\mathrm{maint}} + \tau_{a,m} + \Delta \tau_{b,\mathrm{ann}}`$ against construction supply yields:

$$
\frac{Q_{k,m}}{Q_{k,0}} = \left( \frac{r_{\mathrm{ann},0} + \mu_{\mathrm{maint}} + \tau_{a,0}}{r_{\mathrm{ann},0} + \mu_{\mathrm{maint}} + \tau_{a,m} + \Delta \tau_{b,\mathrm{ann}}} \right)^{\frac{\theta_{\mathrm{land},k}}{1 + 1.80 \delta_{H,k}}}
$$

4. **Competition-Driven Household Drift ($`\Delta \mu_{z,k}`$) & Firm Upgrading ($`\Pi_{f,k}`$):** Letting $`\Delta \mathcal{W}_{\mathrm{comp},k} = \eta_{k,m} \left\lbrack (\mu_{\mathrm{monop},k,m} - \mu_{\mathrm{monop},k,0}) + 0.15(M_{\mathrm{olig},k,0} - M_{\mathrm{olig},k,m}) \right\rbrack`$ and $`\Delta \phi_{\mathrm{loc},k} = \eta_{k,m}(\phi_{\mathrm{local},k,m} - \phi_{\mathrm{local},k,0})`$ measure realized wholesale monopsony, retail/grid oligopoly, and local food-hub procurement relief [Ref 49, 56], household Rouwenhorst drift and firm transition hazards update endogenously without region-index constants:

$$
\Delta \mu_{z,k} = 0.36 \Delta \mathcal{W}_{\mathrm{comp},k} + 0.008 \Delta \phi_{\mathrm{loc},k}\left(1 - 0.50 \theta_{\mathrm{land},k}\right), \qquad p_{z_\ell \to z_h,k} = \min\left(0.45, 0.15 + 0.55 \Delta \mathcal{W}_{\mathrm{comp},k} + 0.015 \Delta \phi_{\mathrm{loc},k}\right)
$$

#### 2.2.2 Dynamic Spatial GE Transition Solver (`Solve_Spatial_GE_Transition.m` & `Build_Spatial_GE_SpecPath.m`)

Evaluating `Solve_Spatial_GE_Loop.m` year-by-year along a policy ramp introduces two optimistic transition biases that compound from `SS1` into `SS2`: static capitalization assumes $`\dot{Q}_k = 0`$ (dripping LVT cooling gradually across Years 1–10 instead of capitalizing future tax schedules on Day 0), and substituting stationary $`\Gamma_k^*(\Phi_t)`$ teleports collateral-constrained entrepreneurs instantaneously instead of retaining earnings along $`k_f \le \lambda_{\mathrm{col},t} a_f`$. `Build_Spatial_GE_SpecPath.m` and `Solve_Spatial_GE_Transition.m` resolve both errors—together with transitional factor ratios and time-indexed competition kernels—in vectorized CPU arithmetic (`~35 ms/solve`, zero mutation to `Solve_Spatial_GE_Loop.m`):

1. **Exact Cell-Averaged $`\Delta t`$-Invariant Policy Ramps (`Build_Spatial_GE_SpecPath.m`):** Integrates each piecewise-linear statutory phase-in (10-yr LVT/corporate rotation, 3-yr estate ramp, 13-wave *Te Kāhui Waka* rollout, and Two-Key `SS2` launch windows `Plan A/B/C`) over $`\lbrack y_t, y_t + \Delta t)`$, eliminating binary `m_idx` Day-0 step cliffs and conserving cumulative tax integrals across $`\Delta t \in \lbrace 3, 5 \rbrace`$ to machine precision (`< 1e-14`).
2. **Backward Hirano–Toda Housing Euler Recursion ($`Q_{k,t} / Q_{k,0}`$):** Anchored at the stationary terminal multiple $`q_{k,T}^{\mathrm{stat}} = (r_{\mathrm{cap},0} / r_{\mathrm{cap},k,T})^{\chi_k}`$ with $`\chi_k = \theta_{\mathrm{land},k} / (1 + 1.80 \delta_{H,k})`$ and annual service flow $`d_{k,t} = r_{\mathrm{cap},k,t} q_{k,t}^{\mathrm{stat}}`$, sweeping backward from $`t = T - 1`$ to $`0`$ recovers the rational-expectations announcement jump (`-0.55%` `Rural` to `-3.90%` `Auckland` on Day 0 under Plan B) while matching `Solve_Spatial_GE_Loop.m` to `< 1e-15` at constant endpoints:

$$
q_{k,t} = \frac{d_{k,t} \,\phi\!\left(r_{\mathrm{cap},k,t}, \Delta t\right) + q_{k,t+1}}{\left(1 + r_{\mathrm{cap},k,t}\right)^{\Delta t}}, \qquad \phi(r, \Delta t) = \frac{(1 + r)^{\Delta t} - 1}{r}
$$

3. **Backward Guvenen Bellman + Forward Equity Push-Forward ($`\Gamma_{k,t} \to \Gamma_{k,t+1}`$):** Under `DynamicGuvenenBellman = true` (default), a backward finite-horizon firm Bellman pass anchored at $`V_{k,T}^*`$ couples to a forward single-step Kolmogorov push-forward from $`\Gamma_{k,\mathrm{SS0}}^*`$ using time-indexed firm upgrading kernels $`\Pi_{f,k,t}`$. Eliminating stationary $`\Gamma_k^*`$ teleportation removes `+1.43%`–`+2.29%` peak early-`SS1` TFP front-loading and `+0.59%`–`+1.06%` wage overstatement (`+0.22%`–`+0.41%` residual wage overstatement at the Year-20 Plan B `SS2` launch boundary).
4. **Two-Key MIT Branching & Optional Transitional Factor Ratios (`FactorPath`):** With `Anticipate_SS2 = false` (default), `Leg 1` solves the `SS1`-only expectation path across all nodes $`y_t < T_{\mathrm{SS2}}`$ (`0.00e+00` pre-unlock leakage across both exact and sub-cell launch years) and hands the accumulated distribution $`\Gamma_k(t_{\mathrm{branch}})`$ into `Leg 2`; optional `FactorPath.L_rel_TxN` and `FactorPath.K_pub_rel_TxN` matrices inject transitional demographic labor dilution ($`L_{\mathrm{rel}}^{-\alpha_{\mathrm{eff}}}`$) and public-capital lift ($`K_{\mathrm{pub,rel}}^{\eta_G}`$) into period-$`t`$ MPL clearing.

### 2.3 Five-Sector Small-Open-Economy Macroeconomic Closure

`IGWelfare` solves the 60-year multiphase transition path (`SS0 -> SS1 -> SS2`) across five domestic regions (`Rural_North`, `Rural_South`, `Small`, `Large`, `Auckland`—or their exact 4-region `Rural` rollup) plus an endogenous emigration outside option (`Abroad`) within a unified **5-Sector, 2-Node (`North`/`South`) HVDC Biophysical-Exergy & Care-Inclusive Small Open Economy** (`Solve_IGW_Baseline_SteadyState.m`, `Solve_IGW_Transition_Path.m`, and `Compute_5Sector_Exergy_Equilibrium.m`). Closing the heterogeneous-agent spatial OLG core inside the 5-sector open-economy equilibrium resolves four structural macroeconomic requirements without adding a single endogenous household state variable:

1. **The Small Open Economy (SOE) & Tradable Composition Constraint:** Domestic human-capital, housing, and enterprise reforms only overcome the Long-Term Fiscal Model (`LTFM`) sinkhole [Ref 31, 32] when coupled across the human lifecycle ([Document 3](Document%203.md)). Closing the external accounts answers how a land- and emissions-constrained exporter funds an initial capability incubation window—or sustains a **+150% expansion in national defence spending** (from ~1.2% to 3.0% of GDP, `+NZD 8.0B/yr` [Ref 59])—without triggering a current-account blowout, real exchange rate crowding-out, or widening sovereign risk spreads [Ref 4, 10, 40].
2. **The Biophysical Energy Illusion:** New Zealand routinely conflates an ~85.5%–88.5% renewable *electricity* grid with clean energy independence, ignoring that roughly 60%–68% of total consumer and primary energy consists of fossil fuels—predominantly imported liquid petroleum products (`~NZD 19.5B/yr`) alongside depleting Taranaki gas and thermal coal firming [Ref 39, 46]. Industrial curtailments during 2024–2026 wholesale power spikes demonstrate that energy is not a minor, smoothly substitutable 4% cost share [Ref 9]; it is a physical capacity constraint governed by domestic hydro-firming bottlenecks and vertically integrated gentailer market power [Ref 39, 49].
3. **The Monolithic Non-Tradable & Public-Provision Fallacy:** Treating early childhood wraparound (`G_ece_stage1`), adolescent mentoring (`G_ece_stage2`), hospitals, water networks, roading, grassroots NGOs, and sovereign defence purely as fiscal budget lines—or lumping them inside generic private non-tradables—hides real general-equilibrium resource competition. Scaling human-capital services requires hiring real teachers, nurses, and *Whānau Ora* navigators in regional labor markets (~26%–27% of New Zealand's paid workforce sits in public and for-purpose delivery [Ref 30, 42]), while scaling sovereign defence drains foreign exchange on imported platforms and competes directly for technical engineering talent [Ref 59].
4. **The National-Accounts Care & Volunteer Blind Spot:** Leaving non-market household caregiving and community volunteering bundled inside an undifferentiated "leisure" residual creates a Marilyn Waring accounting distortion [Ref 30, 47]. Shifting early childhood or elder care between *kuia*/community networks and state/market provision alters measured System of National Accounts (`SNA`) GDP even when real care inputs are unchanged, while obscuring how incompressible regional energy and housing bills squeeze unpaid caregiving time [Ref 11, 23, 28, 46, 47].

Consistent with the dimension-free conditioning principles in [Document 2T](Document%202T.md), small-open-economy sectoral trade (adapting Australia's *OLGA* [Ref 57]), biophysical exergy transition (*Keen, Ayres, & Standish* [Ref 9]; *Labrousse & Perdereau* [Ref 23]), polycentric public/NGO and defence production (*Ostrom* [Ref 29]; *Baumol* & *Atkinson* [Ref 58]), and unpaid care (*Waring* [Ref 47]; *Gronau* [Ref 28]) enter as **two orthogonal, non-compounding blocks**: an outer 5-sector general-equilibrium production and external-balance block paired with an intratemporal household time-and-subsistence block (`1.0x` state-space memory multiplier).

### 2.4 Biophysical Exergy Activation & Spatial Dual-Fuel Heterogeneity (Keen, Ayres, & Labrousse–Perdereau)

Standard CGE and OLG climate models append energy via a nested Capital-Labor-Energy (`KLE`) function governed by Solow's cost-share theorem, assigning energy an output elasticity near $`\gamma \approx 0.04`$ that implies a 10% physical energy shortfall reduces output by a trivial ~0.4% to 0.7% [Ref 9]. Following Robert Ayres and Steve Keen (Keen, Ayres, & Standish, 2019; Ayres & Warr, 2009 [Ref 9]), physical capital and labor cannot perform work without energy throughput converted into useful physical work (**exergy**). Once regional plant, machinery, and public facilities are installed, short-run substitutability between capital-labor bundles and useful exergy approaches zero ($`\sigma_{KL,X} \to 0`$; Hassler, Krusell, & Olovsson, 2021 [Ref 10]):

* **Imported Fossil Fuels ($`F`$):** Internal combustion vehicles and industrial/institutional fossil boilers suffer severe Second-Law conversion losses ($`e_F \in \lbrack 0.25, 0.35 \rbrack`$, calibrated baseline `e_F = 0.30`), bleeding foreign exchange out of the current account and compounding Paris Agreement `NDC` liabilities to deliver low useful mechanical or thermal work [Ref 9, 40, 46].
* **Domestic Renewable Electricity ($`N`$):** Electric drive motors, EVs, and industrial/residential heat pumps achieve $`e_N \ge 0.85`$ (calibrated baseline `e_N = 0.88`, yielding $`e_N / e_F = 2.93\times`$ useful work per unit of primary energy) [Ref 9, 46]. Electrification is therefore a **nearly three-fold step-change in end-use exergy efficiency**—provided domestic renewable generation and dry-year firming capacity ($`K_N`$) expand ahead of machine demand and are not throttled by wholesale gentailer oligopoly markups ($`M_{\mathrm{olig}}`$) [Ref 39, 49].

Embedding Labrousse and Perdereau's (2026 [Ref 23]) spatial dual-fuel framework—where **geography dominates income** in determining fossil-fuel exposure—into the 5-region spine (`Rural_North`, `Rural_South`, `Small`, `Large`, `Auckland`) and a **2-node (`North`, `South`) Cook Strait HVDC electricity overlay** closes regional production, inter-island grid congestion, hyperscale datacenter load wedges, and external fuel accounts:

1. **Spatial Non-Homotheticity & Dual-Fuel Exergy Bundles:** Each region $`k \in \lbrace 1, \dots, N_{\mathrm{reg}} \rbrace`$ carries an incompressible subsistence exergy requirement $`\bar{e}(k)`$ in household utility alongside region-specific CES weights $`\gamma_h(k)`$ and $`\gamma_{s,k}`$ governing the split between domestic electricity ($`N`$) and imported fossil fuel ($`F`$, subject to ETS/carbon pricing $`\tau_F`$) [Ref 23, 39, 50]. Useful exergy $`X_{s,k}`$ in sector *s* and region *k* aggregates electric and fossil throughput as:

$$
X_{s,k} = \left\lbrack \left(1 - \gamma_{s,k}\right)\left(e_N N_{s,k}\right)^{\frac{\epsilon_y - 1}{\epsilon_y}} + \gamma_{s,k}\left(e_F F_{s,k}\right)^{\frac{\epsilon_y - 1}{\epsilon_y}} \right\rbrack^{\frac{\epsilon_y}{\epsilon_y - 1}}
$$

2. **Two-Node (`North` / `South`) Cook Strait HVDC Coupling & Exogenous Datacenter Load Wedge (`phi_DC_N`, `phi_DC_S`):** Regions map onto the 2-node electricity system ($`n \in \lbrace N, S \rbrace`$) with `Auckland` and `Rural_North` on `North`, `Rural_South` on `South`, and unified metropolitan `Large` + provincial `Small` split across islands via profile-calibrated share parameters (`Large_North_Energy_Share`, `Small_North_Energy_Share`). In `SS0`, exogenous hyperscale/AI-training datacenter load schedules $`D_{\mathrm{DC},n,t}`$ (`DC_Load_Sched_N`, `DC_Load_Sched_S`) enter with zero default conditionality ($`\phi_{\mathrm{DC},n} = 0`$), drawing continuous baseload power against island renewable capacity $`K_{N,n,t}`$ and south-to-north Cook Strait HVDC transfer $`T_{\mathrm{S}\to\mathrm{N},t}`$ subject to line capacity $`\vert T_{\mathrm{S}\to\mathrm{N},t} \vert \le \overline{\mathrm{HVDC}}_t`$ (`HVDC_Cap_MW`, line loss $`\ell_{\mathrm{HVDC}}`$):

$$
p_{N,\mathrm{North},t} - \left(1 + \ell_{\mathrm{HVDC}}\right) p_{N,\mathrm{South},t} = \mu_{\mathrm{HVDC},t}, \qquad 0 \le \mu_{\mathrm{HVDC},t} \perp \left(\overline{\mathrm{HVDC}}_t - T_{\mathrm{S}\to\mathrm{N},t}\right) \ge 0
$$

   Activating island conditionality dials $`\phi_{\mathrm{DC},n} \in \lbrack 0, 1 \rbrack`$ (`phi_DC_N`, `phi_DC_S`) requires datacenter developers to co-fund ring-fenced firmed renewable generation ($`\Delta K_{N,n,t}^{\mathrm{add}} \propto \phi_{\mathrm{DC},n} D_{\mathrm{DC},n,t}`$ at $`e_N = 0.88`$) and provide dry-year compute interruptibility during `S3` low-hydro shocks—compressing nodal scarcity markups, relieving `Sector 4B` transmission crowd-out, and eliminating the `Tier 1` `Y_SNA` vs. `Tier 3` household `CE%` mirage. Setting $`D_{\mathrm{DC},N,t} = D_{\mathrm{DC},S,t} = 0`$ and $`\overline{\mathrm{HVDC}}_t = \infty`$ recovers the 1-node exergy equilibrium to `1e-12` (`tests/test_ns2_hvdc_exergy_parity.m`).

3. **Macro External Closure (Fossil + Defence Imports):** Aggregate imported fossil fuel demand $`F_t = \sum_{k=1}^{N_{\mathrm{reg}}} \left(F_{h,k,t} + \sum_{s} F_{s,k,t}\right) + F_{N,\mathrm{North},t} + F_{N,\mathrm{South},t} + F_{D,t}`$—where $`F_{N,n,t}`$ captures nodal dry-year coal/gas thermal peaking [Ref 39] and $`F_{D,t}`$ captures military aviation/marine fuel—must be purchased from the Rest of the World at world price $`p_F^{\ast}`$ (plus shadow `NDC` carbon liability when domestic abatement falls short [Ref 40]), alongside imported defence procurement $`M_{D,t}^{\ast}`$ [Ref 59] and Net Foreign Asset ($`\mathrm{NFA}_t`$) service [Ref 10, 23].

#### 2.4.1 Proposition `[2A-Prop-Factor1]`: Putty-Clay Exergy Bottlenecks, Dual-Fuel Electrification Leverage, and Small-Open-Economy Sovereign Spread Closure

Consider sector $`s`$ in region $`k \in \lbrace 1, \dots, N_{\mathrm{reg}} \rbrace`$ where gross output $`Y_{s,k}`$ combines the composite capital-labor bundle $`V_{s,k} = K_{s,k}^{\alpha_k} H_{s,k}^{1 - \alpha_k}`$ with useful physical work (**exergy**) $`X_{s,k}`$ via a putty-clay CES operator with short-run elasticity $`\sigma_{KL,X} \in (0, 1)`$ [Ref 9, 10]:

$$
Y_{s,k} = Z_{s,k} \left\lbrack \left(1 - \omega_{X,s}\right) V_{s,k}^{\frac{\sigma_{KL,X} - 1}{\sigma_{KL,X}}} + \omega_{X,s} X_{s,k}^{\frac{\sigma_{KL,X} - 1}{\sigma_{KL,X}}} \right\rbrack^{\frac{\sigma_{KL,X}}{\sigma_{KL,X} - 1}}
$$

where useful exergy $`X_{s,k}`$ aggregates domestic renewable electricity $`N_{s,k}`$ (priced at $`p_N = M_{\mathrm{olig}} c_N`$ with Second-Law conversion efficiency $`e_N`$) and imported fossil fuel $`F_{s,k}`$ (priced at world price $`p_F^{\ast} + \tau_F`$ including shadow Paris `NDC` carbon liability $`\tau_F`$, with conversion efficiency $`e_F < e_N`$) under end-use substitution elasticity $`\epsilon_y > 1`$ [Ref 9, 23, 39, 40]:

$$
X_{s,k} = \left\lbrack \left(1 - \gamma_{s,k}\right)\left(e_N N_{s,k}\right)^{\frac{\epsilon_y - 1}{\epsilon_y}} + \gamma_{s,k}\left(e_F F_{s,k}\right)^{\frac{\epsilon_y - 1}{\epsilon_y}} \right\rbrack^{\frac{\epsilon_y}{\epsilon_y - 1}}
$$

Let $`s_{E,s,k} = \left(p_N N_{s,k} + (p_F^{\ast} + \tau_F) F_{s,k}\right) / Y_{s,k}`$ denote the observed nominal energy expenditure share, and let international borrowing clear via $`r_t = r_t^{\ast} + \psi \left(\exp\left(\mathrm{NFA}_t / Y_t - \bar{b}\right) - 1\right)`$ with $`\psi < 0`$ for net debtor positions ($`\mathrm{NFA}_t < \bar{b} Y_t`$) [Ref 10]. Then:

1. **Failure of the KLE Cost-Share Approximation Under Physical Curtailment ($`\sigma_{KL,X} \to 0`$):** Under rationed firming capacity or acute fuel disruption ($`\Delta \ln X_{s,k} < 0`$) holding $`V_{s,k}`$ fixed in the short run, a finite fractional curtailment $`x = X_{s,k}^{\prime} / X_{s,k} \in (0, 1)`$ induces an exact nonlinear output loss:

$$
\frac{Y_{s,k}^{\prime}}{Y_{s,k}} = \left\lbrack \left(1 - \eta_{X,s,k}\right) + \eta_{X,s,k} \, x^{\frac{\sigma_{KL,X} - 1}{\sigma_{KL,X}}} \right\rbrack^{\frac{\sigma_{KL,X}}{\sigma_{KL,X} - 1}}
$$

   In the putty-clay Leontief limit $`\sigma_{KL,X} \to 0^{+} \Rightarrow \frac{\sigma_{KL,X} - 1}{\sigma_{KL,X}} \to -\infty`$, $`Y_{s,k}^{\prime} / Y_{s,k} \to x`$ regardless of how small the baseline nominal expenditure share $`s_{E,s,k} \approx 0.04`$ is—whereas a Cobb-Douglas `KLE` model ($`\sigma_{KL,X} = 1`$) understates output contraction by $`1 - x^{s_{E,s,k}} \ll 1 - x`$.
2. **Asymmetric Regional Wage Compression Under Price-Only Carbon Taxation ($`\Delta \tau_F > 0, \Delta K_N = 0`$):** Let $`P_{X,s,k}`$ denote the dual unit cost of useful exergy. Raising carbon/fuel charges $`\Delta \tau_F > 0`$ or wholesale gentailer markups $`\Delta M_{\mathrm{olig}} > 0`$ without expanding firmed renewable capacity $`K_N`$ raises $`P_{X,s,k}`$ in proportion to fossil exergy cost share $`\theta_{F,s,k}`$, depressing regional labor demand and equilibrium real wages $`w_k`$ most severely in high-fossil-exposure regions (`Rural`, `Small`, where $`\gamma_{s,k}`$ and household subsistence $`\bar{e}(k)`$ are largest):

$$
\frac{\partial \ln w_k}{\partial \ln P_{X,s,k}}\bigg\vert_{K_{s,k}, H_{s,k}} = -\frac{\eta_{X,s,k}}{1 - \eta_{X,s,k}} \left(1 - \sigma_{KL,X}\right) < 0 \qquad \left(\mathrm{for}\ \sigma_{KL,X} < 1\right)
$$

3. **Triple Small-Open-Economy Dividend of Firmed Electrification ($`F_{s,k} \to N_{s,k}`$):** Shifting primary energy throughput at the margin from imported fossil fuel to firmed competitive domestic electricity ($`M_{\mathrm{olig}} \to 1`$) multiplies physical useful work per primary energy unit by the Second-Law factor $`e_N / e_F \approx 2.93`$ while simultaneously improving the external balance and sovereign interest rate via three additive channels:

$$
\Delta \mathrm{BoP}_t = -p_F^{\ast} \Delta F_t - \mathbb{I}_{\mathrm{NDC}} \, \tau_F^{\mathrm{offshore}} \Delta E_{\mathrm{NDC},t} > 0 \Rightarrow \Delta \mathrm{NFA}_t > 0 \Rightarrow \Delta r_t < 0
$$

   lowering domestic capital rental rates $`r_t + \delta_k`$ across all four regions and lifting collateral-constrained firm equity returns $`R_k(z_{h,k})`$ without contracting gross energy services (where $`\mathbb{I}_{\mathrm{NDC}} \in \{0, 1\}`$ corresponds to `Enable_NDC`, defaulting to `false` so baseline runs isolate pure domestic fossil-import displacement $`-p_F^{\ast} \Delta F_t`$ and oil-shock resilience, and activating international Paris `NDC` / `CBAM` settlement when set to `true`).

---

##### Proof of `[2A-Prop-Factor1]`

**Part 1 (Nonlinear Putty-Clay Contraction Limit).**
Factor baseline $`Y_{s,k}`$ out of the CES production operator at $`X_{s,k}^{\prime} = x X_{s,k}`$ and $`V_{s,k}^{\prime} = V_{s,k}`$, using $`\eta_{X,s,k} = Z_{s,k}^{\frac{\sigma_{KL,X}-1}{\sigma_{KL,X}}} \omega_{X,s} (X_{s,k} / Y_{s,k})^{\frac{\sigma_{KL,X}-1}{\sigma_{KL,X}}}`$ and $`1 - \eta_{X,s,k} = Z_{s,k}^{\frac{\sigma_{KL,X}-1}{\sigma_{KL,X}}} (1 - \omega_{X,s}) (V_{s,k} / Y_{s,k})^{\frac{\sigma_{KL,X}-1}{\sigma_{KL,X}}}`$. Setting $`\rho = \frac{\sigma_{KL,X} - 1}{\sigma_{KL,X}} < 0`$ for $`\sigma_{KL,X} \in (0, 1)`$ yields $`Y_{s,k}^{\prime} / Y_{s,k} = \left\lbrack (1 - \eta_{X,s,k}) + \eta_{X,s,k} x^{\rho} \right\rbrack^{1/\rho}`$. For any $`x \in (0, 1)`$ and $`\eta_{X,s,k} > 0`$, as $`\sigma_{KL,X} \to 0^{+}`$ ($`\rho \to -\infty`$), the dominant term inside brackets is $`\eta_{X,s,k} x^{\rho}`$, so:

$$
\lim_{\rho \to -\infty} \frac{1}{\rho} \ln\left\lbrack \left(1 - \eta_{X,s,k}\right) + \eta_{X,s,k} x^{\rho} \right\rbrack = \lim_{\rho \to -\infty} \left( \ln x + \frac{\ln \eta_{X,s,k}}{\rho} \right) = \ln x \Rightarrow \lim_{\sigma_{KL,X} \to 0^{+}} \frac{Y_{s,k}^{\prime}}{Y_{s,k}} = x
$$

By contrast, under Cobb-Douglas `KLE` ($`\sigma_{KL,X} = 1`$), $`Y_{s,k}^{\prime} / Y_{s,k} = x^{s_{E,s,k}}`$; at $`s_{E,s,k} = 0.04`$ and $`x = 0.90`$, Cobb-Douglas predicts a `0.42%` loss versus the physical `10.0%` putty-clay bound.

**Part 2 (Dual Exergy Price Index & Regional Real Wage Incidence).**
Minimizing primary expenditure $`p_N N_{s,k} + (p_F^{\ast} + \tau_F) F_{s,k}`$ subject to $`X_{s,k} = 1`$ yields the exact unit cost of useful exergy:

$$
P_{X,s,k} = \left\lbrack \left(1 - \gamma_{s,k}\right)^{\epsilon_y} \left(\frac{M_{\mathrm{olig}} c_N}{e_N}\right)^{1 - \epsilon_y} + \gamma_{s,k}^{\epsilon_y} \left(\frac{p_F^{\ast} + \tau_F}{e_F}\right)^{1 - \epsilon_y} \right\rbrack^{\frac{1}{1 - \epsilon_y}}
$$

By Shephard's Lemma, $`d \ln P_{X,s,k} = (1 - \theta_{F,s,k}) d \ln(M_{\mathrm{olig}} c_N / e_N) + \theta_{F,s,k} d \ln((p_F^{\ast} + \tau_F) / e_F)`$, which increases strictly with regional fossil weight $`\gamma_{s,k}`$. Under competitive regional labor demand $`w_k = \partial Y_{s,k} / \partial H_{s,k}`$ with unconstrained exergy choice $`\partial Y_{s,k} / \partial X_{s,k} = P_{X,s,k}`$, implicit differentiation of the CES marginal product schedule with fixed short-run $`(K_{s,k}, H_{s,k})`$ gives $`d \ln X_{s,k} = -\frac{\sigma_{KL,X}}{1 - \eta_{X,s,k}} d \ln P_{X,s,k}`$ and $`\partial \ln Y_{s,k} / \partial \ln X_{s,k} = \eta_{X,s,k}`$. Since $`w_k \propto Y_{s,k}^{1/\sigma_{KL,X}} V_{s,k}^{1 - 1/\sigma_{KL,X}}`$, holding $`(K_{s,k}, H_{s,k})`$ fixed yields:

$$
d \ln w_k = \frac{1}{\sigma_{KL,X}} d \ln Y_{s,k} - d \ln P_Y = \frac{1 - \sigma_{KL,X}}{\sigma_{KL,X}} \eta_{X,s,k} \, d \ln X_{s,k} = -\frac{\eta_{X,s,k}}{1 - \eta_{X,s,k}} \left(1 - \sigma_{KL,X}\right) d \ln P_{X,s,k} < 0
$$

for all $`\sigma_{KL,X} \in (0, 1)`$, while household disposable cash-on-hand (`Section 3.2`) simultaneously contracts via $`-\Delta \bar{e}_k`$.

**Part 3 (Second-Law Work Multiplier & Sovereign Spread Compression).**
Replacing one unit of primary fossil fuel ($`\Delta F = -1`$) with primary renewable electricity delivering identical useful work ($`\Delta X = 0`$) requires only $`\Delta N = e_F / e_N \approx 0.30 / 0.88 = 0.341`$ units of electrical energy ($`2.93\times`$ primary energy compression). In the small-open-economy current account (`Section 2.4–2.5`), eliminating imported fuel $`\Delta F_t < 0`$ and offshore `NDC` mitigation purchases $`\Delta E_{\mathrm{NDC},t} < 0`$ directly raises $`\Delta \mathrm{NFA}_t = \mathrm{Exports}_t - p_F^{\ast} F_t - \tau_F^{\mathrm{offshore}} E_{\mathrm{NDC},t} - M_{D,t}^{\ast} + r_t \mathrm{NFA}_{t-1}`$. Differentiating the debt-elastic interest schedule with respect to $`\mathrm{NFA}_t / Y_t`$ (where sovereign external debt is $`-\mathrm{NFA}_t > 0`$) confirms $`\partial r_t / \partial (\mathrm{NFA}_t / Y_t) < 0`$, lowering $`r_t`$ and raising $`R_k(z_{h,k})`$ in `ReturnFn_Firm.m` (`Section 2.1`). $`\mathrm{Q.E.D.}`$

---

### 2.5 Structural Transformation in a 5-Sector Small Open Economy & Anti-Double-Counting Civic/Defence Ledger

Outer-loop production (`Compute_5Sector_Exergy_Equilibrium.m`, parameterized via `profiles/<Profile_ID>/sectors/sectors_2026.csv` and `exergy_and_ndc.yaml`) partitions into **five explicit structural sectors**:

1. **Sector 1 — Land-Bound Primary Tradables:** Dairy, meat, horticulture, and forestry exports subject to fixed agricultural land, diminishing marginal returns, farm-gate value-chain upgrading [Ref 49, 56], and agricultural/`NDC` emissions pricing wedges [Ref 40].
2. **Sector 2 — Weightless / Knowledge Tradables:** High-skill intensive ($`z_h`$), unbound by land, exhibiting substantially higher value-added per joule of exergy and endogenous Arrow (1962) learning-by-doing spillovers [Ref 2, 7, 10].
3. **Sector 3 — Private Market Non-Tradables & Grid Generation:** Private residential housing, civil construction contractors, commercial freight, retail distribution, for-profit care/corporate providers, and domestic electricity generation ($`K_N`$), where private oligopoly markups reside [Ref 39, 49] and whose relative price $`p_t^N`$ pins down the **Real Exchange Rate (`RER`)**.
4. **Sector 4 — Public, NGO & Polycentric Civic Services (`Sector 4A` Human Co-Production + `Sector 4B` Public Network Infrastructure):** Non-market state, local-council, *Iwi/Whānau Ora*, and registered non-profit institutions delivering health, education, community social services, justice, Three Waters, and public transport/roading stewardship [Ref 29, 30, 36, 58].
5. **Sector 5 — Sovereign Defence & External Security (`Sector D`):** The New Zealand Defence Force (`NZDF`), Ministry of Defence capability procurement, and external security apparatus [Ref 59], isolated to stress-test a **+150% defence posture expansion** (1.2% to 3.0% of GDP, `+NZD 8.0B/yr`).

Closing the international capital account with a Schmitt-Grohé and Uribe (2003 [Ref 10]) debt-elastic sovereign risk premium links domestic social, fiscal, defence, and exergy choices directly to international borrowing costs:

$$
r_t = r_t^{\ast} + \psi \left(\exp\left(\frac{\mathrm{NFA}_t}{Y_t} - \bar{b}\right) - 1\right)
$$

#### Anti-Double-Counting Boundary Rules (`CBAx` Counting Rule #1 [Ref 33])

The boundary between `Sector 3` (`Private Market Non-Tradables`) and `Sector 4` (`Public, NGO & Polycentric Civic Services`) is governed strictly by **who owns the asset, sets the price, and governs access**—not who pours the concrete:

* **Rule 1 — Pure Cash Transfers (`0%` in Sectors 4 & 5):** New Zealand Superannuation (`~NZD 26.5B/yr`), working-age income-support transfers (`~NZD 27.0B/yr`), and Crown debt interest (`~NZD 10.2B/yr`) are pure redistributive or financial transfers (`~NZD 63.7B/yr` total) already tracked in household disposable income `y_disp` and sovereign debt service. Only MSD and IRD administrative staff enter `Sector 4`.
* **Rule 2 — Ownership vs. Private Civil Contracting in Water & Roading:** Public network assets—all 67 territorial/unitary councils' Three Waters utilities (`Watercare`, `Wellington Water`, *Local Water Done Well* CCOs) and the state/local road, rail, and public-transport network (`NZTA Waka Kotahi`, council roading, `KiwiRail`, `AT`, `Metlink`)—sit **100% in `Sector 4B`** for asset ownership ($`K_{G,k}`$), network engineering, and civic tariff-setting [Ref 36]. When a water utility or `NZTA` hires private civil contractors (`Fulton Hogan`, `Downer`, `HEB`) to lay pipes or reseal highways, `Sector 4B` purchases gross fixed capital formation ($`I_{G,k}`$) from **`Sector 3` (`Private Construction`)**, while commercial freight (`Mainfreight`) remains in `Sector 3`.
* **Rule 3 — Netting Crown-to-NGO Contracts & Separating Corporate Chains in Health & Education:** Public hospitals (`Te Whatu Ora`), CAMHS, *Iwi/Whānau Ora* providers, charity health trusts (`St John`, `Plunket`, `Barnardos`), state/integrated schools, *Kura Kaupapa Māori*, public tertiary institutions, and community ECE (*Kindergartens, Playcentre, Kōhanga Reo, A'oga Amata*) sit in **`Sector 4A`** (~85%–88% of Health and ~92%–95% of Education) [Ref 30, 37]. For-profit corporate ECE chains, commercial private surgical hospitals, and listed retirement-village operators (`Ryman`, `Summerset`) remain in **`Sector 3`** because they maximize private equity returns $`R_k`$ [Ref 2]. The ~40% of non-profit revenue derived from Crown service contracts is **netted out upon consolidation** so Vote Health/Education dollars and NGO delivery are counted once [Ref 30].

#### Table 2.1: Empirical Composition of New Zealand's Sector 4 (Civic/Polycentric) & Sector 5 (Defence) Ledger (2025/2026)

Consolidating Central and Local Government non-transfer operations with New Zealand's 119,400 for-purpose organisations (*JBWere & University of Waikato, September 2026*; *Public Service Commission, June 2026* [Ref 30, 42, 59]), `Sectors 4` and `5` account for **~26%–27% of New Zealand's paid workforce (~650,000–670,000 paid jobs out of 2.36 million filled jobs)** plus **79,000 FTE-equivalents of unpaid volunteer labor**, and **~NZD 125B–133B/yr in consolidated non-transfer operating and capital throughput**:

| Sector & Sub-Lane | Institutional Components (Net of Cash Transfers & Private Civil Double-Counting) | Consolidated Annual Spend / Revenue (2025/26 NZD) | Paid Workforce (Approx. Headcount / FTEs) | Unpaid Volunteer Co-Production [Ref 30, 47] | Structural Function in `IGWelfare` (`Capacitating` vs. `Reactive` vs. `Physical` vs. `Security`) |
| :--- | :--- | :---: | :---: | :--- | :--- |
| **4A-1. Public & Community Health + Social Care** | *Te Whatu Ora* hospitals, Primary/Iwi PHOs, ACC rehab management, *Whānau Ora*, *St John*, aged/disability NGOs (*excl. listed villages*) | **~NZD 38B – 41B/yr** *(Vote Health NZD 34.2B + ACC care + net NGO revenue)* | **~245,000 – 260,000** *(~100k Te Whatu Ora + ~150k PHO/NGO/care staff)* | **High** (*Whānau* elder/disability care + ambulance/hospice volunteers) | **Bifurcated:** Preventative maternal/primary health (`Capacitating`) vs. Acute wards & CAMHS (`Exit 2 Reactive` [Ref 16, 38]) |
| **4A-2. Public & Community Education** | State & integrated schools, *Kura*, public universities/wānanga, *Kindergartens, Playcentre, Kōhanga Reo, Barnardos* (*excl. corporate ECE*) | **~NZD 24B – 26B/yr** *(Vote Education NZD 22.4B + tertiary/trust revenue)* | **~195,000 – 210,000** *(~115k schools, ~40k tertiary, ~40k+ community ECE)* | **Very High** (*Playcentre, Kōhanga*, school boards, *Tuakana* peer mentoring) | **Core Capacitating Engine:** Produces real Stage-1 & Stage-2 Cunha–Heckman skill inputs (`G_ece` [Ref 11, 18, 37]) |
| **4A-3. Grassroots NGOs, Iwi/Marae, Culture, Sport & Civic Trusts** | Registered charities, *iwi/hapū* entities, arts/music hubs, youth/sport trusts (*net of health/ed contracts in 4A-1 & 4A-2*) [Ref 30] | **~NZD 18B – 22B/yr** *(Philanthropy, iwi distributions, fees, donations)* | **~80,000 – 95,000** *(Remainder of NZ's 231,000 paid for-purpose staff)* | **Massive: ~79,000 FTEs** *(930k volunteers giving 165M hrs/yr = NZD 6.7B imputed)* | **Ostrom Polycentric Multiplier:** Drives social cohesion `S_t`, trust-gated mentoring `M_trust`, & preventative youth engagement [Ref 29, 30] |
| **4A-4. Justice, Police, Corrections & Oranga Tamariki** | NZ Police, Courts, Department of Corrections, *Oranga Tamariki* child protection [Ref 30, 37] | **~NZD 8.5B – 9.5B/yr** *(Justice-cluster Votes ex-transfers)* | **~34,000 – 37,000** *(~15k Police, ~10.5k Corrections, ~5k OT, ~4.5k Courts)* | **Moderate** (*Iwi* restorative justice panels, community patrols) | **Predominantly Reactive ("Anti-Bads"):** `Exits 1 & 4` defensive outlays—compresses by >75% in `SS1 -> SS2` [Ref 16, 37, 58] |
| **4A-5. Core Public Administration & Stewardship** | MSD, IRD, MBIE, MfE, Treasury, DOC, regulatory Crown entities (*net of Justice/OT*) [Ref 30] | **~NZD 8.0B – 9.5B/yr** *(Departmental operating ex-transfers)* | **~45,000 – 50,000** *(Core Public Service is 63,912 FTEs total at June 2026)* | **Moderate** (DOC conservation & catchment volunteers) | **Institutional & Tax/Transfer Overhead:** Revenue collection, social-investment actuarial auditing [Ref 32, 35] |
| **4B-1. Roading, Rail & Public Transport Networks** | `NZTA Waka Kotahi` (`NLTP`), council local roads, `KiwiRail` network, `AT` / `Metlink` (*civil works contracted to Sec 3*) | **~NZD 11B – 12.5B/yr** *(2024–27 NLTP = NZD 32.9B / 3 yrs + rail/PT ops)* | **~14,000 – 18,000** *(Direct agency/council/PT engineering & ops staff)* | **Low** | **Physical Network Capital ($`K_{G,\mathrm{trans}}`$):** Cuts regional transport subsistence $`\bar{e}(k)`$ & lifts firm TFP (`1.65x`) [Ref 36, 46] |
| **4B-2. Local Councils & Three Waters Infrastructure** | Drinking, wastewater & stormwater utilities (*Watercare, Wellington Water, CCOs*) + non-road council facilities [Ref 36] | **~NZD 10B – 12B/yr** *(Council non-road spend; Three Waters = ~NZD 4.5B–5.5B/yr)* | **~45,000 – 50,000** *(55,100 local govt staff less road/PT; ~8k–10k Waters)* | **Moderate** (Watershed groups, Civil Defence volunteers) | **Preventative Civic Capital ($`K_{G,\mathrm{water}}`$):** Prevents Moa-Point-style reactive failure cascades [Ref 36] |
| **5. Sovereign Defence & External Security (`Sector D`)** | NZDF (Navy, Army, Air Force), Ministry of Defence capability rebuild, intelligence/MFAT security [Ref 59] | **~NZD 5.5B – 6.5B/yr** *(~1.2% GDP baseline -> **NZD 13.5B–14.5B/yr** at **3.0% GDP**)* | **~15,000 – 16,500** *(~9k Regular + ~3k civilian + Reserves -> **~30k+** at 3% GDP)* | **Reservists** | **External Security & FX/Skill Sink:** High foreign import share $`\theta_{M,\mathrm{def}} \in \lbrack 0.55, 0.70 \rbrack`$ + `h_4`–`h_7` technical labor demand [Ref 59] |

#### Four Structural Mechanisms Governed by the `Sector 4` & `Sector 5` Ledger

1. **The Headcount-vs.-Capex Dichotomy Inside `Sector 4` (`4A` Human Care vs. `4B` Pipes & Roads):** Health, Education, and Grassroots NGOs (`Rows 4A-1 to 4A-3`) employ **~80%+ of `Sector 4`'s human workforce (~540,000+ paid workers)**, making them classic Baumol (1967 [Ref 58]) labor-intensive sectors where metropolitan housing affordability (`Q_k`) for nurses and *Kaiako* ([Document 2T](Document%202T.md)) and Ostrom (1996 [Ref 29]) community co-production govern unit delivery costs:

$$
Y_{G,k}^{\mathrm{dev}} = A_{\mathrm{poly}}(S_t) \left\lbrack \omega_G \left(H_{G,k}^{\mathrm{dev}}\right)^{\rho_g} + \left(1 - \omega_G\right) \left(L_{u,\mathrm{civic},k} + K_{\mathrm{whanau},k}\right)^{\rho_g} \right\rbrack^{\frac{1}{\rho_g}}
$$

   Conversely, Roading and Three Waters (`Rows 4B-1 & 4B-2`, including post-July 2026 *Local Water Done Well* regional water utilities such as Wellington's *Tiaki Wai*) employ relatively few direct public staff (~25,000 in network engineering/operations) yet steward **hundreds of billions of dollars in physical public capital ($`K_{G,k}`$)**—purchasing civil construction from `Sector 3` and suffering severe nonlinear failure penalties (`Reactive_BreakFix_Cost_Mult = 2.75x` in `NZ_Dunedin1972`, `2.85x` in `NZ_GUiNZ2009`, and `2.35x` in `FI_FBC1987`) when short-term budgets raid preventative maintenance (*Moa Point Crown Review*, August 2026 [Ref 36]). In `Compute_5Sector_Exergy_Equilibrium.m` and `Compute_Local_Rates_And_Infra_Dividend_Ledger.m`, `Sector 4B` gross output satisfies exact additive `SNA` conservation ($`Y_{\mathrm{S4B},t}^{\mathrm{prev}} + Y_{\mathrm{S4B},t}^{\mathrm{react}} = Y_{\mathrm{S4B},t}^{\mathrm{SNA}}`$ to `< 1e-13`) while excess deferred backlog above steady-state target (`60.0% -> 15.0%` NZ; `32.5% -> 12.0%` FI) erodes effective physical capacity delivery until `SS1 -> SS2` preventive renewal and `Crown_Local_RevShare_Sched` (`0 -> 35% -> 50%` NZ) compress reactive firefighting.
2. **The Ageing Volunteer Base Evidence (Why Universal NZ Super at Age 64/65 Anchors `Sector 4A`):** The September 2026 *JBWere / University of Waikato For-Purpose Sector Report* [Ref 30] establishes that New Zealand's non-profit sector contributes **NZD 25.8B/yr (5.7% of GDP—larger than agriculture, forestry, and fishing at 5.1%)** once **165 million annual volunteer hours (79,000 FTEs)** are counted, *yet volunteer headcount fell 24%, concentrating volunteer workload onto a shrinking, ageing cohort*. Raising the NZ Superannuation eligibility age to 70 therefore liquidates both grandmother childcare (`K_whanau`) and the unpaid volunteer co-production base $`L_{u,\mathrm{civic},k}`$ of `Sector 4A`, forcing the Crown to replace lost community capacity with 3x to 5x more expensive state remediation [Ref 26, 29, 30, 58].
3. **Internal Labor Release Within `Sector 4A` (`+65k` Reactive FTEs Freed Into Capacitating Care Without Wage Inflation):** `Sector 4A` produces both **Capacitating Investment ($`Y_{G,k}^{\mathrm{dev}}`$)** and **Reactive Remediation ($`Y_{G,k}^{\mathrm{rem}}`$, Gate 6 Exits 1, 2, and 4)** from the same domestic pool of clinical, educational, and social professionals. Compressing struggling youth launches from **22.0% to 1.5%** in `SS1 -> SS2` cuts demand for reactive hospital nights, state care, and corrections by over 75% [Ref 16, 37]—**internally releasing ~65,000 skilled `Sector 4A` FTEs** into preventative early learning, primary health, and `Sector 2` enterprises without overheating domestic wages.
4. **Why a +150% Defence Expansion (`Sector 5`: 1.2% -> 3.0% of GDP) Requires Both Exergy Transition and Human-Capital Scaling:** Because defence procurement carries a foreign import share $`\theta_{M,\mathrm{def}} \in \lbrack 0.55, 0.70 \rbrack`$ (`~NZD 4.5B–5.6B/yr` in direct new FX outflows) plus military fuel $`F_{D,t}`$ and technical `h_4`–`h_7` labor demand, an unfunded `+NZD 8.0B/yr` defence uplift sinks `SS0` welfare to **-21.69% CE**, whereas slashing `~NZD 19.5B/yr` of civilian fossil imports via Keen–Labrousse electrification (`-> ~NZD 5.5B/yr`) and expanding thriving youth launches (`23.5% -> 65.0%`) sustains the full `3.0% GDP` posture at **+14.47% CE** under the rationalized 50/50 5D Bellman steady state (`+20.19% CE` baseline 50/50; [Document 3](Document%203.md), `Table A.3`).

#### 2.5.1 Proposition `[2A-Prop-Civic1]`: Polycentric Volunteer Co-Production Gearing, SNA Input-Cost Blindness, and Asymmetric Disinvestment Sinkholes

In `Sector 4A` (`Section 2.5`), regional capacitating civic output $`Y_{G,k}^{\mathrm{dev}}`$ combines paid public/NGO staff $`H_{G,k}^{\mathrm{dev}}`$ (funded by statutory seed/operating outlay $`B_{\mathrm{seed},k} = w_k H_{G,k}^{\mathrm{dev}}`$, with GDP budget share $`s_{\mathrm{seed},k} = B_{\mathrm{seed},k} / Y_k^{\mathrm{SNA}} \ll 0.01`$) with unpaid community volunteer and extended *whānau* co-production $`U_{\mathrm{civic},k} \equiv L_{u,\mathrm{civic},k} + K_{\mathrm{whanau},k}^{\mathrm{eff}}`$ under Ostrom–Waring complementarity $`\rho_g < 0`$ ($`\sigma_g = \frac{1}{1 - \rho_g} \in (0, 1)`$) [Ref 29, 30, 47]:

$$
Y_{G,k}^{\mathrm{dev}} = A_{\mathrm{poly}}(S_t) \left\lbrack \omega_G \left(H_{G,k}^{\mathrm{dev}}\right)^{\rho_g} + \left(1 - \omega_G\right) U_{\mathrm{civic},k}^{\rho_g} \right\rbrack^{\frac{1}{\rho_g}}
$$

Suppose volunteer and *whānau* mobilization responds endogenously to physical/institutional civic venues ($`H_{G,k}^{\mathrm{dev}}`$, e.g., community halls, arts/sport coordinators, *Joiner Passport* seed grants) and statutory pension time availability $`\Phi_{\mathrm{time}}(A_{\mathrm{super}})`$ (`Section 3.3`) via $`U_{\mathrm{civic},k} = \Phi_{\mathrm{time}}(A_{\mathrm{super}}) \, \mathcal{M}(H_{G,k}^{\mathrm{dev}})`$, with crowding-in elasticity $`\zeta_{\mathrm{crowd}} = \frac{\partial \ln \mathcal{M}}{\partial \ln H_{G,k}^{\mathrm{dev}}} > 0`$. Let downstream reactive state remediation $`Y_{G,k}^{\mathrm{rem}}`$ (`Exits 1, 2, & 4`, booked at paid input cost $`B_{\mathrm{rem},k} = w_k H_{G,k}^{\mathrm{rem}}`$) satisfy $`\frac{\partial Y_{G,k}^{\mathrm{rem}}}{\partial Y_{G,k}^{\mathrm{dev}}} = -\chi_{\mathrm{prev}} < 0`$ [Ref 16, 58]. Then:

1. **Super-Unitary Polycentric Seed Gearing (`24x+` Leverage on Tiny `s_B`):** Define the paid-to-co-produced output shares $`\theta_{H,k} \in (0, 1)`$ and $`1 - \theta_{H,k}`$ inside $`Y_{G,k}^{\mathrm{dev}}`$. A marginal statutory seed expansion $`d \ln B_{\mathrm{seed},k} > 0`$ (at fixed $`w_k`$) expands real capacitating output with amplified elasticity:

$$
\frac{d \ln Y_{G,k}^{\mathrm{dev}}}{d \ln B_{\mathrm{seed},k}} = \theta_{H,k} + \left(1 - \theta_{H,k}\right) \zeta_{\mathrm{crowd}} > \theta_{H,k}
$$

   Even though `Tier 1` conventional `SNA` accounting (`Document 2C, Section 5.6`) books zero market value for $`U_{\mathrm{civic},k}`$ (`79,000 FTEs`) and scores $`B_{\mathrm{seed},k}`$ solely at paid input cost $`s_{\mathrm{seed},k}`$, the realized `Tier 3` welfare leverage ratio scales inversely with $`s_{\mathrm{seed},k}`$:

$$
\Lambda_{\mathrm{civic},k} = \frac{d Y_k^{\mathrm{eff}} / d B_{\mathrm{seed},k}}{1} = \frac{\eta_{\mathrm{dev},k}}{s_{\mathrm{seed},k}} \left\lbrack \theta_{H,k} + \left(1 - \theta_{H,k}\right) \zeta_{\mathrm{crowd}} \right\rbrack \gg 1
$$

2. **Asymmetric Retrenchment & Elder-Austerity Sinkhole (`Vote Arts` / `C29` Cuts & `A_super -> 70`):** Because $`\rho_g < 0`$ ($`\sigma_g < 1`$), paid venue coordination $`H_{G,k}^{\mathrm{dev}}`$ and unpaid volunteer/*kuia* time $`U_{\mathrm{civic},k}`$ are strict complements ($`\frac{\partial^2 Y_{G,k}^{\mathrm{dev}}}{\partial H_{G,k}^{\mathrm{dev}} \partial U_{\mathrm{civic},k}} > 0`$). Consequently:
   * **Venue Liquidation Cliff:** Cutting nominal seed grants ($`H_{G,k}^{\mathrm{dev}} \to 0`$) strands unpaid community capacity: for $`\rho_g < 0`$, $`\lim_{H_{G,k}^{\mathrm{dev}} \to 0^{+}} Y_{G,k}^{\mathrm{dev}} = 0`$ regardless of latent volunteer willingness, triggering a nonlinear jump in downstream reactive remediation outlays $`\Delta B_{\mathrm{rem},k} = w_k \chi_{\mathrm{prev}} \vert \Delta Y_{G,k}^{\mathrm{dev}} \vert \gg \vert \Delta B_{\mathrm{seed},k} \vert`$.
   * **Pension-Age Volunteer Liquidation (`A_super > 65`):** Raising the pension age ($`\partial \Phi_{\mathrm{time}} / \partial A_{\mathrm{super}} = -\eta_{\mathrm{elder}} \Phi_{\mathrm{time}} < 0`$) contracts $`U_{\mathrm{civic},k}`$ directly, lowering the marginal product of paid `Sector 4A` staff and forcing the Crown to substitute paid reactive labor $`H_{G,k}^{\mathrm{rem}}`$ at multiple times the fiscal savings.
3. **Perverse `Tier 1` `SNA` GDP Sign Inversion vs. Internal `Sector 4A` Labor Release:** When preventative expansion $`\Delta Y_{G,k}^{\mathrm{dev}} > 0`$ eliminates reactive remediation demand by $`\Delta H_{G,k}^{\mathrm{rem}} = -\chi_{\mathrm{prev}} \Delta Y_{G,k}^{\mathrm{dev}} / \varepsilon_{\mathrm{rem}}`$, holding paid public headcount fixed releases $`\vert \Delta H_{G,k}^{\mathrm{rem}} \vert - \Delta H_{G,k}^{\mathrm{dev}} > 0`$ skilled domestic workers (`~65,000 FTEs`) into capacitating care and `Sector 2` tradables without wage inflation—whereas input-cost public `SNA` accounting mechanically records the vanished prison and acute-ward payroll ($`-w_k \vert \Delta H_{G,k}^{\mathrm{rem}} \vert`$) as a contraction in government output unless audited via `Tier 2` Atkinson–Waring (`Y_AW`) or `Tier 3` `CE%`.

---

##### Proof of `[2A-Prop-Civic1]`

**Part 1 (Volunteer Crowding-In Amplification).**
Logarithmically differentiating the CES operator $`Y_{G,k}^{\mathrm{dev}}`$ at fixed $`S_t`$ and $`A_{\mathrm{super}}`$, with paid input share $`\theta_{H,k} = \omega_G \left(A_{\mathrm{poly}}(S_t) H_{G,k}^{\mathrm{dev}} / Y_{G,k}^{\mathrm{dev}}\right)^{\rho_g}`$ and volunteer share $`1 - \theta_{H,k} = (1 - \omega_G)\left(A_{\mathrm{poly}}(S_t) U_{\mathrm{civic},k} / Y_{G,k}^{\mathrm{dev}}\right)^{\rho_g}`$, gives:

$$
d \ln Y_{G,k}^{\mathrm{dev}} = \theta_{H,k} \, d \ln H_{G,k}^{\mathrm{dev}} + \left(1 - \theta_{H,k}\right) d \ln U_{\mathrm{civic},k} = \left\lbrack \theta_{H,k} + \left(1 - \theta_{H,k}\right) \zeta_{\mathrm{crowd}} \right\rbrack d \ln B_{\mathrm{seed},k}
$$

Applying `[2B-Prop-Wedge1]` with converted factor $`X_{\mathrm{civic},k} = Y_{G,k}^{\mathrm{dev}}`$ and effective conversion multiplier $`\varepsilon_{\mathrm{civic},k} = Y_{G,k}^{\mathrm{dev}} / H_{G,k}^{\mathrm{dev}}`$ yields $`1 + \frac{d \ln \varepsilon_{\mathrm{civic},k}}{d \ln B_{\mathrm{seed},k}} = \theta_{H,k} + (1 - \theta_{H,k})\zeta_{\mathrm{crowd}}`$, and dividing by the small input-cost budget weight $`s_{\mathrm{seed},k}`$ (`0.140%` `CE` on `MirrorInv2E` vs. `76.0–79.0 kFTE` volunteer labor) produces $`\Lambda_{\mathrm{civic},k} \gg 1`$ (`13.50x` rationalized 50/50 marginal `CE` leverage [`24.29x` gross] in `NZ_Dunedin1972`; `13.21x` [`24.04x` gross] in `FI_FBC1987`).

**Part 2 (Essentiality Under `rho_g < 0` and Fiscal Remediation Backfire).**
Because $`\rho_g < 0`$, as $`H_{G,k}^{\mathrm{dev}} \to 0^{+}`$ we have $`(H_{G,k}^{\mathrm{dev}})^{\rho_g} \to +\infty`$, so $`\left\lbrack \omega_G (H_{G,k}^{\mathrm{dev}})^{\rho_g} + (1 - \omega_G) U_{\mathrm{civic},k}^{\rho_g} \right\rbrack^{1/\rho_g} \le \omega_G^{1/\rho_g} H_{G,k}^{\mathrm{dev}} \to 0`$. Cross-differentiation yields:

$$
\frac{\partial^2 Y_{G,k}^{\mathrm{dev}}}{\partial H_{G,k}^{\mathrm{dev}} \partial U_{\mathrm{civic},k}} = \left(1 - \rho_g\right) \frac{\theta_{H,k}\left(1 - \theta_{H,k}\right) Y_{G,k}^{\mathrm{dev}}}{H_{G,k}^{\mathrm{dev}} U_{\mathrm{civic},k}} > 0
$$

Hence cutting either $`B_{\mathrm{seed},k}`$ (`C29`) or elder time $`\Phi_{\mathrm{time}}(A_{\mathrm{super}})`$ (`A_super -> 70`) degrades the marginal productivity of the remaining input and induces net Crown cash deterioration whenever $`w_k \chi_{\mathrm{prev}} \frac{\partial Y_{G,k}^{\mathrm{dev}}}{\partial B_{\mathrm{seed},k}} > 1`$, even though 4-year `OBEGALx` (`Lens 1`) books only the immediate savings $`-\Delta B_{\mathrm{seed},k} > 0`$ before cohort transition lags mature.

**Part 3 (`SNA` Input-Cost Distortion vs. `Y_AW` Accounting).**
Under `Tier 1` input-cost `SNA` rules (`Document 2C, Section 5.6`), `Sector 4A` value added is $`V_{4A,k}^{\mathrm{SNA}} = w_k (H_{G,k}^{\mathrm{dev}} + H_{G,k}^{\mathrm{rem}})`$. Whenever upstream prevention satisfies $`\vert \Delta H_{G,k}^{\mathrm{rem}} \vert > \Delta H_{G,k}^{\mathrm{dev}}`$, $`\Delta V_{4A,k}^{\mathrm{SNA}} < 0`$ at fixed sector boundaries despite strictly releasing $`\Delta L_{\mathrm{free},k} = \vert \Delta H_{G,k}^{\mathrm{rem}} \vert - \Delta H_{G,k}^{\mathrm{dev}} > 0`$ workers to productive sectors and strictly raising `Tier 2` Atkinson–Waring output $`\Delta Y_{k}^{\mathrm{AW}} = p_{\mathrm{shadow}} \Delta Y_{G,k}^{\mathrm{dev}} - w_k \Delta H_{G,k}^{\mathrm{rem}} > 0`$ [Ref 47, 58]. $`\mathrm{Q.E.D.}`$

---

### 2.6 Epistemic Tier Architecture & Two-Channel Analytical Surrogate Fidelity (`Eval_Policy_Surrogate_Surface.m`, `Tables 34–35`)

To ensure transparent auditability between our exact 5D dynamic-programming solvers, deterministic stock-flow accounting ledgers, and zero-install browser explorers (`igwelfare_policy_mirage_explorer.html`), `Table34_Model_Epistemic_Tier_Registry.csv` classifies every core module across three formal epistemic tiers:

1. **`TIER_1_STRUCTURAL_BELLMAN_GE` (Exact 5D / Infinite-Horizon Dynamic Programming & Spatial GE):** Comprises `ReturnFn_SpatialHH.m` (5D household Bellman return over $`(\ell, I_h, i_c, a^{\prime}, h^{\prime}; a, h, \theta_c, z, j)`$), `HumanCapital_Lifecycle_aprimeFn.m` (two-stage Cunha–Heckman CES skill transition), `Solve_Spatial_GE_Loop.m` (stationary Guvenen firm distribution $`\Gamma_k(a_f, z_f)`$, MPL wage fixed point, & Hirano–Toda $`Q_k`$, discrepancy $`\le 10^{-9}`$), `Solve_Spatial_GE_Transition.m` & `Build_Spatial_GE_SpecPath.m` (dynamic forward-Guvenen push-forward, $`\Delta t`$-invariant backward Hirano–Toda housing Euler recursion, & Two-Key MIT `SS1 -> SS2` branching, `0.00e+00` pre-unlock leak), `Compute_Policy_Composition_Batch.m` (phase-split 5D VFI + sparse Tan push-forward + $`4 \times 5`$ intergenerational fixed point, discrepancy $`\le 10^{-5}`$), `Compute_Finland_OutOfSample_Validation.m` (frozen-parameter over-identification on `FI_Peruskoulu1967 -> FI_FBC1987`, `Tables 32–33`), `Compute_Sweden_OutOfSample_Validation.m` (`SE_Grundskola1962 -> SE_SCB1987`, `Tables 48 & 48B`), and `Compute_ThreeTwin_Comparative_Ledger.m` (`Table 49`).
2. **`TIER_1B_STOCK_FLOW_ACCOUNTING` (Exact Balance-Sheet, Actuarial, & Arbitrage FOC Ledgers Anchored to Solved `Tier 1` States):** Comprises `Compute_Spatial_Transition_Path.m`, `Compute_Actuarial_Ledger.m` (`Circular 2024/15` 2% `SRTP` / 8% `SOC`), `Compute_Referee_Macro_StressTests.m` (`Table 29`), `Compute_Cohort_Incidence_And_TaxBase_Ledger.m` (`Tables 30–31`, discrepancy $`\le 10^{-12}`$), `Compute_JobCreation_And_SkillAbsorption_Ledger.m` (`Tables 27–28B`, 3-tier Katz–Murphy CES skill demand & $`K_{\mathrm{pub}}^{\eta_G}`$ frontier, discrepancy $`\le 10^{-7}`$), `Solve_Dynamic_Surplus_Portfolio_GE.m` (`Table 36`, discrepancy $`\le 10^{-12}`$), `Compute_4Sector_FlowOfFunds_Ledger.m` (`Table 46`, quadruple-entry real `SFC` closure across Households, Domestic Corporates, Consolidated Government, and Rest of World, discrepancy $`\le 10^{-12}`$), and `Compute_Fiduciary_Mandate_Scorecard.m` (`Table 47`, `M1–M4` mandate comparison).
3. **`TIER_2_CALIBRATED_SURROGATE_EMULATOR` (`Eval_Policy_Surrogate_Surface.m` & `Table 35`):** Maps any signed atomic policy vector (`C01`–`C90`, with lossless backward mapping for legacy 32-, 26-, and 18-element vectors) plus continuous 2-node datacenter conditionality dials $`(\phi_{\mathrm{DC},N}, \phi_{\mathrm{DC},S}) \in \lbrack 0, 1 \rbrack^2`$ onto a fast commutative two-channel response surface (paired with exact $`2^m`$ Shapley–Owen interaction attribution and HVDC congestion relief) anchored at the solved `Tier 1` 5D Bellman endpoints (`SS0`, `SS1`, `SS2`). Across interior and boundary policy bundles in `Table 35` (including 5-region / 2-node HVDC fidelity audits in `tests/test_ns4b_surrogate_and_fidelity.m`), the `Tier 2` response surface tracks exact `Tier 1` 5D Bellman GE welfare with **`RMSE <= 0.25 pp`** and **`R^2 >= 0.9963`**.

---

### 2.7 Endogenous Dynamic Surplus Portfolio GE Solver (`Solve_Dynamic_Surplus_Portfolio_GE.m` & `Table 36`)

Rather than treating the statutory **2050 50/50 Sovereign Surplus Protocol** ($`s_{\mathrm{debt}} = 0.50, s_{\mathrm{infra}} = 0.50`$) as an unverified heuristic, `Solve_Dynamic_Surplus_Portfolio_GE.m` endogenizes the intertemporal allocation of fiscal surpluses $`\Omega_{\mathrm{surp},t} > 0`$ across public debt retirement $`s_{\mathrm{debt},t} \in \lbrack 0, 1 \rbrack`$ and productive public-infrastructure renewal $`s_{\mathrm{infra},t} = 1 - s_{\mathrm{debt},t}`$ over a 16,275-node 3D state manifold $`\mathcal{M}_{\mathrm{port}} = \mathcal{B}_{\mathrm{debt}} \times \mathcal{D}_{\mathrm{backlog}} \times \mathcal{T}`$ (`61` sovereign debt-to-GDP nodes $`b_t = B_{\mathrm{gov},t}/Y_t`$ $`\times`$ deferred maintenance backlog nodes $`d_{\mathrm{back},t}`$ $`\times`$ `61` annual horizons $`t \in \lbrace 0, \dots, 60 \rbrace`$).

1. **Public Capital & Deferred-Maintenance Laws of Motion:** Let $`I_{\mathrm{pub},t}(s_{\mathrm{infra},t}) = I_{\mathrm{base},t} + s_{\mathrm{infra},t} \Omega_{\mathrm{surp},t}`$ denote gross `Sector 4B` public capital formation (% of GDP), subject to convex absorption/congestion waste $`\Phi_{\mathrm{cong}}(I_{\mathrm{pub},t}) = \frac{\kappa_{\mathrm{cong}}}{2} \max(0, I_{\mathrm{pub},t} - \bar{I}_{\mathrm{cap}})^2`$ when unsequenced megaproject surges exceed civil-engineering capacity $`\bar{I}_{\mathrm{cap}}`$:

$$
K_{\mathrm{pub},t+1} = \left(1 - \delta_{G}\left(d_{\mathrm{back},t}\right)\right) K_{\mathrm{pub},t} + \left\lbrack I_{\mathrm{pub},t}\left(s_{\mathrm{infra},t}\right) - \Phi_{\mathrm{cong}}\left(I_{\mathrm{pub},t}\right) \right\rbrack Y_t, \qquad b_{t+1} = \frac{1 + r_{\mathrm{gov}}\left(b_t\right)}{1 + g_t} b_t - s_{\mathrm{debt},t} \Omega_{\mathrm{surp},t}
$$

2. **Safeguarded Newton + Kuhn–Tucker Simplex First-Order Conditions (`resid = 9.99e-16`):** Along the Barro (1990) / Aschauer (1989) public-capital production frontier $`Y_t \propto K_{\mathrm{pub},t}^{\eta_G}`$ coupled with convex Moa-Point-style deferred-renewal failure hazard $`\mathcal{H}_{\mathrm{fail}}(d_{\mathrm{back},t})`$ and Schmitt-Grohé & Uribe sovereign debt-spread elasticity $`r_{\mathrm{gov}}^{\prime}(b_t) > 0`$, the marginal social return to infrastructure renewal $`R_{\mathrm{infra}}(s_{\mathrm{infra},t}; b_t, d_{\mathrm{back},t})`$ and marginal sovereign debt-sinking return $`R_{\mathrm{debt}}(1 - s_{\mathrm{infra},t}; b_t)`$ satisfy the Kuhn–Tucker arbitrage system:

$$
\mathcal{F}\left(s_{\mathrm{infra},t}^{\ast}\right) \equiv R_{\mathrm{infra}}\left(s_{\mathrm{infra},t}^{\ast}; b_t, d_{\mathrm{back},t}\right) - R_{\mathrm{debt}}\left(1 - s_{\mathrm{infra},t}^{\ast}; b_t\right) + \mu_{0,t} - \mu_{1,t} = 0
$$

$$
0 \le s_{\mathrm{infra},t}^{\ast} \le 1, \qquad \mu_{0,t} \ge 0, \quad \mu_{1,t} \ge 0, \qquad \mu_{0,t} s_{\mathrm{infra},t}^{\ast} = 0, \qquad \mu_{1,t}\left(1 - s_{\mathrm{infra},t}^{\ast}\right) = 0
$$

   Vectorized safeguarded Newton iteration across all 16,275 nodes converges to machine precision ($`\Vert \mathcal{F} \Vert_{\infty} = 9.99 \times 10^{-16}`$) and establishes a sharp institutional contrast across our two empirical twins (`Table 36`):
   * **New Zealand (`NZ_Dunedin1972` — Moderate `42.0%` Debt, Severe `60.0%` Renewal Backlog):** At $`t = 0`$, $`R_{\mathrm{infra}}(1) = 9.95\% > R_{\mathrm{debt}}(0) = 7.05\%`$ (`Table 36`), binding the upper Kuhn–Tucker boundary ($`s_{\mathrm{infra},t}^{\ast} = 100\%`$) over Years 0–11 to clear critical water/grid renewal backlogs before converging to an interior steady-state portfolio average of **`s_infra* = 55.2%` / `s_debt* = 44.8%`** (`I_pub* = 6.57%` GDP). Crucially, New Zealand's statutory **50/50 rule** captures within **`+0.098 pp` CE** of this unconstrained dynamic GE optimum while legally preventing wasteful `9.6%` GDP megaproject blowouts (`-5.07% CE` in `Table 27`).
   * **Finland (`FI_FBC1987` — High `84.5%` EDP Debt, Lower `32.5%` Renewal Backlog):** At $`t = 0`$, steep sovereign spread convexity above the 60% EU Stability and Growth Pact (`SGP`) threshold pushes $`R_{\mathrm{debt}}(1) = 10.19\% > R_{\mathrm{infra}}(0) = 9.20\%`$, binding the opposite corner ($`s_{\mathrm{debt},t}^{\ast} = 100\%`$) in Years 0–4 before interior equilibration (`R_infra = R_debt = 10.30%` at Year 5). Across the 60-year horizon, Finland's optimal allocation is **`s_debt* = 81.0%` / `s_infra* = 19.0%`**, retiring general-government debt to **`56.8%` of GDP** (safely below the `60%` `SGP` ceiling, whereas a naive `50/50` rule leaves Year-60 debt at `68.5%` GDP).


---

### Navigation to Part B & Companion Volumes
* **Continue to [Document 2B (Sections 3–4)](Document%202B.md):** *Part B — Canonical 5D Finite-Horizon Household Problem Across Aspects 1–3 (`ReturnFn_SpatialHH.m`, `HumanCapital_Lifecycle_aprimeFn.m`) and GPU-Vectorized $`5 \times 6`$ (IIA $`4 \times 5`$ Rollup) Intergenerational & Spatial Migration Operators.*
* **Continue to [Document 2C (Sections 5–6)](Document%202C.md) & [Document 2D (Section 7)](Document%202D.md):** *Parts C–D — 6-Gate Fiscal Sankey, 2050 Debt-Sinking Protocol, SMM Calibration, Transition Dynamics, 11-Layer Attribution, & Referee Defense Ledgers (`Tables 27–36`).*
* **Front Door & Master Index:** [Document 2](Document%202.md) | **Frontier Volumes (`[E3–E4]`):** [Document 2T (`Sections T1–T8`)](Document%202T.md) · [Document 2R (`§1–7`)](Document%202R.md) · [Document 2W (`§1–7`)](Document%202W.md) | **Practice & Constitutional Synthesis:** [Document 4](Document%204.md) · [Document 5](Document%205.md)
