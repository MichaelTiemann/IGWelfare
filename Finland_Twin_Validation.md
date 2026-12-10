# Out-of-Sample Twin Validation: Finland (`FI_Peruskoulu1967` & `FI_FBC1987`) vs. Aotearoa New Zealand (`NZ_Dunedin1972`)

## 1. Epistemic Design: Universal Human Capability Under Divergent Institutional Regimes

To test whether `IGWelfare`'s 5-region (`Rural_North`, `Rural_South`, `Small`, `Large`, `Auckland`/primate-metro + `Abroad`, with exact 4-region `Rural` rollup parity) Overlapping Generations (OLG) and 5-sector, 2-node North/South HVDC biophysical exergy architecture captures general small-open-economy (SOE) laws rather than overfitting New Zealand, we construct a 58-year historical twin benchmark for Finland spanning its pre-reform baseline (`FI_Peruskoulu1967`, $`t_0 = 1967`$) and modern post-reform cohort state (`FI_FBC1987`, anchored to the 1987 Finnish Birth Cohort and 2025–2026 Statistics Finland / THL / Fingrid North-hydro-to-South-load `400 kV` transmission & waste-heat-recovery datacenter accounts).

Crucially, **all deep human-development, preference, and co-production exponents are held strictly identical across New Zealand and Finland** (enforced in CI by `tests/test_finland_profiles.m`):

* **Cunha–Heckman CES Skill Technology:** Identical dynamic complementarity ($`\phi_2 = -0.95`$), early vs. adolescent self-productivity weights, adult Ben-Porath learning elasticity (`alpha_I = 0.090`), unmentored adolescent fade-out (`delta_fade = 0.22`), and 7-point human-capability grid $`h \in \lbrack 0.45, 0.65, 0.85, 1.00, 1.20, 1.45, 1.80 \rbrack`$.
* **Shock Persistence & Intergenerational Scaling:** Identical regional shock autocorrelation (`psi_persist`), shock dispersion (`sigma_z`), and Daruich transmission scaling (`daruich_mult`).
* **Ostrom–Waring Co-Production Technology:** Identical paid-volunteer CES substitution (`Ostrom_CoProd_Rho = 0.650`, `Ostrom_Omega_Paid = 0.720`), unpaid household care shadow-wage weight (`Waring_Shadow_Wage_Frac = 0.720`), and Sector 2 learning-by-doing spillover (`Arrow_S2_Spillover_Eta = 0.140`).

Every divergence between `NZ_Dunedin1972`, `FI_Peruskoulu1967`, and `FI_FBC1987` therefore arises **purely from observable institutional commitments, statutory tax/transfer schedules, spatial housing prices, and biophysical energy infrastructure**.

---

## 2. Seven Out-of-Sample Validation Proofs (`1967 -> 2025 -> 2050`)

### Proof 1: Real-World *Te Kāhui Waka* Spatial Sequencing (`1972–1977`) Arrests Adolescent Skill Fade-Out

In 1967, Finland operated a parallel tracked school system (*kansakoulu* vs. selective fee/exam *oppikoulu* splitting children at age 10–11) with 40.9% of households in rural municipalities and severe northern/eastern deprivation. Between 1972 and 1977, Parliament executed the exact peripheral-to-primate rollout geometry formalized by `IGWelfare`'s *Te Kāhui Waka* schedule:

* **Wave 1 (`1972`):** Rural Lapland (`Echelon 1`).
* **Waves 2–4 (`1973–1976`):** Eastern, Central, and Western provincial towns (`Small`) and regional university poles (`Large`: Oulu, Kuopio, Joensuu, Jyväskylä, Tampere, Turku), paired with the 1972 Primary Health Care Act (*terveyskeskus*) and 1973 Act on Children's Day Care (`ECEC`).
* **Wave 5 (`1977`):** Greater Helsinki (`Primate_Region_ID = 'Helsinki'`), followed by 1979 university Master's-level teacher education.

Solving the 5D Bellman lifecycle steady state (`Solve_IGW_Baseline_SteadyState.m`, canonical `dt = 3`, `J = 27`, statutory Finnish fiscal wedge `tau_l = 0.325`, `tau_c = 0.220`, `s_sub = 0.480`) across `FI_Peruskoulu1967` and `FI_FBC1987` reproduces four core empirical regularities without target-fitting:

