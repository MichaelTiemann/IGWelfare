# Intergenerational Welfare Model: Workbench User Guide

This guide outlines the zero-install HTML5 interactive explorers (the **recommended front door** for exploring policy combinations and downloading CSV ledgers), the modular directory layout, the Three-Layer Data & Policy Architecture, and how to execute full numerical suite runs in MATLAB and GNU Octave.

---

## 0. Interactive HTML5 Explorers (Preferred Policy & CSV Workflow)

Before launching MATLAB or GNU Octave, note that the repository includes **standalone, zero-dependency HTML5 workbenches** that open directly in any modern browser (`file://` or static web host) and generate **on-demand CSV downloads** without leaving ad-hoc plot or table clutter in `output/`:

1. **`docs/igwelfare_policy_mirage_explorer.html` — Atomic Policy Mirage, 5-Regime Reform Mirrors, N/S Datacenter Conditionality, LTFM Migration & Additionality Explorer (`C01`–`C90`):**
   * **What It Does:** Evaluates any subset of the **atomic institutional commitments** (`C01`–`C12` Announced Manifesto, `C21`–`C34` Unannounced/Urgency & Defence Shocks incl. Callaghan `C21`, Marsden `C22`, *Ka Ora, Ka Ako* School Lunches `C26`, & Kāinga Ora Freeze `C27`, `C41` Hyperbolic Maintenance, `C51` Paris `NDC`, and `C71`–`C78` Constructive `SS1`/`SS2` Pillars) across **4 Portfolio Lanes**, **8 Public-Finance, `SDG`/`BODE3` & ACC Actuarial Lenses**, **4 Profiles** (`NZ_Dunedin1972`, `NZ_GUiNZ2009`, `FI_Peruskoulu1967`, `FI_FBC1987`), live **`LTFM` Net Migration (`+/- %` & `k/yr`)**, and dual **North/South Datacenter Conditionality Sliders (`phi_DC_N`, `phi_DC_S` in `[0%, 100%]`)**.
   * **Preset Baselines & Signed Set Grammar:** Compare `2026 Coalition (All)` (`coalition_2026`), `Announced (C01–11)`, `Unannounced (C21–29)`, `Lunch Cut (-c26)`, `Road Not Taken` (`road_not_taken` — inverted 2026 counterfactual), `SS1`/`SS2` on the clean 2023 base (`+c71..c78`), or `SS1`/`SS2` atop the 2026 hole (`hole_2026_ss1`, `hole_2026_ss2`).
   * **Five Live Views + Accrual Stock-Flow Separation:** Switch across **View A** (Groupings, Annual Welfare/`OBEGAL` Flows `/yr`, & Matched-Horizon Ratios), **View B** (Dynamic Waterfall Bridge & exact `2^m` Shapley Attribution), **View C** (2023–2065 `LTFM` Debt/GDP Levels, Annual Flow vs. Debt Service, & Cumulative `OBEGAL` Debt Reduction vs. Net Debt Stock—separating balance-sheet debt positions from discounted `CBAx` welfare-flow PVs), **View D** (8-Lens Accounting Translator), and **View E** (Regional & National ACC Actuarial & `WideGDP` Curves), plus **Tab 2** (MathJax `README`).
2. **`igwelfare_clearinghouse_explorer.html` — "Thick" vs. "Thin" Citizens' Assembly Combinatorial Clearinghouse (`K01`–`K15`):**
   * **What It Does:** Simulates 28-round tâtonnement across five parallel Citizens' Assemblies (`A1`–`A5`) and 15 bilateral contracts (`K01`–`K15`), sweeping historical backlog severity from **1972 (`1/16x` Dunedin Baseline)** to **2026 (`1.0x LTFM`)**, testing Small-Open-Economy shocks (`S1`–`S5`), and running 1,000-trial heterogeneous Monte Carlo benchmarks with CSV export.
3. **Interactive Lifecycle & Consolidated/Crown-Only Fiscal Sankey HTML Workbenches (`docs/igwelfare_sankey_explorer.html` & `output/<Profile_ID>/Interactive_Child*.html`):**
   * Generated via `exportSankeyToHTML.m` (`Plot_ChildFates_SSankey.m` and `Plot_ChildFiscal_SSankey.m`) and synced via `scripts/sync_html_explorers.py`, supporting 29-node ribbon inspection, `Consolidated General-Gov` vs. `Crown-Only` fiscal scope switching, and 64-year (`2023–2086`) Local Council Rates & `Sector 4B` Maintenance Dividend telemetry.
   * Built deterministically via `scripts/build_explorers.py` from the zero-bundler 3-layer stack (`scripts/explorers/*.py` -> `web/core/*.js` -> `web/views/*`), with `scripts/sync_html_explorers.py` acting as the thin synchronization CLI.

### Repository Output Hygiene Policy (`output/<Profile_ID>/`)
To keep Git history lean and avoid dozens of combinatorially named `Fig_LTFM_SingleShock_*`, `Fig_Doc3_Set_*`, and `Table_*` artifacts accumulating in `output/`:
* **Keep in Git (`output/<Profile_ID>/`):** Only the canonical leave-behind figures and interactive Sankey HTMLs embedded directly in `Document 1A`–`1F`, `Document 2A`–`2T`, and `Document 3` (for the Policy Mirage suite: `Fig_Doc3_Coalition_ShockByShock_Mirage_Multiplier_<Anchor>.png`, `Fig_Doc3_Coalition_Negative_Additionality_Wedges_<Anchor>.png`, and `Fig_Doc3_Accounting_Lens_Translator_<Anchor>.png`).
* **Explore & Export via HTML5 (or Clean Up Ad-Hoc CLI Runs):** Use `igwelfare_policy_mirage_explorer.html` for single-commitment deep dives (`C01`–`C90`, e.g. `-c26` or `-c21, -c22`), custom subsets (`Set*`), and CSV table downloads. Any ad-hoc `Fig_LTFM_SingleShock_*`, `Table_LTFM_SingleShock_*`, `Fig_Doc3_Set_*`, or `Table_Doc3_Set_*` files generated locally via MATLAB/Octave are transient working artifacts and should not be committed.

---

## 1. Architectural Principles

The `IGWelfare` repository separates empirical grounding, rollout staging, governance contingencies, and numerical solvers across two orthogonal contracts:

