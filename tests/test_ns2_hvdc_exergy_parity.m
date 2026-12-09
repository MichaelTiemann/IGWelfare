function test_ns2_hvdc_exergy_parity()
%% WAVE NS2 PARITY, COMPLEMENTARY SLACKNESS & REGIONALIZED PHI_DC GATE
% File: tests/test_ns2_hvdc_exergy_parity.m
% Verifies for Compute_5Sector_Exergy_Equilibrium & Load_Sectoral_Exergy_Spec:
%   1. Exact 1e-12 Zero-Wedge & Unbinding-HVDC 1-Node Recovery across all 5 profiles
%      (NZ_Dunedin1972, NZ_GUiNZ2009, FI_Peruskoulu1967, FI_FBC1987, TEMPLATE_Profile)
%      and across unshocked, defence, NDC-enabled, and shocked+stabilizer regimes.
%   2. Exact 1e-12 4-Region ('4reg') vs 5-Region ('5reg') Macro & Nodal Invariance,
%      4-region MD5 SecSpec.Digest preservation, and Aggregate_Rural_Regions('mean4')
%      rollup consistency on M_Olig_Reg_TxN, Exergy_Gain_Reg_TxN, and Pi_Trade_TxN.
%   3. Jurisdiction-symmetric primary hydro flow direction ('S2N' in NZ vs 'N2S' in FI)
%      and KKT complementary slackness on capacity-constrained HVDC transfer & mu_HVDC_t.
%   4. SS0 Datacenter Wedge legibility (Y_SNA vs Y_ExDC divergence, S4B grid crowd-out,
%      dry-year thermal firming) and independent regional slider comparative statics
%      for (phi_DC_N, phi_DC_S) in [0, 1]^2.

Ensure_Workbench_Initialized();

profiles = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_Peruskoulu1967', 'FI_FBC1987', 'TEMPLATE_Profile'};
regimes  = {'SS0_LTFM', 'Phase2_Reform', 'SS0_Defence_3Pct', 'Phase2_Civic_Doc1E'};

zero_hvdc_opts = struct( ...
    'DC_Load_Sched_N', [0.0, 0.0, 0.0], ...
    'DC_Load_Sched_S', [0.0, 0.0, 0.0], ...
    'HVDC_Cap_MW',     Inf, ...
    'phi_DC_N',        0.0, ...
    'phi_DC_S',        0.0);

%% 1. EXACT 1e-12 ZERO-WEDGE / UNBINDING-HVDC RECOVERY AGAINST CLOSED-FORM 1-NODE REFERENCE
for kp = 1:numel(profiles)
    pid = profiles{kp};
    P4  = Configure_Model_Params(struct('Profile_ID', pid, 'dt', 3, 'Spatial_Mode', '4reg'));

    for kr = 1:numel(regimes)
        rc = regimes{kr};
        opt_case = zero_hvdc_opts;
        if kr == 4
            opt_case.Enable_NDC = true;
            opt_case.Enable_Contingent_Stabilizers = true;
            opt_case.ExogShocks = struct('World_Fossil_Spike', 0.8, 'Dry_Hydro_Shock', 0.9, ...
                'Export_ToT_Hit', 0.5, 'World_Rate_Shock_bps', 120.0, ...
                'HC_Realization_Lag', 0.4, 'S4A_Poaching_Shock', 0.3);
        end

        Eq2 = Compute_5Sector_Exergy_Equilibrium(P4, rc, opt_case);
        Ref = local_reference_1node_exergy(P4, rc, opt_case);

        assert(max(abs(Eq2.mu_HVDC_t)) == 0.0, ...
            sprintf('Unbinding HVDC must produce exact zero mu_HVDC_t (%s, %s).', pid, rc));
        assert(max(abs(Eq2.HVDC_Loss_Share_t)) == 0.0, ...
            sprintf('Infinite-capacity zero-wedge HVDC loss must vanish (%s, %s).', pid, rc));
        assert(max(abs(Eq2.DC_Enclave_SNA_BCurr_t)) == 0.0 && max(abs(Eq2.Y_SNA_BCurr_t - Eq2.Y_ExDC_BCurr_t)) == 0.0, ...
            sprintf('Zero DC wedge must have zero enclave SNA output (%s, %s).', pid, rc));

        chk_fields = {'K_N_Grid_BCurr_t', 'M_Olig_Grid_t', 'Exergy_Gain_Mult_t', ...
                      'Fossil_Import_BCurr_t', 'NDC_Outflow_BCurr_t', 'Paid_kFTE_Tx6', ...
                      'Y_Sector_SNA_Tx6', 'Y_SNA_BCurr_t', 'Exports_BCurr_t', ...
                      'Trade_Balance_BCurr_t', 'NFA_to_GDP_t', 'r_Sovereign_t', ...
                      'RER_NonTradable_t', 'E_Net_Norm_t'};
        for kf = 1:numel(chk_fields)
            fn = chk_fields{kf};
            err_inf = max(abs(Eq2.(fn)(:) - Ref.(fn)(:)));
            assert(err_inf < 1e-12, ...
                sprintf('Zero-wedge 1-node parity failed on %s (%s, %s): max diff = %.3e', fn, pid, rc, err_inf));
        end
        % Nodal markups and exergy multipliers must also collapse identically to 1-node scalar paths:
        assert(max(max(abs(Eq2.M_Olig_Node_Tx2 - Ref.M_Olig_Grid_t))) < 1e-12, ...
            sprintf('Nodal M_Olig failed to collapse to 1-node path (%s, %s).', pid, rc));
        assert(max(max(abs(Eq2.Exergy_Gain_Node_Tx2 - Ref.Exergy_Gain_Mult_t))) < 1e-12, ...
            sprintf('Nodal Exergy_Gain failed to collapse to 1-node path (%s, %s).', pid, rc));
    end