| 5D / 4D Bellman & Empirical Metric (`dt = 3`, `J = 27`) | `FI_Peruskoulu1967` ($`t_0 = 1967`$) | `FI_FBC1987` (`2025` Base) | Structural Mechanism Verified |
| :--- | :---: | :---: | :--- |
| **Empirical Baseline Struggling Share (`h1–h2`)** | `23.05%` | `7.15%` *(5D out-of-sample pred = `5.56%` vs `7.2%` THL CI `[5.5%, 9.2%]`)* | Pekkarinen, Uusitalo & Kerr (2009) IGE compression (`-23.0%` empirical vs `-26.1%` untuned 5D model) + THL `FBC 1987` registry. |
| **Solved 5D Bellman Stage-1 Skill ($`\bar{h}_1`$)** | `0.920` *(at `dt=5`)* | **`1.011`** (`Rural 1.027`, `Helsinki 0.992`) | 1973 universal municipal `ECEC` (`s_sub = 0.48`) + *Neuvola* infant wraparound (`99.5%` reach). |
| **Solved 5D Bellman Completed Launch Skill ($`\bar{h}_2`$)** | `0.869` *(at `dt=5`)* | **`1.002`** (`Rural 1.036`, `Small 1.026`, `Large 1.004`) | Unified 9-year *peruskoulu* lifts all three non-primate regions above unity; only rent-squeezed `Helsinki` (`0.953`, `Q = 2.45`) lags! |
| **Adolescent Skill Compounding ($`\bar{h}_2 - \bar{h}_1`$)** | `-0.051` *(all 4 regions `< 0`)* | **`+0.009` (`Rural`), `+0.008` (`Small`)** vs. `-0.039` (`Helsinki`) | Eliminating age-10 tracking flips non-primate adolescence to net compounding, isolating Greater Helsinki's housing deflator. |
| **Year-5 Actuarial Direct Cost Avoidance (`2%` SRTP, EUR 6.03B Outlay)** | `EUR 9.64B` (`4.35x` total ROI) | `EUR 2.99B` (`3.01x` total ROI) | Proves diminishing marginal returns to `Aspect 1` alone once early/school remediation backlogs are already harvested. |

### Proof 2: Epistemic & Nutritional Complementarity — `1948` *Kouluruokailu* (`C26`) + `Peruskoulu` (`C71–C72`) + `2016` Multiliteracy (`C29`)

Evaluating `Compose_Policy_Bundle.m` across Finland's historical commitment waves (`fi_wave1_peruskoulu_ecec_1970s` through `fi_wave4_disinfo_and_age18_2014_2023`) isolates why Finland's universal hot school meal mandate (`+C26`, *Kouluruokailu*, enacted in 1948 as the world's first statutory free hot school lunch providing ~30% of daily nutrition via municipal kitchens—the exact constructive mirror of New Zealand's `-C26` *Ka Ora, Ka Ako* `NZD 3` multinational ration cut) and `1972–1979` *peruskoulu* (`C71 + C72`) were essential preconditions for #1 European media-literacy ranking and #2 global TI-CPI (`88–90 / 100`):

