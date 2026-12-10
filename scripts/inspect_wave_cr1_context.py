#!/usr/bin/env python3
"""Emit Wave CR1 context report (Local_Government_Overlay schema, profiles & loaders) to output/wave_cr1_context_report.txt."""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "output" / "wave_cr1_context_report.txt"
OUT.parent.mkdir(parents=True, exist_ok=True)

CORE_FILES = [
    "profiles/NZ_Dunedin1972/profile.yaml",
    "profiles/NZ_Dunedin1972/regions_5reg.csv",
    "profiles/NZ_Dunedin1972/sectors/exergy_and_ndc.yaml",
    "profiles/NZ_GUiNZ2009/profile.yaml",
    "profiles/NZ_GUiNZ2009/regions_5reg.csv",
    "profiles/FI_Peruskoulu1967/profile.yaml",
    "profiles/FI_Peruskoulu1967/regions_5reg.csv",
    "profiles/FI_Peruskoulu1967/sectors/exergy_and_ndc.yaml",
    "profiles/FI_FBC1987/profile.yaml",
    "profiles/FI_FBC1987/regions_5reg.csv",
    "profiles/FI_FBC1987/sectors/exergy_and_ndc.yaml",
    "profiles/TEMPLATE_Profile/profile.yaml",
    "src/data/Load_Empirical_Profile.m",
    "src/config/Apply_Empirical_Data.m",
    "src/utils/Resolve_Region_Topology.m",
    "src/utils/Aggregate_Rural_Regions.m",
]

SEARCH_TOKENS = (
    "tau_a",
    "Renewal_Backlog",
    "Deferred_Maint",
    "Delivery_Efficiency",
    "Public_Capital_Stock",
    "AssetStewardship",
    "ebar_energy",
)

lines = [
    "=== WAVE CR1 CONTEXT REPORT (council-rates-dividend) ===",
    f"Repository Root: {ROOT}",
    "\n--- 1. CORE TARGET FILES (FULL CONTENTS FOR CR1 INTERFACE) ---",
]

for rel in CORE_FILES:
    p = ROOT / rel
    if p.is_file():
        txt = p.read_text(encoding="utf-8")
        lines.append(f"\n>>> FILE: {rel} ({len(txt.splitlines())} lines) <<<\n{txt}")
    else:
        lines.append(f"\n>>> MISSING: {rel} <<<")

lines.append("\n--- 2. DOWNSTREAM INFRASTRUCTURE, TAX-BASE & SANKEY REFERENCE INVENTORY ---")
for d in ("src", "pipelines", "plots", "tests", "scripts"):
    dp = ROOT / d
    if not dp.is_dir():
        continue
    for ext in ("*.m", "*.py"):
        for fp in sorted(dp.rglob(ext)):
            rel = str(fp.relative_to(ROOT))
            if rel == "scripts/inspect_wave_cr1_context.py":
                continue
            txt = fp.read_text(encoding="utf-8", errors="replace")
            flines = txt.splitlines()
            matched = [
                f"  L{idx:04d}: {ln}"
                for idx, ln in enumerate(flines, 1)
                if any(tok in ln for tok in SEARCH_TOKENS)
            ]
            if matched:
                lines.append(f"\n[FILE] {rel} (total {len(flines)} lines, {len(matched)} hits):")
                lines.extend(matched[:25])
                if len(matched) > 25:
                    lines.append(f"  ... ({len(matched) - 25} additional hits omitted)")

OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
print(f"Wrote {OUT} ({OUT.stat().st_size} bytes, {len(lines)} lines)")
