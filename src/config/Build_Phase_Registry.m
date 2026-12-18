function Phases = Build_Phase_Registry(Requested_Codes, WorkspaceSnap)
%% BUILD_PHASE_REGISTRY.M
% Assembles a 1xN struct array Phases(1..N) from an explicit WorkspaceSnap struct
% (100% pure / evalin-free) or, when WorkspaceSnap is omitted, from a boundary snapshot
% of the caller/base workspace.
% Supports N = 1 ({'SS0'}), N = 2 ({'SS0','SS1'}), N = 3 ({'SS0','SS1','SS2'}), or more.
%
% Missing phase results are LOGGED, not blocked: if StatDist_SS1 / StatDist_SS2 (...) are not in WorkspaceSnap,
% documented stand-in values are substituted (SS1: G_ece + 0.14, Q_reg x [0.990 ... 0.925], Emig_By_SkillTier x 0.55;
% SS2: G_ece + 0.03, tau_l - 0.025, w_reg x 1.035, Emig_By_SkillTier x 0.80) and the missing variable and every
% stand-in value used are written through IGW_Log (id IGW:PhaseStandIn: warning + igw_run.log line naming phase,
% variable and value). A missing phase always substitutes the stand-ins; there is no switch that turns it into an error.

if nargin < 2 || isempty(WorkspaceSnap)
    WorkspaceSnap = snapshot_base_workspace();
end

if nargin < 1 || isempty(Requested_Codes)
    % Auto-detect available phases in WorkspaceSnap
    Requested_Codes = {'SS0'};
    if has_snap_var(WorkspaceSnap, 'StatDist_SS1') || has_snap_var(WorkspaceSnap, 'StatDist_GE_Endo')
        Requested_Codes{end+1} = 'SS1';
    end
    for k = 2:9
        if has_snap_var(WorkspaceSnap, sprintf('StatDist_SS%d', k))
            Requested_Codes{end+1} = sprintf('SS%d', k); %#ok<AGROW>
        end
    end
    % Default to {'SS0', 'SS1'} if user is running standard 2-panel comparison
    if numel(Requested_Codes) == 1
        Requested_Codes = {'SS0', 'SS1'};
    end
end
if ischar(Requested_Codes) || isstring(Requested_Codes)
    Requested_Codes = cellstr(Requested_Codes);
end

N_phases    = numel(Requested_Codes);
Panel_Chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

% 1. Resolve Baseline (SS0) Anchor first, then resolve Regions from P0.Regions / WorkspaceSnap
[Dist0, Pol0, V0, jDist0, P0, Diag0] = Resolve_SS0_From_Snap(WorkspaceSnap);
if isstruct(P0) && isfield(P0, 'Regions') && ~isempty(P0.Regions)
    def_regs = P0.Regions;
else
    hh_fn = {};
    if isstruct(Dist0)
        hh_fn = fieldnames(Dist0);
    end
    if isempty(hh_fn) && isstruct(P0) && isfield(P0, 'Q_reg') && isstruct(P0.Q_reg)
        hh_fn = fieldnames(P0.Q_reg);
    end
    if isempty(hh_fn) && isstruct(P0) && isfield(P0, 'w_reg') && isstruct(P0.w_reg)
        hh_fn = fieldnames(P0.w_reg);
    end
    hh_fn    = hh_fn(strncmp(hh_fn, 'HH_', 3));
    def_regs = reshape(regexprep(hh_fn, '^HH_', ''), 1, []);
end
Regions = snap_def(WorkspaceSnap, 'Regions', def_regs);

Phases = struct('Code', {}, 'Label', {}, 'Dist', {}, 'Pol', {}, ...
    'V', {}, 'jDist', {}, 'Params', {}, 'Diag', {}, 'Intensity', {});

