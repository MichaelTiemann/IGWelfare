function HistSpec = Load_Historical_Shock_Events(Profile_Or_DataSpec)
%% WAVE HV1: FAIL-FAST HISTORICAL & CHOKEPOINT NZ SHOCK EVENT LOADER
% File: src/data/Load_Historical_Shock_Events.m
% Loads profiles/<Profile_ID>/sectors/historical_shock_events.yaml (resolving
% Inherits_From automatically for sibling NZ profiles such as NZ_GUiNZ2009),
% verifies balance-sheet conservation, sequential net-slack carryover
% S_pre(e+1) == S_pre(e) - S_used(e) + S_rebuilt(e), unit-normalized H1..H7
% projections, and returns a cross-engine RFC-1321 MD5 Digest.

profile_id  = 'NZ_Dunedin1972';
inherits_id = '';

if nargin >= 1 && ~isempty(Profile_Or_DataSpec)
    if ischar(Profile_Or_DataSpec) || isstring(Profile_Or_DataSpec)
        profile_id = char(Profile_Or_DataSpec);
    elseif isstruct(Profile_Or_DataSpec)
        if isfield(Profile_Or_DataSpec, 'Profile_ID') && ~isempty(Profile_Or_DataSpec.Profile_ID)
            profile_id = char(Profile_Or_DataSpec.Profile_ID);
        end
        if isfield(Profile_Or_DataSpec, 'Inherits_From') && ~isempty(Profile_Or_DataSpec.Inherits_From)
            inherits_id = char(Profile_Or_DataSpec.Inherits_From);
        end
    end
end

this_dir  = fileparts(mfilename('fullpath'));
repo_root = fileparts(fileparts(this_dir));
yaml_path = fullfile(repo_root, 'profiles', profile_id, 'sectors', 'historical_shock_events.yaml');

fid = fopen(yaml_path, 'rb');
if fid < 0 && ~strcmp(profile_id, 'NZ_Dunedin1972')
    if isstruct(Profile_Or_DataSpec) && isfield(Profile_Or_DataSpec, 'Monetary')
        DS_Check = Profile_Or_DataSpec;
    else
        DS_Check = Load_Empirical_Profile(profile_id);
    end
    if isempty(inherits_id)
        if isfield(DS_Check, 'Inherits_From') && ~isempty(DS_Check.Inherits_From)
            inherits_id = char(DS_Check.Inherits_From);
        elseif isfield(DS_Check, 'Metadata') && isfield(DS_Check.Metadata, 'Inherits_From') && ...
                ~isempty(DS_Check.Metadata.Inherits_From)
            inherits_id = char(DS_Check.Metadata.Inherits_From);
        elseif isfield(DS_Check, 'Monetary') && isfield(DS_Check.Monetary, 'Currency_ISO') && ...
                strcmp(char(DS_Check.Monetary.Currency_ISO), 'NZD')
            inherits_id = 'NZ_Dunedin1972';
        elseif strncmpi(profile_id, 'FI_', 3)
            inherits_id = 'FI_FBC1987';
        elseif strncmpi(profile_id, 'SE_', 3)
            inherits_id = 'SE_SCB1987';
        end
    end
    if ~isempty(inherits_id)
        yaml_path = fullfile(repo_root, 'profiles', inherits_id, 'sectors', 'historical_shock_events.yaml');
        fid = fopen(yaml_path, 'rb');
    end
end
if fid < 0
    error('IGWelfare:MissingHistoricalShockYAML', ...
        'Historical shock ledger YAML not found for profile "%s" at %s.', profile_id, yaml_path);
end

raw_bytes = fread(fid, '*uint8')';
fclose(fid);

md5_hex  = compute_md5_hex(raw_bytes);
raw_text = char(raw_bytes);
Raw      = parse_historical_events_yaml(raw_text);

HistSpec = validate_and_pack_historical_events(Raw, profile_id, yaml_path, md5_hex);
end

