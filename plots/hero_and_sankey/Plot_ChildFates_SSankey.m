%% PLOT_CHILDFATES_2PANEL_SSANKEY.M (Wave 8M Layout: Forgiving Line-1 Baseline Containment)
% 5-Stage (18-Node) Pairwise N-Panel Cohort Population Sankey Diagram (A3 Layout, 100% GPU-Vectorized)
% Synchronized with Plot_ChildFiscal_SSankey.m (Table 14) and exports Table 15 CSVs:
%   - Gate 1 (J = 1, Birth / Entry, Age 0):
%       (1) Severe Material Hardship DEP-17 9+ (~9.8% SS0 -> ~2.6% SS1) [Deep Crimson]
%       (2) Residual AHC Squeeze & Paper Support (~14.2% SS0 -> ~5.1% SS1) [Burnt Rust]
%       (3) Secure Parental Asset Buffer (~76.0% SS0 -> ~92.3% SS1) [Teal]
%   - Gate 2 (J = 2..3, First 2000 Days ECE Gate, Ages 0-5):
%       (4) Unmitigated Corner ic=0 (~24.0% -> ~5.7%), (5) Public ECE + Moderate Inv, (6) High Wraparound + Whanau Inv
%   - Gate 3 (J = 5, Adolescent Gate, Ages 12-14):
%       (7) Compounded HH & Psychosocial Stress (~18.9% -> ~4.9%), (8) Standard Schooling, (9) Montessori / Tuakana Mentoring (~17.3% -> ~57.3%)
%   - Gate 4 (J = 6..7, Adult Skill Launch, Age 20):
%       (10) Struggling Tier h1-h2 (~22.0% -> ~4.0%), (11) Core Skill Tier h3-h5 (~54.5% -> ~38.7%), (12) Thriving Tier h6-h7 (~23.5% -> ~57.3%)
%   - Gate 5 (J = 10, Adulthood Fates, Age 30+):
%       (13) Exit 1: State Care, (14) Exit 2: Avoidable Hospitalisation, (15) Exit 3: Lower Lifetime Income,
%       (16) Exit 4: Benefit & Justice Burden, (17) Retained NZ Secure/Thriving Adult, (18) Emigrated Abroad (20-35 Brain Drain)

%% 0. OPTIONAL DEPENDENCY CHECK (MATLAB FILE EXCHANGE 'SSankey')
skip_sankey_png = exist('Skip_Sankey_PNG_Export', 'var') && logical(Skip_Sankey_PNG_Export);
has_ssankey = ~skip_sankey_png && (exist('SSankey', 'file') ~= 0 || exist('SSankey', 'class') ~= 0);
if ~has_ssankey
    IGW_Log('IGW:MissingSSankey', 'Plot_ChildFates_SSankey.m: SSankey not found; exporting Table 15 CSVs headlessly without figure rendering.');
end

%% 1. CONFIGURATION SWITCHES (DATASPEC-DRIVEN & N-PHASE COMPATIBLE)
if exist('Profile_Name', 'var') && ~isempty(Profile_Name)
    DS_sk = Load_Empirical_Profile(Profile_Name);
elseif exist('Params', 'var') && isstruct(Params) && isfield(Params, 'DataSpec')
    DS_sk = Load_Empirical_Profile(Params.DataSpec.Profile_ID);
elseif exist('Calibration_Anchor', 'var') && ~isempty(Calibration_Anchor)
    DS_sk = Load_Empirical_Profile(Calibration_Anchor);
else
    DS_sk = Load_Empirical_Profile('NZ_Dunedin1972');
end

dom_regs_sk = reshape(DS_sk.Regions(~strcmpi(DS_sk.Regions, 'Abroad')), 1, []);
valid_regs_sk = [{'National', 'Urban', 'ProvincialUrban'}, dom_regs_sk];
if ~exist('Target_Regions', 'var') || isempty(Target_Regions)
    Target_Regions = [{'National'}, fliplr(dom_regs_sk), {'Urban'}];
else
    if ischar(Target_Regions) || isstring(Target_Regions), Target_Regions = cellstr(Target_Regions); end
    Target_Regions = reshape(Target_Regions(~strcmpi(Target_Regions, 'Abroad')), 1, []);
    if isempty(Target_Regions) || ~all(ismember(lower(Target_Regions), lower(valid_regs_sk)))
        Target_Regions = [{'National'}, fliplr(dom_regs_sk), {'Urban'}];
    end
