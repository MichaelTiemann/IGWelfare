function Out = Solve_Spatial_Hysteresis_FixedPoint(Params, Spatial_Ledger, Opts)
%% WAVE H2-C2: COUPLED DIXIT-PINDYCK DE-INDUSTRIALIZATION & GUMBEL DE-POPULATION FIXED POINT
% File: src/ledgers/Solve_Spatial_Hysteresis_FixedPoint.m
% Solves the clone-isolated joint hysteresis fixed point (w_pop, L_skill, omega_firm) via
% safeguarded Walker-Ni Anderson Acceleration, coupling:
%   1. Dixit-Pindyck Sunk-Cost Asymmetric Regional Firm Exit/Re-Entry (Firm_r Markov Pi_z).
%   2. Shared Commercial + Residential Fixed-Cost Denominator D_base(w_pop, omega_firm)
%      concentrating trunk overhead, municipal recovery debt service, and Wave H2-B uncapped
%      water utility carve-out surcharges onto remaining regional households.
%   3. Endogenous 5x6 Gumbel Migration & Skilled Cohort Hollowing (L_skill = w_skill_dom * s_skill),
%      optionally paired with Wave H2-A absorbing z_haz collateral lock-in when
%      Opts.Enable_Insurance_Retreat_Overlay = true.
%   4. Upstream Dual-Use Procurement & Ring-4 Clean-Exergy (phi_DC = 1, Sector 2) Stabilization
%      Floor keeping provincial tradable anchors inside their survival basin.
%
% Optional Audit Export (when Opts.Write_CSV = true):
%   output/<Profile_ID>/Table43D_Spatial_Hysteresis_FixedPoint_<Profile_ID>.csv

if nargin < 1 || isempty(Params)
    P_init = Ensure_Workbench_Initialized();
    pid_in = char(P_init.Profile_ID);
elseif ischar(Params) || isstring(Params)
    pid_in = char(Params);
else
    pid_in = char(Params.Profile_ID);
end

if nargin == 2 && isstruct(Spatial_Ledger) && ~isfield(Spatial_Ledger, 'S_Post_6x5x5')
    Opts           = Spatial_Ledger;
    Spatial_Ledger = [];
else
    if nargin < 2, Spatial_Ledger = []; end
    if nargin < 3 || isempty(Opts), Opts = struct(); end
end
caller_passed_sl_hm = ~isempty(Spatial_Ledger);

sp_mode      = '5reg';
grid_mode    = lower(get_str_opt_h2c(Opts, 'Grid_Mode',                  'compact'));
scope_mode   = lower(get_str_opt_h2c(Opts, 'Exception_Scope',            'on_breach'));
enable_tail  = get_bool_opt_h2c(Opts,      'Enable_Bellman_Tail_Feedback', true);
enable_tier3 = get_bool_opt_h2c(Opts,      'Enable_Tier3_Cascades',      true);
enable_haz   = get_bool_opt_h2c(Opts,      'Enable_Insurance_Retreat_Overlay', false);
enable_rcap  = get_bool_opt_h2c(Opts,      'Enable_Rates_Cap_In_Hysteresis',   true);
inc_pre_ss2  = get_bool_opt_h2c(Opts,      'Include_PreShock_SS2_Entry',       false);
max_ig_it    = round(get_num_opt_h2c(Opts, 'MaxIGIter',                  3.0 * 10.0));
write_csv    = get_bool_opt_h2c(Opts,      'Write_CSV',                  false);
verbose_flag = get_bool_opt_h2c(Opts,      'Verbose',                    false);
out_dir_in   = get_str_opt_h2c(Opts,       'OutputDir',                  '');

