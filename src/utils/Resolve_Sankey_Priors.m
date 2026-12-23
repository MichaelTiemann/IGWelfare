function SP = Resolve_Sankey_Priors(DS_in)
%% PURE SANKEY INSTITUTIONAL & TRANSITION PRIOR RESOLVER
% File: src/utils/Resolve_Sankey_Priors.m
% Guarantees 0-ULP invariance on NZ_Dunedin1972 / NZ_GUiNZ2009 while supplying
% profile-calibrated cohort register priors, currency tags, cohort birth scales,
% and institutional labels for non-NZ profiles (FI_FBC1987, FI_Peruskoulu1967).

if nargin < 1 || isempty(DS_in)
    DS = Load_Empirical_Profile('NZ_Dunedin1972');
elseif ischar(DS_in) || isstring(DS_in)
    DS = Load_Empirical_Profile(char(DS_in));
elseif isstruct(DS_in) && isfield(DS_in, 'Monetary') && isfield(DS_in, 'Institutions')
    DS = DS_in;
elseif isstruct(DS_in) && isfield(DS_in, 'Profile_ID')
    DS = Load_Empirical_Profile(DS_in.Profile_ID);
else
    DS = Load_Empirical_Profile('NZ_Dunedin1972');
end

raw = struct();
if isfield(DS, 'Sankey_Priors') && isstruct(DS.Sankey_Priors)
    raw = DS.Sankey_Priors;
end

SP = struct();
SP.Profile_ID              = DS.Profile_ID;
SP.Country_Name            = DS.Country_Name;
SP.Country_Short           = sp_str(raw, 'Country_Short',           'NZ');
SP.Currency_ISO            = DS.Monetary.Currency_ISO;
SP.kCurr                   = sprintf('k%s', DS.Monetary.Currency_ISO);
SP.MCurr                   = sprintf('M%s', DS.Monetary.Currency_ISO);
SP.BCurr                   = sprintf('B%s', DS.Monetary.Currency_ISO);
SP.Pension_Label           = DS.Institutions.Pension_Label;
SP.Tax_Labor_Label         = DS.Institutions.Tax_Labor_Label;
SP.Reform_Brand_Label      = DS.Institutions.Reform_Brand_Label;
SP.Actuarial_Label         = DS.Fiscal_Baseline.Actuarial_Framework_Label;
SP.Fiscal_Baseline_Label   = DS.Fiscal_Baseline.Fiscal_Baseline_Label;

SP.Kin_Network_Label       = sp_str(raw, 'Kin_Network_Label',       'Whanau');
SP.Mentoring_Short_Label   = sp_str(raw, 'Mentoring_Short_Label',   'Montessori / Tuakana');
SP.Crisis_Psych_Label      = sp_str(raw, 'Crisis_Psych_Label',      sprintf('Psychosocial CAMHS &\n       ACC ISSC'));
SP.Exit1_Short_Label       = sp_str(raw, 'Exit1_Short_Label',       'State Care');
SP.Exit4_Short_Label       = sp_str(raw, 'Exit4_Short_Label',       'Benefit, LOPE & Justice');

SP.Cohort_Births_Thousands = sp_num(raw, 'Cohort_Births_Thousands', 60.0);
SP.Adult_Stock_Millions    = sp_num(raw, 'Adult_Stock_Millions',    4.0);
SP.Log_H_Intercept         = sp_num(raw, 'Log_H_Intercept',         -0.035);
SP.Log_H_Corner_Rent_Slope = sp_num(raw, 'Log_H_Corner_Rent_Slope', 0.14);
SP.Base_S1_Cushion         = sp_row(raw, 'Base_S1_Cushion',         [0.000, 0.000], 2);
SP.Base_S2_ECE_Lift        = sp_num(raw, 'Base_S2_ECE_Lift',        0.000);
SP.Lift_S1_Rates           = sp_row(raw, 'Lift_S1_Rates',           [0.735, 0.638], 2);
SP.Lift_S2_Rate            = sp_num(raw, 'Lift_S2_Rate',            0.780);
SP.Psy_Share_SS0_SS1       = sp_row(raw, 'Psy_Share_SS0_SS1',       [0.346, 0.560], 2);

SP.P_Unemp_SS0 = [ ...
    sp_row(raw, 'P_Unemp_SS0_Row1', [0.82, 0.16, 0.02], 3); ...
    sp_row(raw, 'P_Unemp_SS0_Row2', [0.55, 0.37, 0.08], 3); ...
    sp_row(raw, 'P_Unemp_SS0_Row3', [0.28, 0.54, 0.18], 3)];
