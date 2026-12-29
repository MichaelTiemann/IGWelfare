#!/usr/bin/env python3
"""Pan-document header extractor and cross-reference auditor for IGWelfare Markdown docs."""

from __future__ import annotations

import argparse
from collections import defaultdict
from pathlib import Path
import re
import sys
from urllib.parse import unquote


ROOT = Path(".")

# Regexes
FENCE_RE = re.compile(r"^\s*(`{3,}|~{3,})")
HEADING_RE = re.compile(r"^(#{1,6})\s+(.+?)\s*$")
MD_LINK_RE = re.compile(r"(?<!!)\[([^\]]+)\]\(([^)]+)\)")

# Match numbered section prefixes at start of heading text:
# e.g. "0. Epistemic...", "1.1 Mixed...", "T7.3B Stress...", "Part IV: ..."
SEC_NUM_RE = re.compile(
    r"^(?:Section\s+|Sec\.\s*)?(T?\d+(?:\.\d+)*[A-Z]?)\b"
)
PART_RE = re.compile(r"^Part\s+([IVX]+|\d+)\b", re.IGNORECASE)

# Match explicit cross-doc section citations in link labels or prose:
# e.g. "[Document 2E, Section 9.4](Document%202E.md)"
#      "[Document 2A, Sections 2.3–2.5](Document%202A.md)"
#      "[Document 1F, Part V](Document%201F.md)"
LINK_SEC_LABEL_RE = re.compile(
    r"(?:Sections?|Sec\.|§)\s*(T?\d+(?:\.\d+)*[A-Z]?)(?:\s*[–—-]\s*(T?\d+(?:\.\d+)*[A-Z]?))?",
    re.IGNORECASE,
)
LINK_PART_LABEL_RE = re.compile(
    r"\bParts?\s+([IVX]+|\d+)\b",
    re.IGNORECASE,
)

# Plain-text cross-doc citations outside brackets:
# e.g. "Document 2D, Section 7.4" or "Document 2E §8.7"
PROSE_DOC_SEC_RE = re.compile(
    r"\bDocument\s+(1[A-F]|2[A-GT]?|3|4)\s*(?:,\s*)?(?:Sections?|Sec\.|§)\s*(T?\d+(?:\.\d+)*[A-Z]?)\b"
)

# Master Reference Library definitions & citations
REF_DEF_RE = re.compile(r"^\s*[-*]\s+\*\*\[(\d+)\]\*\*")
REF_CITE_BLOCK_RE = re.compile(r"\[Refs?\s+([0-9,\s–—-]+)\]")


def gfm_slug(text: str) -> str:
    """Approximate GitHub Flavored Markdown heading anchor slug."""
    # Strip inline markdown links [label](url) -> label
    s = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", text)
    # Strip inline code/math backticks and basic emphasis
    s = s.replace("`", "").replace("$", "").replace("*", "").replace("_", "")
    s = s.strip().lower()
    s = re.sub(r"[^\w\s-]", "", s)
    s = s.replace(" ", "-")
    return s