end

%% 2. 4-REGION VS 5-REGION ('4reg' vs '5reg') TOPOLOGY & ROLLUP INVARIANCE (1e-12)
for kp = 1:numel(profiles)
    pid = profiles{kp};
    D4  = Load_Empirical_Profile(pid, '4reg');
    D5  = Load_Empirical_Profile(pid, '5reg');
    S4  = Load_Sectoral_Exergy_Spec(D4);
    S5  = Load_Sectoral_Exergy_Spec(D5);

    assert(strcmp(S4.Digest, S5.Digest), ...
        sprintf('5reg sectoral projection altered canonical SecSpec.Digest for %s.', pid));
    assert(numel(S5.Exergy.gamma_h_reg) == 5 && abs(sum(S5.NDC.MtCO2e_2025_reg) - sum(S4.NDC.MtCO2e_2025_reg)) < 1e-12, ...
        sprintf('5reg MtCO2e_2025_reg conservation failed for %s.', pid));

    % Construct P4 and P5 through Layer-1 Apply_Empirical_Data (Apply_Policy_Regime 1x4 -> 1x5 upgrades in Wave NS3):
    P4 = Apply_Empirical_Data(Configure_Grid_And_Prefs(struct('Profile_ID', pid, 'dt', 3, 'Spatial_Mode', '4reg')), D4);
    P5 = Apply_Empirical_Data(Configure_Grid_And_Prefs(struct('Profile_ID', pid, 'dt', 3, 'Spatial_Mode', '5reg')), D5);

    Eq4 = Compute_5Sector_Exergy_Equilibrium(P4, 'Phase2_Reform', struct('Enable_NDC', true, 'phi_DC_N', 0.4, 'phi_DC_S', 0.7));
    Eq5 = Compute_5Sector_Exergy_Equilibrium(P5, 'Phase2_Reform', struct('Enable_NDC', true, 'phi_DC_N', 0.4, 'phi_DC_S', 0.7));

    assert(size(Eq4.M_Olig_Reg_TxN, 2) == 4 && size(Eq5.M_Olig_Reg_TxN, 2) == 5, ...
        'Regional exergy arrays must match N_reg columns.');
    assert(max(abs(Eq4.Node_Demand_Weights_1x2 - Eq5.Node_Demand_Weights_1x2)) < 1e-12, ...
        sprintf('2-node demand incidence weights drifted between 4reg and 5reg in %s.', pid));

    macro_fns = {'K_N_Grid_BCurr_t', 'M_Olig_Grid_t', 'Exergy_Gain_Mult_t', 'T_S_to_N_Share_t', ...
                 'mu_HVDC_t', 'Fossil_Import_BCurr_t', 'NDC_Outflow_BCurr_t', 'Y_SNA_BCurr_t', ...
                 'NFA_to_GDP_t', 'r_Sovereign_t', 'Pi_Trade_Tx4'};
    for kf = 1:numel(macro_fns)
        fn = macro_fns{kf};
        assert(max(abs(Eq4.(fn)(:) - Eq5.(fn)(:))) < 1e-12, ...
            sprintf('4reg vs 5reg macro/nodal invariance violated on %s in %s.', fn, pid));
    end

    % Verify Aggregate_Rural_Regions(..., 'mean4') maps 5-reg nodal projections back to 4-reg projections!
    M_reg_5to4  = Aggregate_Rural_Regions(Eq5.M_Olig_Reg_TxN, D5, 'mean4');
    Ex_reg_5to4 = Aggregate_Rural_Regions(Eq5.Exergy_Gain_Reg_TxN, D5, 'mean4');
    Pi_reg_5to4 = Aggregate_Rural_Regions(Eq5.Pi_Trade_TxN, D5, 'mean4');
    assert(max(abs(M_reg_5to4(:)  - Eq4.M_Olig_Reg_TxN(:)))      < 1e-12, 'M_Olig_Reg_TxN 5->4 rollup mismatch.');
    assert(max(abs(Ex_reg_5to4(:) - Eq4.Exergy_Gain_Reg_TxN(:))) < 1e-12, 'Exergy_Gain_Reg_TxN 5->4 rollup mismatch.');
    assert(max(abs(Pi_reg_5to4(:) - Eq4.Pi_Trade_TxN(:)))        < 1e-12, 'Pi_Trade_TxN 5->4 rollup mismatch.');
