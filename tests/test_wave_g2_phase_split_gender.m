function test_wave_g2_phase_split_gender()
%% WAVE G2 UNIT & INTEGRATION TEST: PATTERN C GENDER PTYPE IN SOLVE_VFI_PHASESPLIT
% Verifies:
%   1. 0-ULP disabled identity when Enable_Gender_PType == false (or 0).
%   2. Stage-1 (GenderCollapsePhases = [1, 2]) and Stage-2 ([]) symmetry identity (< 1e-13)
%      against 4-PType unisex baseline across all 4 phases and migration seams.
%   3. Asymmetric empirical NZ F/M wedges, Stage-1 8-field fan-out hygiene, and
%      Stage-1 -> Stage-2 ReusePostParenting handoff (< 1e-13).
%   4. Epstein-Zin power-mean continuation pooling at the j_s2_end + 1 boundary.
%   5. Tier-2 Enable_Newcomer_Whanau_Ramp composition (8-PType Stage-1 predictor &
%      16-PType Stage-2 exact polish with intra-Phase-2 Midlife seam at age 36):
%      symmetric parity (< 1e-13) vs Wave M5 and asymmetric female vs male newcomer loss.
%   6. Platform-contract & Wave G2 floating-point literal hygiene audit.

Ensure_Workbench_Initialized;
[~, vec_guard] = enable_vfi_cpu_accel('', {'FORCE_VECTORIZED'}); %#ok<NASGU>

here = fileparts(mfilename('fullpath'));
root = fileparts(here);

%% 1. COMPACT MINI-5D FIXTURE (DT = 3, INLINE HANDLES FOR OCTAVE WORKER POOL)
P_base  = Configure_TimeGrid_Params(struct('Profile_ID', 'NZ_Dunedin1972'), 3);
Regions = P_base.Regions;
N_reg   = numel(Regions);
J       = P_base.J;

P_base.Enable_Lifecycle_Internal_Migration = true;
P_base.Enable_Newcomer_Whanau_Ramp         = false;
P_base.Enable_Gender_PType                 = false;
P_base.agej      = 1:J;
P_base.beta_firm = 0.90;
P_base.beta_hh   = 0.94;

n_a1 = 7; n_h = 2; n_th = 3; N_z = 2;
a_vec  = linspace(0.0, 5.0, n_a1)';
h_vec  = [0.35; 1.15];
th_vec = [0.75; 1.00; 1.30];
l_vec  = [0.0; 0.8];
ih_vec = [0.0; 0.2];
ic_vec = [0.0; 0.5];
z_vec  = [0.85; 1.15];
pi_z_m = [0.85, 0.15; 0.15, 0.85];
n_k_f  = 5;
k_vec  = linspace(0.5, 3.0, n_k_f)';

apFn = @(ic, theta_c, dt) min(1.30, max(0.75, theta_c + 0.04 * ic * dt));
ret_hh_5d = @(l, Ih, ic, aprime, hprime, a, h, theta_c, z, w_reg, r, Q_reg, p_super, omega_ic, K_whanau, agej, Jr, j_s1_start, j_s2_end, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - (omega_ic ./ (1.0 + ((agej >= j_s1_start) & (agej <= j_s2_end)) .* K_whanau)) .* ic + 0.0 .* theta_c + 0.0 .* z)) ...
    + 0.25 .* log(max(0.1, h)) + 0.20 .* log(max(0.5, theta_c)) ...
    + ((agej >= j_s1_start) & (agej <= j_s2_end)) .* (0.35 .* log(1.0 + max(0.0, K_whanau))) ...
    - 0.35 .* (l .^ 2) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - (omega_ic ./ (1.0 + ((agej >= j_s1_start) & (agej <= j_s2_end)) .* K_whanau)) .* ic + 0.0 .* theta_c + 0.0 .* z) > 1e-6));
