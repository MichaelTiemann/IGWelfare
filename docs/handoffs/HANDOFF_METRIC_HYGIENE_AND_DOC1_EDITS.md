# Handoff: Suite-Wide Metric Hygiene & `doc1-edits` Editorial Polish

## 1. Repository & Branch State
- **Branch:** `doc1-edits` (stay on `doc1-edits` across RTX 5090 and MacBook until ready to collapse/merge to `main`)
- **Saved Editorial Skill Active:** `economic-editorial-metric-hygiene` (encodes all 6 locked metric-hygiene groundrules)
- **Recent Commits:**
```text
474053b docs(moniac): sharpen LTFM fulcrum, 5-sector spine, valuation inversion, Table 44C routing, and Mean-CVaR Bellman antenna
70f3958 docs(wave-2.6a): mark full 107/107 Octave and MATLAB CUDA verification complete
a9605b9 fix(tests): sandbox test_doc2t_four_ring_parity CSV writes to tempname()
```
- **Working Tree:**
```text
## doc1-edits...origin/doc1-edits
?? foo.sh
```
- **Completed on `doc1-edits`:**
  - `docs/notes/MONIAC_TO_TOMOGRAPHY.md` (`474053b`): LTFM 20-year fulcrum + accelerating healthcare decay, tissue-density X-ray + collision-free 5-sector/energy-exergy spine, abundance valuation inversion (gimbal lock), `Table 44C` Option A rewrite routing to `Document 1H`, subtle 2-3-2 inner-operators bridge (`Doc 1F`, `Doc 5`, `Doc 3`), and Mean-CVaR precautionary Bellman tail operator (`P(s' | s, x, a)`) with toned-down three-exit fiduciary antenna (`Doc 2A`, `Doc 2R`).

---

## 2. First Concrete Target: `Document 1A.md` (Governance Equipoise & Headline Camouflage)

Flagged excerpt in `Document 1A.md`:
> At the root of that drift is a governance blind spot: public finance routinely violates Governance Equipoise (s. 131 / Document 5) -- requiring proposed investments to clear multi-year business cases while booking cuts to maintenance, early capability, community venues, and monitoring as 3-year cash savings (NZD 1B-2B) that quietly generate NZD 10B-20B in near-term liabilities and NZD 200B-400B in long-run economic impairment. Worse still, single-ledger cash scoring rewards Headline Camouflage: capping council rate headlines without fixing the renewal backlog merely shifts NZD 4,227/HH in hidden Year-30 break-fix drag onto households (Table 46).

**Action Items for Fresh Chat:**
1. Confirm exact horizon/unit of `NZD 4,227/HH` from `Table 46` below (annual Year-30 `/HH/yr` flow vs. cumulative 30-year stock) and confirm horizons/bases for the `NZD 10B-20B` and `NZD 200B-400B` bands.
2. Apply the 6 rules in `economic-editorial-metric-hygiene` to `Document 1A.md` first, then sweep `Document 1B-1I.md`, `Document 5.md`, and any residual prose `BNZD` hits in `docs/notes/MONIAC_TO_TOMOGRAPHY.md` via idempotent Python patchers.
3. After each batch, verify:
   - `python3 scripts/audit_doc_references.py` (`TOTAL ISSUES: 0`)
   - `python3 scripts/validate_data_dictionary.py`
   - `python3 scripts/run_tests_parallel.py --runtime octave --tier docs`
4. **Hard Guardrails:** NEVER delete `tests/output/` (golden-master fixtures); keep all GFM MathJax glitter-free.

---

