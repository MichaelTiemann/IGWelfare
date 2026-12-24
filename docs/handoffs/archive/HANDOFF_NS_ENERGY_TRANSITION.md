# Multi-Wave Handoff Specification: North/South Energy Transition & Datacenter Wedge (`ns-energy-transition`)

## 1. Objective
Refine the 60-year `IGWelfare` energy transition and spatial architecture with three coupled upgrades:
1. **`SS0` Datacenter Exogenous Load Wedge:** Introduce baseline North/South hyperscale & AI-training compute demand schedules (`DC_Load_Sched_N`, `DC_Load_Sched_S`) into `SS0` with zero default conditionality (`phi_DC_N = 0`, `phi_DC_S = 0`), making `Sector 4B` transmission/firming crowd-out, `Y_SNA` vs. `CE%` divergence, and `S3` dry-year tightening legible.
2. **Spatial Disaggregation (`Rural` -> `Rural_North` + `Rural_South`):** Expand the domestic spatial permanent-type axis from 4 regions (`Rural`, `Small`, `Large`, `Auckland`) + `Abroad` to 5 domestic regions (`Rural_North`, `Rural_South`, `Small`, `Large`, `Auckland`) + `Abroad` (`5 x 6` Gumbel migration), while maintaining `Rural = Rural_North + Rural_South` as a canonical rollup alongside `Urban = Auckland + Large + Small`.
3. **Regionalized Sliders & HVDC Coupling (`phi_DC_N`, `phi_DC_S` in `[0, 1]^2`):** Couple a 2-node (`North`, `South`) electricity/exergy balance in `Compute_5Sector_Exergy_Equilibrium.m` across a capacity-constrained Cook Strait HVDC link (`T_S_to_N`, shadow price `mu_HVDC`), governed by independent island conditionality dials (`phi_DC_N`, `phi_DC_S`) controlling developer-funded renewable firming additionality (`e_N = 0.88`) and dry-year interruptibility.

## 2. Hard Architectural Invariants (All Waves)
- **Zero Defensive Boilerplate:** Never add `if exist(..., 'var')` or `try/catch` wrappers around repository contracts. Call `Ensure_Workbench_Initialized` and `Resolve_IGW_OutputDir(Profile_ID)` directly.
- **Shell-Safe Tooling:** Emit all scripts and patches via single-quoted `cat <<'EOF'` heredocs. Never use `python3 -c '...'` or `!` inside double-quoted shell invocations.
- **1-to-1 Schema Symmetry Across Jurisdictions:** Every new key added to `NZ_Dunedin1972` / `NZ_GUiNZ2009` must also be populated cleanly in `FI_Peruskoulu1967` / `FI_FBC1987` (`validate_dataspec_schema` enforces strict 1-to-1 key presence with zero jurisdiction-specific `if` hacks).
- **Large Region Mapping Onto N/S Energy Nodes:** `Large` remains unified in the Bellman household grid (`Wellington`, `Hamilton`, `Tauranga` in North; `Christchurch`, `Dunedin` in South) and maps onto the 2-node energy overlay via a profile-calibrated share parameter `Large_North_Energy_Share` (approx. `0.55`–`0.60` in NZ).
- **Zero-Wedge / Unbinding-HVDC Parity Gate:** Setting `DC_Load_Sched_N = 0`, `DC_Load_Sched_S = 0`, and `HVDC_Cap_MW = Inf` with symmetric rural parameters must recover the 1-node exergy equilibrium to `1e-12` and preserve Finland's `5/5` out-of-sample 95% CIs.

## 3. Wave Checklist & Leaf-Chat Protocol
- [x] **Wave NS1 (Schema, Profiles & `Rural` Rollup):** `validate_dataspec_schema`, `Load_Empirical_Profile.m`, `Apply_Empirical_Data.m`, all `profile.yaml` files, and `Aggregate_Rural_Regions.m`.
- [x] **Wave NS2 (2-Node HVDC Exergy & `phi_DC` Solver):** `Compute_5Sector_Exergy_Equilibrium.m` + `tests/test_ns2_hvdc_exergy_parity.m`.
- [x] **Wave NS3 (5-Region Bellman, `5x6` Gumbel & GE Path):** Household/Firm permanent types, Gumbel IIA migration calibration, `Solve_IGW_Baseline_SteadyState.m`, `Solve_IGW_Transition_Path.m`, `Solve_Dynamic_Surplus_Portfolio_GE.m` + `tests/test_ns3_5region_ge_parity.m`.
- [x] **Wave NS4 (Ledgers, `S3` Frontiers, Surrogate & HTML5 Explorers):** Clearinghouse (`S3` shock), Three-Tier Scorecard, NDC ledger, surrogate surface, and `sync_html_explorers.py` / dual N/S UI sliders.
- [x] **Wave NS5 (Monograph Suite, Glossary & Spec-Doc Parity Tests):** Full prose/table refresh across `GLOSSARY.md`, `README.md`, `Document 1A–1F`, `Document 2/2A/2B/2C/2D/2E/2T`, `Document 3`, `Finland_Twin_Validation.md`, and parity tests.

## 4. Leaf-Chat Handoff Routine
At the start of each Leaf Chat `NSk`:
1. Upload or paste `docs/handoffs/archive/HANDOFF_NS_ENERGY_TRANSITION.md` and `output/wave_ns<k>_context_report.txt`.
2. Implement only Wave `NSk` code and its dedicated unit/parity test.
3. Run the Wave `NSk` test suite in Octave/MATLAB, commit cleanly on `ns-energy-transition`, and emit `scripts/inspect_wave_ns<k+1>_context.py` before returning summary metrics to the Hub chat.
