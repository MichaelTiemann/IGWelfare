function Spec = Load_Wellbeing_Projection_Spec(Profile_ID)
% LOAD_WELLBEING_PROJECTION_SPEC Loads and validates the 76-indicator wellbeing projection YAML.
%
% Walks the profile's Inherits_From chain (e.g. NZ_GUiNZ2009 -> NZ_Dunedin1972,
% and FI_FBC1987 <-> FI_Peruskoulu1967 twin resolution) to locate
% profiles/<Resolved_ID>/wellbeing/<country>_wellbeing_projection.yaml, parses
% the 28 canonical IGWelfare source channels, 76 wellbeing indicators, and
% 5-region spatial topology (Rural_North, Rural_South, Small, Large, <Primate>),
% pre-assembles the [76 x 28] block-sparse CPU double loading matrix P_Loadings,
% and pre-solves Newton-centered regional SS0 baselines so 5-region outcomes roll
% up to national SS0_Baseline to < 1e-14.

    if nargin < 1 || isempty(Profile_ID)
        error('IGWelfare:MissingProfileID', ...
            'Load_Wellbeing_Projection_Spec requires a non-empty Profile_ID.');
    end

    req_id    = char(Profile_ID);
    repo_root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    if ~isempty(regexp(req_id, '\.ya?ml$', 'once')) && isfile(req_id)
        yaml_path        = req_id;
        resolved_id      = 'TEMP_YAML_SPEC';
        primate_expected = '';
    else
        [yaml_path, resolved_id] = resolve_wellbeing_yaml_path(repo_root, req_id);
        primate_expected         = resolve_profile_primate_region(repo_root, resolved_id);
    end

    persistent wb_spec_keys wb_spec_vals
    if isempty(wb_spec_keys)
        wb_spec_keys = {};
        wb_spec_vals = {};
    end
    d_yaml    = dir(yaml_path);
    cache_key = sprintf('%s|%s|%s|%.12f|%d', req_id, yaml_path, primate_expected, d_yaml(1).datenum, d_yaml(1).bytes);
    hit_idx   = find(strcmp(wb_spec_keys, cache_key), 1);
    if ~isempty(hit_idx)
        Spec = wb_spec_vals{hit_idx};
        return;
    end

    raw_txt = fileread(yaml_path);
    lines   = regexp(raw_txt, '\r\n|\n|\r', 'split');

    schema_ver   = '';
    framework    = '';
    country_code = '';
    agency_label = '';
    agency_col   = '';
    ch_keys      = {};
    ch_planes    = {};
    ch_ss2_dir   = [];
    ch_units     = {};
    ch_scales    = [];
    ch_ss1_dx    = [];
    ch_ss2_dx    = [];
    ind_cells    = {};
    reg_ids      = {};
    reg_groups   = {};
    reg_pop      = [];
    sp_keys      = {};
    raw_x0       = [];
    raw_gain     = [];
    bridge_cfg    = struct();
    bridge_src    = struct();
    alias_keys    = {};
    alias_targets = {};
    suite_specs   = {};
    suite_tags    = {};
    suite_groups  = {};
    suite_syn     = false(0, 1);
    sat_cells     = {};
    ge_fb_cfg        = struct();
    ge_fb_src        = struct();
    section    = '';
    cur_ind    = struct();
    in_ind     = false;

    for i = 1:numel(lines)
        raw_line  = lines{i};
        trim_line = strtrim(raw_line);
        if isempty(trim_line) || strncmp(trim_line, '#', 1)
            continue;
        end

        is_top = (raw_line(1) ~= ' ') && (raw_line(1) ~= char(9));
        if is_top
            if in_ind
                ind_cells{end + 1, 1} = cur_ind; %#ok<AGROW>
                in_ind = false;
            end
            [k, v] = split_key_val(trim_line);
            if strcmp(k, 'Schema_Version')
                schema_ver = parse_scalar_token(v);
                section = '';
            elseif strcmp(k, 'Framework')
                framework = parse_scalar_token(v);
                section = '';
            elseif strcmp(k, 'Country_Code')
                country_code = char(parse_scalar_token(v));
                section = '';
            elseif strcmp(k, 'Official_Agency_Label')
                agency_label = char(parse_scalar_token(v));
                section = '';
            elseif strcmp(k, 'Agency_Data_Column')
                agency_col = char(parse_scalar_token(v));
                section = '';
            elseif strcmp(k, 'Source_Channels_28')
                section = 'channels';
            elseif strcmp(k, 'Indicators')
                section = 'indicators';
            elseif strcmp(k, 'Spatial_Regions_5')
                section = 'spatial_regions';
            elseif strcmp(k, 'Channel_Spatial_28')
                section = 'channel_spatial';
            elseif strcmp(k, 'Policy_Bridge_Config')
                section = 'bridge_config';
            elseif strcmp(k, 'Policy_Shorthand_Aliases')
                section = 'shorthand_aliases';
            elseif strcmp(k, 'Comparison_Benchmark_Suite')
                section = 'comparison_suite';
            elseif strcmp(k, 'Downstream_Satellites_3')
                section = 'satellites';
            elseif strcmp(k, 'Spatial_GE_Feedback_Config')
                section = 'ge_feedback_config';
            else
                error('IGWelfare:InvalidWellbeingSpec', ...
                    'Unknown top-level YAML key "%s" in %s.', k, yaml_path);
            end
            continue;
        end

        if strcmp(section, 'channels')
            if ~strncmp(trim_line, '-', 1)
                error('IGWelfare:InvalidWellbeingSpec', ...
                    'Expected list entry under Source_Channels_28 at line %d.', i);
            end
            m = parse_flow_map(strtrim(trim_line(2:end)), yaml_path, i);
            req_ch_fields = {'key', 'plane', 'ss2_dir', 'unit', 'scale', 'ss1_dx', 'ss2_dx'};
            for qf = 1:numel(req_ch_fields)
                if ~isfield(m, req_ch_fields{qf})
                    error('IGWelfare:InvalidWellbeingSpec', ...
                        'Source_Channels_28 entry at line %d of %s missing required key "%s".', ...
                        i, yaml_path, req_ch_fields{qf});
                end
            end
            ch_keys{end + 1, 1}    = m.key; %#ok<AGROW>
            ch_planes{end + 1, 1}  = m.plane; %#ok<AGROW>
            ch_ss2_dir(end + 1, 1) = double(m.ss2_dir); %#ok<AGROW>
            ch_units{end + 1, 1}   = m.unit; %#ok<AGROW>
            ch_scales(end + 1, 1)  = double(m.scale); %#ok<AGROW>
            ch_ss1_dx(end + 1, 1)  = double(m.ss1_dx); %#ok<AGROW>
            ch_ss2_dx(end + 1, 1)  = double(m.ss2_dx); %#ok<AGROW>
        elseif strcmp(section, 'indicators')
            if strncmp(trim_line, '- ', 2)
                if in_ind
                    ind_cells{end + 1, 1} = cur_ind; %#ok<AGROW>
                end
                cur_ind = struct();
                in_ind  = true;
                [k, v]  = split_key_val(strtrim(trim_line(3:end)));
                cur_ind.(k) = parse_value_token(v, yaml_path, i);
            else
                if ~in_ind
                    error('IGWelfare:InvalidWellbeingSpec', ...
                        'Orphan indicator field at line %d of %s.', i, yaml_path);
                end
                [k, v] = split_key_val(trim_line);
                cur_ind.(k) = parse_value_token(v, yaml_path, i);
            end
        elseif strcmp(section, 'spatial_regions')
            if ~strncmp(trim_line, '-', 1)
                error('IGWelfare:InvalidWellbeingSpec', ...
                    'Expected list entry under Spatial_Regions_5 at line %d.', i);
            end
            m = parse_flow_map(strtrim(trim_line(2:end)), yaml_path, i);
            reg_ids{end + 1, 1}    = m.id; %#ok<AGROW>
            reg_groups{end + 1, 1} = m.macro_group; %#ok<AGROW>
            reg_pop(end + 1, 1)    = double(m.pop_share); %#ok<AGROW>
        elseif strcmp(section, 'channel_spatial')
            if ~strncmp(trim_line, '-', 1)
                error('IGWelfare:InvalidWellbeingSpec', ...
                    'Expected list entry under Channel_Spatial_28 at line %d.', i);
            end
            m = parse_flow_map(strtrim(trim_line(2:end)), yaml_path, i);
            [pr0_val, prg_val] = extract_primate_spatial_pair(m, yaml_path, i);
            sp_keys{end + 1, 1}     = m.key; %#ok<AGROW>
            raw_x0(end + 1, 1:5)    = double([m.rn0, m.rs0, m.sm0, m.lg0, pr0_val]); %#ok<AGROW>
            raw_gain(end + 1, 1:5)  = double([m.rng, m.rsg, m.smg, m.lgg, prg_val]); %#ok<AGROW>
        elseif strcmp(section, 'bridge_config')
            if ~strncmp(trim_line, '-', 1)
                error('IGWelfare:InvalidWellbeingSpec', ...
                    'Expected list entry under Policy_Bridge_Config at line %d.', i);
            end
            m = parse_flow_map(strtrim(trim_line(2:end)), yaml_path, i);
            if ~isfield(m, 'key') || ~isfield(m, 'val') || ~isfield(m, 'source')
                error('IGWelfare:InvalidWellbeingSpec', ...
                    'Policy_Bridge_Config entry at line %d of %s requires key, val, and source.', i, yaml_path);
            end
            bval = double(m.val);
            if ~isfinite(bval)
                error('IGWelfare:InvalidWellbeingSpec', ...
                    'Policy_Bridge_Config "%s" must be finite in %s.', m.key, yaml_path);
            end
            bridge_cfg.(m.key) = bval;
            bridge_src.(m.key) = m.source;
        elseif strcmp(section, 'shorthand_aliases')
            if ~strncmp(trim_line, '-', 1)
                error('IGWelfare:InvalidWellbeingSpec', ...
                    'Expected list entry under Policy_Shorthand_Aliases at line %d.', i);
            end
            m = parse_flow_map(strtrim(trim_line(2:end)), yaml_path, i);
            if ~isfield(m, 'alias') || ~isfield(m, 'target')
                error('IGWelfare:InvalidWellbeingSpec', ...
                    'Policy_Shorthand_Aliases entry at line %d of %s requires alias and target.', i, yaml_path);
            end
            alias_keys{end + 1, 1}    = char(m.alias); %#ok<AGROW>
            alias_targets{end + 1, 1} = char(m.target); %#ok<AGROW>
        elseif strcmp(section, 'comparison_suite')
            if ~strncmp(trim_line, '-', 1)
                error('IGWelfare:InvalidWellbeingSpec', ...
                    'Expected list entry under Comparison_Benchmark_Suite at line %d.', i);
            end
            m = parse_flow_map(strtrim(trim_line(2:end)), yaml_path, i);
            if ~isfield(m, 'spec') || ~isfield(m, 'tag') || ~isfield(m, 'group') || ~isfield(m, 'pair_synergy')
                error('IGWelfare:InvalidWellbeingSpec', ...
                    'Comparison_Benchmark_Suite entry at line %d of %s requires spec, tag, group, and pair_synergy.', i, yaml_path);
            end
            suite_specs{end + 1, 1}  = char(m.spec); %#ok<AGROW>
            suite_tags{end + 1, 1}   = char(m.tag); %#ok<AGROW>
            suite_groups{end + 1, 1} = char(m.group); %#ok<AGROW>
            suite_syn(end + 1, 1)    = logical(m.pair_synergy); %#ok<AGROW>
        elseif strcmp(section, 'satellites')
            if ~strncmp(trim_line, '-', 1)
                error('IGWelfare:InvalidWellbeingSpec', ...
                    'Expected list entry under Downstream_Satellites_3 at line %d.', i);
            end
            m = parse_flow_map(strtrim(trim_line(2:end)), yaml_path, i);
            [sat_pr0, sat_prg] = extract_primate_spatial_pair(m, yaml_path, i);
            m.pr0_resolved = double(sat_pr0);
            m.prg_resolved = double(sat_prg);
            sat_cells{end + 1, 1} = m; %#ok<AGROW>
        elseif strcmp(section, 'ge_feedback_config')
            if ~strncmp(trim_line, '-', 1)
                error('IGWelfare:InvalidGEFeedbackSpec', ...
                    'Expected list entry under Spatial_GE_Feedback_Config at line %d.', i);
            end
            m = parse_flow_map(strtrim(trim_line(2:end)), yaml_path, i);
            if ~isfield(m, 'key') || ~isfield(m, 'val') || ~isfield(m, 'source')
                error('IGWelfare:InvalidGEFeedbackSpec', ...
                    'Spatial_GE_Feedback_Config entry at line %d of %s requires key, val, and source.', i, yaml_path);
            end
            gval = double(m.val);
            if ~isfinite(gval)
                error('IGWelfare:InvalidGEFeedbackSpec', ...
                    'Spatial_GE_Feedback_Config "%s" must be finite in %s.', m.key, yaml_path);
            end
            ge_fb_cfg.(m.key) = gval;
            ge_fb_src.(m.key) = char(m.source);
        end
    end
    if in_ind
        ind_cells{end + 1, 1} = cur_ind;
    end

    if isempty(country_code)
        country_code = infer_country_code(resolved_id);
    end
    if isempty(agency_label)
        if strcmpi(country_code, 'NZ')
            agency_label = 'Stats NZ';
        elseif strcmpi(country_code, 'FI')
            agency_label = 'Tilastokeskus / THL / SYKE';
        else
            agency_label = sprintf('Official (%s)', country_code);
        end
    end
    if isempty(agency_col)
        if strcmpi(country_code, 'NZ')
            agency_col = 'StatsNZ_HasData';
        else
            agency_col = 'Official_HasData';
        end
    end

    M = numel(ch_keys);
    N = numel(ind_cells);
    if M ~= 28 || numel(unique(ch_keys)) ~= 28
        error('IGWelfare:InvalidWellbeingSpec', ...
            'Expected 28 unique Source_Channels_28, found %d.', M);
    end
    if any(~isfinite(ch_scales) | (ch_scales <= 0.0))
        error('IGWelfare:InvalidWellbeingSpec', ...
            'All Source_Channels_28 scale values in %s must be finite and strictly positive.', yaml_path);
    end
    if any(~ismember(ch_ss2_dir, [-1, 1]))
        error('IGWelfare:InvalidWellbeingSpec', ...
            'All Source_Channels_28 ss2_dir values in %s must be -1 or +1.', yaml_path);
    end
    if any(~isfinite(ch_ss1_dx)) || any(~isfinite(ch_ss2_dx)) || ...
       any(sign(ch_ss1_dx) ~= ch_ss2_dir) || any(sign(ch_ss2_dx) ~= ch_ss2_dir)
        error('IGWelfare:InvalidWellbeingSpec', ...
            'All Source_Channels_28 ss1_dx and ss2_dx benchmarks must match ss2_dir polarity in %s.', yaml_path);
    end
    if N ~= 76
        error('IGWelfare:InvalidWellbeingSpec', ...
            'Expected 76 indicators in %s, found %d.', yaml_path, N);
    end

    ID               = cell(N, 1);
    Domain           = cell(N, 1);
    Name             = cell(N, 1);
    Tier             = cell(N, 1);
    Official_HasData = false(N, 1);
    Link_Fn          = cell(N, 1);
    Unit             = cell(N, 1);
    Higher_Is_Better = false(N, 1);
    Primary_Plane    = cell(N, 1);
    SS0_Baseline     = nan(N, 1);
    P_Loadings       = zeros(N, M);
    Source_Anchor    = cell(N, 1);

    for r = 1:N
        rec = ind_cells{r};
        ID{r}               = rec.id;
        Domain{r}           = rec.domain;
        Name{r}             = rec.name;
        Tier{r}             = rec.spec.tier;
        Official_HasData(r) = extract_agency_has_data(rec.spec, ID{r}, yaml_path);
        Link_Fn{r}          = rec.spec.link_fn;
        Unit{r}             = rec.spec.unit;
        Higher_Is_Better(r) = logical(rec.spec.higher_is_better);
        Primary_Plane{r}    = rec.spec.primary_plane;
        SS0_Baseline(r)     = double(rec.spec.ss0_baseline);
        Source_Anchor{r}    = rec.source_anchor;

        ld_fields = fieldnames(rec.loadings);
        for f = 1:numel(ld_fields)
            fk = ld_fields{f};
            [tf, col_idx] = ismember(fk, ch_keys);
            if ~tf
                error('IGWelfare:UnknownWellbeingChannel', ...
                    'Indicator %s references unknown channel "%s".', ID{r}, fk);
            end
            P_Loadings(r, col_idx) = double(rec.loadings.(fk));
        end
    end
    StatsNZ_HasData = Official_HasData;

    if numel(unique(ID)) ~= N
        error('IGWelfare:InvalidWellbeingSpec', 'Duplicate indicator IDs in %s.', yaml_path);
    end

    Tier_A_Mask = strcmp(Tier, 'A');
    Tier_B_Mask = strcmp(Tier, 'B');
    Tier_C_Mask = strcmp(Tier, 'C');
    if any(~(Tier_A_Mask | Tier_B_Mask | Tier_C_Mask))
        error('IGWelfare:InvalidWellbeingSpec', 'All indicator tiers must be A, B, or C.');
    end

    m_ident = strcmp(Link_Fn, 'identity');
    m_logit = strcmp(Link_Fn, 'logit');
    m_sc10  = strcmp(Link_Fn, 'scale10');
    if any(~(m_ident | m_logit | m_sc10))
        error('IGWelfare:InvalidWellbeingSpec', 'Unsupported link_fn encountered.');
    end
    Link_Code = 1 * m_ident + 2 * m_logit + 3 * m_sc10;

    valid_planes = {'Asset', 'Time', 'Nature', 'Innovation', 'Resilience', 'Nullspace'};
    if any(~ismember(Primary_Plane, valid_planes))
        error('IGWelfare:InvalidWellbeingSpec', 'Invalid primary_plane value encountered.');
    end

    if any(~isnan(SS0_Baseline(Tier_C_Mask))) || any(any(P_Loadings(Tier_C_Mask, :) ~= 0))
        error('IGWelfare:ShadowPriceViolation', ...
            'Tier C nullspace indicators must have ss0_baseline=null and empty loadings.');
    end

    active_mask = ~Tier_C_Mask;
    if any(isnan(SS0_Baseline(active_mask))) || any(~any(P_Loadings(active_mask, :) ~= 0, 2))
        error('IGWelfare:InvalidWellbeingSpec', ...
            'All Tier A and Tier B indicators require finite ss0_baseline and non-empty loadings.');
    end
    if any(active_mask & m_logit & (SS0_Baseline <= 0.0 | SS0_Baseline >= 1.0))
        error('IGWelfare:InvalidWellbeingSpec', ...
            'Active logit indicators require ss0_baseline strictly in (0, 1).');
    end
    if any(active_mask & m_sc10 & (SS0_Baseline <= 0.0 | SS0_Baseline >= 10.0))
        error('IGWelfare:InvalidWellbeingSpec', ...
            'Active scale10 indicators require ss0_baseline strictly in (0, 10).');
    end

    % Validate & pre-assemble 5-region spatial operators (5 <-> 4 <-> 8 conservation)
    if isempty(primate_expected) && numel(reg_ids) == 5
        primate_expected = reg_ids{5};
    end
    expected_reg5    = {'Rural_North'; 'Rural_South'; 'Small'; 'Large'; primate_expected};
    expected_groups5 = {'Rural'; 'Rural'; 'Urban'; 'Urban'; 'Urban'};
    if numel(reg_ids) ~= 5 || ~isequal(reg_ids, expected_reg5) || ...
       ~isequal(reg_groups, expected_groups5) || abs(sum(reg_pop) - 1.0) > 1e-9
        error('IGWelfare:InvalidSpatialSpec', ...
            'Spatial_Regions_5 must match canonical 5 regions [Rural_North, Rural_South, Small, Large, %s] summing to 1.0.', ...
            primate_expected);
    end
    if numel(sp_keys) ~= M || ~isequal(sp_keys, ch_keys) || any(raw_gain(:) <= 0.0)
        error('IGWelfare:InvalidSpatialSpec', ...
            'Channel_Spatial_28 must align 1-to-1 with Source_Channels_28 with positive SS2 gains.');
    end
    primate_id = reg_ids{5};

    w_5       = reg_pop(:) / sum(reg_pop);
    w_rural   = w_5(1) + w_5(2);
    w_rn_in_r = w_5(1) / w_rural;
    w_rs_in_r = 1.0 - w_rn_in_r;
    w_urban   = 1.0 - w_rural;
    w_u_cond  = w_5(3:5) / sum(w_5(3:5));
    w_u_cond(3) = 1.0 - w_u_cond(1) - w_u_cond(2);
    w_nat     = [w_rural * w_rn_in_r; w_rural * w_rs_in_r; w_urban * w_u_cond];
    w_4       = [w_rural; w_urban * w_u_cond];

    W_5to4 = [ ...
        w_rn_in_r, 0.0, 0.0, 0.0; ...
        w_rs_in_r, 0.0, 0.0, 0.0; ...
        0.0,       1.0, 0.0, 0.0; ...
        0.0,       0.0, 1.0, 0.0; ...
        0.0,       0.0, 0.0, 1.0];

    E_4to5 = [ ...
        1.0, 1.0, 0.0, 0.0, 0.0; ...
        0.0, 0.0, 1.0, 0.0, 0.0; ...
        0.0, 0.0, 0.0, 1.0, 0.0; ...
        0.0, 0.0, 0.0, 0.0, 1.0];

    W_Rollup_5x8 = [ ...
        eye(5), ...
        [w_rn_in_r; w_rs_in_r; 0.0; 0.0; 0.0], ...
        [0.0; 0.0; w_u_cond], ...
        w_nat];

    X0_Shift_28x5 = raw_x0 - (raw_x0 * w_nat);
    SS2_Gain_28x5 = raw_gain ./ (raw_gain * w_nat);
    g_rural_28    = w_rn_in_r * SS2_Gain_28x5(:, 1) + w_rs_in_r * SS2_Gain_28x5(:, 2);
    NS_Wedge_28   = (SS2_Gain_28x5(:, 1) - SS2_Gain_28x5(:, 2)) ./ g_rural_28;

    % Solve exact Newton Jensen-centering c_jensen so Y_SS0_5 * w_nat == SS0_Baseline (< 1e-14)
    m_id_a  = m_ident & active_mask;
    m_lg_a  = m_logit & active_mask;
    m_s10_a = m_sc10  & active_mask;
    nl_mask = m_lg_a | m_s10_a;

    eta_0 = nan(N, 1);
    eta_0(m_id_a)  = SS0_Baseline(m_id_a);
    eta_0(m_lg_a)  = log(SS0_Baseline(m_lg_a) ./ (1.0 - SS0_Baseline(m_lg_a)));
    eta_0(m_s10_a) = log((SS0_Baseline(m_s10_a) / 10.0) ./ (1.0 - SS0_Baseline(m_s10_a) / 10.0));

    S_76x5   = nan(N, 5);
    S_76x5(active_mask, :) = P_Loadings(active_mask, :) * X0_Shift_28x5;
    c_jensen = zeros(N, 1);

    for it = 1:12
        Eta_5_try = (eta_0 - c_jensen) + S_76x5;
        Y_5_try   = nan(N, 5);
        Y_5_try(m_id_a,  :) = Eta_5_try(m_id_a, :);
        Y_5_try(m_lg_a,  :) = 1.0 ./ (1.0 + exp(-Eta_5_try(m_lg_a, :)));
        Y_5_try(m_s10_a, :) = 10.0 ./ (1.0 + exp(-Eta_5_try(m_s10_a, :)));

        y0_scale = max(1.0, abs(SS0_Baseline(active_mask)));
        res_vec  = (Y_5_try(active_mask, :) * w_nat) - SS0_Baseline(active_mask);
        if max(abs(res_vec) ./ y0_scale) < 1e-15
            break;
        end
        res_full = zeros(N, 1);
        res_full(active_mask) = res_vec;

        dY_dc = zeros(N, 5);
        dY_dc(m_lg_a,  :) = -Y_5_try(m_lg_a, :) .* (1.0 - Y_5_try(m_lg_a, :));
        dY_dc(m_s10_a, :) = -Y_5_try(m_s10_a, :) .* (1.0 - Y_5_try(m_s10_a, :) / 10.0);
        df_dc = dY_dc * w_nat;
        c_jensen(nl_mask) = c_jensen(nl_mask) - res_full(nl_mask) ./ df_dc(nl_mask);
    end

    Eta_SS0_5 = (eta_0 - c_jensen) + S_76x5;
    Eta_SS0_5(Tier_C_Mask, :) = NaN;
    Y_SS0_5 = nan(N, 5);
    Y_SS0_5(m_id_a,  :) = Eta_SS0_5(m_id_a, :);
    Y_SS0_5(m_lg_a,  :) = 1.0 ./ (1.0 + exp(-Eta_SS0_5(m_lg_a, :)));
    Y_SS0_5(m_s10_a, :) = 10.0 ./ (1.0 + exp(-Eta_SS0_5(m_s10_a, :)));

    Y_SS0_8 = nan(N, 8);
    Y_SS0_8(active_mask, :) = Y_SS0_5(active_mask, :) * W_Rollup_5x8;
    y0_scale        = max(1.0, abs(SS0_Baseline(active_mask)));
    ss0_spatial_err = max(abs(Y_SS0_8(active_mask, 8) - SS0_Baseline(active_mask)) ./ y0_scale);
    if ss0_spatial_err >= 1e-14
        error('IGWelfare:SpatialSS0ConservationFailure', ...
            'Regional SS0 relative rollup residual %.3e exceeded 1e-14.', ss0_spatial_err);
    end

    Spatial = struct();
    Spatial.Primate_Region_ID    = primate_id;
    Spatial.Regions_5            = reg_ids;
    Spatial.Macro_Groups_5       = reg_groups;
    Spatial.Regions_4            = {'Rural'; 'Small'; 'Large'; primate_id};
    Spatial.Rollup_Labels_8      = {'Rural_North'; 'Rural_South'; 'Small'; 'Large'; primate_id; 'Rural'; 'Urban'; 'National'};
    Spatial.Pop_Weights_5        = w_nat;
    Spatial.Pop_Weights_4        = w_4;
    Spatial.Rural_Share          = w_rural;
    Spatial.Urban_Share          = w_urban;
    Spatial.Rural_North_In_Rural = w_rn_in_r;
    Spatial.Rural_South_In_Rural = w_rs_in_r;
    Spatial.W_5to4               = W_5to4;
    Spatial.E_4to5               = E_4to5;
    Spatial.W_Rollup_5x8         = W_Rollup_5x8;
    Spatial.X0_Shift_28x5        = X0_Shift_28x5;
    Spatial.SS2_Gain_28x5        = SS2_Gain_28x5;
    Spatial.NS_Rural_Wedge_28    = NS_Wedge_28;
    Spatial.Jensen_Center_76     = c_jensen;
    Spatial.Eta_SS0_5            = Eta_SS0_5;
    Spatial.Y_SS0_5              = Y_SS0_5;
    Spatial.Y_SS0_8              = Y_SS0_8;
    Spatial.SS0_Rollup_MaxErr    = ss0_spatial_err;

    Spec = struct();
    Spec.Schema_Version        = schema_ver;
    Spec.Framework             = framework;
    Spec.Country_Code          = country_code;
    Spec.Official_Agency_Label = agency_label;
    Spec.Agency_Data_Column    = agency_col;
    Spec.Requested_Profile_ID  = req_id;
    Spec.Resolved_Profile_ID   = resolved_id;
    Spec.YAML_Path             = yaml_path;
    Spec.N_Channels            = M;
    Spec.N_Indicators          = N;
    Spec.Source_Channels_28    = ch_keys;
    Spec.Channel_Plane_28      = ch_planes;
    Spec.Channel_SS2_Dir_28    = ch_ss2_dir;
    Spec.Channel_Unit_28       = ch_units;
    Spec.Channel_Scale_28      = ch_scales;
    Spec.SS1_Canonical_DX_28   = ch_ss1_dx;
    Spec.SS2_Canonical_DX_28   = ch_ss2_dx;
    Spec.ID                    = ID;
    Spec.Domain                = Domain;
    Spec.Name                  = Name;
    Spec.Tier                  = Tier;
    Spec.Tier_A_Mask           = Tier_A_Mask;
    Spec.Tier_B_Mask           = Tier_B_Mask;
    Spec.Tier_C_Mask           = Tier_C_Mask;
    Spec.Official_HasData      = Official_HasData;
    Spec.StatsNZ_HasData       = StatsNZ_HasData;
    Spec.Link_Fn               = Link_Fn;
    Spec.Link_Code             = Link_Code;
    Spec.Unit                  = Unit;
    Spec.Higher_Is_Better      = Higher_Is_Better;
    Spec.Primary_Plane         = Primary_Plane;
    Spec.SS0_Baseline          = SS0_Baseline;
    Spec.P_Loadings            = P_Loadings;
    Spec.Source_Anchor         = Source_Anchor;
    Spec.Spatial               = Spatial;
    Spec.Bridge_Config            = bridge_cfg;
    Spec.Bridge_Sources           = bridge_src;
    Spec.Shorthand_Alias_Keys     = alias_keys;
    Spec.Shorthand_Alias_Targets  = alias_targets;
    Spec.Comparison_Suite_Specs   = suite_specs;
    Spec.Comparison_Suite_Tags    = suite_tags;
    Spec.Comparison_Suite_Groups  = suite_groups;
    Spec.Comparison_Suite_PairSyn = suite_syn;
    Spec.Satellites               = assemble_downstream_satellites(sat_cells, Spatial, bridge_cfg, yaml_path);
    Spec.GE_Feedback = assemble_ge_feedback_config(ge_fb_cfg, ge_fb_src, yaml_path);

    wb_spec_keys{end + 1} = cache_key;
    wb_spec_vals{end + 1} = Spec;
