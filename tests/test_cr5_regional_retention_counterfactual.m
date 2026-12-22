function test_cr5_regional_retention_counterfactual()
%% WAVE CR5 REGRESSION GATE: NATIONAL EQUALIZATION (phi=0) vs. REGIONAL NEST-FEATHERING (phi=1)
% File: tests/test_cr5_regional_retention_counterfactual.m
% Verifies across NZ_Dunedin1972, NZ_GUiNZ2009, and FI_FBC1987 that:
%   1. Iso-fiscal regional post-shield tax capacity kappa_r conserves the national budget
%      identically across every phi in linspace(0, 1, 5) (< 1e-12), with high-Q primate/enclave
%      capacity strictly exceeding Rural_North capacity (kappa_Primate > 1 > kappa_Rural_North).
%   2. National Equalization (phi = 0, Piketty / Valtionosuus) strictly dominates pure Origin-Retained
%      Nest-Feathering (phi = 1) on population-weighted National 5D Bellman CE% welfare (> 1.20 pp
%      across all profiles; > 3.50 pp in NZ), Rural_North CE% welfare (> 3.00 pp across all profiles;
%      > 8.00 pp in NZ), Rural_North youth launch skill h_bar, and lower Abroad brain drain.
%   3. Pure Regional Retention (phi = 1) widens inter-regional CE% dispersion (Pop_SD_CE_pp and
%      MaxMin_Gap_pp) and induces Tiebout land-price capitalization that leaves even the Primate
%      metro strictly below its interior peak.
%   4. In the High-Amenity Visitor Enclave (Queenstown-Lakes / Levi-Lapland) vs. Rural_North audit,
%      pairing phi = 0 National Progressive Pooling with a Visitor Peak-Load Levy delivers lower
%      Year-30 resident council rates in BOTH Rural_North and the Visitor Enclave while cooling
%      enclave house prices rather than bidding them up.

Ensure_Workbench_Initialized;

tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_cr5 = onCleanup(@() local_cleanup_cr5(tmp_dir)); %#ok<NASGU>

