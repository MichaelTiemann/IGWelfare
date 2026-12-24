# Handoff: Historical & Chokepoint NZ Shock Validation Wave (`2008–2026` Empirical Backtest & Bidirectional Falsification)

**Target Branch:** `resilience-historical-validation` (cut from `main` after merging `resilience-shocks`)
**Prerequisite Baseline:** `resilience-shocks` (`Tables 37–42`, `Document 1G.md`, `Document 2R.md`, `Document 2T.md` §T7.6, upgraded `scripts/audit_doc_references.py` with MathJax gate)

---

## 1. Mission & Core Research Questions

Evaluate the abstract `IGWelfare` Resilience Tomography operators (`S1`–`S5` slack stocks, queueing-convexity gates `M_k(S_k)`, sub-critical Tier-3 cascade resolvent `(I_7 - Gamma(S))^-1`, `Zero-Tier-3` floor, 25-year `OCL` scarring, and Mode C/D decadal ratchet) against **six concrete New Zealand shock events spanning all five slack channels from the 2008 low-debt starting line**:

1. **2008 Global Financial Crisis (GFC) & Finance-Company Collapse** (2008–2010; preceded by 2006–2008 domestic non-bank finance-company failures and drought)
   *Primary Model Channels:* `H6_Financial_BalanceSheet` (global wholesale funding freeze, credit contraction, Crown Retail Deposit Guarantee, recession) + `H2_Hydrometeorological_Drought` (2007–2008 Waikato/South Island drought).
   *Why It Anchors the Arc:* New Zealand entered 2008 with exceptional `S5` fiscal headroom (~5% net Crown debt, NZ Super Fund growing, consecutive surpluses) and high monetary-policy room (`OCR` at 8.25%), yet thin `S5` private-sector/non-bank credit supervision and high household mortgage leverage. It establishes the true `t = 0` endowment before the `2011 -> 2023` multi-shock ratchet began.
2. **2011 Canterbury / Christchurch Earthquakes** (2010–2011 sequence; Feb 2011 Mw 6.2 urban core hit)
   *Primary Model Channels:* `H1_Kinetic_Physical` + `H6_Financial_BalanceSheet` (EQC Natural Disaster Fund + offshore private reinsurance + Crown rebuild) + `H4_SoftInfra_Service_Collapse` (housing/clinical/mental-health scarring).
3. **2016 Kaikōura / Wellington Earthquake** (Nov 2016 Mw 7.8)
   *Primary Model Channels:* `H1_Kinetic_Physical` + `H5_Oceanic_Isolation` (SH1/rail corridor & CentrePort severance) + `H4_SoftInfra_Service_Collapse` (Wellington CBD office/civic displacement).
4. **2020–2022 COVID-19 Pandemic** (Mar 2020 border closure, lockdowns, wage subsidy & monetary/fiscal expansion)
   *Primary Model Channels:* `H3_Biological_OneHealth` + `H5_Oceanic_Isolation` (border & freight supply chains) + `H4_SoftInfra_Service_Collapse` (clinical/ICU/whānau care surge) + `H6_Financial_BalanceSheet` (sovereign debt & inflation/housing-debt hangover).
5. **2023 Cyclone Gabrielle** (Feb 2023, compounded by Jan 2023 Auckland Anniversary floods; *corrected from 2018*)
   *Primary Model Channels:* `H2_Hydrometeorological_Drought` + `H1_Kinetic_Physical` (road/bridge/power/telecoms trunk collapse) + `H5_Oceanic_Isolation` (East Coast regional cut-off) + `S2` catchment/exotic-pine slash amplification.