end

function Sat = assemble_downstream_satellites(sat_cells, Spatial, bridge_cfg, yaml_path)
    n_sat = numel(sat_cells);
    if n_sat == 0
        Sat = struct('N_Satellites', 0, 'Keys_3', {{}}, 'Enabled_Defaults_3', false(0, 1));
        return;
    end
    expected_sat = {'sat_gender_pay_gap'; 'sat_pareto_top1_wealth'; 'sat_transit_250m_share'};
    if n_sat ~= 3
        error('IGWelfare:InvalidSatelliteSpec', ...
            'Downstream_Satellites_3 in %s must declare 3 entries, found %d.', yaml_path, n_sat);
    end
    req_f = {'key', 'plane', 'ss2_dir', 'link_fn', 'unit', 'higher_is_better', ...
             'scale', 'self_loading', 'ss0_baseline', 'ss1_dx', 'ss2_dx', ...
             'official_has_data', 'rn0', 'rs0', 'sm0', 'lg0', 'rng', 'rsg', 'smg', 'lgg', 'source'};
    Keys_3     = cell(3, 1);
    Planes_3   = cell(3, 1);
    SS2_Dir_3  = zeros(3, 1);
    Link_Fn_3  = cell(3, 1);
    Unit_3     = cell(3, 1);
    HIB_3      = false(3, 1);
    Scale_3    = zeros(3, 1);
    SelfLoad_3 = zeros(3, 1);
    SS0_3      = zeros(3, 1);
    SS1_DX_3   = zeros(3, 1);
    SS2_DX_3   = zeros(3, 1);
    HasData_3  = false(3, 1);
    Source_3   = cell(3, 1);
    raw_x0_3   = zeros(3, 5);
    raw_g_3    = zeros(3, 5);

    for s = 1:3
        m = sat_cells{s};
        for q = 1:numel(req_f)
            if ~isfield(m, req_f{q})
                error('IGWelfare:InvalidSatelliteSpec', ...
                    'Downstream_Satellites_3 entry %d in %s missing "%s".', s, yaml_path, req_f{q});
            end
        end
        Keys_3{s}     = char(m.key);
        Planes_3{s}   = char(m.plane);
        SS2_Dir_3(s)  = double(m.ss2_dir);
        Link_Fn_3{s}  = char(m.link_fn);
        Unit_3{s}     = char(m.unit);
        HIB_3(s)      = logical(m.higher_is_better);
        Scale_3(s)    = double(m.scale);
        SelfLoad_3(s) = double(m.self_loading);
        SS0_3(s)      = double(m.ss0_baseline);
        SS1_DX_3(s)   = double(m.ss1_dx);
        SS2_DX_3(s)   = double(m.ss2_dx);
        HasData_3(s)  = logical(m.official_has_data);
        Source_3{s}   = char(m.source);
        raw_x0_3(s,:) = [double(m.rn0), double(m.rs0), double(m.sm0), double(m.lg0), m.pr0_resolved];
        raw_g_3(s,:)  = [double(m.rng), double(m.rsg), double(m.smg), double(m.lgg), m.prg_resolved];
    end

    if ~isequal(Keys_3, expected_sat)
        error('IGWelfare:InvalidSatelliteSpec', ...
            'Downstream_Satellites_3 keys in %s must match canonical order.', yaml_path);
    end
    if any(~isfinite(Scale_3) | Scale_3 <= 0.0) || any(~isfinite(SelfLoad_3) | SelfLoad_3 <= 0.0)
        error('IGWelfare:InvalidSatelliteSpec', ...
            'Downstream_Satellites_3 scales and self_loading values must be positive in %s.', yaml_path);
    end
    if any(~ismember(SS2_Dir_3, [-1, 1])) || any(sign(SS1_DX_3) ~= SS2_Dir_3) || any(sign(SS2_DX_3) ~= SS2_Dir_3)
        error('IGWelfare:InvalidSatelliteSpec', ...
            'Downstream_Satellites_3 ss1_dx/ss2_dx polarity mismatch in %s.', yaml_path);
    end
    if any(raw_g_3(:) <= 0.0)
        error('IGWelfare:InvalidSatelliteSpec', ...
            'Downstream_Satellites_3 spatial incidence weights must be positive in %s.', yaml_path);
    end

    m_id3  = strcmp(Link_Fn_3, 'identity');
    m_lg3  = strcmp(Link_Fn_3, 'logit');
    m_s103 = strcmp(Link_Fn_3, 'scale10');
    if any(~(m_id3 | m_lg3 | m_s103))
        error('IGWelfare:InvalidSatelliteSpec', 'Unsupported satellite link_fn in %s.', yaml_path);
    end
    if any(m_lg3 & (SS0_3 <= 0.0 | SS0_3 >= 1.0))
        error('IGWelfare:InvalidSatelliteSpec', 'Logit satellites require ss0_baseline in (0, 1).');
    end
    Link_Code_3 = 1 * m_id3 + 2 * m_lg3 + 3 * m_s103;

    w_nat        = Spatial.Pop_Weights_5;
    w_rn_r       = Spatial.Rural_North_In_Rural;
    w_rs_r       = Spatial.Rural_South_In_Rural;
    X0_Shift_3x5 = raw_x0_3 - (raw_x0_3 * w_nat);
    SS2_Gain_3x5 = raw_g_3 ./ (raw_g_3 * w_nat);
    g_rur_3      = w_rn_r * SS2_Gain_3x5(:, 1) + w_rs_r * SS2_Gain_3x5(:, 2);
    NS_Wedge_3   = (SS2_Gain_3x5(:, 1) - SS2_Gain_3x5(:, 2)) ./ g_rur_3;

    eta0_3 = zeros(3, 1);
    eta0_3(m_id3)  = SS0_3(m_id3);
    eta0_3(m_lg3)  = log(SS0_3(m_lg3) ./ (1.0 - SS0_3(m_lg3)));
    eta0_3(m_s103) = log((SS0_3(m_s103) / 10.0) ./ (1.0 - SS0_3(m_s103) / 10.0));

    S_3x5 = SelfLoad_3 .* X0_Shift_3x5;
    c_j3  = zeros(3, 1);
    nl_3  = m_lg3 | m_s103;
    for it = 1:12
        Eta_try = (eta0_3 - c_j3) + S_3x5;
        Y_try   = zeros(3, 5);
        Y_try(m_id3,  :) = Eta_try(m_id3, :);
        Y_try(m_lg3,  :) = 1.0 ./ (1.0 + exp(-Eta_try(m_lg3, :)));
        Y_try(m_s103, :) = 10.0 ./ (1.0 + exp(-Eta_try(m_s103, :)));
        res_3 = (Y_try * w_nat) - SS0_3;
        if max(abs(res_3) ./ max(1.0, abs(SS0_3))) < 1e-15
            break;
        end
        dY = zeros(3, 5);
        dY(m_lg3,  :) = -Y_try(m_lg3, :) .* (1.0 - Y_try(m_lg3, :));
        dY(m_s103, :) = -Y_try(m_s103, :) .* (1.0 - Y_try(m_s103, :) / 10.0);
        c_j3(nl_3) = c_j3(nl_3) - res_3(nl_3) ./ (dY(nl_3, :) * w_nat);
    end

    Eta_SS0_3x5 = (eta0_3 - c_j3) + S_3x5;
    Y_SS0_3x5   = zeros(3, 5);
    Y_SS0_3x5(m_id3,  :) = Eta_SS0_3x5(m_id3, :);
    Y_SS0_3x5(m_lg3,  :) = 1.0 ./ (1.0 + exp(-Eta_SS0_3x5(m_lg3, :)));
    Y_SS0_3x5(m_s103, :) = 10.0 ./ (1.0 + exp(-Eta_SS0_3x5(m_s103, :)));
    Y_SS0_3x8   = Y_SS0_3x5 * Spatial.W_Rollup_5x8;
    sat_err     = max(abs(Y_SS0_3x8(:, 8) - SS0_3) ./ max(1.0, abs(SS0_3)));
    if sat_err >= 1e-14
        error('IGWelfare:SpatialSS0ConservationFailure', ...
            'Satellite SS0 spatial rollup residual %.3e exceeded 1e-14.', sat_err);
    end

    en_def = [ ...
        bridge_cfg.enable_gender_gap_satellite_default ~= 0.0; ...
        bridge_cfg.enable_pareto_wealth_satellite_default ~= 0.0; ...
        bridge_cfg.enable_transit_250m_satellite_default ~= 0.0];

    s10_0   = bridge_cfg.pareto_top10_share_ss0;
    s1_0    = SS0_3(2);
    alpha_0 = 1.0 / (1.0 - (log(s1_0 / s10_0) / log(1.0 / 10.0)));
    if ~isfinite(alpha_0) || alpha_0 <= bridge_cfg.pareto_alpha_floor
        error('IGWelfare:InvalidSatelliteSpec', ...
            'Implied SS0 Pareto alpha (%.4f) violated pareto_alpha_floor in %s.', alpha_0, yaml_path);
    end

    Sat = struct( ...
        'N_Satellites',        3, ...
        'Keys_3',              {Keys_3}, ...
        'Planes_3',            {Planes_3}, ...
        'SS2_Dir_3',           SS2_Dir_3, ...
        'Link_Fn_3',           {Link_Fn_3}, ...
        'Link_Code_3',         Link_Code_3, ...
        'Unit_3',              {Unit_3}, ...
        'Higher_Is_Better_3',  HIB_3, ...
        'Channel_Scale_3',     Scale_3, ...
        'Self_Loading_3',      SelfLoad_3, ...
        'SS0_Baseline_3',      SS0_3, ...
        'SS1_Canonical_DX_3',  SS1_DX_3, ...
        'SS2_Canonical_DX_3',  SS2_DX_3, ...
        'Official_HasData_3',  HasData_3, ...
        'Source_Anchor_3',     {Source_3}, ...
        'Enabled_Defaults_3',  en_def, ...
        'Pareto_Alpha_SS0',    alpha_0, ...
        'X0_Shift_3x5',        X0_Shift_3x5, ...
        'SS2_Gain_3x5',        SS2_Gain_3x5, ...
        'NS_Rural_Wedge_3',    NS_Wedge_3, ...
        'Jensen_Center_3',     c_j3, ...
        'Eta_SS0_3x5',         Eta_SS0_3x5, ...
        'Y_SS0_3x5',           Y_SS0_3x5, ...
        'Y_SS0_3x8',           Y_SS0_3x8, ...
        'SS0_Rollup_MaxErr',   sat_err);
