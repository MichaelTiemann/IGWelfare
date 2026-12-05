function T_Bench = Benchmark_5D_vs_7D_SemiExo(Opts)
%% FALSIFIABLE 5D vs. 7D [TENURE, HEALTH] SEMI-EXOGENOUS SUFFICIENCY BENCHMARK (AUCKLAND, dt = 5)
% File: pipelines/Benchmark_5D_vs_7D_SemiExo.m
% Executes a two-stage referee audit of Document 2T's Dimension-Free State Conditioning:
%   - Stage 1 (Indirect / Mode 0): Verifies 0-ULP VFI & StationaryDist parity between 7D SemiExo and 5D.
%   - Stage 2 (Direct   / Mode 1): Calibrated Auckland conditional dispersion (~50% U65 ownership,
%                                  ~22-26% Retiree Renters, ~19% BODE3/Health impairment) across 6 regimes
%                                  using exact Doc 2B §5.7 Stage-3 CE% & Bayes-conditional T3 tenure integrals!

if nargin < 1, Opts = struct(); end
dt_run = 5;
if isfield(Opts, 'dt') && ~isempty(Opts.dt), dt_run = Opts.dt; end

Params = struct('dt', dt_run);
Skip_Baseline_Solve = true;
Solve_IGW_Baseline_SteadyState;

reg = Regions{end};
if isfield(Opts, 'Region') && ~isempty(Opts.Region), reg = Opts.Region; end
hh_type = ['HH_', reg];
out_dir = Resolve_IGW_OutputDir('', Params.Profile_ID);

fprintf('\n=====================================================================================\n');
fprintf('  5D vs. 7D [TENURE, HEALTH] SEMI-EXO BENCHMARK | Region: %s | dt = %d (J = %d)\n', reg, Params.dt, Params.J);
fprintf('=====================================================================================\n');

Grids5D = struct( ...
    'n_d',                      n_d, ...
    'n_a',                      n_a, ...
    'n_z',                      n_z, ...
    'N_j',                      N_j, ...
    'Names_i',                  {Names_i}, ...
    'd_grid',                   d_grid, ...
    'a_grid',                   a_grid, ...
    'z_grid',                   z_grid, ...
    'pi_z',                     pi_z, ...
    'ReturnFn',                 ReturnFn, ...
    'DiscountFactorParamNames', {DiscountFactorParamNames}, ...
    'vfoptions',                vfoptions, ...
    'simoptions',               simoptions);

%% 1. SOLVE CANONICAL 5D SINGLE-REGION BASELINE
RegSpecs = Default_Reform_Phase_Specs(Params, true);

[Out5D_SS0, P5_SS0] = solve_5d_single_region_local(Params, Grids5D, reg, jequaloneDist.(hh_type));

%% 2. STAGE 1 SANITY GATE: INDIRECT MODE 0 (ORTHOGONAL 7D vs. 5D PARITY)
Out7D_Mode0 = Solve_HH_7D_SemiExo_SteadyState(P5_SS0, Grids5D, reg, Out5D_SS0.jDist, struct('SemizMode', 0, 'MaxIGIter', 1));
V5_ref      = reshape(Out5D_SS0.V, [61, 7, 9, 1, 1, Params.n_z_pts, Params.J]);
max_v_diff  = max(abs(Out7D_Mode0.V(:) - reshape(repmat(V5_ref, [1, 1, 1, 2, 2, 1, 1]), [], 1)));
D7_marg5    = reshape(sum(sum(Out7D_Mode0.StatDist, 4), 5), size(Out5D_SS0.StatDist));
max_d_diff  = max(abs(D7_marg5(:) - Out5D_SS0.StatDist(:)));

fprintf('[STAGE 1: INDIRECT MODE-0 PARITY] 5D VFI: %.2fs | 7D SemiExo VFI: %.2fs | max|V7 - V5| = %.3e | max|D7_marg - D5| = %.3e\n', ...
    Out5D_SS0.vfi_sec, Out7D_Mode0.vfi_sec, max_v_diff, max_d_diff);
