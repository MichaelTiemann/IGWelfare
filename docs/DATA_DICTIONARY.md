# IGWelfare Canonical Data Dictionary

> **Auto-Generated Artifact (Zero-Drift Contract):** Generated deterministically from `schemas/data_dictionary.yaml` via `python3 scripts/generate_data_dictionary_md.py` and verified by `python3 scripts/validate_data_dictionary.py`. Edit `schemas/data_dictionary.yaml` rather than patching this file by hand.

**Schema Version:** `1.0.0`

## Contents

1. [Profiles Registry & Inheritance Hierarchy](#1-profiles-registry--inheritance-hierarchy)
2. [Monetary Scaling & Spatial Topology Contracts](#2-monetary-scaling--spatial-topology-contracts)
3. [Sovereign Capability & OECD Frascati Registry (Seam 5a)](#3-sovereign-capability--oecd-frascati-registry-seam-5a)
4. [Layer 1: Profile YAML Schema](#4-layer-1-profile-yaml-schema)
5. [Layer 2: Exported Ledger CSV Registry](#5-layer-2-exported-ledger-csv-registry)
6. [Layer 3: Explorer JSON Payload Contract](#6-layer-3-explorer-json-payload-contract)

## 1. Profiles Registry & Inheritance Hierarchy

### Canonical Active Profiles

| `Profile_ID` | `Legacy_Alias` | `Inherits_From` | Country | Currency | Primate Region | Wellbeing Spec |
| :--- | :--- | :--- | :--- | :---: | :--- | :--- |
| `NZ_Dunedin1972` | `Dunedin_22` | — | New Zealand (`NZ`) | `NZD` (`$`) | `Auckland` | `wellbeing/nz_wellbeing_projection.yaml` |
| `NZ_GUiNZ2009` | `MetroSqueeze_GUiNZ` | `NZ_Dunedin1972` | New Zealand (`NZ`) | `NZD` (`$`) | `Auckland` | `wellbeing/nz_wellbeing_projection.yaml` |
| `FI_FBC1987` | `Finland_2025` | `FI_Peruskoulu1967` | Finland (`FI`) | `EUR` (`€`) | `Helsinki` | `wellbeing/fi_wellbeing_projection.yaml` |
| `SE_SCB1987` | `Sweden_2025` | `SE_Grundskola1962` | Sweden (`SE`) | `SEK` (`kr`) | `Stockholm` | `wellbeing/se_wellbeing_projection.yaml` |

### Historical Parent & Template Profiles

| `Profile_ID` | Role | `Legacy_Alias` | Country | Currency | Primate Region | Policy Bundle Catalog |
| :--- | :--- | :--- | :--- | :---: | :--- | :--- |
| `FI_Peruskoulu1967` | Historical Parent | `Finland_67` | Finland (`FI`) | `EUR` | `Helsinki` | `v1_core18` |
| `SE_Grundskola1962` | Historical Parent | `Sweden_62` | Sweden (`SE`) | `SEK` | `Stockholm` | `v2_c01_c78` |
| `TEMPLATE_Profile` | Scaffolding Template | `Dunedin_22` | New Zealand (`NZ`) | `NZD` | `Auckland` | `v2_c01_c78` |

**Inheritance Resolution Rules:**
* **Parent Pointer:** `Inherits_From` in `profile.yaml`.
* **Section Merge:** Recursive mapping merge: child profile.yaml top-level scalars, section keys, and nested subsection keys override parent profile.yaml across multi-hop Inherits_From chains; unspecified fields inherit verbatim from ancestor profiles.
* **Companion YAML Fallback:** If policies/*, schedules/*, sectors/*, or wellbeing/* YAML is absent in profiles/<Child_ID>/, loader resolves the file from profiles/<Inherits_From>/.
* **Allowed Currency Enums:** `NZD`, `EUR`, `SEK`, `AUD`, `GBP`, `CAD`, `USD`, `DKK`, `NOK`

## 2. Monetary Scaling & Spatial Topology Contracts

### Monetary Base Anchors (`profile.yaml -> Monetary`)

| Field | Type | Unit Basis | Description |
| :--- | :---: | :--- | :--- |
| `Currency_ISO` | `str` | `ISO-4217` | Three-letter sovereign currency code |
| `Currency_Symbol` | `str` | `glyph` | Display currency prefix/suffix |
| `Currency_Unit_Billions` | `str` | `BNZD\|BEUR\|BSEK` | Billions label in native currency |
| `Base_Year` | `int` | `calendar_year` | Real price-level anchor year |
| `Currency_Base_Scale` | `float` | `currency_per_model_unit` | Model numeraire to annual native currency conversion |
| `CE_Monetary_Scale_Nat` | `float` | `BCurr_per_1pct_CE` | National 1% consumption-equivalent welfare flow scale in BCurr/yr |
| `GDP_Base_Billions` | `float` | `BCurr_yr` | Baseline SS0 annual nominal/real anchor GDP in billions of native currency |

### Ledger Unit Suffix Tokens

| Token | Meaning |
| :--- | :--- |
| `BCurr` | Billions of native profile currency (BNZD, BEUR, BSEK) |
| `MCurr` | Millions of native profile currency (MNZD, MEUR, MSEK) |
| `kCurr` | Thousands of native profile currency (kNZD, kEUR, kSEK) |
| `Curr` | Whole units of native profile currency per household or earner |
| `PctGDP` | Percentage of contemporary or anchor annual GDP (0-100 scale) |
| `CE_Pct` | Consumption-equivalent welfare delta (% of baseline lifetime consumption) |
| `pp` | Percentage-point difference (arithmetic delta on 0-100 scale) |

### Spatial Topology (`5reg <-> 4reg` Linear Projection)

* **5-Region Basis (`regions_5reg.csv`):** `Rural_North`, `Rural_South`, `Small`, `Large`, `<Primate_Region_ID>`
* **4-Region Folded Basis (`regions.csv`):** `Rural`, `Small`, `Large`, `<Primate_Region_ID>`
* **Rollup Scopes:** `Rural`, `Urban`, `National`
* **5-to-4 Fold Rule:** Rural (4-reg index 1) aggregates Rural_North (5-reg index 1) and Rural_South (5-reg index 2) via linear spatial projection weights (Rural_North_Pop_Split, Rural_North_Firm_Split, Rural_South_Rel_Weight_7).
* **Urban Rollup Rule:** Urban aggregates Small, Large, and <Primate_Region_ID> using regional population shares.

## 3. Sovereign Capability & OECD Frascati Registry (Seam 5a)

Audit and declarative schema contract for broadening the defense/dual-use seam (Innovation_Ledger_Baseline + Seam 5a) into a unified 3-stage Sovereign Capability & Translation Chain anchored to harmonized OECD Frascati Manual observables.

**Architectural Guardrails:**
* **5D Bellman Core State Mutation Allowed:** `False`
* **Preserve `19/19` 0-ULP Cross-Country Deep-Parameter Lock:** `True`
* **Default Evaluation Mode:** `read_only_downstream_tomography` (`Enable_Sovereign_Capability_Feedback = False`)
* **Structural Promotion Gate:** `Four_Gate_Admission (Standard, Twin_Observability, Conservation_Law, Exact_Collapse_Gate)`

### Existing `Innovation_Ledger_Baseline` & Seam 5a Anchors

| Source YAML & Block | Field | Frascati / Seam Code | Unit | Calibrated / Twin Status | Primary `.m` Consumers |
| :--- | :--- | :--- | :---: | :--- | :--- |
| `profile.yaml` (`Innovation_Ledger_Baseline`) | `GERD_Base_PctGDP` | `GERD` | `PctGDP` | Present in NZ_Dunedin1972 (inherited by NZ_GUiNZ2009), overridden in FI_FBC1987 and SE_SCB1987 | `src/ledgers/Compute_Defense_DualUse_And_Sequencing_Ledger.m`, `src/ledgers/Compute_ThreeTwin_Comparative_Ledger.m`, `src/models/Project_FourRing_Tomography.m` |
| `profile.yaml` (`Innovation_Ledger_Baseline`) | `Public_Telemetry_Share` | `GOVERD_Telemetry_Subshare` | `share_0_1` | Present in all 4 canonical profiles (direct or inherited) | `src/models/Project_FourRing_Tomography.m` |
| `profile.yaml` (`Innovation_Ledger_Baseline`) | `Idea_Flow_Base_4x1` | `Spatial_Knowledge_Index_4Reg` | `index_4x1` | Present in all 4 canonical profiles | `src/models/Project_FourRing_Tomography.m` |
| `profile.yaml` (`Innovation_Ledger_Baseline`) | `Telemetry_Obs_Noise_Base` | `Sensor_Noise_Prior` | `rel_sd` | Defined in root parents (NZ_Dunedin1972, FI_Peruskoulu1967, SE_Grundskola1962) | `src/models/Project_FourRing_Tomography.m` |
| `sectors/exergy_and_ndc.yaml` (`External_SOE_And_Defence`) | `Defence_Import_Share` | `Seam_5a_Offshore_Import_Leak` | `share_0_1` | NZ: `0.62`, FI: `0.58`, SE: `0.38` | `src/ledgers/Compute_Defense_DualUse_And_Sequencing_Ledger.m`, `src/models/Compute_5Sector_Exergy_Equilibrium.m`, `src/models/Project_FourRing_Tomography.m` |
| `sectors/resilience_and_shocks.yaml` (`Coupled_Hysteresis_Overlay`) | `DualUse_Procurement_Survival_Weight` | `Seam_5a_Regional_Hysteresis_Floor` | `elasticity_weight` | NZ: `0.11`, FI: `0.1`, SE: `0.115` | `src/data/Load_Resilience_And_Shock_Spec.m`, `src/ledgers/Build_Hysteresis_Stabilization_Floor.m` |
| `sectors/resilience_and_shocks.yaml` (`Coupled_Hysteresis_Overlay`) | `Ring4_CleanExergy_Survival_Weight` | `Seam_5a_Ring4_CleanExergy_Floor` | `elasticity_weight` | Stage3_TRL8_9_Sovereign_Scaling (clean-exergy engineering survival coupling) | `src/data/Load_Resilience_And_Shock_Spec.m`, `src/ledgers/Build_Hysteresis_Stabilization_Floor.m` |

### Three-Stage OECD Frascati Series Pipeline (Declarative Extension Slots)

| Pipeline Stage | TRL Band | Functional Role | Current Twin Status | Declarative Optional YAML Fields |
| :--- | :---: | :--- | :--- | :--- |
| `Stage1_TRL1_4_Discovery` | `TRL 1-4` | University & blue-sky basic/discovery research bench | missing_optional_extension | `HERD_Base_PctGDP`, `Tertiary_Research_Intensity` |
| `Stage2_TRL5_8_Translation` | `TRL 5-8` | Dedicated mission-funded translation labs & applied RTOs bridging Valley of Death | missing_optional_extension (partially proxied by Public_Telemetry_Share & C21/C22/C31 bench switch) | `GOVERD_Base_PctGDP`, `RTO_Translation_Share` |
| `Stage3_TRL8_9_Sovereign_Scaling` | `TRL 8-9` | Demanding domestic sovereign anchor procurement + domestic BERD scaling capital | partially_present_as_defense_dual_use_seam (binary bench phi 0.379 P5_DualUse_NoBench vs 1.000 P6_Coupled_DualUse_3Pct) | `BERD_Base_PctGDP`, `Sovereign_Anchor_Procurement_Share` |

## 4. Layer 1: Profile YAML Schema

Profile directory root: `profiles/<Profile_ID>/`.

### `profile.yaml` Sections

* **Required Top-Level Scalars:** `Profile_ID`, `Legacy_Alias`, `Cohort_Label`, `Country_Name`, `External_Dest_Label`, `Primate_Region_ID`, `Representative_Urban_ID`
* **Optional Top-Level Scalars:** `Inherits_From`

| Section | Presence | Req / Opt Fields | Unit & Scaling Basis | Field Inventory |
| :--- | :--- | :---: | :--- | :--- |
| `Monetary` | `required_resolved` | `7` / `0` | Native currency & base-year GDP anchors | `Currency_ISO`, `Currency_Symbol`, `Currency_Unit_Billions`, `Base_Year`, `Currency_Base_Scale`, `CE_Monetary_Scale_Nat`, `GDP_Base_Billions` |
| `Institutions` | `required_resolved` | `19` / `0` | Statutory tax/transfer rates (0-1), pension ages (years), external wage/housing ratios | `tau_l`, `tau_c`, `tau_k`, `tau_a`, `tau_b`, `p_super`, `p_super_whanau_ref`, `s_sub`, `Super_Age_Base`, `Super_Age_SS1`, `Super_Age_SS2`, `Dep_Ratio_Anchor`, `Estate_Exemption`, `Target_NetMig_Rate`, `w_External`, `Q_External`, `Pension_Label`, `Tax_Labor_Label`, `Reform_Brand_Label` |
| `Fiscal_Baseline` | `required_resolved` | `6` / `0` | PctGDP & dimensionless debt curvature | `Debt0_PctGDP`, `Debt60_Delta_PctGDP`, `Debt_Curvature`, `Fiscal_Baseline_Label`, `Actuarial_Framework_Label`, `Joiner_Passport_Label` |
| `Infrastructure_Baseline` | `required_resolved` | `12` / `0` | PctGDP, shares (0-1), and public capital elasticity | `Public_Capital_Stock_PctGDP`, `Deferred_Maint_Share`, `Hist_Infra_Spend_PctGDP`, `Sustainable_Envelope_Max_PctGDP`, `Unconstrained_WishList_PctGDP`, `Delivery_Efficiency_Base`, `Delivery_Efficiency_Reform`, `eta_G_pub_capital`, `Renewal_Backlog_Pct`, `Asset_Book_PctGDP`, `Grid_Governance_Model`, `Backlog_Source_Label` |
| `Headline_Targets` | `required_resolved` | `11` / `0` | 4-region vectors (CE_Pct, TFR) & 6x1 Super-age vectors | `SS1_PE_Reg`, `SS1_Target_Reg`, `SS2_PE_Reg`, `SS2_Target_Reg`, `TFR_SS0_Reg`, `TFR_SS1_Reg`, `TFR_SS2_Reg`, `DiffFert_SS0_Reg`, `DiffFert_SS1_Reg`, `DepRatio_6x1`, `ReqTax_6x1` |
| `Regime_Schedules` | `required_resolved` | `3` / `3` | Regime schedule vectors [SS0, SS1, SS2] | `G_ece1_sched`, `G_ece2_sched`, `YouthGrant_sched` *(opt: `tau_b_sched`, `tau_a_firm_sched`, `tau_k_firm_sched`)* |
| `Actuarial` | `required_resolved` | `7` / `0` | Multipliers, years, and real discount rates | `Sav_Multiplier`, `GDP_Wave_Multiplier`, `H_Window_Yrs`, `Attribution_Haircut`, `Real_Cost_Growth`, `Discount_Central`, `Discount_Sensitivity` |
| `Sankey_Priors` | `required_canonical_resolved` | `33` / `0` | Cohort counts (thousands/millions), transition row probabilities (sum=1), career shares | `Country_Short`, `Kin_Network_Label`, `Mentoring_Short_Label`, `Crisis_Psych_Label`, `Exit1_Short_Label`, `Exit4_Short_Label`, `Cohort_Births_Thousands`, `Adult_Stock_Millions`, `Log_H_Intercept`, `Log_H_Corner_Rent_Slope`, `Base_S1_Cushion`, `Base_S2_ECE_Lift`, `Lift_S1_Rates`, `Lift_S2_Rate`, `Psy_Share_SS0_SS1`, `P_Unemp_SS0_Row1`, `P_Unemp_SS0_Row2`, `P_Unemp_SS0_Row3`, `P_Stabl_SS0_Row1`, `P_Stabl_SS0_Row2`, `P_Stabl_SS0_Row3`, `P_Unemp_Ref_Row1`, `P_Unemp_Ref_Row2`, `P_Unemp_Ref_Row3`, `P_Stabl_Ref_Row1`, `P_Stabl_Ref_Row2`, `P_Stabl_Ref_Row3`, `Thriving_Career_SS0`, `Thriving_Career_SS1`, `Thriving_Career_SS2`, `Core_Career_SS0`, `Core_Career_SS1`, `Core_Career_SS2` |
| `Files` | `required_resolved` | `8` / `0` | Relative CSV filenames under profiles/<ID>/ (4-reg and 5-reg) | `Regions_CSV`, `Demography_CSV`, `Migration_CSV`, `Moments_CSV`, `Trans_Sorting_CSV`, `Regions_5Reg_CSV`, `Migration_5Reg_CSV`, `Trans_Sorting_5Reg_CSV` |
| `Time_Ledger_Baseline` | `required_resolved` | `15` / `0` | Hours/week (168-hr ICATUS/HETUS closure) & elasticities | `Source_Survey_Label`, `Sleep_Personal_Maint_HrWk`, `Paid_Work_Ref_HrWk`, `Commute_Subsistence_Drag_HrWk`, `Tau_Others_Base_HrWk`, `Tau_Self_Base_HrWk`, `Tau_Civic_Base_HrWk`, `Tau_Nature_Base_HrWk`, `Burnout_Floor_Self_HrWk`, `Care_Squeeze_Threshold_HrWk`, `Joint_Prod_Elast_7x1`, `Active_Commute_Share_Base_4x1`, `Active_Commute_Health_Yield`, `Congestion_Time_Relief_Elast`, `School_Run_Chauffeur_Relief_HrWk` |
| `Nature_Ledger_Baseline` | `required_resolved` | `9` / `0` | SEEA-EA [0,1] condition indices (4x1 regional) & Topkis elasticities | `Source_Ecology_Label`, `E_Biodiv_Base_4x1`, `E_Water_Base_4x1`, `E_Canopy_Base_4x1`, `E_Soil_Base_4x1`, `Swimmable_Water_Floor`, `Canopy_Heat_Shield_Floor`, `Percolation_Topkis_Elast`, `Hydro_Soil_Topkis_Elast` |
| `Innovation_Ledger_Baseline` | `required_resolved` | `8` / `8` | OECD Frascati PctGDP, shares (0-1), 4x1 idea flow index, elasticities | `Source_Innovation_Label`, `GERD_Base_PctGDP`, `Public_Telemetry_Share`, `Idea_Flow_Base_4x1`, `Anti_Tunneling_Bandwidth_Elast`, `Nature_Walk_Insight_Elast`, `Biomimetic_Library_Elast`, `Telemetry_Obs_Noise_Base` *(opt: `HERD_Base_PctGDP`, `Tertiary_Research_Intensity`, `GOVERD_Base_PctGDP`, `RTO_Translation_Share`, `BERD_Base_PctGDP`, `Sovereign_Anchor_Procurement_Share`, `Frascati_Source_Anchor`, `Enable_Sovereign_Capability_Feedback`)* |
| `Energy_Grid_Overlay` | `required_resolved` | `12` / `0` | 2-node HVDC grid shares, split weights (0-1), and data-center schedules | `Grid_Node_Labels`, `Primary_Hydro_Export_Direction`, `Rural_North_Pop_Split`, `Rural_North_Firm_Split`, `Large_North_Energy_Share`, `HVDC_Cap_S2N_Share`, `HVDC_Cap_N2S_Share`, `HVDC_Loss_Quad`, `DC_Load_Sched_N`, `DC_Load_Sched_S`, `phi_DC_N`, `phi_DC_S` |
| `Local_Government_Overlay` | `required_resolved` | `11` / `0` | PctGDP, shares (0-1), cost multipliers, and 5x1 regional rate vectors | `Local_Tax_Label`, `Local_Mandate_Label`, `Local_Rev_PctGDP_SS0`, `Local_PropTax_Share_Of_tau_a_SS0`, `UAGC_Fixed_Share_SS0`, `Local_HumanCap_Mandate_Share`, `Reactive_BreakFix_Cost_Mult`, `Backlog_SteadyState_Target_Pct`, `Crown_Local_RevShare_Sched`, `Regional_Rates_Intensity_5x1`, `Commercial_Rates_Share_5x1` |
| `PAYE_Schedule_Overlay` | `required_resolved` | `10` / `0` | Native currency income thresholds & statutory marginal rates (0-1) | `Schedule_Label`, `Authority_Label`, `Taxable_Labor_Share_GDP`, `Bracket_Thresholds_Curr`, `Bracket_Marginal_Rates`, `Pre2024_Thresholds_Curr`, `Middle_Target_Max_Bracket_Idx`, `Earner_Levy_Rate`, `Earner_Levy_Cap_Curr`, `Benchmark_Incomes_Curr` |
| `Educator_Workforce_Overlay` | `required_resolved` | `3` / `0` | OECD Education at a Glance cross-country observables (ratios, PTRs, shares 0-1) & frozen structural elasticities | `Source_Anchor`, `Observables`, `Structural_Lock` |
| `Gender_PType` | `required_resolved` | `20` / `0` | Pattern C gendered PType controls, 16-bin 5-yr survival & age-earnings profiles, ICATUS/HETUS 168-hr care weights, retirement-entry KiwiSaver/DC asset gap bounds & Wave G5 Phase-4 survivor anchors | `Source_Anchor`, `Enable_Gender_PType`, `Gender_Pop_Share_F`, `Gender_Pop_Share_M`, `GE_Predictor_Tol`, `sj_F`, `sj_M`, `eta_age_F`, `eta_age_M`, `omega_ic_mult_F`, `omega_ic_mult_M`, `Weekly_Hours_Endowment`, `Parenting_Care_Max_HrWk`, `DC_Contribution_Rate`, `Retirement_Asset_Gap_Target_Pct`, `Retirement_Asset_Gap_Bounds_2x1`, `Enable_Phase4_Couples_Widowhood`, `Super_Single_To_Couple_Ratio`, `Share_Coupled_At_Jr_F`, `Share_Coupled_At_Jr_M` |
| `Historical_T2009` | `required_resolved` | `43` / `0` | Historical T0 & T2009 epoch anchors (PctGDP, TFR, rates, 4-reg vectors, Sankey rows) | `Anchor_Year`, `T0_Reference_Year`, `Cohort_Birth_Year`, `Cohort_Age_In_2009`, `Cohort_Age_In_2026`, `Source_Anchor`, `T2009_Label`, `T2009_Button_Label`, `NetDebt_T0_PctGDP`, `NetDebt_PctGDP`, `TFR_T0_Nat`, `TFR_T2009_Nat`, `TFR_SS0_Observed_Nat`, `Cohort_Births_Thousands_T2009`, `Q_T2009_Vec`, `w_T2009_Vec`, `Reg_Pop_Share_T2009_4`, `Reg_Struggle_Pct_T0_4`, `Reg_Struggle_Pct_T2009_4`, `tau_l_T2009`, `tau_c_T2009`, `tau_k_T2009`, `tau_a_T2009`, `tau_b_T2009`, `tau_b_Statutory_SS0`, `G_ece_T2009`, `K_whanau_T2009_Mult`, `Base_S1_Cushion_T2009`, `Base_S2_ECE_Lift_T2009`, `Hardship_Scale_T2009`, `Psy_Share_T2009`, `Local_OwnRev_T2009_Mult`, `Renewal_Backlog_Pct_T2009`, `Slack_5_T2009`, `Emig_T2009_3`, `P_Unemp_T2009_Row1`, `P_Unemp_T2009_Row2`, `P_Unemp_T2009_Row3`, `P_Stabl_T2009_Row1`, `P_Stabl_T2009_Row2`, `P_Stabl_T2009_Row3`, `Core_Career_T2009`, `Thriving_Career_T2009` |

### Companion Profile YAMLs (`policies/`, `schedules/`, `sectors/`, `wellbeing/`)

| Relative YAML File | Presence Contract | Top-Level Sections / Keys | Total Required Fields |
| :--- | :--- | :--- | :---: |
| `policies/contingent_armada.yaml` | `required_resolved` | `Policy_ID`, `Default_Rollout_Mode`, `SS2_Track_CSV`, `Announcement_Mode`, `Default_SS2_Fallback_Year`, `Gates` | `6` |
| `policies/fixed_calendar_2050.yaml` | `required_resolved` | `Policy_ID`, `Default_Rollout_Mode`, `SS2_Track_CSV`, `Announcement_Mode`, `Default_SS2_Fallback_Year`, `Gates` | `6` |
| `policies/policy_bundles.yaml` | `required_resolved` | `Metadata`, `baseline_2023` + `22` core policy bundles | `28` |
| `schedules/rollout_frictions.yaml` | `required_resolved` | `tau_friction_0`, `tau_friction_floor`, `gamma_learning`, `phi_adj_bottleneck`, `delta_adopt_ece`, `lambda_adopt_ece`, `T_ramp_LVT_yrs`, `T_ramp_CGT_Est_yrs`, `T_ramp_CorpCut_yrs`, `TeKahuiWaka`, `SingleShot`, `Frictionless_Textbook` | `18` |
| `sectors/exergy_and_ndc.yaml` | `required_resolved` | `Metadata`, `Exergy_And_Grid`, `Paris_NDC_And_Trade`, `External_SOE_And_Defence`, `Public_Asset_Stewardship`, `Tier2_Corporate_And_SFC` | `96` |
| `sectors/resilience_and_shocks.yaml` | `required_canonical_resolved` | `Metadata`, `Slack_Gates_And_Basins`, `Shock_Primitives_7`, `Spatial_Shock_Incidence`, `Cascade_Coupling_Matrix`, `SDG_NDC_And_Treaty_Anchors`, `Statutory_Rates_Cap_Overlay`, `Insurance_Retreat_Overlay`, `Coupled_Hysteresis_Overlay` | `134` |
| `sectors/historical_shock_events.yaml` | `required_canonical_resolved` | `Schema_Version`, `Profile_ID`, `Baseline_Anchor_Year`, `Region_Labels_5`, `Slack_Labels_5`, `Hazard_Labels_7`, `Events` | `7` |
| `sectors/out_of_sample_validation.yaml` | `optional_twin_extension` | `Metadata`, `Compact_Bellman_Solver`, `Structural_IGE_Projection`, `Education_And_Register_Benchmarks` | `93` |
| `wellbeing/<cc>_wellbeing_projection.yaml` | `required_canonical_resolved` | `Schema_Version`, `Framework`, `Source_Channels_28`, `Indicators`, `Spatial_Regions_5`, `Channel_Spatial_28`, `Policy_Bridge_Config`, `Policy_Shorthand_Aliases`, `Comparison_Benchmark_Suite` | `9` |

## 5. Layer 2: Exported Ledger CSV Registry

Exported ledger directory root: `output/<Profile_ID>/`.

### Epistemic Tier Definitions

| Tier | Accounting & Structural Scope |
| :---: | :--- |
| `E1` | Structural OLG/VFI Bellman Core, Spatial GE & Out-of-Sample Register Validation |
| `E2` | Sectoral Exergy/SFC Macro-Fiscal Equilibrium, Surrogate Policy & Transition Ledgers |
| `E3` | Resilience Slack Cascades, Spatial Hysteresis & Four-Ring Downstream Tomography |
| `E4` | Fiduciary Mandate Scorecard, Polycentric Assembly Clearinghouse & Sortition Charter |

### Filename & Column Expansion Macros

| Macro Token | Allowed Expansions / Meaning |
| :--- | :--- |
| `{Anchor}` | Profile_ID or Legacy_Alias or calibration anchor suffix (e.g. NZ_Dunedin1972, Dunedin_22, FI_FBC1987, Finland_2025, SE_SCB1987, Sweden_2025) |
| `{RegionScope}` | National \| Rural \| Urban \| Small \| Large \| Auckland \| Helsinki \| Stockholm |
| `{SubnatRegion}` | Rural \| Urban \| Small \| Large \| Auckland \| Helsinki \| Stockholm |
| `{Primate}` | Auckland \| Helsinki \| Stockholm |
| `{CC}` | NZ \| FI \| SE |
| `{BundleSet}` | Named policy commitment set (e.g. Coalition2026, Set14_Pos14) |
| `{BCurr}` | `BCurr`, `BNZD`, `BEUR`, `BSEK` |
| `{MCurr}` | `MCurr`, `MNZD`, `MEUR`, `MSEK` |
| `{kCurr}` | `kCurr`, `kNZD`, `kEUR`, `kSEK` |
| `{Primate}` | `Auckland`, `Helsinki`, `Stockholm` |
| `{KinTime}` | `WhanauTime`, `KinTime` |
| `{AgencyHasData}` | `StatsNZ_HasData`, `Official_HasData` |

### Canonical Tables Registry (`118` Registered Schemas)

| Registry ID | Filename Pattern | Tier | Producer `.m` Module | Primary Key(s) |Cols| Explorer Consumers |
| :--- | :--- | :---: | :--- | :--- | :---: | :--- |
| `Table1_4Region_Daruich_LeeSeshadri_Decomposition` | `Table1_4Region_Daruich_LeeSeshadri_Decomposition.csv` | `E1` | `src/utils/Resolve_Profile_Headline_Targets.m` | `Row` | `5` | `sankey`, `clearinghouse` |
| `Table2_4Region_LabroussePerdereau_SpatialQuintiles` | `Table2_4Region_LabroussePerdereau_SpatialQuintiles.csv` | `E1` | `auto_scan` | `Row` | `5` | — |
| `Table3_4Region_Kiyotaki_TenureGenerationalCleavage` | `Table3_4Region_Kiyotaki_TenureGenerationalCleavage.csv` | `E1` | `auto_scan` | `Row` | `5` | — |
| `Table3B_4Region_Abroad_SteadyState_Summary` | `Table3B_4Region_Abroad_SteadyState_Summary.csv` | `E1` | `auto_scan` | `Row` | `8` | `sankey` |
| `Table4_4Region_LeeSeshadri_IGE` | `Table4_4Region_LeeSeshadri_IGE.csv` | `E1` | `plots/fiscal_and_distributional/Plot_LeeSeshadri_Counterfactuals.m` | `Row` | `9` | — |
| `Table5_4Region_LeeSeshadri_Output_Welfare` | `Table5_4Region_LeeSeshadri_Output_Welfare.csv` | `E1` | `plots/fiscal_and_distributional/Plot_LeeSeshadri_Counterfactuals.m` | `Row` | `13` | — |
| `Table6_4Region_LeeSeshadri_Table12_VarianceExplained` | `Table6_4Region_LeeSeshadri_Table12_VarianceExplained.csv` | `E1` | `plots/fiscal_and_distributional/Plot_LeeSeshadri_Counterfactuals.m` | `Row` | `13` | — |
| `Table7_4Region_Fertility_Bargaining_TFR` | `Table7_4Region_Fertility_Bargaining_TFR.csv` | `E1` | `plots/fiscal_and_distributional/Plot_FertilityBargaining.m` | `Row` | `9` | `sankey`, `mirage` |
| `Table8_4Region_Fertility_Struggling_NZSuperTax` | `Table8_4Region_Fertility_Struggling_NZSuperTax.csv` | `E1` | `plots/fiscal_and_distributional/Plot_FertilityBargaining.m` | `Row` | `7` | `sankey`, `mirage` |
| `Table8B_SuperAge_UCurve_60to75` | `Table8B_SuperAge_UCurve_60to75.csv` | `E1` | `plots/fiscal_and_distributional/Plot_FertilityBargaining.m` | `NZ_Super_Age` | `7` | `mirage` |
| `Table9_4Region_Dynamic_Population_Shares` | `Table9_4Region_Dynamic_Population_Shares.csv` | `E1` | `auto_scan` | `Year` | `9` | — |
| `Table10_4Region_Abroad_BrainDrain_Cohesion` | `Table10_4Region_Abroad_BrainDrain_Cohesion.csv` | `E1` | `auto_scan` | `Year` | `7` | `mirage` |
| `Table11_4Region_PreEmployment_OpportunityIndex` | `Table11_4Region_PreEmployment_OpportunityIndex.csv` | `E1` | `plots/hero_and_sankey/Plot_PreEmployment_OpportunityIndex.m` | `Region` | `11` | `sankey` |
| `Table14_FiscalLedger_6Gate_Decomp_National` | `Table14_FiscalLedger_6Gate_Decomp_National.csv` | `E1` | `plots/hero_and_sankey/Plot_ChildFiscal_SSankey.m` | `Gate`, `Node_Name` | `26` (`17`) | `sankey` |
| `Table14_FiscalLedger_6Gate_Decomp_Regional` | `Table14_FiscalLedger_6Gate_Decomp_{SubnatRegion}.csv` | `E1` | `plots/hero_and_sankey/Plot_ChildFiscal_SSankey.m` | `Gate`, `Node_Name` | `26` | `sankey` |
| `Table14_4Phase_FiscalLedger_6Gate_Decomp` | `Table14_4Phase_FiscalLedger_6Gate_Decomp_{RegionScope}.csv` | `E1` | `plots/hero_and_sankey/Plot_ChildFiscal_SSankey.m` | `Gate`, `Node_Name` | `34` | `sankey` |
| `Table14_5Phase_FiscalLedger_6Gate_Decomp` | `Table14_5Phase_FiscalLedger_6Gate_Decomp_{RegionScope}.csv` | `E1` | `src/utils/Export_HTML_Explorer_Payload.m` | `Gate`, `Node_Name` | `42` | `sankey` |
| `Table15_ChildFates_5Stage_Decomp_National` | `Table15_ChildFates_5Stage_Decomp_National.csv` | `E1` | `plots/hero_and_sankey/Plot_ChildFates_SSankey.m` | `Gate`, `Node_Name` | `8` (`5`) | `sankey` |
| `Table15_ChildFates_5Stage_Decomp_Regional` | `Table15_ChildFates_5Stage_Decomp_{SubnatRegion}.csv` | `E1` | `plots/hero_and_sankey/Plot_ChildFates_SSankey.m` | `Gate`, `Node_Name` | `8` | `sankey` |
| `Table15_4Phase_ChildFates_5Stage_Decomp` | `Table15_4Phase_ChildFates_5Stage_Decomp_{RegionScope}.csv` | `E1` | `plots/hero_and_sankey/Plot_ChildFates_SSankey.m` | `Gate`, `Node_Name` | `10` | `sankey` |
| `Table15_5Phase_ChildFates_5Stage_Decomp` | `Table15_5Phase_ChildFates_5Stage_Decomp_{RegionScope}.csv` | `E1` | `src/utils/Export_HTML_Explorer_Payload.m` | `Gate`, `Node_Name` | `12` | `sankey` |
| `Table17_Rashbrooke_10Tier_EarnOwn_Welfare` | `Table17_Rashbrooke_10Tier_EarnOwn_Welfare_{Anchor}.csv` | `E1` | `plots/fiscal_and_distributional/Plot_WealthBracket_GiveAndGain.m` | `Tier_Clean_Names` | `16` | `mirage` |
| `Table17_Survey10Tier_EarnOwn_Welfare` | `Table17_Survey10Tier_EarnOwn_Welfare_{Anchor}.csv` | `E1` | `plots/fiscal_and_distributional/Plot_WealthBracket_GiveAndGain.m` | `Tier_Clean_Names` | `16` | — |
| `Table19_Constructive_Synergy_Wedges` | `Table19_Constructive_Synergy_Wedges_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Synergy_And_Mirror_Ledger.m` | `Layer_Code` | `14` | `clearinghouse`, `mirage` |
| `Table19E_ArtsEnabled_Synergy_Wedges` | `Table19E_ArtsEnabled_Synergy_Wedges_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Synergy_And_Mirror_Ledger.m` | `Layer_Code` | `14` | `clearinghouse` |
| `Table20_Annual_MirrorInvestments_Vs_7SegmentWelfare` | `Table20_Annual_MirrorInvestments_Vs_7SegmentWelfare_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Synergy_And_Mirror_Ledger.m` | `Year` | `26` | `clearinghouse` |
| `Table20B_Mirror_Assist_BoxScore` | `Table20B_Mirror_Assist_BoxScore_{Anchor}.csv` | `E2` | `src/ledgers/Build_Mirror_Hero_Views.m` | `Constituency_Slot` | `7` | `clearinghouse` |
| `Table20C_SixHeroes_OneSummit_Summary` | `Table20C_SixHeroes_OneSummit_Summary_{Anchor}.csv` | `E2` | `plots/hero_and_sankey/Plot_MirrorInvestments_HeroSuite.m` | `Hero_ID` | `9` | `clearinghouse` |
| `Table20D_AbandonedHeroes_Counterfactual_Summary` | `Table20D_AbandonedHeroes_Counterfactual_Summary_{Anchor}.csv` | `E2` | `plots/hero_and_sankey/Plot_AbandonedHeroes_CounterfactualSuite.m` | `Hero_ID` | `18` | — |
| `Table20E_HeroCombos_PluggedLeaks_Summary` | `Table20E_HeroCombos_PluggedLeaks_Summary_{Anchor}.csv` | `E2` | `plots/hero_and_sankey/Plot_HeroCombos_CounterfactualSuite.m` | `Combo_ID` | `19` | — |
| `Table20F_HeroCombos_WithRewiring_Summary` | `Table20F_HeroCombos_WithRewiring_Summary_{Anchor}.csv` | `E2` | `plots/hero_and_sankey/Plot_HeroCombos_CounterfactualSuite.m` | `Combo_ID` | `19` | — |
| `Table21_Hierarchical_Complementarity_Wedges` | `Table21_Hierarchical_Complementarity_Wedges_{Anchor}.csv` | `E2` | `plots/hero_and_sankey/Plot_Hierarchical_Complementarity_Wedges.m` | `StepOrder`, `Layer_Code` | `6` | — |
| `Table21_Doc3_LTFM_Sinkhole_Defense_Trajectories` | `Table21_Doc3_LTFM_Sinkhole_Defense_Trajectories_{Anchor}.csv` | `E2` | `plots/hero_and_sankey/Plot_Doc3_CoalitionSynergies_And_LTFMSinkhole.m` | `Year` | `26` | `mirage` |
| `Table22_Doc1D_LaunchPlans_OrbitalComparison` | `Table22_Doc1D_LaunchPlans_OrbitalComparison_{Anchor}.csv` | `E2` | `plots/sequencing_and_governance/Plot_Doc1D_LaunchPlans.m` | `Year` | `13` | — |
| `Table22_Doc3_2D_Coalition_Complementarity_Matrix` | `Table22_Doc3_2D_Coalition_Complementarity_Matrix_{Anchor}.csv` | `E2` | `plots/hero_and_sankey/Plot_Doc3_CoalitionSynergies_And_LTFMSinkhole.m` | `Coalition_Constituency` | `9` | `mirage` |
| `Table23_Doc1D_13Wave_TeKahuiWaka_Schedule` | `Table23_Doc1D_13Wave_TeKahuiWaka_Schedule_{Anchor}.csv` | `E2` | `plots/sequencing_and_governance/Plot_Doc1D_TeKahuiWakaSequencing.m` | `Wave_Year` | `23` | `clearinghouse` |
| `Table24_Doc1D_TeKahuiWaka_Vs_SingleShot_Trajectory` | `Table24_Doc1D_TeKahuiWaka_Vs_SingleShot_Trajectory_{Anchor}.csv` | `E2` | `plots/sequencing_and_governance/Plot_Doc1D_TeKahuiWakaSequencing.m` | `Year` | `15` | — |
| `Table25_Wedge_Additionality_Audit` | `Table25_Wedge_Additionality_Audit_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Wedge_Additionality_Table.m` | `Lever_Code` | `4` | — |
| `Table26_Teacher_Wage_Vs_FTE_Intensity` | `Table26_Teacher_Wage_Vs_FTE_Intensity_{Anchor}.csv` | `E1` | `src/ledgers/Compute_Teacher_Wage_Intensity_Ledger.m` | `Phase`, `Region_ID` | `22` | — |
| `Table27_JobCreation_SkillAbsorption_5Regimes` | `Table27_JobCreation_SkillAbsorption_5Regimes_{Anchor}.csv` | `E2` | `src/ledgers/Compute_JobCreation_And_SkillAbsorption_Ledger.m` | `Regime_ID` | `13` | — |
| `Table28_TwoStage_Infra_To_Tradable_HandOff` | `Table28_TwoStage_Infra_To_Tradable_HandOff_{Anchor}.csv` | `E2` | `src/ledgers/Compute_JobCreation_And_SkillAbsorption_Ledger.m` | `Year` | `10` | — |
| `Table28B_Infra_Absorption_Frontier` | `Table28B_Infra_Absorption_Frontier_{Anchor}.csv` | `E2` | `src/ledgers/Compute_JobCreation_And_SkillAbsorption_Ledger.m` | `I_Pub_PctGDP` | `8` | — |
| `Table29_Referee_Macro_And_Efficacy_StressTests` | `Table29_Referee_Macro_And_Efficacy_StressTests_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Referee_Macro_StressTests.m` | `Scenario_ID` | `11` | — |
| `Table30_TransitionCohort_Welfare_ByAge` | `Table30_TransitionCohort_Welfare_ByAge_{Anchor}.csv` | `E1` | `src/ledgers/Compute_Cohort_Incidence_And_TaxBase_Ledger.m` | `Cohort_ID` | `12` | — |
| `Table31_PostCapitalization_TaxBase_Audit` | `Table31_PostCapitalization_TaxBase_Audit_{Anchor}.csv` | `E1` | `src/ledgers/Compute_Cohort_Incidence_And_TaxBase_Ledger.m` | `Audit_Line_Item` | `3` | — |
| `Table32_Finland_OutOfSample_Validation_Moments` | `Table32_Finland_OutOfSample_Validation_Moments.csv` | `E1` | `src/ledgers/Compute_Finland_OutOfSample_Validation.m` | `Moment_ID` | `9` | `mirage`, `clearinghouse` |
| `Table33_CrossCountry_DeepParam_Lock_Audit` | `Table33_CrossCountry_DeepParam_Lock_Audit.csv` | `E1` | `src/ledgers/Compute_Finland_OutOfSample_Validation.m` | `Parameter_ID` | `9` | `clearinghouse` |
| `Table34_Model_Epistemic_Tier_Registry` | `Table34_Model_Epistemic_Tier_Registry.csv` | `E2` | `src/ledgers/Compute_Structural_Vs_Surrogate_Fidelity_Audit.m` | `Module_Path` | `5` | `clearinghouse` |
| `Table35_Surrogate_Vs_Structural_ErrorBounds` | `Table35_Surrogate_Vs_Structural_ErrorBounds_{Anchor}.csv` | `E1` | `src/ledgers/Compute_Structural_Vs_Surrogate_Fidelity_Audit.m` | `Profile_ID`, `Regime_ID` | `14` | `mirage` |
| `Table36_Dynamic_Surplus_Portfolio_GE` | `Table36_Dynamic_Surplus_Portfolio_GE_{Anchor}.csv` | `E2` | `src/ledgers/Solve_Dynamic_Surplus_Portfolio_GE.m` | `Year` | `15` | — |
| `Table37_Progressive_PAYE_Bracket_Equivalence` | `Table37_Progressive_PAYE_Bracket_Equivalence_{Anchor}.csv` | `E1` | `src/ledgers/Compute_Progressive_PAYE_Equivalence_Ledger.m` | `Bracket_ID` | `16` | `mirage` |
| `Table37_Resilience_Slack_And_SDG_Audit` | `Table37_Resilience_Slack_And_SDG_Audit_{Anchor}.csv` | `E3` | `src/ledgers/Compute_Resilience_Slack_And_SDG_Ledger.m` | `Regime_ID` | `26` | `mirage`, `clearinghouse` |
| `Table38_Progressive_PAYE_Earner_Incidence` | `Table38_Progressive_PAYE_Earner_Incidence_{Anchor}.csv` | `E1` | `src/ledgers/Compute_Progressive_PAYE_Equivalence_Ledger.m` | `Earner_Or_Region_ID` | `19` | `mirage` |
| `Table38_H1_H7_Impulse_Decomposition` | `Table38_H1_H7_Impulse_Decomposition_{Anchor}.csv` | `E3` | `src/ledgers/Compute_Shock_Cascade_And_Ratchet_Ledger.m` | `Regime`, `Shock_ID` | `21` | `clearinghouse` |
| `Table39_Reverse_Stress_Frontiers` | `Table39_Reverse_Stress_Frontiers_{Anchor}.csv` | `E3` | `src/ledgers/Compute_Shock_Cascade_And_Ratchet_Ledger.m` | `Ray_ID` | `12` | `clearinghouse` |
| `Table40_Decadal_Ratchet_And_OptionValue` | `Table40_Decadal_Ratchet_And_OptionValue_{Anchor}.csv` | `E3` | `src/ledgers/Compute_Shock_Cascade_And_Ratchet_Ledger.m` | `Step_t` | `22` | — |
| `Table41_Resilience_Bellman_Precautionary_Check` | `Table41_Resilience_Bellman_Precautionary_Check_{Anchor}.csv` | `E1` | `src/ledgers/Eval_Resilience_Bellman_Tail_Check.m` | `Bellman_Case_ID` | `13` | — |
| `Table42_Resilience_Sequencing_And_Closure` | `Table42_Resilience_Sequencing_And_Closure_{Anchor}.csv` | `E3` | `src/ledgers/Compute_Shock_Cascade_And_Ratchet_Ledger.m` | `Analysis_Block`, `Case_ID` | `14` | — |
| `Table43_Historical_NZ_Shock_Validation` | `Table43_Historical_NZ_Shock_Validation_{Anchor}.csv` | `E3` | `src/ledgers/Compute_Historical_Shock_Validation_Ledger.m` | `Event_Index`, `Event_ID` | `47` | `mirage`, `clearinghouse` |
| `Table43B_GUiNZ_Cohort_And_Mirage_Audit` | `Table43B_GUiNZ_Cohort_And_Mirage_Audit_{Anchor}.csv` | `E3` | `src/ledgers/Compute_Historical_Shock_Validation_Ledger.m` | `Event_Index`, `Event_ID` | `34` (`19`) | `mirage` |
| `Table43C_Spatial_Bellman_Exception` | `Table43C_Spatial_Bellman_Exception_{Anchor}.csv` | `E3` | `src/ledgers/Eval_Spatial_Bellman_Exception.m` | `Event_Index`, `Event_ID` | `21` | — |
| `Table43D_Spatial_Hysteresis_FixedPoint` | `Table43D_Spatial_Hysteresis_FixedPoint_{Anchor}.csv` | `E3` | `src/ledgers/Solve_Spatial_Hysteresis_FixedPoint.m` | `Event_Index`, `Policy_Regime` | `21` | `mirage`, `clearinghouse` |
| `Table44_Wellbeing_Projection` | `Table44_{CC}_Wellbeing_Projection_{Anchor}.csv` | `E3` | `src/ledgers/Compute_Wellbeing_Projection_Ledger.m` | `ID` | `19` | `sankey`, `mirage` |
| `Table44B_Wellbeing_Regional_Rollup` | `Table44B_{CC}_Wellbeing_Regional_Rollup_{Anchor}.csv` | `E3` | `src/ledgers/Compute_Wellbeing_Spatial_Rollup.m` | `ID` | `18` | `mirage` |
| `Table44C_Policy_Wellbeing_Vs_Silos` | `Table44C_Policy_Wellbeing_Vs_Silos_{Anchor}.csv` | `E3` | `src/ledgers/Build_Policy_Wellbeing_Comparison_Ledger.m` | `Tag` | `46` | `mirage` |
| `Table45A_T2009_TwoEra_Historical_Drift_NZ_vs_FI` | `Table45A_T2009_TwoEra_Historical_Drift_NZ_vs_FI.csv` | `E1` | `src/ledgers/Compute_T2009_Drift_And_Cohort_HorseRace_Ledger.m` | `Jurisdiction`, `Metric_ID` | `9` | `sankey` |
| `Table45B_Dunedin_vs_GUiNZ_And_Finland_Cohort_HorseRace` | `Table45B_Dunedin_vs_GUiNZ_And_Finland_Cohort_HorseRace.csv` | `E1` | `src/ledgers/Compute_T2009_Drift_And_Cohort_HorseRace_Ledger.m` | `Jurisdiction`, `Region` | `10` | `sankey` |
| `Table45A_Sector_Relative_Vs_Absolute` | `Table45A_Sector_Relative_Vs_Absolute_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Sector_Load_And_Synergy_Ledger.m` | `Sector_Or_Regime` | `on-demand` | — |
| `Table45B_Sector_Topkis_Synergy_Wedges` | `Table45B_Sector_Topkis_Synergy_Wedges_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Sector_Load_And_Synergy_Ledger.m` | `Wedge_ID` | `on-demand` | — |
| `Table45C_Sector_Load_And_Bottlenecks` | `Table45C_Sector_Load_And_Bottlenecks_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Sector_Load_And_Synergy_Ledger.m` | `Year` | `on-demand` | — |
| `Table46_4Sector_FlowOfFunds_SFC` | `Table46_4Sector_FlowOfFunds_SFC_{Anchor}.csv` | `E2` | `src/ledgers/Compute_4Sector_FlowOfFunds_Ledger.m` | `Regime` | `18` | `mirage`, `clearinghouse` |
| `Table47_Fiduciary_Mandate_Scorecard` | `Table47_Fiduciary_Mandate_Scorecard_{Anchor}.csv` | `E4` | `src/ledgers/Compute_Fiduciary_Mandate_Scorecard.m` | `Mandate_ID` | `22` | `mirage`, `clearinghouse` |
| `Table48_Sweden_OutOfSample_Validation_Moments` | `Table48_Sweden_OutOfSample_Validation_Moments.csv` | `E1` | `src/ledgers/Compute_Sweden_OutOfSample_Validation.m` | `Moment_ID` | `9` | `mirage`, `clearinghouse` |
| `Table48B_ThreeTwin_DeepParam_Lock_Audit` | `Table48B_ThreeTwin_DeepParam_Lock_Audit.csv` | `E1` | `src/ledgers/Compute_Sweden_OutOfSample_Validation.m` | `Parameter_ID` | `10` | `mirage`, `clearinghouse` |
| `Table49_ThreeTwin_Comparative_Fiduciary_Ledger` | `Table49_ThreeTwin_Comparative_Fiduciary_Ledger.csv` | `E4` | `src/ledgers/Compute_ThreeTwin_Comparative_Ledger.m` | `Profile_ID` | `27` | `mirage`, `clearinghouse` |
| `LocalRates_And_InfraDividend_2023_2086` | `LocalRates_And_InfraDividend_2023_2086_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Local_Rates_And_Infra_Dividend_Ledger.m` | `Year` | `17` | `sankey`, `mirage` |
| `LocalRates_Regional_Report6` | `LocalRates_Regional_Report6_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Local_Rates_And_Infra_Dividend_Ledger.m` | `Region_Group` | `10` | `mirage` |
| `LocalRates_Cap_Sidecar_2023_2086` | `LocalRates_Cap_Sidecar_2023_2086_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Statutory_Rates_Cap_Sidecar.m` | `Year` | `on-demand` | `mirage` |
| `Regional_Retention_Counterfactual` | `Regional_Retention_Counterfactual_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Regional_Retention_Counterfactual_Ledger.m` | `phi_retain` | `11` | — |
| `Table_7D_vs_5D_SemiExo_dt3` | `Table_7D_vs_5D_SemiExo_{Primate}_dt3.csv` | `E1` | `auto_scan` | `Regime` | `11` | — |
| `Table_Coalition2024_vs_LTFM_Divergence` | `Table_Coalition2024_vs_LTFM_Divergence.csv` | `E2` | `auto_scan` | `Year` | `17` | `mirage` |
| `Table_Defense_DualUse_Split` | `Table_Defense_DualUse_Split_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Defense_DualUse_And_Sequencing_Ledger.m` | `Architecture_Config` | `11` | `mirage`, `clearinghouse` |
| `Table_Defense_NonCommutative_Paths` | `Table_Defense_NonCommutative_Paths_{Anchor}.csv` | `E2` | `src/ledgers/Compute_Defense_DualUse_And_Sequencing_Ledger.m` | `Year` | `13` | — |
| `Table_Doc1F_Assembly_Clearinghouse` | `Table_Doc1F_Assembly_Clearinghouse_{Anchor}.csv` | `E4` | `auto_scan` | `Governance_Regime` | `7` | `clearinghouse` |
| `Table_Doc1F_Assembly_Telemetry_Roadmap` | `Table_Doc1F_Assembly_Telemetry_Roadmap_{Anchor}.csv` | `E4` | `auto_scan` | `Assembly` | `6` | `clearinghouse` |
| `Table_Doc1F_Clearinghouse_Core_Incentives` | `Table_Doc1F_Clearinghouse_Core_Incentives_{Anchor}.csv` | `E4` | `auto_scan` | `Assembly_ID` | `9` | `clearinghouse` |
| `Table_Doc1F_Contingency_5Risk_StressTest` | `Table_Doc1F_Contingency_5Risk_StressTest_{Anchor}.csv` | `E4` | `auto_scan` | `Shock_Scenario` | `12` | `clearinghouse` |
| `Table_Doc1F_Contract_BreakingPoints` | `Table_Doc1F_Contract_BreakingPoints_{Anchor}.csv` | `E4` | `auto_scan` | `Contract_ID` | `12` | `clearinghouse` |
| `Table_Doc1F_SOE_Shock_Frontiers` | `Table_Doc1F_SOE_Shock_Frontiers_{Anchor}.csv` | `E4` | `auto_scan` | `SOE_Shock_Channel` | `9` | `clearinghouse` |
| `Table_Doc1F_Sortition_4of5_Quarantine` | `Table_Doc1F_Sortition_4of5_Quarantine_{Anchor}.csv` | `E4` | `auto_scan` | `Scenario` | `4` | `clearinghouse` |
| `Table_Doc1F_Sortition_ByzantineBreakdown` | `Table_Doc1F_Sortition_ByzantineBreakdown_{Anchor}.csv` | `E4` | `auto_scan` | `Privateer_Share_Pct` | `7` | `clearinghouse` |
| `Table_Doc1F_Sortition_SelectionBias` | `Table_Doc1F_Sortition_SelectionBias_{Anchor}.csv` | `E4` | `auto_scan` | `Volunteer_Bias_OR` | `6` | `clearinghouse` |
| `Table_Doc2T_BacklogHomotopy_1972to2026` | `Table_Doc2T_BacklogHomotopy_1972to2026_{Anchor}.csv` | `E3` | `src/models/Project_FourRing_Tomography.m` | `Backlog_Multiple_Psi` | `9` | — |
| `Table_Doc2T_FourRing_Complementarity_6x6` | `Table_Doc2T_FourRing_Complementarity_6x6_{Anchor}.csv` | `E3` | `src/models/Project_FourRing_Tomography.m` | `Block_Element` | `7` | `mirage` |
| `Table_Doc2T_FourRing_MirageAudit` | `Table_Doc2T_FourRing_MirageAudit_{Anchor}.csv` | `E3` | `src/models/Project_FourRing_Tomography.m` | `Bundle_Key` | `8` | `mirage` |
| `Table_Doc2T_FourRing_NativeDashboard` | `Table_Doc2T_FourRing_NativeDashboard_{Anchor}.csv` | `E3` | `src/models/Project_FourRing_Tomography.m` | `Bundle_Key` | `13` | `mirage` |
| `Table_Doc2T_FourRing_Waterfall` | `Table_Doc2T_FourRing_Waterfall_{Anchor}.csv` | `E3` | `src/models/Project_FourRing_Tomography.m` | `Bundle_Key` | `10` | `mirage` |
| `Table_Doc2T_Ring2_Time_And_Permeability` | `Table_Doc2T_Ring2_Time_And_Permeability_{Anchor}.csv` | `E3` | `src/models/Project_FourRing_Tomography.m` | `Policy_Key` | `9` | — |
| `Table_Doc2T_Ring3_SEEA_4D_Anatomy` | `Table_Doc2T_Ring3_SEEA_4D_Anatomy_{Anchor}.csv` | `E3` | `src/models/Project_FourRing_Tomography.m` | `Portfolio_Key` | `15` | — |
| `Table_Doc2T_Ring3_Telemetry_Blindness` | `Table_Doc2T_Ring3_Telemetry_Blindness_{Anchor}.csv` | `E3` | `src/models/Project_FourRing_Tomography.m` | `Policy_Key` | `7` | `mirage` |
| `Table_Doc2T_Ring4_Innovation_And_Nameplate` | `Table_Doc2T_Ring4_Innovation_And_Nameplate_{Anchor}.csv` | `E3` | `src/models/Project_FourRing_Tomography.m` | `Policy_Key` | `14` | `mirage` |
| `Table_Doc2T_System_And_Fiscal_Bridge` | `Table_Doc2T_System_And_Fiscal_Bridge_{Anchor}.csv` | `E3` | `src/models/Project_FourRing_Tomography.m` | `Policy_Key` | `13` | `mirage` |
| `Table_Doc2T_ThickVsThin_Archetypes` | `Table_Doc2T_ThickVsThin_Archetypes_{Anchor}.csv` | `E3` | `src/models/Project_FourRing_Tomography.m` | `Archetype` | `9` | — |
| `Table_Doc2T_ThickVsThin_ShockSurvival` | `Table_Doc2T_ThickVsThin_ShockSurvival_{Anchor}.csv` | `E3` | `src/models/Project_FourRing_Tomography.m` | `Lambda_Sigma` | `6` | — |
| `Table_Doc3_Accounting_Lens_Translator` | `Table_Doc3_Accounting_Lens_Translator_{Anchor}.csv` | `E2` | `auto_scan` | `Policy_Package` | `7` | `mirage` |
| `Table_Doc3_Coalition_Negative_Additionality_Wedges` | `Table_Doc3_Coalition_Negative_Additionality_Wedges_{Anchor}.csv` | `E2` | `auto_scan` | `Decomposition_Step` | `2` | `mirage` |
| `Table_Doc3_Coalition_ShockByShock_Mirage_Multiplier` | `Table_Doc3_Coalition_ShockByShock_Mirage_Multiplier_{Anchor}.csv` | `E2` | `auto_scan` | `Commitment_Or_Group` | `4` | `mirage` |
| `Table_Doc3_Set_Additionality_Wedges` | `Table_Doc3_Set_{BundleSet}_Additionality_Wedges_{Anchor}.csv` | `E2` | `auto_scan` | `Decomposition_Step` | `2` | `mirage` |
| `Table_Doc3_Set_Mirage_Multiplier` | `Table_Doc3_Set_{BundleSet}_Mirage_Multiplier_{Anchor}.csv` | `E2` | `auto_scan` | `Commitment_Or_Group` | `4` | `mirage` |
| `Table_Phase2_5Sector_Baseline` | `Table_Phase2_5Sector_Baseline_{Anchor}.csv` | `E2` | `src/models/Compute_5Sector_Exergy_Equilibrium.m` | `Macro_Sector` | `6` | — |
| `Table_Phase2_Helm_Binnacle_Trajectories` | `Table_Phase2_Helm_Binnacle_Trajectories_{Anchor}.csv` | `E2` | `src/models/Compute_5Sector_Exergy_Equilibrium.m` | `Years` | `20` | — |
| `Table_Phase2_Helm_SeaState_Waterfall` | `Table_Phase2_Helm_SeaState_Waterfall_{Anchor}.csv` | `E2` | `src/models/Compute_5Sector_Exergy_Equilibrium.m` | `Step_ID` | `5` | — |
| `Table_Phase2_Helm_TrimTabs` | `Table_Phase2_Helm_TrimTabs_{Anchor}.csv` | `E2` | `src/models/Compute_5Sector_Exergy_Equilibrium.m` | `TrimTab_ID` | `7` | — |
| `Table_Phase2_NDC_Exergy_Compliance` | `Table_Phase2_NDC_Exergy_Compliance_{Anchor}.csv` | `E2` | `src/models/Compute_5Sector_Exergy_Equilibrium.m` | `NDC_Regime` | `5` | `mirage` |
| `Table_Phase2_PublicAsset_Stewardship` | `Table_Phase2_PublicAsset_Stewardship_{Anchor}.csv` | `E2` | `src/models/Compute_5Sector_Exergy_Equilibrium.m` | `Asset_Strategy` | `4` | `mirage` |
| `Table_Phase2_ThreeTier_Scorecard` | `Table_Phase2_ThreeTier_Scorecard_{Anchor}.csv` | `E2` | `src/models/Compute_5Sector_Exergy_Equilibrium.m` | `Regime` | `10` | `mirage` |
| `Table_SDG_Transition_BODE3` | `Table_SDG_Transition_BODE3_{Anchor}.csv` | `E2` | `auto_scan` | `Year` | `13` | `sankey`, `mirage` |
| `Table_Trans1_Daruich_Cohort_Welfare_4Region` | `Table_Trans1_Daruich_Cohort_Welfare_4Region.csv` | `E1` | `auto_scan` | `Cohort_Birth_Or_Entry_Year` | `9` | — |

## 6. Layer 3: Explorer JSON Payload Contract

* **Canonical Profile IDs (`profiles`, `sankey`, `clearinghouse`):** `NZ_Dunedin1972`, `NZ_GUiNZ2009`, `FI_FBC1987`, `SE_SCB1987`
* **Canonical Legacy Aliases (`mirage`):** `Dunedin_22`, `MetroSqueeze_GUiNZ`, `Finland_2025`, `Sweden_2025`
* **Country Codes (`sdg_catalog`):** `NZ`, `FI`, `SE`
* **Sankey 5-Epoch Keys:** `SS0`, `SS1`, `SS2`, `T0`, `T2009`
* **Optional Per-Profile MATLAB Bridge JSON:** `output/<Profile_ID>/html_explorer_payload.json` (produced by `src/utils/Export_HTML_Explorer_Payload.m`)

| Bundle Key | Layer 1 Python Builder | Target Standalone HTML | Embedded `<script type="application/json">` IDs | Top-Level Payload Keys |
| :--- | :--- | :--- | :--- | :--- |
| `profiles` | `scripts/explorers/profiles_loader.py` | *(shared upstream loader)* | — | `anchor`, `t0_btn_label`, `t0_full_title`, `t2009_btn_label`, `t2009_full_title`, `btn_label`, `full_title`, `country_short` |
| `sankey` | `scripts/explorers/sankey_builder.py` | `docs/igwelfare_sankey_explorer.html` | `sankey-embedded-db` | `embedded_db`, `default_kpis` |
| `mirage` | `scripts/explorers/mirage_builder.py` | `docs/igwelfare_policy_mirage_explorer.html` | `mirage-profile-specs-data`, `mirage-channel-impacts-data`, `mirage-era-catalog-data`, `mirage-rates-cap-data`, `mirage-sdg-catalog-data`, `fg4-consolidated-reality-data` | `profile_specs`, `sdg_catalog`, `channel_impacts`, `era_catalog`, `rates_cap_camouflage`, `consolidated_reality` |
| `clearinghouse` | `scripts/explorers/clearinghouse_builder.py` | `docs/igwelfare_clearinghouse_explorer.html` | `clearinghouse-profiles-data`, `clearinghouse-doc-excerpts`, `fg4-e4-charter-meta` | `ch_profiles`, `doc_excerpts`, `e4_charter_meta` |
