function test_educator_workforce_overlay_schema()
% TEST_EDUCATOR_WORKFORCE_OVERLAY_SCHEMA
% Verifies Subwave M0.2 recursive Educator_Workforce_Overlay YAML inheritance,
% 0-ULP Structural_Lock parity across all 6 profiles (zero country dummies),
% and VFI Toolkit flat-Params compliance (zero non-PType structs on Params).

    clear Read_IGW_YAML Load_Empirical_Profile;
    All_Profiles = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_Peruskoulu1967', ...
                    'FI_FBC1987', 'SE_Grundskola1962', 'SE_SCB1987'};

    DS_Ref  = Load_Empirical_Profile(All_Profiles{1});
    Lck_Ref = DS_Ref.Educator_Workforce_Overlay.Structural_Lock;
    lck_fns = fieldnames(Lck_Ref);

    for p_i = 1:numel(All_Profiles)
        pid = All_Profiles{p_i};
        DS  = Load_Empirical_Profile(pid);
        assert(isfield(DS, 'Educator_Workforce_Overlay'), ...
            sprintf('Missing Educator_Workforce_Overlay on %s.', pid));
        ew  = DS.Educator_Workforce_Overlay;
        assert(~isempty(strtrim(char(ew.Source_Anchor))), ...
            sprintf('Empty Source_Anchor on %s.', pid));

        % 1. Exact 0-ULP identity across all Structural_Lock parameters (zero country dummies)
        for f_i = 1:numel(lck_fns)
            fn = lck_fns{f_i};
            v0 = double(Lck_Ref.(fn)(:)');
            vp = double(ew.Structural_Lock.(fn)(:)');
            assert(isequal(size(v0), size(vp)) && max(abs(vp - v0)) == 0.0, ...
                sprintf('0-ULP Structural_Lock drift on %s.%s.', pid, fn));
        end

        % 2. Configure_Model_Params unpacking & strict VFI Toolkit PType-struct invariant
        P = Configure_Model_Params(struct('Profile_Name', pid), 5, 5);
        assert(isfield(P, 'Enable_Educator_Supply_Wedge') && ~P.Enable_Educator_Supply_Wedge, ...
            sprintf('Enable_Educator_Supply_Wedge must default to false on %s.', pid));
        assert(P.Educator_Female_Share > 0.50 && P.Educator_Female_Share < 0.95, ...
            sprintf('Educator_Female_Share out of OECD range on %s.', pid));

        p_fns = fieldnames(P);
        for k = 1:numel(p_fns)
            val = P.(p_fns{k});
            if isstruct(val)
                s_fns = fieldnames(val);
                is_ptype = all(cellfun(@(s) strncmp(s, 'HH_', 3) || strncmp(s, 'Firm_', 5), s_fns));
                assert(is_ptype, sprintf('Non-PType struct "%s" leaked onto Params for %s.', p_fns{k}, pid));
            end
        end
    end

    % 3. Verify recursive subsection inheritance on child profiles
    DS_NZ72 = Load_Empirical_Profile('NZ_Dunedin1972');
    DS_GU09 = Load_Empirical_Profile('NZ_GUiNZ2009');
    assert(DS_GU09.Educator_Workforce_Overlay.Observables.Metro_COL_Stipend_Slope == ...
           DS_NZ72.Educator_Workforce_Overlay.Observables.Metro_COL_Stipend_Slope, ...
        'NZ_GUiNZ2009 must inherit Metro_COL_Stipend_Slope from NZ_Dunedin1972.');
    assert(DS_GU09.Educator_Workforce_Overlay.Observables.NonWage_Overhead_Share > ...
           DS_NZ72.Educator_Workforce_Overlay.Observables.NonWage_Overhead_Share, ...
        'NZ_GUiNZ2009 must override NonWage_Overhead_Share above NZ_Dunedin1972.');

    DS_FI67 = Load_Empirical_Profile('FI_Peruskoulu1967');
    DS_FI87 = Load_Empirical_Profile('FI_FBC1987');
    DS_SE87 = Load_Empirical_Profile('SE_SCB1987');
    assert(DS_FI87.Educator_Workforce_Overlay.Observables.Masters_Qualified_Share_Sched_3x1(1) > ...
           DS_FI67.Educator_Workforce_Overlay.Observables.Masters_Qualified_Share_Sched_3x1(1), ...
        'FI_FBC1987 SS0 Masters share must exceed pre-1979 FI_Peruskoulu1967.');
    assert(DS_FI87.Educator_Workforce_Overlay.Observables.Masters_Qualified_Share_Sched_3x1(1) > ...
           DS_SE87.Educator_Workforce_Overlay.Observables.Masters_Qualified_Share_Sched_3x1(1), ...
        'FI_FBC1987 SS0 Masters share must exceed post-friskola SE_SCB1987.');

    fprintf('[PASS] test_educator_workforce_overlay_schema\n');
end