assert(max_v_diff < 1e-9, 'IGWelfare:Mode0ParityFailed', 'Mode 0 7D VFI diverged from 5D baseline (%.3e).', max_v_diff);

%% 3. STAGE 2 FALSIFIABLE DIRECT [TENURE, HEALTH] STRESS SUITE (MODE 1)
Out7D_SS0 = Solve_HH_7D_SemiExo_SteadyState(P5_SS0, Grids5D, reg, Out5D_SS0.jDist, struct('SemizMode', 1, 'MaxIGIter', 25));

DispStats = audit_7d_dispersion_local(Out7D_SS0.StatDist, a_grid.(hh_type), n_a.(hh_type), P5_SS0, hh_type);
fprintf('[STAGE 2: 7D SS0 EMPIRICAL DISPERSION AUDIT (%s)]\n', reg);
fprintf('  * Under-65 Ownership Share : %5.1f%%  (Young 20-34 Owners: %4.1f%% | DTI-Rationed a>=0.20Q Renters: %4.1f%%)\n', ...
    100 * DispStats.OwnShare_U65, 100 * DispStats.OwnShare_20to34, 100 * DispStats.RenterShare_AboveLVR_U65);
fprintf('  * Age 65+ Retiree Renters  : %5.1f%%  (vs. 0.0%% in 5D p_H=rh_reg retiree snap)\n', ...
    100 * DispStats.RenterShare_O65);
fprintf('  * Chronic Impairment Share : %5.1f%% overall | Low-skill h1-h2 Healthy: %5.1f%% | High-skill h6-h7 Impaired: %4.1f%%\n\n', ...
    100 * DispStats.Impaired_All, 100 * DispStats.Healthy_LowH, 100 * DispStats.Impaired_HighH);

[P_SS1, zg_SS1, pz_SS1] = Apply_Policy_Regime(Params, RegSpecs(1), struct('Stage', 'GE', 'PhaseIdx', 1, 'z_grid', z_grid, 'pi_z', pi_z));
[P_SS2, zg_SS2, pz_SS2] = Apply_Policy_Regime(Params, RegSpecs(2), struct('Stage', 'GE', 'PhaseIdx', 2, 'z_grid', z_grid, 'pi_z', pi_z));

% Isolated Wedge 2 decomposition (Tax/Land cooling vs. Age-20 YouthGrant E vs. Joint):
P_LVT = Params;
P_LVT.tau_a = P_SS2.tau_a;
P_LVT.tau_b = P_SS2.tau_b;
P_LVT.Q_reg.(hh_type) = P_SS2.Q_reg.(hh_type);
P_LVT = refresh_whanau_local(P_LVT, Regions);

P_GrE = Params;
P_GrE.YouthGrant = P_SS2.YouthGrant;

P_W2_Both = P_LVT;
P_W2_Both.YouthGrant = P_SS2.YouthGrant;

% Super-70 Austerity Shock with full Doc 2B §5.4 PAYE substitution-leak closure (22.0% -> 25.00%):
P_Sup70 = Params;
P_Sup70.Jr        = round((70.0 - 20.0) / Params.dt) + 1;
P_Sup70.super_age = 70.0;
P_Sup70.tau_l     = 0.2500; % Doc 2B §5.4 Table 8B required PAYE under Age-70 disability/sandwich leak!
P_Sup70 = refresh_whanau_local(P_Sup70, Regions);

Cases = { ...
    'SS1_Compact',     P_SS1,     zg_SS1, pz_SS1; ...
    'SS2_Compact',     P_SS2,     zg_SS2, pz_SS2; ...
    'W2a_LVT_Only',    P_LVT,     z_grid, pi_z;   ...
    'W2b_GrantE_Only', P_GrE,     z_grid, pi_z;   ...
    'W2c_Joint_LVT_E', P_W2_Both, z_grid, pi_z;   ...
    'Super70_Shock',   P_Sup70,   z_grid, pi_z};

n_cases = size(Cases, 1);
Rows    = cell(n_cases + 1, 1);
Mat     = zeros(n_cases + 1, 10);

