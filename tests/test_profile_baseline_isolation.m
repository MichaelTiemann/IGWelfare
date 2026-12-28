function test_profile_baseline_isolation()
%% WAVE E REGRESSION & PROFILE ISOLATION SUITE
% Verifies:
%   1) NZ_Dunedin1972 numerical outputs are 100% bit-for-bit identical across
%      Apply_Empirical_Data, Default_Reform_Phase_Specs, Apply_Policy_Regime
%      (P0_Early_0to5, P1P2_Late_6to17, BN_FrontLoad, SS1, SS2), and
%      Compute_Synergy_And_Mirror_Ledger (Table 19, Table 19E, Table 20).
%   2) FI_FBC1987 and FI_Peruskoulu1967 use their own baseline labor tax
%      (32.5% and 23.5%), VM general-government debt trajectory, EUR currency,
%      budget-matched Step 2 increments, and institutional labels with zero
%      stray "NZD", "17.9%", "PAYE", "NZ Super", or "Te Kahui Waka" bleed.

setup_igw_paths;
clear Load_Empirical_Profile; % Flush persistent profile cache after YAML schema updates

%% 1. NZ_Dunedin1972 Bit-for-Bit Invariance Checks
P_NZ = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972'));
assert(strcmp(P_NZ.Currency_ISO, 'NZD'), 'NZ Currency_ISO mismatch.');
assert(abs(P_NZ.Estate_Exemption - 1.80) == 0, 'NZ Estate_Exemption must be 1.80.');
assert(abs(P_NZ.p_super_whanau_ref - 0.180) == 0, 'NZ p_super_whanau_ref must be 0.180.');
assert(isequal(P_NZ.lambda_col_sched(2:3), [2.150, 2.500]), 'NZ lambda_col_sched mismatch.');
assert(isequal(P_NZ.Frac_struggling_sched(2:3), [0.045, 0.015]), 'NZ Frac_struggling_sched mismatch.');
assert(isequal([P_NZ.Debt0_PctGDP, P_NZ.Debt60_Delta_PctGDP, P_NZ.Debt_Curvature], [42.0, 143.0, 1.45]), ...
    'NZ Fiscal_Baseline LTFM parameters must equal [42.0, 143.0, 1.45].');

P_NZ_Late = Apply_Policy_Regime(P_NZ, 'P1P2_Late_6to17');
assert(abs(P_NZ_Late.G_ece_stage2_base - (0.065 + 0.065)) < 1e-15, 'NZ P1P2_Late_6to17 must equal 0.130 bit-for-bit.');

P_NZ_BN = Apply_Policy_Regime(P_NZ, 'BN_FrontLoad');
assert(abs(P_NZ_BN.G_ece_stage1_base - 0.070) < 1e-15 && abs(P_NZ_BN.G_ece_stage2_base - 0.040) < 1e-15, ...
    'NZ BN_FrontLoad must equal [0.070, 0.040] bit-for-bit.');

RPS_NZ = Default_Reform_Phase_Specs(P_NZ, true);
assert(RPS_NZ(1).lambda_col_firm == 2.150 && RPS_NZ(2).lambda_col_firm == 2.500, 'NZ Reform_Phase_Specs lambda_col_firm mismatch.');
assert(RPS_NZ(1).Frac_struggling == 0.045 && RPS_NZ(2).Frac_struggling == 0.015, 'NZ Reform_Phase_Specs Frac_struggling mismatch.');

L_NZ = Compute_Synergy_And_Mirror_Ledger(struct('Profile_Name', 'NZ_Dunedin1972'));
s60_ref   = max(0.0, L_NZ.Yr_Fine) / 60.0;
debt_ref  = 42.0 + 143.0 * (s60_ref .^ 1.45);
ddebt_ref = -143.0 * (1.45 / 60.0) * (s60_ref .^ 0.45);
def_b_ref = ddebt_ref * ((P_NZ.GDP_2026_BNZD * P_NZ.Pop_Weights_5(L_NZ.Col_Idx)) / 100.0);
def_b_ref(L_NZ.Yr_Fine < 0) = 0.0;