## 3. `Table 46` Exact Unit Inspection (Auto-Gathered)
#### `output/FI_FBC1987/Table46_4Sector_FlowOfFunds_SFC_FI_FBC1987.csv`
- Columns (18): `Regime`, `Terminal_Year`, `Terminal_GDP_BCurr`, `NL_Household_BCurrYr`, `NL_DomesticCorp_Flow_BCurrYr`, `NL_ConsolidatedGov_BCurrYr`, `NL_RestOfWorld_BCurrYr`, `QuadrupleEntry_MaxAbsErr`, `Cum_CIT_Revenue_BCurr`, `Cum_FDI_Dividend_Leak_BCurr`, `Cum_Onshore_Firm_CapEx_BCurr`, `Cum_Offshore_Reinsurance_BCurr`, `Terminal_NFA_OpenLoop_PctGDP`, `Terminal_NFA_SFC_PctGDP`, `Terminal_CorpLand_Reval_Memo_BCurrYr`, `Unified_Theta_Comm_Share`, `Mean_Comm_Rates_PassThrough_ToHH`, `RatesCap_InfraReal_Binding_PctYr`
  - Row 1: `Regime=SS0_Baseline | Terminal_Year=2086 | Terminal_GDP_BCurr=267.580567013021 | NL_Household_BCurrYr=20.9862961122096 | NL_DomesticCorp_Flow_BCurrYr=-10.9582903465344 | NL_ConsolidatedGov_BCurrYr=-40.5711869246785 | NL_RestOfWorld_BCurrYr=30.5431811590033 | QuadrupleEntry_MaxAbsErr=1.10337203618135e-16 | Cum_CIT_Revenue_BCurr=779.547069118622 | Cum_FDI_Dividend_Leak_BCurr=447.342638354021`
  - Row 2: `Regime=SS2_Blanket_CIT_Cut | Terminal_Year=2086 | Terminal_GDP_BCurr=456.621992374937 | NL_Household_BCurrYr=79.1894890134246 | NL_DomesticCorp_Flow_BCurrYr=-14.8332175477243 | NL_ConsolidatedGov_BCurrYr=-23.3117837044687 | NL_RestOfWorld_BCurrYr=-41.0444877612316 | QuadrupleEntry_MaxAbsErr=1.72953746282509e-16 | Cum_CIT_Revenue_BCurr=758.296150045257 | Cum_FDI_Dividend_Leak_BCurr=857.977062976687`
  - Row 3: `Regime=SS2_Estonian_Reinvested_Expensing | Terminal_Year=2086 | Terminal_GDP_BCurr=456.621992374937 | NL_Household_BCurrYr=81.0683827239395 | NL_DomesticCorp_Flow_BCurrYr=-7.03556234439934 | NL_ConsolidatedGov_BCurrYr=-28.0979266763123 | NL_RestOfWorld_BCurrYr=-45.9348937032278 | QuadrupleEntry_MaxAbsErr=1.55941488987644e-16 | Cum_CIT_Revenue_BCurr=510.484968210467 | Cum_FDI_Dividend_Leak_BCurr=609.423915757274`
#### `output/NZ_Dunedin1972/Table46_4Sector_FlowOfFunds_SFC_NZ_Dunedin1972.csv`
- Columns (18): `Regime`, `Terminal_Year`, `Terminal_GDP_BCurr`, `NL_Household_BCurrYr`, `NL_DomesticCorp_Flow_BCurrYr`, `NL_ConsolidatedGov_BCurrYr`, `NL_RestOfWorld_BCurrYr`, `QuadrupleEntry_MaxAbsErr`, `Cum_CIT_Revenue_BCurr`, `Cum_FDI_Dividend_Leak_BCurr`, `Cum_Onshore_Firm_CapEx_BCurr`, `Cum_Offshore_Reinsurance_BCurr`, `Terminal_NFA_OpenLoop_PctGDP`, `Terminal_NFA_SFC_PctGDP`, `Terminal_CorpLand_Reval_Memo_BCurrYr`, `Unified_Theta_Comm_Share`, `Mean_Comm_Rates_PassThrough_ToHH`, `RatesCap_InfraReal_Binding_PctYr`
  - Row 1: `Regime=SS0_Baseline | Terminal_Year=2086 | Terminal_GDP_BCurr=416.346425613559 | NL_Household_BCurrYr=2.22337970281535 | NL_DomesticCorp_Flow_BCurrYr=-21.6721202610585 | NL_ConsolidatedGov_BCurrYr=-96.0634537940615 | NL_RestOfWorld_BCurrYr=115.512194352305 | QuadrupleEntry_MaxAbsErr=1.70555547855678e-16 | Cum_CIT_Revenue_BCurr=1437.36786704796 | Cum_FDI_Dividend_Leak_BCurr=1270.44972542538`
  - Row 2: `Regime=SS2_Blanket_CIT_Cut | Terminal_Year=2086 | Terminal_GDP_BCurr=645.805827557201 | NL_Household_BCurrYr=86.7085335203163 | NL_DomesticCorp_Flow_BCurrYr=-27.1175394279943 | NL_ConsolidatedGov_BCurrYr=-69.0694980388218 | NL_RestOfWorld_BCurrYr=9.47850394649985 | QuadrupleEntry_MaxAbsErr=1.60446151441143e-16 | Cum_CIT_Revenue_BCurr=1249.47791408391 | Cum_FDI_Dividend_Leak_BCurr=2032.75721199005`
  - Row 3: `Regime=SS2_Estonian_Reinvested_Expensing | Terminal_Year=2086 | Terminal_GDP_BCurr=645.805827557201 | NL_Household_BCurrYr=86.4951078220926 | NL_DomesticCorp_Flow_BCurrYr=-8.25937627032323 | NL_ConsolidatedGov_BCurrYr=-75.1936227669467 | NL_RestOfWorld_BCurrYr=-3.04210878482272 | QuadrupleEntry_MaxAbsErr=1.42113500504136e-16 | Cum_CIT_Revenue_BCurr=923.155932188995 | Cum_FDI_Dividend_Leak_BCurr=1368.34820729972`
