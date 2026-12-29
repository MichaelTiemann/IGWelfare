function [stamp_str, h_txt, meta_out] = igw_epistemic_stamp(Target, Source, Opts)
%% QUIET EPISTEMIC CONTENT FORMATTER & SUB-CAPTION STAMP (E1 / E2 / E3 / E4)
% File: src/utils/igw_epistemic_stamp.m
% Usage:
%   1. Pure string extraction & canonical E1-E4 lookup (headless, zero graphics overhead):
%        stamp_str = igw_epistemic_stamp(LedgerStruct_Or_BandCode);
%        [stamp_str, ~, meta_out] = igw_epistemic_stamp('E4');
%   2. Subtle muted-slate sans-serif axis sub-caption stamp:
%        [stamp_str, h_txt] = igw_epistemic_stamp(ax, LedgerStruct_Or_String, Opts);
%
% Canonical Four-Band Epistemic Symmetry:
%   [E1: Accounting & Statutory]                          (Tiers 1-2 Identities & Statutes)
%   [E2: Calibrated Structural]                           (Tiers 1-2 Bellman, Hysteresis & Tier A)
%   [E3: Scenario Synthesis]                              (Tier 3 Tail Rays & Coupling Priors)
%   [E4: Institutional Governance & Democratic Permission] (Tier 4 Assemblies A1-A5 & Contracts K01-K15)

h_txt = [];
if nargin < 2
    [stamp_str, meta_out] = resolve_stamp_text(Target);
    return;
end
if nargin < 3 || isempty(Opts)
    Opts = struct();
end

[stamp_str, meta_out] = resolve_stamp_text(Source);
if isempty(stamp_str)
    return;
end

x_norm = get_opt_num_ep(Opts, 'X',        0.995);
y_norm = get_opt_num_ep(Opts, 'Y',       -0.135);
f_size = get_opt_num_ep(Opts, 'FontSize', 7.5);
h_algn = get_opt_str_ep(Opts, 'HorizontalAlignment', 'right');
c_rgb  = [0.38, 0.43, 0.49];
if isfield(Opts, 'Color') && ~isempty(Opts.Color)
    c_rgb = double(Opts.Color);
end

h_txt = text(Target, x_norm, y_norm, stamp_str, ...
    'Units',               'normalized', ...
    'HorizontalAlignment', h_algn, ...
    'VerticalAlignment',   'top', ...
    'FontName',            'Helvetica', ...
    'FontSize',            f_size, ...
    'FontAngle',           'normal', ...
    'Interpreter',         'none', ...
    'Color',               c_rgb, ...
    'Clipping',            'off');
end

function [s, meta] = resolve_stamp_text(Src)
if ischar(Src) || isstring(Src)
    raw = strtrim(char(Src));
elseif isstruct(Src) && isfield(Src, 'Epistemic_Content') && isstruct(Src.Epistemic_Content)
    if isfield(Src.Epistemic_Content, 'Badge_Short') && ~isempty(Src.Epistemic_Content.Badge_Short)
        raw = strtrim(char(Src.Epistemic_Content.Badge_Short));
    elseif isfield(Src.Epistemic_Content, 'Band') && ~isempty(Src.Epistemic_Content.Band)
        raw = strtrim(char(Src.Epistemic_Content.Band));
    else
        raw = '';
    end
elseif isstruct(Src) && isfield(Src, 'Badge_Short') && ~isempty(Src.Badge_Short)
    raw = strtrim(char(Src.Badge_Short));
elseif isstruct(Src) && isfield(Src, 'Epistemic_Band') && ~isempty(Src.Epistemic_Band)
    raw = strtrim(char(Src.Epistemic_Band));
else
    raw = '';
end

[badge_norm, meta] = resolve_canonical_band_ep(raw);

if isempty(badge_norm)
    s = '';
elseif strncmpi(badge_norm, 'Epistemic', 9)
    s = badge_norm;
else
    s = ['Epistemic Basis: ', badge_norm];
end
meta.Stamp_Text = s;
end

function [badge_out, meta] = resolve_canonical_band_ep(raw_in)
valid_bands = {'E1', 'E2', 'E3', 'E4'};
tok = upper(strtrim(raw_in));
if numel(tok) == 4 && tok(1) == '[' && tok(4) == ']'
    tok = tok(2:3);
end

switch tok
    case 'E1'
        badge_out = '[E1: Accounting & Statutory]';
        band_code = 'E1';
        tier_str  = 'Tiers 1-2 (Identities & Statutes)';
        vis_str   = 'Solid lines / solid bars; primary ink weight';
    case 'E2'
        badge_out = '[E2: Calibrated Structural]';
        band_code = 'E2';
        tier_str  = 'Tiers 1-2 (Calibrated Structural Bellman, Hysteresis & Tier A Observables)';
        vis_str   = 'Solid or dashed structural lines with empirical CI ribbons';
    case 'E3'
        badge_out = '[E3: Scenario Synthesis]';
        band_code = 'E3';
        tier_str  = 'Tier 3 (Forward Tail Rays & Cross-Portfolio Coupling Priors; ker(H) = NaN)';
        vis_str   = 'Dotted/dash-dot lines / hollow markers + [E3] sub-caption note';
    case 'E4'
        badge_out = '[E4: Institutional Governance & Democratic Permission]';
        band_code = 'E4';
        tier_str  = 'Tier 4 (Citizens Assemblies A1-A5, Contingent Contracts K01-K15 & Circuit Breakers)';
        vis_str   = 'Framed governance bands / GREEN-AMBER-RED threshold markers + [E4] sub-caption note';
    otherwise
        badge_out = raw_in;
        band_code = infer_band_tags_ep(raw_in, valid_bands);
        tier_str  = 'Custom / Composite Epistemic Stamp';
        vis_str   = 'See Document 4 Section 2.1';
end

meta = struct( ...
    'Band_Code',    band_code, ...
    'Badge_Short',  badge_out, ...
    'Stamp_Text',   '', ...
    'Tier_Scope',   tier_str, ...
    'Visual_Style', vis_str, ...
    'Valid_Bands',  {valid_bands});
end

function code_str = infer_band_tags_ep(raw_in, valid_bands)
if isempty(raw_in)
    code_str = '';
    return;
end
raw_up = upper(raw_in);
found  = {};
for k = 1:numel(valid_bands)
    b = valid_bands{k};
    if ~isempty(regexp(raw_up, ['(^|[^A-Z0-9])', b, '([^A-Z0-9]|$)'], 'once'))
        found{end + 1} = b; %#ok<AGROW>
    end
end
if isempty(found)
    code_str = 'CUSTOM';
else
    code_str = strjoin(found, '+');
end
end

function v = get_opt_num_ep(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    v = double(S.(fn)(1));
else
    v = double(defv);
end
end

function s = get_opt_str_ep(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = defv;
end
end