end

%% 3. JURISDICTION FLOW SYMMETRY (NZ S2N vs FI N2S) & HVDC KKT COMPLEMENTARY SLACKNESS
P_NZ = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'dt', 3));
P_FI = Configure_Model_Params(struct('Profile_ID', 'FI_FBC1987',     'dt', 3));

Eq_NZ_Base = Compute_5Sector_Exergy_Equilibrium(P_NZ, 'SS0_LTFM');
Eq_FI_Base = Compute_5Sector_Exergy_Equilibrium(P_FI, 'SS0_LTFM');

assert(strcmp(Eq_NZ_Base.Primary_Hydro_Dir, 'S2N') && all(Eq_NZ_Base.T_S_to_N_Share_t > 0), ...
    'NZ Cook Strait baseline HVDC flow must export South -> North (T_S_to_N > 0).');
assert(strcmp(Eq_FI_Base.Primary_Hydro_Dir, 'N2S') && all(Eq_FI_Base.T_S_to_N_Share_t < 0) && all(Eq_FI_Base.T_Primary_Flow_Share_t > 0), ...
    'Finland Fingrid P1/P2 baseline trunk flow must export North -> South (T_S_to_N < 0, T_Primary > 0).');

% Stress Cook Strait HVDC into binding congestion via heavy Auckland/North DC load & tighter link cap:
opts_bind_nz = struct('HVDC_Cap_S2N_Share', 0.14, 'DC_Load_Sched_N', [0.03, 0.12, 0.18], ...
    'DC_Load_Sched_S', [0.005, 0.015, 0.020], 'phi_DC_N', 0.0, 'phi_DC_S', 0.0, ...
    'ExogShocks', struct('Dry_Hydro_Shock', 0.6));
Eq_Bind = Compute_5Sector_Exergy_Equilibrium(P_NZ, 'SS0_LTFM', opts_bind_nz);

% Feasibility & KKT Complementary Slackness checks across all t = 1..T:
assert(all(Eq_Bind.T_S_to_N_Share_t <= Eq_Bind.HVDC_Cap_S2N_Share_t + 1e-12) && ...
       all(Eq_Bind.T_S_to_N_Share_t >= -Eq_Bind.HVDC_Cap_N2S_Share_t - 1e-12), ...
    'HVDC dispatch violated directional transfer bounds [-Cap_N2S, +Cap_S2N].');
assert(all(Eq_Bind.mu_HVDC_t >= 0.0) && any(Eq_Bind.mu_HVDC_t > 0.05), ...
    'Expected non-negative mu_HVDC_t with strictly binding positive shadow price under North Island DC surge.');

slack_s2n = Eq_Bind.HVDC_Cap_S2N_Share_t - Eq_Bind.T_S_to_N_Share_t;
slack_n2s = Eq_Bind.HVDC_Cap_N2S_Share_t + Eq_Bind.T_S_to_N_Share_t;
min_slack = min(slack_s2n, slack_n2s);
kkt_prod  = max(abs(min_slack .* Eq_Bind.mu_HVDC_t));
assert(kkt_prod < 1e-12, ...
    sprintf('HVDC KKT complementary slackness violated: max |min_slack * mu_HVDC| = %.3e', kkt_prod));

%% 4. SS0 DATACENTER WEDGE LEGIBILITY & REGIONALIZED (phi_DC_N, phi_DC_S) COMPARATIVE STATICS
Eq_ZeroDC = Compute_5Sector_Exergy_Equilibrium(P_NZ, 'SS0_LTFM', ...
    struct('DC_Load_Sched_N', [0, 0, 0], 'DC_Load_Sched_S', [0, 0, 0]));