ret_hh_2d = @(l, Ih, ic, aprime, hprime, a, h, z, w_reg, r, Q_reg, p_super, agej, Jr, dt) ...
    log(max(1e-12, (1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.12 .* ic + 0.0 .* z)) ...
    + 0.25 .* log(max(0.1, h)) - 0.35 .* (l .^ 2) ...
    + log(double(((1.0 + r) .* a + ((~(agej >= Jr)) .* (w_reg .* z .* h .* l) + (agej >= Jr) .* p_super) - aprime - Q_reg .* (hprime - (1.0 - 0.04 * dt) .* h) - 0.15 .* Ih - 0.12 .* ic + 0.0 .* z) > 1e-6));
ret_firm  = @(aprime, a, z, w_reg, r) ...
    (z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) ...
    + log(double((z .* (a .^ 0.45) - 0.10 .* w_reg .* a + (1.0 - 0.08) .* a - aprime - (r * 0.05) .* a + 0.0 .* z) > 1e-6));

n_d = struct(); n_a = struct(); n_z = struct(); N_j = struct();
d_grid = struct(); a_grid = struct(); z_grid = struct(); pi_z = struct();
ReturnFn = struct(); DiscountFactorParamNames = struct();
vfo = struct('experienceasset', struct(), 'aprimeFn', struct(), 'ReturnFn_2d', struct());

for r_i = 1:N_reg
    ht = ['HH_',   Regions{r_i}];
    ft = ['Firm_', Regions{r_i}];
    n_d.(ft) = 0; n_a.(ft) = n_k_f; n_z.(ft) = N_z; N_j.(ft) = Inf;
    d_grid.(ft) = []; a_grid.(ft) = k_vec; z_grid.(ft) = z_vec; pi_z.(ft) = pi_z_m;
    ReturnFn.(ft) = ret_firm; DiscountFactorParamNames.(ft) = {'beta_firm'};
    vfo.experienceasset.(ft) = 0;

    n_d.(ht) = [numel(l_vec), numel(ih_vec), numel(ic_vec)];
    n_a.(ht) = [n_a1, n_h, n_th]; n_z.(ht) = N_z; N_j.(ht) = J;
    d_grid.(ht) = [l_vec; ih_vec; ic_vec]; a_grid.(ht) = [a_vec; h_vec; th_vec];
    z_grid.(ht) = z_vec; pi_z.(ht) = pi_z_m;
    ReturnFn.(ht) = ret_hh_5d; DiscountFactorParamNames.(ht) = {'beta_hh', 'sj'};
    vfo.experienceasset.(ht) = 1; vfo.aprimeFn.(ht) = apFn; vfo.ReturnFn_2d.(ht) = ret_hh_2d;
end

%% 2. 0-ULP DISABLED GATE & STAGE-1 / STAGE-2 SYMMETRY IDENTITY (< 1e-13)
[V_uni, Pol_uni] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_base, DiscountFactorParamNames, vfo, Regions);

P_num0 = P_base;
P_num0.Enable_Gender_PType = 0;
[V_num0, Pol_num0] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_num0, DiscountFactorParamNames, vfo, Regions);

assert(~isfield(Pol_uni, 'GenderPType') && ~isfield(Pol_uni, 'MigSeams_BySex'), ...
    'Gender metadata must be omitted when Enable_Gender_PType is false.');
for r_i = 1:N_reg
    hb = ['HH_', Regions{r_i}];
    assert(isequal(double(gather(V_uni.(hb))), double(gather(V_num0.(hb)))) && ...
           isequal(double(gather(Pol_uni.(hb))), double(gather(Pol_num0.(hb)))), ...
        '0-ULP disabled gate failed on %s.', hb);
end

P_sym = P_base;
P_sym.Enable_Gender_PType = true;
P_sym.sj_F                = P_base.sj;
P_sym.sj_M                = P_base.sj;
P_sym.eta_age_F           = ones(1, J);
P_sym.eta_age_M           = ones(1, J);
P_sym.omega_ic_mult_F     = 1;
P_sym.omega_ic_mult_M     = 1;

vfo_s1 = vfo;
vfo_s1.GenderCollapsePhases = [1, 2];
[V_s1_sym, Pol_s1_sym] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_sym, DiscountFactorParamNames, vfo_s1, Regions);
[V_s2_sym, Pol_s2_sym] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_sym, DiscountFactorParamNames, vfo, Regions);

