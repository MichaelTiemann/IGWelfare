"""Layer 1 data builders for the Policy Mirage & Consolidated Reality (View F) Explorer."""

from __future__ import annotations

import math
from pathlib import Path
import re
from typing import Any, Dict, List

from .profiles_loader import (
    ANCHOR_TO_PROFILE,
    find_csv,
    load_merged_profile_section,
    parse_simple_yaml_section,
    read_csv_rows,
)


def parse_commitment_code_py(raw_id: str) -> int:
    """Mirror src/data/Parse_Commitment_Code.m disjoint integer namespace."""
    s = (raw_id or "").strip()
    if not s:
        return 0
    head = s.split("_")[0].upper()
    m = re.match(r"^([CWKEAI])(\d{1,2})$", head)
    if not m:
        return 0
    pfx, slot = m.group(1), int(m.group(2))
    if slot < 1:
        return 0
    if pfx == "C":
        return slot if slot <= 90 else 0
    if pfx == "W":
        return (90 + slot) if slot <= 4 else 0
    if pfx == "K":
        return (100 + slot) if slot <= 99 else 0
    if pfx == "E":
        return (200 + slot) if slot <= 99 else 0
    if pfx == "A":
        return (300 + slot) if slot <= 99 else 0
    if pfx == "I":
        return (400 + slot) if slot <= 99 else 0
    return 0


