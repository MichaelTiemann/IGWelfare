#!/usr/bin/env python3
"""Read-only context extractor for Wave NS1 (Schema, Profiles, Region Indexing & Exergy Signatures)."""

import os
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT_DIR = ROOT / "output"
OUT_DIR.mkdir(parents=True, exist_ok=True)
REPORT_PATH = OUT_DIR / "wave_ns1_context_report.txt"

TARGET_PATTERNS = [
    r"Load_Empirical_Profile\.m$",
    r"Apply_Empirical_Data\.m$",
    r"validate_dataspec_schema\.m$",
    r"Configure_Grid_And_Prefs\.m$",
    r"Compute_5Sector_Exergy_Equilibrium\.m$",
    r"profile\.ya?ml$",
]

REGION_REGEX = re.compile(
    r"\b(Rural|Small|Large|Auckland|Region_Names|n_Regions|N_i|PType|Gumbel|e_N|e_F|CERF)\b"
)


def collect_files():
    matched = []
    skip_dirs = {".git", "output", "__pycache__", "node_modules"}
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in skip_dirs]
        for fname in sorted(filenames):
            rel = os.path.relpath(os.path.join(dirpath, fname), ROOT)
            if any(re.search(pat, rel) for pat in TARGET_PATTERNS):
                matched.append(rel)
    return sorted(matched)


def scan_region_references():
    hits = []
    skip_dirs = {".git", "output", "__pycache__", "node_modules", "docs"}
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = [d for d in dirnames if d not in skip_dirs]
        for fname in sorted(filenames):
            if not (fname.endswith(".m") or fname.endswith(".yaml") or fname.endswith(".yml")):
                continue
            rel = os.path.relpath(os.path.join(dirpath, fname), ROOT)
            fpath = ROOT / rel
            try:
                lines = fpath.read_text(encoding="utf-8", errors="replace").splitlines()
            except OSError:
                continue
            file_hits = []
            for idx, line in enumerate(lines, start=1):
                if REGION_REGEX.search(line):
                    file_hits.append((idx, line.rstrip()))
            if file_hits:
                hits.append((rel, len(lines), file_hits))
    return hits


def main():
    lines_out = []
    lines_out.append("=== WAVE NS1 CONTEXT REPORT (ns-energy-transition) ===")
    lines_out.append(f"Repository Root: {ROOT}")
    lines_out.append("")

    core_files = collect_files()
    lines_out.append("--- 1. CORE TARGET FILES (FULL CONTENTS FOR NS1/NS2 INTERFACE) ---")
    for rel in core_files:
        fpath = ROOT / rel
        content = fpath.read_text(encoding="utf-8", errors="replace")
        lines_out.append(f"\n>>> FILE: {rel} ({len(content.splitlines())} lines) <<<")
        lines_out.append(content)

    lines_out.append("\n--- 2. REPOSITORY-WIDE REGION & EXERGY REFERENCE INVENTORY (.m / .yaml) ---")
    for rel, total_lines, file_hits in scan_region_references():
        lines_out.append(f"\n[FILE] {rel} (total {total_lines} lines, {len(file_hits)} hits):")
        for lineno, text in file_hits[:45]:
            lines_out.append(f"  L{lineno:04d}: {text}")
        if len(file_hits) > 45:
            lines_out.append(f"  ... ({len(file_hits) - 45} additional hits omitted)")

    REPORT_PATH.write_text("\n".join(lines_out) + "\n", encoding="utf-8")
    print(f"Wrote Wave NS1 context report to {REPORT_PATH} ({len(lines_out)} lines).")


if __name__ == "__main__":
    main()
