function Out = Plot_PhasePortrait_A1_SevenStage_Lifecycle_Twins(Opts)
%% A1 MASTER POSTER: 7-STAGE LIFECYCLE PHASE RINGS & TRANSITION BRIDGES (NZ VS. FINLAND PEER COMPARISON)
% File: plots/Plot_PhasePortrait_A1_SevenStage_Lifecycle_Twins.m
% Format: ISO A1 Portrait ('a1_portrait', 594 x 841 mm) for large-format plotter & peer policy dialogue
%
% Chronological Peer Architecture (7 Rows x 3 Columns, Shared Invariant Chord Scale, Zero In-Axes Legends):
%   Row 1 (Static) : T0 Historical Inception — 1972 Dunedin (NZ_Dunedin1972) vs. 1967 Pre-Peruskoulu (FI_Peruskoulu1967)
%   Row 2 (Bridge) : T0 -> SS0 Half-Century Divergence — NZ Asset/Land Unwind vs. FI Peruskoulu Lift + VM S2 Aging Load
%   Row 3 (Static) : SS0 2026 Observed Baseline — NZ Land-Rent/Gate-1 Deficit vs. FI Labor-Tax/VM-S2 & Gate-3HILMO Pinch
%   Row 4 (Bridge) : SS0 -> SS1 Renewal Launch — NZ Te Kahui Waka P80 Ramp vs. FI Nordic Lifecycle Gate-3 & z_h Shift
%   Row 5 (Static) : SS1 Capability & Enterprise Anchor — Convergent Gate 1-3 Foundation & Productive Capital Shift
%   Row 6 (Bridge) : SS1 -> SS2 Actuarial Harvest — Debt Sinking, Labor-Tax Relief & Retirement-Gate Dividend
%   Row 7 (Static) : SS2 Stewardship Attractor — Full In-Phase Intergenerational Resonance Across Both Jurisdictions

if nargin < 1 || isempty(Opts)
    Opts = struct();
end

Ensure_Workbench_Initialized();

prof_nz    = get_opt_a1(Opts, 'Profile_NZ',    'NZ_Dunedin1972');
prof_fi    = get_opt_a1(Opts, 'Profile_FI',    'FI_FBC1987');
prof_fi_t0 = get_opt_a1(Opts, 'Profile_FI_T0', 'FI_Peruskoulu1967');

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

%% 1. Pure Upstream Routing on a Single Shared Physical Scale (Zero Hardcoded Policy Assumptions)
Twin_NZ = build_seven_stage_twin_state(P_NZ, []);
Twin_FI = build_seven_stage_twin_state(P_FI, P_FI_T0);

csv_path = fullfile(OutputDir, sprintf('Table_PhasePortrait_A1_SevenStage_Lifecycle_Twins_%s.csv', AnchorTag));
if write_csv
    write_seven_stage_csv(csv_path, Twin_NZ, Twin_FI);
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

%% 2. Render ISO A1 Portrait 7x3 Architectural Sheet
vis_mode = IGW_UI_Style('headless_vis');
if isfield(Opts, 'Visible') && strcmpi(Opts.Visible, 'on'), vis_mode = 'on'; end

fig = IGW_UI_Style('figure_iso', 'a1_portrait', ...
    'Name', sprintf('A1 7-Stage Peer Lifecycle Comparison: %s vs. %s -> %s', ...
        P_NZ.Profile_ID, P_FI_T0.Profile_ID, P_FI.Profile_ID), ...
    'Visible', vis_mode);

def_font = get(0, 'DefaultAxesFontName');
if isempty(def_font), def_font = 'Helvetica'; end

