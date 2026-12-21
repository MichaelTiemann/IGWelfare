function Spec = Load_Resilience_And_Shock_Spec(DataSpecOrID)
%% PURE LOADER FOR 5-SLACK RESILIENCE CHANNEL, 7-SHOCK BASIS (H1-H7) & SDG/NDC SPEC
% File: src/data/Load_Resilience_And_Shock_Spec.m
% Loads profiles/<Profile_ID>/sectors/resilience_and_shocks.yaml with automatic
% Inherits_From / jurisdiction-twin inheritance (NZ_GUiNZ2009 -> NZ_Dunedin1972;
% FI_Peruskoulu1967 -> FI_FBC1987), strict schema & spectral-radius validation,
% lossless 4-to-5 regional rural disaggregation, and deterministic MD5 digesting.
% Leaves Load_Empirical_Profile and baseline Bellman state dimensions 0-ULP untouched.

if nargin < 1 || isempty(DataSpecOrID)
    DataSpec = Load_Empirical_Profile('NZ_Dunedin1972');
elseif isstruct(DataSpecOrID)
    DataSpec = DataSpecOrID;
else
    DataSpec = Load_Empirical_Profile(char(DataSpecOrID));
end

igw_root = getappdata(0, 'IGW_ROOT_DIR');
if isempty(igw_root)
    igw_root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
end

cand_ids = {DataSpec.Profile_ID};
if isfield(DataSpec, 'Inherits_From') && ~isempty(DataSpec.Inherits_From)
    cand_ids{end+1} = char(DataSpec.Inherits_From);
end
if isfield(DataSpec, 'Parent_Profile_ID') && ~isempty(DataSpec.Parent_Profile_ID)
    cand_ids{end+1} = char(DataSpec.Parent_Profile_ID);
end
if isfield(DataSpec, 'Metadata') && isstruct(DataSpec.Metadata)
    if isfield(DataSpec.Metadata, 'Inherits_From') && ~isempty(DataSpec.Metadata.Inherits_From)
        cand_ids{end+1} = char(DataSpec.Metadata.Inherits_From);
    end
    if isfield(DataSpec.Metadata, 'Parent_Profile_ID') && ~isempty(DataSpec.Metadata.Parent_Profile_ID)
        cand_ids{end+1} = char(DataSpec.Metadata.Parent_Profile_ID);
    end
end
if strncmp(DataSpec.Profile_ID, 'NZ_', 3)
    cand_ids{end+1} = 'NZ_Dunedin1972';
elseif strncmp(DataSpec.Profile_ID, 'FI_', 3)
    cand_ids{end+1} = 'FI_FBC1987';
end

sec_dir = '';
yaml_path = '';
for k = 1:numel(cand_ids)
    cand_dir  = fullfile(igw_root, 'profiles', cand_ids{k}, 'sectors');
    cand_file = fullfile(cand_dir, 'resilience_and_shocks.yaml');
    if exist(cand_file, 'file') == 2
        sec_dir = cand_dir;
        yaml_path = cand_file;
        break;
    end
end
if isempty(yaml_path)
    error('IGWelfare:MissingResilienceSpec', ...
        'Could not locate resilience_and_shocks.yaml for profile %s.', DataSpec.Profile_ID);
end

YamlCfg = Read_IGW_YAML(yaml_path);
validate_resilience_shock_schema(YamlCfg, DataSpec.Profile_ID);

% Capture canonical 4-region raw YAML struct prior to 5-region disaggregation so
% Spec.Digest stays deterministic across 4-region and 5-region views:
YamlCfg_Raw = YamlCfg;

Slack_Names = {
    'S1_Hard_Trunk';
    'S2_Natural_Basin';
    'S3_Care_And_Civic';
    'S4_Exergy_Trade_Autonomy';
    'S5_Balance_Sheet_Headroom'
};

