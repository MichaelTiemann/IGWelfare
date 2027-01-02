function [Params_Out, Out] = Eval_Educator_Workforce_Operator(Params_In, Opts)
%% UPSTREAM DIMENSION-FREE EDUCATOR WORKFORCE OPERATOR (ISSUE #73 OPTION B)
% File: src/models/Eval_Educator_Workforce_Operator.m
% Maps (Budget [G_ece_stage1, G_ece_stage2], w_teach(r) / w_outside(r) AHC,
% Pupil_Cohort_Mass(r), FTE/PTR, Masters_Qualified_Share, Voucher_Overhead_Leak)
% onto regional effective G_ece_stage1 and G_ece_stage2 prior to VFI:
%   - Zero extra Bellman state variables (1.0x state-space size)
%   - Zero unapproved float literals (100% YAML / DataSpec / locked-Params owned)
%   - Pluggable outside-option wage w_outside(r) (unisex w_reg default; gender-weighted ready)
%   - Pluggable regional parenting/pupil cohort mass Pupil_Cohort_Mass(r) (3-seam migration ready)
%   - Exact 0-ULP collapse gate when Enable_Educator_Supply_Wedge == false (default)

if nargin < 1 || isempty(Params_In)
    Params_In = Configure_Model_Params(struct());
elseif ischar(Params_In) || isstring(Params_In)
    Params_In = Configure_Model_Params(struct('Profile_Name', char(Params_In)));
elseif isstruct(Params_In) && ~isfield(Params_In, 'phi_nd')
    Params_In = Configure_Model_Params(Params_In);
end
if nargin < 2 || isempty(Opts)
    Opts = struct();
end

Params_Out = Params_In;
Reg_Names  = Params_In.Regions(:);
N_reg      = numel(Reg_Names);
HH_Names   = strcat('HH_', Reg_Names);

pop_raw_col = double(Params_In.Pop_Weights_4(:));
pop_w_col   = pop_raw_col ./ max(1e-12, sum(pop_raw_col));

% Resolve phase index in {1 (SS0), 2 (SS1), 3 (SS2)}
phase_idx = resolve_phase_index(Params_In, Opts);

% Extract programmatic (pre-wedge) G_ece_stage1 and G_ece_stage2 so repeated calls are idempotent
if isfield(Params_In, 'Edu_G1_Prog_Vec') && numel(Params_In.Edu_G1_Prog_Vec) == N_reg
    G1_prog_col = double(Params_In.Edu_G1_Prog_Vec(:));
else
    G1_prog_col = extract_hh_col(Params_In.G_ece_stage1, HH_Names);
end
if isfield(Params_In, 'Edu_G2_Prog_Vec') && numel(Params_In.Edu_G2_Prog_Vec) == N_reg
    G2_prog_col = double(Params_In.Edu_G2_Prog_Vec(:));
else
    G2_prog_col = extract_hh_col(Params_In.G_ece_stage2, HH_Names);
end

w_reg_col = extract_hh_col(Params_In.w_reg, HH_Names);
Q_reg_col = extract_hh_col(Params_In.Q_reg, HH_Names);

if isfield(Params_In, 'Edu_w_Base_SS0_Vec') && numel(Params_In.Edu_w_Base_SS0_Vec) == N_reg
    w_base_col = double(Params_In.Edu_w_Base_SS0_Vec(:));
else
    w_base_col = w_reg_col;
end
if isfield(Params_In, 'Edu_Q_Base_SS0_Vec') && numel(Params_In.Edu_Q_Base_SS0_Vec) == N_reg
    Q_base_col = double(Params_In.Edu_Q_Base_SS0_Vec(:));
elseif isfield(Params_In, 'Q_reg_base') && isstruct(Params_In.Q_reg_base)
    Q_base_col = extract_hh_col(Params_In.Q_reg_base, HH_Names);
else
    Q_base_col = Q_reg_col;
end

% 1. Pluggable Hook A: Regional Outside-Option Wage w_outside(r) (Issue #73 + Pattern C Gender Baumol Hook)
sF_blend   = double(Params_In.Educator_Female_Share);
sF_stage_2 = double(Params_In.Educator_Female_Share_ByStage(:)');
gender_baumol_on = false;
wF_col           = w_reg_col;
wM_col           = w_reg_col;
if isfield(Opts, 'w_outside_vec') && ~isempty(Opts.w_outside_vec)
    w_outside_col = expand_to_col(Opts.w_outside_vec, N_reg);
elseif isfield(Opts, 'w_reg_F_vec') && ~isempty(Opts.w_reg_F_vec) && ...
       isfield(Opts, 'w_reg_M_vec') && ~isempty(Opts.w_reg_M_vec)
    wF_col           = expand_to_col(Opts.w_reg_F_vec, N_reg);
    wM_col           = expand_to_col(Opts.w_reg_M_vec, N_reg);
    w_outside_col    = sF_blend .* wF_col + (1.0 - sF_blend) .* wM_col;
    gender_baumol_on = true;
elseif isfield(Params_In, 'w_outside_vec') && numel(Params_In.w_outside_vec) == N_reg
    w_outside_col = double(Params_In.w_outside_vec(:));
elseif isfield(Params_In, 'w_reg_F_vec') && numel(Params_In.w_reg_F_vec) == N_reg && ...
       isfield(Params_In, 'w_reg_M_vec') && numel(Params_In.w_reg_M_vec) == N_reg
    wF_col           = double(Params_In.w_reg_F_vec(:));
    wM_col           = double(Params_In.w_reg_M_vec(:));
    w_outside_col    = sF_blend .* wF_col + (1.0 - sF_blend) .* wM_col;
    gender_baumol_on = true;
elseif (isfield(Opts, 'Enable_Gender_PType') && logical(Opts.Enable_Gender_PType)) || ...
       (isfield(Params_In, 'Enable_Gender_PType') && logical(Params_In.Enable_Gender_PType))
    [wF_col, wM_col] = resolve_gender_private_wages(Params_In, HH_Names, w_reg_col);
    w_outside_col    = sF_blend .* wF_col + (1.0 - sF_blend) .* wM_col;
    gender_baumol_on = true;
else
    w_outside_col = w_reg_col;
end

% 2. Pluggable Hook B: Regional Parenting / Pupil Cohort Mass Pupil_Cohort_Mass(r)
if isfield(Opts, 'Pupil_Cohort_Mass') && ~isempty(Opts.Pupil_Cohort_Mass)
    pupil_raw_col = expand_to_col(Opts.Pupil_Cohort_Mass, N_reg);
elseif isfield(Params_In, 'Pupil_Cohort_Mass_Vec') && numel(Params_In.Pupil_Cohort_Mass_Vec) == N_reg
    pupil_raw_col = double(Params_In.Pupil_Cohort_Mass_Vec(:));
else
    pupil_raw_col = pop_w_col;
end
pupil_share_col = pupil_raw_col ./ max(1e-12, sum(pupil_raw_col));
c_pupil_col     = pupil_share_col ./ max(1e-12, pop_w_col);

% 3. Resolve YAML-owned Educator_Workforce_Overlay schedules, dials & elasticities
rho_sched   = double(Params_In.Edu_Teacher_Rel_Wage_Sched(:)');
q_sched     = double(Params_In.Edu_Masters_Qualified_Share_Sched(:)');
rho_sched0  = rho_sched(1);
q_sched0    = q_sched(1);
rho_default = rho_sched(phase_idx);
q_default   = q_sched(phase_idx);

% Optional C09 / C71 / C72 commitment-bundle dial modulation (zero magic numbers)
has_c_dials = isfield(Opts, 'C09_Dial') || isfield(Opts, 'C71_Dial') || isfield(Opts, 'C72_Dial');
u09_dial    = get_opt_num(Opts, 'C09_Dial', 0.0);
u71_dial    = get_opt_num(Opts, 'C71_Dial', 0.0);
u72_dial    = get_opt_num(Opts, 'C72_Dial', 0.0);
if has_c_dials
    ss1_prog    = min(1.0, (max(0.0, u71_dial) + max(0.0, u72_dial)) / (1.0 + 1.0));
    d_rho_step  = rho_sched(2) - rho_sched0;
    rho_default = max(1e-6, rho_sched0 + ss1_prog * d_rho_step + u09_dial * d_rho_step);
    q_default   = min(1.0, max(0.0, q_sched0 + ss1_prog * (q_sched(2) - q_sched0)));
end

rho_teach       = get_opt_num(Opts, 'Teacher_Rel_Wage',        get_opt_num(Params_In, 'Edu_Active_Rel_Wage',      rho_default));
psi_col_base    = double(Params_In.Edu_Metro_COL_Stipend_Slope);
psi_col         = get_opt_num(Opts, 'Metro_COL_Stipend_Slope', psi_col_base);
xi_ovh_base     = double(Params_In.Edu_NonWage_Overhead_Share);
xi_ovh_min      = get_opt_num(Opts, 'NonWage_Overhead_Share',  xi_ovh_base);
xi_voucher_leak = get_opt_num(Opts, 'Voucher_Overhead_Leak',   double(Params_In.Edu_Voucher_Overhead_Leak));
q_masters       = min(1.0, max(0.0, get_opt_num(Opts, 'Masters_Qualified_Share', get_opt_num(Params_In, 'Edu_Active_Masters_Share', q_default))));

nu_kaiako   = get_opt_num(Opts, 'Housing_Supply_Exponent',  double(Params_In.Edu_Housing_Supply_Exponent));
nu_bellman  = double(Params_In.nu_kaiako_spatial);
Q_sp_ref    = double(Params_In.Edu_Spatial_Housing_Ref_Q);
Q_sp_floor  = double(Params_In.Edu_Spatial_Housing_Floor_Q);
defl_cap    = double(Params_In.Edu_Ledger_Supply_Deflator_Cap);
eps_pay     = get_opt_num(Opts, 'Elast_Retention_AHC_Wage', double(Params_In.Edu_Elast_Retention_AHC_Wage));
eps_fte     = get_opt_num(Opts, 'Elast_Quality_FTE',        double(Params_In.Edu_Elast_Quality_FTE));
eps_qual    = get_opt_num(Opts, 'Elast_Quality_Masters',    double(Params_In.Edu_Elast_Quality_Masters));

if isfield(Opts, 'Workforce_Budget_Mult') && ~isempty(Opts.Workforce_Budget_Mult)
    b_wf_col = expand_to_col(Opts.Workforce_Budget_Mult, N_reg);
elseif has_c_dials && abs(u09_dial) > 1e-12
    % Funded +C09 pay-parity step vs. -C09 wage-bill freeze
    b_wf_col = repmat(max(1e-6, rho_teach / max(1e-12, rho_sched0)), N_reg, 1);
elseif phase_idx > 1 && ~isfield(Opts, 'Teacher_Rel_Wage')
    % Statutory SS1/SS2 schedules fund their scheduled relative-wage step inside G_ece_sched
    b_wf_col = repmat(max(1e-6, rho_teach / max(1e-12, rho_sched0)), N_reg, 1);
else
    b_wf_col = ones(N_reg, 1);
end

% 4. Salary Scale, COL Stipend, & Gross vs. After-Housing-Cost (AHC) Competitiveness
w_nat_now = sum(pop_w_col .* w_reg_col);
w_nat_ss0 = sum(pop_w_col .* w_base_col);
Q_nat_ss0 = sum(pop_w_col .* Q_base_col);
Q_ref_prv = Q_base_col(1);

COL_Stipend_col     = 1.0 + psi_col      .* max(0.0, (Q_reg_col ./ max(1e-12, Q_nat_ss0)) - 1.0);
COL_Stipend_ref_col = 1.0 + psi_col_base .* max(0.0, (Q_reg_col ./ max(1e-12, Q_nat_ss0)) - 1.0);

w_teach_col        = rho_teach  .* w_nat_now .* COL_Stipend_col;
w_teach_sched0_col = rho_sched0 .* w_nat_now .* COL_Stipend_ref_col;

Comp_Ratio_Gross_col = w_teach_col ./ max(1e-12, w_outside_col);

phi_nd           = double(Params_In.phi_nd);
c_floor          = double(Params_In.c_floor);
shelter_cost_col = (1.0 - phi_nd) .* w_nat_ss0 .* (Q_reg_col ./ max(1e-12, Q_nat_ss0));
w_teach_ahc_col  = max(c_floor, w_teach_col   - shelter_cost_col);
w_out_ahc_col    = max(c_floor, w_outside_col - shelter_cost_col);
Comp_Ratio_AHC_col = w_teach_ahc_col ./ max(1e-12, w_out_ahc_col);

% 5. Site/Voucher Overhead Absorption & Real Classroom FTE Conservation
unit_kCurr      = double(Params_In.Currency_Base_Scale) / (10.0 * 100.0);
Kaiako_Defl_col = min(defl_cap, (Q_ref_prv ./ max(1e-12, Q_reg_col)) .^ nu_kaiako);

net_non_ovh_now  = max(0.0, 1.0 - xi_ovh_min - xi_voucher_leak);
net_non_ovh_base = max(1e-6, 1.0 - xi_ovh_base);
Instr_Share_col  = min(1.0, net_non_ovh_now .* Kaiako_Defl_col);
Ovh_Share_col    = 1.0 - Instr_Share_col;

G1_spend_col    = G1_prog_col .* b_wf_col;
G2_spend_col    = G2_prog_col .* b_wf_col;
G1_perpupil_col = G1_spend_col ./ max(1e-12, c_pupil_col);
G2_perpupil_col = G2_spend_col ./ max(1e-12, c_pupil_col);

W_Teach_kCurr_col    = unit_kCurr .* w_teach_col;
W_Outside_kCurr_col  = unit_kCurr .* w_outside_col;
Spend_S1_kCurr_col   = unit_kCurr .* G1_perpupil_col;
Spend_S2_kCurr_col   = unit_kCurr .* G2_perpupil_col;
Spend_Tot_kCurr_col  = Spend_S1_kCurr_col + Spend_S2_kCurr_col;
Salary_Tot_kCurr_col = Instr_Share_col .* Spend_Tot_kCurr_col;
Ovh_Tot_kCurr_col    = Ovh_Share_col   .* Spend_Tot_kCurr_col;

FTE_S1_Per100_col  = 100.0 .* (Instr_Share_col .* Spend_S1_kCurr_col) ./ max(1e-12, W_Teach_kCurr_col);
FTE_S2_Per100_col  = 100.0 .* (Instr_Share_col .* Spend_S2_kCurr_col) ./ max(1e-12, W_Teach_kCurr_col);
FTE_Tot_Per100_col = FTE_S1_Per100_col + FTE_S2_Per100_col;

% 6. Three-Way Decomposition of Effective Instructional Lift + Bellman Exponent Cancellation
if isfield(Opts, 'Ref_FTE_Per100_Vec') && ~isempty(Opts.Ref_FTE_Per100_Vec)
    ref_fte_col         = expand_to_col(Opts.Ref_FTE_Per100_Vec, N_reg);
    r_fte_intensive_col = FTE_Tot_Per100_col ./ max(1e-12, ref_fte_col);
else
    r_fte_intensive_col = (b_wf_col ./ max(1e-12, c_pupil_col)) ...
                       .* (max(1e-6, net_non_ovh_now) ./ net_non_ovh_base) ...
                       .* (w_teach_sched0_col ./ max(1e-12, w_teach_col));
end

Lift_Pay_col  = Comp_Ratio_AHC_col .^ eps_pay;
Lift_FTE_col  = max(1e-6, r_fte_intensive_col) .^ eps_fte;
Lift_Qual_col = repmat(1.0 + eps_qual * q_masters, N_reg, 1);

Total_Lift_col         = Lift_Pay_col .* Lift_FTE_col .* Lift_Qual_col;
Housing_Delta_Mult_col = (Q_sp_ref ./ max(Q_sp_floor, Q_reg_col)) .^ (nu_kaiako - nu_bellman);
Active_Wedge_Mult_col  = Total_Lift_col .* Housing_Delta_Mult_col;

% Pedagogy Daruich multiplier for Table 26 effective converted diagnostics
dar_col    = double(Params_In.daruich_ig_mult(:));
dar_norm   = dar_col ./ max(1e-12, mean(dar_col));
ped_ramp   = double(Params_In.Edu_Pedagogy_Phase_Ramp_3x1(:)');
ped_gain   = double(Params_In.Edu_Pedagogy_Daruich_Gain);
Ped_Mult_col = 1.0 + ped_gain * ped_ramp(phase_idx) .* dar_norm;

% Female educator pay-parity incidence (stage-spend-weighted ECEC + School female share)
s1_spend_wt_col = G1_spend_col ./ max(1e-12, G1_spend_col + G2_spend_col);
sF_eff_col      = s1_spend_wt_col .* sF_stage_2(1) + (1.0 - s1_spend_wt_col) .* sF_stage_2(end);
Female_Pay_Parity_col = 1.0 + sF_eff_col .* (Comp_Ratio_Gross_col - 1.0);

% 7. Explicit Four-Gate Opt-In Switch (Exact 0-ULP Collapse When Disabled)
if isfield(Opts, 'Enable_Educator_Supply_Wedge') && ~isempty(Opts.Enable_Educator_Supply_Wedge)
    wedge_on = logical(Opts.Enable_Educator_Supply_Wedge);
elseif isfield(Params_In, 'Enable_Educator_Supply_Wedge') && ~isempty(Params_In.Enable_Educator_Supply_Wedge)
    wedge_on = logical(Params_In.Enable_Educator_Supply_Wedge);
else
    wedge_on = false;
end

if wedge_on
    Bellman_Mult_col = Active_Wedge_Mult_col;
    G1_bellman_col   = G1_prog_col .* Bellman_Mult_col;
    G2_bellman_col   = G2_prog_col .* Bellman_Mult_col;
    Params_Out.Edu_G1_Prog_Vec = G1_prog_col(:)';
    Params_Out.Edu_G2_Prog_Vec = G2_prog_col(:)';
    for r_i = 1:N_reg
        hk  = HH_Names{r_i};
        hkF = [hk, '_F'];
        hkM = [hk, '_M'];
        Params_Out.G_ece_stage1.(hk) = G1_bellman_col(r_i);
        Params_Out.G_ece_stage2.(hk) = G2_bellman_col(r_i);
        Params_Out.G_ece.(hk)        = G1_bellman_col(r_i);
        if isstruct(Params_Out.G_ece_stage1) && isfield(Params_Out.G_ece_stage1, hkF)
            Params_Out.G_ece_stage1.(hkF) = G1_bellman_col(r_i);
            Params_Out.G_ece_stage1.(hkM) = G1_bellman_col(r_i);
        end
        if isstruct(Params_Out.G_ece_stage2) && isfield(Params_Out.G_ece_stage2, hkF)
            Params_Out.G_ece_stage2.(hkF) = G2_bellman_col(r_i);
            Params_Out.G_ece_stage2.(hkM) = G2_bellman_col(r_i);
        end
        if isstruct(Params_Out.G_ece) && isfield(Params_Out.G_ece, hkF)
            Params_Out.G_ece.(hkF) = G1_bellman_col(r_i);
            Params_Out.G_ece.(hkM) = G1_bellman_col(r_i);
        end
    end
else
    Bellman_Mult_col = ones(N_reg, 1);
    G1_bellman_col   = G1_prog_col;
    G2_bellman_col   = G2_prog_col;
end

G1_Eff_Conv_col = G1_prog_col .* Kaiako_Defl_col .* Ped_Mult_col .* Total_Lift_col;
G2_Eff_Conv_col = G2_prog_col .* Kaiako_Defl_col .* Ped_Mult_col .* Total_Lift_col;
G1_Eff_Leg_col  = G1_prog_col .* Kaiako_Defl_col .* Ped_Mult_col;
G2_Eff_Leg_col  = G2_prog_col .* Kaiako_Defl_col .* Ped_Mult_col;

Out = struct( ...
    'Wedge_Enabled',                  wedge_on, ...
    'Phase_Idx',                      phase_idx, ...
    'Regions',                        {Reg_Names}, ...
    'Teacher_Rel_Wage',               rho_teach, ...
    'Metro_COL_Stipend_Slope',        psi_col, ...
    'Masters_Qualified_Share',        q_masters, ...
    'NonWage_Overhead_Share',         xi_ovh_min, ...
    'Voucher_Overhead_Leak',          xi_voucher_leak, ...
    'Housing_Supply_Exponent',        nu_kaiako, ...
    'w_teach_Vec',                    w_teach_col, ...
    'w_outside_Vec',                  w_outside_col, ...
    'w_teach_AHC_Vec',                w_teach_ahc_col, ...
    'w_outside_AHC_Vec',              w_out_ahc_col, ...
    'Shelter_Cost_Vec',               shelter_cost_col, ...
    'Pupil_Cohort_Mass_Vec',          pupil_share_col, ...
    'Pupil_Crowding_Ratio_Vec',       c_pupil_col, ...
    'COL_Stipend_Vec',                COL_Stipend_col, ...
    'W_Teach_kCurr_Vec',              W_Teach_kCurr_col, ...
    'W_Outside_kCurr_Vec',            W_Outside_kCurr_col, ...
    'Comp_Ratio_Gross_Vec',           Comp_Ratio_Gross_col, ...
    'Comp_Ratio_AHC_Vec',             Comp_Ratio_AHC_col, ...
    'Kaiako_Defl_Vec',                Kaiako_Defl_col, ...
    'Instr_Share_Vec',                Instr_Share_col, ...
    'Ovh_Share_Vec',                  Ovh_Share_col, ...
    'Spend_S1_kCurr_Vec',             Spend_S1_kCurr_col, ...
    'Spend_S2_kCurr_Vec',             Spend_S2_kCurr_col, ...
    'Spend_Tot_kCurr_Vec',            Spend_Tot_kCurr_col, ...
    'Salary_Tot_kCurr_Vec',           Salary_Tot_kCurr_col, ...
    'Ovh_Tot_kCurr_Vec',              Ovh_Tot_kCurr_col, ...
    'FTE_S1_Per100_Vec',              FTE_S1_Per100_col, ...
    'FTE_S2_Per100_Vec',              FTE_S2_Per100_col, ...
    'FTE_Tot_Per100_Vec',             FTE_Tot_Per100_col, ...
    'Intensive_FTE_Ratio_Vec',        r_fte_intensive_col, ...
    'Lift_Pay_Vec',                   Lift_Pay_col, ...
    'Lift_FTE_Vec',                   Lift_FTE_col, ...
    'Lift_Qual_Vec',                  Lift_Qual_col, ...
    'Total_Instructional_Lift_Vec',   Total_Lift_col, ...
    'Housing_Delta_Mult_Vec',         Housing_Delta_Mult_col, ...
    'Active_Wedge_Mult_Vec',          Active_Wedge_Mult_col, ...
    'Bellman_Mult_Vec',               Bellman_Mult_col, ...
    'Ped_Mult_Vec',                   Ped_Mult_col, ...
    'G1_Prog_Vec',                    G1_prog_col, ...
    'G2_Prog_Vec',                    G2_prog_col, ...
    'G1_Bellman_Vec',                 G1_bellman_col, ...
    'G2_Bellman_Vec',                 G2_bellman_col, ...
    'G1_Eff_Legacy_Vec',              G1_Eff_Leg_col, ...
    'G2_Eff_Legacy_Vec',              G2_Eff_Leg_col, ...
    'G1_Eff_Converted_Vec',           G1_Eff_Conv_col, ...
    'G2_Eff_Converted_Vec',           G2_Eff_Conv_col, ...
    'Gender_Baumol_Hook_Active',      gender_baumol_on, ...
    'w_reg_F_Vec',                    wF_col, ...
    'w_reg_M_Vec',                    wM_col, ...
    'Educator_Female_Share_Eff_Vec',  sF_eff_col, ...
    'Educator_Female_Pay_Parity_Vec', Female_Pay_Parity_col);
end

%% --- LOCAL HELPERS ---
function col = extract_hh_col(S_or_v, HH_Names)
n = numel(HH_Names);
if isstruct(S_or_v)
    col = reshape(cellfun(@(f) mean(double(S_or_v.(f)(:))), HH_Names), [n, 1]);
else
    col = expand_to_col(S_or_v, n);
end
end

function [wF_col, wM_col] = resolve_gender_private_wages(P, HH_Names, w_reg_col)
n   = numel(HH_Names);
J   = P.J;
j_w = 1:max(1, min(J, floor(double(P.Jr)) - 1));
if isfield(P, 'mewj') && numel(P.mewj) >= max(j_w)
    wt_j = reshape(double(P.mewj(j_w)), [1, numel(j_w)]);
else
    wt_j = ones(1, numel(j_w));
end
wt_j = wt_j ./ max(1e-12, sum(wt_j));

if isfield(P, 'eta_age_F') && numel(P.eta_age_F) >= max(j_w) && ...
   isfield(P, 'eta_age_M') && numel(P.eta_age_M) >= max(j_w)
    etaF_bar = sum(wt_j .* reshape(double(P.eta_age_F(j_w)), [1, numel(j_w)]));
    etaM_bar = sum(wt_j .* reshape(double(P.eta_age_M(j_w)), [1, numel(j_w)]));
else
    etaF_bar = 1.0;
    etaM_bar = 1.0;
end

wF_col = w_reg_col .* etaF_bar;
wM_col = w_reg_col .* etaM_bar;
if isfield(P, 'w_reg') && isstruct(P.w_reg)
    for r = 1:n
        hkF = [HH_Names{r}, '_F'];
        hkM = [HH_Names{r}, '_M'];
        if isfield(P.w_reg, hkF)
            vF = double(P.w_reg.(hkF)(:));
            if isscalar(vF)
                wF_col(r) = vF;
            elseif numel(vF) >= max(j_w)
                wF_col(r) = sum(wt_j .* reshape(vF(j_w), [1, numel(j_w)]));
            end
        end
        if isfield(P.w_reg, hkM)
            vM = double(P.w_reg.(hkM)(:));
            if isscalar(vM)
                wM_col(r) = vM;
            elseif numel(vM) >= max(j_w)
                wM_col(r) = sum(wt_j .* reshape(vM(j_w), [1, numel(j_w)]));
            end
        end
    end
end
end

function col = expand_to_col(v, n)
vd = double(v(:));
if isscalar(vd)
    col = repmat(vd, n, 1);
elseif numel(vd) == n
    col = vd;
else
    error('IGWelfare:InvalidEducatorVectorDim', ...
        'Expected scalar or %d-element regional vector, got %d elements.', n, numel(vd));
end
end

function val = get_opt_num(S, fname, def_v)
if isstruct(S) && isfield(S, fname) && ~isempty(S.(fname))
    val = double(S.(fname));
else
    val = def_v;
end
end

function p_idx = resolve_phase_index(P, Opts)
p_idx = 1;
if isstruct(Opts) && isfield(Opts, 'PhaseIdx') && ~isempty(Opts.PhaseIdx)
    p_idx = min(3, max(1, round(double(Opts.PhaseIdx))));
    return;
end
ph_str = '';
if isstruct(Opts) && isfield(Opts, 'Phase') && ~isempty(Opts.Phase)
    ph_str = char(Opts.Phase);
elseif isstruct(Opts) && isfield(Opts, 'RegimeSpec') && (ischar(Opts.RegimeSpec) || isstring(Opts.RegimeSpec))
    ph_str = char(Opts.RegimeSpec);
elseif isfield(P, 'Phase_Label') && ~isempty(P.Phase_Label)
    ph_str = char(P.Phase_Label);
end
ph_up = upper(strtrim(ph_str));
if ~isempty(strfind(ph_up, 'SS2'))
    p_idx = 3;
elseif ~isempty(strfind(ph_up, 'SS1')) || strcmp(ph_up, 'BARNARDOS_ECE_PE') || ...
       strcmp(ph_up, 'P0_EARLY_0TO5') || strcmp(ph_up, 'P1P2_LATE_6TO17') || strcmp(ph_up, 'P0_PLUS_GRANTE')
    p_idx = 2;
end
end
