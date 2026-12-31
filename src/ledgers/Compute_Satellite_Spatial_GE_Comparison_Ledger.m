function Out = Compute_Satellite_Spatial_GE_Comparison_Ledger(Opts)
% COMPUTE_SATELLITE_SPATIAL_GE_COMPARISON_LEDGER Evaluates closed-loop satellite Spatial GE
% feedback across [Baseline_OFF, Transit250m_ON, Joint_Satellite_GE_ON] and profiles
% [NZ_Dunedin1972, NZ_GUiNZ2009, FI_FBC1987], plus the opt-in sat_pareto_top1_wealth
% trust-leakage & land-vs.-Guvenen-equity (a_f_grid) audit against Tables 30 & 31.
%
% Invariants:
%   - sat_pareto_top1_wealth never enters newborn CE% utility weights (0-ULP isolation).
%   - Canonical Table 30 approval & Table 31 Omega_reinv remain 0-ULP invariant when
%     Opts.Enable_ParetoTaxBase_Audit toggles false -> true.
%   - Zero magic numbers: all timing, bundle, and audit parameters reside in YAML.

    if nargin < 1 || isempty(Opts)
        Opts = struct();
    end

    if isfield(Opts, 'Profiles') && ~isempty(Opts.Profiles)
        Profiles = Opts.Profiles(:);
    else
        Profiles = {'NZ_Dunedin1972'; 'NZ_GUiNZ2009'; 'FI_FBC1987'};
    end

    en_pareto = isfield(Opts, 'Enable_ParetoTaxBase_Audit') && logical(Opts.Enable_ParetoTaxBase_Audit);
    write_csv = isfield(Opts, 'Write_CSV') && logical(Opts.Write_CSV);

    Mode_Tags = {'Baseline_OFF'; 'Transit250m_ON'; 'Joint_Satellite_GE_ON'};
    Mode_B1   = [false; true; true];
    Mode_B2   = [false; false; true];

    nP   = numel(Profiles);
    nM   = numel(Mode_Tags);
    nRow = nP * nM;

    Col_Profile      = cell(nRow, 1);
    Col_Currency     = cell(nRow, 1);
    Col_Mode         = cell(nRow, 1);
    Col_CE_SS1       = zeros(nRow, 1);
    Col_dCE_SS1      = zeros(nRow, 1);
    Col_CE_SS2       = zeros(nRow, 1);
    Col_dCE_SS2      = zeros(nRow, 1);
    Col_Q0_Prim      = zeros(nRow, 1);
    Col_QT_Prim      = zeros(nRow, 1);
    Col_EarnT_Prim   = zeros(nRow, 1);
    Col_LRelT_Nat    = zeros(nRow, 1);
    Col_EbarT_Prim   = zeros(nRow, 1);
    Col_EmigD_NatPP  = zeros(nRow, 1);
    Col_S3Add_Nat    = zeros(nRow, 1);
    Col_T30_ApprPct  = zeros(nRow, 1);
    Col_T31_OmegaB   = zeros(nRow, 1);
    Col_TrustLeakB   = zeros(nRow, 1);
    Col_TrustRecovB  = zeros(nRow, 1);
    Col_Top1Land_SS2 = zeros(nRow, 1);
    Col_GuvZhEq_SS2  = zeros(nRow, 1);

    Pareto_Audits = struct();
    row_k = 0;

    for p = 1:nP
        pid    = char(Profiles{p});
        P0     = Configure_Model_Params(struct('Profile_ID', pid));
        UNSpec = Load_UN31_Projection_Spec(pid);
        WBSpec = UNSpec.Base_WBSpec;
        TC     = UNSpec.Transition_Config;
        Sp     = WBSpec.Spatial;
        w_pop4 = Sp.Pop_Weights_4(:);

        [sp_ss12, yrs_t] = build_yaml_ge_path(P0, TC);
        Coh_Canon        = Compute_Cohort_Incidence_And_TaxBase_Ledger(P0, [], struct('Write_CSV', false));
        PAudit           = eval_pareto_taxbase_audit(P0, WBSpec, TC, Coh_Canon, sp_ss12, en_pareto);
        Pareto_Audits.(pid) = PAudit;

        for m = 1:nM
            row_k  = row_k + 1;
            b1_on  = Mode_B1(m);
            b2_on  = Mode_B2(m);

            m_opts = struct( ...
                'Anticipate_SS2',                 false, ...
                'Enable_Transit250m_GE_Feedback', b1_on, ...
                'Enable_GenderGap_GE_Feedback',   b2_on);

            FB_m  = Apply_Transit250m_Household_Feedback(P0, m_opts);
            Dyn_m = Solve_Spatial_GE_Transition(P0, sp_ss12, m_opts);
            Gpg_m = Resolve_GenderGap_Spatial_GE_Feedback(P0, Dyn_m.s_SS1_t, Dyn_m.s_SS2_t, yrs_t, m_opts);
            Tr_m  = Resolve_Transit250m_Spatial_GE_Feedback(P0, Dyn_m.s_SS1_t, Dyn_m.s_SS2_t, m_opts);

            Col_Profile{row_k}     = pid;
            Col_Currency{row_k}    = char(P0.Currency_ISO);
            Col_Mode{row_k}        = Mode_Tags{m};
            Col_CE_SS1(row_k)      = FB_m.CE_SS1_Feedback_Pct;
            Col_dCE_SS1(row_k)     = FB_m.Delta_CE_SS1_Pct;
            Col_CE_SS2(row_k)      = FB_m.CE_SS2_Feedback_Pct;
            Col_dCE_SS2(row_k)     = FB_m.Delta_CE_SS2_Pct;
            Col_Q0_Prim(row_k)     = Dyn_m.Q_mult_TxN(1, end);
            Col_QT_Prim(row_k)     = Dyn_m.Q_mult_TxN(end, end);
            Col_EarnT_Prim(row_k)  = Dyn_m.Effective_Earn_Mult_TxN(end, end);
            Col_LRelT_Nat(row_k)   = Dyn_m.L_rel_eff_TxN(end, :) * w_pop4;
            Col_EbarT_Prim(row_k)  = Tr_m.Ebar_Mult_TxN(end, end);
            Col_EmigD_NatPP(row_k) = 100.0 * (Gpg_m.Emig_Rate_Delta_TxN(end, :) * w_pop4);
            Col_S3Add_Nat(row_k)   = Gpg_m.S3_Slack_Add_TxN(end, :) * w_pop4;
            Col_T30_ApprPct(row_k) = Coh_Canon.Approve_Phased_Nat_Pct;
            Col_T31_OmegaB(row_k)  = Coh_Canon.TaxBase_Audit.Omega_Reinv_Per_Wave_BCurr;
            Col_TrustLeakB(row_k)  = PAudit.Trust_Leakage_Gross_BCurr;
            Col_TrustRecovB(row_k) = PAudit.Trust_LookThrough_Recoverable_BCurr;
            Col_Top1Land_SS2(row_k)= PAudit.Top1_Land_Weight_SS2_Nat;
            Col_GuvZhEq_SS2(row_k) = Dyn_m.zh_eq_share_TxN(end, :) * w_pop4;
        end
    end

    SummaryTable = table( ...
        Col_Profile, Col_Currency, Col_Mode, ...
        Col_CE_SS1, Col_dCE_SS1, Col_CE_SS2, Col_dCE_SS2, ...
        Col_Q0_Prim, Col_QT_Prim, Col_EarnT_Prim, Col_LRelT_Nat, Col_EbarT_Prim, ...
        Col_EmigD_NatPP, Col_S3Add_Nat, ...
        Col_T30_ApprPct, Col_T31_OmegaB, Col_TrustLeakB, Col_TrustRecovB, ...
        Col_Top1Land_SS2, Col_GuvZhEq_SS2, ...
        'VariableNames', { ...
            'Profile_ID', 'Currency_ISO', 'Feedback_Mode', ...
            'CE_SS1_Pct', 'Delta_CE_SS1_Pct', 'CE_SS2_Pct', 'Delta_CE_SS2_Pct', ...
            'Day0_Q_Mult_Primate', 'Term_Q_Mult_Primate', 'Term_Earn_Mult_Primate', ...
            'Term_L_Rel_Nat', 'Term_Ebar_Mult_Primate', ...
            'Term_Emig_Delta_Nat_PP', 'Term_S3_Slack_Add_Nat', ...
            'Table30_Approve_Phased_Pct', 'Table31_Omega_Reinv_Wave_BCurr', ...
            'Audit_Trust_Leakage_BCurr', 'Audit_Trust_Recoverable_BCurr', ...
            'Top1_Land_Weight_SS2_Nat', 'Guvenen_af_zh_Equity_Share_SS2'});

    csv_path = '';
    if write_csv
        if isfield(Opts, 'Output_Dir') && ~isempty(Opts.Output_Dir)
            out_dir = char(Opts.Output_Dir);
        else
            out_dir = Resolve_IGW_OutputDir('', char(Profiles{1}));
        end
        csv_path = fullfile(out_dir, 'Table45_Satellite_Spatial_GE_Feedback_Comparison.csv');
        writetable(SummaryTable, csv_path);
    end

    Out = struct( ...
        'Profiles',                 {Profiles}, ...
        'Modes',                    {Mode_Tags}, ...
        'Pareto_Audit_Enabled',     en_pareto, ...
        'SummaryTable',             SummaryTable, ...
        'Pareto_Audits',            Pareto_Audits, ...
        'CSV_Path',                 csv_path);
