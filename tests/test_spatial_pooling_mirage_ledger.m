function test_spatial_pooling_mirage_ledger()
%% WAVE SS2 UNIT TEST: 5x5 SPATIAL SLACK LEDGER, SPATIAL POOLING MIRAGE & FISCAL FEDERALISM
% File: tests/test_spatial_pooling_mirage_ledger.m

Ensure_Workbench_Initialized;

fprintf('[TEST] Wave SS2 5x5 Spatial Slack Matrix, Mirage 3, Phi_5(5) Federalism & Commutation...\n');

Base_Before = Compute_Shock_Cascade_And_Ratchet_Ledger('NZ_Dunedin1972', ...
    struct('Mode', 'ALL', 'Write_CSV', false));

tmp_dir = tempname();
mkdir(tmp_dir);
Out5 = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972', ...
    struct('Spatial_Mode', '5reg', 'Write_CSV', true, 'OutputDir', tmp_dir));
Out4 = Compute_Historical_Shock_Validation_Ledger('NZ_Dunedin1972', ...
    struct('Spatial_Mode', '4reg', 'Write_CSV', false));

SL5  = Out5.Spatial_Slack_Ledger;
SL4  = Out4.Spatial_Slack_Ledger;
T43  = Out5.Table43;
T43B = Out5.Table43B;
FF   = SL5.Fiscal_Federalism_Phi5;

%% 1. Strict Table 43 Backward Invariance (6x47) & Table 43B Mirage 3 Expansion (6x34)
assert(size(T43, 1) == 6 && size(T43, 2) == 47, 'Table 43 must remain strictly 6x47.');
assert(size(T43B, 1) == 6 && size(T43B, 2) == 34, 'Table 43B must be 6x34 with Mirage 3 columns.');
fid43b = fopen(Out5.CSV_Path_Table43B, 'r');
assert(fid43b > 0, 'Table 43B CSV file missing.');
hdr_line = fgetl(fid43b);
fclose(fid43b);
assert(~isempty(strfind(hdr_line, 'SubCell_Jensen_Mult')) && ...
       ~isempty(strfind(hdr_line, 'Bellman_Envelope_Divergence_Max')), ...
    'Table 43B CSV header missing Mirage 3 columns.');

%% 2. [6 x 5 x 5] Bounds, Sub-Cell Mixture Conservation, Sequential Carryover & 2026 Closure
assert(all(SL5.S_Pre_6x5x5(:) >= 0.0 & SL5.S_Pre_6x5x5(:) <= 1.0), 'S_Pre_6x5x5 out of [0, 1].');
assert(all(SL5.S_Trough_6x5x5(:) >= 0.0 & SL5.S_Trough_6x5x5(:) <= 1.0), 'S_Trough_6x5x5 out of [0, 1].');
assert(all(SL5.S_Post_6x5x5(:) >= 0.0 & SL5.S_Post_6x5x5(:) <= 1.0), 'S_Post_6x5x5 out of [0, 1].');
assert(all(SL5.S_Trough_6x5x5(:) <= SL5.S_Post_6x5x5(:) + 1e-15) && ...
       all(SL5.S_Post_6x5x5(:) <= SL5.S_Pre_6x5x5(:) + 1e-15), ...
    'Regional trough <= post <= pre monotonicity breached.');
assert(SL5.Max_SubCell_Mixture_Resid < 1e-14, ...
    sprintf('Two-zone sub-cell mixture conservation breached (resid = %.3e).', SL5.Max_SubCell_Mixture_Resid));
assert(SL5.Max_Regional_Carryover_Resid == 0.0, ...
    'Sequential regional carryover S_pre(e+1,r,k) == S_post(e,r,k) must hold at 0-ULP.');
assert(SL5.Max_National_Mass_Resid < 1e-14, ...
    sprintf('National mass conservation breached (resid = %.3e).', SL5.Max_National_Mass_Resid));
