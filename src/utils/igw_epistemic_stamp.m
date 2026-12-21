function [stamp_str, h_txt] = igw_epistemic_stamp(Target, Source, Opts)
%% QUIET EPISTEMIC CONTENT FORMATTER & SUB-CAPTION STAMP (E1 / E2 / E3)
% File: src/utils/igw_epistemic_stamp.m
% Usage:
%   1. Pure string extraction (headless, zero graphics overhead):
%        stamp_str = igw_epistemic_stamp(LedgerStruct);
%   2. Subtle muted-slate sans-serif axis sub-caption stamp:
%        [stamp_str, h_txt] = igw_epistemic_stamp(ax, LedgerStruct_Or_String, Opts);

h_txt = [];
if nargin < 2
    stamp_str = resolve_stamp_text(Target);
    return;
end
if nargin < 3 || isempty(Opts)
    Opts = struct();
end

stamp_str = resolve_stamp_text(Source);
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

function s = resolve_stamp_text(Src)
if ischar(Src) || isstring(Src)
    raw = strtrim(char(Src));
elseif isfield(Src, 'Epistemic_Content') && isfield(Src.Epistemic_Content, 'Badge_Short')
    raw = strtrim(char(Src.Epistemic_Content.Badge_Short));
elseif isfield(Src, 'Badge_Short')
    raw = strtrim(char(Src.Badge_Short));
else
    raw = '';
end

if isempty(raw)
    s = '';
elseif strncmpi(raw, 'Epistemic', 9)
    s = raw;
else
    s = ['Epistemic Basis: ', raw];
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
