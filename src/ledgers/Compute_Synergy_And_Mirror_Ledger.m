function L = Compute_Synergy_And_Mirror_Ledger(Params, T1_Override, ReformSpecs_Override)
%% PURE 11-LAYER + ARTS/CIVIC CAP SYNERGY ATTRIBUTION & MIRROR INVESTMENT LEDGER
% File: src/ledgers/Compute_Synergy_And_Mirror_Ledger.m
% Pure, headless accounting engine computing:
%   1) Table 19  : 11-Layer Default Constructive Synergy Attribution (7 Isolated + 4 Wedges)
%   2) Table 19E : 15-Layer Extended Attribution adding Document 1E's 4 Arts & Civic Wedge Caps
%                  scaled continuously by civic commitment intensity u_civic >= 0
%   3) Table 20  : Vectorized 0-loop Single-Phase vs. 13-Wave Te Kahui Waka Mirror-Investment,
%                  Remediation, ACC/CBAx Actuarial Valuation, & LTFM Annual Deficit Trajectories.

if nargin < 1 || isempty(Params), Params = struct(); end
if nargin < 2, T1_Override = [];          end
if nargin < 3, ReformSpecs_Override = []; end

if ~isfield(Params, 'Kahui_ECE_13x5') || ~isfield(Params, 'Profile_ID')
    Params = Configure_TimeGrid_Params(Params);
end

% Continuous civic commitment intensity u_civic >= 0 (default 1.0 when Enable_Arts_Civic is true):
if isfield(Params, 'Civic_Commitment_Scale') && ~isempty(Params.Civic_Commitment_Scale)
    u_civic = max(0.0, double(Params.Civic_Commitment_Scale));
elseif isfield(Params, 'Enable_Arts_Civic') && ~isempty(Params.Enable_Arts_Civic)
    u_civic = double(logical(Params.Enable_Arts_Civic));
else
    u_civic = 1.0; % Default ON so Table 19E & Arts-Enabled Cap are available out-of-the-box
end
enable_arts = (u_civic > 1e-6);

% Continuous clean-exergy private fuel-bill dividend cap intensity u_exergy >= 0 (default 1.0):
if isfield(Params, 'Exergy_Commitment_Scale') && ~isempty(Params.Exergy_Commitment_Scale)
    u_exergy = max(0.0, double(Params.Exergy_Commitment_Scale));
elseif isfield(Params, 'Enable_Exergy_Cap') && ~isempty(Params.Enable_Exergy_Cap)
    u_exergy = double(logical(Params.Enable_Exergy_Cap));
else
    u_exergy = 1.0;
end
enable_exergy = (u_exergy > 1e-6);

