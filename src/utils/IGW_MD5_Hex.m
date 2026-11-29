function hash_hex = IGW_MD5_Hex(payload)
%% SINGLE-SOURCE CROSS-PLATFORM MD5 DIGEST HELPER (STRUCT OR CHAR/STRING)
% File: src/utils/IGW_MD5_Hex.m
% Computes a lower-case 32-character hexadecimal MD5 digest for any char/string
% or JSON-serializable struct/array across GNU Octave (hash), native C MEX
% (igw_md5_mex, zero JVM required), and MATLAB Java MessageDigest fallback.

if ischar(payload)
    str = payload;
elseif isstring(payload)
    str = char(payload);
else
    str = jsonencode(payload);
end

hash_hex = '';
try
    if exist('OCTAVE_VERSION', 'builtin') ~= 0
        hash_hex = lower(hash('md5', str));
        return;
    end

    if exist('igw_md5_mex', 'file') ~= 3
        here_dir = fileparts(mfilename('fullpath'));
        c_src    = fullfile(here_dir, 'igw_md5_mex.c');
        if exist(c_src, 'file') == 2
            try
                mex('-silent', '-O', '-outdir', here_dir, c_src);
            catch
            end
        end
    end

    if exist('igw_md5_mex', 'file') == 3
        raw_bytes = uint8(unicode2native(str, 'UTF-8'));
        hash_hex  = lower(igw_md5_mex(raw_bytes));
    elseif usejava('jvm')
        md = java.security.MessageDigest.getInstance('MD5');
        if ~isempty(str)
            raw_bytes = uint8(unicode2native(str, 'UTF-8'));
            if ~isempty(raw_bytes)
                md.update(typecast(raw_bytes(:), 'int8'));
            end
        end
        hash_hex = lower(reshape(dec2hex(typecast(md.digest(), 'uint8'), 2)', 1, []));
    end
catch
    hash_hex = '';
end

end