for p = 1:N_phases
    code = upper(strtrim(Requested_Codes{p}));
    let  = Panel_Chars(min(p, length(Panel_Chars)));

    if strcmp(code, 'T0')
        [DistT0, PolT0, VT0, jDistT0, PT0, DiagT0, lbl_t0] = ...
            Resolve_T0_From_Snap(WorkspaceSnap, let, Dist0, Pol0, V0, jDist0, P0, Diag0, Regions);
        Phases(p).Code      = 'T0';
        Phases(p).Label     = lbl_t0;
        Phases(p).Dist      = DistT0;
        Phases(p).Pol       = PolT0;
        Phases(p).V         = VT0;
        Phases(p).jDist     = jDistT0;
        Phases(p).Params    = PT0;
        Phases(p).Diag      = DiagT0;
        Phases(p).Intensity = -1.0;

    elseif strcmp(code, 'T2009')
        [Dist09, Pol09, V09, jDist09, P09, Diag09, lbl_09] = ...
            Resolve_T2009_From_Snap(WorkspaceSnap, let, Dist0, Pol0, V0, jDist0, P0, Diag0, Regions);
        Phases(p).Code      = 'T2009';
        Phases(p).Label     = lbl_09;
        Phases(p).Dist      = Dist09;
        Phases(p).Pol       = Pol09;
        Phases(p).V         = V09;
        Phases(p).jDist     = jDist09;
        Phases(p).Params    = P09;
        Phases(p).Diag      = Diag09;
        Phases(p).Intensity = -0.5;

    elseif strcmp(code, 'SS0')
        Phases(p).Code      = 'SS0';
        Phases(p).Label     = sprintf('%c. Status Quo Baseline (SS0)', let);
        Phases(p).Dist      = Dist0;
        Phases(p).Pol       = Pol0;
        Phases(p).V         = V0;
        Phases(p).jDist     = jDist0;
        Phases(p).Params    = P0;
        Phases(p).Diag      = Diag0;
        Phases(p).Intensity = 0.0;

    elseif strcmp(code, 'SS1')
        [Dist1, Pol1, V1, jDist1, P1, Diag1] = Resolve_SS1_From_Snap(WorkspaceSnap, Dist0, Pol0, V0, jDist0, P0, Diag0, Regions);
        Phases(p).Code      = 'SS1';
        Phases(p).Label     = sprintf('%c. High-Opportunity Reform + Montessori Mentoring (SS1)', let);
        Phases(p).Dist      = Dist1;
        Phases(p).Pol       = Pol1;
        Phases(p).V         = V1;
        Phases(p).jDist     = jDist1;
        Phases(p).Params    = P1;
        Phases(p).Diag      = Diag1;
        Phases(p).Intensity = 1.0;

    else
        % Generic Phase SSk (SS2, SS3, ...): check WorkspaceSnap or log documented stand-ins
        [DistK, PolK, VK, jDistK, PK, DiagK, intensity_k, label_k] = ...
            Resolve_SSk_From_Snap(WorkspaceSnap, code, let, Phases(max(1, p-1)), Regions);
        Phases(p).Code      = code;
        Phases(p).Label     = label_k;
        Phases(p).Dist      = DistK;
        Phases(p).Pol       = PolK;
        Phases(p).V         = VK;
        Phases(p).jDist     = jDistK;
        Phases(p).Params    = PK;
        Phases(p).Diag      = DiagK;
        Phases(p).Intensity = intensity_k;
    end
end
end

%% --- INTERNAL PURE RESOLVERS (OPERATING STRICTLY ON WORKSPACESNAP) ---
function [Dist0, Pol0, V0, jDist0, P0, Diag0] = Resolve_SS0_From_Snap(S)
if has_snap_var(S, 'StatDist_SS0')
    Dist0  = S.StatDist_SS0;
    Pol0   = snap_def(S, 'Policy_SS0', snap_def(S, 'Policy', struct()));
    V0     = snap_def(S, 'V_SS0',      snap_def(S, 'V', struct()));
    jDist0 = snap_def(S, 'jDist_SS0',  snap_def(S, 'jequaloneDist', struct()));
    P0     = snap_def(S, 'Params_SS0', snap_def(S, 'Params', struct()));
    Diag0  = snap_def(S, 'IG_Diag_SS0',snap_def(S, 'IG_Diagnostics', struct()));
