"""Automated Wave S3b tests for Policy Mirage 3-layer split and monolith regex retirement."""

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
    build_mirage_explorer_html,
    verify_core_js_purity,
    verify_mirage_html_contracts,
)
from scripts.explorers import (  # noqa: E402
    build_all_explorer_payloads,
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


class TestMirageWaveS3b(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.core_js_path = REPO_ROOT / "web" / "core" / "mirage_core.js"
        cls.sync_py_path = REPO_ROOT / "scripts" / "sync_html_explorers.py"
        cls.bundle = build_all_explorer_payloads(REPO_ROOT)

    def test_sync_html_explorers_has_zero_regex_patching(self) -> None:
        sync_src = self.sync_py_path.read_text(encoding="utf-8")
        self.assertNotIn("import re", sync_src)
        self.assertNotIn("re.sub", sync_src)
        self.assertNotIn("\t", sync_src)
        self.assertLess(len(sync_src.splitlines()), 120)
        self.assertIn("SE_SCB1987", sync_src)
        self.assertIn("Sweden_2025", sync_src)

    def test_mirage_ui_js_and_assembled_html_script_syntax(self) -> None:
        engine = find_js_engine()
        if engine is None:
            return
        kind, bin_path = engine
        ui_js_path = REPO_ROOT / "web" / "views" / "mirage" / "mirage_ui.js"
        html_path = REPO_ROOT / "docs" / "igwelfare_policy_mirage_explorer.html"
        sources = [("mirage_ui.js", ui_js_path.read_text(encoding="utf-8"))]
        if html_path.is_file():
            import re as _re
            raw_html = html_path.read_text(encoding="utf-8")
            for idx, m in enumerate(
                _re.finditer(r"<script(?![^>]*application/json)[^>]*>([\s\S]*?)</script>", raw_html)
            ):
                body = m.group(1).strip()
                if body:
                    sources.append((f"html_script_{idx}", body))

        with tempfile.TemporaryDirectory() as tmp:
            for tag, src in sources:
                js_f = Path(tmp) / f"{tag}.js"
                if kind == "node":
                    js_f.write_text(src, encoding="utf-8")
                    proc = subprocess.run(
                        [str(bin_path), "--check", str(js_f)],
                        capture_output=True,
                        text=True,
                        check=False,
                    )
                else:
                    js_f.write_text(f"new Function({json.dumps(src)});\n", encoding="utf-8")
                    proc = subprocess.run(
                        [str(bin_path), str(js_f)],
                        capture_output=True,
                        text=True,
                        check=False,
                    )
                self.assertEqual(
                    proc.returncode,
                    0,
                    msg=f"JS syntax check failed on {tag}:\n{proc.stdout}\n{proc.stderr}",
                )

    def test_mirage_core_js_dom_and_markup_purity(self) -> None:
        verify_core_js_purity(self.core_js_path)
        with tempfile.TemporaryDirectory() as tmp:
            bad_js = Path(tmp) / "bad_mirage_core.js"
            bad_js.write_text(
                self.core_js_path.read_text(encoding="utf-8")
                + '\nfunction badMarkup() { return "<strong>leak</strong>"; }\n',
                encoding="utf-8",
            )
            with self.assertRaises(AssertionError):
                verify_core_js_purity(bad_js)

    def test_deterministic_linker_idempotence_and_contracts(self) -> None:
        profs = self.bundle["profiles"]
        mir = self.bundle["mirage"]
        html_pass1 = build_mirage_explorer_html(
            REPO_ROOT,
            profs,
            mir["sdg_catalog"],
            mir["rates_cap_camouflage"],
            REPO_ROOT / "output",
        )
        html_pass2 = build_mirage_explorer_html(
            REPO_ROOT,
            profs,
            mir["sdg_catalog"],
            mir["rates_cap_camouflage"],
            REPO_ROOT / "output",
        )
        self.assertEqual(html_pass1, html_pass2)
        self.assertNotIn("\t", html_pass1)
        self.assertNotIn("{{INJECT_", html_pass1)
        verify_mirage_html_contracts(html_pass1)

    def test_headless_mirage_core_math_and_baseline_parity(self) -> None:
        engine = find_js_engine()
        if engine is None:
            return
        kind, bin_path = engine
        mir = self.bundle["mirage"]

        baseline_html = (
            Path.home()
            / "igw_handoffs"
            / "wave_s1_baseline"
            / "html"
            / "igwelfare_policy_mirage_explorer.html"
        )
        baseline_engine_js = ""
        if baseline_html.is_file():
            raw = baseline_html.read_text(encoding="utf-8")
            s_i = raw.find("const IGW_ENGINE = (function() {")
            e_i = raw.find("// PART 4: INTERACTIVE CONTROLLER", s_i)
            if s_i != -1 and e_i != -1:
                baseline_engine_js = raw[s_i:e_i].replace(
                    "const IGW_ENGINE =", "const BASELINE_ENGINE =", 1
                )

        with tempfile.TemporaryDirectory() as tmp:
            payload_file = Path(tmp) / "mirage_payloads.json"
            harness = Path(tmp) / "harness.js"
            payload_file.write_text(
                json.dumps(
                    {
                        "profileSpecs": mir["profile_specs"],
                        "channelImpacts": mir["channel_impacts"],
                        "eraCatalog": mir["era_catalog"],
                        "ratesCapSpec": mir["rates_cap_camouflage"],
                        "sdgCatalog": mir["sdg_catalog"],
                        "consolidatedReality": mir["consolidated_reality"],
                    }
                ),
                encoding="utf-8",
            )

            core_code = self.core_js_path.read_text(encoding="utf-8")
            loader_expr = (
                f'JSON.parse(require("fs").readFileSync({json.dumps(str(payload_file))}, "utf8"))'
                if kind == "node"
                else f"JSON.parse(readFile({json.dumps(str(payload_file))}))"
            )
            printer = "console.log" if kind == "node" else "print"

            parity_block = ""
            if baseline_engine_js:
                parity_block = (
                    f"{baseline_engine_js}\n"
                    "for (const prof of ['Dunedin_22', 'MetroSqueeze_GUiNZ', 'Finland_2025', 'Sweden_2025']) {\n"
                    "  for (const expr of ['ss0', 'coalition_2026', 'road_not_taken', 'ss1', 'ss2', 'hole_2026_ss2']) {\n"
                    "    const st = E.parsePolicyExpression(expr, null, 20, 'sustained').itemState;\n"
                    "    const uV = E.stateToUVec(st);\n"
                    "    for (const sdgFlag of [false, true]) {\n"
                    "      E.setSdgFeedback(sdgFlag); BASELINE_ENGINE.setSdgFeedback(sdgFlag);\n"
                    "      E.setDcConditionality(true, 0.40, 0.60); BASELINE_ENGINE.setDcConditionality(true, 0.40, 0.60);\n"
                    "      const L1 = E.evalVectorLedger(uV, prof, 20, 'sustained');\n"
                    "      const L0 = BASELINE_ENGINE.evalVectorLedger(uV.slice(0, BASELINE_ENGINE.CATALOG.length), prof, 20, 'sustained');\n"
                    "      if (L1.pv25 !== L0.pv25 || L1.obegal4Yr !== L0.obegal4Yr || L1.sdgPV25 !== L0.sdgPV25 || L1.debtYr60Pct !== L0.debtYr60Pct) {\n"
                    "        throw new Error('0-ULP drift vs baseline on ' + prof + ' / ' + expr);\n"
                    "      }\n"
                    "    }\n"
                    "  }\n"
                    "}\n"
                    "E.setSdgFeedback(false); E.setDcConditionality(false, 0.0, 0.0);\n"
                )

            harness.write_text(
                f"{core_code}\n"
                f"const PAY = {loader_expr};\n"
                "if (typeof document !== 'undefined') throw new Error('DOM leaked');\n"
                "const E = globalThis.IGW_MIRAGE_CORE.createMirageEngine(PAY);\n"
                f"{parity_block}"
                "for (const prof of ['Dunedin_22', 'MetroSqueeze_GUiNZ', 'Finland_2025', 'Sweden_2025']) {\n"
                "  const zU = new Array(E.CATALOG.length).fill(0.0);\n"
                "  const Lz = E.evalVectorLedger(zU, prof, 20, 'sustained');\n"
                "  if (Math.abs(Lz.pv25) > 1e-12 || Math.abs(Lz.obegal4Yr) > 1e-12) {\n"
                "    throw new Error('Non-zero SS0 baseline perturbation for ' + prof);\n"
                "  }\n"
                "  const stCoal = E.parsePolicyExpression('coalition_2026', null, 20, 'sustained').itemState;\n"
                "  const stSs2  = E.parsePolicyExpression('ss2', null, 20, 'sustained').itemState;\n"
                "  const stUnbk = E.parsePolicyExpression('+c77, +c78', null, 20, 'sustained').itemState;\n"
                "  const Lcoal = E.evalVectorLedger(E.stateToUVec(stCoal), prof, 20, 'sustained');\n"
                "  const Lss2  = E.evalVectorLedger(E.stateToUVec(stSs2),  prof, 20, 'sustained');\n"
                "  const Lunbk = E.evalVectorLedger(E.stateToUVec(stUnbk), prof, 20, 'sustained');\n"
                "  const minShare = (prof === 'Finland_2025') ? 0.55 : 0.90;\n"
                "  if (!(Lss2.pv25 > 0 && Lcoal.pv25 < 0 && Lss2.ss2FundedShare >= minShare && Lss2.ss2FundedShare > Lunbk.ss2FundedShare + 0.50)) {\n"
                "    throw new Error('Sign/backing invariant failed for ' + prof + ': pv25=' + Lss2.pv25 + ', coal=' + Lcoal.pv25 + ', share=' + Lss2.ss2FundedShare + ', unbk=' + Lunbk.ss2FundedShare);\n"
                "  }\n"
                "  const culp = E.evalCulpritSplit(Lss2, 42);\n"
                "  if (culp.shNum + culp.shDen !== 100) throw new Error('Culprit shares must sum to 100');\n"
                "  E.setRatesCapCamouflage(true);\n"
                "  const lrM = E.computeLocalRatesAndCamouflageMetrics(prof, stCoal);\n"
                "  if (!lrM || !lrM.rcOn || !(lrM.cons56 >= lrM.head56)) throw new Error('Rates-cap camouflage failed for ' + prof);\n"
                "  E.setRatesCapCamouflage(false);\n"
                "  for (const arm of [1, 2, 3]) {\n"
                "    const peM = E.computePayeArmMetrics(prof, stSs2, Lss2, arm);\n"
                "    if (!peM || peM.ratesNew.length < 5) throw new Error('PAYE arm ' + arm + ' failed for ' + prof);\n"
                "  }\n"
                "  const vf = E.computeConsolidatedRealityMetrics(PAY.consolidatedReality, prof, true, 'estonian', 0.5, 0.5);\n"
                "  if (!vf || vf.P.mandates.length !== 4) throw new Error('View F metrics failed for ' + prof);\n"
                "}\n"
                "const tgtKey = E.getEraStepperTargets('era_key_2008_2012');\n"
                "const tgtEng = E.getEraStepperTargets('era_english_2013_2017');\n"
                "if (tgtKey.ltfmVintage !== 'LTFM_2006' || tgtEng.ltfmVintage !== 'LTFM_2013' || tgtEng.priorId !== 'era_key_2008_2012') {\n"
                "  throw new Error('Key 2008-12 / English 2013-17 split & LTFM vintage binding mismatch');\n"
                "}\n"
                "const pK03 = E.CODE_TO_POS[103];\n"
                "const optsK03 = E.getRowPolarityOptions(pK03, tgtEng, 0);\n"
                "if (optsK03.length !== 3 || !optsK03[0].isNext || !optsK03[1].isPrior || !optsK03[2].isEnact) {\n"
                "  throw new Error('K03 polarity-centered provenance pips mismatch on English 2013-17');\n"
                "}\n"
                "const uEng = E.getEraUVec('era_english_2013_2017');\n"
                "E.setActiveLtfmVintage('LTFM_2013');\n"
                "const Leng2013 = E.evalVectorLedger(uEng, 'MetroSqueeze_GUiNZ', 20, 'sustained');\n"
                "E.setActiveLtfmVintage('LTFM_2025');\n"
                "const Leng2025 = E.evalVectorLedger(uEng, 'MetroSqueeze_GUiNZ', 20, 'sustained');\n"
                "if (!(Leng2013.debtBase[0] < 30.0 && Leng2025.debtBase[0] > 38.0 && Math.abs(Leng2013.pv25 - Leng2025.pv25) > 1.0)) {\n"
                "  throw new Error('Match Era LTFM (2013) vs Lock 2025 LTFM trajectory/baked-carryover separation failed');\n"
                "}\n"
                "const uKey = E.getEraUVec('era_key_2008_2012');\n"
                "const Lk06 = E.evalVectorLedger(uKey, 'MetroSqueeze_GUiNZ', 20, 'sustained', 'LTFM_2006');\n"
                "const Lk09 = E.evalVectorLedger(uKey, 'MetroSqueeze_GUiNZ', 20, 'sustained', 'LTFM_2009');\n"
                "if (!(tgtKey.shockLtfmVintage === 'LTFM_2009' && Lk09.debtBase[0] > Lk06.debtBase[0] + 10.0 && Lk09.debtBaseYr60Pct > Lk06.debtBaseYr60Pct + 50.0)) {\n"
                "  throw new Error('Key 2006 Pre-Shock vs 2009 Post-GFC Shock LTFM separation failed');\n"
                "}\n"
                "const tgtArd = E.getEraStepperTargets('era_ardern_2017_2023');\n"
                "const uArdLtfm = E.getEraUVec('era_ardern_2017_2023');\n"
                "const La16 = E.evalVectorLedger(uArdLtfm, 'MetroSqueeze_GUiNZ', 20, 'sustained', 'LTFM_2016');\n"
                "const La21 = E.evalVectorLedger(uArdLtfm, 'MetroSqueeze_GUiNZ', 20, 'sustained', 'LTFM_2021');\n"
                "const v21 = E.getLtfmVintageSpec('LTFM_2021');\n"
                "if (!(tgtArd.shockLtfmVintage === 'LTFM_2021' && v21.pairedShockCodeNum === 306 && La21.debtBase[0] > La16.debtBase[0] + 8.0 && Math.abs(La21.pv25 - La16.pv25) > 1.0)) {\n"
                "  throw new Error('Ardern 2016 Pre-COVID vs 2021 Post-COVID (A06) LTFM separation failed');\n"
                "}\n"
                "E.setActiveLtfmVintage('LTFM_2013');\n"
                "const stEngS = E.parsePolicyExpression('era_english_2013_2017', null, 20, 'sustained').itemState;\n"
                "const b2013 = E.getLtfmVintageSpec('LTFM_2013').bakedByCodeNum || {};\n"
                "const uEngS = E.stateToUVec(stEngS);\n"
                "const actEng = E.CATALOG.map((c, i) => Math.abs(uEngS[i] - (Number(b2013[String(c.codeNum)]) || 0)) > 1e-9 ? i : -1).filter(i => i >= 0);\n"
                "const siloEng2013 = [1,2,3,4].reduce((acc, ln) => acc + E.evalSubset(actEng.filter(i => E.CATALOG[i].lane === ln), stEngS, 'lens4', false, 'MetroSqueeze_GUiNZ', 20, 'sustained', 42).val, 0.0);\n"
                "E.setActiveLtfmVintage('LTFM_2025');\n"
                "const stLuxM = E.parsePolicyExpression('era_luxon_coalition_2023_2026', null, 20, 'sustained').itemState;\n"
                "const LluxM = E.evalVectorLedger(E.stateToUVec(stLuxM), 'Dunedin_22', 20, 'sustained');\n"
                "if (!(siloEng2013 > 20.0 && LluxM.netMigDeltaK > -22.0 && LluxM.netMigDeltaK < -12.0)) {\n"
                "  throw new Error('Vintage silo carryover or outflow saturation check failed: siloEng=' + siloEng2013 + ', luxMig=' + LluxM.netMigDeltaK);\n"
                "}\n"
                "const tgtLux = E.getEraStepperTargets('era_luxon_coalition_2023_2026');\n"
                "const pE03 = E.CODE_TO_POS[203];\n"
                "const optsE03 = E.getRowPolarityOptions(pE03, tgtLux, 0.5);\n"
                "if (optsE03.length !== 4 || Math.abs(optsE03[2].sVal - 0.5) > 1e-9 || !optsE03[2].isEnact) {\n"
                "  throw new Error('E03 half-step (+0.5) polarity pill mismatch on Luxon');\n"
                "}\n"
                "const uArdEnact = E.getEraUVec('era_ardern_2017_2023');\n"
                "const swArd0 = E.evaluateLiveEraSwitchingTelemetry('era_ardern_2017_2023', uArdEnact);\n"
                "if (!(swArd0.activeStep.totalWindDownSunkB > 0.5 && swArd0.activeStep.totalJobLossFte > 4000 && !swArd0.isModifiedFromEnacted)) {\n"
                "  throw new Error('Ardern enacted transition telemetry failed to measure u_prior -> u_enacted');\n"
                "}\n"
                "const pK02 = E.CODE_TO_POS[102];\n"
                "const uArdKeepK02E03 = uArdEnact.slice();\n"
                "uArdKeepK02E03[pK02] = 1.0;\n"
                "uArdKeepK02E03[pE03] = 1.0;\n"
                "const swArd1 = E.evaluateLiveEraSwitchingTelemetry('era_ardern_2017_2023', uArdKeepK02E03);\n"
                "if (!(swArd1.isModifiedFromEnacted && swArd1.deltaVsEnacted.windDownSunkB < -0.70 && swArd1.deltaVsEnacted.jobLossFte < -5000 && swArd1.deltaChainWhipsawVsEraEnactedB < -1.0)) {\n"
                "  throw new Error('Toggling K02 & E03 on Ardern failed to update Line 1 step delta and Line 2 chain whipsaw');\n"
                "}\n"
                "const swKeep = E.evaluateLiveEraSwitchingTelemetry('era_ardern_keep2017_counterfactual', E.getEraUVec('era_ardern_keep2017_counterfactual'));\n"
                "if (Math.abs(swKeep.liveAvoidableSunkB) > 1e-12 || Math.abs(swKeep.liveAvoidableFte) > 1e-9) {\n"
                "  throw new Error('Keep-2017 counterfactual era must match Durable Keep-2017 Path with 0 avoidable excess');\n"
                "}\n"
                f"{printer}('HEADLESS_MIRAGE_CORE_OK:' + '{kind}');\n",
                encoding="utf-8",
            )
            proc = subprocess.run(
                [str(bin_path), str(harness)], capture_output=True, text=True, check=False
            )
            self.assertEqual(
                proc.returncode, 0, msg=f"Headless {kind} failed:\n{proc.stdout}\n{proc.stderr}"
            )
            self.assertIn(f"HEADLESS_MIRAGE_CORE_OK:{kind}", proc.stdout)


    def test_three_page_presentation_tabs_and_state_isolation(self) -> None:
        import re as _re

        profs = self.bundle["profiles"]
        mir = self.bundle["mirage"]
        html = build_mirage_explorer_html(
            REPO_ROOT,
            profs,
            mir["sdg_catalog"],
            mir["rates_cap_camouflage"],
            REPO_ROOT / "output",
        )
        nav_btns = _re.findall(
            r'<button[^>]*class="nav-tab(?:\s+active)?"[^>]*>(.*?)</button>',
            html,
            flags=_re.S,
        )
        self.assertEqual(len(nav_btns), 3)
        self.assertIn("Contemporary Policy Explorer", nav_btns[0])
        self.assertIn("Historical Era &amp; Whipsaw Explorer", nav_btns[1])
        self.assertIn("Policy Algebra", nav_btns[2])
        for pg in (1, 2, 3):
            self.assertIn(f'data-page="{pg}"', html)

        self.assertEqual(html.count('id="workbenchPane"'), 1)
        self.assertEqual(html.count('id="readmePane"'), 1)
        self.assertEqual(html.count('id="mainVizCanvas"'), 1)
        self.assertEqual(html.count('id="lanesSidebarContainer"'), 1)
        self.assertEqual(html.count('id="pmEraExplorerCard"'), 1)
        self.assertIn('id="pmEraExplorerCard" style="display:none;"', html)

        ui_js_path = REPO_ROOT / "web" / "views" / "mirage" / "mirage_ui.js"
        ui_src = ui_js_path.read_text(encoding="utf-8")
        for token in (
            "const pageSnapshots =",
            "contemporary:",
            "historical:",
            "function switchToPage(",
            "c.codeNum < 100",
            'IGW_ENGINE.setActiveLtfmVintage("LTFM_2025")',
        ):
            self.assertIn(token, ui_src)

        node_bin = shutil.which("node")
        if node_bin:
            proc = subprocess.run(
                [node_bin, "--check", str(ui_js_path)],
                capture_output=True,
                text=True,
                check=False,
            )
            self.assertEqual(
                proc.returncode,
                0,
                msg=f"node --check failed on mirage_ui.js:\n{proc.stdout}\n{proc.stderr}",
            )


if __name__ == "__main__":
    unittest.main()
