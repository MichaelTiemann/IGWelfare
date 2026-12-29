function Backend = Resolve_Compute_Backend(Opts)
%% AUTHORITATIVE THREE-BACKEND HARDWARE & RUNTIME CONTRACT
% File: src/utils/Resolve_Compute_Backend.m
% Classifies and provisions the active execution environment once per session:
%   - 'matlab_cuda' : Native MATLAB + Parallel Computing Toolbox CUDA GPU (gpuDeviceCount > 0)
%   - 'matlab_cpu'  : Native MATLAB / MATLAB Online CPU-only (mounts VFIToolkit-octave vectorized CPU layer)
%   - 'octave_pool' : GNU Octave CPU + VFIToolkit-octave shims & optional RAMDisk persistent worker pool
%
% Exposes zero-branching primitives:
%   Backend.Mode         : 'matlab_cuda' | 'matlab_cpu' | 'octave_pool'
%   Backend.IsOctave     : logical scalar
%   Backend.UseGPU       : logical scalar
%   Backend.DeviceName   : human-readable device summary string
%   Backend.MemoryGB     : available device/host memory in GB (NaN if unreported)
%   Backend.ToDevice     : @(x) gpuArray(x) on CUDA, @(x) x on CPU/Octave
%   Backend.Zeros        : @(varargin) zeros(..., 'gpuArray') on CUDA, zeros(...) on CPU/Octave
%   Backend.Ones         : @(varargin) ones(..., 'gpuArray')  on CUDA, ones(...)  on CPU/Octave
%   Backend.Sync              : @() wait(gpuDevice) on CUDA, no-op on CPU/Octave
%   Backend.FlushConsole      : @() fflush(stdout) in Octave, no-op in MATLAB
%   Backend.AvailableMemoryGB : @() live free device VRAM (CUDA) or reclaimable host RAM in GB
%   Backend.SelectLowMemory5D : @(nd, na, nz[, is_exp]) adaptive 0/1 gate for 5D VFI slices

if nargin < 1 || isempty(Opts)
    Opts = struct();
end

persistent hw_probe
force_cpu = isfield(Opts, 'ForceCPU') && logical(Opts.ForceCPU);
if isempty(hw_probe)
    is_oct_p   = (exist('OCTAVE_VERSION', 'builtin') ~= 0);
    has_cuda_p = false;
    dev_name_p = 'Multi-Core CPU';
    gpu_mem_p  = NaN;
    if ~is_oct_p && exist('gpuDeviceCount', 'file') ~= 0
        try
            if gpuDeviceCount > 0
                has_cuda_p = true;
                ginfo      = gpuDevice;
                dev_name_p = char(ginfo.Name);
                gpu_mem_p  = double(ginfo.AvailableMemory) / 1e9;
            end
        catch
            has_cuda_p = false;
        end
    end
    host_mem_p = query_host_available_ram_gb(is_oct_p);
    hw_probe = struct('is_oct', is_oct_p, 'has_cuda', has_cuda_p, ...
        'dev_name', dev_name_p, 'gpu_mem_gb', gpu_mem_p, 'host_mem_gb', host_mem_p);
end

is_oct   = hw_probe.is_oct;
has_cuda = hw_probe.has_cuda && ~force_cpu;
dev_name = hw_probe.dev_name;
if has_cuda
    mem_gb = query_cuda_available_vram_gb(hw_probe.gpu_mem_gb);
else
    mem_gb = hw_probe.host_mem_gb;
end

Backend = struct();
Backend.IsOctave = is_oct;
Backend.UseGPU   = has_cuda;

if has_cuda
    Backend.Mode       = 'matlab_cuda';
    Backend.DeviceName = dev_name;
    Backend.MemoryGB   = mem_gb;
    Backend.ToDevice   = @(x) gpuArray(x);
    Backend.Zeros      = @(varargin) zeros(varargin{:}, 'gpuArray');
    Backend.Ones       = @(varargin) ones(varargin{:},  'gpuArray');
    Backend.Sync       = @sync_cuda_device;
elseif is_oct
    Backend.Mode       = 'octave_pool';
    Backend.DeviceName = 'GNU Octave Multi-Core CPU (VFIToolkit-octave)';
    Backend.MemoryGB   = mem_gb;
    Backend.ToDevice   = @(x) x;
    Backend.Zeros      = @(varargin) zeros(varargin{:});
    Backend.Ones       = @(varargin) ones(varargin{:});
    Backend.Sync       = @noop_flush;
