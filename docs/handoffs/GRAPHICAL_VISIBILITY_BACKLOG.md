# Graphical Visibility Backlog (Rule 7 — Tier-3 Visual Audit)

Running cross-suite backlog of thesis-level insights currently sitting at Tier 1 (reference-legible) or Tier 2 (table-legible) that lack clear Tier-3 visual visibility in our monograph graphics layer. Populated during the `doc1-edits` metric-hygiene sweep for execution in a dedicated graphics wave.

---

## Priority & Difficulty Key
- **Easy / Clean Real-Terms:** Directly plotted from existing real-terms CSV ledgers (`output/NZ_Dunedin1972/*.csv`, `FI_FBC1987`, `SE_SCB1987`) with zero monetary-policy assumptions.
- **Medium / Structural Composition:** Combines two existing real-terms ledgers or regional profiles onto one clear comparison canvas.
- **Hard / Monetary-Boundary:** Touches nominal statutory ceilings (e.g., `2-4%/yr` nominal rates caps) vs. real civil-construction cost inflation where monetary policy and CPI dynamics belong to the Reserve Bank of New Zealand (RBNZ); requires explicit framing of real-vs.-nominal assumptions rather than importing monetary policy into `IGWelfare`.

---

## Document 1A (`Document 1A.md` — Flagship Overture)

| ID | Thesis Insight | Current Tier | Difficulty | Target Doc(s) | Data Source(s) | Design Notes & Architectural Caveats |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **G-1A-1** | **Rates-Cap Headline Camouflage vs. Reform** (`NZD 4,227/HH/yr` hidden Year-30 bill vs. `+NZD 5,858/HH/yr` dividend) | Tier 3 in `Doc 1G` (`Fig 1G.6`) + HTML Explorer; Tier 2 in `Doc 1A/1B/5` | **Hard (Monetary Boundary)** | Reuse/simplify `Fig 1G.6` for `Doc 1B` (optional) | `LocalRates_Cap_Sidecar_2023_2086_Dunedin_22.csv`, `LocalRates_Regional_Report6_Dunedin_22.csv`, `Table 46` | **Important Caveat:** Modeling nominal statutory caps (`2-4%/yr`) requires real-vs.-nominal inflation assumptions (civil-cost wedge `-0.85%/yr`) even though `IGWelfare` deliberately leaves monetary policy to the RBNZ. Any future chart must frame the real civil-cost wedge strictly as a parametric relative-price stress band—not an endogenous inflation forecast—and show the flat capped general-rates line vs. ballooning uncapped water/break-fix surcharge against falling `SS2` bills. |
| **G-1A-2** | **Onshore Corporate Capital Retention (`Table 46`):** Blanket CIT Cut (`NZD 2,033B` dividend leak) vs. Estonian Reinvested Expensing (`NZD 664B` retained onshore, `NZD 6,032B` cumulative CapEx) | Tier 2 (`Table 46`) | **Easy (Clean Real-Terms)** | `Doc 1B`, `Doc 1I` (linked from `Doc 1A` Part I.2) | `Table46_4Sector_FlowOfFunds_SFC_NZ_Dunedin1972.csv` | High-leverage visual for directors/founders: compact paired horizontal bars comparing `SS0`, `SS2_Blanket_CIT_Cut`, and `SS2_Estonian_Reinvested_Expensing` on 60-year `Cum_FDI_Dividend_Leak_BCurr` and `Cum_Onshore_Firm_CapEx_BCurr` (zero monetary assumptions). |
| **G-1A-3** | **`LTFM` `200% -> 22%` 2065 Debt-to-GDP Trajectory (Thick-Ratio Split) & Governance Equipoise Horizon Bars** | Tier 1–2 (`LTFM`, `Table 21`) | **Easy–Medium (Real-Terms)** | `Doc 1A` (Exec/Part V), `Doc 5`, `MONIAC` | `Table 21` / `Table40` + `Doc 2T §T1.1` decomposition | Gives visual anchor to the opening thesis: Panel A tracks `SS0` (`~200%`) vs. `SS2` (`~22%`) with numerator (fiscal cash/interest) vs. denominator (real GDP) decomposition; Panel B visualizes the Governance Equipoise asymmetry from the Policy Explorer: individual 3-to-4-yr cuts (`NZD 0.5B-2.5B`) generating `5x-15x` (`NZD 5B-25B`) long-run impairment and full-term stacking reaching `~NZD 180B-235B` over 25-30 years. |
| **G-1A-4** | **`Dunedin 1972 (22.0%)` vs. `GUiNZ 2009 (28.5% Nat / 34-37% AKL)` Ages 0–5 Hardship Retrenchment** | Tier 1–2 (prose only in Part III.2) | **Easy (Clean Real-Terms)** | `Doc 1A` Part III.2, `Doc 1B` | `NZ_Dunedin1972` vs. `NZ_GUiNZ2009` `Table 15` / `Table 16` | Compact 2-bar/regional comparison strip showing how the 1972-to-2009 housing-squeeze shift widened the vulnerable launch pool and lifted Year-5 actuarial BCR (`3.84x -> 4.26x`). |
| **G-1A-5** | **National Pooling vs. Regional Nest-Feathering (`Queenstown 2.18x` vs. `Rural_North 0.14x` Tax Base)** | HTML Explorer slider only | **Easy (Clean Real-Terms)** | `Doc 1B`, `Doc 1D` (linked from `Doc 1A` Part I.3) | Regional pooling ledger (`P80+` taxable wealth share vs. child cohort share by region) | Side-by-side share chart exposing the 13x–15x mismatch between taxable property-wealth capacity and child cohort density across New Zealand regions. |
| **G-1A-6** | **`[E1 + E2]` Direct Floor (`NZD 362B`) vs. `[E3]` Cascaded Option Value (`NZD 1,077B`) & `NZ x FI x SE` Parity** | Tier 2 (`Tables 47 & 49`) + `Doc 1G` figures | **Easy (Cross-Link Only)** | Keep `Doc 1A` clean; verify visual clarity in `Doc 1G` & `Doc 5` | `Table 47`, `Table 49` | No extra `Doc 1A` clutter required; confirm `Doc 1G` / `Doc 5` firewall chart makes the `Zero-Tier-3` dominance visually unmistakable. |
| **G-1A-7** | **Dynamic Complementarity Theory of Change (*Six Heroes, One Summit*)** | Tier 3 (A1 workshop poster exists: `Fig_MirrorHero_A1_SixHeroes_OneSummit_Dunedin_22`) | **Easy (Clean Real-Terms)** | `Doc 3` (centerpiece), `Doc 1A` (pointer) | `Table 19` / 11-layer attribution CSV | Existing A1 6-panel poster is ideal for boardroom/workshop facilitation; consider adding a compact monograph-scale 1-panel summary bar (Solo Move vs. Shared Gold Synergy Wedge vs. Coalition Lift across the 6 Heroes) inside `Doc 3` so letter/A4 readers can read every label without an A1 plotter. |