### A. The Three-Layer Data & Policy Stack (`profiles/<Profile_ID>/`)
1. **Layer 1 — Empirical World (`DataSpec = Load_Empirical_Profile(Profile_Name)`):**
   * Pure, idempotent loader reading `profile.yaml`, `regions.csv`, `demography_5yr.csv`, `migration_utility.csv`, `transition_sorting.csv`, and `target_moments.csv` (paired with `sectors/sectors_2026.csv` and `sectors/exergy_and_ndc.yaml` via `Load_Sectoral_Exergy_Spec.m`).
   * Built-in profiles include `'NZ_Dunedin1972'` (legacy alias `'Dunedin_22'`), `'NZ_GUiNZ2009'` (legacy alias `'MetroSqueeze_GUiNZ'`), `'FI_Peruskoulu1967'` (legacy alias `'Finland_67'`, $`t_0 = 1967`$ pre-*peruskoulu* baseline with `'Helsinki'` as `Primate_Region_ID`), and `'FI_FBC1987'` (legacy alias `'Finland_2025'`, derived 2025 THL Birth Cohort profile inheriting from `'FI_Peruskoulu1967'`), plus self-contained `profiles/TEMPLATE_Profile/` for custom jurisdictions.
   * **Strict Zero-Default Schema Backstop (`IGWelfare:IncompleteProfileSchema`):** Root profiles (`NZ_Dunedin1972`, `FI_Peruskoulu1967`, `TEMPLATE_Profile`) must explicitly declare every required key across `Monetary` (`Currency_ISO`, `Currency_Symbol`, `Currency_Base_Scale`, `GDP_Base_Billions`, `CE_Monetary_Scale_Nat`, `Base_Year`, `Currency_Unit_Billions`), `Institutions` (all statutory fiscal/demographic keys plus institutional display labels `Pension_Label`, `Tax_Labor_Label`, `Reform_Brand_Label`, `Fiscal_Baseline_Label`, `Actuarial_Framework_Label`, `Joiner_Passport_Label`, bound 1-to-1 onto `Params`), `Fiscal_Baseline` (sovereign/general-government debt-to-GDP trajectory parameters `Debt0_PctGDP`, `Debt60_Delta_PctGDP`, `Debt_Curvature`), `Regime_Schedules` (human-capital ramps `G_ece1_sched`, `G_ece2_sched`, `YouthGrant_sched` plus profile-specific statutory tax/firm/struggling transition trajectories `tau_b_sched`, `tau_a_firm_sched`, `tau_k_firm_sched`, `lambda_col_sched`, `Frac_struggling_sched`), and `Actuarial` in `profile.yaml`. `Load_Empirical_Profile.m` validates completeness immediately after merging `Inherits_From` and throws `IGWelfare:IncompleteProfileSchema` rather than substituting hidden defaults, and `Apply_Policy_Regime.m` preserves each profile's `p_super` baseline anchor on `K_whanau` across `SS0 -> SS1 -> SS2`.
   * **Profile Inheritance & Incremental Bundle Contract:** Setting `Inherits_From: <Parent_ID>` resolves missing CSVs and `sectors/` files from the parent profile, whereas non-NZ derived profiles include their own `policies/` and `schedules/` subfolders and define **incremental** post-baseline bundles.
2. **Layer 2 — Kinematic Rollout Schedule (`RolloutSpec = Load_Rollout_Schedule(DataSpec, Rollout_Mode)`):**
   * Defines how investment gates, regional echelons, tax ramps, and implementation frictions (`tau_friction_0`, `phi_adj_bottleneck`, `gamma_learning`) unfold in relative track time (`'TeKahuiWaka'`, `'SingleShot'`, or `'Frictionless_Textbook'`).
3. **Layer 3 — State-Contingent Governance (`ContingencySpec = Load_Contingency_Policy(DataSpec, Policy_Name)`):**
   * Declarative YAML gate policies (`'contingent_armada'`, `'fixed_calendar_2050'`) evaluated via `Evaluate_Contingency_Gates.m` to determine *when* and *whether* downstream tracks (such as `SS2` dividend harvest) unlock based on realized fiscal and human-capital metrics.

### B. Three-Tier Content-Hashed Caching (`Get_ModelConfigHash.m` & `Validate_CacheConfig.m`)
* **`SS0_*` (Steps 1–5 Baseline Steady State):** Hashed strictly on Layer 1 `DataSpec` + structural baseline parameters. Editing rollout modes or contingency gates **never** invalidates baseline 5D steady-state caches.
* **`SSReform_*` (Step 6 Reform Steady States):** Hashed on `SS0_*` + asymptotic delivery multipliers (`Rollout_Mode`), invariant to Layer 3 contingency rules.
* **`Trans_*` (Step 7+ Transition & VaR):** Hashed on all three layers (`DataSpec` + `RolloutSpec` + `ContingencySpec`).
* Outputs and caches are automatically isolated per profile under `output/<Profile_ID>/` and `cache/<Profile_ID>/`.

---

## 2. Repository Directory Hierarchy