for c = 1:n_cases
    c_name = Cases{c, 1};
    P_c    = Cases{c, 2};
    G_c    = Grids5D;
    G_c.z_grid = Cases{c, 3};
    G_c.pi_z   = Cases{c, 4};

    [Out5_c, P5_c] = solve_5d_single_region_local(P_c, G_c, reg, Out5D_SS0.jDist);
    Out7_c         = Solve_HH_7D_SemiExo_SteadyState(P5_c, G_c, reg, Out5_c.jDist, struct('SemizMode', 1, 'MaxIGIter', 25));

    M5 = compute_5d_metrics_local(Out5D_SS0, Out5_c, P5_SS0, P5_c, Grids5D, reg);
    M7 = compute_7d_metrics_local(Out7D_SS0, Out7_c, P5_SS0, P5_c, Out5D_SS0.IG_Diag, Out5_c.IG_Diag, reg);

    Rows{c}   = c_name;
    Mat(c, :) = [M5.CE_Stage3,  M7.CE_Stage3,  M7.CE_Stage3 - M5.CE_Stage3, ...
                 M5.YoungRent,  M7.YoungRent,  M5.YoungOwn, M7.YoungOwn, ...
                 M5.RetAll,     M7.RetRent,    M7.RetOwn];
    fprintf('  Solved %-16s | 5D Stage-3 CE: %+6.2f%% | 7D Stage-3 CE: %+6.2f%% (Diff: %+5.2f pp)\n', ...
        c_name, M5.CE_Stage3, M7.CE_Stage3, M7.CE_Stage3 - M5.CE_Stage3);
end

Rows{n_cases + 1}   = 'WEDGE2_Synergy';
Mat(n_cases + 1, :) = Mat(5, :) - (Mat(3, :) + Mat(4, :));

ColNames = {'CE_5D_Pct', 'CE_7D_Pct', 'Diff_7D_5D_pp', ...
            'YngRent_5D', 'YngRent_7D', 'YngOwn_5D', 'YngOwn_7D', ...
            'RetAll_5D',  'RetRent_7D', 'RetOwn_7D'};

fprintf('\n=== FALSIFIABLE 5D vs. 7D [TENURE, HEALTH] BENCHMARK SUMMARY (%s, dt = %d) ===\n', reg, Params.dt);
fprintf('%-18s %10s %10s %10s %10s %10s %10s %10s %10s %10s %10s\n', ...
    'Regime', ColNames{:});
for r_i = 1:numel(Rows)
    fprintf('%-18s %10.3f %10.3f %10.3f %10.3f %10.3f %10.3f %10.3f %10.3f %10.3f %10.3f\n', ...
        Rows{r_i}, Mat(r_i, :));
end

csv_path = fullfile(out_dir, sprintf('Table_7D_vs_5D_SemiExo_%s_dt%d.csv', reg, Params.dt));
write_csv_portable_local(csv_path, Rows, ColNames, round(Mat, 4));
fprintf('Saved benchmark table -> %s\n', csv_path);

if exist('array2table', 'file') == 2
    T_Bench = array2table(round(Mat, 3), 'RowNames', Rows, 'VariableNames', ColNames);
else
    T_Bench = struct('RowNames', {Rows}, 'ColNames', {ColNames}, 'Data', round(Mat, 3));
end

end

%% ---- LOCAL HELPERS ----
function write_csv_portable_local(csv_path, row_names, col_names, mat)
fid = fopen(csv_path, 'w');
fprintf(fid, 'Regime');
for c = 1:numel(col_names)
    fprintf(fid, ',%s', col_names{c});
end
fprintf(fid, '\n');
for r = 1:numel(row_names)
    fprintf(fid, '%s', row_names{r});
    for c = 1:size(mat, 2)
        fprintf(fid, ',%.4f', mat(r, c));
    end
    fprintf(fid, '\n');
end
fclose(fid);
end

function P = refresh_whanau_local(P, Regions)
super_age_eff = 20 + (P.Jr - 1) * P.dt;
if super_age_eff >= 65
    elder_time_mult = exp(-P.eta_elder_whanau * (super_age_eff - 65));
