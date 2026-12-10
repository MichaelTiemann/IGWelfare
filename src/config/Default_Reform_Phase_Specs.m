function Reform_Phase_Specs = Default_Reform_Phase_Specs(Params_SS0, Enable_SS2_Phase)
%% CANONICAL MULTIPHASE REFORM SPECIFICATION BUILDER (SS1 & SS2)
% File: src/config/Default_Reform_Phase_Specs.m
% Pure Tier-D helper returning the canonical SS1 (and optional SS2) reform structs
% from Params_SS0 without workspace side effects.

if nargin < 2 || isempty(Enable_SS2_Phase)
    Enable_SS2_Phase = false;
end

Regions = Params_SS0.Regions;
N_reg   = numel(Regions);

Reform_Phase_Specs = struct([]);

% --- PHASE 1 (SS1): Barnardos First-2000-Days + Montessori + Wealth/Estate Tax Rebalance ---
Reform_Phase_Specs(1).Code            = 'SS1';
Reform_Phase_Specs(1).Label           = 'B. High-Opportunity Reform + Montessori Mentoring (SS1)';
Reform_Phase_Specs(1).Intensity       = 1.0;
Reform_Phase_Specs(1).G_ece_stage1    = Params_SS0.G_ece1_sched(2);
Reform_Phase_Specs(1).G_ece_stage2    = Params_SS0.G_ece2_sched(2);
Reform_Phase_Specs(1).G_ece           = Params_SS0.G_ece1_sched(2);
Reform_Phase_Specs(1).YouthGrant      = Params_SS0.YouthGrant_sched(2);
Reform_Phase_Specs(1).tau_a           = Params_SS0.tau_a;
Reform_Phase_Specs(1).tau_a_firm      = Params_SS0.tau_a_firm_sched(2);
Reform_Phase_Specs(1).tau_k_firm      = Params_SS0.tau_k_firm_sched(2);
Reform_Phase_Specs(1).lambda_col_firm = Params_SS0.lambda_col_sched(2);
Reform_Phase_Specs(1).tau_b           = Params_SS0.tau_b_sched(2);
Reform_Phase_Specs(1).tau_l_delta     = 0.000;
Reform_Phase_Specs(1).r_delta         = -0.0012; % Empirical OECD 1.8 bps/pp Debt/GDP spread (-6.5 pp SS1 stabilization)
Reform_Phase_Specs(1).w_mult_vs_SS0   = []; % Solved endogenously via Solve_Spatial_GE_Loop
Reform_Phase_Specs(1).Q_mult_vs_SS0   = []; % Solved endogenously via Solve_Spatial_GE_Loop
Reform_Phase_Specs(1).Frac_struggling = Params_SS0.Frac_struggling_sched(2);
Reform_Phase_Specs(1).S_cohesion      = 112.0;

% Endogenous Labrousse-Perdereau Income x Geography bridge indexed to regional energy & rent pressure:
t_geo_ss1 = struct();
Q_vec_rps = cellfun(@(r) Params_SS0.Q_reg.(['HH_', r]), Regions);
e_vec_rps = cellfun(@(r) Params_SS0.ebar_energy.(['HH_', r]), Regions);
if N_reg == 5
    Q_nat_ref = mean(Aggregate_Rural_Regions(Q_vec_rps, Params_SS0, 'mean4'));
    e_nat_ref = mean(Aggregate_Rural_Regions(e_vec_rps, Params_SS0, 'mean4'));
else
    Q_nat_ref = mean(Q_vec_rps);
    e_nat_ref = mean(e_vec_rps);
end
for r_tg = 1:N_reg
    hk_tg = ['HH_', Regions{r_tg}];
    q_rel = Params_SS0.Q_reg.(hk_tg)       / max(1e-4, Q_nat_ref);
    e_rel = Params_SS0.ebar_energy.(hk_tg) / max(1e-4, e_nat_ref);
    m_tg  = 1.38 + 0.10 * e_rel + 0.32 * max(0.0, q_rel - 0.80);
    t_geo_ss1.(hk_tg) = round(Params_SS0.Transfer_Geo.(hk_tg) * m_tg, 4);
end
Reform_Phase_Specs(1).Transfer_Geo = t_geo_ss1;
Reform_Phase_Specs(1).super_age    = Params_SS0.Super_Age_SS1;