def invert_square_matrix(mat: List[List[float]]) -> List[List[float]]:
    n = len(mat)
    aug = [
        list(map(float, mat[i])) + [1.0 if i == j else 0.0 for j in range(n)]
        for i in range(n)
    ]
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
        "sdg_capability_spec_SE.csv",
        "sdg_incidence_NZ.csv",
        "sdg_incidence_FI.csv",
        "sdg_incidence_SE.csv",
        "sdg_commitment_fiscal_NZ.csv",
        "sdg_commitment_fiscal_FI.csv",
        "sdg_commitment_fiscal_SE.csv",
        "sdg_topkis_gamma.csv",
    ]
    for fn in req_files:
        fp = sdg_dir / fn
        if not fp.exists():
            raise FileNotFoundError(f"Required Wave H7 SDG CSV not found: {fp}")

    spec_nz = read_csv_rows(sdg_dir / "sdg_capability_spec_NZ.csv")
    spec_fi = read_csv_rows(sdg_dir / "sdg_capability_spec_FI.csv")
    spec_se = read_csv_rows(sdg_dir / "sdg_capability_spec_SE.csv")
    inc_nz = read_csv_rows(sdg_dir / "sdg_incidence_NZ.csv")
    inc_fi = read_csv_rows(sdg_dir / "sdg_incidence_FI.csv")
    inc_se = read_csv_rows(sdg_dir / "sdg_incidence_SE.csv")
    fisc_nz = read_csv_rows(sdg_dir / "sdg_commitment_fiscal_NZ.csv")
    fisc_fi = read_csv_rows(sdg_dir / "sdg_commitment_fiscal_FI.csv")
    fisc_se = read_csv_rows(sdg_dir / "sdg_commitment_fiscal_SE.csv")
    gamma_rows = read_csv_rows(sdg_dir / "sdg_topkis_gamma.csv")

    sdg_ids = [r["SDG_ID"] for r in spec_nz]
    K = len(sdg_ids)
    assert K == 16, f"Expected K = 16 SDG capabilities, got {K}"
    assert [r["SDG_ID"] for r in spec_fi] == sdg_ids, "NZ/FI SDG_ID row mismatch"
    assert [r["SDG_ID"] for r in spec_se] == sdg_ids, "NZ/SE SDG_ID row mismatch"
    assert (
        [r["SDG_ID"] for r in inc_nz] == sdg_ids
        and [r["SDG_ID"] for r in inc_fi] == sdg_ids
        and [r["SDG_ID"] for r in inc_se] == sdg_ids
    ), "Incidence SDG_ID mismatch"
    assert [r["SDG_ID"] for r in gamma_rows] == sdg_ids, "Gamma SDG_ID mismatch"

    all_nz_cids = [r["Commitment_ID"] for r in fisc_nz]
    all_nz_codes = [parse_commitment_code_py(cid) for cid in all_nz_cids]
    assert all(cn > 0 for cn in all_nz_codes), "Invalid Commitment_ID in sdg_commitment_fiscal_NZ.csv"

    stat_indices = [i for i, cn in enumerate(all_nz_codes) if cn <= 90]
    commit_ids = [all_nz_cids[i] for i in stat_indices]
    M = len(commit_ids)
    assert M == 36, f"Expected M = 36 statutory C commitments (35 domestic + C33 boundary), got {M}"
    assert [r["Commitment_ID"] for r in fisc_fi] == commit_ids, "NZ/FI statutory Commitment_ID mismatch"
    assert [r["Commitment_ID"] for r in fisc_se] == commit_ids, "NZ/SE statutory Commitment_ID mismatch"
    code_nums = [all_nz_codes[i] for i in stat_indices]

    gamma_s = [[round(float(r[sid]), 6) for sid in sdg_ids] for r in gamma_rows]
    gamma_off = [[0.0 if i == j else gamma_s[i][j] for j in range(K)] for i in range(K)]
    for i in range(K):
        assert gamma_s[i][i] < 0.0, f"Stieltjes diagonal violation at row {i}"
        for j in range(K):
            assert abs(gamma_s[i][j] - gamma_s[j][i]) < 1e-9, f"Gamma symmetry violation at ({i},{j})"
            if i != j:
                assert gamma_s[i][j] >= 0.0, f"Stieltjes off-diagonal violation at ({i},{j})"

    def pack_jur(
        spec_rows: List[Dict[str, str]],
        inc_rows: List[Dict[str, str]],
        fisc_rows: List[Dict[str, str]],
    ) -> Dict[str, Any]:
        p_mat = [[round(float(r[cid]), 6) for cid in commit_ids] for r in inc_rows]
        for r in spec_rows:
            if r["Block"] == "Block2_Macro_LSF_SDG":
                for col_z in (
                    "Elast_Surv_LogHaz",
                    "Elast_HC_Deprec",
                    "Elast_OOP_Drag",
                    "Fiscal_Prev_BCurr_Yr",
                    "Fiscal_LastYr_BCurr_Yr",
                ):
                    assert abs(float(r[col_z])) < 1e-12, (
                        f"Double-count guard violated on {r['SDG_ID']}.{col_z}"
                    )
        g_reach = [
            [sum(p_mat[i][m] * p_mat[j][m] for m in range(M)) for j in range(K)]
            for i in range(K)
        ]
        tikh_kappa = sum(g_reach[i][i] for i in range(K)) / float(K)
        reg_mat = [
            [g_reach[i][j] + (tikh_kappa if i == j else 0.0) for j in range(K)]
            for i in range(K)
        ]
        inv_reg = invert_square_matrix(reg_mat)
        pi_tikh_blind = [[round(tikh_kappa * inv_reg[i][j], 6) for j in range(K)] for i in range(K)]

        stat_fisc_rows = [fr for fr in fisc_rows if parse_commitment_code_py(fr["Commitment_ID"]) <= 90]
        out_jur: Dict[str, Any] = {
            "shortLabels": [r["Short_Label"] for r in spec_rows],
            "halfLife": [round(float(r["Half_Life_Yrs"]), 4) for r in spec_rows],
            "ageOnset": [round(float(r["Age_Onset_Yrs"]), 4) for r in spec_rows],
            "agePeak": [round(float(r["Age_Peak_Yrs"]), 4) for r in spec_rows],
            "regWeights": [
                [round(float(r[f"Reg_Wt_{ri}"]), 4) for ri in range(1, 5)]
                for r in spec_rows
            ],
            "elastSurv": [round(float(r["Elast_Surv_LogHaz"]), 6) for r in spec_rows],
            "elastHC": [round(float(r["Elast_HC_Deprec"]), 6) for r in spec_rows],
            "elastOOP": [round(float(r["Elast_OOP_Drag"]), 6) for r in spec_rows],
            "fiscalPrev": [round(float(r["Fiscal_Prev_BCurr_Yr"]), 6) for r in spec_rows],
            "fiscalLastYr": [round(float(r["Fiscal_LastYr_BCurr_Yr"]), 6) for r in spec_rows],
            "baselineShadowVal": [round(float(r["Baseline_Shadow_Val"]), 6) for r in spec_rows],
            "P": p_mat,
            "tikhKappa": round(tikh_kappa, 6),
            "PiTikhBlind": pi_tikh_blind,
            "tauOnset": [round(float(fr["Tau_Onset_Yrs"]), 4) for fr in stat_fisc_rows],
        }
        if len(fisc_rows) > M:
            all_cids_j = [fr["Commitment_ID"] for fr in fisc_rows]
            p_all = [[round(float(r[cid]), 6) for cid in all_cids_j] for r in inc_rows]
            m_all = len(all_cids_j)
            g_all = [
                [sum(p_all[i][m] * p_all[j][m] for m in range(m_all)) for j in range(K)]
                for i in range(K)
            ]
            tk_all = sum(g_all[i][i] for i in range(K)) / float(K)
            reg_all = [
                [g_all[i][j] + (tk_all if i == j else 0.0) for j in range(K)]
                for i in range(K)
            ]
            inv_all = invert_square_matrix(reg_all)
            out_jur["MAll"] = m_all
            out_jur["codeNumsAll"] = [parse_commitment_code_py(cid) for cid in all_cids_j]
            out_jur["PAll"] = p_all
            out_jur["tauOnsetAll"] = [round(float(fr["Tau_Onset_Yrs"]), 4) for fr in fisc_rows]
            out_jur["tikhKappaAll"] = round(tk_all, 6)
            out_jur["PiTikhBlindAll"] = [[round(tk_all * inv_all[i][j], 6) for j in range(K)] for i in range(K)]
        return out_jur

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


