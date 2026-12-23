function Out = Compute_Defense_DualUse_And_Sequencing_Ledger(Params, Opts)
%% 5-SECTOR <-> RING 4 DEFENCE SPLIT & NON-COMMUTATIVE SEQUENCING LEDGER
% File: src/ledgers/Compute_Defense_DualUse_And_Sequencing_Ledger.m
% Pure structural composition & sequencing operator (0-diff on core engines; 0 time loops):
%   1. T_Split_Accounting   : Decomposes 3.0% GDP S5 security outlays across 5 architecture
%      pieces (Baseline S5, Offshore Kinetic Surge +C33, Telemetry/R&D Bench +C21+C22+C31,
%      Unbacked Dual-Use Attempt without Bench, and Coupled Bench + Onshore Dual-Use) into:
%        - Offshore BoP FX Leakage (sigma_imp * Y_S5, BCurr/yr & % GDP)
%        - Onshore Civil/Operational Base (BCurr/yr & % GDP)
%        - Onshore Dual-Use S5<->S2 R&D Recycling (BCurr/yr, GERD % GDP, & Sigma_Obs shift)
%   2. Retention_Curve      : Cohen-Levinthal absorptive retention schedule theta_dom(Phi_bench)
%      showing how Ring 4 [A, I] lab/telemetry capacity bounds onshore S5 co-production.
%   3. Commutator           : Vectorized 2026-2068 transition paths comparing two non-commuting
%      orders to the IDENTICAL terminal policy target (3.0% GDP security + C21+C22+C31):
%        - Order A (Hardware First [t0=0], Rebuild R&D/Telemetry Later [tS=8], after cuts)
%        - Order B (Telemetry & R&D Bench First [tS=0], Dual-Use Security Ramp [tD=5])
%      Isolating the path-dependent commutator wedge [D_C33, S_C21_22_31] ~= 0 across
%      locked-in import share, Sector 2 STEM output, NFA/GDP, sovereign spread (bps), & PV42.

if nargin < 1 || isempty(Params) || ~isfield(Params, 'Profile_ID')
    Params = Ensure_Workbench_Initialized();
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

en_NDC   = isfield(Opts, 'Enable_NDC') && logical(Opts.Enable_NDC);
act_only = isfield(Opts, 'ActiveOnly') && logical(Opts.ActiveOnly);
DataSpec = Load_Empirical_Profile(Params.Profile_ID);
SecSpec  = Load_Sectoral_Exergy_Spec(Params.Profile_ID);
ret_fn   = @(phi_b) compute_absorptive_retention(phi_b, SecSpec.SOE.Defence_Import_Share);

if act_only
    Split_Active = eval_profile_split(Params, DataSpec, SecSpec, en_NDC);
    Comm_Active  = struct();
    if isfield(Opts, 'IncludeComm') && logical(Opts.IncludeComm)
        Comm_Active = eval_noncommutative_paths(Params, DataSpec, SecSpec, Split_Active);
    end
    Out = struct( ...
        'Profile_ID',                   Params.Profile_ID, ...
        'Currency_ISO',                 SecSpec.Currency_ISO, ...
        'Split_Active',                 Split_Active, ...
        'Comm_Active',                  Comm_Active, ...
        'Eval_Absorptive_Retention_Fn', ret_fn);
    return;
end

P_NZ   = Configure_Model_Params(struct('Profile_ID', 'NZ_Dunedin1972', 'dt', Params.dt));
P_FI   = Configure_Model_Params(struct('Profile_ID', 'FI_FBC1987',     'dt', Params.dt));
DS_NZ  = Load_Empirical_Profile('NZ_Dunedin1972');
DS_FI  = Load_Empirical_Profile('FI_FBC1987');
Sec_NZ = Load_Sectoral_Exergy_Spec('NZ_Dunedin1972');
Sec_FI = Load_Sectoral_Exergy_Spec('FI_FBC1987');

%% 1. Evaluate 5 Structural Composition Pieces on Active Profile (+ Twin Comparison)
Split_Active = eval_profile_split(Params, DataSpec, SecSpec, en_NDC);
Split_NZ     = eval_profile_split(P_NZ,   DS_NZ,    Sec_NZ,  en_NDC);
Split_FI     = eval_profile_split(P_FI,   DS_FI,    Sec_FI,  en_NDC);

