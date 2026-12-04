function test_sdg_catalog_contract()
%% CONTRACT TEST: WAVE H1 UNIFIED K=16 SDG & BODE3 CATALOG LOADER
% File: tests/test_sdg_catalog_contract.m
% Verifies NZ & Finland catalog parity, Stieltjes M-matrix Topkis supermodularity,
% zero Block-2 linear double-counting, and cross-ministry vs same-stage pullback signs.

Ensure_Workbench_Initialized;

CatNZ = Load_SDG_Capability_Catalog('NZ_Dunedin1972', true);
CatFI = Load_SDG_Capability_Catalog('FI_FBC1987',     true);
ComNZ = Load_Commitment_Catalog('NZ_Dunedin1972');
ComFI = Load_Commitment_Catalog('FI_FBC1987');

% 1. Exact dimensions & zero-ghost-commitment parity
assert(CatNZ.K == 16 && CatNZ.M == 34 && CatNZ.M_Domestic == 33, 'Expected 16x33 (32 domestic + C33) NZ SDG catalog.');
assert(CatFI.K == 16 && CatFI.M == 34 && CatFI.M_Domestic == 33, 'Expected 16x33 (32 domestic + C33) FI SDG catalog.');
assert(isequal(CatNZ.Commitment_IDs, ComNZ.Commitment_IDs), 'NZ Commitment_ID mismatch.');
assert(isequal(CatFI.Commitment_IDs, ComFI.Commitment_IDs), 'FI Commitment_ID mismatch.');
assert(isequal(CatNZ.SDG_IDs, CatFI.SDG_IDs), 'NZ and FI SDG_IDs must match identically.');

% 2. Full row rank & well-conditioned Lancaster incidence matrices
assert(rank(CatNZ.P_Mat) == 16 && CatNZ.Condition_Number < 10.0, 'P_NZ rank/conditioning failure.');
assert(rank(CatFI.P_Mat) == 16 && CatFI.Condition_Number < 10.0, 'P_FI rank/conditioning failure.');

% 3. Stieltjes M-matrix & Leontief-Topkis inverse positivity
assert(all(CatNZ.Gamma_Eigenvalues < -0.05), 'Gamma_S must be strictly negative definite.');
assert(all(CatNZ.Leontief_Mult(:) > 0), '(-Gamma_S)^(-1) must be strictly positive entrywise.');

% 4. Strict residual-orthogonality (zero linear double-counting on Block 2)
b2 = CatNZ.Is_Block2_Macro;
assert(sum(CatNZ.Is_Block1_Health) == 8 && sum(b2) == 8, 'Expected 8+8 block split.');
assert(abs(sum(CatNZ.BODE3_IDI_Earn_Share(CatNZ.Is_Block1_Health)) - 1.0) < 1e-9, 'IDI share sum != 1.');
assert(all(CatNZ.Elast_Surv_LogHaz(b2) == 0) && all(CatNZ.Elast_HC_Deprec(b2) == 0) && ...
       all(CatNZ.Elast_OOP_Drag(b2) == 0)    && all(CatNZ.Fiscal_Prev_BCurr_Yr(b2) == 0), ...
       'Block 2 linear feedback must be identically zero.');

% 5. Pullback Hessian sign verification: cross-gate/cross-ministry > 0 vs same-stage < 0
c2p = CatNZ.Code_To_Pos;
assert(CatNZ.H_U_Net(c2p(71), c2p(72)) >  0.020, 'C71 x C72 (Wedge 1) pullback must be > 0.');
assert(CatNZ.H_U_Net(c2p(1),  c2p(71)) >  0.010, 'C01 x C71 (Housing x ECE) pullback must be > 0.');
assert(CatNZ.H_U_Net(c2p(5),  c2p(24)) >  0.010, 'C05 x C24 (Smokefree x Hospital) pullback must be > 0.');
assert(CatNZ.H_U_Net(c2p(10), c2p(51)) >  0.010, 'C10 x C51 (Water x Native Sinks) pullback must be > 0.');
assert(CatNZ.H_U_Net(c2p(3),  c2p(71)) < -0.040, 'C03 x C71 (same-stage ECE overlap) must show congestion < 0.');

% 6. Cache idempotency & FI_Peruskoulu1967 (26-row legacy basis) regression check
CatNZ_cached = Load_SDG_Capability_Catalog('NZ_GUiNZ2009', false);
assert(strcmp(CatNZ.Digest, CatNZ_cached.Digest), 'NZ cache digest mismatch.');

CatFI67 = Load_SDG_Capability_Catalog('FI_Peruskoulu1967', true);
assert(CatFI67.K == 16 && rank(CatFI67.P_Mat) == 16 && CatFI67.Condition_Number < 10.0, ...
    'FI_Peruskoulu1967 SDG catalog projection failed.');

fprintf('  [PASS] test_sdg_catalog_contract: K=%d, M=%d/%d, cond(NZ)=%.2f, cond(FI)=%.2f, cond(FI67)=%.2f\n', ...
    CatNZ.K, CatNZ.M, CatFI67.M, CatNZ.Condition_Number, CatFI.Condition_Number, CatFI67.Condition_Number);
end
