function [Comp_Res, Comp_Tbl] = Build_Policy_Wellbeing_Comparison_Ledger(Params, SuiteSpecs, Opts)
%% BUILD_POLICY_WELLBEING_COMPARISON_LEDGER (TABLE 44C — SILO L1/L2 VS 18-DOMAIN & 5-REGION TOMOGRAPHY)
% File: src/ledgers/Build_Policy_Wellbeing_Comparison_Ledger.m
% Evaluates a suite of atomic commitments, reversals, supermodular pairs, and macro bundles
% through Project_Policy_To_Wellbeing (1+3+1 Five-Ring Bridge) and contrasts:
%   - Silo L1 (4-yr OBEGAL cash balance & rank)
%   - Silo L2 (25-yr fiscal/welfare PV, steady-state CE%, 2065 Debt/GDP delta, & rank)
%   - Epistemic Tier A (30 direct observables) vs Tier B (33 index projections) vs Tier C (13 NaN)
%   - 16 Stats NZ (No Data) dark-sensor illumination + NIWA telemetry noise inflation
%   - Exact 5-Plane additive goal-signed link decomposition (Asset, Time, Nature, Innovation, Resilience)
%   - 5-Region spatial incidence (Rural_North, Rural_South, Small, Large, Auckland) & 18-domain extremes.
%
% Hygiene & Epistemic Contracts:
%   - Read-only downstream observation: 0-ULP mutation of Params or core equilibrium.
%   - Zero magic numbers: default benchmark suite and thresholds come strictly from
%     nz_wellbeing_projection.yaml via Load_Wellbeing_Projection_Spec.

    if nargin < 1 || isempty(Params)
        Params_Work = Ensure_Workbench_Initialized();
    elseif ischar(Params) || isstring(Params)
        Params_Work = Configure_Model_Params(struct('Profile_ID', char(Params)));
    elseif ~isfield(Params, 'Pop_Weights_4') || ~isfield(Params, 'Profile_ID')
        Params_Work = Configure_Model_Params(Params);
    else
        Params_Work = Params;
    end
    if nargin < 2
        SuiteSpecs = {};
    end
    if nargin < 3 || isempty(Opts)
        Opts = struct();
    end

    prof_id   = char(Params_Work.Profile_ID);
    Spec      = Load_Wellbeing_Projection_Spec(prof_id);
    write_csv = logical(get_opt_comp(Opts, 'Write_CSV', false));

    [spec_list, tag_list, grp_list, syn_flags] = resolve_suite_specs(SuiteSpecs, Spec, Opts);
    B = numel(spec_list);
    if B < 1
        error('IGWelfare:EmptyComparisonSuite', ...
            'Build_Policy_Wellbeing_Comparison_Ledger requires at least 1 policy specification.');
    end

    Regions_5 = Spec.Spatial.Regions_5;
    Planes_5  = {'Asset', 'Time', 'Nature', 'Innovation', 'Resilience'};

    Policy_Out_Cell     = cell(B, 1);
    Bundle_Labels       = cell(B, 1);
    Mirage_Class        = cell(B, 1);
    Lead_Region         = cell(B, 1);
    Lag_Region          = cell(B, 1);
    Top_Gain_Domain     = cell(B, 1);
    Top_Loss_Domain     = cell(B, 1);

    L1_OBEGAL_4Yr       = zeros(B, 1);
    L2_PV25_Asset       = zeros(B, 1);
    L2_CE_Nat_Pct       = zeros(B, 1);
    L2_Debt2065_dpp     = zeros(B, 1);

    TierA_Improved      = zeros(B, 1);
    TierA_Worsened      = zeros(B, 1);
    TierA_Mean_dEta     = zeros(B, 1);
    TierB_Improved      = zeros(B, 1);
    TierB_Worsened      = zeros(B, 1);
    TierB_Mean_dEta     = zeros(B, 1);
    TierC_Null_N        = zeros(B, 1);
    TierC_All_NaN       = false(B, 1);

    Active63_Improved   = zeros(B, 1);
    Active63_Worsened   = zeros(B, 1);
    Active63_Mean_dEta  = zeros(B, 1);

    Dark_Improved       = zeros(B, 1);
    Dark_Worsened       = zeros(B, 1);
    Dark_Mean_dEta      = zeros(B, 1);
    Sigma_Obs_Rel_Pct   = zeros(B, 1);
    Sensor_Dark_Flag    = false(B, 1);

    Plane_Goal_Bx5      = zeros(B, 5);
    Region_Goal_5xB     = zeros(5, B);
    Spatial_Spread_dEta = zeros(B, 1);
    Spatial_MaxErr      = zeros(B, 1);
    DX_Nat_28xB         = zeros(Spec.N_Channels, B);
    Delta_Y_Nat_76xB    = nan(Spec.N_Indicators, B);
    Goal_dEta_Nat_76xB  = nan(Spec.N_Indicators, B);

    act_m   = ~Spec.Tier_C_Mask;
    hib_sgn = double(Spec.Higher_Is_Better) - double(~Spec.Higher_Is_Better);

    Domain_List = {};
    Domain_Goal_dEta_DxB = [];

    for b = 1:B
        b_opts = Opts;
        b_opts.Write_CSV = false;
        b_opts.Evaluate_Pair_Synergy = logical(syn_flags(b));

        R_b = Project_Policy_To_Wellbeing(Params_Work, spec_list{b}, b_opts);
        Policy_Out_Cell{b} = R_b;
        Bundle_Labels{b}   = R_b.Bundle_Label;

        if b == 1
            Domain_List          = R_b.Domain_Summary.Domain;
            Domain_Goal_dEta_DxB = zeros(numel(Domain_List), B);
        end

        SL = R_b.Silos;
        TA = R_b.Tier_Audit;
        DS = R_b.Domain_Summary;

        L1_OBEGAL_4Yr(b)   = SL.L1_OBEGAL_4Yr_BCurr;
        L2_PV25_Asset(b)   = SL.L2_PV25_Asset_BCurr;
        L2_CE_Nat_Pct(b)   = SL.L2_Implied_CE_Nat_Pct;
        L2_Debt2065_dpp(b) = SL.L2_Debt_2065_Delta_pp;

        TierA_Improved(b)  = TA.TierA_Improved;
        TierA_Worsened(b)  = TA.TierA_Worsened;
        TierA_Mean_dEta(b) = TA.TierA_Mean_Goal_dEta;
        TierB_Improved(b)  = TA.TierB_Improved;
        TierB_Worsened(b)  = TA.TierB_Worsened;
        TierB_Mean_dEta(b) = TA.TierB_Mean_Goal_dEta;
        TierC_Null_N(b)    = TA.TierC_Nullspace_N;
        TierC_All_NaN(b)   = TA.TierC_Strictly_NaN;

        Active63_Improved(b) = TA.N_Improved_Total;
        Active63_Worsened(b) = TA.N_Worsened_Total;

        d_eta_nat = R_b.Wellbeing_Nat.Delta_Eta(:, 1);
        g_nat_col = nan(Spec.N_Indicators, 1);
        g_nat_col(act_m)       = d_eta_nat(act_m) .* hib_sgn(act_m);
        Goal_dEta_Nat_76xB(:, b) = g_nat_col;
        Active63_Mean_dEta(b)  = mean(g_nat_col(act_m));

        Dark_Improved(b)     = TA.DarkSensors_Improved;
        Dark_Worsened(b)     = TA.DarkSensors_Worsened;
        Dark_Mean_dEta(b)    = TA.DarkSensors_Mean_Goal_dEta;
        Sigma_Obs_Rel_Pct(b) = R_b.Tomography.Nature.Sigma_Obs_Rel_Pct;
        Sensor_Dark_Flag(b)  = logical(SL.Mirages.Sensor_Darkening_Mirage);

        Plane_Goal_Bx5(b, :)    = TA.Goal_Signed_dEta_By_Plane_5;
        DX_Nat_28xB(:, b)       = R_b.Channels.DX_Tilde_Nat_28x1;
        Delta_Y_Nat_76xB(:, b)  = R_b.Wellbeing_Nat.Delta_Y(:, 1);
        Spatial_MaxErr(b)       = R_b.Wellbeing_Spatial.Err_5to4_To_National;

        d_eta_5 = R_b.Wellbeing_Spatial.Delta_Eta_5;
        reg_5   = mean(d_eta_5(act_m, :) .* hib_sgn(act_m), 1);
        Region_Goal_5xB(:, b) = reg_5(:);
        [max_r, i_max_r]      = max(reg_5);
        [min_r, i_min_r]      = min(reg_5);
        Spatial_Spread_dEta(b)= max_r - min_r;
        Lead_Region{b}        = Regions_5{i_max_r};
        Lag_Region{b}         = Regions_5{i_min_r};

        dom_g = DS.Mean_Goal_Signed_dEta_Nat;
        Domain_Goal_dEta_DxB(:, b) = dom_g;
        [max_d, i_max_d] = max(dom_g);
        [min_d, i_min_d] = min(dom_g);
        if max_d > 1e-12
            Top_Gain_Domain{b} = Domain_List{i_max_d};
        else
            Top_Gain_Domain{b} = 'None';
        end
        if min_d < -1e-12
            Top_Loss_Domain{b} = Domain_List{i_min_d};
        else
            Top_Loss_Domain{b} = 'None';
        end

        Mirage_Class{b} = classify_silo_wellbeing_regime(SL, Active63_Mean_dEta(b));
    end

    L1_Rank       = competition_rank_desc(L1_OBEGAL_4Yr);
    L2_Rank       = competition_rank_desc(L2_PV25_Asset);
    WB_TierA_Rank = competition_rank_desc(TierA_Mean_dEta);
    WB_Act63_Rank = competition_rank_desc(Active63_Mean_dEta);

    % Positive wedge => Silo L1 ranks policy worse than Tier A Wellbeing (Investment Blind-Spot);
    % Negative wedge => Silo L1 ranks policy better than Tier A Wellbeing (Austerity Mirage).
    L1_Minus_TierA_Rank = L1_Rank - WB_TierA_Rank;
    L2_Minus_TierA_Rank = L2_Rank - WB_TierA_Rank;

    Plane_Closure_MaxErr = max(abs(sum(Plane_Goal_Bx5, 2) - Active63_Mean_dEta));
    if Plane_Closure_MaxErr >= 1e-12
        error('IGWelfare:PlaneDecompositionMismatch', ...
            '5-plane goal-signed link sum deviated from Active63_Mean_dEta by %.3e.', Plane_Closure_MaxErr);
    end

    Comp_Tbl = struct( ...
        'Tag',                 {tag_list}, ...
        'Spec_Expr',           {spec_list}, ...
        'Group',               {grp_list}, ...
        'Bundle_Label',        {Bundle_Labels}, ...
        'L1_OBEGAL_4Yr_BCurr', L1_OBEGAL_4Yr, ...
        'L1_Rank',             L1_Rank, ...
        'L2_PV25_Asset_BCurr', L2_PV25_Asset, ...
        'L2_CE_Nat_Pct',       L2_CE_Nat_Pct, ...
        'L2_Debt2065_dpp',     L2_Debt2065_dpp, ...
        'L2_Rank',             L2_Rank, ...
        'TierA_Improved',      TierA_Improved, ...
        'TierA_Worsened',      TierA_Worsened, ...
        'TierA_Mean_Goal_dEta',TierA_Mean_dEta, ...
        'WB_TierA_Rank',       WB_TierA_Rank, ...
        'TierB_Improved',      TierB_Improved, ...
        'TierB_Worsened',      TierB_Worsened, ...
        'TierB_Mean_Goal_dEta',TierB_Mean_dEta, ...
        'TierC_Nullspace_N',   TierC_Null_N, ...
        'Active63_Improved',   Active63_Improved, ...
        'Active63_Worsened',   Active63_Worsened, ...
        'Active63_Mean_dEta',  Active63_Mean_dEta, ...
        'WB_Active63_Rank',    WB_Act63_Rank, ...
        'L1_Minus_TierA_Rank', L1_Minus_TierA_Rank, ...
        'L2_Minus_TierA_Rank', L2_Minus_TierA_Rank, ...
        'Mirage_Class',        {Mirage_Class}, ...
        'Dark16_Improved',     Dark_Improved, ...
        'Dark16_Worsened',     Dark_Worsened, ...
        'Dark16_Mean_dEta',    Dark_Mean_dEta, ...
        'Sigma_Obs_Rel_Pct',   Sigma_Obs_Rel_Pct, ...
        'Sensor_Dark_Flag',    Sensor_Dark_Flag, ...
        'dEta_Asset',          Plane_Goal_Bx5(:, 1), ...
        'dEta_Time',           Plane_Goal_Bx5(:, 2), ...
        'dEta_Nature',         Plane_Goal_Bx5(:, 3), ...
        'dEta_Innovation',     Plane_Goal_Bx5(:, 4), ...
        'dEta_Resilience',     Plane_Goal_Bx5(:, 5), ...
        'dEta_Rural_North',    Region_Goal_5xB(1, :)', ...
        'dEta_Rural_South',    Region_Goal_5xB(2, :)', ...
        'dEta_Small',          Region_Goal_5xB(3, :)', ...
        'dEta_Large',          Region_Goal_5xB(4, :)', ...
        'dEta_Primate',        Region_Goal_5xB(5, :)', ...
        'Spatial_Spread_dEta', Spatial_Spread_dEta, ...
        'Lead_Region',         {Lead_Region}, ...
        'Lag_Region',          {Lag_Region}, ...
        'Top_Gain_Domain',     {Top_Gain_Domain}, ...
        'Top_Loss_Domain',     {Top_Loss_Domain}, ...
        'Spatial_Rollup_Err',  Spatial_MaxErr);
    primate_col = ['dEta_', Regions_5{5}];
    Comp_Tbl.(primate_col) = Region_Goal_5xB(5, :)';

    csv_path = '';
    if write_csv
        out_dir_opt = char(get_opt_comp(Opts, 'OutputDir', ''));
        if isempty(out_dir_opt)
            out_dir = Resolve_IGW_OutputDir('', prof_id);
        else
            out_dir = out_dir_opt;
        end
        csv_path = fullfile(out_dir, sprintf('Table44C_Policy_Wellbeing_Vs_Silos_%s.csv', prof_id));
        write_comparison_csv(csv_path, Comp_Tbl, Regions_5{5});
    end

    Comp_Res = struct( ...
        'Profile_ID',            prof_id, ...
        'N_Policies',            B, ...
        'Spec',                  Spec, ...
        'Planes_5',              {Planes_5}, ...
        'Regions_5',             {Regions_5}, ...
        'Domains_18',            {Domain_List}, ...
        'Policy_Outputs',        {Policy_Out_Cell}, ...
        'Plane_Goal_dEta_Bx5',   Plane_Goal_Bx5, ...
        'Region_Goal_dEta_5xB',  Region_Goal_5xB, ...
        'Domain_Goal_dEta_18xB', Domain_Goal_dEta_DxB, ...
        'DX_Tilde_Nat_28xB',     DX_Nat_28xB, ...
        'Delta_Y_Nat_76xB',      Delta_Y_Nat_76xB, ...
        'Goal_dEta_Nat_76xB',    Goal_dEta_Nat_76xB, ...
        'Plane_Closure_MaxErr',  Plane_Closure_MaxErr, ...
        'All_TierC_Strictly_NaN',all(TierC_All_NaN), ...
        'Max_Spatial_Rollup_Err',max(Spatial_MaxErr), ...
        'CSV_Path',              csv_path);