elseif has_snap_var(S, 'StationaryDist_5D_BM')
    Dist0  = S.StationaryDist_5D_BM;
    Pol0   = snap_def(S, 'Policy_5D_BM', snap_def(S, 'Policy', struct()));
    V0     = snap_def(S, 'V_5D_BM',      snap_def(S, 'V', struct()));
    jDist0 = snap_def(S, 'jequaloneDist_5D_BM', snap_def(S, 'jequaloneDist', struct()));
    P0     = snap_def(S, 'Params_SS0',   snap_def(S, 'Params', struct()));
    Diag0  = snap_def(S, 'IG_Diag_5D_BM',snap_def(S, 'IG_Diagnostics', struct()));
elseif has_snap_var(S, 'StatDist_Base')
    Dist0  = S.StatDist_Base;
    Pol0   = snap_def(S, 'Policy_Base', struct());
    V0     = snap_def(S, 'V_Base', struct());
    jDist0 = snap_def(S, 'jequalone_Base', struct());
    P0     = snap_def(S, 'Params_Base', struct());
    Diag0  = snap_def(S, 'IG_Diag_Base', struct());
elseif has_snap_var(S, 'StationaryDist')
    Dist0  = S.StationaryDist;
    Pol0   = snap_def(S, 'Policy_SS0',  snap_def(S, 'Policy', struct()));
    V0     = snap_def(S, 'V_SS0',       snap_def(S, 'V', struct()));
    jDist0 = snap_def(S, 'jDist_SS0',   snap_def(S, 'jequaloneDist', struct()));
    P0     = snap_def(S, 'Params_SS0',  snap_def(S, 'Params', struct()));
    Diag0  = snap_def(S, 'IG_Diag_SS0', snap_def(S, 'IG_Diagnostics', struct()));
else
    error('Build_Phase_Registry: No baseline StationaryDist found in workspace.');
end
end

function [Dist1, Pol1, V1, jDist1, P1, Diag1] = Resolve_SS1_From_Snap(S, Dist0, Pol0, V0, jDist0, P0, Diag0, Regions)
if has_snap_var(S, 'StatDist_SS1')
    Dist1  = S.StatDist_SS1;
    Pol1   = snap_def(S, 'Policy_SS1', snap_def(S, 'Policy_GE_Exo', Pol0));
    V1     = snap_def(S, 'V_SS1',      snap_def(S, 'V_GE_Exo', V0));
    jDist1 = snap_def(S, 'jDist_SS1',  jDist0);
    P1     = snap_def(S, 'Params_SS1', snap_def(S, 'Params_Reform', P0));
    Diag1  = snap_def(S, 'IG_Diag_SS1',Diag0);
elseif has_snap_var(S, 'StatDist_GE_Endo')
    Dist1  = S.StatDist_GE_Endo;
    Pol1   = snap_def(S, 'Policy_GE_Endo', snap_def(S, 'Policy_GE_Exo', Pol0));
    V1     = snap_def(S, 'V_GE_Endo',      snap_def(S, 'V_GE_Exo', V0));
    jDist1 = snap_def(S, 'jequalone_Endo', jDist0);
    P1     = snap_def(S, 'Params_GE',      snap_def(S, 'Params_Reform', P0));
    Diag1  = snap_def(S, 'IG_Diag_Reform', Diag0);
