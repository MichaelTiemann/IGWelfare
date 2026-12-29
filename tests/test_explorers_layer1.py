"""Automated unit and HTML parity tests for Layer 1 explorer builders (scripts/explorers/)."""

from __future__ import annotations

import json
from pathlib import Path
import re
import sys
import unittest

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from scripts.explorers import (  # noqa: E402
    ANCHOR_TO_PROFILE,
    CANONICAL_PROFILES,
    build_all_explorer_payloads,
)


def extract_json_script_blocks(html_text: str) -> dict[str, object]:
    blocks: dict[str, object] = {}
    pat = re.compile(
        r'<script\b[^>]*id="([^"]+)"[^>]*type="application/json"[^>]*>(.*?)</script>'
        r'|<script\b[^>]*type="application/json"[^>]*id="([^"]+)"[^>]*>(.*?)</script>',
        re.S,
    )
    for m in pat.finditer(html_text):
        bid = m.group(1) or m.group(3)
        body = m.group(2) if m.group(1) else m.group(4)
        blocks[bid] = json.loads(body.strip())
    return blocks


def extract_inline_js_const_json(html_text: str, const_name: str) -> object:
    prefix = f"const {const_name} = "
    idx = html_text.find(prefix)
    if idx == -1:
        raise AssertionError(f"Missing inline JS constant {const_name!r}")
    obj, _ = json.JSONDecoder().raw_decode(html_text, idx + len(prefix))
    return obj


class TestExplorersLayer1(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.docs_dir = REPO_ROOT / "docs"
        cls.bundle = build_all_explorer_payloads(REPO_ROOT)
        cls.sk_html = (cls.docs_dir / "igwelfare_sankey_explorer.html").read_text(encoding="utf-8")
        cls.pm_html = (cls.docs_dir / "igwelfare_policy_mirage_explorer.html").read_text(encoding="utf-8")
        cls.ch_html = (cls.docs_dir / "igwelfare_clearinghouse_explorer.html").read_text(encoding="utf-8")

    def test_canonical_profiles_contract(self) -> None:
        profs = self.bundle["profiles"]
        self.assertEqual(list(profs.keys()), CANONICAL_PROFILES)
        for anch, pid in ANCHOR_TO_PROFILE.items():
            self.assertIn(pid, profs)
            pm = profs[pid]
            self.assertEqual(pm["anchor"], anch)
            self.assertEqual(len(pm["regions"]), 4)
            self.assertAlmostEqual(sum(pm["pop_w"]), 1.0, places=6)
            self.assertGreater(pm["gdp_base_b"], 0.0)
            pe = pm["paye_equiv"]
            n_brk = len(pe["thresholds_curr"])
            self.assertGreaterEqual(n_brk, 5)
            self.assertEqual(len(pe["rates_ss0_pct"]), n_brk)
            self.assertEqual(len(pe["rates_arm3_pct"]), n_brk)

    def test_sankey_payload_and_html_parity(self) -> None:
        sk_blocks = extract_json_script_blocks(self.sk_html)
        self.assertIn("sankey-embedded-db", sk_blocks)
        built_db = self.bundle["sankey"]["embedded_db"]
        self.assertEqual(built_db, sk_blocks["sankey-embedded-db"])
        for pid in CANONICAL_PROFILES:
            for key in ("profiles", "profiles_sdg"):
                entry = built_db[key][pid]
                self.assertIn("regionalRetention", entry)
                for ph in ("T0", "T2009", "SS0", "SS1", "SS2"):
                    self.assertIn(ph, entry["fates"]["National"])
                    self.assertIn(ph, entry["fiscal"]["National"])

    def test_mirage_payloads_and_html_parity(self) -> None:
        pm_blocks = extract_json_script_blocks(self.pm_html)
        mir = self.bundle["mirage"]

        self.assertEqual(mir["consolidated_reality"], pm_blocks["fg4-consolidated-reality-data"])
        self.assertEqual(
            mir["profile_specs"],
            pm_blocks.get("mirage-profile-specs-data")
            or extract_inline_js_const_json(self.pm_html, "PROFILE_SPECS"),
        )
        self.assertEqual(
            mir["sdg_catalog"],
            pm_blocks.get("mirage-sdg-catalog-data")
            or extract_inline_js_const_json(self.pm_html, "SDG_CATALOG"),
        )
        self.assertEqual(
            mir["channel_impacts"],
            pm_blocks.get("mirage-channel-impacts-data")
            or extract_inline_js_const_json(self.pm_html, "CH_SPEC"),
        )
        self.assertEqual(
            mir["rates_cap_camouflage"],
            pm_blocks.get("mirage-rates-cap-data")
            or extract_inline_js_const_json(self.pm_html, "RATES_CAP_CAMOUFLAGE_SPEC"),
        )
        self.assertEqual(mir["sdg_catalog"]["K"], 16)
        self.assertEqual(mir["sdg_catalog"]["M"], 36)
        for anch in ANCHOR_TO_PROFILE:
            self.assertEqual(len(mir["consolidated_reality"]["profiles"][anch]["mandates"]), 4)

    def test_clearinghouse_payloads_and_html_parity(self) -> None:
        ch_blocks = extract_json_script_blocks(self.ch_html)
        ch = self.bundle["clearinghouse"]

        self.assertEqual(ch["doc_excerpts"], ch_blocks["clearinghouse-doc-excerpts"])
        self.assertEqual(ch["e4_charter_meta"], ch_blocks["fg4-e4-charter-meta"])
        self.assertIn("clearinghouse-profiles-data", ch_blocks)
        self.assertEqual(ch["ch_profiles"], ch_blocks["clearinghouse-profiles-data"])
        self.assertEqual(set(ch["doc_excerpts"].keys()), {"doc2t", "doc2b", "doc2c", "doc1f"})


if __name__ == "__main__":
    unittest.main()
