function [W_Res, W_Tbl] = Compute_Wellbeing_Projection_Ledger(Profile_ID, State_SS0, State_Target, Opts)
% COMPUTE_WELLBEING_PROJECTION_LEDGER Projects solved 5-plane IGWelfare states onto
% Stats NZ's 76 Nga Tutohu Aotearoa wellbeing indicators (Table 44).
%
% Implements the observation operator H(u_t) in native CPU double precision:
%   g(Y_t) = g(y_SS0) + P * dx_tilde_t
% where g(.) is identity, logit, or scale10 ([0, 10] scaled logit), and Tier C
% observation-nullspace indicators (ker H) are masked to NaN rather than
% collapsed onto synthetic shadow dollars.
%
% Inputs:
%   Profile_ID   - Jurisdiction profile ID (e.g. 'NZ_Dunedin1972', 'NZ_GUiNZ2009')
%   State_SS0    - [] (when State_Target already holds normalized dx_tilde or a
%                  canonical regime tag), [28 x K] numeric baseline, or channel struct
%   State_Target - 'SS2_Canonical' (default), 'SS1_Canonical', 'SS0_Baseline',
%                  [28 x K] numeric matrix, or struct of channel values / .dx_tilde
%   Opts         - Optional struct:
%                    .Write_CSV             (logical, default true)
%                    .Regime_Label          (char, default inferred from State_Target)
%                    .Inputs_Are_Raw_Levels (logical, default false)
%                    .CSV_Column_Index      (scalar col index in 1..K for CSV export, default 1)
%
% Outputs:
%   W_Res        - Full diagnostic struct (matrices, 5-plane decomposition, audit metrics)
%   W_Tbl        - Cross-platform column-oriented table struct exported to Table 44 CSV

    if nargin < 1 || isempty(Profile_ID)
        error('IGWelfare:MissingProfileID', ...
            'Compute_Wellbeing_Projection_Ledger requires a non-empty Profile_ID.');
    end
    if nargin < 2
        State_SS0 = [];
    end
    if nargin < 3 || isempty(State_Target)
        State_Target = 'SS2_Canonical';
    end
    if nargin < 4 || isempty(Opts)
        Opts = struct();
    end

    write_csv = true;
    if isfield(Opts, 'Write_CSV') && ~isempty(Opts.Write_CSV)
        write_csv = logical(Opts.Write_CSV);
    end
    raw_levels = false;
    if isfield(Opts, 'Inputs_Are_Raw_Levels') && ~isempty(Opts.Inputs_Are_Raw_Levels)
        raw_levels = logical(Opts.Inputs_Are_Raw_Levels);
    end
    csv_col = 1;
    if isfield(Opts, 'CSV_Column_Index') && ~isempty(Opts.CSV_Column_Index)
        csv_col = double(Opts.CSV_Column_Index);
    end

    Spec = Load_Wellbeing_Projection_Spec(Profile_ID);
    N    = Spec.N_Indicators;
    M    = Spec.N_Channels;

    [dx_tilde, regime_lbl] = resolve_dx_tilde(Spec, State_SS0, State_Target, raw_levels);
    if isfield(Opts, 'Regime_Label') && ~isempty(Opts.Regime_Label)
        regime_lbl = char(Opts.Regime_Label);
    end

    K = size(dx_tilde, 2);
    if csv_col < 1 || csv_col > K || floor(csv_col) ~= csv_col
        error('IGWelfare:InvalidColumnIndex', ...
            'Opts.CSV_Column_Index (%g) out of bounds for K = %d columns.', csv_col, K);
    end

    % 1. Vectorized forward link transform g(y_SS0) on active Tier A & Tier B rows
    active_mask = ~Spec.Tier_C_Mask;
    m_id        = (Spec.Link_Code == 1) & active_mask;
    m_lg        = (Spec.Link_Code == 2) & active_mask;
    m_s10       = (Spec.Link_Code == 3) & active_mask;

    y0    = Spec.SS0_Baseline;
    eta_0 = nan(N, 1);
    eta_0(m_id)  = y0(m_id);
    eta_0(m_lg)  = log(y0(m_lg) ./ (1.0 - y0(m_lg)));
    eta_0(m_s10) = log((y0(m_s10) / 10.0) ./ (1.0 - y0(m_s10) / 10.0));

    % 2. Verify SS0 zero-perturbation round-trip invariance (< 1e-12)
    y0_check = invert_link_vectorized(eta_0, m_id, m_lg, m_s10, Spec.Tier_C_Mask);
    ss0_max_err = max(abs(y0_check(active_mask) - y0(active_mask)));
    if ss0_max_err >= 1e-12
        error('IGWelfare:SS0InvarianceFailure', ...
            'SS0 link/inverse-link round-trip error %.3e exceeded 1e-12.', ss0_max_err);
    end

    % 3. Single matrix-multiply projection across all K columns: [76 x 28] * [28 x K]
    P         = Spec.P_Loadings;
    Delta_Eta = P * dx_tilde;
    Delta_Eta(Spec.Tier_C_Mask, :) = NaN;

    Eta_Target = eta_0 + Delta_Eta;
    Y_Target   = invert_link_vectorized(Eta_Target, m_id, m_lg, m_s10, Spec.Tier_C_Mask);
    Delta_Y    = Y_Target - y0;
    Delta_Y(Spec.Tier_C_Mask, :) = NaN;

    % 4. Exact 5-plane additive decomposition in link space for selected column csv_col
    Planes_5 = {'Asset', 'Time', 'Nature', 'Innovation', 'Resilience'};
    [~, ch_plane_idx] = ismember(Spec.Channel_Plane_28, Planes_5);
    Plane_Part_28x5   = double(ch_plane_idx == (1:5));                  % [28 x 5]
    DX_By_Plane_28x5  = dx_tilde(:, csv_col) .* Plane_Part_28x5;        % [28 x 5]
    Delta_Eta_Plane   = P * DX_By_Plane_28x5;                           % [76 x 5]
    Delta_Eta_Plane(Spec.Tier_C_Mask, :) = NaN;

    % 5. Directional welfare improvement audit on selected column
    dy_col   = Delta_Y(:, csv_col);
    hib      = Spec.Higher_Is_Better;
    imp_vec  = nan(N, 1);
    imp_vec(active_mask) = double( ...
        ( hib(active_mask) & (dy_col(active_mask) >  1e-12)) | ...
        (~hib(active_mask) & (dy_col(active_mask) < -1e-12)));

    % 6. Assemble cross-platform table struct & export CSV if requested
    W_Tbl = struct();
    W_Tbl.ID               = Spec.ID;
    W_Tbl.Domain           = Spec.Domain;
    W_Tbl.Indicator        = Spec.Name;
    W_Tbl.Tier             = Spec.Tier;
    W_Tbl.StatsNZ_HasData  = Spec.StatsNZ_HasData;
    W_Tbl.Link_Fn          = Spec.Link_Fn;
    W_Tbl.Unit             = Spec.Unit;
    W_Tbl.SS0_Baseline     = y0;
    W_Tbl.Target_Projected = Y_Target(:, csv_col);
    W_Tbl.Delta            = dy_col;
    W_Tbl.Higher_Is_Better = hib;
    W_Tbl.Improved_Flag    = imp_vec;
    W_Tbl.Primary_Plane    = Spec.Primary_Plane;
    W_Tbl.Source_Anchor    = Spec.Source_Anchor;

    csv_path = '';
    if write_csv
        if isfield(Opts, 'OutputDir') && ~isempty(Opts.OutputDir)
            out_dir = char(Opts.OutputDir);
        else
            out_dir = Resolve_IGW_OutputDir('', char(Profile_ID));
        end
        csv_path = fullfile(out_dir, sprintf('Table44_NZ_Wellbeing_Projection_%s.csv', char(Profile_ID)));
        write_wellbeing_csv(csv_path, W_Tbl, Delta_Eta_Plane);
    end

    W_Res = struct();
    W_Res.Profile_ID             = char(Profile_ID);
    W_Res.Resolved_Profile_ID    = Spec.Resolved_Profile_ID;
    W_Res.Regime_Label           = regime_lbl;
    W_Res.Spec                   = Spec;
    W_Res.Planes_5               = Planes_5;
    W_Res.dx_tilde               = dx_tilde;
    W_Res.Eta_SS0                = eta_0;
    W_Res.Eta_Target             = Eta_Target;
    W_Res.Delta_Eta              = Delta_Eta;
    W_Res.Delta_Eta_By_Plane_76x5 = Delta_Eta_Plane;
    W_Res.Y_SS0                  = y0;
    W_Res.Y_Target               = Y_Target;
    W_Res.Delta_Y                = Delta_Y;
    W_Res.SS0_RoundTrip_MaxErr   = ss0_max_err;
    W_Res.N_Active               = sum(active_mask);
    W_Res.N_Nullspace            = sum(Spec.Tier_C_Mask);
    W_Res.N_NoData_Illuminated   = sum((~Spec.StatsNZ_HasData) & active_mask);
    W_Res.N_Improved             = sum(imp_vec(active_mask) == 1.0);
    W_Res.CSV_Path               = csv_path;
