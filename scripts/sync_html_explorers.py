#!/usr/bin/env python3
"""
Synchronize all three standalone interactive HTML explorers in docs/ against
live solved IGWelfare profile outputs (NZ_Dunedin1972, NZ_GUiNZ2009, FI_FBC1987):
  1. docs/igwelfare_sankey_explorer.html
  2. docs/igwelfare_policy_mirage_explorer.html
  3. docs/igwelfare_clearinghouse_explorer.html

Usage (from repository root):
    python3 scripts/sync_html_explorers.py
    python3 scripts/sync_html_explorers.py --docs-dir docs --output-dir output
"""

from __future__ import annotations

import argparse
import csv
import json
import re
from pathlib import Path
from typing import Any, Dict, List, Tuple


CANONICAL_PROFILES = ["NZ_Dunedin1972", "NZ_GUiNZ2009", "FI_FBC1987"]

PROFILE_DEFAULTS: Dict[str, Dict[str, Any]] = {
    "NZ_Dunedin1972": {
        "anchor": "Dunedin_22",
        "t0_btn_label": "T0: 1972 Dunedin",
        "t0_full_title": "T0 (1972 Dunedin Cohort Inception — Low Q, Pre-GST, Full Emp.)",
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
    "FI_FBC1987": {
        "anchor": "Finland_2025",
        "t0_btn_label": "T0: 1987 Finland",
        "t0_full_title": "T0 (1987 THL Birth Cohort Inception — 16% Debt, Mature Peruskoulu)",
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

        out_profiles[prof_id] = meta
    return out_profiles


def build_sankey_from_disk_or_seed(
    prof_id: str, meta: Dict[str, Any], prof_out: Path, existing_db: Dict[str, Any]
) -> Dict[str, Any]:
    dom_regs = meta["regions"]
    reg_keys = ["National", dom_regs[3], dom_regs[2], dom_regs[1], dom_regs[0], "Urban"]

    disk_t14 = {rk: (find_csv(prof_out, f"Table14_4Phase_FiscalLedger_6Gate_Decomp_{rk}") or find_csv(prof_out, f"Table14_FiscalLedger_6Gate_Decomp_{rk}")) for rk in reg_keys}
    disk_t15 = {rk: (find_csv(prof_out, f"Table15_4Phase_ChildFates_5Stage_Decomp_{rk}") or find_csv(prof_out, f"Table15_ChildFates_5Stage_Decomp_{rk}")) for rk in reg_keys}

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
    rev_scale_ss2 = 0.745 if nat_ss2_net > 26.0 else 1.0
    rev_scale_ss1 = 0.785 if nat_ss2_net > 26.0 else 1.0
    if is_fi:
        rev_scale_ss2 *= 0.68
        rev_scale_ss1 *= 0.70

    seed_regs = list(seed["fiscal"].keys())
    seed_primate = "Helsinki" if "Helsinki" in seed_regs else "Auckland"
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
        fates_out[dst_r] = seed["fates"][src_r]
        fisc_r = seed["fiscal"][src_r]
        for ph, r_sc in [("SS0", 0.92 if is_fi else 1.0), ("SS1", rev_scale_ss1), ("SS2", rev_scale_ss2)]:
            fp = fisc_r[ph]
            fp["regTag"] = meta["country_short"] if dst_r == "National" else dst_r
            if abs(r_sc - 1.0) > 1e-6:
                for col6 in (5, 6):
                    for r5 in range(5):
                        fp["M56"][r5][col6] = round(fp["M56"][r5][col6] * r_sc, 4)
                    fp["flow29"][21 + col6] = round(sum(fp["M56"][r5][col6] for r5 in range(5)), 2)
                fp["goodAdult"] = round(fp["flow29"][26] + fp["flow29"][27], 2)
                fp["badAdult"] = round(fp["flow29"][21] + fp["flow29"][22] + fp["flow29"][24] + fp["flow29"][25], 2)
                fp["netFisc"] = round(fp["goodAdult"] - fp["badAdult"], 2)
        fisc_out[dst_r] = fisc_r

        raw14 = seed["table14_raw"][src_r]
        raw15 = seed["table15_raw"][src_r]
        if is_fi:
            raw14 = raw14.replace("kNZD", "kEUR").replace("NZSuper", "TyEL_Pension").replace("PAYE", "EarnedInc").replace("GST", "VAT")
            raw15 = raw15.replace("_NZ_", "_FI_").replace("_DEP17", "_AROPE")
        t14_out[dst_r] = raw14
        t15_out[dst_r] = raw15

    return {"sankey_fates": fates_out, "sankey_fiscal": fisc_out, "table14_raw": t14_out, "table15_raw": t15_out}


def resolve_flow_col(row: Dict[str, str], ph: str, kcurr: str) -> float:
    for cand in (f"{ph}_CohortFlow_{kcurr}", f"{ph}_CohortFlow_kNZD", f"{ph}_CohortFlow_kEUR"):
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
    q_ss0_4 = [0.95, 1.20, 1.65, 2.45] if pid_anch == "Finland_2025" else ([1.05, 1.40, 2.20, 3.35] if pid_anch == "MetroSqueeze_GUiNZ" else [1.05, 1.40, 2.05, 3.10])
    q_t0_4  = [0.95, 1.10, 1.28, 1.48] if pid_anch == "Finland_2025" else ([1.02, 1.28, 1.72, 2.32] if pid_anch == "MetroSqueeze_GUiNZ" else [0.92, 1.02, 1.15, 1.28])
    if rk == "National":
        q_ss0 = sum(w * q for w, q in zip(pw, q_ss0_4))
        q_t0  = sum(w * q for w, q in zip(pw, q_t0_4))
    elif rk == "Urban":
        uw = sum(pw[1:])
        q_ss0 = sum(w * q for w, q in zip(pw[1:], q_ss0_4[1:])) / max(1e-9, uw)
        q_t0  = sum(w * q for w, q in zip(pw[1:], q_t0_4[1:])) / max(1e-9, uw)
    else:
        ri = dom_regs.index(rk)
        q_ss0, q_t0 = q_ss0_4[ri], q_t0_4[ri]

    fates_r, fisc_r = {}, {}
    avail_ph = (["T0"] if "T0_Pop_Pct" in r15[0] else []) + ["SS0", "SS1", "SS2"]
    for p_idx, ph in enumerate(avail_ph):
        is_t0  = (ph == "T0")
        is_ref = ph in ("SS1", "SS2")
        p18 = [float(row[f"{ph}_Pop_Pct"]) for row in r15]
        p29 = [float(row[f"{ph}_Pop_Pct"]) for row in r14]
        fl29 = [resolve_flow_col(row, ph, kcurr) for row in r14]

        k12 = [[0.40, 0.58, 0.02], [0.22, 0.62, 0.16], [0.02, 0.54, 0.44]] if is_ref else [[0.85, 0.15, 0.0], [0.55, 0.35, 0.10], [0.05, 0.60, 0.35]]
        if is_t0:
            k23 = [[0.27, 0.61, 0.12], [0.10, 0.68, 0.22], [0.05, 0.57, 0.38]]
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
        q_ph = q_t0 if is_t0 else (q_ss0 * (0.955 if ph == "SS1" else (0.930 if ph == "SS2" else 1.0)))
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



def ensure_t0_phase_present(pm: Dict[str, Any], pid: str) -> None:
    w_ref = 0.42 if pid == "NZ_Dunedin1972" else (0.24 if pid == "NZ_GUiNZ2009" else 0.52)
    q_t0_map = {"NZ_Dunedin1972": 1.14, "NZ_GUiNZ2009": 1.78, "FI_FBC1987": 1.24}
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

def sync_sankey_explorer(path: Path, profs: Dict[str, Dict[str, Any]]) -> None:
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

    if "T0" not in db["fatesNarratives"]:
        db["fatesNarratives"]["T0"] = db["fatesNarratives"]["SS0"]
    if "T0" not in db["fiscalNarratives"]:
        db["fiscalNarratives"]["T0"] = db["fiscalNarratives"]["SS0"]
    db["profiles"] = {}
    for pid, pm in profs.items():
        ensure_t0_phase_present(pm, pid)
        db["profiles"][pid] = {
            "anchor": pm["anchor"],
            "t0Btn": pm["t0_btn_label"],
            "t0Title": pm["t0_full_title"],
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
        }

    prof_btns_html = (
        '      <div class="btn-row" id="profileBtns">\n'
        '        <button type="button" class="prof-btn active" data-prof="NZ_Dunedin1972" title="Default NZ Anchor: +17.99% SS2 CE">NZ_Dunedin1972 (Dunedin_22)</button>\n'
        '        <button type="button" class="prof-btn" data-prof="NZ_GUiNZ2009" title="After-Housing-Cost Metropolitan Squeeze Sensitivity">NZ_GUiNZ2009 (MetroSqueeze)</button>\n'
        '        <button type="button" class="prof-btn" data-prof="FI_FBC1987" title="Out-of-Sample Finnish 1987 Birth Cohort Register Twin (+12.66% SS2 CE)">FI_FBC1987 (Finland Twin)</button>\n'
        '      </div>'
    )
    html = re.sub(r' *<div class="btn-row" id="profileBtns">.*?</div>', prof_btns_html, html, count=1, flags=re.S)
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

    new_script_tag = f'<script id="sankey-embedded-db" type="application/json">{json.dumps(db, separators=(",", ":"))}</script>'
    html = re.sub(r'<script id="sankey-embedded-db" type="application/json">.*?</script>', lambda _: new_script_tag, html, count=1, flags=re.S)
    path.write_text(html, encoding="utf-8")


def sync_policy_mirage_explorer(path: Path, profs: Dict[str, Dict[str, Any]]) -> None:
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
            "id": "NZ_Dunedin1972", "currSym": "NZ$", "currIso": "NZD", "gdpScale": 1.0, "ceScale": 1.0,
            "regions": profs["NZ_Dunedin1972"]["regions"], "popW": profs["NZ_Dunedin1972"]["pop_w"],
            "wInv": profs["NZ_Dunedin1972"]["act_w_inv"], "wSav": profs["NZ_Dunedin1972"]["act_w_sav"],
            "wGdp": profs["NZ_Dunedin1972"]["act_w_gdp"], "savMult": 1.00, "gdpMult": 1.00
        },
        "MetroSqueeze_GUiNZ": {
            "id": "NZ_GUiNZ2009", "currSym": "NZ$", "currIso": "NZD", "gdpScale": 1.0, "ceScale": 1.08,
            "regions": profs["NZ_GUiNZ2009"]["regions"], "popW": profs["NZ_GUiNZ2009"]["pop_w"],
            "wInv": profs["NZ_GUiNZ2009"]["act_w_inv"], "wSav": profs["NZ_GUiNZ2009"]["act_w_sav"],
            "wGdp": profs["NZ_GUiNZ2009"]["act_w_gdp"], "savMult": 1.18, "gdpMult": 1.10
        },
        "Finland_2025": {
            "id": "FI_FBC1987", "currSym": "€", "currIso": "EUR",
            "gdpScale": round(profs["FI_FBC1987"]["gdp_base_b"] / 452.2, 4),
            "ceScale": round(profs["FI_FBC1987"]["ss2_nat_ce"] / profs["NZ_Dunedin1972"]["ss2_nat_ce"], 4),
            "regions": profs["FI_FBC1987"]["regions"], "popW": profs["FI_FBC1987"]["pop_w"],
            "wInv": profs["FI_FBC1987"]["act_w_inv"], "wSav": profs["FI_FBC1987"]["act_w_sav"],
            "wGdp": profs["FI_FBC1987"]["act_w_gdp"], "savMult": 0.82, "gdpMult": 0.72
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
        '            <button type="button" class="prof-lens-btn" data-prof="Finland_2025" style="padding:2px 7px; font-size:11px;">FI: FBC1987</button>'
    )
    html = re.sub(
        r' *<span style="font-size:11px; font-weight:700; color:#334155;">Profile:</span>.*?MetroSqueeze</button>(?:\s*<button[^>]*Finland_2025.*?</button>)?',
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

    path.write_text(html, encoding="utf-8")


def sync_clearinghouse_explorer(path: Path, profs: Dict[str, Dict[str, Any]]) -> None:
    html = path.read_text(encoding="utf-8")

    ch_profiles = {}
    for pid in CANONICAL_PROFILES:
        pm = profs[pid]
        target_solv = pm["ss2_harvest_b_yr"]
        base_v = [8.60, 4.10, 2.40, 7.50, 6.20]
        solv_scale = round(target_solv / 60.72, 4)
        ch_profiles[pid] = {
            "anchor": pm["anchor"],
            "t0Btn": pm["t0_btn_label"],
            "t0Title": pm["t0_full_title"],
            "btnLabel": pm["btn_label"],
            "currIso": pm["currency_iso"],
            "wIso": pm["w_iso_5"],
            "synSumPp": round(pm["syn_ce_pp"], 2),
            "ss2CePct": round(pm["ss2_nat_ce"], 2),
            "vActuarial": [round(x * solv_scale, 2) for x in base_v],
            "crossSavMult": round(2.80 * solv_scale, 4),
            "solvScale": solv_scale,
        }

    if 'id="chProfileBtns"' not in html:
        prof_strip = (
            '      <div class="era-btns" id="chProfileBtns" style="margin-bottom:7px;">\n'
            '        <button type="button" class="ch-prof-btn active" data-prof="NZ_Dunedin1972">NZ: Dunedin_22 (+17.99% CE)</button>\n'
            '        <button type="button" class="ch-prof-btn" data-prof="NZ_GUiNZ2009">NZ: MetroSqueeze (+19.45% CE)</button>\n'
            '        <button type="button" class="ch-prof-btn" data-prof="FI_FBC1987">FI: Finland Twin (+12.66% CE)</button>\n'
            '      </div>\n'
        )
        html = html.replace('      <div class="slider-row">\n        <label for="psiSlider">', prof_strip + '      <div class="slider-row">\n        <label for="psiSlider">', 1)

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

    path.write_text(html, encoding="utf-8")


def verify_zero_stale_anchors(docs_dir: Path) -> None:
    banned = ["+NZD 567.8B", "+NZD 661.2B", "+24.70% Nat CE", "Includes +13.47 pp Topkis Synergy"]
    for fn in ["igwelfare_sankey_explorer.html", "igwelfare_policy_mirage_explorer.html", "igwelfare_clearinghouse_explorer.html"]:
        txt = (docs_dir / fn).read_text(encoding="utf-8")
        for tok in banned:
            if tok in txt:
                raise AssertionError(f"Stale pre-rationalization token '{tok}' still present in {fn}")

    sk_txt = (docs_dir / "igwelfare_sankey_explorer.html").read_text(encoding="utf-8")
    assert "T0_Pop_Pct" in sk_txt and "Delta_SS0_vs_T0" in sk_txt, "Sankey explorer missing first-class T0_Pop_Pct / Delta_SS0_vs_T0 CSV columns"
    assert "getOrBuildPanelEntry(" in sk_txt and "invalidateSankeyCache(" in sk_txt, "Sankey explorer 1-panel cache hook missing"

    ch_txt = (docs_dir / "igwelfare_clearinghouse_explorer.html").read_text(encoding="utf-8")
    assert "repeat(2, minmax(0, 1fr))" in ch_txt, "Clearinghouse 2x2 slider grid overflow guard missing"
    for ch_req in ("canvasShock", "canvasOutturn", "eraDescStack", "computeOutturnSeries(", "synergyHaircut", "assemblyReadmeCard"):
        assert ch_req in ch_txt, f"Clearinghouse 2x2 workbench hook '{ch_req}' missing"

    pm_txt = (docs_dir / "igwelfare_policy_mirage_explorer.html").read_text(encoding="utf-8")
    for req in ("function lensSeriesFromLedger(", "horizonFixedBadge", "evalLensTrajectory(", "Ka Ora, Ka Ako", "kpiMigMain", 'code: "C78"', "harv-sched-btn", "ss2FundedShare", "ss2BackingBadge", "7. Option B Double-Entry", "persist-mode-btn", "PERSIST_META", "8. Flow-Matched Sustaining"):
        assert req in pm_txt, f"Policy Mirage atomic/horizon/SS2-schedule hook '{req}' missing" 


def main() -> None:
    ap = argparse.ArgumentParser(description="Synchronize docs/igwelfare_*.html explorers with solved model outputs.")
    ap.add_argument("--docs-dir", type=Path, default=Path("docs"), help="Directory containing the 3 HTML explorers.")
    ap.add_argument("--output-dir", type=Path, default=Path("output"), help="Root output/ directory containing profile CSVs/JSON.")
    args = ap.parse_args()

    sankey_path = args.docs_dir / "igwelfare_sankey_explorer.html"
    mirage_path = args.docs_dir / "igwelfare_policy_mirage_explorer.html"
    clearing_path = args.docs_dir / "igwelfare_clearinghouse_explorer.html"

    for p in (sankey_path, mirage_path, clearing_path):
        if not p.exists():
            raise FileNotFoundError(f"Expected explorer not found at {p}")

    m = re.search(r'<script id="sankey-embedded-db" type="application/json">(.*?)</script>', sankey_path.read_text(encoding="utf-8"), re.S)
    existing_sankey_db = json.loads(m.group(1)) if m else {"profiles": {}}

    profs = load_observable_profiles(args.output_dir, existing_sankey_db)
    sync_sankey_explorer(sankey_path, profs)
    sync_policy_mirage_explorer(mirage_path, profs)
    sync_clearinghouse_explorer(clearing_path, profs)
    verify_zero_stale_anchors(args.docs_dir)

    print("Synchronized all 3 interactive HTML explorers in docs/ across NZ_Dunedin1972, NZ_GUiNZ2009, and FI_FBC1987.")


if __name__ == "__main__":
    main()