else
    % Parametric fallback from SS0 -- every stand-in value is logged
    IGW_Log('IGW:PhaseStandIn', 'Build_Phase_Registry phase SS1: workspace variable StatDist_SS1 (or StatDist_GE_Endo) is missing; substituting stand-in values, this phase is NOT a solved steady state');
    Dist1 = Dist0; Pol1 = Pol0; V1 = V0; jDist1 = jDist0; P1 = P0;
    [P1.G_ece, G0_sc, G1_sc] = add_scalar_or_ptype(getfield_def(P0, 'G_ece', 0.05), 0.14);
    IGW_Log('IGW:PhaseStandIn', 'Build_Phase_Registry phase SS1: stand-in G_ece = %.4f (SS0 G_ece %.4f%s + 0.14)', G1_sc, G0_sc, absent_note(P0, 'G_ece', '0.05 assumed'));
    Q_mult_pos = [0.990, 0.975, 0.950, 0.925];
    for r_i = 1:length(Regions)
        reg = Regions{r_i}; hk = ['HH_', reg];
        if isfield(P0, 'Q_mult_SS1') && numel(P0.Q_mult_SS1) >= r_i
            qm_val = P0.Q_mult_SS1(r_i);
        elseif strcmpi(reg, 'Urban')
            qm_val = 0.960;
        elseif r_i <= numel(Q_mult_pos)
            qm_val = Q_mult_pos(r_i);
        else
            qm_val = 0.960;
        end
        if isfield(P0, 'Q_reg') && isfield(P0.Q_reg, hk)
            P1.Q_reg.(hk) = P0.Q_reg.(hk) * qm_val;
            IGW_Log('IGW:PhaseStandIn', 'Build_Phase_Registry phase SS1: stand-in Q_reg.%s = SS0 x %.3f = %.4f', hk, qm_val, P1.Q_reg.(hk));
        end
    end
    Diag1 = Diag0;
    if isfield(Diag0, 'Emig_By_SkillTier')
        Diag1.Emig_By_SkillTier = Diag0.Emig_By_SkillTier * 0.55;
        IGW_Log('IGW:PhaseStandIn', 'Build_Phase_Registry phase SS1: stand-in Emig_By_SkillTier = SS0 x 0.55');
    else
        Diag1.Emig_By_SkillTier = [0.02, 0.02, 0.05, 0.06, 0.07, 0.11, 0.12];
        IGW_Log('IGW:PhaseStandIn', 'Build_Phase_Registry phase SS1: stand-in Emig_By_SkillTier = typed [0.02 0.02 0.05 0.06 0.07 0.11 0.12] (no SS0 value)');
    end
end
end

function [DistK, PolK, VK, jDistK, PK, DiagK, intensity_k, label_k] = Resolve_SSk_From_Snap(S, code, let, PrevPhase, Regions)
sd_name = sprintf('StatDist_%s', code);
if has_snap_var(S, sd_name)
    DistK  = S.(sd_name);
    PolK   = snap_def(S, sprintf('Policy_%s', code), PrevPhase.Pol);
    VK     = snap_def(S, sprintf('V_%s', code),      PrevPhase.V);
    jDistK = snap_def(S, sprintf('jDist_%s', code),  PrevPhase.jDist);
    PK     = snap_def(S, sprintf('Params_%s', code), PrevPhase.Params);
    DiagK  = snap_def(S, sprintf('IG_Diag_%s', code),PrevPhase.Diag);
