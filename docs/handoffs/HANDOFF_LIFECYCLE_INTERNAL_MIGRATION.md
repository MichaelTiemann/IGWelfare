# Master Handoff: Generalized $N$-Seam Endogenous Lifecycle Internal Migration (`Launch`, `PreParenting`, `Midlife`, `Retirement`)

**Target Branch:** `feat/lifecycle-internal-migration`
**Date:** 2027-01-02
**Status:** Roadmap Complete — Tier 1, Tier 2, & Tier 2/3 Extensions Verified (Waves M0–M8 Complete; 139/139 Tests)
**Prerequisite Completed (Wave M0):**
- `Educator_Workforce_Overlay` live across NZ, Finland, and Sweden profiles (128 tests green).
- `Eval_Educator_Workforce_Operator.m` now exposes `Opts.Pupil_Cohort_Mass` and `Params.Pupil_Cohort_Mass_Vec`, ready to couple directly with `PreParenting` (Stage-1 ECE) and `Midlife` (Stage-2 school) relocation.

**Epistemic Gates (All `false` by Default; 0-ULP Baseline Identity When Disabled):**
- `Enable_Lifecycle_Internal_Migration: false` (Tier 1 master gate, Waves M1–M4)
- `Enable_Newcomer_Whanau_Ramp: false` (Tier 2 gate, Wave M5)
- `Enable_Seam1_QuasiHyperbolic_Bias: false` (Wave M6 gate)
- `Enable_Hazard_Retreat_Migration: false` (Wave M7 gate)
- `Enable_OE_Return_Migration: false` (Wave M8 OE diaspora boomerang gate)

---

## 1. Objective, Semantic Seam Architecture & Policy Motivation

Currently, `Solve_VFI_PhaseSplit.m` solves all four regions (`R1_Rural`, `R2_Small`, `R3_Large`, `R4_Primate`) as isolated permanent types (`HH_<Region>`) with zero mid-lifecycle regional switching. Meanwhile, `Build_IntergenTransitionMatrix.m` already executes a $4 \times 5$ (and $5 \times 6$) domestic + `Abroad` launch logit at Age 20, but renormalizes every destination's `jequaloneDist_new` to `1.0`—mixing *composition* (`a, h, z`) while leaving regional cohort *masses* pinned to static `Params.PTypeWeights`.

This program adds a **generalized $N$-seam endogenous migration engine** without expanding the 5D Bellman state vector (`[a, h, theta_c, z]`) or choice vector (`[l, Ih, ic]`). Every seam carries a stable **semantic ID** rather than a hardcoded integer index, and the terminal internal seam (`seams(end)`) is structurally bound to **`Retirement` (`Params.Jr`)**, leaving room for arbitrary pre-retirement seams without renumbering YAML keys, `Policy.MigSeams` structs, or ledger schemas.

### Default 4 Active Seams (+ Reserved `EmptyNest` Slot)

| Semantic Seam ID | Age Binding (`dt`-Invariant) | Grid Slice | Default Enabled | Economic & Policy Mechanism |
| :--- | :--- | :--- | :---: | :--- |
| **`Launch`** | `j = 1` (Age 20, `Build_IntergenTransitionMatrix.m`) | $4 \times 5$ Domestic + `Abroad` | `true` | Early-career & tertiary sorting, `YouthGrant` (`C12`) liquidity, trans-Tasman/overseas retention (`v_abr_*`), and true post-launch regional mass propagation. |
| **`PreParenting`** | `j = j_s1_start` (~Age 30, Phase 1 $\to$ Phase 2a) | 5D `[n_a1, n_h, n_th, N_z]` | `true` | Family-formation sorting before Stage-1 parenting: priced-out metro households (`Q_reg`) trading career networks & `K_whanau` for housing space `h` and ECE (`G_ece_stage1`); couples to Stage-1 `Pupil_Cohort_Mass_Vec`. |
| **`Midlife`** | YAML-configurable `Midlife_Seam_Age` (default `42.0` yrs, snapped strictly inside `(j_s1_start, j_s2_end]`, Phase 2a $\to$ Phase 2b) | 5D `[n_a1, n_h, n_th, N_z]` | `true` | Prevents artificial 35-year lock-in after income/housing/hazard shocks; captures peak-age separation/divorce downsizing and realistic mid-Stage-2 adolescent school-roll disruption; couples to Stage-2 `Pupil_Cohort_Mass_Vec` and enables age-sensitivity sweeps. |
| **`EmptyNest`** *(reserved)* | YAML-configurable `EmptyNest_Seam_Age` (default `51.0` yrs $\to$ grid age 50 on `dt = 3` and `dt = 5`) | 4D post-parenting slice | `false` | Optional pre-retirement empty-nest downsizing slot with breathing room between `Midlife` (~41–42) and `Retirement` (64–65+); zero renumbering when activated. |
| **`Retirement`** *(terminal `end`)* | `j = Jr_int` (dynamically tracks `Params.Jr`, Phase 3 $\to$ Phase 4) | 4D `[n_a1, n_h, 1, N_z]` | `true` | Policy-endogenous retirement sorting (Age 64 under `C78 (pos)`, 65 baseline, 67–70 under `C78 (neg)`): metro equity release (`Q_r * h -> Q_r' * h'`), flat-rate `p_super` arbitrage vs. `mu_maint`, and forced vs. voluntary relocation away from whanau; cached inside `ReusePostParenting`. |

**Key Deliverable:** A read-only **Forced vs. Opportunity Migration Telemetry Ledger** (`src/ledgers/Compute_Migration_Disruption_Ledger.m`) keyed by semantic `seam_id`, decomposing gross/net flows, pecuniary transaction/moving friction, non-pecuniary whanau & adolescent disruption, present-bias regret, stranded-asset immobility, and push (displacement) vs. pull (opportunity) welfare wedges.