end

function [yaml_path, resolved_id] = resolve_wellbeing_yaml_path(repo_root, start_id)
    cur_id = start_id;
    for hop = 1:8
        cand = find_profile_wellbeing_yaml(repo_root, cur_id);
        if ~isempty(cand)
            yaml_path   = cand;
            resolved_id = cur_id;
            return;
        end
        prof_yaml = fullfile(repo_root, 'profiles', cur_id, 'profile.yaml');
        if ~isfile(prof_yaml)
            error('IGWelfare:MissingProfileYAML', ...
                'Profile manifest not found while resolving wellbeing spec: %s', prof_yaml);
        end
        prof_txt = fileread(prof_yaml);
        tok = regexp(prof_txt, '(?m)^\s*Inherits_From\s*:\s*["'']?([A-Za-z0-9_]+)["'']?', 'tokens', 'once');
        if isempty(tok) || ismember(lower(tok{1}), {'none', 'null', '~'})
            % Root ancestor reached: check direct derived twin profiles (e.g. FI_Peruskoulu1967 -> FI_FBC1987)
            [twin_yaml, twin_id] = find_derived_twin_wellbeing_yaml(repo_root, cur_id);
            if ~isempty(twin_yaml)
                yaml_path   = twin_yaml;
                resolved_id = twin_id;
                return;
            end
            error('IGWelfare:MissingWellbeingSpec', ...
                'No wellbeing projection YAML found in inheritance chain for profile "%s".', start_id);
        end
        cur_id = tok{1};
    end
    error('IGWelfare:CircularProfileInheritance', ...
        'Exceeded maximum Inherits_From depth resolving wellbeing spec for "%s".', start_id);
