#!/usr/bin/env python3
"""Generate output/wave_ns4_context_report.txt for Wave NS4 Leaf Chat (Ledgers, S3 Frontiers, Surrogate & HTML5 Explorers)."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "output" / "wave_ns4_context_report.txt"

KEY_PATTERNS = [
    "*Clearinghouse*",
    "*Scorecard*",
    "*Three_Tier*",
    "*ThreeTier*",
    "*Surrogate*",
    "*NDC*",
    "*Exergy*",
    "*S3*",
    "sync_html_explorers.py",
    "*explorer*.html",
]

lines = [
    "=== WAVE NS4 CONTEXT REPORT (ns-energy-transition) ===",
    f"Repository Root: {ROOT}",
    "\n--- 1. CANDIDATE WAVE NS4 FILES (LEDGERS, S3 FRONTIERS, SURROGATE & EXPLORERS) ---",
]

matched_files = []
for pat in KEY_PATTERNS:
    for p in sorted(ROOT.rglob(pat)):
        if p.is_file() and ".git" not in p.parts and "output" not in p.parts:
            rel = p.relative_to(ROOT).as_posix()
            if rel not in matched_files:
                matched_files.append(rel)

for rel in matched_files:
    fp = ROOT / rel
    try:
        n_lines = len(fp.read_text(encoding="utf-8", errors="replace").splitlines())
    except Exception:
        n_lines = -1
    lines.append(f"  {rel} ({n_lines} lines)")

FULL_DUMP_CANDIDATES = [
    rel for rel in matched_files
    if rel.endswith((".m", ".py"))
    and not rel.startswith("tests/")
    and (ROOT / rel).stat().st_size < 55_000
]

lines.append("\n--- 2. FULL / EXCERPTED SOURCE OF CORE WAVE NS4 TARGETS ---")
for rel in FULL_DUMP_CANDIDATES:
    fp = ROOT / rel
    src = fp.read_text(encoding="utf-8", errors="replace").splitlines()
    lines.append(f"\n>>> FILE: {rel} ({len(src)} lines) <<<")
    if len(src) <= 520:
        for i, ln in enumerate(src, 1):
            lines.append(f"  L{i:04d}: {ln}")
    else:
        for i in range(1, 221):
            lines.append(f"  L{i:04d}: {src[i - 1]}")
        lines.append(f"  ... [middle {len(src) - 360} lines omitted] ...")
        for i in range(len(src) - 139, len(src) + 1):
            lines.append(f"  L{i:04d}: {src[i - 1]}")

lines.append("\n--- 3. HTML5 EXPLORER SLIDER & SURROGATE HOOK SCAN ---")
rx = re.compile(r"(phi_DC|DC_Load|HVDC|S3|DryYear|Surrogate|Rural_North|Rural_South|slider|range)", re.I)
for rel in matched_files:
    if rel.endswith(".html") or rel.endswith("sync_html_explorers.py"):
        fp = ROOT / rel
        src = fp.read_text(encoding="utf-8", errors="replace").splitlines()
        hits = [(i, ln.strip()[:140]) for i, ln in enumerate(src, 1) if rx.search(ln)]
        lines.append(f"\n[SCAN] {rel} ({len(src)} lines, {len(hits)} hits):")
        for i, snippet in hits[:60]:
            lines.append(f"  L{i:04d}: {snippet}")

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
print(f"Wrote {OUT} ({len(lines)} lines).")