end
% Specify any 1, 2, 3, or N phases: e.g. {'SS0'}, {'SS0','SS1'}, or {'SS0','SS1','SS2'}
if ~exist('Active_Phases', 'var') || isempty(Active_Phases)
    Active_Phases = {'T0', 'SS0', 'SS1', 'SS2'};
else
    if ischar(Active_Phases) || isstring(Active_Phases), Active_Phases = cellstr(Active_Phases); end
end

Calibration_Anchor = DS_sk.Legacy_Alias;
SP_sk              = Resolve_Sankey_Priors(DS_sk);
if ~exist('Merge_Orientation', 'var') || isempty(Merge_Orientation)
    Merge_Orientation = 'Vertical'; % 'Vertical' (Stacked Top/Bottom for A3) or 'Horizontal'
end
NZD_Base_Scale = DS_sk.Monetary.Currency_Base_Scale; % Always match active profile currency scale
if ~exist('Interactive_Hover_Mode', 'var') || isempty(Interactive_Hover_Mode)
    Interactive_Hover_Mode = true; % TRUE = keep live vector SSankey figure open for mouse-hover narratives
end

% Always re-scope OutputDir if empty or pointing to a different profile folder
if ~exist('OutputDir', 'var') || isempty(OutputDir) || ~isfolder(OutputDir) || isempty(strfind(OutputDir, DS_sk.Profile_ID))
    OutputDir = Resolve_IGW_OutputDir('', DS_sk.Profile_ID);
end

%% 2. ASSEMBLE N-PHASE REGISTRY (SUPPORTS 1, 2, 3, ... N PHASES)
if exist('WorkspaceSnap', 'var') && isstruct(WorkspaceSnap) && ~isempty(fieldnames(WorkspaceSnap))
    Phases = Build_Phase_Registry(Active_Phases, WorkspaceSnap);
elseif exist(fullfile(OutputDir, 'IGW_Spatial_Complete_Results.mat'), 'file') == 2
    Snap_Disk = load(fullfile(OutputDir, 'IGW_Spatial_Complete_Results.mat'));
    n_d       = Snap_Disk.n_d;
    if isfield(Snap_Disk, 'n_a_5D'), n_a = Snap_Disk.n_a_5D; else, n_a = Snap_Disk.n_a; end
    n_z       = Snap_Disk.n_z;
    d_grid    = Snap_Disk.d_grid;
    if isfield(Snap_Disk, 'a_grid_5D'), a_grid = Snap_Disk.a_grid_5D; else, a_grid = Snap_Disk.a_grid; end
    z_grid    = Snap_Disk.z_grid;
    Phases    = Build_Phase_Registry(Active_Phases, Snap_Disk);
else
    Phases = Build_Phase_Registry(Active_Phases);
end
N_phases = numel(Phases);

%% 3. RENDER 1..N PANELS ON A3 CANVASES, STITCH, AND EXPORT N-PHASE TABLE 15 CSVs
FatesLedger = struct();

Fate_Gates = { ...
    'Gate1_J1_Birth_Age0';           'Gate1_J1_Birth_Age0';           'Gate1_J1_Birth_Age0'; ...
    'Gate2_J2_3_First2000Days_0to5'; 'Gate2_J2_3_First2000Days_0to5'; 'Gate2_J2_3_First2000Days_0to5'; ...
    'Gate3_J5_Adolescent_12to14';    'Gate3_J5_Adolescent_12to14';    'Gate3_J5_Adolescent_12to14'; ...
    'Gate4_J6_7_AdultLaunch_Age20';  'Gate4_J6_7_AdultLaunch_Age20';  'Gate4_J6_7_AdultLaunch_Age20'; ...
    'Gate5_J10_AdultFates_Age30';    'Gate5_J10_AdultFates_Age30';    'Gate5_J10_AdultFates_Age30'; ...
    'Gate5_J10_AdultFates_Age30';    'Gate5_J10_AdultFates_Age30';    'Gate5_J10_AdultFates_Age30'};

