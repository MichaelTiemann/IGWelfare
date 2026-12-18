function test_phase_portrait_a1_sevenstage()
%% UNIT TEST: A1 7-STAGE PEER LIFECYCLE COMPARISON (NZ_DUNEDIN1972 VS. FI_PERUSKOULU1967 -> FI_FBC1987)
% Verifies:
%   1. Authentic historical divergence from T0 (1972 NZ / 1967 FI) to 2026 SS0:
%      - NZ T0 -> SS0: metro housing Q_Max surges and estate tax drops to zero
%      - FI T0 (FI_Peruskoulu1967) -> SS0 (FI_FBC1987): early education G_ece rises & early hardship falls,
%        while public debt (14.5% -> 84.5% GDP) and labor tax (23.5% -> 32.5%) climb sharply
%   2. Orthogonal 2026 SS0 peer bottlenecks on one shared invariant chord scale:
%      - FI SS0 already exceeds NZ SS0 on Pre-Distribution/Gate-1 foundation & lower Metro Rent extraction
%      - FI SS0 faces strictly heavier Labor-Tax & Sovereign-Debt chord tension than NZ SS0
%   3. Constructive SS0 -> SS1 -> SS2 convergence in both countries (pre-distribution strengthens,
%      SS2 cuts labor tax below SS1, and phased ramp protects Leveraged 30-44 buyers).

Ensure_Workbench_Initialized();

tmp_dir = tempname();
mkdir(tmp_dir);
cleanup_tmp = onCleanup(@() cleanup_dir_safe(tmp_dir));

Out = Plot_PhasePortrait_A1_SevenStage_Lifecycle_Twins( ...
    struct('OutputDir', tmp_dir, 'Write_CSV', true, 'ComputeOnly', false));

assert(exist(Out.FigurePath, 'file') == 2, 'Expected A1 7-stage PNG export to exist.');
assert(exist(Out.CSVPath, 'file') == 2,    'Expected A1 7-stage CSV export to exist.');
assert(strcmp(Out.Profile_FI_T0, 'FI_Peruskoulu1967'), 'Finland T0 must route from FI_Peruskoulu1967.');

SNZ = Out.Twin_NZ.Static; % [1:T0, 2:SS0, 3:SS1, 4:SS2]
SFI = Out.Twin_FI.Static; % [1:1967 Pre-Peruskoulu, 2:2026 FI_FBC1987, 3:SS1, 4:SS2]

% 1. Opposite 55-Year Historical Decisions (T0 -> SS0):
assert(SNZ(2).Q_Max > SNZ(1).Q_Max && SNZ(1).tau_b_Pct > SNZ(2).tau_b_Pct, ...
    'NZ 1972->2026 must capture metro housing surge and estate-duty repeal.');
assert(SFI(2).G_ece > SFI(1).G_ece && SFI(2).Hardship_Pct < SFI(1).Hardship_Pct, ...
    'Finland 1967->2026 must capture Peruskoulu/ECEC lift and early-hardship compression.');
assert(SFI(2).Debt_PctGDP > SFI(1).Debt_PctGDP + 50.0 && SFI(2).tau_l_Pct > SFI(1).tau_l_Pct, ...
    'Finland 1967->2026 must capture VM S2 sovereign debt & earned-income tax buildup.');

% 2. Potatoes-to-Potatoes 2026 SS0 Peer Contrast on Shared Chord Yardstick:
assert(SFI(2).Chord_PreDist > SNZ(2).Chord_PreDist, ...
    'At 2026 SS0, Finland must show stronger pre-distribution/early-capability chord than NZ.');
assert(SNZ(2).Chord_RentExt > SFI(2).Chord_RentExt && SNZ(2).Chord_OldBeq > SFI(2).Chord_OldBeq, ...
    'At 2026 SS0, NZ must show heavier metro land-rent extraction & untaxed bequest chords than Finland.');
assert(SFI(2).Chord_TaxDebt > SNZ(2).Chord_TaxDebt, ...
    'At 2026 SS0, Finland must show heavier labor-tax & sovereign-debt aging chord than NZ.');

% 3. Shared Future Convergence (SS0 -> SS1 -> SS2) in Both Peer Jurisdictions:
assert(SNZ(3).Chord_PreDist > SNZ(2).Chord_PreDist && SFI(3).Chord_PreDist > SFI(2).Chord_PreDist, ...
    'SS0->SS1 must strengthen pre-distribution/capability chords in both NZ and Finland.');
assert(SNZ(4).tau_l_Pct < SNZ(3).tau_l_Pct && SFI(4).tau_l_Pct < SFI(3).tau_l_Pct, ...
    'SS2 harvest must lower labor tax rates in both NZ and Finland.');
assert(SFI(4).Chord_TaxDebt < SFI(2).Chord_TaxDebt, ...
    'Finland SS2 must relieve the VM S2 labor-tax & sovereign-debt squeeze relative to SS0.');

B_ig_NZ = Out.Twin_NZ.Bridge(2);
B_ig_FI = Out.Twin_FI.Bridge(2);
assert(B_ig_NZ.Primary_CE(2) > B_ig_NZ.Ref_CE(2) && B_ig_FI.Primary_CE(2) > B_ig_FI.Ref_CE(2), ...
    'Phased P80 ramp must protect Leveraged 30-44 homebuyers relative to Day-1 shock in both countries.');

fprintf(['PASS: test_phase_portrait_a1_sevenstage peer comparison verified\n' ...
         '      2026 SS0 PreDist [NZ=%.2f vs FI=%.2f] | RentExt [NZ=%.2f vs FI=%.2f] | TaxDebt [NZ=%.2f vs FI=%.2f].\n'], ...
    SNZ(2).Chord_PreDist, SFI(2).Chord_PreDist, ...
    SNZ(2).Chord_RentExt, SFI(2).Chord_RentExt, ...
    SNZ(2).Chord_TaxDebt, SFI(2).Chord_TaxDebt);
end

function cleanup_dir_safe(d)
    if exist(d, 'dir') == 7
        rmdir(d, 's');
    end
end
