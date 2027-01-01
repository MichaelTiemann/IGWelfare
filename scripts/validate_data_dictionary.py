#!/usr/bin/env python3
"""
Validate IGWelfare profiles, exported ledger CSVs, Sovereign Capability /
OECD Frascati Seam 5a anchors, and Layer 1 Explorer JSON payloads against
schemas/data_dictionary.yaml.
"""

from __future__ import annotations

import argparse
import csv
import json
import re
import sys
import time
from pathlib import Path
from typing import Any

import yaml

try:
    YAML_LOADER = yaml.CSafeLoader
except AttributeError:
    YAML_LOADER = yaml.SafeLoader


REPO_ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SCHEMA_PATH = REPO_ROOT / "schemas" / "data_dictionary.yaml"


_YAML_CACHE: dict[Path, dict[str, Any]] = {}


def load_yaml_file(path: Path) -> dict[str, Any]:
    cached = _YAML_CACHE.get(path)
    if cached is not None:
        return cached
    with path.open("r", encoding="utf-8") as fh:
        data = yaml.load(fh, Loader=YAML_LOADER)
    if data is None:
        data = {}
    if not isinstance(data, dict):
        raise ValueError(f"Expected top-level YAML mapping in {path}, got {type(data).__name__}")
    _YAML_CACHE[path] = data
    return data


def merge_profile_dicts(parent: dict[str, Any], child: dict[str, Any]) -> dict[str, Any]:
    merged = dict(parent)
    for k, v in child.items():
        if isinstance(v, dict) and isinstance(merged.get(k), dict):
            merged[k] = merge_profile_dicts(merged[k], v)
        else:
            merged[k] = v
    return merged


def resolve_companion_yaml(profiles_dir: Path, pid: str, parent_id: str | None, rel_path: str) -> Path | None:
    direct = profiles_dir / pid / rel_path
    if direct.is_file():
        return direct
    if parent_id:
        inherited = profiles_dir / parent_id / rel_path
        if inherited.is_file():
            return inherited
    return None


def resolve_profile_csv(profiles_dir: Path, pid: str, parent_id: str | None, csv_name: str) -> Path | None:
    clean_name = str(csv_name).strip().strip('"').strip("'")
    candidates = [
        profiles_dir / pid / clean_name,
        profiles_dir / pid / "data" / clean_name,
        profiles_dir / pid / "schedules" / clean_name,
        profiles_dir / pid / "policies" / clean_name,
    ]
    if parent_id:
        candidates.extend([
            profiles_dir / parent_id / clean_name,
            profiles_dir / parent_id / "data" / clean_name,
            profiles_dir / parent_id / "schedules" / clean_name,
            profiles_dir / parent_id / "policies" / clean_name,
        ])
    for cand in candidates:
        if cand.is_file():
            return cand
    return None