Shock_IDs = {'H1'; 'H2'; 'H3'; 'H4'; 'H5'; 'H6'; 'H7'};
Shock_Names = {
    'H1_Kinetic_Physical';
    'H2_Hydrometeorological_Drought';
    'H3_Biological_OneHealth';
    'H4_SoftInfra_Service_Collapse';
    'H5_Oceanic_Isolation';
    'H6_Financial_BalanceSheet';
    'H7_Transition_Treaty_Tech'
};

% Assemble 7x7 off-diagonal Tier-3 cascade matrix Gamma0_7x7:
CMat = YamlCfg.Cascade_Coupling_Matrix;
Gamma0_7x7 = [
    CMat.Gamma_From_H1_7(:)';
    CMat.Gamma_From_H2_7(:)';
    CMat.Gamma_From_H3_7(:)';
    CMat.Gamma_From_H4_7(:)';
    CMat.Gamma_From_H5_7(:)';
    CMat.Gamma_From_H6_7(:)';
    CMat.Gamma_From_H7_7(:)'
];

if any(abs(diag(Gamma0_7x7)) > 1e-12)
    error('IGWelfare:InvalidResiliencePhysics', ...
        'Cascade_Coupling_Matrix diagonal entries must be zero for profile %s.', DataSpec.Profile_ID);
end
spec_rad = max(abs(eig(Gamma0_7x7)));
if ~(spec_rad < 1.0)
    error('IGWelfare:InvalidResiliencePhysics', ...
        'Cascade matrix spectral radius (%.4f) must be strictly less than 1.0 for %s.', ...
        spec_rad, DataSpec.Profile_ID);
end

% Assemble canonical 7x4 intensive regional incidence matrix and disaggregate to 7x5
% when DataSpec.N_reg == 5 via strictly positive South/North ratio rho_s = v_RS / v_RN,
% preserving exact population-weighted Rural rollup (r_n * v_RN + r_s * v_RS == v_Rural):
Sp = YamlCfg.Spatial_Shock_Incidence;
Reg_Inc_7x4 = [
    Sp.Reg_Incidence_H1_4(:)';
    Sp.Reg_Incidence_H2_4(:)';
    Sp.Reg_Incidence_H3_4(:)';
    Sp.Reg_Incidence_H4_4(:)';
    Sp.Reg_Incidence_H5_4(:)';
    Sp.Reg_Incidence_H6_4(:)';
    Sp.Reg_Incidence_H7_4(:)'
];

if DataSpec.N_reg == 5
    r_n = DataSpec.Energy_Grid_Overlay.Rural_North_Pop_Split;
    r_s = 1.0 - r_n;
    rho_s = Sp.Rural_South_Rel_Weight_7(:);
    if any(rho_s <= 0)
        error('IGWelfare:InvalidResiliencePhysics', ...
            'Rural_South_Rel_Weight_7 must be strictly positive for %s.', DataSpec.Profile_ID);
    end
    v_rural = Reg_Inc_7x4(:, 1);
    denom   = r_n + r_s .* rho_s;
    v_rn    = v_rural ./ denom;
    v_rs    = (rho_s .* v_rural) ./ denom;
    Reg_Inc_7xR = [v_rn, v_rs, Reg_Inc_7x4(:, 2:4)];
elseif DataSpec.N_reg == 4
    Reg_Inc_7xR = Reg_Inc_7x4;
else
    error('IGWelfare:RegionDimMismatch', ...
        'Unsupported DataSpec.N_reg = %d in Load_Resilience_And_Shock_Spec.', DataSpec.N_reg);
end

