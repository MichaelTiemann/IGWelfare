%% REGEN_DOC1A_PRINT_FIGURES
% Regenerates all updated Document 1A figures (Fig1, Fig2, Fig3, FigE8,
% FigFert, Fig_11Layer, and 2-panel National Fates/Fiscal Sankeys) in place
% from output/NZ_Dunedin1972/IGW_Spatial_Complete_Results.mat without cd-ing
% out of the IGWelfare root or re-solving 5D VFI.

setup_igw_paths;
set(0, 'DefaultFigureVisible', 'off');

mat_path = fullfile(Resolve_IGW_OutputDir('', 'NZ_Dunedin1972'), 'IGW_Spatial_Complete_Results.mat');
fprintf('[Regen] Loading saved snapshot: %s\n', mat_path);
load(mat_path);

Profile_ID             = 'NZ_Dunedin1972';
[Params, Regions]      = Ensure_Workbench_Initialized(struct('Profile_ID', Profile_ID));
OutputDir              = Resolve_IGW_OutputDir('', Profile_ID);
Export_Tables_Figures  = true;
Interactive_Hover_Mode = false;

%% 1. Fig1 (A4_portrait), Fig2 (Standalone Ranked Pop Shares), & Fig3
fprintf('[Regen 1/5] Rendering Fig1, Fig2, and Fig3...\n');
Solve_IGW_Transition_Path;

%% 2. FigE8 (2-Panel A4_portrait Earnings & Welfare; 0% Baseline Implicit)
fprintf('[Regen 2/5] Rendering FigE8 (2-Panel A4_portrait)...\n');
if exist('LSOut', 'var') && isstruct(LSOut) && isfield(LSOut, 'Ebar_LR')
    ls_struct = LSOut;
elseif exist('Ebar_LR', 'var') && exist('CE_LR', 'var')
    ls_struct = struct('Ebar_LR', Ebar_LR, 'CE_LR', CE_LR);
else
    T5 = readtable(fullfile(OutputDir, 'Table5_4Region_LeeSeshadri_Output_Welfare.csv'), 'ReadRowNames', true);
    nr = numel(Regions);
    ls_struct = struct('Ebar_LR', T5{:, 1:nr}, 'CE_LR', T5{:, (nr+1):(2*nr)});
end
Plot_LeeSeshadri_Counterfactuals(ls_struct, Params, ...
    struct('Regions', {Regions}, 'Export_Tables_Figures', true, 'PlotOnly', true, 'OutputDir', OutputDir));

%% 3. FigFert (Standalone Retirement-Age U-Curve, Ages 60-75)
fprintf('[Regen 3/5] Rendering FigFert (Standalone U-Curve)...\n');
if ~exist('FertOut', 'var') || ~isstruct(FertOut) || ~isfield(FertOut, 'SuperAge_Grid')
    if exist('SuperAge_Grid', 'var') && exist('Tax_UCurve_SS2', 'var')
        FertOut = struct('Regions', {Regions}, 'super_age_ss2_target', 64, ...
            'TFR_mat', [], 'DiffFert_mat', [], 'Struggling_mat', [], ...
            'SuperAge_Grid', SuperAge_Grid, 'Tax_UCurve_SS0', Tax_UCurve_SS0, ...
            'Tax_UCurve_SS2', Tax_UCurve_SS2, 'CE_UCurve_SS2', CE_UCurve_SS2);
    else
        T8B = readtable(fullfile(OutputDir, 'Table8B_SuperAge_UCurve_60to75.csv'));
        FertOut = struct('Regions', {Regions}, 'super_age_ss2_target', 64, ...
            'TFR_mat', [], 'DiffFert_mat', [], 'Struggling_mat', [], ...
            'SuperAge_Grid', T8B{:, 1}, 'Tax_UCurve_SS0', T8B{:, 2}, ...
            'Tax_UCurve_SS2', T8B{:, 3}, 'CE_UCurve_SS2', T8B{:, end});
    end
end
Plot_FertilityBargaining(FertOut, Params, ...
    struct('Export_Tables_Figures', true, 'PlotOnly', true, 'LogTypedAnchorWarning', false, 'OutputDir', OutputDir));

%% 4. Fig_11Layer Mirror Investments (with Once-per-Decade Crisis Haircut Scale Band)
fprintf('[Regen 4/5] Rendering Fig_11Layer Mirror Investment Ledger...\n');
t1_arg  = []; if exist('T1', 'var'), t1_arg = T1; end
rps_arg = []; if exist('Reform_Phase_Specs', 'var'), rps_arg = Reform_Phase_Specs; end
Plot_Counterfactuals_And_MirrorInvestments(Params, t1_arg, rps_arg);

%% 5. 2-Panel National Sankey PNGs (Top Gate Legend + Node 1/2 Vertical Anchors)
fprintf('[Regen 5/5] Rendering 2-Panel National Fates & Fiscal Sankeys...\n');
Active_Phases    = {'SS0', 'SS1'};
Target_Regions   = {'National'};
Fiscal_Gov_Scope = 'Consolidated';
Plot_ChildFates_SSankey;
Plot_ChildFiscal_SSankey;

%% 6. ISO Paper & Monograph Parity Gates
test_iso_paper_graphics;
test_cr4_monograph_parity;
test_ns5_monograph_parity;
disp('ALL_WAVE7_DOC1A_FIGURES_AND_PARITY_OK.');
