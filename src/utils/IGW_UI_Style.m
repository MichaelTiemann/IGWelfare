function varargout = IGW_UI_Style(action, varargin)
%% SINGLE-SOURCE CROSS-PLATFORM GRAPHICS & UI STYLING CONTRACT
% File: src/utils/IGW_UI_Style.m
% Centralizes MATLAB HG2 vs GNU Octave Qt/FLTK graphics nuances so plotting scripts
% contain zero OCTAVE_VERSION or graphics_toolkit conditionals:
%   vis = IGW_UI_Style('headless_vis')            -> 'on' on Octave FLTK (requires mapped window for OpenGL capture), else 'off'
%   IGW_UI_Style('legend_alpha', lgd, alpha_val)  -> semi-transparent white legend box on MATLAB HG2 (safe no-op on Octave)
%   IGW_UI_Style('dock_north', lgd)               -> lgd.Layout.Tile = 'north' on MATLAB tiledlayout (safe no-op on Octave)
%   [x_all, x_sub] = IGW_UI_Style('bar_x', lbls)  -> categorical on MATLAB, 1:N numeric on Octave
%   IGW_UI_Style('bar_xticks', ax, lbls)          -> applies clean XTickLabels on Octave or TickLabelInterpreter='none' on MATLAB
%   spec = IGW_UI_Style('iso_dims', preset, dpi)  -> returns ISO 216 physical paper & exact even-pixel struct
%   fig  = IGW_UI_Style('figure_iso', preset, ..) -> creates physical-cm ISO figure ('A4_landscape', 'A3_landscape', 'A3_portrait', 'A1_portrait')
%   IGW_UI_Style('export_png', fig, path, dpi)    -> exports figure framed deterministically to exact ISO [H_px x W_px]
%   IGW_UI_Style('export_ax_png', ax, path, dpi, preset) -> clones single axes onto clean ISO figure (default 'A4_landscape') and exports
%   Env override: IGW_CI_EXPORT_DPI (integer >= 36, e.g. 96) overrides raster export DPI in headless CI.

is_oct = (exist('OCTAVE_VERSION', 'builtin') ~= 0);

