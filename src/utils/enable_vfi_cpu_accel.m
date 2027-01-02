function [tf, restoreGuard] = enable_vfi_cpu_accel(vfiOctaveDir, vecKernels)
%ENABLE_VFI_CPU_ACCEL Mount VFIToolkit-octave vectorized CPU solvers in MATLAB No-GPU.
%   Leaves MATLAB native builtins and graphics untouched (never adds shims/matlab).
%   Safe no-op if a CUDA GPU is active or if running under GNU Octave.
%   Optional 2nd output `restoreGuard` scopes extra `vecKernels` (e.g. {'FORCE_VECTORIZED'})
%   to the caller's lifetime via onCleanup while keeping canonical kernels registered.

defaultKernels = { ...
    'ReturnFn_SpatialHH', ...
    'ReturnFn_SpatialHH_HazardRetreat', ...
    'ReturnFn_SpatialHH_SemiExo7D', ...
    'ReturnFn_SpatialHH_SemiExo8D', ...
    'ReturnFn_Firm', ...
    'guvenen_firm_return_tk', ...
    'HumanCapital_Lifecycle_aprimeFn'};

hasCustomKernels = (nargin >= 2) && ~isempty(vecKernels);
if ~hasCustomKernels
    vecKernels = defaultKernels;
end
restoreGuard = [];

Backend = Resolve_Compute_Backend();
if Backend.IsOctave || Backend.UseGPU
    % Always ensure all canonical vectorized kernels are registered even on CUDA / Octave
    if exist('vfi_vectorized_registry', 'file') ~= 0
        vfi_vectorized_registry('add', defaultKernels);
        if hasCustomKernels
            prevReg = vfi_vectorized_registry('get');
            vfi_vectorized_registry('add', vecKernels);
            if nargout >= 2
                restoreGuard = onCleanup(@() vfi_vectorized_registry('set', prevReg));
            end
        end
    end
    tf = false;
    return;
end

if nargin < 1 || isempty(vfiOctaveDir)
    igwRoot = getappdata(0, 'IGW_ROOT_DIR');
    if isempty(igwRoot)
        igwRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    end
    vfiOctaveDir = fullfile(fileparts(igwRoot), 'VFIToolkit-octave');
end

if exist(vfiOctaveDir, 'dir') ~= 7
    tf = false;
    return;
end

addpath(fullfile(vfiOctaveDir, 'uinfhorz'),           '-begin');
addpath(fullfile(vfiOctaveDir, 'ufhorz', 'matrices'), '-begin');
addpath(fullfile(vfiOctaveDir, 'ufhorz', 'solvers'),  '-begin');
addpath(fullfile(vfiOctaveDir, 'ufhorz'),             '-begin');
addpath(fullfile(vfiOctaveDir, 'shims',  'pool'),     '-begin');
addpath(fullfile(vfiOctaveDir, 'shims',  'vfi'),      '-begin');

if exist('vfi_vectorized_registry', 'file') ~= 0
    vfi_vectorized_registry('add', defaultKernels);
    if hasCustomKernels
        prevReg = vfi_vectorized_registry('get');
        vfi_vectorized_registry('add', vecKernels);
        if nargout >= 2
            restoreGuard = onCleanup(@() vfi_vectorized_registry('set', prevReg));
        end
    end
end

tf = true;
end