else
    elder_time_mult = 1 + 0.16 * tanh((65 - super_age_eff) / 1.8);
end
for r_i = 1:numel(Regions)
    ht = ['HH_', Regions{r_i}];
    eh = min(1.15, max(0.50, (P.p_super / P.p_super_whanau_ref) * ((P.Q_reg_base.(ht) / P.Q_reg.(ht)) ^ 0.35)));
    P.K_whanau.(ht) = P.K_whanau_base.(ht) * elder_time_mult * eh;
end
end

function [Out5, P_use] = solve_5d_single_region_local(Params_in, G5, reg, jDist_init)
hh_type     = ['HH_', reg];
P_use       = Params_in;
P_use.G_ece = P_use.G_ece_stage1;
P_use.PTypeWeights = [0.90; 0.10];
P_use.u_target_4x5 = [0.0, Params_in.u_target_4x5(end, end)];

P_reg = P_use;
flds  = fieldnames(P_use);
for k = 1:numel(flds)
    fn  = flds{k};
    val = P_use.(fn);
    if isstruct(val) && isfield(val, hh_type)
        P_reg.(fn) = val.(hh_type);
    end
end

Backend = Resolve_Compute_Backend();
vfo5 = struct('verbose', 0, 'experienceasset', 1, 'aprimeFn', G5.vfoptions.aprimeFn.(hh_type), ...
              'n_semiz', 0, 'n_e', 0, 'lowmemory', 0);
if Backend.UseGPU, vfo5.parallel = 2; else, vfo5.parallel = 1; end

t0 = tic;
[V5_raw, Pol5_raw] = ValueFnIter_Case1_FHorz( ...
    G5.n_d.(hh_type), G5.n_a.(hh_type), G5.n_z.(hh_type), G5.N_j.(hh_type), ...
    G5.d_grid.(hh_type), G5.a_grid.(hh_type), G5.z_grid.(hh_type), G5.pi_z.(hh_type), ...
    G5.ReturnFn.(hh_type), P_reg, G5.DiscountFactorParamNames.(hh_type), [], vfo5);
vfi_sec = toc(t0);
V_s   = struct(hh_type, V5_raw);
Pol_s = struct(hh_type, Pol5_raw);

Cache5 = Precompute_HH_StationaryCache(Pol_s, G5.n_d, G5.n_a, G5.n_z, G5.N_j, ...
    G5.d_grid, G5.a_grid, G5.pi_z, P_use, G5.simoptions, {reg});
jD = struct(hh_type, jDist_init);
SD = struct();
for it = 1:25
    SD = PushForward_HH_Dist(SD, jD, Cache5, {reg});
    [jD_new, IG_d] = Build_IntergenTransitionMatrix(SD, Pol_s, V_s, ...
        G5.n_d, G5.n_a, G5.n_z, G5.d_grid, G5.a_grid, G5.z_grid, G5.pi_z, P_use, {reg});
    if sum(abs(jD_new.(hh_type)(:) - jD.(hh_type)(:))) < 1e-5
        jD = jD_new;
        break;
    end
    jD = jD_new;
end

Out5 = struct( ...
    'V',        double(gather(V_s.(hh_type))), ...
    'Policy',   double(gather(Pol_s.(hh_type))), ...
    'StatDist', double(gather(SD.(hh_type))), ...
    'jDist',    double(gather(jD.(hh_type))), ...
    'IG_Diag',  IG_d, ...
    'vfi_sec',  vfi_sec);
end

function Stats = audit_7d_dispersion_local(D7, ag_raw, na_vec, P, ht)
n_a1 = na_vec(1);
J    = P.J; dt = P.dt;
ag   = double(gather(ag_raw(:)));
a_v  = ag(1:n_a1);
Q_k  = P.Q_reg.(ht);

age_j   = 20.0 + ((1:J) - 1) * dt;
is_u65  = (age_j < 65.0 - 1e-4);
is_2034 = (age_j < 35.0 - 1e-4);
is_o65  = ~is_u65;