switch lower(strtrim(char(action)))
    case 'headless_vis'
        vis = 'off';
        if is_oct && exist('graphics_toolkit', 'file') ~= 0 && strcmp(graphics_toolkit(), 'fltk')
            vis = 'on';
        end
        varargout{1} = vis;

    case 'fltk_export_guard'
        fig = varargin{1};
        if is_oct && ishandle(fig) && exist('graphics_toolkit', 'file') ~= 0 && strcmp(graphics_toolkit(), 'fltk')
            set(fig, 'Visible', 'on');
            drawnow();
        end

    case 'legend_alpha'
        lgd = varargin{1};
        alpha_v = 0.92;
        if numel(varargin) >= 2 && ~isempty(varargin{2})
            alpha_v = varargin{2};
        end
        if ~is_oct && ~isempty(lgd) && isgraphics(lgd)
            try
                lgd.BoxFace.ColorType = 'truecoloralpha';
                lgd.BoxFace.ColorData = uint8(255 * [1; 1; 1; alpha_v]);
            catch
            end
        end

    case 'dock_north'
        lgd = varargin{1};
        if ~is_oct && ~isempty(lgd) && isgraphics(lgd)
            try
                lgd.Layout.Tile = 'north';
            catch
            end
        end

    case 'bar_x'
        lbls = varargin{1};
        n_l  = numel(lbls);
        if is_oct
            varargout{1} = (1:n_l)';
            varargout{2} = (1:max(0, n_l - 1))';
        else
            c_all = categorical(lbls, lbls);
            varargout{1} = c_all;
            if n_l >= 2
                varargout{2} = c_all(2:end);
            else
                varargout{2} = c_all([]);
            end
        end

    case 'bar_xticks'
        ax   = varargin{1};
        lbls = varargin{2};
        rot_deg = 0;
        if numel(varargin) >= 3 && ~isempty(varargin{3})
            rot_deg = varargin{3};
        elseif iscell(lbls) && numel(lbls) >= 4 && max(cellfun(@(s) numel(char(s)), lbls)) >= 11
            rot_deg = 22;
        end
        if is_oct
            n_l = numel(lbls);
            if rot_deg ~= 0
                set(ax, 'XTick', 1:n_l, 'XTickLabel', repmat({''}, 1, n_l));
                yl  = ylim(ax);
                y_t = yl(1) - 0.025 * (yl(2) - yl(1));
                fn  = get(ax, 'FontName');
                fs  = get(ax, 'FontSize');
                delete(findall(ax, 'Tag', 'igw_rot_xtick'));
                for k_l = 1:n_l
                    text(ax, k_l + 0.08, y_t, char(lbls{k_l}), ...
                        'Rotation', rot_deg, 'HorizontalAlignment', 'right', ...
                        'VerticalAlignment', 'top', 'Interpreter', 'none', ...
                        'FontName', fn, 'FontSize', fs, 'Clipping', 'off', ...
                        'HandleVisibility', 'off', 'Tag', 'igw_rot_xtick');
                end
            else
                set(ax, 'XTick', 1:n_l, 'XTickLabel', lbls);
            end
        else
            set(ax, 'TickLabelInterpreter', 'none');
            if rot_deg ~= 0
                xtickangle(ax, rot_deg);
            end
        end

    case 'sans_font'
        font_name = 'Helvetica';
        if ~is_oct
            avail = listfonts();
            if any(strcmpi(avail, 'Inter'))
                font_name = 'Inter';
            elseif any(strcmpi(avail, 'Arial'))
                font_name = 'Arial';
            end
        end
        varargout{1} = font_name;

    case 'iso_dims'
        preset = 'A3_landscape';
        if numel(varargin) >= 1 && ~isempty(varargin{1})
            preset = char(varargin{1});
        end
        dpi_q = [];
        if numel(varargin) >= 2 && ~isempty(varargin{2})
            dpi_q = double(varargin{2});
        end
        varargout{1} = resolve_iso_paper_spec(preset, dpi_q);

    case 'figure_iso'
        preset = 'A3_landscape';
        extra_args = {};
        if numel(varargin) >= 1 && ~isempty(varargin{1})
            preset = char(varargin{1});
            extra_args = varargin(2:end);
        end
        spec = resolve_iso_paper_spec(preset, []);
        vis_def = IGW_UI_Style('headless_vis');
        ppi = max(108.0, get_screen_ppi_safe(is_oct));
        w_scr_px = round((spec.Width_cm  / 2.54) * ppi);
        h_scr_px = round((spec.Height_cm / 2.54) * ppi);
        fig = figure('Color', 'w', 'Visible', vis_def, ...
            'Units', 'pixels', 'Position', [30, 30, w_scr_px, h_scr_px], ...
            'PaperUnits', 'centimeters', 'PaperPositionMode', 'manual', ...
            'PaperSize', [spec.Width_cm, spec.Height_cm], ...
            'PaperPosition', [0, 0, spec.Width_cm, spec.Height_cm]);
        if ~isempty(extra_args)
            set(fig, extra_args{:});
        end
        % Re-enforce physical ISO paper & screen-PPI pixel dimensions in case caller passed legacy Position:
        set(fig, 'Units', 'pixels', 'Position', [30, 30, w_scr_px, h_scr_px], ...
            'PaperUnits', 'centimeters', 'PaperPositionMode', 'manual', ...
            'PaperSize', [spec.Width_cm, spec.Height_cm], ...
            'PaperPosition', [0, 0, spec.Width_cm, spec.Height_cm]);
        setappdata(fig, 'IGW_ISO_PRESET', spec.Preset);
        setappdata(fig, 'IGW_ISO_CM', [spec.Width_cm, spec.Height_cm]);
        setappdata(fig, 'IGW_ISO_DEFAULT_DPI', spec.Default_DPI);
        varargout{1} = fig;

    case 'apply_iso'
        fig = varargin{1};
        preset = 'A3_landscape';
        if numel(varargin) >= 2 && ~isempty(varargin{2})
            preset = char(varargin{2});
        end
        spec = resolve_iso_paper_spec(preset, []);
        ppi = max(108.0, get_screen_ppi_safe(is_oct));
        w_scr_px = round((spec.Width_cm  / 2.54) * ppi);
        h_scr_px = round((spec.Height_cm / 2.54) * ppi);
        set(fig, 'Color', 'w', 'Units', 'pixels', 'Position', [30, 30, w_scr_px, h_scr_px], ...
            'PaperUnits', 'centimeters', 'PaperPositionMode', 'manual', ...
            'PaperSize', [spec.Width_cm, spec.Height_cm], ...
            'PaperPosition', [0, 0, spec.Width_cm, spec.Height_cm]);
        setappdata(fig, 'IGW_ISO_PRESET', spec.Preset);
        setappdata(fig, 'IGW_ISO_CM', [spec.Width_cm, spec.Height_cm]);
        setappdata(fig, 'IGW_ISO_DEFAULT_DPI', spec.Default_DPI);
        varargout{1} = spec;

    case 'export_png'
        fig     = varargin{1};
        out_png = varargin{2};
        has_iso = isappdata(fig, 'IGW_ISO_PRESET');
        if numel(varargin) >= 3 && ~isempty(varargin{3})
            dpi_val = double(varargin{3});
        elseif has_iso && isappdata(fig, 'IGW_ISO_DEFAULT_DPI')
            dpi_val = double(getappdata(fig, 'IGW_ISO_DEFAULT_DPI'));
        else
            dpi_val = 300;
        end
        dpi_val = apply_ci_export_dpi_override(dpi_val);
        if has_iso
            spec = resolve_iso_paper_spec(getappdata(fig, 'IGW_ISO_PRESET'), dpi_val);
            set(fig, 'PaperUnits', 'centimeters', 'PaperPositionMode', 'manual', ...
                'PaperSize', [spec.Width_cm, spec.Height_cm], ...
                'PaperPosition', [0, 0, spec.Width_cm, spec.Height_cm]);
        else
            spec = [];
        end
        if ~is_oct
            drawnow();
            exportgraphics(fig, out_png, 'Resolution', dpi_val, 'BackgroundColor', 'white');
        else
            if ishandle(fig) && exist('graphics_toolkit', 'file') ~= 0 && strcmp(graphics_toolkit(), 'fltk')
                set(fig, 'Visible', 'on');
                drawnow();
            end
            if isempty(spec)
                pos = get(fig, 'Position');
                set(fig, 'PaperUnits', 'inches', 'PaperSize', [pos(3)/110, pos(4)/110], ...
                    'PaperPosition', [0, 0, pos(3)/110, pos(4)/110]);
            end
            print(fig, out_png, '-dpng', sprintf('-r%d', dpi_val));
        end
        if ~isempty(spec) && isfile(out_png)
            enforce_exact_iso_png_frame(out_png, spec.Width_px, spec.Height_px);
        end

    case 'export_ax_png'
        src_in  = varargin{1};
        out_png = varargin{2};
        dpi_val = 300;
        if numel(varargin) >= 3 && ~isempty(varargin{3})
            dpi_val = double(varargin{3});
        end
        dpi_val = apply_ci_export_dpi_override(dpi_val);
        preset = 'A4_landscape';
        if numel(varargin) >= 4 && ~isempty(varargin{4})
            preset = char(varargin{4});
        end
        ax_primary = src_in(1);
        h_list     = src_in(:)';
        % Include Octave dual-axes yyaxis overlay pair if present:
        if isappdata(ax_primary, 'vfi_yyaxis_pair')
            pair_s = getappdata(ax_primary, 'vfi_yyaxis_pair');
            if isstruct(pair_s) && isfield(pair_s, 'right') && ishandle(pair_s.right) && ...
               isfield(pair_s, 'left') && ishandle(pair_s.left)
                extra_h = h_list(h_list ~= pair_s.left & h_list ~= pair_s.right);
                h_list  = [pair_s.right, pair_s.left, extra_h];
            end
        end
        % Auto-include peer legend if caller passed only the axes handle:
        has_lgd = any(arrayfun(@(h) ishandle(h) && strcmpi(get(h, 'Type'), 'legend'), h_list)) || ...
                  any(arrayfun(@(h) ishandle(h) && strcmpi(get(h, 'Tag'), 'legend'), h_list));
        if ~has_lgd
            fig_par = ancestor(ax_primary, 'figure');
            if ~isempty(fig_par) && ishandle(fig_par)
                cand_lgds = [findall(fig_par, 'Type', 'legend'); findall(fig_par, 'Tag', 'legend')];
                for k_lg = 1:numel(cand_lgds)
                    lg_h = cand_lgds(k_lg);
                    if any(h_list == lg_h), continue; end
                    if ~is_oct
                        try
                            if any(h_list == lg_h.Axes)
                                h_list(end + 1) = lg_h; %#ok<AGROW>
                            end
                        catch
                        end
                    else
                        ud = get(lg_h, 'UserData');
                        if isstruct(ud) && isfield(ud, 'handle') && any(ismember(ud.handle(:), h_list(:)))
                            h_list(end + 1) = lg_h; %#ok<AGROW>
                        end
                    end
                end
            end
        end
        norm_pos = [0.095, 0.145, 0.815, 0.770];
        if ~is_oct
            % MATLAB HG2 forbids copyobj() on dual-ruler yyaxis axes; temporarily isolate h_list in-place on fig_par:
            fig_par = ancestor(ax_primary, 'figure');
            export_hg2_ax_inplace(fig_par, h_list, norm_pos, preset, out_png, dpi_val);
        else
            fig_tmp = IGW_UI_Style('figure_iso', preset);
            c_tmp   = onCleanup(@() close_if_valid(fig_tmp));
            h_copy  = copyobj(h_list, fig_tmp);
            for k_cp = 1:numel(h_copy)
                if ishandle(h_copy(k_cp)) && strcmpi(get(h_copy(k_cp), 'Type'), 'axes') && ...
                   ~strcmpi(get(h_copy(k_cp), 'Tag'), 'legend')
                    set(h_copy(k_cp), 'Units', 'normalized', 'Position', norm_pos);
                end
            end
            scale_handles_fonts(h_copy, 1.30);
            IGW_UI_Style('export_png', fig_tmp, out_png, dpi_val);
        end

    case 'scale_fonts'
        root_h = varargin{1};
        mult_f = double(varargin{2});
        max_pt = 22.0;
        if numel(varargin) >= 3 && ~isempty(varargin{3})
            max_pt = double(varargin{3});
        end
        scale_handles_fonts_capped(root_h, mult_f, max_pt);

    case 'frame_png_iso'
        out_png = varargin{1};
        preset  = 'A3_landscape';
        if numel(varargin) >= 2 && ~isempty(varargin{2})
            preset = char(varargin{2});
        end
        dpi_q = [];
        if numel(varargin) >= 3 && ~isempty(varargin{3})
            dpi_q = double(varargin{3});
        end
        dpi_q = apply_ci_export_dpi_override(dpi_q);
        spec = resolve_iso_paper_spec(preset, dpi_q);
        if isfile(out_png)
            enforce_exact_iso_png_frame(out_png, spec.Width_px, spec.Height_px);
        end
        varargout{1} = spec;

    otherwise
        error('IGWelfare:UnknownUIStyleAction', 'Unknown IGW_UI_Style action "%s".', char(action));
