# Design Specification: Backward Adjoint Economic & Wellbeing Kinematic Telemetry

**Status:** Architectural Design Specification (Ready for Branched Prototype Off Tier-1 `feat/lifecycle-internal-migration`)
**Placement:** Read-only downstream ledger (`src/ledgers/Compute_Kinematic_Adjoint_Telemetry.m`) — strictly zero mutation of `Params`, `V`, `Policy`, `StationaryDist`, or `jequaloneDist`, and zero extra Bellman solves.
**Architectural Role in `Document 2.md`:** Complements (does **not** replace) the seven MONIAC-parallel equations by completing the Mean Field Game PDE triad: **Forward Kolmogorov** (cohort mass flow) + **Backward Nonlinear HJB** (private precautionary expectations) + **Backward Linear Adjoint / Feynman–Kac** (public fiduciary provenance, Turbo Lag, and Turbo Power).

---

## 1. Case A: GDP Kinematics (Mass, Momentum, Force) & Shadow-GDP Potential

In `IGWelfare`'s solved cross-section, annual SNA output $`Y(t)`$ is the active working-age kinetic integral across regions $`r \in \lbrace 1, \dots, N_{\mathrm{reg}} \rbrace`$ and working cohorts $`j < J_r`$:

$$
Y(t) = \sum_{r=1}^{N_{\mathrm{reg}}} W_r(t) \sum_{j=1}^{J_r - 1} m_j \int Z_r\!\left(\Gamma_{f,r}(t)\right) \cdot h \, z \, \ell(x, r, j) \, d\mu_{r,j}(x, t)
$$

* **Active Economic Mass ($`M_{\mathrm{work}, r} = W_r m_j`$):** Working-age headcount and regional placement governed by the five lifecycle seams (`Launch`, `PreParenting`, `Midlife`, optional `EmptyNest`, `Retirement` at $`J_r`$).
* **Kinetic Momentum ($`p_r = M_{\mathrm{work}, r} \bar{v}_r`$):** People in productive regions supplying effective labor velocity ($`\ell h z`$) inside upgraded $`z_h`$ enterprises ($`Z_r`$).
* **Propulsion vs. Drag Forces ($`\dot{p}_r = F_{\mathrm{prop}} - F_{\mathrm{drag}}`$):** Ben-Porath adult training ($`I_h`$), freshly launched Age-20 skill $`h_1 = \psi(\theta_{c,\mathrm{launch}})`$, OE returners, and Guvenen $`z_l \to z_h`$ capital deepening opposed by skill depreciation ($`\delta_{hc}`$ + BODE3 morbidity), shelter/energy subsistence drag ($`Q_r, \bar{e}_r`$), and `Push`-driven seam liquidity cliffs.

### Backward Linear Adjoint (Feynman–Kac) Shadow-GDP Operator

Children ages 0–17 (`Stage 1` ECE and `Stage 2` School/Tuakana) contribute **zero instantaneous kinetic GDP** prior to Age-20 `Launch`, making underinvestment appear costless to a 3-year cash budget (`OBEGAL`). Using the exact precomputed sparse within-phase Tan operators `Cache.(HH_<Reg>).GammaT{jj}`, cross-region seam blocks `Cache.MigSeamOps`, and the `Launch` Jacobian from `Build_IntergenTransitionMatrix.m`, the backward linear adjoint solves for cohort shadow-GDP in milliseconds via pure sparse transpose matrix-vector products:

$$
Y_r^{\mathrm{shadow}}(x, j) = y_{\mathrm{kinetic}, r}(x, j) + \beta_{\mathrm{disc}} s_j \sum_{r^{\prime}} \mathbb{E}\!\left[ Y_{r^{\prime}}^{\mathrm{shadow}}(x^{\prime}, j+1) \,\middle|\, x, r, j \right] + \mathbf{1}_{j = j_{\mathrm{launch}}} \, \mathcal{J}_{\mathrm{dynastic}}\!\left(\theta_c \to h_1, \, 1 - \pi_{r \to \mathrm{Abroad}}\right)
$$

### Core Case A Gauges & Characteristic Closing Clocks ($`\tau`$)

