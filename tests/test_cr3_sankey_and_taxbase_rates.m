function test_cr3_sankey_and_taxbase_rates()
%% TEST_CR3_SANKEY_AND_TAXBASE_RATES
% Wave CR3 Verification Suite:
%   1. Compute_Cohort_Incidence_And_TaxBase_Ledger: Crown vs. Local Council Rates decomposition,
%      1e-12 invariance of Table 31 lines 1..12 & Omega_reinv, and exact 5reg <-> 4reg commutation.
%   2. getFiscalRibbonNarratives: Exact Gate-6 NODE_22..29 indexing (NODE_24 = Exit 3, NODE_25 = Exit 4,
%      NODE_26 = Sector 4B Trunks/Infra/Pension, NODE_27 = GST/VAT + Local Rates/LVT, NODE_28 = PAYE/Muni)
%      and jurisdiction-symmetric vertical fiscal mismatch (96% S4B NZ vs 58% HC FI).
%   3. Consolidated General-Government vs. Crown-Only Fiscal Sankey (Plot_ChildFiscal_SSankey) & Table 14 29-Node Parity.
%   4. Plot_LocalRates_And_InfraDividend headless 4-panel dashboard & synced HTML5 explorer verification.

repo_root = fileparts(fileparts(mfilename('fullpath')));
addpath(repo_root);
setup_igw_paths;
old_vis = get(0, 'DefaultFigureVisible');
set(0, 'DefaultFigureVisible', 'off');

tmp_out = tempname();
mkdir(tmp_out);
cleanup_cr3 = onCleanup(@() local_cleanup_cr3(tmp_out, old_vis)); %#ok<NASGU>

fprintf('Running Wave CR3 Sankey, TaxBase Incidence & HTML5 Explorer Parity Tests...\n');

%% 1. TAXBASE INCIDENCE & 5REG <-> 4REG CROWN-LOCAL DECOMPOSITION PARITY
profs_test = {'NZ_Dunedin1972', 'FI_FBC1987'};
for k_p = 1:numel(profs_test)
    pid = profs_test{k_p};
    P4  = Configure_Model_Params(struct('Profile_Name', pid, 'Spatial_Mode', '4reg', 'dt', 3));
    P5  = Configure_Model_Params(struct('Profile_Name', pid, 'Spatial_Mode', '5reg', 'dt', 3));

    C4  = Compute_Cohort_Incidence_And_TaxBase_Ledger(P4, [], struct('Write_CSV', true,  'OutputDir', tmp_out));
    C5  = Compute_Cohort_Incidence_And_TaxBase_Ledger(P5, [], struct('Write_CSV', false));

    TB4 = C4.TaxBase_Audit;
    LRA4= C4.LocalRates_Audit;
    LRA5= C5.LocalRates_Audit;

    % Exact post-cap tau_a decomposition into Local Property Rates Share + Incremental Crown Share:
    assert(abs((TB4.Booked_LocalProp_TauA_Share_BCurr + TB4.Booked_CrownInc_TauA_Share_BCurr) - TB4.Booked_TauA_Rev_BCurr) < 1e-12, ...
        sprintf('[%s] Booked_TauA Crown + Local shares do not sum to Booked_TauA_Rev_BCurr.', pid));
    assert(abs(TB4.Omega_Reinv_Per_Wave_BCurr - 0.50 * 3.0 * TB4.Verified_Net_Fiscal_Balance_B) < 1e-12, ...
        sprintf('[%s] Omega_Reinv 50%% 3-yr wave identity drifted.', pid));
    assert(height(C4.Table31) == 18, sprintf('[%s] Expected 18 lines in Table 31 (12 core + 6 Crown-Local MEMO).', pid));
    assert(width(C5.Table30) == 8 + 5, sprintf('[%s] Expected 13 columns in 5-region Table 30.', pid));

    % Exact 5reg <-> 4reg commutation on Report6 60-Yr PV Dividend & National Own-Source Revenue:
    assert(abs(LRA5.Local_OwnRev_2026_BCurr - LRA4.Local_OwnRev_2026_BCurr) < 1e-10, ...
        sprintf('[%s] 5reg vs 4reg Local_OwnRev_2026_BCurr mismatch.', pid));
    assert(max(abs(LRA5.PV2_60Yr_Dividend_Report6_1x6 - LRA4.PV2_60Yr_Dividend_Report6_1x6)) < 1e-10, ...
        sprintf('[%s] 5reg vs 4reg Report6 60-Yr PV Dividend commutation failed.', pid));
    assert(LRA5.Yr30_Dividend_Per_HH_Nat_Curr > 0 && LRA5.UAGC_Q1_Burden_Reform_2056_PctAHC < LRA5.UAGC_Q1_Burden_SS0_2056_PctAHC, ...
        sprintf('[%s] Expected positive Yr30 Rates Dividend and compressed Q1 UAGC burden.', pid));
