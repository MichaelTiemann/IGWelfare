# IGWelfare: Intergenerational Welfare, Capital Allocation, & Human Potential in New Zealand

This repository contains the quantitative general-equilibrium model, zero-install HTML5 interactive policy explorers (`igwelfare_policy_mirage_explorer.html`, `igwelfare_clearinghouse_explorer.html`), replication suite, and monograph series for evaluating intergenerational welfare, spatial housing dynamics, human capability formation, and long-run fiscal solvency across 5-region (and 4-region `Rural`-rollup) spatial layouts plus an endogenous international emigration margin using **Economic Tomography** atop a GPU- and multi-core-accelerated Overlapping Generations (OLG) framework. Anchored in Aotearoa New Zealand (`NZ_Dunedin1972`, `NZ_GUiNZ2009`), the country-agnostic data and policy stack also ships with calibrated empirical twins for Finland (`FI_Peruskoulu1967`, `FI_FBC1987`) and `TEMPLATE_Profile` for custom jurisdictions.

---

## 🌟 Headline Discovery: The Power of Dynamic Complementarity

Evaluating policy levers in isolation misses nearly a third of the core macroeconomic harvest. Under the statutory **50/50 debt-sinking and public-infrastructure protocol** (`Table 1` & `Table 19E`), when early human capability formation, spatial housing and enterprise tax rebalancing, and actuarial debt retirement operate together as one coupled 5D Bellman general equilibrium, **31.6% (+6.39% CE) of New Zealand's +20.19% CE core long-run welfare gain** (`+13.80% CE` from 7 isolated instruments + `+6.39% CE` from 4 non-linear **Dynamic Complementarity Wedges ★**, rising to **`+18.48%`–`+22.06% CE`** with the Arts & Civic Mycelium layer; **`+20.34% CE`** in calibrated Finland twin `FI_FBC1987`) is generated strictly by cross-domain synergy—while `Table 36` proves the statutory 50/50 rule captures within **`+0.098 pp` CE** of the unconstrained dynamic GE optimum (`s_infra* = 55.2%`):

[![Constructive 11-Layer Synergy Attribution: 7 Isolated Factors + 4 Dynamic Complementarity Wedges](output/NZ_Dunedin1972/Fig_Counterfactual_8Scenarios_SS1_SS2_Dunedin_22.png)](output/NZ_Dunedin1972/Fig_Counterfactual_8Scenarios_SS1_SS2_Dunedin_22.png)

*(Read the Monograph Suite below to learn what these four complementarity wedges are, how they interact across regions, and why Aotearoa can achieve them inside a single parliamentary cycle.)*

---

## 🔍 Explore the Lifecycle Ledgers: Population Fates & Fiscal Flows

Every ribbon in our lifecycle Sankey diagrams traces 60,000 newborn lives—and every private and public dollar—from Birth (Age 0) through Retirement across the Status Quo (*SS0*), Phase 1 Incubation (*SS1*), and Phase 2 Harvest (*SS2*). 

Click the preview charts below to view the high-resolution comparisons, or open the **Interactive HTML5 + SVG Sankey Explorers** in [`output/NZ_Dunedin1972/`](output/NZ_Dunedin1972/) to click on any node or ribbon and inspect the underlying equations, empirical data, and literature:

| **Population Cohort Fates (5 Stages, 18 Nodes)** | **Lifecycle Fiscal Ledger (6 Gates, 29 Nodes)** |
| :---: | :---: |
| [![5-Stage Population Cohort Fates Sankey](output/NZ_Dunedin1972/Fig_ChildFates_5Stage_2Panel_National_Dunedin_22.png)](output/NZ_Dunedin1972/Fig_ChildFates_5Stage_2Panel_National_Dunedin_22.png) | [![6-Gate Lifecycle Fiscal Ledger Sankey](output/NZ_Dunedin1972/Fig_ChildFiscal_6Gate_2Panel_National_Dunedin_22.png)](output/NZ_Dunedin1972/Fig_ChildFiscal_6Gate_2Panel_National_Dunedin_22.png) |
| **Interactive Fates Explorers (Download/Open HTML):**<br>[`SS0` Status Quo](output/NZ_Dunedin1972/Interactive_ChildFates_SS0_National.html) · [`SS1` Phase 1](output/NZ_Dunedin1972/Interactive_ChildFates_SS1_National.html) · [`SS2` Phase 2](output/NZ_Dunedin1972/Interactive_ChildFates_SS2_National.html) | **Interactive Fiscal Explorers (Download/Open HTML):**<br>[`SS0` Status Quo](output/NZ_Dunedin1972/Interactive_ChildFiscal_SS0_National.html) · [`SS1` Phase 1](output/NZ_Dunedin1972/Interactive_ChildFiscal_SS1_National.html) · [`SS2` Phase 2](output/NZ_Dunedin1972/Interactive_ChildFiscal_SS2_National.html) |

