#!/usr/bin/env python3
"""Emit self-contained Wave CR3 context bundle for Leaf Chat CR3:
Consolidated Fiscal Sankey, TaxBase Incidence, HTML5 Explorers & Local Rates Plot.
"""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
OUT_PATH = ROOT / "output" / "wave_cr3_context_report.txt"
OUT_PATH.parent.mkdir(parents=True, exist_ok=True)

TARGET_FILES = [
    "src/ledgers/Compute_Cohort_Incidence_And_TaxBase_Ledger.m",
    "src/ledgers/Compute_Local_Rates_And_Infra_Dividend_Ledger.m",
    "plots/Plot_ChildFiscal_SSankey.m",
    "plots/helpers/getFiscalRibbonNarratives.m",
    "plots/Plot_Dynamic_Surplus_Portfolio_GE.m",
    "scripts/sync_html_explorers.py",
]

SEARCH_DIRS = ["src", "plots", "scripts", "tests"]
PATTERN = re.compile(
    r"(Compute_Cohort_Incidence_And_TaxBase_Ledger|Plot_ChildFiscal_SSankey|"
    r"getFiscalRibbonNarratives|sync_html_explorers|Local_Government_Overlay|"
    r"tau_rates_prop|ebar_UAGC|Compute_Local_Rates_And_Infra_Dividend_Ledger)"
)

lines = []
lines.append("=== WAVE CR3 CONTEXT REPORT (council-rates-dividend) ===")
lines.append(f"Repository Root: {ROOT}")
lines.append("")
lines.append("--- 1. CORE TARGET FILES FOR CR3 (FULL CONTENTS) ---")

for rel in TARGET_FILES:
    fp = ROOT / rel
    lines.append("")
    if fp.exists():
        txt = fp.read_text(encoding="utf-8")
        n_ln = len(txt.splitlines())
        lines.append(f">>> FILE: {rel} ({n_ln} lines) <<<")
        lines.append(txt)
    else:
        lines.append(f">>> FILE MISSING: {rel} <<<")

lines.append("")
lines.append("--- 2. REPOSITORY-WIDE CALLER & REFERENCE INVENTORY FOR CR3 ---")
for dname in SEARCH_DIRS:
    dpath = ROOT / dname
    if not dpath.exists():
        continue
    for fp in sorted(dpath.rglob("*")):
        if not fp.is_file() or fp.suffix not in {".m", ".py", ".html"}:
            continue
        rel = fp.relative_to(ROOT).as_posix()
        txt_lines = fp.read_text(encoding="utf-8", errors="replace").splitlines()
        hits = [(idx + 1, ln) for idx, ln in enumerate(txt_lines) if PATTERN.search(ln)]
        if hits:
            lines.append("")
            lines.append(f"[FILE] {rel} (total {len(txt_lines)} lines, {len(hits)} hits):")
            for ln_no, ln_txt in hits[:40]:
                lines.append(f"  L{ln_no:04d}: {ln_txt}")
            if len(hits) > 40:
                lines.append(f"  ... ({len(hits) - 40} more hits)")

OUT_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")
print(f"[OK] Wrote {OUT_PATH.relative_to(ROOT)} ({OUT_PATH.stat().st_size:,} bytes).")
