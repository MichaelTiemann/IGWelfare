"""Automated Wave S3a tests for the Clearinghouse 3-layer split and deterministic linker."""

from __future__ import annotations

import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT) not in sys.path:
    sys.path.insert(0, str(REPO_ROOT))

from scripts.build_explorers import (  # noqa: E402
    build_clearinghouse_explorer_html,
    verify_clearinghouse_html_contracts,
    verify_core_js_purity,
)
from scripts.explorers import (  # noqa: E402
    build_clearinghouse_profiles_payload,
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


class TestClearinghouseWaveS3a(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.core_js_path = REPO_ROOT / "web" / "core" / "clearinghouse_core.js"
        sankey_html = REPO_ROOT / "docs" / "igwelfare_sankey_explorer.html"
        seed_db = extract_sankey_seed_db(sankey_html)
        cls.profs = load_observable_profiles(REPO_ROOT / "output", seed_db)
        cls.ch_profiles = build_clearinghouse_profiles_payload(cls.profs)

    def test_clearinghouse_core_js_dom_and_markup_purity(self) -> None:
        verify_core_js_purity(self.core_js_path)
        with tempfile.TemporaryDirectory() as tmp:
            bad_js = Path(tmp) / "bad_ch_core.js"
            bad_js.write_text(
                self.core_js_path.read_text(encoding="utf-8")
                + "\nfunction badDom() { return window.location.href; }\n",
                encoding="utf-8",
            )
            with self.assertRaises(AssertionError):
                verify_core_js_purity(bad_js)

    def test_deterministic_linker_idempotence_and_contracts(self) -> None:
        html_pass1 = build_clearinghouse_explorer_html(
            REPO_ROOT, REPO_ROOT / "docs", self.profs
        )
        html_pass2 = build_clearinghouse_explorer_html(
            REPO_ROOT, REPO_ROOT / "docs", self.profs
        )
        self.assertEqual(html_pass1, html_pass2)
        self.assertNotIn("\t", html_pass1)
        self.assertNotIn("{{INJECT_", html_pass1)
        verify_clearinghouse_html_contracts(html_pass1)

    def test_headless_clearinghouse_core_math_if_engine_present(self) -> None:
        engine = find_js_engine()
        if engine is None:
            return
        kind, bin_path = engine

        with tempfile.TemporaryDirectory() as tmp:
            prof_file = Path(tmp) / "ch_profiles.json"
            harness = Path(tmp) / "harness.js"
            prof_file.write_text(json.dumps(self.ch_profiles), encoding="utf-8")

            core_code = self.core_js_path.read_text(encoding="utf-8")
            loader_expr = (
                f'JSON.parse(require("fs").readFileSync({json.dumps(str(prof_file))}, "utf8"))'
                if kind == "node"
                else f"JSON.parse(readFile({json.dumps(str(prof_file))}))"
            )
            printer = "console.log" if kind == "node" else "print"

            harness.write_text(
                f"{core_code}\n"
                f"const CH_PROFILES = {loader_expr};\n"
                "const C = globalThis.IGW_CLEARINGHOUSE_CORE;\n"
                "if (typeof document !== 'undefined') throw new Error('DOM leaked');\n"
                "const E = C.createClearinghouseEngine(CH_PROFILES);\n"
                "const pool = C.getMcCohortPool(20261124);\n"
                "if (pool.length !== 1000) throw new Error('Expected 1000 MC draws');\n"
                "const expDelta0 = { NZ_Dunedin1972: 0.1005, NZ_GUiNZ2009: 0.1005, FI_FBC1987: 0.0955, SE_SCB1987: 0.0 };\n"
                "for (const pid of Object.keys(CH_PROFILES)) {\n"
                "  E.syncChProfileAndSdgWeights(pid, false);\n"
                "  E.setDcConditionality(0.0, 0.0);\n"
                "  const dc0 = E.computeChDcWedge();\n"
                "  const m0  = E.effShockMult(true, 3);\n"
                "  if (Math.abs(dc0.deltaAmp - expDelta0[pid]) > 1e-6) {\n"
                "    throw new Error('Baseline deltaAmp drift for ' + pid + ': ' + dc0.deltaAmp);\n"
                "  }\n"
                "  if (!(dc0.yExDc2050 < dc0.ySna2050)) throw new Error('Expected Y_ExDC < Y_SNA for ' + pid);\n"
                "  E.setDcConditionality(1.0, 1.0);\n"
                "  const dc1 = E.computeChDcWedge();\n"
                "  const m1  = E.effShockMult(true, 3);\n"
                "  if (!(dc1.s3Amp < dc0.s3Amp && dc1.deltaAmp < dc0.deltaAmp && m1 > m0)) {\n"
                "    throw new Error('DC PPA conditioning failed to expand shock buffer for ' + pid);\n"
                "  }\n"
                "  E.setDcConditionality(0.0, 0.0);\n"
                "  const ag = C.cloneAgents(C.PRESETS.sortition);\n"
                "  const rThin26  = E.runSingleAuction(ag, 1.0, false, false, true, false, 0.0);\n"
                "  const rThick26 = E.runSingleAuction(ag, 1.0, true,  false, true, false, 0.0);\n"
                "  const rThick30 = E.runSingleAuction(ag, 1.0, true,  false, true, false, 0.30);\n"
                "  if (!rThick26.viableClosed || rThin26.viableClosed) throw new Error('2026 Thick/Thin bifurcation violated for ' + pid);\n"
                "  if (!(rThick26.trueCE > rThin26.trueCE && rThick26.trueSolvB > rThin26.trueSolvB)) throw new Error('Welfare/solvency dominance violated for ' + pid);\n"
                "  const kz = E.evalContractZones(rThick26, true, 1.0, 0, 0.60);\n"
                "  if (kz.length !== 15 || !kz.every(k => k.zone !== 'RED')) throw new Error('Unexpected RED contract at lam=0.60 for ' + pid);\n"
                "  const out = E.computeOutturnSeries(rThin26, rThick26, rThick30, 1.0, 0, 0.60);\n"
                "  if (out.thickActive.some(v => v < 0 || v > 100)) throw new Error('Thick outturn out of [0,100] bounds for ' + pid);\n"
                "}\n"
                "E.syncChProfileAndSdgWeights('NZ_Dunedin1972', false);\n"
                "const mc = E.runMonteCarloSimulation({ psiB: 1.0, mcSeed: 20261124, isSeq: false, waveChk: true, fireChk: false, shockIdx: 0, lambdaVal: 0.60 });\n"
                "if (mc.buckets[6].n !== 1000 || mc.buckets[6].tkViab < 800 || mc.buckets[6].thViab > 80 || mc.buckets[6].thMir < 200) {\n"
                "  throw new Error('MC population benchmark out of expected bounds: ' + JSON.stringify(mc.buckets[6]));\n"
                "}\n"
                f"{printer}('HEADLESS_CH_CORE_OK:' + '{kind}');\n",
                encoding="utf-8",
            )
            proc = subprocess.run(
                [str(bin_path), str(harness)], capture_output=True, text=True, check=False
            )
            self.assertEqual(
                proc.returncode, 0, msg=f"Headless {kind} failed:\n{proc.stdout}\n{proc.stderr}"
            )
            self.assertIn(f"HEADLESS_CH_CORE_OK:{kind}", proc.stdout)


if __name__ == "__main__":
    unittest.main()