end

% Verify NZ (~96% S4B / ~4% HC) vs FI (~42% S4B / ~58% HC) vertical fiscal mandate contrast:
C_NZ = Compute_Cohort_Incidence_And_TaxBase_Ledger('NZ_Dunedin1972', [], struct('Write_CSV', false));
C_FI = Compute_Cohort_Incidence_And_TaxBase_Ledger('FI_FBC1987',     [], struct('Write_CSV', false));
assert(C_NZ.LocalRates_Audit.Local_Sector4B_Mandate_Share > 0.90 && C_FI.LocalRates_Audit.Local_HumanCap_Mandate_Share > 0.50, ...
    'Vertical fiscal mandate contrast (NZ >90% S4B vs FI >50% HC) failed.');

%% 2. SANKEY RIBBON & NODE NARRATIVES (NZ VS FI VERTICAL MISMATCH & EXACT GATE-6 INDEXING)
nm_nz = getFiscalRibbonNarratives('SS1', 'NZ_Dunedin1972');
nm_fi = getFiscalRibbonNarratives('SS1', 'FI_FBC1987');
for idx_g6 = 22:29
    k_str = sprintf('NODE_%d', idx_g6);
    assert(nm_nz.isKey(k_str) && nm_fi.isKey(k_str), sprintf('Missing %s in getFiscalRibbonNarratives.', k_str));
end
assert(~isempty(strfind(nm_nz('NODE_24'), 'Exit 3')) && ~isempty(strfind(nm_nz('NODE_25'), 'Exit 4')), ...
    'Gate-6 NODE_24 / NODE_25 Exit 3/4 ordering mismatch.');
assert(~isempty(strfind(nm_nz('NODE_26'), '96% Sector 4B')) && ~isempty(strfind(nm_nz('NODE_27'), 'Rates')), ...
    'NZ NODE_26 / NODE_27 missing 96% Sector 4B or Council Rates attribution.');
assert(~isempty(strfind(nm_fi('NODE_6'), '58%')) && ~isempty(strfind(nm_fi('NODE_26'), 'kEUR')), ...
    'FI NODE_6 / NODE_26 missing 58% municipal HC mandate or kEUR localization.');

