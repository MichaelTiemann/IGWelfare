function Report = Export_Canonical_Fiduciary_Ledgers(Opts)
%% FULL-GRID CANONICAL FIDUCIARY, SFC, & HYSTERESIS CSV EXPORTER (NZ, GUiNZ, & FINLAND)
% File: pipelines/Export_Canonical_Fiduciary_Ledgers.m
% Materializes canonical disk CSV artifacts into output/<Profile_ID>/ across
% NZ_Dunedin1972, NZ_GUiNZ2009, and FI_FBC1987 (matching Export_SE_Twin3_FullGrid_Ledgers.m):
%   - LocalRates_Cap_Sidecar_2023_2086_<Anchor>.csv
%   - Table43_Historical_NZ_Shock_Validation_<Profile_ID>.csv
%   - Table43B / Table43C Spatial Slack & Mirage Audit CSVs
%   - Table43D_Spatial_Hysteresis_FixedPoint_<Profile_ID>.csv (4-regime full grid)
%   - Table46_4Sector_FlowOfFunds_SFC_<Profile_ID>.csv (< 1e-12 quadruple-entry closure)
%   - Table47_Fiduciary_Mandate_Scorecard_<Profile_ID>.csv (Mandates M1..M4)
% Leaves tests/output/ golden-master fixtures strictly untouched.

if nargin < 1 || isempty(Opts)
    Opts = struct();
end

Ensure_Workbench_Initialized();
enable_vfi_cpu_accel();
Backend = Resolve_Compute_Backend();

prof_ids = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987'};
if isfield(Opts, 'Profile_IDs') && ~isempty(Opts.Profile_IDs)
    prof_ids = Opts.Profile_IDs;
end

hyst_mode = 'full';
if isfield(Opts, 'Hysteresis_Grid_Mode') && ~isempty(Opts.Hysteresis_Grid_Mode)
    hyst_mode = char(Opts.Hysteresis_Grid_Mode);
end

t_all = tic;
fprintf('=== [Canonical Fiduciary CSV Export] Backend=%s | Hysteresis=%s | Profiles=%d ===\n', ...
    Backend.Mode, hyst_mode, numel(prof_ids));
Backend.FlushConsole();

Results = struct();