%% ========================================================================
%  YAML PARSER FOR HISTORICAL SHOCK EVENT LEDGER
%% ========================================================================
function Raw = parse_historical_events_yaml(raw_text)
clean_text = strrep(raw_text, sprintf('\r\n'), sprintf('\n'));
clean_text = strrep(clean_text, sprintf('\r'), sprintf('\n'));
lines      = strsplit(clean_text, sprintf('\n'));

Raw = struct();
Raw.Schema_Version       = '';
Raw.Profile_ID           = '';
Raw.Baseline_Anchor_Year = NaN;
Raw.Slack_Labels_5       = {};
Raw.Hazard_Labels_7      = {};
Raw.Region_Labels_5      = {};
Raw.Events               = {};

ctx_top  = '';
ctx_list = '';
cur_evt  = struct();
in_evt   = false;

for i = 1:numel(lines)
    ln_raw = lines{i};
    ln_str = strip_yaml_comment(ln_raw);
    t_str  = strtrim(ln_str);
    if isempty(t_str)
        continue;
    end
    n_ind = count_leading_spaces(ln_str);

    if n_ind == 0
        if in_evt
            Raw.Events{end + 1, 1} = cur_evt; %#ok<AGROW>
            cur_evt = struct();
            in_evt  = false;
        end
        ctx_list = '';
        [k, v] = split_key_val(t_str);
        if isempty(v)
            ctx_top = k;
        else
            ctx_top = '';
            Raw.(k) = parse_yaml_scalar_or_vec(v);
        end
        continue;
    end

    if strcmp(ctx_top, 'Slack_Labels_5') || strcmp(ctx_top, 'Hazard_Labels_7') || strcmp(ctx_top, 'Region_Labels_5')
        if strncmp(t_str, '- ', 2)
            item_val = parse_yaml_scalar_or_vec(strtrim(t_str(3:end)));
            Raw.(ctx_top){end + 1, 1} = char(item_val);
        end
        continue;
    end

    if strcmp(ctx_top, 'Events')
        if n_ind == 2 && strncmp(t_str, '- ', 2)
            if in_evt
                Raw.Events{end + 1, 1} = cur_evt; %#ok<AGROW>
            end
            cur_evt  = struct();
            in_evt   = true;
            ctx_list = '';
            rest_str = strtrim(t_str(3:end));
            if ~isempty(rest_str)
                [k, v] = split_key_val(rest_str);
                cur_evt.(k) = parse_yaml_scalar_or_vec(v);
            end
        elseif in_evt && n_ind >= 4
            if strncmp(t_str, '- ', 2) && ~isempty(ctx_list)
                item_val = parse_yaml_scalar_or_vec(strtrim(t_str(3:end)));
                cur_evt.(ctx_list){end + 1, 1} = char(item_val);
            else
                [k, v] = split_key_val(t_str);
                if isempty(v)
                    ctx_list = k;
                    cur_evt.(k) = {};
                else
                    ctx_list = '';
                    cur_evt.(k) = parse_yaml_scalar_or_vec(v);
                end
            end
        end
    end
end

if in_evt
    Raw.Events{end + 1, 1} = cur_evt;
end
end

function out = strip_yaml_comment(ln)
in_q = false;
out  = ln;
for k = 1:numel(ln)
    ch = ln(k);
    if ch == '"'
        if k == 1 || ln(k - 1) ~= '\'
            in_q = ~in_q;
        end
    elseif ch == '#' && ~in_q
        out = ln(1:(k - 1));
        return;
    end
end
end

function n = count_leading_spaces(ln)
n = 0;
for k = 1:numel(ln)
    if ln(k) == ' '
        n = n + 1;
    else
        break;
    end
end
end

function [k, v] = split_key_val(s)
idx = find(s == ':', 1, 'first');
if isempty(idx)
    error('IGWelfare:InvalidHistoricalShockYAML', 'Malformed YAML line missing colon: "%s".', s);
