# Document 4: Economic Tomography & Telemetry — A Diagnostic Field Guide to the `IGWelfare` Explorers
*From Thin Cash Scalars to Thick Policy Vectors: How Multi-Modal Economic Diagnostics Clarify Sovereign Solvency, Household Risk, and Deliberative Choice*

**Author:** Michael Tiemann ([mdtiemann@gmail.com](mailto:mdtiemann@gmail.com))  
**Date:** December 2026 | **Code & Replication Repository:** [github.com/MichaelTiemann/IGWelfare](https://github.com/MichaelTiemann/IGWelfare)

> **Monograph Suite Navigation:** [Document 1A–1G](Document%201A.md) (Strategy, Answer Key, Brief, Rollout, Civic Capital, Citizens' Assembly Compact, & [Resilience/Treaty Stewardship](Document%201G.md)) | [Document 2](Document%202.md), [2A–2G](Document%202A.md), & [2R](Document%202R.md) (Technical & Resilience Specifications) | [Document 2T](Document%202T.md) ("Thick" vs. "Thin" Numbers Tutorial) | [Document 3](Document%203.md) (Coalition Architecture & Public Synthesis) | **Document 4 (Diagnostic Tomography & Field Guide)**

*Disclaimer:* No people nor organizations mentioned herein have endorsed this work unless stated otherwise. This is the work of the author, and all errors and omissions are his alone.

---

## 1. Unwrapping the Instruments of Multi-Modal Economic Tomography and Economic Telemetry

Public-finance debates routinely stall because participants are looking at different projections of the same economy through incompatible instruments. One side cites a four-year cash surplus (`OBEGAL`), another cites a twenty-year health or justice cost (`CBAx`), a third cites unpaid caregiving hours or catchment water quality, and a fourth asks whether any parliament can achieve, let alone sustain, a multi-decade plan across electoral cycles.

`Document 4` introduces **Multi-Modal Economic Tomography** and **Economic Telemetry** without the Bellman equations of [Document 2A–2G](Document%202A.md) or the matrix algebra and operator mechanics of [Document 2T](Document%202T.md). Its goal is practical: to summarize the core diagnostic findings established in the `IGWelfare` platform and invite readers—analysts, Treasury officials, business leaders, community practitioners, and citizens—to run the exact same examinations interactively in the browser-based [Policy Mirage Explorer](docs/igwelfare_policy_mirage_explorer.html?kaupapa=policy) and [Clearinghouse Explorer](docs/igwelfare_clearinghouse_explorer.html).

### 1.1 A Shared Fulcrum Across Institutional Perspectives, With Real Leverage

A quiet contribution of shifting from thin scalar scorecards to thick, balance-sheet-aware diagnostics is that it **moves the fulcrum of analysis**. Public debate often returns to familiar stewardship metaphors—that government should be managed with the discipline of a well-run business, or with the prudence of a responsible household.

Rather than asking anyone to abandon those beliefs, thick-number tomography retains economic and mathematical truths regardless of reference frames.  And this goes well beyond merely debating the purpose of Government, what we believe about fostering an effective governance culture, and what we believe about ensuring effective compliance with statutes, precedent, and social license.  It goes to the heart of the best practice of acting in the long-term interest of whatever the concept of the institution may be: a public national government, a quasi-corporation, an all-encompassing household, or anything else.

* **Through a Commercial Governance Lens (IoD Four Pillars & Equipoise):** Under the Institute of Directors' *Four Pillars of Governance Best Practice*—determining purpose, fostering an effective governance culture, holding to account, and ensuring effective compliance—discharging a director's long-term "best interests of the company" duty turns on maintaining **equipoise**: a disciplined, dynamic balance between near-term liquidity and long-term capital integrity, risk and opportunity, and competing time horizons.  In complex public and commercial systems alike, **tomographic instruments are crucial to maintaining equipoise**, whereas thin scalar instruments often generate more noise than signal by collapsing coupled numerator, denominator, and off-balance-sheet dynamics into a single volatile number.
* **Through a Household Stewardship Lens:** Prudent households do not measure solvency solely by next month's checking-account balance while letting the roof deteriorate, skipping children's healthcare, or forfeiting future earning capacity. Real household resilience tracks multi-year asset condition, time bandwidth, and human capability alongside cash flow.
* **Through a Sovereign Fiscal Lens:** Because `IGWelfare` couples micro household distributions (`26,901` states per age-region slice) with general-equilibrium prices, `ACC`-style actuarial accounting (`PBE IFRS 17`), and out-of-sample cross-country validation against Finland (`1967–2026`), every stakeholder can inspect the same ledger on outcomes rather than arguing about anecdotal symptoms.

---

## 2. The Four-Tier Epistemic Architecture

To keep claims transparent and proportional to their underlying evidence, `IGWelfare` separates its analytical stack into **four explicit epistemic tiers** (documented in full in [Document 2A, Section 0](Document%202A.md) and [Document 2G, Section 1](Document%202G.md)):

| Epistemic Tier | What It Solves | Appropriate Claim Strength |
| :--- | :--- | :--- |
| **Tier 1: Micro-Solved OLG Core** | Finite-horizon optimizing households (`5D`, `7D [Tenure, Health]`, `8D [Tenure, Health, Fertility]`) and infinite-horizon firms, validated out-of-sample across New Zealand (`Dunedin1972`, `GUiNZ2009`) and Finland (`Peruskoulu1967`, `FBC1987`) with frozen deep parameters. | **Structural Predictions** backed by cross-country longitudinal register checks (`5/5` empirical 95% CIs passed in Finland). |
| **Tier 2: GE Closure, Actuarial, & Capability Lattices** | Endogenous spatial wages and house prices, dynamic sovereign debt/infrastructure optimality (`Table 36`), `CBAx`/`BODE³` cohort lifetables, and `16` `UN SDG` capability channels mapped to `32` real statutory bills. | **Structural + Actuarial** accounting with zero synthetic "ghost" bills and explicit non-double-counting separation. |
| **Tier 3: Biophysical Exergy & Native-Unit Satellites** | Physical conservation laws (`168.0 hr/wk` human time, Second-Law exergy efficiency, `UN SEEA-EA` ecosystem condition, and nameplate-capped R&D throughput) kept strictly in native units without synthetic shadow dollars. | **Scenario-Calibrated** physical diagnostics; core Tier 1–2 fiscal and welfare conclusions hold even at a **"Zero-Tier-3" floor**. |
| **Tier 4: Political Economy & Deliberative Mechanism Design** | Bargaining-core simulations (`N = 4,000` negotiations across six institutional personas), ranged state-contingent contracts (`K01–K15`), and quota-stratified sortition stress tests. | **Proof-of-Concept** institutional existence and shock-resilience bounds. |

This separation ensures that skepticism toward an outer-ring calibration or a deliberative governance proposal never undermines the Tier 1–2 fiscal and demographic findings, while high-leverage Tier 3 channels can graduate into Tier 1 via bit-exact Mode-0 parity harnesses (as demonstrated by the `5D -> 7D -> 8D` fertility expansion in [Document 2F](Document%202F.md)).

---

## 3. Core Diagnostic Finding: Three-Archetype Numerator/Denominator Economic Tomography

In conventional parliamentary scoring, the headline **sovereign Debt-to-GDP ratio** ($`d_t = D_t / Y_t`$) is treated as a thin scalar moved exclusively by departmental cash lines against an unchanged GDP path ($`Y_{0,t}`$). In general equilibrium, however, any policy vector moves **both** the fiscal numerator ($`D_t`$) and the real-GDP denominator ($`Y_t`$).

Decomposing the total Debt-to-GDP shift at horizon $`t`$ around the fixed-GDP intermediate ratio $`d_t^{\text{fix}} = D_t / Y_{0,t}`$ cleanly isolates the **Fiscal Numerator (`Delta Debt`)** from the **Real-GDP Denominator (`Delta GDP`)** ([Document 2T, Section T1.1](Document%202T.md)):

$$
\Delta d_t = d_t - d_{0,t} = \underbrace{\left(\frac{D_t}{Y_{0,t}} - \frac{D_{0,t}}{Y_{0,t}}\right)}_{\Delta_{\text{Debt}}\text{ (Fiscal Numerator)}} + \underbrace{\left(\frac{D_t}{Y_t} - \frac{D_t}{Y_{0,t}}\right)}_{\Delta_{\text{GDP}}\text{ (Real-GDP Denominator)}}
$$

Evaluating New Zealand's `Dunedin_22` baseline (`evalVectorLedger`, Sustained / 20-Yr Harvest) across the `[0.0%, 250.0%]` sovereign Net Debt/GDP institutional domain—where `250.0%` marks the sovereign market-closure ceiling—reveals **three starkly different tomographic archetypes**:

### Table 4.1: Verified `Dunedin_22` Three-Archetype Tomographic Triad

| Archetype & Preset | Horizon | Policy Debt/GDP vs. `SS0` | Fixed-$`Y_0`$ ($`D_t / Y_{0,t}`$) | Numerator $`\Delta_{\text{Debt}}`$ | Denominator $`\Delta_{\text{GDP}}`$ | Real GDP $`\Delta\%`$ | Cumul. `OBEGAL` | Welfare `PV25` | Tomographic Regime Diagnosis |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **I. Unfunded Giveaway**<br>`Announced (C01–11)` (`n=11`) | `2027 (4Y)`<br>`2028 (5Y)`<br>`2038 (15Y)`<br>`2065 (42Y)` | `49.2%` vs. `44.8%`<br>`51.9%` vs. `45.9%`<br>`88.3%` vs. `61.2%`<br>`250.0%` (`335.3%` raw) | `48.7%`<br>`51.1%`<br>`84.6%`<br>`250.0%` cap | **`+3.9 pp`**<br>**`+5.2 pp`**<br>**`+23.4 pp`**<br>*Debt-led* | `+0.5 pp`<br>`+0.8 pp`<br>`+3.7 pp`<br>*Shrink-amp* | `-1.0%`<br>`-1.4%`<br>`-4.2%`<br>`-5.8%` | `-NZD 18.0B`<br>`-NZD 24.6B`<br>`-NZD 132.6B`<br>`-NZD 1,776.3B` | `-NZD 0.1B`<br>`-NZD 1.1B`<br>`-NZD 22.5B`<br>`-NZD 148.5B` | **Immediate Numerator Breach:** Upfront tax and landlord concessions bleed `-NZD 18.0B` in 4 years and breach `250%` sovereign market closure in **`2060`** (`2059` in Finland). |
| **II. False Austerity Mirage**<br>`Unannounced (C21–29)` (`n=12`) | `2027 (4Y)`<br>`2028 (5Y)`<br>`2038 (15Y)`<br>`2065 (42Y)` | `44.5%` vs. `44.8%`<br>`45.9%` vs. `45.9%`<br>`70.3%` vs. `61.2%`<br>`227.2%` vs. `127.3%` | `44.2%`<br>`45.4%`<br>`67.3%`<br>`210.6%` | **`-0.6 pp`**<br>**`-0.5 pp`**<br>**`+6.1 pp`**<br>**`+83.3 pp`** (`83%`) | **`+0.3 pp`**<br>**`+0.5 pp`**<br>**`+3.0 pp`**<br>**`+16.6 pp`** (`17%`) | `-0.8%`<br>`-1.1%`<br>`-4.2%`<br>`-7.3%` | **`+NZD 2.9B`**<br>**`+NZD 2.5B`**<br>`-NZD 35.0B`<br>`-NZD 785.5B` | `-NZD 3.4B`<br>`-NZD 5.5B`<br>`-NZD 40.7B`<br>**`-NZD 184.4B`** | **4-Yr Cash Mirage -> Yr-5 Denominator Cancellation -> 2068 Insolvency:** Science, R&D, and social cuts book `+NZD 2.9B` 4-yr cash, get cancelled 1:1 by `-1.1%` GDP shrinkage in `2028`, starve tax buoyancy, destroy **more** household welfare (`-NZD 184.4B`) than `Announced`, and breach `250%` in **`2068`** (`2072` in Finland). |
| **III. Productive Incubation**<br>`SS1->SS2 (50/50 · Table 21)` (`n=8`) | `2027 (4Y)`<br>`2028 (5Y)`<br>`2038 (15Y)`<br>`2065 (42Y)` | `44.8%` vs. `44.8%`<br>`45.0%` vs. `45.9%`<br>`40.9%` vs. `61.2%`<br>`29.6%` vs. `127.3%` | `45.9%`<br>`46.7%`<br>`46.8%`<br>`38.8%` | `+1.1 pp`<br>`+0.8 pp`<br>**`-14.4 pp`**<br>**`-88.5 pp`** (`91%`) | **`-1.1 pp`**<br>**`-1.7 pp`**<br>**`-5.9 pp`**<br>**`-9.2 pp`** (`9%`) | `+2.6%`<br>`+3.7%`<br>`+14.6%`<br>`+31.2%` | `-NZD 5.1B`<br>`-NZD 3.7B`<br>`+NZD 81.2B`<br>`+NZD 833.0B` | `+NZD 6.0B`<br>`+NZD 10.0B`<br>`+NZD 82.9B`<br>**`+NZD 467.3B`** | **Stern-Kick -> Tax-Buoyancy Paydown:** `-NZD 5.1B` 4-yr human-capital investment is offset in Year 4 (`44.8%`) by `+2.6%` real GDP lift, expands 2065 GDP `+31.2%`, reaches `<= 30%` in `2064` (`29.6%` in `2065` -> `22.1%` in Yr 60), and delivers `+NZD 467.3B` welfare PV. |

*Stacked Coalition Diagnostic:* Combining Archetypes I and II (`2026 Coalition (All)`, `n=23`) compounds both channels—contracting real GDP by `-13.1%` in New Zealand (`-12.2%` in Finland), eroding `-NZD 357.9B` (`-EUR 241.8B`) in welfare present value, and breaching the `250.0%` sovereign market-closure ceiling in **`2053`** (`2052` in Finland).

### What the Triad Proves About 4-Year Cash Scoring

Look solely at the `2027 (4Y)` `Cumul. OBEGAL` column in Table 4.1:
* A thin 4-year cash rule ranks **Archetype II (`Unannounced` cuts, `+NZD 2.9B`)** first, **Archetype III (`SS1->SS2` investment, `-NZD 5.1B`)** second, and **Archetype I (`Announced` giveaways, `-NZD 18.0B`)** third.
* By **Year 5 (`2028`)**, Archetype II's `-0.5 pp` numerator saving is already wiped out 1-for-1 by its `+0.5 pp` denominator contraction (`45.9%` vs. `45.9%` `SS0`), while Archetype III's `+3.7%` real GDP expansion has already pushed its Debt-to-GDP ratio **below** baseline (`45.0%` vs. `45.9%`).
* By **Year 42 (`2065`)**, the 4-year cash winner (`Unannounced`) has driven Debt-to-GDP to **`227.2%`** (heading to `250%` closure in `2068`) and destroyed **`-NZD 184.4B`** in household welfare, while the 4-year cash "cost" (`SS1->SS2`) has compressed Debt-to-GDP to **`29.6%`** (`91%` via tax-buoyancy and interest-saved numerator paydown, `9%` via real-GDP denominator growth) and generated **`+NZD 467.3B`** in welfare present value.

![Figure 4.1 — Why Four-Year Cash Budgets and Generational Accounting Rank the Same Policies in Opposite Order](./output/NZ_Dunedin1972/Fig_Doc3_Accounting_Lens_Translator_Dunedin_22.png)

*Figure 4.1: Reading the same policies through different fiscal lenses. What looks like a modest short-term cash saving inside a 4-year budget window often turns into a large multi-decade liability once lost tax buoyancy and rising social-remediation costs are counted.*

![Figure 4.2 — Apples-to-Apples Annual Flows: What Goes Out Below Zero vs. What Compounds Above Zero](./output/NZ_Dunedin1972/Fig_11Layer_Welfare_And_MirrorInvestments_Dunedin_22.png)

*Figure 4.2: A household-style view of the full 60-year ledger. Bars below zero show every public dollar invested each year alongside the red line of status-quo debt drift; stacked bars above zero show the compounding household and fiscal returns—including the hatched Arts & Civic cap—that retire the upfront outlay and turn the whole compact strongly positive.*

---

## 4. Beyond Dollars: Diagnostic Scans Across Four Native-Unit Planes

Just as a single Debt-to-GDP scalar hides the numerator/denominator split, a single monetary ledger hides physical bottlenecks in human time, ecosystem condition, and scientific bench capacity. Rather than fabricating shadow dollar prices for unpaid caregiving or freshwater catchments, `IGWelfare` co-registers **four native-unit planes** (`Asset` in `BNZD` / `% CE`, `Time` in `hr/wk` under strict `168.0 hr/wk` closure, `Nature` in `UN SEEA-EA [0, 1]` condition, and `Innovation` in nameplate-capped recombinant flow; full specification in [Document 2T, Section T7](Document%202T.md)).

### Table 4.2: Four Worked Multi-Plane Pathology Scans (`NZ_Dunedin1972`)

| Diagnostic Case | 4-Yr `OBEGAL` Cash | 4-Ring `PV25` (`BNZD`) | Native-Unit Physical Signal | Diagnostic Takeaway |
| :--- | :---: | :---: | :--- | :--- |
| **1. `NIWA_ZeroCash_Swap`** (`-C31` telemetry + `+C08` expensing) | **`+0.00`** | **`-23.78`** | `+73.3%` sensor noise; `-26.87%` innovation flow | **Sensor-Darkening Mirage:** Identically cash-neutral over 4 years, yet blinds environmental early-warning triggers and degrades R&D throughput. |
| **2. `Super70_Trap`** (Debt-first pension hike to Age 70) | **`+2.84`** | **`-59.62`** | `-1.99 hr/wk` time; **`+14.91 pp`** thick burnout tail | **Time-Strip-Mining Mirage:** Withdraws grandparental (*kaumātua* / *kuia*) care and pushes manual-tier cohorts onto burnout and disability-substitution cliffs. |
| **3. `Paneke_Poneke_C32p`** (Protected urban cycleways & school routes) | `-0.62` | **`+19.64`** | `+1.85 hr/wk` effective time; `-3.38 pp` burnout | **Multi-Ledger Trim-Tab:** Converts dead commute time into health restoration and relieves `+0.67 hr/wk` of parental school-run drag; compounds with clubs (`+C29`) to `+45.69 BNZD`. |
| **4. `SS2_Full_Stewardship`** (`SS2` + `C29, C31, C32, C51`) | `-14.34` | **`+731.30`** *(clean spillover `+39.78B` at `m_Ref = 1.00`)* | `+7.31 hr/wk` time; `-8.14 pp` burnout; `+0.3162` `SEEA`; `GERD -> 2.14% GDP` | **Joined-Up Capacity Activation:** Unlocks the `~75%` of outer-ring time, nature, and R&D capacity left idle by fiscal-only compacts without double-counting. |

![Figure 4.3 — The Four-Ring Telescope: Tracking Money, Human Time, Nature, and Innovation in Their Native Units](./output/NZ_Dunedin1972/Fig_Doc2T_FourRing_Telescope_Dunedin_22.png)

*Figure 4.3: Why dollars alone miss half the economy. Co-registering financial assets alongside weekly family time budgets (`168 hr/wk`), catchment ecosystem health, and science bench capacity exposes hidden bottlenecks—such as burnout cliffs or sensor-darkening cuts—without inventing artificial dollar prices.*

![Figure 4.4 — How Physical Time, Nature, and Innovation Spill Over Into the Public Balance Sheet](./output/NZ_Dunedin1972/Fig_Doc2T_System_And_Fiscal_Bridge_Dunedin_22.png)

*Figure 4.4: Side-by-side comparison of the four pathology scans in Table 4.2, contrasting zero-cash telemetry cuts and Age-70 pension hikes against safe cycleways and joined-up full stewardship.*

---

## 5. Thin Scalar Risk & Carbon Accounting vs. Thick Multi-Plane Resilience Tomography

A third governance blind spot arises when small open economies evaluate climate treaties (`NDC1`/`NDC2`), natural-capital stewardship, and macro-fiscal shock buffers through thin scalar scorecards. Under strict `0-ULP` pure-economic isolation (`Enable_Resilience = false`, `Enable_NDC = false`), every welfare gain of the Two-Phase Generational Compact (`+20.19% CE`, `+319.7 kFTE` jobs, Age 64–65 Super solvency) holds without assuming a single basis point of avoided disaster loss. Activating the opt-in **Unpriced Resilience, `NDC`/`SDG`, & 7-Shock Stress Tomography** suite (`Enable_Resilience = true`, preserving the exact `1.0x` `[61, 7, 9, 7]` Bellman state space; full policy and technical specifications in [Document 1G](Document%201G.md) and [Document 2R](Document%202R.md)) exposes two thin-scalar mirages:

1. **The Thin-Scalar Carbon & Offshore-Credit Mirage (`NDC` Paradox):** Global Integrated Assessment Models (`DICE`, `REMIND`) and 3-year cash budgets treat offshore `NDC` credit purchases (`NZD 11.83B–12.89B` `PV2%`) and steep-country exotic *Pinus radiata* monoculture (`R2_Offshore_NDC_Pine_Monoculture`) as "least-cost compliance." Thick multi-plane tomography across **five native-unit absorptive slack stocks** ($`S_1 \dots S_5`$: hard trunks, natural basins, clinical/civic surge, exergy/trade autonomy, and balance-sheet headroom) shows that outsourcing mitigation drains foreign exchange ($`S_4, S_5`$) and strips catchment slack ($`S_2: 0.460 \to 0.320`$), pushing expected cascaded fiscal shock costs from **`2.34%` to `3.61%` of GDP/yr** and dropping `SDG` Composite Resilience from `36.0` to **`30.7/100`**.
2. **The Thin-Scalar Fiscal-Headroom Mirage (`Cohort_Hardship` Cliffs & the 75-Year Debt Ratchet):** Standard sovereign stress tests ask only whether bond auctions clear—making `42%` initial net Crown debt look comfortably buffered. Reverse stress testing along nine orthogonal and compound hazard rays (`H1`–`H9`) proves that **`Cohort_Hardship`**, not sovereign bond closure, is the binding red-line margin on every ray: low-slack `SS0` households fail at sub-historical shock multiples (`0.62x`–`0.81x` across eight of nine rays), minting overlapping 25-year `OCL` scarring liabilities that ratchet 75-year net Crown debt from `228.3%` unshocked to **`394.1%` of GDP** (`+165.8 pp` shock wedge; Finland `206.6% -> 291.2%`, `+84.6 pp`).

### Table 4.3: Verified Multi-Plane Resilience & 7-Shock Stress Tomography (`NZ_Dunedin1972` & `FI_FBC1987`)

| Regime & Twin | Expected Fiscal Shock Direct (`ZT3`) / Total (`% GDP/yr`) | `SDG` Score (`/100`) & `NDC` 2035 Gap | Red-Line Survival Frontier (`H1`–`H9` `RED`) | 75-Yr Shocked Debt (`2097`) & Ratchet Wedge | Ex-Ante 5D Bellman Tail-ON (`Table 41`) | Multi-Plane Tomographic Diagnosis |
| :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **`R1` `SS0` Status-Quo Drift** (`NZ`) | `1.12%` / **`2.34%`** | **`36.0`** (`84.00 Mt`, `NZD 11.83B`) | `0.62x`–`1.08x` (`< 1.0x` on `8/9` rays) | **`394.1%`** (`+165.8 pp` vs. `228.3%`) | **`-7.55% CE`** (`-10.79%` assets) | **Low-Slack Scarring Trap:** Degrading slack (`0.400 -> 0.276`) compounds Treasury's `10% GDP/decade` shock ratchet; tail risk drains assets instead of building precautionary buffers. |
| **`R2` Offshore-`NDC` & Pine Drift** (`NZ`) | `1.36%` / **`3.61%`** | **`30.7`** (`91.56 Mt`, `NZD 12.89B`) | *Degraded below `R1`* | *Amplified FX & slash spiral* | **`-10.59% CE`** (`-15.20%` assets) | **Carbon-Shortcut Mirage:** Offshore credit FX bleed and exotic-pine slash amplify `H1`/`H3` cascades (`rho = 0.588`), worsening welfare `-3.04 pp` below `R1`. |
| **`R3` Deferred `H7` Benthic & Trunk** (`NZ`) | `1.28%` / **`3.10%`** | **`31.8`** (`84.00 Mt`, `0.829` trawl) | *Degraded (`S1 = 0.342`, `S2 = 0.350`)* | *Deferred break-fix ratchet* | *Tracked via `S1`/`S2` gate* | **Transition Deferral Paradox (`H7 -> H1/H2/H3`):** Deferring selective fisheries and `Sector 4B` renewals strips physical and benthic buffers, inflating ecological amplification (`M_2 = 1.314x`). |
| **`R6` `SS2` Full Compact + `Taiao` & Treaty** (`NZ`) | `0.56%` / **`0.76%`** | **`83.8`** (`11.76 Mt`, `NZD 1.66B`) | **`2.44x`–`5.26x`** (`3.56x`–`5.04x` lift) | **`16.4%`** (**`0.0 pp`** ratchet) | **`+17.57% CE`** (`+25.11 pp` vs. `B1`) | **Self-Healing High-Slack Equilibrium:** Cuts expected fiscal shock tax by `68%`, unlocks **`+6.42 pp CE`** (`NZD 1,077.3B` `PV2%`) Real-Option Value (`+2.16 pp` / `NZD 362.3B` `Zero-Tier-3`), and halves `Abroad` emigration (`10.98% -> 5.60%`). |
| **Nordic Twin `R1 -> R6`** (`FI_FBC1987`) | `1.64% ->` **`0.89%`** | `56.5 ->` **`87.1`** (`38.0 -> 4.56 Mt`) | `0.78x–1.43x ->` **`1.65x–4.31x`** | `291.2% ->` **`40.9%`** (`+84.6 -> 0.0 pp`) | `-5.57% ->` **`+12.61% CE`** | **Cross-Country Validation:** Higher baseline municipal slack (`S1 = 0.675`) explains Finland's `+20.5 pt` `SS0` head start; `SS2` delivers **`+4.27 pp CE`** (`EUR 463.8B` `PV2%`; `+1.54 pp` `Zero-Tier-3`) option value and zero terminal ratchet. |

*Epistemic Floor & Precautionary Check:* Even when every Tier-3 cross-hazard cascade is switched off (`Enable_Tier3_Cascades = false`), `SS2` still expands Aotearoa's red-line survival frontier to **`2.67x`–`6.90x`** and delivers **`+2.16 pp CE` (`NZD 362.3B` `PV2%`)** of pure balance-sheet and direct-infrastructure option value (`+1.54 pp CE` / `EUR 167.1B` in Finland). Independently, the opt-in ex-ante 5D Bellman tail-risk check (`Table 41`) confirms that turning left-tail capability hazards on widens the `SS2` vs. `SS0` welfare advantage from `+20.16 pp` (tail-risk OFF) to **`+25.11 pp`** (tail-risk ON)—and **`+28.16 pp`** over offshore-`NDC`/pine drift (`B5 - B2`).

![Figure 4.5 — Five Absorptive Buffers and Reverse Stress-Test Survival Frontiers Across Nine Hazards](./output/NZ_Dunedin1972/Fig_Doc1G_Resilience_Slack_And_Frontiers_Dunedin_22.png)

*Figure 4.5: How much punishment the economy can absorb before households hit a hardship red line. Under status-quo drift (`R1`) or offshore-credit shortcuts (`R2`), eight of nine hazard rays break below a `1.0x` historical event; under full stewardship (`R6`), survival headroom expands three- to five-fold.*

![Figure 4.6 — The 75-Year Decadal Debt Ratchet vs. Self-Healing High-Slack Recovery](./output/NZ_Dunedin1972/Fig_Doc1G_Decadal_Ratchet_And_OptionValue_Dunedin_22.png)

*Figure 4.6: What happens when a once-per-decade shock hits a stretched balance sheet versus a resilient one. On the status-quo path, each decade's crisis ratchets sovereign debt permanently higher (`228.3%` -> `394.1%` of GDP); on the high-slack `SS2` path, the economy absorbs shocks and recovers with zero terminal ratchet.*

---

## 6. Run Your Own Scan: A Five-Minute Interactive Explorer Workbook

Every finding in Tables 4.1 and 4.2 can be audited directly in your browser—no MATLAB or Octave installation required. Open the [Policy Mirage Explorer](docs/igwelfare_policy_mirage_explorer.html?kaupapa=policy) and [Clearinghouse Explorer](docs/igwelfare_clearinghouse_explorer.html) and try four quick scans:

1. **Audit the Numerator/Denominator Split (`Policy Mirage Explorer -> View C`):**
   Select the `Unannounced (C21–29)` preset and compare the three Debt-to-GDP curves: `SS0` baseline (dashed), `Fixed-Y0` numerator isolation (`D_t / Y_0`, dotted), and full endogenous `D_t / Y_t` (solid). Watch the `+NZD 2.9B` Year-4 cash gain vanish in Year 5 (`2028`) as GDP contraction lifts the solid curve back to `45.9%`, then switch to `SS1->SS2 (50/50 · Table 21)` to see the Year-4 stern-kick resolve into a `29.6%` (`2065`) paydown.
2. **Test the Zero-Cash Telemetry Swap (`Policy Mirage Explorer -> Custom Vector`):**
   Toggle `-C31` (public-good Earth/freshwater telemetry cut) against `+C08` (corporate asset expensing) to verify how a `0.00 BNZD` 4-year cash swap still registers severe multi-decade erosion across `PV25`, `SEEA` condition, and innovation flow.
3. **Inspect `UN SDG` & `BODE³` Blind Spots (`Policy Mirage Explorer -> Lens 8`):**
   Toggle `SS1` on and check the live Drèze–Stern blind-spot strip to see why enacting partial capability bills automatically raises the marginal social return on unlegislated complements (`S07 Acute Oncology`, `S11 Whānau Care`, `S08 Immunisation/Biosecurity`).
4. **Stress-Test Deliberative Closure Under Synergy Haircuts (`Clearinghouse Explorer`):**
   Compare 1972-style low backlogs (`82.4%` scalar closure) against 2026 backlogs (`0.0%` scalar closure, `96.4%` false-positive cash truces), then apply the **`-30%` `CBAx` attribution haircut** and **`-50%` double haircut** to verify that ranged, state-contingent multi-assembly compacts retain `96.3%` and `60.0%` viable closure respectively—and survive past `1.25σ` correlated external shocks.
5. **Audit All-Hazards Slack, Reverse Frontiers, & Decadal Debt Ratchet (`Enable_Resilience = true`):**
   Run `SuiteOpts.Enable_Resilience = true` (see [USER_GUIDE.md](USER_GUIDE.md)) to reproduce `Table37_Resilience_Slack_And_SDG_Audit_*.csv` through `Table41_Resilience_Bellman_Precautionary_Check_*.csv` and inspect `Fig_Doc1G_Resilience_Slack_And_Frontiers_*.png` and `Fig_Doc1G_Decadal_Ratchet_And_OptionValue_*.png` across both `NZ_Dunedin1972` and `FI_FBC1987`.

---

## 7. Where to Go Next in the Monograph Suite

* **For the full mathematical derivation of thick vs. thin operators, Jensen's Inequality, and the 4-Plane Matrix Stack:** [Document 2T](Document%202T.md).
* **For the micro-founded 5D/7D/8D Bellman equations, Finnish twin validation, and 4-Tier contribution registry:** [Document 2A–2G](Document%202A.md).
* **For the unpriced resilience channel, `NDC`/`SDG` & *Te Tiriti* stewardship, 7-shock stress tomography, and formal specification:** [Document 1G](Document%201G.md) and [Document 2R](Document%202R.md).
* **For the narrative coalition synthesis and public-facing fiscal architecture:** [Document 3](Document%203.md).
* **For the Five-Assembly Citizens' Assembly compact, contingent contracts (`K01–K15`), and sortition governance:** [Document 1F](Document%201F.md).