end

end

function dpi_out = apply_ci_export_dpi_override(dpi_in)
dpi_out = dpi_in;
ci_raw = strtrim(getenv('IGW_CI_EXPORT_DPI'));
if ~isempty(ci_raw)
    ci_num = str2double(ci_raw);
    if isfinite(ci_num) && ci_num >= 36
        dpi_out = round(ci_num);
    end
end
end

function spec = resolve_iso_paper_spec(preset_in, dpi_override)
key = regexprep(lower(strtrim(char(preset_in))), '[^a-z0-9]+', '_');
switch key
    case {'a4', 'a4_landscape', 'a4_l', 'single'}
        canon = 'A4_landscape'; w_cm = 27.70; h_cm = 19.60; def_dpi = 300;
    case {'a4_portrait', 'a4_p'}
        canon = 'A4_portrait';  w_cm = 19.60; h_cm = 27.70; def_dpi = 300;
    case {'a3', 'a3_landscape', 'a3_l', 'multi', 'quad'}
        canon = 'A3_landscape'; w_cm = 39.60; h_cm = 28.00; def_dpi = 300;
    case {'a3_portrait', 'a3_p'}
        canon = 'A3_portrait';  w_cm = 28.00; h_cm = 39.60; def_dpi = 300;
    case {'a1_portrait', 'a1_p', 'a1', 'sankey_4panel'}
        canon = 'A1_portrait';  w_cm = 56.00; h_cm = 79.20; def_dpi = 220;
    case {'a1_landscape', 'a1_l'}
        canon = 'A1_landscape'; w_cm = 79.20; h_cm = 56.00; def_dpi = 220;
    case {'sankey_strip', 'a1_strip4'}
        canon = 'sankey_strip'; w_cm = 53.60; h_cm = 18.80; def_dpi = 220;
    case {'sankey_half_a3p', 'sankey_2p_strip'}
        canon = 'sankey_half_a3p'; w_cm = 58.00; h_cm = 30.00; def_dpi = 240;
    otherwise
        error('IGWelfare:UnknownISOPreset', 'Unknown ISO paper preset "%s".', char(preset_in));