%% 3. CONSOLIDATED GENERAL-GOV VS. CROWN-ONLY SANKEY PANEL & TABLE 14 29-NODE INVARIANCE
DS_nz = Load_Empirical_Profile('NZ_Dunedin1972', '4reg');
SP_nz = Resolve_Sankey_Priors(DS_nz);
P_sk  = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'Spatial_Mode', '4reg', 'dt', 3));
n_a1 = 61; n_h = 7; n_z1 = 7; J_sk = P_sk.J;
a_v  = 25.0 * (linspace(0.0, 1.0, n_a1)' .^ 3.0);
h_v  = exp(linspace(-0.55, 0.65, n_h)');
z_v  = exp(linspace(-0.60, 0.60, n_z1)');
l_v  = linspace(0.25, 1.0, 5)';
Ih_v = linspace(0.0, 0.25, 4)';
ic_v = linspace(0.0, 0.45, 5)';

Dist_S = struct(); Pol_S = struct(); n_d = struct(); n_a = struct(); n_z = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct();
% Realistic log-normal wealth & skill density on cubic a_v grid (median a ~ 1.4, ~22-28% SS0 struggling):
da_v   = [a_v(2) - a_v(1); diff(a_v)];
w_a_sk = exp(-((log(a_v + 0.18) - log(1.45)) ./ 0.85) .^ 2) .* da_v;
raw_d  = w_a_sk .* reshape(exp(-(((1:n_h) - 4.8).^2)/2.6), [1, n_h]) ...
       .* reshape(exp(-(((1:n_z1) - 4.2).^2)/3.2), [1, 1, n_z1]) .* ones(1, 1, 1, J_sk);
raw_d  = raw_d / sum(raw_d(:));
pol_4d = ones(3, n_a1, n_h, n_z1, J_sk);
pol_4d(1, :, :, :, :) = 4;
pol_4d(2, :, :, :, :) = 2;
m_ic0_sk = (a_v < 0.18);
pol_4d(3, m_ic0_sk,  :, :, :) = 1;
pol_4d(3, ~m_ic0_sk, :, :, :) = 3;

for r_i = 1:4
    hk = ['HH_', P_sk.Regions{r_i}];
    Dist_S.(hk) = raw_d;
    Pol_S.(hk)  = pol_4d;
    n_d.(hk)    = [5, 4, 5];
    n_a.(hk)    = [n_a1, n_h];
    n_z.(hk)    = n_z1;
    d_grid.(hk) = [l_v; Ih_v; ic_v];
    a_grid.(hk) = [a_v; h_v];
    z_grid.(hk) = z_v;
end

% Exercise Plot_ChildFiscal_SSankey directly via WorkspaceSnap in both Consolidated & CrownOnly scopes:
WorkspaceSnap = struct( ...
    'StationaryDist',     Dist_S, 'Policy',     Pol_S, 'Params',     P_sk, ...
    'StatDist_SS0',       Dist_S, 'StationaryDist_SS0', Dist_S, 'Policy_SS0', Pol_S, 'Params_SS0', P_sk, ...
    'StatDist_SS1',       Dist_S, 'StationaryDist_SS1', Dist_S, 'Policy_SS1', Pol_S, 'Params_SS1', P_sk, ...
    'StatDist_SS2',       Dist_S, 'StationaryDist_SS2', Dist_S, 'Policy_SS2', Pol_S, 'Params_SS2', P_sk);
Profile_Name    = 'NZ_Dunedin1972';
Target_Regions  = {'National', 'Rural'};
Active_Phases   = {'SS0', 'SS1', 'SS2'};
OutputDir       = fullfile(tmp_out, 'NZ_Dunedin1972');
if ~isfolder(OutputDir), mkdir(OutputDir); end

Sankey_Panel_Cache('clear');
Fiscal_Gov_Scope = 'Consolidated';
Plot_ChildFiscal_SSankey;
FL_Con = FiscalLedger;

Fiscal_Gov_Scope = 'CrownOnly';
Plot_ChildFiscal_SSankey;
FL_Crn = FiscalLedger;

lco_con = FL_Con.National.SS2.Local_Council_Overlay;
lco_crn = FL_Crn.National.SS2.Local_Council_Overlay;
assert(abs(lco_con.Consolidated_Net_Fiscal_kCurr - lco_crn.Consolidated_Net_Fiscal_kCurr) < 1e-12, ...
    'Consolidated_Net_Fiscal_kCurr benchmark drifted under CrownOnly toggle.');
assert(abs(FL_Crn.National.SS2.Net_Fiscal_Balance_kNZD(1) - lco_con.CrownOnly_Net_Fiscal_kCurr) < 1e-12, ...
    'CrownOnly panel Net_Fiscal_Balance_kNZD did not match CrownOnly_Net_Fiscal_kCurr.');
assert(FL_Crn.National.SS2.S6_Fiscal_kNZD(5) < FL_Con.National.SS2.S6_Fiscal_kNZD(5) && ...
       FL_Crn.National.SS2.S6_Fiscal_kNZD(6) < FL_Con.National.SS2.S6_Fiscal_kNZD(6), ...
    'CrownOnly scope failed to strip Local Sector 4B trunks (Node 26) and Local Property Rates (Node 27).');
assert(height(FL_Con.National.Table14_Decomp) == 29, 'Table 14 must preserve exact 29 canonical nodes.');
ss0_strug_pct = FL_Con.National.Table14_Decomp.SS0_Pop_Pct(14);
assert(ss0_strug_pct > 5.0 && ss0_strug_pct < 40.0, ...
    sprintf('Synthetic SS0 Gate-4 Struggling share out of realistic bounds: %.2f%%.', ss0_strug_pct));

%% 4. PLOT_LOCALRATES_AND_INFRADIVIDEND & SYNCED HTML5 EXPLORERS
Out_Plt = Plot_LocalRates_And_InfraDividend( ...
    Configure_Model_Params(struct('Profile_Name', 'FI_FBC1987', 'Spatial_Mode', '5reg', 'dt', 3)), ...
    struct('Write_CSV', true, 'OutputDir', tmp_out));
assert(isfile(Out_Plt.FigurePath), 'Plot_LocalRates_And_InfraDividend failed to export FI 5reg PNG.');

sk_html = fileread(fullfile(repo_root, 'docs', 'igwelfare_sankey_explorer.html'));
pm_html = fileread(fullfile(repo_root, 'docs', 'igwelfare_policy_mirage_explorer.html'));
ch_html = fileread(fullfile(repo_root, 'docs', 'igwelfare_clearinghouse_explorer.html'));
assert(~isempty(strfind(sk_html, 'govScopeSankeyBtns')) && ~isempty(strfind(sk_html, 'localRatesSankeyStrip')), ...
    'Sankey HTML explorer missing Wave CR3 Gov Scope or Local Rates strip.');
assert(~isempty(strfind(pm_html, 'localRatesMirageStrip')), 'Policy Mirage HTML explorer missing localRatesMirageStrip.');
assert(~isempty(strfind(ch_html, 'chLocalRatesStrip')),     'Clearinghouse HTML explorer missing chLocalRatesStrip.');

fprintf('  [PASS] test_cr3_sankey_and_taxbase_rates: Crown-Local TaxBase, 29-Node Sankey, 4-Panel Plot & 3 HTML5 Explorers verified.\n');
end

function local_cleanup_cr3(d, old_v)
set(0, 'DefaultFigureVisible', old_v);
if isfolder(d), rmdir(d, 's'); end
end
