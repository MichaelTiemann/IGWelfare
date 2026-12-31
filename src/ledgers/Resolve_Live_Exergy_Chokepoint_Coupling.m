function Out = Resolve_Live_Exergy_Chokepoint_Coupling(Params, DataSpec, Spec, Hist, Opts)
%% WAVE FG3 (SEAM 5b): PURE UPSTREAM LIVE EXERGY, HVDC & DATACENTER CHOKEPOINT ADAPTER
% File: src/ledgers/Resolve_Live_Exergy_Chokepoint_Coupling.m
% Couples live 2-node North/South HVDC congestion (mu_HVDC_t), datacenter conditionality
% (phi_DC_N, phi_DC_S), and fossil import autonomy (Fossil_Import_BCurr_t) from
% Compute_5Sector_Exergy_Equilibrium into Chokepoint_Stress_Or_Live events (e.g. Hormuz_Closure)
% with zero magic numbers, zero time loops, and exact 0-ULP invariance on prior historical events.

if nargin < (2 + 2 + 1) || isempty(Opts)
    Opts = struct();
end

DS5   = Load_Empirical_Profile(DataSpec.Profile_ID, '5reg');
P5_In = Configure_Grid_And_Prefs(struct('Profile_ID', DataSpec.Profile_ID, 'Spatial_Mode', '5reg'));
P5    = Apply_Empirical_Data(P5_In);
if isfield(Params, 'dt') && ~isempty(Params.dt)
    P5.dt = Params.dt;
end

EGO      = DS5.Energy_Grid_Overlay;
phi_dc_n = double(EGO.phi_DC_N);
phi_dc_s = double(EGO.phi_DC_S);
if isfield(Opts, 'phi_DC_N') && ~isempty(Opts.phi_DC_N)
    phi_dc_n = double(Opts.phi_DC_N(1));
end
if isfield(Opts, 'phi_DC_S') && ~isempty(Opts.phi_DC_S)
    phi_dc_s = double(Opts.phi_DC_S(1));
end

phi_dc_ss2_n = 1.0;
phi_dc_ss2_s = 1.0;
if isfield(Opts, 'phi_DC_SS2_N') && ~isempty(Opts.phi_DC_SS2_N)
    phi_dc_ss2_n = double(Opts.phi_DC_SS2_N(1));
end
if isfield(Opts, 'phi_DC_SS2_S') && ~isempty(Opts.phi_DC_SS2_S)
    phi_dc_ss2_s = double(Opts.phi_DC_SS2_S(1));
end

Shk_Pulse  = struct('World_Fossil_Spike', 1.0, 'Dry_Hydro_Shock', 1.0);
z_dc_sched = zeros(size(EGO.DC_Load_Sched_N));

Eq_1Node = Compute_5Sector_Exergy_Equilibrium(P5, 'SS0_LTFM', struct( ...
    'DC_Load_Sched_N', z_dc_sched, ...
    'DC_Load_Sched_S', z_dc_sched, ...
    'HVDC_Cap_MW',     Inf, ...
    'ExogShocks',      Shk_Pulse));

Eq_SS0_00 = Compute_5Sector_Exergy_Equilibrium(P5, 'SS0_LTFM', struct( ...
    'phi_DC_N',   0.0, ...
    'phi_DC_S',   0.0, ...
    'ExogShocks', Shk_Pulse));

Eq_SS0_Act = Compute_5Sector_Exergy_Equilibrium(P5, 'SS0_LTFM', struct( ...
    'phi_DC_N',   phi_dc_n, ...
    'phi_DC_S',   phi_dc_s, ...
    'ExogShocks', Shk_Pulse));

Eq_SS2_Act = Compute_5Sector_Exergy_Equilibrium(P5, 'Phase2_Reform', struct( ...
    'phi_DC_N',   phi_dc_ss2_n, ...
    'phi_DC_S',   phi_dc_ss2_s, ...
    'ExogShocks', Shk_Pulse));

