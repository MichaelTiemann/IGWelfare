#!/usr/bin/env python3
"""Alias wide verbatim CSV/ledger paths in monograph Markdown tables.

Defaults to dry-run (--scan). Pass --apply to write verified updates.
Explicitly excludes docs/DATA_DICTIONARY.md and never renames files on disk.
"""

from __future__ import annotations

import argparse
import os
import re
import sys
from pathlib import Path
from urllib.parse import unquote

FENCE = chr(96) * 3
TILDE_FENCE = "~" * 3
TICK = chr(96)

MD_LINK_RE = re.compile(r"\[[^\]]*\]\([^)]+\)")
BACKTICK_RE = re.compile(rf"(?<!{TICK}){TICK}([^{TICK}\n]+){TICK}(?!{TICK})")
SEP_ROW_RE = re.compile(r"^\|?[\s:\-|]+\|?$")
TABLE_NUM_RE = re.compile(r"^Table(\d+[A-Za-z]?)_")
LOCAL_RATES_RE = re.compile(r"^LocalRates_Regional_Report(\d+)_")

# Explicit exclusions (machine-audited verbatim vaults).
EXCLUDED_FILES = {
    "docs/DATA_DICTIONARY.md",
}

PROFILE_TAGS = {
    "NZ_Dunedin1972": "NZ",
    "NZ_Dunedin1972_SDG": "NZ-SDG",
    "NZ_GUiNZ2009": "NZ-GUiNZ",
    "FI_FBC1987": "FI",
    "FI_Peruskoulu1967": "FI-1967",
    "SE_SCB1987": "SE",
}

# Pin exact on-disk targets for multi-match wildcard shorthands.
# Only used when the target exists on disk; otherwise --scan lists actual matches.
GLOB_OVERRIDES: dict[str, str] = {
    "FI_FBC1987/Table32_*": "output/FI_FBC1987/Table32_Finland_OutOfSample_Validation_Moments.csv",
    "output/FI_FBC1987/Table32_*": "output/FI_FBC1987/Table32_Finland_OutOfSample_Validation_Moments.csv",
    "SE_SCB1987/Table48_*": "output/SE_SCB1987/Table48_Sweden_OutOfSample_Validation_Moments.csv",
    "output/SE_SCB1987/Table48_*": "output/SE_SCB1987/Table48_Sweden_OutOfSample_Validation_Moments.csv",
}

# Curated compact display labels (edit here after inspecting --scan output).
CSV_LABEL_OVERRIDES: dict[str, str] = {
    "LocalRates_Regional_Report6_Dunedin_22.csv": f"{TICK}LocalRates Report 6{TICK}",
}

PRODUCER_LABEL_OVERRIDES: dict[str, str] = {
    "Compute_4Sector_FlowOfFunds_Ledger.m": f"{TICK}4-Sector SFC{TICK}",
    "Compute_Local_Rates_And_Infra_Dividend_Ledger.m": f"{TICK}Local Rates & Infra{TICK}",
    "Compute_Statutory_Rates_Cap_Sidecar.m": f"{TICK}Statutory Rates Cap{TICK}",
}

EXPLORER_LABELS: dict[str, str] = {
    "igwelfare_policy_mirage_explorer.html": f"{TICK}Policy Mirage{TICK}",
    "igwelfare_sankey_explorer.html": f"{TICK}Sankey Explorer{TICK}",
    "igwelfare_clearinghouse_explorer.html": f"{TICK}Clearinghouse{TICK}",
}


def discover_target_docs(repo_root: Path) -> list[Path]:
    patterns = [
        "Document 1[A-I].md",
        "Document 2*.md",
        "Document 3.md",
        "Document 4.md",
        "Document 5.md",
    ]
    found: dict[str, Path] = {}
    for pat in patterns:
        for p in sorted(repo_root.glob(pat)):
            rel = p.relative_to(repo_root).as_posix()
            if p.is_file() and rel not in EXCLUDED_FILES:
                found[rel] = p
    return [found[k] for k in sorted(found)]


def discover_profiles(repo_root: Path) -> set[str]:
    out_dir = repo_root / "output"
    if not out_dir.is_dir():
        return set(PROFILE_TAGS.keys())
    return {p.name for p in out_dir.iterdir() if p.is_dir()}


def is_separator_row(line: str) -> bool:
    s = line.strip()
    return "|" in s and "-" in s and bool(SEP_ROW_RE.match(s))