#### `output/NZ_GUiNZ2009/Table46_4Sector_FlowOfFunds_SFC_NZ_GUiNZ2009.csv`
- Columns (18): `Regime`, `Terminal_Year`, `Terminal_GDP_BCurr`, `NL_Household_BCurrYr`, `NL_DomesticCorp_Flow_BCurrYr`, `NL_ConsolidatedGov_BCurrYr`, `NL_RestOfWorld_BCurrYr`, `QuadrupleEntry_MaxAbsErr`, `Cum_CIT_Revenue_BCurr`, `Cum_FDI_Dividend_Leak_BCurr`, `Cum_Onshore_Firm_CapEx_BCurr`, `Cum_Offshore_Reinsurance_BCurr`, `Terminal_NFA_OpenLoop_PctGDP`, `Terminal_NFA_SFC_PctGDP`, `Terminal_CorpLand_Reval_Memo_BCurrYr`, `Unified_Theta_Comm_Share`, `Mean_Comm_Rates_PassThrough_ToHH`, `RatesCap_InfraReal_Binding_PctYr`
  - Row 1: `Regime=SS0_Baseline | Terminal_Year=2086 | Terminal_GDP_BCurr=416.628202368569 | NL_Household_BCurrYr=0.639269126500234 | NL_DomesticCorp_Flow_BCurrYr=-21.9944243592053 | NL_ConsolidatedGov_BCurrYr=-94.8413875883193 | NL_RestOfWorld_BCurrYr=116.196542821024 | QuadrupleEntry_MaxAbsErr=1.36321716416763e-16 | Cum_CIT_Revenue_BCurr=1436.58928118145 | Cum_FDI_Dividend_Leak_BCurr=1270.08506915352`
  - Row 2: `Regime=SS2_Blanket_CIT_Cut | Terminal_Year=2086 | Terminal_GDP_BCurr=645.588287941303 | NL_Household_BCurrYr=86.469980699054 | NL_DomesticCorp_Flow_BCurrYr=-27.1486381399186 | NL_ConsolidatedGov_BCurrYr=-69.1197456478105 | NL_RestOfWorld_BCurrYr=9.79840308867511 | QuadrupleEntry_MaxAbsErr=1.70031946756744e-16 | Cum_CIT_Revenue_BCurr=1248.8999088231 | Cum_FDI_Dividend_Leak_BCurr=2031.94708207135`
  - Row 3: `Regime=SS2_Estonian_Reinvested_Expensing | Terminal_Year=2086 | Terminal_GDP_BCurr=645.588287941303 | NL_Household_BCurrYr=86.2612328765392 | NL_DomesticCorp_Flow_BCurrYr=-8.30453529757709 | NL_ConsolidatedGov_BCurrYr=-75.2405369026822 | NL_RestOfWorld_BCurrYr=-2.71616067627991 | QuadrupleEntry_MaxAbsErr=1.28331426411832e-16 | Cum_CIT_Revenue_BCurr=922.728882635465 | Cum_FDI_Dividend_Leak_BCurr=1367.80286926555`