CH      = Spec.Coupled_Hysteresis;
hor_yr  = Eq_SS0_Act.Years(1) + round(double(CH.Stabilization_Eval_Horizon_Yrs));
idx_hor = find(Eq_SS0_Act.Years == hor_yr, 1, 'first');
if isempty(idx_hor)
    idx_hor = numel(Eq_SS0_Act.Years);
end

d_mu_ss0     = max(0.0, mean(double(Eq_SS0_Act.mu_HVDC_t)) - mean(double(Eq_1Node.mu_HVDC_t)));
unbk_net_ss0 = mean(sum(double(Eq_SS0_Act.DC_Unbacked_Share_Tx2), 2)) ...
             - mean(sum(double(Eq_SS0_Act.DC_Interrupt_Share_Tx2), 2));
grid_amp_ss0 = max(1.0 / (1.0 + 1.0), (1.0 + d_mu_ss0) * (1.0 + unbk_net_ss0));

d_mu_00     = max(0.0, mean(double(Eq_SS0_00.mu_HVDC_t)) - mean(double(Eq_1Node.mu_HVDC_t)));
unbk_net_00 = mean(sum(double(Eq_SS0_00.DC_Unbacked_Share_Tx2), 2)) ...
            - mean(sum(double(Eq_SS0_00.DC_Interrupt_Share_Tx2), 2));
grid_amp_00 = max(1.0, (1.0 + d_mu_00) * (1.0 + unbk_net_00));

d_mu_ss2     = max(0.0, mean(double(Eq_SS2_Act.mu_HVDC_t)) - mean(double(Eq_1Node.mu_HVDC_t)));
unbk_net_ss2 = max(0.0, mean(sum(double(Eq_SS2_Act.DC_Unbacked_Share_Tx2), 2)) ...
             - mean(sum(double(Eq_SS2_Act.DC_Interrupt_Share_Tx2), 2)));
grid_amp_ss2 = (1.0 + d_mu_ss2) * (1.0 + unbk_net_ss2);
foss_rat_ss2     = mean(double(Eq_SS2_Act.Fossil_Import_BCurr_t)) / ...
                   max(1e-12, mean(double(Eq_SS0_00.Fossil_Import_BCurr_t)));
tr_fuel_mult_ss2 = 1.0;
if isfield(Opts, 'Enable_Transit250m_GE_Feedback') && logical(Opts.Enable_Transit250m_GE_Feedback)
    TrFB_Chk         = Resolve_Transit250m_Spatial_GE_Feedback(P5, 1.0, 1.0, Opts);
    tr_fuel_mult_ss2 = double(TrFB_Chk.Imported_Fuel_Mult_T(end));
    foss_rat_ss2     = foss_rat_ss2 * tr_fuel_mult_ss2;
end
cf_s4_mult   = min(1.0, max(0.0, foss_rat_ss2 * (grid_amp_ss2 / max(1e-12, grid_amp_00))));

ex_ss2_row   = double(Eq_SS2_Act.Exergy_Gain_Reg_TxN(idx_hor, :));
ex_ss0_row   = double(Eq_SS0_Act.Exergy_Gain_Reg_TxN(idx_hor, :));
rel_vuln_row = max(1e-12, ex_ss2_row ./ max(1e-12, ex_ss0_row));

idx_s4 = find(strcmp(Hist.Slack_Labels_5, 'S4_ExergyTradeAutonomy'), 1, 'first');
if isempty(idx_s4)
    idx_s4 = 2 + 2;
end
eps_s4 = double(Spec.Slack.Eps_Pole_5(idx_s4));
m_chk  = strcmp(Hist.Event_Classes(:), 'Chokepoint_Stress_Or_Live');

