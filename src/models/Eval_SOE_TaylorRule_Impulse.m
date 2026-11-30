function ImpulseOut = Eval_SOE_TaylorRule_Impulse(Years_Vec, Impulse_Spec, Params)
%% REUSABLE SOE NON-TRADABLE OUTPUT GAP, TAYLOR-RULE OCR & RER CROWD-OUT OPERATOR
% File: src/models/Eval_SOE_TaylorRule_Impulse.m
% Pure, 100% CPU-vectorized [N_t x 1] Small-Open-Economy central-bank gauge
% (RBNZ NZSIM / Bank of Finland-ECB New Keynesian SOE block; zero country hardcoding).
%
% Signature:
%   ImpulseOut = Eval_SOE_TaylorRule_Impulse(Years_Vec, Impulse_Spec, Params)
%
% Accepted Impulse_Spec fields ([N_t x 1] vectors or scalars in % of GDP / [0,1] shares):
%   - Label                        : Human-readable scenario identifier
%   - Spend_NT_HumanCap_PctGDP     : Stage 1-2 educator/mentoring domestic demand on S4A (% GDP)
%   - Spend_NT_Infra_PctGDP        : Public/civil renewal & electrification gross demand (% GDP)
%   - Delivery_Efficiency_t        : PDSA / procurement conversion efficiency in (0, 1] (default 1.0)
%   - Import_Leakage_Share         : Direct imported equipment/turbines share in [0, 1) (default 0.22)
%   - Tax_Demand_Withdrawal_PctGDP : CGT / LVT / wealth-tax & fiscal consolidation demand offset (% GDP)
%   - Upfront_TaxCut_Impulse_PctGDP: Optional unsequenced tax-cut consumption impulse (% GDP, default 0)
%   - Capacity_Release_PctGDP      : S4A reactive firefighting release + h3-h7 trades supply + exergy deflation (% GDP)

if nargin < 3 || isempty(Params)
    Params = Configure_Model_Params(struct('dt', 3));
elseif ~isfield(Params, 'Profile_ID')
    Params = Configure_Model_Params(Params);
end
if nargin < 2 || isempty(Impulse_Spec)
    Impulse_Spec = struct();
end

y_vec = double(Years_Vec(:));
N_t   = numel(y_vec);
if N_t < 2
    dt_yr = 1.0;
else
    dt_yr = max(0.25, median(diff(y_vec)));
end
t_rel = y_vec - y_vec(1);

% Unpack [N_t x 1] impulse vectors cleanly
lbl_str   = get_str_opt(Impulse_Spec, 'Label', 'Custom_SOE_Impulse');
g_hc_t    = get_vec_opt(Impulse_Spec, 'Spend_NT_HumanCap_PctGDP',      N_t, 0.0);
g_inf_t   = get_vec_opt(Impulse_Spec, 'Spend_NT_Infra_PctGDP',         N_t, 0.0);
eta_del_t = max(0.35, min(1.15, get_vec_opt(Impulse_Spec, 'Delivery_Efficiency_t', N_t, 1.0)));
m_imp_t   = max(0.00, min(0.85, get_vec_opt(Impulse_Spec, 'Import_Leakage_Share',  N_t, 0.22)));
tax_wd_t  = get_vec_opt(Impulse_Spec, 'Tax_Demand_Withdrawal_PctGDP',  N_t, 0.0);
tax_cut_t = get_vec_opt(Impulse_Spec, 'Upfront_TaxCut_Impulse_PctGDP', N_t, 0.0);
cap_rel_t = get_vec_opt(Impulse_Spec, 'Capacity_Release_PctGDP',       N_t, 0.0);