---

## 2. Staged Architecture Overview (Tier 1 Core + Future Waves)

| Tier / Wave | Phase 4 (`756x` smaller) | Phase 3 (`63x` smaller) | Phase 2 (`2a`/`2b`, Bottleneck) | Phase 1 (`7x` smaller) | Core Economic Mechanism Added |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **Tier 1 (Waves M1–M4): Generalized $N$-Seam Core** | 4 `PType`s | 4 `PType`s | 4 `PType`s (`1.0x`) | 4 `PType`s | Generalized semantic $N$-seam logit sorting (4 active default: `Launch`, `PreParenting`, `Midlife`, `Retirement`), housing equity conversion, sparse forward mixing, `Pupil_Cohort_Mass_Vec` coupling, and Push vs. Pull telemetry ledger. |
| **Tier 2 (Wave M5): Phase-2 `Anchored`/`Newcomer` Split** | 4 `PType`s | 4 `PType`s | **8 `PType`s (`2.0x`)** | 4 `PType`s | Stayers (`r' = r`) enter `HH_<Reg>_Anchored` (full `K_whanau`); movers (`r' != r`) at `PreParenting` or `Midlife` enter/reset to `HH_<Reg>_Newcomer` with a `dt`-invariant `K_whanau_newcomer(j)` recovery ramp across Phase 2. |
| **Wave M6: Quasi-Hyperbolic `Launch` Present Bias** | 4 `PType`s | 4 `PType`s | Unchanged | Unchanged | Present-bias wedge $\beta_{\text{qh}} < 1$ on post-Phase-1 continuation at `Launch` (Age 20), generating time-inconsistent metro over-migration and `PreParenting` regret/disruption. |
| **Wave M7: Hazard-Zone Managed Retreat (`z_enc < 0`)** | 4 `PType`s | 4 `PType`s | Unchanged | Unchanged | Connects `ReturnFn_SpatialHH_HazardRetreat.m` to all active internal seams (`PreParenting`, `Midlife`, `Retirement`): movers out of absorbing hazard parcels (`z_enc < 0`) reset to clean parcels (`+abs(z_enc)`) subject to buyout/haircut liquidation $\lambda_{\text{buyout}}$. |

---

## 3. Mathematical Specification (Tier 1 Core: 1.0x VFI Cost)

`Resolve_Migration_Seam_Indices.m` resolves the active internal seams into an ordered struct array $\mathcal{S}_{\text{int}} = [s_1, \dots, s_K]$ sorted by age index $j(s_k)$ with $s_K = \text{Retirement}$ at `Jr_int`. Inside every phase sub-interval, `ValueFnIter_MixHorz_PType` solves independent regional `PType`s at 1.0x cost.

### 3.1 Asset & Housing Equity Conversion at Any Internal Seam $s \in \mathcal{S}_{\text{int}}$
When a household with state $x = (a, h, \theta_c, z)$ in origin region $r$ evaluates relocating to destination region $r' \ne r$:

- **Housing liquidation & transaction friction:**
  $$W^{\text{liq}}_{s, r \to r'}(a, h) = a + (1 - \tau_{\text{tx}}) Q_r h - \kappa^{\text{pec}}_{s, r \to r'}$$