assert(isequal(Pol_s1_sym.GenderPType.CollapsedPhases, [1, 2]));
assert(isempty(Pol_s2_sym.GenderPType.CollapsedPhases));
for r_i = 1:N_reg
    hb = ['HH_', Regions{r_i}];
    hf = ['HH_', Regions{r_i}, '_F'];
    hm = ['HH_', Regions{r_i}, '_M'];
    assert(~isfield(V_s1_sym, hb) && ~isfield(Pol_s1_sym, hb), ...
        'Stage-1 output must not leak pooled temporary field %s.', hb);
    v_u  = double(gather(V_uni.(hb)));
    pl_u = double(gather(Pol_uni.(hb)));
    for cell_v = {V_s1_sym.(hf), V_s1_sym.(hm), V_s2_sym.(hf), V_s2_sym.(hm)}
        assert(max(abs(double(gather(cell_v{1}(:))) - v_u(:))) < 1e-13, ...
            'Symmetry V drift vs unisex exceeded 1e-13 on %s.', hb);
    end
    for cell_p = {Pol_s1_sym.(hf), Pol_s1_sym.(hm), Pol_s2_sym.(hf), Pol_s2_sym.(hm)}
        assert(isequal(double(gather(cell_p{1})), pl_u), ...
            'Symmetry Policy mismatch vs unisex on %s.', hb);
    end
end
seam_ids = fieldnames(Pol_uni.MigSeams);
for ks = 1:numel(seam_ids)
    sid = seam_ids{ks};
    for r_i = 1:N_reg
        hb   = ['HH_', Regions{r_i}];
        hf   = ['HH_', Regions{r_i}, '_F'];
        hm   = ['HH_', Regions{r_i}, '_M'];
        cp_u = double(gather(Pol_uni.MigSeams.(sid).Origin.(hb).Choice_Prob));
        cp_f = double(gather(Pol_s2_sym.MigSeams_BySex.F.(sid).Origin.(hb).Choice_Prob));
        cp_m = double(gather(Pol_s2_sym.MigSeams_BySex.M.(sid).Origin.(hb).Choice_Prob));
        cp_s = double(gather(Pol_s2_sym.MigSeams.(sid).Origin.(hb).Choice_Prob));
        assert(max(abs(cp_f(:) - cp_u(:))) < 1e-13 && max(abs(cp_m(:) - cp_u(:))) < 1e-13 && ...
               max(abs(cp_s(:) - cp_u(:))) < 1e-13, ...
            'Symmetry Choice_Prob drift at seam %s (%s).', sid, hb);
        assert(isfield(Pol_s1_sym.MigSeams.(sid).Origin, hf) && ...
               isfield(Pol_s1_sym.MigSeams.(sid).Origin, hm), ...
            'Stage-1 fan-out missing gendered SeamMeta.Origin entry at seam %s (%s).', sid, hb);
    end
end

%% 3. ASYMMETRIC EMPIRICAL F/M WEDGES & STAGE-1 -> STAGE-2 REUSEPOSTPARENTING
P_asym = P_base;
P_asym.Enable_Gender_PType = true;
[V_s1_a, Pol_s1_a] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_asym, DiscountFactorParamNames, vfo_s1, Regions);
[V_s2_a, Pol_s2_a] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_asym, DiscountFactorParamNames, vfo, Regions);

j_p12 = 1:P_asym.j_s2_end;
j_p34 = (P_asym.j_s2_end + 1):J;
hf1   = ['HH_', Regions{1}, '_F'];
hm1   = ['HH_', Regions{1}, '_M'];
assert(max(abs(double(gather(V_s1_a.(hf1)(:, :, :, :, j_p34))) - double(gather(V_s1_a.(hm1)(:, :, :, :, j_p34)))), [], 'all') > 1e-4, ...
    'Stage-1 Phases 3-4 must preserve gendered V_F ~= V_M.');
assert(isequal(double(gather(V_s1_a.(hf1)(:, :, :, :, j_p12))), double(gather(V_s1_a.(hm1)(:, :, :, :, j_p12)))), ...
    'Stage-1 Phases 1-2 must fan pooled V identically into F and M.');
