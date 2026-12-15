# Document 4: Economic Tomography & Telemetry — A Diagnostic Field Guide to the `IGWelfare` Explorers
*From Thin Cash Scalars to Thick Policy Vectors: How Multi-Modal Economic Diagnostics Clarify Sovereign Solvency, Household Risk, and Deliberative Choice*

**Author:** Michael Tiemann ([mdtiemann@gmail.com](mailto:mdtiemann@gmail.com))  
**Date:** December 2026 | **Code & Replication Repository:** [github.com/MichaelTiemann/IGWelfare](https://github.com/MichaelTiemann/IGWelfare)

> **Monograph Suite Navigation:** [Document 1A–1F](Document%201A.md) (Strategy, Answer Key, Brief, Rollout, Civic Capital, & Citizens' Assembly Compact) | [Document 2](Document%202.md) & [2A–2G](Document%202A.md) (Technical Specification) | [Document 2T](Document%202T.md) ("Thick" vs. "Thin" Numbers Tutorial) | [Document 3](Document%203.md) (Coalition Architecture & Public Synthesis) | **Document 4 (Diagnostic Tomography & Field Guide)**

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

---

## 5. Run Your Own Scan: A Five-Minute Interactive Explorer Workbook

Every finding in Tables 4.1 and 4.2 can be audited directly in your browser—no MATLAB or Octave installation required. Open the [Policy Mirage Explorer](docs/igwelfare_policy_mirage_explorer.html?kaupapa=policy) and [Clearinghouse Explorer](docs/igwelfare_clearinghouse_explorer.html) and try four quick scans:

1. **Audit the Numerator/Denominator Split (`Policy Mirage Explorer -> View C`):**
   Select the `Unannounced (C21–29)` preset and compare the three Debt-to-GDP curves: `SS0` baseline (dashed), `Fixed-Y0` numerator isolation (`D_t / Y_0`, dotted), and full endogenous `D_t / Y_t` (solid). Watch the `+NZD 2.9B` Year-4 cash gain vanish in Year 5 (`2028`) as GDP contraction lifts the solid curve back to `45.9%`, then switch to `SS1->SS2 (50/50 · Table 21)` to see the Year-4 stern-kick resolve into a `29.6%` (`2065`) paydown.
2. **Test the Zero-Cash Telemetry Swap (`Policy Mirage Explorer -> Custom Vector`):**
   Toggle `-C31` (public-good Earth/freshwater telemetry cut) against `+C08` (corporate asset expensing) to verify how a `0.00 BNZD` 4-year cash swap still registers severe multi-decade erosion across `PV25`, `SEEA` condition, and innovation flow.
3. **Inspect `UN SDG` & `BODE³` Blind Spots (`Policy Mirage Explorer -> Lens 8`):**
   Toggle `SS1` on and check the live Drèze–Stern blind-spot strip to see why enacting partial capability bills automatically raises the marginal social return on unlegislated complements (`S07 Acute Oncology`, `S11 Whānau Care`, `S08 Immunisation/Biosecurity`).
4. **Stress-Test Deliberative Closure Under Synergy Haircuts (`Clearinghouse Explorer`):**
   Compare 1972-style low backlogs (`82.4%` scalar closure) against 2026 backlogs (`0.0%` scalar closure, `96.4%` false-positive cash truces), then apply the **`-30%` `CBAx` attribution haircut** and **`-50%` double haircut** to verify that ranged, state-contingent multi-assembly compacts retain `96.3%` and `60.0%` viable closure respectively—and survive past `1.25σ` correlated external shocks.

---

## 6. Where to Go Next in the Monograph Suite

* **For the full mathematical derivation of thick vs. thin operators, Jensen's Inequality, and the 4-Plane Matrix Stack:** [Document 2T](Document%202T.md).
* **For the micro-founded 5D/7D/8D Bellman equations, Finnish twin validation, and 4-Tier contribution registry:** [Document 2A–2G](Document%202A.md).
* **For the narrative coalition synthesis and public-facing fiscal architecture:** [Document 3](Document%203.md).
* **For the Five-Assembly Citizens' Assembly compact, contingent contracts (`K01–K15`), and sortition governance:** [Document 1F](Document%201F.md).
