function test_cr1_local_rates_schema_and_parity()
%% WAVE CR1 REGRESSION GATE: LOCAL GOVERNMENT OVERLAY SCHEMA & ISO-BELLMAN PARITY
% File: tests/test_cr1_local_rates_schema_and_parity.m
% Verifies:
% 1. 1-to-1 Local_Government_Overlay schema symmetry across NZ_Dunedin1972, NZ_GUiNZ2009,
%    FI_Peruskoulu1967, FI_FBC1987, and TEMPLATE_Profile.
% 2. Deterministic DataSpec.Digest cache invariance: Local_Government_Overlay is excluded
%    from Bellman cache hashing (zero SS0 cache invalidation vs. pre-CR1 main), while '4reg'
%    and '5reg' spatial topologies maintain distinct non-colliding digests.
% 3. VFI Toolkit PType-only struct purity on Params in both '4reg' and '5reg' spatial modes.
% 4. Exact 1e-12 SS0 iso-Bellman decomposition:
%      tau_a_crown_reg.(HH_r)    + tau_rates_prop_reg.(HH_r) == Params.tau_a
%      ebar_non_rates_reg.(HH_r) + ebar_UAGC_reg.(HH_r)      == Params.ebar_energy.(HH_r)
%    with zero drift in baseline Params.tau_a, Params.ebar_energy, or ReturnFn_SpatialHH output.
% 5. Exact 5-region -> 4-region Aggregate_Rural_Regions commutation for normalized rates
%    intensity and property-rate decomposition, plus NZ vs. Finland fiscal compact contrast.

here = fileparts(mfilename('fullpath'));
root = fileparts(here);
run(fullfile(root, 'setup_igw_paths.m'));
clear Load_Empirical_Profile;

req_lgo = {'Local_Tax_Label', 'Local_Mandate_Label', 'Local_Rev_PctGDP_SS0', ...
           'Local_PropTax_Share_Of_tau_a_SS0', 'UAGC_Fixed_Share_SS0', ...
           'Local_HumanCap_Mandate_Share', 'Reactive_BreakFix_Cost_Mult', ...
           'Backlog_SteadyState_Target_Pct', 'Crown_Local_RevShare_Sched', ...
           'Regional_Rates_Intensity_5x1', 'Commercial_Rates_Share_5x1'};

%% 1. TEMPLATE_Profile & 4 Empirical Profiles 1-to-1 Key Symmetry
tpl_yaml = Read_IGW_YAML(fullfile(root, 'profiles', 'TEMPLATE_Profile', 'profile.yaml'));
assert(isfield(tpl_yaml, 'Local_Government_Overlay'), ...
    'TEMPLATE_Profile/profile.yaml missing Local_Government_Overlay section.');
