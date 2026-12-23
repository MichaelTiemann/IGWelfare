function Payload = Export_HTML_Explorer_Payload(ProfileList, OutJsonPath)
%% HEADLESS MULTI-PROFILE OBSERVABLE EXPORTER FOR DOCS/ HTML EXPLORERS
% File: src/utils/Export_HTML_Explorer_Payload.m
% Scans solved profile directories (default: NZ_Dunedin1972, NZ_GUiNZ2009, FI_FBC1987),
% computes exact Sankey Fates (18N) & Fiscal (29N) matrices without requiring 'SSankey',
% extracts observable Table 1, Table 19E, Actuarial, & LTFM anchors, and writes
% output/html_explorer_payload.json for scripts/sync_html_explorers.py.

Ensure_Workbench_Initialized;

if nargin < 1 || isempty(ProfileList)
    ProfileList = discover_solved_profiles();
elseif ischar(ProfileList) || isstring(ProfileList)
    ProfileList = cellstr(ProfileList);
end
if nargin < 2 || isempty(OutJsonPath)
    repo_root   = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    OutJsonPath = fullfile(repo_root, 'output', 'html_explorer_payload.json');
end

Payload = struct();
Payload.schema_version = '2.0';
Payload.generated_utc  = datestr(now, 'yyyy-mm-ddTHH:MM:SSZ');
Payload.profile_order  = ProfileList(:)';
Payload.profiles       = struct();