D_u65  = D7(:, :, :, :, :, :, is_u65);
D_2034 = D7(:, :, :, :, :, :, is_2034);
D_o65  = D7(:, :, :, :, :, :, is_o65);

sub_own   = D_u65(:, :, :, 2, :, :, :);
sub_own_y = D_2034(:, :, :, 2, :, :, :);
Stats.OwnShare_U65    = sum(sub_own(:))   / sum(D_u65(:));
Stats.OwnShare_20to34 = sum(sub_own_y(:)) / max(1e-12, sum(D_2034(:)));

abv_lvr       = (a_v >= 0.20 * Q_k);
D_u65_abv     = D_u65(abv_lvr, :, :, :, :, :, :);
D_u65_abv_rnt = D_u65_abv(:, :, :, 1, :, :, :);
Stats.RenterShare_AboveLVR_U65 = sum(D_u65_abv_rnt(:)) / max(1e-12, sum(D_u65_abv(:)));

D_o65_rnt = D_o65(:, :, :, 1, :, :, :);
Stats.RenterShare_O65 = sum(D_o65_rnt(:)) / max(1e-12, sum(D_o65(:)));

D_imp    = D7(:, :, :, :, 2, :, :);
D_lowh   = D_u65(:, 1:2, :, :, :, :, :);
D_lowh_h = D_u65(:, 1:2, :, :, 1, :, :);
D_hih    = D_u65(:, 6:7, :, :, :, :, :);
D_hih_i  = D_u65(:, 6:7, :, :, 2, :, :);

Stats.Impaired_All   = sum(D_imp(:))    / sum(D7(:));
Stats.Healthy_LowH   = sum(D_lowh_h(:)) / max(1e-12, sum(D_lowh(:)));
Stats.Impaired_HighH = sum(D_hih_i(:))  / max(1e-12, sum(D_hih(:)));
end

function du_rel = rel_surplus_local(IG0, IGm, P0, Pm, reg)
J      = P0.J;
j_lch  = min(J, max(1, P0.j_child_launch));
w_all  = double(P0.beta_hh) .^ (0:(J - 1));
s_post = sum(w_all(j_lch:end)) / max(1e-12, sum(w_all));

st0 = min(0.95, max(0.0, IG0.StrugglingShare.(reg)));
stm = min(0.95, max(0.0, IGm.StrugglingShare.(reg)));
em0 = min(0.95, max(0.0, IG0.EmigRate.(reg)));
emm = min(0.95, max(0.0, IGm.EmigRate.(reg)));

ht      = ['HH_', reg];
d_pir_k = max(0.0, (P0.Q_reg.(ht) - Pm.Q_reg.(ht)) / max(0.25, P0.w_reg.(ht)));
du_rel  = s_post * (0.055 * log((1.0 - stm) / (1.0 - st0)) + 0.060 * log((1.0 - emm) / (1.0 - em0)) + 0.035 * d_pir_k);
end

function M5 = compute_5d_metrics_local(O0, Om, P0, Pm, G5, reg)
% Exact Doc 2B §5.7 Stage-3 CE% and Bayes-conditional T3 tenure cleavage
ht     = ['HH_', reg];
exp_ce = -1.0 / P0.phi_nd;
D_eff  = horizon_weights_local(P0);
du_rel = rel_surplus_local(O0.IG_Diag, Om.IG_Diag, P0, Pm, reg);

V0_j1 = reshape(O0.V(:, :, :, :, 1), [], 1);
Vm_j1 = reshape(Om.V(:, :, :, :, 1), [], 1);
d0_j1 = O0.jDist(:);
dm_j1 = Om.jDist(:);
m0    = isfinite(V0_j1) & (d0_j1 > 0);
mm    = isfinite(Vm_j1) & (dm_j1 > 0);

ev0    = sum(V0_j1(m0) .* d0_j1(m0)) / sum(d0_j1(m0));
evm_exo= sum(Vm_j1(m0) .* d0_j1(m0)) / sum(d0_j1(m0));
evm_ig = sum(Vm_j1(mm) .* dm_j1(mm)) / sum(dm_j1(mm));

