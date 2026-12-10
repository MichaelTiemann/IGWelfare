function varargout = Sankey_Panel_Cache(action, varargin)
%% SANKEY_PANEL_CACHE
% File: src/utils/Sankey_Panel_Cache.m
% Persistent 1-panel cache for Plot_ChildFates_SSankey.m & Plot_ChildFiscal_SSankey.m.
% Ensures each (ledger, profile, region, phase) 1-panel calculation and rasterization is
% computed once and reused across 1-, 2-, 3-, and 4-panel stitches until any underlying
% profile digest, Sankey prior, solved distribution/policy, parameter, or plotter file changes.
%
% Usage:
%   key          = Sankey_Panel_Cache('key', ledger_kind, DS_sk, SP_sk, reg, PhaseItem, nzd_sc, plotter_path);
%   [hit, entry] = Sankey_Panel_Cache('get', key, require_img, require_html);
%                  Sankey_Panel_Cache('put', key, entry);
%   stats        = Sankey_Panel_Cache('stats');
%                  Sankey_Panel_Cache('clear');

persistent store stats_ctr;
if isempty(store)
    store     = struct();
    stats_ctr = struct('hits', 0, 'misses', 0, 'puts', 0);
end

switch lower(strtrim(char(action)))
    case 'clear'
        store     = struct();
        stats_ctr = struct('hits', 0, 'misses', 0, 'puts', 0);
        if nargout > 0, varargout{1} = stats_ctr; end

    case 'stats'
        s = stats_ctr;
        s.entries = numel(fieldnames(store));
        varargout{1} = s;

    case 'key'
        [ledger_kind, DS_sk, SP_sk, reg, PhaseItem, nzd_sc, plotter_path] = deal(varargin{1:7});
        Sig = struct();
        Sig.ledger_kind  = char(ledger_kind);
        Sig.profile_id   = char(DS_sk.Profile_ID);
        Sig.ds_digest    = char(DS_sk.Digest);
        Sig.sp_priors    = sanitize_val(SP_sk);
        Sig.region       = char(reg);
        Sig.phase_code   = upper(strtrim(char(PhaseItem.Code)));
        Sig.intensity    = double(PhaseItem.Intensity);
        Sig.nzd_scale    = double(nzd_sc);
        Sig.plotter_file = file_signature(plotter_path);
        Sig.dist_fp      = hh_array_fingerprint(PhaseItem.Dist);
        Sig.pol_fp       = hh_array_fingerprint(PhaseItem.Pol);
        Sig.params_fp    = params_fingerprint(PhaseItem.Params);
        Sig.diag_fp      = sanitize_val(PhaseItem.Diag);
        varargout{1}     = ['K_', IGW_MD5_Hex(Sig)];

    case 'get'
        key = char(varargin{1});
        req_img  = (numel(varargin) >= 2) && logical(varargin{2});
        req_html = (numel(varargin) >= 3) && logical(varargin{3});
        if isfield(store, key)
            entry = store.(key);
            img_ok  = (~req_img)  || (~isempty(entry.Panel_Img));
            html_ok = (~req_html) || (isfield(entry, 'HtmlExported') && entry.HtmlExported);
            if img_ok && html_ok
                stats_ctr.hits = stats_ctr.hits + 1;
                varargout{1} = true;
                varargout{2} = entry;
                return;
            end
        end
        stats_ctr.misses = stats_ctr.misses + 1;
        varargout{1} = false;
        varargout{2} = struct();

    case 'put'
        key   = char(varargin{1});
        entry = varargin{2};
        store.(key)    = entry;
        stats_ctr.puts = stats_ctr.puts + 1;
        if nargout > 0, varargout{1} = entry; end

    case 'canonical_label'
        ph_code = upper(strtrim(char(varargin{1})));
        raw_lbl = strtrim(char(varargin{2}));
        stripped = regexprep(raw_lbl, '^[A-Z]\.\s*', '');
        if strncmpi(stripped, ph_code, numel(ph_code))
            varargout{1} = stripped;
        else
            varargout{1} = sprintf('%s — %s', ph_code, stripped);
        end

    otherwise
        error('Sankey_Panel_Cache:UnknownAction', 'Unknown action "%s".', char(action));