%% 2. Absorptive Bench -> Onshore Dual-Use Retention Schedule theta_dom(Phi_bench)
bench_grid = linspace(0.50, 1.72, 123)'; % Ring 4 Institutional [A, I] Pipeline Multiplier
theta_nz   = compute_absorptive_retention(bench_grid, Sec_NZ.SOE.Defence_Import_Share);
theta_fi   = compute_absorptive_retention(bench_grid, Sec_FI.SOE.Defence_Import_Share);

RetCurve = struct( ...
    'Phi_Bench_Grid',        bench_grid, ...
    'Theta_Onshore_NZ_Pct',  100.0 * theta_nz, ...
    'Theta_Onshore_FI_Pct',  100.0 * theta_fi, ...
    'Sigma_Import_NZ_Pct',   100.0 * (1.0 - theta_nz), ...
    'Sigma_Import_FI_Pct',   100.0 * (1.0 - theta_fi), ...
    'Anchor_Cut_Bench_NZ',   Split_NZ.Phi_Bench(2), ...
    'Anchor_SS0_Bench_NZ',   Split_NZ.Phi_Bench(1), ...
    'Anchor_Full_Bench_NZ',  Split_NZ.Phi_Bench(6), ...
    'Anchor_SS0_Bench_FI',   Split_FI.Phi_Bench(1), ...
    'Anchor_Full_Bench_FI',  Split_FI.Phi_Bench(6));

%% 3. Vectorized Non-Commutative Sequencing Operator (2026..2068, 0 Loops)
Comm_Active = eval_noncommutative_paths(Params, DataSpec, SecSpec, Split_Active);
Comm_NZ     = eval_noncommutative_paths(P_NZ,   DS_NZ,    Sec_NZ,  Split_NZ);
Comm_FI     = eval_noncommutative_paths(P_FI,   DS_FI,    Sec_FI,  Split_FI);

%% 4. Optional CSV Exports
save_csv  = ~isfield(Opts, 'SaveCSV') || logical(Opts.SaveCSV);
csv_paths = struct('Split', '', 'Commutator', '');
if save_csv
    if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
        out_dir = Opts.OutputDir;
    else
        out_dir = Resolve_IGW_OutputDir('', Params.Profile_ID);
    end
    anc = Params.Calibration_Anchor;
    csv_paths.Split      = fullfile(out_dir, sprintf('Table_Defense_DualUse_Split_%s.csv', anc));
    csv_paths.Commutator = fullfile(out_dir, sprintf('Table_Defense_NonCommutative_Paths_%s.csv', anc));
    write_csv_with_rownames(Split_Active.Table, csv_paths.Split, 'Architecture_Config');
    write_commutator_csv(Comm_Active.Table_Path, csv_paths.Commutator);
end

Out = struct();
Out.Profile_ID      = Params.Profile_ID;
Out.Currency_ISO    = SecSpec.Currency_ISO;
Out.Split_Active    = Split_Active;
Out.Split_NZ        = Split_NZ;
Out.Split_FI        = Split_FI;
Out.Retention_Curve = RetCurve;
Out.Comm_Active     = Comm_Active;
Out.Comm_NZ         = Comm_NZ;
Out.Comm_FI         = Comm_FI;
Out.CSVPaths                     = csv_paths;
Out.Eval_Absorptive_Retention_Fn = ret_fn;
end

%% ========================================================================
%  BLOCK 1: 5-SECTOR S5 SPLIT <-> RING 4 ABSORPTIVE BENCH EVALUATOR
%  ========================================================================
function S = eval_profile_split(Params, DataSpec, SecSpec, en_NDC)
Y_gdp     = DataSpec.Monetary.GDP_Base_Billions;
sigma_0   = SecSpec.SOE.Defence_Import_Share; % Baseline offshore import share of S5
MT        = SecSpec.MacroSector_Table;
idx_s5    = strcmp(MT.Macro_Sector, 'Sector_5_Defence');
s5_base_b = MT.Annual_Spend_BCurr(idx_s5) * (Y_gdp / sum(MT.Annual_Spend_BCurr));
s5_base_p = 100.0 * (s5_base_b / Y_gdp);

