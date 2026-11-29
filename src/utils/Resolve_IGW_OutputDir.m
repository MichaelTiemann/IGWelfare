function OutputDir = Resolve_IGW_OutputDir(ExplicitDir, Profile_ID)
%% CANONICAL PROFILE-SCOPED OUTPUT DIRECTORY RESOLVER
% File: src/utils/Resolve_IGW_OutputDir.m

if nargin < 1, ExplicitDir = ''; end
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
        [~, leaf_b] = fileparts(char(cand_b));
        % Ignore stale base-workspace OutputDir if it points to a different canonical profile subfolder:
        if nargin < 2 || isempty(Profile_ID) || strcmpi(leaf_b, char(Profile_ID)) || ~startsWith(char(cand_b), fullfile(igw_root, 'output'))
            base_out = char(cand_b);
        end
    end
end

if ~isempty(ExplicitDir)
    OutputDir = char(ExplicitDir);
elseif ~isempty(env_root)
    OutputDir = fullfile(char(env_root), char(Profile_ID));
elseif ~isempty(env_dir)
    OutputDir = char(env_dir);
elseif ~isempty(getappdata(0, 'IGW_OUTPUT_DIR'))
    OutputDir = getappdata(0, 'IGW_OUTPUT_DIR');
elseif ~isempty(base_out)
    OutputDir = base_out;
elseif exist(fullfile(pwd, 'output'), 'dir') == 7 && ~strcmp(pwd, igw_root)
    OutputDir = fullfile(pwd, 'output', char(Profile_ID));
else
    OutputDir = fullfile(igw_root, 'output', char(Profile_ID));
end

if ~exist(OutputDir, 'dir')
    mkdir(OutputDir);
end
end