* Deploying transversal multiliteracy and disinformation defense (`C29`) **without** the *peruskoulu* + `ECEC` foundation (`fi_disinfo_without_peruskoulu_test`) yields **`0.00 pp`** reduction in struggling youth and only **`+10.38`** social-cohesion points (`TI_CPI = 85.40`).
* Deploying the exact same `C29` curriculum **atop** `C71 + C72` (`fi_wave4_disinfo_and_age18_2014_2023`) delivers **`+26.88`** cohesion points (`2.59x` standalone gain) and **`TI_CPI = 92.38`**, confirming that population-wide epistemic immunity requires a nourished, compressed `Q5/Q1` foundational literacy distribution (`1.45x` vs. NZ's `1.88x`).

### Proof 3: Out-of-Sample Policy Mirages — `1985` *Kotihoidontuki* (`C03/C25`) & `2024–2026` `ARA` / *Asumistuki* Cuts (`C27/C28`)

Two Finnish policy reversals validate `IGWelfare`'s Gate-2 corner and `Document 3` fiscal-mirage predictions:

1. **The `1985` Cash-for-Care Trap (*Kotihoidontuki*, `C03, C25 < 0`):** Paying families a conditional cash allowance *not* to enroll `<3y` toddlers in municipal daycare depressed Finnish `<3y` `ECEC` enrollment to `~40%` (vs. `82%–94%` in Denmark/Sweden and `91%` at ages `3–5` in Finland). In `Compose_Policy_Bundle.m`, adding `kotihoidontuki` (`fi_wave1_to_3_with_kotihoidontuki_drag`) pushes struggling launches back up `+0.23 pp`, while repealing it (`fi25_repeal_kotihoidontuki_only`) trims `Strug%` by `-0.51 pp` in a single generation.
2. **The `2024–2026` Orpo–Purra `ARA` Freeze, *Asumistuki* Cuts & Unfunded NATO Squeeze (`fi_2024_2026_austerity_plus_nato`: `C02, C04, C24, C27, C28, C29 < 0`, `C31 > 0`):** Shutting down Finland's counter-cyclical `ARA` social-housing center (`C27 = -1`, exact institutional twin of New Zealand's Kāinga Ora build freeze) amid a `-40%` private construction slump while cutting general housing allowances (*yleinen asumistuki*, `C28`), adult-education grants (*aikuiskoulutustuki*, `C04`), and hospital networks (`Sote`, `C24`, where healthcare residence permits plunged `-81%` in 2025) pushed Finnish single-adult homelessness up **`+20%` in 2024–2025 (`+37%` among under-25 youth)**—reversing a 12-year Housing First decline—while shrinking 2050 `Y_SNA` (`EUR 268.3B -> EUR 249.5B`) and `Y_AtkinsonWaring` (`EUR 259.1B -> EUR 234.6B`).

### Proof 4: Clean Grid & `Kaukolämpö` Exergy Shield vs. `Caruna` Monopoly Reef (`Phase II`)

Comparing `Compute_5Sector_Exergy_Equilibrium.m` across Finland's `1967` fossil-heavy baseline (`70.8%` imported oil/coal) and `2025` nuclear + wind + North-to-South Fingrid HVDC/400kV + municipal CHP district-heating grid (`96%` fossil-free electricity at `26 gCO2/kWh`, net fossil imports `EUR 4.40B/yr` = `1.56% GDP`, where waste-heat-coupled datacenter conditionality `phi_DC` feeds municipal `kaukolämpö` loops and unbinding-HVDC zero-wedge runs preserve 1-node parity to `1e-12` and all `5/5` empirical CIs) quantifies the geopolitical value of Second-Law exergy efficiency ($`e_N = 0.88`$ vs. $`e_F = 0.30`$):

| Phase II `2050` Macro-Exergy Outcome | `NZ_Dunedin1972` (`NZD B`) | `FI_Peruskoulu1967` Energy Base (`EUR B`) | `FI_FBC1987` `2025` Clean Grid (`EUR B`) | `FI_FBC1987` + Integrated `SS2` (`EUR B`) |
| :--- | :---: | :---: | :---: | :---: |
| **Annual Fossil Import Bill (`2050`)** | `NZD 21.68B` | `EUR 12.85B` | `EUR 4.69B` (`-EUR 8.16B/yr` saved) | `EUR 1.30B` (`-72.3%` via heat-pump/SMR CHP) |
| **`NFA / Y_SNA` Under Unfunded `3.0% GDP` Defence** | `-89.6%` | `-58.4%` | `-29.8%` *(erodes `+17.0%` init NIIP)* | **`+35.0%`** *(sustains `3.0%` NATO defence)* |
| **Sovereign Yield Under `3.0% GDP` Defence** | `5.48%` | `5.87%` | `4.44%` (**`-143 bps` exergy shield**) | **`2.79%`** (`-165 bps` further spread cut) |
| **Grid Privatization (`Caruna`) vs. Ostrom Turnaround** | `-NZD 176.35B` (`2%` PV) | `-EUR 108.04B` (`2%` PV) | `-EUR 108.04B` (`+EUR 23.55B` cash mirage) | `+EUR 52.43B` (`Yr-10` buyback: `EUR 52.87B`) |

### Proof 5: Why `Aspect 1` Alone Left Finland with `TFR = 1.30`, `88.4%` EDP Debt, & Graduate Emigration

