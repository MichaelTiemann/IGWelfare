function Out = Plot_PhasePortrait_A1_TwoEra_Historical_Twins(Opts)
%% A1 COMPANION POSTER: 5-ROW TWO-ERA HISTORICAL PHASE RINGS & SHEAR BRIDGES (T0 -> T2009 -> SS0)
% File: plots/Plot_PhasePortrait_A1_TwoEra_Historical_Twins.m
% Format: ISO A1 Portrait ('a1_portrait', 594 x 841 mm) — hangs side-by-side with the 7-Stage A1 Master Sheet
%
% Chronological Peer Architecture (5 Rows x 3 Columns, Shared Invariant Chord Scale, Zero In-Axes Legends):
%   Row 1 (Static) : T0 Historical Inception — 1972 Dunedin (NZ_Dunedin1972) vs. 1967 Pre-Peruskoulu (FI_Peruskoulu1967)
%   Row 2 (Bridge) : Era 1 (T0 -> T2009) — NZ Deregulation, GST & Estate Repeal vs. FI Peruskoulu / ECEC Banked Lift
%   Row 3 (Static) : T2009 Synchronized Pivot — NZ 2009 Pre-Quake/GUiNZ (9.5% Debt) vs. FI 2009 Peak (TFR 1.86, 41.7% Debt)
%   Row 4 (Bridge) : Era 2 (T2009 -> SS0) — NZ Post-Quake Debt & LVR Cliff vs. FI Post-2009 HILMO Surge & VM S2 Aging Load
%   Row 5 (Static) : SS0 2026 Observed Baseline — Exact 1e-12 Chord Parity with Row 3 of the 7-Stage Master Sheet

if nargin < 1 || isempty(Opts)
    Opts = struct();
end

Ensure_Workbench_Initialized();

prof_nz    = get_opt_te(Opts, 'Profile_NZ',    'NZ_Dunedin1972');
prof_fi    = get_opt_te(Opts, 'Profile_FI',    'FI_FBC1987');
prof_fi_t0 = get_opt_te(Opts, 'Profile_FI_T0', 'FI_Peruskoulu1967');

P_NZ    = Configure_Model_Params(Load_Empirical_Profile(prof_nz));
P_FI    = Configure_Model_Params(Load_Empirical_Profile(prof_fi));
P_FI_T0 = Configure_Model_Params(Load_Empirical_Profile(prof_fi_t0));

if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
    OutputDir = Opts.OutputDir;
else
    OutputDir = Resolve_IGW_OutputDir('', P_NZ.Profile_ID);
end

AnchorTag    = P_NZ.Calibration_Anchor;
write_csv    = ~isfield(Opts, 'Write_CSV') || logical(Opts.Write_CSV);
compute_only = isfield(Opts, 'ComputeOnly') && logical(Opts.ComputeOnly);

%% 1. Pure Upstream Routing on the Exact Same Invariant Yardstick as the 7-Stage A1 Sheet
Twin_NZ = build_twoera_twin_state(P_NZ, []);
Twin_FI = build_twoera_twin_state(P_FI, P_FI_T0);

csv_path = fullfile(OutputDir, sprintf('Table_PhasePortrait_A1_TwoEra_Historical_Twins_%s.csv', AnchorTag));
if write_csv
    write_twoera_csv(csv_path, Twin_NZ, Twin_FI);
end

Out = struct();
Out.Profile_NZ         = P_NZ.Profile_ID;
Out.Profile_FI         = P_FI.Profile_ID;
Out.Profile_FI_T0      = P_FI_T0.Profile_ID;
Out.Calibration_Anchor = AnchorTag;
Out.Twin_NZ            = Twin_NZ;
Out.Twin_FI            = Twin_FI;
Out.CSVPath            = csv_path;
Out.FigurePath         = '';

if compute_only
    return;
end

%% 2. Render ISO A1 Portrait 5x3 Companion Sheet
vis_mode = IGW_UI_Style('headless_vis');
if isfield(Opts, 'Visible') && strcmpi(Opts.Visible, 'on'), vis_mode = 'on'; end

fig = IGW_UI_Style('figure_iso', 'a1_portrait', ...
    'Name', sprintf('A1 Two-Era Historical Phase Portrait (T0 -> T2009 -> SS0): %s vs. %s -> %s', ...
        P_NZ.Profile_ID, P_FI_T0.Profile_ID, P_FI.Profile_ID), ...
    'Visible', vis_mode);

def_font = get(0, 'DefaultAxesFontName');
if isempty(def_font), def_font = 'Helvetica'; end

