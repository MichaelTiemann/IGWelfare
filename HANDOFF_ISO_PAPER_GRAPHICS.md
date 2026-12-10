# Handoff: ISO 216 Physical Paper Graphics Standardization (`iso-paper-graphics`)

## Branch & Status
- **Active branch:** `iso-paper-graphics`
- **Completed:**
  - `[x]` **Wave ISO-0:** Full audit of all 36 figure-creating/exporting MATLAB/Octave files across `pipelines/` (3) and `plots/` (33).
  - `[x]` **Wave ISO-1:** Extended `src/utils/IGW_UI_Style.m` with physical ISO 216 paper presets (`'iso_dims'`, `'figure_iso'`, `'apply_iso'`, `'export_png'`, `'export_ax_png'`) and deterministic even-pixel white-sheet framing (`enforce_exact_iso_png_frame`), verified by `tests/test_iso_paper_graphics.m`.
- **Remaining:**
  - `[x]` **Wave ISO-2a (Core Referee & `2x2` / `1x3` Dashboards -> `A3_landscape`):** Migrate the 14 `NW/NE/SW/SE` and `1x3` dashboards + `Run_LeeSeshadri_Counterfactuals.m`.
  - `[x]` **Wave ISO-2b (FourRing, Defense, Doc1D/1F/3 & Multi-Figure Plotters -> `A3_landscape` / `A3_portrait` / `A4_landscape`):** Migrate multi-mode FourRing/Defense scripts (preserving `get(fig, 'Position')` pixel helpers), `Doc1D` vertical stacks (`A3_portrait`), and single-axis sub-exports (`'export_ax_png'`).
  - `[x]` **Wave ISO-2c (Single-Panel & Compact `1x2` -> `A4_landscape`, Sankeys -> `A3_landscape` / `A3_portrait` / `A1_portrait`):** Migrate `Plot_ChildFates_SSankey.m`, `Plot_ChildFiscal_SSankey.m` (`N_phases == 1` -> `A3_landscape`, `N_phases == 2` -> `A3_landscape`, `N_phases >= 3` -> `A1_portrait` at `220 DPI` for the A1 roll plotter), and remaining single/2-panel scripts.
  - `[x]` **Wave ISO-3 (Verification & Reference Regeneration):** Register `test_iso_paper_graphics` in `tests/run_all_tests.m` (updating manifest count guards), run full Octave test gate, and run `Run_MATLAB_Test_And_Regen` + `scripts/normalize_artifacts.py`.

---

## Canonical ISO 216 Paper Contract (`src/utils/IGW_UI_Style.m`)

All presets maintain the ISO $\sqrt{2} : 1$ (`1.414 : 1`) aspect lattice with ~10-12 mm printable margins inside the physical ISO sheet, screen-PPI-aware pixel `Position` (so `get(fig, 'Position')` continues returning pixels for arrow/callout helpers while `pt` fonts keep invariant physical proportions across macOS `72` PPI and Windows/Linux `96` PPI), and exact even-integer `[Width_px x Height_px]` PNG output:

| Preset | Printable Frame (`cm`) | Default DPI | Locked PNG Pixels | Target Layouts |
| :--- | :---: | :---: | :---: | :--- |
| `'A4_landscape'` | `27.70 x 19.60` | `300` | `3272 x 2314` | Single-panel figures, single-axis sub-exports (`export_ax_png`), & compact `1x2` plots |
| `'A4_portrait'` | `19.60 x 27.70` | `300` | `2314 x 3272` | Single-column tall waterfalls |
| `'A3_landscape'` | `39.60 x 28.00` | `300` | `4678 x 3308` | All `2x2` (`NW, NE, SW, SE`), `1x3`, `2x4`, wide `1x2` dashboards, & 1- or 2-panel Sankeys |
| `'A3_portrait'` | `28.00 x 39.60` | `300` | `3308 x 4678` | Vertically stacked `2x1` / `3x1` sequencing plots (`Doc1D`)  |
| `'A1_portrait'` | `56.00 x 79.20` | `220` | `4850 x 6860` | 3- and 4-panel vertically stacked Sankey posters (`Plot_ChildFates_SSankey`, `Plot_ChildFiscal_SSankey`) for A1 roll plotter |

---

## Complete 36-File Classification Map (From Wave ISO-0 Audit)