SP.P_Stabl_SS0 = [ ...
    sp_row(raw, 'P_Stabl_SS0_Row1', [0.35, 0.58, 0.07], 3); ...
    sp_row(raw, 'P_Stabl_SS0_Row2', [0.12, 0.68, 0.20], 3); ...
    sp_row(raw, 'P_Stabl_SS0_Row3', [0.05, 0.55, 0.40], 3)];
SP.P_Unemp_Ref = [ ...
    sp_row(raw, 'P_Unemp_Ref_Row1', [0.38, 0.34, 0.28], 3); ...
    sp_row(raw, 'P_Unemp_Ref_Row2', [0.16, 0.36, 0.48], 3); ...
    sp_row(raw, 'P_Unemp_Ref_Row3', [0.08, 0.30, 0.62], 3)];
SP.P_Stabl_Ref = [ ...
    sp_row(raw, 'P_Stabl_Ref_Row1', [0.14, 0.46, 0.40], 3); ...
    sp_row(raw, 'P_Stabl_Ref_Row2', [0.04, 0.38, 0.58], 3); ...
    sp_row(raw, 'P_Stabl_Ref_Row3', [0.02, 0.26, 0.72], 3)];

SP.P_Ret_SS0 = [ ...
    0.78, 0.22, 0.00, 0.00; ...
    sp_row(raw, 'Core_Career_SS0',     [0.09, 0.73, 0.12, 0.06], 4); ...
    sp_row(raw, 'Thriving_Career_SS0', [0.01, 0.09, 0.61, 0.29], 4)];
SP.P_Ret_SS1 = [ ...
    0.68, 0.32, 0.00, 0.00; ...
    sp_row(raw, 'Core_Career_SS1',     [0.04, 0.76, 0.04, 0.16], 4); ...
    sp_row(raw, 'Thriving_Career_SS1', [0.00, 0.08, 0.14, 0.78], 4)];
SP.P_Ret_SS2 = [ ...
    0.62, 0.38, 0.00, 0.00; ...
    sp_row(raw, 'Core_Career_SS2',     [0.03, 0.75, 0.02, 0.20], 4); ...
    sp_row(raw, 'Thriving_Career_SS2', [0.00, 0.06, 0.06, 0.88], 4)];

% --- T0: Historical Cohort-Study Inception Priors (1972 Dunedin | 2009 GUiNZ | 1987 Finland) ---
if strcmpi(DS.Profile_ID, 'FI_FBC1987') || strcmpi(SP.Country_Short, 'FI')
    def_t0_lbl  = 'T0 (1987 THL Birth Cohort Inception)';
    def_t0_btn  = 'T0: 1987 Finland Inception';
    def_q_t0    = [0.95, 1.10, 1.28, 1.48];
    def_tau_l   = 0.305; def_tau_c = 0.160; def_tau_k = 0.280; def_tau_b = 0.120;
    def_gece_t0 = 0.082; def_kwh_m = 1.22;  def_psy_t0 = 0.180;
    def_emig_t0 = [0.015, 0.035, 0.065];
    def_core_t0 = [0.04, 0.82, 0.04, 0.10];
    def_thrv_t0 = [0.00, 0.16, 0.16, 0.68];
elseif strcmpi(DS.Profile_ID, 'SE_SCB1987') || strcmpi(SP.Country_Short, 'SE')
    def_t0_lbl  = 'T0 (1987 SCB Register Cohort Inception)';
    def_t0_btn  = 'T0: 1987 Sweden Inception';
    def_q_t0    = [0.90, 1.08, 1.38, 1.78];
    def_tau_l   = 0.340; def_tau_c = 0.190; def_tau_k = 0.280; def_tau_b = 0.140;
    def_gece_t0 = 0.092; def_kwh_m = 1.18;  def_psy_t0 = 0.170;
    def_emig_t0 = [0.014, 0.032, 0.060];
    def_core_t0 = [0.04, 0.81, 0.04, 0.11];
    def_thrv_t0 = [0.00, 0.15, 0.15, 0.70];