* `docs/igwelfare_policy_mirage_explorer.html`, `docs/igwelfare_clearinghouse_explorer.html`, & `docs/igwelfare_sankey_explorer.html` (synced via `scripts/sync_html_explorers.py`) — Standalone, zero-install HTML5 interactive policy, additionality, N/S HVDC datacenter conditionality (`phi_DC_N`, `phi_DC_S`), Citizens' Assembly (`S3` shock-frontier), and Sankey workbenches with collapsible sidebars and built-in CSV export
* `scripts/explorers/`, `web/core/`, `web/views/`, & `scripts/build_explorers.py` — Zero-bundler 3-layer explorer build pipeline (Layer 1 CSV/YAML/Markdown JSON builders, DOM-free Layer 2 math cores verified headless via JavaScriptCore, Layer 3 HTML/CSS/UI controllers with cross-explorer suite navigation and progressive disclosure; `scripts/sync_html_explorers.py` delegates directly with zero regex HTML patching)
* `schemas/data_dictionary.yaml`, [`docs/DATA_DICTIONARY.md`](docs/DATA_DICTIONARY.md), `scripts/validate_data_dictionary.py`, & `scripts/generate_data_dictionary_md.py` — Declarative three-layer schema registry and zero-drift validator bridging `profiles/` YAMLs (including Sovereign Capability / OECD Frascati Seam 5a anchors), `311` schema-validated `output/` ledger CSVs (`Tables 1–49`), and Layer 1 explorer JSON payloads
* `docs/fiduciary/`, `docs/notes/`, & `docs/handoffs/archive/` — Fiduciary governance annexes, technical research notes (including [`MONIAC_TO_TOMOGRAPHY.md`](docs/notes/MONIAC_TO_TOMOGRAPHY.md) redirect to [`Document 2.md`](Document%202.md)), and archived wave handoffs
* `setup_igw_paths.m` — Authoritative path, toolkit, and 3-backend bootstrap (`matlab_cuda`, `matlab_cpu`, `octave_pool`)
* `profiles/` — Modular CSV + YAML empirical profiles, rollout schedules, `commitment_catalog.csv` (with 5-Regime `+Reform` & flow-matched `Persistence_Archetype` / `Sustained_Share` columns), `policy_bundles.yaml`, and contingency policies
* `src/data/` — `Load_Empirical_Profile.m`, `Load_Rollout_Schedule.m`, `Load_Contingency_Policy.m`, `Evaluate_Contingency_Gates.m`, `Load_Commitment_Catalog.m`, `Load_Sectoral_Exergy_Spec.m`, `Load_Resilience_And_Shock_Spec.m`, `Read_IGW_YAML.m`, `Read_IGW_CSV.m`
* `src/config/` — 4-tier epistemic parameter pipeline (`Configure_Model_Params.m`, `Apply_Empirical_Data.m`, `Apply_Calibrated_Params.m`, `Apply_Policy_Regime.m`, `Configure_Grid_And_Prefs.m`, `Describe_Params_Provenance.m`, `Configure_TimeGrid_Params.m`), spatial topology & canonical 5-to-4 region rollup contracts (`Resolve_Region_Topology.m`, `Aggregate_Rural_Regions.m`), `Compose_Policy_Bundle.m`, `Ensure_Workbench_Initialized.m`, `Build_Phase_Registry.m`, `Default_Reform_Phase_Specs.m`, `Get_ModelConfigHash.m`, `Validate_CacheConfig.m`
* `src/models/` — Pure, side-effect-free Bellman kernels (`ReturnFn_SpatialHH.m`, `ReturnFn_Firm.m`, `HumanCapital_Lifecycle_aprimeFn.m`) and general-equilibrium counterfactual/composition solvers (`Solve_Spatial_GE_Loop.m`, `Solve_Spatial_GE_Transition.m`, `Build_Spatial_GE_SpecPath.m`, `Compute_Policy_Composition_Batch.m`, `Compute_FiscalSolvency_And_Fertility.m`, `Compute_LeeSeshadri_Counterfactuals.m`, `Compute_Spatial_Welfare_Decomposition.m`, `Compute_Spatial_Transition_Path.m`, `Eval_SOE_TaylorRule_Impulse.m`)
* `src/ledgers/` — Pure, headless accounting, attribution, & referee-defense ledgers (`Compute_Actuarial_Ledger.m`, `Compute_Synergy_And_Mirror_Ledger.m`, `Compute_Wedge_Additionality_Table.m`, `Compute_Teacher_Wage_Intensity_Ledger.m`, `Compute_Helm_TrimTab_Ledger.m`, `Compute_Civic_Gearing_Ledger.m`, `Compute_Divergence_Trajectory_Ledger.m`, `Compute_ThreeTier_NationalAccounts_Ledger.m`, `Compute_Public_Asset_Stewardship_Ledger.m`, `Compute_Local_Rates_And_Infra_Dividend_Ledger.m`, `Compute_Regional_Retention_Counterfactual_Ledger.m`, `Compute_NDC_Compliance_Ledger.m` [opt-in via `Enable_NDC = true`], `Compute_Assembly_Clearinghouse_Ledger.m`, `Compute_Contract_Shock_Sensitivity_Ledger.m`, `Compute_JobCreation_And_SkillAbsorption_Ledger.m`, `Compute_Referee_Macro_StressTests.m`, `Compute_Cohort_Incidence_And_TaxBase_Ledger.m`, `Compute_Finland_OutOfSample_Validation.m`, `Eval_Policy_Surrogate_Surface.m`, `Solve_Dynamic_Surplus_Portfolio_GE.m`, `Compute_Thirlwall_BoP_Ledger.m`, and opt-in resilience/stress-tomography & Horizon-2 spatial hysteresis ledgers `Compute_Resilience_Slack_And_SDG_Ledger.m`, `Compute_Shock_Cascade_And_Ratchet_Ledger.m`, `Eval_Resilience_Bellman_Tail_Check.m`, `Compute_Spatial_Slack_And_Mirage_Ledger.m`, `Eval_Spatial_Bellman_Exception.m`, `Compute_Statutory_Rates_Cap_Sidecar.m`, `Eval_Insurance_Retreat_Bellman_Overlay.m`, `Solve_Spatial_Hysteresis_FixedPoint.m` [opt-in; `0-ULP` baseline isolation when disabled])
* `src/solvers/` — `Solve_VFI_PhaseSplit.m`, `Precompute_HH_StationaryCache.m`, `PushForward_HH_Dist.m`, `Build_IntergenTransitionMatrix.m` (converged under $`L_1`$ total variation from zero-asset newborn initialization)
* `src/calibration/` — `Calibrate_Profile_Moments.m`
* `src/utils/` — Single-source platform, cache I/O, & UI contracts (`Resolve_Compute_Backend.m` [live CUDA VRAM polling & `Backend.SelectLowMemory5D`], `IGW_Save_Cache.m`, `IGW_UI_Style.m`, `IGW_MD5_Hex.m`, `IGW_Restore_Tables.m`, `vfi_active_ax.m`, `enable_vfi_cpu_accel.m`, `IGW_Log.m`, `Resolve_IGW_OutputDir.m`)
* `pipelines/` — Reentrant top-level function drivers (`Run_IGW_Spatial_Suite.m`, `Run_MATLAB_Test_And_Regen.m`), modular step orchestrators (`Solve_IGW_Baseline_SteadyState.m`, `Run_LeeSeshadri_Counterfactuals.m`, `FertilityBargaining_Module.m`, `Run_Welfare_Decomposition.m`, `Solve_IGW_Transition_Path.m`), and post-simulation sensitivity engines (`Audit_GUiNZ_vs_Dunedin_4Region.m`, `Run_WealthTax_Exemption_Sensitivity.m`)
* `plots/` (6 thematic subfolders) — Publication figure, HTML5/SVG Sankey (`exportSankeyToHTML.m`), set-algebraic policy mirage (`plots/fiscal_and_distributional/Plot_LTFM_Coalition_Shock_Mirage.m`), local council rates & `Sector 4B` dividend (`plots/fiscal_and_distributional/Plot_LocalRates_And_InfraDividend.m`), and referee-defense dashboard modules (`plots/sectors_exergy_and_capability/Plot_JobCreation_And_SkillAbsorption.m`, `plots/tomography_and_validation/Plot_Referee_Macro_StressTests.m`, `plots/fiscal_and_distributional/Plot_TransitionCohort_Welfare_ByAge.m`, `plots/tomography_and_validation/Plot_Finland_OutOfSample_Validation.m`, `plots/tomography_and_validation/Plot_Structural_Vs_Surrogate_Fidelity.m`, `plots/fiscal_and_distributional/Plot_Dynamic_Surplus_Portfolio_GE.m`, `plots/resilience_and_shocks/Plot_Doc1G_Resilience_Slack_And_Frontiers.m`, `plots/resilience_and_shocks/Plot_Doc1G_Decadal_Ratchet_And_OptionValue.m`, `plots/tomography_and_validation/Plot_Wellbeing_Tomography_Summary.m`, `plots/tomography_and_validation/Plot_NZ_Wellbeing_Tomography_Summary.m`, `plots/tomography_and_validation/Plot_Policy_Wellbeing_Vs_Silos.m`)
* `tests/` — Automated cross-platform verification suite (`run_all_tests.m` + `145` contract tests, including `test_cr1_local_rates_schema_and_parity.m`, `test_cr2_infra_backlog_and_rates_dividend.m`, `test_cr3_sankey_and_taxbase_rates.m`, `test_cr4_monograph_parity.m`, `test_cr5_regional_retention_counterfactual.m`, `test_ns1_profile_schema_and_rollup.m`, `test_ns2_hvdc_exergy_parity.m`, `test_ns3_5region_ge_parity.m`, `test_ns4_ledgers_surrogate_explorers.m`, `test_spatial_suite_reentrancy.m`, `test_spec_doc_parity.m`, `test_finland_profiles.m`, `test_endogenous_spatial_ge.m`, `test_wave4_platform_contracts.m`, `test_thirlwall_bop_ledger.m`, `test_resilience_shock_spec.m`, `test_resilience_ledgers.m`, `test_resilience_suite_and_plots.m`, `test_wellbeing_projection_spec.m`, `test_wellbeing_projection_ledger.m`, `test_wellbeing_spatial_rollup.m`, `test_policy_wellbeing_bridge.m`, `test_policy_wellbeing_comparison_ledger.m`, `test_plot_policy_wellbeing_vs_silos.m`, and `test_finland_wellbeing_twin.m`)

---

## 3. Setting Up Your Workbench Manually

Initialize your MATLAB (CUDA GPU or CPU-only / MATLAB Online) or GNU Octave session from the repository root with `Ensure_Workbench_Initialized` (or `setup_igw_paths()` + `Configure_Model_Params`):

    clear; clc; close all;
    setup_igw_paths();

    % Single-call 4-tier parameter + optional Octave RAMDisk worker-pool bootstrap:
    Params = struct( ...
        'Profile_Name',       'NZ_Dunedin1972', ... % Or 'NZ_GUiNZ2009', 'FI_FBC1987', 'FI_Peruskoulu1967'
        'Rollout_Mode',       'TeKahuiWaka',    ... % 'TeKahuiWaka', 'SingleShot', or 'Frictionless_Textbook'
        'Contingency_Policy', 'contingent_armada', ...
        'dt',                 3, ...
        'n_z_pts',            7);
    [Params, Regions] = Ensure_Workbench_Initialized(Params, struct('RequireWorkerPool', true));
    OutputDir = Resolve_IGW_OutputDir('', Params.Profile_ID);

    % Inspect active hardware backend ('matlab_cuda', 'matlab_cpu', or 'octave_pool')
    Backend = Resolve_Compute_Backend();

