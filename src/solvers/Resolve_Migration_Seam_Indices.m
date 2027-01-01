function SeamPlan = Resolve_Migration_Seam_Indices(Params, Jr_int_override)
%% PURE DYNAMIC N-SEAM LIFECYCLE MIGRATION RESOLVER (DT-INVARIANT, ZERO MAGIC NUMBERS)
% File: src/vfi/Resolve_Migration_Seam_Indices.m
% Resolves semantic internal migration seams (PreParenting, Midlife, optional EmptyNest,
% and terminal Retirement) onto exact cohort age indices j_idx for arbitrary dt and Params.Jr.
%
% Duality Convention:
%   - Backward VFI (Solve_VFI_PhaseSplit): apply inclusive-value operator to V(..., j_idx)
%     before solving ages <= j_idx - 1.
%   - Forward push (PushForward_HH_Dist): after transition step jj = j_idx - 1 produces
%     pre-move distribution at age j_idx, mix across regions into Dist(:, j_idx).

J          = round(double(Params.J));
dt         = double(Params.dt);
age_launch = double(Params.Adult_Launch_Age_Yrs);
age_grid   = age_launch + (0:(J - 1)) * dt;

j_s1_start = round(double(Params.j_s1_start));
j_s2_start = round(double(Params.j_s2_start));
j_s2_end       = round(double(Params.j_s2_end));
j_child_launch = round(double(Params.j_child_launch));
if nargin >= 2 && ~isempty(Jr_int_override)
    Jr_int = round(double(Jr_int_override));
else
    Jr_int = min(J, max(2, round(double(Params.Jr))));
end

seam_order = Params.Mig_Seam_Order(:)';
n_seams    = numel(seam_order);
if n_seams < 1 || ~strcmp(seam_order{end}, 'Retirement')
    error('IGWelfare:InvalidMigrationSeamOrder', ...
        'Params.Mig_Seam_Order must be non-empty and terminate with Retirement.');
end

master_en = logical(Params.Enable_Lifecycle_Internal_Migration);
tmpl = struct( ...
    'Seam_ID',                 '', ...
    'Config_Slot',             0, ...
    'Enabled',                 false, ...
    'Anchor_Binding',          '', ...
    'j_idx',                   0, ...
    'j_prev',                  0, ...
    'Target_Age_Yrs',          0, ...
    'Grid_Age_Yrs',            0, ...
    'Target_5Yr_Move_Rate',    0, ...
    'Logit_Dispersion',        0, ...
    'Pecuniary_Move_Cost_Reg', [], ...
    'Disruption_Utility_Reg',  [], ...
    'Pecuniary_Move_Cost_4x4', [], ...
    'Disruption_Utility_4x4',  [], ...
    'Is_PostParenting_4D',     false, ...
    'Is_Cached_PostParenting', false, ...
    'Is_Terminal_Retirement',  false);

cfg_seams = repmat(tmpl, 1, n_seams);
en_mask   = false(1, n_seams);