% Normalized multiplicative gate operator M_k(S_k) = ((eps_k + S_k) / (eps_k + S_ref))^(-gamma_k)
% Supports both 5-element vector inputs and [R x 5] regional slack matrices, plus exact inverse S_eff(M):
SG = YamlCfg.Slack_Gates_And_Basins;
eps_row   = double(SG.Eps_Pole_5(:)');
s_ref_row = double(SG.S_Ref_Norm_5(:)');
gam_row   = double(SG.Gamma_Gate_5(:)');
phi_row   = double(SG.Spatial_Fungibility_Phi_5(:)');
eval_gate_fn     = @(S_in) ((max(0.0, reshape(double(S_in), [], 5)) + eps_row) ./ (s_ref_row + eps_row)) .^ (-gam_row);
eval_inv_gate_fn = @(M_in) max(0.0, (s_ref_row + eps_row) .* (max(1e-12, reshape(double(M_in), [], 5)) .^ (-1.0 ./ gam_row)) - eps_row);

M_Gate_SS0 = eval_gate_fn(SG.S_SS0_Init_5);
M_Gate_SS1 = eval_gate_fn(SG.S_SS1_Target_5);
M_Gate_SS2 = eval_gate_fn(SG.S_SS2_Target_5);

if max(abs(M_Gate_SS0 - 1.0)) > 1e-12
    error('IGWelfare:InvalidResiliencePhysics', ...
        'Normalized gate M_k(S_SS0) must equal 1.0 at baseline reference for %s.', DataSpec.Profile_ID);
end

P7 = YamlCfg.Shock_Primitives_7;
ShockTable = table(Shock_IDs, Shock_Names, ...
    P7.Annual_Arrival_Prob_7(:), P7.Direct_GDP_Hit_Pct_7(:), ...
    P7.Fiscal_Emergency_PctGDP_7(:), P7.Base_HalfLife_Years_7(:), ...
    P7.Primary_Slack_Anchor_Idx_7(:), P7.Secondary_Slack_Anchor_Idx_7(:), ...
    'VariableNames', {'Shock_ID', 'Shock_Name', 'Annual_Prob', 'Direct_GDP_Hit_Pct', ...
    'Fiscal_Emerg_PctGDP', 'Base_HalfLife_Yrs', 'Primary_Slack_Idx', 'Secondary_Slack_Idx'});

Spec = struct();
Spec.Profile_ID             = DataSpec.Profile_ID;
Spec.Source_Dir             = sec_dir;
Spec.Yaml_Path              = yaml_path;
Spec.N_reg                  = DataSpec.N_reg;
Spec.Currency_ISO           = DataSpec.Monetary.Currency_ISO;
Spec.Currency_Symbol        = DataSpec.Monetary.Currency_Symbol;
Spec.Metadata               = YamlCfg.Metadata;
Spec.Slack_Names            = Slack_Names;
Spec.Shock_IDs              = Shock_IDs;
Spec.Shock_Names            = Shock_Names;
Spec.Slack                  = SG;
Spec.Shocks                 = P7;
Spec.Spatial                = Sp;
Spec.Reg_Incidence_7x4      = Reg_Inc_7x4;
Spec.Reg_Incidence_7xR      = Reg_Inc_7xR;
Spec.Cascades               = CMat;
Spec.Gamma0_7x7             = Gamma0_7x7;
Spec.Cascade_SpectralRadius = spec_rad;
Spec.Resolvent_SS0_7x7      = (eye(7) - Gamma0_7x7) \ eye(7);
Spec.Treaty_SDG                = YamlCfg.SDG_NDC_And_Treaty_Anchors;
Spec.Spatial_Fungibility_Phi_5 = phi_row;
Spec.Eval_Gate_Fn              = eval_gate_fn;
Spec.Eval_Inverse_Gate_Fn      = eval_inv_gate_fn;
Spec.M_Gate_SS0_5              = M_Gate_SS0;
Spec.M_Gate_SS1_5           = M_Gate_SS1;
Spec.M_Gate_SS2_5           = M_Gate_SS2;
Spec.Shock_Table            = ShockTable;
Spec.Digest                 = IGW_MD5_Hex(YamlCfg_Raw);

end

function validate_resilience_shock_schema(Y, prof_id)
%% STRICT SCHEMA & BOUNDS VALIDATOR FOR RESILIENCE_AND_SHOCKS.YAML

req_sections = {
    'Metadata', 'Slack_Gates_And_Basins', 'Shock_Primitives_7', ...
    'Spatial_Shock_Incidence', 'Cascade_Coupling_Matrix', 'SDG_NDC_And_Treaty_Anchors'
};
for ks = 1:numel(req_sections)
    sec = req_sections{ks};
    if ~isfield(Y, sec) || ~isstruct(Y.(sec))
        error('IGWelfare:IncompleteResilienceSchema', ...
            'Missing required section "%s" in resilience_and_shocks.yaml (%s).', sec, prof_id);
    end
end

req_meta = {'Schema_Version', 'Description', 'Enable_Resilience_Default', ...
    'Enable_Tier3_Cascades_Default', 'Historical_Decadal_Shock_PctGDP', ...
    'Ratchet_Horizon_Steps_T', 'Decadal_Shock_Steps'};
assert_required_keys(Y.Metadata, req_meta, 'Metadata', prof_id);

req_slack_5 = {'S_SS0_Init_5', 'S_SS1_Target_5', 'S_SS2_Target_5', ...
    'S_Ref_Norm_5', 'Eps_Pole_5', 'Gamma_Gate_5', 'Spatial_Fungibility_Phi_5'};
req_slack_1 = {'Pine_Monoculture_S2_Drag', 'BottomTrawl_Benthic_S2_Drag', ...
    'Taiao_And_Regen_S2_Lift', 'Offshore_NDC_S4_S5_Drag', ...
    'Phi5_S5_Local_StandAlone', 'Phi5_S5_Hybrid_CoFunding_SS0', ...
    'Phi5_S5_National_Grant_SS1', 'Bellman_Envelope_Warn_RelDrift', ...
    'Bellman_Envelope_Recalib_RelDrift', 'Bellman_Tail_Hazard_Cap', ...
    'Local_S5_Rebuild_Covenant_Exponent', 'HalfLife_Kinetic_Scale_Elasticity', ...
    'HalfLife_Spend_Reluctance_Elasticity', 'Local_Emergency_Recovery_Horizon_Yrs', ...
    'Local_Emergency_Real_Coupon_Rate'};
assert_required_keys(Y.Slack_Gates_And_Basins, [req_slack_5, req_slack_1], 'Slack_Gates_And_Basins', prof_id);
for k = 1:numel(req_slack_5)
    v = Y.Slack_Gates_And_Basins.(req_slack_5{k});
    if ~isnumeric(v) || numel(v) ~= 5
        error('IGWelfare:IncompleteResilienceSchema', ...
            'Key Slack_Gates_And_Basins.%s must be a 5-element numeric vector (%s).', req_slack_5{k}, prof_id);
    end
end

SG = Y.Slack_Gates_And_Basins;
if any(SG.S_SS0_Init_5 <= 0) || any(SG.S_SS0_Init_5 > 1) || ...
   any(SG.S_SS1_Target_5 <= 0) || any(SG.S_SS1_Target_5 > 1) || ...
   any(SG.S_SS2_Target_5 <= 0) || any(SG.S_SS2_Target_5 > 1)
    error('IGWelfare:InvalidResiliencePhysics', ...
        'Slack stocks S_SS0, S_SS1, S_SS2 must lie strictly in (0, 1] (%s).', prof_id);
end
if any(SG.S_SS2_Target_5 < SG.S_SS0_Init_5) || any(SG.Eps_Pole_5 <= 0) || any(SG.Gamma_Gate_5 < 0)
    error('IGWelfare:InvalidResiliencePhysics', ...
        'Slack bounds require S_SS2 >= S_SS0, Eps_Pole_5 > 0, and Gamma_Gate_5 >= 0 (%s).', prof_id);
end
if any(~isfinite(SG.Spatial_Fungibility_Phi_5)) || ...
   any(SG.Spatial_Fungibility_Phi_5 < 0) || any(SG.Spatial_Fungibility_Phi_5 > 1)
    error('IGWelfare:InvalidResiliencePhysics', ...
        'Spatial_Fungibility_Phi_5 entries must lie in [0, 1] (%s).', prof_id);
end
phi5_modes = [double(SG.Phi5_S5_Local_StandAlone), ...
              double(SG.Phi5_S5_Hybrid_CoFunding_SS0), ...
              double(SG.Phi5_S5_National_Grant_SS1)];
if any(~isfinite(phi5_modes)) || any(phi5_modes < 0) || any(phi5_modes > 1) || any(diff(phi5_modes) < 0)
    error('IGWelfare:InvalidResiliencePhysics', ...
        'Phi5 fiscal-sharing anchors must satisfy 0 <= Local_StandAlone <= Hybrid_SS0 <= National_Grant_SS1 <= 1 (%s).', prof_id);
end
if ~isfinite(SG.Bellman_Envelope_Warn_RelDrift) || ~isfinite(SG.Bellman_Envelope_Recalib_RelDrift) || ...
   SG.Bellman_Envelope_Warn_RelDrift <= 0 || SG.Bellman_Envelope_Recalib_RelDrift <= SG.Bellman_Envelope_Warn_RelDrift
    error('IGWelfare:InvalidResiliencePhysics', ...
        'Bellman envelope drift thresholds require 0 < Warn_RelDrift < Recalib_RelDrift (%s).', prof_id);
end
if ~isfinite(SG.Bellman_Tail_Hazard_Cap) || SG.Bellman_Tail_Hazard_Cap <= 0 || SG.Bellman_Tail_Hazard_Cap >= 1
    error('IGWelfare:InvalidResiliencePhysics', ...
        'Bellman_Tail_Hazard_Cap must lie strictly in (0, 1) (%s).', prof_id);
end
if ~isfinite(SG.Local_S5_Rebuild_Covenant_Exponent) || SG.Local_S5_Rebuild_Covenant_Exponent < 0 || ...
   ~isfinite(SG.HalfLife_Kinetic_Scale_Elasticity) || SG.HalfLife_Kinetic_Scale_Elasticity < 0 || ...
   ~isfinite(SG.HalfLife_Spend_Reluctance_Elasticity) || SG.HalfLife_Spend_Reluctance_Elasticity < 0 || ...
   ~isfinite(SG.Local_Emergency_Recovery_Horizon_Yrs) || SG.Local_Emergency_Recovery_Horizon_Yrs <= 0 || ...
   ~isfinite(SG.Local_Emergency_Real_Coupon_Rate) || SG.Local_Emergency_Real_Coupon_Rate <= 0 || ...
   SG.Local_Emergency_Real_Coupon_Rate >= 1
    error('IGWelfare:InvalidResiliencePhysics', ...
        'Horizon-1 spatial covenant, half-life & municipal coupon parameters out of bounds (%s).', prof_id);
end

req_shock_7 = {'Annual_Arrival_Prob_7', 'Direct_GDP_Hit_Pct_7', 'Fiscal_Emergency_PctGDP_7', ...
    'S4B_Trunk_Damage_Pct_7', 'S1_Primary_Export_Hit_7', 'S2_Knowledge_Output_Hit_7', ...
    'S3_NonTrad_Markup_Spike_7', 'Waring_Care_Surge_Pct_7', 'Cohort_Hardship_Push_pp_7', ...
    'Housing_Q_Haircut_Pct_7', 'Sov_Spread_Jump_bps_7', 'Base_HalfLife_Years_7', ...
    'Primary_Slack_Anchor_Idx_7', 'Secondary_Slack_Anchor_Idx_7'};
assert_required_keys(Y.Shock_Primitives_7, [req_shock_7, {'HalfLife_Slack_Compression'}], 'Shock_Primitives_7', prof_id);
for k = 1:numel(req_shock_7)
    v = Y.Shock_Primitives_7.(req_shock_7{k});
    if ~isnumeric(v) || numel(v) ~= 7
        error('IGWelfare:IncompleteResilienceSchema', ...
            'Key Shock_Primitives_7.%s must be a 7-element numeric vector (%s).', req_shock_7{k}, prof_id);
    end
end
idx_p = Y.Shock_Primitives_7.Primary_Slack_Anchor_Idx_7;
idx_s = Y.Shock_Primitives_7.Secondary_Slack_Anchor_Idx_7;
if any(idx_p < 1) || any(idx_p > 5) || any(mod(idx_p, 1) ~= 0) || ...
   any(idx_s < 1) || any(idx_s > 5) || any(mod(idx_s, 1) ~= 0)
    error('IGWelfare:InvalidResiliencePhysics', ...
        'Slack anchor indices must be integers in {1..5} (%s).', prof_id);
end

req_sp_4 = {'Reg_Incidence_H1_4', 'Reg_Incidence_H2_4', 'Reg_Incidence_H3_4', ...
    'Reg_Incidence_H4_4', 'Reg_Incidence_H5_4', 'Reg_Incidence_H6_4', 'Reg_Incidence_H7_4'};
assert_required_keys(Y.Spatial_Shock_Incidence, [req_sp_4, {'Rural_South_Rel_Weight_7'}], 'Spatial_Shock_Incidence', prof_id);
for k = 1:numel(req_sp_4)
    v = Y.Spatial_Shock_Incidence.(req_sp_4{k});
    if ~isnumeric(v) || numel(v) ~= 4 || any(v <= 0)
        error('IGWelfare:IncompleteResilienceSchema', ...
            'Key Spatial_Shock_Incidence.%s must be a positive 4-element vector (%s).', req_sp_4{k}, prof_id);
    end
end
if numel(Y.Spatial_Shock_Incidence.Rural_South_Rel_Weight_7) ~= 7
    error('IGWelfare:IncompleteResilienceSchema', ...
        'Rural_South_Rel_Weight_7 must have 7 elements (%s).', prof_id);
end

req_casc_7 = {'Gamma_From_H1_7', 'Gamma_From_H2_7', 'Gamma_From_H3_7', ...
    'Gamma_From_H4_7', 'Gamma_From_H5_7', 'Gamma_From_H6_7', 'Gamma_From_H7_7'};
req_casc_1 = {'RED_Breach_Fiscal_PctGDP', 'RED_Breach_Hardship_pp', 'AMBER_To_RED_Band_Ratio'};
assert_required_keys(Y.Cascade_Coupling_Matrix, [req_casc_7, req_casc_1], 'Cascade_Coupling_Matrix', prof_id);
for k = 1:numel(req_casc_7)
    v = Y.Cascade_Coupling_Matrix.(req_casc_7{k});
    if ~isnumeric(v) || numel(v) ~= 7 || any(v < 0)
        error('IGWelfare:IncompleteResilienceSchema', ...
            'Key Cascade_Coupling_Matrix.%s must be a non-negative 7-element vector (%s).', req_casc_7{k}, prof_id);
    end
end

req_sdg = {'NDC_Cumulative_Gap_SS0_Mt', 'NDC_Domestic_Closure_Share_SS2', ...
    'Benthic_Trawl_Exposure_SS0', 'Benthic_Trawl_Exposure_SS2', ...
    'Treaty_Customary_Asset_Vuln_SS0', 'Treaty_CoGovernance_Gain_SS2', ...
    'Bellman_Tail_DownJump_SS0'};
assert_required_keys(Y.SDG_NDC_And_Treaty_Anchors, req_sdg, 'SDG_NDC_And_Treaty_Anchors', prof_id);

end

function assert_required_keys(S, key_list, sec_name, prof_id)
for k = 1:numel(key_list)
    fn = key_list{k};
    if ~isfield(S, fn) || isempty(S.(fn))
        error('IGWelfare:IncompleteResilienceSchema', ...
            'Missing required key %s.%s in resilience_and_shocks.yaml (%s).', sec_name, fn, prof_id);
    end
end
end
