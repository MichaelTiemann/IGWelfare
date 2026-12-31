function UNSpec = Load_UN31_Projection_Spec(Profile_ID, Opts)
% LOAD_UN31_PROJECTION_SPEC Loads and validates the 31-indicator UN Beyond GDP schema.
%
% Couples profiles/shared/wellbeing/un_beyond_gdp_31_projection.yaml with the
% profile's resolved 28-channel + 3-satellite specification from
% Load_Wellbeing_Projection_Spec(Profile_ID), enforcing hard ker(H) = NaN
% nullspace guards, optional satellite gate collapse to Tier C (NaN), and
% Newton Jensen-centered 5 -> 8 regional SS0 rollup conservation (< 1e-14).

    if nargin < 1 || isempty(Profile_ID)
        error('IGWelfare:MissingProfileID', ...
            'Load_UN31_Projection_Spec requires a non-empty Profile_ID.');
    end
    if nargin < 2 || isempty(Opts)
        Opts = struct();
    end

    WBSpec    = Load_Wellbeing_Projection_Spec(Profile_ID);
    Sat       = WBSpec.Satellites;
    Spatial   = WBSpec.Spatial;
    repo_root = fileparts(fileparts(fileparts(mfilename('fullpath'))));

    if isfield(Opts, 'YAML_Path') && ~isempty(Opts.YAML_Path)
        yaml_path = char(Opts.YAML_Path);
    else
        yaml_path = fullfile(repo_root, 'profiles', 'shared', 'wellbeing', 'un_beyond_gdp_31_projection.yaml');
    end
    if ~isfile(yaml_path)
        error('IGWelfare:MissingUN31Spec', 'UN-31 projection YAML not found: %s', yaml_path);
    end

    raw_txt = fileread(yaml_path);
    lines   = regexp(raw_txt, '\r\n|\n|\r', 'split');

    schema_ver  = '';
    framework   = '';
    ref_report  = '';
    def_en_sat  = true;
    pil_ids     = {};
    pil_names   = {};
    pil_counts  = [];
    trans_cfg   = struct();
    ind_cells   = {};
    section     = '';
    cur_ind     = struct();
    in_ind      = false;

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
            [k, v] = split_kv(trim_line);
            if strcmp(k, 'Schema_Version')
                schema_ver = char(parse_scalar(v));
                section = '';
            elseif strcmp(k, 'Framework')
                framework = char(parse_scalar(v));
                section = '';
            elseif strcmp(k, 'Reference_Report')
                ref_report = char(parse_scalar(v));
                section = '';
            elseif strcmp(k, 'Default_Enable_Satellites')
                def_en_sat = logical(parse_scalar(v));
                section = '';
            elseif strcmp(k, 'Transition_Config')
                section = 'transition_config';
            elseif strcmp(k, 'Pillars_4')
                section = 'pillars';
            elseif strcmp(k, 'Indicators')
                section = 'indicators';
            else
                error('IGWelfare:InvalidUN31Spec', ...
                    'Unknown top-level YAML key "%s" in %s.', k, yaml_path);
            end
            continue;
        end

        if strcmp(section, 'transition_config')
            if ~strncmp(trim_line, '-', 1)
                error('IGWelfare:InvalidUN31Spec', ...
                    'Expected list entry under Transition_Config at line %d.', i);
            end
            m = parse_map(strtrim(trim_line(2:end)), yaml_path, i);
            if ~isfield(m, 'key') || ~isfield(m, 'val') || ~isfield(m, 'source')
                error('IGWelfare:InvalidUN31Spec', ...
                    'Transition_Config entry at line %d of %s requires key, val, and source.', i, yaml_path);
            end
            trans_cfg.(char(m.key)) = m.val;
        elseif strcmp(section, 'pillars')
            if ~strncmp(trim_line, '-', 1)
                error('IGWelfare:InvalidUN31Spec', ...
                    'Expected list entry under Pillars_4 at line %d.', i);
            end
            m = parse_map(strtrim(trim_line(2:end)), yaml_path, i);
            pil_ids{end + 1, 1}    = char(m.id); %#ok<AGROW>
            pil_names{end + 1, 1}  = char(m.name); %#ok<AGROW>
            pil_counts(end + 1, 1) = double(m.expected_count); %#ok<AGROW>
        elseif strcmp(section, 'indicators')
            if strncmp(trim_line, '- ', 2)
                if in_ind
                    ind_cells{end + 1, 1} = cur_ind; %#ok<AGROW>
                end
                cur_ind = struct();
                in_ind  = true;
                [k, v]  = split_kv(strtrim(trim_line(3:end)));
                cur_ind.(k) = parse_val(v, yaml_path, i);
            else
                if ~in_ind
                    error('IGWelfare:InvalidUN31Spec', ...
                        'Orphan indicator field at line %d of %s.', i, yaml_path);
                end
                [k, v] = split_kv(trim_line);
                cur_ind.(k) = parse_val(v, yaml_path, i);
            end
        end
    end
    if in_ind
        ind_cells{end + 1, 1} = cur_ind;
    end

    N = numel(ind_cells);
    if numel(pil_names) ~= 4 || sum(pil_counts) ~= 31 || N ~= 31
        error('IGWelfare:InvalidUN31Spec', ...
            'Expected 4 pillars summing to 31 indicators in %s, found %d.', yaml_path, N);
    end
    if Sat.N_Satellites ~= 3
        error('IGWelfare:InvalidUN31Spec', ...
            'Profile "%s" must expose 3 Downstream_Satellites_3 entries for UN-31.', char(Profile_ID));
    end

    sat_en_3 = resolve_satellite_enables(Opts, def_en_sat);
    ch_31    = [WBSpec.Source_Channels_28; Sat.Keys_3];
    pl_31    = [WBSpec.Channel_Plane_28;   Sat.Planes_3];
    sc_31    = [WBSpec.Channel_Scale_28;   Sat.Channel_Scale_3];
    dir_31   = [WBSpec.Channel_SS2_Dir_28; Sat.SS2_Dir_3];
    ss1_31   = [WBSpec.SS1_Canonical_DX_28; Sat.SS1_Canonical_DX_3];
    ss2_31   = [WBSpec.SS2_Canonical_DX_28; Sat.SS2_Canonical_DX_3];
    M_aug    = numel(ch_31);

    cc_low   = lower(WBSpec.Country_Code);
    ss0_fld  = sprintf('%s_ss0', cc_low);
    dat_fld  = sprintf('%s_has_data', cc_low);

    ID               = cell(N, 1);
    Pillar           = cell(N, 1);
    Name             = cell(N, 1);
    Raw_Tier         = cell(N, 1);
    Tier             = cell(N, 1);
    Satellite_Gate   = cell(N, 1);
    Official_HasData = false(N, 1);
    Link_Fn          = cell(N, 1);
    Unit             = cell(N, 1);
    Higher_Is_Better = false(N, 1);
    Primary_Plane    = cell(N, 1);
    Tau_Clock_Yr     = zeros(N, 1);
    SS0_Baseline     = nan(N, 1);
    P_Loadings_Raw   = zeros(N, M_aug);
    P_Loadings       = zeros(N, M_aug);
    Source_Anchor    = cell(N, 1);

    for r = 1:N
        rec = ind_cells{r};
        ID{r}               = char(rec.id);
        Pillar{r}           = char(rec.pillar);
        Name{r}             = char(rec.name);
        Raw_Tier{r}         = char(rec.spec.tier);
        Tier{r}             = Raw_Tier{r};
        Satellite_Gate{r}   = char(rec.spec.satellite_gate);
        Link_Fn{r}          = char(rec.spec.link_fn);
        Unit{r}             = char(rec.spec.unit);
        Higher_Is_Better(r) = logical(rec.spec.higher_is_better);
        Primary_Plane{r}    = char(rec.spec.primary_plane);
        Tau_Clock_Yr(r)     = double(rec.spec.tau_clock_yr);
        Source_Anchor{r}    = char(rec.source_anchor);

        if ~isfield(rec.spec, ss0_fld) || ~isfield(rec.spec, dat_fld)
            error('IGWelfare:InvalidUN31Spec', ...
                'Indicator %s missing country anchor "%s" or "%s".', ID{r}, ss0_fld, dat_fld);
        end
        Official_HasData(r) = logical(rec.spec.(dat_fld));
        raw_ss0_r           = double(rec.spec.(ss0_fld));

        ld_fields = fieldnames(rec.loadings);
        for f = 1:numel(ld_fields)
            fk = ld_fields{f};
            [tf, col_idx] = ismember(fk, ch_31);
            if ~tf
                error('IGWelfare:UnknownWellbeingChannel', ...
                    'UN-31 indicator %s references unknown channel "%s".', ID{r}, fk);
            end
            P_Loadings_Raw(r, col_idx) = double(rec.loadings.(fk));
        end

        % Enforce permanent ker(H) = NaN nullspace rule BEFORE satellite gate evaluation
        if strcmp(Raw_Tier{r}, 'C')
            if ~isnan(double(rec.spec.nz_ss0)) || ~isnan(double(rec.spec.fi_ss0)) || ...
               ~strcmp(Satellite_Gate{r}, 'none') || any(P_Loadings_Raw(r, :) ~= 0.0)
                error('IGWelfare:ShadowPriceViolation', ...
                    'Permanent Tier C UN-31 indicator %s must have null baselines and empty loadings.', ID{r});
            end
            SS0_Baseline(r) = NaN;
            continue;
        end

        if strcmp(Satellite_Gate{r}, 'none')
            if any(P_Loadings_Raw(r, 29:31) ~= 0.0)
                error('IGWelfare:InvalidUN31Spec', ...
                    'Indicator %s loads on a satellite channel without declaring satellite_gate.', ID{r});
            end
            SS0_Baseline(r)  = raw_ss0_r;
            P_Loadings(r, :) = P_Loadings_Raw(r, :);
        else
            [tf_s, s_idx] = ismember(Satellite_Gate{r}, Sat.Keys_3);
            if ~tf_s || ~strcmp(Raw_Tier{r}, 'B')
                error('IGWelfare:InvalidUN31Spec', ...
                    'Satellite-gated indicator %s must declare valid satellite_gate and tier="B".', ID{r});
            end
            if abs(raw_ss0_r - Sat.SS0_Baseline_3(s_idx)) >= 1e-12
                error('IGWelfare:InvalidUN31Spec', ...
                    'Indicator %s SS0 baseline mismatches Downstream_Satellites_3("%s").', ID{r}, Satellite_Gate{r});
            end
            if sat_en_3(s_idx)
                SS0_Baseline(r)  = raw_ss0_r;
                P_Loadings(r, :) = P_Loadings_Raw(r, :);
            else
                Tier{r}          = 'C';
                Primary_Plane{r} = 'Nullspace';
                SS0_Baseline(r)  = NaN;
                P_Loadings(r, :) = 0.0;
            end
        end
    end

    if numel(unique(ID)) ~= N
        error('IGWelfare:InvalidUN31Spec', 'Duplicate indicator IDs in %s.', yaml_path);
    end
    for p = 1:4
        if sum(strcmp(Pillar, pil_names{p})) ~= pil_counts(p)
            error('IGWelfare:InvalidUN31Spec', ...
                'Pillar "%s" indicator count mismatch in %s.', pil_names{p}, yaml_path);
        end
    end

    Tier_A_Mask = strcmp(Tier, 'A');
    Tier_B_Mask = strcmp(Tier, 'B');
    Tier_C_Mask = strcmp(Tier, 'C');
    if any(~(Tier_A_Mask | Tier_B_Mask | Tier_C_Mask))
        error('IGWelfare:InvalidUN31Spec', 'All UN-31 tiers must be A, B, or C.');
    end

    m_ident = strcmp(Link_Fn, 'identity');
    m_logit = strcmp(Link_Fn, 'logit');
    m_sc10  = strcmp(Link_Fn, 'scale10');
    if any(~(m_ident | m_logit | m_sc10))
        error('IGWelfare:InvalidUN31Spec', 'Unsupported link_fn in %s.', yaml_path);
    end
    Link_Code = 1 * m_ident + 2 * m_logit + 3 * m_sc10;

    if any(~isnan(SS0_Baseline(Tier_C_Mask))) || any(any(P_Loadings(Tier_C_Mask, :) ~= 0.0))
        error('IGWelfare:ShadowPriceViolation', ...
            'Active Tier C nullspace mask violated NaN baseline or zero-loading invariant.');
    end

    active_mask = ~Tier_C_Mask;
    if any(isnan(SS0_Baseline(active_mask))) || any(~any(P_Loadings(active_mask, :) ~= 0.0, 2))
        error('IGWelfare:InvalidUN31Spec', ...
            'Active UN-31 indicators require finite SS0_Baseline and non-empty loadings.');
    end
    if any(active_mask & m_logit & (SS0_Baseline <= 0.0 | SS0_Baseline >= 1.0))
        error('IGWelfare:InvalidUN31Spec', 'Logit UN-31 indicators require SS0_Baseline in (0, 1).');
    end
    if any(active_mask & m_sc10 & (SS0_Baseline <= 0.0 | SS0_Baseline >= 10.0))
        error('IGWelfare:InvalidUN31Spec', 'Scale10 UN-31 indicators require SS0_Baseline in (0, 10).');
    end

    % Pre-solve Newton Jensen-centered 5 -> 8 regional SS0 rollup across 31 augmented channels
    w_nat         = Spatial.Pop_Weights_5;
    X0_Shift_31x5 = [Spatial.X0_Shift_28x5; Sat.X0_Shift_3x5];
    SS2_Gain_31x5 = [Spatial.SS2_Gain_28x5; Sat.SS2_Gain_3x5];
    NS_Wedge_31   = [Spatial.NS_Rural_Wedge_28; Sat.NS_Rural_Wedge_3];

    m_id_a  = m_ident & active_mask;
    m_lg_a  = m_logit & active_mask;
    m_s10_a = m_sc10  & active_mask;
    nl_mask = m_lg_a | m_s10_a;

    eta_0 = nan(N, 1);
    eta_0(m_id_a)  = SS0_Baseline(m_id_a);
    eta_0(m_lg_a)  = log(SS0_Baseline(m_lg_a) ./ (1.0 - SS0_Baseline(m_lg_a)));
    eta_0(m_s10_a) = log((SS0_Baseline(m_s10_a) / 10.0) ./ (1.0 - SS0_Baseline(m_s10_a) / 10.0));

    S_31x5 = nan(N, 5);
    S_31x5(active_mask, :) = P_Loadings(active_mask, :) * X0_Shift_31x5;
    c_jensen = zeros(N, 1);

    for it = 1:12
        Eta_try = (eta_0 - c_jensen) + S_31x5;
        Y_try   = nan(N, 5);
        Y_try(m_id_a,  :) = Eta_try(m_id_a, :);
        Y_try(m_lg_a,  :) = 1.0 ./ (1.0 + exp(-Eta_try(m_lg_a, :)));
        Y_try(m_s10_a, :) = 10.0 ./ (1.0 + exp(-Eta_try(m_s10_a, :)));

        res_act = (Y_try(active_mask, :) * w_nat) - SS0_Baseline(active_mask);
        if max(abs(res_act) ./ max(1.0, abs(SS0_Baseline(active_mask)))) < 1e-15
            break;
        end
        res_full = zeros(N, 1);
        res_full(active_mask) = res_act;

        dY = zeros(N, 5);
        dY(m_lg_a,  :) = -Y_try(m_lg_a, :) .* (1.0 - Y_try(m_lg_a, :));
        dY(m_s10_a, :) = -Y_try(m_s10_a, :) .* (1.0 - Y_try(m_s10_a, :) / 10.0);
        c_jensen(nl_mask) = c_jensen(nl_mask) - res_full(nl_mask) ./ (dY(nl_mask, :) * w_nat);
    end

    Eta_SS0_5 = (eta_0 - c_jensen) + S_31x5;
    Eta_SS0_5(Tier_C_Mask, :) = NaN;
    Y_SS0_5 = nan(N, 5);
    Y_SS0_5(m_id_a,  :) = Eta_SS0_5(m_id_a, :);
    Y_SS0_5(m_lg_a,  :) = 1.0 ./ (1.0 + exp(-Eta_SS0_5(m_lg_a, :)));
    Y_SS0_5(m_s10_a, :) = 10.0 ./ (1.0 + exp(-Eta_SS0_5(m_s10_a, :)));

    Y_SS0_8 = nan(N, 8);
    Y_SS0_8(active_mask, :) = Y_SS0_5(active_mask, :) * Spatial.W_Rollup_5x8;
    ss0_err = max(abs(Y_SS0_8(active_mask, 8) - SS0_Baseline(active_mask)) ./ max(1.0, abs(SS0_Baseline(active_mask))));
    if ss0_err >= 1e-14
        error('IGWelfare:SpatialSS0ConservationFailure', ...
            'UN-31 regional SS0 rollup residual %.3e exceeded 1e-14.', ss0_err);
    end

    UNSpatial = Spatial;
    UNSpatial.X0_Shift_31x5     = X0_Shift_31x5;
    UNSpatial.SS2_Gain_31x5     = SS2_Gain_31x5;
    UNSpatial.NS_Rural_Wedge_31 = NS_Wedge_31;
    UNSpatial.Jensen_Center_31  = c_jensen;
    UNSpatial.Eta_SS0_5         = Eta_SS0_5;
    UNSpatial.Y_SS0_5           = Y_SS0_5;
    UNSpatial.Y_SS0_8           = Y_SS0_8;
    UNSpatial.SS0_Rollup_MaxErr = ss0_err;

    UNSpec = struct();
    UNSpec.Schema_Version        = schema_ver;
    UNSpec.Framework             = framework;
    UNSpec.Reference_Report      = ref_report;
    UNSpec.Country_Code          = WBSpec.Country_Code;
    UNSpec.Official_Agency_Label = WBSpec.Official_Agency_Label;
    UNSpec.Requested_Profile_ID  = WBSpec.Requested_Profile_ID;
    UNSpec.Resolved_Profile_ID   = WBSpec.Resolved_Profile_ID;
    UNSpec.YAML_Path             = yaml_path;
    UNSpec.Pillar_IDs_4          = pil_ids;
    UNSpec.Pillar_Names_4        = pil_names;
    UNSpec.Pillar_Counts_4       = pil_counts;
    UNSpec.Satellites_Enabled_3  = sat_en_3;
    UNSpec.N_Channels_Core       = 28;
    UNSpec.N_Satellites          = 3;
    UNSpec.N_Channels_Aug        = M_aug;
    UNSpec.N_Indicators          = N;
    UNSpec.Augmented_Channels_31 = ch_31;
    UNSpec.Channel_Plane_31      = pl_31;
    UNSpec.Channel_Scale_31      = sc_31;
    UNSpec.Channel_SS2_Dir_31    = dir_31;
    UNSpec.SS1_Canonical_DX_31   = ss1_31;
    UNSpec.SS2_Canonical_DX_31   = ss2_31;
    UNSpec.ID                    = ID;
    UNSpec.Pillar                = Pillar;
    UNSpec.Name                  = Name;
    UNSpec.Raw_Tier              = Raw_Tier;
    UNSpec.Tier                  = Tier;
    UNSpec.Tier_A_Mask           = Tier_A_Mask;
    UNSpec.Tier_B_Mask           = Tier_B_Mask;
    UNSpec.Tier_C_Mask           = Tier_C_Mask;
    UNSpec.Satellite_Gate        = Satellite_Gate;
    UNSpec.Official_HasData      = Official_HasData;
    UNSpec.Link_Fn               = Link_Fn;
    UNSpec.Link_Code             = Link_Code;
    UNSpec.Unit                  = Unit;
    UNSpec.Higher_Is_Better      = Higher_Is_Better;
    UNSpec.Primary_Plane         = Primary_Plane;
    UNSpec.Tau_Clock_Yr          = Tau_Clock_Yr;
    UNSpec.SS0_Baseline          = SS0_Baseline;
    UNSpec.P_Loadings_Raw        = P_Loadings_Raw;
    UNSpec.P_Loadings            = P_Loadings;
    UNSpec.P_Core_31x28          = P_Loadings(:, 1:28);
    UNSpec.P_Sat_31x3            = P_Loadings(:, 29:31);
    UNSpec.Source_Anchor         = Source_Anchor;
    UNSpec.Spatial               = UNSpatial;
    UNSpec.Transition_Config     = trans_cfg;
    UNSpec.Base_WBSpec           = WBSpec;
