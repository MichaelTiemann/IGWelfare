function Out = Plot_FourRing_Complementarity_Matrix(Params, Opts)
%% PLOT_FOURRING_COMPLEMENTARITY_MATRIX
% File: plots/tomography_and_validation/Plot_FourRing_Complementarity_Matrix.m
% Renders the 6x6 Two-Block Pullback Hessian & 9-Step Supermodular Ignition
% Waterfall (Doc 2B / Doc 2C s8.3 / Doc 3 convention), either as:
%   - Opts.Layout = '2up_bottom' (default standalone 2-panel Matrix + Waterfall), or
%   - Opts.Layout = '4up'        (full counter-clockwise 4-panel System-to-Fiscal Bridge).

if nargin < 1 || isempty(Params)
    Params = Ensure_Workbench_Initialized();
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end
if ~isfield(Opts, 'Layout') || isempty(Opts.Layout)
    Opts.Layout = '2up_bottom';
end

Out = Plot_FourRing_System_And_Fiscal_Bridge(Params, Opts);
end
