#!/usr/bin/env python3
"""
Deterministically generate docs/DATA_DICTIONARY.md from schemas/data_dictionary.yaml.
Supports --check to verify zero drift without modifying files on disk.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path
from typing import Any

import yaml

try:
    YAML_LOADER = yaml.CSafeLoader
except AttributeError:
    YAML_LOADER = yaml.SafeLoader


REPO_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SCHEMA_PATH = REPO_ROOT / "schemas" / "data_dictionary.yaml"
DEFAULT_OUT_MD = REPO_ROOT / "docs" / "DATA_DICTIONARY.md"


def esc(val: Any) -> str:
    text = str(val).replace("\n", " ").strip()
    return text.replace("|", "\\|")


def code_list(items: list[Any], max_items: int | None = None) -> str:
    if not items:
        return "—"
    shown = items if max_items is None else items[:max_items]
    rendered = ", ".join(f"`{esc(x)}`" for x in shown)
    if max_items is not None and len(items) > max_items:
        rendered += f", … (+{len(items) - max_items} more)"
    return rendered


def render_markdown(schema: dict[str, Any]) -> str:
    lines: list[str] = []
    ver = schema.get("schema_version", "1.0.0")

    lines.extend([
        "# IGWelfare Canonical Data Dictionary",
        "",
        "> **Auto-Generated Artifact (Zero-Drift Contract):** Generated deterministically from "
        "`schemas/data_dictionary.yaml` via `python3 scripts/generate_data_dictionary_md.py` "
        "and verified by `python3 scripts/validate_data_dictionary.py`. Edit `schemas/data_dictionary.yaml` "
        "rather than patching this file by hand.",
        "",
        f"**Schema Version:** `{esc(ver)}`",
        "",
        "## Contents",
        "",
        "1. [Profiles Registry & Inheritance Hierarchy](#1-profiles-registry--inheritance-hierarchy)",
        "2. [Monetary Scaling & Spatial Topology Contracts](#2-monetary-scaling--spatial-topology-contracts)",
        "3. [Sovereign Capability & OECD Frascati Registry (Seam 5a)](#3-sovereign-capability--oecd-frascati-registry-seam-5a)",
        "4. [Layer 1: Profile YAML Schema](#4-layer-1-profile-yaml-schema)",
        "5. [Layer 2: Exported Ledger CSV Registry](#5-layer-2-exported-ledger-csv-registry)",
        "6. [Layer 3: Explorer JSON Payload Contract](#6-layer-3-explorer-json-payload-contract)",
        "",
    ])

    # --- Section 1: Profiles Registry ---
    reg = schema["profiles_registry"]
    lines.extend([
        "## 1. Profiles Registry & Inheritance Hierarchy",
        "",
        "### Canonical Active Profiles",
        "",
        "| `Profile_ID` | `Legacy_Alias` | `Inherits_From` | Country | Currency | Primate Region | Wellbeing Spec |",
        "| :--- | :--- | :--- | :--- | :---: | :--- | :--- |",
    ])
    for pid, meta in reg["canonical_profiles"].items():
        parent = f"`{meta['inherits_from']}`" if meta.get("inherits_from") else "—"
        curr = f"`{meta['currency_iso']}` (`{esc(meta['currency_symbol'])}`)"
        lines.append(
            f"| `{pid}` | `{meta['legacy_alias']}` | {parent} | {esc(meta['country_name'])} (`{meta['country_code']}`) "
            f"| {curr} | `{meta['primate_region_id']}` | `{meta['wellbeing_yaml']}` |"
        )

    lines.extend([
        "",
        "### Historical Parent & Template Profiles",
        "",
        "| `Profile_ID` | Role | `Legacy_Alias` | Country | Currency | Primate Region | Policy Bundle Catalog |",
        "| :--- | :--- | :--- | :--- | :---: | :--- | :--- |",
    ])
    for pid, meta in reg.get("historical_parent_profiles", {}).items():
        lines.append(
            f"| `{pid}` | Historical Parent | `{meta['legacy_alias']}` | {esc(meta['country_name'])} (`{meta['country_code']}`) "
            f"| `{meta['currency_iso']}` | `{meta['primate_region_id']}` | `{meta.get('policy_bundle_catalog_era', '—')}` |"
        )
    for tpid in reg.get("template_profiles", []):
        lines.append(f"| `{tpid}` | Scaffolding Template | `Dunedin_22` | New Zealand (`NZ`) | `NZD` | `Auckland` | `v2_c01_c78` |")

    inh = schema["scaling_and_topology_contracts"]["inheritance_contract"]
    lines.extend([
        "",
        "**Inheritance Resolution Rules:**",
        f"* **Parent Pointer:** `{inh['parent_key']}` in `profile.yaml`.",
        f"* **Section Merge:** {esc(inh['profile_yaml_merge'])}",
        f"* **Companion YAML Fallback:** {esc(inh['companion_file_fallback'])}",
        f"* **Allowed Currency Enums:** {code_list(reg['allowed_currency_enums'])}",
        "",
    ])

    # --- Section 2: Monetary Scaling & Spatial Topology ---
    stc = schema["scaling_and_topology_contracts"]
    mon = stc["monetary_scaling"]
    topo = stc["spatial_topology"]
    lines.extend([
        "## 2. Monetary Scaling & Spatial Topology Contracts",
        "",
        "### Monetary Base Anchors (`profile.yaml -> Monetary`)",
        "",
        "| Field | Type | Unit Basis | Description |",
        "| :--- | :---: | :--- | :--- |",
    ])
    for fname, fmeta in mon["base_fields"].items():
        lines.append(f"| `{fname}` | `{fmeta['type']}` | `{esc(fmeta['unit'])}` | {esc(fmeta['description'])} |")

    lines.extend([
        "",
        "### Ledger Unit Suffix Tokens",
        "",
        "| Token | Meaning |",
        "| :--- | :--- |",
    ])
    for tok, desc in mon["ledger_unit_tokens"].items():
        lines.append(f"| `{tok}` | {esc(desc)} |")

    lines.extend([
        "",
        "### Spatial Topology (`5reg <-> 4reg` Linear Projection)",
        "",
        f"* **5-Region Basis (`regions_5reg.csv`):** {code_list(topo['regions_5reg_template'])}",
        f"* **4-Region Folded Basis (`regions.csv`):** {code_list(topo['regions_4reg_template'])}",
        f"* **Rollup Scopes:** {code_list(topo['rollup_aggregates'])}",
        f"* **5-to-4 Fold Rule:** {esc(topo['projection_contract']['five_to_four_fold'])}",
        f"* **Urban Rollup Rule:** {esc(topo['projection_contract']['urban_rollup'])}",
        "",
    ])

    # --- Section 3: Sovereign Capability & OECD Frascati Registry ---
    sc = schema["sovereign_capability_and_frascati_registry"]
    guards = sc["architectural_guardrails"]
    fb_flag = guards["default_feedback_flag"]
    lines.extend([
        "## 3. Sovereign Capability & OECD Frascati Registry (Seam 5a)",
        "",
        esc(sc["description"]),
        "",
        "**Architectural Guardrails:**",
        f"* **5D Bellman Core State Mutation Allowed:** `{guards['bellman_5d_state_mutation_allowed']}`",
        f"* **Preserve `19/19` 0-ULP Cross-Country Deep-Parameter Lock:** `{guards['preserve_19_of_19_0ulp_deep_param_lock']}`",
        f"* **Default Evaluation Mode:** `{guards['default_mode']}` (`{fb_flag['field']} = {fb_flag['default']}`)",
        f"* **Structural Promotion Gate:** `{esc(guards['structural_promotion_gate'])}`",
        "",
        "### Existing `Innovation_Ledger_Baseline` & Seam 5a Anchors",
        "",
        "| Source YAML & Block | Field | Frascati / Seam Code | Unit | Calibrated / Twin Status | Primary `.m` Consumers |",
        "| :--- | :--- | :--- | :---: | :--- | :--- |",
    ])
    efm = sc["existing_fields_map"]
    block_labels = {
        "profile_yaml_Innovation_Ledger_Baseline": "`profile.yaml` (`Innovation_Ledger_Baseline`)",
        "exergy_and_ndc_External_SOE_And_Defence": "`sectors/exergy_and_ndc.yaml` (`External_SOE_And_Defence`)",
        "resilience_and_shocks_Coupled_Hysteresis_Overlay": "`sectors/resilience_and_shocks.yaml` (`Coupled_Hysteresis_Overlay`)",
    }
    for bkey, fields_dict in efm.items():
        blabel = block_labels.get(bkey, f"`{bkey}`")
        for fname, fmeta in fields_dict.items():
            code_tag = fmeta.get("frascati_code") or fmeta.get("seam_id", "—")
            if "calibrated_values" in fmeta:
                cv = fmeta["calibrated_values"]
                status_str = ", ".join(f"{k}: `{v}`" for k, v in cv.items())
            else:
                status_str = esc(fmeta.get("status_across_twins") or fmeta.get("stage_mapping", "Present"))
            consumers_str = code_list(fmeta.get("consumers", []))
            lines.append(f"| {blabel} | `{fname}` | `{esc(code_tag)}` | `{esc(fmeta['unit'])}` | {status_str} | {consumers_str} |")

    lines.extend([
        "",
        "### Three-Stage OECD Frascati Series Pipeline (Declarative Extension Slots)",
        "",
        "| Pipeline Stage | TRL Band | Functional Role | Current Twin Status | Declarative Optional YAML Fields |",
        "| :--- | :---: | :--- | :--- | :--- |",
    ])
    for sname, smeta in sc["three_stage_frascati_pipeline"].items():
        opt_fields = list(smeta.get("proposed_yaml_fields", {}).keys())
        lines.append(
            f"| `{sname}` | `{esc(smeta['trl_band'])}` | {esc(smeta['role'])} "
            f"| {esc(smeta['status'])} | {code_list(opt_fields)} |"
        )
    lines.append("")

    # --- Section 4: Layer 1 Profile YAML Schema ---
    lines.extend([
        "## 4. Layer 1: Profile YAML Schema",
        "",
        "Profile directory root: `profiles/<Profile_ID>/`.",
        "",
        "### `profile.yaml` Sections",
        "",
        f"* **Required Top-Level Scalars:** {code_list(schema['profile_layer']['files']['profile.yaml']['resolved_top_level_scalars']['required'])}",
        f"* **Optional Top-Level Scalars:** {code_list(schema['profile_layer']['files']['profile.yaml']['resolved_top_level_scalars']['optional'])}",
        "",
        "| Section | Presence | Req / Opt Fields | Unit & Scaling Basis | Field Inventory |",
        "| :--- | :--- | :---: | :--- | :--- |",
    ])
    prof_sections = schema["profile_layer"]["files"]["profile.yaml"]["sections"]
    for sname, smeta in prof_sections.items():
        req_f = smeta.get("required_fields", [])
        opt_f = smeta.get("optional_fields", [])
        counts = f"`{len(req_f)}` / `{len(opt_f)}`"
        inv = code_list(req_f)
        if opt_f:
            inv += f" *(opt: {code_list(opt_f)})*"
        lines.append(
            f"| `{sname}` | `{smeta['presence']}` | {counts} | {esc(smeta.get('unit_basis', '—'))} | {inv} |"
        )

    lines.extend([
        "",
        "### Companion Profile YAMLs (`policies/`, `schedules/`, `sectors/`, `wellbeing/`)",
        "",
        "| Relative YAML File | Presence Contract | Top-Level Sections / Keys | Total Required Fields |",
        "| :--- | :--- | :--- | :---: |",
    ])
    for fname, fmeta in schema["profile_layer"]["files"].items():
        if fname == "profile.yaml":
            continue
        pres = fmeta.get("presence", "required_resolved")
        if "sections" in fmeta:
            sec_names = list(fmeta["sections"].keys())
            n_req = len(fmeta.get("required_top_level_scalars", [])) + sum(
                len(sd.get("required_fields", [])) for sd in fmeta["sections"].values()
            )
            keys_col = code_list(fmeta.get("required_top_level_scalars", []) + sec_names)
        elif "required_sections" in fmeta:
            sec_names = list(fmeta["required_sections"].keys())
            bundles = fmeta.get("canonical_core_bundles", [])
            n_req = sum(len(sd.get("required_fields", [])) for sd in fmeta["required_sections"].values()) + len(bundles)
            keys_col = f"{code_list(sec_names)} + `{len(bundles)}` core policy bundles"
        else:
            tkeys = fmeta.get("required_top_level_keys", [])
            n_req = len(tkeys)
            keys_col = code_list(tkeys)
        lines.append(f"| `{fname}` | `{pres}` | {keys_col} | `{n_req}` |")
    lines.append("")

    # --- Section 5: Layer 2 Exported Ledger CSV Registry ---
    csv_layer = schema["ledger_csv_layer"]
    lines.extend([
        "## 5. Layer 2: Exported Ledger CSV Registry",
        "",
        "Exported ledger directory root: `output/<Profile_ID>/`.",
        "",
        "### Epistemic Tier Definitions",
        "",
        "| Tier | Accounting & Structural Scope |",
        "| :---: | :--- |",
    ])
    for tcode, tdesc in csv_layer["epistemic_tiers"].items():
        lines.append(f"| `{tcode}` | {esc(tdesc)} |")

    lines.extend([
        "",
        "### Filename & Column Expansion Macros",
        "",
        "| Macro Token | Allowed Expansions / Meaning |",
        "| :--- | :--- |",
    ])
    for ph, desc in csv_layer["filename_placeholders"].items():
        lines.append(f"| `{esc(ph)}` | {esc(desc)} |")
    for mtok, vals in csv_layer["column_token_macros"].items():
        lines.append(f"| `{esc(mtok)}` | {code_list(vals)} |")

    lines.extend([
        "",
        f"### Canonical Tables Registry (`{len(csv_layer['tables'])}` Registered Schemas)",
        "",
        "| Registry ID | Filename Pattern | Tier | Producer `.m` Module | Primary Key(s) |Cols| Explorer Consumers |",
        "| :--- | :--- | :---: | :--- | :--- | :---: | :--- |",
    ])
    for tid, tspec in csv_layer["tables"].items():
        prod = f"`{tspec['producer']}`" if tspec.get("producer") != "auto_scan" else "`auto_scan`"
        pks = code_list(tspec.get("pk", []))
        base_cols = tspec.get("cols", [])
        alt_vars = tspec.get("alt_cols_variants", {})
        if not base_cols and tspec.get("on_demand_only"):
            col_str = "`on-demand`"
        elif alt_vars:
            alt_lens = "/".join(str(len(v)) for v in alt_vars.values())
            col_str = f"`{len(base_cols)}` (`{alt_lens}`)"
        else:
            col_str = f"`{len(base_cols)}`"
        exps = code_list(tspec.get("explorers", []))
        lines.append(
            f"| `{tid}` | `{esc(tspec['pattern'])}` | `{tspec['tier']}` | {prod} | {pks} | {col_str} | {exps} |"
        )
    lines.append("")

    # --- Section 6: Layer 3 Explorer JSON Payload Contract ---
    exp_layer = schema["explorer_payload_layer"]
    lines.extend([
        "## 6. Layer 3: Explorer JSON Payload Contract",
        "",
        f"* **Canonical Profile IDs (`profiles`, `sankey`, `clearinghouse`):** {code_list(exp_layer['canonical_profile_ids'])}",
        f"* **Canonical Legacy Aliases (`mirage`):** {code_list(exp_layer['canonical_legacy_aliases'])}",
        f"* **Country Codes (`sdg_catalog`):** {code_list(exp_layer['canonical_country_codes'])}",
        f"* **Sankey 5-Epoch Keys:** {code_list(exp_layer['sankey_epoch_keys'])}",
        f"* **Optional Per-Profile MATLAB Bridge JSON:** `{exp_layer['matlab_bridge_artifact']['optional_per_profile_json']}` "
        f"(produced by `{exp_layer['matlab_bridge_artifact']['producer']}`)",
        "",
        "| Bundle Key | Layer 1 Python Builder | Target Standalone HTML | Embedded `<script type=\"application/json\">` IDs | Top-Level Payload Keys |",
        "| :--- | :--- | :--- | :--- | :--- |",
    ])
    for bname, bspec in exp_layer["bundles"].items():
        bmod = f"`{bspec['builder_module']}`"
        thtml = f"`{bspec['target_html']}`" if bspec.get("target_html") else "*(shared upstream loader)*"
        sids = code_list(bspec.get("embedded_script_ids", []))
        tkeys = code_list(bspec.get("required_top_keys") or bspec.get("required_profile_keys", []))
        lines.append(f"| `{bname}` | {bmod} | {thtml} | {sids} | {tkeys} |")
    lines.append("")

    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate docs/DATA_DICTIONARY.md from schemas/data_dictionary.yaml.")
    parser.add_argument("--schema", type=Path, default=DEFAULT_SCHEMA_PATH, help="Path to data_dictionary.yaml")
    parser.add_argument("--output", type=Path, default=DEFAULT_OUT_MD, help="Path to output DATA_DICTIONARY.md")
    parser.add_argument("--check", action="store_true", help="Verify docs/DATA_DICTIONARY.md is up-to-date without writing")
    args = parser.parse_args()

    with args.schema.open("r", encoding="utf-8") as fh:
        schema = yaml.load(fh, Loader=YAML_LOADER)

    rendered = render_markdown(schema)
    if "\t" in rendered:
        print("FAIL: Generated Markdown contains literal tab characters.", file=sys.stderr)
        return 1

    if args.check:
        if not args.output.is_file():
            print(f"DRIFT DETECTED: {args.output} does not exist. Run python3 scripts/generate_data_dictionary_md.py", file=sys.stderr)
            return 1
        current = args.output.read_text(encoding="utf-8")
        if current != rendered:
            print(
                f"DRIFT DETECTED: {args.output} is out of sync with {args.schema}. "
                "Re-run python3 scripts/generate_data_dictionary_md.py",
                file=sys.stderr,
            )
            return 1
        print(f"OK: {args.output.relative_to(REPO_ROOT)} is in exact sync with {args.schema.relative_to(REPO_ROOT)}.")
        return 0

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(rendered, encoding="utf-8")
    n_lines = rendered.count("\n")
    print(f"Generated {args.output.relative_to(REPO_ROOT)} ({n_lines} lines).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
