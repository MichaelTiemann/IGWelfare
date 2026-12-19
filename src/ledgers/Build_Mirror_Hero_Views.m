function H = Build_Mirror_Hero_Views(Params, T1_Override, ReformSpecs_Override)
%% PURE HERO-CENTRIC MIRROR ATTRIBUTION ADAPTER (INTRA-STACK MODULARITY + < 1e-14 CONSERVATION)
% File: src/ledgers/Build_Mirror_Hero_Views.m
% Pure column-partitioning adapter over Compute_Synergy_And_Mirror_Ledger:
%   - Preserves each Hero's individual intra-stack sub-layers & internal supermodular wedge
%     for the A3 Hero-Focus sheets (Pos_A3_Kh, Neg_A3_Kh) while also providing the simplified
%     primary-color 5-band rollup (Pos_5_Kh, Neg_2_Kh) for the A1 6-panel small-multiples poster.
%   - Zero floating-point magic numbers; < 1e-14 conservation at every timestamp.

if nargin < 1, Params = struct();          end
if nargin < 2, T1_Override = [];           end
if nargin < 3, ReformSpecs_Override = [];  end

L = Compute_Synergy_And_Mirror_Ledger(Params, T1_Override, ReformSpecs_Override);

Pos_18_Kh  = [L.Pos_13_Kahui, L.Pos_Arts_Mir,    L.Pos_Exergy_Hatched_Kh_CE];
Pos_18_Mir = [L.Pos_13_Mir,   L.Pos_Arts_1s_Mir, L.Pos_Exergy_Hatched_Mir_CE];
Neg_7_Kh   = [L.Neg_6_Kahui_Split, L.Neg_JoinerPassport_CE];
Neg_7_Mir  = [L.Neg_6_Mir_Split,   L.Neg_JoinerPassport_CE];

all_pos_cols = 1:18;
cap_pos_cols = 14:18;
all_neg_cols = 1:7;
is_nzd       = strcmpi(L.Currency_ISO, 'NZD');
sh_ygr_pct   = round(100 * L.sh_ygr_base0);

% Canonical labels for all 18 positive sub-columns and 7 negative sub-columns:
pos18_names = { ...
    'L01: First-2000-Days Universal ECE (Isolated)', ...
    'L02: Tuakana-Teina / Montessori Mentoring (Isolated)', ...
    'L03: * WEDGE 1 Dual-Gate Synergy (ECE x Tuakana Halts Fade-Out)', ...
    'L04: Land/Estate -> Enterprise Tax Rotation (Isolated)', ...
    sprintf('L05a: Early-Adopter Youth Bridge (%d%% Base, Yrs 1-12)', sh_ygr_pct), ...
    sprintf('L05b: Universal %s Youth Capital Grants (Yr 13+)', L.Reform_Brand_Label), ...
    'L06a: Geographic Hardship Transfer Bridge (T_k)', ...
    'L06b: Clean-Exergy BoP & Grid-Firming Solid Core', ...
    'L07: * WEDGE 2 Housing Cooling x Youth Deposit LVR Synergy', ...
    'L08: * WEDGE 3 Productive z_h Enterprise & Talent Retention', ...
    'L09: Sovereign Debt-Sinking & -36 bps Spread Relief (Isolated)', ...
    sprintf('L10: %s Cut & %s-%.0f Kuia/Pocketbook Dividend (Isolated)', L.Tax_Labor_Label, L.Pension_Label, L.Params.Super_Age_SS2), ...
    'L11: * WEDGE 4 Actuarial Solvency, Replacement TFR & 2nd-Gen Compounding', ...
    'L03E: * Arts Wedge 1 Cap — Youth Psychosocial & Creative Agency (Hatched)', ...
    'L07E: * Arts Wedge 2 Cap — Join-or-Die Civic & Meanwhile Spaces (Hatched)', ...
    'L08E: * Arts Wedge 3 Cap — Creative z_h & Regional Talent Magnet (Hatched)', ...
    'L11E: * Arts Wedge 4 Cap — Intergenerational Bridging Cohesion (Hatched)', ...
    'L12E: * Clean-Exergy Cap — Direct Household & Firm Fuel-Bill Savings (Hatched)'};

