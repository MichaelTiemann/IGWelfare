# Document 2C: Intergenerational Welfare Technical Specification — Part C: Coupled Equilibrium Synthesis, Fiscal & Fertility Ledgers, & SMM Calibration
*A GPU-Accelerated Mixed Finite/Infinite-Horizon 5-Region + Abroad Spatial Overlapping Generations & 2-Node HVDC Exergy Framework (With Exact 4-Region `Rural` Rollup Parity; Sections 5–6)*

**Author:** Michael Tiemann ([mdtiemann@gmail.com](mailto:mdtiemann@gmail.com))  
**Date:** December 2026 | **Code & Replication Repository:** [github.com/MichaelTiemann/IGWelfare](https://github.com/MichaelTiemann/IGWelfare)  
*Companion to [Document 2](Document%202.md) (Master Index), [Document 2A](Document%202A.md) (`§0–2`: Architecture, Firms & Exergy SOE), [Document 2B](Document%202B.md) (`§3–4`: 5D Household & Intergen/Migration), [Document 2C](Document%202C.md) (`§5–6`: Fiscal Ledgers & SMM Calibration), [Document 2D](Document%202D.md) (`§7`: Transition Dynamics & Referee Ledgers), [Document 2E](Document%202E.md) (`§8–9`: Policy Algebra, Clearinghouse & 7D Audit), [Document 2F](Document%202F.md) (`§10A`: 8D Fertility DAG), [Document 2G](Document%202G.md) (`§10B–12`: Contributions, Synthesis, Manifest & References), [Document 2T](Document%202T.md) (`T1–T8` Tutorial), [Document 1A–1F](Document%201A.md), and [Document 3](Document%203.md)*

*Disclaimer:* No people nor organizations mentioned herein have endorsed this work unless stated otherwise. This is the work of the author, and all errors and omissions are his alone.

---

## 5. Post-Hoc Lifecycle Operators: The 6-Gate Fiscal Ledger, Statutory Fiscal Rules, Fertility Bargaining, & 10-Tier Wealth Incidence

### 5.1 The 6-Gate (29-Node) Lifecycle Fiscal Ledger & Cohort-to-Ledger Operator (`Plot_ChildFiscal_SSankey.m`)

To map all private parental commitments, unpaid *whānau* care, adult occupational sorting (`z_l` vs. `z_h`), and public fiscal flows from Birth (`J = 1`) to Retirement (`J = 16` at $`\Delta t = 5`$; `J = 27` at $`\Delta t = 3`$) without cross-account ontological distortion, `Plot_ChildFiscal_SSankey.m` defines vectorized linear integral operators over the solved 5D stationary distribution $`\mu_k(a, h, \theta_c, z, j)`$ and policy arrays `Policy`:

1. *Cohort-Weighted Ribbon Width Identity Across 29 Nodes:* Every node $`i \in \lbrace 1, \dots, 29 \rbrace`$ across Gates $`g \in \lbrace 1, \dots, 6 \rbrace`$ has ribbon thickness equal to its cohort-weighted annual monetary flow (in real 2025 NZD thousands per year per cohort birth, where `1.0` model unit `= 95.0 kNZD/yr`):

$$
\mathrm{Flow}_{g,i}^{\mathrm{cohort}} = p_{g,i} \times c_{g,i}^{\mathrm{cond}}, \qquad p_{g,i} = \int_{S_{g,i}} d\mu_k
$$

2. *Gates 1–3 Childhood 4-Lane Decomposition (Nodes 1–13):* Separates childhood resource flows into four orthogonal accounting lanes exported in `Table14_FiscalLedger_6Gate_Decomp_<Region>.csv`:
   - *Lane A (`LaneA_PrivCash_kNZD`):* Out-of-pocket parental cash $`(1 - s_{\mathrm{sub}})i_c + \theta_{\mathrm{child}}(c_{nd} + r_{h,k} c_H)`$ (**Nodes 4, 8, 13**).
   - *Lane B (`LaneB_WhanauTime_kNZD`):* Imputed parental care and mentoring time $`w_k z_p h_p \ell_{\mathrm{child}}`$ (**Nodes 4, 8, 13**) plus Marilyn Waring's uncounted alloparental *whānau* care buffer $`0.085 K_{\mathrm{wh\bar{a}nau}}(k) w_k z_p h_p`$ rescuing squeezed families in **Node 2** [Ref 47].
   - *Lane C (`LaneC_PubDev_kNZD`):* Universal PPL/BestStart (**Node 3**), public wraparound ECE $`G_{\mathrm{ECE},1}`$ (**Nodes 6–7**), public schooling $`d_2`$ (**Node 11**), and Montessori / *Tuakana–Teina* mentoring $`G_{\mathrm{ECE},2}`$ (**Node 12**).
   - *Lane D (`LaneD_RemedRent_kNZD`):* Tier 3 acute hardship support (**Node 1**), Accommodation Supplement landlord rent capture in **Node 2**, ECE corner benefit need (**Node 5**), household unemployment/truancy remediation (**Node 9**), and cross-income psychosocial CAMHS & ACC ISSC trauma care (**Node 10**, generated via the `[3 x 4]` split operator $`\mathrm{Split}_{3 \to 4}`$ with a 38% clinical persistence floor [Ref 19, 38]).

3. *Gate 4 → Gate 5 Occupational & Enterprise Sorting Operator ($`P_{G4 \to G5}`$, Nodes 14–16 → Nodes 17–21):* Rather than connecting two separate adult fiscal columns (which would conflate working-age infrastructure outlays with retirement tax credits), Gate 4 maps the three Age-20 launch skill tiers ($`p_{G4} \in \mathbb{R}^{1 \times 3}`$, flattened from 7-point *h* via the `[7 x 3]` projection matrix `Tier_Map`) into **five human adult career and enterprise strata at Gate 5 (`J = 8..11`, Ages 30–54, left of the vertical regime-break wave)** via the `[3 x 5]` row-stochastic Guvenen / Murphy-Shleifer-Vishny sorting matrix $`P_{G4 \to G5} = \lbrack (1 - \mathrm{emig}_t) \odot P_{\mathrm{Ret},3 \times 4}, \mathrm{emig}_t \rbrack`$ [Ref 2, 7]:
   - **Node 17:** Chronic Adversity & Benefit/NEET Trap
   - **Node 18:** Domestic Core Workforce & Skilled Trades
   - **Node 19:** Passive Land & Rent Speculation [`z_l` Skew] *(61% of retained top talent in SS0 → 14% in SS1 and 6% in SS2)*
   - **Node 20:** Productive Enterprise Builders [`z_h` Innovators] *(29% of retained top talent in SS0 → 78% in SS1 and 88% in SS2)*
   - **Node 21:** Emigrated Abroad [Trans-Tasman Brain Drain]

4. *Gate 5 → Gate 6 Exact Fiscal Incidence Matrix (`Flow_S5_to_S6`, `[5 x 8]`, Nodes 17–21 → Nodes 22–29):* Across the vertical regime-break wave at `X = 5.0`, the five Gate 5 human career strata map directly—without rescaling—into the **eight annualized adult fiscal accounts at Gate 6 (`J = 10..16`)**, ordered bottom-to-top to match the Fates Sankey:
   - **Bottom 4 Adversarial Exits (Nodes 22–25):** **Node 22** (`Exit 1: State Care Legacy`), **Node 23** (`Exit 2: Avoidable Hosp & CAMHS`), **Node 24** (`Exit 3: Lower-Skill Lost Tax`), and **Node 25** (`Exit 4: Benefit, LOPE & Justice`). When an Exit compresses below `0.45 kNZD/yr` in **SS1/SS2**, a vectorized visual floor (`minExit_Vis_kNZD = 0.45`) preserves the block and ribbon at the bottom with exact unfloored percentages and dollar values labeled `— not to scale`.
   - **Middle Base Outlay vs. Good Tax Credits (Nodes 26–28, `CrownOnly` vs. `Consolidated` General-Government Scope) & Top Emigration Loss (Node 29):** **Node 26** (`Base Infra, Health & NZ Super`, attributing 10.2 kNZD/yr per retained adult in `CrownOnly` scope and scaling gross BNZD/yr cohort and stock figures by the regional population share $`\omega_{\mathrm{reg}}`$ = `reg_pop_share`), **Node 27** (`GST, Local Council Property Rates / LVT, Cap & Estate Tax Pool`), **Node 28** (`Working-Age PAYE / Municipal Income Tax`), and **Node 29** (`Abroad Brain-Drain Lost Tax`). Passing `Fiscal_Gov_Scope = 'Consolidated'` in `Plot_ChildFiscal_SSankey.m` and `getFiscalRibbonNarratives.m` overlays `Local_Government_Overlay` revenue (`NZD 9.245B/yr` = `2.15%` GDP in `NZ_Dunedin1972`; `EUR 18.034B/yr` = `6.40%` GDP in `FI_FBC1987`) onto the exact same 29-node topology—exposing New Zealand's vertical fiscal mismatch (`96.0%` of council rates locked in `Sector 4B` horizontal trunks in **Node 26** vs. `4.0%` community/human capital) against Finland's pro-growth municipal compact (`58.0%` of municipal tax funding `Gate 1–3` *Varhaiskasvatus* & *Peruskoulu* in **Nodes 6–12**) while keeping `Table 14` 29-node identities invariant.

5. *Zero-State-Expansion Educator Salary vs. Instructional `FTE` Sub-Ledger (`[2B-Spec-Edu1]`, `Compute_Teacher_Wage_Intensity_Ledger.m`):* Because New Zealand (`PPTA` / `NZEI`) and Finland (`OAJ`) standardize statutory base educator salaries nationally—supplemented only by bounded high-cost-of-living allowances $`\psi_{\mathrm{col}} \max(0, Q_{k,p} / Q_{\mathrm{nat},0} - 1)`$—metropolitan land overvaluation ($`Q_{\mathrm{Auckland}} = 3.10`$) absorbs `Lane C` capitation (**Nodes 6, 7, 11, 12**) via site/lease charges and vacancy/reliever turnover $`\xi_{\mathrm{ovh},k,p} = 1 - (1 - \xi_{\mathrm{ovh},0})(Q_{1,0} / Q_{k,p})^{\nu_{\mathrm{kaiako}}}`$ ($`\nu_{\mathrm{kaiako}} = 0.350`$) rather than higher classroom headcount (`Table26_Teacher_Wage_Vs_FTE_Intensity_<Profile>.csv`, Proposition `[2A-Prop-Factor2]`). Should future international profiles introduce regionally decentralized collective salary schedules, `regions.csv` can expose an explicit regional statutory wage-index column while leaving `ReturnFn_SpatialHH.m` untouched.

### 5.2 Net Fiscal Balance (`Omega_fiscal`), The 2050 Sovereign Debt-Sinking Protocol, & New Zealand Statutory Law

At *Gate 6 (the Annualized Adult Fiscal Ledger, `J = 10..16`, Nodes 22–29)*, the cohort-weighted *Net Fiscal Balance* $`\Omega_{\mathrm{fiscal}}`$ (indicated visually by the single black breakeven bar with gold marker measured upward from the dotted Debit/Credit boundary between **Node 26** and **Node 27**) is:

$$
\Omega_{\mathrm{fiscal}} = \underbrace{\left(\mathrm{Tax}_{\mathrm{GST+Cap+Beq},27} + \mathrm{Tax}_{\mathrm{PAYE},28}\right)}_{\mathrm{Good\ Tax\ Credits\ (Nodes\ 27+28)}} - \underbrace{\left(\mathrm{Burden}_{\mathrm{Exits\ 1,2,4\ (Nodes\ 22,23,25)}} + \mathrm{Outlay}_{\mathrm{Infra+Health+Super},26}\right)}_{\mathrm{Direct\ Crown\ Outlay\ Debits\ (Nodes\ 22,23,25,26)}}
$$

Under the *2050 Sovereign Debt-Sinking & Public Reinvestment Protocol* (`Build_Multiphase_2050_Protocol_Table`), any positive net fiscal surplus $`\Omega_{\mathrm{reform}} = \max(0, \Omega_{\mathrm{fiscal}})`$ is partitioned 50/50 in the centered callout badge between Nodes 27 and 28:

$$
\Omega_{\mathrm{debt}} = 0.50 \, \Omega_{\mathrm{reform}}, \qquad \Omega_{\mathrm{reinv}} = 0.50 \, \Omega_{\mathrm{reform}}
$$

$$
\Delta D_{2050}\left(\mathrm{reg}\right) = \left(\omega_{\mathrm{reg}} N_{\mathrm{births}}\right) \Omega_{\mathrm{debt}} \sum_{\tau=1}^{25} \left(1 + r_{\mathrm{bond}}\right)^{\tau - 1}, \qquad S_{\mathrm{reinv}} = \mu_{\mathrm{infra}} \, \Omega_{\mathrm{reinv}}
$$

with national cohort births $`N_{\mathrm{births}} = 60,000\text{/yr}`$ scaled by the regional population share $`\omega_{\mathrm{reg}} \in (0, 1\rbrack`$ (`reg_pop_share`), sovereign bond yield $`r_{\mathrm{bond}} = 0.042`$, public infrastructure multiplier $`\mu_{\mathrm{infra}} = 1.65`$ (`Omega_reinv = NZD 22.73B/wave` in `Table 31`), and dynamic Kuhn–Tucker optimality verified in `Solve_Dynamic_Surplus_Portfolio_GE.m` (`Table 36`: NZ `s_infra* = 55.2%` / `s_debt* = 44.8%`, within `+0.098 pp` CE of 50/50).

* **Statutory & Legal Integration Under New Zealand Public Finance Law:**
  1. *Public Finance Act 1989 (Part 2, Sections 26G–26Z — Principles of Responsible Fiscal Management):* Section 26G(1)(a)–(e) mandates that the Crown must *"reduce total debt to prudent levels"* and *"have regard to the likely impact of fiscal strategy on present and future generations."* Under the status quo documented in the Treasury's *He Tirohanga Mokopuna 2025* and March 2026 background papers (*AN 26/01* and *WP 26/01*, where long-run labour productivity growth is downgraded to 0.9%/yr and net core Crown debt reaches ~200% of GDP by 2065 unless average labour tax or GST rises to 32%), the Crown violates intergenerational fiscal prudence on a cash-flow basis. Embedding the **Actuarial Continuation Valuation** ($`\mathcal{V}_{k,t_0}^{(\mathrm{Fiscal})}`$) alongside the *OBEGAL (Operating Balance Before Gains and Losses)* note disclosures and locking 50% of post-breakeven surpluses into $`\Omega_{\mathrm{debt},g}`$ operationalizes Section 26G(1)(e) in statutory Crown accounts.
  2. *Accident Compensation Act 2001 & Generally Accepted Accounting Practice (PBE IPSAS 19 / IFRS 17 Actuarial Provisions):* New Zealand's Crown balance sheet already recognizes the present value of future multi-decade injury rehabilitation liabilities via the ACC Outstanding Claims Liability (NZD 63.6B). Booking the verified reduction in future Oranga Tamariki (*Oranga Tamariki Act 1989*), justice, and hospital remediation liabilities at Gate 2 (`J = 2..3`) and Gate 3 (`J = 5`) applies identical actuarial accounting standards to early childhood hardship prevention.
  3. *Preventative Infrastructure Stewardship & The `Sector 4B` Council Rates Dividend (Local Government (Water Services) / Local Water Done Well (`Tiaki Wai`) / Te Waihanga National Infrastructure Plan & The 2026 Moa Point Review):* As documented in the *Report of the Crown Review Team into Wellington Water Limited and Wellington City Council* on the Moa Point wastewater treatment plant failure (Jaduram et al., August 2026), deferring preventative maintenance triggers `2.75x–2.85x` reactive break-fix OPEX escalation—driving national average council/water rates from `NZD 3,701/HH/yr` (2023) to `NZD 4,738/HH/yr` (2026) and `NZD 7,457/HH/yr` by Year 30 under `SS0` (`Compute_Local_Rates_And_Infra_Dividend_Ledger.m`). Ring-fencing $`\Omega_{\mathrm{reinv},g} = 0.50 \Omega_{\mathrm{reform},g}`$ alongside `0 -> 35% -> 50%` Crown-Local growth revenue sharing (`Crown_Local_RevShare_Sched`) compresses New Zealand's `60.0%` renewal backlog to `26.36%` (Yr 30) and `15.55%` (Yr 60), retires regressive `UAGC` fixed charges (`Q1`/retiree burden `4.88% -> 0.13%` AHC), and delivers **`+NZD 5,858/HH/yr` nationally (`+NZD 7,039/HH/yr` Rural; `+NZD 12.35B/yr` aggregate)** at Year 30 (**`+NZD 197.5k/HH` 60-yr `2%` PV**).
  4. *New Zealand Superannuation and Retirement Income Act 2001 (Part 1 & Part 2) & Te Tiriti o Waitangi Jurisprudence:* Preserving universal entitlement at Age 65 (`Jr`, and lowering to Age 64 in *SS2*) avoids the severe disparate impact on Māori and Pasifika life-expectancy cohorts that would result from raising the statutory age to 67 or 70, while honoring the *Te Tiriti o Waitangi* principles of active protection (*kaitiakitanga*) and equity across *mokopuna* cohorts (Waitangi Tribunal *Wai 2575 Hauora* and *Wai 2915 Oranga Tamariki* reports).

### 5.3 Cooperative Childcare Bargaining, Hyperbolic Fertility (`FertilityBargaining_Module.m`), & Cao & Li's (2022) Intended-vs.-Realized Fertility Wedge

Following Doepke, Hannusch, Kindermann, and Tertilt (2022) and Cao and Li (2022, *Journal of Population Economics*), couples in fertile brackets $`j \in \lbrace 2, 3, 4 \rbrace`$ with female and male productivity $`(h_f, h_m)`$ and quasi-hyperbolic present-bias parameter $`\beta_{\mathrm{hyp}} = 0.72`$ bargain cooperatively over fertility $`n_f \in \lbrace 0, 1, 2, 3 \rbrace`$. A birth occurs if and only if both partners achieve positive net marital surplus over their outside options:

$$
S_f\left(n_f; Q_k, G_{\mathrm{ECE}}, \theta_{\tau}\right) = u_f\left(c_f\left(n_f\right)\right) + \beta_{\mathrm{hyp}} \delta V_f^{\prime}\left(n_f\right) - \theta_{\tau} \psi_{\mathrm{time}} n_f + \omega_{\mathrm{ECE}} G_{\mathrm{ECE}} n_f - \psi_Q Q_k n_f \ge \underline{U}_f
$$

**Theoretical & Empirical Identification via Jones & Schoonbroodt (2010) and Cao & Li (2022, Propositions 1–5) — Why We Evaluate $`\beta_{\mathrm{hyp}} = 0.72`$ Analytically in `Compute_FiscalSolvency_And_Fertility.m` Rather Than Calling `vfoptions.exoticpreferences = 'QuasiHyperbolic'`:**

**1. Reconciling Dynastic Curvature ($`\eta_c = 2.0 > 1`$) via Jones & Schoonbroodt (2010) & The Intended ($`n^c`$) vs. Realized ($`n^t`$) Fertility Wedge (Cao & Li, 2022):** Standard Barro–Becker (1989) formulations restrict utility to $`U_{t+1} > 0`$ with $`0 < \eta_c < 1`$ (an unrealistically high intertemporal elasticity of substitution), which by Topkis (1998, Ch. 2) forces family size and child utility to be preference complements ($`\partial^2 U_t / \partial n_t \partial U_{t+1} > 0`$) and counterfactually predicts rising fertility as productivity grows [Ref 22, 60]. Following **Jones and Schoonbroodt (2010, *IER* / NBER w13680)** [Ref 22], calibrating CRRA curvature in the standard macroeconomic range ($`\eta_c = 2.0 > 1`$ in `ReturnFn_SpatialHH.m` and $`\sigma_c \in \lbrack 2.0, 2.2 \rbrack > 1`$ in dynastic fertility calibrations, so $`u(c) < 0`$) places dynastic altruism $`\Phi(n) = n^{1-\epsilon} / (1-\epsilon)`$ (equivalently $`g(n) = n^{\eta}`$ with $`\eta = 1 - \epsilon \le 1 - \eta_c < 0`$, i.e., $`\epsilon > 1`$) in the **Topkis substitutes regime** ($`\partial^2 U_t / \partial n_t \partial U_{t+1} < 0`$): higher per-child human-capital continuation value induces families to shift from quantity toward child quality, while direct housing and childcare cost relief ($`\theta_{s,t} \downarrow`$) still lifts realized fertility ($`\partial n_t / \partial \theta_{s,t} < 0`$, Proposition 1.2). Incorporating quasi-hyperbolic discounting ($`\beta \delta^{t^{\prime}-t}`$) into this dynastic structure, Cao and Li (2022, Eqs. 5–6) show that Period-1 *intended fertility* ($`n^c`$) satisfies $`\beta \delta^2 R^2 \Phi(n^c) / n^c = 1`$, whereas Period-2 *time-consistent realized fertility* ($`n^t`$, without a childbearing commitment device) discounts Period-3 dynastic utility $`\Phi(n) V_1(e^{\prime}, b^{\prime})`$ by an additional factor $`\beta_{\mathrm{hyp}}`$, yielding $`(\beta_{\mathrm{hyp}} \delta R)^2 \Phi(n^t) / n^t = 1`$. Dividing the two conditions yields Cao and Li's closed-form identification (*Proposition 5*, p. 997)—where $`\epsilon > 1`$ ($`\eta < 0`$) simultaneously satisfies Jones and Schoonbroodt's concavity restriction and matches New Zealand's empirical ratio between intended family size ($`n^c \approx 2.15`$) and baseline realized Total Fertility Rate ($`n^t = 1.66`$ nationally and `1.49` in Auckland, so $`n^t / n^c \in \lbrack 0.693, 0.772 \rbrack`$) at $`\beta_{\mathrm{hyp}} = 0.72`$:

$$
n^t = n^c \beta_{\mathrm{hyp}}^{1/\epsilon} \Longleftrightarrow \ln\left(n^t\right) = \ln\left(n^c\right) + \frac{1}{\epsilon} \ln\left(\beta_{\mathrm{hyp}}\right)
$$

**2. Exact Separation of Period-2 Fertility Realization from Commitment Savings:** In the VFI Toolkit, enabling `vfoptions.exoticpreferences = 'QuasiHyperbolic'` applies quasi-hyperbolic discounting to every continuous savings choice `aprime` across all `J` ages, requiring dual value functions and more than doubling GPU backward-induction runtime. In New Zealand's institutional setting, compulsory KiwiSaver/Superannuation and mortgage amortization act as commitment devices on lifecycle asset accumulation (`aprime`), whereas no commitment device exists for childbearing ($`n_f`$). Evaluating the extra Period-2 present-bias factor $`\beta_{\mathrm{hyp}} = 0.72`$ directly inside `Compute_FiscalSolvency_And_Fertility.m` analytically replicates Cao and Li's Equation (6) time-consistent fertility wedge at zero additional VFI cost.

**3. Interaction with Credit Constraints (`i_c = 0`) and Spousal Bargaining (Doepke & Tertilt, 2018; Cao & Li, 2022, Sec. 4):** Cao and Li (2022, Proposition 4) show that in a frictionless credit market, present-biased parents substitute child quality for quantity ($`n^t < n^c \Rightarrow e^t > e^c`$), reinforcing Jones and Schoonbroodt's (2010) $`\eta_c > 1`$ quantity–quality substitutability, and note that unmodeled hyperbolic discounting confounds estimates of spousal fertility bargaining [Ref 21, 22]. In our spatial OLG framework, unconstrained urban couples exhibit this quantity-to-quality shift, whereas rent-squeezed low-income households ($`a^{\prime} \ge 0, i_c = 0`$) are prevented by the borrowing constraint from increasing `i_c` until universal First-2000-Days wraparound ($`G_{\mathrm{ECE},1}`$) and the Youth Grant (`E`) relax their Period-2 budget constraint.

**4. Why We Couple `vfoptions.experienceasset = 1` with Analytical Period-2 $`\beta_{\mathrm{hyp}}`$ Evaluation Rather Than Global `vfoptions.exoticpreferences = 'QuasiHyperbolic'`:** While VFI Toolkit natively supports pairing `experienceasset = 1` (for the child's skill stock $`\theta_c`$) with `vfoptions.exoticpreferences = 'QuasiHyperbolic'`, enabling global quasi-hyperbolic discounting applies $`\beta_{\mathrm{hyp}} = 0.72`$ to every continuous choice $`(a^{\prime}, i_c, \ell, I_h)`$ across all `J = 27` ages. Doing so would (i) misattribute the early-childhood `i_c = 0` investment corner to parental myopia rather than binding credit and housing-subsistence constraints ($`\bar{g}_{\mathrm{ECE}} > 0`$), (ii) counterfactually depress mortgage and KiwiSaver wealth accumulation (`aprime`) that are anchored by institutional commitment devices in New Zealand, and (iii) require tracking dual value functions $`(V_j, W_j)`$ under non-monotone Markov-perfect policy gaming across the 60-year transition path. Evaluating the Period-2 fertility continuation objective:

$$
W_f(n_f) = u_f(n_f) + \beta_{\mathrm{hyp}} \delta V_f^{\prime}(n_f)
$$
directly on the uncommitted fertility margin inside `Compute_FiscalSolvency_And_Fertility.m` (paired with our `experienceasset = 1` child skill law of motion and $`\mathcal{T}_{\mathrm{IG}}`$ dynastic closure) achieves exact mathematical equivalence on the Cao and Li (2022) fertility wedge while keeping the `i_c = 0` hardship corner purely credit- and rent-driven.

### 5.4 Endogenous NZ Superannuation Solvency & The Retirement-Age U-Curve (Ages 60 to 75 in `Compute_FiscalSolvency_And_Fertility.m`)

Let $`D_{A_{\mathrm{super}},t}`$ denote the effective national fiscal dependency ratio of retirees ($`\mathrm{age}_j \ge A_{\mathrm{super}}`$) to working-age taxpayers ($`20 \le \mathrm{age}_j < A_{\mathrm{super}}`$) across the four domestic regions:

$$
D_{A_{\mathrm{super}},t} = \frac{\sum_{k=1}^{4} \omega_{HH,k,t} \sum_{j=J_r}^{J} \int d\mu_{k,t}\left(a, h, z, j\right)}{\sum_{k=1}^{4} \omega_{HH,k,t} \sum_{j=1}^{J_r-1} \int d\mu_{k,t}\left(a, h, z, j\right)}
$$

In a pay-as-you-go universal pension system with replacement benefit $`p_{\mathrm{super}}`$ and consumption-floor top-up $`\underline{c}`$, the required working-age labor tax rate $`\tau_{l,t}^{\mathrm{req}}(A_{\mathrm{super}})`$ needed to maintain New Zealand Superannuation solvency is inversely proportional to average working-age effective earnings base $`\bar{H}_t = \sum_k \omega_{HH,k,t} \int_{j < J_r} w_{k,t} z h \ell \, d\mu_{k,t}`$ and directly proportional to $`D_{A_{\mathrm{super}},t}`$:

$$
\tau_{l,t}^{\mathrm{req}}\left(A_{\mathrm{super}}\right) = \tau_{l,\mathrm{non\text{-}super}} - \underbrace{\Delta \tau_{l,\mathrm{retire}}\left(\psi_{\mathrm{retire},T}\right)}_{\mathrm{85\%\ T_k\ Retirement\ Dividend\ (-0.64\ pp)}} + \frac{\sum_{k=1}^{4} \omega_{HH,k,t} \sum_{j=J_r}^{J} \int \left\lbrack p_{\mathrm{super}} + \underline{c}_{\mathrm{health}}\left(a, h, j\right) \right\rbrack d\mu_{k,t}}{\bar{H}_t}
$$

Sweeping the statutory eligibility age continuously over $`A_{\mathrm{super}} \in \lbrack 60, 75 \rbrack`$ in `FertilityBargaining_Module.m` (`Table8B_SuperAge_UCurve_60to75.csv`) captures the asymmetric demographic, fiscal, and *whānau* trade-offs on both sides of the statutory baseline $`A_{\mathrm{base}} = 65.0`$:

1. **Above Age 65 ($`A_{\mathrm{super}} > 65`$ — The Fiscal Substitution Leak & Whānau Care Squeeze):** When evaluating austerity proposals that raise $`A_{\mathrm{super}}`$ to `67, 70, ..., 75`, the fraction of displaced seniors able to sustain healthy full-time work decays exponentially at rate $`\lambda_{\mathrm{morb},65+} = 0.18\,\mathrm{yr}^{-1}`$ from $`\theta_{\mathrm{healthy},65} = 0.48`$, shifting 52% to 68% of displaced seniors onto Supported Living, Jobseeker hardship, and acute geriatric hospital/ACC care (`phi_geriatric_leak_base = 1.15`, slope `0.085/yr`) while withdrawing grandparent caregiving time at rate $`\eta_{\mathrm{elder}} = 0.09\text{ yr}^{-1}`$ ($`\Phi_{\mathrm{time}}(70) = 0.638`$, a -36.2% loss) and imposing a sandwich elder-care tax-base drag $`\psi_{\mathrm{sandwich}} = 0.35`$ on prime-age adult children:

$$
\Delta \mathrm{NetSavings}_t\left(A_{\mathrm{super}}\right) = \left[1 - \lambda_{\mathrm{leak}}\left(A_{\mathrm{super}}\right)\right] \sum_{k=1}^{4} \omega_{HH,k,t} \int_{65 \le \mathrm{age}(j) < A_{\mathrm{super}}} p_{\mathrm{super}} d\mu_{k,t}^{SS0}
$$

   Consequently, raising the pension age to 70 under status-quo demographics drives the struggling launch share up to 25.4% in Rural and 18.0% in Auckland and pushes required PAYE taxes **up** to 25.00% (22.48% even under *SS2*, wiping out the entire tax cut).
2. **Below Age 65 ($`A_{\mathrm{super}} < 65`$ — The Age-64 Kuia/Whānau Sweet Spot vs. The Age-60 Denominator Wall):** Lowering $`A_{\mathrm{super}}`$ below 65 releases healthy 60-to-64-year-old *kuia*, *koroua*, and aunties into voluntary alloparental support via $`\Phi_{\mathrm{time}}\left(A_{\mathrm{super}}\right) = 1 + 0.16\tanh\left((65 - A_{\mathrm{super}})/1.80\right)`$ (`+8.1%` at Age 64, `+12.9%` at Age 63), while avoided ACC/Supported Living payouts offset $`\omega_{\mathrm{offset},<65} = 0.28`$ (28%) of the gross pension cost at Age 64. Dropping all the way to Age 60 swells the effective dependency ratio to 39.78% (`Required PAYE = 20.45%–21.05%`), whereas **Age 64 (`18.25% PAYE`, `+20.19% CE` Core 50/50 / `+22.06% CE` Arts-Enabled)** and **Age 65 (`17.97% PAYE`, `+17.82% CE` Core 50/50)** form the global welfare and tax-solvency sweet spot.

### 5.5 Joint Income-Wealth Distributional Incidence Across 10 Survey-Anchored Earn + Own Tiers (`Plot_WealthBracket_GiveAndGain.m`)

To evaluate welfare incidence across the empirical joint distribution of gross household income $`Y_m`$ and net worth $`W_m`$ (`Annual Income + Net Worth`, spanning $`M_{\mathrm{tier}} = 10`$ official survey-anchored benchmarks from `Tier 1: NZD 45k + 12k` at P12 to `Tier 10: NZD 6.5M + 140M` at P99.99, anchored to Stats NZ Household Economic Survey June 2024/2025, Rashbrooke 2021, the IRD High-Wealth Individuals Research Project 2023, and the *NBR Rich List*), `Plot_WealthBracket_GiveAndGain.m` decomposes the Consumption-Equivalent welfare change $`\Delta\mathrm{CE}_m\left(\omega_{\mathrm{ent}}\right)`$ as a function of the household's operating-enterprise equity share $`\omega_{\mathrm{ent}} \in \lbrack 0, 1 \rbrack`$ (where $`\omega_{\mathrm{ent}} = 0.80`$ for **Active Growth Entrepreneurs** $`z_f = z_{h,k}`$ and $`\omega_{\mathrm{ent}} = 0.15`$ for **Passive Residential Land Hoarders** $`z_f = z_{\ell,k}`$):

$$
\Delta\mathrm{CE}_m\left(\omega_{\mathrm{ent}}\right) = \underbrace{\left(\Delta\mathrm{CE}_{m,\mathrm{House}} + \Delta\mathrm{CE}_{m,\mathrm{WealthTax}} + \Delta\mathrm{CE}_{m,\mathrm{Estate}}\right)}_{\mathrm{3\ Fiscal\ Give\ Channels}\ \left(\le 0\right)} + \underbrace{\left(\Delta\mathrm{CE}_{m,\mathrm{ECE+Rent}} + \Delta\mathrm{CE}_{m,\mathrm{PAYE}} + \omega_{\mathrm{ent}}\Delta\mathrm{CE}_{m,\mathrm{Firm}} + \Delta\mathrm{CE}_{m,\mathrm{Cohesion}}\right)}_{\mathrm{4\ Economic\ Gain\ Channels}\ \left(> 0\right)}
$$

Because Guvenen et al. (2023) capital reallocation raises the after-tax return on high-productivity operating equity $`\Delta R_k(z_{h,k}) > 0`$ while the -3.75 pp (`22.0% -> 18.25%`, incl. `-0.64 pp` from 85% `Transfer_Geo` retirement) *SS2* PAYE cut and -60 bps interest rate reduction boost disposable cash flow, **100% of households across the bottom 90% (`Tiers 1–5`, up to `P90: 240k + 2.15M`) come out unconditionally ahead (`+3.6% to +25.4% CE`), Active Growth Entrepreneurs remain net welfare positive at `P99` (`+3.6% CE`) and the `IRD High-Wealth >=NZD 50M Threshold` (`Tier 9: 2.1M + 50M`, `+1.2% CE`), and break even at the `NBR Rich List Median` (`Tier 10: 6.5M + 140M`, `-0.1% CE`)**. Even on a portfolio-average basis across top-1% wealth holders (`Tiers 8–10`), post-reform retained net worth equals **90.2% to 94.6%** of baseline fortune (and **95.3% to 98.5%** for active business owners)—representing a smaller balance-sheet adjustment than routine once-a-decade macroeconomic drawdowns (1987 equities `-60%`, 2008 GFC equities `-40%` / real house prices `-12%`, and the 2021–2024 RBNZ monetary tightening cycle where real Auckland/Wellington house prices fell `-22% to -27%`).

### 5.6 Three-Tier National-Accounts Scorecard, Ostrom Public-Asset Stewardship, & Paris NDC Exergy Ledger (`Run_Phase2_5Sector_Suite.m`)

Adding `Sectors 4` and `5` ([Document 2A, Section 2.5](Document%202A.md)) exposes a classic pathology in System of National Accounts (`SNA`) reporting: because government and non-profit output lacks market prices and is booked **at paid input cost**, building more prisons (`Exit 4`) or acute hospital wards (`Exit 2`) artificially *inflates* conventional GDP, whereas shifting from expensive state remediation to Ostrom/NGO community co-production makes conventional public GDP appear to *shrink* [Ref 47, 58]. `Compute_ThreeTier_NationalAccounts_Ledger.m` resolves this via three strictly separated national-accounts reporting scorecards (distinct from the four *Epistemic Tiers* in [Document 2A §0.3](Document%202A.md) and [Document 2G §1.0](Document%202G.md), and guaranteed free of double-counting):

| Reporting Tier | Valuation Basis & Accounting Boundary | Analytical Purpose in `IGWelfare` |
| :--- | :--- | :--- |
| **Tier 1: Conventional SNA Market + Input-Cost GDP ($`Y_t^{\mathrm{SNA}}`$)** | Values `Sectors 1–3` at market prices and `Sectors 4–5` strictly at paid input cost ($`w_k H_{G,k} + w_k H_{D,k} + \dots`$), excluding unpaid household/volunteer work (`0%` cash transfers) [Ref 33, 58]. | Preserves exact denominator compatibility with RBNZ and NZ Treasury `LTFM` fiscal ratios (`Net Debt / Y_SNA`, `OBEGAL / Y_SNA`, `Defence % of Y_SNA` [Ref 31, 59]) so orthodox reviewers see the compact passes on conventional metrics alone. |
| **Tier 2: Atkinson–Waring Inclusive Output ($`Y_t^{\mathrm{AW}}`$)** | Following **Atkinson (2005)**, **Stiglitz–Sen–Fitoussi (2009)** [Ref 58], and **Waring (1988)** [Ref 47]: values `Sector 4A` capacitating services by **quality-adjusted human outcomes**, adds imputed household and `79,000-FTE` volunteer co-production ($`w_k^{\mathrm{shadow}} L_{u,k}`$ [Ref 30]), and **subtracts reactive remediation ($`-Y_{G,k}^{\mathrm{rem}}`$)** as a regrettable defensive intermediate cost. | Extends the 4-lane fiscal Sankey (`LaneB_WhanauTime` + `LaneC_PubDev` net of `LaneD_RemedRent`) into a macro National Wellbeing & Care Satellite Account [Ref 47, 50, 58]. |
| **Tier 3: Newborn & Transition Consumption-Equivalent Welfare (`CE%`)** | **Zero double-counting:** `Sector 4` and `Sector 5` spending is *never* added ad hoc to household utility (in-kind `G_ece` relief is bounded by the Labrousse & Perdereau / Ferriere & Vardishvili MRS weight $`\omega_i \le 1`$ [Ref 1]). Civic, exergy, and infrastructure payoffs enter `V_k` **solely through solved general-equilibrium outcomes**: higher adult skill `h`, lower PAYE taxes `tau_l`, cooled rents `Q_k`, lower energy subsistence `e_bar(k)`, and higher social cohesion `S_t`. | Remains the definitive micro-founded welfare criterion across both the 1-sector aggregate benchmark and the 5-sector open-economy equilibrium. |

Alongside the Three-Tier Scorecard, `Compute_Public_Asset_Stewardship_Ledger.m` and `Compute_5Sector_Exergy_Equilibrium.m` (paired with opt-in `Compute_NDC_Compliance_Ledger.m` when `Params.Enable_NDC = true`) close two decisive sovereign balance-sheet loops (`Plot_Phase2_5Sector_Dashboard.m`):

1. **Ostrom Public-Asset Stewardship vs. Distressed Fire-Sale Privatization (`NZD 50B` Network/Grid Block):** Evaluating four governance regimes over a 35-year horizon at Treasury's `2%` Social Rate of Time Preference (`SRTP`) demonstrates that selling distressed natural-monopoly infrastructure (`Sector 4B` water/transport or `Sector 3` grid trunks) for `+NZD 34.8B–35.0B` upfront cash to flatter short-term `OBEGAL` inflicts a **`-NZD 83B` net societal PV** (`-NZD 176.4B` opportunity loss relative to `+NZD 93B` under independent Ostrom/commercial-board public stewardship turnaround) because private monopoly buyers price `M_olig > 1` markups onto households and exporters while imposing an **`NZD 80.7B` Year-10 buyback wall** [Ref 29, 36, 49].
2. **Keen–Labrousse Exergy Dividend, 2-Node HVDC Datacenter Wedge (`phi_DC_N`, `phi_DC_S`), & Opt-In Paris `NDC` Compliance (`Enable_NDC`):** Compressing civilian fossil-fuel imports from `~NZD 20B/yr` down to `~NZD 5.5B/yr` via firmed domestic electrification (`e_N = 0.88` vs. `e_F = 0.30`) frees `~NZD 14.5B/yr` in permanent foreign-exchange headroom on domestic physics alone (`Params.Enable_NDC = false` default)—more than financing the `+NZD 5B–6B/yr` FX import component of a `3.0% GDP` sovereign defence posture while lifting `NFA_t / Y_t` onto a rising surplus trajectory. Moreover, `Compute_ThreeTier_NationalAccounts_Ledger.m` explicitly audits the **Hyperscale Datacenter Exergy Wedge**: under zero conditionality (`phi_DC_N = phi_DC_S = 0`), exogenous `SS0` compute load (`DC_Load_Sched_N`, `DC_Load_Sched_S`) flatters `Tier 1` `Y_SNA` while saturating Cook Strait HVDC transfer (`mu_HVDC > 0`), crowding out `Sector 4B` firming headroom, and depressing `Tier 3` household `CE%`—a divergence closed as developer-funded firming and dry-year interruptibility conditionality (`phi_DC_N`, `phi_DC_S -> 1`) turn active. Enabling `Params.Enable_NDC = true` additionally activates `Compute_NDC_Compliance_Ledger.m` (`Table_Phase2_NDC_Exergy_Compliance_*.csv`) to score nodal thermal-peaking emissions, eliminated offshore Paris `NDC` carbon-purchase liabilities, exotic-pine saturation cliffs, and `CBAM` border-pricing exposure [Ref 40].

![5-Sector Workforce Release, Exergy FX Dividend, Three-Tier Scorecard, and Public-Asset Stewardship Dashboard](output/NZ_Dunedin1972/Fig_Phase2_5Sector_Exergy_Waring_Dashboard_Dunedin_22.png)

---

### 5.7 Horizon-Normalized 5D Distributional Welfare Integrals (`T2`, `T3`) & Endogenous Dynastic Stage-3 Closure (`Compute_Spatial_Welfare_Decomposition.m`)

Rather than scaling regional headline welfare by fixed proportionality vectors or exogenous second-generation multipliers, `Compute_Spatial_Welfare_Decomposition.m` integrates solved 5D value tensors $`V_k(a, h, \theta_c, z, j)`$ directly against stationary household distributions $`\mu_k(a, h, \theta_c, z, j)`$:

1. **Endogenous Dynastic Parental Skill Fixed Point ($`\bar{h}_{p,k}`$ in Stage 3C):** In `HumanCapital_Lifecycle_aprimeFn.m`, child skill production depends on regional parental skill $`\bar{h}_{p,k}`$ (`h_par_mean`). During Stage 3C of reform phase $`m`$, once the initial intergenerational fixed point $`\mu_{k,m}^{(1)}`$ converges under `Policy_GE_Exo`, fertile-cohort mean skill $`\bar{h}_{\mathrm{fert},k,m} = \mathbb{E}_{\mu_{k,m}}\lbrack h \mid j \in \mathcal{J}_{c,1} \cup \mathcal{J}_{c,2} \rbrack`$ updates `P_IG.h_par_mean.(hh_type)` relative to the `SS0` baseline anchor $`\bar{h}_{\mathrm{fert},k,0}`$:

$$
\bar{h}_{p,k,m} = \bar{h}_{p,k,0} \left(\frac{\bar{h}_{\mathrm{fert},k,m}}{\bar{h}_{\mathrm{fert},k,0}}\right)
$$

   `Solve_VFI_PhaseSplit.m` then re-solves Phases 1 and 2 (`ReusePostParenting` reuses Infinite-Horizon Firms and Phases 3–4 identically) and re-converges `jDist_m` via cached sparse Tan push-forward (`Precompute_HH_StationaryCache` + `PushForward_HH_Dist`). Stage-3 Consumption-Equivalent welfare (`T1` rows `3` and `6`) combines private dynastic newborn value $`\mathbb{E}_{\mu_{1,k,m}}\lbrack V_{k,m}(\cdot, 1) \rbrack`$ with the macro relational thriving and youth-retention externality $`\Delta u_{\mathrm{rel},k}`$ (`Build_IntergenTransitionMatrix.m`, weighted by discounted post-launch lifecycle share $`s_{\mathrm{post}}`$):

$$
1 + \frac{\mathrm{CE}_{k,m}^{(3)}}{100} = \left( \frac{\int V_{k,m}(s_1, 1) \, d\mu_{1,k,m}(s_1)}{\int V_{k,0}(s_1, 1) \, d\mu_{1,k,0}(s_1)} \right)^{\frac{1}{\phi_{nd}(1 - \eta_c)}} \exp\left(\frac{\Delta u_{\mathrm{rel},k}}{\phi_{nd}}\right)
$$

2. **Eliminating Remaining-Horizon Composition Bias via Flow Normalization ($`D_{\mathrm{eff}}(j)`$):** Because raw continuation values $`V_k(s, j)`$ sum over $`J - j + 1`$ remaining periods ($`\vert V_{20} \vert \gg \vert V_{60} \vert`$), young households crossing the `20%` LVR deposit threshold when $`Q_k`$ cools would bias unnormalized group means downward purely by shifting younger (longer-horizon) cohorts into the homeowner sub-manifold. Defining the exact remaining discounted horizon factor $`D_{\mathrm{eff}}(j) = \sum_{\tau=j}^{J} \varsigma_{\Delta t} \beta_{hh}^{\tau - j} \prod_{u=j}^{\tau - 1} s_u`$ converts every age slice into horizon-invariant flow certainty-equivalent utility $`\tilde{v}_k(s, j) = V_k(s, j) / D_{\mathrm{eff}}(j)`$ (`= -1 / u_comp` along stationary paths).
3. **Exact Quantile-Split Quintiles (`T2`) & Sub-Grid LVR Tenure Cleavage (`T3`):** Ranking all 5D states by gross period household resources $`y_{\mathrm{rank}}(a, h, z, j)`$ splits cumulative stationary probability mass into exact `20%` quantile bins $`q \in \lbrace 1, \dots, 5 \rbrace`$ (`T2`: `Q1_Bottom20` through `Q5_Top20`) with exact fractional cell overlap at bin boundaries, while sub-grid LVR weights $`w_{\mathrm{rent}}(a_i; 0.20 Q_k)`$ partition working-age (`age < 65`) and retired (`age >= 65`) cohorts into `Young_Renters_Under65`, `Young_Homeowners_Under65`, and `Older_Retirees_65Plus` (`T3`).

---

## 6. Calibration & Two-Stage SMM Identification (`Calibrate_Profile_Moments.m`)

### 6.1 Exact SMM Parameter Identification Matrix (15 Parameters <-> 15 NZ Empirical Moments)

| Parameter | Symbol | Value | Empirical Target Moment & Source | Model Fit |
| :--- | :---: | :---: | :--- | :---: |
| Stage-1 CES Substitution | $`\varphi_1`$ | `0.350` | Cunha, Heckman, & Schennach (2010): single-skill composite within Stage-1 bounds ($`\sigma_1 = 1.54`$) | Composite |
| Stage-2 CES Complementarity | $`\varphi_2`$ | `-0.950` | Cunha et al. (2010): single-skill composite within Stage-2 bounds ($`\sigma_2 = 0.51`$) | Composite |
| Parental Skill Persistence | $`\rho_{hc}`$ | `0.420` | Lee & Seshadri (2019) / NZ IDI baseline Intergenerational Elasticity `IGE = 0.350` | `0.350` |
| ECE Stone-Geary Threshold | $`\bar{g}_{\mathrm{ECE}}`$ | `0.032` | Combined severe hardship + residual AHC squeeze share at $`i_c=0`$ birth corner (25.8%) | `25.79%` |
| Montessori / *Tuakana* Boost | $`\Delta_{\mathrm{Tuakana}}`$ | `0.110` | Graeme Dingle Foundation (*Stars* / *Project K*) & *Kura* NCEA Level 3 lift (+11 log pts) | `+0.110` |
| Dunedin Acute Cost Weight | $`c_{\mathrm{acute}}`$ | `0.380` | Caspi et al. (2016) Dunedin Study: 22% struggling tier drives 57%–81% of Exits 1, 2, 4 | `74.1%` |
| Rural Transport Subsistence | $`\bar{e}_{\mathrm{Rural}}`$ | `0.048` | Stats NZ HES rural vs. metro mandatory fuel/transport budget share (2.75x) | `2.74x` |
| Auckland Land Supply Factor | $`Q_{\mathrm{Akl},\mathrm{SS0}}`$ | `3.100` | Demographia / Stats NZ Auckland house price-to-income ratio vs. Rural (2.95x) | `2.95x` |
| Renter Down-Payment Cutoff | $`\xi_k`$ | `0.200` | RBNZ LVR 20% deposit rule; Auckland young adult homeownership rate (28.0%) | `28.0%` |
| Firm Collateral Multiplier | $`\lambda_{\mathrm{col}}`$ | `2.500` | Guvenen et al. (2023) / RBNZ SME business credit-to-equity ratio | `2.50` |
| Warm-Glow Bequest Scale | $`b_1`$ | `12.50` | JBWere NZ *Bequest Report 2025* intergenerational wealth transfer wave by 2050 (NZD 1.6T) | `NZD 1.6T` |
| Warm-Glow Bequest Threshold | $`b_2`$ | `2.800` | De Nardi (2004) / Stats NZ top-30% estate skewness | `70th pct` |
| Gumbel Migration Scale | $`\varrho_{\mathrm{mig}}`$ | `0.180` | Labrousse & Perdereau (2025, ECB WP 3104 Table 8, p. 51: $`\rho_G = 0.10`$) + Stats NZ / SMM age 20–35 departure target (19.3% Akl / 10.9% Nat.; Stillman & Maré, 2008; Poot, 2009) | `10.93%` |
| Present-Bias Fertility | $`\beta_{\mathrm{hyp}}`$ | `0.720` | Cao & Li (2022, *J. Pop. Econ.*, Prop. 5) / Stats NZ realized vs. intended TFR (1.66 vs. 2.15) | `1.66` |
| Female Childcare Share | $`\theta_{\tau}`$ | `0.680` | Doepke et al. (2022) / Stats NZ Time Use Survey maternal share of childcare | `68.0%` |

---

### 6.2 Two-Stage Sobol + Nelder-Mead SMM Optimization & Welfare-Based In-Kind Imputation (`Calibrate_Profile_Moments.m`)

To discipline the structural parameter vector $`\theta`$ against the 15 empirical New Zealand moments in Table 6.1 without getting trapped in local minima on the multi-region general-equilibrium surface, `Calibrate_Profile_Moments.m` executes a two-stage Simulated Method of Moments (SMM) procedure:

**1. Stage 1 — Sobol Quasi-Random Global Hypercube Pre-Screening:** Following Daruich (2018, Appendix C, Fig. C1), we draw $`N_{\mathrm{sobol}}`$ low-discrepancy Sobol sequence points across the bounded parameter hypercube $`\lbrack \underline{\theta}, \overline{\theta} \rbrack`$ and evaluate the weighted percentage-squared SMM objective function:

$$
\mathcal{L}_{\mathrm{SMM}}\left(\theta\right) = \sum_{m=1}^{M} W_m \left( \frac{\hat{M}_m\left(\theta\right) - M_m^{\mathrm{data}}}{\max\left(0.02, \vert M_m^{\mathrm{data}} \vert\right)} \right)^2
$$

**2. Stage 2 — Bound-Constrained Local Nelder-Mead / Quasi-Newton Refinement:** Starting from the best Sobol candidate $`\theta_{\mathrm{sobol}}^{\star}`$, we apply a logistic sigmoid transformation $`\theta(x) = \underline{\theta} + (\overline{\theta} - \underline{\theta}) \oslash (1 + \exp(-x))`$ and refine $`x^{\star}`$ to convergence via `fminsearch`.

**3. Dual Empirical Calibration Anchor Switch (`'Dunedin_22'` vs. `'MetroSqueeze_GUiNZ'`):** In `Plot_ChildFates_SSankey.m`, `Plot_ChildFiscal_SSankey.m`, and `Plot_ActuarialContinuationValuation.m`, the parameter `Params.Calibration_Anchor` toggles between two empirically validated New Zealand hardship anchors:
- `'Dunedin_22'` *(Default Conservative Anchor):* Calibrates the baseline struggling launch tier ($`h_1\text{--}h_2`$) to the **22.0%** high-cost cohort segment identified at age 3 in the Dunedin Multidisciplinary Health and Development Study (Caspi et al., 2016, where 22% of the cohort drives 57%–81% of adult Exits 1, 2, and 4; model fit = **74.1%**), using housing-crowding penalty $`\psi_{\mathrm{crowd}} = 0.14`$ and grid anchor `+0.265`.
- `'MetroSqueeze_GUiNZ'` *(After-Housing-Cost Metropolitan Squeeze Sensitivity):* Incorporates the full metropolitan housing-cost, crowding, and rental-churn penalty documented in *Growing Up in New Zealand* (Morton et al., 2020/2023: ~20% early-childhood dampness, nearly one-third damp/mould exposure by age 12 [39% in crowded homes], and ~66% private-rental mobility by age 2) and Child Poverty Related Indicators (29.9% AHC60 child poverty; 34%–37% of children in households spending >30% of income on housing), using $`\psi_{\mathrm{crowd}} = 0.18`$ and grid anchor `+0.105` (expanding Auckland's baseline vulnerable trajectory to 34.0%–36.6%).

**4. Welfare-Based In-Kind ECE Imputation Weights ($`\omega_i`$, Labrousse & Perdereau, 2026; Ferriere & Vardishvili, 2025 [Ref 1]):** Because early childhood education and preventative health exhibit a Stone-Geary luxury threshold ($`\bar{g}_{\mathrm{ECE}} = 0.032 > 0`$, macro income elasticity $`\theta \in \lbrack 1.15, 1.38 \rbrack > 1`$), liquidity-constrained parents at the private corner solution (`i_c = 0`, share $`S = \Pr(i_c = 0) \approx 0.258`$) have a high marginal utility of liquid cash ($`\partial u_i / \partial y_i`$) to cover immediate rent (*Q_k*) and transport ($`\bar{e}_k`$). Standard static benefit-incidence studies that value public in-kind spending $`G_{\mathrm{ECE}}`$ at 1-for-1 cash equivalence overstate static redistributive compression by one-third to one-half. `Calibrate_Profile_Moments.m` computes the exact marginal-rate-of-substitution imputation weight across income quintiles:

$$
\omega_i = \frac{\partial u_i / \partial G_{\mathrm{ECE}}}{\partial u_i / \partial y_i} = \min\left\lbrace \frac{y_i / \bar{y}}{F^{-1}(S)}, 1 \right\rbrace
$$

Even after strictly discounting direct static utility for cash-poor households ($`\omega_i < 1`$ in $`Q_1\text{--}Q_2`$), universal wraparound provision $`G_{\mathrm{ECE}}`$ generates large net positive Consumption-Equivalent welfare gains (`CE`) through two dynamic general-equilibrium channels omitted by static incidence studies: (i) the concave pro-equality societal externality $`X_t`$ and fiscal cost avoidance across Exits 1, 2, and 4, and (ii) the intergenerational human-capital transition operator $`Q_h`$.


---

### Navigation to Part B, Part D, & Companion Volumes
* **Back to [Document 2B (Sections 3–4)](Document%202B.md):** *Part B — 5D Finite-Horizon Household Problem & GPU-Vectorized Intergenerational/Migration Operators.*
* **Continue to [Document 2D (Section 7)](Document%202D.md):** *Part D — Multiphase Transition Path (`SS0 -> SS1 -> SS2`), ACC Actuarial Continuation Valuation, 11-Layer Supermodular Attribution (`[2B-Prop-Wedge1]`), Web SVG Architecture, & Referee Defense Ledgers (`Tables 27–36`).*
* **Master Index:** [Document 2](Document%202.md) | **Companion Tutorial:** [Document 2T (`Sections T1–T8`)](Document%202T.md)