Despite solving `Aspect 1` schooling equity and grid decarbonization, 2025–2026 Finland exhibits `TFR = 1.30`, `84.5%–88.4%` general government EDP debt (`84.5%` canonical `FI_FBC1987` trajectory base), Greater Helsinki housing-cost sorting (`Q_base = 2.45`, driving an endogenous `15.6%–17.5%` metro struggling rate in the unindexed 5D Bellman baseline), and persistent EU graduate brain drain (`7.13%–9.55%` solved emigration, `11.04%` high-skill emigration in `Table 27`).

Our incremental `FI_FBC1987` policy decomposition proves why:
* Repealing *kotihoidontuki* alone (`+C03, +C25`) lowers `Strug%` (`7.15% -> 6.64%`) **but moves skilled emigration by `0.00 pp` (`9.66% -> 9.66%`)**.
* Adding **missing `Aspect 2` (`+C73` `1.5%` LVT/estate rotation + `+C74` universal Age-20 Youth Capital Grant)** immediately cuts Finnish skilled emigration **in half (`9.66% -> 4.66%`, `-5.00 pp`)**, cools Helsinki `Q_reg` by `-10.5%`, and delivers **`47.6x` trim-tab gearing** (`TT4`: `EUR 0.16B` seed -> `EUR 7.62B` swing) when paired with `Aspect 3` (`z_h` builder tax shift and `-3.75 pp` working-age labor tax relief).

---

### Proof 6: Full Multi-Regime (`SS0 -> SS1 -> SS2`) 5D Bellman General-Equilibrium Solve (`dt = 3`, `J = 27`)

Running the reentrant `Run_IGW_Spatial_Suite(struct('Profile_Name','FI_FBC1987'))` pipeline (`dt = 3`, `J = 27`, `T_trans = 20` steps over 60 years; grid sensitivity vs. `dt = 5` `< 0.55 pp` across all headline metrics) under the statutory **50/50 surplus rule** establishes four decisive out-of-sample results:

| Multi-Regime Equilibrium Metric (`FI_FBC1987`, `dt = 3`, 50/50 Rule) | `SS0` (`2025/2026` Status Quo) | `SS1` (`Aspects 1–3` Active Compact) | `SS2` (`2050` Dividend & Age-64 Harvest) |
| :--- | :---: | :---: | :---: |
| **Statutory Working-Age Labor Tax (`tau_l`)** | `32.5%` | `32.5%` | **`27.9%` (`-4.6 pp` endogenous solvency cut)** |
| **5D Bellman Struggling Launch Share (`h1–h2`, Pop.-Wtd.)** | `5.56%–7.15%` | `1.88%` (`-3.7 to -5.3 pp`) | **`1.11%` (`0.77%` in Greater Helsinki)** |
| **Greater Helsinki House-Price Ratio (`Q`) & Wage (`w`)** | `Q = 2.450`, `w = 1.120` | `Q = 2.279` (`-7.0%`), `w = 1.174` | **`Q = 2.193` (`-10.5%`), `w = 1.219` (`+8.8%`)** |
| **Youth / High-Skill Emigration & Net Job Creation (`Table 27`)** | `7.13%` youth / `11.04%` high-skill | `-32.1 kFTE` if Stack-1 alone (`15.9%` emig) | **`4.71%` youth / `7.30%` high-skill; `+180.2 kFTE` net jobs (`I_pub = 5.89%` GDP)** |
| **Helsinki Age-30 "Stay & Do Better Than Parents" (`Table 11`)** | **`26.07%`** *(`66.61%` Stay & Worse)* | **`68.12%` (`+42.05 pp` surge)** | **`85.9%` living-cohort transition approval (`Table 30`)** |
| **Daruich 5D Welfare Decomposition (`T1` & `T19E`, Pop.-Wtd. `CE %`)** | `0.00%` | `+1.00%` (`PE`) -> `+6.01%` (`Exo GE`) -> **`+10.30%` (`Endo IG`: `+9.73%` Large .. `+10.90%` Rural; `+10.33%` Helsinki)** | `+3.38%` (`PE`) -> `+11.80%` (`Exo GE`) -> **`+20.34%` (`+19.59%` Large .. `+21.27%` Rural; `+20.26%` Helsinki; `1.01x` NZ; `+22.19%` w/ Arts)** |
| **Constructive 11-Layer Split (`Table 19` & `19E`, `FI_FBC1987`)** | — | `+7.08%` Iso (`68.7%`) + `+3.22%` Wedges (`31.3%`) | **`+13.91% CE` Isolated (`68.4%`) + `+6.43% CE` Synergy Wedges (`31.6%`) = `+20.34% CE`** |

