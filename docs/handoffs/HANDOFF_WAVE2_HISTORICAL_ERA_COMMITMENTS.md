# Handoff — Wave 2: Key+English (`K01–K10`) & Ardern (`A01–A06`) Policy Commitments

## Objective
Extend `commitment_catalog.csv` and `commitment_channel_impacts.csv` with the top legible socio-economic policy commitments of the Key+English (2008–2017) and Ardern (2017–2023) governments, reusing existing `C01–C51` `+1` dials wherever 2023–26 coalition policies were direct reversals of Ardern-era policies.

## Scope & Deliverables
1. **ID & Schema Compatibility Check:**
   - Inspect the catalog loader (`Load_Commitment_Catalog.m` / `Apply_Commitment_Dials.m`) to confirm whether new rows should use `K01–K10` / `A01–A06` or numeric `C81–C96` IDs, and verify valid `PassThrough_Regime`, `Mirror_Regime`, and `Gate_Rule` tokens.
2. **Catalog & Channel Calibration (`commitment_catalog.csv`, `commitment_channel_impacts.csv`):**
   - Add **10 Key+English commitments** (`K01_tax_switch_2010` through `K10_gfc_fiscal_consolidation_rons`), explicitly tagging the 2017-scrapped reforms (`K03` BPS/Social Investment, `K06` welfare work-testing, `K07` 90-day trials, `K08` National Standards & Charter Schools).
   - Add **6 Ardern-unique commitments** (`A01_families_package_best_start` through `A06_covid_wage_subsidy_impulse`).
   - Route strictly through the existing 40 `Target_Channel`s with documented `Source_Note` anchors (Treasury Budget/PREFU costings, IRD, MSD, BODE3, Stats NZ) and zero new shadow elasticities or hardcoded `.m` literals.
3. **Era Preset Spec (Declarative YAML/CSV):**
   - Define declarative preset dial vectors for `KeyEnglish_2008_2017`, `Ardern_2017_2023`, `Ardern_Keep2017Reforms_Counterfactual`, and `Luxon_2023_2026` ready for Wave 3's selector UI.
4. **Automated Tests:**
   - Schema integrity, finite bounds, `u = 0` `< 1e-14` identity, and automated literal audit on any modified `.m` files (never touching `tests/output/` golden masters).

## Probes Required at Start of Wave 2 Chat
- Upload/paste `commitment_catalog.csv` and `commitment_channel_impacts.csv`
- Upload/paste the catalog loader/mapper `.m` file(s)
- Optional: paste the specific 2017-scrapped policy list from the Substack article