tpl_fn = sort(fieldnames(tpl_yaml.Local_Government_Overlay));
assert(isequal(tpl_fn(:)', sort(req_lgo)), ...
    'TEMPLATE_Profile Local_Government_Overlay keys do not match canonical 11-key contract.');

pre_cr1_exclude = {'Profile_Dir', 'Parent_Profile_Dir', 'Inheritance_Chain', 'Profile_Dir_Chain', 'Spatial_Mode', 'Energy_Grid_Overlay', ...
    'Local_Government_Overlay', 'PAYE_Schedule_Overlay', 'Educator_Workforce_Overlay', 'Lifecycle_Migration', 'Gender_PType', 'Spatial_5Reg', 'Spatial_4Reg', 'Infrastructure_Baseline', ...
    'Headline_Targets', 'Sankey_Priors', 'Time_Ledger_Baseline', 'Nature_Ledger_Baseline', ...
    'Innovation_Ledger_Baseline', 'Historical_T2009', 'Digest'};

profiles = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_Peruskoulu1967', 'FI_FBC1987'};
modes    = {'4reg', '5reg'};

for p_i = 1:numel(profiles)
    pid = profiles{p_i};
    DS4 = Load_Empirical_Profile(pid, '4reg');
    DS5 = Load_Empirical_Profile(pid, '5reg');

    % Bellman cache Digest invariance vs. pre-CR1 main & non-collision between 4reg and 5reg
    assert(~strcmp(DS4.Digest, DS5.Digest), ...
        sprintf('[%s] DataSpec.Digest for 4reg and 5reg must remain distinct so spatial caches never collide.', pid));
    ref_digest_4 = IGW_MD5_Hex(rmfield(DS4, pre_cr1_exclude));
    ref_digest_5 = IGW_MD5_Hex(rmfield(DS5, pre_cr1_exclude));
    assert(strcmp(DS4.Digest, ref_digest_4) && strcmp(DS5.Digest, ref_digest_5), ...
        sprintf('[%s] DataSpec.Digest drifted from pre-CR1 Bellman payload hash.', pid));

    % Exact 11-key symmetry
    lgo_fn = sort(fieldnames(DS4.Local_Government_Overlay));
    assert(isequal(lgo_fn(:)', sort(req_lgo)), ...
        sprintf('[%s] Local_Government_Overlay key set mismatch.', pid));

    for m_i = 1:numel(modes)
        sm = modes{m_i};
        P0 = Configure_Grid_And_Prefs(struct('Profile_ID', pid, 'Spatial_Mode', sm));
        P  = Apply_Empirical_Data(P0);
        DS = Load_Empirical_Profile(pid, sm);

        % VFI Toolkit PType-only struct invariant: EVERY struct on Params must only have HH_* / Firm_* keys
        p_fields = fieldnames(P);
        for f_i = 1:numel(p_fields)
            fk = p_fields{f_i};
            if isstruct(P.(fk))
                sub_fn = fieldnames(P.(fk));
                assert(~isempty(sub_fn), sprintf('[%s|%s] Empty struct field Params.%s.', pid, sm, fk));
                is_ptype = cellfun(@(s) strncmp(s, 'HH_', 3) || strncmp(s, 'Firm_', 5), sub_fn);
                assert(all(is_ptype), ...
                    sprintf('[%s|%s] Non-PType struct key detected inside Params.%s.', pid, sm, fk));
            end
        end

        % Exact SS0 preservation of Params.tau_a and Params.ebar_energy + exact iso-Bellman additive split
        assert(abs(P.tau_a - DS.Institutions.tau_a) < 1e-15, ...
            sprintf('[%s|%s] Params.tau_a drifted from Institutions.tau_a.', pid, sm));

        for r_i = 1:DS.N_reg
            rn = DS.Regions{r_i};
            hk = ['HH_', rn];
            assert(abs(P.ebar_energy.(hk) - DS.Reg_Table.ebar_energy(r_i)) < 1e-15, ...
                sprintf('[%s|%s] Params.ebar_energy.%s drifted from CSV baseline.', pid, sm, hk));

            sum_tau_a = P.tau_a_crown_reg.(hk) + P.tau_rates_prop_reg.(hk);
            assert(abs(sum_tau_a - P.tau_a) < 1e-15, ...
                sprintf('[%s|%s] Crown + Local property rate ~= tau_a in %s.', pid, sm, hk));
            assert(P.tau_a_crown_reg.(hk) >= -1e-15 && P.tau_rates_prop_reg.(hk) >= -1e-15, ...
                sprintf('[%s|%s] Negative decomposed asset/property rate in %s.', pid, sm, hk));

            sum_ebar = P.ebar_non_rates_reg.(hk) + P.ebar_UAGC_reg.(hk);
            assert(abs(sum_ebar - P.ebar_energy.(hk)) < 1e-15, ...
                sprintf('[%s|%s] Non-rates + UAGC overhead ~= ebar_energy in %s.', pid, sm, hk));
            assert(P.ebar_non_rates_reg.(hk) >= 0.0 && P.ebar_UAGC_reg.(hk) >= 0.0, ...
                sprintf('[%s|%s] Negative decomposed UAGC/non-rates overhead in %s.', pid, sm, hk));
        end

        % Population-weighted normalized intensity averages to 1.000000000000
        pop_mean_iota = sum(P.Pop_Shares(:)' .* P.Regional_Rates_Intensity_Vec(:)');
        assert(abs(pop_mean_iota - 1.0) < 1e-12, ...
            sprintf('[%s|%s] Normalized regional rates intensity mean = %.15f ~= 1.0.', pid, sm, pop_mean_iota));

        % National property-rate share of tau_a equals Local_PropTax_Share_Of_tau_a_SS0
        expected_nat_rates = P.Local_PropTax_Share_Of_tau_a_SS0 * P.tau_a;
        assert(abs(P.tau_rates_prop_nat_SS0 - expected_nat_rates) < 1e-12, ...
            sprintf('[%s|%s] National property rate mean mismatch.', pid, sm));
    end

    %% 2. 5-Region -> 4-Region Commutation Check via Aggregate_Rural_Regions
    P4 = Apply_Empirical_Data(Configure_Grid_And_Prefs(struct('Profile_ID', pid, 'Spatial_Mode', '4reg')));
    P5 = Apply_Empirical_Data(Configure_Grid_And_Prefs(struct('Profile_ID', pid, 'Spatial_Mode', '5reg')));

    iota_5to4 = Aggregate_Rural_Regions(P5.Regional_Rates_Intensity_Vec, P5, 'mean4');
    assert(max(abs(iota_5to4 - P4.Regional_Rates_Intensity_Vec)) < 1e-12, ...
        sprintf('[%s] 5reg->4reg intensity rollup mismatch.', pid));

    rates_5to4 = Aggregate_Rural_Regions(P5.tau_rates_prop_SS0_vec, P5, 'mean4');
    assert(max(abs(rates_5to4 - P4.tau_rates_prop_SS0_vec)) < 1e-12, ...
        sprintf('[%s] 5reg->4reg tau_rates_prop_SS0_vec rollup mismatch.', pid));

    crown_5to4 = Aggregate_Rural_Regions(P5.tau_a_crown_SS0_vec, P5, 'mean4');
    assert(max(abs(crown_5to4 - P4.tau_a_crown_SS0_vec)) < 1e-12, ...
        sprintf('[%s] 5reg->4reg tau_a_crown_SS0_vec rollup mismatch.', pid));

    pt_rates_roll = Aggregate_Rural_Regions(P5.tau_rates_prop_reg, P5, 'ptype_struct');
    assert(abs(pt_rates_roll.HH_Rural - P4.tau_rates_prop_reg.HH_Rural) < 1e-12, ...
        sprintf('[%s] PType HH_Rural property rate rollup mismatch.', pid));

    pt_uagc_roll = Aggregate_Rural_Regions(P5.ebar_UAGC_reg, P5, 'ptype_struct');
    pt_nonr_roll = Aggregate_Rural_Regions(P5.ebar_non_rates_reg, P5, 'ptype_struct');
    assert(abs((pt_uagc_roll.HH_Rural + pt_nonr_roll.HH_Rural) - P4.ebar_energy.HH_Rural) < 1e-12, ...
        sprintf('[%s] Rolled-up 5reg HH_Rural UAGC + non-rates ~= 4reg HH_Rural ebar_energy.', pid));

    % Provincial / Rural council rates pressure exceeds Primate city intensity
    assert(P5.Regional_Rates_Intensity_Vec(1) > P5.Regional_Rates_Intensity_Vec(5) && ...
           P5.Regional_Rates_Intensity_Vec(3) > P5.Regional_Rates_Intensity_Vec(5), ...
        sprintf('[%s] Expected Rural_North & Small council rates intensity > Primate metro.', pid));
end

%% 3. ReturnFn_SpatialHH Exact Iso-Bellman Evaluation Check (1e-12 Invariance)
% Parse formal parameter list directly from ReturnFn_SpatialHH.m header so positional binding is exact
P_nz    = Apply_Empirical_Data(Configure_Grid_And_Prefs(struct('Profile_ID', 'NZ_Dunedin1972', 'Spatial_Mode', '5reg')));
hk      = 'HH_Rural_North';
ret_src = fileread(fullfile(root, 'src', 'models', 'ReturnFn_SpatialHH.m'));
hdr_tok = regexp(ret_src, 'function\s+F\s*=\s*ReturnFn_SpatialHH\(([^)]+)\)', 'tokens', 'once');
assert(~isempty(hdr_tok), 'Could not parse ReturnFn_SpatialHH formal signature.');
raw_arg = regexprep(hdr_tok{1}, '\.\.\.|\r|\n', ' ');
arg_nms = strtrim(strsplit(raw_arg, ','));
arg_nms = arg_nms(~cellfun(@isempty, arg_nms));

B_map = struct( ...
    'l', 0.80, 'd_l', 0.80, 'aprime', 0.55, 'e_h', 0.10, 'hprime', 1.05, ...
    'a', 1.80, 'h', 1.15, 'theta_c', 0.60, 'z', 1.0, 'e', 1.0, ...
    'w_reg', P_nz.w_reg.(hk), 'r', P_nz.r, 'Q_reg', P_nz.Q_reg.(hk), 'G_reg', P_nz.G_reg.(hk), ...
    'phi_nd', 0.25, 'mu_maint', 0.025, 'upsilon_h', 0.12, 'chi_bar', 0.80, ...
    'ebar_energy', P_nz.ebar_energy.(hk), ...
    'Transfer_Geo', P_nz.Transfer_Geo.(hk), 'p_super', P_nz.p_super, 's_sub', P_nz.s_sub, ...
    'YouthGrant', P_nz.YouthGrant, 'c_floor', 0.05, ...
    'tau_l', P_nz.tau_l, 'tau_c', P_nz.tau_c, 'tau_k', P_nz.tau_k, ...
    'tau_a', P_nz.tau_a, 'tau_b', P_nz.tau_b, ...
    'agej', 4, 'Jr', 10, 'sj', P_nz.sj(4), 'dt', P_nz.dt, ...
    'sigma', 2.0, 'crra', 2.0, 'psi_h', 0.15, 'kappa_l', 1.0, 'nu_frisch', 0.50, 'eta_l', 0.50, ...
    'theta_beq', 2.0, 'a_bar_beq', 0.50, 'Estate_Exemption', P_nz.Estate_Exemption);

args_orig = cell(1, numel(arg_nms));
args_sum  = cell(1, numel(arg_nms));
for a_i = 1:numel(arg_nms)
    nm = arg_nms{a_i};
    if isfield(B_map, nm)
        val_o = B_map.(nm);
    elseif isfield(P_nz, nm) && isnumeric(P_nz.(nm)) && isscalar(P_nz.(nm))
        val_o = P_nz.(nm);
    else
        val_o = 0.5;
    end
    args_orig{a_i} = val_o;
    if strcmp(nm, 'tau_a')
        args_sum{a_i} = P_nz.tau_a_crown_reg.(hk) + P_nz.tau_rates_prop_reg.(hk);
    elseif strcmp(nm, 'ebar_energy')
        args_sum{a_i} = P_nz.ebar_non_rates_reg.(hk) + P_nz.ebar_UAGC_reg.(hk);
    else
        args_sum{a_i} = val_o;
    end
end

F_orig = ReturnFn_SpatialHH(args_orig{:});
F_sum  = ReturnFn_SpatialHH(args_sum{:});
assert(isfinite(F_orig) && abs(F_orig - F_sum) < 1e-12, ...
    'ReturnFn_SpatialHH iso-Bellman decomposition drifted.');

%% 4. Cross-Jurisdiction Fiscal Compact Contrast (NZ Vertical Mismatch vs. Finland Pro-Growth Compact)
P_fi = Apply_Empirical_Data(Configure_Grid_And_Prefs(struct('Profile_ID', 'FI_FBC1987', 'Spatial_Mode', '5reg')));
assert(P_nz.Local_HumanCap_Mandate_Share < 0.10 && P_fi.Local_HumanCap_Mandate_Share > 0.50, ...
    'Expected NZ local human-capital mandate share (<10%) vs Finland (>50% ECEC/Peruskoulu).');
assert(P_nz.UAGC_Fixed_Share_SS0 > 2.0 * P_fi.UAGC_Fixed_Share_SS0, ...
    'Expected NZ regressive UAGC fixed-charge share to exceed 2x Finland.');
assert(P_nz.Crown_Local_RevShare_Sched(1) == 0.0 && P_fi.Crown_Local_RevShare_Sched(1) >= 0.25, ...
    'Expected NZ SS0 Crown-Local revenue sharing == 0 vs Finland Valtionosuudet >= 25%.');

fprintf('[PASS] test_cr1_local_rates_schema_and_parity: All 4 profiles + TEMPLATE_Profile (4reg & 5reg) verified to 1e-12.\n');
end