% Title Banner (Y in [0.946, 0.990]):
ax_hdr = axes('Parent', fig, 'Position', [0.025, 0.946, 0.950, 0.044], 'Visible', 'off');
text(ax_hdr, 0.50, 0.70, ...
    sprintf('SEVEN-STAGE LIFECYCLE PHASE COMPARISON: AOTEAROA NEW ZEALAND (%s) vs. FINLAND (%s -> %s)', ...
    P_NZ.Profile_ID, P_FI_T0.Profile_ID, P_FI.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 14.4, 'FontWeight', 'bold', ...
    'Color', [0.08, 0.13, 0.20], 'Interpreter', 'none');
text(ax_hdr, 0.50, 0.18, ...
    'Same Global Winds, Different Historical Choices (1967/1972 -> 2026 SS0), Shared Future Convergence (SS1 -> SS2) on One Invariant Chord Scale', ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 10.4, ...
    'Color', [0.28, 0.34, 0.42], 'Interpreter', 'none');

% Master Sheet-Wide Legend & Chord Key Dock (Y in [0.900, 0.942] — zero legends inside data panels):
ax_leg = axes('Parent', fig, 'Position', [0.025, 0.900, 0.950, 0.041], 'Visible', 'off');
render_a1_master_legend_dock(ax_leg, def_font);

% Column Header Pills (Y in [0.876, 0.896]):
ax_ch = axes('Parent', fig, 'Position', [0.025, 0.876, 0.950, 0.020], 'Visible', 'off');
hold(ax_ch, 'on'); xlim(ax_ch, [0, 1]); ylim(ax_ch, [0, 1]);
text(ax_ch, 0.185, 0.50, sprintf('AOTEAROA NEW ZEALAND (%s: 1972 -> 2026 -> SS2)', P_NZ.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 10.8, 'FontWeight', 'bold', ...
    'Color', [0.00, 0.36, 0.30], 'Interpreter', 'none');
text(ax_ch, 0.500, 0.50, 'INVARIANT TELEMETRY & PEER DIAGNOSTIC SPINE (NZ | FI)', ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 10.4, 'FontWeight', 'bold', ...
    'Color', [0.16, 0.22, 0.32], 'Interpreter', 'none');
text(ax_ch, 0.815, 0.50, sprintf('FINLAND (%s 1967 -> %s 2026 -> SS2)', P_FI_T0.Profile_ID, P_FI.Profile_ID), ...
    'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 10.8, 'FontWeight', 'bold', ...
    'Color', [0.10, 0.28, 0.58], 'Interpreter', 'none');

% 7-Row Grid Geometry (Y from 0.022 up to 0.870):
row_h_vec = [0.128; 0.093; 0.128; 0.093; 0.128; 0.093; 0.128];
row_gap   = 0.0095;
y_top_cur = 0.870;

x_col_nz  = 0.032; w_col_side = 0.340;
x_col_sp  = 0.386; w_col_sp   = 0.228;
x_col_fi  = 0.628;

stage_codes = {'T0', 'T0_to_SS0', 'SS0', 'SS0_to_SS1', 'SS1', 'SS1_to_SS2', 'SS2'};
static_map  = [1, 0, 2, 0, 3, 0, 4];
bridge_map  = [0, 1, 0, 2, 0, 3, 0];

for r = 1:7
    rh = row_h_vec(r);
    yb = y_top_cur - rh;
    y_top_cur = yb - row_gap;

    ax_nz = axes('Parent', fig, 'Position', [x_col_nz, yb, w_col_side, rh], 'FontName', def_font);
    ax_sp = axes('Parent', fig, 'Position', [x_col_sp, yb, w_col_sp,   rh], 'Visible', 'off');
    ax_fi = axes('Parent', fig, 'Position', [x_col_fi, yb, w_col_side, rh], 'FontName', def_font);

    if static_map(r) > 0
        si = static_map(r);
        render_lifecycle_chord_ring(ax_nz, Twin_NZ.Static(si), Twin_NZ.Meta, def_font);
        render_lifecycle_chord_ring(ax_fi, Twin_FI.Static(si), Twin_FI.Meta, def_font);
        render_static_spine_card(ax_sp, r, stage_codes{r}, Twin_NZ.Static(si), Twin_FI.Static(si), ...
            Twin_NZ.Meta, Twin_FI.Meta, def_font);
    else
        bi = bridge_map(r);
        yl_shared = compute_shared_bridge_ylim(Twin_NZ.Bridge(bi), Twin_FI.Bridge(bi));
        render_transition_shear_bridge(ax_nz, Twin_NZ.Bridge(bi), yl_shared, true,  def_font);
        render_transition_shear_bridge(ax_fi, Twin_FI.Bridge(bi), yl_shared, false, def_font);
        render_bridge_spine_card(ax_sp, r, Twin_NZ.Bridge(bi), Twin_FI.Bridge(bi), def_font);
    end
end

png_path = fullfile(OutputDir, sprintf('Fig_PhasePortrait_A1_SevenStage_Lifecycle_Twins_%s.png', AnchorTag));
IGW_UI_Style('export_png', fig, png_path, 300);
fprintf('  -> Saved A1 7-Stage Peer Lifecycle Phase Portrait (NZ vs. FI) to: %s\n', png_path);

if strcmpi(vis_mode, 'off') && ishghandle(fig)
    close(fig);
end

Out.FigurePath = png_path;
end

%% =========================================================================
%  UPSTREAM 7-STAGE STATE BUILDER (INVARIANT YARDSTICK + AUTHENTIC LABELS)
%% =========================================================================
function T = build_seven_stage_twin_state(P0, P_Hist_T0)
    DS_0  = Load_Empirical_Profile(P0.Profile_ID);
    SP    = Resolve_Sankey_Priors(DS_0);
    RPS   = Default_Reform_Phase_Specs(P0, true);
    Coh   = Compute_Cohort_Incidence_And_TaxBase_Ledger(P0, [], struct('Write_CSV', false));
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
    kw_base_v = zeros(N_reg, 1);
    for k = 1:N_reg
        hk = ['HH_', Regions{k}];
        if isfield(P0, 'K_whanau_base') && isfield(P0.K_whanau_base, hk)
            kw_base_v(k) = P0.K_whanau_base.(hk);
        else
            kw_base_v(k) = 0.34;
        end
    end
    kw_ss0_mean = sum(pop_w .* kw_base_v);

    Q_ss1_vec = Q_ss0_vec .* Coh.Q_Eff_SS1_Reg(:);
    Q_ss2_vec = Q_ss0_vec .* Coh.Q_Eff_SS2_Reg(:);

    % Sovereign Debt (% GDP) & Corporate Tax Schedules across T0, SS0, SS1, SS2:
    debt_ss0 = resolve_debt0_pct(P0);
    debt_ss1 = max(18.0, debt_ss0 - 6.5);
    debt_ss2 = max(15.0, debt_ss0 - 20.0);

    tau_k_0 = P0.tau_k_firm_sched(1);
    tau_k_1 = P0.tau_k_firm_sched(2);
    tau_k_2 = P0.tau_k_firm_sched(3);

    % Base S1/S2 universal early-childhood & comprehensive school cushion already present in SS0:
    base_cush_0 = mean(SP.Base_S1_Cushion) * 0.5 + 0.5 * SP.Base_S2_ECE_Lift;
    psy_sh_0    = SP.Psy_Share_SS0_SS1(1);
    psy_sh_1    = SP.Psy_Share_SS0_SS1(2);

    % --- Resolve T0 Historical Inception (Explicit FI_Peruskoulu1967 when provided; Sankey Priors for NZ) ---
    if ~isempty(P_Hist_T0) && isstruct(P_Hist_T0)
        SP_T0      = Resolve_Sankey_Priors(P_Hist_T0.Profile_ID);
        Q_t0_vec   = cellfun(@(r) P_Hist_T0.Q_reg_base.(['HH_', r]), P_Hist_T0.Regions(:));
        tau_l_t0   = P_Hist_T0.tau_l;
        sup_t0     = P_Hist_T0.Super_Age_Base;
        gece1_t0   = P_Hist_T0.G_ece1_sched(1);
        gece2_t0   = P_Hist_T0.G_ece2_sched(1);
        ygr_t0     = P_Hist_T0.YouthGrant_sched(1);
        taub_t0    = P_Hist_T0.tau_b;
        taua_t0    = P_Hist_T0.tau_a_firm_sched(1);
        tauk_t0    = P_Hist_T0.tau_k;
        debt_t0    = resolve_debt0_pct(P_Hist_T0);
        frac_str_t0= resolve_struggle_frac(P_Hist_T0);
        thrv_t0    = SP_T0.P_Ret_SS0(3, 4);
        cush_t0    = 0.5 * mean(SP_T0.Base_S1_Cushion) + 0.5 * SP_T0.Base_S2_ECE_Lift;
        psy_t0     = SP_T0.Psy_Share_SS0_SS1(1);
        kw_t0      = kw_ss0_mean * 1.15;
        if isfield(P_Hist_T0, 'Emig_Rate_Top_Base')
            emig_t0 = P_Hist_T0.Emig_Rate_Top_Base;
        else
            emig_t0 = 0.075;
        end
        lbl_t0 = 'T0: 1967 Pre-Peruskoulu Two-Track';
    else
        q_t0_4 = SP.Q_T0_Vec(:);
        if N_reg <= numel(q_t0_4), Q_t0_vec = q_t0_4(1:N_reg); else, Q_t0_vec = [q_t0_4(1); q_t0_4]; end
        tau_l_t0   = SP.tau_l_T0;
        sup_t0     = P0.Super_Age_Base;
        gece1_t0   = SP.G_ece_T0;
        gece2_t0   = max(0.020, 0.85 * SP.G_ece_T0);
        ygr_t0     = 0.0;
        taub_t0    = SP.tau_b_T0;
        taua_t0    = 0.0;
        tauk_t0    = SP.tau_k_T0;
        debt_t0    = 18.5; % Historical early-1970s NZ net public debt benchmark (~18-20% GDP pre-Think Big)
        frac_str_t0= 0.135;
        thrv_t0    = 0.5 * (SP.P_Ret_SS0(3, 4) + SP.P_Ret_SS1(3, 4));
        cush_t0    = 0.08;
        psy_t0     = 0.14;
        kw_t0      = kw_ss0_mean * 1.38;
        if isfield(SP, 'Emig_T0_3') && numel(SP.Emig_T0_3) >= 3
            emig_t0 = SP.Emig_T0_3(3);
        else
            emig_t0 = 0.095;
        end
        lbl_t0 = 'T0: 1972 Dunedin Inception';
    end

    if isfield(P0, 'Emig_Rate_Top_Base')
        emig_ss0 = P0.Emig_Rate_Top_Base;
    else
        emig_ss0 = max(emig_t0 * 1.30, 0.12);
    end
    emig_ss1 = emig_ss0 * 0.55;
    emig_ss2 = emig_ss1 * 0.80;

    thrv_ss0 = SP.P_Ret_SS0(3, 4);
    thrv_ss1 = SP.P_Ret_SS1(3, 4);
    thrv_ss2 = SP.P_Ret_SS2(3, 4);

    frac_str_0  = resolve_struggle_frac(P0);
    sched_denom = max(1e-6, P0.Frac_struggling_sched(1));
    frac_str_1  = frac_str_0 * (RPS(1).Frac_struggling / sched_denom);
    frac_str_2  = frac_str_0 * (RPS(2).Frac_struggling / sched_denom);

    tau_l_0 = P0.tau_l;
    tau_l_1 = tau_l_0 + RPS(1).tau_l_delta;
    tau_l_2 = tau_l_0 + RPS(2).tau_l_delta;

    sup_base = P0.Super_Age_Base;
    sup_ss1  = RPS(1).super_age;
    sup_ss2  = RPS(2).super_age;

    % Jurisdiction-authentic stage titles reflecting each country's true institutional position:
    if is_fi
        lbl_ss0 = 'SS0: 2026 Post-Peruskoulu + VM S2 Squeeze';
        lbl_ss1 = 'SS1: Gate-3 HILMO + Under-3 & z_h Shift';
        lbl_ss2 = 'SS2: VM S2 Solvency & Labor-Tax Harvest';
    else
        lbl_ss0 = 'SS0: 2026 Land-Rent & Dual-Gate Deficit';
        lbl_ss1 = 'SS1: Te Kahui Waka Dual-Gate + Land Shift';
        lbl_ss2 = 'SS2: Stewardship & PAYE/Super-64 Harvest';
    end

    S1 = make_static_stage('T0', lbl_t0, ...
        tau_l_t0, sup_t0, gece1_t0, gece2_t0, ygr_t0, taub_t0, taua_t0, tauk_t0, debt_t0, ...
        max(Q_t0_vec), sum(pop_w .* Q_t0_vec), kw_t0, ...
        emig_t0, frac_str_t0, thrv_t0, cush_t0, psy_t0);

    % Resolve true statutory SS0 estate & non-local Crown land levy rates:
    % Note: NZ_Dunedin1972 stores the SS1/SS2 target tau_b (0.150) in Institutions.tau_b without an explicit
    % YAML tau_b_sched override, whereas statutory NZ abolished Estate Duty in 1992 (0% in 2026 SS0 vs 18% in 1972 T0),
    % while FI_FBC1987 explicitly defines tau_b_sched = [0.130, 0.120, 0.120] (active Perintovero) in profile.yaml.
    has_explicit_taub_sched = isfield(DS_0, 'Regime_Schedules') && ...
        isfield(DS_0.Regime_Schedules, 'tau_b_sched') && ~isempty(DS_0.Regime_Schedules.tau_b_sched);
    if has_explicit_taub_sched
        taub_ss0_stat = P0.tau_b_sched(1);
    else
        taub_ss0_stat = 0.0;
    end
    loc_sh_0 = 0.72;
    if isfield(P0, 'Local_PropTax_Share_Of_tau_a_SS0') && ~isempty(P0.Local_PropTax_Share_Of_tau_a_SS0)
        loc_sh_0 = P0.Local_PropTax_Share_Of_tau_a_SS0;
    elseif isfield(P0, 'DataSpec') && isstruct(P0.DataSpec) && isfield(P0.DataSpec, 'Local_Government_Overlay') ...
            && isfield(P0.DataSpec.Local_Government_Overlay, 'Local_PropTax_Share_Of_tau_a_SS0')
        loc_sh_0 = P0.DataSpec.Local_Government_Overlay.Local_PropTax_Share_Of_tau_a_SS0;
    end
    taua_ss0_crown = (1.0 - loc_sh_0) * P0.tau_a_firm_sched(1);

    S2 = make_static_stage('SS0', lbl_ss0, ...
        tau_l_0, sup_base, P0.G_ece1_sched(1), P0.G_ece2_sched(1), P0.YouthGrant_sched(1), ...
        taub_ss0_stat, taua_ss0_crown, tau_k_0, debt_ss0, ...
        max(Q_ss0_vec), sum(pop_w .* Q_ss0_vec), kw_ss0_mean, ...
        emig_ss0, frac_str_0, thrv_ss0, base_cush_0, psy_sh_0);

    S3 = make_static_stage('SS1', lbl_ss1, ...
        tau_l_1, sup_ss1, RPS(1).G_ece_stage1, RPS(1).G_ece_stage2, RPS(1).YouthGrant, ...
        RPS(1).tau_b, RPS(1).tau_a_firm, tau_k_1, debt_ss1, ...
        max(Q_ss1_vec), sum(pop_w .* Q_ss1_vec), kw_ss0_mean * 1.12, ...
        emig_ss1, frac_str_1, thrv_ss1, min(0.92, base_cush_0 + 0.42), 0.72 * psy_sh_1);

    S4 = make_static_stage('SS2', lbl_ss2, ...
        tau_l_2, sup_ss2, RPS(2).G_ece_stage1, RPS(2).G_ece_stage2, RPS(2).YouthGrant, ...
        RPS(2).tau_b, RPS(2).tau_a_firm, tau_k_2, debt_ss2, ...
        max(Q_ss2_vec), sum(pop_w .* Q_ss2_vec), kw_ss0_mean * 1.24, ...
        emig_ss2, frac_str_2, thrv_ss2, min(0.96, base_cush_0 + 0.52), 0.58 * psy_sh_1);

    % --- Assemble the 3 Transition Bridges Across the 6 Voter Personas ---
    PT    = Coh.Persona_Table;
    ce_0b = PT.Track0B_Austerity_CE_Pct(:);
    ce_d1 = PT.Unphased_Day1_CE_Pct(:);
    ce_ph = PT.Phased_10Yr_P80_CE_Pct(:);

    % Bridge 1 (T0 -> SS0): Contrast the actual 55-yr historical cohort shift against forward LTFM/VM-S2 drift:
    % In Finland (1967 -> 2026), Peruskoulu + ECEC lifted young/parent human-capital cohorts while rising tau_l
    % and 84.5% VM S2 debt compressed net working disposable wedges; in NZ (1972 -> 2026), Q_Max 1.28->3.10x and
    % estate-duty repeal penalized young renters/parents while inflating older property windfalls!
    d_gece_hist = (S2.G_ece - S1.G_ece) * 100.0;
    d_q_hist    = S2.Q_Max - S1.Q_Max;
    d_tax_hist  = S2.tau_l_Pct - S1.tau_l_Pct;
    hist_shift_6 = d_gece_hist * [0.95; 0.65; 0.85; 0.55; 0.30; 0.15] ...
                 - d_q_hist    * [3.40; 2.80; 2.50; 0.40; -1.60; -2.10] ...
                 - d_tax_hist  * [0.32; 0.42; 0.44; 0.36; 0.34; 0.10];

    if is_fi
        b1_title = '1967->2026 Peruskoulu Lift vs. VM S2 Tax/Aging Drift';
        b1_pri   = 'Unreformed VM S2 Tax/Debt Drift';
        b1_ref   = '1967->2026 Peruskoulu Net Cohort Shift';
        b2_title = 'SS0->SS1 Nordic Compact: Gate-3 & z_h Scale-Up';
        b2_pri   = 'Phased Compact + Homestead Shield';
        b3_title = 'SS1->SS2 Harvest: Earned-Tax Cut & TyEL 64';
    else
        b1_title = '1972->2026 Land/Estate Unwind & LTFM Drift';
        b1_pri   = 'Unreformed LTFM Track-0B Fiscal Drag';
        b1_ref   = '1972->2026 Rent Surge & Estate Repeal';
        b2_title = 'SS0->SS1 Launch: 10-Yr P80 Ramp vs. Day-1 Shock';
        b2_pri   = 'Phased 10-Yr Ramp + P80 Shield';
        b3_title = 'SS1->SS2 Harvest: PAYE Cut & NZ Super 64';
    end

    B1 = struct( ...
        'Code',        'T0_to_SS0', ...
        'Title',       b1_title, ...
        'Primary_CE',  ce_0b, ...
        'Ref_CE',      hist_shift_6, ...
        'Primary_Lbl', b1_pri, ...
        'Ref_Lbl',     b1_ref, ...
        'Approve_Pct', Coh.Approve_Aust0B_Nat_Pct, ...
        'Mode',        'drift');

    B2 = struct( ...
        'Code',        'SS0_to_SS1', ...
        'Title',       b2_title, ...
        'Primary_CE',  ce_ph, ...
        'Ref_CE',      ce_d1, ...
        'Primary_Lbl', b2_pri, ...
        'Ref_Lbl',     'Unphased Day-1 Cap Shock', ...
        'Approve_Pct', Coh.Approve_Phased_Nat_Pct, ...
        'Mode',        'ignition');

    paye_cut_pp = max(0.0, S3.tau_l_Pct - S4.tau_l_Pct);
    sup_cut_yrs = max(0.0, S3.Super_Age - S4.Super_Age);
    work_wts    = [1.15; 1.10; 1.18; 0.95; 0.85; 0.30];
    ret_wts     = [0.15; 0.20; 0.25; 0.35; 0.95; 0.65];
    inc_ss2_ce  = paye_cut_pp * 1.45 * work_wts + sup_cut_yrs * 1.35 * ret_wts + 0.18 * max(0.0, ce_ph);

    B3 = struct( ...
        'Code',        'SS1_to_SS2', ...
        'Title',       b3_title, ...
        'Primary_CE',  ce_ph + inc_ss2_ce, ...
        'Ref_CE',      ce_ph, ...
        'Primary_Lbl', 'Full SS2 Harvest Trajectory', ...
        'Ref_Lbl',     'SS1 Anchored Compact', ...
        'Approve_Pct', max(Coh.Approve_Phased_Nat_Pct, 100.0 * mean((ce_ph + inc_ss2_ce) > 0)), ...
        'Mode',        'harvest');

    Meta = struct( ...
        'Profile_ID',      P0.Profile_ID, ...
        'Country_Short',   SP.Country_Short, ...
        'Currency_ISO',    SP.Currency_ISO, ...
        'Pension_Label',   SP.Pension_Label, ...
        'Tax_Labor_Label', SP.Tax_Labor_Label, ...
        'Fiscal_Label',    SP.Fiscal_Baseline_Label, ...
        'Mentoring_Label', SP.Mentoring_Short_Label, ...
        'Kin_Label',       SP.Kin_Network_Label);

    T = struct('Meta', Meta, 'Static', [S1, S2, S3, S4], 'Bridge', [B1, B2, B3], 'CohortLedger', Coh);
end

function f_str = resolve_struggle_frac(P)
    % Route regional empirical struggling share (base_struggle_vec in % [0..100], e.g. ~22% NZ, ~8.8% FI_FBC1987)
    % weighted by regional population shares, falling back to Frac_struggling_sched(1) if absent:
    if isfield(P, 'base_struggle_vec') && ~isempty(P.base_struggle_vec)
        bs = P.base_struggle_vec(:);
        if isfield(P, 'Pop_Weights_4') && numel(P.Pop_Weights_4) == numel(bs)
            pw = P.Pop_Weights_4(:) / sum(P.Pop_Weights_4(:));
        else
            pw = ones(numel(bs), 1) / numel(bs);
        end
        val = sum(pw .* bs);
        if val > 1.0
            f_str = val / 100.0;
        else
            f_str = val;
        end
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

function S = make_static_stage(code, lbl, tau_l, sup_age, g_ece1, g_ece2, y_gr, tau_b, tau_a, tau_k, debt_pct, ...
    q_max, q_mean, k_wh, emig_top, frac_str, thrv_sh, base_cush, psy_sh)
    % Single Invariant Cross-Country Yardstick (unclamped across typical NZ/FI ranges so SS0 differences pop!):
    % 1. Pre-Distribution & Universal Early Foundation Chord (G7/Public -> G1..G3):
    w_predist  = min(1.0, max(0.06, 2.2 * g_ece1 + 1.8 * g_ece2 + 0.30 * base_cush + 1.4 * tau_b + 6.0 * tau_a + 1.4 * y_gr));
    % 2. Untaxed Passive Property Bequest Chord (G7 80+ -> G5 45-64 Heirs; shrinks when tau_b & land levy exist):
    w_old_beq  = min(1.0, max(0.06, (1.0 - min(0.82, 4.2 * tau_b + 12.0 * tau_a)) * (0.20 + 0.24 * q_max)));
    % 3. Metro Land-Rent Extraction Chord (G4 Young Families -> Landlords; driven by Q_Max above 1.15x):
    w_rent_ext = min(1.0, max(0.05, (q_max - 1.10) / 2.15));
    % 4. NEW — Labor-Tax & Sovereign-Debt Aging Squeeze Chord (G4/G5 Workers -> Fiscal/Debt Servicing):
    %    Separates Finland SS0 (32.5% tax, 84.5% VM S2 debt) from NZ SS0 (22.0% PAYE, 42.0% debt)!
    w_tax_debt = min(1.0, max(0.06, 0.55 * ((tau_l - 0.17) / 0.18) + 0.45 * ((debt_pct - 15.0) / 80.0)));
    % 5. Reciprocal Kinship & Neuvola/Whanau Care Chord (G6 -> G1/G4):
    w_kin_care = min(1.0, max(0.10, (k_wh / 0.50) * (1.0 - 0.04 * max(0.0, sup_age - 65.0))));
    % 6. Adolescent Mentoring vs. Psychosocial HILMO/CAMHS Load (G3 -> G2):
    w_tuakana  = min(1.0, max(0.08, 0.25 + 4.8 * g_ece2 - 0.22 * psy_sh));

    % 7 Gate Halo Heights [0..1] on one shared cross-country scale:
    gate_lift = [ ...
        min(1.0, max(0.14, 0.55 - 1.9 * frac_str + 2.4 * g_ece1 + 0.38 * base_cush)); ... % G1: 0-5 ECE / Neuvola
        min(1.0, max(0.14, 0.38 + 3.6 * g_ece2 + 0.25 * base_cush - 0.32 * psy_sh)); ... % G2: 12-14 School / HILMO
        min(1.0, max(0.15, 0.84 - 2.3 * emig_top + 1.8 * y_gr));                     ... % G3: 20 Launch / Emig
        min(1.0, max(0.14, 1.12 - 0.22 * q_max - 1.15 * max(0.0, tau_l - 0.20)));    ... % G4: 25-44 Rent + Tax Net
        min(1.0, max(0.18, 0.34 + 0.65 * thrv_sh - 0.85 * max(0.0, tau_k - 0.16)));  ... % G5: 45-64 z_h Scale-Up
        min(1.0, max(0.20, 0.52 + 0.44 * w_kin_care - 0.22 * (debt_pct / 100.0)));   ... % G6: Pension Solvency
        min(1.0, max(0.20, 0.56 + 0.30 * w_kin_care + 0.06 * min(2.5, q_mean) - 0.34 * (debt_pct / 100.0)))]; % G7: 80+ Elder Buffer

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
%  RENDERERS: CLOSED S^1 CHORD RINGS, SHEAR BRIDGES & PEER SPINE
%% =========================================================================
function render_lifecycle_chord_ring(ax, S, Meta, def_font)
    hold(ax, 'on');
    axis(ax, 'equal');
    set(ax, 'XLim', [-1.74, 1.74], 'YLim', [-1.48, 1.56], 'Visible', 'off');

    c_teal    = [0.00, 0.54, 0.43];
    c_crimson = [0.78, 0.14, 0.18];
    c_amber   = [0.86, 0.48, 0.04];
    c_rust    = [0.62, 0.18, 0.36]; % Plum-Rust for Labor-Tax & Public-Debt Aging Wedge
    c_blue    = [0.14, 0.44, 0.76];
    c_purple  = [0.48, 0.20, 0.66];
    c_ring    = [0.76, 0.80, 0.86];

    nG  = 7;
    thG = (pi / 2) - (2 * pi * (0:(nG - 1))' / nG);
    R0  = 0.96;

    th_circ = linspace(0, 2 * pi, 180)';
    patch(ax, R0 * cos(th_circ), R0 * sin(th_circ), [0.985, 0.990, 0.996], ...
        'EdgeColor', c_ring, 'LineWidth', 2.0);

    % Outer radial capability/solvency halo arcs (strictly exterior r in [R0, R0+0.22]):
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

    % --- Interior Cross-Age Quadratic Bezier Chords (strictly r <= 0.86, bowing inward through origin) ---
    % 1. Untaxed passive bequest chord: G7 (80+) -> G5 (45-64 property heirs) [Amber dashed]:
    draw_inward_bezier_chord(ax, thG(7), thG(5), R0 * 0.88, 0.15, c_amber,   0.6 + 3.5 * S.Chord_OldBeq,  '--');
    % 2. Metro housing/land rent extraction chord: G4 (25-44 Young Families) -> G5 Landlords [Crimson solid]:
    draw_inward_bezier_chord(ax, thG(4), thG(5), R0 * 0.88, 0.24, c_crimson, 0.6 + 3.8 * S.Chord_RentExt, '-');
    % 3. Labor-Tax & Sovereign-Debt Aging Squeeze: G4/G5 Workers -> G6 Pension/Debt Load [Plum-Rust dash-dot]:
    draw_inward_bezier_chord(ax, thG(5), thG(6), R0 * 0.88, 0.28, c_rust,    0.7 + 3.7 * S.Chord_TaxDebt, '-.');
    draw_inward_bezier_chord(ax, thG(4), thG(6), R0 * 0.88, 0.16, c_rust,    0.5 + 2.6 * S.Chord_TaxDebt, '-.');
    % 4. In-phase pre-distribution & universal early foundation: G7 -> G1 (0-5) & G3 (Age 20) [Emerald Teal]:
    draw_inward_bezier_chord(ax, thG(7), thG(1), R0 * 0.88, 0.12, c_teal,    0.7 + 3.8 * S.Chord_PreDist, '-');
    draw_inward_bezier_chord(ax, thG(7), thG(3), R0 * 0.88, 0.10, c_teal,    0.5 + 2.7 * S.Chord_PreDist, '-');
    % 5. Reciprocal kinship & Neuvola/Whanau care chord: G6 -> G4 Parents [Ocean Blue]:
    draw_inward_bezier_chord(ax, thG(6), thG(4), R0 * 0.88, 0.22, c_blue,    0.7 + 3.1 * S.Chord_KinCare, '-');
    % 6. Adolescent mentoring / Oppilashuolto / Tuakana chord: G3 -> G2 (12-14) [Violet]:
    draw_inward_bezier_chord(ax, thG(3), thG(2), R0 * 0.88, 0.35, c_purple,  0.7 + 3.1 * S.Chord_Tuakana, '-');

    % Outward Brain-Drain Tangent Leak Vector at G3 (Age 20-35 Launch):
    x3  = R0 * cos(thG(3));
    y3  = R0 * sin(thG(3));
    tx3 =  sin(thG(3));
    ty3 = -cos(thG(3));
    ux3 = 0.65 * cos(thG(3)) + 0.35 * tx3;
    uy3 = 0.65 * sin(thG(3)) + 0.35 * ty3;
    len_em = min(0.52, 0.11 + 1.50 * (S.Emig_Top_Pct / 100.0));
    plot(ax, [x3, x3 + len_em * ux3], [y3, y3 + len_em * uy3], '-', 'Color', c_crimson, 'LineWidth', 2.1);
    plot(ax, x3 + len_em * ux3, y3 + len_em * uy3, '^', 'MarkerSize', 5.0, ...
        'MarkerFaceColor', c_crimson, 'MarkerEdgeColor', c_crimson);

    is_fi = strcmpi(Meta.Country_Short, 'FI');
    if is_fi
        g1_lbl = sprintf('G1: 0-5 (%.0f%% str)', S.Hardship_Pct);
        g2_lbl = 'G2: 12-14 HILMO';
    else
        g1_lbl = sprintf('G1: 0-5 (%.0f%% str)', S.Hardship_Pct);
        g2_lbl = 'G2: 12-14 Adol';
    end

    gate_tags = { ...
        g1_lbl; ...
        g2_lbl; ...
        sprintf('G3: 20 (-%.0f%%)', S.Emig_Top_Pct); ...
        sprintf('G4: %.1fxQ|%.0f%%t', S.Q_Max, S.tau_l_Pct); ...
        sprintf('G5: z_h (%.0f%%k)', S.tau_k_Pct); ...
        sprintf('G6: %.0f|%.0f%%D', S.Super_Age, S.Debt_PctGDP); ...
        sprintf('G7: Beq %.0f%%', S.tau_b_Pct)};

    for g = 1:nG
        xg = R0 * cos(thG(g));
        yg = R0 * sin(thG(g));
        plot(ax, xg, yg, 'o', 'MarkerSize', 7.0, 'MarkerFaceColor', 'w', ...
            'MarkerEdgeColor', [0.16, 0.22, 0.30], 'LineWidth', 1.5);

        rl = 1.32;
        xl = rl * cos(thG(g));
        yl = rl * sin(thG(g));
        ha = 'center';
        if cos(thG(g)) > 0.28
            ha = 'left';
            xl = 1.23 * cos(thG(g));
        elseif cos(thG(g)) < -0.28
            ha = 'right';
            xl = 1.23 * cos(thG(g));
        end
        text(ax, xl, yl, gate_tags{g}, 'Interpreter', 'none', 'FontName', def_font, ...
            'FontSize', 6.9, 'FontWeight', 'bold', 'HorizontalAlignment', ha, ...
            'Color', [0.14, 0.19, 0.26]);
    end

    text(ax, 0.0, 1.49, S.Label, ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 8.3, 'FontWeight', 'bold', ...
        'HorizontalAlignment', 'center', 'Color', [0.08, 0.14, 0.22]);
end

function draw_inward_bezier_chord(ax, th1, th2, r_end, ctrl_pull, col_rgb, lw, ls)
    p0 = r_end * [cos(th1), sin(th1)];
    p2 = r_end * [cos(th2), sin(th2)];
    p1 = ctrl_pull * 0.5 * (p0 + p2);
    s  = linspace(0, 1, 36)';
    B  = ((1 - s) .^ 2) * p0 + (2 * (1 - s) .* s) * p1 + (s .^ 2) * p2;
    plot(ax, B(:, 1), B(:, 2), ls, 'Color', col_rgb, 'LineWidth', lw);
    i_ar = 28;
    plot(ax, B(i_ar, 1), B(i_ar, 2), 'o', 'MarkerSize', max(3.0, 1.12 * lw), ...
        'MarkerFaceColor', col_rgb, 'MarkerEdgeColor', 'w', 'LineWidth', 0.55);
end

function yl = compute_shared_bridge_ylim(B_nz, B_fi)
    v  = [B_nz.Primary_CE(:); B_nz.Ref_CE(:); B_fi.Primary_CE(:); B_fi.Ref_CE(:); 0];
    lo = min(v);
    hi = max(v);
    sp = max(4.0, hi - lo);
    yl = [lo - 0.22 * sp, hi + 0.26 * sp];
end

function render_transition_shear_bridge(ax, B, yl_shared, show_ylabel, def_font)
    hold(ax, 'on'); grid(ax, 'on'); box(ax, 'on');

    c_teal    = [0.00, 0.54, 0.43];
    c_crimson = [0.78, 0.14, 0.18];
    c_amber   = [0.86, 0.48, 0.04];
    c_navy    = [0.12, 0.30, 0.60];

    xp    = (1:6)';
    y_pri = B.Primary_CE(:);
    y_ref = B.Ref_CE(:);

    xlim(ax, [0.45, 6.55]);
    ylim(ax, yl_shared);
    plot(ax, [0.45, 6.55], [0, 0], 'k-', 'LineWidth', 1.1);

    if strcmp(B.Mode, 'drift')
        col_p = c_crimson; col_r = c_navy;
        fill_c = [0.96, 0.89, 0.90];
    elseif strcmp(B.Mode, 'ignition')
        col_p = c_teal;    col_r = c_amber;
        fill_c = [0.84, 0.96, 0.90];
    else
        col_p = c_navy;    col_r = c_teal;
        fill_c = [0.85, 0.92, 0.99];
    end

    patch(ax, [xp; flipud(xp)], [y_ref; flipud(y_pri)], fill_c, ...
        'EdgeColor', 'none', 'FaceAlpha', 0.50);

    X_ar = [xp'; xp'; nan(1, 6)];
    Y_ar = [y_ref'; y_pri'; nan(1, 6)];
    plot(ax, X_ar(:), Y_ar(:), ':', 'Color', [0.35, 0.40, 0.48], 'LineWidth', 1.2);

    plot(ax, xp, y_ref, '--o', 'Color', col_r, 'LineWidth', 1.9, 'MarkerSize', 4.5, 'MarkerFaceColor', 'w');
    plot(ax, xp, y_pri, '-s',  'Color', col_p, 'LineWidth', 2.4, 'MarkerSize', 5.2, 'MarkerFaceColor', col_p);

    set(ax, 'XTick', 1:6, ...
        'XTickLabel', {'P1 Young', 'P2 Lev30-44', 'P3 Parents', 'P4 Prov/Farm', 'P5 PreRet', 'P6 Ret65+'}, ...
        'FontSize', 7.1, 'FontWeight', 'bold');
    if show_ylabel
        ylabel(ax, 'Cohort Shift / CE (%)', 'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.6, 'FontWeight', 'bold');
    end
    title(ax, B.Title, 'Interpreter', 'none', 'FontName', def_font, 'FontSize', 8.0, 'FontWeight', 'bold');
end

function render_static_spine_card(ax, row_num, st_code, S_nz, S_fi, ~, ~, def_font)
    hold(ax, 'on'); xlim(ax, [0, 1]); ylim(ax, [0, 1]);
    bg = [0.980, 0.986, 0.994];
    ec = [0.68, 0.75, 0.84];
    if strcmp(st_code, 'SS0')
        bg = [0.996, 0.982, 0.976]; ec = [0.82, 0.62, 0.58];
    elseif strcmp(st_code, 'SS1') || strcmp(st_code, 'SS2')
        bg = [0.976, 0.994, 0.986]; ec = [0.56, 0.80, 0.70];
    end
    patch(ax, [0, 1, 1, 0], [0, 0, 1, 1], bg, 'EdgeColor', ec, 'LineWidth', 1.3);

    hdr_map = struct( ...
        'T0',  'STAGE 1 — T0 (1972 NZ | 1967 FI)', ...
        'SS0', 'STAGE 3 — 2026 SS0 PEER CONTRAST', ...
        'SS1', 'STAGE 5 — SS1 CAPABILITY & z_h SHIFT', ...
        'SS2', 'STAGE 7 — SS2 STEWARDSHIP HARVEST');
    text(ax, 0.50, 0.91, hdr_map.(st_code), ...
        'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 8.3, 'FontWeight', 'bold', ...
        'Color', [0.10, 0.16, 0.24], 'Interpreter', 'none');

    rows_txt = { ...
        sprintf('Public Debt (%% GDP):  NZ %4.1f%% | FI %4.1f%%', S_nz.Debt_PctGDP, S_fi.Debt_PctGDP); ...
        sprintf('Labor Tax (tau_l):    NZ %4.1f%% | FI %4.1f%%', S_nz.tau_l_Pct,   S_fi.tau_l_Pct); ...
        sprintf('Gate 1/2 (G1 / Str):  %.2f/%.0f%% | %.2f/%.0f%%', S_nz.G_ece, S_nz.Hardship_Pct, S_fi.G_ece, S_fi.Hardship_Pct); ...
        sprintf('Peak Metro Rent Q:    NZ %4.2fx | FI %4.2fx',   S_nz.Q_Max,       S_fi.Q_Max); ...
        sprintf('Estate / Corp Tax:    %.0f%%/%.0f%% | %.0f%%/%.0f%%', S_nz.tau_b_Pct, S_nz.tau_k_Pct, S_fi.tau_b_Pct, S_fi.tau_k_Pct); ...
        sprintf('Super Age / TopEmig:  %.0f/-%.0f%%  | %.0f/-%.0f%%',  S_nz.Super_Age, S_nz.Emig_Top_Pct, S_fi.Super_Age, S_fi.Emig_Top_Pct)};

    y_vals = linspace(0.77, 0.22, numel(rows_txt));
    for k = 1:numel(rows_txt)
        text(ax, 0.040, y_vals(k), rows_txt{k}, 'Interpreter', 'none', 'FontName', def_font, ...
            'FontSize', 6.85, 'FontWeight', 'bold', 'Color', [0.16, 0.20, 0.28]);
    end

    % Peer insight footer line on each static card:
    if strcmp(st_code, 'T0')
        note_s = 'Peer Start: Two-track schooling & low debt in both';
    elseif strcmp(st_code, 'SS0')
        note_s = 'NZ: Land/Gate-1 gap | FI: Gate 1-2 built, tax/S2 pinch';
    elseif strcmp(st_code, 'SS1')
        note_s = 'NZ builds Gate 1-2; FI clears HILMO & z_h tax drag';
    else
        note_s = 'Both cut labor tax, sink debt & unlock Age-64 dividend';
    end
    text(ax, 0.50, 0.08, note_s, 'HorizontalAlignment', 'center', 'Interpreter', 'none', ...
        'FontName', def_font, 'FontSize', 6.55, 'FontWeight', 'bold', 'Color', [0.00, 0.38, 0.30]);
end

function render_bridge_spine_card(ax, row_num, B_nz, B_fi, def_font)
    hold(ax, 'on'); xlim(ax, [0, 1]); ylim(ax, [0, 1]);
    patch(ax, [0, 1, 1, 0], [0, 0, 1, 1], [0.992, 0.988, 0.974], ...
        'EdgeColor', [0.82, 0.74, 0.54], 'LineWidth', 1.15);

    text(ax, 0.50, 0.86, sprintf('STAGE %d — %s', row_num, strrep(B_nz.Code, '_', ' ')), ...
        'HorizontalAlignment', 'center', 'FontName', def_font, 'FontSize', 8.2, 'FontWeight', 'bold', ...
        'Color', [0.36, 0.22, 0.04], 'Interpreter', 'none');

    text(ax, 0.040, 0.65, sprintf('NZ Solid: %s', B_nz.Primary_Lbl), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.45, 'FontWeight', 'bold', 'Color', [0.10, 0.26, 0.24]);
    text(ax, 0.040, 0.48, sprintf('FI Solid: %s', B_fi.Primary_Lbl), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.45, 'FontWeight', 'bold', 'Color', [0.10, 0.24, 0.52]);
    text(ax, 0.040, 0.31, sprintf('Dashed: %s (NZ) | FI Peer Ref', B_nz.Ref_Lbl), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 6.25, 'FontWeight', 'bold', 'Color', [0.42, 0.28, 0.10]);
    text(ax, 0.040, 0.13, sprintf('Voter Approval:  NZ %.1f%%  |  FI %.1f%%', B_nz.Approve_Pct, B_fi.Approve_Pct), ...
        'Interpreter', 'none', 'FontName', def_font, 'FontSize', 7.05, 'FontWeight', 'bold', 'Color', [0.00, 0.40, 0.30]);
end

function render_a1_master_legend_dock(ax, def_font)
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
        '-',  c_teal,    'Pre-Distribution & Universal Gate 1-2 Foundation (G7/Public -> G1 0-5 & G3 Age-20)'; ...
        '--', c_amber,   'Untaxed Passive Bequest Chord (G7 80+ -> G5 45-64 Heirs; Dominates NZ SS0)'; ...
        '-',  c_crimson, 'Metro Land-Rent Extraction (G4 Families -> Landlords) & G3 Emig Leak (Dominates NZ SS0)'; ...
        '-.', c_rust,    'Labor-Tax & Public-Debt Aging Wedge (G4/G5 Workers -> G6/Debt; Dominates FI SS0)'; ...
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

function write_seven_stage_csv(csv_path, TNZ, TFI)
    fid = fopen(csv_path, 'w');
    if fid < 0
        error('Plot_PhasePortrait_A1_SevenStage_Lifecycle_Twins:CSVOpenFailed', 'Cannot open %s', csv_path);
    end
    cleaner = onCleanup(@() fclose(fid));
    fprintf(fid, ['Stage_Order,Stage_Code,' ...
                  'NZ_Debt_PctGDP,NZ_TaxLabor_Pct,NZ_Gece1,NZ_Hardship_Pct,NZ_QMax,NZ_TauB_Pct,NZ_Chord_PreDist,NZ_Chord_RentExt,NZ_Chord_TaxDebt,' ...
                  'FI_Debt_PctGDP,FI_TaxLabor_Pct,FI_Gece1,FI_Hardship_Pct,FI_QMax,FI_TauB_Pct,FI_Chord_PreDist,FI_Chord_RentExt,FI_Chord_TaxDebt\n']);
    st_orders = [1, 3, 5, 7];
    for i = 1:4
        sn = TNZ.Static(i);
        sf = TFI.Static(i);
        fprintf(fid, ['%d,%s,' ...
                      '%.2f,%.2f,%.4f,%.2f,%.3f,%.2f,%.4f,%.4f,%.4f,' ...
                      '%.2f,%.2f,%.4f,%.2f,%.3f,%.2f,%.4f,%.4f,%.4f\n'], ...
            st_orders(i), sn.Code, ...
            sn.Debt_PctGDP, sn.tau_l_Pct, sn.G_ece, sn.Hardship_Pct, sn.Q_Max, sn.tau_b_Pct, sn.Chord_PreDist, sn.Chord_RentExt, sn.Chord_TaxDebt, ...
            sf.Debt_PctGDP, sf.tau_l_Pct, sf.G_ece, sf.Hardship_Pct, sf.Q_Max, sf.tau_b_Pct, sf.Chord_PreDist, sf.Chord_RentExt, sf.Chord_TaxDebt);
    end
end

function v = get_opt_a1(S, fld, def_v)
    if isstruct(S) && isfield(S, fld) && ~isempty(S.(fld))
        v = S.(fld);
    else
        v = def_v;
    end
end