---

## Wave A (`MONIAC_TO_TOMOGRAPHY.md`, `Document 1B`, `1C`, `1D`, `Document 5`)

*(Audit finding: `Document 1D` already embeds 8 strong figures; `MONIAC`, `Document 1B`, `Document 1C`, and `Document 5` currently embed **0 figures**.)*

| ID | Thesis Insight | Current Tier | Difficulty | Target Doc(s) | Data Source(s) | Design Notes & Architectural Caveats |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **G-MONIAC-1** | **From 1D Hydraulic Tanks (1949 MONIAC) to 5-Sector / 27-Cohort Tomography** | Tier 1–2 (prose + equations only) | **Medium (Schematic)** | `docs/notes/MONIAC_TO_TOMOGRAPHY.md` | Architectural spec (`7x7` plumbing + `[61,7,9,7]` MFG + 2-node HVDC) | Clean vector schematic showing why thin single-tank cash views miss multi-horizon sign flips and cross-sector cost shifting. |
| **G-1B-1** | **Four-Mandate (`M1`–`M4`) Evidentiary Firewall Scorecard (`Table 47`)** | Tier 2 (`Table 47` Markdown table) | **Easy (Clean Real-Terms)** | `Doc 1B`, `Doc 5` | `Table47_Fiduciary_Mandate_Scorecard_NZ_Dunedin1972.csv` | Two-band horizontal scorecard showing `M4` winning strictly inside the locked `[E1 + E2]` `Zero-Tier-3` bedrock (before any `[E3]` cascade parameter turns on), then separating cleanly under `[E3]` decadal shocks. |
| **G-1B-2** | **Three-Twin Institutional Plumbing Proof (`NZ x FI x SE`, `Table 49`)** | Tier 2 (`Table 49`) | **Easy (Clean Real-Terms)** | `Doc 1B`, `Doc 5`, `Doc 1I` | `Table49_ThreeTwin_Comparative_Fiduciary_Ledger.csv` | Compact 3-country comparison bar/slope chart showing identical `19/19` household/firm parameters producing divergent productivity and solvency strictly from tax, municipal, and early-capability plumbing. |
| **G-5-1** | **2008–2026 Six-Shock Debt Ratchet (`5.4% -> 43.7%` GDP) & `Gabrielle_2023` Employer Survival (`10.9%` vs. `55.4%`)** | Tier 2 (`Tables 43 & 43D`) | **Easy (Clean Real-Terms)** | `Doc 5`, `Doc 1B` (cross-ref `Doc 1G`) | `Table 43`, `Table 43D` CSVs | Step-staircase of net Crown debt across the six 2008–2026 shocks paired with a clean 2-bar `Gabrielle_2023` local-employer survival panel (unbuffered vs. pre-emptive buffers). |
| **G-1C-1** | **6-Page Front-Door "Dual-Foil" Visual Anchor** | Tier 2 (ASCII/Markdown tables only) | **Easy (Clean Real-Terms)** | `Doc 1C` | Reuse/crop `Fig_11Layer` or `Table 47` summary panel | Gives the flagship 6-page brief one unmistakable visual anchor without bloating page count. |
---