end

function Y = invert_link_vectorized(Eta, m_id, m_lg, m_s10, tier_c_mask)
    [N, K] = size(Eta);
    Y = nan(N, K);
    Y(m_id,  :) = Eta(m_id, :);
    Y(m_lg,  :) = 1.0 ./ (1.0 + exp(-Eta(m_lg, :)));
    Y(m_s10, :) = 10.0 ./ (1.0 + exp(-Eta(m_s10, :)));
    Y(tier_c_mask, :) = NaN;
end

function [dx_tilde, regime_lbl] = resolve_dx_tilde(Spec, State_SS0, State_Target, raw_levels)
    M = Spec.N_Channels;
    scales_28 = canonical_channel_scales_28();

    if ischar(State_Target)
        regime_lbl = State_Target;
        dx_tilde   = build_canonical_regime_dx(Spec, State_Target);
        return;
    end

    if isnumeric(State_Target)
        if size(State_Target, 1) ~= M
            error('IGWelfare:InvalidChannelDimension', ...
                'Numeric State_Target must have %d rows, got %d.', M, size(State_Target, 1));
        end
        if isempty(State_SS0)
            dx_tilde = double(State_Target);
        else
            if ~isnumeric(State_SS0) || ~isequal(size(State_SS0), size(State_Target))
                error('IGWelfare:StateDimensionMismatch', ...
                    'Numeric State_SS0 must match State_Target dimensions [%d x %d].', ...
                    size(State_Target, 1), size(State_Target, 2));
            end
            raw_diff = double(State_Target) - double(State_SS0);
            if raw_levels
                dx_tilde = raw_diff ./ scales_28;
            else
                dx_tilde = raw_diff;
            end
        end
        regime_lbl = 'Custom_Matrix';
        return;
    end

    if isstruct(State_Target)
        regime_lbl = 'Custom_Struct';
        if isfield(State_Target, 'Regime_Label') && ~isempty(State_Target.Regime_Label)
            regime_lbl = char(State_Target.Regime_Label);
        end
        if isfield(State_Target, 'dx_tilde')
            dx1 = double(State_Target.dx_tilde);
            if size(dx1, 1) ~= M
                error('IGWelfare:InvalidChannelDimension', ...
                    'State_Target.dx_tilde must have %d rows.', M);
            end
            if isstruct(State_SS0) && isfield(State_SS0, 'dx_tilde')
                dx_tilde = dx1 - double(State_SS0.dx_tilde);
            else
                dx_tilde = dx1;
            end
            return;
        end

        % Assemble [28 x K] from named channel fields (omitted channels default to 0)
        ch_keys = Spec.Source_Channels_28;
        K = 1;
        for m = 1:M
            ck = ch_keys{m};
            if isfield(State_Target, ck)
                K = max(K, numel(State_Target.(ck)));
            end
        end
        dx_tilde = zeros(M, K);
        has_ss0_struct = isstruct(State_SS0);
        for m = 1:M
            ck = ch_keys{m};
            if isfield(State_Target, ck)
                v1 = reshape(double(State_Target.(ck)), 1, []);
                if has_ss0_struct && isfield(State_SS0, ck)
                    v0   = reshape(double(State_SS0.(ck)), 1, []);
                    diff = v1 - v0;
                    if raw_levels
                        dx_tilde(m, :) = diff ./ scales_28(m);
                    else
                        dx_tilde(m, :) = diff;
                    end
                else
                    dx_tilde(m, :) = v1;
                end
            end
        end
        return;
    end

    error('IGWelfare:UnsupportedStateInput', ...
        'State_Target must be a regime tag, [28 x K] numeric array, or channel struct.');
