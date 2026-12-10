function Out = Aggregate_Rural_Regions(Val, Source, Mode, varargin)
%% DETERMINISTIC RURAL (Rural_North + Rural_South) & URBAN (Small + Large + Primate) ROLLUP
% File: src/utils/Aggregate_Rural_Regions.m
% Pure, side-effect-free projection helper with zero defensive exist(...) boilerplate.
%
% Supported Modes:
%   'mean4'             (default) : Population-weighted [5 -> 4] rollup ({'Rural', 'Small', 'Large', Primate})
%   'firm_mean4'                  : Firm-share-weighted [5 -> 4] rollup
%   'sum4'                        : Additive [5 -> 4] rollup (for shares, kFTE, BCurr totals)
%   'report6'                     : Population-weighted [N_reg -> 6] ({'National', Primate, 'Large', 'Small', 'Urban', 'Rural'})
%   'report6_sum'                 : Additive [N_reg -> 6] rollup
%   'scalars'                     : Struct with .Rural, .Urban, .National, .Vec4, .Report6
%   'markov4'                     : Lumps a [5 x 5] domestic Markov transition matrix into [4 x 4]
%   'gumbel4x5'                   : Lumps a [5 x 6] Gumbel migration utility matrix into [4 x 5] (exact IIA)
%   'ptype_struct'                : Synthesizes .HH_Rural and .Firm_Rural using common regional labor/pop weights
%                                   (preserves w_reg.Firm_Rural == w_reg.HH_Rural market-clearing wage identity)
%   'ptype_struct_firm'           : Synthesizes .Firm_Rural using Firm_Shares for firm-extensive margin structs

if nargin < 3 || isempty(Mode)
    Mode = 'mean4';
end
Topo = Resolve_Region_Topology(Source);
N    = Topo.N_reg;

opt_dim = [];
if ~isempty(varargin) && isnumeric(varargin{1}) && isscalar(varargin{1})
    opt_dim = double(varargin{1});
end