end

function sat_en = resolve_satellite_enables(Opts, def_all)
    base_tf = logical(def_all);
    if isfield(Opts, 'Enable_Satellites') && ~isempty(Opts.Enable_Satellites)
        base_tf = logical(Opts.Enable_Satellites);
    end
    sat_en = [base_tf; base_tf; base_tf];
    if isfield(Opts, 'Enable_GenderGap_Satellite') && ~isempty(Opts.Enable_GenderGap_Satellite)
        sat_en(1) = logical(Opts.Enable_GenderGap_Satellite);
    end
    if isfield(Opts, 'Enable_ParetoWealth_Satellite') && ~isempty(Opts.Enable_ParetoWealth_Satellite)
        sat_en(2) = logical(Opts.Enable_ParetoWealth_Satellite);
    end
    if isfield(Opts, 'Enable_Transit250m_Satellite') && ~isempty(Opts.Enable_Transit250m_Satellite)
        sat_en(3) = logical(Opts.Enable_Transit250m_Satellite);
    end
end

function [k, v] = split_kv(s)
    tok = regexp(s, '^([A-Za-z_][A-Za-z0-9_]*)\s*:\s*(.*)$', 'tokens', 'once');
    if isempty(tok)
        error('IGWelfare:InvalidUN31Spec', 'Malformed YAML key-value line: %s', s);
    end
    k = tok{1};
    v = strtrim(tok{2});
end

function val = parse_val(v, yaml_path, line_no)
    if numel(v) >= 2 && v(1) == '{' && v(end) == '}'
        val = parse_map(v, yaml_path, line_no);
    else
        val = parse_scalar(v);
    end
end

function m = parse_map(v, yaml_path, line_no)
    if numel(v) < 2 || v(1) ~= '{' || v(end) ~= '}'
        error('IGWelfare:InvalidUN31Spec', ...
            'Expected flow map {...} at line %d of %s.', line_no, yaml_path);
    end
    inner = strtrim(v(2:end-1));
    m = struct();
    if isempty(inner)
        return;
    end
    pairs = split_pairs(inner);
    for p = 1:numel(pairs)
        [pk, pv] = split_kv(strtrim(pairs{p}));
        m.(pk) = parse_scalar(pv);
    end
end

function pairs = split_pairs(s)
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

function val = parse_scalar(v)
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
            error('IGWelfare:InvalidUN31Spec', 'Unrecognized unquoted YAML token: "%s".', v);
        end
        val = num;
    end
end