DataSpec = Load_Empirical_Profile(pid_in, sp_mode);
Spec     = Load_Resilience_And_Shock_Spec(DataSpec);
Topo5    = Resolve_Region_Topology(DataSpec);
Regs     = Topo5.Regions;
N_reg    = numel(Regs);
pop_w    = double(Topo5.Pop_Shares(:)');
pop_w    = pop_w / max(1e-15, sum(pop_w));

CH       = Spec.Coupled_Hysteresis;
SG       = Spec.Slack;
P7       = Spec.Shocks;
lam_fp   = get_num_opt_h2c(Opts, 'FixedPoint_Damping_Lambda',  CH.FixedPoint_Damping_Lambda);
tol_fp   = get_num_opt_h2c(Opts, 'FixedPoint_Convergence_Tol', CH.FixedPoint_Convergence_Tol);
max_fp   = round(get_num_opt_h2c(Opts, 'FixedPoint_Max_Outer_Iter', CH.FixedPoint_Max_Outer_Iter));

% Build cloned 5-region SS0 VFI shadow parameters & grids (1.0x default; 2.0x when enable_haz = true):
if ~ischar(Params) && ~isstring(Params) && isfield(Params, 'n_z_pts') && ...
   isfield(Params, 'Spatial_Mode') && strcmp(char(Params.Spatial_Mode), sp_mode) && isfield(Params, 'w_reg')
    P0 = Params;
else
    P_cfg  = Configure_Model_Params(struct('Profile_ID', pid_in, 'Spatial_Mode', sp_mode));
    dt_cfg = round(double(P_cfg.dt));
    nz_cfg = round(double(P_cfg.n_z_pts));
    P0     = Configure_Model_Params(struct('Profile_ID', pid_in, 'Spatial_Mode', sp_mode, ...
                                           'dt', dt_cfg, 'n_z_pts', nz_cfg), dt_cfg, nz_cfg, [], [], 'SS0');
end
nz_base = round(double(P0.n_z_pts));
dt_yrs  = double(P0.dt);

Haz_Grid_Opts = struct('Enable_Insurance_Retreat_Overlay', enable_haz, 'p_Retreat_Period_Reg', zeros(1, N_reg));
[G_Base, jDist_Init, P0_VFI, Canon_Meta] = Build_Resilience_VFI_Grids5D(P0, grid_mode, Haz_Grid_Opts);
P0_VFI.G_ece = P0_VFI.G_ece_stage1;
if enable_haz
    P0_VFI.n_z_pts = 2 * nz_base;
end

% Canonical post-grid in-session & atomic disk memoization (PType-struct safe; zero double() casts on struct fields):
force_recomp_hm = get_bool_opt_h2c(Opts, 'Force_Recompute', false);
use_cache_hm    = get_bool_opt_h2c(Opts, 'Use_Cache', true) && ~caller_passed_sl_hm;
live_exergy_hm  = get_bool_opt_h2c(Opts, 'Enable_Live_Exergy_Chokepoint', true);
use_memo_hm     = use_cache_hm && ~force_recomp_hm;
eng_tag_hm      = 'matlab';
if exist('OCTAVE_VERSION', 'builtin') ~= 0
    eng_tag_hm = 'octave';
end
igw_root_hm     = fileparts(fileparts(fileparts(mfilename('fullpath'))));
cache_dir_hm    = fullfile(igw_root_hm, 'cache', pid_in);
memo_key_hm     = '';
if use_memo_hm
    opts_rem_hm = Opts;
    known_io_hm = {'Write_CSV', 'Verbose', 'OutputDir', 'Force_Recompute', 'Use_Cache', ...
                   'Enable_Live_Exergy_Chokepoint', ...
                   'Grid_Mode', 'Exception_Scope', 'Enable_Bellman_Tail_Feedback', ...
                   'Enable_Tier3_Cascades', 'Enable_Insurance_Retreat_Overlay', ...
                   'Enable_Rates_Cap_In_Hysteresis', 'Include_PreShock_SS2_Entry', ...
                   'MaxIGIter', 'FixedPoint_Damping_Lambda', 'FixedPoint_Convergence_Tol', 'FixedPoint_Max_Outer_Iter'};
    for k_io_hm = 1:numel(known_io_hm)
        fn_io_hm = known_io_hm{k_io_hm};
        if isfield(opts_rem_hm, fn_io_hm)
            opts_rem_hm = rmfield(opts_rem_hm, fn_io_hm);
        end
    end
    if isfield(opts_rem_hm, 'Event_Indices') && ~isempty(opts_rem_hm.Event_Indices) && isnumeric(opts_rem_hm.Event_Indices)
        opts_rem_hm.Event_Indices = reshape(unique(round(double(opts_rem_hm.Event_Indices(:)))), 1, []);
    end
    if ~isempty(fieldnames(opts_rem_hm))
        opts_rem_hm = orderfields(opts_rem_hm);
    end
    memo_sig_hm              = struct();
    memo_sig_hm.Profile_ID   = pid_in;
    memo_sig_hm.Digest       = DataSpec.Digest;
    memo_sig_hm.Grid_Mode    = grid_mode;
    memo_sig_hm.Scope_Mode   = scope_mode;
    memo_sig_hm.n_d          = G_Base.n_d;
    memo_sig_hm.n_a          = G_Base.n_a;
    memo_sig_hm.n_z          = G_Base.n_z;
    memo_sig_hm.N_j          = G_Base.N_j;
    memo_sig_hm.P0_VFI       = P0_VFI;
    memo_sig_hm.CH_Spec      = CH;
    memo_sig_hm.SG_Spec      = SG;
    memo_sig_hm.P7_Spec      = P7;
    memo_sig_hm.enable_tail  = enable_tail;
    memo_sig_hm.enable_tier3 = enable_tier3;
    memo_sig_hm.enable_haz   = enable_haz;
    memo_sig_hm.enable_rcap  = enable_rcap;
    memo_sig_hm.live_exergy  = live_exergy_hm;
    memo_sig_hm.inc_pre_ss2  = inc_pre_ss2;
    memo_sig_hm.max_ig_it    = max_ig_it;
    memo_sig_hm.lam_fp       = lam_fp;
    memo_sig_hm.tol_fp       = tol_fp;
    memo_sig_hm.max_fp       = max_fp;
    memo_sig_hm.Extra_Opts   = opts_rem_hm;
    memo_key_hm = ['H_', IGW_MD5_Hex(memo_sig_hm)];
    memo_map_hm = getappdata(0, 'IGW_HYSTERESIS_MEMO');
    if isstruct(memo_map_hm) && isfield(memo_map_hm, memo_key_hm)
        Out = memo_map_hm.(memo_key_hm);
        if isfield(Out, 'Write_CSV')
            Out.Write_CSV = write_csv;
        end
        if write_csv
            out_dir_hm = Resolve_IGW_OutputDir(out_dir_in, pid_in);
            csv_hit_hm = fullfile(out_dir_hm, sprintf('Table43D_Spatial_Hysteresis_FixedPoint_%s.csv', pid_in));
            writetable(Out.Table43D, csv_hit_hm);
            if isfield(Out, 'CSV_Path')
                Out.CSV_Path = csv_hit_hm;
            end
        end
        return;
    end
end

D_left  = build_left_shift_markov_h2c(nz_base);
eta_c   = double(P0_VFI.eta_c);
p0_ss0  = double(Spec.Treaty_SDG.Bellman_Tail_DownJump_SS0);
p_cap   = double(SG.Bellman_Tail_Hazard_Cap);
p_arr   = double(P7.Annual_Arrival_Prob_7(:));
prob_w  = p_arr / max(1e-15, sum(p_arr));

q_reg_5     = cellfun(@(r) double(P0_VFI.Q_reg.(['HH_', r])), Regs);
w_reg_0_row = cellfun(@(r) double(P0_VFI.w_reg.(['HH_', r])), Regs);
pz0_7_c     = cellfun(@(r) extract_clean_pz_h2c(double(gather(G_Base.pi_z.(['HH_', r]))), nz_base), Regs, 'UniformOutput', false);

p_up0_row   = double(P0_VFI.p_zh_upgrade_vec(:)');
p_dn0_row   = double(P0_VFI.p_zl_downgrade_v(:)');
omega0_row  = p_up0_row ./ max(1e-12, p_up0_row + p_dn0_row);
Pi_Firm0_3d = [reshape(1.0 - p_up0_row, [1, 1, N_reg]), reshape(p_up0_row, [1, 1, N_reg]); ...
               reshape(p_dn0_row, [1, 1, N_reg]),       reshape(1.0 - p_dn0_row, [1, 1, N_reg])];

s_ss0_Rx5 = repmat(double(SG.S_SS0_Init_5(:)'), N_reg, 1);
Hz_Zero   = Compute_Insurance_Retreat_Spec_And_Markov( ...
    Spec, s_ss0_Rx5, s_ss0_Rx5, ones(N_reg, 1), prob_w', q_reg_5, double(SG.Phi5_S5_National_Grant_SS1), dt_yrs);

% Baseline B0 solve & continuous skill/demographic anchor (with MD5 memory + disk cache):
b0_sig_hm             = struct();
b0_sig_hm.Schema      = 'H2C2_B0_v1';
b0_sig_hm.Engine      = eng_tag_hm;
b0_sig_hm.Profile_ID  = pid_in;
b0_sig_hm.Digest      = DataSpec.Digest;
b0_sig_hm.Grid_Mode   = grid_mode;
b0_sig_hm.n_d         = G_Base.n_d;
b0_sig_hm.n_a         = G_Base.n_a;
b0_sig_hm.n_z         = G_Base.n_z;
b0_sig_hm.N_j         = G_Base.N_j;
b0_sig_hm.P0_VFI      = P0_VFI;
b0_sig_hm.CH_Spec     = CH;
b0_sig_hm.SG_Spec     = SG;
b0_sig_hm.P7_Spec     = P7;
b0_sig_hm.pz0_7_c     = pz0_7_c;
b0_sig_hm.pop_w       = pop_w;
b0_sig_hm.D_left      = D_left;
b0_sig_hm.Pi_Firm0_3d = Pi_Firm0_3d;
b0_sig_hm.Hz_Zero     = Hz_Zero;
b0_sig_hm.nz_base     = nz_base;
b0_sig_hm.enable_haz  = enable_haz;
b0_sig_hm.max_ig_it   = max_ig_it;
b0_digest_hm          = IGW_MD5_Hex(sanitize_hash_tree_h2c(b0_sig_hm));
b0_key_hm             = ['B0_', b0_digest_hm];
b0_file_hm            = fullfile(cache_dir_hm, ['Cache_Hyst_', b0_key_hm, '.mat']);

Sol_B0    = [];
b0_hit_hm = false;
if use_memo_hm
    b0_map_hm = getappdata(0, 'IGW_HYST_B0_MEMO');
    if isstruct(b0_map_hm) && isfield(b0_map_hm, b0_key_hm)
        Sol_B0    = b0_map_hm.(b0_key_hm);
        b0_hit_hm = true;
    elseif isfile(b0_file_hm)
        [b0_hit_hm, Sol_B0] = load_verified_cache_h2c(b0_file_hm, b0_digest_hm);
        if b0_hit_hm
            Sol_B0.jDist = match_jdist_device_h2c(Sol_B0.jDist, jDist_Init, Regs);
            if ~isstruct(b0_map_hm), b0_map_hm = struct(); end
            b0_map_hm.(b0_key_hm) = Sol_B0;
            setappdata(0, 'IGW_HYST_B0_MEMO', b0_map_hm);
        end
    end
end
if ~b0_hit_hm
    Sol_B0_Full = solve_coupled_bellman_once( ...
        G_Base, pz0_7_c, P0_VFI, jDist_Init, Regs, pop_w, D_left, zeros(1, N_reg), ...
        Pi_Firm0_3d, Hz_Zero, [], nz_base, enable_haz, double(CH.High_Skill_Grid_Share), max_ig_it);
    Sol_B0 = rmfield(Sol_B0_Full, {'V', 'StatD'});
    if use_cache_hm
        b0_map_hm = getappdata(0, 'IGW_HYST_B0_MEMO');
        if ~isstruct(b0_map_hm), b0_map_hm = struct(); end
        b0_map_hm.(b0_key_hm) = Sol_B0;
        setappdata(0, 'IGW_HYST_B0_MEMO', b0_map_hm);
        save_atomic_cache_h2c(cache_dir_hm, b0_file_hm, b0_digest_hm, Sol_B0);
    end
end

Pi_mig_B0    = Sol_B0.MigrationMatrix;
w_stat_B0    = stationary_domestic_pop_vec(Pi_mig_B0, pop_w);
L_skill_base = pop_w .* Sol_B0.High_Skill_Share_Reg;

Events_List = build_hysteresis_event_packets( ...
    pid_in, sp_mode, DataSpec, Spec, Spatial_Ledger, Opts, scope_mode, enable_tail, enable_tier3, N_reg);

nT = numel(Events_List);
if nT == 0
    Out = struct( ...
        'Profile_ID',          pid_in, ...
        'Spatial_Mode',        sp_mode, ...
        'Grid_Mode',           grid_mode, ...
        'Triggered_Count',     0, ...
        'Table43D',            table(), ...
        'CSV_Path',            '');
    return;
end

Base_Rates_Ledger = [];
if enable_rcap
    Base_Rates_Ledger = Compute_Local_Rates_And_Infra_Dividend_Ledger( ...
        struct('Profile_ID', pid_in, 'Spatial_Mode', sp_mode), ...
        struct('Enable_Rates_Cap_Sidecar', true, 'Resilience_Spec', Spec));
end

Stab_None  = Build_Hysteresis_Stabilization_Floor(P0_VFI, Spec, 'none');
Stab_Floor = Build_Hysteresis_Stabilization_Floor(P0_VFI, Spec, 'Integrated_Stewardship_Floor');

Regime_Names = { ...
    'Devolved_StatusQuo_Capped'; ...
    'Crown_Backstop_Only'; ...
    'Integrated_Stewardship_Floor'};
if inc_pre_ss2
    Regime_Names{end + 1} = 'PreShock_SS2_Entry';
end
nRegimes = numel(Regime_Names);
nRows    = nT * nRegimes;

Evt_Idx_Col      = zeros(nRows, 1);
Evt_ID_Col       = cell(nRows, 1);
Year_Col         = zeros(nRows, 1);
Ep_Reg_Col       = cell(nRows, 1);
Regime_Col       = cell(nRows, 1);
Phi5_Col         = zeros(nRows, 1);
Ep_S14_Eff_Col   = zeros(nRows, 1);
Ep_Om0_Col       = zeros(nRows, 1);
Ep_OmFP_Col      = zeros(nRows, 1);
Ep_WageMult_Col  = zeros(nRows, 1);
Ep_TaxDenom_Col  = zeros(nRows, 1);
Ep_EbarEff_Col   = zeros(nRows, 1);
Ep_OutMig_Col    = zeros(nRows, 1);
Ep_PopDrift_Col  = zeros(nRows, 1);
Ep_SkillDrf_Col  = zeros(nRows, 1);
Ep_CE_Col        = zeros(nRows, 1);
Nat_CE_Col       = zeros(nRows, 1);
FP_Iter_Col      = zeros(nRows, 1);
FP_Resid_Col     = zeros(nRows, 1);
State_Rat_Col    = zeros(nRows, 1);
Row_Err_Col      = zeros(nRows, 1);

Canon_States_Reg = Canon_Meta.Canonical_States_Region;
if isfield(Opts, 'Precomputed_Sol_B0') && ~isempty(Opts.Precomputed_Sol_B0) && ...
   isfield(Opts.Precomputed_Sol_B0, 'States_Per_Region')
    Ref_States_1x = double(Opts.Precomputed_Sol_B0.States_Per_Region);
else
    Ref_States_1x = double(Sol_B0.States_Per_Region) / (1.0 + double(enable_haz));
end

Event_Details = cell(nT, 1);
phi_loc_val   = double(SG.Phi5_S5_Local_StandAlone);
phi_nat_val   = double(SG.Phi5_S5_National_Grant_SS1);

r_mun_loc     = double(SG.Local_Emergency_Real_Coupon_Rate);
H_rec_loc     = double(SG.Local_Emergency_Recovery_Horizon_Yrs);
ann_rec_loc   = (1.0 - ((1.0 + r_mun_loc) ^ (-H_rec_loc))) / max(1e-9, r_mun_loc);
life_yrs_loc  = double(G_Base.N_j.(['HH_', Regs{1}])) * dt_yrs;
ann_life_loc  = (1.0 - ((1.0 + r_mun_loc) ^ (-life_yrs_loc))) / max(1e-9, r_mun_loc);
omega_life    = min(1.0, ann_rec_loc / max(1e-9, ann_life_loc));

if isfield(Opts, 'Initial_Firm_High_Share_Reg') && ~isempty(Opts.Initial_Firm_High_Share_Reg)
    om_hist_init = reshape(double(Opts.Initial_Firm_High_Share_Reg), [1, N_reg]);
else
    om_hist_init = omega0_row;
end

row_ptr   = 0;
m_aa_keep = 4;

for kt = 1:nT
    Pkt   = Events_List{kt};
    ep_r  = Pkt.Epicentre_Idx;
    w_ray = Pkt.w_Ray_1x7;

    [mun_ebar_row, wat_ebar_row, ds1_cann_col] = eval_event_rates_cap_wedges_h2c( ...
        P0_VFI, DataSpec, Spec, Base_Rates_Ledger, Pkt.Cum_Rates_StandAlone_Row, ...
        w_reg_0_row, omega_life, enable_rcap, enable_tail);

    % Physical slack lives in [0, 1]; Spec.Eval_Gate_Fn adds Eps_Pole_5 internally, so clamp at 0.0 (never lift 0.0 -> eps_s1):
    S_sub_dev      = Pkt.S_Sub_Loc_Rx5;
    S_cmp_dev      = Pkt.S_Cmp_Loc_Rx5;
    S_sub_dev(:,1) = max(0.0, S_sub_dev(:, 1) - ds1_cann_col);
    S_cmp_dev(:,1) = max(0.0, S_cmp_dev(:, 1) - ds1_cann_col);

    Reg_Results = cell(nRegimes, 1);

    for kr = 1:nRegimes
        reg_name = Regime_Names{kr};
        if kr == 1
            phi5_use   = phi_loc_val;
            S_sub_use  = S_sub_dev;
            S_cmp_use  = S_cmp_dev;
            S_tsub_use = Pkt.S_Trough_Sub_Loc_Rx5;
            S_tcmp_use = Pkt.S_Trough_Cmp_Loc_Rx5;
            alp_use    = Pkt.Alp_Loc_R;
            mun_eb_use = mun_ebar_row;
            wat_eb_use = wat_ebar_row;
            Stab_use   = Stab_None;
        elseif kr == 2
            phi5_use   = phi_nat_val;
            S_sub_use  = Pkt.S_Sub_Nat_Rx5;
            S_cmp_use  = Pkt.S_Cmp_Nat_Rx5;
            S_tsub_use = Pkt.S_Trough_Sub_Nat_Rx5;
            S_tcmp_use = Pkt.S_Trough_Cmp_Nat_Rx5;
            alp_use    = Pkt.Alp_Nat_R;
            mun_eb_use = zeros(1, N_reg);
            wat_eb_use = zeros(1, N_reg);
            Stab_use   = Stab_None;
        elseif kr == 3
            phi5_use   = phi_nat_val;
            S_sub_use  = Pkt.S_Sub_Nat_Rx5;
            S_cmp_use  = Pkt.S_Cmp_Nat_Rx5;
            S_tsub_use = Pkt.S_Trough_Sub_Nat_Rx5;
            S_tcmp_use = Pkt.S_Trough_Cmp_Nat_Rx5;
            alp_use    = Pkt.Alp_Nat_R;
            mun_eb_use = zeros(1, N_reg);
            wat_eb_use = zeros(1, N_reg);
            Stab_use   = Stab_Floor;
        else
            phi5_use   = phi_nat_val;
            S_sub_use  = Pkt.S_Sub_PreSS2_Rx5;
            S_cmp_use  = Pkt.S_Cmp_PreSS2_Rx5;
            S_tsub_use = Pkt.S_Trough_Sub_PreSS2_Rx5;
            S_tcmp_use = Pkt.S_Trough_Cmp_PreSS2_Rx5;
            alp_use    = Pkt.Alp_PreSS2_R;
            mun_eb_use = zeros(1, N_reg);
            wat_eb_use = zeros(1, N_reg);
            Stab_use   = Stab_Floor;
        end

        s4b_cl = double(Stab_use.S4B_Renewal_Closure_01);
        if s4b_cl > 0.0
            s_trg_mat  = repmat(double(Stab_use.S_Target_SS1_5(:)'), N_reg, 1);
            S_sub_tail = S_sub_use + s4b_cl * max(0.0, s_trg_mat - S_sub_use);
            S_cmp_tail = S_cmp_use + s4b_cl * max(0.0, s_trg_mat - S_cmp_use);
        else
            S_sub_tail = S_sub_use;
            S_cmp_tail = S_cmp_use;
        end

        m_reg_col = alp_use .* eval_tail_mult_h2c_batch(Spec, S_sub_tail, prob_w, enable_tier3) ...
                  + (1.0 - alp_use) .* eval_tail_mult_h2c_batch(Spec, S_cmp_tail, prob_w, enable_tier3);
        p_tail_5  = min(p_cap, p0_ss0 * m_reg_col') * double(enable_tail);

        if enable_haz
            % Stock-aware, restock-blind private underwriting: price from realized event-trough slack
            % (invariant to ex-post Phi_5 restocking on kr=1..3; stock-aware of pre-shock SS2 buffers on kr=4):
            if kr == 4
                Hz_use = Compute_Insurance_Retreat_Spec_And_Markov( ...
                    Spec, Pkt.S_Trough_Sub_PreSS2_Rx5, Pkt.S_Trough_Cmp_PreSS2_Rx5, Pkt.Alp_PreSS2_R, w_ray, q_reg_5, phi5_use, dt_yrs);
            else
                Hz_use = Compute_Insurance_Retreat_Spec_And_Markov( ...
                    Spec, Pkt.S_Trough_Sub_Nat_Rx5, Pkt.S_Trough_Cmp_Nat_Rx5, Pkt.Alp_Nat_R, w_ray, q_reg_5, phi5_use, dt_yrs);
            end
        else
            Hz_use = Hz_Zero;
        end

        % Per-(Event, Regime) MD5 cache check over exact post-packet fixed-point inputs:
        er_sig_hm             = struct();
        er_sig_hm.Schema      = 'H2C2_ER_v1';
        er_sig_hm.B0_Digest   = b0_digest_hm;
        er_sig_hm.Regime_Name = reg_name;
        er_sig_hm.phi5_use    = phi5_use;
        er_sig_hm.S_sub_use   = S_sub_use;
        er_sig_hm.S_cmp_use   = S_cmp_use;
        er_sig_hm.S_tsub_use  = S_tsub_use;
        er_sig_hm.S_tcmp_use  = S_tcmp_use;
        er_sig_hm.alp_use     = alp_use;
        er_sig_hm.mun_eb_use  = mun_eb_use;
        er_sig_hm.wat_eb_use  = wat_eb_use;
        er_sig_hm.Stab_use    = Stab_use;
        er_sig_hm.p_tail_5    = p_tail_5;
        er_sig_hm.Hz_use      = Hz_use;
        er_sig_hm.om_hist     = om_hist_init;
        er_sig_hm.omega0_row  = omega0_row;
        er_sig_hm.lam_fp      = lam_fp;
        er_sig_hm.tol_fp      = tol_fp;
        er_sig_hm.max_fp      = max_fp;
        er_sig_hm.m_aa_keep   = m_aa_keep;
        er_digest_hm          = IGW_MD5_Hex(sanitize_hash_tree_h2c(er_sig_hm));
        er_key_hm             = ['ER_', er_digest_hm];
        er_file_hm            = fullfile(cache_dir_hm, ['Cache_Hyst_', er_key_hm, '.mat']);

        er_hit_hm = false;
        ER_Hit    = [];
        if use_memo_hm
            er_map_hm = getappdata(0, 'IGW_HYST_ER_MEMO');
            if isstruct(er_map_hm) && isfield(er_map_hm, er_key_hm)
                ER_Hit    = er_map_hm.(er_key_hm);
                er_hit_hm = true;
            elseif isfile(er_file_hm)
                [er_hit_hm, ER_Hit] = load_verified_cache_h2c(er_file_hm, er_digest_hm);
                if er_hit_hm
                    if ~isstruct(er_map_hm), er_map_hm = struct(); end
                    er_map_hm.(er_key_hm) = ER_Hit;
                    setappdata(0, 'IGW_HYST_ER_MEMO', er_map_hm);
                end
            end
        end

        if er_hit_hm
            w_pop_cur   = ER_Hit.w_pop_cur;
            L_skill_cur = ER_Hit.L_skill_cur;
            omega_cur   = ER_Hit.omega_cur;
            Step_it     = ER_Hit.Step_it;
            fp_iters    = ER_Hit.fp_iters;
            fp_resid    = ER_Hit.fp_resid;
            Sol_it      = struct( ...
                'EV_Reg',               ER_Hit.EV_Reg, ...
                'MigrationMatrix',      ER_Hit.MigrationMatrix, ...
                'States_Per_Region',    ER_Hit.States_Per_Region, ...
                'Markov_RowSum_MaxErr', ER_Hit.Markov_RowSum_MaxErr);
        else
        % Safeguarded Walker-Ni Anderson-Accelerated Outer Fixed Point over (w_pop, L_skill, omega_firm):
        w_pop_cur   = pop_w;
        L_skill_cur = L_skill_base;
        omega_cur   = omega0_row;
        jD_warm     = Sol_B0.jDist;
        fp_resid    = Inf;
        prev_resid  = Inf;
        lam_eff     = lam_fp;
        n_resets    = 0;
        X_hist      = zeros(3 * N_reg, 0);
        G_hist      = zeros(3 * N_reg, 0);
        fp_iters    = 0;

        for it_fp = 1:max_fp
            fp_iters = it_fp;
            State_In = struct( ...
                'S_Sub_Rx5',                 S_sub_use, ...
                'S_Cmp_Rx5',                 S_cmp_use, ...
                'S_Trough_Sub_Rx5',          S_tsub_use, ...
                'S_Trough_Cmp_Rx5',          S_tcmp_use, ...
                'Alp_Act_R',                 alp_use, ...
                'w_pop_cur',                 w_pop_cur, ...
                'w_pop_base',                pop_w, ...
                'L_skill_cur',               L_skill_cur, ...
                'L_skill_base',              L_skill_base, ...
                'omega_hist_row',            om_hist_init, ...
                'Mun_Debt_Surch_Ebar_Row',   mun_eb_use, ...
                'Water_Carve_Surch_Ebar_Row', wat_eb_use);

            Step_it = Compute_Coupled_Hysteresis_Step(Spec, P0_VFI, State_In, Stab_use);

            P_iter = P0_VFI;
            for r = 1:N_reg
                hk = ['HH_', Regs{r}];
                fk = ['Firm_', Regs{r}];
                P_iter.w_reg.(hk)       = double(Step_it.w_Reg_Eff(r));
                P_iter.w_reg.(fk)       = double(Step_it.w_Reg_Eff(r));
                P_iter.ebar_energy.(hk) = double(Step_it.Ebar_Eff_Reg(r));
            end

            Sol_it = solve_coupled_bellman_once( ...
                G_Base, pz0_7_c, P_iter, jD_warm, Regs, w_pop_cur, D_left, p_tail_5, ...
                Step_it.Pi_Firm_2x2xR, Hz_use, Pi_mig_B0, nz_base, enable_haz, double(CH.High_Skill_Grid_Share), max_ig_it);
            jD_warm = Sol_it.jDist;

            w_stat_it   = stationary_domestic_pop_vec(Sol_it.MigrationMatrix, pop_w);
            w_pop_trg   = pop_w .* (w_stat_it ./ max(1e-12, w_stat_B0));
            w_pop_trg   = w_pop_trg / max(1e-15, sum(w_pop_trg));

            w_stat_skl  = stationary_domestic_pop_vec(Sol_it.MigrationMatrix_Unencumbered, pop_w);
            w_skl_dom   = pop_w .* (w_stat_skl ./ max(1e-12, w_stat_B0));
            w_skl_dom   = w_skl_dom / max(1e-15, sum(w_skl_dom));
            L_skill_trg = w_skl_dom .* Sol_it.High_Skill_Share_Reg;
            omega_trg   = Step_it.omega_Firm_Eff_Reg;

            x_cur    = [w_pop_cur(:); L_skill_cur(:); omega_cur(:)];
            f_cur    = [w_pop_trg(:); L_skill_trg(:); omega_trg(:)];
            g_cur    = f_cur - x_cur;
            fp_resid = max(abs(g_cur));

            if fp_resid < tol_fp
                w_pop_cur   = w_pop_trg;
                L_skill_cur = L_skill_trg;
                omega_cur   = omega_trg;
                break;
            end

            X_hist = [X_hist, x_cur]; %#ok<AGROW>
            G_hist = [G_hist, g_cur]; %#ok<AGROW>
            if size(X_hist, 2) > m_aa_keep
                X_hist = X_hist(:, (end - m_aa_keep + 1):end);
                G_hist = G_hist(:, (end - m_aa_keep + 1):end);
            end

            k_h = size(X_hist, 2);
            if (k_h >= 2) && (fp_resid <= 2.0 * prev_resid)
                dX     = diff(X_hist, 1, 2);
                dG     = diff(G_hist, 1, 2);
                n_c    = size(dG, 2);
                gam_aa = ((dG' * dG) + 1e-12 * eye(n_c)) \ (dG' * g_cur);
                if all(isfinite(gam_aa)) && (max(abs(gam_aa)) <= 10.0)
                    x_nxt = (x_cur - dX * gam_aa) + lam_eff * (g_cur - dG * gam_aa);
                else
                    x_nxt = x_cur + lam_eff * g_cur;
                end
            else
                if fp_resid > prev_resid
                    X_hist   = x_cur;
                    G_hist   = g_cur;
                    n_resets = n_resets + 1;
                    if n_resets >= 2
                        lam_eff = max(lam_fp / 4.0, lam_eff / 2.0);
                    end
                end
                x_nxt = x_cur + lam_eff * g_cur;
            end

            prev_resid  = fp_resid;
            w_pop_cur   = max(1e-12, x_nxt(1:N_reg)');
            w_pop_cur   = w_pop_cur / max(1e-15, sum(w_pop_cur));
            L_skill_cur = max(1e-12, x_nxt((N_reg + 1):(2 * N_reg))');
            omega_cur   = min(1.0, max(0.0, x_nxt((2 * N_reg + 1):(3 * N_reg))'));
        end

        if use_cache_hm
            ER_Save = struct( ...
                'w_pop_cur',            w_pop_cur, ...
                'L_skill_cur',          L_skill_cur, ...
                'omega_cur',            omega_cur, ...
                'Step_it',              Step_it, ...
                'fp_iters',             fp_iters, ...
                'fp_resid',             fp_resid, ...
                'EV_Reg',               Sol_it.EV_Reg, ...
                'MigrationMatrix',      Sol_it.MigrationMatrix, ...
                'States_Per_Region',    Sol_it.States_Per_Region, ...
                'Markov_RowSum_MaxErr', Sol_it.Markov_RowSum_MaxErr);
            er_map_hm = getappdata(0, 'IGW_HYST_ER_MEMO');
            if ~isstruct(er_map_hm), er_map_hm = struct(); end
            er_map_hm.(er_key_hm) = ER_Save;
            setappdata(0, 'IGW_HYST_ER_MEMO', er_map_hm);
            save_atomic_cache_h2c(cache_dir_hm, er_file_hm, er_digest_hm, ER_Save);
        end
        end

        ce_reg_5    = 100.0 * (((Sol_it.EV_Reg ./ Sol_B0.EV_Reg) .^ (1.0 / (1.0 - eta_c))) - 1.0);
        outmig_ep   = 100.0 * (1.0 - Sol_it.MigrationMatrix(ep_r, ep_r));
        pop_drf_ep  = 100.0 * (w_pop_cur(ep_r) - pop_w(ep_r));
        skl_drf_ep  = 100.0 * ((L_skill_cur(ep_r) / max(1e-12, L_skill_base(ep_r))) - 1.0);
        state_rat   = double(Sol_it.States_Per_Region) / max(1.0, Ref_States_1x);
        row_err_tot = max([Sol_it.Markov_RowSum_MaxErr, Step_it.Pi_Firm_RowSum_MaxErr]);

        row_ptr = row_ptr + 1;
        Evt_Idx_Col(row_ptr)     = Pkt.Event_Index;
        Evt_ID_Col{row_ptr}      = Pkt.Event_ID;
        Year_Col(row_ptr)        = Pkt.Year;
        Ep_Reg_Col{row_ptr}      = Regs{ep_r};
        Regime_Col{row_ptr}      = reg_name;
        Phi5_Col(row_ptr)        = phi5_use;
        Ep_S14_Eff_Col(row_ptr)  = Step_it.S14_Effective_Reg(ep_r);
        Ep_Om0_Col(row_ptr)      = Step_it.omega_Firm_Base_Reg(ep_r);
        Ep_OmFP_Col(row_ptr)     = omega_cur(ep_r);
        Ep_WageMult_Col(row_ptr) = Step_it.w_Mult_Reg(ep_r);
        Ep_TaxDenom_Col(row_ptr) = Step_it.TaxBase_Denominator_Reg(ep_r);
        Ep_EbarEff_Col(row_ptr)  = Step_it.Ebar_Eff_Reg(ep_r);
        Ep_OutMig_Col(row_ptr)   = outmig_ep;
        Ep_PopDrift_Col(row_ptr) = pop_drf_ep;
        Ep_SkillDrf_Col(row_ptr) = skl_drf_ep;
        Ep_CE_Col(row_ptr)       = ce_reg_5(ep_r);
        Nat_CE_Col(row_ptr)      = sum(pop_w .* ce_reg_5);
        FP_Iter_Col(row_ptr)     = fp_iters;
        FP_Resid_Col(row_ptr)    = fp_resid;
        State_Rat_Col(row_ptr)   = state_rat;
        Row_Err_Col(row_ptr)     = row_err_tot;

        Reg_Results{kr} = struct( ...
            'Policy_Regime',     reg_name, ...
            'Phi5_Value',        phi5_use, ...
            'w_Pop_FP_Reg',      w_pop_cur, ...
            'L_Skill_FP_Reg',    L_skill_cur, ...
            'omega_Firm_FP_Reg', omega_cur, ...
            'Step_Final',        Step_it, ...
            'Hazard_Spec',       Hz_use, ...
            'CE_vs_B0_Reg',      ce_reg_5, ...
            'MigrationMatrix',   Sol_it.MigrationMatrix, ...
            'FP_Iterations',     fp_iters, ...
            'FP_MaxResid',       fp_resid);
    end

    Event_Details{kt} = struct( ...
        'Event_ID',         Pkt.Event_ID, ...
        'Epicentre_Region', Regs{ep_r}, ...
        'Regime_Results',   {Reg_Results});
end

headers43d = { ...
    'Event_Index', 'Event_ID', 'Year', 'Epicentre_Region_ID', 'Policy_Regime', ...
    'Phi5_Fiscal_Share', 'Epicentre_S14_Effective', ...
    'Epicentre_Firm_HighShare_Base', 'Epicentre_Firm_HighShare_FP', ...
    'Epicentre_Wage_Mult_FP', 'Epicentre_TaxBase_Denom_FP', 'Epicentre_Ebar_Eff_FP', ...
    'Epicentre_OutMigration_Pct', 'Epicentre_PopShare_Drift_pp', 'Epicentre_SkilledLabor_Drift_Pct', ...
    'Epicentre_CE_vs_B0_Pct', 'National_CE_vs_B0_Pct', ...
    'Outer_FP_Iterations', 'Outer_FP_MaxResid', 'Kronecker_State_Ratio', 'Markov_RowSum_MaxErr'};

Table43D = table( ...
    Evt_Idx_Col, Evt_ID_Col, Year_Col, Ep_Reg_Col, Regime_Col, ...
    Phi5_Col, Ep_S14_Eff_Col, ...
    Ep_Om0_Col, Ep_OmFP_Col, ...
    Ep_WageMult_Col, Ep_TaxDenom_Col, Ep_EbarEff_Col, ...
    Ep_OutMig_Col, Ep_PopDrift_Col, Ep_SkillDrf_Col, ...
    Ep_CE_Col, Nat_CE_Col, ...
    FP_Iter_Col, FP_Resid_Col, State_Rat_Col, Row_Err_Col, ...
    'VariableNames', headers43d);

csv_path = '';
if write_csv
    out_dir  = Resolve_IGW_OutputDir(out_dir_in, pid_in);
    csv_path = fullfile(out_dir, sprintf('Table43D_Spatial_Hysteresis_FixedPoint_%s.csv', pid_in));
    writetable(Table43D, csv_path);
end

Out = struct( ...
    'Profile_ID',                        pid_in, ...
    'Spatial_Mode',                      sp_mode, ...
    'Grid_Mode',                         grid_mode, ...
    'Enable_Insurance_Retreat_Overlay',  enable_haz, ...
    'Enable_Rates_Cap_In_Hysteresis',    enable_rcap, ...
    'Canonical_States_Region',           Canon_States_Reg, ...
    'Triggered_Count',                   nT, ...
    'Max_FP_Residual',                   max(FP_Resid_Col), ...
    'Max_Markov_RowSum_Err',             max(Row_Err_Col), ...
    'Epistemic_Content',                 struct( ...
        'Primary_Band',         'E2_Calibrated_Structural_And_E3_Floor_Synthesis', ...
        'Badge_Short',          '[E2 Calibrated: Dixit-Pindyck & Tax-Base Loop | E3 Exploratory: Dual-Use + Ring-4 Floor]', ...
        'E1_Solid_Scope',       'Municipal fixed-cost denominator division, Markov row-sum closure, and stationary population conservation', ...
        'E2_Sensible_Scope',    'Dixit-Pindyck sunk-cost deadband firm transitions and Gumbel demographic-skill hollowing fixed point', ...
        'E3_Exploratory_Scope', 'Integrated_Stewardship_Floor Dual-Use procurement and Ring-4 clean-exergy survival-basin coupling weights'), ...
    'Stabilization_Floor',               Stab_Floor, ...
    'Event_Details',                     {Event_Details}, ...
    'Table43D',                          Table43D, ...
    'CSV_Path',                          csv_path);

if verbose_flag
    disp(Table43D);
end
if use_memo_hm && ~isempty(memo_key_hm)
    memo_map_hm = getappdata(0, 'IGW_HYSTERESIS_MEMO');
    if ~isstruct(memo_map_hm)
        memo_map_hm = struct();
    end
    Out_memo_hm = Out;
    if isfield(Out_memo_hm, 'CSV_Path')
        Out_memo_hm.CSV_Path = '';
    end
    if isfield(Out_memo_hm, 'Write_CSV')
        Out_memo_hm.Write_CSV = false;
    end
    memo_map_hm.(memo_key_hm) = Out_memo_hm;
    setappdata(0, 'IGW_HYSTERESIS_MEMO', memo_map_hm);
end
end

function y = sanitize_hash_tree_h2c(x)
if isa(x, 'function_handle')
    y = func2str(x);
elseif isstruct(x)
    fns = fieldnames(x);
    y   = x;
    for k = 1:numel(fns)
        fn = fns{k};
        for j = 1:numel(x)
            y(j).(fn) = sanitize_hash_tree_h2c(x(j).(fn));
        end
    end
elseif iscell(x)
    y = cell(size(x));
    for j = 1:numel(x)
        y{j} = sanitize_hash_tree_h2c(x{j});
    end
else
    y = x;
end
end

function y = gather_cache_tree_h2c(x)
if isa(x, 'gpuArray')
    y = gather(x);
elseif isstruct(x)
    fns = fieldnames(x);
    y   = x;
    for k = 1:numel(fns)
        fn = fns{k};
        for j = 1:numel(x)
            y(j).(fn) = gather_cache_tree_h2c(x(j).(fn));
        end
    end
elseif iscell(x)
    y = cell(size(x));
    for j = 1:numel(x)
        y{j} = gather_cache_tree_h2c(x{j});
    end
else
    y = x;
end
end

function jD_out = match_jdist_device_h2c(jD_in, jD_ref, Regs)
jD_out = jD_in;
for r = 1:numel(Regs)
    hk = ['HH_', Regs{r}];
    if isfield(jD_in, hk) && isfield(jD_ref, hk) && isa(jD_ref.(hk), 'gpuArray') && ~isa(jD_in.(hk), 'gpuArray')
        jD_out.(hk) = gpuArray(jD_in.(hk));
    end
end
end

function [ok, Payload] = load_verified_cache_h2c(cache_file, expected_digest)
ok      = false;
Payload = [];
try
    C_ld = load(cache_file);
    if isfield(C_ld, 'cache_digest') && strcmp(C_ld.cache_digest, expected_digest) && isfield(C_ld, 'Cache_Payload')
        Payload = C_ld.Cache_Payload;
        ok      = true;
    end
catch
    ok      = false;
    Payload = [];
end
end

function save_atomic_cache_h2c(cache_dir, cache_file, cache_digest, Raw_Payload) %#ok<INUSL>
try
    if ~isfolder(cache_dir)
        mkdir(cache_dir);
    end
    Cache_Payload = gather_cache_tree_h2c(Raw_Payload); %#ok<NASGU>
    tmp_mat       = [tempname(cache_dir), '.mat'];
    save(tmp_mat, 'Cache_Payload', 'cache_digest', '-v7');
    movefile(tmp_mat, cache_file, 'f');
catch
    if exist('tmp_mat', 'var') == 1 && isfile(tmp_mat)
        delete(tmp_mat);
    end
end
end

%% ========================================================================
%  COUPLED HOUSEHOLD + FIRM BELLMAN SOLVER & CONTINUOUS COHORT SKILL INDEX
%% ========================================================================
function Sol = solve_coupled_bellman_once( ...
    G_in, pz0_7_c, P_in, jDist_start, Regs, pop_w, D_left, p_tail_reg, ...
    Pi_Firm_2x2xR, Hz, Pi_mig_B0, nz_base, enable_haz, hi_skill_sh, max_ig_it)

N_reg    = numel(Regs);
P_solve  = P_in;
pi_z_rw  = G_in.pi_z;
pi_z_sub = G_in.pi_z;
pi_z_ig  = G_in.pi_z;
row_err  = 0.0;
alp_row  = min(1.0, max(0.0, double(Hz.SubCell_Active_Footprint_Reg(:)')));
has_ret  = enable_haz & (double(Hz.p_Retreat_Period_Reg(:)') > 0.0) & (alp_row > 0.0);

for r = 1:N_reg
    hk  = ['HH_', Regs{r}];
    fk  = ['Firm_', Regs{r}];
    pz0 = pz0_7_c{r};
    pr  = double(p_tail_reg(r));
    if pr == 0.0
        pz_prod = pz0;
    else
        pz_prod = (1.0 - pr) * pz0 + pr * D_left;
    end

    if enable_haz
        P2_abs        = Hz.Pi_Haz_2x2xR(:, :, r);
        pzk_sub       = kron(P2_abs, pz_prod);
        pzk_saf       = kron(eye(2), pz_prod);
        pi_z_rw.(hk)  = pzk_saf;
        pi_z_sub.(hk) = pzk_sub;
        pi_z_ig.(hk)  = kron([1.0, 0.0; 1.0, 0.0], pz_prod);
        P_solve.mu_maint_haz_add.(hk) = double(Hz.mu_maint_haz_add_Reg(r));
        P_solve.chi_bar_haz_mult.(hk) = double(Hz.chi_bar_haz_mult_Reg(r));
        P_solve.ebar_haz_add.(hk)     = double(Hz.ebar_haz_add_Reg(r));
        row_err = max(row_err, max(abs(sum(pzk_sub, 2) - 1.0)));
        pzk_hh  = pzk_saf;
    else
        pzk_hh       = pz_prod;
        pi_z_rw.(hk) = pzk_hh;
        pi_z_ig.(hk) = pzk_hh;
    end

    pf_r          = Pi_Firm_2x2xR(:, :, r);
    pi_z_rw.(fk)  = pf_r;
    pi_z_sub.(fk) = pf_r;
    pi_z_ig.(fk)  = pf_r;
    row_err       = max([row_err, max(abs(sum(pzk_hh, 2) - 1.0)), max(abs(sum(pf_r, 2) - 1.0))]);
end

[V, Pol] = Solve_VFI_PhaseSplit(G_in.n_d, G_in.n_a, G_in.n_z, G_in.N_j, ...
    G_in.d_grid, G_in.a_grid, G_in.z_grid, pi_z_rw, G_in.ReturnFn, P_solve, ...
    G_in.DiscountFactorParamNames, G_in.vfoptions, Regs);

sim_o        = G_in.simoptions;
sim_o.d_grid = G_in.d_grid;
sim_o.a_grid = G_in.a_grid;
Cache = Precompute_HH_StationaryCache(Pol, G_in.n_d, G_in.n_a, G_in.n_z, G_in.N_j, ...
    G_in.d_grid, G_in.a_grid, pi_z_rw, P_solve, sim_o, Regs);

V_sub     = V;
Cache_sub = Cache;
if any(has_ret)
    Regs_act = Regs(has_ret);
    [V_act, Pol_act] = Solve_VFI_PhaseSplit(G_in.n_d, G_in.n_a, G_in.n_z, G_in.N_j, ...
        G_in.d_grid, G_in.a_grid, G_in.z_grid, pi_z_sub, G_in.ReturnFn, P_solve, ...
        G_in.DiscountFactorParamNames, G_in.vfoptions, Regs_act);
    Cache_act = Precompute_HH_StationaryCache(Pol_act, G_in.n_d, G_in.n_a, G_in.n_z, G_in.N_j, ...
        G_in.d_grid, G_in.a_grid, pi_z_sub, P_solve, sim_o, Regs_act);
    for ka = 1:numel(Regs_act)
        hk_a = ['HH_', Regs_act{ka}];
        V_sub.(hk_a)     = V_act.(hk_a);
        Cache_sub.(hk_a) = Cache_act.(hk_a);
    end
end

V_mix = V;
for r = 1:N_reg
    if has_ret(r)
        hk = ['HH_', Regs{r}];
        V_mix.(hk) = (1.0 - alp_row(r)) * V.(hk) + alp_row(r) * V_sub.(hk);
    end
end

hk1    = ['HH_', Regs{1}];
na_vec = G_in.n_a.(hk1);
na1    = na_vec(1);
nh     = na_vec(2);
nth    = na_vec(3);
nz_tot = (1 + double(enable_haz)) * nz_base;
J_age  = round(double(G_in.N_j.(hk1)));
a_vals = double(gather(G_in.a_grid.(hk1)(1:na1)));
h_vals = double(gather(G_in.a_grid.(hk1)((na1 + 1):(na1 + nh))));

jD        = jDist_start;
StatD     = struct();
StatD_sub = struct();
Pi_mig0   = [eye(N_reg), zeros(N_reg, 1)];
Pi_mig_f  = Pi_mig0;

for it = 1:max_ig_it
    if enable_haz
        [jD_saf_in, jD_sub_in] = split_block_jdist_h2c(jD, Regs, nz_base, alp_row, has_ret);
        StatD = PushForward_HH_Dist(StatD, jD_saf_in, Cache, Regs);
        if any(has_ret)
            Regs_act  = Regs(has_ret);
            StatD_sub = PushForward_HH_Dist(StatD_sub, jD_sub_in, Cache_sub, Regs_act);
            for r = 1:N_reg
                if has_ret(r)
                    hk = ['HH_', Regs{r}];
                    StatD.(hk) = (1.0 - alp_row(r)) * StatD.(hk) + alp_row(r) * StatD_sub.(hk);
                end
            end
        end
    else
        StatD = PushForward_HH_Dist(StatD, jD, Cache, Regs);
    end
    [jD_base, IG_Diag] = Build_IntergenTransitionMatrix(StatD, Pol, V_mix, ...
        G_in.n_d, G_in.n_a, G_in.n_z, G_in.d_grid, G_in.a_grid, G_in.z_grid, pi_z_ig, P_solve, Regs);
    Pi_mig0 = extract_mig_matrix_h2c(IG_Diag, N_reg);

    if enable_haz
        [jD_new, Pi_mig_f, mig_err] = apply_haz_lockin_h2c_vec( ...
            StatD, jD_base, Pi_mig0, Pi_mig_B0, Regs, pop_w, a_vals, na1, nh, nth, nz_base, J_age, Hz);
        row_err = max(row_err, mig_err);
    else
        jD_new   = jD_base;
        Pi_mig_f = Pi_mig0;
        row_err  = max(row_err, max(abs(sum(Pi_mig_f, 2) - 1.0)));
    end

    err = 0.0;
    for r_e = 1:N_reg
        hk_e = ['HH_', Regs{r_e}];
        err  = max(err, max(abs(double(gather(jD_new.(hk_e)(:))) - double(gather(jD.(hk_e)(:))))));
    end
    jD  = jD_new;
    if err < 1e-9
        break;
    end
end
if enable_haz
    [jD_saf_in, jD_sub_in] = split_block_jdist_h2c(jD, Regs, nz_base, alp_row, has_ret);
    StatD = PushForward_HH_Dist(StatD, jD_saf_in, Cache, Regs);
    if any(has_ret)
        Regs_act  = Regs(has_ret);
        StatD_sub = PushForward_HH_Dist(StatD_sub, jD_sub_in, Cache_sub, Regs_act);
        for r = 1:N_reg
            if has_ret(r)
                hk = ['HH_', Regs{r}];
                StatD.(hk) = (1.0 - alp_row(r)) * StatD.(hk) + alp_row(r) * StatD_sub.(hk);
            end
        end
    end
    [~, Pi_mig_f, mig_err] = apply_haz_lockin_h2c_vec( ...
        StatD, jD, Pi_mig0, Pi_mig_B0, Regs, pop_w, a_vals, na1, nh, nth, nz_base, J_age, Hz);
    row_err = max(row_err, mig_err);
    V1_saf_5d = stack_reg_v1_h2c(V,         Regs, na1, nh, nth, nz_tot);
    V1_sub_5d = stack_reg_v1_h2c(V_sub,     Regs, na1, nh, nth, nz_tot);
    jD_saf_5d = stack_reg_4d_h2c(jD_saf_in, Regs, na1, nh, nth, nz_tot);
    jD_sub_5d = stack_reg_4d_h2c(jD_sub_in, Regs, na1, nh, nth, nz_tot);
    ev_saf    = sum(reshape(V1_saf_5d, [], N_reg) .* reshape(jD_saf_5d, [], N_reg), 1) ./ max(1e-12, sum(reshape(jD_saf_5d, [], N_reg), 1));
    ev_sub    = sum(reshape(V1_sub_5d, [], N_reg) .* reshape(jD_sub_5d, [], N_reg), 1) ./ max(1e-12, sum(reshape(jD_sub_5d, [], N_reg), 1));
    ev_reg    = (1.0 - alp_row) .* ev_saf + alp_row .* ev_sub;
    jD_5d     = stack_reg_4d_h2c(jD, Regs, na1, nh, nth, nz_tot);
else
    StatD  = PushForward_HH_Dist(StatD, jD, Cache, Regs);
    V1_5d  = stack_reg_v1_h2c(V,  Regs, na1, nh, nth, nz_tot);
    jD_5d  = stack_reg_4d_h2c(jD, Regs, na1, nh, nth, nz_tot);
    V1_2d  = reshape(V1_5d, [], N_reg);
    jD_2d  = reshape(jD_5d, [], N_reg);
    ev_reg = sum(V1_2d .* jD_2d, 1) ./ max(1e-12, sum(jD_2d, 1));
end
V = V_mix;

Marg_h_j1    = reshape(sum(sum(sum(jD_5d, 1), 3), 4), [nh, N_reg]);
hbar_j1_reg  = (h_vals(:)' * Marg_h_j1) ./ max(1e-15, sum(Marg_h_j1, 1));
ret_ext_reg  = max(1e-12, 1.0 - Pi_mig0(:, N_reg + 1)');
hi_skill_reg = hbar_j1_reg .* (ret_ext_reg .^ hi_skill_sh);

states_per_age = na1 * nh * nth * nz_tot;
states_per_reg = states_per_age * J_age;

Sol = struct( ...
    'V',                            V, ...
    'StatD',                        StatD, ...
    'jDist',                        jD, ...
    'EV_Reg',                       ev_reg, ...
    'High_Skill_Share_Reg',         hi_skill_reg, ...
    'MigrationMatrix',              Pi_mig_f, ...
    'MigrationMatrix_Unencumbered', Pi_mig0, ...
    'Markov_RowSum_MaxErr',         row_err, ...
    'States_Per_Age',               states_per_age, ...
    'States_Per_Region',            states_per_reg);
end

%% ========================================================================
%  UPSTREAM WAVE H2-B RATES-CAP WEDGE ROUTER & EVENT PACKET BUILDER
%% ========================================================================
function [mun_ebar_row, wat_ebar_row, ds1_cann_col] = eval_event_rates_cap_wedges_h2c( ...
    P0_VFI, DataSpec, Spec, Base_Rates_Ledger, Cum_Rates_Row, w_reg_0_row, omega_life, enable_rcap, enable_tail)

N_reg = numel(w_reg_0_row);
if ~enable_thread_safe_rcap(enable_rcap, Base_Rates_Ledger, Cum_Rates_Row)
    mun_ebar_row = omega_life * (double(Cum_Rates_Row(:)') / 100.0) .* w_reg_0_row * double(enable_tail);
    wat_ebar_row = zeros(1, N_reg);
    ds1_cann_col = zeros(N_reg, 1);
    return;
end

SC_Base = Base_Rates_Ledger.Rates_Cap_Sidecar;
SC_Evt  = Compute_Statutory_Rates_Cap_Sidecar(P0_VFI, DataSpec, Base_Rates_Ledger, ...
    struct('Resilience_Spec', Spec, 'Emergency_Surcharge_PctRegGDP_Override', Cum_Rates_Row));

yr_2026 = SC_Base.Years(Base_Rates_Ledger.Idx_2026);
H_rec   = double(Spec.Slack.Local_Emergency_Recovery_Horizon_Yrs);
m_rec   = (SC_Base.Years >= SC_Base.Cap_Transition_Start_Year) & (SC_Base.Years < (yr_2026 + H_rec));
if ~any(m_rec)
    m_rec = (SC_Base.Years >= SC_Base.Cap_Transition_Start_Year);
end

S0_B = SC_Base.SS0_Capped;
S0_E = SC_Evt.SS0_Capped;

gdp_per_hh_rec = (Base_Rates_Ledger.Exergy_SS0.Y_SNA_BCurr_t(m_rec) * (10.0 * 100.0)) ...
               ./ max(1e-12, Base_Rates_Ledger.HH_Count_Millions_t(m_rec));

d_wat_pctgdp_row  = max(0.0, mean(S0_E.Water_CarveOut_Surcharge_PctGDP_Reg_TxN(m_rec, :) - ...
                                  S0_B.Water_CarveOut_Surcharge_PctGDP_Reg_TxN(m_rec, :), 1));
d_gen_perhh_TxN   = max(0.0, S0_E.Headline_Capped_General_Per_HH_Reg_TxN(m_rec, :) - ...
                             S0_B.Headline_Capped_General_Per_HH_Reg_TxN(m_rec, :));
d_cann_perhh_TxN  = max(0.0, S0_E.Preventive_Cannibalized_Per_HH_Reg_TxN(m_rec, :) - ...
                             S0_B.Preventive_Cannibalized_Per_HH_Reg_TxN(m_rec, :));

d_gen_pctgdp_row  = mean(100.0 * (d_gen_perhh_TxN  ./ max(1e-12, gdp_per_hh_rec)), 1);
d_cann_pctgdp_row = mean(100.0 * (d_cann_perhh_TxN ./ max(1e-12, gdp_per_hh_rec)), 1);
rho_oploss        = double(Spec.Rates_Cap.Matched_Horizon_Annual_OpLoss_Ratio);
d_oploss_row      = rho_oploss * d_cann_pctgdp_row;

idx_rec_end  = find(m_rec, 1, 'last');
ds1_cann_col = max(0.0, (S0_E.Endogenous_Backlog_Penalty_Reg_pp_TxN(idx_rec_end, :) - ...
                         S0_B.Endogenous_Backlog_Penalty_Reg_pp_TxN(idx_rec_end, :))') / 100.0;

mun_ebar_row = omega_life * ((d_gen_pctgdp_row + d_oploss_row) / 100.0) .* w_reg_0_row * double(enable_tail);
wat_ebar_row = omega_life * (d_wat_pctgdp_row / 100.0)                  .* w_reg_0_row * double(enable_tail);
end

function tf = enable_thread_safe_rcap(enable_rcap, Base_Rates_Ledger, Cum_Rates_Row)
tf = enable_rcap && ~isempty(Base_Rates_Ledger) && any(double(Cum_Rates_Row(:)) > 0.0);
end

function Events_List = build_hysteresis_event_packets( ...
    pid_in, sp_mode, DataSpec, Spec, Spatial_Ledger, Opts, scope_mode, enable_tail, enable_tier3, N_reg)

if isfield(Opts, 'Custom_Shock_State') && ~isempty(Opts.Custom_Shock_State)
    CS = Opts.Custom_Shock_State;
    if ~iscell(CS)
        CS = num2cell(CS(:));
    end
    Events_List = CS;
    return;
end

Hist = Load_Historical_Shock_Events(DataSpec);
if isempty(Spatial_Ledger)
    Spatial_Ledger = Compute_Spatial_Slack_And_Mirage_Ledger(pid_in, ...
        struct('Spatial_Mode', sp_mode, 'Enable_Resilience', enable_tail, ...
               'Enable_Tier3_Cascades', enable_tier3));
end
if isfield(Opts, 'Precomputed_SL_Loc') && ~isempty(Opts.Precomputed_SL_Loc)
    SL_Loc = Opts.Precomputed_SL_Loc;
else
    SL_Loc = Compute_Spatial_Slack_And_Mirage_Ledger(pid_in, ...
        struct('Spatial_Mode', sp_mode, 'Phi5_S5_Mode', 'Local_StandAlone', ...
               'Enable_Resilience', enable_tail, 'Enable_Tier3_Cascades', enable_tier3));
end

nE = Hist.N_Events;
if strcmp(scope_mode, 'off') || strcmp(scope_mode, 'none')
    trig_idx = zeros(0, 1);
elseif isfield(Opts, 'Event_Indices') && ~isempty(Opts.Event_Indices)
    trig_idx = unique(round(double(Opts.Event_Indices(:))));
elseif strcmp(scope_mode, 'all') || strcmp(scope_mode, 'all_events')
    trig_idx = (1:nE)';
elseif strcmp(scope_mode, 'warn_or_breach')
    m_tr     = ~strcmp(Spatial_Ledger.Bellman_Envelope_Status_6, 'WITHIN_ENVELOPE');
    trig_idx = find(m_tr(:));
else
    m_tr     = strcmp(Spatial_Ledger.Bellman_Envelope_Status_6, 'RECALIBRATE_BELLMAN');
    trig_idx = find(m_tr(:));
end

nT          = numel(trig_idx);
Events_List = cell(nT, 1);
Cum_Rates   = SL_Loc.OffBalanceSheet_Camouflage.Cumulative_Rates_Surcharge_StandAlone_PctRegGDPYr_6x5;

inc_pre_pkt = get_bool_opt_h2c(Opts, 'Include_PreShock_SS2_Entry', false);
SL_PreSS2   = Spatial_Ledger;
if inc_pre_pkt && nT > 0
    Hist_PreSS2 = build_preshock_ss2_hist_h2c(Hist, DataSpec, Spec);
    o_pre       = struct('Spatial_Mode', sp_mode, 'Phi5_Mode', 'National_Grant_SS1', ...
                         'Enable_Tier3_Cascades', enable_tier3);
    if isfield(Opts, 'Enable_Live_Exergy_Chokepoint')
        o_pre.Enable_Live_Exergy_Chokepoint = Opts.Enable_Live_Exergy_Chokepoint;
    end
    if isfield(Opts, 'phi_DC_N'), o_pre.phi_DC_N = Opts.phi_DC_N; end
    if isfield(Opts, 'phi_DC_S'), o_pre.phi_DC_S = Opts.phi_DC_S; end
    SL_PreSS2 = Compute_Spatial_Slack_And_Mirage_Ledger(pid_in, DataSpec, Spec, Hist_PreSS2, {}, o_pre);
end

for kt = 1:nT
    e = trig_idx(kt);
    Events_List{kt} = struct( ...
        'Event_Index',              e, ...
        'Event_ID',                 Hist.Event_IDs{e}, ...
        'Year',                     Hist.Years(e), ...
        'Epicentre_Idx',            Spatial_Ledger.Epicentre_Region_Idx_6(e), ...
        'w_Ray_1x7',                double(Hist.Shock_Mix_Weights_6x7(e, :)), ...
        'S_Sub_Nat_Rx5',            reshape(Spatial_Ledger.S_SubCell_Post_6x5x5(e, :, :),            [N_reg, 5]), ...
        'S_Cmp_Nat_Rx5',            reshape(Spatial_Ledger.S_SubCell_Complement_Post_6x5x5(e, :, :), [N_reg, 5]), ...
        'S_Trough_Sub_Nat_Rx5',     reshape(Spatial_Ledger.S_SubCell_Trough_6x5x5(e, :, :),          [N_reg, 5]), ...
        'S_Trough_Cmp_Nat_Rx5',     reshape(Spatial_Ledger.S_SubCell_Complement_6x5x5(e, :, :),      [N_reg, 5]), ...
        'Alp_Nat_R',                double(Spatial_Ledger.SubCell_Active_Share_6x5(e, :)'), ...
        'S_Sub_Loc_Rx5',            reshape(SL_Loc.S_SubCell_Post_6x5x5(e, :, :),                    [N_reg, 5]), ...
        'S_Cmp_Loc_Rx5',            reshape(SL_Loc.S_SubCell_Complement_Post_6x5x5(e, :, :),         [N_reg, 5]), ...
        'S_Trough_Sub_Loc_Rx5',     reshape(SL_Loc.S_SubCell_Trough_6x5x5(e, :, :),                  [N_reg, 5]), ...
        'S_Trough_Cmp_Loc_Rx5',     reshape(SL_Loc.S_SubCell_Complement_6x5x5(e, :, :),              [N_reg, 5]), ...
        'Alp_Loc_R',                double(SL_Loc.SubCell_Active_Share_6x5(e, :)'), ...
        'S_Sub_PreSS2_Rx5',         reshape(SL_PreSS2.S_SubCell_Post_6x5x5(e, :, :),                 [N_reg, 5]), ...
        'S_Cmp_PreSS2_Rx5',         reshape(SL_PreSS2.S_SubCell_Complement_Post_6x5x5(e, :, :),      [N_reg, 5]), ...
        'S_Trough_Sub_PreSS2_Rx5',  reshape(SL_PreSS2.S_SubCell_Trough_6x5x5(e, :, :),               [N_reg, 5]), ...
        'S_Trough_Cmp_PreSS2_Rx5',  reshape(SL_PreSS2.S_SubCell_Complement_6x5x5(e, :, :),           [N_reg, 5]), ...
        'Alp_PreSS2_R',             double(SL_PreSS2.SubCell_Active_Share_6x5(e, :)'), ...
        'Cum_Rates_StandAlone_Row', double(Cum_Rates(e, :)));
end
end

%% ========================================================================
%  VECTORIZED SURGE-ATTENUATED HAZARD LOCK-IN, TENSOR STACKS & DIRECT SOLVER
%% ========================================================================
function [jD_out, Pi_mig_eff, mig_row_err] = apply_haz_lockin_h2c_vec( ...
    StatD, jD_base, Pi_mig0, Pi_mig_B0, Regs, pop_w, a_vals, na1, nh, nth, nz0, J_age, Hz)

N_reg  = numel(Regs);
nz_tot = 2 * nz0;
if isempty(Pi_mig_B0)
    Pi_mig_B0 = Pi_mig0;
end

tot_m_row = zeros(1, N_reg);
haz_m_row = zeros(1, N_reg);
Marg_a_h1 = zeros(na1, N_reg);
K_h1      = nh * nth * nz0 * J_age;
for r_s = 1:N_reg
    SD_r   = reshape(StatD.(['HH_', Regs{r_s}]), [na1, nh, nth, nz_tot, J_age]);
    SD_h1  = reshape(SD_r(:, :, :, (nz0 + 1):nz_tot, :), [na1, K_h1]);
    marg_r = double(gather(sum(SD_h1, 2)));
    tot_m_row(r_s)    = double(gather(sum(SD_r(:))));
    haz_m_row(r_s)    = double(gather(sum(SD_h1(:))));
    Marg_a_h1(:, r_s) = marg_r;
end
tot_m_row = max(1e-15, tot_m_row);
s_haz_row = min(1.0, max(0.0, haz_m_row ./ tot_m_row));
dA_row     = max(0.0, double(Hz.Exit_Equity_Haircut_Stock_Reg(:)'));
dep_row    = max(1e-12, double(Hz.LVR_Deposit_Buffer_Stock_Reg(:)'));
a_col      = a_vals(:);
Lock_grid  = min(1.0, dA_row ./ max(dep_row, a_col));
s_lock_row = double(haz_m_row > 1e-15) .* (sum(Marg_a_h1 .* Lock_grid, 1) ./ max(1e-15, haz_m_row));

% Collateral lock-in attenuates the post-shock excess out-migration surge above baseline SS0 sorting:
lam_col    = double(Hz.LockIn_Mobility_Penalty) * (s_lock_row(:)) .* double(Hz.Net_Collateral_Haircut_Reg(:));
att_col    = exp(-lam_col);
eye_ext    = [eye(N_reg), zeros(N_reg, 1)];
dM_surge   = max(0.0, Pi_mig0 - Pi_mig_B0) .* (1.0 - eye_ext);
off_haz    = (Pi_mig0 .* (1.0 - eye_ext)) - ((1.0 - att_col) .* dM_surge);
stay_haz   = max(0.0, 1.0 - sum(off_haz, 2));
Pi_mig_haz = off_haz + (eye_ext .* stay_haz);
Pi_mig_haz = Pi_mig_haz ./ max(1e-15, sum(Pi_mig_haz, 2));

s_haz_col   = s_haz_row(:);
sh_col      = min(double(Hz.SubCell_Active_Footprint_Reg(:)), s_haz_col);
Pi_mig_eff  = (1.0 - sh_col) .* Pi_mig0 + sh_col .* Pi_mig_haz;
Pi_mig_eff  = Pi_mig_eff ./ max(1e-15, sum(Pi_mig_eff, 2));
mig_row_err = max(max(abs(sum(Pi_mig_eff, 2) - 1.0)), max(abs(sum(Pi_mig_haz, 2) - 1.0)));

if all(sh_col == 0.0)
    jD_out = jD_base;
    return;
end

w_lump = ones(N_reg, 1);
if N_reg == 5
    Topo_l      = Resolve_Region_Topology(struct('Regions', {Regs}, 'Pop_Shares', pop_w(:)'));
    irn         = Topo_l.Idx_Rural_North;
    irs         = Topo_l.Idx_Rural_South;
    w_rsum      = max(1e-15, pop_w(irn) + pop_w(irs));
    w_lump(irn) = pop_w(irn) / w_rsum;
    w_lump(irs) = pop_w(irs) / w_rsum;
end

Pi_dom0   = Pi_mig0(:, 1:N_reg)    ./ max(1e-15, sum(Pi_mig0(:, 1:N_reg), 2));
Pi_dom_h1 = Pi_mig_haz(:, 1:N_reg) ./ max(1e-15, sum(Pi_mig_haz(:, 1:N_reg), 2));

theta_cl = double(Hz.Cat3_Exit_Clearance_Share);
I_reg    = eye(N_reg);
In_c_OD  = (w_lump .* (1.0 - sh_col)) .* Pi_dom0;
In_h_OD  = (w_lump .* sh_col)         .* Pi_dom_h1;
In_tot_r = max(1e-15, sum(In_c_OD + In_h_OD, 1));

sh_c_row = sum(In_c_OD, 1) ./ In_tot_r;
W_hair   = (In_h_OD .* ((1.0 - I_reg) + theta_cl * I_reg)) ./ In_tot_r;
sh_h1_r  = ((diag(In_h_OD)') * (1.0 - theta_cl)) ./ In_tot_r;

K_sub    = nh * nth * nz0;
Clean_3d = zeros(na1, K_sub, N_reg);
for r_c = 1:N_reg
    jD_r = reshape(jD_base.(['HH_', Regs{r_c}]), [na1, nh, nth, nz_tot]);
    Clean_3d(:, :, r_c) = reshape(double(gather(jD_r(:, :, :, 1:nz0))), [na1, K_sub]);
end
Clean_3d = Clean_3d ./ max(1e-15, sum(sum(Clean_3d, 1), 2));

A_post  = min(a_col(na1), max(a_col(1), a_col - dA_row));
Idx_f   = interp1(a_col, (1:na1)', A_post, 'linear', 1.0);
B_lo    = min(na1 - 1, max(1, floor(Idx_f)));
B_hi    = B_lo + 1;
W_hi    = min(1.0, max(0.0, (A_post - a_col(B_lo)) ./ max(1e-12, a_col(B_hi) - a_col(B_lo))));
W_lo    = 1.0 - W_hi;

Src_mat     = (1:na1)' * ones(1, N_reg);
Reg_mat     = ones(na1, 1) * (1:N_reg);
lin_lo      = B_lo + (Src_mat - 1) * na1;
lin_hi      = B_hi + (Src_mat - 1) * na1;
T_orig_flat = accumarray([lin_lo(:), Reg_mat(:); lin_hi(:), Reg_mat(:)], ...
                         [W_lo(:);   W_hi(:)], [na1 * na1, N_reg]);
T_dest_flat = reshape(eye(na1), [na1 * na1, 1]) * sh_c_row + T_orig_flat * W_hair;

[r_sub, c_sub] = ndgrid(1:na1, 1:na1);
off_row        = (0:(N_reg - 1)) * na1;
R_idx          = reshape(r_sub(:), [na1 * na1, 1]) + off_row;
C_idx          = reshape(c_sub(:), [na1 * na1, 1]) + off_row;
T_blk          = sparse(R_idx(:), C_idx(:), T_dest_flat(:), na1 * N_reg, na1 * N_reg);

Clean_stack = reshape(permute(Clean_3d, [1, 3, 2]), [na1 * N_reg, K_sub]);
Out_c_3d    = permute(reshape(full(T_blk * Clean_stack), [na1, N_reg, K_sub]), [1, 3, 2]);
Out_h_3d    = Clean_3d .* reshape(sh_h1_r, [1, 1, N_reg]);

Out_5d  = cat(4, reshape(Out_c_3d, [na1, nh, nth, nz0, N_reg]), ...
                 reshape(Out_h_3d, [na1, nh, nth, nz0, N_reg]));
norm_5d = reshape(max(1e-15, sum(reshape(Out_5d, [], N_reg), 1)), [1, 1, 1, 1, N_reg]);
Out_5d  = Out_5d ./ norm_5d;

jD_out = jD_base;
for r_d = 1:N_reg
    jD_out.(['HH_', Regs{r_d}]) = Out_5d(:, :, :, :, r_d);
end
end

function Pi_mig = extract_mig_matrix_h2c(IG_Diag, N_reg)
if isfield(IG_Diag, 'MigrationMatrix_5x6')
    Pi_mig = double(IG_Diag.MigrationMatrix_5x6);
elseif isfield(IG_Diag, 'MigrationMatrix_4x5')
    Pi_mig = double(IG_Diag.MigrationMatrix_4x5);
elseif isfield(IG_Diag, 'MigrationMatrix')
    Pi_mig = double(IG_Diag.MigrationMatrix);
else
    Pi_mig = [eye(N_reg), zeros(N_reg, 1)];
end
end

function w_dom = stationary_domestic_pop_vec(Pi_mig, pop_w_init)
N_reg  = numel(pop_w_init);
P_dom  = Pi_mig(1:N_reg, 1:N_reg);
rs     = sum(P_dom, 2);
m_pos  = (rs > 1e-12);
P_cond = eye(N_reg);
P_cond(m_pos, :) = P_dom(m_pos, :) ./ rs(m_pos);
A_stat = eye(N_reg) - P_cond' + ones(N_reg, N_reg);
w_raw  = (A_stat \ ones(N_reg, 1))';
w_pos  = max(0.0, w_raw);
w_dom  = w_pos / max(1e-15, sum(w_pos));
end

function mult_col = eval_tail_mult_h2c_batch(Spec, S_mat_Rx5, prob_w, tier3_on)
SG    = Spec.Slack;
P7    = Spec.Shocks;
gam_5 = double(SG.Gamma_Gate_5(:));
eps_5 = double(SG.Eps_Pole_5(:));
idx_p = P7.Primary_Slack_Anchor_Idx_7(:);
idx_q = P7.Secondary_Slack_Anchor_Idx_7(:);
w_pri = gam_5(idx_p) ./ max(1e-12, gam_5(idx_p) + gam_5(idx_q));

M_Rx5 = double(Spec.Eval_Gate_Fn(S_mat_Rx5));
w_row = w_pri';
G_Rx7 = (M_Rx5(:, idx_p) .^ w_row) .* (M_Rx5(:, idx_q) .^ (1.0 - w_row));

if ~tier3_on
    mult_col = G_Rx7 * prob_w;
    return;
end

N_r      = size(S_mat_Rx5, 1);
s_ref_r  = double(SG.S_Ref_Norm_5(:)');
S_cur    = min(1.0, max(0.0, double(S_mat_Rx5)));
U_rat    = (1.0 - S_cur) ./ max(1e-6, 1.0 - s_ref_r);
U_gov    = U_rat(:, idx_p) .* w_row + U_rat(:, idx_q) .* (1.0 - w_row);
sr_cap   = 1.0 - min(eps_5);
den_ss0  = max(1e-12, prob_w' * Spec.Resolvent_SS0_7x7 * ones(7, 1));
I_7      = eye(7);
o_7      = ones(7, 1);
mult_col = zeros(N_r, 1);

for r = 1:N_r
    ug  = U_gov(r, :)';
    Gam = Spec.Gamma0_7x7 .* sqrt(ug * ug');
    sr  = max(abs(eig(Gam)));
    if sr > sr_cap
        Gam = Gam * (sr_cap / sr);
    end
    Res         = (I_7 - Gam) \ I_7;
    mult_col(r) = (prob_w' * ((G_Rx7(r, :)' .* Res) * o_7)) / den_ss0;
end
end

function pz = extract_clean_pz_h2c(pz_full, nz0)
pz = pz_full(1:nz0, 1:nz0);
end

function D = build_left_shift_markov_h2c(nz)
D = [1.0, zeros(1, nz - 1); eye(nz - 1), zeros(nz - 1, 1)];
end

function T_6d = stack_reg_5d_h2c(S_struct, Regs, d1, d2, d3, d4, d5)
N_reg = numel(Regs);
T_6d  = zeros(d1, d2, d3, d4, d5, N_reg);
for r = 1:N_reg
    T_6d(:, :, :, :, :, r) = reshape(double(gather(S_struct.(['HH_', Regs{r}]))), [d1, d2, d3, d4, d5]);
end
end

function T_5d = stack_reg_v1_h2c(V_struct, Regs, d1, d2, d3, d4)
N_reg = numel(Regs);
T_5d  = zeros(d1, d2, d3, d4, N_reg);
for r = 1:N_reg
    T_5d(:, :, :, :, r) = reshape(double(gather(V_struct.(['HH_', Regs{r}])(:, :, :, :, 1))), [d1, d2, d3, d4]);
end
end

function T_5d = stack_reg_4d_h2c(S_struct, Regs, d1, d2, d3, d4)
N_reg = numel(Regs);
T_5d  = zeros(d1, d2, d3, d4, N_reg);
for r = 1:N_reg
    T_5d(:, :, :, :, r) = reshape(double(gather(S_struct.(['HH_', Regs{r}]))), [d1, d2, d3, d4]);
end
end

function v = get_bool_opt_h2c(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    v = logical(S.(fn));
else
    v = logical(defv);
end
end

function v = get_num_opt_h2c(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    v = double(S.(fn)(1));
else
    v = double(defv);
end
end

function s = get_str_opt_h2c(S, fn, defv)
if isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = defv;
end
end

function [jD_saf, jD_sub] = split_block_jdist_h2c(jD_in, Regs, nz0, alp_row, has_ret)
jD_saf = jD_in;
jD_sub = jD_in;
for r = 1:numel(Regs)
    hk   = ['HH_', Regs{r}];
    jd_r = double(gather(jD_in.(hk)));
    c_sl = jd_r(:, :, :, 1:nz0);
    h_sl = jd_r(:, :, :, (nz0 + 1):(2 * nz0));
    z_sl = zeros(size(c_sl));
    c_clean     = c_sl / max(1e-15, sum(c_sl(:)));
    jD_saf.(hk) = cat(4, c_clean, z_sl);
    if has_ret(r) && alp_row(r) > 0.0
        sh_h1_tot = min(alp_row(r), sum(h_sl(:)));
        sh_h1_sub = min(1.0, sh_h1_tot / alp_row(r));
        h_sum     = sum(h_sl(:));
        if h_sum > 1e-15
            h_norm = h_sl / h_sum;
        else
            h_norm = c_clean;
        end
        sub_4d      = cat(4, (1.0 - sh_h1_sub) * c_clean, sh_h1_sub * h_norm);
        jD_sub.(hk) = sub_4d / max(1e-15, sum(sub_4d(:)));
    else
        jD_sub.(hk) = jD_saf.(hk);
    end
end
end
function H2 = build_preshock_ss2_hist_h2c(Hist, DataSpec, Spec)
H2       = Hist;
SG       = Spec.Slack;
IB       = DataSpec.Infrastructure_Baseline;
eff_base = double(IB.Delivery_Efficiency_Base);
eff_ref  = double(IB.Delivery_Efficiency_Reform);
s_ss0_5  = double(SG.S_SS0_Init_5(:)');
s_ss2_5  = double(SG.S_SS2_Target_5(:)');
eps_5    = double(SG.Eps_Pole_5(:)');
nE       = Hist.N_Events;

damp_ss2 = min(1.0, (eff_base / max(1e-12, eff_ref)) * (mean(s_ss0_5) / max(1e-12, mean(s_ss2_5))));
reb_lift = eff_ref / max(1e-12, eff_base + eff_ref);
orig_drw = double(Hist.S_Drawdown_6x5);
orig_reb = double(Hist.S_Rebuilt_6x5);
orig_rat = sum(orig_reb, 2) ./ max(1e-12, sum(orig_drw, 2));

SPre_2 = zeros(nE, 5);
SDrw_2 = zeros(nE, 5);
SReb_2 = zeros(nE, 5);
SUnr_2 = zeros(nE, 5);
SPst_2 = zeros(nE, 5);

s_cur = s_ss2_5;
for e = 1:nE
    SPre_2(e, :) = s_cur;
    drw_e        = orig_drw(e, :) * damp_ss2;
    rat_e        = min(1.0, orig_rat(e) + (1.0 - orig_rat(e)) * reb_lift);
    reb_e        = drw_e * rat_e;
    unr_e        = max(0.0, drw_e - reb_e);
    pst_e        = min(1.0, max(eps_5, s_cur - drw_e + reb_e));
    SDrw_2(e, :) = drw_e;
    SReb_2(e, :) = reb_e;
    SUnr_2(e, :) = unr_e;
    SPst_2(e, :) = pst_e;
    s_cur        = pst_e;
end

H2.S_Pre_6x5        = SPre_2;
H2.S_Drawdown_6x5   = SDrw_2;
H2.S_Rebuilt_6x5    = SReb_2;
H2.S_Unreplaced_6x5 = SUnr_2;
H2.S_Post_6x5       = SPst_2;
end
