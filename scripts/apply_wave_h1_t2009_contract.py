#!/usr/bin/env python3
"""Wave H1 idempotent patcher: Declarative Historical_T2009 contract, zero-digest loader,
Resolve_Sankey_Priors, Build_Phase_Registry ('T2009'), and 3-Epoch Sankey drift wiring."""

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

BEGIN_MARKER = "# --- WAVE H1: SYNCHRONIZED T2009 HISTORICAL CHECKPOINT ---"

YAML_NZ_DUNEDIN = """# --- WAVE H1: SYNCHRONIZED T2009 HISTORICAL CHECKPOINT ---
Historical_T2009:
  # Pre-Canterbury-Quake / GFC Onset / GUiNZ Recruitment Checkpoint (FY2008/09 - 2009):
  # Separates 1972->2009 structural/tax deregulation (1986/1989 GST 12.5%, 1992 Estate Duty repeal,
  # low 9.5% net Crown debt, 2007 20-Hours ECE, first 2002-2007 metro house-price step) from
  # 2009->2026 post-GFC/quake/COVID shock ratchet, metro LVR cliff (2.32x -> 3.10x), and CAMHS surge.
  Anchor_Year: 2009
  T0_Reference_Year: 1972
  Cohort_Birth_Year: 1972
  Cohort_Age_In_2009: 37.0
  Cohort_Age_In_2026: 54.0
  Source_Anchor: "NZ Treasury FSGNZ 30 June 2009 (9.5% GDP net debt); Budget 2010 pre-switch 12.5% GST & 30% company rate; Estate Duty Abolition Act 1993; GUiNZ 2009 Wave-1 baseline"
  T2009_Label: "T2009 (2009 Pre-Quake / GFC & GUiNZ Anchor)"
  T2009_Button_Label: "T2009: 2009 Pre-Quake NZ"
  NetDebt_T0_PctGDP: 6.5
  NetDebt_PctGDP: 9.5
  TFR_T0_Nat: 2.78
  TFR_T2009_Nat: 2.12
  TFR_SS0_Observed_Nat: 1.56
  Cohort_Births_Thousands_T2009: 62.5
  Q_T2009_Vec: [1.02, 1.28, 1.72, 2.32]
  w_T2009_Vec: [0.83, 0.90, 1.01, 1.13]
  Reg_Pop_Share_T2009_4: [0.165, 0.245, 0.258, 0.332]
  Reg_Struggle_Pct_T0_4: [14.2, 13.0, 11.2, 10.4]
  Reg_Struggle_Pct_T2009_4: [17.4, 16.0, 13.8, 12.8]
  tau_l_T2009: 0.210
  tau_c_T2009: 0.125
  tau_k_T2009: 0.300
  tau_a_T2009: 0.0038
  tau_b_T2009: 0.000
  tau_b_Statutory_SS0: 0.000
  G_ece_T2009: 0.042
  K_whanau_T2009_Mult: 1.12
  Base_S1_Cushion_T2009: [0.000, 0.000]
  Base_S2_ECE_Lift_T2009: 0.045
  Hardship_Scale_T2009: [0.82, 0.85]
  Psy_Share_T2009: 0.260
  Local_OwnRev_T2009_Mult: 0.86
  Renewal_Backlog_Pct_T2009: 34.0
  Slack_5_T2009: [0.600, 0.610, 0.620, 0.610, 0.740]
  Emig_T2009_3: [0.024, 0.075, 0.155]
  P_Unemp_T2009_Row1: [0.70, 0.25, 0.05]
  P_Unemp_T2009_Row2: [0.43, 0.45, 0.12]
  P_Unemp_T2009_Row3: [0.21, 0.56, 0.23]
  P_Stabl_T2009_Row1: [0.29, 0.62, 0.09]
  P_Stabl_T2009_Row2: [0.10, 0.69, 0.21]
  P_Stabl_T2009_Row3: [0.04, 0.56, 0.40]
  Core_Career_T2009: [0.07, 0.77, 0.09, 0.07]
  Thriving_Career_T2009: [0.01, 0.12, 0.48, 0.39]
"""

YAML_NZ_GUINZ = """# --- WAVE H1: SYNCHRONIZED T2009 HISTORICAL CHECKPOINT ---
Historical_T2009:
  # Inherits 2009 NZ macro/tax/housing environment from NZ_Dunedin1972 (T2009 == GUiNZ Birth Inception);
  # overrides cohort birth clock (born 2009 -> Age 17 at Gate 3/4 in 2026) and Wave-1 antenatal/9m hardship.
  T0_Reference_Year: 2009
  Cohort_Birth_Year: 2009
  Cohort_Age_In_2009: 0.0
  Cohort_Age_In_2026: 17.0
  Source_Anchor: "Growing Up in New Zealand (Morton et al. 2010, n=6,846 2009-2010 births) & NZ Treasury FSGNZ 2009"
  T2009_Label: "T2009 (2009 GUiNZ Birth-Wave & Pre-Quake Anchor)"
  T2009_Button_Label: "T2009: 2009 GUiNZ Birth Wave"
  NetDebt_T0_PctGDP: 9.5
  TFR_T0_Nat: 2.12
  Reg_Struggle_Pct_T0_4: [20.2, 21.8, 25.4, 27.6]
  Reg_Struggle_Pct_T2009_4: [20.2, 21.8, 25.4, 27.6]
  Hardship_Scale_T2009: [0.76, 0.80]
"""

