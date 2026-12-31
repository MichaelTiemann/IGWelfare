%% PLOT_CHILDFISCAL_SSANKEY.M
% 6-Gate (29-Node) Pairwise N-Panel Lifecycle Fiscal Sankey Diagram (Wave 8N Stay-Centered b1_mid Unless Collision)
% Units: Cohort-Weighted Annual Profile-Currency Thousands (k<Currency_ISO>/yr per child born in cohort)
%        + Explicit Population Share (% pop) on Gates 1-4 & Explicit 4-Lane Waring / Landlord Split:
%   - Gate 1 (J = 1, Birth, Age 0 — 4 Nodes: 1..4):
%       (1) Acute Hardship Tier 3 Support (DEP-17 9+), (2) Residual AHC Paper & Whanau Buffer,
%       (3) Universal Birth Benefit (PPL + BestStart), (4) Private Birth Out-of-Pocket
%   - Gate 2 (J = 2..3, First 2000 Days ECE Gate, Ages 0-5 — 4 Nodes: 5..8):
%       (5) ECE Corner + Benefit Need, (6) Public ECE Wraparound, (7) High-Intensity Public ECE,
%       (8) Private Parental ECE (Cash + Unpaid Whanau Time)
%   - Gate 3 (J = 5, Adolescent Gate, Ages 12-14 — 5 Nodes: 9..13):
%       (9) HH Unemp & Truancy Remediation, (10) Psychosocial Trauma CAMHS & ACC ISSC (38% Clinical Floor),
%       (11) Public Secondary Schooling (d_2), (12) Montessori / Tuakana Mentoring,
%       (13) Private Adolescent Commitment (Cash + Time)
%   - Gate 4 (J = 6..7, Adult Skill Launch, Age 20 — 3 Nodes: 14..16):
%       (14) Struggling Tier h1-h2, (15) Core Skill Tier h3-h5, (16) Thriving Tier h6-h7
%   - Gate 5 (J = 10, Age 30 — 6 Nodes: 17..22) & Gate 6 (J = 11..16, Career to Ret. — 6 Nodes: 23..28):
%       Exits 1,2,4 + Base Infra/Super Outlays at Bottom (BAD), GST/Cap/Estate + PAYE Tax in Middle (GOOD),
%       Exit 3 Foregone Tax + Emigrated Abroad Lost Tax at Top (BEYOND), with Net-Zero Breakeven & 50/50 Split.

%% 0. OPTIONAL DEPENDENCY CHECK (MATLAB FILE EXCHANGE 'SSankey')
skip_sankey_png = exist('Skip_Sankey_PNG_Export', 'var') && logical(Skip_Sankey_PNG_Export);
has_ssankey = ~skip_sankey_png && (exist('SSankey', 'file') ~= 0 || exist('SSankey', 'class') ~= 0);
if ~has_ssankey
    IGW_Log('IGW:MissingSSankey', 'Plot_ChildFiscal_SSankey.m: SSankey not found; exporting Table 14 CSVs headlessly without figure rendering.');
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
if ~exist('Fiscal_Gov_Scope', 'var') || isempty(Fiscal_Gov_Scope)
    Fiscal_Gov_Scope = 'Consolidated'; % 'Consolidated' (Crown + Local Council, default) or 'CrownOnly'
end
LR_Sankey = Compute_Local_Rates_And_Infra_Dividend_Ledger(DS_sk.Profile_ID, struct('Write_CSV', false));
NZD_Base_Scale = DS_sk.Monetary.Currency_Base_Scale; % Always match active profile currency scale
kcurr_yr_lbl = sprintf('k%s/yr', DS_sk.Monetary.Currency_ISO);
if ~exist('Interactive_Hover_Mode', 'var') || isempty(Interactive_Hover_Mode)
    Interactive_Hover_Mode = true; % TRUE = keep live vector SSankey figure open for mouse-hover narratives
end