if Enable_SS2_Phase
    % --- PHASE 2 (SS2): 2050 Actuarial Liability Release, Debt-Sinking & PAYE Tax-Relief Harvest ---
    Reform_Phase_Specs(2).Code            = 'SS2';
    Reform_Phase_Specs(2).Label           = 'C. 2050 Actuarial Dividend & PAYE Tax-Relief Harvest (SS2)';
    Reform_Phase_Specs(2).Intensity       = 1.30;
    Reform_Phase_Specs(2).G_ece_stage1    = Params_SS0.G_ece1_sched(3);
    Reform_Phase_Specs(2).G_ece_stage2    = Params_SS0.G_ece2_sched(3);
    Reform_Phase_Specs(2).G_ece           = Params_SS0.G_ece1_sched(3);
    Reform_Phase_Specs(2).YouthGrant      = Params_SS0.YouthGrant_sched(3);
    Reform_Phase_Specs(2).tau_a           = Params_SS0.tau_a;
    Reform_Phase_Specs(2).tau_a_firm      = Params_SS0.tau_a_firm_sched(3);
    Reform_Phase_Specs(2).tau_k_firm      = Params_SS0.tau_k_firm_sched(3);
    Reform_Phase_Specs(2).lambda_col_firm = Params_SS0.lambda_col_sched(3);
    Reform_Phase_Specs(2).tau_b           = Params_SS0.tau_b_sched(3);
    Reform_Phase_Specs(2).r_delta         = -0.0036; % Empirical OECD 1.8 bps/pp Debt/GDP spread (-20.0 pp SS2 debt-sinking)
    Reform_Phase_Specs(2).w_mult_vs_SS0   = []; % Solved endogenously via Solve_Spatial_GE_Loop
    Reform_Phase_Specs(2).Q_mult_vs_SS0   = []; % Solved endogenously via Solve_Spatial_GE_Loop
    Reform_Phase_Specs(2).Frac_struggling = Params_SS0.Frac_struggling_sched(3);
    Reform_Phase_Specs(2).S_cohesion      = 126.0;

    psi_ret = Params_SS0.psi_retire_T;
    T0_vec  = cellfun(@(r) Params_SS0.Transfer_Geo.(['HH_', r]), Regions);
    T1_vec  = cellfun(@(r) Reform_Phase_Specs(1).Transfer_Geo.(['HH_', r]), Regions);
    T2_vec  = max(Params_SS0.T_reg_min_floor(1:N_reg), T0_vec + (1.0 - psi_ret) * (T1_vec - T0_vec));

    t_geo_ss2 = struct();
    for r_tg = 1:N_reg
        t_geo_ss2.(['HH_', Regions{r_tg}]) = T2_vec(r_tg);
    end
    Reform_Phase_Specs(2).Transfer_Geo = t_geo_ss2;
    Reform_Phase_Specs(2).super_age    = Params_SS0.Super_Age_SS2;

    if isfield(Params_SS0, 'tau_l_delta_SS2') && ~isempty(Params_SS0.tau_l_delta_SS2) && isfinite(Params_SS0.tau_l_delta_SS2)
        % Synchronize directly with Compute_FiscalSolvency_And_Fertility when Step 3 has evaluated exact SS2 solvency:
        Reform_Phase_Specs(2).tau_l_delta = Params_SS0.tau_l_delta_SS2;
    else
        sa2 = Reform_Phase_Specs(2).super_age;
        if sa2 < 65.0
            super_tax_cost = 0.0030 * (65.0 - sa2) + 0.00085 * ((65.0 - sa2) ^ 2);
        else
            super_tax_cost = 0.0028 * ((sa2 - 65.0) ^ 1.30);
        end
        debt0_rps = 0.42;
        if isfield(Params_SS0, 'DataSpec') && isstruct(Params_SS0.DataSpec) && isfield(Params_SS0.DataSpec, 'Macro') ...
                && isfield(Params_SS0.DataSpec.Macro, 'Public_Debt_GDP_Yr0')
            debt0_rps = Params_SS0.DataSpec.Macro.Public_Debt_GDP_Yr0;
        end
        paye_div_sh                       = min(1.0, max(0.45, (0.95 - debt0_rps) / 0.53));
        transfer_retire_tax_div           = 0.0040 * psi_ret * paye_div_sh;
        Reform_Phase_Specs(2).tau_l_delta = -0.0175 * paye_div_sh - transfer_retire_tax_div + super_tax_cost;
    end
end

end