end
if ~isempty(dpi_override)
    dpi_use = double(dpi_override);
else
    dpi_use = def_dpi;
end
w_px = 2 * round(((w_cm / 2.54) * dpi_use) / 2);
h_px = 2 * round(((h_cm / 2.54) * dpi_use) / 2);
spec = struct( ...
    'Preset',      canon, ...
    'Width_cm',    w_cm, ...
    'Height_cm',   h_cm, ...
    'Width_in',    w_cm / 2.54, ...
    'Height_in',   h_cm / 2.54, ...
    'Aspect',      w_cm / h_cm, ...
    'Default_DPI', def_dpi, ...
    'DPI',         dpi_use, ...
    'Width_px',    w_px, ...
    'Height_px',   h_px);
end

function ppi = get_screen_ppi_safe(is_oct)
ppi = 96.0;
try
    raw_ppi = double(get(0, 'ScreenPixelsPerInch'));
    if isfinite(raw_ppi) && raw_ppi >= 60 && raw_ppi <= 300
        ppi = raw_ppi;
    end
catch
    if ~is_oct
        ppi = 72.0;
    end
end
end

function enforce_exact_iso_png_frame(png_path, target_w, target_h)
% Places tight-cropped HG2/Octave render centered onto the exact [target_h x target_w] white ISO page frame
% with generous >= 1.5% breathing margin (proportionally downscaling only if tight-crop exceeds 98.5% of page,
% e.g. if macOS clamped an offscreen A1 figure window), guaranteeing 100% deterministic [H x W] pixel dimensions.
img = imread(png_path);
if ndims(img) == 2
    img = repmat(img, [1, 1, 3]);