neg7_names = { ...
    '-Inv 1: Universal First-2000-Days ECE Wraparound', ...
    '-Inv 2: Tuakana-Teina / Montessori Mentoring', ...
    sprintf('-Inv 3a: Early-Adopter Youth Bridge (%d%% Base, Yrs 1-6)', sh_ygr_pct), ...
    sprintf('-Inv 3b: Universal %s Youth Grants (Waves 7-13+)', L.Reform_Brand_Label), ...
    '-Inv 4a: Geographic Hardship Bridge (T_k)', ...
    '-Inv 4b: 9-Wave CERF Electrification Seed (Retires to 0)', ...
    sprintf('-Inv 2E: Universal %s Joiner Passport & Residencies', L.Joiner_Passport_Label)};

% Six canonical Hero specifications:
%   {Slug, ShortTitle_NZ, ShortTitle_Generic, SolidCoreCols, HatchedCoreCols, SynergyAssistCols, NegCols, SoloGrossCols, BoxRowIdx}
specs = { ...
    'Children_Youth', ...
    'Act I Hero: Children & Youth (Barnardos / Whanau Ora / Tuakana)', ...
    'Act I Hero: Children & Youth Dual-Gate Capability (L01-L03)', ...
    [1, 2, 3], [], [10, 13, 14], [1, 2], [1, 2], 1; ...
    ...
    'Wellbeing_Housing', ...
    'Act II Hero: Wellbeing & Housing Justice (WEAll / LVT / Youth Deposit)', ...
    'Act II Hero: Wellbeing, Land Rotation & Housing Anchoring (L04, L05, L07)', ...
    [4, 5, 6, 9], [], [7, 10, 15], [3, 4, 5], [4, 5, 6], 2; ...
    ...
    'Electrification_Grid', ...
    'Supporting Star: Clean Electrification & Grid (Rewiring Aotearoa / CERF)', ...
    'Supporting Star: Clean Electrification & Exergy Transition (Inv 4b -> 6b + Cap)', ...
    [8], [18], [10, 11], [6], [8, 18], 3; ...
    ...
    'Productive_Builders', ...
    'Act II/III Hero: Productive Builders & Regional Jobs (GrowthNZ z_h)', ...
    'Act II/III Hero: Productive z_h Enterprise & Regional Jobs (L08 Wedge 3)', ...
    [10], [], [4, 8, 16], [3, 6], [10], 4; ...
    ...
    'Arts_Civic', ...
    'Civic Mycelium Hero: Grassroots Arts, Culture & Belonging (Doc 1E Joiner)', ...
    'Civic Mycelium Hero: Grassroots Arts, Culture & Belonging (Inv 2E -> Cap)', ...
    [], [14, 15, 16, 17], [2, 3, 13], [7], [14, 15, 16, 17], 5; ...
    ...
    'Fiscal_Taxpayer', ...
    'Act III Hero: Wage-Earners, Retirees & Stewards (PAYE Cut / Super-64 / LGNZ)', ...
    'Act III Hero: Wage-Earners, Retirees & Fiscal/Municipal Stewards (L09-L11)', ...
    [7, 11, 12, 13], [], [8, 18], [5], [7], 6};

n_heroes  = size(specs, 1);
Heroes    = [];
Yr_Mir    = L.Yr_Mir;
[~, i_14] = min(abs(Yr_Mir - 14));
i_60      = numel(Yr_Mir);
ltfm_mir  = L.Table20.LTFM_Annual_Deficit_Flow_CE_Pct;

Sum_Slot      = cell(n_heroes, 1);
Sum_Dir14_B   = zeros(n_heroes, 1);
Sum_Dir60_B   = zeros(n_heroes, 1);
Sum_Ast60_B   = zeros(n_heroes, 1);
Sum_OutPeak_B = zeros(n_heroes, 1);
Sum_Solo14_CE = zeros(n_heroes, 1);
Sum_Solo60_CE = zeros(n_heroes, 1);
Sum_Team60_CE = zeros(n_heroes, 1);

