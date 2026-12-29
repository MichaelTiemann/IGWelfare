#!/usr/bin/env python3
"""Normalize IGWelfare CSV line endings (CRLF -> LF) and eliminate spurious PNG diffs.

WSL / 9P Fast-Path:
  - By default, queries `git status --porcelain=v1 -z -uall` once so untouched tracked
    CSVs and PNGs on /mnt/c are skipped in O(1) subprocess calls (pass --all for a full cold sweep).
  - Streams HEAD PNG blobs via a single `git cat-file --batch` pipe, short-circuits exact
    matches via `np.array_equal`, diffs uint8 channels without int16 upcasting across a
    worker pool, and batches Git reverts into a single `git checkout` invocation.
"""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import os
import struct
import subprocess
import sys
import time
import zlib
from pathlib import Path

PNG_SIG = b"\x89PNG\r\n\x1a\n"
VOLATILE_CHUNKS = {b"tIME", b"tEXt", b"zTXt", b"iTXt"}
CSV_SCAN_PREFIXES = ("output/", "tests/output/", "profiles/", "data/")


def resolve_git_bin(root: Path) -> str:
    """Use native Windows git.exe on /mnt/<drive> mounts to bypass 9P drvfs stat latency."""
    import shutil
    if str(root).startswith("/mnt/") and shutil.which("git.exe"):
        return "git.exe"
    return "git"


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
    for ctype, cdata, _ in iter_png_chunks(data):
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


def query_git_dirty_paths(root: Path) -> tuple[bool, list[str], list[str], list[str]]:
    """Fast WSL/9P path: inspect only modified/untracked CSVs & PNGs without full-tree untracked crawl."""
    diff_res = subprocess.run(
        [resolve_git_bin(root), "diff", "--name-only", "-z", "HEAD", "--", "*.csv", "*.png"],
        cwd=root,
        capture_output=True,
        check=False,
    )
    if diff_res.returncode != 0:
        return False, [], [], []

    untrk_res = subprocess.run(
        [resolve_git_bin(root), "ls-files", "--others", "--exclude-standard", "-z", "--", "output/", "tests/output/", "profiles/", "data/"],
        cwd=root,
        capture_output=True,
        check=False,
    )
    if untrk_res.returncode != 0:
        return False, [], [], []

    tracked_mod = [
        t.decode("utf-8", errors="replace").replace("\\", "/")
        for t in diff_res.stdout.split(b"\x00")
        if t
    ]
    untracked = [
        t.decode("utf-8", errors="replace").replace("\\", "/")
        for t in untrk_res.stdout.split(b"\x00")
        if t
    ]

    dirty_csvs: list[str] = []
    dirty_out_pngs: list[str] = []
    tracked_mod_pngs: list[str] = []

    for rel in tracked_mod:
        low = rel.lower()
        if low.endswith(".csv") and rel.startswith(CSV_SCAN_PREFIXES):
            dirty_csvs.append(rel)
        elif low.endswith(".png"):
            tracked_mod_pngs.append(rel)
            if rel.startswith("output/"):
                dirty_out_pngs.append(rel)

    for rel in untracked:
        low = rel.lower()
        if low.endswith(".csv") and rel.startswith(CSV_SCAN_PREFIXES):
            dirty_csvs.append(rel)
        elif low.endswith(".png") and rel.startswith("output/"):
            dirty_out_pngs.append(rel)

    return True, sorted(set(dirty_csvs)), sorted(set(dirty_out_pngs)), sorted(set(tracked_mod_pngs))


