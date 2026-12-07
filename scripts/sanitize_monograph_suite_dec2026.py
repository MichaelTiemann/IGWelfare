import pathlib, re

root = pathlib.Path(".")
targets = sorted(root.glob("Document *.md")) + [root / "README.md", root / "USER_GUIDE.md"]

# Match unsupported AMS/LaTeX macros OR orphaned 'ight)' not preceded by '\r' or an ASCII letter (e.g. 'right)', 'weight)')
verify_bad = re.compile(
    r"\\(?:implies|impliedby|iff|blacksquare|square|substack|dfrac|tfrac|lvert|rvert|lVert|rVert|boldsymbol|bm|pmb)\b"
    r"|(?<![\\A-Za-z])ight[)\]\}]"
)

for p in targets:
    if not p.exists():
        continue
    orig = p.read_text(encoding="utf-8")
    txt = orig

    # 1. Update monograph header / metadata dates to December 2026 (preserving bibliography citations)
    lines = txt.splitlines()
    for i in range(min(25, len(lines))):
        if any(k in lines[i] for k in ["Date:", "*Date:*", "**Date:**", "Version:", "Updated:", "2026 |"]):
            lines[i] = re.sub(
                r"\b(?:January|February|March|April|May|June|July|August|September|October|November)\s+2026\b",
                "December 2026",
                lines[i],
            )
    txt = "\n".join(lines) + ("\n" if orig.endswith("\n") else "")

    # Ensure Document 2D.md and Document 2E.md carry the canonical December 2026 banner line
    if p.name in ("Document 2D.md", "Document 2E.md") and "December 2026" not in "\n".join(txt.splitlines()[:12]):
        hdr_lines = txt.splitlines()
        insert_line = "**Date:** December 2026 | **Code & Replication Repository:** [github.com/MichaelTiemann/IGWelfare](https://github.com/MichaelTiemann/IGWelfare)"
        if len(hdr_lines) >= 3 and hdr_lines[0].startswith("# "):
            hdr_lines.insert(2, "")
            hdr_lines.insert(2, insert_line)
            txt = "\n".join(hdr_lines) + "\n"

    # 2. Replace \substack{A \\ B} -> {A, B}
    def repl_substack(m):
        inner = m.group(1)
        parts = [seg.strip() for seg in inner.split(r"\\") if seg.strip()]
        return "{" + ", ".join(parts) + "}"

    txt = re.sub(r"\\substack\{([^{}]*(?:\{[^{}]*\}[^{}]*)*)\}", repl_substack, txt)

    # 3. Replace standalone and inline QED tokens
    txt = txt.replace("$`\\blacksquare`$", "$`\\mathrm{Q.E.D.}`$")
    txt = txt.replace("$\\blacksquare$", "$`\\mathrm{Q.E.D.}`$")
    txt = re.sub(r"\\blacksquare\b", r"\\mathrm{Q.E.D.}", txt)
    txt = re.sub(r"\\square\b", r"\\mathrm{Q.E.D.}", txt)

    # 4. Replace AMS arrow macros with standard TeX arrows
    txt = txt.replace("$\\implies$", "$`\\Rightarrow`$")
    txt = re.sub(r"\\implies\b", r"\\Rightarrow", txt)
    txt = re.sub(r"\\impliedby\b", r"\\Leftarrow", txt)
    txt = re.sub(r"\\iff\b", r"\\Leftrightarrow", txt)

    # 5. Clean \dfrac/\tfrac, \lvert/\rvert, and \text{if } -> \mathrm{if}\ 
    txt = re.sub(r"\\[dt]frac\b", r"\\frac", txt)
    txt = re.sub(r"\\[lr]vert\b", r"\\vert", txt)
    txt = txt.replace(r"\text{if }", r"\mathrm{if}\ ")

    # 6. Isolate single-line $$...$$ blocks onto physical newlines
    def isolate_display_math(m):
        body = m.group(1).strip()
        return f"$$\n{body}\n$$"

    txt = re.sub(r"(?m)^\$\$([^\n$]+)\$\$\s*$", isolate_display_math, txt)

    # Verify zero remaining unsupported macros in this file
    rem = verify_bad.findall(txt)
    assert not rem, f"{p.name} still has unsupported macros: {rem}"

    if txt != orig:
        p.write_text(txt, encoding="utf-8")
        print(f"[UPDATED] {p.name}")
    else:
        print(f"[CLEAN]   {p.name}")