Eq_Phi00  = Compute_5Sector_Exergy_Equilibrium(P_NZ, 'SS0_LTFM', ...
    struct('phi_DC_N', 0.0, 'phi_DC_S', 0.0, 'HVDC_Cap_S2N_Share', 0.16, ...
           'ExogShocks', struct('Dry_Hydro_Shock', 0.7)));
Eq_Phi10  = Compute_5Sector_Exergy_Equilibrium(P_NZ, 'SS0_LTFM', ...
    struct('phi_DC_N', 1.0, 'phi_DC_S', 0.0, 'HVDC_Cap_S2N_Share', 0.16, ...
           'ExogShocks', struct('Dry_Hydro_Shock', 0.7)));
Eq_Phi01  = Compute_5Sector_Exergy_Equilibrium(P_NZ, 'SS0_LTFM', ...
    struct('phi_DC_N', 0.0, 'phi_DC_S', 1.0, 'HVDC_Cap_S2N_Share', 0.16, ...
           'ExogShocks', struct('Dry_Hydro_Shock', 0.7)));
Eq_Phi11  = Compute_5Sector_Exergy_Equilibrium(P_NZ, 'SS0_LTFM', ...
    struct('phi_DC_N', 1.0, 'phi_DC_S', 1.0, 'HVDC_Cap_S2N_Share', 0.16, ...
           'ExogShocks', struct('Dry_Hydro_Shock', 0.7)));

idx50 = find(Eq_Phi00.Years == 2050, 1);
idx32 = find(Eq_Phi00.Years == 2032, 1); % Peak dry-hydro shock window

% 4a. Unbacked SS0 DC wedge inflates enclave SNA while crowding S4B, tightening dry-year thermal, and hurting non-DC output:
assert(Eq_Phi00.DC_Enclave_SNA_BCurr_t(idx50) > 2.5 && ...
       Eq_Phi00.Y_SNA_BCurr_t(idx50) > Eq_Phi00.Y_ExDC_BCurr_t(idx50) + 2.5, ...
    'SS0 datacenter wedge must create an explicit Y_SNA > Y_ExDC enclave divergence.');
assert(Eq_Phi00.S4B_Grid_Crowd_Share_t(idx50) > 0.08 && Eq_ZeroDC.S4B_Grid_Crowd_Share_t(idx50) == 0.0, ...
    'Unbacked SS0 datacenter load must trigger positive Sector 4B grid crowd-out.');
assert(Eq_Phi00.Fossil_Import_BCurr_t(idx50) > Eq_ZeroDC.Fossil_Import_BCurr_t(idx50), ...
    'Unbacked SS0 datacenter load must raise fossil thermal peaking imports relative to zero-DC baseline.');

% 4b. Asymmetric island conditionality: phi_DC_N = 1 selectively relieves North node & Cook Strait S->N congestion:
dM_N_from_phiN = Eq_Phi00.M_Olig_Node_Tx2(idx32, 1) - Eq_Phi10.M_Olig_Node_Tx2(idx32, 1);
dM_S_from_phiN = Eq_Phi00.M_Olig_Node_Tx2(idx32, 2) - Eq_Phi10.M_Olig_Node_Tx2(idx32, 2);
dM_S_from_phiS = Eq_Phi00.M_Olig_Node_Tx2(idx32, 2) - Eq_Phi01.M_Olig_Node_Tx2(idx32, 2);
assert(dM_N_from_phiN > 0.03 && dM_N_from_phiN > 3.0 * abs(dM_S_from_phiN), ...
    'North conditionality dial phi_DC_N = 1 must primarily compress North Island nodal scarcity markup.');
assert(dM_S_from_phiS > 0.02, ...
    'South conditionality dial phi_DC_S = 1 must compress South Island nodal scarcity markup.');
assert(Eq_Phi10.mu_HVDC_t(idx50) < Eq_Phi00.mu_HVDC_t(idx50), ...
    'Developer-backed North Island firming (phi_DC_N = 1) must relieve S->N Cook Strait HVDC shadow price mu_HVDC.');

% 4c. Full conditionality (phi_DC = [1, 1]) unlocks K_N additionality, dry-year interruptibility, and BoP/NFA improvement:
assert(Eq_Phi11.K_N_Grid_BCurr_t(idx50) > Eq_Phi00.K_N_Grid_BCurr_t(idx50) + 4.0, ...
    'Full developer additionality (phi_DC = [1, 1]) must add >4 BCurr of renewable grid capital K_N by 2050.');