#### `output/SE_SCB1987/Table46_4Sector_FlowOfFunds_SFC_SE_SCB1987.csv`
- Columns (18): `Regime`, `Terminal_Year`, `Terminal_GDP_BCurr`, `NL_Household_BCurrYr`, `NL_DomesticCorp_Flow_BCurrYr`, `NL_ConsolidatedGov_BCurrYr`, `NL_RestOfWorld_BCurrYr`, `QuadrupleEntry_MaxAbsErr`, `Cum_CIT_Revenue_BCurr`, `Cum_FDI_Dividend_Leak_BCurr`, `Cum_Onshore_Firm_CapEx_BCurr`, `Cum_Offshore_Reinsurance_BCurr`, `Terminal_NFA_OpenLoop_PctGDP`, `Terminal_NFA_SFC_PctGDP`, `Terminal_CorpLand_Reval_Memo_BCurrYr`, `Unified_Theta_Comm_Share`, `Mean_Comm_Rates_PassThrough_ToHH`, `RatesCap_InfraReal_Binding_PctYr`
  - Row 1: `Regime=SS0_Baseline | Terminal_Year=2086 | Terminal_GDP_BCurr=6286.32046356883 | NL_Household_BCurrYr=-854.826589133207 | NL_DomesticCorp_Flow_BCurrYr=-434.567921343269 | NL_ConsolidatedGov_BCurrYr=438.674752121563 | NL_RestOfWorld_BCurrYr=850.719758354913 | QuadrupleEntry_MaxAbsErr=1.77228131385971e-16 | Cum_CIT_Revenue_BCurr=19206.162155062 | Cum_FDI_Dividend_Leak_BCurr=12150.9630150044`
  - Row 2: `Regime=SS2_Blanket_CIT_Cut | Terminal_Year=2086 | Terminal_GDP_BCurr=11104.9070867047 | NL_Household_BCurrYr=743.287275439425 | NL_DomesticCorp_Flow_BCurrYr=-564.009489891237 | NL_ConsolidatedGov_BCurrYr=431.14110029488 | NL_RestOfWorld_BCurrYr=-610.418885843067 | QuadrupleEntry_MaxAbsErr=1.65565730586062e-16 | Cum_CIT_Revenue_BCurr=19409.5546896453 | Cum_FDI_Dividend_Leak_BCurr=24838.3827659424`
  - Row 3: `Regime=SS2_Estonian_Reinvested_Expensing | Terminal_Year=2086 | Terminal_GDP_BCurr=11104.9070867047 | NL_Household_BCurrYr=823.754733295559 | NL_DomesticCorp_Flow_BCurrYr=-368.232170923513 | NL_ConsolidatedGov_BCurrYr=308.538859794932 | NL_RestOfWorld_BCurrYr=-764.061422166978 | QuadrupleEntry_MaxAbsErr=1.35409311002818e-16 | Cum_CIT_Revenue_BCurr=13151.9142577037 | Cum_FDI_Dividend_Leak_BCurr=17114.0431398586`

---

