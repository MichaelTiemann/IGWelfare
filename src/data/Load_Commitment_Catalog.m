function PolicyCatalog = Load_Commitment_Catalog(DataSpec, ForceReload)
%% PURE LOADER FOR CONVENTION-2 INSTITUTIONAL COMMITMENT CATALOG & BUNDLES
% File: src/data/Load_Commitment_Catalog.m
% Loads commitment_catalog.csv and policy_bundles.yaml for DataSpec.Profile_ID,
% automatically falling back to parent profile (Inherits_From) when a derived
% profile such as NZ_GUiNZ2009 shares the canonical policy algebra.
%
% Supports sparse code-indexed commitments across 5 structured namespace blocks
% (C01..C20 Announced, C21..C40 Unannounced/Urgency, C41..C50 Behavioral,
%  C51..C70 Climate/NDC, C71..C90 Constructive SS1/SS2 Pillars) via:
%   - PolicyCatalog.Code_Nums   : [nC x 1] integer code numbers (1..90)
%   - PolicyCatalog.Code_To_Pos : [maxCode x 1] O(1) lookup mapping cnum -> row pos (0 if reserved)

% WAVE_T3C_CATALOG_CACHE: O(1) persistent memoization with ForceReload bypass
persistent CacheMap;
if isempty(CacheMap)
    CacheMap = struct();
end
if nargin < 2 || isempty(ForceReload)
    ForceReload = false;
end

is_struct_in = (nargin >= 1 && isstruct(DataSpec));
if nargin < 1 || isempty(DataSpec)
    req_id    = 'NZ_Dunedin1972';
    parent_in = '';
elseif ischar(DataSpec) || isstring(DataSpec)
    req_id    = strtrim(char(DataSpec));
    parent_in = '';
elseif is_struct_in
    if isfield(DataSpec, 'Profile_ID') && ~isempty(DataSpec.Profile_ID)
        req_id = strtrim(char(DataSpec.Profile_ID));
    else
        req_id = 'NZ_Dunedin1972';
    end
    if isfield(DataSpec, 'Parent_Profile_ID') && ~isempty(DataSpec.Parent_Profile_ID)
        parent_in = strtrim(char(DataSpec.Parent_Profile_ID));
    else
        parent_in = '';
    end
end

if is_struct_in
    fast_key = make_catalog_cache_key([req_id, '__', parent_in]);
else
    fast_key = make_catalog_cache_key(req_id);
end
if ~logical(ForceReload) && isfield(CacheMap, fast_key)
    PolicyCatalog = CacheMap.(fast_key);
    return;
end

if nargin < 1 || isempty(DataSpec)
    DataSpec = Load_Empirical_Profile('NZ_Dunedin1972');
elseif ischar(DataSpec) || isstring(DataSpec)
    DataSpec = Load_Empirical_Profile(char(DataSpec));
end

igw_root = getappdata(0, 'IGW_ROOT_DIR');
if isempty(igw_root)
    igw_root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
end

cand_dirs = {fullfile(igw_root, 'profiles', DataSpec.Profile_ID, 'policies')};
if isfield(DataSpec, 'Parent_Profile_ID') && ~isempty(DataSpec.Parent_Profile_ID)
    cand_dirs{end+1} = fullfile(igw_root, 'profiles', DataSpec.Parent_Profile_ID, 'policies');
end
cand_dirs{end+1} = fullfile(igw_root, 'profiles', 'NZ_Dunedin1972', 'policies');

pol_dir = '';
for k = 1:numel(cand_dirs)
    if exist(fullfile(cand_dirs{k}, 'commitment_catalog.csv'), 'file') == 2
        pol_dir = cand_dirs{k};
        break;
    end
end
if isempty(pol_dir)
    error('IGWelfare:MissingCommitmentCatalog', 'Could not locate commitment_catalog.csv for profile %s.', DataSpec.Profile_ID);
end

CatTable   = Read_IGW_CSV(fullfile(pol_dir, 'commitment_catalog.csv'));
if isfield(CatTable, 'Claimed_4Yr_BCurr') && ~isfield(CatTable, 'Claimed_4Yr_BNZD')
    CatTable.Claimed_4Yr_BNZD = CatTable.Claimed_4Yr_BCurr;
elseif isfield(CatTable, 'Claimed_4Yr_BNZD') && ~isfield(CatTable, 'Claimed_4Yr_BCurr')
    CatTable.Claimed_4Yr_BCurr = CatTable.Claimed_4Yr_BNZD;
end
if isfield(CatTable, 'Claimed_Pos_4Yr_BCurr') && ~isfield(CatTable, 'Claimed_Pos_4Yr_BNZD')
    CatTable.Claimed_Pos_4Yr_BNZD = CatTable.Claimed_Pos_4Yr_BCurr;
