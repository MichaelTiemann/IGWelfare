# Master Handoff: 3-Seam Endogenous Lifecycle Internal Migration (`Age 20`, `j_s1_start`, `Jr_int`)

**Target Branch:** `feat/lifecycle-internal-migration-3seam`
**Date:** 2026-12-31
**Status:** Master Architectural Handoff (Wave-Level Sub-Handoffs to Follow)
**Epistemic Gates (All `false` by Default; 0-ULP Baseline Identity When Disabled):**
- `Enable_Lifecycle_Internal_Migration: false` (Tier 1 master gate, Waves M1–M4)
- `Enable_Newcomer_Whanau_Ramp: false` (Tier 2 gate, Wave M5)
- `Enable_Seam1_QuasiHyperbolic_Bias: false` (Wave M6 gate)
- `Enable_Hazard_Retreat_Migration: false` (Wave M7 gate)

---

## 1. Objective & Policy Motivation

Currently, `Solve_VFI_PhaseSplit.m` solves all four regions (`R1_Rural`, `R2_Small`, `R3_Large`, `R4_Primate`) as isolated permanent types (`HH_<Region>`) with zero mid-lifecycle regional switching, while `Solve_IGW_Baseline_SteadyState.m` pins regional household weights to `Params.Pop_Weights_4` and passes `V` only into `Build_IntergenTransitionMatrix` at age 20.

This program adds **three endogenous migration sorting events per lifecycle** without expanding the 5D Bellman state vector (`[a, h, theta_c, z]`) or choice vector (`[l, Ih, ic]`):

1. **Seam 1 — Age 20 Launch (`j = 1`, `Build_IntergenTransitionMatrix`):** Early-career and tertiary sorting across `{R1_Rural, R2_Small, R3_Large, R4_Primate, Abroad}`. Captures rural-to-urban youth pull, `YouthGrant` (`C12`) launch liquidity, and overseas retention (`v_abr_r_add`, `v_abr_s_add`).
2. **Seam 2 — Family Formation / Pre-Parenting (`j = j_s1_start`, ~Age 30, Phase 1 -> Phase 2 handoff in `Solve_VFI_PhaseSplit.m`):** Sorting across `{R1, R2, R3, R4}` right before Stage-1 parenting begins. Captures young families priced out of `R4_Primate` / `R3_Large` by `Q_reg`, moving for housing space `h` and ECE access (`G_ece_stage1`), vs. the disruption of leaving career networks and local `K_whanau`. *(In future 8D extensions using `ReturnFn_SpatialHH_SemiExo8D.m`, Seam 2 aligns with pre-child `fert_state == 0` entry.)*
3. **Seam 3 — Policy-Endogenous Retirement (`j = Jr_int`, whatever NZ Super age `Params.Jr` sets, Phase 3 -> Phase 4 handoff in `Solve_VFI_PhaseSplit.m`):** Sorting across `{R1, R2, R3, R4}` upon entering full retirement (`Jr_int` dynamically tracks `Params.Jr` — e.g., Age 64 under `C78 (pos)`, Age 65 baseline, or Age 67–70 under `C78 (neg)`). Captures metro housing-equity release (`Q_r * h -> Q_r' * h'`), flat-rate `p_super` purchasing-power arbitrage vs. `mu_maint`, and forced vs. voluntary relocation away from family/whanau networks.

**Key Deliverable:** A first-class **Forced vs. Opportunity Migration Telemetry Ledger** decomposing how each policy (e.g., `C01`, `C12`, `C73–C75`, `C78`, and hazard-retreat buyout regimes) shifts gross/net regional flows, pecuniary moving/transaction costs, social/whanau disruption, present-bias regret, stranded-asset immobility, and push (displacement) vs. pull (opportunity) welfare wedges.

---

## 2. Staged Architecture Overview (Tier 1 Core + Future Waves)