* **Stage-2 vs. Stage-1 Mobility Bottleneck Inversion (`T_IGE` on `FI_FBC1987`, `dt = 3`):** Under scale-free 5D Stage-3 launch persistence, baseline long-run `IGE_LR` averages **`0.3538`** (peaking at `0.4018` in post-industrial `Small` mill towns and `0.3593` in rent-squeezed `Helsinki`). Whereas Stage-1 front-loading dominates in under-invested `NZ_Dunedin1972`, in 2025 Finland **Stage-2 adolescent mentoring (`P1P2_Late_6to17`) delivers `2.7x` larger `IGE_LR` compression (`-4.15 pp` national to `0.3123`; `-4.84 pp` to `0.3109` in Helsinki) than Stage-1 expansion (`P0_Early_0to5`, `-1.53 pp` to `0.3385`)**, while raiding `6–17` for `0–5` (`BN_FrontLoad`, `0.3496`) stalls mobility—directly confirming Cunha–Heckman dynamic complementarity ($`\varphi_2 = -0.95`$) once early-childhood infrastructure is already universal.
* **Lee–Seshadri Childhood Counterfactual Contrast (`T_Out` on `FI_FBC1987` vs. `NZ_Dunedin1972`):** Expanding Stage-1 `0–5` spending alone (`P0_Early_0to5`, tax-financed `+0.8 pp tau_l`) yields **`-0.04%` to `-0.05% CE`** in 2025 Finland because universal `ECEC` (`G_ece1 = 0.102`, `s_sub = 0.48`) is already near Stage-1 saturation, and raiding `6–17` schooling (`BN_FrontLoad`) reduces welfare by **`-0.23%` to `-0.37% CE`**. Conversely, pairing childhood skill with **Age-20 `YouthGrant E` + LVT/firm tax rotation (`P0_Plus_GrantE`)** jumps newborn welfare **`+3.61%` (`Rural`) to `+4.81% CE` (`Helsinki`)**.
* **Isovanhemmat (Grandparent) Co-Care Backfire Under `Age 70` Pension Austerity (`T_Fert1`, `T_Fert2`):** Raising Finland's pension age to `70` (`5_Raise_Super_Age70_Austerity`) withdraws extended-family childcare (`K_whanau`), depressing Helsinki `TFR` (`1.58 -> 1.56`), nearly **doubling child hardship (`5.66% -> 9.06%` in Helsinki; `5.74% -> 10.71%` in Rural)**, and **raising** the required steady-state labor tax (`30.91% -> 32.21%`), whereas `SS2`'s `Age 64` retirement option *lowers* required `tau_l` to **`27.93%` (`-2.98 pp`)**.

### Proof 7: Frozen-Parameter Over-Identification (`Tables 32–33`) & State-Contingent Dynamic Surplus Portfolio Divergence (`Table 36`)

1. **Zero-Retuning Out-of-Sample Register Audit (`Compute_Finland_OutOfSample_Validation.m`, `Tables 32–33`):** Locking **`19/19`** deep preference, Cunha–Heckman CES, Ben-Porath, and Guvenen firm parameters strictly to their `NZ_Dunedin1972` values (`0-ULP` drift verified in `Table 33`) and feeding only 1967 -> 2025 Finnish institutional schedules into the 5D Bellman engine passes **`5/5` empirical administrative-register 95% confidence intervals**:

| Moment ID (`Table 32`) | Untuned 5D Model Prediction | Empirical Register Estimate (`95% CI`) | Z-Score | Primary Finnish Register Source |
| :--- | :---: | :---: | :---: | :--- |
| **`M1_Delta_IGE_Pct`** (`dIGE / IGE_0`) | **`-26.11%`** | `-23.0%` (`[-34.0%, -12.0%]`) | `-0.55` | Pekkarinen, Uusitalo & Kerr (2009, *JPubE*) |
| **`M2_Delta_VarLogSkill_Pct`** (`dVar(ln h)`) | **`-19.78%`** | `-24.0%` (`[-33.0%, -15.0%]`) | `+0.92` | OECD PISA / Finnish National Agency for Education |
| **`M3_PostReform_Struggling_Pct`** (`FBC1987`) | **`5.56%`** | `7.2%` (`[5.5%, 9.2%]`) | `-1.74` | Paananen et al. (2012) THL `FBC 1987` / StatFin NEET |
| **`M4_Thriving_Launch_Lift_pp`** | **`+16.69 pp`** | `+15.0 pp` (`[+11.0, +19.5]`) | `+0.78` | Statistics Finland Tertiary Attainment Registers |
| **`M5_Public_Edu_Spend_PctGDP`** | **`5.54%` GDP** | `5.8%` GDP (`[5.2%, 6.4%]`) | `-0.83` | OECD *Education at a Glance* / Tilastokeskus |

