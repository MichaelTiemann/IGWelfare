function F = guvenen_firm_return_tk(aprime, a, z, w_reg, r_ann, alpha_k, lam_col, delta_ann, tau_k, tau_a, dt)
%GUVENEN_FIRM_RETURN_TK Standalone vectorized infinite-horizon firm return kernel for MixHorz_PType GE.
%   Kept as a top-level file on src/models/ so GNU Octave persistent worker processes
%   resolve func2str-serialized ReturnFn handles identically to in-process MATLAB closures.

r_dt        = ((1.0 + r_ann) .^ dt) - 1.0;
pi_star_ann = alpha_k .* (((1.0 - alpha_k) ./ max(1e-4, w_reg)) .^ ((1.0 - alpha_k) ./ alpha_k)) .* (z .^ (1.0 ./ alpha_k));
spread_ann  = max(0.0, pi_star_ann - (r_ann + delta_ann));
R_z         = ((1.0 - tau_a) .^ dt) + (1.0 - tau_k) .* (r_dt + (spread_ann .* dt) .* lam_col);
cash        = R_z .* a - aprime;
valid       = double(cash >= -1e-10);
F           = log(max(0.0, cash) + 1e-4) + log(valid);
end