end

%% ========================================================================
%  DECLARATIVE SUITE RESOLUTION, RANKING, & CSV SERIALIZATION HELPERS
%  ========================================================================
function [specs, tags, grps, syn_flags] = resolve_suite_specs(SuiteSpecs, Spec, Opts)
    if isempty(SuiteSpecs) || ((ischar(SuiteSpecs) || isstring(SuiteSpecs)) && strcmpi(strtrim(char(SuiteSpecs)), 'default_suite'))
        specs     = Spec.Comparison_Suite_Specs;
        tags      = Spec.Comparison_Suite_Tags;
        grps      = Spec.Comparison_Suite_Groups;
        syn_flags = Spec.Comparison_Suite_PairSyn;
        return;
    end

    if ischar(SuiteSpecs) || isstring(SuiteSpecs)
        SuiteSpecs = {char(SuiteSpecs)};
    end
    if ~iscell(SuiteSpecs)
        error('IGWelfare:InvalidSuiteSpecs', ...
            'SuiteSpecs must be empty, "default_suite", or a cell array of policy specs.');
    end

    B     = numel(SuiteSpecs);
    specs = reshape(SuiteSpecs, B, 1);
    if isfield(Opts, 'Tags') && iscell(Opts.Tags) && numel(Opts.Tags) == B
        tags = reshape(Opts.Tags, B, 1);
    else
        tags = cell(B, 1);
        for b = 1:B
            if ischar(specs{b}) || isstring(specs{b})
                tags{b} = regexprep(strtrim(char(specs{b})), '[^A-Za-z0-9_+-]', '_');
            else
                tags{b} = sprintf('Policy_%02d', b);
            end
        end
    end

    if isfield(Opts, 'Groups') && iscell(Opts.Groups) && numel(Opts.Groups) == B
        grps = reshape(Opts.Groups, B, 1);
    else
        grps = repmat({'Custom'}, B, 1);
    end

    if isfield(Opts, 'PairSynergyFlags') && numel(Opts.PairSynergyFlags) == B
        syn_flags = logical(Opts.PairSynergyFlags(:));
    else
        syn_flags = false(B, 1);
        for b = 1:B
            if ischar(specs{b}) || isstring(specs{b})
                toks = regexp(strtrim(char(specs{b})), '([+-]\s*[Cc]\d{1,2})', 'tokens');
                syn_flags(b) = (numel(toks) == 2);
            elseif iscell(specs{b}) && numel(specs{b}) == 2
                syn_flags(b) = true;
            end
        end
    end