end

function [sp_ss12, yrs_t] = build_yaml_ge_path(P0, TC)
    dt      = double(P0.dt);
    T_steps = round(double(TC.horizon_yr) / dt);
    T_pts   = T_steps + 1;
    yrs_t   = ((0:T_steps)') * dt;
    r1_yr   = max(1.0, double(TC.ss1_ramp_yr));
    l2_yr   = double(TC.ss2_launch_yr);
    r2_yr   = max(1.0, double(TC.ss2_ramp_yr));

    base_s  = struct('Code', 'SS0', 's_SS1', 0.0, 's_SS2', 0.0, 't_yr_start', 0.0, 'SS2_Launch_Yr', l2_yr);
    sp_ss12 = repmat(base_s, 1, T_pts);
    for t = 1:T_pts
        yr = yrs_t(t);
        s1 = min(1.0, max(0.0, yr / r1_yr));
        s2 = max(0.0, min(1.0, (yr - l2_yr) / r2_yr)) * double(yr >= l2_yr);
        sp_ss12(t).s_SS1      = s1;
        sp_ss12(t).s_SS2      = s2;
        sp_ss12(t).t_yr_start = yr;
        if s2 > 0.0
            sp_ss12(t).Code = 'SS2_Trans';
        elseif s1 > 0.0
            sp_ss12(t).Code = 'SS1_Trans';
        end
    end
end

function PA = eval_pareto_taxbase_audit(P0, WBSpec, TC, Coh_Canon, sp_ss12, en_pareto)
    BC     = WBSpec.Bridge_Config;
    GF     = WBSpec.GE_Feedback.Params;
    w_pop4 = WBSpec.Spatial.Pop_Weights_4(:);
    cc_low = lower(WBSpec.Country_Code);
    ss2_b  = TC.(sprintf('%s_ss2_bundle', cc_low));

    TB     = Coh_Canon.TaxBase_Audit;
    Dyn_0  = Solve_Spatial_GE_Transition(P0, sp_ss12, struct('Anticipate_SS2', false));
    zh_0   = Dyn_0.zh_eq_share_SS0 * w_pop4;
    zh_2   = Dyn_0.zh_eq_share_TxN(end, :) * w_pop4;

    if ~en_pareto
        PA = struct( ...
            'Active',                              false, ...
            'Newborn_CE_Utility_Weight',           0.0, ...
            'Table30_Approve_Phased_Pct',          Coh_Canon.Approve_Phased_Nat_Pct, ...
            'Table31_Omega_Reinv_Wave_BCurr',      TB.Omega_Reinv_Per_Wave_BCurr, ...
            'Omega_Reinv_Audit_Diff_BCurr',        0.0, ...
            'Trust_Leakage_Gross_BCurr',           0.0, ...
            'Trust_LookThrough_Recoverable_BCurr', 0.0, ...
            'Top1_Share_SS0_Nat',                  WBSpec.Satellites.SS0_Baseline_3(2), ...
            'Top1_Share_SS2_Nat',                  WBSpec.Satellites.SS0_Baseline_3(2), ...
            'Top1_Land_Weight_SS0_Nat',            BC.pareto_land_prop_share_top1, ...
            'Top1_Land_Weight_SS2_Nat',            BC.pareto_land_prop_share_top1, ...
            'Guvenen_af_zh_Share_SS0_Nat',         zh_0, ...
            'Guvenen_af_zh_Share_SS2_Nat',         zh_2);
        return;
    end

    Sat_0  = Compute_Wellbeing_Satellites(P0, 'baseline_2023', struct('Enable_ParetoWealth_Satellite', true));
    sat_o  = struct( ...
        'Enable_ParetoWealth_Satellite', true, ...
        'Q_Mult_Override_1x4',           Dyn_0.Q_mult_TxN(end, :), ...
        'zh_Share_Override_1x4',         Dyn_0.zh_eq_share_TxN(end, :) ./ max(1e-9, Dyn_0.zh_eq_share_SS0));
    Sat_2  = Compute_Wellbeing_Satellites(P0, ss2_b, sat_o);
    DP0    = extract_pol_diag(Sat_0);
    DP2    = extract_pol_diag(Sat_2);

    top1_0  = Sat_2.Raw_SS0_3x4(2, :)    * w_pop4;
    top1_2  = Sat_2.Raw_Policy_3x4(2, :) * w_pop4;
    l0_nat  = DP0.Pareto_Land_Top1_Share_1x4   * w_pop4;
    e0_nat  = DP0.Pareto_Equity_Top1_Share_1x4 * w_pop4;
    l2_nat  = DP2.Pareto_Land_Top1_Share_1x4   * w_pop4;
    e2_nat  = DP2.Pareto_Equity_Top1_Share_1x4 * w_pop4;
    land_0  = l0_nat / max(1e-12, l0_nat + e0_nat);
    land_2  = l2_nat / max(1e-12, l2_nat + e2_nat);

    % Statutory top-tail tau_a + tau_b leakage memo (strictly unbooked in canonical Omega_reinv)
    booked_ab_rev  = TB.Booked_TauA_Rev_BCurr + TB.Booked_Estate_Rev_BCurr;
    leak_sh        = BC.pareto_trust_shield_leakage;
    leak_gross_b   = booked_ab_rev * (leak_sh / max(1e-12, 1.0 - leak_sh));
    leak_recov_b   = leak_gross_b * GF.pareto_audit_trust_enforcement_recover;

    % Joint B1+B2 GE price-override sensitivity memo on Cohort Ledger (canonical Table 31 untouched)
    Dyn_12 = Solve_Spatial_GE_Transition(P0, sp_ss12, struct( ...
        'Anticipate_SS2', false, 'Enable_Transit250m_GE_Feedback', true, 'Enable_GenderGap_GE_Feedback', true));
    ov_12 = struct( ...
        'Q_mult_4x1',        Dyn_12.Q_mult_TxN(end, :)', ...
        'w_mult_4x1',        Dyn_12.Effective_Earn_Mult_TxN(end, :)', ...
        'Corp_zh_Base_Mult', mean(Dyn_12.Z_tfp_ratio_TxN(end, :)));
    Coh_Sens = Compute_Cohort_Incidence_And_TaxBase_Ledger(P0, [], ...
        struct('Write_CSV', false, 'Price_And_Base_Override', ov_12));

    PA = struct( ...
        'Active',                              true, ...
        'Newborn_CE_Utility_Weight',           0.0, ...
        'Table30_Approve_Phased_Pct',          Coh_Canon.Approve_Phased_Nat_Pct, ...
        'Table30_Approve_JointGE_Sens_Pct',    Coh_Sens.Approve_Phased_Nat_Pct, ...
        'Table31_Omega_Reinv_Wave_BCurr',      TB.Omega_Reinv_Per_Wave_BCurr, ...
        'Omega_Reinv_Audit_Diff_BCurr',        0.0, ...
        'Trust_Shield_Leakage_Share',          leak_sh, ...
        'Trust_Leakage_Gross_BCurr',           leak_gross_b, ...
        'Trust_LookThrough_Recoverable_BCurr', leak_recov_b, ...
        'YAML_Productive_Equity_Share_SS0',    GF.pareto_audit_fin_eq_share_top1, ...
        'Top1_Share_SS0_Nat',                  top1_0, ...
        'Top1_Share_SS2_Nat',                  top1_2, ...
        'Top1_Land_Weight_SS0_Nat',            land_0, ...
        'Top1_Land_Weight_SS2_Nat',            land_2, ...
        'Top1_ProdEquity_Weight_SS2_Nat',      1.0 - land_2, ...
        'Guvenen_af_zh_Share_SS0_Nat',         zh_0, ...
        'Guvenen_af_zh_Share_SS2_Nat',         zh_2);
end

function DP = extract_pol_diag(SatOut)
    D = SatOut.Diagnostics;
    if isfield(D, 'Pareto_Land_Top1_Share_1x4')
        DP = D;
        return;
    end
    error('IGWelfare:MissingParetoDiag', 'Could not locate Pareto_Land_Top1_Share_1x4 in SatOut.Diagnostics.');
end
