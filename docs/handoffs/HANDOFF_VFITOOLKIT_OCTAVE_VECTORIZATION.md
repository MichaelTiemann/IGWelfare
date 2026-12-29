# Handoff: `VFIToolkit-octave` Vectorization, Implicit Expansion & `z`-Chunked Batching

* **Target Repositories:** `VFIToolkit-octave` (primary: `shims/vfi/`, `shims/pool/`, `ufhorz/`) and `IGWelfare` (thin caller seam in `src/utils/Resolve_Compute_Backend.m` and `enable_vfi_cpu_accel` / registry hooks if needed).
* **Active Skills to Load:** `user:matlab-gnu-octave-idiomatic-vectorization-skill` and `user:multi-wave-refactoring-workflow`.
* **Sequencing Note:** Complete and verify this compute micro-wave on a dedicated branch in `VFIToolkit-octave` (and a small companion branch/PR in `IGWelfare` if `Resolve_Compute_Backend.m` or registry hooks change) before cutting `doc1-voice-and-suite-harmonization`.

---

## 1. Problem Statement & Empirical Symptoms

1. **Binary `lowmemory` Cliff in `ufhorz` (`Setup_UFHorz.m`):**
   * Canonical 5D Experience-Asset household slice (`n_d = [4, 3, 7]`, `n_a = [61, 7, 9]`): `[84, 427, 427, 9]` = `1.378e8` FP64 elements (`1.103 GB`) per exogenous `z` state.
   * `lowmemory = 0` (`IterStrategy = 'Full'`): At `N_z = 7` (`9.65e8` elements, `7.72 GB`) and `N_z = 14` (`1.93e9` elements, `15.44 GB`), `prod(full_sz)` exceeds `vfi_arrayfun.m`'s `8.0e8` threshold—falling off vectorized implicit-broadcast `ReturnFn` evaluation back to `arrayfun` and, at `N_z = 14`, pushing peak Bellman memory (`ReturnMatrix` + `entireRHS` + workspace) to `~41 GB` (`31.5 GB` VRAM + `~10–11 GB` PCIe shared-memory spill).
   * `lowmemory = 1` (`IterStrategy = 'Loop_bothz'`): Evaluates `B_z = 1` state per call (`1.103 GB`), staying vectorized inside `10.4 / 31.5 GB` Dedicated VRAM on RTX 5090, but under-filling the GPU (`~64%` utilization) across `14 * 27 = 378` sequential outer-loop iterations per region while leaving `~21 GB` of GDDR7 unused.
2. **`vfi_arrayfun.m` `repmat` Materialization, Static Cap & Anonymous-Handle Registry Matching:**
   * `vfi_arrayfun.m` materializes singleton dimensions via `F = repmat(F, full_sz ./ f_sz)` instead of letting downstream Bellman `ReturnMatrix + DiscountedEV` exploit native implicit expansion where possible, and uses a fixed `8.0e8` GPU element cap without checking live `gpuDevice().AvailableMemory`.
   * Several `IGWelfare` 5D callers (`Build_Resilience_VFI_Grids5D.m`, `Eval_Resilience_Bellman_Tail_Check.m`, `Compute_Finland_OutOfSample_Validation.m`, `Compute_Sweden_OutOfSample_Validation.m`, `Solve_VFI_PhaseSplit.m`, `Solve_IGW_Baseline_SteadyState.m`) pass fresh anonymous function handles `@(...) ReturnFn_SpatialHH(...)` or `@(...) HumanCapital_Lifecycle_aprimeFn(...)`. We must verify that `vfi_vectorized_registry` recognizes all of these handles on both GNU Octave and MATLAB rather than silently dropping to scalar `arrayfun_expand`.