end

function dx = build_canonical_regime_dx(Spec, tag)
    % Solved steady-state normalized perturbations anchored to GLOSSARY.md SS1 & SS2 ledgers:
    % (+20.19% CE, DEP-17 9.5%->2.0%, Q_Akl -10.5%, UAGC 4.88%->0.13%, +319.7 kFTE jobs,
    % Sector 4B backlog 60%->15.6%, expected weather/cascade shock cost 2.34%->0.76% GDP/yr).
    ss2_vec = [ ...
         1.01;   %  1. ce_welfare_pct        (+20.19% CE / 20% scale)
         0.95;   %  2. y_hh_median_real      (real disposable income lift)
        -0.80;   %  3. gini_disp             (post-LVT / PAYE-cut compression)
         0.90;   %  4. net_worth_median      (Youth Capital Grant + homeownership)
        -1.35;   %  5. dep17_hardship_share  (Gate 1 Node 1 severe hardship compression)
        -1.15;   %  6. ahc_squeeze_share     (Gate 1 Node 2 AHC rent/rates relief)
        -0.85;   %  7. q_housing_to_inc      (urban house-price-to-income cooling)
        -1.20;   %  8. uagc_q1_ahc_share     (4.88% -> 0.13% Q1/retiree UAGC retirement)
         0.95;   %  9. waring_unpaid_fte     (Atkinson-Waring volunteer & care expansion)
         1.00;   % 10. kuia_care_dividend    (Age-64 NZ Super +8.1% caregiving release)
         0.75;   % 11. leisure_hrs_wk        (net time-budget relief)
        -0.85;   % 12. work_life_strain      (dual-earner & Sector 4A burnout reduction)
         0.90;   % 13. parent_enrichment_hrs (First-2,000-Days parental time headroom)
         1.05;   % 14. exergy_clean_share    (32% -> 78%+ clean end-use exergy, e_N=0.88)
        -1.00;   % 15. fossil_import_mult    (NZD 19.5B -> 5.5B/yr oil import compression)
         0.85;   % 16. s2_basin_slack        (S_2 catchment & freshwater absorptive slack)
        -0.95;   % 17. h7_eco_deferral       (scheduled Taiao / Treaty transition closure)
        -1.30;   % 18. h_struggling_share    (h1-h2 launch 22.0% -> 1.5%)
         1.20;   % 19. h_thriving_share      (h6-h7 capability 23.5% -> 65.0%)
         1.10;   % 20. ece_gate1_yield       (G_ece,1 0.045 -> 0.130 universal wraparound)
         1.10;   % 21. mentoring_gate2_yield (G_ece,2 >98.5% Tuakana-Teina fidelity)
         1.15;   % 22. zh_builder_share      (z_h builders 6.9% -> 52.9%, +319.7 kFTE)
         1.00;   % 23. joiner_civic_index    (NZD 500 Joiner Passport, 6 Civic Pillars)
         1.05;   % 24. s1_trunk_integrity    (Sector 4B backlog 60.0% -> 15.6%)
         0.95;   % 25. s3_clinical_slack     (~65k Sector 4A crisis-to-prevention release)
         1.00;   % 26. s5_balance_headroom   (Core Crown Debt 42% -> 21-22% GDP)
        -1.20;   % 27. exit12_child_distress (Exit 1 OT & Exit 2 CAMHS >75% compression)
        -1.05];  % 28. exit4_acc_ocl_rate    (Exit 4 & ACC OCL release)

    if numel(ss2_vec) ~= Spec.N_Channels
        error('IGWelfare:CanonicalSizeMismatch', 'Canonical SS2 vector must have 28 elements.');
    end

    if strcmp(tag, 'SS0_Baseline')
        dx = zeros(Spec.N_Channels, 1);
    elseif strcmp(tag, 'SS1_Canonical')
        dx = 0.55 * ss2_vec;
    elseif strcmp(tag, 'SS2_Canonical')
        dx = ss2_vec;
    else
        error('IGWelfare:UnknownRegimeTag', ...
            'Unrecognized canonical regime tag "%s" (expected SS0_Baseline, SS1_Canonical, or SS2_Canonical).', tag);
    end