def validate_profile_layer(
    repo_root: Path,
    schema: dict[str, Any],
    errors: list[str],
    warnings: list[str],
) -> tuple[dict[str, dict[str, Any]], str]:
    profiles_dir = repo_root / "profiles"
    reg = schema["profiles_registry"]
    canonical_reg: dict[str, dict[str, Any]] = reg["canonical_profiles"]
    historical_reg: dict[str, dict[str, Any]] = reg.get("historical_parent_profiles", {})
    template_ids: list[str] = reg.get("template_profiles", [])
    allowed_currencies = set(reg["allowed_currency_enums"])
    primate_aliases = schema["scaling_and_topology_contracts"]["spatial_topology"]["projection_contract"]["primate_aliases"]
    p_layer = schema["profile_layer"]["files"]

    raw_profiles: dict[str, dict[str, Any]] = {}
    all_pids = list(historical_reg.keys()) + list(canonical_reg.keys()) + list(template_ids)
    for pid in all_pids:
        p_path = profiles_dir / pid / "profile.yaml"
        if not p_path.is_file():
            errors.append(f"[Layer 1] Missing profile.yaml: {p_path}")
            continue
        raw_profiles[pid] = load_yaml_file(p_path)

    resolved_profiles: dict[str, dict[str, Any]] = {}

    def resolve_chain(target_pid: str, trail: tuple[str, ...] = ()) -> dict[str, Any]:
        if target_pid in resolved_profiles:
            return resolved_profiles[target_pid]
        raw_cur = raw_profiles[target_pid]
        p_id = raw_cur.get("Inherits_From")
        if not p_id:
            resolved_profiles[target_pid] = dict(raw_cur)
            return resolved_profiles[target_pid]
        if p_id in trail or p_id == target_pid:
            errors.append(f"[Layer 1] Circular Inherits_From chain on {target_pid}: {trail + (target_pid, p_id)}")
            resolved_profiles[target_pid] = dict(raw_cur)
            return resolved_profiles[target_pid]
        if p_id not in raw_profiles:
            errors.append(f"[Layer 1] {target_pid} Inherits_From unknown parent {p_id!r}")
            resolved_profiles[target_pid] = dict(raw_cur)
            return resolved_profiles[target_pid]
        base_merged = resolve_chain(p_id, trail + (target_pid,))
        resolved_profiles[target_pid] = merge_profile_dicts(base_merged, raw_cur)
        return resolved_profiles[target_pid]

    for pid in all_pids:
        if pid not in raw_profiles:
            continue
        raw = raw_profiles[pid]
        parent_id = raw.get("Inherits_From")
        if pid in canonical_reg:
            expected_parent = canonical_reg[pid].get("inherits_from")
            if parent_id != expected_parent:
                errors.append(
                    f"[Layer 1] {pid}/profile.yaml Inherits_From={parent_id!r} != schema {expected_parent!r}"
                )
        resolve_chain(pid)

    prof_spec = p_layer["profile.yaml"]
    req_scalars = prof_spec["resolved_top_level_scalars"]["required"]
    dim_suffix_re = re.compile(r"_([234567])x1$")

    for pid, merged in resolved_profiles.items():
        is_canonical = pid in canonical_reg
        is_template = pid in template_ids
        parent_id = merged.get("Inherits_From") if pid not in historical_reg else None

        for skey in req_scalars:
            if skey not in merged or merged[skey] in (None, ""):
                errors.append(f"[Layer 1] {pid} resolved profile.yaml missing top-level scalar '{skey}'")

        if not is_template and merged.get("Profile_ID") != pid:
            errors.append(f"[Layer 1] {pid}/profile.yaml Profile_ID={merged.get('Profile_ID')!r} != {pid!r}")

        if is_canonical:
            creg = canonical_reg[pid]
            if merged.get("Legacy_Alias") != creg["legacy_alias"]:
                errors.append(f"[Layer 1] {pid} Legacy_Alias={merged.get('Legacy_Alias')!r} != {creg['legacy_alias']!r}")
            if merged.get("Primate_Region_ID") != creg["primate_region_id"]:
                errors.append(
                    f"[Layer 1] {pid} Primate_Region_ID={merged.get('Primate_Region_ID')!r} != {creg['primate_region_id']!r}"
                )
            if primate_aliases.get(pid) != creg["primate_region_id"]:
                errors.append(f"[Layer 1] {pid} spatial_topology primate_aliases mismatch")

        for sec_name, sec_spec in prof_spec["sections"].items():
            presence = sec_spec.get("presence", "required_resolved")
            sec_data = merged.get(sec_name)
            if sec_data is None:
                if presence == "required_resolved" or (presence == "required_canonical_resolved" and is_canonical):
                    errors.append(f"[Layer 1] {pid} resolved profile.yaml missing section '{sec_name}'")
                continue
            if not isinstance(sec_data, dict):
                errors.append(f"[Layer 1] {pid} section '{sec_name}' must be a mapping")
                continue
            for req_f in sec_spec.get("required_fields", []):
                if req_f not in sec_data:
                    errors.append(f"[Layer 1] {pid} section '{sec_name}' missing field '{req_f}'")
            for fname, fval in sec_data.items():
                m_dim = dim_suffix_re.search(fname)
                if m_dim and isinstance(fval, list):
                    exp_len = int(m_dim.group(1))
                    if len(fval) != exp_len:
                        errors.append(
                            f"[Layer 1] {pid}.{sec_name}.{fname} expected length {exp_len}, got {len(fval)}"
                        )
            for sub_name, sub_spec in sec_spec.get("subsections", {}).items():
                sub_data = sec_data.get(sub_name)
                if not isinstance(sub_data, dict):
                    errors.append(f"[Layer 1] {pid}.{sec_name}.{sub_name} must be a nested mapping")
                    continue
                for req_sf in sub_spec.get("required_fields", []):
                    if req_sf not in sub_data:
                        errors.append(f"[Layer 1] {pid}.{sec_name}.{sub_name} missing field '{req_sf}'")
                for sf_name, sf_val in sub_data.items():
                    m_sdim = dim_suffix_re.search(sf_name)
                    if m_sdim and isinstance(sf_val, list):
                        exp_slen = int(m_sdim.group(1))
                        if len(sf_val) != exp_slen:
                            errors.append(
                                f"[Layer 1] {pid}.{sec_name}.{sub_name}.{sf_name} expected length {exp_slen}, got {len(sf_val)}"
                            )

        mon = merged.get("Monetary", {})
        if isinstance(mon, dict):
            c_iso = mon.get("Currency_ISO")
            if c_iso not in allowed_currencies:
                errors.append(f"[Layer 1] {pid}.Monetary.Currency_ISO={c_iso!r} not in allowed_currency_enums")
            if is_canonical and c_iso != canonical_reg[pid]["currency_iso"]:
                errors.append(
                    f"[Layer 1] {pid}.Monetary.Currency_ISO={c_iso!r} != {canonical_reg[pid]['currency_iso']!r}"
                )
            for pos_key in ("Currency_Base_Scale", "CE_Monetary_Scale_Nat", "GDP_Base_Billions"):
                val = mon.get(pos_key)
                if not isinstance(val, (int, float)) or val <= 0:
                    errors.append(f"[Layer 1] {pid}.Monetary.{pos_key} must be finite > 0, got {val!r}")

        sp = merged.get("Sankey_Priors", {})
        if isinstance(sp, dict):
            for rkey, rval in sp.items():
                if "_Row" in rkey and isinstance(rval, list):
                    if any((not isinstance(x, (int, float)) or x < -1e-9 or x > 1.0 + 1e-6) for x in rval):
                        errors.append(f"[Layer 1] {pid}.Sankey_Priors.{rkey} entries outside [0, 1]: {rval}")
                    if sum(rval) > 1.0 + 1e-3:
                        errors.append(f"[Layer 1] {pid}.Sankey_Priors.{rkey} sum > 1.0: {sum(rval):.6f}")

        files_sec = merged.get("Files", {})
        if isinstance(files_sec, dict):
            for fkey, csv_rel in files_sec.items():
                if resolve_profile_csv(profiles_dir, pid, parent_id, str(csv_rel)) is None:
                    errors.append(f"[Layer 1] {pid}.Files.{fkey} target CSV not found: {csv_rel!r}")

        for rel_yaml, fspec in p_layer.items():
            if rel_yaml == "profile.yaml":
                continue
            presence = fspec.get("presence", "required_resolved")
            if rel_yaml == "wellbeing/<cc>_wellbeing_projection.yaml":
                if not is_canonical:
                    continue
                cc = canonical_reg[pid]["country_code"]
                actual_rel = fspec["path_by_country_code"][cc]
            else:
                actual_rel = rel_yaml

            if presence == "optional_twin_extension":
                active_for = set(fspec.get("active_profiles", []))
                c_path = profiles_dir / pid / actual_rel
                if pid not in active_for and not c_path.is_file():
                    continue
                if pid in active_for and not c_path.is_file():
                    errors.append(f"[Layer 1] {pid} missing active extension YAML '{actual_rel}'")
                    continue
                resolved_path = c_path
            else:
                resolved_path = resolve_companion_yaml(profiles_dir, pid, parent_id, actual_rel)
                if resolved_path is None:
                    if presence == "required_resolved" or (presence == "required_canonical_resolved" and is_canonical):
                        errors.append(f"[Layer 1] {pid} missing companion YAML '{actual_rel}'")
                    continue

            cdata = load_yaml_file(resolved_path)

            for tk in fspec.get("required_top_level_keys", []):
                if tk not in cdata:
                    errors.append(f"[Layer 1] {pid} ({resolved_path.name}) missing top-level key '{tk}'")
            for tk in fspec.get("required_top_level_scalars", []):
                if tk not in cdata:
                    errors.append(f"[Layer 1] {pid} ({resolved_path.name}) missing top-level scalar '{tk}'")

            for sname, sdef in fspec.get("sections", {}).items():
                if sname not in cdata or not isinstance(cdata[sname], dict):
                    errors.append(f"[Layer 1] {pid} ({resolved_path.name}) missing section '{sname}'")
                    continue
                for rf in sdef.get("required_fields", []):
                    if rf not in cdata[sname]:
                        errors.append(f"[Layer 1] {pid} ({resolved_path.name})[{sname}] missing field '{rf}'")

            for sname, sdef in fspec.get("required_sections", {}).items():
                if sname not in cdata or not isinstance(cdata[sname], dict):
                    errors.append(f"[Layer 1] {pid} ({resolved_path.name}) missing section '{sname}'")
                    continue
                for rf in sdef.get("required_fields", []):
                    if rf not in cdata[sname]:
                        errors.append(f"[Layer 1] {pid} ({resolved_path.name})[{sname}] missing field '{rf}'")

            if actual_rel == "policies/policy_bundles.yaml":
                if is_canonical:
                    for cb in fspec.get("canonical_core_bundles", []):
                        if cb not in cdata:
                            errors.append(f"[Layer 1] {pid} policy_bundles.yaml missing canonical bundle '{cb}'")
                for bname, bval in cdata.items():
                    if bname == "Metadata":
                        continue
                    if not isinstance(bval, dict) or "Label" not in bval:
                        errors.append(f"[Layer 1] {pid} policy_bundles.yaml[{bname}] missing 'Label'")

            if actual_rel in ("policies/contingent_armada.yaml", "policies/fixed_calendar_2050.yaml"):
                track_csv = cdata.get("SS2_Track_CSV")
                if track_csv and resolve_profile_csv(profiles_dir, pid, parent_id, str(track_csv)) is None:
                    errors.append(f"[Layer 1] {pid} ({resolved_path.name}) SS2_Track_CSV not found: {track_csv!r}")

            if actual_rel == "schedules/rollout_frictions.yaml":
                for mode_sec in ("TeKahuiWaka", "SingleShot", "Frictionless_Textbook"):
                    scsv = cdata.get(mode_sec, {}).get("Schedule_CSV")
                    if scsv and resolve_profile_csv(profiles_dir, pid, parent_id, str(scsv)) is None:
                        errors.append(f"[Layer 1] {pid} rollout_frictions[{mode_sec}] Schedule_CSV not found: {scsv!r}")

    # Dedicated Sovereign Capability & OECD Frascati Seam 5a check
    frascati_populated = 0
    for pid, creg in canonical_reg.items():
        merged = resolved_profiles.get(pid, {})
        parent_id = creg.get("inherits_from")
        il = merged.get("Innovation_Ledger_Baseline", {})
        gerd = il.get("GERD_Base_PctGDP")
        pub_tel = il.get("Public_Telemetry_Share")
        if not isinstance(gerd, (int, float)) or gerd <= 0:
            errors.append(f"[Frascati/Seam5a] {pid} GERD_Base_PctGDP must be > 0, got {gerd!r}")
        if not isinstance(pub_tel, (int, float)) or not (0.0 <= pub_tel <= 1.0):
            errors.append(f"[Frascati/Seam5a] {pid} Public_Telemetry_Share outside [0,1]: {pub_tel!r}")

        if il.get("Enable_Sovereign_Capability_Feedback", False) is not False and not il.get("Frascati_Source_Anchor"):
            errors.append(
                f"[Frascati/Seam5a] {pid} Enable_Sovereign_Capability_Feedback=True requires Frascati_Source_Anchor"
            )

        opt_triad = [il.get(k) for k in ("HERD_Base_PctGDP", "GOVERD_Base_PctGDP", "BERD_Base_PctGDP")]
        if any(v is not None for v in opt_triad):
            frascati_populated += 1
            if all(isinstance(v, (int, float)) for v in opt_triad) and isinstance(gerd, (int, float)):
                if sum(opt_triad) > gerd * 1.08:
                    warnings.append(
                        f"[Frascati/Seam5a] {pid} HERD+GOVERD+BERD ({sum(opt_triad):.3f}) exceeds GERD ({gerd:.3f})"
                    )

        ex_path = resolve_companion_yaml(profiles_dir, pid, parent_id, "sectors/exergy_and_ndc.yaml")
        rs_path = resolve_companion_yaml(profiles_dir, pid, parent_id, "sectors/resilience_and_shocks.yaml")
        if ex_path:
            ex_data = load_yaml_file(ex_path)
            def_imp = ex_data.get("External_SOE_And_Defence", {}).get("Defence_Import_Share")
            if not isinstance(def_imp, (int, float)) or not (0.0 < def_imp < 1.0):
                errors.append(f"[Frascati/Seam5a] {pid} Defence_Import_Share outside (0,1): {def_imp!r}")
        if rs_path:
            rs_data = load_yaml_file(rs_path)
            ch = rs_data.get("Coupled_Hysteresis_Overlay", {})
            for wkey in ("DualUse_Procurement_Survival_Weight", "Ring4_CleanExergy_Survival_Weight"):
                wval = ch.get(wkey)
                if not isinstance(wval, (int, float)) or wval < 0.0:
                    errors.append(f"[Frascati/Seam5a] {pid} {wkey} must be >= 0, got {wval!r}")

    frascati_summary = (
        f"{len(canonical_reg)}/{len(canonical_reg)} canonical twins anchored "
        f"(GERD + Defence_Import_Share + DualUse_Survival); "
        f"optional Frascati Stage 1-3 HERD/GOVERD/BERD slots populated: {frascati_populated}/{len(canonical_reg)}"
    )
    return resolved_profiles, frascati_summary


