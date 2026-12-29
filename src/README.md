# IGWelfare Engine Architecture (`src/`)

How `src/` subdirectories partition responsibility alongside `pipelines/` and `plots/`:

1. `src/data/` — **Declarative Readers:** Loads raw YAML and CSV specifications from `profiles/<Profile_ID>/` (`Load_Empirical_Profile.m`, `Load_Resilience_And_Shock_Spec.m`, `Load_Sectoral_Exergy_Spec.m`) with schema validation and profile inheritance.
2. `src/config/` — **Parameter & Policy Assembly:** Translates `DataSpec` and signed policy bundles (`SS0`, `SS1`, `SS2`, `Compose_Policy_Bundle.m`) into solver-ready `Params` and grid structures without running equilibrium solvers.
3. `src/solvers/` & `src/models/` — **Structural Equilibrium Core:** Solves finite/mixed-horizon 5D–8D Bellman equations (`Solve_VFI_PhaseSplit.m`, `Solve_HH_8D_Fertility_DAG.m`), stationary distributions, and spatial / 5-sector general equilibria (`Solve_Spatial_GE_Loop.m`, `Compute_5Sector_Exergy_Equilibrium.m`).
4. `src/ledgers/` — **Read-Only Downstream Ledgers & Tomography:** Pure accounting, attribution, shock-cascade, wellbeing-projection, and fiduciary-mandate routers (`Tables 1–49`) evaluated over solved states with zero mutation of upstream `Params`.
5. `src/calibration/` & `src/utils/` — **Calibration & Platform Primitives:** Moment-matching routines and single-source cross-platform utilities (`Resolve_Compute_Backend.m`, `Resolve_IGW_OutputDir.m`, `IGW_UI_Style.m`, `igw_epistemic_stamp.m`).