2. **State-Contingent Dynamic Surplus Portfolio Divergence (`Solve_Dynamic_Surplus_Portfolio_GE.m`, `Table 36`):** Solving the exact same 16,275-node Safeguarded Newton + Kuhn–Tucker portfolio FOC (`resid = 9.99e-16`) across both countries demonstrates why optimal fiscal rules are state-contingent on initial debt and physical renewal backlogs:
   * **New Zealand (`42.0%` initial debt, `60.0%` deferred infrastructure backlog):** Optimal steady-state allocation is **`s_infra* = 55.2%` / `s_debt* = 44.8%`** (`I_pub* = 6.57%` GDP), proving New Zealand's statutory **50/50 rule** sits within **`+0.098 pp` CE** of the theoretical dynamic GE optimum.
   * **Finland (`84.5%` initial debt, `32.5%` deferred infrastructure backlog):** Because Finland starts above the 60% EU Stability and Growth Pact (`SGP`) debt threshold with cleaner municipal `kaukolämpö`/grid assets, $`R_{\mathrm{debt}}(1) = 10.19\% > R_{\mathrm{infra}}(0) = 9.20\%`$ at Year 0 (`Table 36`), driving an optimal trajectory average of **`s_debt* = 81.0%` / `s_infra* = 19.0%`** that lowers Year-60 public debt to **`56.8%` of GDP** (`<60%` `SGP` ceiling, vs. **`68.5%` GDP** under a naive `50/50` split).
3. **Iso-Bellman Municipal Fiscal Compact Contrast (`Local_Government_Overlay`, `Compute_Local_Rates_And_Infra_Dividend_Ledger.m`):** Decomposing baseline `SS0` local taxation (`1e-12` Bellman invariance across `FI_Peruskoulu1967`, `FI_FBC1987`, `NZ_Dunedin1972`, and `NZ_GUiNZ2009`) isolates a structural institutional contrast between Nordic municipal human-capital co-governance and New Zealand's vertical fiscal mismatch:
   * **New Zealand (`NZ_Dunedin1972` `2.15%` GDP = `NZD 9.245B/yr`; `NZ_GUiNZ2009` `2.28%` GDP = `NZD 9.804B/yr`):** **`96.0%`** of council rates and `UAGC`s (`24.0%–25.5%` regressive fixed share) are locked into `Sector 4B` horizontal Three Waters and local roading trunks (`4.0%` civic/human-capital share), where `60.0%` renewal backlogs and `2.75x–2.85x` reactive break-fix emergencies drive `SS0` bills from `NZD 4,738/HH` (`2026`) to `NZD 7,457/HH` (`2056`), while `SS1 -> SS2` preventive renewal + `35% -> 50%` Crown-Local revenue sharing compresses backlog to `15.55%` and yields a **`+NZD 5,858/HH/yr` Year-30 (`+NZD 7,039/HH/yr` Rural)** dividend.
   * **Finland (`FI_Peruskoulu1967` `9.80%` GDP pre-SOTE; `FI_FBC1987` `6.40%` GDP = `EUR 18.034B/yr` post-2023 *Hyvinvointialue* `SOTE` transfer):** **`58.0%` (`54.0%` pre-SOTE)** of municipal revenue (*Kunnallisvero* + *Kiinteistovero*, only `7.5%` fixed-charge share) paired with **`28% -> 36% -> 42%` central *Valtionosuudet* equalization** funds universal `Gate 1–3` *Varhaiskasvatus* (`ECEC`) and *Peruskoulu* schools across all 5 regions, while compressing Finland's `32.5%` municipal district-heating/water backlog toward its `12.0%` target (`16.95%` at Yr 30, `12.24%` at Yr 60 vs. `45.88%` under `SS0`) still delivers an audited **`+EUR 4,158/HH/yr` Year-30 (`+EUR 4,646/HH/yr` Rural; `+EUR 7.557B/yr` aggregate, `+EUR 129.0k/HH` 60-yr `2%` PV)** municipal maintenance dividend. Running `Compute_Regional_Retention_Counterfactual_Ledger.m` across `phi in [0, 1]` further confirms why Finland pairs local municipal taxation with central *Valtionosuudet* equalization (`phi = 0`): replacing national equalization with pure origin-retained regional nest-feathering (`phi = 1`) inflicts `-1.40 pp CE` national deadweight loss in Finland (`-3.38 pp` in `Rural_North` Lapland) and **`-3.88 pp` to `-4.47 pp CE`** in New Zealand (`-8.70` to `-9.12 pp` in `Rural_North`).