## 4. Read-Only Pre-Flight Metric Hygiene Scan Across `Doc 1*`, `Doc 5`, `MONIAC`
#### `Document 1A.md` (755 lines)
- Prose `BNZD` hits: 0 | Same-line macro+`/HH` scale-jump hits: 2 | 4+ sig-fig prose hits: 35
  - [Scale-jump L11] Over the past fifty years, Aotearoa New Zealand has slipped from the top tier of OECD GDP per capita into the bottom half for labour productivity, while Treasur
  - [Scale-jump L46] > Throughout this suite, **`[E1]`** marks exact quadruple-entry Stock-Flow-Consistent (`SFC`) conservation laws across Households, Domestic Firms, Consolidated 
  - [High-precision prose L11] Over the past fifty years, Aotearoa New Zealand has slipped from the top tier of OECD GDP per capita into the bottom half for labour productivity, while Treasur
  - [High-precision prose L46] > Throughout this suite, **`[E1]`** marks exact quadruple-entry Stock-Flow-Consistent (`SFC`) conservation laws across Households, Domestic Firms, Consolidated 
  - [High-precision prose L59] > * **Compound generational impact (`[E1 + E2]` bedrock):** Compresses struggling adult launches from **22.0%–28.5% down to 4.0% (`SS1`) and 1.5% (`SS2`)**, unl
  - [High-precision prose L67] * **The Generational Payoff:** Combining First-2000-Days *whānau* wraparound with adolescent **Montessori / *Tuakana–Teina* mentoring** and a universal Youth Ca
  - [High-precision prose L78] > * **Deepen the 100% domestic talent & applied-science pool:** Retaining `~3,550` skilled graduates/yr, expanding thriving youth launches (`23.2% -> >61.0%`), 
  - [High-precision prose L101] > * **Replace Headline Camouflage with Consolidated Reality (`[E1 + E2]`):** Uniting micro (`CBAx`/`TAWA`) and macro (`LTFM`/`OLG`) ledgers exposes how rates ca
#### `Document 1B.md` (139 lines)
- Prose `BNZD` hits: 0 | Same-line macro+`/HH` scale-jump hits: 1 | 4+ sig-fig prose hits: 10
  - [Scale-jump L122] * **`[E2]` Calibrated Structural & Peer-Tested Bedrock (Locked Bedrock, Part II — `Zero-Tier-3`):** Micro-founded household, housing, and firm responses tested 
  - [High-precision prose L18] 1. **Orientation (Seeing All Four Sectors on One Page — Locked `[E1 + E2]` Bedrock):** By tracking **Households**, **Domestic Businesses**, **Consolidated Crown
  - [High-precision prose L19] 2. **Resolution (Seeing Inside Thin Averages Before Thresholds Break — `[E1 + E2]` Direct Floor vs. `[E3]` Stress Envelope):** National averages hide the local 
  - [High-precision prose L47] * **Helping Ratepayers for Real vs. The Rates-Cap & Water-Carve-Out Illusion (`Report 6` Local-Rates Ledger):** Voters are rightly frustrated as average househo
  - [High-precision prose L48] * *How to win for ratepayers instead:* Capitalize catch-up water and transport trunks over their 50-to-80-year working lives on the consolidated public balance 
  - [High-precision prose L49] * **Growing Domestic Business Without Leaking Tax Cuts Offshore (`Table 46`):** Every growth-minded policymaker wants New Zealand firms investing in modern plan
  - [High-precision prose L50] * *How to back builders instead of passive extraction:* Zero-rate corporate profits that are **retained and reinvested onshore** in equipment, R&D, and staff wh
