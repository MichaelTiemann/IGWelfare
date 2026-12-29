"""Layer 1 data builders for the Sankey Life-Course & 6-Gate Fiscal Explorer."""

from __future__ import annotations

import copy
import csv
import io
import json
import re
from pathlib import Path
from typing import Any, Dict, List, Tuple

from .profiles_loader import find_csv, read_csv_rows


def ipf_2d(
    kernel: List[List[float]],
    row_t: List[float],
    col_t: List[float],
    min_cut: float = 0.05,
) -> List[List[float]]:
    nr, nc = len(kernel), len(kernel[0])
    assert len(row_t) == nr and len(col_t) == nc, (
        f"IPF shape mismatch: ({nr},{nc}) vs ({len(row_t)},{len(col_t)})"
    )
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


def resolve_flow_col(row: Dict[str, str], ph: str, kcurr: str) -> float:
    for cand in (
        f"{ph}_CohortFlow_{kcurr}",
        f"{ph}_CohortFlow_kNZD",
        f"{ph}_CohortFlow_kEUR",
        f"{ph}_CohortFlow_kSEK",
    ):
        if cand in row:
            return float(row[cand])
    raise KeyError(f"Could not find {ph}_CohortFlow_* in Table 14 columns: {list(row.keys())}")


def reconstruct_matrices_py(
    rk: str,
    meta: Dict[str, Any],
    r14: List[Dict[str, str]],
    r15: List[Dict[str, str]],
) -> Tuple[Dict[str, Any], Dict[str, Any]]:
    kcurr = meta["kcurr"]
    dom_regs = meta["regions"]
    pw = meta["pop_w"]
    reg_sh = 1.0 if rk == "National" else (sum(pw[1:]) if rk == "Urban" else pw[dom_regs.index(rk)])
    reg_tag = meta["country_short"] if rk == "National" else rk

    pid_anch = meta.get("anchor", "Dunedin_22")
    q_ss0_4 = (
        [0.98, 1.24, 1.88, 2.85]
        if pid_anch == "Sweden_2025"
        else (
            [0.95, 1.20, 1.65, 2.45]
            if pid_anch == "Finland_2025"
            else ([1.05, 1.40, 2.20, 3.35] if pid_anch == "MetroSqueeze_GUiNZ" else [1.05, 1.40, 2.05, 3.10])
        )
    )
    q_t0_4 = (
        [0.90, 1.08, 1.38, 1.78]
        if pid_anch == "Sweden_2025"
        else (
            [0.95, 1.10, 1.28, 1.48]
            if pid_anch == "Finland_2025"
            else ([1.02, 1.28, 1.72, 2.32] if pid_anch == "MetroSqueeze_GUiNZ" else [0.92, 1.02, 1.15, 1.28])
        )
    )
    q_09_4 = (
        [0.96, 1.18, 1.62, 2.28]
        if pid_anch == "Sweden_2025"
        else ([0.94, 1.16, 1.54, 2.12] if pid_anch == "Finland_2025" else [1.02, 1.28, 1.72, 2.32])
    )
    if rk == "National":
        q_ss0 = sum(w * q for w, q in zip(pw, q_ss0_4))
        q_t0 = sum(w * q for w, q in zip(pw, q_t0_4))
        q_t2009 = sum(w * q for w, q in zip(pw, q_09_4))
    elif rk == "Urban":
        uw = sum(pw[1:])
        q_ss0 = sum(w * q for w, q in zip(pw[1:], q_ss0_4[1:])) / max(1e-9, uw)
        q_t0 = sum(w * q for w, q in zip(pw[1:], q_t0_4[1:])) / max(1e-9, uw)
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
    for ph in avail_ph:
        is_t0 = (ph == "T0")
        is_t2009 = (ph == "T2009")
        is_ref = ph in ("SS1", "SS2")
        p18 = [float(row[f"{ph}_Pop_Pct"]) for row in r15]
        p29 = [float(row[f"{ph}_Pop_Pct"]) for row in r14]
        fl29 = [resolve_flow_col(row, ph, kcurr) for row in r14]

        k12 = (
            [[0.40, 0.58, 0.02], [0.22, 0.62, 0.16], [0.02, 0.54, 0.44]]
            if is_ref
            else [[0.85, 0.15, 0.0], [0.55, 0.35, 0.10], [0.05, 0.60, 0.35]]
        )
        if is_t0:
            k23 = [[0.27, 0.61, 0.12], [0.10, 0.68, 0.22], [0.05, 0.57, 0.38]]
        elif is_t2009:
            k23 = [[0.37, 0.55, 0.08], [0.17, 0.64, 0.19], [0.08, 0.56, 0.36]]
        elif is_ref:
            k23 = [[0.20, 0.43, 0.37], [0.07, 0.37, 0.56], [0.03, 0.27, 0.70]]
        else:
            k23 = [[0.47, 0.47, 0.06], [0.23, 0.60, 0.17], [0.11, 0.55, 0.34]]
        k34 = (
            [[0.14, 0.71, 0.15], [0.02, 0.66, 0.32], [0.01, 0.42, 0.57]]
            if is_ref
            else [[0.64, 0.34, 0.02], [0.16, 0.73, 0.11], [0.03, 0.57, 0.40]]
        )
        k45 = [
            [0.09, 0.165, 0.26, 0.385, 0.08, 0.02],
            [0.004, 0.024, 0.08, 0.065, 0.747, 0.08],
            [0.0, 0.008, 0.0, 0.0, 0.852, 0.14],
        ]

        f12 = ipf_2d(k12, p18[0:3], p18[3:6])
        f23 = ipf_2d(k23, p18[3:6], p18[6:9])
        f34 = ipf_2d(k34, p18[6:9], p18[9:12])
        p5v = list(p18[12:18])
        ex_fl = p5v[0] < 0.50
        if ex_fl:
            p5v[0] = 0.50
        sc45 = sum(p5v) / max(1e-6, sum(p18[9:12]))
        f45 = ipf_2d(k45, [x * sc45 for x in p18[9:12]], p5v)
        q_ph = (
            q_t0
            if is_t0
            else (
                q_t2009
                if is_t2009
                else (q_ss0 * (0.955 if ph == "SS1" else (0.930 if ph == "SS2" else 1.0)))
            )
        )
        fates_r[ph] = {
            "pop18": p18,
            "F12": f12,
            "F23": f23,
            "F34": f34,
            "F45": f45,
            "meanQ": round(q_ph, 2),
            "exit1Floored": ex_fl,
        }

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
        km45 = [
            [0.68, 0.29, 0.0, 0.0, 0.03],
            [0.05, 0.74, 0.06, 0.08, 0.07],
            [0.0, 0.08, 0.20, 0.59, 0.13],
        ]
        m45 = ipf_2d(km45, s4_sc, s5_in)

        s4_in = [sum(row) for row in m45]
        s3_sc = [max(0.05, x) * (sum(s4_in) / max(1e-6, sum(fl29[8:13]))) for x in fl29[8:13]]
        km34 = [
            [0.8, 0.2, 0.0],
            [0.65, 0.32, 0.03],
            [0.2, 0.68, 0.12],
            [0.02, 0.42, 0.56],
            [0.12, 0.58, 0.30],
        ]
        m34 = ipf_2d(km34, s3_sc, s4_in)

        s3_in = [sum(row) for row in m34]
        s2_sc = [max(0.05, x) * (sum(s3_in) / max(1e-6, sum(fl29[4:8]))) for x in fl29[4:8]]
        km23 = [
            [0.52, 0.18, 0.2, 0.04, 0.06],
            [0.08, 0.05, 0.34, 0.33, 0.2],
            [0.02, 0.02, 0.22, 0.48, 0.26],
            [0.01, 0.01, 0.12, 0.18, 0.68],
        ]
        m23 = ipf_2d(km23, s2_sc, s3_in)

        s2_in = [sum(row) for row in m23]
        s1_sc = [max(0.05, x) * (sum(s2_in) / max(1e-6, sum(fl29[0:4]))) for x in fl29[0:4]]
        km12 = [
            [0.75, 0.25, 0.0, 0.0],
            [0.55, 0.35, 0.10, 0.0],
            [0.10, 0.48, 0.42, 0.0],
            [0.0, 0.0, 0.0, 1.0],
        ]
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