end

function s = canonical_channel_scales_28()
    % Reference natural-unit denominators mapping raw deltas (x_1 - x_0) into dx_tilde
    s = [ ...
        20.0;   %  1. ce_welfare_pct (pp CE)
        25.0;   %  2. y_hh_median_real (kNZD)
        0.05;   %  3. gini_disp (Gini pts)
        100.0;  %  4. net_worth_median (kNZD)
        0.06;   %  5. dep17_hardship_share (share)
        0.10;   %  6. ahc_squeeze_share (share)
        1.50;   %  7. q_housing_to_inc (multiple)
        0.04;   %  8. uagc_q1_ahc_share (share AHC)
        25.0;   %  9. waring_unpaid_fte (kFTE)
        0.08;   % 10. kuia_care_dividend (share)
        4.00;   % 11. leisure_hrs_wk (hrs/wk)
        0.10;   % 12. work_life_strain (share)
        3.00;   % 13. parent_enrichment_hrs (hrs/wk)
        0.45;   % 14. exergy_clean_share (share)
        0.70;   % 15. fossil_import_mult (multiplier)
        0.40;   % 16. s2_basin_slack (normalized slack)
        0.40;   % 17. h7_eco_deferral (deferral index)
        0.16;   % 18. h_struggling_share (share)
        0.35;   % 19. h_thriving_share (share)
        0.08;   % 20. ece_gate1_yield (G_ece,1 units)
        0.08;   % 21. mentoring_gate2_yield (G_ece,2 units)
        0.40;   % 22. zh_builder_share (share)
        1.00;   % 23. joiner_civic_index (index)
        0.42;   % 24. s1_trunk_integrity (backlog share reduction)
        0.35;   % 25. s3_clinical_slack (normalized slack)
        0.20;   % 26. s5_balance_headroom (Debt/GDP share)
        0.55;   % 27. exit12_child_distress (hazard share)
        0.50];  % 28. exit4_acc_ocl_rate (hazard share)