def split_row_cells(line: str) -> tuple[str, list[str]]:
    indent = line[: len(line) - len(line.lstrip(" "))]
    stripped = line.strip()
    if stripped.startswith("|"):
        stripped = stripped[1:]
    if stripped.endswith("|") and not stripped.endswith(r"\|"):
        stripped = stripped[:-1]
    cells = re.split(r"(?<!\\)\|", stripped)
    return indent, cells


def make_csv_label(rel_posix: str) -> str:
    parts = Path(rel_posix).parts
    fname = parts[-1]
    profile = parts[1] if len(parts) >= 3 and parts[0] == "output" else ""
    tag = PROFILE_TAGS.get(profile, profile)

    if fname in CSV_LABEL_OVERRIDES:
        base = CSV_LABEL_OVERRIDES[fname]
    else:
        m_tbl = TABLE_NUM_RE.match(fname)
        m_lr = LOCAL_RATES_RE.match(fname)
        if m_tbl:
            base = f"{TICK}Table {m_tbl.group(1)}{TICK}"
        elif m_lr:
            base = f"{TICK}LocalRates Report {m_lr.group(1)}{TICK}"
        else:
            stem = Path(fname).stem
            if profile and stem.endswith("_" + profile):
                stem = stem[: -(len(profile) + 1)]
            clean = stem.replace("_", " ").strip()
            base = f"{TICK}{clean}{TICK}"

    return f"{base} ({tag})" if tag else base


def make_producer_label(rel_posix: str) -> str:
    fname = Path(rel_posix).name
    if fname in PRODUCER_LABEL_OVERRIDES:
        return PRODUCER_LABEL_OVERRIDES[fname]

    stem = Path(fname).stem
    for prefix in ("Compute_", "Export_", "Build_", "Generate_", "Solve_", "Eval_"):
        if stem.startswith(prefix):
            stem = stem[len(prefix) :]
            break
    for suffix in ("_Ledger", "_Sidecar", "_Table"):
        if stem.endswith(suffix):
            stem = stem[: -len(suffix)]
            break

    # Compact common tokens and split camelCase cleanly.
    stem = re.sub(r"(\d+)([A-Z][a-z]+)", r"\1-\2", stem)
    stem = stem.replace("_And_", "_&_")
    stem = stem.replace("_", " ")
    stem = re.sub(r"(?<=[a-z0-9])(?=[A-Z])", " ", stem)
    stem = re.sub(r"\s+", " ", stem).strip()
    return f"{TICK}{stem}{TICK}"


def resolve_token(
    raw: str, repo_root: Path, profiles: set[str]
) -> tuple[str, Path | None, str, list[str]]:
    """Return (status, abs_path, display_label, candidates).

    status in {"skip", "ok", "ambiguous", "missing"}.
    """
    token = raw.strip()
    if not token or " " in token:
        return ("skip", None, "", [])

    # 1. Explicit HTML explorers under docs/.
    if token.startswith("docs/") and token.endswith("_explorer.html"):
        cand = repo_root / token
        if cand.is_file():
            label = EXPLORER_LABELS.get(cand.name, f"{TICK}{cand.stem}{TICK}")
            return ("ok", cand, label, [])
        return ("missing", None, "", [token])

    # 2. MATLAB/Octave producer files under src/ (or bare *_Ledger.m / *_Sidecar.m).
    if token.endswith(".m"):
        if "*" in token:
            return ("skip", None, "", [])
        if token.startswith("src/"):
            cand = repo_root / token
            if cand.is_file():
                rel = cand.relative_to(repo_root).as_posix()
                return ("ok", cand, make_producer_label(rel), [])
            return ("missing", None, "", [token])
        if "/" not in token and (
            token.endswith("_Ledger.m") or token.endswith("_Sidecar.m")
        ):
            cand = repo_root / "src" / "ledgers" / token
            if cand.is_file():
                rel = cand.relative_to(repo_root).as_posix()
                return ("ok", cand, make_producer_label(rel), [])
        return ("skip", None, "", [])

    # 3. Solved CSVs or wildcard CSV globs under output/<Profile>/ or <Profile>/.
    rel_csv: str | None = None
    if token.startswith("output/") and (token.endswith(".csv") or "*" in token):
        rel_csv = token
    else:
        first_seg = token.split("/", 1)[0] if "/" in token else ""
        if first_seg in profiles and (token.endswith(".csv") or "*" in token):
            rel_csv = f"output/{token}"

    if rel_csv is None:
        return ("skip", None, "", [])

    if "*" in rel_csv:
        override = GLOB_OVERRIDES.get(token) or GLOB_OVERRIDES.get(rel_csv)
        if override and (repo_root / override).is_file():
            cand = repo_root / override
            rel = cand.relative_to(repo_root).as_posix()
            return ("ok", cand, make_csv_label(rel), [])

        matches = sorted(
            p for p in repo_root.glob(rel_csv) if p.is_file() and p.suffix == ".csv"
        )
        if len(matches) == 1:
            cand = matches[0]
            rel = cand.relative_to(repo_root).as_posix()
            return ("ok", cand, make_csv_label(rel), [])
        rel_matches = [m.relative_to(repo_root).as_posix() for m in matches]
        return ("ambiguous", None, "", rel_matches)

    cand = repo_root / rel_csv
    if cand.is_file():
        rel = cand.relative_to(repo_root).as_posix()
        return ("ok", cand, make_csv_label(rel), [])
    if not token.startswith("output/"):
        for alt_root in ("profiles", "data"):
            if (repo_root / alt_root / token).is_file():
                return ("skip", None, "", [])
    return ("missing", None, "", [rel_csv])


