function Topo = Resolve_Region_Topology(Source)
%% PURE SPATIAL TOPOLOGY & ROLLUP PROJECTION METADATA HELPER
% File: src/utils/Resolve_Region_Topology.m
% Usage:
%   Topo = Resolve_Region_Topology(DataSpec);
%   Topo = Resolve_Region_Topology(Params);
%   Topo = Resolve_Region_Topology({'Rural_North', 'Rural_South', 'Small', 'Large', 'Auckland'});
%
% Deterministically resolves index masks, North/South 2-node energy incidence weights,
% and linear rollup operators for both 4-region ('Rural', 'Small', 'Large', Primate)
% and 5-region ('Rural_North', 'Rural_South', 'Small', 'Large', Primate) topologies.

if iscell(Source)
    Regions          = Source(:)';
    N_reg            = numel(Regions);
    Pop_Shares       = ones(1, N_reg) / max(1, N_reg);
    Firm_Shares      = Pop_Shares;
    large_n_share    = 0.58;
    rur_n_pop_split  = 0.625;
    rur_n_firm_split = 0.620;
    hydro_dir_in     = '';
elseif isstruct(Source)
    if isfield(Source, 'Regions')
        Regions = Source.Regions(:)';
    else
        error('IGWelfare:InvalidTopologySource', 'Struct passed to Resolve_Region_Topology must contain .Regions.');
    end
    N_reg = numel(Regions);
    if isfield(Source, 'Pop_Shares')
        Pop_Shares = Source.Pop_Shares(:)';
    elseif isfield(Source, 'Pop_Weights_4') && numel(Source.Pop_Weights_4) == N_reg
        Pop_Shares = Source.Pop_Weights_4(:)';
    else
        Pop_Shares = ones(1, N_reg) / max(1, N_reg);
    end
    if isfield(Source, 'Firm_Shares')
        Firm_Shares = Source.Firm_Shares(:)';
    elseif isfield(Source, 'Firm_Weights_4') && numel(Source.Firm_Weights_4) == N_reg
        Firm_Shares = Source.Firm_Weights_4(:)';
    else
        Firm_Shares = Pop_Shares;
    end
    hydro_dir_in = '';
    if isfield(Source, 'Energy_Grid_Overlay') && isstruct(Source.Energy_Grid_Overlay)
        eg               = Source.Energy_Grid_Overlay;
        large_n_share    = eg.Large_North_Energy_Share;
        rur_n_pop_split  = eg.Rural_North_Pop_Split;
        rur_n_firm_split = eg.Rural_North_Firm_Split;
        if isfield(eg, 'Primary_Hydro_Export_Direction') && ~isempty(eg.Primary_Hydro_Export_Direction)
            hydro_dir_in = char(eg.Primary_Hydro_Export_Direction);
        end
    else
        if isfield(Source, 'Large_North_Energy_Share')
            large_n_share = Source.Large_North_Energy_Share;
        else
            large_n_share = 0.58;
        end
        if isfield(Source, 'Rural_North_Pop_Split')
            rur_n_pop_split = Source.Rural_North_Pop_Split;
        else
            rur_n_pop_split = 0.625;
        end
        if isfield(Source, 'Rural_North_Firm_Split')
            rur_n_firm_split = Source.Rural_North_Firm_Split;
        else
            rur_n_firm_split = 0.620;
        end
        if isfield(Source, 'Primary_Hydro_Export_Direction') && ~isempty(Source.Primary_Hydro_Export_Direction)
            hydro_dir_in = char(Source.Primary_Hydro_Export_Direction);
        end
    end
else
    error('IGWelfare:InvalidTopologySource', 'Source must be DataSpec, Params, or a cell array of Region_IDs.');
end

Pop_Shares  = Pop_Shares  / sum(Pop_Shares);
Firm_Shares = Firm_Shares / sum(Firm_Shares);

idx_rn    = find(strcmpi(Regions, 'Rural_North'), 1, 'first');
idx_rs    = find(strcmpi(Regions, 'Rural_South'), 1, 'first');
idx_r_leg = find(strcmpi(Regions, 'Rural'),       1, 'first');
idx_small = find(strcmpi(Regions, 'Small'),       1, 'first');
idx_large = find(strcmpi(Regions, 'Large'),       1, 'first');

is_5reg = ~isempty(idx_rn) && ~isempty(idx_rs);
if is_5reg
    rural_idx = [idx_rn, idx_rs];
else
    rural_idx = idx_r_leg;
end

all_idx   = 1:N_reg;
urban_idx = setdiff(all_idx, rural_idx, 'stable');
if isstruct(Source) && isfield(Source, 'Primate_Region_Idx') && ~isempty(Source.Primate_Region_Idx)
    idx_primate = Source.Primate_Region_Idx;
else
    idx_primate = all_idx(end);
end
primate_id = Regions{idx_primate};

% Canonical 4-region names & linear projection operator P_to_4 [4 x N_reg] (weighted mean) and S_to_4 [4 x N_reg] (additive sum)
Regions_4 = {'Rural', 'Small', 'Large', primate_id};
S_to_4    = zeros(4, N_reg);
S_to_4(1, rural_idx)   = 1.0;
S_to_4(2, idx_small)   = 1.0;
S_to_4(3, idx_large)   = 1.0;
S_to_4(4, idx_primate) = 1.0;