else
    % Parametric preview for SS2 (2050 Debt-Sinking & Dividend Harvest) if not yet solved in VFI
    % -- every stand-in value is logged
    IGW_Log('IGW:PhaseStandIn', 'Build_Phase_Registry phase %s: workspace variable StatDist_%s is missing; substituting stand-in values, this phase is NOT a solved steady state', code, code);
    DistK = PrevPhase.Dist; PolK = PrevPhase.Pol; VK = PrevPhase.V; jDistK = PrevPhase.jDist;
    PK    = PrevPhase.Params;
    [PK.G_ece, G0_sc, GK_sc] = add_scalar_or_ptype(getfield_def(PK, 'G_ece', 0.19), 0.03);
    t0 = getfield_def(PK, 'tau_l', 0.22);
    PK.tau_l = max(0.10, t0 - 0.025); % 2050 Debt-Sinking tax relief
    IGW_Log('IGW:PhaseStandIn', 'Build_Phase_Registry phase %s: stand-in G_ece = %.4f (previous phase G_ece %.4f%s + 0.03)', code, GK_sc, G0_sc, absent_note(PrevPhase.Params, 'G_ece', '0.19 assumed'));
    IGW_Log('IGW:PhaseStandIn', 'Build_Phase_Registry phase %s: stand-in tau_l = %.4f (previous phase tau_l %.4f%s - 0.025, floor 0.10)', code, PK.tau_l, t0, absent_note(PrevPhase.Params, 'tau_l', '0.22 assumed'));
    for r_i = 1:length(Regions)
        reg = Regions{r_i}; hk = ['HH_', reg];
        if isfield(PK, 'w_reg') && isfield(PK.w_reg, hk)
            PK.w_reg.(hk) = PK.w_reg.(hk) * 1.035; % Public infrastructure yield dividend
            IGW_Log('IGW:PhaseStandIn', 'Build_Phase_Registry phase %s: stand-in w_reg.%s = previous phase x 1.035 = %.4f', code, hk, PK.w_reg.(hk));
        end
    end
    DiagK = PrevPhase.Diag;
    if isfield(DiagK, 'Emig_By_SkillTier')
        DiagK.Emig_By_SkillTier = DiagK.Emig_By_SkillTier * 0.80;
        IGW_Log('IGW:PhaseStandIn', 'Build_Phase_Registry phase %s: stand-in Emig_By_SkillTier = previous phase x 0.80', code);
    end
end
intensity_k = getfield_def(PK, 'Reform_Intensity', PrevPhase.Intensity + 0.25);
label_k     = getfield_def(PK, 'Phase_Label', sprintf('%c. Multiphase Dividend & Harvest (%s)', let, code));
end

function [DistT0, PolT0, VT0, jDistT0, PT0, DiagT0, lbl_t0] = Resolve_T0_From_Snap(S, let, Dist0, Pol0, V0, jDist0, P0, Diag0, Regions)
prof_id = getfield_def(P0, 'Profile_ID', 'NZ_Dunedin1972');
SP      = Resolve_Sankey_Priors(prof_id);
if has_snap_var(S, 'StatDist_T0')
    DistT0  = S.StatDist_T0;
    PolT0   = snap_def(S, 'Policy_T0', Pol0);
    VT0     = snap_def(S, 'V_T0',      V0);
    jDistT0 = snap_def(S, 'jDist_T0',  jDist0);
    PT0     = snap_def(S, 'Params_T0', P0);
    DiagT0  = snap_def(S, 'IG_Diag_T0',Diag0);
else
    DistT0 = Dist0; PolT0 = Pol0; VT0 = V0; jDistT0 = jDist0; PT0 = P0;
    PT0.tau_l = SP.tau_l_T0;
    PT0.tau_c = SP.tau_c_T0;
    PT0.tau_k = SP.tau_k_T0;
    PT0.tau_a = 0.000;
    PT0.tau_b = SP.tau_b_T0;
    PT0.G_ece = SP.G_ece_T0;
    dom_r = Regions(~strcmpi(Regions, 'Abroad'));
    for r_i = 1:min(4, numel(dom_r))
        hk = ['HH_', dom_r{r_i}];
        PT0.Q_reg.(hk) = SP.Q_T0_Vec(r_i);
        if isfield(P0, 'K_whanau_base') && isfield(P0.K_whanau_base, hk)
            PT0.K_whanau.(hk) = P0.K_whanau_base.(hk) * SP.K_whanau_T0_Mult;
        end
    end
    DiagT0 = Diag0;
    e3 = SP.Emig_T0_3;
    DiagT0.Emig_By_SkillTier = [e3(1), e3(1), e3(2), e3(2), e3(2), e3(3), e3(3)];
end
lbl_t0 = sprintf('%c. %s', let, SP.T0_Label);
end

