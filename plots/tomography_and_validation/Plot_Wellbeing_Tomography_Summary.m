function Out = Plot_Wellbeing_Tomography_Summary(Params, Opts)
%% PLOT_WELLBEING_TOMOGRAPHY_SUMMARY (JURISDICTION-NEUTRAL ENTRY POINT FOR TABLES 44 & 44B)
% File: plots/tomography_and_validation/Plot_Wellbeing_Tomography_Summary.m
% Jurisdiction-agnostic wrapper delegating to Plot_NZ_Wellbeing_Tomography_Summary
% across NZ_Dunedin1972, NZ_GUiNZ2009, FI_FBC1987, and FI_Peruskoulu1967.

    if nargin < 1
        Params = [];
    end
    if nargin < 2
        Opts = struct();
    end
    Out = Plot_NZ_Wellbeing_Tomography_Summary(Params, Opts);
end