for p_idx = 1:numel(ProfileList)
    prof_id = char(ProfileList{p_idx});
    DS      = Load_Empirical_Profile(prof_id);
    P_mod   = Configure_Model_Params(struct('Profile_Name', prof_id, 'dt', 3));
    SP      = Resolve_Sankey_Priors(DS);
    repo_root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    out_dir   = fullfile(repo_root, 'output', prof_id);
    HT      = Resolve_Profile_Headline_Targets(P_mod, out_dir, struct('PreferDiskSolved', true));
    L_Syn   = Compute_Synergy_And_Mirror_Ledger(P_mod);
    Act_Def = Compute_Actuarial_Ledger([], P_mod, struct('Verbose', false));
    LR_Exp  = Compute_Local_Rates_And_Infra_Dividend_Ledger(P_mod, struct('Write_CSV', false));

    P_Entry = struct();
    P_Entry.profile_id        = prof_id;
    P_Entry.anchor            = DS.Legacy_Alias;
    P_Entry.country_name      = DS.Country_Name;
    P_Entry.country_short     = SP.Country_Short;
    P_Entry.currency_iso      = DS.Monetary.Currency_ISO;
    P_Entry.currency_symbol   = DS.Monetary.Currency_Symbol;
    P_Entry.kcurr             = SP.kCurr;
    P_Entry.bcurr             = SP.BCurr;
    P_Entry.gdp_base_b        = DS.Monetary.GDP_Base_Billions;
    P_Entry.nzd_base_scale    = DS.Monetary.Currency_Base_Scale;
    P_Entry.debt0_pct_gdp     = P_mod.Debt0_PctGDP;
    P_Entry.tau_l_ss0_pct     = 100.0 * P_mod.tau_l_base_ss0;
    P_Entry.pension_label     = SP.Pension_Label;
    P_Entry.tax_labor_label   = SP.Tax_Labor_Label;
    P_Entry.kin_label         = SP.Kin_Network_Label;
    P_Entry.mentoring_label   = SP.Mentoring_Short_Label;
    P_Entry.exit1_label       = SP.Exit1_Short_Label;
    P_Entry.exit4_label       = SP.Exit4_Short_Label;
    P_Entry.cohort_births_k   = SP.Cohort_Births_Thousands;
    P_Entry.adult_stock_m     = SP.Adult_Stock_Millions;

    dom_regs = reshape(DS.Regions(~strcmpi(DS.Regions, 'Abroad')), 1, []);
    P_Entry.dom_regions       = dom_regs;
    P_Entry.pop_weights_4     = reshape(double(P_mod.Pop_Weights_4), 1, 4);
    P_Entry.act_psi_4         = reshape(double(DS.Reg_Table.psi_persist), 1, 4);
    P_Entry.act_w_inv_4       = reshape(double(DS.Reg_Table.act_w_inv), 1, 4);
    P_Entry.act_w_sav_4       = reshape(double(DS.Reg_Table.act_w_sav), 1, 4);
    P_Entry.act_w_gdp_4       = reshape(double(DS.Reg_Table.act_w_gdp), 1, 4);
    P_Entry.act_sav_mult      = DS.Actuarial.Sav_Multiplier;
    P_Entry.act_gdp_mult      = DS.Actuarial.GDP_Wave_Multiplier;
    P_Entry.act_haircut       = DS.Actuarial.Attribution_Haircut;

    % Observable Headline Welfare & Synergy Decomposition (Table 1 & Table 19 / 19E)
    T19     = L_Syn.Table19;
    ss2_nat = double(T19{1:11, 12});
    w_iso_raw = [ss2_nat(1) + ss2_nat(2); ...
                 0.45 * ss2_nat(4) + ss2_nat(5) + ss2_nat(6); ...
                 0.4868 * (HT.SS2_Nat_Total / 20.1871); ...
                 0.55 * ss2_nat(4); ...
                 ss2_nat(9) + ss2_nat(10)];
    iso_target = sum(ss2_nat([1, 2, 4, 5, 6, 9, 10]));
    w_iso_5    = w_iso_raw * (iso_target / max(1e-9, sum(w_iso_raw)));
    syn_target = sum(ss2_nat([3, 7, 8, 11]));

    % Sum regional Annual_dGDP & Annual_TotFisc from Act_Def.Reg.(reg)
    ann_dgdp_nat    = zeros(size(Act_Def.years));
    ann_totfisc_nat = zeros(size(Act_Def.years));
    for r_i = 1:numel(Act_Def.Regions)
        rk_a = Act_Def.Regions{r_i};
        ann_dgdp_nat    = ann_dgdp_nat    + Act_Def.Reg.(rk_a).Annual_dGDP;
        ann_totfisc_nat = ann_totfisc_nat + Act_Def.Reg.(rk_a).Annual_TotFisc;
    end
    yr40_idx     = find(Act_Def.years >= 40, 1, 'first');
    yr40_dGDP    = ann_dgdp_nat(yr40_idx);
    yr60_dGDP    = ann_dgdp_nat(end);
    yr60_totFisc = ann_totfisc_nat(end);

    P_Entry.observables = struct( ...
        'ss1_nat_ce_pct',      HT.SS1_Nat_Total, ...
        'ss2_nat_ce_pct',      HT.SS2_Nat_Total, ...
        'ss1_reg_ce_4',        HT.SS1_Target_Reg, ...
        'ss2_reg_ce_4',        HT.SS2_Target_Reg, ...
        'iso_sum_ce_pp',       iso_target, ...
        'syn_sum_ce_pp',       syn_target, ...
        'abm_w_iso_5',         reshape(w_iso_5, 1, 5), ...
        'act_yr40_dgdp_b',     yr40_dGDP, ...
        'act_yr60_dgdp_b',     yr60_dGDP, ...
        'act_yr60_totfisc_b',  yr60_totFisc, ...
        'req_tax_ss2_pct',     HT.ReqTax_vec(min(6, numel(HT.ReqTax_vec))));

    i23_lr = LR_Exp.Idx_2023;
    i26_lr = LR_Exp.Idx_2026;
    i30_lr = LR_Exp.Idx_Yr30_PostLaunch;
    i60_lr = LR_Exp.Idx_Yr60_PostLaunch;
    P_Entry.local_rates = struct( ...
        'local_tax_label',              LR_Exp.Local_Tax_Label, ...
        'local_mandate_label',          LR_Exp.Local_Mandate_Label, ...
        'local_hc_mandate_share',       LR_Exp.Local_HumanCap_Mandate_Share, ...
        'local_s4b_mandate_share',      LR_Exp.Local_Sector4B_Mandate_Share, ...
        'local_ownrev_2026_bcurr',      LR_Exp.SS0.Local_Rates_Bill_BCurr_t(i26_lr), ...
        'local_ownrev_yr30_ss0_bcurr',  LR_Exp.SS0.Local_Rates_Bill_BCurr_t(i30_lr), ...
        'local_ownrev_yr30_ref_bcurr',  LR_Exp.Reform.Local_Rates_Bill_BCurr_t(i30_lr), ...
        'backlog_2023_pct',             LR_Exp.SS0.Backlog_Pct_t(i23_lr), ...
        'backlog_2026_pct',             LR_Exp.SS0.Backlog_Pct_t(i26_lr), ...
        'backlog_2056_ss0_pct',         LR_Exp.SS0.Backlog_Pct_t(i30_lr), ...
        'backlog_2056_ref_pct',         LR_Exp.Reform.Backlog_Pct_t(i30_lr), ...
        'rates_hh_2023_nat_curr',       LR_Exp.Rates_Per_HH_SS0_Nat_t(i23_lr), ...
        'rates_hh_2026_nat_curr',       LR_Exp.Rates_Per_HH_SS0_Nat_t(i26_lr), ...
        'rates_hh_2056_ss0_nat_curr',   LR_Exp.Rates_Per_HH_SS0_Nat_t(i30_lr), ...
        'rates_hh_2056_ref_nat_curr',   LR_Exp.Rates_Per_HH_Reform_Nat_t(i30_lr), ...
        'yr30_div_nat_curr_per_hh',     LR_Exp.Yr30_Dividend_Per_HH_Nat_Curr, ...
        'yr60_div_nat_curr_per_hh',     LR_Exp.Yr60_Dividend_Per_HH_Nat_Curr, ...
        'yr30_div_rural_curr_per_hh',   LR_Exp.Yr30_Dividend_Per_HH_Rural_Curr, ...
        'yr30_div_urban_curr_per_hh',   LR_Exp.Yr30_Dividend_Per_HH_Urban_Curr, ...
        'pv2_60yr_div_nat_curr_per_hh', LR_Exp.PV2_Dividend_Per_HH_Nat_Curr, ...
        'pv2_60yr_div_report6',         reshape(LR_Exp.PV2_Dividend_Per_HH_Report6_1x6, 1, 6), ...
        'ss0_decade_esc_pct',           LR_Exp.SS0_Decade_Escalation_Pct, ...
        'ref_decade_esc_pct',           LR_Exp.Reform_Decade_Escalation_Pct, ...
        'uagc_q1_2026_pct_ahc',         LR_Exp.UAGC_Regressive_Burden_SS0_PctAHC_Nat_t(i26_lr), ...
        'uagc_q1_2056_ss0_pct_ahc',     LR_Exp.UAGC_Regressive_Burden_SS0_PctAHC_Nat_t(i30_lr), ...
        'uagc_q1_2056_ref_pct_ahc',     LR_Exp.UAGC_Regressive_Burden_Reform_PctAHC_Nat_t(i30_lr));

    % Build 6-Region Sankey Fates (18N) & Fiscal (29N) if Table14/15 CSVs exist in out_dir
    if has_all_sankey_csvs(out_dir, dom_regs)
        [P_Entry.fates, P_Entry.fiscal, P_Entry.table14_raw, P_Entry.table15_raw] = ...
            export_profile_sankey_from_csvs(DS, P_mod, SP, out_dir);
    end

    Payload.profiles.(safe_fname(prof_id)) = P_Entry;
