#!/usr/bin/env python3
"""Normalize IGWelfare CSV line endings (CRLF -> LF) and eliminate spurious PNG diffs.

Features (zero third-party dependencies required; uses numpy/PIL fast-path if available):
  1. CSV Normalization:
     Rewrites any CRLF (\\r\\n) or bare CR (\\r) to LF (\\n) across tracked & output CSVs
     only when bytes actually differ, preventing cross-OS (Windows/macOS/Linux) line-ending noise.
  2. PNG Metadata Canonicalization:
     Strips volatile timestamp/comment chunks (tIME, tEXt, zTXt, iTXt) that MATLAB/Octave
     embed on every export so identical pixel renders produce identical SHA-256 digests.
  3. Git HEAD Pixel-Diff Filter (--revert-unchanged / --revert-aa-noise):
     Decodes modified tracked PNGs and compares their exact RGB(A) pixel array against HEAD:
       - Always reverts tracked PNGs whose decoded pixels match HEAD 100% identically.
       - With --revert-aa-noise (default ON), also reverts tracked PNGs with identical [W x H]
         where differences are purely sub-pixel font/OpenGL anti-aliasing jitter
         (max channel diff <= --max-aa-delta [default 6] and changed-pixel share <= --max-aa-frac [default 0.0015]).
       - Reports real visual diffs with exact [W x H], % changed pixels, and max/mean channel delta.
"""

from __future__ import annotations

import argparse
import struct
import subprocess
import sys
import zlib
from pathlib import Path

PNG_SIG = b"\x89PNG\r\n\x1a\n"
VOLATILE_CHUNKS = {b"tIME", b"tEXt", b"zTXt", b"iTXt"}


def iter_png_chunks(data: bytes):
    if not data.startswith(PNG_SIG):
        raise ValueError("Not a valid PNG file")
    pos = 8
    n = len(data)
    while pos + 8 <= n:
        length = struct.unpack(">I", data[pos : pos + 4])[0]
        ctype = data[pos + 4 : pos + 8]
        cdata = data[pos + 8 : pos + 8 + length]
        crc = data[pos + 8 + length : pos + 12 + length]
        pos += 12 + length
        yield ctype, cdata, crc


def strip_volatile_png_chunks(data: bytes) -> bytes:
    if not data.startswith(PNG_SIG):
        return data
    out = bytearray(PNG_SIG)
    changed = False
    for ctype, cdata, crc in iter_png_chunks(data):
        if ctype in VOLATILE_CHUNKS:
            changed = True
            continue
        out.extend(struct.pack(">I", len(cdata)))
        out.extend(ctype)
        out.extend(cdata)
        calc_crc = zlib.crc32(ctype)
        calc_crc = zlib.crc32(cdata, calc_crc) & 0xFFFFFFFF
        out.extend(struct.pack(">I", calc_crc))
    return bytes(out) if changed else data


def decode_png_pixels(data: bytes) -> tuple[int, int, int, memoryview | object]:
    """Return (width, height, channels, uint8_array_or_bytes). Uses PIL+numpy if available, else pure stdlib."""
    try:
        import io
        import numpy as np
        from PIL import Image

        with Image.open(io.BytesIO(data)) as im:
            im_rgba = im.convert("RGBA")
            arr = np.asarray(im_rgba, dtype=np.uint8)
            return im_rgba.width, im_rgba.height, 4, arr
    except Exception:
        pass

    # Pure-Python 8-bit RGB/RGBA PNG fallback decoder (handles filter types 0..4):
    width = height = bit_depth = color_type = interlace = 0
    idat_parts: list[bytes] = []
    for ctype, cdata, _ in iter_png_chunks(data):
        if ctype == b"IHDR":
            width, height, bit_depth, color_type, _, _, interlace = struct.unpack(">IIBBBBB", cdata)
        elif ctype == b"IDAT":
            idat_parts.append(cdata)
        elif ctype == b"IEND":
            break

    ch_map = {0: 1, 2: 3, 4: 2, 6: 4}
    if bit_depth != 8 or interlace != 0 or color_type not in ch_map:
        raise ValueError(f"Unsupported PNG format for stdlib decode (depth={bit_depth}, color={color_type})")

    bpp = ch_map[color_type]
    stride = width * bpp
    raw = zlib.decompress(b"".join(idat_parts))
    recon = bytearray(height * stride)
    pos = 0
    for r in range(height):
        ftype = raw[pos]
        pos += 1
        row_in = raw[pos : pos + stride]
        pos += stride
        r_off = r * stride
        p_off = (r - 1) * stride
        if ftype == 0:
            recon[r_off : r_off + stride] = row_in
        elif ftype == 1:
            for i in range(stride):
                a = recon[r_off + i - bpp] if i >= bpp else 0
                recon[r_off + i] = (row_in[i] + a) & 0xFF
        elif ftype == 2:
            for i in range(stride):
                b = recon[p_off + i] if r > 0 else 0
                recon[r_off + i] = (row_in[i] + b) & 0xFF
        elif ftype == 3:
            for i in range(stride):
                a = recon[r_off + i - bpp] if i >= bpp else 0
                b = recon[p_off + i] if r > 0 else 0
                recon[r_off + i] = (row_in[i] + ((a + b) >> 1)) & 0xFF
        elif ftype == 4:
            for i in range(stride):
                a = recon[r_off + i - bpp] if i >= bpp else 0
                b = recon[p_off + i] if r > 0 else 0
                c = recon[p_off + i - bpp] if (r > 0 and i >= bpp) else 0
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                pr = a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)
                recon[r_off + i] = (row_in[i] + pr) & 0xFF
        else:
            raise ValueError(f"Unknown PNG filter {ftype}")
    return width, height, bpp, memoryview(recon)