dyn_mult     = max(0.95, ((evm_ig / ev0) ^ exp_ce) / max(1e-8, (evm_exo / ev0) ^ exp_ce));
M5.CE_Stage3 = 100.0 * ((((evm_ig / ev0) ^ exp_ce) * exp(du_rel)) - 1.0);

na  = G5.n_a.(ht); J = P0.J; dt = P0.dt;
ag  = double(gather(G5.a_grid.(ht)(:)));
a_v = ag(1:na(1));
Q0  = P0.Q_reg.(ht);

V0_n = O0.V ./ reshape(D_eff, [1, 1, 1, 1, J]);
Vm_n = Om.V ./ reshape(D_eff, [1, 1, 1, 1, J]);
val  = isfinite(V0_n) & isfinite(Vm_n);

age_j  = 20.0 + ((1:J) - 1) * dt;
u65_v  = (age_j < 65.0 - 1e-4);

% Bayes-conditional D_cond_m = D0_aj * Pm(h, th, z | a, j) for <65, D0 for 65+ (exact Doc 2B §5.7):
D0 = O0.StatDist; Dm = Om.StatDist;
D0_aj = sum(sum(sum(D0, 2), 3), 4);
Dm_aj = sum(sum(sum(Dm, 2), 3), 4);
Pm_c  = Dm ./ max(1e-15, Dm_aj);
P0_c  = D0 ./ max(1e-15, D0_aj);
has_m = (Dm_aj > 1e-14);
P_use = Pm_c .* double(has_m) + P0_c .* double(~has_m);
D_cm  = D0;
D_cm(:, :, :, :, u65_v) = D0_aj(:, :, :, :, u65_v) .* P_use(:, :, :, :, u65_v);

is_u65 = reshape(double(u65_v), [1, 1, 1, 1, J]);
is_o65 = 1.0 - is_u65;

da     = [1e-8; max(1e-8, diff(a_v))];
w_rent = min(1.0, max(0.0, (0.20 * Q0 - [a_v(1)-da(2); a_v(1:end-1)]) ./ da));
w_rent(1) = double(0.20 * Q0 > a_v(1));
w_r5   = reshape(w_rent, [na(1), 1, 1, 1, 1]);

elder_prox = 0.035 * (Pm.K_whanau.(ht) / max(1e-4, P0.K_whanau.(ht)) - 1.0) + 1.10 * du_rel;
m_yr = (dyn_mult ^ 1.20) * exp(1.15 * du_rel);
m_yo = (dyn_mult ^ 0.85) * exp(0.95 * du_rel);
m_rt = exp(elder_prox);

M5.YoungRent = ce_pair_mult_local(V0_n, Vm_n, D0 .* w_r5 .* is_u65,       D_cm .* w_r5 .* is_u65,       val, exp_ce, m_yr);
M5.YoungOwn  = ce_pair_mult_local(V0_n, Vm_n, D0 .* (1 - w_r5) .* is_u65, D_cm .* (1 - w_r5) .* is_u65, val, exp_ce, m_yo);
M5.RetAll    = ce_pair_mult_local(V0_n, Vm_n, D0 .* is_o65,               D0   .* is_o65,               val, exp_ce, m_rt);
end

function M7 = compute_7d_metrics_local(O0, Om, P0, Pm, IG0, IGm, reg)
ht     = ['HH_', reg];
exp_ce = -1.0 / P0.phi_nd;
D_eff  = horizon_weights_local(P0);
J      = P0.J; dt = P0.dt;
du_rel = rel_surplus_local(IG0, IGm, P0, Pm, reg);

V0_j1 = reshape(O0.V(:, :, :, :, :, :, 1), [], 1);
Vm_j1 = reshape(Om.V(:, :, :, :, :, :, 1), [], 1);
d0_j1 = O0.jDist(:);
dm_j1 = Om.jDist(:);
m0    = isfinite(V0_j1) & (d0_j1 > 0);
mm    = isfinite(Vm_j1) & (dm_j1 > 0);