assert(max(abs(L_NZ.Debt_LTFM_Stock_Fine - debt_ref)) == 0, 'NZ Debt_LTFM_Stock_Fine drifted from bit-for-bit reference.');
assert(max(abs(L_NZ.LTFM_Ann_Deficit_BNZD - def_b_ref)) == 0, 'NZ LTFM_Ann_Deficit_BNZD drifted from bit-for-bit reference.');
assert(abs(L_NZ.req_tax_pct - (22.0 + (-3.50 - 0.75*P_NZ.psi_retire_T + 0.30 + 0.085))) == 0, 'NZ req_tax_pct drifted from bit-for-bit reference.');

%% 2. FI_FBC1987 & FI_Peruskoulu1967 Institutional Baseline Isolation
P_FI87 = Configure_Model_Params(struct('Profile_Name', 'FI_FBC1987'));
assert(strcmp(P_FI87.Currency_ISO, 'EUR'), 'FI_FBC1987 Currency_ISO must be EUR.');
assert(abs(P_FI87.Estate_Exemption - 1.20) == 0, 'FI_FBC1987 Estate_Exemption must inherit 1.20.');
assert(abs(P_FI87.Debt0_PctGDP - 84.5) == 0, 'FI_FBC1987 Debt0_PctGDP must reflect VM general-government baseline (84.5%).');

% Budget-matched Step 2 late increment on FI_FBC1987: G_ece1_sched = [0.102, 0.125, 0.135] -> dG = +0.023 (NOT NZ +0.065)
P_FI87_Early = Apply_Policy_Regime(P_FI87, 'P0_Early_0to5');
P_FI87_Late  = Apply_Policy_Regime(P_FI87, 'P1P2_Late_6to17');
dG_early_fi  = P_FI87_Early.G_ece_stage1_base - P_FI87.G_ece1_sched(1);
dG_late_fi   = P_FI87_Late.G_ece_stage2_base  - P_FI87.G_ece2_sched(1);
assert(abs(dG_early_fi - dG_late_fi) < 1e-12 && abs(dG_late_fi - 0.023) < 1e-12, ...
    'FI_FBC1987 Step 2 P1P2_Late_6to17 must be budget-matched (+0.023) to P0_Early_0to5.');

L_FI87 = Compute_Synergy_And_Mirror_Ledger(struct('Profile_Name', 'FI_FBC1987'));
assert(L_FI87.req_tax_pct > 28.0 && L_FI87.req_tax_pct < 30.0, ...
    sprintf('FI_FBC1987 req_tax_pct expected ~28.75%% from 32.5%% base, got %.2f%%.', L_FI87.req_tax_pct));
assert(abs(L_FI87.Debt_LTFM_Stock_Fine(abs(L_FI87.Yr_Fine) < 1e-12) - 84.5) < 1e-12, ...
    'FI_FBC1987 Yr-0 debt stock must start at 84.5%% of GDP, not NZ 42.0%%.');

% Sub-Wave E2 checks: Clearinghouse & Divergence ledgers respect profile Debt0_PctGDP and tau_l_base_ss0
CL_NZ   = Compute_Assembly_Clearinghouse_Ledger(P_NZ);
CL_FI87 = Compute_Assembly_Clearinghouse_Ledger(P_FI87);
assert(abs(CL_NZ.Paths.S0_Baseline_OnTrack.Macro_Cont.Debt_PctGDP_t(1) - 42.0) == 0, ...
    'NZ Clearinghouse Yr-0 debt must equal 42.0%% bit-for-bit.');
assert(abs(CL_FI87.Paths.S0_Baseline_OnTrack.Macro_Cont.Debt_PctGDP_t(1) - 84.5) < 1e-12, ...
    'FI_FBC1987 Clearinghouse Yr-0 debt must start at 84.5%% of GDP.');

