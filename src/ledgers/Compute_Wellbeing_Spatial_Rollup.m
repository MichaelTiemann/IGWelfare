function [S_Res, S_Tbl] = Compute_Wellbeing_Spatial_Rollup(Profile_ID, State_Target, Opts)
% COMPUTE_WELLBEING_SPATIAL_ROLLUP Projects 1-col, 4-region, or 5-region IGWelfare
% states onto the 5 domestic regions and rolls up with exact population-weighted
% conservation to Rural, Urban, and National (Table 44B).
%
% Supports functorial 4 <-> 5 Rural disaggregation:
%   DX_5 = DX_4 * E_4to5 + (DX_4(:,1) .* nu_NS) * [w_RS|R, -w_RN|R, 0, 0, 0]
% satisfying (DX_5 * W_5to4) == DX_4 to machine precision (< 1e-15).

    if nargin < 1 || isempty(Profile_ID)
        error('IGWelfare:MissingProfileID', ...
            'Compute_Wellbeing_Spatial_Rollup requires a non-empty Profile_ID.');
    end
    if nargin < 2 || isempty(State_Target)
        State_Target = 'SS2_Canonical';
    end
    if nargin < 3 || isempty(Opts)
        Opts = struct();
    end

    write_csv = true;
    if isfield(Opts, 'Write_CSV') && ~isempty(Opts.Write_CSV)
        write_csv = logical(Opts.Write_CSV);
    end

    Spec = Load_Wellbeing_Projection_Spec(Profile_ID);
    Sp   = Spec.Spatial;
    N    = Spec.N_Indicators;
    M    = Spec.N_Channels;

    [DX_5, input_mode, regime_lbl] = resolve_spatial_dx5(Profile_ID, Spec, State_Target);
    if isfield(Opts, 'Regime_Label') && ~isempty(Opts.Regime_Label)
        regime_lbl = char(Opts.Regime_Label);
    end

    % 4-region rolled-up channel representation [Rural, Small, Large, <Primate>]
    DX_4      = DX_5 * Sp.W_5to4;
    DX_5_reproj = disaggregate_rural_4to5(Sp, DX_4);

    active_mask = ~Spec.Tier_C_Mask;
    m_id        = (Spec.Link_Code == 1) & active_mask;
    m_lg        = (Spec.Link_Code == 2) & active_mask;
    m_s10       = (Spec.Link_Code == 3) & active_mask;

    % Project 5 primitive regions in link space: [76 x 28] * [28 x 5]
    Delta_Eta_5 = nan(N, 5);
    Delta_Eta_5(active_mask, :) = Spec.P_Loadings(active_mask, :) * DX_5;
    Eta_5 = Sp.Eta_SS0_5 + Delta_Eta_5;

    Y_5 = nan(N, 5);
    Y_5(m_id,  :) = Eta_5(m_id, :);
    Y_5(m_lg,  :) = 1.0 ./ (1.0 + exp(-Eta_5(m_lg, :)));
    Y_5(m_s10, :) = 10.0 ./ (1.0 + exp(-Eta_5(m_s10, :)));

    % Single matrix-multiply conservation rollup onto [RN, RS, Small, Large, Akl, Rural, Urban, National]
    Y_8 = nan(N, 8);
    Y_8(active_mask, :) = Y_5(active_mask, :) * Sp.W_Rollup_5x8;
    Delta_Y_8 = Y_8 - Sp.Y_SS0_8;

    % Also verify 5 -> 4 -> National conservation path
    Y_4 = nan(N, 4);
    Y_4(active_mask, :) = Y_5(active_mask, :) * Sp.W_5to4;
    y_nat_via_4 = Y_4(active_mask, :) * Sp.Pop_Weights_4;

    % Scale-normalized conservation audit checks (1 ULP ~ 2.2e-16 across [0,1] shares and ~500-pt levels)
    rur_scale = max(1.0, abs(Y_8(active_mask, 6)));
    nat_scale = max(1.0, abs(Y_8(active_mask, 8)));
    err_rural = max(abs( ...
        (Sp.Rural_North_In_Rural * Y_8(active_mask, 1) + Sp.Rural_South_In_Rural * Y_8(active_mask, 2)) ...
        - Y_8(active_mask, 6)) ./ rur_scale);
    err_macro = max(abs( ...
        (Sp.Rural_Share * Y_8(active_mask, 6) + Sp.Urban_Share * Y_8(active_mask, 7)) ...
        - Y_8(active_mask, 8)) ./ nat_scale);
    err_5to4  = max(abs(y_nat_via_4 - Y_8(active_mask, 8)) ./ nat_scale);

    if max([err_rural, err_macro, err_5to4]) >= 1e-14
        error('IGWelfare:SpatialRollupConservationFailure', ...
            'Spatial rollup relative conservation residual %.3e exceeded 1e-14.', ...
            max([err_rural, err_macro, err_5to4]));
    end

    % Improvement audit across all [76 x 8] cells
    hib     = Spec.Higher_Is_Better;
    Imp_8   = nan(N, 8);
    dy_act  = Delta_Y_8(active_mask, :);
    hib_act = hib(active_mask);
    Imp_8(active_mask, :) = double( ...
        ( hib_act & (dy_act >  1e-12)) | ...
        (~hib_act & (dy_act < -1e-12)));

    S_Tbl = struct();
    S_Tbl.ID              = Spec.ID;
    S_Tbl.Domain          = Spec.Domain;
    S_Tbl.Indicator       = Spec.Name;
    S_Tbl.Tier             = Spec.Tier;
    S_Tbl.Official_HasData = Spec.Official_HasData;
    S_Tbl.StatsNZ_HasData  = Spec.StatsNZ_HasData;
    S_Tbl.Unit             = Spec.Unit;
    S_Tbl.Rollup_Labels_8 = Sp.Rollup_Labels_8;
    S_Tbl.Y_SS0_8         = Sp.Y_SS0_8;
    S_Tbl.Y_Target_8      = Y_8;
    S_Tbl.Delta_Y_8       = Delta_Y_8;

    csv_path = '';
    if write_csv
        if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
            out_dir = char(Opts.OutputDir);
        else
            out_dir = Resolve_IGW_OutputDir('', char(Profile_ID));
        end
        csv_path = fullfile(out_dir, sprintf('Table44B_%s_Wellbeing_Regional_Rollup_%s.csv', Spec.Country_Code, char(Profile_ID)));
        write_spatial_csv(csv_path, S_Tbl, Spec.Agency_Data_Column);
    end

    S_Res = struct();
    S_Res.Profile_ID             = char(Profile_ID);
    S_Res.Resolved_Profile_ID    = Spec.Resolved_Profile_ID;
    S_Res.Regime_Label           = regime_lbl;
    S_Res.Input_Mode             = input_mode;
    S_Res.Spec                   = Spec;
    S_Res.DX_5                   = DX_5;
    S_Res.DX_4                   = DX_4;
    S_Res.DX_5_From_4            = DX_5_reproj;
    S_Res.Eta_5                  = Eta_5;
    S_Res.Delta_Eta_5            = Delta_Eta_5;
    S_Res.Y_SS0_8                = Sp.Y_SS0_8;
    S_Res.Y_4                    = Y_4;
    S_Res.Y_5                    = Y_5;
    S_Res.Y_8                    = Y_8;
    S_Res.Delta_Y_8              = Delta_Y_8;
    S_Res.Improved_8             = Imp_8;
    S_Res.Err_Rural_Split        = err_rural;
    S_Res.Err_Rural_Urban_Macro  = err_macro;
    S_Res.Err_5to4_To_National   = err_5to4;
    S_Res.SS0_National_MaxErr    = Sp.SS0_Rollup_MaxErr;
    S_Res.CSV_Path               = csv_path;