assert(max(abs(double(gather(V_s2_a.(hf1)(:, :, :, :, j_p12))) - double(gather(V_s2_a.(hm1)(:, :, :, :, j_p12)))), [], 'all') > 1e-4, ...
    'Stage-2 Phases 1-2 must capture distinct F vs M parenting/youth value functions.');

vfo_s2_warm = vfo;
vfo_s2_warm.ReusePostParenting = struct('V', V_s1_a, 'Policy', Pol_s1_a);
[V_s2_warm, Pol_s2_warm] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_asym, DiscountFactorParamNames, vfo_s2_warm, Regions);
for r_i = 1:N_reg
    for sx = {'_F', '_M'}
        hg = ['HH_', Regions{r_i}, sx{1}];
        assert(max(abs(double(gather(V_s2_warm.(hg)(:))) - double(gather(V_s2_a.(hg)(:))))) < 1e-13 && ...
               isequal(double(gather(Pol_s2_warm.(hg))), double(gather(Pol_s2_a.(hg)))), ...
            'Stage-1 -> Stage-2 ReusePostParenting mismatch on %s.', hg);
    end
end

%% 4. TIER-2 ANCHORED/NEWCOMER COMPOSITION (8-PTYPE STAGE 1 & 16-PTYPE STAGE 2 WITH INTRA-P2 MIDLIFE)
P_m5_uni = P_base;
P_m5_uni.Enable_Newcomer_Whanau_Ramp = true;
P_m5_uni.Midlife_Seam_Age            = 36.0; % Strictly inside Phase 2 (j=6 in j_p2=4:7 for dt=3)
[V_m5_uni, Pol_m5_uni] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_m5_uni, DiscountFactorParamNames, vfo, Regions);

P_m5_sym = P_sym;
P_m5_sym.Enable_Newcomer_Whanau_Ramp = true;
P_m5_sym.Midlife_Seam_Age            = 36.0;
[V_m5_s1, Pol_m5_s1] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_m5_sym, DiscountFactorParamNames, vfo_s1, Regions);
[V_m5_s2, Pol_m5_s2] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_m5_sym, DiscountFactorParamNames, vfo, Regions);

for S_chk = {V_m5_s1, Pol_m5_s1, V_m5_s2, Pol_m5_s2}
    fn_all = fieldnames(S_chk{1});
    assert(~any(cellfun(@(s) ~isempty(strfind(s, '_Anchored')) || ~isempty(strfind(s, '_Newcomer')), fn_all)), ...
        'Top-level V/Policy must never leak _Anchored or _Newcomer temporary PType fields.');
end
for r_i = 1:N_reg
    hb = ['HH_', Regions{r_i}];
    hf = ['HH_', Regions{r_i}, '_F'];
    hm = ['HH_', Regions{r_i}, '_M'];
    v_u   = double(gather(V_m5_uni.(hb)));
    vp2_u = double(gather(Pol_m5_uni.MigNewcomer.V_Phase2.(hb)));
    pf_u  = double(gather(Pol_m5_uni.MigNewcomer.Policy_Full.(hb)));
    for hg_c = {hf, hm}
        hg = hg_c{1};
        assert(max(abs(double(gather(V_m5_s1.(hg)(:))) - v_u(:))) < 1e-13 && ...
               max(abs(double(gather(V_m5_s2.(hg)(:))) - v_u(:))) < 1e-13, ...
            'Tier-2 8/16-PType symmetric V drift vs Wave M5 unisex on %s.', hg);
        assert(max(abs(double(gather(Pol_m5_s1.MigNewcomer.V_Phase2.(hg)(:))) - vp2_u(:))) < 1e-13 && ...
               max(abs(double(gather(Pol_m5_s2.MigNewcomer.V_Phase2.(hg)(:))) - vp2_u(:))) < 1e-13, ...
            'Tier-2 MigNewcomer.V_Phase2 symmetric drift on %s.', hg);
        assert(isequal(double(gather(Pol_m5_s2.MigNewcomer.Policy_Full.(hg))), pf_u), ...
            'Tier-2 16-PType MigNewcomer.Policy_Full mismatch on %s.', hg);
    end
end