assert(SL5.SS0_2026_Spatial_Closure_Resid < 1e-14, ...
    '2026 population-weighted spatial slack failed to close onto S_SS0_Init_5.');

%% 3. Jensen Convexity & Empirical Spatial Pooling Mirage Signatures
assert(all(SL5.M_Pin_5Reg_Trough_6 >= SL5.M_Pool_Trough_6 - 1e-14), 'Jensen M_pin5 >= M_pool violated.');
assert(all(SL5.M_Pin_SubCell_Trough_6 >= SL5.M_Pin_5Reg_Trough_6 - 1e-14), 'Jensen M_pinSub >= M_pin5 violated.');
assert(all(SL5.Spatial_Hollowing_Post_6x5(:) >= -1e-14), 'Effective convex slack hollowing must be >= 0.');

% Event 1 (GFC_2008): Diffuse macro shock -> no spatial mirage flag, near-unity Jensen gap (< 1.02x)
assert(SL5.Spatial_Pooling_Mirage_Flag_6(1) == 0 && SL5.SubCell_Jensen_Mult_6(1) < 1.02, ...
    'Diffuse GFC_2008 shock must have Mirage_Flag == 0 and SubCell_Jensen_Mult < 1.02x.');

% Event 2 (ChCh_2011): Localized Large seismic strike -> sub-cell exposes intra-Large island dilution
assert(strcmp(SL5.Epicentre_Region_ID_6{2}, 'Large'), 'ChCh_2011 epicentre must be Large.');
assert(SL5.Jensen_Amplification_Mult_6(2) > 1.20 && ...
       SL5.SubCell_Jensen_Mult_6(2) > SL5.Jensen_Amplification_Mult_6(2) + 0.08 && ...
       SL5.Max_Local_Trough_Gate_6(2) > 5.0, ...
    'ChCh_2011 failed 5reg->SubCell Jensen lift or epicentre gate (>5.0).');

% Event 3 (Kaikoura_Wlg_2016): Nationally GREEN, locally AMBER or RED (Mirage_Flag == 1)
assert(strcmp(SL5.National_Telemetry_Band_6{3}, 'GREEN') && ...
       SL5.Spatial_Pooling_Mirage_Flag_6(3) == 1 && ...
       SL5.Max_Local_Trough_Gate_6(3) > 2.5, ...
    'Kaikoura_Wlg_2016 must expose GREEN national -> AMBER/RED local Spatial Pooling Mirage.');

% Event 5 (Gabrielle_2023): Nationally GREEN, Rural_North S1/S2 floor == 0.000, LOCAL RED COLLAPSE
assert(strcmp(SL5.National_Telemetry_Band_6{5}, 'GREEN') && ...
       strcmp(SL5.Max_Local_Band_6{5}, 'RED') && ...
       SL5.Spatial_Pooling_Mirage_Flag_6(5) == 1, ...
    'Gabrielle_2023 must expose GREEN national -> LOCAL RED Spatial Pooling Mirage.');
assert(strcmp(SL5.Epicentre_Region_ID_6{5}, 'Rural_North') && ...
       SL5.Epicentre_Min_S1S2_Trough_6(5) == 0.0 && ...
       SL5.Epicentre_SubCell_Min_S1S2_6(5) == 0.0, ...
    'Gabrielle_2023 Rural_North S1/S2 trough must hit 0.000.');
assert(SL5.Max_Local_Trough_Gate_6(5) > 10.0 && SL5.SubCell_Jensen_Mult_6(5) > 1.45, ...
    'Gabrielle_2023 failed epicentre pole gate (>10.0) or SubCell Jensen amplification (>1.45x).');
assert(SL5.Epicentre_S1S2_Rebuild_Ratio_6(5) < Out5.Balance_Sheet.Rebuild_Ratio_6(5), ...
    'Gabrielle_2023 Rural_North S1/S2 rebuild ratio must lag national scalar rebuild ratio.');