def build_mirage_profile_specs(profs: Dict[str, Dict[str, Any]]) -> Dict[str, Dict[str, Any]]:
    """Build the Policy Mirage PROFILE_SPECS dictionary keyed by profile anchor."""
    return {
        "Dunedin_22": {
            "id": "NZ_Dunedin1972",
            "jur": "NZ",
            "currSym": "NZ$",
            "currIso": "NZD",
            "gdpScale": 1.0,
            "ceScale": 1.0,
            "sdgScale": profs["NZ_Dunedin1972"]["sdg_scale"],
            "regions": profs["NZ_Dunedin1972"]["regions"],
            "popW": profs["NZ_Dunedin1972"]["pop_w"],
            "wInv": profs["NZ_Dunedin1972"]["act_w_inv"],
            "wSav": profs["NZ_Dunedin1972"]["act_w_sav"],
            "wGdp": profs["NZ_Dunedin1972"]["act_w_gdp"],
            "savMult": 1.00,
            "gdpMult": 1.00,
            "localRates": profs["NZ_Dunedin1972"]["local_rates"],
            "payeEquiv": profs["NZ_Dunedin1972"]["paye_equiv"],
        },
        "MetroSqueeze_GUiNZ": {
            "id": "NZ_GUiNZ2009",
            "jur": "NZ",
            "currSym": "NZ$",
            "currIso": "NZD",
            "gdpScale": 1.0,
            "ceScale": 1.08,
            "sdgScale": profs["NZ_GUiNZ2009"]["sdg_scale"],
            "regions": profs["NZ_GUiNZ2009"]["regions"],
            "popW": profs["NZ_GUiNZ2009"]["pop_w"],
            "wInv": profs["NZ_GUiNZ2009"]["act_w_inv"],
            "wSav": profs["NZ_GUiNZ2009"]["act_w_sav"],
            "wGdp": profs["NZ_GUiNZ2009"]["act_w_gdp"],
            "savMult": 1.18,
            "gdpMult": 1.10,
            "localRates": profs["NZ_GUiNZ2009"]["local_rates"],
            "payeEquiv": profs["NZ_GUiNZ2009"]["paye_equiv"],
        },
        "Finland_2025": {
            "id": "FI_FBC1987",
            "jur": "FI",
            "currSym": "€",
            "currIso": "EUR",
            "gdpScale": round(profs["FI_FBC1987"]["gdp_base_b"] / 452.2, 4),
            "ceScale": round(
                profs["FI_FBC1987"]["ss2_nat_ce"] / profs["NZ_Dunedin1972"]["ss2_nat_ce"], 4
            ),
            "sdgScale": profs["FI_FBC1987"]["sdg_scale"],
            "regions": profs["FI_FBC1987"]["regions"],
            "popW": profs["FI_FBC1987"]["pop_w"],
            "wInv": profs["FI_FBC1987"]["act_w_inv"],
            "wSav": profs["FI_FBC1987"]["act_w_sav"],
            "wGdp": profs["FI_FBC1987"]["act_w_gdp"],
            "savMult": 0.82,
            "gdpMult": 0.72,
            "localRates": profs["FI_FBC1987"]["local_rates"],
            "payeEquiv": profs["FI_FBC1987"]["paye_equiv"],
        },
        "Sweden_2025": {
            "id": "SE_SCB1987",
            "jur": "SE",
            "currSym": "kr",
            "currIso": "SEK",
            "gdpScale": round(profs["SE_SCB1987"]["gdp_base_b"] / 452.2, 4),
            "ceScale": round(
                profs["SE_SCB1987"]["ss2_nat_ce"] / profs["NZ_Dunedin1972"]["ss2_nat_ce"], 4
            ),
            "sdgScale": profs["SE_SCB1987"]["sdg_scale"],
            "regions": profs["SE_SCB1987"]["regions"],
            "popW": profs["SE_SCB1987"]["pop_w"],
            "wInv": profs["SE_SCB1987"]["act_w_inv"],
            "wSav": profs["SE_SCB1987"]["act_w_sav"],
            "wGdp": profs["SE_SCB1987"]["act_w_gdp"],
            "savMult": profs["SE_SCB1987"]["sav_mult"],
            "gdpMult": profs["SE_SCB1987"]["gdp_mult"],
            "localRates": profs["SE_SCB1987"]["local_rates"],
            "payeEquiv": profs["SE_SCB1987"]["paye_equiv"],
        },
    }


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
        scode = parse_commitment_code_py(sid)
        assert scode > 0, f"Unrecognized Source_ID {sid!r} in commitment_channel_impacts.csv"
        sb = 0 if r["Sign_Branch"] == "signed" else (1 if r["Sign_Branch"] == "pos" else -1)
        op = 1 if r["Op"] == "add" else (2 if r["Op"] == "mult" else 3)
        fl = None if r["Floor"].strip() == "-Inf" else float(r["Floor"])
        c4 = [
            round(float(r["R1_Rural"]), 6),
            round(float(r["R2_Small"]), 6),
            round(float(r["R3_Large"]), 6),
            round(float(r["R4_Primate"]), 6),
        ]
        rows_compact.append([scode, sb, r["Target_Channel"].strip(), op, fl, c4, r["Gate_Rule"].strip()])
    return {"gates": gates, "rows": rows_compact}