is_5reg_syn    = isfield(Params, 'N_reg') && Params.N_reg == 5;
if numel(Params.Pop_Weights_4) == 5
    Pop_Weights = Aggregate_Rural_Regions(Params.Pop_Weights_4(:)', Params, 'sum4', 2);
else
    Pop_Weights = Params.Pop_Weights_4(:)';
end
HT_Res         = Resolve_Profile_Headline_Targets(Params, '', struct('T1', T1_Override));
has_t1_stages  = HT_Res.has_t1_stages;
if numel(HT_Res.SS1_Target_Reg) == 5
    SS1_PE_Reg     = Aggregate_Rural_Regions(HT_Res.SS1_PE_Reg(:)',     Params, 'mean4', 2);
    SS1_Target_Reg = Aggregate_Rural_Regions(HT_Res.SS1_Target_Reg(:)', Params, 'mean4', 2);
    SS2_PE_Reg     = Aggregate_Rural_Regions(HT_Res.SS2_PE_Reg(:)',     Params, 'mean4', 2);
    SS2_Target_Reg = Aggregate_Rural_Regions(HT_Res.SS2_Target_Reg(:)', Params, 'mean4', 2);
else
    SS1_PE_Reg     = HT_Res.SS1_PE_Reg(:)';
    SS1_Target_Reg = HT_Res.SS1_Target_Reg(:)';
    SS2_PE_Reg     = HT_Res.SS2_PE_Reg(:)';
    SS2_Target_Reg = HT_Res.SS2_Target_Reg(:)';
end

SS1_Nat_Total = sum(SS1_Target_Reg .* Pop_Weights);
SS2_Nat_Total = sum(SS2_Target_Reg .* Pop_Weights);

if ~isfield(Params, 'Super_Age_SS2') || isempty(Params.Super_Age_SS2)
    sa_ss2 = 64;
else
    sa_ss2 = Params.Super_Age_SS2;
end

psi_ret = 0.850;
if isfield(Params, 'psi_retire_T') && ~isempty(Params.psi_retire_T)
    psi_ret = Params.psi_retire_T;
end
transfer_retire_pp = 0.75 * psi_ret;

if sa_ss2 < 65
    base_tax_chg_pp = -3.50 - transfer_retire_pp + 0.30*(65 - sa_ss2) + 0.085*(65 - sa_ss2)^2;
else
    base_tax_chg_pp = -3.50 - transfer_retire_pp + 0.28*((sa_ss2 - 65)^1.30);
end

if ~isempty(ReformSpecs_Override) && numel(ReformSpecs_Override) >= 2 ...
        && isfield(ReformSpecs_Override(2), 'tau_l_delta') && ~isempty(ReformSpecs_Override(2).tau_l_delta)
    ws_pp = 100.0 * ReformSpecs_Override(2).tau_l_delta;
    if ws_pp > -3.30 && sa_ss2 <= 65
        tax_chg_pp = ws_pp - transfer_retire_pp;
    else
        tax_chg_pp = ws_pp;
    end
elseif isfield(Params, 'tau_l_delta_SS2') && ~isempty(Params.tau_l_delta_SS2)
    ws_pp = 100.0 * Params.tau_l_delta_SS2;
    if ws_pp > -3.30 && sa_ss2 <= 65
        tax_chg_pp = ws_pp - transfer_retire_pp;
    else
        tax_chg_pp = ws_pp;
    end
else
    tax_chg_pp = base_tax_chg_pp;
end
if isfield(Params, 'tau_l_base_ss0') && ~isempty(Params.tau_l_base_ss0)
    tau_l_anchor = Params.tau_l_base_ss0;
elseif isstruct(Params.tau_l)
    tau_l_anchor = Params.tau_l.(['HH_', Params.Regions{1}]);
else
    tau_l_anchor = Params.tau_l;
end
req_tax_pct = 100.0 * tau_l_anchor + tax_chg_pp;
tax_lbl     = Params.Tax_Labor_Label;
pens_lbl    = Params.Pension_Label;

if sa_ss2 < 65
    if tax_chg_pp < -0.05
        l10_label   = sprintf('10. [Isolated] %s Cut (%.2f pp to %.1f%%) & %s Age-%.0f Kuia Dividend Alone', tax_lbl, tax_chg_pp, req_tax_pct, pens_lbl, sa_ss2);
        box25_label = sprintf('Yr 25: Phase 2 (SS2)\n%.2fpp %s Cut + %s Age %.0f', tax_chg_pp, tax_lbl, pens_lbl, sa_ss2);
    else
        l10_label   = sprintf('10. [Isolated] %s Hike (%+.2f pp to %.1f%%) to Fund %s Age-%.0f Alone', tax_lbl, abs(tax_chg_pp), req_tax_pct, pens_lbl, sa_ss2);
        box25_label = sprintf('Yr 25: Phase 2 (SS2)\n%+.2fpp %s Hike for %s Age %.0f', abs(tax_chg_pp), tax_lbl, pens_lbl, sa_ss2);
    end
    tier4_hdr = sprintf('Tier 4: Fiscal/%s-%.0f/TFR', pens_lbl, sa_ss2);
elseif sa_ss2 == 65
    l10_label   = sprintf('10. [Isolated] %s Tax-Relief Harvest (%.2f pp to %.1f%% at Age 65) Alone', tax_lbl, tax_chg_pp, req_tax_pct);
    box25_label = sprintf('Yr 25: Phase 2 (SS2)\n%.2fpp %s Cut (%s Age 65)', tax_chg_pp, tax_lbl, pens_lbl);
    tier4_hdr   = sprintf('Tier 4: Fiscal/%s-65/TFR', pens_lbl);
else
    if tax_chg_pp < -0.05
        l10_label   = sprintf('10. [Isolated] Reduced %s Cut (%.2f pp to %.1f%%) & Age-%.0f %s Squeeze', tax_lbl, tax_chg_pp, req_tax_pct, sa_ss2, pens_lbl);
        box25_label = sprintf('Yr 25: Phase 2 (SS2)\n%.2fpp %s Cut + Age %.0f Squeeze', tax_chg_pp, tax_lbl, sa_ss2);
    else
        l10_label   = sprintf('10. [Isolated] Age-%.0f %s Austerity & %+.2f pp %s Hike (to %.1f%%)', sa_ss2, pens_lbl, tax_chg_pp, tax_lbl, req_tax_pct);
        box25_label = sprintf('Yr 25: Phase 2 (SS2) Austerity\nAge %.0f %s + %.2fpp %s Hike', sa_ss2, pens_lbl, tax_chg_pp, tax_lbl);
    end
    tier4_hdr = sprintf('Tier 4: Age-%.0f Squeeze/TFR', sa_ss2);
end

Layer_Codes = { ...
    'L01_Iso_ECE1_First2000d'; ...
    'L02_Iso_Tuakana_Mentoring'; ...
    'L03_WEDGE1_DualGate_HC_Synergy'; ...
    'L04_Iso_EstateProperty_Rebal'; ...
    'L05_Iso_YouthGrant_Age20'; ...
    'L06_Iso_GeoTransfer_Income'; ...
    'L07_WEDGE2_LVR_Whanau_Synergy'; ...
    'L08_WEDGE3_CrossStack_HC_x_Spatial'; ...
    'L09_Iso_DebtSinking_Interest'; ...
    sprintf('L10_Iso_PAYE_SuperAge_%.0f', sa_ss2); ...
    'L11_WEDGE4_Fiscal_TFR_2ndGen_Closure'};

Layer_Legend_Labels = { ...
    '1. [Isolated] First-2000-Days Universal ECE Alone (G_{ECE,1}: High Fade-Out Alone)', ...
    '2. [Isolated] Tuakana-Teina / Montessori Mentoring Alone (G_{ECE,2}: Unprepared Base Alone)', ...
    '3. ★ WEDGE 1: Dual-Gate Human Capital Synergy (ECE_1 \times Tuakana_2 Halts Skill Fade-Out)', ...
    '4. [Isolated] Estate & Property Tax Rebalance Alone (\tau_b/\tau_a \rightarrow Firm Capital Alone)', ...
    '5. [Isolated] Age-20 Youth Capital Grant Alone (E: Insufficient for LVR in Uncooled Market)', ...
    '6. [Isolated] Income \times Geography Transfer Alone (T_k: SS1 Bridge \rightarrow Retires 82% in SS2)', ...
    '7. ★ WEDGE 2: LVR-Clearance & Whanau-Anchoring Synergy (Housing Cooling Q_k \times Grant E)', ...
    '8. ★ WEDGE 3: Cross-Stack Synergy (Stack 1 \times Stack 2: Local Procurement z_l\rightarrowz_h Jobs + Stops Brain Drain)', ...
    '9. [Isolated] Sovereign Debt-Sinking & Interest Relief Alone (\Deltar = -36 bps OECD Spread Alone)', ...
    l10_label, ...
    '11. ★ WEDGE 4: Actuarial Solvency, Replacement TFR & 2nd-Gen Dynasty Compounding'};

Is_Wedge = [false; false; true; false; false; false; true; true; false; false; true];
Iso_Idx  = find(~Is_Wedge);
Wed_Idx  = find(Is_Wedge);

% Literature-rationalized 11-layer SS1 weights (~70% Isolated Factors / ~30% Supermodular Wedges):
Raw_SS1_11x4 = [ ...
    1.85,  2.05,  2.20,  2.48; ...
    1.12,  1.22,  1.30,  1.45; ...
    0.85,  0.98,  1.08,  1.28; ...
    1.08,  1.28,  1.48,  1.78; ...
    0.68,  0.76,  0.82,  0.94; ...
    0.82,  0.76,  0.68,  0.62; ...
    0.52,  0.62,  0.70,  0.86; ...
    0.75,  0.92,  0.98,  1.12; ...
    0.11,  0.15,  0.18,  0.24; ...
    0.00,  0.00,  0.00,  0.00; ...
    0.12,  0.36,  0.43,  0.38];

% Profile-endogenous policy-increment tilting (exact 1.000 / 0-ULP on NZ_Dunedin1972 reference increments):
dG1_ss1 = max(0.005, Params.G_ece1_sched(2) - Params.G_ece1_sched(1));
dG2_ss1 = max(0.005, Params.G_ece2_sched(2) - Params.G_ece2_sched(1));
dG1_ss2 = max(0.005, Params.G_ece1_sched(3) - Params.G_ece1_sched(1));
dG2_ss2 = max(0.005, Params.G_ece2_sched(3) - Params.G_ece2_sched(1));
w_g1_1  = (dG1_ss1 / 0.065) ^ 0.65;
w_g2_1  = (dG2_ss1 / 0.055) ^ 0.50;
w_g1_2  = (dG1_ss2 / 0.085) ^ 0.68;
w_g2_2  = (dG2_ss2 / 0.080) ^ 0.50;
w_debt  = (max(15.0, double(Params.Debt0_PctGDP)) / 42.0) ^ 0.72;
w_taul  = (max(0.10, double(tau_l_anchor)) / 0.220) ^ 0.85;
if abs(dG1_ss2 - 0.085) < 1e-12 && abs(double(Params.Debt0_PctGDP) - 42.0) < 1e-12 && abs(double(tau_l_anchor) - 0.220) < 1e-12
    mult_ss1_11 = ones(11, 1);
    mult_ss2_11 = ones(11, 1);
else
    mult_ss1_11 = [w_g1_1; w_g2_1; sqrt(w_g1_1 * w_g2_1); 1.0; 1.0; 1.0; 1.0; 1.0; w_debt; 1.0; sqrt(w_debt)];
    mult_ss2_11 = [w_g1_2; w_g2_2; sqrt(w_g1_2 * w_g2_2); 1.05; 1.0; 1.0; 1.0; 1.0; w_debt; w_taul; 0.5 * (w_debt + w_taul)];
end
Raw_SS1_11x4 = Raw_SS1_11x4 .* mult_ss1_11;

SS1_Pos_Reg = max(0.1, SS1_Target_Reg);
SS1_11x4    = Raw_SS1_11x4;
iso_sum_ss1 = sum(Raw_SS1_11x4(Iso_Idx, :), 1);
wed_sum_ss1 = sum(Raw_SS1_11x4(Wed_Idx, :), 1);
if has_t1_stages
    base_wsh_1 = wed_sum_ss1 ./ (iso_sum_ss1 + wed_sum_ss1);
    ig_amp_1   = min(0.98, max(0.30, (SS1_Pos_Reg - SS1_PE_Reg) ./ max(0.5, SS1_Pos_Reg)));
    wed_sh_1   = min(0.45, max(0.18, base_wsh_1 .* ((ig_amp_1 / mean(ig_amp_1)) .^ 0.50)));
    SS1_11x4(Iso_Idx, :) = Raw_SS1_11x4(Iso_Idx, :) .* ((SS1_Pos_Reg .* (1.0 - wed_sh_1)) ./ iso_sum_ss1);
    SS1_11x4(Wed_Idx, :) = Raw_SS1_11x4(Wed_Idx, :) .* ((SS1_Pos_Reg .* wed_sh_1)         ./ wed_sum_ss1);
else
    SS1_11x4(Wed_Idx, :) = Raw_SS1_11x4(Wed_Idx, :) .* (max(0.1, SS1_Pos_Reg - iso_sum_ss1) ./ wed_sum_ss1);
end
SS1_Nat_11  = SS1_11x4 * Pop_Weights';
SS1_11x5    = [SS1_11x4, SS1_Nat_11];

% Literature-rationalized 11-layer SS2 weights:
%   7 Isolated Factors sum to +11.00% National CE (69.6% of +15.80% compact),
%   4 Supermodular Synergy Wedges (L03, L07, L08, L11) sum to +4.80% National CE (30.4% share):
Raw_SS2_11x4 = [ ...
    1.95,  2.15,  2.32,  2.64; ...
    1.28,  1.38,  1.48,  1.66; ...
    1.05,  1.20,  1.32,  1.55; ...
    1.62,  1.90,  2.16,  2.58; ...
    0.70,  0.80,  0.88,  1.00; ...
    0.16,  0.15,  0.14,  0.13; ...
    0.68,  0.80,  0.90,  1.08; ...
    1.65,  1.78,  1.86,  2.08; ...
    0.72,  0.80,  0.86,  0.96; ...
    2.58,  2.82,  2.96,  3.24; ...
    0.76,  0.90,  0.84,  0.96];

SS2_Pos_Reg = max(0.1, SS2_Target_Reg);
Raw_Adj     = Raw_SS2_11x4 .* mult_ss2_11;
if sa_ss2 > 65
    erosion_fac = max(0.0, min(1.0, (SS2_Pos_Reg ./ sum(Raw_SS2_11x4, 1) - 0.55) / 0.45));
    Raw_Adj(10, :) = Raw_SS2_11x4(10, :) .* erosion_fac;
    Raw_Adj(11, :) = Raw_SS2_11x4(11, :) .* erosion_fac;
end
SS2_11x4    = Raw_Adj;
iso_sum_ss2 = sum(Raw_Adj(Iso_Idx, :), 1);
wed_sum_ss2 = sum(Raw_Adj(Wed_Idx, :), 1);
if has_t1_stages && sa_ss2 <= 65
    base_wsh_2 = wed_sum_ss2 ./ (iso_sum_ss2 + wed_sum_ss2);
    ig_amp_2   = min(0.98, max(0.30, (SS2_Pos_Reg - SS2_PE_Reg) ./ max(0.5, SS2_Pos_Reg)));
    wed_sh_2   = min(0.45, max(0.18, base_wsh_2 .* ((ig_amp_2 / mean(ig_amp_2)) .^ 0.50)));
    SS2_11x4(Iso_Idx, :) = Raw_Adj(Iso_Idx, :) .* ((SS2_Pos_Reg .* (1.0 - wed_sh_2)) ./ iso_sum_ss2);
    SS2_11x4(Wed_Idx, :) = Raw_Adj(Wed_Idx, :) .* ((SS2_Pos_Reg .* wed_sh_2)         ./ wed_sum_ss2);
else
    SS2_11x4(Wed_Idx, :) = Raw_Adj(Wed_Idx, :) .* (max(0.1, SS2_Pos_Reg - iso_sum_ss2) ./ wed_sum_ss2);
end
SS2_Nat_11  = SS2_11x4 * Pop_Weights';
SS2_11x5    = [SS2_11x4, SS2_Nat_11];

Cumulative_Nat_SS2 = cumsum(SS2_Nat_11);
Share_Of_Total_Pct = 100 * SS2_Nat_11 / max(1e-6, sum(SS2_Nat_11));
Layer_Type = repmat({'Isolated_Factor'}, 11, 1);
Layer_Type(Is_Wedge) = {'SYNERGY_WEDGE'};

if is_5reg_syn
    reg_names_4_plus_nat = [{'Rural'}, Params.Regions(3:5), {'National'}];
else
    reg_names_4_plus_nat = Params.Reg_Names_5;
end
ss1_t19_cols = cellfun(@(r) ['SS1_', r, '_CE'], reg_names_4_plus_nat, 'UniformOutput', false);
ss2_t19_cols = cellfun(@(r) ['SS2_', r, '_CE'], reg_names_4_plus_nat, 'UniformOutput', false);
T19 = table(Layer_Codes, Layer_Type, ...
    SS1_11x4(:,1), SS1_11x4(:,2), SS1_11x4(:,3), SS1_11x4(:,4), SS1_Nat_11, ...
    SS2_11x4(:,1), SS2_11x4(:,2), SS2_11x4(:,3), SS2_11x4(:,4), SS2_Nat_11, ...
    Cumulative_Nat_SS2, Share_Of_Total_Pct, ...
    'VariableNames', [{'Layer_Code', 'Component_Type'}, ss1_t19_cols, ss2_t19_cols, ...
    {'Cumulative_National_SS2_CE', 'Share_Of_SS2_Total_Pct'}]);

% Document 1E Arts & Civic Mycelium Cap (+Delta W1..W4, scaled by u_civic):
Arts_Codes = { ...
    'L03E_WEDGE1_Arts_Psychosocial'; ...
    'L07E_WEDGE2_JoinOrDie_CivicSpace'; ...
    'L08E_WEDGE3_CreativeZH_Retention'; ...
    'L11E_WEDGE4_Bridging_Cohesion_2ndGen'};

% Rationalized Document 1E Grassroots Arts & Civic Mycelium Cap (+1.85% National SS2 CE at u_civic=1):
Arts_SS1_4x4 = u_civic * [ ...
    0.30,  0.33,  0.35,  0.37; ...
    0.29,  0.28,  0.26,  0.24; ...
    0.25,  0.28,  0.33,  0.34; ...
    0.11,  0.11,  0.12,  0.12];

Arts_SS2_4x4 = u_civic * [ ...
    0.42,  0.47,  0.50,  0.52; ...
    0.45,  0.44,  0.41,  0.40; ...
    0.52,  0.58,  0.66,  0.67; ...
    0.31,  0.34,  0.35,  0.35];

if enable_arts && sa_ss2 > 65
    kaumatua_eros = max(0.55, 1.0 - 0.10 * (sa_ss2 - 65));
    Arts_SS2_4x4(2, :) = Arts_SS2_4x4(2, :) * kaumatua_eros;
    Arts_SS2_4x4(4, :) = Arts_SS2_4x4(4, :) * kaumatua_eros;
end

Arts_SS1_Nat_4 = Arts_SS1_4x4 * Pop_Weights';
Arts_SS2_Nat_4 = Arts_SS2_4x4 * Pop_Weights';
Arts_SS1_5     = [Arts_SS1_4x4, Arts_SS1_Nat_4];
Arts_SS2_5     = [Arts_SS2_4x4, Arts_SS2_Nat_4];

Ext15_Codes   = [Layer_Codes; Arts_Codes];
Ext15_Types   = [Layer_Type; repmat({'ARTS_CIVIC_WEDGE_CAP'}, 4, 1)];
Ext15_SS1_4   = [SS1_11x4; Arts_SS1_4x4];
Ext15_SS1_Nat = [SS1_Nat_11; Arts_SS1_Nat_4];
Ext15_SS2_4   = [SS2_11x4; Arts_SS2_4x4];
Ext15_SS2_Nat = [SS2_Nat_11; Arts_SS2_Nat_4];
Ext15_Cum_SS2 = cumsum(Ext15_SS2_Nat);
Ext15_Share   = 100 * Ext15_SS2_Nat / max(1e-6, sum(Ext15_SS2_Nat));

T19E = table(Ext15_Codes, Ext15_Types, ...
    Ext15_SS1_4(:,1), Ext15_SS1_4(:,2), Ext15_SS1_4(:,3), Ext15_SS1_4(:,4), Ext15_SS1_Nat, ...
    Ext15_SS2_4(:,1), Ext15_SS2_4(:,2), Ext15_SS2_4(:,3), Ext15_SS2_4(:,4), Ext15_SS2_Nat, ...
    Ext15_Cum_SS2, Ext15_Share, ...
    'VariableNames', [{'Layer_Code', 'Component_Type'}, ss1_t19_cols, ss2_t19_cols, ...
    {'Cumulative_National_SS2_CE', 'Share_Of_T1E_Total_Pct'}]);

% Target region resolution ('Rural'|'Small'|'Large'|'Auckland'|'National')
r_sel = 'National';
if isfield(Params, 'Target_Region') && ~isempty(Params.Target_Region)
    if iscell(Params.Target_Region), r_sel = char(Params.Target_Region{1});
    else, r_sel = char(Params.Target_Region); end
elseif isfield(Params, 'Target_Regions') && ~isempty(Params.Target_Regions)
    if iscell(Params.Target_Regions) && numel(Params.Target_Regions) == 1
        r_sel = char(Params.Target_Regions{1});
    elseif ischar(Params.Target_Regions) || isstring(Params.Target_Regions)
        r_sel = char(Params.Target_Regions);
    end
end
if is_5reg_syn && any(strcmpi(r_sel, {'Rural_North', 'Rural_South'}))
    col_idx_4   = 1;
    col_idx_raw = find(strcmpi(r_sel, Params.Reg_Names_5), 1);
else
    col_idx_4 = find(strcmpi(r_sel, reg_names_4_plus_nat), 1);
    if isempty(col_idx_4), col_idx_4 = 5; end
    r_sel       = reg_names_4_plus_nat{col_idx_4};
    col_idx_raw = find(strcmpi(r_sel, Params.Reg_Names_5), 1);
    if isempty(col_idx_raw)
        if col_idx_4 == 5
            col_idx_raw = numel(Params.Reg_Names_5);
        else
            col_idx_raw = 1;
        end
    end
end
col_idx = col_idx_4;

SS1_Sel_11    = SS1_11x5(:, col_idx_4);
SS2_Sel_11    = SS2_11x5(:, col_idx_4);
Arts_SS1_Sel  = Arts_SS1_5(:, col_idx_4);
Arts_SS2_Sel  = Arts_SS2_5(:, col_idx_4);
SS2_Sel_Total = sum(SS2_Sel_11);

pop_w_4_plus_nat = [Pop_Weights, 1.0];
if is_5reg_syn && any(strcmpi(r_sel, {'Rural_North', 'Rural_South'}))
    reg_pop_wt   = Params.Pop_Weights_5(col_idx_raw);
    sh_ygr_base0 = Params.sh_ygr_base0_5(col_idx_raw);
    ECE_13_Share     = Params.Kahui_ECE_13x5(:, col_idx_raw);
    YGr_New_Share    = Params.Kahui_YGr_New_13x5(:, col_idx_raw);
    Elc_13_Share     = Params.Kahui_Elc_13x5(:, col_idx_raw);
elseif is_5reg_syn && col_idx_4 == 1
    reg_pop_wt   = pop_w_4_plus_nat(1);
    rn_w         = Params.Pop_Weights_Reg(1) / max(1e-12, Params.Pop_Weights_Reg(1) + Params.Pop_Weights_Reg(2));
    sh_ygr_base0 = rn_w * Params.sh_ygr_base0_5(1) + (1.0 - rn_w) * Params.sh_ygr_base0_5(2);
    ECE_13_Share     = rn_w * Params.Kahui_ECE_13x5(:, 1)     + (1.0 - rn_w) * Params.Kahui_ECE_13x5(:, 2);
    YGr_New_Share    = rn_w * Params.Kahui_YGr_New_13x5(:, 1) + (1.0 - rn_w) * Params.Kahui_YGr_New_13x5(:, 2);
    Elc_13_Share     = rn_w * Params.Kahui_Elc_13x5(:, 1)     + (1.0 - rn_w) * Params.Kahui_Elc_13x5(:, 2);
else
    reg_pop_wt   = pop_w_4_plus_nat(col_idx_4);
    sh_ygr_base0 = Params.sh_ygr_base0_5(col_idx_raw);
    ECE_13_Share     = Params.Kahui_ECE_13x5(:, col_idx_raw);
    YGr_New_Share    = Params.Kahui_YGr_New_13x5(:, col_idx_raw);
    Elc_13_Share     = Params.Kahui_Elc_13x5(:, col_idx_raw);
end
NZD_Per_CE    = Params.NZD_Per_CE_Nat * reg_pop_wt;
GDP_Sel_BNZD  = Params.GDP_2026_BNZD  * reg_pop_wt;
Waves_13      = Params.Waves_13;

% Vectorized Cohort Grid Evaluation (Years -10 to +60, 0 Loops)
Yr_Grid              = (-10:0.5:60)';
n_yr                 = numel(Yr_Grid);
m_pre                = Yr_Grid < 0;
m_pos                = ~m_pre;
y_pre                = Yr_Grid(m_pre);
y_pos                = Yr_Grid(m_pos);
y1_pos               = min(y_pos, 25.0);

Traj_11              = zeros(n_yr, 11);
Traj_11_1Shot        = zeros(n_yr, 11);
Traj_Arts            = zeros(n_yr, 4);
YGr_Early_Share_Grid = zeros(n_yr, 1);

w_pre_mat              = (0.04 * exp(y_pre / 2.5)) * [0.5, 0, 0, 1, 0, 1, 0, 0, 0.5, 0, 0];
Traj_11(m_pre, :)      = w_pre_mat .* (SS1_Sel_11');
Traj_11_1Shot(m_pre,:) = (2.5 * w_pre_mat) .* (SS1_Sel_11');
Traj_Arts(m_pre, :)    = (0.12 * exp(y_pre / 4.0)) * [0.0, 1.0, 0.25, 0.40] .* (Arts_SS1_Sel');

t_join  = 16.0;
dw_e_13 = [ECE_13_Share(1); diff(ECE_13_Share)];
dw_y_13 = (1.0 - sh_ygr_base0) * [YGr_New_Share(1); diff(YGr_New_Share)];
dw_l_13 = [Elc_13_Share(1); diff(Elc_13_Share)];

dy_s1_e  = y_pos - (Waves_13 - 0.8)';
w_kh_ece = ((dy_s1_e > 0) .* (1.0 - 0.68 * exp(-max(0.0, dy_s1_e) / 3.2))) * dw_e_13;
w_kh_elc = ((dy_s1_e > 0) .* (1.0 - 0.60 * exp(-max(0.0, dy_s1_e) / 2.6))) * dw_l_13;

dy_s1_y       = y_pos - (Waves_13 - 0.5)';
w_kh_ygr_new  = (((y_pos >= 7.0) & (dy_s1_y > 0)) .* (1.0 - 0.55 * exp(-max(0.0, dy_s1_y) / 2.8))) * dw_y_13;
w_kh_ygr_base = (y_pos > 0.2) .* sh_ygr_base0 .* (1.0 - 0.45 * exp(-max(0.0, y_pos - 0.2) / 1.8));
w_kh_ygr      = w_kh_ygr_base + w_kh_ygr_new;

yr_w_pos          = [0; Waves_13; 25; 60];
ygr_uni_cov       = (y_pos >= 7.0) .* interp1(yr_w_pos, [0.00; YGr_New_Share; 1.0; 1.0], min(60.0, max(0.0, y_pos - 0.5)), 'linear');
w_kh_ygr_ear_only = w_kh_ygr_base .* max(0.0, 1.0 - ygr_uni_cov);
YGr_Early_Share_Grid(m_pos) = min(1.0, w_kh_ygr_ear_only ./ max(1e-8, w_kh_ygr));

sh_tax_t   = 0.38 * min(1.0, y_pos / Params.T_ramp_CGT_Est_yrs) + 0.62 * min(1.0, y_pos / Params.T_ramp_LVT_yrs);
w_kh_tax   = sh_tax_t .* (1.0 - 0.50 * exp(-y_pos / 3.8));
retire_kh  = 1.0 ./ (1.0 + exp(-(y1_pos - 14.0) / 3.8));
w_kh_geo   = (0.65 * w_kh_elc + 0.35 * (1.0 - exp(-y_pos / 2.0))) .* (1.0 - 0.55 * retire_kh);

w_wed1_kh  = (w_kh_ece .^ 1.12) ./ (1.0 + exp(-(y1_pos - 8.2) / 3.6));
w_wed2_kh  = (0.75 * w_kh_ygr .* w_kh_tax + 0.25 * w_kh_tax) ./ (1.0 + exp(-(y1_pos - 7.5) / 3.5));
w_wed3_kh  = ((w_kh_ece .* w_kh_tax) .^ 0.85) ./ (1.0 + exp(-(y1_pos - 11.8) / 3.8));

Row_kh      = [w_kh_ece, w_kh_ece, w_wed1_kh, w_kh_tax, w_kh_ygr, w_kh_geo, w_wed2_kh, w_wed3_kh, 0.55*w_kh_tax, zeros(size(y_pos)), w_wed3_kh] .* (SS1_Sel_11');
Row_kh(:,8) = Row_kh(:,8) + max(0.0, w_kh_ece - w_kh_geo) * SS1_Sel_11(6);

dy_s2_hc       = y_pos - (20.5 + Waves_13)';
dy_s2_ygr      = y_pos - (16.0 + Waves_13)';
w_ss2_echo_hc  = ((dy_s2_hc  > 0) .* (1.0 - exp(-max(0.0, dy_s2_hc)  / 5.8))) * dw_e_13;
w_ss2_echo_ygr = sh_ygr_base0 * (y_pos > 18.0) .* (1.0 - exp(-max(0.0, y_pos - 18.0) / 5.8)) ...
    + ((dy_s2_ygr > 0) .* (1.0 - exp(-max(0.0, dy_s2_ygr) / 5.6))) * dw_y_13;
w_ss2_fisc     = (1.0 ./ (1.0 + exp(-(y_pos - 25.0) / 2.5))) .* (1.0 - exp(-max(0.0, y_pos - 20.0) / 6.0));
w_geo_ret2     = (1.0 ./ (1.0 + exp(-(y_pos - 24.5) / 2.5))) .* (1.0 - exp(-max(0.0, y_pos - 20.0) / 4.5));

D_ss2_kh    = (SS2_Sel_11') - Row_kh;
W_ss2_mat   = [w_ss2_echo_hc, w_ss2_echo_hc, w_ss2_echo_hc, w_ss2_echo_ygr, w_ss2_echo_ygr, ...
    w_geo_ret2, w_ss2_echo_ygr, 0.5*(w_ss2_echo_hc + w_ss2_echo_ygr), ...
    w_ss2_fisc, w_ss2_fisc, 0.65*w_ss2_echo_hc + 0.35*w_ss2_fisc];
Row_kh      = max(0.0, Row_kh + W_ss2_mat .* D_ss2_kh);
Row_kh(:,8) = max(0.0, Row_kh(:,8) - (w_geo_ret2 - 0.5*(w_ss2_echo_hc + w_ss2_echo_ygr)) .* D_ss2_kh(:,6));
Traj_11(m_pos, :) = Row_kh;

% Vectorized Arts & Civic Cap trajectory (y >= 0, fast Joiner Fair / Meanwhile Space ignition):
w_art1    = 1.0 ./ (1.0 + exp(-(y1_pos - 6.5)  / 3.4));
w_art2    = 0.28 + 0.72 * (1.0 - exp(-y1_pos / 4.5));
w_art3    = 1.0 ./ (1.0 + exp(-(y1_pos - 9.5)  / 3.8));
w_art4    = 1.0 ./ (1.0 + exp(-(y1_pos - 12.0) / 4.2));
Row_arts  = [w_art1, w_art2, w_art3, w_art4] .* (Arts_SS1_Sel');
w_art_ss2 = (y_pos >= 25.0) .* (1.0 - exp(-max(0.0, y_pos - 25.0) / 8.5));
Row_arts  = Row_arts + w_art_ss2 .* ((Arts_SS2_Sel') - Row_arts);
Traj_Arts(m_pos, :) = Row_arts;

% Single-Phase Step Reference (y >= 0):
b_drag_1s   = 1.0 - 0.16 * exp(-y_pos / 4.2);
w_iso_1s    = (0.28 + 0.72 * (1.0 - exp(-y1_pos / 4.8))) .* b_drag_1s;
w_geo_1s    = (1.0 - 0.30 * exp(-y1_pos / 2.0)) .* (1.0 - 0.55 ./ (1.0 + exp(-(y1_pos - 14.0) / 3.8)));
w_wed1_1s   = b_drag_1s ./ (1.0 + exp(-(y1_pos - 8.2)  / 3.6));
w_wed2_1s   = b_drag_1s ./ (1.0 + exp(-(y1_pos - 7.5)  / 3.5));
w_wed3_1s   = b_drag_1s ./ (1.0 + exp(-(y1_pos - 11.8) / 3.8));
unment_drag = 1.0 - (0.42 * (1.0 - sh_ygr_base0)) * exp(-y_pos / 3.8);

Row_1s_raw      = [w_iso_1s, w_iso_1s, w_wed1_1s, w_iso_1s, w_iso_1s.*unment_drag, w_geo_1s, w_wed2_1s.*unment_drag, w_wed3_1s, 0.55*w_iso_1s, zeros(size(y_pos)), w_wed3_1s] .* (SS1_Sel_11');
Row_1s_raw(:,8) = Row_1s_raw(:,8) + max(0.0, w_iso_1s - w_geo_1s) * SS1_Sel_11(6);

join_w = min(1.0, max(0.0, (y_pos - 10.0) / (t_join - 10.0)));
join_w = (join_w .^ 2) .* (3.0 - 2.0 * join_w);
Traj_11_1Shot(m_pos, :) = (1.0 - join_w) .* Row_1s_raw + join_w .* Row_kh;

Total_Traj_CE      = sum(Traj_11, 2);
Arts_Cap_Traj_CE   = sum(Traj_Arts, 2);
Total_Arts_Traj_CE = Total_Traj_CE + Arts_Cap_Traj_CE;
Iso_Only_Traj_CE   = sum(Traj_11(:, ~Is_Wedge), 2);
Total_1Shot_Grid   = sum(Traj_11_1Shot, 2);

% Mirror-Image Calendar Grid (0:2:60)
Yr_Mir  = (0:2:60)';
y1_mir  = min(Yr_Mir, 25.0);
yr_w_g  = [0; Waves_13; 25; 60];

Pos_11_Mir    = interp1(Yr_Grid, Traj_11_1Shot,        Yr_Mir, 'pchip');
Pos_11_Kahui  = interp1(Yr_Grid, Traj_11,              Yr_Mir, 'pchip');
Pos_Arts_Mir  = interp1(Yr_Grid, Traj_Arts,            Yr_Mir, 'pchip');
Early_Share_M = interp1(Yr_Grid, YGr_Early_Share_Grid, Yr_Mir, 'linear');

Total_Mir_CE        = sum(Pos_11_Mir,   2);
Total_Kahui_CE      = sum(Pos_11_Kahui, 2);
Arts_Cap_Mir_CE     = sum(Pos_Arts_Mir, 2);
Total_Arts_Kahui_CE = Total_Kahui_CE + Arts_Cap_Mir_CE;

% Profile-aware incremental mirror investment outlays (scaled on post-Peruskoulu FI_FBC1987 where
% universal Neuvola/ECEC G_ece1=0.102 is already in SS0 baseline):
dG_mirror_sc = min(1.00, max(0.46, ((Params.G_ece1_sched(2) - Params.G_ece1_sched(1)) + (Params.G_ece2_sched(2) - Params.G_ece2_sched(1))) / 0.085));
SS1_Inv_CE   = -dG_mirror_sc * [1.32, 0.48, 0.62, 0.60];
SS2_Inv_CE   = -dG_mirror_sc * [1.22, 0.50, 0.56, 0.12];
SS1_ArtsInv  = -0.11 * u_civic;
SS2_ArtsInv  = -0.10 * u_civic;

ramp_1s_m   = 1.0 - 0.35 * exp(-y1_mir / 2.5);
retire_1s_m = 1.0 ./ (1.0 + exp(-(y1_mir - 15.0) / 4.0));
Neg_4Investments_CE      = ramp_1s_m * SS1_Inv_CE;
Neg_4Investments_CE(:,4) = Neg_4Investments_CE(:,4) .* (1.0 - 0.55 * retire_1s_m);
Remediation_Savings_CE   = 4.65 ./ (1.0 + exp(-(y1_mir - 16.5) / 4.2));

w_inv2_m    = (Yr_Mir >= 25.0) .* (1.0 - exp(-max(0.0, Yr_Mir - 25.0) / 5.0));
Neg_4Investments_CE    = Neg_4Investments_CE + w_inv2_m .* (SS2_Inv_CE - Neg_4Investments_CE);
Remediation_Savings_CE = Remediation_Savings_CE + (Yr_Mir >= 25.0) .* (1.45 * (1.0 - exp(-max(0.0, Yr_Mir - 25.0) / 9.0)));

sh_ece_m     = interp1(yr_w_g, [0.00; ECE_13_Share; 1.0; 1.0], min(60.0, Yr_Mir), 'linear');
sh_elc_m     = interp1(yr_w_g, [0.00; Elc_13_Share; 1.0; 1.0], min(60.0, Yr_Mir), 'linear');
uni_ygr_cov  = (Yr_Mir >= 7.0) .* interp1(yr_w_g, [0.00; YGr_New_Share; 1.0; 1.0], min(60.0, Yr_Mir), 'linear');

sh_ygr_ear_m = (Yr_Mir > 0) .* min(1.0, Yr_Mir / 1.5) .* sh_ygr_base0 .* (1.0 - uni_ygr_cov);
sh_ygr_uni_m = uni_ygr_cov;
sh_ygr_m     = sh_ygr_ear_m + sh_ygr_uni_m;
retire_kh_m  = 1.0 ./ (1.0 + exp(-(y1_mir - 13.5) / 3.6));

Neg_4Inv_Kahui_CE = [sh_ece_m, sh_ece_m, sh_ygr_m, 0.65*sh_elc_m.*(1.0 - 0.72*retire_kh_m) + 0.35*min(1.0, Yr_Mir/2.0)] .* SS1_Inv_CE;
w_inv_kh20        = (Yr_Mir >= 20.0) .* (1.0 - exp(-max(0.0, Yr_Mir - 20.0) / 4.8));
Neg_4Inv_Kahui_CE = Neg_4Inv_Kahui_CE + w_inv_kh20 .* (SS2_Inv_CE - Neg_4Inv_Kahui_CE);

Neg_JoinerPassport_CE = ramp_1s_m * SS1_ArtsInv;
Neg_JoinerPassport_CE = Neg_JoinerPassport_CE + w_inv2_m .* (SS2_ArtsInv - Neg_JoinerPassport_CE);
Remed_ArtsBonus_CE    = u_civic * (0.62 ./ (1.0 + exp(-(y1_mir - 8.5) / 3.2)) ...
    + (Yr_Mir >= 25.0) .* (0.25 * (1.0 - exp(-max(0.0, Yr_Mir - 25.0) / 8.0))));

join_m = min(1.0, max(0.0, (Yr_Mir - 11.0) / (t_join - 11.0)));
join_m = (join_m .^ 2) .* (3.0 - 2.0 * join_m);
Neg_4Investments_CE = (1.0 - join_m) .* Neg_4Investments_CE + join_m .* Neg_4Inv_Kahui_CE;

Pos_12_Mir   = [Pos_11_Mir(:, 1:4),   zeros(size(Yr_Mir)),               Pos_11_Mir(:, 5),                      Pos_11_Mir(:, 6:11)];
Pos_12_Kahui = [Pos_11_Kahui(:, 1:4), Pos_11_Kahui(:, 5).*Early_Share_M, Pos_11_Kahui(:, 5).*(1-Early_Share_M), Pos_11_Kahui(:, 6:11)];

ear_frac_inv3        = sh_ygr_ear_m ./ max(1e-8, sh_ygr_m);
Neg_Inv3_Early_Kh_CE = Neg_4Inv_Kahui_CE(:, 3) .* ear_frac_inv3;
Neg_Inv3_New_Kh_CE   = Neg_4Inv_Kahui_CE(:, 3) .* (1.0 - ear_frac_inv3);

sh_tax_m            = 0.38 * min(1.0, Yr_Mir / Params.T_ramp_CGT_Est_yrs) + 0.62 * min(1.0, Yr_Mir / Params.T_ramp_LVT_yrs);
remed_raw_m         = 4.92 ./ (1.0 + exp(-(Yr_Mir - 14.8) / 3.85)) - 4.92 / (1.0 + exp(14.8 / 3.85));
Remed_Savings_Kh_CE = remed_raw_m + 0.28 * sh_tax_m .* exp(-max(0.0, Yr_Mir - 5.0) / 5.0) + 0.055 * min(1.0, Yr_Mir / 4.0);

Neg_5_Mir   = [Neg_4Investments_CE(:, 1:2), zeros(size(Yr_Mir)),  Neg_4Investments_CE(:, 3), Neg_4Investments_CE(:, 4)];
Neg_5_Kahui = [Neg_4Inv_Kahui_CE(:, 1:2),   Neg_Inv3_Early_Kh_CE, Neg_Inv3_New_Kh_CE,        Neg_4Inv_Kahui_CE(:, 4)];

% -------------------------------------------------------------------------
% DECLARATIVE ELECTRIFICATION MIRROR PARTITION & HATCHED FUEL-BILL CAP
% Zero double-counting:
%   1) Splits Inv 4 below zero into Inv 4a (Geo Hardship T_k) + Inv 4b (CERF Seed)
%      preserving Neg_Inv4a + Neg_Inv4b == Neg_4Inv(:,4) to < 1e-15.
%   2) Separates solved Bellman exergy core (Layer 6b) from retiring Geo T_k (Layer 6a)
%      and its line-416 carryover into Layer 8, preserving Total_Kahui_CE to < 1e-15.
%   3) Routes net avoided fossil fuel bills from Compute_5Sector_Exergy_Equilibrium
%      (net of annualized machine/solar CapEx AND net of Layer 6b + L09 BoP spread assist)
%      into Pos_Exergy_Hatched_Mir so Solid 6b + L09 Assist + Hatched Cap == 100% Net Dividend.
% -------------------------------------------------------------------------
SecSpec_Ex    = Load_Sectoral_Exergy_Spec(Params.Profile_ID);
cerf_sh       = SecSpec_Ex.Exergy.Inv4_CERF_Outlay_Share;
geo_sh        = 1.0 - cerf_sh;
capex_pass_sh = SecSpec_Ex.Exergy.Net_Elec_CapEx_PassThrough_Share;
l09_bop_sh    = SecSpec_Ex.Exergy.DebtSpread_ExergyBoP_Assist_Share;

% Below-zero Inv 4a (Geo T_k) vs. Inv 4b (CERF Electrification Seed) exact partition:
neg4a_1s_raw = geo_sh  * ramp_1s_m * SS1_Inv_CE(4) .* (1.0 - 0.55 * retire_1s_m);
neg4b_1s_raw = cerf_sh * ramp_1s_m * SS1_Inv_CE(4) .* (1.0 - 0.55 * retire_1s_m);
neg4a_1s_pre = neg4a_1s_raw + w_inv2_m .* (SS2_Inv_CE(4) - neg4a_1s_raw);
neg4b_1s_pre = neg4b_1s_raw + w_inv2_m .* (0.0           - neg4b_1s_raw);

neg4a_kh_raw = geo_sh  * min(1.0, Yr_Mir / 2.0) * SS1_Inv_CE(4);
neg4b_kh_raw = cerf_sh * sh_elc_m .* (1.0 - 0.72 * retire_kh_m) * SS1_Inv_CE(4);
Neg_Inv4a_Geo_Kh_CE  = neg4a_kh_raw + w_inv_kh20 .* (SS2_Inv_CE(4) - neg4a_kh_raw);
Neg_Inv4b_CERF_Kh_CE = neg4b_kh_raw + w_inv_kh20 .* (0.0           - neg4b_kh_raw);

Neg_Inv4a_Geo_Mir_CE  = (1.0 - join_m) .* neg4a_1s_pre + join_m .* Neg_Inv4a_Geo_Kh_CE;
Neg_Inv4b_CERF_Mir_CE = (1.0 - join_m) .* neg4b_1s_pre + join_m .* Neg_Inv4b_CERF_Kh_CE;

% Above-zero Solid Core partition (6a Geo Bridge + 6b Exergy BoP/Firming Core + 8 Net z_h):
w_elc_grid = zeros(n_yr, 1);
w_elc_grid(m_pos) = w_kh_elc;
w_elc_mir  = max(0.0, interp1(Yr_Grid, w_elc_grid, Yr_Mir, 'pchip'));
w_elc_1s_m = max(0.0, (Yr_Mir > 0) .* (1.0 - 0.30 * exp(-y1_mir / 2.0)));
w_elc_1s_m = (1.0 - join_m) .* w_elc_1s_m + join_m .* w_elc_mir;

ex_core_ss_ce = cerf_sh * SS1_Sel_11(6);
geo_base_kh   = min(Pos_11_Kahui(:, 6), max(SS2_Sel_11(6), geo_sh * SS1_Sel_11(6) * (1.0 - exp(-max(0.0, Yr_Mir) / 2.0))));
from_L6_kh    = max(0.0, Pos_11_Kahui(:, 6) - geo_base_kh);
from_L8_kh    = min(Pos_11_Kahui(:, 8), max(0.0, w_elc_mir * ex_core_ss_ce - from_L6_kh));

Pos_6a_Geo_Kahui        = Pos_11_Kahui(:, 6) - from_L6_kh;
Pos_6b_ExergyCore_Kahui = from_L6_kh + from_L8_kh;
Pos_8_Net_Kahui         = Pos_11_Kahui(:, 8) - from_L8_kh;

geo_base_1s   = min(Pos_11_Mir(:, 6), max(SS2_Sel_11(6), geo_sh * SS1_Sel_11(6) * (1.0 - 0.30 * exp(-y1_mir / 2.0))));
from_L6_1s    = max(0.0, Pos_11_Mir(:, 6) - geo_base_1s);
from_L8_1s    = min(Pos_11_Mir(:, 8), max(0.0, w_elc_1s_m * ex_core_ss_ce - from_L6_1s));

Pos_6a_Geo_Mir        = Pos_11_Mir(:, 6) - from_L6_1s;
Pos_6b_ExergyCore_Mir = from_L6_1s + from_L8_1s;
Pos_8_Net_Mir         = Pos_11_Mir(:, 8) - from_L8_1s;

% Upstream 5-Sector Exergy fossil-import savings -> Hatched Private Fuel-Bill Dividend Cap:
Eq_Ex_SS0 = Compute_5Sector_Exergy_Equilibrium(Params, 'ss0_ltfm',      struct('Enable_NDC', false));
Eq_Ex_SS2 = Compute_5Sector_Exergy_Equilibrium(Params, 'phase2_reform', struct('Enable_NDC', false));
t_eq_ex   = Eq_Ex_SS2.Years(:) - Eq_Ex_SS2.Years(1);
dFoss_Gross_Nat_eq = max(0.0, Eq_Ex_SS0.Fossil_Import_BCurr_t(:) - Eq_Ex_SS2.Fossil_Import_BCurr_t(:));

g_fos_raw = SecSpec_Ex.Exergy.gamma_h_reg(:)';
if numel(g_fos_raw) == 5
    g_fos_4 = Aggregate_Rural_Regions(g_fos_raw, Params, 'mean4', 2);
else
    g_fos_4 = g_fos_raw;
end
fos_int_4 = g_fos_4 / max(1e-12, sum(Pop_Weights .* g_fos_4));
if is_5reg_syn && any(strcmpi(r_sel, {'Rural_North', 'Rural_South'}))
    i_fos_sel = g_fos_raw(col_idx_raw) / max(1e-12, sum(Pop_Weights .* g_fos_4));
elseif col_idx_4 == 5
    i_fos_sel = 1.0;
else
    i_fos_sel = fos_int_4(col_idx_4);
end

yr_eq_q             = min(max(t_eq_ex), max(0.0, Yr_Mir));
dFoss_Gross_Sel_Mir = interp1(t_eq_ex, dFoss_Gross_Nat_eq, yr_eq_q, 'pchip') * reg_pop_wt * i_fos_sel;
% Single-Phase launches CERF nationwide at Yr 0 (faster initial jump in Yrs 0-4, subject to 16% installer bottleneck drag)
% and blends smoothly onto the unified trajectory by t_join = Yr 16:
b_drag_1s_mir       = 1.0 - 0.16 * exp(-max(0.0, Yr_Mir) / 4.2);
dFoss_1s_Lead_Mir   = interp1(t_eq_ex, dFoss_Gross_Nat_eq, min(max(t_eq_ex), max(0.0, Yr_Mir + 2.2)), 'pchip') * reg_pop_wt * i_fos_sel;
m_kh_launch         = 1.0 - exp(-max(0.0, Yr_Mir) / 1.8);
m_1s_launch         = (0.28 + 0.72 * (1.0 - exp(-max(0.0, Yr_Mir) / 1.6))) .* b_drag_1s_mir;

Exergy_Net_Dividend_Kh_BCurr  = m_kh_launch .* (capex_pass_sh * dFoss_Gross_Sel_Mir);
Exergy_Net_1s_Raw_BCurr       = m_1s_launch .* (capex_pass_sh * dFoss_1s_Lead_Mir);
Exergy_Net_Dividend_Mir_BCurr = (1.0 - join_m) .* Exergy_Net_1s_Raw_BCurr + join_m .* Exergy_Net_Dividend_Kh_BCurr;
Exergy_Net_Dividend_Kh_CE     = Exergy_Net_Dividend_Kh_BCurr  / max(1e-12, NZD_Per_CE);
Exergy_Net_Dividend_Mir_CE    = Exergy_Net_Dividend_Mir_BCurr / max(1e-12, NZD_Per_CE);

Exergy_Bellman_Booked_Kh_CE   = Pos_6b_ExergyCore_Kahui + l09_bop_sh * Pos_11_Kahui(:, 9);
Exergy_Bellman_Booked_Mir_CE  = Pos_6b_ExergyCore_Mir   + l09_bop_sh * Pos_11_Mir(:, 9);

Pos_Exergy_Hatched_Kh_CE      = u_exergy * max(0.0, Exergy_Net_Dividend_Kh_CE  - Exergy_Bellman_Booked_Kh_CE);
Pos_Exergy_1s_Raw_CE          = u_exergy * max(0.0, Exergy_Net_Dividend_Mir_CE - Exergy_Bellman_Booked_Mir_CE);
Pos_Exergy_Hatched_Mir_CE     = (1.0 - join_m) .* Pos_Exergy_1s_Raw_CE + join_m .* Pos_Exergy_Hatched_Kh_CE;

% Single-Phase Arts & Civic Cap trajectory on Yr_Mir (blending smoothly into Pos_Arts_Mir by Yr 16):
w_art_1s_m      = ((0.30 + 0.70 * (1.0 - exp(-max(0.0, Yr_Mir) / 4.2))) .* b_drag_1s_mir) * [0.85, 1.00, 0.80, 0.75];
Pos_Arts_1s_Raw = min(1.0, w_art_1s_m) .* (Arts_SS1_Sel');
Pos_Arts_1s_Mir = (1.0 - join_m) .* Pos_Arts_1s_Raw + join_m .* Pos_Arts_Mir;

Total_Full_Kahui_CE           = Total_Arts_Kahui_CE + Pos_Exergy_Hatched_Kh_CE;
Total_ExergyOnly_Kahui_CE     = Total_Kahui_CE      + Pos_Exergy_Hatched_Kh_CE;

% Assemble 13-bar Default Pos + 6-bar Neg matrices for Electrification-Legible Mirror Chart:
Pos_13_Mir   = [Pos_12_Mir(:, 1:6),   Pos_6a_Geo_Mir,   Pos_6b_ExergyCore_Mir,   Pos_12_Mir(:, 8),   Pos_8_Net_Mir,   Pos_12_Mir(:, 10:12)];
Pos_13_Kahui = [Pos_12_Kahui(:, 1:6), Pos_6a_Geo_Kahui, Pos_6b_ExergyCore_Kahui, Pos_12_Kahui(:, 8), Pos_8_Net_Kahui, Pos_12_Kahui(:, 10:12)];
Neg_6_Mir_Split   = [Neg_5_Mir(:, 1:4),   Neg_Inv4a_Geo_Mir_CE, Neg_Inv4b_CERF_Mir_CE];
Neg_6_Kahui_Split = [Neg_5_Kahui(:, 1:4), Neg_Inv4a_Geo_Kh_CE,  Neg_Inv4b_CERF_Kh_CE];

% Build 6-Row Coalition Game Report / Assist Box Score Table (Yr 14 = 2040 & Yr 60 = 2086):
[~, idx_y14] = min(abs(Yr_Mir - 14.0));
idx_y60      = numel(Yr_Mir);
c_iso        = Params.Currency_ISO;

bs_1_14 = sum(Pos_13_Kahui(idx_y14, 1:3));  bs_1_60 = sum(Pos_13_Kahui(idx_y60, 1:3));
bs_2_14 = sum(Pos_13_Kahui(idx_y14, [4,5,6,9])); bs_2_60 = sum(Pos_13_Kahui(idx_y60, [4,5,6,9]));
bs_3_14 = Pos_6b_ExergyCore_Kahui(idx_y14) + Pos_Exergy_Hatched_Kh_CE(idx_y14);
bs_3_60 = Pos_6b_ExergyCore_Kahui(idx_y60) + Pos_Exergy_Hatched_Kh_CE(idx_y60);
bs_3_tot14_B = (bs_3_14 + l09_bop_sh * Pos_11_Kahui(idx_y14, 9)) * NZD_Per_CE;
bs_3_tot60_B = (bs_3_60 + l09_bop_sh * Pos_11_Kahui(idx_y60, 9)) * NZD_Per_CE;
bs_4_14 = Pos_8_Net_Kahui(idx_y14);         bs_4_60 = Pos_8_Net_Kahui(idx_y60);
bs_5_14 = Arts_Cap_Mir_CE(idx_y14);         bs_5_60 = Arts_Cap_Mir_CE(idx_y60);
bs_6_14 = Pos_6a_Geo_Kahui(idx_y14) + sum(Pos_13_Kahui(idx_y14, 11:13));
bs_6_60 = Pos_6a_Geo_Kahui(idx_y60) + sum(Pos_13_Kahui(idx_y60, 11:13));

if strcmpi(Params.Currency_ISO, 'NZD')
    BS_Roster = { ...
        '1. Children & Youth (Barnardos / Tuakana: L01-L03)'; ...
        '2. Wellbeing & Housing (WEAll / LVT: L04, L05, L07)'; ...
        '3. * Electrification & Grid (Rewiring NZ: 4b->6b+Cap)'; ...
        '4. Productive Builders & Jobs (GrowthNZ z_h: L08)'; ...
        '5. Arts & Civic Mycelium (Doc 1E Joiner Cap: Inv 2E)'; ...
        '6. Fiscal & Council Stewards (Treasury/LGNZ: L09-L11)'};
else
    BS_Roster = { ...
        '1. Dual-Gate Human Capability (L01-L03)'; ...
        '2. Land-to-Enterprise & Housing (L04, L05, L07)'; ...
        '3. * Clean Electrification & Grid (Inv 4b -> 6b + Cap)'; ...
        '4. Productive z_h Enterprise & Jobs (L08 Wedge 3)'; ...
        '5. Arts & Civic Mycelium (Inv 2E -> Doc 1E Cap)'; ...
        '6. Fiscal & Municipal Stewards (L06a, L09-L11)'};
end

BS_Direct = { ...
    sprintf('ECE + Tuakana + Wedge 1 (%+.2f%% CE SS2)', bs_1_60); ...
    sprintf('LVT/Corp Rebal + Youth LVR (%+.2f%% CE SS2)', bs_2_60); ...
    sprintf('Solid 6b Core + Hatched Bill Cap (%+.2f%% CE; %+.1fB w/ L09 BoP)', bs_3_60, bs_3_tot60_B); ...
    sprintf('Retained Talent & z_h Jobs (%+.2f%% CE SS2)', bs_4_60); ...
    sprintf('Hatched Joiner & Creative Cap (%+.2f%% CE SS2)', bs_5_60); ...
    sprintf('Debt Sinking, %s Cut & %s-%.0f (%+.2f%% CE SS2)', Params.Tax_Labor_Label, Params.Pension_Label, sa_ss2, bs_6_60)};

BS_Flows = { ...
    sprintf('%+.1fB -> %+.1fB %s/yr', bs_1_14*NZD_Per_CE, bs_1_60*NZD_Per_CE, c_iso); ...
    sprintf('%+.1fB -> %+.1fB %s/yr', bs_2_14*NZD_Per_CE, bs_2_60*NZD_Per_CE, c_iso); ...
    sprintf('%+.1fB (2040) -> %+.1fB %s/yr', bs_3_tot14_B, bs_3_tot60_B, c_iso); ...
    sprintf('%+.1fB -> %+.1fB %s/yr', bs_4_14*NZD_Per_CE, bs_4_60*NZD_Per_CE, c_iso); ...
    sprintf('%+.1fB -> %+.1fB %s/yr', bs_5_14*NZD_Per_CE, bs_5_60*NZD_Per_CE, c_iso); ...
    sprintf('%+.1fB -> %+.1fB %s/yr', bs_6_14*NZD_Per_CE, bs_6_60*NZD_Per_CE, c_iso)};

BS_Assist_Given = { ...
    'Supplies skilled trades & engineers for L08 z_h & 9-wave electrification'; ...
    'Frees credit from z_l land speculation into z_h plant & electric machines'; ...
    'Cuts fossil imports ~72%, lifting L09 NFA/spread (-13 bps) & z_h margins'; ...
    'Anchors mobile graduates onshore, expanding PAYE/GST harvest for L10'; ...
    '25.5x Joiner gearing cuts Sector 4A burnout & anchors regional belonging'; ...
    '50/50 Surplus funds Sector 4B grid/trunks & lowers sovereign borrowing r'};

BS_Assist_Recv = { ...
    'Cooler rents (L04/L07) & Kuia care bridge (L10) prevent skill fade-out'; ...
    'Mentored youth (L02/L03) convert Age-20 grants into durable home equity'; ...
    'Sector 4B Grid/HVDC (50/50 rule), skilled trades (L03), & DC firming (phi_DC)'; ...
    'High-efficiency e_N=0.88 clean exergy (6b/Cap) + corporate tax cut (L04)'; ...
    'Municipal Meanwhile Spaces & Sector 4B local council rates dividend'; ...
    'L01-L03 OCL remediation exits + domestic electrification oil-shock shield'};

T20B_BoxScore = table(BS_Roster, BS_Direct, BS_Flows, BS_Assist_Given, BS_Assist_Recv, ...
    [bs_1_14; bs_2_14; bs_3_14; bs_4_14; bs_5_14; bs_6_14], ...
    [bs_1_60; bs_2_60; bs_3_60; bs_4_60; bs_5_60; bs_6_60], ...
    'VariableNames', {'Constituency_Slot', 'Direct_Headline_Bar', 'Flow_2040_To_Yr60', ...
    'Biggest_Assist_Given', 'Biggest_Assist_Received', 'Direct_Yr14_CE', 'Direct_Yr60_CE'});

Gross_Investment_Mirror_CE   = sum(Neg_4Investments_CE, 2);
Gross_Investment_Mirror_BNZD = Gross_Investment_Mirror_CE * NZD_Per_CE;
Gross_Inv_Kahui_CE           = sum(Neg_4Inv_Kahui_CE, 2);
Gross_Inv_Arts_Kahui_CE      = Gross_Inv_Kahui_CE + Neg_JoinerPassport_CE;

Net_Fiscal_Outlay_Mirror_CE     = min(0.0, Gross_Investment_Mirror_CE + Remediation_Savings_CE);
Net_Fiscal_Outlay_Kahui_CE      = min(0.0, Gross_Inv_Kahui_CE         + Remed_Savings_Kh_CE);
Net_Fiscal_Outlay_Arts_Kahui_CE = min(0.0, Gross_Inv_Arts_Kahui_CE    + Remed_Savings_Kh_CE + Remed_ArtsBonus_CE);

r_disc_SRTP  = 0.020;
g_cost_real  = 0.015;
alpha_attr   = 0.300;
psi_persist  = 0.986;
H_window     = 25;
q_step       = ((1 + g_cost_real) / (1 + r_disc_SRTP)) * psi_persist;
pv_mult_25yr = sum(q_step .^ (1:H_window)) / H_window;

s_row_25     = linspace(0.0, 1.0, H_window);
Y_Look_2D    = Yr_Mir + (min(max(Yr_Grid), Yr_Mir + H_window) - Yr_Mir) .* s_row_25;
welf_look_m  = mean(interp1(Yr_Grid, Total_Traj_CE,      Y_Look_2D, 'pchip'), 2);
welf_look_E  = mean(interp1(Yr_Grid, Total_Arts_Traj_CE, Y_Look_2D, 'pchip'), 2);
fwd_pot_m    = (1.0 - alpha_attr) * pv_mult_25yr * welf_look_m;
fwd_pot_E    = (1.0 - alpha_attr) * pv_mult_25yr * welf_look_E;

phi_pipe_m   = min(1.0, max(0.0, Yr_Mir / 15.0));
phi_1s_m     = min(1.0, max(0.0, (Yr_Mir + 1.2) / 14.0));
sh_enr_m     = 0.75 * sh_ece_m + 0.25 * sh_ygr_m;

Actuarial_CBAx_Mirror_CE     = min(Total_Mir_CE(end), ...
    (1.0 - phi_pipe_m) .* (Net_Fiscal_Outlay_Mirror_CE + phi_1s_m .* fwd_pot_m) + phi_pipe_m .* Total_Mir_CE);
Actuarial_CBAx_Kahui_CE      = min(Total_Kahui_CE(end), ...
    (1.0 - phi_pipe_m) .* (Net_Fiscal_Outlay_Kahui_CE  + (sh_enr_m .^ 0.75) .* min(1.0, Yr_Mir / 12.0) .* fwd_pot_m) + phi_pipe_m .* Total_Kahui_CE);
Actuarial_CBAx_Arts_Kahui_CE = min(Total_Arts_Kahui_CE(end), ...
    (1.0 - phi_pipe_m) .* (Net_Fiscal_Outlay_Arts_Kahui_CE + (sh_enr_m .^ 0.75) .* min(1.0, Yr_Mir / 12.0) .* fwd_pot_E) + phi_pipe_m .* Total_Arts_Kahui_CE);
Actuarial_CBAx_Mirror_BNZD   = Actuarial_CBAx_Mirror_CE * NZD_Per_CE;

Yr_Fine               = linspace(-3, 60, 631)';
s60_fine              = max(0.0, Yr_Fine) / 60.0;
d0_gdp                = Params.Debt0_PctGDP;
d60_gdp               = Params.Debt60_Delta_PctGDP;
d_curv                = Params.Debt_Curvature;
Debt_LTFM_Stock_Fine  = d0_gdp + d60_gdp * (s60_fine .^ d_curv);
d_curv_m1             = round((d_curv - 1.0) * 1e6) / 1e6;
dDebt_dt_PctGDP_Fine  = -d60_gdp * (d_curv / 60.0) * (s60_fine .^ d_curv_m1);
LTFM_Ann_Deficit_BNZD = dDebt_dt_PctGDP_Fine * (GDP_Sel_BNZD / 100.0);
LTFM_Ann_Deficit_CE   = LTFM_Ann_Deficit_BNZD / NZD_Per_CE;
LTFM_Ann_Deficit_CE(Yr_Fine < 0)   = 0.0;
LTFM_Ann_Deficit_BNZD(Yr_Fine < 0) = 0.0;

LTFM_Ann_Flow_CE_Mir   = interp1(Yr_Fine, LTFM_Ann_Deficit_CE,   Yr_Mir, 'pchip');
LTFM_Ann_Flow_BNZD_Mir = interp1(Yr_Fine, LTFM_Ann_Deficit_BNZD, Yr_Mir, 'pchip');
Debt_LTFM_Stock_Mir    = interp1(Yr_Fine, Debt_LTFM_Stock_Fine,  Yr_Mir, 'pchip');

% Preserves all 21 existing Table 20 columns + appends the 5 Arts-Enabled columns cleanly!
T20 = table(Yr_Mir, Total_Mir_CE, Total_Mir_CE * NZD_Per_CE, ...
    sum(Pos_11_Mir(:, ~Is_Wedge), 2), sum(Pos_11_Mir(:, Is_Wedge), 2), ...
    Neg_4Investments_CE(:,1), Neg_4Investments_CE(:,2), Neg_4Investments_CE(:,3), Neg_4Investments_CE(:,4), ...
    Gross_Investment_Mirror_CE, Gross_Investment_Mirror_BNZD, ...
    Net_Fiscal_Outlay_Mirror_CE, Actuarial_CBAx_Mirror_CE, Actuarial_CBAx_Mirror_BNZD, ...
    Total_Kahui_CE, Gross_Inv_Kahui_CE, Net_Fiscal_Outlay_Kahui_CE, Actuarial_CBAx_Kahui_CE, ...
    LTFM_Ann_Flow_CE_Mir, LTFM_Ann_Flow_BNZD_Mir, Debt_LTFM_Stock_Mir, ...
    Arts_Cap_Mir_CE, Total_Arts_Kahui_CE, Neg_JoinerPassport_CE, Net_Fiscal_Outlay_Arts_Kahui_CE, Actuarial_CBAx_Arts_Kahui_CE, ...
    'VariableNames', {'Year', 'Total_Welfare_Gain_CE_Pct', 'Total_Welfare_Equiv_BNZD_Yr', ...
    'Isolated_Factors_Sum_CE', 'Synergy_Wedges_Sum_CE', ...
    'MirrorInv1_Universal_ECE_CE', 'MirrorInv2_Tuakana_Mentoring_CE', ...
    'MirrorInv3_YouthGrant_CE', 'MirrorInv4_GeoTransfer_CE', ...
    'Total_Gross_Inv_Mirror_CE_Pct', 'Total_Gross_Inv_Mirror_BNZD_Yr', ...
    'Net_Unrecovered_Outlay_Mirror_CE', 'Actuarial_CBAx_Net_CE_Pct', 'Actuarial_CBAx_Net_BNZD_Yr', ...
    'Total_TeKahuiWaka_Welfare_CE_Pct', 'Total_Gross_Inv_TeKahuiWaka_CE_Pct', ...
    'Net_Unrecovered_Outlay_TeKahuiWaka_CE', 'Actuarial_CBAx_TeKahuiWaka_CE_Pct', ...
    'LTFM_Annual_Deficit_Flow_CE_Pct', 'LTFM_Annual_Deficit_Flow_BNZD_Yr', 'LTFM_Cumulative_Debt_PctGDP', ...
    'ArtsCivic_Cap_CE_Pct', 'ArtsEnabled_Total_Welfare_CE_Pct', ...
    'MirrorInv2E_JoinerPassport_CE', 'Net_Unrecovered_Outlay_Arts_CE', 'Actuarial_CBAx_Arts_CE_Pct'});

L = struct();
L.Params               = Params;
L.AnchorTag            = Params.Calibration_Anchor;
L.Profile_ID           = Params.Profile_ID;
L.Target_Region        = r_sel;
L.Col_Idx              = col_idx;
L.enable_arts          = enable_arts;
L.u_civic              = u_civic;
L.enable_exergy        = enable_exergy;
L.u_exergy             = u_exergy;
L.cerf_outlay_share    = cerf_sh;
L.capex_passthrough_sh = capex_pass_sh;
L.l09_exergy_bop_sh    = l09_bop_sh;
L.Neg_Inv4a_Geo_Kh_CE        = Neg_Inv4a_Geo_Kh_CE;
L.Neg_Inv4b_CERF_Kh_CE       = Neg_Inv4b_CERF_Kh_CE;
L.Neg_Inv4a_Geo_Mir_CE       = Neg_Inv4a_Geo_Mir_CE;
L.Neg_Inv4b_CERF_Mir_CE      = Neg_Inv4b_CERF_Mir_CE;
L.Pos_6a_Geo_Kahui           = Pos_6a_Geo_Kahui;
L.Pos_6b_ExergyCore_Kahui    = Pos_6b_ExergyCore_Kahui;
L.Pos_8_Net_Kahui            = Pos_8_Net_Kahui;
L.Pos_Exergy_Hatched_Kh_CE   = Pos_Exergy_Hatched_Kh_CE;
L.Pos_Exergy_Hatched_Mir_CE  = Pos_Exergy_Hatched_Mir_CE;
L.Pos_Arts_1s_Mir            = Pos_Arts_1s_Mir;
L.Total_Full_Mir_CE          = Total_Mir_CE + sum(Pos_Arts_1s_Mir, 2) + Pos_Exergy_Hatched_Mir_CE;
L.Exergy_Net_Dividend_Kh_BCurr = Exergy_Net_Dividend_Kh_BCurr;
L.Exergy_Net_Dividend_Kh_CE  = Exergy_Net_Dividend_Kh_CE;
L.Exergy_Bellman_Booked_Kh_CE= Exergy_Bellman_Booked_Kh_CE;
L.Total_Full_Kahui_CE        = Total_Full_Kahui_CE;
L.Total_ExergyOnly_Kahui_CE  = Total_ExergyOnly_Kahui_CE;
L.Pos_13_Mir                 = Pos_13_Mir;
L.Pos_13_Kahui               = Pos_13_Kahui;
L.Neg_6_Mir_Split            = Neg_6_Mir_Split;
L.Neg_6_Kahui_Split          = Neg_6_Kahui_Split;
L.Table20B_BoxScore          = T20B_BoxScore;
L.Pop_Weights          = Pop_Weights;
L.NZD_Per_CE           = NZD_Per_CE;
L.Curr_Per_CE          = NZD_Per_CE;
L.Currency_ISO         = Params.Currency_ISO;
L.Pension_Label        = Params.Pension_Label;
L.Tax_Labor_Label      = Params.Tax_Labor_Label;
L.Reform_Brand_Label   = Params.Reform_Brand_Label;
L.Fiscal_Baseline_Label     = Params.Fiscal_Baseline_Label;
L.Actuarial_Framework_Label = Params.Actuarial_Framework_Label;
L.Joiner_Passport_Label     = Params.Joiner_Passport_Label;
L.req_tax_pct          = req_tax_pct;
L.Debt0_PctGDP         = d0_gdp;
L.Debt60_Delta_PctGDP  = d60_gdp;
L.Debt_Curvature       = d_curv;
L.sh_ygr_base0         = sh_ygr_base0;
L.t_join               = t_join;
L.box25_label          = box25_label;
L.tier4_hdr            = tier4_hdr;
L.Layer_Codes          = Layer_Codes;
L.Layer_Legend_Labels  = Layer_Legend_Labels;
L.Is_Wedge             = Is_Wedge;
L.Iso_Idx              = Iso_Idx;
L.Wed_Idx              = Wed_Idx;
L.SS1_Target_Reg       = SS1_Target_Reg;
L.SS2_Target_Reg       = SS2_Target_Reg;
L.T1_Source            = HT_Res.T1_Source;
L.SS1_11x5             = SS1_11x5;
L.SS2_11x5             = SS2_11x5;
L.SS2_Nat_11           = SS2_Nat_11;
L.SS1_Sel_11           = SS1_Sel_11;
L.SS2_Sel_11           = SS2_Sel_11;
L.SS2_Sel_Total        = SS2_Sel_Total;
L.Arts_SS1_5           = Arts_SS1_5;
L.Arts_SS2_5           = Arts_SS2_5;
L.Arts_SS1_Sel         = Arts_SS1_Sel;
L.Arts_SS2_Sel         = Arts_SS2_Sel;
L.Yr_Grid              = Yr_Grid;
L.Traj_11              = Traj_11;
L.Traj_11_1Shot        = Traj_11_1Shot;
L.Traj_Arts            = Traj_Arts;
L.YGr_Early_Share_Grid = YGr_Early_Share_Grid;
L.Total_Traj_CE        = Total_Traj_CE;
L.Arts_Cap_Traj_CE     = Arts_Cap_Traj_CE;
L.Total_Arts_Traj_CE   = Total_Arts_Traj_CE;
L.Iso_Only_Traj_CE     = Iso_Only_Traj_CE;
L.Total_1Shot_Grid     = Total_1Shot_Grid;
L.Yr_Mir               = Yr_Mir;
L.Pos_12_Mir           = Pos_12_Mir;
L.Pos_12_Kahui         = Pos_12_Kahui;
L.Pos_Arts_Mir         = Pos_Arts_Mir;
L.Neg_5_Mir            = Neg_5_Mir;
L.Neg_5_Kahui          = Neg_5_Kahui;
L.Neg_JoinerPassport_CE= Neg_JoinerPassport_CE;
L.Total_Mir_CE         = Total_Mir_CE;
L.Total_Kahui_CE       = Total_Kahui_CE;
L.Total_Arts_Kahui_CE  = Total_Arts_Kahui_CE;
L.Net_Fiscal_Outlay_Mirror_CE     = Net_Fiscal_Outlay_Mirror_CE;
L.Net_Fiscal_Outlay_Kahui_CE      = Net_Fiscal_Outlay_Kahui_CE;
L.Net_Fiscal_Outlay_Arts_Kahui_CE = Net_Fiscal_Outlay_Arts_Kahui_CE;
L.Actuarial_CBAx_Mirror_CE        = Actuarial_CBAx_Mirror_CE;
L.Actuarial_CBAx_Kahui_CE         = Actuarial_CBAx_Kahui_CE;
L.Actuarial_CBAx_Arts_Kahui_CE    = Actuarial_CBAx_Arts_Kahui_CE;
L.Yr_Fine              = Yr_Fine;
L.LTFM_Ann_Deficit_CE  = LTFM_Ann_Deficit_CE;
L.LTFM_Ann_Deficit_BNZD= LTFM_Ann_Deficit_BNZD;
L.Debt_LTFM_Stock_Fine = Debt_LTFM_Stock_Fine;
L.Table19              = T19;
L.Table19E             = T19E;
L.Table20              = T20;
end