end
k = strtrim(s(1:(idx - 1)));
if idx < numel(s)
    v = strtrim(s((idx + 1):end));
else
    v = '';
end
end

function val = parse_yaml_scalar_or_vec(v)
if numel(v) >= 2 && v(1) == '"' && v(end) == '"'
    val = v(2:(end - 1));
    return;
end
if numel(v) >= 2 && v(1) == '[' && v(end) == ']'
    inner = strtrim(v(2:(end - 1)));
    if isempty(inner)
        val = [];
        return;
    end
    parts = strsplit(inner, ',');
    nums  = zeros(1, numel(parts));
    for i = 1:numel(parts)
        num_i = str2double(strtrim(parts{i}));
        if isnan(num_i)
            error('IGWelfare:InvalidHistoricalShockYAML', 'Non-numeric array entry in "%s".', v);
        end
        nums(i) = num_i;
    end
    val = nums;
    return;
end
num_v = str2double(v);
if ~isnan(num_v)
    val = num_v;
else
    val = v;
end
end

%% ========================================================================
%  FAIL-FAST SCHEMA & CONSERVATION VALIDATION
%% ========================================================================
function S = validate_and_pack_historical_events(Raw, req_profile_id, yaml_path, md5_hex)
if isempty(Raw.Schema_Version) || numel(Raw.Slack_Labels_5) ~= 5 || numel(Raw.Hazard_Labels_7) ~= 7
    error('IGWelfare:InvalidHistoricalShockSchema', ...
        'Top-level Schema_Version, Slack_Labels_5 (5), or Hazard_Labels_7 (7) invalid in %s.', yaml_path);
end
src_prof_chk  = char(Raw.Profile_ID);
if isempty(src_prof_chk)
    src_prof_chk = req_profile_id;
end
DS5_Exp       = Load_Empirical_Profile(src_prof_chk, '5reg');
Topo5_Exp     = Resolve_Region_Topology(DS5_Exp);
expected_reg5 = Topo5_Exp.Regions(:);
if numel(Raw.Region_Labels_5) ~= 5 || ~isequal(Raw.Region_Labels_5(:), expected_reg5)
    error('IGWelfare:InvalidHistoricalShockSchema', ...
        'Top-level Region_Labels_5 must match canonical 5-region order in %s.', yaml_path);
end

nE = numel(Raw.Events);
if nE ~= 6
    error('IGWelfare:InvalidHistoricalShockSchema', ...
        'Expected 6 canonical shock events in %s, found %d.', yaml_path, nE);
end

is_nz_ledger = strncmpi(src_prof_chk, 'NZ_', 3);
expected_ids = {'GFC_2008'; 'ChCh_2011'; 'Kaikoura_Wlg_2016'; 'COVID_2020'; 'Gabrielle_2023'; 'Hormuz_Closure'};
req_fields = { ...
    'Event_ID', 'Year', 'Event_Label', 'Event_Class', 'Epistemic_Status', ...
    'Nominal_GDP_Anchor_BNZD', 'Shock_Mix_Weights_7', 'Raw_Physical_Scale_Lambda', ...
    'S_Pre_5', 'S_Drawdown_5', 'S_Rebuilt_5', 'S_Unreplaced_5', ...
    'Event_Reg5_Share', 'Event_SubCell_Pop_Share_5', 'Event_Reg5_Rebuild_Focus', 'Spatial_Source_Anchor', ...
    'Empirical_Direct_Loss_BNZD', 'Empirical_Crown_Fiscal_PctGDP', ...
    'Empirical_Insurance_Reinsurance_BNZD', 'Empirical_NetDebt_Start_PctGDP', ...
    'Empirical_NetDebt_End_PctGDP', 'Empirical_Peak_GDP_Hit_Pct', ...
    'Onshore_Fuel_Days_Cover', 'Audit_Code', 'Tomography_ExAnte_Signal', ...
    'NZ_Actual_Action', 'NZ_Action_Confirmed_Or_Repudiated', ...
    'Model_Confirmed_Or_BlindSpot', 'Primary_Sources'};

