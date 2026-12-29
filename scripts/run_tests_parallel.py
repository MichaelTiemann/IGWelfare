#!/usr/bin/env python3
"""
Parallel Longest-Processing-Time-First (LPT) Test Runner for IGWelfare.

Reads canonical tier definitions (fullOnlySoakNames, docsTierNames) directly
from tests/run_all_tests.m, dispatches MATLAB or GNU Octave test suites across
isolated worker processes (largest estimated duration first at t = 0), pins
BLAS/OpenMP/Accelerate and IGW_OCTAVE_WORKERS threads per worker, enforces
IGWELFARE_TEST_MODE platform assertions, caches host timings under
~/.cache/igwelfare/, and verifies tests/output/ + output/ tree invariance.
"""

import argparse
import concurrent.futures
import json
import os
import platform
import re
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
import time
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Optional, Set, Tuple

SEED_DURATIONS_SEC: Dict[str, float] = {
    "test_fg3b_fiduciary_mandate_scorecard": 310.0,
    "test_se2_sweden_oos_and_threetwin_ledger": 220.0,
    "test_h3_plot_horizon2_hysteresis_and_camouflage": 189.0,
    "test_fg4_finland_historical_shocks_and_symmetry": 188.0,
    "test_h2c_coupled_hysteresis_fixedpoint": 162.0,
    "test_se1_sweden_twin_profiles": 155.0,
    "test_mirror_hero_suite": 50.0,
    "test_finland_out_of_sample_validation": 54.5,
    "test_cr5_regional_retention_counterfactual": 42.9,
    "test_historical_shock_validation": 42.5,
    "test_spatial_pooling_mirage_ledger": 42.4,
    "test_wave_h2_cohort_horserace": 30.5,
    "test_wave4_platform_contracts": 29.7,
    "test_wave5_policy_composition": 29.0,
    "test_ns4_ledgers_surrogate_explorers": 25.7,
    "test_finland_wellbeing_twin": 24.5,
    "test_headless_plotting_and_super_age": 23.8,
    "test_ns4b_surrogate_and_fidelity": 23.5,
    "test_fg3a_4sector_sfc_and_dualuse_gate": 23.0,
    "test_structural_surrogate_fidelity": 22.3,
    "test_sector_load_and_synergy": 19.5,
    "test_defense_dualuse_and_sequencing": 17.2,
    "test_h2b_rates_cap_three_waters_sidecar": 16.7,
    "test_cr3_sankey_and_taxbase_rates": 16.0,
    "test_wave_t2_four_ring_tomography": 15.5,
    "test_progressive_paye_equivalence": 15.2,
    "test_plot_policy_wellbeing_vs_silos": 14.9,
    "test_thick_vs_thin_auction_abm": 14.6,
    "test_ss2_harvest_schedules": 14.1,
    "test_job_creation_and_skill_absorption": 14.0,
    "test_vfitoolkit_interfaces": 12.3,
    "test_wave7_contingencies": 12.0,
    "test_wave_t1_niwa_and_profiles": 6.8,
}

HEAVY_NAME_TOKENS = (
    "hysteresis",
    "bellman",
    "spatial",
    "fertility",
    "sankey",
    "transition",
    "leeseshadri",
    "phaseportrait",
    "resilience",
    "ge_parity",
    "soak",
)

RESULT_MARKER = "@@IGW_TEST_RESULT@@"


def m_quote(val: str) -> str:
    return "'" + val.replace("'", "''") + "'"


def coerce_text(val: object) -> str:
    if val is None:
        return ""
    if isinstance(val, bytes):
        return val.decode("utf-8", errors="replace")
    return str(val)


def terminate_worker_proc(proc: subprocess.Popen, force: bool = False) -> None:
    try:
        if os.name == "nt":
            if force:
                proc.kill()
            else:
                proc.terminate()
        else:
            sig = signal.SIGKILL if force else signal.SIGTERM
            os.killpg(proc.pid, sig)
    except (ProcessLookupError, PermissionError, OSError):
        pass


def strip_matlab_comment(line: str) -> str:
    in_str = False
    i = 0
    n = len(line)
    while i < n:
        ch = line[i]
        if ch == "'":
            if in_str and i + 1 < n and line[i + 1] == "'":
                i += 2
                continue
            in_str = not in_str
        elif ch == "%" and not in_str:
            return line[:i]
        i += 1
    return line