assert(all(Eq_Phi11.DC_Interrupt_Share_Tx2(idx32, :) > 0) && all(Eq_Phi00.DC_Interrupt_Share_Tx2(idx32, :) == 0), ...
    'Dry-year compute interruptibility must activate when phi_DC > 0 and equal zero when phi_DC == 0.');
assert(Eq_Phi11.S4B_Grid_Crowd_Share_t(idx50) < 0.25 * Eq_Phi00.S4B_Grid_Crowd_Share_t(idx50), ...
    'Full conditionality must eliminate unbacked DC crowd-out of Sector 4B public infrastructure.');
assert(Eq_Phi11.Fossil_Import_BCurr_t(idx50) < Eq_Phi00.Fossil_Import_BCurr_t(idx50) && ...
       Eq_Phi11.NFA_to_GDP_t(end) > Eq_Phi00.NFA_to_GDP_t(end), ...
    'Full datacenter conditionality must cut fossil FX drain and improve terminal NFA/GDP.');

fprintf('[PASS] test_ns2_hvdc_exergy_parity: 1e-12 1-node & 4reg/5reg parity, KKT mu_HVDC slackness, NZ S2N / FI N2S symmetry, and (phi_DC_N, phi_DC_S) physics verified.\n');
end

%% --- LOCAL CLOSED-FORM PRE-NS2 1-NODE REFERENCE SOLVER (EXACT WAVE 6 EQUATIONS) ---
function Out = local_reference_1node_exergy(Params, RegimeCode, Opts)
SecSpec = Load_Sectoral_Exergy_Spec(Params.Profile_ID);
Ex      = SecSpec.Exergy;
NDC     = SecSpec.NDC;
SOE     = SecSpec.SOE;
MT      = SecSpec.MacroSector_Table;

if isfield(Opts, 'ExogShocks') && isstruct(Opts.ExogShocks)
    Shk = Opts.ExogShocks;
else
    Shk = struct();
end
gv = @(S, f, d) local_gv(S, f, d);

s_hc    = max(0.0, gv(Shk, 'HC_Realization_Lag',   0.0));
s_staff = max(0.0, gv(Shk, 'S4A_Poaching_Shock',   0.0));
s_oil   = max(0.0, gv(Shk, 'World_Fossil_Spike',   0.0));
s_hydro = max(0.0, gv(Shk, 'Dry_Hydro_Shock',      0.0));
s_tot   = max(0.0, gv(Shk, 'Export_ToT_Hit',       0.0));
s_rbps  = max(0.0, gv(Shk, 'World_Rate_Shock_bps', 0.0));

stab_on    = logical(gv(Opts, 'Enable_Contingent_Stabilizers', 0.0));
enable_ndc = logical(gv(Opts, 'Enable_NDC', gv(Params, 'Enable_NDC', 0.0)));

eff_hc    = s_hc    * (1.0 - 0.42 * stab_on);
eff_staff = s_staff * (1.0 - 0.62 * stab_on);
eff_oil   = s_oil   * (1.0 - 0.45 * stab_on);
eff_hydro = s_hydro * (1.0 - 0.58 * stab_on);
eff_tot   = s_tot   * (1.0 - 0.48 * stab_on);
eff_rbps  = s_rbps  * (1.0 - 0.40 * stab_on);

Years  = (2026:1:2086)';
t_col  = Years - 2026;
tau_60 = t_col / 60.0;

oil_pulse   = eff_oil   * (0.45 + 0.55 * exp(-((t_col - 6.5)  / 4.5) .^ 2));
hydro_pulse = eff_hydro * (0.40 + 0.60 * exp(-((t_col - 6.0)  / 3.8) .^ 2));
tot_pulse   = eff_tot   * (0.55 + 0.45 * exp(-((t_col - 10.0) / 6.0) .^ 2));
rate_pulse  = (eff_rbps / 10000.0) * (0.50 + 0.50 * exp(-((t_col - 12.0) / 6.5) .^ 2));

ref_s = 0.0; clean_s = 0.0; civic_s = 0.0; def_s = 0.0; priv_s = 0.0; aust_s = 0.0;
switch lower(strtrim(char(RegimeCode)))
    case {'ss0', 'ss0_ltfm', 'baseline_2023'}
        aust_s = 0.45;
    case {'domestic_15', 'coalition_2024', 'full_16_commitments'}
        aust_s = 1.00; civic_s = -0.50; priv_s = -0.35;
    case {'ss0_defence_3pct', 'unfunded_defence_3pct'}
        aust_s = 0.55; def_s = 1.00;
    case {'phase2_reform', 'ss2_reform', 'foiling_aotearoa'}
        ref_s = 1.00; clean_s = 1.00; priv_s = 0.50;
    case {'phase2_civic_doc1e', 'arts_enabled_ss2'}
        ref_s = 1.00; clean_s = 1.00; civic_s = 1.00; priv_s = 0.65;
    case {'phase2_defence_3pct', 'reform_plus_defence_3pct'}
        ref_s = 1.00; clean_s = 1.00; civic_s = 0.50; def_s = 1.00; priv_s = 0.50;