end

function yaml_path = find_profile_wellbeing_yaml(repo_root, prof_id)
    yaml_path = '';
    well_dir  = fullfile(repo_root, 'profiles', prof_id, 'wellbeing');
    cc_low    = lower(infer_country_code(prof_id));
    cands     = {
        fullfile(well_dir, sprintf('%s_wellbeing_projection.yaml', cc_low));
        fullfile(well_dir, 'wellbeing_projection.yaml')
    };
    for k = 1:numel(cands)
        if isfile(cands{k})
            yaml_path = cands{k};
            return;
        end
    end
    d = dir(fullfile(well_dir, '*_wellbeing_projection.yaml'));
    if numel(d) == 1
        yaml_path = fullfile(well_dir, d(1).name);
    end
end

function [twin_yaml, twin_id] = find_derived_twin_wellbeing_yaml(repo_root, root_id)
    twin_yaml = '';
    twin_id   = '';
    profs_dir = fullfile(repo_root, 'profiles');
    entries   = dir(profs_dir);
    names     = sort({entries([entries.isdir]).name});
    for k = 1:numel(names)
        nm = names{k};
        if strcmp(nm, '.') || strcmp(nm, '..') || strcmp(nm, root_id)
            continue;
        end
        py = fullfile(profs_dir, nm, 'profile.yaml');
        if ~isfile(py)
            continue;
        end
        ptxt = fileread(py);
        tok  = regexp(ptxt, '(?m)^\s*Inherits_From\s*:\s*["'']?([A-Za-z0-9_]+)["'']?', 'tokens', 'once');
        if ~isempty(tok) && strcmp(tok{1}, root_id)
            cand = find_profile_wellbeing_yaml(repo_root, nm);
            if ~isempty(cand)
                twin_yaml = cand;
                twin_id   = nm;
                return;
            end
        end
    end