end

json_txt = jsonencode(Payload);
fid = fopen(OutJsonPath, 'wb');
fwrite(fid, json_txt, 'char');
fclose(fid);
fprintf('  -> Exported multi-profile HTML explorer payload (%d profiles) to: %s\n', ...
    numel(ProfileList), OutJsonPath);
end

function profs = discover_solved_profiles()
candidates = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987', 'SE_SCB1987'};
profs = {};
for k = 1:numel(candidates)
    repo_root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    od = fullfile(repo_root, 'output', candidates{k});
    if isfolder(od) && (~isempty(dir(fullfile(od, '*.csv'))) || exist(fullfile(od, 'IGW_Spatial_Complete_Results.mat'), 'file') == 2)
        profs{end+1} = candidates{k}; %#ok<AGROW>
    end
end
if isempty(profs)
    profs = {'NZ_Dunedin1972'};
end
end

function ok = has_all_sankey_csvs(out_dir, dom_regs)
target_reg = [{'National'}, fliplr(dom_regs), {'Urban'}];
ok = true;
for r_i = 1:numel(target_reg)
    rg = target_reg{r_i};
    has14 = ~isempty(dir(fullfile(out_dir, sprintf('Table14_5Phase_FiscalLedger_6Gate_Decomp_%s*.csv', rg)))) || ...
            ~isempty(dir(fullfile(out_dir, sprintf('Table14_4Phase_FiscalLedger_6Gate_Decomp_%s*.csv', rg)))) || ...
            ~isempty(dir(fullfile(out_dir, sprintf('Table14_FiscalLedger_6Gate_Decomp_%s*.csv', rg))));
    has15 = ~isempty(dir(fullfile(out_dir, sprintf('Table15_5Phase_ChildFates_5Stage_Decomp_%s*.csv', rg)))) || ...
            ~isempty(dir(fullfile(out_dir, sprintf('Table15_4Phase_ChildFates_5Stage_Decomp_%s*.csv', rg)))) || ...
            ~isempty(dir(fullfile(out_dir, sprintf('Table15_ChildFates_5Stage_Decomp_%s*.csv', rg))));
    if ~has14 || ~has15
        ok = false;
        return;
    end