def build_sankey_from_disk_or_seed(
    prof_id: str,
    meta: Dict[str, Any],
    prof_out: Path,
    existing_db: Dict[str, Any],
) -> Dict[str, Any]:
    dom_regs = meta["regions"]
    reg_keys = ["National", dom_regs[3], dom_regs[2], dom_regs[1], dom_regs[0], "Urban"]

    disk_t14 = {
        rk: (
            find_csv(prof_out, f"Table14_5Phase_FiscalLedger_6Gate_Decomp_{rk}")
            or find_csv(prof_out, f"Table14_4Phase_FiscalLedger_6Gate_Decomp_{rk}")
            or find_csv(prof_out, f"Table14_FiscalLedger_6Gate_Decomp_{rk}")
        )
        for rk in reg_keys
    }
    disk_t15 = {
        rk: (
            find_csv(prof_out, f"Table15_5Phase_ChildFates_5Stage_Decomp_{rk}")
            or find_csv(prof_out, f"Table15_4Phase_ChildFates_5Stage_Decomp_{rk}")
            or find_csv(prof_out, f"Table15_ChildFates_5Stage_Decomp_{rk}")
        )
        for rk in reg_keys
    }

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
        return {
            "sankey_fates": fates_d,
            "sankey_fiscal": fisc_d,
            "table14_raw": t14_raw,
            "table15_raw": t15_raw,
        }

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
    seed_primate = next(
        (r for r in seed_regs if r not in ("National", "Large", "Small", "Rural", "Urban")),
        "Auckland",
    )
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
            raw14 = (
                raw14.replace("kNZD", "kEUR")
                .replace("NZSuper", "TyEL_Pension")
                .replace("PAYE", "EarnedInc")
                .replace("GST", "VAT")
            )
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
                                ph_mult = (
                                    0.76
                                    if cf_new.startswith("SS1_")
                                    else (0.74 if cf_new.startswith("SS2_") else 0.94)
                                )
                                if "Cumul_" in cf_new:
                                    ph_mult = 0.74
                                val_s = f"{round(float(val_s) * se_ksek_mult * ph_mult, 2):g}"
                            except ValueError:
                                pass
                        else:
                            val_s = (
                                val_s.replace("NZSuper", "Inkomstpension")
                                .replace("PAYE", "Inkomstskatt")
                                .replace("GST", "Moms")
                            )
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
            fates_out[dst_r], fisc_out[dst_r] = reconstruct_matrices_py(
                dst_r, meta, r14_parsed, r15_parsed
            )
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
                fp["badAdult"] = round(
                    fp["flow29"][21] + fp["flow29"][22] + fp["flow29"][24] + fp["flow29"][25], 2
                )
                fp["netFisc"] = round(fp["goodAdult"] - fp["badAdult"], 2)
        fisc_out[dst_r] = fisc_r
        t14_out[dst_r] = raw14
        t15_out[dst_r] = raw15

    return {
        "sankey_fates": fates_out,
        "sankey_fiscal": fisc_out,
        "table14_raw": t14_out,
        "table15_raw": t15_out,
    }


