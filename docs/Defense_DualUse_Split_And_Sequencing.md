# Domestic Dual-Use Retention vs. Offshore BoP Leakage & Non-Commutative Sequencing (`5-Sector` $\leftrightarrow$ `Ring 4` on `C33`)

*(Companion `Row-34 / C33` extension of the counter-clockwise `NW -> SW -> SE -> NE` system-to-fiscal architecture established in `Document 2T.md` Section `T7.4B` [`Fig_Doc2T_System_And_Fiscal_Bridge_Dunedin_22.png`], implemented via `src/ledgers/Compute_Defense_DualUse_And_Sequencing_Ledger.m` and `plots/Plot_Defense_DualUse_And_Sequencing.m` strictly read-only against the unmodified `M = 34` `Project_FourRing_Telescope.m` and `Compute_5Sector_Exergy_Equilibrium.m` engines)*

---

## 1. Fitting the Structural Pieces Together (`Sector 5` $\leftrightarrow$ `Sector 2` $\leftrightarrow$ `Ring 4`)

Rather than treating sovereign security (`C33`, `Sector_5_Defence`) and public discovery/telemetry (`C21` Callaghan / Business Finland, `C22` Marsden / Research Council, `C31` NIWA / SYKE Earth-marine-space telemetry) as competing line items in a single-year cash budget, `Compute_Defense_DualUse_And_Sequencing_Ledger.m` traces how they couple physically across the **5-Sector Small Open Economy (`SOE`)** and the **4-Ring Telescope**:

1. **The Balance-of-Payments Split ($`\sigma_{\mathrm{imp}}`$ vs. $`\theta_{\mathrm{dom}} = 1 - \sigma_{\mathrm{imp}}`$):**
   * In `Compute_5Sector_Exergy_Equilibrium.m` (`eq. 182`), every dollar of `S5` spending that leaves onshore ($`\sigma_{\mathrm{imp}} Y_{S5}`$) enters the current account directly as an unrequited foreign-exchange outflow, eroding `NFA/GDP` and lifting the economy-wide Schmitt–Grohé/Uribe sovereign risk spread $`r_{\mathrm{dom},t}`$.
   * Conversely, the onshore dual-use share ($`\theta_{\mathrm{dom}} Y_{S5}`$—maritime domain awareness, uncrewed surface/subsurface vehicles, SAR microsatellites, hydrometeorology, and cyber resilience) circulates inside domestic engineering benches (`Sector_2_Knowledge`), expanding high-skill exports ($`0.78\, Y_{S2}`$) that **earn the foreign exchange required to sustain unavoidable platform imports** while cutting `Ring 3` environmental/maritime observation noise ($`\Sigma_{\mathrm{obs}}`$).
2. **The Cohen–Levinthal Absorptive Gate ($`\theta_{\mathrm{dom}}(\Phi_{\mathrm{bench}})`$, `Panel C`):**
   * Declaring a "dual-use onshore procurement mandate" by fiat (`Column 3 / P5: Dual-Use Mandate Without R&D Bench`) fails if domestic `CRIs`, universities, and `z_h` firms have been hollowed out (`-C21`, `-C22`, `-C31`): without funded laboratory and telemetry benches, procurement agencies are forced back into turnkey foreign imports.
   * Finland (`FI_FBC1987`) enters its `3.0% GDP` NATO ramp with high onshore retention precisely because its public-private R&D bench (*Parliamentary R&D Funding Act `1092/2022`*, *VTT*, *Patria*, *ICEYE*) sits high on the $`\theta_{\mathrm{dom}}(\Phi_{\mathrm{bench}})`$ curve; when New Zealand (`NZ_Dunedin1972`) funds `+C21 + C22 + C31`, its achievable onshore maritime/space/ISR co-production climbs along the exact same structural schedule.

---

## 2. Why Policy Assembly Order Does Not Commute ($`\lbrack \mathcal{D}_{C33}, \mathcal{S}_{C21,22,31} \rbrack \neq 0`$, `Panel D`)

Even when two governments agree on the **exact same terminal statutory destination** (`3.0% GDP` security capability *plus* full `+C21 + C22 + C31` science and telemetry), the order in which those commitments are sequenced over `2026–2068` produces a large, strictly positive **Sequencing Commutator Wedge** ($`\mathcal{V}(\mathcal{D} \circ \mathcal{S}) - \mathcal{V}(\mathcal{S} \circ \mathcal{D}) > 0`$):

* **Order $`\mathcal{A}`$ (`Hardware First [Yr 0] + Initial Science Squeeze -> Rebuild R&D Later [Yr 8]`):**
  1. *Contract Vintage Lock-In:* Signing multi-decade `S5` capital tranches while the domestic bench is depleted ($`\Phi_{\mathrm{bench}} < 1`$) locks 20-year platform and sustainment contracts into high offshore FX leakage ($`\sigma_{\mathrm{imp}}`$).
  2. *Unbuffered `Sector 2` STEM Poaching (`eq. 139–144`):* Rapid `S5` expansion ahead of human-capital release triggers `unbuf_def_crowd`, pulling scarce engineers out of superlinear `Sector 2` export firms ($`1 + \eta_{S2}`$).
  3. *Lineage Hysteresis & Compounding Spreads (`eq. 190–194`):* Scientific lineage hysteresis (`1.28x` recovery time constant) slows the post-Year-8 R&D rebuild while early current-account deficits compound `NFA/GDP` debt-service spreads.
* **Order $`\mathcal{B}`$ (`Telemetry & R&D Bench First [Yr 0] -> Staged Dual-Use Ramp [Yr 4]`, the Finnish `2022 -> 2029` Sequence):**
  * Building `C31` maritime/hydrometric telemetry and `C21/C22` absorptive capacity *ahead* of peak `S5` procurement tranches raises $`\theta_{\mathrm{dom}}(t)`$ prior to contract lock-in, buffers `Sector 2` engineering supply, and expands `S2` export earnings in step with `S5` outlays—stabilizing `NFA/GDP` and sovereign borrowing costs across the entire 42-year horizon.