3. **GNU Octave Persistent RAMDisk Pool (`octave_pool`) vs. `lowmemory` Dispatch:**
   * `Solve_HH_7D_SemiExo_SteadyState.m` and `Solve_HH_8D_Fertility_DAG.m` set `lowmemory = 0` when `Backend.IsOctave && Backend.n_workers > 1` so `ufhorz` tiles `(a1, z)` across persistent RAMDisk workers without monolithic `ReturnMatrix` allocation.
   * By contrast, 5D callers (`SelectLowMemory5D` in `Resolve_Compute_Backend.m`) currently set `lowmemory = 1` on GNU Octave whenever `rm_bytes_0 > 64 MB`. We need to inspect how `ufhorz` Experience-Asset solvers dispatch to `vfi_dispatch_chunks` / `ufhorz_raw_chunk_worker` under `lowmemory = 0` vs. `1`, ensuring multi-core M5 Max Octave runs use the full worker pool with vectorized implicit-expansion chunks and bounded per-worker RAM.

---

## 2. Sub-Wave Plan

* [ ] **Sub-wave V0 — Audit Collected `VFIToolkit-octave` Context:**
  * Inspect `vfitoolkit_octave_context.txt` across `vfi_arrayfun.m`, `vfi_vectorized_registry.m`, `Setup_UFHorz.m`, `CreateReturnFnMatrix_ExpAsset_UDisc.m`, `ufhorz/solvers/*.m`, and `vfi_dispatch_chunks.m`.
  * Confirm anonymous-handle registry hit rates and Octave worker-pool dispatch paths for 5D Experience-Asset solves.
* [ ] **Sub-wave V1 — GNU Octave & CPU Vectorization / Worker-Pool Optimization:**
  * Ensure all `IGWelfare` 5D `ReturnFn` and `aprimeFn` wrappers hit vectorized implicit-expansion evaluation on GNU Octave and MATLAB CPU.
  * Eliminate avoidable `repmat` allocations in `vfi_arrayfun.m` / `ufhorz` inner kernels in favor of native implicit expansion.
  * Align `SelectLowMemory5D` (and/or `ufhorz` Experience-Asset chunk dispatch) so multi-worker GNU Octave tiles `(a1, z)` across `Backend.n_workers` without monolithic host allocation.
* [ ] **Sub-wave V2 — Adaptive `z`-Chunked Batching (`B_z`) in `ufhorz` & Live VRAM Guard:**
  * Add `Chunk_bothz` (or generalized `B_z` block iteration over `1:B_z:N_bothz`, collapsing cleanly to `'Full'` when `B_z == N_bothz` and `'Loop_bothz'` when `B_z == 1`) in `Setup_UFHorz.m` and the `ufhorz` Case-1 / Experience-Asset solvers.
  * Auto-size `B_z` from `min(vec_elem_cap, floor(0.70 * live_free_vram / (3 * 8)))` so CUDA batches `B_z = 4..5` shocks per vectorized call on 32 GB GPUs and scales down safely on 8–16 GB GPUs.
* [ ] **Sub-wave V3 — Cross-Platform Parity & Throughput Verification:**
  * Verify `< 1e-13` numerical value-function and policy parity between `B_z = 1`, `B_z = 4`, and `Full` on compact and canonical 5D Experience-Asset grids (both `1.0x` `N_z = 7` and `2.0x` `N_z = 14` hazard-overlay modes) and 8D DAG parity (`test_8d_fertility_dag_parity`).
  * Measure wall-clock speedup and memory footprint on Apple M5 Max GNU Octave and Windows RTX 5090 MATLAB CUDA.

---

## 3. Fresh-Session Kickoff Prompt

> Please load `user:matlab-gnu-octave-idiomatic-vectorization-skill` and `user:multi-wave-refactoring-workflow`, and read the uploaded `HANDOFF_VFITOOLKIT_OCTAVE_VECTORIZATION.md` and `vfitoolkit_octave_context.txt`. Let's run Sub-wave V0: diagnose the exact GNU Octave vectorization / worker-pool path and the CUDA `z`-chunked batching seam across `vfi_arrayfun.m` and `ufhorz`, and propose a clean sub-wave implementation plan before writing patches.