end
end

function [FatesOut, FiscalOut, T14Raw, T15Raw] = export_profile_sankey_from_csvs(DS, P_mod, SP, out_dir)
dom_regs   = reshape(DS.Regions(~strcmpi(DS.Regions, 'Abroad')), 1, []);
target_reg = [{'National'}, fliplr(dom_regs), {'Urban'}];
FatesOut   = struct();
FiscalOut  = struct();
T14Raw     = struct();
T15Raw     = struct();

for r_i = 1:numel(target_reg)
    rg = target_reg{r_i};
    rk = safe_fname(rg);
    [FatesOut.(rk), FiscalOut.(rk), t14_str, t15_str] = ...
        reconstruct_region_sankey_from_csv(rg, DS, P_mod, SP, out_dir);
    T14Raw.(rk) = t14_str;
    T15Raw.(rk) = t15_str;
end
end

function [F_Reg, M_Reg, t14_str, t15_str] = reconstruct_region_sankey_from_csv(rg, DS, P_mod, SP, out_dir)
f14 = find_prefer_4phase_csv(out_dir, 'Table14_4Phase_FiscalLedger_6Gate_Decomp_', 'Table14_FiscalLedger_6Gate_Decomp_', rg);
f15 = find_prefer_4phase_csv(out_dir, 'Table15_4Phase_ChildFates_5Stage_Decomp_', 'Table15_ChildFates_5Stage_Decomp_', rg);
t14_str = fileread(f14);
t15_str = fileread(f15);
S14 = Read_IGW_CSV(f14);
S15 = Read_IGW_CSV(f15);