def discover_tier_sets(repo_root: Path, all_stems: Set[str]) -> Tuple[Set[str], Set[str]]:
    runner_m = repo_root / "tests" / "run_all_tests.m"
    if not runner_m.exists():
        raise FileNotFoundError(f"Missing canonical tier runner: {runner_m}")

    raw = runner_m.read_text(encoding="utf-8", errors="replace")
    clean = "\n".join(strip_matlab_comment(ln) for ln in raw.splitlines())

    m_docs = re.search(r"\bdocsTierNames\s*=\s*\{(.*?)\}", clean, flags=re.S)
    m_soak = re.search(r"\bfullOnlySoakNames\s*=\s*\{(.*?)\}", clean, flags=re.S)
    if not m_docs or not m_soak:
        raise RuntimeError(
            "Could not parse docsTierNames and/or fullOnlySoakNames from tests/run_all_tests.m"
        )

    def parse_cell_names(body: str) -> Set[str]:
        out: Set[str] = set()
        for tok in re.findall(r"'([^']+)'", body):
            s = tok.strip()
            if s.endswith(".m"):
                s = s[:-2]
            if s:
                out.add(s)
        return out

    docs_stems = parse_cell_names(m_docs.group(1))
    soak_stems = parse_cell_names(m_soak.group(1))

    missing_docs = sorted(docs_stems - all_stems)
    missing_soak = sorted(soak_stems - all_stems)
    if missing_docs:
        raise RuntimeError(f"Unknown docsTierNames in run_all_tests.m: {missing_docs}")
    if missing_soak:
        raise RuntimeError(f"Unknown fullOnlySoakNames in run_all_tests.m: {missing_soak}")
    if not docs_stems.isdisjoint(soak_stems):
        raise RuntimeError("docsTierNames and fullOnlySoakNames in run_all_tests.m are not disjoint")

    return soak_stems, docs_stems


