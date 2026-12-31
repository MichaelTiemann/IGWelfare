#!/usr/bin/env python3
"""
Wave 1 Generator: Materializes profiles/NZ_Ardern2017/ (2017-2023 Labour Era Baseline)
with multi-level inheritance (NZ_Ardern2017 -> NZ_GUiNZ2009 -> NZ_Dunedin1972) and exact 5-reg -> 4-reg Rural rollup.
"""
from pathlib import Path
import pandas as pd
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
PROFILES = ROOT / "profiles"
SRC_GUINZ = PROFILES / "NZ_GUiNZ2009"
SRC_DUNEDIN = PROFILES / "NZ_Dunedin1972"
DST = PROFILES / "NZ_Ardern2017"

assert SRC_GUINZ.is_dir(), f"Missing {SRC_GUINZ}"
assert SRC_DUNEDIN.is_dir(), f"Missing {SRC_DUNEDIN}"
DST.mkdir(parents=True, exist_ok=True)

# 1. Write profiles/NZ_Ardern2017/profile.yaml
profile_yaml = """# Empirical Data & Country Profile Contract: Sixth Labour Government Initial Conditions (2017-2018)
Profile_ID: NZ_Ardern2017
Inherits_From: NZ_GUiNZ2009
Legacy_Alias: Ardern_2017
Cohort_Label: "Synthetic 2017-2018 NZ Baseline (2018 Census Demography, PREFU 2017 Fiscal & Auckland Housing Peak)"
Country_Name: "New Zealand"
External_Dest_Label: "Abroad"
Primate_Region_ID: "Auckland"
Representative_Urban_ID: "Large"

Monetary:
  # Real 2025$ scaling retained for apples-to-apples comparisons; GDP scaled to 2017/18 real output
  GDP_Base_Billions: 385.0

Institutions:
  # Pre-2021 4-bracket PAYE (top 33%) & 2014-2019 pre-COVID migration regime
  tau_l: 0.215
  Target_NetMig_Rate: 0.032

Fiscal_Baseline:
  # Treasury PREFU 2017 / FSGNZ 30 June 2017 Net Core Crown Debt (21.7% GDP) & 2016 LTFS trajectory
  Debt0_PctGDP: 21.7
  Debt60_Delta_PctGDP: 98.0
  Fiscal_Baseline_Label: "PREFU 2017 / LTFS 2016"

Actuarial:
  Sav_Multiplier: 1.18
  GDP_Wave_Multiplier: 1.08
  H_Window_Yrs: 25
  Attribution_Haircut: 0.30
  Real_Cost_Growth: 0.015
  Discount_Central: 0.020
  Discount_Sensitivity: 0.080

Files:
  Regions_CSV: "regions.csv"
  Demography_CSV: "demography_5yr.csv"
  Moments_CSV: "target_moments.csv"
  Regions_5Reg_CSV: "regions_5reg.csv"

Sankey_Priors:
  Log_H_Intercept: -0.075
  Log_H_Corner_Rent_Slope: 0.16

Local_Government_Overlay:
  # Pre-2024 LTP double-digit rates surge (Stats NZ Local Authority Financial Statistics 2017/18)
  Local_Rev_PctGDP_SS0: 1.98
  Local_PropTax_Share_Of_tau_a_SS0: 0.720
  UAGC_Fixed_Share_SS0: 0.240

PAYE_Schedule_Overlay:
  # Statutory IRD 2010-2020 4-Bracket PAYE Schedule & 2017/18 ACC Earners' Levy
  Schedule_Label: "NZ IRD 4-Bracket PAYE (2010-2020 Pre-39pct Schedule)"
  Authority_Label: "Inland Revenue (IRD) & ACC Earners' Account (2017/18)"
  Taxable_Labor_Share_GDP: 0.515
  Bracket_Thresholds_Curr: [0.0, 14000.0, 48000.0, 70000.0]
  Bracket_Marginal_Rates: [0.105, 0.175, 0.300, 0.330]
  Middle_Target_Max_Bracket_Idx: 3
  Earner_Levy_Rate: 0.0139
  Earner_Levy_Cap_Curr: 124053.0
  Benchmark_Incomes_Curr: [25000.0, 45000.0, 65000.0, 95000.0, 140000.0, 220000.0]
"""
(DST / "profile.yaml").write_text(profile_yaml, encoding="utf-8")