## Wave B (`Document 1E`, `1F`, `1G`, `1H`, `1I`)

*(Audit finding: Strong existing Tier-3 visual coverage in `Document 1E` [2 figs], `Document 1F` [3 figs], `Document 1G` [6 figs, including `Fig 1G.6` for statutory rates-cap camouflage], and `Document 1H` [4 figs]. **`Document 1I` currently embeds 0 figures.**)*

| ID | Thesis Insight | Current Tier | Difficulty | Target Doc(s) | Data Source(s) | Design Notes & Architectural Caveats |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **G-1I-1** | **Three-Twin R&D, Productivity, & Net Foreign Asset Divergence (`NZ x FI x SE`, `Table 49`)** | Tier 2 (`Table 49`) | **Easy (Clean Real-Terms)** | `Doc 1I` (Section 2) | `Table49_ThreeTwin_Comparative_Fiduciary_Ledger.csv` | Paired small-multiples bar chart contrasting R&D intensity (`1.47%` vs. `2.98%` / `3.51%` GDP), hourly productivity gap (`~40%`), and NFA (`-145%` drift vs. `+75%` reform / `+17%` FI / `+28%` SE). |
| **G-1I-2** | **Non-Commutative Sequencing: `Order A` Offshore-First (`M3`) vs. `Order B` Bench-First (`M4`)** | Tier 2 (`Table 47`) | **Easy (Clean Real-Terms)** | `Doc 1I` (Section 4) | `Table47_Fiduciary_Mandate_Scorecard_NZ_Dunedin1972.csv`, `Table46` | 2-panel side-by-side comparison: Panel A shows onshore capability value capture (`20.5%` vs. `61.6%`) and cumulative onshore CapEx (`Table 46`); Panel B shows Year-75 shocked net debt (`418.9%` vs. `16.4%` GDP). |
| **G-1I-3** | **Applied-Science Bench Attrition Telemetry (`517 -> 193 FTE`, `G.49` Case Study)** | Tier 1 (prose + audited annual report) | **Easy (Clean Real-Terms)** | `Doc 1I` (Section 3) | `G.49` / Callaghan Innovation FTE series (`2020/21`–`2025/26`) | Simple step-down bar/line showing team dispersion (`517 -> 409 -> 275 -> 193 FTE`) against flat `PBE IPSAS 21` zero-PPE-impairment accounting—making occupancy-contingent valuation loss visually immediate. |