| Telemetry Gauge | Physical / Structural Definition | Characteristic Clock ($`\tau`$) | Operational Action Signal |
| :--- | :--- | :--- | :--- |
| **Coil Charge Rate ($`\dot{U}_{\mathrm{child}}`$)** | Net `Stage 1` & `Stage 2` $`\theta_c`$ accumulation (vs. scarring) weighted by $`\partial Y^{\mathrm{shadow}} / \partial \theta_c`$ | Clock 1 (`3–5 yr` Year-5 ACC readout) predicting Clock 2 (`15–25 yr` kinetic harvest) | Invest / protect educator instructional lift (`Pay * FTE * Qual`) and *whānau* care buffer ($`K_{\mathrm{wh\bar{a}nau}}`$) |
| **Launch Wastegate Efficiency ($`\eta_{\mathrm{launch}}`$)** | Share of accumulated childhood potential retained onshore and matched into $`z_h`$ employment at Age 20 | Clock 1–2 (`3–10 yr`) | Tighten housing cooling ($`Q_r`$), `YouthGrant` deposit access, and regional $`z_h`$ job density to plug brain-drain leaks |
| **Mid-Career Kinetic Health ($`p_{\mathrm{mid}}`$)** | Age 35–54 output provenance plus net Ben-Porath / morbidity / seam-sorting force | Clock 1 (`1–5 yr`) + `20 yr` look-back provenance | Reduce BODE3 morbidity drag ($`\delta_{hc}`$), cut incompressible energy bills ($`\bar{e}_r`$), and keep `PreParenting`/`Midlife` mobility `Pull`-dominated |
| **Turbo Lag ($`\tau_{\mathrm{lag}}`$)** | Years from policy enactment to positive net kinetic $`\Delta Y(t) > 0`$ | Policy-specific (`1–3 yr` OE/housing/exergy vs. `15–20 yr` ECE/educator parity) | Sequence fast-spooling Act II levers alongside slow-spooling Act I capability coils |
| **Turbo Power ($`G_{\mathrm{boost}}`$)** | Discounted kinetic output multiplier $`\Delta \mathrm{PV}_{2\%}(Y) / \Delta \mathrm{PV}_{2\%}(\mathrm{Outlay})`$ | Clock 2 (`25 yr` `PV2%`) | Rank compounding power vs. short-term cash illusion |

---

## 2. Case B: Wellbeing Adjoint Comparison & GDP Mirage Detection

Replacing the per-period kinetic payoff $`y_{\mathrm{kinetic}, r}(x, j)`$ on the exact same backward adjoint operator with household flow utility plus native-unit 4-Ring (`Time`, `Nature`, `BODE3`) felicity weights produces a paired **Shadow-Wellbeing** surface $`W_r^{\mathrm{shadow}}(x, j)`$. Comparing Case A against Case B flags **GDP Mirages** directly:

* Policies that register `GREEN` on near-term kinetic GDP while pushing Case B into `AMBER` or `RED`—for example, raising retirement age to 70 (`-C78`, boosting 65–69 market hours while stripping `-36.2%` of *kuia/koroua* $`K_{\mathrm{wh\bar{a}nau}}`$ care and increasing `Push` relocation), reactive break-fix infrastructure spending, or unconditioned hyperscale datacenter load (`phi_DC = 0`).

---

## 3. Formal Probabilistic `GREEN` / `AMBER` / `RED` SOP-Recovery Gates

Every single-cohort gauge and every supermodular **Pair**, **Triad** (`Capability x Housing/Seams x z_h Builders`), and **Quad** (`+ Clean Exergy`) gate is scored by its probabilistic recovery margin under standard operating procedures (`SOP`) rather than arbitrary heuristic thresholds. Let $`\mathcal{E}`$ denote the safe operating envelope and $`p_{\mathrm{SOP}}(x_t) = \mathbb{P}(\text{restore / remain in } \mathcal{E} \mid x_t, \mathrm{SOP})`$ over the gauge's closing clock $`\tau`$:

$$
p_{\mathrm{SOP}}\left(x_t; \tau_{\mathrm{SOP}}\right) = \exp\!\left(-\int_t^{t + \tau_{\mathrm{SOP}}} h_{\mathrm{fail}}\left(x_s\right)\,ds\right) \cdot \mathbb{P}\!\left(x_{t + \tau_{\mathrm{SOP}}} \in \mathcal{E} \,\middle|\, x_t, u_{\mathrm{SOP}}, \mathrm{no~failure}\right)
$$