else
    Backend.Mode       = 'matlab_cpu';
    Backend.DeviceName = 'MATLAB Multi-Core Host CPU';
    Backend.MemoryGB   = mem_gb;
    Backend.ToDevice   = @(x) x;
    Backend.Zeros      = @(varargin) zeros(varargin{:});
    Backend.Ones       = @(varargin) ones(varargin{:});
    Backend.Sync       = @noop_flush;
end

if is_oct
    Backend.FlushConsole = @flush_octave_stdout;
else
    Backend.FlushConsole = @noop_flush;
end

if has_cuda
    Backend.AvailableMemoryGB = @() query_cuda_available_vram_gb(mem_gb);
else
    Backend.AvailableMemoryGB = @() mem_gb;
end
Backend.SelectLowMemory5D = @(nd_vec, na_vec, nz_in, varargin) ...
    select_lowmemory_5d_local(has_cuda, is_oct, mem_gb, nd_vec, na_vec, nz_in, varargin{:});

% Optional persistent worker pool provisioning / teardown on GNU Octave:
if is_oct && isfield(Opts, 'StopWorkerPool') && logical(Opts.StopWorkerPool)
    if exist('vfi_pool', 'file') ~= 0
        try vfi_pool('stop'); catch, end
    end
    Backend.n_workers = 0;
elseif is_oct && isfield(Opts, 'EnsureWorkerPool') && logical(Opts.EnsureWorkerPool)
    page_screen_output(0);
    req_w = [];
    if isfield(Opts, 'n_workers') && ~isempty(Opts.n_workers)
        req_w = Opts.n_workers;
    end
    Backend.n_workers = ensure_octave_pool(req_w);
elseif isfield(Opts, 'n_workers') && ~isempty(Opts.n_workers)
    Backend.n_workers = Opts.n_workers;
elseif is_oct && exist('vfi_pool', 'file') ~= 0
    pool_st = vfi_pool('status');
    if pool_st.active
        Backend.n_workers = max(1, pool_st.ncores);
    else
        Backend.n_workers = 1;
    end
else
    Backend.n_workers = 1;
end

end

function n_active = ensure_octave_pool(req_workers)
n_active = 1;
if exist('vfi_pool', 'file') == 0
    return;
end
pool_st = vfi_pool('status');
if isempty(req_workers)
    if pool_st.active
        n_active = pool_st.ncores;
        return;
    end
    env_w = str2double(strtrim(getenv('IGW_OCTAVE_WORKERS')));
    if ~isnan(env_w) && env_w >= 1
        req_workers = round(env_w);
    else
        % Query OS physical cores directly (ignoring OMP_NUM_THREADS=1 throttling of nproc('current'))
        n_phys = nproc('overridable');
        if ~ismac() && ~ispc()
            [st_c, out_c] = system('cat /sys/devices/system/cpu/cpu[0-9]*/topology/thread_siblings_list 2>/dev/null | cut -d"," -f1 | cut -d"-" -f1 | sort -nu | wc -l');
            if st_c == 0
                v_c = str2double(strtrim(out_c));
                if ~isnan(v_c) && v_c >= 1, n_phys = v_c; end
            end
        end
        req_workers = min(16, max(2, n_phys));
    end
end
if isempty(req_workers) || req_workers > 1
    ram_dir = vfi_ramdisk('mount', 2048);
    pool_st = vfi_pool('ensure', req_workers, ram_dir);
    if ~pool_st.active
        error('IGWelfare:PoolInitFailed', 'Failed to initialize Octave persistent worker pool on %s.', ram_dir);
    end
    n_active = pool_st.ncores;
end
end

function sync_cuda_device()
wait(gpuDevice);
end

function vram_gb = query_cuda_available_vram_gb(fallback_gb)
% Queries live free CUDA GDDR memory via zero-arg gpuDevice (does not reset active device context).
vram_gb = fallback_gb;
try
    ginfo   = gpuDevice;
    live_gb = double(ginfo.AvailableMemory) / 1e9;
    if isfinite(live_gb) && live_gb > 0
        vram_gb = live_gb;
    end
catch
end
end

function lowmem = select_lowmemory_5d_local(has_cuda, is_oct, fallback_mem_gb, nd_vec, na_vec, nz_in, varargin)
% Adaptive 5D Case-1 / Experience-Asset lowmemory (0 vs 1) selector across CUDA, MATLAB CPU, & Octave.
nd_prod = max(1.0, prod(double(nd_vec(:))));
na_d    = double(na_vec(:));
if ~isempty(varargin) && ~isempty(varargin{1})
    is_exp = logical(varargin{1});
else
    is_exp = (numel(na_d) >= 3);
end
if is_exp && numel(na_d) >= 2
    na1_prod = prod(na_d(1:end-1));
    na2_prod = na_d(end);
    slice_1z = nd_prod * (na1_prod ^ 2) * na2_prod;