% Always re-scope OutputDir if empty or pointing to a different profile folder
if ~exist('OutputDir', 'var') || isempty(OutputDir) || ~isfolder(OutputDir) || isempty(strfind(OutputDir, DS_sk.Profile_ID))
    OutputDir = Resolve_IGW_OutputDir('', DS_sk.Profile_ID);
end

%% 2. ASSEMBLE N-PHASE REGISTRY (SUPPORTS 1, 2, 3, ... N PHASES)
canon_prof_dir_sk = Resolve_IGW_OutputDir('', DS_sk.Profile_ID);
mat_disk_path_sk  = fullfile(OutputDir, 'IGW_Spatial_Complete_Results.mat');
if exist(mat_disk_path_sk, 'file') ~= 2
    mat_disk_path_sk = fullfile(canon_prof_dir_sk, 'IGW_Spatial_Complete_Results.mat');
end
if exist('WorkspaceSnap', 'var') && isstruct(WorkspaceSnap) && ~isempty(fieldnames(WorkspaceSnap))
    Phases = Build_Phase_Registry(Active_Phases, WorkspaceSnap);
elseif exist(mat_disk_path_sk, 'file') == 2
    Snap_Disk = load(mat_disk_path_sk);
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

%% 3. RENDER 1..N FISCAL PANELS, STITCH, AND EXPORT 28-NODE TABLE 14 & 2050 PROTOCOL LEDGERS
FiscalLedger = struct();
FiscalLedger.Fiscal_Gov_Scope  = char(Fiscal_Gov_Scope);
FiscalLedger.LocalRates_Ledger = LR_Sankey;