end

function [DX_5, mode_str, regime_lbl] = resolve_spatial_dx5(Profile_ID, Spec, State_Target)
    M  = Spec.N_Channels;
    Sp = Spec.Spatial;

    if ischar(State_Target)
        regime_lbl = State_Target;
        [W_Nat, ~] = Compute_Wellbeing_Projection_Ledger(Profile_ID, [], State_Target, struct('Write_CSV', false));
        DX_5     = W_Nat.dx_tilde(:, 1) .* Sp.SS2_Gain_28x5;
        mode_str = 'Canonical_1to5';
        return;
    end

    if isnumeric(State_Target)
        if size(State_Target, 1) ~= M
            error('IGWelfare:InvalidChannelDimension', ...
                'Numeric State_Target must have %d rows, got %d.', M, size(State_Target, 1));
        end
        K = size(State_Target, 2);
        if K == 1
            DX_5     = double(State_Target) .* Sp.SS2_Gain_28x5;
            mode_str = 'National_1to5';
        elseif K == 4
            DX_5     = disaggregate_rural_4to5(Sp, double(State_Target));
            mode_str = 'FourRegion_4to5';
        elseif K == 5
            DX_5     = double(State_Target);
            mode_str = 'FiveRegion_Direct';
        else
            error('IGWelfare:InvalidSpatialColumns', ...
                'Numeric State_Target must have 1 (National), 4 (Rural..Akl), or 5 (RN..Akl) columns; got %d.', K);
        end
        regime_lbl = mode_str;
        return;
    end

    error('IGWelfare:UnsupportedSpatialInput', ...
        'State_Target must be a canonical regime tag or a [28 x 1], [28 x 4], or [28 x 5] matrix.');