Event_IDs      = cell(nE, 1);
Event_Labels   = cell(nE, 1);
Event_Classes  = cell(nE, 1);
Epistemic_Tags = cell(nE, 1);
Audit_Codes    = cell(nE, 1);
Tomography_Sig = cell(nE, 1);
Actual_Actions = cell(nE, 1);
Action_Audit   = cell(nE, 1);
Model_Audit    = cell(nE, 1);
Sources_Cell   = cell(nE, 1);

Years_6             = zeros(nE, 1);
Nom_GDP_BNZD_6      = zeros(nE, 1);
Lambda_6            = zeros(nE, 1);
Shock_Weights_6x7   = zeros(nE, 7);
S_Pre_6x5           = zeros(nE, 5);
S_Drawdown_6x5      = zeros(nE, 5);
S_Rebuilt_6x5       = zeros(nE, 5);
S_Unreplaced_6x5        = zeros(nE, 5);
S_Post_6x5              = zeros(nE, 5);
Event_Reg5_Share_6x5    = zeros(nE, 5);
Event_SubCell_Share_6x5 = zeros(nE, 5);
Event_Rebuild_Focus_6x5 = zeros(nE, 5);
Spatial_Anchors_Cell    = cell(nE, 1);
Emp_Loss_BNZD_6     = zeros(nE, 1);
Emp_Fiscal_PctGDP_6 = zeros(nE, 1);
Emp_Ins_BNZD_6      = zeros(nE, 1);
Emp_Debt0_PctGDP_6  = zeros(nE, 1);
Emp_Debt1_PctGDP_6  = zeros(nE, 1);
Emp_PeakGDP_Pct_6   = zeros(nE, 1);
Fuel_Days_Cover_6   = zeros(nE, 1);