switch lower(strtrim(char(Mode)))
    case 'mean4'
        Out = apply_linear_op(Val, Topo.P_pop_to_4, N, opt_dim);

    case 'firm_mean4'
        Out = apply_linear_op(Val, Topo.P_firm_to_4, N, opt_dim);

    case 'sum4'
        Out = apply_linear_op(Val, Topo.S_to_4, N, opt_dim);

    case 'report6'
        Out = apply_linear_op(Val, Topo.P_pop_Report6, N, opt_dim);

    case 'report6_sum'
        Out = apply_linear_op(Val, Topo.S_to_Report6, N, opt_dim);

    case 'scalars'
        v_col        = double(Val(:));
        if numel(v_col) ~= N
            error('IGWelfare:RollupDimMismatch', 'Expected vector of length N_reg = %d, got %d.', N, numel(v_col));
        end
        w_pop        = Topo.Pop_Shares(:);
        r_mask       = Topo.Idx_Rural;
        u_mask       = Topo.Idx_Urban;
        Out          = struct();
        Out.Rural    = sum(w_pop(r_mask) .* v_col(r_mask)) / max(1e-15, sum(w_pop(r_mask)));
        Out.Urban    = sum(w_pop(u_mask) .* v_col(u_mask)) / max(1e-15, sum(w_pop(u_mask)));
        Out.National = sum(w_pop .* v_col);
        Out.Vec4     = (Topo.P_pop_to_4 * v_col)';
        Out.Report6  = (Topo.P_pop_Report6 * v_col)';
        Out.Regions_4     = Topo.Regions_4;
        Out.Report6_Names = Topo.Report6_Names;

    case 'markov4'
        % Origin rows weighted by Pop_Shares; destination columns summed across Rural_North + Rural_South
        if ~isequal(size(Val), [N, N])
            error('IGWelfare:RollupDimMismatch', 'markov4 expects [%d x %d] matrix.', N, N);
        end
        Out = Topo.P_pop_to_4 * double(Val) * (Topo.S_to_4');

    case 'markov_ext4'
        % Origin rows weighted by Pop_Shares; domestic Rural_N + Rural_S summed; External destination preserved
        if ~isequal(size(Val), [N, N + 1])
            error('IGWelfare:RollupDimMismatch', 'markov_ext4 expects [%d x %d] matrix.', N, N + 1);
        end
        S_dest = blkdiag(Topo.S_to_4, 1.0);
        Out    = Topo.P_pop_to_4 * double(Val) * (S_dest');

    case 'gumbel4x5'
        % Exact Gumbel IIA rollup of [5 x 6] utility matrix -> [4 x 5] using scale varrho (default 0.85)
        if ~isempty(varargin) && ~isempty(varargin{1})
            varrho = double(varargin{1});
        else
            varrho = 0.85;
        end
        if ~isequal(size(Val), [N, N + 1])
            error('IGWelfare:RollupDimMismatch', 'gumbel4x5 expects [%d x %d] matrix.', N, N + 1);
        end
        if ~Topo.Is_5Reg
            Out = double(Val);
            return;
        end
        W_exp    = exp(double(Val) / varrho);             % [5 x 6] unnormalized Gumbel choice weights
        S_dest   = blkdiag(Topo.S_to_4, 1.0);             % [5 x 6] destination lumping (Rural_N + Rural_S -> Rural; External -> External)
        W_dest_5 = W_exp * (S_dest');                     % [5 x 5]
        W_4x5    = Topo.P_pop_to_4 * W_dest_5;            % [4 x 5] population-weighted origin rollup
        Out      = varrho * log(max(realmin, W_4x5));

    case {'ptype_struct', 'ptype_struct_firm'}
        if ~isstruct(Val)
            error('IGWelfare:InvalidPTypeStruct', 'ptype_struct mode requires a struct input.');
        end
        Out = Val;
        if Topo.Is_5Reg
            w_rn = Topo.Pop_Shares(Topo.Idx_Rural_North);
            w_rs = Topo.Pop_Shares(Topo.Idx_Rural_South);
            w_rt = max(1e-15, w_rn + w_rs);
            if isfield(Val, 'HH_Rural_North') && isfield(Val, 'HH_Rural_South')
                Out.HH_Rural = (w_rn * Val.HH_Rural_North + w_rs * Val.HH_Rural_South) / w_rt;
            end
            if strcmpi(strtrim(char(Mode)), 'ptype_struct_firm')
                f_rn = Topo.Firm_Shares(Topo.Idx_Rural_North);
                f_rs = Topo.Firm_Shares(Topo.Idx_Rural_South);
            else
                f_rn = w_rn;
                f_rs = w_rs;
            end
            f_rt = max(1e-15, f_rn + f_rs);
            if isfield(Val, 'Firm_Rural_North') && isfield(Val, 'Firm_Rural_South')
                Out.Firm_Rural = (f_rn * Val.Firm_Rural_North + f_rs * Val.Firm_Rural_South) / f_rt;
            end
        end

    otherwise
        error('IGWelfare:UnknownRollupMode', 'Unknown Aggregate_Rural_Regions mode "%s".', char(Mode));
end

end

%% --- LOCAL VECTORIZED OPERATOR APPLICATION ---
function Y = apply_linear_op(X, M, N, opt_dim)
if nargin < 4, opt_dim = []; end
X_d = double(X);
sz  = size(X_d);
if ~isempty(opt_dim)
    if opt_dim == 1 && sz(1) == N
        Y = M * X_d;
        return;
    elseif opt_dim == 2 && sz(2) == N
        Y = X_d * (M');
        return;
    else
        error('IGWelfare:RollupDimMismatch', ...
            'Input array size [%d x %d] does not match N_reg = %d along requested dim %d.', sz(1), sz(2), N, opt_dim);
    end
end
if isvector(X_d) && numel(X_d) == N
    if sz(1) == 1
        Y = (M * X_d(:))'; % Preserve row vector [1 x M_rows]
    else
        Y = M * X_d(:);    % Preserve column vector [M_rows x 1]
    end
elseif sz(1) == N
    Y = M * X_d;           % [M_rows x K]
elseif sz(2) == N
    Y = X_d * (M');        % [K x M_rows]
else
    error('IGWelfare:RollupDimMismatch', ...
        'Input array size [%d x %d] has neither dimension equal to N_reg = %d.', sz(1), sz(2), N);
end
end
