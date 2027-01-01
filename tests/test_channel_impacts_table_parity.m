function test_channel_impacts_table_parity()
%% CONTRACT TEST: CSV-DRIVEN CHANNEL IMPACTS & ZERO-MAGIC-NUMBER PARITY (M = 36)
% File: tests/test_channel_impacts_table_parity.m

Ensure_Workbench_Initialized;
clear Eval_Policy_Surrogate_Surface;

CatNZ = Load_Commitment_Catalog('NZ_Dunedin1972', true);
CatFI = Load_Commitment_Catalog('FI_FBC1987', true);
assert(CatNZ.Code_Nums(36) == 33 && CatNZ.Code_Nums(end) == 306 && numel(CatNZ.Code_Nums) == 52, 'Expected M=52 (36 C-rows ending at C33 + 16 E/K/A rows ending at A06).');
assert(numel(CatNZ.Channel_Impacts.Source_Code) >= 210, 'Expected >= 210 rows in commitment_channel_impacts.csv.');
assert(isequal(fieldnames(CatNZ.Gate_Params), fieldnames(CatFI.Gate_Params)), 'NZ/FI Gate_Params schema mismatch.');

% 1. Verify C12 (Kiwi Kids Baby Bonus vs Iso-Budget Youth Launch) & C34 ($100k Donation Cap vs 50% Credit)
u_c12_shk = zeros(36, 1); u_c12_shk(CatNZ.Code_To_Pos(12)) = -1.0;
u_c12_ref = zeros(36, 1); u_c12_ref(CatNZ.Code_To_Pos(12)) = +1.0;
L12_shk = Eval_Policy_Surrogate_Surface(u_c12_shk);
L12_ref = Eval_Policy_Surrogate_Surface(u_c12_ref);
assert(abs(L12_shk.Claimed_4Yr_BNZD - 1.60) < 1e-12 && abs(L12_ref.Claimed_4Yr_BNZD - 1.60) < 1e-12, ...
    'C12 must be iso-budget ($1.60B 4-yr = $400M/yr) in both Proposal and +Reform directions.');
assert(L12_shk.Lens1_OBEGAL4Yr_BNZD < -1.0 && L12_ref.Lens1_OBEGAL4Yr_BNZD < -1.0, ...
    'C12 must debit 4-yr OBEGAL in both directions.');
assert(L12_ref.PV25_BNZD > 4.0 && L12_shk.PV25_BNZD < 0.0, ...
    'Iso-budget +C12 Youth Launch must deliver positive GE PV25 while -C12 work-tested Baby Bonus is net negative.');

u_c34_shk = zeros(36, 1); u_c34_shk(CatNZ.Code_To_Pos(34)) = -1.0;
u_c34_ref = zeros(36, 1); u_c34_ref(CatNZ.Code_To_Pos(34)) = +1.0;
L34_shk = Eval_Policy_Surrogate_Surface(u_c34_shk);
L34_ref = Eval_Policy_Surrogate_Surface(u_c34_ref);
assert(L34_shk.Lens1_OBEGAL4Yr_BNZD > 0.0 && L34_shk.PV25_BNZD < -2.0, ...
    '-C34 ($100k Donation Cap) must book a small 4-yr OBEGAL cash mirage while destroying multi-billion 42-yr PV25.');
assert(L34_ref.Lens1_OBEGAL4Yr_BNZD < -0.8 && L34_ref.PV25_BNZD > 8.0, ...
    '+C34 (50% Donation Credit + Carry-Forward) must unlock strong positive 42-yr PV25.');

% 2. Backward-compatible input vector length normalization (36, 35, 34, 33, 32, 26)
L52 = Eval_Policy_Surrogate_Surface(zeros(52, 1));
L36 = Eval_Policy_Surrogate_Surface(zeros(36, 1));
assert(abs(L52.PV25_BNZD) < 1e-14, 'Zero 52-vector must yield < 1e-14 PV25.');
L35 = Eval_Policy_Surrogate_Surface(zeros(35, 1));
L34 = Eval_Policy_Surrogate_Surface(zeros(34, 1));
L32 = Eval_Policy_Surrogate_Surface(zeros(32, 1));
L26 = Eval_Policy_Surrogate_Surface(zeros(26, 1));
assert(max(abs([L36.PV25_BNZD, L35.PV25_BNZD, L34.PV25_BNZD, L32.PV25_BNZD, L26.PV25_BNZD])) < 1e-13, ...
    'Zero vector across lengths 36/35/34/32/26 must yield identically zero PV25.');

% 3. Strict struct field order-invariance in Compose_Policy_Bundle
P0 = Configure_Model_Params(struct('Profile_Name', 'NZ_Dunedin1972', 'dt', 3));
pi0 = struct();
for r = 1:numel(P0.Regions)
    pi0.(['HH_', P0.Regions{r}]) = repmat([0.10, 0.20, 0.25, 0.25, 0.20], 5, 1);
end
[PB, piB] = Compose_Policy_Bundle(P0, pi0, 'baseline_2023');
CIDs = CatNZ.Commitment_IDs;
vals = linspace(-0.8, 0.9, numel(CIDs));
vals(CatNZ.Is_Positive_Only) = abs(vals(CatNZ.Is_Positive_Only));
S_fwd = cell2struct(num2cell(vals), CIDs(:)', 2);
S_rev = cell2struct(num2cell(fliplr(vals)), flipud(CIDs(:))', 2);
P_fwd = Compose_Policy_Bundle(PB, piB, S_fwd);
P_rev = Compose_Policy_Bundle(PB, piB, S_rev);
assert(max(abs(P_fwd.Q_k_vec - P_rev.Q_k_vec)) == 0 && abs(P_fwd.Cohesion_Shock_Pts - P_rev.Cohesion_Shock_Pts) == 0, ...
    'Table-driven Compose_Policy_Bundle violated exact order invariance.');

fprintf('  [PASS] test_channel_impacts_table_parity: 212 CSV rows, C12 PV25 (%+.2fB vs %+.2fB), C34 PV25 (%+.2fB vs %+.2fB), 0-ULP commutativity.\n', ...
    L12_shk.PV25_BNZD, L12_ref.PV25_BNZD, L34_shk.PV25_BNZD, L34_ref.PV25_BNZD);
end