def compile_filename_regex(pattern: str) -> re.Pattern[str]:
    token_map = {
        "{Anchor}": r"[A-Za-z0-9_]+",
        "{BundleSet}": r"[A-Za-z0-9_]+",
        "{RegionScope}": r"(?:National|Rural|Urban|Small|Large|Auckland|Helsinki|Stockholm)",
        "{SubnatRegion}": r"(?:Rural|Urban|Small|Large|Auckland|Helsinki|Stockholm)",
        "{Primate}": r"(?:Auckland|Helsinki|Stockholm)",
        "{CC}": r"(?:NZ|FI|SE)",
    }
    escaped = re.escape(pattern)
    for tok, sub_re in token_map.items():
        escaped = escaped.replace(re.escape(tok), sub_re)
    return re.compile(f"^{escaped}$")


def compile_col_regex(col_template: str, macros: dict[str, list[str]]) -> re.Pattern[str]:
    escaped = re.escape(col_template)
    for tok, choices in macros.items():
        alt = "(?:" + "|".join(re.escape(c) for c in choices) + ")"
        escaped = escaped.replace(re.escape(tok), alt)
    return re.compile(f"^{escaped}$")


def validate_ledger_csv_layer(
    repo_root: Path,
    schema: dict[str, Any],
    errors: list[str],
    warnings: list[str],
) -> tuple[int, int, int]:
    csv_layer = schema["ledger_csv_layer"]
    macros: dict[str, list[str]] = csv_layer["column_token_macros"]
    allowed_tiers = set(csv_layer["epistemic_tiers"].keys())
    tables_spec: dict[str, dict[str, Any]] = csv_layer["tables"]
    canonical_pids = list(schema["profiles_registry"]["canonical_profiles"].keys())

    compiled_tables: list[
        tuple[str, dict[str, Any], re.Pattern[str], list[tuple[str, list[str], list[re.Pattern[str]]]]]
    ] = []
    for tid, tspec in tables_spec.items():
        tier = tspec.get("tier")
        if tier not in allowed_tiers:
            errors.append(f"[Layer 2] Table '{tid}' has invalid epistemic tier {tier!r}")
        producer = tspec.get("producer", "auto_scan")
        if producer != "auto_scan" and not (repo_root / producer).is_file():
            errors.append(f"[Layer 2] Table '{tid}' producer file does not exist: {producer}")
        fn_re = compile_filename_regex(tspec["pattern"])

        variants: list[tuple[str, list[str], list[re.Pattern[str]]]] = []
        base_cols = tspec.get("cols", [])
        if base_cols:
            variants.append(("canonical", base_cols, [compile_col_regex(c, macros) for c in base_cols]))
        for vname, vcols in tspec.get("alt_cols_variants", {}).items():
            variants.append((vname, vcols, [compile_col_regex(c, macros) for c in vcols]))
        compiled_tables.append((tid, tspec, fn_re, variants))

    output_root = repo_root / "output"
    canonical_csv_prefix = ("Table", "LocalRates", "Regional_Retention")
    hit_counts: dict[str, int] = {tid: 0 for tid in tables_spec}
    validated_csv_count = 0
    auxiliary_sidecar_count = 0
    present_output_profiles: set[str] = set()

    for pid in canonical_pids:
        p_out = output_root / pid
        if not p_out.is_dir():
            warnings.append(f"[Layer 2] Local output directory not built on this machine: output/{pid}")
            continue
        present_output_profiles.add(pid)

        for csv_path in sorted(p_out.glob("*.csv")):
            fname = csv_path.name
            matches = [item for item in compiled_tables if item[2].match(fname)]
            if len(matches) > 1:
                matched_ids = [m[0] for m in matches]
                errors.append(f"[Layer 2] Ambiguous schema match for {pid}/{fname}: {matched_ids}")
                continue
            if not matches:
                if fname.startswith(canonical_csv_prefix):
                    errors.append(f"[Layer 2] Unregistered canonical ledger CSV on disk: {pid}/{fname}")
                else:
                    auxiliary_sidecar_count += 1
                continue

            tid, tspec, _, col_variants = matches[0]
            hit_counts[tid] += 1
            validated_csv_count += 1

            with csv_path.open("r", encoding="utf-8", newline="") as fh:
                reader = csv.reader(fh)
                try:
                    header = next(reader)
                except StopIteration:
                    errors.append(f"[Layer 2] Empty CSV file: {pid}/{fname}")
                    continue
                rows = list(reader)

            if not rows:
                errors.append(f"[Layer 2] CSV has header but 0 data rows: {pid}/{fname}")
                continue

            if col_variants:
                len_matches = [v for v in col_variants if len(v[2]) == len(header)]
                if not len_matches:
                    allowed_lens = [len(v[2]) for v in col_variants]
                    errors.append(
                        f"[Layer 2] {pid}/{fname} ({tid}) column count {len(header)} not in schema {allowed_lens}"
                    )
                else:
                    matched_any = False
                    first_mismatch_msg = ""
                    for vname, vtemplates, vregexes in len_matches:
                        mismatches = [
                            (idx, actual_col, vtemplates[idx])
                            for idx, (actual_col, exp_re) in enumerate(zip(header, vregexes))
                            if not exp_re.match(actual_col)
                        ]
                        if not mismatches:
                            matched_any = True
                            break
                        if not first_mismatch_msg:
                            idx, actual_col, exp_tmpl = mismatches[0]
                            first_mismatch_msg = (
                                f"[Layer 2] {pid}/{fname} ({tid}:{vname}) col[{idx}]={actual_col!r} != {exp_tmpl!r}"
                            )
                    if not matched_any:
                        errors.append(first_mismatch_msg)

            pk_cols = tspec.get("pk", [])
            for pk_tmpl in pk_cols:
                pk_re = compile_col_regex(pk_tmpl, macros)
                pk_indices = [i for i, h in enumerate(header) if pk_re.match(h)]
                if not pk_indices:
                    errors.append(f"[Layer 2] {pid}/{fname} ({tid}) missing primary key column {pk_tmpl!r}")
                else:
                    pk_i = pk_indices[0]
                    for r_idx, row in enumerate(rows, start=1):
                        if pk_i >= len(row) or row[pk_i].strip() == "":
                            errors.append(
                                f"[Layer 2] {pid}/{fname} ({tid}) empty PK {pk_tmpl!r} at data row {r_idx}"
                            )
                            break

    skipped_unbuilt_tables = 0
    if present_output_profiles:
        for tid, tspec in tables_spec.items():
            if hit_counts[tid] == 0 and not tspec.get("on_demand_only", False):
                req_profs = set(tspec.get("requires_profile_outputs", canonical_pids))
                if not req_profs.intersection(present_output_profiles):
                    skipped_unbuilt_tables += 1
                    continue
                errors.append(
                    f"[Layer 2] Registered table '{tid}' ({tspec['pattern']}) matched 0 CSVs across built outputs {sorted(present_output_profiles)}"
                )

    return validated_csv_count, auxiliary_sidecar_count, skipped_unbuilt_tables