end

function primate_id = resolve_profile_primate_region(repo_root, start_id)
    primate_id = 'Auckland';
    cur_id     = start_id;
    for hop = 1:8
        prof_yaml = fullfile(repo_root, 'profiles', cur_id, 'profile.yaml');
        if ~isfile(prof_yaml)
            return;
        end
        prof_txt = fileread(prof_yaml);
        p_tok = regexp(prof_txt, '(?m)^\s*Primate_Region_ID\s*:\s*["'']?([A-Za-z0-9_]+)["'']?', 'tokens', 'once');
        if ~isempty(p_tok) && ~isempty(p_tok{1})
            primate_id = p_tok{1};
            return;
        end
        i_tok = regexp(prof_txt, '(?m)^\s*Inherits_From\s*:\s*["'']?([A-Za-z0-9_]+)["'']?', 'tokens', 'once');
        if isempty(i_tok) || ismember(lower(i_tok{1}), {'none', 'null', '~'})
            return;
        end
        cur_id = i_tok{1};
    end
end

function cc = infer_country_code(prof_id)
    tok = regexp(char(prof_id), '^([A-Za-z]+)_', 'tokens', 'once');
    if ~isempty(tok)
        cc = upper(tok{1});
    else
        cc = 'NZ';
    end
end

function [pr0_val, prg_val] = extract_primate_spatial_pair(m, yaml_path, line_no)
    if isfield(m, 'ak0') && isfield(m, 'akg')
        pr0_val = m.ak0;
        prg_val = m.akg;
    elseif isfield(m, 'he0') && isfield(m, 'heg')
        pr0_val = m.he0;
        prg_val = m.heg;
    elseif isfield(m, 'st0') && isfield(m, 'stg')
        pr0_val = m.st0;
        prg_val = m.stg;
    elseif isfield(m, 'pr0') && isfield(m, 'prg')
        pr0_val = m.pr0;
        prg_val = m.prg;
    else
        error('IGWelfare:InvalidSpatialSpec', ...
            'Channel_Spatial_28 entry at line %d of %s requires (ak0,akg), (he0,heg), or (pr0,prg).', ...
            line_no, yaml_path);
    end
