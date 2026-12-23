function Gather_Existing_Complete_Results_Mat(ProfileList)
%% ONE-PASS IN-PLACE GPUARRAY GATHER ON EXISTING IGW_Spatial_Complete_Results.mat FILES
Ensure_Workbench_Initialized;
if nargin < 1 || isempty(ProfileList)
    ProfileList = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987', 'SE_SCB1987'};
end
for k = 1:numel(ProfileList)
    od = Resolve_IGW_OutputDir('', ProfileList{k});
    mf = fullfile(od, 'IGW_Spatial_Complete_Results.mat');
    if exist(mf, 'file') == 2
        S = load(mf);
        S = Sanitize_Struct_For_MatSave(S, false);
        save(mf, '-struct', 'S', '-v7');
        fprintf('  -> Gathered gpuArrays to CPU in: %s\n', mf);
    end
end
end