def resolve_sdg_dir(repo_root: Path, load_sdg_fn: Any) -> Path:
    code_obj = getattr(load_sdg_fn, "__code__", None)
    file_consts = [
        c for c in (code_obj.co_consts if code_obj else ())
        if isinstance(c, str)
        and len(c) < 128
        and "\n" not in c
        and c.endswith((".csv", ".yaml", ".yml", ".json"))
    ]
    preferred = [
        repo_root / "data" / "sdg",
        repo_root / "src" / "data" / "sdg",
        repo_root / "profiles" / "sdg",
        repo_root / "schemas" / "sdg",
        repo_root / "data",
        repo_root / "src" / "data",
        repo_root / "profiles",
        repo_root,
    ]
    skip_dirs = {".git", "output", "tests", "__pycache__"}
    discovered: list[Path] = []
    for top in sorted(repo_root.iterdir()):
        if top.is_dir() and top.name not in skip_dirs and not top.name.startswith("."):
            discovered.append(top)
            for child in sorted(top.iterdir()):
                if child.is_dir() and child.name not in skip_dirs and not child.name.startswith("."):
                    discovered.append(child)

    candidates = preferred + [d for d in discovered if d not in preferred]
    if file_consts:
        for cand in candidates:
            if cand.is_dir() and all((cand / fc).is_file() for fc in file_consts):
                return cand
        for cand in candidates:
            if cand.is_dir() and any((cand / fc).is_file() for fc in file_consts):
                return cand

    for cand in preferred:
        if cand.is_dir():
            return cand
    return repo_root