dom_regs = reshape(DS.Regions(~strcmpi(DS.Regions, 'Abroad')), 1, []);
all_w    = P_mod.Pop_Weights_4(:) / sum(P_mod.Pop_Weights_4);
q_t0_vec = SP.Q_T0_Vec(:)';
q_09_vec = SP.Q_T2009_Vec(:)';
if strcmpi(rg, 'National')
    reg_sh  = 1.0; reg_tag = SP.Country_Short;
    q_ss0   = sum(all_w' .* cellfun(@(r) P_mod.Q_reg_base.(['HH_', r]), dom_regs));
    q_t0    = sum(all_w' .* q_t0_vec(1:numel(dom_regs)));
    q_t2009 = sum(all_w' .* q_09_vec(1:numel(dom_regs)));
elseif strcmpi(rg, 'Urban')
    reg_sh  = sum(all_w(2:end)); reg_tag = 'Urban';
    q_ss0   = sum((all_w(2:end)' / reg_sh) .* cellfun(@(r) P_mod.Q_reg_base.(['HH_', r]), dom_regs(2:end)));
    q_t0    = sum((all_w(2:end)' / reg_sh) .* q_t0_vec(2:numel(dom_regs)));
    q_t2009 = sum((all_w(2:end)' / reg_sh) .* q_09_vec(2:numel(dom_regs)));
else
    idx_r   = find(strcmpi(dom_regs, rg), 1);
    reg_sh  = all_w(idx_r); reg_tag = rg;
    q_ss0   = P_mod.Q_reg_base.(['HH_', dom_regs{idx_r}]);
    q_t0    = q_t0_vec(idx_r);
    q_t2009 = q_09_vec(idx_r);
end

has_t0_col    = isfield(S15, 'T0_Pop_Pct');
has_t2009_col = isfield(S15, 'T2009_Pop_Pct');
if has_t0_col && has_t2009_col
    phases = {'T0', 'T2009', 'SS0', 'SS1', 'SS2'};
    q_vals = [q_t0, q_t2009, q_ss0, q_ss0 * 0.955, q_ss0 * 0.930];
elseif has_t0_col
    phases = {'T0', 'SS0', 'SS1', 'SS2'};
    q_vals = [q_t0, q_ss0, q_ss0 * 0.955, q_ss0 * 0.930];
else
    phases = {'SS0', 'SS1', 'SS2'};
    q_vals = [q_ss0, q_ss0 * 0.955, q_ss0 * 0.930];
end
F_Reg  = struct();
M_Reg  = struct();

for p = 1:numel(phases)
    ph   = phases{p};
    p18  = double(S15.([ph, '_Pop_Pct'])(:));
    p29  = double(S14.([ph, '_Pop_Pct'])(:));
    fl_col = [ph, '_CohortFlow_', SP.kCurr];
    if ~isfield(S14, fl_col)
        if isfield(S14, [ph, '_CohortFlow_kNZD']), fl_col = [ph, '_CohortFlow_kNZD'];
        elseif isfield(S14, [ph, '_CohortFlow_kEUR']), fl_col = [ph, '_CohortFlow_kEUR']; end
    end
    fl29 = double(S14.(fl_col)(:));

    is_t0    = strcmp(ph, 'T0');
    is_t2009 = strcmp(ph, 'T2009');
    is_ref   = strcmp(ph, 'SS1') || strcmp(ph, 'SS2');
    K12 = [0.85, 0.15, 0.00; 0.55, 0.35, 0.10; 0.05, 0.60, 0.35];
    if is_ref, K12 = [0.40, 0.58, 0.02; 0.22, 0.62, 0.16; 0.02, 0.54, 0.44]; end
    if is_t0
        K23 = 0.15 * SP.P_Unemp_T0 + 0.85 * SP.P_Stabl_T0;
    elseif is_t2009
        K23 = 0.20 * SP.P_Unemp_T2009 + 0.80 * SP.P_Stabl_T2009;
    else
        K23 = 0.25 * (is_ref * SP.P_Unemp_Ref + (~is_ref) * SP.P_Unemp_SS0) ...
            + 0.75 * (is_ref * SP.P_Stabl_Ref + (~is_ref) * SP.P_Stabl_SS0);
    end
    K34 = [0.64, 0.34, 0.02; 0.16, 0.73, 0.11; 0.03, 0.57, 0.40];
    if is_ref, K34 = [0.14, 0.71, 0.15; 0.02, 0.66, 0.32; 0.01, 0.42, 0.57]; end
    K45 = [0.09, 0.165, 0.26, 0.385, 0.08, 0.02; 0.004, 0.024, 0.08, 0.065, 0.747, 0.08; 0.0, 0.008, 0.0, 0.0, 0.852, 0.14];

    F12 = ipf_biproportional(K12, p18(1:3),   p18(4:6));
    F23 = ipf_biproportional(K23, p18(4:6),   p18(7:9));
    F34 = ipf_biproportional(K34, p18(7:9),   p18(10:12));
    p_s5_vis = p18(13:18);
    ex1_fl   = (p_s5_vis(1) < 0.50);
    if ex1_fl, p_s5_vis(1) = 0.50; end
    F45 = ipf_biproportional(K45, p18(10:12) * (sum(p_s5_vis) / max(1e-6, sum(p18(10:12)))), p_s5_vis);

    F_Reg.(ph) = struct('pop18', round(p18', 2), 'F12', round(F12, 4), 'F23', round(F23, 4), ...
        'F34', round(F34, 4), 'F45', round(F45, 4), 'meanQ', round(q_vals(p), 2), 'exit1Floored', ex1_fl);

    % Backward-conserving 6-Gate Fiscal matrices: row sums of M_{g,g+1} == col targets of M_{g-1,g}
    ex_pop4 = [0.141*p29(17)+0.004*p29(18), 0.258*p29(17)+0.024*p29(18), ...
               0.260*p29(17)+0.080*p29(18), 0.385*p29(17)+0.065*p29(18)];
    K_M56 = [1.0, 0.85, 0.80, 0.85, 0.25, 0.08, 0.06, 0.0; ...
             0.02, 0.15, 0.20, 0.15, 0.45, 0.35, 0.40, 0.0; ...
             0.0,  0.0,  0.0,  0.0,  0.10, 0.15, 0.10, 0.0; ...
             0.0,  0.0,  0.0,  0.0,  0.20, 0.42, 0.44, 0.0; ...
             0.0,  0.0,  0.0,  0.0,  0.0,  0.0,  0.0,  1.0];
    s6_tot = fl29(22:29);
    s5_raw = max(0.05, fl29(17:21));
    s5_sc  = s5_raw * (sum(s6_tot) / sum(s5_raw));
    M56    = ipf_biproportional(K_M56, s5_sc, s6_tot);
    M56(5, :) = 0; M56(:, 8) = 0; M56(5, 8) = s6_tot(8);

    PRet  = SP.(['P_Ret_', ph]);
    K_M45 = [PRet, [0.03; 0.07; 0.13]];
    s5_in = sum(M56, 2);
    s4_sc = max(0.05, fl29(14:16)) * (sum(s5_in) / max(1e-6, sum(fl29(14:16))));
    M45   = ipf_biproportional(K_M45, s4_sc, s5_in);

    s4_in = sum(M45, 2);
    s3_sc = max(0.05, fl29(9:13)) * (sum(s4_in) / max(1e-6, sum(fl29(9:13))));
    K_M34 = [0.80, 0.20, 0.0; 0.65, 0.32, 0.03; 0.20, 0.68, 0.12; 0.02, 0.42, 0.56; 0.12, 0.58, 0.30];
    M34   = ipf_biproportional(K_M34, s3_sc, s4_in);

    s3_in = sum(M34, 2);
    s2_sc = max(0.05, fl29(5:8)) * (sum(s3_in) / max(1e-6, sum(fl29(5:8))));
    K_M23 = [0.52, 0.18, 0.20, 0.04, 0.06; 0.08, 0.05, 0.34, 0.33, 0.20; 0.02, 0.02, 0.22, 0.48, 0.26; 0.01, 0.01, 0.12, 0.18, 0.68];
    M23   = ipf_biproportional(K_M23, s2_sc, s3_in);

    s2_in = sum(M23, 2);
    s1_sc = max(0.05, fl29(1:4)) * (sum(s2_in) / max(1e-6, sum(fl29(1:4))));
    K_M12 = [0.75, 0.25, 0.0, 0.0; 0.55, 0.35, 0.10, 0.0; 0.10, 0.48, 0.42, 0.0; 0.0, 0.0, 0.0, 1.0];
    M12   = ipf_biproportional(K_M12, s1_sc, s2_in);

    bad_ad  = sum(fl29([22, 23, 25, 26]));
    good_ad = sum(fl29([27, 28]));
    M_Reg.(ph) = struct('pop29', round(p29', 2), 'flow29', round(fl29', 2), ...
        'exitPop4', round(ex_pop4, 2), 'regShare', round(reg_sh, 4), 'regTag', reg_tag, ...
        'badAdult', round(bad_ad, 2), 'goodAdult', round(good_ad, 2), 'netFisc', round(good_ad - bad_ad, 2), ...
        'M12', round(M12, 4), 'M23', round(M23, 4), 'M34', round(M34, 4), 'M45', round(M45, 4), 'M56', round(M56, 4));
end
end

function M = ipf_biproportional(K, r_tgt, c_tgt)
r_tgt = max(0, r_tgt(:)); c_tgt = max(0, c_tgt(:));
M = max(0, K) + 1e-9;
for it = 1:60
    rs = sum(M, 2); M = M .* (r_tgt ./ max(1e-12, rs));
    cs = sum(M, 1); M = M .* (c_tgt' ./ max(1e-12, cs));
end
M(M < 0.05) = 0;
end

function fpath = find_profile_csv(out_dir, stem)
exact = fullfile(out_dir, [stem, '.csv']);
if exist(exact, 'file') == 2
    fpath = exact;
    return;
end
d = dir(fullfile(out_dir, [stem, '*.csv']));
if isempty(d)
    error('IGWelfare:MissingSankeyCSV', 'Could not find %s*.csv in %s', stem, out_dir);
end
fpath = fullfile(out_dir, d(1).name);
end

function fn = safe_fname(s)
fn = regexprep(char(s), '[^A-Za-z0-9_]', '_');
if isempty(fn) || (fn(1) >= '0' && fn(1) <= '9')
    fn = ['F_', fn];
end


end

function fpath = find_prefer_4phase_csv(out_dir, stem4, stem3, rg)
stem5 = strrep(stem4, '_4Phase_', '_5Phase_');
cand5 = fullfile(out_dir, sprintf('%s%s.csv', stem5, rg));
cand4 = fullfile(out_dir, sprintf('%s%s.csv', stem4, rg));
if exist(cand5, 'file') == 2
    fpath = cand5;
elseif exist(cand4, 'file') == 2
    fpath = cand4;
else
    fpath = find_profile_csv(out_dir, sprintf('%s%s', stem3, rg));
end
end