function [Dist09, Pol09, V09, jDist09, P09, Diag09, lbl_09] = Resolve_T2009_From_Snap(S, let, Dist0, Pol0, V0, jDist0, P0, Diag0, Regions)
prof_id = getfield_def(P0, 'Profile_ID', 'NZ_Dunedin1972');
SP      = Resolve_Sankey_Priors(prof_id);
if has_snap_var(S, 'StatDist_T2009')
    Dist09  = S.StatDist_T2009;
    Pol09   = snap_def(S, 'Policy_T2009', Pol0);
    V09     = snap_def(S, 'V_T2009',      V0);
    jDist09 = snap_def(S, 'jDist_T2009',  jDist0);
    P09     = snap_def(S, 'Params_T2009', P0);
    Diag09  = snap_def(S, 'IG_Diag_T2009',Diag0);
else
    Dist09 = Dist0; Pol09 = Pol0; V09 = V0; jDist09 = jDist0; P09 = P0;
    P09.tau_l = SP.tau_l_T2009;
    P09.tau_c = SP.tau_c_T2009;
    P09.tau_k = SP.tau_k_T2009;
    P09.tau_a = SP.tau_a_T2009;
    P09.tau_b = SP.tau_b_T2009;
    P09.G_ece = SP.G_ece_T2009;
    dom_r = Regions(~strcmpi(Regions, 'Abroad'));
    for r_i = 1:min(4, numel(dom_r))
        hk = ['HH_', dom_r{r_i}];
        P09.Q_reg.(hk) = SP.Q_T2009_Vec(r_i);
        if isfield(P0, 'K_whanau_base') && isfield(P0.K_whanau_base, hk)
            P09.K_whanau.(hk) = P0.K_whanau_base.(hk) * SP.K_whanau_T2009_Mult;
        end
    end
    Diag09 = Diag0;
    e3 = SP.Emig_T2009_3;
    Diag09.Emig_By_SkillTier = [e3(1), e3(1), e3(2), e3(2), e3(2), e3(3), e3(3)];
end
lbl_09 = sprintf('%c. %s', let, SP.T2009_Label);
end

%% --- BOUNDARY SNAPSHOT & SMALL HELPERS ---
function Snap = snapshot_base_workspace()
% Captures only phase-relevant checkpoint variables from 'base' when caller omits WorkspaceSnap
Snap = struct();
ws_names = evalin('base', 'who');
prefixes = {'StatDist_', 'StationaryDist_', 'Policy_', 'V_', 'jDist_', 'Params_', 'IG_Diag_', 'jequalone_', 'jequaloneDist_'};
exact    = {'Regions', 'StationaryDist', 'Policy', 'V', 'jequaloneDist', 'Params', 'IG_Diagnostics'};
for i = 1:numel(ws_names)
    nm = ws_names{i};
    keep = any(strcmp(nm, exact));
    if ~keep
        for p = 1:numel(prefixes)
            if strncmp(nm, prefixes{p}, length(prefixes{p}))
                keep = true;
                break;
            end
        end
    end
    if keep
        Snap.(nm) = evalin('base', nm);
    end
end
end

function tf = has_snap_var(S, fname)
tf = isstruct(S) && isfield(S, fname);
end

function val = snap_def(S, fname, default_val)
if isstruct(S) && isfield(S, fname)
    val = S.(fname);
else
    val = default_val;
end
end

function val = getfield_def(S, fname, default_val)
if isstruct(S) && isfield(S, fname), val = S.(fname); else, val = default_val; end
end

function note = absent_note(S, fname, msg)
% ' [<msg>]' when S has no field fname (the typed default was used), else ''.
if isstruct(S) && isfield(S, fname), note = ''; else, note = [' [absent: ', msg, ']']; end
end

function [out_val, base_sc, new_sc] = add_scalar_or_ptype(in_val, delta)
if isstruct(in_val)
    fn = fieldnames(in_val);
    out_val = in_val;
    for k = 1:numel(fn)
        out_val.(fn{k}) = in_val.(fn{k}) + delta;
    end
    base_sc = in_val.(fn{1});
    new_sc  = out_val.(fn{1});
else
    base_sc = in_val;
    out_val = in_val + delta;
    new_sc  = out_val;
end
end
