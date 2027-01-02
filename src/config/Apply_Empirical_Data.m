function Params = Apply_Empirical_Data(Params, DataSpec)
%% TIER B PROVENANCE CONTRACT: EXTERNAL, STATUTORY & MACRO-SPATIAL DATA
% File: src/config/Apply_Empirical_Data.m
% Maps Layer 1 DataSpec (Load_Empirical_Profile), Layer 2 RolloutSpec, and Layer 3
% ContingencySpec into flat/PType-keyed fields on Params.
%
% STRICT INVARIANT: Every struct-valued field placed onto Params MUST be keyed
% exclusively by VFI Toolkit Permanent Types ('HH_*' / 'Firm_*'). Non-PType
% structs (DataSpec, RolloutSpec, ContingencySpec) are NEVER stored inside Params.

if nargin < 1 || isempty(Params)
    Params = Configure_Grid_And_Prefs(struct());
end

% Strip any legacy non-PType structs if passed in by an older workspace
legacy_non_ptype = {'DataSpec', 'RolloutSpec', 'ContingencySpec'};
for k = 1:numel(legacy_non_ptype)
    fn = legacy_non_ptype{k};
    if isfield(Params, fn)
        if strcmp(fn, 'DataSpec') && isstruct(Params.DataSpec) && isfield(Params.DataSpec, 'Profile_ID') ...
                && (~isfield(Params, 'Profile_ID') || isempty(Params.Profile_ID))
            Params.Profile_ID = Params.DataSpec.Profile_ID;
        end
        Params = rmfield(Params, fn);
    end
end

if isfield(Params, 'Spatial_Mode') && ~isempty(Params.Spatial_Mode)
    sp_mode_req = Params.Spatial_Mode;
else
    sp_mode_req = '4reg';
end
if nargin >= 2 && ~isempty(DataSpec)
    if ischar(DataSpec) || isstring(DataSpec)
        DataSpec = Load_Empirical_Profile(DataSpec, sp_mode_req);
    end
elseif isfield(Params, 'Profile_Name') && ~isempty(Params.Profile_Name)
    DataSpec = Load_Empirical_Profile(Params.Profile_Name, sp_mode_req);
elseif isfield(Params, 'Profile_ID') && ~isempty(Params.Profile_ID)
    DataSpec = Load_Empirical_Profile(Params.Profile_ID, sp_mode_req);
elseif isfield(Params, 'Calibration_Anchor') && ~isempty(Params.Calibration_Anchor)
    DataSpec = Load_Empirical_Profile(Params.Calibration_Anchor, sp_mode_req);
else
    DataSpec = Load_Empirical_Profile('NZ_Dunedin1972', sp_mode_req);
end

Params.Profile_ID         = DataSpec.Profile_ID;
Params.Calibration_Anchor = DataSpec.Legacy_Alias;
Params.DataSpec_Digest    = DataSpec.Digest;

dt       = Params.dt;
scale_dt = dt / 5;

%% 1. DEMOGRAPHIC SURVIVAL, FERTILITY & MIGRATION VECTORS (INTERPOLATED TO J)
sj_5yr  = DataSpec.Demography_5yr.sj(:)';
fj_5yr  = DataSpec.Demography_5yr.fj(:)';
mig_5yr = DataSpec.Demography_5yr.mig_rate_j(:)';
Params.sj_5yr_ref = sj_5yr;

if dt == 5 && numel(sj_5yr) == Params.J
    Params.sj         = sj_5yr;
    Params.fj         = fj_5yr;
    Params.mig_rate_j = mig_5yr;
else
    age_5yr_mid = DataSpec.Demography_5yr.Age_Mid(:)';
    age_dt_mid  = linspace(20 + dt/2, 100 - dt/2, Params.J);

    sj_interp         = interp1(age_5yr_mid, sj_5yr, age_dt_mid, 'pchip');
    Params.sj         = max(0, min(0.999, sj_interp)) .^ scale_dt;
    Params.sj(end)    = 0.0;

    Params.fj         = max(0, interp1(age_5yr_mid, fj_5yr, age_dt_mid, 'linear', 0)) * scale_dt;
    Params.mig_rate_j = interp1(age_5yr_mid, mig_5yr, age_dt_mid, 'linear', 0) * scale_dt;
end

% Stationary age-cohort weights mewj from demographic Leslie/survival + migration operator (same contract as sj):
if ~isfield(Params, 'mewj') || numel(Params.mewj) ~= Params.J
    T_demo       = diag(Params.sj(1:end-1), -1);
    T_demo(1, :) = Params.fj * 0.5;
    N_pop        = ones(Params.J, 1) / Params.J;
    mig_col      = Params.mig_rate_j(:);
    for it_d = 1:200
        N_pop = max(0, T_demo * N_pop + mig_col .* N_pop);
        N_pop = N_pop / sum(N_pop);
    end
    Params.mewj = N_pop';
end

%% 2. STATUTORY TAX, PENSION, RETURN & INSTITUTIONAL BASELINES
% Strict 1-to-1 schema binding from DataSpec.Institutions (validated complete by Load_Empirical_Profile;
% zero case-translation maps and zero silent defaults; respects explicit caller overrides on Params):
if ~isfield(Params, 'r'), Params.r = (1 + 0.20)^scale_dt - 1; end
inst_fields = fieldnames(DataSpec.Institutions);
for k = 1:numel(inst_fields)
    fn = inst_fields{k};
    if ~isfield(Params, fn)
        Params.(fn) = DataSpec.Institutions.(fn);
    end
end

%% 3. SPATIAL TOPOLOGY, 2-NODE HVDC/DATACENTER OVERLAY, MONETARY ANCHORS & PTYPE GRIDS
N_reg_ds                    = DataSpec.N_reg;
Reg_Names_ds                = DataSpec.Regions;
RT_ds                       = DataSpec.Reg_Table;
Topo_ds                     = Resolve_Region_Topology(DataSpec);
Params.Spatial_Mode         = DataSpec.Spatial_Mode;
Params.N_reg                = N_reg_ds;
Params.Regions              = Reg_Names_ds;
Params.Reg_Names_4          = DataSpec.Spatial_4Reg.Regions;
Params.Reg_Names_5          = [DataSpec.Spatial_4Reg.Regions, {'National'}];
Params.Regions_5Reg         = DataSpec.Spatial_5Reg.Regions;
Params.Reg_Names_5Reg_Nat   = [DataSpec.Spatial_5Reg.Regions, {'National'}];
Params.Pop_Shares           = DataSpec.Pop_Shares;
Params.Firm_Shares          = DataSpec.Firm_Shares;
Params.Pop_Weights_5Reg     = DataSpec.Spatial_5Reg.Pop_Shares;
Params.Firm_Weights_5Reg    = DataSpec.Spatial_5Reg.Firm_Shares;
Params.u_target_5x6         = DataSpec.Spatial_5Reg.u_target_mig;
Params.Node_North_Share     = Topo_ds.Node_North_Share;
Params.Node_South_Share     = Topo_ds.Node_South_Share;
Params.External_Dest_Label  = DataSpec.External_Dest_Label;
Params.Primate_Region_ID    = DataSpec.Primate_Region_ID;
Params.Primate_Region_Idx   = DataSpec.Primate_Region_Idx;
Params.Primate_HH_Type      = ['HH_', DataSpec.Primate_Region_ID];
Params.Representative_Urban_ID  = DataSpec.Representative_Urban_ID;
Params.Representative_Urban_Idx = DataSpec.Representative_Urban_Idx;

