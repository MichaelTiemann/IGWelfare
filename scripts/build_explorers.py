#!/usr/bin/env python3
"""Deterministic {{INJECT_*}} linker for all three standalone offline IGWelfare HTML5 explorers.

Replaces stateful regex patching with stratified 3-layer assembly:
  Layer 1: scripts/explorers/*.py   -> validated JSON payloads
  Layer 2: web/core/*.js            -> pure, DOM-free mathematical & accounting engines
  Layer 3: web/views/<explorer>/*   -> HTML shell, CSS stylesheet, and thin UX controller
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import re
import sys
from typing import Any, Dict

_REPO_ROOT = Path(__file__).resolve().parent.parent
if str(_REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(_REPO_ROOT))

from scripts.explorers import (  # noqa: E402
    build_clearinghouse_doc_excerpts,
    build_clearinghouse_profiles_payload,
    build_e4_charter_meta_payload,
    build_mirage_profile_specs,
    build_sankey_default_kpis,
    build_sankey_embedded_db,
    extract_sankey_seed_db,
    load_channel_impacts_js_payload,
    load_era_explorer_payload,
    load_fiduciary_consolidated_reality_payload,
    load_observable_profiles,
    load_rates_cap_camouflage_payload,
    load_sdg_dual_ledger_payload,
)

_UNRESOLVED_TOKEN_RE = re.compile(r"\{\{INJECT_[A-Z0-9_]+\}\}")
_JS_COMMENT_RE = re.compile(r"//[^\n]*|/\*[\s\S]*?\*/")
_BANNED_CORE_PATTERNS = (
    (r"\bdocument\s*\.", "DOM document.* reference"),
    (r"\bwindow\s*\.", "Browser window.* reference"),
    (r"\binnerHTML\b", "DOM innerHTML mutation"),
    (r"\bquerySelector(?:All)?\b", "DOM querySelector call"),
    (r"\bgetElementById\b", "DOM getElementById call"),
    (r"\bcreateElement\b", "DOM createElement call"),
    (
        r"<(?:div|span|button|svg|canvas|table|thead|tbody|tr|td|th|path|rect|text|tspan|strong|em|code|br|ul|li|h[1-6]|label|input|select|option)\b",
        "HTML/SVG markup template",
    ),
)

_BANNED_STALE_TOKENS = (
    "+NZD 567.8B",
    "+NZD 661.2B",
    "+24.70% Nat CE",
    "Includes +13.47 pp Topkis Synergy",
    "$`",
    "Simultaneous Package",
)


def strip_js_comments(js_src: str) -> str:
    return _JS_COMMENT_RE.sub("", js_src)


def verify_core_js_purity(core_js_path: Path) -> None:
    """Assert that a Layer 2 web/core/*.js module is strictly DOM-free and markup-free."""
    raw = core_js_path.read_text(encoding="utf-8")
    if "\t" in raw:
        raise ValueError(f"Literal tab character found in {core_js_path}")
    code = strip_js_comments(raw)
    for pat, reason in _BANNED_CORE_PATTERNS:
        m = re.search(pat, code)
        if m:
            line_no = code.count("\n", 0, m.start()) + 1
            raise AssertionError(
                f"Layer 2 purity violation in {core_js_path} (~L{line_no}): {reason} ({m.group(0)!r})"
            )


def inject_template(template_text: str, replacements: Dict[str, str], label: str) -> str:
    """Deterministically substitute {{INJECT_*}} placeholders and verify zero leftovers or tabs."""
    out = template_text
    for token_name, val in replacements.items():
        placeholder = f"{{{{{token_name}}}}}"
        if placeholder not in out:
            raise KeyError(f"[{label}] Expected placeholder {placeholder} not found in template")
        out = out.replace(placeholder, val)

    leftovers = _UNRESOLVED_TOKEN_RE.findall(out)
    if leftovers:
        raise ValueError(f"[{label}] Unresolved {{INJECT_*}} placeholders remain: {leftovers}")
    if "\t" in out:
        raise ValueError(f"[{label}] Assembled HTML contains literal tab character(s)")
    return out


def verify_sankey_html_contracts(html_text: str) -> None:
    for tok in _BANNED_STALE_TOKENS:
        if tok in html_text:
            raise AssertionError(f"Banned stale token {tok!r} present in assembled Sankey HTML")

    required = (
        "sankey-embedded-db",
        "IGW_SANKEY_CORE",
        "T0_Pop_Pct",
        "T2009_Pop_Pct",
        "Delta_SS0_vs_T2009",
        'id="btnPhaseT2009"',
        '"t2009Title"',
        "getOrBuildPanelEntry(",
        "invalidateSankeyCache(",
        "invalidateSankeyCache()",
        "phiRetainSlider",
        "kaupapaDrawer",
        "btnKaupapaGuide",
        "topGateHdrs",
        "regionalRetention",
        "col3-bento-stack",
        "bento-mini-grid",
        "phiModeBadge",
        "isoSheetBentoStrip",
        "phiExtremesLegend",
        "sdgSankeyBtns",
        "activeSdgMode",
        '"profiles_sdg":',
        "sdg-sk-btn",
        "govScopeSankeyBtns",
        "localRatesSankeyStrip",
        "buildCrownOnlyView",
        "localRates",
        'data-prof="SE_SCB1987"',
        '"Stockholm"',
    )
    for req in required:
        if req not in html_text:
            raise AssertionError(f"Required Sankey contract token {req!r} missing from assembled HTML")


def verify_mirage_html_contracts(html_text: str) -> None:
    for tok in _BANNED_STALE_TOKENS:
        if tok in html_text:
            raise AssertionError(f"Banned stale token {tok!r} present in assembled Policy Mirage HTML")

    required = (
        "IGW_MIRAGE_CORE",
        "mirage-profile-specs-data",
        "mirage-channel-impacts-data",
        "mirage-era-catalog-data",
        "mirage-rates-cap-data",
        "mirage-sdg-catalog-data",
        "pmEraExplorerCard",
        "eraSwitchingTelemetryStrip",
        "evaluateSwitchingChain",
        "fg4-consolidated-reality-data",
        "sans-serif",
        'getElementById("trajGuideToggleBtn")',
        'getElementById("trajPlainGuideDrawer")',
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
        "Lens 8: UN SDG & BODE",
        "sdgTelemetryStrip",
        "cumSdgHealthPV25B",
        "sdgTopkisWedgeB",
        "sdgDeltaLE20",
        "blindSpotsAt",
        "PiTikhBlind",
        "sdg-fb-btn",
        "setSdgFeedback",
        "pmCard1",
        "pmCard4",
        "chkPmDcCouple",
        "pmPhiDcNSlider",
        "pmPhiDcSSlider",
        "lane-collapse-btn",
        "btnFocusEnergyLanes",
        "setDcConditionality",
        "Rural_North",
        "Rural_South",
        "yExDc2050",
        "Y_ExDC",
        "localRatesMirageStrip",
        "chkRatesCapCamouflage",
        "RATES_CAP_CAMOUFLAGE_SPEC",
        "setRatesCapCamouflage",
        "payeEquivMirageStrip",
        "paye-arm-btn",
        "badge-mirage",
        'data-view="consolidated"',
        "renderConsolidatedRealityView",
        "M4_OrderB_Integrated_Stewardship",
        "[E4: Institutional Governance & Democratic Permission]",
        'data-prof="Sweden_2025"',
        '"Sweden_2025"',
    )
    for req in required:
        if req not in html_text:
            raise AssertionError(
                f"Required Policy Mirage contract token {req!r} missing from assembled HTML"
            )
    if not re.search(r"const SDG_CATALOG = (\{.*?\});\r?\n", html_text):
        raise AssertionError("Policy Mirage HTML missing single-line const SDG_CATALOG JSON contract")


def verify_clearinghouse_html_contracts(html_text: str) -> None:
    for tok in _BANNED_STALE_TOKENS:
        if tok in html_text:
            raise AssertionError(f"Banned stale token {tok!r} present in assembled Clearinghouse HTML")
    if "Small-Open-Economy Shock Stress-Test (λ)" in html_text:
        raise AssertionError("Clearinghouse Card 3 header contains wrapping (λ)")

    required = (
        "IGW_CLEARINGHOUSE_CORE",
        "clearinghouse-profiles-data",
        "clearinghouse-doc-excerpts",
        "fg4-e4-charter-meta",
        "Document 5.md",
        "sans-serif",
        "repeat(2, minmax(0, 1fr))",
        "function syncPersonaButtonTooltips(",
        "Math.min(100.0, 68.0 + 32.0 * ceRatio)",
        "const posCushion = 1.0 - 0.35",
        "function applyAsmCollapseSet(",
        'getElementById("btnFocusGridAsm")',
        'getElementById("btnAuctionGuide")',
        'id="auctionGuideDrawer"',
        "phiDcNSlider",
        "phiDcSSlider",
        "dcS3DiagStrip",
        "computeChDcWedge",
        "asm-collapse-btn",
        "btnFocusGridAsm",
        "effShockMult",
        "Y_ExDC",
        "canvasShock",
        "canvasOutturn",
        "eraDescStack",
        "computeOutturnSeries(",
        "synergyHaircut",
        "assemblyReadmeCard",
        "bode3Cum60B",
        "43.29",
        "31.72",
        "bode3dLE20",
        "UN SDG &amp; BODE³ Dual Ledger",
        "chkSdgFeedback",
        "syncChProfileAndSdgWeights",
        "Simultaneous A1–A5",
        "docModalBackdrop",
        "openDocReaderModal",
        "chLocalRatesStrip",
        "chPayeEquivStrip",
        "payeEquiv",
        "getMcCohortPool",
        "getMcHomotopySeries",
        'data-prof="SE_SCB1987"',
        '"SE_SCB1987"',
    )
    for req in required:
        if req not in html_text:
            raise AssertionError(
                f"Required Clearinghouse contract token {req!r} missing from assembled HTML"
            )


def verify_zero_stale_anchors(docs_dir: Path) -> None:
    """Verify all three built HTML5 explorers in docs_dir satisfy zero-stale-anchor contracts."""
    verify_sankey_html_contracts((docs_dir / "igwelfare_sankey_explorer.html").read_text(encoding="utf-8"))
    verify_mirage_html_contracts((docs_dir / "igwelfare_policy_mirage_explorer.html").read_text(encoding="utf-8"))
    verify_clearinghouse_html_contracts((docs_dir / "igwelfare_clearinghouse_explorer.html").read_text(encoding="utf-8"))


def build_sankey_explorer_html(
    repo_root: Path,
    profs: Dict[str, Dict[str, Any]],
    output_dir: Path,
    seed_db: Dict[str, Any],
) -> str:
    """Link Layer 1 JSON + Layer 2 sankey_core.js + Layer 3 Sankey view into standalone HTML5."""
    core_js_path = repo_root / "web" / "core" / "sankey_core.js"
    view_dir = repo_root / "web" / "views" / "sankey"
    css_path = view_dir / "sankey.css"
    tpl_path = view_dir / "template.html"
    ui_js_path = view_dir / "sankey_ui.js"

    for p in (core_js_path, css_path, tpl_path, ui_js_path):
        if not p.is_file():
            raise FileNotFoundError(f"Missing Sankey build input: {p}")

    verify_core_js_purity(core_js_path)

    db = build_sankey_embedded_db(seed_db, profs, output_dir)
    kpis = build_sankey_default_kpis(profs)
    db_json_str = json.dumps(db, separators=(",", ":")).replace("</script>", "<\\/script>")

    assembled = inject_template(
        template_text=tpl_path.read_text(encoding="utf-8"),
        replacements={
            "INJECT_CSS_SANKEY": css_path.read_text(encoding="utf-8").rstrip("\n"),
            "INJECT_SANKEY_KPI1_MAIN": kpis["kpi1Main"],
            "INJECT_SANKEY_KPI2_MAIN": kpis["kpi2Main"],
            "INJECT_SANKEY_KPI3_MAIN": kpis["kpi3Main"],
            "INJECT_SANKEY_KPI4_MAIN": kpis["kpi4Main"],
            "INJECT_JSON_SANKEY_DB": db_json_str,
            "INJECT_JS_SANKEY_CORE": core_js_path.read_text(encoding="utf-8").rstrip("\n"),
            "INJECT_JS_SANKEY_UI": ui_js_path.read_text(encoding="utf-8").rstrip("\n"),
        },
        label="igwelfare_sankey_explorer.html",
    )
    verify_sankey_html_contracts(assembled)
    return assembled


def build_mirage_explorer_html(
    repo_root: Path,
    profs: Dict[str, Dict[str, Any]],
    sdg_payload: Dict[str, Any],
    rates_cap_payload: Dict[str, Any],
    output_dir: Path,
) -> str:
    """Link Layer 1 JSON + Layer 2 mirage_core.js + Layer 3 Policy Mirage view into HTML5."""
    core_js_path = repo_root / "web" / "core" / "mirage_core.js"
    view_dir = repo_root / "web" / "views" / "mirage"
    css_path = view_dir / "mirage.css"
    tpl_path = view_dir / "template.html"
    ui_js_path = view_dir / "mirage_ui.js"

    for p in (core_js_path, css_path, tpl_path, ui_js_path):
        if not p.is_file():
            raise FileNotFoundError(f"Missing Policy Mirage build input: {p}")

    verify_core_js_purity(core_js_path)

    prof_specs = build_mirage_profile_specs(profs)
    ch_impacts = load_channel_impacts_js_payload(repo_root)
    era_catalog = load_era_explorer_payload(repo_root)
    cr_payload = load_fiduciary_consolidated_reality_payload(
        repo_root, profs, rates_cap_payload, output_dir
    )

    dump_safe = lambda obj: json.dumps(obj, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")

    assembled = inject_template(
        template_text=tpl_path.read_text(encoding="utf-8"),
        replacements={
            "INJECT_CSS_MIRAGE": css_path.read_text(encoding="utf-8").rstrip("\n"),
            "INJECT_JSON_PM_PROFILE_SPECS": dump_safe(prof_specs),
            "INJECT_JSON_PM_CHANNEL_IMPACTS": dump_safe(ch_impacts),
            "INJECT_JSON_PM_ERA_CATALOG": dump_safe(era_catalog),
            "INJECT_JSON_PM_RATES_CAP": dump_safe(rates_cap_payload),
            "INJECT_JSON_PM_SDG_CATALOG": dump_safe(sdg_payload),
            "INJECT_JSON_PM_CONSOLIDATED_REALITY": dump_safe(cr_payload),
            "INJECT_JS_MIRAGE_CORE": core_js_path.read_text(encoding="utf-8").rstrip("\n"),
            "INJECT_JS_MIRAGE_UI": ui_js_path.read_text(encoding="utf-8").rstrip("\n"),
        },
        label="igwelfare_policy_mirage_explorer.html",
    )
    verify_mirage_html_contracts(assembled)
    return assembled


def build_clearinghouse_explorer_html(
    repo_root: Path,
    docs_dir: Path,
    profs: Dict[str, Dict[str, Any]],
) -> str:
    """Link Layer 1 JSON + Layer 2 clearinghouse_core.js + Layer 3 Clearinghouse view into HTML5."""
    core_js_path = repo_root / "web" / "core" / "clearinghouse_core.js"
    view_dir = repo_root / "web" / "views" / "clearinghouse"
    css_path = view_dir / "clearinghouse.css"
    tpl_path = view_dir / "template.html"
    ui_js_path = view_dir / "clearinghouse_ui.js"

    for p in (core_js_path, css_path, tpl_path, ui_js_path):
        if not p.is_file():
            raise FileNotFoundError(f"Missing Clearinghouse build input: {p}")

    verify_core_js_purity(core_js_path)

    ch_profiles = build_clearinghouse_profiles_payload(profs)
    doc_payload = build_clearinghouse_doc_excerpts(docs_dir)
    e4_meta = build_e4_charter_meta_payload()

    ch_prof_json = (
        json.dumps(ch_profiles, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")
    )
    doc_json = (
        json.dumps(doc_payload, separators=(",", ":"))
        .replace("</script>", "<\\/script>")
        .replace("$`", "$ `")
    )
    e4_json = json.dumps(e4_meta, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")

    assembled = inject_template(
        template_text=tpl_path.read_text(encoding="utf-8"),
        replacements={
            "INJECT_CSS_CLEARINGHOUSE": css_path.read_text(encoding="utf-8").rstrip("\n"),
            "INJECT_CH_PILL_DOC2T": doc_payload["doc2t"]["pillLabel"],
            "INJECT_CH_PILL_DOC2B": doc_payload["doc2b"]["pillLabel"],
            "INJECT_CH_PILL_DOC2C": doc_payload["doc2c"]["pillLabel"],
            "INJECT_CH_PILL_DOC1F": doc_payload["doc1f"]["pillLabel"],
            "INJECT_JSON_CH_PROFILES": ch_prof_json,
            "INJECT_JSON_CH_DOC_EXCERPTS": doc_json,
            "INJECT_JS_CLEARINGHOUSE_CORE": core_js_path.read_text(encoding="utf-8").rstrip("\n"),
            "INJECT_JS_CLEARINGHOUSE_UI": ui_js_path.read_text(encoding="utf-8").rstrip("\n"),
            "INJECT_JSON_CH_E4_CHARTER_META": e4_json,
        },
        label="igwelfare_clearinghouse_explorer.html",
    )
    verify_clearinghouse_html_contracts(assembled)
    return assembled


def _resolve_seed_and_profs(
    docs_dir: Path,
    output_dir: Path,
    profs: Dict[str, Dict[str, Any]] | None = None,
) -> tuple[Dict[str, Any], Dict[str, Dict[str, Any]]]:
    sankey_out = docs_dir / "igwelfare_sankey_explorer.html"
    baseline_seed_html = (
        Path.home()
        / "igw_handoffs"
        / "wave_s1_baseline"
        / "html"
        / "igwelfare_sankey_explorer.html"
    )
    seed_source = sankey_out if sankey_out.is_file() else baseline_seed_html
    seed_db = extract_sankey_seed_db(seed_source)
    resolved_profs = profs if profs is not None else load_observable_profiles(output_dir, seed_db)
    return seed_db, resolved_profs


def build_and_write_sankey(
    repo_root: Path,
    docs_dir: Path,
    output_dir: Path,
    profs: Dict[str, Dict[str, Any]] | None = None,
) -> Path:
    sankey_out = docs_dir / "igwelfare_sankey_explorer.html"
    seed_db, resolved_profs = _resolve_seed_and_profs(docs_dir, output_dir, profs)
    html = build_sankey_explorer_html(repo_root, resolved_profs, output_dir, seed_db)
    sankey_out.write_text(html, encoding="utf-8")
    return sankey_out


def build_and_write_mirage(
    repo_root: Path,
    docs_dir: Path,
    output_dir: Path,
    sdg_dir: Path,
    profs: Dict[str, Dict[str, Any]] | None = None,
) -> Path:
    mirage_out = docs_dir / "igwelfare_policy_mirage_explorer.html"
    _, resolved_profs = _resolve_seed_and_profs(docs_dir, output_dir, profs)
    sdg_payload = load_sdg_dual_ledger_payload(sdg_dir)
    rates_cap_payload = load_rates_cap_camouflage_payload(repo_root, resolved_profs, output_dir)
    html = build_mirage_explorer_html(
        repo_root, resolved_profs, sdg_payload, rates_cap_payload, output_dir
    )
    mirage_out.write_text(html, encoding="utf-8")
    return mirage_out


def build_and_write_clearinghouse(
    repo_root: Path,
    docs_dir: Path,
    output_dir: Path,
    profs: Dict[str, Dict[str, Any]] | None = None,
) -> Path:
    ch_out = docs_dir / "igwelfare_clearinghouse_explorer.html"
    _, resolved_profs = _resolve_seed_and_profs(docs_dir, output_dir, profs)
    html = build_clearinghouse_explorer_html(repo_root, docs_dir, resolved_profs)
    ch_out.write_text(html, encoding="utf-8")
    return ch_out


def build_all_explorers(
    repo_root: Path,
    docs_dir: Path,
    output_dir: Path,
    sdg_dir: Path,
) -> Dict[str, Path]:
    seed_db, profs = _resolve_seed_and_profs(docs_dir, output_dir)
    sdg_payload = load_sdg_dual_ledger_payload(sdg_dir)
    rates_cap_payload = load_rates_cap_camouflage_payload(repo_root, profs, output_dir)

    sk_path = docs_dir / "igwelfare_sankey_explorer.html"
    pm_path = docs_dir / "igwelfare_policy_mirage_explorer.html"
    ch_path = docs_dir / "igwelfare_clearinghouse_explorer.html"

    sk_path.write_text(build_sankey_explorer_html(repo_root, profs, output_dir, seed_db), encoding="utf-8")
    pm_path.write_text(
        build_mirage_explorer_html(repo_root, profs, sdg_payload, rates_cap_payload, output_dir),
        encoding="utf-8",
    )
    ch_path.write_text(build_clearinghouse_explorer_html(repo_root, docs_dir, profs), encoding="utf-8")

    verify_zero_stale_anchors(docs_dir)
    return {"sankey": sk_path, "mirage": pm_path, "clearinghouse": ch_path}


def main() -> None:
    ap = argparse.ArgumentParser(description="Build standalone IGWelfare HTML5 explorers via {{INJECT_*}} linking.")
    ap.add_argument("--docs-dir", type=Path, default=Path("docs"))
    ap.add_argument("--output-dir", type=Path, default=Path("output"))
    ap.add_argument("--sdg-dir", type=Path, default=Path("policies/sdg"))
    ap.add_argument(
        "--only",
        choices=("sankey", "mirage", "clearinghouse", "all"),
        default="all",
        help="Explorer target(s) to assemble via deterministic {{INJECT_*}} linking.",
    )
    args = ap.parse_args()

    if args.only == "all":
        built = build_all_explorers(_REPO_ROOT, args.docs_dir, args.output_dir, args.sdg_dir)
        for p in built.values():
            print(f"Linked {p} ({p.stat().st_size} bytes) via deterministic {{INJECT_*}} assembly.")
        return

    _, profs = _resolve_seed_and_profs(args.docs_dir, args.output_dir)
    if args.only == "sankey":
        p = build_and_write_sankey(_REPO_ROOT, args.docs_dir, args.output_dir, profs)
    elif args.only == "mirage":
        p = build_and_write_mirage(_REPO_ROOT, args.docs_dir, args.output_dir, args.sdg_dir, profs)
    else:
        p = build_and_write_clearinghouse(_REPO_ROOT, args.docs_dir, args.output_dir, profs)
    print(f"Linked {p} ({p.stat().st_size} bytes) via deterministic {{INJECT_*}} assembly.")


if __name__ == "__main__":
    main()