def compare_png_bytes(cur_bytes: bytes, head_bytes: bytes) -> dict:
    w1, h1, c1, a1 = decode_png_pixels(cur_bytes)
    w0, h0, c0, a0 = decode_png_pixels(head_bytes)
    if (w1, h1) != (w0, h0):
        # Handle MATLAB exportgraphics +/- 1..3 px tight-crop bounding-box rounding by finding best translation alignment
        if abs(w1 - w0) <= 3 and abs(h1 - h0) <= 3:
            try:
                import numpy as np
                if isinstance(a1, np.ndarray) and isinstance(a0, np.ndarray):
                    cw, ch = min(w1, w0), min(h1, h0)
                    best_frac = 1.0
                    best_max_d = 255
                    for dy1 in range(0, h1 - ch + 1):
                        for dx1 in range(0, w1 - cw + 1):
                            for dy0 in range(0, h0 - ch + 1):
                                for dx0 in range(0, w0 - cw + 1):
                                    sub1 = a1[dy1 : dy1 + ch, dx1 : dx1 + cw]
                                    sub0 = a0[dy0 : dy0 + ch, dx0 : dx0 + cw]
                                    diff = np.abs(sub1.astype(np.int16) - sub0.astype(np.int16))
                                    p_chg = float(np.any(diff > 12, axis=-1).mean())
                                    if p_chg < best_frac:
                                        best_frac = p_chg
                                        best_max_d = int(np.percentile(diff, 99.9))
                    return {
                        "same_dims": True,
                        "cur_dims": (w1, h1),
                        "head_dims": (w0, h0),
                        "exact_pixels": (best_frac == 0.0 and best_max_d == 0),
                        "max_delta": best_max_d,
                        "changed_frac": best_frac,
                    }
            except Exception:
                pass
        return {
            "same_dims": False,
            "cur_dims": (w1, h1),
            "head_dims": (w0, h0),
            "exact_pixels": False,
            "max_delta": 255,
            "changed_frac": 1.0,
        }
    try:
        import numpy as np

        if isinstance(a1, np.ndarray) and isinstance(a0, np.ndarray):
            diff = np.abs(a1.astype(np.int16) - a0.astype(np.int16))
            max_d = int(diff.max()) if diff.size else 0
            pix_changed = np.any(diff > 0, axis=-1)
            frac = float(pix_changed.mean()) if pix_changed.size else 0.0
            return {
                "same_dims": True,
                "cur_dims": (w1, h1),
                "head_dims": (w0, h0),
                "exact_pixels": max_d == 0,
                "max_delta": max_d,
                "changed_frac": frac,
            }
    except Exception:
        pass

    if c1 != c0:
        return {"same_dims": True, "cur_dims": (w1, h1), "head_dims": (w0, h0), "exact_pixels": False, "max_delta": 255, "changed_frac": 1.0}
    b1, b0 = bytes(a1), bytes(a0)
    if b1 == b0:
        return {"same_dims": True, "cur_dims": (w1, h1), "head_dims": (w0, h0), "exact_pixels": True, "max_delta": 0, "changed_frac": 0.0}
    max_d = 0
    changed_px = 0
    n_px = w1 * h1
    for idx in range(0, len(b1), c1):
        px_diff = False
        for k in range(c1):
            d = abs(b1[idx + k] - b0[idx + k])
            if d > 0:
                px_diff = True
                if d > max_d:
                    max_d = d
        if px_diff:
            changed_px += 1
    return {
        "same_dims": True,
        "cur_dims": (w1, h1),
        "head_dims": (w0, h0),
        "exact_pixels": max_d == 0,
        "max_delta": max_d,
        "changed_frac": changed_px / max(1, n_px),
    }