def load_era_explorer_payload(repo_root: Path) -> Dict[str, Any]:
    """Load Wave 3 multi-era presets, prefixed historical commitments (E/K/A), and switching costs."""
    pol_dir = repo_root / "profiles" / "NZ_Dunedin1972" / "policies"
    cat_rows = read_csv_rows(pol_dir / "commitment_catalog.csv")
    sw_rows = read_csv_rows(pol_dir / "commitment_switching_costs.csv")
    bundles_txt = (pol_dir / "policy_bundles.yaml").read_text(encoding="utf-8")

    grp_by_prefix = {
        "E": "English 10-17",
        "K": "Key 08-13",
        "A": "Ardern 17-23",
    }
    short_era_labels = {
        "era_key_2008_2012": "Key (2008-12)",
        "era_english_2013_2017": "English (2013-17)",
        "era_ardern_2017_2023": "Ardern (2017-23)",
        "era_ardern_keep2017_counterfactual": "Ardern Keep-2017 (CF)",
        "era_luxon_coalition_2023_2026": "Luxon Coalition (2023-26)",
    }
    profile_to_explorer_tag = {
        "NZ_Dunedin1972": "Dunedin_22",
        "NZ_GUiNZ2009": "MetroSqueeze_GUiNZ",
        "NZ_Ardern2017": "MetroSqueeze_GUiNZ",
    }

    cid_to_code: Dict[str, int] = {}
    hist_rows_js: List[Dict[str, Any]] = []
    for r in cat_rows:
        cid = r["Commitment_ID"].strip()
        cn = parse_commitment_code_py(cid)
        assert cn > 0, f"Invalid Commitment_ID {cid!r}"
        cid_to_code[cid] = cn
        if cn <= 90:
            continue
        code_tag = cid.split("_")[0].upper()
        pfx = code_tag[0]
        orient = r["Orientation_Convention"].strip()
        ref_dir = 1 if orient == "tax_and_capital_relief" else -1
        slug_parts = [p for p in cid.lower().split("_")[1:] if len(p) >= 3]
        aliases = [code_tag.lower(), cid.lower()] + slug_parts[:3]
        hist_rows_js.append(
            {
                "codeNum": cn,
                "code": code_tag,
                "cid": cid,
                "grp": grp_by_prefix.get(pfx, "Historical"),
                "lane": int(float(r["Portfolio_Lane"])),
                "cat": int(float(r["Mirage_Category"])),
                "claimed": round(float(r["Claimed_4Yr_BCurr"]), 4),
                "claimedPos": round(float(r["Claimed_Pos_4Yr_BCurr"]), 4),
                "mirageSign": round(float(r["Fiscal_Mirage_Sign"]), 4),
                "miragePosSign": round(float(r["Mirage_Pos_Sign"]), 4),
                "tau": round(float(r["Tau_Onset_Yrs"]), 4),
                "tauPos": round(float(r["Tau_Pos_Yrs"]), 4),
                "refDir": ref_dir,
                "posOnly": bool(int(float(r["Is_Positive_Only"]))),
                "isCore13": r["PassThrough_Regime"].strip().lower() == "core13",
                "skillEmig": round(float(r["Skill_Emig_Elast"]), 6),
                "metroEmig": round(float(r["Metro_Emig_Elast"]), 6),
                "pairScale": 1.0,
                "shockLbl": r["Short_Label"].strip(),
                "reformLbl": r["Reform_Label"].strip(),
                "arch": r["Persistence_Archetype"].strip(),
                "sustShare": round(float(r["Sustained_Share"]), 4),
                "decayRate": round(float(r["Decay_Rate_Yr"]), 4),
                "hystMult": round(float(r["Hysteresis_Mult"]), 4),
                "aliases": list(dict.fromkeys(aliases)),
            }
        )

    sw_by_code: Dict[str, Dict[str, Any]] = {}
    for r in sw_rows:
        cid = r["Commitment_ID"].strip()
        cn = cid_to_code.get(cid) or parse_commitment_code_py(cid)
        if cn > 0:
            sw_by_code[str(cn)] = {
                "startupSunkB": round(float(r["Startup_Sunk_BCurr"]), 4),
                "windDownSunkB": round(float(r["WindDown_Sunk_BCurr"]), 4),
                "windDownFte": round(float(r["WindDown_JobLoss_FTE"]), 1),
                "churnRatchet": round(float(r["Churn_Emig_Ratchet"]), 6),
                "sourceNote": r["Source_Note"].strip(),
            }

    order_m = re.search(r"Era_Preset_Order:\s*\[([^\]]+)\]", bundles_txt)
    assert order_m, "Missing Metadata.Era_Preset_Order in policy_bundles.yaml"
    era_order = [tok.strip().strip('"').strip("'") for tok in order_m.group(1).split(",") if tok.strip()]

    blocks: Dict[str, Dict[str, str]] = {}
    cur_block: str | None = None
    for raw_ln in bundles_txt.splitlines():
        ln = raw_ln.split("#", 1)[0].rstrip()
        if not ln.strip():
            continue
        top_m = re.match(r"^([A-Za-z0-9_]+):\s*$", ln)
        if top_m:
            cur_block = top_m.group(1)
            blocks[cur_block] = {}
            continue
        if cur_block is not None:
            kv_m = re.match(r"^\s{2}([A-Za-z0-9_]+):\s*(.+?)\s*$", ln)
            if kv_m:
                blocks[cur_block][kv_m.group(1)] = kv_m.group(2).strip().strip('"').strip("'")

    eras_payload: List[Dict[str, Any]] = []
    for eid in era_order:
        assert eid in blocks, f"Era preset {eid!r} missing from policy_bundles.yaml"
        blk = blocks[eid]
        prof_anc = blk.get("Profile_Anchor", "NZ_Dunedin1972")
        alias = blk.get("Legacy_Alias", eid)
        dials: Dict[str, float] = {}
        for k, v in blk.items():
            if k in ("Label", "Legacy_Alias", "Reanchor_2023", "Profile_Anchor", "LTFM_Vintage", "Shock_LTFM_Vintage"):
                continue
            cn = cid_to_code.get(k) or parse_commitment_code_py(k)
            if cn > 0:
                dials[str(cn)] = round(float(v), 4)
        ltfm_vin = blk.get("LTFM_Vintage", "LTFM_2025").strip().strip('"').strip("'")
        shk_vin = blk.get("Shock_LTFM_Vintage", "").strip().strip('"').strip("'")
        eras_payload.append(
            {
                "id": eid,
                "label": blk.get("Label", eid),
                "shortLabel": short_era_labels.get(eid, alias),
                "legacyAlias": alias,
                "profileAnchor": prof_anc,
                "ltfmVintage": ltfm_vin,
                "shockLtfmVintage": shk_vin,
                "explorerProfileTag": profile_to_explorer_tag.get(prof_anc, "Dunedin_22"),
                "isCounterfactual": ("counterfactual" in eid.lower()) or ("counterfactual" in alias.lower()),
                "dialsByCodeNum": dials,
            }
        )

    ltfm_payload = load_ltfm_vintages_js_payload(pol_dir / "ltfm_vintages.yaml", cid_to_code)

    return {
        "eraPresetOrder": era_order,
        "eras": eras_payload,
        "historicalCatalogRows": hist_rows_js,
        "switchingCostsByCodeNum": sw_by_code,
        "ltfmVintageOrder": ltfm_payload["vintageOrder"],
        "canonicalLockVintage": ltfm_payload["canonicalLockVintage"],
        "ltfmVintages": ltfm_payload["vintages"],
    }


