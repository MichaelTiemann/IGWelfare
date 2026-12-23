"""Layer 1 data builders for the Citizens' Assembly Combinatorial Clearinghouse Explorer."""

from __future__ import annotations

from pathlib import Path
import re
from typing import Any, Dict, List

from .profiles_loader import CANONICAL_PROFILES


DOC_READER_SPECS: List[Dict[str, Any]] = [
    {
        "key": "doc2t",
        "filename": "Document 2T.md",
        "short_doc": "Doc 2T",
        "default_pill": "Doc 2T: Thick Numbers & Topkis",
        "title": "Document 2T — Thick vs. Thin Combinatorial Clearinghouse & 26,901-State Telemetry",
        "theme_badge": "26,901-State Thick Numbers, Topkis Lattice & Homotopy",
        "keywords": [
            "thick",
            "thin",
            "topkis",
            "26,901",
            "26901",
            "homotopy",
            "auction",
            "tâtonnement",
            "tatonnement",
            "clearinghouse",
            "mirage",
            "monte carlo",
            "sdg",
            "bode",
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
            "vickrey",
            "core",
            "auction",
            "mechanism",
            "nash",
            "myerson",
            "satterthwaite",
            "topkis",
            "clearinghouse",
            "supermodular",
            "dreze",
            "drèze",
            "lancaster",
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
            "assembly",
            "assemblies",
            "charter",
            "k01",
            "k15",
            "two-key",
            "plenary",
            "sdg",
            "bode",
            "vickrey",
            "core",
            "tomography",
            "contribution",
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
            "assembly",
            "assemblies",
            "sortition",
            "tiriti",
            "porirua",
            "deliberat",
            "steward",
            "wave",
            "bridg",
            "coalition",
            "part v",
            "persona",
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

        top_indices = sorted(
            [idx_s for _, idx_s in sorted(scored, key=lambda t: (-t[0], t[1]))[:6]]
        )
        if not top_indices and parsed_secs:
            top_indices = list(range(min(4, len(parsed_secs))))

        chosen_sections = []
        sec_nums: List[str] = []
        for idx_s in top_indices:
            _, h, body = parsed_secs[idx_s]
            m_num = re.match(
                r"^(?:Section\s+)?((?:Part\s+[IVX]+|[A-Z]?\d+(?:\.\d+)*))\b", h, flags=re.I
            )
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


def build_clearinghouse_profiles_payload(
    profs: Dict[str, Dict[str, Any]]
) -> Dict[str, Dict[str, Any]]:
    """Build the CH_PROFILES dictionary across all canonical profiles."""
    ch_profiles: Dict[str, Dict[str, Any]] = {}
    base_v = [8.60, 4.10, 2.40, 7.50, 6.20]
    for pid in CANONICAL_PROFILES:
        pm = profs[pid]
        target_solv = pm["ss2_harvest_b_yr"]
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
    return ch_profiles


def build_e4_charter_meta_payload() -> Dict[str, Any]:
    """Build the #fg4-e4-charter-meta JSON payload embedded in the Clearinghouse explorer."""
    return {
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
        "mechanismBenchmarks": [
            "EE_Estonia_0Pct_RetainedCIT",
            "DK_Denmark_Indefrysningslaan_LVT_Deferral",
        ],
        "mandateScorecardTable": "Table 47",
        "sfcFlowOfFundsTable": "Table 46",
    }