end

tau_p1  = 11.0 * (1.0 + 0.35 * eff_hc + 0.25 * eff_staff);
ss2_lag = 20.0 + 4.5 * eff_hc + 3.0 * eff_staff + 2.5 * (eff_rbps / 180.0) * stab_on;
w_p1    = 1.0 - exp(-t_col / tau_p1);
w_p2    = (t_col >= ss2_lag) .* (1.0 - exp(-max(0.0, t_col - ss2_lag) / 9.5));
w_ref   = ref_s   * (0.55 * w_p1 + 0.45 * w_p2);
w_clean = min(1.12, clean_s * (1.0 ./ (1.0 + exp(-(t_col - 7.5) / 4.2))) .* (1.0 + 0.14 * stab_on * min(1.5, s_oil + s_hydro)));
w_def   = def_s   * (1.0 - exp(-t_col / 4.5));

e_N   = Ex.e_N_elec;
e_F   = Ex.e_F_fossil;
K_N_t = Ex.K_N_Grid_Init_BCurr * (1.0 + 1.15 * w_clean + 0.25 * w_ref ...
      + 0.18 * stab_on * min(1.5, s_hydro + s_oil) * w_p1 - 0.18 * max(0, -priv_s) * w_p1);

m_grid0  = Ex.M_olig_grid_schedule(1);
m_grid2  = Ex.M_olig_grid_schedule(3);
M_olig_t = m_grid0 + min(1.0, w_ref) * (m_grid2 - m_grid0) ...
         + 0.14 * hydro_pulse .* (1.0 - 0.55 * min(1.0, w_clean)) ...
         + max(0, -priv_s) * 0.24 * w_p1 - max(0, priv_s) * 0.12 * w_p1;

fossil_mult_t  = max(0.12, 1.0 - 0.72 * min(1.05, w_clean) + 0.12 * aust_s * w_p1);
elec_share_inc = max(0.0, 1.0 - fossil_mult_t);
curtail_drag   = 0.065 * hydro_pulse + 0.045 * oil_pulse .* fossil_mult_t;
exergy_gain_t  = max(0.72, 1.0 + 0.16 * ((e_N / e_F - 1.0) * elec_share_inc) ./ M_olig_t ...
               - 0.09 * aust_s * w_p1 - curtail_drag);

dry_share_t   = (Ex.DryYear_Thermal_Share_SS0 * (1.0 - min(1.0, w_clean)) + Ex.DryYear_Thermal_Share_SS2 * min(1.0, w_clean)) ...
              .* (1.0 + 1.35 * hydro_pulse);
p_F_mult_t    = 1.0 + 0.60 * oil_pulse;
Fossil_Bill_t = Ex.Fossil_Import_Bill_SS0_BCurr * p_F_mult_t .* fossil_mult_t .* (1.0 + 0.45 * dry_share_t);

e_ndc_1     = NDC.E_NDC_schedule(2);
e_ndc_2     = NDC.E_NDC_schedule(3);
E_NDC_cap_t = 1.00 - (1.00 - e_ndc_1) * (1.0 - exp(-t_col / 8.0)) ...
            - (e_ndc_1 - e_ndc_2) * (t_col >= 10.0) .* (1.0 - exp(-max(0, t_col - 10.0) / 12.0));
kp0         = NDC.kappa_pine_schedule(1);
kappa_pine  = max(0.0, kp0 * (1.0 - 0.75 * min(1.0, w_clean) - 0.25 * w_p2));
S_pine_t    = 0.18 * kappa_pine .* exp(-0.085 * max(0.0, t_col - 25.0));
S_native_t  = (0.14 * min(1.0, w_clean) + 0.06 * max(0, civic_s) * w_p1) .* min(1.0, t_col / 22.0);
E_gross_t   = 1.00 * (0.35 + 0.65 * fossil_mult_t) .* (1.0 - 0.22 * min(1.0, w_clean)) + 0.05 * hydro_pulse;
E_net_t     = max(0.10, E_gross_t - S_pine_t - S_native_t);
ndc_gap_t   = double(enable_ndc) * max(0.0, E_net_t - E_NDC_cap_t);