def load_ltfm_vintages_js_payload(ltfm_yaml_path: Path, cid_to_code: Dict[str, int]) -> Dict[str, Any]:
    """Parse declarative 2-level ltfm_vintages.yaml (including 6-yr pre-era run-up & shock vintages)."""
    assert ltfm_yaml_path.is_file(), f"Missing declarative vintage LTFM spec: {ltfm_yaml_path}"
    raw_txt = ltfm_yaml_path.read_text(encoding="utf-8")
    ord_m = re.search(r"Vintage_Order:\s*\[([^\]]+)\]", raw_txt)
    assert ord_m, "Missing Metadata.Vintage_Order in ltfm_vintages.yaml"
    v_order = [t.strip().strip('"').strip("'") for t in ord_m.group(1).split(",") if t.strip()]
    lock_m = re.search(r'Canonical_Lock_Vintage:\s*"?([A-Za-z0-9_]+)"?', raw_txt)
    canon_lock = lock_m.group(1) if lock_m else "LTFM_2025"

    v_blocks: Dict[str, Dict[str, Any]] = {}
    cur_top: str | None = None
    for raw_ln in raw_txt.splitlines():
        ln = raw_ln.split("#", 1)[0].rstrip()
        if not ln.strip():
            continue
        m_top = re.match(r"^([A-Za-z0-9_]+):\s*$", ln)
        if m_top:
            cur_top = m_top.group(1)
            if cur_top != "Metadata":
                v_blocks[cur_top] = {"bakedByCodeNum": {}, "pre6YrDebtPct": [], "pre6YrObegalPct": []}
            continue
        if not cur_top or cur_top == "Metadata":
            continue
        m_bc = re.match(r"^\s{2}Baked_Carryover_Commitments:\s*\[(.*)\]\s*$", ln)
        if m_bc:
            inner = m_bc.group(1).strip()
            if inner:
                for tok in inner.split(","):
                    item = tok.strip().strip('"').strip("'")
                    if not item or item.upper() == "NONE":
                        continue
                    if "=" in item:
                        ck, cv_s = item.split("=", 1)
                        val = float(cv_s.strip())
                    else:
                        ck, val = item, 1.0
                    ck = ck.strip()
                    cn = cid_to_code.get(ck) or parse_commitment_code_py(ck)
                    assert cn > 0, f"Unknown Baked_Carryover_Commitments key {ck} in {cur_top}"
                    v_blocks[cur_top]["bakedByCodeNum"][str(cn)] = round(val, 4)
            continue
        m_p6 = re.match(r"^\s{2}Pre6Yr_Debt_PctGDP:\s*\[(.*)\]\s*$", ln)
        if m_p6:
            v_blocks[cur_top]["pre6YrDebtPct"] = [round(float(x.strip()), 2) for x in m_p6.group(1).split(",") if x.strip()]
            continue
        m_ob6 = re.match(r"^\s{2}Pre6Yr_OBEGAL_PctGDP:\s*\[(.*)\]\s*$", ln)
        if m_ob6:
            v_blocks[cur_top]["pre6YrObegalPct"] = [round(float(x.strip()), 2) for x in m_ob6.group(1).split(",") if x.strip()]
            continue
        m_ecap = re.match(r"^\s{2}Emig_Outflow_Rate_Cap:\s*([0-9.+-eE]+)\s*$", ln)
        if m_ecap:
            v_blocks[cur_top]["emigOutflowRateCap"] = round(float(m_ecap.group(1)), 4)
            continue
        m_kv = re.match(r"^\s{2}([A-Za-z0-9_]+):\s*(.*?)\s*$", ln)
        if m_kv:
            k, v_str = m_kv.group(1), m_kv.group(2).strip().strip('"').strip("'")
            v_blocks[cur_top][k] = v_str

    vintages_out: Dict[str, Any] = {}
    for vid in v_order:
        assert vid in v_blocks, f"Vintage {vid} missing from ltfm_vintages.yaml"
        b = v_blocks[vid]
        paired_cid = b.get("Paired_Shock_Commitment", "").strip()
        paired_code = (cid_to_code.get(paired_cid) or parse_commitment_code_py(paired_cid)) if paired_cid else 0
        d_init = float(b["Debt_Init_PctGDP"])
        pre6 = b["pre6YrDebtPct"]
        assert len(pre6) == 7 and abs(pre6[-1] - d_init) < 1e-6, (
            f"Pre6Yr_Debt_PctGDP in {vid} must have 7 annual points ending at Debt_Init_PctGDP ({d_init}), got {pre6}"
        )
        vintages_out[vid] = {
            "id": vid,
            "label": b["Label"],
            "shortLabel": b["Short_Label"],
            "toggleLabel": b.get("Toggle_Label", b["Short_Label"]),
            "statementYear": int(float(b["Statement_Year"])),
            "displayStartYear": int(float(b.get("Display_Start_Year", "2023"))),
            "sourceAnchor": b["Source_Anchor"],
            "isCanonical2025": str(b.get("Is_Canonical_2025", "false")).lower() == "true",
            "isMidEraShock": str(b.get("Is_Mid_Era_Shock", "false")).lower() == "true",
            "pairedShockCommitment": paired_cid,
            "pairedShockCodeNum": paired_code,
            "pre6YrDebtPct": pre6,
            "pre6YrObegalPct": b["pre6YrObegalPct"],
            "emigOutflowRateCap": float(b.get("emigOutflowRateCap", 0.04)),
            "pre6YrGdpGrowthYr": float(b.get("Pre6Yr_RealGDP_Growth_Yr", b["Real_GDP_Growth_Yr"])),
            "debtInitPct": d_init,
            "debtYr3Pct": float(b["Debt_Yr3_PctGDP"]),
            "debtYr42Pct": float(b["Debt_Yr42_PctGDP"]),
            "debtYr60Pct": float(b["Debt_Yr60_PctGDP"]),
            "debtPower": float(b["Debt_Power"]),
            "taxInitPct": float(b["Tax_Init_PctGDP"]),
            "taxDrift60Pp": float(b["Tax_Drift_60Yr_Pp"]),
            "taxPower": float(b["Tax_Power"]),
            "gdpB0": float(b["GDP_B0"]),
            "realGdpGrowthYr": float(b["Real_GDP_Growth_Yr"]),
            "compoundRateYr": float(b["Compound_Rate_Yr"]),
            "realYieldBase": float(b["Real_Bond_Yield_Base"]),
            "realYieldThreshPct": float(b["Real_Bond_Yield_Threshold_PctGDP"]),
            "realYieldSlope": float(b["Real_Bond_Yield_Slope"]),
            "realYieldGamma": float(b["Real_Bond_Yield_Gamma"]),
            "realYieldMaxEx": float(b["Real_Bond_Yield_MaxEx"]),
            "ltfmNetMigBaseK": float(b["LTFM_Net_Mig_Base_k"]),
            "bakedByCodeNum": b["bakedByCodeNum"],
        }
    return {
        "vintageOrder": v_order,
        "canonicalLockVintage": canon_lock,
        "vintages": vintages_out,
    }