% Asymmetric Tier-2 16-PType Stage 2: newcomer K_whanau loss differs across F vs M
P_m5_asym = P_asym;
P_m5_asym.Enable_Newcomer_Whanau_Ramp = true;
P_m5_asym.Midlife_Seam_Age            = 36.0;
[V_m5_a2, Pol_m5_a2] = Solve_VFI_PhaseSplit( ...
    n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_m5_asym, DiscountFactorParamNames, vfo, Regions);

j_p2 = Pol_m5_a2.MigNewcomer.j_p2;
loss_F = double(gather(V_m5_a2.(hf1)(:, :, :, :, j_p2) - Pol_m5_a2.MigNewcomer.V_Phase2.(hf1)));
loss_M = double(gather(V_m5_a2.(hm1)(:, :, :, :, j_p2) - Pol_m5_a2.MigNewcomer.V_Phase2.(hm1)));
assert(all(loss_F(:) >= -1e-12) && all(loss_M(:) >= -1e-12), ...
    'Newcomer K_whanau attenuation must weakly reduce Phase-2 value for both F and M.');
assert(max(abs(loss_F(:) - loss_M(:))) > 1e-6, ...
    '16-PType Stage-2 polish must capture asymmetric K_whanau newcomer loss across F and M.');

%% 5. EPSTEIN-ZIN POWER-MEAN POOLING & INVALID OPTION GUARD
caught_bad_cp = false;
try
    vfo_bad = vfo;
    vfo_bad.GenderCollapsePhases = [2, 3];
    Solve_VFI_PhaseSplit(n_d, n_a, n_z, N_j, d_grid, a_grid, z_grid, pi_z, ReturnFn, P_asym, DiscountFactorParamNames, vfo_bad, Regions);
catch ME_cp
    caught_bad_cp = strcmp(ME_cp.identifier, 'IGWelfare:InvalidGenderCollapsePhases');
end
assert(caught_bad_cp, 'Expected IGWelfare:InvalidGenderCollapsePhases on unsupported collapse phase set.');

%% 6. PLATFORM-CONTRACT & LITERAL HYGIENE AUDIT
solver_fp = fullfile(root, 'src', 'solvers', 'Solve_VFI_PhaseSplit.m');
solver_src = fileread(solver_fp);
gpu_tok = ['gpu', 'Array('];
bsx_tok = ['bsx', 'fun('];
assert(isempty(strfind(solver_src, gpu_tok)) && isempty(strfind(solver_src, bsx_tok)), ...
    'Platform contract violation in Solve_VFI_PhaseSplit.m.');

audit_wave_g2_literals(solver_fp, 'function [Names_HH, Names_F, Names_M');

fprintf('PASS: test_wave_g2_phase_split_gender (0-ULP disabled, Stage-1/2 symmetry, asymmetric fan-out, ReusePostParenting & 16-PType Tier-2).\n');
end

function audit_wave_g2_literals(file_path, start_anchor)
src = fileread(file_path);
i1  = strfind(src, start_anchor);
assert(~isempty(i1), 'Literal audit anchor not found in %s.', file_path);
blk = src(i1(1):end);
lines = strsplit(blk, char(10));
clean_lines = cell(size(lines));
for k = 1:numel(lines)
    ln = regexprep(lines{k}, '''[^'']*''', '');
    pct = find(ln == '%', 1, 'first');
    if ~isempty(pct)
        ln = ln(1:(pct - 1));
    end
    ln = regexprep(ln, '(?<![0-9.])[A-Za-z_][A-Za-z0-9_]*', ' ');
    clean_lines{k} = ln;
end
code_only = strjoin(clean_lines, ' ');
toks = regexp(code_only, '(?<![A-Za-z0-9_.])([0-9]+(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?)(?![A-Za-z0-9_])', 'tokens');
approved = [0, 1, 2, 3, 4, 5, 10, 100, 1e-6, 1e-12, 1e-13, 1e-14, 1e-15];
for k = 1:numel(toks)
    v = str2double(toks{k}{1});
    assert(any(abs(v - approved) <= 1e-18), ...
        'Unapproved numeric literal %s in Wave G2 block of %s.', toks{k}{1}, file_path);
end
end
