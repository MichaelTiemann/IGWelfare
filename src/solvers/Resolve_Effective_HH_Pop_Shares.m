function [Reg_HH_Shares, Is_Endog] = Resolve_Effective_HH_Pop_Shares(Params, StationaryDist)
%% RESOLVES EFFECTIVE REGIONAL HOUSEHOLD POPULATION SHARES (0-ULP BASELINE IDENTITY WHEN DISABLED)
% File: src/solvers/Resolve_Effective_HH_Pop_Shares.m
% Returns Layer-1 Params.Pop_Weights_4(:) bit-identically when Enable_Lifecycle_Internal_Migration
% is false; otherwise extracts endogenous post-migration household mass shares from StationaryDist.ptweights
% or Params.Endog_HH_Pop_Shares_Vec.

N_reg    = numel(Params.Regions);
mig_on   = isfield(Params, 'Enable_Lifecycle_Internal_Migration') && logical(Params.Enable_Lifecycle_Internal_Migration);
Is_Endog = false;

if ~mig_on
    Reg_HH_Shares = double(gather(Params.Pop_Weights_4(:)));
    return;
end

if nargin >= 2 && isstruct(StationaryDist)
    if isfield(StationaryDist, 'Reg_HH_Pop_Shares') && numel(StationaryDist.Reg_HH_Pop_Shares) == N_reg
        w_hh = double(gather(StationaryDist.Reg_HH_Pop_Shares(:)));
        if sum(w_hh) > 1e-15
            Reg_HH_Shares = w_hh / sum(w_hh);
            Is_Endog      = true;
            return;
        end
    end
    if isfield(StationaryDist, 'ptweights') && ~isempty(StationaryDist.ptweights)
        ptw        = double(gather(StationaryDist.ptweights(:)));
        has_firms  = isfield(StationaryDist, ['Firm_', Params.Regions{1}]);
        has_gender = isfield(StationaryDist, ['HH_', Params.Regions{1}, '_F']);
        if has_gender && (numel(ptw) == (2 + 1) * N_reg || (numel(ptw) == 2 * N_reg && ~has_firms))
            w_hh = ptw(1:N_reg) + ptw((N_reg + 1):(2 * N_reg));
        elseif numel(ptw) >= 2 * N_reg || (numel(ptw) == N_reg && ~has_firms)
            w_hh = ptw(1:N_reg);
        else
            w_hh = [];
        end
        if ~isempty(w_hh) && sum(w_hh) > 1e-15
            Reg_HH_Shares = w_hh / sum(w_hh);
            Is_Endog      = true;
            return;
        end
    end
end

if isfield(Params, 'Endog_HH_Pop_Shares_Vec') && numel(Params.Endog_HH_Pop_Shares_Vec) == N_reg
    w_hh = double(gather(Params.Endog_HH_Pop_Shares_Vec(:)));
    if sum(w_hh) > 1e-15
        Reg_HH_Shares = w_hh / sum(w_hh);
        Is_Endog      = true;
        return;
    end
end

w_base        = double(gather(Params.Pop_Weights_4(:)));
Reg_HH_Shares = w_base / max(1e-15, sum(w_base));
end