elseif strcmpi(DS.Profile_ID, 'NZ_GUiNZ2009')
    def_t0_lbl  = 'T0 (2009 GUiNZ Cohort Inception)';
    def_t0_btn  = 'T0: 2009 GUiNZ Inception';
    def_q_t0    = [1.02, 1.28, 1.72, 2.32];
    def_tau_l   = 0.210; def_tau_c = 0.125; def_tau_k = 0.300; def_tau_b = 0.000;
    def_gece_t0 = 0.042; def_kwh_m = 1.12;  def_psy_t0 = 0.260;
    def_emig_t0 = [0.030, 0.095, 0.185];
    def_core_t0 = [0.08, 0.75, 0.10, 0.07];
    def_thrv_t0 = [0.01, 0.11, 0.52, 0.36];
else % NZ_Dunedin1972 (1972-73 Birth Cohort Inception)
    def_t0_lbl  = 'T0 (1972 Dunedin Study Inception)';
    def_t0_btn  = 'T0: 1972 Dunedin Inception';
    def_q_t0    = [0.92, 1.02, 1.15, 1.28]; % ~2.5-3.0x house-price-to-income before metro LVR cliff
    def_tau_l   = 0.235; def_tau_c = 0.000; def_tau_k = 0.350; def_tau_b = 0.180; % Pre-1986 GST + Estate Duty
    def_gece_t0 = 0.022; def_kwh_m = 1.38;  def_psy_t0 = 0.140; % High single-earner/whanau time, pre-2012 youth psyche
    def_emig_t0 = [0.015, 0.045, 0.095];
    def_core_t0 = [0.04, 0.83, 0.04, 0.09];
    def_thrv_t0 = [0.00, 0.18, 0.20, 0.62];
end
SP.T0_Label          = sp_str(raw, 'T0_Label',          def_t0_lbl);
SP.T0_Button_Label   = sp_str(raw, 'T0_Button_Label',   def_t0_btn);
SP.Q_T0_Vec          = sp_row(raw, 'Q_T0_Vec',          def_q_t0, 4);
SP.tau_l_T0          = sp_num(raw, 'tau_l_T0',          def_tau_l);
SP.tau_c_T0          = sp_num(raw, 'tau_c_T0',          def_tau_c);
SP.tau_k_T0          = sp_num(raw, 'tau_k_T0',          def_tau_k);
SP.tau_b_T0          = sp_num(raw, 'tau_b_T0',          def_tau_b);
SP.G_ece_T0          = sp_num(raw, 'G_ece_T0',          def_gece_t0);
SP.K_whanau_T0_Mult  = sp_num(raw, 'K_whanau_T0_Mult',  def_kwh_m);
SP.Psy_Share_T0      = sp_num(raw, 'Psy_Share_T0',      def_psy_t0);
SP.Emig_T0_3         = sp_row(raw, 'Emig_T0_3',         def_emig_t0, 3);
SP.P_Unemp_T0 = [ ...
    sp_row(raw, 'P_Unemp_T0_Row1', [0.58, 0.34, 0.08], 3); ...
    sp_row(raw, 'P_Unemp_T0_Row2', [0.30, 0.54, 0.16], 3); ...
    sp_row(raw, 'P_Unemp_T0_Row3', [0.14, 0.58, 0.28], 3)];
SP.P_Stabl_T0 = [ ...
    sp_row(raw, 'P_Stabl_T0_Row1', [0.22, 0.66, 0.12], 3); ...
    sp_row(raw, 'P_Stabl_T0_Row2', [0.07, 0.71, 0.22], 3); ...
    sp_row(raw, 'P_Stabl_T0_Row3', [0.03, 0.57, 0.40], 3)];
SP.P_Ret_T0 = [ ...
    0.70, 0.30, 0.00, 0.00; ...
    sp_row(raw, 'Core_Career_T0',     def_core_t0, 4); ...
    sp_row(raw, 'Thriving_Career_T0', def_thrv_t0, 4)];

% --- T2009: Synchronized 2009 Intermediate Historical Checkpoint (NZ & FI) ---
h09 = struct();
if isfield(DS, 'Historical_T2009') && isstruct(DS.Historical_T2009)
    h09 = DS.Historical_T2009;