theta_ag_t   = min(1.0, w_clean);
Pi_trade_Tx4 = max(0.68, 1.0 + theta_ag_t * NDC.pi_green_reg - ndc_gap_t * NDC.chi_CBAM_reg ...
             - tot_pulse * [0.120, 0.095, 0.045, 0.030]);
Pi_trade_S1  = Pi_trade_Tx4 * [0.46; 0.30; 0.14; 0.10];

mt_base_tot        = sum(NDC.MtCO2e_2025_reg);
NDC_Outflow_BNZD_t = double(enable_ndc) * mt_base_tot * ndc_gap_t .* (NDC.p_NDC_intl_BCurr_per_Mt * (1.012 .^ t_col));

L0_row    = MT.Paid_kFTE(:)';
Y0_row    = MT.Annual_Spend_BCurr(:)';
ST        = SecSpec.SubSector_Table;
idx_hlth  = find(strcmp(ST.SubSector_ID, 'S4A1_Health_SocialCare'), 1);
idx_just  = find(strcmp(ST.SubSector_ID, 'S4A4_Justice_OT_Remed'),  1);
L_rem_0   = ST.Paid_Workforce_kFTE(idx_just) + SOE.Health_Reactive_Share_SS0 * ST.Paid_Workforce_kFTE(idx_hlth);
Y_rem_0   = ST.Annual_Spend_BCurr(idx_just)  + SOE.Health_Reactive_Share_SS0 * ST.Annual_Spend_BCurr(idx_hlth);

rem_compress_t   = min(1.35, max(0.22, 1.0 - 0.76 * w_ref ./ (1.0 + 0.28 * eff_hc + 0.22 * eff_staff) + 0.28 * aust_s * tau_60));
L_S4A_rem_t      = L_rem_0 * rem_compress_t;
L_released_t     = max(0.0, L_rem_0 - L_S4A_rem_t);
poach_drain_kfte = 34.0 * eff_staff * (1.0 - exp(-t_col / 6.0));
skill_pool_mult  = max(0.75, 1.0 + 0.24 * w_ref ./ (1.0 + 0.25 * eff_hc) ...
                 + 0.04 * max(0, civic_s) * w_p1 - 0.08 * eff_staff - 0.14 * aust_s * tau_60);

L_S5_t          = L0_row(6) * (1.0 + 0.95 * w_def);
def_pull        = max(0.0, L_S5_t - L0_row(6));
unbuf_def_crowd = max(0.0, def_pull - 0.35 * L_released_t) .* (1.0 - 0.75 * w_ref);

L_S1_t      = L0_row(1) * (1.0 - 0.06 * tau_60 + 0.04 * w_ref - 0.03 * tot_pulse);
L_S2_t      = max(120.0, L0_row(2) * (1.0 + 0.62 * w_ref + 0.08 * max(0, civic_s) * w_p1 ...
            + 0.06 * stab_on * eff_tot * w_p1 - 0.12 * eff_hc - 0.22 * aust_s * tau_60) ...
            + 0.45 * L_released_t - 0.55 * unbuf_def_crowd - 0.35 * poach_drain_kfte);
L_S3_t      = L0_row(3) * (1.0 + 0.08 * tau_60 - 0.04 * w_ref);
L_S4A_cap_t = max(220.0, (L0_row(4) - L_rem_0) * (1.0 + 0.22 * w_ref - 0.12 * aust_s * w_p1) ...
            + 0.45 * L_released_t - 0.65 * poach_drain_kfte);
L_S4A_t     = L_S4A_cap_t + L_S4A_rem_t;
L_S4B_t     = L0_row(5) * (1.0 + 0.18 * w_ref + 0.10 * max(0, priv_s) * w_p1 - 0.10 * aust_s * w_p1) - 0.20 * unbuf_def_crowd;

Paid_kFTE_Tx6 = [L_S1_t, L_S2_t, L_S3_t, L_S4A_t, L_S4B_t, L_S5_t];