end

function tf = extract_agency_has_data(spec_s, ind_id, yaml_path)
    if isfield(spec_s, 'official_has_data')
        tf = logical(spec_s.official_has_data);
    elseif isfield(spec_s, 'stats_fi_has_data')
        tf = logical(spec_s.stats_fi_has_data);
    elseif isfield(spec_s, 'stats_nz_has_data')
        tf = logical(spec_s.stats_nz_has_data);
    else
        error('IGWelfare:InvalidWellbeingSpec', ...
            'Indicator %s in %s requires official_has_data, stats_fi_has_data, or stats_nz_has_data.', ...
            ind_id, yaml_path);
    end
end

function [k, v] = split_key_val(s)
    tok = regexp(s, '^([A-Za-z_][A-Za-z0-9_]*)\s*:\s*(.*)$', 'tokens', 'once');
    if isempty(tok)
        error('IGWelfare:InvalidWellbeingSpec', 'Malformed YAML key-value line: %s', s);
    end
    k = tok{1};
    v = strtrim(tok{2});
end

function val = parse_value_token(v, yaml_path, line_no)
    if numel(v) >= 2 && v(1) == '{' && v(end) == '}'
        val = parse_flow_map(v, yaml_path, line_no);
    else
        val = parse_scalar_token(v);
    end
