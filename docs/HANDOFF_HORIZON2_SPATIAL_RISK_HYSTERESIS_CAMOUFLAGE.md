# Hand-Off Specification: Horizon 2 — Endogenous Insurance Retreat, Rates-Cap Sidecar, and Coupled De-Industrialization / De-Population Hysteresis

## 1. Context & Settled Horizon-1 Foundation (`resilience-spatial-slack`)

Horizon 1 resolved two coupled category errors that previously distorted `IGWelfare`'s spatial risk and fiscal-federalism analysis:

1. **UN SNA & Accrual Stock-Flow Separation (`PR #67` + Horizon 1):** Current-period annual operating and household welfare flows (`/yr`) are strictly separated from closing balance-sheet debt (`S5`), physical network condition (`S1`–`S4`), and human-capital stocks across the three HTML5 explorers, `Table 43B` (`8.0:1` matched-horizon annual operating ratio on `Sector 4B` preventive renewal), and static publication figures.
2. **Horizon-1 Spatial Stock-Flow Coupling (`Compute_Spatial_Slack_And_Mirage_Ledger.m` & `Eval_Spatial_Bellman_Exception.m`):**
   * **Three-Factor Endogenous Regional Recovery Half-Life:** Decomposes recovery duration $h_{1/2,e,r}^{\mathrm{eff}}$ into (i) unimpeded physical engineering throughput, (ii) kinetic capacity queueing above the local `RED` breaking frontier, and (iii) fiscal willingness/capacity to spend (`Kaikoura_Wlg_2016` NCTIR alliance ~`3.1–3.3` yrs vs. `Gabrielle_2023` `Rural_North` `6.85` yrs and `ChCh_2011` `Large` `34.6` yrs).
   * **Multi-Period Two-Zone Sub-Cell Scarring Carryover:** Preserves intra-regional sub-cell deficits across inter-shock calendar years while conserving regional mass $\alpha_{e,r}^{\mathrm{act}} S^{\mathrm{sub}}_{e,r,k} + (1 - \alpha_{e,r}^{\mathrm{act}}) S^{\mathrm{cmp}}_{e,r,k} = S_{e,r,k}$ to `< 1e-14`.
   * **`Phi_5(5)` LGFA Covenant Rationing & PV-Matched Ratepayer Extraction:** Under devolved fiscal federalism (`Phi_5 < 1`), exhausted local `S5` headroom rations local `S1`–`S3` physical rebuild (`Rural_North` post-rebuild `S1/S2` drops `0.185 -> 0.132` after `Gabrielle_2023` and `0.143 -> 0.085` after `Hormuz_Closure`) and extracts PV-matched 16-year municipal debt service via `ebar_energy` (`SL.OffBalanceSheet_Camouflage`), deepening `Table 43C` `Rural_North` welfare losses from `-7.82% -> -13.69% CE` (`Gabrielle_2023`) and `-11.51% -> -19.86% CE` (`Hormuz_Closure`).

---

## 2. Horizon-2 Architectural Pillars (Next Implementation Waves)

Horizon 2 moves from post-shock accounting diagnostics to **endogenous structural feedbacks** across household collateral, statutory council rate caps, and coupled regional industrial/demographic hysteresis—while deferring the public-facing interactive **Camouflage Explorer UI** to **Horizon 3** (unless light diagnostic plots are needed to validate Horizon 2).

### Wave H2-A: Endogenous Insurance Retreat & Absorbing Hazard-Zone Collateral State (`z_haz`)

* **Economic Phenomenon:** *"Once in a flood/hazard zone, always in a flood/hazard zone."* When repeated localized `S1/S2` exhaustion (`RED` band breaches) triggers private insurer retreat or Category-2/3 red-zoning, affected owner-occupiers suffer a permanent collateral haircut on regional property equity (`Housing_Q_Haircut_Pct_7` in `resilience_and_shocks.yaml`) and lose `LVR` borrowing/relocation liquidity.
* **VFI Toolkit Implementation Guardrail (Absorbing Markov Factor vs. Memoryless `e`):**
  * Do **not** use a memoryless i.i.d. `n_e` (`pi_e`) shock alone for flood-zone status, because `n_e` redraws independently every period and would allow a red-zoned property to revert to `non-flood` for free in $t + 1$.
  * Instead, model hazard-zone entry among vulnerable households as an arriving shock that transitions the agent into an **absorbing binary Markov factor** $z_{\mathrm{haz}} \in \{0, 1\}$ (activated only when `Enable_Insurance_Retreat_Overlay = true`, preserving `1.0x` `[61, 7, 9, 7]` baseline Kronecker dimensions when `false`):

$$
\mathbf{\Pi}_{\mathrm{haz}}(S_{r,1}, S_{r,2}) = \begin{bmatrix} 1 - p_{\mathrm{retreat}}(S_{r,1}, S_{r,2}) & p_{\mathrm{retreat}}(S_{r,1}, S_{r,2}) \\ 0 & 1 \end{bmatrix}
$$

  * Exiting $z_{\mathrm{haz}} = 1 \to 0$ occurs only upon inter-regional relocation or funded Category-3 buyout (`Phi_5 -> 1.0`), crystallizing the equity haircut $\Delta Q_{\mathrm{haz}}$ on household net worth `a` at the point of exit and capturing spatial collateral lock-in.