- **Destination housing re-entry ($h'$):**
  $$\tilde{V}_{s, r \to r'}(x) = \max_{h' \in \mathcal{H} :\, a_{\text{conv}}(h') \ge a_{\min}} V^{\text{dest}}_{s, r'}\!\left(a_{\text{conv}}(h'), h', \theta_c, z\right) - \psi^{\text{dis}}_{s, r \to r'}$$
  where $a_{\text{conv}}(h') = W^{\text{liq}}_{s, r \to r'}(a, h) - Q_{r'} h'$, and stayers ($r' = r$) incur zero friction ($\tau_{\text{tx}} = 0$, $\kappa^{\text{pec}} = 0$, $\psi^{\text{dis}} = 0$). All evaluations use vectorized `interp1` along `a_grid_assets` (zero scalar loops, zero `bsxfun`).
- **Tier-2 Forward-Compatible Signature Hook:** `Apply_PhaseSeam_Migration_VFI(V_stay_by_reg, V_move_by_reg, SeamSpec, ...)` accepts separate stay/move continuation surfaces. Under Tier 1, pass `V_move_by_reg = V_stay_by_reg`. Under Tier 2 (`PreParenting`, `Midlife`), pass `V_stay_by_reg = V_Anchored` and `V_move_by_reg = V_Newcomer`.
- **Slice Dimensionality:** `Retirement` (`Jr_int`) operates on 3D slices `[n_a1, n_h, N_z]` ($\theta_c$ already singleton); `PreParenting` and `Midlife` operate on 4D slices `[n_a1, n_h, n_th, N_z]` preserving $\theta_c$ across the move (with optional YAML-owned midlife adolescent disruption penalty $\psi^{\text{dis}}_{\text{Midlife}}$).

### 3.2 Backward Pass: Stabilized Log-Sum-Exp Inclusive Value
With YAML-owned Extreme-Value Type-I dispersion $\sigma_s > 0$:

$$V^{\text{mig}}_{s, r}(x) = \bar{V}_{s, r}(x) + \sigma_s \log \sum_{r'=1}^{N_{\text{reg}}} \exp\!\left(\frac{\tilde{V}_{s, r \to r'}(x) - \bar{V}_{s, r}(x)}{\sigma_s}\right), \qquad \bar{V}_{s, r}(x) = \max_{r'} \tilde{V}_{s, r \to r'}(x)$$

- `Solve_VFI_PhaseSplit.m` walks backward from `seams(end)` (`Retirement` at `Jr_int`) through any active pre-retirement seams (`EmptyNest`, `Midlife`, `PreParenting`), storing exact choice probabilities $P_s(r' \mid r, x)$, optimal housing rung $h'^*_s$, and linear `a_conv` interpolation weights inside `Policy.MigSeams.(seam_id)`.
- **`ReusePostParenting` Compatibility:** `j_post = [j_p3, j_p4]` contains `Retirement` (`Jr_int`) and sits strictly downstream of `Midlife` and `PreParenting`, so caching `V`, `Policy`, and `Policy.MigSeams.Retirement` keeps parenting/ECE sweeps fast.

### 3.3 Forward Pass: Age-Outer Sparse Cross-Region Mixing in `PushForward_HH_Dist.m`
- **Seam 1 (`Launch`, `j = 1`):** `Build_IntergenTransitionMatrix.m` propagates true post-launch regional cohort mass shares (weighted by origin `pop_weights`) instead of renormalizing every destination slice to unit mass when `Enable_Lifecycle_Internal_Migration == true`.
- **Internal Seams (`jj = 1 : J-1`):** Invert `PushForward_HH_Dist.m` to an outer loop over age `jj` and an inner loop over `Regions`, keeping `Precompute_HH_StationaryCache.m` Tan operators `GammaT{jj}` untouched. Whenever `jj` matches an active internal seam $s$, apply sparse cross-region mixing before advancing:
  $$\mu^{\text{post}}_{s, r'}(a', h', \theta_c, z) = \sum_{r=1}^{N_{\text{reg}}} \sum_{a, h} \mu^{\text{pre}}_{s, r}(a, h, \theta_c, z) \, P_s(r' \mid r, a, h, \theta_c, z) \, W_{\text{interp}}(a', h' \mid a_{\text{conv}}, h'^*)$$
- **Hard Mass Conservation:** Total national cohort mass across all regions is conserved to `< 1e-13` at every seam.
- **Wave M0 Coupling:** Post-migration regional cohort masses across `j_s1_start : j_s1_end` and `j_s2_start : j_s2_end` feed directly into `Params.Pupil_Cohort_Mass_Vec` for `Eval_Educator_Workforce_Operator.m`.

### 3.4 Wave M6 Specification: Quasi-Hyperbolic `Launch` Present Bias & Ex-Post Logit Regret

When `Enable_Lifecycle_Internal_Migration && Enable_Seam1_QuasiHyperbolic_Bias` is active (`Seam1_QuasiHyperbolic_Beta` $\beta_{\text{qh}} \in (0.10, 1.0]$), `Build_IntergenTransitionMatrix.m` decomposes regional expected lifetime value at `Launch` ($j = 1$) into Phase-1 pre-parenting flow utility and discounted post-Phase-1 continuation ($j \ge j_{\text{p2}} = j_{\text{s1\_start}}$) subject to four structural invariants:

1. **Master-Gate Composition & Household Discount Routing (`dt`-Invariant):**
   `qh_bias_on` composes `Enable_Lifecycle_Internal_Migration && Enable_Seam1_QuasiHyperbolic_Bias` (matching `Resolve_Migration_Seam_Indices.m`), and computes cumulative period discount factors $D_{1 \to t} = \prod_{k=1}^{t-1} (\beta_{\text{hh}} s_k)$ directly from `Params.beta_hh` and `Params.sj` (`dt = 3` and `dt = 5` invariant).
2. **Optimal-Path Phase-1 Cohort Forwarding (`1 -> j_s1_start`):**
   Rather than integrating Phase-2 continuation against post-mixing `StationaryDist(:, :, :, :, j_s1_start)`, Stage 3 pushes the launching `NewbornDist_PreMig.(reg)` distribution forward across Phase 1 ($j = 1, \dots, j_{\text{p2}} - 1$, where $i_c = 0$ on slice `mid_th`) via Phase-1 optimal policy `(aprime, hprime)` (`accumarray` + BLAS `D_mid * pi_z`) and evaluates $C^{\text{post}}_r = D_{1 \to j_{\text{p2}}} \mathbb{E}[V_{r, j_{\text{p2}}}(x_{j_{\text{p2}}}) \mid x_1]$ against inclusive `Policy.MigSeams.PreParenting.Origin.(HH_r).V_Mig_Origin` (when `PreParenting` is active), matching the exact cohort trajectory of $\bar{V}_{r, 1} = U^{\text{P1}}_r + C^{\text{post}}_r$.
3. **Horizon-Normalized Perceived Value Scale (Preventing `0.50`-Floor Variance Attenuation):**
   With Phase-1 and post-Phase-1 cumulative discount weights $W_{\text{P1}, r} = \sum_{t=1}^{j_{\text{p2}}-1} D_{1 \to t}$ and $W_{\text{post}, r} = \sum_{t=j_{\text{p2}}}^{J} D_{1 \to t}$, the raw present-biased perception $V^{\text{qh, raw}}_{r, 1} = \bar{V}_{r, 1} - (1 - \beta_{\text{qh}}) C^{\text{post}}_r$ spans a shorter effective discount horizon $W_{\text{P1}, r} + \beta_{\text{qh}} W_{\text{post}, r} < W_{\text{P1}, r} + W_{\text{post}, r}$. Rescaling back to full-lifecycle units before normalizing by time-consistent dispersion $V_{\text{scale}}$:
   $$\tilde{V}^{\text{qh}}_{r, 1}(\beta_{\text{qh}}) = \left(1 + \frac{(1 - \beta_{\text{qh}}) W_{\text{post}, r}}{W_{\text{P1}, r} + \beta_{\text{qh}} W_{\text{post}, r}}\right)\!\left(\bar{V}_{r, 1} - (1 - \beta_{\text{qh}}) C^{\text{post}}_r\right)$$
   preserves exact 0-ULP parity at $\beta_{\text{qh}} = 1.0$ while preventing variance shrinkage toward the `0.50` dispersion floor when Primate Metro exhibits both a strong Phase-1 wage advantage and mildly above-mean post-Phase-1 continuation.
4. **Non-Double-Counted McFadden / Small-Rosen Ex-Post Logit Regret & `PreParenting` Squeeze:**
   Under Extreme-Value Type-I taste shocks, the ex-post time-consistent expected utility loss from choosing under misperceived `u_row_qh` rather than true `u_row_tc` (including calibrated home-attachment `u_target_4x5` and `whanau_stay_pull`) equals the Kullback-Leibler divergence $D_{\text{KL}}(P^{\text{QH}}_{r, :} \,\|\, P^{\text{TC}}_{r, :}) \ge 0$ scaled by $\frac{\mathrm{d}V_1}{\mathrm{d}u} = \frac{V_{\text{scale}}}{0.18 \, \sigma_{\text{mig}}}$. Because $V_{r, 1}$ already embeds discounted `PreParenting` continuation, `Compute_Migration_Disruption_Ledger.m` records `Present_Bias_Regret_CE_Pct` strictly on Seam 1 (`Launch`) and `0.0` on time-consistent internal seams (zero `Aggregate` double-counting), while exposing `QH_Arrival_Stay_Squeeze_Pop_CE_Pct` ($-\sum_r \Delta s_{\text{Launch}}(r) \bar{V}^{\text{stay}}_r$) on `BySeam.PreParenting` alongside corrective outbound flows, pecuniary friction, disruption, and Tier-2 `Newcomer` whanau buffer loss.

### 3.5 Wave M7 Specification: Hazard-Zone Managed Retreat (`z_enc < 0 -> +abs(z_enc)`) & Stranded Equity

When `Enable_Lifecycle_Internal_Migration && Enable_Hazard_Retreat_Migration` is active (`Hazard_Buyout_Recovery_Share` $\lambda_{\text{buyout}} \in [0.0, 1.0]$) on signed productivity-parcel grids (`ReturnFn_SpatialHH_HazardRetreat.m`, where $z_{\text{enc}} > 0$ denotes clean ground and $z_{\text{enc}} < 0$ denotes an absorbing uninsured/floodplain parcel with productivity $z_{\text{act}} = |z_{\text{enc}}|$), active internal seams (`PreParenting`, `Midlife`, optional `EmptyNest`, `Retirement`) enforce four invariants:

1. **0-ULP Clean-Parcel & Disabled Invariance:**
   Clean states ($z_{\text{enc}} > 0$) execute the unmodified liquidation loop and diagonal-$z$ sparse seam blocks; enabling Wave M7 on purely positive `z_grid` profiles or evaluating $z_{\text{enc}} > 0$ slices across any $\lambda_{\text{buyout}} \in [0, 1]$ is bit-for-bit (`0-ULP`) invariant.
2. **Buyout/Haircut Liquidation & Clean-Parcel State Reset ($z_{\text{enc}} < 0 \to +|z_{\text{enc}}|$):**
   Stayers ($r' = r$) on $z_{\text{enc}} < 0$ incur zero transaction fee and remain in their absorbing hazard state. Cross-region movers ($r' \ne r$) liquidate compromised origin housing at recovery share $\lambda_{\text{buyout}}$:
   $$W^{\text{liq, haz}}_{s, r \to r'}(a, h) = a + \lambda_{\text{buyout}} (1 - \tau_{\text{tx}}) Q_r h - \kappa^{\text{pec}}_{s, r \to r'}$$
   and reset onto matched clean productivity $i_z^{\text{clean}} = \arg\min_k |z_r(k) - |z_r(i_z)||$ (`Clean_Z_Map`), evaluating $V^{\text{dest}}_{s, r'}(a^{\text{haz}}_{\text{conv}}(h'), h', \theta_c, z_{i_z^{\text{clean}}}) - \psi^{\text{dis}}_{s, r \to r'}$ across both Tier-1 and Tier-2 (`Anchored`/`Newcomer`) continuation surfaces.
3. **Adjoint Sparse Forward Mixing & `ReusePostParenting` Cache Guard:**
   `Precompute_HH_StationaryCache.m` routes off-diagonal hazard movers onto destination clean rows `(lo_a_haz / hi_a_haz, h'^*, theta_c, iz_clean)` via `Dest_Bracket_Lo_Haz` and `Dest_Bracket_WLo_Haz` (`< 1e-14` Markov column conservation), while `Solve_VFI_PhaseSplit.m` automatically invalidates `ReusePostParenting` seam caches whenever `Has_Hazard_Retreat` or $\lambda_{\text{buyout}}$ changes.
4. **Stranded-Equity & Trapped-Hazard Ledger Decomposition:**
   `Compute_Migration_Disruption_Ledger.m` decomposes arriving pre-seam hazard cohort mass (`Hazard_PreSeam_Cohort_Share`) into post-seam trapped hazard mass (`Trapped_Hazard_Share` $= \sum_{r, z<0} w_{s,r}(x) P_s(r \mid r, x)$) plus managed-retreat movers (`Hazard_Retreat_Mover_Share_Cohort`), alongside balance-sheet-infeasible lock-in (`Stranded_Infeasible_Hazard_Share`), uncompensated equity haircut (`Hazard_Exit_Haircut_PctGDP`), and whole-population hazard residence (`Trapped_Hazard_Pop_Share_Nat_Pol`).

### 3.6 Wave M8 Specification: Overseas Experience (`OE`) Diaspora Pool & Boomerang Return (`Enable_OE_Return_Migration`)

When `Enable_Lifecycle_Internal_Migration && Enable_Launch_Domestic_Mass_Flow && Enable_OE_Return_Migration` is active, youth emigrants choosing the external `Abroad` option (`column N_reg + 1` of `Pi_mig_4x5` at `Launch`) enter an auxiliary 3D forward-pass `DiasporaPool` (`[n_a1, n_h, N_z]`):

1. **0-ULP Disabled & Zero-Return Closed-Exit Parity:**
   Domestic `Launch` regional shares keep unit normalization ($\sum_r w_{j=1}(r) = 1$) while `Build_IntergenTransitionMatrix.m` emits skill-selected `OE_Diaspora_Dist_3D` with relative native-cohort mass $M^{\text{OE}}_1 = e_{\text{youth}} / (1 - e_{\text{youth}})$. Disabling `Enable_OE_Return_Migration` is `0-ULP` (`isequaln`) invariant; zero return hazards reproduce the closed-exit domestic steady state (`0.0` return shares).
2. **Overseas Deposit & Career Skill Evolution (`w_External`, `Q_External`):**
   `Precompute_HH_StationaryCache.m` evolves the overseas pool via sparse `[N_ahz x N_ahz]` Markov operator $\Gamma^{\text{OE}}$ combining deposit accumulation $a'_{\text{OE}} = (1 + r) a + \Delta t \max(0,\, s_{\text{OE}} w_{\text{External}} h |z| - \rho^{\text{rent}}_{\text{OE}} Q_{\text{External}})$, `dt`-invariant skill upgrading $p^{\text{up}}_{\text{step}} = 1 - (1 - p^{\text{up}}_{5\text{yr}})^{\Delta t / 5}$, and clean-parcel transitions ($z_{\text{enc}} > 0$).
3. **Endogenous Boomerang Return at `PreParenting` & `Midlife` (Zero Extra VFI Cost):**
   Overseas cohorts evaluate `{R1..RN, Stay_Abroad}` against solved continuation surfaces (`Policy.MigNewcomer.V_Phase2` under Tier 2, or `V_Stay_Origin` under Tier 1) at repatriated equity $a_{\text{ret}, r'}(a, h) = a - \kappa^{\text{OE}}_{\text{ret}} - \tau_{\text{tx}} Q_{r'} h$, entering Phase-2 `Newcomer` channels on clean parcels and conserving native cohort mass $\sum_r M^{\text{dom}}_j(r) + M^{\text{OE}}_j = 1 + M^{\text{OE}}_1$ across ages $1 \dots J$.
4. **Two-Margin Dynasty Telemetry (`Compute_Migration_Disruption_Ledger.m`):**
   Reports `BySeam.(sid).OE_Return_Inflow_Share`, `Delta_OE_Return_Inflow_Share`, `OE_Conditional_Return_Share_*`, and `Aggregate.OE_*` cumulative return and terminal domestic retention metrics.

---

## 4. Declarative YAML Schema (`Lifecycle_Migration`, Zero Magic Numbers)

Add a `Lifecycle_Migration` block to root profiles (`NZ_Dunedin1972`, `FI_Peruskoulu1967`, `SE_Grundskola1962`) with recursive inheritance into derived profiles (`NZ_GUiNZ2009`, `NZ_Ardern2017`, `FI_FBC1987`), mirroring `Educator_Workforce_Overlay`:

- **`Source_Anchor`:**
  - NZ: Stats NZ 2023 Census & IDI Subnational Internal Migration Estimates by 5-yr age group (ages 25–34, 40–49, 60–69); REINZ/MBIE housing transaction costs.
  - FI: Statistics Finland StatFin `11a6` / `muutl` Interregional Migration by 5-yr age group (2025 release).
  - SE: SCB Befolkningsstatistik internal migration by 5-yr age group & county/region.
- **`Observables`:**
  - `Housing_Tx_Cost_Rate`
  - `Midlife_Seam_Age` (physical years, default `42.0`; validated strictly inside `(age(j_s1_start), age(j_s2_end)]`)
  - Per-seam blocks keyed by semantic ID (`PreParenting`, `Midlife`, `EmptyNest`, `Retirement`):
    - `Enabled` (`true` for `PreParenting`, `Midlife`, `Retirement`; `false` for `EmptyNest`)
    - `Logit_Dispersion` ($\sigma_s$)
    - `Pecuniary_Move_Cost_4x4` (zero diagonal)
    - `Disruption_Utility_4x4` (zero diagonal)
- **`Structural_Lock`:**
  - `Enable_Lifecycle_Internal_Migration: false`
  - `Enable_Launch_Domestic_Mass_Flow: true`
  - Tier 2 (`Wave M5`): `Enable_Newcomer_Whanau_Ramp: false`, `Newcomer_Whanau_Init_Retention`, `Newcomer_Whanau_Rebuild_HalfLife_Yrs`
  - Wave M6: `Enable_Seam1_QuasiHyperbolic_Bias: false`, `Seam1_QuasiHyperbolic_Beta`
  - Wave M7: `Enable_Hazard_Retreat_Migration: false`, `Hazard_Buyout_Recovery_Share`

*Constraint:* Zero hardcoded numeric weights, costs, or age indices inside `.m` files; enforced via automated literal audit in unit tests.

---

## 5. Multi-Wave Implementation Roadmap (Subwave-Paced)

| Wave / Subwave | Scope & Files | Exit / Verification Gate |
| :--- | :--- | :--- |
| **M1.1** *(Docs / Neon)* | Lock branch `feat/lifecycle-internal-migration`, rename handoff to `docs/handoffs/HANDOFF_LIFECYCLE_INTERNAL_MIGRATION.md`, mark Wave M0 complete. | `python3 scripts/audit_doc_references.py` reports `TOTAL ISSUES: 0`. |
| **M1.2** *(Schema / Carbon)* | Add `Lifecycle_Migration` YAML blocks to root + derived profiles; extend `Load_Empirical_Profile.m` validator (diagonal-zero, positive dispersion, finite bounds, `Midlife_Seam_Age` bounds) and `DataSpec.Digest` exclusions. | 0-ULP `DataSpec.Digest` parity; all 128 existing tests green; `tests/output/` untouched. |
| **M1.3** *(Resolver / Carbon)* | Wire `Lifecycle_Migration` into `Apply_Empirical_Data.m`; implement `src/solvers/Resolve_Migration_Seam_Indices.m` (dynamic `dt = 5` / `dt = 3` binding, `seams(end) == Retirement`); add `tests/test_lifecycle_migration_schema_and_parity.m` with automated zero-magic-number literal audit. | Zero unapproved literals; dynamic seam indices verified for `dt = 5`, `dt = 3`, shifted `Params.Jr`, and `Midlife_Seam_Age` sweeps; baseline parity `< 1e-14`. |
| **Wave M2** | Implement `src/solvers/Apply_PhaseSeam_Migration_VFI.m` (with `(V_stay_by_reg, V_move_by_reg)` hook) and wire generalized $N$-seam backward pass into `Solve_VFI_PhaseSplit.m`. | Zero-mobility limit ($\kappa, \psi \to \infty$) matches disabled baseline `< 1e-13`; symmetric regions yield uniform $1/4$ probabilities when $\kappa = \psi = 0$. |
| **Wave M3** | Invert `PushForward_HH_Dist.m` to age-outer loop with sparse seam mixing; propagate post-`Launch` regional mass in `Build_IntergenTransitionMatrix.m`; couple post-migration cohort mass to GE aggregators and `Params.Pupil_Cohort_Mass_Vec`. | Mass conservation `< 1e-13` across every seam; scale-invariant SFC closure `< 1e-12` across `NZD`, `EUR`, and `SEK` twins. |
| **Wave M4** | Implement `src/ledgers/Compute_Migration_Disruption_Ledger.m` keyed by semantic `seam_id`; run comparative sweeps on `C01`, `C12`, `C73–C75`, `C78`, and `Midlife_Seam_Age` sensitivity. | Push vs. Pull decomposition balances identically; `C78 (neg)` shifts `Retirement` dynamically to new `Jr_int`; doc audit `TOTAL ISSUES: 0`. |
| **Wave M5 (Tier 2)** | Phase-2 `Anchored`/`Newcomer` 8-`PType` split and age-indexed `K_whanau_newcomer(j)` recovery ramp (resetting movers at both `PreParenting` and `Midlife`). | $\rho_{\text{init}} = 1.0$ matches Tier 1 to `< 1e-13`. |
| **Wave M6 (QH Bias)** | `Launch` present-bias wedge $\beta_{\text{qh}}$ and regret telemetry behind `Enable_Seam1_QuasiHyperbolic_Bias`. | $\beta_{\text{qh}} = 1.0$ matches time-consistent `Launch` to `< 1e-14`. |
| **Wave M7 (Hazard Retreat)** | Wire `z_enc < 0 -> +abs(z_enc)` clean-parcel retreat and $\lambda_{\text{buyout}}$ liquidation across active internal seams alongside `ReturnFn_SpatialHH_HazardRetreat.m`. | Clean parcels (`z_enc > 0`) are 0-ULP invariant; raising $\lambda_{\text{buyout}}$ monotonically reduces trapped-asset share. |
| **Wave M8 (OE Diaspora Returners)** | Carry skill-selected `Launch` emigrants in an auxiliary forward-pass `DiasporaPool` (`[n_a1, n_h, N_z]`) evolving at `w_External`/`Q_External`, with endogenous boomerang return logits into `{R1..R4, Stay_Abroad}` at `PreParenting` and `Midlife` behind `Enable_OE_Return_Migration` (zero extra VFI cost). | Zero return probability reproduces closed-exit baseline `< 1e-13`; SS1/SS2 housing cooling & ECE/school quality lift positively selected skill $h$ and deposit-equity $a$ return flows. |

---

## 6. Composition & Guardrails

- **Pattern C (`Enable_Gender_PType`):** `Apply_PhaseSeam_Migration_VFI.m` composes directly with Stage-2 per-gender seams (`F`, `M` independently) and Stage-1 predictor pooling at `j_s2_end + 1`.
- **Separate 7D/8D Tracking:** Keep the `phi1_ces`/`phi2_ces` fix (`ReturnFn_SpatialHH_SemiExo7D.m` / `SemiExo8D.m`) on its own commit/PR so Wave M1 baselines stay clean.
- **Golden Master Protection:** Never delete or overwrite `tests/output/`; place temporary unit-test files strictly in `tempname()`.
- **Shell Hygiene:** Write all code/patches via single-quoted heredocs (`cat <<'EOF'`) or standalone `.py` scripts—never nested `python3 -c '...'`, never `!` inside double quotes, and never unescaped `\n` interpolation.

---

## 7. Wave M5 (Tier 2) Kickoff Checklist for Next Chat

- **Tier-1 Baseline Ready (`feat/lifecycle-internal-migration`):**
  - Declarative `Lifecycle_Migration` schema & validation in `src/data/Load_Empirical_Profile.m` and flat `Params` routing in `src/config/Apply_Empirical_Data.m`.
  - Dynamic `dt`-invariant seam resolver (`src/solvers/Resolve_Migration_Seam_Indices.m`) and vectorized boundary operator (`src/solvers/Apply_PhaseSeam_Migration_VFI.m`) wired into `src/solvers/Solve_VFI_PhaseSplit.m`.
  - Sparse age-outer cross-region mixing (`src/solvers/Precompute_HH_StationaryCache.m`, `src/solvers/PushForward_HH_Dist.m`), `Launch` mass propagation (`src/solvers/Build_IntergenTransitionMatrix.m`), and `Pupil_Cohort_Mass_Vec` / fiscal mass coupling (`src/solvers/Resolve_Effective_HH_Pop_Shares.m`, `pipelines/Solve_IGW_Baseline_SteadyState.m`, `src/models/Compute_FiscalSolvency_And_Fertility.m`).
  - Read-only Push vs. Pull telemetry ledger (`src/ledgers/Compute_Migration_Disruption_Ledger.m`) and 5 new unit/integration test suites (`test_lifecycle_migration_schema_and_parity`, `test_phase_seam_migration_operator`, `test_vfi_phasesplit_migration_seams`, `test_forward_dist_migration_mixing`, `test_steadystate_ge_migration_closure`, `test_migration_disruption_ledger_and_sweeps` — 6 test files).
- **Files to Attach for Wave M5 (Switch to Carbon Before Coding):**
  1. `docs/handoffs/HANDOFF_LIFECYCLE_INTERNAL_MIGRATION.md`
  2. `src/solvers/Solve_VFI_PhaseSplit.m` and `src/solvers/Apply_PhaseSeam_Migration_VFI.m`
  3. `src/solvers/Precompute_HH_StationaryCache.m` and `src/solvers/PushForward_HH_Dist.m`
- **Wave M5 Scope (`Enable_Newcomer_Whanau_Ramp`):**
  - Split Phase-2 household `PType`s into `HH_<Reg>_Anchored` (stayers) and `HH_<Reg>_Newcomer` (movers at `PreParenting` or `Midlife` inside Phase 2) with age-indexed `K_whanau_newcomer(j)` exponential recovery ramp, passing `(V_p2_Anchored, V_p2_Newcomer)` into `Apply_PhaseSeam_Migration_VFI` and merging back to 4 `PType`s at `j_s2_end + 1` (`rho_init == 1.0` reproduces Tier 1 to `< 1e-13`).

---

## 8. Wave M5 (Tier 2) Completion & Wave M6 Kickoff Checklist

- **Wave M5 (Tier 2 `Enable_Newcomer_Whanau_Ramp`) Completed:**
  - `src/solvers/Solve_VFI_PhaseSplit.m` & `src/solvers/Apply_PhaseSeam_Migration_VFI.m`: 8-`PType` Phase-2 split (`HH_<Reg>_Anchored` vs. `HH_<Reg>_Newcomer`) with `dt`-invariant exponential `K_whanau(j)` recovery ramp, mover reset at both `PreParenting` and intra-Phase-2 `Midlife`, counterfactual `V_Mig_NoWhanauLoss` wedge capture, and `ReusePostParenting` parity.
  - `src/solvers/Precompute_HH_StationaryCache.m` & `src/solvers/PushForward_HH_Dist.m`: Dual-channel Phase-2 sparse forwarding (`GammaT` / `GammaT_Newcomer`), clean Phase-3 re-merge into canonical 4-region `StationaryDist.(HH_<Reg>)` (zero non-PType struct pollution), and `Newcomer_Share_Phase2_Reg` mass telemetry.
  - `src/ledgers/Compute_Migration_Disruption_Ledger.m`: Added `Newcomer_Share_Phase2_Reg` and `Whanau_Buffer_Penalty_CE_Pct` telemetry plus 4D/5D cross-boundary `Midlife` slice broadcasting.
  - `src/utils/enable_vfi_cpu_accel.m`: Added `onCleanup`-scoped `FORCE_VECTORIZED` guard (32x speedup on synthetic-handle GE closure test).
  - Unit & integration suites added: `tests/test_wave_m5_newcomer_whanau_vfi.m` and `tests/test_wave_m5_forward_and_ledger.m` (0-ULP disabled parity, `< 1e-13` parity at `rho_init == 1.0`, Phase-3 re-merge, `Midlife=36` reset, Educator/Fiscal closure, and ledger monotonicity).
- **Next Wave Completed Below (Wave M6 — `Enable_Seam1_QuasiHyperbolic_Bias`):**
  - Wired `Seam1_QuasiHyperbolic_Beta` ($\beta_{\text{qh}} < 1$) on post-Phase-1 continuation at `Launch` (`Build_IntergenTransitionMatrix.m`) and populated `Present_Bias_Regret_CE_Pct` in `Compute_Migration_Disruption_Ledger.m` ($\beta_{\text{qh}} = 1.0$ matches time-consistent `Launch` to `< 1e-14`).

---

## 9. Wave M6 Completion & Wave M7 Kickoff Checklist

- **Wave M6 (`Enable_Seam1_QuasiHyperbolic_Bias`) Completed:**
  - `src/solvers/Build_IntergenTransitionMatrix.m`: Master-gated YAML `Seam1_QuasiHyperbolic_Beta` ($\beta_{\text{qh}} \in (0.10, 1.0]$), optimal-path Phase-1 cohort forwarding (`1 -> j_s1_start`), horizon-normalized perceived `Launch` continuation $\tilde{V}^{\text{qh}}_{r, 1}$, and `IG_Diagnostics.Launch_QH` decomposition (time-consistent vs. present-biased matrices, regional shares, and McFadden KL ex-post decision regret).
  - `src/ledgers/Compute_Migration_Disruption_Ledger.m`: Populated non-double-counted `Present_Bias_Regret_CE_Pct` (and `_Cohort_CE_Pct` / `_BCurr_Yr`) on Seam 1 (`Launch`), `QH_Arrival_Stay_Squeeze_Pop_CE_Pct` on `PreParenting`, and aggregate Wave M6 telemetry on `Ledger.Aggregate` (zero magic numbers, literal audit clean).
  - `tests/test_wave_m6_launch_qh_bias.m`: Verified schema defaults across NZ/FI/SE twins, 0-ULP disabled and master-gate parity, `< 1e-14` parity at $\beta_{\text{qh}} = 1.0$, strict Primate Metro over-migration monotonicity across `dt = 3`, `dt = 5`, and Tier-2 `Newcomer` splits, and `PreParenting` arrival regret / corrective outbound churn.
- **Files to Attach for Wave M7 (`Enable_Hazard_Retreat_Migration`):**
  1. `docs/handoffs/HANDOFF_LIFECYCLE_INTERNAL_MIGRATION.md`
  2. `src/solvers/Apply_PhaseSeam_Migration_VFI.m` and `src/solvers/Solve_VFI_PhaseSplit.m`
  3. `src/solvers/Precompute_HH_StationaryCache.m` and `src/solvers/PushForward_HH_Dist.m`
  4. `src/models/ReturnFn_SpatialHH_HazardRetreat.m` (or hazard `z_enc < 0` overlay helper) and `src/ledgers/Compute_Migration_Disruption_Ledger.m`
- **Wave M7 Scope (`Enable_Hazard_Retreat_Migration`):**
  - Connect absorbing hazard-zone states (`z_enc < 0`) to active internal seams (`PreParenting`, `Midlife`, `Retirement`): movers relocating out of hazard parcels reset onto clean parcels (`+abs(z_enc)`) subject to YAML-owned buyout/haircut liquidation `Hazard_Buyout_Recovery_Share` ($\lambda_{\text{buyout}}$), and populate `Trapped_Hazard_Share` in `Compute_Migration_Disruption_Ledger.m` (clean parcels `z_enc > 0` remain 0-ULP invariant).

---

## 10. Wave M7 Completion & Wave M8 Kickoff Checklist

- **Wave M7 (`Enable_Hazard_Retreat_Migration`) Completed:**
  - `src/solvers/Apply_PhaseSeam_Migration_VFI.m`, `src/solvers/Solve_VFI_PhaseSplit.m`, & `src/solvers/Precompute_HH_StationaryCache.m`: Wired YAML-owned `Hazard_Buyout_Recovery_Share` ($\lambda_{\text{buyout}} \in [0, 1]$) liquidation and off-diagonal $z_{\text{enc}} < 0 \to +|z_{\text{enc}}|$ clean-parcel reset across all active internal seams (0-ULP clean-parcel & disabled invariance, literal-audit clean, `ReusePostParenting` cache-safe, and Tier-2 `Newcomer` compatible).
  - `src/ledgers/Compute_Migration_Disruption_Ledger.m`: Populated `Trapped_Hazard_Share`, `Trapped_Hazard_Cond_Share`, `Stranded_Infeasible_Hazard_Share`, `Hazard_Retreat_Mover_Share_Cohort`, `Hazard_Exit_Haircut_PctGDP`, and `Aggregate.Trapped_Hazard_Pop_Share_*` (zero magic numbers, literal audit clean).
  - `tests/test_wave_m7_hazard_retreat_migration.m`: Verified schema defaults across NZ/FI/SE twins, 0-ULP clean & disabled parity, sparse off-diagonal `z_enc` reset & interleaved grid permutation invariance, pointwise and equilibrium $\lambda_{\text{buyout}}$ monotonicity, `ReusePostParenting` cache guard, and Tier-2 composition.
- **Wave M8 Scope (`Enable_OE_Return_Migration` — Final Roadmap Wave):**
  - Track skill-selected `Launch` emigrants in an auxiliary forward-pass `DiasporaPool` evolving at external benchmarks (`w_External`, `Q_External`), with endogenous boomerang return logits into `{R1..R4, Stay_Abroad}` at `PreParenting` and `Midlife` behind `Enable_OE_Return_Migration` (zero extra VFI cost), and populate `OE_Return_Inflow_Share` in `Compute_Migration_Disruption_Ledger.m`.

---

## 11. Wave M8 Completion & Full Roadmap Sign-Off (Waves M0-M8)

- **Wave M8 (`Enable_OE_Return_Migration`) Completed:**
  - `profiles/{NZ_Dunedin1972,FI_Peruskoulu1967,SE_Grundskola1962,TEMPLATE_Profile}/profile.yaml`, `src/data/Load_Empirical_Profile.m`, & `src/config/Apply_Empirical_Data.m`: Added and validated 9 declarative `OE_*` parameters under `Lifecycle_Migration.Structural_Lock` (`Enable_OE_Return_Migration: false` by default across NZ, FI, and SE twins; `DataSpec.Digest` `0-ULP` invariant).
  - `src/solvers/Build_IntergenTransitionMatrix.m`, `src/solvers/Precompute_HH_StationaryCache.m`, & `src/solvers/PushForward_HH_Dist.m`: Wired skill-selected `OE_Diaspora_Dist_3D` launch tracking, sparse overseas deposit/skill evolution $\Gamma^{\text{OE}}$, `{R1..RN, Stay_Abroad}` boomerang return operators at `PreParenting` and `Midlife` (zero extra VFI cost, literal-audit clean, Tier-2 `Newcomer` & Wave M7 clean-parcel compatible), and exact `sum(OE_Ret_By_Reg_Tot)` cumulative return accounting.
  - `src/ledgers/Compute_Migration_Disruption_Ledger.m`: Populated `OE_Return_Inflow_Share`, `Delta_OE_Return_Inflow_Share`, `OE_Conditional_Return_Share_*`, `OE_Return_Flow_Reg_*`, and `Aggregate.OE_*` diaspora metrics.
  - `tests/test_wave_m8_oe_diaspora_return.m`: Verified multi-twin schema defaults, 0-ULP disabled isolation, exact zero-return closed-exit parity, overseas deposit/skill accumulation, positive `(h, a)` return selection, fixed-diaspora and dynasty `SS1`/`SS2` boomerang lift, Tier-2/Wave-M7/`dt = 5` composition, and ledger telemetry (`139/139` repository contract tests).