end

function cls = classify_silo_wellbeing_regime(Silos, mean_goal_deta)
    if Silos.Mirages.Austerity_Wellbeing_Mirage
        cls = 'AUSTERITY_MIRAGE';
    elseif Silos.Mirages.Investment_Cash_BlindSpot
        cls = 'INVEST_BLINDSPOT';
    elseif mean_goal_deta > 1e-12
        cls = 'ALIGNED_POSITIVE';
    elseif mean_goal_deta < -1e-12
        cls = 'ALIGNED_NEGATIVE';
    else
        cls = 'BASELINE_NEUTRAL';
    end
end

function rnk = competition_rank_desc(x_col)
    B         = numel(x_col);
    [xs, ord] = sort(double(x_col(:)), 'descend');
    rnk       = zeros(B, 1);
    cur_r     = 1;
    for k = 1:B
        if k > 1 && abs(xs(k) - xs(k - 1)) > 1e-12
            cur_r = k;
        end
        rnk(ord(k)) = cur_r;
    end
end

function write_comparison_csv(csv_path, T, primate_id)
    fid = fopen(csv_path, 'w');
    if fid == -1
        error('IGWelfare:CSVWriteError', 'Unable to open "%s" for writing.', csv_path);
    end

    fprintf(fid, ['Tag,Spec_Expr,Group,Bundle_Label,', ...
        'L1_OBEGAL_4Yr_BCurr,L1_Rank,L2_PV25_Asset_BCurr,L2_CE_Nat_Pct,L2_Debt2065_dpp,L2_Rank,', ...
        'TierA_Improved,TierA_Worsened,TierA_Mean_Goal_dEta,WB_TierA_Rank,', ...
        'TierB_Improved,TierB_Worsened,TierB_Mean_Goal_dEta,TierC_Nullspace_N,', ...
        'Active63_Improved,Active63_Worsened,Active63_Mean_dEta,WB_Active63_Rank,', ...
        'L1_Minus_TierA_Rank,L2_Minus_TierA_Rank,Mirage_Class,', ...
        'Dark16_Improved,Dark16_Worsened,Dark16_Mean_dEta,Sigma_Obs_Rel_Pct,Sensor_Dark_Flag,', ...
        'dEta_Asset,dEta_Time,dEta_Nature,dEta_Innovation,dEta_Resilience,', ...
        'dEta_Rural_North,dEta_Rural_South,dEta_Small,dEta_Large,dEta_', primate_id, ',Spatial_Spread_dEta,', ...
        'Lead_Region,Lag_Region,Top_Gain_Domain,Top_Loss_Domain,Spatial_Rollup_Err\n']);

    B = numel(T.Tag);
    for b = 1:B
        sd_str = 'false';
        if T.Sensor_Dark_Flag(b)
            sd_str = 'true';
        end
        fprintf(fid, ['"%s","%s","%s","%s",', ...
            '%.6f,%d,%.6f,%.6f,%.6f,%d,', ...
            '%d,%d,%.6f,%d,', ...
            '%d,%d,%.6f,%d,', ...
            '%d,%d,%.6f,%d,', ...
            '%+d,%+d,"%s",', ...
            '%d,%d,%.6f,%.6f,%s,', ...
            '%.6f,%.6f,%.6f,%.6f,%.6f,', ...
            '%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,', ...
            '"%s","%s","%s","%s",%.3e\n'], ...
            T.Tag{b}, T.Spec_Expr{b}, T.Group{b}, T.Bundle_Label{b}, ...
            T.L1_OBEGAL_4Yr_BCurr(b), T.L1_Rank(b), T.L2_PV25_Asset_BCurr(b), T.L2_CE_Nat_Pct(b), T.L2_Debt2065_dpp(b), T.L2_Rank(b), ...
            T.TierA_Improved(b), T.TierA_Worsened(b), T.TierA_Mean_Goal_dEta(b), T.WB_TierA_Rank(b), ...
            T.TierB_Improved(b), T.TierB_Worsened(b), T.TierB_Mean_Goal_dEta(b), T.TierC_Nullspace_N(b), ...
            T.Active63_Improved(b), T.Active63_Worsened(b), T.Active63_Mean_dEta(b), T.WB_Active63_Rank(b), ...
            T.L1_Minus_TierA_Rank(b), T.L2_Minus_TierA_Rank(b), T.Mirage_Class{b}, ...
            T.Dark16_Improved(b), T.Dark16_Worsened(b), T.Dark16_Mean_dEta(b), T.Sigma_Obs_Rel_Pct(b), sd_str, ...
            T.dEta_Asset(b), T.dEta_Time(b), T.dEta_Nature(b), T.dEta_Innovation(b), T.dEta_Resilience(b), ...
            T.dEta_Rural_North(b), T.dEta_Rural_South(b), T.dEta_Small(b), T.dEta_Large(b), T.dEta_Primate(b), T.Spatial_Spread_dEta(b), ...
            T.Lead_Region{b}, T.Lag_Region{b}, T.Top_Gain_Domain{b}, T.Top_Loss_Domain{b}, T.Spatial_Rollup_Err(b));
    end
    fclose(fid);
end

function v = get_opt_comp(S, fld, def_v)
    if isstruct(S) && isfield(S, fld) && ~isempty(S.(fld))
        v = S.(fld);
    else
        v = def_v;
    end
end
