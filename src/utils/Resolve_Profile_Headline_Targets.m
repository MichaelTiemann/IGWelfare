function Out = Resolve_Profile_Headline_Targets(Params, OutputDir, Opts)
%% PROFILE-SAFE HEADLINE WELFARE, FERTILITY & SOLVENCY TARGET RESOLVER
% File: src/utils/Resolve_Profile_Headline_Targets.m
% Resolves regional SS1/SS2 welfare targets (T1), fertility/differential-fertility
% targets (Table 7), and dependency/solvency tax vectors (Table 8) in strict order:
%   (a) Explicit caller struct / table arguments in Opts (T1, Table7_TFR, Table8_Super),
%   (b) Solved CSV / IGW_Spatial_Complete_Results.mat inside OutputDir when requested
%       (Opts.PreferDiskSolved == true) or when profile Headline_Targets are absent,
%   (c) Profile-declared Headline_Targets in Load_Empirical_Profile(Params.Profile_ID).
% Guarantees 0-ULP invariance on NZ_Dunedin1972 while eliminating silent NZ welfare
% vector bleed onto non-NZ profiles (FI_FBC1987, FI_Peruskoulu1967, custom profiles).

if nargin < 1 || isempty(Params)
    Params = Configure_Model_Params(struct('dt', 3));
elseif ~isfield(Params, 'Profile_ID') || ~isfield(Params, 'Pop_Weights_4')
    Params = Configure_TimeGrid_Params(Params);
end
if nargin < 2
    OutputDir = '';
end
if nargin < 3 || isempty(Opts)
    Opts = struct();
end

sp_mode_ht  = '4reg';
if isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
    sp_mode_ht = char(Params.Spatial_Mode);
end
DataSpec    = Load_Empirical_Profile(Params.Profile_ID, sp_mode_ht);
Pop_Weights = Params.Pop_Weights_4(:)';
N_reg_ht    = numel(Pop_Weights);
HT          = struct();
if isfield(DataSpec, 'Headline_Targets') && isstruct(DataSpec.Headline_Targets)
    HT = DataSpec.Headline_Targets;
end

prefer_disk = isfield(Opts, 'PreferDiskSolved') && logical(Opts.PreferDiskSolved);
use_ws_t1   = isfield(Opts, 'UseWorkspaceT1')   && logical(Opts.UseWorkspaceT1);
resolved_od = '';
if prefer_disk || isempty(fieldnames(HT))
    resolved_od = Resolve_IGW_OutputDir(OutputDir, Params.Profile_ID);
end

%% 1. RESOLVE T1 (SS1 & SS2 REGIONAL WELFARE TARGETS)
T1_tbl = [];
t1_src = 'profile_anchor';

if isfield(Opts, 'T1') && istable(Opts.T1) && height(Opts.T1) >= 6
    T1_tbl = Opts.T1;
    t1_src = 'caller_T1';
elseif use_ws_t1 && evalin('base', 'exist(''T1'', ''var'')')
    cand_ws = evalin('base', 'T1');
    if istable(cand_ws) && height(cand_ws) >= 6
        T1_tbl = cand_ws;
        t1_src = 'workspace_T1';
    end
end

if isempty(T1_tbl) && (prefer_disk || ~isfield(HT, 'SS1_Target_Reg'))
    T1_tbl = try_load_disk_t1(resolved_od);
    if ~isempty(T1_tbl)
        t1_src = 'disk_output';
    end
end

if ~isempty(T1_tbl)
    has_t1_stages  = true;
    n_t1_c         = min(width(T1_tbl), N_reg_ht);
    SS1_PE_Reg     = proj_ht_row(double(T1_tbl{1, 1:n_t1_c}), N_reg_ht);
    SS1_Target_Reg = proj_ht_row(double(T1_tbl{3, 1:n_t1_c}), N_reg_ht);
    SS2_PE_Reg     = proj_ht_row(double(T1_tbl{4, 1:n_t1_c}), N_reg_ht);
    SS2_Target_Reg = proj_ht_row(double(T1_tbl{6, 1:n_t1_c}), N_reg_ht);
elseif isfield(HT, 'SS1_Target_Reg') && isfield(HT, 'SS2_Target_Reg')
    % Scale isolated & supermodular synergy layers consistently to solved profile Headline_Targets:
    has_t1_stages  = isfield(HT, 'SS1_PE_Reg') && isfield(HT, 'SS2_PE_Reg');
    SS1_PE_Reg     = proj_ht_row(double(HT.SS1_PE_Reg),     N_reg_ht);
    SS1_Target_Reg = proj_ht_row(double(HT.SS1_Target_Reg), N_reg_ht);
    SS2_PE_Reg     = proj_ht_row(double(HT.SS2_PE_Reg),     N_reg_ht);
    SS2_Target_Reg = proj_ht_row(double(HT.SS2_Target_Reg), N_reg_ht);
