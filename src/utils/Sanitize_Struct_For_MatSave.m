function X = Sanitize_Struct_For_MatSave(X, convert_tables)
%% RECURSIVE CPU GATHER & STRING/TABLE SANITIZER FOR OCTAVE-CLEAN .MAT SAVES
% File: src/utils/Sanitize_Struct_For_MatSave.m
% Ensures zero gpuArray [6x1 uint32] MCOS stubs when loading .mat files in GNU Octave
% or headless MATLAB without cold-starting CUDA.
if nargin < 2, convert_tables = false; end
if isa(X, 'gpuArray')
    X = gather(X);
elseif isstring(X)
    if isscalar(X), X = char(X); else, X = cellstr(X); end
elseif convert_tables && istable(X)
    S = struct('Headers', {X.Properties.VariableNames});
    for k = 1:numel(S.Headers)
         fn = S.Headers{k};
         S.(fn) = Sanitize_Struct_For_MatSave(X.(fn), true);
    end
    X = S;
elseif isstruct(X)
    fns = fieldnames(X);
    for n = 1:numel(X)
        for k = 1:numel(fns)
            X(n).(fns{k}) = Sanitize_Struct_For_MatSave(X(n).(fns{k}), convert_tables);
        end
    end
elseif iscell(X)
    for k = 1:numel(X)
        X{k} = Sanitize_Struct_For_MatSave(X{k}, convert_tables);
    end
end
end