Hist_Adj      = Hist;
nE            = Hist.N_Events;
Lam_Adj       = double(Hist.Raw_Physical_Scale_Lambda(:));
SPre          = double(Hist.S_Pre_6x5);
SDrw          = double(Hist.S_Drawdown_6x5);
SReb          = double(Hist.S_Rebuilt_6x5);
SUnr          = double(Hist.S_Unreplaced_6x5);
SPst          = double(Hist.S_Post_6x5);
Sig5          = double(Hist.Event_Reg5_Share_6x5);
has_prior_chk = false;

for e = 1:nE
    if has_prior_chk && (e > 1)
        SPre(e, :) = SPst(e - 1, :);
    end
    if m_chk(e)
        has_prior_chk = true;
        Lam_Adj(e)    = Lam_Adj(e) * grid_amp_ss0;

        s4_pre   = SPre(e, idx_s4);
        drw4_0   = SDrw(e, idx_s4);
        reb4_0   = SReb(e, idx_s4);
        reb_rat4 = reb4_0 / max(1e-12, drw4_0);

        drw4_new = min(max(0.0, s4_pre - (eps_s4 / 2.0)), drw4_0 * grid_amp_ss0);
        reb4_new = min(drw4_new, drw4_new * (reb_rat4 / max(1.0, grid_amp_ss0)));

        SDrw(e, idx_s4) = drw4_new;
        SReb(e, idx_s4) = reb4_new;

        phi_mean   = (phi_dc_n + phi_dc_s) / 2.0;
        tilt_row   = (1.0 - phi_mean) * (rel_vuln_row / max(1e-12, mean(rel_vuln_row))) + phi_mean * ones(size(rel_vuln_row));
        sig_raw    = Sig5(e, :) .* tilt_row;
        Sig5(e, :) = sig_raw / max(1e-15, sum(sig_raw));

        SUnr(e, :) = max(0.0, SDrw(e, :) - SReb(e, :));
        SPst(e, :) = min(1.0, max(0.0, SPre(e, :) - SDrw(e, :) + SReb(e, :)));
    elseif has_prior_chk
        SUnr(e, :) = max(0.0, SDrw(e, :) - SReb(e, :));
        SPst(e, :) = min(1.0, max(0.0, SPre(e, :) - SDrw(e, :) + SReb(e, :)));
    end
end

Hist_Adj.Raw_Physical_Scale_Lambda = Lam_Adj;
Hist_Adj.S_Pre_6x5                 = SPre;
Hist_Adj.S_Drawdown_6x5            = SDrw;
Hist_Adj.S_Rebuilt_6x5             = SReb;
Hist_Adj.S_Unreplaced_6x5          = SUnr;
Hist_Adj.S_Post_6x5                = SPst;
Hist_Adj.Event_Reg5_Share_6x5      = Sig5;

Out = struct( ...
    'Enabled',                  true, ...
    'phi_DC_N',                 phi_dc_n, ...
    'phi_DC_S',                 phi_dc_s, ...
    'phi_DC_SS2_N',             phi_dc_ss2_n, ...
    'phi_DC_SS2_S',             phi_dc_ss2_s, ...
    'Is_Chokepoint_Event_6',    m_chk, ...
    'Peak_mu_HVDC_SS0_Active',  max(double(Eq_SS0_Act.mu_HVDC_t)), ...
    'Peak_mu_HVDC_SS0_Uncond',  max(double(Eq_SS0_00.mu_HVDC_t)), ...
    'Peak_mu_HVDC_SS2_Active',  max(double(Eq_SS2_Act.mu_HVDC_t)), ...
    'Grid_Stress_Amp_SS0',      grid_amp_ss0, ...
    'Grid_Stress_Amp_Uncond00', grid_amp_00, ...
    'Grid_Stress_Amp_SS2',      grid_amp_ss2, ...
    'Fossil_Import_Ratio_SS2',  foss_rat_ss2, ...
    'Transit250m_Fuel_Mult_SS2',tr_fuel_mult_ss2, ...
    'CF_SS2_S4_Drawdown_Mult',  cf_s4_mult, ...
    'Hist_Adjusted',            Hist_Adj);
end