def load_layer1_explorer_bundles(repo_root: Path, preloaded_seed_db: dict[str, Any] | None = None) -> dict[str, Any]:
    if str(repo_root) not in sys.path:
        sys.path.insert(0, str(repo_root))

    from scripts.explorers import (
        build_clearinghouse_doc_excerpts,
        build_clearinghouse_profiles_payload,
        build_e4_charter_meta_payload,
        build_mirage_profile_specs,
        build_sankey_default_kpis,
        build_sankey_embedded_db,
        extract_sankey_seed_db,
        load_channel_impacts_js_payload,
        load_era_explorer_payload,
        load_fiduciary_consolidated_reality_payload,
        load_observable_profiles,
        load_rates_cap_camouflage_payload,
        load_sdg_dual_ledger_payload,
    )

    output_dir = repo_root / "output"
    docs_dir = repo_root / "docs"
    sankey_html = docs_dir / "igwelfare_sankey_explorer.html"

    seed_db = preloaded_seed_db if preloaded_seed_db is not None else extract_sankey_seed_db(sankey_html)
    profs = load_observable_profiles(output_dir, existing_sankey_db=seed_db)

    sankey_bundle = {
        "embedded_db": build_sankey_embedded_db(seed_db, profs, output_dir),
        "default_kpis": build_sankey_default_kpis(profs),
    }

    sdg_dir = resolve_sdg_dir(repo_root, load_sdg_dual_ledger_payload)
    rates_cap_payload = load_rates_cap_camouflage_payload(repo_root, profs, output_dir)
    mirage_bundle = {
        "profile_specs": build_mirage_profile_specs(profs),
        "sdg_catalog": load_sdg_dual_ledger_payload(sdg_dir),
        "channel_impacts": load_channel_impacts_js_payload(repo_root),
        "era_catalog": load_era_explorer_payload(repo_root),
        "rates_cap_camouflage": rates_cap_payload,
        "consolidated_reality": load_fiduciary_consolidated_reality_payload(
            repo_root, profs, rates_cap_payload, output_dir
        ),
    }

    clearinghouse_bundle = {
        "ch_profiles": build_clearinghouse_profiles_payload(profs),
        "doc_excerpts": build_clearinghouse_doc_excerpts(docs_dir),
        "e4_charter_meta": build_e4_charter_meta_payload(),
    }

    return {
        "profiles": profs,
        "sankey": sankey_bundle,
        "mirage": mirage_bundle,
        "clearinghouse": clearinghouse_bundle,
    }


