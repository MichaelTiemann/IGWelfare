function test_spatial_slack_spec()
%% WAVE SS1 UNIT TEST: SPATIALLY PINNED 5x5 SLACK SCHEMA, SUB-CELL MASS CONSERVATION & LITERAL AUDIT
% File: tests/test_spatial_slack_spec.m

setup_igw_paths();

fprintf('[TEST] Wave SS1 Spatial Slack Schema, Matrix Gates, Sub-Cell Conservation & Literal Audit...\n');

profiles = {'NZ_Dunedin1972', 'NZ_GUiNZ2009', 'FI_FBC1987', 'FI_Peruskoulu1967'};

for kp = 1:numel(profiles)
    pid = profiles{kp};
    DS5 = Load_Empirical_Profile(pid, '5reg');
    RS  = Load_Resilience_And_Shock_Spec(DS5);
    SG  = RS.Slack;

    % 1. Spatial fungibility & emergency fiscal-federalism regime ordering:
    phi5 = RS.Spatial_Fungibility_Phi_5;
    assert(isequal(size(phi5), [1, 5]) && all(phi5 >= 0.0) && all(phi5 <= 1.0), ...
        sprintf('Spatial_Fungibility_Phi_5 out of [0,1]^5 bounds for %s.', pid));
    assert(phi5(1) == 0.0 && phi5(2) == 0.0 && phi5(5) == 1.0, ...
        sprintf('Expected S1/S2 pinned (0) and Crown S5 pooled reference (1) for %s.', pid));
    assert(SG.Phi5_S5_Local_StandAlone >= 0.0 && ...
           SG.Phi5_S5_Local_StandAlone <= SG.Phi5_S5_Hybrid_CoFunding_SS0 && ...
           SG.Phi5_S5_Hybrid_CoFunding_SS0 <= SG.Phi5_S5_National_Grant_SS1 && ...
           SG.Phi5_S5_National_Grant_SS1 <= 1.0, ...
        sprintf('Phi5 fiscal-sharing ordering breached for %s.', pid));
    assert(SG.Bellman_Envelope_Warn_RelDrift > 0.0 && ...
           SG.Bellman_Envelope_Recalib_RelDrift > SG.Bellman_Envelope_Warn_RelDrift, ...
        sprintf('Bellman envelope threshold ordering breached for %s.', pid));

    % 2. Matrix gate [5 x 5] parity, exact inverse round-trip, & strict Jensen convexity:
    Topo5 = Resolve_Region_Topology(DS5);
    w_reg = double(Topo5.Pop_Shares(:)) / sum(double(Topo5.Pop_Shares(:)));
    S_unif_5x5 = repmat(double(SG.S_SS0_Init_5(:)'), 5, 1);
    M_unif_5x5 = RS.Eval_Gate_Fn(S_unif_5x5);
    assert(max(abs(M_unif_5x5(:) - 1.0)) < 1e-14, ...
        sprintf('Matrix gate at uniform S_SS0 must equal 1.0 for %s.', pid));

    S_het_5x5 = [ ...
        0.00, 0.00, 0.22, 0.25, 0.30; ...
        0.52, 0.58, 0.44, 0.38, 0.46; ...
        0.24, 0.30, 0.34, 0.32, 0.40; ...
        0.48, 0.52, 0.42, 0.36, 0.44; ...
        0.50, 0.54, 0.42, 0.36, 0.45];
    M_het_5x5 = RS.Eval_Gate_Fn(S_het_5x5);
    for r = 1:5
        assert(max(abs(M_het_5x5(r, :) - RS.Eval_Gate_Fn(S_het_5x5(r, :)))) < 1e-15, ...
            sprintf('Matrix vs row gate mismatch on row %d for %s.', r, pid));
    end
    S_rec_5x5 = RS.Eval_Inverse_Gate_Fn(M_het_5x5);
    assert(max(abs(S_rec_5x5(:) - S_het_5x5(:))) < 1e-13, ...
        sprintf('Inverse gate round-trip failed for %s.', pid));

    S_bar_1x5 = w_reg' * S_het_5x5;
    M_pin_1x5 = w_reg' * M_het_5x5;
    M_pool_1x5 = RS.Eval_Gate_Fn(S_bar_1x5);
    S_eff_1x5 = RS.Eval_Inverse_Gate_Fn(M_pin_1x5);
    assert(all(M_pin_1x5 > M_pool_1x5) && all(S_eff_1x5 < S_bar_1x5), ...
        sprintf('Strict Jensen convexity (M_pin > M_pool and S_eff < S_bar) failed for %s.', pid));
end

%% 3. Historical Event Spatial Shares, 4reg/5reg Commutation & Two-Zone Sub-Cell Mass Conservation
DS_NZ5   = Load_Empirical_Profile('NZ_Dunedin1972', '5reg');
Topo_NZ5 = Resolve_Region_Topology(DS_NZ5);
RS_NZ    = Load_Resilience_And_Shock_Spec(DS_NZ5);
Hist_NZ  = Load_Historical_Shock_Events(DS_NZ5);
Hist_GUI = Load_Historical_Shock_Events('NZ_GUiNZ2009');

assert(strcmp(Hist_NZ.Digest, Hist_GUI.Digest), 'NZ_GUiNZ2009 must inherit historical shock YAML digest.');
assert(isequal(size(Hist_NZ.Event_Reg5_Share_6x5), [6, 5]), 'Expected 6x5 Event_Reg5_Share_6x5.');
assert(max(abs(sum(Hist_NZ.Event_Reg5_Share_6x5, 2) - 1.0)) < 1e-12, 'Event_Reg5_Share rows must sum to 1.');
assert(all(Hist_NZ.Event_SubCell_Pop_Share_6x5(:) > 0.0 & Hist_NZ.Event_SubCell_Pop_Share_6x5(:) <= 1.0), ...
    'Event_SubCell_Pop_Share_6x5 must lie in (0, 1].');
assert(all(Hist_NZ.Event_Reg5_Rebuild_Focus_6x5(:) > 0.0), 'Event_Reg5_Rebuild_Focus_6x5 must be > 0.');
for e = 1:Hist_NZ.N_Events
    assert(~isempty(Hist_NZ.Spatial_Source_Anchors{e}), sprintf('Empty Spatial_Source_Anchor on event %d.', e));
end

% Verify 5-to-4 additive rollup commutation via Aggregate_Rural_Regions:
reg4_rollup = Aggregate_Rural_Regions(Hist_NZ.Event_Reg5_Share_6x5, Topo_NZ5, 'sum4', 2);
assert(max(abs(reg4_rollup(:) - Hist_NZ.Event_Reg4_Share_6x4(:))) < 1e-15, ...
    '5-to-4 additive rollup commutation failed on Event_Reg5_Share_6x5.');

% Verify two-zone sub-cell incidence mass conservation across all 6 events & all 3 Phi_5(5) regimes:
w5 = double(Topo_NZ5.Pop_Shares(:));
w5 = w5 / sum(w5);
phi_base = RS_NZ.Spatial_Fungibility_Phi_5;
phi5_grid = [RS_NZ.Slack.Phi5_S5_Local_StandAlone, ...
             RS_NZ.Slack.Phi5_S5_Hybrid_CoFunding_SS0, ...
             RS_NZ.Slack.Phi5_S5_National_Grant_SS1];

for km = 1:numel(phi5_grid)
    phi_vec = [phi_base(1:4), phi5_grid(km)];
    for e = 1:Hist_NZ.N_Events
        sig_5 = Hist_NZ.Event_Reg5_Share_6x5(e, :)';
        alp_5 = Hist_NZ.Event_SubCell_Pop_Share_6x5(e, :)';

        I_sub_5x5  = (sig_5 ./ (w5 .* alp_5)) * (1.0 - phi_vec) + ones(5, 1) * phi_vec;
        I_comp_5x5 = ones(5, 1) * phi_vec;
        I_cell_5x5 = alp_5 .* I_sub_5x5 + (1.0 - alp_5) .* I_comp_5x5;
        I_dir_5x5  = (sig_5 ./ w5) * (1.0 - phi_vec) + ones(5, 1) * phi_vec;

        assert(max(abs(I_cell_5x5(:) - I_dir_5x5(:))) < 1e-14, ...
            'Sub-cell mixture failed within-region expectation identity.');
        nat_mass_1x5 = w5' * I_cell_5x5;
        assert(max(abs(nat_mass_1x5 - 1.0)) < 1e-14, ...
            'Two-zone sub-cell incidence breached national mass conservation.');
    end
end

%% 4. Automated Zero-Magic-Number Literal Audit on Loader Source Files
loader_files = { ...
    fullfile('src', 'data', 'Load_Resilience_And_Shock_Spec.m'), ...
    fullfile('src', 'data', 'Load_Historical_Shock_Events.m')};
% Includes binary/byte radices (2, 8, 256, 65536, 16777216, 4294967296) used in RFC-1321 MD5:
allowed_floats = [0, 1, 2, 8, 10, 100, 256, 65536, 16777216, 4294967296, ...
                  1e-6, 1e-9, 1e-12, 1e-13, 1e-14, 1e-15];

igw_root = fileparts(fileparts(mfilename('fullpath')));
for kf = 1:numel(loader_files)
    fpath = fullfile(igw_root, loader_files{kf});
    audit_no_magic_floats(fpath, allowed_floats);
end

fprintf('[PASS] test_spatial_slack_spec: All 4 profiles, matrix/inverse gates, sub-cell conservation & literal audits verified.\n');
end

function audit_no_magic_floats(fpath, allowed_vals)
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
    % Quote-aware scanner: blanks string literals before truncating % comments (preserves transpose '):
    ln_clean = strip_strings_and_comments(ln);
    matches = regexp(ln_clean, '(?<![A-Za-z0-9_])([0-9]+\.[0-9]+([eE][+-]?[0-9]+)?|[0-9]+[eE][+-]?[0-9]+)(?![A-Za-z0-9_])', 'match');
    for m = 1:numel(matches)
        val = str2double(matches{m});
        if ~any(abs(val - allowed_vals) <= 1e-15 * max(1.0, allowed_vals))
            error('IGWelfare:MagicLiteralDetected', ...
                'Unapproved floating-point literal "%s" on line %d of %s.', matches{m}, i, fpath);
        end
    end
end
end

function out = strip_strings_and_comments(ln)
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
