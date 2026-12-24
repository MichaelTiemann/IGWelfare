"""Automated Wave S2 tests for the Sankey 3-layer split and deterministic linker."""

from __future__ import annotations

import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from scripts.build_explorers import (  # noqa: E402
    build_sankey_explorer_html,
    verify_core_js_purity,
    verify_sankey_html_contracts,
)
from scripts.explorers import (  # noqa: E402
    CANONICAL_PROFILES,
    build_sankey_embedded_db,
    extract_sankey_seed_db,
    load_observable_profiles,
)

JSC_CANDIDATES = (
    Path("/System/Library/Frameworks/JavaScriptCore.framework/Versions/A/Helpers/jsc"),
    Path("/System/Library/Frameworks/JavaScriptCore.framework/Helpers/jsc"),
    Path("/System/Library/Frameworks/JavaScriptCore.framework/Versions/Current/Resources/jsc"),
)


def find_js_engine() -> tuple[str, Path] | None:
    node_bin = shutil.which("node")
    if node_bin:
        return ("node", Path(node_bin))
    for cand in JSC_CANDIDATES:
        if cand.is_file():
            return ("jsc", cand)
    return None


class TestSankeyWaveS2(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.sankey_html_path = REPO_ROOT / "docs" / "igwelfare_sankey_explorer.html"
        cls.core_js_path = REPO_ROOT / "web" / "core" / "sankey_core.js"
        cls.seed_db = extract_sankey_seed_db(cls.sankey_html_path)
        cls.profs = load_observable_profiles(REPO_ROOT / "output", cls.seed_db)

    def test_sankey_core_js_dom_and_markup_purity(self) -> None:
        verify_core_js_purity(self.core_js_path)
        with tempfile.TemporaryDirectory() as tmp:
            bad_js = Path(tmp) / "bad_core.js"
            bad_js.write_text(
                self.core_js_path.read_text(encoding="utf-8")
                + '\nfunction leak() { return document.getElementById("x"); }\n',
                encoding="utf-8",
            )
            with self.assertRaises(AssertionError):
                verify_core_js_purity(bad_js)

    def test_deterministic_linker_idempotence_and_db_parity(self) -> None:
        html_pass1 = build_sankey_explorer_html(
            REPO_ROOT, self.profs, REPO_ROOT / "output", self.seed_db
        )
        m1 = re.search(
            r'<script id="sankey-embedded-db" type="application/json">(.*?)</script>',
            html_pass1,
            flags=re.S,
        )
        self.assertIsNotNone(m1)
        db_pass1 = json.loads(m1.group(1))
        expected_db = build_sankey_embedded_db(self.seed_db, self.profs, REPO_ROOT / "output")
        self.assertEqual(db_pass1, expected_db)

        html_pass2 = build_sankey_explorer_html(
            REPO_ROOT, self.profs, REPO_ROOT / "output", db_pass1
        )
        self.assertEqual(html_pass1, html_pass2)
        self.assertNotIn("\t", html_pass1)
        self.assertNotIn("{{INJECT_", html_pass1)
        verify_sankey_html_contracts(html_pass1)

    def test_headless_sankey_core_math_if_engine_present(self) -> None:
        engine = find_js_engine()
        if engine is None:
            return
        kind, bin_path = engine
        expected_db = build_sankey_embedded_db(self.seed_db, self.profs, REPO_ROOT / "output")

        with tempfile.TemporaryDirectory() as tmp:
            db_file = Path(tmp) / "db.json"
            harness = Path(tmp) / "harness.js"
            db_file.write_text(json.dumps(expected_db), encoding="utf-8")

            core_code = self.core_js_path.read_text(encoding="utf-8")
            loader_expr = (
                f'JSON.parse(require("fs").readFileSync({json.dumps(str(db_file))}, "utf8"))'
                if kind == "node"
                else f"JSON.parse(readFile({json.dumps(str(db_file))}))"
            )
            printer = "console.log" if kind == "node" else "print"

            harness.write_text(
                f"{core_code}\n"
                f"const DB = {loader_expr};\n"
                "const C = globalThis.IGW_SANKEY_CORE;\n"
                "if (typeof document !== 'undefined') throw new Error('DOM leaked');\n"
                "if (C.resolveRegionForProfile(DB, 'FI_FBC1987', 'Auckland', false) !== 'Helsinki') throw new Error('FI region map failed');\n"
                "if (C.resolveRegionForProfile(DB, 'SE_SCB1987', 'Auckland', false) !== 'Stockholm') throw new Error('SE region map failed');\n"
                "for (const pid of C.CANON_PROFILES) {\n"
                "  const bp = DB.profiles[pid];\n"
                "  const k4 = C.computeRegionalKappa4(bp);\n"
                "  if (k4.length !== 4 || !(k4[0] > 0 && k4[3] > k4[0])) throw new Error('kappa4 invalid for ' + pid);\n"
                "  const pRef = C.buildPhiAdjustedView(bp, 0.50, pid + '_ref05', false, {});\n"
                "  const pSs0 = C.buildPhiAdjustedView(bp, 0.25, pid + '_ss025', true, {});\n"
                "  const pCrn = C.buildCrownOnlyView(bp, pid + '_crown', {});\n"
                "  const sumP18 = pRef.fates.National.SS2.pop18.slice(0, 3).reduce((a, b) => a + b, 0);\n"
                "  if (Math.abs(sumP18 - 100.0) > 0.25) throw new Error('Gate 1 mass drift for ' + pid + ': ' + sumP18);\n"
                "  if (!(pCrn.fiscal.National.SS2.badAdult < bp.fiscal.National.SS2.badAdult)) throw new Error('Crown strip failed for ' + pid);\n"
                "  const m = C.computeLocalRatesMetrics(bp, 'National', pid + '_m', {});\n"
                "  if (!(m.roiCrwn >= m.roiCons && m.div30 > 0)) throw new Error('LocalRates ROI failed for ' + pid);\n"
                "}\n"
                f"{printer}('HEADLESS_JS_CORE_OK:' + '{kind}');\n",
                encoding="utf-8",
            )
            proc = subprocess.run(
                [str(bin_path), str(harness)], capture_output=True, text=True, check=False
            )
            self.assertEqual(
                proc.returncode, 0, msg=f"Headless {kind} failed:\n{proc.stdout}\n{proc.stderr}"
            )
            self.assertIn(f"HEADLESS_JS_CORE_OK:{kind}", proc.stdout)


if __name__ == "__main__":
    unittest.main()