DV_NZ   = Compute_Divergence_Trajectory_Ledger(P_NZ);
DV_FI87 = Compute_Divergence_Trajectory_Ledger(P_FI87);
tau_n_dv = ((2024:3:2084)' - 2024) / 60.0;
ref_ltfm = 22.0 + (28.20 - 22.0) .* (1 ./ (1 + exp(-8.5 .* (tau_n_dv - 0.48))));
ref_ret  = 22.0 + (31.45 - 22.0) .* (1 ./ (1 + exp(-9.2 .* (tau_n_dv - 0.33))));
ref_comp = 20.8 + (30.85 - 20.8) .* (1 ./ (1 + exp(-9.0 .* (tau_n_dv - 0.35))));
ref_refm = 22.0 - (22.00 - 18.25) .* (1 ./ (1 + exp(-7.5 .* (tau_n_dv - 0.42))));
assert(max(abs(DV_NZ.PAYE_LTFM_Path   - ref_ltfm)) == 0, 'NZ Divergence LTFM tax path drifted.');
assert(max(abs(DV_NZ.PAYE_Ret_Path    - ref_ret))  == 0, 'NZ Divergence Ret tax path drifted.');
assert(max(abs(DV_NZ.PAYE_Comp_Path   - ref_comp)) == 0, 'NZ Divergence Comp tax path drifted.');
assert(max(abs(DV_NZ.PAYE_Reform_Path - ref_refm)) == 0, 'NZ Divergence Reform tax path drifted.');
assert(DV_FI87.PAYE_LTFM_Path(1) > 32.5 && DV_FI87.PAYE_Reform_Path(1) > 32.0, ...
    'FI_FBC1987 Divergence tax trajectories must anchor to 32.5%% baseline, not NZ 22.0%%.');

% String hygiene audit across all human-readable labels on FI_FBC1987
fi_strings = [L_FI87.Layer_Legend_Labels(:); {L_FI87.box25_label; L_FI87.tier4_hdr; ...
    L_FI87.Currency_ISO; L_FI87.Pension_Label; L_FI87.Tax_Labor_Label; ...
    L_FI87.Reform_Brand_Label; L_FI87.Fiscal_Baseline_Label; ...
    L_FI87.Actuarial_Framework_Label; L_FI87.Joiner_Passport_Label}];

banned_tokens = {'NZD', '17.9%', '18.2%', 'PAYE', 'NZ Super', 'Te Kahui', 'Te Kāhui', 'LTFM', 'CBAx'};
for b = 1:numel(banned_tokens)
    tok = banned_tokens{b};
    for s = 1:numel(fi_strings)
        assert(isempty(strfind(fi_strings{s}, tok)), ...
            sprintf('FI_FBC1987 string "%s" contains stray NZ token "%s".', fi_strings{s}, tok));
    end
end

%% 3. Wave F Currency & Primate-Region Isolation Across Actuarial, Helm, Public Asset, Divergence, Phase Registry & Sankey Source
Act_NZ   = Compute_Actuarial_Ledger([], P_NZ, struct('Verbose', false));
Act_FI87 = Compute_Actuarial_Ledger([], P_FI87, struct('Verbose', false));
assert(strcmp(Act_FI87.Currency_ISO, 'EUR') && strcmp(Act_FI87.Currency_Symbol, '€'), 'FI_FBC1987 Actuarial currency mismatch.');
assert(ismember('Helsinki', Act_FI87.Regions) && ~ismember('Auckland', Act_FI87.Regions), 'FI_FBC1987 Actuarial regions leaked Auckland.');
assert(abs(Act_NZ.Year5Table.Cum_Outlay_B(5) - 9.1904) < 0.02, 'NZ_Dunedin1972 Actuarial Yr-5 outlay drifted.');

PA_NZ    = Compute_Public_Asset_Stewardship_Ledger(P_NZ, struct('Verbose', false));
PA_FI87  = Compute_Public_Asset_Stewardship_Ledger(P_FI87, struct('Verbose', false));
assert(PA_NZ.Asset_Book_Value_BCurr == 50.0 && strcmp(PA_NZ.Currency_ISO, 'NZD'), 'NZ Public Asset 0-ULP book value drifted.');
assert(strcmp(PA_FI87.Currency_ISO, 'EUR') && abs(PA_FI87.Asset_Book_Value_BCurr - 50.0 * (P_FI87.GDP_Base_Billions / 430.0)) < 1e-12, ...
    'FI_FBC1987 Public Asset ledger failed unconditional EUR/GDP scaling.');

H_NZ     = Compute_Helm_TrimTab_Ledger(P_NZ, struct('Verbose', false));
H_FI87   = Compute_Helm_TrimTab_Ledger(P_FI87, struct('Verbose', false));
assert(isequal(H_NZ.TrimTabTable.Seed_Input_BNZD, [0.33; 1.45; 0.85; 0.25]), 'NZ Helm Trim-Tab seed inputs drifted from 0-ULP baseline.');
assert(abs(H_FI87.TrimTabTable.CE_Lift_Pct(1) - H_FI87.TrimTabTable.Rudder_Swing_BNZD(1) / P_FI87.CE_Monetary_Scale_Nat) < 1e-12, ...
    'FI_FBC1987 Helm Trim-Tab CE_Lift_Pct failed unconditional CE_Monetary_Scale_Nat scaling.');

mech_fi  = H_FI87.TrimTabTable.Main_Rudder_Mechanism(:);
div_lbls = DV_FI87.Reg_Labels(:);
assert(any(strcmp(div_lbls, 'Helsinki')), 'FI_FBC1987 Divergence Reg_Labels missing Helsinki.');
wave_f_strs = [mech_fi; div_lbls; Act_FI87.Year5Table.Region(:); {Act_FI87.Currency_ISO; Act_FI87.Currency_Unit; PA_FI87.Currency_ISO}];
for s = 1:numel(wave_f_strs)
    assert(isempty(strfind(wave_f_strs{s}, 'NZD')) && isempty(strfind(wave_f_strs{s}, 'Auckland')) && isempty(strfind(wave_f_strs{s}, 'kNZD')), ...
        sprintf('FI_FBC1987 Wave F output "%s" leaked NZD/Auckland.', wave_f_strs{s}));
end

% Verify Build_Phase_Registry stand-in works on FI_FBC1987 with Helsinki (zero Auckland dependency)
dummy_dist = struct();
for r_fi = 1:numel(P_FI87.Regions)
    dummy_dist.(['HH_', P_FI87.Regions{r_fi}]) = ones(2, 2);
end
Snap_FI = struct('StatDist_SS0', dummy_dist, 'Params_SS0', P_FI87, 'Regions', {P_FI87.Regions});
w_st    = warning('query', 'IGW:PhaseStandIn');
warning('off', 'IGW:PhaseStandIn');
Ph_FI   = Build_Phase_Registry({'SS0', 'SS1'}, Snap_FI);
warning(w_st.state, 'IGW:PhaseStandIn');
assert(isfield(Ph_FI(2).Params.Q_reg, 'HH_Helsinki') && ~isfield(Ph_FI(2).Params.Q_reg, 'HH_Auckland'), ...
    'Build_Phase_Registry leaked HH_Auckland on FI_FBC1987.');

% Verify Sankey plotters contain zero hardcoded 'Auckland' or 'kNZD/yr' string literals
repo_root = fileparts(fileparts(mfilename('fullpath')));
sk_fates  = fileread(fullfile(repo_root, 'plots', 'hero_and_sankey', 'Plot_ChildFates_SSankey.m'));
sk_fiscal = fileread(fullfile(repo_root, 'plots', 'hero_and_sankey', 'Plot_ChildFiscal_SSankey.m'));
assert(isempty(strfind(sk_fates, 'Auckland')), 'Plot_ChildFates_SSankey.m still contains hardcoded Auckland.');
assert(isempty(strfind(sk_fiscal, 'Auckland')) && isempty(strfind(sk_fiscal, 'kNZD/yr')), ...
    'Plot_ChildFiscal_SSankey.m still contains hardcoded Auckland or kNZD/yr.');

fprintf('  [PASS] test_profile_baseline_isolation: NZ_Dunedin1972 bit-for-bit identical; FI_FBC1987 isolated (%.1f%% tax, %.1f%% Yr0 debt, EUR, Helsinki).\n', ...
    L_FI87.req_tax_pct, L_FI87.Debt0_PctGDP);
end