def default_worker_count() -> int:
    cpus = os.cpu_count() or 4
    if platform.system() == "Darwin":
        return min(12, max(2, cpus - 2))
    return min(24, max(2, cpus // 2))


def default_tier_from_env() -> str:
    env_tier = os.environ.get("IGW_TEST_TIER", "").strip().lower()
    if env_tier in ("pr", "soak", "docs", "full", "all"):
        return env_tier
    return "pr"


def slow_warn_threshold() -> float:
    raw = os.environ.get("IGWELFARE_SLOW_WARN_S", "").strip()
    if raw:
        try:
            val = float(raw)
            if val > 0:
                return val
        except ValueError:
            pass
    return 5.0


def resolve_engine_bin(runtime: str, explicit_bin: Optional[str]) -> str:
    if explicit_bin:
        found = shutil.which(explicit_bin) or (explicit_bin if Path(explicit_bin).exists() else None)
        if not found:
            raise FileNotFoundError(f"Requested binary not found: {explicit_bin}")
        return found

    if runtime == "octave":
        found = shutil.which("octave") or shutil.which("octave-cli")
        if not found:
            raise FileNotFoundError("Could not find 'octave' on PATH.")
        return found

    found = shutil.which("matlab")
    if found:
        return found
    mac_apps = sorted(Path("/Applications").glob("MATLAB_R*.app/bin/matlab"))
    if mac_apps:
        return str(mac_apps[-1])
    raise FileNotFoundError("Could not find 'matlab' on PATH or under /Applications/MATLAB_R*.app.")


def load_timing_cache(cache_file: Path) -> Dict[str, float]:
    if not cache_file.exists():
        return {}
    try:
        data = json.loads(cache_file.read_text(encoding="utf-8"))
        if isinstance(data, dict):
            return {str(k): float(v) for k, v in data.items() if isinstance(v, (int, float)) and v > 0}
    except Exception:
        return {}
    return {}


def save_timing_cache(cache_file: Path, timings: Dict[str, float]) -> None:
    cache_file.parent.mkdir(parents=True, exist_ok=True)
    ordered = {k: round(float(v), 3) for k, v in sorted(timings.items())}
    cache_file.write_text(json.dumps(ordered, indent=2) + "\n", encoding="utf-8")


def estimate_duration(stem: str, cached: Dict[str, float], is_soak: bool) -> float:
    if stem in cached:
        return cached[stem]
    if stem in SEED_DURATIONS_SEC:
        return SEED_DURATIONS_SEC[stem]
    if is_soak:
        return 180.0
    low = stem.lower()
    if any(tok in low for tok in HEAVY_NAME_TOKENS):
        return 14.0
    return 3.5


def build_task_batches(
    ordered_tests: List[Tuple[Path, float]],
    workers: int,
    pack_fast_below: float,
    max_batch_len: int = 10,
) -> List[Tuple[List[Path], float]]:
    if pack_fast_below <= 0.0:
        return [([p], est) for p, est in ordered_tests]

    heavy_tasks: List[Tuple[List[Path], float]] = []
    fast_tests: List[Tuple[Path, float]] = []
    for p, est in ordered_tests:
        if est >= pack_fast_below:
            heavy_tasks.append(([p], est))
        else:
            fast_tests.append((p, est))

    n_buckets = max(1, min(workers, (len(fast_tests) + 2) // 3))
    buckets: List[List[Path]] = [[] for _ in range(n_buckets)]
    bucket_loads: List[float] = [0.0 for _ in range(n_buckets)]

    for p, est in fast_tests:
        eligible = [i for i in range(n_buckets) if len(buckets[i]) < max_batch_len]
        if not eligible:
            buckets.append([])
            bucket_loads.append(0.0)
            idx = len(buckets) - 1
        else:
            idx = min(eligible, key=lambda i: bucket_loads[i])
        buckets[idx].append(p)
        bucket_loads[idx] += est

    fast_tasks = [(b, ld) for b, ld in zip(buckets, bucket_loads) if b]
    fast_tasks.sort(key=lambda item: item[1], reverse=True)
    return heavy_tasks + fast_tasks


def git_tests_output_state(repo_root: Path) -> str:
    res = subprocess.run(
        ["git", "status", "--porcelain", "--", "tests/output"],
        cwd=repo_root,
        capture_output=True,
        text=True,
        check=False,
    )
    return res.stdout.strip()


def snapshot_tree(root_dir: Path, prefix: str) -> Dict[str, Tuple[int, int]]:
    snap: Dict[str, Tuple[int, int]] = {}
    if not root_dir.is_dir():
        return snap
    for p in sorted(root_dir.rglob("*")):
        rel = f"{prefix}/{p.relative_to(root_dir).as_posix()}"
        if p.is_file():
            st = p.stat()
            snap[rel] = (int(st.st_size), int(st.st_mtime_ns))
        elif p.is_dir():
            snap[rel + "/"] = (-1, 0)
    return snap


def diff_tree_snapshots(
    before: Dict[str, Tuple[int, int]], after: Dict[str, Tuple[int, int]]
) -> List[str]:
    changed = set(before.keys()) ^ set(after.keys())
    for k in set(before.keys()) & set(after.keys()):
        if before[k] != after[k]:
            changed.add(k)
    return sorted(changed)


def write_worker_m_files(
    work_dir: Path,
    repo_root: Path,
    test_paths: List[Path],
    runtime: str,
    threads_per_worker: int,
) -> None:
    lines = [
        "function igw_worker_runner()",
        f"cd({m_quote(str(repo_root))});",
        f"addpath({m_quote(str(repo_root))});",
    ]
    if runtime == "octave":
        lines.extend([
            "debug_on_error(0);",
            "debug_on_interrupt(0);",
            "page_screen_output(0);",
            "page_output_immediately(1);",
            "sigterm_dumps_octave_core(0);",
            "sighup_dumps_octave_core(0);",
            "crash_dumps_octave_core(0);",
        ])
    elif threads_per_worker >= 1:
        lines.append(f"maxNumCompThreads({int(threads_per_worker)});")

    lines.extend([
        "set(0, 'DefaultFigureVisible', 'off');",
        "setup_igw_paths(true);",
        "verify_worker_platform_igw();",
        "n_fail_igw = 0;",
    ])

    for tp in test_paths:
        stem = tp.stem
        lines.extend([
            f"cd({m_quote(str(repo_root))});",
            "if isappdata(0, 'IGW_OUTPUT_DIR'), rmappdata(0, 'IGW_OUTPUT_DIR'); end",
            "setup_igw_paths(true);",
            "t_igw = tic();",
            "try",
            f"    run_isolated_one_igw({m_quote(str(tp))});",
            "    el_igw = toc(t_igw);",
            f"    fprintf(1, '\\n{RESULT_MARKER}|%s|PASS|%.3f\\n', {m_quote(stem)}, el_igw);", 
            "    if exist('OCTAVE_VERSION', 'builtin'), fflush(1); end",
            "catch err_igw",
            "    el_igw = toc(t_igw);",
            "    n_fail_igw = n_fail_igw + 1;",
            f"    fprintf(2, '\\n[ERROR] %s: %s\\n', {m_quote(stem)}, err_igw.message);",
            "    if isfield(err_igw, 'stack') || (isobject(err_igw) && isprop(err_igw, 'stack'))",
            "        for s_igw = 1:numel(err_igw.stack)",
            "            fprintf(2, '  at %s (line %d)\\n', err_igw.stack(s_igw).name, err_igw.stack(s_igw).line);",
            "        end",
            "    end",
            f"    fprintf(1, '\\n{RESULT_MARKER}|%s|FAIL|%.3f\\n', {m_quote(stem)}, el_igw);", 
            "    if exist('OCTAVE_VERSION', 'builtin'), fflush(1); end",
            "end",
            "close all force;",
        ])

    if runtime == "matlab":
        lines.extend([
            "if n_fail_igw > 0",
            "    error('IGWelfare:ParallelWorkerFailure', '%d test(s) failed in worker batch.', n_fail_igw);",
            "end",
            "end",
        ])
    else:
        lines.extend([
            "if n_fail_igw > 0",
            "    exit(1);",
            "end",
            "exit(0);",
            "end",
        ])

    lines.extend([
        "",
        "function verify_worker_platform_igw()",
        "mode_igw = strtrim(getenv('IGWELFARE_TEST_MODE'));",
        "if isempty(mode_igw)",
        "    return;",
        "end",
        "B_igw = Resolve_Compute_Backend();",
        "assert(exist('ValueFnIter_Case1_FHorz', 'file') ~= 0, 'ValueFnIter_Case1_FHorz missing.');",
        "switch mode_igw",
        "    case 'matlab_gpu'",
        "        assert(strcmp(B_igw.Mode, 'matlab_cuda'), 'matlab_gpu requires Backend.Mode == matlab_cuda.');",
        "    case 'matlab_nogpu'",
        "        assert(strcmp(B_igw.Mode, 'matlab_cpu'), 'matlab_nogpu requires MATLAB with no visible GPU.');",
        "    case 'octave_nogpu'",
        "        assert(strcmp(B_igw.Mode, 'octave_pool'), 'octave_nogpu requires GNU Octave.');",
        "    otherwise",
        "        error('IGWelfare:UnknownTestMode', 'Unknown IGWELFARE_TEST_MODE: %s', mode_igw);",
        "end",
        "end",
        "",
        "function run_isolated_one_igw(test_path_igw)",
        "run(test_path_igw);",
        "end",
    ])

    (work_dir / "igw_worker_runner.m").write_text("\n".join(lines) + "\n", encoding="utf-8")
    if runtime == "octave":
        core_sink = m_quote(str(work_dir / "octave-workspace"))
        entry_lines = [
            "sigterm_dumps_octave_core(0);",
            "sighup_dumps_octave_core(0);",
            "crash_dumps_octave_core(0);",
            "debug_on_error(0);",
            "debug_on_interrupt(0);",
            "warning('off', 'Octave:shadowed-function');",
            "warning('off', 'Octave:sparse-array-cast');",
            "warning('off', 'Octave:sparse:double-conversion');",
            f"octave_core_file_name({core_sink});",
            f"addpath({m_quote(str(work_dir))});",
            "igw_worker_runner();",
        ]
        (work_dir / "entry.m").write_text("\n".join(entry_lines) + "\n", encoding="utf-8")


def main() -> int:
    ap = argparse.ArgumentParser(description="Parallel LPT test runner for IGWelfare (GNU Octave & MATLAB).")
    ap.add_argument("--repo", default=".", help="Path to IGWelfare repository root (default: current directory).")
    ap.add_argument("--runtime", choices=("octave", "matlab"), default="octave", help="Execution engine (default: octave).")
    ap.add_argument("--bin", default=None, help="Explicit path to octave or matlab executable.")
    ap.add_argument(
        "--tier",
        choices=("pr", "soak", "docs", "full", "all"),
        default=default_tier_from_env(),
        help="Test tier from tests/run_all_tests.m (defaults to IGW_TEST_TIER env if set, else pr).",
    )
    ap.add_argument("-j", "--workers", type=int, default=default_worker_count(), help="Concurrent worker processes.")
    ap.add_argument("--threads-per-worker", type=int, default=1, help="BLAS/OpenMP/Octave-pool threads per worker (default: 1).")
    ap.add_argument("-k", "--filter", default="", help="Regex or substring filter on test names (e.g. 'se1|se2|fg3').")
    ap.add_argument("--timeout", type=int, default=0, help="Timeout in seconds per worker task (default: 1800 pr/docs, 3600 soak/full).")
    ap.add_argument(
        "--pack-fast-below",
        type=float,
        default=-1.0,
        help="Pack fast tests below N sec into batches (default: 0.0 for octave, 8.0 for matlab).",
    )
    ap.add_argument("--fail-fast", action="store_true", help="Stop launching new tasks after the first test failure.")
    ap.add_argument("--dry-run", action="store_true", help="Print tier inventory and LPT dispatch schedule without running.")
    args = ap.parse_args()

    repo_root = Path(args.repo).resolve()
    tests_dir = repo_root / "tests"
    if not (repo_root / "setup_igw_paths.m").exists() or not tests_dir.is_dir():
        print(f"[ERROR] {repo_root} does not look like IGWelfare root (missing setup_igw_paths.m or tests/).", file=sys.stderr)
        return 2

    all_tests = sorted(tests_dir.glob("test_*.m"))
    all_stems = {p.stem for p in all_tests}
    soak_stems, docs_stems = discover_tier_sets(repo_root, all_stems)

    tier_norm = "full" if args.tier == "all" else args.tier
    if tier_norm == "pr":
        selected = [p for p in all_tests if p.stem not in soak_stems]
    elif tier_norm == "soak":
        selected = [p for p in all_tests if p.stem in soak_stems]
    elif tier_norm == "docs":
        selected = [p for p in all_tests if p.stem in docs_stems]
    else:
        selected = list(all_tests)

    if args.filter:
        rx = re.compile(args.filter, flags=re.I)
        selected = [p for p in selected if rx.search(p.stem)]

    if not selected:
        print("[WARN] No tests matched the requested tier/filter.")
        return 0

    cache_path = Path.home() / ".cache" / "igwelfare" / f"test_timings_{args.runtime}.json"
    cached_timings = load_timing_cache(cache_path)
    ordered = sorted(
        [(p, estimate_duration(p.stem, cached_timings, p.stem in soak_stems)) for p in selected],
        key=lambda item: (-item[1], item[0].stem),
    )

    pack_thresh = args.pack_fast_below
    if pack_thresh < 0.0:
        pack_thresh = 8.0 if args.runtime == "matlab" else 0.0

    workers = max(1, min(args.workers, len(ordered)))
    task_batches = build_task_batches(ordered, workers, pack_thresh)
    timeout_sec = args.timeout if args.timeout > 0 else (1800 if tier_norm in ("pr", "docs") else 3600)
    est_serial = sum(est for _, est in ordered)
    test_mode = os.environ.get("IGWELFARE_TEST_MODE", "").strip()
    slow_sec = slow_warn_threshold()

    print(
        f"=== IGWelfare Parallel LPT Runner ===\n"
        f"  Repo      : {repo_root}\n"
        f"  Inventory : {len(all_tests)} full ({len(all_tests) - len(soak_stems)} pr + {len(soak_stems)} soak; {len(docs_stems)} docs)\n"
        f"  Selected  : {len(ordered)} tests in {len(task_batches)} worker tasks (tier={tier_norm}"
        + (f", mode={test_mode}" if test_mode else "")
        + (f", filter={args.filter!r}" if args.filter else "")
        + f")\n"
        f"  Runtime   : {args.runtime} | workers={workers} | threads/worker={args.threads_per_worker} | pack<{pack_thresh:.1f}s"
    )

    if args.dry_run:
        print("\n--- Top 15 LPT Scheduled Tasks (Dispatched First at t = 0) ---")
        for idx, (batch, est_b) in enumerate(task_batches[:15], 1):
            label = batch[0].stem if len(batch) == 1 else f"[Batch of {len(batch)} fast tests: {batch[0].stem} .. {batch[-1].stem}]"
            src_tag = "cache" if (len(batch) == 1 and batch[0].stem in cached_timings) else "est"
            print(f"  Task {idx:2d} (~{est_b:6.1f}s {src_tag:5s}): {label}")
        if len(task_batches) > 15:
            print(f"  ... +{len(task_batches) - 15} additional tasks (est. serial sum ~{est_serial:.0f}s)")
        return 0

    engine_bin = resolve_engine_bin(args.runtime, args.bin)
    golden_git_before = git_tests_output_state(repo_root)
    gold_snap_before = snapshot_tree(tests_dir / "output", "tests/output")
    out_snap_before = snapshot_tree(repo_root / "output", "output")

    active_procs: Set[subprocess.Popen] = set()
    proc_lock = threading.Lock()
    stop_event = threading.Event()
    print_lock = threading.Lock()

    completed_count = 0
    total_tests = len(ordered)
    measured: Dict[str, float] = {}
    failures: List[Tuple[str, float, str]] = []

    log_root = Path(tempfile.gettempdir()) / "igw_parallel_logs" / datetime.now().strftime("%Y%m%d_%H%M%S")

    def run_task(batch: List[Path]) -> None:
        nonlocal completed_count
        if stop_event.is_set():
            return

        work_dir = Path(tempfile.mkdtemp(prefix="igw_par_"))
        scratch_tmp = work_dir / "tmp"
        scratch_tmp.mkdir(parents=True, exist_ok=True)
        try:
            scratch_tmp.chmod(0o700)
        except OSError:
            pass
        write_worker_m_files(work_dir, repo_root, batch, args.runtime, args.threads_per_worker)

        env = os.environ.copy()
        tpw = str(max(1, args.threads_per_worker))
        for k_env in (
            "OMP_NUM_THREADS",
            "OPENBLAS_NUM_THREADS",
            "MKL_NUM_THREADS",
            "VECLIB_MAXIMUM_THREADS",
            "BLIS_NUM_THREADS",
            "LP_NUM_THREADS",
            "IGW_OCTAVE_WORKERS",
        ):
            env[k_env] = tpw
        env["TMPDIR"] = str(scratch_tmp)
        env["TMP"] = str(scratch_tmp)
        env["TEMP"] = str(scratch_tmp)
        env["XDG_RUNTIME_DIR"] = str(scratch_tmp)

        if args.runtime == "octave":
            cmd = [engine_bin, "--no-init-file", "--quiet", "--no-history", str(work_dir / "entry.m")]
            if not Path(engine_bin).name.startswith("octave-cli"):
                cmd.insert(1, "--no-gui")
        else:
            cmd = [engine_bin, "-batch", "igw_worker_runner"]

        t0 = time.monotonic()
        timed_out = False
        out_txt = ""
        rc = 1
        try:
            proc = subprocess.Popen(
                cmd,
                cwd=str(work_dir),
                env=env,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                text=True,
                errors="replace",
                start_new_session=True,
            )
            with proc_lock:
                active_procs.add(proc)
            try:
                out_txt, _ = proc.communicate(timeout=timeout_sec)
                rc = proc.returncode
            except subprocess.TimeoutExpired as exc:
                timed_out = True
                partial_out = coerce_text(exc.stdout)
                terminate_worker_proc(proc, force=False)
                try:
                    rem_out, _ = proc.communicate(timeout=10)
                except subprocess.TimeoutExpired:
                    terminate_worker_proc(proc, force=True)
                    try:
                        rem_out, _ = proc.communicate(timeout=5)
                    except subprocess.TimeoutExpired:
                        rem_out = ""
                out_txt = coerce_text(rem_out) or partial_out
                rc = 124
            finally:
                with proc_lock:
                    active_procs.discard(proc)
        finally:
            shutil.rmtree(work_dir, ignore_errors=True)

        wall_el = time.monotonic() - t0
        seen_stems: Set[str] = set()
        for ln in out_txt.splitlines():
            if ln.startswith(RESULT_MARKER + "|"):
                parts = ln.strip().split("|")
                if len(parts) == 4:
                    _, stem, status, sec_s = parts
                    el = float(sec_s)
                    seen_stems.add(stem)
                    slow_tag = f"  [SLOW >= {slow_sec:.1f}s]" if el >= slow_sec else ""
                    with print_lock:
                        completed_count += 1
                        if status == "PASS":
                            measured[stem] = el
                            print(f"  [{completed_count:3d}/{total_tests:3d}] PASS [{el:6.2f}s] {stem}{slow_tag}", flush=True)
                        else:
                            failures.append((stem, el, out_txt))
                            print(f"  [{completed_count:3d}/{total_tests:3d}] FAIL [{el:6.2f}s] {stem}{slow_tag}", flush=True)
                            if args.fail_fast:
                                stop_event.set()

        for tp in batch:
            if tp.stem not in seen_stems:
                reason = f"TIMEOUT>{timeout_sec}s" if timed_out else f"EXIT={rc}"
                with print_lock:
                    completed_count += 1
                    failures.append((tp.stem, wall_el, f"[{reason}]\n{out_txt}"))
                    print(f"  [{completed_count:3d}/{total_tests:3d}] FAIL [{wall_el:6.2f}s] {tp.stem} ({reason})", flush=True)
                    if args.fail_fast:
                        stop_event.set()

    t_wall0 = time.monotonic()
    try:
        with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as pool:
            futs = [pool.submit(run_task, batch) for batch, _ in task_batches]
            for fut in concurrent.futures.as_completed(futs):
                fut.result()
    except KeyboardInterrupt:
        stop_event.set()
        print("\n[INTERRUPT] Terminating active worker processes...", file=sys.stderr)
        with proc_lock:
            for p in list(active_procs):
                terminate_worker_proc(p, force=False)
        return 130

    wall_total = time.monotonic() - t_wall0

    if measured:
        merged_cache = dict(cached_timings)
        merged_cache.update(measured)
        save_timing_cache(cache_path, merged_cache)

    golden_git_after = git_tests_output_state(repo_root)
    gold_diff = diff_tree_snapshots(gold_snap_before, snapshot_tree(tests_dir / "output", "tests/output"))
    out_diff = diff_tree_snapshots(out_snap_before, snapshot_tree(repo_root / "output", "output"))
    tree_dirty = (golden_git_after != golden_git_before) or bool(gold_diff) or bool(out_diff)

    serial_sum = sum(measured.values()) + sum(el for _, el, _ in failures)
    speedup = (serial_sum / wall_total) if wall_total > 0 else 1.0

    print("\n=== Parallel Run Summary ===")
    print(f"  Wall time  : {wall_total:.2f}s (summed engine time: {serial_sum:.2f}s | effective speedup: {speedup:.2f}x)")
    print(f"  Passed     : {len(measured)}/{total_tests} | Failed: {len(failures)}")

    if measured:
        slowest = sorted(measured.items(), key=lambda kv: kv[1], reverse=True)[:8]
        print("  Slowest 8  : " + ", ".join(f"{k} ({v:.1f}s)" for k, v in slowest))

    if golden_git_after != golden_git_before or gold_diff:
        print("  [FAIL] Golden-master directory tests/output/ was modified during the run:", file=sys.stderr)
        for item in gold_diff[:25]:
            print(f"    {item}", file=sys.stderr)
    if out_diff:
        print("  [FAIL] Repository output/ tree was polluted by un-sandboxed test artifact(s):", file=sys.stderr)
        for item in out_diff[:25]:
            print(f"    {item}", file=sys.stderr)

    if failures:
        log_root.mkdir(parents=True, exist_ok=True)
        print(f"\n=== Failure Diagnostics (logs saved to {log_root}) ===", file=sys.stderr)
        for stem, el, log_txt in failures:
            lf = log_root / f"{stem}.log"
            lf.write_text(log_txt, encoding="utf-8")
            tail = "\n".join("    " + l for l in log_txt.strip().splitlines()[-30:])
            print(f"\n--- FAIL: {stem} ({el:.2f}s) [{lf}] ---\n{tail}", file=sys.stderr)
        return 1

    return 1 if tree_dirty else 0


if __name__ == "__main__":
    sys.exit(main())