def ensure_5phase_csv_columns(pm: Dict[str, Any]) -> None:
    """Ensure T0_Pop_Pct, T2009_Pop_Pct, and Delta_SS0_vs_T2009 columns exist in table14_raw/table15_raw."""
    kcurr = pm.get("kcurr", "kNZD")
    for rk, raw15 in list(pm.get("table15_raw", {}).items()):
        rows15 = list(csv.DictReader(io.StringIO(raw15)))
        if not rows15:
            continue
        flds15 = list(rows15[0].keys())
        need15 = any(
            c not in flds15 for c in ("T0_Pop_Pct", "T2009_Pop_Pct", "Delta_SS0_vs_T2009_PctPt")
        )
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
            for extra_c in (
                "T0_Pop_Pct",
                f"T0_CohortFlow_{kcurr}",
                "T2009_Pop_Pct",
                f"T2009_CohortFlow_{kcurr}",
                d_col,
            ):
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
    for fd in pm["sankey_fates"].values():
        if "T0" not in fd:
            s0, s1 = fd["SS0"], fd["SS1"]
            p18 = [round((1 - w_ref) * a + w_ref * b, 2) for a, b in zip(s0["pop18"], s1["pop18"])]
            blend_m = lambda m0, m1: [
                [round((1 - w_ref) * m0[i][j] + w_ref * m1[i][j], 4) for j in range(len(m0[0]))]
                for i in range(len(m0))
            ]
            fd["T0"] = {
                "pop18": p18,
                "F12": blend_m(s0["F12"], s1["F12"]),
                "F23": blend_m(s0["F23"], s1["F23"]),
                "F34": blend_m(s0["F34"], s1["F34"]),
                "F45": blend_m(s0["F45"], s1["F45"]),
                "meanQ": q_t0_map.get(pid, 1.20),
                "exit1Floored": p18[12] < 0.50,
            }
    for md in pm["sankey_fiscal"].values():
        if "T0" not in md:
            s0, s1 = md["SS0"], md["SS1"]
            p29 = [round((1 - w_ref) * a + w_ref * b, 2) for a, b in zip(s0["pop29"], s1["pop29"])]
            fl29 = [round((1 - w_ref) * a + w_ref * b, 2) for a, b in zip(s0["flow29"], s1["flow29"])]
            blend_m = lambda m0, m1: [
                [round((1 - w_ref) * m0[i][j] + w_ref * m1[i][j], 4) for j in range(len(m0[0]))]
                for i in range(len(m0))
            ]
            bad_ad = round(fl29[21] + fl29[22] + fl29[24] + fl29[25], 2)
            good_ad = round(fl29[26] + fl29[27], 2)
            md["T0"] = {
                "pop29": p29,
                "flow29": fl29,
                "exitPop4": s0["exitPop4"],
                "regShare": s0["regShare"],
                "regTag": s0["regTag"],
                "badAdult": bad_ad,
                "goodAdult": good_ad,
                "netFisc": round(good_ad - bad_ad, 2),
                "M12": blend_m(s0["M12"], s1["M12"]),
                "M23": blend_m(s0["M23"], s1["M23"]),
                "M34": blend_m(s0["M34"], s1["M34"]),
                "M45": blend_m(s0["M45"], s1["M45"]),
                "M56": blend_m(s0["M56"], s1["M56"]),
            }
    w_09 = 0.50
    q_09_map = {"NZ_Dunedin1972": 1.78, "NZ_GUiNZ2009": 1.78, "FI_FBC1987": 1.48, "SE_SCB1987": 1.56}
    for fd in pm["sankey_fates"].values():
        if "T2009" not in fd:
            t0, s0 = fd["T0"], fd["SS0"]
            p18 = [round((1 - w_09) * a + w_09 * b, 2) for a, b in zip(t0["pop18"], s0["pop18"])]
            b09 = lambda m0, m1: [
                [round((1 - w_09) * m0[i][j] + w_09 * m1[i][j], 4) for j in range(len(m0[0]))]
                for i in range(len(m0))
            ]
            fd["T2009"] = {
                "pop18": p18,
                "F12": b09(t0["F12"], s0["F12"]),
                "F23": b09(t0["F23"], s0["F23"]),
                "F34": b09(t0["F34"], s0["F34"]),
                "F45": b09(t0["F45"], s0["F45"]),
                "meanQ": q_09_map.get(pid, 1.60),
                "exit1Floored": p18[12] < 0.50,
            }
    for md in pm["sankey_fiscal"].values():
        if "T2009" not in md:
            t0, s0 = md["T0"], md["SS0"]
            p29 = [round((1 - w_09) * a + w_09 * b, 2) for a, b in zip(t0["pop29"], s0["pop29"])]
            fl29 = [round((1 - w_09) * a + w_09 * b, 2) for a, b in zip(t0["flow29"], s0["flow29"])]
            b09 = lambda m0, m1: [
                [round((1 - w_09) * m0[i][j] + w_09 * m1[i][j], 4) for j in range(len(m0[0]))]
                for i in range(len(m0))
            ]
            bad_ad = round(fl29[21] + fl29[22] + fl29[24] + fl29[25], 2)
            good_ad = round(fl29[26] + fl29[27], 2)
            md["T2009"] = {
                "pop29": p29,
                "flow29": fl29,
                "exitPop4": s0["exitPop4"],
                "regShare": s0["regShare"],
                "regTag": s0["regTag"],
                "badAdult": bad_ad,
                "goodAdult": good_ad,
                "netFisc": round(good_ad - bad_ad, 2),
                "M12": b09(t0["M12"], s0["M12"]),
                "M23": b09(t0["M23"], s0["M23"]),
                "M34": b09(t0["M34"], s0["M34"]),
                "M45": b09(t0["M45"], s0["M45"]),
                "M56": b09(t0["M56"], s0["M56"]),
            }