% 6 architectural configurations showing how the pieces assemble:
Cfg = { ...
    'P1_SS0_Baseline',        'baseline_2023',                        s5_base_p, 0.0, ...
        sprintf('1. SS0 Baseline\n(%.2f%% S5 | %.0f%% Imp)', s5_base_p, 100*sigma_0); ...
    'P2_CutBench_Kinetic3Pct',{'-c21','-c22','-c31','+c33'},          3.00,      0.0, ...
        sprintf('2. Cut R&D + 3%% Import\n(-C21/22/31 + C33)'); ...
    'P5_DualUse_NoBench',     {'-c21','-c22','-c31','-c33'},          3.00,      1.0, ...
        sprintf('3. Dual-Use Mandate\nWithout R&D Bench'); ...
    'P3_SS0Bench_Kinetic3Pct','+c33',                                 3.00,      0.0, ...
        sprintf('4. 3%% Offshore Surge\n(+C33 on Flat Bench)'); ...
    'P4_ScienceTelemetry_Only',{'+c21','+c22','+c31'},                s5_base_p, 0.40, ...
        sprintf('5. Bench + Telemetry\n(+C21+C22+C31 First)'); ...
    'P6_Coupled_DualUse_3Pct',{'+c21','+c22','+c31','-c33'},          3.00,      1.0, ...
        sprintf('6. Coupled Bench +\n3%% Dual-Use (-C33)')};

masks_3x3 = [false, false, false; true, true, true; false, false, true];
fb_3x1    = [false; true; false];
b_opt     = struct('Enable_NDC', en_NDC, 'RingMasks_Kx3', masks_3x3, 'FeedbackFlags_Kx1', fb_3x1);

nC         = size(Cfg, 1);
s5_pct     = zeros(nC, 1);
phi_bench  = zeros(nC, 1);
theta_dom  = zeros(nC, 1);
imp_fx_b   = zeros(nC, 1);
dom_ops_b  = zeros(nC, 1);
dual_rd_b  = zeros(nC, 1);
pub_rd_b   = zeros(nC, 1);
gerd_sat_p = zeros(nC, 1);
sig_obs_p  = zeros(nC, 1);
pv25_4r_b  = zeros(nC, 1);

% Isolate pure civilian bench [A,I] capacity (evaluating with C33 zeroed to measure bench):
SDGCat  = Load_SDG_Capability_Catalog(DataSpec);
idx_c33 = SDGCat.Code_To_Pos(33);

for i = 1:nC
    TC  = Project_FourRing_Tomography(Params, Cfg{i, 2}, b_opt);
    T3  = TC{2};
    TAI = TC{3};

    u_bench          = T3.u_raw;
    u_bench(idx_c33) = 0.0;
    T_Bench          = Project_FourRing_Tomography(Params, u_bench, ...
        struct('Enable_NDC', en_NDC, 'Enable_Time', false, 'Enable_Nature', false, 'Enable_Innovation', true));
    phi_b            = T_Bench.Innovation.Policy_Pipeline_Nat;

    s5_p      = Cfg{i, 3};
    dual_intent = Cfg{i, 4};
    s5_tot_b  = Y_gdp * (s5_p / 100.0);

    % Achievable onshore share bounded by Cohen-Levinthal bench capacity phi_b:
    theta_cap = compute_absorptive_retention(phi_b, sigma_0);
    theta_base= 1.0 - sigma_0;
    if dual_intent > 0
        theta_eff = theta_base + dual_intent * (theta_cap - theta_base);
    else
        % Turnkey offshore surge without dual-use procurement locks import share high
        theta_eff = min(theta_base, theta_cap * 0.88);
    end

    % Split S5 outlay into: (a) Offshore FX Imports, (b) Onshore Ops/Pay, (c) Dual-Use S5<->S2 R&D
    onshore_b = theta_eff * s5_tot_b;
    imp_b     = (1.0 - theta_eff) * s5_tot_b;
    dual_sh   = 0.14 + 0.34 * dual_intent * min(1.0, max(0.0, (phi_b - 0.72) / 0.65));
    dual_b    = onshore_b * dual_sh;
    ops_b     = onshore_b - dual_b;

    % Civilian C21+C22+C31 public R&D increment (BCurr/yr)
    u21 = get_u(T3.u_raw, SDGCat, 21);
    u22 = get_u(T3.u_raw, SDGCat, 22);
    u31 = get_u(T3.u_raw, SDGCat, 31);
    gerd0_b  = Y_gdp * (DataSpec.Innovation_Ledger_Baseline.GERD_Base_PctGDP / 100.0);
    pub0_b   = 0.36 * gerd0_b;
    pub_b    = max(0.35 * pub0_b, pub0_b * (1.0 + 0.22*u21 + 0.30*u22 + 0.26*u31));

    % Nameplate-saturated Ring 4 GERD (% GDP)
    d_ai      = TAI.Innovation.Rel_Idea_Flow_Pct;
    d_raw     = T3.Innovation.Rel_Idea_Flow_Pct;
    eng_mult  = max(0.25, 1.0 + d_ai / 100.0);
    tot_raw   = max(0.10, 1.0 + d_raw / 100.0);
    raw_micro = tot_raw / eng_mult;
    if raw_micro <= 1.0
        eff_micro = raw_micro;
    else
        hd        = 0.16 + 0.06 * tanh(max(0.0, eng_mult - 1.0) / 0.45);
        eff_micro = 1.0 + hd * tanh((raw_micro - 1.0) / hd);
    end
    d_sat  = (eng_mult * eff_micro - 1.0) * 100.0;
    gerd_p = max(0.55, DataSpec.Innovation_Ledger_Baseline.GERD_Base_PctGDP * (1.0 + 0.52 * (d_sat / 100.0)));

    s5_pct(i)     = s5_p;
    phi_bench(i)  = phi_b;
    theta_dom(i)  = 100.0 * theta_eff;
    imp_fx_b(i)   = imp_b;
    dom_ops_b(i)  = ops_b;
    dual_rd_b(i)  = dual_b;
    pub_rd_b(i)   = pub_b;
    gerd_sat_p(i) = gerd_p;
    sig_obs_p(i)  = T3.Nature.Sigma_Obs_Rel_Pct;
    pv25_4r_b(i)  = T3.Asset.PV25_ClosedLoop_BCurr;
