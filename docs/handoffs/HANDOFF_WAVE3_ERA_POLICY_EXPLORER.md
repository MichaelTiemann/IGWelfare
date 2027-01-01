# Handoff — Wave 3: Historical Era Selector, 3-Step Policy Stepper & Switching-Cost Ledger

## Objective
Build the interactive and headless historical era comparison selector atop Wave 1 (`NZ_Ardern2017` + multi-level profile inheritance) and Wave 2 (`E01-E05`, `K01-K05`, `A01-A06`, `PolicyCatalog.Era_Matrix`, and `PolicyCatalog.Switching_Costs`).

## Core Architectural Features for Wave 3
1. **Reference Era Selector & Matched Initial-Condition Profiles:**
   - `KeyEnglish_2008_2017` (`era_key_english_2008_2017`) paired with `NZ_GUiNZ2009`.
   - `Ardern_2017_2023` and `Ardern_Keep2017Reforms_Counterfactual` paired with `NZ_Ardern2017`.
   - `Luxon_2023_2026` (`era_luxon_coalition_2023_2026`) paired with `NZ_Dunedin1972` / 2023 baseline.
2. **Three-Position Single-Policy Stepper (`Prior/Reform` <-> `Policy/Shock` <-> `Next/SS1`):**
   - Selecting a reference era loads its column `u_ref = PolicyCatalog.Era_Matrix(:, e_ref)`.
   - Each commitment row exposes a 3-state local perturbation relative to the active reference era:
     - **Prior / Historical Neighbor:** step that single commitment backward to the preceding government's setting `Era_Matrix(i, e_prev)` (isolating marginal repeal or retention effects, such as keeping `E03_social_investment_idi_bps` in 2018).
     - **Enacted Era Setting:** hold at `Era_Matrix(i, e_ref)`.
     - **Next / Constructive SS1 Frontier:** advance that single commitment to the next era or constructive `SS1` orientation (`SDGCat.Constructive_Orient(i)`), enabling apples-to-apples marginal Owen/Shapley attribution.
3. **Min/Max Historical Edge Envelopes:**
   - Expose one-click constructive upper/lower historical envelopes across `U_Eras` using `c_sgn .* max(c_sgn .* U_Eras, [], 2)` and `c_sgn .* min(c_sgn .* U_Eras, [], 2)` to contrast the best bipartisan durable stack (`E01 + E03 + E04 + K01 + A01 + A04 + constructive C-mirrors`) against actual flip-flop churn.
4. **Path-Dependent Startup, Wind-Down & Diaspora Churn Accounting (`commitment_switching_costs.csv`):**
   - Evaluate transition operators `du = u_next - u_prev` separately from stationary dial levels `u_next`:
     - Sunk startup outlay (`Startup_Sunk_BCurr`) on `max(0, c_i * du_i)`.
     - Unrecoverable wind-down/break-fee write-off (`WindDown_Sunk_BCurr`) and displaced specialist headcount (`WindDown_JobLoss_FTE`) on `max(0, -c_i * du_i)`.
     - Irreversible emigration ratchet (`Churn_Emig_Ratchet`) accumulating across back-and-forth repeal cycles (`0 -> +1 -> -1 -> +1`).