#### `Document 1C.md` (163 lines)
- Prose `BNZD` hits: 0 | Same-line macro+`/HH` scale-jump hits: 0 | 4+ sig-fig prose hits: 9
  - [High-precision prose L31] * **We misallocate capital into passive property while starving local pipes and provincial ratepayers.** Over the next two decades, roughly **NZD 1.6 trillion**
  - [High-precision prose L44] * **Statutory Rates-Cap Camouflage:** Capping council rate headlines without fixing the `60.0%` renewal backlog does not save households money; it forces reacti
  - [High-precision prose L48] 1. **Track the Whole Distribution, Not Just Averages:** Instead of scalar spreadsheet averages that miss compounding household risks, our open-source **5-Region
  - [High-precision prose L74] 1. **The Front Lifting Foil (Dual-Gate Human Capability):** Universal First-2,000-Days family wraparound and fresh nutrition at **Gate 1 (Ages 0–5)** paired wit
  - [High-precision prose L91] *(For the full line-item receipts—including the `Starting XV` / `Impact Bench` staged opt-in, renewable-exergy FX headroom for a `3%` defence ramp, `~65,000` pr
  - [High-precision prose L94] Macroeconomic models summarize labor taxation with a single effective labor-tax rate (`22.00% -> 18.25%`), whereas wage earners pay New Zealand's progressive 5-
#### `Document 1D.md` (211 lines)
- Prose `BNZD` hits: 0 | Same-line macro+`/HH` scale-jump hits: 1 | 4+ sig-fig prose hits: 12
  - [Scale-jump L171] * **Consolidated Crown–Local Balance-Sheet Gate (`[E1 + E2]` Bedrock, `Table 46`):** Statutory non-water council rates caps (`2–4%/yr` nominal) eroded by civil-
  - [High-precision prose L23] <p style="font-size: 0.80em; line-height: 1.28; text-align: left; margin: 4px 0 0 0;"><em>Figure 1D.1: Apples-to-Apples annual flows (<code>National</code>, <co
  - [High-precision prose L28] * **Wartime Resolve Without Wartime Tragedy (*"All Must Give Some, None Must Give All"*):** In war, a nation asks its youth to give everything so the country ma
  - [High-precision prose L44] 1. <span style="background-color:#F5C21F; color:#1A1200; font-weight:700; padding:1px 6px; border-radius:3px;">★ Wedge 1</span> **— Dual-Gate Human Capital Syne
  - [High-precision prose L64] <p style="margin: 0;"><strong>How to read Figure 1D.3A (11-Track Wave Matrix):</strong> Read left to right across Waves <code>W1–W13</code> (Years 1–13). Orange
  - [High-precision prose L86] 2. **Day-1 Early-Adopter Bridge Grants (`17.3%` Existing *Tuakana* Base, Folding In by Year 13):** Rather than starving urban or provincial youth for six years—
  - [High-precision prose L88] 4. **Dual-Speed Revenue Synchronization & Crown-Local Trunk Compact (`Tracks 10–11`):** A **3-year fast ramp** on Capital Gains and Estate settlements (`Waves 1
#### `Document 1E.md` (283 lines)
- Prose `BNZD` hits: 0 | Same-line macro+`/HH` scale-jump hits: 1 | 4+ sig-fig prose hits: 13
  - [Scale-jump L135] * Modeled on Reykjavik's municipal *Frístundakort* (Leisure Card, launched in 2007 to universalize structured youth recreation within Iceland's broader *Planet 
  - [High-precision prose L38] 3. **Actuarial Micro-Costs & `[E3]` 4-Wedge Hatched Attribution (`Table 19E`):** Pricing community participation (**NZD 180 to NZD 2,800 per participant-year**)
  - [High-precision prose L49] In Rebecca and Pete Davis's documentary *Join or Die* (2023) [Ref 2], Harvard political scientist Robert Putnam (*Bowling Alone* [Ref 1]) and public health rese
  - [High-precision prose L108] * **Oranga Tamariki State Care (`Exit 1`):** ~**NZD 180,000** per child care-year (exceeding NZD 200,000/yr in residential youth justice).
  - [High-precision prose L109] * **Avoidable Acute & Mental Health Hospitalisations (`Exit 2`):** **NZD 6,500 to NZD 14,500** per acute episode, plus chronic adult comorbidity drag across the
  - [High-precision prose L110] * **Persistent Truancy & NEET Trajectory (`Node 9 -> Node 17`):** Over **NZD 450,000** per detached youth in discounted lifetime welfare transfers, lost PAYE/GS
  - [High-precision prose L111] * **Premature Elder Loss of Independence:** **NZD 78,000 to NZD 115,000/yr** in aged residential care subsidies when socially isolated seniors deteriorate earli
#### `Document 1F.md` (453 lines)
- Prose `BNZD` hits: 0 | Same-line macro+`/HH` scale-jump hits: 1 | 4+ sig-fig prose hits: 22
  - [Scale-jump L418] To ensure that the Five Contingent Citizens' Assemblies (`A1`–`A5`) and their `15` bilateral ranged contracts (`K01`–`K15`) govern national resilience, energy p
  - [High-precision prose L31] * **Lower taxes on work and enterprise** (cutting corporate tax drag and lowering working-age PAYE taxes by nearly 4 percentage points to 18.25%—equivalent on N
  - [High-precision prose L74] * **How the Five-Assembly Clearinghouse Steers — Trim-Tabs and Calibrated Stern-Kick:** Heavy vessels are not turned by brute force on the main rudder stock; th
  - [High-precision prose L90] *Note on epistemic boundaries:* The `1972 -> 2026` feasible-set geometry and `CBAx` solvency payoffs sit inside our locked **`[E1 + E2]` `Zero-Tier-3` bedrock**
  - [High-precision prose L95] * **Rock 2 — Private Information & the Myerson–Satterthwaite (1983) Impossibility Theorem:** Classic Nash Bargaining assumes every party's true walk-away thresh
  - [High-precision prose L100] * **Implements the Cooperative Core (`0/30` Blocking Sub-Coalitions) & Eliminates Unilateral Shading:** Pegs net fiscal credits to each lane's Vickrey pivot con
  - [High-precision prose L116] * **Stage 3 (Deep Decay & Root Canal — NZD 2,500):** Defer the NZD 200 filling for three years to "save money," and decay does not grow at 3% inflation. Bacteri
#### `Document 1G.md` (393 lines)
- Prose `BNZD` hits: 0 | Same-line macro+`/HH` scale-jump hits: 1 | 4+ sig-fig prose hits: 13
  - [Scale-jump L317] 1. **Statutory Non-Water Council Rates Cap & Three-Waters Carve-Out (`Wave H2-B` — `[E1 + E2]` Locked Bedrock):** Models a statutory `2–4%/yr` nominal cap on no
  - [High-precision prose L30] 1. **A Locked `[E1 + E2]` Direct Resilience Bedrock (`NZD 362.3B`) That Triples to `NZD 1,077.3B` Under `[E3]` Cascades:** Even if a skeptic turns off every cro
  - [High-precision prose L31] 2. **Resolving the Small-Country `NDC` Paradox Without Altruistic Hand-Waving:** Global Integrated Assessment Models (`DICE`, `REMIND`) make small-country mitig
  - [High-precision prose L34] 5. **Breaking the 75-Year Decadal Debt Ratchet Across All Three Twins (`NZ x FI x SE`):** Over a 75-year horizon (`25 x 3-yr` periods) subjected to Treasury-cal
  - [High-precision prose L60] * **`[E3]` Compound-Shock & Hysteresis Stress Envelope (Strictly Above the Firewall):** Activates empirically calibrated cross-hazard contagion via the sub-crit
  - [High-precision prose L118] * **`R5` vs. `R6` Isolates the Pure Macro Dividend of `Taiao` & *Te Tiriti* Ecological Restoration:** Even after completing every fiscal, tax, child-investment,
  - [High-precision prose L136] 1. **Paris Agreement `NDC1`/`NDC2` Shortfalls Are Sovereign Foreign-Exchange Liabilities, Not Optional Aspirations:** Under Aotearoa's Paris Agreement commitmen
#### `Document 1H.md` (231 lines)
- Prose `BNZD` hits: 2 | Same-line macro+`/HH` scale-jump hits: 0 | 4+ sig-fig prose hits: 11
  - [Prose BNZD L40] 4. **Zero-Cash Supermodularity (`+C32 +C29`) and Breaking the Rural-vs-Urban Zero-Sum Myth:** Evaluated in separate ministerial silos, safe urban cycleways and 
  - [Prose BNZD L132] * **What Happens When Transport and Civic Infrastructure Join Hands (`+C32 +C29`):** On a Treasury 4-year cash ledger, building safe active corridors and fundin
  - [High-precision prose L39] 3. **The Dual Sensor-Darkening Mirage (`16/76` Blank Stats NZ Sensors + `+73.3%` `NIWA` Noise Inflation):** Today, **`16` of Stats NZ's `76` official wellbeing 
  - [High-precision prose L40] 4. **Zero-Cash Supermodularity (`+C32 +C29`) and Breaking the Rural-vs-Urban Zero-Sum Myth:** Evaluated in separate ministerial silos, safe urban cycleways and 
  - [High-precision prose L41] 5. **The Bidirectional Finland Mirror (`4.50x` *Peruskoulu* Foundation Multiplier & Two Unfinished Nordic Bridges):** Out-of-sample testing on `FI_FBC1987` show
  - [High-precision prose L57] * **`Ring 4 — Human Capability, Civic Commons, & Innovation` (`6` Channels):** First-2,000-Days (`Gate 1`) and early-adolescent mentoring (`Gate 2`) yields, coh
  - [High-precision prose L98] * **Why 4-Year Cash Budgets Systematically Reward Value Destruction:** Every one of the Top-4 4-year cash "winners" (`#1` through `#4` in `Silo L1`, booking `+N
  - [High-precision prose L119] Leaving 21% of the dashboard unpopulated is passive blindness; defunding earth-system, freshwater, and public-science monitoring (`-C21 -C22 -C31`) is **active 
#### `Document 1I.md` (175 lines)
- Prose `BNZD` hits: 0 | Same-line macro+`/HH` scale-jump hits: 0 | 4+ sig-fig prose hits: 6
  - [High-precision prose L20] 3. **Aotearoa's Second-Chance Do-Over (Broadened Sovereign Anchor Demand, Section 4 — `[E1 + E2]` Bedrock vs. `[E3]` Stress Envelope):** Multi-year public inves
  - [High-precision prose L32] * **Foundational & Vocational Mastery (Ages 0–18 Into Trades & Polytechnics):** Early childhood health (*First 2,000 Days*) and adolescent mentoring launch youn
  - [High-precision prose L129] 2. **Biomedical Devices, Diagnostics & Health-System Translation:** A public health system employing nearly `80,000` full-time-equivalent staff (`Health New Zea
  - [High-precision prose L138] * **If Your Priority Is Keeping the Country Running When Supply Chains Snap (*Shock Readiness & Resilience*):** COVID-19 vaccine/PPE scrambles, Cyclone Gabriell
  - [High-precision prose L139] * **If Your Priority Is Stopping the Balance-Sheet Leak (*Balance Sheet & `TRL 1–9` Solvency*):** You want public education and science dollars to compound onto
  - [High-precision prose L161] 1. **Compare `Order A` Offshore-First (`M3`) vs. `Order B` Capability-First (`M4`):** Open the **[Policy Mirage & Consolidated Reality Explorer](docs/igwelfare_
#### `Document 5.md` (270 lines)
- Prose `BNZD` hits: 0 | Same-line macro+`/HH` scale-jump hits: 0 | 4+ sig-fig prose hits: 7
  - [High-precision prose L25] Thirty years after New Zealand's first mixed-member proportional (`MMP`) election, the administrative wiring of the central state displays visible strain. As do
  - [High-precision prose L66] 1. **Statutory Council Rates Caps and Water-Utility Carve-Outs — Compounding Real Renewal Deficits (`LocalRates_Regional_Report6`):** Suppose central government
  - [High-precision prose L67] 2. **Blanket Corporate Tax Cuts vs. Reinvested-Earnings Expensing (`Table 46`):** Because **`34.0%`** of New Zealand's private corporate equity is foreign-owned
  - [High-precision prose L93] * *1. Early Childhood & Adolescent Foundations (`theta_c`, Ages 0–18):* Intensive *First 2,000 Days* family/ECE support followed by *Tuakana* adolescent mentori
  - [High-precision prose L108] * **Why Pre-Shock Buffers Outperform Post-Shock Bailouts (`Tables 43, 43D & 47`):** Across New Zealand's six major `2008–2026` shocks (from the `2008` GFC and `
  - [High-precision prose L206] 1. **Truthful Package Clearing Without Horse-Trading (`[2B-Prop-Core1]`):** Tested across all 32 sub-coalition combinations (`Compute_Assembly_Clearinghouse_Led
#### `docs/notes/MONIAC_TO_TOMOGRAPHY.md` (143 lines)
- Prose `BNZD` hits: 1 | Same-line macro+`/HH` scale-jump hits: 0 | 4+ sig-fig prose hits: 2
  - [Prose BNZD L81] Siloed ministries evaluating one budget bid at a time miss the compounding returns created when complementary investments move together—and equally underestimat
  - [High-precision prose L54] `IGWelfare` crosses that boundary by coupling its $`7 \times 7`$ macro-spatial plumbing to a two-equation **Mean Field Game** spanning `27` overlapping generati
  - [High-precision prose L81] Siloed ministries evaluating one budget bid at a time miss the compounding returns created when complementary investments move together—and equally underestimat
