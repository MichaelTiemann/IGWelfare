#!/usr/bin/env python3
"""
Generate output/wave_ns3_context_report.txt for Wave NS3 (ns-energy-transition):
  - 5-Region Bellman Permanent Types ('HH_Rural_North', 'HH_Rural_South', ... / 'Firm_*')
  - 1x4 -> 1xN_reg vector/struct bindings in Configure_Grid_And_Prefs.m & Apply_Policy_Regime.m
  - 5x6 Gumbel IIA migration & 5x5 Markov domestic sorting operators
  - Steady-state, transition-path, and Dynamic Surplus Portfolio GE solvers
  - Repository-wide scan of hardcoded 4-region / 'HH_Rural' / 'Firm_Rural' assumptions in src/config & src/models
"""

from pathlib import Path
import re

REPO_ROOT = Path(__file__).resolve().parents[1]
OUT_PATH = REPO_ROOT / "output" / "wave_ns3_context_report.txt"

PRIORITY_EXACT_FILES = [
    "src/config/Configure_Model_Params.m",
    "src/config/Configure_Grid_And_Prefs.m",
    "src/config/Apply_Policy_Regime.m",
    "src/config/Compose_Policy_Bundle.m",
    "src/data/Load_Empirical_Profile.m",
    "src/models/Solve_IGW_Baseline_SteadyState.m",
    "src/models/Solve_IGW_Transition_Path.m",
    "src/models/Compute_Spatial_Transition_Path.m",
    "src/models/Solve_Dynamic_Surplus_Portfolio_GE.m",
]

SEARCH_GLOBS = [
    "src/config/*.m",
    "src/models/*.m",
    "src/solvers/*.m",
    "src/returnfns/*.m",
    "pipelines/*.m",
]

PATTERNS = re.compile(
    r"(HH_Rural\b|Firm_Rural\b|z_f_Rural\b|Spatial_Mode|N_reg\b|u_target_4x5|u_target_5x6|"
    r"Pop_Weights_4\b|Firm_Weights_4\b|Reg_Names_4\b|Aggregate_Rural_Regions|Resolve_Region_Topology|"
    r"1:4\b|zeros\(\s*[14]\s*,\s*[45]\s*\)|ones\(\s*1\s*,\s*4\s*\))"
)


def find_candidate_model_files() -> list[Path]:
    found: list[Path] = []
    seen: set[Path] = set()
    for rel in PRIORITY_EXACT_FILES:
        p = REPO_ROOT / rel
        if p.is_file() and p not in seen:
            found.append(p)
            seen.add(p)

    # Also auto-discover any steady-state / Bellman / Gumbel / GE solver files under src/ if named differently:
    extra_kw = ("steadystate", "transition", "gumbel", "migration", "ptype", "permanent", "portfolio_ge", "spatial")
    for sub in ("src/config", "src/models", "src/solvers"):
        d = REPO_ROOT / sub
        if not d.is_dir():
            continue
        for p in sorted(d.rglob("*.m")):
            low = p.name.lower()
            if p not in seen and any(k in low for k in extra_kw):
                found.append(p)
                seen.add(p)
    return found


def main() -> None:
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    lines: list[str] = []
    lines.append("=== WAVE NS3 CONTEXT REPORT (ns-energy-transition) ===")
    lines.append(f"Repository Root: {REPO_ROOT}")
    lines.append("")

    core_files = find_candidate_model_files()
    lines.append("--- 1. CORE CONFIG, POLICY, MIGRATION & GE SOLVER FILES ---")
    lines.append("")
    for p in core_files:
        rel = p.relative_to(REPO_ROOT)
        txt = p.read_text(encoding="utf-8", errors="replace")
        n_lines = len(txt.splitlines())
        # Cap individual huge files (>750 lines) to full header + all matching regions if needed,
        # otherwise emit verbatim so sub-waves have exact line context:
        if n_lines <= 750:
            lines.append(f">>> FILE: {rel} ({n_lines} lines) <<<")
            lines.append(txt.rstrip())
            lines.append("")
        else:
            lines.append(f">>> FILE (LARGE — NUMBERED EXCERPT + FULL ANCHOR WINDOWS): {rel} ({n_lines} lines) <<<")
            src_lines = txt.splitlines()
            keep = set(range(0, min(120, n_lines)))
            for idx, s in enumerate(src_lines):
                if PATTERNS.search(s):
                    for j in range(max(0, idx - 8), min(n_lines, idx + 9)):
                        keep.add(j)
            prev = -2
            for idx in sorted(keep):
                if idx > prev + 1:
                    lines.append("  ... [unchanged lines omitted] ...")
                lines.append(f"  L{idx+1:04d}: {src_lines[idx]}")
                prev = idx
            lines.append("")

    lines.append("--- 2. REPOSITORY-WIDE 4-REGION / PTYPE / MIGRATION HIT SCAN ---")
    lines.append("")
    scanned: set[Path] = set()
    for g in SEARCH_GLOBS:
        for p in sorted(REPO_ROOT.glob(g)):
            if p in scanned or not p.is_file():
                continue
            scanned.add(p)
            src_lines = p.read_text(encoding="utf-8", errors="replace").splitlines()
            hits = [(i + 1, s) for i, s in enumerate(src_lines) if PATTERNS.search(s)]
            if hits:
                rel = p.relative_to(REPO_ROOT)
                lines.append(f"[FILE] {rel} (total {len(src_lines)} lines, {len(hits)} hits):")
                for ln, s in hits[:60]:
                    lines.append(f"  L{ln:04d}: {s}")
                if len(hits) > 60:
                    lines.append(f"  ... ({len(hits) - 60} additional hits) ...")
                lines.append("")

    report_text = "\n".join(lines) + "\n"
    OUT_PATH.write_text(report_text, encoding="utf-8")
    print(f"[OK] Wrote {OUT_PATH.relative_to(REPO_ROOT)} ({len(report_text):,} bytes, {len(core_files)} core files).")


if __name__ == "__main__":
    main()