elseif size(img, 3) > 3
    img = img(:, :, 1:3);
end
[h0, w0, ~] = size(img);
if h0 == target_h && w0 == target_w
    return;
end
max_w = floor(0.976 * target_w);
max_h = floor(0.976 * target_h);
% Only resize when aspect/clamping differs materially; for normal tight-crop (< target), center directly on white ISO sheet without resampling blur!
if w0 > max_w || h0 > max_h || (w0 < 0.72 * target_w && h0 < 0.72 * target_h)
    sc = min(max_w / max(1, w0), max_h / max(1, h0));
    nw = max(1, min(target_w, round(w0 * sc)));
    nh = max(1, min(target_h, round(h0 * sc)));
    img = resize_rgb_bilinear(img, nh, nw);
    [h0, w0, ~] = size(img);
end
canvas = repmat(uint8(255), [target_h, target_w, 3]);
y_off  = floor((target_h - h0) / 2);
x_off  = floor((target_w - w0) / 2);
canvas((y_off + 1):(y_off + h0), (x_off + 1):(x_off + w0), :) = img;
imwrite(canvas, png_path);
end

function out = resize_rgb_bilinear(img, new_h, new_w)
[old_h, old_w, n_c] = size(img);
if old_h == new_h && old_w == new_w
    out = img;
    return;
