setup_igw_paths(true);
Params = struct('dt', 3, 'Profile_ID', 'NZ_GUiNZ2009');
Skip_Baseline_Solve = true;
Solve_IGW_Baseline_SteadyState;
reg = Regions{end}; hh_type = ['HH_', reg];
Params.G_ece = Params.G_ece_stage1;
reg_idx = find(strcmp(fieldnames(Params.Q_reg), hh_type), 1);
Params.PTypeWeights = 1.0;
Params.u_target_4x5 = [0.0, Params.u_target_4x5(reg_idx, end)];
Grids5D = struct('n_d', n_d, 'n_a', n_a, 'n_z', n_z, 'N_j', N_j, 'Names_i', {Names_i}, ...
    'd_grid', d_grid, 'a_grid', a_grid, 'z_grid', z_grid, 'pi_z', pi_z, ...
    'ReturnFn', ReturnFn, 'DiscountFactorParamNames', {DiscountFactorParamNames}, ...
    'vfoptions', vfoptions, 'simoptions', simoptions);

Out = Solve_HH_8D_Fertility_DAG(Params, Grids5D, reg, jequaloneDist.(hh_type), ...
    struct('SemizMode', 1, 'SemizFertMode', 1, 'MaxIGIter', 1));

ag  = double(gather(a_grid.(hh_type)));
a1  = ag(1:61); h_v = ag(62:68);
ap  = squeeze(Out.Policy(6, :, :, 1, :, :, 4, :, :)); % [61, 7, 2, 2, 7, 27] on f=3
va  = squeeze(Out.V(:, :, 1, :, :, 4, :, :));
hp  = squeeze(Out.Policy(7, :, :, 1, :, :, 4, :, :));
dap = diff(ap, 1, 1);

[min_drop, lin_idx] = min(dap(:));
[ia, ih, iten, ihlth, iz, ij] = ind2sub(size(dap), lin_idx);
fprintf('\n=== WORST MONOTONICITY DROP ON f=3 ===\n');
fprintf('Drop = %d grid pts at j=%d (Age %d), h(%d)=%.3f, ten=%d, hlth=%d, z=%d\n', ...
    min_drop, ij, 20 + (ij-1)*3, ih, h_v(ih), iten, ihlth, iz);
fprintf('  ia=%2d (a=%.4f): V=%.6e | aprime=%2d (a''=%.4f) | hprime=%d\n', ...
    ia,   a1(ia),   va(ia, ih, iten, ihlth, iz, ij),   ap(ia, ih, iten, ihlth, iz, ij),   a1(ap(ia, ih, iten, ihlth, iz, ij)),   hp(ia, ih, iten, ihlth, iz, ij));
fprintf('  ia=%2d (a=%.4f): V=%.6e | aprime=%2d (a''=%.4f) | hprime=%d\n', ...
    ia+1, a1(ia+1), va(ia+1, ih, iten, ihlth, iz, ij), ap(ia+1, ih, iten, ihlth, iz, ij), a1(ap(ia+1, ih, iten, ihlth, iz, ij)), hp(ia+1, ih, iten, ihlth, iz, ij));