end
if strcmpi(DS.Profile_ID, 'FI_FBC1987') || strcmpi(SP.Country_Short, 'FI')
    def_09_lbl   = 'T2009 (2009 Post-Peruskoulu & TFR-1.86 Peak)';
    def_09_btn   = 'T2009: 2009 Finland Peak';
    def_09_src   = 'Statistics Finland 2009 TFR (1.86) & EDP Debt (41.7% GDP); THL FBC1987 Age-22';
    def_q_09     = [0.94, 1.16, 1.54, 2.12];
    def_w_09     = [0.86, 0.92, 0.97, 1.10];
    def_tl_09    = 0.310; def_tc_09 = 0.205; def_tk_09 = 0.260; def_ta_09 = 0.0028; def_tb_09 = 0.130;
    def_tb_ss0   = 0.130;
    def_gece_09  = 0.096; def_kwh_09 = 1.10; def_psy_09 = 0.280;
    def_s1c_09   = [0.600, 0.460]; def_s2l_09 = 0.650;
    def_hsc_09   = [0.84, 0.86];   def_loc_09 = 0.90;
    def_debt_09  = 41.7;           def_tfr_09 = 1.86;
    def_emig_09  = [0.015, 0.038, 0.072];
    def_pu09_r1  = [0.48, 0.38, 0.14]; def_pu09_r2 = [0.28, 0.50, 0.22]; def_pu09_r3 = [0.14, 0.52, 0.34];
    def_ps09_r1  = [0.18, 0.58, 0.24]; def_ps09_r2 = [0.06, 0.58, 0.36]; def_ps09_r3 = [0.03, 0.44, 0.53];
    def_core_09  = [0.04, 0.80, 0.05, 0.11];
    def_thrv_09  = [0.00, 0.15, 0.20, 0.65];
elseif strcmpi(DS.Profile_ID, 'SE_SCB1987') || strcmpi(SP.Country_Short, 'SE')
    def_09_lbl   = 'T2009 (2009 Maxtaxa & TFR-1.89 Peak)';
    def_09_btn   = 'T2009: 2009 Sweden Peak';
    def_09_src   = 'SCB 2009 TFR (1.89) & Maastricht Debt (38.0% GDP); 2002 Maxtaxa Forskola & 2008 Fastighetsavgift';
    def_q_09     = [0.96, 1.18, 1.62, 2.28];
    def_w_09     = [0.88, 0.93, 0.99, 1.12];
    def_tl_09    = 0.340; def_tc_09 = 0.215; def_tk_09 = 0.263; def_ta_09 = 0.0018; def_tb_09 = 0.000;
    def_tb_ss0   = 0.000;
    def_gece_09  = 0.106; def_kwh_09 = 1.12; def_psy_09 = 0.260;
    def_s1c_09   = [0.640, 0.500]; def_s2l_09 = 0.700;
    def_hsc_09   = [0.82, 0.85];   def_loc_09 = 0.94;
    def_debt_09  = 38.0;           def_tfr_09 = 1.89;
    def_emig_09  = [0.014, 0.036, 0.068];
    def_pu09_r1  = [0.46, 0.39, 0.15]; def_pu09_r2 = [0.27, 0.50, 0.23]; def_pu09_r3 = [0.13, 0.52, 0.35];
    def_ps09_r1  = [0.17, 0.58, 0.25]; def_ps09_r2 = [0.06, 0.57, 0.37]; def_ps09_r3 = [0.03, 0.43, 0.54];
    def_core_09  = [0.04, 0.80, 0.05, 0.11];
    def_thrv_09  = [0.00, 0.14, 0.19, 0.67];
else
    def_09_lbl   = 'T2009 (2009 Pre-Quake / GFC & GUiNZ Anchor)';
    def_09_btn   = 'T2009: 2009 Pre-Quake NZ';
    def_09_src   = 'NZ Treasury FSGNZ 30 June 2009 (9.5% GDP net debt); pre-2010 12.5% GST; Estate Duty Abolition Act 1993';
    def_q_09     = [1.02, 1.28, 1.72, 2.32];
    def_w_09     = [0.83, 0.90, 1.01, 1.13];
    def_tl_09    = 0.210; def_tc_09 = 0.125; def_tk_09 = 0.300; def_ta_09 = 0.0038; def_tb_09 = 0.000;
    def_tb_ss0   = 0.000;
    def_gece_09  = 0.042; def_kwh_09 = 1.12; def_psy_09 = 0.260;
    def_s1c_09   = [0.000, 0.000]; def_s2l_09 = 0.045;
    def_hsc_09   = [0.82, 0.85];   def_loc_09 = 0.86;
    def_debt_09  = 9.5;            def_tfr_09 = 2.12;
    def_emig_09  = [0.024, 0.075, 0.155];
    def_pu09_r1  = [0.70, 0.25, 0.05]; def_pu09_r2 = [0.43, 0.45, 0.12]; def_pu09_r3 = [0.21, 0.56, 0.23];
    def_ps09_r1  = [0.29, 0.62, 0.09]; def_ps09_r2 = [0.10, 0.69, 0.21]; def_ps09_r3 = [0.04, 0.56, 0.40];
    def_core_09  = [0.07, 0.77, 0.09, 0.07];
    def_thrv_09  = [0.01, 0.12, 0.48, 0.39];