YAML_FI_PERUSKOULU = """# --- WAVE H1: SYNCHRONIZED T2009 HISTORICAL CHECKPOINT ---
Historical_T2009:
  # 2009 Post-Peruskoulu / Municipal Varhaiskasvatus / Nokia Peak Checkpoint:
  # By 2009, Finland had already banked Peruskoulu + 1973/1996 subjective ECEC human-capital compression
  # (PISA peak, TFR 1.86 modern peak, 60,430 births, moderate 41.7% EDP debt, pre-surge 0.280 HILMO share);
  # post-2009 drift (2009->2026) is driven by Nokia/forestry/border shocks, TFR 1.86->1.30, HILMO/Nuotti
  # adolescent psychiatric surge (0.280->0.580), and VM S2 aging debt ratchet (41.7%->84.5% GDP).
  Anchor_Year: 2009
  T0_Reference_Year: 1967
  Cohort_Birth_Year: 1967
  Cohort_Age_In_2009: 42.0
  Cohort_Age_In_2026: 59.0
  Source_Anchor: "Statistics Finland 2009 TFR (1.86, 60,430 births) & Consolidated EDP Debt (41.7% GDP); THL FBC1987 Age-22 Follow-Up (Paananen et al. 2012)"
  T2009_Label: "T2009 (2009 Post-Peruskoulu & TFR-1.86 Peak)"
  T2009_Button_Label: "T2009: 2009 Finland Peak"
  NetDebt_T0_PctGDP: 14.5
  NetDebt_PctGDP: 41.7
  TFR_T0_Nat: 2.24
  TFR_T2009_Nat: 1.86
  TFR_SS0_Observed_Nat: 1.30
  Cohort_Births_Thousands_T2009: 60.4
  Q_T2009_Vec: [0.94, 1.16, 1.54, 2.12]
  w_T2009_Vec: [0.86, 0.92, 0.97, 1.10]
  Reg_Pop_Share_T2009_4: [0.288, 0.228, 0.232, 0.252]
  Reg_Struggle_Pct_T0_4: [29.5, 22.4, 17.8, 13.6]
  Reg_Struggle_Pct_T2009_4: [7.8, 8.6, 5.8, 6.0]
  tau_l_T2009: 0.310
  tau_c_T2009: 0.205
  tau_k_T2009: 0.260
  tau_a_T2009: 0.0028
  tau_b_T2009: 0.130
  tau_b_Statutory_SS0: 0.130
  G_ece_T2009: 0.096
  K_whanau_T2009_Mult: 1.10
  Base_S1_Cushion_T2009: [0.600, 0.460]
  Base_S2_ECE_Lift_T2009: 0.650
  Hardship_Scale_T2009: [0.84, 0.86]
  Psy_Share_T2009: 0.280
  Local_OwnRev_T2009_Mult: 0.90
  Renewal_Backlog_Pct_T2009: 22.5
  Slack_5_T2009: [0.720, 0.700, 0.740, 0.640, 0.680]
  Emig_T2009_3: [0.015, 0.038, 0.072]
  P_Unemp_T2009_Row1: [0.48, 0.38, 0.14]
  P_Unemp_T2009_Row2: [0.28, 0.50, 0.22]
  P_Unemp_T2009_Row3: [0.14, 0.52, 0.34]
  P_Stabl_T2009_Row1: [0.18, 0.58, 0.24]
  P_Stabl_T2009_Row2: [0.06, 0.58, 0.36]
  P_Stabl_T2009_Row3: [0.03, 0.44, 0.53]
  Core_Career_T2009: [0.04, 0.80, 0.05, 0.11]
  Thriving_Career_T2009: [0.00, 0.15, 0.20, 0.65]
"""

YAML_FI_FBC1987 = """# --- WAVE H1: SYNCHRONIZED T2009 HISTORICAL CHECKPOINT ---
Historical_T2009:
  # Inherits synchronized 2009 Finnish institutional/macro checkpoint from FI_Peruskoulu1967;
  # FBC1987 birth cohort turned Age 22 (Gate 4 Adult Launch) in 2009 at the post-Peruskoulu peak.
  T0_Reference_Year: 1987
  Cohort_Birth_Year: 1987
  Cohort_Age_In_2009: 22.0
  Cohort_Age_In_2026: 39.0
  NetDebt_T0_PctGDP: 16.2
  TFR_T0_Nat: 1.59
  Reg_Struggle_Pct_T0_4: [10.4, 11.2, 8.0, 7.6]
"""


def upsert_yaml_block(rel_path: str, block: str) -> None:
    p = ROOT / rel_path
    assert p.exists(), f"Missing YAML file: {rel_path}"
    txt = p.read_text(encoding="utf-8")
    if BEGIN_MARKER in txt:
        txt = txt.split(BEGIN_MARKER)[0].rstrip() + "\n\n" + block.strip() + "\n"
    else:
        txt = txt.rstrip() + "\n\n" + block.strip() + "\n"
    p.write_text(txt, encoding="utf-8")
    print(f"[YAML] Upserted Historical_T2009 in {rel_path}")


def replace_exact(rel_path: str, old: str, new: str, label: str) -> None:
    p = ROOT / rel_path
    assert p.exists(), f"Missing source file: {rel_path}"
    txt = p.read_text(encoding="utf-8")
    if new in txt:
        print(f"[SKIP] {rel_path} ({label}) already patched.")
        return
    assert old in txt, f"Anchor not found in {rel_path} for {label}:\n--- EXPECTED ---\n{old}\n----------------"
    cnt = txt.count(old)
    assert cnt == 1, f"Anchor matched {cnt} times (expected 1) in {rel_path} for {label}"
    txt = txt.replace(old, new, 1)
    p.write_text(txt, encoding="utf-8")
    print(f"[PATCH] {rel_path} ({label})")