### Sub-Wave ISO-2a: Clean `2x2` (`NW, NE, SW, SE`) & `1x3` Dashboards (`15` files -> `'A3_landscape'`)
1. `pipelines/Run_LeeSeshadri_Counterfactuals.m` (`tiledlayout(2,2)`) -> `'A3_landscape'`, `export_png` @ `300`
2. `plots/Plot_Coalition2024_vs_LTFM_Divergence.m` (`2x2`) -> `'A3_landscape'`, `export_png` @ `300`
3. `plots/Plot_Contingency_And_Assembly_Dashboard.m` (`2x2`) -> `'A3_landscape'`, `export_png` @ `300`
4. `plots/Plot_Doc1F_Sortition_Resilience.m` (`2x2`) -> `'A3_landscape'`, `export_png` @ `300` (replace `print -r220`)
5. `plots/Plot_Doc2T_FourRing_Telescope.m` (`2x2` + header) -> `'A3_landscape'`, `export_png` @ `300`
6. `plots/Plot_Dynamic_Surplus_Portfolio_GE.m` (`1x3`, fixes crushed `1860x660` strip) -> `'A3_landscape'`, `export_png` @ `300`
7. `plots/Plot_FertilityBargaining.m` (`tiledlayout(2,2)`) -> `'A3_landscape'`, `export_png` @ `300`
8. `plots/Plot_Finland_OutOfSample_Validation.m` (`1x3`, fixes crushed `1860x680` strip) -> `'A3_landscape'`, `export_png` @ `300`
9. `plots/Plot_HelmPhysics_TrimTabs_And_CounterSteering.m` (`2x2`; verify `test_helm_trimtabs` Panel C legend interference < 5%) -> `'A3_landscape'`, `export_png` @ `300`
10. `plots/Plot_JobCreation_And_SkillAbsorption.m` (`2x2`) -> `'A3_landscape'`, `export_png` @ `300`
11. `plots/Plot_LocalRates_And_InfraDividend.m` (`2x2`) -> `'A3_landscape'`, `export_png` @ `300`
12. `plots/Plot_Phase2_5Sector_Dashboard.m` (`2x2`) -> `'A3_landscape'`, `export_png` @ `300`
13. `plots/Plot_Referee_Macro_StressTests.m` (`2x2`) -> `'A3_landscape'`, `export_png` @ `300`
14. `plots/Plot_SOE_Shock_Sensitivity_Dashboard.m` (`2x2`) -> `'A3_landscape'`, `export_png` @ `300`
15. `plots/Plot_Structural_Vs_Surrogate_Fidelity.m` (`2x2`) -> `'A3_landscape'`, `export_png` @ `300`
16. `plots/Plot_ThickVsThin_Assembly_Auction.m` (`2x2` w/ split SW) -> `'A3_landscape'`, `export_png` @ `300` (replace `print -r220`)
17. `plots/Plot_TransitionCohort_Welfare_ByAge.m` (`2x2`) -> `'A3_landscape'`, `export_png` @ `300`

### Sub-Wave ISO-2b: FourRing / Defense (Pixel-Helper Safe) & Vertical `Doc1D` / Multi-Export Plotters (`11` files)
- **Preserve `get(fig, 'Position')` pixel-coordinate invariant** (guaranteed automatically by `IGW_UI_Style('figure_iso', ...)` keeping `Units='pixels'`):
  18. `plots/Plot_Defense_DualUse_And_Sequencing.m` (4-panel & 2-panel modes) -> `'A3_landscape'`
  19. `plots/Plot_FourRing_System_And_Fiscal_Bridge.m` (4-panel & 2-panel modes) -> `'A3_landscape'`
  20. `plots/Plot_FourRing_Innovation_And_Nameplate.m` (`1x2` + header) -> `'A3_landscape'`
  21. `plots/Plot_FourRing_Nature_And_Telemetry.m` (`1x2` + header) -> `'A3_landscape'`
  22. `plots/Plot_FourRing_Time_And_Permeability.m` (`1x2` + header) -> `'A3_landscape'`
- **Vertical `2x1` / `3x1` sequencing stacks (`'A3_portrait'`):**
  23. `plots/Plot_Doc1D_LaunchPlans.m` (`fig1` `2x1`, `fig2` `3x1`) -> `'A3_portrait'`, `export_png` @ `300`
  24. `plots/Plot_Doc1D_TeKahuiWakaSequencing.m` (`fig1` `2x1`, `fig2` `2x1`) -> `'A3_portrait'`, `export_png` @ `300`
