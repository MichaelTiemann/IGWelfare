# From MONIAC to Economic Tomography

**Author:** Michael Tiemann (`mdtiemann@gmail.com`)  
**Date:** December 2026 | **Code & Replication Repository:** [github.com/MichaelTiemann/IGWelfare](https://github.com/MichaelTiemann/IGWelfare)

**Disclaimer:** No people nor organizations mentioned herein have endorsed this work unless stated otherwise. This is the work of the author, and all errors and omissions are his alone.

**In 1949**, a New Zealand electrical engineer turned economist named Bill Phillips faced a problem that still haunts macroeconomics: how to make simultaneous feedback loops visible to the human eye. On paper, Keynes's national income equations looked tidy enough, yet even trained economists struggled to intuit what happened when taxes, savings, investment, interest rates, and foreign trade all moved at once—each pushing and pulling on the others in real time.

Phillips's answer was pure engineering genius. Working in a Croydon garage with Perspex sheets, fishing line, floats, sluice valves, and the windscreen-wiper motor from a surplus Lancaster bomber, he built **MONIAC**—the Monetary National Income Analogue Computer. Rather than hiring rooms full of human calculators to iterate seven coupled differential equations, Phillips delegated the mathematics to gravity and $`\approx 10^{25}`$ molecules of colored water. Open the tax valve or tighten the money supply, and the water itself found the new simultaneous equilibrium instantly, tracing national income and interest rates on a mechanical plotter as seven interconnected tanks rose and fell together.

Yet hidden inside MONIAC's elegance was a structural limit that no amount of extra Perspex could fix. Even though seven distinct macroeconomic channels fed the machine, **water is a single-dimensional substance**. Every drop in the system measured one homogeneous scalar: nominal dollar flow. A milliliter of red water passing through the government-spending pipe was physically indistinguishable from a milliliter in private investment or export receipts. The machine could tell you *how much* water was circulating, not whether it was building a hydroelectric dam, patching a burst sewer main for the third time, or inflating urban house prices while hollowing out provincial towns.

---

## Turning Off the Plumbing—and Steering by Cash Camouflage

MONIAC was eventually switched off for a sensible reason and a disastrous one. The sensible reason was the arrival of digital computers, which could run larger systems of equations without leaking onto the floor of the London School of Economics. The disastrous reason was institutional: as public finance modernized, governments mistook *simplifying the dashboard* for *simplifying the economy*.

Instead of watching coupled stocks and flows interact, fiscal governance collapsed onto a single thin headline dial—short-term operating cash balance (`OBEGAL`). Once a Cabinet steers primarily by three-year cash flow, the economy's control knobs quietly lose calibration. You can make the cash dial look virtuous on budget night simply by starving preventive maintenance, underinvesting in early-childhood capability, or letting municipal and household balance sheets absorb costs that disappear off the Crown's immediate ledger.

Even the most watched ratio in public finance—sovereign Debt-to-GDP—quietly breaks under thin cash scoring. Parliamentary budgets treat Debt-to-GDP as a one-dimensional scalar moved by departmental cash cuts against a frozen GDP baseline. Applying blind cash-flow austerity to bring down Debt-to-GDP is like prescribing nineteenth-century leeches to lower a fever: it calms a surface reading while draining the patient's vital strength. In reality, debt $`D_t(\mathbf{u})`$ and real output $`Y_t(\mathbf{u})`$ co-evolve under any policy vector $`\mathbf{u}`$:

$$
\Delta \left( \frac{D_t}{Y_t} \right) = \frac{D_t(\mathbf{u}) - D_{0,t}}{Y_{0,t}} + D_t(\mathbf{u}) \left( \frac{1}{Y_t(\mathbf{u})} - \frac{1}{Y_{0,t}} \right)
$$

Cutting investment in children, preventive maintenance, or international treaty commitments books a small near-term cash saving while eroding future productivity and terms of trade. That weakens tax revenue in the numerator and shrinks real GDP in the denominator—pushing Debt-to-GDP *higher* than baseline over time. Coordinated upfront investment accepts a bounded near-term cash trough so that avoided crisis bills, stronger earnings, and higher real output move both lines in the right direction.

Twenty years of New Zealand Treasury's own Long-Term Fiscal Statements (`LTFM`, *He Tirohanga Mokopuna*, 2006–2025) record the slow-motion result. Even as successive governments worked to manage the annual cash budget—and even though migration, workforce participation, terms of trade, and interest rates all proved more favourable than early Statements assumed—a posture of "doing less with less" has kept New Zealand's 40-year Debt-to-GDP outlook frozen near `200%` of GDP from 2009 through 2025 while actual public debt climbed past `40%`. Meanwhile, holding the line on annual cash has quietly shifted obligations off the cash ledger into hollowed-out hard and soft infrastructure, depleted shock buffers, and an accelerating decay in healthcare capacity and response. Those deferred repairs, unmet clinical needs, and foregone capabilities are a very real kind of debt—one that compounds off-book until it lands back on the Crown balance sheet at a multiple of the original saving. When you steer a multi-stock system by a single flow gauge, every knob eventually moves in the wrong direction.

## From Seven Tanks to Seven-by-Seven Tomography

Inspired by MONIAC's elegance and explanatory power for its time, we have sought to update it with a transparent, open-source software implementation: `IGWelfare`.

Mindful to preserve the parsimony that makes a model understandable, yet careful to expose enough of the economics to serve policymakers and the public, `IGWelfare` expands MONIAC's seven scalar pipes to roughly $`7 \times 7`$ (30 to 50) coupled macro, spatial, and biophysical equations. To honor Phillips's insistence on physical conservation, `IGWelfare` follows a strict convention of quadruple-entry **stock-flow-consistent (`SFC`) accounting** across Households, Domestic Firms, Consolidated Crown and Local Government, and the Rest of World—closing every flow to machine precision so no obligation can quietly vanish off one ledger without reappearing dollar-for-dollar on another.

A single-fluid cash model works like an old X-ray machine, casting high-contrast shadows of dense materials onto film. Those machines worked miracles for seeing through skin—helping a surgeon locate where a bullet meets bone—but they go blind wherever overlapping tissues share similar densities. Implementing conserved digital plumbing across five New Zealand regions (`Rural_North`, `Rural_South`, `Small`, `Large`, `Auckland`), five native-unit resilience slacks (`S1`–`S5`), seven orthogonal hazard channels (`H1`–`H7`), and overlapping 25-year cohort-scarring liabilities (`OCL`) turns conventional macroeconomics into **economic tomography**. Underneath those planes runs a **five-sector real economy**—primary tradables, knowledge and high-value tradables, domestic market services and housing, the non-market public commons (pairing soft human and civic infrastructure with hard water, transport, and grid trunks), and sovereign defence—all physically activated by a shared energy-and-exergy spine. Suddenly, cross-sectional detail emerges that single-mode aggregates literally cannot see: a national average that looks calm while a provincial infrastructure trunk sits millimeters from failure, or a balanced Crown budget built atop a cohort quietly slipping across an after-housing-cost hardship cliff.

That biophysical spine also resolves a **valuation inversion** that **fundamentally breaks** conventional macro models: **abundance**. Like gimbal lock in navigation—where Euler angles track smoothly near the horizon but lose a degree of freedom and seize up at the poles—models built around scarcity and gross turnover lose resolution the moment marginal costs approach zero. When an economy electrifies atop firmed renewable capacity, energy shifts from an imported recurring expense toward a capital-backed domestic endowment delivering nearly three times the useful work per unit of primary energy. Fuel imports and retail energy bills shrink, and a single-gauge GDP model can no longer distinguish energy abundance from an economic contraction—the same coordinate singularity that scores fewer prison beds, avoided hospital admissions, or open-source digital infrastructure as lost output because no recurring rent is billed. Upgrading the representation removes the discontinuity: because `IGWelfare` tracks physical useful work, household purchasing power, and external foreign-exchange balance on orthogonal planes alongside market turnover, abundance never locks the instruments. Cheaper, cleaner energy compresses mandatory household living costs, frees billions in annual foreign exchange, and compounds real living standards even as the bill for burning imported fuel disappears.

### What `IGWelfare` Delivers

> `IGWelfare` integrates economic tomography with economic telemetry. Calibrated across two to three past generations in New Zealand and validated without re-tuning against contemporary Nordic peers (Finland and Sweden), economic tomography traces the structural consequences of economic policies one to two generations ahead—showing how those underlying dynamics generate headline statistics such as debt and GDP. Economic telemetry provides immediate operational readings to maintain safe margins for error inside the economy's operating envelope while making steady speed toward long-term goals. Together, they test counterfactuals directly, identifying when mid-course alterations preserve, enhance, or quietly sacrifice long-term outcomes across competing constraints.
>
> `IGWelfare` is an impartial proving ground, yet uncompromisingly honest about fiscal, human, and physical reality. Built as an overlapping-generations model rather than a single-cohort lifecycle snapshot, it is temporally sensitive at two coupled levels: inside the forward-looking decisions of living households, and across the multi-decade transition paths connecting successive cohorts. It forces no ideology and fabricates no black-box shortcuts, enabling transparent evaluation of any serious proposal on identical terms across economic, demographic, spatial, biophysical, and temporal dimensions. Its greatest value is showing governments how policies reinforce or collide with one another—and pinpointing the exact horizon at which a policy changes in nature, flipping from cash-flow, GDP, or debt negative to positive (or vice versa).

---

## Beyond Dollars: Forward-and-Backward Evolution, Not Economic Myopia

Even a fifty-tank version of MONIAC, however, would still share one fatal limitation with Phillips's original machine: **water only flows forward in time**. Gravity can tell you *"what now?"*—if I tighten this valve today, where does the fluid sit five minutes later? It cannot tell you *"what if?"* in an economy inhabited by thinking people who look ahead while carrying the scars of the past.

`IGWelfare` crosses that boundary by coupling its $`7 \times 7`$ macro-spatial plumbing to a two-equation **Mean Field Game** spanning `27` overlapping generations across a `[61, 7, 9, 7]` household state space (`27 × 61 × 7 × 9 × 7 = 726,327` states per region; `3,631,635` across five regions):

* **Backward value propagation (the Hamilton–Jacobi–Bellman PDE):** Flows *backward* from future decades to today. A 30-year-old household alters its saving, human-capital investment, housing decisions, and emigration risk *now* based on the tax rules, infrastructure integrity, and tail hazards it expects to face twenty years from now.
* **Forward distribution propagation (the Kolmogorov PDE):** Flows *forward* from today into future decades, pushing the actual mass of living and unborn cohorts across wealth, capability, and regions as those household choices accumulate into tomorrow's tax base, productivity, and social load.

Policy no longer operates on a one-dimensional pipe of dollars; it evolves across a coupled **policy surface** of wealth, human capability, geography, and time, inside a multi-sector economy with sovereign authorities and responsibilities. That geometry also shines a sharp ray of light onto why myopic `OBEGAL` decisions do so much quiet damage. Cash budgeting treats time like a flat ledger where pausing a capital or capability commitment for one three-year parliamentary term—and "catching up once the books look better"—merely shifts the same line item to a later column. In reality, an economy carrying state-dependent buffers and shocks evolves as a **Dyson time-ordered propagator**:

$$
\mathbf{X}_T = \mathcal{T}\exp\left( \int_0^T \left( \alpha_{\mathrm{inst}}(t) \, \hat{\mathcal{L}}_{\mathcal{R}} + \hat{\mathcal{L}}_{\mathcal{H}}(t) \right) dt \right) \mathbf{X}_0
$$

Here $`\mathbf{X}_t`$ is the economy's full state vector, $`\hat{\mathcal{L}}_{\mathcal{R}}`$ is the resilience-and-capability generator switched on by institutional commitment $`\alpha_{\mathrm{inst}}(t) \in \lbrack 0, 1 \rbrack`$, and $`\hat{\mathcal{L}}_{\mathcal{H}}(t)`$ is the arriving shock generator. The time-ordering symbol $`\mathcal{T}`$ is the mathematical antidote to fiscal myopia: it records that *when* you act changes the state that receives every subsequent shock—while the backward Bellman wave immediately transmits a stalled term ($`\alpha_{\mathrm{inst}}(t) = 0`$) into households' expectations today. Skipping a single budget cycle to flatter `OBEGAL` does not merely delay a payoff; it bends the entire forward-backward trajectory and leaves living cohorts bracing for fragility before the next storm even arrives.

This may read like mathematical overkill for setting a national budget, yet consider two plain diagnostic facts: Treasury's *Long-Term Fiscal Statement* places New Zealand on a structurally unsustainable debt trajectory, while comparing the 1972 Dunedin Multidisciplinary Health and Development Study with the 2009 *Growing Up in New Zealand* longitudinal study shows younger cohorts faring materially worse than their predecessors—breaking generations of steady progress. To a neutral observer, it increasingly appears that successive governments have settled into administering managed decline rather than leading active recovery—letting incumbent politics, institutional amnesia, and short-term expediency run down the country's infrastructure and young people alike. Continuing to steer through a one-dimensional cash keyhole gives that fiduciary breakdown an easy alibi, rewarding postponement while disguising the cost of decay. Replacing that broken gauge with open-source tomography restores the first condition of accountability: making both the damage of drift and the dividends of active recovery impossible to ignore.

## Seven Equations That Change What a Government Can See

To match MONIAC's seven water tanks with a modern instrument panel, seven structural operators sit atop `IGWelfare`'s conserved plumbing and overlapping-generations core—two that expose compounding upside and non-market additionality, and five that guard against nonlinear breakdowns, mis-sequencing, and tail risk:

---

### 1. Topkis Supermodularity (The Upside Complementarity Engine)

$$
\Delta^{\mathrm{syn}} \Phi(\mathcal{A}, \mathcal{B}) = \Delta \Phi(\mathcal{A} + \mathcal{B}) - \Delta \Phi(\mathcal{A}) - \Delta \Phi(\mathcal{B}) > 0, \qquad \frac{\partial^2 W}{\partial u_i \, \partial u_j} > 0 \quad (i \neq j)
$$

Siloed ministries evaluating one budget bid at a time miss the compounding returns created when complementary investments move together—and equally underestimate the compounding damage of simultaneous austerity cuts. In `IGWelfare`, non-market channels amplify priced assets and lifetime productivity without requiring fabricated shadow prices: pairing safe active-mobility corridors with youth and civic club passports registers `NZD 0` of 4-year cash interaction, yet frees household time inside the conserved `168 hr/wk` weekly budget—generating `~+11 kFTE` of non-additive civic volunteer synergy, flipping all `63/63` active wellbeing indicators strictly positive, and unlocking `~+NZD 29B` in 25-year fiscal value (`Table 44C`). Out of sample in Finland, embedding modern multiliteracy and civic defense atop *Peruskoulu*, free school meals, and municipal early education delivers a `4.5x` wellbeing multiplier over running the same program without that foundation.

---

### 2. The `1 + 3 + 1` Five-Ring Observation Operator and Epistemic Nullspace Guard

$$
\Delta \eta^{\mathrm{plane}}_{76 \times 5}(\mathbf{u}) = \mathbf{P} \left( \left( \Delta \tilde{\mathbf{x}}_{\mathrm{nat}}(\mathbf{u}) \, \mathbf{1}_5^{\top} \right) \odot \mathbf{\Pi} \right), \qquad \mathbf{y}(\mathbf{u}) = g^{-1}\left( \eta_0 + \Delta \eta(\mathbf{u}) \right), \qquad \mathcal{I}_C = \ker H \mapsto \mathrm{NaN}
$$

Collapsing five orthogonal economic realities into one currency dial produces that same fiscal **gimbal lock**, throwing vital degrees of freedom into an invisible nullspace. Instead, a read-only downstream operator projects `28` native-unit physical channels across `Asset` (`1` core), `Time`, `Nature`, and `Innovation` (`+3` co-production triad), and `Resilience` (`+1` boundary absorber) onto `76` *Ngā Tūtohu Aotearoa* wellbeing indicators—while fencing off `13` unmodeled domains (`ker H = NaN`) against arbitrary shadow pricing. With loadings frozen out of sample across New Zealand and Finland, this observation operator exposes a complete rank reversal across our benchmark portfolio (`Table 44C` in [Document 1H](../../Document%201H.md)): every standalone cut that tops a four-year `OBEGAL` cash ranking sinks to the bottom of the table on hard structural observables—especially cuts to active transport, whose damage lands overwhelmingly in household time and shock resilience, nearly invisible to priced-asset ledgers. Full coordinated reform executes the exact mirror flip, moving from last place on four-year cash to first on both 25-year consolidated fiscal value and every modeled *Ngā Tūtohu Aotearoa* wellbeing indicator (while leaving unmodeled cultural and social domains explicitly blank rather than fabricated with shadow prices).

### 3. The Queueing-Pole Amplification Gate

$$
M_k(S_{k,t}) = \left( \frac{\epsilon_k + S_{k,t}}{\epsilon_k + S_{k,\mathrm{ref}}} \right)^{-\gamma_k}
$$

Because $`M_k^{\prime\prime}(S_{k,t}) > 0`$ is strictly convex for any $`\gamma_k > 0`$ and pole margin $`\epsilon_k > 0`$, running physical, ecological, clinical, energy, and balance-sheet buffers (`S1`–`S5`) close to zero looks deceptively cheap during calm weather—then multiplies fiscal and output damage nonlinearly the moment a shock arrives. It also explains why pre-emptive resilience is not an extra bill stacked on top of the status-quo budget, but a replacement posture that delivers stronger stabilization with *less* total Crown outlay.

### 4. The Sub-Critical Cascade Resolvent

$$
\mathbf{c}_t = \left( \mathbf{I}_7 - \mathbf{\Gamma}(\mathbf{S}_t) \right)^{-1} \mathbf{d}_t, \qquad \rho\left( \mathbf{\Gamma}(\mathbf{S}_t) \right) < 1
$$

Maps how a direct shock $`\mathbf{d}_t`$ in one domain—say, a cyclone or maritime chokepoint—ricochets into supply chains, health systems, and sovereign spreads via the state-dependent coupling matrix $`\mathbf{\Gamma}(\mathbf{S}_t)`$. Because $`(\mathbf{I}_7 - \mathbf{\Gamma})^{-1} \ge \mathbf{I}_7`$ entrywise, switching cascades completely off ($`\mathbf{\Gamma} = \mathbf{0}`$) proves a strict direct-impact lower bound (`Zero-Tier-3`—halving expected annual direct shock losses from `~1.1%` to `~0.6%` of GDP/yr in `Table 47` before a single contagion multiplier is turned on) so the economic case never rests on speculative cascade assumptions.

### 5. The Reverse Stress-Test Breaking Frontier

$$
\lambda^{\ast}_{\mathrm{RED}}(\mathbf{S}, \mathbf{r}) = \min \left\lbrace \lambda_{\mathrm{RED,FISCAL}}(\mathbf{S}, \mathbf{r}), \lambda_{\mathrm{RED,HARDSHIP}}(\mathbf{S}, \mathbf{r}) \right\rbrace
$$

Instead of guessing subjective probabilities for extreme polycrises, 60-step bisection along nine hazard rays (`H1`–`H9`) measures the exact shock multiple required to snap the system's operating envelope. Across both New Zealand (`NZ_Dunedin1972`) and its Finnish twin (`FI_FBC1987`), `Cohort_Hardship` is the binding wall on all nine rays—proving that vulnerable households fracture well before sovereign bond markets close.

Taken together, these three inner operators—congestion poles, sub-critical cascade thresholds, and finite breaking frontiers—do more than diagnose fragility: they inform the very nature of political permission, compromise, and the purpose of a government acting as fiduciary steward of the country, as discussed in [Document 1F](../../Document%201F.md) and [Document 5](../../Document%205.md). They are also elaborated from a more purely economic standpoint in [Document 3](../../Document%203.md).

### 6. The Policy-Surface Curvature 2-Form (Wedge Sequencing Commutator)

$$
\Delta^{\mathrm{comm}} = \oint_{\partial \Sigma} \omega_{\mathrm{ROV}} = \int_{\Sigma} d\omega_{\mathrm{ROV}} = \int \int_{\Sigma} \left( \frac{\partial \Psi_{\mathcal{H}}}{\partial \alpha} - \frac{\partial \Psi_{\mathcal{R}}}{\partial h} \right) d\alpha \wedge dh > 0
$$

While Topkis supermodularity measures the symmetric upside of moving complementary policies together, wedge curvature measures the antisymmetric cost of moving them in the wrong order. On the control plane spanned by resilience enactment $`\alpha \in \lbrack 0, 1 \rbrack`$ and shock arrival $`h \in \lbrack 0, 1 \rbrack`$, enacting reform *before* a shock versus rebuilding *after* traces opposite halves of a closed loop $`\partial \Sigma`$. Interpreted geometrically via Generalized Stokes' Theorem, that discrete path-ordering gap corresponds to an enclosed **curvature 2-form**: building slack beforehand pushes shocks onto the flat portion of $`M_k(S_k)`$, while rebuilding afterward pays the `2.75x` break-fix penalty against depleted buffers. By wedge antisymmetry ($`d\alpha \wedge dh = -dh \wedge d\alpha`$), reversing the order of operations flips the orientation of the surface—turning `NZD 169.2B` of preserved value (`NZD 645.8B` if delayed past three shocks) into permanent forgone loss. Generalized across 50 to 100 policy commitments $`(u_1, \dots, u_n)`$, the same exterior derivative yields the **policy-algebra curvature**:

$$
\mathbf{\Omega} = d\omega = \sum_{1 \le i < j \le n} \Omega_{ij} \, du_i \wedge du_j, \qquad \Omega_{ij} = \frac{\partial \omega_j}{\partial u_i} - \frac{\partial \omega_i}{\partial u_j}
$$

Wherever $`\Omega_{ij} \approx 0`$, two policy lanes are structurally separable and can be closed independently by separate ministries or citizens' assemblies. Wherever $`\Omega_{ij} \neq 0`$, the magnitude $`\vert \Omega_{ij} \vert`$ prices the exact cost of mis-sequencing, and $`\mathrm{sgn}(\Omega_{ij})`$ tells Cabinet which commitment must move first.

### 7. The `1.0x` Precautionary Bellman Tail Operator

$$
V(x, s) = \max_{a \in \mathcal{A}(x, s)} \left\lbrace u(x, s, a) + \beta \left\lbrack (1 - \lambda)\,\mathbb{E}_{P}\left\lbrack V(x^{\prime}, s^{\prime}) \right\rbrack + \lambda\,\mathrm{CVaR}_{\alpha, P}\left\lbrack V(x^{\prime}, s^{\prime}) \right\rbrack \right\rbrack \right\rbrace
$$

where both the baseline expectation $`\mathbb{E}_{P}`$ and the left-tail expectation $`\mathrm{CVaR}_{\alpha, P}`$ (at tail level $`\alpha`$) are evaluated under the endogenous transition kernel $`P \equiv P(s^{\prime} \mid s, x, a)`$—the probability of shifting into regime $`s^{\prime}`$ given current regime $`s`$, physical and institutional state $`x`$, and choice $`a`$—with $`\lambda \in \lbrack 0, 1 \rbrack`$ weighting precautionary tail exposure against the routine average. Standard expected-value models average away low-probability shocks until a cliff is already crossed; a precautionary Bellman tail operator listens for regime-dependent left-tail risk before it breaks. That single antenna is simultaneously sensitive to the three structural exits a fiduciary must guard against—firms refusing irreversible onshore capital, households and young families choosing to domicile elsewhere, and insurance retreat (with the ordering and feedback dynamics across those failure modes examined in [Document 2A](../../Document%202A.md) and [Document 2R](../../Document%202R.md)).

---

Bill Phillips built MONIAC in 1949 because he knew policymakers could not govern an interconnected system they could not see, pushing the tools of his era to their limit. Nearly eighty years later, the core insight has not changed—the technology has. Moving from seven tanks of colored water to open-source, multi-generational tomography gives a small sovereign democracy what cash budgets stripped away: an honest instrument panel that turns daunting long-term fiscal truths into a solvable engineering challenge. It shows not only where the money flowed yesterday, but how the order and timing of today's choices can lift every region and generation still to come. We follow in his footsteps with sharper tools to help build a stronger future for New Zealand.
