function [V_mig_by_reg, SeamMeta] = Apply_PhaseSeam_Migration_VFI( ...
    V_stay_by_reg, V_move_by_reg, SeamSpec, n_a, n_z, a_grid, Params, Regions, Backend, varargin)
%% VECTORIZED BOUNDARY MIGRATION OPERATOR FOR PHASE-SPLIT BACKWARD INDUCTION
% File: src/solvers/Apply_PhaseSeam_Migration_VFI.m
% Evaluates endogenous cross-region sorting, housing liquidation, optimal destination
% housing re-entry h'*, and stabilized Extreme-Value Type-I log-sum-exp inclusive value
% across either 4D post-parenting slices [n_a1, n_h, 1, N_z] or 5D parenting slices
% [n_a1, n_h, n_th, N_z].
%
% Tier-2 Forward-Compatible Signature Hook:
%   - Tier 1 (Waves M1-M4): pass V_move_by_reg = V_stay_by_reg (or []).
%   - Tier 2 (Wave M5):     pass V_stay_by_reg = V_Anchored, V_move_by_reg = V_Newcomer.
%
% Feasibility & Stayer Invariance Guarantee:
%   - Stayer option (r' == r) incurs zero transaction, pecuniary, or disruption friction
%     (V_tilde(r -> r) == V_stay_by_reg.(HH_r)), guaranteeing at least one finite option
%     at every grid node even when liquid equity after transaction costs falls below a_min
%     in high-Q destination regions.

has_distinct_move = (nargin >= 2) && ~isempty(V_move_by_reg);
if ~has_distinct_move
    V_move_by_reg = V_stay_by_reg;
end
if nargin < 9
    Backend = []; %#ok<NASGU>
end
z_grid_in = struct();
if ~isempty(varargin) && isstruct(varargin{1})
    z_grid_in = varargin{1};
end

N_reg    = numel(Regions);
Names_HH = cell(1, N_reg);
for r = 1:N_reg
    Names_HH{r} = ['HH_', Regions{r}];
end

ref_hh   = Names_HH{1};
n_a_full = n_a.(ref_hh);
n_a1     = n_a_full(1);
n_h      = n_a_full(2);
N_z      = prod(n_z.(ref_hh));

V_ref_cpu  = double(gather(V_stay_by_reg.(ref_hh)));
sz_ref     = size(V_ref_cpu);
if numel(sz_ref) == 3
    % [n_a1, n_h, N_z] -> canonicalize to 4D [n_a1, n_h, 1, N_z]
    n_th_sl  = 1;
    was_3d   = true;
else
    n_th_sl  = size(V_ref_cpu, 3);
    was_3d   = false;
end
n_rest = n_th_sl * N_z;

a_all_cpu = double(gather(a_grid.(ref_hh)));
a_vec     = reshape(a_all_cpu(1:n_a1), [n_a1, 1]);
h_vec     = reshape(a_all_cpu((n_a1 + 1):(n_a1 + n_h)), [1, n_h]);
a_min     = a_vec(1);
a_max     = a_vec(end);
da_vec    = a_vec(2:end) - a_vec(1:(end - 1));

Q_vec = zeros(1, N_reg);
for r = 1:N_reg
    Q_vec(r) = double(Params.Q_reg.(Names_HH{r}));
end

tau_tx   = double(Params.Mig_Housing_Tx_Cost_Rate);
sigma_s  = double(SeamSpec.Logit_Dispersion);
K_pec    = double(SeamSpec.Pecuniary_Move_Cost_Reg);
Psi_dis  = double(SeamSpec.Disruption_Utility_Reg);

mig_master_on = isfield(Params, 'Enable_Lifecycle_Internal_Migration') && logical(Params.Enable_Lifecycle_Internal_Migration);
haz_gate_on   = mig_master_on && isfield(Params, 'Enable_Hazard_Retreat_Migration') && logical(Params.Enable_Hazard_Retreat_Migration);
lam_buyout    = 1.0;
if haz_gate_on && isfield(Params, 'Hazard_Buyout_Recovery_Share')
    lam_buyout = double(Params.Hazard_Buyout_Recovery_Share);
    assert(isfinite(lam_buyout) && lam_buyout >= 0.0 && lam_buyout <= 1.0, ...
        'IGWelfare:InvalidHazardBuyoutShare', ...
        'Params.Hazard_Buyout_Recovery_Share must lie in [0, 1].');
end
z_by_reg     = cell(1, N_reg);
has_haz_by_r = false(1, N_reg);
if haz_gate_on
    for r = 1:N_reg
        ht = Names_HH{r};
        if isfield(z_grid_in, ht) && numel(z_grid_in.(ht)) == N_z
            zv = reshape(double(gather(z_grid_in.(ht))), [N_z, 1]);
            z_by_reg{r}     = zv;
            has_haz_by_r(r) = any(zv < 0.0);
        end
    end
end
haz_active = haz_gate_on && any(has_haz_by_r);

% Gather continuation value surfaces once on CPU in [n_a1, n_h * n_rest] layout for O(1) vectorized bracket lookup
V_stay_cpu = cell(1, N_reg);
V_move_cpu = cell(1, N_reg);
for r = 1:N_reg
    ht = Names_HH{r};
    V_stay_cpu{r} = reshape(double(gather(V_stay_by_reg.(ht))), [n_a1, n_h, n_rest]);
    V_move_cpu{r} = reshape(double(gather(V_move_by_reg.(ht))), [n_a1, n_h, n_rest]);
end

V_mig_by_reg = struct();
Origin_Meta  = struct();

col_rest = reshape(1:n_rest, [1, 1, n_rest]);

for r_orig = 1:N_reg
    orig_hh = Names_HH{r_orig};
    Q_orig  = Q_vec(r_orig);

    orig_has_haz = haz_active && has_haz_by_r(r_orig);
    is_haz_z     = false(N_z, 1);
    z_clean_map  = (1:N_z)';
    haz_cols     = zeros(1, 0);
    clean_cols_h = zeros(1, 0);
    if orig_has_haz
        zv_orig  = z_by_reg{r_orig};
        is_haz_z = (zv_orig < 0.0);
        for iz = 1:N_z
            if is_haz_z(iz)
                [~, icl] = min(abs(zv_orig - abs(zv_orig(iz))));
                z_clean_map(iz) = icl;
            end
        end
        th_idx_mat    = repmat((1:n_th_sl)', [1, N_z]);
        clean_z_mat   = repmat(reshape(z_clean_map, [1, N_z]), [n_th_sl, 1]);
        clean_rest_mp = reshape(th_idx_mat + n_th_sl * (clean_z_mat - 1), [1, n_rest]);
        is_haz_rest   = reshape(repmat(reshape(is_haz_z, [1, N_z]), [n_th_sl, 1]), [1, n_rest]);
        haz_cols      = find(is_haz_rest);
        clean_cols_h  = clean_rest_mp(haz_cols);
    end

    % Candidate destination values V_cand: [n_a1, n_h, n_rest, N_reg]
    V_cand    = -inf(n_a1, n_h, n_rest, N_reg);
    h_opt_idx = ones(n_a1, n_h, n_rest, N_reg);
    a_lo_idx  = zeros(n_a1, n_h, N_reg);
    a_lo_wgt  = zeros(n_a1, n_h, N_reg);
    feas_h_3d = false(n_a1, n_h, n_h, N_reg);
    if orig_has_haz
        feas_h_haz_3d = false(n_a1, n_h, n_h, N_reg);
        lo_by_hp_haz  = ones(n_a1, n_h, n_h);
        wg_by_hp_haz  = ones(n_a1, n_h, n_h);
    end
    if has_distinct_move
        V_cand_anc = -inf(n_a1, n_h, n_rest, N_reg);
    end

    % Precompute identity stayer bracket weights on [n_a1 x n_h]
    id_lo = repmat((1:n_a1)', [1, n_h]);
    id_lo(n_a1, :) = max(1, n_a1 - 1);
    id_w  = ones(n_a1, n_h);
    if n_a1 > 1
        id_w(n_a1, :) = 0.0;
    end

    % Store per-(a, h, h_dest) bracket lookup tables per destination so optimal h'* slices directly
    lo_by_hp = ones(n_a1, n_h, n_h);
    wg_by_hp = ones(n_a1, n_h, n_h);

    for r_dest = 1:N_reg
        if r_dest == r_orig
            V_cand(:, :, :, r_dest)    = V_stay_cpu{r_orig};
            if has_distinct_move
                V_cand_anc(:, :, :, r_dest) = V_stay_cpu{r_orig};
            end
            h_grid_idx                 = repmat(1:n_h, [n_a1, 1, n_rest]);
            h_opt_idx(:, :, :, r_dest) = h_grid_idx;
            a_lo_idx(:, :, r_dest)     = id_lo;
            a_lo_wgt(:, :, r_dest)     = id_w;
            for hp = 1:n_h
                feas_h_3d(:, hp, hp, r_dest) = true;
                if orig_has_haz
                    feas_h_haz_3d(:, hp, hp, r_dest) = true;
                end
            end
            continue;
        end

        Q_dest  = Q_vec(r_dest);
        kap_od  = K_pec(r_orig, r_dest);
        psi_od  = Psi_dis(r_orig, r_dest);
        V_dest  = V_move_cpu{r_dest}; % [n_a1, n_h, n_rest]
        if has_distinct_move
            V_dest_anc   = V_stay_cpu{r_dest};
            best_val_anc = -inf(n_a1, n_h, n_rest);
        end

        % Liquid net worth after selling origin housing h net of tau_tx and moving cost kap_od: [n_a1 x n_h]
        W_liq = a_vec + ((1.0 - tau_tx) * Q_orig) .* h_vec - kap_od;

        best_val = -inf(n_a1, n_h, n_rest);
        best_hp  = ones(n_a1, n_h, n_rest);
        lo_by_hp(:) = 1;
        wg_by_hp(:) = 1.0;

        for hp = 1:n_h
            a_conv = W_liq - Q_dest * h_vec(hp); % [n_a1 x n_h]
            feas   = (a_conv >= a_min);
            feas_h_3d(:, :, hp, r_dest) = feas;
            if ~any(feas(:))
                continue;
            end

            % Clamp above a_max onto top grid node (exact boundary clamp matching CreateaprimePolicyExperienceAsset)
            a_clamped = min(a_max, max(a_min, a_conv));
            a_flat    = a_clamped(:); % [n_a1*n_h x 1]

            [~, up_ix] = max(a_vec > a_flat', [], 1);
            lo_ix      = max(1, up_ix(:) - 1);
            off_bot    = (a_flat <= a_min);
            off_top    = (a_flat >= a_max);
            lo_ix(off_bot) = 1;
            lo_ix(off_top) = max(1, n_a1 - 1);

            if n_a1 > 1
                w_lo = 1.0 - (a_flat - a_vec(lo_ix)) ./ da_vec(lo_ix);
                w_lo(off_bot) = 1.0;
                w_lo(off_top) = 0.0;
                hi_ix = lo_ix + 1;
            else
                w_lo  = ones(size(lo_ix));
                hi_ix = lo_ix;
            end

            lo_mat = reshape(lo_ix, [n_a1, n_h]);
            hi_mat = reshape(hi_ix, [n_a1, n_h]);
            w_mat  = reshape(w_lo,  [n_a1, n_h]);
            lo_by_hp(:, :, hp) = lo_mat;
            wg_by_hp(:, :, hp) = w_mat;

            % Vectorized linear interpolation across all n_rest = n_th_sl * N_z slices simultaneously
            % Guard exact-node endpoints against IEEE 0 * (-Inf) = NaN when adjacent node is -Inf
            V_hp_2d  = reshape(V_dest(:, hp, :), [n_a1, n_rest]);
            lin_lo   = lo_mat + n_a1 * (col_rest - 1); % [n_a1, n_h, n_rest]
            lin_hi   = hi_mat + n_a1 * (col_rest - 1);
            V_lo     = V_hp_2d(lin_lo);
            V_hi     = V_hp_2d(lin_hi);
            V_interp = w_mat .* V_lo + (1.0 - w_mat) .* V_hi;
            ex_lo    = repmat(w_mat == 1.0, [1, 1, n_rest]);
            ex_hi    = repmat(w_mat == 0.0, [1, 1, n_rest]);
            V_interp(ex_lo) = V_lo(ex_lo);
            V_interp(ex_hi) = V_hi(ex_hi);
            V_interp = V_interp - psi_od;
            infeas_3 = repmat(~feas, [1, 1, n_rest]);
            V_interp(infeas_3) = -inf;

            better          = (V_interp > best_val);
            best_val(better) = V_interp(better);
            best_hp(better)  = hp;

            if has_distinct_move
                V_anc_2d = reshape(V_dest_anc(:, hp, :), [n_a1, n_rest]);
                Va_lo    = V_anc_2d(lin_lo);
                Va_hi    = V_anc_2d(lin_hi);
                Va_int   = w_mat .* Va_lo + (1.0 - w_mat) .* Va_hi;
                Va_int(ex_lo)    = Va_lo(ex_lo);
                Va_int(ex_hi)    = Va_hi(ex_hi);
                Va_int           = Va_int - psi_od;
                Va_int(infeas_3) = -inf;
                better_anc               = (Va_int > best_val_anc);
                best_val_anc(better_anc) = Va_int(better_anc);
            end
        end

        V_cand(:, :, :, r_dest)    = best_val;
        h_opt_idx(:, :, :, r_dest) = best_hp;
        if has_distinct_move
            V_cand_anc(:, :, :, r_dest) = best_val_anc;
        end

        % Also record modal/state-specific bracket lookup table per hp so forward push is exact for every (th, z)
        Origin_Meta.(orig_hh).Dest_Bracket_Lo{r_dest}  = lo_by_hp;
        Origin_Meta.(orig_hh).Dest_Bracket_WLo{r_dest} = wg_by_hp;

        % Wave M7: Hazard-parcel movers (z_enc < 0) liquidate at lam_buyout and reset onto clean +abs(z_enc)
        if orig_has_haz && ~isempty(haz_cols)
            n_haz_r      = numel(haz_cols);
            col_haz      = reshape(1:n_haz_r, [1, 1, n_haz_r]);
            W_liq_haz    = a_vec + (lam_buyout * (1.0 - tau_tx) * Q_orig) .* h_vec - kap_od;
            best_val_haz = -inf(n_a1, n_h, n_haz_r);
            best_hp_haz  = ones(n_a1, n_h, n_haz_r);
            if has_distinct_move
                best_anc_haz = -inf(n_a1, n_h, n_haz_r);
            end
            lo_by_hp_haz(:) = 1;
            wg_by_hp_haz(:) = 1.0;

            for hp = 1:n_h
                a_conv_h = W_liq_haz - Q_dest * h_vec(hp);
                feas_h   = (a_conv_h >= a_min);
                feas_h_haz_3d(:, :, hp, r_dest) = feas_h;
                if ~any(feas_h(:))
                    continue;
                end

                a_clamp_h = min(a_max, max(a_min, a_conv_h));
                a_flat_h  = a_clamp_h(:);

                [~, up_h] = max(a_vec > a_flat_h', [], 1);
                lo_h      = max(1, up_h(:) - 1);
                bot_h     = (a_flat_h <= a_min);
                top_h     = (a_flat_h >= a_max);
                lo_h(bot_h) = 1;
                lo_h(top_h) = max(1, n_a1 - 1);

                if n_a1 > 1
                    w_lo_h = 1.0 - (a_flat_h - a_vec(lo_h)) ./ da_vec(lo_h);
                    w_lo_h(bot_h) = 1.0;
                    w_lo_h(top_h) = 0.0;
                    hi_h = lo_h + 1;
                else
                    w_lo_h = ones(size(lo_h));
                    hi_h   = lo_h;
                end

                lo_mat_h = reshape(lo_h,   [n_a1, n_h]);
                hi_mat_h = reshape(hi_h,   [n_a1, n_h]);
                w_mat_h  = reshape(w_lo_h, [n_a1, n_h]);
                lo_by_hp_haz(:, :, hp) = lo_mat_h;
                wg_by_hp_haz(:, :, hp) = w_mat_h;

                V_hp_haz_2d = reshape(V_dest(:, hp, clean_cols_h), [n_a1, n_haz_r]);
                lin_lo_h    = lo_mat_h + n_a1 * (col_haz - 1);
                lin_hi_h    = hi_mat_h + n_a1 * (col_haz - 1);
                Vh_lo       = V_hp_haz_2d(lin_lo_h);
                Vh_hi       = V_hp_haz_2d(lin_hi_h);
                Vh_int      = w_mat_h .* Vh_lo + (1.0 - w_mat_h) .* Vh_hi;
                ex_lo_h     = repmat(w_mat_h == 1.0, [1, 1, n_haz_r]);
                ex_hi_h     = repmat(w_mat_h == 0.0, [1, 1, n_haz_r]);
                Vh_int(ex_lo_h) = Vh_lo(ex_lo_h);
                Vh_int(ex_hi_h) = Vh_hi(ex_hi_h);
                Vh_int          = Vh_int - psi_od;
                infeas_h3       = repmat(~feas_h, [1, 1, n_haz_r]);
                Vh_int(infeas_h3) = -inf;

                bet_h               = (Vh_int > best_val_haz);
                best_val_haz(bet_h) = Vh_int(bet_h);
                best_hp_haz(bet_h)  = hp;

                if has_distinct_move
                    Va_haz_2d = reshape(V_dest_anc(:, hp, clean_cols_h), [n_a1, n_haz_r]);
                    Vah_lo    = Va_haz_2d(lin_lo_h);
                    Vah_hi    = Va_haz_2d(lin_hi_h);
                    Vah_int   = w_mat_h .* Vah_lo + (1.0 - w_mat_h) .* Vah_hi;
                    Vah_int(ex_lo_h)   = Vah_lo(ex_lo_h);
                    Vah_int(ex_hi_h)   = Vah_hi(ex_hi_h);
                    Vah_int            = Vah_int - psi_od;
                    Vah_int(infeas_h3) = -inf;
                    bet_ah                = (Vah_int > best_anc_haz);
                    best_anc_haz(bet_ah)  = Vah_int(bet_ah);
                end
            end

            V_cand(:, :, haz_cols, r_dest)    = best_val_haz;
            h_opt_idx(:, :, haz_cols, r_dest) = best_hp_haz;
            if has_distinct_move
                V_cand_anc(:, :, haz_cols, r_dest) = best_anc_haz;
            end
            Origin_Meta.(orig_hh).Dest_Bracket_Lo_Haz{r_dest}  = lo_by_hp_haz;
            Origin_Meta.(orig_hh).Dest_Bracket_WLo_Haz{r_dest} = wg_by_hp_haz;
        end
    end
    Origin_Meta.(orig_hh).Dest_Bracket_Lo{r_orig}  = repmat(id_lo, [1, 1, n_h]);
    Origin_Meta.(orig_hh).Dest_Bracket_WLo{r_orig} = repmat(id_w,  [1, 1, n_h]);
    if orig_has_haz
        Origin_Meta.(orig_hh).Dest_Bracket_Lo_Haz{r_orig}  = repmat(id_lo, [1, 1, n_h]);
        Origin_Meta.(orig_hh).Dest_Bracket_WLo_Haz{r_orig} = repmat(id_w,  [1, 1, n_h]);
    end

    % Stabilized Extreme-Value Type-I Log-Sum-Exp across destinations r_dest = 1..N_reg
    V_bar     = max(V_cand, [], 4);                                % [n_a1, n_h, n_rest]
    exp_shift = exp((V_cand - V_bar) ./ sigma_s);                  % [n_a1, n_h, n_rest, N_reg]
    % Guard against (-inf) - (-inf) = NaN on hypothetical globally -inf nodes
    bad_bar = ~isfinite(V_bar);
    if any(bad_bar(:))
        for rd = 1:N_reg
            sl_exp = exp_shift(:, :, :, rd);
            sl_exp(bad_bar) = double(rd == r_orig);
            exp_shift(:, :, :, rd) = sl_exp;
        end
    end
    sum_exp   = sum(exp_shift, 4);
    V_mig_3d  = V_bar + sigma_s .* log(sum_exp);
    V_mig_3d(bad_bar) = V_bar(bad_bar);
    Prob_4d   = exp_shift ./ sum_exp;

    if was_3d
        V_out_shape = [n_a1, n_h, N_z];
    else
        V_out_shape = [n_a1, n_h, n_th_sl, N_z];
    end
    V_mig_cpu = reshape(V_mig_3d, V_out_shape);
    V_out = V_stay_by_reg.(orig_hh);
    V_out(:) = V_mig_cpu(:);
    V_mig_by_reg.(orig_hh) = V_out;

    Origin_Meta.(orig_hh).Choice_Prob   = reshape(Prob_4d,   [n_a1, n_h, n_th_sl, N_z, N_reg]);
    Origin_Meta.(orig_hh).Dest_H_Idx    = reshape(h_opt_idx, [n_a1, n_h, n_th_sl, N_z, N_reg]);
    Origin_Meta.(orig_hh).Dest_V_Tilde  = reshape(V_cand,    [n_a1, n_h, n_th_sl, N_z, N_reg]);
    Origin_Meta.(orig_hh).V_Stay_Origin = reshape(V_stay_cpu{r_orig}, [n_a1, n_h, n_th_sl, N_z]);
    Origin_Meta.(orig_hh).V_Mig_Origin  = reshape(V_mig_3d,           [n_a1, n_h, n_th_sl, N_z]);
    Origin_Meta.(orig_hh).Feasible_Dest = reshape(any(feas_h_3d, 3), [n_a1, n_h, N_reg]); % [n_a1, n_h, N_reg]
    Origin_Meta.(orig_hh).Is_Hazard_Z   = is_haz_z;
    Origin_Meta.(orig_hh).Clean_Z_Map   = z_clean_map;
    if orig_has_haz
        Origin_Meta.(orig_hh).Feasible_Dest_Haz = reshape(any(feas_h_haz_3d, 3), [n_a1, n_h, N_reg]);
    end

    if has_distinct_move
        V_bar_anc     = max(V_cand_anc, [], 4);
        exp_shift_anc = exp((V_cand_anc - V_bar_anc) ./ sigma_s);
        bad_bar_anc   = ~isfinite(V_bar_anc);
        if any(bad_bar_anc(:))
            for rd = 1:N_reg
                sl_exp_anc = exp_shift_anc(:, :, :, rd);
                sl_exp_anc(bad_bar_anc) = double(rd == r_orig);
                exp_shift_anc(:, :, :, rd) = sl_exp_anc;
            end
        end
        V_mig_anc_3d = V_bar_anc + sigma_s .* log(sum(exp_shift_anc, 4));
        V_mig_anc_3d(bad_bar_anc) = V_bar_anc(bad_bar_anc);

        Origin_Meta.(orig_hh).Dest_V_Tilde_NoWhanauLoss = reshape(V_cand_anc,   [n_a1, n_h, n_th_sl, N_z, N_reg]);
        Origin_Meta.(orig_hh).V_Mig_NoWhanauLoss        = reshape(V_mig_anc_3d, [n_a1, n_h, n_th_sl, N_z]);
    end
end

SeamMeta = struct( ...
    'Seam_ID',                   SeamSpec.Seam_ID, ...
    'j_idx',                     SeamSpec.j_idx, ...
    'j_prev',                    SeamSpec.j_prev, ...
    'Grid_Age_Yrs',              SeamSpec.Grid_Age_Yrs, ...
    'Is_PostParenting_4D',       SeamSpec.Is_PostParenting_4D, ...
    'Has_Newcomer_Whanau_Wedge',    has_distinct_move, ...
    'Has_Hazard_Retreat',           haz_active, ...
    'Hazard_Buyout_Recovery_Share', lam_buyout, ...
    'Logit_Dispersion',             sigma_s, ...
    'Housing_Tx_Cost_Rate',      tau_tx, ...
    'Pecuniary_Move_Cost_Reg',   K_pec, ...
    'Disruption_Utility_Reg',    Psi_dis, ...
    'Regions',                   {Regions}, ...
    'Q_vec',                     Q_vec, ...
    'n_a1',                      n_a1, ...
    'n_h',                       n_h, ...
    'n_th_slice',                n_th_sl, ...
    'N_z',                       N_z, ...
    'Origin',                    Origin_Meta);
end