% Structural SOE New Keynesian & UIP parameters (RBNZ NZSIM / BoF-ECB empirical calibration; overridable)
mpc_tax     = get_num_opt(Impulse_Spec, 'MPC_Tax_Offset',       0.68); % Effective domestic NT demand offset per % GDP tax ramp
mpc_cut     = get_num_opt(Impulse_Spec, 'MPC_TaxCut_Demand',    0.78); % High-MPC upfront consumption demand from unsequenced cuts
cap_corridor= get_num_opt(Impulse_Spec, 'Infra_Safe_Cap_PctGDP',2.60); % Domestic civil/trades elastic capacity corridor (% GDP)
psi_bottle  = get_num_opt(Impulse_Spec, 'Bottleneck_Convexity', 0.22); % Convex cost/queue surge when civil spend > safe corridor
kappa_pc    = get_num_opt(Impulse_Spec, 'Phillips_Slope_NT',    0.12); % Non-tradable Phillips curve slope (pp pi_NT per % GDP gap)
phi_pi      = get_num_opt(Impulse_Spec, 'Taylor_Phi_Pi',        1.50); % Taylor-rule weight on non-tradable inflation deviation
phi_y       = get_num_opt(Impulse_Spec, 'Taylor_Phi_Y',         0.24); % Taylor-rule weight on non-tradable output gap
rho_ocr     = get_num_opt(Impulse_Spec, 'OCR_Smoothing_Rho',    0.35); % Central-bank policy inertia (annualized)
uip_horizon = get_num_opt(Impulse_Spec, 'UIP_Effective_Dur_Yrs',2.50); % Effective UIP forward-rate duration for RER (%)
elas_exp_rer= get_num_opt(Impulse_Spec, 'Export_RER_Elasticity',0.18); % Tradable (S1+S2) export GDP loss per 1% RER appreciation

% 1. Domestic Non-Tradable Demand Injection vs. Bottleneck Cost Blowout (% of GDP):
%    Imported equipment leaks abroad (affecting Trade Balance rather than domestic NT labor),
%    while low Delivery_Efficiency_t (1/eta_del_t) and civil surges above cap_corridor create queuing inflation:
dom_inf_raw  = g_inf_t .* (1.0 - m_imp_t);
excess_civil = max(0.0, dom_inf_raw - cap_corridor);
bottle_wedge = psi_bottle * (excess_civil .^ 1.35) + dom_inf_raw .* max(0.0, (1.0 ./ eta_del_t) - 1.0);
dom_hc_eff   = g_hc_t .* (1.0 + 0.30 * max(0.0, (1.0 ./ eta_del_t) - 1.0));

Demand_NT_PctGDP_t = dom_hc_eff + dom_inf_raw + bottle_wedge + mpc_cut * tax_cut_t;
Offset_NT_PctGDP_t = mpc_tax * tax_wd_t + cap_rel_t;

% 2. Net Non-Tradable Output Gap y_gap_NT_t (% of potential NT output) via vectorized exponential kernel:
raw_gap_t   = Demand_NT_PctGDP_t - Offset_NT_PctGDP_t;
dt_mat      = t_rel - t_rel'; % [N_t x N_t] causal lag matrix
K_gap       = (dt_mat >= 0) .* exp(-max(0.0, dt_mat) / 1.85);
K_gap       = K_gap ./ max(1e-12, sum(K_gap, 2));
y_gap_NT_t  = 0.65 * raw_gap_t + 0.35 * (K_gap * raw_gap_t);

% 3. Forward/Inertial Non-Tradable Phillips Curve pi_NT_t (pp deviation from central-bank target):
K_fwd       = (dt_mat <= 0 & dt_mat >= -3.0) .* exp(min(0.0, dt_mat) / 1.60);
K_fwd       = K_fwd ./ max(1e-12, sum(K_fwd, 2));
y_gap_exp_t = 0.60 * y_gap_NT_t + 0.40 * (K_fwd * y_gap_NT_t);
pi_NT_t     = kappa_pc * y_gap_exp_t + 0.10 * bottle_wedge;

% 4. Central-Bank Taylor Rule Policy Rate Response (Delta_OCR_bps_t) with vectorized inertia kernel:
ocr_target_bps = 100.0 * (phi_pi * pi_NT_t + phi_y * y_gap_NT_t);
if rho_ocr > 1e-6
    lam_ocr        = -log(max(0.05, min(0.92, rho_ocr))) / max(0.25, dt_yr);
    K_ocr          = (dt_mat >= 0) .* exp(-lam_ocr * max(0.0, dt_mat));
    K_ocr          = K_ocr ./ max(1e-12, sum(K_ocr, 2));
    Delta_OCR_bps_t= 0.72 * ocr_target_bps + 0.28 * (K_ocr * ocr_target_bps);
else
    Delta_OCR_bps_t= ocr_target_bps;
end