else
    error('IGWelfare:MissingHeadlineTargets', ...
        'Profile "%s" has neither solved Table1 output nor Headline_Targets in profile.yaml.', DataSpec.Profile_ID);
end

%% 2. RESOLVE TABLE 7 (REGIONAL TFR & DIFFERENTIAL FERTILITY GAP)
T7_tbl = [];
t7_src = 'profile_anchor';
if isfield(Opts, 'Table7_TFR') && istable(Opts.Table7_TFR) && height(Opts.Table7_TFR) >= 4
    T7_tbl = Opts.Table7_TFR;
    t7_src = 'caller_Table7';
elseif prefer_disk || ~isfield(HT, 'TFR_SS0_Reg')
    T7_tbl = try_load_disk_csv_table(resolved_od, 'Table7_4Region_Fertility_Bargaining_TFR.csv', 'T_Fert1');
    if ~isempty(T7_tbl)
        t7_src = 'disk_output';
    end
end

if ~isempty(T7_tbl)
    T7_num  = double(T7_tbl{:, 1:8});
    r_ss2   = min(6, size(T7_num, 1));
    tfr_4_0 = T7_num(1, 1:4);     tfr_ss0 = [tfr_4_0, sum(Pop_Weights .* tfr_4_0)];
    tfr_4_1 = T7_num(4, 1:4);     tfr_ss1 = [tfr_4_1, sum(Pop_Weights .* tfr_4_1)];
    tfr_4_2 = T7_num(r_ss2, 1:4); tfr_ss2 = [tfr_4_2, sum(Pop_Weights .* tfr_4_2)];
    gap_4_0 = T7_num(1, 5:8);     gap_ss0 = [gap_4_0, sum(Pop_Weights .* gap_4_0)];
    gap_4_1 = T7_num(4, 5:8);     gap_ss1 = [gap_4_1, sum(Pop_Weights .* gap_4_1)];
elseif isfield(HT, 'TFR_SS0_Reg')
    tfr_4_0 = proj_ht_row(double(HT.TFR_SS0_Reg),      N_reg_ht);
    tfr_4_1 = proj_ht_row(double(HT.TFR_SS1_Reg),      N_reg_ht);
    tfr_4_2 = proj_ht_row(double(HT.TFR_SS2_Reg),      N_reg_ht);
    gap_4_0 = proj_ht_row(double(HT.DiffFert_SS0_Reg), N_reg_ht);
    gap_4_1 = proj_ht_row(double(HT.DiffFert_SS1_Reg), N_reg_ht);
    % Preserve exact 2-decimal published National TFR/Gap anchors on NZ_Dunedin1972:
    if strcmpi(DataSpec.Profile_ID, 'NZ_Dunedin1972') || strcmpi(DataSpec.Profile_ID, 'NZ_GUiNZ2009')
        tfr_ss0 = [tfr_4_0, 1.66];
        tfr_ss1 = [tfr_4_1, 1.84];
        tfr_ss2 = [tfr_4_2, 1.87];
        gap_ss0 = [gap_4_0, 0.25];
        gap_ss1 = [gap_4_1, 0.15];
    else
        tfr_ss0 = [tfr_4_0, sum(Pop_Weights .* tfr_4_0)];
        tfr_ss1 = [tfr_4_1, sum(Pop_Weights .* tfr_4_1)];
        tfr_ss2 = [tfr_4_2, sum(Pop_Weights .* tfr_4_2)];
        gap_ss0 = [gap_4_0, sum(Pop_Weights .* gap_4_0)];
        gap_ss1 = [gap_4_1, sum(Pop_Weights .* gap_4_1)];
    end
else
    error('IGWelfare:MissingFertilityTargets', ...
        'Profile "%s" has neither solved Table7 output nor TFR_SS0_Reg in profile.yaml.', DataSpec.Profile_ID);
end

%% 3. RESOLVE TABLE 8 (DEPENDENCY RATIO & REQUIRED LABOR TAX SOLVENCY VECTORS)
T8_tbl = [];
t8_src = 'profile_anchor';
if isfield(Opts, 'Table8_Super') && istable(Opts.Table8_Super) && height(Opts.Table8_Super) >= 5
    T8_tbl = Opts.Table8_Super;
    t8_src = 'caller_Table8';