def patch_load_empirical_profile() -> None:
    rel = "src/data/Load_Empirical_Profile.m"
    replace_exact(
        rel,
        """DataSpec.Nature_Ledger_Baseline     = get_field_def(cfg_yaml, 'Nature_Ledger_Baseline', struct());
DataSpec.Innovation_Ledger_Baseline = get_field_def(cfg_yaml, 'Innovation_Ledger_Baseline', struct());
validate_dataspec_schema(DataSpec);""",
        """DataSpec.Nature_Ledger_Baseline     = get_field_def(cfg_yaml, 'Nature_Ledger_Baseline', struct());
DataSpec.Innovation_Ledger_Baseline = get_field_def(cfg_yaml, 'Innovation_Ledger_Baseline', struct());
DataSpec.Historical_T2009           = get_field_def(cfg_yaml, 'Historical_T2009', struct());
validate_dataspec_schema(DataSpec);""",
        "attach Historical_T2009 field",
    )

    replace_exact(
        rel,
        """exclude_hash_fields = {'Profile_Dir', 'Parent_Profile_Dir', 'Spatial_Mode', 'Energy_Grid_Overlay', ...
    'Local_Government_Overlay', 'PAYE_Schedule_Overlay', 'Spatial_5Reg', 'Spatial_4Reg', 'Infrastructure_Baseline', 'Headline_Targets', ...
    'Sankey_Priors', 'Time_Ledger_Baseline', 'Nature_Ledger_Baseline', 'Innovation_Ledger_Baseline'};""",
        """exclude_hash_fields = {'Profile_Dir', 'Parent_Profile_Dir', 'Spatial_Mode', 'Energy_Grid_Overlay', ...
    'Local_Government_Overlay', 'PAYE_Schedule_Overlay', 'Spatial_5Reg', 'Spatial_4Reg', 'Infrastructure_Baseline', 'Headline_Targets', ...
    'Sankey_Priors', 'Time_Ledger_Baseline', 'Nature_Ledger_Baseline', 'Innovation_Ledger_Baseline', ...
    'Historical_T2009'};""",
        "exclude Historical_T2009 from MD5 Digest",
    )

    replace_exact(
        rel,
        """if m_idx < 1 || m_idx > numel(b_thr)
    error('IGWelfare:InvalidPAYEOverlay', ...
        'Profile "%s" Middle_Target_Max_Bracket_Idx (%d) out of bracket range 1..%d.', DS.Profile_ID, m_idx, numel(b_thr));
end
end""",
        """if m_idx < 1 || m_idx > numel(b_thr)
    error('IGWelfare:InvalidPAYEOverlay', ...
        'Profile "%s" Middle_Target_Max_Bracket_Idx (%d) out of bracket range 1..%d.', DS.Profile_ID, m_idx, numel(b_thr));
end

if isfield(DS, 'Historical_T2009') && isstruct(DS.Historical_T2009) && ~isempty(fieldnames(DS.Historical_T2009))
    validate_historical_t2009_schema(DS);
end
end

function validate_historical_t2009_schema(DS)
h09 = DS.Historical_T2009;
req_h09 = {'Anchor_Year', 'T0_Reference_Year', 'Cohort_Birth_Year', ...
           'Cohort_Age_In_2009', 'Cohort_Age_In_2026', 'Source_Anchor', ...
           'T2009_Label', 'T2009_Button_Label', 'NetDebt_T0_PctGDP', 'NetDebt_PctGDP', ...
           'TFR_T0_Nat', 'TFR_T2009_Nat', 'TFR_SS0_Observed_Nat', ...
           'Cohort_Births_Thousands_T2009', 'Q_T2009_Vec', 'w_T2009_Vec', ...
           'Reg_Pop_Share_T2009_4', 'Reg_Struggle_Pct_T0_4', 'Reg_Struggle_Pct_T2009_4', ...
           'tau_l_T2009', 'tau_c_T2009', 'tau_k_T2009', 'tau_a_T2009', 'tau_b_T2009', ...
           'tau_b_Statutory_SS0', 'G_ece_T2009', 'K_whanau_T2009_Mult', ...
           'Base_S1_Cushion_T2009', 'Base_S2_ECE_Lift_T2009', 'Hardship_Scale_T2009', ...
           'Psy_Share_T2009', 'Local_OwnRev_T2009_Mult', 'Renewal_Backlog_Pct_T2009', ...
           'Slack_5_T2009', 'Emig_T2009_3', ...
           'P_Unemp_T2009_Row1', 'P_Unemp_T2009_Row2', 'P_Unemp_T2009_Row3', ...
           'P_Stabl_T2009_Row1', 'P_Stabl_T2009_Row2', 'P_Stabl_T2009_Row3', ...
           'Core_Career_T2009', 'Thriving_Career_T2009'};
assert_section_complete(h09, 'Historical_T2009', req_h09, DS.Profile_ID);

if round(double(h09.Anchor_Year)) ~= 2009
    error('IGWelfare:InvalidHistoricalT2009', ...
        'Profile "%s" Historical_T2009.Anchor_Year must equal 2009.', DS.Profile_ID);
end
q4 = double(h09.Q_T2009_Vec(:)');
w4 = double(h09.w_T2009_Vec(:)');
p4 = double(h09.Reg_Pop_Share_T2009_4(:)');
s0 = double(h09.Reg_Struggle_Pct_T0_4(:)');
s9 = double(h09.Reg_Struggle_Pct_T2009_4(:)');
sl = double(h09.Slack_5_T2009(:)');
e3 = double(h09.Emig_T2009_3(:)');
hs = double(h09.Hardship_Scale_T2009(:)');
b1 = double(h09.Base_S1_Cushion_T2009(:)');
if numel(q4) ~= 4 || any(~isfinite(q4)) || any(q4 <= 0.0) || ...
   numel(w4) ~= 4 || any(~isfinite(w4)) || any(w4 <= 0.0) || ...
   numel(p4) ~= 4 || any(p4 <= 0.0) || abs(sum(p4) - 1.0) > 1e-3 || ...
   numel(s0) ~= 4 || any(s0 < 0.0) || any(s0 > 100.0) || ...
   numel(s9) ~= 4 || any(s9 < 0.0) || any(s9 > 100.0)
    error('IGWelfare:InvalidHistoricalT2009', ...
        'Profile "%s" Historical_T2009 4-region vectors out of bounds.', DS.Profile_ID);
end
taxes = double([h09.tau_l_T2009, h09.tau_c_T2009, h09.tau_k_T2009, ...
                h09.tau_a_T2009, h09.tau_b_T2009, h09.tau_b_Statutory_SS0]);
if any(~isfinite(taxes)) || any(taxes < 0.0) || any(taxes >= 0.95)
    error('IGWelfare:InvalidHistoricalT2009', ...
        'Profile "%s" Historical_T2009 tax rates must lie in [0, 0.95).', DS.Profile_ID);
end
if numel(sl) ~= 5 || any(sl <= 0.0) || any(sl > 1.0) || ...
   numel(e3) ~= 3 || any(e3 < 0.0) || any(e3 >= 1.0) || ...
   numel(hs) ~= 2 || any(hs <= 0.0) || any(hs > 2.0) || ...
   numel(b1) ~= 2 || any(b1 < 0.0) || any(b1 >= 1.0) || ...
   ~(h09.Base_S2_ECE_Lift_T2009 >= 0.0 && h09.Base_S2_ECE_Lift_T2009 < 1.0) || ...
   ~(h09.Psy_Share_T2009 > 0.0 && h09.Psy_Share_T2009 < 1.0)
    error('IGWelfare:InvalidHistoricalT2009', ...
        'Profile "%s" Historical_T2009 slack, cushion, or psyche bounds violated.', DS.Profile_ID);
end
rows_3 = {h09.P_Unemp_T2009_Row1, h09.P_Unemp_T2009_Row2, h09.P_Unemp_T2009_Row3, ...
          h09.P_Stabl_T2009_Row1, h09.P_Stabl_T2009_Row2, h09.P_Stabl_T2009_Row3};
for r_i = 1:numel(rows_3)
    rv = double(rows_3{r_i}(:)');
    if numel(rv) ~= 3 || any(rv < 0.0) || abs(sum(rv) - 1.0) > 1e-6
        error('IGWelfare:InvalidHistoricalT2009', ...
            'Profile "%s" Historical_T2009 3-state transition row %d must sum to 1.0.', DS.Profile_ID, r_i);
    end
end
rows_4 = {h09.Core_Career_T2009, h09.Thriving_Career_T2009};
for r_i = 1:numel(rows_4)
    rv = double(rows_4{r_i}(:)');
    if numel(rv) ~= 4 || any(rv < 0.0) || abs(sum(rv) - 1.0) > 1e-6
        error('IGWelfare:InvalidHistoricalT2009', ...
            'Profile "%s" Historical_T2009 4-state career row %d must sum to 1.0.', DS.Profile_ID, r_i);
    end
end
end""",
        "validate Historical_T2009 schema",
    )


