function T_Prot = Build_Multiphase_2050_Protocol_Table(Phase_Ledgers, Phase_Codes, Target_Region, DS_in)
%% BUILD_MULTIPHASE_2050_PROTOCOL_TABLE
% Profile-currency-aware 2050 Sovereign Debt-Sinking & Reinvestment Protocol Ledger.
if nargin < 4 || isempty(DS_in)
    SP = Resolve_Sankey_Priors('NZ_Dunedin1972');
else
    SP = Resolve_Sankey_Priors(DS_in);
end
k_tag = SP.kCurr;
m_tag = SP.MCurr;
c_k   = SP.Cohort_Births_Thousands;

N_p   = numel(Phase_Ledgers);
L_ref = Phase_Ledgers{1};

T_Prot = table([L_ref.Net_Fiscal_Balance_kNZD(1); L_ref.Net_Fiscal_Balance_kNZD(2)], ...
    'RowNames', {'Gate5_CareerSorting_J8_11', 'Gate6_AdultFiscalLedger_J10_16'}, ...
    'VariableNames', {sprintf('Baseline_%s_%s', Phase_Codes{1}, k_tag)});

for p = 2:N_p
    Lp   = Phase_Ledgers{p};
    code = Phase_Codes{p};
    Omega_1 = max(0, Lp.Net_Fiscal_Balance_kNZD(1) - L_ref.Net_Fiscal_Balance_kNZD(1));
    Omega_2 = max(0, Lp.Net_Fiscal_Balance_kNZD(2) - L_ref.Net_Fiscal_Balance_kNZD(2));

    T_Prot.(sprintf('Reform_%s_%s', code, k_tag))             = [Lp.Net_Fiscal_Balance_kNZD(1); Lp.Net_Fiscal_Balance_kNZD(2)];
    T_Prot.(sprintf('Gain_Omega_%s_%s', code, k_tag))         = [Omega_1; Omega_2];
    T_Prot.(sprintf('DebtSinking_50Pct_%s_%s', code, k_tag))  = [Lp.SinkingFund_50Pct_kNZD(1); Lp.SinkingFund_50Pct_kNZD(2)];
    T_Prot.(sprintf('ReinvestPool_50Pct_%s_%s', code, k_tag)) = [Lp.ReinvestmentPool_50Pct_kNZD(1); Lp.ReinvestmentPool_50Pct_kNZD(2)];
    T_Prot.(sprintf('DebtIntSaved_2050_%s_%s', code, k_tag))  = [Lp.Annual_DebtService_Saving_kNZD(1); Lp.Annual_DebtService_Saving_kNZD(2)];
    T_Prot.(sprintf('InfraYieldDiv_2050_%s_%s', code, k_tag)) = [Lp.Public_Infra_Yield_Dividend_kNZD(1); Lp.Public_Infra_Yield_Dividend_kNZD(2)];
end

fprintf('\n=========================================================================================================\n');
fprintf('SECTION 5 PROTOCOL: MULTIPHASE 2050 SOVEREIGN DEBT-SINKING & REINVESTMENT LEDGER (%s — %s)\n', Target_Region, SP.Currency_ISO);
fprintf('=========================================================================================================\n');
disp(T_Prot);
for p = 2:N_p
    Lp_i = Phase_Ledgers{p};
    fprintf('  [%s] Cumulative 2050 Sovereign Debt Reduction (per %.0fk cohort): %.1f %s | Reinvest Pool: %.1f %s\n', ...
        Phase_Codes{p}, c_k, Lp_i.Cum_2050_DebtReduction_MNZD, m_tag, ...
        Lp_i.Cum_2050_ReinvestPool_MNZD, m_tag);
    if isfield(Lp_i, 'Local_Council_Overlay')
        lco = Lp_i.Local_Council_Overlay;
        fprintf('       -> GenGov Split: Consolidated %+.2f %s/yr vs Crown-Only %+.2f %s/yr | %s Yr30 Dividend: +%.0f %s/yr/HH (%.0f%% S4B / %.0f%% HC)\n', ...
            lco.Consolidated_Net_Fiscal_kCurr, k_tag, lco.CrownOnly_Net_Fiscal_kCurr, k_tag, ...
            lco.Local_Tax_Label, lco.Rates_Dividend_Yr30_CurrPerHH, SP.Currency_ISO, ...
            100 * lco.Local_Sector4B_Mandate_Share, 100 * lco.Local_HumanCap_Mandate_Share);
    end
end
end