Crucially, $`p_{\mathrm{SOP}}`$ is a **race between two clocks**—the actuator's response lag $`\tau_{\mathrm{SOP}}`$ and the subsystem's remaining time-to-failure $`\tau_{\mathrm{fail}}(x_t)`$—separating two physical regimes:

* **Dispatchable Maintenance (`Sector 4B` Infrastructure):** Assets with known service lives and repair cadences enter `AMBER` when service is deferred past schedule. Each year of delay raises the failure hazard $`h_{\mathrm{fail}}(x_s)`$ and shrinks $`\tau_{\mathrm{fail}}`$, eroding $`p_{\mathrm{SOP}}`$ until failure outruns mobilization (`2.75x` reactive break-fix or catastrophic loss), yet a timely service call can still restore `GREEN` while $`\tau_{\mathrm{SOP}} \ll \tau_{\mathrm{fail}}`$.
* **Non-Dispatchable Pipeline (Fertility & NZ Super Solvency):** Because a newborn requires `20` years to reach Age-20 `Launch`, fertility carries an irreducible biological lag ($`\tau_{\mathrm{SOP,fert}} \ge 20\text{ yr}`$) that cannot be closed by an emergency service call. Composite gauges like NZ Super solvency depend on both **fast actuators** (productivity, $`z_h`$ upgrading, `Launch`/OE retention, $`\tau \approx 2\text{–}10\text{ yr}`$) and **slow actuators** (fertility, $`\tau \ge 20\text{ yr}`$): once fertility misses the controllability window for a near-term crunch, solvency stays out of `RED` only if the fast actuators have enough headroom to bridge the gap while fertility is restored for the next 20-year cohort.

| Status Band | Formal Probability Condition | Operational Interpretation & Governance Action |
| :--- | :--- | :--- |
| **`GREEN`** | $`x_t \in \mathcal{E}`$ | Operating fully inside the safe envelope with positive margin; let run under normal monitoring. |
| **`AMBER`** | $`x_t \notin \mathcal{E}`$ and $`p_{\mathrm{SOP}}(x_t) \ge 0.85`$ | Shifted off-center, but `SOP` implemented to spec restores `GREEN` at least **85%** of the time. Execute pre-agreed automatic stabilizers without reopening plenary negotiations. |
| **`AMBER` (Degrading Escalation)** | $`0.15 \le p_{\mathrm{SOP}}(x_t) < 0.85`$ | `SOP` mechanisms are visibly losing traction or deterioration is outpacing spec. Trigger immediate diagnostic audit of the binding Pair/Triad/Quad valve before hitting the failure wall. |
| **`RED`** | $`p_{\mathrm{SOP}}(x_t) < 0.15`$ *(Inverse Russian Roulette)* | Less than a **15%** chance of remaining inside the envelope under `SOP`. The subsystem has failed and **will get worse before it gets better**; trigger plenary reconvening and structural regime reset. |

---

## 4. Implementation & Verification Checklist (Branched Side-Thread)

1. **Initial Files to Attach:** `src/solvers/Precompute_HH_StationaryCache.m`, `src/solvers/PushForward_HH_Dist.m`, `src/solvers/Build_IntergenTransitionMatrix.m`, and `src/ledgers/Compute_Migration_Disruption_Ledger.m` (attach `Project_FourRing_Tomography.m` on Turn 2 for Case B).
2. **Duality Conservation Test (`< 1e-13`):** Verify that $`\langle \mu_1, Y^{\mathrm{shadow}}(\cdot, 1) \rangle`$ computed via the backward adjoint equals the forward stationary kinetic integral $`\sum_{r,j} \langle M_{r,j}, y_{\mathrm{kinetic},r,j} \rangle`$ to machine precision.
3. **Zero-Magic-Number Audit:** Route `0.85` / `0.15` SOP-recovery thresholds and clock bounds from declarative YAML/DataSpec rather than hardcoding literals inside `src/ledgers/Compute_Kinematic_Adjoint_Telemetry.m`.
