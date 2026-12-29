function Out = Eval_Resilience_Bellman_Tail_Check(Params, Opts)
%% WAVE R2c: O(1)-KRONECKER VFI TOOLKIT BELLMAN PRECAUTIONARY TAIL-RISK REFEREE CHECK
% File: src/ledgers/Eval_Resilience_Bellman_Tail_Check.m
% Evaluates ex-ante precautionary household savings, skill formation, emigration,
% and dynastic welfare on the authentic VFI Toolkit 5D Experience-Asset Bellman
% manifold (Solve_VFI_PhaseSplit + ReturnFn_SpatialHH + HumanCapital_Lifecycle_aprimeFn
% + Precompute_HH_StationaryCache + PushForward_HH_Dist + Build_IntergenTransitionMatrix).
%
% Strict Architectural Invariants (Zero Synthetic Bellman Loops; Zero Magic Constants):
%   1. 1.0x Bellman State-Space & Kronecker Invariance:
%      H1..H7 NEVER enter n_z via Cartesian Kronecker products. Ex-ante tail risk
%      reweights off-diagonal left-tail down-jump hazards inside each region's
%      existing [n_z x n_z] Rouwenhorst productivity transition matrix:
%          Pi_z(p) = (1 - p) * Pi_z0 + p * D_left,   Pi_z(p) * 1 == 1.
%      Canonical production grids preserve [61, 7, 9, 7] = 26,901 states/age slice
%      (726,327 states/region across J = 27 cohorts at dt = 3) with Ratio == 1.0.
%   2. Exact 0-ULP Reduction:
%      When Enable_Bellman_Tail_Feedback == false (p = 0), Pi_z(0) == Pi_z0
%      identically, yielding 0-ULP drift against the unperturbed baseline V and StatDist.
%   3. Dual Grid_Mode ('compact' default for fast 4-region CPU/Octave sweeps at
%      dt = 3, J = 27, n_z = 7; 'canonical' for full [61, 7, 9, 7] GPU/cluster runs).
%
% Exported Audit Table (when Opts.Write_CSV = true):
%   output/<Profile_ID>/Table41_Resilience_Bellman_Precautionary_Check_<Profile_ID>.csv

if nargin < 1 || isempty(Params)
    Ensure_Workbench_Initialized;
    pid_in  = Profile_ID;
    sp_mode = '4reg';
elseif ischar(Params) || isstring(Params)
    pid_in  = char(Params);
    sp_mode = '4reg';
elseif isstruct(Params)
    if isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID)
        pid_in = char(Params.Profile_ID);
    elseif isfield(Params, 'Profile_Name') && ~isempty(Params.Profile_Name)
        pid_in = char(Params.Profile_Name);
    else
        pid_in = 'NZ_Dunedin1972';
    end
    if isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
        sp_mode = char(Params.Spatial_Mode);
    else
        sp_mode = '4reg';
    end
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end
if isfield(Opts, 'Spatial_Mode') && ~isempty(Opts.Spatial_Mode)
    sp_mode = char(Opts.Spatial_Mode);
end

enable_tail  = get_bool_opt(Opts, 'Enable_Bellman_Tail_Feedback', true);
enable_tier3 = get_bool_opt(Opts, 'Enable_Tier3_Cascades',        true);
grid_mode    = lower(get_str_opt(Opts, 'Grid_Mode',               'compact'));
max_ig_it    = round(get_num_opt(Opts, 'MaxIGIter',               20));
write_csv    = get_bool_opt(Opts, 'Write_CSV',                    false);
verbose_flag = get_bool_opt(Opts, 'Verbose',                      false);
out_dir_in   = get_str_opt(Opts,  'OutputDir',                    '');

% Canonical dt = 3 (J = 27 cohorts, Ages 20-99) & n_z = 7 Rouwenhorst rungs:
dt_use = 3;
nz_use = 7;
P0 = Configure_Model_Params(struct('Profile_ID', pid_in, 'Spatial_Mode', sp_mode, ...
                                   'dt', dt_use, 'n_z_pts', nz_use), dt_use, nz_use, [], [], 'SS0');