# 2. Write demography_5yr.csv (post-GFC TFR ~1.75, delayed peak 30-34, 2014-2019 migration boom)
demo_src = SRC_DUNEDIN / "demography_5yr.csv"
demo = pd.read_csv(demo_src, comment="#")
demo.loc[demo["Period_5yr"].isin([1, 2, 3, 4]), "fj"] = [0.13, 0.66, 0.72, 0.24]
demo.loc[demo["Period_5yr"].isin([1, 2, 3, 4, 5, 6, 7]), "mig_rate_j"] = [
    0.026, 0.008, 0.006, 0.018, 0.012, 0.007, 0.003
]
assert abs(demo["fj"].sum() - 1.75) < 1e-12
assert abs(demo["mig_rate_j"].sum() - 0.080) < 1e-12

with open(DST / "demography_5yr.csv", "w", encoding="utf-8", newline="\n") as f:
    f.write("# Synthetic 2017/18 NZ 5-Year Life Table (Stats NZ 2018 Census; post-GFC TFR ~1.75 & 2014-19 migration surge)\n")
    demo.to_csv(f, index=False)

# 3. Write regions.csv & regions_5reg.csv with exact 5-reg -> 4-reg rollup
reg4 = pd.read_csv(SRC_GUINZ / "regions.csv", comment="#")
reg5 = pd.read_csv(SRC_GUINZ / "regions_5reg.csv", comment="#")

reg4["Pop_Share"]    = [0.154, 0.236, 0.262, 0.348]
reg4["Firm_Share"]   = [0.145, 0.225, 0.272, 0.358]
reg4["w_base"]       = [0.840, 0.920, 1.040, 1.160]
reg4["Q_base"]       = [1.040, 1.340, 1.980, 3.120]
reg4["struggle_pct"] = [21.5,  23.8,  28.5,  32.8]
reg4["act_w_inv"]    = [0.148, 0.230, 0.262, 0.360]
reg4["act_w_sav"]    = [0.110, 0.190, 0.275, 0.425]
reg4["act_w_gdp"]    = [0.115, 0.190, 0.275, 0.420]

pop_s, firm_s = 0.625, 0.620
for col in ["Pop_Share", "Firm_Share", "w_base", "Q_base", "struggle_pct", "act_w_inv", "act_w_sav", "act_w_gdp"]:
    reg5.loc[reg5["Region_ID"].isin(["Small", "Large", "Auckland"]), col] = (
        reg4.loc[reg4["Region_ID"].isin(["Small", "Large", "Auckland"]), col].values
    )

r_pop  = float(reg4.loc[reg4["Region_ID"] == "Rural", "Pop_Share"].iloc[0])
r_firm = float(reg4.loc[reg4["Region_ID"] == "Rural", "Firm_Share"].iloc[0])
reg5.loc[reg5["Region_ID"] == "Rural_North", "Pop_Share"]  = round(r_pop * pop_s, 6)
reg5.loc[reg5["Region_ID"] == "Rural_South", "Pop_Share"]  = round(r_pop * (1.0 - pop_s), 6)
reg5.loc[reg5["Region_ID"] == "Rural_North", "Firm_Share"] = round(r_firm * firm_s, 6)
reg5.loc[reg5["Region_ID"] == "Rural_South", "Firm_Share"] = round(r_firm * (1.0 - firm_s), 6)

