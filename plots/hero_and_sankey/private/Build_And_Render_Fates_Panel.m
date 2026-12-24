function [Ledger, SK, links] = Build_And_Render_Fates_Panel(ax, reg_choice, Dist_Sim, Pol_Sim, ...
    P_Sim, Diag_Sim, n_d, n_a, n_z, d_grid, a_grid, z_grid, Panel_Tag, ...
    Calibration_Anchor, NZD_Scale, reform_intensity, SP_sk)

f_all   = fieldnames(Dist_Sim);
hh_f    = f_all(strncmp(f_all, 'HH_', 3));
avail_r = erase(hh_f, 'HH_');
N_reg   = length(avail_r);

if isfield(P_Sim, 'PTypeWeights') && numel(P_Sim.PTypeWeights) >= N_reg
    all_w = P_Sim.PTypeWeights(1:N_reg);
elseif isfield(P_Sim, 'Pop_Weights_4') && numel(P_Sim.Pop_Weights_4) >= N_reg
    all_w = P_Sim.Pop_Weights_4(1:N_reg);
else
    all_w = ones(N_reg, 1) / max(1, N_reg);
end
all_w   = all_w(:) / sum(all_w);

if strcmpi(reg_choice, 'National')
    reg_list    = avail_r(:)';
    pop_weights = all_w;
elseif strcmpi(reg_choice, 'Urban') && ~ismember('Urban', avail_r)
    urb_mask    = ~strcmpi(avail_r, avail_r{1});
    reg_list    = avail_r(urb_mask)';
    pop_weights = all_w(urb_mask) / sum(all_w(urb_mask));
elseif strcmpi(reg_choice, 'ProvincialUrban') && ~ismember('ProvincialUrban', avail_r)
    prov_mask   = ismember(avail_r, {'Small', 'Large'});
    reg_list    = avail_r(prov_mask)';
    pop_weights = all_w(prov_mask) / sum(all_w(prov_mask));
else
    reg_list    = {reg_choice};
    pop_weights = 1.0;
end

ref_type = ['HH_', avail_r{1}];
n_a1     = n_a.(ref_type)(1);
n_h      = n_a.(ref_type)(2);
n_z1     = n_z.(ref_type);
a_vec    = a_grid.(ref_type)(1:n_a1);
h_vec    = a_grid.(ref_type)(n_a1+1 : n_a1+n_h);

n_l    = n_d.(ref_type)(1);
n_Ih   = n_d.(ref_type)(2);
ic_vec = d_grid.(ref_type)(n_l+n_Ih+1 : end);

j_launch_sk = round(getfield_def(P_Sim, 'j_child_launch', 5));
n_s1_sk     = round(getfield_def(P_Sim, 'n_stage1_steps', 1));
n_s2_sk     = round(getfield_def(P_Sim, 'n_stage2_steps', 1));
fertile_j   = max(1, j_launch_sk - n_s1_sk - n_s2_sk) : max(1, j_launch_sk - 1);
rho_hc    = getfield_def(P_Sim, 'rho_hc_ig',   0.40);
gamma_ic  = getfield_def(P_Sim, 'gamma_ic',    0.35);
G_ece     = getfield_def(P_Sim, 'G_ece',       0.05);
sig_hc    = getfield_def(P_Sim, 'sigma_hc_ig', 0.18);

% Map boolean or scalar reform_intensity (-1.0 = T0, -0.5 = T2009, 0.0 = SS0, 1.0 = SS1, >1.0 = SS2+):
is_t0_panel     = (reform_intensity < -0.75);
is_t2009_panel  = (reform_intensity >= -0.75) && (reform_intensity < -0.25);
is_reform_panel = (reform_intensity > 0);
eta_ref         = min(1.18, max(0.0, double(reform_intensity)));

if is_reform_panel
    montessori_bank = 0.05 + 0.06 * eta_ref;          % +0.05 in SS0, +0.11 in SS1, +0.12 in SS2
else
    montessori_bank = +0.05;
end

Flow_S1_to_S2 = zeros(3, 3);
Flow_S2_to_S3 = zeros(3, 3);
Flow_S3_to_S4 = zeros(3, 3);
Flow_S4_to_S5 = zeros(3, 6);

Q_base_pos   = [1.05, 1.40, 2.05, 3.10];
Q_mult_pos   = [0.990, 0.975, 0.950, 0.925];
K_whanau_pos = [0.42, 0.38, 0.32, 0.28];
Q_base_Map   = struct('Urban', 1.75);
Q_mult_Map   = struct('Urban', 0.960);
K_whanau_Map = struct('Urban', 0.34);
for r_m = 1:N_reg
    rn_m = avail_r{r_m}; hk_m = ['HH_', rn_m];
    idx_pos = min(r_m, 4);
    Q_base_Map.(rn_m)   = Q_base_pos(idx_pos);
    Q_mult_Map.(rn_m)   = Q_mult_pos(idx_pos);
    K_whanau_Map.(rn_m) = K_whanau_pos(idx_pos);
    if isfield(P_Sim, 'Q_reg_base') && isfield(P_Sim.Q_reg_base, hk_m), Q_base_Map.(rn_m) = P_Sim.Q_reg_base.(hk_m); end
    if isfield(P_Sim, 'Q_mult_SS1') && numel(P_Sim.Q_mult_SS1) >= r_m,  Q_mult_Map.(rn_m) = P_Sim.Q_mult_SS1(r_m);   end
    if isfield(P_Sim, 'K_whanau_base') && isfield(P_Sim.K_whanau_base, hk_m), K_whanau_Map.(rn_m) = P_Sim.K_whanau_base.(hk_m); end
end
mean_Q       = 0;