else
    na_prod  = max(1.0, prod(na_d));
    slice_1z = nd_prod * (na_prod ^ 2);
end
nz_prod    = max(1.0, prod(double(nz_in(:))));
full_elems = slice_1z * nz_prod;
rm_bytes_0 = 8.0 * full_elems;

has_zchunk_ufhorz = (exist('vfi_arrayfun_broadcast', 'file') == 2);
rm_bytes_1z       = 8.0 * slice_1z;

if has_cuda
    avail_bytes = query_cuda_available_vram_gb(fallback_mem_gb) * 1e9;
    if ~isfinite(avail_bytes) || avail_bytes <= 0
        avail_bytes = 8.0e9;
    end
    if has_zchunk_ufhorz
        % Setup_UFHorz auto-sizes z-chunks B_z in [1..N_z] against live free GDDR VRAM when lowmemory == 0
        lowmem = double((10.0 * rm_bytes_1z) > (0.85 * avail_bytes));
    else
        fits_vec  = (full_elems <= 8.0e8);
        fits_vram = ((3.0 * rm_bytes_0) <= (0.75 * avail_bytes));
        lowmem    = double(~(fits_vec && fits_vram));
    end
elseif is_oct
    if has_zchunk_ufhorz
        % UFHorz tiles (a1, z) across persistent Octave workers or <= 32 MB L2/SLC cache slabs when lowmemory == 0
        lowmem = 0;
    else
        avail_bytes = fallback_mem_gb * 1e9;
        if ~isfinite(avail_bytes) || avail_bytes <= 0; avail_bytes = 8.0e9; end
        fits_oct = (rm_bytes_0 <= 64.0e6) && ((3.0 * rm_bytes_0) <= (0.50 * avail_bytes));
        lowmem   = double(~fits_oct);
    end
else
    if has_zchunk_ufhorz
        % UFHorz tiles a1_cur in <= 32 MB L2/L3 cache slabs on host CPU when lowmemory == 0
        lowmem = 0;
    else
        avail_bytes = fallback_mem_gb * 1e9;
        if ~isfinite(avail_bytes) || avail_bytes <= 0; avail_bytes = 8.0e9; end
        fits_cpu = (rm_bytes_0 <= 2.0e9) && ((3.0 * rm_bytes_0) <= (0.50 * avail_bytes));
        lowmem   = double(~fits_cpu);
    end
end
end

function mem_gb = query_host_available_ram_gb(is_oct)
% Cross-platform reclaimable host RAM in decimal GB (1e9 bytes) for macOS, Linux, and Windows.
avail_bytes = 8.0e9; % conservative 8 GB fallback floor
if ispc && ~is_oct
    [~, sys_mem] = memory();
    avail_bytes  = double(sys_mem.PhysicalMemory.Available);
elseif ispc && is_oct
    [st, out] = system('wmic OS get FreePhysicalMemory /Value');
    if st == 0
        tok = regexp(out, 'FreePhysicalMemory=(\d+)', 'tokens', 'once');
        if ~isempty(tok)
            avail_bytes = str2double(tok{1}) * 1024.0;
        end
    end
elseif ismac
    [st, out] = system('vm_stat');
    if st == 0
        pg_tok = regexp(out, 'page size of (\d+) bytes', 'tokens', 'once');
        pg_sz  = 16384.0;
        if ~isempty(pg_tok), pg_sz = str2double(pg_tok{1}); end
        n_free = parse_vmstat_pages(out, 'Pages free');
        n_inac = parse_vmstat_pages(out, 'Pages inactive');
        n_spec = parse_vmstat_pages(out, 'Pages speculative');
        if (n_free + n_inac) > 0
            avail_bytes = double(n_free + n_inac + n_spec) * pg_sz;
        end
    end
elseif isunix
    fid = fopen('/proc/meminfo', 'r');
    if fid > 0
        mem_txt = fread(fid, '*char')';
        fclose(fid);
        tok = regexp(mem_txt, 'MemAvailable:\s+(\d+)\s+kB', 'tokens', 'once');
        if ~isempty(tok)
            avail_bytes = str2double(tok{1}) * 1024.0;
        end
    end
end
mem_gb = avail_bytes / 1e9;
end

function pages = parse_vmstat_pages(txt, label)
tok = regexp(txt, [label, ':\s+(\d+)'], 'tokens', 'once');
if isempty(tok)
    pages = 0.0;
else
    pages = str2double(tok{1});
end
end

function flush_octave_stdout()
fflush(stdout);
end

function noop_flush()
end