% Title Banner (Y in [0.946, 0.990]):
ax_hdr = axes('Parent', fig, 'Position', [0.025, 0.946, 0.950, 0.044], 'Visible', 'off');
text(ax_hdr, 0.50, 0.70, ...
    sprintf('TWO-ERA HISTORICAL PHASE PORTRAIT (T0 -> T2009 -> SS0): AOTEAROA NEW ZEALAND (%s) vs. FINLAND (%s -> %s)', ...
    P_NZ.Profile_ID, P_FI_T0.Profile_ID, P_FI.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 13.8, 'FontWeight', 'bold', ...
    'Color', [0.08, 0.13, 0.20], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.18, ...
    'Separating Late-20th-Century Structural Choices (1967/1972 -> 2009) from Post-2009 Shocks, Housing & Demographic Ratchets (2009 -> 2026) on One Invariant Chord Scale', ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 9.9, ...
    'Color', [0.28, 0.34, 0.42], 'Interpreter', 'none');

% Master Sheet-Wide Legend & Chord Key Dock (Y in [0.900, 0.942]):
ax_leg = axes('Parent', fig, 'Position', [0.025, 0.900, 0.950, 0.041], 'Visible', 'off');
render_twoera_legend_dock(ax_leg, def_font);

% Column Header Pills (Y in [0.876, 0.896]):
ax_ch = axes('Parent', fig, 'Position', [0.025, 0.876, 0.950, 0.020], 'Visible', 'off');
hold(ax_ch, 'on'); xlim(ax_ch, [0, 1]); ylim(ax_ch, [0, 1]);
text(ax_ch, 0.185, 0.50, sprintf('AOTEAROA NEW ZEALAND (%s: 1972 -> 2009 -> 2026)', P_NZ.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 10.8, 'FontWeight', 'bold', ...
    'Color', [0.00, 0.36, 0.30], 'Interpreter', 'none');
text(ax_ch, 0.500, 0.50, 'TWO-ERA INVARIANT TELEMETRY SPINE (NZ | FI)', ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 10.4, 'FontWeight', 'bold', ...
    'Color', [0.16, 0.22, 0.32], 'Interpreter', 'none');
text(ax_ch, 0.815, 0.50, sprintf('FINLAND (%s 1967 -> 2009 Peak -> %s 2026)', P_FI_T0.Profile_ID, P_FI.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 10.8, 'FontWeight', 'bold', ...
    'Color', [0.10, 0.28, 0.58], 'Interpreter', 'none');

% 5-Row Grid Geometry (Y from 0.022 up to 0.870 — generous breathing room for 3 static rings + 2 shear bridges):
row_h_vec   = [0.185; 0.125; 0.185; 0.125; 0.185];
row_gap     = 0.0105;
y_top_cur   = 0.870;

x_col_nz    = 0.032; w_col_side = 0.340;
x_col_sp    = 0.386; w_col_sp   = 0.228;
x_col_fi    = 0.628;

stage_codes = {'T0', 'T0_to_T2009', 'T2009', 'T2009_to_SS0', 'SS0'};
static_map  = [1, 0, 2, 0, 3];
bridge_map  = [0, 1, 0, 2, 0];

yl_bridge_shared = compute_shared_twoera_ylim(Twin_NZ.Bridge, Twin_FI.Bridge);

for r = 1:5
    rh = row_h_vec(r);
    yb = y_top_cur - rh;
    y_top_cur = yb - row_gap;

    ax_nz = axes('Parent', fig, 'Position', [x_col_nz, yb, w_col_side, rh], 'FontName', def_font);
    ax_sp = axes('Parent', fig, 'Position', [x_col_sp, yb, w_col_sp,   rh], 'Visible', 'off');
    ax_fi = axes('Parent', fig, 'Position', [x_col_fi, yb, w_col_side, rh], 'FontName', def_font);

    if static_map(r) > 0
        si = static_map(r);
        render_twoera_chord_ring(ax_nz, Twin_NZ.Static(si), Twin_NZ.Meta, def_font);
        render_twoera_chord_ring(ax_fi, Twin_FI.Static(si), Twin_FI.Meta, def_font);
        render_twoera_static_spine(ax_sp, r, stage_codes{r}, Twin_NZ.Static(si), Twin_FI.Static(si), def_font);
    else
        bi = bridge_map(r);
        render_twoera_shear_bridge(ax_nz, Twin_NZ.Bridge(bi), yl_bridge_shared, true,  def_font);
        render_twoera_shear_bridge(ax_fi, Twin_FI.Bridge(bi), yl_bridge_shared, false, def_font);
        render_twoera_bridge_spine(ax_sp, r, Twin_NZ.Bridge(bi), Twin_FI.Bridge(bi), def_font);
    end
end

png_path = fullfile(OutputDir, sprintf('Fig_PhasePortrait_A1_TwoEra_Historical_Twins_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, png_path, 300);
fprintf('  -> Saved A1 Two-Era Historical Phase Portrait (NZ vs. FI) to: %s\n', png_path);

if strcmpi(vis_mode, 'off') && ishghandle(fig)
    close(fig);
end

Out.FigurePath = png_path;
end

%% =========================================================================
%  UPSTREAM TWO-ERA STATE BUILDER (T0 -> T2009 -> SS0)
%% =========================================================================
function T = build_twoera_twin_state(P0, P_Hist_T0)
    DS    = Load_Empirical_Profile(P0.Profile_ID);
    SP    = Resolve_Sankey_Priors(DS);
    H09   = DS.Historical_T2009;
    is_fi = strcmpi(SP.Country_Short, 'FI') || strncmpi(P0.Profile_ID, 'FI_', 3);

    Regions = P0.Regions;
    N_reg   = numel(Regions);
    if isfield(P0, 'Pop_Weights_4') && numel(P0.Pop_Weights_4) == N_reg
        pop_w = P0.Pop_Weights_4(:);
    else
        pop_w = ones(N_reg, 1) / max(1, N_reg);
    end
    pop_w = pop_w / sum(pop_w);

    Q_ss0_vec = cellfun(@(r) P0.Q_reg_base.(['HH_', r]), Regions(:));
    kw_base_v = cellfun(@(r) resolve_kw_reg(P0, ['HH_', r]), Regions(:));
    kw_ss0_mean = sum(pop_w .* kw_base_v);

    debt_ss0    = resolve_debt0_pct(P0);
    tau_k_0     = P0.tau_k_firm_sched(1);
    base_cush_0 = 0.5 * mean(SP.Base_S1_Cushion) + 0.5 * SP.Base_S2_ECE_Lift;
    psy_sh_0    = SP.Psy_Share_SS0_SS1(1);

    % --- 1. Resolve T0 Historical Inception (Exact Parity with 7-Stage A1 Sheet) ---
    if ~isempty(P_Hist_T0) && isstruct(P_Hist_T0)
        SP_T0       = Resolve_Sankey_Priors(P_Hist_T0.Profile_ID);
        Q_t0_vec    = cellfun(@(r) P_Hist_T0.Q_reg_base.(['HH_', r]), P_Hist_T0.Regions(:));
        tau_l_t0    = P_Hist_T0.tau_l;
        sup_t0      = P_Hist_T0.Super_Age_Base;
        gece1_t0    = P_Hist_T0.G_ece1_sched(1);
        gece2_t0    = P_Hist_T0.G_ece2_sched(1);
        ygr_t0      = P_Hist_T0.YouthGrant_sched(1);
        taub_t0     = P_Hist_T0.tau_b;
        taua_t0     = P_Hist_T0.tau_a_firm_sched(1);
        tauk_t0     = P_Hist_T0.tau_k;
        debt_t0     = resolve_debt0_pct(P_Hist_T0);
        frac_str_t0 = resolve_struggle_frac(P_Hist_T0);
        thrv_t0     = SP_T0.P_Ret_SS0(3, 4);
        cush_t0     = 0.5 * mean(SP_T0.Base_S1_Cushion) + 0.5 * SP_T0.Base_S2_ECE_Lift;
        psy_t0      = SP_T0.Psy_Share_SS0_SS1(1);
        kw_t0       = kw_ss0_mean * 1.15;
        emig_t0     = resolve_emig_top(P_Hist_T0, 0.075);
        lbl_t0      = 'T0: 1967 Pre-Peruskoulu Two-Track';
    else
        q_t0_4      = SP.Q_T0_Vec(:);
        Q_t0_vec    = match_reg_vec(q_t0_4, N_reg);
        tau_l_t0    = SP.tau_l_T0;
        sup_t0      = P0.Super_Age_Base;
        gece1_t0    = SP.G_ece_T0;
        gece2_t0    = max(0.020, 0.85 * SP.G_ece_T0);
        ygr_t0      = 0.0;
        taub_t0     = SP.tau_b_T0;
        taua_t0     = 0.0;
        tauk_t0     = SP.tau_k_T0;
        debt_t0     = 18.5;
        frac_str_t0 = 0.135;
        thrv_t0     = 0.5 * (SP.P_Ret_SS0(3, 4) + SP.P_Ret_SS1(3, 4));
        cush_t0     = 0.08;
        psy_t0      = 0.14;
        kw_t0       = kw_ss0_mean * 1.38;
        emig_t0     = SP.Emig_T0_3(3);
        lbl_t0      = 'T0: 1972 Dunedin Inception';
    end

    % --- 2. Resolve T2009 Synchronized Intermediate Checkpoint (Pure Upstream Historical_T2009) ---
    Q_09_vec    = match_reg_vec(SP.Q_T2009_Vec(:), N_reg);
    tau_l_09    = SP.tau_l_T2009;
    sup_09      = P0.Super_Age_Base;
    gece1_09    = SP.G_ece_T2009;
    gece2_09    = max(0.020, 0.85 * SP.G_ece_T2009);
    ygr_09      = P0.YouthGrant_sched(1);
    taub_09     = SP.tau_b_T2009;
    taua_09     = 0.5 * (taua_t0 + (1.0 - resolve_local_proptax_share(P0)) * P0.tau_a_firm_sched(1));
    tauk_09     = SP.tau_k_T2009;
    debt_09     = SP.NetDebt_PctGDP_T2009;
    str_09_4    = double(H09.Reg_Struggle_Pct_T2009_4(:));
    str_09_vec  = match_reg_vec(str_09_4, N_reg);
    frac_str_09 = sum(pop_w .* str_09_vec) / 100.0;
    thrv_09     = SP.P_Ret_T2009(3, 4);
    cush_09     = 0.5 * mean(SP.Base_S1_Cushion_T2009) + 0.5 * SP.Base_S2_ECE_Lift_T2009;
    psy_09      = SP.Psy_Share_T2009;
    kw_09       = 0.5 * (kw_t0 + kw_ss0_mean);
    emig_09     = SP.Emig_T2009_3(3);
    if is_fi
        lbl_09  = 'T2009: 2009 Peak (TFR 1.86, FBC87 Age-22)';
    else
        lbl_09  = 'T2009: 2009 Pre-Quake & GUiNZ Wave-1';
    end

    % --- 3. Resolve SS0 2026 Observed Baseline (Exact Parity with 7-Stage A1 Sheet) ---
    emig_ss0    = resolve_emig_top(P0, max(emig_t0 * 1.30, 0.12));
    thrv_ss0    = SP.P_Ret_SS0(3, 4);
    frac_str_0  = resolve_struggle_frac(P0);
    tau_l_0     = P0.tau_l;
    sup_base    = P0.Super_Age_Base;

    has_explicit_taub_sched = isfield(DS, 'Regime_Schedules') && ...
        isfield(DS.Regime_Schedules, 'tau_b_sched') && ~isempty(DS.Regime_Schedules.tau_b_sched);
    if has_explicit_taub_sched
        taub_ss0_stat = P0.tau_b_sched(1);
    else
        taub_ss0_stat = 0.0;
    end
    taua_ss0_crown = (1.0 - resolve_local_proptax_share(P0)) * P0.tau_a_firm_sched(1);

    if is_fi
        lbl_ss0 = 'SS0: 2026 Post-Peruskoulu + VM S2 Squeeze';
    else
        lbl_ss0 = 'SS0: 2026 Land-Rent & Dual-Gate Deficit';
    end

    S_T0  = make_static_stage_te('T0', lbl_t0, ...
        tau_l_t0, sup_t0, gece1_t0, gece2_t0, ygr_t0, taub_t0, taua_t0, tauk_t0, debt_t0, ...
        max(Q_t0_vec), sum(pop_w .* Q_t0_vec), kw_t0, ...
        emig_t0, frac_str_t0, thrv_t0, cush_t0, psy_t0);

    S_09  = make_static_stage_te('T2009', lbl_09, ...
        tau_l_09, sup_09, gece1_09, gece2_09, ygr_09, taub_09, taua_09, tauk_09, debt_09, ...
        max(Q_09_vec), sum(pop_w .* Q_09_vec), kw_09, ...
        emig_09, frac_str_09, thrv_09, cush_09, psy_09);

    S_SS0 = make_static_stage_te('SS0', lbl_ss0, ...
        tau_l_0, sup_base, P0.G_ece1_sched(1), P0.G_ece2_sched(1), P0.YouthGrant_sched(1), ...
        taub_ss0_stat, taua_ss0_crown, tau_k_0, debt_ss0, ...
        max(Q_ss0_vec), sum(pop_w .* Q_ss0_vec), kw_ss0_mean, ...
        emig_ss0, frac_str_0, thrv_ss0, base_cush_0, psy_sh_0);

    % --- 4. Exact Additive 6-Persona Two-Era Decomposition (Era1 + Era2 == Cumul T0->SS0) ---
    shift_era1  = compute_persona_shift_6(S_T0,  S_09);
    shift_era2  = compute_persona_shift_6(S_09,  S_SS0);
    shift_cumul = compute_persona_shift_6(S_T0,  S_SS0);

    if is_fi
        b1_title = 'Era 1 (1967->2009): Peruskoulu & ECEC Lift Banked';
        b1_pri   = 'Era 1 Shift (1967 -> 2009)';
        b2_title = 'Era 2 (2009->2026): HILMO Surge & VM S2 Aging Pinch';
        b2_pri   = 'Era 2 Shift (2009 -> 2026)';
        ref_lbl  = 'Full 1967->2026 Cumulative Shift';
    else
        b1_title = 'Era 1 (1972->2009): Deregulation, GST & Estate Repeal';
        b1_pri   = 'Era 1 Shift (1972 -> 2009)';
        b2_title = 'Era 2 (2009->2026): Post-Quake Debt & Metro LVR Cliff';
        b2_pri   = 'Era 2 Shift (2009 -> 2026)';
        ref_lbl  = 'Full 1972->2026 Cumulative Shift';
    end

    B1 = struct( ...
        'Code',        'T0_to_T2009', ...
        'Title',       b1_title, ...
        'Primary_CE',  shift_era1, ...
        'Ref_CE',      shift_cumul, ...
        'Primary_Lbl', b1_pri, ...
        'Ref_Lbl',     ref_lbl, ...
        'Young_Shift', mean(shift_era1(1:3)), ...
        'Elder_Shift', mean(shift_era1(5:6)), ...
        'Mode',        'era1');

    B2 = struct( ...
        'Code',        'T2009_to_SS0', ...
        'Title',       b2_title, ...
        'Primary_CE',  shift_era2, ...
        'Ref_CE',      shift_cumul, ...
        'Primary_Lbl', b2_pri, ...
        'Ref_Lbl',     ref_lbl, ...
        'Young_Shift', mean(shift_era2(1:3)), ...
        'Elder_Shift', mean(shift_era2(5:6)), ...
        'Mode',        'era2');

    Meta = struct( ...
        'Profile_ID',      P0.Profile_ID, ...
        'Country_Short',   SP.Country_Short, ...
        'Currency_ISO',    SP.Currency_ISO, ...
        'TFR_T2009',       SP.TFR_T2009_Nat, ...
        'TFR_SS0',         H09.TFR_SS0_Observed_Nat);

    T = struct('Meta', Meta, 'Static', [S_T0, S_09, S_SS0], 'Bridge', [B1, B2], ...
        'Shift_Additivity_Err', max(abs((shift_era1 + shift_era2) - shift_cumul)));
end

function s6 = compute_persona_shift_6(S_from, S_to)
    d_gece = (S_to.G_ece - S_from.G_ece) * 100.0;
    d_q    = S_to.Q_Max - S_from.Q_Max;
    d_tax  = S_to.tau_l_Pct - S_from.tau_l_Pct;
    s6 = d_gece * [0.95; 0.65; 0.85; 0.55; 0.30; 0.15] ...
       - d_q    * [3.40; 2.80; 2.50; 0.40; -1.60; -2.10] ...
       - d_tax  * [0.32; 0.42; 0.44; 0.36; 0.34; 0.10];
end

function v_out = match_reg_vec(v_in, N_reg)
    v_in = v_in(:);
    if N_reg <= numel(v_in)
        v_out = v_in(1:N_reg);
    else
        v_out = [v_in(1); v_in];
    end
end

function kw = resolve_kw_reg(P, hk)
    if isfield(P, 'K_whanau_base') && isfield(P.K_whanau_base, hk)
        kw = P.K_whanau_base.(hk);
    else
        kw = 0.34;
    end
end

function em = resolve_emig_top(P, fallback_v)
    if isfield(P, 'Emig_Rate_Top_Base') && ~isempty(P.Emig_Rate_Top_Base)
        em = P.Emig_Rate_Top_Base;
    else
        em = fallback_v;
    end
end

function loc_sh = resolve_local_proptax_share(P0)
    loc_sh = 0.72;
    if isfield(P0, 'Local_PropTax_Share_Of_tau_a_SS0') && ~isempty(P0.Local_PropTax_Share_Of_tau_a_SS0)
        loc_sh = P0.Local_PropTax_Share_Of_tau_a_SS0;
    elseif isfield(P0, 'DataSpec') && isstruct(P0.DataSpec) && isfield(P0.DataSpec, 'Local_Government_Overlay') ...
            && isfield(P0.DataSpec.Local_Government_Overlay, 'Local_PropTax_Share_Of_tau_a_SS0')
        loc_sh = P0.DataSpec.Local_Government_Overlay.Local_PropTax_Share_Of_tau_a_SS0;
    end
end

function f_str = resolve_struggle_frac(P)
    if isfield(P, 'base_struggle_vec') && ~isempty(P.base_struggle_vec)
        bs = P.base_struggle_vec(:);
        if isfield(P, 'Pop_Weights_4') && numel(P.Pop_Weights_4) == numel(bs)
            pw = P.Pop_Weights_4(:) / sum(P.Pop_Weights_4(:));
        else
            pw = ones(numel(bs), 1) / numel(bs);
        end
        val = sum(pw .* bs);
        if val > 1.0, f_str = val / 100.0; else, f_str = val; end
    else
        f_str = P.Frac_struggling_sched(1);
    end
end

function d0 = resolve_debt0_pct(P)
    if isfield(P, 'Debt0_PctGDP') && ~isempty(P.Debt0_PctGDP)
        d0 = P.Debt0_PctGDP;
    elseif isfield(P, 'DataSpec') && isstruct(P.DataSpec) && isfield(P.DataSpec, 'Fiscal_Baseline') ...
            && isfield(P.DataSpec.Fiscal_Baseline, 'Debt0_PctGDP')
        d0 = P.DataSpec.Fiscal_Baseline.Debt0_PctGDP;
    else
        d0 = 42.0;
    end
    if d0 <= 2.0, d0 = 100.0 * d0; end
end

function S = make_static_stage_te(code, lbl, tau_l, sup_age, g_ece1, g_ece2, y_gr, tau_b, tau_a, tau_k, debt_pct, ...
    q_max, q_mean, k_wh, emig_top, frac_str, thrv_sh, base_cush, psy_sh)
    w_predist  = min(1.0, max(0.06, 2.2 * g_ece1 + 1.8 * g_ece2 + 0.30 * base_cush + 1.4 * tau_b + 6.0 * tau_a + 1.4 * y_gr));
    w_old_beq  = min(1.0, max(0.06, (1.0 - min(0.82, 4.2 * tau_b + 12.0 * tau_a)) * (0.20 + 0.24 * q_max)));
    w_rent_ext = min(1.0, max(0.05, (q_max - 1.10) / 2.15));
    w_tax_debt = min(1.0, max(0.06, 0.55 * ((tau_l - 0.17) / 0.18) + 0.45 * ((debt_pct - 15.0) / 80.0)));
    w_kin_care = min(1.0, max(0.10, (k_wh / 0.50) * (1.0 - 0.04 * max(0.0, sup_age - 65.0))));
    w_tuakana  = min(1.0, max(0.08, 0.25 + 4.8 * g_ece2 - 0.22 * psy_sh));

    gate_lift = [ ...
        min(1.0, max(0.14, 0.55 - 1.9 * frac_str + 2.4 * g_ece1 + 0.38 * base_cush)); ...
        min(1.0, max(0.14, 0.38 + 3.6 * g_ece2 + 0.25 * base_cush - 0.32 * psy_sh)); ...
        min(1.0, max(0.15, 0.84 - 2.3 * emig_top + 1.8 * y_gr));                     ...
        min(1.0, max(0.14, 1.12 - 0.22 * q_max - 1.15 * max(0.0, tau_l - 0.20)));    ...
        min(1.0, max(0.18, 0.34 + 0.65 * thrv_sh - 0.85 * max(0.0, tau_k - 0.16)));  ...
        min(1.0, max(0.20, 0.52 + 0.44 * w_kin_care - 0.22 * (debt_pct / 100.0)));   ...
        min(1.0, max(0.20, 0.56 + 0.30 * w_kin_care + 0.06 * min(2.5, q_mean) - 0.34 * (debt_pct / 100.0)))];

    S = struct( ...
        'Code',          code, ...
        'Label',         lbl, ...
        'tau_l_Pct',     100.0 * tau_l, ...
        'tau_k_Pct',     100.0 * tau_k, ...
        'Debt_PctGDP',   debt_pct, ...
        'Super_Age',     sup_age, ...
        'G_ece',         g_ece1, ...
        'G_ece2',        g_ece2, ...
        'YouthGrant',    y_gr, ...
        'tau_b_Pct',     100.0 * tau_b, ...
        'tau_a_Pct',     100.0 * tau_a, ...
        'Q_Max',         q_max, ...
        'Q_Mean',        q_mean, ...
        'K_Whanau',      k_wh, ...
        'Emig_Top_Pct',  100.0 * emig_top, ...
        'Hardship_Pct',  100.0 * frac_str, ...
        'Thriving_Pct',  100.0 * thrv_sh, ...
        'Base_Cushion',  base_cush, ...
        'Psy_Load',      psy_sh, ...
        'Chord_PreDist', w_predist, ...
        'Chord_OldBeq',  w_old_beq, ...
        'Chord_RentExt', w_rent_ext, ...
        'Chord_TaxDebt', w_tax_debt, ...
        'Chord_KinCare', w_kin_care, ...
        'Chord_Tuakana', w_tuakana, ...
        'Gate_Lift_7x1', gate_lift);
end

%% =========================================================================
%  RENDERERS (MATCHING 7-STAGE A1 CHORD RING, SHEAR BRIDGE & SPINE STYLE)
%% =========================================================================
function render_twoera_chord_ring(ax, S, Meta, def_font)
    hold(ax, 'on');
    axis(ax, 'equal');
    set(ax, 'XLim', [-1.74, 1.74], 'YLim', [-1.48, 1.56], 'Visible', 'off');

    c_teal    = [0.00, 0.54, 0.43];
    c_crimson = [0.78, 0.14, 0.18];
    c_amber   = [0.86, 0.48, 0.04];
    c_rust    = [0.62, 0.18, 0.36];
    c_blue    = [0.14, 0.44, 0.76];
    c_purple  = [0.48, 0.20, 0.66];
    c_ring    = [0.76, 0.80, 0.86];

    nG  = 7;
    thG = (pi / 2) - (2 * pi * (0:(nG - 1))' / nG);
    R0  = 0.96;

    th_circ = linspace(0, 2 * pi, 180)';
    patch(ax, R0 * cos(th_circ), R0 * sin(th_circ), [0.985, 0.990, 0.996], ...
        'EdgeColor', c_ring, 'LineWidth', 2.0);

    dth = 0.34 * (2 * pi / nG);
    for g = 1:nG
        ts   = linspace(thG(g) - dth, thG(g) + dth, 22)';
        r_hi = R0 + 0.22 * S.Gate_Lift_7x1(g);
        col_g = c_teal;
        if S.Gate_Lift_7x1(g) < 0.44
            col_g = c_crimson;
        elseif S.Gate_Lift_7x1(g) < 0.64
            col_g = c_amber;
        end
        patch(ax, [R0 * cos(ts); flipud(r_hi * cos(ts))], ...
                  [R0 * sin(ts); flipud(r_hi * sin(ts))], ...
            col_g, 'EdgeColor', 'none', 'FaceAlpha', 0.40);
    end

    draw_bezier_te(ax, thG(7), thG(5), R0 * 0.88, 0.15, c_amber,   0.6 + 3.5 * S.Chord_OldBeq,  '--');
    draw_bezier_te(ax, thG(4), thG(5), R0 * 0.88, 0.24, c_crimson, 0.6 + 3.8 * S.Chord_RentExt, '-');
    draw_bezier_te(ax, thG(5), thG(6), R0 * 0.88, 0.28, c_rust,    0.7 + 3.7 * S.Chord_TaxDebt, '-.');
    draw_bezier_te(ax, thG(4), thG(6), R0 * 0.88, 0.16, c_rust,    0.5 + 2.6 * S.Chord_TaxDebt, '-.');
    draw_bezier_te(ax, thG(7), thG(1), R0 * 0.88, 0.12, c_teal,    0.7 + 3.8 * S.Chord_PreDist, '-');
    draw_bezier_te(ax, thG(7), thG(3), R0 * 0.88, 0.10, c_teal,    0.5 + 2.7 * S.Chord_PreDist, '-');
    draw_bezier_te(ax, thG(6), thG(4), R0 * 0.88, 0.22, c_blue,    0.7 + 3.1 * S.Chord_KinCare, '-');
    draw_bezier_te(ax, thG(3), thG(2), R0 * 0.88, 0.35, c_purple,  0.7 + 3.1 * S.Chord_Tuakana, '-');

    x3  = R0 * cos(thG(3)); y3  = R0 * sin(thG(3));
    ux3 = 0.65 * cos(thG(3)) + 0.35 * sin(thG(3));
    uy3 = 0.65 * sin(thG(3)) - 0.35 * cos(thG(3));
    len_em = min(0.52, 0.11 + 1.50 * (S.Emig_Top_Pct / 100.0));
    plot(ax, [x3, x3 + len_em * ux3], [y3, y3 + len_em * uy3], '-', 'Color', c_crimson, 'LineWidth', 2.1);
    plot(ax, x3 + len_em * ux3, y3 + len_em * uy3, '^', 'MarkerSize', 5.0, ...
        'MarkerFaceColor', c_crimson, 'MarkerEdgeColor', c_crimson);

    is_fi = strcmpi(Meta.Country_Short, 'FI');
    if is_fi
        g2_lbl = sprintf('G2: HILMO %.0f%%', 100.0 * S.Psy_Load);
    else
        g2_lbl = sprintf('G2: Adol %.0f%%',  100.0 * S.Psy_Load);
    end

    gate_tags = { ...
        sprintf('G1: 0-5 (%.0f%% str)', S.Hardship_Pct); ...
        g2_lbl; ...
        sprintf('G3: 20 (-%.0f%%)', S.Emig_Top_Pct); ...
        sprintf('G4: %.2fxQ|%.0f%%t', S.Q_Max, S.tau_l_Pct); ...
        sprintf('G5: z_h %.0f%%', S.Thriving_Pct); ...
        sprintf('G6: %.0f|%.0f%%D', S.Super_Age, S.Debt_PctGDP); ...
        sprintf('G7: EstTax %.0f%%', S.tau_b_Pct)};

    plot(ax, R0 * cos(thG), R0 * sin(thG), 'o', 'MarkerSize', 7.0, 'MarkerFaceColor', 'w', ...
        'MarkerEdgeColor', [0.16, 0.22, 0.30], 'LineWidth', 1.5);

    for g = 1:nG
        xl = 1.32 * cos(thG(g));
        yl = 1.32 * sin(thG(g));
        ha = 'center';
        if cos(thG(g)) > 0.28
            ha = 'left';  xl = 1.23 * cos(thG(g));
        elseif cos(thG(g)) < -0.28
            ha = 'right'; xl = 1.23 * cos(thG(g));
        end
        text(ax, xl, yl, gate_tags{g}, 'Interpreter', 'none', 'FontName', def_font, ...
            'FontSize', 7.2, 'FontWeight', 'bold', 'HorizontalAlignment', ha, ...
            'Color', [0.14, 0.19, 0.26]);
    end

    text(ax, 0.0, 1.49, S.Label, ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 8.6, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'Color', [0.08, 0.14, 0.22]);
end

function draw_bezier_te(ax, th1, th2, r_end, ctrl_pull, col_rgb, lw, ls)
    p0 = r_end * [cos(th1), sin(th1)];
    p2 = r_end * [cos(th2), sin(th2)];
    p1 = ctrl_pull * 0.5 * (p0 + p2);
    s  = linspace(0, 1, 36)';
    B  = ((1 - s) .^ 2) * p0 + (2 * (1 - s) .* s) * p1 + (s .^ 2) * p2;
    plot(ax, B(:, 1), B(:, 2), ls, 'Color', col_rgb, 'LineWidth', lw);
    plot(ax, B(28, 1), B(28, 2), 'o', 'MarkerSize', max(3.0, 1.12 * lw), ...
        'MarkerFaceColor', col_rgb, 'MarkerEdgeColor', 'w', 'LineWidth', 0.55);
end

function yl = compute_shared_twoera_ylim(B_nz, B_fi)
    v  = [B_nz(1).Primary_CE(:); B_nz(1).Ref_CE(:); B_nz(2).Primary_CE(:); ...
          B_fi(1).Primary_CE(:); B_fi(1).Ref_CE(:); B_fi(2).Primary_CE(:); 0];
    lo = min(v); hi = max(v);
    sp = max(4.0, hi - lo);
    yl = [lo - 0.20 * sp, hi + 0.24 * sp];
end

function render_twoera_shear_bridge(ax, B, yl_shared, show_ylabel, def_font)
    hold(ax, 'on'); grid(ax, 'on'); box(ax, 'on');

    c_teal    = [0.00, 0.54, 0.43];
    c_crimson = [0.78, 0.14, 0.18];
    c_navy    = [0.12, 0.30, 0.60];

    xp    = (1:6)';
    y_pri = B.Primary_CE(:);
    y_ref = B.Ref_CE(:);

    xlim(ax, [0.45, 6.55]);
    ylim(ax, yl_shared);
    plot(ax, [0.45, 6.55], [0, 0], 'k-', 'LineWidth', 1.1);

    if strcmp(B.Mode, 'era1')
        col_p  = c_teal;
        fill_c = [0.85, 0.95, 0.91];
    else
        col_p  = c_crimson;
        fill_c = [0.97, 0.89, 0.90];
    end

    patch(ax, [xp; flipud(xp)], [zeros(6, 1); flipud(y_pri)], fill_c, ...
        'EdgeColor', 'none', 'FaceAlpha', 0.52);

    plot(ax, xp, y_ref, '--o', 'Color', c_navy, 'LineWidth', 1.7, 'MarkerSize', 4.3, 'MarkerFaceColor', 'w');
    plot(ax, xp, y_pri, '-s',  'Color', col_p,  'LineWidth', 2.4, 'MarkerSize', 5.2, 'MarkerFaceColor', col_p);

    set(ax, 'XTick', 1:6, ...
        'XTickLabel', {'P1 Young', 'P2 Lev30-44', 'P3 Parents', 'P4 Prov/Farm', 'P5 PreRet', 'P6 Ret65+'}, ...
        'FontSize', 7.3, 'FontWeight', 'bold');
    if show_ylabel
        ylabel(ax, 'Era Shift / CE (%)', 'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.8, 'FontWeight', 'bold');
    end
    title(ax, B.Title, 'Interpreter', 'none', 'FontName', def_font, 'FontSize', 8.3, 'FontWeight', 'bold');
end

function render_twoera_static_spine(ax, ~, st_code, S_nz, S_fi, def_font)
    hold(ax, 'on'); xlim(ax, [0, 1]); ylim(ax, [0, 1]);
    bg = [0.980, 0.986, 0.994]; ec = [0.68, 0.75, 0.84];
    if strcmp(st_code, 'T2009')
        bg = [0.994, 0.990, 0.972]; ec = [0.82, 0.72, 0.48];
    elseif strcmp(st_code, 'SS0')
        bg = [0.996, 0.982, 0.976]; ec = [0.82, 0.62, 0.58];
    end
    patch(ax, [0, 1, 1, 0], [0, 0, 1, 1], bg, 'EdgeColor', ec, 'LineWidth', 1.3);

    hdr_map = struct( ...
        'T0',    'EPOCH 1 — T0 (1972 NZ | 1967 FI)', ...
        'T2009', 'EPOCH 2 — T2009 SYNCHRONIZED PIVOT', ...
        'SS0',   'EPOCH 3 — 2026 SS0 OBSERVED BASELINE');
    text(ax, 0.50, 0.945, hdr_map.(st_code), ...
        'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 8.1, 'FontWeight', 'bold', ...
        'Color', [0.10, 0.16, 0.24], 'Interpreter', 'none');

    % 1. Compact Telemetry Block (Y in [0.635, 0.885]):
    rows_txt = { ...
        sprintf('Debt (%% GDP):     NZ %4.1f%% | FI %4.1f%%', S_nz.Debt_PctGDP, S_fi.Debt_PctGDP); ...
        sprintf('Labor Tax (tau_l): NZ %4.1f%% | FI %4.1f%%', S_nz.tau_l_Pct,   S_fi.tau_l_Pct); ...
        sprintf('Gate 1/2 (G1/Str): %.2f/%.0f%% | %.2f/%.0f%%', S_nz.G_ece, S_nz.Hardship_Pct, S_fi.G_ece, S_fi.Hardship_Pct); ...
        sprintf('Peak Metro Rent Q: NZ %4.2fx | FI %4.2fx',   S_nz.Q_Max,       S_fi.Q_Max); ...
        sprintf('Estate / Corp Tax: %.0f%%/%.0f%% | %.0f%%/%.0f%%', S_nz.tau_b_Pct, S_nz.tau_k_Pct, S_fi.tau_b_Pct, S_fi.tau_k_Pct); ...
        sprintf('Gate-3 Psy / z_h:  %.0f%%/%.0f%% | %.0f%%/%.0f%%', ...
            100.0 * S_nz.Psy_Load, S_nz.Thriving_Pct, 100.0 * S_fi.Psy_Load, S_fi.Thriving_Pct)};
    y_vals = linspace(0.875, 0.645, numel(rows_txt));
    text(ax, repmat(0.032, numel(rows_txt), 1), y_vals(:), rows_txt, 'Interpreter', 'none', ...
        'FontName', def_font, 'FontSize', 6.45, 'FontWeight', 'bold', 'Color', [0.16, 0.20, 0.28]);

    % Divider 1:
    plot(ax, [0.03, 0.97], [0.605, 0.605], '-', 'Color', ec, 'LineWidth', 0.8);

    % 2. Local Chord Key (Repeated at Every Ring Row; Y in [0.365, 0.585]):
    text(ax, 0.50, 0.572, 'CHORD KEY (Thicker = Larger Transfer / Fiscal Load)', ...
        'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 6.1, 'FontWeight', 'bold', ...
        'Color', [0.24, 0.30, 0.38], 'Interpreter', 'none');

    c_teal    = [0.00, 0.54, 0.43];
    c_crimson = [0.78, 0.14, 0.18];
    c_amber   = [0.86, 0.48, 0.04];
    c_rust    = [0.62, 0.18, 0.36];
    c_blue    = [0.14, 0.44, 0.76];
    c_purple  = [0.48, 0.20, 0.66];

    key_specs = { ...
        '-',  c_teal,    'Pre-Dist & Est.Tax'; ...
        '-',  c_crimson, 'Metro Rent & Emig'; ...
        '--', c_amber,   'Net Priv. Bequests'; ...
        '-.', c_rust,    'Tax & Aging Debt'; ...
        '-',  c_blue,    'Kinship / Whanau'; ...
        '-',  c_purple,  'Adol. Mentoring'};
    kx = [0.032, 0.515, 0.032, 0.515, 0.032, 0.515];
    ky = [0.518, 0.518, 0.452, 0.452, 0.386, 0.386];
    for k = 1:6
        plot(ax, [kx(k), kx(k) + 0.062], [ky(k), ky(k)], key_specs{k, 1}, ...
            'Color', key_specs{k, 2}, 'LineWidth', 2.2);
        text(ax, kx(k) + 0.074, ky(k), key_specs{k, 3}, 'Interpreter', 'none', ...
            'FontName', def_font, 'FontSize', 5.95, 'FontWeight', 'bold', ...
            'Color', [0.16, 0.20, 0.28], 'VerticalAlignment', 'middle');
    end

    % Divider 2:
    plot(ax, [0.03, 0.97], [0.342, 0.342], '-', 'Color', ec, 'LineWidth', 0.8);

    % 3. Two-Column Bottom Block (Y in [0.035, 0.325]):
    %    Left Col (x=0.032): Institutional Chord Narrative (~1.5x line spacing)
    %    Right Col (x=0.525): Outer Halo Age-Cohort Color Key + Live Red/Amber Triggers
    plot(ax, [0.505, 0.505], [0.035, 0.320], '-', 'Color', ec, 'LineWidth', 0.7);

    if strcmp(st_code, 'T0')
        nz_lines = { ...
            'NZ: 18% estate duty splits G7 into teal'; ...
            '    recycle vs thin amber private heirs;'; ...
            '    1.28x rent keeps crimson minimal.'};
        fi_lines = { ...
            'FI: Two-track schooling keeps teal'; ...
            '    Gate 1-2 thin (23% struggle),'; ...
            '    while 14.5% debt keeps plum light.'};
    elseif strcmp(st_code, 'T2009')
        nz_lines = { ...
            'NZ: 0% estate tax & 2.32x rent swell'; ...
            '    amber G7->G5 & crimson rent chords'; ...
            '    while starving teal G7 recycle.'};
        fi_lines = { ...
            'FI: Peruskoulu & 13% estate tax thicken'; ...
            '    teal pre-dist, smoothing cohort'; ...
            '    gaps before post-2009 shocks.'};
    else
        nz_lines = { ...
            'NZ: 3.10x rent & 0% estate tax lock in'; ...
            '    thick crimson/amber & thin teal,'; ...
            '    tilting flows toward older wealth.'};
        fi_lines = { ...
            'FI: Thick teal Gate 1-2 holds steady,'; ...
            '    but aging & HILMO thicken plum'; ...
            '    tax/debt and thin violet.'};
    end
    text(ax, repmat(0.032, 3, 1), [0.305; 0.268; 0.231], nz_lines, 'Interpreter', 'none', ...
        'FontName', def_font, 'FontSize', 5.85, 'FontWeight', 'bold', 'Color', [0.00, 0.34, 0.28]);
    text(ax, repmat(0.032, 3, 1), [0.168; 0.131; 0.094], fi_lines, 'Interpreter', 'none', ...
        'FontName', def_font, 'FontSize', 5.85, 'FontWeight', 'bold', 'Color', [0.10, 0.25, 0.54]);

    % Right Column: Plain-English Outer Halo Lived-Condition Key & Epoch Triggers
    text(ax, 0.522, 0.308, 'OUTER HALO (Per-Age Lived Buffer)', 'Interpreter', 'none', ...
        'FontName', def_font, 'FontSize', 5.8, 'FontWeight', 'bold', 'Color', [0.22, 0.28, 0.36]);

    halo_cols = {c_teal, c_amber, c_crimson};
    halo_lbls = { ...
        'Teal:  Universal buffer / manageable rent'; ...
        'Amber: Partial buffer; rent or tax friction'; ...
        'Red:   Unbuffered hardship or rent/tax pinch'};
    hy = [0.268; 0.232; 0.196];
    for h = 1:3
        patch(ax, [0.522, 0.556, 0.556, 0.522], [hy(h) - 0.010, hy(h) - 0.010, hy(h) + 0.010, hy(h) + 0.010], ...
            halo_cols{h}, 'EdgeColor', 'none', 'FaceAlpha', 0.68);
        text(ax, 0.566, hy(h), halo_lbls{h}, 'Interpreter', 'none', 'FontName', def_font, ...
            'FontSize', 5.35, 'FontWeight', 'bold', 'Color', [0.16, 0.20, 0.28], 'VerticalAlignment', 'middle');
    end

    [nz_halo_lines, fi_halo_lines] = describe_epoch_halo_triggers_te(st_code, S_nz, S_fi);
    text(ax, [0.522; 0.522], [0.150; 0.118], nz_halo_lines, 'Interpreter', 'none', ...
        'FontName', def_font, 'FontSize', 5.35, 'FontWeight', 'bold', 'Color', [0.00, 0.34, 0.28]);
    text(ax, [0.522; 0.522], [0.078; 0.046], fi_halo_lines, 'Interpreter', 'none', ...
        'FontName', def_font, 'FontSize', 5.35, 'FontWeight', 'bold', 'Color', [0.10, 0.25, 0.54]);
end

function [nz_l, fi_l] = describe_epoch_halo_triggers_te(st_code, S_nz, S_fi)
    nz_r = fmt_gate_set_te(find(S_nz.Gate_Lift_7x1 < 0.44));
    nz_a = fmt_gate_set_te(find(S_nz.Gate_Lift_7x1 >= 0.44 & S_nz.Gate_Lift_7x1 < 0.64));
    nz_t = fmt_gate_set_te(find(S_nz.Gate_Lift_7x1 >= 0.64));

    fi_r = fmt_gate_set_te(find(S_fi.Gate_Lift_7x1 < 0.44));
    fi_a = fmt_gate_set_te(find(S_fi.Gate_Lift_7x1 >= 0.44 & S_fi.Gate_Lift_7x1 < 0.64));
    fi_t = fmt_gate_set_te(find(S_fi.Gate_Lift_7x1 >= 0.64));

    if strcmp(st_code, 'T0')
        nz_why = sprintf('no univ ECEC; %.2fx Q & Super shield %s', S_nz.Q_Max, nz_t);
        fi_why = sprintf('%.0f%% pre-Peruskoulu str; low %.0f%% debt', S_fi.Hardship_Pct, S_fi.Debt_PctGDP);
    elseif strcmp(st_code, 'T2009')
        nz_why = sprintf('%.0f%% str, %.2fx rent; %s elders buffered', S_nz.Hardship_Pct, S_nz.Q_Max, nz_t);
        fi_why = sprintf('Peruskoulu buffers G1; %.0f%% tax strains G4', S_fi.tau_l_Pct);
    else
        nz_why = sprintf('%.0f%% str & %.2fx rent vs %s elders Teal', S_nz.Hardship_Pct, S_nz.Q_Max, nz_t);
        fi_why = sprintf('%.0f%% tax & %.0f%% S2 debt; G1 stays %.0f%% str', S_fi.tau_l_Pct, S_fi.Debt_PctGDP, S_fi.Hardship_Pct);
    end

    nz_l = { ...
        sprintf('NZ Red[%s] Amb[%s] Teal[%s]', nz_r, nz_a, nz_t); ...
        sprintf('   -> %s.', nz_why)};
    fi_l = { ...
        sprintf('FI Red[%s] Amb[%s] Teal[%s]', fi_r, fi_a, fi_t); ...
        sprintf('   -> %s.', fi_why)};
end

function s = fmt_gate_set_te(idx)
    if isempty(idx)
        s = 'none';
    else
        s = strjoin(arrayfun(@(g) sprintf('G%d', g), idx(:)', 'UniformOutput', false), ',');
    end
end

function render_twoera_bridge_spine(ax, ~, B_nz, B_fi, def_font)
    hold(ax, 'on'); xlim(ax, [0, 1]); ylim(ax, [0, 1]);
    patch(ax, [0, 1, 1, 0], [0, 0, 1, 1], [0.992, 0.988, 0.974], ...
        'EdgeColor', [0.82, 0.74, 0.54], 'LineWidth', 1.15);

    c_teal    = [0.00, 0.54, 0.43];
    c_crimson = [0.78, 0.14, 0.18];
    c_navy    = [0.12, 0.30, 0.60];
    is_era1   = strcmp(B_nz.Mode, 'era1');
    col_pri   = c_crimson;
    if is_era1, col_pri = c_teal; end

    if is_era1
        hdr_s = 'ERA 1 BRIDGE — T0 -> T2009';
    else
        hdr_s = 'ERA 2 BRIDGE — T2009 -> SS0';
    end
    text(ax, 0.50, 0.920, hdr_s, ...
        'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 8.0, 'FontWeight', 'bold', ...
        'Color', [0.36, 0.22, 0.04], 'Interpreter', 'none');

    % 1. Local Line-Style Legend Swatches:
    plot(ax, [0.035, 0.115], [0.815, 0.815], '-s', 'Color', col_pri, 'LineWidth', 2.0, ...
        'MarkerSize', 4.0, 'MarkerFaceColor', col_pri);
    text(ax, 0.135, 0.815, sprintf('Solid: %s', B_nz.Primary_Lbl), 'Interpreter', 'none', ...
        'FontName', def_font, 'FontSize', 6.1, 'FontWeight', 'bold', 'Color', [0.16, 0.20, 0.28], ...
        'VerticalAlignment', 'middle');

    plot(ax, [0.035, 0.115], [0.730, 0.730], '--o', 'Color', c_navy, 'LineWidth', 1.6, ...
        'MarkerSize', 3.8, 'MarkerFaceColor', 'w');
    text(ax, 0.135, 0.730, 'Dashed: Full 55-Yr Cumulative Shift', 'Interpreter', 'none', ...
        'FontName', def_font, 'FontSize', 6.1, 'FontWeight', 'bold', 'Color', [0.16, 0.20, 0.28], ...
        'VerticalAlignment', 'middle');

    % 2. Cohort Shift Readout:
    text(ax, [0.035; 0.035], [0.625; 0.550], { ...
        sprintf('Young (P1-P3): NZ %+.1f%% | FI %+.1f%%', B_nz.Young_Shift, B_fi.Young_Shift); ...
        sprintf('Elder (P5-P6): NZ %+.1f%% | FI %+.1f%%', B_nz.Elder_Shift, B_fi.Elder_Shift)}, ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.25, 'FontWeight', 'bold', ...
        'Color', [0.22, 0.18, 0.10]);

    plot(ax, [0.03, 0.97], [0.490, 0.490], '-', 'Color', [0.82, 0.74, 0.54], 'LineWidth', 0.8);

    % 3. Institutional Narrative for the Era (~1.5x line spacing):
    if is_era1
        nz_b = { ...
            'NZ: Tax/housing policy compresses young & parent cohorts'; ...
            '    while lifting older incumbent property holders.'};
        fi_b = { ...
            'FI: Peruskoulu & ECEC lift young cohorts, smoothing'; ...
            '    generational outcomes rather than widening gaps.'};
    else
        nz_b = { ...
            'NZ: Post-quake debt & metro LVR cliff compound the'; ...
            '    Era-1 upward transfer away from young families.'};
        fi_b = { ...
            'FI: Aging debt & HILMO squeeze working-age cohorts'; ...
            '    even as universal early-childhood buffers hold.'};
    end
    text(ax, [0.035; 0.035], [0.415; 0.340], nz_b, 'Interpreter', 'none', ...
        'FontName', def_font, 'FontSize', 5.95, 'FontWeight', 'bold', 'Color', [0.00, 0.34, 0.28]);
    text(ax, [0.035; 0.035], [0.235; 0.160], fi_b, 'Interpreter', 'none', ...
        'FontName', def_font, 'FontSize', 5.95, 'FontWeight', 'bold', 'Color', [0.10, 0.25, 0.54]);
end

function render_twoera_legend_dock(ax, def_font)
    hold(ax, 'on'); xlim(ax, [0, 1]); ylim(ax, [0, 1]);
    patch(ax, [0, 1, 1, 0], [0, 0, 1, 1], [0.975, 0.982, 0.992], ...
        'EdgeColor', [0.72, 0.78, 0.86], 'LineWidth', 1.1);

    c_teal    = [0.00, 0.54, 0.43];
    c_crimson = [0.78, 0.14, 0.18];
    c_amber   = [0.86, 0.48, 0.04];
    c_rust    = [0.62, 0.18, 0.36];
    c_blue    = [0.14, 0.44, 0.76];
    c_purple  = [0.48, 0.20, 0.66];

    specs = { ...
        '-',  c_teal,    'Public Pre-Distribution & Taxed Estate Recycle (G7/Crown -> G1 Ages 0-5 & G3 Age-20)'; ...
        '--', c_amber,   'Net Private Bequests After Estate Tax (G7 80+ -> G5 45-64 Heirs; Swells When tau_b -> 0%)'; ...
        '-',  c_crimson, 'Metro Land-Rent Extraction (G4 Families -> Landlords) & G3 Emig Leak'; ...
        '-.', c_rust,    'Labor-Tax & Public-Debt Aging Wedge (G4/G5 Workers -> G6/Debt; Surges Post-2009 in FI)'; ...
        '-',  c_blue,    'Reciprocal Kinship / Neuvola / Whanau Care Buffer (G6 Elder -> G4 Young Parents)'; ...
        '-',  c_purple,  'Adolescent Mentoring / Oppilashuolto / Tuakana Chord (G3 -> G2 Ages 12-14)'};

    xs = [0.014, 0.512, 0.014, 0.512, 0.014, 0.512];
    ys = [0.78,  0.78,  0.48,  0.48,  0.18,  0.18];
    for k = 1:size(specs, 1)
        plot(ax, [xs(k), xs(k) + 0.025], [ys(k), ys(k)], specs{k, 1}, 'Color', specs{k, 2}, 'LineWidth', 2.7);
        text(ax, xs(k) + 0.031, ys(k), specs{k, 3}, 'Interpreter', 'none', 'FontName', def_font, ...
            'FontSize', 7.45, 'FontWeight', 'bold', 'Color', [0.14, 0.18, 0.26], 'VerticalAlignment', 'middle');
    end
end

function write_twoera_csv(csv_path, TNZ, TFI)
    fid = fopen(csv_path, 'w');
    if fid < 0
        error('Plot_PhasePortrait_A1_TwoEra_Historical_Twins:CSVOpenFailed', 'Cannot open %s', csv_path);
    end
    cleaner = onCleanup(@() fclose(fid));
    fprintf(fid, ['Epoch_Order,Epoch_Code,' ...
                  'NZ_Debt_PctGDP,NZ_TaxLabor_Pct,NZ_Gece1,NZ_Hardship_Pct,NZ_QMax,NZ_TauB_Pct,NZ_PsyLoad_Pct,NZ_Chord_PreDist,NZ_Chord_RentExt,NZ_Chord_TaxDebt,' ...
                  'FI_Debt_PctGDP,FI_TaxLabor_Pct,FI_Gece1,FI_Hardship_Pct,FI_QMax,FI_TauB_Pct,FI_PsyLoad_Pct,FI_Chord_PreDist,FI_Chord_RentExt,FI_Chord_TaxDebt\n']);
    ep_orders = [1, 3, 5];
    for i = 1:3
        sn = TNZ.Static(i);
        sf = TFI.Static(i);
        fprintf(fid, ['%d,%s,' ...
                      '%.2f,%.2f,%.4f,%.2f,%.3f,%.2f,%.2f,%.4f,%.4f,%.4f,' ...
                      '%.2f,%.2f,%.4f,%.2f,%.3f,%.2f,%.2f,%.4f,%.4f,%.4f\n'], ...
            ep_orders(i), sn.Code, ...
            sn.Debt_PctGDP, sn.tau_l_Pct, sn.G_ece, sn.Hardship_Pct, sn.Q_Max, sn.tau_b_Pct, 100.0 * sn.Psy_Load, sn.Chord_PreDist, sn.Chord_RentExt, sn.Chord_TaxDebt, ...
            sf.Debt_PctGDP, sf.tau_l_Pct, sf.G_ece, sf.Hardship_Pct, sf.Q_Max, sf.tau_b_Pct, 100.0 * sf.Psy_Load, sf.Chord_PreDist, sf.Chord_RentExt, sf.Chord_TaxDebt);
    end
end

function v = get_opt_te(S, fld, def_v)
    if isstruct(S) && isfield(S, fld) && ~isempty(S.(fld))
        v = S.(fld);
    else
        v = def_v;
    end
end