% Event 6 (Hormuz_Closure): Post-Gabrielle hollowed Rural_North crosses AMBER -> LOCAL RED
assert(strcmp(SL5.National_Telemetry_Band_6{6}, 'AMBER') && ...
       strcmp(SL5.Max_Local_Band_6{6}, 'RED') && ...
       SL5.Spatial_Pooling_Mirage_Flag_6(6) == 1, ...
    'Hormuz_Closure should expose AMBER national -> LOCAL RED carryover vulnerability.');

%% 4. Phi_5(5) Emergency Fiscal Federalism Monotonicity (StandAlone >= Hybrid_SS0 >= NationalGrant_SS1)
assert(all(FF.M_Pin_Local_StandAlone_6 >= FF.M_Pin_Hybrid_CoFunding_SS0_6 - 1e-14) && ...
       all(FF.M_Pin_Hybrid_CoFunding_SS0_6 >= FF.M_Pin_National_Grant_SS1_6 - 1e-14), ...
    'Emergency fiscal-federalism monotonicity (StandAlone >= Hybrid >= NationalGrant) breached.');
assert(any(FF.Local_StandAlone_Penalty_Mult_6 > 1.01), ...
    'Devolved stand-alone S5 regime must strictly amplify pinned stress on localized shocks.');
assert(max(max(abs(FF.S5_Post_Reg5_NationalGrant_6x5 - Out5.Balance_Sheet.S_Post_6x5(:, 5)))) < 1e-14, ...
    'Under Phi_5(5) = 1.0, S5 must remain spatially pooled across all 5 regions.');
assert(all(FF.Epicentre_S1S2_Post_StandAlone_6 <= FF.Epicentre_S1S2_Post_National_6 + 1e-14) && ...
       any(FF.Epicentre_S1S2_Post_StandAlone_6 < FF.Epicentre_S1S2_Post_National_6 - 1e-4), ...
    'Binding local S5 covenants under StandAlone must leave lower post-rebuild epicentre S1/S2 physical stock.');
assert(SL5.HalfLife_Effective_Yrs_6x5(2, 4) > SL5.HalfLife_Phys_Yrs_6x5(2, 4) * 1.5 && ...
       SL5.HalfLife_Effective_Yrs_6x5(5, 1) > SL5.HalfLife_Phys_Yrs_6x5(5, 1) * 1.5, ...
    'Three-factor effective half-life must stretch ChCh_2011 Large and Gabrielle_2023 Rural_North beyond physical floor.');
assert(SL5.Bellman_Envelope_Divergence_Max_6(2) > 0.0 && SL5.Bellman_Envelope_Divergence_Max_6(3) > 0.0, ...
    'Contemporaneous sub-cell drift must expose non-zero spatial divergence on ChCh_2011 and Kaikoura_Wlg_2016.');
assert(all(SL5.OffBalanceSheet_Camouflage.Cumulative_Rates_Surcharge_StandAlone_PctRegGDPYr_6x5(:, 1) >= ...
           SL5.OffBalanceSheet_Camouflage.Cumulative_Rates_Surcharge_HybridSS0_PctRegGDPYr_6x5(:, 1) - 1e-14), ...
    'Off-balance-sheet local rates extraction monotonicity breached.');

%% 5. Spatially Uniform Shock Limit (Exact Collapse to National Pooled Scalar & Zero Mirage Flags)
w5_row  = SL5.Pop_Weights_5(:)';
SL_Unif = Compute_Spatial_Slack_And_Mirage_Ledger( ...
    'NZ_Dunedin1972', [], [], [], T43.Telemetry_Band_At_SPre, struct( ...
    'Spatial_Mode',                 '5reg', ...
    'Event_Reg5_Share_Override',    repmat(w5_row, 6, 1), ...
    'Event_SubCell_Share_Override', ones(6, 5), ...
    'Event_Rebuild_Focus_Override', ones(6, 5)));
