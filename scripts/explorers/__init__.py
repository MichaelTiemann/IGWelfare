"""Layer 1 pure-Python data builders for the three standalone IGWelfare HTML explorers."""

from __future__ import annotations

from pathlib import Path
from typing import Any, Dict

from .clearinghouse_builder import (
    DOC_READER_SPECS,
    build_clearinghouse_doc_excerpts,
    build_clearinghouse_profiles_payload,
    build_e4_charter_meta_payload,
    gfm_math_to_html_mathjax,
)
from .mirage_builder import (
    build_mirage_profile_specs,
    count_assembly_cleared,
    invert_square_matrix,
    load_channel_impacts_js_payload,
    load_era_explorer_payload,
    load_fiduciary_consolidated_reality_payload,
    load_rates_cap_camouflage_payload,
    load_sdg_dual_ledger_payload,
    parse_commitment_code_py,
)
from .profiles_loader import (
    ANCHOR_TO_PROFILE,
    CANONICAL_PROFILES,
    DEFAULT_LOCAL_RATES,
    DEFAULT_PAYE_EQUIV,
    PROFILE_DEFAULTS,
    find_csv,
    load_merged_profile_section,
    load_observable_profiles,
    load_paye_equiv_from_disk_or_default,
    parse_simple_yaml_section,
    parse_top_level_yaml_scalars,
    read_csv_rows,
)
from .sankey_builder import (
    build_sankey_default_kpis,
    build_sankey_embedded_db,
    build_sankey_from_disk_or_seed,
    build_sdg_sankey_profile,
    ensure_5phase_csv_columns,
    ensure_t0_phase_present,
    extract_sankey_seed_db,
    ipf_2d,
    load_regional_retention_payload,
    reconstruct_matrices_py,
    resolve_flow_col,
)


def build_all_explorer_payloads(
    repo_root: Path,
    docs_dir: Path | None = None,
    output_dir: Path | None = None,
    sdg_dir: Path | None = None,
) -> Dict[str, Any]:
    """Assemble every Layer 1 explorer payload into a single JSON-serializable dictionary."""
    resolved_docs = docs_dir if docs_dir is not None else (repo_root / "docs")
    resolved_out = output_dir if output_dir is not None else (repo_root / "output")
    resolved_sdg = sdg_dir if sdg_dir is not None else (repo_root / "policies" / "sdg")

    sankey_html = resolved_docs / "igwelfare_sankey_explorer.html"
    seed_db = extract_sankey_seed_db(sankey_html) if sankey_html.is_file() else {"profiles": {}}
    profs = load_observable_profiles(resolved_out, seed_db)
    rates_cap = load_rates_cap_camouflage_payload(repo_root, profs, resolved_out)

    return {
        "profiles": profs,
        "sankey": {
            "embedded_db": build_sankey_embedded_db(seed_db, profs, resolved_out),
            "default_kpis": build_sankey_default_kpis(profs),
        },
        "mirage": {
            "profile_specs": build_mirage_profile_specs(profs),
            "sdg_catalog": load_sdg_dual_ledger_payload(resolved_sdg),
            "channel_impacts": load_channel_impacts_js_payload(repo_root),
            "era_catalog": load_era_explorer_payload(repo_root),
            "rates_cap_camouflage": rates_cap,
            "consolidated_reality": load_fiduciary_consolidated_reality_payload(
                repo_root, profs, rates_cap, resolved_out
            ),
        },
        "clearinghouse": {
            "ch_profiles": build_clearinghouse_profiles_payload(profs),
            "doc_excerpts": build_clearinghouse_doc_excerpts(resolved_docs),
            "e4_charter_meta": build_e4_charter_meta_payload(),
        },
    }


__all__ = [
    "ANCHOR_TO_PROFILE",
    "CANONICAL_PROFILES",
    "DEFAULT_LOCAL_RATES",
    "DEFAULT_PAYE_EQUIV",
    "DOC_READER_SPECS",
    "PROFILE_DEFAULTS",
    "build_all_explorer_payloads",
    "build_clearinghouse_doc_excerpts",
    "build_clearinghouse_profiles_payload",
    "build_e4_charter_meta_payload",
    "build_mirage_profile_specs",
    "build_sankey_default_kpis",
    "build_sankey_embedded_db",
    "build_sankey_from_disk_or_seed",
    "build_sdg_sankey_profile",
    "count_assembly_cleared",
    "ensure_5phase_csv_columns",
    "ensure_t0_phase_present",
    "extract_sankey_seed_db",
    "find_csv",
    "gfm_math_to_html_mathjax",
    "invert_square_matrix",
    "ipf_2d",
    "load_channel_impacts_js_payload",
    "load_fiduciary_consolidated_reality_payload",
    "load_merged_profile_section",
    "load_observable_profiles",
    "load_paye_equiv_from_disk_or_default",
    "load_rates_cap_camouflage_payload",
    "load_regional_retention_payload",
    "load_sdg_dual_ledger_payload",
    "parse_simple_yaml_section",
    "parse_top_level_yaml_scalars",
    "read_csv_rows",
    "reconstruct_matrices_py",
    "resolve_flow_col",
]