end
y = linspace(1, old_h, new_h)';
x = linspace(1, old_w, new_w);
y0 = floor(y); y1 = min(old_h, y0 + 1); wy = y - y0;
x0 = floor(x); x1 = min(old_w, x0 + 1); wx = x - x0;
img_d = double(img);
out   = zeros(new_h, new_w, n_c, 'uint8');
for c = 1:n_c
    ch  = img_d(:, :, c);
    top = ch(y0, x0) .* (1 - wx) + ch(y0, x1) .* wx;
    bot = ch(y1, x0) .* (1 - wx) + ch(y1, x1) .* wx;
    out(:, :, c) = uint8(round((1 - wy) .* top + wy .* bot));
end
end

function export_hg2_ax_inplace(fig_par, keep_list, norm_pos, preset, out_png, dpi_val)
all_ch   = allchild(fig_par);
n_ch     = numel(all_ch);
vis_orig = cell(n_ch, 1);
has_vis  = false(n_ch, 1);
for k = 1:n_ch
    if isprop(all_ch(k), 'Visible')
        has_vis(k)  = true;
        vis_orig{k} = get(all_ch(k), 'Visible');
    end
end
ax_keep  = keep_list(arrayfun(@(h) isgraphics(h, 'axes'), keep_list));
ax_units = cell(numel(ax_keep), 1);
ax_pos   = cell(numel(ax_keep), 1);
for k = 1:numel(ax_keep)
    ax_units{k} = get(ax_keep(k), 'Units');
    ax_pos{k}   = get(ax_keep(k), 'Position');
end
fig_state = struct( ...
    'Units',             get(fig_par, 'Units'), ...
    'Position',          get(fig_par, 'Position'), ...
    'PaperUnits',        get(fig_par, 'PaperUnits'), ...
    'PaperPositionMode', get(fig_par, 'PaperPositionMode'), ...
    'PaperSize',         get(fig_par, 'PaperSize'), ...
    'PaperPosition',     get(fig_par, 'PaperPosition'), ...
    'HadISO',            isappdata(fig_par, 'IGW_ISO_PRESET'), ...
    'OldPreset',         '', ...
    'OldCM',             [], ...
    'OldDPI',            []);
if fig_state.HadISO
    fig_state.OldPreset = getappdata(fig_par, 'IGW_ISO_PRESET');
    fig_state.OldCM     = getappdata(fig_par, 'IGW_ISO_CM');
    fig_state.OldDPI    = getappdata(fig_par, 'IGW_ISO_DEFAULT_DPI');
end
c_rest = onCleanup(@() restore_hg2_ax_inplace(fig_par, all_ch, has_vis, vis_orig, ax_keep, ax_units, ax_pos, fig_state));

for k = 1:n_ch
    if has_vis(k) && ~any(all_ch(k) == keep_list)
        set(all_ch(k), 'Visible', 'off');
        ch_sub = findall(all_ch(k));
        for s = 1:numel(ch_sub)
            if isprop(ch_sub(s), 'Visible')
                set(ch_sub(s), 'Visible', 'off');
            end
        end
    end
