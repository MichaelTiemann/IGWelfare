# Handoff — Wave 1: Synthetic `NZ_Ardern2017` Demographic & Macro Profile

## Objective
Create a canonical synthetic empirical profile `NZ_Ardern2017` (representing the 2017–2023 Sixth Labour Government initial conditions) alongside `NZ_GUiNZ2009` (used for the 2008–2017 Key+English era), adhering strictly to IGWelfare YAML ownership and repository bootstrap contracts.

## Scope & Deliverables
1. **Profile YAML (`profiles/NZ_Ardern2017.yaml`):**
   - Inherit structural invariants from `NZ_GUiNZ2009` where unchanged.
   - Override initial-condition demographics and macro anchors for 2017–2018:
     - **Demographics:** 2018 NZ Census population age pyramid, TFR (~1.71 vs ~2.12 in 2009), ethnic composition, household size, and regional distribution (`R1_Rural`..`R4_Primate`, reflecting Auckland/metro growth).
     - **Macro & Fiscal:** Initial Net Core Crown Debt/GDP (~21% in 2017/18 vs ~14% in 2009/10), baseline real interest rate / sovereign spread, effective `tau_l`, `tau_k`, and 15% GST baseline.
     - **Housing & Labour:** 2017/18 house-price-to-income multiples (`Q_k_vec`, markedly higher in R3/R4 than 2009), baseline unemployment (~4.5%), and baseline median wages.
   - Attach a documented `source_anchor` (Stats NZ 2018 Census, Treasury PREFU 2017 / HYEFU 2017, RBNZ) to every overridden numeric field.
2. **Profile Registration & Output Dir Routing:**
   - Register `NZ_Ardern2017` in `Load_Empirical_Profile.m` and `Resolve_IGW_OutputDir.m` without adding defensive `exist(...)` boilerplate.
3. **Verification Test:**
   - Add a unit test verifying `Ensure_Workbench_Initialized` loads `NZ_Ardern2017`, passes all schema/positivity checks, solves `SS0` cleanly, and preserves `u = 0` baseline identity (`< 1e-14`) without touching `tests/output/` golden masters.

## Probes Required at Start of Wave 1 Chat
- Upload/paste `profiles/NZ_GUiNZ2009.yaml`
- Upload/paste `Load_Empirical_Profile.m` and `Resolve_IGW_OutputDir.m

## Probe file and test file already created as scripts/create_profile_nz_ardern2017.py and tests/test_profile_nz_ardern2017.m

octave --no-gui --eval "addpath('tests'); test_profile_nz_ardern2017();"