assert(max(abs(SL_Unif.Jensen_Amplification_Mult_6 - 1.0)) < 1e-13 && ...
       max(abs(SL_Unif.SubCell_Jensen_Mult_6 - 1.0)) < 1e-13, ...
    'Uniform regional shock shares must yield 5reg & SubCell Jensen_Mult == 1.0 (< 1e-13).');
assert(max(abs(SL_Unif.Mean_Spatial_Hollowing_Post_6)) < 1e-13, ...
    'Uniform regional shock shares must yield zero spatial hollowing (< 1e-13).');
assert(all(SL_Unif.Spatial_Pooling_Mirage_Flag_6 == 0), ...
    'Uniform regional shock shares must produce zero Spatial_Pooling_Mirage_Flag triggers.');

%% 6. 4-Region vs 5-Region Spatial Commutation (< 1e-13) & Enable_Resilience = false 0-ULP Gate
DS5       = Load_Empirical_Profile('NZ_Dunedin1972', '5reg');
Topo5     = Resolve_Region_Topology(DS5);
m4_from_5 = Aggregate_Rural_Regions(SL5.M_Reg5_Trough_6x5, Topo5, 'mean4', 2);
assert(max(abs(m4_from_5(:) - SL4.M_Trough_Active_6xR(:))) < 1e-13, ...
    '5reg -> 4reg Aggregate_Rural_Regions gate rollup commutation exceeded 1e-13.');
assert(max(abs(SL5.M_Pin_5Reg_Trough_6 - SL4.M_Pin_5Reg_Trough_6)) < 1e-13 && ...
       max(abs(SL5.M_Pin_SubCell_Trough_6 - SL4.M_Pin_SubCell_Trough_6)) < 1e-13, ...
    '4reg vs 5reg pinned gate invariance mismatch.');
assert(max(abs(SL5.Bellman_Envelope_Divergence_Max_6 - SL4.Bellman_Envelope_Divergence_Max_6)) < 1e-13, ...
    '4reg vs 5reg Bellman_Envelope_Divergence_Max_6 mismatch.');

SL_Off = Compute_Spatial_Slack_And_Mirage_Ledger('NZ_Dunedin1972', ...
    struct('Enable_Resilience', false));
assert(max(abs(SL_Off.M_Pool_Trough_6 - 1.0)) == 0.0 && ...
       max(abs(SL_Off.M_Pin_5Reg_Trough_6 - 1.0)) == 0.0 && ...
       max(abs(SL_Off.M_Pin_SubCell_Trough_6 - 1.0)) == 0.0 && ...
       max(abs(SL_Off.Max_Local_Trough_Gate_6 - 1.0)) == 0.0 && ...
       max(abs(SL_Off.Bellman_Envelope_Divergence_Max_6)) == 0.0, ...
    'Enable_Resilience = false must collapse all spatial gates to 1.0 and Bellman drift to 0.0 at 0-ULP.');

%% 7. Tables 38-40 0-ULP Invariance & Zero-Magic-Number Literal Audit on Ledger Source
Base_After = Compute_Shock_Cascade_And_Ratchet_Ledger('NZ_Dunedin1972', ...
    struct('Mode', 'ALL', 'Write_CSV', false));
assert(isequal(Base_Before.Table38.Cascaded_Fiscal_PctGDP, Base_After.Table38.Cascaded_Fiscal_PctGDP), ...
    '0-ULP regression on Table 38.');
assert(isequal(Base_Before.Table39.Lambda_RED_SS2, Base_After.Table39.Lambda_RED_SS2), ...
    '0-ULP regression on Table 39.');
assert(isequal(Base_Before.Table40.Resilience_OptionValue_Flow_CE_pp, Base_After.Table40.Resilience_OptionValue_Flow_CE_pp), ...
    '0-ULP regression on Table 40.');