### Composing Custom Policy Counterfactuals (`Compose_Policy_Bundle.m`)
Every ongoing institutional commitment in `profiles/<Profile_ID>/policies/commitment_catalog.csv` (`C01`–`C90`: Block A `C01`–`C11` Announced, Block B `C21`–`C31` Unannounced/Urgency, Block C `C41` Behavioral, Block D `C51` Climate/`NDC`, Block E `C71`–`C78` Constructive `SS1`/`SS2`) uses signed Convention-2 dials (`u > 0` strengthens/expands; `u < 0` retrenches/defers; tax/visa/expensing/defence dials `C06..C08, C31 > 0` enact expansion) and outputs `Meta.Net_Mig_Pct_vs_LTFM`:

    setup_igw_paths();
    P0  = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
    [P_Base, pi_Base] = Compose_Policy_Bundle(P0, struct(), 'baseline_2023');

    % Compose named bundles ('announced_only', 'unannounced_only', 'coalition_2026', 'road_not_taken') or signed sets:
    % Note: C11 isolates domestic EV feebate repeal; C51 adds offshore Paris NDC / CBAM when Opts.Enable_NDC = true.
    [P_Mix, pi_Mix, Meta] = Compose_Policy_Bundle(P_Base, pi_Base, ...
        {'unannounced_only', 'civic_commons_expansion_doc1e'});
    [P_NDC, pi_NDC] = Compose_Policy_Bundle(P_Base, pi_Base, 'coalition_2026', struct('Enable_NDC', true));

    % For interactive exploration & CSV downloads, prefer opening docs/igwelfare_policy_mirage_explorer.html.
    % To regenerate the 3 canonical Document 3 PNGs (or render a specific signed CLI set on demand):
    Plot_LTFM_Coalition_Shock_Mirage('all');                         % Canonical Multipliers + 4-Wedge Bridge PNGs
    Plot_LTFM_Coalition_Shock_Mirage('lenses');                      % Canonical Accounting Translator PNG
    Plot_LTFM_Coalition_Shock_Mirage('announced, +c26, +c29, +c71'); % On-demand mixed Shock + Reform/SS1 set
    Plot_LTFM_Coalition_Shock_Mirage('ss2, harv15');                 % Option B SS2 across harv15 / harv20 / harv25
    Plot_LTFM_Coalition_Shock_Mirage('+c21, +c22, pilot6');          % Sustained vs. 6-Yr Pilot & Pull (pilot6 / pilot3)

    % Or run the full 5D solved composition & additionality suite:
    run(which('Run_Policy_Composition_Suite.m'));

    % Run the 5-Sector SOE, Exergy, Atkinson-Waring, Public-Asset Stewardship & Trim-Tab suite
    % (default Params.Enable_NDC = false isolates domestic exergy & fossil-FX; set true to export Paris NDC CSV):
    run(which('Run_Phase2_5Sector_Suite.m'));
    Params_NDC = Configure_Model_Params(struct('Enable_NDC', true)); % Optional: include Paris NDC1/NDC2 & CBAM ledger
    NDCOut     = Compute_NDC_Compliance_Ledger(Params_NDC, struct('Verbose', true));
    Plot_HelmPhysics_TrimTabs_And_CounterSteering(Configure_Model_Params());

    % Run the Document 1F Five-Assembly Clearinghouse & 5-Risk Contingency Stress-Test suite:
    run(which('Run_Contingency_Suite.m'));

### Running the Reentrant Spatial Suite & Two-Stage Verification Driver
`Run_IGW_Spatial_Suite(SuiteOpts)` executes strictly inside an isolated function workspace (zero `clearvars`, zero `clc`, zero global `close all`), restores `DefaultFigureVisible` and `IGW_OUTPUT_DIR` automatically via `onCleanup`, and stages an atomic handle-free `IGW_Spatial_Complete_Results.mat` checkpoint:

    setup_igw_paths();

    % Run a profile with custom SuiteOpts (or shorthand Run_IGW_Spatial_Suite('NZ_GUiNZ2009')):
    SuiteOut = Run_IGW_Spatial_Suite(struct( ...
        'Profile_Name',       'NZ_GUiNZ2009', ...
        'Rollout_Mode',       'SingleShot', ...
        'Contingency_Policy', 'fixed_calendar_2050', ...
        'dt',                 3, ...
        'Use_Saved_Cache',              true, ...
        'Enable_Resilience',            false, ... % Default false (0-ULP isolation); set true for Tables 37-41 & Doc 1G PNGs
        'Enable_Tier3_Cascades',        true,  ... % Set false to isolate Zero-Tier-3 direct slack-gated floor
        'Enable_Bellman_Tail_Feedback', false, ... % Set true to export Table 41 1.0x VFI precautionary tail check
        'Headless_Batch',               true));

    % Canonical two-stage verification (107/107 tests) + multi-profile referee ledger regeneration:
    Summary = Run_MATLAB_Test_And_Regen();
    Summary = Run_MATLAB_Test_And_Regen(struct('SkipSpatialSuite', true)); % Fast tests + Tables 27-36 plots

    % Read-only 1+3+1 Five-Ring Policy-to-Wellbeing Bridge & A3 Tomography Slides (Tables 44-44C, NZ & FI Twins):
    WB_Pair = Project_Policy_To_Wellbeing('NZ_Dunedin1972', '+C32 +C29', struct('Evaluate_Pair_Synergy', true));
    Plot_Wellbeing_Tomography_Summary('NZ_Dunedin1972', struct('Write_CSV', true));
    Plot_Policy_Wellbeing_Vs_Silos('NZ_Dunedin1972', struct('Write_CSV', true));
    Plot_Wellbeing_Tomography_Summary('FI_FBC1987', struct('Write_CSV', true));
    Plot_Policy_Wellbeing_Vs_Silos('FI_FBC1987', struct('Write_CSV', true));

---

## 4. Invoking GNU Octave & MATLAB: Dos and Don'ts

The repository root includes both **`.octaverc`** (for GNU Octave) and **`startup.m`** (for MATLAB), which automatically invoke `setup_igw_paths()`—adding all `src/**`, `pipelines/`, and `plots/` directories, loading `VFIToolkit-matlab` and `VFIToolkit-octave` shims, and configuring safe graphics defaults before your first command runs.

### Recommended Invocations (From Repo Root)
* **Interactive GNU Octave Terminal (with `qt` offscreen plotting support):**
      octave --no-gui
* **Batch / One-Liner GNU Octave Execution:**
      octave --no-gui --eval "Run_IGW_Spatial_Suite(struct('Profile_Name','NZ_Dunedin1972','Headless_Batch',true));"
      octave --no-gui --eval "Run_MATLAB_Test_And_Regen(struct('SkipSpatialSuite',true));"
      octave --no-gui --eval "Plot_ActuarialContinuationValuation([], struct('Profile_Name','NZ_GUiNZ2009'), 'National');"
* **Pure Compute-Only CLI (no Qt library overhead when no plots are exported):**
      octave-cli
* **Batch MATLAB Execution:**
      matlab -batch "Run_IGW_Spatial_Suite(struct('Profile_Name','NZ_Dunedin1972','Headless_Batch',true));"
      matlab -batch "Run_MATLAB_Test_And_Regen();"

