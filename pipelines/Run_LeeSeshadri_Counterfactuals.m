%% MULTI-STAGE CHILDHOOD COUNTERFACTUALS ACROSS SPATIAL REGIONS (INTEGRATED WITH Params.dt)
% File: pipelines/Run_LeeSeshadri_Counterfactuals.m
% Pipeline orchestration & rendering script delegating counterfactual VFI/IGE math to
% Compute_LeeSeshadri_Counterfactuals.m and rendering Figure E8 + Tables 4/5/6 & 12A/12B/12C.

wb_opts = struct('RequireToolkit', true);
if exist('Regions', 'var') && ~isempty(Regions), wb_opts.Regions = Regions; end
if ~exist('Params', 'var'), Params = struct(); end
[Params, Regions] = Ensure_Workbench_Initialized(Params, wb_opts);

Grids5D = struct( ...
    'n_d_5D',                   n_d_5D, ...
    'n_a_5D',                   n_a_5D, ...
    'n_z',                      n_z, ...
    'N_j',                      N_j, ...
    'd_grid_5D',                d_grid_5D, ...
    'a_grid_5D',                a_grid_5D, ...
    'z_grid',                   z_grid, ...
    'pi_z',                     pi_z, ...
    'ReturnFn_5D',              ReturnFn_5D, ...
    'DiscountFactorParamNames', {DiscountFactorParamNames}, ...
    'vfoptions_5D',             vfoptions_5D, ...
    'simoptions_5D',            simoptions_5D);

Baseline5D = struct('jequaloneDist_5D_BM', jequaloneDist_5D_BM);
if exist('V_5D_BM', 'var'),      Baseline5D.V_5D_BM      = V_5D_BM;      end
if exist('Policy_5D_BM', 'var'), Baseline5D.Policy_5D_BM = Policy_5D_BM; end

%% 1. COMPUTE PURE COUNTERFACTUAL TABLES & MATRICES
LSOut = Compute_LeeSeshadri_Counterfactuals(Params, Grids5D, Baseline5D, struct('Regions', {Regions}));

PolicyNames = LSOut.PolicyNames;
N_pol       = numel(PolicyNames);
IGE_SR      = LSOut.IGE_SR;
IGE_LR      = LSOut.IGE_LR;
VarExpl_h1  = LSOut.VarExpl_h1;
VarExpl_LFE = LSOut.VarExpl_LFE;
VarLogE     = LSOut.VarLogE;
Ebar_SR     = LSOut.Ebar_SR;
Ebar_LR     = LSOut.Ebar_LR;
CE_LR       = LSOut.CE_LR;
T_IGE       = LSOut.T_IGE;
T_VarExpl   = LSOut.T_VarExpl;
T_Out       = LSOut.T_Out;

%% 2. PLOT 2-PANEL PORTRAIT FIGURE E8 & EXPORT CSV TABLES
ls_plot_opts = struct('Regions', {Regions}, ...
    'Export_Tables_Figures', ~exist('Export_Tables_Figures', 'var') || logical(Export_Tables_Figures));
if exist('OutputDir', 'var') && ~isempty(OutputDir)
    ls_plot_opts.OutputDir = OutputDir;
end
figE8 = Plot_LeeSeshadri_Counterfactuals(LSOut, Params, ls_plot_opts);