def process_cell(
    cell: str,
    md_path: Path,
    repo_root: Path,
    profiles: set[str],
    issues: list[str],
    line_no: int,
) -> tuple[str, bool]:
    # Mask pre-existing Markdown links so re-runs are strictly idempotent.
    existing_links: list[str] = []

    def _mask(match: re.Match[str]) -> str:
        existing_links.append(match.group(0))
        return f"\x00LINK{len(existing_links) - 1}\x00"

    masked = MD_LINK_RE.sub(_mask, cell)
    changed = False
    replaced_non_glob_names: list[str] = []

    def _replace_backtick(match: re.Match[str]) -> str:
        nonlocal changed
        raw = match.group(1)
        status, abs_path, label, cands = resolve_token(raw, repo_root, profiles)
        if status == "skip":
            return match.group(0)
        if status == "ok" and abs_path is not None:
            rel_link = Path(os.path.relpath(abs_path, md_path.parent)).as_posix()
            changed = True
            if "*" not in raw:
                replaced_non_glob_names.append(Path(raw).name)
            return f"[{label}]({rel_link})"
        if status == "ambiguous":
            cand_msg = ", ".join(cands) if cands else "NO MATCHES ON DISK"
            issues.append(
                f"{md_path.name}:{line_no}: AMBIGUOUS GLOB {raw} -> [{cand_msg}]"
            )
            return match.group(0)
        issues.append(f"{md_path.name}:{line_no}: MISSING ON DISK {raw}")
        return match.group(0)

    updated = BACKTICK_RE.sub(_replace_backtick, masked)

    if changed:
        # Join adjacent multi-file links in the same cell with middle dot.
        updated = re.sub(r"\)\s*(?:&|and)\s*\[", ") · [", updated)

    # Restore pre-existing links.
    for idx, orig_link in enumerate(existing_links):
        updated = updated.replace(f"\x00LINK{idx}\x00", orig_link)

    # Parity invariant: every non-glob filename must remain verbatim in the cell.
    for fname in replaced_non_glob_names:
        if fname not in updated:
            raise AssertionError(
                f"Parity substring {fname} lost in {md_path.name}:{line_no}"
            )

    return updated, changed