Y_S1_t        = Y0_row(1) * ((L_S1_t / L0_row(1)) .^ 0.68) .* Pi_trade_S1 .* exergy_gain_t .* (1.0 + 0.14 * w_ref);
Y_S2_t        = Y0_row(2) * ((L_S2_t / L0_row(2)) .^ (1.0 + SOE.Arrow_S2_Spillover_Eta)) .* skill_pool_mult .* exergy_gain_t;
Y_S3_t        = Y0_row(3) * (L_S3_t / L0_row(3)) .* exergy_gain_t .* (1.0 + 0.08 * w_ref - 0.06 * aust_s * tau_60);
wage_idx_t    = max(0.78, 1.0 + 0.14 * w_ref + 0.04 * (exergy_gain_t - 1.0) - 0.04 * tot_pulse - 0.08 * aust_s * tau_60);
Y_S4A_cap_SNA = (Y0_row(4) - Y_rem_0) * (L_S4A_cap_t / (L0_row(4) - L_rem_0)) .* wage_idx_t;
Y_S4A_rem_SNA = Y_rem_0 * (L_S4A_rem_t / L_rem_0) .* wage_idx_t;
Y_S4A_SNA_t   = Y_S4A_cap_SNA + Y_S4A_rem_SNA;
Y_S4B_SNA_t   = Y0_row(5) * (L_S4B_t / L0_row(5)) .* wage_idx_t .* (1.0 + 0.15 * w_ref);
Y_S5_SNA_t    = Y0_row(6) * (1.0 + 1.50 * w_def) .* (1.0 + 0.12 * w_ref);

Y_Sector_SNA_Tx6 = [Y_S1_t, Y_S2_t, Y_S3_t, Y_S4A_SNA_t, Y_S4B_SNA_t, Y_S5_SNA_t];
gdp_26_bcurr     = gv(Params, 'GDP_2026_BCurr', gv(Params, 'GDP_2026_BNZD', 430.0));
sna_scale        = gdp_26_bcurr / sum(Y_Sector_SNA_Tx6(1, :));
Y_Sector_SNA_Tx6 = Y_Sector_SNA_Tx6 * sna_scale;
Y_SNA_t          = sum(Y_Sector_SNA_Tx6, 2);

Exports_BNZD_t     = 0.72 * Y_Sector_SNA_Tx6(:, 1) + 0.78 * Y_Sector_SNA_Tx6(:, 2);
Def_Imports_BNZD_t = SOE.Defence_Import_Share * Y_Sector_SNA_Tx6(:, 6);
NonEnergy_Imp_t    = 0.175 * Y_SNA_t;
Trade_Bal_BNZD_t   = Exports_BNZD_t - (Fossil_Bill_t + Def_Imports_BNZD_t + NDC_Outflow_BNZD_t + NonEnergy_Imp_t);

ext_shk_mag      = min(1.8, 0.5*(s_oil + s_hydro) + s_tot + (s_rbps / 180.0));
debt_sink_shield = 0.11 * stab_on * ext_shk_mag .* w_p1;
tb_gdp_delta_t   = (Trade_Bal_BNZD_t ./ Y_SNA_t) - (Trade_Bal_BNZD_t(1) / Y_SNA_t(1));
NFA_to_GDP_t     = max(-1.45, min(0.35, SOE.NFA_to_GDP_Init + cumtrapz(t_col, 0.38 * tb_gdp_delta_t) ...
                 + debt_sink_shield - 0.14 * rate_pulse * 10.0 - 0.42 * aust_s * (tau_60 .^ 1.3)));
r_dom_t          = SOE.r_dom_SS0 + rate_pulse ...
                 + SOE.psi_sov_spread * (exp(max(-0.45, SOE.NFA_to_GDP_Bar - NFA_to_GDP_t)) - 1.0) ...
                 - (0.0060 + 0.0022 * stab_on * min(1.5, ext_shk_mag)) * w_ref .* w_p2;
RER_pN_t         = 1.0 + 0.18 * tb_gdp_delta_t - 0.06 * (M_olig_t - m_grid0);

Out = struct( ...
    'K_N_Grid_BCurr_t',      K_N_t, ...
    'M_Olig_Grid_t',         M_olig_t, ...
    'Exergy_Gain_Mult_t',    exergy_gain_t, ...
    'Fossil_Import_BCurr_t', Fossil_Bill_t, ...
    'NDC_Outflow_BCurr_t',   NDC_Outflow_BNZD_t, ...
    'Paid_kFTE_Tx6',         Paid_kFTE_Tx6, ...
    'Y_Sector_SNA_Tx6',      Y_Sector_SNA_Tx6, ...
    'Y_SNA_BCurr_t',         Y_SNA_t, ...
    'Exports_BCurr_t',       Exports_BNZD_t, ...
    'Trade_Balance_BCurr_t', Trade_Bal_BNZD_t, ...
    'NFA_to_GDP_t',          NFA_to_GDP_t, ...
    'r_Sovereign_t',         r_dom_t, ...
    'RER_NonTradable_t',     RER_pN_t, ...
    'E_Net_Norm_t',          E_net_t);
end

function v = local_gv(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = double(S.(fn));
else
    v = defv;
end
end