### Wave H2-B: Statutory Rates-Capping & Three-Waters Carve-Out Sidecar (`2–4%/yr` Cap Ratchet)

* **Institutional Target:** Models New Zealand's statutory non-water council rates cap (`2–4%/yr` target band, transitioning 2027–2029) alongside ring-fenced *Local Water Done Well* Water CCO charges and LGFA debt-to-revenue / net-interest-to-rates covenants (with Finnish `Valtionosuus` / `Arviointimenettely` twin parity).
* **Sidecar Architecture (`Compute_Local_Rates_And_Infra_Dividend_Ledger.m` extension):**
  * Sits strictly in the downstream fiscal/infrastructure sidecar (`0-ULP` VFI cost by default).
  * When acute `2.75x` reactive break-fix obligations and emergency debt service exceed capped general-rates growth, the council faces a binding two-margin squeeze:
    1. **Hidden Fee Carve-Out:** Shifts Three-Waters capex/opex onto uncapped volumetric and fixed water charges (`ebar_UAGC_reg`), raising regressive AHC incidence on `Q1` households even while headline "capped rates" appear compliant.
    2. **Preventive Renewal Cannibalization:** Rations steady-state `Sector 4B` preventive renewal (`0.613%` GDP/yr) to stay inside the cap + LGFA covenants, accelerating `S1` physical decay toward the `Eps_Pole_5` queueing singularity (`8.0:1` annual operating loss ratio).

### Wave H2-C: Coupled De-Industrialization & De-Population Hysteresis Loop (One Unified Fixed Point)

* **Core Principle (Two Sides of One Coin):** Provincial industrial exit (e.g., energy-, freight-, or primary-processing anchor closures when `S1`/`S4` buffers erode) and provincial demographic hollowing (`MigrationMatrix_5x6` young/skilled exit) must be solved **jointly in a single consistent hysteresis operator**, never as disconnected silos:
  1. **Dixit–Pindyck Sunk-Cost Asymmetric Entry/Exit on Regional Tradable Anchors (`Firm_r`):** In `Build_Resilience_VFI_Grids5D.m`, regional firms already carry binary/discrete productivity states `(z_firm_low, z_firm_high)` with transition rates `(p_up, p_dn)`. Couple `p_dn(r)` and sunk re-entry threshold `p_up(r)` to local `S1`/`S4` infrastructure reliability (`HVDC` / exergy cost / freight corridor integrity) and local `Sector 2` / `Sector 4A` skill density. Once an anchor plant crosses its abandonment trigger, re-entry requires overcoming a sunk-capital hysteresis band (`p_up << p_dn`), capturing *"once industry closes, it does not spontaneously return."*
  2. **Shared Regional Fixed-Cost Denominator & Tax-Base Death Spiral:** Industrial closure simultaneously removes high-wage regional labor demand (`w_reg`) and commercial/industrial rating-base contributions, concentrating fixed `Sector 4B` trunk-network and debt-service costs onto the remaining residential population $w_r(t)$.
  3. **Path-Dependent Demographic Update $w_r(t + 1)$:** Rising per-household rates/water overhead (`ebar_energy`) and falling high-skill job arrival push young and high-$h$ cohorts out via the `5x6` Gumbel migration operator, shrinking $w_r(t + 1)$ and further starving local firms of skilled labor.
  4. **Policy Stabilization Floor (Dual-Use Procurement & Ring-4 Regional Innovation):** Connect `IGWelfare`'s **dual-use sovereign/civilian capability procurement** and **Ring-4 innovation / clean-exergy (`phi_DC`, `SS2` `Sector 2`)** channels directly into the coupled fixed point as the demand-utilization and productivity floor that keeps provincial tradable anchors inside their survival basin—preventing both industrial exit and demographic hollowing simultaneously.

---

## 3. Deferred Horizon-3 Deliverable: Interactive Fiscal & Telemetry Camouflage Explorer

* Once Waves `H2-A` through `H2-C` settle, **Horizon 3** can surface `SL.OffBalanceSheet_Camouflage`, `Table 44C` `Sigma_Obs` sensor-darkening (`C31` NIWA/environmental telemetry cuts), statutory rates-cap water carve-outs, and regional collateral haircuts in an interactive **Headline Crown Ledger vs. Consolidated Regional Reality** explorer view.
* **Non-Negotiable Contract Checklists for All Horizon-2 Waves:**
  1. Declarative YAML ownership across `NZ_Dunedin1972` and `FI_FBC1987` (with automatic `NZ_GUiNZ2009` / `FI_Peruskoulu1967` inheritance and automated zero-magic-number literal audits in `tests/`).
  2. Strict `0-ULP` baseline invariance when Horizon-2 flags default to `false` (`Tables 1–43B`, `DataSpec.Digest`, and `1.0x` Kronecker grid dimensions preserved).
  3. Accrual stock-flow discipline (never adding multi-decade `CBAx` flow-PVs to balance-sheet debt or physical capital stocks; finite recovery bonds always PV-matched across lifecycle horizons).
  4. Run `python3 scripts/audit_doc_references.py` (`TOTAL ISSUES: 0`) and Protect `tests/output/` golden-master fixtures.
