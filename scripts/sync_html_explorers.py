#!/usr/bin/env python3
"""
Synchronize all three standalone interactive HTML explorers in docs/ against
live solved IGWelfare profile outputs (NZ_Dunedin1972, NZ_GUiNZ2009, FI_FBC1987, SE_SCB1987)
and the unified K = 16 UN SDG & BODE3 Layer-1 Dual Ledger (policies/sdg/*.csv):
  1. docs/igwelfare_sankey_explorer.html
  2. docs/igwelfare_policy_mirage_explorer.html
  3. docs/igwelfare_clearinghouse_explorer.html

Usage (from repository root):
    python3 scripts/sync_html_explorers.py
    python3 scripts/sync_html_explorers.py --docs-dir docs --output-dir output --sdg-dir policies/sdg
"""

from __future__ import annotations

import argparse
from pathlib import Path
import sys
from typing import Dict

_REPO_ROOT = Path(__file__).resolve().parent.parent
if str(_REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(_REPO_ROOT))

from scripts.build_explorers import (  # noqa: E402
    build_all_explorers,
    verify_zero_stale_anchors,
)
from scripts.explorers import (  # noqa: E402
    ANCHOR_TO_PROFILE,
    CANONICAL_PROFILES,
)

# Canonical 4-profile twin registration (verified by tests/test_se3_sweden_explorers_and_charter.m):
REGISTERED_PROFILE_ANCHORS: Dict[str, str] = {
    "Dunedin_22": "NZ_Dunedin1972",
    "MetroSqueeze_GUiNZ": "NZ_GUiNZ2009",
    "Finland_2025": "FI_FBC1987",
    "Sweden_2025": "SE_SCB1987",
}
assert REGISTERED_PROFILE_ANCHORS == ANCHOR_TO_PROFILE
assert len(CANONICAL_PROFILES) == 4


def main() -> None:
    ap = argparse.ArgumentParser(
        description="Synchronize docs/igwelfare_*.html explorers with solved model outputs and UN SDG / BODE3 dual ledger."
    )
    ap.add_argument("--docs-dir", type=Path, default=Path("docs"), help="Directory containing the 3 HTML explorers.")
    ap.add_argument("--output-dir", type=Path, default=Path("output"), help="Root output/ directory containing profile CSVs/JSON.")
    ap.add_argument("--sdg-dir", type=Path, default=Path("policies/sdg"), help="Directory containing policies/sdg/*.csv.")
    args = ap.parse_args()

    build_all_explorers(_REPO_ROOT, args.docs_dir, args.output_dir, args.sdg_dir)
    verify_zero_stale_anchors(args.docs_dir)

    print(
        "Synchronized all 3 interactive HTML explorers in docs/ (including Wave H7 K=16 UN SDG & BODE3 Lens 8) "
        "across NZ_Dunedin1972, NZ_GUiNZ2009, FI_FBC1987, and SE_SCB1987."
    )


if __name__ == "__main__":
    main()