end

T_Split = table(s5_pct, phi_bench, theta_dom, imp_fx_b, dom_ops_b, dual_rd_b, ...
    pub_rd_b, gerd_sat_p, sig_obs_p, pv25_4r_b, ...
    'RowNames', Cfg(:, 1), ...
    'VariableNames', {'S5_Defence_PctGDP', 'Ring4_Bench_Phi', 'Onshore_Share_Pct', ...
                      'Offshore_FX_Leak_BCurrYr', 'Onshore_Ops_BCurrYr', 'DualUse_RD_BCurrYr', ...
                      'Public_SciTelemetry_BCurrYr', 'GERD_Sat_PctGDP', ...
                      'Sensor_Noise_Shift_Pct', 'PV25_4Ring_BCurr'});

S = struct('Table', T_Split, 'Labels', {Cfg(:, 5)}, 'Keys', {Cfg(:, 1)}, ...
           'GDP_Base_BCurr', Y_gdp, 'Sigma_Imp_SS0', sigma_0, 'Phi_Bench', phi_bench);
end

function theta_dom = compute_absorptive_retention(phi_bench, sigma_imp_0)
% Smooth monotone Cohen-Levinthal logistic mapping from Ring 4 [A, I] bench pipeline
% multiplier phi_bench to achievable onshore defence dual-use share theta_dom in [0.12, 0.72].
theta_0   = max(0.12, 1.0 - sigma_imp_0);
theta_min = max(0.10, 0.55 * theta_0);
theta_max = min(0.74, theta_0 + 0.36);
% Calibrate inflection so theta_dom(1.0) == theta_0 identically:
frac_0    = min(0.92, max(0.08, (theta_0 - theta_min) / max(1e-6, theta_max - theta_min)));
x0_shift  = 1.0 + (1.0 / 4.2) * log((1.0 - frac_0) / frac_0);
theta_dom = theta_min + (theta_max - theta_min) ./ (1.0 + exp(-4.2 * (phi_bench - x0_shift)));
end

%% ========================================================================
%  BLOCK 2: NON-COMMUTATIVE SEQUENCING OPERATOR [D_C33, S_C21_22_31] ~= 0
%  ========================================================================
function C = eval_noncommutative_paths(Params, DataSpec, SecSpec, Split)
% Vectorized 43-year horizon (2026..2068, column vectors [T x 1], 0 loops).
% Both Order A and Order B converge toward the SAME statutory policy target:
%   - S5 Defence = 3.0% GDP AND Science/Telemetry (+C21 + C22 + C31) active!
% Yet their time-ordering fails to commute because:
%   (i)   Multi-decade platform import contracts lock in theta_dom(t) at contract signature,
%   (ii)  S5 rapid build before S4A/STEM expansion triggers unbuf_def_crowd poaching out of S2,
%   (iii) Lineage hysteresis (1.28x) slows bench recovery after initial Year 0..7 cuts, and
%   (iv)  Cumulative BoP deficits compound Schmitt-Grohe/Uribe sovereign spreads exp(NFA_bar - NFA_t).