end

function m = parse_flow_map(v, yaml_path, line_no)
    if numel(v) < 2 || v(1) ~= '{' || v(end) ~= '}'
        error('IGWelfare:InvalidWellbeingSpec', ...
            'Expected flow map {...} at line %d of %s.', line_no, yaml_path);
    end
    inner = strtrim(v(2:end-1));
    m = struct();
    if isempty(inner)
        return;
    end
    pairs = split_flow_pairs(inner);
    for p = 1:numel(pairs)
        [pk, pv] = split_key_val(strtrim(pairs{p}));
        m.(pk) = parse_scalar_token(pv);
    end
end

function pairs = split_flow_pairs(s)
    pairs = {};
    in_q  = false;
    q_ch  = '';
    tok_s = 1;
    n_ch  = numel(s);
    for idx = 1:n_ch
        c = s(idx);
        if in_q
            if c == q_ch
                in_q = false;
            end
        else
            if c == '"' || c == ''''
                in_q = true;
                q_ch = c;
            elseif c == ','
                pairs{end + 1} = s(tok_s:(idx - 1)); %#ok<AGROW>
                tok_s = idx + 1;
            end
        end
    end
    pairs{end + 1} = s(tok_s:n_ch);
end

function val = parse_scalar_token(v)
    v = strtrim(v);
    if numel(v) >= 2 && ((v(1) == '"' && v(end) == '"') || (v(1) == '''' && v(end) == ''''))
        val = v(2:end-1);
    elseif strcmp(v, 'true')
        val = true;
    elseif strcmp(v, 'false')
        val = false;
    elseif strcmp(v, 'null') || strcmp(v, '~')
        val = NaN;
    else
        num = str2double(v);
        if isnan(num)
            error('IGWelfare:InvalidWellbeingSpec', 'Unrecognized unquoted YAML token: "%s".', v);
        end
        val = num;
    end
end

function GEFB = assemble_ge_feedback_config(ge_fb_cfg, ge_fb_src, yaml_path)
    req_keys = { ...
        'fte_hours_per_wk'; ...
        'transit_ge_land_supply_elast'; ...
        'transit_ge_commute_l_elast'; ...
        'transit_ge_agglom_kpub_elast'; ...
        'transit_ge_ebar_compression_elast'; ...
        'transit_ge_ebar_min_ratio'; ...
        'transit_ge_imported_fuel_relief_elast'; ...
        'gpg_ge_care_l_elast'; ...
        'gpg_ge_occ_emig_relief_elast'; ...
        'gpg_ge_s3_slack_gain'; ...
        'gpg_ge_opex_gdp_c25_full'; ...
        'gpg_ge_opex_gdp_c09_full'; ...
        'gpg_ge_sov_spread_bps_per_debt_pct'; ...
        'gpg_ge_debt_payback_tau_yrs'; ...
        'pareto_audit_fin_eq_share_top1'; ...
        'pareto_audit_trust_enforcement_recover'};

    if isempty(fieldnames(ge_fb_cfg))
        error('IGWelfare:InvalidGEFeedbackSpec', ...
            'Missing Spatial_GE_Feedback_Config section in %s.', yaml_path);
    end
    for k = 1:numel(req_keys)
        rk = req_keys{k};
        if ~isfield(ge_fb_cfg, rk) || ~isfinite(ge_fb_cfg.(rk))
            error('IGWelfare:InvalidGEFeedbackSpec', ...
                'Spatial_GE_Feedback_Config in %s missing finite key "%s".', yaml_path, rk);
        end
        if ~isfield(ge_fb_src, rk) || isempty(strtrim(ge_fb_src.(rk)))
            error('IGWelfare:InvalidGEFeedbackSpec', ...
                'Spatial_GE_Feedback_Config key "%s" in %s missing source anchor.', rk, yaml_path);
        end
    end

    vals = cellfun(@(fn) double(ge_fb_cfg.(fn)), req_keys);
    if any(vals < 0.0) || ge_fb_cfg.fte_hours_per_wk <= 0.0 || ...
       ge_fb_cfg.gpg_ge_debt_payback_tau_yrs <= 0.0 || ...
       ge_fb_cfg.transit_ge_ebar_min_ratio <= 0.0 || ge_fb_cfg.transit_ge_ebar_min_ratio > 1.0 || ...
       ge_fb_cfg.pareto_audit_fin_eq_share_top1 <= 0.0 || ge_fb_cfg.pareto_audit_fin_eq_share_top1 >= 1.0 || ...
       ge_fb_cfg.pareto_audit_trust_enforcement_recover > 1.0
        error('IGWelfare:InvalidGEFeedbackSpec', ...
            'Spatial_GE_Feedback_Config domain bounds violated in %s.', yaml_path);
    end

    Gate_Defaults = struct( ...
        'Enable_Transit250m_GE_Feedback', false, ...
        'Enable_GenderGap_GE_Feedback',   false, ...
        'Enable_ParetoTaxBase_Audit',     false);

    GEFB = struct( ...
        'N_Params',      numel(req_keys), ...
        'Keys',          {req_keys}, ...
        'Params',        ge_fb_cfg, ...
        'Sources',       ge_fb_src, ...
        'Gate_Defaults', Gate_Defaults);
end