for s_i = 1:n_seams
    sid    = seam_order{s_i};
    bind   = strtrim(char(Params.Mig_Seam_Anchor_Bindings{s_i}));
    en_fld = ['Enable_MigSeam_', sid];
    if isfield(Params, en_fld)
        is_en = logical(Params.(en_fld));
    else
        is_en = logical(Params.Mig_Seam_Enabled_Vec(s_i));
    end

    switch bind
        case 'j_s1_start'
            j_idx      = j_s1_start;
            target_age = age_grid(j_idx);
        case 'Midlife_Seam_Age'
            target_age = double(Params.Midlife_Seam_Age);
            j_idx      = round((target_age - age_launch) / dt) + 1;
            if is_en && (j_idx <= j_s1_start || j_idx >= Jr_int)
                error('IGWelfare:InvalidMidlifeSeamAge', ...
                    'Midlife_Seam_Age (%.2f -> j=%d) must snap strictly inside (j_s1_start=%d, Jr_int=%d).', ...
                    target_age, j_idx, j_s1_start, Jr_int);
            end
        case 'EmptyNest_Seam_Age'
            target_age = double(Params.EmptyNest_Seam_Age);
            j_idx      = round((target_age - age_launch) / dt) + 1;
            if is_en && (j_idx <= j_s2_end || j_idx >= Jr_int)
                error('IGWelfare:InvalidEmptyNestSeamAge', ...
                    'EmptyNest_Seam_Age (%.2f -> j=%d) must snap strictly inside (j_s2_end=%d, Jr_int=%d).', ...
                    target_age, j_idx, j_s2_end, Jr_int);
            end
        case 'j_child_launch_plus_1'
            j_idx      = max(j_s2_end + 2, j_child_launch + 1);
            target_age = age_grid(min(J, max(1, j_idx)));
            if is_en && (j_idx <= j_s2_end || j_idx >= Jr_int)
                error('IGWelfare:InvalidEmptyNestSeamAge', ...
                    'EmptyNest seam (j=%d) must lie strictly inside (j_s2_end=%d, Jr_int=%d).', ...
                    j_idx, j_s2_end, Jr_int);
            end
        case 'j_s2_end_plus_1'
            j_idx      = j_s2_end + 1;
            target_age = age_grid(min(J, max(1, j_idx)));
            if is_en && (j_idx <= j_s2_end || j_idx >= Jr_int)
                error('IGWelfare:InvalidEmptyNestSeamAge', ...
                    'EmptyNest seam (j=%d) must lie strictly inside (j_s2_end=%d, Jr_int=%d).', ...
                    j_idx, j_s2_end, Jr_int);
            end
        case 'Jr'
            j_idx = Jr_int;
            if Jr_int > J
                is_en      = false;
                target_age = age_grid(J) + dt;
            else
                target_age = age_grid(j_idx);
            end
        case 'Seam_Age_Yrs'
            target_age = double(Params.Mig_Seam_Age_Yrs_Vec(s_i));
            j_idx      = round((target_age - age_launch) / dt) + 1;
            if is_en && (j_idx < 2 || j_idx >= Jr_int)
                error('IGWelfare:InvalidCustomSeamAge', ...
                    'Custom seam %s (%.2f -> j=%d) must lie in [2, Jr_int-1=%d].', ...
                    sid, target_age, j_idx, Jr_int - 1);
            end
        otherwise
            error('IGWelfare:UnknownSeamAnchorBinding', ...
                'Unknown Anchor_Binding "%s" on migration seam "%s".', bind, sid);
    end

    j_clamp = min(J, max(2, j_idx));
    if is_en && (j_idx < 2 || j_idx > J)
        error('IGWelfare:MigrationSeamOutOfGrid', ...
            'Migration seam "%s" resolved to j=%d outside valid adult grid [2, %d].', sid, j_idx, J);
    end

    S = tmpl;
    S.Seam_ID                 = sid;
    S.Config_Slot             = s_i;
    S.Enabled                 = is_en;
    S.Anchor_Binding          = bind;
    S.j_idx                   = j_idx;
    S.j_prev                  = j_idx - 1;
    S.Target_Age_Yrs          = target_age;
    S.Grid_Age_Yrs            = age_grid(j_clamp);
    S.Target_5Yr_Move_Rate    = double(Params.Mig_Target_5Yr_Move_Rate_Vec(s_i));
    S.Logit_Dispersion        = double(Params.Mig_Logit_Dispersion_Vec(s_i));
    S.Pecuniary_Move_Cost_Reg = Params.Mig_Pecuniary_Move_Cost_Reg_3D(:, :, s_i);
    S.Disruption_Utility_Reg  = Params.Mig_Disruption_Utility_Reg_3D(:, :, s_i);
    S.Pecuniary_Move_Cost_4x4 = Params.Mig_Pecuniary_Move_Cost_4x4xS(:, :, s_i);
    S.Disruption_Utility_4x4  = Params.Mig_Disruption_Utility_4x4xS(:, :, s_i);
    S.Is_PostParenting_4D     = logical(j_idx > j_s2_end);
    S.Is_Cached_PostParenting = logical(j_idx > (j_s2_end + 1));
    S.Is_Terminal_Retirement  = strcmp(sid, 'Retirement');

    cfg_seams(s_i) = S;
    en_mask(s_i)   = is_en;
