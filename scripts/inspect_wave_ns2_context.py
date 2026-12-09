#!/usr/bin/env python3
"""Emit complete Wave NS2 context report (2-Node HVDC Exergy & phi_DC Solver) to output/wave_ns2_context_report.txt."""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "output" / "wave_ns2_context_report.txt"
OUT.parent.mkdir(parents=True, exist_ok=True)

CORE_FILES = [
    "src/models/Compute_5Sector_Exergy_Equilibrium.m",
    "src/data/Load_Sectoral_Exergy_Spec.m",
    "src/utils/Resolve_Region_Topology.m",
    "src/utils/Aggregate_Rural_Regions.m",
    "src/config/Apply_Empirical_Data.m",
    "profiles/NZ_Dunedin1972/profile.yaml",
    "profiles/NZ_GUiNZ2009/profile.yaml",
    "profiles/FI_Peruskoulu1967/profile.yaml",
    "profiles/FI_FBC1987/profile.yaml",
    "profiles/NZ_Dunedin1972/sectors/exergy_and_ndc.yaml",
    "profiles/NZ_Dunedin1972/sectors/sectors_2026.csv",
    "profiles/FI_Peruskoulu1967/sectors/exergy_and_ndc.yaml",
    "profiles/FI_Peruskoulu1967/sectors/sectors_2026.csv",
    "profiles/FI_FBC1987/sectors/exergy_and_ndc.yaml",
    "profiles/FI_FBC1987/sectors/sectors_2026.csv",
]

SEARCH_TOKENS = (
    "Compute_5Sector_Exergy_Equilibrium",
    "Load_Sectoral_Exergy_Spec",
    "Exergy_Gain_Mult_t",
    "K_N_Grid",
    "M_Olig_Grid_t",
    "Dry_Hydro_Shock",
)

lines = [
    "=== WAVE NS2 CONTEXT REPORT (ns-energy-transition) ===",
    f"Repository Root: {ROOT}",
    "\n--- 1. CORE TARGET FILES (FULL CONTENTS FOR NS2 INTERFACE) ---",
]

for rel in CORE_FILES:
    p = ROOT / rel
    if p.is_file():
        txt = p.read_text(encoding="utf-8")
        lines.append(f"\n>>> FILE: {rel} ({len(txt.splitlines())} lines) <<<\n{txt}")
    else:
        lines.append(f"\n>>> MISSING: {rel} <<<")

lines.append("\n--- 2. REPOSITORY-WIDE CALLERS & TESTS OF 5-SECTOR EXERGY SOLVER ---")
scan_dirs = ["src", "pipelines", "plots", "tests", "tools"]
hits_files = []
for d in scan_dirs:
    dp = ROOT / d
    if not dp.is_dir():
        continue
    for fp in sorted(dp.rglob("*.m")):
        rel = str(fp.relative_to(ROOT))
        txt = fp.read_text(encoding="utf-8", errors="replace")
        flines = txt.splitlines()
        matched = [
            f"  L{idx:04d}: {ln}"
            for idx, ln in enumerate(flines, 1)
            if any(tok in ln for tok in SEARCH_TOKENS)
        ]
        if matched:
            lines.append(f"\n[FILE] {rel} (total {len(flines)} lines, {len(matched)} hits):")
            lines.extend(matched)
            if rel.startswith("tests/") and rel != "tests/test_ns1_profile_schema_and_rollup.m":
                hits_files.append(fp)

if hits_files:
    lines.append("\n--- 3. EXISTING EXERGY TEST FILES (FULL CONTENTS FOR REGRESSION PARITY) ---")
    for fp in hits_files:
        rel = str(fp.relative_to(ROOT))
        txt = fp.read_text(encoding="utf-8")
        lines.append(f"\n>>> TEST FILE: {rel} ({len(txt.splitlines())} lines) <<<\n{txt}")

OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
print(f"Wrote {OUT} ({OUT.stat().st_size} bytes, {len(lines)} lines)")