def patch_resolve_sankey_priors() -> None:
    rel = "src/utils/Resolve_Sankey_Priors.m"
    replace_exact(
        rel,
        """SP.P_Ret_T0 = [ ...
    0.70, 0.30, 0.00, 0.00; ...
    sp_row(raw, 'Core_Career_T0',     def_core_t0, 4); ...
    sp_row(raw, 'Thriving_Career_T0', def_thrv_t0, 4)];
end""",
        """SP.P_Ret_T0 = [ ...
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
end""",
        "wire SP.*_T2009 priors from Historical_T2009",
    )


def patch_build_phase_registry() -> None:
    rel = "src/config/Build_Phase_Registry.m"
    replace_exact(
        rel,
        """        Phases(p).Diag      = DiagT0;
        Phases(p).Intensity = -1.0;

    elseif strcmp(code, 'SS0')""",
        """        Phases(p).Diag      = DiagT0;
        Phases(p).Intensity = -1.0;

    elseif strcmp(code, 'T2009')
        [Dist09, Pol09, V09, jDist09, P09, Diag09, lbl_09] = ...
            Resolve_T2009_From_Snap(WorkspaceSnap, let, Dist0, Pol0, V0, jDist0, P0, Diag0, Regions);
        Phases(p).Code      = 'T2009';
        Phases(p).Label     = lbl_09;
        Phases(p).Dist      = Dist09;
        Phases(p).Pol       = Pol09;
        Phases(p).V         = V09;
        Phases(p).jDist     = jDist09;
        Phases(p).Params    = P09;
        Phases(p).Diag      = Diag09;
        Phases(p).Intensity = -0.5;

    elseif strcmp(code, 'SS0')""",
        "dispatch code == T2009 in Build_Phase_Registry",
    )

    replace_exact(
        rel,
        """    e3 = SP.Emig_T0_3;
    DiagT0.Emig_By_SkillTier = [e3(1), e3(1), e3(2), e3(2), e3(2), e3(3), e3(3)];
end
lbl_t0 = sprintf('%c. %s', let, SP.T0_Label);
end""",
        """    e3 = SP.Emig_T0_3;
    DiagT0.Emig_By_SkillTier = [e3(1), e3(1), e3(2), e3(2), e3(2), e3(3), e3(3)];
end
lbl_t0 = sprintf('%c. %s', let, SP.T0_Label);
end

function [Dist09, Pol09, V09, jDist09, P09, Diag09, lbl_09] = Resolve_T2009_From_Snap(S, let, Dist0, Pol0, V0, jDist0, P0, Diag0, Regions)
prof_id = getfield_def(P0, 'Profile_ID', 'NZ_Dunedin1972');
SP      = Resolve_Sankey_Priors(prof_id);
if has_snap_var(S, 'StatDist_T2009')
    Dist09  = S.StatDist_T2009;
    Pol09   = snap_def(S, 'Policy_T2009', Pol0);
    V09     = snap_def(S, 'V_T2009',      V0);
    jDist09 = snap_def(S, 'jDist_T2009',  jDist0);
    P09     = snap_def(S, 'Params_T2009', P0);
    Diag09  = snap_def(S, 'IG_Diag_T2009',Diag0);
else
    Dist09 = Dist0; Pol09 = Pol0; V09 = V0; jDist09 = jDist0; P09 = P0;
    P09.tau_l = SP.tau_l_T2009;
    P09.tau_c = SP.tau_c_T2009;
    P09.tau_k = SP.tau_k_T2009;
    P09.tau_a = SP.tau_a_T2009;
    P09.tau_b = SP.tau_b_T2009;
    P09.G_ece = SP.G_ece_T2009;
    dom_r = Regions(~strcmpi(Regions, 'Abroad'));
    for r_i = 1:min(4, numel(dom_r))
        hk = ['HH_', dom_r{r_i}];
        P09.Q_reg.(hk) = SP.Q_T2009_Vec(r_i);
        if isfield(P0, 'K_whanau_base') && isfield(P0.K_whanau_base, hk)
            P09.K_whanau.(hk) = P0.K_whanau_base.(hk) * SP.K_whanau_T2009_Mult;
        end
    end
    Diag09 = Diag0;
    e3 = SP.Emig_T2009_3;
    Diag09.Emig_By_SkillTier = [e3(1), e3(1), e3(2), e3(2), e3(2), e3(3), e3(3)];
end
lbl_09 = sprintf('%c. %s', let, SP.T2009_Label);
end""",
        "add Resolve_T2009_From_Snap helper",
    )