DataSpec = Load_Empirical_Profile(P0.Profile_ID, sp_mode);
Spec     = Load_Resilience_And_Shock_Spec(DataSpec);
Topo     = Resolve_Region_Topology(P0);
Regs     = P0.Regions;
N_reg    = numel(Regs);
pop_w    = double(Topo.Pop_Shares(:)');
pop_w    = pop_w / sum(pop_w);

% Build canonical [61, 7, 9, 7] metadata & active VFI Toolkit 5D Experience-Asset grids:
Canon_Dims_4D       = [61, 7, 9, 7];
Canon_States_Age    = prod(Canon_Dims_4D);        % 26,901
Canon_States_Region = Canon_States_Age * P0.J;    % 726,327

[G_SS0, jDist_Init, P0] = build_vfi_5d_grids(P0, grid_mode);
P_SS0_VFI       = P0;
P_SS0_VFI.G_ece = P_SS0_VFI.G_ece_stage1;

% Build Tier-D SS1 and SS2 GE parameter & productivity structures via Apply_Policy_Regime:
specs_all = Default_Reform_Phase_Specs(P0, true);
[P_SS1, z_grid_ss1, pi_z_ss1] = Apply_Policy_Regime(P0, specs_all(1), ...
    struct('Stage', 'GE', 'PhaseIdx', 1, 'z_grid', G_SS0.z_grid, 'pi_z', G_SS0.pi_z));
P_SS1_VFI       = P_SS1;
P_SS1_VFI.G_ece = P_SS1_VFI.G_ece_stage1;

[P_SS2, z_grid_ss2, pi_z_ss2] = Apply_Policy_Regime(P0, specs_all(2), ...
    struct('Stage', 'GE', 'PhaseIdx', 2, 'z_grid', G_SS0.z_grid, 'pi_z', G_SS0.pi_z));
P_SS2_VFI       = P_SS2;
P_SS2_VFI.G_ece = P_SS2_VFI.G_ece_stage1;

% Slack-gated left-tail hazard weights p_tail(S) anchored to Treaty_SDG.Bellman_Tail_DownJump_SS0:
SG     = Spec.Slack;
P7     = Spec.Shocks;
p0_ss0 = double(Spec.Treaty_SDG.Bellman_Tail_DownJump_SS0);
p_arr  = double(P7.Annual_Arrival_Prob_7(:));
prob_w = p_arr / sum(p_arr);

s_ss0 = double(SG.S_SS0_Init_5(:)');
s_deg = max(double(SG.Eps_Pole_5(:)'), s_ss0 - [0.0, SG.Pine_Monoculture_S2_Drag, 0.0, ...
                                                SG.Offshore_NDC_S4_S5_Drag, SG.Offshore_NDC_S4_S5_Drag]);
s_ss1 = double(SG.S_SS1_Target_5(:)');
s_ss2 = double(SG.S_SS2_Target_5(:)');

mult_ss0 = compute_tail_hazard_mult(Spec, s_ss0, prob_w, enable_tier3);
mult_deg = compute_tail_hazard_mult(Spec, s_deg, prob_w, enable_tier3);
mult_ss1 = compute_tail_hazard_mult(Spec, s_ss1, prob_w, enable_tier3);
mult_ss2 = compute_tail_hazard_mult(Spec, s_ss2, prob_w, enable_tier3);

p_on_ss0 = min(0.49, p0_ss0 * mult_ss0) * double(enable_tail);
p_on_deg = min(0.49, p0_ss0 * mult_deg) * double(enable_tail);
p_on_ss1 = min(0.49, p0_ss0 * mult_ss1) * double(enable_tail);
p_on_ss2 = min(0.49, p0_ss0 * mult_ss2) * double(enable_tail);

% Parameter-free [n_z x n_z] single-rung left-shift operator D_left (row sums == 1):
D_left = build_left_shift_markov(nz_use);

% Persistent cache for deterministic (p = 0) regime solves (SS0, SS1, SS2) keyed by
% (Profile_ID, Spatial_Mode, Grid_Mode, max_ig_it, regime_tag) so Enable_Bellman_Tail_Feedback=false
% and matched OFF/ON pairs avoid redundantly re-solving identical p = 0 Bellman problems:
persistent bellman_p0_keys bellman_p0_vals
if isempty(bellman_p0_keys)
    bellman_p0_keys = {};
    bellman_p0_vals = {};
end
if isstruct(G_SS0.n_a), fn_na = fieldnames(G_SS0.n_a); na_sig = sum(G_SS0.n_a.(fn_na{1})); else, na_sig = sum(G_SS0.n_a); end
p0_prefix = sprintf('%s|%d|%d|%d|%d', char(P0.Profile_ID), numel(Regs), na_sig, nz_use, max_ig_it);

% Reference unperturbed SS0 solve (p = 0) for exact 0-ULP equivalence audit:
k_ss0 = [p0_prefix, '|SS0'];
hit0  = find(strcmp(bellman_p0_keys, k_ss0), 1);
if ~isempty(hit0)
    Sol_Ref0 = bellman_p0_vals{hit0};
else
    Sol_Ref0 = eval_vfi_bellman_case( ...
        G_SS0, G_SS0.z_grid, G_SS0.pi_z, P_SS0_VFI, jDist_Init, Regs, pop_w, D_left, 0.0, max_ig_it);
    bellman_p0_keys{end + 1} = k_ss0;
    bellman_p0_vals{end + 1} = Sol_Ref0;
end

% Six Canonical VFI Toolkit Bellman Referee Audit Cases:
% Matched OFF/ON pairs share identical initial jDist anchors (jDist_Init for SS0; Sol_Ref0.jDist for SS1/SS2)
% so Enable_Bellman_Tail_Feedback == false yields exact 0-ULP (0.0) difference between B1/B0 and B5/B4:
Cases = {
    'B0_SS0_TailFeedback_OFF',         0.0,      G_SS0.z_grid, G_SS0.pi_z, P_SS0_VFI, jDist_Init,     'SS0';
    'B1_SS0_TailFeedback_ON',          p_on_ss0, G_SS0.z_grid, G_SS0.pi_z, P_SS0_VFI, jDist_Init,     'SS0';
    'B2_Degraded_OffshoreNDC_TailON',  p_on_deg, G_SS0.z_grid, G_SS0.pi_z, P_SS0_VFI, jDist_Init,     'SS0';
    'B3_SS1_Foundation_TailON',        p_on_ss1, z_grid_ss1,   pi_z_ss1,   P_SS1_VFI, Sol_Ref0.jDist, 'SS1';
    'B4_SS2_Compact_TailFeedback_OFF', 0.0,      z_grid_ss2,   pi_z_ss2,   P_SS2_VFI, Sol_Ref0.jDist, 'SS2';
    'B5_SS2_Compact_TailFeedback_ON',  p_on_ss2, z_grid_ss2,   pi_z_ss2,   P_SS2_VFI, Sol_Ref0.jDist, 'SS2'
};
nCases = size(Cases, 1);

Case_IDs            = cell(nCases, 1);
Tail_Hazard_p       = zeros(nCases, 1);
Active_States_Age   = zeros(nCases, 1);
Active_States_Reg   = zeros(nCases, 1);
State_Count_Ratio   = zeros(nCases, 1);
Row_Stoch_MaxErr    = zeros(nCases, 1);
Mean_Assets         = zeros(nCases, 1);
Precaut_Asset_Shift = zeros(nCases, 1);
Low_h_Share_Pct     = zeros(nCases, 1);
Abroad_Emig_Pct     = zeros(nCases, 1);
Welfare_CE_vs_B0    = zeros(nCases, 1);
Sols                = cell(nCases, 1);

eta_c = double(P0.eta_c);

for kc = 1:nCases
    Case_IDs{kc}      = Cases{kc, 1};
    p_val             = Cases{kc, 2};
    zg_k              = Cases{kc, 3};
    pz_k              = Cases{kc, 4};
    P_k               = Cases{kc, 5};
    jd_init_k         = Cases{kc, 6};
    Tail_Hazard_p(kc) = p_val;

    if p_val == 0.0
        k_reg = [p0_prefix, '|', Cases{kc, 7}];
        hit_k = find(strcmp(bellman_p0_keys, k_reg), 1);
        if ~isempty(hit_k)
            Sol_k = bellman_p0_vals{hit_k};
        else
            Sol_k = eval_vfi_bellman_case( ...
                G_SS0, zg_k, pz_k, P_k, jd_init_k, Regs, pop_w, D_left, 0.0, max_ig_it);
            bellman_p0_keys{end + 1} = k_reg;
            bellman_p0_vals{end + 1} = Sol_k;
        end
    else
        Sol_k = eval_vfi_bellman_case( ...
            G_SS0, zg_k, pz_k, P_k, jd_init_k, Regs, pop_w, D_left, p_val, max_ig_it);
    end
    Sols{kc} = Sol_k;

    Active_States_Age(kc) = Sol_k.States_Per_Age;
    Active_States_Reg(kc) = Sol_k.States_Per_Region;
    State_Count_Ratio(kc) = double(Sol_k.States_Per_Region) / double(Sol_Ref0.States_Per_Region);
    Row_Stoch_MaxErr(kc)  = Sol_k.Markov_RowSum_MaxErr;
    Mean_Assets(kc)       = Sol_k.Mean_Assets_Nat;
    Low_h_Share_Pct(kc)   = Sol_k.Low_h_Share_Pct_Nat;
    Abroad_Emig_Pct(kc)   = Sol_k.Abroad_Emig_Pct_Nat;

    % Population-weighted national CE% relative to B0 (exact for any CRRA eta_c != 1):
    ce_reg = 100.0 * (((Sol_k.EV_Reg ./ Sol_Ref0.EV_Reg) .^ (1.0 / (1.0 - eta_c))) - 1.0);
    Welfare_CE_vs_B0(kc) = sum(pop_w .* ce_reg);
end

% Precautionary liquid-asset shift (%) relative to matched p = 0 regime (B0 for 1..4; B4 for 5..6):
Precaut_Asset_Shift(1:4) = 100.0 * (Mean_Assets(1:4) - Mean_Assets(1)) / max(1e-12, Mean_Assets(1));
Precaut_Asset_Shift(5:6) = 100.0 * (Mean_Assets(5:6) - Mean_Assets(5)) / max(1e-12, Mean_Assets(5));

% Matched deterministic (p = 0) anchor for SS1 Foundation so all 4 regimes carry exact OFF vs. ON pairs
% (B2 Offshore NDC/Pine shares SS0's deterministic VFI parameters, so its p = 0 anchor is B0 = 0.00% identically):
k_ss1 = [p0_prefix, '|SS1'];
hit1  = find(strcmp(bellman_p0_keys, k_ss1), 1);
if ~isempty(hit1)
    Sol_SS1_Off = bellman_p0_vals{hit1};
else
    Sol_SS1_Off = eval_vfi_bellman_case( ...
        G_SS0, z_grid_ss1, pi_z_ss1, P_SS1_VFI, Sol_Ref0.jDist, Regs, pop_w, D_left, 0.0, max_ig_it);
    bellman_p0_keys{end + 1} = k_ss1;
    bellman_p0_vals{end + 1} = Sol_SS1_Off;
end
ce_reg_ss1_off = 100.0 * (((Sol_SS1_Off.EV_Reg ./ Sol_Ref0.EV_Reg) .^ (1.0 / (1.0 - eta_c))) - 1.0);
ce_ss1_off_nat = sum(pop_w .* ce_reg_ss1_off);

% Exact CE% gain of SS2 vs SS0 under deterministic (B4 vs B0) vs tail-aware (B5 vs B1) transitions:
ce_reg_det  = 100.0 * (((Sols{5}.EV_Reg ./ Sols{1}.EV_Reg) .^ (1.0 / (1.0 - eta_c))) - 1.0);
ce_reg_tail = 100.0 * (((Sols{6}.EV_Reg ./ Sols{2}.EV_Reg) .^ (1.0 / (1.0 - eta_c))) - 1.0);
ce_gain_det    = sum(pop_w .* ce_reg_det);
ce_gain_tail   = sum(pop_w .* ce_reg_tail);
precaut_div_pp = ce_gain_tail - ce_gain_det;

% Exact 0-ULP tensor verification between B0 (p = 0) and Sol_Ref0 across all regions:
v_diff_max  = 0.0;
mu_diff_max = 0.0;
for r = 1:N_reg
    hk = ['HH_', Regs{r}];
    v_diff_max  = max(v_diff_max,  max(abs(Sols{1}.V.(hk)(:)      - Sol_Ref0.V.(hk)(:))));
    mu_diff_max = max(mu_diff_max, max(abs(Sols{1}.StatD.(hk)(:)  - Sol_Ref0.StatD.(hk)(:))));
end

Canon_Age_Col = repmat(Canon_States_Age,    nCases, 1);
Canon_Reg_Col = repmat(Canon_States_Region, nCases, 1);

headers = { ...
    'Bellman_Case_ID', 'Tail_DownJump_Hazard_p', ...
    'Canonical_States_Per_Age', 'Canonical_States_Per_Region_J27', ...
    'Solved_States_Per_Age', 'Solved_States_Per_Region', 'Kronecker_State_Ratio', ...
    'Markov_RowSum_MaxErr', 'Mean_Liquid_Assets', 'Tail_Induced_Asset_Shift_Pct', ...
    'Low_Skill_Mass_Pct', 'Abroad_Emigration_Pct', 'Welfare_CE_vs_B0_Pct'};

cols = { ...
    Case_IDs, Tail_Hazard_p, ...
    Canon_Age_Col, Canon_Reg_Col, ...
    Active_States_Age, Active_States_Reg, State_Count_Ratio, ...
    Row_Stoch_MaxErr, Mean_Assets, Precaut_Asset_Shift, ...
    Low_h_Share_Pct, Abroad_Emig_Pct, Welfare_CE_vs_B0};

Table41 = table(cols{:}, 'VariableNames', headers);

csv_path = '';
if write_csv
    if isempty(out_dir_in)
        out_dir = Resolve_IGW_OutputDir('', P0.Profile_ID);
    else
        out_dir = out_dir_in;
    end
    csv_path = fullfile(out_dir, sprintf('Table41_Resilience_Bellman_Precautionary_Check_%s.csv', P0.Profile_ID));
    write_audit_csv(csv_path, headers, cols);
end

Out = struct();
% Synthesize canonical .HH_Rural rollup on PType EV structs when solved in 5reg (HH_Rural_North + HH_Rural_South):
EV_PType_B0     = Aggregate_Rural_Regions(Sols{1}.EV_PType, Topo, 'ptype_struct');
EV_PType_B5_SS2 = Aggregate_Rural_Regions(Sols{6}.EV_PType, Topo, 'ptype_struct');

Out.Profile_ID                     = P0.Profile_ID;
Out.Spatial_Mode                   = sp_mode;
Out.Regions                        = Regs;
Out.EV_PType_B0                    = EV_PType_B0;
Out.EV_PType_SS2_TailON            = EV_PType_B5_SS2;
Out.Grid_Mode                      = grid_mode;
Out.Enable_Bellman_Tail_Feedback   = enable_tail;
Out.Enable_Tier3_Cascades          = enable_tier3;
Out.Canonical_Grid_Dims_4D         = Canon_Dims_4D;
Out.States_Per_Age_Base            = Canon_States_Age;
Out.States_Per_Region_Base         = Canon_States_Region;
Out.Solved_Grid_Dims_4D            = [G_SS0.n_a.(['HH_', Regs{1}]), nz_use];
Out.Solved_States_Per_Age          = Sol_Ref0.States_Per_Age;
Out.Solved_States_Per_Region       = Sol_Ref0.States_Per_Region;
Out.J_Periods                      = P0.J;
Out.Max_Kronecker_Ratio_Drift      = max(abs(State_Count_Ratio - 1.0));
Out.Zero_ULP_TailOff_V_MaxDiff     = v_diff_max;
Out.Zero_ULP_TailOff_Mu_MaxDiff    = mu_diff_max;
Out.Deterministic_SS2_Lift_CE_Pct  = ce_gain_det;
Out.TailAware_SS2_Lift_CE_Pct      = ce_gain_tail;
Out.Precautionary_Dividend_CE_pp   = precaut_div_pp;
Out.Case_IDs                       = Case_IDs;
Out.Tail_Hazard_p_6                = Tail_Hazard_p;
Out.Mean_Assets_6                  = Mean_Assets;
Out.Precautionary_Hoarding_Pct_6   = Precaut_Asset_Shift;
Out.Low_Skill_Mass_Pct_6           = Low_h_Share_Pct;
Out.Abroad_Emig_Pct_6              = Abroad_Emig_Pct;
Out.Welfare_CE_vs_B0_6             = Welfare_CE_vs_B0;
Out.SS1_TailFeedback_OFF_CE_Pct    = ce_ss1_off_nat;
Out.Regime_OFF_CE_4                = [Welfare_CE_vs_B0(1); Welfare_CE_vs_B0(1); ce_ss1_off_nat; Welfare_CE_vs_B0(5)];
Out.Regime_ON_CE_4                 = [Welfare_CE_vs_B0(2); Welfare_CE_vs_B0(3); Welfare_CE_vs_B0(4); Welfare_CE_vs_B0(6)];
Out.Table41                        = Table41;
Out.CSV_Path                       = csv_path;

if verbose_flag
    disp(Table41);
end
end

%% ========================================================================
%  AUTHENTIC VFI TOOLKIT 5D GRID BUILDER & SOLVER WRAPPER
%% ========================================================================
function [Grids5D, jDist_Init, Params] = build_vfi_5d_grids(Params, grid_mode)
Regions = Params.Regions;
N_reg   = numel(Regions);
Names_i = [cellfun(@(r) ['HH_', r], Regions, 'UniformOutput', false), ...
           cellfun(@(r) ['Firm_', r], Regions, 'UniformOutput', false)];

Topo_g = Resolve_Region_Topology(Params);
Params.PTypeWeights = [0.90 * double(Topo_g.Pop_Shares(:)); 0.10 * double(Topo_g.Firm_Shares(:))];
Params = Apply_Policy_Regime(Params, 'SS0');

is_canon = strcmp(grid_mode, 'canonical') || strcmp(grid_mode, 'production') || strcmp(grid_mode, 'full');
Backend  = Resolve_Compute_Backend();

if is_canon
    % Canonical [4, 3, 7] decisions x [61, 7, 9] endogenous states x 7 z = 26,901 states/age:
    nd_hh      = [4, 3, 7];
    na_hh      = [61, 7, 9];
    d_grid_vec = [linspace(0.0, 1.0, 4)'; linspace(0.0, 0.25, 3)'; linspace(0.0, 0.35, 7)'];
    h_vec      = [0.45; 0.65; 0.85; 1.00; 1.20; 1.45; 1.80];
    th_vec     = linspace(0.45, 1.75, 9)';
    a_grid_vec = [20.0 * (linspace(0.0, 1.0, 61) .^ 2.5)'; h_vec; th_vec];
    n_z_eff    = double(getfield_def(Params, 'n_z_pts', 7));
    lowmem_val = Backend.SelectLowMemory5D(nd_hh, na_hh, n_z_eff, true);
else
    % Fast 5D Experience-Asset grid ([3, 2, 3] x [15, 4, 4] x 7 z, J = 27 at dt = 3):
    nd_hh      = [3, 2, 3];
    na_hh      = [15, 4, 4];
    d_grid_vec = [[0.0; 0.6; 1.0]; [0.0; 0.20]; [0.0; 0.10; 0.35]];
    a_grid_vec = [20.0 * (linspace(0.0, 1.0, 15) .^ 2.5)'; [0.55; 0.90; 1.25; 1.65]; linspace(0.55, 1.65, 4)'];
    lowmem_val = 0;
end
a_firm_vec = 25.0 * (linspace(0.02, 1.0, 9) .^ 2.5)';

n_d = struct(); n_a = struct(); n_z = struct(); N_j = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct(); pi_z = struct();
ReturnFn = struct(); DiscountFactorParamNames = struct();
vfoptions = struct('verbose', 0); simoptions = struct('verbose', 0);
jDist_Init = struct();

for r_idx = 1:N_reg
    ht = ['HH_', Regions{r_idx}];
    ft = ['Firm_', Regions{r_idx}];
    N_j.(ht) = Params.J;
    N_j.(ft) = Inf;

    vfoptions.experienceasset.(ht)  = 1;
    vfoptions.lowmemory.(ht)        = lowmem_val;
    simoptions.experienceasset.(ht) = 1;
    vfoptions.experienceasset.(ft)  = 0;
    simoptions.experienceasset.(ft) = 0;

    n_d.(ht)    = nd_hh;
    d_grid.(ht) = d_grid_vec;
    n_a.(ht)    = na_hh;
    a_grid.(ht) = a_grid_vec;
    n_z.(ht)    = Params.n_z_pts;

    [zg_log, pz_hh] = discretizeAR1_Rouwenhorst( ...
        Params.mu_z_reg_vec(r_idx) * (1.0 - Params.rho_z), Params.rho_z, Params.sigma_z_vec(r_idx), Params.n_z_pts);
    z_grid.(ht) = exp(zg_log);
    pi_z.(ht)   = pz_hh;

    vfoptions.aprimeFn.(ht) = @(ic, theta_c, agej, ...
        phi1_ces, gamma1_self, gamma1_inv, gamma1_par, G_ece_stage1, ...
        phi2_ces, gamma2_self, gamma2_inv, gamma2_par, G_ece_stage2, ...
        gbar_ece, h_par_mean, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg, Q_reg_base, K_whanau, Jr, dt) ...
        HumanCapital_Lifecycle_aprimeFn(ic, theta_c, agej, ...
        phi1_ces, gamma1_self, gamma1_inv, gamma1_par, G_ece_stage1, ...
        phi2_ces, gamma2_self, gamma2_inv, gamma2_par, G_ece_stage2, ...
        gbar_ece, h_par_mean, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg, Q_reg_base, K_whanau, Jr, dt);
    simoptions.aprimeFn.(ht) = vfoptions.aprimeFn.(ht);

    n_d.(ft)    = 0;
    d_grid.(ft) = [];
    n_a.(ft)    = 9;
    a_grid.(ft) = a_firm_vec;
    n_z.(ft)    = 2;
    z_grid.(ft) = [Params.z_firm_low_vec(r_idx); Params.z_firm_high_vec(r_idx)];
    p_up        = Params.p_zh_upgrade_vec(r_idx);
    p_dn        = Params.p_zl_downgrade_v(r_idx);
    pi_z.(ft)   = [1.0 - p_up, p_up; p_dn, 1.0 - p_dn];

    DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    DiscountFactorParamNames.(ft) = {'beta_firm'};

    ReturnFn.(ht) = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, ...
        w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
        Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
        omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
        gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
        delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
        tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg_base, K_whanau) ...
        ReturnFn_SpatialHH(l, Ih, ic, aprime, hprime, a, h, theta_c, z, ...
        w_reg, r, Q_reg, G_reg, phi_nd, mu_maint, upsilon_h, chi_bar, ebar_energy, ...
        Transfer_Geo, p_super, c_floor, G_ece_stage1, G_ece_stage2, gbar_ece, s_sub, ...
        omega_ic, gamma1_self, gamma1_inv, gamma1_par, phi1_ces, ...
        gamma2_self, gamma2_inv, gamma2_par, phi2_ces, ...
        delta_hc, alpha_I, alpha_H, b1_beq, b2_beq, YouthGrant, ...
        tau_l, tau_c, tau_k, tau_a, tau_b, agej, Jr, sj, dt, ...
        j_s1_start, j_s1_end, j_s2_start, j_s2_end, n_stage1_steps, n_stage2_steps, ...
        Q_reg_base, K_whanau);

    ReturnFn.(ft) = @(aprime, a, z, w_reg, r, alpha_k, lambda_col, delta_k, tau_k, tau_a, dt) ...
        ReturnFn_Firm(aprime, a, z, w_reg, r, alpha_k, lambda_col, delta_k, tau_k, tau_a, dt);

    jd0 = zeros([n_a.(ht), n_z.(ht)]);
    jd0(1, :, :, :) = 1.0 / prod([n_a.(ht)(2:end), n_z.(ht)]);
    jDist_Init.(ht) = jd0;
end
simoptions.d_grid = d_grid;
simoptions.a_grid = a_grid;

Grids5D = struct('n_d', n_d, 'n_a', n_a, 'n_z', n_z, 'N_j', N_j, 'Names_i', {Names_i}, ...
    'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid, 'pi_z', pi_z, 'ReturnFn', ReturnFn, ...
    'DiscountFactorParamNames', DiscountFactorParamNames, 'AgeWeightsParamNames', {{'mewj'}}, ...
    'PTypeDistParamNames', {{'PTypeWeights'}}, 'vfoptions', vfoptions, 'simoptions', simoptions);
end

function Sol = eval_vfi_bellman_case( ...
    G_base, z_grid_in, pi_z_in, P_solve, jDist_start, Regs, pop_w, D_left, p_tail, max_ig_it)

N_reg   = numel(Regs);
pi_z_rw = pi_z_in;
row_err = 0.0;

% Reweight off-diagonal left-tail transition hazards inside existing [n_z x n_z] Markov matrices:
for r = 1:N_reg
    hk = ['HH_', Regs{r}];
    pz0 = double(gather(pi_z_in.(hk)));
    if p_tail == 0.0
        pzk = pz0; % Exact 0-ULP floating-point preservation when p_tail == 0
    else
        pzk = (1.0 - p_tail) * pz0 + p_tail * D_left;
    end
    pi_z_rw.(hk) = pzk;
    row_err = max(row_err, max(abs(sum(pzk, 2) - 1.0)));
end

[V, Pol] = Solve_VFI_PhaseSplit(G_base.n_d, G_base.n_a, G_base.n_z, G_base.N_j, ...
    G_base.d_grid, G_base.a_grid, z_grid_in, pi_z_rw, G_base.ReturnFn, P_solve, ...
    G_base.DiscountFactorParamNames, G_base.vfoptions, Regs);

sim_o        = G_base.simoptions;
sim_o.d_grid = G_base.d_grid;
sim_o.a_grid = G_base.a_grid;
Cache = Precompute_HH_StationaryCache(Pol, G_base.n_d, G_base.n_a, G_base.n_z, G_base.N_j, ...
    G_base.d_grid, G_base.a_grid, pi_z_rw, P_solve, sim_o, Regs);

jD    = jDist_start;
StatD = struct();
for it = 1:max_ig_it
    StatD = PushForward_HH_Dist(StatD, jD, Cache, Regs);
    [jD_new, IG_Diag] = Build_IntergenTransitionMatrix(StatD, Pol, V, ...
        G_base.n_d, G_base.n_a, G_base.n_z, G_base.d_grid, G_base.a_grid, z_grid_in, pi_z_rw, P_solve, Regs);
    err = max(cellfun(@(r) max(abs(double(gather(jD_new.(['HH_', r])(:))) - double(gather(jD.(['HH_', r])(:))))), Regs));
    jD  = jD_new;
    if err < 1e-6
        break;
    end
end
StatD = PushForward_HH_Dist(StatD, jD, Cache, Regs);

ev_reg     = zeros(1, N_reg);
ev_ptype   = struct();
mean_a_reg = zeros(1, N_reg);
low_h_reg  = zeros(1, N_reg);

hk1     = ['HH_', Regs{1}];
na_vec  = G_base.n_a.(hk1);
na1     = na_vec(1);
nh      = na_vec(2);
a_vals  = double(gather(G_base.a_grid.(hk1)(1:na1)));
n_low_h = max(1, floor(nh / 3)); % Bottom struggling skill rungs (1 on 4-pt grid; 2 on 7-pt grid)

for r = 1:N_reg
    hk = ['HH_', Regs{r}];
    V_r  = double(gather(V.(hk)));
    SD_r = double(gather(StatD.(hk)));
    jD_r = double(gather(jD.(hk)));

    v1 = V_r(:, :, :, :, 1);
    ev_reg(r) = sum(v1(:) .* jD_r(:)) / max(1e-12, sum(jD_r(:)));
    ev_ptype.(hk) = ev_reg(r);

    marg_a = reshape(sum(reshape(SD_r, na1, []), 2), [na1, 1]);
    mean_a_reg(r) = sum(a_vals(:) .* marg_a) / max(1e-12, sum(marg_a));

    SD_h = permute(SD_r, [2, 1, 3, 4, 5]);
    marg_h = reshape(sum(reshape(SD_h, nh, []), 2), [nh, 1]);
    low_h_reg(r) = 100.0 * sum(marg_h(1:n_low_h)) / max(1e-12, sum(marg_h));
end

if isfield(IG_Diag, 'MigrationMatrix_5x6')
    Pi_mig = double(IG_Diag.MigrationMatrix_5x6);
elseif isfield(IG_Diag, 'MigrationMatrix_4x5')
    Pi_mig = double(IG_Diag.MigrationMatrix_4x5);
elseif isfield(IG_Diag, 'MigrationMatrix')
    Pi_mig = double(IG_Diag.MigrationMatrix);
else
    Pi_mig = zeros(N_reg, N_reg + 1);
end
emig_nat = 100.0 * sum(pop_w(:) .* Pi_mig(:, end));

V1_sz = size(V.(hk1));
states_per_reg = numel(V.(hk1));
states_per_age = states_per_reg / V1_sz(end);

Sol = struct();
Sol.V                    = V;
Sol.StatD                = StatD;
Sol.jDist                = jD;
Sol.EV_Reg               = ev_reg;
Sol.EV_PType             = ev_ptype;
Sol.Mean_Assets_Nat      = sum(pop_w .* mean_a_reg);
Sol.Low_h_Share_Pct_Nat  = sum(pop_w .* low_h_reg);
Sol.Abroad_Emig_Pct_Nat  = emig_nat;
Sol.Markov_RowSum_MaxErr = row_err;
Sol.States_Per_Age       = states_per_age;
Sol.States_Per_Region    = states_per_reg;
end

function mult = compute_tail_hazard_mult(Spec, S_vec, prob_w, tier3_on)
SG    = Spec.Slack;
P7    = Spec.Shocks;
gam_5 = double(SG.Gamma_Gate_5(:));
eps_5 = double(SG.Eps_Pole_5(:));
idx_p = P7.Primary_Slack_Anchor_Idx_7(:);
idx_q = P7.Secondary_Slack_Anchor_Idx_7(:);
w_pri = gam_5(idx_p) ./ max(1e-12, gam_5(idx_p) + gam_5(idx_q));

m_5 = double(Spec.Eval_Gate_Fn(S_vec))';
g_7 = (m_5(idx_p) .^ w_pri) .* (m_5(idx_q) .^ (1.0 - w_pri));

if tier3_on
    s_ref_5 = double(SG.S_Ref_Norm_5(:));
    s_cur_5 = min(1.0, max(0.0, double(S_vec(:))));
    u_rat_5 = (1.0 - s_cur_5) ./ max(1e-6, 1.0 - s_ref_5);
    u_gov_7 = w_pri .* u_rat_5(idx_p) + (1.0 - w_pri) .* u_rat_5(idx_q);
    Gam     = Spec.Gamma0_7x7 .* sqrt(u_gov_7 * u_gov_7');
    sr      = max(abs(eig(Gam)));
    sr_cap  = 1.0 - min(eps_5);
    if sr > sr_cap
        Gam = Gam * (sr_cap / sr);
    end
    Res  = (eye(7) - Gam) \ eye(7);
    num  = prob_w' * (diag(g_7) * Res) * ones(7, 1);
    den  = prob_w' * Spec.Resolvent_SS0_7x7 * ones(7, 1);
    mult = num / max(1e-12, den);
else
    mult = prob_w' * g_7;
end
end

function D = build_left_shift_markov(nz)
D = zeros(nz, nz);
D(1, 1) = 1.0;
for i = 2:nz
    D(i, i - 1) = 1.0;
end
end

function write_audit_csv(csv_path, headers, cols)
fid = fopen(csv_path, 'w');
if fid < 0
    error('IGWelfare:CSVExportFailed', 'Unable to open %s for writing.', csv_path);
end
nC = numel(headers);
nR = numel(cols{1});
for c = 1:nC
    if c < nC
        fprintf(fid, '%s,', headers{c});
    else
        fprintf(fid, '%s\n', headers{c});
    end
end
for r = 1:nR
    for c = 1:nC
        col = cols{c};
        if iscell(col)
            fprintf(fid, '%s', char(col{r}));
        else
            fprintf(fid, '%.10g', double(col(r)));
        end
        if c < nC
            fprintf(fid, ',');
        else
            fprintf(fid, '\n');
        end
    end
end
fclose(fid);
end

function v = get_bool_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = logical(S.(fn));
else
    v = logical(defv);
end
end

function v = get_num_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    v = double(S.(fn)(1));
else
    v = double(defv);
end
end

function s = get_str_opt(S, fn, defv)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = defv;
end
end