end
SP.T2009_Anchor_Year       = sp_num(h09, 'Anchor_Year',             2009);
SP.T2009_Label             = sp_str(h09, 'T2009_Label',             def_09_lbl);
SP.T2009_Button_Label      = sp_str(h09, 'T2009_Button_Label',      def_09_btn);
SP.T2009_Source_Anchor     = sp_str(h09, 'Source_Anchor',           def_09_src);
SP.Q_T2009_Vec             = sp_row(h09, 'Q_T2009_Vec',             def_q_09, 4);
SP.w_T2009_Vec             = sp_row(h09, 'w_T2009_Vec',             def_w_09, 4);
SP.tau_l_T2009             = sp_num(h09, 'tau_l_T2009',             def_tl_09);
SP.tau_c_T2009             = sp_num(h09, 'tau_c_T2009',             def_tc_09);
SP.tau_k_T2009             = sp_num(h09, 'tau_k_T2009',             def_tk_09);
SP.tau_a_T2009             = sp_num(h09, 'tau_a_T2009',             def_ta_09);
SP.tau_b_T2009             = sp_num(h09, 'tau_b_T2009',             def_tb_09);
SP.tau_b_Statutory_SS0     = sp_num(h09, 'tau_b_Statutory_SS0',     def_tb_ss0);
SP.G_ece_T2009             = sp_num(h09, 'G_ece_T2009',             def_gece_09);
SP.K_whanau_T2009_Mult     = sp_num(h09, 'K_whanau_T2009_Mult',     def_kwh_09);
SP.Base_S1_Cushion_T2009   = sp_row(h09, 'Base_S1_Cushion_T2009',   def_s1c_09, 2);
SP.Base_S2_ECE_Lift_T2009  = sp_num(h09, 'Base_S2_ECE_Lift_T2009',  def_s2l_09);
SP.Hardship_Scale_T2009    = sp_row(h09, 'Hardship_Scale_T2009',    def_hsc_09, 2);
SP.Psy_Share_T2009         = sp_num(h09, 'Psy_Share_T2009',         def_psy_09);
SP.Local_OwnRev_T2009_Mult = sp_num(h09, 'Local_OwnRev_T2009_Mult', def_loc_09);
SP.NetDebt_PctGDP_T2009    = sp_num(h09, 'NetDebt_PctGDP',          def_debt_09);
SP.TFR_T2009_Nat           = sp_num(h09, 'TFR_T2009_Nat',           def_tfr_09);
SP.Emig_T2009_3            = sp_row(h09, 'Emig_T2009_3',            def_emig_09, 3);
SP.P_Unemp_T2009 = [ ...
    sp_row(h09, 'P_Unemp_T2009_Row1', def_pu09_r1, 3); ...
    sp_row(h09, 'P_Unemp_T2009_Row2', def_pu09_r2, 3); ...
    sp_row(h09, 'P_Unemp_T2009_Row3', def_pu09_r3, 3)];
SP.P_Stabl_T2009 = [ ...
    sp_row(h09, 'P_Stabl_T2009_Row1', def_ps09_r1, 3); ...
    sp_row(h09, 'P_Stabl_T2009_Row2', def_ps09_r2, 3); ...
    sp_row(h09, 'P_Stabl_T2009_Row3', def_ps09_r3, 3)];
SP.P_Ret_T2009 = [ ...
    0.74, 0.26, 0.00, 0.00; ...
    sp_row(h09, 'Core_Career_T2009',     def_core_09, 4); ...
    sp_row(h09, 'Thriving_Career_T2009', def_thrv_09, 4)];
end

function v = sp_str(S, fn, def_v)
if isfield(S, fn) && ~isempty(S.(fn))
    v = strrep(char(S.(fn)), '\n', sprintf('\n'));
else
    v = def_v;
end
end

function v = sp_num(S, fn, def_v)
if isfield(S, fn) && ~isempty(S.(fn))
    v = double(S.(fn)(1));
else
    v = def_v;
end
end

function v = sp_row(S, fn, def_v, n_req)
if isfield(S, fn) && numel(S.(fn)) == n_req
    v = reshape(double(S.(fn)), 1, n_req);
else
    v = def_v;
end
end