if strcmpi(SP_sk.Country_Short, 'FI')
    Fate_Node_Names = { ...
        '1_Severe_Material_Hardship_AROPE';    '2_Residual_AHC_Kotihoidontuki_Squeeze'; '3_Secure_Parental_Asset_Buffer'; ...
        '4_HomeCare_Corner_ic0';               '5_Public_Varhaiskasvatus_Mod_Inv';      '6_High_Wraparound_Neuvola_Inv'; ...
        '7_Compounded_HH_Psychosocial_Stress'; '8_Standard_Peruskoulu_Schooling';       '9_Oppilashuolto_KiVa_Mentoring'; ...
        '10_Struggling_Tier_h1_h2';            '11_Core_Skill_Tier_h3_h5';              '12_Thriving_Tier_h6_h7'; ...
        '13_Exit1_OutOfHome_Care';             '14_Exit2_Avoidable_Hosp_Psych';         '15_Exit3_Lower_Lifetime_Income'; ...
        '16_Exit4_Toimeentulotuki_Rehab';      '17_Retained_FI_Secure_Thriving';        '18_Emigrated_Abroad_BrainDrain'};
else
    Fate_Node_Names = { ...
        '1_Severe_Material_Hardship_DEP17';    '2_Residual_AHC_Squeeze_Paper_Support'; '3_Secure_Parental_Asset_Buffer'; ...
        '4_Unmitigated_Corner_ic0';            '5_Public_ECE_Moderate_Inv';            '6_High_Wraparound_Whanau_Inv'; ...
        '7_Compounded_HH_Psychosocial_Stress'; '8_Standard_Public_Schooling';          '9_Montessori_Tuakana_Mentoring'; ...
        '10_Struggling_Tier_h1_h2';            '11_Core_Skill_Tier_h3_h5';             '12_Thriving_Tier_h6_h7'; ...
        '13_Exit1_State_Care';                 '14_Exit2_Avoidable_Hospitalisation';   '15_Exit3_Lower_Lifetime_Income'; ...
        '16_Exit4_Benefit_Justice_Burden';     '17_Retained_NZ_Secure_Thriving';       '18_Emigrated_Abroad_BrainDrain'};
end