Years  = (2026:1:2068)';
t_col  = Years - 2026;
dt_yr  = 1.0;
r_disc = 0.025;
disc_w = exp(-r_disc * t_col);

SOE    = SecSpec.SOE;
MT     = SecSpec.MacroSector_Table;
Y_gdp0 = DataSpec.Monetary.GDP_Base_Billions;
sc_sna = Y_gdp0 / sum(MT.Annual_Spend_BCurr);
Y0_row = MT.Annual_Spend_BCurr(:)' * sc_sna;
L0_row = MT.Paid_kFTE(:)';
eta_s2 = SOE.Arrow_S2_Spillover_Eta;

s5_0_pct = 100.0 * (Y0_row(6) / Y_gdp0);
ds5_pct  = max(0.0, 3.00 - s5_0_pct);

% --- ORDER A: Kinetic Hardware First (Yr 0) + Initial Science Squeeze -> Late R&D Rebuild (Yr 8) ---
w_def_A   = 1.0 - exp(-t_col / 3.5);
% Initial 7-yr science/telemetry squeeze (-0.65), followed by slow hysteresis-dragged rebuild (+1.0) after Yr 8:
hyst_tau  = 8.5 * 1.28; % 1.28x lineage hysteresis recovery time constant
w_sci_A   = -0.65 * exp(-max(0.0, t_col - 6.0) / 4.5) .* (t_col < 14.0) ...
          + (t_col >= 8.0) .* (1.0 - exp(-max(0.0, t_col - 8.0) / hyst_tau));

% --- ORDER B: Telemetry & R&D Bench First (Yr 0) -> Staged Dual-Use Security Ramp (Yr 5) ---
w_sci_B   = 1.0 - exp(-t_col / 4.8);
w_def_B   = (t_col >= 4.0) .* (1.0 - exp(-max(0.0, t_col - 4.0) / 5.0));

% Instantaneous Ring 4 [A,I] bench multiplier along each trajectory:
phi_span  = Split.Phi_Bench(6) - 1.0;
phi_cut   = 1.0 - Split.Phi_Bench(2);
phi_A_t   = max(0.55, 1.0 + max(0.0, w_sci_A) * phi_span - max(0.0, -w_sci_A) * (phi_cut / 0.65));
phi_B_t   = max(0.55, 1.0 + w_sci_B * phi_span);

% Contract-locked onshore dual-use share theta_locked(t): weighted by bench at tranche commitment!
% Vectorized convolution kernel over tranche arrivals dw_def = [w_def(1); diff(w_def)]:
dw_A      = [max(0.02, w_def_A(1)); max(0.0, diff(w_def_A))];
dw_B      = [max(0.02, w_def_B(1)); max(0.0, diff(w_def_B))];
th_inst_A = compute_absorptive_retention(phi_A_t, SOE.Defence_Import_Share);
th_inst_B = compute_absorptive_retention(phi_B_t, SOE.Defence_Import_Share);

% Lower-triangular contract-vintage matrix [T x T] with slow 22-yr mid-life refit unlocking:
dt_mat    = t_col - t_col';
M_low     = double(dt_mat >= 0);
refit_w   = M_low .* (1.0 - exp(-max(0.0, dt_mat) / 22.0));
th_vint_A = M_low .* (th_inst_A' + refit_w .* (th_inst_A - th_inst_A'));
th_vint_B = M_low .* (th_inst_B' + refit_w .* (th_inst_B - th_inst_B'));

theta_A_t = (th_vint_A * dw_A) ./ max(1e-6, cumsum(dw_A));
theta_B_t = (th_vint_B * dw_B) ./ max(1e-6, cumsum(dw_B));
% Before Order B's main ramp starts (t < 4), baseline S5 uses instantaneous bench retention:
theta_B_t = (t_col < 4.0) .* th_inst_B + (t_col >= 4.0) .* theta_B_t;

