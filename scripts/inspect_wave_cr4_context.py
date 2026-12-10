#!/usr/bin/env python3
"""Emit Wave CR4 context report (Monograph Suite, GLOSSARY.md, README.md,
Finland_Twin_Validation.md & spec-doc parity targets) to output/wave_cr4_context_report.txt."""

from __future__ import annotations

import re
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
OUT  = REPO / "output" / "wave_cr4_context_report.txt"

DOC_TARGETS = [
    "README.md",
    "GLOSSARY.md",
    "docs/GLOSSARY.md",
    "docs/Finland_Twin_Validation.md",
    "docs/Document 1A.md",
    "docs/Document 1B.md",
    "docs/Document 1C.md",
    "docs/Document 1D.md",
    "docs/Document 1E.md",
    "docs/Document 2.md",
    "docs/Document 2A.md",
    "docs/Document 2B.md",
    "docs/Document 2C.md",
]

PAT = re.compile(
    r"(council|rates|UAGC|municipal|Local_Government_Overlay|Sector 4B|Three Waters|"
    r"backlog|tau_a|ebar_energy|Peruskoulu|Varhaiskasvatus|vertical fiscal)",
    re.I,
)

lines_out = [
    "=== WAVE CR4 CONTEXT REPORT (council-rates-dividend Monograph & Spec-Doc Parity) ===",
    f"Repository Root: {REPO}",
    "\n--- 1. DOCUMENT INVENTORY & HEADINGS / RELEVANT ANCHORS ---",
]

for rel in DOC_TARGETS:
    fp = REPO / rel
    if not fp.is_file():
        continue
    raw = fp.read_text(encoding="utf-8", errors="replace")
    lns = raw.splitlines()
    lines_out.append(f"\n>>> FILE: {rel} ({len(lns)} lines) <<<")
    lines_out.append("  [H1/H2/H3 Outline]:")
    for idx, ln in enumerate(lns, 1):
        if re.match(r"^#{1,3}\s+", ln):
            lines_out.append(f"    L{idx:04d}: {ln}")
    hits = [(idx, ln) for idx, ln in enumerate(lns, 1) if PAT.search(ln)]
    lines_out.append(f"  [Keyword Hits: {len(hits)} (showing up to 35 with +/-1 context)]:")
    for idx, _ in hits[:35]:
        lo = max(1, idx - 1)
        hi = min(len(lns), idx + 1)
        snippet = " // ".join(f"L{k:04d}: {lns[k-1].strip()}" for k in range(lo, hi + 1))
        lines_out.append(f"    {snippet[:240]}")

# Also include solved Wave CR2/CR3 headline numbers from output/local_rates_explorer_sync.json:
sync_fp = REPO / "output" / "local_rates_explorer_sync.json"
if sync_fp.is_file():
    lines_out.append("\n--- 2. SOLVED WAVE CR2/CR3 HEADLINE METRICS (local_rates_explorer_sync.json) ---")
    lines_out.append(sync_fp.read_text(encoding="utf-8"))

# List existing spec/monograph audit tests in tests/:
lines_out.append("\n--- 3. SPEC / MONOGRAPH / PARITY TESTS IN tests/ ---")
for tf in sorted((REPO / "tests").glob("test_*.m")):
    lines_out.append(f"  - {tf.relative_to(REPO).as_posix()}")

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text("\n".join(lines_out) + "\n", encoding="utf-8")
print(f"Wrote {OUT.relative_to(REPO)} ({len(lines_out)} lines)")
