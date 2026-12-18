function varargout = igw_plot_phase_portrait(action, ax, varargin)
%% SHARED PHASE-SPACE & ATTITUDE-PORTRAIT GRAPHICS ENGINE (MATLAB HG2 + OCTAVE SAFE)
% File: src/utils/igw_plot_phase_portrait.m
% Action-dispatched, 100% vectorized geometry helpers for 2D/3D state-space portraits:
%   'quadrant_basins'    : Translucent 4-quadrant regime patches + dashed nullclines
%   'projection_rail_1d' : Bottom 1D cash/radar gimbal-lock strip + orthogonal drop-rays
%   'ribbon_2d'          : HG2 edge-interpolated time/progress ribbon (Octave line fallback)
%   'chevrons_2d'        : Aspect-normalized screen-true directional arrowheads (single patch)
%   'beacons_2d'         : Vectorized pchip milestone interpolation + white-cored beacons
%   'mongean_drop_3d'    : Orthographic 3D state pins + floor/rail projection curtains (Wave 2)
%   'boolean_cube_3d'    : Orthographic 2^3 = 8 ring-activation attitude lattice (Wave 2)

is_oct = (exist('OCTAVE_VERSION', 'builtin') ~= 0);

switch lower(strtrim(action))
    case 'quadrant_basins'
        % Args: (ax, xl, yl, x_null, y_null, Opts)
        xl     = varargin{1};
        yl     = varargin{2};
        x_null = varargin{3};
        y_null = varargin{4};
        Opts   = struct();
        if numel(varargin) >= 5 && isstruct(varargin{5}), Opts = varargin{5}; end

        c_q1 = get_opt_pp(Opts, 'ColorQ1', [0.89, 0.96, 0.99]);
        c_q2 = get_opt_pp(Opts, 'ColorQ2', [0.90, 0.98, 0.94]);
        c_q3 = get_opt_pp(Opts, 'ColorQ3', [0.98, 0.91, 0.91]);
        c_q4 = get_opt_pp(Opts, 'ColorQ4', [1.00, 0.95, 0.88]);
        fa   = get_opt_pp(Opts, 'FaceAlpha', 0.48);

        h = struct();
        if xl(2) > x_null && yl(2) > y_null
            h.Q1 = patch(ax, [x_null, xl(2), xl(2), x_null], [y_null, y_null, yl(2), yl(2)], ...
                c_q1, 'EdgeColor', 'none', 'FaceAlpha', fa, 'HandleVisibility', 'off');
        end
        if xl(1) < x_null && yl(2) > y_null
            h.Q2 = patch(ax, [xl(1), x_null, x_null, xl(1)], [y_null, y_null, yl(2), yl(2)], ...
                c_q2, 'EdgeColor', 'none', 'FaceAlpha', fa, 'HandleVisibility', 'off');
        end
        if xl(1) < x_null && yl(1) < y_null
            h.Q3 = patch(ax, [xl(1), x_null, x_null, xl(1)], [yl(1), yl(1), y_null, y_null], ...
                c_q3, 'EdgeColor', 'none', 'FaceAlpha', fa, 'HandleVisibility', 'off');
        end
        if xl(2) > x_null && yl(1) < y_null
            h.Q4 = patch(ax, [x_null, xl(2), xl(2), x_null], [yl(1), yl(1), y_null, y_null], ...
                c_q4, 'EdgeColor', 'none', 'FaceAlpha', fa, 'HandleVisibility', 'off');
        end

        h.XNull = plot(ax, [x_null, x_null], yl, 'k--', 'LineWidth', 1.15, 'HandleVisibility', 'off');
        h.YNull = plot(ax, xl, [y_null, y_null], 'k--', 'LineWidth', 1.15, 'HandleVisibility', 'off');
        varargout{1} = h;

    case 'projection_rail_1d'
        % Args: (ax, xl, y_rail, x_pts, y_pts, colors_Kx3, Opts)
        xl     = varargin{1};
        y_rail = varargin{2};
        x_pts  = varargin{3}(:);
        y_pts  = varargin{4}(:);
        cols   = varargin{5};
        Opts   = struct();
        if numel(varargin) >= 6 && isstruct(varargin{6}), Opts = varargin{6}; end

        band_h = get_opt_pp(Opts, 'BandHalfHeight', 4.0);
        lbl_tx = get_opt_pp(Opts, 'RailLabel', '1D Cash/OBEGAL Shadow (ker O Projection)');
        f_nm   = get_opt_pp(Opts, 'FontName', get(0, 'DefaultAxesFontName'));

        h = struct();
        h.Band = patch(ax, [xl(1), xl(2), xl(2), xl(1)], ...
            [y_rail - band_h, y_rail - band_h, y_rail + band_h, y_rail + band_h], ...
            [0.93, 0.94, 0.96], 'EdgeColor', [0.55, 0.60, 0.68], 'LineWidth', 0.8, ...
            'FaceAlpha', 0.88, 'HandleVisibility', 'off');
        h.Axis = plot(ax, xl, [y_rail, y_rail], '-', 'Color', [0.30, 0.35, 0.42], ...
            'LineWidth', 1.1, 'HandleVisibility', 'off');
        plot(ax, 0, y_rail, '+', 'MarkerSize', 7.0, 'Color', 'k', ...
            'LineWidth', 1.3, 'HandleVisibility', 'off');

        nP = numel(x_pts);
        if size(cols, 1) == 1 && nP > 1
            cols = repmat(cols, nP, 1);
        end
        % Vectorized disconnected drop-segments via NaN-separated column vectors:
        X_seg = [x_pts'; x_pts'; nan(1, nP)];
        Y_seg = [y_pts'; repmat(y_rail, 1, nP); nan(1, nP)];
        h.Rays = plot(ax, X_seg(:), Y_seg(:), ':', 'Color', [0.35, 0.38, 0.45], ...
            'LineWidth', 1.05, 'HandleVisibility', 'off');

        for k = 1:nP
            plot(ax, x_pts(k), y_rail, 'o', 'MarkerSize', 6.2, ...
                'MarkerFaceColor', cols(k, :), 'MarkerEdgeColor', 'w', ...
                'LineWidth', 1.1, 'HandleVisibility', 'off');
        end

        h.Label = text(ax, xl(1) + 0.015 * diff(xl), y_rail + 0.52 * band_h, lbl_tx, ...
            'Interpreter', 'none', 'FontName', f_nm, 'FontSize', 6.9, 'FontWeight', 'bold', ...
            'Color', [0.22, 0.26, 0.34], 'VerticalAlignment', 'bottom', 'Clipping', 'on');
        varargout{1} = h;

    case 'ribbon_2d'
        % Args: (ax, x_vec, y_vec, c_vec, cmap_Mx3, Opts)
        x_v  = varargin{1}(:);
        y_v  = varargin{2}(:);
        c_v  = varargin{3}(:);
        cmap = varargin{4};
        Opts = struct();
        if numel(varargin) >= 5 && isstruct(varargin{5}), Opts = varargin{5}; end

        lw   = get_opt_pp(Opts, 'LineWidth', 3.2);
        ea   = get_opt_pp(Opts, 'EdgeAlpha', 0.94);

        if ~is_oct && size(cmap, 1) >= 2 && numel(x_v) >= 2
            c_min = min(c_v);
            c_max = max(c_v);
            s_nrm = (c_v - c_min) / max(1e-12, c_max - c_min);
            s_grd = linspace(0.0, 1.0, size(cmap, 1))';
            rgb_n = [interp1(s_grd, cmap(:, 1), s_nrm, 'linear'), ...
                     interp1(s_grd, cmap(:, 2), s_nrm, 'linear'), ...
                     interp1(s_grd, cmap(:, 3), s_nrm, 'linear')];
            C_3d  = reshape([rgb_n, rgb_n], [numel(x_v), 2, 3]);
            hs    = surface(ax, [x_v, x_v], [y_v, y_v], zeros(numel(x_v), 2), C_3d, ...
                'FaceColor', 'none', 'EdgeColor', 'interp', 'LineWidth', lw, ...
                'HandleVisibility', 'off');
            if isprop(hs, 'EdgeAlpha')
                set(hs, 'EdgeAlpha', ea);
            end
            varargout{1} = hs;
        else
            col_mid = cmap(max(1, round(size(cmap, 1) * 0.65)), :);
            hl = plot(ax, x_v, y_v, '-', 'Color', col_mid, 'LineWidth', lw, ...
                'HandleVisibility', 'off');
            varargout{1} = hl;
        end

    case 'chevrons_2d'
        % Args: (ax, x_vec, y_vec, idx_vec, color_rgb, Opts)
        x_v  = varargin{1}(:);
        y_v  = varargin{2}(:);
        idx  = varargin{3}(:);
        col  = varargin{4};
        Opts = struct();
        if numel(varargin) >= 5 && isstruct(varargin{5}), Opts = varargin{5}; end

        N   = numel(x_v);
        idx = idx(idx >= 2 & idx <= N - 1);
        if isempty(idx)
            varargout{1} = [];
            return;
        end

        xl  = xlim(ax);
        yl  = ylim(ax);
        dxr = max(1e-12, diff(xl));
        dyr = max(1e-12, diff(yl));
        pos = get(ax, 'Position');
        asp = max(0.35, pos(3) / max(1e-6, pos(4)));

        % Tangent in screen-aspect-normalized coordinates (0 scalar loops):
        tx  = ((x_v(idx + 1) - x_v(idx - 1)) / dxr) * asp;
        ty  = (y_v(idx + 1) - y_v(idx - 1)) / dyr;
        nrm = max(1e-12, hypot(tx, ty));
        ux  = tx ./ nrm;
        uy  = ty ./ nrm;
        nx  = -uy;
        ny  =  ux;

        len_f = get_opt_pp(Opts, 'LengthFrac', 0.024);
        wid_f = get_opt_pp(Opts, 'HalfWidthFrac', 0.011);
        ec    = get_opt_pp(Opts, 'EdgeColor', 'w');
        fa    = get_opt_pp(Opts, 'FaceAlpha', 0.95);

        x0 = x_v(idx);
        y0 = y_v(idx);

        x_tip = x0 + (len_f * ux / asp) * dxr;
        y_tip = y0 + (len_f * uy)       * dyr;
        x_bl  = x0 + ((-0.55 * len_f * ux + wid_f * nx) / asp) * dxr;
        y_bl  = y0 + (-0.55 * len_f * uy + wid_f * ny)         * dyr;
        x_br  = x0 + ((-0.55 * len_f * ux - wid_f * nx) / asp) * dxr;
        y_br  = y0 + (-0.55 * len_f * uy - wid_f * ny)         * dyr;

        X_tri = [x_tip'; x_bl'; x_br'];
        Y_tri = [y_tip'; y_bl'; y_br'];
        hp    = patch(ax, X_tri, Y_tri, col, 'EdgeColor', ec, 'LineWidth', 0.65, ...
            'FaceAlpha', fa, 'HandleVisibility', 'off');
        varargout{1} = hp;

    case 'beacons_2d'
        % Args: (ax, t_vec, x_vec, y_vec, t_targets, color_rgb, Opts)
        t_v  = varargin{1}(:);
        x_v  = varargin{2}(:);
        y_v  = varargin{3}(:);
        t_q  = varargin{4}(:);
        col  = varargin{5};
        Opts = struct();
        if numel(varargin) >= 6 && isstruct(varargin{6}), Opts = varargin{6}; end

        x_q = interp1(t_v, x_v, t_q, 'pchip');
        y_q = interp1(t_v, y_v, t_q, 'pchip');

        msz   = get_opt_pp(Opts, 'MarkerSize', 6.8);
        mface = get_opt_pp(Opts, 'MarkerFaceColor', 'w');
        medge = get_opt_pp(Opts, 'MarkerEdgeColor', col);
        mshp  = get_opt_pp(Opts, 'Marker', 'o');

        hm = plot(ax, x_q, y_q, mshp, 'MarkerSize', msz, ...
            'MarkerFaceColor', mface, 'MarkerEdgeColor', medge, ...
            'LineWidth', 1.5, 'HandleVisibility', 'off');

        out = struct('Handle', hm, 'X', x_q, 'Y', y_q, 'T', t_q);
        varargout{1} = out;

    case 'mongean_drop_3d'
        % Args: (ax, x_v, y_v, z_v, y_rail, z_floor, colors_Kx3, Opts)
        x_v     = varargin{1}(:);
        y_v     = varargin{2}(:);
        z_v     = varargin{3}(:);
        y_rail  = varargin{4};
        z_floor = varargin{5};
        cols    = varargin{6};

        if ~is_oct
            camproj(ax, 'orthographic');
        end
        nP = numel(x_v);
        if size(cols, 1) == 1 && nP > 1
            cols = repmat(cols, nP, 1);
        end

        % Vertical drop lines from (x,y,z) -> floor (x,y,z_floor) -> 1D rail (x,y_rail,z_floor):
        X_seg = [x_v'; x_v'; x_v'; nan(1, nP)];
        Y_seg = [y_v'; y_v'; repmat(y_rail, 1, nP); nan(1, nP)];
        Z_seg = [z_v'; repmat(z_floor, 1, nP); repmat(z_floor, 1, nP); nan(1, nP)];

        h = struct();
        h.Rays = plot3(ax, X_seg(:), Y_seg(:), Z_seg(:), ':', ...
            'Color', [0.38, 0.42, 0.50], 'LineWidth', 1.1, 'HandleVisibility', 'off');
        for k = 1:nP
            plot3(ax, x_v(k), y_v(k), z_v(k), 'o', 'MarkerSize', 7.8, ...
                'MarkerFaceColor', cols(k, :), 'MarkerEdgeColor', 'w', ...
                'LineWidth', 1.2, 'HandleVisibility', 'off');
            plot3(ax, x_v(k), y_rail, z_floor, 's', 'MarkerSize', 6.2, ...
                'MarkerFaceColor', cols(k, :), 'MarkerEdgeColor', 'k', ...
                'LineWidth', 0.9, 'HandleVisibility', 'off');
        end
        varargout{1} = h;

    case 'boolean_cube_3d'
        % Args: (ax, masks_8x3, x_v, y_v, z_v, val_v, Opts)
        masks = varargin{1};
        x_v   = varargin{2}(:);
        y_v   = varargin{3}(:);
        z_v   = varargin{4}(:);
        val_v = varargin{5}(:);

        if ~is_oct
            camproj(ax, 'orthographic');
        end
        % Vectorized Hamming-distance-1 adjacency matrix across all 8 boolean vertices:
        D_ham = abs(masks(:, 1) - masks(:, 1)') + ...
                abs(masks(:, 2) - masks(:, 2)') + ...
                abs(masks(:, 3) - masks(:, 3)');
        [ii, jj] = find(triu(D_ham == 1, 1));
        nE = numel(ii);
        Xe = [x_v(ii)'; x_v(jj)'; nan(1, nE)];
        Ye = [y_v(ii)'; y_v(jj)'; nan(1, nE)];
        Ze = [z_v(ii)'; z_v(jj)'; nan(1, nE)];

        h = struct();
        h.Edges = plot3(ax, Xe(:), Ye(:), Ze(:), '-', 'Color', [0.68, 0.73, 0.80], ...
            'LineWidth', 1.25, 'HandleVisibility', 'off');
        h.Nodes = scatter3(ax, x_v, y_v, z_v, 72, val_v, 'filled', ...
            'MarkerEdgeColor', 'k', 'LineWidth', 1.0, 'HandleVisibility', 'off');
        varargout{1} = h;

    otherwise
        error('igw_plot_phase_portrait:UnknownAction', 'Unknown action: %s', action);
end
end

function v = get_opt_pp(S, fld, def_v)
    if isstruct(S) && isfield(S, fld) && ~isempty(S.(fld))
        v = S.(fld);
    else
        v = def_v;
    end
end