6. **Strait of Hormuz Closure (Post-Marsden-Point Exergy & Maritime Chokepoint)**
   *Primary Model Channels:* `H5_Oceanic_Isolation` + `H6_Financial_BalanceSheet` (current-account / terms-of-trade / RBNZ stagflation squeeze) + exergy/fuel-import shock on **`S4_ExergyTradeAutonomy`**.
   *Why It Completes the Basis:* Following the April 2022 closure of New Zealand's sole oil refinery at Marsden Point, NZ relies 100% on imported refined fuels sourced largely from Asian refineries dependent on Middle Eastern crude transiting Hormuz. Entering from a depleted post-2023 `S5` fiscal position (`~42%+` net Crown debt) with ~3–4 weeks of onshore minimum stockholding (`MSO`) and offshore IEA ticket reliance, a Hormuz closure hits `Rural` and `Small` regions hardest (`ebar_energy` is `3.0x` higher in `Rural` than `Auckland`), squeezes primary-sector diesel, urea/LNG fertilizer, and jet fuel, and tests whether "thin" fuel-excise cuts lose to pre-emptive `SS2` domestic electrification (`2.93x` exergy yield `e_N / e_F`, `~NZD 14.5B/yr` fossil-import FX savings).

---

## 2. The Five Mandatory Audit Questions Per Event (Anti-Hindsight Protocol)

For every event `e in {GFC_2008, ChCh_2011, Kaikoura_Wlg_2016, COVID_2020, Gabrielle_2023, Hormuz_Closure}`, map empirical New Zealand records onto the 5-stock native slack vector `S = (S1_HardTrunk, S2_BiophysicalBasin, S3_SoftCivicSurge, S4_ExergyTradeAutonomy, S5_BalanceSheetHeadroom)` and answer five disciplined questions:

1. **Pre-Shock Endowment (`S_pre(e)`):** *What resilience did New Zealand actually have before the event?*
   * Track sovereign net debt / `NFA` / `OCR` headroom (`S5`), EQC Natural Disaster Fund + global reinsurance capacity, physical trunk backlog (`S1`), catchment/forestry condition (`S2`), clinical/ICU/whānau surge capacity (`S3`), and onshore refined-fuel days-of-cover / domestic refining / freight redundancy (`S4`).
2. **Drawdown / Consumption (`Delta_S_used(e)` + Fiscal/GDP/OCL Hit):** *How much resilience was consumed to absorb the shock?*
   * Separate **balance-sheet buffers burned** (Crown debt step-ups, EQC fund exhaustion, deposit-guarantee payouts, private reinsurance draws, temporary fuel-excise/wage subsidies) from **physical, exergy, and human-capital buffers burned** (deferred maintenance, housing/CBD displacement, onshore fuel/fertilizer inventory depletion, clinical burnout, and cohort hardship/education loss).
3. **Replenishment & Rebuild Accounting (`Delta_S_rebuilt(e)` vs. `Delta_S_unreplaced(e)`):** *How much did we replace, restock, or rebuild—and what was left unreplenished?*
   * Track the **Sequential Net-Slack Carryover Law**:
     `S_pre(e+1) = S_pre(e) - Delta_S_used(e) + Delta_S_rebuilt(e)`
   * Test the central Mode C hypothesis from `2008 -> 2026`: did partial rebuilds and unreplenished buffers (`S5` net debt ratcheting `~5% -> ~15% -> ~25% -> ~19% -> ~42%+`, EQC fund depletion, deferred `S1` water/transport renewal, `S2` pine-slash catchments, `S3` clinical staffing fatigue, and the 2022 Marsden Point closure cutting domestic `S4` refining buffer to zero) force New Zealand to enter each subsequent shock closer to the queueing pole `M_k(S_k)`?