### Critical Don'ts
1. **Do NOT pass `--norc` or `-f` to Octave without calling `setup_igw_paths()`:** Passing `--norc` suppresses `.octaverc`, leaving `src/**` and `VFIToolkit_Octave_Setup` unloaded unless your `--eval` string starts with `setup_igw_paths(true);`.
2. **Do NOT set `graphics_toolkit('gnuplot')` in Octave:** Octave 11's `gnuplot` backend cannot render modern `hggroup` primitives (`xline`, translucent `fill` bands) inside legends. Leave graphics on `'qt'` or `'fltk'` as configured by `setup_igw_paths()`.
3. **Do NOT scatter manual `OCTAVE_VERSION`, `gpuDeviceCount`, or `fltk` checks in model, config, or plotting code:** Place platform I/O helpers in `src/utils/` (`Resolve_Compute_Backend()`, `IGW_Save_Cache()`), and route figure visibility, grouped bar tick rotation, and PNG export through `IGW_UI_Style` (`'headless_vis'`, `'legend_alpha'`, `'bar_xticks'`, and `'export_png'`) so angled tick labels and wide figure aspect ratios render identically across MATLAB HG2, Octave Qt, and Octave FLTK (`test_wave4_platform_contracts` enforces this boundary automatically).
4. **Do NOT hardcode relative paths like `run('Solve_IGW_Baseline_SteadyState.m')` when calling across subfolders:** Use `run(which('Solve_IGW_Baseline_SteadyState.m'))` so both MATLAB and GNU Octave resolve pipeline scripts cleanly from any working directory.
5. **Do NOT invoke `run(which('run_all_tests.m'))`:** `setup_igw_paths()` intentionally excludes `tests/` from the runtime search path; invoke `run('tests/run_all_tests.m')` (full `145/145` default) or `cd tests; run_all_tests('exit', 'pr')` (`IGW_TEST_TIER` in `{'full', 'pr', 'docs'}`) from the repository root, and run `python3 scripts/audit_doc_references.py` + `python3 scripts/validate_data_dictionary.py` + full `145/145` tests locally before opening or merging a PR (cloud PR VMs use `IGW_TEST_TIER=pr` or `docs` with `IGW_OCTAVE_WORKERS=4` and `IGW_CI_EXPORT_DPI=96`, while `push` to `main` and self-hosted runners execute `full`).
6. **Prefer reentrant `Run_IGW_Spatial_Suite(SuiteOpts)` or `Run_MATLAB_Test_And_Regen(Opts)` when looping across multiple profiles:** `Run_IGW_Spatial_Suite(SuiteOpts)` isolates workspace state and restores `IGW_OUTPUT_DIR` automatically (`test_spatial_suite_reentrancy.m`). Only clear caller state (`clear Params OutputDir Regions; if isappdata(0, 'IGW_OUTPUT_DIR'), rmappdata(0, 'IGW_OUTPUT_DIR'); end`) when manually invoking low-level step scripts (`Solve_IGW_*.m`) directly in the base workspace.

### Parallel Multi-Worker Test Execution (`scripts/run_tests_parallel.py`)

Running suites serially via `run_all_tests` executes inside a single interpreter process, leaving additional CPU cores idle—particularly under headless GNU Octave, where single-threaded execution across the `pr` tier typically takes 25–30 minutes.

Use [scripts/run_tests_parallel.py](scripts/run_tests_parallel.py) to dispatch the canonical tiers defined in [tests/run_all_tests.m](tests/run_all_tests.m) (`pr`, `soak`, `docs`, and `full`) across isolated worker processes using **Longest-Processing-Time-first (LPT)** scheduling:

* **Canonical tier parity (`tests/run_all_tests.m`):** Parses `fullOnlySoakNames` and `docsTierNames` directly from `tests/run_all_tests.m` so `--tier pr`, `--tier soak`, `--tier docs`, and `--tier full` stay locked to `test_wave4_platform_contracts.m` without duplicate test lists.
* **LPT multi-worker dispatch (`t = 0` heavy-suite launch):** Launches the longest multi-solve 5D Bellman and spatial hysteresis suites (`test_fg3b`, `test_se2`, `test_h3`, `test_fg4`, `test_h2c`, `test_se1`, `test_mirror_hero_suite`) on dedicated workers at `t = 0` while sibling workers clear fast contract gates in parallel.
* **Single-thread BLAS/OpenMP worker pinning:** Pins `OMP_NUM_THREADS`, `OPENBLAS_NUM_THREADS`, `MKL_NUM_THREADS`, `VECLIB_MAXIMUM_THREADS`, and `BLIS_NUM_THREADS` (plus `maxNumCompThreads` in MATLAB) to `1` per worker by default to prevent thread-pool oversubscription.
* **MATLAB startup amortization (`--pack-fast-below`):** Runs one process per suite on GNU Octave (`0.0s` default) and packs fast suites (`8.0s` threshold default) into balanced `matlab -batch` worker batches while keeping heavy suites isolated one-per-worker.
* **Per-worker scratch isolation & golden-master protection:** Assigns each worker a private temporary `TMPDIR` (removed on exit) and checks `git status --porcelain -- tests/output` before and after the run so any accidental mutation of `tests/output/` golden-master fixtures fails immediately.
* **Adaptive timing cache:** Saves measured per-suite durations to `~/.cache/igwelfare/test_timings_<runtime>.json` so subsequent runs refine LPT ordering for the local host.

| Flag | Default | Purpose |
| :--- | :--- | :--- |
| `--runtime {octave,matlab}` | `octave` | Selects headless GNU Octave (`octave --no-gui --quiet`) or MATLAB (`matlab -batch`). |
| `--tier {pr,soak,docs,full,all}` | `pr` | Selects PR gate (`pr`), `fullOnlySoakNames` (`soak`), `docsTierNames` (`docs`), or full inventory (`full`/`all`). |
| `-j`, `--workers <N>` | Auto (`<=12` macOS, `<=24` Linux/Win) | Concurrent worker processes (reserves 2 cores on macOS; uses half logical SMT threads on Linux/Windows). |
| `--threads-per-worker <T>` | `1` | BLAS/OpenMP/MATLAB compute threads allocated per worker process. |
| `-k`, `--filter <REGEX>` | *(all in tier)* | Case-insensitive substring or regex filter on test stem names. |
| `--pack-fast-below <SEC>` | `0.0` (Octave) / `8.0` (MATLAB) | Packs suites faster than `<SEC>` seconds into multi-test worker batches. |
| `--timeout <SEC>` | `900` (`pr`/`docs`) / `3600` (`soak`/`full`) | Per-worker task timeout before process-group termination. |
| `--bin <PATH>` | Auto-discovered | Explicit path to `octave` or `matlab` binary (`PATH` or `/Applications/MATLAB_R*.app`). |
| `--fail-fast` | Off | Stops launching queued worker tasks after the first test failure. |
| `--dry-run` | Off | Prints live tier counts and top LPT dispatch tasks without launching workers. |

**Common Workstation & Compute-Node Invocations (from repository root):**

```bash
# Preview live tier counts (full / pr / soak / docs) and LPT dispatch order
python3 scripts/run_tests_parallel.py --dry-run

# Fast 2-suite documentation/monograph parity gate
python3 scripts/run_tests_parallel.py --tier docs

# Targeted parallel smoke check on specific contract suites
python3 scripts/run_tests_parallel.py -k "cr1|spatial_slack_spec|se1|se2|se3|wave4"

# Full pr-tier regression run on GNU Octave
python3 scripts/run_tests_parallel.py --runtime octave --tier pr

# Full pr-tier regression run on headless MATLAB (packs fast <8s tests into batches)
python3 scripts/run_tests_parallel.py --runtime matlab --tier pr -j 8

# Full inventory (pr + 18 soak suites) on a high-core Linux compute node (e.g. 32-core Ryzen)
python3 scripts/run_tests_parallel.py --runtime octave --tier full -j 24
```


### 5-Sector Capacity, Utilization Bottlenecks, & Topkis Synergy Audit
- **Ledger:** `Out = Compute_Sector_Load_And_Synergy_Ledger('NZ_Dunedin1972', struct('Verbose', true));`
- **Figure:** `P = Plot_Sector_Load_And_Synergy('NZ_Dunedin1972');` (exports `Fig_Sector_Load_And_Synergy_*.png`)
- **Unit Test:** `octave --no-gui --eval "addpath('tests'); test_sector_load_and_synergy;"`

### Spatially Pinned 5x5 Resilience Slack & Shadow Bellman Exception (`Tables 43B–43C`)

