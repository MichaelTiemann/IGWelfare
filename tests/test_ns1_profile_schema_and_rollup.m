function test_ns1_profile_schema_and_rollup()
%% WAVE NS1 PARITY & SCHEMA GATE: 2-NODE HVDC/DC OVERLAY, 5-REGION DISAGGREGATION & RURAL ROLLUP
% File: tests/test_ns1_profile_schema_and_rollup.m
% Verifies across all NZ & Finnish empirical profiles (plus TEMPLATE_Profile):
%   1. Strict 1-to-1 Energy_Grid_Overlay schema symmetry & baseline phi_DC_N = phi_DC_S = 0.
%   2. Machine-precision (1e-12) conservation of Rural = Rural_North + Rural_South and
%      Urban = Small + Large + Primate across Pop_Shares, Firm_Shares, regional anchors,
%      5x5 Markov lumpability, and 5x6 Gumbel IIA migration utility rollup.
%   3. Strict VFI Toolkit PType-only struct invariant on Params in both '4reg' and '5reg' modes.

Ensure_Workbench_Initialized;

profiles = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_Peruskoulu1967', 'FI_FBC1987', 'TEMPLATE_Profile'};
tol      = 1e-12;

req_overlay_keys = { ...
    'Grid_Node_Labels', 'Primary_Hydro_Export_Direction', ...
    'Rural_North_Pop_Split', 'Rural_North_Firm_Split', 'Large_North_Energy_Share', ...
    'HVDC_Cap_S2N_Share', 'HVDC_Cap_N2S_Share', 'HVDC_Loss_Quad', ...
    'DC_Load_Sched_N', 'DC_Load_Sched_S', 'phi_DC_N', 'phi_DC_S'};

weighted_cols = {'w_base', 'Q_base', 'delta_H', 'G_trend', 'ebar_energy', ...
    'Transfer_Geo', 'K_whanau_base', 'struggle_pct', 'skill_drift', ...
    'mu_z_SS0', 'mu_z_SS2', 'sh_ygr_base0', 'ebar_elec_relief'};
additive_cols = {'Pop_Share', 'Firm_Share', 'act_w_inv', 'act_w_sav', 'act_w_gdp'};

