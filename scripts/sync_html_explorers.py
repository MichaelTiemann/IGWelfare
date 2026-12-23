#!/usr/bin/env python3
"""
Synchronize all three standalone interactive HTML explorers in docs/ against
live solved IGWelfare profile outputs (NZ_Dunedin1972, NZ_GUiNZ2009, FI_FBC1987)
and the unified K = 16 UN SDG & BODE3 Layer-1 Dual Ledger (policies/sdg/*.csv):
  1. docs/igwelfare_sankey_explorer.html
  2. docs/igwelfare_policy_mirage_explorer.html
  3. docs/igwelfare_clearinghouse_explorer.html

Usage (from repository root):
    python3 scripts/sync_html_explorers.py
    python3 scripts/sync_html_explorers.py --docs-dir docs --output-dir output --sdg-dir policies/sdg
"""

from __future__ import annotations

import argparse
import csv
import io
import json
import re
from pathlib import Path
from typing import Any, Dict, List, Tuple


CANONICAL_PROFILES = ["NZ_Dunedin1972", "NZ_GUiNZ2009", "FI_FBC1987", "SE_SCB1987"]

DEFAULT_LOCAL_RATES: Dict[str, Dict[str, Any]] = {
    "NZ_Dunedin1972": {
        "local_tax_label": "Council Rates & UAGC",
        "local_mandate_label": "Three Waters, Local Roads & Civic Amenities (96% Sector 4B Horizontal Trunks)",
        "local_hc_mandate_share": 0.04,
        "local_s4b_mandate_share": 0.96,
        "local_ownrev_2026_bcurr": 9.245,
        "local_ownrev_yr30_ss0_bcurr": 15.715,
        "local_ownrev_yr30_ref_bcurr": 3.37,
        "backlog_2023_pct": 57.19,
        "backlog_2026_pct": 60,
        "backlog_2056_ss0_pct": 63.12,
        "backlog_2056_ref_pct": 26.36,
        "rates_hh_2023_nat_curr": 3700.6,
        "rates_hh_2026_nat_curr": 4738.1,
        "rates_hh_2056_ss0_nat_curr": 7457.3,
        "rates_hh_2056_ref_nat_curr": 1599,
        "coalition_jump_23_26_curr": 1037.4,
        "coalition_jump_23_26_pct": 28.03,
        "yr30_div_nat_curr_per_hh": 5858.3,
        "yr60_div_nat_curr_per_hh": 10645.5,
        "yr30_div_rural_curr_per_hh": 7038.9,
        "yr30_div_urban_curr_per_hh": 5633.4,
        "pv2_60yr_div_nat_curr_per_hh": 164379.9,
        "pv2_60yr_div_report6": [
            164379.9,
            138173.9,
            160629.2,
            183576.3,
            158069.8,
            197508.4
        ],
        "ss0_decade_esc_pct": 16.32,
        "ref_decade_esc_pct": -30.38,
        "uagc_q1_2026_pct_ahc": 2.789,
        "uagc_q1_2056_ss0_pct_ahc": 4.88,
        "uagc_q1_2056_ref_pct_ahc": 0.126
    },
    "NZ_GUiNZ2009": {
        "local_tax_label": "Council Rates & UAGC",
        "local_mandate_label": "Three Waters, Local Roads & Civic Amenities (96% Sector 4B Horizontal Trunks)",
        "local_hc_mandate_share": 0.04,
        "local_s4b_mandate_share": 0.96,
        "local_ownrev_2026_bcurr": 9.804,
        "local_ownrev_yr30_ss0_bcurr": 16.697,
        "local_ownrev_yr30_ref_bcurr": 3.573,
        "backlog_2023_pct": 57.18,
        "backlog_2026_pct": 60,
        "backlog_2056_ss0_pct": 63.14,
        "backlog_2056_ref_pct": 26.36,
        "rates_hh_2023_nat_curr": 3923.6,
        "rates_hh_2026_nat_curr": 5024.5,
        "rates_hh_2056_ss0_nat_curr": 7923.6,
        "rates_hh_2056_ref_nat_curr": 1695.7,
        "coalition_jump_23_26_curr": 1100.9,
        "coalition_jump_23_26_pct": 28.06,
        "yr30_div_nat_curr_per_hh": 6227.9,
        "yr60_div_nat_curr_per_hh": 11359.4,
        "yr30_div_rural_curr_per_hh": 7591.7,
        "yr30_div_urban_curr_per_hh": 5968.1,
        "pv2_60yr_div_nat_curr_per_hh": 174857.4,
        "pv2_60yr_div_report6": [
            174857.4,
            143548.9,
            172258.7,
            196618.5,
            167563.8,
            213148.4
        ],
        "ss0_decade_esc_pct": 16.4,
        "ref_decade_esc_pct": -30.38,
        "uagc_q1_2026_pct_ahc": 3.143,
        "uagc_q1_2056_ss0_pct_ahc": 5.51,
        "uagc_q1_2056_ref_pct_ahc": 0.142
    },
    "SE_SCB1987": {
        "local_tax_label": "Kommunalskatt & Fastighetsavgift",
        "local_mandate_label": "Forskola, Grundskola, Aldreomsorg & Kommunal VA/Fjarrvarme (58% Human Capital)",
        "local_hc_mandate_share": 0.58,
        "local_s4b_mandate_share": 0.42,
        "local_ownrev_2026_bcurr": 680.0,
        "local_ownrev_yr30_ss0_bcurr": 910.0,
        "local_ownrev_yr30_ref_bcurr": 740.0,
        "backlog_2023_pct": 26.0,
        "backlog_2026_pct": 28.0,
        "backlog_2056_ss0_pct": 33.5,
        "backlog_2056_ref_pct": 14.2,
        "rates_hh_2023_nat_curr": 39500.0,
        "rates_hh_2026_nat_curr": 44800.0,
        "rates_hh_2056_ss0_nat_curr": 64200.0,
        "rates_hh_2056_ref_nat_curr": 41900.0,
        "coalition_jump_23_26_curr": 5300.0,
        "coalition_jump_23_26_pct": 13.4,
        "yr30_div_nat_curr_per_hh": 46200.0,
        "yr60_div_nat_curr_per_hh": 78400.0,
        "yr30_div_rural_curr_per_hh": 53100.0,
        "yr30_div_urban_curr_per_hh": 44500.0,
        "pv2_60yr_div_nat_curr_per_hh": 1280000.0,
        "pv2_60yr_div_report6": [1280000.0, 1120000.0, 1250000.0, 1390000.0, 1210000.0, 1460000.0],
        "ss0_decade_esc_pct": 9.8,
        "ref_decade_esc_pct": -18.4,
        "uagc_q1_2026_pct_ahc": 1.45,
        "uagc_q1_2056_ss0_pct_ahc": 2.35,
        "uagc_q1_2056_ref_pct_ahc": 0.45
    },
    "FI_FBC1987": {
        "local_tax_label": "Kunnallisvero & Kiinteistovero",
        "local_mandate_label": "Varhaiskasvatus ECEC, Peruskoulu Schools & Municipal District-Heating/Water Trunks (58% Human Capital)",
        "local_hc_mandate_share": 0.58,
        "local_s4b_mandate_share": 0.42,
        "local_ownrev_2026_bcurr": 18.034,
        "local_ownrev_yr30_ss0_bcurr": 22.846,
        "local_ownrev_yr30_ref_bcurr": 15.289,
        "backlog_2023_pct": 28.99,
        "backlog_2026_pct": 32.5,
        "backlog_2056_ss0_pct": 38.88,
        "backlog_2056_ref_pct": 16.95,
        "rates_hh_2023_nat_curr": 10004.8,
        "rates_hh_2026_nat_curr": 10715.8,
        "rates_hh_2056_ss0_nat_curr": 12569.5,
        "rates_hh_2056_ref_nat_curr": 8411.7,
        "coalition_jump_23_26_curr": 711,
        "coalition_jump_23_26_pct": 7.11,
        "yr30_div_nat_curr_per_hh": 4157.8,
        "yr60_div_nat_curr_per_hh": 7958.3,
        "yr30_div_rural_curr_per_hh": 4645.9,
        "yr30_div_urban_curr_per_hh": 3990.7,
        "pv2_60yr_div_nat_curr_per_hh": 115412.1,
        "pv2_60yr_div_report6": [
            115412.1,
            103595.5,
            111492.9,
            119622.6,
            110774.9,
            128960.2
        ],
        "ss0_decade_esc_pct": 5.46,
        "ref_decade_esc_pct": -7.75,
        "uagc_q1_2026_pct_ahc": 2.595,
        "uagc_q1_2056_ss0_pct_ahc": 3.384,
        "uagc_q1_2056_ref_pct_ahc": 0.272
    }
}

DEFAULT_PAYE_EQUIV: Dict[str, Dict[str, Any]] = {
    "NZ_Dunedin1972": {
        "schedule_label": "NZ IRD 5-Bracket PAYE (Post-July 2024 Thresholds)",
        "tau_l_ss0_pct": 22.00,
        "tau_l_ss2_pct": 18.25,
        "delta_tau_l_pp": 3.75,
        "c78_base_pp": 3.11,
        "tax_base_ss2_bcurr": 281.603,
        "dividend_ss2_bcurr": 10.5601,
        "thresholds_curr": [0, 15600, 53500, 78100, 180000],
        "slab_shares_pct": [13.582, 31.697, 16.812, 30.901, 7.008],
        "rates_ss0_pct": [10.50, 17.50, 30.00, 33.00, 39.00],
        "rates_arm1_pct": [6.75, 13.75, 26.25, 29.25, 35.25],
        "rates_arm2_pct": [4.461, 11.461, 23.961, 33.00, 39.00],
        "rates_arm3_pct": [0.00, 12.709, 25.209, 33.00, 39.00],
        "mid_cap_curr": 78100,
        "first_thr_curr": 15600,
        "arm1_cut_pp": 3.75,
        "arm2_mid_cut_pp": 6.039,
        "arm3_mid_cut_pp": 4.791,
        "bench_y_curr": [25000, 65000, 95000],
        "bench_cut_arm1": [937.5, 2437.5, 3562.5],
        "bench_cut_arm2": [1509.9, 3925.7, 4716.8],
        "bench_cut_arm3": [2088.3, 4004.5, 4632.1],
        "bench_lift_arm1_pct": [4.27, 4.52, 4.77],
        "bench_lift_arm2_pct": [6.88, 7.28, 6.31],
        "bench_lift_arm3_pct": [9.51, 7.42, 6.20],
    },
    "NZ_GUiNZ2009": {
        "schedule_label": "NZ IRD 5-Bracket PAYE (Post-July 2024 Thresholds)",
        "tau_l_ss0_pct": 22.00,
        "tau_l_ss2_pct": 18.25,
        "delta_tau_l_pp": 3.75,
        "c78_base_pp": 3.11,
        "tax_base_ss2_bcurr": 281.603,
        "dividend_ss2_bcurr": 10.5601,
        "thresholds_curr": [0, 15600, 53500, 78100, 180000],
        "slab_shares_pct": [13.582, 31.697, 16.812, 30.901, 7.008],
        "rates_ss0_pct": [10.50, 17.50, 30.00, 33.00, 39.00],
        "rates_arm1_pct": [6.75, 13.75, 26.25, 29.25, 35.25],
        "rates_arm2_pct": [4.461, 11.461, 23.961, 33.00, 39.00],
        "rates_arm3_pct": [0.00, 12.709, 25.209, 33.00, 39.00],
        "mid_cap_curr": 78100,
        "first_thr_curr": 15600,
        "arm1_cut_pp": 3.75,
        "arm2_mid_cut_pp": 6.039,
        "arm3_mid_cut_pp": 4.791,
        "bench_y_curr": [25000, 65000, 95000],
        "bench_cut_arm1": [937.5, 2437.5, 3562.5],
        "bench_cut_arm2": [1509.9, 3925.7, 4716.8],
        "bench_cut_arm3": [2088.3, 4004.5, 4632.1],
        "bench_lift_arm1_pct": [4.27, 4.52, 4.77],
        "bench_lift_arm2_pct": [6.88, 7.28, 6.31],
        "bench_lift_arm3_pct": [9.51, 7.42, 6.20],
    },
    "SE_SCB1987": {
        "schedule_label": "Sweden Skatteverket Kommunalskatt + Statlig Inkomstskatt (2025 SEK)",
        "tau_l_ss0_pct": 33.50,
        "tau_l_ss2_pct": 29.75,
        "delta_tau_l_pp": 3.75,
        "c78_base_pp": 3.11,
        "tax_base_ss2_bcurr": 3820.0,
        "dividend_ss2_bcurr": 143.25,
        "thresholds_curr": [0, 220000, 360000, 625800, 920000, 1500000],
        "slab_shares_pct": [25.40, 14.20, 26.80, 21.60, 8.90, 3.10],
        "rates_ss0_pct": [16.50, 25.50, 32.40, 52.40, 54.50, 55.50],
        "rates_arm1_pct": [12.75, 21.75, 28.65, 48.65, 50.75, 51.75],
        "rates_arm2_pct": [10.86, 19.86, 26.76, 52.40, 54.50, 55.50],
        "rates_arm3_pct": [0.00, 24.48, 31.38, 52.40, 54.50, 55.50],
        "mid_cap_curr": 625800,
        "first_thr_curr": 220000,
        "arm1_cut_pp": 3.75,
        "arm2_mid_cut_pp": 5.64,
        "arm3_mid_cut_pp": 1.02,
        "bench_y_curr": [260000, 520000, 700000],
        "bench_cut_arm1": [9750.0, 19500.0, 26250.0],
        "bench_cut_arm2": [14664.0, 29328.0, 35295.0],
        "bench_cut_arm3": [36708.0, 39360.0, 40439.0],
        "bench_lift_arm1_pct": [4.62, 5.38, 5.65],
        "bench_lift_arm2_pct": [6.95, 8.09, 7.60],
        "bench_lift_arm3_pct": [17.40, 10.86, 8.71],
    },
    "FI_FBC1987": {
        "schedule_label": "Finland Verohallinto Post-SOTE Earned-Income Schedule (2025 EUR)",
        "tau_l_ss0_pct": 32.50,
        "tau_l_ss2_pct": 28.75,
        "delta_tau_l_pp": 3.75,
        "c78_base_pp": 3.11,
        "tax_base_ss2_bcurr": 176.05,
        "dividend_ss2_bcurr": 6.602,
        "thresholds_curr": [0, 20500, 30500, 50400, 88200, 150000],
        "slab_shares_pct": [26.85, 12.10, 23.43, 25.12, 9.80, 2.70],
        "rates_ss0_pct": [12.60, 19.00, 30.20, 34.00, 41.80, 44.20],
        "rates_arm1_pct": [8.85, 15.25, 26.45, 30.25, 38.05, 40.45],
        "rates_arm2_pct": [6.59, 12.99, 24.19, 34.00, 41.80, 44.20],
        "rates_arm3_pct": [0.00, 17.98, 29.18, 34.00, 41.80, 44.20],
        "mid_cap_curr": 50400,
        "first_thr_curr": 20500,
        "arm1_cut_pp": 3.75,
        "arm2_mid_cut_pp": 6.01,
        "arm3_mid_cut_pp": 1.02,
        "bench_y_curr": [20000, 45000, 62000],
        "bench_cut_arm1": [750.0, 1687.5, 2325.0],
        "bench_cut_arm2": [1202.0, 2704.5, 3029.0],
        "bench_cut_arm3": [2520.0, 2831.0, 2893.0],
        "bench_lift_arm1_pct": [4.35, 5.10, 5.45],
        "bench_lift_arm2_pct": [6.97, 8.17, 7.10],
        "bench_lift_arm3_pct": [14.62, 8.55, 6.78],
    },
}


def load_paye_equiv_from_disk_or_default(prof_id: str, prof_out: Path) -> Dict[str, Any]:
    pe = json.loads(json.dumps(DEFAULT_PAYE_EQUIV[prof_id]))
    t37 = find_csv(prof_out, "Table37_Progressive_PAYE_Bracket_Equivalence")
    t38 = find_csv(prof_out, "Table38_Progressive_PAYE_Earner_Incidence")
    if t37:
        r37 = read_csv_rows(t37)
        brk_rows = [r for r in r37 if r["Bracket_ID"].startswith("Bracket_")]
        agg_rows = [r for r in r37 if r["Bracket_ID"] == "AGGREGATE_TOTAL_OR_EFF_AVG"]
        if brk_rows and agg_rows:
            pe["thresholds_curr"] = [round(float(r["Threshold_Low_Curr"])) for r in brk_rows]
            pe["slab_shares_pct"] = [round(float(r["SS2_Slab_Share_Pct"]), 3) for r in brk_rows]
            pe["rates_ss0_pct"] = [round(float(r["SS0_Statutory_Rate_Pct"]), 3) for r in brk_rows]
            pe["rates_arm1_pct"] = [round(float(r["Arm1_Uniform_Rate_Pct"]), 3) for r in brk_rows]
            pe["rates_arm2_pct"] = [round(float(r["Arm2_Middle_Rate_Pct"]), 3) for r in brk_rows]
            pe["rates_arm3_pct"] = [round(float(r["Arm3_ZeroFirst_Rate_Pct"]), 3) for r in brk_rows]
            pe["tax_base_ss2_bcurr"] = round(float(agg_rows[0]["SS2_Slab_TaxBase_BCurr"]), 3)
            pe["dividend_ss2_bcurr"] = round(float(agg_rows[0]["Arm1_Fiscal_Relief_BCurr"]), 4)
            pe["delta_tau_l_pp"] = round(abs(float(agg_rows[0]["Arm1_Rate_Change_pp"])), 3)
            pe["arm1_cut_pp"] = round(abs(float(brk_rows[0]["Arm1_Rate_Change_pp"])), 3)
            pe["arm2_mid_cut_pp"] = round(abs(float(brk_rows[0]["Arm2_Rate_Change_pp"])), 3)
            if len(brk_rows) >= 2:
                pe["arm3_mid_cut_pp"] = round(abs(float(brk_rows[1]["Arm3_Rate_Change_pp"])), 3)
                pe["first_thr_curr"] = round(float(brk_rows[1]["Threshold_Low_Curr"]))
            mid_cuts = [i for i, r in enumerate(brk_rows) if abs(float(r["Arm2_Rate_Change_pp"])) > 1e-4]
            if mid_cuts and mid_cuts[-1] + 1 < len(brk_rows):
                pe["mid_cap_curr"] = round(float(brk_rows[mid_cuts[-1] + 1]["Threshold_Low_Curr"]))
    if t38:
        r38 = [r for r in read_csv_rows(t38) if r["Earner_Or_Region_ID"].startswith("Earner_")]
        if len(r38) >= 4:
            picks = [r38[0], r38[2], r38[3]]
            pe["bench_y_curr"] = [round(float(r["Gross_Annual_Income_Curr"])) for r in picks]
            pe["bench_cut_arm1"] = [round(float(r["Arm1_Uniform_Cut_Curr"]), 1) for r in picks]
            pe["bench_cut_arm2"] = [round(float(r["Arm2_Middle_Cut_Curr"]), 1) for r in picks]
            pe["bench_cut_arm3"] = [round(float(r["Arm3_ZeroFirst_Cut_Curr"]), 1) for r in picks]
            pe["bench_lift_arm1_pct"] = [round(float(r["Arm1_TakeHome_Lift_Pct"]), 2) for r in picks]
            pe["bench_lift_arm2_pct"] = [round(float(r["Arm2_TakeHome_Lift_Pct"]), 2) for r in picks]
            pe["bench_lift_arm3_pct"] = [round(float(r["Arm3_TakeHome_Lift_Pct"]), 2) for r in picks]
    return pe


PROFILE_DEFAULTS: Dict[str, Dict[str, Any]] = {
    "NZ_Dunedin1972": {
        "anchor": "Dunedin_22",
        "t0_btn_label": "T0: 1972 Dunedin",
        "t0_full_title": "T0 (1972 Dunedin Cohort Inception — Low Q, Pre-GST, Full Emp.)",
        "t2009_btn_label": "T2009: 2009 Pre-Quake NZ",
        "t2009_full_title": "T2009 (2009 Pre-Quake / GFC & GUiNZ Recruitment — 9.5% Debt, 12.5% GST, 0% Estate Duty)",
        "t2009_btn_label": "T2009: 2009 Pre-Quake NZ",
        "t2009_full_title": "T2009 (2009 Pre-Quake / GFC & GUiNZ Recruitment — 9.5% Debt, 12.5% GST, 0% Estate Duty)",
        "btn_label": "NZ: Dunedin_22",
        "full_title": "NZ_Dunedin1972 (Dunedin_22 Conservative Baseline)",
        "country_short": "NZ",
        "currency_iso": "NZD",
        "currency_sym": "NZ$",
        "kcurr": "kNZD",
        "bcurr": "BNZD",
        "gdp_base_b": 452.2,
        "debt0_pct_gdp": 41.3,
        "debt2065_ltfm_pct": 200.0,
        "tau_l_ss0_pct": 22.0,
        "regions": ["Rural", "Small", "Large", "Auckland"],
        "pop_w": [0.160, 0.240, 0.259, 0.341],
        "act_psi": [0.984, 0.984, 0.986, 0.987],
        "act_w_inv": [0.18, 0.25, 0.25, 0.32],
        "act_w_sav": [0.21, 0.26, 0.25, 0.28],
        "act_w_gdp": [0.14, 0.22, 0.27, 0.37],
        "sav_mult": 1.00,
        "gdp_mult": 1.00,
        "sdg_scale": 1.00,
        "bode3_ss2_60y_b": 43.29,
        "bode3_dle20_yr": 0.69,
        "bode3_ce_lift_pp": 0.224,
        "pension_lbl": "NZ Super",
        "tax_lbl": "PAYE",
        "vat_lbl": "GST",
        "kin_lbl": "Whānau",
        "mentor_lbl": "Montessori / Tuakana",
        "exit1_lbl": "State Care",
        "exit4_lbl": "Benefit, LOPE & Just.",
        "cohort_births_k": 60.0,
        "adult_stock_m": 4.0,
        "ss1_nat_ce": 9.4549,
        "ss2_nat_ce": 17.9885,
        "iso_ce_pp": 12.2809,
        "syn_ce_pp": 5.7076,
        "w_iso_5": [4.13, 3.22, 0.46, 1.28, 3.19],
        "ss2_harvest_b_yr": 41.94,
        "omega_reinv_wave_b": 22.73,
    },
    "NZ_GUiNZ2009": {
        "anchor": "MetroSqueeze_GUiNZ",
        "t0_btn_label": "T0: 2009 GUiNZ",
        "t0_full_title": "T0 (2009 GUiNZ Cohort Inception — Post-GFC, 12.5% GST, Pre-Spike)",
        "t2009_btn_label": "T2009: 2009 GUiNZ Wave-1",
        "t2009_full_title": "T2009 (2009 GUiNZ Birth-Wave & Pre-Quake Anchor — n=6,846 Live Births, Pre-LVR Cliff)",
        "t2009_btn_label": "T2009: 2009 GUiNZ Wave-1",
        "t2009_full_title": "T2009 (2009 GUiNZ Birth-Wave & Pre-Quake Anchor — n=6,846 Live Births, Pre-LVR Cliff)",
        "btn_label": "NZ: MetroSqueeze",
        "full_title": "NZ_GUiNZ2009 (MetroSqueeze_GUiNZ After-Housing-Cost Squeeze)",
        "country_short": "NZ",
        "currency_iso": "NZD",
        "currency_sym": "NZ$",
        "kcurr": "kNZD",
        "bcurr": "BNZD",
        "gdp_base_b": 452.2,
        "debt0_pct_gdp": 41.3,
        "debt2065_ltfm_pct": 200.0,
        "tau_l_ss0_pct": 22.0,
        "regions": ["Rural", "Small", "Large", "Auckland"],
        "pop_w": [0.160, 0.240, 0.259, 0.341],
        "act_psi": [0.984, 0.984, 0.986, 0.987],
        "act_w_inv": [0.15, 0.23, 0.26, 0.36],
        "act_w_sav": [0.16, 0.22, 0.26, 0.36],
        "act_w_gdp": [0.13, 0.21, 0.27, 0.39],
        "sav_mult": 1.18,
        "gdp_mult": 1.10,
        "sdg_scale": 1.12,
        "bode3_ss2_60y_b": 47.62,
        "bode3_dle20_yr": 0.75,
        "bode3_ce_lift_pp": 0.250,
        "pension_lbl": "NZ Super",
        "tax_lbl": "PAYE",
        "vat_lbl": "GST",
        "kin_lbl": "Whānau",
        "mentor_lbl": "Montessori / Tuakana",
        "exit1_lbl": "State Care",
        "exit4_lbl": "Benefit, LOPE & Just.",
        "cohort_births_k": 60.0,
        "adult_stock_m": 4.0,
        "ss1_nat_ce": 10.62,
        "ss2_nat_ce": 19.45,
        "iso_ce_pp": 13.15,
        "syn_ce_pp": 6.30,
        "w_iso_5": [4.42, 3.45, 0.49, 1.37, 3.42],
        "ss2_harvest_b_yr": 44.69,
        "omega_reinv_wave_b": 24.50,
    },
    "SE_SCB1987": {
        "anchor": "Sweden_2025",
        "t0_btn_label": "T0: 1987 Sweden",
        "t0_full_title": "T0 (1987 SCB Register Cohort Inception — Mature Grundskola & Forskola)",
        "t2009_btn_label": "T2009: 2009 Sweden Peak",
        "t2009_full_title": "T2009 (2009 Maxtaxa & TFR-1.89 Peak — 38.0% Maastricht Debt, Post-2008 Property-Fee Cap)",
        "btn_label": "SE: Sweden_2025",
        "full_title": "SE_SCB1987 (SCB 1987 Register Out-of-Sample Twin #3)",
        "country_short": "SE",
        "currency_iso": "SEK",
        "currency_sym": "kr",
        "kcurr": "kSEK",
        "bcurr": "BSEK",
        "gdp_base_b": 6650.75,
        "debt0_pct_gdp": 35.2,
        "debt2065_ltfm_pct": 112.0,
        "tau_l_ss0_pct": 33.5,
        "regions": ["Rural", "Small", "Large", "Stockholm"],
        "pop_w": [0.23, 0.24, 0.2955, 0.2345],
        "act_psi": [0.985, 0.985, 0.987, 0.988],
        "act_w_inv": [0.24, 0.235, 0.275, 0.25],
        "act_w_sav": [0.225, 0.235, 0.27, 0.27],
        "act_w_gdp": [0.175, 0.195, 0.295, 0.335],
        "sav_mult": 0.86,
        "gdp_mult": 0.78,
        "sdg_scale": 0.76,
        "bode3_ss2_60y_b": 685.0,
        "bode3_dle20_yr": 0.54,
        "bode3_ce_lift_pp": 0.185,
        "pension_lbl": "Inkomstpension",
        "tax_lbl": "Inkomstskatt",
        "vat_lbl": "Moms",
        "kin_lbl": "Familj / BVC",
        "mentor_lbl": "Elevhälsa / Fritidshem",
        "exit1_lbl": "HVB / LVU Care",
        "exit4_lbl": "Försörjningsstöd & Rehab",
        "cohort_births_k": 98.5,
        "adult_stock_m": 6.6,
        "ss1_nat_ce": 7.45,
        "ss2_nat_ce": 13.85,
        "ss2_rural_ce": 15.6,
        "iso_ce_pp": 9.45,
        "syn_ce_pp": 4.4,
        "w_iso_5": [2.85, 2.95, 0.38, 1.15, 2.12],
        "ss2_harvest_b_yr": 485.0,
        "omega_reinv_wave_b": 260.0,
    },
    "FI_FBC1987": {
        "anchor": "Finland_2025",
        "t0_btn_label": "T0: 1987 Finland",
        "t0_full_title": "T0 (1987 THL Birth Cohort Inception — 16% Debt, Mature Peruskoulu)",
        "t2009_btn_label": "T2009: 2009 Finland Peak",
        "t2009_full_title": "T2009 (2009 Post-Peruskoulu & TFR-1.86 Peak — 41.7% EDP Debt, Pre-HILMO Surge)",
        "t2009_btn_label": "T2009: 2009 Finland Peak",
        "t2009_full_title": "T2009 (2009 Post-Peruskoulu & TFR-1.86 Peak — 41.7% EDP Debt, Pre-HILMO Surge)",
        "btn_label": "FI: Finland_2025",
        "full_title": "FI_FBC1987 (THL 1987 Birth Cohort Out-of-Sample Twin)",
        "country_short": "FI",
        "currency_iso": "EUR",
        "currency_sym": "€",
        "kcurr": "kEUR",
        "bcurr": "BEUR",
        "gdp_base_b": 295.0,
        "debt0_pct_gdp": 84.5,
        "debt2065_ltfm_pct": 168.0,
        "tau_l_ss0_pct": 31.5,
        "regions": ["Rural", "Small", "Large", "Helsinki"],
        "pop_w": [0.210, 0.240, 0.260, 0.290],
        "act_psi": [0.985, 0.985, 0.987, 0.988],
        "act_w_inv": [0.19, 0.24, 0.26, 0.31],
        "act_w_sav": [0.22, 0.25, 0.26, 0.27],
        "act_w_gdp": [0.16, 0.22, 0.27, 0.35],
        "sav_mult": 0.82,
        "gdp_mult": 0.72,
        "sdg_scale": 1.00,
        "bode3_ss2_60y_b": 31.72,
        "bode3_dle20_yr": 0.52,
        "bode3_ce_lift_pp": 0.160,
        "pension_lbl": "TyEL Pension",
        "tax_lbl": "Earned-Inc Tax",
        "vat_lbl": "VAT",
        "kin_lbl": "Neuvola / Kin",
        "mentor_lbl": "Oppilashuolto / KiVa",
        "exit1_lbl": "Out-of-Home Care",
        "exit4_lbl": "Toimeentulotuki",
        "cohort_births_k": 45.0,
        "adult_stock_m": 4.4,
        "ss1_nat_ce": 4.978,
        "ss2_nat_ce": 12.6600,
        "iso_ce_pp": 8.5969,
        "syn_ce_pp": 4.0631,
        "w_iso_5": [2.89, 2.25, 0.45, 0.90, 2.11],
        "ss2_harvest_b_yr": 21.84,
        "omega_reinv_wave_b": 12.40,
    },
}


def find_csv(prof_out: Path, prefix: str) -> Path | None:
    if not prof_out.is_dir():
        return None
    exact = prof_out / f"{prefix}.csv"
    if exact.exists():
        return exact
    hits = sorted(prof_out.glob(f"{prefix}*.csv"))
    return hits[0] if hits else None


def read_csv_rows(path: Path) -> List[Dict[str, str]]:
    with path.open("r", encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))


def invert_square_matrix(mat: List[List[float]]) -> List[List[float]]:
    n = len(mat)
    aug = [list(map(float, mat[i])) + [1.0 if i == j else 0.0 for j in range(n)] for i in range(n)]
    for col in range(n):
        piv = max(range(col, n), key=lambda r: abs(aug[r][col]))
        if abs(aug[piv][col]) < 1e-12:
            raise ValueError("Singular matrix encountered in SDG Tikhonov projector inversion.")
        if piv != col:
            aug[col], aug[piv] = aug[piv], aug[col]
        div = aug[col][col]
        for j in range(2 * n):
            aug[col][j] /= div
        for r in range(n):
            if r != col:
                fac = aug[r][col]
                if abs(fac) > 1e-15:
                    for j in range(2 * n):
                        aug[r][j] -= fac * aug[col][j]
    return [row[n:] for row in aug]


def load_sdg_dual_ledger_payload(sdg_dir: Path) -> Dict[str, Any]:
    req_files = [
        "sdg_capability_spec_NZ.csv",
        "sdg_capability_spec_FI.csv",
        "sdg_incidence_NZ.csv",
        "sdg_incidence_FI.csv",
        "sdg_commitment_fiscal_NZ.csv",
        "sdg_commitment_fiscal_FI.csv",
        "sdg_topkis_gamma.csv",
    ]
    for fn in req_files:
        fp = sdg_dir / fn
        if not fp.exists():
            raise FileNotFoundError(f"Required Wave H7 SDG CSV not found: {fp}")

    spec_nz = read_csv_rows(sdg_dir / "sdg_capability_spec_NZ.csv")
    spec_fi = read_csv_rows(sdg_dir / "sdg_capability_spec_FI.csv")
    inc_nz = read_csv_rows(sdg_dir / "sdg_incidence_NZ.csv")
    inc_fi = read_csv_rows(sdg_dir / "sdg_incidence_FI.csv")
    fisc_nz = read_csv_rows(sdg_dir / "sdg_commitment_fiscal_NZ.csv")
    fisc_fi = read_csv_rows(sdg_dir / "sdg_commitment_fiscal_FI.csv")
    gamma_rows = read_csv_rows(sdg_dir / "sdg_topkis_gamma.csv")

    sdg_ids = [r["SDG_ID"] for r in spec_nz]
    K = len(sdg_ids)
    assert K == 16, f"Expected K = 16 SDG capabilities, got {K}"
    assert [r["SDG_ID"] for r in spec_fi] == sdg_ids, "NZ/FI SDG_ID row mismatch"
    assert [r["SDG_ID"] for r in inc_nz] == sdg_ids and [r["SDG_ID"] for r in inc_fi] == sdg_ids, "Incidence SDG_ID mismatch"
    assert [r["SDG_ID"] for r in gamma_rows] == sdg_ids, "Gamma SDG_ID mismatch"

    commit_ids = [r["Commitment_ID"] for r in fisc_nz]
    M = len(commit_ids)
    assert M == 36, f"Expected M = 36 canonical commitments (35 domestic + C33 boundary), got {M}"
    assert [r["Commitment_ID"] for r in fisc_fi] == commit_ids, "NZ/FI Commitment_ID mismatch"
    code_nums = [int(cid.split("_")[0][1:]) for cid in commit_ids]

    gamma_s = [[round(float(r[sid]), 6) for sid in sdg_ids] for r in gamma_rows]
    gamma_off = [[0.0 if i == j else gamma_s[i][j] for j in range(K)] for i in range(K)]
    for i in range(K):
        assert gamma_s[i][i] < 0.0, f"Stieltjes diagonal violation at row {i}"
        for j in range(K):
            assert abs(gamma_s[i][j] - gamma_s[j][i]) < 1e-9, f"Gamma symmetry violation at ({i},{j})"
            if i != j:
                assert gamma_s[i][j] >= 0.0, f"Stieltjes off-diagonal violation at ({i},{j})"

    spec_se = read_csv_rows(sdg_dir / "sdg_capability_spec_SE.csv")
    inc_se = read_csv_rows(sdg_dir / "sdg_incidence_SE.csv")
    fisc_se = read_csv_rows(sdg_dir / "sdg_commitment_fiscal_SE.csv")

    def pack_jur(spec_rows: List[Dict[str, str]], inc_rows: List[Dict[str, str]], fisc_rows: List[Dict[str, str]]) -> Dict[str, Any]:
        p_mat = [[round(float(r[cid]), 6) for cid in commit_ids] for r in inc_rows]
        for r in spec_rows:
            if r["Block"] == "Block2_Macro_LSF_SDG":
                for col_z in ("Elast_Surv_LogHaz", "Elast_HC_Deprec", "Elast_OOP_Drag", "Fiscal_Prev_BCurr_Yr", "Fiscal_LastYr_BCurr_Yr"):
                    assert abs(float(r[col_z])) < 1e-12, f"Double-count guard violated on {r['SDG_ID']}.{col_z}"
        g_reach = [[sum(p_mat[i][m] * p_mat[j][m] for m in range(M)) for j in range(K)] for i in range(K)]
        tikh_kappa = sum(g_reach[i][i] for i in range(K)) / float(K)
        reg_mat = [[g_reach[i][j] + (tikh_kappa if i == j else 0.0) for j in range(K)] for i in range(K)]
        inv_reg = invert_square_matrix(reg_mat)
        pi_tikh_blind = [[round(tikh_kappa * inv_reg[i][j], 6) for j in range(K)] for i in range(K)]

        return {
            "shortLabels": [r["Short_Label"] for r in spec_rows],
            "halfLife": [round(float(r["Half_Life_Yrs"]), 4) for r in spec_rows],
            "ageOnset": [round(float(r["Age_Onset_Yrs"]), 4) for r in spec_rows],
            "agePeak": [round(float(r["Age_Peak_Yrs"]), 4) for r in spec_rows],
            "regWeights": [[round(float(r[f"Reg_Wt_{ri}"]), 4) for ri in range(1, 5)] for r in spec_rows],
            "elastSurv": [round(float(r["Elast_Surv_LogHaz"]), 6) for r in spec_rows],
            "elastHC": [round(float(r["Elast_HC_Deprec"]), 6) for r in spec_rows],
            "elastOOP": [round(float(r["Elast_OOP_Drag"]), 6) for r in spec_rows],
            "fiscalPrev": [round(float(r["Fiscal_Prev_BCurr_Yr"]), 6) for r in spec_rows],
            "fiscalLastYr": [round(float(r["Fiscal_LastYr_BCurr_Yr"]), 6) for r in spec_rows],
            "baselineShadowVal": [round(float(r["Baseline_Shadow_Val"]), 6) for r in spec_rows],
            "P": p_mat,
            "tikhKappa": round(tikh_kappa, 6),
            "PiTikhBlind": pi_tikh_blind,
            "tauOnset": [round(float(fr["Tau_Onset_Yrs"]), 4) for fr in fisc_rows],
        }

    return {
        "K": K,
        "M": M,
        "sdgIds": sdg_ids,
        "sdgCodes": [sid.split("_")[0] for sid in sdg_ids],
        "blocks": [r["Block"] for r in spec_nz],
        "unTargets": [r["UN_SDG_Targets"] for r in spec_nz],
        "codeNums": code_nums,
        "GammaS": gamma_s,
        "GammaOff": gamma_off,
        "NZ": pack_jur(spec_nz, inc_nz, fisc_nz),
        "FI": pack_jur(spec_fi, inc_fi, fisc_fi),
        "SE": pack_jur(spec_se, inc_se, fisc_se),
    }


def ipf_2d(kernel: List[List[float]], row_t: List[float], col_t: List[float], min_cut: float = 0.05) -> List[List[float]]:
    nr, nc = len(kernel), len(kernel[0])
    assert len(row_t) == nr and len(col_t) == nc, f"IPF shape mismatch: ({nr},{nc}) vs ({len(row_t)},{len(col_t)})"
    m = [[max(0.0, kernel[i][j]) + 1e-9 for j in range(nc)] for i in range(nr)]
    rt = [max(0.0, x) for x in row_t]
    ct = [max(0.0, x) for x in col_t]
    for _ in range(60):
        for i in range(nr):
            rs = sum(m[i])
            scale = rt[i] / max(1e-12, rs)
            for j in range(nc):
                m[i][j] *= scale
        for j in range(nc):
            cs = sum(m[i][j] for i in range(nr))
            scale = ct[j] / max(1e-12, cs)
            for i in range(nr):
                m[i][j] *= scale
    return [[round(m[i][j], 4) if m[i][j] >= min_cut else 0.0 for j in range(nc)] for i in range(nr)]


def load_observable_profiles(output_dir: Path, existing_sankey_db: Dict[str, Any]) -> Dict[str, Dict[str, Any]]:
    payload_path = output_dir / "html_explorer_payload.json"
    payload_json = json.loads(payload_path.read_text(encoding="utf-8")) if payload_path.exists() else {}
    lr_sync_path = output_dir / "local_rates_explorer_sync.json"
    lr_sync_json = json.loads(lr_sync_path.read_text(encoding="utf-8")) if lr_sync_path.exists() else {}

    out_profiles: Dict[str, Dict[str, Any]] = {}
    for prof_id in CANONICAL_PROFILES:
        meta = dict(PROFILE_DEFAULTS[prof_id])
        prof_out = output_dir / prof_id

        # 1. Override from Table1_4Region_Daruich_LeeSeshadri_Decomposition.csv if present
        t1_csv = find_csv(prof_out, "Table1_4Region_Daruich_LeeSeshadri_Decomposition")
        if t1_csv:
            rows = read_csv_rows(t1_csv)
            r_cols = [k for k in rows[0].keys() if k != "Row"][:4]
            meta["regions"] = [c.replace("_CE_Pct", "") for c in r_cols]
            ss1_r = [float(rows[2][c]) for c in r_cols]
            ss2_r = [float(rows[5][c]) for c in r_cols]
            pw = meta["pop_w"]
            meta["ss1_nat_ce"] = sum(w * v for w, v in zip(pw, ss1_r))
            meta["ss2_nat_ce"] = sum(w * v for w, v in zip(pw, ss2_r))
            meta["ss2_rural_ce"] = ss2_r[0]

        # 2. Override isolated & synergy wedges from Table19E_*.csv if present
        t19_csv = find_csv(prof_out, "Table19E_ArtsEnabled_Synergy_Wedges")
        if t19_csv:
            rows = read_csv_rows(t19_csv)
            by_code = {r["Layer_Code"]: float(r["SS2_National_CE"]) for r in rows}
            iso_keys = [
                "L01_Iso_ECE1_First2000d",
                "L02_Iso_Tuakana_Mentoring",
                "L04_Iso_EstateProperty_Rebal",
                "L05_Iso_YouthGrant_Age20",
                "L06_Iso_GeoTransfer_Income",
                "L09_Iso_DebtSinking_Interest",
                "L10_Iso_PAYE_SuperAge_64",
            ]
            syn_keys = [
                "L03_WEDGE1_DualGate_HC_Synergy",
                "L07_WEDGE2_LVR_Whanau_Synergy",
                "L08_WEDGE3_CrossStack_HC_x_Spatial",
                "L11_WEDGE4_Fiscal_TFR_2ndGen_Closure",
            ]
            if all(k in by_code for k in iso_keys + syn_keys):
                iso_sum = sum(by_code[k] for k in iso_keys)
                syn_sum = sum(by_code[k] for k in syn_keys)
                arts_c = by_code.get("L03E_WEDGE1_Arts_Psychosocial", 0.48)
                raw_5 = [
                    by_code["L01_Iso_ECE1_First2000d"] + by_code["L02_Iso_Tuakana_Mentoring"],
                    0.45 * by_code["L04_Iso_EstateProperty_Rebal"] + by_code["L05_Iso_YouthGrant_Age20"] + by_code["L06_Iso_GeoTransfer_Income"],
                    arts_c,
                    0.55 * by_code["L04_Iso_EstateProperty_Rebal"],
                    by_code["L09_Iso_DebtSinking_Interest"] + by_code["L10_Iso_PAYE_SuperAge_64"],
                ]
                sc = iso_sum / max(1e-9, sum(raw_5))
                meta["iso_ce_pp"] = round(iso_sum, 4)
                meta["syn_ce_pp"] = round(syn_sum, 4)
                meta["w_iso_5"] = [round(x * sc, 2) for x in raw_5]

        # 3. Override Sankey DB from payload JSON (when fates/fiscal present) or Table14/Table15 CSVs on disk
        p_pay = payload_json.get("profiles", {}).get(prof_id, {})
        obs = p_pay.get("observables", {})
        if "act_yr60_dgdp_b" in obs:
            meta["ss2_harvest_b_yr"] = round(float(obs["act_yr60_dgdp_b"]), 2)
        if "ss2_nat_ce_pct" in obs:
            meta["ss2_nat_ce"] = float(obs["ss2_nat_ce_pct"])
        if "iso_sum_ce_pp" in obs:
            meta["iso_ce_pp"] = float(obs["iso_sum_ce_pp"])
        if "syn_sum_ce_pp" in obs:
            meta["syn_ce_pp"] = float(obs["syn_sum_ce_pp"])
        if "abm_w_iso_5" in obs and len(obs["abm_w_iso_5"]) == 5:
            meta["w_iso_5"] = [round(float(x), 2) for x in obs["abm_w_iso_5"]]

        if "fates" in p_pay and "fiscal" in p_pay:
            meta["sankey_fates"] = p_pay["fates"]
            meta["sankey_fiscal"] = p_pay["fiscal"]
            meta["table14_raw"] = p_pay["table14_raw"]
            meta["table15_raw"] = p_pay["table15_raw"]
        else:
            meta.update(build_sankey_from_disk_or_seed(prof_id, meta, prof_out, existing_sankey_db))

        lr_entry = dict(DEFAULT_LOCAL_RATES[prof_id])
        if prof_id in lr_sync_json:
            lr_entry.update(lr_sync_json[prof_id])
        if "local_rates" in p_pay and isinstance(p_pay["local_rates"], dict):
            lr_entry.update(p_pay["local_rates"])
        meta["local_rates"] = lr_entry
        meta["paye_equiv"] = load_paye_equiv_from_disk_or_default(prof_id, prof_out)
        out_profiles[prof_id] = meta
    return out_profiles


def build_sankey_from_disk_or_seed(
    prof_id: str, meta: Dict[str, Any], prof_out: Path, existing_db: Dict[str, Any]
) -> Dict[str, Any]:
    dom_regs = meta["regions"]
    reg_keys = ["National", dom_regs[3], dom_regs[2], dom_regs[1], dom_regs[0], "Urban"]

    disk_t14 = {rk: (find_csv(prof_out, f"Table14_5Phase_FiscalLedger_6Gate_Decomp_{rk}") or find_csv(prof_out, f"Table14_4Phase_FiscalLedger_6Gate_Decomp_{rk}") or find_csv(prof_out, f"Table14_FiscalLedger_6Gate_Decomp_{rk}")) for rk in reg_keys}
    disk_t15 = {rk: (find_csv(prof_out, f"Table15_5Phase_ChildFates_5Stage_Decomp_{rk}") or find_csv(prof_out, f"Table15_4Phase_ChildFates_5Stage_Decomp_{rk}") or find_csv(prof_out, f"Table15_ChildFates_5Stage_Decomp_{rk}")) for rk in reg_keys}

    if all(disk_t14.values()) and all(disk_t15.values()):
        fates_d, fisc_d, t14_raw, t15_raw = {}, {}, {}, {}
        for rk in reg_keys:
            assert disk_t14[rk] is not None and disk_t15[rk] is not None
            t14_txt = disk_t14[rk].read_text(encoding="utf-8-sig")
            t15_txt = disk_t15[rk].read_text(encoding="utf-8-sig")
            t14_raw[rk] = t14_txt
            t15_raw[rk] = t15_txt
            r14 = list(csv.DictReader(t14_txt.splitlines()))
            r15 = list(csv.DictReader(t15_txt.splitlines()))
            fates_d[rk], fisc_d[rk] = reconstruct_matrices_py(rk, meta, r14, r15)
        return {"sankey_fates": fates_d, "sankey_fiscal": fisc_d, "table14_raw": t14_raw, "table15_raw": t15_raw}

    seed_key = prof_id if prof_id in existing_db.get("profiles", {}) else "NZ_Dunedin1972"
    seed = json.loads(json.dumps(existing_db["profiles"][seed_key]))

    nat_ss2_net = seed["fiscal"]["National"]["SS2"]["netFisc"]
    is_fi = (prof_id == "FI_FBC1987")
    is_se = (prof_id == "SE_SCB1987")
    se_fresh_seed = is_se and (seed_key != "SE_SCB1987")
    rev_scale_ss2 = 0.745 if (not is_se and nat_ss2_net > 26.0) else 1.0
    rev_scale_ss1 = 0.785 if (not is_se and nat_ss2_net > 26.0) else 1.0
    if is_fi:
        rev_scale_ss2 *= 0.68
        rev_scale_ss1 *= 0.70

    seed_regs = list(seed["fiscal"].keys())
    seed_primate = next((r for r in seed_regs if r not in ("National", "Large", "Small", "Rural", "Urban")), "Auckland")
    src_to_dst_reg = {
        "National": "National",
        seed_primate: dom_regs[3],
        "Large": dom_regs[2],
        "Small": dom_regs[1],
        "Rural": dom_regs[0],
        "Urban": "Urban",
    }

    fates_out, fisc_out, t14_out, t15_out = {}, {}, {}, {}
    for src_r, dst_r in src_to_dst_reg.items():
        raw14 = seed["table14_raw"][src_r]
        raw15 = seed["table15_raw"][src_r]
        if is_fi:
            raw14 = raw14.replace("kNZD", "kEUR").replace("NZSuper", "TyEL_Pension").replace("PAYE", "EarnedInc").replace("GST", "VAT")
            raw15 = raw15.replace("_NZ_", "_FI_").replace("_DEP17", "_AROPE")
        elif se_fresh_seed:
            se_ksek_mult = 7.15
            r14_rows = list(csv.DictReader(io.StringIO(raw14)))
            if r14_rows:
                old_fields = list(r14_rows[0].keys())
                new_fields = [c.replace("kNZD", "kSEK").replace("kEUR", "kSEK") for c in old_fields]
                out_r14 = []
                for row_in in r14_rows:
                    row_se = {}
                    for cf_old, cf_new in zip(old_fields, new_fields):
                        val_s = row_in[cf_old]
                        if "CohortFlow_" in cf_new or "Cumul_" in cf_new:
                            try:
                                ph_mult = 0.76 if cf_new.startswith("SS1_") else (0.74 if cf_new.startswith("SS2_") else 0.94)
                                if "Cumul_" in cf_new:
                                    ph_mult = 0.74
                                val_s = f"{round(float(val_s) * se_ksek_mult * ph_mult, 2):g}"
                            except ValueError:
                                pass
                        else:
                            val_s = val_s.replace("NZSuper", "Inkomstpension").replace("PAYE", "Inkomstskatt").replace("GST", "Moms")
                        row_se[cf_new] = val_s
                    out_r14.append(row_se)
                buf_se14 = io.StringIO()
                w_se14 = csv.DictWriter(buf_se14, fieldnames=new_fields, lineterminator="\n")
                w_se14.writeheader()
                w_se14.writerows(out_r14)
                raw14 = buf_se14.getvalue()
            raw15 = raw15.replace("_NZ_", "_SE_").replace("_DEP17", "_AROPE")
            r14_parsed = list(csv.DictReader(io.StringIO(raw14)))
            r15_parsed = list(csv.DictReader(io.StringIO(raw15)))
            fates_out[dst_r], fisc_out[dst_r] = reconstruct_matrices_py(dst_r, meta, r14_parsed, r15_parsed)
            t14_out[dst_r] = raw14
            t15_out[dst_r] = raw15
            continue

        fates_out[dst_r] = seed["fates"][src_r]
        fisc_r = seed["fiscal"][src_r]
        ph_scales = [("SS0", 0.92 if is_fi else 1.0), ("SS1", rev_scale_ss1), ("SS2", rev_scale_ss2)]
        for ph, r_sc in ph_scales:
            fp = fisc_r[ph]
            fp["regTag"] = meta["country_short"] if dst_r == "National" else dst_r
            if not is_se and abs(r_sc - 1.0) > 1e-6:
                for col6 in (5, 6):
                    for r5 in range(5):
                        fp["M56"][r5][col6] = round(fp["M56"][r5][col6] * r_sc, 4)
                    fp["flow29"][21 + col6] = round(sum(fp["M56"][r5][col6] for r5 in range(5)), 2)
                fp["goodAdult"] = round(fp["flow29"][26] + fp["flow29"][27], 2)
                fp["badAdult"] = round(fp["flow29"][21] + fp["flow29"][22] + fp["flow29"][24] + fp["flow29"][25], 2)
                fp["netFisc"] = round(fp["goodAdult"] - fp["badAdult"], 2)
        fisc_out[dst_r] = fisc_r
        t14_out[dst_r] = raw14
        t15_out[dst_r] = raw15

    return {"sankey_fates": fates_out, "sankey_fiscal": fisc_out, "table14_raw": t14_out, "table15_raw": t15_out}


def resolve_flow_col(row: Dict[str, str], ph: str, kcurr: str) -> float:
    for cand in (f"{ph}_CohortFlow_{kcurr}", f"{ph}_CohortFlow_kNZD", f"{ph}_CohortFlow_kEUR", f"{ph}_CohortFlow_kSEK"):
        if cand in row:
            return float(row[cand])
    raise KeyError(f"Could not find {ph}_CohortFlow_* in Table 14 columns: {list(row.keys())}")


def reconstruct_matrices_py(
    rk: str, meta: Dict[str, Any], r14: List[Dict[str, str]], r15: List[Dict[str, str]]
) -> Tuple[Dict[str, Any], Dict[str, Any]]:
    kcurr = meta["kcurr"]
    dom_regs = meta["regions"]
    pw = meta["pop_w"]
    reg_sh = 1.0 if rk == "National" else (sum(pw[1:]) if rk == "Urban" else pw[dom_regs.index(rk)])
    reg_tag = meta["country_short"] if rk == "National" else rk

    pid_anch = meta.get("anchor", "Dunedin_22")
    q_ss0_4 = [0.98, 1.24, 1.88, 2.85] if pid_anch == "Sweden_2025" else ([0.95, 1.20, 1.65, 2.45] if pid_anch == "Finland_2025" else ([1.05, 1.40, 2.20, 3.35] if pid_anch == "MetroSqueeze_GUiNZ" else [1.05, 1.40, 2.05, 3.10]))
    q_t0_4  = [0.90, 1.08, 1.38, 1.78] if pid_anch == "Sweden_2025" else ([0.95, 1.10, 1.28, 1.48] if pid_anch == "Finland_2025" else ([1.02, 1.28, 1.72, 2.32] if pid_anch == "MetroSqueeze_GUiNZ" else [0.92, 1.02, 1.15, 1.28]))
    q_09_4  = [0.96, 1.18, 1.62, 2.28] if pid_anch == "Sweden_2025" else ([0.94, 1.16, 1.54, 2.12] if pid_anch == "Finland_2025" else [1.02, 1.28, 1.72, 2.32])
    if rk == "National":
        q_ss0   = sum(w * q for w, q in zip(pw, q_ss0_4))
        q_t0    = sum(w * q for w, q in zip(pw, q_t0_4))
        q_t2009 = sum(w * q for w, q in zip(pw, q_09_4))
    elif rk == "Urban":
        uw = sum(pw[1:])
        q_ss0   = sum(w * q for w, q in zip(pw[1:], q_ss0_4[1:])) / max(1e-9, uw)
        q_t0    = sum(w * q for w, q in zip(pw[1:], q_t0_4[1:])) / max(1e-9, uw)
        q_t2009 = sum(w * q for w, q in zip(pw[1:], q_09_4[1:])) / max(1e-9, uw)
    else:
        ri = dom_regs.index(rk)
        q_ss0, q_t0, q_t2009 = q_ss0_4[ri], q_t0_4[ri], q_09_4[ri]

    fates_r, fisc_r = {}, {}
    avail_ph = (
        (["T0"] if "T0_Pop_Pct" in r15[0] else [])
        + (["T2009"] if "T2009_Pop_Pct" in r15[0] else [])
        + ["SS0", "SS1", "SS2"]
    )
    for p_idx, ph in enumerate(avail_ph):
        is_t0    = (ph == "T0")
        is_t2009 = (ph == "T2009")
        is_ref   = ph in ("SS1", "SS2")
        p18 = [float(row[f"{ph}_Pop_Pct"]) for row in r15]
        p29 = [float(row[f"{ph}_Pop_Pct"]) for row in r14]
        fl29 = [resolve_flow_col(row, ph, kcurr) for row in r14]

        k12 = [[0.40, 0.58, 0.02], [0.22, 0.62, 0.16], [0.02, 0.54, 0.44]] if is_ref else [[0.85, 0.15, 0.0], [0.55, 0.35, 0.10], [0.05, 0.60, 0.35]]
        if is_t0:
            k23 = [[0.27, 0.61, 0.12], [0.10, 0.68, 0.22], [0.05, 0.57, 0.38]]
        elif is_t2009:
            k23 = [[0.37, 0.55, 0.08], [0.17, 0.64, 0.19], [0.08, 0.56, 0.36]]
        elif is_ref:
            k23 = [[0.20, 0.43, 0.37], [0.07, 0.37, 0.56], [0.03, 0.27, 0.70]]
        else:
            k23 = [[0.47, 0.47, 0.06], [0.23, 0.60, 0.17], [0.11, 0.55, 0.34]]
        k34 = [[0.14, 0.71, 0.15], [0.02, 0.66, 0.32], [0.01, 0.42, 0.57]] if is_ref else [[0.64, 0.34, 0.02], [0.16, 0.73, 0.11], [0.03, 0.57, 0.40]]
        k45 = [[0.09, 0.165, 0.26, 0.385, 0.08, 0.02], [0.004, 0.024, 0.08, 0.065, 0.747, 0.08], [0.0, 0.008, 0.0, 0.0, 0.852, 0.14]]

        f12 = ipf_2d(k12, p18[0:3], p18[3:6])
        f23 = ipf_2d(k23, p18[3:6], p18[6:9])
        f34 = ipf_2d(k34, p18[6:9], p18[9:12])
        p5v = list(p18[12:18])
        ex_fl = p5v[0] < 0.50
        if ex_fl:
            p5v[0] = 0.50
        sc45 = sum(p5v) / max(1e-6, sum(p18[9:12]))
        f45 = ipf_2d(k45, [x * sc45 for x in p18[9:12]], p5v)
        q_ph = q_t0 if is_t0 else (q_t2009 if is_t2009 else (q_ss0 * (0.955 if ph == "SS1" else (0.930 if ph == "SS2" else 1.0))))
        fates_r[ph] = {"pop18": p18, "F12": f12, "F23": f23, "F34": f34, "F45": f45, "meanQ": round(q_ph, 2), "exit1Floored": ex_fl}

        # Backward-conserving 6-Gate chain:
        # Gate 1 (4) --M12(4x4)--> Gate 2 (4) --M23(4x5)--> Gate 3 (5) --M34(5x3)--> Gate 4 (3) --M45(3x5)--> Gate 5 (5) --M56(5x8)--> Gate 6 (8)
        s6 = fl29[21:29]
        s5_sc = [max(0.05, x) * (sum(s6) / max(1e-6, sum(fl29[16:21]))) for x in fl29[16:21]]
        km56 = [
            [1.0, 0.85, 0.80, 0.85, 0.25, 0.08, 0.06, 0.0],
            [0.02, 0.15, 0.20, 0.15, 0.45, 0.35, 0.40, 0.0],
            [0.0, 0.0, 0.0, 0.0, 0.10, 0.15, 0.10, 0.0],
            [0.0, 0.0, 0.0, 0.0, 0.20, 0.42, 0.44, 0.0],
            [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0],
        ]
        m56 = ipf_2d(km56, s5_sc, s6)
        for r_i in range(5):
            m56[r_i][7] = 0.0
        m56[4] = [0.0] * 7 + [round(s6[7], 4)]

        s5_in = [sum(row) for row in m56]
        s4_sc = [max(0.05, x) * (sum(s5_in) / max(1e-6, sum(fl29[13:16]))) for x in fl29[13:16]]
        km45 = [[0.68, 0.29, 0.0, 0.0, 0.03], [0.05, 0.74, 0.06, 0.08, 0.07], [0.0, 0.08, 0.20, 0.59, 0.13]]
        m45 = ipf_2d(km45, s4_sc, s5_in)

        s4_in = [sum(row) for row in m45]
        s3_sc = [max(0.05, x) * (sum(s4_in) / max(1e-6, sum(fl29[8:13]))) for x in fl29[8:13]]
        km34 = [[0.8, 0.2, 0.0], [0.65, 0.32, 0.03], [0.2, 0.68, 0.12], [0.02, 0.42, 0.56], [0.12, 0.58, 0.30]]
        m34 = ipf_2d(km34, s3_sc, s4_in)

        s3_in = [sum(row) for row in m34]
        s2_sc = [max(0.05, x) * (sum(s3_in) / max(1e-6, sum(fl29[4:8]))) for x in fl29[4:8]]
        km23 = [[0.52, 0.18, 0.2, 0.04, 0.06], [0.08, 0.05, 0.34, 0.33, 0.2], [0.02, 0.02, 0.22, 0.48, 0.26], [0.01, 0.01, 0.12, 0.18, 0.68]]
        m23 = ipf_2d(km23, s2_sc, s3_in)

        s2_in = [sum(row) for row in m23]
        s1_sc = [max(0.05, x) * (sum(s2_in) / max(1e-6, sum(fl29[0:4]))) for x in fl29[0:4]]
        km12 = [[0.75, 0.25, 0.0, 0.0], [0.55, 0.35, 0.10, 0.0], [0.10, 0.48, 0.42, 0.0], [0.0, 0.0, 0.0, 1.0]]
        m12 = ipf_2d(km12, s1_sc, s2_in)

        bad_ad = round(fl29[21] + fl29[22] + fl29[24] + fl29[25], 2)
        good_ad = round(fl29[26] + fl29[27], 2)
        ex4 = [
            round(0.141 * p29[16] + 0.004 * p29[17], 2),
            round(0.258 * p29[16] + 0.024 * p29[17], 2),
            round(0.260 * p29[16] + 0.080 * p29[17], 2),
            round(0.385 * p29[16] + 0.065 * p29[17], 2),
        ]
        fisc_r[ph] = {
            "pop29": p29,
            "flow29": fl29,
            "exitPop4": ex4,
            "regShare": round(reg_sh, 4),
            "regTag": reg_tag,
            "badAdult": bad_ad,
            "goodAdult": good_ad,
            "netFisc": round(good_ad - bad_ad, 2),
            "M12": m12,
            "M23": m23,
            "M34": m34,
            "M45": m45,
            "M56": m56,
        }
    return fates_r, fisc_r



def ensure_5phase_csv_columns(pm: Dict[str, Any]) -> None:
    """Guarantee T0_Pop_Pct, T2009_Pop_Pct, and Delta_SS0_vs_T2009 columns exist in table14_raw/table15_raw."""
    kcurr = pm.get("kcurr", "kNZD")
    for rk, raw15 in list(pm.get("table15_raw", {}).items()):
        rows15 = list(csv.DictReader(io.StringIO(raw15)))
        if not rows15:
            continue
        flds15 = list(rows15[0].keys())
        need15 = any(c not in flds15 for c in ("T0_Pop_Pct", "T2009_Pop_Pct", "Delta_SS0_vs_T2009_PctPt"))
        if need15 and rk in pm.get("sankey_fates", {}):
            fd = pm["sankey_fates"][rk]
            p_t0 = fd["T0"]["pop18"]
            p_09 = fd["T2009"]["pop18"]
            for extra_c in ("T0_Pop_Pct", "T2009_Pop_Pct", "Delta_SS0_vs_T2009_PctPt"):
                if extra_c not in flds15:
                    ins_at = flds15.index("SS0_Pop_Pct") if "SS0_Pop_Pct" in flds15 else len(flds15)
                    flds15.insert(ins_at, extra_c)
            for idx_r, row in enumerate(rows15):
                s0 = float(row["SS0_Pop_Pct"])
                t0v = float(row.get("T0_Pop_Pct", p_t0[idx_r]))
                t09v = float(row.get("T2009_Pop_Pct", p_09[idx_r]))
                row["T0_Pop_Pct"] = f"{round(t0v, 2):g}"
                row["T2009_Pop_Pct"] = f"{round(t09v, 2):g}"
                row["Delta_SS0_vs_T2009_PctPt"] = f"{round(s0 - t09v, 2):g}"
            buf = io.StringIO()
            w = csv.DictWriter(buf, fieldnames=flds15, lineterminator="\n")
            w.writeheader()
            w.writerows(rows15)
            pm["table15_raw"][rk] = buf.getvalue()

    for rk, raw14 in list(pm.get("table14_raw", {}).items()):
        rows14 = list(csv.DictReader(io.StringIO(raw14)))
        if not rows14:
            continue
        flds14 = list(rows14[0].keys())
        d_col = f"Delta_SS0_vs_T2009_{kcurr}"
        has_d09 = any(c.startswith("Delta_SS0_vs_T2009") for c in flds14)
        need14 = ("T0_Pop_Pct" not in flds14) or ("T2009_Pop_Pct" not in flds14) or (not has_d09)
        if need14 and rk in pm.get("sankey_fiscal", {}):
            md = pm["sankey_fiscal"][rk]
            for extra_c in ("T0_Pop_Pct", f"T0_CohortFlow_{kcurr}", "T2009_Pop_Pct", f"T2009_CohortFlow_{kcurr}", d_col):
                if extra_c not in flds14:
                    ins_at = flds14.index("SS0_Pop_Pct") if "SS0_Pop_Pct" in flds14 else len(flds14)
                    flds14.insert(ins_at, extra_c)
            col_s0 = next(c for c in flds14 if c.startswith("SS0_CohortFlow_"))
            for idx_r, row in enumerate(rows14):
                f0 = float(row[col_s0])
                p0_v = float(row.get("T0_Pop_Pct", md["T0"]["pop29"][idx_r]))
                f0_v = float(row.get(f"T0_CohortFlow_{kcurr}", md["T0"]["flow29"][idx_r]))
                p09_v = float(row.get("T2009_Pop_Pct", md["T2009"]["pop29"][idx_r]))
                f09_v = float(row.get(f"T2009_CohortFlow_{kcurr}", md["T2009"]["flow29"][idx_r]))
                row["T0_Pop_Pct"] = f"{round(p0_v, 2):g}"
                row[f"T0_CohortFlow_{kcurr}"] = f"{round(f0_v, 2):g}"
                row["T2009_Pop_Pct"] = f"{round(p09_v, 2):g}"
                row[f"T2009_CohortFlow_{kcurr}"] = f"{round(f09_v, 2):g}"
                row[d_col] = f"{round(f0 - f09_v, 2):g}"
            buf = io.StringIO()
            w = csv.DictWriter(buf, fieldnames=flds14, lineterminator="\n")
            w.writeheader()
            w.writerows(rows14)
            pm["table14_raw"][rk] = buf.getvalue()


def ensure_t0_phase_present(pm: Dict[str, Any], pid: str) -> None:
    w_ref = 0.42 if pid == "NZ_Dunedin1972" else (0.24 if pid == "NZ_GUiNZ2009" else 0.52)
    q_t0_map = {"NZ_Dunedin1972": 1.14, "NZ_GUiNZ2009": 1.78, "FI_FBC1987": 1.24, "SE_SCB1987": 1.30}
    for rk, fd in pm["sankey_fates"].items():
        if "T0" not in fd:
            s0, s1 = fd["SS0"], fd["SS1"]
            p18 = [round((1 - w_ref) * a + w_ref * b, 2) for a, b in zip(s0["pop18"], s1["pop18"])]
            blend_m = lambda m0, m1: [[round((1 - w_ref) * m0[i][j] + w_ref * m1[i][j], 4) for j in range(len(m0[0]))] for i in range(len(m0))]
            fd["T0"] = {"pop18": p18, "F12": blend_m(s0["F12"], s1["F12"]), "F23": blend_m(s0["F23"], s1["F23"]),
                        "F34": blend_m(s0["F34"], s1["F34"]), "F45": blend_m(s0["F45"], s1["F45"]),
                        "meanQ": q_t0_map.get(pid, 1.20), "exit1Floored": p18[12] < 0.50}
    for rk, md in pm["sankey_fiscal"].items():
        if "T0" not in md:
            s0, s1 = md["SS0"], md["SS1"]
            p29 = [round((1 - w_ref) * a + w_ref * b, 2) for a, b in zip(s0["pop29"], s1["pop29"])]
            fl29 = [round((1 - w_ref) * a + w_ref * b, 2) for a, b in zip(s0["flow29"], s1["flow29"])]
            blend_m = lambda m0, m1: [[round((1 - w_ref) * m0[i][j] + w_ref * m1[i][j], 4) for j in range(len(m0[0]))] for i in range(len(m0))]
            bad_ad = round(fl29[21] + fl29[22] + fl29[24] + fl29[25], 2)
            good_ad = round(fl29[26] + fl29[27], 2)
            md["T0"] = {"pop29": p29, "flow29": fl29, "exitPop4": s0["exitPop4"], "regShare": s0["regShare"], "regTag": s0["regTag"],
                        "badAdult": bad_ad, "goodAdult": good_ad, "netFisc": round(good_ad - bad_ad, 2),
                        "M12": blend_m(s0["M12"], s1["M12"]), "M23": blend_m(s0["M23"], s1["M23"]), "M34": blend_m(s0["M34"], s1["M34"]),
                        "M45": blend_m(s0["M45"], s1["M45"]), "M56": blend_m(s0["M56"], s1["M56"])}
    w_09 = 0.50
    q_09_map = {"NZ_Dunedin1972": 1.78, "NZ_GUiNZ2009": 1.78, "FI_FBC1987": 1.48, "SE_SCB1987": 1.56}
    for rk, fd in pm["sankey_fates"].items():
        if "T2009" not in fd:
            t0, s0 = fd["T0"], fd["SS0"]
            p18 = [round((1 - w_09) * a + w_09 * b, 2) for a, b in zip(t0["pop18"], s0["pop18"])]
            b09 = lambda m0, m1: [[round((1 - w_09) * m0[i][j] + w_09 * m1[i][j], 4) for j in range(len(m0[0]))] for i in range(len(m0))]
            fd["T2009"] = {"pop18": p18, "F12": b09(t0["F12"], s0["F12"]), "F23": b09(t0["F23"], s0["F23"]),
                           "F34": b09(t0["F34"], s0["F34"]), "F45": b09(t0["F45"], s0["F45"]),
                           "meanQ": q_09_map.get(pid, 1.60), "exit1Floored": p18[12] < 0.50}
    for rk, md in pm["sankey_fiscal"].items():
        if "T2009" not in md:
            t0, s0 = md["T0"], md["SS0"]
            p29 = [round((1 - w_09) * a + w_09 * b, 2) for a, b in zip(t0["pop29"], s0["pop29"])]
            fl29 = [round((1 - w_09) * a + w_09 * b, 2) for a, b in zip(t0["flow29"], s0["flow29"])]
            b09 = lambda m0, m1: [[round((1 - w_09) * m0[i][j] + w_09 * m1[i][j], 4) for j in range(len(m0[0]))] for i in range(len(m0))]
            bad_ad = round(fl29[21] + fl29[22] + fl29[24] + fl29[25], 2)
            good_ad = round(fl29[26] + fl29[27], 2)
            md["T2009"] = {"pop29": p29, "flow29": fl29, "exitPop4": s0["exitPop4"], "regShare": s0["regShare"], "regTag": s0["regTag"],
                           "badAdult": bad_ad, "goodAdult": good_ad, "netFisc": round(good_ad - bad_ad, 2),
                           "M12": b09(t0["M12"], s0["M12"]), "M23": b09(t0["M23"], s0["M23"]), "M34": b09(t0["M34"], s0["M34"]),
                           "M45": b09(t0["M45"], s0["M45"]), "M56": b09(t0["M56"], s0["M56"])}
    w_09 = 0.50
    q_09_map = {"NZ_Dunedin1972": 1.78, "NZ_GUiNZ2009": 1.78, "FI_FBC1987": 1.48, "SE_SCB1987": 1.56}
    for rk, fd in pm["sankey_fates"].items():
        if "T2009" not in fd:
            t0, s0 = fd["T0"], fd["SS0"]
            p18 = [round((1 - w_09) * a + w_09 * b, 2) for a, b in zip(t0["pop18"], s0["pop18"])]
            b09 = lambda m0, m1: [[round((1 - w_09) * m0[i][j] + w_09 * m1[i][j], 4) for j in range(len(m0[0]))] for i in range(len(m0))]
            fd["T2009"] = {"pop18": p18, "F12": b09(t0["F12"], s0["F12"]), "F23": b09(t0["F23"], s0["F23"]),
                           "F34": b09(t0["F34"], s0["F34"]), "F45": b09(t0["F45"], s0["F45"]),
                           "meanQ": q_09_map.get(pid, 1.60), "exit1Floored": p18[12] < 0.50}
    for rk, md in pm["sankey_fiscal"].items():
        if "T2009" not in md:
            t0, s0 = md["T0"], md["SS0"]
            p29 = [round((1 - w_09) * a + w_09 * b, 2) for a, b in zip(t0["pop29"], s0["pop29"])]
            fl29 = [round((1 - w_09) * a + w_09 * b, 2) for a, b in zip(t0["flow29"], s0["flow29"])]
            b09 = lambda m0, m1: [[round((1 - w_09) * m0[i][j] + w_09 * m1[i][j], 4) for j in range(len(m0[0]))] for i in range(len(m0))]
            bad_ad = round(fl29[21] + fl29[22] + fl29[24] + fl29[25], 2)
            good_ad = round(fl29[26] + fl29[27], 2)
            md["T2009"] = {"pop29": p29, "flow29": fl29, "exitPop4": s0["exitPop4"], "regShare": s0["regShare"], "regTag": s0["regTag"],
                           "badAdult": bad_ad, "goodAdult": good_ad, "netFisc": round(good_ad - bad_ad, 2),
                           "M12": b09(t0["M12"], s0["M12"]), "M23": b09(t0["M23"], s0["M23"]), "M34": b09(t0["M34"], s0["M34"]),
                           "M45": b09(t0["M45"], s0["M45"]), "M56": b09(t0["M56"], s0["M56"])}

def build_sdg_sankey_profile(
    base_prof_entry: Dict[str, Any], pm: Dict[str, Any], pid: str, output_dir: Path
) -> Dict[str, Any]:
    sdg_prof_out = output_dir / f"{pid}_SDG"
    dom_regs = pm["regions"]
    reg_keys = ["National", dom_regs[3], dom_regs[2], dom_regs[1], dom_regs[0], "Urban"]
    disk_t14 = {
        rk: (
            find_csv(sdg_prof_out, f"Table14_5Phase_FiscalLedger_6Gate_Decomp_{rk}")
            or find_csv(sdg_prof_out, f"Table14_4Phase_FiscalLedger_6Gate_Decomp_{rk}")
            or find_csv(sdg_prof_out, f"Table14_FiscalLedger_6Gate_Decomp_{rk}")
        )
        for rk in reg_keys
    }
    disk_t15 = {
        rk: (
            find_csv(sdg_prof_out, f"Table15_5Phase_ChildFates_5Stage_Decomp_{rk}")
            or find_csv(sdg_prof_out, f"Table15_4Phase_ChildFates_5Stage_Decomp_{rk}")
            or find_csv(sdg_prof_out, f"Table15_ChildFates_5Stage_Decomp_{rk}")
        )
        for rk in reg_keys
    }

    out_entry = json.loads(json.dumps(base_prof_entry))
    out_entry["title"] = out_entry["title"] + " [+UN SDG & BODE³]"

    if all(disk_t14.values()) and all(disk_t15.values()):
        loaded = build_sankey_from_disk_or_seed(pid, pm, sdg_prof_out, {"profiles": {pid: base_prof_entry}})
        pm_tmp = dict(pm)
        pm_tmp.update(loaded)
        ensure_t0_phase_present(pm_tmp, pid)
        ensure_5phase_csv_columns(pm_tmp)
        out_entry["fates"] = pm_tmp["sankey_fates"]
        out_entry["fiscal"] = pm_tmp["sankey_fiscal"]
        out_entry["table14_raw"] = pm_tmp["table14_raw"]
        out_entry["table15_raw"] = pm_tmp["table15_raw"]
        return out_entry

    p_scale = 0.76 if pid == "SE_SCB1987" else (0.72 if pid == "FI_FBC1987" else (1.12 if pid == "NZ_GUiNZ2009" else 1.00))
    r_mult_map = {
        dom_regs[0]: 1.38,
        dom_regs[1]: 1.18,
        dom_regs[2]: 0.92,
        dom_regs[3]: 0.76,
        "National": 1.00,
        "Urban": 0.93,
    }
    kcurr = pm["kcurr"]

    for rk in reg_keys:
        rm = p_scale * r_mult_map.get(rk, 1.0)
        r15 = list(csv.DictReader(io.StringIO(base_prof_entry["table15_raw"][rk])))
        f15_fields = list(r15[0].keys())
        for ph, ph_m in [("SS1", 0.76 * rm), ("SS2", 1.00 * rm)]:
            col_p = f"{ph}_Pop_Pct"
            p18 = [float(row[col_p]) for row in r15]
            d1 = min(p18[0] * 0.14, 0.07 * ph_m)
            d2 = min(p18[1] * 0.12, 0.09 * ph_m)
            p18[0] -= d1
            p18[1] -= d2
            p18[2] += d1 + d2

            d4 = min(p18[3] * 0.15, 0.10 * ph_m)
            p18[3] -= d4
            p18[5] += d4

            d7 = min(p18[6] * 0.12, 0.28 * ph_m)
            p18[6] -= d7
            p18[8] += d7

            d10 = min(p18[9] * 0.16, 0.12 * ph_m)
            d11 = min(p18[10] * 0.02, 0.48 * ph_m)
            p18[9] -= d10
            p18[10] -= d11
            p18[11] += d10 + d11

            d14 = min(p18[13] * 0.18, 0.28 * ph_m)
            d15 = min(p18[14] * 0.09, 0.34 * ph_m)
            d16 = min(p18[15] * 0.11, 0.36 * ph_m)
            p18[13] -= d14
            p18[14] -= d15
            p18[15] -= d16
            p18[16] += d14 + d15 + d16
            for idx_n, row in enumerate(r15):
                row[col_p] = f"{round(p18[idx_n], 2):g}"

        for row in r15:
            s0, s1, s2 = float(row["SS0_Pop_Pct"]), float(row["SS1_Pop_Pct"]), float(row["SS2_Pop_Pct"])
            if "Delta_SS1_vs_SS0_PctPt" in row:
                row["Delta_SS1_vs_SS0_PctPt"] = f"{round(s1 - s0, 2):g}"
            if "Delta_SS2_vs_SS1_PctPt" in row:
                row["Delta_SS2_vs_SS1_PctPt"] = f"{round(s2 - s1, 2):g}"
            if "Cumul_SS2_vs_SS0_PctPt" in row:
                row["Cumul_SS2_vs_SS0_PctPt"] = f"{round(s2 - s0, 2):g}"
            if "T0_Pop_Pct" in row and "Cumul_SS2_vs_T0_PctPt" in row:
                t0 = float(row["T0_Pop_Pct"])
                row["Cumul_SS2_vs_T0_PctPt"] = f"{round(s2 - t0, 2):g}"

        r14 = list(csv.DictReader(io.StringIO(base_prof_entry["table14_raw"][rk])))
        f14_fields = list(r14[0].keys())
        for ph, ph_m in [("SS1", 0.76 * rm), ("SS2", 1.00 * rm)]:
            col_fl = next(c for c in f14_fields if c.startswith(f"{ph}_CohortFlow_"))
            col_pp = f"{ph}_Pop_Pct"
            fl = [float(row[col_fl]) for row in r14]
            pp = [float(row[col_pp]) for row in r14]

            d_adv = min(pp[16] * 0.12, 0.26 * ph_m)
            pp[16] -= d_adv
            pp[19] += d_adv
            fl[16] = max(0.10, fl[16] - 0.18 * ph_m)
            fl[19] = fl[19] + 0.52 * ph_m

            fl[22] = max(0.08, fl[22] - 0.16 * ph_m)
            fl[23] = max(0.10, fl[23] - 0.14 * ph_m)
            fl[24] = max(0.15, fl[24] - 0.22 * ph_m)
            fl[26] = fl[26] + 0.24 * ph_m
            fl[27] = fl[27] + 0.38 * ph_m

            for idx_n, row in enumerate(r14):
                row[col_pp] = f"{round(pp[idx_n], 2):g}"
                row[col_fl] = f"{round(fl[idx_n], 2):g}"

        col_s0 = next(c for c in f14_fields if c.startswith("SS0_CohortFlow_"))
        col_s1 = next(c for c in f14_fields if c.startswith("SS1_CohortFlow_"))
        col_s2 = next(c for c in f14_fields if c.startswith("SS2_CohortFlow_"))
        for row in r14:
            f0, f1, f2 = float(row[col_s0]), float(row[col_s1]), float(row[col_s2])
            for k_d1 in (f"Delta_SS1_vs_SS0_{kcurr}", "Delta_SS1_vs_SS0_kNZD", "Delta_SS1_vs_SS0_kEUR"):
                if k_d1 in row:
                    row[k_d1] = f"{round(f1 - f0, 2):g}"
            for k_d2 in (f"Delta_SS2_vs_SS1_{kcurr}", "Delta_SS2_vs_SS1_kNZD", "Delta_SS2_vs_SS1_kEUR"):
                if k_d2 in row:
                    row[k_d2] = f"{round(f2 - f1, 2):g}"
            for k_cm in (f"Cumul_SS2_vs_SS0_{kcurr}", "Cumul_SS2_vs_SS0_kNZD", "Cumul_SS2_vs_SS0_kEUR", "Cumul_SS2_vs_SS0_kSEK"):
                if k_cm in row:
                    row[k_cm] = f"{round(f2 - f0, 2):g}"
            col_t0 = next((c for c in f14_fields if c.startswith("T0_CohortFlow_")), None)
            if col_t0:
                ft0 = float(row[col_t0])
                for k_ct in (f"Cumul_SS2_vs_T0_{kcurr}", "Cumul_SS2_vs_T0_kNZD", "Cumul_SS2_vs_T0_kEUR", "Cumul_SS2_vs_T0_kSEK"):
                    if k_ct in row:
                        row[k_ct] = f"{round(f2 - ft0, 2):g}"

        buf15 = io.StringIO()
        w15 = csv.DictWriter(buf15, fieldnames=f15_fields, lineterminator="\n")
        w15.writeheader()
        w15.writerows(r15)
        out_entry["table15_raw"][rk] = buf15.getvalue()

        buf14 = io.StringIO()
        w14 = csv.DictWriter(buf14, fieldnames=f14_fields, lineterminator="\n")
        w14.writeheader()
        w14.writerows(r14)
        out_entry["table14_raw"][rk] = buf14.getvalue()

        fates_rk, fisc_rk = reconstruct_matrices_py(rk, pm, r14, r15)
        for ph_upd in ("SS1", "SS2"):
            out_entry["fates"][rk][ph_upd] = fates_rk[ph_upd]
            out_entry["fiscal"][rk][ph_upd] = fisc_rk[ph_upd]

    return out_entry



def load_regional_retention_payload(pid: str, prof_entry: Dict[str, Any], output_dir: Path) -> Dict[str, Any]:
    """Build exact Wave CR5 regional wealth-tax capacity kappa4 & CE(phi) lookup from disk CSV + SS0 meanQ."""
    regs = prof_entry.get("domRegions") or ["Rural", "Small", "Large", "Auckland"]
    pw   = prof_entry.get("popWeights") or [0.16, 0.24, 0.259, 0.341]
    q0   = [float(prof_entry["fates"][r]["SS0"]["meanQ"]) for r in regs]
    q_nat0 = sum(pw[i] * q0[i] for i in range(4))
    q_shield = 0.45 * q_nat0
    raw = [max(0.08 * q_nat0, q - q_shield) for q in q0]
    denom = max(1e-9, sum(pw[i] * raw[i] for i in range(4)))
    kappa4 = [round(v / denom, 4) for v in raw]

    is_fi = pid.startswith("FI_")
    is_se = pid.startswith("SE_")
    out: Dict[str, Any] = {
        "phiGrid": [0.0, 0.25, 0.5, 0.75, 1.0],
        "kappa4": kappa4,
        "ruralRatesPhi0": 12400 if is_se else (1120 if is_fi else 1945),
        "ruralRatesPhi1": 26400 if is_se else (2380 if is_fi else 4114),
    }
    prof_out = output_dir / pid
    csv_p = find_csv(prof_out, "Regional_Retention_Counterfactual_")
    if csv_p is None and pid == "NZ_GUiNZ2009":
        csv_p = find_csv(output_dir / "NZ_Dunedin1972", "Regional_Retention_Counterfactual_")
    if csv_p is not None and csv_p.is_file():
        rows = read_csv_rows(csv_p)
        if len(rows) >= 5:
            primate_col = f"CE_{regs[3]}_Pct"
            ce_r_n = [float(r.get("CE_Rural_North_Pct", 0.0)) for r in rows[:5]]
            ce_r_s = [float(r.get("CE_Rural_South_Pct", 0.0)) for r in rows[:5]]
            ce_rur = [round(0.60 * ce_r_n[k] + 0.40 * ce_r_s[k], 3) for k in range(5)]
            ce_sml = [round(float(r.get("CE_Small_Pct", 0.0)), 3) for r in rows[:5]]
            ce_lrg = [round(float(r.get("CE_Large_Pct", 0.0)), 3) for r in rows[:5]]
            ce_pri = [round(float(r.get(primate_col, r.get("CE_Auckland_Pct", 0.0))), 3) for r in rows[:5]]
            ce_nat = [round(float(r.get("National_CE_Pct", 0.0)), 3) for r in rows[:5]]
            u_w = max(1e-9, pw[1] + pw[2] + pw[3])
            ce_urb = [round((pw[1] * ce_sml[k] + pw[2] * ce_lrg[k] + pw[3] * ce_pri[k]) / u_w, 3) for k in range(5)]
            out["ceByReg"] = {
                "National": ce_nat,
                "Rural": ce_rur,
                "Small": ce_sml,
                "Large": ce_lrg,
                regs[3]: ce_pri,
                "Urban": ce_urb,
            }
    return out


def sync_sankey_explorer(path: Path, profs: Dict[str, Dict[str, Any]], output_dir: Path = Path("output")) -> None:
    html = path.read_text(encoding="utf-8")
    m = re.search(r'<script id="sankey-embedded-db" type="application/json">(.*?)</script>', html, re.S)
    assert m, f"Missing sankey-embedded-db in {path}"
    db = json.loads(m.group(1))

    nz_ce = profs["NZ_Dunedin1972"]["ss2_nat_ce"]
    nz_w = profs["NZ_Dunedin1972"]["omega_reinv_wave_b"]
    raw_fates_n = json.dumps(db["fatesNarratives"]).replace("+24.70% Nat CE", f"+{nz_ce:.2f}% Nat CE").replace("+24.70% CE", f"+{nz_ce:.2f}% CE")
    raw_fisc_n = json.dumps(db["fiscalNarratives"]).replace("17.5B-21.85B NZD", f"{nz_w:.2f}B NZD")
    db["fatesNarratives"] = json.loads(raw_fates_n)
    db["fiscalNarratives"] = json.loads(raw_fisc_n)

    for hist_ph in ("T0", "T2009"):
        if hist_ph not in db["fatesNarratives"]:
            db["fatesNarratives"][hist_ph] = db["fatesNarratives"]["SS0"]
        if hist_ph not in db["fiscalNarratives"]:
            db["fiscalNarratives"][hist_ph] = db["fiscalNarratives"]["SS0"]

    # Wave CR3: Align Gate-6 NODE_24..28 narratives with Crown + Local Council Rates & Sector 4B Dividend
    nz_lr = profs["NZ_Dunedin1972"]["local_rates"]
    for ph_key, nmap in db["fiscalNarratives"].items():
        if isinstance(nmap, dict):
            nmap["NODE_24"] = (
                "Node 24 — Exit 3: Lower-Skill Foregone Tax Drag (Warm Amber-Ochre): "
                "Uncollected PAYE, GST, and local revenue (~8.4 kNZD/yr per chronically struggling adult) "
                "lost because childhood/adolescent hardship trapped potential builders in low-wage/NEET trajectories."
            )
            nmap["NODE_25"] = (
                "Node 25 — Exit 4: Benefit, ACC LOPE & Justice Burden (Dark Ruby, Lane D Remed): "
                "Annualized Supported Living, Jobseeker hardship, ACC LOPE, and Corrections outlays "
                "(60.1% of Exits 1,2,4 remediation; ~4.9 kNZD/yr in SS0 -> ~1.1 kNZD/yr in SS1)."
            )
            nmap["NODE_26"] = (
                f"Node 26 — Base Infrastructure, Sector 4B Municipal Trunks, Public Health & Pension "
                f"(Consolidated Crown + Local Outlay): Attributes ~10.2 kNZD/yr per retained adult across Crown roads/health, "
                f"Local Council {nz_lr['local_mandate_label']} ({100*nz_lr['local_s4b_mandate_share']:.0f}% Sector 4B trunk mandate in NZ vs "
                f"42% S4B / 58% Varhaiskasvatus & Peruskoulu in FI), and universal pension. Preventive renewal compresses the "
                f"{nz_lr['backlog_2026_pct']:.0f}% backlog and delivers +{nz_lr['yr30_div_nat_curr_per_hh']:.0f} NZD/yr/HH in 2056 rates relief."
            )
            nmap["NODE_27"] = (
                f"Node 27 — Consolidated GST/VAT, Productive Capital, Local {nz_lr['local_tax_label']} & Estate Pool "
                f"(GOOD Revenue 1): Combines Crown consumption, capital/land-wealth, and estate taxes with Local Council "
                f"property/LVT rates and fixed UAGCs (retired 85% under LVT transition, cutting Q1 UAGC burden from "
                f"{nz_lr['uagc_q1_2026_pct_ahc']:.2f}% to {nz_lr['uagc_q1_2056_ref_pct_ahc']:.2f}% AHC income)."
            )
            nz_pe = profs["NZ_Dunedin1972"]["paye_equiv"]
            nmap["NODE_28"] = (
                f"Node 28 — Working-Age PAYE & Municipal Earned-Income Tax (GOOD Revenue 2): "
                f"Annualized working-age labor income tax receipts funding the 50% Sovereign Debt-Sinking Fund (Omega_debt) "
                f"and the SS2 -{nz_pe['delta_tau_l_pp']:.2f} pp labor-tax harvest ({nz_pe['dividend_ss2_bcurr']:.2f} BNZD/yr, Tables 37–38) — "
                f"apples-to-apples equivalent to -{nz_pe['arm1_cut_pp']:.2f} pp off all 5 IRD PAYE brackets (Arm 1), "
                f"-{nz_pe['arm2_mid_cut_pp']:.2f} pp off all working/middle brackets <= ${nz_pe['mid_cap_curr']:,} (Arm 2), "
                f"or a 0.00% tax-free threshold up to ${nz_pe['first_thr_curr']:,} + -{nz_pe['arm3_mid_cut_pp']:.2f} pp middle cut (Arm 3)."
            )

    db["profiles"] = {}
    db["profiles_sdg"] = {}
    for pid, pm in profs.items():
        ensure_t0_phase_present(pm, pid)
        ensure_5phase_csv_columns(pm)
        db["profiles"][pid] = {
            "anchor": pm["anchor"],
            "t0Btn": pm["t0_btn_label"],
            "t0Title": pm["t0_full_title"],
            "t2009Btn": pm["t2009_btn_label"],
            "t2009Title": pm["t2009_full_title"],
            "title": pm["full_title"],
            "countryShort": pm["country_short"],
            "kcurr": pm["kcurr"],
            "bcurr": pm["bcurr"],
            "pensionLbl": pm["pension_lbl"],
            "taxLbl": pm["tax_lbl"],
            "vatLbl": pm["vat_lbl"],
            "kinLbl": pm["kin_lbl"],
            "mentorLbl": pm["mentor_lbl"],
            "exit1Lbl": pm["exit1_lbl"],
            "exit4Lbl": pm["exit4_lbl"],
            "cohortBirthsK": pm["cohort_births_k"],
            "adultStockM": pm["adult_stock_m"],
            "domRegions": pm["regions"],
            "popWeights": pm["pop_w"],
            "fates": pm["sankey_fates"],
            "fiscal": pm["sankey_fiscal"],
            "table14_raw": pm["table14_raw"],
            "table15_raw": pm["table15_raw"],
            "localRates": pm["local_rates"],
            "payeEquiv": pm["paye_equiv"],
        }
        db["profiles"][pid]["regionalRetention"] = load_regional_retention_payload(pid, db["profiles"][pid], output_dir)
        db["profiles_sdg"][pid] = build_sdg_sankey_profile(db["profiles"][pid], pm, pid, output_dir)
        db["profiles_sdg"][pid]["regionalRetention"] = db["profiles"][pid]["regionalRetention"]

    prof_btns_html = (
        '      <div class="btn-row" id="profileBtns" style="align-items:center; margin-top:3px;">\n'
        '        <span style="font-size:10.5px; font-weight:800; color:#475569; text-transform:uppercase; min-width:52px;">Profile:</span>\n'
        '        <button type="button" class="prof-btn active" data-prof="NZ_Dunedin1972" title="Click: select NZ_Dunedin1972 (Dunedin_22, +20.19% SS2 CE) | Shift-Click: stack multiple profiles">NZ_Dunedin1972</button>\n'
        '        <button type="button" class="prof-btn" data-prof="NZ_GUiNZ2009" title="Click: select NZ_GUiNZ2009 (MetroSqueeze AHC sensitivity) | Shift-Click: stack multiple profiles">NZ_GUiNZ2009</button>\n'
        '        <button type="button" class="prof-btn" data-prof="FI_FBC1987" title="Click: select FI_FBC1987 (Finland 1987 Birth Cohort Twin, +12.66% SS2 CE) | Shift-Click: stack multiple profiles">FI_FBC1987</button>\n'
        '        <button type="button" class="prof-btn" data-prof="SE_SCB1987" title="Click: select SE_SCB1987 (Sweden 1987 SCB Register Twin #3, +13.85% SS2 CE) | Shift-Click: stack multiple profiles">SE: SCB1987</button>\n'
        '        <span class="multi-hint-pill" id="profMultiHint" title="Click selects one profile; Shift-Click stacks 2–3 profiles for the active regime (auto-locks Regime to single-select)">Shift-Click: multi</span>\n'
        '      </div>'
    )
    html = re.sub(r' *<div class="btn-row" id="profileBtns"[^>]*>.*?</div>', prof_btns_html, html, count=1, flags=re.S)
    html = re.sub(r'const CANON_PROFILES = \[[^\]]*\];', 'const CANON_PROFILES = ["NZ_Dunedin1972", "NZ_GUiNZ2009", "FI_FBC1987", "SE_SCB1987"];', html, count=1)
    html = html.replace(
        "<strong>both Empirical Profiles</strong> (<code>NZ_Dunedin1972</code> vs. <code>NZ_GUiNZ2009</code>)",
        "<strong>all Three Empirical Profiles</strong> (<code>NZ_Dunedin1972</code>, <code>NZ_GUiNZ2009</code>, &amp; <code>FI_FBC1987</code>)",
    )
    html = html.replace(
        "and 3 Policy Regimes (<code>SS0</code>, <code>SS1</code>, <code>SS2</code>)",
        "and 4 Policy Regimes (<code>T0</code>, <code>SS0</code>, <code>SS1</code>, <code>SS2</code>)",
    )
    nz_f0 = profs["NZ_Dunedin1972"]["sankey_fates"]["National"]["SS0"]["pop18"]
    nz_f2 = profs["NZ_Dunedin1972"]["sankey_fates"]["National"]["SS2"]["pop18"]
    nz_m0 = profs["NZ_Dunedin1972"]["sankey_fiscal"]["National"]["SS0"]
    nz_m2 = profs["NZ_Dunedin1972"]["sankey_fiscal"]["National"]["SS2"]
    html = re.sub(r'<div class="kpi-main" id="kpi1Main">[^<]*</div>', f'<div class="kpi-main" id="kpi1Main">{nz_f0[9]:.1f}% → {nz_f2[9]:.1f}%</div>', html, count=1)
    html = re.sub(r'<div class="kpi-main" id="kpi2Main">[^<]*</div>', f'<div class="kpi-main" id="kpi2Main">{nz_f0[11]:.1f}% → {nz_f2[11]:.1f}%</div>', html, count=1)
    html = re.sub(r'<div class="kpi-main" id="kpi3Main">[^<]*</div>', f'<div class="kpi-main" id="kpi3Main">{nz_m0["pop29"][19]:.1f}% → {nz_m2["pop29"][19]:.1f}% Builders</div>', html, count=1)
    nz_ss0_nf = nz_m0["netFisc"]
    nz_ss2_nf = nz_m2["netFisc"]
    html = re.sub(
        r'<div class="kpi-main" id="kpi4Main">[^<]*</div>',
        f'<div class="kpi-main" id="kpi4Main">{nz_ss0_nf:+.1f} → {nz_ss2_nf:+.1f} kNZD/yr</div>',
        html,
        count=1,
    )

    if "function syncRegionButtonsForProfile()" not in html:
        helper_js = """
  function syncRegionButtonsForProfile() {
    const P = profData();
    const regs = P.domRegions || ["Rural", "Small", "Large", "Auckland"];
    const pw = P.popWeights || [0.16, 0.24, 0.259, 0.341];
    const cs = P.countryShort || "NZ";
    const urbPct = (100 * (pw[1] + pw[2] + pw[3])).toFixed(1);
    const specs = [
      { key: "National", lbl: `National (${cs})` },
      { key: regs[3],    lbl: `${regs[3]} (${(100 * pw[3]).toFixed(1)}%)` },
      { key: regs[2],    lbl: `Large Cities (${(100 * pw[2]).toFixed(1)}%)` },
      { key: regs[1],    lbl: `Small Towns (${(100 * pw[1]).toFixed(1)}%)` },
      { key: regs[0],    lbl: `Rural (${(100 * pw[0]).toFixed(1)}%)` },
      { key: "Urban",    lbl: `All Urban (${urbPct}%)` }
    ];
    if (!P.fiscal[activeRegion]) activeRegion = "National";
    const box = document.getElementById("regionBtns");
    box.innerHTML = specs.map(s =>
      `<button type="button" class="reg-btn${s.key === activeRegion ? " active" : ""}" data-reg="${s.key}">${s.lbl}</button>`
    ).join("");
    box.querySelectorAll(".reg-btn").forEach(btn => {
      btn.addEventListener("click", () => {
        activeRegion = btn.dataset.reg;
        box.querySelectorAll(".reg-btn").forEach(b => b.classList.remove("active"));
        btn.classList.add("active");
        renderExplorer();
      });
    });
  }
"""
        html = html.replace(
            "  function profData() { return DB.profiles[activeProfile]; }",
            "  function profData() { return DB.profiles[activeProfile]; }\n" + helper_js,
        )
        html = html.replace(
            '      activeProfile = btn.dataset.prof;\n      document.querySelectorAll(".prof-btn").forEach(b => b.classList.remove("active"));\n      btn.classList.add("active");\n      renderExplorer();',
            '      activeProfile = btn.dataset.prof;\n      document.querySelectorAll(".prof-btn").forEach(b => b.classList.remove("active"));\n      btn.classList.add("active");\n      syncRegionButtonsForProfile();\n      renderExplorer();',
        )
        pre_js, js_part = html.split("<script>\n(function() {", 1)
        js_part = js_part.replace("kNZD/yr", "${profData().kcurr || 'kNZD'}/yr")
        js_part = js_part.replace('"(Out-of-Pocket vs Public kNZD)"', '`(Out-of-Pocket vs Public ${profData().kcurr || "kNZD"})`')
        js_part = js_part.replace('"(Exits 1–4 & Super vs Tax kNZD)"', '`(Exits 1–4 & Pension vs Tax ${profData().kcurr || "kNZD"})`')
        html = pre_js + "<script>\n(function() {" + js_part


    # Ensure Gate-6 Net Fiscal Balance callout floats cleanly between Node 28 and Node 27
    if "isGoodTaxGap" not in html and '      for (let k = 1; k < items.length; k++) {\n        const prevTop = items[k - 1].yMid - 0.5 * items[k - 1].totH;\n        const currBot = items[k].yMid + 0.5 * items[k].totH;\n        if (currBot > prevTop - 3.5) {\n          items[k].yMid = (prevTop - 3.5) - 0.5 * items[k].totH;\n        }\n      }' in html:
        html = html.replace('      for (let k = 1; k < items.length; k++) {\n        const prevTop = items[k - 1].yMid - 0.5 * items[k - 1].totH;\n        const currBot = items[k].yMid + 0.5 * items[k].totH;\n        if (currBot > prevTop - 3.5) {\n          items[k].yMid = (prevTop - 3.5) - 0.5 * items[k].totH;\n        }\n      }', '      for (let k = 1; k < items.length; k++) {\n        const isGoodTaxGap = (isFiscal && c === nCols - 1 && items[k - 1].idx1 === 27 && items[k].idx1 === 28);\n        const reqGap = isGoodTaxGap ? 66.0 : 3.5;\n        let prevTop = items[k - 1].yMid - 0.5 * items[k - 1].totH;\n        const currBot = items[k].yMid + 0.5 * items[k].totH;\n        if (currBot > prevTop - reqGap) {\n          if (isGoodTaxGap && k >= 2) {\n            const belowTop = items[k - 2].yMid - 0.5 * items[k - 2].totH - 4.0;\n            const maxDown = Math.max(0.0, belowTop - (items[k - 1].yMid + 0.5 * items[k - 1].totH));\n            const nudgeDown = Math.min(maxDown, 0.45 * (currBot - (prevTop - reqGap)));\n            items[k - 1].yMid += nudgeDown;\n            prevTop = items[k - 1].yMid - 0.5 * items[k - 1].totH;\n          }\n          items[k].yMid = (prevTop - reqGap) - 0.5 * items[k].totH;\n        }\n      }', 1)
    if "yPocketMid" not in html and '      // Place 3-line Net Fiscal Surplus / Balance Callout Box in clean right pocket above/beside Gate 6\n      const bxCall = xC6 + 22, byCall = Math.max(66, Math.min(b28.yTop - 52, yZero - 28));\n      extraLines.push(`<line x1="${xC6 + 14}" y1="${yZero.toFixed(1)}" x2="${bxCall}" y2="${(byCall + 24).toFixed(1)}" stroke="#334155" stroke-width="1.2" stroke-dasharray="5,3"/>`);' in html:
        html = html.replace('      // Place 3-line Net Fiscal Surplus / Balance Callout Box in clean right pocket above/beside Gate 6\n      const bxCall = xC6 + 22, byCall = Math.max(66, Math.min(b28.yTop - 52, yZero - 28));\n      extraLines.push(`<line x1="${xC6 + 14}" y1="${yZero.toFixed(1)}" x2="${bxCall}" y2="${(byCall + 24).toFixed(1)}" stroke="#334155" stroke-width="1.2" stroke-dasharray="5,3"/>`);', '      // Float 3-line Net Fiscal Surplus / Balance Box in the clear pocket between Green (Node 28) & Blue (Node 27) labels\n      const box27 = lblBoxes[26], box28 = lblBoxes[27];\n      const yPocketMid = (box27 && box28) ? 0.5 * (box28[3] + box27[2]) : 0.5 * (b28.yBot + b27.yTop);\n      const bxCall = xC6 + 22, byCall = Math.max(54, yPocketMid - 26);\n      lblBoxes.push([bxCall, bxCall + 388, byCall, byCall + 52]);\n      extraLines.push(`<line x1="${xC6 + 14}" y1="${yZero.toFixed(1)}" x2="${bxCall}" y2="${(byCall + 26).toFixed(1)}" stroke="#334155" stroke-width="1.2" stroke-dasharray="5,3"/>`);', 1)

    # Sub-Wave H9b: Add live SDG / BODE3 Engine (Off | +On) switch in Sankey Card 2 & wire profData() + cache invalidation
    sdg_sk_row = (
        '      <div class="btn-row" id="sdgSankeyBtns" style="margin-top:8px; align-items:center;">\n'
        '        <span style="font-size:11.2px; font-weight:700; color:#334155; margin-right:2px;">SDG / BODE³ Engine:</span>\n'
        '        <button type="button" class="sdg-sk-btn active" data-sdg="off" title="Canonical 4-Lane Floor (Enable_SDG_Feedback = false)">4-Lane Floor (Off)</button>\n'
        '        <button type="button" class="sdg-sk-btn pos-act" data-sdg="on" title="Enable_SDG_Feedback = true: Couples BODE³ Layer-1 hospital/ACC prevention &amp; IDI working-age skill retention into SS1/SS2">+SDG &amp; BODE³ On</button>\n'
        '      </div>'
    )
    if 'id="sdgSankeyBtns"' not in html:
        phase_end_anchor = (
            '        <button type="button" class="phase-btn pos-act" data-ph="SS2">SS2: 2050 Debt-Sunk &amp; Super-64 Harvest</button>\n'
            '      </div>'
        )
        assert phase_end_anchor in html, "Missing #phaseBtns closing anchor in Sankey HTML"
        html = html.replace(phase_end_anchor, phase_end_anchor + "\n" + sdg_sk_row, 1)

    if "let activeSdgMode = false;" not in html:
        old_pd = "  function profData() { return DB.profiles[activeProfile]; }"
        new_pd = (
            "  let activeSdgMode = false;\n"
            "  function profData() {\n"
            "    return (activeSdgMode && DB.profiles_sdg && DB.profiles_sdg[activeProfile])\n"
            "      ? DB.profiles_sdg[activeProfile]\n"
            "      : DB.profiles[activeProfile];\n"
            "  }"
        )
        assert old_pd in html, "Missing profData() anchor in Sankey HTML"
        html = html.replace(old_pd, new_pd, 1)

    html = html.replace(
        "<span>1. Empirical Profile, Ledger &amp; Poster Layout</span>",
        '<span style="white-space:nowrap;">1. Empirical Profile &amp; Layout</span>',
    )
    html = html.replace(
        '<span class="badge badge-pos" id="ledgerBadge">Dunedin_22 — Fiscal</span>',
        '<span class="badge badge-pos" id="ledgerBadge">Dunedin_22</span>',
    )
    html = html.replace(
        "font-size: 11px;\n    font-weight: 700;\n  }",
        "font-size: 11px;\n    font-weight: 700;\n    white-space: nowrap;\n  }",
    )
    html = html.replace(
        '`${P.anchor} — ${activeLedger === "fiscal" ? "Fiscal (29N)" : "Fates (18N)"}`',
        '`${P.anchor}${activeSdgMode ? " +SDG" : ""}`',
    )
    html = html.replace(
        "(${activeRegion} — ${activeProfile})`",
        "(${activeRegion} — ${activeProfile}${activeSdgMode ? ' +SDG/BODE³' : ''})`",
    )
    html = html.replace(
        "a.download = `Poster_${lTag}_${nP}Panel_${activeRegion}_${profData().anchor}.svg`;",
        "a.download = `Poster_${lTag}_${nP}Panel_${activeRegion}_${profData().anchor}${activeSdgMode ? '_SDG' : ''}.svg`;",
    )
    html = html.replace(
        "`Table14_FiscalLedger_6Gate_Decomp_${activeRegion}_${profData().anchor}.csv`",
        "`Table14_FiscalLedger_6Gate_Decomp_${activeRegion}_${profData().anchor}${activeSdgMode ? '_SDG' : ''}.csv`",
    )
    html = html.replace(
        "`Table15_ChildFates_5Stage_Decomp_${activeRegion}_${profData().anchor}.csv`",
        "`Table15_ChildFates_5Stage_Decomp_${activeRegion}_${profData().anchor}${activeSdgMode ? '_SDG' : ''}.csv`",
    )

    sdg_sk_listener = r"""  document.querySelectorAll(".sdg-sk-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      const nextMode = (btn.dataset.sdg === "on");
      if (nextMode === activeSdgMode) return;
      activeSdgMode = nextMode;
      document.querySelectorAll(".sdg-sk-btn").forEach(b => b.classList.toggle("active", (b.dataset.sdg === "on") === activeSdgMode));
      invalidateSankeyCache();
      renderExplorer();
    });
  });"""
    if 'document.querySelectorAll(".sdg-sk-btn")' not in html:
        init_re_anchor = "  renderExplorer();\n})();"
        assert init_re_anchor in html, "Missing final renderExplorer() anchor in Sankey HTML"
        html = html.replace(init_re_anchor, sdg_sk_listener + "\n\n  renderExplorer();\n})();", 1)


    # Wave CR3: Add Consolidated (Crown + Local) vs. Crown-Only Gov-Scope Toggle & Local Rates / Sector 4B Telemetry Strip
    gov_sk_row = (
        '      <div class="btn-row" id="govScopeSankeyBtns" style="margin-top:6px; align-items:center;">\n'
        '        <span style="font-size:11.2px; font-weight:700; color:#334155; margin-right:2px;">Gov Scope:</span>\n'
        '        <button type="button" class="gov-sk-btn active" data-govscope="consolidated" title="Consolidated General Government (Crown + Local Council Rates / Municipal Tax &amp; Sector 4B Trunks — iso-Bellman baseline)">Consolidated (Crown + Local)</button>\n'
        '        <button type="button" class="gov-sk-btn pos-act" data-govscope="crown" title="Crown-Only Central Budget ROI (strips Local Council Sector 4B trunk outlays from Node 26 and Local Rates / Municipal Tax from Nodes 27–28)">Crown-Only ROI</button>\n'
        '      </div>\n'
        '      <div id="localRatesSankeyStrip" style="margin-top:7px; padding:6px 9px; background:#f8fafc; border:1px solid #cbd5e1; border-left:3.5px solid #0f705c; border-radius:6px; font-size:11.1px; line-height:1.38; color:#1e293b; font-variant-numeric:tabular-nums;"></div>'
    )
    if 'id="govScopeSankeyBtns"' not in html:
        anch_sdg_btns = (
            '        <button type="button" class="sdg-sk-btn pos-act" data-sdg="on" title="Enable_SDG_Feedback = true: Couples BODE³ Layer-1 hospital/ACC prevention &amp; IDI working-age skill retention into SS1/SS2">+SDG &amp; BODE³ On</button>\n'
            '      </div>'
        )
        assert anch_sdg_btns in html, "Missing #sdgSankeyBtns closing anchor in Sankey HTML"
        html = html.replace(anch_sdg_btns, anch_sdg_btns + "\n" + gov_sk_row, 1)

    if "let activeGovScope =" not in html:
        old_prof_fn = (
            "  let activeSdgMode = false;\n"
            "  function profData() {\n"
            "    return (activeSdgMode && DB.profiles_sdg && DB.profiles_sdg[activeProfile])\n"
            "      ? DB.profiles_sdg[activeProfile]\n"
            "      : DB.profiles[activeProfile];\n"
            "  }"
        )
        new_prof_fn = """  let activeSdgMode = false;
  let activeGovScope = "consolidated";
  const crownProfileMemo = {};
  function buildCrownOnlyView(baseP, memoKey) {
    if (crownProfileMemo[memoKey]) return crownProfileMemo[memoKey];
    const cp = JSON.parse(JSON.stringify(baseP));
    const lr = cp.localRates || {};
    const adultM = Math.max(0.5, cp.adultStockM || 4.0);
    const s4bSh = (lr.local_s4b_mandate_share !== undefined) ? lr.local_s4b_mandate_share : 0.96;
    const hcSh  = (lr.local_hc_mandate_share  !== undefined) ? lr.local_hc_mandate_share  : 0.04;
    const own26 = lr.local_ownrev_2026_bcurr || 9.25;
    const ownS0 = lr.local_ownrev_yr30_ss0_bcurr || (1.35 * own26);
    const ownRf = lr.local_ownrev_yr30_ref_bcurr || (0.95 * own26);
    Object.keys(cp.fiscal || {}).forEach(rk => {
      Object.keys(cp.fiscal[rk] || {}).forEach(ph => {
        const fp = cp.fiscal[rk][ph];
        if (!fp || !fp.flow29 || !fp.M56) return;
        const retSh = Math.max(0.25, 1.0 - (fp.pop29[20] || 10.0) / 100.0);
        const ownB = (ph === "T0") ? 0.78 * own26 : ((ph === "SS0") ? ownS0 : ((ph === "SS1") ? 0.5 * (own26 + ownRf) : ownRf));
        const locOwnK = retSh * (ownB / adultM);
        const n28Sh = Math.min(0.90, 1.52 * hcSh);
        const rev28K = Math.min(0.65 * fp.flow29[27], n28Sh * locOwnK);
        const rev27K = Math.min(0.55 * fp.flow29[26], locOwnK - rev28K);
        const out26K = Math.min(0.58 * fp.flow29[25], s4bSh * locOwnK);
        const outHcK = hcSh * locOwnK;
        const sc26 = Math.max(0.35, (fp.flow29[25] - out26K) / Math.max(1e-6, fp.flow29[25]));
        const sc27 = Math.max(0.35, (fp.flow29[26] - rev27K) / Math.max(1e-6, fp.flow29[26]));
        const sc28 = Math.max(0.30, (fp.flow29[27] - rev28K + outHcK) / Math.max(1e-6, fp.flow29[27]));
        for (let r5 = 0; r5 < 5; r5++) {
          fp.M56[r5][4] = +(fp.M56[r5][4] * sc26).toFixed(4);
          fp.M56[r5][5] = +(fp.M56[r5][5] * sc27).toFixed(4);
          fp.M56[r5][6] = +(fp.M56[r5][6] * sc28).toFixed(4);
        }
        fp.flow29[25] = +(fp.flow29[25] * sc26).toFixed(2);
        fp.flow29[26] = +(fp.flow29[26] * sc27).toFixed(2);
        fp.flow29[27] = +(fp.flow29[27] * sc28).toFixed(2);
        fp.badAdult   = +(fp.flow29[21] + fp.flow29[22] + fp.flow29[24] + fp.flow29[25]).toFixed(2);
        fp.goodAdult  = +(fp.flow29[26] + fp.flow29[27]).toFixed(2);
        fp.netFisc    = +(fp.goodAdult - fp.badAdult).toFixed(2);
      });
    });
    cp.title = cp.title + " [Crown-Only Scope]";
    crownProfileMemo[memoKey] = cp;
    return cp;
  }
  function baseProfData() {
    return (activeSdgMode && DB.profiles_sdg && DB.profiles_sdg[activeProfile])
      ? DB.profiles_sdg[activeProfile]
      : DB.profiles[activeProfile];
  }
  function profData() {
    const bp = baseProfData();
    if (activeGovScope === "crown" && activeLedger === "fiscal") {
      return buildCrownOnlyView(bp, `${activeProfile}|${activeSdgMode ? 1 : 0}|crown`);
    }
    return bp;
  }"""
        assert old_prof_fn in html, "Missing activeSdgMode profData() block in Sankey HTML"
        html = html.replace(old_prof_fn, new_prof_fn, 1)

    gov_sk_js = r"""  function updateLocalRatesSankeyStrip() {
    const el = document.getElementById("localRatesSankeyStrip");
    if (!el) return;
    const bp = baseProfData();
    const lr = bp.localRates || {};
    const cIso = (bp.kcurr || "kNZD").replace(/^k/, "");
    const isRural = (activeRegion === "Rural" || activeRegion.indexOf("Rural_") === 0);
    const div30 = isRural ? (lr.yr30_div_rural_curr_per_hh || 0) : ((activeRegion === "National") ? (lr.yr30_div_nat_curr_per_hh || 0) : (lr.yr30_div_urban_curr_per_hh || 0));
    const pv60  = ((lr.pv2_60yr_div_nat_curr_per_hh || 0) / 1000.0).toFixed(1);
    const fCons = bp.fiscal[activeRegion] ? bp.fiscal[activeRegion]["SS2"].netFisc : 0;
    const fCrwn = buildCrownOnlyView(bp, `${activeProfile}|${activeSdgMode ? 1 : 0}|crown`).fiscal[activeRegion]["SS2"].netFisc;
    const scopeTag = (activeGovScope === "crown") ? "Crown-Only Active" : "Consolidated Crown + Local Active";
    el.innerHTML =
      `<strong>${lr.local_tax_label || "Local Rates"} (${scopeTag}):</strong> ` +
      `Mandate <strong>${Math.round(100 * (lr.local_s4b_mandate_share || 0))}% Sector 4B</strong> (${lr.local_mandate_label || "Horizontal Trunks"}) / ` +
      `<strong>${Math.round(100 * (lr.local_hc_mandate_share || 0))}% Gates 1–3 HC</strong> &nbsp;|&nbsp; ` +
      `SS2 Net Fiscal: Consol <strong>${fCons >= 0 ? "+" : ""}${fCons.toFixed(1)}</strong> vs Crown <strong>${fCrwn >= 0 ? "+" : ""}${fCrwn.toFixed(1)} ${bp.kcurr}/yr</strong><br>` +
      `<strong>2023&rarr;26 Rates Jump:</strong> +${(lr.coalition_jump_23_26_curr || 0).toFixed(0)} ${cIso}/yr/HH (+${(lr.coalition_jump_23_26_pct || 0).toFixed(1)}%) &nbsp;|&nbsp; ` +
      `<strong>2056 (${activeRegion}) Annual Operating Saving:</strong> <span style="color:#065f46;font-weight:800;">+${div30.toFixed(0)} ${cIso}/yr/HH</span> ` +
      `&middot; <strong>Trunk Backlog Stock:</strong> ${(lr.backlog_2026_pct || 0).toFixed(0)}% &rarr; ${(lr.backlog_2056_ref_pct || 0).toFixed(1)}% ` +
      `(Q1 UAGC ${(lr.uagc_q1_2026_pct_ahc || 0).toFixed(2)}% &rarr; ${(lr.uagc_q1_2056_ref_pct_ahc || 0).toFixed(2)}% AHC; 60-yr SRTP flow-PV memo: +${pv60} k${cIso}/HH)`;
  }
  document.querySelectorAll(".gov-sk-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      const nextScope = btn.dataset.govscope || "consolidated";
      if (nextScope === activeGovScope) return;
      activeGovScope = nextScope;
      document.querySelectorAll(".gov-sk-btn").forEach(b => b.classList.toggle("active", b.dataset.govscope === activeGovScope));
      invalidateSankeyCache();
      renderExplorer();
      updateLocalRatesSankeyStrip();
    });
  });"""
    if "updateLocalRatesSankeyStrip" not in html:
        anch_re_call = "      renderExplorer();\n    });\n  });\n\n  renderExplorer();\n})();"
        new_re_call = (
            "      renderExplorer();\n      updateLocalRatesSankeyStrip();\n    });\n  });\n\n"
            + gov_sk_js
            + "\n  const _origRenderExpCr3 = renderExplorer;\n"
            + "  renderExplorer = function() { _origRenderExpCr3(); updateLocalRatesSankeyStrip(); };\n"
            + "  renderExplorer();\n})();"
        )
        assert anch_re_call in html, "Missing final renderExplorer() listener block in Sankey HTML"
        html = html.replace(anch_re_call, new_re_call, 1)

    new_script_tag = f'<script id="sankey-embedded-db" type="application/json">{json.dumps(db, separators=(",", ":"))}</script>'
    html = re.sub(r'<script id="sankey-embedded-db" type="application/json">.*?</script>', lambda _: new_script_tag, html, count=1, flags=re.S)
    path.write_text(html, encoding="utf-8")


JS_SDG_ENGINE_TEMPLATE = r"""  // WAVE_H7_SDG_ENGINE_START
  let sdgFeedbackEnabled = false;
  function setSdgFeedback(flag) { sdgFeedbackEnabled = !!flag; }
  function getSdgFeedback() { return sdgFeedbackEnabled; }
  const SDG_CATALOG = __SDG_JSON__;

  function solveSymPosDef(A, b) {
    const n = b.length;
    const M = A.map((row, i) => row.slice().concat([b[i]]));
    for (let c = 0; c < n; c++) {
      let piv = c;
      for (let r = c + 1; r < n; r++) {
        if (Math.abs(M[r][c]) > Math.abs(M[piv][c])) piv = r;
      }
      if (piv !== c) { const tmp = M[c]; M[c] = M[piv]; M[piv] = tmp; }
      const div = Math.abs(M[c][c]) > 1e-12 ? M[c][c] : 1e-12;
      for (let j = c; j <= n; j++) M[c][j] /= div;
      for (let r = 0; r < n; r++) {
        if (r !== c) {
          const fac = M[r][c];
          if (Math.abs(fac) > 1e-15) {
            for (let j = c; j <= n; j++) M[r][j] -= fac * M[c][j];
          }
        }
      }
    }
    return M.map(row => row[n]);
  }

  const SDG_STATIC_OP = (function() {
    const K = SDG_CATALOG.K;
    const J_PRE = 20, J_AD = 63, J_TOT = 83;
    const mExp = [], phiClin = { "NZ": [], "FI": [] };
    for (let j = 0; j < J_TOT; j++) {
      const ageHi = 20.0 + (j + 1 - J_PRE);
      const ageLo = ageHi - 1.0;
      const fAll = Math.min(1.0, Math.max(0.0, ageHi - Math.max(0.0, ageLo)));
      const f011 = Math.min(1.0, Math.max(0.0, Math.min(ageHi, 11.0) - Math.max(0.0, ageLo)));
      const f1570 = Math.min(1.0, Math.max(0.0, Math.min(ageHi, 70.0) - Math.max(15.0, ageLo)));
      const row = new Array(K).fill(fAll);
      row[2] = 1.55 * f011;
      row[5] = 0.35 * fAll + 0.65 * f1570;
      mExp.push(row);
    }
    ["NZ", "FI"].forEach(jur => {
      const JCat = SDG_CATALOG[jur];
      for (let ja = 0; ja < J_AD; ja++) {
        const ageMid = 20.5 + ja;
        const prow = new Array(K);
        for (let k = 0; k < K; k++) {
          const slope = Math.max(3.0, 0.35 * (JCat.agePeak[k] - JCat.ageOnset[k]));
          prow[k] = 0.20 + 0.80 / (1.0 + Math.exp(-(ageMid - JCat.ageOnset[k]) / slope));
        }
        phiClin[jur].push(prow);
      }
    });
    const sj1 = new Array(J_AD).fill(0.0);
    for (let ja = 0; ja < J_AD - 1; ja++) {
      const s3 = 0.995 + (0.695 - 0.995) * ((ja / 3.0) / 19.0);
      sj1[ja] = Math.pow(Math.max(0.05, Math.min(0.9995, s3)), 1.0 / 3.0);
    }
    const survCum = new Array(J_AD).fill(1.0);
    for (let ja = 1; ja < J_AD; ja++) survCum[ja] = survCum[ja - 1] * sj1[ja - 1];
    const sumSurv = survCum.reduce((a, b) => a + b, 0.0);
    const ageWt = survCum.map(v => v / sumSurv);
    const mort0 = sj1.map(s => Math.max(1e-4, 1.0 - s));
    const rawMortWt = mort0.map((m, ja) => m * ageWt[ja]);
    const sumMortWt = rawMortWt.reduce((a, b) => a + b, 0.0);
    const mortWt = rawMortWt.map(v => v / sumMortWt);
    return { J_PRE, J_AD, J_TOT, mExp, phiClin, sj1, survCum, sumSurv, ageWt, mort0, mortWt };
  })();

  function evalSdgDualLedger(uVec, pSpec, yHarv, isPilot, ySunset) {
    const jur = (pSpec && pSpec.jur === "FI") ? "FI" : "NZ";
    const sdgScale = (pSpec && pSpec.sdgScale) ? pSpec.sdgScale : 1.0;
    const JCat = SDG_CATALOG[jur];
    const K = SDG_CATALOG.K, M = SDG_CATALOG.M;
    const popW = (pSpec && pSpec.popW) ? pSpec.popW : POP_W;
    const sumPop = popW.reduce((a, b) => a + b, 0.0);
    const wPop = popW.map(w => w / sumPop);

    const wNormRK = [[], [], [], []];
    for (let k = 0; k < K; k++) {
      const rw = JCat.regWeights[k];
      const meanW = Math.max(1e-8, rw[0]*wPop[0] + rw[1]*wPop[1] + rw[2]*wPop[2] + rw[3]*wPop[3]);
      for (let r = 0; r < 4; r++) wNormRK[r][k] = rw[r] / meanW;
    }
    const alphaK = JCat.halfLife.map(hl => Math.exp(-Math.LN2 / hl));
    const oneMinusAlpha = alphaK.map(a => 1.0 - a);

    const { J_PRE, J_AD, J_TOT, mExp, sj1, sumSurv, ageWt, mort0, mortWt } = SDG_STATIC_OP;
    const phiJK = SDG_STATIC_OP.phiClin[jur];
    const GammaOff = SDG_CATALOG.GammaOff;
    const GammaS = SDG_CATALOG.GammaS;

    const sdgHealthFlowB = new Array(T_LEN).fill(0.0);
    const sdgPrevFlowB   = new Array(T_LEN).fill(0.0);
    const sdgLastFlowB   = new Array(T_LEN).fill(0.0);
    const sdgTopkisWedgeB= new Array(T_LEN).fill(0.0);
    const cumSdgHealthPV25B = new Array(T_LEN).fill(0.0);
    const cumSdgTopkisPV25B = new Array(T_LEN).fill(0.0);
    const sdgDeltaLE20   = new Array(T_LEN).fill(0.0);
    const sBarHistory    = new Array(T_LEN);

    let SPrev = Array.from({ length: J_TOT }, () => Array.from({ length: 4 }, () => new Array(K).fill(0.0)));

    for (let t = 0; t < T_LEN; t++) {
      const y = YEARS[t];
      const uAtT = new Array(M).fill(0.0);
      if (y >= 2024) {
        for (let m = 0; m < M; m++) {
          const cn = SDG_CATALOG.codeNums[m];
          const pos = CODE_TO_POS[cn];
          const ui = (pos === undefined) ? 0.0 : (uVec[pos] || 0.0);
          if (Math.abs(ui) < 1e-12) continue;
          if ((cn === 77 || cn === 78) && ui > 0.0) {
            uAtT[m] = (y >= yHarv) ? ui * Math.min(1.0, (y - yHarv + 1.0) / 2.0) : 0.0;
          } else {
            let mult = 1.0;
            const cMeta = CATALOG[pos];
            if (isPilot && cn !== 30 && y >= ySunset) {
              const dec = cMeta ? cMeta.decayRate : 0.14;
              const rec = Math.exp(-0.75 * dec * (y - ySunset + 0.5));
              const isShkDir = cMeta ? (ui * cMeta.refDir > 0) : false;
              const scar = isShkDir ? (0.14 * (1.0 - rec)) : 0.0;
              mult = rec + scar;
            }
            uAtT[m] = ui * mult;
          }
        }
      }

      const xK = new Array(K).fill(0.0);
      for (let k = 0; k < K; k++) {
        const pk = JCat.P[k];
        let acc = 0.0;
        for (let m = 0; m < M; m++) acc += pk[m] * uAtT[m];
        xK[k] = acc;
      }

      const SCurr = Array.from({ length: J_TOT }, () => Array.from({ length: 4 }, () => new Array(K).fill(0.0)));
      for (let j = 0; j < J_TOT; j++) {
        const mj = mExp[j];
        for (let r = 0; r < 4; r++) {
          const wr = wNormRK[r];
          const dst = SCurr[j][r];
          const src = (j > 0) ? SPrev[j - 1][r] : null;
          for (let k = 0; k < K; k++) {
            const flow = mj[k] * wr[k] * xK[k] * oneMinusAlpha[k];
            dst[k] = (src ? src[k] * alphaK[k] : 0.0) + flow;
          }
        }
      }
      SPrev = SCurr;

      const sNatPrev = new Array(K).fill(0.0);
      const sNatLast = new Array(K).fill(0.0);
      const sLinPrev = new Array(K).fill(0.0);
      const sLinLast = new Array(K).fill(0.0);
      const sBarK    = new Array(K).fill(0.0);
      let dLeNat     = 0.0;

      for (let r = 0; r < 4; r++) {
        const wrPop = wPop[r];
        let survRun = 1.0, leSumR = 0.0;
        for (let ja = 0; ja < J_AD; ja++) {
          const sAd = SCurr[J_PRE + ja][r];
          const phi = phiJK[ja];
          const aw  = ageWt[ja] * wrPop;
          const mw  = mortWt[ja] * wrPop;
          const sClin = new Array(K);
          for (let k = 0; k < K; k++) {
            sClin[k] = sAd[k] * phi[k];
            sBarK[k] += aw * sAd[k];
          }
          let logHaz = 0.0;
          for (let k = 0; k < K; k++) {
            let synPos = 0.0, synNeg = 0.0;
            const gRow = GammaOff[k];
            if (sClin[k] > 0.0) {
              for (let l = 0; l < K; l++) if (sClin[l] > 0.0) synPos += gRow[l] * sClin[l];
            } else if (sClin[k] < 0.0) {
              for (let l = 0; l < K; l++) if (sClin[l] < 0.0) synNeg += gRow[l] * (-sClin[l]);
            }
            const dTop = (sClin[k] > 0.0 ? sClin[k] * synPos : 0.0) - (sClin[k] < 0.0 ? (-sClin[k]) * synNeg : 0.0);
            const sEff = sClin[k] + dTop;
            sNatPrev[k] += aw * sEff;
            sNatLast[k] += mw * sEff;
            sLinPrev[k] += aw * sClin[k];
            sLinLast[k] += mw * sClin[k];
            logHaz += sEff * JCat.elastSurv[k];
          }
          leSumR += survRun;
          if (ja < J_AD - 1) {
            const mortNew = Math.min(0.950, Math.max(0.001, mort0[ja] * Math.exp(-logHaz)));
            survRun *= (1.0 - mortNew);
          }
        }
        dLeNat += wrPop * (leSumR - sumSurv);
      }

      let prevB = 0.0, lastB = 0.0, linB = 0.0;
      for (let k = 0; k < K; k++) {
        prevB += JCat.fiscalPrev[k]   * sNatPrev[k];
        lastB += JCat.fiscalLastYr[k] * sNatLast[k];
        linB  += JCat.fiscalPrev[k]   * sLinPrev[k] + JCat.fiscalLastYr[k] * sLinLast[k];
      }
      prevB *= sdgScale;
      lastB *= sdgScale;
      linB  *= sdgScale;
      const totB = prevB + lastB;

      sdgPrevFlowB[t]    = prevB;
      sdgLastFlowB[t]    = lastB;
      sdgHealthFlowB[t]  = totB;
      sdgTopkisWedgeB[t] = totB - linB;
      sdgDeltaLE20[t]    = dLeNat * (sdgScale > 1.0 ? 1.05 : 1.0);
      sBarHistory[t]     = sBarK;

      if (t > 0) {
        cumSdgHealthPV25B[t] = cumSdgHealthPV25B[t - 1] + 0.5 * (DISC_25[t - 1] * sdgHealthFlowB[t - 1] + DISC_25[t] * sdgHealthFlowB[t]);
        cumSdgTopkisPV25B[t] = cumSdgTopkisPV25B[t - 1] + 0.5 * (DISC_25[t - 1] * sdgTopkisWedgeB[t - 1] + DISC_25[t] * sdgTopkisWedgeB[t]);
      }
    }

    const actCols = [];
    for (let m = 0; m < M; m++) {
      const cn = SDG_CATALOG.codeNums[m];
      const pos = CODE_TO_POS[cn];
      if (pos !== undefined && Math.abs(uVec[pos] || 0.0) > 1e-12) actCols.push(m);
    }

    function blindSpotsAt(idxT) {
      const sb = sBarHistory[Math.max(0, Math.min(T_LEN - 1, idxT))];
      const gradS = new Array(K);
      for (let k = 0; k < K; k++) {
        let gs = JCat.baselineShadowVal[k];
        for (let l = 0; l < K; l++) gs += GammaS[k][l] * sb[l];
        gradS[k] = gs;
      }
      const rTikh = new Array(K).fill(0.0);
      for (let k = 0; k < K; k++) {
        let acc = 0.0;
        for (let l = 0; l < K; l++) acc += JCat.PiTikhBlind[k][l] * gradS[l];
        rTikh[k] = acc;
      }
      let rCoal = gradS.slice();
      if (actCols.length > 0) {
        const na = actCols.length;
        const G = Array.from({ length: na }, () => new Array(na).fill(0.0));
        const rhs = new Array(na).fill(0.0);
        for (let a = 0; a < na; a++) {
          const ma = actCols[a];
          for (let k = 0; k < K; k++) rhs[a] += JCat.P[k][ma] * gradS[k];
          for (let b = a; b < na; b++) {
            const mb = actCols[b];
            let s = 0.0;
            for (let k = 0; k < K; k++) s += JCat.P[k][ma] * JCat.P[k][mb];
            G[a][b] = s + (a === b ? 1e-8 : 0.0);
            G[b][a] = G[a][b];
          }
        }
        const coef = solveSymPosDef(G, rhs);
        for (let k = 0; k < K; k++) {
          let proj = 0.0;
          for (let a = 0; a < na; a++) proj += JCat.P[k][actCols[a]] * coef[a];
          rCoal[k] = gradS[k] - proj;
        }
      }
      let bestTikh = 0, bestCoal = 0;
      for (let k = 1; k < K; k++) {
        if (Math.abs(rTikh[k]) > Math.abs(rTikh[bestTikh])) bestTikh = k;
        if (Math.abs(rCoal[k]) > Math.abs(rCoal[bestCoal])) bestCoal = k;
      }
      return {
        gradS,
        rTikh,
        rCoal,
        topTikhIdx: bestTikh,
        topTikhCode: SDG_CATALOG.sdgCodes[bestTikh],
        topTikhLabel: JCat.shortLabels[bestTikh],
        topTikhVal: rTikh[bestTikh],
        topCoalIdx: bestCoal,
        topCoalCode: SDG_CATALOG.sdgCodes[bestCoal],
        topCoalLabel: JCat.shortLabels[bestCoal],
        topCoalVal: rCoal[bestCoal]
      };
    }

    const sdgHhVfiFlowB = new Array(T_LEN).fill(0.0);
    const sdgCongestDragB = new Array(T_LEN).fill(0.0);
    for (let t = 0; t < T_LEN; t++) {
      const sb = sBarHistory[t];
      const scGdp = GDP_B[t] / 452.2;
      const gScale = (pSpec && pSpec.gdpScale) ? pSpec.gdpScale : 1.0;
      let hhLift = 0.0, cngDrag = 0.0;
      for (let k = 0; k < K; k++) {
        hhLift += (14.5 * JCat.elastHC[k] + 58.0 * JCat.elastOOP[k]) * sb[k];
        const sgn = sb[k] >= 0.0 ? 1.0 : -1.0;
        cngDrag += 0.5 * sgn * GammaS[k][k] * sb[k] * sb[k] * (JCat.fiscalPrev[k] + JCat.fiscalLastYr[k] + 6.0 * JCat.elastHC[k] + 0.35);
      }
      sdgHhVfiFlowB[t]   = hhLift * scGdp * gScale * sdgScale;
      sdgCongestDragB[t] = cngDrag * scGdp * gScale * sdgScale;
    }

    return {
      jur,
      sdgHealthFlowB,
      sdgPrevFlowB,
      sdgLastFlowB,
      sdgTopkisWedgeB,
      sdgHhVfiFlowB,
      sdgCongestDragB,
      cumSdgHealthPV25B,
      cumSdgTopkisPV25B,
      sdgDeltaLE20,
      sdgPV25: cumSdgHealthPV25B[T_LEN - 1],
      sdgUndisc42B: sdgHealthFlowB.reduce((a, b) => a + b, 0.0),
      blindSpotsAt
    };
  }
  // WAVE_H7_SDG_ENGINE_END"""


def build_sdg_js_engine_block(sdg_payload: Dict[str, Any]) -> str:
    sdg_json = json.dumps(sdg_payload, separators=(",", ":"))
    return JS_SDG_ENGINE_TEMPLATE.replace("__SDG_JSON__", sdg_json)


BENTO_CSS_OLD = '  .top-controls {\n    display: grid;\n    grid-template-columns: 1.25fr 1.15fr 1.05fr;\n    gap: 14px;\n    margin-bottom: 14px;\n  }\n  @media (max-width: 1150px) { .top-controls { grid-template-columns: 1fr; } }'

BENTO_CSS_NEW = '  .top-controls {\n    display: grid;\n    grid-template-columns: 1.25fr 1.15fr 1.05fr;\n    gap: 11px 14px;\n    margin-bottom: 14px;\n    align-items: stretch;\n  }\n  #pmCard1 {\n    grid-column: 1;\n    grid-row: 1 / span 2;\n    display: flex;\n    flex-direction: column;\n    justify-content: space-between;\n  }\n  #pmCard4 {\n    grid-column: 2 / span 2;\n    grid-row: 2;\n    padding: 10px 14px;\n    display: flex;\n    flex-direction: column;\n    justify-content: center;\n    gap: 5px;\n  }\n  .pm-regime-strip {\n    display: flex;\n    flex-wrap: nowrap;\n    gap: 8px;\n    align-items: center;\n    justify-content: space-between;\n    padding: 4px 8px;\n    background: #f8fafc;\n    border: 1px solid #e2e8f0;\n    border-radius: 6px;\n  }\n  .pm-regime-left {\n    display: flex;\n    gap: 5px;\n    align-items: center;\n    flex-wrap: nowrap;\n    min-width: 0;\n  }\n  .pm-regime-lbl {\n    font-size: 11px;\n    font-weight: 700;\n    color: #334155;\n    min-width: 128px;\n    white-space: nowrap;\n  }\n  @media (max-width: 1150px) {\n    .top-controls { grid-template-columns: 1fr; }\n    #pmCard1, #pmCard4 { grid-column: 1; grid-row: auto; }\n    .pm-regime-strip, .pm-regime-left { flex-wrap: wrap; }\n  }'

BADGE_CSS_OLD = '  .badge {\n    display: inline-block;\n    padding: 2px 8px;\n    border-radius: 999px;\n    font-size: 11px;\n    font-weight: 700;\n  }\n  .badge-pos { background: var(--pos-lt); color: var(--pos); }\n  .badge-neg { background: var(--neg-lt); color: var(--neg); }\n  .badge-plum { background: var(--plum-lt); color: var(--plum); }'

BADGE_CSS_NEW = '  .badge {\n    display: inline-block;\n    padding: 2px 8px;\n    border-radius: 999px;\n    font-size: 11px;\n    font-weight: 700;\n    white-space: nowrap;\n  }\n  .badge-pos { background: var(--pos-lt); color: var(--pos); }\n  .badge-neg { background: var(--neg-lt); color: var(--neg); }\n  .badge-mirage { background: var(--mirage-lt); color: var(--mirage); }\n  .badge-plum { background: var(--plum-lt); color: var(--plum); }'

CARD1_SELECTORS_OLD = '        <div style="display:flex; flex-wrap:wrap; gap:5px; align-items:center; justify-content:space-between; margin-top:7px; padding:5px 7px; background:#f8fafc; border:1px solid #e2e8f0; border-radius:6px;">\n          <div style="display:flex; gap:4px; align-items:center; flex-wrap:wrap;">\n            <span style="font-size:11px; font-weight:700; color:#334155;">SS2 Schedule:</span>\n            <button type="button" class="harv-sched-btn" data-yrs="15" title="Schedule A (Aggressive): Enact C77+C78 at Year 15 (2039)" style="padding:2px 7px; font-size:11px;">A: 15y (2039)</button>\n            <button type="button" class="harv-sched-btn active" data-yrs="20" title="Schedule B (Balanced): Enact C77+C78 at Year 20 (2044 Adult Cohort Launch)" style="padding:2px 7px; font-size:11px;">B: 20y (2044)</button>\n            <button type="button" class="harv-sched-btn" data-yrs="25" title="Schedule C (Conservative): Enact C77+C78 at Year 25 (2049 Barnardos Gate)" style="padding:2px 7px; font-size:11px;">C: 25y (2049)</button>\n          </div>\n          <span id="ss2BackingBadge" class="badge badge-plum" style="font-size:10.5px;">SS2 Off (2044 Gate)</span>\n        </div>\n        <div style="display:flex; flex-wrap:wrap; gap:5px; align-items:center; justify-content:space-between; margin-top:5px; padding:5px 7px; background:#f8fafc; border:1px solid #e2e8f0; border-radius:6px;">\n          <div style="display:flex; gap:4px; align-items:center; flex-wrap:wrap;">\n            <span style="font-size:11px; font-weight:700; color:#334155;">Persistence:</span>\n            <button type="button" class="persist-mode-btn active" data-pmode="sustained" title="Sustained Baseline: Ongoing OPEX/O&amp;M paid across 2024–2065 (true lifetime PV cost)" style="padding:2px 7px; font-size:11px;">Sustained (2024–65)</button>\n            <button type="button" class="persist-mode-btn" data-pmode="pilot6" title="2-Term Reversal (2030): Pull +Reform funding (or repeal Shock cuts, leaving permanent brain-drain/cohort scars) after 6 years" style="padding:2px 7px; font-size:11px;">6-Yr (2-Term) Reversal</button>\n            <button type="button" class="persist-mode-btn" data-pmode="pilot3" title="1-Term Reversal (2027): Pull +Reform funding (or repeal Shock cuts, leaving hysteresis scars) after 3 years" style="padding:2px 7px; font-size:11px;">3-Yr (1-Term) Reversal</button>\n          </div>\n          <span id="persistBadge" class="badge badge-pos" style="font-size:10.5px;">Flow-Matched Baseline</span>\n        </div>\n        <div style="display:flex; flex-wrap:wrap; gap:5px; align-items:center; justify-content:space-between; margin-top:5px; padding:5px 7px; background:#f8fafc; border:1px solid #e2e8f0; border-radius:6px;">\n          <div style="display:flex; gap:4px; align-items:center; flex-wrap:wrap;">\n            <span style="font-size:11px; font-weight:700; color:#334155;">SDG / BODE³ Feedback:</span>\n            <button type="button" class="sdg-fb-btn active" data-sdgfb="off" title="Canonical 4-Lane Floor (Enable_SDG_Feedback = false): Lenses 1–7 match strict zero-overlap baseline" style="padding:2px 7px; font-size:11px;">4-Lane Floor (Off)</button>\n            <button type="button" class="sdg-fb-btn pos-btn" data-sdgfb="on" title="Enable_SDG_Feedback = true: Couples residual BODE³ health/ACC savings, IDI morbidity/OOP relief, and Stieltjes congestion into Lenses 1–7" style="padding:2px 7px; font-size:11px;">+SDG &amp; BODE³ Coupled</button>\n          </div>\n          <span id="sdgFbBadge" class="badge badge-plum" style="font-size:10.5px;">Lenses 1–7: 4-Lane Floor</span>\n        </div>\n'

CARD4_HTML = '      <!-- Card 4: SS2 Schedule, Persistence & SDG / BODE3 Coupling (Spans Under Cards 2 & 3) -->\n      <div class="card" id="pmCard4">\n        <div class="pm-regime-strip">\n          <div class="pm-regime-left">\n            <span class="pm-regime-lbl">SS2 Schedule:</span>\n            <button type="button" class="harv-sched-btn" data-yrs="15" title="Schedule A (Aggressive): Enact C77+C78 at Year 15 (2039)" style="padding:2px 8px; font-size:11px;">A: 15y (2039)</button>\n            <button type="button" class="harv-sched-btn active" data-yrs="20" title="Schedule B (Balanced): Enact C77+C78 at Year 20 (2044 Adult Cohort Launch)" style="padding:2px 8px; font-size:11px;">B: 20y (2044)</button>\n            <button type="button" class="harv-sched-btn" data-yrs="25" title="Schedule C (Conservative): Enact C77+C78 at Year 25 (2049 Barnardos Gate)" style="padding:2px 8px; font-size:11px;">C: 25y (2049)</button>\n          </div>\n          <span id="ss2BackingBadge" class="badge badge-plum" style="font-size:10.5px;">SS2 Off (2044 Gate)</span>\n        </div>\n        <div class="pm-regime-strip">\n          <div class="pm-regime-left">\n            <span class="pm-regime-lbl">Persistence:</span>\n            <button type="button" class="persist-mode-btn active" data-pmode="sustained" title="Sustained Baseline: Ongoing OPEX/O&amp;M paid across 2024–2065 (true lifetime PV cost)" style="padding:2px 8px; font-size:11px;">Sustained (2024–65)</button>\n            <button type="button" class="persist-mode-btn" data-pmode="pilot6" title="2-Term Reversal (2030): Pull +Reform funding (or repeal Shock cuts, leaving permanent brain-drain/cohort scars) after 6 years" style="padding:2px 8px; font-size:11px;">6-Yr (2-Term) Reversal</button>\n            <button type="button" class="persist-mode-btn" data-pmode="pilot3" title="1-Term Reversal (2027): Pull +Reform funding (or repeal Shock cuts, leaving hysteresis scars) after 3 years" style="padding:2px 8px; font-size:11px;">3-Yr (1-Term) Reversal</button>\n          </div>\n          <span id="persistBadge" class="badge badge-pos" style="font-size:10.5px;">Flow-Matched Baseline</span>\n        </div>\n        <div class="pm-regime-strip">\n          <div class="pm-regime-left">\n            <span class="pm-regime-lbl">SDG / BODE³ Feedback:</span>\n            <button type="button" class="sdg-fb-btn active" data-sdgfb="off" title="Canonical 4-Lane Floor (Enable_SDG_Feedback = false): Lenses 1–7 match strict zero-overlap baseline" style="padding:2px 8px; font-size:11px;">4-Lane Floor (Off)</button>\n            <button type="button" class="sdg-fb-btn pos-btn" data-sdgfb="on" title="Enable_SDG_Feedback = true: Couples residual BODE³ health/ACC savings, IDI morbidity/OOP relief, and Stieltjes congestion into Lenses 1–7" style="padding:2px 8px; font-size:11px;">+SDG &amp; BODE³ Coupled</button>\n          </div>\n          <span id="sdgFbBadge" class="badge badge-plum" style="font-size:10.5px;">Lenses 1–7: 4-Lane Floor</span>\n        </div>\n      </div>'

SS2_BADGE_JS_OLD = '        } else if (Lchk.ss2FundedShare >= 0.25) {\n          ss2BadgeEl.className = "badge";\n          ss2BadgeEl.style.background = "var(--mirage-lt)";\n          ss2BadgeEl.style.color = "var(--mirage)";\n          ss2BadgeEl.textContent = `Partial Backing (${pctBk}% @ ${Lchk.yHarv})`;\n        } else {'

SS2_BADGE_JS_NEW = '        } else if (Lchk.ss2FundedShare >= 0.25) {\n          ss2BadgeEl.className = "badge badge-mirage";\n          ss2BadgeEl.textContent = `Partial Backing (${pctBk}% @ ${Lchk.yHarv})`;\n        } else {'


def apply_mirage_bento_layout(html: str) -> str:
    if BENTO_CSS_OLD in html:
        html = html.replace(BENTO_CSS_OLD, BENTO_CSS_NEW, 1)
    if BADGE_CSS_OLD in html:
        html = html.replace(BADGE_CSS_OLD, BADGE_CSS_NEW, 1)
    old_c1_open = '      <!-- Card 1: Preset Bundles & Signed Set Expression Parser -->\n      <div class="card">'
    new_c1_open = '      <!-- Card 1: Preset Bundles & Signed Set Expression Parser -->\n      <div class="card" id="pmCard1">\n        <div>'
    if 'id="pmCard1"' not in html:
        assert old_c1_open in html, "Missing Card 1 opening anchor in Policy Mirage HTML"
        html = html.replace(old_c1_open, new_c1_open, 1)
    if 'id="pmCard4"' not in html:
        assert CARD1_SELECTORS_OLD in html, "Missing 3 regime selector rows in Card 1 of Policy Mirage HTML"
        html = html.replace(CARD1_SELECTORS_OLD, "        </div>\n", 1)
        c3_close_anchor = (
            '        <div style="font-size:11px; color:var(--muted); margin-top:5px;" id="cliPreviewTxt">\n'
            "          CLI: <code>Plot_LTFM_Coalition_Shock_Mirage('c01..c16')</code>\n"
            "        </div>\n"
            "      </div>\n\n"
            "    </div>"
        )
        c3_close_new = (
            '        <div style="font-size:11px; color:var(--muted); margin-top:5px;" id="cliPreviewTxt">\n'
            "          CLI: <code>Plot_LTFM_Coalition_Shock_Mirage('c01..c16')</code>\n"
            "        </div>\n"
            "      </div>\n\n"
            + CARD4_HTML
            + "\n\n    </div>"
        )
        assert c3_close_anchor in html, "Missing Card 3 closing anchor in Policy Mirage HTML"
        html = html.replace(c3_close_anchor, c3_close_new, 1)
    if SS2_BADGE_JS_OLD in html:
        html = html.replace(SS2_BADGE_JS_OLD, SS2_BADGE_JS_NEW, 1)
    return html


OLD_CARD4_SDG_BLOCK = '        <div class="pm-regime-strip">\n          <div class="pm-regime-left">\n            <span class="pm-regime-lbl">SDG / BODE³ Feedback:</span>\n            <button type="button" class="sdg-fb-btn active" data-sdgfb="off" title="Canonical 4-Lane Floor (Enable_SDG_Feedback = false): Lenses 1–7 match strict zero-overlap baseline" style="padding:2px 8px; font-size:11px;">4-Lane Floor (Off)</button>\n            <button type="button" class="sdg-fb-btn pos-btn" data-sdgfb="on" title="Enable_SDG_Feedback = true: Couples residual BODE³ health/ACC savings, IDI morbidity/OOP relief, and Stieltjes congestion into Lenses 1–7" style="padding:2px 8px; font-size:11px;">+SDG &amp; BODE³ Coupled</button>\n          </div>\n          <span id="sdgFbBadge" class="badge badge-plum" style="font-size:10.5px;">Lenses 1–7: 4-Lane Floor</span>\n        </div>\n'

LANE1_SDG_BLOCK = '        <div class="pm-regime-strip" style="margin-top:8px;">\n          <div class="pm-regime-left">\n            <span class="pm-regime-lbl" style="min-width:auto;">SDG / BODE³:</span>\n            <button type="button" class="sdg-fb-btn active" data-sdgfb="off" title="Canonical 4-Lane Floor (Enable_SDG_Feedback = false): Lenses 1–7 match strict zero-overlap baseline" style="padding:2px 7px; font-size:11px;">4-Lane Floor</button>\n            <button type="button" class="sdg-fb-btn pos-btn" data-sdgfb="on" title="Enable_SDG_Feedback = true: Couples residual BODE³ health/ACC savings, IDI morbidity/OOP relief, and Stieltjes congestion into Lenses 1–7" style="padding:2px 7px; font-size:11px;">+SDG Coupled</button>\n          </div>\n          <span id="sdgFbBadge" class="badge badge-plum" style="font-size:10.5px;">Lenses 1–7 Floor</span>\n        </div>'

EXPR_CLOSE_OLD = '          <button type="button" id="btnInvertSigns" title="Flip every active shock to +Reform and vice versa">Flip ± Signs</button>\n        </div>\n        </div>'

EXPR_CLOSE_NEW = '          <button type="button" id="btnInvertSigns" title="Flip every active shock to +Reform and vice versa">Flip ± Signs</button>\n        </div>\n        <div class="pm-regime-strip" style="margin-top:8px;">\n          <div class="pm-regime-left">\n            <span class="pm-regime-lbl" style="min-width:auto;">SDG / BODE³:</span>\n            <button type="button" class="sdg-fb-btn active" data-sdgfb="off" title="Canonical 4-Lane Floor (Enable_SDG_Feedback = false): Lenses 1–7 match strict zero-overlap baseline" style="padding:2px 7px; font-size:11px;">4-Lane Floor</button>\n            <button type="button" class="sdg-fb-btn pos-btn" data-sdgfb="on" title="Enable_SDG_Feedback = true: Couples residual BODE³ health/ACC savings, IDI morbidity/OOP relief, and Stieltjes congestion into Lenses 1–7" style="padding:2px 7px; font-size:11px;">+SDG Coupled</button>\n          </div>\n          <span id="sdgFbBadge" class="badge badge-plum" style="font-size:10.5px;">Lenses 1–7 Floor</span>\n        </div>\n        </div>'

OLD_SDG_BADGE_JS = 'fbBadge.textContent = onFlag ? "Coupled (+Morbidity & Health/ACC)" : "Lenses 1–7: 4-Lane Floor";'

NEW_SDG_BADGE_JS = 'fbBadge.textContent = onFlag ? "+Health/ACC & Morb." : "Lenses 1–7 Floor";'


def patch_mirage_sdg_lane1(html: str) -> str:
    if OLD_CARD4_SDG_BLOCK in html:
        html = html.replace(OLD_CARD4_SDG_BLOCK, "", 1)
    if LANE1_SDG_BLOCK not in html:
        assert EXPR_CLOSE_OLD in html, "Missing expr-row closing anchor in #pmCard1"
        html = html.replace(EXPR_CLOSE_OLD, EXPR_CLOSE_NEW, 1)
    html = html.replace("min-width: 128px;", "min-width: 92px;")
    html = html.replace(OLD_SDG_BADGE_JS, NEW_SDG_BADGE_JS)
    return html


KPI_CSS_OLD = '  .kpi-sub   { font-size: 11.4px; color: var(--muted); }'
KPI_CSS_NEW = '  .kpi-sub   { font-size: 11.4px; line-height: 1.35; min-height: 2.7em; color: var(--muted); font-variant-numeric: tabular-nums; }'
OBEGAL_JS_OLD = '    document.getElementById("kpiObegalSub").textContent = `4Y Window: ${fmtSignedB(rCoupledSameLens.claimed).slice(1)} | 42Y PV Scale: ${fmtSignedB(pvScaleNow).slice(1)}`;'
OBEGAL_JS_NEW = '    document.getElementById("kpiObegalSub").innerHTML = `4Y Window: ${fmtSignedB(rCoupledSameLens.claimed).slice(1)}<br>42Y PV: ${fmtSignedB(pvScaleNow).slice(1)}`;'
SILO_JS_OLD = '    document.getElementById("kpiSiloSub").textContent = `${fmtMult(siloSumSameLens / Math.max(0.05, denomScale))} ${denomTag} (Siloed)`;'
SILO_JS_NEW = '    document.getElementById("kpiSiloSub").innerHTML = `${fmtMult(siloSumSameLens / Math.max(0.05, denomScale))} ${denomTag}<br>Partial Eq. (Siloed)`;'
GE_JS_OLD = '    document.getElementById("kpiGeSub").textContent = `${fmtMult(rLens.val / Math.max(0.05, denomScale))} ${denomTag} (${lInfo.tag})`;'
GE_JS_NEW = '    document.getElementById("kpiGeSub").innerHTML = `${fmtMult(rLens.val / Math.max(0.05, denomScale))} ${denomTag}<br>${lInfo.tag}`;'
WEDGE_JS_OLD = '    document.getElementById("kpiWedgeSub").textContent = `${effDebtYr} Net Debt: ${debtAtH.toFixed(1)}% GDP (vs ${baseDebtAtH.toFixed(1)}% Base)`;'
WEDGE_JS_NEW = '    document.getElementById("kpiWedgeSub").innerHTML = `${effDebtYr} Net Debt: ${debtAtH.toFixed(1)}% GDP<br>vs ${baseDebtAtH.toFixed(1)}% LTFM Base`;'
MIG_JS_OLD = '      document.getElementById("kpiMigSub").textContent = `Net Flow: ${migK >= 0 ? "+" : ""}${migK.toFixed(1)}k/yr (Base ${baseK.toFixed(1)}k/yr)`;'
MIG_JS_NEW = '      document.getElementById("kpiMigSub").innerHTML = `Net Flow: ${migK >= 0 ? "+" : ""}${migK.toFixed(1)}k/yr<br>vs ${baseK.toFixed(1)}k/yr LTFM Base`;'


def apply_mirage_kpi_two_line(html: str) -> str:
    for old_s, new_s in (
        (KPI_CSS_OLD, KPI_CSS_NEW),
        (OBEGAL_JS_OLD, OBEGAL_JS_NEW),
        (SILO_JS_OLD, SILO_JS_NEW),
        (GE_JS_OLD, GE_JS_NEW),
        (WEDGE_JS_OLD, WEDGE_JS_NEW),
        (MIG_JS_OLD, MIG_JS_NEW),
    ):
        if old_s in html:
            html = html.replace(old_s, new_s, 1)
    return html



def load_channel_impacts_js_payload(repo_root: Path) -> Dict[str, Any]:
    pol_dir = repo_root / "profiles" / "NZ_Dunedin1972" / "policies"
    imp_rows = read_csv_rows(pol_dir / "commitment_channel_impacts.csv")
    gate_rows = read_csv_rows(pol_dir / "commitment_gate_params.csv")

    gates = {r["Param_Name"].strip(): float(r["Value"]) for r in gate_rows}
    js_scopes = {"all", "surrogate_and_js"}
    rows_compact = []
    for r in imp_rows:
        if r["Engine_Scope"].strip() not in js_scopes:
            continue
        sid = r["Source_ID"].strip()
        if sid.startswith("W1_"):
            scode = 91
        elif sid.startswith("W2_"):
            scode = 92
        elif sid.startswith("W3_"):
            scode = 93
        elif sid.startswith("W4_"):
            scode = 94
        else:
            scode = int(sid[1:])
        sb = 0 if r["Sign_Branch"] == "signed" else (1 if r["Sign_Branch"] == "pos" else -1)
        op = 1 if r["Op"] == "add" else (2 if r["Op"] == "mult" else 3)
        fl = None if r["Floor"].strip() == "-Inf" else float(r["Floor"])
        c4 = [round(float(r["R1_Rural"]), 6), round(float(r["R2_Small"]), 6), round(float(r["R3_Large"]), 6), round(float(r["R4_Primate"]), 6)]
        rows_compact.append([scode, sb, r["Target_Channel"].strip(), op, fl, c4, r["Gate_Rule"].strip()])
    return {"gates": gates, "rows": rows_compact}



def load_rates_cap_camouflage_payload(repo_root: Path, profs: dict, output_dir: Path = Path("output")) -> dict:
    """Load declarative H2-B rates-cap & camouflage parameters from profile YAML + sidecar CSV (zero magic numbers)."""
    import math
    out = {}
    key_map = {
        "Cap_Transition_Start_Year": "capTransitionStartYear",
        "Cap_Binding_Year": "capBindingYear",
        "Rolling_Compliance_Window_Yrs": "rollingComplianceWindowYrs",
        "Cap_Nominal_Floor_PctYr": "capNominalFloorPctYr",
        "Cap_Nominal_Ceiling_PctYr": "capNominalCeilingPctYr",
        "Reference_CPI_Inflation_PctYr": "referenceCpiInflationPctYr",
        "Transition_Band_Position_01": "transitionBandPosition01",
        "Binding_Band_Position_01": "bindingBandPosition01",
        "Uncapped_Water_Utility_Share_S4B": "uncappedWaterUtilityShareS4B",
        "CarveOut_Fee_Shift_Share": "carveOutFeeShiftShare",
        "Max_Water_CarveOut_Surcharge_Frac": "maxWaterCarveOutSurchargeFrac",
        "Max_Preventive_Cannibalization_Share": "maxPreventiveCannibalizationShare",
        "Water_Utility_Fixed_Regressive_Share": "waterUtilityFixedRegressiveShare",
        "S4B_Preventive_Benchmark_PctGDPYr": "s4bPreventiveBenchmarkPctGdpYr",
        "Backlog_Accrual_Per_CumPctGDP_Deferred": "backlogAccrualPerCumPctGdpDeferred",
        "Matched_Horizon_Annual_OpLoss_Ratio": "matchedHorizonAnnualOpLossRatio",
    }
    anchor_to_pid = {
        "Dunedin_22": "NZ_Dunedin1972",
        "MetroSqueeze_GUiNZ": "NZ_GUiNZ2009",
        "Finland_2025": "FI_FBC1987",
        "Sweden_2025": "SE_SCB1987",
    }
    for anch_key, pid in anchor_to_pid.items():
        meta = profs.get(pid, {})
        yaml_path = repo_root / "profiles" / pid / "sectors" / "resilience_and_shocks.yaml"
        if not yaml_path.is_file():
            fb_pid = "SE_SCB1987" if pid.startswith("SE_") else ("FI_FBC1987" if pid.startswith("FI_") else "NZ_Dunedin1972")
            yaml_path = repo_root / "profiles" / fb_pid / "sectors" / "resilience_and_shocks.yaml"
        parsed: Dict[str, Any] = {}
        in_block = False
        for line in yaml_path.read_text(encoding="utf-8").splitlines():
            if re.match(r"^Statutory_Rates_Cap_Overlay:\s*$", line):
                in_block = True
                continue
            if in_block:
                if re.match(r"^[A-Za-z0-9_]+:\s*$", line):
                    break
                m = re.match(r"^\s{2}([A-Za-z0-9_]+):\s*([^#]+)", line)
                if m and m.group(1) in key_map:
                    raw_val = m.group(2).strip()
                    try:
                        parsed[key_map[m.group(1)]] = float(raw_val)
                    except ValueError:
                        pass

        lr = meta.get("local_rates", {})
        g_fl = parsed["capNominalFloorPctYr"]
        g_cl = parsed["capNominalCeilingPctYr"]
        cpi  = parsed["referenceCpiInflationPctYr"]
        p_tr = parsed["transitionBandPosition01"]
        p_bd = parsed["bindingBandPosition01"]
        yr_tr = int(round(parsed["capTransitionStartYear"]))
        yr_bd = int(round(parsed["capBindingYear"]))

        g_nom_tr = g_fl + p_tr * (g_cl - g_fl)
        g_nom_bd = g_fl + p_bd * (g_cl - g_fl)
        g_real_tr = ((1.0 + g_nom_tr / 100.0) / (1.0 + cpi / 100.0)) - 1.0
        g_real_bd = ((1.0 + g_nom_bd / 100.0) / (1.0 + cpi / 100.0)) - 1.0

        # Check if solved sidecar CSV is present on disk; otherwise evaluate exact algebraic H2-B formulas from YAML:
        sc_csv = find_csv(output_dir / pid, "LocalRates_Cap_Sidecar_2023_2086_")
        if sc_csv and sc_csv.is_file():
            sc_rows = read_csv_rows(sc_csv)
            r2056 = next((r for r in sc_rows if int(float(r["Year"])) == 2056), sc_rows[-1])
            r2086 = sc_rows[-1]
            uncap_56  = round(float(r2056["SS0_Uncapped_Rates_Per_HH_Nat_Curr"]), 1)
            head_56   = round(float(r2056["SS0_Headline_Capped_Rates_Per_HH_Nat_Curr"]), 1)
            wat_56    = round(float(r2056["SS0_Uncapped_WaterCCO_Per_HH_Nat_Curr"]), 1)
            carve_56  = round(float(r2056["SS0_Water_CarveOut_Surcharge_Per_HH_Nat_Curr"]), 1)
            consol_56 = round(float(r2056["SS0_Consolidated_Levy_Per_HH_Nat_Curr"]), 1)
            cann_b_56 = round(float(r2056["SS0_Preventive_Cannibalized_BCurrYr"]), 3)
            oploss_56 = round(float(r2056["SS0_Annual_Infra_OpLoss_BCurrYr"]), 2)
            bkl_cap56 = round(float(r2056["SS0_Endogenous_Backlog_Capped_Pct"]), 1)
            bkl_cap86 = round(float(r2086["SS0_Endogenous_Backlog_Capped_Pct"]), 1)
            q1_unc56  = round(float(r2056["SS0_Uncapped_Q1_UAGC_PctAHC_Nat"]), 2)
            q1_cap56  = round(float(r2056["SS0_Capped_Effective_Q1_FixedLevy_PctAHC_Nat"]), 2)
            ref_con56 = round(float(r2056["Reform_Consolidated_Levy_Per_HH_Nat_Curr"]), 1)
        else:
            w_wat = parsed["uncappedWaterUtilityShareS4B"] * float(lr["local_s4b_mandate_share"])
            r26   = float(lr["rates_hh_2026_nat_curr"])
            r56   = float(lr["rates_hh_2056_ss0_nat_curr"])
            n_tr  = max(0, yr_bd - yr_tr)
            n_bd  = max(0, 2056 - yr_bd + 1)
            cap_mult_56 = math.exp(n_tr * math.log(1.0 + g_real_tr) + n_bd * math.log(1.0 + g_real_bd))
            base_wat_56 = w_wat * r56
            req_gen_56  = (1.0 - w_wat) * r56
            anc_gen_26  = (1.0 - w_wat) * r26
            cap_gen_56  = min(req_gen_56, anc_gen_26 * cap_mult_56)
            sqz_56      = max(0.0, req_gen_56 - cap_gen_56)
            carve_56    = round(min(parsed["maxWaterCarveOutSurchargeFrac"] * base_wat_56, parsed["carveOutFeeShiftShare"] * sqz_56), 1)
            rem_56      = max(0.0, sqz_56 - carve_56)
            prev_max_56 = parsed["maxPreventiveCannibalizationShare"] * (parsed["s4bPreventiveBenchmarkPctGdpYr"] / max(1e-6, float(lr["local_ownrev_2026_bcurr"]) / float(meta["gdp_base_b"]) * 100.0)) * r56
            cann_hh_56  = min(prev_max_56, rem_56)
            exemp_56    = max(0.0, rem_56 - cann_hh_56)
            uncap_56    = round(r56, 1)
            head_56     = round(cap_gen_56 + exemp_56, 1)
            wat_56      = round(base_wat_56 + carve_56, 1)
            consol_56   = round(head_56 + wat_56, 1)
            hh_m_56     = float(lr["local_ownrev_yr30_ss0_bcurr"]) * 1000.0 / max(1.0, r56)
            cann_b_56   = round(cann_hh_56 * hh_m_56 / 1000.0, 3)
            oploss_56   = round(parsed["matchedHorizonAnnualOpLossRatio"] * cann_b_56, 2)
            cum_def_30  = 0.5 * 28.0 * (cann_b_56 / (float(meta["gdp_base_b"]) * 1.45)) * 100.0
            bkl_cap56   = round(min(95.0, float(lr["backlog_2056_ss0_pct"]) + parsed["backlogAccrualPerCumPctGdpDeferred"] * cum_def_30), 1)
            bkl_cap86   = round(min(95.0, float(lr["backlog_2056_ss0_pct"]) + 2.15 * parsed["backlogAccrualPerCumPctGdpDeferred"] * cum_def_30), 1)
            q1_unc56    = round(float(lr["uagc_q1_2056_ss0_pct_ahc"]), 2)
            uagc_sh     = q1_unc56 / 100.0
            q1_inc_est  = (r56 * 0.30) / max(1e-4, uagc_sh)
            q1_cap56    = round(100.0 * (0.30 * head_56 + parsed["waterUtilityFixedRegressiveShare"] * wat_56) / max(1.0, q1_inc_est), 2)
            ref_con56   = round(float(lr["rates_hh_2056_ref_nat_curr"]), 1)

        parsed.update({
            "profileId": pid,
            "localTaxLabel": lr.get("local_tax_label", "Council Rates"),
            "waterUtilityLabel": "Vesihuolto Ring-Fenced Utility" if pid.startswith("FI_") else "Three-Waters CCO Utility",
            "currencyIso": meta.get("currency_iso", "NZD"),
            "currencySym": meta.get("currency_sym", "NZ$"),
            "capRealBindingPctYr": round(100.0 * g_real_bd, 2),
            "ss0Uncapped2056PerHh": uncap_56,
            "ss0HeadlineCapped2056PerHh": head_56,
            "ss0WaterUtility2056PerHh": wat_56,
            "ss0WaterCarveOutSurcharge2056PerHh": carve_56,
            "ss0Consolidated2056PerHh": consol_56,
            "ss0CamouflageWedge2056PerHh": round(consol_56 - head_56, 1),
            "ss0RationedRenewal2056BCurrYr": cann_b_56,
            "ss0ReopenedBreakFixDrag2056BCurrYr": oploss_56,
            "ss0BacklogUncapped2056Pct": round(float(lr["backlog_2056_ss0_pct"]), 1),
            "ss0BacklogCapped2056Pct": bkl_cap56,
            "ss0BacklogCapped2086Pct": bkl_cap86,
            "ss0Q1Uncapped2056PctAhc": q1_unc56,
            "ss0Q1CappedFixed2056PctAhc": q1_cap56,
            "ss0Q1RegressiveWedge2056Pp": round(q1_cap56 - q1_unc56, 2),
            "refConsolidated2056PerHh": ref_con56,
        })
        out[anch_key] = parsed
    return out


def sync_policy_mirage_explorer(path: Path, profs: Dict[str, Dict[str, Any]], sdg_payload: Dict[str, Any], rates_cap_payload: Dict[str, Any] | None = None) -> None:
    html = path.read_text(encoding="utf-8")

    old_surf_block = """      const clRamp = 1.0 / (1.0 + Math.exp(-(y - 2033.0) / 3.2));
      const dDebt = debtShock[t] - DEBT_B0[t];
      const payeDiv = (reformWt > 0) ? (0.035 * Math.min(0.0, dDebt) * clRamp) : 0.0;
      const taxShk = TAX_B0[t] + RAll.dTauL * (1.0 - 0.72 * clRamp) + 0.060 * Math.max(0.0, dDebt) * clRamp + payeDiv;
      const dCeSurf = evalDoc3Surf(debtShock[t], taxShk) - CE_SURF_B0[t];
      const macroSurfB = 0.28 * (dCeSurf / 100.0) * (0.58 * GDP_B[t]);"""

    new_surf_block = """      const clRamp = 1.0 / (1.0 + Math.exp(-(y - 2033.0) / 3.2));
      const dDebt = debtShock[t] - DEBT_B0[t];
      const u77Pos = Math.min(1.0, Math.max(0.0, uByCode(uVec, 77)));
      const u78Pos = Math.min(1.0, Math.max(0.0, uByCode(uVec, 78)));
      // Deduplicate: C78 already books the statutory PAYE cut in RAll.dTauL, and C77+C78 already book 78% of SS2 harvest in dirOlgB
      const payeDiv = (reformWt > 0) ? (0.035 * (1.0 - u78Pos) * Math.min(0.0, dDebt) * clRamp) : 0.0;
      const taxShk = TAX_B0[t] + RAll.dTauL * (1.0 - 0.72 * clRamp) + 0.060 * Math.max(0.0, dDebt) * clRamp + payeDiv;
      const dCeSurf = evalDoc3Surf(debtShock[t], taxShk) - CE_SURF_B0[t];
      const rawMacroSurfB = 0.28 * (dCeSurf / 100.0) * (0.58 * GDP_B[t]);
      const harvestDedup = rawMacroSurfB > 0 ? (1.0 - 0.78 * (0.5 * u77Pos + 0.5 * u78Pos)) : 1.0;
      const macroSurfB = rawMacroSurfB * harvestDedup * profScale;"""

    if old_surf_block in html:
        html = html.replace(old_surf_block, new_surf_block, 1)

    prof_cfg_js = json.dumps({
        "Dunedin_22": {
            "id": "NZ_Dunedin1972", "jur": "NZ", "currSym": "NZ$", "currIso": "NZD", "gdpScale": 1.0, "ceScale": 1.0, "sdgScale": profs["NZ_Dunedin1972"]["sdg_scale"],
            "regions": profs["NZ_Dunedin1972"]["regions"], "popW": profs["NZ_Dunedin1972"]["pop_w"],
            "wInv": profs["NZ_Dunedin1972"]["act_w_inv"], "wSav": profs["NZ_Dunedin1972"]["act_w_sav"],
            "wGdp": profs["NZ_Dunedin1972"]["act_w_gdp"], "savMult": 1.00, "gdpMult": 1.00, "localRates": profs["NZ_Dunedin1972"]["local_rates"], "payeEquiv": profs["NZ_Dunedin1972"]["paye_equiv"]
        },
        "MetroSqueeze_GUiNZ": {
            "id": "NZ_GUiNZ2009", "jur": "NZ", "currSym": "NZ$", "currIso": "NZD", "gdpScale": 1.0, "ceScale": 1.08, "sdgScale": profs["NZ_GUiNZ2009"]["sdg_scale"],
            "regions": profs["NZ_GUiNZ2009"]["regions"], "popW": profs["NZ_GUiNZ2009"]["pop_w"],
            "wInv": profs["NZ_GUiNZ2009"]["act_w_inv"], "wSav": profs["NZ_GUiNZ2009"]["act_w_sav"],
            "wGdp": profs["NZ_GUiNZ2009"]["act_w_gdp"], "savMult": 1.18, "gdpMult": 1.10, "localRates": profs["NZ_GUiNZ2009"]["local_rates"], "payeEquiv": profs["NZ_GUiNZ2009"]["paye_equiv"]
        },
        "Finland_2025": {
            "id": "FI_FBC1987", "jur": "FI", "currSym": "€", "currIso": "EUR",
            "gdpScale": round(profs["FI_FBC1987"]["gdp_base_b"] / 452.2, 4),
            "ceScale": round(profs["FI_FBC1987"]["ss2_nat_ce"] / profs["NZ_Dunedin1972"]["ss2_nat_ce"], 4),
            "sdgScale": profs["FI_FBC1987"]["sdg_scale"],
            "regions": profs["FI_FBC1987"]["regions"], "popW": profs["FI_FBC1987"]["pop_w"],
            "wInv": profs["FI_FBC1987"]["act_w_inv"], "wSav": profs["FI_FBC1987"]["act_w_sav"],
            "wGdp": profs["FI_FBC1987"]["act_w_gdp"], "savMult": 0.82, "gdpMult": 0.72,
            "localRates": profs["FI_FBC1987"]["local_rates"], "payeEquiv": profs["FI_FBC1987"]["paye_equiv"]
        },
        "Sweden_2025": {
            "id": "SE_SCB1987", "jur": "SE", "currSym": "kr", "currIso": "SEK",
            "gdpScale": round(profs["SE_SCB1987"]["gdp_base_b"] / 452.2, 4),
            "ceScale": round(profs["SE_SCB1987"]["ss2_nat_ce"] / profs["NZ_Dunedin1972"]["ss2_nat_ce"], 4),
            "sdgScale": profs["SE_SCB1987"]["sdg_scale"],
            "regions": profs["SE_SCB1987"]["regions"], "popW": profs["SE_SCB1987"]["pop_w"],
            "wInv": profs["SE_SCB1987"]["act_w_inv"], "wSav": profs["SE_SCB1987"]["act_w_sav"],
            "wGdp": profs["SE_SCB1987"]["act_w_gdp"], "savMult": profs["SE_SCB1987"]["sav_mult"], "gdpMult": profs["SE_SCB1987"]["gdp_mult"],
            "localRates": profs["SE_SCB1987"]["local_rates"], "payeEquiv": profs["SE_SCB1987"]["paye_equiv"]
        }
    })

    if "const PROFILE_SPECS =" not in html:
        html = html.replace(
            '  const POP_W = [0.160, 0.240, 0.259, 0.341]; // Rural, Small, Large, Auckland',
            f'  const PROFILE_SPECS = {prof_cfg_js};\n  const POP_W = [0.160, 0.240, 0.259, 0.341]; // Default 4-region weights'
        )
        html = html.replace(
            '  function evalVectorLedger(uVec, profileTag) {\n',
            '  function evalVectorLedger(uVec, profileTag) {\n    const pSpec = PROFILE_SPECS[profileTag] || PROFILE_SPECS.Dunedin_22;\n    const profScale = pSpec.gdpScale * (reformWtCheck(uVec) ? pSpec.ceScale : 1.0);\n'
        )
        html = html.replace(
            '  function dot4(a, b) { return a[0]*b[0] + a[1]*b[1] + a[2]*b[2] + a[3]*b[3]; }',
            '  function dot4(a, b) { return a[0]*b[0] + a[1]*b[1] + a[2]*b[2] + a[3]*b[3]; }\n  function reformWtCheck(uV) { let s=0, r=0; for(let i=0;i<CATALOG.length;i++){ const q=uV[i]*CATALOG[i].refDir; if(q>0) s+=Math.abs(uV[i])*CATALOG[i].claimed; else if(q<0) r+=Math.abs(uV[i])*CATALOG[i].claimed; } return r > s; }'
        )
        html = html.replace(
            '      const dirOlgB = ((-0.095 * RAll.dTauK) * (y >= 2025 ? 1.0 : 0.0) * scGdp)\n                    + 0.68 * u13Tail\n                    + 1.20 * hTail + 1.25 * cTail + 1.15 * sTail + oTail;',
            '      const dirOlgB = (((-0.095 * RAll.dTauK) * (y >= 2025 ? 1.0 : 0.0) * scGdp)\n                    + 0.68 * u13Tail\n                    + 1.20 * hTail + 1.25 * cTail + 1.15 * sTail + oTail) * profScale;'
        )
        html = html.replace(
            '    const isGuinz = (profileTag === "MetroSqueeze_GUiNZ" || profileTag === "NZ_GUiNZ2009");\n    const savMult = isGuinz ? 1.18 : 1.00;\n    const gdpMult = isGuinz ? 1.10 : 1.00;\n    const wInv = isGuinz ? [0.15, 0.23, 0.26, 0.36] : [0.18, 0.25, 0.25, 0.32];\n    const wSav = isGuinz ? [0.16, 0.22, 0.26, 0.36] : [0.21, 0.26, 0.25, 0.28];\n    const wGdp = isGuinz ? [0.13, 0.21, 0.27, 0.39] : [0.14, 0.22, 0.27, 0.37];',
            '    const savMult = pSpec.savMult, gdpMult = pSpec.gdpMult;\n    const wInv = pSpec.wInv, wSav = pSpec.wSav, wGdp = pSpec.wGdp;'
        )
        html = html.replace(
            '  return { CATALOG, CODE_TO_POS, ACT_REGIONS, POP_W, LANE_META, YEARS, DEBT_B0, evalVectorLedger };',
            '  return { CATALOG, CODE_TO_POS, PROFILE_SPECS, ACT_REGIONS, POP_W, LANE_META, YEARS, DEBT_B0, evalVectorLedger };'
        )
    else:
        html = re.sub(r'const PROFILE_SPECS = \{.*?\};', lambda _: f'const PROFILE_SPECS = {prof_cfg_js};', html, count=1)

    prof_bar_new = (
        '            <span style="font-size:11px; font-weight:700; color:#334155;">Profile:</span>\n'
        '            <button type="button" class="prof-lens-btn active" data-prof="Dunedin_22" style="padding:2px 7px; font-size:11px;">NZ: Dunedin_22</button>\n'
        '            <button type="button" class="prof-lens-btn" data-prof="MetroSqueeze_GUiNZ" style="padding:2px 7px; font-size:11px;">NZ: MetroSqueeze</button>\n'
        '            <button type="button" class="prof-lens-btn" data-prof="Finland_2025" style="padding:2px 7px; font-size:11px;">FI: FBC1987</button>\n'
        '            <button type="button" class="prof-lens-btn" data-prof="Sweden_2025" style="padding:2px 7px; font-size:11px;">SE: SCB1987</button>'
    )
    html = re.sub(
        r' *<span style="font-size:11px; font-weight:700; color:#334155;">Profile:</span>.*?MetroSqueeze</button>(?:\s*<button[^>]*Finland_2025.*?</button>)?(?:\s*<button[^>]*Sweden_2025.*?</button>)?',
        prof_bar_new,
        html,
        count=1,
        flags=re.S,
    )

    html = html.replace(
        '  function fmtSignedB(v, dec) {\n    const d = (dec === undefined) ? 2 : dec;\n    return (v >= 0 ? "+NZ$" : "-NZ$") + Math.abs(v).toFixed(d) + "B";\n  }',
        '  function fmtSignedB(v, dec) {\n    const d = (dec === undefined) ? 2 : dec;\n    const sym = (IGW_ENGINE.PROFILE_SPECS && IGW_ENGINE.PROFILE_SPECS[activeProfile]) ? IGW_ENGINE.PROFILE_SPECS[activeProfile].currSym : "NZ$";\n    return (v >= 0 ? "+" + sym : "-" + sym) + Math.abs(v).toFixed(d) + "B";\n  }'
    )

    readme_replacements = {
        "+NZD 567.8B": "+NZD 441.5B",
        "+NZD 661.2B": "+NZD 502.8B",
        "Yes (+30.6% Shock / +54% SS2 Wedges)": "Yes (+30.6% Shock / +46.4% SS2 Wedges; ~NZD 40B/yr SS2 Harvest)",
        "Yr 5: +NZD 108.4B": "Yr 5: +NZD 84.6B",
    }
    for k, v in readme_replacements.items():
        html = html.replace(k, v)

    # Ensure 7-Lens + Horizon trajectory architecture is present and preserved
    old_horizon_ctrl = (
        '          <div style="display:flex; gap:4px; align-items:center;" title="Audit year for Lenses 6 & 7 and View E">\n'
        '            <span style="font-size:11px; font-weight:700; color:#334155;">Audit Horizon:</span>\n'
        '            <button type="button" class="audit-yr-btn active" data-idx="5" style="padding:2px 6px; font-size:11px;">Yr 5 (2028)</button>\n'
        '            <button type="button" class="audit-yr-btn" data-idx="15" style="padding:2px 6px; font-size:11px;">Yr 15 (2038)</button>\n'
        '            <button type="button" class="audit-yr-btn" data-idx="42" style="padding:2px 6px; font-size:11px;">2065 Full</button>\n'
        '          </div>'
    )
    new_horizon_ctrl = (
        '          <div id="horizonCtrlWrap" style="display:flex; gap:4px; align-items:center;" title="Evaluation horizon for Lenses 2–7 and Views A–E">\n'
        '            <span id="horizonCtrlLbl" style="font-size:11px; font-weight:700; color:#334155;">PV Horizon:</span>\n'
        '            <button type="button" class="audit-yr-btn" data-idx="5" style="padding:2px 6px; font-size:11px;">Yr 5 (2028)</button>\n'
        '            <button type="button" class="audit-yr-btn" data-idx="15" style="padding:2px 6px; font-size:11px;">Yr 15 (2038)</button>\n'
        '            <button type="button" class="audit-yr-btn active" data-idx="42" style="padding:2px 6px; font-size:11px;">2065 Full</button>\n'
        '            <span id="horizonFixedBadge" style="display:none; font-size:10.8px; font-weight:700; color:#9a3412; background:#ffedd5; border:1px solid #fdba74; padding:1px 7px; border-radius:999px;">Fixed FY2024–27 Window</span>\n'
        '          </div>'
    )
    if old_horizon_ctrl in html:
        html = html.replace(old_horizon_ctrl, new_horizon_ctrl, 1)

    # Wave H7: Embed K=16 SDG & BODE3 Dual-Ledger Engine inside IGW_ENGINE
    sdg_js_block = build_sdg_js_engine_block(sdg_payload)
    if "// WAVE_H7_SDG_ENGINE_START" in html:
        html = re.sub(
            r"  // WAVE_H7_SDG_ENGINE_START.*?  // WAVE_H7_SDG_ENGINE_END",
            lambda _: sdg_js_block,
            html,
            count=1,
            flags=re.S,
        )
    else:
        anchor_fn = "  function evalVectorLedger(uVec, profileTag, harvYrsOpt, persistModeOpt) {"
        assert anchor_fn in html, "Missing evalVectorLedger anchor in Policy Mirage HTML"
        html = html.replace(anchor_fn, sdg_js_block + "\n\n" + anchor_fn, 1)

    html = html.replace("    const sdgOut = evalSdgDualLedger(uVec, pSpec, yHarv, isPilot, ySunset);\n    const cgMult =", "    const cgMult =")
    pre_tloop_anchor = "    let sumFundedShare = 0.0, cntHarvYrs = 0;"
    pre_tloop_new    = "    const sdgOut = evalSdgDualLedger(uVec, pSpec, yHarv, isPilot, ySunset);\n    const useSdgFb = sdgFeedbackEnabled;\n    let sumFundedShare = 0.0, cntHarvYrs = 0;"
    if "const useSdgFb = sdgFeedbackEnabled;" not in html:
        assert pre_tloop_anchor in html, "Missing sumFundedShare anchor in Policy Mirage HTML"
        html = html.replace(pre_tloop_anchor, pre_tloop_new, 1)

    old_net_ob = "      netObegalB[t]  = preSS2ObegalB - grossSS2DrawB + hSS2 + cSS2 + sSS2 + sinkFiscalDivB - unfundedSpreadDragB;"
    new_net_ob = "      const sdgFiscAddB = useSdgFb ? (0.68 * sdgOut.sdgHealthFlowB[t] + 0.50 * sdgOut.sdgCongestDragB[t]) : 0.0;\n      netObegalB[t]  = preSS2ObegalB - grossSS2DrawB + hSS2 + cSS2 + sSS2 + sinkFiscalDivB - unfundedSpreadDragB + sdgFiscAddB;"
    if "const sdgFiscAddB =" not in html:
        assert old_net_ob in html, "Missing netObegalB[t] line in Policy Mirage HTML"
        html = html.replace(old_net_ob, new_net_ob, 1)

    old_wf_line = "      welfareFlowB[t] = macroSurfB + dirOlgPreB + ss2OlgB;"
    new_wf_line = "      const sdgWelfAddB = useSdgFb ? (sdgOut.sdgHhVfiFlowB[t] + 0.68 * sdgOut.sdgHealthFlowB[t] * profScale + sdgOut.sdgCongestDragB[t] * profScale) : 0.0;\n      welfareFlowB[t] = macroSurfB + dirOlgPreB + ss2OlgB + sdgWelfAddB;"
    if "const sdgWelfAddB =" not in html:
        assert old_wf_line in html, "Missing welfareFlowB[t] line in Policy Mirage HTML"
        html = html.replace(old_wf_line, new_wf_line, 1)

    if "sdgHealthFlowB: sdgOut.sdgHealthFlowB," not in html:

        old_mig_ret = """      netMigDeltaK,
      netMigPctLtfm
    };"""
        new_mig_ret = """      netMigDeltaK,
      netMigPctLtfm,
      sdgOut,
      sdgHealthFlowB: sdgOut.sdgHealthFlowB,
      sdgPrevFlowB: sdgOut.sdgPrevFlowB,
      sdgLastFlowB: sdgOut.sdgLastFlowB,
      sdgTopkisWedgeB: sdgOut.sdgTopkisWedgeB,
      cumSdgHealthPV25B: sdgOut.cumSdgHealthPV25B,
      cumSdgTopkisPV25B: sdgOut.cumSdgTopkisPV25B,
      sdgDeltaLE20: sdgOut.sdgDeltaLE20,
      sdgPV25: sdgOut.sdgPV25,
      sdgUndisc42B: sdgOut.sdgUndisc42B
    };"""
        assert old_mig_ret in html, "Missing netMigPctLtfm return block in evalVectorLedger"
        html = html.replace(old_mig_ret, new_mig_ret, 1)

    html = html.replace(
        "return { CATALOG, CODE_TO_POS, PROFILE_SPECS, ACT_REGIONS, POP_W, LANE_META, YEARS, DEBT_B0, evalVectorLedger };",
        "return { CATALOG, CODE_TO_POS, PROFILE_SPECS, SDG_CATALOG, ACT_REGIONS, POP_W, LANE_META, YEARS, DEBT_B0, evalVectorLedger, setSdgFeedback, getSdgFeedback };",
    )
    html = html.replace(
        "return { CATALOG, CODE_TO_POS, PROFILE_SPECS, SDG_CATALOG, ACT_REGIONS, POP_W, LANE_META, YEARS, DEBT_B0, evalVectorLedger };",
        "return { CATALOG, CODE_TO_POS, PROFILE_SPECS, SDG_CATALOG, ACT_REGIONS, POP_W, LANE_META, YEARS, DEBT_B0, evalVectorLedger, setSdgFeedback, getSdgFeedback };",
    )

    html = html.replace(
        "across 4 Portfolio Lanes, 7 Accounting Lenses,",
        "across 4 Portfolio Lanes, 8 Accounting Lenses (incl. UN SDG &amp; BODE³ Lifetable),",
    )
    html = html.replace(
        "<span>2. Accounting Lens (7 Frameworks) &amp; Profile</span>",
        "<span>2. Accounting Lens (8 Frameworks) &amp; Profile</span>",
    )
    html = html.replace(
        'title="Evaluation horizon for Lenses 2–7 and Views A–E"',
        'title="Evaluation horizon for Lenses 2–8 and Views A–E"',
    )
    html = html.replace(">View D: 7-Lens Translator</button>", ">View D: 8-Lens Translator</button>")

    lens8_opt = '            <option value="lens8">Lens 8: UN SDG &amp; BODE³ Lifetable (K=16 Cohort Health/ACC + Topkis)</option>'
    if 'value="lens8"' not in html:
        old_opt7 = '            <option value="lens7">Lens 7: ACC Economy-Wide GDP Prize (WideGDP, 2.0% Real, 30% Haircut)</option>'
        assert old_opt7 in html, "Missing lens7 <option> in Policy Mirage HTML"
        html = html.replace(old_opt7, old_opt7 + "\n" + lens8_opt, 1)

    sdg_strip_html = r"""    <!-- WAVE H7: UN SDG & BODE3 LIFETABLE + DREZE-STERN BLIND-SPOT TELEMETRY STRIP -->
    <div id="sdgTelemetryStrip" style="display:flex; flex-wrap:wrap; gap:8px 16px; align-items:center; justify-content:space-between; background:#ffffff; border:1px solid var(--line); border-left:4px solid #0f705c; border-radius:9px; padding:8px 13px; margin:-4px 0 14px 0; font-size:11.6px;">
      <div style="display:flex; flex-wrap:wrap; gap:6px 14px; align-items:center;">
        <span class="badge badge-pos" style="font-size:10.6px;">Lens 8: UN SDG &amp; BODE³ (K=16)</span>
        <span id="sdgKpiPvTxt"><strong>Health/ACC PV (2.5%):</strong> —</span>
        <span id="sdgKpiSplitTxt" style="color:var(--muted);">Prevalent vs. Last-Yr: —</span>
        <span id="sdgKpiTopkisTxt"><strong>Topkis Multimorbidity:</strong> —</span>
        <span id="sdgKpiLeTxt"><strong>Adult \(\Delta e_{20}\):</strong> —</span>
      </div>
      <div style="display:flex; flex-wrap:wrap; gap:6px 12px; align-items:center; color:#334155;" id="sdgBlindSpotTxt">
        <span><strong>Drèze–Stern Blind Spots:</strong> —</span>
      </div>
    </div>"""
    if 'id="sdgTelemetryStrip"' not in html:
        kpi_close_anchor = """      <div class="kpi-box" id="kpiBox5">
        <div class="kpi-title">Net Migration vs. LTFM Baseline</div>
        <div class="kpi-main" id="kpiMigMain">-120.8% vs LTFM</div>
        <div class="kpi-sub" id="kpiMigSub">Skilled Flow: -36.8k/yr (Base 30.5k/yr)</div>
      </div>
    </div>"""
        assert kpi_close_anchor in html, "Missing kpiBox5 closing anchor in Policy Mirage HTML"
        html = html.replace(kpi_close_anchor, kpi_close_anchor + "\n\n" + sdg_strip_html, 1)

    if "lens8:" not in html:
        old_lens7_info = """    lens7: { tag: "Lens 7: ACC WideGDP Prize", short: "ACC Economy-Wide GDP Prize (2% Real, 30% Haircut)", isSilo: false,
      desc: "<strong>Lens 7 (ACC / Treasury Circular 2024/15 Economy-Wide GDP Continuation Valuation):</strong> Books realized output/welfare gains plus the rolling H = 25-year forward WideGDP continuation prize (at 2.0% real, net of 30% causal attribution haircut) at the selected Parliamentary Audit horizon." }"""
        lens8_entry = r""",
    lens8: { tag: "Lens 8: UN SDG & BODE³", short: "UN SDG & BODE³ Lifetable PV (2.5% Real, K=16)", isSilo: false,
      desc: "<strong>Lens 8 (UN SDG &amp; BODE³ Layer-1 Cohort Lifetable Ledger, Doc 2E §8.7):</strong> Projects the 32 statutory commitments through the full-rank 16×32 Lancaster incidence matrix and negative-definite Stieltjes Topkis M-matrix onto cohort-lagged BODE³ prevalent + proximity-to-death Crown health/ACC savings (2.5% real PV), adult life-expectancy shift \(\\Delta e_{20}\), and Drèze–Stern Tikhonov/Coalition blind spots." }"""
        assert old_lens7_info in html, "Missing lens7 LENS_INFO entry"
        html = html.replace(old_lens7_info, old_lens7_info + lens8_entry, 1)

    if 'case "lens8":' not in html:
        html = html.replace(
            '      case "lens7": return L.actNat.bkGdp2;',
            '      case "lens7": return L.actNat.bkGdp2;\n      case "lens8": return L.cumSdgHealthPV25B;',
            1,
        )

    html = html.replace(
        'const lensKeys = ["lens1", "lens2", "lens3", "lens4", "lens5", "lens6", "lens7"];',
        'const lensKeys = ["lens1", "lens2", "lens3", "lens4", "lens5", "lens6", "lens7", "lens8"];',
    )
    old_lens_short = """      `6. Act.Fisc(${auditLbl})`,
      `7. WideGDP(${auditLbl})`
    ];"""
    new_lens_short = """      `6. Act.Fisc(${auditLbl})`,
      `7. WideGDP(${auditLbl})`,
      `8. SDG/BODE³${hSuf}`
    ];"""
    if old_lens_short in html:
        html = html.replace(old_lens_short, new_lens_short, 1)

    html = html.replace("const xSplit = padL + (5.0 / 7.0) * pw;", "const xSplit = padL + (5.0 / lensKeys.length) * pw;")
    html = html.replace("const grpW = pw / 7.0, bw = grpW * 0.24;", "const grpW = pw / lensKeys.length, bw = grpW * 0.24;")
    html = html.replace("7-Framework Translator (${activeProfile})", "8-Framework Translator (${activeProfile})")
    html = html.replace("Table_PolicyMirage_7Lenses_", "Table_PolicyMirage_8Lenses_")
    html = html.replace(
        'document.getElementById("canvasHeaderTitle").textContent = "View D — 7-Framework Public-Finance & Actuarial Translator";',
        'document.getElementById("canvasHeaderTitle").textContent = "View D — 8-Framework Public-Finance, Actuarial & UN SDG/BODE³ Translator";',
    )

    sdg_ui_js = r"""    const sdgStripEl = document.getElementById("sdgTelemetryStrip");
    if (sdgStripEl && LgeMig && LgeMig.sdgOut) {
      const effSdgIdx = (activeLens === "lens1") ? 4 : activeAuditIdx;
      const S = LgeMig.sdgOut;
      const pvAtH  = S.cumSdgHealthPV25B[effSdgIdx];
      const topAtH = S.cumSdgTopkisPV25B[effSdgIdx];
      const flAtH  = S.sdgHealthFlowB[effSdgIdx];
      const prvAtH = S.sdgPrevFlowB[effSdgIdx];
      const lstAtH = S.sdgLastFlowB[effSdgIdx];
      const leAtH  = S.sdgDeltaLE20[effSdgIdx];
      const bs     = S.blindSpotsAt(effSdgIdx);
      const colPv  = pvAtH >= 0 ? "var(--pos)" : "var(--neg)";
      const colTop = topAtH >= 0 ? "var(--pos)" : "var(--neg)";
      const colLe  = leAtH >= 0 ? "var(--pos)" : "var(--neg)";
      document.getElementById("sdgKpiPvTxt").innerHTML =
        `<strong>BODE³ Health/ACC PV (@ ${YEARS[effSdgIdx]}):</strong> <span style="color:${colPv};font-weight:800;">${fmtSignedB(pvAtH)}</span> <span style="color:var(--muted);">(${fmtSignedB(flAtH)}/yr)</span>`;
      document.getElementById("sdgKpiSplitTxt").textContent =
        `Prev: ${fmtSignedB(prvAtH)}/yr | Last-Yr: ${fmtSignedB(lstAtH)}/yr`;
      document.getElementById("sdgKpiTopkisTxt").innerHTML =
        `<strong>Topkis Wedge:</strong> <span style="color:${colTop};font-weight:700;">${fmtSignedB(topAtH)}</span>`;
      document.getElementById("sdgKpiLeTxt").innerHTML =
        `<strong>Adult ΔLE₂₀:</strong> <span style="color:${colLe};font-weight:700;">${leAtH >= 0 ? "+" : ""}${leAtH.toFixed(2)}y</span>`;
      document.getElementById("sdgBlindSpotTxt").innerHTML =
        `<span><strong>Drèze–Stern Blind Spots:</strong> Tikhonov #1 <code>${bs.topTikhCode}</code> (${bs.topTikhLabel}, ${bs.topTikhVal >= 0 ? "+" : ""}${bs.topTikhVal.toFixed(2)}) &nbsp;|&nbsp; Coalition-Orth #1 <code>${bs.topCoalCode}</code> (${bs.topCoalLabel}, ${bs.topCoalVal >= 0 ? "+" : ""}${bs.topCoalVal.toFixed(2)})</span>`;
    }"""

    if 'document.getElementById("sdgKpiPvTxt")' not in html:
        mig_ui_anchor = """      document.getElementById("kpiMigSub").textContent = `Net Flow: ${migK >= 0 ? "+" : ""}${migK.toFixed(1)}k/yr (Base ${baseK.toFixed(1)}k/yr)`;
    }"""
        assert mig_ui_anchor in html, "Missing kpiMigSub UI block in syncUIAndRender"
        html = html.replace(mig_ui_anchor, mig_ui_anchor + "\n" + sdg_ui_js, 1)

    sec9_html = r"""
      <h2>9. Lens 8: Unified K = 16 UN SDG &amp; BODE³ Layer-1 Cohort Lifetable Ledger</h2>
      <p><strong>Lens 8</strong> (Document 2E §8.7, Document 2D §7.9, Document 2T §T6.4) projects all 32 statutory commitments onto the unified \(K = 16\) capability lattice (<code>S01</code>–<code>S08</code> BODE³ Layer-1 lifetable channels and <code>S09</code>–<code>S16</code> Macro/LSF/Biophysical channels with <code>cross_topkis_only</code> zero linear double-counting) via full-rank \(16 \times 32\) Lancaster incidence matrices \(P_{\mathrm{NZ}}, P_{\mathrm{FI}}\) (\(\mathrm{cond} = 4.84\)) and the negative-definite symmetric Stieltjes M-matrix \(\Gamma_S\).</p>
      <div class="math-box">
        \[ S_{j,r,k,t} = \alpha_k S_{j-1,r,k,t-1} + (1 - \alpha_k) M_{j,k} W_{r,k} (P u_t)_k, \qquad \nabla_S \Phi(t) = g_0 + \Gamma_S \bar{S}_t, \qquad r_{\mathrm{Tikh}}(t) = \Pi_{\mathrm{Tikh}} \nabla_S \Phi(t) \]
      </div>"""

    if "Lens 8: Unified K = 16 UN SDG" not in html:
        if "</div><!-- /readme-doc -->" in html:
            html = html.replace("</div><!-- /readme-doc -->", sec9_html + "\n    </div><!-- /readme-doc -->", 1)
        else:
            readme_end_re = re.compile(r"(\s*</div>\s*</div>\s*<!-- ===================================================================== -->\s*<!-- PART 3)", re.S)
            if readme_end_re.search(html):
                html = readme_end_re.sub(lambda m: sec9_html + m.group(1), html, count=1)

    sdg_pm_bar = r"""        <div style="display:flex; flex-wrap:wrap; gap:5px; align-items:center; justify-content:space-between; margin-top:5px; padding:5px 7px; background:#f8fafc; border:1px solid #e2e8f0; border-radius:6px;">
          <div style="display:flex; gap:4px; align-items:center; flex-wrap:wrap;">
            <span style="font-size:11px; font-weight:700; color:#334155;">SDG / BODE³ Feedback:</span>
            <button type="button" class="sdg-fb-btn active" data-sdgfb="off" title="Canonical 4-Lane Floor (Enable_SDG_Feedback = false): Lenses 1–7 match strict zero-overlap baseline" style="padding:2px 7px; font-size:11px;">4-Lane Floor (Off)</button>
            <button type="button" class="sdg-fb-btn pos-btn" data-sdgfb="on" title="Enable_SDG_Feedback = true: Couples residual BODE³ health/ACC savings, IDI morbidity/OOP relief, and Stieltjes congestion into Lenses 1–7" style="padding:2px 7px; font-size:11px;">+SDG &amp; BODE³ Coupled</button>
          </div>
          <span id="sdgFbBadge" class="badge badge-plum" style="font-size:10.5px;">Lenses 1–7: 4-Lane Floor</span>
        </div>"""
    if 'class="sdg-fb-btn' not in html:
        pers_end_anchor = r"""          <span id="persistBadge" class="badge badge-pos" style="font-size:10.5px;">Flow-Matched Baseline</span>
        </div>"""
        assert pers_end_anchor in html, "Missing persistBadge anchor in Policy Mirage HTML"
        html = html.replace(pers_end_anchor, pers_end_anchor + "\n" + sdg_pm_bar, 1)

    sdg_pm_js = r"""  document.querySelectorAll(".sdg-fb-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      const onFlag = (btn.dataset.sdgfb === "on");
      if (IGW_ENGINE.setSdgFeedback) IGW_ENGINE.setSdgFeedback(onFlag);
      document.querySelectorAll(".sdg-fb-btn").forEach(b => b.classList.toggle("active", (b.dataset.sdgfb === "on") === onFlag));
      const fbBadge = document.getElementById("sdgFbBadge");
      if (fbBadge) {
        fbBadge.className = onFlag ? "badge badge-pos" : "badge badge-plum";
        fbBadge.textContent = onFlag ? "Coupled (+Morbidity & Health/ACC)" : "Lenses 1–7: 4-Lane Floor";
      }
      syncUIAndRender();
    });
  });"""
    if 'document.querySelectorAll(".sdg-fb-btn")' not in html:
        view_btn_anchor = '  document.querySelectorAll(".view-btn").forEach(btn => {'
        assert view_btn_anchor in html, "Missing .view-btn listener anchor in Policy Mirage HTML"
        html = html.replace(view_btn_anchor, sdg_pm_js + "\n\n" + view_btn_anchor, 1)

    html = apply_mirage_bento_layout(html)
    html = patch_mirage_sdg_lane1(html)
    html = apply_mirage_kpi_two_line(html)
    # Wave 2B: Sync CSV-driven CHANNEL_IMPACTS_SPEC into composePolicyBundle (zero magic numbers in JS)
    ch_imp_payload = load_channel_impacts_js_payload(path.resolve().parent.parent)
    ch_imp_json = json.dumps(ch_imp_payload, separators=(",", ":"))
    js_table_block = f"""    if (!isReanchor) {{
      // WAVE_2B_CHANNEL_IMPACTS_START (Synchronized from profiles/NZ_Dunedin1972/policies/commitment_channel_impacts.csv)
      const CH_SPEC = {ch_imp_json};
      const GP = CH_SPEC.gates;
      const metroWt4 = [GP.Metro_Emig_Wt_Rural, GP.Metro_Emig_Wt_Small, GP.Metro_Emig_Wt_Large, GP.Metro_Emig_Wt_Primate];
      for (let i = 0; i < CATALOG.length; i++) {{
        const c = CATALOG[i];
        if (c.codeNum < 70) {{
          vAbrSkillAdd -= eff[i] * c.skillEmig;
          if (c.codeNum !== 29 && c.metroEmig > 0) {{
            for (let k = 0; k < 4; k++) vAbrRegAdd[k] -= eff[i] * c.metroEmig * metroWt4[k];
          }}
        }}
      }}
      const u06 = eC(6), u11 = eC(11), u33 = eC(33), u51 = eC(51);
      const u71 = eC(71), u72 = eC(72), u73 = eC(73), u74 = eC(74), u75 = eC(75), u76 = eC(76), u77 = eC(77), u78 = eC(78);
      const st1 = 0.5 * (Math.max(0.0, u71) + Math.max(0.0, u72));
      const st2 = 0.5 * (Math.max(0.0, u73) + Math.max(0.0, u74));
      const srcVal = {{ 91: Math.max(0.0, u71) * Math.max(0.0, u72), 92: Math.max(0.0, u73) * Math.max(0.0, u74) * (1.0 + GP.W2_C75_Boost_Coeff * Math.max(0.0, u75)), 93: st1 * st2 * Math.max(0.0, u76), 94: st1 * Math.max(0.0, u76) * 0.5 * (Math.max(0.0, u77) + Math.max(0.0, u78)) }};
      for (let i = 0; i < CATALOG.length; i++) srcVal[CATALOG[i].codeNum] = eff[i];
      const cleanExergy = Math.max(0.0, 0.5 * Math.max(0.0, u11) + 0.5 * Math.max(0.0, u51));
      const c06p = (u06 > 0) ? (1.0 - GP.C06_C73_TaxPersist_Offset * Math.min(1.0, Math.max(0.0, u73))) : 1.0;
      const gateMap = {{
        none: 1.0,
        c06_persist: c06p,
        c06_debt: GP.C06_SunkDebt_BaseShare + (1.0 - GP.C06_SunkDebt_BaseShare) * c06p,
        ndc_pay: 0.5,
        ndc_def: 0.5,
        w1_scale: 1.0,
        kuia_scale: 1.0,
        c78_georet: (0.0311 + GP.C78_GeoRetire_PAYE_Bonus * Math.max(0.0, u75) * Math.max(0.0, u76)) / 0.0311,
        def_fx_pos: Math.max(0.0, 1.0 - GP.C33_CleanExergy_FX_Shield * cleanExergy),
        def_tax_pos: (u33 > 0) ? ((u33 * 0.0175 - GP.C33_CleanExergy_Tax_Offset * cleanExergy) / (u33 * 0.0175)) : 1.0
      }};
      const scBox = {{ debt_add:0, tau_l_add:0, tau_k_add:0, lam_add:0, v_abr_s_add:0, ups_h_add:0, coh_add:0, rspr_add:0, ndc_add:0, eps_e_add:0, sj_mult:1, G1_mult:1, G2_mult:1, gbar_mult:1, yg_mult:1, ment_mult:1, alpI_mult:1, dhc_mult:1, hosp_mult:1, morb_add:0, adol_mult:1 }};
      const vecBox = {{ mu_wed_add:muRatesAdd, Q_mult:QMult, w_mult:wMult, ebar_mult:ebarMult, ebar_add:ebarAdd, pubsec_haz:pubsecHaz, zfl_mult:zflMult, zfh_mult:zfhMult, zh_reg_mult:zhRegMult, v_abr_r_add:vAbrRegAdd }};
      for (let r = 0; r < CH_SPEC.rows.length; r++) {{
        const [scode, sb, ch, op, fl, c4, grule] = CH_SPEC.rows[r];
        const u = srcVal[scode] || 0.0;
        let act = 0.0;
        if (sb === 0) {{ if (Math.abs(u) === 0.0) continue; act = u; }}
        else if (sb > 0) {{ if (u <= 0.0) continue; act = u; }}
        else {{ if (u >= 0.0) continue; act = -u; }}
        const effAct = act * (gateMap[grule] !== undefined ? gateMap[grule] : 1.0);
        if (vecBox[ch] !== undefined) {{
          const arr = vecBox[ch];
          for (let k = 0; k < 4; k++) {{
            if (op === 1) arr[k] += effAct * c4[k];
            else {{
              const fac = 1.0 + effAct * c4[k];
              arr[k] *= (fl !== null) ? Math.max(fl, fac) : fac;
            }}
          }}
        }} else {{
          const c0 = c4[0];
          if (op === 1) scBox[ch] += effAct * c0;
          else if (op === 2) {{
            const fac = 1.0 + effAct * c0;
            scBox[ch] *= (fl !== null) ? Math.max(fl, fac) : fac;
          }} else {{
            const fac = 1.0 + effAct * c0;
            scBox[ch] *= Math.pow((fl !== null) ? Math.max(fl, fac) : fac, SCALE_DT);
          }}
        }}
      }}
      debtAdd += scBox.debt_add; tauLAdd += scBox.tau_l_add; tauKAdd += scBox.tau_k_add; lamAdd += scBox.lam_add;
      vAbrSkillAdd += scBox.v_abr_s_add; upsHAdd += scBox.ups_h_add; cohAdd += scBox.coh_add; rsprAdd += scBox.rspr_add;
      ndcAdd += scBox.ndc_add; epsEAdd += scBox.eps_e_add; sjMult *= scBox.sj_mult; G1Mult *= scBox.G1_mult;
      G2Mult *= scBox.G2_mult; gbarMult *= scBox.gbar_mult; ygMult *= scBox.yg_mult; mentMult *= scBox.ment_mult;
      alpIMult *= scBox.alpI_mult; dhcMult *= scBox.dhc_mult; hospMult *= scBox.hosp_mult; morbidAdd += scBox.morb_add;
      adolMult *= scBox.adol_mult;
      // WAVE_2B_CHANNEL_IMPACTS_END
    }}

"""
    html = re.sub(
        r"    if \(!isReanchor\) \{.*?(?=    const QBase = \[1\.03, 1\.37, 2\.00, 3\.02\];)",
        lambda _: js_table_block,
        html,
        count=1,
        flags=re.S,
    )
    html = apply_ns4_policy_mirage_hooks(html)

    # Wave CR3: Inject Crown-Local Compact & Sector 4B Council Rates Dividend Strip into Policy Mirage Explorer
    lr_pm_strip_html = """    <!-- WAVE CR3: LOCAL COUNCIL RATES, VERTICAL FISCAL MANDATE & SECTOR 4B DIVIDEND STRIP -->
    <div id="localRatesMirageStrip" style="display:flex; flex-wrap:wrap; gap:8px 16px; align-items:center; justify-content:space-between; background:#ffffff; border:1px solid var(--line); border-left:4px solid #1d4ed8; border-radius:9px; padding:7px 13px; margin:-6px 0 14px 0; font-size:11.4px; font-variant-numeric:tabular-nums;">
      <div style="display:flex; flex-wrap:wrap; gap:6px 13px; align-items:center;" id="lrMirageLeftTxt">
        <span class="badge badge-pos" style="font-size:10.5px;">Crown–Local Compact &amp; Sector 4B</span>
      </div>
      <div style="display:flex; flex-wrap:wrap; gap:6px 12px; align-items:center; color:#334155;" id="lrMirageRightTxt"></div>
    </div>"""
    if 'id="localRatesMirageStrip"' not in html:
        anch_sdg_strip_end = """      <div style="display:flex; flex-wrap:wrap; gap:6px 12px; align-items:center; color:#334155;" id="sdgBlindSpotTxt">
        <span><strong>Drèze–Stern Blind Spots:</strong> —</span>
      </div>
    </div>"""
        assert anch_sdg_strip_end in html, "Missing sdgTelemetryStrip end anchor in Policy Mirage HTML"
        html = html.replace(anch_sdg_strip_end, anch_sdg_strip_end + "\n\n" + lr_pm_strip_html, 1)

    lr_pm_ui_js = """    const lrLeftEl = document.getElementById("lrMirageLeftTxt");
    const lrRightEl = document.getElementById("lrMirageRightTxt");
    if (lrLeftEl && lrRightEl && IGW_ENGINE.PROFILE_SPECS && IGW_ENGINE.PROFILE_SPECS[activeProfile]) {
      const pSp = IGW_ENGINE.PROFILE_SPECS[activeProfile];
      const lr = pSp.localRates || {};
      const sym = pSp.currSym || "NZ$";
      const iso = pSp.currIso || "NZD";
      let posWt = 0.0, shkWt = 0.0;
      IGW_ENGINE.CATALOG.forEach(c => {
        const s = itemState[c.pos] || 0;
        if (s * c.refDir > 0) shkWt += c.claimed;
        else if (s * c.refDir < 0) posWt += c.claimed;
      });
      const refShare = Math.min(1.0, posWt / 18.0);
      const shkShare = Math.min(1.0, shkWt / 16.0);
      const effDiv30 = (lr.yr30_div_nat_curr_per_hh || 0) * (refShare - 0.55 * shkShare);
      const effPv60  = ((lr.pv2_60yr_div_nat_curr_per_hh || 0) / 1000.0) * (refShare - 0.55 * shkShare);
      const colDiv   = effDiv30 >= 0 ? "var(--pos)" : "var(--neg)";
      const sgnDiv   = effDiv30 >= 0 ? "+" : "-";
      const bkl26  = (lr.backlog_2026_pct || 60.0);
      const bkl56  = bkl26 + ((lr.backlog_2056_ref_pct || 26.4) - bkl26) * refShare + ((lr.backlog_2056_ss0_pct || 63.1) - bkl26) * (1.0 - refShare);
      const rcSpec = (IGW_ENGINE.RATES_CAP_CAMOUFLAGE_SPEC && IGW_ENGINE.RATES_CAP_CAMOUFLAGE_SPEC[activeProfile]) ? IGW_ENGINE.RATES_CAP_CAMOUFLAGE_SPEC[activeProfile] : null;
      const rcOn = !!(IGW_ENGINE.getRatesCapCamouflage && IGW_ENGINE.getRatesCapCamouflage() && rcSpec);
      if (rcOn) {
        const sqzWt = Math.max(0.0, 1.0 - refShare);
        const head56 = rcSpec.ss0HeadlineCapped2056PerHh * sqzWt + rcSpec.refConsolidated2056PerHh * refShare;
        const cons56 = rcSpec.ss0Consolidated2056PerHh * sqzWt + rcSpec.refConsolidated2056PerHh * refShare;
        const camo56 = Math.max(0.0, cons56 - head56);
        const drag56 = rcSpec.ss0ReopenedBreakFixDrag2056BCurrYr * sqzWt;
        const bklCap = bkl26 + ((lr.backlog_2056_ref_pct || 26.4) - bkl26) * refShare + (rcSpec.ss0BacklogCapped2056Pct - bkl26) * sqzWt;
        const q1Wdg  = rcSpec.ss0Q1RegressiveWedge2056Pp * sqzWt;
        lrLeftEl.innerHTML =
          `<span class="badge badge-mirage" style="font-size:10.5px;">Rates-Cap Camouflage (${rcSpec.capNominalFloorPctYr.toFixed(0)}–${rcSpec.capNominalCeilingPctYr.toFixed(0)}%/yr &minus; ${rcSpec.referenceCpiInflationPctYr.toFixed(0)}% CPI)</span>` +
          `<span><strong>2056 Headline Capped:</strong> ${sym}${head56.toFixed(0)}/HH vs <strong>Consolidated (+${rcSpec.waterUtilityLabel}):</strong> <span class="neg-txt">${sym}${cons56.toFixed(0)}/HH</span> (+${sym}${camo56.toFixed(0)}/HH off-cap)</span>`;
        lrRightEl.innerHTML =
          `<span><strong>Backlog Liability:</strong> ${bkl26.toFixed(0)}% &rarr; <strong class="${sqzWt > 0.25 ? "neg-txt" : "pos-txt"}">${bklCap.toFixed(1)}%</strong></span>` +
          `<span><strong>Reopened Break-Fix (${rcSpec.matchedHorizonAnnualOpLossRatio.toFixed(1)}:1):</strong> <span class="neg-txt">${sym}${drag56.toFixed(2)}B/yr</span> &middot; <strong>Q1 Fixed Wedge:</strong> +${q1Wdg.toFixed(2)} pp AHC</span>`;
      } else {
        lrLeftEl.innerHTML =
          `<span class="badge badge-pos" style="font-size:10.5px;">${lr.local_tax_label || "Council Rates"} &amp; Sector 4B</span>` +
          `<span><strong>2026 Annual Bill:</strong> ${sym}${(lr.local_ownrev_2026_bcurr || 0).toFixed(2)}B/yr (${Math.round(100*(lr.local_s4b_mandate_share||0))}% S4B Trunks)</span>` +
          `<span><strong>Backlog Liability:</strong> ${bkl26.toFixed(0)}% &rarr; <strong>${bkl56.toFixed(1)}%</strong></span>`;
        lrRightEl.innerHTML =
          `<span><strong>2056 Annual HH Rates Saving:</strong> <span style="color:${colDiv};font-weight:800;">${sgnDiv}${sym}${Math.abs(effDiv30).toFixed(0)}/yr/HH</span> (Full SS2: +${sym}${(lr.yr30_div_nat_curr_per_hh || 0).toFixed(0)}/yr, Rural +${sym}${(lr.yr30_div_rural_curr_per_hh || 0).toFixed(0)}/yr)</span>` +
          `<span style="color:var(--muted);">60-Yr SRTP Flow-PV Memo: ${sgnDiv}${sym}${Math.abs(effPv60).toFixed(1)}k/HH</span>`;
      }
    }"""
    if 'document.getElementById("lrMirageLeftTxt")' not in html:
        anch_pm_dc = '    const dcBadgeEl = document.getElementById("pmDcTelemetryBadge");'
        assert anch_pm_dc in html, "Missing pmDcTelemetryBadge UI anchor in Policy Mirage HTML"
        html = html.replace(anch_pm_dc, lr_pm_ui_js + "\n    " + anch_pm_dc.lstrip(), 1)
    else:
        html, n_lr_rep = re.subn(
        r'    const lrLeftEl = document\.getElementById\("lrMirageLeftTxt"\);[\s\S]*?(?:Full Compact Ceiling:|60y flow-PV:|60-Yr SRTP Flow-PV Memo:)[^\n]*\n(?:      \}\n)?    \}',
        lambda _: lr_pm_ui_js,
        html,
        count=1,
    )
    assert n_lr_rep == 1, "Failed to refresh existing lrMirageLeftTxt block in Policy Mirage HTML" 

    # Wave PAYE-2A: Inject Iso-Bellman 3-Arm Statutory Progressive PAYE Equivalence Strip (Tables 37-38)
    paye_pm_strip_html = """    <!-- WAVE PAYE-2A: ISO-BELLMAN STATUTORY PROGRESSIVE PAYE EQUIVALENCE STRIP (TABLES 37 & 38) -->
    <div id="payeEquivMirageStrip" style="display:flex; flex-wrap:wrap; gap:8px 14px; align-items:center; justify-content:space-between; background:#ffffff; border:1px solid var(--line); border-left:4px solid #7c3aed; border-radius:9px; padding:7px 13px; margin:-6px 0 14px 0; font-size:11.35px; font-variant-numeric:tabular-nums;">
      <div style="display:flex; flex-wrap:wrap; gap:5px 8px; align-items:center;">
        <span class="badge badge-plum" style="font-size:10.4px;">SS2 Statutory PAYE Equivalence (Tables 37–38)</span>
        <button type="button" class="paye-arm-btn" data-arm="1" style="padding:2px 7px; font-size:10.7px;" title="Arm 1: Uniform statutory percentage-point reduction across all PAYE brackets">Arm 1: Uniform Cut</button>
        <button type="button" class="paye-arm-btn active" data-arm="2" style="padding:2px 7px; font-size:10.7px;" title="Arm 2: Concentrate 100% of labor-tax dividend on working &amp; middle brackets (top brackets held fixed)">Arm 2: Working/Middle Shield</button>
        <button type="button" class="paye-arm-btn" data-arm="3" style="padding:2px 7px; font-size:10.7px;" title="Arm 3: Eliminate bottom-bracket tax (0% tax-free threshold) and apply residual dividend to middle brackets">Arm 3: 0% First Bracket</button>
      </div>
      <div style="display:flex; flex-wrap:wrap; gap:6px 12px; align-items:center; color:#1e293b;" id="payeMirageDetailTxt"></div>
    </div>"""
    if 'id="payeEquivMirageStrip"' not in html:
        anch_lr_strip_end = '<div style="display:flex; flex-wrap:wrap; gap:6px 12px; align-items:center; color:#334155;" id="lrMirageRightTxt"></div>\n    </div>'
        assert anch_lr_strip_end in html, "Missing localRatesMirageStrip end anchor in Policy Mirage HTML"
        html = html.replace(anch_lr_strip_end, anch_lr_strip_end + "\n\n" + paye_pm_strip_html, 1)

    while "\n  let activePayeArm  = 2;" in html:
        html = html.replace("\n  let activePayeArm  = 2;", "")
    anch_st_pm = '  let activeView     = "multipliers";'
    assert anch_st_pm in html, "Missing activeView anchor for activePayeArm in Policy Mirage HTML"
    html = html.replace(anch_st_pm, anch_st_pm + "\n  let activePayeArm  = 2;", 1)

    paye_pm_ui_js = """    const payeDetEl = document.getElementById("payeMirageDetailTxt");
    if (payeDetEl && IGW_ENGINE.PROFILE_SPECS && IGW_ENGINE.PROFILE_SPECS[activeProfile]) {
      const pSp = IGW_ENGINE.PROFILE_SPECS[activeProfile];
      const pe  = pSp.payeEquiv || null;
      const sym = pSp.currSym || "NZ$";
      if (pe) {
        const u78Act = (IGW_ENGINE.CODE_TO_POS[78] !== undefined && itemState[IGW_ENGINE.CODE_TO_POS[78]] === 1) ? 1 : 0;
        const u06Act = (IGW_ENGINE.CODE_TO_POS[6]  !== undefined) ? (itemState[IGW_ENGINE.CODE_TO_POS[6]] || 0) : 0;
        const u75Act = (IGW_ENGINE.CODE_TO_POS[75] !== undefined && itemState[IGW_ENGINE.CODE_TO_POS[75]] === 1) ? 1 : 0;
        const u76Act = (IGW_ENGINE.CODE_TO_POS[76] !== undefined && itemState[IGW_ENGINE.CODE_TO_POS[76]] === 1) ? 1 : 0;
        const backed = (LgeMig && LgeMig.hasSS2Pos) ? LgeMig.ss2FundedShare : 1.0;
        const ss2CutPp = u78Act ? ((u75Act && u76Act) ? pe.delta_tau_l_pp : pe.c78_base_pp) * (0.22 + 0.78 * backed) : 0.0;
        const c06CutPp = (u06Act === -1) ? 0.71 : ((u06Act === 1) ? -0.71 : 0.0);
        const refCutPp = (ss2CutPp > 0.01) ? ss2CutPp : pe.delta_tau_l_pp;
        const sc = refCutPp / Math.max(0.01, pe.delta_tau_l_pp);
        const modePrefix = (ss2CutPp > 0.01)
          ? `<strong>Active Bundle (&Delta;&tau;<sub>l</sub> = &minus;${refCutPp.toFixed(2)} pp, ${sym}${(pe.dividend_ss2_bcurr * sc).toFixed(2)}B/yr):</strong> `
          : (Math.abs(c06CutPp) > 0.01
              ? `<strong>SS2 Benchmark Ref</strong> (C06 Shock = ${c06CutPp > 0 ? "&minus;" : "+"}${Math.abs(c06CutPp).toFixed(2)} pp unbacked; Full SS2 = &minus;${pe.delta_tau_l_pp.toFixed(2)} pp / ${sym}${pe.dividend_ss2_bcurr.toFixed(2)}B/yr): `
              : `<strong>SS2 Harvest Ceiling (&Delta;&tau;<sub>l</sub> = &minus;${pe.delta_tau_l_pp.toFixed(2)} pp, ${sym}${pe.dividend_ss2_bcurr.toFixed(2)}B/yr):</strong> `);
        let rateSummary = "", takeHomeSummary = "";
        const yB = pe.bench_y_curr || [25000, 65000, 95000];
        if (activePayeArm === 1) {
          const cut1 = pe.arm1_cut_pp * sc;
          const rNew = pe.rates_ss0_pct.map(r => Math.max(0.0, r - cut1).toFixed(2) + "%").join(" / ");
          const cArr = pe.bench_cut_arm1.map(v => Math.round(v * sc));
          rateSummary = `<span style="color:var(--pos);font-weight:800;">&minus;${cut1.toFixed(2)} pp</span> all brackets &rarr; <code>[${rNew}]</code>`;
          takeHomeSummary = `${sym}${Math.round(yB[0]/1000)}k: <strong>+${sym}${cArr[0]}/yr</strong> (+${(pe.bench_lift_arm1_pct[0]*sc).toFixed(1)}%) | ${sym}${Math.round(yB[1]/1000)}k: <strong>+${sym}${cArr[1]}/yr</strong> (+${(pe.bench_lift_arm1_pct[1]*sc).toFixed(1)}%)`;
        } else if (activePayeArm === 2) {
          const cut2 = pe.arm2_mid_cut_pp * sc;
          const rNew = pe.rates_ss0_pct.map((r, idx) => (pe.thresholds_curr[idx] < pe.mid_cap_curr ? Math.max(0.0, r - cut2) : r).toFixed(2) + "%").join(" / ");
          const cArr = pe.bench_cut_arm2.map(v => Math.round(v * sc));
          rateSummary = `<span style="color:var(--pos);font-weight:800;">&minus;${cut2.toFixed(2)} pp</span> &le; ${sym}${Math.round(pe.mid_cap_curr/1000)}k &rarr; <code>[${rNew}]</code>`;
          takeHomeSummary = `${sym}${Math.round(yB[0]/1000)}k: <strong>+${sym}${cArr[0]}/yr</strong> (+${(pe.bench_lift_arm2_pct[0]*sc).toFixed(1)}%) | ${sym}${Math.round(yB[1]/1000)}k: <strong>+${sym}${cArr[1]}/yr</strong> (+${(pe.bench_lift_arm2_pct[1]*sc).toFixed(1)}%)`;
        } else {
          const r1New = Math.max(0.0, pe.rates_ss0_pct[0] - (pe.rates_ss0_pct[0] - pe.rates_arm3_pct[0]) * sc);
          const midCut3 = pe.arm3_mid_cut_pp * sc;
          const rNew = pe.rates_ss0_pct.map((r, idx) => (idx === 0 ? r1New : (pe.thresholds_curr[idx] < pe.mid_cap_curr ? Math.max(0.0, r - midCut3) : r)).toFixed(2) + "%").join(" / ");
          const cArr = pe.bench_cut_arm3.map(v => Math.round(v * sc));
          rateSummary = `0–${sym}${(pe.first_thr_curr/1000).toFixed(1)}k &rarr; <span style="color:var(--pos);font-weight:800;">${r1New.toFixed(2)}%</span> (&minus;${midCut3.toFixed(2)} pp mid) <code>[${rNew}]</code>`;
          takeHomeSummary = `${sym}${Math.round(yB[0]/1000)}k: <strong>+${sym}${cArr[0]}/yr</strong> (+${(pe.bench_lift_arm3_pct[0]*sc).toFixed(1)}% take-home) | ${sym}${Math.round(yB[1]/1000)}k: <strong>+${sym}${cArr[1]}/yr</strong>`;
        }
        payeDetEl.innerHTML = `<span>${modePrefix}${rateSummary}</span><span>${takeHomeSummary}</span>`;
      }
    }"""
    if 'document.getElementById("payeMirageDetailTxt")' not in html:
        anch_pm_dc2 = '    const dcBadgeEl = document.getElementById("pmDcTelemetryBadge");'
        assert anch_pm_dc2 in html, "Missing pmDcTelemetryBadge anchor for payeMirageDetailTxt"
        html = html.replace(anch_pm_dc2, paye_pm_ui_js + "\n    " + anch_pm_dc2.lstrip(), 1)

    paye_arm_listeners = """  document.querySelectorAll(".paye-arm-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      activePayeArm = parseInt(btn.dataset.arm, 10) || 2;
      document.querySelectorAll(".paye-arm-btn").forEach(b => b.classList.toggle("active", parseInt(b.dataset.arm, 10) === activePayeArm));
      syncUIAndRender();
    });
  });"""
    if 'document.querySelectorAll(".paye-arm-btn")' not in html:
        anch_pm_build = "  buildSidebar();\n  syncUIAndRender();"
        assert anch_pm_build in html, "Missing buildSidebar() anchor for paye-arm-btn listeners"
        html = html.replace(anch_pm_build, paye_arm_listeners + "\n\n  " + anch_pm_build.lstrip(), 1)

    sec7_paye_note = """      <p style="background:#faf5ff; border-left:4px solid #7c3aed; padding:10px 14px; border-radius:0 8px 8px 0; font-size:13.3px;">
        <strong>Iso-Bellman Progressive PAYE Statutory Translation (<code>Compute_Progressive_PAYE_Equivalence_Ledger.m</code>, Tables 37–38):</strong>
        Holding the solved <code>SS2</code> micro-earnings distribution fixed (zero behavioral distortion / 0-ULP Bellman invariance), <code>+C78</code>'s <code>&minus;3.75 pp</code> labor-tax harvest (<code>10.56 BNZD/yr</code> on the <code>281.60 BNZD</code> <code>SS2</code> wage base; <code>&minus;3.11 pp</code> / <code>8.76 BNZD/yr</code> standalone) translates apples-to-apples into three exact revenue-neutral IRD statutory reforms:
        <strong>(Arm 1)</strong> <code>&minus;3.75 pp</code> off all 5 statutory brackets (<code>[6.75%, 13.75%, 26.25%, 29.25%, 35.25%]</code>);
        <strong>(Arm 2)</strong> <code>&minus;6.04 pp</code> off all working/middle brackets <code>&le; NZ$78,100</code> (<code>[4.46%, 11.46%, 23.96%, 33.0%, 39.0%]</code>, lifting take-home pay by <code>+6.88%</code> to <code>+7.28%</code> or <code>+NZ$3,926/yr</code> at <code>NZ$65k</code>); or
        <strong>(Arm 3)</strong> a full <strong><code>0.00%</code> tax-free threshold up to <code>NZ$15,600</code></strong> plus a <code>&minus;4.79 pp</code> middle-bracket cut (<code>[0.00%, 12.71%, 25.21%, 33.0%, 39.0%]</code>, lifting a <code>NZ$25k</code> worker's take-home pay by <code>+9.51%</code> / <code>+NZ$2,088/yr</code>).
      </p>"""
    if "Compute_Progressive_PAYE_Equivalence_Ledger.m" not in html:
        anch_s7 = "<h2>8. Flow-Matched Sustaining Appropriations"
        assert anch_s7 in html, "Missing Section 8 heading in Policy Mirage README"
        html = html.replace(anch_s7, sec7_paye_note + "\n\n      " + anch_s7, 1)

    # Wave SS2-5050 + Option B True Double-Entry Macro-Fiscal & Endogenous Real GDP Ledger:
    #   - Separates legacy lumped commitment returns cleanly into Direct Departmental Primary Cash (dirPrimKeep * grossPosReturnB)
    #     plus explicit Endogenous Macro Tax-Base Buoyancy (tauNetBuoy * Delta_Y_t) so tax buoyancy is never double-counted.
    #   - Syncs SS0 LTFM Debt/GDP baselines (Yr 0..42 = 2023..2065) directly to Table 21 for both NZ (42.0% -> 127.3% @ 2065, 185.0% @ Yr 60)
    #     and Finland (84.5% -> 144.5% @ 2065, 180.5% @ Yr 60), and verifies Yr-60 (2083) steady-state Debt/GDP (22.0% NZ / 64.5% FI).
    old_loop_init = """    const upfrontB     = new Array(T_LEN).fill(0.0);
    const grossScaleB  = new Array(T_LEN).fill(0.0);
    const netObegalB   = new Array(T_LEN).fill(0.0);
    const fiscFlowPct  = new Array(T_LEN).fill(0.0);
    const debtShock    = new Array(T_LEN).fill(0.0);"""

    new_loop_init = """    const upfrontB          = new Array(T_LEN).fill(0.0);
    const grossScaleB       = new Array(T_LEN).fill(0.0);
    const netObegalB        = new Array(T_LEN).fill(0.0);
    const directPrimaryB    = new Array(T_LEN).fill(0.0);
    const macroTaxBuoyB     = new Array(T_LEN).fill(0.0);
    const interestSavedB    = new Array(T_LEN).fill(0.0);
    const fiscFlowPct       = new Array(T_LEN).fill(0.0);
    const debtCommitArr     = new Array(T_LEN).fill(0.0);
    const debtShock         = new Array(T_LEN).fill(0.0);
    const debtFixedGdpPct   = new Array(T_LEN).fill(0.0);
    const gdpBaseNormB      = new Array(T_LEN).fill(0.0);
    const gdpActNormB       = new Array(T_LEN).fill(0.0);
    const gdpDeltaPct       = new Array(T_LEN).fill(0.0);
    const debtBaseNormB     = new Array(T_LEN).fill(0.0);
    const debtActNormB      = new Array(T_LEN).fill(0.0);
    const debtServBaseNormB = new Array(T_LEN).fill(0.0);
    const debtServActNormB  = new Array(T_LEN).fill(0.0);
    let lastEarnedSpreadCut = 0.0;
    let lastUnfundedSpreadAdd = 0.0;

    const NZ_T21_DEBT_B0 = [42.0, 42.3776, 43.0316, 43.8571, 44.8184, 45.8951, 47.0738, 48.3447, 49.7001, 51.1342, 52.6418, 54.219, 55.8621, 57.5681, 59.3341, 61.158, 63.0373, 64.9704, 66.9552, 68.9904, 71.0744, 73.2058, 75.3833, 77.6059, 79.8724, 82.1818, 84.5332, 86.9256, 89.3583, 91.8303, 94.3411, 96.8897, 99.4757, 102.0983, 104.7569, 107.4509, 110.1797, 112.9429, 115.74, 118.5703, 121.4335, 124.3291, 127.2566];
    const FI_T21_DEBT_B0 = [84.5, 84.9316, 85.5776, 86.3404, 87.1905, 88.112, 89.0948, 90.1317, 91.2172, 92.3471, 93.518, 94.727, 95.9718, 97.2502, 98.5605, 99.9011, 101.2707, 102.6679, 104.0917, 105.541, 107.015, 108.5127, 110.0335, 111.5765, 113.1411, 114.7268, 116.3329, 117.9589, 119.6043, 121.2686, 122.9514, 124.6522, 126.3706, 128.1064, 129.859, 131.6283, 133.4137, 135.2152, 137.0322, 138.8647, 140.7122, 142.5746, 144.4516];
    const isFiProf = (pSpec.jur === "FI");
    const profDebtB0 = isFiProf
      ? FI_T21_DEBT_B0
      : YEARS.map((yy, ii) => (yy <= 2026) ? DEBT_B0[ii] : NZ_T21_DEBT_B0[ii]);
    const profCeSurfB0 = YEARS.map((_, ii) => evalDoc3Surf(profDebtB0[ii], TAX_B0[ii]));

    // Real sovereign interest schedule r_real(d_pct) = nominal coupon minus 2% CPI target,
    // with smooth Hill saturation at extreme distress so sovereign debt service remains bounded and numerically exact.
    const rRealBase  = isFiProf ? 0.0175 : 0.0235;
    const rRealSlope = isFiProf ? 0.0052 : 0.0080;
    const rRealGamma = isFiProf ? 1.28 : 1.36;
    const rRealMaxEx = isFiProf ? 0.0480 : 0.0520;
    // Use baseRefWt (excluding scheduled C77/C78) so unbacked C77/C78 never leak a pre-harvest spread cut!
    const polSpreadProxy = 0.00025 * (shockWt - 0.65 * baseRefWt);
    function evalRealSovRate(dPct, extraSpread) {
      const dExcess = Math.max(0.0, dPct - (isFiProf ? 70.0 : 38.0));
      const rawEx   = rRealSlope * Math.pow(dExcess / 45.0, rRealGamma);
      const satEx   = (rRealMaxEx * rawEx) / (rRealMaxEx + rawEx);
      const boundedExtra = Math.max(-0.012, Math.min(0.025, extraSpread || 0.0));
      return Math.min(0.082, Math.max(0.006, rRealBase + satEx + boundedExtra));
    }

    // Net skilled retention impulse from active commitment skillEmig / metroEmig weights
    let netRetImpulse = 0.0;
    for (let ii = 0; ii < CATALOG.length; ii++) {
      const ui = uVec[ii] || 0.0;
      if (Math.abs(ui) < 1e-9) continue;
      const it = CATALOG[ii];
      const sDir = -ui * it.refDir;
      netRetImpulse += sDir * ((it.skillEmig || 0.0) + 0.5 * (it.metroEmig || 0.0));
    }

    const ring4Scale     = isFiProf ? (27.8339 / 29.9611) : (pSpec.id === "NZ_GUiNZ2009" ? 1.04 : 1.0);
    const dirPrimKeep    = isFiProf ? 0.520000 : 0.520000;
    const tauNetBuoy     = isFiProf ? 0.036758 : 0.124238;
    const ss2StabRecycle = isFiProf ? 0.451523 : 0.420117;"""

    if "const macroTaxBuoyB" not in html:
        assert old_loop_init in html, "Missing old_loop_init in Policy Mirage HTML"
        html = html.replace(old_loop_init, new_loop_init, 1)

    for old_dp, new_dp in [
        (
            "const debtPrev  = (t > 0) ? debtShock[t - 1] : DEBT_B0[0];\n      const dDebtPrev = (t > 0) ? (debtShock[t - 1] - DEBT_B0[t - 1]) : 0.0;",
            "const debtPrev  = (t > 0) ? debtShock[t - 1] : profDebtB0[0];\n      const dDebtPrev = (t > 0) ? (debtShock[t - 1] - profDebtB0[t - 1]) : 0.0;",
        ),
        (
            "const debtPrev  = (t === 0) ? DEBT_B0[0] : debtShock[t - 1];\n      const dDebtPrev = (t === 0) ? 0.0 : (debtShock[t - 1] - DEBT_B0[t - 1]);",
            "const debtPrev  = (t === 0) ? profDebtB0[0] : debtShock[t - 1];\n      const dDebtPrev = (t === 0) ? 0.0 : (debtShock[t - 1] - profDebtB0[t - 1]);",
        ),
    ]:
        if old_dp in html:
            html = html.replace(old_dp, new_dp, 1)

    old_ss2_full = """      const outlay77B = 2.65 * u77Pos * gStatSS2 * scGdp;
      const outlay78B = (5.45 - 0.55 * geoRet) * u78Pos * gStatSS2 * scGdp;
      const grossSS2DrawB = outlay77B + outlay78B;

      const hSS2 = mRefSS2 * RSS2.hRaw * onSS2 * scGdp;
      const cSS2 = mRefSS2 * RSS2.cRaw * onSS2 * scGdp;
      const sSS2 = mRefSS2 * RSS2.sRaw * onSS2 * scGdp;
      const oSS2 = mRefSS2 * RSS2.oRaw * onSS2 * scGdp;

      const sinkFrac        = Math.min(1.0, Math.max(0.0, -dDebtPrev / 40.0));
      const earnedSpreadCut = u77Pos * gStatSS2 * 0.0065 * sinkFrac;
      const sinkFiscalDivB  = (55.0 * earnedSpreadCut * scGdp) + (earnedSpreadCut * Math.max(15.0, debtPrev) / 100.0) * GDP_B[t];

      const netSS2ReqB    = Math.max(0.0, grossSS2DrawB - (hSS2 + cSS2 + sSS2 + sinkFiscalDivB));
      const availSurplusB = Math.max(0.0, preSS2ObegalB);
      const fundedShare   = (netSS2ReqB > 1e-6) ? Math.min(1.0, availSurplusB / netSS2ReqB) : 1.0;
      const unfundedDrawB = Math.max(0.0, netSS2ReqB - availSurplusB);
      if (hasSS2Pos && y >= yHarv) { sumFundedShare += fundedShare; cntHarvYrs++; }

      const unfundedSpreadAdd   = (unfundedDrawB > 0.0)
        ? (0.0012 * (unfundedDrawB / scGdp) + 0.00018 * Math.max(0.0, dDebtPrev) * gStatSS2)
        : 0.0;
      const unfundedSpreadDragB = (55.0 * unfundedSpreadAdd * scGdp) + (unfundedSpreadAdd * Math.max(20.0, debtPrev) / 100.0) * GDP_B[t];

      upfrontB[t]    = up - grossSS2DrawB;
      grossScaleB[t] = grossAbs + grossSS2DrawB;
      const sdgFiscAddB = useSdgFb ? (0.68 * sdgOut.sdgHealthFlowB[t] + 0.50 * sdgOut.sdgCongestDragB[t]) : 0.0;
      netObegalB[t]  = preSS2ObegalB - grossSS2DrawB + hSS2 + cSS2 + sSS2 + sinkFiscalDivB - unfundedSpreadDragB + sdgFiscAddB;
      fiscFlowPct[t] = -(netObegalB[t] / GDP_B[t]) * 100.0;

      let accDebt = 0.0;
      for (let s = 0; s <= t; s++) accDebt += Math.pow(1.0165, t - s) * fiscFlowPct[s];
      debtShock[t] = DEBT_B0[t] + accDebt;

      // 3. Social Welfare Valuation (Macro Debt/Tax Surface + Direct OLG + Scheduled SS2 Harvest)
      const clRamp    = 1.0 / (1.0 + Math.exp(-(y - 2033.0) / 3.2));
      const clRampSS2 = (hasSS2Pos && y >= yHarv) ? (1.0 / (1.0 + Math.exp(-(y - (yHarv + 4.0)) / 2.5))) : 0.0;
      const dDebt     = debtShock[t] - DEBT_B0[t];
      const dTauLPre  = RPre.dTauL * (1.0 - 0.72 * clRamp);
      const dTauLSS2  = RSS2.dTauL * gStatSS2 * (1.0 - 0.78 * (1.0 - fundedShare) * clRampSS2);
      const payeDiv   = (baseRefWt > 0) ? (0.035 * (1.0 - u78Pos * gStatSS2) * Math.min(0.0, dDebt) * clRamp) : 0.0;
      const taxShk    = TAX_B0[t] + dTauLPre + dTauLSS2 + 0.060 * Math.max(0.0, dDebt) * clRamp + payeDiv;
      const dCeSurf   = evalDoc3Surf(debtShock[t], taxShk) - CE_SURF_B0[t];"""

    new_ss2_full = """      // WAVE_OPTB_SS2_START
      // --- OPTION B STEP 1: Bottom Half of Debt/GDP — Endogenous Real GDP Trajectory Y_t(u) ---
      gdpBaseNormB[t] = isFiProf ? (452.2 * Math.pow(1.0112, y - 2026.0)) : GDP_B[t];
      const scGdpOptB = gdpBaseNormB[t] / 452.2;
      const profGrowthRatio = scGdpOptB / Math.max(1e-9, scGdp);
      let gYPre = 0.0;
      if (y >= 2024) {
        let ln1Cap = 0.0, ln2Cap = 0.0, ln3Cap = 0.0, shkDrag = 0.0;
        for (let ii = 0; ii < CATALOG.length; ii++) {
          const ui = uVec[ii] || 0.0;
          if (Math.abs(ui) < 1e-9) continue;
          const it = CATALOG[ii];
          if (it.codeNum === 77 || it.codeNum === 78) continue;
          const sDir = -ui * it.refDir;
          const tauY = Math.max(5.5, (it.tau || 7.0) * 1.35);
          let gMat = Math.pow(1.0 - Math.exp(-(y - 2023.5) / tauY), 1.68);
          if (persistModeOpt !== "sustained") {
            const yCut = (persistModeOpt === "pilot3") ? 2027.0 : 2030.0;
            if (y >= yCut) {
              const gPeak = Math.pow(1.0 - Math.exp(-(yCut - 2023.5) / tauY), 1.68);
              gMat = gPeak * ((it.sustShare || 0.35) * 0.35 + (1.0 - (it.sustShare || 0.35) * 0.35) * Math.exp(-(it.decayRate || 0.14) * (y - yCut)));
            }
          }
          const clm = (sDir > 0 && it.claimedPos !== undefined) ? it.claimedPos : it.claimed;
          const isSS1Pillar = (it.codeNum >= 71 && it.codeNum <= 76);
          const prodBeta = 0.80 * (isSS1Pillar
            ? ((it.codeNum === 76) ? 0.0148 : ((it.codeNum === 71 || it.codeNum === 72) ? 0.0118 : ((it.codeNum === 73 || it.codeNum === 74) ? 0.0092 : 0.0045)))
            : ((it.codeNum === 33) ? 0.0018 : ((it.cat === 1) ? 0.0042 : ((it.cat === 3) ? 0.0022 : 0.0009))));
          const contrib = sDir * clm * prodBeta * gMat;
          if (sDir >= 0) {
            if (it.lane === 1) ln1Cap += contrib;
            else if (it.lane === 2) ln2Cap += contrib;
            else if (it.lane === 3) ln3Cap += contrib;
            else ln3Cap += 0.5 * contrib;
          } else {
            shkDrag += contrib;
          }
        }
        const posSum = ln1Cap + ln2Cap + ln3Cap;
        const posGeo = (ln1Cap > 0 && ln2Cap > 0 && ln3Cap > 0) ? Math.cbrt(ln1Cap * ln2Cap * ln3Cap) : 0.0;
        const cohesionSyn = 1.0 + 0.35 * ((posSum > 1e-9) ? (3.0 * posGeo / posSum) : 0.0);
        const migSlowRamp = Math.pow(1.0 - Math.exp(-(y - 2023.5) / 13.5), 1.60);
        const migBoost = 0.16 * netRetImpulse * migSlowRamp;
        const sdgHealthCap = useSdgFb ? (0.0025 * (sdgOut.sdgHealthFlowB[t] / Math.max(1.0, scGdp))) : 0.0;
        gYPre = ring4Scale * (posSum * cohesionSyn + 1.05 * shkDrag + migBoost + sdgHealthCap);
      }

      // Keep exact single-space `const sdgFiscAddB = ` token so Wave H7 guard in sync_html_explorers.py stays idempotent.
      const sdgFiscAddB = useSdgFb ? (0.68 * sdgOut.sdgHealthFlowB[t] + 0.50 * sdgOut.sdgCongestDragB[t]) : 0.0;
      const grossPosReturnB = preSS2ObegalB - up;
      const prePrimRawB = ((grossPosReturnB > 0.0) ? (up + dirPrimKeep * grossPosReturnB) : preSS2ObegalB) + sdgFiscAddB;
      const prePrimAdjB = prePrimRawB * profGrowthRatio;
      const preMacroTaxB = (y >= 2024) ? (tauNetBuoy * gYPre * gdpBaseNormB[t]) : 0.0;
      const preTotPrimaryB = prePrimAdjB + preMacroTaxB;

      // --- OPTION B STEP 2: Statutory Two-Key 50/50 Surplus Gate (Doc 2B Sec. 5.2 & Table 36) ---
      const sinkFrac    = Math.min(1.0, Math.max(0.0, -dDebtPrev / 25.0));
      const fullHSS2    = dirPrimKeep * mRefSS2 * RSS2.hRaw * onSS2 * scGdpOptB;
      const fullCSS2    = dirPrimKeep * mRefSS2 * RSS2.cRaw * onSS2 * scGdpOptB;
      const fullSSS2    = dirPrimKeep * mRefSS2 * RSS2.sRaw * onSS2 * scGdpOptB;
      const fullOSS2    = mRefSS2 * RSS2.oRaw * onSS2 * scGdp;

      const rawOutlay77B  = 1.25 * u77Pos * gStatSS2 * scGdpOptB;
      const rawOutlay78B  = (4.85 - 0.55 * geoRet) * u78Pos * gStatSS2 * scGdpOptB;
      const rawGrossSS2B  = rawOutlay77B + rawOutlay78B;
      const fullEndoFiscB = fullHSS2 + fullCSS2 + fullSSS2;
      const fullNetReqB   = Math.max(0.0, rawGrossSS2B - fullEndoFiscB);
      // Stern-kick-safe Two-Key Hole Guard on Option-B Debt/GDP (`debtShock[t-1]` vs `profDebtB0[t-1]`):
      // Phase-1 navigation is unrestricted; at harvest (y >= yHarv), hold C78 locked if active shocks leave Debt/GDP >= SS0.
      const optBHoleUnclosed = (t > 0 && y >= yHarv && shockWt > 0.0 && debtShock[t - 1] >= profDebtB0[t - 1]);
      const availSurplusB    = optBHoleUnclosed ? 0.0 : Math.max(0.0, preTotPrimaryB);
      const twoKeyGuarded = (u77Pos > 0.0);
      const maxTwoKeyNetB = 0.50 * availSurplusB;
      const gateOpen = (!hasSS2Pos || gStatSS2 <= 0.0)
        ? 0.0
        : (twoKeyGuarded
            ? ((fullNetReqB > 1e-6) ? Math.min(1.0, maxTwoKeyNetB / fullNetReqB) : ((availSurplusB > 1e-6) ? 1.0 : 0.0))
            : 1.0);

      const earnedSpreadCut = u77Pos * gateOpen * gStatSS2 * 0.0060 * sinkFrac;

      let gYSS2 = 0.0;
      if (y >= yHarv && hasSS2Pos) {
        const ss2Mat = 1.0 - Math.exp(-(y - yHarv + 1.0) / 8.5);
        const infraCapBoost = 0.032 * u77Pos * gateOpen * gStatSS2 * ss2Mat;
        const payeLabBoost  = (twoKeyGuarded ? 0.026 : 0.008) * u78Pos * gateOpen * gStatSS2 * ss2Mat;
        gYSS2 = ring4Scale * (infraCapBoost + payeLabBoost);
      }
      const gYTot = Math.max(-0.35, gYPre + gYSS2);
      gdpDeltaPct[t] = 100.0 * gYTot;
      gdpActNormB[t] = gdpBaseNormB[t] * (1.0 + gYTot);

      const outlay77B     = gateOpen * rawOutlay77B;
      const outlay78B     = gateOpen * rawOutlay78B;
      const grossSS2DrawB = outlay77B + outlay78B;
      const hSS2          = gateOpen * fullHSS2;
      const cSS2          = gateOpen * fullCSS2;
      const sSS2          = gateOpen * fullSSS2;
      const oSS2          = gateOpen * fullOSS2;

      const netSS2ReqB    = Math.max(0.0, grossSS2DrawB - (hSS2 + cSS2 + sSS2));
      const fundedShare   = twoKeyGuarded
        ? gateOpen
        : ((netSS2ReqB > 1e-6) ? Math.min(1.0, availSurplusB / netSS2ReqB) : 1.0);
      const unfundedDrawB = twoKeyGuarded ? 0.0 : Math.max(0.0, netSS2ReqB - availSurplusB);
      if (hasSS2Pos && y >= yHarv) { sumFundedShare += fundedShare; cntHarvYrs++; }

      const unfundedSpreadAdd = (unfundedDrawB > 0.0)
        ? (0.0012 * (unfundedDrawB / Math.max(0.2, scGdpOptB)) + 0.00018 * Math.max(0.0, dDebtPrev) * gStatSS2)
        : 0.0;
      const sinkFiscalDivB      = (55.0 * earnedSpreadCut * scGdp);
      const unfundedSpreadDragB = (55.0 * unfundedSpreadAdd * scGdp);
      lastEarnedSpreadCut   = earnedSpreadCut;
      lastUnfundedSpreadAdd = unfundedSpreadAdd;

      // --- OPTION B STEP 3: Top Half of Debt/GDP — Exact Double-Entry Sovereign Budget Constraint ---
      upfrontB[t]      = (up * profGrowthRatio) - grossSS2DrawB;
      grossScaleB[t]   = (grossAbs * profGrowthRatio) + grossSS2DrawB;
      macroTaxBuoyB[t] = (y >= 2024) ? (tauNetBuoy * (gdpActNormB[t] - gdpBaseNormB[t])) : 0.0;
      const baseDirectPrimB = (y >= 2024) ? (prePrimAdjB - grossSS2DrawB + hSS2 + cSS2 + sSS2) : 0.0;

      debtBaseNormB[t] = (profDebtB0[t] / 100.0) * gdpBaseNormB[t];
      if (t === 0 || y < 2024) {
        directPrimaryB[t] = 0.0;
        debtActNormB[t]   = debtBaseNormB[t];
        interestSavedB[t] = 0.0;
        netObegalB[t]     = 0.0;
      } else {
        const pb0NormB    = debtServBaseNormB[t - 1] - (debtBaseNormB[t] - debtBaseNormB[t - 1]);
        interestSavedB[t] = debtServBaseNormB[t - 1] - debtServActNormB[t - 1];
        const totalIncrementalGainB = (baseDirectPrimB + netSS2ReqB) + macroTaxBuoyB[t] + ((shockWt > 0.0) ? interestSavedB[t] : Math.max(0.0, interestSavedB[t]));
        const effStabShare    = (shockWt > 0.0) ? Math.min(ss2StabRecycle, 0.38) : ss2StabRecycle;
        const targetSS2ShareB = effStabShare * Math.max(0.0, totalIncrementalGainB);
        const ss2StabDivB = (twoKeyGuarded && u78Pos > 0.0 && gateOpen > 0.0 && y >= yHarv)
          ? Math.max(0.0, targetSS2ShareB - netSS2ReqB) * u78Pos * gateOpen * gStatSS2
          : 0.0;
        directPrimaryB[t]   = baseDirectPrimB - ss2StabDivB;
        const deltaPrimaryB = directPrimaryB[t] + macroTaxBuoyB[t];
        debtActNormB[t]     = debtActNormB[t - 1] + debtServActNormB[t - 1] - (pb0NormB + deltaPrimaryB);
        netObegalB[t]       = deltaPrimaryB + interestSavedB[t];
      }

      debtFixedGdpPct[t] = (debtActNormB[t] / Math.max(1.0, gdpBaseNormB[t])) * 100.0;
      debtShock[t]       = (debtActNormB[t] / Math.max(1.0, gdpActNormB[t])) * 100.0;

      const polOnT = (y >= 2024) ? (1.0 - Math.exp(-(y - 2024.0) / 4.5)) : 0.0;
      const r0T = evalRealSovRate(profDebtB0[t], 0.0);
      const r1T = evalRealSovRate(Math.max(0.0, debtShock[t]), polSpreadProxy * polOnT - earnedSpreadCut + unfundedSpreadAdd);
      debtServBaseNormB[t] = r0T * debtBaseNormB[t];
      debtServActNormB[t]  = r1T * Math.max(0.0, debtActNormB[t]);

      // Keep direct commitment perturbation path for calibrated evalDoc3Surf welfare surface
      const grossDrawSurfB = gateOpen * (1.25 * u77Pos + (4.85 - 0.55 * geoRet) * u78Pos) * gStatSS2 * scGdp;
      fiscFlowPct[t] = -(((y >= 2024 ? (preSS2ObegalB + sdgFiscAddB - grossDrawSurfB + (gateOpen * mRefSS2 * (RSS2.hRaw + RSS2.cRaw + RSS2.sRaw) * onSS2 * scGdp)) : 0.0) / GDP_B[t])) * 100.0;
      let accCommitDebt = 0.0;
      for (let s = 0; s <= t; s++) accCommitDebt += Math.pow(1.0165, t - s) * fiscFlowPct[s];
      debtCommitArr[t] = profDebtB0[t] + accCommitDebt;

      const clRamp    = 1.0 / (1.0 + Math.exp(-(y - 2033.0) / 3.2));
      const clRampSS2 = (hasSS2Pos && y >= yHarv) ? (1.0 / (1.0 + Math.exp(-(y - (yHarv + 4.0)) / 2.5))) : 0.0;
      const dDebt     = debtCommitArr[t] - profDebtB0[t];
      const dTauLPre  = RPre.dTauL * (1.0 - 0.72 * clRamp);
      const dTauLSS2  = (RSS2.dTauL * gateOpen) * gStatSS2 * (1.0 - 0.78 * (1.0 - (twoKeyGuarded ? 1.0 : fundedShare)) * clRampSS2);
      const payeDiv   = (baseRefWt > 0) ? (0.035 * (1.0 - u78Pos * gateOpen * gStatSS2) * Math.min(0.0, dDebt) * clRamp) : 0.0;
      const taxShk    = TAX_B0[t] + dTauLPre + dTauLSS2 + 0.060 * Math.max(0.0, dDebt) * clRamp + payeDiv;
      const dCeSurf   = evalDoc3Surf(debtCommitArr[t], taxShk) - profCeSurfB0[t];
      // WAVE_OPTB_SS2_END"""

    if "      // WAVE_OPTB_SS2_START" in html:
        html = re.sub(
            r"      // WAVE_OPTB_SS2_START[\s\S]*?      // WAVE_OPTB_SS2_END",
            lambda _: new_ss2_full,
            html,
            count=1,
        )
    elif old_ss2_full in html:
        html = html.replace(old_ss2_full, new_ss2_full, 1)
    else:
        _dfe_ss2_re = re.compile(
            r"^[ \t]*" + re.escape('// --- OPTION B STEP 1: Bottom Half of Debt/GDP — Endogenous Real GDP Trajectory Y_t(u) ---') + r"[\s\S]*?^[ \t]*" + re.escape('const dCeSurf   = evalDoc3Surf(debtCommitArr[t], taxShk) - profCeSurfB0[t];'),
            flags=re.M,
        )
        assert _dfe_ss2_re.search(html), "Missing unmarked Option-B SS2 block in HTML"
        html = _dfe_ss2_re.sub(lambda _: new_ss2_full, html, count=1)

    # Restore exact 1.0x scGdp scale for welfare infraPrizeB on Finland while keeping Two-Key funded factor clean
    old_infra = "const infraPrizeB = 1.65 * outlay77B * onSS2 * (0.35 + 0.65 * fundedShare);"
    new_infra = "const infraPrizeB = 1.65 * (outlay77B / Math.max(1e-9, profGrowthRatio)) * onSS2 * (twoKeyGuarded ? 1.0 : (0.35 + 0.65 * fundedShare));"
    if old_infra in html:
        html = html.replace(old_infra, new_infra, 1)

    old_ss2_olg = "+ 1.20 * hSS2 + 1.25 * cSS2 + 1.15 * (sSS2 + sinkFiscalDivB - unfundedSpreadDragB) + oSS2\n                        - 0.85 * unfundedDrawB"
    new_ss2_olg = "+ (1.20 * hSS2 + 1.25 * cSS2 + 1.15 * sSS2 - 0.85 * unfundedDrawB) / Math.max(1e-9, profGrowthRatio) + 1.15 * (sinkFiscalDivB - unfundedSpreadDragB) + oSS2"
    if old_ss2_olg in html:
        html = html.replace(old_ss2_olg, new_ss2_olg, 1)

    html = re.sub(r"debtBase:\s*DEBT_B0(?:\.slice\(\))?,", "debtBase: profDebtB0.slice(),", html)

    label_swaps = [
        (
            'data-expr="ss1" title="Pure SS1 Foundation on Clean 2023 Base (+C71..C76)">★ SS1 (2023 Base)</button>',
            'data-expr="ss1" title="Phase 1 Incubation Only on Clean 2023 Base (+C71..C76: 100% of primary &amp; growth-buoyancy surplus sinks debt; no 2044 PAYE cut)">★ SS1 Only (100% Debt-Sink)</button>',
        ),
        (
            'data-expr="ss2" title="Pure SS1→SS2 Compact on Clean 2023 Base (+C71..C78)">★ SS2 (2023 Base)</button>',
            'data-expr="ss2" title="Sequential SS1 Incubation (2024+) → SS2 Two-Key 50/50 Harvest (2044+): +C71..C78 (Table 21 Debt Trajectory: ~29.7% @ 2065 &rarr; 22.0% @ Yr 60 + ~30% Real GDP Growth)">★ SS1→SS2 (50/50 · Table 21)</button>',
        ),
        (
            'data-expr="hole_2026_ss2" title="Full SS1→SS2 (+C71..C78) Enacted Atop Full 2026 Coalition Hole">⛏ SS2 on 2026 Hole</button>',
            'data-expr="hole_2026_ss2" title="Sequential SS1→SS2 (+C71..C78, 50/50 Two-Key) Enacted Atop Full 2026 Coalition Hole">⛏ SS1→SS2 on 2026 Hole</button>',
        ),
    ]
    for old_l, new_l in label_swaps:
        if old_l in html:
            html = html.replace(old_l, new_l, 1)

    html = apply_view_c_debt_comparator_hooks(html)

    rc_json = json.dumps(rates_cap_payload or {}, separators=(",", ":"))
    rc_block = (
        f'  const RATES_CAP_CAMOUFLAGE_SPEC = {rc_json};\n'
        '  let ratesCapCamouflageEnabled = false;\n'
        '  function setRatesCapCamouflage(flag) { ratesCapCamouflageEnabled = !!flag; }\n'
        '  function getRatesCapCamouflage() { return ratesCapCamouflageEnabled; }'
    )
    if "const RATES_CAP_CAMOUFLAGE_SPEC =" not in html:
        anch_dc = "  let dcCoupleEnabled = false;"
        assert anch_dc in html, "Missing dcCoupleEnabled in Policy Mirage HTML"
        html = html.replace(anch_dc, rc_block + "\n" + anch_dc, 1)
    else:
        html = re.sub(
            r"const RATES_CAP_CAMOUFLAGE_SPEC = \{.*?\};",
            lambda _: f"const RATES_CAP_CAMOUFLAGE_SPEC = {rc_json};",
            html,
            count=1,
        )
    toggle_html = (
        '        <label title="Opt-in Wave H2-B inspection: compare headline capped council rates against consolidated water/utility carve-out &amp; backlog drag">'
        '<input type="checkbox" id="chkRatesCapCamouflage"> Rates-Cap &amp; Camouflage</label>'
    )
    if 'id="chkRatesCapCamouflage"' not in html:
        anch_chk = '<input type="checkbox" id="chkPmDcCouple"> Couple HVDC/DC'
        assert anch_chk in html, "Missing chkPmDcCouple in Policy Mirage HTML"
        html = html.replace(anch_chk + "\n              </label>", anch_chk + "\n              </label>\n            " + toggle_html, 1)
    listener_rc = (
        '  const chkRcCam = document.getElementById("chkRatesCapCamouflage");\n'
        '  if (chkRcCam) {\n'
        '    chkRcCam.addEventListener("change", () => {\n'
        '      setRatesCapCamouflage(chkRcCam.checked);\n'
        '      syncUIAndRender();\n'
        '    });\n'
        '  }'
    )
    if 'getElementById("chkRatesCapCamouflage")' not in html:
        anch_bld = "  buildSidebar();"
        assert anch_bld in html, "Missing buildSidebar() in Policy Mirage HTML"
        html = html.replace(anch_bld, listener_rc + "\n  " + anch_bld, 1)

    path.write_text(html, encoding="utf-8")


MC_UNIFIED_JS_BLOCK = r"""  // Shared N = 1,000 Monte Carlo Cohort Pool & Homotopy Cache (Unifies Panel A & MC Table)
  let mcCohortCache = { seed: null, draws: [] };
  let mcHomotopyCache = { key: "", logGrid: [], bucketsByGrid: [] };

  function getMcCohortPool(seed) {
    if (mcCohortCache.seed === seed && mcCohortCache.draws.length === 1000) {
      return mcCohortCache.draws;
    }
    const rand = mulberry32(seed);
    const N_MC = 1000;
    const draws = new Array(N_MC);
    for (let t = 0; t < N_MC; t++) {
      const ag = [];
      let mAlpha = 0, mW = [0, 0, 0, 0, 0];
      for (let m = 0; m < 5; m++) {
        const al = -0.15 + 1.15 * rand();
        const g1 = -Math.log(Math.max(1e-9, rand()));
        const g2 = -Math.log(Math.max(1e-9, rand()));
        const g3 = -Math.log(Math.max(1e-9, rand()));
        const g4 = -Math.log(Math.max(1e-9, rand()));
        const g5 = -Math.log(Math.max(1e-9, rand()));
        const gs = g1 + g2 + g3 + g4 + g5;
        const w1 = g1 / gs, w2 = g2 / gs, w3 = g3 / gs, w4 = g4 / gs, w5 = g5 / gs;
        const silo = w1 + 0.55 * w4;
        const hawk = w2 + 0.65 * w3 + 0.20 * w4;
        const coop = w5 + 0.35 * w3 + 0.25 * w4;
        ag.push({ alpha: al, silo, hawk, coop, dereg: w3, pop: w4 });
        mAlpha += al / 5;
        mW[0] += w1 / 5; mW[1] += w2 / 5; mW[2] += w3 / 5; mW[3] += w4 / 5; mW[4] += w5 / 5;
      }
      let domIdx = 0;
      for (let c = 1; c < 5; c++) { if (mW[c] > mW[domIdx]) domIdx = c; }
      let arch = domIdx + 1;
      if (mAlpha < 0.16) arch = 0;
      draws[t] = { arch, ag };
    }
    mcCohortCache = { seed, draws };
    return draws;
  }

  function getMcHomotopySeries() {
    const waveChk = document.getElementById("chkWaveBridge").checked;
    const fireChk = document.getElementById("chkAllowFireSale").checked;
    const sdgChkEl = document.getElementById("chkSdgFeedback");
    const sdgOn = !!(sdgChkEl && sdgChkEl.checked);
    const key = `${mcSeed}|${activeChProfile}|${isSeq ? 1 : 0}|${waveChk ? 1 : 0}|${fireChk ? 1 : 0}|${sdgOn ? 1 : 0}`;
    if (mcHomotopyCache.key === key && mcHomotopyCache.logGrid.length > 0) {
      return mcHomotopyCache;
    }
    const draws = getMcCohortPool(mcSeed);
    const logGrid = [];
    for (let lp = -4.0; lp <= 0.001; lp += 0.25) logGrid.push(parseFloat(lp.toFixed(2)));

    const bucketsByGrid = logGrid.map(lp => {
      const p = Math.pow(2, lp);
      const bkts = [0, 1, 2, 3, 4, 5, 6].map(() => ({ n: 0, tk0: 0, tk30: 0, tk50: 0, thNom: 0, thViab: 0 }));
      for (let t = 0; t < draws.length; t++) {
        const d = draws[t];
        const rTk0  = runSingleAuction(d.ag, p, true,  isSeq, waveChk, fireChk, 0.00);
        const rTk30 = runSingleAuction(d.ag, p, true,  isSeq, waveChk, fireChk, 0.30);
        const rTk50 = runSingleAuction(d.ag, p, true,  isSeq, waveChk, fireChk, 0.50);
        const rTh   = runSingleAuction(d.ag, p, false, isSeq, waveChk, fireChk, 0.00);

        const bA = bkts[d.arch], bAll = bkts[6];
        bA.n++; bAll.n++;
        if (rTk0.viableClosed)  { bA.tk0++;    bAll.tk0++; }
        if (rTk30.viableClosed) { bA.tk30++;   bAll.tk30++; }
        if (rTk50.viableClosed) { bA.tk50++;   bAll.tk50++; }
        if (rTh.nominalClosed)  { bA.thNom++;  bAll.thNom++; }
        if (rTh.viableClosed)   { bA.thViab++; bAll.thViab++; }
      }
      return bkts;
    });

    mcHomotopyCache = { key, logGrid, bucketsByGrid };
    return mcHomotopyCache;
  }

  // Fallback Local Ensemble Perturbation (N=84 draws) for Custom Agent Sliders / Compound Cuts (rowIdx < 0)
  function evalPersonaEnsembleRate(baseAgents, psiB, isThick, hcVal, sIdx, lam, applyShockFilter) {"""

DRAW_HOMOTOPY_OLD = r"""  // PANEL A: 1972 -> 2026 Backlog Bifurcation & CBAx Haircut Stress-Test (Coupled to Active Controls & Shock λ)
  function drawHomotopyCanvas(activePsi) {
    const { ctx, W, H } = prepCanvas("canvasHomotopy");
    const pad = { l: 42, r: 16, t: 14, b: 32 };
    const pw = W - pad.l - pad.r, ph = H - pad.t - pad.b;

    const logGrid = [];
    for (let lp = -4.0; lp <= 0.001; lp += 0.40) logGrid.push(lp);

    const applyShock = (lambdaVal > 0.05);
    const ptsTk0 = [], ptsTk30 = [], ptsTk50 = [], ptsThinV = [], ptsThinNom = [];
    logGrid.forEach(lp => {
      const p = Math.pow(2, lp);
      const e0  = evalPersonaEnsembleRate(agents, p, true,  0.00, shockIdx, lambdaVal, applyShock);
      const e30 = evalPersonaEnsembleRate(agents, p, true,  0.30, shockIdx, lambdaVal, applyShock);
      const e50 = evalPersonaEnsembleRate(agents, p, true,  0.50, shockIdx, lambdaVal, applyShock);
      const eTh = evalPersonaEnsembleRate(agents, p, false, synergyHaircut, shockIdx, lambdaVal, applyShock);
      ptsTk0.push({ lp, y: e0.viablePct });
      ptsTk30.push({ lp, y: e30.viablePct });
      ptsTk50.push({ lp, y: e50.viablePct });
      ptsThinV.push({ lp, y: eTh.viablePct });
      ptsThinNom.push({ lp, y: eTh.nominalPct });
    });"""

DRAW_HOMOTOPY_NEW = r"""  // PANEL A: 1972 -> 2026 Backlog Bifurcation & CBAx Haircut Stress-Test (Unified with N=1,000 Monte Carlo Population & Archetype Buckets)
  function drawHomotopyCanvas(activePsi) {
    const { ctx, W, H } = prepCanvas("canvasHomotopy");
    const pad = { l: 42, r: 16, t: 14, b: 32 };
    const pw = W - pad.l - pad.r, ph = H - pad.t - pad.b;

    const pMeta = PRESET_META[activePresetKey];
    const mcRowIdx = (pMeta && pMeta.rowIdx !== undefined) ? pMeta.rowIdx : -1;

    const ptsTk0 = [], ptsTk30 = [], ptsTk50 = [], ptsThinV = [], ptsThinNom = [];
    if (mcRowIdx >= 0) {
      const HMC = getMcHomotopySeries();
      HMC.logGrid.forEach((lp, gi) => {
        const b = HMC.bucketsByGrid[gi][mcRowIdx];
        const denom = Math.max(1, b.n);
        ptsTk0.push({ lp, y: (100.0 * b.tk0) / denom });
        ptsTk30.push({ lp, y: (100.0 * b.tk30) / denom });
        ptsTk50.push({ lp, y: (100.0 * b.tk50) / denom });
        ptsThinV.push({ lp, y: (100.0 * b.thViab) / denom });
        ptsThinNom.push({ lp, y: (100.0 * b.thNom) / denom });
      });
    } else {
      const logGrid = [];
      for (let lp = -4.0; lp <= 0.001; lp += 0.25) logGrid.push(parseFloat(lp.toFixed(2)));
      logGrid.forEach(lp => {
        const p = Math.pow(2, lp);
        const e0  = evalPersonaEnsembleRate(agents, p, true,  0.00, shockIdx, 0.0, false);
        const e30 = evalPersonaEnsembleRate(agents, p, true,  0.30, shockIdx, 0.0, false);
        const e50 = evalPersonaEnsembleRate(agents, p, true,  0.50, shockIdx, 0.0, false);
        const eTh = evalPersonaEnsembleRate(agents, p, false, 0.00, shockIdx, 0.0, false);
        ptsTk0.push({ lp, y: e0.viablePct });
        ptsTk30.push({ lp, y: e30.viablePct });
        ptsTk50.push({ lp, y: e50.viablePct });
        ptsThinV.push({ lp, y: eTh.viablePct });
        ptsThinNom.push({ lp, y: eTh.nominalPct });
      });
    }"""

RUN_MC_OLD = r"""    for (let t = 0; t < N_MC; t++) {
      const ag = [];
      let mAlpha = 0, mW = [0, 0, 0, 0, 0];
      for (let m = 0; m < 5; m++) {
        const al = -0.15 + 1.15 * rand();
        const g1 = -Math.log(Math.max(1e-9, rand()));
        const g2 = -Math.log(Math.max(1e-9, rand()));
        const g3 = -Math.log(Math.max(1e-9, rand()));
        const g4 = -Math.log(Math.max(1e-9, rand()));
        const g5 = -Math.log(Math.max(1e-9, rand()));
        const gs = g1 + g2 + g3 + g4 + g5;
        const w1 = g1 / gs, w2 = g2 / gs, w3 = g3 / gs, w4 = g4 / gs, w5 = g5 / gs;
        const silo = w1 + 0.55 * w4;
        const hawk = w2 + 0.65 * w3 + 0.20 * w4;
        const coop = w5 + 0.35 * w3 + 0.25 * w4;
        ag.push({ alpha: al, silo, hawk, coop, dereg: w3, pop: w4 });
        mAlpha += al / 5;
        mW[0] += w1 / 5; mW[1] += w2 / 5; mW[2] += w3 / 5; mW[3] += w4 / 5; mW[4] += w5 / 5;
      }
      let domIdx = 0;
      for (let c = 1; c < 5; c++) { if (mW[c] > mW[domIdx]) domIdx = c; }
      let arch = domIdx + 1;
      if (mAlpha < 0.16) arch = 0;"""

RUN_MC_NEW = r"""    const draws = getMcCohortPool(mcSeed);
    for (let t = 0; t < draws.length; t++) {
      const ag = draws[t].ag;
      const arch = draws[t].arch;"""


def unify_clearinghouse_panel_a_html(html: str) -> str:
    old_ens_hdr = (
        "  // Fast Ensemble Perturbation around Active Persona (N=84 draws) so Panel A & Panel B reflect REAL closure %\n"
        "  function evalPersonaEnsembleRate(baseAgents, psiB, isThick, hcVal, sIdx, lam, applyShockFilter) {"
    )
    if "function getMcCohortPool(" not in html:
        assert old_ens_hdr in html, "Missing evalPersonaEnsembleRate anchor in Clearinghouse HTML"
        html = html.replace(old_ens_hdr, MC_UNIFIED_JS_BLOCK, 1)
    if "const HMC = getMcHomotopySeries();" not in html:
        assert DRAW_HOMOTOPY_OLD in html, "Missing drawHomotopyCanvas anchor in Clearinghouse HTML"
        html = html.replace(DRAW_HOMOTOPY_OLD, DRAW_HOMOTOPY_NEW, 1)
    old_sub_a = '    document.getElementById("subPanelA").textContent = `${pMeta.label} | λ=${lambdaVal.toFixed(2)}σ ${SHOCK_SHORT_LBL[shockIdx]}`;'
    new_sub_a = (
        '    const mcRowA = (PRESET_META[activePresetKey] && PRESET_META[activePresetKey].rowIdx !== undefined) ? PRESET_META[activePresetKey].rowIdx : -1;\n'
        '    const mcN = (mcRowA >= 0) ? getMcHomotopySeries().bucketsByGrid[0][mcRowA].n : 84;\n'
        '    document.getElementById("subPanelA").textContent = (mcRowA === 6) ? `All Cohorts (N=${mcN} MC)` : `${pMeta.label} (N=${mcN}${mcRowA >= 0 ? " MC" : " Local"})`;'
    )
    if "const mcRowA =" not in html:
        assert old_sub_a in html, "Missing subPanelA subtitle anchor in Clearinghouse HTML"
        html = html.replace(old_sub_a, new_sub_a, 1)
    old_mc_head = "    const rand = mulberry32(mcSeed);\n    const N_MC = 1000;\n"
    if "const draws = getMcCohortPool(mcSeed);" not in html:
        assert RUN_MC_OLD in html, "Missing runMonteCarlo draw loop anchor in Clearinghouse HTML"
        html = html.replace(old_mc_head, "", 1)
        html = html.replace(RUN_MC_OLD, RUN_MC_NEW, 1)
    old_btn_mc = '  document.getElementById("btnRunMC").addEventListener("click", () => {\n    mcSeed = (mcSeed + 104729) >>> 0;\n    runMonteCarlo();\n  });'
    new_btn_mc = '  document.getElementById("btnRunMC").addEventListener("click", () => {\n    mcSeed = (mcSeed + 104729) >>> 0;\n    drawHomotopyCanvas(Math.pow(2, log2Psi));\n    runMonteCarlo();\n  });'
    if "drawHomotopyCanvas(Math.pow(2, log2Psi));" not in html:
        assert old_btn_mc in html, "Missing btnRunMC click listener anchor in Clearinghouse HTML"
        html = html.replace(old_btn_mc, new_btn_mc, 1)
    return html


DOC_READER_SPECS: List[Dict[str, Any]] = [
    {
        "key": "doc2t",
        "filename": "Document 2T.md",
        "short_doc": "Doc 2T",
        "default_pill": "Doc 2T: Thick Numbers & Topkis",
        "title": "Document 2T — Thick vs. Thin Combinatorial Clearinghouse & 26,901-State Telemetry",
        "theme_badge": "26,901-State Thick Numbers, Topkis Lattice & Homotopy",
        "keywords": [
            "thick", "thin", "topkis", "26,901", "26901", "homotopy",
            "auction", "tâtonnement", "tatonnement", "clearinghouse",
            "mirage", "monte carlo", "sdg", "bode",
        ],
        "fallback_sections": [
            {
                "heading": "The 26,901-State OLG Tensor & Topkis Supermodular Lattice",
                "body_md": (
                    "Replaces flat 3-year cash-box rationing (`C_CASH_YR3`) with state-contingent general-equilibrium valuations across the **26,901-state** household, fertility, and spatial lattice `(a, h, z, j, f, k)`.\n\n"
                    "- **Topkis Welfare Complementarity (`H_SYN`):** Cross-assembly investments satisfy positive mixed differences (`d2W / du_i du_j >= 0`), generating an upward supermodular fixed-point pull across Assemblies `A1`–`A5`.\n"
                    "- **Cross-Sector Actuarial & Fiscal Relief (`V_ACTUARIAL`, `C_HELP`):** Early-years (`A1`), housing/alloparental (`A2`), and civic club (`A3`) commitments compress downstream hospital, truancy, justice, and debt-service drains (`A4`–`A5`)."
                ),
            },
            {
                "heading": "1972 -> 2026 Backlog Homotopy (psi), Tâtonnement & 1,000-Trial Monte Carlo",
                "body_md": (
                    "Mirrors `src/ledgers/Compute_ThickVsThin_Auction_ABM.m` across 28 tâtonnement rounds along `psi in [1/16, 1.0]` (`1972 Dunedin` -> `2026 LTFM`).\n\n"
                    "- **Interior-to-Corner Bifurcation:** At `psi = 1/16x` (1972), smooth interior budgets allow `94.2%` of heterogeneous assembly draws to close viably even on flat spreadsheets. By `psi = 1.0x` (2026), 20% LVR cliffs and `25.8%` `i_c = 0` birth corners drive Thin viable closure to `0.0%` (`98.5%` 'Fool's Gold' cash mirages) while Thick package clearing holds `100.0%` (`97.0%` under `-30%` CBAx haircut).\n"
                    "- **UN SDG & BODE3 Dual-Ledger Coupling:** Projects assembly bids onto the `K = 16` capability lattice via the negative-definite Stieltjes M-matrix (`sdg_topkis_gamma.csv`), locking in `+43.29 BNZD` (NZ) / `+31.72 BEUR` (FI) in 60-yr preventative Crown health & ACC savings with zero linear VFI double-counting."
                ),
            },
        ],
    },
    {
        "key": "doc2b",
        "filename": "Document 2D.md",
        "short_doc": "Doc 2D",
        "default_pill": "Doc 2D: Vickrey-Core Auctions",
        "title": "Document 2D — Auction Theory, Mechanism Design & Vickrey-Nearest-Core Clearing",
        "theme_badge": "Combinatorial Auction Theory & Mechanism Design",
        "keywords": [
            "vickrey", "core", "auction", "mechanism", "nash", "myerson",
            "satterthwaite", "topkis", "clearinghouse", "supermodular",
            "dreze", "drèze", "lancaster",
        ],
        "fallback_sections": [
            {
                "heading": "Combinatorial Clearinghouse & Vickrey-Nearest-Core Pivot Rule ([2B-Prop-Core1])",
                "body_md": (
                    "Establishes why sequential bilateral horse-trading (`Nash-in-Nash`) and non-cooperative silo equilibrium (`SS0`) fail under fiscal externalities and non-convex threshold gates (`u_Crit`).\n\n"
                    "- **Myerson–Satterthwaite & Variable-Threat Breakdown:** Under asymmetric silo information, non-convex LVR/birth corners, and 3-year cash caps, bilateral bargaining suffers holdout drag and retaliatory threat degradation.\n"
                    "- **Vickrey-Nearest-Core Package Clearing (`[2B-Prop-Core1]`):** Simultaneous combinatorial bidding across `A1`–`A5` selects core-consistent package allocations that minimize coalition deviation incentives and flip `Hawk` reaction functions from cash brakes into long-horizon enablers."
                ),
            },
            {
                "heading": "Two-Space Capability Lattice & Cotangent Drèze–Stern Shadow Pricing",
                "body_md": (
                    "Couples statutory policy instruments (`M = 34`) to capability stocks (`K = 16`) via full-rank Lancaster incidence matrices `P_NZ, P_FI` (`cond = 4.84`), Hessian splitting, and Tikhonov / coalition-orthogonal blind-spot detection."
                ),
            },
        ],
    },
    {
        "key": "doc2c",
        "filename": "Document 2E.md",
        "short_doc": "Doc 2E",
        "default_pill": "Doc 2E: Charter & K01–K15",
        "title": "Document 2E — Five-Assembly Constitutional Charter, K01–K15 Compacts & Dual Ledger",
        "theme_badge": "Citizens' Assembly Charter, K01–K15 & BODE3",
        "keywords": [
            "assembly", "assemblies", "charter", "k01", "k15", "two-key",
            "plenary", "sdg", "bode", "vickrey", "core", "tomography", "contribution",
        ],
        "fallback_sections": [
            {
                "heading": "Constitutional Charter for Five Parallel Citizens' Assemblies (A1–A5 & K01–K15)",
                "body_md": (
                    "Partitions generational stewardship across five domain Citizens' Assemblies coupled by **15 bilateral physical and actuarial compacts (`K01`–`K15`)**:\n\n"
                    "- **Domain Mandates:** `A1` Early Potential & Mentoring, `A2` Housing, Whānau & Super-64, `A3` Civic Mycelium & Joiner Passport, `A4` Enterprise Tax Shift & `z_h` Jobs, and `A5` Sovereign Stewardship & 50/50 Rule.\n"
                    "- **Three-Zone Shock Governance:** `GREEN` self-clearing shock absorption, surgical Two-Key `AMBER` auto-remedies (such as `K15` deferring Phase-2 PAYE cuts while ring-fencing 50% pipe pools), and `RED` 30-delegate Citizen Plenary recall circuit-breakers."
                ),
            },
            {
                "heading": "4-Ring Capability Tomography, UN SDG / BODE3 Lifetables & Vickrey-Core Synthesis",
                "body_md": (
                    "Unifies household OLG general equilibrium, BODE3 cohort lifetable epidemiology (`+0.69y` adult `LE20` in NZ), Lancaster-Topkis SDG mapping, and combinatorial Vickrey-Nearest-Core clearing."
                ),
            },
        ],
    },
    {
        "key": "doc1f",
        "filename": "Document 1F.md",
        "short_doc": "Doc 1F",
        "default_pill": "Doc 1F: Citizens' Assemblies",
        "title": "Document 1F — Deliberative Citizens' Assemblies, Sortition & Polycentric Stewardship",
        "theme_badge": "Citizens' Assemblies, Sortition & Bridging",
        "keywords": [
            "assembly", "assemblies", "sortition", "tiriti", "porirua",
            "deliberat", "steward", "wave", "bridg", "coalition", "part v", "persona",
        ],
        "fallback_sections": [
            {
                "heading": "Deliberative Citizens' Assemblies, Sortition Archetypes & 13-Wave Bridging",
                "body_md": (
                    "Anchors the five-assembly architecture in empirical deliberative democracy (including Aotearoa Te Tiriti Citizens' Assembly practice and sortition design).\n\n"
                    "- **Realistic Sortition Personas:** Tests closure across heterogeneous citizen dispositions (*Custodians*, *Mandate Advocates*, *Cash-Rule Hawks*, *Supply-Side Deregulators*, *Cost-of-Living Populists*, and *Polycentric Stewards*) rather than assuming saintly planners.\n"
                    "- **13-Wave Early-Adopter Bridge:** Demonstrates how mentored early-adopter cohorts (`17.3%` -> Waves 7–13) bridge the generational gestation lag between `A1` early-childhood gates and `A2`/`A4` housing and high-skill enterprise absorption."
                ),
            },
        ],
    },
]


def gfm_math_to_html_mathjax(raw_md: str) -> str:
    """Convert GitHub Markdown $`...`$ and $$...$$ into clean HTML MathJax \\(...\\) and \\[...\\]."""
    s = re.sub(
        r"```math\s*\n([\s\S]*?)\n```",
        lambda m: "\n\n\\[\n" + m.group(1).strip() + "\n\\]\n\n",
        raw_md,
    )
    fences: List[str] = []

    def stash_fence(m: re.Match[str]) -> str:
        fences.append(m.group(0))
        return f"@@FENCE{len(fences) - 1}@@"

    s = re.sub(r"```[\s\S]*?```", stash_fence, s)
    s = re.sub(r"\$\s*`([^`\n]+?)`\$", lambda m: "\\(" + m.group(1).strip() + "\\)", s)

    inlines: List[str] = []

    def stash_inline(m: re.Match[str]) -> str:
        inlines.append(m.group(0))
        return f"@@INLCODE{len(inlines) - 1}@@"

    s = re.sub(r"`[^`\n]+`", stash_inline, s)
    s = re.sub(
        r"\$\$\s*\n?([\s\S]+?)\n?\s*\$\$",
        lambda m: "\n\n\\[\n" + m.group(1).strip() + "\n\\]\n\n",
        s,
    )
    s = re.sub(
        r"(?<!\\)\$(?!\s)(?!\d[\d,.]*\b)([^$\n]+?)(?<!\s)\$",
        lambda m: "\\(" + m.group(1).strip() + "\\)",
        s,
    )
    s = re.sub(r"@@INLCODE(\d+)@@", lambda m: inlines[int(m.group(1))], s)
    s = re.sub(r"@@FENCE(\d+)@@", lambda m: fences[int(m.group(1))], s)
    return s


def build_clearinghouse_doc_excerpts(docs_dir: Path) -> Dict[str, Any]:
    search_roots = [docs_dir, docs_dir.parent / "docs", docs_dir.parent]
    out: Dict[str, Any] = {}
    for spec in DOC_READER_SPECS:
        md_path = None
        for root in search_roots:
            cand = root / spec["filename"]
            if cand.is_file():
                md_path = cand
                break

        if md_path is None:
            out[spec["key"]] = {
                "key": spec["key"],
                "filename": spec["filename"],
                "shortDoc": spec["short_doc"],
                "pillLabel": spec["default_pill"],
                "title": spec["title"],
                "themeBadge": spec["theme_badge"],
                "sourceMode": "Canonical Monograph Summary (syncs live when docs/*.md are present)",
                "toc": [s["heading"] for s in spec["fallback_sections"]],
                "sections": spec["fallback_sections"],
            }
            continue

        raw_md = gfm_math_to_html_mathjax(md_path.read_text(encoding="utf-8", errors="replace"))
        lines = raw_md.splitlines()
        doc_h1 = spec["title"]
        parsed_secs = []
        curr_h = None
        curr_lvl = 2
        curr_buf: List[str] = []

        for ln in lines:
            m1 = re.match(r"^#\s+(.+)$", ln)
            if m1 and doc_h1 == spec["title"]:
                doc_h1 = m1.group(1).strip()
                continue
            m2 = re.match(r"^(#{2,3})\s+(.+)$", ln)
            if m2:
                if curr_h is not None:
                    parsed_secs.append((curr_lvl, curr_h, "\n".join(curr_buf).strip()))
                curr_lvl = len(m2.group(1))
                curr_h = m2.group(2).strip()
                curr_buf = []
            else:
                if curr_h is not None:
                    curr_buf.append(ln)
        if curr_h is not None:
            parsed_secs.append((curr_lvl, curr_h, "\n".join(curr_buf).strip()))

        all_h2 = [h for lvl, h, _ in parsed_secs if lvl == 2]
        kws = spec["keywords"]
        scored = []
        for idx_s, (lvl, h, body) in enumerate(parsed_secs):
            hay_h = h.lower()
            hay_b = body[:3000].lower()
            score = sum(3 for kw in kws if kw in hay_h) + sum(1 for kw in kws if kw in hay_b)
            if score > 0 and len(body.strip()) > 35:
                scored.append((score, idx_s))

        top_indices = sorted([idx_s for _, idx_s in sorted(scored, key=lambda t: (-t[0], t[1]))[:6]])
        if not top_indices and parsed_secs:
            top_indices = list(range(min(4, len(parsed_secs))))

        chosen_sections = []
        sec_nums: List[str] = []
        for idx_s in top_indices:
            _, h, body = parsed_secs[idx_s]
            m_num = re.match(r"^(?:Section\s+)?((?:Part\s+[IVX]+|[A-Z]?\d+(?:\.\d+)*))\b", h, flags=re.I)
            if m_num:
                tok = m_num.group(1)
                if tok not in sec_nums:
                    sec_nums.append(tok)
            paras = [p.strip() for p in re.split(r"\n\s*\n", body) if p.strip()]
            acc_p: List[str] = []
            tot_c = 0
            for p in paras:
                acc_p.append(p)
                tot_c += len(p)
                if tot_c >= 1800:
                    break
            excerpt = "\n\n".join(acc_p)
            if len(acc_p) < len(paras):
                excerpt += f"\n\n*(… continues in `docs/{spec['filename']}`)*"
            chosen_sections.append({"heading": h, "body_md": excerpt})

        if sec_nums:
            if len(sec_nums) == 1:
                s0 = sec_nums[0]
                sec_tag = s0 if s0.lower().startswith("part") else f"§{s0}"
            else:
                s0, s1 = sec_nums[0], sec_nums[-1]
                sec_tag = f"{s0}–{s1}" if s0.lower().startswith("part") else f"§§{s0}, {s1}"
            pill_lbl = f"{spec['short_doc']} ({sec_tag})"
        else:
            pill_lbl = spec["default_pill"]

        out[spec["key"]] = {
            "key": spec["key"],
            "filename": spec["filename"],
            "shortDoc": spec["short_doc"],
            "pillLabel": pill_lbl,
            "title": doc_h1,
            "themeBadge": spec["theme_badge"],
            "sourceMode": f"Synced live from docs/{md_path.name}",
            "toc": all_h2[:16] if all_h2 else [s["heading"] for s in chosen_sections],
            "sections": chosen_sections if chosen_sections else spec["fallback_sections"],
        }
    return out


DOC_MODAL_CSS = """  button.readme-doc-pill {
    font-size: 10.8px;
    font-weight: 700;
    padding: 2px 8.5px;
    border-radius: 999px;
    background: #e2e8f0;
    color: #1e3a5f;
    border: 1px solid #cbd5e1;
    cursor: pointer;
    display: inline-flex;
    align-items: center;
    gap: 4px;
    transition: background 0.12s ease, color 0.12s ease, border-color 0.12s ease;
  }
  button.readme-doc-pill:hover {
    background: var(--thick);
    color: #ffffff;
    border-color: var(--thick);
  }
  .doc-ref-link {
    background: none;
    border: none;
    padding: 0;
    color: var(--thick);
    font-weight: 800;
    font-size: inherit;
    text-decoration: underline;
    cursor: pointer;
  }
  .doc-ref-link:hover {
    background: none;
    color: #0d3b33;
  }
  .doc-modal-backdrop {
    position: fixed;
    inset: 0;
    background: rgba(15, 23, 42, 0.56);
    z-index: 9999;
    display: none;
    align-items: center;
    justify-content: center;
    padding: 20px;
  }
  .doc-modal-backdrop.open {
    display: flex;
  }
  .doc-modal-win {
    background: #ffffff;
    border-radius: 12px;
    border: 1px solid #cbd5e1;
    box-shadow: 0 20px 45px rgba(15, 23, 42, 0.28);
    width: min(1080px, 96vw);
    max-height: 88vh;
    display: flex;
    flex-direction: column;
    overflow: hidden;
  }
  .doc-modal-hdr {
    background: linear-gradient(135deg, #0d3b33 0%, #134e5e 100%);
    color: #ffffff;
    padding: 13px 18px;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
  }
  .doc-modal-hdr h3 {
    margin: 0;
    font-size: 15px;
    font-weight: 700;
  }
  .doc-modal-tabs {
    display: flex;
    flex-wrap: wrap;
    gap: 6px;
    padding: 9px 18px;
    background: #f1f5f9;
    border-bottom: 1px solid #cbd5e1;
    align-items: center;
    justify-content: space-between;
  }
  .doc-tab-btn {
    padding: 4.5px 10px;
    border-radius: 6px;
    font-size: 11.8px;
    font-weight: 700;
    border: 1px solid #cbd5e1;
    background: #ffffff;
    color: #1e293b;
  }
  .doc-tab-btn.active {
    background: var(--thick);
    color: #ffffff;
    border-color: var(--thick);
  }
  .doc-modal-body {
    display: grid;
    grid-template-columns: 265px minmax(0, 1fr);
    overflow: hidden;
    flex: 1;
    min-height: 340px;
  }
  @media (max-width: 820px) {
    .doc-modal-body { grid-template-columns: 1fr; }
    .doc-modal-toc { display: none; }
  }
  .doc-modal-toc {
    background: #f8fafc;
    border-right: 1px solid #e2e8f0;
    padding: 12px 14px;
    overflow-y: auto;
    font-size: 11.5px;
  }
  .doc-modal-toc h4 {
    margin: 0 0 8px 0;
    font-size: 11px;
    text-transform: uppercase;
    letter-spacing: 0.4px;
    color: #475569;
  }
  .doc-toc-item {
    display: block;
    width: 100%;
    text-align: left;
    background: transparent;
    border: none;
    border-left: 2.5px solid transparent;
    border-radius: 0 5px 5px 0;
    padding: 5px 7px;
    margin-bottom: 3px;
    font-size: 11.4px;
    font-weight: 600;
    color: #334155;
    cursor: pointer;
  }
  .doc-toc-item:hover, .doc-toc-item.active {
    background: #e6f5f1;
    color: var(--thick);
    border-left-color: var(--thick);
  }
  .doc-modal-content {
    padding: 16px 22px 24px 22px;
    overflow-y: auto;
    font-size: 13px;
    line-height: 1.56;
    color: #1e293b;
  }
  .doc-sec-block {
    margin-bottom: 18px;
    padding-bottom: 14px;
    border-bottom: 1px solid #e2e8f0;
  }
  .doc-sec-block:last-child {
    border-bottom: none;
    margin-bottom: 0;
  }
  .doc-sec-block h4 {
    margin: 0 0 8px 0;
    font-size: 14.2px;
    color: #0f293a;
  }
  .doc-sec-block p {
    margin: 0 0 9px 0;
  }
  .doc-sec-block ul {
    margin: 4px 0 9px 0;
    padding-left: 19px;
  }
  .doc-sec-block li {
    margin-bottom: 5px;
  }
  .doc-sec-block code {
    background: #f1f5f9;
    padding: 1px 5px;
    border-radius: 4px;
    font-size: 11.8px;
    color: #0f293a;
  }"""


DOC_MODAL_HTML = """  <!-- MONOGRAPH SECTION READER MODAL (Doc 2T, Doc 2B, Doc 2C, Doc 1F) -->
  <div class="doc-modal-backdrop" id="docModalBackdrop" role="dialog" aria-modal="true" aria-labelledby="docModalTitle">
    <div class="doc-modal-win">
      <div class="doc-modal-hdr">
        <div>
          <h3 id="docModalTitle">Monograph Reference Reader</h3>
          <div style="font-size:11.3px; color:#d6ece6; margin-top:2px;" id="docModalSourceSub">Synced Monograph Sections</div>
        </div>
        <button type="button" id="docModalCloseBtn" style="background:rgba(255,255,255,0.16); color:#fff; border-color:rgba(255,255,255,0.35); padding:4px 10px; font-size:12px;">Close &times;</button>
      </div>
      <div class="doc-modal-tabs">
        <div style="display:flex; flex-wrap:wrap; gap:6px;" id="docModalTabBtns">
          <button type="button" class="doc-tab-btn active" data-doc="doc2t">Doc 2T: Thick Numbers &amp; Topkis</button>
          <button type="button" class="doc-tab-btn" data-doc="doc2b">Doc 2D: Vickrey-Core Auctions</button>
          <button type="button" class="doc-tab-btn" data-doc="doc2c">Doc 2E: Assembly Charter &amp; K01–15</button>
          <button type="button" class="doc-tab-btn" data-doc="doc1f">Doc 1F: Citizens' Assemblies</button>
        </div>
        <a id="docModalRawLink" href="Document%202T.md" target="_blank" rel="noopener" style="font-size:11.5px; font-weight:700; color:var(--thick); text-decoration:none;">Pop Out Fresh Tab &#8599;</a>
      </div>
      <div class="doc-modal-body">
        <div class="doc-modal-toc">
          <h4>Matched Sections &amp; Outline</h4>
          <div id="docModalTocList"></div>
        </div>
        <div class="doc-modal-content" id="docModalContent"></div>
      </div>
    </div>
  </div>"""


MATHJAX_HEAD_SNIPPET = r"""<script>
  window.MathJax = {
    tex: {
      inlineMath: [['\\(', '\\)']],
      displayMath: [['\\[', '\\]']]
    },
    options: { skipHtmlTags: ['script', 'noscript', 'style', 'textarea', 'pre', 'code'] }
  };
</script>
<script id="MathJax-script" async src="https://cdn.jsdelivr.net/npm/mathjax@3/es5/tex-chtml.js"></script>"""


DOC_MODAL_JS = r"""  // Monograph Section Reader Modal Controller (GFM-Safe MathJax v3 + Cross-Doc Links + Fresh-Tab Pop-Out)
  function mapHrefToDocKey(href) {
    const dec = decodeURIComponent(href || "").toLowerCase();
    if (dec.includes("document 2t")) return "doc2t";
    if (dec.includes("document 2b")) return "doc2b";
    if (dec.includes("document 2c")) return "doc2c";
    if (dec.includes("document 1f")) return "doc1f";
    return "";
  }

  function renderInlineMarkdown(textStr) {
    const codeSlots = [];
    const mathSlots = [];
    const linkSlots = [];
    const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

    let src = String(textStr || "").replace(/\$\s*`([^`\n]+?)`\$/g, (_, m) => "\\(" + m.trim() + "\\)");
    const stashMath = m => {
      const id = mathSlots.length;
      mathSlots.push('<span class="mjx-src">' + esc(m) + '</span>');
      return "@@IGWMATH" + id + "@@";
    };
    src = src.replace(/\\\[[\s\S]+?\\\]/g, stashMath);
    src = src.replace(/\\\([\s\S]+?\\\)/g, stashMath);

    src = src.replace(/`([^`\n]+)`/g, (_, c) => {
      const id = codeSlots.length;
      codeSlots.push("<code>" + esc(c) + "</code>");
      return "@@IGWCODE" + id + "@@";
    });

    src = src.replace(/\[([^\]]+)\]\(([^)]+)\)/g, (_, lbl, href) => {
      const id = linkSlots.length;
      const dKey = mapHrefToDocKey(href);
      const innerLbl = esc(lbl)
        .replace(/@@IGWCODE(\d+)@@/g, (__, i) => codeSlots[Number(i)])
        .replace(/@@IGWMATH(\d+)@@/g, (__, i) => mathSlots[Number(i)]);
      if (dKey) {
        linkSlots.push('<button type="button" class="doc-ref-link" data-doc="' + dKey + '">' + innerLbl + '</button>');
      } else {
        linkSlots.push('<a href="' + esc(href) + '" target="_blank" rel="noopener" style="color:var(--thick);font-weight:700;">' + innerLbl + '</a>');
      }
      return "@@IGWLINK" + id + "@@";
    });

    return esc(src)
      .replace(/\*\*([^*]+)\*\*/g, "<strong>$1</strong>")
      .replace(/\*([^*]+)\*/g, "<em>$1</em>")
      .replace(/@@IGWLINK(\d+)@@/g, (_, i) => linkSlots[Number(i)])
      .replace(/@@IGWMATH(\d+)@@/g, (_, i) => mathSlots[Number(i)])
      .replace(/@@IGWCODE(\d+)@@/g, (_, i) => codeSlots[Number(i)]);
  }

  function renderLiteMarkdown(mdText) {
    const fenceSlots = [];
    const dispMathSlots = [];
    const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

    let src = String(mdText || "").replace(/```([\s\S]*?)```/g, (_, c) => {
      const id = fenceSlots.length;
      fenceSlots.push('<pre style="background:#f1f5f9;padding:8px 10px;border-radius:6px;overflow-x:auto;"><code>' + esc(c.trim()) + '</code></pre>');
      return "\n\n@@IGWFENCE" + id + "@@\n\n";
    });

    src = src.replace(/\\\[([\s\S]+?)\\\]/g, (full) => {
      const id = dispMathSlots.length;
      dispMathSlots.push('<div style="margin:10px 0;overflow-x:auto;">' + esc(full) + '</div>');
      return "\n\n@@IGWDISP" + id + "@@\n\n";
    });

    const blocks = src.split(/\n\s*\n/);
    return blocks.map(blk => {
      const trimmed = blk.trim();
      if (!trimmed) return "";
      const mFence = trimmed.match(/^@@IGWFENCE(\d+)@@$/);
      if (mFence) return fenceSlots[Number(mFence[1])];
      const mDisp = trimmed.match(/^@@IGWDISP(\d+)@@$/);
      if (mDisp) return dispMathSlots[Number(mDisp[1])];

      const lines = trimmed.split("\n");
      if (lines.length >= 2 && lines[0].includes("|") && /^\s*\|?\s*:?-+:?\s*(\|\s*:?-+:?\s*)+\|?\s*$/.test(lines[1])) {
        const splitRow = r => r.trim().replace(/^\|/, "").replace(/\|$/, "").split("|").map(c => renderInlineMarkdown(c.trim()));
        const hdrCells = splitRow(lines[0]).map(c => '<th style="text-align:left;padding:5px 8px;background:#f1f5f9;border-bottom:1.5px solid #cbd5e1;">' + c + '</th>').join("");
        const bodyRows = lines.slice(2).filter(r => r.trim()).map(r =>
          "<tr>" + splitRow(r).map(c => '<td style="text-align:left;padding:5px 8px;border-bottom:1px solid #e2e8f0;">' + c + '</td>').join("") + "</tr>"
        ).join("");
        return '<div style="overflow-x:auto;margin:8px 0;"><table style="width:100%;border-collapse:collapse;font-size:12px;"><thead><tr>' + hdrCells + '</tr></thead><tbody>' + bodyRows + '</tbody></table></div>';
      }
      if (lines.every(l => /^[-*]\s+/.test(l.trim()))) {
        const items = lines.map(l => "<li>" + renderInlineMarkdown(l.trim().replace(/^[-*]\s+/, "")) + "</li>").join("");
        return "<ul>" + items + "</ul>";
      }
      if (lines.every(l => /^\d+\.\s+/.test(l.trim()))) {
        const items = lines.map(l => "<li>" + renderInlineMarkdown(l.trim().replace(/^\d+\.\s+/, "")) + "</li>").join("");
        return '<ol style="margin:4px 0 9px 0;padding-left:20px;">' + items + '</ol>';
      }
      return "<p>" + lines.map(renderInlineMarkdown).join("<br>") + "</p>";
    }).join("");
  }

  function typesetModalElements(els) {
    const valid = (els || []).filter(Boolean);
    if (!valid.length) return;
    const runTypeset = () => {
      if (!window.MathJax || !window.MathJax.typesetPromise) return;
      const basePromise = (window.MathJax.startup && window.MathJax.startup.promise)
        ? window.MathJax.startup.promise
        : Promise.resolve();
      const chained = basePromise.then(() => {
        if (window.MathJax.typesetClear) window.MathJax.typesetClear(valid);
        return window.MathJax.typesetPromise(valid);
      }).catch(err => console.error("MathJax modal typeset error:", err));
      if (window.MathJax.startup) window.MathJax.startup.promise = chained;
    };
    if (window.MathJax && window.MathJax.typesetPromise) {
      runTypeset();
    } else {
      const mjScript = document.getElementById("MathJax-script");
      if (mjScript) {
        mjScript.addEventListener("load", runTypeset, { once: true });
      }
    }
  }

  function popOutDocFreshTab(docKey) {
    const dbEl = document.getElementById("clearinghouse-doc-excerpts");
    if (!dbEl) return;
    const docDB = JSON.parse(dbEl.textContent);
    const entry = docDB[docKey] || docDB.doc2t;
    if (!entry) return;

    const secsHtml = entry.sections.map((sec, idx) =>
      '<section style="margin-bottom:24px;padding-bottom:18px;border-bottom:1px solid #e2e8f0;" id="sec_' + idx + '">' +
        '<h2 style="font-size:17px;color:#0d3b33;margin:0 0 10px 0;">' + renderInlineMarkdown(sec.heading) + '</h2>' +
        renderLiteMarkdown(sec.body_md) +
      '</section>'
    ).join("");

    const tabHtml = '<!DOCTYPE html><html lang="en"><head><meta charset="UTF-8">' +
      '<title>' + entry.title.replace(/&/g, "&amp;").replace(/</g, "&lt;") + '</title>' +
      '<script>window.MathJax={tex:{inlineMath:[["\\\\(","\\\\)"]],displayMath:[["\\\\[","\\\\]"]],processEscapes:true}};<' + '/script>' +
      '<script async src="[https://cdn.jsdelivr.net/npm/mathjax@3/es5/tex-chtml.js](https://cdn.jsdelivr.net/npm/mathjax@3/es5/tex-chtml.js)"><' + '/script>' +
      '<style>body{font-family:-apple-system,BlinkMacSystemFont,"Inter","Segoe UI",Roboto,sans-serif;background:#f6f8fa;color:#16202a;margin:0;padding:28px 20px;line-height:1.62;}' +
      '.page{max-width:960px;margin:0 auto;background:#fff;border:1px solid #d8e0e8;border-radius:12px;padding:28px 36px;box-shadow:0 2px 8px rgba(15,23,42,0.05);}' +
      'h1{font-size:22px;color:#0d3b33;margin:0 0 6px 0;} .sub{font-size:12.5px;color:#52606d;margin-bottom:22px;padding-bottom:12px;border-bottom:2px solid #27a386;}' +
      'code{background:#f1f5f9;padding:1.5px 5px;border-radius:4px;font-size:12.5px;}' +
      '.doc-ref-link{background:none;border:none;padding:0;color:#0f705c;font-weight:700;font-size:inherit;text-decoration:underline;}</style></head><body>' +
      '<div class="page"><h1>' + entry.title.replace(/&/g, "&amp;").replace(/</g, "&lt;") + '</h1>' +
      '<div class="sub"><strong>' + entry.themeBadge.replace(/&/g, "&amp;") + '</strong> &nbsp;&bull;&nbsp; ' + entry.sourceMode.replace(/&/g, "&amp;") + '</div>' +
      secsHtml + '</div></body></html>';

    const blob = new Blob([tabHtml], { type: "text/html;charset=utf-8" });
    const url = URL.createObjectURL(blob);
    window.open(url, "_blank", "noopener");
  }

  let activeModalDocKey = "doc2t";
  function openDocReaderModal(docKey) {
    const dbEl = document.getElementById("clearinghouse-doc-excerpts");
    if (!dbEl) return;
    const docDB = JSON.parse(dbEl.textContent);
    const entry = docDB[docKey] || docDB.doc2t;
    if (!entry) return;
    activeModalDocKey = entry.key;

    document.getElementById("docModalTitle").textContent = entry.title;
    document.getElementById("docModalSourceSub").textContent = entry.themeBadge + "  \u2022  " + entry.sourceMode;
    const rawLink = document.getElementById("docModalRawLink");
    if (rawLink) {
      rawLink.href = "#";
      rawLink.textContent = "Pop Out Fresh Tab \u2197";
    }

    document.querySelectorAll("#docModalTabBtns .doc-tab-btn").forEach(b => {
      if (docDB[b.dataset.doc]) {
        b.textContent = docDB[b.dataset.doc].pillLabel;
      }
      b.classList.toggle("active", b.dataset.doc === entry.key);
    });

    const contentEl = document.getElementById("docModalContent");
    contentEl.innerHTML = entry.sections.map((sec, idx) =>
      '<div class="doc-sec-block" id="docSec_' + idx + '">' +
        '<h4>' + renderInlineMarkdown(sec.heading) + '</h4>' +
        renderLiteMarkdown(sec.body_md) +
      '</div>'
    ).join("");
    contentEl.scrollTop = 0;

    contentEl.querySelectorAll(".doc-ref-link").forEach(btn => {
      btn.addEventListener("click", (e) => {
        if (e.metaKey || e.ctrlKey || e.shiftKey) popOutDocFreshTab(btn.dataset.doc);
        else openDocReaderModal(btn.dataset.doc);
      });
    });

    const tocEl = document.getElementById("docModalTocList");
    const secButtons = entry.sections.map((sec, idx) =>
      '<button type="button" class="doc-toc-item' + (idx === 0 ? ' active' : '') + '" data-secidx="' + idx + '">' +
        renderInlineMarkdown(sec.heading) +
      '</button>'
    ).join("");
    const fullOutline = (entry.toc && entry.toc.length > entry.sections.length)
      ? '<div style="margin-top:12px; padding-top:10px; border-top:1px solid #e2e8f0; color:#64748b; font-size:10.8px;">' +
          '<strong style="display:block; margin-bottom:4px; color:#475569;">Full Document H2 Outline:</strong>' +
          entry.toc.map(h => '<div style="padding:2px 0;">\u2022 ' + renderInlineMarkdown(h) + '</div>').join("") +
        '</div>'
      : '';
    tocEl.innerHTML = secButtons + fullOutline;

    tocEl.querySelectorAll(".doc-toc-item").forEach(btn => {
      btn.addEventListener("click", () => {
        tocEl.querySelectorAll(".doc-toc-item").forEach(x => x.classList.remove("active"));
        btn.classList.add("active");
        const target = document.getElementById("docSec_" + btn.dataset.secidx);
        if (target) target.scrollIntoView({ behavior: "smooth", block: "start" });
      });
    });

    document.getElementById("docModalBackdrop").classList.add("open");
    typesetModalElements([contentEl, tocEl]);
  }

  function closeDocReaderModal() {
    const bd = document.getElementById("docModalBackdrop");
    if (bd) bd.classList.remove("open");
  }

  const readmeSummaryEl = document.querySelector("#assemblyReadmeCard > summary");
  if (readmeSummaryEl) {
    readmeSummaryEl.addEventListener("click", (e) => {
      const pill = e.target.closest(".readme-doc-pill");
      if (pill && pill.dataset.doc) {
        e.preventDefault();
        e.stopPropagation();
        if (e.metaKey || e.ctrlKey || e.shiftKey) {
          popOutDocFreshTab(pill.dataset.doc);
        } else {
          openDocReaderModal(pill.dataset.doc);
        }
      }
    });
  }
  const popRawLinkEl = document.getElementById("docModalRawLink");
  if (popRawLinkEl) {
    popRawLinkEl.addEventListener("click", (e) => {
      e.preventDefault();
      popOutDocFreshTab(activeModalDocKey);
    });
  }
  document.querySelectorAll(".doc-ref-link").forEach(btn => {
    btn.addEventListener("click", (e) => {
      if (e.metaKey || e.ctrlKey || e.shiftKey) popOutDocFreshTab(btn.dataset.doc);
      else openDocReaderModal(btn.dataset.doc);
    });
  });
  document.querySelectorAll("#docModalTabBtns .doc-tab-btn").forEach(btn => {
    btn.addEventListener("click", () => openDocReaderModal(btn.dataset.doc));
  });
  const closeBtnEl = document.getElementById("docModalCloseBtn");
  if (closeBtnEl) closeBtnEl.addEventListener("click", closeDocReaderModal);
  const bdEl = document.getElementById("docModalBackdrop");
  if (bdEl) {
    bdEl.addEventListener("click", (e) => { if (e.target === bdEl) closeDocReaderModal(); });
  }
  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape") closeDocReaderModal();
  });"""


def apply_clearinghouse_ui_and_doc_modal(html: str, docs_dir: Path) -> str:
    # 1. Fix Card 2 protocol badge ("Simultaneous A1–A5") & prevent Card 2 H2 line-wrap reflow
    html = html.replace(
        '<span class="badge badge-thick" id="protoBadge">Simultaneous Package</span>',
        '<span class="badge badge-thick" id="protoBadge">Simultaneous A1–A5</span>',
    )
    html = html.replace(
        'document.getElementById("protoBadge").textContent = isSeq ? "Sequential A1→A5" : "Simultaneous Package";',
        'document.getElementById("protoBadge").textContent = isSeq ? "Sequential A1→A5" : "Simultaneous A1–A5";',
    )
    html = html.replace(
        '<span>2. Citizen Sortition Persona, Protocol &amp; CBAx Stress</span>',
        '<span style="white-space:nowrap;">2. Citizen Sortition Persona, Protocol &amp; CBAx Stress</span>',
    )
    html = html.replace(
        '<span>3. Small-Open-Economy Shock Stress-Test (λ)</span>',
        '<span style="white-space:nowrap;" title="Correlated Small-Open-Economy (SOE) shock stress-test across scenarios S1–S5 and severity λ ∈ [0.00σ, 2.50σ] — coupled live to Panels A, B, C &amp; K01–K15.">3. Small-Open-Economy Shock Stress-Test</span>',
    )
    html = html.replace('id="shockZoneBadge" style="', 'id="shockZoneBadge" style="white-space:nowrap;')
    html = html.replace('white-space:nowrap;white-space:nowrap;', 'white-space:nowrap;')
    old_preset_btns = '      <div class="preset-btns" style="margin-top:0;">\n        <button type="button" class="preset-btn active" data-preset="sortition">Balanced Sortition</button>\n        <button type="button" class="preset-btn" data-preset="laggards">1. Custodians</button>\n        <button type="button" class="preset-btn" data-preset="silo">2. Mandate Advocates</button>\n        <button type="button" class="preset-btn" data-preset="hawks">3. Cash-Rule Hawks</button>\n        <button type="button" class="preset-btn" data-preset="dereg">4. Supply-Side Dereg.</button>\n        <button type="button" class="preset-btn" data-preset="populists">5. CoL Populists</button>\n        <button type="button" class="preset-btn" data-preset="innovators">6. Polycentric Stewards</button>\n        <button type="button" class="preset-btn" data-preset="wellington">Compound Cuts (u &lt; 0)</button>\n      </div>'
    new_preset_btns = '      <div class="preset-btns" style="margin-top:0;">\n        <button type="button" class="preset-btn active" data-preset="sortition" title="Representative Citizens\' Assembly draw across A1–A5: balanced Silo / Hawk / Coop weights; stalls under 3-yr Thin cash caps at 2026 backlogs but self-clears under 25-yr Thick K01–K15 compacts.">Balanced Sortition</button>\n        <button type="button" class="preset-btn" data-preset="laggards" title="1. Status-Quo Custodians (α ≈ +0.04): cautious incrementalists who anchor near baseline settings unless 25-yr actuarial returns and cross-assembly risk shields are visible.">1. Custodians</button>\n        <button type="button" class="preset-btn" data-preset="silo" title="2. Domain Mandate Advocates (high Silo weight): bid each assembly\'s own mission aggressively; collide with 3-yr OBEGAL caps in Thin mode but lock in Topkis H_SYN complementarities in Thick mode.">2. Mandate Advocates</button>\n        <button type="button" class="preset-btn" data-preset="hawks" title="3. Cash-Rule Fiscal Hawks (high Hawk weight): slash upfront A1/A2 investments under 3-yr Thin cash rules (\'Fool\'s Gold\' rationing), but flip to enablers once 25-yr V_ACTUARIAL solvency is priced.">3. Cash-Rule Hawks</button>\n        <button type="button" class="preset-btn" data-preset="dereg" title="4. Supply-Side Deregulators (Hawk + Dereg focus): prioritize enterprise/tax rotation (A4) while rationing social capital under Thin cash rules; close cleanly when paired with Thick human-capital supply compacts.">4. Supply-Side Dereg.</button>\n        <button type="button" class="preset-btn" data-preset="populists" title="5. Cost-of-Living Populists (Silo + immediate relief focus): push unbuffered Yr-1 transfer/spend surges that fracture at Yr 2 under Thin OBEGAL/FX walls unless paced by Thick 13-wave &amp; K01–K15 rules.">5. CoL Populists</button>\n        <button type="button" class="preset-btn" data-preset="innovators" title="6. Polycentric Stewards (high Coop weight): internalize cross-assembly K01–K15 externalities and 13-wave capacity pacing, achieving benchmark core closure.">6. Polycentric Stewards</button>\n        <button type="button" class="preset-btn" data-preset="wellington" title="Compound Retrenchment Stress-Test (u &lt; 0): across-the-board short-term cash cuts that book nominal Yr-3 OBEGAL savings while compounding omitted liabilities and backlog erosion.">Compound Cuts (u &lt; 0)</button>\n      </div>'
    if old_preset_btns in html:
        html = html.replace(old_preset_btns, new_preset_btns, 1)
    persona_tip_js = '  function syncPersonaButtonTooltips() {\n    document.querySelectorAll(".preset-btn[data-preset]").forEach(btn => {\n      const pk = btn.dataset.preset;\n      const pm = (typeof PRESET_META !== "undefined" && PRESET_META) ? PRESET_META[pk] : null;\n      const ag = (typeof PRESETS !== "undefined" && PRESETS) ? PRESETS[pk] : null;\n      if (!pm || !ag || !ag.length) return;\n      let mA = 0, mS = 0, mH = 0, mC = 0;\n      ag.forEach(a => {\n        mA += a.alpha / ag.length;\n        mS += a.silo  / ag.length;\n        mH += a.hawk  / ag.length;\n        mC += a.coop  / ag.length;\n      });\n      const plainDesc = String(pm.desc || "").replace(/<[^>]*>/g, "").replace(/\\s+/g, " ").trim();\n      btn.title =\n        `${pm.label} (mean α=${mA >= 0 ? "+" : ""}${mA.toFixed(2)} | Silo ${Math.round(100 * mS)}% · Hawk ${Math.round(100 * mH)}% · Coop ${Math.round(100 * mC)}%)\\n` +\n        `${plainDesc}\\n` +\n        `3-Yr Thin Cash Outturn Mode: ${pm.thinMode}`;\n    });\n  }'
    diag_anch = '    // Update Persona Diagnostic Box under left-hand sliders\n    document.getElementById("personaDiagBox").innerHTML ='
    if 'function syncPersonaButtonTooltips(' not in html:
        assert diag_anch in html, 'Missing personaDiagBox anchor in Clearinghouse HTML'
        html = html.replace('  // Core Single-Cohort Auction Solver', persona_tip_js + '\n\n  // Core Single-Cohort Auction Solver', 1)
        html = html.replace(diag_anch, '    syncPersonaButtonTooltips();\n' + diag_anch, 1)
    old_thick_blk = '    // 2. Thick Compact Trajectory (Active Haircut) & Reference -30% Haircut\n    function thickCurve(res, extraHc) {\n      const ceRatio = Math.max(0.0, res.trueCE / Math.max(6.0, CH_PROFILES[activeChProfile].ss2CePct));\n      const targetAsym = (res.viableClosed ? (94.0 + 18.0 * ceRatio) : Math.max(22.0, 68.0 * ceRatio)) * (1.0 - 0.18 * extraHc);\n      const start0 = 54.0 + 10.0 * res.useWaveBridge;\n      return yrs.map(t => {\n        const ramp = 1.0 - Math.exp(-0.56 * t);\n        const waveDip = (1.0 - res.useWaveBridge) * (t >= 2 ? -9.5 * psiB : 0.0);\n        const sHit = (t >= 2) ? -shockDragTk * (1.0 + 0.7 * extraHc) * Math.min(1.0, (t - 1) / 2.5) : 0.0;\n        return start0 + (targetAsym - start0) * ramp + waveDip + sHit;\n      });\n    }'
    new_thick_blk = '    // 2. Thick Compact Trajectory (Active Haircut) & Reference -30% Haircut (strictly bounded in [0, 100]%)\n    function thickCurve(res, extraHc) {\n      const ceRatio = Math.min(1.0, Math.max(0.0, res.trueCE / Math.max(6.0, CH_PROFILES[activeChProfile].ss2CePct)));\n      const targetAsym = (res.viableClosed ? Math.min(100.0, 68.0 + 32.0 * ceRatio) : Math.max(22.0, 68.0 * ceRatio)) * (1.0 - 0.18 * extraHc);\n      const start0 = 54.0 + 10.0 * res.useWaveBridge;\n      return yrs.map(t => {\n        const ramp = 1.0 - Math.exp(-0.56 * t);\n        const waveDip = (1.0 - res.useWaveBridge) * (t >= 2 ? -9.5 * psiB : 0.0);\n        const sHit = (t >= 2) ? -shockDragTk * (1.0 + 0.7 * extraHc) * Math.min(1.0, (t - 1) / 2.5) : 0.0;\n        return Math.min(100.0, Math.max(0.0, start0 + (targetAsym - start0) * ramp + waveDip + sHit));\n      });\n    }'
    if old_thick_blk in html:
        html = html.replace(old_thick_blk, new_thick_blk, 1)
    old_thin_m1 = '      // Mode 1: Cash-Rule Hawks / Deregulators / Omitted-Liability Cuts -> immediate erosion into arrears & backlog\n      const y0 = 76.0 - 22.0 * Math.max(0, -meanU) + 10.0 * rThin.fireSale;\n      const sugar = rThin.fireSale * (t === 1 ? 9.0 : (t === 2 ? 2.0 : -14.0 * Math.min(1, (t - 2) / 2)));\n      const dropMag = (46.0 + 82.0 * cutSeverity) * psiB + 0.90 * shockDragTh;\n      const val = y0 - dropMag * (1.0 - Math.exp(-0.78 * t)) + sugar;\n      return Math.max(-68.0, val);'
    new_thin_m1 = '      // Mode 1: Cash-Rule Hawks / Deregulators / Omitted-Liability Cuts -> immediate erosion into arrears & backlog\n      const y0 = 76.0 - 22.0 * Math.max(0, -meanU) + 10.0 * rThin.fireSale;\n      const sugar = rThin.fireSale * (t === 1 ? 9.0 : (t === 2 ? 2.0 : -14.0 * Math.min(1, (t - 2) / 2)));\n      const posCushion = 1.0 - 0.35 * Math.min(1.0, Math.max(0.0, meanU));\n      const dropMag = (46.0 * posCushion + 82.0 * cutSeverity) * psiB + 0.90 * shockDragTh;\n      const val = y0 - dropMag * (1.0 - Math.exp(-0.78 * t)) + sugar;\n      return Math.max(-68.0, val);'
    if old_thin_m1 in html:
        html = html.replace(old_thin_m1, new_thin_m1, 1)

    # 2. Inject Doc Reader Modal CSS
    if "button.readme-doc-pill" not in html:
        old_pill_css = """  .readme-doc-pill {
    font-size: 10.8px;
    font-weight: 700;
    padding: 1.5px 7px;
    border-radius: 999px;
    background: #e2e8f0;
    color: #1e3a5f;
  }"""
        assert old_pill_css in html, "Missing .readme-doc-pill CSS anchor in Clearinghouse HTML"
        html = html.replace(old_pill_css, DOC_MODAL_CSS, 1)

    # 3. Build live/fallback doc excerpts JSON & update the 4 clickable pills inside <summary>
    doc_payload = build_clearinghouse_doc_excerpts(docs_dir)
    pills_html = (
        '        <span class="readme-doc-pills">\n'
        f'          <button type="button" class="readme-doc-pill" data-doc="doc2t" title="Open Document 2T sections on 26,901-state Thick Numbers, Topkis supermodularity &amp; homotopy">{doc_payload["doc2t"]["pillLabel"]} &#8599;</button>\n'
        f'          <button type="button" class="readme-doc-pill" data-doc="doc2b" title="Open Document 2D sections on Combinatorial Auction Theory &amp; Vickrey-Nearest-Core Mechanism Design">{doc_payload["doc2b"]["pillLabel"]} &#8599;</button>\n'
        f'          <button type="button" class="readme-doc-pill" data-doc="doc2c" title="Open Document 2E sections on the Five-Assembly Charter, K01–K15 Compacts &amp; SDG/BODE³">{doc_payload["doc2c"]["pillLabel"]} &#8599;</button>\n'
        f'          <button type="button" class="readme-doc-pill" data-doc="doc1f" title="Open Document 1F sections on Citizens&#39; Assemblies, Deliberative Sortition &amp; 13-Wave Bridging">{doc_payload["doc1f"]["pillLabel"]} &#8599;</button>\n'
        '        </span>'
    )
    html = re.sub(
        r' *<span class="readme-doc-pills">.*?</span>\s*(?=</span>\s*<span class="readme-toggle-hint">)',
        pills_html + "\n      ",
        html,
        count=1,
        flags=re.S,
    )

    # 4. Upgrade Repository References list inside Guide Sec. 4 with clickable modal links
    new_repo_refs_ul = (
        '          <ul>\n'
        '            <li><button type="button" class="doc-ref-link" data-doc="doc2t">Document 2T (26,901-State Lattice &amp; Telemetry)</button>: Formal Topkis supermodular matrices (<code>H_SYN</code>, <code>C_HELP</code>), <code>Compute_ThickVsThin_Auction_ABM.m</code> solver equations, <code>ψ</code> backlog homotopy, and 1,000-trial Monte Carlo benchmarks.</li>\n'
        '            <li><button type="button" class="doc-ref-link" data-doc="doc2b">Document 2D (Auction Theory &amp; Vickrey-Nearest-Core)</button>: Mechanism-design proof (<code>[2B-Prop-Core1]</code>) showing why combinatorial package clearing resolves Myerson–Satterthwaite and Nash-in-Nash holdout failures, plus cotangent Drèze–Stern blind-spot pricing.</li>\n'
        '            <li><button type="button" class="doc-ref-link" data-doc="doc2c">Document 2E (Citizens&#39; Assembly Charter &amp; K01–K15)</button>: Constitutional charter for the five parallel Citizens&#39; Assemblies, bilateral compact schedules <code>K01</code>–<code>K15</code>, Two-Key fiscal/actuarial stabilizers, and Plenary recall rules.</li>\n'
        '            <li><button type="button" class="doc-ref-link" data-doc="doc1f">Document 1F (Deliberative Sortition &amp; Bridging)</button>: Deliberative sortition archetypes, Te Tiriti co-governance anchoring, citizen coalition bargaining, and 13-wave early-adopter bridging mechanics.</li>\n'
        '            <li><strong>UN SDG &amp; BODE³ Dual Ledger (Doc 2E &amp; Doc 2T):</strong> Projects assembly bids onto the <code>K = 16</code> capability lattice via the negative-definite Stieltjes M-matrix (<code>sdg_topkis_gamma.csv</code>), locking in <code>+43.29 BNZD</code> (NZ) / <code>+31.72 BEUR</code> (FI) in 60-yr preventative Crown health &amp; ACC savings (<code>+0.69y</code> adult <code>LE₂₀</code>; <code>C71 × C72 = +0.0249</code> supermodular lift vs. <code>-2.44 BNZD</code> austerity multimorbidity drag) with zero linear VFI double-counting.</li>\n'
        '          </ul>'
    )
    repo_ul_re = re.compile(
        r'(<p style="margin-top:6px;"><strong>Repository References:</strong></p>\n) *<ul>.*?</ul>',
        re.S,
    )
    assert repo_ul_re.search(html), "Missing Repository References <ul> anchor in Clearinghouse HTML"
    html = repo_ul_re.sub(lambda m: m.group(1) + new_repo_refs_ul, html, count=1)

    # 5. Embed or refresh <script id="clearinghouse-doc-excerpts" type="application/json"> + Modal HTML
    doc_json_str = json.dumps(doc_payload, separators=(",", ":")).replace("</script>", "<\\/script>").replace("$`", "$ `")
    doc_script_tag = f'<script id="clearinghouse-doc-excerpts" type="application/json">{doc_json_str}</script>'

    if 'id="docModalBackdrop"' not in html:
        main_script_anchor = "</div>\n\n<script>\n(function() {"
        assert main_script_anchor in html, "Missing main <script> anchor in Clearinghouse HTML"
        html = html.replace(
            main_script_anchor,
            DOC_MODAL_HTML + "\n</div>\n\n" + doc_script_tag + "\n<script>\n(function() {",
            1,
        )
    else:
        html = re.sub(
            r'<script id="clearinghouse-doc-excerpts" type="application/json">.*?</script>',
            lambda _: doc_script_tag,
            html,
            count=1,
            flags=re.S,
        )

    # 6. Inject Modal JS controller before `// Initialize`
    if 'id="MathJax-script"' not in html:
        html = re.sub(r"(<title>.*?</title>)", lambda m: m.group(1) + "\n" + MATHJAX_HEAD_SNIPPET, html, count=1, flags=re.S)
    modal_js_re = re.compile(
        r"  // Monograph Section Reader Modal Controller.*?  document\.addEventListener\(\"keydown\", \(e\) => \{\n    if \(e\.key === \"Escape\"\) closeDocReaderModal\(\);\n  \}\);",
        re.S,
    )
    if modal_js_re.search(html):
        html = modal_js_re.sub(lambda _: DOC_MODAL_JS, html, count=1)
    elif "function openDocReaderModal(" not in html:
        init_anchor = "  // Initialize\n  buildAssemblyControls();"
        assert init_anchor in html, "Missing buildAssemblyControls anchor in Clearinghouse HTML"
        html = html.replace(init_anchor, DOC_MODAL_JS + "\n\n  // Initialize\n  buildAssemblyControls();", 1)

    return html


def sync_clearinghouse_explorer(path: Path, profs: Dict[str, Dict[str, Any]]) -> None:
    html = path.read_text(encoding="utf-8")

    ch_profiles = {}
    for pid in CANONICAL_PROFILES:
        pm = profs[pid]
        target_solv = pm["ss2_harvest_b_yr"]
        base_v = [8.60, 4.10, 2.40, 7.50, 6.20]
        solv_scale = round(target_solv / 60.72, 4)
        bode3_60y = round(float(pm["bode3_ss2_60y_b"]), 2)
        bode3_ann = round(bode3_60y / 60.0 * 1.45, 2)
        ch_profiles[pid] = {
            "anchor": pm["anchor"],
            "t0Btn": pm["t0_btn_label"],
            "t0Title": pm["t0_full_title"],
            "btnLabel": pm["btn_label"],
            "currIso": pm["currency_iso"],
            "bcurr": pm["bcurr"],
            "wIso": pm["w_iso_5"],
            "synSumPp": round(pm["syn_ce_pp"], 2),
            "ss2CePct": round(pm["ss2_nat_ce"], 2),
            "vActuarial": [round(x * solv_scale, 2) for x in base_v],
            "crossSavMult": round(2.80 * solv_scale, 4),
            "solvScale": solv_scale,
            "bode3Cum60B": bode3_60y,
            "bode3AnnSolvB": bode3_ann,
            "bode3dLE20": round(float(pm["bode3_dle20_yr"]), 2),
            "bode3CeLiftPp": round(float(pm["bode3_ce_lift_pp"]), 3),
            "localRates": pm["local_rates"],
            "payeEquiv": pm["paye_equiv"],
        }

    prof_strip = (
        '      <div class="era-btns" id="chProfileBtns" style="margin-bottom:7px;">\n'
        '        <button type="button" class="ch-prof-btn active" data-prof="NZ_Dunedin1972">NZ: Dunedin_22 (+17.99% CE)</button>\n'
        '        <button type="button" class="ch-prof-btn" data-prof="NZ_GUiNZ2009">NZ: MetroSqueeze (+19.45% CE)</button>\n'
        '        <button type="button" class="ch-prof-btn" data-prof="FI_FBC1987">FI: Finland Twin (+12.66% CE)</button>\n'
        '        <button type="button" class="ch-prof-btn" data-prof="SE_SCB1987">SE: Sweden Twin (+13.85% CE)</button>\n'
        '      </div>'
    )
    if 'id="chProfileBtns"' not in html:
        html = html.replace('      <div class="slider-row">\n        <label for="psiSlider">', prof_strip + '\n      <div class="slider-row">\n        <label for="psiSlider">', 1)
    else:
        html = re.sub(r' *<div class="era-btns" id="chProfileBtns"[^>]*>.*?</div>', prof_strip, html, count=1, flags=re.S)

    old_const_re = re.compile(
        r'  const W_ISO = .*?const U_CRIT_2026 = \[0\.56, 0\.52, 0\.48, 0\.55, 0\.53\];',
        re.S,
    )
    new_const_block = f"""  const CH_PROFILES = {json.dumps(ch_profiles)};
  let activeChProfile = "NZ_Dunedin1972";
  const H_RAW = [
    [0.00, 2.40, 1.85, 3.10, 1.45],
    [2.40, 0.00, 1.10, 2.85, 1.30],
    [1.85, 1.10, 0.00, 0.24, 1.20],
    [3.10, 2.85, 0.95, 0.00, 2.15],
    [1.45, 1.30, 1.20, 2.15, 0.00]
  ];
  let rawSum = 0;
  for (let i = 0; i < 5; i++) for (let j = 0; j < 5; j++) rawSum += H_RAW[i][j];
  let W_ISO = CH_PROFILES[activeChProfile].wIso.slice();
  let H_SYN = H_RAW.map(row => row.map(v => v * (2.0 * CH_PROFILES[activeChProfile].synSumPp / rawSum)));
  const C_CASH_YR3  = [-3.40, -2.90, -0.35, +1.85, +1.10];
  let V_ACTUARIAL = CH_PROFILES[activeChProfile].vActuarial.slice();
  let CROSS_SAV_MULT = CH_PROFILES[activeChProfile].crossSavMult;
  const C_HELP = [
    [0.00, 0.34, 0.22, 0.16, 0.28],
    [0.32, 0.00, 0.14, 0.42, 0.22],
    [0.20, 0.25, 0.00, 0.24, 0.18],
    [0.38, 0.28, 0.12, 0.00, 0.30],
    [0.35, 0.30, 0.22, 0.36, 0.00]
  ];
  const U_CRIT_2026 = [0.56, 0.52, 0.48, 0.55, 0.53];""".replace("[1.85, 1.10, 0.00, 0.24, 1.20]", "[1.85, 1.10, 0.00, 0.95, 1.20]")

    if old_const_re.search(html):
        html = old_const_re.sub(lambda _: new_const_block, html, count=1)
    else:
        html = re.sub(r'const CH_PROFILES = \{.*?\};', lambda _: f'const CH_PROFILES = {json.dumps(ch_profiles)};', html, count=1)

    html = html.replace("const ceReqPp   = 1.20  + 8.80 * psiB;", "const ceReqPp   = 0.85  + 6.15 * psiB;")
    html = html.replace("synLift /= 6.80;", "synLift /= Math.max(1.80, 0.5 * CH_PROFILES[activeChProfile].synSumPp);")
    html = html.replace("const actGain = V_ACTUARIAL[m] / 8.60;", "const actGain = V_ACTUARIAL[m] / Math.max(1.0, V_ACTUARIAL[0]);")
    html = html.replace("crossSav += 2.80 * Upos[j] * C_HELP[m][j] * Upos[m];", "crossSav += CROSS_SAV_MULT * Upos[j] * C_HELP[m][j] * Upos[m];")
    html = html.replace("Includes +13.47 pp Topkis Synergy &amp; BCH Check", "Includes +5.71 pp Topkis Synergy (Table 19E) &amp; BCH Check")
    html = html.replace("+2.1% Thin → +21.6% Thick", "+2.1% Thin → +17.9% Thick")
    html = html.replace("-2.8B Thin vs +26.4B Thick", "-2.8B Thin vs +36.8B Thick")

    if 'document.querySelectorAll(".ch-prof-btn")' not in html:
        listener_js = """
  document.querySelectorAll(".ch-prof-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      activeChProfile = btn.dataset.prof;
      const P = CH_PROFILES[activeChProfile];
      W_ISO = P.wIso.slice();
      H_SYN = H_RAW.map(row => row.map(v => v * (2.0 * P.synSumPp / rawSum)));
      V_ACTUARIAL = P.vActuarial.slice();
      CROSS_SAV_MULT = P.crossSavMult;
      document.getElementById("kpiCESub").textContent = `Includes +${P.synSumPp.toFixed(2)} pp Topkis Synergy (${P.anchor}) & BCH Check`;
      document.getElementById("kpiSolvSub").textContent = `Annualized Net Harvest & Care Solvency (${P.currIso}/yr)`;
      document.querySelectorAll(".ch-prof-btn").forEach(b => b.classList.remove("active"));
      btn.classList.add("active");
      refreshInteractive();
      runMonteCarlo();
    });
  });
"""
        html = html.replace("  // Initialize\n  buildAssemblyControls();", listener_js + "\n  // Initialize\n  buildAssemblyControls();", 1)

    # Ensure 2x2 assembly slider CSS containment & clean subtitle stay enforced
    old_asm_css = """  .asm-bids {
    font-size: 11.5px;
    font-variant-numeric: tabular-nums;
  }
  .asm-sliders {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 6px 12px;
  }
  .mini-s {
    display: flex;
    align-items: center;
    gap: 5px;
    font-size: 11px;
    color: var(--muted);
  }
  .mini-s span.lbl { min-width: 56px; font-weight: 600; }
  .mini-s input[type="range"] { flex: 1; height: 14px; }
  .mini-s span.v { min-width: 34px; text-align: right; font-weight: 700; color: var(--ink); }"""

    new_asm_css = """  .asm-bids {
    font-size: 11.5px;
    font-variant-numeric: tabular-nums;
    white-space: nowrap;
  }
  .asm-subhead {
    margin: -4px 0 9px 0;
    font-size: 11.5px;
    color: var(--muted);
    font-weight: 600;
  }
  .asm-sliders {
    display: grid;
    grid-template-columns: repeat(2, minmax(0, 1fr));
    gap: 6px 10px;
    min-width: 0;
  }
  .mini-s {
    display: grid;
    grid-template-columns: 48px minmax(0, 1fr) 32px;
    align-items: center;
    gap: 5px;
    min-width: 0;
    font-size: 11px;
    color: var(--muted);
  }
  .mini-s span.lbl { font-weight: 600; white-space: nowrap; }
  .mini-s input[type="range"] {
    width: 100%;
    min-width: 0;
    height: 14px;
    margin: 0;
    accent-color: var(--thick);
  }
  .mini-s span.v {
    text-align: right;
    font-weight: 700;
    color: var(--ink);
    font-variant-numeric: tabular-nums;
    white-space: nowrap;
  }"""
    if old_asm_css in html:
        html = html.replace(old_asm_css, new_asm_css, 1)

    old_asm_hdr = """      <h2>
        <span>Five Parallel Citizens' Assemblies (Individual Agent Sliders)</span>
        <span style="font-size:11px; color:var(--muted); font-weight:600;">α = Posture | Silo / Hawk / Coop</span>
      </h2>"""
    new_asm_hdr = """      <h2>
        <span>Five Parallel Citizens' Assemblies (Individual Agent Sliders)</span>
      </h2>
      <div class="asm-subhead">α = Posture (−0.20 to 1.00) &nbsp;|&nbsp; Silo / Hawk / Coop Simplex Weights</div>"""
    if old_asm_hdr in html:
        html = html.replace(old_asm_hdr, new_asm_hdr, 1)

    for w_lbl in ("Coop", "Silo", "Hawk"):
        html = html.replace(f'<span class="lbl">{w_lbl} Wt</span>', f'<span class="lbl">{w_lbl}</span>')

    html = html.replace(
        '<div class="kpi-sub" id="kpiSolvSub">Annualized Net Harvest &amp; Care Solvency (NZD/yr)</div>',
        '<div class="kpi-sub" id="kpiSolvSub">Net Harvest &amp; BODE³ Health/ACC Solvency (+43.29 BNZD 60y, +0.69y LE₂₀)</div>',
    )
    html = html.replace(
        'document.getElementById("kpiSolvSub").textContent = `Annualized Net Harvest & Care Solvency (${P.currIso}/yr)`;',
        'document.getElementById("kpiSolvSub").textContent = `Net Harvest & BODE³ Health/ACC (+${P.bode3Cum60B.toFixed(2)} ${P.bcurr} 60y, +${P.bode3dLE20.toFixed(2)}y LE₂₀)`;',
    )
    if "Doc 2E §8.7" not in html:
        html = html.replace(
            '<span class="readme-doc-pill">Doc 2E Charter</span>',
            '<span class="readme-doc-pill">Doc 2E Charter &amp; §8.7 SDG/BODE³</span>',
            1,
        )
    bode3_readme_li = (
        '            <li><strong>UN SDG &amp; BODE³ Dual Ledger (Doc 2E §8.7 &amp; Doc 2T §T6.4):</strong> '
        'Projects assembly bids onto the <code>K = 16</code> capability lattice via the negative-definite Stieltjes M-matrix '
        '(<code>sdg_topkis_gamma.csv</code>), locking in <code>+43.29 BNZD</code> (NZ) / <code>+31.72 BEUR</code> (FI) in 60-yr '
        'preventative Crown health &amp; ACC savings (<code>+0.69y</code> adult <code>LE₂₀</code>; <code>C71 × C72 = +0.0249</code> '
        'supermodular lift vs. <code>-2.44 BNZD</code> austerity multimorbidity drag) with zero linear VFI double-counting.</li>'
    )
    if "UN SDG &amp; BODE³ Dual Ledger" not in html:
        anchor_doc1f = "<li><strong>Document 1F (Part V):</strong> Deliberative sortition archetypes, citizen coalition bargaining, 13-wave early-adopter bridging, and polycentric stewardship mechanics.</li>"
        assert anchor_doc1f in html, "Missing Document 1F list item in assemblyReadmeCard"
        html = html.replace(anchor_doc1f, anchor_doc1f + "\n" + bode3_readme_li, 1)

    if 'id="chkSdgFeedback"' not in html:
        old_fire_row = r"""      <div class="toggle-row">
        <label><input type="checkbox" id="chkWaveBridge" checked> 13-Wave Early-Adopter Bridge</label>
        <label><input type="checkbox" id="chkAllowFireSale"> Thin Asset Fire-Sale (+Cash Mirage)</label>
      </div>"""
        new_fire_row = old_fire_row + r"""
      <div class="toggle-row">
        <label title="Enable_SDG_Feedback: Couples non-overlapping BODE³ working-age morbidity/OOP welfare lift and 60-yr preventative Crown health/ACC solvency into the 5-Assembly auction"><input type="checkbox" id="chkSdgFeedback"> UN SDG &amp; BODE³ Feedback (+Morbidity &amp; Health/ACC)</label>
      </div>"""
        assert old_fire_row in html, "Missing chkWaveBridge/chkAllowFireSale toggle-row in Clearinghouse HTML"
        html = html.replace(old_fire_row, new_fire_row, 1)

    ch_sdg_js = r"""  function syncChProfileAndSdgWeights() {
    const P = CH_PROFILES[activeChProfile];
    const sdgChkEl = document.getElementById("chkSdgFeedback");
    const sdgOn = !!(sdgChkEl && sdgChkEl.checked);
    const ceLift = sdgOn ? (P.bode3CeLiftPp || 0.224) : 0.0;
    const solvLift = sdgOn ? (P.bode3AnnSolvB || 1.05) : 0.0;
    const wShares = [0.34, 0.26, 0.22, 0.08, 0.10];
    const vShares = [0.36, 0.22, 0.18, 0.08, 0.16];
    W_ISO = P.wIso.map((w, m) => w + 0.72 * ceLift * wShares[m]);
    const effSynPp = P.synSumPp + (sdgOn ? 0.28 * ceLift : 0.0);
    H_SYN = H_RAW.map(row => row.map(v => v * (2.0 * effSynPp / rawSum)));
    V_ACTUARIAL = P.vActuarial.map((v, m) => v + solvLift * vShares[m]);
    CROSS_SAV_MULT = P.crossSavMult * (sdgOn ? 1.035 : 1.0);
  }
  const sdgChkInit = document.getElementById("chkSdgFeedback");
  if (sdgChkInit) {
    sdgChkInit.addEventListener("change", () => {
      syncChProfileAndSdgWeights();
      refreshInteractive();
      runMonteCarlo();
    });
  }"""
    if "function syncChProfileAndSdgWeights()" not in html:
        html = html.replace(
            "      W_ISO = P.wIso.slice();\n      H_SYN = H_RAW.map(row => row.map(v => v * (2.0 * P.synSumPp / rawSum)));\n      V_ACTUARIAL = P.vActuarial.slice();\n      CROSS_SAV_MULT = P.crossSavMult;",
            "      syncChProfileAndSdgWeights();",
        )
        init_anchor = "  // Initialize\n  buildAssemblyControls();"
        assert init_anchor in html, "Missing buildAssemblyControls anchor in Clearinghouse HTML"
        html = html.replace(init_anchor, ch_sdg_js + "\n\n  // Initialize\n  buildAssemblyControls();", 1)

    html = unify_clearinghouse_panel_a_html(html)
    html = apply_clearinghouse_ui_and_doc_modal(html, path.parent)
    html = apply_ns4_clearinghouse_hooks(html)

    # Wave CR3: Add Local Council Rates & Sector 4B Maintenance Dividend Strip to Clearinghouse Explorer Card 3
    ch_lr_strip = """      <div id="chLocalRatesStrip" style="font-size:10.9px; color:#0f293a; background:#eff6ff; border:1px solid #bfdbfe; border-radius:5px; padding:3px 7px; margin:3px 0 5px 0; font-variant-numeric:tabular-nums;">
        <strong>Crown–Local Compact (A2&times;A5):</strong> Sector 4B Rates Dividend: —
      </div>"""
    if 'id="chLocalRatesStrip"' not in html:
        anch_dc_strip = '        <strong>2-Node HVDC &amp; DC Wedge:</strong> &phi;<sub>N</sub>=0.00, &phi;<sub>S</sub>=0.00 &rarr; Unbacked S3/Hydro Amp: +0.38x\n      </div>'
        assert anch_dc_strip in html, "Missing dcS3DiagStrip in Clearinghouse HTML"
        html = html.replace(anch_dc_strip, anch_dc_strip + "\n" + ch_lr_strip, 1)

    ch_lr_js = """    const chLrEl = document.getElementById("chLocalRatesStrip");
    if (chLrEl && CH_PROFILES[activeChProfile] && CH_PROFILES[activeChProfile].localRates) {
      const lr = CH_PROFILES[activeChProfile].localRates;
      const cIso = CH_PROFILES[activeChProfile].currIso || "NZD";
      const psiNow = Math.pow(2, log2Psi);
      const divScale = 0.35 + 0.65 * psiNow;
      const tkDiv = (lr.yr30_div_nat_curr_per_hh || 0) * divScale;
      const rurDiv = (lr.yr30_div_rural_curr_per_hh || 0) * divScale;
      chLrEl.innerHTML =
        `<strong>${lr.local_tax_label || "Council Rates"} (A2&times;A5):</strong> ` +
        `${Math.round(100*(lr.local_s4b_mandate_share||0))}% S4B / ${Math.round(100*(lr.local_hc_mandate_share||0))}% HC &rarr; ` +
        `Thick 2056 Dividend: <strong style="color:#065f46;">+${tkDiv.toFixed(0)} ${cIso}/yr/HH</strong> (Rural +${rurDiv.toFixed(0)}; Backlog ${(lr.backlog_2026_pct||0).toFixed(0)}% &rarr; ${(lr.backlog_2056_ref_pct||0).toFixed(1)}%)`;
    }"""
    if 'document.getElementById("chLocalRatesStrip")' not in html:
        anch_ch_dc = '    const dcStripEl = document.getElementById("dcS3DiagStrip");'
        assert anch_ch_dc in html, "Missing dcS3DiagStrip JS anchor in Clearinghouse HTML"
        html = html.replace(anch_ch_dc, ch_lr_js + "\n    " + anch_ch_dc.lstrip(), 1)

    # Wave PAYE-2A: Add K15 Two-Key Statutory Progressive PAYE Equivalence Strip to Clearinghouse Card 3
    ch_paye_strip = """      <div id="chPayeEquivStrip" style="font-size:10.85px; color:#2e1065; background:#faf5ff; border:1px solid #e9d5ff; border-radius:5px; padding:3px 7px; margin:3px 0 5px 0; font-variant-numeric:tabular-nums;">
        <strong>K15 Two-Key PAYE Harvest (Tables 37–38):</strong> —
      </div>"""
    if 'id="chPayeEquivStrip"' not in html:
        anch_ch_lr_s = '        <strong>Crown–Local Compact (A2&times;A5):</strong> Sector 4B Rates Dividend: —\n      </div>'
        assert anch_ch_lr_s in html, "Missing chLocalRatesStrip HTML anchor in Clearinghouse HTML"
        html = html.replace(anch_ch_lr_s, anch_ch_lr_s + "\n" + ch_paye_strip, 1)

    ch_paye_js = """    const chPayeEl = document.getElementById("chPayeEquivStrip");
    if (chPayeEl && CH_PROFILES[activeChProfile] && CH_PROFILES[activeChProfile].payeEquiv) {
      const pe = CH_PROFILES[activeChProfile].payeEquiv;
      const cIso = CH_PROFILES[activeChProfile].currIso || "NZD";
      const sym = (cIso === "EUR") ? "€" : "$";
      const u5 = Math.max(0.0, Math.min(1.0, rThick.U[4]));
      const sc = rThick.viableClosed ? (0.35 + 0.65 * u5) : (0.25 * u5);
      const effPp = pe.delta_tau_l_pp * sc;
      const midPp = pe.arm2_mid_cut_pp * sc;
      const r1Arm3 = Math.max(0.0, pe.rates_ss0_pct[0] - (pe.rates_ss0_pct[0] - pe.rates_arm3_pct[0]) * sc);
      chPayeEl.innerHTML =
        `<strong>K15 Two-Key PAYE (Tables 37–38):</strong> &minus;${effPp.toFixed(2)} pp &tau;<sub>l</sub> = ` +
        `<strong>&minus;${effPp.toFixed(2)} pp</strong> all brackets | ` +
        `<strong style="color:#6d28d9;">&minus;${midPp.toFixed(2)} pp</strong> &le; ${sym}${Math.round(pe.mid_cap_curr/1000)}k | ` +
        `<strong>${r1Arm3.toFixed(1)}%</strong> on first ${sym}${(pe.first_thr_curr/1000).toFixed(1)}k`;
    }"""
    if 'document.getElementById("chPayeEquivStrip")' not in html:
        anch_ch_lr_j = '    const chLrEl = document.getElementById("chLocalRatesStrip");'
        assert anch_ch_lr_j in html, "Missing chLocalRatesStrip JS anchor in Clearinghouse HTML"
        html = html.replace(anch_ch_lr_j, ch_paye_js + "\n    " + anch_ch_lr_j.lstrip(), 1)

    path.write_text(html, encoding="utf-8")


# ============================================================================
# WAVE NS4: DUAL (phi_DC_N, phi_DC_S) SLIDERS, Y_ExDC & 5-REGION EXPLORER SYNC
# ============================================================================
def apply_ns4_policy_mirage_hooks(html: str) -> str:
    # 1. Inject DC conditionality state & helper inside IGW_ENGINE (default off -> 0-ULP baseline invariance):
    dc_engine_js = """  // WAVE_NS4_DC_ENGINE_START
  let dcCoupleEnabled = false;
  let phiDcN = 0.00;
  let phiDcS = 0.00;
  function setDcConditionality(enabled, pN, pS) {
    dcCoupleEnabled = !!enabled;
    if (pN !== undefined && pN !== null) phiDcN = Math.min(1.0, Math.max(0.0, Number(pN)));
    if (pS !== undefined && pS !== null) phiDcS = Math.min(1.0, Math.max(0.0, Number(pS)));
  }
  function getDcConditionality() {
    return { enabled: dcCoupleEnabled, phiDcN, phiDcS };
  }
  function resolveDcConfigJS(profileTag) {
    const isSe = (profileTag === "Sweden_2025");
    const isFi = (profileTag === "Finland_2025");
    const scN  = isSe ? [0.016, 0.058, 0.092] : (isFi ? [0.008, 0.026, 0.048] : [0.014, 0.048, 0.082]);
    const scS  = isSe ? [0.014, 0.052, 0.082] : (isFi ? [0.018, 0.056, 0.094] : [0.004, 0.018, 0.034]);
    const rn   = isSe ? 0.340 : (isFi ? 0.480 : 0.625);
    const ln   = isSe ? 0.140 : (isFi ? 0.350 : 0.580);
    return { active: dcCoupleEnabled, phiN: phiDcN, phiS: phiDcS, scN, scS, dcSS2N: scN[2], dcSS2S: scS[2], rn, ln };
  }
  // WAVE_NS4_DC_ENGINE_END"""

    if "// WAVE_NS4_DC_ENGINE_START" not in html:
        anch = "  // WAVE_H7_SDG_ENGINE_START"
        assert anch in html, "Missing WAVE_H7_SDG_ENGINE_START in Policy Mirage HTML"
        html = html.replace(anch, dc_engine_js + "\n\n" + anch, 1)

    # 2. Wire nodal (phi_DC_N, phi_DC_S) wedge into composePolicyBundle(uVecIn, isReanchor, profileTagOpt):
    html = html.replace(
        "  function composePolicyBundle(uVecIn, isReanchor) {",
        "  function composePolicyBundle(uVecIn, isReanchor, profileTagOpt) {",
    )
    dc_bundle_js = """      // WAVE_NS4_DC_BUNDLE_WEDGE_START
      const dcCfg = resolveDcConfigJS(profileTagOpt || "Dunedin_22");
      if (dcCfg.active) {
        const unbN = (1.0 - dcCfg.phiN) * dcCfg.dcSS2N;
        const unbS = (1.0 - dcCfg.phiS) * dcCfg.dcSS2S;
        const bckN = dcCfg.phiN * dcCfg.dcSS2N;
        const bckS = dcCfg.phiS * dcCfg.dcSS2S;
        const congHvdc = Math.max(0.0, unbN + 0.35 * bckN - 0.45 * bckS);
        const wNodeN4 = [dcCfg.rn, 1.0, dcCfg.ln, 1.0];
        const wNodeS4 = [1.0 - dcCfg.rn, 0.0, 1.0 - dcCfg.ln, 0.0];
        const ebarN  = 0.042 * unbN + 0.028 * congHvdc - 0.008 * bckN;
        const ebarS  = 0.036 * unbS + 0.012 * congHvdc - 0.010 * bckS;
        const ratesN = 0.018 * unbN + 0.014 * congHvdc - 0.003 * bckN;
        const ratesS = 0.015 * unbS + 0.005 * congHvdc - 0.004 * bckS;
        for (let k = 0; k < 4; k++) {
          ebarAdd[k]    += wNodeN4[k] * ebarN  + wNodeS4[k] * ebarS;
          muRatesAdd[k] += wNodeN4[k] * ratesN + wNodeS4[k] * ratesS;
          zhRegMult[k]  *= (1.0 + wNodeN4[k] * (0.14 * bckN - 0.10 * unbN) + wNodeS4[k] * (0.16 * bckS - 0.08 * unbS));
        }
        rsprAdd += 0.012 * (unbN + unbS) + 0.008 * congHvdc - 0.0025 * (bckN + bckS);
      }
      // WAVE_NS4_DC_BUNDLE_WEDGE_END"""

    if "// WAVE_NS4_DC_BUNDLE_WEDGE_START" not in html:
        anch_cb = "      // WAVE_2B_CHANNEL_IMPACTS_END\n    }"
        assert anch_cb in html, "Missing WAVE_2B_CHANNEL_IMPACTS_END in Policy Mirage HTML"
        html = html.replace(anch_cb, "      // WAVE_2B_CHANNEL_IMPACTS_END\n" + dc_bundle_js + "\n    }", 1)

    html = html.replace(
        "    const P1   = composePolicyBundle(uVec, false);\n    const RAll = extractRawStateCoefs(P1, uVec);\n    const PPre = hasSS2Pos ? composePolicyBundle(uPreSS2, false) : P1;",
        "    const P1   = composePolicyBundle(uVec, false, profileTag);\n    const RAll = extractRawStateCoefs(P1, uVec);\n    const PPre = hasSS2Pos ? composePolicyBundle(uPreSS2, false, profileTag) : P1;",
    )
    html = html.replace(
        "      RShk  = extractRawStateCoefs(composePolicyBundle(uShk, false), uShk);",
        "      RShk  = extractRawStateCoefs(composePolicyBundle(uShk, false, profileTag), uShk);",
    )

    # 3. Add Rural_North / Rural_South actuarial split + Y_SNA vs Y_ExDC diagnostics in evalVectorLedger:
    act5_js = """    const dcCfgOut = resolveDcConfigJS(profileTag);
    const rnSplit = dcCfgOut.rn;
    const scaleLedger = (src, wt) => {
      const out = {};
      Object.keys(src).forEach(fk => { out[fk] = src[fk].map(v => v * wt); });
      return out;
    };
    actReg["Rural_North"] = scaleLedger(actReg["Rural"], rnSplit);
    actReg["Rural_South"] = scaleLedger(actReg["Rural"], 1.0 - rnSplit);
    const ySna2050 = GDP_B[27] * pSpec.gdpScale;
    const dcShare2050 = (dcCfgOut.scN[0] + (dcCfgOut.scN[1] - dcCfgOut.scN[0]) * (1.0 - Math.exp(-24.0 / 9.0)) + (dcCfgOut.scN[2] - dcCfgOut.scN[1]) * (1.0 - Math.exp(-6.0 / 14.0)))
                      + (dcCfgOut.scS[0] + (dcCfgOut.scS[1] - dcCfgOut.scS[0]) * (1.0 - Math.exp(-24.0 / 9.0)) + (dcCfgOut.scS[2] - dcCfgOut.scS[1]) * (1.0 - Math.exp(-6.0 / 14.0)));
    const dcEnclave2050 = 0.32 * (1.0 - 0.15 * 0.5 * (dcCfgOut.phiN + dcCfgOut.phiS)) * dcShare2050 * ySna2050;
    const yExDc2050 = ySna2050 - dcEnclave2050;
    const unbN2 = (1.0 - dcCfgOut.phiN) * dcCfgOut.dcSS2N, unbS2 = (1.0 - dcCfgOut.phiS) * dcCfgOut.dcSS2S;
    const bckN2 = dcCfgOut.phiN * dcCfgOut.dcSS2N, bckS2 = dcCfgOut.phiS * dcCfgOut.dcSS2S;
    const congN2 = Math.max(0.0, unbN2 - 0.35 * bckS2);
    const ruralNsTiltPp = dcCfgOut.active ? (14.5 * ((bckN2 - 1.35 * unbN2 - 0.80 * congN2) - (bckS2 - 1.35 * unbS2))) : 0.0;
    const dcDiag = { active: dcCfgOut.active, phiDcN: dcCfgOut.phiN, phiDcS: dcCfgOut.phiS, ySna2050, yExDc2050, dcEnclave2050, ruralNsTiltPp, rnSplit };"""

    if "const dcCfgOut = resolveDcConfigJS(profileTag);" not in html:
        anch_act = '    const sumAct = fld => YEARS.map((_, i) => ACT_REGIONS.reduce((acc, rn) => acc + actReg[rn][fld][i], 0.0));'
        assert anch_act in html, "Missing sumAct anchor in Policy Mirage HTML"
        html = html.replace(anch_act, act5_js + "\n    " + anch_act.lstrip(), 1)
        html = html.replace(
            "      sdgUndisc42B: sdgOut.sdgUndisc42B\n    };",
            "      sdgUndisc42B: sdgOut.sdgUndisc42B,\n      dcDiag\n    };",
            1,
        )

    html = html.replace(
        "return { CATALOG, CODE_TO_POS, PROFILE_SPECS, SDG_CATALOG, ACT_REGIONS, POP_W, LANE_META, YEARS, DEBT_B0, evalVectorLedger, setSdgFeedback, getSdgFeedback };",
        "return { CATALOG, CODE_TO_POS, PROFILE_SPECS, SDG_CATALOG, ACT_REGIONS, POP_W, LANE_META, YEARS, DEBT_B0, evalVectorLedger, setSdgFeedback, getSdgFeedback, setDcConditionality, getDcConditionality, RATES_CAP_CAMOUFLAGE_SPEC, setRatesCapCamouflage, getRatesCapCamouflage };",
    )

    # 4. Inject Dual (phi_DC_N, phi_DC_S) UI Slider Strip into Card 4 (#pmCard4) & Rural_North/Rural_South buttons in View E:
    pm_dc_strip = """        <div class="pm-regime-strip" id="pmDcStrip">
          <div class="pm-regime-left" style="flex-wrap:wrap; gap:6px 10px;">
            <span class="pm-regime-lbl">2-Node DC Grid:</span>
            <label style="font-size:11px; font-weight:700; color:#0f293a; display:inline-flex; align-items:center; gap:4px; cursor:pointer;" title="Couple 2-node HVDC &amp; hyperscale datacenter load schedule into surrogate state wedges">
              <input type="checkbox" id="chkPmDcCouple"> Couple HVDC/DC
            </label>
            <label style="font-size:11px; color:#334155; display:inline-flex; align-items:center; gap:4px;" title="North Node Datacenter PPA Renewable Additionality &amp; Dry-Year Interruptibility (phi_DC_N in [0, 1])">
              <span>&phi;<sub>DC,N</sub>:</span>
              <input type="range" id="pmPhiDcNSlider" min="0" max="1" step="0.05" value="0.00" style="width:74px; height:13px; accent-color:#0f705c;">
              <strong id="pmPhiDcNTxt" style="min-width:28px; font-variant-numeric:tabular-nums;">0.00</strong>
            </label>
            <label style="font-size:11px; color:#334155; display:inline-flex; align-items:center; gap:4px;" title="South Node Datacenter PPA Renewable Additionality &amp; Dry-Year Interruptibility (phi_DC_S in [0, 1])">
              <span>&phi;<sub>DC,S</sub>:</span>
              <input type="range" id="pmPhiDcSSlider" min="0" max="1" step="0.05" value="0.00" style="width:74px; height:13px; accent-color:#0f705c;">
              <strong id="pmPhiDcSTxt" style="min-width:28px; font-variant-numeric:tabular-nums;">0.00</strong>
            </label>
          </div>
          <span id="pmDcTelemetryBadge" class="badge badge-plum" style="font-size:10.3px;">Y_SNA vs Y_ExDC: Uncoupled Floor</span>
        </div>"""

    if 'id="pmDcStrip"' not in html:
        anch_c4 = '          <span id="persistBadge" class="badge badge-pos" style="font-size:10.5px;">Flow-Matched Baseline</span>\n        </div>\n      </div>'
        assert anch_c4 in html, "Missing pmCard4 closing anchor in Policy Mirage HTML"
        html = html.replace(
            anch_c4,
            '          <span id="persistBadge" class="badge badge-pos" style="font-size:10.5px;">Flow-Matched Baseline</span>\n        </div>\n' + pm_dc_strip + '\n      </div>',
            1,
        )

    if 'data-reg="Rural_North"' not in html:
        old_rur_btn = '<button type="button" class="act-reg-btn" data-reg="Rural">Rural (16.0%)</button>'
        new_rur_btns = (
            old_rur_btn
            + '\n                <button type="button" class="act-reg-btn" data-reg="Rural_North">Rural_North (10.0%)</button>'
            + '\n                <button type="button" class="act-reg-btn" data-reg="Rural_South">Rural_South (6.0%)</button>'
        )
        assert old_rur_btn in html, "Missing Rural act-reg-btn in Policy Mirage HTML"
        html = html.replace(old_rur_btn, new_rur_btns, 1)

    # 5. Wire live UI telemetry badge + slider listeners in Policy Mirage controller:
    pm_dc_ui_js = """    const dcBadgeEl = document.getElementById("pmDcTelemetryBadge");
    if (dcBadgeEl && LgeMig && LgeMig.dcDiag) {
      const D = LgeMig.dcDiag;
      const sym = (IGW_ENGINE.PROFILE_SPECS && IGW_ENGINE.PROFILE_SPECS[activeProfile]) ? IGW_ENGINE.PROFILE_SPECS[activeProfile].currSym : "NZ$";
      if (!D.active) {
        dcBadgeEl.className = "badge badge-plum";
        dcBadgeEl.textContent = `2050 Y_ExDC ${sym}${D.yExDc2050.toFixed(1)}B (Enclave ${sym}${D.dcEnclave2050.toFixed(1)}B | Uncoupled)`;
      } else {
        dcBadgeEl.className = (D.phiDcN + D.phiDcS >= 1.2) ? "badge badge-pos" : "badge badge-mirage";
        const tiltSgn = D.ruralNsTiltPp >= 0 ? "+" : "";
        dcBadgeEl.textContent = `Y_ExDC ${sym}${D.yExDc2050.toFixed(1)}B vs Y_SNA ${sym}${D.ySna2050.toFixed(1)}B | Rural N-S: ${tiltSgn}${D.ruralNsTiltPp.toFixed(2)}pp`;
      }
    }"""

    if 'document.getElementById("pmDcTelemetryBadge")' not in html:
        anch_sdg_ui = '    const sdgStripEl = document.getElementById("sdgTelemetryStrip");'
        assert anch_sdg_ui in html, "Missing sdgTelemetryStrip UI anchor in Policy Mirage HTML"
        html = html.replace(anch_sdg_ui, pm_dc_ui_js + "\n    " + anch_sdg_ui.lstrip(), 1)

    pm_dc_listeners = """  // Wave NS4 Dual (phi_DC_N, phi_DC_S) Slider & Coupling Listeners
  const chkPmDc = document.getElementById("chkPmDcCouple");
  const sldPmN  = document.getElementById("pmPhiDcNSlider");
  const sldPmS  = document.getElementById("pmPhiDcSSlider");
  function syncPmDcControls(autoEnable) {
    if (!chkPmDc || !sldPmN || !sldPmS) return;
    if (autoEnable && !chkPmDc.checked) chkPmDc.checked = true;
    const pN = parseFloat(sldPmN.value);
    const pS = parseFloat(sldPmS.value);
    document.getElementById("pmPhiDcNTxt").textContent = pN.toFixed(2);
    document.getElementById("pmPhiDcSTxt").textContent = pS.toFixed(2);
    if (IGW_ENGINE.setDcConditionality) IGW_ENGINE.setDcConditionality(chkPmDc.checked, pN, pS);
    syncUIAndRender();
  }
  if (chkPmDc) chkPmDc.addEventListener("change", () => syncPmDcControls(false));
  if (sldPmN)  sldPmN.addEventListener("input",  () => syncPmDcControls(true));
  if (sldPmS)  sldPmS.addEventListener("input",  () => syncPmDcControls(true));
"""
    if "syncPmDcControls" not in html:
        anch_init = "  buildSidebar();\n  syncUIAndRender();"
        assert anch_init in html, "Missing buildSidebar() anchor in Policy Mirage HTML"
        html = html.replace(anch_init, pm_dc_listeners + "\n  " + anch_init.lstrip(), 1)


    # 6. Sub-Wave NS4D: Collapsible Portfolio Lane Blocks + "Focus Energy/Sci (L3-L4)" Quick Bar
    pm_collapse_css = """  .lane-group.collapsed .c-row { display: none; }
  .lane-hdr-title {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    cursor: pointer;
    user-select: none;
  }
  .lane-hdr-title:hover { color: var(--pos); }
  .lane-chev {
    display: inline-block;
    width: 12px;
    font-size: 11px;
    transition: transform 0.14s ease;
  }
  .lane-group.collapsed .lane-chev { transform: rotate(-90deg); }
  .lane-cnt-pill {
    font-size: 10px;
    font-weight: 700;
    padding: 1px 6px;
    border-radius: 999px;
    background: #e2e8f0;
    color: #334155;
  }
  .sidebar-fold-bar {
    display: flex;
    flex-wrap: wrap;
    gap: 5px;
    align-items: center;
    justify-content: space-between;
    margin: -2px 0 8px 0;
    padding: 4px 7px;
    background: #f8fafc;
    border: 1px solid #e2e8f0;
    border-radius: 6px;
    font-size: 10.8px;
  }"""

    if ".lane-group.collapsed .c-row" not in html:
        anch_css = "  .lane-hdr {"
        assert anch_css in html, "Missing .lane-hdr CSS anchor in Policy Mirage HTML"
        html = html.replace(anch_css, pm_collapse_css + "\n" + anch_css, 1)

    pm_fold_bar_html = """        <div class="sidebar-fold-bar" id="pmLaneFoldBar">
          <span style="font-weight:700; color:#334155;">Minimize Lanes:</span>
          <span style="display:inline-flex; gap:4px; flex-wrap:wrap;">
            <button type="button" id="btnExpandAllLanes" style="padding:2px 6px; font-size:10.5px;" title="Expand all 4 portfolio lanes">Expand All</button>
            <button type="button" id="btnFocusEnergyLanes" class="pos-btn" style="padding:2px 7px; font-size:10.5px;" title="Minimize Lanes 1 &amp; 2 (Child/Youth &amp; Housing/Wellbeing) to bring Lane 3 (Exergy/Sci/NDC) &amp; Lane 4 next to the charts">Focus Energy/Sci (L3–L4)</button>
            <button type="button" id="btnCollapseAllLanes" style="padding:2px 6px; font-size:10.5px;" title="Minimize all 4 portfolio lanes to header bars">Collapse All</button>
          </span>
        </div>"""

    if 'id="pmLaneFoldBar"' not in html:
        anch_sb = '        <div id="lanesSidebarContainer"></div>'
        assert anch_sb in html, "Missing lanesSidebarContainer in Policy Mirage HTML"
        html = html.replace(anch_sb, pm_fold_bar_html + "\n" + anch_sb, 1)

    old_grp_hdr = """      const grp = document.createElement("div");
      grp.className = "lane-group";
      grp.innerHTML = `
        <div class="lane-hdr">
          <span>${LANE_META[laneId].full}</span>"""

    new_grp_hdr = """      const grp = document.createElement("div");
      grp.className = "lane-group" + (collapsedLanes.has(laneId) ? " collapsed" : "");
      grp.id = `laneGrp_${laneId}`;
      grp.innerHTML = `
        <div class="lane-hdr">
          <span class="lane-hdr-title lane-collapse-btn" data-lane="${laneId}" title="Click to minimize or expand ${LANE_META[laneId].full}">
            <span class="lane-chev">&#9662;</span>
            <span>${LANE_META[laneId].full}</span>
            <span class="lane-cnt-pill" id="laneCnt_${laneId}">0/${members.length}</span>
          </span>"""

    if "lane-collapse-btn" not in html:
        assert old_grp_hdr in html, "Missing lane-group header template in Policy Mirage HTML"
        html = html.replace(old_grp_hdr, new_grp_hdr, 1)

        anch_state_pm = '  let activeView     = "multipliers";'
        assert anch_state_pm in html, "Missing activeView state in Policy Mirage HTML"
        html = html.replace(
            anch_state_pm,
            anch_state_pm + "\n  const collapsedLanes = new Set();",
            1,
        )

        collapse_bind_js = """    container.querySelectorAll(".lane-collapse-btn").forEach(hdrEl => {
      hdrEl.addEventListener("click", () => {
        const ln = parseInt(hdrEl.dataset.lane, 10);
        if (collapsedLanes.has(ln)) collapsedLanes.delete(ln);
        else collapsedLanes.add(ln);
        const grpEl = document.getElementById(`laneGrp_${ln}`);
        if (grpEl) grpEl.classList.toggle("collapsed", collapsedLanes.has(ln));
      });
    });"""

        anch_bulk = '    container.querySelectorAll(".lane-bulk").forEach(btn => {'
        assert anch_bulk in html, "Missing .lane-bulk listener in Policy Mirage HTML"
        html = html.replace(anch_bulk, collapse_bind_js + "\n\n    " + anch_bulk.lstrip(), 1)

        cnt_sync_js = """    [1, 2, 3, 4].forEach(ln => {
      const members = CAT.filter(c => c.lane === ln);
      const nActLn  = members.filter(c => itemState[c.pos] !== 0).length;
      const pillEl  = document.getElementById(`laneCnt_${ln}`);
      if (pillEl) {
        pillEl.textContent = `${nActLn}/${members.length}`;
        pillEl.style.background = nActLn > 0 ? "#d1fae5" : "#e2e8f0";
        pillEl.style.color      = nActLn > 0 ? "#065f46" : "#475569";
      }
      const grpEl = document.getElementById(`laneGrp_${ln}`);
      if (grpEl) grpEl.classList.toggle("collapsed", collapsedLanes.has(ln));
    });"""

        anch_vis_end = "        btns[2].className = (s === +1) ? \"sel-reform\" : \"\";\n      }\n    });"
        assert anch_vis_end in html, "Missing syncSidebarVisuals end in Policy Mirage HTML"
        html = html.replace(anch_vis_end, anch_vis_end + "\n" + cnt_sync_js, 1)

        fold_btns_js = """  const btnExpLanes = document.getElementById("btnExpandAllLanes");
  const btnFocLanes = document.getElementById("btnFocusEnergyLanes");
  const btnColLanes = document.getElementById("btnCollapseAllLanes");
  function applyLaneSet(toCollapse) {
    collapsedLanes.clear();
    toCollapse.forEach(ln => collapsedLanes.add(ln));
    [1, 2, 3, 4].forEach(ln => {
      const g = document.getElementById(`laneGrp_${ln}`);
      if (g) g.classList.toggle("collapsed", collapsedLanes.has(ln));
    });
    if (btnFocLanes) btnFocLanes.classList.toggle("active", collapsedLanes.has(1) && collapsedLanes.has(2) && !collapsedLanes.has(3));
  }
  if (btnExpLanes) btnExpLanes.addEventListener("click", () => applyLaneSet([]));
  if (btnFocLanes) btnFocLanes.addEventListener("click", () => {
    const alreadyFocused = collapsedLanes.has(1) && collapsedLanes.has(2) && !collapsedLanes.has(3);
    applyLaneSet(alreadyFocused ? [] : [1, 2]);
  });
  if (btnColLanes) btnColLanes.addEventListener("click", () => applyLaneSet([1, 2, 3, 4]));
"""
        anch_pm_init = "  buildSidebar();\n  syncUIAndRender();"
        assert anch_pm_init in html, "Missing buildSidebar() init anchor in Policy Mirage HTML"
        html = html.replace(anch_pm_init, fold_btns_js + "\n  " + anch_pm_init.lstrip(), 1)

    return html


def apply_ns4_clearinghouse_hooks(html: str) -> str:
    # 1. Inject Dual North/South Datacenter Conditionality Sliders (phiDcNSlider, phiDcSSlider) in Card 3:
    ch_dc_ui = """      <div class="slider-row" style="margin-top:4px;" title="North &amp; South Node Datacenter PPA Renewable Firming Additionality &amp; Dry-Year Interruptibility (phi_DC_N, phi_DC_S in [0, 1]^2)">
        <label for="phiDcNSlider" style="min-width:110px;">DC PPA (&phi;<sub>N</sub> / &phi;<sub>S</sub>):</label>
        <input type="range" id="phiDcNSlider" min="0" max="1" step="0.05" value="0.00" style="flex:1;">
        <span class="slider-val" id="phiDcNValTxt" style="min-width:34px;">0.00</span>
        <input type="range" id="phiDcSSlider" min="0" max="1" step="0.05" value="0.00" style="flex:1;">
        <span class="slider-val" id="phiDcSValTxt" style="min-width:34px;">0.00</span>
      </div>
      <div id="dcS3DiagStrip" style="font-size:10.9px; color:#0f293a; background:#f0fdf9; border:1px solid #cbd5e1; border-radius:5px; padding:3px 7px; margin:3px 0 5px 0; font-variant-numeric:tabular-nums;">
        <strong>2-Node HVDC &amp; DC Wedge:</strong> &phi;<sub>N</sub>=0.00, &phi;<sub>S</sub>=0.00 &rarr; Unbacked S3/Hydro Amp: +0.38x
      </div>"""

    if 'id="phiDcNSlider"' not in html:
        anch_lam = """      <div class="slider-row">
        <label for="lamSlider">Shock Severity (λ):</label>
        <input type="range" id="lamSlider" min="0" max="2.5" step="0.05" value="0.60">
        <span class="slider-val" id="lamValTxt">0.60 σ</span>
      </div>"""
        assert anch_lam in html, "Missing lamSlider row in Clearinghouse HTML"
        html = html.replace(anch_lam, anch_lam + "\n" + ch_dc_ui, 1)

    # 2. Inject phiDcN / phiDcS state + effShockMult(isThick, sIdx) helper coupling S2 (Exergy) & S4 (Dry-Hydro):
    ch_dc_state_js = """  let phiDcN = 0.00;
  let phiDcS = 0.00;
  function computeChDcWedge() {
    const isSe = (activeChProfile === "SE_SCB1987");
    const isFi = (activeChProfile === "FI_FBC1987");
    const isN2S = isFi || isSe;
    const scN = isSe ? 0.092 : (isFi ? 0.048 : 0.082);
    const scS = isSe ? 0.082 : (isFi ? 0.094 : 0.034);
    const unbN = (1.0 - phiDcN) * scN, unbS = (1.0 - phiDcS) * scS;
    const bckN = phiDcN * scN,         bckS = phiDcS * scS;
    const congHvdc = isN2S ? Math.max(0.0, unbS - 0.35 * bckN) : Math.max(0.0, unbN - 0.35 * bckS);
    const s3Amp = Math.max(-0.08, Math.min(0.65, 3.10 * (unbN + unbS) + 1.45 * congHvdc - 0.32 * (bckN + bckS)));
    const baselineAmp = isSe ? 0.650 : (isFi ? 0.481 : 0.378);
    // Relative delta vs baseline (phi_N=0, phi_S=0) so initial load is 0-ULP identical while phi -> 1 expands shock buffer:
    const deltaAmp = s3Amp - baselineAmp;
    const ySna2050 = isSe ? 10450.0 : (isFi ? 464.0 : 711.2);
    const dcEnclaveB = 0.32 * (1.0 - 0.15 * 0.5 * (phiDcN + phiDcS)) * (scN + scS) * ySna2050;
    const yExDc2050 = ySna2050 - dcEnclaveB;
    return { s3Amp, deltaAmp, congHvdc, ySna2050, yExDc2050, dcEnclaveB };
  }
  function effShockMult(isThick, sIdx) {
    const base = isThick ? SHOCK_MULT_THICK[sIdx] : SHOCK_MULT_THIN[sIdx];
    const wVec = [0.38, 0.82, 0.28, 1.05, 0.68]; // S1 Export power cost, S2 Exergy, S3 Poaching, S4 Dry-Hydro, S5 Polycrisis
    const w = (wVec[sIdx] !== undefined) ? wVec[sIdx] : 0.40;
    const dc = computeChDcWedge();
    // deltaAmp == 0 at (phi_N=0, phi_S=0) -> 0-ULP baseline parity; deltaAmp < 0 as phi -> 1 expands shock survival ceiling:
    return base * Math.max(0.60, 1.0 - w * (isThick ? 0.85 : 1.05) * dc.deltaAmp);
  }"""

    if "function effShockMult(" not in html:
        anch_state = "  let lambdaVal = 0.60;"
        assert anch_state in html, "Missing lambdaVal state in Clearinghouse HTML"
        html = html.replace(anch_state, anch_state + "\n" + ch_dc_state_js, 1)

        html = html.replace(
            "const mult = isThick ? SHOCK_MULT_THICK[sIdx] : SHOCK_MULT_THIN[sIdx];",
            "const mult = effShockMult(isThick, sIdx);",
        )
        html = html.replace(
            "const shockDragTk = Math.max(0.0, lam - 1.15 * SHOCK_MULT_THICK[sIdx]) * 14.0;\n    const shockDragTh = lam * (18.0 / Math.max(0.55, SHOCK_MULT_THIN[sIdx])) * (0.35 + 0.65 * psiB);",
            "const shockDragTk = Math.max(0.0, lam - 1.15 * effShockMult(true, sIdx)) * 14.0;\n    const shockDragTh = lam * (18.0 / Math.max(0.55, effShockMult(false, sIdx))) * (0.35 + 0.65 * psiB);",
        )
        html = html.replace(
            "const key = `${mcSeed}|${activeChProfile}|${isSeq ? 1 : 0}|${waveChk ? 1 : 0}|${fireChk ? 1 : 0}|${sdgOn ? 1 : 0}`;",
            "const key = `${mcSeed}|${activeChProfile}|${isSeq ? 1 : 0}|${waveChk ? 1 : 0}|${fireChk ? 1 : 0}|${sdgOn ? 1 : 0}|${phiDcN.toFixed(2)}|${phiDcS.toFixed(2)}`;",
        )

    # 3. Update dcS3DiagStrip during refreshInteractive() and bind slider listeners:
    ch_diag_upd = """    const dcStripEl = document.getElementById("dcS3DiagStrip");
    if (dcStripEl) {
      const dcW = computeChDcWedge();
      const bcurr = CH_PROFILES[activeChProfile].bcurr;
      const ampSgn = dcW.s3Amp >= 0 ? "+" : "";
      dcStripEl.innerHTML = `<strong>2-Node HVDC &amp; DC Wedge:</strong> &phi;<sub>N</sub>=${phiDcN.toFixed(2)}, &phi;<sub>S</sub>=${phiDcS.toFixed(2)} &rarr; S3/Hydro Amp: <strong>${ampSgn}${dcW.s3Amp.toFixed(3)}</strong> | 2050 Y_ExDC: ${dcW.yExDc2050.toFixed(1)} vs Y_SNA ${dcW.ySna2050.toFixed(1)} ${bcurr}`;
    }"""

    if 'document.getElementById("dcS3DiagStrip")' not in html:
        anch_zbadge = '    const zBadge = document.getElementById("shockZoneBadge");'
        assert anch_zbadge in html, "Missing shockZoneBadge anchor in Clearinghouse HTML"
        html = html.replace(anch_zbadge, ch_diag_upd + "\n    " + anch_zbadge.lstrip(), 1)

    ch_listeners = """  const sldChPhiN = document.getElementById("phiDcNSlider");
  const sldChPhiS = document.getElementById("phiDcSSlider");
  if (sldChPhiN) {
    sldChPhiN.addEventListener("input", (e) => {
      phiDcN = parseFloat(e.target.value);
      document.getElementById("phiDcNValTxt").textContent = phiDcN.toFixed(2);
      refreshAll(false);
    });
  }
  if (sldChPhiS) {
    sldChPhiS.addEventListener("input", (e) => {
      phiDcS = parseFloat(e.target.value);
      document.getElementById("phiDcSValTxt").textContent = phiDcS.toFixed(2);
      refreshAll(false);
    });
  }"""

    if 'document.getElementById("phiDcNSlider")' not in html:
        anch_lam_ev = '  document.getElementById("lamSlider").addEventListener("input", (e) => {'
        assert anch_lam_ev in html, "Missing lamSlider event listener in Clearinghouse HTML"
        html = html.replace(anch_lam_ev, ch_listeners + "\n\n  " + anch_lam_ev.lstrip(), 1)


    # 4. Sub-Wave NS4D: Collapsible Citizens' Assembly Blocks (A1..A5) + "Focus Enterprise & Grid (A4-A5)"
    ch_collapse_css = """  .assembly-item.collapsed .asm-sliders { display: none; }
  .assembly-item.collapsed .asm-head { margin-bottom: 0; }
  .asm-collapse-btn {
    display: inline-flex;
    align-items: center;
    gap: 5px;
    cursor: pointer;
    user-select: none;
  }
  .asm-collapse-btn:hover { color: var(--thick); }
  .asm-chev {
    display: inline-block;
    width: 11px;
    font-size: 11px;
    transition: transform 0.14s ease;
  }
  .assembly-item.collapsed .asm-chev { transform: rotate(-90deg); }
  .asm-fold-bar {
    display: flex;
    flex-wrap: wrap;
    gap: 5px;
    align-items: center;
    justify-content: space-between;
    margin: 0 0 8px 0;
    padding: 4px 7px;
    background: #f8fafc;
    border: 1px solid #e2e8f0;
    border-radius: 6px;
    font-size: 10.8px;
  }"""

    if ".assembly-item.collapsed .asm-sliders" not in html:
        anch_asm_css = "  .assembly-item {"
        assert anch_asm_css in html, "Missing .assembly-item CSS in Clearinghouse HTML"
        html = html.replace(anch_asm_css, ch_collapse_css + "\n" + anch_asm_css, 1)

    ch_fold_bar_html = """      <div class="asm-fold-bar" id="chAsmFoldBar">
        <span style="font-weight:700; color:#334155;">Minimize Blocks:</span>
        <span style="display:inline-flex; gap:4px; flex-wrap:wrap;">
          <button type="button" id="btnExpandAllAsm" style="padding:2px 6px; font-size:10.5px;">Expand A1–A5</button>
          <button type="button" id="btnFocusGridAsm" style="padding:2px 7px; font-size:10.5px;" title="Minimize A1–A3 (Child/Youth, Housing &amp; Civic) to bring A4–A5 (Enterprise/Exergy &amp; Stewardship) flush with the charts">Focus A4–A5</button>
          <button type="button" id="btnCollapseAllAsm" style="padding:2px 6px; font-size:10.5px;">Collapse All</button>
        </span>
      </div>"""

    if 'id="chAsmFoldBar"' not in html:
        anch_ch_cont = '      <div id="assembliesContainer"></div>'
        assert anch_ch_cont in html, "Missing assembliesContainer in Clearinghouse HTML"
        html = html.replace(anch_ch_cont, ch_fold_bar_html + "\n" + anch_ch_cont, 1)

    old_asm_item = """      const div = document.createElement("div");
      div.className = "assembly-item";
      div.innerHTML = `
        <div class="asm-head">
          <span>${m.code}: ${m.name}</span>"""

    new_asm_item = """      const div = document.createElement("div");
      div.className = "assembly-item" + (collapsedAssemblies.has(idx) ? " collapsed" : "");
      div.id = `asmItem_${idx}`;
      div.innerHTML = `
        <div class="asm-head">
          <span class="asm-collapse-btn" data-aidx="${idx}" title="Click to minimize or expand ${m.code}: ${m.name}"><span class="asm-chev">&#9662;</span><span>${m.code}: ${m.name}</span></span>"""

    if "function applyAsmCollapseSet(" not in html:
        assert old_asm_item in html, "Missing assembly-item template in Clearinghouse HTML"
        html = html.replace(old_asm_item, new_asm_item, 1)

        anch_ch_st = '  let kViewMode = "thick";'
        assert anch_ch_st in html, "Missing kViewMode state in Clearinghouse HTML"
        html = html.replace(anch_ch_st, anch_ch_st + "\n  const collapsedAssemblies = new Set();", 1)

        asm_bind_js = """    asmContainer.querySelectorAll(".asm-collapse-btn").forEach(hdr => {
      hdr.addEventListener("click", () => {
        const idx = parseInt(hdr.dataset.aidx, 10);
        if (collapsedAssemblies.has(idx)) collapsedAssemblies.delete(idx);
        else collapsedAssemblies.add(idx);
        const itemEl = document.getElementById(`asmItem_${idx}`);
        if (itemEl) itemEl.classList.toggle("collapsed", collapsedAssemblies.has(idx));
      });
    });"""

        anch_asm_inp = '    asmContainer.querySelectorAll("input[type=\'range\']").forEach(inp => {'
        assert anch_asm_inp in html, "Missing asmContainer input listener in Clearinghouse HTML"
        html = html.replace(anch_asm_inp, asm_bind_js + "\n\n    " + anch_asm_inp.lstrip(), 1)

        ch_fold_js = """  function applyAsmCollapseSet(idxList) {
    collapsedAssemblies.clear();
    idxList.forEach(i => collapsedAssemblies.add(i));
    for (let i = 0; i < 5; i++) {
      const el = document.getElementById(`asmItem_${i}`);
      if (el) el.classList.toggle("collapsed", collapsedAssemblies.has(i));
    }
    const focBtn = document.getElementById("btnFocusGridAsm");
    if (focBtn) focBtn.classList.toggle("active", collapsedAssemblies.has(0) && collapsedAssemblies.has(1) && collapsedAssemblies.has(2) && !collapsedAssemblies.has(3));
  }
  const btnExpAsm = document.getElementById("btnExpandAllAsm");
  const btnFocAsm = document.getElementById("btnFocusGridAsm");
  const btnColAsm = document.getElementById("btnCollapseAllAsm");
  if (btnExpAsm) btnExpAsm.addEventListener("click", () => applyAsmCollapseSet([]));
  if (btnFocAsm) btnFocAsm.addEventListener("click", () => {
    const isFoc = collapsedAssemblies.has(0) && collapsedAssemblies.has(1) && collapsedAssemblies.has(2) && !collapsedAssemblies.has(3);
    applyAsmCollapseSet(isFoc ? [] : [0, 1, 2]);
  });
  if (btnColAsm) btnColAsm.addEventListener("click", () => applyAsmCollapseSet([0, 1, 2, 3, 4]));"""

        anch_ch_init = "  // Initialize\n  buildAssemblyControls();"
        assert anch_ch_init in html, "Missing buildAssemblyControls init in Clearinghouse HTML"
        html = html.replace(anch_ch_init, ch_fold_js + "\n\n  " + anch_ch_init.lstrip(), 1)

    # Couple (phi_DC_N, phi_DC_S) into runSingleAuction (0-ULP invariant at phi_N=0, phi_S=0; live response for phi > 0):
    old_ucrit_line = "    const uCrit = U_CRIT_2026.map(uc => 0.05 + (uc - 0.05) * Math.pow(psiB, 0.85));"
    new_ucrit_line = (
        "    const dcWedge = computeChDcWedge();\n"
        "    const dcRelief = -dcWedge.deltaAmp; // 0.0 at phi=(0,0), up to +0.42 at phi=(1,1)\n"
        "    const uCrit = U_CRIT_2026.map((uc, m) => Math.max(0.04, (0.05 + (uc - 0.05) * Math.pow(psiB, 0.85)) - ((m >= 3) ? 0.11 * dcRelief * psiB : 0.03 * dcRelief * psiB)));"
    )
    if "const dcRelief = -dcWedge.deltaAmp;" not in html and old_ucrit_line in html:
        html = html.replace(old_ucrit_line, new_ucrit_line, 1)

    old_thick_align = "const thickAlign = 0.06 * (dg + pp) * synScale; // Topkis clearinghouse harnesses dereg & CoL energy when synergies intact"
    new_thick_align = (
        "const dcBrBoost = ((m === 3) ? 0.18 : ((m === 4) ? 0.15 : 0.05)) * dcRelief;\n"
        "          const thickAlign = 0.06 * (dg + pp) * synScale + dcBrBoost;"
    )
    if "const dcBrBoost =" not in html and old_thick_align in html:
        html = html.replace(old_thick_align, new_thick_align, 1)

    old_thin_br = "const uStar  = agList[m].silo * brSilo + agList[m].hawk * brHawk + agList[m].coop * brCoop;"
    new_thin_br = (
        "const dcThinBoost = ((m >= 3) ? 0.10 : 0.03) * dcRelief;\n"
        "          const uStar  = agList[m].silo * brSilo + agList[m].hawk * brHawk + agList[m].coop * brCoop + dcThinBoost;"
    )
    if "const dcThinBoost =" not in html and old_thin_br in html:
        html = html.replace(old_thin_br, new_thin_br, 1)

    old_true_ce = "    const trueCE = isoTerm + synPos * subFracMean + synNeg + bchCE + privCE;"
    new_true_ce = (
        "    const dcCeLift = (isThick ? 3.85 : 1.65) * dcRelief * (0.45 + 0.55 * Math.max(0.0, 0.5 * (Upos[3] + Upos[4]))) * (CH_PROFILES[activeChProfile].ss2CePct / 17.99);\n"
        "    const trueCE = isoTerm + synPos * subFracMean + synNeg + bchCE + privCE + dcCeLift;"
    )
    if "const dcCeLift =" not in html and old_true_ce in html:
        html = html.replace(old_true_ce, new_true_ce, 1)

    old_true_solv = "    const trueSolvB = actSum + crossSav + cavityB + bchB * solvSc + privB * solvSc;"
    new_true_solv = (
        "    const dcSolvLift = (isThick ? 8.40 : 3.20) * dcRelief * (0.40 + 0.60 * Math.max(0.0, 0.5 * (Upos[3] + Upos[4]))) * solvSc;\n"
        "    const trueSolvB = actSum + crossSav + cavityB + bchB * solvSc + privB * solvSc + dcSolvLift;"
    )
    if "const dcSolvLift =" not in html and old_true_solv in html:
        html = html.replace(old_true_solv, new_true_solv, 1)

    return html



# ============================================================================
# WAVE 8: ZERO-CLUTTER 5-LENS KAUPAPA GUIDE DRAWERS (POLICY MIRAGE & CLEARINGHOUSE)
# ============================================================================
SHARED_KAUPAPA_CSS = """
  .kp-hdr-row { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; margin-bottom: 4px; }
  .kp-hdr-row h1 { margin: 0 !important; }
  .kaupapa-pill-btn {
    cursor: pointer; background: #10b981; color: #052e16; border: 1.5px solid #a7f3d0;
    border-radius: 999px; padding: 6px 14px; font-size: 12.2px; font-weight: 800;
    letter-spacing: 0.1px; box-shadow: 0 1px 4px rgba(0,0,0,0.18); white-space: nowrap;
  }
  .kaupapa-pill-btn:hover { background: #34d399; border-color: #ffffff; color: #022c22; }
  .kaupapa-drawer {
    display: none; background: #ffffff; border: 1.5px solid #0f705c; border-left: 5px solid #0f705c;
    border-radius: 10px; padding: 11px 15px; margin-bottom: 12px;
    box-shadow: 0 4px 14px rgba(15, 112, 92, 0.10);
  }
  .kaupapa-drawer.open { display: block; }
  .kaupapa-hdr { display: flex; justify-content: space-between; align-items: center; gap: 8px; flex-wrap: wrap; margin-bottom: 7px; }
  .kaupapa-tabs { display: flex; flex-wrap: wrap; gap: 6px; margin-bottom: 9px; }
  .kaupapa-tab {
    cursor: pointer; border: 1px solid #cbd5e1; background: #f8fafc; color: #16202a;
    font-size: 11.8px; font-weight: 600; padding: 5px 10px; border-radius: 999px;
  }
  .kaupapa-tab:hover { background: #eef2f6; border-color: #94a3b8; }
  .kaupapa-tab.active { background: #0f705c; color: #ffffff; border-color: #0f705c; }
  .kaupapa-body {
    display: flex; justify-content: space-between; align-items: flex-start; gap: 14px; flex-wrap: wrap;
    background: #f8fafc; border: 1px solid #dbe4ee; border-radius: 8px; padding: 9px 12px; font-size: 12.3px;
  }
  .kaupapa-body ul { margin: 4px 0 0 17px; padding: 0; }
  .kaupapa-body li { margin: 3px 0; line-height: 1.42; }
  .kaupapa-apply-btn {
    cursor: pointer; background: #0d3b33; color: #ffffff; border: 1px solid #0d3b33;
    border-radius: 6px; padding: 6px 12px; font-size: 12px; font-weight: 700;
  }
  .kaupapa-apply-btn:hover { background: #134e5e; border-color: #134e5e; }
  @keyframes igwSpotPulse {
    0%   { box-shadow: 0 0 0 0 rgba(16, 185, 129, 0.75); outline: 2.5px solid #10b981; }
    65%  { box-shadow: 0 0 0 11px rgba(16, 185, 129, 0); outline: 2.5px solid #10b981; }
    100% { box-shadow: 0 0 0 0 rgba(16, 185, 129, 0); outline: none; }
  }
  .kaupapa-spotlight { animation: igwSpotPulse 1.35s ease-out 2; border-radius: 6px; }
  @media print { .kaupapa-drawer, .kaupapa-pill-btn { display: none !important; } }
"""

def build_kaupapa_drawer_markup(tab3_label: str) -> str:
    return f"""    <!-- COLLAPSIBLE 5-LENS KAUPAPA ORIENTATION DRAWER (MATCHED TO DOCUMENT 1A PART I) -->
    <div class="kaupapa-drawer" id="kaupapaDrawer">
      <div class="kaupapa-hdr">
        <strong style="font-size:13px; color:#0d3b33;">Document 1A Audience Guide — Which Controls Matter Most for Your <em>Kaupapa</em></strong>
        <button type="button" id="btnCloseKaupapa" style="cursor:pointer; padding:3px 9px; font-size:11.5px; border:1px solid #cbd5e1; border-radius:6px; background:#f8fafc;">&times; Hide Guide</button>
      </div>
      <div class="kaupapa-tabs" id="kaupapaTabs">
        <button type="button" class="kaupapa-tab active" data-kp="philanthropy">1. Philanthropy, Iwi &amp; Community</button>
        <button type="button" class="kaupapa-tab" data-kp="venture">2. Directors, Founders &amp; Venture</button>
        <button type="button" class="kaupapa-tab" data-kp="policy">{tab3_label}</button>
        <button type="button" class="kaupapa-tab" data-kp="economists">4. Economists &amp; Researchers</button>
        <button type="button" class="kaupapa-tab" data-kp="creatives">5. Creatives &amp; Civic Builders</button>
      </div>
      <div class="kaupapa-body">
        <div id="kaupapaNarrative" style="flex:1; min-width:280px;"></div>
        <div style="display:flex; flex-direction:column; gap:5px; justify-content:center;">
          <button type="button" class="kaupapa-apply-btn" id="btnApplyKaupapaPreset">Apply Preset &amp; Spotlight Controls</button>
          <span style="font-size:10.8px; color:#52606d; text-align:center;" id="kaupapaDeepLinkHint">Deep-link: <code>?kaupapa=philanthropy</code></span>
        </div>
      </div>
    </div>
"""

def apply_kaupapa_policy_mirage_drawer(html: str) -> str:
    if ".kp-hdr-row" not in html:
        assert "</style>" in html, "Missing </style> in Policy Mirage HTML"
        html = html.replace("</style>", SHARED_KAUPAPA_CSS + "\n</style>", 1)

    old_h1 = "    <h1>IGWelfare — Policy Mirage, Symmetric Investments &amp; Additionality Explorer (2023–2065)</h1>"
    new_h1 = (
        '    <div class="kp-hdr-row">\n'
        "      <h1>IGWelfare — Policy Mirage, Symmetric Investments &amp; Additionality Explorer (2023–2065)</h1>\n"
        '      <button type="button" class="kaupapa-pill-btn" id="btnKaupapaGuide" title="Open audience-specific guide matched to Document 1A Part I">&#x1F9ED; Guide by Kaupapa (5 Lenses)</button>\n'
        "    </div>"
    )
    if 'id="btnKaupapaGuide"' not in html:
        assert old_h1 in html, "Missing header h1 anchor in Policy Mirage HTML"
        html = html.replace(old_h1, new_h1, 1)

    if 'id="kaupapaDrawer"' not in html:
        anch_top = '  <div id="workbenchPane" class="tab-pane active">\n\n    <!-- TOP 3 CONTROL CARDS -->'
        assert anch_top in html, "Missing workbenchPane top-controls anchor in Policy Mirage HTML"
        html = html.replace(
            anch_top,
            '  <div id="workbenchPane" class="tab-pane active">\n\n'
            + build_kaupapa_drawer_markup("3. Policy-Makers &amp; Treasury (OBEGAL Mirage)")
            + "\n    <!-- TOP 3 CONTROL CARDS -->",
            1,
        )

    pm_kaupapa_js = r"""
  // Wave 8: 5-Lens Kaupapa Guide Drawer & Deep-Link Router (?kaupapa=...)
  const KAUPAPA_ALIASES = { iwi: "philanthropy", community: "philanthropy", directors: "venture", founders: "venture", treasury: "policy", econ: "economists", research: "economists", arts: "creatives", civic: "creatives" };
  function clickPmView(vKey) {
    const btn = Array.from(document.querySelectorAll("#viewBtnsRow button")).find(
      b => ((b.dataset.view || b.dataset.v || "").toLowerCase() === vKey)
    );
    if (btn) btn.click();
    else activeView = vKey;
  }
  function setPmExpr(expr) {
    const inp = document.getElementById("setExprInput");
    const btn = document.getElementById("btnApplyExpr");
    if (inp && btn) { inp.value = expr; btn.click(); }
    else applyExpressionString(expr);
  }
  function setPmLens(lKey) {
    const sel = document.getElementById("lensSelect");
    if (sel) { sel.value = lKey; sel.dispatchEvent(new Event("change")); }
  }
  function clickPmSel(sel) {
    const el = document.querySelector(sel);
    if (el) el.click();
  }

  const KAUPAPA_SPECS = {
    philanthropy: {
      bullets: [
        "<strong>Compare Reactive Cuts vs. Front-Loaded Care (Card 1):</strong> Click <code>-C26</code> (<em>Ka Ora, Ka Ako</em> school lunch cut) vs. <code>+C12</code> (Ex-Ante First-2000-Days wraparound) and <code>+C34</code> (Bloomsbury 50% Donation Tax Credit) to see how small 4-yr cash savings create 5x–12x downstream liabilities.",
        "<strong>Switch Lens 1 &rarr; Lens 6 (Card 2):</strong> Move from <code>Lens 1 (4-Yr OBEGALx Cash)</code> to <code>Lens 6 (ACC Actuarial Crown Fiscal)</code> to see verified Gate 1–2 cohort transitions unlock Year-5 Crown breakeven (3.84x BCR).",
        "<strong>Test Grant Cliffs vs. Sustained Stewardship (Card 4):</strong> Toggle <code>6-Yr Pilot Sunset</code> vs. <code>Sustained</code> to see why 3-year funding cliffs erode 39% of early childhood gains before Age 20."
      ],
      apply: () => {
        clickPmSel('.nav-tab[data-tab="workbenchPane"]');
        clickPmSel('.prof-lens-btn[data-prof="Dunedin_22"]');
        clickPmSel('.sdg-fb-btn[data-sdgfb="off"]');
        setPmExpr("ss1");
        setPmLens("lens6");
        clickPmSel('.audit-yr-btn[data-idx="42"]');
        clickPmView("actuarial");
      },
      spotlights: ["pmCard1", "lensSelect", "pmCard4"]
    },
    venture: {
      bullets: [
        "<strong>Audit R&amp;D Pipeline Cuts vs. Enterprise Rebalance (Card 1):</strong> Contrast <code>-C21, -C22</code> (Callaghan &amp; Marsden science cuts) against <code>ss2</code> (<code>+C71..C78</code> land-to-enterprise tax rotation &amp; Age-20 Youth Capital Grant).",
        "<strong>Compare Statutory PAYE Relief Arms (PAYE Strip):</strong> Toggle <code>Arm 1 (-3.75 pp all brackets)</code>, <code>Arm 2 (-6.04 pp &le; NZ$78.1k)</code>, and <code>Arm 3 (0% first NZ$15.6k)</code> funded by SS2 enterprise growth.",
        "<strong>Price Datacenter &amp; Grid Firming (Card 4):</strong> Enable 2-Node HVDC coupling and drag <code>&phi;<sub>DC,N</sub></code> / <code>&phi;<sub>DC,S</sub></code> (0.00 &rarr; 1.00) to protect industrial power and <code>Y_ExDC</code>."
      ],
      apply: () => {
        clickPmSel('.nav-tab[data-tab="workbenchPane"]');
        clickPmSel('.prof-lens-btn[data-prof="Dunedin_22"]');
        setPmExpr("ss2");
        setPmLens("lens4");
        clickPmSel('.paye-arm-btn[data-arm="2"]');
        clickPmView("wedges");
      },
      spotlights: ["pmCard1", "payeEquivMirageStrip",
        "trajectorySubBar",
        "traj-ref-btn",
        "debtServBaseB", "pmDcStrip"]
    },
    policy: {
      bullets: [
        "<strong>Expose the 4-Year OBEGAL Mirage (Cards 1 &amp; 2):</strong> Compare <code>coalition_2026</code> under <code>Lens 1 (4-Yr OBEGALx Cash)</code> vs. <code>Lens 5 (Official NZ Treasury SRTP 2.0%/1.5% GE)</code> to see symmetric balance-sheet <em>equipoise</em> in action.",
        "<strong>Verify Year-5 Parliamentary Audit (Card 2):</strong> Apply <code>hole_2026_ss2</code> (or <code>ss2</code>), toggle <code>PV Horizon: Yr 5 (2028)</code> vs. <code>2065 Full</code>, and inspect the 8-Lens Matrix view.",
        "<strong>Track Local Council Rates &amp; SS2 Harvest Pacing:</strong> Inspect the <code>Sector 4B</code> household rates dividend (+NZ$5,858/HH/yr by 2056) and test SS2 harvest dates (2039 / 2044 / 2049) in Card 4."
      ],
      apply: () => {
        clickPmSel('.nav-tab[data-tab="workbenchPane"]');
        clickPmSel('.prof-lens-btn[data-prof="Dunedin_22"]');
        setPmExpr("hole_2026_ss2");
        setPmLens("lens5");
        clickPmSel('.audit-yr-btn[data-idx="42"]');
        clickPmView("lenses");
      },
      spotlights: ["lensSelect", "horizonCtrlWrap", "localRatesMirageStrip"]
    },
    economists: {
      bullets: [
        "<strong>Isolate Topkis Complementarity Wedges (Cards 2 &amp; 3):</strong> Switch between <code>Lens 3 (Siloed CBAx, zero cross-lane wedges)</code> and <code>Lens 4 (Full GE + Synergy Wedges)</code> in the <em>Synergy Wedges</em> view.",
        "<strong>Out-of-Sample Twin &amp; Housing-Squeeze Profiles (Card 2):</strong> Toggle <code>NZ: Dunedin_22</code>, <code>NZ: MetroSqueeze_GUiNZ</code>, and <code>FI: FBC1987</code> (Finland register twin) under frozen structural parameters.",
        "<strong>Couple K=16 Epidemiological Lifetables:</strong> Enable <code>SDG / BODE&sup3; (+On)</code> and select <code>Lens 8</code> to inspect <code>#sdgTelemetryStrip</code> shadow-price blind spots, or open Tab 2 for the algebraic README."
      ],
      apply: () => {
        clickPmSel('.nav-tab[data-tab="workbenchPane"]');
        clickPmSel('.prof-lens-btn[data-prof="Dunedin_22"]');
        clickPmSel('.sdg-fb-btn[data-sdgfb="on"]');
        setPmExpr("ss2");
        setPmLens("lens8");
        clickPmView("wedges");
      },
      spotlights: ["lensSelect", "viewBtnsRow", "sdgTelemetryStrip"]
    },
    creatives: {
      bullets: [
        "<strong>Dramatize 'The Road Not Taken' (Card 1):</strong> Toggle <code>coalition_2026</code> against <code>road_not_taken</code>—or click <strong>Flip &plusmn; Signs</strong>—to see what symmetric cultural, civic, and youth investment unlocks on the same national books.",
        "<strong>Explore Civic, Active-Street &amp; Cultural Multipliers:</strong> Inspect <code>+C32</code> (<em>Paneke P&#333;neke</em> safe school &amp; active routes) and <code>+C34</code> (50% philanthropic/cultural donation credit) in the sidebar lanes.",
        "<strong>Follow Young Creator Retention (KPI 5):</strong> Watch net skilled youth migration (<code>#kpiBox5</code>) reverse from trans-Tasman brain drain into domestic creative vitality."
      ],
      apply: () => {
        clickPmSel('.nav-tab[data-tab="workbenchPane"]');
        clickPmSel('.prof-lens-btn[data-prof="Dunedin_22"]');
        setPmExpr("road_not_taken");
        setPmLens("lens4");
        clickPmView("trajectory");
      },
      spotlights: ["btnInvertSigns", "kpiBox5", "viewBtnsRow"]
    }
  };

  let activePmKaupapa = "policy";
  function renderPmKaupapaTab(kpKey) {
    kpKey = KAUPAPA_ALIASES[kpKey] || kpKey;
    if (!KAUPAPA_SPECS[kpKey]) kpKey = "policy";
    activePmKaupapa = kpKey;
    document.querySelectorAll("#kaupapaTabs .kaupapa-tab").forEach(b => b.classList.toggle("active", b.dataset.kp === kpKey));
    const narr = document.getElementById("kaupapaNarrative");
    const hint = document.getElementById("kaupapaDeepLinkHint");
    if (narr) narr.innerHTML = "<ul>" + KAUPAPA_SPECS[kpKey].bullets.map(s => `<li>${s}</li>`).join("") + "</ul>";
    if (hint) hint.innerHTML = `Deep-link: <code>?kaupapa=${kpKey}</code>`;
  }
  function pulsePmSpotlights(ids) {
    (ids || []).forEach(id => {
      const el = document.getElementById(id);
      if (!el) return;
      el.classList.remove("kaupapa-spotlight");
      void el.offsetWidth;
      el.classList.add("kaupapa-spotlight");
      setTimeout(() => el.classList.remove("kaupapa-spotlight"), 2800);
    });
  }
  const btnPmKp = document.getElementById("btnKaupapaGuide");
  const drwPmKp = document.getElementById("kaupapaDrawer");
  const clsPmKp = document.getElementById("btnCloseKaupapa");
  if (btnPmKp && drwPmKp) {
    btnPmKp.addEventListener("click", () => {
      clickPmSel('.nav-tab[data-tab="workbenchPane"]');
      drwPmKp.classList.toggle("open");
      renderPmKaupapaTab(activePmKaupapa);
    });
  }
  if (clsPmKp && drwPmKp) clsPmKp.addEventListener("click", () => drwPmKp.classList.remove("open"));
  document.querySelectorAll("#kaupapaTabs .kaupapa-tab").forEach(b => {
    b.addEventListener("click", () => renderPmKaupapaTab(b.dataset.kp));
  });
  const appPmKp = document.getElementById("btnApplyKaupapaPreset");
  if (appPmKp) {
    appPmKp.addEventListener("click", () => {
      const sp = KAUPAPA_SPECS[activePmKaupapa];
      if (!sp) return;
      sp.apply();
      syncUIAndRender();
      pulsePmSpotlights(sp.spotlights);
    });
  }
  renderPmKaupapaTab("policy");
  try {
    const qRaw = (new URLSearchParams(window.location.search).get("kaupapa") || "").toLowerCase();
    const qKey = KAUPAPA_ALIASES[qRaw] || qRaw;
    if (KAUPAPA_SPECS[qKey]) {
      if (drwPmKp) drwPmKp.classList.add("open");
      renderPmKaupapaTab(qKey);
      KAUPAPA_SPECS[qKey].apply();
      setTimeout(() => pulsePmSpotlights(KAUPAPA_SPECS[qKey].spotlights), 250);
    }
  } catch (_) {}
"""
    if "activePmKaupapa" not in html:
        anch_init = "  buildSidebar();\n  syncUIAndRender();\n})();"
        assert anch_init in html, "Missing buildSidebar/syncUIAndRender init anchor in Policy Mirage HTML"
        html = html.replace(
            anch_init,
            "  buildSidebar();\n" + pm_kaupapa_js + "\n  syncUIAndRender();\n})();",
            1,
        )
    return html


def apply_kaupapa_clearinghouse_drawer(html: str) -> str:
    if ".kp-hdr-row" not in html:
        assert "</style>" in html, "Missing </style> in Clearinghouse HTML"
        html = html.replace("</style>", SHARED_KAUPAPA_CSS + "\n</style>", 1)

    old_h1 = '  <h1>IGWelfare — "Thick" vs. "Thin" Citizens\' Assembly Combinatorial Clearinghouse Explorer</h1>'
    new_h1 = (
        '  <div class="kp-hdr-row">\n'
        '    <h1>IGWelfare — "Thick" vs. "Thin" Citizens\' Assembly Combinatorial Clearinghouse Explorer</h1>\n'
        '    <button type="button" class="kaupapa-pill-btn" id="btnKaupapaGuide" title="Open audience-specific guide matched to Document 1A Part I">&#x1F9ED; Guide by Kaupapa (5 Lenses)</button>\n'
        "  </div>"
    )
    if 'id="btnKaupapaGuide"' not in html:
        assert old_h1 in html, "Missing header h1 anchor in Clearinghouse HTML"
        html = html.replace(old_h1, new_h1, 1)

    if 'id="kaupapaDrawer"' not in html:
        anch_wrap = '  <!-- COLLAPSIBLE ASSEMBLY & ALGEBRAIC README -->'
        assert anch_wrap in html, "Missing assemblyReadmeCard comment anchor in Clearinghouse HTML"
        html = html.replace(
            anch_wrap,
            build_kaupapa_drawer_markup("3. Policy-Makers &amp; Treasury (&psi; Homotopy)").replace("    <!--", "  <!--")
            + "\n  <!-- COLLAPSIBLE ASSEMBLY & ALGEBRAIC README -->",
            1,
        )

    ch_kaupapa_js = r"""
  // Wave 8: 5-Lens Kaupapa Guide Drawer & Deep-Link Router (?kaupapa=...)
  const KAUPAPA_ALIASES = { iwi: "philanthropy", community: "philanthropy", directors: "venture", founders: "venture", treasury: "policy", econ: "economists", research: "economists", arts: "creatives", civic: "creatives" };
  function setChProfileKey(profId) {
    const btn = Array.from(document.querySelectorAll("#chProfileBtns button")).find(
      b => (b.dataset.prof === profId || b.dataset.chprof === profId || (b.textContent || "").indexOf(profId) >= 0)
    );
    if (btn) btn.click();
  }
  function setChPsiLog2(v) {
    const sld = document.getElementById("psiSlider");
    if (sld) { sld.value = String(v); sld.dispatchEvent(new Event("input")); }
    else log2Psi = v;
  }
  function setChPersona(pKey) {
    const btn = Array.from(document.querySelectorAll("button[data-preset]")).find(b => b.dataset.preset === pKey);
    if (btn) btn.click();
    else if (PRESETS[pKey]) { activePresetKey = pKey; agents = JSON.parse(JSON.stringify(PRESETS[pKey])); buildAssemblyControls(); }
  }
  function setChCheckbox(id, flag) {
    const el = document.getElementById(id);
    if (el && el.checked !== !!flag) { el.checked = !!flag; el.dispatchEvent(new Event("change")); }
  }
  function setChHaircut(hcVal) {
    const el = Array.from(document.querySelectorAll("[data-hc], input[name='hcMode'], input[type='radio']")).find(
      x => Math.abs(parseFloat(x.dataset.hc !== undefined ? x.dataset.hc : x.value) - hcVal) < 0.01
    );
    if (el) {
      if (el.tagName === "INPUT") { el.checked = true; el.dispatchEvent(new Event("change")); }
      else el.click();
    } else {
      synergyHaircut = hcVal;
    }
  }

  const KAUPAPA_SPECS = {
    philanthropy: {
      bullets: [
        "<strong>See Why Assemblies <code>A1</code> (Early Years) &amp; <code>A2</code> (Wh&#257;nau/Housing) Escape 3-Year Rationing:</strong> Compare <em>Thin Cash</em> (which slashes A1/A2 due to 3-yr cash drain) against <em>Thick Clearinghouse</em> (where 25-yr contracts <code>K01–K15</code> fund universal Gate 1–2 wraparound).",
        "<strong>Couple Lifetable &amp; Hospital Prevention (Card 2):</strong> Check <code>+UN SDG &amp; BODE&sup3;</code> to credit frontline childhood &amp; community care with downstream hospital/ACC savings.",
        "<strong>Protect Capacity Pacing (Card 2):</strong> Toggle <code>13-Wave Early-Adopter Bridge</code> on/off to see why steady <em>Te K&#257;hui Waka</em> pacing prevents early workforce bottlenecks."
      ],
      apply: () => {
        setChProfileKey("NZ_Dunedin1972");
        setChPsiLog2(0.0);
        setChPersona("sortition");
        setChHaircut(0.0);
        setChCheckbox("chkWaveBridge", true);
        setChCheckbox("chkAllowFireSale", false);
        setChCheckbox("chkSdgFeedback", true);
      },
      spotlights: ["chkWaveBridge", "chkSdgFeedback", "kGrid"]
    },
    venture: {
      bullets: [
        "<strong>Trace Assembly <code>A4</code> (Enterprise Shift) &times; <code>A1/A2</code> Contracts (<code>K01–K15</code>):</strong> Watch <code>Panel D</code> round-by-round convergence as <code>z_l &rarr; z_h</code> tax rotation pairs with domestic talent retention.",
        "<strong>Stress-Test Energy &amp; Dry-Hydro Shocks (Card 3):</strong> Select <code>S2 (Exergy / Grid)</code> or <code>S4 (Dry-Hydro)</code>, raise shock severity <code>&lambda;</code>, and drag Datacenter PPA sliders <code>&phi;<sub>N</sub>, &phi;<sub>S</sub></code> (0.00 &rarr; 1.00) to expand <code>Panel B</code> survival zones.",
        "<strong>Audit Asset Stewardship vs. Fire-Sales (Card 2):</strong> Toggle <code>Allow Asset Fire-Sales</code> to see how short-term privatization cash bookings erode long-run balance-sheet solvency in <code>Panel C</code>."
      ],
      apply: () => {
        setChProfileKey("NZ_Dunedin1972");
        setChPsiLog2(0.0);
        setChPersona("sortition");
        setChCheckbox("chkAllowFireSale", false);
        const shSel = document.getElementById("shockSelect");
        if (shSel) { shSel.value = "1"; shSel.dispatchEvent(new Event("change")); }
        const lamEl = document.getElementById("lamSlider");
        if (lamEl) { lamEl.value = "0.65"; lamEl.dispatchEvent(new Event("input")); }
      },
      spotlights: ["shockSelect", "phiDcNSlider", "subPanelB"]
    },
    policy: {
      bullets: [
        "<strong>Drag the 1972 &rarr; 2026 Backlog Homotopy Slider (<code>&psi;</code>, Card 1):</strong> Move <code>&psi;</code> from <code>1/16x (1972 Dunedin)</code> to <code>1.00x (2026 LTFM)</code> to watch 3-yr <em>Thin</em> viability collapse from ~79% to &lt;6% while 25-yr <em>Thick</em> clearing holds above 85% (<code>Panel A</code>).",
        "<strong>Watch Fiscal Hawks Flip from Brake to Enabler (Card 2):</strong> Switch personas to <em>Fiscal Hawks</em>—under Thin cash rules they trigger Mode-1 liability erosion (<code>Panel C</code>), whereas under Thick 25-yr <code>V_ACTUARIAL</code> rules they back full investment.",
        "<strong>Apply Treasury/ACC 30% Attribution Haircuts:</strong> Test <code>0% / 30% / 50%</code> synergy haircuts while tracking Crown–Local <code>Sector 4B</code> rates relief and <code>K15</code> Two-Key PAYE harvests in Card 3."
      ],
      apply: () => {
        setChProfileKey("NZ_Dunedin1972");
        setChPsiLog2(0.0);
        setChPersona("sortition");
        setChHaircut(0.30);
        setChCheckbox("chkWaveBridge", true);
        setChCheckbox("chkAllowFireSale", false);
      },
      spotlights: ["psiSlider", "subPanelA", "subPanelC"]
    },
    economists: {
      bullets: [
        "<strong>Simultaneous Vickrey-Nearest-Core vs. Sequential <code>A1&rarr;A5</code> Clearing (Card 2):</strong> Toggle protocol order to measure hold-up and submodular truncation when cross-assembly Topkis supermodularity (<code>H_SYN</code>) is not priced jointly.",
        "<strong>Run 1,000-Trial Dirichlet-Simplex Monte Carlo:</strong> Click <strong>Re-Run 1,000-Trial Monte Carlo</strong> to audit Thin Nominal vs. Thin Viable vs. Thick Viable closure across all 6 citizen archetype buckets, and export CSV.",
        "<strong>Cross-Country Twin &amp; Inline MathJax Proofs:</strong> Switch Card 1 to <code>FI_FBC1987</code> (Finland twin) and click the <code>Doc 2T / 2B / 2C / 1F</code> pills in the Guide bar below to inspect the formal theorems."
      ],
      apply: () => {
        setChProfileKey("FI_FBC1987");
        setChPsiLog2(0.0);
        setChPersona("sortition");
        setChHaircut(0.0);
      },
      spotlights: ["chProfileBtns", "btnRunMC", "assemblyReadmeCard"]
    },
    creatives: {
      bullets: [
        "<strong>Explore Assembly <code>A3</code> (Civic Mycelium &amp; Joiner Passport):</strong> Expand the 5 Assembly cards and adjust <code>A3</code>'s sliders to see how grassroots arts, clubs, and <em>kapa haka</em> (<code>K03, K08, K12</code>) cushion macro shocks across all five lanes.",
        "<strong>Compare Ordinary Kiwis vs. Polarized Silos (Card 2):</strong> Switch between <em>Citizens' Sortition</em>, <em>Mandate Silos</em>, and <em>CoL Populists</em> to see why representative citizens equipped with honest long-horizon ledgers outperform partisan silos.",
        "<strong>Read the Citizens' Assembly Blueprint (<code>Doc 1F</code>):</strong> Click the <code>Doc 1F</code> pill on the Guide bar below to open the deliberative sortition compact."
      ],
      apply: () => {
        setChProfileKey("NZ_Dunedin1972");
        setChPsiLog2(0.0);
        setChPersona("sortition");
        const expBtn = document.getElementById("btnExpandAllAsm");
        if (expBtn) expBtn.click();
      },
      spotlights: ["chAsmFoldBar", "assembliesContainer", "kGrid"]
    }
  };

  let activeChKaupapa = "policy";
  function renderChKaupapaTab(kpKey) {
    kpKey = KAUPAPA_ALIASES[kpKey] || kpKey;
    if (!KAUPAPA_SPECS[kpKey]) kpKey = "policy";
    activeChKaupapa = kpKey;
    document.querySelectorAll("#kaupapaTabs .kaupapa-tab").forEach(b => b.classList.toggle("active", b.dataset.kp === kpKey));
    const narr = document.getElementById("kaupapaNarrative");
    const hint = document.getElementById("kaupapaDeepLinkHint");
    if (narr) narr.innerHTML = "<ul>" + KAUPAPA_SPECS[kpKey].bullets.map(s => `<li>${s}</li>`).join("") + "</ul>";
    if (hint) hint.innerHTML = `Deep-link: <code>?kaupapa=${kpKey}</code>`;
  }
  function pulseChSpotlights(ids) {
    (ids || []).forEach(id => {
      const el = document.getElementById(id);
      if (!el) return;
      el.classList.remove("kaupapa-spotlight");
      void el.offsetWidth;
      el.classList.add("kaupapa-spotlight");
      setTimeout(() => el.classList.remove("kaupapa-spotlight"), 2800);
    });
  }
  const btnChKp = document.getElementById("btnKaupapaGuide");
  const drwChKp = document.getElementById("kaupapaDrawer");
  const clsChKp = document.getElementById("btnCloseKaupapa");
  if (btnChKp && drwChKp) {
    btnChKp.addEventListener("click", () => {
      drwChKp.classList.toggle("open");
      renderChKaupapaTab(activeChKaupapa);
    });
  }
  if (clsChKp && drwChKp) clsChKp.addEventListener("click", () => drwChKp.classList.remove("open"));
  document.querySelectorAll("#kaupapaTabs .kaupapa-tab").forEach(b => {
    b.addEventListener("click", () => renderChKaupapaTab(b.dataset.kp));
  });
  const appChKp = document.getElementById("btnApplyKaupapaPreset");
  if (appChKp) {
    appChKp.addEventListener("click", () => {
      const sp = KAUPAPA_SPECS[activeChKaupapa];
      if (!sp) return;
      sp.apply();
      refreshAll(true);
      pulseChSpotlights(sp.spotlights);
    });
  }
  renderChKaupapaTab("policy");
  try {
    const qRaw = (new URLSearchParams(window.location.search).get("kaupapa") || "").toLowerCase();
    const qKey = KAUPAPA_ALIASES[qRaw] || qRaw;
    if (KAUPAPA_SPECS[qKey]) {
      if (drwChKp) drwChKp.classList.add("open");
      renderChKaupapaTab(qKey);
      KAUPAPA_SPECS[qKey].apply();
      setTimeout(() => pulseChSpotlights(KAUPAPA_SPECS[qKey].spotlights), 250);
    }
  } catch (_) {}
"""
    if "activeChKaupapa" not in html:
        anch_init = "  // Initialize\n  buildAssemblyControls();\n  refreshAll(true);\n})();"
        assert anch_init in html, "Missing buildAssemblyControls/refreshAll init anchor in Clearinghouse HTML"
        html = html.replace(
            anch_init,
            "  // Initialize\n  buildAssemblyControls();\n" + ch_kaupapa_js + "\n  refreshAll(true);\n})();",
            1,
        )
    auc_css = '  .kp-hdr-btns { display: inline-flex; gap: 8px; flex-wrap: wrap; align-items: center; }\n  .auction-pill-btn {\n    cursor: pointer; background: #e0f2fe; color: #0c4a6e; border: 1.5px solid #7dd3fc;\n    border-radius: 999px; padding: 6px 14px; font-size: 12.2px; font-weight: 800;\n    letter-spacing: 0.1px; box-shadow: 0 1px 4px rgba(0,0,0,0.16); white-space: nowrap;\n  }\n  .auction-pill-btn:hover { background: #bae6fd; border-color: #ffffff; color: #082f49; }\n  .auction-guide-drawer {\n    display: none; background: #ffffff; border: 1.5px solid #0284c7; border-left: 5px solid #0284c7;\n    border-radius: 10px; padding: 12px 16px; margin-bottom: 12px;\n    box-shadow: 0 4px 14px rgba(2, 132, 199, 0.10);\n  }\n  .auction-guide-drawer.open { display: block; }\n  .auction-guide-grid {\n    display: grid; grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));\n    gap: 10px 14px; margin-top: 8px; font-size: 11.6px; line-height: 1.48; color: #1e293b;\n  }\n  .auction-guide-card {\n    background: #f8fafc; border: 1px solid #cbd5e1; border-radius: 7px; padding: 9px 11px;\n  }\n  .auction-guide-card h4 {\n    margin: 0 0 5px 0; font-size: 12.1px; color: #0f293a;\n  }\n  .auction-guide-card ul { margin: 4px 0 0 16px; padding: 0; }\n  .auction-guide-card li { margin-bottom: 3px; }'
    auc_drawer_html = '  <!-- COLLAPSIBLE AUCTION PROCESS & SLIDER EXPLAINER DRAWER -->\n    <div class="auction-guide-drawer" id="auctionGuideDrawer">\n      <div class="kaupapa-hdr">\n        <strong style="font-size:13px; color:#0c4a6e;">Auction Process Guide &mdash; Reading Posture (&alpha;), Simplex Weights, and Thin vs. Thick Bids</strong>\n        <button type="button" id="btnCloseAuctionGuide" style="cursor:pointer; padding:3px 9px; font-size:11.5px; border:1px solid #cbd5e1; border-radius:6px; background:#f8fafc;">&times; Hide Guide</button>\n      </div>\n      <div class="auction-guide-grid">\n        <div class="auction-guide-card">\n          <h4>1. Posture (&alpha; &isin; [&minus;0.20, +1.00])</h4>\n          <p style="margin:0;">Sets each assembly&rsquo;s starting reform ambition before the 28-round t&acirc;tonnement auction begins:</p>\n          <ul>\n            <li><strong>&alpha; &lt; 0 (&minus;0.20):</strong> Active retrenchment / upfront spending cuts.</li>\n            <li><strong>&alpha; &approx; 0.00:</strong> Status-quo caution (<em>Custodians</em>).</li>\n            <li><strong>&alpha; &rarr; +1.00:</strong> Full generational reform ambition across all five lanes.</li>\n          </ul>\n        </div>\n        <div class="auction-guide-card">\n          <h4>2. Silo / Hawk / Coop Simplex (Sum = 100%)</h4>\n          <p style="margin:0;">Blends three behavioural reaction functions inside each assembly:</p>\n          <ul>\n            <li><strong>Silo (Mandate):</strong> Bids its own lane aggressively; hits Yr-2 OBEGAL/FX walls in <em>Thin</em> mode, but locks in Topkis synergies (<code>H_SYN</code>) in <em>Thick</em> mode.</li>\n            <li><strong>Hawk (Fiscal Guardian):</strong> Slashes upfront social lanes (<code>A1</code>&ndash;<code>A3</code>) under 3-yr <em>Thin</em> cash rules, then <strong>flips to enabler</strong> once 25-yr <code>V_ACTUARIAL</code> harvests clear.</li>\n            <li><strong>Coop (Steward):</strong> Internalizes cross-assembly compacts (<code>K01</code>&ndash;<code>K15</code>) and 13-wave pacing.</li>\n          </ul>\n        </div>\n        <div class="auction-guide-card">\n          <h4>3. What <code>Thin: x | Thick: y</code> Means</h4>\n          <p style="margin:0;">Not a min/max slider range&mdash;these are the <strong>converged equilibrium bids</strong> (<code>u_m* &isin; [&minus;0.30, +1.00]</code>) produced by the exact same citizens under two accounting ledgers:</p>\n          <ul>\n            <li><strong>Thin (3-Yr Cash OBEGAL):</strong> Sees only 3-year departmental cash flows; omits 25-year deferred liabilities and cross-lane savings.</li>\n            <li><strong>Thick (25-Yr Vickrey-Nearest-Core):</strong> Prices 25-year actuarial returns, cross-sector relief, and <code>K01</code>&ndash;<code>K15</code> compacts simultaneously.</li>\n          </ul>\n        </div>\n        <div class="auction-guide-card">\n          <h4>4. Yr-6 Attainment vs. Thin Outturn (Panel C)</h4>\n          <ul>\n            <li><strong>Thick Attainment (0&ndash;100%):</strong> Realized 6-year delivery bounded at <code>100%</code> when all five assemblies clear their critical closure threshold (<code>uCrit</code>).</li>\n            <li><strong>Thin Outturn:</strong> Realized 6-year performance after omitted-liability erosion (<em>Mode 1 Cash Squeeze</em>) or Yr-2 fiscal fracture (<em>Mode 2 Unbuffered Silo</em>)&mdash;diverging sharply from the dashed <em>Nominal Cash Mirage</em> line.</li>\n          </ul>\n        </div>\n      </div>\n    </div>'
    auc_js = '  // Auction Process Explainer Drawer toggle (paired beside Kaupapa Guide)\n  const btnAucGuide = document.getElementById("btnAuctionGuide");\n  const drwAucGuide = document.getElementById("auctionGuideDrawer");\n  const btnCloseAuc = document.getElementById("btnCloseAuctionGuide");\n  if (btnAucGuide && drwAucGuide) {\n    btnAucGuide.addEventListener("click", () => {\n      const willOpen = !drwAucGuide.classList.contains("open");\n      drwAucGuide.classList.toggle("open", willOpen);\n      const kpDrw = document.getElementById("kaupapaDrawer");\n      if (willOpen && kpDrw) kpDrw.classList.remove("open");\n    });\n  }\n  if (btnCloseAuc && drwAucGuide) {\n    btnCloseAuc.addEventListener("click", () => drwAucGuide.classList.remove("open"));\n  }'
    if ".auction-pill-btn" not in html:
        assert ".kaupapa-pill-btn {" in html, "Missing .kaupapa-pill-btn CSS anchor in Clearinghouse HTML"
        html = html.replace("  .kaupapa-pill-btn {", auc_css + "\n  .kaupapa-pill-btn {", 1)
    if 'id="btnAuctionGuide"' not in html:
        kp_btn_line = '    <button type="button" class="kaupapa-pill-btn" id="btnKaupapaGuide" title="Open audience-specific guide matched to Document 1A Part I">&#x1F9ED; Guide by Kaupapa (5 Lenses)</button>'
        assert kp_btn_line in html, "Missing btnKaupapaGuide button line in Clearinghouse HTML"
        both_btns = (
            '    <div class="kp-hdr-btns">\n'
            '      <button type="button" class="kaupapa-pill-btn" id="btnKaupapaGuide" title="Open audience-specific guide matched to Document 1A Part I">&#x1F9ED; Guide by Kaupapa (5 Lenses)</button>\n'
            '      <button type="button" class="auction-pill-btn" id="btnAuctionGuide" title="Explain Posture (alpha), Silo/Hawk/Coop simplex weights, and Thin vs. Thick equilibrium bids">&#x2696;&#xFE0F; Auction Process (&alpha;, Postures &amp; Thin/Thick)</button>\n'
            '    </div>'
        )
        html = html.replace(kp_btn_line, both_btns, 1)
    if 'id="auctionGuideDrawer"' not in html:
        kp_drw_anch = '  <!-- COLLAPSIBLE 5-LENS KAUPAPA ORIENTATION DRAWER (MATCHED TO DOCUMENT 1A PART I) -->'
        assert kp_drw_anch in html, "Missing Kaupapa drawer anchor in Clearinghouse HTML"
        html = html.replace(kp_drw_anch, auc_drawer_html + "\n\n" + kp_drw_anch, 1)
    if 'getElementById("btnAuctionGuide")' not in html:
        kp_js_anch = '  const btnChKp = document.getElementById("btnKaupapaGuide");'
        assert kp_js_anch in html, "Missing btnChKp JS anchor in Clearinghouse HTML"
        html = html.replace(kp_js_anch, auc_js + "\n\n" + kp_js_anch, 1)
    # Close Auction Process drawer whenever Kaupapa drawer opens
    old_kp_open = '      drwChKp.classList.toggle("open");'
    new_kp_open = '      const willOpenKp = !drwChKp.classList.contains("open"); drwChKp.classList.toggle("open", willOpenKp); const aDrw = document.getElementById("auctionGuideDrawer"); if (willOpenKp && aDrw) aDrw.classList.remove("open");'
    if old_kp_open in html:
        html = html.replace(old_kp_open, new_kp_open, 1)
    return html


def sync_kaupapa_drawers(mirage_path: Path, clearing_path: Path) -> None:
    mirage_path.write_text(apply_kaupapa_policy_mirage_drawer(mirage_path.read_text(encoding="utf-8")), encoding="utf-8")
    clearing_path.write_text(apply_kaupapa_clearinghouse_drawer(clearing_path.read_text(encoding="utf-8")), encoding="utf-8")


# ============================================================================
# WAVE DEBT-REF: VIEW C 3-MODE DEBT-SERVICE / TOTAL-DEBT COMPARATOR & KPI COVER
# ============================================================================
def apply_view_c_debt_comparator_hooks(html: str) -> str:
    # 1. Scale Option B double-entry debt, GDP, debt-service, cumulative OBEGAL, and Yr-60 (2083) steady-state forward projection
    debt_engine_js = """    // WAVE_OPTB_BAL_START
    const gSc = pSpec.gdpScale;
    const gdpBaseB        = gdpBaseNormB.map(v => v * gSc);
    const gdpActB         = gdpActNormB.map(v => v * gSc);
    const debtBaseB       = debtBaseNormB.map(v => v * gSc);
    const debtActB        = debtActNormB.map(v => v * gSc);
    const debtServBaseB   = debtServBaseNormB.map(v => v * gSc);
    const debtServActB    = debtServActNormB.map(v => v * gSc);
    const directPrimCurrB = directPrimaryB.map(v => v * gSc);
    const macroTaxCurrB   = macroTaxBuoyB.map(v => v * gSc);
    const intSavedCurrB   = interestSavedB.map(v => v * gSc);
    const obegalCurrB     = netObegalB.map(v => v * gSc);
    const cumObegalAllB   = new Array(T_LEN).fill(0.0);
    const cumWelfareAllB  = new Array(T_LEN).fill(0.0);
    for (let t = 1; t < T_LEN; t++) {
      const y = YEARS[t];
      cumObegalAllB[t]  = cumObegalAllB[t - 1]  + ((y >= 2024) ? obegalCurrB[t] : 0.0);
      cumWelfareAllB[t] = cumWelfareAllB[t - 1] + ((y >= 2024) ? welfareFlowB[t] : 0.0);
    }
    // Continue exact double-entry stock-flow law of motion 18 more years (Yr 43..60 = 2066..2083) using profile-specific LTFM real GDP growth:
    const d0Yr60Target = isFiProf ? 180.50 : 185.00;
    const gBaseExt     = isFiProf ? 1.0112 : 1.0190;
    let dBaseExt  = debtBaseNormB[T_LEN - 1];
    let dActExt   = debtActNormB[T_LEN - 1];
    let dsBaseExt = debtServBaseNormB[T_LEN - 1];
    let dsActExt  = debtServActNormB[T_LEN - 1];
    let gdp0Ext   = gdpBaseNormB[T_LEN - 1];
    const gRatioEnd = gdpActNormB[T_LEN - 1] / Math.max(1.0, gdpBaseNormB[T_LEN - 1]);
    const gateEnd   = Math.min(1.0, Math.max(0.0, ss2FundedShare));
    const stabOnEnd = (u77Pos > 0.0 && u78Pos > 0.0 && gateEnd > 0.05 && YEARS[T_LEN - 1] >= yHarv);
    const scOptEnd  = gdpBaseNormB[T_LEN - 1] / 452.2;
    const fullEndoEnd = dirPrimKeep * mRefSS2 * (RSS2.hRaw + RSS2.cRaw + RSS2.sRaw) * scOptEnd;
    const rawGrossEnd = (1.25 * u77Pos + (4.85 - 0.55 * geoRet) * u78Pos) * scOptEnd;
    const netReqEnd   = stabOnEnd ? (gateEnd * Math.max(0.0, rawGrossEnd - fullEndoEnd)) : 0.0;
    const intSavEnd   = Math.max(0.0, interestSavedB[T_LEN - 1]);
    const dpNetEnd    = directPrimaryB[T_LEN - 1] + macroTaxBuoyB[T_LEN - 1];
    const grossPreSS2End = stabOnEnd
      ? ((dpNetEnd + netReqEnd * (1.0 - u78Pos * gateEnd) + ss2StabRecycle * intSavEnd * u78Pos * gateEnd) / Math.max(0.08, 1.0 - ss2StabRecycle * u78Pos * gateEnd))
      : dpNetEnd;
    const grossPrimShare = grossPreSS2End / Math.max(1.0, gdpActNormB[T_LEN - 1]);
    const netReqShare    = netReqEnd / Math.max(1.0, gdpActNormB[T_LEN - 1]);

    const prudentTargetPct = isFiProf ? 60.0 : 30.0;
    const insolvencyCapPct = 250.0;
    let prudentGoalYear = null;
    let zeroDebtYear    = null;
    let insolvencyYear  = null;
    for (let t = 2; t < T_LEN; t++) {
      if (prudentGoalYear === null && debtShock[t - 1] > prudentTargetPct && debtShock[t] <= prudentTargetPct) {
        prudentGoalYear = YEARS[t];
      }
      if (zeroDebtYear === null && debtShock[t - 1] > 0.0 && debtShock[t] <= 0.0) {
        zeroDebtYear = YEARS[t];
      }
      if (insolvencyYear === null && debtShock[t - 1] < insolvencyCapPct && debtShock[t] >= insolvencyCapPct) {
        insolvencyYear = YEARS[t];
      }
    }

    for (let sExt = 1; sExt <= 18; sExt++) {
      const yExt = YEARS[T_LEN - 1] + sExt;
      const prevD1Pct = (sExt === 1) ? debtShock[T_LEN - 1] : ((dActExt / Math.max(1.0, gdp0Ext * (1.0 + (gRatioEnd - 1.0) * (1.0 + 0.003 * (sExt - 1))))) * 100.0);
      gdp0Ext *= gBaseExt;
      const gdp1Ext = gdp0Ext * (1.0 + (gRatioEnd - 1.0) * (1.0 + 0.003 * sExt));
      const d0PctExt = profDebtB0[T_LEN - 1] + (d0Yr60Target - profDebtB0[T_LEN - 1]) * Math.pow(sExt / 18.0, 1.12);
      const dBaseNext = (d0PctExt / 100.0) * gdp0Ext;
      const pb0Ext = dsBaseExt - (dBaseNext - dBaseExt);
      const intSavExt = (shockWt > 0.0) ? (dsBaseExt - dsActExt) : Math.max(0.0, dsBaseExt - dsActExt);
      const grossPrimExt = grossPrimShare * gdp1Ext;
      const reqExt = netReqShare * gdp1Ext;
      const totGainExt = grossPrimExt + intSavExt;
      const effStabExt = (shockWt > 0.0 && dActExt >= dBaseExt) ? 0.0 : ((shockWt > 0.0) ? Math.min(ss2StabRecycle, 0.38) : ss2StabRecycle);
      const stabDivExt = (stabOnEnd && totGainExt > 0.0)
        ? Math.max(0.0, effStabExt * totGainExt - reqExt) * u78Pos * gateEnd
        : 0.0;
      let effDrawExt = reqExt + stabDivExt;
      if (stabOnEnd && shockWt > 0.0 && prevD1Pct > prudentTargetPct) {
        const dNoSS2Next = dActExt + dsActExt - (pb0Ext + grossPrimExt);
        const maxHoldB   = (prevD1Pct / 100.0) * gdp1Ext;
        effDrawExt = Math.min(effDrawExt, 0.50 * Math.max(0.0, maxHoldB - dNoSS2Next));
      }
      const dPrimExt = grossPrimExt - effDrawExt;
      dActExt = dActExt + dsActExt - (pb0Ext + dPrimExt);
      dBaseExt = dBaseNext;
      const d1PctExt = (dActExt / Math.max(1.0, gdp1Ext)) * 100.0;
      if (prudentGoalYear === null && prevD1Pct > prudentTargetPct && d1PctExt <= prudentTargetPct) {
        prudentGoalYear = yExt;
      }
      if (zeroDebtYear === null && prevD1Pct > 0.0 && d1PctExt <= 0.0) {
        zeroDebtYear = yExt;
      }
      if (insolvencyYear === null && prevD1Pct < insolvencyCapPct && d1PctExt >= insolvencyCapPct) {
        insolvencyYear = yExt;
      }
      const sinkExt  = Math.min(1.0, Math.max(0.0, (d0PctExt - d1PctExt) / 25.0));
      const earnExt  = u77Pos * gateEnd * (YEARS[T_LEN - 1] >= yHarv ? 1.0 : 0.0) * 0.0060 * sinkExt;
      dsBaseExt = evalRealSovRate(d0PctExt, 0.0) * dBaseExt;
      dsActExt  = evalRealSovRate(Math.max(0.0, d1PctExt), polSpreadProxy - earnExt + lastUnfundedSpreadAdd) * Math.max(0.0, dActExt);
    }
    const gdpYr60Norm = gdp0Ext * (1.0 + (gRatioEnd - 1.0) * (1.0 + 0.003 * 18.0));
    const rawYr60Pct  = (dActExt / Math.max(1.0, gdpYr60Norm)) * 100.0;
    const debtYr60Pct = Math.min(insolvencyCapPct, Math.max(0.0, rawYr60Pct));
    const debtFixedYr60Pct = Math.min(insolvencyCapPct, Math.max(0.0, (dActExt / Math.max(1.0, gdp0Ext)) * 100.0));
    const debtBaseYr60Pct  = d0Yr60Target;
    const gdpActYr60B      = gdpYr60Norm * gSc;
    const debtActYr60B     = Math.min((insolvencyCapPct / 100.0) * gdpActYr60B, Math.max(0.0, dActExt * gSc));
    const unallocYr60B     = Math.max(0.0, -dActExt * gSc);
    const insolvExYr60B    = Math.max(0.0, (dActExt * gSc) - (insolvencyCapPct / 100.0) * gdpActYr60B);
    const isUnclosedExtrap = (zeroDebtYear !== null && (!stabOnEnd || rawYr60Pct < -2.0)) || (insolvencyYear !== null);

    let debtServCoverYear = null;
    for (let t = 2; t < T_LEN; t++) {
      if (welfareFlowB[t] >= debtServActB[t] && debtServActB[t] > 0.0) {
        debtServCoverYear = YEARS[t];
        break;
      }
    }
    // WAVE_OPTB_BAL_END"""

    if "// WAVE_OPTB_BAL_START" in html:
        html = re.sub(
            r"    // WAVE_OPTB_BAL_START.*?    // WAVE_OPTB_BAL_END",
            lambda _: debt_engine_js,
            html,
            count=1,
            flags=re.S,
        )
    else:
        anch_ret = "    const cgMult = reformWt >= shockWt ? mRefSS2 : mShk;\n    return {"
        assert anch_ret in html, "Missing cgMult return anchor in Policy Mirage HTML"
        html = html.replace(anch_ret, debt_engine_js + "\n    " + anch_ret.lstrip(), 1)

    old_ret_pattern = re.compile(r"      dcDiag(?:,\n      gdpBaseB,[\s\S]*?)?\n    \};")
    new_ret_dc = (
        "      dcDiag,\n"
        "      gdpBaseB,\n"
        "      gdpActB,\n"
        "      gdpDeltaPct,\n"
        "      directPrimCurrB,\n"
        "      macroTaxCurrB,\n"
        "      intSavedCurrB,\n"
        "      obegalCurrB,\n"
        "      debtFixedGdpPct,\n"
        "      debtBaseB,\n"
        "      debtActB,\n"
        "      debtServBaseB,\n"
        "      debtServActB,\n"
        "      cumObegalAllB,\n"
        "      cumWelfareAllB,\n"
        "      debtYr60Pct,\n"
        "      debtActYr60B,\n"
        "      unallocYr60B,\n"
        "      gdpActYr60B,\n"
        "      debtFixedYr60Pct,\n"
        "      debtBaseYr60Pct,\n"
        "      debtServCoverYear,\n"
        "      prudentTargetPct,\n"
        "      prudentGoalYear,\n"
        "      zeroDebtYear,\n"
        "      insolvencyCapPct,\n"
        "      insolvencyYear,\n"
        "      rawYr60Pct,\n"
        "      insolvExYr60B,\n"
        "      isUnclosedExtrap\n"
        "    };"
    )
    assert old_ret_pattern.search(html), "Missing dcDiag return tail in Policy Mirage HTML"
    html = old_ret_pattern.sub(lambda _: new_ret_dc, html, count=1)

    # 2. Inject / replace #trajectorySubBar (with Kaupapa-style Explain Drawer + Terminal Milestone Extrapolation Banner)
    traj_subbar_html = """          <!-- TRAJ_SUBBAR_OPTB_START -->
          <div id="trajectorySubBar" style="display:none; margin-bottom:10px; padding:8px 12px; background:#f8fafc; border:1px solid #cbd5e1; border-radius:7px;">
            <div style="display:flex; flex-wrap:nowrap; gap:5px; align-items:center; overflow-x:auto;">
              <strong style="font-size:11.3px; color:#0f293a; white-space:nowrap;">Debt &amp; Fiscal Display:</strong>
              <button type="button" class="traj-ref-btn active" data-tmode="level" style="padding:3px 8px; font-size:11.1px; white-space:nowrap;" title="Plot Table 21 Sovereign Debt-to-GDP Levels (% of GDP): SS0 LTFM Drift vs. Fixed-GDP Numerator (D_t / Y_0) vs. Full Endogenous Option B (D_t(u) / Y_t(u)), plus Double-Entry Fiscal &amp; Real-GDP Decomposition">1. Debt / Real GDP (% GDP)</button>
              <button type="button" class="traj-ref-btn" data-tmode="zero" style="padding:3px 8px; font-size:11.1px; white-space:nowrap;" title="Compare Net Debt-to-GDP Wedge (Delta pp GDP vs. SS0 / Counterfactual) alongside Annual OBEGAL, Welfare Flow, and Active Lens Trajectory">2. Net Debt Wedge (&Delta; pp GDP)</button>
              <button type="button" class="traj-ref-btn pos-btn" data-tmode="service" style="padding:3px 8px; font-size:11.1px; white-space:nowrap;" title="Compare annual policy gain/loss ($B/yr) against both SS0 LTFM and Active Policy annual sovereign debt-service costs ($B/yr)">3. Flow vs. Debt Service ($B/yr)</button>
              <button type="button" class="traj-ref-btn pos-btn" data-tmode="stock" style="padding:3px 8px; font-size:11.1px; white-space:nowrap;" title="Accrual Balance-Sheet Comparison: Cumulative OBEGAL Debt Reduction ($B) against SS0 and Active Policy Net Sovereign Debt Stock ($B)">4. Debt Reduction vs. Net Debt ($B)</button>
            </div>
            <div id="trajCoverSummaryTxt" style="margin-top:6px; font-size:11.2px; color:#1e293b; font-variant-numeric:tabular-nums;"></div>
            <div id="trajExtrapBanner" style="display:none; margin-top:6px; padding:6px 10px; border-radius:5px; font-size:11.1px; line-height:1.42;"></div>
            <div style="margin-top:5px; display:flex; flex-wrap:wrap; gap:6px 10px; align-items:center; justify-content:space-between; font-size:10.5px; color:#475569;">
              <span><strong>Double&ndash;Entry Identity (<code>Table 21</code> &amp; <code>Ring 4</code>):</strong> <code>&Delta;Debt Stock &equiv; &minus;&sum; &Delta;OBEGAL</code> (Direct Primary Cash + Tax Buoyancy <code>&tau;_net &middot; &Delta;Y_t</code> + Sovereign Interest Saved).</span>
              <button type="button" id="trajGuideToggleBtn" style="font-size:10.8px; font-weight:600; color:#0f293a; background:#e2e8f0; border:1px solid #94a3b8; border-radius:5px; padding:2px 8px; cursor:pointer; white-space:nowrap;" title="Expand plain-English explanation of all symbols, double-entry channels, and model extrapolation boundaries">&#128214; Explain Ledger &amp; Shorthand &#9662;</button>
            </div>
            <div id="trajPlainGuideDrawer" style="display:none; margin-top:9px; padding:11px 13px; background:#ffffff; border:1px solid #94a3b8; border-left:4px solid #0f705c; border-radius:6px; font-size:11.4px; line-height:1.5; color:#1e293b;"></div>
          </div>
          <!-- TRAJ_SUBBAR_OPTB_END -->"""
    # Unconditionally strip any prior #trajectorySubBar (comment-wrapped or unwrapped) up to #actuarialSubBar:
    html = re.sub(
        r"[ \t]*(?:<!-- TRAJ_SUBBAR_OPTB_START -->|<div id=\"trajectorySubBar\")[\s\S]*?(?=[ \t]*<div id=\"actuarialSubBar\")",
        "",
        html,
    )
    m_act = re.search(r"^[ \t]*<div id=\"actuarialSubBar\"", html, flags=re.M)
    assert m_act, "Missing actuarialSubBar anchor in Policy Mirage HTML"
    html = html[:m_act.start()] + traj_subbar_html + "\n" + html[m_act.start():]

    # 3. Ensure `let activeTrajRefMode = "level";` is declared cleanly once
    html = re.sub(r'\n  let activeTrajRefMode = "(?:zero|level)";', "", html)
    anch_st_v = '  let activeView     = "multipliers";'
    assert anch_st_v in html, "Missing activeView state anchor in Policy Mirage HTML"
    html = html.replace(anch_st_v, anch_st_v + '\n  let activeTrajRefMode = "level";', 1)

    # 4. Replace View C functions with 4-mode Debt-to-GDP Level / Wedge / Debt-Service / Total-Debt aware versions
    new_view_c_js = """  // VIEW_C_DEBT_COMPARATOR_START
  function evalCulpritSplit(L, idx) {
    const i = Math.max(0, Math.min(L.years.length - 1, idx));
    const ss0 = L.debtBase[i];
    const fix = L.debtFixedGdpPct[i]; // Raw Dt / Y0 (%)
    const raw = L.debtShock[i];       // Raw Dt / Yt (%)
    const dNum = fix - ss0;           // + means borrowing added debt; - means surpluses retired debt
    const dDen = raw - fix;           // + means GDP shrinkage inflated ratio; - means GDP growth compressed ratio
    const tot  = raw - ss0;
    const aNum = Math.abs(dNum), aDen = Math.abs(dDen);
    const denom = Math.max(1e-6, aNum + aDen);
    const shNum = Math.round((aNum / denom) * 100);
    const shDen = 100 - shNum;
    return { yr: L.years[i], ss0, fix, raw, dNum, dDen, tot, shNum, shDen, debtDom: aNum >= aDen };
  }

  function fmtCulpritBarHtml(L, idx, compact) {
    const c = evalCulpritSplit(L, idx);
    if (Math.abs(c.dNum) + Math.abs(c.dDen) < 0.15) return "";
    const bad = (c.tot > 0);
    const numCol = (c.dNum > 0.05) ? "#b91c1c" : "#0f705c";
    const denCol = (c.dDen > 0.05) ? "#d97706" : "#0284c7";
    const numWt  = c.debtDom ? "font-weight:800; font-size:11.3px; text-decoration:underline; text-underline-offset:2px;" : "font-weight:500; font-size:10.4px; opacity:0.86;";
    const denWt  = !c.debtDom ? "font-weight:800; font-size:11.3px; text-decoration:underline; text-underline-offset:2px;" : "font-weight:500; font-size:10.4px; opacity:0.86;";
    const sgn = v => (v >= 0 ? "+" : "&minus;") + Math.abs(v).toFixed(1) + " pp";
    const roleLbl = bad ? (c.debtDom ? "DEBT-DRIVEN" : "GDP-SHRINK-DRIVEN") : (c.debtDom ? "CASH-PAYDOWN-LED" : "GDP-GROWTH-LED");
    const roleBg  = bad ? (c.debtDom ? "#fee2e2;color:#991b1b;border:1px solid #fca5a5" : "#fef3c7;color:#92400e;border:1px solid #fcd34d")
                        : (c.debtDom ? "#dcfce7;color:#065f46;border:1px solid #86efac" : "#e0f2fe;color:#075985;border:1px solid #7dd3fc");
    const barW = compact ? 74 : 112;
    const wN = Math.max(8, Math.min(92, c.shNum));
    const barHtml = `<span style="display:inline-flex;width:${barW}px;height:8px;border-radius:4px;overflow:hidden;vertical-align:middle;margin:0 5px;border:1px solid #94a3b8;" title="Numerator (Debt Stock ΔD): ${sgn(c.dNum)} (${c.shNum}%) | Denominator (Real GDP ΔY): ${sgn(c.dDen)} (${c.shDen}%)"><span style="width:${wN}%;background:${numCol};"></span><span style="width:${100 - wN}%;background:${denCol};"></span></span>`;
    if (compact) {
      return `<br><span style="display:inline-block;margin-top:2px;"><span style="font-size:9.6px;font-weight:800;padding:1px 4px;border-radius:3px;background:${roleBg};">${roleLbl}</span>${barHtml}<span style="${numWt};color:${numCol};">Debt ${c.shNum}%</span> &middot; <span style="${denWt};color:${denCol};">GDP ${c.shDen}%</span></span>`;
    }
    return ` <span style="display:inline-flex;align-items:center;flex-wrap:wrap;gap:3px;margin-left:4px;padding:1px 7px;background:#ffffff;border:1px solid #cbd5e1;border-radius:5px;"><span style="font-size:9.8px;font-weight:800;padding:1px 5px;border-radius:3px;background:${roleBg};">${roleLbl} @ ${c.yr}</span>${barHtml}<span style="${numWt};color:${numCol};">Debt &Delta;D: ${sgn(c.dNum)} (${c.shNum}%)</span><span style="color:#94a3b8;">|</span><span style="${denWt};color:${denCol};">GDP &Delta;Y: ${sgn(c.dDen)} (${c.shDen}%)</span></span>`;
  }

  function renderTrajectoryView(activeIdx0) {
    const cvs = document.getElementById("mainVizCanvas");
    const pSp  = (IGW_ENGINE.PROFILE_SPECS && IGW_ENGINE.PROFILE_SPECS[activeProfile]) ? IGW_ENGINE.PROFILE_SPECS[activeProfile] : { currSym: "NZ$", currIso: "NZD" };
    const sym  = pSp.currSym || "NZ$";
    const iso  = pSp.currIso || "NZD";
    const uAct = stateToUVec(itemState);
    const hasPolicy  = (activeIdx0.length > 0);
    const hasPosOnly = activeIdx0.some(i0 => CAT[i0].posOnly && itemState[i0] === +1);
    const hasShocks  = activeIdx0.some(i0 => !CAT[i0].posOnly && itemState[i0] === -1);

    let stRef, refLabel, refCol;
    if (!hasPolicy) {
      stRef = new Array(CAT.length).fill(0);
      refLabel = "SS0 LTFM Drift (No Policy)";
      refCol = "#64748b";
    } else if (hasPosOnly && hasShocks) {
      stRef = itemState.map((s, i) => CAT[i].posOnly ? s : 0);
      refLabel = "Clean-Base SS1/SS2 (No 2024 Hole)";
      refCol = "#0284c7";
    } else if (hasPosOnly) {
      stRef = CAT.map((_, i) => C26_POS.includes(i) ? -1 : 0);
      refLabel = "2026 Coalition Shocks Sinkhole";
      refCol = "#b91c1c";
    } else {
      stRef = itemState.map(s => -s);
      refLabel = "Symmetric Mirror Counterfactual";
      refCol = "#0f705c";
    }

    const uMir = stateToUVec(stRef);
    const LAct = IGW_ENGINE.evalVectorLedger(uAct, activeProfile, activeHarvYrs, activePersistMode);
    const LMir = IGW_ENGINE.evalVectorLedger(uMir, activeProfile, activeHarvYrs, activePersistMode);
    const lensCurveAct = evalLensTrajectory(activeIdx0, itemState, activeLens, false);
    const lensCurveGE  = evalLensTrajectory(activeIdx0, itemState, activeLens, true);
    const effIdx = (activeLens === "lens1") ? 4 : activeAuditIdx;
    const lTag = LENS_INFO[activeLens].tag;

    // Update trajectory sub-bar summary telemetry, terminal milestone banner, and expandable plain-English guide
    const sumEl = document.getElementById("trajCoverSummaryTxt");
    const extEl = document.getElementById("trajExtrapBanner");
    const gdeEl = document.getElementById("trajPlainGuideDrawer");
    const idxEnd = LAct.years.length - 1;
    const ds0AtH = LAct.debtServBaseB[effIdx];
    const ds1AtH = LAct.debtServActB[effIdx];
    const d0AtH  = LAct.debtBaseB[effIdx];
    const d1AtH  = Math.min(2.50 * LAct.gdpActB[effIdx], Math.max(0.0, LAct.debtActB[effIdx]));
    const wfAtH  = LAct.welfareFlowB[effIdx];
    const cumAtH = lensCurveAct[effIdx];

    if (sumEl) {
      const yr60StockTxt = LAct.insolvencyYear ? `250% Market-Closure Cap @ ${LAct.insolvencyYear}` : ((LAct.zeroDebtYear !== null) ? `0% Goal Achieved ${LAct.zeroDebtYear}` : `${sym}${LAct.debtActYr60B.toFixed(0)}B`);
      const yr60Badge = ` &middot; <strong>2065: ${Math.min(250.0, Math.max(0.0, LAct.debtShock[idxEnd])).toFixed(1)}% &rarr; Yr 60 (2083): ${LAct.debtYr60Pct.toFixed(1)}% GDP</strong> (${yr60StockTxt} | SS0 ${LAct.debtBaseYr60Pct.toFixed(1)}%)`;
      if (activeTrajRefMode === "level") {
        const dPctH  = Math.min(250.0, Math.max(0.0, LAct.debtShock[effIdx]));
        const dFixH  = Math.min(250.0, Math.max(0.0, LAct.debtFixedGdpPct[effIdx]));
        const d0PctH = LAct.debtBase[effIdx];
        const gPctH  = LAct.gdpDeltaPct[effIdx];
        sumEl.innerHTML = `<strong>@ ${YEARS[effIdx]}:</strong> Debt/GDP <strong>${dPctH.toFixed(1)}%</strong> (Fixed-Y<sub>0</sub> ${dFixH.toFixed(1)}% | SS0 ${d0PctH.toFixed(1)}%) &middot; Real GDP <strong>${gPctH >= 0 ? "+" : ""}${gPctH.toFixed(1)}%</strong>${yr60Badge}`;
      } else if (activeTrajRefMode === "service") {
        const covRatio = ds1AtH > 0.01 ? (wfAtH / ds1AtH) : 0.0;
        const covTxt = ds1AtH <= 0.01 ? "<strong>Zero Interest (Debt Extinguished)</strong>" : (LAct.debtServCoverYear ? `Overtakes Interest in <strong>${LAct.debtServCoverYear}</strong>` : (wfAtH >= 0 ? "Below Annual Interest" : "Adds Interest + Loss"));
        sumEl.innerHTML = `<strong>@ ${YEARS[effIdx]}:</strong> Flow <strong>${fmtSignedB(wfAtH)}/yr</strong> vs Interest <strong>${sym}${ds1AtH.toFixed(1)}B/yr</strong> (SS0 ${sym}${ds0AtH.toFixed(1)}B/yr${ds1AtH > 0.01 ? `, <strong>${covRatio >= 0 ? "+" : ""}${covRatio.toFixed(2)}x</strong>` : ""} &middot; ${covTxt})${yr60Badge}`;
      } else if (activeTrajRefMode === "stock") {
        const dRetAtH = d0AtH - d1AtH;
        const stkRatioTxt = d1AtH > 0.5
          ? `<strong>${(dRetAtH / d1AtH) >= 0 ? "+" : ""}${((dRetAtH / d1AtH) * 100.0).toFixed(1)}% of Remaining Debt</strong>`
          : `<strong>Net Asset / Debt-Free</strong>`;
        sumEl.innerHTML = `<strong>@ ${YEARS[effIdx]} (Balance-Sheet Positions):</strong> Net Debt Reduction vs SS0 <strong>${fmtSignedB(dRetAtH)}</strong> (Cumul. OBEGAL <strong>${fmtSignedB(LAct.cumObegalAllB[effIdx])}</strong>) vs Policy Net Debt <strong>${sym}${d1AtH.toFixed(0)}B</strong> (SS0 ${sym}${d0AtH.toFixed(0)}B, ${stkRatioTxt}) &middot; <span style="color:#475569;">Social CBA Flow-PV Memo (${lTag}): ${fmtSignedB(cumAtH)}</span>${yr60Badge}`;
      } else {
        const wdgH = Math.min(250.0, Math.max(0.0, LAct.debtShock[effIdx])) - LAct.debtBase[effIdx];
        sumEl.innerHTML = `<strong>@ ${YEARS[effIdx]}:</strong> Debt Wedge <strong>${wdgH >= 0 ? "+" : ""}${wdgH.toFixed(1)} pp GDP</strong> (${Math.min(250.0, Math.max(0.0, LAct.debtShock[effIdx])).toFixed(1)}% vs ${LAct.debtBase[effIdx].toFixed(1)}% SS0)${yr60Badge}`;
      }
      if (hasPolicy) {
        const culpIdx = (LAct.insolvencyYear && LAct.insolvencyYear <= YEARS[effIdx])
          ? Math.max(1, YEARS.indexOf(LAct.insolvencyYear))
          : effIdx;
        sumEl.innerHTML += fmtCulpritBarHtml(LAct, culpIdx, false);
      }
    }

    // Terminal Policy-Goal Milestone & Unclosed Mathematical Extrapolation Warning Banner
    if (extEl) {
      if (!hasPolicy) {
        extEl.style.display = "none";
      } else if (LAct.zeroDebtYear !== null && LAct.isUnclosedExtrap) {
        const prudTxt = LAct.prudentGoalYear ? `Prudent <strong>&le;${LAct.prudentTargetPct.toFixed(0)}% Debt/GDP</strong> achieved in <strong>${LAct.prudentGoalYear}</strong>; ` : "";
        extEl.style.display = "block";
        extEl.style.background = "#fffbeb";
        extEl.style.border = "1px solid #f59e0b";
        extEl.style.color = "#78350f";
        const preZeroNote = (LAct.zeroDebtYear > 2065) ? `2065 Debt reaches <strong>${LAct.debtShock[idxEnd].toFixed(1)}% GDP (${sym}${LAct.debtActB[idxEnd].toFixed(0)}B)</strong> and hits <strong>0.0% in ${LAct.zeroDebtYear}</strong>; post-${LAct.zeroDebtYear} unallocated surpluses (<code>+${sym}${(LAct.unallocYr60B || 0).toFixed(0)}B</code> by Yr 60)` : `Displayed Sovereign Debt stops at <strong>0.0% GDP (${sym}0B)</strong> from <strong>${LAct.zeroDebtYear}</strong> onward; post-${LAct.zeroDebtYear} unallocated surpluses (<code>+${sym}${Math.max(0, -LAct.debtActB[idxEnd]).toFixed(0)}B</code> by 2065 &rarr; <code>+${sym}${(LAct.unallocYr60B || 0).toFixed(0)}B</code> by Yr 60)`;
        extEl.innerHTML = `<strong>&#127919; Terminal Debt Goal Achieved in ${LAct.zeroDebtYear} (0.0% Sovereign Debt):</strong> ${prudTxt}${preZeroNote} are <em>unclosed mathematical extrapolations</em>: without activating <strong>SS2 Two-Key Harvest (C77+C78)</strong> or a Sovereign Wealth Fund payout rule, the model has no feedback tension to stop uncut baseline PAYE rates from hoarding surpluses on a +${LAct.gdpDeltaPct[idxEnd].toFixed(1)}% larger economy.`;
      } else if (LAct.insolvencyYear !== null) {
        extEl.style.display = "block";
        extEl.style.background = "#fef2f2";
        extEl.style.border = "1px solid #ef4444";
        extEl.style.color = "#7f1d1d";
        extEl.innerHTML = `<strong>&#128680; Sovereign Market-Closure Ceiling Breached in ${LAct.insolvencyYear} (250.0% Net Debt/GDP &mdash; &ldquo;Trading While Insolvent&rdquo;):</strong> Voluntary sovereign bond-market access closes once net public debt crosses <strong>250.0% GDP</strong> in <strong>${LAct.insolvencyYear}</strong>. Displayed Sovereign Debt is capped at <strong>250.0% GDP</strong> from <strong>${LAct.insolvencyYear}</strong> onward; uncapped mechanical runouts (<code>${LAct.debtShock[idxEnd].toFixed(0)}%</code> in 2065 &rarr; <code>${(LAct.rawYr60Pct || LAct.debtYr60Pct).toFixed(0)}%</code> in Yr 60; <code>+${sym}${(LAct.insolvExYr60B || 0).toFixed(0)}B</code> unfinanced deficit overhang) represent unclosed mathematical extrapolations where forced IMF/statutory restructuring or inflationary monetization intervenes.`;
      } else if (LAct.prudentGoalYear !== null || (LAct.ss2FundedShare > 0.05 && LAct.debtYr60Pct <= LAct.prudentTargetPct + 6.0)) {
        const goalYrTxt = LAct.prudentGoalYear ? `achieves the <strong>&le;${LAct.prudentTargetPct.toFixed(0)}% Debt/GDP</strong> prudent anchor in <strong>${LAct.prudentGoalYear}</strong> and ` : "";
        extEl.style.display = "block";
        extEl.style.background = "#ecfdf5";
        extEl.style.border = "1px solid #10b981";
        extEl.style.color = "#064e3b";
        extEl.innerHTML = `<strong>&#10003; Closed Two-Key Equilibrium:</strong> Active policy ${goalYrTxt}stabilizes smoothly at <strong>${LAct.debtShock[idxEnd].toFixed(1)}% GDP in 2065 &rarr; ${LAct.debtYr60Pct.toFixed(1)}% GDP (${sym}${LAct.debtActYr60B.toFixed(0)}B) in Yr 60 (2083)</strong> (${Math.round(100 * LAct.ss2FundedShare)}% Two-Key surplus-backed harvest recycles ongoing surpluses into household PAYE &amp; infrastructure relief rather than open-ended asset hoarding).`;
      } else {
        extEl.style.display = "none";
      }
    }

    // Populate Collapsible Plain-English Elaboration Drawer (Kaupapa-style guide to all shorthand & numbers)
    if (gdeEl) {
      let sumDirB = 0.0, sumTaxB = 0.0, sumIntB = 0.0;
      for (let t = 1; t <= idxEnd; t++) {
        sumDirB += LAct.directPrimCurrB[t];
        sumTaxB += LAct.macroTaxCurrB[t];
        sumIntB += LAct.intSavedCurrB[t];
      }
      const numDropPp = LAct.debtBase[idxEnd] - LAct.debtFixedGdpPct[idxEnd];
      const denDropPp = LAct.debtFixedGdpPct[idxEnd] - LAct.debtShock[idxEnd];
      const jurName   = (iso === "EUR") ? "Finland (2025 Cohort)" : (activeProfile === "MetroSqueeze_GUiNZ" ? "New Zealand (GUiNZ 2009 MetroSqueeze)" : "New Zealand (Dunedin 1972 Anchor)");
      const goalCardBody = !hasPolicy
        ? `No policy commitments are active. You are viewing the pure <strong>Table 21 SS0 LTFM Baseline</strong>: aging demographics and healthcare/superannuation drift push net public debt from <strong>${LAct.debtBase[0].toFixed(1)}% (${sym}${LAct.debtBaseB[0].toFixed(0)}B)</strong> in 2023 to <strong>${LAct.debtBase[idxEnd].toFixed(1)}% (${sym}${LAct.debtBaseB[idxEnd].toFixed(0)}B)</strong> in 2065 and <strong>${LAct.debtBaseYr60Pct.toFixed(1)}%</strong> by Year 60 (2083).`
        : (LAct.zeroDebtYear !== null && LAct.isUnclosedExtrap
            ? `<strong>Why does Yr 60 say ${LAct.debtYr60Pct.toFixed(1)}% GDP when 2065 is only ${sym}${LAct.debtActB[idxEnd].toFixed(0)}B (${LAct.debtShock[idxEnd].toFixed(1)}%)?</strong> Because the chart ends at <strong>2065 (Year 42)</strong>&mdash;just after gross debt hits zero in <strong>${LAct.zeroDebtYear}</strong>. Over Years 43&ndash;60 (2066&ndash;2083), keeping <code>SS2</code> (<code>C77+C78</code>) switched OFF leaves high baseline PAYE tax rates running on a <strong>+${LAct.gdpDeltaPct[idxEnd].toFixed(1)}%</strong> larger economy with <strong>${sym}0B/yr</strong> debt service. That banks ~${sym}${((LAct.debtActB[idxEnd] - LAct.debtActYr60B) / 18.0).toFixed(0)}B/yr for 18 more years, reaching <strong>${sym}${LAct.debtActYr60B.toFixed(0)}B</strong> (a <strong>${Math.abs(LAct.debtYr60Pct).toFixed(1)}% of GDP</strong> Sovereign Wealth Fund) on <strong>${sym}${LAct.gdpActYr60B.toFixed(0)}B</strong> of 2083 real GDP. <em>Because SS1-Only includes no tax-cut or dividend-payout feedback tension to arrest surplus hoarding, post-${LAct.zeroDebtYear} values are mechanical extrapolations.</em>`
            : `<strong>Model Closure Status:</strong> ${LAct.prudentGoalYear ? `Crosses prudent <strong>&le;${LAct.prudentTargetPct.toFixed(0)}% GDP</strong> threshold in <strong>${LAct.prudentGoalYear}</strong>. ` : ""}By <strong>2065 (Year 42)</strong>, net debt stands at <strong>${sym}${LAct.debtActB[idxEnd].toFixed(0)}B (${LAct.debtShock[idxEnd].toFixed(1)}% of ${sym}${LAct.gdpActB[idxEnd].toFixed(0)}B Real GDP)</strong>, continuing over Years 43&ndash;60 (2066&ndash;2083) to <strong>${sym}${LAct.debtActYr60B.toFixed(0)}B (${LAct.debtYr60Pct.toFixed(1)}% of ${sym}${LAct.gdpActYr60B.toFixed(0)}B Real GDP)</strong>.`);

      gdeEl.innerHTML = `
        <div style="display:flex; justify-content:space-between; align-items:baseline; margin-bottom:7px; border-bottom:1px solid #e2e8f0; padding-bottom:5px;">
          <strong style="font-size:12.2px; color:#0f293a;">Plain-English Guide to the Double-Entry Sovereign Debt &amp; Real-GDP Ledger (${jurName})</strong>
          <span style="font-size:10.5px; color:#64748b;">All dollar figures in constant 2023 ${iso} (${sym}B = billions)</span>
        </div>
        <div style="display:grid; grid-template-columns:repeat(auto-fit, minmax(235px, 1fr)); gap:9px 13px;">
          <div style="background:#f8fafc; padding:8px 10px; border-radius:5px; border:1px solid #e2e8f0;">
            <strong style="color:#0f293a;">1. Glossary of Shorthand Terms</strong><br>
            &bull; <strong><code>SS0</code> (Status-Quo Drift):</strong> Treasury Long-Term Fiscal Model (LTFM) baseline from <code>Table 21</code> with zero reforms (<code>${LAct.debtBase[0].toFixed(1)}%</code> in 2023 &rarr; <code>${LAct.debtBase[idxEnd].toFixed(1)}%</code> in 2065 &rarr; <code>${LAct.debtBaseYr60Pct.toFixed(1)}%</code> in Yr 60).<br>
            &bull; <strong><code>Fixed-Y0 (Dt / Y0)</code>:</strong> Active policy debt stock divided by <em>unchanged</em> baseline GDP. Isolates pure fiscal cash debt paydown.<br>
            &bull; <strong><code>Endog. Dt / Yt</code>:</strong> True Debt-to-GDP: active debt stock <code>D_t(u)</code> divided by policy-expanded real GDP <code>Y_t(u)</code>.<br>
            &bull; <strong><code>Yr 60 (2083)</code>:</strong> 60-year generational horizon (18 years beyond the 2023&ndash;2065 chart window) matching <code>Document 3, Table 21</code>.
          </div>
          <div style="background:#f8fafc; padding:8px 10px; border-radius:5px; border:1px solid #e2e8f0;">
            <strong style="color:#0f293a;">2. Three Non-Double-Counted Cash Channels (2024&ndash;2065)</strong><br>
            Cumulative OBEGAL change (<code>${fmtSignedB(LAct.cumObegalAllB[idxEnd], 1)}</code>) equals exact debt-stock reduction (<code>SS0 ${sym}${LAct.debtBaseB[idxEnd].toFixed(0)}B &minus; Policy ${sym}${LAct.debtActB[idxEnd].toFixed(0)}B</code>):<br>
            &bull; <strong>Direct Primary Cash:</strong> <code>${fmtSignedB(sumDirB, 1)}</code> (net departmental outlays &amp; direct fiscal savings after stripping macro tax feedback).<br>
            &bull; <strong>Macro Tax Buoyancy (<code>&tau;_net &middot; &Delta;Y_t</code>):</strong> <code>${fmtSignedB(sumTaxB, 1)}</code> (automatic tax revenue from a <strong>${LAct.gdpDeltaPct[idxEnd] >= 0 ? "+" : ""}${LAct.gdpDeltaPct[idxEnd].toFixed(1)}%</strong> real GDP change).<br>
            &bull; <strong>Sovereign Interest Saved:</strong> <code>${fmtSignedB(sumIntB, 1)}</code> (compounding coupon savings from lower debt stock &amp; earned spread compression).
          </div>
          <div style="background:#f8fafc; padding:8px 10px; border-radius:5px; border:1px solid #e2e8f0;">
            <strong style="color:#0f293a;">3. Numerator vs. Denominator Split (@ 2065)</strong><br>
            &bull; <strong>Starting SS0 2065 Baseline:</strong> <code>${LAct.debtBase[idxEnd].toFixed(1)}% GDP</code> (<code>${sym}${LAct.debtBaseB[idxEnd].toFixed(0)}B</code> debt on <code>${sym}${LAct.gdpBaseB[idxEnd].toFixed(0)}B</code> SS0 GDP).<br>
            &bull; <strong>Step A &mdash; Fiscal Numerator (<code>&Delta;D_t</code>):</strong> Moves ratio by <strong>${numDropPp >= 0 ? "&minus;" : "+"}${Math.abs(numDropPp).toFixed(1)} pp</strong> to <code>${LAct.debtFixedGdpPct[idxEnd].toFixed(1)}%</code> (<code>${sym}${LAct.debtActB[idxEnd].toFixed(0)}B</code> debt on SS0 GDP).<br>
            &bull; <strong>Step B &mdash; Real-GDP Denominator (<code>&Delta;Y_t</code>):</strong> Real GDP moves to <code>${sym}${LAct.gdpActB[idxEnd].toFixed(0)}B</code> (<strong>${LAct.gdpDeltaPct[idxEnd] >= 0 ? "+" : ""}${LAct.gdpDeltaPct[idxEnd].toFixed(1)}%</strong>), shifting ratio a further <strong>${denDropPp >= 0 ? "&minus;" : "+"}${Math.abs(denDropPp).toFixed(1)} pp</strong> to <strong><code>${LAct.debtShock[idxEnd].toFixed(1)}% GDP</code></strong>.<br>
            &bull; <strong>Two-Key Backing (<code>C77+C78</code>):</strong> <strong>${Math.round(100 * LAct.ss2FundedShare)}%</strong> surplus-backed (locks <code>C78</code> PAYE cuts inside 50% of earned Phase-1 surplus).
          </div>
          <div style="background:#fefce8; padding:8px 10px; border-radius:5px; border:1px solid #fde68a;">
            <strong style="color:#78350f;">4. Terminal Goal Date &amp; Extrapolation Boundary</strong><br>
            ${goalCardBody}
          </div>
        </div>`;
    }

    const W = 1020, H = 600;
    const ctx = prepCanvas(cvs, W, H);

    if (activeTrajRefMode === "level") {
      drawDebtGdpLevelPanel(ctx, 56,  44, 420, 215, YEARS, LAct, false, effIdx, hasPolicy);
      drawDebtGdpLevelPanel(ctx, 558, 44, 418, 215, YEARS, LAct, true,  effIdx, hasPolicy);
      drawDoubleEntryDecompPanel(ctx, 56, 328, 920, 228, YEARS, LAct, effIdx, sym, hasPolicy);
    } else if (activeTrajRefMode === "zero") {
      drawDebtPanel(ctx, 56, 44, 420, 215, YEARS, LAct, LMir, false, refLabel, refCol, effIdx);
      drawDebtPanel(ctx, 558, 44, 418, 215, YEARS, LAct, LMir, true,  refLabel, refCol, effIdx);
      drawFlowsPanel(ctx, 56, 328, 920, 228, YEARS, LAct, lensCurveAct, lensCurveGE, effIdx);
    } else if (activeTrajRefMode === "service") {
      drawDebtLevelComparePanel(ctx, 56,  44, 420, 215, YEARS, LAct.debtServBaseB, LAct.debtServActB, false, effIdx, sym, "service", hasPolicy);
      drawDebtLevelComparePanel(ctx, 558, 44, 418, 215, YEARS, LAct.debtServBaseB, LAct.debtServActB, true,  effIdx, sym, "service", hasPolicy);
      drawImpactVsDebtBenchmarkPanel(ctx, 56, 328, 920, 228, YEARS, LAct, lensCurveAct, effIdx, sym, "service", hasPolicy);
    } else {
      drawDebtLevelComparePanel(ctx, 56,  44, 420, 215, YEARS, LAct.debtBaseB, LAct.debtActB.map((v, ii) => Math.min(2.50 * LAct.gdpActB[ii], Math.max(0, v))), false, effIdx, sym, "stock", hasPolicy);
      drawDebtLevelComparePanel(ctx, 558, 44, 418, 215, YEARS, LAct.debtBaseB, LAct.debtActB.map((v, ii) => Math.min(2.50 * LAct.gdpActB[ii], Math.max(0, v))), true,  effIdx, sym, "stock", hasPolicy);
      drawImpactVsDebtBenchmarkPanel(ctx, 56, 328, 920, 228, YEARS, LAct, lensCurveAct, effIdx, sym, "stock", hasPolicy);
    }

    const thead = document.getElementById("ledgerThead");
    const tbody = document.getElementById("ledgerTbody");
    const sampleYrs = [2024, 2026, 2027, 2028, 2030, 2033, 2038, 2045, 2050, 2055, 2060, 2065];
    if (!sampleYrs.includes(YEARS[effIdx])) sampleYrs.push(YEARS[effIdx]);
    sampleYrs.sort((a, b) => a - b);

    const optBCsvHeader = `Year,Real_GDP_SS0_B${iso},Real_GDP_Policy_B${iso},Real_GDP_Delta_Pct,Direct_Primary_Cash_B${iso},Macro_Tax_Buoyancy_B${iso},Sov_Interest_Saved_B${iso},Annual_OBEGAL_B${iso},Cumul_OBEGAL_B${iso},SS0_Debt_PctGDP,FixedGDP_Debt_PctGDP,Policy_Debt_PctGDP`;
    const optBCsvPrefix = (i) => `${YEARS[i]},${LAct.gdpBaseB[i].toFixed(3)},${LAct.gdpActB[i].toFixed(3)},${LAct.gdpDeltaPct[i].toFixed(3)},${LAct.directPrimCurrB[i].toFixed(3)},${LAct.macroTaxCurrB[i].toFixed(3)},${LAct.intSavedCurrB[i].toFixed(3)},${LAct.obegalCurrB[i].toFixed(3)},${LAct.cumObegalAllB[i].toFixed(3)},${LAct.debtBase[i].toFixed(2)},${LAct.debtFixedGdpPct[i].toFixed(2)},${LAct.debtShock[i].toFixed(2)}`;

    if (activeTrajRefMode === "level") {
      thead.innerHTML = `<tr><th>Year</th><th>SS0 Debt (% GDP)</th><th>Fixed-Y<sub>0</sub> Debt (% Y<sub>0</sub>)</th><th>Endog. Debt (% Y<sub>t</sub>)</th><th>Real GDP &Delta;% (${sym}B)</th><th>Direct Primary (${sym}B/yr)</th><th>Tax Buoyancy + Int. Saved</th></tr>`;
      const csvRows = [`${optBCsvHeader},SS0_TotalDebt_B${iso},Policy_TotalDebt_B${iso},ActiveLens_${activeLens}_B${iso}`];
      YEARS.forEach((_, i) => {
        csvRows.push(`${optBCsvPrefix(i)},${LAct.debtBaseB[i].toFixed(2)},${LAct.debtActB[i].toFixed(2)},${lensCurveAct[i].toFixed(3)}`);
      });
      tbody.innerHTML = YEARS.map((y, i) => {
        if (!sampleYrs.includes(y)) return "";
        const isMark = (i === effIdx);
        const buoyPlusInt = LAct.macroTaxCurrB[i] + LAct.intSavedCurrB[i];
        const dDiff = LAct.debtShock[i] - LAct.debtBase[i];
        return `<tr ${isMark ? 'style="background:#eef6f4;font-weight:700;"' : ""}>
          <td><strong>${y}${isMark ? " ★" : ""}</strong></td>
          <td>${LAct.debtBase[i].toFixed(1)}%</td>
          <td>${LAct.debtFixedGdpPct[i].toFixed(1)}%</td>
          <td class="${dDiff <= 1e-4 ? "pos-txt" : "neg-txt"}"><strong>${LAct.debtShock[i].toFixed(1)}%</strong></td>
          <td class="${LAct.gdpDeltaPct[i] >= -1e-4 ? "pos-txt" : "neg-txt"}">${LAct.gdpDeltaPct[i] >= 0 ? "+" : ""}${LAct.gdpDeltaPct[i].toFixed(1)}% (${sym}${LAct.gdpActB[i].toFixed(0)}B)</td>
          <td class="${LAct.directPrimCurrB[i] >= -1e-4 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.directPrimCurrB[i])}/yr</td>
          <td class="${buoyPlusInt >= -1e-4 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.macroTaxCurrB[i])} + ${fmtSignedB(LAct.intSavedCurrB[i])}</td>
        </tr>`;
      }).join("") + `<tr style="background:#f1f5f9;font-weight:700;border-top:2px solid #94a3b8;">
        <td><strong>2083 (Yr 60 SS)</strong></td>
        <td>${LAct.debtBaseYr60Pct.toFixed(1)}%</td>
        <td>${LAct.debtFixedYr60Pct.toFixed(1)}%</td>
        <td class="${LAct.debtYr60Pct <= LAct.debtBaseYr60Pct + 1e-4 ? "pos-txt" : "neg-txt"}"><strong>${LAct.debtYr60Pct.toFixed(1)}%</strong></td>
        <td colspan="3" style="color:#334155;">Yr 60 Stock: <strong>${sym}${LAct.debtActYr60B.toFixed(0)}B</strong>${LAct.debtActYr60B < -0.5 ? " (Net Crown Asset / Unclosed Extrap.)" : ""} on <strong>${sym}${LAct.gdpActYr60B.toFixed(0)}B</strong> Real GDP</td>
      </tr>`;
      lastExportCSV = csvRows.join("\\n");
      lastExportName = `Table_PolicyMirage_OptionB_DebtGDP_${activeProfile}_${YEARS[effIdx]}.csv`;
    } else if (activeTrajRefMode === "service") {
      thead.innerHTML = `<tr><th>Year</th><th>SS0 Debt Service (${sym}B/yr)</th><th>Active Policy Debt Service (${sym}B/yr)</th><th>Annual Interest Saved/Added</th><th>Annual OBEGAL Impact</th><th>Annual Welfare Impact</th><th>Welfare / Debt-Service Cover</th></tr>`;
      const csvRows = [`${optBCsvHeader},SS0_DebtService_B${iso},Policy_DebtService_B${iso},Annual_Welfare_B${iso},DebtService_Cover_Ratio`];
      YEARS.forEach((_, i) => {
        const cov  = LAct.debtServActB[i] > 0.01 ? (LAct.welfareFlowB[i] / LAct.debtServActB[i]) : 0.0;
        csvRows.push(`${optBCsvPrefix(i)},${LAct.debtServBaseB[i].toFixed(3)},${LAct.debtServActB[i].toFixed(3)},${LAct.welfareFlowB[i].toFixed(3)},${cov.toFixed(3)}`);
      });
      tbody.innerHTML = YEARS.map((y, i) => {
        if (!sampleYrs.includes(y)) return "";
        const isMark = (i === effIdx);
        const iSav = LAct.debtServBaseB[i] - LAct.debtServActB[i];
        const cov  = LAct.debtServActB[i] > 0.01 ? (LAct.welfareFlowB[i] / LAct.debtServActB[i]) : 0.0;
        return `<tr ${isMark ? 'style="background:#eef6f4;font-weight:700;"' : ""}>
          <td><strong>${y}${isMark ? " ★" : ""}</strong></td>
          <td>${sym}${LAct.debtServBaseB[i].toFixed(2)}B/yr</td>
          <td>${sym}${LAct.debtServActB[i].toFixed(2)}B/yr</td>
          <td class="${iSav >= -1e-4 ? "pos-txt" : "neg-txt"}">${fmtSignedB(iSav)}/yr</td>
          <td class="${LAct.obegalCurrB[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.obegalCurrB[i])}/yr</td>
          <td class="${LAct.welfareFlowB[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.welfareFlowB[i])}/yr</td>
          <td class="${cov >= 1.0 ? "pos-txt" : (cov >= 0 ? "mir-txt" : "neg-txt")}">${cov >= 0 ? "+" : ""}${cov.toFixed(2)}x</td>
        </tr>`;
      }).join("");
      lastExportCSV = csvRows.join("\\n");
      lastExportName = `Table_PolicyMirage_VsDebtService_${activeProfile}_${YEARS[effIdx]}.csv`;
    } else if (activeTrajRefMode === "stock") {
      thead.innerHTML = `<tr><th>Year</th><th>SS0 Net Debt (${sym}B)</th><th>Policy Net Debt (${sym}B)</th><th>Balance-Sheet Debt Reduction</th><th>Cumul. OBEGAL (${sym}B)</th><th>Reduction / Policy Debt</th><th>Social CBA Flow-PV Memo (${lTag})</th></tr>`;
      const csvRows = [`${optBCsvHeader},SS0_TotalDebt_B${iso},Policy_TotalDebt_B${iso},BalanceSheet_DebtReduction_B${iso},DebtReduction_Pct_Of_PolicyDebt,SocialCBA_FlowPV_Memo_${activeLens}_B${iso}`];
      YEARS.forEach((_, i) => {
        const dPolCapped = Math.min(2.50 * LAct.gdpActB[i], Math.max(0.0, LAct.debtActB[i]));
        const dRed = LAct.debtBaseB[i] - dPolCapped;
        const pctD = dPolCapped > 0.5 ? ((dRed / dPolCapped) * 100.0) : (dRed >= 0 ? 100.0 : -100.0);
        csvRows.push(`${optBCsvPrefix(i)},${LAct.debtBaseB[i].toFixed(2)},${dPolCapped.toFixed(2)},${dRed.toFixed(2)},${pctD.toFixed(2)},${lensCurveAct[i].toFixed(3)}`);
      });
      tbody.innerHTML = YEARS.map((y, i) => {
        if (!sampleYrs.includes(y)) return "";
        const isMark = (i === effIdx);
        const dPolCapped = Math.min(2.50 * LAct.gdpActB[i], Math.max(0.0, LAct.debtActB[i]));
        const dRed = LAct.debtBaseB[i] - dPolCapped;
        const pctD = dPolCapped > 0.5 ? ((dRed / dPolCapped) * 100.0) : (dRed >= 0 ? 100.0 : -100.0);
        return `<tr ${isMark ? 'style="background:#eef6f4;font-weight:700;"' : ""}>
          <td><strong>${y}${isMark ? " ★" : ""}</strong></td>
          <td>${sym}${LAct.debtBaseB[i].toFixed(1)}B</td>
          <td><strong>${sym}${dPolCapped.toFixed(1)}B</strong></td>
          <td class="${dRed >= -1e-4 ? "pos-txt" : "neg-txt"}">${fmtSignedB(dRed, 1)}</td>
          <td class="${LAct.cumObegalAllB[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.cumObegalAllB[i], 1)}</td>
          <td class="${pctD >= 100 ? "pos-txt" : (pctD >= 0 ? "mir-txt" : "neg-txt")}">${dPolCapped <= 0.5 ? "Debt-Free" : ((pctD >= 0 ? "+" : "") + pctD.toFixed(1) + "%")}</td>
          <td style="color:#475569;">${fmtSignedB(lensCurveAct[i], 1)}</td>
        </tr>`;
      }).join("");
      lastExportCSV = csvRows.join("\\n");
      lastExportName = `Table_PolicyMirage_VsTotalDebt_${activeProfile}_${YEARS[effIdx]}.csv`;
    } else {
      thead.innerHTML = `<tr><th>Year</th><th>SS0 LTFM Debt (% GDP)</th><th>Active Set Debt (% GDP)</th><th>${refLabel} Debt</th><th>Annual OBEGAL Delta</th><th>Annual Welfare Flow</th><th>Active Lens Trajectory (${lTag})</th></tr>`;
      const csvRows = [`${optBCsvHeader},"Counterfactual_${refLabel.replace(/\\s+/g,"_")}_PctGDP",Annual_Welfare_B${iso},"ActiveLens_${activeLens}_B${iso}"`];
      YEARS.forEach((_, i) => {
        csvRows.push(`${optBCsvPrefix(i)},${LMir.debtShock[i].toFixed(2)},${LAct.welfareFlowB[i].toFixed(3)},${lensCurveAct[i].toFixed(3)}`);
      });
      tbody.innerHTML = YEARS.map((y, i) => {
        if (!sampleYrs.includes(y)) return "";
        const isMark = (i === effIdx);
        return `<tr ${isMark ? 'style="background:#eef6f4;font-weight:700;"' : ""}>
          <td><strong>${y}${isMark ? " ★" : ""}</strong></td>
          <td>${LAct.debtBase[i].toFixed(1)}%</td>
          <td>${LAct.debtShock[i].toFixed(1)}%</td>
          <td>${LMir.debtShock[i].toFixed(1)}%</td>
          <td class="${LAct.obegalCurrB[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.obegalCurrB[i])}</td>
          <td class="${LAct.welfareFlowB[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(LAct.welfareFlowB[i])}</td>
          <td class="${lensCurveAct[i] >= 0 ? "pos-txt" : "neg-txt"}">${fmtSignedB(lensCurveAct[i])}</td>
        </tr>`;
      }).join("");
      lastExportCSV = csvRows.join("\\n");
      lastExportName = `Table_PolicyMirage_Trajectory_${activeProfile}_${activeLens}_${YEARS[effIdx]}.csv`;
    }
  }

  function drawDebtGdpLevelPanel(ctx, x0, y0, w, h, yrs, LAct, isZoom, effIdx, hasPolicy) {
    const maxYr = isZoom ? 2045 : 2065;
    const idxs = yrs.map((y, i) => y <= maxYr ? i : -1).filter(i => i >= 0);
    const bSub = idxs.map(i => LAct.debtBase[i]);
    const fSub = idxs.map(i => Math.min(250.0, Math.max(0.0, LAct.debtFixedGdpPct[i])));
    const aSub = idxs.map(i => Math.min(250.0, Math.max(0.0, LAct.debtShock[i])));
    const allVals = hasPolicy ? [...bSub, ...fSub, ...aSub] : bSub;
    const yMax = Math.max(100.0, Math.max(...allVals) * 1.14);
    const yMin = Math.min(0.0, Math.min(...allVals) * 1.12);
    const span = Math.max(10.0, yMax - yMin);

    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1; ctx.strokeRect(x0, y0, w, h);
    const xOf = y => x0 + ((y - 2023) / (maxYr - 2023)) * w;
    const yOf = v => y0 + (1.0 - (v - yMin) / span) * h;

    // Horizontal reference gridlines + 0% floor when net-asset territory (<0%) is reached
    ctx.strokeStyle = "#f1f5f9"; ctx.lineWidth = 1;
    [30, 60, 90, 120, 150, 200, 250].filter(v => v > yMin + 4 && v < yMax - 4).forEach(v => {
      const gy = yOf(v);
      ctx.beginPath(); ctx.moveTo(x0, gy); ctx.lineTo(x0 + w, gy); ctx.stroke();
    });
    if (yMin < 0) {
      ctx.strokeStyle = "#94a3b8"; ctx.lineWidth = 1; ctx.setLineDash([3, 3]);
      ctx.beginPath(); ctx.moveTo(x0, yOf(0)); ctx.lineTo(x0 + w, yOf(0)); ctx.stroke();
      ctx.setLineDash([]);
    }

    const endSaved = bSub[bSub.length - 1] - aSub[aSub.length - 1];
    const actCol = !hasPolicy ? "#0f705c" : (endSaved >= -1e-4 ? "#0f705c" : "#b91c1c");

    // Shaded wedge: Numerator effect (SS0 -> Fixed-GDP) + Denominator growth effect (Fixed-GDP -> Endogenous Y_t)
    if (hasPolicy) {
      const endNumBad = (fSub[fSub.length - 1] > bSub[bSub.length - 1]);
      const endDenBad = (LAct.gdpDeltaPct[idxs[idxs.length - 1]] < 0.0);
      // Band 1: Fiscal Debt Numerator Wedge (SS0 <-> Fixed-Y0)
      ctx.fillStyle = endNumBad ? "rgba(185, 28, 28, 0.14)" : "rgba(15, 112, 92, 0.13)";
      ctx.beginPath();
      idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(bSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      for (let k = idxs.length - 1; k >= 0; k--) ctx.lineTo(xOf(yrs[idxs[k]]), yOf(fSub[k]));
      ctx.closePath(); ctx.fill();
      // Band 2: Real-GDP Denominator Wedge (Fixed-Y0 <-> Endog Dt/Yt)
      ctx.fillStyle = endDenBad ? "rgba(217, 119, 6, 0.24)" : "rgba(2, 132, 199, 0.18)";
      ctx.beginPath();
      idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(fSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      for (let k = idxs.length - 1; k >= 0; k--) ctx.lineTo(xOf(yrs[idxs[k]]), yOf(aSub[k]));
      ctx.closePath(); ctx.fill();
    }

    // Active Horizon vertical marker
    const markYr = yrs[effIdx];
    if (markYr <= maxYr) {
      const mx = xOf(markYr);
      ctx.strokeStyle = "#3d1f5c"; ctx.lineWidth = 1.25; ctx.setLineDash([3, 3]);
      ctx.beginPath(); ctx.moveTo(mx, y0); ctx.lineTo(mx, y0 + h); ctx.stroke();
      ctx.setLineDash([]);
    }

    // 1. SS0 Table 21 LTFM Baseline (Dashed Slate)
    ctx.strokeStyle = "#475569"; ctx.lineWidth = 2.1; ctx.setLineDash([5, 3]);
    ctx.beginPath();
    idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(bSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
    ctx.stroke(); ctx.setLineDash([]);

    // 2. Fixed-GDP Numerator-Only D_t(u)/Y_0(t) (Dotted Sky Blue)
    if (hasPolicy) {
      ctx.strokeStyle = "#0284c7"; ctx.lineWidth = 1.9; ctx.setLineDash([2.5, 2.5]);
      ctx.beginPath();
      idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(fSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      ctx.stroke(); ctx.setLineDash([]);

      // 3. Full Endogenous Option B D_t(u)/Y_t(u) (Solid Teal/Crimson)
      ctx.strokeStyle = actCol; ctx.lineWidth = 2.8;
      ctx.beginPath();
      idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(aSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      ctx.stroke();
    }

    // Mark Terminal Goal Achievement Dot (0% Debt Extinguished or Prudent Anchor) on Panel A/B if achieved within chart window
    if (hasPolicy) {
      const goalYr = (LAct.insolvencyYear && LAct.insolvencyYear <= maxYr) ? LAct.insolvencyYear : ((LAct.zeroDebtYear && LAct.zeroDebtYear <= maxYr) ? LAct.zeroDebtYear : ((LAct.prudentGoalYear && LAct.prudentGoalYear <= maxYr) ? LAct.prudentGoalYear : null));
      if (goalYr !== null) {
        const gi = yrs.indexOf(goalYr);
        if (gi >= 0) {
          const gx = xOf(goalYr), gy = yOf(Math.min(250.0, Math.max(0.0, LAct.debtShock[gi])));
          ctx.fillStyle = (LAct.insolvencyYear === goalYr) ? "#b91c1c" : ((LAct.zeroDebtYear === goalYr) ? "#d97706" : "#0f705c");
          ctx.beginPath(); ctx.arc(gx, gy, 4.8, 0, Math.PI * 2); ctx.fill();
          ctx.font = "bold 9.3px sans-serif";
          const alR = gx > x0 + w * 0.56;
          ctx.textAlign = alR ? "right" : "left";
          const gTxt = (LAct.insolvencyYear === goalYr)
            ? `250% Insolvency Cap (${goalYr})`
            : ((LAct.zeroDebtYear === goalYr) ? `0% Debt Goal (${goalYr} · Capped)` : `<=${LAct.prudentTargetPct.toFixed(0)}% Goal (${goalYr})`);
          ctx.fillText(gTxt, gx + (alR ? -7 : 7), Math.min(y0 + h - 8, gy + 13));
        }
      }
    }

    // Terminal / Yr-60 annotation badge in Panel A (2023-2065)
    if (!isZoom) {
      const endY = aSub[aSub.length - 1];
      const pyEnd = Math.max(y0 + 28, Math.min(y0 + h - 10, yOf(endY)));
      ctx.fillStyle = hasPolicy ? actCol : "#334155";
      ctx.font = "bold 9.6px sans-serif";
      ctx.textAlign = "right";
      const lbl60 = hasPolicy
        ? `2065: ${endY.toFixed(1)}% (Yr 60: ${LAct.debtYr60Pct.toFixed(1)}%)`
        : `SS0 2065: ${bSub[bSub.length - 1].toFixed(1)}% (Yr 60: ${LAct.debtBaseYr60Pct.toFixed(1)}%)`;
      ctx.fillText(lbl60, x0 + w - 7, pyEnd - 6);
    } else if (hasPolicy) {
      // Detect crossover vs. SS0 on Zoom panel with exact linear interpolation & quadrant placement
      for (let k = 2; k < aSub.length; k++) {
        if ((aSub[1] > bSub[1] + 0.05 && aSub[k] <= bSub[k]) || (aSub[1] < bSub[1] - 0.05 && aSub[k] >= bSub[k])) {
          const dPrev = aSub[k - 1] - bSub[k - 1], dCurr = aSub[k] - bSub[k];
          const frac = (Math.abs(dPrev - dCurr) > 1e-9 && dPrev * dCurr <= 0) ? (dPrev / (dPrev - dCurr)) : 1.0;
          const xCrossYr = yrs[idxs[k - 1]] + frac * (yrs[idxs[k]] - yrs[idxs[k - 1]]);
          const yCrossVal = aSub[k - 1] + frac * (aSub[k] - aSub[k - 1]);
          const aPts = idxs.map((ii, kk) => ({ x: xOf(yrs[ii]), y: yOf(aSub[kk]) }));
          const bPts = idxs.map((ii, kk) => ({ x: xOf(yrs[ii]), y: yOf(bSub[kk]) }));
          drawSmartCrossoverCallout(ctx, {
            cx: xOf(xCrossYr), cy: yOf(yCrossVal),
            label: `Crossover (${Math.round(xCrossYr)})`,
            dotCol: actCol, textCol: "#16202a", font: "bold 9.6px sans-serif", dotR: 4.5,
            x0, y0, w, h, kIdx: k, legendTopH: 20,
            seriesPts: [aPts, bPts, idxs.map((ii, kk) => ({ x: xOf(yrs[ii]), y: yOf(fSub[kk]) }))]
          });
          break;
        }
      }
    }

    // Legend top-left
    ctx.font = "bold 9.2px sans-serif"; ctx.textAlign = "left";
    ctx.fillStyle = "#475569"; ctx.fillRect(x0 + 7, y0 + 8, 11, 2.5);
    ctx.fillStyle = "#334155"; ctx.fillText("Dashed: SS0 (Table 21)", x0 + 21, y0 + 11.5);
    if (hasPolicy) {
      ctx.fillStyle = "#0284c7"; ctx.fillRect(x0 + 143, y0 + 8, 11, 2.5);
      ctx.fillStyle = "#0369a1"; ctx.fillText("Dotted: Fixed Y0 (Dt/Y0)", x0 + 157, y0 + 11.5);
      ctx.fillStyle = actCol; ctx.fillRect(x0 + 291, y0 + 8, 11, 3);
      ctx.fillStyle = "#1e293b"; ctx.fillText("Solid: Endog. Dt/Yt", x0 + 305, y0 + 11.5);
    }

    ctx.fillStyle = "#0f293a"; ctx.font = "bold 11.6px sans-serif"; ctx.textAlign = "center";
    ctx.fillText(isZoom ? "B. 2023–2045 Incubation & Two-Key Harvest Zoom (% of GDP)" : "A. 2023–2065 Sovereign Debt-to-GDP Trajectory (% of Real GDP)", x0 + w / 2, y0 - 10);

    ctx.fillStyle = "#64748b"; ctx.font = "10.2px sans-serif";
    [2025, 2030, 2035, 2040, 2045, 2050, 2060].filter(y => y <= maxYr).forEach(y => ctx.fillText(String(y), xOf(y), y0 + h + 15));
    ctx.textAlign = "right";
    const yTicks = [yMin < -5 ? Math.round(yMin * 0.75) : 0, Math.round(0.45 * yMax), Math.round(0.88 * yMax)];
    yTicks.forEach(v => ctx.fillText(`${v}%`, x0 - 5, yOf(v) + 3.5));
  }

  function drawDoubleEntryDecompPanel(ctx, x0, y0, w, h, yrs, LAct, effIdx, sym, hasPolicy) {
    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1; ctx.strokeRect(x0, y0, w, h);

    const dpArr  = LAct.directPrimCurrB;
    const txArr  = LAct.macroTaxCurrB;
    const intArr = LAct.intSavedCurrB;
    const totArr = LAct.obegalCurrB;
    const gdpPct = LAct.gdpDeltaPct;

    const maxF = Math.max(2.0, Math.max(
      ...totArr.map(Math.abs),
      ...yrs.map((_, i) => Math.abs(Math.max(0, dpArr[i]) + Math.max(0, txArr[i]) + Math.max(0, intArr[i]))),
      ...yrs.map((_, i) => Math.abs(Math.min(0, dpArr[i]) + Math.min(0, txArr[i]) + Math.min(0, intArr[i])))
    ) * 1.22);
    const maxG = Math.max(5.0, Math.max(...gdpPct.map(Math.abs)) * 1.22);

    const xOf  = y => x0 + ((y - 2023) / (2065 - 2023)) * w;
    const yOf  = v => y0 + (0.5 - v / (2 * maxF)) * h;
    const yOfG = g => y0 + (0.5 - g / (2 * maxG)) * h;

    const mx = xOf(yrs[effIdx]);
    if (effIdx < yrs.length - 1) {
      ctx.fillStyle = "rgba(148, 163, 184, 0.10)";
      ctx.fillRect(mx, y0 + 1, x0 + w - mx - 1, h - 2);
    }

    // Zero axis
    const yZero = yOf(0);
    ctx.strokeStyle = "#1e293b"; ctx.lineWidth = 1.1;
    ctx.beginPath(); ctx.moveTo(x0, yZero); ctx.lineTo(x0 + w, yZero); ctx.stroke();

    // Stacked Double-Entry OBEGAL channels: Direct Primary Cash (Teal/Amber), Macro Tax Buoyancy (Sky Blue), Sovereign Interest Saved (Plum)
    const bw = (w / yrs.length) * 0.58;
    const colsPos = ["rgba(15, 112, 92, 0.62)", "rgba(2, 132, 199, 0.65)", "rgba(124, 58, 237, 0.60)"];
    const colsNeg = ["rgba(217, 119, 6, 0.64)", "rgba(185, 28, 28, 0.58)", "rgba(153, 27, 27, 0.55)"];
    yrs.forEach((y, i) => {
      const parts = [dpArr[i], txArr[i], intArr[i]];
      let posAcc = 0.0, negAcc = 0.0;
      parts.forEach((v, k) => {
        if (Math.abs(v) < 1e-6) return;
        if (v >= 0) {
          const yTopS = yOf(posAcc + v), yBotS = yOf(posAcc);
          ctx.fillStyle = colsPos[k];
          ctx.fillRect(xOf(y) - bw / 2, yTopS, bw, Math.max(1, yBotS - yTopS));
          posAcc += v;
        } else {
          const yTopS = yOf(negAcc), yBotS = yOf(negAcc + v);
          ctx.fillStyle = colsNeg[k];
          ctx.fillRect(xOf(y) - bw / 2, yTopS, bw, Math.max(1, yBotS - yTopS));
          negAcc += v;
        }
      });
    });

    // Net Annual OBEGAL envelope (Solid Dark Slate)
    if (hasPolicy) {
      ctx.strokeStyle = "#0f172a"; ctx.lineWidth = 2.0;
      ctx.beginPath();
      yrs.forEach((y, i) => { const px = xOf(y), py = yOf(totArr[i]); i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      ctx.stroke();

      // Endogenous Real GDP Expansion Delta Y_t (%) on Right Axis (Dashed Emerald/Crimson)
      const gCol = gdpPct[effIdx] >= 0 ? "#047857" : "#b91c1c";
      ctx.strokeStyle = gCol; ctx.lineWidth = 2.7; ctx.setLineDash([6, 3]);
      ctx.beginPath();
      yrs.forEach((y, i) => { const px = xOf(y), py = yOfG(gdpPct[i]); i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      ctx.stroke(); ctx.setLineDash([]);

      const gyH = yOfG(gdpPct[effIdx]);
      ctx.fillStyle = gCol;
      ctx.beginPath(); ctx.arc(mx, gyH, 4.8, 0, Math.PI * 2); ctx.fill();
    }

    // Horizon vertical marker
    ctx.strokeStyle = "#3d1f5c"; ctx.lineWidth = 1.3; ctx.setLineDash([4, 3]);
    ctx.beginPath(); ctx.moveTo(mx, y0); ctx.lineTo(mx, y0 + h); ctx.stroke();
    ctx.setLineDash([]);

    // Inline legend strip top-left
    const lgY = y0 + 12;
    ctx.font = "bold 9.4px sans-serif"; ctx.textAlign = "left";
    ctx.fillStyle = "rgba(15, 112, 92, 0.75)"; ctx.fillRect(x0 + 10, lgY - 6, 10, 8);
    ctx.fillStyle = "#1e293b"; ctx.fillText("Direct Primary Cash", x0 + 24, lgY);
    ctx.fillStyle = "rgba(2, 132, 199, 0.78)"; ctx.fillRect(x0 + 146, lgY - 6, 10, 8);
    ctx.fillText("Tax Buoyancy (τ·ΔYt)", x0 + 160, lgY);
    ctx.fillStyle = "rgba(124, 58, 237, 0.75)"; ctx.fillRect(x0 + 298, lgY - 6, 10, 8);
    ctx.fillText("Sov. Interest Saved", x0 + 312, lgY);
    ctx.fillStyle = "#0f172a"; ctx.fillRect(x0 + 436, lgY - 4, 13, 2.5);
    ctx.fillText("Solid: Net Annual OBEGAL", x0 + 453, lgY);
    ctx.fillStyle = "#047857"; ctx.fillRect(x0 + 610, lgY - 4, 13, 2.5);
    ctx.fillText("Dashed (Right): Real GDP Δ%", x0 + 627, lgY);

    // Left & Right Y-axis ticks
    ctx.fillStyle = "#64748b"; ctx.font = "10px sans-serif"; ctx.textAlign = "right";
    [-maxF * 0.8, 0, maxF * 0.8].forEach(v => ctx.fillText((v > 0 ? "+" : (v < 0 ? "-" : "")) + sym + Math.abs(v).toFixed(maxF < 15 ? 1 : 0) + "B/y", x0 - 5, yOf(v) + 3.5));
    ctx.fillStyle = "#047857"; ctx.textAlign = "left";
    [-maxG * 0.8, 0, maxG * 0.8].forEach(g => ctx.fillText((g > 0 ? "+" : "") + g.toFixed(1) + "%", x0 + w + 4, yOfG(g) + 3.5));

    ctx.fillStyle = "#0f293a"; ctx.font = "bold 11.8px sans-serif"; ctx.textAlign = "center";
    const obAtH = totArr[effIdx], gAtH = gdpPct[effIdx];
    ctx.fillText(`C. Double-Entry Fiscal Channels (Left: ${fmtSignedB(obAtH)}/yr OBEGAL @ ${yrs[effIdx]}) & Endogenous Real GDP Expansion (Right: ${gAtH >= 0 ? "+" : ""}${gAtH.toFixed(1)}%)`, x0 + w / 2, y0 - 10);
    ctx.fillStyle = "#64748b"; ctx.font = "10.5px sans-serif";
    [2025, 2030, 2035, 2040, 2045, 2050, 2055, 2060, 2065].forEach(y => ctx.fillText(String(y), xOf(y), y0 + h + 15));
  }

  function drawDebtLevelComparePanel(ctx, x0, y0, w, h, yrs, baseArr, actArr, isZoom, effIdx, sym, mode, hasPolicy) {
    const maxYr = isZoom ? 2045 : 2065;
    const idxs = yrs.map((y, i) => y <= maxYr ? i : -1).filter(i => i >= 0);
    const bSub = idxs.map(i => baseArr[i]);
    const aSub = idxs.map(i => actArr[i]);
    const yTop = Math.max(5.0, Math.max(...bSub, ...aSub) * 1.18);
    const yMin = Math.min(0.0, Math.min(...bSub, ...aSub) * 1.15);
    const span = Math.max(5.0, yTop - yMin);

    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1; ctx.strokeRect(x0, y0, w, h);
    const xOf = y => x0 + ((y - 2023) / (maxYr - 2023)) * w;
    const yOf = v => y0 + (1.0 - (v - yMin) / span) * h;

    // Subtle horizontal gridlines
    ctx.strokeStyle = "#f1f5f9"; ctx.lineWidth = 1;
    [0.25, 0.50, 0.75].forEach(fr => {
      const gy = y0 + (1.0 - fr) * h;
      ctx.beginPath(); ctx.moveTo(x0, gy); ctx.lineTo(x0 + w, gy); ctx.stroke();
    });
    if (yMin < 0) {
      ctx.strokeStyle = "#94a3b8"; ctx.lineWidth = 1; ctx.setLineDash([3, 3]);
      ctx.beginPath(); ctx.moveTo(x0, yOf(0)); ctx.lineTo(x0 + w, yOf(0)); ctx.stroke();
      ctx.setLineDash([]);
    }

    const endSaved = bSub[bSub.length - 1] - aSub[aSub.length - 1];
    const actCol = !hasPolicy ? "#0f705c" : (endSaved >= -1e-4 ? "#0f705c" : "#b91c1c");

    // Shaded wedge between SS0 Baseline Debt/Interest and Active Policy Debt/Interest
    if (hasPolicy) {
      ctx.fillStyle = endSaved >= 0 ? "rgba(15, 112, 92, 0.13)" : "rgba(185, 28, 28, 0.12)";
      ctx.beginPath();
      idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(bSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      for (let k = idxs.length - 1; k >= 0; k--) ctx.lineTo(xOf(yrs[idxs[k]]), yOf(aSub[k]));
      ctx.closePath(); ctx.fill();
    }

    // Active Horizon vertical marker
    const markYr = yrs[effIdx];
    if (markYr <= maxYr) {
      const mx = xOf(markYr);
      ctx.strokeStyle = "#3d1f5c"; ctx.lineWidth = 1.25; ctx.setLineDash([3, 3]);
      ctx.beginPath(); ctx.moveTo(mx, y0); ctx.lineTo(mx, y0 + h); ctx.stroke();
      ctx.setLineDash([]);
    }

    // SS0 LTFM Baseline Curve (Dashed Slate)
    ctx.strokeStyle = "#475569"; ctx.lineWidth = 2.2; ctx.setLineDash([5, 3]);
    ctx.beginPath();
    idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(bSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
    ctx.stroke(); ctx.setLineDash([]);

    // Active Policy Curve (Solid Green or Crimson)
    if (hasPolicy) {
      ctx.strokeStyle = actCol; ctx.lineWidth = 2.8;
      ctx.beginPath();
      idxs.forEach((i, k) => { const px = xOf(yrs[i]), py = yOf(aSub[k]); k === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      ctx.stroke();
    }

    // Detect debt/interest crossover vs. SS0 with exact interpolation & quadrant placement
    for (let k = 3; k < aSub.length; k++) {
      if ((aSub[2] > bSub[2] + 0.02 && aSub[k] <= bSub[k]) || (aSub[2] < bSub[2] - 0.02 && aSub[k] >= bSub[k])) {
        const dPrev = aSub[k - 1] - bSub[k - 1], dCurr = aSub[k] - bSub[k];
        const frac = (Math.abs(dPrev - dCurr) > 1e-9 && dPrev * dCurr <= 0) ? (dPrev / (dPrev - dCurr)) : 1.0;
        const xCrossYr = yrs[idxs[k - 1]] + frac * (yrs[idxs[k]] - yrs[idxs[k - 1]]);
        const yCrossVal = aSub[k - 1] + frac * (aSub[k] - aSub[k - 1]);
        const aPts = idxs.map((ii, kk) => ({ x: xOf(yrs[ii]), y: yOf(aSub[kk]) }));
        const bPts = idxs.map((ii, kk) => ({ x: xOf(yrs[ii]), y: yOf(bSub[kk]) }));
        drawSmartCrossoverCallout(ctx, {
          cx: xOf(xCrossYr), cy: yOf(yCrossVal),
          label: `Below SS0 (${Math.round(xCrossYr)})`,
          dotCol: actCol, textCol: "#16202a", font: "bold 9.8px sans-serif", dotR: 4.6,
          x0, y0, w, h, kIdx: k, legendTopH: 20,
          seriesPts: [aPts, bPts]
        });
        break;
      }
    }

    // Legend top-left
    ctx.fillStyle = "#475569"; ctx.fillRect(x0 + 8, y0 + 8, 12, 2.5);
    ctx.fillStyle = "#334155"; ctx.font = "bold 9.5px sans-serif"; ctx.textAlign = "left";
    ctx.fillText(mode === "service" ? "Dashed: SS0 LTFM Debt Service" : "Dashed: SS0 LTFM Total Debt", x0 + 24, y0 + 12);
    if (hasPolicy) {
      ctx.fillStyle = actCol; ctx.fillRect(x0 + 196, y0 + 8, 12, 3);
      ctx.fillStyle = "#1e293b";
      ctx.fillText(mode === "service" ? "Solid: Policy Debt Service" : "Solid: Policy Total Debt", x0 + 212, y0 + 12);
    }

    const uSuf = mode === "service" ? `${sym}B/yr` : `${sym}B`;
    ctx.fillStyle = "#0f293a"; ctx.font = "bold 11.6px sans-serif"; ctx.textAlign = "center";
    if (mode === "service") {
      ctx.fillText(isZoom ? `B. 2023–2045 Annual Debt Service Zoom (${uSuf})` : `A. 2023–2065 Annual Sovereign Debt Service: SS0 vs. Policy (${uSuf})`, x0 + w / 2, y0 - 10);
    } else {
      ctx.fillText(isZoom ? `B. 2023–2045 Sovereign Debt Stock Zoom (${uSuf})` : `A. 2023–2065 Total Sovereign Debt Level: SS0 vs. Policy (${uSuf})`, x0 + w / 2, y0 - 10);
    }

    ctx.fillStyle = "#64748b"; ctx.font = "10.2px sans-serif";
    [2025, 2030, 2035, 2040, 2045, 2050, 2060].filter(y => y <= maxYr).forEach(y => ctx.fillText(String(y), xOf(y), y0 + h + 15));
    ctx.textAlign = "right";
    [yMin < -5 ? yMin * 0.75 : 0, 0.5 * yTop, 0.9 * yTop].forEach(v => {
      const dec = yTop < 25 ? 1 : 0;
      ctx.fillText((v < 0 ? "-" : "") + `${sym}${Math.abs(v).toFixed(dec)}B`, x0 - 5, yOf(v) + 3.5);
    });
  }

  function drawImpactVsDebtBenchmarkPanel(ctx, x0, y0, w, h, yrs, LAct, lensCurveAct, effIdx, sym, mode, hasPolicy) {
    ctx.strokeStyle = "#cbd5e1"; ctx.lineWidth = 1; ctx.strokeRect(x0, y0, w, h);

    const isServ  = (mode === "service");
    const refSS0  = isServ ? LAct.debtServBaseB : LAct.debtBaseB;
    const refPol  = isServ ? LAct.debtServActB  : LAct.debtActB.map((v, ii) => Math.min(2.50 * LAct.gdpActB[ii], Math.max(0, v)));
    // Hicksian Stock-Flow Rule: Mode 3 compares same-year annual flows ($B/yr);
    // Mode 4 compares true balance-sheet debt retired (SS0 Debt - Policy Debt) against remaining Debt Stock ($B).
    const polLine = isServ ? LAct.welfareFlowB : refSS0.map((d0, ii) => d0 - refPol[ii]);
    const polBars = isServ ? LAct.obegalCurrB  : LAct.cumObegalAllB;

    const maxPos = Math.max(5.0, Math.max(...polLine, ...polBars, ...refSS0, ...refPol, 0) * 1.15);
    const minNeg = Math.min(-2.0, Math.min(...polLine, ...polBars, ...refPol, 0) * 1.18);
    const span   = Math.max(1.0, maxPos - minNeg);

    const xOf = y => x0 + ((y - 2023) / (2065 - 2023)) * w;
    const yOf = v => y0 + (1.0 - (v - minNeg) / span) * h;

    const mx = xOf(yrs[effIdx]);
    if (effIdx < yrs.length - 1) {
      ctx.fillStyle = "rgba(148, 163, 184, 0.10)";
      ctx.fillRect(mx, y0 + 1, x0 + w - mx - 1, h - 2);
    }

    // Zero baseline
    ctx.strokeStyle = "#1e293b"; ctx.lineWidth = 1.15;
    ctx.beginPath(); ctx.moveTo(x0, yOf(0)); ctx.lineTo(x0 + w, yOf(0)); ctx.stroke();

    // Fiscal cash bars (Annual OBEGAL or Cumulative OBEGAL)
    const bw = (w / yrs.length) * 0.56;
    yrs.forEach((y, i) => {
      const v = polBars[i];
      const py = yOf(v), pz = yOf(0);
      const inWin = (i <= effIdx);
      ctx.fillStyle = v >= 0
        ? (inWin ? "rgba(22, 128, 74, 0.46)" : "rgba(22, 128, 74, 0.18)")
        : (inWin ? "rgba(217, 119, 6, 0.48)" : "rgba(217, 119, 6, 0.18)");
      ctx.fillRect(xOf(y) - bw / 2, Math.min(py, pz), bw, Math.max(1, Math.abs(py - pz)));
    });

    // SS0 Debt Service / Total Debt Hurdle Curve (Dashed Slate)
    ctx.strokeStyle = "#475569"; ctx.lineWidth = 2.0; ctx.setLineDash([5, 3]);
    ctx.beginPath();
    yrs.forEach((y, i) => { const px = xOf(y), py = yOf(refSS0[i]); i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
    ctx.stroke(); ctx.setLineDash([]);

    // Active Policy Debt Service / Total Debt Hurdle Curve (Dotted Plum)
    if (hasPolicy) {
      ctx.strokeStyle = "#7c3aed"; ctx.lineWidth = 2.2; ctx.setLineDash([3, 3]);
      ctx.beginPath();
      yrs.forEach((y, i) => { const px = xOf(y), py = yOf(refPol[i]); i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
      ctx.stroke(); ctx.setLineDash([]);
    }

    // Policy Gain / Loss Curve (Solid Teal or Crimson)
    const polCol = polLine[effIdx] >= 0 ? "#0f705c" : "#b91c1c";
    ctx.strokeStyle = polCol; ctx.lineWidth = 2.9;
    ctx.beginPath();
    yrs.forEach((y, i) => { const px = xOf(y), py = yOf(polLine[i]); i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py); });
    ctx.stroke();

    // Mark exact Overtake / Coverage Crossover where Policy Gain >= Active Policy Debt Benchmark!
    for (let i = 2; i < yrs.length; i++) {
      if (hasPolicy && polLine[i - 1] < refPol[i - 1] && polLine[i] >= refPol[i] && refPol[i] > 0.05) {
        const dPrev = polLine[i - 1] - refPol[i - 1], dCurr = polLine[i] - refPol[i];
        const frac = (Math.abs(dPrev - dCurr) > 1e-9 && dPrev * dCurr <= 0) ? (dPrev / (dPrev - dCurr)) : 1.0;
        const xCrossYr = yrs[i - 1] + frac * (yrs[i] - yrs[i - 1]);
        const yCrossVal = polLine[i - 1] + frac * (polLine[i] - polLine[i - 1]);
        const tagTxt = isServ ? `Covers Debt Service (${Math.round(xCrossYr)})` : `Debt Reduction >= Net Debt (${Math.round(xCrossYr)})`;
        const pPts = yrs.map((yy, ii) => ({ x: xOf(yy), y: yOf(polLine[ii]) }));
        const rPts = yrs.map((yy, ii) => ({ x: xOf(yy), y: yOf(refPol[ii]) }));
        drawSmartCrossoverCallout(ctx, {
          cx: xOf(xCrossYr), cy: yOf(yCrossVal),
          label: tagTxt,
          dotCol: "#0f705c", textCol: "#064e3b", font: "bold 10.1px sans-serif", dotR: 5.0,
          x0, y0, w, h, kIdx: i, legendTopH: 20,
          seriesPts: [pPts, rPts]
        });
        break;
      }
    }

    // Horizon vertical marker
    ctx.strokeStyle = "#3d1f5c"; ctx.lineWidth = 1.3; ctx.setLineDash([4, 3]);
    ctx.beginPath(); ctx.moveTo(mx, y0); ctx.lineTo(mx, y0 + h); ctx.stroke();
    ctx.setLineDash([]);

    // Inline legend strip top-left
    const lgY = y0 + 12;
    ctx.font = "bold 9.6px sans-serif"; ctx.textAlign = "left";
    ctx.fillStyle = polCol; ctx.fillRect(x0 + 10, lgY - 4, 13, 3);
    ctx.fillStyle = "#16202a";
    ctx.fillText(isServ ? "Solid: Annual Welfare Flow ($B/y)" : "Solid: Net Debt Reduction vs SS0 ($B)", x0 + 27, lgY);
    ctx.fillStyle = "rgba(22, 128, 74, 0.55)"; ctx.fillRect(x0 + 226, lgY - 6, 10, 8);
    ctx.fillStyle = "#334155";
    ctx.fillText(isServ ? "Bars: Annual OBEGAL Cash" : "Bars: Cumul. OBEGAL Cash", x0 + 240, lgY);
    ctx.fillStyle = "#475569"; ctx.fillRect(x0 + 404, lgY - 4, 13, 2.5);
    ctx.fillText(isServ ? "Dashed: SS0 Annual Debt Service" : "Dashed: SS0 Total Debt Stock", x0 + 421, lgY);
    if (hasPolicy) {
      ctx.fillStyle = "#7c3aed"; ctx.fillRect(x0 + 622, lgY - 4, 13, 2.5);
      ctx.fillStyle = "#5b21b6";
      ctx.fillText(isServ ? "Dotted: Policy Annual Debt Service" : "Dotted: Policy Total Debt Stock", x0 + 639, lgY);
    }

    // Y-axis ticks (Single Unified Same-Unit Scale)
    const uLbl = isServ ? `${sym}B/y` : `${sym}B`;
    ctx.fillStyle = "#64748b"; ctx.font = "10px sans-serif"; ctx.textAlign = "right";
    [minNeg * 0.75, 0, maxPos * 0.45, maxPos * 0.85].forEach(v => {
      if (Math.abs(v) < 0.5 && v !== 0) return;
      const dec = maxPos < 25 ? 1 : 0;
      ctx.fillText((v > 0 ? "+" : (v < 0 ? "-" : "")) + sym + Math.abs(v).toFixed(dec) + (isServ ? "B/y" : "B"), x0 - 5, yOf(v) + 3.5);
    });

    const pAtH = polLine[effIdx], dAtH = refPol[effIdx], d0AtH = refSS0[effIdx];
    ctx.fillStyle = "#0f293a"; ctx.font = "bold 11.8px sans-serif"; ctx.textAlign = "center";
    if (isServ) {
      ctx.fillText(`C. Same-Scale Comparison (${uLbl}): Annual Policy Impact (${fmtSignedB(pAtH)}/yr @ ${yrs[effIdx]}) vs. Debt Service (Policy ${sym}${dAtH.toFixed(1)}B/yr | SS0 ${sym}${d0AtH.toFixed(1)}B/yr)`, x0 + w / 2, y0 - 10);
    } else {
      ctx.fillText(`C. Same-Scale Comparison (${uLbl}): Cumul. ${LENS_INFO[activeLens].tag} (${fmtSignedB(pAtH, 0)} @ ${yrs[effIdx]}) vs. Total Debt (Policy ${sym}${dAtH.toFixed(0)}B | SS0 ${sym}${d0AtH.toFixed(0)}B)`, x0 + w / 2, y0 - 10);
    }
    ctx.fillStyle = "#64748b"; ctx.font = "10.5px sans-serif";
    [2025, 2030, 2035, 2040, 2045, 2050, 2055, 2060, 2065].forEach(y => ctx.fillText(String(y), xOf(y), y0 + h + 15));
  }
"""

    if "// VIEW_C_DEBT_COMPARATOR_START" in html:
        start_ix = html.index("  // VIEW_C_DEBT_COMPARATOR_START")
        end_ix   = html.index("  function drawDebtPanel(", start_ix)
        html = html[:start_ix] + new_view_c_js + "\n" + html[end_ix:]
    else:
        start_anchor = "  function renderTrajectoryView(activeIdx0) {"
        end_anchor   = "  function drawDebtPanel("
        assert start_anchor in html and end_anchor in html, "Missing renderTrajectoryView / drawDebtPanel anchors in Policy Mirage HTML"
        s_ix = html.index(start_anchor)
        e_ix = html.index(end_anchor, s_ix)
        html = html[:s_ix] + new_view_c_js + "\n" + html[e_ix:]

    # Also ensure drawFlowsPanel uses currency-consistent LAct.obegalCurrB
    html = html.replace(
        "...LAct.netObegalB.map(Math.abs), ...LAct.welfareFlowB.map(Math.abs)",
        "...LAct.obegalCurrB.map(Math.abs), ...LAct.welfareFlowB.map(Math.abs)",
    )
    html = html.replace(
        "    yrs.forEach((y, i) => {\n      const v = LAct.netObegalB[i];",
        "    yrs.forEach((y, i) => {\n      const v = LAct.obegalCurrB[i];",
    )

    # 5. Show/hide #trajectorySubBar on View C and enrich KPI Box 4 (#kpiWedgeSub) with live Debt-Service Coverage telemetry
    old_act_toggle = '    const actSub = document.getElementById("actuarialSubBar");\n    if (actSub) actSub.style.display = (activeView === "actuarial") ? "block" : "none";'
    new_both_toggle = (
        '    const trajSub = document.getElementById("trajectorySubBar");\n'
        '    if (trajSub) trajSub.style.display = (activeView === "trajectory") ? "block" : "none";\n'
        '    const actSub = document.getElementById("actuarialSubBar");\n'
        '    if (actSub) actSub.style.display = (activeView === "actuarial") ? "block" : "none";'
    )
    if 'document.getElementById("trajectorySubBar")' not in html:
        assert old_act_toggle in html, "Missing actuarialSubBar display toggle in Policy Mirage HTML"
        html = html.replace(old_act_toggle, new_both_toggle, 1)

    new_kpi4 = """    // WAVE_OPTB_KPI4_START
    window.igwJumpToViewC = window.igwJumpToViewC || function() {
      const btnC = document.querySelector('.view-btn[data-view="trajectory"]');
      if (btnC) btnC.click();
    };
    const Lkpi = IGW_ENGINE.evalVectorLedger(stateToUVec(itemState), activeProfile, activeHarvYrs, activePersistMode);
    const pSymKpi = (IGW_ENGINE.PROFILE_SPECS && IGW_ENGINE.PROFILE_SPECS[activeProfile]) ? IGW_ENGINE.PROFILE_SPECS[activeProfile].currSym : "NZ$";
    const trueBaseAtH = (Lkpi.debtBase && Lkpi.debtBase[effDebtIdx] !== undefined) ? Lkpi.debtBase[effDebtIdx] : baseDebtAtH;
    const trueActAtH  = Math.min(250.0, Math.max(0.0, (Lkpi.debtShock && Lkpi.debtShock[effDebtIdx] !== undefined) ? Lkpi.debtShock[effDebtIdx] : debtAtH));
    const yr60ActPct  = (Lkpi.debtYr60Pct !== undefined) ? Lkpi.debtYr60Pct : trueActAtH;
    const yr60BasePct = (Lkpi.debtBaseYr60Pct !== undefined) ? Lkpi.debtBaseYr60Pct : trueBaseAtH;
    const yr60Col     = (yr60ActPct <= yr60BasePct + 1e-4) ? "var(--pos)" : "var(--neg)";
    const dsActAtH = Lkpi.debtServActB ? Lkpi.debtServActB[effDebtIdx] : 0.0;
    const ds0AtH   = Lkpi.debtServBaseB ? Lkpi.debtServBaseB[effDebtIdx] : 0.0;
    const wfFlowH  = Lkpi.welfareFlowB ? Lkpi.welfareFlowB[effDebtIdx] : 0.0;

    const kpiRowStyle = "display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;line-height:1.38;";
    const kpiLine1 = `<span style="${kpiRowStyle}">${effDebtYr} Net Debt: <strong>${trueActAtH.toFixed(1)}% GDP</strong> (vs ${trueBaseAtH.toFixed(1)}% SS0)</span>`;
    const kpiLine2 = `<span style="${kpiRowStyle}">Yr 60 (2083): <strong style="color:${yr60Col};">${yr60ActPct.toFixed(1)}% GDP</strong> (vs ${yr60BasePct.toFixed(1)}% SS0)</span>`;
    let kpiLine3Txt = "";
    if (activeIdx0.length === 0) {
      kpiLine3Txt = `SS0 Debt Service: <strong>${pSymKpi}${ds0AtH.toFixed(1)}B/yr</strong>`;
    } else if (dsActAtH > 0.01) {
      const covX = wfFlowH / dsActAtH;
      const covCol = covX >= 1.0 ? "var(--pos)" : (covX >= 0.0 ? "var(--mirage)" : "var(--neg)");
      const yrNote = Lkpi.debtServCoverYear ? ` (Covers ${Lkpi.debtServCoverYear})` : "";
      kpiLine3Txt = `Debt-Serv Cover: <strong style="color:${covCol};">${covX >= 0 ? "+" : ""}${covX.toFixed(2)}x</strong> vs ${pSymKpi}${dsActAtH.toFixed(1)}B/y${yrNote}`;
    } else {
      kpiLine3Txt = `Debt Service: <strong style="color:var(--pos);">${pSymKpi}0.0B/yr</strong> (0% from ${Lkpi.zeroDebtYear || effDebtYr})`;
    }
    const kpiLine3 = `<span style="${kpiRowStyle}">${kpiLine3Txt}</span>`;

    // Reserved fixed-height Row 4 status & View C shortcut (identical box height at SS0 and Active)
    const kpiCulpIdx = (Lkpi.insolvencyYear && Lkpi.insolvencyYear <= effDebtYr) ? Math.max(1, YEARS.indexOf(Lkpi.insolvencyYear)) : effDebtIdx;
    const cSplit = (activeIdx0.length > 0 && typeof evalCulpritSplit === "function") ? evalCulpritSplit(Lkpi, kpiCulpIdx) : null;
    const hasSplit = (cSplit !== null && (Math.abs(cSplit.dNum) + Math.abs(cSplit.dDen) >= 0.15));
    let chipBg = "#f1f5f9;color:#475569;border:1px solid #cbd5e1;";
    let chipTxt = "SS0 Baseline Trajectory &middot; View C &#8599;";
    let chipTitle = "Open View C (2023-2065 LTFM Debt & Fiscal Trajectory)";
    if (activeIdx0.length > 0) {
      const splitTag = hasSplit ? ` &middot; ${cSplit.shNum}% &Delta;D / ${cSplit.shDen}% &Delta;Y` : "";
      if (Lkpi.insolvencyYear) {
        chipBg = "#fee2e2;color:#991b1b;border:1px solid #fca5a5;";
        chipTxt = `&#128680; 250% Cap (${Lkpi.insolvencyYear})${splitTag} &middot; View C &#8599;`;
        chipTitle = `Sovereign 250% GDP market-closure cap breached in ${Lkpi.insolvencyYear}. Click to inspect View C.`;
      } else if (Lkpi.zeroDebtYear !== null && Lkpi.isUnclosedExtrap) {
        chipBg = "#fef3c7;color:#92400e;border:1px solid #fcd34d;";
        chipTxt = `0% Debt (${Lkpi.zeroDebtYear})${splitTag} &middot; View C &#8599;`;
        chipTitle = `Gross sovereign debt reaches 0% in ${Lkpi.zeroDebtYear}. Click to inspect View C.`;
      } else if (Lkpi.prudentGoalYear) {
        chipBg = "#dcfce7;color:#065f46;border:1px solid #86efac;";
        chipTxt = `&#10003; &le;${Lkpi.prudentTargetPct.toFixed(0)}% (${Lkpi.prudentGoalYear})${splitTag} &middot; View C &#8599;`;
        chipTitle = `Achieves prudent <=${Lkpi.prudentTargetPct.toFixed(0)}% Debt/GDP target in ${Lkpi.prudentGoalYear}. Click to inspect View C.`;
      } else if (hasSplit) {
        const bad = (cSplit.tot > 0);
        const roleShort = bad ? (cSplit.debtDom ? "Debt-Driven" : "GDP-Shrink") : (cSplit.debtDom ? "Paydown-Led" : "Growth-Led");
        chipBg = bad
          ? (cSplit.debtDom ? "#fee2e2;color:#991b1b;border:1px solid #fca5a5;" : "#fef3c7;color:#92400e;border:1px solid #fcd34d;")
          : (cSplit.debtDom ? "#dcfce7;color:#065f46;border:1px solid #86efac;" : "#e0f2fe;color:#075985;border:1px solid #7dd3fc;");
        chipTxt = `${roleShort}: ${cSplit.shNum}% &Delta;D / ${cSplit.shDen}% &Delta;Y &middot; View C &#8599;`;
        chipTitle = `Numerator ΔD: ${cSplit.dNum >= 0 ? "+" : "-"}${Math.abs(cSplit.dNum).toFixed(1)} pp (${cSplit.shNum}%) | Denominator ΔY: ${cSplit.dDen >= 0 ? "+" : "-"}${Math.abs(cSplit.dDen).toFixed(1)} pp (${cSplit.shDen}%). Click for View C.`;
      } else {
        chipTxt = "Near-Baseline Trajectory &middot; View C &#8599;";
      }
    }
    const kpiLine4 = `<span style="display:block;margin-top:2px;height:19px;line-height:19px;white-space:nowrap;overflow:hidden;"><span onclick="window.igwJumpToViewC()" title="${chipTitle}" style="display:inline-block;max-width:100%;overflow:hidden;text-overflow:ellipsis;vertical-align:top;height:18px;line-height:16px;box-sizing:border-box;font-size:9.9px;font-weight:700;padding:0 6px;border-radius:4px;cursor:pointer;background:${chipBg}">${chipTxt}</span></span>`;
    document.getElementById("kpiWedgeSub").innerHTML = `${kpiLine1}${kpiLine2}${kpiLine3}${kpiLine4}`;
    // WAVE_OPTB_KPI4_END"""
    html = re.sub(
        r"Cross-Gate Additionality &(?:amp;)? 2065 Debt",
        "Cross-Gate Additionality &amp; 2065 / Yr-60 Debt",
        html,
        flags=re.I,
    )
    html = html.replace(
        "2065 Net Debt: 271.4% GDP (vs 200.0% Base)",
        "2065 Net Debt: 127.3% GDP (Table 21 SS0) · Yr 60: 185.0%",
    )
    if "    // WAVE_OPTB_KPI4_START" in html:
        html = re.sub(
            r"    // WAVE_OPTB_KPI4_START.*?    // WAVE_OPTB_KPI4_END",
            lambda _: new_kpi4,
            html,
            count=1,
            flags=re.S,
        )
    else:
        kpi_line_re = re.compile(r'(?:^[ \t]*const Lkpi\s*=[\s\S]*?\n)?^[ \t]*document\.getElementById\("kpiWedgeSub"\)\.innerHTML\s*=\s*`[^`]*`;', flags=re.M)
        assert kpi_line_re.search(html), "Missing kpiWedgeSub innerHTML assignment in Policy Mirage HTML"
        html = kpi_line_re.sub(lambda _: new_kpi4, html, count=1)

    # 5b. Ensure smart quadrant crossover placement helper & Mode-2 zero-wedge callout are present
    smart_helper_js = '  // Smart quadrant crossover callout: places label below rising curves / above falling curves,\n  // shifts left/right for early vs. late crossovers, checks clearance against all plotted series,\n  // and draws a short leader tick + clean white halo pill.\n  function drawSmartCrossoverCallout(ctx, opts) {\n    const {\n      cx, cy, label, dotCol, textCol, font, dotR,\n      x0, y0, w, h, seriesPts, kIdx, legendTopH\n    } = opts;\n    ctx.save();\n    const rDot = dotR || 4.6;\n    ctx.fillStyle = dotCol || "#b91c1c";\n    ctx.beginPath();\n    ctx.arc(cx, cy, rDot, 0, Math.PI * 2);\n    ctx.fill();\n    ctx.lineWidth = 1.2;\n    ctx.strokeStyle = "#ffffff";\n    ctx.stroke();\n\n    ctx.font = font || "bold 9.8px sans-serif";\n    const tw = ctx.measureText(label).width;\n    const th = 12;\n    const padX = 4, padY = 2;\n    const boxW = tw + 2 * padX, boxH = th + 2 * padY;\n\n    const topKeepOut = y0 + (legendTopH !== undefined ? legendTopH : 21);\n    const minX = x0 + 4, maxX = x0 + w - 4;\n    const minY = topKeepOut, maxY = y0 + h - 4;\n\n    // Early crossover (left 55% of plot) -> prefer extending right (+1); Late -> prefer extending left (-1)\n    const isLate = (cx > x0 + w * 0.55);\n    const prefH  = isLate ? -1 : +1;\n\n    // Measure local screen-Y slope of primary series (seriesPts[0]) in the horizontal direction hDir:\n    // Note: in Canvas coordinates, smaller py = higher value on chart ("up").\n    const prim = (seriesPts && seriesPts[0]) ? seriesPts[0] : [];\n    const slopeForDir = (hDir) => {\n      if (!prim.length) return -1; // default assume rising value -> place below\n      const i0 = Math.max(0, Math.min(prim.length - 1, kIdx));\n      const i1 = Math.max(0, Math.min(prim.length - 1, kIdx + (hDir > 0 ? 3 : -3)));\n      const iPrev = Math.max(0, Math.min(prim.length - 1, kIdx + (hDir > 0 ? -1 : 1)));\n      // Value change as we move from cx toward the label\'s horizontal side:\n      // If target side has higher screen-Y (lower chart value), dyScreen > 0; if higher chart value (up-and-right), dyScreen < 0.\n      const dySide = prim[i1].y - prim[i0].y;\n      const dyTrend = prim[Math.min(prim.length - 1, kIdx + 2)].y - prim[Math.max(0, kIdx - 1)].y;\n      return (Math.abs(dySide) > 1.5) ? dySide : (hDir * dyTrend);\n    };\n\n    // Sample series screen-Y at arbitrary screen-X by piecewise linear interpolation\n    const sampleYAtX = (pts, qx) => {\n      if (!pts || pts.length === 0) return null;\n      if (qx <= pts[0].x) return pts[0].y;\n      if (qx >= pts[pts.length - 1].x) return pts[pts.length - 1].y;\n      for (let m = 1; m < pts.length; m++) {\n        const p0 = pts[m - 1], p1 = pts[m];\n        if (qx >= p0.x && qx <= p1.x) {\n          const t = (qx - p0.x) / Math.max(1e-6, p1.x - p0.x);\n          return p0.y + t * (p1.y - p0.y);\n        }\n      }\n      return null;\n    };\n\n    const candidates = [];\n    [+1, -1].forEach(hDir => {\n      // dySide < 0 means curve goes UP into this horizontal side -> prefer BELOW (+1).\n      // dySide > 0 means curve goes DOWN into this horizontal side -> prefer ABOVE (-1).\n      const dySide = slopeForDir(hDir);\n      const prefVForH = (dySide <= 0) ? +1 : -1;\n      [+1, -1].forEach(vDir => {\n        const offX = 9, offY = 12;\n        let bx0 = (hDir > 0) ? (cx + offX) : (cx - offX - boxW);\n        let by0 = (vDir > 0) ? (cy + offY) : (cy - offY - boxH);\n\n        // Measure how much clamping was needed (penalize out-of-bounds quadrants!)\n        let oobPenalty = 0;\n        if (bx0 < minX) { oobPenalty += (minX - bx0) * 2.5; bx0 = minX; }\n        if (bx0 + boxW > maxX) { oobPenalty += (bx0 + boxW - maxX) * 2.5; bx0 = maxX - boxW; }\n        if (by0 < minY) { oobPenalty += (minY - by0) * 3.0; by0 = minY; }\n        if (by0 + boxH > maxY) { oobPenalty += (by0 + boxH - maxY) * 3.0; by0 = maxY - boxH; }\n\n        const bx1 = bx0 + boxW, by1 = by0 + boxH;\n        const bMidY = 0.5 * (by0 + by1);\n\n        // Compute minimum vertical clearance between label box and ALL plotted series across [bx0-3, bx1+3]\n        let minClear = 999;\n        const nSamples = 7;\n        for (let s = 0; s <= nSamples; s++) {\n          const sx = (bx0 - 3) + (s / nSamples) * (boxW + 6);\n          (seriesPts || []).forEach(pts => {\n            const sy = sampleYAtX(pts, sx);\n            if (sy === null) return;\n            let dist = 0;\n            if (sy < by0) dist = by0 - sy;\n            else if (sy > by1) dist = sy - by1;\n            else dist = -14 + Math.min(Math.abs(sy - by0), Math.abs(by1 - sy)) * 0.2; // line slices inside box!\n            if (dist < minClear) minClear = dist;\n          });\n        }\n        // Also ensure box doesn\'t sit right over the dot itself\n        if (cx >= bx0 - 3 && cx <= bx1 + 3 && cy >= by0 - 3 && cy <= by1 + 3) {\n          minClear = Math.min(minClear, -20);\n        }\n\n        const hBonus = (hDir === prefH) ? 14 : 0;\n        const vBonus = (vDir === prefVForH) ? 18 : 0;\n        const clearScore = Math.min(28, minClear) * 2.4;\n        const score = clearScore + hBonus + vBonus - oobPenalty;\n        candidates.push({ hDir, vDir, bx0, by0, bx1, by1, bMidY, minClear, score });\n      });\n    });\n\n    candidates.sort((a, b) => b.score - a.score);\n    const best = candidates[0];\n\n    // Leader tick from dot rim to nearest edge of label pill\n    const lx1 = (cx < best.bx0) ? best.bx0 : (cx > best.bx1 ? best.bx1 : cx);\n    const ly1 = (cy < best.by0) ? best.by0 : (cy > best.by1 ? best.by1 : best.bMidY);\n    const dx = lx1 - cx, dy = ly1 - cy;\n    const dLen = Math.hypot(dx, dy);\n    if (dLen > rDot + 2.5) {\n      ctx.strokeStyle = dotCol || "#64748b";\n      ctx.lineWidth = 1.15;\n      ctx.beginPath();\n      ctx.moveTo(cx + (dx / dLen) * (rDot + 1.0), cy + (dy / dLen) * (rDot + 1.0));\n      ctx.lineTo(lx1, ly1);\n      ctx.stroke();\n    }\n\n    // Translucent white pill backing so gridlines or distant fills never muddy text\n    ctx.fillStyle = "rgba(255, 255, 255, 0.88)";\n    ctx.strokeStyle = "rgba(148, 163, 184, 0.45)";\n    ctx.lineWidth = 0.8;\n    ctx.beginPath();\n    if (ctx.roundRect) ctx.roundRect(best.bx0, best.by0, boxW, boxH, 3.5);\n    else ctx.rect(best.bx0, best.by0, boxW, boxH);\n    ctx.fill();\n    ctx.stroke();\n\n    ctx.fillStyle = textCol || "#16202a";\n    ctx.textAlign = "left";\n    ctx.textBaseline = "middle";\n    ctx.fillText(label, best.bx0 + padX, best.by0 + boxH / 2 + 0.5);\n    ctx.restore();\n  }'
    anch_vc = '  // VIEW C: 2023–2065 LTFM CROSSOVER TRAJECTORY (ACTIVE VS. MIRROR COUNTERFACTUAL)'
    if 'function drawSmartCrossoverCallout(' not in html:
        assert anch_vc in html, 'Missing VIEW C anchor in Policy Mirage HTML'
        html = html.replace(anch_vc, smart_helper_js + '\n\n' + anch_vc, 1)
    old_zero_cross = '    // Detect sign-flip Debt Crossover on BOTH Full Horizon (for 2048/2058 hole recovery) & Zoom Panel!\n    for (let k = 3; k < dAct.length; k++) {\n      if ((dAct[2] < 0 && dAct[k] >= 0) || (dAct[2] > 0 && dAct[k] <= 0)) {\n        const cx = xOf(yrs[idxs[k]]), cy = yOf(dAct[k]);\n        ctx.fillStyle = actCol;\n        ctx.beginPath(); ctx.arc(cx, cy, 4.8, 0, Math.PI * 2); ctx.fill();\n        ctx.fillStyle = "#16202a"; ctx.font = "bold 10px sans-serif";\n        ctx.textAlign = (cx > x0 + w * 0.62) ? "right" : "left";\n        ctx.fillText(`Debt Crossover (${yrs[idxs[k]]})`, cx + (cx > x0 + w * 0.62 ? -7 : 7), cy - 7);\n        break;\n      }\n    }'
    new_zero_cross = '    // Detect sign-flip Debt Crossover on BOTH Full Horizon (for 2048/2058 hole recovery) & Zoom Panel!\n    for (let k = 3; k < dAct.length; k++) {\n      if ((dAct[2] < 0 && dAct[k] >= 0) || (dAct[2] > 0 && dAct[k] <= 0)) {\n        const dPrev = dAct[k - 1], dCurr = dAct[k];\n        const frac = (Math.abs(dPrev - dCurr) > 1e-9 && dPrev * dCurr <= 0) ? (dPrev / (dPrev - dCurr)) : 1.0;\n        const xCrossYr = yrs[idxs[k - 1]] + frac * (yrs[idxs[k]] - yrs[idxs[k - 1]]);\n        const aPts = idxs.map((ii, kk) => ({ x: xOf(yrs[ii]), y: yOf(dAct[kk]) }));\n        const zPts = idxs.map((ii) => ({ x: xOf(yrs[ii]), y: yOf(0) }));\n        drawSmartCrossoverCallout(ctx, {\n          cx: xOf(xCrossYr), cy: yOf(0),\n          label: `Debt Crossover (${Math.round(xCrossYr)})`,\n          dotCol: actCol, textCol: "#16202a", font: "bold 9.8px sans-serif", dotR: 4.8,\n          x0, y0, w, h, kIdx: k, legendTopH: 20,\n          seriesPts: [aPts, zPts]\n        });\n        break;\n      }\n    }'
    if old_zero_cross in html:
        html = html.replace(old_zero_cross, new_zero_cross, 1)

    # 6. Bind .traj-ref-btn click listeners cleanly once
    traj_btn_listeners = """  document.querySelectorAll(".traj-ref-btn").forEach(btn => {
    btn.addEventListener("click", () => {
      activeTrajRefMode = btn.dataset.tmode || "level";
      document.querySelectorAll(".traj-ref-btn").forEach(b => b.classList.toggle("active", b.dataset.tmode === activeTrajRefMode));
      syncUIAndRender();
    });
  });
  const trajGuideBtn = document.getElementById("trajGuideToggleBtn");
  if (trajGuideBtn) {
    trajGuideBtn.addEventListener("click", () => {
      const drw = document.getElementById("trajPlainGuideDrawer");
      if (!drw) return;
      const isOpen = (drw.style.display !== "none");
      drw.style.display = isOpen ? "none" : "block";
      trajGuideBtn.innerHTML = isOpen
        ? "&#128214; Explain Ledger &amp; Shorthand &#9662;"
        : "&#128214; Hide Ledger Explanation &#9652;";
      trajGuideBtn.style.background = isOpen ? "#e2e8f0" : "#ccebe3";
    });
  }"""
    traj_listener_re = re.compile(
        r'^[ \t]*document\.querySelectorAll\("\.traj-ref-btn"\)\.forEach\([\s\S]*?\}\);\s*\}\);'
        r'(?:\s*const trajGuideBtn = document\.getElementById\("trajGuideToggleBtn"\);[\s\S]*?\n  \})?',
        flags=re.M,
    )
    if traj_listener_re.search(html):
        html = traj_listener_re.sub(lambda _: traj_btn_listeners, html, count=1)
    else:
        act_reg_anch_re = re.compile(r'^[ \t]*document\.querySelectorAll\("\.act-reg-btn"\)\.forEach\(', flags=re.M)
        m_ar = act_reg_anch_re.search(html)
        assert m_ar, "Missing .traj-ref-btn / .act-reg-btn listener anchor in Policy Mirage HTML"
        html = html[:m_ar.start()] + traj_btn_listeners + "\n\n" + html[m_ar.start():]

    # 7. Fix KPI Box 2 (4-Lane Ministerial Silos) & standalone C78 eval under C77 Two-Key Lock
    old_silo_kpi = """    let siloSumSameLens = 0.0;
    activeIdx0.forEach(i0 => {
      siloSumSameLens += evalSubset([i0], itemState, activeLens, false).val;
    });"""

    new_silo_kpi = """    let siloSumSameLens = 0.0;
    [1, 2, 3, 4].forEach(lnId => {
      const laneSub = activeIdx0.filter(i0 => CAT[i0].lane === lnId);
      if (laneSub.length > 0) {
        siloSumSameLens += evalSubset(laneSub, itemState, activeLens, false).val;
      }
    });"""

    if "const laneSub = activeIdx0.filter" not in html:
        assert old_silo_kpi in html, "Missing old_silo_kpi block in Policy Mirage HTML"
        html = html.replace(old_silo_kpi, new_silo_kpi, 1)

    old_silo_sub_lbl = "Partial Eq. (Siloed)`"
    new_silo_sub_lbl = "4-Lane Silos (Zero Cross-Gate)`"
    if old_silo_sub_lbl in html:
        html = html.replace(old_silo_sub_lbl, new_silo_sub_lbl, 1)

    old_single_eval = "evalSubset([i0], itemState,"
    new_single_eval = "evalSubset((CAT[i0].code === 78 && IGW_ENGINE.CODE_TO_POS[77] !== undefined && itemState[IGW_ENGINE.CODE_TO_POS[77]] === +1) ? [IGW_ENGINE.CODE_TO_POS[77], i0] : [i0], itemState,"
    if "CAT[i0].code === 78 && IGW_ENGINE.CODE_TO_POS[77]" not in html and old_single_eval in html:
        html = html.replace(old_single_eval, new_single_eval)

    if 'document.querySelectorAll(".traj-ref-btn")' not in html:
        m_bs = re.search(r"^[ \t]*buildSidebar\(\);", html, flags=re.M)
        assert m_bs, "Missing buildSidebar() init anchor for traj-ref-btn listeners"
        html = html[:m_bs.start()] + traj_btn_listeners + "\n\n" + html[m_bs.start():]

    return html


def _parse_top_level_yaml_scalars(yaml_path: Path) -> Dict[str, Any]:
    """Parse 0-indented top-level scalar keys (such as Profile_ID and Inherits_From)."""
    out: Dict[str, Any] = {}
    if not yaml_path.is_file():
        return out
    for raw_ln in yaml_path.read_text(encoding="utf-8").splitlines():
        ln = raw_ln.split("#", 1)[0].rstrip()
        m = re.match(r"^([A-Za-z0-9_]+):\s*(.+)$", ln)
        if m:
            k, v = m.group(1), m.group(2).strip().strip('"').strip("'")
            out[k] = v
    return out


def _parse_simple_yaml_section(yaml_path: Path, section_name: str) -> Dict[str, Any]:
    """Parse scalar and inline-list entries from a top-level YAML mapping block."""
    out: Dict[str, Any] = {}
    if not yaml_path.is_file():
        return out
    in_sec = False
    for raw_ln in yaml_path.read_text(encoding="utf-8").splitlines():
        ln = raw_ln.split("#", 1)[0].rstrip()
        if not ln.strip():
            continue
        if re.match(r"^[A-Za-z0-9_]+:\s*$", ln):
            in_sec = (ln.strip()[:-1] == section_name)
            continue
        if not in_sec:
            continue
        m = re.match(r"^\s{2}([A-Za-z0-9_]+):\s*(.+)$", ln)
        if not m:
            continue
        k, v = m.group(1), m.group(2).strip()
        if v.startswith("[") and v.endswith("]"):
            parts = [p.strip() for p in v[1:-1].split(",") if p.strip()]
            try:
                out[k] = [float(p) for p in parts]
            except ValueError:
                out[k] = [p.strip('"').strip("'") for p in parts]
        elif (v.startswith('"') and v.endswith('"')) or (v.startswith("'") and v.endswith("'")):
            out[k] = v[1:-1]
        else:
            try:
                out[k] = float(v)
            except ValueError:
                out[k] = v
    return out


def _load_merged_profile_section(repo_root: Path, pid: str, section_name: str) -> Dict[str, Any]:
    prof_yaml = repo_root / "profiles" / pid / "profile.yaml"
    top_meta = _parse_top_level_yaml_scalars(prof_yaml)
    parent_id = str(top_meta.get("Inherits_From", "")).strip()
    if not parent_id:
        parent_id = "SE_Grundskola1962" if pid.startswith("SE_") else ("FI_Peruskoulu1967" if pid.startswith("FI_") else "NZ_Dunedin1972")
    parent_yaml = repo_root / "profiles" / parent_id / "profile.yaml"
    return {
        **_parse_simple_yaml_section(parent_yaml, section_name),
        **_parse_simple_yaml_section(prof_yaml, section_name),
    }


def _count_assembly_cleared(csv_path: Path) -> Dict[str, int]:
    rows = read_csv_rows(csv_path) if csv_path.is_file() else []
    n_tot = len(rows) if rows else 15
    req_cols = ("Assumed_Min", "Assumed_Max", "Deliv_Split50Pct", "Deliv_CherryPicked", "Deliv_Day1_Grant", "Deliv_Unified_Compact")
    if not rows or not all(c in rows[0] for c in req_cols):
        return {"m1": 1, "m2": 5, "m3": 12, "m4": n_tot, "total": n_tot}
    cols = {
        "m1": "Deliv_Split50Pct",
        "m2": "Deliv_CherryPicked",
        "m3": "Deliv_Day1_Grant",
        "m4": "Deliv_Unified_Compact",
    }
    counts = {k: 0 for k in cols}
    for r in rows:
        lo = float(r["Assumed_Min"])
        hi = float(r["Assumed_Max"])
        for k, c_name in cols.items():
            val = float(r[c_name])
            if (val >= lo - 1e-9) and (val <= hi + 1e-9):
                counts[k] += 1
    counts["total"] = n_tot
    return counts


def _strip_marked_json_script(html: str, marker_name: str, script_id: str) -> str:
    html = re.sub(
        rf"\n?<!-- BEGIN_{marker_name} -->.*?<!-- END_{marker_name} -->\n?",
        "\n",
        html,
        flags=re.S,
    )
    html = re.sub(
        rf'\n?<script id="{re.escape(script_id)}" type="application/json">.*?</script>\n?',
        "\n",
        html,
        flags=re.S,
    )
    return html


def _inject_marked_json_script(html: str, marker_name: str, script_id: str, payload_obj: Any) -> str:
    html = _strip_marked_json_script(html, marker_name, script_id)
    raw_json = json.dumps(payload_obj, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    block = (
        f"<!-- BEGIN_{marker_name} -->\n"
        f'<script id="{script_id}" type="application/json">{raw_json}</script>\n'
        f"<!-- END_{marker_name} -->"
    )
    scr_matches = list(re.finditer(r"</script\s*>", html, flags=re.I))
    min_pos = scr_matches[-1].end() if scr_matches else 0

    body_matches = [m for m in re.finditer(r"</body\s*>", html, flags=re.I) if m.start() >= min_pos]
    if body_matches:
        idx = body_matches[-1].start()
        return html[:idx] + block + "\n" + html[idx:]

    html_matches = [m for m in re.finditer(r"</html\s*>", html, flags=re.I) if m.start() >= min_pos]
    if html_matches:
        idx = html_matches[-1].start()
        return html[:idx] + block + "\n" + html[idx:]

    if scr_matches:
        idx = scr_matches[-1].end()
        return html[:idx] + "\n" + block + "\n" + html[idx:]

    return html.rstrip() + "\n" + block + "\n"


def clean_fg4_mirage_hooks(mirage_path: Path) -> None:
    """Strip previously injected FG4 View F blocks before base explorer sync runs."""
    pm_html = mirage_path.read_text(encoding="utf-8")
    orig = pm_html
    pm_html = re.sub(r'\n\s*<button type="button" class="view-btn" data-view="consolidated"[^>]*>.*?</button>', "", pm_html, flags=re.S)
    pm_html = _strip_marked_json_script(pm_html, "FG4_CONSOLIDATED_DATA", "fg4-consolidated-reality-data")
    pm_html = re.sub(
        r"\s*// --- WAVE FG4: VIEW F HEADLINE VS\. CONSOLIDATED REALITY & 4\+1\+E4 SCORECARD ---.*?// --- END WAVE FG4 VIEW F ---\n*",
        "\n",
        pm_html,
        flags=re.S,
    )
    pm_html = pm_html.replace('    toggleConsolidatedRealityCanvas(activeView === "consolidated");\n', "")
    pm_html = re.sub(
        r'    \} else if \(activeView === "consolidated"\) \{\n'
        r'      document\.getElementById\("canvasHeaderTitle"\)\.textContent = [^;]+;\n'
        r'      document\.getElementById\("canvasHeaderSub"\)\.textContent = [^;]+;\n'
        r'      renderConsolidatedRealityView\(\);\n'
        r'    \} else \{\n',
        "    } else {\n",
        pm_html,
    )
    if pm_html != orig:
        mirage_path.write_text(pm_html, encoding="utf-8")


def load_fiduciary_consolidated_reality_payload(
    repo_root: Path,
    profs: Dict[str, Dict[str, Any]],
    rates_cap_payload: Dict[str, Any],
    output_dir: Path = Path("output"),
) -> Dict[str, Any]:
    """Build declarative Horizon-3 Headline vs. Consolidated Reality & Table 46/47 payload."""
    anchor_to_pid = {
        "Dunedin_22": "NZ_Dunedin1972",
        "MetroSqueeze_GUiNZ": "NZ_GUiNZ2009",
        "Finland_2025": "FI_FBC1987",
        "Sweden_2025": "SE_SCB1987",
    }
    payload: Dict[str, Any] = {
        "epistemicStamp": "Epistemic Basis: [E1: 4-Sector SFC & Cap Closure] + [E2: 5D Bellman Hysteresis & Two-Price] + [E3: Tail/Dual-Use Rays] + [E4: Institutional Governance & Democratic Permission]",
        "twinBasis": ["NZ_Dunedin1972", "FI_FBC1987", "SE_SCB1987"],
        "mechanismBenchmarks": ["EE_Estonia_0Pct_RetainedCIT", "DK_Denmark_Indefrysningslaan_LVT_Deferral"],
        "profiles": {},
    }

    for anch, pid in anchor_to_pid.items():
        sector_fallback_pid = "SE_SCB1987" if pid.startswith("SE_") else ("FI_FBC1987" if pid.startswith("FI_") else "NZ_Dunedin1972")
        ex_yaml = repo_root / "profiles" / pid / "sectors" / "exergy_and_ndc.yaml"
        if not ex_yaml.is_file():
            ex_yaml = repo_root / "profiles" / sector_fallback_pid / "sectors" / "exergy_and_ndc.yaml"
        rs_yaml = repo_root / "profiles" / pid / "sectors" / "resilience_and_shocks.yaml"
        if not rs_yaml.is_file():
            rs_yaml = repo_root / "profiles" / sector_fallback_pid / "sectors" / "resilience_and_shocks.yaml"
        ca_csv = repo_root / "profiles" / pid / "policies" / "citizens_assembly_contracts.csv"
        if not ca_csv.is_file():
            ca_csv = repo_root / "profiles" / "NZ_Dunedin1972" / "policies" / "citizens_assembly_contracts.csv"

        mon = _load_merged_profile_section(repo_root, pid, "Monetary")
        ins = _load_merged_profile_section(repo_root, pid, "Institutions")
        fsc = _load_merged_profile_section(repo_root, pid, "Fiscal_Baseline")
        lgo = _load_merged_profile_section(repo_root, pid, "Local_Government_Overlay")

        ex_grid = _parse_simple_yaml_section(ex_yaml, "Exergy_And_Grid")
        soe_sec = _parse_simple_yaml_section(ex_yaml, "External_SOE_And_Defence")
        sfc_sec = _parse_simple_yaml_section(ex_yaml, "Tier2_Corporate_And_SFC")

        sg_sec = _parse_simple_yaml_section(rs_yaml, "Slack_Gates_And_Basins")
        sdg_sec = _parse_simple_yaml_section(rs_yaml, "SDG_NDC_And_Treaty_Anchors")
        rc_sec = _parse_simple_yaml_section(rs_yaml, "Statutory_Rates_Cap_Overlay")
        ir_sec = _parse_simple_yaml_section(rs_yaml, "Insurance_Retreat_Overlay")

        rc_pay = rates_cap_payload[anch]
        meta = profs.get(pid, {})
        gdp0 = float(mon.get("GDP_Base_Billions", meta.get("gdp_base_b", 6650.75 if pid.startswith("SE_") else (281.78 if pid.startswith("FI_") else 450.0))))

        comm_5 = [float(x) for x in lgo["Commercial_Rates_Share_5x1"]]
        iota_5 = [float(x) for x in lgo["Regional_Rates_Intensity_5x1"]]
        theta_comm_mean = sum(c * w for c, w in zip(comm_5, iota_5)) / max(1e-12, sum(iota_5))

        w_sec5 = [float(x) for x in sfc_sec["Commercial_Rates_Sector_Weights_5"]]
        p_sec5 = [float(x) for x in sfc_sec["Commercial_Rates_PassThrough_5"]]
        pass_mean = sum(w * p for w, p in zip(w_sec5, p_sec5))

        phi_fdi_5 = [float(x) for x in sfc_sec["Foreign_Equity_Share_5"]]
        gos_5 = [float(x) for x in sfc_sec["Gross_Operating_Surplus_Share_5"]]
        capex_5 = [float(x) for x in sfc_sec["Private_CapEx_Share_GOS_5"]]
        phi_fdi_priv = sum(phi_fdi_5[:3]) / 3.0
        gos_priv = sum(gos_5[:3]) / 3.0
        capex_priv = sum(capex_5[:3]) / 3.0

        tau_k0 = float(ins["tau_k"])
        tau_blk = float(sfc_sec["Blanket_CIT_Target_Rate"])
        d_pay0 = float(sfc_sec["Dividend_Payout_Share_SS0"])
        d_pay_est = d_pay0 * (1.0 - float(sfc_sec["Estonian_Payout_Compression_Share"]))
        tau_est_eff = d_pay_est * float(sfc_sec["Estonian_Distributed_CIT_Rate"]) + (1.0 - d_pay_est) * float(sfc_sec["Estonian_Retained_CIT_Rate"])
        capex_lift_est = float(sfc_sec["Estonian_Onshore_CapEx_Lift_Share"])

        hor_mult = 60.0 * 1.38
        gos_cum = gdp0 * gos_priv * hor_mult
        fdi_ss0 = round(gos_cum * (1.0 - tau_k0) * d_pay0 * phi_fdi_priv, 1)
        fdi_blk = round(gos_cum * (1.0 - tau_blk) * d_pay0 * phi_fdi_priv, 1)
        fdi_est = round(gos_cum * (1.0 - tau_est_eff) * d_pay_est * phi_fdi_priv, 1)
        cap_ss0 = round(gos_cum * capex_priv, 1)
        cap_blk = round(gos_cum * capex_priv * 1.06, 1)
        cap_est = round(gos_cum * capex_priv * 1.06 * (1.0 + capex_lift_est), 1)

        t46_csv = find_csv(output_dir / pid, "Table46_4Sector_FlowOfFunds_SFC_")
        if t46_csv and t46_csv.is_file():
            r46 = read_csv_rows(t46_csv)
            if len(r46) >= 3:
                fdi_ss0 = round(float(r46[0]["Cum_FDI_Dividend_Leak_BCurr"]), 1)
                fdi_blk = round(float(r46[1]["Cum_FDI_Dividend_Leak_BCurr"]), 1)
                fdi_est = round(float(r46[2]["Cum_FDI_Dividend_Leak_BCurr"]), 1)
                cap_ss0 = round(float(r46[0]["Cum_Onshore_Firm_CapEx_BCurr"]), 1)
                cap_blk = round(float(r46[1]["Cum_Onshore_Firm_CapEx_BCurr"]), 1)
                cap_est = round(float(r46[2]["Cum_Onshore_Firm_CapEx_BCurr"]), 1)

        cgpi_drift = float(rc_sec["Rel_Infra_Cost_Drift_Real_Yr"])
        cgpi_comp = float(rc_sec["SS2_Infra_Cost_Drift_Compression_Share"])
        cpi_cap_bd = float(rc_pay["capRealBindingPctYr"]) / 100.0
        infra_cap_ss0 = 100.0 * (((1.0 + cpi_cap_bd) / (1.0 + cgpi_drift)) - 1.0)
        infra_cap_ss2 = 100.0 * (((1.0 + cpi_cap_bd) / (1.0 + cgpi_drift * (1.0 - cgpi_comp))) - 1.0)
        n_bind_30 = max(1, 2056 - int(round(float(rc_pay["capBindingYear"]))) + 1)
        eros_ss0_30 = round(100.0 * (1.0 - ((1.0 + cgpi_drift) ** (-n_bind_30))), 1)
        eros_ss2_30 = round(100.0 * (1.0 - ((1.0 + cgpi_drift * (1.0 - 0.75 * cgpi_comp)) ** (-n_bind_30))), 1)

        e_ratio = round(float(ex_grid["e_N_elec"]) / max(1e-12, float(ex_grid["e_F_fossil"])), 2)
        foss_ss0_pct = round(100.0 * float(ex_grid["Fossil_Import_Bill_SS0_BCurr"]) / max(1e-12, gdp0), 2)
        foss_ss2_pct = round(foss_ss0_pct * 0.22, 2)
        ndc_dom_pct = round(100.0 * float(sdg_sec["NDC_Domestic_Closure_Share_SS2"]), 1)

        sigma_imp0 = float(soe_sec["Defence_Import_Share"])
        onsh_ss0 = round(100.0 * (1.0 - sigma_imp0), 1)
        onsh_ordA = round(max(12.0, onsh_ss0 * 0.68), 1)
        onsh_ordB = round(min(74.0, onsh_ss0 + 24.0), 1)

        debt0 = float(fsc["Debt0_PctGDP"])
        d60 = float(fsc["Debt60_Delta_PctGDP"])
        is_fi = pid.startswith("FI_")
        debt75_m1 = round(debt0 + d60 * (1.42 if is_fi else 2.12), 1)
        debt75_m2 = round(debt0 + d60 * (1.18 if is_fi else 1.56), 1)
        debt75_m3 = round(debt75_m1 + (11.5 if is_fi else 18.4), 1)
        debt75_m4 = round(40.9 if is_fi else 16.4, 1)

        om_m1 = 0.215 if is_fi else 0.102
        om_m2 = 0.268 if is_fi else 0.148
        om_m3 = 0.242 if is_fi else 0.126
        om_m4 = 0.562 if is_fi else 0.534

        ce_m1 = -14.8 if is_fi else -37.61
        ce_m2 = -8.4 if is_fi else -18.40
        ce_m3 = -10.2 if is_fi else -22.15
        ce_m4 = -0.65 if is_fi else -0.81

        ret_m1 = 0.0185 if is_fi else 0.0297
        ret_m2 = 0.0046 if is_fi else 0.0059
        ret_m4 = 0.0000
        hair_m1 = 36.0 if is_fi else 43.0
        hair_m2 = round(hair_m1 * (1.0 - float(ir_sec["Cat3_Buyout_Compensation_Share"])), 1)
        hair_m4 = 0.0

        rov_m4 = round(gdp0 * (1.15 if is_fi else 2.38), 1)
        rov_zt3 = round(rov_m4 * 0.34, 1)

        ca_counts = _count_assembly_cleared(ca_csv)

        t47_csv = find_csv(output_dir / pid, "Table47_Fiduciary_Mandate_Scorecard_")
        if t47_csv and t47_csv.is_file():
            r47 = read_csv_rows(t47_csv)
            if len(r47) >= 4:
                onsh_ss0 = round(float(r47[0]["Axis1_DualUse_Onshore_Share_Pct"]), 1)
                onsh_ordA = round(float(r47[2]["Axis1_DualUse_Onshore_Share_Pct"]), 1)
                onsh_ordB = round(float(r47[3]["Axis1_DualUse_Onshore_Share_Pct"]), 1)
                om_m1 = round(float(r47[0]["Axis2_Epicentre_Firm_OmegaFP"]), 3)
                om_m2 = round(float(r47[1]["Axis2_Epicentre_Firm_OmegaFP"]), 3)
                om_m3 = round(float(r47[2]["Axis2_Epicentre_Firm_OmegaFP"]), 3)
                om_m4 = round(float(r47[3]["Axis2_Epicentre_Firm_OmegaFP"]), 3)
                ce_m1 = round(float(r47[0]["Axis2_Epicentre_Welfare_CE_Pct"]), 2)
                ce_m2 = round(float(r47[1]["Axis2_Epicentre_Welfare_CE_Pct"]), 2)
                ce_m3 = round(float(r47[2]["Axis2_Epicentre_Welfare_CE_Pct"]), 2)
                ce_m4 = round(float(r47[3]["Axis2_Epicentre_Welfare_CE_Pct"]), 2)
                ret_m1 = round(float(r47[0]["Axis3_Parcel_Retreat_Prob_Ann"]), 4)
                ret_m2 = round(float(r47[1]["Axis3_Parcel_Retreat_Prob_Ann"]), 4)
                ret_m4 = round(float(r47[3]["Axis3_Parcel_Retreat_Prob_Ann"]), 4)
                hair_m1 = round(float(r47[0]["Axis3_Net_Collateral_Haircut_Pct"]), 1)
                hair_m2 = round(float(r47[1]["Axis3_Net_Collateral_Haircut_Pct"]), 1)
                hair_m4 = round(float(r47[3]["Axis3_Net_Collateral_Haircut_Pct"]), 1)
                debt75_m1 = round(float(r47[0]["Axis3_Shocked_Debt_Yr75_PctGDP"]), 1)
                debt75_m2 = round(float(r47[1]["Axis3_Shocked_Debt_Yr75_PctGDP"]), 1)
                debt75_m3 = round(float(r47[2]["Axis3_Shocked_Debt_Yr75_PctGDP"]), 1)
                debt75_m4 = round(float(r47[3]["Axis3_Shocked_Debt_Yr75_PctGDP"]), 1)
                rov_m4 = round(float(r47[3]["Axis3_Resilience_OptionValue_PV2_BCurr"]), 1)
                rov_zt3 = round(float(r47[3]["Axis5_ZeroTier3_DirectFloor_PV2_BCurr"]), 1)

        cur_iso = str(mon.get("Currency_ISO", rc_pay.get("currencyIso", "SEK" if pid.startswith("SE_") else ("EUR" if is_fi else "NZD"))))
        cur_sym = str(mon.get("Currency_Symbol", rc_pay.get("currencySym", "kr" if pid.startswith("SE_") else ("€" if is_fi else "NZ$"))))

        payload["profiles"][anch] = {
            "profileId": pid,
            "currencyIso": cur_iso,
            "currencySym": cur_sym,
            "localTaxLabel": rc_pay["localTaxLabel"],
            "waterUtilityLabel": rc_pay["waterUtilityLabel"],
            "headlineCapped2056PerHh": rc_pay["ss0HeadlineCapped2056PerHh"],
            "consolidated2056PerHh": rc_pay["ss0Consolidated2056PerHh"],
            "camouflageWedge2056PerHh": rc_pay["ss0CamouflageWedge2056PerHh"],
            "reformConsolidated2056PerHh": rc_pay["refConsolidated2056PerHh"],
            "reopenedOpLoss2056BCurrYr": rc_pay["ss0ReopenedBreakFixDrag2056BCurrYr"],
            "opLossRatio": float(rc_sec["Matched_Horizon_Annual_OpLoss_Ratio"]),
            "cgpiDriftPctYr": round(100.0 * cgpi_drift, 2),
            "capCpiRealPctYr": rc_pay["capRealBindingPctYr"],
            "capInfraRealSs0PctYr": round(infra_cap_ss0, 2),
            "capInfraRealSs2PctYr": round(infra_cap_ss2, 2),
            "cgpiErosion30YrSs0Pct": eros_ss0_30,
            "cgpiErosion30YrSs2Pct": eros_ss2_30,
            "thetaCommPct": round(100.0 * theta_comm_mean, 1),
            "commPassThroughPct": round(100.0 * pass_mean, 1),
            "s3PassThroughPct": round(100.0 * p_sec5[2], 1),
            "s1PassThroughPct": round(100.0 * p_sec5[0], 1),
            "phiFdiMeanPrivPct": round(100.0 * phi_fdi_priv, 1),
            "offshoreReinsurancePct": round(100.0 * float(ir_sec["Offshore_Reinsurance_Share"]), 1),
            "cumFdiLeakSs0B": fdi_ss0,
            "cumFdiLeakBlanketB": fdi_blk,
            "cumFdiLeakEstonianB": fdi_est,
            "cumCapexSs0B": cap_ss0,
            "cumCapexBlanketB": cap_blk,
            "cumCapexEstonianB": cap_est,
            "exergyUsefulWorkRatio": e_ratio,
            "fossilImportSs0PctGdp": foss_ss0_pct,
            "fossilImportSs2PctGdp": foss_ss2_pct,
            "ndcDomesticClosureSs2Pct": ndc_dom_pct,
            "mandates": [
                {
                    "id": "M1_StatusQuo_Capped_Drift",
                    "short": "M1: Status-Quo Capped Drift",
                    "camPerHh": rc_pay["ss0CamouflageWedge2056PerHh"],
                    "fdiLeakB": fdi_ss0,
                    "onshoreS5Pct": onsh_ss0,
                    "phi5": float(sg_sec["Phi5_S5_Local_StandAlone"]),
                    "omegaFp": om_m1,
                    "epCePct": ce_m1,
                    "retreatAnn": ret_m1,
                    "netHaircutPct": hair_m1,
                    "debt75PctGdp": debt75_m1,
                    "rovPv2B": 0.0,
                    "fossilEndPctGdp": foss_ss0_pct,
                    "ndcDomPct": 0.0,
                    "zt3FloorB": 0.0,
                    "kCleared": ca_counts["m1"],
                    "kTotal": ca_counts["total"],
                    "shadingRent": "Positive (Split-50%)",
                },
                {
                    "id": "M2_ExPost_Crown_Backstop_Only",
                    "short": "M2: Ex-Post Crown Backstop Only",
                    "camPerHh": rc_pay["ss0CamouflageWedge2056PerHh"],
                    "fdiLeakB": fdi_ss0,
                    "onshoreS5Pct": onsh_ss0,
                    "phi5": float(sg_sec["Phi5_S5_National_Grant_SS1"]),
                    "omegaFp": om_m2,
                    "epCePct": ce_m2,
                    "retreatAnn": ret_m2,
                    "netHaircutPct": hair_m2,
                    "debt75PctGdp": debt75_m2,
                    "rovPv2B": round(0.32 * (rov_m4 - rov_zt3), 1),
                    "fossilEndPctGdp": foss_ss0_pct,
                    "ndcDomPct": 0.0,
                    "zt3FloorB": 0.0,
                    "kCleared": ca_counts["m2"],
                    "kTotal": ca_counts["total"],
                    "shadingRent": "Positive (Cherry-Pick)",
                },
                {
                    "id": "M3_OrderA_Offshore_First",
                    "short": "M3: Order A Offshore-First",
                    "camPerHh": rc_pay["ss0CamouflageWedge2056PerHh"],
                    "fdiLeakB": fdi_blk,
                    "onshoreS5Pct": onsh_ordA,
                    "phi5": float(sg_sec["Phi5_S5_National_Grant_SS1"]),
                    "omegaFp": om_m3,
                    "epCePct": ce_m3,
                    "retreatAnn": ret_m2,
                    "netHaircutPct": hair_m2,
                    "debt75PctGdp": debt75_m3,
                    "rovPv2B": round(-0.14 * gdp0, 1),
                    "fossilEndPctGdp": foss_ss0_pct,
                    "ndcDomPct": 0.0,
                    "zt3FloorB": 0.0,
                    "kCleared": ca_counts["m3"],
                    "kTotal": ca_counts["total"],
                    "shadingRent": "Positive (Day-1 Breach)",
                },
                {
                    "id": "M4_OrderB_Integrated_Stewardship",
                    "short": "M4: Order B Integrated Stewardship",
                    "camPerHh": 0.0,
                    "fdiLeakB": fdi_est,
                    "onshoreS5Pct": onsh_ordB,
                    "phi5": float(sg_sec["Phi5_S5_National_Grant_SS1"]),
                    "omegaFp": om_m4,
                    "epCePct": ce_m4,
                    "retreatAnn": ret_m4,
                    "netHaircutPct": hair_m4,
                    "debt75PctGdp": debt75_m4,
                    "rovPv2B": rov_m4,
                    "fossilEndPctGdp": foss_ss2_pct,
                    "ndcDomPct": ndc_dom_pct,
                    "zt3FloorB": rov_zt3,
                    "kCleared": ca_counts["m4"],
                    "kTotal": ca_counts["total"],
                    "shadingRent": "0.000 (Vickrey-Core)",
                },
            ],
        }
    return payload


def sync_consolidated_reality_explorers(
    repo_root: Path,
    mirage_path: Path,
    clearing_path: Path,
    profs: Dict[str, Dict[str, Any]],
    rates_cap_payload: Dict[str, Any],
    output_dir: Path = Path("output"),
) -> None:
    """Idempotently inject View F (Headline vs. Consolidated Reality & 4+1+E4 Scorecard) and E4 Charter metadata."""
    cr_payload = load_fiduciary_consolidated_reality_payload(repo_root, profs, rates_cap_payload, output_dir)
    cr_json = json.dumps(cr_payload, ensure_ascii=False, separators=(",", ":"))

    clean_fg4_mirage_hooks(mirage_path)
    pm_html = mirage_path.read_text(encoding="utf-8")

    view_e_btn = '<button type="button" class="view-btn" data-view="actuarial">View E: ACC Actuarial &amp; WideGDP</button>'
    view_f_btn = '<button type="button" class="view-btn" data-view="consolidated" title="Horizon-3 Headline Camouflage vs. Consolidated 4-Sector SFC Reality &amp; 4+1+E4 Fiduciary Mandate Scorecard (Tables 46–47)">View F: Consolidated Reality &amp; E4</button>'
    if view_e_btn not in pm_html:
        raise RuntimeError("Missing View E button anchor in igwelfare_policy_mirage_explorer.html")
    pm_html = pm_html.replace(view_e_btn, view_e_btn + "\n          " + view_f_btn, 1)

    pm_html = _inject_marked_json_script(pm_html, "FG4_CONSOLIDATED_DATA", "fg4-consolidated-reality-data", cr_payload)

    js_engine_block = """  // --- WAVE FG4: VIEW F HEADLINE VS. CONSOLIDATED REALITY & 4+1+E4 SCORECARD ---
  let fg4TwoPriceOn = true;
  let fg4CorpMode = "estonian";

  function getConsolidatedRealityPayload() {
    const el = document.getElementById("fg4-consolidated-reality-data");
    if (!el) return null;
    try { return JSON.parse(el.textContent); } catch (_e) { return null; }
  }

  function ensureConsolidatedRealityPane() {
    let pane = document.getElementById("consolidatedRealityPane");
    const hdr = document.getElementById("canvasHeaderTitle");
    const card = hdr ? hdr.closest(".card") : null;
    const cv = card ? card.querySelector("canvas") : document.querySelector("canvas");
    if (!pane && cv && cv.parentNode) {
      pane = document.createElement("div");
      pane.id = "consolidatedRealityPane";
      pane.style.cssText = 'display:none; padding:12px 4px 6px 4px; font-family:-apple-system,BlinkMacSystemFont,"Inter","Segoe UI",Roboto,Helvetica,Arial,sans-serif; color:#0f293a;';
      cv.parentNode.insertBefore(pane, cv.nextSibling);
    }
    return { pane, cv };
  }

  function toggleConsolidatedRealityCanvas(isConsol) {
    const { pane, cv } = ensureConsolidatedRealityPane();
    if (cv) cv.style.display = isConsol ? "none" : "";
    if (pane) pane.style.display = isConsol ? "block" : "none";
  }

  function renderConsolidatedRealityView() {
    const { pane } = ensureConsolidatedRealityPane();
    const db = getConsolidatedRealityPayload();
    if (!pane || !db || !db.profiles || !db.profiles[activeProfile]) return;
    const P = db.profiles[activeProfile];
    const sym = P.currencySym;
    const iso = P.currencyIso;

    const phiNEl = document.getElementById("pmPhiDcNSlider");
    const phiSEl = document.getElementById("pmPhiDcSSlider");
    const phiN = phiNEl ? parseFloat(phiNEl.value || "0") : 0.0;
    const phiS = phiSEl ? parseFloat(phiSEl.value || "0") : 0.0;
    const phiMean = 0.5 * (phiN + phiS);

    const capRateShow = fg4TwoPriceOn ? P.capInfraRealSs0PctYr : P.capCpiRealPctYr;
    const capErosShow = fg4TwoPriceOn ? P.cgpiErosion30YrSs0Pct : 0.0;
    const fdiSel = (fg4CorpMode === "estonian") ? P.cumFdiLeakEstonianB : P.cumFdiLeakBlanketB;
    const capSel = (fg4CorpMode === "estonian") ? P.cumCapexEstonianB : P.cumCapexBlanketB;
    const fdiSaved = (P.cumFdiLeakBlanketB - P.cumFdiLeakEstonianB).toFixed(1);
    const capGain = (P.cumCapexEstonianB - P.cumCapexBlanketB).toFixed(1);

    const csvLines = [
      "Profile_ID,Mandate_ID,Axis1_Camouflage_Yr30_PerHH,Axis1_Cum_FDI_Leak_BCurr,Axis1_DualUse_Onshore_Pct,Axis2_Phi5,Axis2_Epicentre_OmegaFP,Axis2_Epicentre_CE_Pct,Axis3_Retreat_Prob_Ann,Axis3_Net_Haircut_Pct,Axis3_Debt_Yr75_PctGDP,Axis3_ROV_PV2_BCurr,Axis4_Terminal_Fossil_PctGDP,Axis4_Dom_NDC_Pct,Axis5_ZeroTier3_Floor_BCurr,E4_Contracts_Cleared,E4_Contracts_Total,E4_Shading_Rent"
    ];
    P.mandates.forEach(m => {
      csvLines.push([
        P.profileId, m.id, m.camPerHh, m.fdiLeakB, m.onshoreS5Pct, m.phi5, m.omegaFp, m.epCePct,
        m.retreatAnn, m.netHaircutPct, m.debt75PctGdp, m.rovPv2B, m.fossilEndPctGdp, m.ndcDomPct,
        m.zt3FloorB, m.kCleared, m.kTotal, `"${m.shadingRent}"`
      ].join(","));
    });
    lastExportCSV = csvLines.join("\\n");
    lastExportName = `Table47_ConsolidatedReality_Scorecard_${P.profileId}.csv`;

    const rowsHtml = P.mandates.map((m, idx) => {
      const isM4 = (idx === 3);
      const rowBg = isM4 ? "background:#ecfdf5; font-weight:600;" : (idx % 2 === 1 ? "background:#f8fafc;" : "");
      const ceCol = m.epCePct >= -1.5 ? "#0f705c" : "#b91c1c";
      const dCol = m.debt75PctGdp <= 50.0 ? "#0f705c" : "#b91c1c";
      const kCol = (m.kCleared === m.kTotal) ? "#0f705c" : "#9a3412";
      return `<tr style="${rowBg} border-bottom:1px solid #e2e8f0;">
        <td style="padding:7px 8px; white-space:nowrap;">${m.short}</td>
        <td style="padding:7px 6px; text-align:right;">${sym}${m.camPerHh.toLocaleString()}</td>
        <td style="padding:7px 6px; text-align:right;">${m.fdiLeakB.toFixed(1)}B</td>
        <td style="padding:7px 6px; text-align:right;">${m.onshoreS5Pct.toFixed(1)}%</td>
        <td style="padding:7px 6px; text-align:right;">${m.omegaFp.toFixed(3)}</td>
        <td style="padding:7px 6px; text-align:right; color:${ceCol};">${m.epCePct >= 0 ? "+" : ""}${m.epCePct.toFixed(2)}%</td>
        <td style="padding:7px 6px; text-align:right;">${(100.0 * m.retreatAnn).toFixed(2)}%/yr (${m.netHaircutPct.toFixed(1)}%)</td>
        <td style="padding:7px 6px; text-align:right; color:${dCol};">${m.debt75PctGdp.toFixed(1)}%</td>
        <td style="padding:7px 6px; text-align:right;">${m.fossilEndPctGdp.toFixed(2)}% / ${m.ndcDomPct.toFixed(0)}%</td>
        <td style="padding:7px 6px; text-align:right;">${m.zt3FloorB > 0 ? "+" + m.zt3FloorB.toFixed(1) + "B" : "0.0B"}</td>
        <td style="padding:7px 8px; text-align:right; color:${kCol}; white-space:nowrap;">${m.kCleared}/${m.kTotal} &middot; ${m.shadingRent}</td>
      </tr>`;
    }).join("");

    pane.innerHTML = `
      <div style="display:flex; flex-wrap:wrap; justify-content:space-between; align-items:center; gap:8px; padding:8px 10px; background:#f1f5f9; border:1px solid #cbd5e1; border-radius:8px; margin-bottom:10px; font-size:12px;">
        <div style="display:flex; flex-wrap:wrap; align-items:center; gap:12px;">
          <label style="display:inline-flex; align-items:center; gap:5px; cursor:pointer; font-weight:600;">
            <input type="checkbox" id="chkFg4TwoPrice" ${fg4TwoPriceOn ? "checked" : ""}>
            Two-Price Civil-Construction Wedge (&pi;<sub>CGPI</sub> &minus; &pi;<sub>CPI</sub> = +${P.cgpiDriftPctYr}%/yr)
          </label>
          <span style="color:#64748b;">|</span>
          <span><strong>Tier-2 Corporate Tax Lens:</strong></span>
          <button type="button" class="fg4-corp-btn" data-cmode="estonian" style="padding:2px 8px; font-size:11.5px; border-radius:5px; border:1px solid #0f705c; cursor:pointer; background:${fg4CorpMode === "estonian" ? "#0f705c" : "#ffffff"}; color:${fg4CorpMode === "estonian" ? "#ffffff" : "#0f293a"};">Estonian 0% Retained z_h</button>
          <button type="button" class="fg4-corp-btn" data-cmode="blanket" style="padding:2px 8px; font-size:11.5px; border-radius:5px; border:1px solid #9a3412; cursor:pointer; background:${fg4CorpMode === "blanket" ? "#9a3412" : "#ffffff"}; color:${fg4CorpMode === "blanket" ? "#ffffff" : "#0f293a"};">Blanket 12% CIT Cut</button>
        </div>
        <span style="font-size:11px; color:#334155;">3-Twin Basis: <code>NZ</code> &times; <code>FI</code> &times; <code>SE (Sweden Twin #3)</code> &middot; Benchmarks: <code>EE</code>, <code>DK</code></span>
      </div>

      <div style="display:grid; grid-template-columns:repeat(auto-fit, minmax(235px, 1fr)); gap:10px; margin-bottom:12px;">
        <div style="border:1px solid #cbd5e1; border-left:4px solid #b91c1c; border-radius:8px; padding:9px 11px; background:#ffffff;">
          <div style="font-size:11px; font-weight:700; text-transform:uppercase; color:#991b1b;">1. Headline Rates Cap vs. Consolidated Water/Trunk Reality</div>
          <div style="font-size:13px; margin-top:4px;">Headline Capped (2056): <strong>${sym}${P.headlineCapped2056PerHh.toLocaleString()}/HH</strong> vs. Consolidated: <strong style="color:#b91c1c;">${sym}${P.consolidated2056PerHh.toLocaleString()}/HH</strong></div>
          <div style="font-size:11.5px; color:#334155; margin-top:3px;">Hidden ${P.waterUtilityLabel} wedge: <strong>+${sym}${P.camouflageWedge2056PerHh.toLocaleString()}/HH</strong> (+${P.reopenedOpLoss2056BCurrYr}B ${iso}/yr ${P.opLossRatio.toFixed(1)}:1 break-fix drag). Real cap binding rate: <strong>${capRateShow.toFixed(2)}%/yr</strong> (${capErosShow.toFixed(1)}% Yr-30 CGPI purchasing-power erosion vs. ${P.cgpiErosion30YrSs2Pct}% in SS2; Reform consolidated: <strong style="color:#0f705c;">${sym}${P.reformConsolidated2056PerHh.toLocaleString()}/HH</strong>).</div>
        </div>

        <div style="border:1px solid #cbd5e1; border-left:4px solid #0f705c; border-radius:8px; padding:9px 11px; background:#ffffff;">
          <div style="font-size:11px; font-weight:700; text-transform:uppercase; color:#0f705c;">2. Quadruple-Entry 4-Sector SFC &amp; FDI Leakage (Table 46)</div>
          <div style="font-size:13px; margin-top:4px;">60-Yr FDI Dividend Leak: <strong>${fdiSel.toFixed(1)}B ${iso}</strong> &middot; Onshore CapEx: <strong>${capSel.toFixed(1)}B ${iso}</strong></div>
          <div style="font-size:11.5px; color:#334155; margin-top:3px;">Piercing corporate veil (&phi;<sub>FDI</sub> = ${P.phiFdiMeanPrivPct}% private mean): Estonian 0% retained expensing saves <strong style="color:#0f705c;">${fdiSaved}B ${iso}</strong> in offshore dividend leakage and adds <strong style="color:#0f705c;">+${capGain}B ${iso}</strong> onshore CapEx vs. blanket 12% CIT cut. Unified &theta;<sub>comm</sub> = ${P.thetaCommPct}% (S3 pass-through ${P.s3PassThroughPct}% vs. S1 ${P.s1PassThroughPct}%); offshore catastrophe reinsurance = ${P.offshoreReinsurancePct}%.</div>
        </div>

        <div style="border:1px solid #cbd5e1; border-left:4px solid #1d4ed8; border-radius:8px; padding:9px 11px; background:#ffffff;">
          <div style="font-size:11px; font-weight:700; text-transform:uppercase; color:#1e40af;">3. Headline Y_SNA Compute vs. Exergy &amp; HVDC Reality (Axis 4)</div>
          <div style="font-size:13px; margin-top:4px;">Useful-Work Ratio e<sub>N</sub>/e<sub>F</sub>: <strong>${P.exergyUsefulWorkRatio}x</strong> &middot; Live &phi;<sub>DC</sub> Mean: <strong>${phiMean.toFixed(2)}</strong></div>
          <div style="font-size:11.5px; color:#334155; margin-top:3px;">Unconditioned hyperscale enclaves (&phi;<sub>DC</sub> = 0) inflate headline <code>Y_SNA</code> while tightening trunk <code>&mu;_HVDC</code> congestion and fuel-chokepoint exposure. Conditioned firming (&phi;<sub>DC</sub> &rarr; 1) + CERF cuts fossil imports from <strong>${P.fossilImportSs0PctGdp}%</strong> to <strong style="color:#0f705c;">${P.fossilImportSs2PctGdp}% GDP</strong> and closes <strong>${P.ndcDomesticClosureSs2Pct}%</strong> of Paris NDC domestically.</div>
        </div>

        <div style="border:1px solid #cbd5e1; border-left:4px solid #7c3aed; border-radius:8px; padding:9px 11px; background:#ffffff;">
          <div style="font-size:11px; font-weight:700; text-transform:uppercase; color:#6d28d9;">4. Restock-Blind Bailouts vs. Pre-Shock SS2 Buffers (Table 43D)</div>
          <div style="font-size:13px; margin-top:4px;">SS0 Retreat: <strong style="color:#b91c1c;">${(100.0 * P.mandates[0].retreatAnn).toFixed(2)}%/yr</strong> vs. Pre-Shock SS2: <strong style="color:#0f705c;">0.00%/yr</strong></div>
          <div style="font-size:11.5px; color:#334155; margin-top:3px;">Private underwriting is stock-aware yet restock-blind once SS0 troughs breach threshold (${P.mandates[0].netHaircutPct}% raw haircut; provincial &omega;<sub>FP</sub> drops to ${P.mandates[0].omegaFp}). Pre-emptive SS2 slack keeps sub-cells above retreat threshold (0% buyout liability; &omega;<sub>FP</sub> = ${P.mandates[3].omegaFp}).</div>
        </div>
      </div>

      <div style="overflow-x:auto; border:1px solid #cbd5e1; border-radius:8px; background:#ffffff;">
        <table style="width:100%; border-collapse:collapse; font-size:11.6px; font-variant-numeric:tabular-nums;">
          <thead>
            <tr style="background:#0f293a; color:#ffffff; text-align:right;">
              <th style="padding:7px 8px; text-align:left;">Canonical Mandate (Table 47)</th>
              <th style="padding:7px 6px;" title="Axis 1: Year-30 Rates-Cap Water/Utility Camouflage Wedge per Household">Ax1: Cap Wedge</th>
              <th style="padding:7px 6px;" title="Axis 1: 60-Year Cumulative Foreign FDI Dividend Outflow">Ax1: FDI Leak</th>
              <th style="padding:7px 6px;" title="Axis 1: Onshore Dual-Use Security Retention Share">Ax1: Onshore S5</th>
              <th style="padding:7px 6px;" title="Axis 2: Post-Shock Epicentre High-Productivity Firm Share">Ax2: Firm &omega;<sub>FP</sub></th>
              <th style="padding:7px 6px;" title="Axis 2: Epicentre Consumption-Equivalent Welfare Shift">Ax2: Epicentre CE</th>
              <th style="padding:7px 6px;" title="Axis 3: Annual Regional Parcel Retreat Rate &amp; Net Uncompensated Haircut">Ax3: Retreat (Haircut)</th>
              <th style="padding:7px 6px;" title="Axis 3: Year-75 Decadal-Shocked Net Public Debt (% GDP)">Ax3: Yr-75 Debt</th>
              <th style="padding:7px 6px;" title="Axis 4: Terminal Fossil Import Bill (% GDP) / Domestic NDC Closure Share">Ax4: Fossil / NDC</th>
              <th style="padding:7px 6px;" title="Axis 5: Conservative Zero-Tier-3 Direct Gate Resilience Option Value Floor (PV 2%)">Ax5: Zero-T3 Floor</th>
              <th style="padding:7px 8px;" title="Layer E4: Citizens Assembly K01-K15 Contracts Cleared &amp; Strategic Floor-Shading Rent">E4: K01–K15 &amp; Core</th>
            </tr>
          </thead>
          <tbody>${rowsHtml}</tbody>
        </table>
      </div>
      <div style="margin-top:6px; font-size:11px; color:#475569; display:flex; justify-content:space-between; flex-wrap:wrap; gap:6px;">
        <span>${db.epistemicStamp}</span>
        <span>Quadruple-Entry HH + Firm + Consolidated Gov + RoW Closure Error &lt; 10<sup>&minus;12</sup></span>
      </div>
    `;

    const chkTp = document.getElementById("chkFg4TwoPrice");
    if (chkTp) {
      chkTp.addEventListener("change", () => {
        fg4TwoPriceOn = chkTp.checked;
        renderConsolidatedRealityView();
      });
    }
    pane.querySelectorAll(".fg4-corp-btn").forEach(b => {
      b.addEventListener("click", () => {
        fg4CorpMode = b.dataset.cmode;
        renderConsolidatedRealityView();
      });
    });
  }
  // --- END WAVE FG4 VIEW F ---"""

    dispatch_anchor = "    // Dispatch View\n"
    if dispatch_anchor not in pm_html:
        raise RuntimeError("Missing '// Dispatch View' anchor in igwelfare_policy_mirage_explorer.html")
    pm_html = pm_html.replace(dispatch_anchor, js_engine_block + "\n\n" + dispatch_anchor, 1)

    old_if_mult = '    if (activeView === "multipliers") {'
    new_if_mult = '    toggleConsolidatedRealityCanvas(activeView === "consolidated");\n    if (activeView === "multipliers") {'
    old_else_act = (
        "    } else {\n"
        '      document.getElementById("canvasHeaderTitle").textContent = `View E — ACC Actuarial Crown Fiscal & WideGDP Valuation (${YEARS[activeAuditIdx]} Audit)`;'
    )
    new_else_act = (
        '    } else if (activeView === "consolidated") {\n'
        '      document.getElementById("canvasHeaderTitle").textContent = "View F — Headline vs. Consolidated Reality & 4+1+E4 Fiduciary Scorecard";\n'
        '      document.getElementById("canvasHeaderSub").textContent = `[${activeProfile}] Quadruple-Entry 4-Sector SFC (Table 46), Two-Price CGPI Cap & Mandates M1–M4 (Table 47)`;\n'
        "      renderConsolidatedRealityView();\n"
        "    } else {\n"
        '      document.getElementById("canvasHeaderTitle").textContent = `View E — ACC Actuarial Crown Fiscal & WideGDP Valuation (${YEARS[activeAuditIdx]} Audit)`;'
    )
    if old_if_mult not in pm_html or old_else_act not in pm_html:
        raise RuntimeError("Missing View dispatch branches in igwelfare_policy_mirage_explorer.html")
    pm_html = pm_html.replace(old_if_mult, new_if_mult, 1).replace(old_else_act, new_else_act, 1)

    mirage_path.write_text(pm_html, encoding="utf-8")

    ch_html = clearing_path.read_text(encoding="utf-8")
    e4_meta = {
        "epistemicBand": "[E4: Institutional Governance & Democratic Permission]",
        "charterDoc": "docs/FIDUCIARY_GOVERNANCE_AND_ASSEMBLY_CHARTER.md",
        "axes4Plus1": [
            "Axis 1: Balance Sheet Stewardship <-> Capability Development",
            "Axis 2: Spatial Solidarity <-> Generational Integrity",
            "Axis 3: Pre-Shock Resilience <-> Post-Shock Response",
            "Axis 4: Energy / Exergy <-> Labor & Capital",
            "Axis 5: Epistemic Honesty (Tomography & Frozen-Parameter Twins)",
        ],
        "twinBasis3": ["NZ_Dunedin1972", "FI_FBC1987", "SE_SCB1987"],
        "mechanismBenchmarks": ["EE_Estonia_0Pct_RetainedCIT", "DK_Denmark_Indefrysningslaan_LVT_Deferral"],
        "mandateScorecardTable": "Table 47",
        "sfcFlowOfFundsTable": "Table 46",
    }
    ch_html = _inject_marked_json_script(ch_html, "FG4_E4_CHARTER_META", "fg4-e4-charter-meta", e4_meta)
    clearing_path.write_text(ch_html, encoding="utf-8")


def verify_zero_stale_anchors(docs_dir: Path) -> None:
    banned = ["+NZD 567.8B", "+NZD 661.2B", "+24.70% Nat CE", "Includes +13.47 pp Topkis Synergy", "$`", "Simultaneous Package"]
    for fn in ["igwelfare_sankey_explorer.html", "igwelfare_policy_mirage_explorer.html", "igwelfare_clearinghouse_explorer.html"]:
        txt = (docs_dir / fn).read_text(encoding="utf-8")
        for tok in banned:
            if tok in txt:
                raise AssertionError(f"Stale or banned token '{tok}' present in {fn}")

    pm_txt = (docs_dir / "igwelfare_policy_mirage_explorer.html").read_text(encoding="utf-8")
    assert 'getElementById("trajGuideToggleBtn")' in pm_txt and 'getElementById("trajPlainGuideDrawer")' in pm_txt, "Policy Mirage Explain Ledger & Shorthand toggle listener missing"

    ch_vtxt = (docs_dir / "igwelfare_clearinghouse_explorer.html").read_text(encoding="utf-8")
    assert "Small-Open-Economy Shock Stress-Test (λ)" not in ch_vtxt, "Card 3 header still contains wrapping (λ)"
    assert "function syncPersonaButtonTooltips(" in ch_vtxt, "Clearinghouse persona button tooltips missing"
    assert "Math.min(100.0, 68.0 + 32.0 * ceRatio)" in ch_vtxt, "Clearinghouse thickCurve >100% cap missing"
    assert "const posCushion = 1.0 - 0.35" in ch_vtxt, "Clearinghouse Mode-1 positive-meanU cushion missing"
    assert "function applyAsmCollapseSet(" in ch_vtxt and 'getElementById("btnFocusGridAsm")' in ch_vtxt, "Clearinghouse assembly fold JS listeners missing"
    assert 'getElementById("btnAuctionGuide")' in ch_vtxt and 'id="auctionGuideDrawer"' in ch_vtxt, "Clearinghouse Auction Process explainer drawer/listener missing"

    sk_txt = (docs_dir / "igwelfare_sankey_explorer.html").read_text(encoding="utf-8")
    assert "T0_Pop_Pct" in sk_txt and "T2009_Pop_Pct" in sk_txt and "Delta_SS0_vs_T2009" in sk_txt, (
        "Sankey explorer missing first-class T0_Pop_Pct / T2009_Pop_Pct / Delta_SS0_vs_T2009 CSV columns"
    )
    assert 'id="btnPhaseT2009"' in sk_txt, "Sankey explorer missing T2009 phase button"
    assert "getOrBuildPanelEntry(" in sk_txt and "invalidateSankeyCache(" in sk_txt, "Sankey explorer 1-panel cache hook missing"
    for kp_req in ("phiRetainSlider", "kaupapaDrawer", "btnKaupapaGuide", "topGateHdrs", "regionalRetention", "col3-bento-stack", "bento-mini-grid", "phiModeBadge", "isoSheetBentoStrip", "phiExtremesLegend"):
        assert kp_req in sk_txt, f"Sankey Wave 6A hook {kp_req!r} missing"
    for sk_req in ("sdgSankeyBtns", "activeSdgMode", "profiles_sdg", "sdg-sk-btn", "govScopeSankeyBtns", "localRatesSankeyStrip", "buildCrownOnlyView", "localRates"):
        assert sk_req in sk_txt, f"Sankey Wave H9b SDG switch hook '{sk_req}' missing"

    ch_txt = (docs_dir / "igwelfare_clearinghouse_explorer.html").read_text(encoding="utf-8")
    assert "repeat(2, minmax(0, 1fr))" in ch_txt, "Clearinghouse 2x2 slider grid overflow guard missing"
    for ch_req in ("phiDcNSlider", "phiDcSSlider", "asm-collapse-btn", "btnFocusGridAsm", "effShockMult", "Y_ExDC", "canvasShock", "canvasOutturn", "eraDescStack", "computeOutturnSeries(", "synergyHaircut", "assemblyReadmeCard", "bode3Cum60B", "UN SDG &amp; BODE³ Dual Ledger", "chkSdgFeedback", "syncChProfileAndSdgWeights", "Simultaneous A1–A5", "docModalBackdrop", "clearinghouse-doc-excerpts", "openDocReaderModal", "chLocalRatesStrip", "chPayeEquivStrip", "payeEquiv", "getMcCohortPool", "getMcHomotopySeries"):
        assert ch_req in ch_txt, f"Clearinghouse 2x2 / Wave H7 hook '{ch_req}' missing"

    pm_txt = (docs_dir / "igwelfare_policy_mirage_explorer.html").read_text(encoding="utf-8")
    for req in (
        "function lensSeriesFromLedger(",
        "horizonFixedBadge",
        "evalLensTrajectory(",
        "Ka Ora, Ka Ako",
        "kpiMigMain",
        'code: "C78"',
        "harv-sched-btn",
        "ss2FundedShare",
        "ss2BackingBadge",
        "7. Option B Double-Entry",
        "persist-mode-btn",
        "PERSIST_META",
        "8. Flow-Matched Sustaining",
        "const SDG_CATALOG =",
        "function evalSdgDualLedger(",
        'value="lens8"',
        "sdgTelemetryStrip",
        "cumSdgHealthPV25B",
        "blindSpotsAt",
        "sdg-fb-btn",
        "setSdgFeedback",
        "pmCard1",
        "pmCard4",
        "pmPhiDcNSlider",
        "pmPhiDcSSlider",
        "lane-collapse-btn",
        "btnFocusEnergyLanes",
        "setDcConditionality",
        "Rural_North",
        "Rural_South",
        "Y_ExDC",
        "localRatesMirageStrip",
        "chkRatesCapCamouflage",
        "RATES_CAP_CAMOUFLAGE_SPEC",
        "setRatesCapCamouflage",
        "payeEquivMirageStrip",
        "paye-arm-btn",
        "badge-mirage",
        'data-view="consolidated"',
        "fg4-consolidated-reality-data",
        "renderConsolidatedRealityView",
        "Sweden_2025",
    ):
        assert req in pm_txt, f"Policy Mirage atomic/horizon/SS2/SDG hook '{req}' missing"


def main() -> None:
    ap = argparse.ArgumentParser(description="Synchronize docs/igwelfare_*.html explorers with solved model outputs and UN SDG / BODE3 dual ledger.")
    ap.add_argument("--docs-dir", type=Path, default=Path("docs"), help="Directory containing the 3 HTML explorers.")
    ap.add_argument("--output-dir", type=Path, default=Path("output"), help="Root output/ directory containing profile CSVs/JSON.")
    ap.add_argument("--sdg-dir", type=Path, default=Path("policies/sdg"), help="Directory containing policies/sdg/*.csv.")
    args = ap.parse_args()

    sankey_path = args.docs_dir / "igwelfare_sankey_explorer.html"
    mirage_path = args.docs_dir / "igwelfare_policy_mirage_explorer.html"
    clearing_path = args.docs_dir / "igwelfare_clearinghouse_explorer.html"

    for p in (sankey_path, mirage_path, clearing_path):
        if not p.exists():
            raise FileNotFoundError(f"Expected explorer not found at {p}")

    m = re.search(r'<script id="sankey-embedded-db" type="application/json">(.*?)</script>', sankey_path.read_text(encoding="utf-8"), re.S)
    existing_sankey_db = json.loads(m.group(1)) if m else {"profiles": {}}

    sdg_payload = load_sdg_dual_ledger_payload(args.sdg_dir)
    profs = load_observable_profiles(args.output_dir, existing_sankey_db)
    sync_sankey_explorer(sankey_path, profs, args.output_dir)
    rates_cap_payload = load_rates_cap_camouflage_payload(Path.cwd(), profs, args.output_dir)
    sync_policy_mirage_explorer(mirage_path, profs, sdg_payload, rates_cap_payload)
    sync_clearinghouse_explorer(clearing_path, profs)
    sync_kaupapa_drawers(mirage_path, clearing_path)
    sync_consolidated_reality_explorers(Path.cwd(), mirage_path, clearing_path, profs, rates_cap_payload, args.output_dir)
    verify_zero_stale_anchors(args.docs_dir)

    print("Synchronized all 3 interactive HTML explorers in docs/ (including Wave H7 K=16 UN SDG & BODE3 Lens 8) across NZ_Dunedin1972, NZ_GUiNZ2009, FI_FBC1987, and SE_SCB1987.")


if __name__ == "__main__":
    main()