end
IGW_UI_Style('apply_iso', fig_par, preset);
for k = 1:numel(ax_keep)
    set(ax_keep(k), 'Units', 'normalized', 'Position', norm_pos);
end
[fs_objs, fs_orig] = scale_handles_fonts(keep_list, 1.30);
c_fs = onCleanup(@() restore_handles_fonts(fs_objs, fs_orig));
IGW_UI_Style('export_png', fig_par, out_png, dpi_val);
end

function restore_hg2_ax_inplace(fig_par, all_ch, has_vis, vis_orig, ax_keep, ax_units, ax_pos, fig_state)
if ~ishandle(fig_par), return; end
set(fig_par, 'Units', fig_state.Units, 'Position', fig_state.Position, ...
    'PaperUnits', fig_state.PaperUnits, 'PaperPositionMode', fig_state.PaperPositionMode, ...
    'PaperSize', fig_state.PaperSize, 'PaperPosition', fig_state.PaperPosition);
if fig_state.HadISO
    setappdata(fig_par, 'IGW_ISO_PRESET', fig_state.OldPreset);
    setappdata(fig_par, 'IGW_ISO_CM', fig_state.OldCM);
    setappdata(fig_par, 'IGW_ISO_DEFAULT_DPI', fig_state.OldDPI);
elseif isappdata(fig_par, 'IGW_ISO_PRESET')
    rmappdata(fig_par, 'IGW_ISO_PRESET');
end
for k = 1:numel(ax_keep)
    if ishandle(ax_keep(k))
        set(ax_keep(k), 'Units', ax_units{k}, 'Position', ax_pos{k});
    end
end
for k = 1:numel(all_ch)
    if has_vis(k) && ishandle(all_ch(k))
        set(all_ch(k), 'Visible', vis_orig{k});
        if strcmpi(vis_orig{k}, 'on')
            ch_sub = findall(all_ch(k));
            for s = 1:numel(ch_sub)
                if isprop(ch_sub(s), 'Visible')
                    set(ch_sub(s), 'Visible', 'on');
                end
            end
        end
    end
end
end

function [objs, orig_sz] = scale_handles_fonts(root_handles, mult)
cand = [];
for k = 1:numel(root_handles)
    if ishandle(root_handles(k))
        cand = [cand; findall(root_handles(k))]; %#ok<AGROW>
    end
end
cand = unique(cand);
objs = [];
orig_sz = {};
for k = 1:numel(cand)
    h = cand(k);
    if isprop(h, 'FontSize')
        try
            fs = get(h, 'FontSize');
            if isnumeric(fs) && isscalar(fs) && isfinite(fs) && fs > 0
                objs(end + 1, 1)  = h; %#ok<AGROW>
                orig_sz{end + 1, 1} = fs; %#ok<AGROW>
                set(h, 'FontSize', min(14.5, fs * mult));
            end
        catch
        end
    end
end
end

function restore_handles_fonts(objs, orig_sz)
for k = 1:numel(objs)
    if ishandle(objs(k))
        try
            set(objs(k), 'FontSize', orig_sz{k});
        catch
        end
    end
end
end

function scale_handles_fonts_capped(root_handles, mult, max_pt)
cand = [];
for k = 1:numel(root_handles)
    if ishandle(root_handles(k))
        cand = [cand; findall(root_handles(k))]; %#ok<AGROW>
    end
end
cand = unique(cand);
for k = 1:numel(cand)
    h = cand(k);
    if isprop(h, 'FontSize')
        try
            fs = get(h, 'FontSize');
            if isnumeric(fs) && isscalar(fs) && isfinite(fs) && fs > 0
                set(h, 'FontSize', min(max_pt, fs * mult));
            end
        catch
        end
    end
end
end

function close_if_valid(fh)
if ~isempty(fh) && ishandle(fh)
    close(fh);
end
end