The spatially pinned `5x5` slack matrix (`Rural_North`, `Rural_South`, `Small`, `Large`, `Auckland` x `S1`–`S5`) runs automatically inside `Compute_Historical_Shock_Validation_Ledger` (`Table 43B`), while the clone-isolated 5D Bellman exception overlay (`Table 43C`) stays `'off'` by default so mainstream steady states and caches remain `0-ULP` untouched:

```matlab
% 1. Default fast run (Tables 43 & 43B with Mirage 3 + Phi_5(5) fiscal-federalism sweep; zero VFI cost):
Out = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972', ...
    struct('Spatial_Mode', '5reg', 'Write_CSV', true));

% 2. Test devolved stand-alone local fiscal regime (Phi_5 = 0.25) vs SS1 national grants (Phi_5 = 1.00):
SL_Loc = Compute_Spatial_Slack_And_Mirage_Ledger('NZ_Dunedin1972', ...
    struct('Spatial_Mode', '5reg', 'Phi5_S5_Mode', 'Local_StandAlone'));

% 3. Opt-in clone-isolated 5D Bellman exception on envelope-breaching events (Table 43C):
Out_Exc = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972', ...
    struct('Spatial_Mode', '5reg', 'Bellman_Exception_Mode', 'on_breach', 'Write_CSV', true));

% 4. Render 4-panel A3 Spatial Pooling Mirage dashboard (Fig_Doc1G_Spatial_Pooling_Mirage_*.png):
Plot_Doc1G_Spatial_Pooling_Mirage('NZ_Dunedin1972');
```

### Horizon-2 Opt-In Spatial Feedbacks & Epistemic Content Stamps (`Table 43D`)

All three Horizon-2 feedback channels default to `false` (`0-ULP` baseline invariance across `Tables 1–43C` and `1.0x` `[61, 7, 9, 7]` Kronecker preservation) and attach an `Epistemic_Content` struct (`E1` / `E2` / `E3`) for downstream plot/explorer badges:

```matlab
% 1. Statutory non-water council rates cap & Three-Waters / Vesihuolto carve-out sidecar (0 VFI cost):
L_Cap = Compute_Local_Rates_And_Infra_Dividend_Ledger('NZ_Dunedin1972', ...
    struct('Spatial_Mode', '5reg', 'Enable_Rates_Cap_Sidecar', true, 'Emergency_Phi5_Mode', 'Local_StandAlone'));
disp(L_Cap.Rates_Cap_Sidecar.Epistemic_Content);

% 2. Absorbing hazard-zone collateral Markov factor z_haz in {0, 1} (2.0x Kronecker overlay):
Out_H2A = Eval_Spatial_Bellman_Exception('NZ_Dunedin1972', ...
    struct('Grid_Mode', 'compact', 'Exception_Scope', 'on_breach', 'Enable_Insurance_Retreat_Overlay', true));
disp(Out_H2A.Insurance_Retreat_Overlay.Table43C_Insurance_Retreat);

% 3. Coupled Dixit-Pindyck firm exit & Gumbel demographic hysteresis fixed point (Table 43D):
Out_H2C = Eval_Spatial_Bellman_Exception('NZ_Dunedin1972', ...
    struct('Grid_Mode', 'compact', 'Exception_Scope', 'on_breach', 'Enable_Coupled_Hysteresis', true));
disp(Out_H2C.Coupled_Hysteresis.Table43D);
disp(Out_H2C.Coupled_Hysteresis.Epistemic_Content);
```

---

## 5. Master Enable-Flag Reference (Defaults, Combinations, and Cache Scope)

All `Enable_*` switches follow the repository's **Epistemic Tier Isolation** contract: downstream tomography, satellite ledgers, and Horizon-2 exception feedbacks default to `false` (or read-only) so baseline `SS0` solutions and `Tables 1–43C` remain `0-ULP` invariant unless explicitly opted in.

### 5.1 Four-Ring Tomography (`1 + 3 + 1`) & `SDG` Feedback Flags

| Flag | Default | Primary Entrypoint(s) | Behavior & Cache-Hash Scope (`Get_ModelConfigHash.m`) |
| :--- | :---: | :--- | :--- |
| **`Enable_Time`** / **`Enable_Nature`** / **`Enable_Innovation`** | `true` *(fallback: `Params.Enable_*_Ledger`)* | `Project_FourRing_Tomography`, `Project_Policy_To_Wellbeing`, `Compose_Policy_Bundle` | Toggle read-only downstream Ring 2 (`Time`), Ring 3 (`Nature`), and Ring 4 (`Innovation`) projections. Setting a ring `false` masks its channels and cross-ring co-production terms (e.g., `H_TN = 0` when `Enable_Time = false`). |
| **`Enable_Tomography_Feedback`** | `false` | `Compose_Policy_Bundle`, `Project_FourRing_Tomography`, `Project_Policy_To_Wellbeing` | **Master umbrella** promoting Rings 2–4 from read-only downstream telemetry into active VFI/GE feedback. `SS0_*` cache hash stays invariant; `SSReform_*` and `Trans_*` hashes separate `false` vs. `true`. |
| **`Enable_Time_Feedback`** / **`Enable_Nature_Feedback`** / **`Enable_Innovation_Feedback`** | Inherits `Enable_Tomography_Feedback` (`false`) | `Compose_Policy_Bundle`, `Project_FourRing_Tomography` | Per-ring active GE feedback gates. Each can override `Enable_Tomography_Feedback` independently. Invariant on `SS0_*`; separates `SSReform_*` and `Trans_*` cache hashes. |
| **`Enable_SDG_Feedback`** | `false` | `Apply_Policy_Regime`, `Compose_Policy_Bundle`, `Project_Policy_To_Wellbeing` | Activates `UN SDG` / `BODE3` capability feedback inside `Apply_Policy_Regime` (e.g., lowering working-age `delta_hc` with strict zero-double-counting on standalone `-C05`/`-C24`). Invariant on `SS0_*`; separates `SSReform_*` and `Trans_*` hashes. |

### 5.2 Core Policy Regime, Sectoral, & External-Closure Flags