% Flat 2-node HVDC & datacenter overlay parameters (zero non-PType structs on Params; respects caller overrides!)
eg = DataSpec.Energy_Grid_Overlay;
Params.Grid_Node_Labels               = eg.Grid_Node_Labels(:)';
Params.Primary_Hydro_Export_Direction = char(eg.Primary_Hydro_Export_Direction);
if ~isfield(Params, 'Rural_North_Pop_Split'),    Params.Rural_North_Pop_Split    = eg.Rural_North_Pop_Split;       end
if ~isfield(Params, 'Rural_North_Firm_Split'),   Params.Rural_North_Firm_Split   = eg.Rural_North_Firm_Split;      end
if ~isfield(Params, 'Large_North_Energy_Share'), Params.Large_North_Energy_Share = eg.Large_North_Energy_Share;    end
if ~isfield(Params, 'HVDC_Cap_S2N_Share'),       Params.HVDC_Cap_S2N_Share       = eg.HVDC_Cap_S2N_Share;          end
if ~isfield(Params, 'HVDC_Cap_N2S_Share'),       Params.HVDC_Cap_N2S_Share       = eg.HVDC_Cap_N2S_Share;          end
if ~isfield(Params, 'HVDC_Loss_Quad'),           Params.HVDC_Loss_Quad           = eg.HVDC_Loss_Quad;              end
if ~isfield(Params, 'DC_Load_Sched_N'),          Params.DC_Load_Sched_N          = eg.DC_Load_Sched_N(:)';         end
if ~isfield(Params, 'DC_Load_Sched_S'),          Params.DC_Load_Sched_S          = eg.DC_Load_Sched_S(:)';         end
if ~isfield(Params, 'phi_DC_N'),                 Params.phi_DC_N                 = eg.phi_DC_N;                    end
if ~isfield(Params, 'phi_DC_S'),                 Params.phi_DC_S                 = eg.phi_DC_S;                    end

% Flat Educator Workforce Overlay fields (zero non-PType structs on Params; respects caller overrides!)
ew_obs = DataSpec.Educator_Workforce_Overlay.Observables;
ew_lck = DataSpec.Educator_Workforce_Overlay.Structural_Lock;
if ~isfield(Params, 'Enable_Educator_Supply_Wedge')
    Params.Enable_Educator_Supply_Wedge = logical(ew_lck.Enable_Educator_Supply_Wedge_Default);
