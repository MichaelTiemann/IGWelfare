function LtfmSpec = Load_LTFM_Vintages(PolicyCatalog, ForceReload)
%% DECLARATIVE LOADER FOR HISTORICAL TREASURY LTFM VINTAGES (2006-2025)
% File: src/data/Load_LTFM_Vintages.m
% Loads profiles/NZ_Dunedin1972/policies/ltfm_vintages.yaml (including optional
% mid-era macro-shock vintages LTFM_2009 and LTFM_2021) and aligns each vintage's
% Baked_Carryover_Commitments vector [nC x 1] onto PolicyCatalog.

persistent CachedSpec CachedDigest;
if nargin < 2 || isempty(ForceReload)
    ForceReload = false;
end
if nargin < 1 || isempty(PolicyCatalog) || ischar(PolicyCatalog) || isstring(PolicyCatalog)
    prof_arg = 'NZ_Dunedin1972';
    if nargin >= 1 && ~isempty(PolicyCatalog)
        prof_arg = char(PolicyCatalog);
    end
    PolicyCatalog = Load_Commitment_Catalog(prof_arg, ForceReload);
end

if ~logical(ForceReload) && ~isempty(CachedSpec) && strcmp(CachedDigest, PolicyCatalog.Digest)
    LtfmSpec = CachedSpec;
    return;
end

ltfm_file = fullfile(PolicyCatalog.Source_Dir, 'ltfm_vintages.yaml');
if exist(ltfm_file, 'file') ~= 2
    igw_root  = fileparts(fileparts(fileparts(mfilename('fullpath'))));
    ltfm_file = fullfile(igw_root, 'profiles', 'NZ_Dunedin1972', 'policies', 'ltfm_vintages.yaml');
end
if exist(ltfm_file, 'file') ~= 2
    error('Load_LTFM_Vintages:MissingYAML', 'Could not locate ltfm_vintages.yaml at %s.', ltfm_file);
end

Raw   = Read_IGW_YAML(ltfm_file);
Meta  = Raw.Metadata;
v_ids = cellstr(Meta.Vintage_Order(:)');
nV    = numel(v_ids);
cids  = PolicyCatalog.Commitment_IDs(:);
c2pos = PolicyCatalog.Code_To_Pos;
nC    = numel(cids);

Vintages     = struct();
Baked_Matrix = zeros(nC, nV);

for v = 1:nV
    vid = strtrim(v_ids{v});
    if ~isfield(Raw, vid)
        error('Load_LTFM_Vintages:MissingVintageBlock', ...
            'Vintage "%s" listed in Metadata.Vintage_Order is missing from ltfm_vintages.yaml.', vid);
    end
    B = Raw.(vid);
    u_baked = zeros(nC, 1);
    if isfield(B, 'Baked_Carryover_Commitments') && ~isempty(B.Baked_Carryover_Commitments)
        raw_bc = B.Baked_Carryover_Commitments;
        if iscell(raw_bc)
            bc_list = raw_bc(:);
        elseif ischar(raw_bc) || isstring(raw_bc)
            bc_list = {char(raw_bc)};
        else
            bc_list = {};
        end
        for f = 1:numel(bc_list)
            entry = strtrim(char(bc_list{f}));
            if isempty(entry) || strcmpi(entry, 'NONE') || strcmp(entry, '[]')
                continue;
            end
            eq_pos = find(entry == '=', 1, 'first');
            if isempty(eq_pos)
                ck  = entry;
                val = 1.0;
            else
                ck  = strtrim(entry(1:(eq_pos - 1)));
                val = str2double(strtrim(entry((eq_pos + 1):end)));
            end
            idx = find(strcmpi(cids, ck), 1);
            if isempty(idx)
                cn = Parse_Commitment_Code(ck);
                if cn >= 1 && cn <= numel(c2pos) && c2pos(cn) > 0
                    idx = c2pos(cn);
                end
            end
            if isempty(idx) || ~isfinite(val)
                error('Load_LTFM_Vintages:InvalidBakedCommitment', ...
                    'Invalid Baked_Carryover_Commitments entry "%s" in vintage %s.', entry, vid);
            end
            u_baked(idx) = val;
        end
    end
    is_canon = false;
    if isfield(B, 'Is_Canonical_2025') && ~isempty(B.Is_Canonical_2025)
        is_canon = logical(B.Is_Canonical_2025);
    end
    is_shock = false;
    if isfield(B, 'Is_Mid_Era_Shock') && ~isempty(B.Is_Mid_Era_Shock)
        is_shock = logical(B.Is_Mid_Era_Shock);
    end
    paired_cid = '';
    if isfield(B, 'Paired_Shock_Commitment') && ~isempty(B.Paired_Shock_Commitment)
        paired_cid = strtrim(char(B.Paired_Shock_Commitment));
    end
    B.ID                      = vid;
    B.Is_Canonical_2025       = is_canon;
    B.Is_Mid_Era_Shock        = is_shock;
    B.Paired_Shock_Commitment = paired_cid;
    B.u_Baked_Carryover       = u_baked;
    Vintages.(vid)            = B;
    Baked_Matrix(:, v)        = u_baked;
end

LtfmSpec = struct( ...
    'Source_File',            ltfm_file, ...
    'Canonical_Lock_Vintage', strtrim(char(Meta.Canonical_Lock_Vintage)), ...
    'Vintage_IDs',            {v_ids}, ...
    'Vintages',               Vintages, ...
    'Baked_Carryover_Matrix', Baked_Matrix);

CachedSpec   = LtfmSpec;
CachedDigest = PolicyCatalog.Digest;
end