profs   = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987'};
Out_Map = struct();
for k = 1:numel(profs)
    pid   = profs{k};
    w_csv = (k == 1);
    Out   = Compute_Regional_Retention_Counterfactual_Ledger(pid, ...
        struct('phi_grid', linspace(0, 1, 5), 'Write_CSV', w_csv, 'OutputDir', tmp_dir));
    Out_Map.(pid) = Out;

    %% 1. Iso-Fiscal Budget Conservation & Tax-Base Convexity
    assert(numel(Out.Regions) == 5 && isequal(size(Out.CE_Reg_Px5), [5, 5]), ...
        sprintf('[%s] Expected 5x5 regional CE matrix across linspace(0,1,5).', pid));
    assert(abs(sum(Out.Pop_Shares .* Out.kappa_TaxCap_Reg) - 1.0) < 1e-12, ...
        sprintf('[%s] Population-weighted kappa_TaxCap_Reg must equal 1.0.', pid));
    for p_i = 1:numel(Out.phi_grid)
        assert(abs(sum(Out.Pop_Shares .* Out.Fiscal_Mult_Px5(p_i, :)) - 1.0) < 1e-12, ...
            sprintf('[%s] Iso-fiscal envelope drifted at phi=%.2f.', pid, Out.phi_grid(p_i)));
    end
    assert(Out.kappa_TaxCap_Reg(end) > 1.50 && Out.kappa_TaxCap_Reg(1) < 0.35, ...
        sprintf('[%s] Expected strong post-shield property tax-base convexity (Primate > 1.5x, Rural_North < 0.35x).', pid));

    %% 2. National Welfare, Provincial Human Capital & Brain-Drain Dominance of phi = 0 over phi = 1
    assert(Out.CE_Nat_Px1(1) > Out.CE_Nat_Px1(end) + 1.20 && Out.Nat_Deadweight_Loss_pp > 1.20, ...
        sprintf('[%s] Expected phi=0 National Equalization to beat phi=1 by > 1.20 pp CE (got %.2f pp).', ...
        pid, Out.Nat_Deadweight_Loss_pp));
    rn_loss_pp = Out.CE_Reg_Px5(1, 1) - Out.CE_Reg_Px5(end, 1);
    assert(rn_loss_pp > 3.00, ...
        sprintf('[%s] Expected Rural_North to lose > 3.00 pp CE under phi=1 nest-feathering (got %.2f pp).', ...
        pid, rn_loss_pp));
    assert(Out.Launch_h_Reg_Px5(1, 1) > Out.Launch_h_Reg_Px5(end, 1) && ...
           Out.Abroad_Emig_Px1(1) < Out.Abroad_Emig_Px1(end), ...
        sprintf('[%s] Expected higher Rural_North launch skill and lower Abroad emigration at phi=0 vs phi=1.', pid));

    %% 3. Spatial Inequality Surge & Primate Tiebout Capitalization Backfire at phi = 1
    assert(Out.Pop_SD_CE_pp_Px1(end) > Out.Pop_SD_CE_pp_Px1(1) && ...
           Out.MaxMin_Gap_pp_Px1(end) > Out.MaxMin_Gap_pp_Px1(1), ...
        sprintf('[%s] Expected phi=1 to widen inter-regional CE dispersion relative to phi=0.', pid));
    primate_ce_vec = Out.CE_Reg_Px5(:, end);
    assert(max(primate_ce_vec(1:end-1)) > primate_ce_vec(end), ...
        sprintf('[%s] Expected Primate Tiebout capitalization to push phi=1 below interior/national peak.', pid));

    %% 4. High-Amenity Visitor Enclave vs. Rural_North Sector 4B & Visitor-Levy Dominance
    EA = Out.Enclave_Audit;
    assert(EA.Cap_Ratio_Enclave_To_RuralNorth > 8.0, ...
        sprintf('[%s] Expected Enclave-to-Rural_North post-shield tax capacity ratio > 8x.', pid));
    assert(EA.RuralNorth_Rates_Yr30_Phi0_Curr < EA.RuralNorth_Rates_Yr30_Phi1_Curr && ...
           EA.RuralNorth_Rates_Yr30_Phi1_Curr < EA.RuralNorth_Rates_Yr30_SS0_Curr, ...
        sprintf('[%s] Expected Rural_North Year-30 rates ordering: phi=0 < phi=1 < SS0.', pid));
    assert(EA.Enclave_Rates_Yr30_Phi0_Vis_Curr < EA.Enclave_Rates_Yr30_Phi1_Curr && ...
           EA.Enclave_Tiebout_Q_Bid_Phi1_Pct > 0 && EA.Enclave_LVT_Q_Cool_Phi0_Pct < 0, ...
        sprintf('[%s] Expected phi=0 + Visitor Levy to beat phi=1 on Enclave rates and cool Enclave Q.', pid));

    if w_csv
        assert(exist(Out.CSV_Path, 'file') == 2 && height(Out.Table_Phi) == 5, ...
            sprintf('[%s] Expected exported 5-row CSV at %s.', pid, Out.CSV_Path));
    end
end

% Cross-country structural check: NZ's steeper Q dispersion + lower SS0 ECE baseline incurs >2x FI's phi=1 losses
assert(Out_Map.NZ_Dunedin1972.Nat_Deadweight_Loss_pp > 3.50 && ...
       Out_Map.NZ_Dunedin1972.Nat_Deadweight_Loss_pp > 2.0 * Out_Map.FI_FBC1987.Nat_Deadweight_Loss_pp && ...
       Out_Map.NZ_GUiNZ2009.Nat_Deadweight_Loss_pp   > Out_Map.NZ_Dunedin1972.Nat_Deadweight_Loss_pp && ...
       (Out_Map.NZ_Dunedin1972.CE_Reg_Px5(1, 1) - Out_Map.NZ_Dunedin1972.CE_Reg_Px5(end, 1)) > 8.00, ...
    'Expected deadweight loss of regional nest-feathering to order: NZ_GUiNZ2009 > NZ_Dunedin1972 (>3.5 pp Nat, >8.0 pp RN) > 2x FI_FBC1987.');

fprintf('[PASS] test_cr5_regional_retention_counterfactual: All NZ & FI phi in [0,1] Bellman & Visitor-Enclave invariants verified.\n');
end

function local_cleanup_cr5(d)
if isfolder(d), rmdir(d, 's'); end
end