def validate_explorer_payload_layer(
    repo_root: Path,
    schema: dict[str, Any],
    errors: list[str],
) -> int:
    exp_layer = schema["explorer_payload_layer"]
    canonical_ids = list(exp_layer["canonical_profile_ids"])
    canonical_aliases = list(exp_layer["canonical_legacy_aliases"])
    allowed_currencies = set(schema["profiles_registry"]["allowed_currency_enums"])
    bspecs = exp_layer["bundles"]

    for bname, bspec in bspecs.items():
        bmod = bspec.get("builder_module")
        if bmod and not (repo_root / bmod).is_file():
            errors.append(f"[Layer 3] Missing builder_module on disk: {bmod}")

    # Validate embedded <script id="..." type="application/json"> blocks in HTML explorers independently
    json_script_re = re.compile(
        r'<script([^>]*)type=["\']application/json["\']([^>]*)>(.*?)</script>',
        re.DOTALL | re.IGNORECASE,
    )
    id_attr_re = re.compile(r'\bid=["\']([^"\']+)["\']', re.IGNORECASE)
    html_json_blocks = 0
    parsed_blocks: dict[str, Any] = {}
    for bname in ("sankey", "mirage", "clearinghouse"):
        rel_html = bspecs[bname].get("target_html")
        if not rel_html:
            continue
        html_path = repo_root / rel_html
        if not html_path.is_file():
            errors.append(f"[Layer 3] Built HTML explorer missing: {rel_html}")
            continue
        raw_html = html_path.read_text(encoding="utf-8")
        found_ids: list[str] = []
        for idx, m in enumerate(json_script_re.finditer(raw_html), start=1):
            html_json_blocks += 1
            attrs = m.group(1) + " " + m.group(2)
            id_m = id_attr_re.search(attrs)
            bid = id_m.group(1) if id_m else f"{bname}_{idx}"
            if id_m:
                found_ids.append(bid)
            try:
                parsed_blocks[bid] = json.loads(m.group(3))
            except json.JSONDecodeError as exc:
                errors.append(f"[Layer 3] Invalid embedded JSON block #{idx} in {rel_html}: {exc}")
        exp_ids = bspecs[bname].get("embedded_script_ids", [])
        if exp_ids and sorted(found_ids) != sorted(exp_ids):
            errors.append(f"[Layer 3] {rel_html} embedded JSON script IDs {found_ids} != {exp_ids}")

    try:
        bundle = load_layer1_explorer_bundles(
            repo_root, preloaded_seed_db=parsed_blocks.get("sankey-embedded-db")
        )
    except Exception as exc:
        errors.append(f"[Layer 3] Failed to build Layer 1 explorer bundles: {exc}")
        return html_json_blocks

    # 1. profiles bundle
    p_spec = bspecs["profiles"]
    p_data = bundle.get("profiles")
    if not isinstance(p_data, dict):
        errors.append("[Layer 3] bundle['profiles'] is not a dict")
    else:
        if set(p_data.keys()) != set(canonical_ids):
            errors.append(f"[Layer 3] bundle['profiles'] keys {list(p_data.keys())} != {canonical_ids}")
        for pid in canonical_ids:
            entry = p_data.get(pid, {})
            if not isinstance(entry, dict):
                errors.append(f"[Layer 3] bundle['profiles'][{pid}] is not a dict")
                continue
            if len(entry) < p_spec["min_keys_per_profile"]:
                errors.append(
                    f"[Layer 3] bundle['profiles'][{pid}] has {len(entry)} keys < {p_spec['min_keys_per_profile']}"
                )
            for rk in p_spec["required_profile_keys"]:
                if rk not in entry:
                    errors.append(f"[Layer 3] bundle['profiles'][{pid}] missing key '{rk}'")

    # 2. sankey bundle
    s_spec = bspecs["sankey"]
    s_data = bundle.get("sankey")
    if not isinstance(s_data, dict):
        errors.append("[Layer 3] bundle['sankey'] is not a dict")
    else:
        for tk in s_spec["required_top_keys"]:
            if tk not in s_data:
                errors.append(f"[Layer 3] bundle['sankey'] missing top key '{tk}'")
        edb = s_data.get("embedded_db", {})
        if isinstance(edb, dict):
            for rk in s_spec["embedded_db"]["required_keys"]:
                if rk not in edb:
                    errors.append(f"[Layer 3] sankey.embedded_db missing '{rk}'")
            if set(edb.get("profiles", {}).keys()) != set(canonical_ids):
                errors.append("[Layer 3] sankey.embedded_db.profiles keys mismatch canonical_profile_ids")
            if set(edb.get("profiles_sdg", {}).keys()) != set(canonical_ids):
                errors.append("[Layer 3] sankey.embedded_db.profiles_sdg keys mismatch canonical_profile_ids")
            exp_epochs = set(s_spec["embedded_db"]["narratives_keys"])
            for nkey in ("fatesNarratives", "fiscalNarratives"):
                if set(edb.get(nkey, {}).keys()) != exp_epochs:
                    errors.append(f"[Layer 3] sankey.embedded_db.{nkey} keys != {sorted(exp_epochs)}")
        dkpis = s_data.get("default_kpis", {})
        for kk in s_spec["default_kpis"]["required_keys"]:
            if not isinstance(dkpis.get(kk), str) or not dkpis.get(kk):
                errors.append(f"[Layer 3] sankey.default_kpis.{kk} must be a non-empty string")

    # 3. mirage bundle
    m_spec = bspecs["mirage"]
    m_data = bundle.get("mirage")
    if not isinstance(m_data, dict):
        errors.append("[Layer 3] bundle['mirage'] is not a dict")
    else:
        for tk in m_spec["required_top_keys"]:
            if tk not in m_data:
                errors.append(f"[Layer 3] bundle['mirage'] missing top key '{tk}'")

        ps = m_data.get("profile_specs", {})
        if set(ps.keys()) != set(canonical_aliases):
            errors.append(f"[Layer 3] mirage.profile_specs keys {list(ps.keys())} != {canonical_aliases}")
        for alias in canonical_aliases:
            ent = ps.get(alias, {})
            if len(ent) < m_spec["profile_specs"]["min_keys_per_entry"]:
                errors.append(f"[Layer 3] mirage.profile_specs[{alias}] has {len(ent)} keys < 16")
            for rk in m_spec["profile_specs"]["required_entry_keys"]:
                if rk not in ent:
                    errors.append(f"[Layer 3] mirage.profile_specs[{alias}] missing '{rk}'")
            if ent.get("currIso") not in allowed_currencies:
                errors.append(f"[Layer 3] mirage.profile_specs[{alias}].currIso invalid: {ent.get('currIso')!r}")

        sdg = m_data.get("sdg_catalog", {})
        for rk in m_spec["sdg_catalog"]["required_keys"]:
            if rk not in sdg:
                errors.append(f"[Layer 3] mirage.sdg_catalog missing '{rk}'")
        exp_k = m_spec["sdg_catalog"]["expected_K"]
        exp_m = m_spec["sdg_catalog"]["expected_M"]
        if sdg.get("K") != exp_k or len(sdg.get("sdgIds", [])) != exp_k:
            errors.append(f"[Layer 3] mirage.sdg_catalog K / sdgIds length != {exp_k}")
        if sdg.get("M") != exp_m or len(sdg.get("codeNums", [])) != exp_m:
            errors.append(f"[Layer 3] mirage.sdg_catalog M / codeNums length != {exp_m}")
        for gmat in ("GammaS", "GammaOff"):
            mat = sdg.get(gmat, [])
            if len(mat) != exp_k or any(len(r) != exp_k for r in mat):
                errors.append(f"[Layer 3] mirage.sdg_catalog.{gmat} must be {exp_k}x{exp_k}")
        for cc in ("NZ", "FI", "SE"):
            cblk = sdg.get(cc, {})
            for rk in m_spec["sdg_catalog"]["country_block_required_keys"]:
                if rk not in cblk:
                    errors.append(f"[Layer 3] mirage.sdg_catalog.{cc} missing '{rk}'")

        ci = m_data.get("channel_impacts", {})
        gates = ci.get("gates", {})
        for gk in m_spec["channel_impacts"]["required_gate_keys"]:
            if gk not in gates:
                errors.append(f"[Layer 3] mirage.channel_impacts.gates missing '{gk}'")
        crows = ci.get("rows", [])
        if len(crows) < m_spec["channel_impacts"]["min_row_count"]:
            errors.append(f"[Layer 3] mirage.channel_impacts.rows count {len(crows)} below minimum")
        tup_len = m_spec["channel_impacts"]["row_tuple_len"]
        if any(not isinstance(r, (list, tuple)) or len(r) != tup_len for r in crows):
            errors.append(f"[Layer 3] mirage.channel_impacts.rows must be {tup_len}-tuples")

        ec = m_data.get("era_catalog", {})
        ec_spec = m_spec.get("era_catalog", {})
        if not isinstance(ec, dict):
            errors.append("[Layer 3] mirage.era_catalog must be a dict")
        elif ec_spec:
            for rk in ec_spec["required_keys"]:
                if rk not in ec:
                    errors.append(f"[Layer 3] mirage.era_catalog missing '{rk}'")
            exp_eras = ec_spec["expected_era_count"]
            eras_list = ec.get("eras", [])
            if len(ec.get("eraPresetOrder", [])) != exp_eras or len(eras_list) != exp_eras:
                errors.append(f"[Layer 3] mirage.era_catalog eraPresetOrder/eras count != {exp_eras}")
            for e_idx, e_ent in enumerate(eras_list):
                for rk in ec_spec["era_entry_required_keys"]:
                    if not isinstance(e_ent, dict) or rk not in e_ent:
                        errors.append(f"[Layer 3] mirage.era_catalog.eras[{e_idx}] missing '{rk}'")
            hrows = ec.get("historicalCatalogRows", [])
            exp_hrows = ec_spec["expected_historical_row_count"]
            if len(hrows) != exp_hrows:
                errors.append(f"[Layer 3] mirage.era_catalog.historicalCatalogRows count {len(hrows)} != {exp_hrows}")
            for h_idx, h_ent in enumerate(hrows):
                for rk in ec_spec["historical_row_required_keys"]:
                    if not isinstance(h_ent, dict) or rk not in h_ent:
                        errors.append(f"[Layer 3] mirage.era_catalog.historicalCatalogRows[{h_idx}] missing '{rk}'")
            sw_map = ec.get("switchingCostsByCodeNum", {})
            if not isinstance(sw_map, dict) or len(sw_map) < ec_spec["min_switching_cost_entries"]:
                errors.append("[Layer 3] mirage.era_catalog.switchingCostsByCodeNum count below minimum")
            else:
                for cnum, sw_ent in sw_map.items():
                    for rk in ec_spec["switching_cost_required_keys"]:
                        if not isinstance(sw_ent, dict) or rk not in sw_ent:
                            errors.append(f"[Layer 3] mirage.era_catalog.switchingCostsByCodeNum[{cnum}] missing '{rk}'")
            if ec.get("canonicalLockVintage") != ec_spec["canonical_lock_vintage"]:
                errors.append("[Layer 3] mirage.era_catalog.canonicalLockVintage != 'LTFM_2025'")
            exp_vins = list(ec_spec["expected_ltfm_vintages"])
            vins_map = ec.get("ltfmVintages", {})
            if list(ec.get("ltfmVintageOrder", [])) != exp_vins or not isinstance(vins_map, dict) or set(vins_map.keys()) != set(exp_vins):
                errors.append(f"[Layer 3] mirage.era_catalog LTFM vintages != {exp_vins}")
            elif isinstance(vins_map, dict):
                for vid in exp_vins:
                    v_ent = vins_map.get(vid, {})
                    for rk in ec_spec["ltfm_vintage_required_keys"]:
                        if not isinstance(v_ent, dict) or rk not in v_ent:
                            errors.append(f"[Layer 3] mirage.era_catalog.ltfmVintages[{vid}] missing '{rk}'")

        rcc = m_data.get("rates_cap_camouflage", {})
        if set(rcc.keys()) != set(canonical_aliases):
            errors.append("[Layer 3] mirage.rates_cap_camouflage keys != canonical_legacy_aliases")
        for alias in canonical_aliases:
            ent = rcc.get(alias, {})
            if len(ent) < m_spec["rates_cap_camouflage"]["min_keys_per_entry"]:
                errors.append(f"[Layer 3] mirage.rates_cap_camouflage[{alias}] key count < minimum")
            for rk in m_spec["rates_cap_camouflage"]["required_entry_keys"]:
                if rk not in ent:
                    errors.append(f"[Layer 3] mirage.rates_cap_camouflage[{alias}] missing '{rk}'")

        cr = m_data.get("consolidated_reality", {})
        for rk in m_spec["consolidated_reality"]["required_keys"]:
            if rk not in cr:
                errors.append(f"[Layer 3] mirage.consolidated_reality missing '{rk}'")
        if len(cr.get("twinBasis", [])) != m_spec["consolidated_reality"]["twin_basis_len"]:
            errors.append("[Layer 3] mirage.consolidated_reality.twinBasis length != 3")
        if set(cr.get("profiles", {}).keys()) != set(canonical_aliases):
            errors.append("[Layer 3] mirage.consolidated_reality.profiles keys != canonical_legacy_aliases")

    # 4. clearinghouse bundle
    c_spec = bspecs["clearinghouse"]
    c_data = bundle.get("clearinghouse")
    if not isinstance(c_data, dict):
        errors.append("[Layer 3] bundle['clearinghouse'] is not a dict")
    else:
        for tk in c_spec["required_top_keys"]:
            if tk not in c_data:
                errors.append(f"[Layer 3] bundle['clearinghouse'] missing top key '{tk}'")
        chp = c_data.get("ch_profiles", {})
        if set(chp.keys()) != set(canonical_ids):
            errors.append("[Layer 3] clearinghouse.ch_profiles keys != canonical_profile_ids")
        for pid in canonical_ids:
            ent = chp.get(pid, {})
            if len(ent) < c_spec["ch_profiles"]["min_keys_per_entry"]:
                errors.append(f"[Layer 3] clearinghouse.ch_profiles[{pid}] key count < 18")
            for rk in c_spec["ch_profiles"]["required_entry_keys"]:
                if rk not in ent:
                    errors.append(f"[Layer 3] clearinghouse.ch_profiles[{pid}] missing '{rk}'")
            if ent.get("currIso") not in allowed_currencies:
                errors.append(f"[Layer 3] clearinghouse.ch_profiles[{pid}].currIso invalid")

        dex = c_data.get("doc_excerpts", {})
        for dk in c_spec["doc_excerpts"]["required_keys"]:
            if dk not in dex:
                errors.append(f"[Layer 3] clearinghouse.doc_excerpts missing '{dk}'")
                continue
            for rk in c_spec["doc_excerpts"]["required_entry_keys"]:
                if rk not in dex[dk]:
                    errors.append(f"[Layer 3] clearinghouse.doc_excerpts[{dk}] missing '{rk}'")

        e4m = c_data.get("e4_charter_meta", {})
        for rk in c_spec["e4_charter_meta"]["required_keys"]:
            if rk not in e4m:
                errors.append(f"[Layer 3] clearinghouse.e4_charter_meta missing '{rk}'")
        if len(e4m.get("axes4Plus1", [])) != c_spec["e4_charter_meta"]["axes_len"]:
            errors.append("[Layer 3] clearinghouse.e4_charter_meta.axes4Plus1 length != 5")
        if len(e4m.get("twinBasis3", [])) != c_spec["e4_charter_meta"]["twin_basis_len"]:
            errors.append("[Layer 3] clearinghouse.e4_charter_meta.twinBasis3 length != 3")

    return html_json_blocks


