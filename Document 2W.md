# Technical Specification: `1 + 3 + 1` Five-Ring Wellbeing Tomography and Policy-to-Wellbeing Observation Bridge

**Document 2W: Read-Only Downstream Operator Architecture, Epistemic Nullspace Isolation, Functorial `4 <-> 5 -> 8` Spatial Conservation, Eigenvector Orthogonality, and Out-of-Sample Finnish Twin Parity**

**Author:** Michael Tiemann (`mdtiemann@gmail.com`)  
**Date:** December 2026 | **Code & Replication Repository:** [github.com/MichaelTiemann/IGWelfare](https://github.com/MichaelTiemann/IGWelfare)

**Companion Suite Navigation:** *Frontier `[E3–E4]` Triad:* [Document 2T (Thick vs. Thin Numbers)](./Document%202T.md) | [Document 2R (Resilience & Shock Physics)](./Document%202R.md) | `Document 2W` (Five-Ring Wellbeing Tomography) · *`[E1–E2]` Scientific Core:* [Document 2 (MONIAC to Tomography & Master Index)](./Document%202.md) & [Document 2A](./Document%202A.md)–[Document 2G](./Document%202G.md) · *Practice/Governance Bridges:* [Document 3 (Supermodularity & GDP Bridge)](./Document%203.md) | [Document 4 (Fiscal Practice Paradigm)](./Document%204.md) | [Document 5 (Fiduciary Stewardship)](./Document%205.md) · *Practitioner Suite:* [Document 1A](./Document%201A.md), [Document 1E (Civic Capacity)](./Document%201E.md), [Document 1G (All-Hazards Resilience)](./Document%201G.md), [Document 1H (Wellbeing Monograph)](./Document%201H.md), & [Document 1I (Compounding Capability)](./Document%201I.md)

**Disclaimer:** No people nor organizations mentioned herein have endorsed this work unless stated otherwise. This is the work of the author, and all errors and omissions are his alone.

> **Epistemic Scope & Invitation to Academic Review (Frontier `[E3]` Observation Synthesis & `[E4]` Deliberative Boundary):** `Document 2W` completes the frontier technical triad of `IGWelfare` alongside [Document 2T](./Document%202T.md) and [Document 2R](./Document%202R.md). Its underlying accounting, spatial-conservation, and core dynamic-programming contracts—`0-ULP` read-only downstream isolation, `1.0x` Bellman state-space preservation, `< 1e-14` functorial `4 <-> 5 -> 8` rollups, and `19/19` frozen-parameter macroeconomic register validation across `NZ x FI x SE` ([Document 2A](./Document%202A.md)–[Document 2G](./Document%202G.md))—rest squarely inside the locked **`[E1 + E2]` evidentiary bedrock**. Building atop that bedrock, `Document 2W` deliberately pushes farther across disciplines than a single-domain wellbeing paper: uniting five incommensurable accounting rings into a sparse `76 x 28` link-space observation operator (**`[E3]` multi-plane tomography synthesis**, validated out of sample with `0-ULP` frozen loadings against Finland's `70/76` register series) while fencing off `13` unmodeled cultural, equity, and democratic domains (`ker(H) = NaN`) for explicit handoff to *Matakahi*, Material-Flow Accounting, and deliberative governance (**`[E4]` institutional boundary provocation**). Every YAML weight, literal-audit test, and cross-national comparison table is published in open-source code to invite wellbeing economists, official statistical agencies, public-finance auditors, and Nordic register researchers into peer review, falsification, and third-twin (`SE_SCB1987`) collaboration. For the operational fiscal-practice synthesis, see [Document 4](./Document%204.md); for constitutional stewardship and the `[E1 + E2]` fiduciary firewall, see [Document 5](./Document%205.md).

---

## Executive Summary & Broad-Circulation Abstract

*A formal mathematical and computational specification for Quantitative Macroeconomists, Official Statistical Agencies, Public-Finance Auditors, Wellbeing Economists, and Replication Referees*

> **Before You Dive In (Premise & Goal — Multi-Modal Wellbeing Without State-Space Bloat or Shadow-Price Fabrication):**
> * **What we presume you already accept:** You are familiar with `IGWelfare`'s micro-founded Overlapping Generations (`OLG`) dynamic-programming core ([Document 2A](./Document%202A.md), [Document 2C](./Document%202C.md)), `3 + 1` native-unit Four-Ring Multi-Modal Tomography ([Document 2T](./Document%202T.md)), and the five absorptive slack stocks `S_1..S_5` ([Document 2R](./Document%202R.md)).
> * **What this document delivers:** The formal operator equations, conservation proofs, declarative schema rules, and cross-national validation benchmarks for the `wellbeing-projection` suite (`Tables 44, 44B, & 44C` and `A3_landscape` figures across `NZ_Dunedin1972`, `NZ_GUiNZ2009`, `FI_FBC1987`, and `FI_Peruskoulu1967`). We prove how 28 physical and general-equilibrium channels organized in a bordered `1 + 3 + 1` Five-Ring architecture project onto 76 *Ngā Tūtohu Aotearoa* wellbeing indicators across 18 domains while keeping core Tier-1 and Tier-2 equilibrium policies `0-ULP` invariant and fencing off 13 unmodeled nullspace indicators (`ker(H) = NaN`) against arbitrary shadow pricing.
> * **Clear-water routing:** Need the public policy, `WEAll Aotearoa`, `OBEGAL` mirage, and Stats NZ vs. Finland synthesis? Start with [Document 1H](./Document%201H.md). Need the all-hazards shock and resilience equations feeding Ring 5? See [Document 2R](./Document%202R.md). Need the Four-Ring physical time, nature, and recombinant innovation algebra feeding Rings 2–4? See [Document 2T](./Document%202T.md). Need the operational fiscal-practice paradigm for Treasury and advisory teams? Go to [Document 4](./Document%204.md). Need the constitutional `[E1 + E2]` fiduciary firewall? See [Document 5](./Document%205.md).

**Document 2W** specifies the formal contracts implemented across [`profiles/NZ_Dunedin1972/wellbeing/nz_wellbeing_projection.yaml`](./profiles/NZ_Dunedin1972/wellbeing/nz_wellbeing_projection.yaml), [`profiles/FI_FBC1987/wellbeing/fi_wellbeing_projection.yaml`](./profiles/FI_FBC1987/wellbeing/fi_wellbeing_projection.yaml), `src/data/Load_Wellbeing_Projection_Spec.m`, `src/ledgers/Compute_Wellbeing_Projection_Ledger.m`, `src/ledgers/Compute_Wellbeing_Spatial_Rollup.m`, `src/ledgers/Project_Policy_To_Wellbeing.m`, `src/ledgers/Build_Policy_Wellbeing_Comparison_Ledger.m`, `plots/tomography_and_validation/Plot_Wellbeing_Tomography_Summary.m`, and `plots/tomography_and_validation/Plot_Policy_Wellbeing_Vs_Silos.m`.

Five engineering invariants govern the implementation across MATLAB R2026b and GNU Octave (`107/107` automated regression suites):

1. **Read-Only Downstream Observation & `1.0x` Bellman State-Space Preservation:** Wellbeing tomography acts strictly as a post-equilibrium observation operator $`H : \mathbb{R}^{28} \to \mathbb{R}^{76}`$ (`Enable_Tomography_Feedback = false` by default). Evaluating any policy vector mutates caller `Params` and solved 5D/7D/8D Bellman value and policy arrays (`[61, 7, 9, 7] = 26,901` states per age-region slice; `726,327` states across `J = 27` cohorts at `dt = 3`) by `0 ULP`.
2. **Three-Tier Epistemic Partition (`30 / 33 / 13`) & Hard `ker(H) = NaN` Guard:** The `76` indicators partition disjointly into **30 Tier A** direct model/satellite observables, **33 Tier B** block-sparse multi-plane link projections, and **13 Tier C** observation-nullspace indicators ($`\mathcal{I}_C = \ker H`$). Load-time validation throws `IGWelfare:ShadowPriceViolation` on any non-null baseline or non-zero loading in $`\mathcal{I}_C`$.
3. **Ring 1 vs. Ring 5 Eigenvector Orthogonality & Exact 5-Plane Link Closure (`< 1e-14`):** Disjoint partitioning of the `28` source channels across `Asset` (`8`), `Time` (`5`), `Nature` (`4`), `Innovation` (`6`), and `Resilience` (`5`) decomposes link-space shifts additively to `< 1e-14` residual—routing static-`SS0` micro-OLG welfare (`Direct_Reg_CE_4x1`) into Ring 1 while isolating sovereign `LTFM` debt-closure headroom (`Debt_2065_PctGDP`) inside Ring 5.
4. **Functorial `4 <-> 5` Rural Split & Newton Jensen-Centered `5 -> 8` Spatial Conservation (`< 1e-14`):** A 12-step vectorized Newton solver centers regional baseline curvature across `logit` and `scale10` links at load time, while a left-invertible `Rural_North` / `Rural_South` disaggregation operator preserves `Rural_North + Rural_South = Rural`, `Rural + Urban = National`, and `5 -> 4 -> National` outcome rollups to `< 1e-14` scale-normalized relative precision (`~1.3e-16` to `2.2e-16` realized).
5. **Declarative Zero-Magic-Number Ownership & Frozen Out-of-Sample Finnish Parity:** All `72` (NZ) / `74` (FI) conversion constants reside in YAML `Policy_Bridge_Config` blocks audited by automated comment-stripped float-literal scanners in unit tests. Applying the `[76 x 28]` `P_Loadings` matrix and all `26` non-currency physical channel scales `0-ULP` frozen onto Finland (`FI_FBC1987`, where `70/76` indicators are directly observed in `Tilastokeskus`, `THL`, and `SYKE` registers) validates shock buffering and policy rank reversals out of sample.

---

## 1. Architectural Invariants, `1 + 3 + 1` Geometry, and Four-Gate Structural Admission

### 1.1 Read-Only Downstream Observation Contract

A recurrent failure mode in "wellbeing macroeconomics" is embedding dashboard weights directly inside household utility functions or expanding dynamic-programming Markov grids to carry subjective and ecological sub-states. Doing so introduces two fatal defects: exponential Kronecker state-space blow-up and Lucas-critique contamination of core savings, labor, migration, and firm-investment policies whenever a statistical agency revises an indicator weight.

`IGWelfare` enforces a strict one-way directed acyclic graph (`Core Solvers & Physical Satellites -> 28 Canonical Channels -> Link-Space Operator H`). For any caller parameter struct $`\Theta`$, policy commitment dial vector $`\mathbf{u} \in \mathbb{R}^{M_{\mathrm{cat}}}`$, and solved core equilibrium state $`\mathcal{E}(\Theta, \mathbf{u})`$:

$$
\mathrm{isequaln}\left(\Theta_{\mathrm{post}}, \Theta_{\mathrm{pre}}\right) = \mathrm{true}, \qquad \frac{\partial \mathcal{E}(\Theta, \mathbf{u})}{\partial P_{i,m}} \equiv 0 \quad \forall (i, m) \in \lbrace 1, \dots, 76 \rbrace \times \lbrace 1, \dots, 28 \rbrace
$$

Consequently, disputing or perturbing any loading $`P_{i,m}`$ in `P_Loadings` reduces sensitivity analysis to an $`O(1)`$ CPU matrix multiply (`[76 x 28] * [28 x 5]`) requiring zero Value Function Iteration (`VFI`) re-solves.

### 1.2 The Bordered `1 + 3 + 1` Five-Ring Geometry and Rejected Design Alternatives

Rather than treating `76` indicators or `5` capitals as a flat unstructured list, the bridge mirrors the physical causal structure of the economy through **bordered `1 + 3 + 1` Five-Ring Tomography**:

* **The `1` Core (`Ring 1 — Priced Asset, Fiscal, Income, Inequality, & Housing Sheet`, Channels `01..08`):** Captures market-priced OLG household and spatial general-equilibrium outcomes (`ce_welfare_pct`, `y_hh_median_real`, 28-stratum Lorenz `gini_disp`, `net_worth_median`, `dep17_hardship_share`, `ahc_squeeze_share`, `q_housing_to_inc`, and `uagc_q1_ahc_share`). Conventional budget scoring (`Silo L1` 4-year `OBEGAL` cash and `Silo L2` 25-year fiscal/asset `PV25`) observes almost exclusively inside this inner ring.
* **The `+3` Non-Market Co-Production Triad (`Rings 2–4`, Channels `09..23`):**
  * **`Ring 2 — Activity-Time` (`Channels 09..13`):** Governed by Marilyn Waring (1988) [Ref 47, Ref 71] `168.0 hr/wk` physical time conservation (`waring_unpaid_fte`, `kuia_care_dividend`, `leisure_hrs_wk`, thick-tail `work_life_strain`, and `parent_enrichment_hrs` net of conscripted care and school-run chauffeur drag).
  * **`Ring 3 — Biophysical Nature & Exergy` (`Channels 14..17`):** Governed by `UN SEEA-EA` (2021) [Ref 74] four-dimension ecosystem condition (`Biodiversity`, `Water_Sponge`, `Canopy_Shade`, `Soil_Carbon`) coupled to Ring 2 via a 3-pass vectorized Gauss-Seidel loop, clean end-use exergy (`exergy_clean_share`, `fossil_import_mult`), catchment slack (`s2_basin_slack`), and ecological transition deferral amplified by telemetry blindness (`h7_eco_deferral`).
  * **`Ring 4 — Human Capability, Civic Commons, & Recombinant Innovation` (`Channels 18..23`):** Governed by Cunha, Heckman, & Schennach (2010) [Ref 11] dual-gate skill formation (`h_struggling_share`, `h_thriving_share`, `ece_gate1_yield`, `mentoring_gate2_yield`), Weitzman recombinant `z_h` enterprise capacity (`zh_builder_share`), and grassroots civic club participation (`joiner_civic_index`).
* **The `+1` Boundary Slack Absorber (`Ring 5 — Systemic Resilience & Adverse-Exit Hazards`, Channels `24..28`, paired with `S_2` in Channel `16`):** Tracks distance from Baqaee & Farhi (2019) [Ref 9] queueing cliffs and longitudinal cohort-scarring exits (`s1_trunk_integrity`, `s3_clinical_slack`, `s5_balance_headroom`, `exit12_child_distress`, and `exit4_acc_ocl_rate`).

**Inertial Telemetry Analogy — Gimbal Lock, $`1 + 3`$ Quaternion Attitude, and the Lagrangian Stern-Kick:** Mechanically, the `1 + 3 + 1` architecture mirrors a **gimbaled marine gyroscope**: `1` high-momentum rotor core (`Ring 1` priced assets), `+3` mutually orthogonal gimbal rings (`Rings 2–4`: `Time`, `Nature`, `Innovation`), and `+1` damped shock-absorbing binnacle (`Ring 5` slack `S_1..S_5`). Extending Phillips's (1950, 1954) [Ref 65] single-fluid closed-loop hydraulic/`PID` feedback precursor ([Document 2 (MONIAC to Tomography)](./Document%202.md)) to multi-modal state spaces exposes a direct analogue of topological **gimbal lock** (Stuelpnagel, 1964; Magnus, Pijls, & Sentana, 2021 [Ref 65]). Just as a minimal 3-angle Euler chart on $`SO(3)`$ drops Jacobian rank when rings align coplanarly—losing a physical degree of freedom into a nullspace—collapsing five native-unit modalities onto a 1D shadow-dollar scalar drops zero-cash environmental sensor cuts (`-C31`) and active-transport/civic synergies (`+C32 +C29`) into the valuation nullspace, producing a zero that means "nothing to see here" rather than "no real change." Hamilton's $`1 + 3`$ unit-quaternion lift, $`q = q_0 + q_1 \mathbf{i} + q_2 \mathbf{j} + q_3 \mathbf{k} \in S^3`$ (`1` scalar core plus `3` orthogonal generators under unit-norm conservation), eliminates that coordinate singularity while making non-commutativity ($`q_A q_B \neq q_B q_A`$, analogous to our Topkis/`BCH` policy commutators [Ref 60]) explicit. Likewise, in the Euler–Lagrange equations of an underactuated hydrofoiling vessel steered by an aft trim-tab ([Document 2E §8](./Document%202E.md)), a starboard rudder input kicks the 1D lateral center-of-mass coordinate (`OBEGAL` cash) transiently *port* during Years 1–4 even as the multi-axis attitude state rotates monotonically toward the target heading from Day 1.
#### Table 2W.1 — Summary of Core Architectural Decisions and Rejected Design Alternatives

*Architectural trade-offs evaluated during design and verification of the `wellbeing-projection` branch across New Zealand and Finland twins:*

| Architectural Dimension | Adopted Specification on `wellbeing-projection` | Rejected Alternative | Technical & Epistemic Failure Mode of Rejected Alternative |
| :--- | :--- | :--- | :--- |
| **State-Space Coupling** | Read-only downstream operator $`H(\mathbf{u})`$ over `28` solved 5-ring observables (`1.0x` `[61, 7, 9, 7]` Bellman grid). | Appending civic, ecological, or subjective grids directly to VFI Markov states. | Exponential Kronecker memory/runtime blow-up [Ref 88] and coupling of Tier-1 household Bellman policies to dashboard weights. |
| **Valuation vs. Native Units** | Native physical accounting units mapped into dimensionless link space (`identity`, `logit`, `scale10`) with `13` `ker(H)` rows set to `NaN`. | Monetizing all `76` indicators into a single `CBAx` shadow-dollar scalar or imputing `Tier C` from GDP. | Triggers the **Shadow-Price Projection Trap**: collapses orthogonal planes so cash gains mask ecological/civic liquidation and fabricates prices on unmodeled domains. |
| **Policy-to-Channel Routing** | Pure upstream routing through `Compose_Policy_Bundle`, `Eval_Policy_Surrogate_Surface`, and `Project_FourRing_Tomography` (`0` `.m` magic numbers). | Hand-authoring a `[40 x 28]` reduced-form impact matrix or routing policies through a 2-scalar (`OBEGAL`, `CE%`) bottleneck. | Reduced-form matrices bypass `168.0 hr/wk` closure and Topkis (1998) [Ref 60] cross-partials; a 2-scalar bottleneck collapses policies to rank-2 rescalings, erasing `Rural` vs. `Large` spatial inversions. |
| **Ring 1 / Ring 5 Orthogonality** | Routes `Surr.Direct_Reg_CE_4x1` (static-`SS0` OLG welfare) to Channel `01` and `-Surr.Debt_2065_PctGDP / 100` to Channel `26`. | Feeding `Surr.Implied_Reg_CE_4x1` (`Direct_OLG + Macro_Debt_Closure`) into Channel `01`. | Mixes sovereign `LTFM` debt-closure eigenvectors across Ring 1 (`Asset`) and Ring 5 (`Resilience`), double-counting debt closure on cross-ring rows such as `SUBJ_05`. |
| **Cross-Twin Channel Scaling** | Freezes `[76 x 28]` `P_Loadings` and all `26` non-currency physical `Channel_Scale_28` denominators `0-ULP` across NZ and FI (`kCurr` adjusted only on Channels `02, 04`). | Narrowing Finland's physical denominators (`dep17_hardship_share: 0.04` vs. NZ `0.06`) to match lower Finnish baseline prevalence. | Confounds genuine institutional shock buffering with denominator rescaling by artificially inflating normalized shifts $`\Delta \tilde{x}_m = \Delta x_m / s_m`$. |
| **Finnish Register Anchor** | Anchors `fi_wellbeing_projection.yaml` to contemporaneous 2023–2025 registers on `FI_FBC1987` with bidirectional `Inherits_From` lookup for `FI_Peruskoulu1967`. | Anchoring the primary Finnish wellbeing spec to `1967` pre-*Peruskoulu* baselines (`16.5%` Helsinki share vs. `28.7%` modern). | Half of Finland's `70` observed register series did not exist in `1967` (forcing synthetic back-casting), and `1967` spatial weights conflict with `FI_FBC1987/regions_5reg.csv`. |

### 1.3 Four-Gate Structural Admission Criterion for Future Tier-1 / Tier-2 Feedback

While `Enable_Tomography_Feedback` defaults to `false`, the architecture codifies a strict **Four-Gate Admission Criterion** governing when any outer-ring physical channel qualifies for opt-in promotion into active two-way Tier-1/Tier-2 equilibrium feedback:

1. **International Statistical Standard:** Grounded in a formal international accounting framework (`UN SNA`, `UN ICATUS / HETUS` time-use accounting, `UN SEEA-EA` ecosystem accounting, `WHO / BODE3` lifetables, or `EU-SILC / HES` material-hardship conventions).
2. **Harmonized Dual-Twin Observability:** Empirically observed in longitudinal or administrative registers across both New Zealand (`Stats NZ` `GSS`/`HES`/`TUS`/`IDI`, `Dunedin1972`, `GUiNZ2009`) and Finland (`Tilastokeskus` `FOLK`/`TUS`/`EU-SILC`, `THL Sotkanet` / *Kouluterveyskysely*, `SYKE`, `FBC1987`) so out-of-sample over-identification remains intact.
3. **Hard Conservation or Stock-Flow Identity:** Governed by an exact boundary or conservation constraint (`168.0 hr/wk` weekly human time, $`\lbrack 0, 1 \rbrack^4`$ bounded ecosystem condition, household LVR/budget constraints, or column-stochastic cohort mass conservation).
4. **Principal-Submatrix Boolean Collapse:** Controlled by an explicit boolean gate (`Enable_Time_Feedback`, `Enable_Nature_Feedback`, `Enable_Innovation_Feedback`, `Enable_Resilience`) that collapses outgoing multipliers to `1.0` and additive shifters to `0.0` (`0-ULP` baseline parity) whenever switched off.

**Cross-Suite Vocabulary Crosswalk (Model Tiers `1–4` vs. National-Accounts Tiers `1–3` vs. Wellbeing Tiers `A–C`):** Because three distinct literatures use the word *Tier* inside `IGWelfare`, the table below fixes their exact correspondence alongside the `[E1–E4]` epistemic firewall in [Document 4 (§2.1)](./Document%204.md) and [Document 5](./Document%205.md):

| Model Epistemic Tier ([Doc 2G §1](./Document%202G.md)) | National-Accounts Scorecard (`Compute_ThreeTier_*`) | Wellbeing Observation Tier (`Tables 44–44C`) | Chart & Ledger Band ([Doc 4 §2.1](./Document%204.md) / [Doc 5](./Document%205.md)) |
| :--- | :--- | :--- | :--- |
| **Tier 1** (Micro-Solved OLG Core) & **Tier 2** (GE, Actuarial, `BODE3`, Statutory Sidecars) | **NA Tier 1** (`Y_SNA` GDP) & **NA Tier 3** (Household `CE%` Welfare) | **`Tier A`** (`30` direct structural & register observables) | **`[E1 + E2]` Bedrock** (`E1` statutory/accounting identities & `E2` calibrated structural equilibrium) |
| **Tier 3** (Native-Unit Time, `SEEA` Nature, Exergy, & Exception-Gated Shock/Hysteresis Satellites) | **NA Tier 2** (`Y_AW` Atkinson–Waring Unpaid Care & Public-Quality Satellite) | **`Tier B`** (`33` domain-preserving `logit`/`scale10` multi-ring projections) | **`[E2]` / `[E3]` Frontier** (Conservation-disciplined satellites & cross-ring / sensor-noise synthesis) |
| **Tier 4** (Political-Economy Clearinghouse ABM & Cross-Domain Policy Synthesis) | *Downstream of National Accounts* | **`Tier C`** (`13` `ker(H) = NaN` nullspace domains handed off to *Matakahi*, `MFA`, & Assemblies) | **`[E4]` Institutional Boundary** (Deliberative governance & `15/15` clearinghouse; `NaN` on `ker(H)`) |

---

## 2. Upstream Policy Composition, `Source_Channels_28` Extraction, and Eigenvector Orthogonality

### 2.1 Signed Policy Composition, `vfi_only` Hazard Propagation, and Static Literal Audits

Given a profile commitment catalog of $`M_{\mathrm{cat}}`$ statutory instruments (`C01..C90`, spanning `40` micro-channels in `commitment_channel_impacts.csv`), `Compose_Policy_Bundle.m` resolves any named bundle in `policy_bundles.yaml`, shorthand alias (`1D`, `1H`, `1I`, `5A`, `5B`), signed expression (`+C26`, `-C29`, `+C32 +C29`), or raw dial vector $`\mathbf{u} \in \mathbb{R}^{M_{\mathrm{cat}}}`$ into effective dials:

$$
u_{\mathrm{eff},c} =
\begin{cases}
s_{\mathrm{core13}} \, u_c, & \text{if } \mathrm{PassThrough\_Regime}(c) = \mathrm{core13} \\
s_{\mathrm{direct}} \, u_c, & \text{otherwise}
\end{cases}
$$

where `Default_Core13_PassThrough` ($`s_{\mathrm{core13}} = 0.5915`$ when unscaled; $`s_{\mathrm{direct}} = 1.0`$) applies symmetrically and sign-branched catalog rows (`Sign_Branch` $`\in \lbrace \mathrm{signed}, \mathrm{pos}, \mathrm{neg} \rbrace`$) preserve empirical two-sided hysteresis—such as grassroots club closure (`C29 = -1`) inflicting rapid volunteer loss and metro youth psychosocial hazard spikes (`lam_psy_mult`) relative to steady-state capitation. Crucially, `Compose_Policy_Bundle` populates `P.lambda_psy` and `P.psi_club_buffer` directly from `Engine_Scope == 'vfi_only'` rows so non-fiscal psychosocial and civic-buffer shocks propagate into `Project_Policy_To_Wellbeing.m` without requiring a multi-minute 5D/8D Bellman transition solve on every comparative sweep.

To enforce declarative ownership, every unit-conversion constant, convex weight, elasticity, and mirage classification threshold resides in `Policy_Bridge_Config` inside each jurisdiction's wellbeing YAML (`72` keys in `nz_wellbeing_projection.yaml`; `74` keys in `fi_wellbeing_projection.yaml`, which explicitly declares `m_mentor_ss0: 0.150` and `debt_init_cpb_ss0: 0.405` to bridge `Compose_Policy_Bundle.m`'s non-NZ baseline accumulator). Automated comment-stripped regex scanners in `test_policy_wellbeing_bridge.m` and `test_policy_wellbeing_comparison_ledger.m` verify that `Project_Policy_To_Wellbeing.m`, `Compute_Wellbeing_Projection_Ledger.m`, and `Build_Policy_Wellbeing_Comparison_Ledger.m` contain zero floating-point literals outside algebraic identities and numerical tolerances (`0.0`, `1.0`, `10.0`, `100.0`, `1e-6` through `1e-14`).

### 2.2 Standardized `[28 x 4]` Physical Extraction and Discrete 28-Stratum Lorenz Gini

For any policy specification $`\mathbf{u}`$, `Project_Policy_To_Wellbeing.m` evaluates the identical physical channel extractor $`\mathbf{X}(\cdot) \in \mathbb{R}^{28 \times 4}`$ across the four canonical macro-regions (`[Rural, Small, Large, Primate]`, where `Primate` is `Auckland` in `NZ_*` and `Helsinki` in `FI_*`) on both the cached `baseline_2023` (`SS0`, $`\mathbf{u} = \mathbf{0}`$) state and the target policy state, normalizing pure differences by the strictly positive YAML scale vector $`\mathbf{s} \in \mathbb{R}_{++}^{28}`$ (`Spec.Channel_Scale_28`):

$$
\Delta \tilde{\mathbf{X}}_4(\mathbf{u}) = \left( \mathbf{X}(\mathbf{u}) - \mathbf{X}(\mathbf{0}) \right) \oslash \left( \mathbf{s} \, \mathbf{1}_4^{\top} \right), \qquad \max_{m, r} \left\vert \Delta \tilde{X}_{4, m, r}(\mathbf{0}) \right\vert < 10^{-15}
$$

Within `Channel 03` (`gini_disp`), rather than imposing reduced-form tax elasticities, regional disposable-income inequality is integrated directly from the discrete Lorenz curve across `28` household strata (`4` wealth quartiles $`\times`$ `7` Rouwenhorst log-productivity states $`z_k = \exp(0.285 \, k)`$ for $`k \in \lbrace -3, \dots, 3 \rbrace`$) weighted by `Tomo.State_Policy.W_Rx28` (contracted from a solved 5D `Opts.StationaryDist` when supplied, or evaluated on the analytical comonotonic density):

$$
G_r = 1 - \sum_{q=1}^{28} w_{r,(q)} \left( C_{r,(q-1)} + C_{r,(q)} \right), \qquad C_{r,(q)} = \frac{\sum_{j=1}^{q} w_{r,(j)} \, y_{r,(j)}}{\sum_{j=1}^{28} w_{r,(j)} \, y_{r,(j)}}, \qquad C_{r,(0)} = 0
$$

#### Table 2W.2 — Bordered `1 + 3 + 1` Ring Partition and Upstream Physical Extraction Contract (`Source_Channels_28`)

*Full per-channel scales, `ss1_dx` / `ss2_dx` vectors, and regional incidence weights are declared in [`nz_wellbeing_projection.yaml`](./profiles/NZ_Dunedin1972/wellbeing/nz_wellbeing_projection.yaml) and [`fi_wellbeing_projection.yaml`](./profiles/FI_FBC1987/wellbeing/fi_wellbeing_projection.yaml):*

| Ring & Plane (`1 + 3 + 1`) | Channel Indices & Keys (`M = 28`) | Upstream Solver & Satellite Origin (`extract_channel_levels_28x4`) | Scale Convention (`NZ` vs. `FI`) |
| :--- | :--- | :--- | :--- |
| **`Ring 1` (`1` Core): `Asset`** | `01` `ce_welfare_pct`, `02` `y_hh_median_real`, `03` `gini_disp`, `04` `net_worth_median`, `05` `dep17_hardship_share`, `06` `ahc_squeeze_share`, `07` `q_housing_to_inc`, `08` `uagc_q1_ahc_share` | `Surr.Direct_Reg_CE_4x1` (or `Opts.Solved_Reg_CE_4x1`), regional net wages + `Transfer_Geo` less `gbar`/`ebar`, 28-stratum Lorenz `G_r`, `YouthGrant` + home-equity entry barrier, `Q_reg / w_reg`, and local rates `mu_maint` / `UAGC` burden. | `6` dimensionless/ratio scales frozen `0-ULP`; `02` (`25.0 kNZD` / `28.0 kEUR`) & `04` (`100.0 kNZD` / `95.0 kEUR`) match `ECON_05`/`10`. |
| **`Ring 2` (`+3` Triad): `Time`** | `09` `waring_unpaid_fte`, `10` `kuia_care_dividend`, `11` `leisure_hrs_wk`, `12` `work_life_strain`, `13` `parent_enrichment_hrs` | `Project_FourRing_Tomography.m` (`168.0 hr/wk` closure across `4 x 28` strata): voluntary civic/nature + *kuia* `kFTE`, `K_whanau / K_whanau_base`, effective `tau_self` hours, thick-tail burnout share, and conscripted-care + school-run chauffeur relief. | All `5` physical scales (`25.0 kFTE`, `0.08`, `4.0 hr/wk`, `0.10`, `3.0 hr/wk`) frozen `0-ULP`. |
| **`Ring 3` (`+3` Triad): `Nature`** | `14` `exergy_clean_share`, `15` `fossil_import_mult`, `16` `s2_basin_slack`, `17` `h7_eco_deferral` | Clean energy & active-commute exergy share, imported fossil exposure + `Offshore_NDC_Drain`, `UN SEEA-EA` 4-state condition (`[0.30, 0.30, 0.22, 0.18]`), and `H7` transition deferral amplified by `Blind_Gap = E_Reported - E_True` and `Sigma_Obs`. | All `4` physical scales (`0.45`, `0.70`, `0.40`, `0.40`) frozen `0-ULP`. |
| **`Ring 4` (`+3` Triad): `Innovation`** | `18` `h_struggling_share`, `19` `h_thriving_share`, `20` `ece_gate1_yield`, `21` `mentoring_gate2_yield`, `22` `zh_builder_share`, `23` `joiner_civic_index` | Cohort struggle/emigration incidence, dual-gate `G_ECE_1_eff` and `G_ECE_2_eff + M_mentor` capability yields, firm `z_h` productivity coupled to Weitzman recombinant `Idea_Flow_R`, and `psi_club_buffer` + `Cohesion_St` + `tau_civ`. | All `6` physical scales (`0.16`, `0.35`, `0.08`, `0.08`, `0.40`, `1.00`) frozen `0-ULP`. |
| **`Ring 5` (`+1` Boundary): `Resilience`** | `24` `s1_trunk_integrity`, `25` `s3_clinical_slack`, `26` `s5_balance_headroom`, `27` `exit12_child_distress`, `28` `exit4_acc_ocl_rate` | `Sector 4B` trunk rates/sponge/PV integrity, `Exit2_Hosp_Mult` + `BODE3` `LE20` + `lambda_psy` triage slack, `-Surr.Debt_2065_PctGDP / 100 - r_sov_spread`, child/youth distress hazard, and adult `NEET` / `ACC` `OCL` claim hazard. | All `5` physical scales (`0.42`, `0.35`, `0.20`, `0.55`, `0.50`) frozen `0-ULP`. |

### 2.3 Ring 1 vs. Ring 5 Eigenvector Orthogonality and Reference-Frame Reconciliation

In `Eval_Policy_Surrogate_Surface.m`, long-horizon certainty-equivalent welfare decomposes into two economically distinct reference components:

$$
\mathrm{Implied\_SS\_CE\_Pct}(\mathbf{u}) = \underbrace{\mathrm{Direct\_OLG\_CE\_Pct}(\mathbf{u})}_{\text{Static-SS0 Micro-OLG Lift}} + \underbrace{\mathrm{Macro\_Debt\_Closure\_CE\_Pct}(\mathbf{u})}_{\text{Avoided Unstabilized LTFM Debt-Spiral Wedge}}
$$

Across the monograph suite, three complementary `SS2` welfare benchmarks appear depending on the fiscal closure rule and counterfactual baseline:

1. **Solved 5D Bellman Steady State with Statutory `50/50` Surplus Portfolio (`profile.yaml` `Headline_Targets`, `Table 19`, [Document 1G](./Document%201G.md)):** **`+20.19% CE`** in `NZ_Dunedin1972` and **`+20.34% CE`** in `FI_FBC1987` evaluated against a **static `SS0`** steady state (matching `Table 44`'s declarative `ce_welfare_pct` anchor `20.0 * 1.01 = +20.20% CE`).
2. **Surrogate Static-`SS0` Direct OLG Channel (`Direct_OLG_CE_Pct` on `ss2_clean_base` / `fi_full_ss2_aspect123_compact`):** **`+17.91% CE`** in `NZ_Dunedin1972` (`dx_01 = +0.8953`, matching the pre-50/50 pure 5D Bellman anchor `+17.99% CE` to `0.08 pp`) and **`+20.60% CE`** in `FI_FBC1987` (`dx_01 = +1.0300`).
3. **Surrogate Total `LTFM`-Drift Comparison (`L2_CE_Nat_Pct = Implied_SS_CE_Pct` in `Table 44C` Silo `L2`):** **`+31.17% CE`** in `NZ_Dunedin1972` (`+17.91%` direct OLG `+ 13.26%` avoided `LTFM` debt-spiral closure across `-104.97 pp` of `2065` net Crown debt [Ref 31]) and **`+35.11% CE`** in `FI_FBC1987` (`+20.60%` direct OLG `+ 14.51%` avoided debt-spiral closure across `-119.70 pp` of `2065` general-government debt from Finland's `84.5%` starting debt ratio).

Routing `Surr.Direct_Reg_CE_4x1` (rather than `Implied_Reg_CE_4x1`) into Ring 1 Channel `01` (`ce_welfare_pct`) while routing `-Surr.Debt_2065_PctGDP / 100` into Ring 5 Channel `26` (`s5_balance_headroom`) keeps the Ring 1 (`Asset`) and Ring 5 (`Resilience`) eigenvectors strictly orthogonal—preventing cross-ring indicators such as `SUBJ_05` (*Life satisfaction*, loading `0.35` on `ce_welfare_pct` and `0.20` on `s5_balance_headroom`) from double-counting sovereign debt retirement, while preserving `L2_CE_Nat_Pct` (`Implied_SS_CE_Pct`) in `Table 44C` so Silo `L2` remains consistent with `PV25` and `Debt_2065_PctGDP`.

---

## 3. Link-Space Observation Operator $`H`$, Epistemic Partition (`30 / 33 / 13`), and 5-Plane Additive Closure

### 3.1 Domain-Preserving Link Transforms and Hard `ker(H) = NaN` Isolation

Let $`\mathcal{I} = \lbrace 1, \dots, 76 \rbrace`$ partition into $`\mathcal{I}_A`$ (`30` Tier A native observables), $`\mathcal{I}_B`$ (`33` Tier B calibrated multi-plane link projections), and $`\mathcal{I}_C = \ker H`$ (`13` Tier C nullspace rows), with active set $`\mathcal{I}_{\mathrm{act}} = \mathcal{I}_A \cup \mathcal{I}_B`$ ($`\vert \mathcal{I}_{\mathrm{act}} \vert = 63`$). Linear OLS extrapolation across bounded prevalence shares (such as child material hardship `ECON_03` falling from `9.5%` to `2.0%`, or ECE participation `KNOW_02` rising above `94.5%`) breaches physical $`\lbrack 0, 1 \rbrack`$ bounds under large policy or stress perturbations. Each active row $`i \in \mathcal{I}_{\mathrm{act}}`$ therefore maps through one of three strictly monotone, domain-preserving link functions $`g_i`$ (`Link_Code` $`\in \lbrace 1, 2, 3 \rbrace`$):

$$
\eta = g_i(y) =
\begin{cases}
y, & \mathrm{identity}\;\; (y \in \mathbb{R}) \\
\ln\left(\frac{y}{1 - y}\right), & \mathrm{logit}\;\; (y \in (0, 1)) \\
\ln\left(\frac{y / 10}{1 - y / 10}\right), & \mathrm{scale10}\;\; (y \in (0, 10))
\end{cases}
\qquad
g_i^{-1}(\eta) =
\begin{cases}
\eta, & \mathrm{identity} \\
\frac{1}{1 + e^{-\eta}}, & \mathrm{logit} \\
\frac{10}{1 + e^{-\eta}}, & \mathrm{scale10}
\end{cases}
$$

Given the block-sparse loading matrix $`\mathbf{P} \in \mathbb{R}^{76 \times 28}`$ (`Spec.P_Loadings`, with $`\mathbf{P}_{i,:} = \mathbf{0}_{1 \times 28}`$ for all $`i \in \mathcal{I}_C`$) and a national normalized perturbation vector $`\Delta \tilde{\mathbf{x}}_{\mathrm{nat}}(\mathbf{u}) \in \mathbb{R}^{28}`$, national link shifts and projected levels satisfy:

$$
\eta_0 = g(\mathbf{y}_{\mathrm{SS0}}), \qquad \Delta \eta(\mathbf{u}) = \mathbf{P} \, \Delta \tilde{\mathbf{x}}_{\mathrm{nat}}(\mathbf{u}), \qquad \mathbf{y}(\mathbf{u}) = g^{-1}\left( \eta_0 + \Delta \eta(\mathbf{u}) \right), \qquad \max_{i \in \mathcal{I}_{\mathrm{act}}} \left\vert g_i^{-1}(g_i(y_{\mathrm{SS0},i})) - y_{\mathrm{SS0},i} \right\vert < 10^{-12}
$$

$$
\forall i \in \mathcal{I}_C = \ker H : \qquad y_{\mathrm{SS0},i} = \mathrm{NaN}, \qquad \Delta \eta_i(\mathbf{u}) = \mathrm{NaN}, \qquad y_i(\mathbf{u}) = \mathrm{NaN}, \qquad \Delta y_i(\mathbf{u}) = \mathrm{NaN}
$$

The `13` `ker(H)` rows span two structural boundary classes: **(i) `7` quantitative satellite candidates** requiring specialized physical or spatial sub-models outside a 5-region macro-OLG manifold (`WAST_01`–`02` requiring a physical Material-Flow Accounting satellite; `CITY_01`–`02` requiring intra-urban 250m GIS and daily travel-diary networks; `HLTH_02`, `GOVN_05`, `IDEN_01` requiring *Matakahi* demographic equity concordance), and **(ii) `6` deliberative/cultural telemetry indicators** (`SUBJ_01` *Ability to be yourself*, `HLTH_07` *Spiritual health*, `CULT_03` *Te reo Māori* / national minority language speakers, `SAFE_01` *Discrimination*, `GOVN_01`–`02` *Corruption & Turnout*). In `Load_Wellbeing_Projection_Spec.m`, supplying any non-null baseline or non-zero loading on $`i \in \mathcal{I}_C`$ immediately raises `IGWelfare:ShadowPriceViolation`.

### 3.2 Exact 5-Plane Additive Closure, Dimensional Scale Properties of `Mean dEta`, and Supermodular Pairs

Let $`\mathbf{\Pi} \in \lbrace 0, 1 \rbrace^{28 \times 5}`$ denote the disjoint channel-to-plane partition matrix ($`\mathbf{\Pi} \, \mathbf{1}_5 = \mathbf{1}_{28}`$) across `{'Asset', 'Time', 'Nature', 'Innovation', 'Resilience'}`, and let $`h_i = 2 \, \mathbb{I}(\mathrm{Higher\_Is\_Better}_i) - 1 \in \lbrace -1, +1 \rbrace`$ orient each indicator toward welfare improvement. Link-space shifts decompose linearly across the five rings with machine-precision closure:

$$
\Delta \eta^{\mathrm{plane}}_{76 \times 5}(\mathbf{u}) = \mathbf{P} \left( \left( \Delta \tilde{\mathbf{x}}_{\mathrm{nat}}(\mathbf{u}) \, \mathbf{1}_5^{\top} \right) \odot \mathbf{\Pi} \right), \qquad \max_{i \in \mathcal{I}_{\mathrm{act}}} \left\vert \sum_{p=1}^{5} \Delta \eta^{\mathrm{plane}}_{i,p}(\mathbf{u}) - \Delta \eta_i(\mathbf{u}) \right\vert < 10^{-14}
$$

**Dimensional Anatomy of `Mean dEta` vs. Scale-Invariant Audit Metrics:** Because `g_i` acts as `logit` or `scale10` on bounded shares and scores (producing dimensionless log-odds shifts typically in $`\lbrack 0.2, 2.5 \rbrack`$) while acting as `identity` ($`g_i(y) = y`$) on unbounded natural-unit levels (`ECON_10` median net worth in `kCurr` with loading `95.0`, `SAFE_05` injury claims per `1,000` with loading `65.0`, `ECON_05` disposable income in `kCurr` with loading `28.0`, `ECON_11` unpaid work in `kFTE` with loading `24.0`, `WORK_09` workplace accidents with loading `22.0`, and `KNOW_05` PISA points with loading `16.0`), unweighted column averages $`\overline{\Delta \eta}_S = \frac{1}{\vert S \vert} \sum_{i \in S} h_i \Delta \eta_i`$ operate strictly as **exact linear trace summaries** preserving `< 1e-14` five-plane additivity ($`\sum_{p=1}^5 \overline{\Delta \eta}_p^{\mathrm{goal}} = \overline{\Delta \eta}_{\mathrm{Active63}}^{\mathrm{goal}}`$), rather than equal-variance composite welfare indices. Since most large-unit `identity` indicators reside in `Tier A`, `TierA_Mean_Goal_dEta` carries larger numerical amplitude than `TierB_Mean_Goal_dEta`. To ensure no policy inference is an artifact of currency or claim-rate units, `Build_Policy_Wellbeing_Comparison_Ledger.m` pairs `Mean dEta` with **scale-invariant directional sign counts** (`TierA_Improved / Worsened`, `Active63_Improved / Worsened`, and `504/504` regional cells in `Table 44B`), separates `WB_TierA_Rank` from `WB_Active63_Rank`, and verifies that non-asset policy rank reversals (`5A`/`5B`, `1H`/`1I`, `+C32 +C29`) occur when `dEta_Asset` is near zero (`0.02` to `0.08`) and `Time` / `Resilience` drive the sign flip.

For any two-component policy bundle $`\lbrace \mathcal{A}, \mathcal{B} \rbrace`$ (such as `+C32 +C29`), invoking `Project_Policy_To_Wellbeing` with `Opts.Evaluate_Pair_Synergy = true` evaluates $`\mathcal{A}`$, $`\mathcal{B}`$, and $`\mathcal{A} + \mathcal{B}`$ on the identical cached `SS0` state and isolates exact Topkis supermodular interaction residuals across fiscal, channel, link, and natural-unit spaces:

$$
\Delta^{\mathrm{syn}} \Phi(\mathcal{A}, \mathcal{B}) = \Delta \Phi(\mathcal{A} + \mathcal{B}) - \Delta \Phi(\mathcal{A}) - \Delta \Phi(\mathcal{B})
$$

### 3.3 Non-Minimum-Phase Fiscal Stern-Kicks vs. `168.0 hr/wk` Time-Budget Reallocation

`Table 44C` cleanly separates two distinct physical mechanisms that produce mixed signs across time horizons or domains:

1. **Intertemporal Non-Minimum-Phase (`NMP`) Fiscal Stern-Kick (`Silo L1` vs. `Silo L2` & Wellbeing):** Preventative human-capital, active-mobility, civic, and telemetry investments (`+C26`, `5B`, `1I`, `NIWA_Telemetry_Restore`, `SS1`, `SS2`) book negative 4-year `L1` `OBEGAL` cash balances (`-0.62` to `-11.05 BNZD`) because public accounting expenses upfront outlays immediately while reactive remediation savings (`Exit 1–4`) and cohort tax buoyancy compound over `8.5` to `10.6` years—yielding strongly positive `L2` `PV25` (`+10.81` to `+591.06 BNZD`) and 2065 debt reductions (`-1.50` to `-104.97 pp`).
2. **Within-Period `168.0 hr/wk` Physical Time Conservation (`5B` Standalone vs. `+C32 +C29`):** Under standalone `5B_Doc1E_Joiner_Passport` (`+C29`), `59` of `63` active indicators improve (`28/2` in Tier A; `31/2` in Tier B), while `4` indicators dip slightly—with `Top_Loss_Domain = Leisure` (and symmetrically `Top_Gain_Domain = Leisure` under `5A_Civic_Arts_Cuts`). That minor sign split is **not** a fiscal stern-kick (`2065` debt already improves by `-2.01 pp` under `5B`); it is the exact mathematical signature of **`168.0 hr/wk` time conservation** in `Project_FourRing_Tomography.m`. Lowering financial barriers to youth sport, arts, and community clubs without easing transport bottlenecks draws marginal household hours out of solo `Self` leisure (`leisure_hrs_wk`) into higher-yielding joint-produced `Civic` participation (`waring_unpaid_fte`, `joiner_civic_index`). Pairing `+C29` with `+C32` (*Paneke Pōneke* safe active-mobility corridors, `Syn_Active_x_Joiner`) frees dead commuting and parental school-run chauffeur hours (`parent_enrichment_hrs` synergy `+0.1128 dx_tilde`; voluntary civic synergy `+10.88 kFTE`), replenishing restorative time bandwidth and flipping all `63/63` active indicators strictly positive (`30/0` Tier A, `33/0` Tier B, `+0.4310` non-additive Tier-A `dEta` surplus and `+0.2196` `Active63` `dEta` surplus) despite strictly zero 4-year cash interaction (`L1_OBEGAL_4Yr_Syn = 0.00 BNZD`).

---

## 4. Functorial `4 <-> 5` Rural Disaggregation, Newton Jensen-Centering, and `5 -> 8` Spatial Conservation

### 4.1 Left-Invertible `4 <-> 5` Rural Split and Commutativity

Let $`\mathbf{w}_5 \in \Delta^4`$ denote the five-region domestic population vector across `{'Rural_North', 'Rural_South', 'Small', 'Large', 'Primate'}`:

* **New Zealand (`NZ_Dunedin1972` / `NZ_GUiNZ2009`):** $`\mathbf{w}_5 = \lbrack 0.0960, 0.0640, 0.2400, 0.2590, 0.3410 \rbrack^{\top}`$ ($`w_R = 0.1600`$, $`w_{\mathrm{RN}\vert R} = 0.6000`$, $`w_{\mathrm{RS}\vert R} = 0.4000`$, $`w_U = 0.8400`$).
* **Finland (`FI_FBC1987` / `FI_Peruskoulu1967` twin spec):** $`\mathbf{w}_5 = \lbrack 0.0969, 0.1581, 0.2130, 0.2450, 0.2870 \rbrack^{\top}`$ ($`w_R = 0.2550`$, $`w_{\mathrm{RN}\vert R} = 0.3800`$, $`w_{\mathrm{RS}\vert R} = 0.6200`$, $`w_U = 0.7450`$).

From YAML `Channel_Spatial_28` baseline offsets $`\mathbf{R}_0 \in \mathbb{R}^{28 \times 5}`$ and strictly positive spatial gains $`\mathbf{G}_{\mathrm{raw}} \in \mathbb{R}_{++}^{28 \times 5}`$, `Load_Wellbeing_Projection_Spec.m` demeans baseline offsets ($`\mathbf{X}_{0,\mathrm{shift}} = \mathbf{R}_0 - (\mathbf{R}_0 \mathbf{w}_5)\mathbf{1}_5^{\top}`$), normalizes gains to unit national mean ($`\mathbf{G}_{\mathrm{SS2}} = \mathbf{G}_{\mathrm{raw}} \oslash ((\mathbf{G}_{\mathrm{raw}} \mathbf{w}_5)\mathbf{1}_5^{\top})`$), and forms the North-South rural incidence wedge:

$$
g_{\mathrm{Rural},m} = w_{\mathrm{RN}\vert R} \, G_{\mathrm{SS2},m,1} + w_{\mathrm{RS}\vert R} \, G_{\mathrm{SS2},m,2}, \qquad \nu_{\mathrm{NS},m} = \frac{G_{\mathrm{SS2},m,1} - G_{\mathrm{SS2},m,2}}{g_{\mathrm{Rural},m}}
$$

Define the contraction matrix $`\mathbf{W}_{5 \to 4} \in \mathbb{R}^{5 \times 4}`$, broadcast matrix $`\mathbf{E}_{4 \to 5} \in \mathbb{R}^{4 \times 5}`$, and—with conditional urban shares $`w_{r\vert U} = w_{5,r} / w_U`$ for $`r \in \lbrace 3, 4, 5 \rbrace`$—the explicit 8-column spatial rollup operator $`\mathbf{W}_{\mathrm{Rollup}} \in \mathbb{R}^{5 \times 8}`$ (`[Rural_North, Rural_South, Small, Large, Primate, Rural, Urban, National]`):

$$
\mathbf{W}_{5 \to 4} =
\begin{pmatrix}
w_{\mathrm{RN}\vert R} & 0 & 0 & 0 \\
w_{\mathrm{RS}\vert R} & 0 & 0 & 0 \\
0 & 1 & 0 & 0 \\
0 & 0 & 1 & 0 \\
0 & 0 & 0 & 1
\end{pmatrix},
\qquad
\mathbf{E}_{4 \to 5} =
\begin{pmatrix}
1 & 1 & 0 & 0 & 0 \\
0 & 0 & 1 & 0 & 0 \\
0 & 0 & 0 & 1 & 0 \\
0 & 0 & 0 & 0 & 1
\end{pmatrix}
$$

$$
\mathbf{W}_{\mathrm{Rollup}} =
\begin{pmatrix}
1 & 0 & 0 & 0 & 0 & w_{\mathrm{RN}\vert R} & 0 & w_{5,1} \\
0 & 1 & 0 & 0 & 0 & w_{\mathrm{RS}\vert R} & 0 & w_{5,2} \\
0 & 0 & 1 & 0 & 0 & 0 & w_{3\vert U} & w_{5,3} \\
0 & 0 & 0 & 1 & 0 & 0 & w_{4\vert U} & w_{5,4} \\
0 & 0 & 0 & 0 & 1 & 0 & w_{5\vert U} & w_{5,5}
\end{pmatrix}
$$

`Compute_Wellbeing_Spatial_Rollup.m` disaggregates any 4-region channel perturbation $`\Delta \tilde{\mathbf{X}}_4 \in \mathbb{R}^{28 \times 4}`$ onto 5 regions via:

$$
\Delta \tilde{\mathbf{X}}_5 = \Delta \tilde{\mathbf{X}}_4 \, \mathbf{E}_{4 \to 5} + \left( \Delta \tilde{\mathbf{X}}_{4,:,1} \odot \nu_{\mathrm{NS}} \right)
\begin{pmatrix}
w_{\mathrm{RS}\vert R} & -w_{\mathrm{RN}\vert R} & 0 & 0 & 0
\end{pmatrix}
$$

Because $`w_{\mathrm{RS}\vert R} w_{\mathrm{RN}\vert R} - w_{\mathrm{RN}\vert R} w_{\mathrm{RS}\vert R} = 0`$ and $`\mathbf{E}_{4 \to 5} \mathbf{W}_{5 \to 4} = \mathbf{I}_4`$, this functorial lift satisfies exact left-inverse conservation $`\Delta \tilde{\mathbf{X}}_5 \mathbf{W}_{5 \to 4} = \Delta \tilde{\mathbf{X}}_4`$ (`< 1e-15`) and `1 -> 5 -> 4 -> 5` commutativity (`< 1e-15`).

### 4.2 Vectorized Newton Jensen-Centering and Scale-Normalized Relative ULP Gates

On curved `logit` and `scale10` rows, evaluating regional `SS0` outcomes naively at $`g_i^{-1}(\eta_{0,i} + (\mathbf{P} \mathbf{X}_{0,\mathrm{shift}})_{i,r})`$ violates national baseline aggregation by Jensen's inequality (`1e-3` to `1e-2` drift). At YAML load time, `Load_Wellbeing_Projection_Spec.m` solves for the unique scalar centering offset $`c_{\mathrm{Jensen},i}`$ ($`c_{\mathrm{Jensen},i} = 0`$ on `identity` rows) over $`\mathbf{S} = \mathbf{P} \mathbf{X}_{0,\mathrm{shift}} \in \mathbb{R}^{76 \times 5}`$ in $`\le 12`$ vectorized Newton steps:

$$
f_i(c_i) = \sum_{r=1}^{5} w_{5,r} \, g_i^{-1}\left( \eta_{0,i} - c_i + S_{i,r} \right) - y_{\mathrm{SS0},i} = 0, \qquad c_i^{(k+1)} = c_i^{(k)} - \frac{f_i(c_i^{(k)})}{f_i^{\prime}(c_i^{(k)})}
$$

where $`\partial Y_{i,r} / \partial c_i = -Y_{i,r}(1 - Y_{i,r})`$ for `logit` and $`-Y_{i,r}(1 - Y_{i,r}/10)`$ for `scale10`, converging to relative tolerance `< 1e-15` (`IGWelfare:SpatialSS0ConservationFailure` hard gate at `< 1e-14`). Under any policy perturbation $`\Delta \tilde{\mathbf{X}}_5`$, primitive regional outcomes $`\mathbf{Y}_5 = g^{-1}(\eta_{\mathrm{SS0},5} + \mathbf{P} \Delta \tilde{\mathbf{X}}_5)`$ map to 8 spatial columns via $`\mathbf{Y}_8 = \mathbf{Y}_5 \mathbf{W}_{\mathrm{Rollup}}`$, satisfying three scale-normalized relative conservation identities on every evaluation (`~1.32e-16` to `2.18e-16` realized across MATLAB R2026b and GNU Octave):

$$
\max_{i \in \mathcal{I}_{\mathrm{act}}} \frac{\left\vert w_{\mathrm{RN}\vert R} Y_{8,i,1} + w_{\mathrm{RS}\vert R} Y_{8,i,2} - Y_{8,i,6} \right\vert}{\max(1, \vert Y_{8,i,6} \vert)} < 10^{-14}, \qquad \max_{i \in \mathcal{I}_{\mathrm{act}}} \frac{\left\vert w_R Y_{8,i,6} + w_U Y_{8,i,7} - Y_{8,i,8} \right\vert}{\max(1, \vert Y_{8,i,8} \vert)} < 10^{-14}
$$

$$
\max_{i \in \mathcal{I}_{\mathrm{act}}} \frac{\left\vert \left( (\mathbf{Y}_5 \mathbf{W}_{5 \to 4}) \mathbf{w}_4 \right)_i - Y_{8,i,8} \right\vert}{\max(1, \vert Y_{8,i,8} \vert)} < 10^{-14}
$$

*(Numerical Implementation Note: Dividing by $`\max(1, \vert Y \vert)`$ normalizes floating-point associative summation across scales; an unscaled absolute gate trips a `1.137e-13 = 2^{-43} = eps(512)` 1-ULP bogey on `~500`-unit `identity` indicators such as `KNOW_05` PISA points and `ECON_10` median net worth.)*

### 4.3 Goal-Normalized $`C^1`$ Piecewise-Möbius Radial Gauge (`Panel D` Radar)

To display multi-region convergence across `SS0 -> SS1 -> SS2` on heterogeneous units without slope kinks or boundary clipping, `Panel D (NE)` of `Plot_Wellbeing_Tomography_Summary.m` maps each of the `8` flagship spokes $`k`$ (`CITY_04`, `WATR_01`, `CITY_07`, `ECON_03`, `WORK_05`, `WORK_08`, `CITY_06`, `ECON_01`) into normalized progress coordinates $`u_{k,r} = (Y_{k,r} - y_{k,0}) / (y_{k,2} - y_{k,0})`$, anchoring National `SS0` at radius $`r_0 = 0.45`$, National `SS2` at $`r_2 = 0.85`$ (linear core slope $`s_0 = r_2 - r_0 = 0.40`$), physical worst-case $`u_{k,\min} < 0`$ at $`R = 0.00`$, and theoretical ideal ceiling $`u_{k,\max} > 1`$ at $`R = 1.00`$ via matched Möbius rational tails:

$$
R(u) =
\begin{cases}
r_0 \left( 1 - \frac{\alpha_k s}{1 + (\alpha_k - 1) s} \right), & u < 0, \quad s = \min\left(1, \frac{-u}{-u_{k,\min}}\right), \quad \alpha_k = \frac{s_0 (-u_{k,\min})}{r_0} \\
r_0 + s_0 u, & 0 \le u \le 1 \\
r_2 + (1 - r_2) \frac{\beta_k t}{1 + (\beta_k - 1) t}, & u > 1, \quad t = \min\left(1, \frac{u - 1}{u_{k,\max} - 1}\right), \quad \beta_k = \frac{s_0 (u_{k,\max} - 1)}{1 - r_2}
\end{cases}
$$

By construction, $`\lim_{u \to 0^-} R^{\prime}(u) = \lim_{u \to 0^+} R^{\prime}(u) = \lim_{u \to 1^-} R^{\prime}(u) = \lim_{u \to 1^+} R^{\prime}(u) = s_0 = 0.40`$, preserving exact $`C^1`$ derivative continuity across the entire `[0, 1]` radial disc. Under `SS2_Canonical` ([`Table44_NZ_Wellbeing_Projection_NZ_Dunedin1972.csv`](./output/NZ_Dunedin1972/Table44_NZ_Wellbeing_Projection_NZ_Dunedin1972.csv) and [`Table44B_NZ_Wellbeing_Regional_Rollup_NZ_Dunedin1972.csv`](./output/NZ_Dunedin1972/Table44B_NZ_Wellbeing_Regional_Rollup_NZ_Dunedin1972.csv)), all `63/63` active national indicators and all `504/504` (`63 x 8`) regional cells improve monotonically (`SS0 -> SS1 -> SS2`), while `CLIM_01` (*Extreme weather costs*, `2.34% -> 0.7625% GDP/yr`) matches `Table 37` ([Document 2R](./Document%202R.md)) within `< 0.01`.

![Figure 2W.1 — New Zealand 76-Indicator Multi-Modal Wellbeing Tomography Summary (NZ_Dunedin1972)](./output/NZ_Dunedin1972/Fig_NZ_Wellbeing_Tomography_Summary_Dunedin_22.png)

*Figure 2W.1 (`output/NZ_Dunedin1972/Fig_NZ_Wellbeing_Tomography_Summary_Dunedin_22.png`, counter-clockwise `NW -> SW -> SE -> NE`): **Panel A (NW)** 18-domain epistemic tier census (`30` Tier A, `33` Tier B, `13` Tier C `ker(H)`). **Panel B (SW)** 5-plane additive link attribution across domains (`Waste` flagged as `ker(H)` MFA boundary). **Panel C (SE)** Audit of all `16` Stats NZ `(No Data)` dark sensors (`9/16` structurally illuminated, `7/16` protected as `NaN`). **Panel D (NE)** 5-region $`C^1`$ piecewise-Möbius radar showing `Rural_North` provincial trunk/capability catch-up on the right hemisphere and `Auckland` housing/time relief on the left hemisphere across `SS0 -> SS1 -> SS2`.*

---

## 5. Out-of-Sample Finnish Twin Validation (`FI_FBC1987`), Silo Rank Reversals, and Sensor-Darkening Diagnostics

### 5.1 Frozen-Parameter Out-of-Sample Parity and Official Sensor Density (`70/76` vs. `60/76`)

To verify that `P_Loadings` captures structural economic-to-wellbeing transmission rather than New Zealand curve-fitting, [`fi_wellbeing_projection.yaml`](./profiles/FI_FBC1987/wellbeing/fi_wellbeing_projection.yaml) locks the entire `[76 x 28]` `P_Loadings` matrix and all `26` non-currency physical `Channel_Scale_28` denominators `0-ULP` identical to New Zealand (`test_finland_wellbeing_twin.m` asserts exact equality alongside the `19/19` frozen deep Bellman parameters in [Finland_Twin_Validation.md](./Finland_Twin_Validation.md)), re-anchoring only `SS0` indicator baselines, 5-region population shares (`Helsinki = 28.7%`, `Rural = 25.5%`), and the two currency denominators (`y_hh_median_real = 28.0 kEUR`, `net_worth_median = 95.0 kEUR`). Because `FI_FBC1987/profile.yaml` declares `Inherits_From: FI_Peruskoulu1967` (the reverse of `NZ_GUiNZ2009 -> NZ_Dunedin1972`), `Load_Wellbeing_Projection_Spec.m` resolves `Inherits_From` bidirectionally—walking ancestor chains upward first and resolving root historical twins deterministically to their register-anchored sibling when no local `wellbeing/` override exists.

Comparing official statistical coverage across the identical 76-indicator schema exposes a striking measurement asymmetry:

* **Stats NZ (`60/76` Observed = `78.9%`; `16/76` Blank `(No Data)`):** Leaves New Zealand officially dark on `9` active structural stocks (`CITY_07` Infrastructure resilience, `ECON_11` Unpaid work, `KNOW_01` Core non-cognitive competencies, `SAFE_04` Harm against children, `LEIS_01` Weekly leisure hours, `CITY_05` Housing quality, `LAND_01` Active land stewardship, `KNOW_03` Education equity, and `CULT_02` Intergenerational knowledge transfer) plus `7` `Tier C` boundary rows.
* **Finland `Tilastokeskus / THL / SYKE` (`70/76` Observed = `92.1%`; `6/76` Blank):** Directly observes **`10` of Stats NZ's `16` blind spots** in routine administrative registers and time-use surveys—including `CITY_05` (`94.2%` warm/dry in `EU-SILC`), `ECON_11` (`92.0 kFTE` in *Ajankäyttötutkimus*), `KNOW_01` (`6.85/10` in *Kouluterveyskysely* / `KARVI`), `KNOW_03` (`0.845` *Peruskoulu* parity), `SAFE_04` (`1.45%` in `THL Lastensuojelu`), and `LEIS_01` (`35.2 hr/wk`), plus external satellite coverage on `CITY_01` (`SYKE YKR` 250m GIS), `CITY_02` (`Traficom`), `HLTH_02` (`THL Sotkanet`), and `WAST_01` (`Tilastokeskus` MFA). Keeping those four satellite-observed rows in `Tier C` (`NaN`) inside `Table 44` cleanly separates *"measured by the national statistical office"* (`Official_HasData = true`) from *"identified by a 5-region macro-OLG engine"* (`Tier = C`). Under `SS2_Canonical` ([`Table44_FI_Wellbeing_Projection_FI_FBC1987.csv`](./output/FI_FBC1987/Table44_FI_Wellbeing_Projection_FI_FBC1987.csv) and [`Table44B_FI_Wellbeing_Regional_Rollup_FI_FBC1987.csv`](./output/FI_FBC1987/Table44B_FI_Wellbeing_Regional_Rollup_FI_FBC1987.csv)), all `63/63` active Finnish indicators and `504/504` regional cells improve monotonically.

**Third-Twin Telemetry Context (`SE_SCB1987` & Open Nordic Register Invitation):** While the `76`-indicator wellbeing register mirror (`Tables 44–44C`) is currently materialized across New Zealand (`NZ_Dunedin1972` / `NZ_GUiNZ2009`) and Finland (`FI_FBC1987` / `FI_Peruskoulu1967`), the upstream `19/19` frozen-parameter macroeconomic, fiscal, resilience, and browser-explorer telemetry core is already verified across a third Nordic twin—**Sweden (`SE_SCB1987`)**—in `Tables 48, 48B, & 49` and across all three standalone HTML explorers (`docs/igwelfare_policy_mirage_explorer.html`, `docs/igwelfare_clearinghouse_explorer.html`, `docs/igwelfare_sankey_explorer.html`; `311` schema-validated CSVs in [`docs/DATA_DICTIONARY.md`](./docs/DATA_DICTIONARY.md)). Anchoring a companion `profiles/SE_SCB1987/wellbeing/se_wellbeing_projection.yaml` onto `SCB`, *Socialstyrelsen*, *Folkhälsomyndigheten*, and *Naturvårdsverket* registers under the exact same `0-ULP` frozen `P_Loadings` matrix is a high-leverage open invitation for Nordic peer collaborators.

![Figure 2W.2 — Out-of-Sample Finnish Twin 76-Indicator Wellbeing Tomography Summary (FI_FBC1987)](./output/FI_FBC1987/Fig_FI_Wellbeing_Tomography_Summary_Finland_2025.png)

*Figure 2W.2 (`output/FI_FBC1987/Fig_FI_Wellbeing_Tomography_Summary_Finland_2025.png`): Out-of-sample Finnish twin evaluation under `0-ULP` frozen `[76 x 28]` `P_Loadings` and frozen non-currency physical channel scales, illustrating `70/76` (`92.1%`) official register density (`Panel C`), `Small` post-industrial mill-town `NEET`/hardship catch-up vs. `Helsinki` housing relief (`Panel D`), and `< 1e-14` five-region rollup conservation.*

### 5.2 Cross-National Shock Buffering (`1D` vs. `5A`) and the Dual Sensor-Darkening Mirage

Running matched austerity perturbations across both twins in `test_finland_wellbeing_twin.m` isolates two structural properties of nonlinear link tomography:

1. **Logistic-Tail Foundation Buffering (`1D` School-Meal Cut & `4.50x` *Peruskoulu* Multiplier):** Because the inverse-logit derivative $`(g^{-1})^{\prime}(\eta) = y(1 - y)`$ shrinks toward zero in the buffered tail (`0.0366` at Finland's `3.8%` child material hardship baseline vs. `0.0860` at New Zealand's `9.5%` baseline), an identical channel shock (`1D` / `-C26`) inflicts strictly smaller percentage-point spikes in child material hardship (`ECON_03`) and child harm (`SAFE_04`) in Finland than in New Zealand. Conversely, evaluating Finland's 2016 multiliteracy and disinformation defense (`+C29`) *without* its *Peruskoulu*, 1948 free hot school meals (*Kouluruokailu*), and municipal ECEC foundation (`FI_CF1_Disinfo_NoPeruskoulu`) yields `+2.6239` Tier-A `dEta`, whereas embedding it *atop* that foundation (`FI_W4_2023_SteadyState`) yields **`+11.8194` Tier-A `dEta` (`4.50x` foundation multiplier)**. *(Note on catalog scope for `5A` / `-C29`: in `FI_FBC1987/policies/commitment_catalog.csv`, `C29` encodes the 2016 Multiliteracy, Library & Civic Act and directly includes `G_ECE_2`, whereas NZ `C29` acts through `lambda_psy` and `psi_club_buffer` without `G_ECE_2`; even with that broader channel perturbation, Finland's post-`5A` levels of `WORK_05` NEET, `ECON_03` hardship, `SAFE_04` child harm, and `CITY_03` homelessness remain strictly lower than New Zealand's.)*
2. **The Dual Sensor-Darkening Mirage (`-C31` / `Sci_Triple_Kill_Darken` & `FI_CF3_OrpoPurra_NATO`):** Cutting public environmental and research telemetry (`science_triple_kill` in NZ; `FI_CF3` in Finland) inflates observation noise `Sigma_Obs` by **`+73.3%` (`NIWA`)** and **`+43.9%` (`SYKE`)** respectively—widening `Blind_Gap = E_Reported - E_True` in Ring 3 (`h7_eco_deferral`) so official dashboards under-detect physical degradation at the exact moment `60/63` (NZ) and `63/63` (FI) active wellbeing indicators deteriorate.

### 5.3 Cross-Jurisdictional Silo `L1`/`L2` vs. Wellbeing Rank-Reversal Synthesis (`Table 44C`)

The complete 13-regime, 46-column benchmark matrices for both twins are exported in [`Table44C_Policy_Wellbeing_Vs_Silos_NZ_Dunedin1972.csv`](./output/NZ_Dunedin1972/Table44C_Policy_Wellbeing_Vs_Silos_NZ_Dunedin1972.csv) and [`Table44C_Policy_Wellbeing_Vs_Silos_FI_FBC1987.csv`](./output/FI_FBC1987/Table44C_Policy_Wellbeing_Vs_Silos_FI_FBC1987.csv) and rendered visually in **Figures 2W.3 and 2W.4**. Table 2W.3 extracts ten defining benchmark rows across New Zealand and Finland to expose the exact five-plane link decomposition behind the 4-year `OBEGAL` rank-reversal theorem.

#### Table 2W.3 — Post-Orthogonality Silo `L1`/`L2` vs. Five-Ring Wellbeing Decomposition (Selected Flagship Regimes from `Table 44C`)

*Modeled downstream evaluation on `NZ_Dunedin1972` (`BNZD`) and `FI_FBC1987` (`BEUR`) with Ring 1 `Direct_Reg_CE_4x1` / Ring 5 `Debt_2065_PctGDP` orthogonality enforced (`Spatial_Rollup_Err <= 2.18e-16` across all rows; `#Rk` denotes within-country rank out of `13` benchmark regimes):*

| Twin & `Table 44C` Regime Tag | `L1` 4-Yr Cash (`BCurr`, `#Rk`) | `L2` `PV25` (`BCurr`, `#Rk`) | `Tier A` `Mean dEta` (`#Rk`) | `Active63` `+ / -` (`Mean dEta`) | `dEta` `Asset` (`1`) | `dEta` `Time` (`+3`) | `dEta` `Nature` (`+3`) | `dEta` `Innov` (`+3`) | `dEta` `Resil` (`+1`) | Regime Class & Structural Mechanism |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **`NZ` `Sci_Triple_Kill_Darken`** | **`+1.02` (`#1`)** | `-25.84` (`#12`) | `-1.3683` (`#10`) | `3+ / 60-` (`-0.8076`) | `-0.1307` | `-0.2494` | `-0.0545` | `-0.2541` | `-0.1188` | `AUSTERITY_MIRAGE` (`+73.3%` `Sigma_Obs` sensor darkening) |
| **`NZ` `1D_Lunch_Outsource` (`-C26`)** | **`+0.45` (`#2`)** | `-13.94` (`#11`) | `-0.8383` (`#9`) | `0+ / 62-` (`-0.6112`) | `-0.1351` | `-0.0835` | `-0.0009` | `-0.0711` | **`-0.3206`** | `AUSTERITY_MIRAGE` (`52.5%` loss via Ring-5 resilience; `Rural_North` lag) |
| **`NZ` `1H_Cycleway_Active_Cuts` (`-C32`)** | **`+0.41` (`#3`)** | `-9.14` (`#9`) | `-2.1951` (`#12`) | `0+ / 63-` (`-1.3194`) | `-0.0238` | **`-0.5936`** | `-0.0758` | `-0.0705` | **`-0.5557`** | `AUSTERITY_MIRAGE` (`87.1%` loss in `Time + Resilience`; `Large` urban lag) |
| **`NZ` `5A_Civic_Arts_Cuts` (`-C29`)** | **`+0.35` (`#4`)** | `-11.22` (`#10`) | `-1.6636` (`#11`) | `4+ / 59-` (`-0.9812`) | `-0.0345` | **`-0.4783`** | `-0.0231` | `-0.1271` | `-0.3183` | `AUSTERITY_MIRAGE` (Club-closure hysteresis & `+17.9%` `Large` `lam_psy`) |
| **`NZ` `Syn_Active_x_Joiner` (`+C32 +C29`)** | `-1.94` (`#10`) | `+28.54` (`#4`) | `+5.0523` (`#4`) | `63+ / 0-` (`+3.0121`) | `+0.0829` | **`+1.3391`** | `+0.1088` | `+0.3005` | **`+1.1807`** | `INVEST_BLINDSPOT` (`0.00` cash syn vs. `+0.4310` Tier-A / `+0.2196` `Act63` syn) |
| **`NZ` `SS2_Full_Compact` (`ss2_clean_base`)** | `-11.05` (`#13`) | **`+591.06` (`#1`)** | **`+27.9969` (`#1`)** | `63+ / 0-` (`+14.9928`) | `+7.6500` | `+0.7928` | `+0.0662` | `+1.7221` | `+4.7617` | `INVEST_BLINDSPOT` (`+12` rank reversal; `Rural_North` `+15.55 dEta` lead) |
| **`FI` `FI_CF1_Disinfo_NoPeruskoulu`** | `-0.85` (`#5`) | `+11.50` (`#10`) | `+2.6239` (`#9`) | `62+ / 1-` (`+1.5385`) | `+0.0267` | `+0.7533` | `+0.0183` | `+0.2022` | `+0.5380` | `INVEST_BLINDSPOT` (Isolated 2016 civic/disinfo curriculum without foundation) |
| **`FI` `FI_W4_2023_SteadyState`** | `-9.51` (`#11`) | `+136.40` (`#4`) | `+11.8194` (`#3`) | `63+ / 0-` (`+6.8965`) | `+0.5805` | `+1.0904` | `+0.0245` | `+1.8165` | `+3.3846` | `INVEST_BLINDSPOT` (**`4.50x`** Tier-A lift over `FI_CF1` atop *Peruskoulu*/ECEC) |
| **`FI` `FI25_Aspect2_LVT_YouthGrant`** | **`+0.57` (`#1`)** | `+70.80` (`#7`) | `+8.2589` (`#7`) | `63+ / 0-` (`+4.0955`) | **`+3.3827`** | `+0.0233` | `+0.0157` | `+0.1856` | `+0.4882` | `ALIGNED_POSITIVE` (Positive 4-yr cash + `63/63` wellbeing lift; `-22.5 pp` debt) |
| **`FI` `FI_SS2_Full_Compact`** | `-11.76` (`#13`) | **`+438.30` (`#1`)** | **`+27.8499` (`#1`)** | `63+ / 0-` (`+15.4278`) | `+4.7638` | `+1.3314` | `+0.0805` | `+3.3123` | `+5.9397` | `INVEST_BLINDSPOT` (Adds *Kotihoidontuki* repeal `+EUR 72.4B` `PV25` & Aspects 2–3) |

![Figure 2W.3 — Silo L1/L2 vs. 1+3+1 Five-Ring Wellbeing Tomography and Supermodular Spatial Wedge (NZ_Dunedin1972)](./output/NZ_Dunedin1972/Fig44C_Policy_Wellbeing_Vs_Silos_NZ_Dunedin1972.png)

*Figure 2W.3 (`output/NZ_Dunedin1972/Fig44C_Policy_Wellbeing_Vs_Silos_NZ_Dunedin1972.png`, counter-clockwise `NW -> SW -> SE -> NE`): **Panel A (NW)** Silo `L1` (4-yr `OBEGAL` cash) vs. Silo `L2` (`PV25`) vs. `Tier A` Wellbeing `asinh`-scaled bars showing all four positive-cash austerity cuts (`#1..#4` in `L1`) collapsing to `#9..#12` on `Tier A` Wellbeing. **Panel B (SW)** Exact `1 + 3 + 1` Five-Ring link attribution exposing Ring-5 resilience liquidation under `-C26` (`1D`) and `+0.22 dEta` non-additive synergy on `+C32 +C29`. **Panel C (SE)** `18 x 8` domain matrix with cool-slate `ker(H) = NaN` nullspace masking. **Panel D (NE)** 5-region spatial incidence highlighting `Rural_North` reversal on `+C26` vs. `1D` and the shaded urban supermodular surplus ribbon on `+C32 +C29`.*

**Worked Audit Trace (`-C32`, `-C29`, and `+C32 +C29` in `Table 44C`):** Because every column in `Table 44C` is the unweighted mean across the `63` active indicators (`30` Tier A + `33` Tier B, excluding the `13` `ker(H) = NaN` Tier C rows), each plane's goal-signed link contribution factors into an exact linear dot product with zero residual:

$$
\mathrm{dEta}_p = \frac{1}{63} \sum_{i \in \mathrm{Active63}} h_i \, \Delta \eta_{i,p} = \sum_{c \in p} w_{\mathrm{eff}}(c) \, \Delta \tilde{x}_c^{\mathrm{Nat}}, \qquad \Delta \tilde{x}_c^{\mathrm{Nat}} = \frac{\Delta x_c^{\mathrm{Nat}}}{\mathrm{scale}_c}, \qquad w_{\mathrm{eff}}(c) = \frac{1}{63} \sum_{i \in \mathrm{Active63}} h_i P_{i,c}
$$

Here $`w_{\mathrm{eff}}(c)`$ is fixed by `nz_wellbeing_projection.yaml` and $`\Delta \tilde{x}_c^{\mathrm{Nat}}`$ is the population-weighted national shift from `Project_FourRing_Tomography.m`. Tracing the `+3` orthogonal gimbal rings (`Time`, `Nature`, `Innovation`) for `NZ_Dunedin1972` isolates the exact channel arithmetic behind the standalone cuts (`-C32`, `-C29`) and the non-additive `+0.2196` `Active63` pair synergy (`+C32 +C29` minus the sum of standalone `+C32` and `+C29`):

| Plane (`+3` Rings) & Leading Channel (`scale`) | $`w_{\mathrm{eff}}(c)`$ (Dominant `P_Loadings`) | `-C32` (`1H`) | `-C29` (`5A`) | `+C32 +C29` | Pair Syn (`Joint - Sum`) |
| :--- | :--- | :---: | :---: | :---: | :---: |
| **`Time` — `waring_unpaid_fte`** (`25 kFTE`) | `+0.3873` (`ECON_11` `+24.0`, `identity`) | `-0.3042` | `-0.5120` | **`+1.0080`** | **`+0.1686`** (`+10.88 kFTE`) |
| **`Time` — `work_life_strain`** (`0.10 share`) | `-0.5452` (`SAFE_05` `-20.0`, `WORK_09` `-10.0`) | `-0.2090` | **`+0.0888`** | **`+0.1003`** | **`+0.0274`** (`-0.50 pp`) |
| `Time` — residual (`kuia_care`, `parent_enrichment`, `leisure`) | `+0.1714`, `+0.1016`, `+0.0810` | `-0.0804` | `-0.0551` | `+0.2307` | `+0.0165` |
| **`Time` Total (`dEta_Time`)** | | **`-0.5936`** | **`-0.4783`** | **`+1.3391`** | **`+0.2125`** *(96.8% of `Act63` syn)* |
| **`Nature` — `fossil_import_mult`** (`0.70 mult`) | `-0.2540` (`AIR_01` `-16.0`, `identity`) | `-0.0470` | `-0.0079` | `+0.0617` | `+0.0030` |
| **`Nature` — `exergy_clean_share`** (`0.45 share`) | `+0.1667` (`AIR_01` `+10.0`, `identity`) | `-0.0165` | `-0.0060` | `+0.0241` | `+0.0006` |
| `Nature` — residual (`s2_basin_slack`, `h7_eco_deferral`) | `+0.0389`, `-0.0278` (bounded `logit`/`scale10`) | `-0.0123` | `-0.0092` | `+0.0230` | `+0.0014` |
| **`Nature` Total (`dEta_Nature`)** | | **`-0.0758`** | **`-0.0231`** | **`+0.1088`** | **`+0.0051`** |
| **`Innov` — `joiner_civic_index`** (`1.0 idx`) | `+0.0968` (`HLTH_08` `+1.20`, `CULT_01` `+0.65`, `16` inds) | `-0.0378` | `-0.0748` | `+0.1693` | **`+0.0106`** |
| **`Innov` — `zh_builder_share`** (`0.40 share`) | `+0.1857` (`WORK_09` `+6.0`, `WORK_02` `+3.1`, `10` inds) | `-0.0256` | `-0.0233` | `+0.0740` | **`+0.0096`** |
| `Innov` — residual (`h_thriving`, `mentoring_gate2`, `h_struggling`) | `+0.4873`, `+0.3024`, `-0.0992` | `-0.0070` | `-0.0289` | `+0.0573` | `-0.0001` |
| **`Innovation` Total (`dEta_Innovation`)** | | **`-0.0705`** | **`-0.1271`** | **`+0.3005`** | **`+0.0201`** |

Three structural mechanisms in `Project_FourRing_Tomography.m` govern those numbers:

1. **Exact `168.0 hr/wk` Conservation Explains `-C29`'s Sign Split:** Under standalone `-C29` (`5A`), club closures strip `-33.05 kFTE` of voluntary civic participation (`-0.5120` on `waring_unpaid_fte`) while returning `+0.59 hr/wk` to solo `Self` time, producing the positive `+0.0888` offset on `work_life_strain` (`4+ / 59-` with `Top_Gain_Domain = Leisure`). Under standalone `+C29` (`5B`), the exact mirror occurs (`-0.1112` on `work_life_strain`).
2. **Two Topkis Cross-Terms Drive `96.8%` of the `+0.2196` `Active63` Synergy (`+0.2125` in `Time`):** Pairing `+C32` with `+C29` activates both the civic-corridor participation term (`+0.32 * max(0, u29) * max(0, u32) * cyc_wt_R`, generating `+10.88 kFTE` or `+0.1686 dEta_Time`) and the safe school-run/club chauffeur release (`d_chauff_R = u32 * chauff_base_R * (1 + 0.35 * max(0, u29))`, freeing `+0.34 hr/wk` of parental time, cutting commute and conscripted care drag, and flipping `work_life_strain` from `-0.1112` under `+C29` alone to `+0.1003` jointly).
3. **Why Non-R&D Corridors and Clubs Move `Nature` and `Innovation`:** `84%` of `Nature`'s `-C32` loss comes from urban car-mode reversion on `AIR_01` (`fossil_import_mult` and `exergy_clean_share`), while `100%` of `Innovation`'s `+0.0201` pair synergy flows through `joiner_civic_index` (`+0.0106`) and `zh_builder_share` (`+0.0096`) via the Hicks–Porter necessity factor (`Phi_Need`), the Mullainathan–Shafir anti-tunneling bandwidth gate (`B_Time`), and the active-commute `"Walk in the Woods"` gate (`W_Woods`).

![Figure 2W.4 — Out-of-Sample Finnish Twin Policy-to-Wellbeing vs. Fiscal Silos Audit (FI_FBC1987)](./output/FI_FBC1987/Fig44C_Policy_Wellbeing_Vs_Silos_FI_FBC1987.png)

*Figure 2W.4 (`output/FI_FBC1987/Fig44C_Policy_Wellbeing_Vs_Silos_FI_FBC1987.png`): Out-of-sample Finnish policy bridge showing the `4.50x` *Peruskoulu* + *Kouluruokailu* foundation multiplier (`FI_W4` vs. `FI_CF1` ribbon in `Panel D`), `+43.9%` `SYKE` observation-noise inflation under `FI_CF3`, `+EUR 72.4B` `PV25` unlock from repealing the *Kotihoidontuki* home-care trap (`FI_CF2`), and `FI25_Aspect2_LVT_YouthGrant` achieving `#1` 4-year cash alongside `63/63` wellbeing gains.*

### 5.4 Opt-In Downstream Satellites (`Downstream_Satellites_3`) and Forward UN *Counting What Counts* (`UN-31`) Trajectory Operator

While the baseline 76-indicator *Ngā Tūtohu Aotearoa* specification keeps `30 / 33 / 13` epistemic parity frozen by default (`Enabled_Defaults_3 = false`), `Compute_Wellbeing_Satellites.m` and `Compute_UN31_Transition_Trajectory.m` extend the read-only downstream observation layer (`0-ULP` VFI and `Table 44–44C` invariance) across three conservation-disciplined `Tier B` (`[E2–E3]`) satellites and the UN High-Level Expert Group on Beyond GDP's May 2026 *Counting What Counts* 31-indicator dashboard:

1. **Three Opt-In Downstream Quantitative Satellites (`Downstream_Satellites_3`, `0-ULP` Frozen Scales Across `NZ x FI`):**
  * **`sat_gender_pay_gap` (`Asset`, `logit`, scale `0.040`, self-loading `0.42`):** Decomposes gender earnings and wage gaps into an occupational undervaluation wedge (`C25` Pay Equity settlement vs. urgency repeal in NZ and *Sote* nurse/early-educator parity vs. export-model cap in Finland; `C09` educator parity; `S3` clinical retention) plus an endogenous care-continuity wedge driven by `Gate 1` ECE accessibility (`C03` *Kotihoidontuki* repeal in FI), Ring-2 conscripted unpaid care (`168.0 hr/wk` closure), *kuia*/kin caregiving, and Blau–Kahn disposable dispersion.
  * **`sat_pareto_top1_wealth` (`Asset`, `logit`, scale `0.035`, self-loading `0.30`):** Splices a Pareto Type-I right tail above the 90th wealth percentile, $`s_{\mathrm{top1}} = s_{\mathrm{top10}} \cdot 0.10^{1 - 1/\alpha_t}`$ (anchored to Stats NZ's `14.1%` top-1% / `48.5%` top-10% share, $`\alpha_0 \approx 2.16`$, and Statistics Finland's `51.8%` top-10% share, $`\alpha_0 \approx 2.19`$), coupling top-tail drift to Day-0 Hirano–Toda housing/land capitalization `Q_mult_TxN`, effective unimproved land and annualized estate rates net of trust/holding leakage, stock-flow `r * d_tau_k`, and `YouthGrant` bottom-50% wealth accumulation.
  * **`sat_transit_250m_share` (`Time`, `logit`, scale `0.120`, self-loading `0.54`):** Evaluates regional effective 250m frequent-transit and safe active-corridor catchment (`NZTA` / `SDG 11.2.1` vs. `SYKE YKR` 250m GIS), combining active/trunk corridor stock (`C32`, `S1`), an anti-ghost-stop operational frequency gate (`ebar_energy` and municipal `mu_maint` squeeze), and Topkis supermodular transit-oriented infill (`-dQ_rel x d_act_sh` under `+C32 +C73`), paired with Ring-2 daily commuting minutes (`CITY_02` diagnostic).
2. **Forward Time-Indexed `UN-31` Trajectory Operator ($`H_{\mathrm{UN}} : \mathbb{R}^{31} \to \mathbb{R}^{31}`$):** [`profiles/shared/wellbeing/un_beyond_gdp_31_projection.yaml`](./profiles/shared/wellbeing/un_beyond_gdp_31_projection.yaml) and `Load_UN31_Projection_Spec.m` map the `28 + 3` augmented channels onto the four UN Beyond GDP pillars (`5` *Foundational Principles*, `14` *Current Well-being*, `6` *Equity and Inclusion*, and `6` *Sustainability and Resilience* = `31` indicators; `18` Tier A, `10` Tier B, and `3` permanent `ker(H) = NaN` rows `UN_FP_01`–`03`, collapsing dynamically to `18 / 7 / 6` when satellites are disabled). Across `t = 1 .. T_pts` (`dt = 3` yr knots, `2026–2086`), `Compute_UN31_Transition_Trajectory.m` couples `Solve_Spatial_GE_Transition.m` (Day-0 Hirano–Toda `Q_mult_TxN`, 41-rung Guvenen `w_mult_TxN` and `zh_eq_share_TxN`, and `0.00e+00` Two-Key MIT pre-unlock causality between the Generation-1 `SS1` foundation and the illustrative Generation-2 `SS2` reference option) with characteristic closing clocks $`\tau_i`$ (`Tau_Clock_Yr`), preserving `< 1e-14` relative five-plane link additivity and `5 -> 8` spatial conservation at every knot while benchmarking progress against contemporaneous 2026 `NZ` and `FI` baselines.


### 5.5 Opt-In Closed-Loop Satellite Spatial GE Feedback and Top-1% Pareto Tax-Base Audit (`Table 45`)

While `Downstream_Satellites_3` defaults to a read-only downstream observation operator (`0-ULP` mutation of `Params`, `DataSpec`, and Bellman solutions), the `Spatial_GE_Feedback_Config` block admits two physical satellite channels into opt-in Tier-2 Spatial General Equilibrium (`Spatial GE`) feedback under the Four-Gate Criterion (§1.3), alongside an opt-in top-tail tax-base diagnostic (`profiles/shared/wellbeing/wellbeing_projection_spec.yaml`, block `Spatial_GE_Feedback_Config`):

1. **Frequent-Transit `250m` Catchment & `ebar_energy` Compression (`Opts.Enable_Transit250m_GE_Feedback`, default `false`; `Resolve_Transit250m_Spatial_GE_Feedback.m`, `Apply_Transit250m_Household_Feedback.m`):** Expanding `sat_transit_250m_share` increases effective urban accessible land in the backward-Euler Hirano–Toda housing recursion (`Q_stat ./ Q_supply_div_TxN`), lifts effective labour supply (`L_rel_eff_TxN`) via Ring-2 freed commuting and *kuia*/parental chauffeur hours (`168.0 hr/wk` physical time closure `[Ref 47]`, `[Ref 71]`), strengthens agglomeration matching (`K_pub_rel_eff_TxN`), compresses household mandatory motor-fuel and second-vehicle outlays (`Params.ebar_energy` on the unchanged `[61, 7, 9, 7]` VFI manifold `[Ref 88]`), and scales `H5` / `Hormuz_Closure` `SS2` imported-fuel exposure in `Resolve_Live_Exergy_Chokepoint_Coupling.m`.
2. **Gender-Gap Care-Bandwidth `L_rel`, `Sector 4A` Retention, & Upfront `OPEX -> Debt -> r_sov_spread` Routing (`Opts.Enable_GenderGap_GE_Feedback`, default `false`; `Resolve_GenderGap_Spatial_GE_Feedback.m`):** Compressing the Waring/ECE unpaid-care penalty (`Gates 1–2` `[Ref 11]` and Finnish *Kotihoidontuki* home-care trap reform `[Ref 52]`) raises female intensive/extensive labour hours (`L_rel_mult_TxN`), while Oaxaca–Blinder occupational parity (`C25` Pay Equity / *Sote* clinical harmonization and `C09` educator parity) compresses skilled emigration (`Emig_Rate_Path`) and adds `S3` clinical/educator slack (`Channel 25`). To prevent free-lunch accounting, directional `C25` and `C09` upfront wage `OPEX` accumulates causally into transitional net sovereign debt (`Channel 26`) over the capability payback constant $\tau_{\mathrm{payback}}$ and enters `r_ann_t` and `r_cap_TxN` via `r_sov_spread_add_T` (`0.00e+00` pre-unlock leakage across Two-Key `MIT` branches).
3. **Top-1% Pareto Trust-Leakage & Guvenen `a_f_grid` Equity-Rotation Audit (`Opts.Enable_ParetoTaxBase_Audit`, default `false`; `Compute_Satellite_Spatial_GE_Comparison_Ledger.m`):** `sat_pareto_top1_wealth` carries zero utility weight (`0.0`) in newborn `% CE` (`[Ref 33]`, `[Ref 58]`) and leaves canonical `Table 30` phased electorate approval and `Table 31` `Omega_reinv` (`per 3-yr wave`) at `0-ULP` parity. When enabled, the audit quantifies statutory family-trust and closely-held holding-company leakage (`pareto_trust_shield_leakage`), bounds look-through enforcement recovery as an unbooked annual memo flow (`pareto_audit_trust_enforcement_recover`), and tracks the composition shift from passive top-1% land/property holdings toward productive `z_h` entrepreneurial equity on the 41-rung Guvenen `a_f_grid`.

#### Table 2W.4 — Verified Closed-Loop Satellite Spatial GE Feedback & Top-1% Pareto Tax-Base Audit Across Calibrated Twins (`Table 45`)

*Horizon & basis:* `CE_SS1` evaluates the Generation 1 (`SS1`, 20–30 year) foundation; `CE_SS2` evaluates the Generation 2 (`SS2`) reference option unlocked by `SS1` under Two-Key `MIT` branching (`Anticipate_SS2 = false`). `Table 31` `Omega_reinv` is reported in billions of domestic currency (`BNZD` / `BEUR`) per 3-year wave, and unbooked recoverable trust-leakage memo flows are reported in billions of domestic currency per year (`BCurr/yr`).

| Profile Twin (`ISO`) | Feedback Mode | `CE_SS1` (`%`) | `dCE_SS1` (`pp`) | `CE_SS2` (`%`) | `dCE_SS2` (`pp`) | Primate `Q_mult` (End) | National `L_rel` (End) | National `dEmig` (`pp`) | `Table 30` Approval (`%`) | `Table 31` `Omega_reinv` (`BCurr/3-yr`) | Unbooked Trust Recovery (`BCurr/yr`) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **`NZ_Dunedin1972`** (`NZD`) | `Baseline_OFF` | `+23.59%` | `0.00` | `+31.17%` | `0.00` | `0.9030` | `1.0000` | `0.00` | `79.49%` | `22.73` | `3.47` |
| **`NZ_Dunedin1972`** (`NZD`) | `Transit250m_ON` | `+25.25%` | `+1.66` | `+33.64%` | `+2.47` | `0.7836` | `1.0050` | `0.00` | `79.49%` | `22.73` | `3.47` |
| **`NZ_Dunedin1972`** (`NZD`) | `Joint_Satellite_GE_ON` | `+25.36%` | `+1.76` | `+33.78%` | `+2.61` | `0.7836` | `1.0148` | `-0.36` | `79.49%` | `22.73` | `3.47` |
| **`NZ_GUiNZ2009`** (`NZD`) | `Baseline_OFF` | `+23.59%` | `0.00` | `+31.17%` | `0.00` | `0.8986` | `1.0000` | `0.00` | `78.44%` | `22.62` | `3.45` |
| **`NZ_GUiNZ2009`** (`NZD`) | `Transit250m_ON` | `+25.26%` | `+1.67` | `+33.66%` | `+2.49` | `0.7790` | `1.0057` | `0.00` | `78.44%` | `22.62` | `3.45` |
| **`NZ_GUiNZ2009`** (`NZD`) | `Joint_Satellite_GE_ON` | `+25.36%` | `+1.77` | `+33.80%` | `+2.63` | `0.7790` | `1.0155` | `-0.36` | `78.44%` | `22.62` | `3.45` |
| **`FI_FBC1987`** (`EUR`) | `Baseline_OFF` | `+6.34%` | `0.00` | `+13.61%` | `0.00` | `0.8924` | `1.0000` | `0.00` | `89.61%` | `12.73` | `0.80` |
| **`FI_FBC1987`** (`EUR`) | `Transit250m_ON` | `+6.61%` | `+0.27` | `+14.30%` | `+0.69` | `0.8548` | `1.0030` | `0.00` | `89.61%` | `12.73` | `0.80` |
| **`FI_FBC1987`** (`EUR`) | `Joint_Satellite_GE_ON` | `+6.64%` | `+0.30` | `+14.46%` | `+0.85` | `0.8527` | `1.0174` | `-0.07` | `89.61%` | `12.73` | `0.80` |

### 5.6 Opt-In Pattern C Gendered 2W Wellbeing, KiwiSaver & Care-Time Telemetry, and Bellman/GE Policy Sweeps

Whereas `Enable_GenderGap_GE_Feedback` (§5.5) couples the reduced-form `sat_gender_pay_gap` satellite channel onto the unisex transition path, setting **`Enable_Gender_PType = true`** (`false` by default for `0-ULP` baseline identity) activates **Pattern C Gender `PType`** directly inside the 5D Bellman, sparse forward-mixing, and spatial GE stack (`Solve_VFI_PhaseSplit.m`, `Compute_Spatial_Welfare_Decomposition.m`, `Compute_Gender_Wellbeing_Telemetry.m`, `Compute_Migration_Disruption_Ledger.m`, and `Compute_Gender_Policy_Sweep_Ledger.m`):

1. **Two-Stage Predictor-Corrector Bellman & True-Residual Secant GE Closure (`Compute_Spatial_Welfare_Decomposition.m`, `Compute_Gender_Policy_Sweep_Ledger.m`):** Expanding household permanent types to `HH_<Reg>_F` and `HH_<Reg>_M` routes gender-specific survival schedules (`sj_F`, `sj_M`), lifecycle earnings efficiency (`eta_age_F`, `eta_age_M`), and Phase-2 parenting-care weight multipliers (`omega_ic_mult_F`, `omega_ic_mult_M`) through the unchanged 5D compiled Bellman kernels. Stage 1 (`GenderCollapsePhases = [1, 2]`) pools continuation values across `(F, M)` at `j_s2_end + 1` to converge initial factor prices, Issue #73 supply-wedged `G_ece_stage1`/`G_ece_stage2`, and dynastic `h_par_mean` at `~1.03x` Phase-2 VFI cost; Stage 2 (`GenderCollapsePhases = []`) polishes the uncollapsed 8-PType (or 16-PType with Tier-2 `Anchored`/`Newcomer` migration) equilibrium via non-ratcheting componentwise secant steps evaluated strictly on the undamped fixed-point operator residual (`< 1e-5`), while `Eval_Educator_Workforce_Operator.m` activates its female-share-weighted (`Educator_Female_Share`) private outside-option wage hook (`Gender_Baumol_Hook_Active = true`).
2. **Read-Only Gendered 2W CEW, KiwiSaver Retirement-Entry Balance Gap, & `168.0 hr/wk` Care-Time Telemetry (`Compute_Gender_Wellbeing_Telemetry.m`):** Without mutating solved states (`0-ULP` downstream isolation; exact `< 1e-12` zero gender gap under `F == M` symmetry), the telemetry ledger extracts: (i) female versus male survival-horizon-normalized (`D_eff_F`, `D_eff_M`) 2W consumption-equivalent welfare across stages (`CE_Stage_F`, `CE_Stage_M`), wealth-human-capital quintiles (`CE_Quint_F`, `CE_Quint_M`), and tenure/age cohorts (`CE_Tenure_F`, `CE_Tenure_M`); (ii) simulated retirement-entry (`Jr`) male-over-female liquid-asset / KiwiSaver balance advantage benchmarked against declarative YAML administrative bounds (`profiles/*/profile.yaml`, anchored to Te Ara Ahunga Ora Retirement Commission and Melville Jessup Weaver KiwiSaver demographic benchmarks showing ~24%–25% overall male balance advantage despite higher female contribution participation); and (iii) Phase-2 fertile-window (`j_s1_start : j_s2_end`) labor supply, discrete parenting enrichment `ic`, and `168.0 hr/wk` ICATUS/HETUS weekly unpaid care hours (`[Ref 47]`, `[Ref 65]`, `[Ref 71]`).
3. **Multi-Twin Bellman & GE Policy Sweeps (`Compute_Gender_Policy_Sweep_Ledger.m` across `NZ_Dunedin1972`, `FI_FBC1987`, & `SE_SCB1987`):** Real-stack atomic commitment sweeps (`< 1e-13` zero-dial `u = 0` identity; `< 1e-12` `10x` currency-scale invariance across `NZD`, `EUR`, and `SEK`; zero floating-point magic literals) confirm four structural comparative statics that a unisex core cannot resolve:
   * **Universal Stage-1 ECE Expansion (`+C03`, `+C71` vs. `-C03`):** Expanding public early-childhood infrastructure (`G_ece_stage1`: `+C71 > +C03 > SS0 > -C03`) substitutes public capability throughput for private out-of-pocket `ic` outlays, monotonically relieving mothers' weekly unpaid care hours while raising fertile-cohort dynastic human capital and lifting female Stage-3 CEW strictly above male CEW (`+C71 > +C03 > 0 > -C03` on `NZ_Dunedin1972` `[Ref 11]`).
   * ***Kaiako* & Teacher Real Pay Parity (`+C09` vs. `-C09`, Issue #73 Gender Baumol Hook):** Funding educator relative-wage parity raises `Educator_Female_Pay_Parity_Vec` and effective regional `G_ece_stage1` across all three twins, delivering positive fixed-`jDist` Stage-2 female Bellman CEW and a strictly positive Stage-3 Female-minus-Male CEW wedge (`+C09 > 0 > -C09`).
   * **`l = 0` Work-Test Exclusion vs. Ex-Ante Launch Relief (`-C12` vs. `+C12`):** Conditioning family/perinatal support on active paid hours (`-C12`) excludes liquidity- and care-constrained `l = 0` mothers at the `ic` corner, inflicting steeper female than male Stage-3 welfare losses on `NZ_Dunedin1972` and `SE_SCB1987` (`CE_F < CE_M < 0`), whereas ex-ante youth/corner relief (`+C12`) lifts `CE_F > CE_M > 0`.
   * **Pension Eligibility Age & Grandparental *Kuia* / *Isovanhemmat* Care (`+C78` `Super-64` vs. `-C78` `Super-70`):** Opening `Super-64` (`+C78`) expands extended-family `K_whanau` care capacity, strengthens `PreParenting` stay-pull in `Compute_Migration_Disruption_Ledger.m`, and lifts female Stage-3 CEW strictly above male CEW across `NZ`, `FI`, and `SE`; conversely, `Super-70` austerity (`-C78`) compresses `K_whanau` and induces female-exceeding-male forced `Retirement` seam `Push` displacement (`[Ref 26]`).

---

## 6. Anticipated Referee Objections and Structural Defenses

1. **"Over-Parameterization / `76 x 28` Free Degrees of Freedom":** *Mapping an OLG model onto 76 indicators introduces dozens of loading weights that could be tuned to favor preferred policies.*
   * **Defense:** Zero parameters in the 5D/7D/8D Bellman household/firm core were estimated against the 76 dashboard indicators (`0-ULP` upstream isolation), `Project_Policy_To_Wellbeing.m` contains zero policy-ID branches and zero unwhitelisted `.m` float literals, and the entire `[76 x 28]` `P_Loadings` matrix plus all `26` physical channel scales are locked `0-ULP` out-of-sample on Finland (`FI_FBC1987`)—sitting downstream of a structural core independently validated across three sovereign twins (`NZ x FI x SE`, `Tables 48, 48B, & 49`) and audited under the `[E1 + E2]` fiduciary firewall in [Document 5](./Document%205.md).
2. **"Why Not Monetize into `CBAx` Shadow Dollars?":** *Treasury `CBAx` already assigns willingness-to-pay multipliers to social impacts; why maintain 76 separate indicators across 5 planes?*
   * **Defense:** `IGWelfare` already reports audited `ACC` / `CBAx` cash-flow valuations (`Table 16`, `3.83x` Whole-Compact ROI; `2.26x` pure Stack-1 `BCR_2`) where monetization is actuarially valid. Extending shadow dollars across non-market planes violates **plane orthogonality**: in `test_wellbeing_projection_ledger.m`, a pure `Nature` shock (`fossil_import_mult = -1.0`) cuts `AIR_01` hospitalizations (`-16.0 per 100k`) with `< 1e-15` leakage into `ECON_03` child material hardship. Collapsing planes into synthetic dollars lets cash gains mask physical ecological or child-safety breaches and forces fabricated prices onto the `13` `ker(H)` nullspace indicators.
3. **"Conflating Hard Structural Observables with Soft Subjective Surveys":** *Subjective life-satisfaction and institutional-trust scores (`SUBJ_02..07`, `GOVN_03..04`) are soft survey proxies.*
   * **Defense:** `Table 44C` ranks policies independently on **`Tier A` alone (`30` direct structural observables: `WB_TierA_Rank`)** and defines `L1_Minus_TierA_Rank` strictly against `Tier A`. Every rank reversal in Table 2W.3 holds on the `30` hard `Tier A` observables without relying on a single `Tier B` survey proxy.
4. **"Tight `SS2` Regional Dispersion on the Radar Chart":** *`Panel D` of Figure 2W.1 shows wide `SS0` regional inequality converging onto a tight `SS2` polygon; does that overstate regional convergence?*
   * **Defense:** Plotting `SS1` (`Phase 1 Foundation`) explicitly exposes substantial remaining mid-transition regional spread while showing the lagging `SS1` region clearing the leading `SS0` ring. By `SS2`, logistic boundary compression near universal physical floors (`94.4%` drinking-water compliance, `2.0%` child material hardship, `2.4%` youth `NEET`) naturally narrows percentage-point dispersion once binding bottlenecks (`60.0% -> 15.6%` `Sector 4B` backlog under `phi = 0` national equalization and `Auckland` rent cooling via the `1.5%` LVT ramp) are removed. Steady-state polygons trace expected structural incidence rather than unmodeled local weather or firm shocks.
5. **"Cross-Country Cultural & Institutional Baseline Differences":** *Self-reported adult health (`HLTH_05`: FI `79.5%` vs. NZ `85.5%`) and median net worth (`ECON_10`: FI `114 kEUR` ex-statutory `TyEL` pension wealth vs. NZ `397 kNZD`) reflect national reporting norms and pension accounting.*
   * **Defense:** Each twin anchors `y_SS0` to its own official statistical agency (`Stats NZ` vs. `Tilastokeskus`/`THL`/`SYKE`), while policy evaluation operates strictly on **within-country link shifts** $`\Delta \eta(\mathbf{u}) = \mathbf{P} \Delta \tilde{\mathbf{x}}(\mathbf{u})`$ under frozen `P_Loadings` and tests institutional mechanisms via internal counterfactual waves on the same Finnish anchor (`FI_W4` vs. `FI_CF1`; `FI_W4` vs. `FI_CF2`; `FI25_Aspect2`).

---

## 7. Schema, Artifact, and Cross-Platform Replication Manifest

* **Declarative Profile Specifications (`profiles/`):**
  * [`profiles/NZ_Dunedin1972/wellbeing/nz_wellbeing_projection.yaml`](./profiles/NZ_Dunedin1972/wellbeing/nz_wellbeing_projection.yaml) (`Schema_Version: "1.0"`, `Framework: "Nga_Tutohu_Aotearoa_76"`, inherited `0-ULP` by `NZ_GUiNZ2009`).
  * [`profiles/FI_FBC1987/wellbeing/fi_wellbeing_projection.yaml`](./profiles/FI_FBC1987/wellbeing/fi_wellbeing_projection.yaml) (`Schema_Version: "1.0"`, `Framework: "Nga_Tutohu_Aotearoa_76_FI_Twin"`, shared `0-ULP` with `FI_Peruskoulu1967`).
* **Exported RFC-4180 Audit Tables (`output/`):**
  * `Table 44` (`19` columns, `1 header + 76 rows`): [`Table44_NZ_Wellbeing_Projection_NZ_Dunedin1972.csv`](./output/NZ_Dunedin1972/Table44_NZ_Wellbeing_Projection_NZ_Dunedin1972.csv), [`Table44_NZ_Wellbeing_Projection_NZ_GUiNZ2009.csv`](./output/NZ_GUiNZ2009/Table44_NZ_Wellbeing_Projection_NZ_GUiNZ2009.csv), and [`Table44_FI_Wellbeing_Projection_FI_FBC1987.csv`](./output/FI_FBC1987/Table44_FI_Wellbeing_Projection_FI_FBC1987.csv).
  * `Table 44B` (`18` columns, `1 header + 76 rows`): [`Table44B_NZ_Wellbeing_Regional_Rollup_NZ_Dunedin1972.csv`](./output/NZ_Dunedin1972/Table44B_NZ_Wellbeing_Regional_Rollup_NZ_Dunedin1972.csv), [`Table44B_NZ_Wellbeing_Regional_Rollup_NZ_GUiNZ2009.csv`](./output/NZ_GUiNZ2009/Table44B_NZ_Wellbeing_Regional_Rollup_NZ_GUiNZ2009.csv), and [`Table44B_FI_Wellbeing_Regional_Rollup_FI_FBC1987.csv`](./output/FI_FBC1987/Table44B_FI_Wellbeing_Regional_Rollup_FI_FBC1987.csv).
  * `Table 44C` (`46` columns, `1 header + 13 regimes`): [`Table44C_Policy_Wellbeing_Vs_Silos_NZ_Dunedin1972.csv`](./output/NZ_Dunedin1972/Table44C_Policy_Wellbeing_Vs_Silos_NZ_Dunedin1972.csv) and [`Table44C_Policy_Wellbeing_Vs_Silos_FI_FBC1987.csv`](./output/FI_FBC1987/Table44C_Policy_Wellbeing_Vs_Silos_FI_FBC1987.csv).
* **Cross-Twin Browser Telemetry & Schema Registry (`NZ_Dunedin1972`, `NZ_GUiNZ2009`, `FI_FBC1987`, `SE_SCB1987`):**
  * All exported `Table 44–44C` ledgers validate against [`schemas/data_dictionary.yaml`](./schemas/data_dictionary.yaml) ([`docs/DATA_DICTIONARY.md`](./docs/DATA_DICTIONARY.md), `311` CSVs across four profiles) and align with the live 4-twin telemetry suite in [`docs/igwelfare_policy_mirage_explorer.html`](./docs/igwelfare_policy_mirage_explorer.html), [`docs/igwelfare_clearinghouse_explorer.html`](./docs/igwelfare_clearinghouse_explorer.html), and [`docs/igwelfare_sankey_explorer.html`](./docs/igwelfare_sankey_explorer.html) (operational workflows in [Document 4](./Document%204.md)).
* **UN *Counting What Counts* (`UN-31`) Schema & Downstream Satellite Modules:**
  * [`profiles/shared/wellbeing/un_beyond_gdp_31_projection.yaml`](./profiles/shared/wellbeing/un_beyond_gdp_31_projection.yaml), `src/data/Load_UN31_Projection_Spec.m`, `src/ledgers/Compute_Wellbeing_Satellites.m`, and `src/ledgers/Compute_UN31_Transition_Trajectory.m` (opt-in `Table44_UN31_Transition_<Profile_ID>.csv` trajectory export).
* **Automated Regression & Hygiene Verification (`tests/`, `12` dedicated suites within the `115`-suite repository gate):**
  * `tests/test_wellbeing_projection_spec.m`, `tests/test_wellbeing_projection_ledger.m`, `tests/test_wellbeing_spatial_rollup.m`, `tests/test_policy_wellbeing_bridge.m`, `tests/test_policy_wellbeing_comparison_ledger.m`, `tests/test_plot_policy_wellbeing_vs_silos.m`, `tests/test_finland_wellbeing_twin.m`, `tests/test_wellbeing_satellite_spec.m`, `tests/test_un31_projection_spec.m`, `tests/test_wellbeing_satellites.m`, `tests/test_policy_wellbeing_satellites_bridge.m`, and `tests/test_un31_transition_trajectory.m` (all temporary test I/O isolated to `tempname()`, leaving `tests/output/` golden-master fixtures untouched).
  * Pattern C Gender `PType`, Educator Workforce, & Lifecycle Migration suites (`Waves M0–G4`): `tests/test_educator_workforce_overlay_schema.m`, `tests/test_educator_workforce_operator.m`, `tests/test_wave_g1_gender_ptype_schema.m`, `tests/test_wave_g2_phase_split_gender.m`, `tests/test_wave_g3_gender_ge_and_mixing.m`, `tests/test_wave_g4_1_gender_cew_kiwisaver_care.m`, `tests/test_wave_g4_2_migration_gender_ledger.m`, and `tests/test_wave_g4_3_gender_policy_sweeps.m`.

---

## References

All citations in `Document 2W` map directly to verified, downloadable items in the consolidated Master Reference Library in **[Document 2G (§4)](./Document%202G.md)**:

* **[Ref 9]** (`Folder 1`): Baqaee & Farhi (2019), non-linear network shock amplification beyond Hulten's Theorem.
* **[Ref 11]** (`Folder 2`): Cunha, Heckman, & Schennach (2010), two-stage CES cognitive and non-cognitive skill formation (`Gates 1 & 2`).
* **[Ref 29]** (`Folder 3`): Coase (1937/1960) & Ostrom (1990/1996/2010), polycentric governance and citizen co-production (`Sector 4A` & civic clubs).
* **[Ref 31]** (`Folder 4`): New Zealand Treasury (2025), *He Tirohanga Mokopuna 2025* (`ltfs-2025.pdf`, unstabilized `LTFM` debt-drift baseline).
* **[Ref 32]** (`Folder 4`): New Zealand Treasury (2026), *Analytical Note 26/01* (`an26-01-v2.pdf`) and *OIA Response 20250878* (`oia-20250878.pdf`, micro-to-macro agency boundary).
* **[Ref 33]** (`Folder 4`): New Zealand Treasury (2025), *CBAx Tool User Guidance* (`cbax-tool-user-guidance-nov25.pdf`, `2.0%` `SRTP` discounting and transfer non-double-counting).
* **[Ref 45]** (`Folder 5`): Berentson-Shaw (2018) & Finnish National Agency for Education / `EDUFI` (2024), *Monilukutaito (Multiliteracy)* epistemic resilience framework (`C29`).
* **[Ref 47]** (`Folder 5`) & **[Ref 71]** (`Folder 8`): Waring (1988), Keuning (`NAMEA`/`SESAME`), Stats NZ *Time Use Survey (`TUS`)*, and Statistics Finland *Ajankäyttö 2020–2021* (`168.0 hr/wk` physical time closure).
* **[Ref 52]** (`Folder 6`): Pekkarinen, Uusitalo, & Kerr (2009) (*Peruskoulu* mobility) and `THL` *1987 Finnish Birth Cohort (`FI_FBC1987`)* (Paananen & Gissler, 2012).
* **[Ref 58]** (`Folder 6`): Atkinson (2005) & Stiglitz, Sen, & Fitoussi (2009), multi-dimensional quality-of-life accounting vs. single-scalar monetization.
* **[Ref 60]** (`Folder 6`): Topkis (1998), *Supermodularity and Complementarity* (non-additive policy pair operators).
* **[Ref 65]** (`Folder 7`): Phillips (1950 *Economica*; 1954 *Economic Journal*) closed-loop MONIAC hydraulics and `PID` feedback stabilization; Stuelpnagel (1964 *SIAM Review*) topological `SO(3)` gimbal-lock theorem; and Magnus, Pijls, & Sentana (2021 *JEDC* / Tinbergen Institute `TI 20-035/III`) orthogonal rotation Jacobian singularities.
* **[Ref 72]** (`Folder 8`): Mizdrak et al. (2019/2023), Otago `BODE³` active-transport health and hospitalisation dividends (`C32`).
* **[Ref 74]** (`Folder 8`): United Nations et al. (2021), *System of Environmental-Economic Accounting — Ecosystem Accounting (`SEEA-EA`)*.
* **[Ref 75]** (`Folder 8`): `NIWA` (2023), `PCE` (2021/2024), & Cyclone Gabrielle audits (`+73.3%` `-C31` sensor-darkening noise inflation).
* **[Ref 79]** (`Folder 8`): New Zealand Treasury (*Living Standards Framework 2021*, *He Ara Waiora*, *Te Tai Waiora 2022*) & `WEAll Aotearoa` (*Public Finance Act Submission*, July 2025; *Blueprint for Prosperity*, May 2026).
* **[Ref 80]** (`Folder 8`): Stats NZ (*Ngā Tūtohu Aotearoa – Indicators Aotearoa New Zealand* & *Housing in Aotearoa 2020/2025*), BRANZ (`SR372`, `SR452`), and Finnish register authorities (`Tilastokeskus`, `THL` *Sotkanet*/*Kouluterveyskysely*/*Lastensuojelu*, `SYKE` `YKR`, `OPH` *Kouluruokailu*).
* **[Ref 88]** (`Folder 9`): Tiemann & Kirkby (2026), `VFIToolkit` / `UFHorz` experience-asset OLG solvers (`1.0x` state-space preservation).
* **[Ref 91]** (`Folder 10`): `NGFS` & `BIS` (2023–2025), compound polycrisis and reverse stress-testing methodologies.