% Sector 5 Outlay, Offshore FX Imports, & Onshore Dual-Use R&D Flow [T x 1]
Y_S5_A_t   = Y_gdp0 * ((s5_0_pct + ds5_pct * w_def_A) / 100.0);
Y_S5_B_t   = Y_gdp0 * ((s5_0_pct + ds5_pct * w_def_B) / 100.0);
Imp_S5_A_t = (1.0 - theta_A_t) .* Y_S5_A_t;
Imp_S5_B_t = (1.0 - theta_B_t) .* Y_S5_B_t;
Dual_A_t   = 0.36 * theta_A_t .* Y_S5_A_t;
Dual_B_t   = 0.36 * theta_B_t .* Y_S5_B_t;

% Sector 2 STEM Labor Crowding vs. Dual-Use Spillover (Compute_5Sector_Exergy_Equilibrium eqs 137-159)
def_pull_A = L0_row(6) * 0.95 * w_def_A;
def_pull_B = L0_row(6) * 0.95 * w_def_B;
bench_buf_A= max(0.0, w_sci_A);
bench_buf_B= max(0.0, w_sci_B);

crowd_A_t  = max(0.0, def_pull_A .* (1.0 - 0.78 * bench_buf_A));
crowd_B_t  = max(0.0, def_pull_B .* (1.0 - 0.78 * bench_buf_B));

L_S2_A_t   = max(0.65 * L0_row(2), L0_row(2) * (1.0 + 0.18 * w_sci_A + 0.06 * (Dual_A_t / max(0.5, Y0_row(6)))) - 0.55 * crowd_A_t);
L_S2_B_t   = max(0.65 * L0_row(2), L0_row(2) * (1.0 + 0.18 * w_sci_B + 0.06 * (Dual_B_t / max(0.5, Y0_row(6)))) - 0.55 * crowd_B_t);

Y_S2_A_t   = Y0_row(2) * ((L_S2_A_t / L0_row(2)) .^ (1.0 + eta_s2)) .* (1.0 + 0.10 * max(-0.5, w_sci_A));
Y_S2_B_t   = Y0_row(2) * ((L_S2_B_t / L0_row(2)) .^ (1.0 + eta_s2)) .* (1.0 + 0.10 * w_sci_B);

% External Trade Balance Delta, NFA/GDP Integral, & Schmitt-Grohe/Uribe Sovereign Spread (bps)
dExp_A_t   = 0.78 * (Y_S2_A_t - Y0_row(2));
dExp_B_t   = 0.78 * (Y_S2_B_t - Y0_row(2));
dImp_A_t   = Imp_S5_A_t - (SOE.Defence_Import_Share * Y0_row(6));
dImp_B_t   = Imp_S5_B_t - (SOE.Defence_Import_Share * Y0_row(6));

tb_gdp_A_t = (dExp_A_t - dImp_A_t) / Y_gdp0;
tb_gdp_B_t = (dExp_B_t - dImp_B_t) / Y_gdp0;

NFA_A_t    = max(-1.45, min(0.45, SOE.NFA_to_GDP_Init + cumtrapz(t_col, 0.38 * tb_gdp_A_t)));
NFA_B_t    = max(-1.45, min(0.45, SOE.NFA_to_GDP_Init + cumtrapz(t_col, 0.38 * tb_gdp_B_t)));

spr_0_bps  = 10000.0 * SOE.psi_sov_spread * (exp(max(-0.45, SOE.NFA_to_GDP_Bar - SOE.NFA_to_GDP_Init)) - 1.0);
spr_A_bps  = 10000.0 * SOE.psi_sov_spread * (exp(max(-0.45, SOE.NFA_to_GDP_Bar - NFA_A_t)) - 1.0) - spr_0_bps;
spr_B_bps  = 10000.0 * SOE.psi_sov_spread * (exp(max(-0.45, SOE.NFA_to_GDP_Bar - NFA_B_t)) - 1.0) - spr_0_bps;

% Implied Nameplate GERD (% GDP) Trajectory Along Each Sequence
gerd_0     = DataSpec.Innovation_Ledger_Baseline.GERD_Base_PctGDP;
gerd_top   = Split.Table{'P6_Coupled_DualUse_3Pct', 'GERD_Sat_PctGDP'};
gerd_cut   = Split.Table{'P2_CutBench_Kinetic3Pct', 'GERD_Sat_PctGDP'};
GERD_A_t   = gerd_0 + max(0.0, w_sci_A) .* (0.55 + 0.45 * (theta_A_t / max(1e-4, theta_B_t(end)))) * (gerd_top - gerd_0) ...
           - max(0.0, -w_sci_A) * ((gerd_0 - gerd_cut) / 0.65);