for r_loop = 1:length(Target_Regions)
    Target_Region = Target_Regions{r_loop};
    sk_codes_u = upper({Phases.Code});
    if N_phases == 3 && any(strcmp(sk_codes_u, 'T0')) && any(strcmp(sk_codes_u, 'T2009')) && any(strcmp(sk_codes_u, 'SS0'))
        sk_panel_tag = '3Epoch';
    else
        sk_panel_tag = sprintf('%dPanel', N_phases);
    end
    Out_PNG_Name  = sprintf('Fig_ChildFiscal_6Gate_%s_%s_%s.png', ...
        sk_panel_tag, Target_Region, Calibration_Anchor);

    Panel_Imgs    = cell(1, N_phases);
    Phase_Ledgers = cell(1, N_phases);

    plotter_self_fisc = mfilename('fullpath');
    for p = 1:N_phases
        p_code   = Phases(p).Code;
        canon_lb = Sankey_Panel_Cache('canonical_label', p_code, Phases(p).Label);
        want_htm = has_ssankey && Interactive_Hover_Mode && strcmpi(Target_Region, 'National');
        Ph_p                  = Phases(p);
        Ph_p.Params.Fiscal_Gov_Scope = char(Fiscal_Gov_Scope);
        Ph_p.Diag.LocalRates_Summary = struct( ...
            'Local_Tax_Label',              LR_Sankey.Local_Tax_Label, ...
            'Local_Mandate_Label',          LR_Sankey.Local_Mandate_Label, ...
            'Local_HumanCap_Mandate_Share', LR_Sankey.Local_HumanCap_Mandate_Share, ...
            'Local_Sector4B_Mandate_Share', LR_Sankey.Local_Sector4B_Mandate_Share, ...
            'Local_OwnRev_2026_BCurr',      LR_Sankey.SS0.Local_Rates_Bill_BCurr_t(LR_Sankey.Idx_2026), ...
            'Local_OwnRev_Yr30_SS0_BCurr',  LR_Sankey.SS0.Local_Rates_Bill_BCurr_t(LR_Sankey.Idx_Yr30_PostLaunch), ...
            'Local_OwnRev_Yr30_Ref_BCurr',  LR_Sankey.Reform.Local_Rates_Bill_BCurr_t(LR_Sankey.Idx_Yr30_PostLaunch), ...
            'Yr30_Dividend_Nat_CurrPerHH',  LR_Sankey.Yr30_Dividend_Per_HH_Nat_Curr, ...
            'Yr30_Dividend_Rural_CurrPerHH',LR_Sankey.Yr30_Dividend_Per_HH_Rural_Curr, ...
            'Yr30_Dividend_Urban_CurrPerHH',LR_Sankey.Yr30_Dividend_Per_HH_Urban_Curr, ...
            'PV2_60Yr_Dividend_Nat_Curr',   LR_Sankey.PV2_Dividend_Per_HH_Nat_Curr, ...
            'Adult_Stock_Millions',         SP_sk.Adult_Stock_Millions);
        ckey_p   = Sankey_Panel_Cache('key', ['fiscal_', lower(char(Fiscal_Gov_Scope))], DS_sk, SP_sk, Target_Region, Ph_p, NZD_Base_Scale, plotter_self_fisc);
        [is_hit, c_entry] = Sankey_Panel_Cache('get', ckey_p, has_ssankey, want_htm);

        if is_hit
            L_p           = c_entry.Ledger;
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

            [L_p, SK_p, links_p] = Build_And_Render_Fiscal_Panel(axP, Target_Region, ...
                Ph_p.Dist, Ph_p.Pol, Ph_p.Params, Ph_p.Diag, ...
                n_d, n_a, n_z, d_grid, a_grid, z_grid, ...
                canon_lb, Calibration_Anchor, NZD_Base_Scale, Ph_p.Intensity, SP_sk);

            img_p = [];
            did_htm = false;
            if has_ssankey
                if ~isappdata(figP, 'IGW_Fonts_PreScaled'), IGW_UI_Style('scale_fonts', figP, 1.38, 19.5); end
                drawnow;
                img_p = AutoCrop_White_Border(print(figP, '-RGBImage', '-r220'));
                if want_htm
                    fiscalNarrativeMap = getFiscalRibbonNarratives(p_code, DS_sk.Profile_ID);
                    hover_fmt = sprintf('%%.2f %s per cohort birth', kcurr_yr_lbl);
                    attachSankeyHoverNarratives(axP, SK_p, links_p, fiscalNarrativeMap, hover_fmt);
                    html_fname = fullfile(OutputDir, sprintf('Interactive_ChildFiscal_%s_%s.html', p_code, Target_Region));
                    exportSankeyToHTML(axP, SK_p, links_p, fiscalNarrativeMap, hover_fmt, html_fname);
                    did_htm = true;
                    if strcmpi(get(0, 'DefaultFigureVisible'), 'off'), close(figP); end
                else
                    close(figP);
                end
            end
            Panel_Imgs{p} = img_p;
            Sankey_Panel_Cache('put', ckey_p, struct('Ledger', L_p, 'Panel_Img', img_p, 'HtmlExported', did_htm));
        end

        Phase_Ledgers{p}                        = L_p;
        FiscalLedger.(Target_Region).(p_code)   = L_p;
        FiscalLedger.(p_code)                   = L_p;
    end

    %% 3.1 STITCH 1..N PANELS CLEANLY & FRAME TO PHYSICAL ISO SHEET (WHEN SSANKEY PRESENT)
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
        fprintf('\nSaved %d-panel 6-gate Fiscal Sankey (%s @ %d DPI) to: %s\n', ...
            N_phases, sankey_iso_preset, sankey_iso_dpi, out_sankey_png);
    end

    %% 3.2 MULTIPHASE 2050 DEBT-SINKING FUND & PUBLIC REINVESTMENT PROTOCOL SUMMARY
    ss_mask = ~ismember(upper({Phases.Code}), {'T0', 'T2009'});
    if sum(ss_mask) >= 2
        ph_codes_all = {Phases.Code};
        FiscalLedger.(Target_Region).Protocol_2050_Summary = ...
            Build_Multiphase_2050_Protocol_Table(Phase_Ledgers(ss_mask), ph_codes_all(ss_mask), Target_Region, DS_sk);
        FiscalLedger.Protocol_2050_Summary = FiscalLedger.(Target_Region).Protocol_2050_Summary;
    end

    %% 3.3 EXPORT CUSTOM 6-GATE (29-NODE) FISCAL LEDGER CSV (Table14_FiscalLedger_6Gate_Decomp_<Region>.csv)
    T_FiscalCSV = Build_Custom_Table14_Fiscal_CSV(Phase_Ledgers, {Phases.Code}, DS_sk);
    FiscalLedger.(Target_Region).Table14_Decomp = T_FiscalCSV;

    has_t0_fisc    = any(strcmpi({Phases.Code}, 'T0'));
    has_t2009_fisc = any(strcmpi({Phases.Code}, 'T2009'));
    ss_fidx        = find(ss_mask);
    if has_t2009_fisc && has_t0_fisc && N_phases == 3 && numel(ss_fidx) == 1
        fiscal_csv_fname = fullfile(OutputDir, sprintf('Table14_3Epoch_FiscalLedger_6Gate_Decomp_%s.csv', Target_Region));
    elseif has_t2009_fisc
        fiscal_csv_fname = fullfile(OutputDir, sprintf('Table14_%dPhase_FiscalLedger_6Gate_Decomp_%s.csv', N_phases, Target_Region));
    elseif has_t0_fisc
        fiscal_csv_fname = fullfile(OutputDir, sprintf('Table14_4Phase_FiscalLedger_6Gate_Decomp_%s.csv', Target_Region));
    else
        fiscal_csv_fname = fullfile(OutputDir, sprintf('Table14_FiscalLedger_6Gate_Decomp_%s.csv', Target_Region));
    end
    writetable(T_FiscalCSV, fiscal_csv_fname);
    if ispc
        raw_lf = strrep(fileread(fiscal_csv_fname), sprintf('\r\n'), sprintf('\n'));
        fid_lf = fopen(fiscal_csv_fname, 'wb'); fwrite(fid_lf, raw_lf, 'char'); fclose(fid_lf);
    end
    if (has_t0_fisc || has_t2009_fisc) && numel(ss_fidx) >= 3
        ph_codes_all_f = {Phases.Code};
        T_Fiscal3 = Build_Custom_Table14_Fiscal_CSV(Phase_Ledgers(ss_fidx), ph_codes_all_f(ss_fidx), DS_sk);
        fiscal3_fname = fullfile(OutputDir, sprintf('Table14_FiscalLedger_6Gate_Decomp_%s.csv', Target_Region));
        writetable(T_Fiscal3, fiscal3_fname);
        if ispc
            raw_lf3 = strrep(fileread(fiscal3_fname), sprintf('\r\n'), sprintf('\n'));
            fid_lf3 = fopen(fiscal3_fname, 'wb'); fwrite(fid_lf3, raw_lf3, 'char'); fclose(fid_lf3);
        end
    end
    fprintf('  -> Exported %d-Phase 6-Gate (29-Node) Fiscal CSV to: %s\n', N_phases, fiscal_csv_fname);

    if has_ssankey && ~strcmpi(get(0, 'DefaultFigureVisible'), 'off')
        fig_Merged = IGW_UI_Style('figure_iso', sankey_iso_preset, ...
            'Name', sprintf('%d-Panel 6-Gate Child Fiscal Sankey: %s', N_phases, Target_Region), ...
            'Visible', 'on');
        ax_M = axes('Parent', fig_Merged, 'Position', [0, 0, 1, 1]);
        imshow(img_Merged, 'Parent', ax_M, 'Border', 'tight');
        axis(ax_M, 'off');
    end
end

%% ========================================================================
%  LOCAL HELPER: GPU-VECTORIZED 6-GATE FISCAL & PRIVATE LEDGER + SANKEY
%  ========================================================================

%% ========================================================================
%  LOCAL HELPER: GPU-VECTORIZED 6-GATE FISCAL & PRIVATE LEDGER + SANKEY
%  ========================================================================