| Tier / Wave | Phase 4 (`756x` smaller) | Phase 3 (`63x` smaller) | Phase 2 (Bottleneck) | Phase 1 (`7x` smaller) | Core Economic Mechanism Added |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **Tier 1 (Waves M1–M4): Boundary-Only 3-Seam** | 4 `PType`s | 4 `PType`s | 4 `PType`s (`1.0x`) | 4 `PType`s | Exact 3-seam logit sorting, housing equity conversion, sparse forward mixing, and Push vs. Pull telemetry ledger. |
| **Tier 2 (Wave M5): Phase-2 `Anchored`/`Newcomer` Split** | 4 `PType`s | 4 `PType`s | **8 `PType`s (`2.0x`)** | 4 `PType`s | Stayers (`r' = r`) enter `HH_<Reg>_Anchored` (full `K_whanau`); movers (`r' != r`) enter `HH_<Reg>_Newcomer` with an age-indexed `K_whanau_newcomer(j)` recovery ramp across Phase 2, genuinely biting Stage-1 parenting efficiency (`ic`) and childcare strain. |
| **Wave M6: Quasi-Hyperbolic Seam-1 Present Bias** | 4 `PType`s | 4 `PType`s | Unchanged | Unchanged | Present-bias wedge $\beta_{\text{qh}} < 1$ on post-Phase-1 continuation at Seam 1 (`Age 20`), generating time-inconsistent metro over-migration and age-30 regret/disruption. |
| **Wave M7: Hazard-Zone Managed Retreat (`z_enc < 0`)** | 4 `PType`s | 4 `PType`s | Unchanged | Unchanged | Connects `ReturnFn_SpatialHH_HazardRetreat.m` to Seams 2 & 3: movers out of absorbing hazard parcels (`z_enc < 0`) reset to clean parcels (`+abs(z_enc)`) subject to buyout/haircut liquidation, exposing both forced retreat and asset-poor immobility traps. |

*Deferred Horizon Note (Tier 3, beyond Wave M5):* If distinguishing "returning home to whanau" (`r1 -> r0`, regaining `Anchored` status) from outsider relocation (`r1 -> r2`, landing in `Newcomer`) becomes a headline question, Phase 1 (`7x` smaller than Phase 2) can later expand to $4 \times 4 = 16$ `(home r0, current r1)` `PType`s while keeping Phase 2 at 8 `PType`s.

---

## 3. Mathematical Specification (Tier 1 Core: 1.0x VFI Cost)

Because `Solve_VFI_PhaseSplit.m` already pauses backward induction at `Jr_int` (Phase 4 -> Phase 3) and `j_s1_start` (Phase 2 -> Phase 1), endogenous migration is injected strictly as a **boundary operator** between phases. Inside all four phases, `ValueFnIter_MixHorz_PType` continues to solve independent regional `PType`s at 1.0x cost.

### 3.1 Asset & Housing Equity Conversion at Seam $s \in \{2, 3\}$
When a household with state $(a, h, \theta_c, z)$ in origin region $r$ evaluates relocating to destination region $r' \ne r$:

- **Housing liquidation & transaction friction:** Origin housing equity $Q_r h$ is liquidated net of YAML-owned real-estate transaction cost $\tau_{\text{tx}}$ and pecuniary moving cost $\kappa^{\text{pec}}_{s, r \to r'}$:
  $$W^{\text{liq}}_{r \to r'}(a, h) = a + (1 - \tau_{\text{tx}}) Q_r h - \kappa^{\text{pec}}_{s, r \to r'}$$
- **Destination housing re-entry ($h'$):** Choose feasible destination housing rung $h' \in \mathcal{H}$ maximizing destination continuation value subject to liquid post-move assets $a_{\text{conv}}(h') = W^{\text{liq}}_{r \to r'}(a, h) - Q_{r'} h' \ge a_{\min}$:
  $$\tilde{V}_{s, r \to r'}(a, h, \theta_c, z) = \max_{h' \in \mathcal{H} :\, a_{\text{conv}}(h') \ge a_{\min}} V^{\text{dest}}_{s, r'}\!\left(a_{\text{conv}}(h'), h', \theta_c, z\right) - \psi^{\text{dis}}_{s, r \to r'}$$
  where $\psi^{\text{dis}}_{s, r \to r'}$ is the YAML-owned non-pecuniary disruption cost ($\psi^{\text{dis}}_{s, r \to r} = 0$, $\kappa^{\text{pec}}_{s, r \to r} = 0$, $\tau_{\text{tx}} = 0$ for stayers $r' = r$). Evaluate $V^{\text{dest}}_{s, r'}(a_{\text{conv}}, \dots)$ via single vectorized `interp1` calls along `a_grid_assets` (no scalar loops, no `bsxfun`).
  - **Tier-2 Forward-Compatible Signature Hook:** `Apply_PhaseSeam_Migration_VFI` accepts `(V_stay_by_reg, V_move_by_reg)`. Under Tier 1, pass `V_move_by_reg = V_stay_by_reg` (zero duplication). Under Tier 2 at Seam 2, pass `V_stay_by_reg = V_p2_Anchored` and `V_move_by_reg = V_p2_Newcomer`.
  - At **Seam 3 (`Jr_int`)**, $\theta_c$ is already collapsed to singleton (`V_next_4d` has shape `[n_a1, n_h, 1, N_z]`), so the conversion operates on 3D slices `[n_a1, n_h, N_z]`.
  - At **Seam 2 (`j_s1_start`)**, `V_next_5d` has shape `[n_a1, n_h, n_th, N_z]`; $\theta_c$ is preserved across the move.

### 3.2 Backward Pass: Stabilized Log-Sum-Exp Inclusive Value
With YAML-owned Extreme-Value Type-I dispersion $\sigma_s > 0$ at seam $s \in \{2, 3\}$:

$$V^{\text{mig}}_{s, r}(x) = \bar{V}_{s, r}(x) + \sigma_s \log \sum_{r'=1}^{N_{\text{reg}}} \exp\!\left(\frac{\tilde{V}_{s, r \to r'}(x) - \bar{V}_{s, r}(x)}{\sigma_s}\right)$$

where $\bar{V}_{s, r}(x) = \max_{r'} \tilde{V}_{s, r \to r'}(x)$ prevents numerical overflow.

- **Seam 3 handoff (`Jr_int`):** Replace `V_next_4d.(HH_r)` with `V_mig_3.(HH_r)` before solving Phase 3 (`j_p3`).
- **Seam 2 handoff (`j_s1_start`):** Replace `V_next_5d.(HH_r)` with `V_mig_2.(HH_r)` before solving Phase 1 (`j_p1`).
- **Exact transition metadata:** `Solve_VFI_PhaseSplit` attaches `Policy.MigSeam2` and `Policy.MigSeam3` containing:
  - Choice probabilities $P_s(r' \mid r, x) = \exp((\tilde{V}_{s, r \to r'}(x) - V^{\text{mig}}_{s, r}(x)) / \sigma_s)$, satisfying $\sum_{r'} P_s(r' \mid r, x) = 1$ to `< 1e-14`.
  - Optimal destination housing index $h'^*_s(r, r', x)$ and linear interpolation weights $(i_a^-, i_a^+, \omega_a)$ for $a_{\text{conv}}$ so the forward pass maps mass onto exact grid nodes without re-solving anything.

### 3.3 Forward Pass: Exact Sparse Cross-Region Mixing in `PushForward_HH_Dist`
At age `j_s1_start` (Seam 2) and age `Jr_int` (Seam 3), insert a sparse cross-region mixing step before advancing to the next age bracket:

$$\mu^{\text{post}}_{s, r'}(a', h', \theta_c, z) = \sum_{r=1}^{N_{\text{reg}}} \sum_{a, h} \mu^{\text{pre}}_{s, r}(a, h, \theta_c, z) \, P_s(r' \mid r, a, h, \theta_c, z) \, W_{\text{interp}}(a', h' \mid a_{\text{conv}}, h'^*)$$

- **Hard Mass Conservation:** Total national cohort mass across all 4 regions before and after each seam must be conserved to `< 1e-13`.
- **Endogenous Regional Population Shares:** Effective regional household mass per age bracket is now endogenous to `StationaryDist`. Downstream GE market clearing (`K`, `L`, housing demand `H`, fiscal revenue) aggregates from the actual post-migration regional distributions rather than assuming constant baseline `Pop_Weights_4` at every age.
- **`ReusePostParenting` Compatibility:** `j_post = [j_p3, j_p4]` sits downstream of Seam 3 (`Jr_int`). Caching `V`, `Policy`, and `MigSeam3` inside `ReusePostParenting` keeps parenting/ECE sweeps fast without re-solving Seam 3.

---

## 4. Future Wave Specifications (M5, M6, M7)

### 4.1 Wave M5 (Tier 2): `Anchored` vs. `Newcomer` Phase-2 `K_whanau` Recovery Ramp
Behind `Enable_Newcomer_Whanau_Ramp: false`:
1. **Phase-2 `PType` Split Only (`j_s1_start : j_s2_end`):** Expand Phase 2 `Names_HH` from 4 to 8 (`HH_<Reg>_Anchored`, `HH_<Reg>_Newcomer`). Both receive the identical `V_next_5d.(HH_<Reg>)` from Phase 3 (since newcomer ties rebuild by `j_s2_end + 1`, keeping Phases 3, 4, and 1 at 4 `PType`s).
2. **Age-Indexed `K_whanau` Recovery Ramp (Zero Kernel Signature Changes):** Populate a length-`J` vector `Params.K_whanau.(HH_<Reg>_Newcomer)` using YAML-owned initial retention share $\rho_{\text{init}} \in (0, 1)$ and physical-year rebuild half-life $\tau_{\text{rebuild}}$ (`dt`-invariant):
   $$K^{\text{newcomer}}_{r}(j) = K^{\text{anchored}}_{r} \left[1 - (1 - \rho_{\text{init}}) \exp\!\left(-\frac{\max(0, (j - j_{\text{s1,start}}) \cdot \Delta t)}{\tau_{\text{rebuild}}}\right)\right]$$
   `slice_age_params_ptype` in `Solve_VFI_PhaseSplit.m` already slices any per-HH length-`J` vector automatically, so `ReturnFn_SpatialHH` and `HumanCapital_Lifecycle_aprimeFn` need zero signature changes.
3. **Seam-2 Routing & Verification:** At `j_s1_start`, pass `V_stay_by_reg = V_p2_Anchored` and `V_move_by_reg = V_p2_Newcomer` into `Apply_PhaseSeam_Migration_VFI`. Setting $\rho_{\text{init}} = 1.0$ must reproduce Tier 1 to `< 1e-13`.

### 4.2 Wave M6: Quasi-Hyperbolic Present Bias at Seam 1 (`Age 20` Launch Regret)
Behind `Enable_Seam1_QuasiHyperbolic_Bias: false` (zero extra VFI cost):
- Inside the adult Bellman equation, agents remain standard exponential discounters (`beta_hh`, `sj`). At the **Seam 1 (`j = 1`)** launch comparison only, decompose $V_{1, r}$ into Phase-1 flow value plus discounted post-`j_s1_start` continuation, and apply YAML-owned present-bias factor $\beta_{\text{qh}} \in (0, 1]$:
  $$V^{\text{qh}}_{1, r} = U^{\text{Phase 1}}_r + \beta_{\text{qh}} \cdot \mathbb{E}\!\left[\beta_{\text{hh}}^{n_1} S_{1 \to 2} \, V^{\text{mig}}_{2, r}\right]$$
- **Economic Behavior:** Present-biased 20-year-olds overweight immediate Phase-1 metro wages (`w_reg`) and urban vitality while underweighting the age-30 `Q_reg` housing squeeze and `K_whanau` loss—producing measurable **time-inconsistent over-migration** (`ChCh -> Auckland` at 20, followed by costly forced re-sorting at Seam 2).
- **Verification Gate:** Setting $\beta_{\text{qh}} = 1.0$ reproduces time-consistent Seam-1 sorting to `< 1e-14`.

### 4.3 Wave M7: Hazard-Zone Managed Retreat & Stranded-Asset Immobility (`z_enc < 0`)
Behind `Enable_Hazard_Retreat_Migration: false` (composes directly with `ReturnFn_SpatialHH_HazardRetreat.m`):
- In `ReturnFn_SpatialHH_HazardRetreat.m`, `z_enc < 0` marks an absorbing hazard parcel carrying elevated `mu_maint_haz_add`, compressed collateral `chi_bar_haz_mult`, and higher subsistence `ebar_haz_add`. Currently, households on `z_enc < 0` are trapped inside their region until death.
- At **Seam 2 (`j_s1_start`)** and **Seam 3 (`Jr_int`)**, allow households with `z_enc < 0` who relocate ($r' \ne r$, or to a clean parcel within $r$ if modeled) to **reset to a clean parcel** `z_dest = +abs(z_enc)`, with hazard liquidation equity governed by YAML-owned policy parameter $\lambda_{\text{buyout}} \in [0, 1]$ (uncompensated market haircut vs. Crown managed-retreat buyout):
  $$W^{\text{liq, haz}}_{r \to r'}(a, h) = a + \lambda_{\text{buyout}} (1 - \tau_{\text{tx}}) Q_r h - \kappa^{\text{pec}}_{s, r \to r'}$$
- **Economic Behavior:** Unlocks the exact real-world managed-retreat bifurcation:
  1. **Forced Retreat Flow:** Asset-sufficient households in hazard zones flee to clean parcels at Seam 2 / Seam 3 (scored as Push/Forced migration in the telemetry ledger).
  2. **Stranded-Asset Immobility Trap:** Asset-poor households whose liquid buffer `a` was drained by `mu_eff`, `chi_eff`, and `ebar_eff` fail the re-entry feasibility constraint $W^{\text{liq, haz}}_{r \to r'} - Q_{r'} h' \ge a_{\min}$ and remain trapped on uninsurable parcels unless Crown buyout $\lambda_{\text{buyout}}$ clears the liquidity cliff.

---

## 5. Declarative YAML Schema (Zero Magic Numbers)

Add a `Lifecycle_Migration` block to `profiles/NZ_*.yaml` (and twin slots in `profiles/FI_*.yaml`) with explicit `source_anchor` metadata and load-time validation:

- **Tier 1 (Waves M1–M4):**
  - `Enable_Lifecycle_Internal_Migration: false`
  - `Enable_Seam1_Domestic_Launch_Logit: true`
  - `Enable_Seam2_PreParenting_Migration: true` (bound dynamically to `Params.j_s1_start`)
  - `Enable_Seam3_Retirement_Migration: true` (bound dynamically to `Jr_int` from `Params.Jr`)
  - `Housing_Tx_Cost_Rate` (REINZ/MBIE anchored)
  - `Seam2_Logit_Dispersion`, `Seam3_Logit_Dispersion` (calibrated to Stats NZ Census 5-yr internal migration rates, ages 25–34 and 60–69)
  - `Seam2_Pecuniary_Move_Cost_4x4`, `Seam3_Pecuniary_Move_Cost_4x4` (zero on diagonal)
  - `Seam2_Disruption_Utility_4x4`, `Seam3_Disruption_Utility_4x4` (zero on diagonal)
- **Tier 2 (Wave M5):** `Enable_Newcomer_Whanau_Ramp: false`, `Newcomer_Whanau_Init_Retention`, `Newcomer_Whanau_Rebuild_HalfLife_Yrs`
- **Wave M6 (QH Bias):** `Enable_Seam1_QuasiHyperbolic_Bias: false`, `Seam1_QuasiHyperbolic_Beta`
- **Wave M7 (Hazard Retreat):** `Enable_Hazard_Retreat_Migration: false`, `Hazard_Buyout_Recovery_Share` ($\lambda_{\text{buyout}}$)

*Constraint:* Zero hardcoded numeric weights, costs, or age indices inside `.m` files; enforce via automated literal audit in unit tests.

---

## 6. Forced vs. Opportunity Migration Telemetry Ledger

Add read-only downstream module `src/ledgers/Compute_Migration_Disruption_Ledger.m` (zero mutation of `Params`, `V`, or `StationaryDist`):

| Metric | Definition | Economic Interpretation |
| :--- | :--- | :--- |
| **Gross & Net Flow Matrix** $M^{(s)}_{r \to r'}$ | $4 \times 4$ population mass moving at Seam $s \in \{1, 2, 3\}$ | Exact Rural/Small/Large/Primate pipeline at Launch, Family Formation, and NZ Super age |
| **Policy-Induced Migration Wedge** $\Delta M^{(s)}$ | $M^{(s)}_{\text{pol}} - M^{(s)}_{\text{ss0}}$ | Extra households induced or forced to move by a policy (`C01`, `C12`, `C78`, hazard retreat) |
| **Push (Forced) vs. Pull (Opportunity) Split** | Partition incremental movers by whether origin stay-value fell ($\Delta V^{\text{stay}}_r < 0 \Rightarrow$ **Forced / Displacement**) vs. destination value rose ($\Delta V^{\text{dest}}_{r'} > 0$ with $\Delta V^{\text{stay}}_r \ge 0 \Rightarrow$ **Opportunity / Pull**) | Distinguishes being priced out of Auckland (`Q_reg`), forced downsizing under `Super 70`, or hazard displacement from voluntary career/lifestyle moves |
| **Realized Pecuniary Friction** | $\sum_{r \ne r'} M^{(s)}_{r \to r'} \left(\tau_{\text{tx}} Q_r h + \kappa^{\text{pec}}_{s, r \to r'}\right)$ | Deadweight housing-turnover and relocation resource drain (BCurr & % GDP) |
| **Realized Non-Pecuniary Disruption** | $\sum_{r \ne r'} M^{(s)}_{r \to r'} \psi^{\text{dis}}_{s, r \to r'}$ converted to CEW (2W) | Welfare cost of severed whanau/community/alloparental ties |
| **Present-Bias Regret & Trapped-Hazard Shares** | Wave M6: $\mathbb{E}[V^{\text{exp}}_1 - V^{\text{exp}}_1(\text{qh-choice})]$; Wave M7: share of `z_enc < 0` failing $W^{\text{liq, haz}} - Q_{r'} h' \ge a_{\min}$ | Quantifies age-20 myopia regret and stranded-asset hazard immobility |
| **Net Option-Value Lift** | $\mathbb{E}[V^{\text{mig}}_s - V^{\text{stay}}_s]$ in CEW | Total household value of retaining spatial mobility as an insurance valve |

---

## 7. Multi-Wave Implementation Roadmap (Each Wave Can Spawn Its Own Sub-Handoff)

| Wave | Tier / Module | Scope & Files | Verification Gate |
| :--- | :---: | :--- | :--- |
| **Wave M1** | Tier 1 | Audit `Build_IntergenTransitionMatrix.m`, `Precompute_HH_StationaryCache.m`, and `PushForward_HH_Dist.m` for Seam-1 sorting and `PTypeWeights` normalization. Add `Lifecycle_Migration` YAML schema to `profiles/NZ_*.yaml` and `profiles/FI_*.yaml`. | All 115 existing tests pass with 0-ULP drift; zero unapproved literals audit passes; `tests/output/` golden masters untouched. |
| **Wave M2** | Tier 1 | Implement `src/vfi/Apply_PhaseSeam_Migration_VFI.m` (with `(V_stay_by_reg, V_move_by_reg)` signature hook) and wire Seam 3 (`Jr_int`) and Seam 2 (`j_s1_start`) into `Solve_VFI_PhaseSplit.m`. | **Zero-Mobility Limit:** $\kappa, \psi \to \infty$ matches disabled baseline `< 1e-13`. **Symmetry:** identical regions yield uniform $1/4$ probabilities when $\kappa = \psi = 0$. |
| **Wave M3** | Tier 1 | Wire sparse cross-region mixing into `PushForward_HH_Dist.m` at `j_s1_start` and `Jr_int`; verify Seam 1 `{R1..R4, Abroad}` in `Build_IntergenTransitionMatrix.m`; update GE aggregators for endogenous regional age-mass. | Mass conservation `< 1e-13` across every seam; scale-invariant SFC closure `< 1e-12` across `NZD` and `EUR` twins; dynamic binding across `dt = 5` and `dt = 3`. |
| **Wave M4** | Tier 1 | Implement `src/ledgers/Compute_Migration_Disruption_Ledger.m`; run comparative sweeps on `C01`, `C12`, `C73–C75`, and `C78`; run `python3 scripts/audit_doc_references.py`. | Push vs. Pull decomposition balances identically; `C78 (neg)` (`Super 70`) shifts Seam 3 dynamically to new `Jr_int`; doc audit reports `TOTAL ISSUES: 0`. |
| **Wave M5** | Tier 2 | Enable Phase-2 `Anchored`/`Newcomer` 8-`PType` split and age-indexed `K_whanau_newcomer(j)` recovery ramp behind `Enable_Newcomer_Whanau_Ramp`. | $\rho_{\text{init}} = 1.0$ matches Tier 1 to `< 1e-13`; mover `ic` and Stage-1 `theta_c` respond crisply to `K_whanau` depletion. |
| **Wave M6** | QH Bias | Add Seam-1 present-bias wedge $\beta_{\text{qh}}$ and regret telemetry behind `Enable_Seam1_QuasiHyperbolic_Bias`. | $\beta_{\text{qh}} = 1.0$ matches time-consistent Seam 1 to `< 1e-14`; $\beta_{\text{qh}} < 1$ strictly increases age-20 metro inflow and Seam-2 return disruption. |
| **Wave M7** | Hazard Retreat | Wire `z_enc < 0 -> +abs(z_enc)` clean-parcel retreat and $\lambda_{\text{buyout}}$ liquidation into Seams 2 & 3 alongside `ReturnFn_SpatialHH_HazardRetreat.m`. | Clean parcels (`z_enc > 0`) are 0-ULP invariant; raising $\lambda_{\text{buyout}}$ monotonically reduces the stranded-asset trapped share. |

---

## 8. Composition Note with Pattern C (Gender `PType`)

When `Enable_Gender_PType` (Pattern C) is added, `Apply_PhaseSeam_Migration_VFI.m` composes cleanly with zero redesign:
- In **Stage 2 (Exact Polish)**, Seam 2 and Seam 3 execute independently for `F` and `M` across the 4 regions, allowing gender-specific migration rates and disruption costs.
- In **Stage 1 (Predictor)**, Seam 3 runs per gender at `Jr_int` (Phases 4 -> 3), then `V_next_4d` pools across `(F, M)` at `j_s2_end + 1`, and Seam 2 runs on the 4 pooled regional types at `j_s1_start`.

---

## 9. Next-Chat Kickoff Checklist (Wave M1)

1. Attach `Build_IntergenTransitionMatrix.m`, `PushForward_HH_Dist.m`, and one canonical profile YAML (`profiles/NZ_Dunedin1972.yaml`) to begin **Wave M1**.
2. Confirm whether `Build_IntergenTransitionMatrix.m` currently runs binary `Stay vs. Abroad` per region or already includes a 5-way domestic+abroad launch logit at age 20.
3. Track the separate 7D/8D `phi1_ces`/`phi2_ces` fix (`ReturnFn_SpatialHH_SemiExo7D.m` line 191 + `ReturnFn_SpatialHH_SemiExo8D.m` lines 225–228) independently so it doesn't conflate with Wave M1 baselines.
4. Never delete or overwrite golden-master fixtures in `tests/output/`; put temporary unit-test artifacts in `tempname()`.