end

en_seams = cfg_seams(en_mask);
if ~isempty(en_seams)
    [~, ord] = sort([en_seams.j_idx]);
    en_seams = en_seams(ord);
    j_en_vec = [en_seams.j_idx];
    if any(diff(j_en_vec) <= 0)
        error('IGWelfare:OverlappingMigrationSeams', ...
            'Enabled internal migration seams resolved to colliding age indices: [%s].', num2str(j_en_vec));
    end
    if any([en_seams.Is_Terminal_Retirement]) && ~en_seams(end).Is_Terminal_Retirement
        error('IGWelfare:RetirementSeamNotTerminal', ...
            'Retirement seam (j=%d) must remain the terminal enabled internal seam.', Jr_int);
    end
end

seam_at_enter = zeros(1, J);
seam_after_jj = zeros(1, max(1, J - 1));
if master_en
    act_seams = en_seams;
    for k = 1:numel(act_seams)
        seam_at_enter(act_seams(k).j_idx)  = k;
        seam_after_jj(act_seams(k).j_prev) = k;
    end
    act_ids = {act_seams.Seam_ID};
    if logical(Params.Enable_Launch_Domestic_Mass_Flow)
        all_act_ids = [{'Launch'}, act_ids];
    else
        all_act_ids = act_ids;
    end
else
    act_seams   = tmpl(1:0);
    act_ids     = {};
    all_act_ids = {};
end

SeamPlan = struct( ...
    'Master_Enabled',               master_en, ...
    'Launch_Mass_Flow_Enabled',     master_en && logical(Params.Enable_Launch_Domestic_Mass_Flow), ...
    'Newcomer_Whanau_Ramp_Enabled', master_en && logical(Params.Enable_Newcomer_Whanau_Ramp), ...
    'Seam1_QH_Bias_Enabled',        master_en && logical(Params.Enable_Seam1_QuasiHyperbolic_Bias), ...
    'Hazard_Retreat_Enabled',       master_en && logical(Params.Enable_Hazard_Retreat_Migration), ...
    'OE_Return_Migration_Enabled',  master_en && logical(Params.Enable_OE_Return_Migration), ...
    'Housing_Tx_Cost_Rate',         double(Params.Mig_Housing_Tx_Cost_Rate), ...
    'Adult_Launch_Age_Yrs',         age_launch, ...
    'Age_Grid_Yrs',                 age_grid, ...
    'Jr_int',                       Jr_int, ...
    'Stage1_ECE_Indices',           j_s1_start:max(j_s1_start, j_s2_start - 1), ...
    'Stage2_Primary_Indices',       j_s2_start:j_s2_end, ...
    'Stage2_Adolescent_Indices',    (j_s2_end + 1):max(j_s2_end + 1, j_child_launch), ...
    'Stage2_School_Indices',        j_s2_start:max(j_s2_end, j_child_launch), ...
    'Configured_Internal_Seams',    cfg_seams, ...
    'Enabled_Internal_Seams',       en_seams, ...
    'Active_Internal_Seams',        act_seams, ...
    'N_Active_Internal',            numel(act_seams), ...
    'Active_Seam_IDs',              {act_ids}, ...
    'All_Active_Seam_IDs',          {all_act_ids}, ...
    'Seam_At_Enter_Age',            seam_at_enter, ...
    'Seam_After_Step',              seam_after_jj);
end