4. **Objective Tomography & Telemetry Signal vs. Actual Decisions (Before & During):**
   * Ask strictly *without 20/20 hindsight*: **what would the `IGWelfare` tomography (`S1`–`S5` slack gauges, `AMBER`/`RED` frontiers) and real-time telemetry (`Comprehensive Actuarial Solvency` vs. `3-yr Cash OBEGAL`) have flagged before and during the event, and how did that differ from decisions taken or not taken?**
   * Examples to test objectively:
     * *2008 GFC:* Tomography confirms pre-2008 fiscal prudence (`S5`) and rapid `OCR`/liquidity intervention, while flagging the unpriced private-debt/finance-company tail and post-GFC failure to redirect capital from urban housing into productive `S2` enterprise (setting up the 2010s housing-affordability cliff).
     * *2011 ChCh:* Telemetry confirms the value of EQC + reinsurance + low starting debt, while flagging the 25-year `OCL` mental-health/housing scarring tail and the danger of letting EQC reserves and national `S1` water/trunk renewals lag during the post-2011 fiscal consolidation.
     * *2016 Kaikōura/Wlg:* Tomography flags single-point corridor fragility (`SH1` + `CentrePort` + Wellington CBD seismic-code concentration) as an `S1`/`S4` network-bottleneck failure.
     * *2020–2022 COVID-19:* Tomography confirms rapid border control + wage-subsidy household balance-sheet protection (`i_c = 0` corner defense), while flagging thin `S3` ICU/clinical slack and showing how untargeted monetary/housing-price stimulus (`FLP`/LSAP without `SS2` land-tax cooling) over-inflated `Q_reg` and burned `S5` fiscal headroom without building permanent `S1`/`S3` capacity.
     * *2023 Gabrielle:* Telemetry flags the compound `S1` trunk + `S2` exotic-pine slash + depleted `S5` debt interaction as a classic Tier-3 cascade hitting a pre-thinned buffer.
     * *Hormuz Closure:* Tomography flags the 2022 Marsden Point closure as an uncompensated `S4` step-down, showing why reactive fuel-excise cuts burn `S5` cash without restoring `S4` days-of-cover, whereas pre-emptive `SS2` electrification + onshore `MSO` firming compresses both `Rural` hardship and `NFA/GDP` drain.
5. **Bidirectional Confirmation vs. Repudiation Scorecard (Testing Both NZ *and* the Model):**
   * Classify every event into four explicit audit cells so the model itself can be falsified where it misses reality:
     * **Cell A — NZ Action Confirmed by Model:** Ex-ante prudence or crisis response that both NZ executed and the model scores as welfare/solvency-improving.
     * **Cell B — NZ Action Repudiated by Model (Missed Signal):** Decisions taken (or buffers left unreplenished) where model tomography/telemetry identifies a strictly superior counterfactual (`Order B` pre-emptive capacity or targeted `AMBER` stabilizer).
     * **Cell C — Model Prediction Confirmed by NZ Outturn:** Where `Zero-Tier-3` vs. Full Tier-3 propagator outputs match observed NZ Treasury/ICNZ/RBNZ magnitude, rank order, and regional incidence within tolerance.
     * **Cell D — Model Prediction Repudiated / Blind Spot Exposed by NZ Reality:** Where the abstract model *mispredicts* actual NZ outcomes and requires honest caveat or future structural refinement (e.g., 2009–2010 China dairy export rebound cushioning NZ faster than a closed `H6` shock; 2011 offshore private reinsurance acting as an external `S5` transfer outside closed domestic debt laws; 2020 border-elimination speed outperforming standard `H3` endemic curves).

---

## 3. Epistemic Discipline & Referee Guardrails