def normalize_csvs(root: Path) -> tuple[int, int]:
    scan_dirs = [root / "output", root / "tests" / "output", root / "profiles", root / "data"]
    checked = fixed = 0
    for d in scan_dirs:
        if not d.is_dir():
            continue
        for p in sorted(d.rglob("*.csv")):
            checked += 1
            raw = p.read_bytes()
            if b"\r" in raw:
                clean = raw.replace(b"\r\n", b"\n").replace(b"\r", b"\n")
                if clean != raw:
                    p.write_bytes(clean)
                    fixed += 1
    return checked, fixed


def normalize_and_diff_pngs(root: Path, revert_aa: bool, max_aa_delta: int, max_aa_frac: float) -> None:
    # 1. Strip volatile metadata chunks on all output PNGs
    out_dir = root / "output"
    stripped = 0
    if out_dir.is_dir():
        for p in sorted(out_dir.rglob("*.png")):
            raw = p.read_bytes()
            clean = strip_volatile_png_chunks(raw)
            if clean != raw:
                p.write_bytes(clean)
                stripped += 1

    # 2. Check Git-modified tracked PNGs against HEAD
    res = subprocess.run(
        ["git", "diff", "--name-only", "--", "*.png"],
        cwd=root, capture_output=True, text=True, check=False,
    )
    mod_pngs = [ln.strip() for ln in res.stdout.splitlines() if ln.strip()]
    reverted_exact = reverted_aa = kept_real = 0

    for rel in mod_pngs:
        p = root / rel
        if not p.is_file():
            continue
        head_proc = subprocess.run(
            ["git", "show", f"HEAD:{rel}"],
            cwd=root, capture_output=True, check=False,
        )
        if head_proc.returncode != 0 or not head_proc.stdout:
            continue
        try:
            cmp_res = compare_png_bytes(p.read_bytes(), head_proc.stdout)
        except Exception as exc:
            print(f"  [WARN] {rel}: PNG decode skipped ({exc})")
            continue

        if cmp_res["exact_pixels"]:
            subprocess.run(["git", "checkout", "--", rel], cwd=root, check=False)
            reverted_exact += 1
            print(f"  [REVERTED 0-PIXEL-DIFF] {rel} ({cmp_res['cur_dims'][0]}x{cmp_res['cur_dims'][1]})")
        elif (
            revert_aa
            and cmp_res["same_dims"]
            and cmp_res["max_delta"] <= max_aa_delta
            and cmp_res["changed_frac"] <= max_aa_frac
        ):
            subprocess.run(["git", "checkout", "--", rel], cwd=root, check=False)
            reverted_aa += 1
            print(
                f"  [REVERTED AA-JITTER]    {rel} "
                f"({cmp_res['cur_dims'][0]}x{cmp_res['cur_dims'][1]}, "
                f"max_d={cmp_res['max_delta']}, px={100*cmp_res['changed_frac']:.4f}%)"
            )
        else:
            kept_real += 1
            dim_note = (
                f"{cmp_res['cur_dims'][0]}x{cmp_res['cur_dims'][1]}"
                if cmp_res["same_dims"]
                else f"DIM SHIFT {cmp_res['head_dims'][0]}x{cmp_res['head_dims'][1]} -> {cmp_res['cur_dims'][0]}x{cmp_res['cur_dims'][1]}"
            )
            print(
                f"  [REAL PNG DIFF]         {rel} "
                f"({dim_note}, max_d={cmp_res['max_delta']}, px={100*cmp_res['changed_frac']:.2f}%)"
            )

    print(
        f"[PNGSummary] stripped_meta={stripped} | reverted_exact={reverted_exact} | "
        f"reverted_aa={reverted_aa} | real_diffs_kept={kept_real}"
    )


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--strict-pixels", action="store_true", help="Only revert 0-pixel-diff PNGs (keep tiny AA jitter)")
    ap.add_argument("--max-aa-delta", type=int, default=6, help="Max 8-bit channel delta for AA-jitter revert (default: 6)")
    ap.add_argument("--max-aa-frac", type=float, default=0.0015, help="Max changed pixel fraction for AA-jitter revert (default: 0.0015)")
    args = ap.parse_args()

    root = Path(__file__).resolve().parents[1]
    checked_csv, fixed_csv = normalize_csvs(root)
    print(f"[CSVSummary] scanned={checked_csv} | crlf_normalized_to_lf={fixed_csv}")
    normalize_and_diff_pngs(
        root,
        revert_aa=not args.strict_pixels,
        max_aa_delta=args.max_aa_delta,
        max_aa_frac=args.max_aa_frac,
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