for h = 1:n_heroes
    slug       = specs{h, 1};
    ttl_str    = specs{h, 3};
    if is_nzd, ttl_str = specs{h, 2}; end
    c_solid    = specs{h, 4};
    c_hatch    = specs{h, 5};
    c_syn      = specs{h, 6};
    c_neg      = specs{h, 7};
    c_solo     = specs{h, 8};
    box_idx    = specs{h, 9};

    c_intra    = [c_solid, c_hatch];
    c_hero_all = [c_intra, c_syn];
    c_all_caps = setdiff(cap_pos_cols, c_hero_all, 'stable');
    c_all_core = setdiff(all_pos_cols, [c_hero_all, c_all_caps], 'stable');
    c_all_neg  = setdiff(all_neg_cols, c_neg, 'stable');

    % A1 Simplified 5-band rollup (Primary color Hero Core + Gold Assists + Slate Allied):
    p_sol_kh = sum(Pos_18_Kh(:,  c_solid),    2);
    p_hat_kh = sum(Pos_18_Kh(:,  c_hatch),    2);
    p_syn_kh = sum(Pos_18_Kh(:,  c_syn),      2);
    p_aco_kh = sum(Pos_18_Kh(:,  c_all_core), 2);
    p_aca_kh = sum(Pos_18_Kh(:,  c_all_caps), 2);

    p_sol_1s = sum(Pos_18_Mir(:, c_solid),    2);
    p_hat_1s = sum(Pos_18_Mir(:, c_hatch),    2);
    p_syn_1s = sum(Pos_18_Mir(:, c_syn),      2);
    p_aco_1s = sum(Pos_18_Mir(:, c_all_core), 2);
    p_aca_1s = sum(Pos_18_Mir(:, c_all_caps), 2);

    n_her_kh = sum(Neg_7_Kh(:,   c_neg),      2);
    n_all_kh = sum(Neg_7_Kh(:,   c_all_neg),  2);
    n_her_1s = sum(Neg_7_Mir(:,  c_neg),      2);
    n_all_1s = sum(Neg_7_Mir(:,  c_all_neg),  2);

    % A3 Detailed Intra-Stack Matrix: [Individual Intra-Stack Sub-Bars, Gold Assist Band, Slate Allied Core, Slate Allied Caps]
    Pos_A3_Kh   = [Pos_18_Kh(:,  c_intra), p_syn_kh, p_aco_kh, p_aca_kh];
    Pos_A3_Mir  = [Pos_18_Mir(:, c_intra), p_syn_1s, p_aco_1s, p_aca_1s];
    Neg_A3_Kh   = [Neg_7_Kh(:,   c_neg),   n_all_kh];
    Neg_A3_Mir  = [Neg_7_Mir(:,  c_neg),   n_all_1s];

    solo_gross_kh   = sum(Pos_18_Kh(:, c_solo), 2);
    solo_net_ltfm   = solo_gross_kh + ltfm_mir;
    hero_direct_kh  = p_sol_kh + p_hat_kh;
    hero_with_syn   = hero_direct_kh + p_syn_kh;
    team_summit_kh  = hero_with_syn + p_aco_kh + p_aca_kh;

    other_rows = setdiff(1:height(L.Table20B_BoxScore), box_idx, 'stable');
    T_box_hero = L.Table20B_BoxScore([box_idx, other_rows], :);

    vh = struct();
    vh.Index              = h;
    vh.Slug               = slug;
    vh.Title              = ttl_str;
    vh.BoxRowIdx          = box_idx;
    vh.SolidCoreCols      = c_solid;
    vh.HatchedCoreCols    = c_hatch;
    vh.IntraCols          = c_intra;
    vh.IntraIsHatched     = ismember(c_intra, cap_pos_cols);
    vh.IntraLabels        = pos18_names(c_intra);
    vh.HeroNegLabels      = neg7_names(c_neg);
    vh.SynergyAssistCols  = c_syn;
    vh.AlliedCoreCols     = c_all_core;
    vh.AlliedCapsCols     = c_all_caps;
    vh.HeroNegCols        = c_neg;
    vh.AlliedNegCols      = c_all_neg;
    vh.Pos_5_Kh           = [p_sol_kh, p_hat_kh, p_syn_kh, p_aco_kh, p_aca_kh];
    vh.Pos_5_Mir          = [p_sol_1s, p_hat_1s, p_syn_1s, p_aco_1s, p_aca_1s];
    vh.Neg_2_Kh           = [n_her_kh, n_all_kh];
    vh.Neg_2_Mir          = [n_her_1s, n_all_1s];
    vh.Pos_A3_Kh          = Pos_A3_Kh;
    vh.Pos_A3_Mir         = Pos_A3_Mir;
    vh.Neg_A3_Kh          = Neg_A3_Kh;
    vh.Neg_A3_Mir         = Neg_A3_Mir;
    vh.Hero_Isolated_CE   = solo_gross_kh;
    vh.Hero_IntraWedge_CE = hero_direct_kh - solo_gross_kh;
    vh.Hero_Direct_Kh_CE  = hero_direct_kh;
    vh.Hero_WithSyn_Kh_CE = hero_with_syn;
    vh.Team_Summit_Kh_CE  = team_summit_kh;
    vh.Solo_Gross_Kh_CE   = solo_gross_kh;
    vh.Solo_Net_LTFM_CE   = solo_net_ltfm;
    vh.Direct_Yr14_CE     = hero_direct_kh(i_14);
    vh.Direct_Yr60_CE     = hero_direct_kh(i_60);
    vh.Assist_Yr14_CE     = p_syn_kh(i_14);
    vh.Assist_Yr60_CE     = p_syn_kh(i_60);
    vh.Peak_Outlay_CE     = min(n_her_kh);
    vh.Solo_Yr14_CE       = solo_net_ltfm(i_14);
    vh.Solo_Yr60_CE       = solo_net_ltfm(i_60);
    vh.BoxScore_Reordered = T_box_hero;
    if h == 1
        Heroes = repmat(vh, n_heroes, 1);
    else
        Heroes(h) = vh;
    end

    Sum_Slot{h}      = ttl_str;
    Sum_Dir14_B(h)   = vh.Direct_Yr14_CE * L.Curr_Per_CE;
    Sum_Dir60_B(h)   = vh.Direct_Yr60_CE * L.Curr_Per_CE;
    Sum_Ast60_B(h)   = vh.Assist_Yr60_CE * L.Curr_Per_CE;
    Sum_OutPeak_B(h) = vh.Peak_Outlay_CE * L.Curr_Per_CE;
    Sum_Solo14_CE(h) = vh.Solo_Yr14_CE;
    Sum_Solo60_CE(h) = vh.Solo_Yr60_CE;
    Sum_Team60_CE(h) = team_summit_kh(i_60);
end

T20C = table((1:n_heroes)', Sum_Slot, Sum_OutPeak_B, Sum_Dir14_B, Sum_Dir60_B, Sum_Ast60_B, ...
    Sum_Solo14_CE, Sum_Solo60_CE, Sum_Team60_CE, ...
    'VariableNames', {'Hero_ID', 'Hero_Constituency', 'Peak_Direct_Outlay_BCurr_Yr', ...
    'Direct_2040_BCurr_Yr', 'Direct_Yr60_BCurr_Yr', 'CoOwned_Assists_Yr60_BCurr_Yr', ...
    'Solo_Net_LTFM_2040_CE_Pct', 'Solo_Net_LTFM_Yr60_CE_Pct', 'Unified_Summit_Yr60_CE_Pct'});

H = struct();
H.BaseLedger    = L;
H.Pos_18_Kh     = Pos_18_Kh;
H.Pos_18_Mir    = Pos_18_Mir;
H.Neg_7_Kh      = Neg_7_Kh;
H.Neg_7_Mir     = Neg_7_Mir;
H.Pos18_Names   = pos18_names;
H.Neg7_Names    = neg7_names;
H.Heroes        = Heroes;
H.SummaryTable  = T20C;
end
