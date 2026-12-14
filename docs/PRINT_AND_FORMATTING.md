# IGWelfare Print, Layout, & ISO 216 Formatting Standards

Living reference for document layout, figure aspect ratios, plotter presets (`src/utils/IGW_UI_Style.m`), and deliberate per-figure or per-document exceptions.

---

## 1. ISO 216 Page & Figure Matrix

| Format & Orientation | Dimensions (`mm`) | Canonical Use Cases |
| :--- | :---: | :--- |
| **A3 Portrait** | `297 × 420` | All monograph documents (`Document 1A–1F`, `2A–2E`, `2T`, `3`, `GLOSSARY.md`) and **3-panel Sankey** diagrams |
| **A3 Landscape** | `420 × 297` | **4-quadrant analytical figures** and **2-panel Sankey** diagrams |
| **A1 Portrait** | `594 × 841` | **Vertically stacked 4-panel Sankey** diagrams (plotter output with scaled fonts and full-frame fill) |

---

## 2. Document Typography & Print Hygiene (A3 Portrait)

* **Markdown & Math:** Strict GitHub-Flavored Markdown (GFM) with parsimonious MathJax (`$` / `$$` or `` $`...`$ `` per repo convention) and clean sans-serif body typography.
* **Table Width Discipline:** Keep narrative volumes (`1C`, `1A`, `3`) to compact 3–5 column tables so rows do not cramp or wrap awkwardly on A3 portrait; delegate dense 7+ column line-item ledgers to `Document 1B` (Answer Key).
* **Page Breaks:** Avoid legacy ASCII spacer boxes (`[ THIS SPACE INTENTIONALLY LEFT BLANK ]`) and raw HTML `<br clear="all" />` breaks; let headings, figures, and horizontal rules control vertical flow.

---

## 3. Figure & Plotter Conventions

* **Renderer:** Standardize on MATLAB HG2 `exportgraphics` via `src/utils/IGW_UI_Style.m` to minimize PNG diff drift.
* **Panel Proportions:** Slight non-squareness in 2-panel and 4-panel matrices is acceptable when needed to give titles, axis labels, and legends clean breathing room without shrinking font legibility.
* **Legends:** Prefer transparent or semi-transparent legend backgrounds and wider canvas framing over compressing data axes.

---

## 4. Running Exceptions Log

Record deliberate deviations from the default ISO 216 presets or typography rules here as they arise during print review:

| Target File / Figure | Default Rule | Approved Exception & Reason | Date |
| :--- | :--- | :--- | :--- |
| `Fig_Hierarchical_Wedges_And_MirrorInvestments` | Standard A3 landscape framing | Wider aspect with semi-transparent legend background rather than rescaling data axes | 2026-12-10 |
| Orbital Insertion chart (`Document 1D`) | Standard vertical axis fill | Slightly compressed vertical scale to give legend clean clearance | 2026-12-10 |
| `Fig1_Daruich_Cohort_Welfare_4Region` | Standard `A4_landscape` single chart | `A4_portrait` so it sits side-by-side with trimmed 4-column `Table 1` on A3 portrait | 2026-12-13 |
| `FigE8_LeeSeshadri_4Region_Counterfactuals` | 4-quadrant `A3_landscape` | `2 × 1` `A4_portrait` stack (Earnings + Welfare payoffs only; blank `BM Baseline` omitted) | 2026-12-13 |
| `Fig2_Kiyotaki_Housing_Estates_4Region` | 2-panel `A4_landscape` | Standalone Endogenous Regional Population Shares with top-to-bottom `Auckland -> Rural` legend | 2026-12-13 |
| `FigFert_4Region_Bargaining_Solvency` | 4-quadrant `A3_landscape` | Standalone `A4_landscape` Ages 60–75 Retirement-Age U-Curve for A3 print legibility | 2026-12-13 |
| *(Add print-markup exceptions below)* | — | — | — |