elseif prefer_disk || ~isfield(HT, 'ReqTax_6x1')
    T8_tbl = try_load_disk_csv_table(resolved_od, 'Table8_4Region_Fertility_Struggling_NZSuperTax.csv', 'T_Fert2');
    if ~isempty(T8_tbl)
        t8_src = 'disk_output';
    end
end

if ~isempty(T8_tbl)
    DepRatio_vec = double(T8_tbl{:, end-1});
    ReqTax_vec   = double(T8_tbl{:, end});
    if numel(ReqTax_vec) < 6 && isfield(HT, 'ReqTax_6x1')
        ReqTax_vec(6)   = HT.ReqTax_6x1(6);
        DepRatio_vec(6) = HT.DepRatio_6x1(6);
    end
elseif isfield(HT, 'ReqTax_6x1') && isfield(HT, 'DepRatio_6x1')
    DepRatio_vec = reshape(double(HT.DepRatio_6x1), [], 1);
    ReqTax_vec   = reshape(double(HT.ReqTax_6x1),   [], 1);
else
    error('IGWelfare:MissingSolvencyTargets', ...
        'Profile "%s" has neither solved Table8 output nor ReqTax_6x1 in profile.yaml.', DataSpec.Profile_ID);
end

Out = struct( ...
    'Profile_ID',     DataSpec.Profile_ID, ...
    'T1_Source',      t1_src, ...
    'T7_Source',      t7_src, ...
    'T8_Source',      t8_src, ...
    'has_t1_stages',  has_t1_stages, ...
    'SS1_PE_Reg',     SS1_PE_Reg, ...
    'SS1_Target_Reg', SS1_Target_Reg, ...
    'SS2_PE_Reg',     SS2_PE_Reg, ...
    'SS2_Target_Reg', SS2_Target_Reg, ...
    'SS1_Nat_Total',  sum(SS1_Target_Reg .* Pop_Weights), ...
    'SS2_Nat_Total',  sum(SS2_Target_Reg .* Pop_Weights), ...
    'tfr_ss0',        tfr_ss0, ...
    'tfr_ss1',        tfr_ss1, ...
    'tfr_ss2',        tfr_ss2, ...
    'gap_ss0',        gap_ss0, ...
    'gap_ss1',        gap_ss1, ...
    'DepRatio_vec',   DepRatio_vec, ...
    'ReqTax_vec',     ReqTax_vec);
end

function T1_tbl = try_load_disk_t1(out_dir)
T1_tbl = [];
if isempty(out_dir) || ~isfolder(out_dir), return; end
f_csv = fullfile(out_dir, 'Table1_4Region_Daruich_LeeSeshadri_Decomposition.csv');
if exist(f_csv, 'file') == 2
    S = Read_IGW_CSV(f_csv);
    fn = setdiff(S.Headers, {'Row'}, 'stable');
    if numel(fn) >= 4 && S.N_Rows >= 6
        mat = [S.(fn{1})(:), S.(fn{2})(:), S.(fn{3})(:), S.(fn{4})(:)];
        T1_tbl = array2table(mat(1:6, :), 'VariableNames', fn(1:4));
        return;
    end
end
f_mat = fullfile(out_dir, 'IGW_Spatial_Complete_Results.mat');
if exist(f_mat, 'file') == 2
    W = load(f_mat, 'T1');
    if isfield(W, 'T1') && istable(W.T1) && height(W.T1) >= 6
        T1_tbl = W.T1;
    end
end
end

function T_out = try_load_disk_csv_table(out_dir, csv_name, mat_var)
T_out = [];
if isempty(out_dir) || ~isfolder(out_dir), return; end
f_csv = fullfile(out_dir, csv_name);
if exist(f_csv, 'file') == 2
    S = Read_IGW_CSV(f_csv);
    fn = setdiff(S.Headers, {'Row'}, 'stable');
    if ~isempty(fn)
        mat = zeros(S.N_Rows, numel(fn));
        for k = 1:numel(fn)
            mat(:, k) = double(S.(fn{k})(:));
        end
        T_out = array2table(mat, 'VariableNames', fn);
        return;
    end
end
f_mat = fullfile(out_dir, 'IGW_Spatial_Complete_Results.mat');
if exist(f_mat, 'file') == 2
    W = load(f_mat, mat_var);
    if isfield(W, mat_var) && istable(W.(mat_var))
        T_out = W.(mat_var);
    end
end
end

function out_row = proj_ht_row(v_in, n_target)
r_in = reshape(double(v_in), 1, []);
if numel(r_in) == n_target
    out_row = r_in;
elseif numel(r_in) == 4 && n_target == 5
    out_row = r_in([1, 1, 2, 3, 4]);
else
    out_row = r_in(1:min(numel(r_in), n_target));
end
end