def build_sdg_sankey_profile(
    base_prof_entry: Dict[str, Any],
    pm: Dict[str, Any],
    pid: str,
    output_dir: Path,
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
        loaded = build_sankey_from_disk_or_seed(
            pid, pm, sdg_prof_out, {"profiles": {pid: base_prof_entry}}
        )
        pm_tmp = dict(pm)
        pm_tmp.update(loaded)
        ensure_t0_phase_present(pm_tmp, pid)
        ensure_5phase_csv_columns(pm_tmp)
        out_entry["fates"] = pm_tmp["sankey_fates"]
        out_entry["fiscal"] = pm_tmp["sankey_fiscal"]
        out_entry["table14_raw"] = pm_tmp["table14_raw"]
        out_entry["table15_raw"] = pm_tmp["table15_raw"]
        return out_entry

    p_scale = (
        0.76
        if pid == "SE_SCB1987"
        else (0.72 if pid == "FI_FBC1987" else (1.12 if pid == "NZ_GUiNZ2009" else 1.00))
    )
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
            for k_cm in (
                f"Cumul_SS2_vs_SS0_{kcurr}",
                "Cumul_SS2_vs_SS0_kNZD",
                "Cumul_SS2_vs_SS0_kEUR",
                "Cumul_SS2_vs_SS0_kSEK",
            ):
                if k_cm in row:
                    row[k_cm] = f"{round(f2 - f0, 2):g}"
            col_t0 = next((c for c in f14_fields if c.startswith("T0_CohortFlow_")), None)
            if col_t0:
                ft0 = float(row[col_t0])
                for k_ct in (
                    f"Cumul_SS2_vs_T0_{kcurr}",
                    "Cumul_SS2_vs_T0_kNZD",
                    "Cumul_SS2_vs_T0_kEUR",
                    "Cumul_SS2_vs_T0_kSEK",
                ):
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


def load_regional_retention_payload(
    pid: str, prof_entry: Dict[str, Any], output_dir: Path
) -> Dict[str, Any]:
    """Build Wave CR5 regional wealth-tax capacity kappa4 & CE(phi) lookup from disk CSV + SS0 meanQ."""
    regs = prof_entry.get("domRegions") or ["Rural", "Small", "Large", "Auckland"]
    pw = prof_entry.get("popWeights") or [0.16, 0.24, 0.259, 0.341]
    q0 = [float(prof_entry["fates"][r]["SS0"]["meanQ"]) for r in regs]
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
            ce_urb = [
                round((pw[1] * ce_sml[k] + pw[2] * ce_lrg[k] + pw[3] * ce_pri[k]) / u_w, 3)
                for k in range(5)
            ]
            out["ceByReg"] = {
                "National": ce_nat,
                "Rural": ce_rur,
                "Small": ce_sml,
                "Large": ce_lrg,
                regs[3]: ce_pri,
                "Urban": ce_urb,
            }
    return out


def extract_sankey_seed_db(sankey_html_path: Path) -> Dict[str, Any]:
    """Read existing #sankey-embedded-db JSON payload from the Sankey HTML file."""
    m = re.search(
        r'<script id="sankey-embedded-db" type="application/json">(.*?)</script>',
        sankey_html_path.read_text(encoding="utf-8"),
        re.S,
    )
    if not m:
        raise ValueError(f"Missing sankey-embedded-db script block in {sankey_html_path}")
    return json.loads(m.group(1))


def build_sankey_embedded_db(
    seed_db: Dict[str, Any],
    profs: Dict[str, Dict[str, Any]],
    output_dir: Path = Path("output"),
) -> Dict[str, Any]:
    """Assemble the complete #sankey-embedded-db JSON dictionary across all canonical profiles."""
    db = copy.deepcopy(seed_db)

    nz_ce = profs["NZ_Dunedin1972"]["ss2_nat_ce"]
    nz_w = profs["NZ_Dunedin1972"]["omega_reinv_wave_b"]
    raw_fates_n = (
        json.dumps(db["fatesNarratives"])
        .replace("+24.70% Nat CE", f"+{nz_ce:.2f}% Nat CE")
        .replace("+24.70% CE", f"+{nz_ce:.2f}% CE")
    )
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
    nz_pe = profs["NZ_Dunedin1972"]["paye_equiv"]
    for nmap in db["fiscalNarratives"].values():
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
        db["profiles"][pid]["regionalRetention"] = load_regional_retention_payload(
            pid, db["profiles"][pid], output_dir
        )
        db["profiles_sdg"][pid] = build_sdg_sankey_profile(db["profiles"][pid], pm, pid, output_dir)
        db["profiles_sdg"][pid]["regionalRetention"] = db["profiles"][pid]["regionalRetention"]

    return db


def build_sankey_default_kpis(profs: Dict[str, Dict[str, Any]]) -> Dict[str, str]:
    """Compute default National NZ_Dunedin1972 KPI header strings for the Sankey HTML card strip."""
    nz_f0 = profs["NZ_Dunedin1972"]["sankey_fates"]["National"]["SS0"]["pop18"]
    nz_f2 = profs["NZ_Dunedin1972"]["sankey_fates"]["National"]["SS2"]["pop18"]
    nz_m0 = profs["NZ_Dunedin1972"]["sankey_fiscal"]["National"]["SS0"]
    nz_m2 = profs["NZ_Dunedin1972"]["sankey_fiscal"]["National"]["SS2"]
    return {
        "kpi1Main": f"{nz_f0[9]:.1f}% → {nz_f2[9]:.1f}%",
        "kpi2Main": f"{nz_f0[11]:.1f}% → {nz_f2[11]:.1f}%",
        "kpi3Main": f'{nz_m0["pop29"][19]:.1f}% → {nz_m2["pop29"][19]:.1f}% Builders',
        "kpi4Main": f'{nz_m0["netFisc"]:+.1f} → {nz_m2["netFisc"]:+.1f} kNZD/yr',
    }