| Flag | Default | Primary Entrypoint(s) | Behavior & Isolation Contract |
| :--- | :---: | :--- | :--- |
| **`Enable_SS2_Phase`** | `false` | `Default_Reform_Phase_Specs`, `Compute_Spatial_Welfare_Decomposition` | Appends the `SS2` Phase-2 generational harvest regime to `Reform_Phase_Specs` alongside `SS0 -> SS1`. |
| **`Enable_Arts_Civic`** | `false` *(set `true` by civic bundles)* | `Apply_Policy_Regime`, `Compose_Policy_Bundle`, `Compute_Synergy_And_Mirror_Ledger` | Activates Document 1E Arts & Civic (`6` Pro-Social Pillars / *Joiner Passport*) gearing (`u_civic = 1.0`). |
| **`Enable_Duopoly_Kai`** | `false` | `Apply_Policy_Regime`, `Describe_Params_Provenance` | Activates grocery duopoly / *Ka Ora, Ka Ako* (`C26`) wedge in `Apply_Policy_Regime`. |
| **`Enable_Exergy_Cap`** | `true` *(when unset in `Compute_Synergy_And_Mirror_Ledger`)* | `Compute_Synergy_And_Mirror_Ledger` | Toggles the biophysical Hatched Exergy Cap wedge (`false` zeroes `Pos_Exergy_Hatched_Kh_CE`). |
| **`Enable_NDC`** | `false` | `Compute_5Sector_Exergy_Equilibrium`, `Compose_Policy_Bundle`, `Compute_Spatial_Transition_Path`, `Compute_Helm_TrimTab_Ledger`, `Compute_Thirlwall_BoP_Ledger`, `Project_FourRing_Tomography`, `Project_Policy_To_Wellbeing` | Opt-in Paris `NDC1`/`NDC2` offshore mitigation & `CBAM` ledger (`C51`). Default `false` keeps `C11` (EV feebate) and baseline electrification focused on domestic exergy and fossil-FX resilience. |
| **`Enable_Thirlwall_Closure`** | `false` | `Compute_5Sector_Exergy_Equilibrium`, `Compute_Thirlwall_BoP_Ledger`, `Compute_Sector_Load_And_Synergy_Ledger` | Switches the 5-sector SOE solver from open-loop trade accounting (`0-ULP` baseline parity) to closed-loop Harrod–Thirlwall BoP growth-ceiling closure (`g_B`, `RER`, `NFA`, `r_Sovereign`). |
| **`Enable_Contingent_Stabilizers`** | `false` | `Compute_5Sector_Exergy_Equilibrium`, `Compute_Contract_Shock_Sensitivity_Ledger` | Activates Citizens' Assembly (`K01`–`K15`) `AMBER` state-contingent stabilizers under exogenous SOE shocks (`ExogShocks`). |
| **`Enable_E3_MNE_ProfitShifting`** | `false` | `Compute_4Sector_FlowOfFunds_Ledger` | Opt-in `[E3]` multinational profit-shifting sensitivity overlay inside the quadruple-entry 4-sector `SFC` ledger (`Table 46`). |
| **`Spatial_GE_Mode`** *(string)* | `'Dynamic'` | `Compute_Spatial_Transition_Path` | Switches between `'Dynamic'` (unconditional forward Guvenen + backward Hirano–Toda Euler + causal Two-Key MIT branching) and `'QuasiStatic'` (year-by-year static equilibrium on the same cell-averaged schedule) for transition overstatement audits. |
| **`Couple_Demog_MPL`** | `false` | `Compute_Spatial_Transition_Path`, `Solve_IGW_Transition_Path` | Opt-in transitional demographic MPL labor-dilution feedback (`FactorPath.L_rel_TxN = s_HH_path / s_HH_0`) inside `Solve_Spatial_GE_Transition.m`. |
| **`Enable_Educator_Supply_Wedge`** | `false` | `Eval_Educator_Workforce_Operator`, `Apply_Policy_Regime`, `Compose_Policy_Bundle`, `Compute_Gender_Policy_Sweep_Ledger` | Activates the upstream dimension-free Issue #73 Educator Workforce & *Kaiako* after-housing-cost (`AHC`) supply wedge mapping teacher pay scales (`C09`, `C71`, `C72`), `Pupil_Cohort_Mass_Vec`, and site overhead onto regional `G_ece_stage1` and `G_ece_stage2` (`0-ULP` collapse when `false`). |
| **`Enable_Lifecycle_Internal_Migration`** | `false` | `Solve_VFI_PhaseSplit`, `Apply_PhaseSeam_Migration_VFI`, `Precompute_HH_StationaryCache`, `PushForward_HH_Dist`, `Build_IntergenTransitionMatrix`, `Compute_Migration_Disruption_Ledger` | Activates Tier-1 `dt`-invariant N-seam (`PreParenting`, `Midlife`, optional `EmptyNest`, dynamic `Retirement`) housing-liquidation Gumbel internal migration and sparse age-outer forward cohort mixing (`0-ULP` baseline parity when `false`). |
| **`Enable_Newcomer_Whanau_Ramp`** | `false` | `Solve_VFI_PhaseSplit`, `Precompute_HH_StationaryCache`, `PushForward_HH_Dist`, `Compute_Migration_Disruption_Ledger` | Promotes internal migration to Tier-2 `Anchored`/`Newcomer` permanent-type tracking so inter-regional movers forfeit local `K_whanau` social capital upon arrival and rebuild it via the YAML-calibrated integration hazard (`0-ULP` inactive when `Enable_Lifecycle_Internal_Migration = false`). |
| **`Enable_OE_Return_Migration`** | `false` | `PushForward_HH_Dist`, `Build_IntergenTransitionMatrix`, `Compute_Migration_Disruption_Ledger` | Tracks cumulative Age-20 `Launch` diaspora mass (`Abroad`) and injects onshore overseas-experience (`OE`) return hazards across active working-age seams (`0-ULP` inactive when `false`). |
| **`Enable_Gender_PType`** | `false` | `Solve_VFI_PhaseSplit`, `Precompute_HH_StationaryCache`, `PushForward_HH_Dist`, `Build_IntergenTransitionMatrix`, `Eval_Educator_Workforce_Operator`, `Compute_Spatial_Welfare_Decomposition`, `Compute_Gender_Wellbeing_Telemetry`, `Compute_Migration_Disruption_Ledger`, `Compute_Gender_Policy_Sweep_Ledger` | Master Pattern C gender gate expanding household permanent types from `N_reg` (`HH_<Reg>`) to `2 * N_reg` (`HH_<Reg>_F`, `HH_<Reg>_M`; or `4 * N_reg` with `Enable_Newcomer_Whanau_Ramp`), activating Two-Stage Predictor-Corrector GE (`GenderCollapsePhases = [1, 2]` -> `[]`), the Issue #73 Gender Baumol `w_outside(r)` educator hook, and read-only gendered 2W CEW, KiwiSaver, unpaid care-time, and migration `Push`/`Pull` telemetry (`0-ULP` baseline identity when `false`). |

### 5.3 Resilience, Shock Cascades, & Horizon-2 Spatial Feedback Flags (`Tables 37–43D`)

| Flag | Default | Primary Entrypoint(s) | Behavior & Schema Guard |
| :--- | :---: | :--- | :--- |
| **`Enable_Resilience`** | `false` (`Run_IGW_Spatial_Suite`); `true` (standalone resilience ledgers) | `Run_IGW_Spatial_Suite`, `Compute_Resilience_Slack_And_SDG_Ledger`, `Compute_Shock_Cascade_And_Ratchet_Ledger`, `Compute_Historical_Shock_Validation_Ledger`, `Compute_Spatial_Slack_And_Mirage_Ledger` | Master resilience slack-gate switch. When `false`, queueing-pole gates lock to `M_k = 1.0`, cascade spectral radius `Gamma = 0`, and Bellman drift `= 0` at `0-ULP`. YAML schema requires `Enable_Resilience_Default`. |
| **`Enable_Tier3_Cascades`** | `true` *(when resilience is active)* | `Run_IGW_Spatial_Suite`, all resilience & spatial hysteresis ledgers | Toggles Tier-3 cross-stock cascade propagation (`Gamma`). Setting `false` isolates the **`Zero-Tier-3`** (`E1+E2`) direct slack-gated evidentiary floor. YAML schema requires `Enable_Tier3_Cascades_Default`. |
| **`Enable_Bellman_Tail_Feedback`** | `false` (`Run_IGW_Spatial_Suite`); `true` (standalone tail/exception solvers) | `Run_IGW_Spatial_Suite`, `Eval_Resilience_Bellman_Tail_Check`, `Eval_Spatial_Bellman_Exception`, `Solve_Spatial_Hysteresis_FixedPoint` | Ex-ante `1.0x`-Kronecker (`[61, 7, 9, 7]`) 5D Bellman left-tail hazard overlay (`Tables 41, 43C, 43D`). Setting `false` forces `p = 0` (`Pi_z(0) == Pi_z0`, `0-ULP` wedges). |
| **`Enable_Live_Exergy_Chokepoint`** | `false` (`Historical`/`Spatial_Slack`); `true` (`Hysteresis`/`Mandate_Scorecard`) | `Compute_Historical_Shock_Validation_Ledger`, `Compute_Spatial_Slack_And_Mirage_Ledger`, `Solve_Spatial_Hysteresis_FixedPoint`, `Compute_Fiduciary_Mandate_Scorecard` | Couples live 2-node HVDC / datacenter exergy chokepoint pressure (`phi_DC_N`, `phi_DC_S`; Seam 5b) into shock validation and spatial hysteresis. Default `false` preserves `0-ULP` `Table 43` invariance. |
| **`Enable_Rates_Cap_Sidecar`** | `false` *(YAML guard: `Enable_Rates_Cap_Default = false`)* | `Compute_Local_Rates_And_Infra_Dividend_Ledger` | Activates statutory non-water council rates cap & uncapped Three-Waters / *Vesihuolto* fee carve-out sidecar (`0-ULP` invariance on base `LocalRates_*`). |
| **`Enable_TwoPrice_CGPI_Wedge`** | `false` (`Rates_Cap_Sidecar`); `true` (`Fiduciary_Mandate_Scorecard`) | `Compute_Statutory_Rates_Cap_Sidecar`, `Compute_Fiduciary_Mandate_Scorecard` | Opt-in two-price civil-construction (`CGPI`) vs. `CPI` wedge inside the statutory rates-cap sidecar (`0-ULP` parity with single-deflator sidecar when `false`). |
| **`Enable_Insurance_Retreat_Overlay`** | `false` *(YAML guard: `Enable_Insurance_Retreat_Default = false`)* | `Build_Resilience_VFI_Grids5D`, `Eval_Spatial_Bellman_Exception`, `Solve_Spatial_Hysteresis_FixedPoint` | Augments exogenous `z` with an absorbing hazard-zone collateral state `z_haz in {0, 1}` (`2.0x` Kronecker grid, `Pi_haz(2,1) = 0`). |
| **`Enable_Coupled_Hysteresis`** | `false` *(YAML guard: `Enable_Coupled_Hysteresis_Default = false`)* | `Eval_Spatial_Bellman_Exception` | Activates Anderson-accelerated coupled Dixit–Pindyck firm exit + commercial tax-base denominator `1/D_base` + `5x6` Gumbel demographic hollowing fixed point (`Table 43D`). |
| **`Enable_Rates_Cap_In_Hysteresis`** | `true` *(inside `Solve_Spatial_Hysteresis_FixedPoint`)* | `Solve_Spatial_Hysteresis_FixedPoint` | Couples the statutory rates-cap sidecar inside the spatial hysteresis fixed-point loop; set `false` for pure ablation. |