pop_4        = (S_to_4 * Pop_Shares(:))';
firm_4       = (S_to_4 * Firm_Shares(:))';
P_pop_to_4   = (S_to_4 .* Pop_Shares)  ./ max(1e-15, pop_4(:));
P_firm_to_4  = (S_to_4 .* Firm_Shares) ./ max(1e-15, firm_4(:));

% Canonical 6-region reporting table order: {'National', Primate, 'Large', 'Small', 'Urban', 'Rural'}
Report6_Names = {'National', primate_id, 'Large', 'Small', 'Urban', 'Rural'};
S_to_Report6  = zeros(6, N_reg);
S_to_Report6(1, :)           = 1.0;
S_to_Report6(2, idx_primate) = 1.0;
S_to_Report6(3, idx_large)   = 1.0;
S_to_Report6(4, idx_small)   = 1.0;
S_to_Report6(5, urban_idx)   = 1.0;
S_to_Report6(6, rural_idx)   = 1.0;
pop_rep6      = (S_to_Report6 * Pop_Shares(:))';
P_pop_Report6 = (S_to_Report6 .* Pop_Shares) ./ max(1e-15, pop_rep6(:));

% 2-Node (North=1, South=2) energy demand incidence weights per domestic region [2 x N_reg]:
%   - NZ: Primate (Auckland) = North (1.0), Small = North-tilted provincial (0.65 N / 0.35 S in NZ; 0.25 N / 0.75 S in FI),
%     Large = Large_North_Energy_Share (e.g., 0.58 NZ, 0.18 FI), Rural_North = 1.0 N, Rural_South = 1.0 S.
is_south_primate = strcmpi(hydro_dir_in, 'N2S') || ...
                   strcmpi(primate_id, 'Helsinki') || strcmpi(primate_id, 'Stockholm');
if is_south_primate
    primate_n_sh = 0.00; % Greater Helsinki sits on Southern Finland Fingrid node
    small_n_sh   = 0.28; % Finnish Small mill towns sit ~28% North/Ostrobothnia-Kainuu, ~72% South/Central
else
    primate_n_sh = 1.00; % Auckland sits on North Island grid node
    small_n_sh   = 0.68; % NZ Small provincial towns sit ~68% North Island, ~32% South Island
end

Node_North_Share      = zeros(1, N_reg);
Node_Firm_North_Share = zeros(1, N_reg);
if is_5reg
    Node_North_Share(idx_rn)      = 1.0;
    Node_North_Share(idx_rs)      = 0.0;
    Node_Firm_North_Share(idx_rn) = 1.0;
    Node_Firm_North_Share(idx_rs) = 0.0;
else
    Node_North_Share(idx_r_leg)      = rur_n_pop_split;
    Node_Firm_North_Share(idx_r_leg) = rur_n_firm_split;
end
Node_North_Share(idx_small)        = small_n_sh;
Node_North_Share(idx_large)        = large_n_share;
Node_North_Share(idx_primate)      = primate_n_sh;
Node_South_Share                   = 1.0 - Node_North_Share;

Node_Firm_North_Share(idx_small)   = small_n_sh;
Node_Firm_North_Share(idx_large)   = large_n_share;
Node_Firm_North_Share(idx_primate) = primate_n_sh;
Node_Firm_South_Share              = 1.0 - Node_Firm_North_Share;

Topo                          = struct();
Topo.Is_5Reg                  = is_5reg;
Topo.N_reg                    = N_reg;
Topo.Regions                  = Regions;
Topo.Regions_4                = Regions_4;
Topo.Report6_Names            = Report6_Names;
Topo.Primate_Region_ID        = primate_id;
Topo.Idx_Rural_North          = idx_rn;
Topo.Idx_Rural_South          = idx_rs;
Topo.Idx_Rural                = rural_idx;
Topo.Idx_Small                = idx_small;
Topo.Idx_Large                = idx_large;
Topo.Idx_Primate              = idx_primate;
Topo.Idx_Urban                = urban_idx;
Topo.Pop_Shares               = Pop_Shares;
Topo.Firm_Shares              = Firm_Shares;
Topo.Pop_Shares_4             = pop_4;
Topo.Firm_Shares_4            = firm_4;
Topo.Pop_Share_Rural          = sum(Pop_Shares(rural_idx));
Topo.Pop_Share_Urban          = sum(Pop_Shares(urban_idx));
Topo.Rural_North_Pop_Split    = rur_n_pop_split;
Topo.Rural_North_Firm_Split   = rur_n_firm_split;
Topo.Large_North_Energy_Share = large_n_share;
Topo.S_to_4                   = S_to_4;
Topo.P_pop_to_4               = P_pop_to_4;
Topo.P_firm_to_4              = P_firm_to_4;
Topo.S_to_Report6             = S_to_Report6;
Topo.P_pop_Report6            = P_pop_Report6;
Topo.Node_North_Share         = Node_North_Share;
Topo.Node_South_Share         = Node_South_Share;
Topo.Node_Incidence_2xN       = [Node_North_Share; Node_South_Share];
Topo.Node_Firm_North_Share    = Node_Firm_North_Share;
Topo.Node_Firm_South_Share    = Node_Firm_South_Share;
Topo.Node_Firm_Incidence_2xN  = [Node_Firm_North_Share; Node_Firm_South_Share];

end