end
if ~isfield(Params, 'Edu_Teacher_Rel_Wage_Sched'),      Params.Edu_Teacher_Rel_Wage_Sched      = double(ew_obs.Teacher_Rel_Wage_Sched_3x1(:)');      end
if ~isfield(Params, 'Edu_Baseline_PTR_Stage1'),         Params.Edu_Baseline_PTR_Stage1         = double(ew_obs.Baseline_PTR_Stage1);                 end
if ~isfield(Params, 'Edu_Baseline_PTR_Stage2'),         Params.Edu_Baseline_PTR_Stage2         = double(ew_obs.Baseline_PTR_Stage2);                 end
if ~isfield(Params, 'Edu_NonWage_Overhead_Share'),      Params.Edu_NonWage_Overhead_Share      = double(ew_obs.NonWage_Overhead_Share);              end
if ~isfield(Params, 'Edu_Metro_COL_Stipend_Slope'),     Params.Edu_Metro_COL_Stipend_Slope     = double(ew_obs.Metro_COL_Stipend_Slope);             end
if ~isfield(Params, 'Edu_Masters_Qualified_Share_Sched'),Params.Edu_Masters_Qualified_Share_Sched=double(ew_obs.Masters_Qualified_Share_Sched_3x1(:)');end
if ~isfield(Params, 'Educator_Female_Share'),           Params.Educator_Female_Share           = double(ew_obs.Educator_Female_Share);               end
if ~isfield(Params, 'Educator_Female_Share_ByStage'),   Params.Educator_Female_Share_ByStage   = double(ew_obs.Educator_Female_Share_ByStage_2x1(:)');end
if ~isfield(Params, 'Edu_Voucher_Overhead_Leak'),       Params.Edu_Voucher_Overhead_Leak       = double(ew_obs.Voucher_Overhead_Leak_Default);       end
if ~isfield(Params, 'Edu_Housing_Supply_Exponent'),     Params.Edu_Housing_Supply_Exponent     = double(ew_lck.Housing_Supply_Exponent);             end
if ~isfield(Params, 'Edu_Spatial_Housing_Ref_Q'),       Params.Edu_Spatial_Housing_Ref_Q       = double(ew_lck.Spatial_Housing_Ref_Q);               end
if ~isfield(Params, 'Edu_Spatial_Housing_Floor_Q'),     Params.Edu_Spatial_Housing_Floor_Q     = double(ew_lck.Spatial_Housing_Floor_Q);             end
if ~isfield(Params, 'Edu_Ledger_Supply_Deflator_Cap'),  Params.Edu_Ledger_Supply_Deflator_Cap  = double(ew_lck.Ledger_Supply_Deflator_Cap);          end
if ~isfield(Params, 'Edu_Pedagogy_Daruich_Gain'),       Params.Edu_Pedagogy_Daruich_Gain       = double(ew_lck.Pedagogy_Daruich_Gain);               end
if ~isfield(Params, 'Edu_Pedagogy_Phase_Ramp_3x1'),     Params.Edu_Pedagogy_Phase_Ramp_3x1     = double(ew_lck.Pedagogy_Phase_Ramp_3x1(:)');         end
if ~isfield(Params, 'Edu_Elast_Retention_AHC_Wage'),    Params.Edu_Elast_Retention_AHC_Wage    = double(ew_lck.Elast_Retention_AHC_Wage);            end
if ~isfield(Params, 'Edu_Elast_Quality_FTE'),           Params.Edu_Elast_Quality_FTE           = double(ew_lck.Elast_Quality_FTE);                   end
if ~isfield(Params, 'Edu_Elast_Quality_Masters'),       Params.Edu_Elast_Quality_Masters       = double(ew_lck.Elast_Quality_Masters);               end

% Flat Lifecycle_Migration Overlay fields (zero non-PType structs on Params; respects caller overrides!)
lm          = DataSpec.Lifecycle_Migration;
lm_obs      = lm.Observables;
lm_lck      = lm.Structural_Lock;
age_5yr_ref = DataSpec.Demography_5yr.Age_Mid(:)';
if ~isfield(Params, 'Adult_Launch_Age_Yrs')
    Params.Adult_Launch_Age_Yrs = double(age_5yr_ref(1) - (age_5yr_ref(2) - age_5yr_ref(1)) / 2);
end
if ~isfield(Params, 'Enable_Lifecycle_Internal_Migration')
    Params.Enable_Lifecycle_Internal_Migration = logical(lm_lck.Enable_Lifecycle_Internal_Migration);
end
if ~isfield(Params, 'Enable_Launch_Domestic_Mass_Flow')
    Params.Enable_Launch_Domestic_Mass_Flow = logical(lm_lck.Enable_Launch_Domestic_Mass_Flow);
end
if ~isfield(Params, 'Enable_Newcomer_Whanau_Ramp')
    Params.Enable_Newcomer_Whanau_Ramp = logical(lm_lck.Enable_Newcomer_Whanau_Ramp);
end
if ~isfield(Params, 'Newcomer_Whanau_Init_Retention')
    Params.Newcomer_Whanau_Init_Retention = double(lm_lck.Newcomer_Whanau_Init_Retention);
end
if ~isfield(Params, 'Newcomer_Whanau_Rebuild_HalfLife_Yrs')
    Params.Newcomer_Whanau_Rebuild_HalfLife_Yrs = double(lm_lck.Newcomer_Whanau_Rebuild_HalfLife_Yrs);
end
if ~isfield(Params, 'Enable_Seam1_QuasiHyperbolic_Bias')
    Params.Enable_Seam1_QuasiHyperbolic_Bias = logical(lm_lck.Enable_Seam1_QuasiHyperbolic_Bias);
end
if ~isfield(Params, 'Seam1_QuasiHyperbolic_Beta')
    Params.Seam1_QuasiHyperbolic_Beta = double(lm_lck.Seam1_QuasiHyperbolic_Beta);
end
if ~isfield(Params, 'Enable_Hazard_Retreat_Migration')
    Params.Enable_Hazard_Retreat_Migration = logical(lm_lck.Enable_Hazard_Retreat_Migration);
end
if ~isfield(Params, 'Hazard_Buyout_Recovery_Share')
    Params.Hazard_Buyout_Recovery_Share = double(lm_lck.Hazard_Buyout_Recovery_Share);
end
if ~isfield(Params, 'Enable_OE_Return_Migration')
    Params.Enable_OE_Return_Migration = logical(lm_lck.Enable_OE_Return_Migration);
end
if ~isfield(Params, 'OE_Savings_Rate_External'),           Params.OE_Savings_Rate_External           = double(lm_lck.OE_Savings_Rate_External);           end
if ~isfield(Params, 'OE_Rent_Cost_Rate_External'),         Params.OE_Rent_Cost_Rate_External         = double(lm_lck.OE_Rent_Cost_Rate_External);         end
if ~isfield(Params, 'OE_Skill_Upgrade_Prob_5Yr'),          Params.OE_Skill_Upgrade_Prob_5Yr          = double(lm_lck.OE_Skill_Upgrade_Prob_5Yr);          end
if ~isfield(Params, 'OE_Return_Base_Hazard_PreParenting'), Params.OE_Return_Base_Hazard_PreParenting = double(lm_lck.OE_Return_Base_Hazard_PreParenting); end
if ~isfield(Params, 'OE_Return_Base_Hazard_Midlife'),      Params.OE_Return_Base_Hazard_Midlife      = double(lm_lck.OE_Return_Base_Hazard_Midlife);      end
if ~isfield(Params, 'OE_Return_Pecuniary_Cost'),           Params.OE_Return_Pecuniary_Cost           = double(lm_lck.OE_Return_Pecuniary_Cost);           end
if ~isfield(Params, 'OE_Return_Home_Attachment'),          Params.OE_Return_Home_Attachment          = double(lm_lck.OE_Return_Home_Attachment);          end
if ~isfield(Params, 'OE_Return_ECE_School_Elasticity'),    Params.OE_Return_ECE_School_Elasticity    = double(lm_lck.OE_Return_ECE_School_Elasticity);    end
if ~isfield(Params, 'OE_Return_Logit_Dispersion'),         Params.OE_Return_Logit_Dispersion         = double(lm_lck.OE_Return_Logit_Dispersion);         end
if ~isfield(Params, 'Mig_Housing_Tx_Cost_Rate'),     Params.Mig_Housing_Tx_Cost_Rate     = double(lm_obs.Housing_Tx_Cost_Rate);     end
if ~isfield(Params, 'Midlife_Seam_Age'),             Params.Midlife_Seam_Age             = double(lm_obs.Midlife_Seam_Age);         end
if ~isfield(Params, 'EmptyNest_Seam_Age'),           Params.EmptyNest_Seam_Age           = double(lm_obs.EmptyNest_Seam_Age);       end
if ~isfield(Params, 'Mig_Intra_Echelon_Move_Scale'), Params.Mig_Intra_Echelon_Move_Scale = double(lm_obs.Intra_Echelon_Move_Scale); end

mig_order  = lm.Seam_Order(:)';
n_mig_s    = numel(mig_order);
n_ech4     = size(lm.Seams.(mig_order{1}).Pecuniary_Move_Cost_4x4, 1);
Params.Mig_Seam_Order = mig_order;
mig_en_v   = false(1, n_mig_s);
mig_bind_c = cell(1, n_mig_s);
mig_age_v  = zeros(1, n_mig_s);
mig_t5_v   = zeros(1, n_mig_s);
mig_sig_v  = zeros(1, n_mig_s);
mig_k4_3d  = zeros(n_ech4, n_ech4, n_mig_s);
mig_d4_3d  = zeros(n_ech4, n_ech4, n_mig_s);
mig_kr_3d  = zeros(N_reg_ds, N_reg_ds, n_mig_s);
mig_dr_3d  = zeros(N_reg_ds, N_reg_ds, n_mig_s);
for s_i = 1:n_mig_s
    sid_i  = mig_order{s_i};
    S_i    = lm.Seams.(sid_i);
    en_fld = ['Enable_MigSeam_', sid_i];
    if ~isfield(Params, en_fld)
        Params.(en_fld) = logical(S_i.Enabled);
    end
    mig_en_v(s_i)        = logical(Params.(en_fld));
    mig_bind_c{s_i}      = S_i.Anchor_Binding;
    if isfield(S_i, 'Seam_Age_Yrs') && ~isempty(S_i.Seam_Age_Yrs)
        mig_age_v(s_i) = double(S_i.Seam_Age_Yrs);
    end
    mig_t5_v(s_i)        = double(S_i.Target_5Yr_Move_Rate);
    mig_sig_v(s_i)       = double(S_i.Logit_Dispersion);
    mig_k4_3d(:, :, s_i) = S_i.Pecuniary_Move_Cost_4x4;
    mig_d4_3d(:, :, s_i) = S_i.Disruption_Utility_4x4;
    mig_kr_3d(:, :, s_i) = S_i.Pecuniary_Move_Cost_Reg;
    mig_dr_3d(:, :, s_i) = S_i.Disruption_Utility_Reg;
end
Params.Mig_Seam_Enabled_Vec     = mig_en_v;
Params.Mig_Seam_Anchor_Bindings = mig_bind_c;
if ~isfield(Params, 'Mig_Seam_Age_Yrs_Vec') || numel(Params.Mig_Seam_Age_Yrs_Vec) ~= n_mig_s
    Params.Mig_Seam_Age_Yrs_Vec = mig_age_v;
end
if ~isfield(Params, 'Mig_Target_5Yr_Move_Rate_Vec') || numel(Params.Mig_Target_5Yr_Move_Rate_Vec) ~= n_mig_s
    Params.Mig_Target_5Yr_Move_Rate_Vec = mig_t5_v;
end
if ~isfield(Params, 'Mig_Logit_Dispersion_Vec') || numel(Params.Mig_Logit_Dispersion_Vec) ~= n_mig_s
    Params.Mig_Logit_Dispersion_Vec = mig_sig_v;
end
if ~isfield(Params, 'Mig_Pecuniary_Move_Cost_4x4xS') || ~isequal(size(Params.Mig_Pecuniary_Move_Cost_4x4xS), [n_ech4, n_ech4, n_mig_s])
    Params.Mig_Pecuniary_Move_Cost_4x4xS = mig_k4_3d;
end
if ~isfield(Params, 'Mig_Disruption_Utility_4x4xS') || ~isequal(size(Params.Mig_Disruption_Utility_4x4xS), [n_ech4, n_ech4, n_mig_s])
    Params.Mig_Disruption_Utility_4x4xS = mig_d4_3d;
end
if ~isfield(Params, 'Mig_Pecuniary_Move_Cost_Reg_3D') || ~isequal(size(Params.Mig_Pecuniary_Move_Cost_Reg_3D), [N_reg_ds, N_reg_ds, n_mig_s])
    Params.Mig_Pecuniary_Move_Cost_Reg_3D = mig_kr_3d;
end
if ~isfield(Params, 'Mig_Disruption_Utility_Reg_3D') || ~isequal(size(Params.Mig_Disruption_Utility_Reg_3D), [N_reg_ds, N_reg_ds, n_mig_s])
    Params.Mig_Disruption_Utility_Reg_3D = mig_dr_3d;
end

% Flat Gender_PType Overlay fields (zero non-PType structs on Params; respects caller overrides & dt scaling!)
gp          = DataSpec.Gender_PType;
sj_F_5yr    = double(gp.sj_F(:)');
sj_M_5yr    = double(gp.sj_M(:)');
eta_F_5yr   = double(gp.eta_age_F(:)');
eta_M_5yr   = double(gp.eta_age_M(:)');
Params.sj_F_5yr_ref      = sj_F_5yr;
Params.sj_M_5yr_ref      = sj_M_5yr;
Params.eta_age_F_5yr_ref = eta_F_5yr;
Params.eta_age_M_5yr_ref = eta_M_5yr;

if dt == 5 && numel(sj_F_5yr) == Params.J
    sj_F_dt  = sj_F_5yr;
    sj_M_dt  = sj_M_5yr;
    eta_F_dt = eta_F_5yr;
    eta_M_dt = eta_M_5yr;
else
    age_gp_5yr   = DataSpec.Demography_5yr.Age_Mid(:)';
    age_gp_dt    = linspace(Params.Adult_Launch_Age_Yrs + dt / 2, ...
                            Params.Adult_Launch_Age_Yrs + Params.J * dt - dt / 2, Params.J);
    age_surv_5yr = age_gp_5yr(1:end-1);
    age_surv_q   = max(age_surv_5yr(1), min(age_surv_5yr(end), age_gp_dt));
    haz_F_5yr    = -log(sj_F_5yr(1:end-1));
    haz_M_5yr    = -log(sj_M_5yr(1:end-1));
    sj_F_dt      = exp(-max(1e-12, interp1(age_surv_5yr, haz_F_5yr, age_surv_q, 'pchip')) .* scale_dt);
    sj_M_dt      = exp(-max(1e-12, interp1(age_surv_5yr, haz_M_5yr, age_surv_q, 'pchip')) .* scale_dt);
    sj_F_dt(end) = 0;
    sj_M_dt(end) = 0;
    age_eta_q    = max(age_gp_5yr(1), min(age_gp_5yr(end), age_gp_dt));
    eta_F_dt     = max(1e-6, interp1(age_gp_5yr, eta_F_5yr, age_eta_q, 'pchip'));
    eta_M_dt     = max(1e-6, interp1(age_gp_5yr, eta_M_5yr, age_eta_q, 'pchip'));
end

if ~isfield(Params, 'Gender_PType_Source_Anchor'),        Params.Gender_PType_Source_Anchor        = char(gp.Source_Anchor);                     end
if ~isfield(Params, 'Enable_Gender_PType'),               Params.Enable_Gender_PType               = logical(gp.Enable_Gender_PType);            end
if ~isfield(Params, 'Gender_Pop_Share_F'),                Params.Gender_Pop_Share_F                = double(gp.Gender_Pop_Share_F);              end
if ~isfield(Params, 'Gender_Pop_Share_M'),                Params.Gender_Pop_Share_M                = double(gp.Gender_Pop_Share_M);              end
if ~isfield(Params, 'GE_Predictor_Tol'),                  Params.GE_Predictor_Tol                  = double(gp.GE_Predictor_Tol);                end
if ~isfield(Params, 'sj_F') || numel(Params.sj_F) ~= Params.J
    Params.sj_F = sj_F_dt;
end
if ~isfield(Params, 'sj_M') || numel(Params.sj_M) ~= Params.J
    Params.sj_M = sj_M_dt;
end
if ~isfield(Params, 'eta_age_F') || numel(Params.eta_age_F) ~= Params.J
    Params.eta_age_F = eta_F_dt;
end
if ~isfield(Params, 'eta_age_M') || numel(Params.eta_age_M) ~= Params.J
    Params.eta_age_M = eta_M_dt;
end
if ~isfield(Params, 'omega_ic_mult_F'),                   Params.omega_ic_mult_F                   = double(gp.omega_ic_mult_F);                 end
if ~isfield(Params, 'omega_ic_mult_M'),                   Params.omega_ic_mult_M                   = double(gp.omega_ic_mult_M);                 end
if ~isfield(Params, 'Weekly_Hours_Endowment'),            Params.Weekly_Hours_Endowment            = double(gp.Weekly_Hours_Endowment);          end
if ~isfield(Params, 'Parenting_Care_Max_HrWk'),           Params.Parenting_Care_Max_HrWk           = double(gp.Parenting_Care_Max_HrWk);         end
if ~isfield(Params, 'DC_Contribution_Rate'),              Params.DC_Contribution_Rate              = double(gp.DC_Contribution_Rate);            end
if ~isfield(Params, 'Retirement_Asset_Gap_Target_Pct'),   Params.Retirement_Asset_Gap_Target_Pct   = double(gp.Retirement_Asset_Gap_Target_Pct); end
if ~isfield(Params, 'Retirement_Asset_Gap_Bounds_2x1'),   Params.Retirement_Asset_Gap_Bounds_2x1   = double(gp.Retirement_Asset_Gap_Bounds_2x1(:)'); end
if ~isfield(Params, 'Enable_Phase4_Couples_Widowhood'),   Params.Enable_Phase4_Couples_Widowhood   = logical(gp.Enable_Phase4_Couples_Widowhood);end
if ~isfield(Params, 'Super_Single_To_Couple_Ratio'),      Params.Super_Single_To_Couple_Ratio      = double(gp.Super_Single_To_Couple_Ratio);    end
if ~isfield(Params, 'Share_Coupled_At_Jr_F'),             Params.Share_Coupled_At_Jr_F             = double(gp.Share_Coupled_At_Jr_F);           end
if ~isfield(Params, 'Share_Coupled_At_Jr_M'),             Params.Share_Coupled_At_Jr_M             = double(gp.Share_Coupled_At_Jr_M);           end

% Flat Local_Government_Overlay parameters (zero non-PType structs on Params; respects caller overrides!)
lg = DataSpec.Local_Government_Overlay;
if ~isfield(Params, 'Local_Tax_Label'),                  Params.Local_Tax_Label                  = char(lg.Local_Tax_Label);                  end
if ~isfield(Params, 'Local_Mandate_Label'),              Params.Local_Mandate_Label              = char(lg.Local_Mandate_Label);              end
if ~isfield(Params, 'Local_Rev_PctGDP_SS0'),             Params.Local_Rev_PctGDP_SS0             = lg.Local_Rev_PctGDP_SS0;                   end
if ~isfield(Params, 'Local_PropTax_Share_Of_tau_a_SS0'), Params.Local_PropTax_Share_Of_tau_a_SS0 = lg.Local_PropTax_Share_Of_tau_a_SS0;       end
if ~isfield(Params, 'UAGC_Fixed_Share_SS0'),             Params.UAGC_Fixed_Share_SS0             = lg.UAGC_Fixed_Share_SS0;                   end
if ~isfield(Params, 'Local_HumanCap_Mandate_Share'),     Params.Local_HumanCap_Mandate_Share     = lg.Local_HumanCap_Mandate_Share;           end
if ~isfield(Params, 'Reactive_BreakFix_Cost_Mult'),      Params.Reactive_BreakFix_Cost_Mult      = lg.Reactive_BreakFix_Cost_Mult;            end
if ~isfield(Params, 'Backlog_SteadyState_Target_Pct'),   Params.Backlog_SteadyState_Target_Pct   = lg.Backlog_SteadyState_Target_Pct;         end
if ~isfield(Params, 'Crown_Local_RevShare_Sched'),       Params.Crown_Local_RevShare_Sched       = lg.Crown_Local_RevShare_Sched(:)';         end
if ~isfield(Params, 'Regional_Rates_Intensity_5x1'),     Params.Regional_Rates_Intensity_5x1     = lg.Regional_Rates_Intensity_5x1(:)';       end

if ~isfield(Params, 'Pop_Weights_4') || numel(Params.Pop_Weights_4) ~= N_reg_ds
    Params.Pop_Weights_4 = DataSpec.Pop_Shares;
end
if ~isfield(Params, 'Firm_Weights_4') || numel(Params.Firm_Weights_4) ~= N_reg_ds
    Params.Firm_Weights_4 = DataSpec.Firm_Shares;
end
Params.Pop_Weights_4Reg_Canon  = DataSpec.Spatial_4Reg.Pop_Shares;
Params.Firm_Weights_4Reg_Canon = DataSpec.Spatial_4Reg.Firm_Shares;
Params.Pop_Weights_5 = [Params.Pop_Weights_4, 1.000];
ech_idx_col          = DataSpec.Echelon_Idx(:);
Params.Pop_Weights_3 = accumarray(ech_idx_col, DataSpec.Pop_Shares(:), [DataSpec.N_Echelons, 1])';

Params.Currency_ISO           = DataSpec.Monetary.Currency_ISO;
Params.Currency_Symbol        = DataSpec.Monetary.Currency_Symbol;
Params.Currency_Unit_Billions = DataSpec.Monetary.Currency_Unit_Billions;
Params.Currency_Base_Year     = DataSpec.Monetary.Base_Year;
Params.Currency_Base_Scale    = DataSpec.Monetary.Currency_Base_Scale;
Params.CE_Monetary_Scale_Nat  = DataSpec.Monetary.CE_Monetary_Scale_Nat;
Params.GDP_Base_Billions      = DataSpec.Monetary.GDP_Base_Billions;
Params.Curr_Per_CE_Nat        = Params.CE_Monetary_Scale_Nat;
Params.GDP_2026_BCurr         = Params.GDP_Base_Billions;
Params.NZD_Per_CE_Nat         = Params.CE_Monetary_Scale_Nat;
Params.GDP_2026_BNZD          = Params.GDP_Base_Billions;
Params.tau_l_base_ss0         = DataSpec.Institutions.tau_l;

Params.Debt0_PctGDP              = DataSpec.Fiscal_Baseline.Debt0_PctGDP;
Params.Debt60_Delta_PctGDP       = DataSpec.Fiscal_Baseline.Debt60_Delta_PctGDP;
Params.Debt_Curvature            = DataSpec.Fiscal_Baseline.Debt_Curvature;
Params.Fiscal_Baseline_Label     = DataSpec.Fiscal_Baseline.Fiscal_Baseline_Label;
Params.Actuarial_Framework_Label = DataSpec.Fiscal_Baseline.Actuarial_Framework_Label;
Params.Joiner_Passport_Label     = DataSpec.Fiscal_Baseline.Joiner_Passport_Label;
if isfield(DataSpec, 'Infrastructure_Baseline') && isstruct(DataSpec.Infrastructure_Baseline)
    ib = DataSpec.Infrastructure_Baseline;
    if isfield(ib, 'Renewal_Backlog_Pct'),             Params.Infra_Renewal_Backlog_Pct     = ib.Renewal_Backlog_Pct;             end
    if isfield(ib, 'Asset_Book_PctGDP'),               Params.Infra_Asset_Book_PctGDP       = ib.Asset_Book_PctGDP;               end
    if isfield(ib, 'Grid_Governance_Model'),           Params.Infra_Governance_Model        = ib.Grid_Governance_Model;           end
    if isfield(ib, 'Backlog_Source_Label'),            Params.Infra_Backlog_Source          = ib.Backlog_Source_Label;            end
    if isfield(ib, 'Public_Capital_Stock_PctGDP'),     Params.Public_Capital_Stock_PctGDP   = ib.Public_Capital_Stock_PctGDP;     end
    if isfield(ib, 'Deferred_Maint_Share'),            Params.Deferred_Maint_Share          = ib.Deferred_Maint_Share;            end
    if isfield(ib, 'Hist_Infra_Spend_PctGDP'),         Params.Hist_Infra_Spend_PctGDP       = ib.Hist_Infra_Spend_PctGDP;         end
    if isfield(ib, 'Sustainable_Envelope_Max_PctGDP'), Params.Sustainable_Envelope_PctGDP   = ib.Sustainable_Envelope_Max_PctGDP; end
    if isfield(ib, 'Unconstrained_WishList_PctGDP'),   Params.Unconstrained_WishList_PctGDP = ib.Unconstrained_WishList_PctGDP;   end
    if isfield(ib, 'Delivery_Efficiency_Base'),        Params.Delivery_Efficiency_Base      = ib.Delivery_Efficiency_Base;        end
    if isfield(ib, 'Delivery_Efficiency_Reform'),      Params.Delivery_Efficiency_Reform    = ib.Delivery_Efficiency_Reform;      end
    if isfield(ib, 'eta_G_pub_capital'),               Params.eta_G_pub_capital             = ib.eta_G_pub_capital;               end
end

% Flat empirical vectors for firm grids, SMM targets, & transition paths (avoids nested non-PType structs!)
Params.z_firm_low_vec          = RT_ds.z_firm_low(:)';
Params.z_firm_high_vec         = RT_ds.z_firm_high(:)';
Params.kahui_lag_yrs           = RT_ds.kahui_lag_yrs(:)';
Params.K_whanau_base_vec       = RT_ds.K_whanau_base(:)';
Params.Edu_Q_Base_SS0_Vec      = RT_ds.Q_base(:)';
Params.Edu_w_Base_SS0_Vec      = RT_ds.w_base(:)';
Params.base_struggle_vec       = RT_ds.struggle_pct(:)';
Params.reg_skill_drift         = RT_ds.skill_drift(:)';
Params.daruich_ig_mult         = RT_ds.daruich_mult(:)';
Params.u_target_4x5            = DataSpec.u_target_mig;
Params.TargetMoments_Val       = DataSpec.TargetMoments.Target_Val(:);
Params.TargetMoments_Weight    = DataSpec.TargetMoments.Weight(:);
Params.Trans_Pi_dom_SS1        = DataSpec.Transition.Pi_dom_SS1;
Params.Trans_Pi_dom_SS2        = DataSpec.Transition.Pi_dom_SS2;
Params.Trans_Intl_Inflow_Share = DataSpec.Transition.Intl_Inflow_Share(:)';
Params.Trans_Q_init            = DataSpec.Transition.Q_init_trans(:)';
Params.Trans_Emig_0            = DataSpec.Transition.Emig_0(:)';
Params.Trans_Emig_SS1          = DataSpec.Transition.Emig_SS1(:)';
Params.Trans_Emig_SS2          = DataSpec.Transition.Emig_SS2(:)';

% PType-keyed regional baseline structs ('HH_*' and 'Firm_*' ONLY)
for r_i = 1:N_reg_ds
    hh_k   = ['HH_',   Reg_Names_ds{r_i}];
    firm_k = ['Firm_', Reg_Names_ds{r_i}];
    if ~isfield(Params, 'K_whanau_base') || ~isfield(Params.K_whanau_base, hh_k)
        Params.K_whanau_base.(hh_k) = RT_ds.K_whanau_base(r_i);
    end
    if ~isfield(Params, 'Q_reg_base') || ~isfield(Params.Q_reg_base, hh_k)
        Params.Q_reg_base.(hh_k) = RT_ds.Q_base(r_i);
    end
    if ~isfield(Params, 'w_reg_base') || ~isfield(Params.w_reg_base, hh_k)
        Params.w_reg_base.(hh_k)   = RT_ds.w_base(r_i);
        Params.w_reg_base.(firm_k) = RT_ds.w_base(r_i);
    end
    if ~isfield(Params, 'Q_reg') || ~isfield(Params.Q_reg, hh_k)
        Params.Q_reg.(hh_k) = RT_ds.Q_base(r_i);
    end
    if ~isfield(Params, 'w_reg') || ~isfield(Params.w_reg, hh_k)
        Params.w_reg.(hh_k)   = RT_ds.w_base(r_i);
        Params.w_reg.(firm_k) = RT_ds.w_base(r_i);
    end
    if ~isfield(Params, 'delta_H') || ~isfield(Params.delta_H, hh_k)
        Params.delta_H.(hh_k) = RT_ds.delta_H(r_i);
    end
    if ~isfield(Params, 'G_reg') || ~isfield(Params.G_reg, hh_k)
        Params.G_reg.(hh_k) = RT_ds.G_trend(r_i);
    end
    if ~isfield(Params, 'ebar_energy') || ~isfield(Params.ebar_energy, hh_k)
        Params.ebar_energy.(hh_k) = RT_ds.ebar_energy(r_i);
    end
    if ~isfield(Params, 'Transfer_Geo') || ~isfield(Params.Transfer_Geo, hh_k)
        Params.Transfer_Geo.(hh_k) = RT_ds.Transfer_Geo(r_i);
    end
end
if ~isfield(Params, 'K_whanau')
    Params.K_whanau = Params.K_whanau_base;
end

% Iso-Bellman SS0 Crown vs. Local Council Property-Rates & UAGC Decomposition (1e-12 Bellman Invariance):
%   - Preserves Params.tau_a and Params.ebar_energy.(HH_r) bit-identically in SS0.
%   - Normalized 5-region intensity iota_5_norm satisfies sum(Pop_Weights_5Reg .* iota_5_norm) == 1.0,
%     and projects cleanly to 4-region mode via Aggregate_Rural_Regions(..., 'mean4') so 5reg -> 4reg
%     population-weighted rollups commute to machine precision (< 1e-12).
w5_pop_row  = DataSpec.Spatial_5Reg.Pop_Shares(:)';
iota_5_raw  = Params.Regional_Rates_Intensity_5x1(:)';
iota_5_norm = iota_5_raw / max(1e-15, sum(w5_pop_row .* iota_5_raw));
if N_reg_ds == 5
    iota_act_norm = iota_5_norm;
else
    iota_act_norm = Aggregate_Rural_Regions(iota_5_norm, DataSpec.Spatial_5Reg, 'mean4');
end
Params.Regional_Rates_Intensity_Norm_5x1 = iota_5_norm;
Params.Regional_Rates_Intensity_Vec      = iota_act_norm;

phi_loc_ss0  = min(1.0, max(0.0, Params.Local_PropTax_Share_Of_tau_a_SS0));
psi_uagc_ss0 = min(0.95, max(0.0, Params.UAGC_Fixed_Share_SS0));
if isstruct(Params.tau_a)
    tau_a_hh_vec = cellfun(@(r) double(Params.tau_a.(['HH_', r])), Reg_Names_ds);
else
    tau_a_hh_vec = repmat(double(Params.tau_a), 1, N_reg_ds);
end
ebar_hh_vec = cellfun(@(r) double(Params.ebar_energy.(['HH_', r])), Reg_Names_ds);

% Clamp regional local property-rate share strictly inside [0, tau_a_hh_vec(r)] so Crown + Local == tau_a_hh_vec(r) >= 0;
% note that for max(iota_5_norm) * phi_loc_ss0 <= 1.0 (true across all NZ & FI profiles), linear projection is exact!
loc_prop_sh_vec   = min(1.0, max(0.0, phi_loc_ss0 * iota_act_norm));
tau_rates_prop_v  = tau_a_hh_vec .* loc_prop_sh_vec;
tau_a_crown_v     = tau_a_hh_vec - tau_rates_prop_v;

uagc_sh_vec       = min(0.95, max(0.0, psi_uagc_ss0 * iota_act_norm));
ebar_uagc_v       = ebar_hh_vec .* uagc_sh_vec;
ebar_non_rates_v  = ebar_hh_vec - ebar_uagc_v;

Params.tau_rates_prop_SS0_vec = tau_rates_prop_v;
Params.tau_a_crown_SS0_vec    = tau_a_crown_v;
Params.ebar_UAGC_SS0_vec      = ebar_uagc_v;
Params.ebar_non_rates_SS0_vec = ebar_non_rates_v;
Params.tau_rates_prop_nat_SS0 = sum(Params.Pop_Shares(:)' .* tau_rates_prop_v);
Params.tau_a_crown_nat_SS0    = sum(Params.Pop_Shares(:)' .* tau_a_crown_v);
Params.ebar_UAGC_nat_SS0      = sum(Params.Pop_Shares(:)' .* ebar_uagc_v);
Params.ebar_non_rates_nat_SS0 = sum(Params.Pop_Shares(:)' .* ebar_non_rates_v);

for r_i = 1:N_reg_ds
    hh_k = ['HH_', Reg_Names_ds{r_i}];
    if ~isfield(Params, 'tau_rates_prop_reg') || ~isfield(Params.tau_rates_prop_reg, hh_k)
        Params.tau_rates_prop_reg.(hh_k) = tau_rates_prop_v(r_i);
    end
    if ~isfield(Params, 'tau_a_crown_reg') || ~isfield(Params.tau_a_crown_reg, hh_k)
        Params.tau_a_crown_reg.(hh_k) = tau_a_crown_v(r_i);
    end
    if ~isfield(Params, 'ebar_UAGC_reg') || ~isfield(Params.ebar_UAGC_reg, hh_k)
        Params.ebar_UAGC_reg.(hh_k) = ebar_uagc_v(r_i);
    end
    if ~isfield(Params, 'ebar_non_rates_reg') || ~isfield(Params.ebar_non_rates_reg, hh_k)
        Params.ebar_non_rates_reg.(hh_k) = ebar_non_rates_v(r_i);
    end
end

%% 4. REGIME SCHEDULE ANCHORS, DUOPOLY/LOCAL KAI VECTORS, & ROLLOUT/CONTINGENCY METADATA
Params.G_ece1_sched     = DataSpec.Regime_Schedules.G_ece1_sched(:)';
Params.G_ece2_sched     = DataSpec.Regime_Schedules.G_ece2_sched(:)';
Params.YouthGrant_sched = DataSpec.Regime_Schedules.YouthGrant_sched(:)';
if ~isfield(Params, 'YouthGrant'), Params.YouthGrant = Params.YouthGrant_sched(1); end
if isfield(DataSpec.Regime_Schedules, 'tau_b_sched')
    Params.tau_b_sched = DataSpec.Regime_Schedules.tau_b_sched(:)';
else
    Params.tau_b_sched = [Params.tau_b, 0.180, 0.180];
end
if isfield(DataSpec.Regime_Schedules, 'tau_a_firm_sched')
    Params.tau_a_firm_sched = DataSpec.Regime_Schedules.tau_a_firm_sched(:)';
else
    Params.tau_a_firm_sched = [Params.tau_a, 0.015, 0.015];
end
if isfield(DataSpec.Regime_Schedules, 'tau_k_firm_sched')
    Params.tau_k_firm_sched = DataSpec.Regime_Schedules.tau_k_firm_sched(:)';
else
    Params.tau_k_firm_sched = [Params.tau_k, 0.120, 0.120];
end
if isfield(DataSpec.Regime_Schedules, 'lambda_col_sched')
    Params.lambda_col_sched = DataSpec.Regime_Schedules.lambda_col_sched(:)';
else
    Params.lambda_col_sched = [1.850, 2.150, 2.500];
end
if isfield(DataSpec.Regime_Schedules, 'Frac_struggling_sched')
    Params.Frac_struggling_sched = DataSpec.Regime_Schedules.Frac_struggling_sched(:)';
else
    Params.Frac_struggling_sched = [0.095, 0.045, 0.015];
end
if isfield(DataSpec.Regime_Schedules, 'G_bn_frontload_tilt')
    Params.G_bn_frontload_tilt = DataSpec.Regime_Schedules.G_bn_frontload_tilt;
else
    Params.G_bn_frontload_tilt = (0.025 / 0.065) * (Params.G_ece1_sched(2) - Params.G_ece1_sched(1));
end

Params.w_mult_SS0        = ones(1, N_reg_ds);
Params.w_mult_SS1        = RT_ds.w_mult_SS1(:)';
Params.w_mult_SS2        = RT_ds.w_mult_SS2(:)';
Params.Q_mult_SS0        = ones(1, N_reg_ds);
Params.Q_mult_SS1        = RT_ds.Q_mult_SS1(:)';
Params.Q_mult_SS2        = RT_ds.Q_mult_SS2(:)';

Params.M_olig_SS0        = RT_ds.M_olig_SS0(:)';
Params.M_olig_SS1        = RT_ds.M_olig_SS1(:)';
Params.M_olig_SS2        = RT_ds.M_olig_SS2(:)';
Params.alpha_food_nd_vec = RT_ds.alpha_food_nd(:)';
Params.mu_monop_SS0      = RT_ds.mu_monop_SS0(:)';
Params.mu_monop_SS1      = RT_ds.mu_monop_SS1(:)';
Params.mu_monop_SS2      = RT_ds.mu_monop_SS2(:)';
Params.phi_local_SS0     = RT_ds.phi_local_SS0(:)';
Params.phi_local_SS1     = RT_ds.phi_local_SS1(:)';
Params.phi_local_SS2     = RT_ds.phi_local_SS2(:)';
Params.mu_z_SS0          = RT_ds.mu_z_SS0(:)';
Params.mu_z_SS2          = RT_ds.mu_z_SS2(:)';
Params.sigma_z_vec       = RT_ds.sigma_z(:)';

% Layer 3 Contingency & Layer 2 Rollout flat fields
if ~isfield(Params, 'Contingency_Policy') || isempty(Params.Contingency_Policy)
    Params.Contingency_Policy = 'fixed_calendar_2050';
end
ContingencySpec = Load_Contingency_Policy(DataSpec, Params.Contingency_Policy);
Params.Contingency_Policy_ID         = ContingencySpec.Policy_ID;
Params.Contingency_Announcement_Mode = ContingencySpec.Announcement_Mode;
Params.Contingency_Digest            = ContingencySpec.Digest;

if ~isfield(Params, 'Rollout_Mode') || isempty(Params.Rollout_Mode)
    Params.Rollout_Mode = ContingencySpec.Default_Rollout_Mode;
end
RolloutSpec = Load_Rollout_Schedule(DataSpec, Params.Rollout_Mode);
Params.Rollout_Digest = RolloutSpec.Digest;

if ~isfield(Params, 'tau_friction_0'),         Params.tau_friction_0         = RolloutSpec.tau_friction_0;     end
if ~isfield(Params, 'tau_friction_floor'),     Params.tau_friction_floor     = RolloutSpec.tau_friction_floor; end
if ~isfield(Params, 'gamma_learning'),         Params.gamma_learning         = RolloutSpec.tau_friction_0 * 0 + RolloutSpec.gamma_learning; end
if ~isfield(Params, 'phi_adj_bottleneck'),     Params.phi_adj_bottleneck     = RolloutSpec.phi_adj_bottleneck; end
if ~isfield(Params, 'delta_adopt_ece'),        Params.delta_adopt_ece        = RolloutSpec.delta_adopt_ece;    end
if ~isfield(Params, 'lambda_adopt_ece'),       Params.lambda_adopt_ece       = RolloutSpec.lambda_adopt_ece;   end
if ~isfield(Params, 'ebar_elec_relief_share'), Params.ebar_elec_relief_share = RT_ds.ebar_elec_relief(:)';     end
if ~isfield(Params, 'T_ramp_LVT_yrs'),         Params.T_ramp_LVT_yrs         = RolloutSpec.T_ramp_LVT_yrs;     end
if ~isfield(Params, 'T_ramp_CGT_Est_yrs'),     Params.T_ramp_CGT_Est_yrs     = RolloutSpec.T_ramp_CGT_Est_yrs; end
if ~isfield(Params, 'T_ramp_CorpCut_yrs'),     Params.T_ramp_CorpCut_yrs     = RolloutSpec.T_ramp_CorpCut_yrs; end

if ~isfield(Params, 'sh_ygr_base0_vec'), Params.sh_ygr_base0_vec = RT_ds.sh_ygr_base0(:)'; end
w4_col = Params.Pop_Weights_4(:);
b4_row = Params.sh_ygr_base0_vec(:)';

Params.sh_ygr_base0_nat      = b4_row * w4_col;
Params.sh_ygr_base0_5        = [b4_row, Params.sh_ygr_base0_nat];
Params.sh_ygr_base0_3echelon = RolloutSpec.sh_ygr_base0_echelon;

Params.Waves_13           = RolloutSpec.Rel_Years(:);
Params.Kahui_ECE_13x3     = RolloutSpec.ECE_Echelon;
Params.Kahui_Mnt_13x3     = RolloutSpec.Mnt_Echelon;
Params.Kahui_YGr_New_13x3 = RolloutSpec.YGr_New_Echelon;
Params.Kahui_YGr_Tot_13x3 = RolloutSpec.YGr_Tot_Echelon;
Params.Kahui_Elc_13x3     = RolloutSpec.Elc_Echelon;

YGr_New_Reg_mat           = RolloutSpec.YGr_New_RegNat(:, 1:N_reg_ds);
YGr_Tot_Reg_mat           = b4_row + (1.0 - b4_row) .* YGr_New_Reg_mat;
Params.Kahui_ECE_13x5     = RolloutSpec.ECE_RegNat;
Params.Kahui_Mnt_13x5     = RolloutSpec.Mnt_RegNat;
Params.Kahui_YGr_New_13x5 = RolloutSpec.YGr_New_RegNat;
Params.Kahui_YGr_Tot_13x5 = [YGr_Tot_Reg_mat, YGr_Tot_Reg_mat * w4_col];
Params.Kahui_Elc_13x5     = RolloutSpec.Elc_RegNat;

Params.eta_delivery_SS1   = RolloutSpec.eta_delivery_SS1;
Params.eta_delivery_SS2   = RolloutSpec.eta_delivery_SS2;

end