- **Multi-figure + single-axis sub-export scripts (use `IGW_UI_Style('export_ax_png', ax, path, 300, 'A4_landscape')` instead of raw `exportgraphics(ax, ...)`):**
  25. `plots/Plot_ActuarialContinuationValuation.m`: `fig_2p` -> `'A3_landscape'`; `fig_single` -> `'A4_landscape'`; `fig_dash` (`2 x n_r`) -> `'A3_landscape'`; `fig_bar` (`1x2`) -> `'A4_landscape'`; `ax_b1`/`ax_b2` -> `'export_ax_png'` (`'A4_landscape'`).
  26. `plots/Plot_Fertility_SuperSolvency_2Panel.m`: `fig_fert` (`1x2`) -> `'A3_landscape'`; `ax1`/`ax2` -> `'export_ax_png'` (`'A4_landscape'`).
  27. `plots/Plot_WealthBracket_GiveAndGain.m`: `fig_wb` (`1x2`) -> `'A3_landscape'`; `ax1`/`ax2` -> `'export_ax_png'` (`'A4_landscape'`).
  28. `plots/Plot_LTFM_Coalition_Shock_Mirage.m`: 2-panel/3-panel/group-multiplier figures -> `'A3_landscape'`; 1-panel Accounting Lens Translator (`L1058`) -> `'A4_landscape'`.

### Sub-Wave ISO-2c: Single-Panel (`A4_landscape`), Remaining `1x2`, & A1/A3 Sankeys (`8` files)
29. `pipelines/Run_WealthTax_Exemption_Sensitivity.m` (`1x2`) -> `'A3_landscape'`, `export_png` @ `300`
30. `pipelines/Solve_IGW_Transition_Path.m` (`fig1` 1-panel, `fig2` & `fig3` compact `1x2`) -> `'A4_landscape'`, `export_png` @ `300`
31. `plots/Plot_PreEmployment_OpportunityIndex.m` (compact `1x2`) -> `'A4_landscape'`, `export_png` @ `300`
32. `plots/Plot_Counterfactuals_And_MirrorInvestments.m`: `fig_cf` (`1x2`) -> `'A3_landscape'`; `fig_mir` (wide 2-col legend) -> `'A3_landscape'`
33. `plots/Plot_Doc3_CoalitionSynergies_And_LTFMSinkhole.m`: `fig1` (`1x2`) & `fig2` (`1x2`) -> `'A3_landscape'`; `fig1b` (1-panel) -> `'A4_landscape'`
34. `plots/Plot_Hierarchical_Complementarity_Wedges.m`: `fig_wf` (`1x2`) -> `'A3_landscape'`; `fig_hm` (wide 2-col legend) -> `'A3_landscape'`
35. `plots/Plot_ChildFates_SSankey.m`: per-phase render `figP` + merged export `fig_Merged` routed by `N_phases` (`1` -> `'A3_landscape'`, `2` -> `'A3_landscape'`, `>= 3` -> `'A1_portrait'` @ `220 DPI`)
36. `plots/Plot_ChildFiscal_SSankey.m`: per-phase render `figP` + merged export `fig_Merged` routed by `N_phases` (`1` -> `'A3_landscape'`, `2` -> `'A3_landscape'`, `>= 3` -> `'A1_portrait'` @ `220 DPI`)

---

## Guardrails for the Fresh Chat
1. Follow `multi-wave-refactoring-workflow`: emit all scripts via `cat <<'EOF'`, never `python3 -c '...'`, zero `!` in double-quoted commands, and zero defensive `exist(...)` boilerplate.
2. Check `test_helm_trimtabs.m` after migrating `Plot_HelmPhysics_TrimTabs_And_CounterSteering.m` (since changing canvas aspect from `1.70:1` to `1.414:1` shifts normalized legend/curve overlap metrics).
3. When adding `test_iso_paper_graphics` to `tests/run_all_tests.m` (`73 -> 74` tests), inspect `tests/test_cr4_monograph_parity.m` and `tests/test_ns5_monograph_parity.m` (plus any doc manifest token) if they assert exact or minimum test counts.