end
end

%% --- INTERNAL FINGERPRINTING HELPERS (GPU-SAFE & FUNCTION-HANDLE-SAFE) ---
function f_sig = file_signature(fpath)
d = dir(char(fpath));
if isempty(d)
    f_sig = char(fpath);
else
    priv_d = dir(fullfile(fileparts(char(fpath)), 'private', '*.m'));
    priv_t = 0; priv_b = 0;
    if ~isempty(priv_d), priv_t = max([priv_d.datenum]); priv_b = sum([priv_d.bytes]); end
    f_sig = sprintf('%s|%d|%.8f|%d|%.8f', d(1).name, d(1).bytes, d(1).datenum, priv_b, priv_t);
end
end

function fp = hh_array_fingerprint(S)
if ~isstruct(S)
    fp = 'empty';
    return;
end
fn = sort(fieldnames(S));
hh = fn(strncmp(fn, 'HH_', 3));
parts = cell(1, numel(hh));
for k = 1:numel(hh)
    raw = S.(hh{k});
    n_el = numel(raw);
    if n_el == 0
        parts{k} = sprintf('%s:0', hh{k});
        continue;
    end
    idx = unique(round(linspace(1, n_el, min(64, n_el))));
    samp = double(gather(raw(idx)));
    tot  = double(gather(sum(raw(:))));
    sz   = size(raw);
    parts{k} = sprintf('%s:%s:%.12g:%.12g:%.12g', ...
        hh{k}, mat2str(sz), tot, sum(samp .* (1:numel(samp))'), max(abs(samp)));
end
fp = strjoin(parts, ';');
end

function P_out = params_fingerprint(P)
P_out = struct();
if ~isstruct(P), return; end
watch = {'Profile_ID', 'Currency_ISO', 'Pension_Label', 'Tax_Labor_Label', ...
         'J', 'Jr', 'dt', 'j_child_launch', 'n_stage1_steps', 'n_stage2_steps', ...
         'rho_hc_ig', 'gamma_ic', 'G_ece', 'G_ece_reg', 'sigma_hc_ig', 'zeta_kaiako', ...
         's_sub', 'tau_l', 'tau_c', 'tau_k', 'tau_a', 'tau_b', 'r', 'p_super', 'c_floor', ...
         'chi_bar', 'w', 'w_reg', 'Q_reg', 'Q_reg_base', 'Q_mult_SS1', 'K_whanau', ...
         'K_whanau_base', 'PTypeWeights', 'Pop_Weights_4', 'Reform_Intensity', ...
         'Local_Rev_PctGDP_SS0', 'Local_HumanCap_Mandate_Share', 'UAGC_Fixed_Share_SS0', ...
         'tau_rates_prop_nat_SS0', 'ebar_UAGC_nat_SS0', 'Fiscal_Gov_Scope'};
for i = 1:numel(watch)
    fn = watch{i};
    if isfield(P, fn)
        P_out.(fn) = sanitize_val(P.(fn));
    end
end
end

function out = sanitize_val(v)
if isnumeric(v) || islogical(v)
    g = double(gather(v));
    if numel(g) > 128
        idx = unique(round(linspace(1, numel(g), 64)));
        out = [numel(g), sum(g(:)), reshape(g(idx), 1, [])];
    else
        out = reshape(g, 1, []);
    end
elseif ischar(v) || isstring(v)
    out = char(v);
elseif iscell(v)
    out = cellfun(@sanitize_val, v, 'UniformOutput', false);
elseif isstruct(v)
    out = struct();
    if numel(v) == 1
        fn = sort(fieldnames(v));
        for k = 1:numel(fn)
            val_k = v.(fn{k});
            if ~isa(val_k, 'function_handle')
                out.(fn{k}) = sanitize_val(val_k);
            end
        end
    else
        out.n = numel(v);
    end
else
    out = class(v);
end
end