def patch_sankey_private_panels() -> None:
    rel_fates = "plots/private/Build_And_Render_Fates_Panel.m"
    replace_exact(
        rel_fates,
        """% Map boolean or scalar reform_intensity (0.0 = SS0, 1.0 = SS1, >1.0 = SS2+):
is_t0_panel     = (reform_intensity < -0.5);
is_reform_panel = (reform_intensity > 0);
eta_ref         = min(1.18, max(0.0, double(reform_intensity)));""",
        """% Map boolean or scalar reform_intensity (-1.0 = T0, -0.5 = T2009, 0.0 = SS0, 1.0 = SS1, >1.0 = SS2+):
is_t0_panel     = (reform_intensity < -0.75);
is_t2009_panel  = (reform_intensity >= -0.75) && (reform_intensity < -0.25);
is_reform_panel = (reform_intensity > 0);
eta_ref         = min(1.18, max(0.0, double(reform_intensity)));""",
        "Fates T2009 intensity gate",
    )

    replace_exact(
        rel_fates,
        """if is_t0_panel
    P_unemp = SP_sk.P_Unemp_T0;
    P_stabl = SP_sk.P_Stabl_T0;
elseif ~is_reform_panel
    P_unemp = SP_sk.P_Unemp_SS0;
    P_stabl = SP_sk.P_Stabl_SS0;
else
    P_unemp = SP_sk.P_Unemp_Ref;
    P_stabl = SP_sk.P_Stabl_Ref;
end
if all(SP_sk.Base_S1_Cushion == 0)
    lift_s1 = min([0.88, 0.82], SP_sk.Lift_S1_Rates * eta_ref);
else
    lift_s1 = min([0.88, 0.82], SP_sk.Base_S1_Cushion + (1.0 - SP_sk.Base_S1_Cushion) .* (SP_sk.Lift_S1_Rates * eta_ref));
end
if SP_sk.Base_S2_ECE_Lift == 0
    lift_s2 = min(0.92, SP_sk.Lift_S2_Rate * eta_ref);
else
    lift_s2 = min(0.92, SP_sk.Base_S2_ECE_Lift + (1.0 - SP_sk.Base_S2_ECE_Lift) * (SP_sk.Lift_S2_Rate * eta_ref));
end""",
        """if is_t0_panel
    P_unemp = SP_sk.P_Unemp_T0;
    P_stabl = SP_sk.P_Stabl_T0;
elseif is_t2009_panel
    P_unemp = SP_sk.P_Unemp_T2009;
    P_stabl = SP_sk.P_Stabl_T2009;
elseif ~is_reform_panel
    P_unemp = SP_sk.P_Unemp_SS0;
    P_stabl = SP_sk.P_Stabl_SS0;
else
    P_unemp = SP_sk.P_Unemp_Ref;
    P_stabl = SP_sk.P_Stabl_Ref;
end
base_s1_eff = SP_sk.Base_S1_Cushion;
base_s2_eff = SP_sk.Base_S2_ECE_Lift;
if is_t2009_panel
    base_s1_eff = SP_sk.Base_S1_Cushion_T2009;
    base_s2_eff = SP_sk.Base_S2_ECE_Lift_T2009;
end
if all(base_s1_eff == 0)
    lift_s1 = min([0.88, 0.82], SP_sk.Lift_S1_Rates * eta_ref);
else
    lift_s1 = min([0.88, 0.82], base_s1_eff + (1.0 - base_s1_eff) .* (SP_sk.Lift_S1_Rates * eta_ref));
end
if base_s2_eff == 0
    lift_s2 = min(0.92, SP_sk.Lift_S2_Rate * eta_ref);
else
    lift_s2 = min(0.92, base_s2_eff + (1.0 - base_s2_eff) * (SP_sk.Lift_S2_Rate * eta_ref));
end""",
        "Fates T2009 transition & Gate 1-2 cushion routing",
    )

    replace_exact(
        rel_fates,
        """    if is_t0_panel
        w_sev_4D = 0.65 .* w_sev_4D;
        w_tot_4D = max(w_sev_4D, 0.70 .* w_tot_4D);
    end""",
        """    if is_t0_panel
        w_sev_4D = 0.65 .* w_sev_4D;
        w_tot_4D = max(w_sev_4D, 0.70 .* w_tot_4D);
    elseif is_t2009_panel
        w_sev_4D = SP_sk.Hardship_Scale_T2009(1) .* w_sev_4D;
        w_tot_4D = max(w_sev_4D, SP_sk.Hardship_Scale_T2009(2) .* w_tot_4D);
    end""",
        "Fates T2009 hardship scale routing",
    )

    replace_exact(
        rel_fates,
        """if is_t0_panel
    lbl_12 = sprintf('12. Thriving Tier h6-h7 (%.1f%%)\\n       [T0 Cohort Inception]', S4_Pct(3));
    lbl_17 = sprintf('17. Retained %s Adult (%.1f%%)\\n       [T0 Real-Economy Base]',  SP_sk.Country_Short, S5_Pct(5));
elseif reform_intensity <= 0""",
        """if is_t0_panel
    lbl_12 = sprintf('12. Thriving Tier h6-h7 (%.1f%%)\\n       [T0 Cohort Inception]', S4_Pct(3));
    lbl_17 = sprintf('17. Retained %s Adult (%.1f%%)\\n       [T0 Real-Economy Base]',  SP_sk.Country_Short, S5_Pct(5));
elseif is_t2009_panel
    lbl_12 = sprintf('12. Thriving Tier h6-h7 (%.1f%%)\\n       [T2009 Pre-Shock Anchor]', S4_Pct(3));
    lbl_17 = sprintf('17. Retained %s Adult (%.1f%%)\\n       [T2009 Checkpoint Base]',  SP_sk.Country_Short, S5_Pct(5));
elseif reform_intensity <= 0""",
        "Fates T2009 node labels",
    )

    rel_fisc = "plots/private/Build_And_Render_Fiscal_Panel.m"
    replace_exact(
        rel_fisc,
        """% Define boolean flag for legacy if/else blocks below
is_t0_panel     = (reform_intensity < -0.5);
is_reform_panel = (reform_intensity > 0);
% Clamp incoming scalar/boolean reform_intensity (0.0 = SS0, 1.0 = SS1, >1.0 = SS2+)
eta_ref         = min(1.18, max(0.0, double(reform_intensity)));""",
        """% Define boolean flags (-1.0 = T0, -0.5 = T2009, 0.0 = SS0, 1.0 = SS1, >1.0 = SS2+)
is_t0_panel     = (reform_intensity < -0.75);
is_t2009_panel  = (reform_intensity >= -0.75) && (reform_intensity < -0.25);
is_reform_panel = (reform_intensity > 0);
% Clamp incoming scalar/boolean reform_intensity (0.0 = SS0, 1.0 = SS1, >1.0 = SS2+)
eta_ref         = min(1.18, max(0.0, double(reform_intensity)));""",
        "Fiscal T2009 intensity gate",
    )

    replace_exact(
        rel_fisc,
        """if is_t0_panel
    P_unemp   = SP_sk.P_Unemp_T0;
    P_stabl   = SP_sk.P_Stabl_T0;
    psy_share = SP_sk.Psy_Share_T0;
elseif ~is_reform_panel
    P_unemp   = SP_sk.P_Unemp_SS0;
    P_stabl   = SP_sk.P_Stabl_SS0;
    psy_share = SP_sk.Psy_Share_SS0_SS1(1);
else
    P_unemp   = SP_sk.P_Unemp_Ref;
    P_stabl   = SP_sk.P_Stabl_Ref;
    psy_share = SP_sk.Psy_Share_SS0_SS1(2);
end
Split_3to4 = [1.0 - psy_share, psy_share, 0, 0; ...
    0,               0,         1, 0; ...
    0,               0,         0, 1];
if all(SP_sk.Base_S1_Cushion == 0)
    lift_s1 = min([0.88, 0.82], SP_sk.Lift_S1_Rates * eta_ref);
else
    lift_s1 = min([0.88, 0.82], SP_sk.Base_S1_Cushion + (1.0 - SP_sk.Base_S1_Cushion) .* (SP_sk.Lift_S1_Rates * eta_ref));
end
if SP_sk.Base_S2_ECE_Lift == 0
    lift_s2 = min(0.92, SP_sk.Lift_S2_Rate * eta_ref);
else
    lift_s2 = min(0.92, SP_sk.Base_S2_ECE_Lift + (1.0 - SP_sk.Base_S2_ECE_Lift) * (SP_sk.Lift_S2_Rate * eta_ref));
end""",
        """if is_t0_panel
    P_unemp   = SP_sk.P_Unemp_T0;
    P_stabl   = SP_sk.P_Stabl_T0;
    psy_share = SP_sk.Psy_Share_T0;
elseif is_t2009_panel
    P_unemp   = SP_sk.P_Unemp_T2009;
    P_stabl   = SP_sk.P_Stabl_T2009;
    psy_share = SP_sk.Psy_Share_T2009;
elseif ~is_reform_panel
    P_unemp   = SP_sk.P_Unemp_SS0;
    P_stabl   = SP_sk.P_Stabl_SS0;
    psy_share = SP_sk.Psy_Share_SS0_SS1(1);
else
    P_unemp   = SP_sk.P_Unemp_Ref;
    P_stabl   = SP_sk.P_Stabl_Ref;
    psy_share = SP_sk.Psy_Share_SS0_SS1(2);
end
Split_3to4 = [1.0 - psy_share, psy_share, 0, 0; ...
    0,               0,         1, 0; ...
    0,               0,         0, 1];
base_s1_eff = SP_sk.Base_S1_Cushion;
base_s2_eff = SP_sk.Base_S2_ECE_Lift;
if is_t2009_panel
    base_s1_eff = SP_sk.Base_S1_Cushion_T2009;
    base_s2_eff = SP_sk.Base_S2_ECE_Lift_T2009;
end
if all(base_s1_eff == 0)
    lift_s1 = min([0.88, 0.82], SP_sk.Lift_S1_Rates * eta_ref);
else
    lift_s1 = min([0.88, 0.82], base_s1_eff + (1.0 - base_s1_eff) .* (SP_sk.Lift_S1_Rates * eta_ref));
end
if base_s2_eff == 0
    lift_s2 = min(0.92, SP_sk.Lift_S2_Rate * eta_ref);
else
    lift_s2 = min(0.92, base_s2_eff + (1.0 - base_s2_eff) * (SP_sk.Lift_S2_Rate * eta_ref));
end""",
        "Fiscal T2009 transition, psyche & Gate 1-2 cushion routing",
    )

    replace_exact(
        rel_fisc,
        """    if is_t0_panel
        w_sev_4D = 0.65 .* w_sev_4D;
        w_tot_4D = max(w_sev_4D, 0.70 .* w_tot_4D);
    end""",
        """    if is_t0_panel
        w_sev_4D = 0.65 .* w_sev_4D;
        w_tot_4D = max(w_sev_4D, 0.70 .* w_tot_4D);
    elseif is_t2009_panel
        w_sev_4D = SP_sk.Hardship_Scale_T2009(1) .* w_sev_4D;
        w_tot_4D = max(w_sev_4D, SP_sk.Hardship_Scale_T2009(2) .* w_tot_4D);
    end""",
        "Fiscal T2009 hardship scale routing",
    )

    replace_exact(
        rel_fisc,
        """    if is_t0_panel
        P_Ret_3x4 = SP_sk.P_Ret_T0;
    elseif reform_intensity <= 0
        P_Ret_3x4 = SP_sk.P_Ret_SS0;""",
        """    if is_t0_panel
        P_Ret_3x4 = SP_sk.P_Ret_T0;
    elseif is_t2009_panel
        P_Ret_3x4 = SP_sk.P_Ret_T2009;
    elseif reform_intensity <= 0
        P_Ret_3x4 = SP_sk.P_Ret_SS0;""",
        "Fiscal T2009 P_Ret_3x4 occupational sorting",
    )

    replace_exact(
        rel_fisc,
        """if is_t0_panel
    loc_own_b_ph = 0.78 * double(lrs.Local_OwnRev_2026_BCurr);
elseif ~is_reform_panel
    loc_own_b_ph = double(lrs.Local_OwnRev_Yr30_SS0_BCurr);""",
        """if is_t0_panel
    loc_own_b_ph = 0.78 * double(lrs.Local_OwnRev_2026_BCurr);
elseif is_t2009_panel
    loc_own_b_ph = SP_sk.Local_OwnRev_T2009_Mult * double(lrs.Local_OwnRev_2026_BCurr);
elseif ~is_reform_panel
    loc_own_b_ph = double(lrs.Local_OwnRev_Yr30_SS0_BCurr);""",
        "Fiscal T2009 local council own-revenue scaling",
    )