for col, diff_ns in [("w_base", -0.032), ("Q_base", -0.048), ("struggle_pct", 4.0)]:
    mean_val = float(reg4.loc[reg4["Region_ID"] == "Rural", col].iloc[0])
    rs_val = mean_val - pop_s * diff_ns
    rn_val = rs_val + diff_ns
    reg5.loc[reg5["Region_ID"] == "Rural_North", col] = rn_val
    reg5.loc[reg5["Region_ID"] == "Rural_South", col] = rs_val

for col in ["act_w_inv", "act_w_sav", "act_w_gdp"]:
    tot = float(reg4.loc[reg4["Region_ID"] == "Rural", col].iloc[0])
    reg5.loc[reg5["Region_ID"] == "Rural_North", col] = tot * pop_s
    reg5.loc[reg5["Region_ID"] == "Rural_South", col] = tot * (1.0 - pop_s)

# Exact accounting assertions
for col in ["Pop_Share", "Firm_Share", "act_w_inv", "act_w_sav", "act_w_gdp"]:
    assert abs(reg4[col].sum() - 1.0) < 1e-12, f"reg4 {col} sum mismatch"
    assert abs(reg5[col].sum() - 1.0) < 1e-12, f"reg5 {col} sum mismatch"

rn = reg5.loc[reg5["Region_ID"] == "Rural_North"].iloc[0]
rs = reg5.loc[reg5["Region_ID"] == "Rural_South"].iloc[0]
r4 = reg4.loc[reg4["Region_ID"] == "Rural"].iloc[0]
for col in ["w_base", "Q_base", "struggle_pct"]:
    w = pop_s * rn[col] + (1.0 - pop_s) * rs[col]
    assert abs(w - r4[col]) < 1e-12, f"5reg->4reg rollup mismatch on {col}"

with open(DST / "regions.csv", "w", encoding="utf-8", newline="\n") as f:
    f.write("# Synthetic 2017/18 NZ Cross-Sectional Anchors (2018 Census Pop, 2017 Auckland Housing Peak, HES 2017/18)\n")
    reg4.to_csv(f, index=False)

with open(DST / "regions_5reg.csv", "w", encoding="utf-8", newline="\n") as f:
    f.write("# Canonical 5-Region Cross-Sectional Anchors (NZ_Ardern2017: Rural -> Rural_North + Rural_South exact rollup)\n")
    reg5.to_csv(f, index=False)

# 4. Write target_moments.csv (2017/18 Stats NZ HES / Census SMM targets)
moments_csv = """# Empirical Target Moments for SMM Calibration (NZ_Ardern2017: 2017/18 Baseline)
Moment_ID,Target_Val,Weight,Description
Struggling_Launch_Share,0.278,2.5,"National population-weighted struggling share (~32.8% in Auckland, HES 2017/18)"
Zero_ChildInv_Share,0.275,1.5,"Share of fertile households constrained at zero private child investment"
ChildInv_Q5_Q1_Ratio,3.050,1.5,"Q5/Q1 total early childhood investment ratio in primate metro"
Labor_FTE_Share,0.685,1.0,"Working-age full-time equivalent employment share (2017/18 tight labour market)"
Labor_PT_Share,0.160,1.0,"Working-age part-time employment share"
LateCareer_Wage_Drop,-0.135,1.0,"Log mean human-capital change from age bin j=7 to j=9"
Homeowner_Young_Share,0.295,1.5,"Young household (j=2) homeownership share (2018 Census)"
Homeowner_Retiree_Share,0.775,1.0,"Retiree household (j=10) homeownership share (2018 Census)"
Homeowner_Agg_Share,0.645,1.5,"Aggregate household homeownership rate (2018 Census ~64.5%)"
Estate_To_GDP_Ratio,0.056,1.0,"Annual aggregate bequest flow relative to GDP proxy"
"""
(DST / "target_moments.csv").write_text(moments_csv, encoding="utf-8")

print("Materialized profiles/NZ_Ardern2017 successfully (4 files, all invariants passed).")
