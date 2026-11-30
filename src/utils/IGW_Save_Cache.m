function IGW_Save_Cache(cache_path, varargin)
%% CROSS-PLATFORM FAST BINARY CACHE WRITER (OCTAVE '-binary' / MATLAB MAT + .md5 SIDECAR)
% File: src/utils/IGW_Save_Cache.m
% Avoids GNU Octave's default multi-hundred-MB ASCII text serialization and MAT '-v6'
% function-handle/table limitations while writing an O(1) .md5 sidecar for Validate_CacheConfig.

is_oct   = (exist('OCTAVE_VERSION', 'builtin') ~= 0);
cmd_args = {};
hash_val = '';

for k = 1:numel(varargin)
    vn = char(varargin{k});
    if strcmp(vn, '-v6') || strcmp(vn, '-v7') || strcmp(vn, '-binary')
        continue;
    end
    cmd_args{end+1} = sprintf('''%s''', vn); %#ok<AGROW>
    if isempty(hash_val) && ~isempty(regexp(vn, 'CfgHash$', 'once'))
        if evalin('caller', sprintf('exist(''%s'', ''var'')', vn))
            hv = evalin('caller', vn);
            if ischar(hv) || isstring(hv)
                hash_val = char(hv);
            end
        end
    end
end

esc_path = strrep(char(cache_path), '''', '''''');
arg_list = strjoin(cmd_args, ', ');
if is_oct
    evalin('caller', sprintf('save(''%s'', ''-binary'', %s);', esc_path, arg_list));
else
    evalin('caller', sprintf('save(''%s'', %s);', esc_path, arg_list));
end

if ~isempty(hash_val)
    fid = fopen([char(cache_path), '.md5'], 'w');
    if fid > 0
        fwrite(fid, hash_val, 'char');
        fclose(fid);
    end
end
end
