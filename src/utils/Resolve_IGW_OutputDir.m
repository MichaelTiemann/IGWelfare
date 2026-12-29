function OutputDir = Resolve_IGW_OutputDir(ExplicitDir, Profile_ID)
%% CANONICAL PROFILE-SCOPED OUTPUT DIRECTORY RESOLVER
% File: src/utils/Resolve_IGW_OutputDir.m

if nargin < 1, ExplicitDir = ''; end
if nargin >= 2 && isstruct(Profile_ID)
    if isfield(Profile_ID, 'Profile_ID') && ~isempty(Profile_ID.Profile_ID)
        Profile_ID = Profile_ID.Profile_ID;
    elseif isfield(Profile_ID, 'Profile_Name') && ~isempty(Profile_ID.Profile_Name)
        Profile_ID = Profile_ID.Profile_Name;
    else
        Profile_ID = '';
    end
end
if nargin < 2 || isempty(Profile_ID), Profile_ID = 'NZ_Dunedin1972'; end

igw_root = getappdata(0, 'IGW_ROOT_DIR');
if isempty(igw_root)
    here = fileparts(mfilename('fullpath'));
    igw_root = fileparts(fileparts(here));
end

env_root = getenv('IGWELFARE_OUTPUT_ROOT');
env_dir  = getenv('IGW_OUTPUT_DIR');

base_out = '';
if evalin('base', 'exist(''OutputDir'', ''var'')')
    cand_b = evalin('base', 'OutputDir');
    if (ischar(cand_b) || isstring(cand_b)) && ~isempty(cand_b)
        % Ignore stale base-workspace OutputDir if it points to a different canonical profile subfolder:
        if is_compatible_override(cand_b, igw_root, Profile_ID, nargin >= 2)
            base_out = char(cand_b);
        end
    end
end

if ~isempty(ExplicitDir)
    OutputDir = char(ExplicitDir);
elseif ~isempty(env_root)
    OutputDir = fullfile(char(env_root), char(Profile_ID));
elseif ~isempty(env_dir) && is_compatible_override(env_dir, igw_root, Profile_ID, nargin >= 2)
    OutputDir = char(env_dir);
elseif ~isempty(getappdata(0, 'IGW_OUTPUT_DIR')) && is_compatible_override(getappdata(0, 'IGW_OUTPUT_DIR'), igw_root, Profile_ID, nargin >= 2)
    OutputDir = char(getappdata(0, 'IGW_OUTPUT_DIR'));
elseif ~isempty(base_out)
    OutputDir = base_out;
else
    pwd_clean   = regexprep(pwd, '[\\/]+$', '');
    root_clean  = regexprep(char(igw_root), '[\\/]+$', '');
    tests_clean = regexprep(fullfile(root_clean, 'tests'), '[\\/]+$', '');
    if exist(fullfile(pwd, 'output'), 'dir') == 7 && ~strcmpi(pwd_clean, root_clean) && ~strcmpi(pwd_clean, tests_clean)
        OutputDir = fullfile(pwd, 'output', char(Profile_ID));
    else
        OutputDir = fullfile(igw_root, 'output', char(Profile_ID));
    end
end

if ~exist(OutputDir, 'dir')
    mkdir(OutputDir);
end
end

function ok = is_compatible_override(cand_dir, igw_root, Profile_ID, has_explicit_prof)
cand_str = regexprep(char(cand_dir), '[\\/]+$', '');
[~, leaf] = fileparts(cand_str);
std_out_root = fullfile(igw_root, 'output');
in_std_out = strncmpi(cand_str, std_out_root, numel(std_out_root));
prof_str = char(Profile_ID);
prof_pref = [prof_str, '_'];
% Allow non-standard test/temp overrides, exact profile leaf, suffixed variant leaf (<Profile_ID>_*), or 0/1-arg calls:
is_same_or_variant = strcmpi(leaf, prof_str) || strncmpi(leaf, prof_pref, numel(prof_pref));
ok = ~has_explicit_prof || isempty(prof_str) || ~in_std_out || is_same_or_variant;
end