igw_root    = fileparts(fileparts(mfilename('fullpath')));
ledger_path = fullfile(igw_root, 'src', 'ledgers', 'Compute_Spatial_Slack_And_Mirage_Ledger.m');
audit_ledger_no_magic_floats(ledger_path, [0, 1, 2, 10, 100, 1e-6, 1e-9, 1e-12, 1e-13, 1e-14, 1e-15]);

delete(Out5.CSV_Path);
delete(Out5.CSV_Path_Table43B);
rmdir(tmp_dir);

fprintf('  [SUMMARY] Table 43B Mirage 3 Telemetry (NZ_Dunedin1972):\n');
for e = 1:6
    fprintf('    %-17s | Nat=%-5s -> Loc=%-5s (Mirage=%d | %-11s) | S_ep=%.3f | M_pool=%.2f | 5Reg=%.2fx | SubCell=%.2fx | M_ep=%.2f | Phi5Pen=%.2fx | Drift=%.2f (%s)\n', ...
        T43B.Event_ID{e}, T43B.National_Telemetry_Band{e}, T43B.Max_Local_Telemetry_Band{e}, ...
        T43B.Spatial_Pooling_Mirage_Flag(e), T43B.Epicentre_Region_ID{e}, ...
        T43B.Epicentre_SubCell_Min_S1S2_Trough(e), T43B.M_Pool_Trough_Gate(e), ...
        T43B.Jensen_5Reg_Mult(e), T43B.SubCell_Jensen_Mult(e), ...
        T43B.Max_Local_Trough_Gate(e), FF.Local_StandAlone_Penalty_Mult_6(e), ...
        T43B.Bellman_Envelope_Divergence_Max(e), SL5.Bellman_Envelope_Status_6{e});
end
fprintf('[PASS] test_spatial_pooling_mirage_ledger: All 5x5 conservation, Mirage 3, Phi_5(5) & literal audits passed.\n');
end

function audit_ledger_no_magic_floats(fpath, allowed_vals)
fid = fopen(fpath, 'r');
assert(fid > 0, sprintf('Could not open %s for literal audit.', fpath));
raw = char(fread(fid, '*uint8')');
fclose(fid);

lines = strsplit(strrep(raw, sprintf('\r\n'), sprintf('\n')), sprintf('\n'));
for i = 1:numel(lines)
    ln = lines{i};
    t  = strtrim(ln);
    if isempty(t) || t(1) == '%'
        continue;
    end
    ln_clean = strip_strings_and_comments_local(ln);
    matches  = regexp(ln_clean, '(?<![A-Za-z0-9_])([0-9]+\.[0-9]+([eE][+-]?[0-9]+)?|[0-9]+[eE][+-]?[0-9]+)(?![A-Za-z0-9_])', 'match');
    for m = 1:numel(matches)
        val = str2double(matches{m});
        if ~any(abs(val - allowed_vals) <= 1e-15 * max(1.0, allowed_vals))
            error('IGWelfare:MagicLiteralDetected', ...
                'Unapproved floating-point literal "%s" on line %d of %s.', matches{m}, i, fpath);
        end
    end
end
end

function out = strip_strings_and_comments_local(ln)
out    = ln;
in_str = false;
n      = numel(ln);
k      = 1;
while k <= n
    ch = ln(k);
    if ~in_str
        if ch == '%'
            out = out(1:(k - 1));
            return;
        elseif ch == ''''
            is_transpose = (k > 1) && ~isempty(regexp(ln(k - 1), '[A-Za-z0-9_.)\]}]', 'once'));
            if ~is_transpose
                in_str = true;
                out(k) = ' ';
            end
        end
    else
        out(k) = ' ';
        if ch == ''''
            if k < n && ln(k + 1) == ''''
                out(k + 1) = ' ';
                k = k + 1;
            else
                in_str = false;
            end
        end
    end
    k = k + 1;
end
end