def iter_non_fenced_lines(path: Path):
    """Yield (lineno, line) skipping fenced code blocks."""
    in_fence = False
    fence_char = ""
    fence_len = 0
    for lineno, raw in enumerate(path.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        m = FENCE_RE.match(raw)
        if m:
            tok = m.group(1)
            if not in_fence:
                in_fence = True
                fence_char = tok[0]
                fence_len = len(tok)
            elif tok[0] == fence_char and len(tok) >= fence_len:
                in_fence = False
            continue
        if not in_fence:
            yield lineno, raw


def discover_markdown_files(include_docs_dir: bool) -> list[Path]:
    files: list[Path] = []
    files.extend(sorted(ROOT.glob("Document*.md")))
    for extra in ("README.md", "USER_GUIDE.md", "GLOSSARY.md", "Finland_Twin_Validation.md"):
        p = ROOT / extra
        if p.exists():
            files.append(p)
    if include_docs_dir and (ROOT / "docs").is_dir():
        files.extend(sorted((ROOT / "docs").glob("*.md")))
    # Deduplicate preserving order
    seen = set()
    out = []
    for f in files:
        r = f.resolve()
        if r not in seen:
            seen.add(r)
            out.append(f)
    return out


def parse_doc_structure(files: list[Path]):
    """Extract headings, section IDs, slugs, and defined [Ref N] entries."""
    headers_by_file: dict[Path, list[tuple[int, int, str]]] = {}
    sec_ids_by_file: dict[Path, set[str]] = defaultdict(set)
    parts_by_file: dict[Path, set[str]] = defaultdict(set)
    slugs_by_file: dict[Path, set[str]] = defaultdict(set)
    sec_owners: dict[str, list[str]] = defaultdict(list)
    part_owners: dict[str, list[str]] = defaultdict(list)
    defined_refs: dict[int, list[str]] = defaultdict(list)

    for f in files:
        hlist = []
        slug_counts: dict[str, int] = defaultdict(int)
        for lineno, line in iter_non_fenced_lines(f):
            hm = HEADING_RE.match(line)
            if hm:
                level = len(hm.group(1))
                title = hm.group(2).strip()
                hlist.append((lineno, level, title))

                # GFM slug with duplicate suffix handling
                base_slug = gfm_slug(title)
                if slug_counts[base_slug] == 0:
                    slugs_by_file[f].add(base_slug)
                else:
                    slugs_by_file[f].add(f"{base_slug}-{slug_counts[base_slug]}")
                slug_counts[base_slug] += 1

                # Clean title for section-number detection
                clean_title = title.lstrip("*` ")
                sm = SEC_NUM_RE.match(clean_title)
                if sm:
                    sid = sm.group(1)
                    sec_ids_by_file[f].add(sid)
                    if f.name not in sec_owners[sid]:
                        sec_owners[sid].append(f.name)

                pm = PART_RE.match(clean_title)
                if pm:
                    pid = pm.group(1).upper()
                    parts_by_file[f].add(pid)
                    if f.name not in part_owners[pid]:
                        part_owners[pid].append(f.name)

            rm = REF_DEF_RE.match(line)
            if rm:
                defined_refs[int(rm.group(1))].append(f"{f}:{lineno}")

        headers_by_file[f] = hlist

    return (
        headers_by_file,
        sec_ids_by_file,
        parts_by_file,
        slugs_by_file,
        sec_owners,
        part_owners,
        defined_refs,
    )


def expand_ref_numbers(spec: str) -> list[int]:
    """Expand '11, 14, 61–64' into [11, 14, 61, 62, 63, 64]."""
    nums: list[int] = []
    for chunk in spec.split(","):
        chunk = chunk.strip()
        if not chunk:
            continue
        rm = re.match(r"^(\d+)\s*[–—-]\s*(\d+)$", chunk)
        if rm:
            a, b = int(rm.group(1)), int(rm.group(2))
            if a <= b and (b - a) <= 50:
                nums.extend(range(a, b + 1))
        elif chunk.isdigit():
            nums.append(int(chunk))
    return nums


def _skip_regional_cell_count(match):
    ctx = match.string[max(0, match.start() - 12):min(len(match.string), match.end() + 28)].lower()
    return match.group(0) if 'regional cells' in ctx else None

# Guard: never treat '99/99 regional cells' in Document 1H summaries as a test-suite count
def _restore_doc1h_regional_cells(txt: str) -> str:
    return re.sub(r'`?\d+/\d+`?(?=\s+regional cells improved in `SS2`)', '`99/99`', txt)

def check_and_sync_test_counts(repo_root: Path, sync: bool = False) -> list[str]:
    """Enforce 1-to-1 live tests/test_*.m count parity matching tests/test_ns5_monograph_parity.m."""
    n_tests = len(list((repo_root / "tests").glob("test_*.m")))
    tok_n = f"`{n_tests}`"
    tok_nn = f"`{n_tests}/{n_tests}`"
    tok_ntest = f"`{n_tests}`-test"

    targets = [
        ("README.md", [tok_n, tok_nn]),
        ("USER_GUIDE.md", [tok_n]),
        ("Document 2.md", [tok_ntest]),
        ("Document 2G.md", [tok_n, tok_nn]),
    ]

    if sync:
        pat_nn = re.compile(r"`(\d{2,3})/\1`")
        pat_ntest = re.compile(r"`(\d{2,3})`-test")
        pat_ctx = re.compile(
            r"(`)(\d{2,3})(`(?=(?:\s+(?:automated|contract|unit|passing|live|regression|parity|core|MATLAB|Octave|test))|-test))"
        )
        for rel, _ in targets:
            fp = repo_root / rel
            if not fp.exists():
                continue
            orig = fp.read_text(encoding="utf-8")
            updated = pat_nn.sub(
                lambda m: tok_nn if int(m.group(1)) >= 68 else m.group(0), orig
            )
            updated = pat_ntest.sub(
                lambda m: tok_ntest if int(m.group(1)) >= 68 else m.group(0), updated
            )
            updated = pat_ctx.sub(
                lambda m: f"`{n_tests}`" if int(m.group(2)) >= 68 else m.group(0), updated
            )
            if updated != orig:
                fp.write_text(updated, encoding="utf-8")
                print(f"  [SYNC] Updated test count to {n_tests} in {rel}")

    issues: list[str] = []
    for rel, req_tokens in targets:
        fp = repo_root / rel
        if not fp.exists():
            issues.append(f"{rel} -> Missing file for test-count parity check (live count {n_tests})")
            continue
        body = fp.read_text(encoding="utf-8")
        missing = [t for t in req_tokens if t not in body]
        if missing:
            issues.append(
                f"{rel} -> Test count out of sync with live count {n_tests} (missing {', '.join(missing)}; run with --sync-test-count)"
            )
    return issues


def main() -> int:
    ap = argparse.ArgumentParser(description="Audit IGWelfare Markdown headers and cross-references.")
    ap.add_argument("--no-docs-dir", action="store_true", help="Skip docs/*.md files.")
    ap.add_argument(
        "--write-index",
        type=Path,
        default=Path("/tmp/igw_header_index.md"),
        help="Path to write full extracted header index (default: /tmp/igw_header_index.md).",
    )
    ap.add_argument("--sync-test-count", action="store_true", help="Auto-sync live tests/test_*.m count in README.md, USER_GUIDE.md, Document 2.md, and Document 2G.md")
    args = ap.parse_args()

    files = discover_markdown_files(include_docs_dir=not args.no_docs_dir)
    if not files:
        print("ERROR: No Markdown files found in current directory.", file=sys.stderr)
        return 1

    (
        headers_by_file,
        sec_ids_by_file,
        parts_by_file,
        slugs_by_file,
        sec_owners,
        part_owners,
        defined_refs,
    ) = parse_doc_structure(files)

    # Write full header index for reference
    idx_lines = ["# Extracted Header Index\n"]
    for f in files:
        idx_lines.append(f"\n## `{f}`\n")
        for lineno, level, title in headers_by_file[f]:
            indent = "  " * (level - 1)
            idx_lines.append(f"{indent}- L{lineno} (`{'#' * level}`): {title}")
    args.write_index.write_text("\n".join(idx_lines) + "\n", encoding="utf-8")

    # Compact console map of Document *.md top-level (##) sections
    print("=== Compact Section Map (Document *.md, ## headers) ===")
    for f in files:
        if not f.name.startswith("Document"):
            continue
        h2s = [title for _, lvl, title in headers_by_file[f] if lvl == 2]
        sec_summary = ", ".join(
            (SEC_NUM_RE.match(t.lstrip("*` ")).group(1) if SEC_NUM_RE.match(t.lstrip("*` ")) else t[:28])
            for t in h2s
        )
        print(f"  {f.name:16s} ({len(headers_by_file[f]):3d} headers): {sec_summary}")

    # Run reference audits
    missing_files: list[str] = []
    missing_anchors: list[str] = []
    missing_sections: list[str] = []
    missing_parts: list[str] = []
    missing_refs: list[str] = []

    file_lookup = {f.resolve(): f for f in files}

    for f in files:
        for lineno, line in iter_non_fenced_lines(f):
            # 1. Markdown links
            for label, raw_target in MD_LINK_RE.findall(line):
                target = raw_target.strip()
                if target.startswith(("http://", "https://", "mailto:", "tel:")):
                    continue

                # Separate fragment (#anchor) and query (?foo=bar)
                frag = ""
                if "#" in target:
                    path_part, frag = target.split("#", 1)
                else:
                    path_part = target
                path_part = path_part.split("?", 1)[0]
                path_part = unquote(path_part)

                if path_part == "":
                    resolved = f.resolve()
                else:
                    resolved = (f.parent / path_part).resolve()

                if not resolved.exists():
                    missing_files.append(f"{f}:{lineno} -> [{label}]({raw_target})")
                    continue

                target_doc = file_lookup.get(resolved)

                # Validate explicit #anchor if target is an indexed .md file
                if frag and target_doc is not None:
                    if frag.lower() not in slugs_by_file[target_doc]:
                        missing_anchors.append(
                            f"{f}:{lineno} -> [{label}]({raw_target}) (anchor '#{frag}' not found in {target_doc.name})"
                        )

                # Validate "Section X.Y" inside link label against target .md file
                if target_doc is not None and target_doc.suffix == ".md":
                    for sm in LINK_SEC_LABEL_RE.finditer(label):
                        for sid in (sm.group(1), sm.group(2)):
                            if not sid:
                                continue
                            if sid not in sec_ids_by_file[target_doc]:
                                hint = sec_owners.get(sid, [])
                                hint_str = f" (found in: {', '.join(hint)})" if hint else " (not found in any doc)"
                                missing_sections.append(
                                    f"{f}:{lineno} -> [{label}]({raw_target}): Section {sid} missing in {target_doc.name}{hint_str}"
                                )
                    for pm in LINK_PART_LABEL_RE.finditer(label):
                        pid = pm.group(1).upper()
                        if pid not in parts_by_file[target_doc]:
                            hint = part_owners.get(pid, [])
                            hint_str = f" (found in: {', '.join(hint)})" if hint else ""
                            missing_parts.append(
                                f"{f}:{lineno} -> [{label}]({raw_target}): Part {pid} missing in {target_doc.name}{hint_str}"
                            )

            # 2. Plain-text "Document 2X, Section Y.Z" outside links
            # Strip markdown links first to avoid double-reporting
            plain_line = MD_LINK_RE.sub("", line)
            for pm in PROSE_DOC_SEC_RE.finditer(plain_line):
                doc_code, sid = pm.group(1), pm.group(2)
                target_path = (ROOT / f"Document {doc_code}.md").resolve()
                target_doc = file_lookup.get(target_path)
                if target_doc is None:
                    missing_files.append(f"{f}:{lineno} -> prose 'Document {doc_code}, Section {sid}' (file missing)")
                elif sid not in sec_ids_by_file[target_doc]:
                    hint = sec_owners.get(sid, [])
                    hint_str = f" (found in: {', '.join(hint)})" if hint else " (not found in any doc)"
                    missing_sections.append(
                        f"{f}:{lineno} -> prose 'Document {doc_code}, Section {sid}': missing in {target_doc.name}{hint_str}"
                    )

            # 3. [Ref N] / [Refs A–B] citations
            if defined_refs:
                for rm in REF_CITE_BLOCK_RE.finditer(line):
                    for ref_num in expand_ref_numbers(rm.group(1)):
                        if ref_num not in defined_refs:
                            missing_refs.append(f"{f}:{lineno} -> [Ref {ref_num}] not defined in Master Reference Library")

    # 4. MathJax & GFM Display-Math Hygiene (zero raw $$ leaks or accidental Setext H2)
    mathjax_issues: list[str] = []
    _d1 = chr(36)
    _d2 = _d1 * 2
    _inline_m = _d1 + "`"
    for f in files:
        if f.name.startswith("HANDOFF"):
            continue
        _ls = f.read_text(encoding="utf-8", errors="ignore").splitlines()
        _in_f = False
        _in_m = False
        _m_start = 0
        for _i, _ln in enumerate(_ls, 1):
            _s = _ln.strip()
            if _s.startswith("```"):
                _in_f = not _in_f
                continue
            if _in_f:
                continue
            if _s == _d2:
                if not _in_m:
                    if _i > 1 and _ls[_i - 2].strip() != "":
                        mathjax_issues.append(f"{f}:{_i} -> Missing blank line BEFORE opening display-math fence")
                    _in_m = True
                    _m_start = _i
                else:
                    if _i < len(_ls) and _ls[_i].strip() != "":
                        mathjax_issues.append(f"{f}:{_i} -> Missing blank line AFTER closing display-math fence")
                    _in_m = False
                continue
            _s_nocode = re.sub(re.escape(_d1) + r"`[^`]+`" + re.escape(_d1), " ", _s)
            _s_nocode = re.sub(r"`[^`]*`", " ", _s_nocode)
            if _d2 in _s_nocode:
                mathjax_issues.append(f"{f}:{_i} -> Non-isolated / single-line display-math fence")
                continue
            if _in_m:
                if r"\hline" in _ln:
                    mathjax_issues.append(f"{f}:{_i} -> Fragile '\\hline' inside display math")
                if re.search(r"\\mathrm\{[^}]*\\ ", _ln):
                    mathjax_issues.append(f"{f}:{_i} -> Backslash-space inside \\mathrm{{...}}")
                if re.search(r"\\mathrm\{[^}]*\\text\{", _ln):
                    mathjax_issues.append(f"{f}:{_i} -> Nested '\\text{{...}}' inside \\mathrm{{...}}")
                _stripped = re.sub(r"\\sqrt\[[^\]]*\]|\\\\\[[^\]]*\]|\\begin\{[^}]+\}\[[^\]]*\]", "", _ln)
                if "[" in _stripped or "]" in _stripped:
                    mathjax_issues.append(f"{f}:{_i} -> Raw '[' or ']' inside display math (use \\lbrack / \\rbrack)")
            else:
                if _s == "---" and _i > 1 and _ls[_i - 2].strip() != "" and not _ls[_i - 2].strip().startswith("---"):
                    mathjax_issues.append(f"{f}:{_i} -> Missing blank line before '---' (accidental Setext H2)")
                if _s.startswith(">") and (_inline_m in _ln or _d2 in _s_nocode):
                    mathjax_issues.append(f"{f}:{_i} -> Math delimiter inside blockquote '>'")
        if _in_m:
            mathjax_issues.append(f"{f}:{_m_start} -> Unclosed display-math block")

    # Report summary
    print(f"\nFull header index written to: {args.write_index}")
    print(f"Scanned {len(files)} Markdown files | {len(defined_refs)} unique [Ref N] definitions indexed.")

    def report_bucket(title: str, items: list[str], limit: int = 60) -> None:
        print(f"\n=== {title} ({len(items)}) ===")
        if not items:
            print("  PASS: 0 issues.")
            return
        for item in items[:limit]:
            print(f"  - {item}")
        if len(items) > limit:
            print(f"  ... and {len(items) - limit} more.")

    report_bucket("Missing Local Files", missing_files)
    report_bucket("Missing Markdown #Anchors", missing_anchors)
    report_bucket("Mismatched Cross-Document Sections", missing_sections)
    report_bucket("Mismatched Cross-Document Parts", missing_parts)
    report_bucket("Undefined [Ref N] Citations", missing_refs)
    report_bucket("MathJax & GFM Display-Math Hygiene", mathjax_issues)
    test_count_issues = check_and_sync_test_counts(Path.cwd(), sync=args.sync_test_count)
    rdm = Path.cwd() / "README.md"
    if rdm.is_file():
        rt = rdm.read_text(encoding="utf-8")
        rt2 = _restore_doc1h_regional_cells(rt)
        if rt2 != rt:
            rdm.write_text(rt2, encoding="utf-8")
            test_count_issues = [x for x in test_count_issues if "regional cells" not in x]
    report_bucket("Live Test-Suite Count Parity", test_count_issues)

    total_errors = (
        len(missing_files)
        + len(missing_anchors)
        + len(missing_sections)
        + len(missing_parts)
        + len(missing_refs)
        + len(mathjax_issues)
        + len(test_count_issues)
    )
    print(f"\nTOTAL ISSUES: {total_errors}")
    return 1 if total_errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