def process_document(
    md_path: Path, repo_root: Path, profiles: set[str]
) -> tuple[str, list[tuple[int, str, str]], list[str]]:
    original = md_path.read_text(encoding="utf-8")
    lines = original.splitlines(keepends=False)
    out_lines: list[str] = []
    changes: list[tuple[int, str, str]] = []
    issues: list[str] = []

    in_fence = False
    for idx, line in enumerate(lines):
        stripped = line.strip()
        if stripped.startswith(FENCE) or stripped.startswith(TILDE_FENCE):
            in_fence = not in_fence
            out_lines.append(line)
            continue

        is_table_data = (
            not in_fence
            and "|" in stripped
            and not is_separator_row(line)
            and not (idx + 1 < len(lines) and is_separator_row(lines[idx + 1]))
        )

        if not is_table_data:
            out_lines.append(line)
            continue

        indent, cells = split_row_cells(line)
        row_changed = False
        new_cells: list[str] = []

        for cell in cells:
            new_cell, cell_changed = process_cell(
                cell, md_path, repo_root, profiles, issues, idx + 1
            )
            if cell_changed:
                row_changed = True
                changes.append((idx + 1, cell.strip(), new_cell.strip()))
            new_cells.append(new_cell.strip())

        if row_changed:
            rebuilt = f"{indent}| " + " | ".join(new_cells) + " |"
            out_lines.append(rebuilt)
        else:
            out_lines.append(line)

    trailing_nl = "\n" if original.endswith("\n") else ""
    new_text = "\n".join(out_lines) + trailing_nl
    return new_text, changes, issues


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Scan or alias wide CSV/ledger paths in monograph Markdown tables."
    )
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Write verified changes to disk (default is dry-run scan).",
    )
    parser.add_argument(
        "--files",
        nargs="*",
        help="Optional subset of Markdown files to process (relative to repo root).",
    )
    args = parser.parse_args()

    repo_root = Path.cwd().resolve()
    profiles = discover_profiles(repo_root)

    if args.files:
        docs = [repo_root / f for f in args.files]
        for d in docs:
            if not d.is_file():
                print(f"ERROR: File not found: {d}", file=sys.stderr)
                return 2
            if d.relative_to(repo_root).as_posix() in EXCLUDED_FILES:
                print(f"ERROR: Explicitly excluded file: {d}", file=sys.stderr)
                return 2
    else:
        docs = discover_target_docs(repo_root)

    total_cells = 0
    total_files = 0
    all_issues: list[str] = []
    pending_writes: list[tuple[Path, str]] = []

    for md_path in docs:
        new_text, changes, issues = process_document(md_path, repo_root, profiles)
        all_issues.extend(issues)

        if not changes:
            continue

        total_files += 1
        total_cells += len(changes)
        rel_doc = md_path.relative_to(repo_root).as_posix()
        print(f"\n=== {rel_doc} ({len(changes)} cells) ===")
        for line_no, before, after in changes:
            print(f"  L{line_no:04d} BEFORE ({len(before):3d} ch): {before}")
            print(f"  L{line_no:04d} AFTER  ({len(after):3d} ch): {after}")

        if "\t" in new_text:
            all_issues.append(f"{rel_doc}: TAB CHARACTER DETECTED")
        else:
            pending_writes.append((md_path, new_text))

    print("\n--- SUMMARY ---")
    print(f"Scanned documents : {len(docs)}")
    print(f"Documents to edit : {total_files}")
    print(f"Table cells       : {total_cells}")
    print(f"Issues / globs    : {len(all_issues)}")

    if all_issues:
        print("\n--- UNRESOLVED / AMBIGUOUS ---")
        for item in all_issues:
            print(f"  * {item}")

    if not args.apply:
        print("\nDry-run complete. Re-run with --apply once labels and globs are verified.")
        return 1 if all_issues else 0

    if all_issues:
        print(
            "\nABORTED: Resolve all ambiguous globs / missing paths before --apply.",
            file=sys.stderr,
        )
        return 1

    for md_path, new_text in pending_writes:
        # Final link-existence guard across non-fenced text in every written file.
        guard_lines: list[str] = []
        in_guard_fence = False
        for gline in new_text.splitlines():
            gs = gline.strip()
            if gs.startswith(FENCE) or gs.startswith(TILDE_FENCE):
                in_guard_fence = not in_guard_fence
                continue
            if not in_guard_fence:
                guard_lines.append(gline)
        guard_text = "\n".join(guard_lines)

        for match in MD_LINK_RE.finditer(guard_text):
            raw_target = match.group(0).split("](", 1)[1][:-1].strip()
            if raw_target.startswith("<") and ">" in raw_target:
                target = raw_target[1 : raw_target.index(">")]
            else:
                target = raw_target.split(None, 1)[0] if raw_target else ""
            if not target or target.startswith(("http://", "https://", "#", "mailto:")):
                continue
            target_file = unquote(target.split("#", 1)[0])
            if target_file and not (md_path.parent / target_file).resolve().exists():
                raise AssertionError(
                    f"Broken relative link in {md_path.name}: {target}"
                )
        md_path.write_text(new_text, encoding="utf-8")
        print(f"WROTE: {md_path.relative_to(repo_root).as_posix()}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