for r_loop = 1:length(Target_Regions)
    Target_Region = Target_Regions{r_loop};
    sk_codes_u = upper({Phases.Code});
    if N_phases == 3 && any(strcmp(sk_codes_u, 'T0')) && any(strcmp(sk_codes_u, 'T2009')) && any(strcmp(sk_codes_u, 'SS0'))
        sk_panel_tag = '3Epoch';
    else
        sk_panel_tag = sprintf('%dPanel', N_phases);
    end
    Out_PNG_Name  = sprintf('Fig_ChildFates_5Stage_%s_%s_%s.png', ...
        sk_panel_tag, Target_Region, Calibration_Anchor);

    %% 3.1 RENDER EACH PHASE p = 1..N_phases
    Panel_Imgs    = cell(1, N_phases);
    Phase_Ledgers = cell(1, N_phases);
    Pop_Mat       = zeros(18, N_phases);

    plotter_self_fates = mfilename('fullpath');
    for p = 1:N_phases
        p_code   = Phases(p).Code;
        canon_lb = Sankey_Panel_Cache('canonical_label', p_code, Phases(p).Label);
        want_htm = has_ssankey && Interactive_Hover_Mode && strcmpi(Target_Region, 'National');
        ckey_p   = Sankey_Panel_Cache('key', 'fates', DS_sk, SP_sk, Target_Region, Phases(p), NZD_Base_Scale, plotter_self_fates);
        [is_hit, c_entry] = Sankey_Panel_Cache('get', ckey_p, has_ssankey, want_htm);

        if is_hit
            F_p           = c_entry.Ledger;
            Panel_Imgs{p} = c_entry.Panel_Img;
        else
            axP = []; figP = [];
            if has_ssankey
                panel_strip_preset = 'sankey_strip';
                if N_phases == 2, panel_strip_preset = 'sankey_half_a3p'; end
                vis_sk_p = 'on';
                if strcmpi(get(0, 'DefaultFigureVisible'), 'off'), vis_sk_p = 'off'; end
                figP = IGW_UI_Style('figure_iso', panel_strip_preset, ...
                    'Name', sprintf('LIVE HOVER — %s (%s)', canon_lb, Target_Region), ...
                    'Visible', vis_sk_p);
                axP  = axes('Parent', figP, 'Position', [0.020, 0.045, 0.960, 0.850]);
            end

            [F_p, SK_p, links_p] = Build_And_Render_Fates_Panel(axP, Target_Region, ...
                Phases(p).Dist, Phases(p).Pol, Phases(p).Params, Phases(p).Diag, ...
                n_d, n_a, n_z, d_grid, a_grid, z_grid, ...
                canon_lb, Calibration_Anchor, NZD_Base_Scale, Phases(p).Intensity, SP_sk);

            img_p = [];
            did_htm = false;
            if has_ssankey
                if ~isappdata(figP, 'IGW_Fonts_PreScaled'), IGW_UI_Style('scale_fonts', figP, 1.38, 19.5); end
                drawnow;
                img_p = AutoCrop_White_Border(print(figP, '-RGBImage', '-r220'));
                if want_htm
                    fatesNarrativeMap = getFatesRibbonNarratives(p_code, DS_sk.Profile_ID);
                    attachSankeyHoverNarratives(axP, SK_p, links_p, fatesNarrativeMap, '%.1f%% of cohort');
                    html_fname = fullfile(OutputDir, sprintf('Interactive_ChildFates_%s_%s.html', p_code, Target_Region));
                    exportSankeyToHTML(axP, SK_p, links_p, fatesNarrativeMap, '%.1f%% of cohort', html_fname);
                    did_htm = true;
                    if strcmpi(get(0, 'DefaultFigureVisible'), 'off'), close(figP); end
                else
                    close(figP);
                end
            end
            Panel_Imgs{p} = img_p;
            Sankey_Panel_Cache('put', ckey_p, struct('Ledger', F_p, 'Panel_Img', img_p, 'HtmlExported', did_htm));
        end

        Phase_Ledgers{p}                        = F_p;
        FatesLedger.(Target_Region).(p_code)    = F_p;
        FatesLedger.(p_code)                    = F_p;
        Pop_Mat(:, p) = reshape(F_p.Pop_18Nodes_Pct, 18, 1);
    end

    %% 3.2 STITCH 1..N PANELS CLEANLY & FRAME TO PHYSICAL ISO SHEET (WHEN SSANKEY PRESENT)
    if N_phases == 1
        sankey_iso_preset = 'A3_landscape'; sankey_iso_dpi = 300;
    elseif N_phases == 2
        sankey_iso_preset = 'A3_portrait';  sankey_iso_dpi = 300;
    else
        sankey_iso_preset = 'A1_portrait';  sankey_iso_dpi = 220;
    end
    if has_ssankey
        [img_Merged, ~] = Stitch_NPanels_Canvas(Panel_Imgs, Merge_Orientation);
        out_sankey_png  = fullfile(OutputDir, Out_PNG_Name);
        if N_phases == 2
            pad_px = 36;
            [h_m, w_m, c_m] = size(img_Merged);
            h_out = h_m + 2 * pad_px + mod(h_m, 2);
            w_out = w_m + 2 * pad_px + mod(w_m, 2);
            img_Pad = repmat(uint8(255), [h_out, w_out, c_m]);
            img_Pad((pad_px + 1):(pad_px + h_m), (pad_px + 1):(pad_px + w_m), :) = uint8(img_Merged);
            img_Merged = img_Pad;
            imwrite(img_Merged, out_sankey_png);
        else
            imwrite(img_Merged, out_sankey_png);
            IGW_UI_Style('frame_png_iso', out_sankey_png, sankey_iso_preset, sankey_iso_dpi);
            img_Merged = imread(out_sankey_png);
        end
        fprintf('\nSaved %d-panel 5-stage Child Fates Sankey (%s @ %d DPI) to: %s\n', ...
            N_phases, sankey_iso_preset, sankey_iso_dpi, out_sankey_png);
    end

    %% 3.3 BUILD CUSTOM 18-NODE TABLE 15 CSV FOR 1, 2, 3, ... N PHASES
    T_FatesCSV = table(Fate_Gates, Fate_Node_Names, 'VariableNames', {'Gate', 'Node_Name'});
    for p = 1:N_phases
        T_FatesCSV.([Phases(p).Code, '_Pop_Pct']) = round(Pop_Mat(:, p), 2);
    end
    if N_phases == 2
        T_FatesCSV.Reform_Delta_PctPt = round(Pop_Mat(:, 2) - Pop_Mat(:, 1), 2);
    elseif N_phases >= 3
        for p = 2:N_phases
            col_d = sprintf('Delta_%s_vs_%s_PctPt', Phases(p).Code, Phases(p-1).Code);
            T_FatesCSV.(col_d) = round(Pop_Mat(:, p) - Pop_Mat(:, p-1), 2);
        end
        col_cum = sprintf('Cumul_%s_vs_%s_PctPt', Phases(N_phases).Code, Phases(1).Code);
        T_FatesCSV.(col_cum) = round(Pop_Mat(:, N_phases) - Pop_Mat(:, 1), 2);
    end

    has_t0_ph    = any(strcmpi({Phases.Code}, 'T0'));
    has_t2009_ph = any(strcmpi({Phases.Code}, 'T2009'));
    ss_idx       = find(~ismember(upper({Phases.Code}), {'T0', 'T2009'}));
    if has_t2009_ph && has_t0_ph && N_phases == 3 && numel(ss_idx) == 1
        fates_csv_fname = fullfile(OutputDir, sprintf('Table15_3Epoch_ChildFates_5Stage_Decomp_%s.csv', Target_Region));
    elseif has_t2009_ph
        fates_csv_fname = fullfile(OutputDir, sprintf('Table15_%dPhase_ChildFates_5Stage_Decomp_%s.csv', N_phases, Target_Region));
    elseif has_t0_ph
        fates_csv_fname = fullfile(OutputDir, sprintf('Table15_4Phase_ChildFates_5Stage_Decomp_%s.csv', Target_Region));
    else
        fates_csv_fname = fullfile(OutputDir, sprintf('Table15_ChildFates_5Stage_Decomp_%s.csv', Target_Region));
    end
    writetable(T_FatesCSV, fates_csv_fname);
    if ispc
        raw_lf = strrep(fileread(fates_csv_fname), sprintf('\r\n'), sprintf('\n'));
        fid_lf = fopen(fates_csv_fname, 'wb'); fwrite(fid_lf, raw_lf, 'char'); fclose(fid_lf);
    end
    if (has_t0_ph || has_t2009_ph) && numel(ss_idx) >= 3
        T_Fates3 = table(Fate_Gates, Fate_Node_Names, 'VariableNames', {'Gate', 'Node_Name'});
        for k3 = 1:numel(ss_idx)
            p3 = ss_idx(k3);
            T_Fates3.([Phases(p3).Code, '_Pop_Pct']) = round(Pop_Mat(:, p3), 2);
        end
        for k3 = 2:numel(ss_idx)
            p3 = ss_idx(k3); p3_prev = ss_idx(k3 - 1);
            T_Fates3.(sprintf('Delta_%s_vs_%s_PctPt', Phases(p3).Code, Phases(p3_prev).Code)) = round(Pop_Mat(:, p3) - Pop_Mat(:, p3_prev), 2);
        end
        T_Fates3.(sprintf('Cumul_%s_vs_%s_PctPt', Phases(ss_idx(end)).Code, Phases(ss_idx(1)).Code)) = round(Pop_Mat(:, ss_idx(end)) - Pop_Mat(:, ss_idx(1)), 2);
        fates3_fname = fullfile(OutputDir, sprintf('Table15_ChildFates_5Stage_Decomp_%s.csv', Target_Region));
        writetable(T_Fates3, fates3_fname);
        if ispc
            raw_lf3 = strrep(fileread(fates3_fname), sprintf('\r\n'), sprintf('\n'));
            fid_lf3 = fopen(fates3_fname, 'wb'); fwrite(fid_lf3, raw_lf3, 'char'); fclose(fid_lf3);
        end
    end
    FatesLedger.(Target_Region).Table15_Decomp = T_FatesCSV;
    fprintf('  -> Exported %d-Phase (18-Node) Child Fates CSV to: %s\n', N_phases, fates_csv_fname);

    if has_ssankey && ~strcmpi(get(0, 'DefaultFigureVisible'), 'off')
        fig_Merged = IGW_UI_Style('figure_iso', sankey_iso_preset, ...
            'Name', sprintf('%d-Panel 5-Stage Child Fates Sankey: %s', N_phases, Target_Region), ...
            'Visible', 'on');
        ax_M = axes('Parent', fig_Merged, 'Position', [0, 0, 1, 1]);
        imshow(img_Merged, 'Parent', ax_M, 'Border', 'tight');
        axis(ax_M, 'off');
    end
end

%% ========================================================================
%  LOCAL HELPER: GPU-VECTORIZED 5-STAGE (18-NODE) CHILD FATES SANKEY
%  ========================================================================

%% ========================================================================
%  LOCAL HELPER: GPU-VECTORIZED 5-STAGE (18-NODE) CHILD FATES SANKEY
%  ========================================================================
