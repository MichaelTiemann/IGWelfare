"""Layer 1 profile metadata, CSV lookup, and simple YAML section loaders for HTML explorers."""

from __future__ import annotations

import csv
import json
import re
from pathlib import Path
from typing import Any, Dict, List


CANONICAL_PROFILES: List[str] = [
    "NZ_Dunedin1972",
    "NZ_GUiNZ2009",
    "FI_FBC1987",
    "SE_SCB1987",
]

ANCHOR_TO_PROFILE: Dict[str, str] = {
    "Dunedin_22": "NZ_Dunedin1972",
    "MetroSqueeze_GUiNZ": "NZ_GUiNZ2009",
    "Finland_2025": "FI_FBC1987",
    "Sweden_2025": "SE_SCB1987",
}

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
            197508.4,
        ],
        "ss0_decade_esc_pct": 16.32,
        "ref_decade_esc_pct": -30.38,
        "uagc_q1_2026_pct_ahc": 2.789,
        "uagc_q1_2056_ss0_pct_ahc": 4.88,
        "uagc_q1_2056_ref_pct_ahc": 0.126,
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
            213148.4,
        ],
        "ss0_decade_esc_pct": 16.4,
        "ref_decade_esc_pct": -30.38,
        "uagc_q1_2026_pct_ahc": 3.143,
        "uagc_q1_2056_ss0_pct_ahc": 5.51,
        "uagc_q1_2056_ref_pct_ahc": 0.142,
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
        "uagc_q1_2056_ref_pct_ahc": 0.45,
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
            128960.2,
        ],
        "ss0_decade_esc_pct": 5.46,
        "ref_decade_esc_pct": -7.75,
        "uagc_q1_2026_pct_ahc": 2.595,
        "uagc_q1_2056_ss0_pct_ahc": 3.384,
        "uagc_q1_2056_ref_pct_ahc": 0.272,
    },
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

PROFILE_DEFAULTS: Dict[str, Dict[str, Any]] = {
    "NZ_Dunedin1972": {
        "anchor": "Dunedin_22",
        "t0_btn_label": "T0: 1972 Dunedin",
        "t0_full_title": "T0 (1972 Dunedin Cohort Inception — Low Q, Pre-GST, Full Emp.)",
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


def parse_top_level_yaml_scalars(yaml_path: Path) -> Dict[str, Any]:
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


def parse_simple_yaml_section(yaml_path: Path, section_name: str) -> Dict[str, Any]:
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


def load_merged_profile_section(repo_root: Path, pid: str, section_name: str) -> Dict[str, Any]:
    prof_yaml = repo_root / "profiles" / pid / "profile.yaml"
    top_meta = parse_top_level_yaml_scalars(prof_yaml)
    parent_id = str(top_meta.get("Inherits_From", "")).strip()
    if not parent_id:
        parent_id = (
            "SE_Grundskola1962"
            if pid.startswith("SE_")
            else ("FI_Peruskoulu1967" if pid.startswith("FI_") else "NZ_Dunedin1972")
        )
    parent_yaml = repo_root / "profiles" / parent_id / "profile.yaml"
    return {
        **parse_simple_yaml_section(parent_yaml, section_name),
        **parse_simple_yaml_section(prof_yaml, section_name),
    }


_parse_top_level_yaml_scalars = parse_top_level_yaml_scalars
_parse_simple_yaml_section = parse_simple_yaml_section
_load_merged_profile_section = load_merged_profile_section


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


def load_observable_profiles(
    output_dir: Path, existing_sankey_db: Dict[str, Any] | None = None
) -> Dict[str, Dict[str, Any]]:
    from .sankey_builder import build_sankey_from_disk_or_seed

    seed_db = existing_sankey_db if existing_sankey_db is not None else {"profiles": {}}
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
                    0.45 * by_code["L04_Iso_EstateProperty_Rebal"]
                    + by_code["L05_Iso_YouthGrant_Age20"]
                    + by_code["L06_Iso_GeoTransfer_Income"],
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
            meta.update(build_sankey_from_disk_or_seed(prof_id, meta, prof_out, seed_db))

        lr_entry = dict(DEFAULT_LOCAL_RATES[prof_id])
        if prof_id in lr_sync_json:
            lr_entry.update(lr_sync_json[prof_id])
        if "local_rates" in p_pay and isinstance(p_pay["local_rates"], dict):
            lr_entry.update(p_pay["local_rates"])
        meta["local_rates"] = lr_entry
        meta["paye_equiv"] = load_paye_equiv_from_disk_or_default(prof_id, prof_out)
        out_profiles[prof_id] = meta
    return out_profiles