def fetch_head_blobs_batch(root: Path, rel_paths: list[str]) -> dict[str, bytes]:
    """Fetch multiple HEAD:<path> blobs in one `git cat-file --batch` pipe."""
    if not rel_paths:
        return {}
    req = "".join(f"HEAD:{r}\n" for r in rel_paths).encode("utf-8")
    proc = subprocess.run(
        [resolve_git_bin(root), "cat-file", "--batch"],
        cwd=root,
        input=req,
        capture_output=True,
        check=False,
    )
    if proc.returncode != 0:
        return {}

    buf = memoryview(proc.stdout)
    pos = 0
    total = len(buf)
    blobs: dict[str, bytes] = {}
    for rel in rel_paths:
        nl = proc.stdout.find(b"\n", pos)
        if nl < 0:
            break
        hdr = bytes(buf[pos:nl]).decode("utf-8", errors="replace")
        pos = nl + 1
        if hdr.endswith(" missing"):
            continue
        parts = hdr.split()
        if len(parts) < 3:
            break
        sz = int(parts[2])
        blobs[rel] = bytes(buf[pos : pos + sz])
        pos += sz + 1  # skip trailing LF delimiter
    return blobs


def decode_png_pixels(data: bytes) -> tuple[int, int, int, memoryview | object]:
    """Return (width, height, channels, uint8_array_or_bytes). Uses PIL, else numpy-vectorized zlib, else stdlib."""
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

    # Numpy-vectorized PNG scanline unfiltering (100x faster than pure-Python byte loops when PIL is absent)
    try:
        import numpy as np

        rows_raw = np.frombuffer(raw, dtype=np.uint8).reshape(height, 1 + stride)
        ftypes = rows_raw[:, 0]
        scan = rows_raw[:, 1:].astype(np.int32, copy=True)
        out = np.empty((height, stride), dtype=np.uint8)

        for r in range(height):
            ft = int(ftypes[r])
            row = scan[r]
            if ft == 0:
                out[r] = row.astype(np.uint8)
            elif ft == 1:
                resh = row.reshape(width, bpp)
                np.cumsum(resh, axis=0, out=resh)
                out[r] = (resh & 0xFF).astype(np.uint8).ravel()
            elif ft == 2:
                prev = out[r - 1].astype(np.int32) if r > 0 else 0
                out[r] = ((row + prev) & 0xFF).astype(np.uint8)
            elif ft == 3:
                prev = out[r - 1] if r > 0 else np.zeros(stride, dtype=np.uint8)
                cur = np.empty(stride, dtype=np.uint8)
                for k in range(bpp):
                    cur[k] = (int(row[k]) + (int(prev[k]) >> 1)) & 0xFF
                for i in range(bpp, stride):
                    cur[i] = (int(row[i]) + ((int(cur[i - bpp]) + int(prev[i])) >> 1)) & 0xFF
                out[r] = cur
            elif ft == 4:
                prev = out[r - 1].astype(np.int32) if r > 0 else np.zeros(stride, dtype=np.int32)
                cur = np.empty(stride, dtype=np.int32)
                cur[:bpp] = (row[:bpp] + prev[:bpp]) & 0xFF
                for x in range(1, width):
                    s = x * bpp
                    e = s + bpp
                    a = cur[s - bpp : s]
                    b = prev[s:e]
                    c = prev[s - bpp : s]
                    p_est = a + b - c
                    pa = np.abs(p_est - a)
                    pb = np.abs(p_est - b)
                    pc = np.abs(p_est - c)
                    pr = np.where((pa <= pb) & (pa <= pc), a, np.where(pb <= pc, b, c))
                    cur[s:e] = (row[s:e] + pr) & 0xFF
                out[r] = cur.astype(np.uint8)
            else:
                raise ValueError(f"Unknown PNG filter {ft}")

        arr_3d = out.reshape(height, width, bpp)
        if bpp == 3:
            alpha = np.full((height, width, 1), 255, dtype=np.uint8)
            arr_3d = np.concatenate([arr_3d, alpha], axis=2)
            bpp = 4
        return width, height, bpp, arr_3d
    except ImportError:
        pass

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
    if cur_bytes == head_bytes:
        w, h = struct.unpack(">II", cur_bytes[16:24]) if len(cur_bytes) >= 24 else (0, 0)
        return {"same_dims": True, "cur_dims": (w, h), "head_dims": (w, h), "exact_pixels": True, "max_delta": 0, "changed_frac": 0.0}

    w1, h1, c1, a1 = decode_png_pixels(cur_bytes)
    w0, h0, c0, a0 = decode_png_pixels(head_bytes)
    if (w1, h1) != (w0, h0):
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
                                    if np.array_equal(sub1, sub0):
                                        return {
                                            "same_dims": True,
                                            "cur_dims": (w1, h1),
                                            "head_dims": (w0, h0),
                                            "exact_pixels": True,
                                            "max_delta": 0,
                                            "changed_frac": 0.0,
                                        }
                                    diff = np.maximum(sub1, sub0) - np.minimum(sub1, sub0)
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
            if np.array_equal(a1, a0):
                return {
                    "same_dims": True,
                    "cur_dims": (w1, h1),
                    "head_dims": (w0, h0),
                    "exact_pixels": True,
                    "max_delta": 0,
                    "changed_frac": 0.0,
                }
            diff = np.maximum(a1, a0) - np.minimum(a1, a0)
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