def patch_sankey_top_plotters() -> None:
    rel_fates = "plots/Plot_ChildFates_SSankey.m"
    replace_exact(
        rel_fates,
        """    has_t0_ph = any(strcmpi({Phases.Code}, 'T0'));
    if has_t0_ph
        fates_csv_fname = fullfile(OutputDir, sprintf('Table15_4Phase_ChildFates_5Stage_Decomp_%s.csv', Target_Region));
    else
        fates_csv_fname = fullfile(OutputDir, sprintf('Table15_ChildFates_5Stage_Decomp_%s.csv', Target_Region));
    end
    writetable(T_FatesCSV, fates_csv_fname);
    if ispc
        raw_lf = strrep(fileread(fates_csv_fname), sprintf('\\r\\n'), sprintf('\\n'));
        fid_lf = fopen(fates_csv_fname, 'wb'); fwrite(fid_lf, raw_lf, 'char'); fclose(fid_lf);
    end
    ss_idx = find(~strcmpi({Phases.Code}, 'T0'));
    if has_t0_ph && numel(ss_idx) >= 3""",
        """    has_t0_ph    = any(strcmpi({Phases.Code}, 'T0'));
    has_t2009_ph = any(strcmpi({Phases.Code}, 'T2009'));
    ss_idx       = find(~ismember(upper({Phases.Code}), {'T0', 'T2009'}));
    if has_t2009_ph && has_t0_ph && N_phases == 3 && numel(ss_idx) == 1
        fates_csv_fname = fullfile(OutputDir, sprintf('Table15_3Epoch_ChildFates_5Stage_Decomp_%s.csv', Target_Region));
    elseif has_t2009_ph
        fates_csv_fname = fullfile(OutputDir, sprintf('Table15_%dPhase_ChildFates_5Stage_Decomp_%s.csv', N_phases, Target_Region));
    elseif has_t0_ph
        fates_csv_fname = fullfile(OutputDir, sprintf('Table15_4Phase_ChildFates_5Stage_Decomp_%s.csv', Target_Region));
    else
        fates_csv_fname = fullfile(OutputDir, sprintf('Table15_ChildFates_5Stage_Decomp_%s.csv', Target_Region));
    end
    writetable(T_FatesCSV, fates_csv_fname);
    if ispc
        raw_lf = strrep(fileread(fates_csv_fname), sprintf('\\r\\n'), sprintf('\\n'));
        fid_lf = fopen(fates_csv_fname, 'wb'); fwrite(fid_lf, raw_lf, 'char'); fclose(fid_lf);
    end
    if (has_t0_ph || has_t2009_ph) && numel(ss_idx) >= 3""",
        "Fates 3Epoch & 5Phase CSV routing without touching 3/4Phase filenames",
    )

    rel_fisc = "plots/Plot_ChildFiscal_SSankey.m"
    replace_exact(
        rel_fisc,
        """    %% 3.2 MULTIPHASE 2050 DEBT-SINKING FUND & PUBLIC REINVESTMENT PROTOCOL SUMMARY
    ss_mask = ~strcmpi({Phases.Code}, 'T0');
    if sum(ss_mask) >= 2
        ph_codes_all = {Phases.Code};
        FiscalLedger.(Target_Region).Protocol_2050_Summary = ...
            Build_Multiphase_2050_Protocol_Table(Phase_Ledgers(ss_mask), ph_codes_all(ss_mask), Target_Region, DS_sk);
        FiscalLedger.Protocol_2050_Summary = FiscalLedger.(Target_Region).Protocol_2050_Summary;
    end

    %% 3.3 EXPORT CUSTOM 6-GATE (28-NODE) FISCAL LEDGER CSV (Table14_FiscalLedger_6Gate_Decomp_<Region>.csv)
    T_FiscalCSV = Build_Custom_Table14_Fiscal_CSV(Phase_Ledgers, {Phases.Code}, DS_sk);
    FiscalLedger.(Target_Region).Table14_Decomp = T_FiscalCSV;

    has_t0_fisc = any(strcmpi({Phases.Code}, 'T0'));
    if has_t0_fisc
        fiscal_csv_fname = fullfile(OutputDir, sprintf('Table14_4Phase_FiscalLedger_6Gate_Decomp_%s.csv', Target_Region));
    else
        fiscal_csv_fname = fullfile(OutputDir, sprintf('Table14_FiscalLedger_6Gate_Decomp_%s.csv', Target_Region));
    end
    writetable(T_FiscalCSV, fiscal_csv_fname);
    if ispc
        raw_lf = strrep(fileread(fiscal_csv_fname), sprintf('\\r\\n'), sprintf('\\n'));
        fid_lf = fopen(fiscal_csv_fname, 'wb'); fwrite(fid_lf, raw_lf, 'char'); fclose(fid_lf);
    end
    ss_fidx = find(~strcmpi({Phases.Code}, 'T0'));
    if has_t0_fisc && numel(ss_fidx) >= 3""",
        """    %% 3.2 MULTIPHASE 2050 DEBT-SINKING FUND & PUBLIC REINVESTMENT PROTOCOL SUMMARY
    ss_mask = ~ismember(upper({Phases.Code}), {'T0', 'T2009'});
    if sum(ss_mask) >= 2
        ph_codes_all = {Phases.Code};
        FiscalLedger.(Target_Region).Protocol_2050_Summary = ...
            Build_Multiphase_2050_Protocol_Table(Phase_Ledgers(ss_mask), ph_codes_all(ss_mask), Target_Region, DS_sk);
        FiscalLedger.Protocol_2050_Summary = FiscalLedger.(Target_Region).Protocol_2050_Summary;
    end

    %% 3.3 EXPORT CUSTOM 6-GATE (29-NODE) FISCAL LEDGER CSV (Table14_FiscalLedger_6Gate_Decomp_<Region>.csv)
    T_FiscalCSV = Build_Custom_Table14_Fiscal_CSV(Phase_Ledgers, {Phases.Code}, DS_sk);
    FiscalLedger.(Target_Region).Table14_Decomp = T_FiscalCSV;

    has_t0_fisc    = any(strcmpi({Phases.Code}, 'T0'));
    has_t2009_fisc = any(strcmpi({Phases.Code}, 'T2009'));
    ss_fidx        = find(ss_mask);
    if has_t2009_fisc && has_t0_fisc && N_phases == 3 && numel(ss_fidx) == 1
        fiscal_csv_fname = fullfile(OutputDir, sprintf('Table14_3Epoch_FiscalLedger_6Gate_Decomp_%s.csv', Target_Region));
    elseif has_t2009_fisc
        fiscal_csv_fname = fullfile(OutputDir, sprintf('Table14_%dPhase_FiscalLedger_6Gate_Decomp_%s.csv', N_phases, Target_Region));
    elseif has_t0_fisc
        fiscal_csv_fname = fullfile(OutputDir, sprintf('Table14_4Phase_FiscalLedger_6Gate_Decomp_%s.csv', Target_Region));
    else
        fiscal_csv_fname = fullfile(OutputDir, sprintf('Table14_FiscalLedger_6Gate_Decomp_%s.csv', Target_Region));
    end
    writetable(T_FiscalCSV, fiscal_csv_fname);
    if ispc
        raw_lf = strrep(fileread(fiscal_csv_fname), sprintf('\\r\\n'), sprintf('\\n'));
        fid_lf = fopen(fiscal_csv_fname, 'wb'); fwrite(fid_lf, raw_lf, 'char'); fclose(fid_lf);
    end
    if (has_t0_fisc || has_t2009_fisc) && numel(ss_fidx) >= 3""",
        "Fiscal 3Epoch & 5Phase CSV routing without touching 3/4Phase filenames",
    )

    # Also tag PNG filename as 3Epoch when rendering pure 3-epoch historical drift {'T0','T2009','SS0'}
    for rel_p, stem in [
        ("plots/Plot_ChildFates_SSankey.m", "Fig_ChildFates_5Stage"),
        ("plots/Plot_ChildFiscal_SSankey.m", "Fig_ChildFiscal_6Gate"),
    ]:
        p = ROOT / rel_p
        txt = p.read_text(encoding="utf-8")
        old_png = f"sprintf('{stem}_%dPanel_%s_%s.png', N_phases, Target_Region, Calibration_Anchor)"
        new_png = (
            f"sprintf('{stem}_%s_%s_%s.png', "
            f"char(iff_panel_tag_sk(Phases, N_phases)), Target_Region, Calibration_Anchor)"
        )
        helper_fn = """
function tag = iff_panel_tag_sk(Phases, N_phases)
codes_u = upper({Phases.Code});
if N_phases == 3 && any(strcmp(codes_u, 'T0')) && any(strcmp(codes_u, 'T2009')) && any(strcmp(codes_u, 'SS0'))
    tag = '3Epoch';
else
    tag = sprintf('%dPanel', N_phases);
end
end
"""
        if "iff_panel_tag_sk" not in txt:
            assert old_png in txt, f"Expected PNG naming anchor in {rel_p}"
            txt = txt.replace(old_png, new_png, 1).rstrip() + "\n" + helper_fn
            p.write_text(txt, encoding="utf-8")
            print(f"[PATCH] {rel_p} (3Epoch PNG filename disambiguation)")


def main() -> None:
    upsert_yaml_block("profiles/NZ_Dunedin1972/profile.yaml", YAML_NZ_DUNEDIN)
    upsert_yaml_block("profiles/NZ_GUiNZ2009/profile.yaml", YAML_NZ_GUINZ)
    upsert_yaml_block("profiles/FI_Peruskoulu1967/profile.yaml", YAML_FI_PERUSKOULU)
    upsert_yaml_block("profiles/FI_FBC1987/profile.yaml", YAML_FI_FBC1987)
    upsert_yaml_block("profiles/TEMPLATE_Profile/profile.yaml", YAML_NZ_DUNEDIN)

    patch_load_empirical_profile()
    patch_resolve_sankey_priors()
    patch_build_phase_registry()
    patch_sankey_private_panels()
    patch_sankey_top_plotters()
    print("\nWave H1 contract patch complete.")


if __name__ == "__main__":
    main()
