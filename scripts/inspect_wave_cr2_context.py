#!/usr/bin/env python3
"""Emit self-contained Wave CR2 context report for Compute_Local_Rates_And_Infra_Dividend_Ledger.m
and Compute_5Sector_Exergy_Equilibrium.m Sector 4B coupling."""
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[1]
OUT_PATH = ROOT / "output" / "wave_cr2_context_report.txt"
OUT_PATH.parent.mkdir(parents=True, exist_ok=True)

FULL_FILES = [
    "src/models/Compute_5Sector_Exergy_Equilibrium.m",
    "src/ledgers/Compute_Public_Asset_Stewardship_Ledger.m",
    "src/ledgers/Solve_Dynamic_Surplus_Portfolio_GE.m",
    "src/ledgers/Compute_JobCreation_And_SkillAbsorption_Ledger.m",
    "src/data/Load_Sectoral_Exergy_Spec.m",
    "src/config/Apply_Empirical_Data.m",
    "src/config/Apply_Policy_Regime.m",
    "src/utils/Resolve_Region_Topology.m",
    "src/utils/Aggregate_Rural_Regions.m",
    "profiles/NZ_Dunedin1972/profile.yaml",
    "profiles/FI_FBC1987/profile.yaml",
    "tests/test_cr1_local_rates_schema_and_parity.m",
]

SEARCH_PAT = re.compile(
    r"(Sector_4B|Sector4B|Renewal_Backlog|Deferred_Maint|Delivery_Efficiency|"
    r"Local_Government_Overlay|tau_rates_prop|ebar_UAGC|AssetStewardship|Compute_5Sector_Exergy_Equilibrium)"
)

lines_out = [
    "=== WAVE CR2 CONTEXT REPORT (council-rates-dividend) ===",
    f"Repository Root: {ROOT}",
    "",
    "--- 1. CORE TARGET FILES FOR CR2 (FULL CONTENTS) ---",
    "",
]

for rel in FULL_FILES:
    fp = ROOT / rel
    if fp.exists():
        txt = fp.read_text(encoding="utf-8")
        n_ln = len(txt.splitlines())
        lines_out.append(f">>> FILE: {rel} ({n_ln} lines) <<<")
        lines_out.append(txt.rstrip("\n"))
        lines_out.append("\n")
    else:
        lines_out.append(f">>> FILE MISSING: {rel} <<<\n")

lines_out.append("--- 2. REPOSITORY-WIDE SECTOR 4B / BACKLOG / LOCAL RATES REFERENCE INVENTORY ---")
lines_out.append("")

for sub in ("src", "pipelines", "plots", "tests"):
    base = ROOT / sub
    if not base.exists():
        continue
    for mp in sorted(base.rglob("*.m")):
        rel = mp.relative_to(ROOT).as_posix()
        raw_lines = mp.read_text(encoding="utf-8", errors="replace").splitlines()
        hits = [(idx + 1, ln) for idx, ln in enumerate(raw_lines) if SEARCH_PAT.search(ln)]
        if hits:
            lines_out.append(f"[FILE] {rel} (total {len(raw_lines)} lines, {len(hits)} hits):")
            for ln_no, ln_txt in hits[:25]:
                lines_out.append(f"  L{ln_no:04d}: {ln_txt}")
            if len(hits) > 25:
                lines_out.append(f"  ... ({len(hits) - 25} additional hits omitted)")
            lines_out.append("")

OUT_PATH.write_text("\n".join(lines_out) + "\n", encoding="utf-8")
print(f"[CR2 Inspector] Wrote {OUT_PATH} ({OUT_PATH.stat().st_size / 1024:.1f} KB)")
