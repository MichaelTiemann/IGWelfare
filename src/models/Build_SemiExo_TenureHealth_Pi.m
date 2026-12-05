function [pi_semiz_J, semiz_grid, j1_semiz_weights, SemiDiag] = Build_SemiExo_TenureHealth_Pi(Params, hh_type)
%% BUILD_SEMIEXO_TENUREHEALTH_PI
% Calibrated dt-invariant [4 x 4 x 2 x J] semi-exogenous transition tensor for Auckland / Primate Metro:
%   - Targets ~48-52% under-65 ownership (~28% ages 20-34), ~22-28% DTI-rationed liquid renters (a >= 0.20Q),
%     ~20-25% age 65+ retiree renters, and ~18-22% overall chronic health impairment (Stats NZ / IDI).

J        = Params.J;
dt       = Params.dt;
scale_dt = dt / 5.0;

semiz_grid = [1; 2; 1; 2];
pi_semiz_J = zeros(4, 4, 2, J);

Q_k    = Params.Q_reg.(hh_type);
Q_base = Params.Q_reg_base.(hh_type);
q_cool = max(0.75, min(1.25, Q_base / max(0.50, Q_k)));

p_buy_vec = zeros(J, 1);
p_sep_vec = zeros(J, 1);
p_imp_vec = zeros(J, 1);
p_rec_vec = zeros(J, 1);

for jj = 1:J
    age_yrs = 20.0 + (jj - 1) * dt;

    % 1. TENURE HAZARDS (5-yr reference hazards compounded via 1 - (1 - p5)^scale_dt)
    %    - DTI / mortgage underwriting / auction clearing when household bids (d_semiz == 1):
    if age_yrs < 35.0
        p5_buy = min(0.90, 0.72 * (q_cool ^ 0.50));
    elseif age_yrs < 55.0
        p5_buy = min(0.92, 0.78 * (q_cool ^ 0.40));
    elseif age_yrs < 65.0
        p5_buy = min(0.85, 0.58 * (q_cool ^ 0.30));
    else
        p5_buy = 0.12;
    end
    p_buy = 1.0 - ((1.0 - p5_buy) ^ scale_dt);

    %    - Involuntary Owner -> Renter shock (relationship split, job move, health/widowhood):
    %      ~3.2%/5yr in young/mid life, ~1.6%/5yr in retirement -> yields ~21-24% age 65+ retiree renters!
    if age_yrs < 45.0
        p5_sep = 0.032;
    elseif age_yrs < 65.0
        p5_sep = 0.022;
    else
        p5_sep = 0.016;
    end
    p_sep = 1.0 - ((1.0 - p5_sep) ^ scale_dt);

    % 2. IDIOSYNCRATIC HEALTH HAZARDS (BODE3 / NZ Health Survey age-morbidity gradient -> ~19% overall)
    p5_imp_base = min(0.34, 0.014 * exp(0.040 * max(0.0, age_yrs - 20.0)));
    p5_rec_base = max(0.030, 0.28 * exp(-0.030 * max(0.0, age_yrs - 20.0)));

    p_imp_0 = 1.0 - ((1.0 - p5_imp_base) ^ scale_dt);
    p_imp_1 = 1.0 - ((1.0 - min(0.45, p5_imp_base * (1.0 + 0.18 * double(age_yrs >= 55.0)))) ^ scale_dt);
    p_rec   = 1.0 - ((1.0 - p5_rec_base) ^ scale_dt);

    p_buy_vec(jj) = p_buy;
    p_sep_vec(jj) = p_sep;
    p_imp_vec(jj) = p_imp_0;
    p_rec_vec(jj) = p_rec;

    for d_idx = 1:2
        is_bid = (d_idx == 2);
        if is_bid
            P_ten = [1.0 - p_buy, p_buy; ...
                     p_sep,       1.0 - p_sep];
        else
            P_ten = [1.0,   0.0; ...
                     p_sep, 1.0 - p_sep];
        end

        p_imp_d = p_imp_0 * double(~is_bid) + p_imp_1 * double(is_bid);
        P_hlth  = [1.0 - p_imp_d, p_imp_d; ...
                   p_rec,         1.0 - p_rec];

        P_joint = kron(P_hlth, P_ten);
        P_joint = P_joint ./ sum(P_joint, 2);
        pi_semiz_J(:, :, d_idx, jj) = P_joint;
    end
end

SemiDiag = struct( ...
    'p_buy_vec', p_buy_vec, ...
    'p_sep_vec', p_sep_vec, ...
    'p_imp_vec', p_imp_vec, ...
    'p_rec_vec', p_rec_vec);

j1_semiz_weights = [0.89; 0.06; 0.045; 0.005];
j1_semiz_weights = j1_semiz_weights / sum(j1_semiz_weights);

end