end

function write_wellbeing_csv(csv_path, W_Tbl, Delta_Eta_Plane)
    fid = fopen(csv_path, 'w');
    if fid == -1
        error('IGWelfare:CSVWriteError', 'Unable to open "%s" for writing.', csv_path);
    end

    fprintf(fid, ['ID,Domain,Indicator,Tier,StatsNZ_HasData,Link_Fn,Unit,', ...
        'SS0_Baseline,Target_Projected,Delta,Higher_Is_Better,Improved_Flag,', ...
        'Primary_Plane,dEta_Asset,dEta_Time,dEta_Nature,dEta_Innovation,dEta_Resilience,', ...
        'Source_Anchor\n']);

    N = numel(W_Tbl.ID);
    for r = 1:N
        has_str = 'false';
        if W_Tbl.StatsNZ_HasData(r)
            has_str = 'true';
        end
        hib_str = 'false';
        if W_Tbl.Higher_Is_Better(r)
            hib_str = 'true';
        end

        fprintf(fid, '"%s","%s","%s","%s",%s,"%s","%s",%s,%s,%s,%s,%s,"%s",%s,%s,%s,%s,%s,"%s"\n', ...
            W_Tbl.ID{r}, ...
            W_Tbl.Domain{r}, ...
            W_Tbl.Indicator{r}, ...
            W_Tbl.Tier{r}, ...
            has_str, ...
            W_Tbl.Link_Fn{r}, ...
            W_Tbl.Unit{r}, ...
            fmt_num_or_na(W_Tbl.SS0_Baseline(r)), ...
            fmt_num_or_na(W_Tbl.Target_Projected(r)), ...
            fmt_num_or_na(W_Tbl.Delta(r)), ...
            hib_str, ...
            fmt_int_or_na(W_Tbl.Improved_Flag(r)), ...
            W_Tbl.Primary_Plane{r}, ...
            fmt_num_or_na(Delta_Eta_Plane(r, 1)), ...
            fmt_num_or_na(Delta_Eta_Plane(r, 2)), ...
            fmt_num_or_na(Delta_Eta_Plane(r, 3)), ...
            fmt_num_or_na(Delta_Eta_Plane(r, 4)), ...
            fmt_num_or_na(Delta_Eta_Plane(r, 5)), ...
            W_Tbl.Source_Anchor{r});
    end
    fclose(fid);
end

function s = fmt_num_or_na(x)
    if isnan(x)
        s = 'NA';
    else
        s = sprintf('%.6f', x);
    end
end

function s = fmt_int_or_na(x)
    if isnan(x)
        s = 'NA';
    else
        s = sprintf('%d', round(x));
    end
end