GERD_B_t   = gerd_0 + w_sci_B .* (0.65 + 0.35 * (theta_B_t / max(1e-4, theta_B_t(end)))) * (gerd_top - gerd_0);

% Net Sovereign Capability & Macro Surplus Flow (Y_S2 gain - Offshore FX Leak - Debt-Spread Cost)
debt_stock = 0.45 * Y_gdp0;
flow_A_t   = (Y_S2_A_t - Y0_row(2)) - dImp_A_t - debt_stock * (spr_A_bps / 10000.0);
flow_B_t   = (Y_S2_B_t - Y0_row(2)) - dImp_B_t - debt_stock * (spr_B_bps / 10000.0);

CumPV_A_t  = cumtrapz(t_col, disc_w .* flow_A_t) * dt_yr;
CumPV_B_t  = cumtrapz(t_col, disc_w .* flow_B_t) * dt_yr;
Wedge_PV42 = CumPV_B_t(end) - CumPV_A_t(end);

T_Path = table(Years, 100.0*theta_A_t, 100.0*theta_B_t, Imp_S5_A_t, Imp_S5_B_t, ...
    100.0*NFA_A_t, 100.0*NFA_B_t, spr_A_bps, spr_B_bps, GERD_A_t, GERD_B_t, CumPV_A_t, CumPV_B_t, ...
    'VariableNames', {'Year', 'OnshoreShare_OrderA_Pct', 'OnshoreShare_OrderB_Pct', ...
    'OffshoreLeak_OrderA_BCurr', 'OffshoreLeak_OrderB_BCurr', ...
    'NFA_OrderA_PctGDP', 'NFA_OrderB_PctGDP', 'SpreadShift_OrderA_bps', 'SpreadShift_OrderB_bps', ...
    'GERD_OrderA_PctGDP', 'GERD_OrderB_PctGDP', 'CumNetPV_OrderA_BCurr', 'CumNetPV_OrderB_BCurr'});

C = struct( ...
    'Years',                    Years, ...
    'Table_Path',               T_Path, ...
    'Commutator_PV42_BCurr',    Wedge_PV42, ...
    'CumLeak_OrderA_42Yr_BCurr',trapz(t_col, Imp_S5_A_t), ...
    'CumLeak_OrderB_42Yr_BCurr',trapz(t_col, Imp_S5_B_t), ...
    'Saved_FX_Leak_42Yr_BCurr', trapz(t_col, Imp_S5_A_t - Imp_S5_B_t), ...
    'Terminal_NFA_Gap_pp',      100.0 * (NFA_B_t(end) - NFA_A_t(end)), ...
    'Peak_Spread_Penalty_bps',  max(spr_A_bps - spr_B_bps), ...
    'Terminal_Onshore_Gap_pp',  100.0 * (theta_B_t(end) - theta_A_t(end)));
end

function v = get_u(u_vec, SDGCat, code_num)
pos = SDGCat.Code_To_Pos(code_num);
if pos > 0, v = u_vec(pos); else, v = 0.0; end
end

function write_csv_with_rownames(T, fpath, row_hdr)
fid   = fopen(fpath, 'w');
v_nms = T.Properties.VariableNames;
r_nms = T.Properties.RowNames;
fprintf(fid, '%s,%s\n', row_hdr, strjoin(v_nms, ','));
for r = 1:height(T)
    fprintf(fid, '%s', r_nms{r});
    for c = 1:width(T)
        fprintf(fid, ',%.4f', double(T{r, c}));
    end
    fprintf(fid, '\n');
end
fclose(fid);
end

function write_commutator_csv(T, fpath)
fid   = fopen(fpath, 'w');
v_nms = T.Properties.VariableNames;
fprintf(fid, '%s\n', strjoin(v_nms, ','));
M     = table2array(T);
for r = 1:size(M, 1)
    fprintf(fid, '%d', round(M(r, 1)));
    for c = 2:size(M, 2)
        fprintf(fid, ',%.4f', M(r, c));
    end
    fprintf(fid, '\n');
end
fclose(fid);
end