def normalize_csvs(root: Path, candidates: list[str] | None) -> tuple[int, int]:
    if candidates is not None:
        paths = [root / rel for rel in candidates if (root / rel).is_file()]
    else:
        scan_dirs = [root / "output", root / "tests" / "output", root / "profiles", root / "data"]
        paths = []
        for d in scan_dirs:
            if d.is_dir():
                paths.extend(sorted(d.rglob("*.csv")))

    checked = fixed = 0
    for p in paths:
        checked += 1
        raw = p.read_bytes()
        if b"\r" in raw:
            clean = raw.replace(b"\r\n", b"\n").replace(b"\r", b"\n")
            if clean != raw:
                p.write_bytes(clean)
                fixed += 1
    return checked, fixed


def normalize_and_diff_pngs(
    root: Path,
    dirty_out_pngs: list[str] | None,
    tracked_mod_pngs: list[str] | None,
    revert_aa: bool,
    max_aa_delta: int,
    max_aa_frac: float,
) -> None:
    if dirty_out_pngs is not None:
        out_paths = [root / rel for rel in dirty_out_pngs if (root / rel).is_file()]
    else:
        out_dir = root / "output"
        out_paths = sorted(out_dir.rglob("*.png")) if out_dir.is_dir() else []

    stripped = 0
    for p in out_paths:
        raw = p.read_bytes()
        clean = strip_volatile_png_chunks(raw)
        if clean != raw:
            p.write_bytes(clean)
            stripped += 1

    if tracked_mod_pngs is None:
        res = subprocess.run(
            [resolve_git_bin(root), "diff", "--name-only", "--", "*.png"],
            cwd=root,
            capture_output=True,
            text=True,
            check=False,
        )
        mod_pngs = [ln.strip() for ln in res.stdout.splitlines() if ln.strip()]
    else:
        mod_pngs = [rel for rel in tracked_mod_pngs if (root / rel).is_file()]

    head_blobs = fetch_head_blobs_batch(root, mod_pngs)
    work_items = [(rel, head_blobs[rel]) for rel in mod_pngs if rel in head_blobs]

    import hashlib
    import json
    cache_file = root / ".git" / "igw_png_diff_cache.json"
    try:
        diff_cache = json.loads(cache_file.read_text(encoding="utf-8")) if cache_file.is_file() else {}
    except Exception:
        diff_cache = {}
    cache_dirty = False

    def _eval_one(item: tuple[str, bytes]):
        nonlocal cache_dirty
        rel, h_bytes = item
        c_bytes = (root / rel).read_bytes()
        ck = hashlib.sha256(c_bytes).hexdigest() + ":" + hashlib.sha256(h_bytes).hexdigest()
        cached = diff_cache.get(ck)
        if isinstance(cached, dict) and "exact_pixels" in cached:
            res_d = dict(cached)
            res_d["cur_dims"] = tuple(res_d["cur_dims"])
            res_d["head_dims"] = tuple(res_d["head_dims"])
            return rel, res_d
        res_d = compare_png_bytes(c_bytes, h_bytes)
        diff_cache[ck] = {
            "same_dims": res_d["same_dims"],
            "cur_dims": list(res_d["cur_dims"]),
            "head_dims": list(res_d["head_dims"]),
            "exact_pixels": res_d["exact_pixels"],
            "max_delta": res_d["max_delta"],
            "changed_frac": res_d["changed_frac"],
        }
        cache_dirty = True
        return rel, res_d

    max_workers = min(8, max(1, (os.cpu_count() or 4) // 2))
    results: list[tuple[str, dict | Exception]] = []
    if len(work_items) > 1 and max_workers > 1:
        with ThreadPoolExecutor(max_workers=max_workers) as pool:
            for rel, h_bytes in work_items:
                try:
                    futures_map = None
                    break
                except Exception:
                    break
            futs = [(rel, pool.submit(_eval_one, (rel, h_bytes))) for rel, h_bytes in work_items]
            for rel, fut in futs:
                try:
                    _, cmp_r = fut.result()
                    results.append((rel, cmp_r))
                except Exception as exc:
                    results.append((rel, exc))
    else:
        for it in work_items:
            try:
                _, cmp_r = _eval_one(it)
                results.append((it[0], cmp_r))
            except Exception as exc:
                results.append((it[0], exc))

    reverted_exact = reverted_aa = kept_real = 0
    to_revert: list[str] = []

    for rel, cmp_res in results:
        if isinstance(cmp_res, Exception):
            print(f"  [WARN] {rel}: PNG decode skipped ({cmp_res})")
            continue

        if cmp_res["exact_pixels"]:
            to_revert.append(rel)
            reverted_exact += 1
            print(f"  [REVERTED 0-PIXEL-DIFF] {rel} ({cmp_res['cur_dims'][0]}x{cmp_res['cur_dims'][1]})")
        elif (
            revert_aa
            and cmp_res["same_dims"]
            and cmp_res["max_delta"] <= max_aa_delta
            and cmp_res["changed_frac"] <= max_aa_frac
        ):
            to_revert.append(rel)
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

    if cache_dirty and (root / '.git').is_dir():
        try:
            cache_file.write_text(json.dumps(diff_cache), encoding='utf-8')
        except Exception:
            pass

    if to_revert:
        subprocess.run([resolve_git_bin(root), "checkout", "--", *to_revert], cwd=root, check=False)

    print(
        f"[PNGSummary] stripped_meta={stripped} | reverted_exact={reverted_exact} | "
        f"reverted_aa={reverted_aa} | real_diffs_kept={kept_real}"
    )


def main() -> int:
    t0 = time.perf_counter()
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--all", action="store_true", help="Cold-scan all CSV/PNG files instead of Git-dirty fast-path")
    ap.add_argument("--strict-pixels", action="store_true", help="Only revert 0-pixel-diff PNGs (keep tiny AA jitter)")
    ap.add_argument("--max-aa-delta", type=int, default=6, help="Max 8-bit channel delta for AA-jitter revert (default: 6)")
    ap.add_argument("--max-aa-frac", type=float, default=0.0015, help="Max changed pixel fraction for AA-jitter revert (default: 0.0015)")
    args = ap.parse_args()

    root = Path(__file__).resolve().parents[1]
    git_ok, dirty_csvs, dirty_out_pngs, tracked_mod_pngs = (
        (False, [], [], []) if args.all else query_git_dirty_paths(root)
    )
    mode_lbl = "git-dirty-fastpath" if git_ok else "full-tree-scan"

    checked_csv, fixed_csv = normalize_csvs(root, dirty_csvs if git_ok else None)
    print(f"[CSVSummary] mode={mode_lbl} | scanned={checked_csv} | crlf_normalized_to_lf={fixed_csv}")
    normalize_and_diff_pngs(
        root,
        dirty_out_pngs=dirty_out_pngs if git_ok else None,
        tracked_mod_pngs=tracked_mod_pngs if git_ok else None,
        revert_aa=not args.strict_pixels,
        max_aa_delta=args.max_aa_delta,
        max_aa_frac=args.max_aa_frac,
    )
    dt = time.perf_counter() - t0
    print(f"[Timing] normalize_artifacts completed in {dt:.2f}s")
    return 0


if __name__ == "__main__":
    sys.exit(main())