elseif isfield(CatTable, 'Claimed_Pos_4Yr_BNZD') && ~isfield(CatTable, 'Claimed_Pos_4Yr_BCurr')
    CatTable.Claimed_Pos_4Yr_BCurr = CatTable.Claimed_Pos_4Yr_BNZD;
end
BundleSpec = Read_IGW_YAML(fullfile(pol_dir, 'policy_bundles.yaml'));

cids    = CatTable.Commitment_ID(:);
nC      = numel(cids);
tok     = regexp(cids, '^C0*(\d+)', 'tokens', 'once');
c_nums  = cellfun(@(t) str2double(t{1}), tok);
max_num = max([90; c_nums(:)]);
c2pos   = zeros(max_num, 1);
c2pos(c_nums) = (1:nC)';

PolicyCatalog = struct();
PolicyCatalog.Profile_ID       = DataSpec.Profile_ID;
PolicyCatalog.Source_Dir       = pol_dir;
PolicyCatalog.Catalog_Table    = CatTable;
PolicyCatalog.Commitment_IDs   = cids;
PolicyCatalog.Domains          = CatTable.Domain(:);
PolicyCatalog.Code_Nums        = c_nums(:);
PolicyCatalog.Code_To_Pos      = c2pos;
if isfield(CatTable, 'Portfolio_Lane')
    PolicyCatalog.Portfolio_Lanes = CatTable.Portfolio_Lane(:);
end
if isfield(CatTable, 'Is_Positive_Only')
    PolicyCatalog.Is_Positive_Only = logical(CatTable.Is_Positive_Only(:));
else
    PolicyCatalog.Is_Positive_Only = false(nC, 1);
end
if isfield(CatTable, 'PassThrough_Regime')
    PolicyCatalog.PassThrough_Regimes = CatTable.PassThrough_Regime(:);
else
    PolicyCatalog.PassThrough_Regimes = repmat({'direct'}, nC, 1);
end
if isfield(CatTable, 'Skill_Emig_Elast')
    PolicyCatalog.Skill_Emig_Elast = double(CatTable.Skill_Emig_Elast(:));
else
    PolicyCatalog.Skill_Emig_Elast = zeros(nC, 1);
end
if isfield(CatTable, 'Metro_Emig_Elast')
    PolicyCatalog.Metro_Emig_Elast = double(CatTable.Metro_Emig_Elast(:));
else
    PolicyCatalog.Metro_Emig_Elast = zeros(nC, 1);
end
if isfield(CatTable, 'Persistence_Archetype')
    PolicyCatalog.Persistence_Archetypes = cellstr(CatTable.Persistence_Archetype(:));
else
    PolicyCatalog.Persistence_Archetypes = repmat({'OPEX'}, nC, 1);
end
if isfield(CatTable, 'Sustained_Share')
    PolicyCatalog.Sustained_Share = double(CatTable.Sustained_Share(:));
else
    PolicyCatalog.Sustained_Share = ones(nC, 1);
end
if isfield(CatTable, 'Decay_Rate_Yr')
    PolicyCatalog.Decay_Rate_Yr = double(CatTable.Decay_Rate_Yr(:));
else
    PolicyCatalog.Decay_Rate_Yr = 0.14 * ones(nC, 1);
end
if isfield(CatTable, 'Hysteresis_Mult')
    PolicyCatalog.Hysteresis_Mult = double(CatTable.Hysteresis_Mult(:));
else
    PolicyCatalog.Hysteresis_Mult = ones(nC, 1);
end

Meta        = BundleSpec.Metadata;
BundlesOnly = rmfield(BundleSpec, 'Metadata');
PolicyCatalog.Bundles                   = BundlesOnly;
PolicyCatalog.Default_Core13_PassThrough = Meta.Default_Core13_PassThrough;
PolicyCatalog.Digest                    = IGW_MD5_Hex(struct('Catalog', CatTable, 'Bundles', BundleSpec));

res_parent = '';
if isfield(DataSpec, 'Parent_Profile_ID') && ~isempty(DataSpec.Parent_Profile_ID)
    res_parent = strtrim(char(DataSpec.Parent_Profile_ID));
end
CacheMap.(fast_key) = PolicyCatalog;
CacheMap.(make_catalog_cache_key([DataSpec.Profile_ID, '__', res_parent])) = PolicyCatalog;
if ~is_struct_in
    CacheMap.(make_catalog_cache_key(DataSpec.Profile_ID)) = PolicyCatalog;
end

end

function k = make_catalog_cache_key(raw_s)
clean_s = regexprep(char(raw_s), '[^a-zA-Z0-9_]', '_');
if numel(clean_s) > 56
    clean_s = clean_s(1:56);
end
k = ['K_', clean_s];
end