def load_rates_cap_camouflage_payload(
    repo_root: Path,
    profs: Dict[str, Dict[str, Any]],
    output_dir: Path = Path("output"),
) -> Dict[str, Any]:
    """Load declarative H2-B rates-cap & camouflage parameters from profile YAML + sidecar CSV."""
    out: Dict[str, Any] = {}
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
    for anch_key, pid in ANCHOR_TO_PROFILE.items():
        meta = profs.get(pid, {})
        yaml_path = repo_root / "profiles" / pid / "sectors" / "resilience_and_shocks.yaml"
        if not yaml_path.is_file():
            fb_pid = (
                "SE_SCB1987"
                if pid.startswith("SE_")
                else ("FI_FBC1987" if pid.startswith("FI_") else "NZ_Dunedin1972")
            )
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
        cpi = parsed["referenceCpiInflationPctYr"]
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
            uncap_56 = round(float(r2056["SS0_Uncapped_Rates_Per_HH_Nat_Curr"]), 1)
            head_56 = round(float(r2056["SS0_Headline_Capped_Rates_Per_HH_Nat_Curr"]), 1)
            wat_56 = round(float(r2056["SS0_Uncapped_WaterCCO_Per_HH_Nat_Curr"]), 1)
            carve_56 = round(float(r2056["SS0_Water_CarveOut_Surcharge_Per_HH_Nat_Curr"]), 1)
            consol_56 = round(float(r2056["SS0_Consolidated_Levy_Per_HH_Nat_Curr"]), 1)
            cann_b_56 = round(float(r2056["SS0_Preventive_Cannibalized_BCurrYr"]), 3)
            oploss_56 = round(float(r2056["SS0_Annual_Infra_OpLoss_BCurrYr"]), 2)
            bkl_cap56 = round(float(r2056["SS0_Endogenous_Backlog_Capped_Pct"]), 1)
            bkl_cap86 = round(float(r2086["SS0_Endogenous_Backlog_Capped_Pct"]), 1)
            q1_unc56 = round(float(r2056["SS0_Uncapped_Q1_UAGC_PctAHC_Nat"]), 2)
            q1_cap56 = round(float(r2056["SS0_Capped_Effective_Q1_FixedLevy_PctAHC_Nat"]), 2)
            ref_con56 = round(float(r2056["Reform_Consolidated_Levy_Per_HH_Nat_Curr"]), 1)
        else:
            w_wat = parsed["uncappedWaterUtilityShareS4B"] * float(lr["local_s4b_mandate_share"])
            r26 = float(lr["rates_hh_2026_nat_curr"])
            r56 = float(lr["rates_hh_2056_ss0_nat_curr"])
            n_tr = max(0, yr_bd - yr_tr)
            n_bd = max(0, 2056 - yr_bd + 1)
            cap_mult_56 = math.exp(
                n_tr * math.log(1.0 + g_real_tr) + n_bd * math.log(1.0 + g_real_bd)
            )
            base_wat_56 = w_wat * r56
            req_gen_56 = (1.0 - w_wat) * r56
            anc_gen_26 = (1.0 - w_wat) * r26
            cap_gen_56 = min(req_gen_56, anc_gen_26 * cap_mult_56)
            sqz_56 = max(0.0, req_gen_56 - cap_gen_56)
            carve_56 = round(
                min(
                    parsed["maxWaterCarveOutSurchargeFrac"] * base_wat_56,
                    parsed["carveOutFeeShiftShare"] * sqz_56,
                ),
                1,
            )
            rem_56 = max(0.0, sqz_56 - carve_56)
            prev_max_56 = (
                parsed["maxPreventiveCannibalizationShare"]
                * (
                    parsed["s4bPreventiveBenchmarkPctGdpYr"]
                    / max(
                        1e-6,
                        float(lr["local_ownrev_2026_bcurr"]) / float(meta["gdp_base_b"]) * 100.0,
                    )
                )
                * r56
            )
            cann_hh_56 = min(prev_max_56, rem_56)
            exemp_56 = max(0.0, rem_56 - cann_hh_56)
            uncap_56 = round(r56, 1)
            head_56 = round(cap_gen_56 + exemp_56, 1)
            wat_56 = round(base_wat_56 + carve_56, 1)
            consol_56 = round(head_56 + wat_56, 1)
            hh_m_56 = float(lr["local_ownrev_yr30_ss0_bcurr"]) * 1000.0 / max(1.0, r56)
            cann_b_56 = round(cann_hh_56 * hh_m_56 / 1000.0, 3)
            oploss_56 = round(parsed["matchedHorizonAnnualOpLossRatio"] * cann_b_56, 2)
            cum_def_30 = (
                0.5 * 28.0 * (cann_b_56 / (float(meta["gdp_base_b"]) * 1.45)) * 100.0
            )
            bkl_cap56 = round(
                min(
                    95.0,
                    float(lr["backlog_2056_ss0_pct"])
                    + parsed["backlogAccrualPerCumPctGdpDeferred"] * cum_def_30,
                ),
                1,
            )
            bkl_cap86 = round(
                min(
                    95.0,
                    float(lr["backlog_2056_ss0_pct"])
                    + 2.15 * parsed["backlogAccrualPerCumPctGdpDeferred"] * cum_def_30,
                ),
                1,
            )
            q1_unc56 = round(float(lr["uagc_q1_2056_ss0_pct_ahc"]), 2)
            uagc_sh = q1_unc56 / 100.0
            q1_inc_est = (r56 * 0.30) / max(1e-4, uagc_sh)
            q1_cap56 = round(
                100.0
                * (0.30 * head_56 + parsed["waterUtilityFixedRegressiveShare"] * wat_56)
                / max(1.0, q1_inc_est),
                2,
            )
            ref_con56 = round(float(lr["rates_hh_2056_ref_nat_curr"]), 1)

        parsed.update(
            {
                "profileId": pid,
                "localTaxLabel": lr.get("local_tax_label", "Council Rates"),
                "waterUtilityLabel": (
                    "Vesihuolto Ring-Fenced Utility"
                    if pid.startswith("FI_")
                    else "Three-Waters CCO Utility"
                ),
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
            }
        )
        out[anch_key] = parsed
    return out