> **Tip for Interactive `.html` Files:** GitHub shows raw source code when clicking `.html` files in the repository tree. To play with the interactive diagrams, either clone the repo and open the `.html` files locally in any browser, or paste the GitHub file URL into [htmlpreview.github.io](https://htmlpreview.github.io/).

---

## 📚 Monograph Suite & Reading Guide

Before running the code, consult the six companion documents in the repository root, organized around three core questions:

### 1. *How Do We Calculate These Impacts?* (Strategy, Policy & Audit)
* **[Document 1C.md](Document%201C.md) (*Flying, Not Floundering — Executive Brief & Suite Guide*):** A standalone 6-page broad-circulation executive digest and role-based reading guide.
* **[Document 1A.md](Document%201A.md) (*Multi-Audience Strategic Monograph*):** Targeted briefings for five core audiences, the three coupled lifecycle aspects, the 5-Stage Population and 6-Gate Fiscal Sankey ledgers, the 10-Tier Survey-Anchored wealth incidence, the Year-5 ACC Actuarial Continuation Audit, and 12 international benchmarks.
* **[Document 1B.md](Document%201B.md) (*Strategy & Policy Answer Key*):** Line-item cross-reference mapping every claim, table, and figure in Documents 1A, 1C, and 3 to exact MATLAB/Octave modules, VFI Toolkit variables, structural equations, and CSV/PNG outputs—including the 15-Commitment Policy Composition Stress-Test (`Compose_Policy_Bundle.m`).
* **[Document 1D.md](Document%201D.md) (*Te Kāhui Waka Sequencing*):** 13-wave phased rollout eliminating workforce bottlenecks and Year-3 fiscal capital-at-risk.
* **[Document 1E.md](Document%201E.md) (*Grassroots Civic Capacity, Pro-Social Belonging & the Social ROI of "Joining"*):** Synthesizes *Join or Die* (Putnam) and *The Price of Privilege* (Levine) across six community/creative club pillars, pricing the Universal NZD 500/yr Joiner Passport and modeling the **Arts & Civic Mycelium additionality layer** (`+0.49% CE` psychosocial wedge `L03E`, `+1.89% CE` total Arts & Civic lift to `+22.06% CE` in `Table 19E`).
* **[Document 1F.md](Document%201F.md) (*Polycentric Democracy, Contingent Endorsements & the Citizens' Assembly Compact*):** Five-lane deliberative compact using ranged contingent endorsements reconciled on the open-source `IGWelfare` ledger.
* **[Document 1G.md](Document%201G.md) (*Sustainability, Treaty Obligations, and All-Hazards Economic Resilience*):** Opt-in (`Enable_Resilience = true`, `0-ULP` isolated when `false`) all-hazards stress tomography across five native-unit absorptive slack stocks (`S1`–`S5`) and seven orthogonal shocks (`H1`–`H7`, plus polycrisis rays `H8`–`H9`), resolving the small-country `NDC` paradox, primary-sector transition deferral (`H7 -> H1/H2/H3`), *Te Tiriti* / `Taiao` co-governance, and Treasury's 75-year decadal debt ratchet (`+6.42 pp CE` / `NZD 1,077.3B` `PV2%` Real-Option Value; `+2.16 pp CE` `Zero-Tier-3` floor).

### 2. *What Mathematical Tools Do We Use?* (Technical Specification & Methodology)
* **[Document 2.md](Document%202.md) / [Document 2A.md](Document%202A.md), [2B](Document%202C.md), [2C](Document%202E.md), [2D](Document%202F.md), & [2E](Document%202G.md) (*Technical Documentation & Model Specification Guide*):** Complete 10-PType (5-Region `Rural_North`, `Rural_South`, `Small`, `Large`, `Auckland` + `Abroad`, with exact 4-Region `Rural` rollup parity) Mixed Finite/Infinite-Horizon Bellman equations, exact $`\Delta t`$-scaling laws, 2-node North/South HVDC & datacenter exergy overlay, 8D `(j, f)` fertility DAG extension, 4-tier epistemic parameter pipeline, and codebase manifest.
* **[Document 2T.md](Document%202T.md) (*"Thick" vs. "Thin" Numbers in Quantitative Public Policy*):** Standalone technical tutorial on dimension-free state-contingent conditioning—solving comonotonic tail risks on the GPU/multi-core state manifold at zero additional grid-dimension cost.
* **[Document 2R.md](Document%202R.md) (*Technical Specification: Unpriced Resilience Slack, Orthogonal Shock Physics, and Stress Tomography*):** Formal equations for queueing-convexity slack gates, sub-critical cascade resolvents, `1.0x`-Kronecker `O(1)` precautionary Bellman tail reweighting, 60-step reverse stress-test bisection frontiers (`H1`–`H9`), 75-year decadal ratchet dynamics, and `Zero-Tier-3` evidentiary bounds (`Tables 37–41`).
* **[GLOSSARY.md](GLOSSARY.md) (*Master Glossary, Ledger Index, & Institutional Reference Guide*):** Single-stop reference mapping all `src/ledgers/` accounting modules (including `Compute_Local_Rates_And_Infra_Dividend_Ledger.m`, Referee Defense, & Dynamic Surplus Portfolio ledgers `Tables 27–36`), `Local_Government_Overlay` Crown-vs.-Council Rates decomposition, `SS0 / SS1 / SS2` tax-and-spend rules, `s_debt*` / `s_infra*` portfolio optimality, `psi*_2pct` efficacy floors, Dual-Track `0A / 0B` cohort incidence, `Plans A / B / C`, Treasury `OIA 20250878` & `LTFM` / `CBAx` / `ACC` definitions, Nobel Prize foundations, 5 sectors, 3 Aspects, 5 Citizens' Assemblies (`GREEN / AMBER / RED` triggers), navigational-to-control-theory translations, and the International Near-Peer Statistical Abstract.

### 3. *What Do Our Calculations Mean for Working Together?* (Coalition, Biophysical & Public Synthesis)
* **[Document 3.md](Document%203.md) (*Leaving Our Silos, Lifting All Boats*):** Maps the 11-layer constructive synergy stack onto New Zealand's four policy constituencies (*Children & Youth*, *WellBeing & Housing*, *GrowthNZ & Venture*, and *Fiscal Stewards*), contrasting standalone silos and 6-year "Stop-Go" political cycles against the Treasury LTFM sinkhole and a 3%-of-GDP defense commitment.
* **[Document 4.md](Document%204.md) (*Economic Tomography & Telemetry — A Diagnostic Field Guide to the `IGWelfare` Explorers*):** Practical diagnostic field guide covering the Four-Tier Epistemic Architecture and three canonical thick-number applications—Three-Archetype Debt/GDP Numerator/Denominator Tomography, Four-Plane Native-Unit Pathology Scans, and Thin Scalar Risk/Carbon Accounting vs. Multi-Plane Resilience Tomography—paired with a browser explorer workbook.
* **Unified 5-Sector Small-Open-Economy, 2-Node HVDC & Biophysical Engine ([Documents 2A](Document%202A.md), [2B](Document%202C.md), & [1F](Document%201F.md)):** Couples the 5-Region + `Abroad` Spatial OLG core (`Rural_North`, `Rural_South`, `Small`, `Large`, `Auckland`, rolling up cleanly to canonical 4-Region `Rural` + `Urban`) directly with **5-Sector Open-Economy (`S1`–`S5`)** production, external accounts, and a **2-Node (`North` / `South`) Cook Strait HVDC & Datacenter Exergy Overlay** (`T_S_to_N`, congestion shadow price `mu_HVDC`, and island firming/interruptibility conditionality dials `phi_DC_N`, `phi_DC_S` in `[0, 1]^2`)—integrating Keen–Ayres useful-work exergy ($`e_N = 0.88`$ vs. $`e_F = 0.30`$), the Three-Tier `SNA` / Atkinson–Waring Care Scorecard (`79,000 FTE` volunteers), Ostrom Public-Asset Stewardship vs. Fire-Sale Privatization, Non-Minimum-Phase boundary-actuator (**Trim-Tab**) control (`51.9x` seed-to-system gain and `10.6-yr` cash `OBEGAL` observability lag), **Starting XV + Impact Bench** evidence-governed cohort staging, the *Matakahi* co-design socket for *Te Ōhanga Māori*, and the *Knowable / Decidable / Defensible / Achievable* Citizens' Assembly epistemology.

---

## 💻 System Requirements & Cross-Platform Setup

`IGWelfare` runs natively on **both MATLAB (GPU or multi-core CPU) and GNU Octave (headless multi-core CPU)** using a unified workspace bootstrap (`setup_igw_paths.m`; see **[USER_GUIDE.md](USER_GUIDE.md)** for full details):

* **Option A — MATLAB:** R2025b or later (optional NVIDIA GPU with 16GB+ VRAM for full-grid 5D GPU shooting, or multi-core CPU via phase-split dynamic programming).
* **Option B — GNU Octave:** Octave 8.x–11.x+ on macOS or Linux (multi-core CPU with `Solve_VFI_PhaseSplit.m`, optional persistent RAMDisk worker pool, and Qt headless graphics).
* **Dependencies:** [VFI Toolkit](https://github.com/vfitoolkit/VFIToolkit-matlab) by Robert Kirkby (or `VFIToolkit-octave` compatibility branch on GNU Octave).
* **Initialize Paths (One Line from Repo Root):**
  ```matlab
  setup_igw_paths();
  ```

---

## 🚀 Key Modular Entry Points (`pipelines/`)

All declarative calibration data, rollout schedules, policy commitments, and sectoral specs live under `profiles/<Profile_ID>/` (`NZ_Dunedin1972`, `NZ_GUiNZ2009`, `FI_Peruskoulu1967`, `FI_FBC1987`, `TEMPLATE_Profile`), while pure models, ledgers, plots, and top-level orchestrators live in `src/`, `plots/`, and `pipelines/` (see **Section 8 of [Document 2C.md](Document%202C.md)** and **[USER_GUIDE.md](USER_GUIDE.md)**):

* **Reentrant Core OLG Equilibrium, Welfare & Transition Function (`SuiteOut = Run_IGW_Spatial_Suite(SuiteOpts)`):**
  * Workspace-isolated orchestrator running `Solve_IGW_Baseline_SteadyState.m` ($`L_1`$-converged 5D baseline), `Run_LeeSeshadri_Counterfactuals.m`, `FertilityBargaining_Module.m`, `Run_Welfare_Decomposition.m`, `Solve_IGW_Transition_Path.m`, and the lifecycle Sankey, actuarial continuation (`Table 16`), 10-tier wealth resilience (`Table 17`), 11-layer synergy/mirror (`Tables 19–20`), and exergy/wedge additionality (`Tables 25–26`) suites, exporting handle-free atomic checkpoints and CSV/PNG artifacts to `output/<Profile_ID>/` and `cache/<Profile_ID>/`.
* **Canonical Two-Stage Regression & Referee-Defense Regeneration Driver (`Summary = Run_MATLAB_Test_And_Regen(Opts)`):**
  * Runs the full `86/86` regression gate followed by headless multi-profile (`NZ_Dunedin1972`, `FI_FBC1987`) regeneration of `Tables 27–36` and the 64-year (`2023–2086`) Local Council Rates & `Sector 4B` Maintenance Dividend ledger (`Compute_Local_Rates_And_Infra_Dividend_Ledger.m`, `Plot_LocalRates_And_InfraDividend.m`): Infrastructure Springboard & Job Absorption (`+319.7 kFTE` NZ / `+180.2 kFTE` FI, `Tables 27–28B`), Macro/Taylor/Efficacy Stress Tests (`psi*_2pct = 0.28` NZ / `0.27` FI, `Table 29`), Dual-Track `0A/0B` Cohort Incidence & 18-line Consolidated Crown-Local Tax-Base Audit (`86.1%` NZ / `85.9%` FI supermajority approval, `+NZD 5,858/HH/yr` NZ / `+EUR 4,158/HH/yr` FI Year-30 `Sector 4B` rates dividend, `Tables 30–31`), Frozen-Parameter Finland Out-of-Sample Register Validation (`5/5` CIs passed, `Tables 32–33`), 5D Bellman vs. Surrogate Fidelity (`RMSE = 0.25 pp`, `R^2 = 0.9963`, `Tables 34–35`), and the 16,275-node Dynamic Surplus Portfolio GE FOC solver (`Table 36`).
* **18-Commitment Policy Composition & Additionality Suite (`pipelines/Run_Policy_Composition_Suite.m`):**
  * Solves the Convention-2 signed policy algebra (`Compose_Policy_Bundle.m`) across constructive reforms, grassroots civic/arts catalysts ([Document 1E](Document%201E.md)), and retrenchment stress tests ([Document 1B §3.5](Document%201B.md)).
* **5-Sector SOE, Exergy, Waring, Public-Asset & Trim-Tab Suite (`pipelines/Run_Phase2_5Sector_Suite.m` & `plots/Plot_HelmPhysics_TrimTabs_And_CounterSteering.m`):**
  * Executes `Compute_5Sector_Exergy_Equilibrium.m` (including the 2-node North/South HVDC transfer solver `T_S_to_N`, `mu_HVDC`, exogenous `SS0` hyperscale datacenter load wedges `DC_Load_Sched_N`/`S`, and `phi_DC_N`/`S` developer-funded firming conditionality), the Three-Tier `SNA` / Atkinson–Waring Scorecard (exposing unconditioned datacenter `Y_SNA` vs. household `CE%` divergence), the `NZD 50B` Public-Asset Privatization vs. Turnaround ledger, opt-in Paris `NDC` compliance (`Params.Enable_NDC = true`; default `false` isolates domestic exergy & oil-shock `FX`), and the Non-Minimum-Phase Trim-Tab & Panic-Window counter-steering ledger ([Document 2A §2.3–2.5](Document%202A.md), [Document 2C (§5–6)](Document%202C.md) & [Document 2D (§7)](Document%202D.md)).
* **Five-Assembly Clearinghouse & Comonotonic SOE Shock-Frontier Suite (`pipelines/Run_Contingency_Suite.m`):**
  * Reconciles all 15 bilateral Citizens' Assembly contracts (`K01`–`K15`), Two-Key `Sustain_Steps` gates, and continuous comonotonic SOE shock breaking-point frontiers ([Document 1F](Document%201F.md)).
* **Opt-In Resilience, `NDC`/`SDG`, & 7-Shock Stress Tomography Suite (`SuiteOpts.Enable_Resilience = true`):**
  * Executes `Load_Resilience_And_Shock_Spec.m`, `Compute_Resilience_Slack_And_SDG_Ledger.m`, `Compute_Shock_Cascade_And_Ratchet_Ledger.m`, `Eval_Resilience_Bellman_Tail_Check.m`, and `Plot_Doc1G_*.m` across `NZ_Dunedin1972` and `FI_FBC1987` with `0-ULP` baseline isolation when disabled (`Enable_Resilience = false`), `Enable_Tier3_Cascades` toggling for `Zero-Tier-3` floors, and `Enable_Bellman_Tail_Feedback` for `1.0x`-Kronecker precautionary tail checks ([Document 1G](Document%201G.md) & [Document 2R](Document%202R.md)).

### Reference Benchmarks & Running the Automated Test Suite (`80` Tests)

Measured cold-cache end-to-end wall-clock benchmarks (`beta_hh = 0.980^dt`, `beta_firm = 0.9815^dt`, `dt = 3`, NVIDIA RTX 5090 GPU; `~1.4–1.8 min` on 8–16 worker Apple M5 Max GNU Octave pool, `~2.8–3.4 min` on WSL2 GNU Octave):
* **Core 5-Region + `Abroad` (`10-PType`, `5 x 6` Gumbel, `Rural_North` + `Rural_South` Rollup) 5D OLG Equilibrium, Decomposition & 60-Year Transition (`Run_IGW_Spatial_Suite(SuiteOpts)`):** `~75–92 s` from cold cache on RTX 5090 GPU.
* **Full Publication & Referee Suite (Core OLG + `Tables 27–36` Referee/Portfolio GE Dashboards + Local Council Rates & `Sector 4B` Dividend + 5-Sector 2-Node HVDC/Exergy/Trim-Tabs + Five-Assembly Clearinghouse + Consolidated/Crown-Only Sankeys/HTMLs + `GUiNZ` & Finland Twins + `Tables 44–44C` NZ/Finland Wellbeing Tomography + `87/87` Tests):** `~4–5 min` total cold-start GPU wall time via `Run_MATLAB_Test_And_Regen()`.

Fast, hermetic unit and wave-integration gates (`87` tests—covering 5-to-4 region schema & IIA Gumbel rollup parity to `1e-12`, iso-Bellman `Local_Government_Overlay` Council Rates & `UAGC` decomposition, 64-year `Sector 4B` preventive vs. reactive break-fix dividend & Consolidated Fiscal Sankey parity, National Equalization `phi = 0` vs. Regional Nest-Feathering `phi = 1` & Visitor-Levy counterfactuals, 2-node HVDC & `phi_DC` exergy clearing, spatial suite reentrancy, code-to-Markdown spec parity, cross-national Finland out-of-sample validation, dynamic surplus portfolio Kuhn-Tucker FOCs, referee stress ledgers, 8D fertility DAG parity, 4-Ring/SDG satellite ledgers, Wave 4 platform isolation, thick-vs-thin clearinghouse auctions, and 76-indicator *Ngā Tūtohu Aotearoa* & out-of-sample Finnish twin (`FI_FBC1987` / `FI_Peruskoulu1967`, frozen `[76 x 28]` `P_Loadings`, `70/76` Tilastokeskus/THL/SYKE register sensors, `Helsinki` 5-region rollup) `1 + 3 + 1` 5-plane wellbeing projection, `C01..C90` policy-to-wellbeing bridge, Silo `L1`/`L2` rank-reversal audit, & 5-to-8 regional conservation rollups) live in `tests/` and pass `87/87` across Windows MATLAB (CUDA), macOS, and WSL2 GNU Octave:

* **GNU Octave:** `octave --no-gui --eval "run('tests/run_all_tests.m');"`
* **MATLAB:** `matlab -batch "run('tests/run_all_tests.m');"`

---

## 📂 Outputs & Interactive Explorers (`output/<Profile_ID>/`)

Profile-scoped pipeline runs export figures and CSV tables cleanly to **`output/NZ_Dunedin1972/`**, **`output/NZ_GUiNZ2009/`**, **`output/FI_Peruskoulu1967/`**, and **`output/FI_FBC1987/`** (alongside the zero-install HTML5 Policy Mirage, Citizens' Assembly Clearinghouse, and Sankey workbenches in **[`docs/`](docs/)**, synced via `scripts/sync_html_explorers.py` with dual North/South datacenter conditionality sliders `phi_DC_N` & `phi_DC_S`, and precomputed interactive HTML5 Sankey explorers in **[`output/NZ_Dunedin1972/`](output/NZ_Dunedin1972/)**):

* **Interactive HTML5 + SVG Sankey & Policy Explorers:** Zero-dependency web diagrams (`Interactive_ChildFates_*.html`, `Interactive_ChildFiscal_*.html`, plus `docs/igwelfare_sankey_explorer.html` with `Consolidated General-Gov` vs. `Crown-Only` fiscal scope toggle and `Local Council Rates & Sector 4B Dividend` panel) featuring clickable node/ribbon dialogs and embedded empirical/theoretical narratives.
* **Publication Figures (`.png`):** High-resolution multi-panel charts covering cohort transition paths, housing tenure cleavages, brain-drain closure, the NZ Super Age 60–75 U-Curve, Year-5 ACC actuarial audits, 10-tier wealth resilience, 11-layer + Arts/Civic synergy attributions, 5-Sector Exergy/Waring/Asset & Trim-Tab Counter-Steering dashboards, Five-Assembly Clearinghouse / SOE Shock-Frontier surfaces, and 5-Slack / Reverse-Frontier / 75-Year Decadal Debt-Ratchet dashboards (`Fig_Doc1G_*.png`).
* **Leave-Behind Audit Tables (`.csv`):** Complete replication tables matching every figure and cross-reference across Documents 1A–1G, 2A–2T/2R, 3, and 4.