end

function DX_5 = disaggregate_rural_4to5(Sp, DX_4)
    wedge_row = [Sp.Rural_South_In_Rural, -Sp.Rural_North_In_Rural, 0.0, 0.0, 0.0];
    DX_5      = (DX_4 * Sp.E_4to5) + ((DX_4(:, 1) .* Sp.NS_Rural_Wedge_28) * wedge_row);
end

function write_spatial_csv(csv_path, S_Tbl, agency_col)
    fid = fopen(csv_path, 'w');
    if fid == -1
        error('IGWelfare:CSVWriteError', 'Unable to open "%s" for writing.', csv_path);
    end

    primate_lbl = S_Tbl.Rollup_Labels_8{5};
    fprintf(fid, ['ID,Domain,Indicator,Tier,', agency_col, ',Unit,', ...
        'SS0_National,Target_Rural_North,Target_Rural_South,Target_Small,Target_Large,Target_', primate_lbl, ',', ...
        'Target_Rural,Target_Urban,Target_National,Delta_Rural,Delta_Urban,Delta_National\n']);

    N = numel(S_Tbl.ID);
    for r = 1:N
        has_str = 'false';
        if S_Tbl.StatsNZ_HasData(r)
            has_str = 'true';
        end
        Y = S_Tbl.Y_Target_8(r, :);
        D = S_Tbl.Delta_Y_8(r, :);
        fprintf(fid, ['"%s","%s","%s","%s",%s,"%s",', ...
            '%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n'], ...
            S_Tbl.ID{r}, S_Tbl.Domain{r}, S_Tbl.Indicator{r}, S_Tbl.Tier{r}, has_str, S_Tbl.Unit{r}, ...
            fmt_val(S_Tbl.Y_SS0_8(r, 8)), ...
            fmt_val(Y(1)), fmt_val(Y(2)), fmt_val(Y(3)), fmt_val(Y(4)), fmt_val(Y(5)), ...
            fmt_val(Y(6)), fmt_val(Y(7)), fmt_val(Y(8)), ...
            fmt_val(D(6)), fmt_val(D(7)), fmt_val(D(8)));
    end
    fclose(fid);
end

function s = fmt_val(x)
    if isnan(x)
        s = 'NA';
    else
        s = sprintf('%.6f', x);
    end
end
