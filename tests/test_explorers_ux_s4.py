"""Automated Wave S4 tests for cross-explorer navigation, UX progressive disclosure, and Layer 1/2 freeze."""

from __future__ import annotations

import hashlib
import json
from pathlib import Path
import re
import sys
import unittest

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from scripts.build_explorers import (  # noqa: E402
    verify_core_js_purity,
    verify_zero_stale_anchors,
)


def sha256_file(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


class TestExplorersWaveS4UX(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.docs_dir = REPO_ROOT / "docs"
        cls.sk_html = (cls.docs_dir / "igwelfare_sankey_explorer.html").read_text(encoding="utf-8")
        cls.pm_html = (cls.docs_dir / "igwelfare_policy_mirage_explorer.html").read_text(encoding="utf-8")
        cls.ch_html = (cls.docs_dir / "igwelfare_clearinghouse_explorer.html").read_text(encoding="utf-8")

    def test_layer1_and_layer2_frozen_and_pure(self) -> None:
        for core_name in ("sankey_core.js", "mirage_core.js", "clearinghouse_core.js"):
            verify_core_js_purity(REPO_ROOT / "web" / "core" / core_name)

        lock_path = Path.home() / "igw_handoffs" / "wave_s4_frozen_layer12_hashes.json"
        if lock_path.is_file():
            expected = json.loads(lock_path.read_text(encoding="utf-8"))
            self.assertEqual(len(expected), 8)
            for rel, exp_sha in expected.items():
                self.assertEqual(
                    sha256_file(REPO_ROOT / rel),
                    exp_sha,
                    msg=f"Wave S4 mutated frozen Layer 1/2 file: {rel}",
                )

    def test_cross_explorer_suite_navigation_across_all_three_artifacts(self) -> None:
        suite_files = (
            ("igwelfare_sankey_explorer.html", self.sk_html),
            ("igwelfare_policy_mirage_explorer.html", self.pm_html),
            ("igwelfare_clearinghouse_explorer.html", self.ch_html),
        )
        for self_href, html in suite_files:
            self.assertIn('class="igw-suite-nav"', html)
            for target_href, _ in suite_files:
                self.assertIn(f'href="{target_href}"', html)
            self.assertIn(f'href="{self_href}" class="igw-suite-link active" aria-current="page"', html)

    def test_progressive_disclosure_and_balanced_details_tags(self) -> None:
        verify_zero_stale_anchors(self.docs_dir)

        for label, html in (
            ("sankey", self.sk_html),
            ("mirage", self.pm_html),
            ("clearinghouse", self.ch_html),
        ):
            self.assertEqual(
                html.count("<details"),
                html.count("</details>"),
                msg=f"Unbalanced <details> tags in {label}",
            )
            self.assertNotIn("\t", html)

        for sk_id in ("skPrintScaleDetails", "skScopeDetails", "skPhiDetails", "openEnclosingDetails"):
            self.assertIn(sk_id, self.sk_html)

        for pm_id in ("pmMorePresetsDetails", "pmSatelliteTelemetryDrawer", "openEnclosingPmDetails"):
            self.assertIn(pm_id, self.pm_html)
        self.assertRegex(self.pm_html, r'<input\s+type="checkbox"\s+id="chkRatesCapCamouflage">')

        more_match = re.search(
            r'<details class="ux-disclosure" id="pmMorePresetsDetails">(.*?)</details>',
            self.pm_html,
            flags=re.S,
        )
        self.assertIsNotNone(more_match)
        sec_btns = re.findall(r'class="preset-set-btn', more_match.group(1))
        all_btns = re.findall(r'class="preset-set-btn', self.pm_html)
        self.assertEqual(len(sec_btns), 12)
        self.assertEqual(len(all_btns), 18)

        for ch_id in ("chProtocolStressDetails", "chCrossLedgerDetails", "openEnclosingChDetails"):
            self.assertIn(ch_id, self.ch_html)
        self.assertIn("const collapsedAssemblies = new Set([1, 2, 3, 4]);", self.ch_html)


if __name__ == "__main__":
    unittest.main()