---

## 3. Nine Structural Economic Innovations Identified for Upstream Evolution

Cross-validating Finland against New Zealand surfaced seven general economic mechanisms for future upstream `IGWelfare` waves:

1. **Conscript/Reservist Civil-Defence Co-Production (`Sector 5` Waring Channel):** Include `Sector_5_Defence` unpaid reservist FTEs (`28.0 kFTE` in Finland vs. `1.5 kFTE` in NZ) in Ostrom–Waring co-production so universal total-defence models substitute domestic social capital for imported FX defence outlays.
2. **Currency-Union vs. Floating-FX Pass-Through (`FX_Float_PassThrough`):** Parameterize real-exchange-rate shock cushioning between floating inflation-targeters (`NZD = 1.0`) and currency-union members (`EUR = 0.25`, requiring internal wage/fiscal adjustment).
3. **Combined Heat & Power (`CHP`) / Building-Envelope Thermal Exergy (`e_CHP`):** Separate electrical work exergy (`e_N = 0.88`) from district thermal exergy and housing thermal-envelope efficiency (`kaukolämpö` vs. uninsulated NZ dwellings).
4. **Endogenous `LULUCF` Harvest vs. Carbon-Sink Trade-Off:** Couple `Sector 1` forestry harvest intensity directly to net `LULUCF` emissions (capturing Finland's `+9.44 MtCO2e` forest-sink flip alongside NZ's post-2050 *Pinus radiata* age cliff).
5. **Conditional Cash-for-Non-Participation (`Kotihoidontuki` Gate-2 Trap):** Distinguish supply/affordability `ECEC` corners (NZ) from conditional cash-out disincentives that hold `<3y` enrollment down among low-income and immigrant households (Finland/Norway/Germany).
6. **Partially Funded Occupational Pension Buffers (`TyEL` Gross vs. Net Sovereign Debt):** Reconcile gross EDP general government debt (`88.4% GDP`) against ring-fenced earnings-related pension assets (`~48%` net debt) and their embedded payroll tax wedge inside `tau_l`.
7. **Primate-Metro Public Salary Indexation (`nu_col_index`) vs. Land Value Taxation (`C73`):** Allow testing regional public-sector cost-of-living pay supplements against `1.5%` LVT rent cooling in high-`Q_reg` primate cities (`Helsinki` / `Auckland`).
8. **Secular Low-Fertility Intercepts (`TFR_Anchor` in `Compute_FiscalSolvency_And_Fertility.m`) & Layer-1 Wealth-Survey Percentiles (`wealth_tiers.csv`):** Bind baseline `TFR` directly to `target_moments.csv` so ultra-low-fertility jurisdictions (`FI = 1.30`, `IT = 1.20`, `KR = 0.75`) start Row 1 at empirical `TFR` rather than Row 2 (`1.26` in Helsinki), and generalize `Plot_WealthBracket_GiveAndGain.m` from NZ's 10-tier Rashbrooke/HES brackets to country-specific wealth surveys (e.g., Statistics Finland's *Varallisuustutkimus*).
9. **Unified Canonical 5D Experience-Asset Solver (`ReturnFn_SpatialHH.m` + `HumanCapital_Lifecycle_aprimeFn.m` — Resolved):** Cross-validating Greater Helsinki (`Q = 2.45`, `w = 1.12`) proved why explicit 5D Two-Experience-Asset (`h, theta_c`) tracking and the two-component `kaiako_prod` housing deflator are indispensable (`Strug%` rising monotonically from `8.9%` in `Rural` to `15.6%` in `Helsinki`); the legacy `Compact4D` projection has been retired across all decomposition, batch, and transition pipelines.