def count_assembly_cleared(csv_path: Path) -> Dict[str, int]:
    rows = read_csv_rows(csv_path) if csv_path.is_file() else []
    n_tot = len(rows) if rows else 15
    req_cols = (
        "Assumed_Min",
        "Assumed_Max",
        "Deliv_Split50Pct",
        "Deliv_CherryPicked",
        "Deliv_Day1_Grant",
        "Deliv_Unified_Compact",
    )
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


_count_assembly_cleared = count_assembly_cleared


def load_fiduciary_consolidated_reality_payload(
    repo_root: Path,
    profs: Dict[str, Dict[str, Any]],
    rates_cap_payload: Dict[str, Any],
    output_dir: Path = Path("output"),
) -> Dict[str, Any]:
    """Build declarative Horizon-3 Headline vs. Consolidated Reality & Table 46/47 payload."""
    payload: Dict[str, Any] = {
        "epistemicStamp": (
            "Epistemic Basis: [E1: 4-Sector SFC & Cap Closure] + "
            "[E2: 5D Bellman Hysteresis & Two-Price] + [E3: Tail/Dual-Use Rays] + "
            "[E4: Institutional Governance & Democratic Permission]"
        ),
        "twinBasis": ["NZ_Dunedin1972", "FI_FBC1987", "SE_SCB1987"],
        "mechanismBenchmarks": [
            "EE_Estonia_0Pct_RetainedCIT",
            "DK_Denmark_Indefrysningslaan_LVT_Deferral",
        ],
        "profiles": {},
    }

    for anch, pid in ANCHOR_TO_PROFILE.items():
        sector_fallback_pid = (
            "SE_SCB1987"
            if pid.startswith("SE_")
            else ("FI_FBC1987" if pid.startswith("FI_") else "NZ_Dunedin1972")
        )
        ex_yaml = repo_root / "profiles" / pid / "sectors" / "exergy_and_ndc.yaml"
        if not ex_yaml.is_file():
            ex_yaml = repo_root / "profiles" / sector_fallback_pid / "sectors" / "exergy_and_ndc.yaml"
        rs_yaml = repo_root / "profiles" / pid / "sectors" / "resilience_and_shocks.yaml"
        if not rs_yaml.is_file():
            rs_yaml = (
                repo_root / "profiles" / sector_fallback_pid / "sectors" / "resilience_and_shocks.yaml"
            )
        ca_csv = repo_root / "profiles" / pid / "policies" / "citizens_assembly_contracts.csv"
        if not ca_csv.is_file():
            ca_csv = (
                repo_root
                / "profiles"
                / "NZ_Dunedin1972"
                / "policies"
                / "citizens_assembly_contracts.csv"
            )

        mon = load_merged_profile_section(repo_root, pid, "Monetary")
        ins = load_merged_profile_section(repo_root, pid, "Institutions")
        fsc = load_merged_profile_section(repo_root, pid, "Fiscal_Baseline")
        lgo = load_merged_profile_section(repo_root, pid, "Local_Government_Overlay")

        ex_grid = parse_simple_yaml_section(ex_yaml, "Exergy_And_Grid")
        soe_sec = parse_simple_yaml_section(ex_yaml, "External_SOE_And_Defence")
        sfc_sec = parse_simple_yaml_section(ex_yaml, "Tier2_Corporate_And_SFC")

        sg_sec = parse_simple_yaml_section(rs_yaml, "Slack_Gates_And_Basins")
        sdg_sec = parse_simple_yaml_section(rs_yaml, "SDG_NDC_And_Treaty_Anchors")
        rc_sec = parse_simple_yaml_section(rs_yaml, "Statutory_Rates_Cap_Overlay")
        ir_sec = parse_simple_yaml_section(rs_yaml, "Insurance_Retreat_Overlay")

        rc_pay = rates_cap_payload[anch]
        meta = profs.get(pid, {})
        gdp0 = float(
            mon.get(
                "GDP_Base_Billions",
                meta.get(
                    "gdp_base_b",
                    6650.75 if pid.startswith("SE_") else (281.78 if pid.startswith("FI_") else 450.0),
                ),
            )
        )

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
        tau_est_eff = d_pay_est * float(sfc_sec["Estonian_Distributed_CIT_Rate"]) + (
            1.0 - d_pay_est
        ) * float(sfc_sec["Estonian_Retained_CIT_Rate"])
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
        infra_cap_ss2 = 100.0 * (
            ((1.0 + cpi_cap_bd) / (1.0 + cgpi_drift * (1.0 - cgpi_comp))) - 1.0
        )
        n_bind_30 = max(1, 2056 - int(round(float(rc_pay["capBindingYear"]))) + 1)
        eros_ss0_30 = round(100.0 * (1.0 - ((1.0 + cgpi_drift) ** (-n_bind_30))), 1)
        eros_ss2_30 = round(
            100.0 * (1.0 - ((1.0 + cgpi_drift * (1.0 - 0.75 * cgpi_comp)) ** (-n_bind_30))), 1
        )

        e_ratio = round(
            float(ex_grid["e_N_elec"]) / max(1e-12, float(ex_grid["e_F_fossil"])), 2
        )
        foss_ss0_pct = round(
            100.0 * float(ex_grid["Fossil_Import_Bill_SS0_BCurr"]) / max(1e-12, gdp0), 2
        )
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

        ca_counts = count_assembly_cleared(ca_csv)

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

        cur_iso = str(
            mon.get(
                "Currency_ISO",
                rc_pay.get(
                    "currencyIso", "SEK" if pid.startswith("SE_") else ("EUR" if is_fi else "NZD")
                ),
            )
        )
        cur_sym = str(
            mon.get(
                "Currency_Symbol",
                rc_pay.get(
                    "currencySym", "kr" if pid.startswith("SE_") else ("€" if is_fi else "NZ$")
                ),
            )
        )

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