for kp = 1:numel(prof_ids)
    pid     = char(prof_ids{kp});
    out_pid = Resolve_IGW_OutputDir('', pid);
    t_prof  = tic;

    fprintf('\n--- [%d/%d] Exporting %s -> %s ---\n', kp, numel(prof_ids), pid, out_pid);
    Backend.FlushConsole();

    DS4      = Load_Empirical_Profile(pid, '4reg');
    DS5      = Load_Empirical_Profile(pid, '5reg');
    Topo5    = Resolve_Region_Topology(DS5);
    P4       = Configure_Model_Params(struct('Profile_ID', pid, 'Spatial_Mode', '4reg'));
    P_cfg5   = Configure_Model_Params(struct('Profile_ID', pid, 'Spatial_Mode', '5reg'));
    dt_cfg5  = round(double(P_cfg5.dt));
    nz_cfg5  = round(double(P_cfg5.n_z_pts));
    P0_5     = Configure_Model_Params(struct('Profile_ID', pid, 'Spatial_Mode', '5reg', ...
                                             'dt', dt_cfg5, 'n_z_pts', nz_cfg5), dt_cfg5, nz_cfg5, [], [], 'SS0');
    [~, ~, P5, ~] = Build_Resilience_VFI_Grids5D(P0_5, hyst_mode, ...
        struct('Enable_Insurance_Retreat_Overlay', false, 'p_Retreat_Period_Reg', zeros(1, numel(Topo5.Regions))));
    ResSpec4 = Load_Resilience_And_Shock_Spec(DS4);
    ResSpec5 = Load_Resilience_And_Shock_Spec(DS5);

    % 1. Statutory Council Rates-Cap Sidecar (2023-2086 horizon for Policy Mirage Explorer)
    Base_Rates = Compute_Local_Rates_And_Infra_Dividend_Ledger(P4, struct('Write_CSV', false));
    Cap_SC     = Compute_Statutory_Rates_Cap_Sidecar(P4, DS4, Base_Rates, struct( ...
        'Resilience_Spec', ResSpec4, 'Enable_TwoPrice_CGPI_Wedge', true, ...
        'Write_CSV_Rates_Cap', true, 'OutputDir', out_pid));

    % 2. Historical Shocks (Table 43), Spatial Mirage (Tables 43B-43C), & 4-Sector SFC (Table 46)
    HV_Out  = Compute_Historical_Shock_Validation_Ledger(pid, struct( ...
        'Spatial_Mode', '5reg', 'Write_CSV', true, 'OutputDir', out_pid));
    SL_Out  = Compute_Spatial_Slack_And_Mirage_Ledger(pid, struct( ...
        'Spatial_Mode', '5reg', 'Enable_Live_Exergy_Chokepoint', true, ...
        'Write_CSV', true, 'OutputDir', out_pid));
    SFC_Out = Compute_4Sector_FlowOfFunds_Ledger(pid, struct( ...
        'Spatial_Mode', '5reg', 'Write_CSV', true, 'OutputDir', out_pid));

    % 3. Match canonical Table 47 breach-event selection & export 4-regime Table 43D + Table 47
    Hist_Pre = Load_Historical_Shock_Events(DS5);
    Regs     = Topo5.Regions;
    N_reg    = numel(Regs);
    q_reg_5  = cellfun(@(r) double(P5.Q_reg.(['HH_', r])), Regs);
    dt_yrs   = double(P5.dt);
    phi_loc  = double(ResSpec5.Slack.Phi5_S5_Local_StandAlone);
    m_breach = find(strcmp(SL_Out.Bellman_Envelope_Status_6, 'RECALIBRATE_BELLMAN'));
    if isempty(m_breach)
        m_breach = (1:Hist_Pre.N_Events)';
    end
    e_sel = m_breach(1);
    for kb = 1:numel(m_breach)
        eb     = m_breach(kb);
        S_ts   = reshape(SL_Out.S_SubCell_Trough_6x5x5(eb, :, :),     [N_reg, 5]);
        S_tc   = reshape(SL_Out.S_SubCell_Complement_6x5x5(eb, :, :), [N_reg, 5]);
        alp_b  = double(SL_Out.SubCell_Active_Share_6x5(eb, :)');
        w_rayb = double(Hist_Pre.Shock_Mix_Weights_6x7(eb, :));
        Hz_b   = Compute_Insurance_Retreat_Spec_And_Markov(ResSpec5, S_ts, S_tc, alp_b, w_rayb, q_reg_5, phi_loc, dt_yrs);
        if max(double(Hz_b.p_Retreat_Annual_Reg)) > 0.0
            e_sel = eb;
            break;
        end
    end

    H4_Out = Solve_Spatial_Hysteresis_FixedPoint(pid, struct( ...
        'Grid_Mode',                        hyst_mode, ...
        'Event_Indices',                    e_sel, ...
        'Enable_Insurance_Retreat_Overlay', true, ...
        'Include_PreShock_SS2_Entry',       true, ...
        'Enable_Live_Exergy_Chokepoint',    true, ...
        'Write_CSV',                        true, ...
        'OutputDir',                        out_pid));

    FMS_Out = Compute_Fiduciary_Mandate_Scorecard(pid, struct( ...
        'Hysteresis_Grid_Mode',   hyst_mode, ...
        'Precomputed_Hysteresis', H4_Out, ...
        'Write_CSV',              true, ...
        'OutputDir',              out_pid));

    fprintf('  [Done %s | %.1fs] SFC_err=%.2e | Event=%s | M1_Omega=%.3f -> M4_Omega=%.3f | M1_Debt75=%.1f%% -> M4_Debt75=%.1f%%\n', ...
        pid, toc(t_prof), max(SFC_Out.Max_Row_Closure_Err, SFC_Out.Max_Col_Closure_Err), ...
        char(H4_Out.Event_Details{1}.Event_ID), ...
        FMS_Out.Table47.Axis2_Epicentre_Firm_OmegaFP(1), ...
        FMS_Out.Table47.Axis2_Epicentre_Firm_OmegaFP(4), ...
        FMS_Out.Table47.Axis3_Shocked_Debt_Yr75_PctGDP(1), ...
        FMS_Out.Table47.Axis3_Shocked_Debt_Yr75_PctGDP(4));
    Backend.FlushConsole();

    Results.(pid) = struct( ...
        'RatesCap',   Cap_SC, ...
        'HistShock',  HV_Out, ...
        'Spatial',    SL_Out, ...
        'SFC',        SFC_Out, ...
        'Hysteresis', H4_Out, ...
        'Scorecard',  FMS_Out);
end

fprintf('\n=== [Canonical Fiduciary CSV Export Complete | Total=%.1fs] ===\n', toc(t_all));
Backend.FlushConsole();

Report = struct( ...
    'Profile_IDs', {prof_ids}, ...
    'Grid_Mode',   hyst_mode, ...
    'Elapsed_Sec', toc(t_all), ...
    'Results',     Results);
end