* **Separate Calibration Anchors from Out-of-Sample Predictions:** Clearly label which empirical facts are already referenced in the model (e.g., Cyclone Gabrielle's NZD 14.5B loss in `Document 2T.md`; Treasury *He Tirohanga Mokopuna 2025* 10%-of-GDP per-decade shock benchmark in `Document 2R.md`) versus genuinely out-of-sample structural tests (`2008 GFC`, `2011 ChCh`, `2016 Kaikōura`, `2020 COVID`, `Hormuz_Closure`).
* **Primary NZ Empirical Sources to Anchor YAML Values:**
  * NZ Treasury (*Budget Economic and Fiscal Updates* 2007–2026, *He Tirohanga Mokopuna 2021/2025*, *Canterbury Earthquake Fiscal Cost* briefs, *Crown Retail Deposit Guarantee* post-mortems, *COVID-19 Response and Recovery Fund* outturns, *North Island Weather Events* assessments).
  * Reserve Bank of New Zealand (`RBNZ` *Financial Stability Reports* 2007–2026; *Review and Assessment of the Formulation and Implementation of Monetary Policy 2017–2022*; insurance/reinsurance & oil/terms-of-trade shock analyses).
  * Toka Tū Ake EQC / Insurance Council of NZ (`ICNZ`) payout & Natural Disaster Fund balance sheets (2008–2025).
  * Ministry of Business, Innovation and Employment (`MBIE` *Fuel Security Study*, Minimum Stockholding Obligation (`MSO`) 21–28 day onshore rules, IEA 90-day ticket structure, and *Energy in New Zealand*).
  * Ministerial Inquiry into Land Uses (Tairāwhiti / Wairoa 2023) & Parliamentary Commissioner for the Environment (`PCE`) catchment/forestry reports.
  * Stats NZ (`GDP`, `CPI`, `LFS`, `Te Kupenga` / wellbeing indicators, regional infrastructure & construction inflation).
* **Strict Zero-Regression Contract:**
  * Do **not** alter existing `Tables 37–42` or any `Enable_Resilience = false` baseline outputs (`0-ULP` isolation).
  * Use canonical contracts directly: `Ensure_Workbench_Initialized`, `Resolve_IGW_OutputDir('', Params.Profile_ID)` (always 2 arguments!), `Load_Resilience_And_Shock_Spec`, `IGW_UI_Style`, `igw_smart_incanvas_legend`, `vfi_active_ax`.
  * Zero defensive `exist(...)` boilerplate; cross-engine MATLAB R2026b and GNU Octave parity.

---

## 4. Proposed 4-Wave Execution Plan

### Wave HV1: Empirical Event Ledger (`YAML` + Loader)
* **Create:** `profiles/NZ_Dunedin1972/sectors/historical_shock_events.yaml`
  * Schema per event (`GFC_2008`, `ChCh_2011`, `Kaikoura_Wlg_2016`, `COVID_2020`, `Gabrielle_2023`, `Hormuz_Closure`):
    * `Year`, `Event_Label`, `Event_Class` (`Historical_Empirical` vs. `Chokepoint_Stress_Or_Live`), `Shock_Mix_Weights_7` (unit-normalized projection onto `H1`–`H7`), `Raw_Physical_Scale_Lambda`
    * `S_Pre_5`, `S_Drawdown_5`, `S_Rebuilt_5`, `S_Unreplaced_5` (all in `[0, 1]` native slack units matching `S1`–`S5`)
    * `Empirical_Direct_Loss_BNZD`, `Empirical_Crown_Fiscal_PctGDP`, `Empirical_Insurance_Reinsurance_BNZD`, `Empirical_NetDebt_Start_PctGDP`, `Empirical_NetDebt_End_PctGDP`, `Empirical_Peak_GDP_Hit_Pct`, `Onshore_Fuel_Days_Cover`
    * `Tomography_ExAnte_Signal`, `NZ_Actual_Action`, `NZ_Action_Confirmed_Or_Repudiated`, `Model_Confirmed_Or_BlindSpot`, `Primary_Sources`
* **Create:** `src/data/Load_Historical_Shock_Events.m` (fail-fast schema validation + MD5 digest).

### Wave HV2: Headless Validation & Counterfactual Replay Engine (`Table 43`)
* **Create:** `src/ledgers/Compute_Historical_Shock_Validation_Ledger.m`
  * Reuses `Load_Resilience_And_Shock_Spec` and the exact queueing-gate / Tier-3 resolvent math from `Compute_Shock_Cascade_And_Ratchet_Ledger.m`.
  * Computes for each of the 6 events:
    1. **Resilience Balance Sheet:** Pre-shock endowment `mean(S_pre)`, total drawdown, rebuild replacement ratio (`sum(rebuilt) / sum(used)`), and unreplaced slack carryover into the next event.
    2. **Model-vs.-Empirical Backtest & Residual Audit:** Direct (`Zero-Tier-3`) vs. Full Tier-3 cascaded fiscal/GDP predictions evaluated at empirical `S_pre(e)` against actual observed NZ Treasury/RBNZ/ICNZ/MBIE outturns—explicitly computing prediction residuals (`Model - Empirical`) to flag both **model confirmations** and **model blind spots / repudiations**.
    3. **Counterfactual `SS2` & Ex-Ante Telemetry Replay:** Evaluates the exact same 6-event sequence (`2008 -> Hormuz`) under counterfactual **`SS0` (Actual Drift)** vs. **`SS2` (Pre-Emptive Compact + Telemetry Rules)** to quantify avoided fiscal debt, avoided `OCL` scarring, avoided `Rural` vs. `Auckland` fuel-hardship incidence, and the net value of replenishing buffers between shocks.
  * Exports: `output/NZ_Dunedin1972/Table43_Historical_NZ_Shock_Validation_NZ_Dunedin1972.csv`.

### Wave HV3: 4-Panel A3 Publication Diagnostic Figure
* **Create:** `plots/resilience_and_shocks/Plot_Doc1G_Historical_Shock_Validation.m` -> `output/NZ_Dunedin1972/Fig_Doc1G_Historical_Shock_Validation_Dunedin_22.png`
  * **Panel A (NW):** *Resilience Balance Sheet Across 6 Events* — Pre-Shock Endowment vs. Drawdown vs. Rebuilt vs. Unreplaced Gap (`2008`, `2011`, `2016`, `2020`, `2023`, `Hormuz`).
  * **Panel B (NE):** *Sequential Net-Slack Erosion (`S1`–`S5`) vs. Sovereign Net Debt (`2008 -> Hormuz`)* — empirical verification of the Mode C unreplenished ratchet starting from ~5% net debt in 2008 through post-2022 `S4` step-down.
  * **Panel C (SW):** *Bidirectional Backtest: Abstract Model vs. Empirical NZ Outturns* — `Zero-Tier-3` direct floor + Full Tier-3 cascaded prediction vs. observed Crown fiscal & total economic loss across all 6 events, visually highlighting both confirmed predictions and model residuals (e.g., 2009 China rebound, 2011 offshore reinsurance transfer).
  * **Panel D (SE):** *Counterfactual `SS0` vs. `SS2` Replay & Prudence Audit* — avoided debt ratchet, avoided `OCL` overhang, and the `S4` electrification shield under `Hormuz_Closure`.

### Wave HV4: Automated Parity Tests & Monograph Integration
* **Create:** `tests/test_historical_shock_validation.m` (verify balance-sheet conservation `S_post == S_pre - used + rebuilt`, strict `Zero-Tier-3 <= Full Tier-3` bounds, positive `SS2` replay savings on all 6 events, explicit residual diagnostics, and `0-ULP` invariance of `Tables 37–42`).
* **Update:** Add concise empirical-validation & bidirectional confirmation/repudiation subsections to `Document 1G.md` (new `§6.4`) and `Document 2R.md` (new `§5.4`), wire test count if added to `run_all_tests.m`, and run `python3 scripts/audit_doc_references.py` until `TOTAL ISSUES: 0`.

---

## 5. Kickoff Prompt for the Fresh Wave Chat

Paste the following to launch Wave HV1 cleanly:

> Read `docs/handoffs/archive/HANDOFF_HISTORICAL_NZ_SHOCK_VALIDATION.md`, `profiles/NZ_Dunedin1972/sectors/resilience_and_shocks.yaml`, and `src/ledgers/Compute_Shock_Cascade_And_Ratchet_Ledger.m`. Let's start Wave HV1 by drafting `profiles/NZ_Dunedin1972/sectors/historical_shock_events.yaml` with rigorously sourced NZ Treasury, RBNZ, EQC, ICNZ, MBIE, and PCE data for the 2008 GFC, 2011 Christchurch earthquake, 2016 Kaikōura/Wellington earthquake, 2020–2022 COVID-19 pandemic, 2023 Cyclone Gabrielle, and Strait of Hormuz closure. For each event, map pre-shock resilience, drawdown, rebuild/replacement ratio, and unreplaced carryover onto `S1`–`S5` and `H1`–`H7`, and score objectively what the model's tomography/telemetry would have signaled—explicitly documenting both where NZ's actions are confirmed or repudiated by the model and where the model itself is confirmed or falsified by real NZ outturns.