def main() -> int:
    t0 = time.perf_counter()
    parser = argparse.ArgumentParser(description="Validate IGWelfare Data Dictionary schema.")
    parser.add_argument("--schema", type=Path, default=DEFAULT_SCHEMA_PATH, help="Path to data_dictionary.yaml")
    parser.add_argument("--repo-root", type=Path, default=REPO_ROOT, help="Repository root directory")
    args = parser.parse_args()

    errors: list[str] = []
    warnings: list[str] = []

    if not args.schema.is_file():
        print(f"FAIL: Schema file not found: {args.schema}", file=sys.stderr)
        return 1

    schema = load_yaml_file(args.schema)
    resolved_profiles, frascati_summary = validate_profile_layer(args.repo_root, schema, errors, warnings)
    csv_count, aux_count, skipped_tables = validate_ledger_csv_layer(args.repo_root, schema, errors, warnings)
    html_json_blocks = validate_explorer_payload_layer(args.repo_root, schema, errors)

    if str(args.repo_root) not in sys.path:
        sys.path.insert(0, str(args.repo_root))
    from scripts.generate_data_dictionary_md import render_markdown

    md_path = args.repo_root / "docs" / "DATA_DICTIONARY.md"
    expected_md = render_markdown(schema)
    md_sync_status = "PASS (exact sync)"
    if not md_path.is_file():
        errors.append("[Zero-Drift] Missing docs/DATA_DICTIONARY.md (run python3 scripts/generate_data_dictionary_md.py)")
        md_sync_status = "FAIL (missing)"
    elif md_path.read_text(encoding="utf-8") != expected_md:
        errors.append(
            "[Zero-Drift] docs/DATA_DICTIONARY.md is out of sync with schemas/data_dictionary.yaml "
            "(run python3 scripts/generate_data_dictionary_md.py)"
        )
        md_sync_status = "FAIL (drift)"

    elapsed = time.perf_counter() - t0
    n_canon = len(schema["profiles_registry"]["canonical_profiles"])
    n_tables = len(schema["ledger_csv_layer"]["tables"])
    exp_bundles = schema["explorer_payload_layer"]["bundles"]
    n_exp_bundles = len(exp_bundles)
    exp_html_blocks = sum(len(bs.get("embedded_script_ids", [])) for bs in exp_bundles.values())

    print("=== IGWelfare Canonical Data Dictionary Audit ===")
    print(f"  Schema version       : {schema.get('schema_version')}")
    print(f"  Layer 1 (Profiles)   : {len(resolved_profiles)} resolved ({n_canon} canonical + parents/template)")
    print(f"  Frascati / Seam 5a   : {frascati_summary}")
    print(
        f"  Layer 2 (Ledger CSV) : {csv_count} canonical CSVs validated across {n_tables} table schemas "
        f"({skipped_tables} deferred for unbuilt profile dirs, {aux_count} non-Table sidecars)"
    )
    print(
        f"  Layer 3 (Explorers)  : {n_exp_bundles}/{n_exp_bundles} Layer 1 payload bundles + "
        f"{html_json_blocks}/{exp_html_blocks} HTML JSON blocks checked"
    )
    print(f"  Zero-Drift Markdown  : docs/DATA_DICTIONARY.md -> {md_sync_status}")
    print(f"  Elapsed time         : {elapsed:.3f}s")

    for w in warnings:
        print(f"  WARN: {w}")

    if errors:
        print(f"\nVALIDATION FAILED ({len(errors)} issue(s)):")
        for err in errors:
            print(f"  ERROR: {err}")
        return 1

    print("STATUS: PASS (0 schema violations)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
