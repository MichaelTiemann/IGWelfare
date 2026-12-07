import pathlib, re

docs = [
    "README.md",
    "USER_GUIDE.md",
    "Document 2A.md",
    "Document 2B.md",
    "Document 2C.md",
    "Document 2D.md",
    "Document 2E.md",
    "Document 2T.md",
]

bad_macros = re.compile(
    r"\\(?:implies|impliedby|iff|blacksquare|square|substack|dfrac|tfrac|lvert|rvert|lVert|rVert|boldsymbol|bm|pmb|colon|text\{[^}]*\s[^}]*\})\b"
    r"|ight[)\]\}]"
)

date_pat = re.compile(
    r"\b(?:January|February|March|April|May|June|July|August|September|October|November|December)\s+2026\b"
    r"|\bv?2026[-.](?:0[1-9]|1[0-2])(?:[-.][0-9]{1,2})?\b"
)

out_lines = []
for name in docs:
    p = pathlib.Path(name)
    if not p.exists():
        continue
    txt = p.read_text(encoding="utf-8")
    ctrl = [(idx + 1, ord(c)) for idx, line in enumerate(txt.splitlines()) for c in line if ord(c) < 32 and c != "\t"]
    out_lines.append("=" * 80)
    out_lines.append(f"FILE: {name} ({len(txt.splitlines())} lines, ctrl_chars={len(ctrl)})")
    out_lines.append("=" * 80)
    if ctrl:
        out_lines.append(f"  CONTROL CHARS: {ctrl[:10]}")

    for idx, line in enumerate(txt.splitlines(), 1):
        m_mac = bad_macros.findall(line)
        m_dat = date_pat.findall(line)
        if m_mac:
            out_lines.append(f"  [MACRO L{idx:4d}] {m_mac} :: {line.strip()[:160]}")
        if m_dat:
            out_lines.append(f"  [DATE  L{idx:4d}] {m_dat} :: {line.strip()[:160]}")

report_path = pathlib.Path("output/monograph_macro_date_audit.txt")
report_path.parent.mkdir(exist_ok=True)
report_path.write_text("\n".join(out_lines) + "\n", encoding="utf-8")
print(f"Wrote {report_path} ({len(out_lines)} lines). Summary:")
for ln in out_lines:
    if ln.startswith("FILE:") or ln.startswith("  ["):
        print(ln)