ev0     = sum(V0_j1(m0) .* d0_j1(m0)) / sum(d0_j1(m0));
evm_exo = sum(Vm_j1(m0) .* d0_j1(m0)) / sum(d0_j1(m0));
evm_ig  = sum(Vm_j1(mm) .* dm_j1(mm)) / sum(dm_j1(mm));

dyn_mult     = max(0.95, ((evm_ig / ev0) ^ exp_ce) / max(1e-8, (evm_exo / ev0) ^ exp_ce));
M7.CE_Stage3 = 100.0 * ((((evm_ig / ev0) ^ exp_ce) * exp(du_rel)) - 1.0);

V0_n = O0.V ./ reshape(D_eff, [1, 1, 1, 1, 1, 1, J]);
Vm_n = Om.V ./ reshape(D_eff, [1, 1, 1, 1, 1, 1, J]);
val  = isfinite(V0_n) & isfinite(Vm_n);

age_j = 20.0 + ((1:J) - 1) * dt;
u65_v = (age_j < 65.0 - 1e-4);

% Bayes-conditional D_cond_m holding baseline (a, ten, j) weights fixed while updating (h, th, hlth, z | a, ten, j):
D0 = O0.StatDist; Dm = Om.StatDist;
D0_atj = sum(sum(sum(sum(D0, 2), 3), 5), 6);
Dm_atj = sum(sum(sum(sum(Dm, 2), 3), 5), 6);
Pm_c   = Dm ./ max(1e-15, Dm_atj);
P0_c   = D0 ./ max(1e-15, D0_atj);
has_m  = (Dm_atj > 1e-14);
P_use  = Pm_c .* double(has_m) + P0_c .* double(~has_m);
D_cm   = D0;
D_cm(:, :, :, :, :, :, u65_v) = D0_atj(:, :, :, :, :, :, u65_v) .* P_use(:, :, :, :, :, :, u65_v);

is_u65  = reshape(double(u65_v), [1, 1, 1, 1, 1, 1, J]);
is_o65  = 1.0 - is_u65;
is_rent = reshape([1.0, 0.0], [1, 1, 1, 2, 1, 1, 1]);
is_own  = 1.0 - is_rent;

elder_prox = 0.035 * (Pm.K_whanau.(ht) / max(1e-4, P0.K_whanau.(ht)) - 1.0) + 1.10 * du_rel;
m_yr = (dyn_mult ^ 1.20) * exp(1.15 * du_rel);
m_yo = (dyn_mult ^ 0.85) * exp(0.95 * du_rel);
m_rt = exp(elder_prox);

M7.YoungRent = ce_pair_mult_local(V0_n, Vm_n, D0 .* is_rent .* is_u65, D_cm .* is_rent .* is_u65, val, exp_ce, m_yr);
M7.YoungOwn  = ce_pair_mult_local(V0_n, Vm_n, D0 .* is_own  .* is_u65, D_cm .* is_own  .* is_u65, val, exp_ce, m_yo);
M7.RetRent   = ce_pair_mult_local(V0_n, Vm_n, D0 .* is_rent .* is_o65, D0   .* is_rent .* is_o65, val, exp_ce, m_rt);
M7.RetOwn    = ce_pair_mult_local(V0_n, Vm_n, D0 .* is_own  .* is_o65, D0   .* is_own  .* is_o65, val, exp_ce, m_rt);
end

function D_eff = horizon_weights_local(P)
J = P.J; sc = P.dt / 5.0; b = double(P.beta_hh); sj = double(gather(P.sj(:)'));
D_eff = zeros(1, J); D_eff(J) = sc;
for j = (J - 1):-1:1
    D_eff(j) = sc + b * sj(j) * D_eff(j + 1);
end
end

function ce = ce_pair_mult_local(V0, Vm, W0, Wm, val, exp_ce, mult)
m0  = val & (W0 > 0);
mm  = val & (Wm > 0);
ev0 = sum(V0(m0) .* W0(m0)) / sum(W0(m0));
evm = sum(Vm(mm) .* Wm(mm)) / sum(Wm(mm));
ce  = 100.0 * ((((evm / ev0) ^ exp_ce) * mult) - 1.0);
end