for e = 1:nE
    Ev = normalize_hist_event_aliases_local(Raw.Events{e});
    Raw.Events{e} = Ev;
    for kf = 1:numel(req_fields)
        fn = req_fields{kf};
        if ~isfield(Ev, fn) || isempty(Ev.(fn))
            error('IGWelfare:InvalidHistoricalShockSchema', ...
                'Missing or empty required field "%s" on event #%d in %s.', fn, e, yaml_path);
        end
    end

    if is_nz_ledger && ~strcmp(Ev.Event_ID, expected_ids{e})
        error('IGWelfare:InvalidHistoricalShockSchema', ...
            'Event #%d ID "%s" does not match canonical sequence "%s".', e, Ev.Event_ID, expected_ids{e});
    elseif ~is_nz_ledger && (~ischar(Ev.Event_ID) || isempty(strtrim(Ev.Event_ID)))
        error('IGWelfare:InvalidHistoricalShockSchema', ...
            'Event #%d ID must be a non-empty string in %s.', e, yaml_path);
    end
    if ~ismember(Ev.Event_Class, {'Historical_Empirical', 'Chokepoint_Stress_Or_Live'})
        error('IGWelfare:InvalidHistoricalShockSchema', ...
            'Invalid Event_Class "%s" on %s.', Ev.Event_Class, Ev.Event_ID);
    end
    if ~ismember(Ev.Epistemic_Status, {'Out_Of_Sample', 'Calibration_Anchor'})
        error('IGWelfare:InvalidHistoricalShockSchema', ...
            'Invalid Epistemic_Status "%s" on %s.', Ev.Epistemic_Status, Ev.Event_ID);
    end

    w7 = double(Ev.Shock_Mix_Weights_7(:)');
    if numel(w7) ~= 7 || any(w7 < 0.0) || abs(sum(w7) - 1.0) > 1e-9
        error('IGWelfare:InvalidHistoricalShockSchema', ...
            'Shock_Mix_Weights_7 on %s must be 7 non-negative weights summing to 1.0.', Ev.Event_ID);
    end

    s_pre  = double(Ev.S_Pre_5(:)');
    s_used = double(Ev.S_Drawdown_5(:)');
    s_reb  = double(Ev.S_Rebuilt_5(:)');
    s_unr  = double(Ev.S_Unreplaced_5(:)');

    if numel(s_pre) ~= 5 || numel(s_used) ~= 5 || numel(s_reb) ~= 5 || numel(s_unr) ~= 5
        error('IGWelfare:InvalidHistoricalShockSchema', ...
            'Slack vectors on %s must all have length 5.', Ev.Event_ID);
    end
    all_s = [s_pre, s_used, s_reb, s_unr];
    if any(all_s < -1e-12) || any(all_s > 1.0 + 1e-12)
        error('IGWelfare:InvalidHistoricalShockSchema', ...
            'Slack entries on %s must lie in [0, 1].', Ev.Event_ID);
    end
    if max(abs(s_unr - (s_used - s_reb))) > 1e-12
        error('IGWelfare:SlackConservationBreach', ...
            'S_Unreplaced_5 != S_Drawdown_5 - S_Rebuilt_5 on %s.', Ev.Event_ID);
    end
    s_post = s_pre - s_used + s_reb;
    if any(s_post < -1e-12) || any(s_post > 1.0 + 1e-12)
        error('IGWelfare:SlackConservationBreach', ...
            'Post-shock slack S_Post_5 out of [0, 1] bounds on %s.', Ev.Event_ID);
    end
    if double(Ev.Raw_Physical_Scale_Lambda) <= 0.0 || double(Ev.Nominal_GDP_Anchor_BNZD) <= 0.0
        error('IGWelfare:InvalidHistoricalShockSchema', ...
            'Lambda and Nominal_GDP_Anchor_BNZD must be strictly positive on %s.', Ev.Event_ID);
    end

    reg5_sh = double(Ev.Event_Reg5_Share(:)');
    if numel(reg5_sh) ~= 5 || any(~isfinite(reg5_sh)) || any(reg5_sh < 0.0) || abs(sum(reg5_sh) - 1.0) > 1e-9
        error('IGWelfare:InvalidHistoricalShockSchema', ...
            'Event_Reg5_Share on %s must be 5 non-negative weights summing to 1.0.', Ev.Event_ID);
    end
    sub5_sh = double(Ev.Event_SubCell_Pop_Share_5(:)');
    if numel(sub5_sh) ~= 5 || any(~isfinite(sub5_sh)) || any(sub5_sh <= 0.0) || any(sub5_sh > 1.0)
        error('IGWelfare:InvalidHistoricalShockSchema', ...
            'Event_SubCell_Pop_Share_5 on %s must lie strictly in (0, 1].', Ev.Event_ID);
    end
    reb5_fc = double(Ev.Event_Reg5_Rebuild_Focus(:)');
    if numel(reb5_fc) ~= 5 || any(~isfinite(reb5_fc)) || any(reb5_fc <= 0.0)
        error('IGWelfare:InvalidHistoricalShockSchema', ...
            'Event_Reg5_Rebuild_Focus on %s must be 5 strictly positive weights.', Ev.Event_ID);
    end

    Event_IDs{e}          = char(Ev.Event_ID);
    Event_Labels{e}       = char(Ev.Event_Label);
    Event_Classes{e}      = char(Ev.Event_Class);
    Epistemic_Tags{e}     = char(Ev.Epistemic_Status);
    Audit_Codes{e}        = char(Ev.Audit_Code);
    Tomography_Sig{e}     = char(Ev.Tomography_ExAnte_Signal);
    Actual_Actions{e}     = char(Ev.NZ_Actual_Action);
    Action_Audit{e}       = char(Ev.NZ_Action_Confirmed_Or_Repudiated);
    Model_Audit{e}        = char(Ev.Model_Confirmed_Or_BlindSpot);
    Sources_Cell{e}       = Ev.Primary_Sources;

    Years_6(e)             = double(Ev.Year);
    Nom_GDP_BNZD_6(e)      = double(Ev.Nominal_GDP_Anchor_BNZD);
    Lambda_6(e)            = double(Ev.Raw_Physical_Scale_Lambda);
    Shock_Weights_6x7(e,:) = w7;
    S_Pre_6x5(e,:)         = s_pre;
    S_Drawdown_6x5(e,:)    = s_used;
    S_Rebuilt_6x5(e,:)     = s_reb;
    S_Unreplaced_6x5(e,:)        = s_unr;
    S_Post_6x5(e,:)              = s_post;
    Event_Reg5_Share_6x5(e,:)    = reg5_sh;
    Event_SubCell_Share_6x5(e,:) = sub5_sh;
    Event_Rebuild_Focus_6x5(e,:) = reb5_fc;
    Spatial_Anchors_Cell{e}      = char(Ev.Spatial_Source_Anchor);
    Emp_Loss_BNZD_6(e)     = double(Ev.Empirical_Direct_Loss_BNZD);
    Emp_Fiscal_PctGDP_6(e) = double(Ev.Empirical_Crown_Fiscal_PctGDP);
    Emp_Ins_BNZD_6(e)      = double(Ev.Empirical_Insurance_Reinsurance_BNZD);
    Emp_Debt0_PctGDP_6(e)  = double(Ev.Empirical_NetDebt_Start_PctGDP);
    Emp_Debt1_PctGDP_6(e)  = double(Ev.Empirical_NetDebt_End_PctGDP);
    Emp_PeakGDP_Pct_6(e)   = double(Ev.Empirical_Peak_GDP_Hit_Pct);
    Fuel_Days_Cover_6(e)   = double(Ev.Onshore_Fuel_Days_Cover);
end

if numel(unique(Event_IDs)) ~= nE
    error('IGWelfare:InvalidHistoricalShockSchema', 'Duplicate Event_ID detected in %s.', yaml_path);
end
if any(diff(Years_6) <= 0)
    error('IGWelfare:InvalidHistoricalShockSchema', 'Events in %s must be strictly chronological.', yaml_path);
end

% Verify Sequential Net-Slack Carryover Law: S_pre(e+1) == S_post(e) across e = 1..5
carry_resid_5x5 = S_Pre_6x5(2:end, :) - S_Post_6x5(1:(end - 1), :);
if max(abs(carry_resid_5x5(:))) > 1e-12
    error('IGWelfare:CarryoverConservationBreach', ...
        'Sequential carryover S_Pre(e+1) == S_Post(e) breached (max resid = %.3e).', ...
        max(abs(carry_resid_5x5(:))));
end

S = struct();
S.Schema_Version                     = char(Raw.Schema_Version);
S.Requested_Profile_ID               = req_profile_id;
S.Source_Profile_ID                  = char(Raw.Profile_ID);
S.YAML_Path                          = yaml_path;
S.Digest                             = md5_hex;
S.Baseline_Anchor_Year               = double(Raw.Baseline_Anchor_Year);
S.N_Events                           = nE;
S.Slack_Labels_5                     = Raw.Slack_Labels_5(:);
S.Hazard_Labels_7                    = Raw.Hazard_Labels_7(:);
S.Region_Labels_5                    = Raw.Region_Labels_5(:);
S.Event_IDs                          = Event_IDs;
S.Event_Labels                       = Event_Labels;
S.Event_Classes                      = Event_Classes;
S.Epistemic_Status                   = Epistemic_Tags;
S.Audit_Codes                        = Audit_Codes;
S.Years                              = Years_6;
S.Nominal_GDP_Anchor_BNZD            = Nom_GDP_BNZD_6;
S.Nominal_GDP_Anchor_BCurr           = Nom_GDP_BNZD_6;
S.Raw_Physical_Scale_Lambda          = Lambda_6;
S.Shock_Mix_Weights_6x7              = Shock_Weights_6x7;
S.S_Pre_6x5                          = S_Pre_6x5;
S.S_Drawdown_6x5                     = S_Drawdown_6x5;
S.S_Rebuilt_6x5                      = S_Rebuilt_6x5;
S.S_Unreplaced_6x5                   = S_Unreplaced_6x5;
S.S_Post_6x5                         = S_Post_6x5;
S.Event_Reg5_Share_6x5               = Event_Reg5_Share_6x5;
S.Event_Reg4_Share_6x4               = [Event_Reg5_Share_6x5(:, 1) + Event_Reg5_Share_6x5(:, 2), Event_Reg5_Share_6x5(:, 3:5)];
S.Event_SubCell_Pop_Share_6x5        = Event_SubCell_Share_6x5;
S.Event_Reg5_Rebuild_Focus_6x5       = Event_Rebuild_Focus_6x5;
S.Spatial_Source_Anchors             = Spatial_Anchors_Cell;
S.Empirical_Direct_Loss_BNZD           = Emp_Loss_BNZD_6;
S.Empirical_Direct_Loss_BCurr          = Emp_Loss_BNZD_6;
S.Empirical_Crown_Fiscal_PctGDP        = Emp_Fiscal_PctGDP_6;
S.Empirical_Insurance_Reinsurance_BNZD = Emp_Ins_BNZD_6;
S.Empirical_Insurance_Reinsurance_BCurr= Emp_Ins_BNZD_6;
S.Empirical_NetDebt_Start_PctGDP     = Emp_Debt0_PctGDP_6;
S.Empirical_NetDebt_End_PctGDP       = Emp_Debt1_PctGDP_6;
S.Empirical_Peak_GDP_Hit_Pct         = Emp_PeakGDP_Pct_6;
S.Onshore_Fuel_Days_Cover            = Fuel_Days_Cover_6;
S.Tomography_ExAnte_Signal           = Tomography_Sig;
S.NZ_Actual_Action                   = Actual_Actions;
S.Actual_Action                      = Actual_Actions;
S.NZ_Action_Confirmed_Or_Repudiated  = Action_Audit;
S.Action_Confirmed_Or_Repudiated     = Action_Audit;
S.Model_Confirmed_Or_BlindSpot       = Model_Audit;
S.Primary_Sources                    = Sources_Cell;
S.Events_Struct_Cell                 = Raw.Events;
S.Max_Carryover_Residual             = max(abs(carry_resid_5x5(:)));
end

%% ========================================================================
%  PURE CROSS-ENGINE RFC-1321 MD5 DIGEST (ZERO JAVA / ZERO SUBPROCESS)
%% ========================================================================
function hex_out = compute_md5_hex(msg_u8)
msg_u8  = uint8(msg_u8(:)');
n_bytes = numel(msg_u8);
bit_len = double(n_bytes) * 8.0;

rem_len = mod(n_bytes + 1, 64);
if rem_len <= 56
    n_zero = 56 - rem_len;
else
    n_zero = 120 - rem_len;
end

len_lo = mod(bit_len, 4294967296.0);
len_hi = floor(bit_len / 4294967296.0);
len_bytes = uint8([ ...
    mod(floor(len_lo / 1.0),        256.0), ...
    mod(floor(len_lo / 256.0),      256.0), ...
    mod(floor(len_lo / 65536.0),    256.0), ...
    mod(floor(len_lo / 16777216.0), 256.0), ...
    mod(floor(len_hi / 1.0),        256.0), ...
    mod(floor(len_hi / 256.0),      256.0), ...
    mod(floor(len_hi / 65536.0),    256.0), ...
    mod(floor(len_hi / 16777216.0), 256.0)]);

padded = [msg_u8, uint8(128), zeros(1, n_zero, 'uint8'), len_bytes];
n_blks = numel(padded) / 64;

K = uint32(floor(4294967296.0 * abs(sin(double(1:64)))));
S = [ ...
    7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, ...
    5,  9, 14, 20, 5,  9, 14, 20, 5,  9, 14, 20, 5,  9, 14, 20, ...
    4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, ...
    6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21];

a0 = uint32(1732584193); % 0x67452301
b0 = uint32(4023233417); % 0xefcdab89
c0 = uint32(2562383102); % 0x98badcfe
d0 = uint32(271733878);  % 0x10325476
m_all = uint32(4294967295);

p_dbl = reshape(double(padded), 4, []);
words = uint32(p_dbl(1, :) + 256.0 * p_dbl(2, :) + 65536.0 * p_dbl(3, :) + 16777216.0 * p_dbl(4, :));

for blk = 1:n_blks
    M = words(((blk - 1) * 16 + 1):(blk * 16));
    A = a0; B = b0; C = c0; D = d0;
    for k = 1:64
        i0 = k - 1;
        if i0 < 16
            F = bitor(bitand(B, C), bitand(bitxor(B, m_all), D));
            g = i0;
        elseif i0 < 32
            F = bitor(bitand(D, B), bitand(bitxor(D, m_all), C));
            g = mod(5 * i0 + 1, 16);
        elseif i0 < 48
            F = bitxor(bitxor(B, C), D);
            g = mod(3 * i0 + 5, 16);
        else
            F = bitxor(C, bitor(B, bitxor(D, m_all)));
            g = mod(7 * i0, 16);
        end
        sum_f = uint32(mod(double(A) + double(F) + double(K(k)) + double(M(g + 1)), 4294967296.0));
        sh    = S(k);
        rot_f = bitor(bitshift(sum_f, sh), bitshift(sum_f, sh - 32));
        A = D;
        D = C;
        C = B;
        B = uint32(mod(double(B) + double(rot_f), 4294967296.0));
    end
    a0 = uint32(mod(double(a0) + double(A), 4294967296.0));
    b0 = uint32(mod(double(b0) + double(B), 4294967296.0));
    c0 = uint32(mod(double(c0) + double(C), 4294967296.0));
    d0 = uint32(mod(double(d0) + double(D), 4294967296.0));
end

st = double([a0, b0, c0, d0]);
b_out = zeros(1, 16);
for j = 1:4
    v = st(j);
    b_out((j - 1) * 4 + 1) = mod(floor(v / 1.0),        256.0);
    b_out((j - 1) * 4 + 2) = mod(floor(v / 256.0),      256.0);
    b_out((j - 1) * 4 + 3) = mod(floor(v / 65536.0),    256.0);
    b_out((j - 1) * 4 + 4) = mod(floor(v / 16777216.0), 256.0);
end
hex_out = lower(reshape(dec2hex(b_out, 2)', 1, []));
end
function Ev = normalize_hist_event_aliases_local(Ev_In)
Ev = Ev_In;
pairs = { ...
    'Nominal_GDP_Anchor_BCurr',              'Nominal_GDP_Anchor_BNZD'; ...
    'Empirical_Direct_Loss_BCurr',           'Empirical_Direct_Loss_BNZD'; ...
    'Empirical_Insurance_Reinsurance_BCurr', 'Empirical_Insurance_Reinsurance_BNZD'; ...
    'Actual_Action',                         'NZ_Actual_Action'; ...
    'Action_Confirmed_Or_Repudiated',        'NZ_Action_Confirmed_Or_Repudiated'};
for k = 1:size(pairs, 1)
    f_curr = pairs{k, 1};
    f_leg  = pairs{k, 2};
    if isfield(Ev, f_curr) && ~isfield(Ev, f_leg)
        Ev.(f_leg) = Ev.(f_curr);
    elseif isfield(Ev, f_leg) && ~isfield(Ev, f_curr)
        Ev.(f_curr) = Ev.(f_leg);
    end
end
end