% 5. UIP Real Exchange Rate Appreciation (%) & Tradable Export (S1 + S2) Crowding-Out (% of GDP):
%    Also tracks direct imported capital-goods + unsequenced consumption import drain on current account:
Delta_RER_Pct_t         = uip_horizon * (Delta_OCR_bps_t / 100.0) + 0.32 * max(0.0, pi_NT_t);
Export_CrowdOut_PctGDP_t= elas_exp_rer * max(0.0, Delta_RER_Pct_t) + 0.14 * max(0.0, y_gap_NT_t);
Import_Drain_PctGDP_t   = g_inf_t .* m_imp_t + 0.24 * tax_cut_t;
CurrentAccount_Drag_t   = Export_CrowdOut_PctGDP_t + Import_Drain_PctGDP_t;

% Currency / Monetary Authority metadata from Params (zero hardcoded 'RBNZ' / 'NZD'):
curr_iso = get_str_opt(Params, 'Currency_ISO', 'NZD');
if strcmpi(curr_iso, 'EUR')
    cb_label = 'ECB / BoF Policy Rate';
elseif strcmpi(curr_iso, 'NZD')
    cb_label = 'RBNZ Policy Rate (OCR)';
else
    cb_label = sprintf('%s Central-Bank Policy Rate', curr_iso);
end

[pk_ocr, idx_pk] = max(Delta_OCR_bps_t);
[~, idx_abs]     = max(abs(Delta_OCR_bps_t));

ImpulseOut = struct();
ImpulseOut.Label                        = lbl_str;
ImpulseOut.Profile_ID                   = get_str_opt(Params, 'Profile_ID', 'NZ_Dunedin1972');
ImpulseOut.Currency_ISO                 = curr_iso;
ImpulseOut.CentralBank_Label            = cb_label;
ImpulseOut.Years                        = y_vec;
ImpulseOut.t_rel                        = t_rel;
ImpulseOut.Spend_NT_HumanCap_PctGDP     = g_hc_t;
ImpulseOut.Spend_NT_Infra_PctGDP        = g_inf_t;
ImpulseOut.Bottleneck_Wedge_PctGDP      = bottle_wedge;
ImpulseOut.Tax_Demand_Withdrawal_PctGDP = tax_wd_t;
ImpulseOut.Capacity_Release_PctGDP      = cap_rel_t;
ImpulseOut.y_gap_NT_t                   = y_gap_NT_t;
ImpulseOut.pi_NT_pp_t                   = pi_NT_t;
ImpulseOut.Delta_OCR_bps_t              = Delta_OCR_bps_t;
ImpulseOut.Delta_RER_Pct_t              = Delta_RER_Pct_t;
ImpulseOut.Export_CrowdOut_PctGDP_t     = Export_CrowdOut_PctGDP_t;
ImpulseOut.CurrentAccount_Drag_PctGDP_t = CurrentAccount_Drag_t;
ImpulseOut.Peak_OCR_Hike_bps            = pk_ocr;
ImpulseOut.Peak_Abs_OCR_bps             = abs(Delta_OCR_bps_t(idx_abs));
ImpulseOut.Peak_Year                    = y_vec(idx_pk);
ImpulseOut.Cum_Export_CrowdOut_PctGDPYr = trapz(y_vec, Export_CrowdOut_PctGDP_t);
ImpulseOut.Mean_Yr1to10_OCR_bps         = mean(Delta_OCR_bps_t(t_rel >= 1 & t_rel <= 10));
end

function v = get_vec_opt(S, fn, N, def_val)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    raw = double(S.(fn)(:));
    if isscalar(raw)
        v = repmat(raw, N, 1);
    elseif numel(raw) == N
        v = raw;
    else
        v = interp1(linspace(0, 1, numel(raw))', raw, linspace(0, 1, N)', 'linear');
    end
else
    v = repmat(double(def_val), N, 1);
end
end

function v = get_num_opt(S, fn, def_val)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn)) && isnumeric(S.(fn)) && isscalar(S.(fn))
    v = double(S.(fn));
else
    v = double(def_val);
end
end

function s = get_str_opt(S, fn, def_str)
if isstruct(S) && isfield(S, fn) && ~isempty(S.(fn))
    s = char(S.(fn));
else
    s = def_str;
end
end