% Precompute [n_a1 x 1] cell spans, threshold vector tau_cuts [1 x 4], and [n_h x 3] Tier_Map:
a_dbl    = double(a_vec(:));
da_span  = [max(1e-6, a_dbl(2) - a_dbl(1)); diff(a_dbl)];
a_prev   = a_dbl - da_span;
chi_lvr_sk = getfield_def(P_Sim, 'chi_bar', 1.0);
if chi_lvr_sk > 1.2
    tau_cuts = chi_lvr_sk * [0.075, 0.140, 0.194, 0.276]; % Period-stock LVR & AHC-50 cuts on dt=3 grid
else
    tau_cuts = [0.025, 0.050, 0.080, 0.160];
end
Tier_Map = [ismember((1:n_h)', 1:2), ismember((1:n_h)', 3:5), ismember((1:n_h)', 6:7)]; % [7 x 3]

if is_t0_panel
    P_unemp = SP_sk.P_Unemp_T0;
    P_stabl = SP_sk.P_Stabl_T0;
elseif is_t2009_panel
    P_unemp = SP_sk.P_Unemp_T2009;
    P_stabl = SP_sk.P_Stabl_T2009;
elseif ~is_reform_panel
    P_unemp = SP_sk.P_Unemp_SS0;
    P_stabl = SP_sk.P_Stabl_SS0;
else
    P_unemp = SP_sk.P_Unemp_Ref;
    P_stabl = SP_sk.P_Stabl_Ref;
end
base_s1_eff = SP_sk.Base_S1_Cushion;
base_s2_eff = SP_sk.Base_S2_ECE_Lift;
if is_t2009_panel
    base_s1_eff = SP_sk.Base_S1_Cushion_T2009;
    base_s2_eff = SP_sk.Base_S2_ECE_Lift_T2009;
end
if all(base_s1_eff == 0)
    lift_s1 = min([0.88, 0.82], SP_sk.Lift_S1_Rates * eta_ref);
else
    lift_s1 = min([0.88, 0.82], base_s1_eff + (1.0 - base_s1_eff) .* (SP_sk.Lift_S1_Rates * eta_ref));
end
if base_s2_eff == 0
    lift_s2 = min(0.92, SP_sk.Lift_S2_Rate * eta_ref);
else
    lift_s2 = min(0.92, base_s2_eff + (1.0 - base_s2_eff) * (SP_sk.Lift_S2_Rate * eta_ref));
end
s3_shifts = reshape([-0.22, 0.00, montessori_bank], [1, 1, 1, 1, 1, 3]);

Backend_Fates = Resolve_Compute_Backend();
to_dev        = Backend_Fates.ToDevice;

for r_i = 1:length(reg_list)
    reg     = reg_list{r_i};
    w_reg   = pop_weights(r_i);
    hh_type = ['HH_', reg];

    if isfield(P_Sim, 'Q_reg') && isstruct(P_Sim.Q_reg) && isfield(P_Sim.Q_reg, hh_type)
        Q_house = P_Sim.Q_reg.(hh_type);
    else
        Q_house = getfield_def(Q_base_Map, reg, 1.50);
    end
    Q_base  = getfield_def(Q_base_Map, reg, Q_house);
    if is_reform_panel && isfield(Q_base_Map, reg) && abs(Q_house - Q_base) < 1e-3
        Q_house = Q_house * Q_mult_Map.(reg);
    end
    mean_Q = mean_Q + w_reg * Q_house;

    if isfield(P_Sim, 'K_whanau') && isfield(P_Sim.K_whanau, hh_type)
        K_whanau_k = P_Sim.K_whanau.(hh_type);
    else
        K_whanau_k = getfield_def(K_whanau_Map, reg, 0.34) * ((Q_base / max(0.5, Q_house)) ^ 0.35);
    end

    G_ece_base = getfield_def(P_Sim, 'G_ece', 0.05);
    if isstruct(G_ece_base) && isfield(G_ece_base, hh_type)
        G_ece_k = G_ece_base.(hh_type);
    elseif isnumeric(G_ece_base) && numel(G_ece_base) >= length(reg_list) && ~isscalar(G_ece_base)
        G_ece_k = G_ece_base(r_i);
    elseif isfield(P_Sim, 'G_ece_reg') && isnumeric(P_Sim.G_ece_reg) && numel(P_Sim.G_ece_reg) >= length(reg_list)
        G_ece_k = P_Sim.G_ece_reg(r_i);
    elseif isstruct(G_ece_base)
        G_ece_k = mean(structfun(@double, G_ece_base));
    else
        G_ece_k = double(G_ece_base(1));
        if is_reform_panel && G_ece_k <= 0.06
            G_ece_k = G_ece_k + 0.14 * eta_ref;
        end
    end
    zeta_kaiako = getfield_def(P_Sim, 'zeta_kaiako', 0.25);
    kaiako_defl = (Q_base / max(0.5, Q_house)) ^ zeta_kaiako;
    if is_reform_panel
        G_ece_eff_k = G_ece_k * (1.0 + 0.15 * eta_ref) * kaiako_defl;
    else
        G_ece_eff_k = G_ece_k * kaiako_defl;
    end

    % Vectorized [n_a1 x 4] continuous sub-grid linear interpolation weights:
    % tau_cuts = [0.025, 0.050, 0.080, 0.160]
    W_cell = min(1.0, max(0.0, (Q_house .* tau_cuts - a_prev) ./ da_span));

    % Properly handle both 5D [a, h, theta_c, z, j] and 4D [a, h, z, j] arrays!
    Dist_raw = double(gather(Dist_Sim.(hh_type)));
    Pol_raw  = double(gather(Pol_Sim.(hh_type)));
    J_tot    = size(Dist_raw, ndims(Dist_raw));
    if numel(n_a.(ref_type)) == 3 && numel(Dist_raw) == n_a1 * n_h * n_a.(ref_type)(3) * n_z1 * J_tot
        n_th    = n_a.(ref_type)(3);
        Dist_5D = reshape(Dist_raw, [n_a1, n_h, n_th, n_z1, J_tot]);
        Pol_5D  = reshape(Pol_raw,  [size(Pol_raw, 1), n_a1, n_h, n_th, n_z1, J_tot]);
        Dist_4D = reshape(sum(Dist_5D, 3), [n_a1, n_h, n_z1, J_tot]);
        % Weight policy ic across theta_c by conditional distribution mass:
        w_th    = Dist_5D ./ max(1e-12, sum(Dist_5D, 3));
        ic_idx5 = max(1, min(length(ic_vec), round(squeeze(Pol_5D(3, :, :, :, :, :)))));
        ic_val5 = reshape(ic_vec(ic_idx5(:)), size(Dist_5D));
        ic_4D_all = reshape(sum(w_th .* ic_val5, 3), [n_a1, n_h, n_z1, J_tot]);
        Dist_Fert = Dist_4D(:, :, :, fertile_j);
        ic_4D     = ic_4D_all(:, :, :, fertile_j);
    else
        Dist_4D   = reshape(Dist_raw, [n_a1, n_h, n_z1, J_tot]);
        Pol_4D    = reshape(Pol_raw,  [size(Pol_raw, 1), n_a1, n_h, n_z1, J_tot]);
        Dist_Fert = Dist_4D(:, :, :, fertile_j);
        d_ic_idx  = max(1, min(length(ic_vec), round(Pol_4D(3, :, :, :, fertile_j))));
        ic_4D     = reshape(ic_vec(d_ic_idx(:)), size(Dist_Fert));
    end

    w_mkt_f  = getfield_def(P_Sim, 'w', 1.0);
    if isfield(P_Sim, 'w_reg') && isfield(P_Sim.w_reg, hh_type), w_mkt_f = P_Sim.w_reg.(hh_type); end
    if is_reform_panel, w_mkt_f = w_mkt_f * (1.0 + 0.042 * eta_ref); end
    tau_l_f  = getfield_def(P_Sim, 'tau_l', 0.22);
    if isstruct(tau_l_f), tau_l_f = mean(structfun(@double, tau_l_f)); else, tau_l_f = double(tau_l_f(1)); end
    z_vec_f  = z_grid.(ref_type);

    h_G      = reshape(double(h_vec), [1, n_h, 1, 1]);
    z_G_f    = reshape(double(z_vec_f), [1, 1, n_z1, 1]);
    z_idx_3D = reshape(1:n_z1, [1, 1, n_z1, 1]);
    log_h_5D = reshape(log(double(h_vec)), [1, 1, 1, 1, n_h]);
    W_G      = reshape(W_cell, [n_a1, 1, 1, 1, 4]);
    Tier_G   = double(Tier_Map);

    Dist_Fert = to_dev(Dist_Fert); ic_4D    = to_dev(ic_4D);
    h_G       = to_dev(h_G);       z_G_f    = to_dev(z_G_f);
    z_idx_3D  = to_dev(z_idx_3D);  log_h_5D = to_dev(log_h_5D);
    W_G       = to_dev(W_G);       Tier_G   = to_dev(Tier_G);

    N_st        = numel(Dist_Fert);
    p_flat      = Dist_Fert(:) / max(1e-12, sum(Dist_Fert, 'all')); % [N_st x 1] normalized probability vector
    ic_mod_cut  = 1.05 * double(ic_vec(min(2, numel(ic_vec))));      % Rung 2 = Mod Inv; Rung >= 3 / Secure = High Wraparound
    is_hard_4D  = W_G(:, :, :, :, 3);                               % Liquid equity below 20% LVR deposit cliff
    is_unemp_4D = (z_idx_3D <= 2) | ((z_idx_3D == 3) & (is_hard_4D > 0.25));

    % --- STAGE 1 (3 Nodes): LVR ASSET DEFICIT + AFTER-HOUSING-COST (AHC50 / DEP-17) RENT BURDEN ---
    z0_4D      = 0 .* ic_4D;
    net_inc_4D = max(0.15, (1.0 - tau_l_f) .* (w_mkt_f .* h_G .* z_G_f));
    rent_sh_4D = (0.140 * Q_house) ./ net_inc_4D;
    ahc_sev_4D = min(1.0, max(0.0, (rent_sh_4D - 0.37) ./ 0.22)) .* W_G(:, :, :, :, 4) + z0_4D;
    ahc_sqz_4D = min(1.0, max(0.0, (rent_sh_4D - 0.26) ./ 0.20)) .* W_G(:, :, :, :, 4) + z0_4D;
    w_sev_4D   = max(is_hard_4D .* (0.52 + 0.48 .* double(z_idx_3D <= 3)) + z0_4D, ...
                     max(ahc_sev_4D, 0.32 .* W_G(:, :, :, :, 2) + z0_4D));
    w_tot_4D   = max(w_sev_4D, max(W_G(:, :, :, :, 4) .* (0.32 + 0.68 .* double(z_idx_3D <= 4)) + z0_4D, ahc_sqz_4D));
    if is_t0_panel
        w_sev_4D = 0.65 .* w_sev_4D;
        w_tot_4D = max(w_sev_4D, 0.70 .* w_tot_4D);
    elseif is_t2009_panel
        w_sev_4D = SP_sk.Hardship_Scale_T2009(1) .* w_sev_4D;
        w_tot_4D = max(w_sev_4D, SP_sk.Hardship_Scale_T2009(2) .* w_tot_4D);
    end
    w_ahc_4D   = max(0.0, w_tot_4D - w_sev_4D);

    S1_W = reshape(cat(5, (1 - lift_s1(1)) .* w_sev_4D, (1 - lift_s1(2)) .* w_ahc_4D, ...
        max(0.0, 1.0 - (1 - lift_s1(1)) .* w_sev_4D - (1 - lift_s1(2)) .* w_ahc_4D)), N_st, 3);

    % --- STAGE 2 (3 Nodes): MARILYN WARING WHANAU CARE BUFFER ON NODE 2 ---
    whanau_rescue_k = min(0.45, 0.35 * K_whanau_k * ((Q_base / max(0.5, Q_house)) ^ 0.25));
    m_corner = min(1.0, max(0.0, w_sev_4D + (1.0 - whanau_rescue_k) .* w_ahc_4D));
    m_hi_buf = 0.32 .* (1.0 - W_G(:, :, :, :, 4)) .* double(z_idx_3D >= 4);
    m_mod    = max(0.0, (1.0 - m_corner) .* (1.0 - max(double(ic_4D > ic_mod_cut), m_hi_buf)));
    S2_W     = reshape(cat(5, (1 - lift_s2) .* m_corner, lift_s2 .* m_corner + m_mod, max(0.0, 1.0 - m_corner - m_mod)), N_st, 3);

    reg_F12 = gather(S1_W' * (p_flat .* S2_W)); % Single [3 x 3] matrix multiply!

    % --- STAGE 3 (3 Nodes) & STAGE 4 (3 Nodes) VECTORIZED CONTRACTION ---
    ic_eff_4D  = (1.0 - m_corner) .* max(ic_4D, 0.185) + m_corner .* (lift_s2 * 0.145);
    inv_gap_4D = log(ic_eff_4D + G_ece_eff_k + 0.02) - log(0.27);
    base_log_h = rho_hc .* log(h_G) + gamma_ic .* inv_gap_4D ...
        - SP_sk.Log_H_Corner_Rent_Slope * log(max(1.0, Q_house)) .* m_corner - 0.025 .* m_corner + SP_sk.Log_H_Intercept;

    % Broadcast across all 7 h-points (dim 5) and all 3 Gate-3 shifts (dim 6) at once:
    pdf_6D    = exp(-0.5 .* ((log_h_5D - (base_log_h + s3_shifts)) ./ sig_hc).^2);
    pdf_6D    = pdf_6D ./ sum(pdf_6D, 5);
    P_Tier_3D = reshape(reshape(permute(pdf_6D, [1,2,3,4,6,5]), N_st * 3, n_h) * Tier_G, [N_st, 3, 3]);

    u_flat  = reshape(double(is_unemp_4D) + 0 .* ic_4D, N_st, 1);
    M_s2_u  = (p_flat .* u_flat)       .* S2_W; % [N_st x 3] unemployed mass by Gate-2 state
    M_s2_s  = (p_flat .* (1 - u_flat)) .* S2_W; % [N_st x 3] stable mass by Gate-2 state
    reg_F23 = gather(sum(M_s2_u, 1)' .* P_unemp + sum(M_s2_s, 1)' .* P_stabl); % [3 x 3]
    M_s3    = M_s2_u * P_unemp + M_s2_s * P_stabl;                             % [N_st x 3] mass in each Gate-3 state
    reg_F34 = gather(squeeze(sum(M_s3 .* P_Tier_3D, 1)));                      % [3 x 3]

    % --- STAGE 5 (J = 10, Adulthood Fates at Age 30+): SINGLE MATRIX MULTIPLY ---
    if isfield(Diag_Sim, 'Emig_By_SkillTier')
        emig_t = [mean(Diag_Sim.Emig_By_SkillTier(1:2)); mean(Diag_Sim.Emig_By_SkillTier(3:5)); mean(Diag_Sim.Emig_By_SkillTier(6:7))];
    elseif ~is_reform_panel
        emig_t = [0.04; 0.11; 0.22];
    else
        emig_t = [0.02; 0.06; 0.12];
    end
    Ret_Weights = [0.090, 0.165, 0.260, 0.385, 0.100; ...
        0.004, 0.024, 0.080, 0.065, 0.827; ...
        0.000, 0.008, 0.000, 0.000, 0.992];
    reg_F45 = sum(reg_F34, 1)' .* [(1 - emig_t) .* Ret_Weights, emig_t]; % [3 x 6] in one line!

    Flow_S1_to_S2 = Flow_S1_to_S2 + w_reg * 100 * reg_F12;
    Flow_S2_to_S3 = Flow_S2_to_S3 + w_reg * 100 * reg_F23;
    Flow_S3_to_S4 = Flow_S3_to_S4 + w_reg * 100 * reg_F34;
    Flow_S4_to_S5 = Flow_S4_to_S5 + w_reg * 100 * reg_F45;
end

% Exact 5-stage node population shares (%) across all 18 nodes
S1_Pct = sum(Flow_S1_to_S2, 2);  % 3x1: [1. Material & Severe Hardship %, 2. Residual AHC Squeeze %, 3. Secure Buffer %]
S2_Pct = sum(Flow_S1_to_S2, 1)'; % 3x1: [4. Unmitigated Corner %, 5. Public ECE %, 6. High Wraparound + Whanau %]
S3_Pct = sum(Flow_S2_to_S3, 1)'; % 3x1: [7. Compounded Stress %, 8. Standard School %, 9. Montessori / Tuakana %]
S4_Pct = sum(Flow_S3_to_S4, 1)'; % 3x1: [10. Struggling h1-h2 %, 11. Core h3-h5 %, 12. Thriving h6-h7 %]
S5_Pct = sum(Flow_S4_to_S5, 1)'; % 6x1: [13. Exit 1 %, 14. Exit 2 %, 15. Exit 3 %, 16. Exit 4 %, 17. Retained %, 18. Emigrated %]

Ledger = struct();
Ledger.Pop_18Nodes_Pct = [S1_Pct(:); S2_Pct(:); S3_Pct(:); S4_Pct(:); S5_Pct(:)];
Ledger.Pop_17Nodes_Pct = Ledger.Pop_18Nodes_Pct; % Backward-compatible alias during transition
Ledger.Flow_S1_to_S2   = Flow_S1_to_S2;
Ledger.Flow_S2_to_S3   = Flow_S2_to_S3;
Ledger.Flow_S3_to_S4   = Flow_S3_to_S4;
Ledger.Flow_S4_to_S5   = Flow_S4_to_S5;

%% BUILD 18-NODE COMPACT MULTI-LINE NODE LABELS (TIGHT HORIZONTAL WIDTH FOR WEB DISPLAY)
Nodes_S1 = {sprintf('1. Material & Severe\n     Hardship (%.1f%%)',        S1_Pct(1)), ...
    sprintf('2. Residual AHC Squeeze &\n     Paper Support (%.1f%%)', S1_Pct(2)), ...
    sprintf('3. Secure Parental Asset Buffer (%.1f%%)',            S1_Pct(3))};

Nodes_S2 = {sprintf('4. Unmitigated Corner ic=0 (%.1f%%)',      S2_Pct(1)), ...
    sprintf('5. Public ECE + Moderate Inv (%.1f%%)',    S2_Pct(2)), ...
    sprintf('6. High Wraparound + %s Inv (%.1f%%)',     SP_sk.Kin_Network_Label, S2_Pct(3))};

Nodes_S3 = {sprintf('7. Compounded HH &\n     Psychosocial Stress (%.1f%%)', S3_Pct(1)), ...
    sprintf('8. Standard Schooling (%.1f%%)',                        S3_Pct(2)), ...
    sprintf('9. %s Mentoring (%.1f%%)',                              SP_sk.Mentoring_Short_Label, S3_Pct(3))};

if strcmpi(SP_sk.Country_Short, 'FI')
    zl_tag_12 = '[Scale-Up / Wedge Drag]';
    zl_tag_17 = '[Post-Nokia Wedge Drag]';
else
    zl_tag_12 = '[Rent-Seeking Skew]';
    zl_tag_17 = '[z_l Land-Rent Heavy]';
end
if is_t0_panel
    lbl_12 = sprintf('12. Thriving Tier h6-h7 (%.1f%%)\n       [T0 Cohort Inception]', S4_Pct(3));
    lbl_17 = sprintf('17. Retained %s Adult (%.1f%%)\n       [T0 Real-Economy Base]',  SP_sk.Country_Short, S5_Pct(5));
elseif is_t2009_panel
    lbl_12 = sprintf('12. Thriving Tier h6-h7 (%.1f%%)\n       [T2009 Pre-Shock Anchor]', S4_Pct(3));
    lbl_17 = sprintf('17. Retained %s Adult (%.1f%%)\n       [T2009 Checkpoint Base]',  SP_sk.Country_Short, S5_Pct(5));
elseif reform_intensity <= 0
    lbl_12 = sprintf('12. Thriving Tier h6-h7 (%.1f%%)\n       %s',  S4_Pct(3), zl_tag_12);
    lbl_17 = sprintf('17. Retained %s Adult (%.1f%%)\n       %s',    SP_sk.Country_Short, S5_Pct(5), zl_tag_17);
elseif reform_intensity <= 1.0
    lbl_12 = sprintf('12. Thriving Tier h6-h7 (%.1f%%)\n       [Pivot to Builders]',  S4_Pct(3));
    lbl_17 = sprintf('17. Retained %s Adult (%.1f%%)\n       [z_l -> z_h Rebalance]', SP_sk.Country_Short, S5_Pct(5));
else
    lbl_12 = sprintf('12. Thriving Tier h6-h7 (%.1f%%)\n       [High-Wage Builders]', S4_Pct(3));
    lbl_17 = sprintf('17. Retained %s Builder (%.1f%%)\n       [z_h High-Wage]',      SP_sk.Country_Short, S5_Pct(5));
end

Nodes_S4 = {sprintf('10. Struggling Tier h1-h2 (%.1f%%)', S4_Pct(1)), ...
    sprintf('11. Core Skill Tier h3-h5 (%.1f%%)', S4_Pct(2)), ...
    lbl_12};

% Guarantee Exit 1 (State Care, Node 13) is ALWAYS rendered in SS1/SS2 with exact % on legend,
% plus a visual-legibility floor (0.50% plot height) and "[ribbon not to scale]" note when compressed:
minExit_Vis_Pct = 0.50;
if S5_Pct(1) < minExit_Vis_Pct
    lbl_13 = sprintf('13. Exit 1: %s (%.2f%% — not to scale)', SP_sk.Exit1_Short_Label, S5_Pct(1));
else
    lbl_13 = sprintf('13. Exit 1: %s (%.1f%%)', SP_sk.Exit1_Short_Label, S5_Pct(1));
end
if strcmpi(SP_sk.Country_Short, 'FI')
    ex4_fates_lbl = SP_sk.Exit4_Short_Label;
else
    ex4_fates_lbl = 'Benefit & Justice Burden';
end

Nodes_S5 = {lbl_13, ...
    sprintf('14. Exit 2: Avoidable Hospitalisation (%.1f%%)', S5_Pct(2)), ...
    sprintf('15. Exit 3: Lower Lifetime Income (%.1f%%)',     S5_Pct(3)), ...
    sprintf('16. Exit 4: %s (%.1f%%)',                        ex4_fates_lbl, S5_Pct(4)), ...
    lbl_17, ...
    sprintf('18. Emigrated Abroad (%.1f%%)\n       [Age 20-35 Brain Drain]', S5_Pct(6))};

% Prune sub-threshold phantom ribbons (< 0.15% of cohort), then enforce the Exit 1..4 visual floor on Flow_S4_to_S5:
minFatesRibbon_Pct = 0.15;
Flow_S1_to_S2 = pruneAndBalanceFlowMatrix(Flow_S1_to_S2, minFatesRibbon_Pct);
Flow_S2_to_S3 = pruneAndBalanceFlowMatrix(Flow_S2_to_S3, minFatesRibbon_Pct);
Flow_S3_to_S4 = pruneAndBalanceFlowMatrix(Flow_S3_to_S4, minFatesRibbon_Pct);
Flow_S4_to_S5 = pruneAndBalanceFlowMatrix(Flow_S4_to_S5, minFatesRibbon_Pct);

% Apply visual floor to Exit 1 (Col 1) in SS1/SS2 so the block & ribbon remain legible at the bottom:
if sum(Flow_S4_to_S5(:, 1)) < minExit_Vis_Pct
    Flow_S4_to_S5(:, 1) = [minExit_Vis_Pct; 0; 0];
end

% Assemble links cell array (looping j outer / i inner guarantees destination nodes enter SK.NodeList in 1..18 order)
links = {};
row_k = 0;
for j = 1:3
    for i = 1:3
        if Flow_S1_to_S2(i, j) > 0
            row_k = row_k + 1;
            links(row_k, :) = {Nodes_S1{i}, Nodes_S2{j}, Flow_S1_to_S2(i, j)};
        end
    end
end
for j = 1:3
    for i = 1:3
        if Flow_S2_to_S3(i, j) > 0
            row_k = row_k + 1;
            links(row_k, :) = {Nodes_S2{i}, Nodes_S3{j}, Flow_S2_to_S3(i, j)};
        end
    end
end
for j = 1:3
    for i = 1:3
        if Flow_S3_to_S4(i, j) > 0
            row_k = row_k + 1;
            links(row_k, :) = {Nodes_S3{i}, Nodes_S4{j}, Flow_S3_to_S4(i, j)};
        end
    end
end
for j = 1:6
    for i = 1:3
        if Flow_S4_to_S5(i, j) > 0
            row_k = row_k + 1;
            links(row_k, :) = {Nodes_S4{i}, Nodes_S5{j}, Flow_S4_to_S5(i, j)};
        end
    end
end

if isempty(ax)
    SK = [];
    return;
end
axes(ax);
hold(ax, 'on');

SK = SSankey(links(:, 1), links(:, 2), links(:, 3));
SK.RenderingMethod = 'interp';
SK.Align           = 'center';
SK.LabelLocation   = 'right';
SK.BlockScale      = 0.13;
SK.Sep             = 0.046;
if isprop(SK, 'FontName')
    SK.FontName = get(0, 'DefaultAxesFontName');
end

% 18-Node Palette: Uniform Deep Crimson [0.72, 0.12, 0.14] across all bottom-row
% vulnerability nodes (Nodes 1, 4, 7, 10); Burnt Rust [0.78, 0.32, 0.20] strictly on Node 2!
Master_Colors = [0.72, 0.12, 0.14;  % 1. Material & Severe Hardship (DEP-17 6+ & 9+) [Deep Crimson]
    0.78, 0.32, 0.20;  % 2. Residual AHC Squeeze & Paper Support [Burnt Rust — J=1 Only]
    0.16, 0.50, 0.56;  % 3. Secure Parental Asset Buffer [Teal]
    0.72, 0.12, 0.14;  % 4. Unmitigated Corner ic=0 [Deep Crimson]
    0.26, 0.52, 0.72;  % 5. Public ECE + Moderate Inv
    0.14, 0.62, 0.50;  % 6. High Wraparound + Whanau Inv
    0.72, 0.12, 0.14;  % 7. Compounded HH & Psychosocial Stress [Deep Crimson]
    0.34, 0.54, 0.68;  % 8. Standard Schooling
    0.10, 0.60, 0.46;  % 9. Montessori / Tuakana Mentoring
    0.72, 0.12, 0.14;  % 10. Struggling Tier h1-h2 [Deep Crimson]
    0.28, 0.54, 0.68;  % 11. Core Skill Tier h3-h5
    0.10, 0.58, 0.46;  % 12. Thriving Tier h6-h7
    0.72, 0.12, 0.14;  % 13. Exit 1: State Care [Deep Crimson]
    0.82, 0.38, 0.16;  % 14. Exit 2: Avoidable Hospitalisation
    0.80, 0.58, 0.20;  % 15. Exit 3: Lower Lifetime Income
    0.58, 0.14, 0.20;  % 16. Exit 4: Benefit & Justice Burden
    0.12, 0.60, 0.48;  % 17. Retained NZ Secure/Thriving Adult
    0.46, 0.28, 0.66   % 18. Emigrated Abroad (20-35 Brain Drain)
    ];

All_Node_Names = [Nodes_S1, Nodes_S2, Nodes_S3, Nodes_S4, Nodes_S5];
if isprop(SK, 'NodeList') && ~isempty(SK.NodeList)
    active_canonical = All_Node_Names(ismember(All_Node_Names, SK.NodeList));
    SK.NodeList      = active_canonical(:);
    mapped_colors    = zeros(length(SK.NodeList), 3);
    for n_i = 1:length(SK.NodeList)
        idx_match = find(strcmp(SK.NodeList{n_i}, All_Node_Names), 1);
        if ~isempty(idx_match)
            mapped_colors(n_i, :) = Master_Colors(idx_match, :);
        else
            mapped_colors(n_i, :) = [0.4, 0.4, 0.4];
        end
    end
    SK.ColorList = mapped_colors;
else
    SK.ColorList = Master_Colors;
end

SK.draw();
set(ax, 'YDir', 'normal');
curr_xlim = xlim(ax);
xlim(ax, [curr_xlim(1) - 0.22, curr_xlim(2) + 1.05]);

curr_ylim = ylim(ax);
y_span    = diff(curr_ylim);
ylim(ax, [curr_ylim(1) - 0.31 * y_span, curr_ylim(2) + 0.21 * y_span]);

txt_nodes = SK.LabelHdl(:);
set(ax, 'FontName', get(0, 'DefaultAxesFontName'));
set(txt_nodes, 'FontName', get(0, 'DefaultAxesFontName'), 'FontSize', 8.6, 'VerticalAlignment', 'middle');

%% LOCATE EXACT BLOCK PATCHES PER COLUMN (EXCLUDING MULTI-VERTEX RIBBON PATCHES)
y_axis_line  = curr_ylim(1) - 0.190 * y_span;
y_top_axis   = curr_ylim(2) + 0.080 * y_span;
tick_h       = 0.022 * y_span;

p_all        = findall(ax, 'type', 'patch');
x_center_col = zeros(1, 5);
col_boxes    = cell(1, 5);
for c_i = 1:5
    boxes_ci = zeros(0, 4);
    for k_p = 1:length(p_all)
        xd = get(p_all(k_p), 'XData');
        yd = get(p_all(k_p), 'YData');
        if numel(xd) == 4
            w_p = max(xd(:)) - min(xd(:));
            xc  = mean(xd(:));
            if w_p < 0.35 && abs(xc - c_i) < 0.45
                boxes_ci(end+1, :) = [min(xd(:)), max(xd(:)), min(yd(:)), max(yd(:))]; %#ok<AGROW>
            end
        end
    end
    if ~isempty(boxes_ci)
        [~, ord_b]     = sort(0.5 * (boxes_ci(:, 3) + boxes_ci(:, 4)), 'ascend');
        col_boxes{c_i} = boxes_ci(ord_b, :);
        x_center_col(c_i) = mean(0.5 * (boxes_ci(:, 1) + boxes_ci(:, 2)));
    else
        col_boxes{c_i}    = zeros(0, 4);
        x_center_col(c_i) = c_i;
    end
end

%% DRAW MIRRORED TOP GATE LEGEND & BOTTOM 5-STAGE HORIZONTAL "J" AGE LEGEND
Top_Gate_Labels = {
    sprintf('Gate 1\n(Nodes 1-3: Birth Baseline)');
    sprintf('Gate 2\n(Nodes 4-6: First 2000 Days)');
    sprintf('Gate 3\n(Nodes 7-9: Adolescent Gate)');
    sprintf('Gate 4\n(Nodes 10-12: Adult Launch)');
    sprintf('Gate 5\n(Nodes 13-18: Adulthood Fates)')
    };

plot(ax, [x_center_col(1), x_center_col(5)], [y_top_axis, y_top_axis], '-', ...
    'Color', [0.35, 0.35, 0.35], 'LineWidth', 1.4);
for col_x = 1:5
    x_tick = x_center_col(col_x);
    plot(ax, [x_tick, x_tick], [y_top_axis - tick_h, y_top_axis + tick_h], '-', ...
        'Color', [0.25, 0.25, 0.25], 'LineWidth', 1.5);
    text(ax, x_tick, y_top_axis + 1.45 * tick_h, Top_Gate_Labels{col_x}, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
        'FontName', get(0, 'DefaultAxesFontName'), 'FontSize', 8.8, 'FontWeight', 'bold', ...
        'Color', [0.08, 0.18, 0.26]);
end

plot(ax, [x_center_col(1), x_center_col(5)], [y_axis_line, y_axis_line], '-', ...
    'Color', [0.35, 0.35, 0.35], 'LineWidth', 1.4);

J_Stage_Labels = {
    sprintf('J = 1\n(Birth / Entry, Age 0)');
    sprintf('J = 2 - 3\n(First 2000 Days, Ages 0-5)');
    sprintf('J = 5\n(Adolescent Gate, Ages 12-14)');
    sprintf('J = 6 - 7\n(Adult Skill Launch, Age 20)');
    sprintf('J = 10\n(Adulthood Fates, Age 30+)')
    };

for col_x = 1:5
    x_tick = x_center_col(col_x);
    plot(ax, [x_tick, x_tick], [y_axis_line - tick_h, y_axis_line + tick_h], '-', ...
        'Color', [0.25, 0.25, 0.25], 'LineWidth', 1.5);
    text(ax, x_tick, y_axis_line - 1.6 * tick_h, J_Stage_Labels{col_x}, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top', ...
        'FontName', get(0, 'DefaultAxesFontName'), 'FontSize', 8.8, 'FontWeight', 'bold', ...
        'Color', [0.20, 0.20, 0.20]);
end

if strcmpi(reg_choice, 'National')
    disp_reg = 'National (All Regions)';
elseif strcmpi(reg_choice, 'Urban') && length(reg_list) > 1
    disp_reg = sprintf('Urban (%s)', strjoin(reg_list, ' + '));
else
    disp_reg = reg_choice;
end

t_str = sprintf('%s — %s (Mean Housing Q = %.2f)\nJ=5 Adolescent Stress: %.1f%%  |  Age-20 Struggling h1-h2: %.1f%%  |  Thriving h6-h7: %.1f%%', ...
    Panel_Tag, disp_reg, mean_Q, S3_Pct(1), S4_Pct(1), S4_Pct(3));
t_obj = title(ax, t_str, 'FontName', get(0, 'DefaultAxesFontName'), 'FontSize', 9.4, 'FontWeight', 'bold');
set(t_obj, 'Units', 'normalized');
t_pos = get(t_obj, 'Position');
set(t_obj, 'Position', [t_pos(1), 1.03, t_pos(3)]);

axis(ax, 'off');

%% PRE-SCALE FONTS TO FINAL EXPORT SIZE, THEN MEASURE REAL EXTENTS & DE-CROWD
fig_parent = ancestor(ax, 'figure');
if ~isempty(fig_parent)
    IGW_UI_Style('scale_fonts', fig_parent, 1.38, 19.5);
    setappdata(fig_parent, 'IGW_Fonts_PreScaled', true);
end
drawnow;
local_decrowd_fates_labels(ax, txt_nodes, col_boxes, x_center_col, y_span, y_axis_line, tick_h);
ch_ax = get(ax, 'Children');
is_tx = strcmp(get(ch_ax, 'Type'), 'text');
set(ax, 'Children', [ch_ax(is_tx); ch_ax(~is_tx)]);
end

function local_decrowd_fates_labels(ax, txt_nodes, col_boxes, x_center_col, y_span, y_axis_line, tick_h)
% Uses post-scale rendered Extent bounding boxes so Node 2 is ALWAYS centered on Block 2
% and Node 1 drops cleanly below Node 2 into the open gutter above the J-axis.
gate_ranges = [1, 3; 4, 6; 7, 9; 10, 12; 13, 18];
n_map = containers.Map('KeyType', 'double', 'ValueType', 'any');
for k_t = 1:numel(txt_nodes)
    if ~ishandle(txt_nodes(k_t)), continue; end
    s_ch = char(get(txt_nodes(k_t), 'String'));
    if isempty(s_ch), continue; end
    tok = regexp(strtrim(s_ch(1, :)), '^(\d+)\.\s+\D', 'tokens', 'once');
    if ~isempty(tok)
        nid = str2double(tok{1});
        if nid >= 1 && nid <= 18
            n_map(nid) = txt_nodes(k_t);
        end
    end
end

pad_v = 0.018 * y_span;
for c_col = 1:5
    id_lo = gate_ranges(c_col, 1);
    id_hi = gate_ranges(c_col, 2);
    c_txts = []; c_ids = [];
    for nid = id_lo:id_hi
        if isKey(n_map, nid)
            c_txts(end+1) = n_map(nid); %#ok<AGROW>
            c_ids(end+1)  = nid;        %#ok<AGROW>
        end
    end
    if numel(c_txts) < 2, continue; end
    boxes_c = col_boxes{c_col};
    c_heights = zeros(1, numel(c_txts));
    c_ypos    = zeros(1, numel(c_txts));
    for j = 1:numel(c_txts)
        s_flat_j = strrep(strjoin(cellstr(string(get(c_txts(j), 'String'))), newline), '\newline', newline);
        lns_j    = splitlines(string(s_flat_j));
        lns_j    = strtrim(lns_j(strlength(strtrim(lns_j)) > 0));
        n_lin_j  = max(1, numel(lns_j));
        set(c_txts(j), 'String', cellstr(lns_j), 'VerticalAlignment', 'middle');
        ext_j        = double(get(c_txts(j), 'Extent'));
        c_heights(j) = max(1.30 * ext_j(4), n_lin_j * 0.046 * y_span);
        pos_j        = get(c_txts(j), 'Position');
        if size(boxes_c, 1) == numel(c_txts)
            c_ypos(j) = 0.5 * (boxes_c(j, 3) + boxes_c(j, 4));
        else
            c_ypos(j) = pos_j(2);
        end
    end

    if c_col == 1
        j2 = find(c_ids == 2, 1);
        j1 = find(c_ids == 1, 1);
        if ~isempty(j2) && size(boxes_c, 1) >= j2
            b2_bot     = boxes_c(j2, 3);
            b2_mid     = 0.5 * (boxes_c(j2, 3) + boxes_c(j2, 4));
            c_ypos(j2) = b2_mid; % Node 2 strictly centered on Block 2!
            n2_lbl_bot = b2_mid - 0.5 * c_heights(j2);
            if ~isempty(j1) && size(boxes_c, 1) >= j1
                b1_bot      = boxes_c(j1, 3);
                b1_top      = boxes_c(j1, 4);
                b1_mid      = 0.5 * (b1_bot + b1_top);
                b1_h        = b1_top - b1_bot;
                n_lin_1     = max(1, numel(cellstr(get(c_txts(j1), 'String'))));
                h_line1     = c_heights(j1) / n_lin_1;
                h_asc1      = 0.76 * h_line1;
                pad_clear   = 0.009 * y_span;
                y_max_clear = n2_lbl_bot - pad_clear - 0.5 * c_heights(j1);
                y_on_block  = min(b1_mid, max(b1_top - 0.5 * c_heights(j1), b1_bot + h_asc1 - 0.5 * c_heights(j1)));
                y_try_keep  = min(y_on_block, y_max_clear);
                line1_base  = (y_try_keep + 0.5 * c_heights(j1)) - h_asc1;
                can_keep_on_block = (b1_h >= 0.68 * h_line1) && (line1_base >= b1_bot - 0.12 * h_line1);

                if can_keep_on_block
                    c_ypos(j1) = y_try_keep;
                else
                    y_min_safe = (y_axis_line + tick_h) + 0.012 * y_span + 0.5 * c_heights(j1);
                    y_target   = n2_lbl_bot - pad_v - 0.5 * c_heights(j1);
                    c_ypos(j1) = max(y_min_safe, y_target);
                    if (c_ypos(j1) + 0.5 * c_heights(j1)) < (b1_bot + 0.25 * b1_h)
                        p1_pos = get(c_txts(j1), 'Position');
                        x_b1_r = boxes_c(j1, 2);
                        plot(ax, [x_b1_r + 0.008, p1_pos(1) - 0.012], [b1_mid, c_ypos(j1)], ...
                            '--', 'Color', [0.50, 0.56, 0.64], 'LineWidth', 1.1);
                    end
                end
            end
            for j = (j2 + 1):numel(c_txts)
                req = 0.5 * (c_heights(j - 1) + c_heights(j)) + pad_v;
                if c_ypos(j) - c_ypos(j - 1) < req
                    c_ypos(j) = c_ypos(j - 1) + req;
                end
            end
        end
    else
        % Columns 2..5: allow bottom label slightly into bottom margin when thin, then push upward
        if c_col == 5
            c_ypos(1) = max((y_axis_line + tick_h) + 0.015 * y_span + 0.5 * c_heights(1), c_ypos(1) - 0.020 * y_span);
        end
        for j = 2:numel(c_txts)
            req = 0.5 * (c_heights(j - 1) + c_heights(j)) + 0.010 * y_span;
            if c_ypos(j) - c_ypos(j - 1) < req
                c_ypos(j) = c_ypos(j - 1) + req;
            end
        end
    end

    for j = 1:numel(c_txts)
        old_p = get(c_txts(j), 'Position');
        set(c_txts(j), 'Position', [old_p(1), c_ypos(j), old_p(3)]);
    end
end
end