| **`Enable_Transit250m_GE_Feedback`** | `false` *(YAML guard: `enable_transit250m_ge_feedback_default = false`)* | `Solve_Spatial_GE_Transition`, `Solve_Spatial_GE_Loop`, `Apply_Transit250m_Household_Feedback`, `Compute_Spatial_Transition_Path`, `Compute_UN31_Transition_Trajectory`, `Resolve_Live_Exergy_Chokepoint_Coupling` | Routes `sat_transit_250m_share` accessible-land expansion into Hirano–Toda `Q_stat`, Ring-2 freed commute/chauffeur `L_rel`, agglomeration `K_pub_rel`, household `Params.ebar_energy`, and `H5` imported-fuel relief (`0-ULP` baseline parity when `false`). |
| **`Enable_GenderGap_GE_Feedback`** | `false` *(YAML guard: `enable_gendergap_ge_feedback_default = false`)* | `Solve_Spatial_GE_Transition`, `Solve_Spatial_GE_Loop`, `Apply_Transit250m_Household_Feedback`, `Compute_Spatial_Transition_Path`, `Compute_UN31_Transition_Trajectory` | Routes `sat_gender_pay_gap` care-penalty compression into female `L_rel`, occupational/`S3` parity into `Emig_Rate_Path` and `S3` slack, and directional `C25`/`C09` upfront `OPEX -> Debt -> r_sov_spread` (`0-ULP` baseline parity when `false`). |
| **`Enable_ParetoTaxBase_Audit`** | `false` *(YAML guard: `enable_pareto_taxbase_audit_default = false`)* | `Compute_Satellite_Spatial_GE_Comparison_Ledger` | Evaluates top-1% Pareto trust-shield leakage and passive-land vs. Guvenen `a_f_grid` `z_h` equity rotation against `Tables 30–31` without entering newborn `% CE` utility weights (`0-ULP` invariance on `Omega_reinv`). |

### 5.4 Combination & Precedence Rules

1. **Tomography Umbrella & Auto-Activation (`Compose_Policy_Bundle.m`):** `Opts` overrides `Params`, which overrides the default. Setting `Enable_Tomography_Feedback = true` sets the default of `Enable_Time_Feedback`, `Enable_Nature_Feedback`, and `Enable_Innovation_Feedback` to `true`, though any individual ring feedback flag can still be explicitly set `false` to run partial-ring feedback. Turning any `Enable_<Ring>_Feedback = true` automatically forces its read-only ring projection `Enable_<Ring>` to `true` (`en_ring = Enable_<Ring> || fb_ring`).
2. **Resilience Master Gate (`Enable_Resilience` -> `Enable_Tier3_Cascades` & `Enable_Bellman_Tail_Feedback`):** Setting `Enable_Resilience = false` overrides downstream resilience effects—locking `M_k = 1.0`, zeroing `Gamma`, and suppressing `ResilienceOut` in `Run_IGW_Spatial_Suite`. To audit the `Zero-Tier-3` (`E1+E2`) direct floor, pass `Enable_Resilience = true, Enable_Tier3_Cascades = false`.
3. **Joint Horizon-2 Spatial Overlays:** Passing `Enable_Coupled_Hysteresis = true` to `Eval_Spatial_Bellman_Exception` runs the coupled Dixit–Pindyck hysteresis fixed point together with the statutory rates-cap sidecar (`Enable_Rates_Cap_In_Hysteresis = true` by default) on the `1.0x` Kronecker grid; adding `Enable_Insurance_Retreat_Overlay = true` promotes the same coupled fixed point onto the `2.0x` absorbing `z_haz` Kronecker grid.
4. **Orthogonal Satellites:** `Enable_NDC`, `Enable_Thirlwall_Closure`, `Enable_SDG_Feedback`, `Enable_Tomography_Feedback`, and `Enable_E3_MNE_ProfitShifting` are mutually orthogonal—any subset can be combined without cross-mutating `SS0_*` baseline caches (`Get_ModelConfigHash.m`).
5. **Downstream Satellite Spatial GE Feedbacks (`Enable_Transit250m_GE_Feedback` & `Enable_GenderGap_GE_Feedback`):** Both flags default to `false` (`0-ULP` parity with read-only downstream satellite projections) and compose multiplicatively on `L_rel_eff_TxN` when enabled together (`Joint_Satellite_GE_ON` in `Compute_Satellite_Spatial_GE_Comparison_Ledger.m`), while keeping Two-Key `MIT` pre-unlock causality (`0.00e+00` pre-branch diff) intact.
6. **Pattern C Gender `PType`, Educator Supply Wedge, & N-Seam Lifecycle Migration Composition (`Waves M0–G4`):** `Enable_Gender_PType`, `Enable_Educator_Supply_Wedge`, and `Enable_Lifecycle_Internal_Migration` compose orthogonally on the unchanged 5D `(a, h, theta_c, z, j)` Bellman grid (zero kernel signature changes). When `Enable_Gender_PType = true` and `Enable_Educator_Supply_Wedge = true`, `Eval_Educator_Workforce_Operator.m` automatically weights private outside-option wages `w_outside(r)` by `Educator_Female_Share` (`Gender_Baumol_Hook_Active = true`); adding `Enable_Lifecycle_Internal_Migration = true` feeds endogenous post-seam `Pupil_Cohort_Mass_Vec` into educator FTE crowding and unlocks read-only `ByGender.Female` / `ByGender.Male` `Push`/`Pull` slices in `Compute_Migration_Disruption_Ledger.m`, 2W CEW / KiwiSaver / unpaid care-time slices in `Compute_Gender_Wellbeing_Telemetry.m`, and multi-bundle Bellman/GE sweeps in `Compute_Gender_Policy_Sweep_Ledger.m`.