for p = 1:numel(profiles)
    pid = profiles{p};
    DS4 = Load_Empirical_Profile(pid, '4reg');
    DS5 = Load_Empirical_Profile(pid, '5reg');

    % 1. 1-to-1 Energy_Grid_Overlay schema presence & SS0 zero-conditionality contract
    assert(isfield(DS4, 'Energy_Grid_Overlay') && isstruct(DS4.Energy_Grid_Overlay), ...
        sprintf('[%s] Missing DataSpec.Energy_Grid_Overlay.', pid));
    eg = DS4.Energy_Grid_Overlay;
    for k = 1:numel(req_overlay_keys)
        fn = req_overlay_keys{k};
        assert(isfield(eg, fn) && ~isempty(eg.(fn)), ...
            sprintf('[%s] Missing Energy_Grid_Overlay.%s.', pid, fn));
    end
    assert(abs(eg.phi_DC_N) == 0 && abs(eg.phi_DC_S) == 0, ...
        sprintf('[%s] SS0 default phi_DC_N and phi_DC_S must both equal 0.', pid));
    assert(numel(eg.DC_Load_Sched_N) == 3 && numel(eg.DC_Load_Sched_S) == 3, ...
        sprintf('[%s] DC_Load_Sched_N/S must be 3-point schedules.', pid));

    % 2. Topology & Region ordering checks
    assert(DS4.N_reg == 4 && DS5.N_reg == 5, ...
        sprintf('[%s] Expected N_reg=4 in 4reg and N_reg=5 in 5reg.', pid));
    assert(isequal(DS5.Regions(1:3), {'Rural_North', 'Rural_South', 'Small'}), ...
        sprintf('[%s] Unexpected 5-region prefix ordering.', pid));
    assert(strcmp(DS5.Regions{4}, 'Large') && strcmp(DS5.Regions{5}, DS4.Primate_Region_ID), ...
        sprintf('[%s] Unexpected Large/Primate ordering in 5reg mode.', pid));

    Topo5 = Resolve_Region_Topology(DS5);
    assert(Topo5.Is_5Reg && isequal(Topo5.Idx_Rural, [1, 2]) && isequal(Topo5.Idx_Urban, [3, 4, 5]), ...
        sprintf('[%s] Topology rural/urban index masks incorrect.', pid));
    assert(max(abs(sum(Topo5.Node_Incidence_2xN, 1) - 1.0)) < tol, ...
        sprintf('[%s] 2-Node North+South incidence weights must sum to 1 in every region.', pid));

    % 3. Exact 5reg -> 4reg additive and weighted-mean rollups via Aggregate_Rural_Regions
    pop4_from_5  = Aggregate_Rural_Regions(DS5.Pop_Shares,  DS5, 'sum4');
    firm4_from_5 = Aggregate_Rural_Regions(DS5.Firm_Shares, DS5, 'sum4');
    assert(max(abs(pop4_from_5  - DS4.Pop_Shares))  < tol, sprintf('[%s] Pop_Shares sum4 rollup drift.',  pid));
    assert(max(abs(firm4_from_5 - DS4.Firm_Shares)) < tol, sprintf('[%s] Firm_Shares sum4 rollup drift.', pid));

    for c = 1:numel(additive_cols)
        col = additive_cols{c};
        v4  = Aggregate_Rural_Regions(DS5.Reg_Table.(col), DS5, 'sum4');
        assert(max(abs(v4(:) - DS4.Reg_Table.(col)(:))) < tol, ...
            sprintf('[%s] Additive column %s failed 5->4 conservation.', pid, col));
    end

    for c = 1:numel(weighted_cols)
        col = weighted_cols{c};
        v4  = Aggregate_Rural_Regions(DS5.Reg_Table.(col), DS5, 'mean4');
        assert(max(abs(v4(:) - DS4.Reg_Table.(col)(:))) < tol, ...
            sprintf('[%s] Population-weighted column %s failed 5->4 conservation.', pid, col));
    end

    % 4. Scalars & 6-region reporting rollup ({'National', Primate, 'Large', 'Small', 'Urban', 'Rural'})
    sc_Q = Aggregate_Rural_Regions(DS5.Reg_Table.Q_base, DS5, 'scalars');
    assert(abs(sc_Q.Rural - DS4.Reg_Table.Q_base(1)) < tol, ...
        sprintf('[%s] Scalar Rural Q_base mismatch.', pid));
    u_w4 = DS4.Pop_Shares(2:4) / sum(DS4.Pop_Shares(2:4));
    q_urb_ref = sum(u_w4(:) .* DS4.Reg_Table.Q_base(2:4));
    assert(abs(sc_Q.Urban - q_urb_ref) < tol, ...
        sprintf('[%s] Scalar Urban Q_base mismatch.', pid));
    assert(abs(sc_Q.National - sum(DS4.Pop_Shares(:) .* DS4.Reg_Table.Q_base(:))) < tol, ...
        sprintf('[%s] Scalar National Q_base mismatch.', pid));
    assert(isequal(sc_Q.Report6_Names, {'National', DS4.Primate_Region_ID, 'Large', 'Small', 'Urban', 'Rural'}), ...
        sprintf('[%s] Canonical 6-region report header mismatch.', pid));
    assert(abs(sc_Q.Report6(1) - sc_Q.National) < tol && ...
           abs(sc_Q.Report6(5) - sc_Q.Urban)    < tol && ...
           abs(sc_Q.Report6(6) - sc_Q.Rural)    < tol, ...
        sprintf('[%s] Report6 vector values misaligned with National/Urban/Rural.', pid));

    % 5. 5x6 Gumbel IIA migration utility rollup & 5x5 Markov transition lumpability
    u4x5_from_5x6 = Aggregate_Rural_Regions(DS5.u_target_mig, DS5, 'gumbel4x5', 0.85);
    assert(max(abs(u4x5_from_5x6(:) - DS4.u_target_mig(:))) < tol, ...
        sprintf('[%s] 5x6 -> 4x5 Gumbel IIA utility rollup drift > 1e-12.', pid));

    Pi1_4 = Aggregate_Rural_Regions(DS5.Transition.Pi_dom_SS1, DS5, 'markov4');
    Pi2_4 = Aggregate_Rural_Regions(DS5.Transition.Pi_dom_SS2, DS5, 'markov4');
    assert(max(abs(Pi1_4(:) - DS4.Transition.Pi_dom_SS1(:))) < tol, ...
        sprintf('[%s] 5x5 -> 4x4 Pi_dom_SS1 Markov lumpability drift.', pid));
    assert(max(abs(Pi2_4(:) - DS4.Transition.Pi_dom_SS2(:))) < tol, ...
        sprintf('[%s] 5x5 -> 4x4 Pi_dom_SS2 Markov lumpability drift.', pid));

    inflow4 = Aggregate_Rural_Regions(DS5.Transition.Intl_Inflow_Share, DS5, 'sum4');
    qinit4  = Aggregate_Rural_Regions(DS5.Transition.Q_init_trans,      DS5, 'mean4');
    assert(max(abs(inflow4(:) - DS4.Transition.Intl_Inflow_Share(:))) < tol, ...
        sprintf('[%s] Transition Intl_Inflow_Share sum4 drift.', pid));
    assert(max(abs(qinit4(:)  - DS4.Transition.Q_init_trans(:)))      < tol, ...
        sprintf('[%s] Transition Q_init_trans mean4 drift.', pid));

    % 6. Apply_Empirical_Data flat overlay fields & strict PType-struct purity in BOTH 4reg and 5reg modes
    P4 = Apply_Empirical_Data(Configure_Grid_And_Prefs(struct('Profile_ID', pid, 'Spatial_Mode', '4reg')));
    P5 = Apply_Empirical_Data(Configure_Grid_And_Prefs(struct('Profile_ID', pid, 'Spatial_Mode', '5reg')));

    assert(P4.N_reg == 4 && P5.N_reg == 5, sprintf('[%s] Params.N_reg mismatch across 4reg/5reg.', pid));
    assert(abs(P4.Large_North_Energy_Share - eg.Large_North_Energy_Share) < tol && ...
           abs(P4.HVDC_Cap_S2N_Share - eg.HVDC_Cap_S2N_Share) < tol && ...
           abs(P4.HVDC_Cap_N2S_Share - eg.HVDC_Cap_N2S_Share) < tol && ...
           abs(P4.HVDC_Loss_Quad - eg.HVDC_Loss_Quad) < tol, ...
        sprintf('[%s] Flat HVDC/Large_North parameters not mapped onto Params.', pid));

    Q5_bridged = Aggregate_Rural_Regions(P5.Q_reg, P5, 'ptype_struct');
    assert(isfield(Q5_bridged, 'HH_Rural') && abs(Q5_bridged.HH_Rural - P4.Q_reg.HH_Rural) < tol, ...
        sprintf('[%s] ptype_struct HH_Rural Q_reg rollup mismatch.', pid));
    w5_bridged = Aggregate_Rural_Regions(P5.w_reg, P5, 'ptype_struct');
    assert(isfield(w5_bridged, 'Firm_Rural') && abs(w5_bridged.Firm_Rural - P4.w_reg.Firm_Rural) < tol, ...
        sprintf('[%s] ptype_struct Firm_Rural w_reg rollup mismatch.', pid));

    assert_ptype_purity(P4, [pid, ':4reg']);
    assert_ptype_purity(P5, [pid, ':5reg']);

    % RolloutSpec [13 x (N_reg + 1)] national column invariance between 4reg and 5reg
    assert(max(abs(P5.Kahui_ECE_13x5(:, end) - P4.Kahui_ECE_13x5(:, end))) < tol && ...
           max(abs(P5.Kahui_Elc_13x5(:, end) - P4.Kahui_Elc_13x5(:, end))) < tol && ...
           max(abs(P5.Kahui_YGr_Tot_13x5(:, end) - P4.Kahui_YGr_Tot_13x5(:, end))) < tol, ...
        sprintf('[%s] National rollout trajectory drifted between 4reg and 5reg.', pid));
end

fprintf('PASS: test_ns1_profile_schema_and_rollup verified all 5 profiles (4reg/5reg parity, 1e-12 IIA/Markov rollup, & PType purity).\n');
end

function assert_ptype_purity(Params, tag)
fns = fieldnames(Params);
for k = 1:numel(fns)
    v = Params.(fns{k});
    if isstruct(v)
        sub = fieldnames(v);
        for j = 1:numel(sub)
            sk = sub{j};
            ok = strncmp(sk, 'HH_', 3) || strncmp(sk, 'Firm_', 5);
            assert(ok, sprintf('[%s] Struct-valued Params.%s contains non-PType key "%s".', tag, fns{k}, sk));
        end
    end
end
end
