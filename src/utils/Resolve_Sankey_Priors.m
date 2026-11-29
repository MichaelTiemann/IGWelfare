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
