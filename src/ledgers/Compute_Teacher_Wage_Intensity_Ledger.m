function T_Edu = Compute_Teacher_Wage_Intensity_Ledger(Profile_Name, Write_CSV, Out_Dir, Opts)
% COMPUTE_TEACHER_WAGE_INTENSITY_LEDGER  ([2B-Spec-Edu1] / Issue #73 Option B)
% Declarative YAML-driven ledger routing nominal regional public skill outlays
% (G_ece_stage1, G_ece_stage2) through Eval_Educator_Workforce_Operator across
% SS0, SS1, and SS2 to decompose:
%   1. OECD-anchored statutory/collective educator salary + bounded high-Q_k COL stipend,
%   2. Regional site/lease, turnover, and optional voucher overhead absorption,
%   3. Real instructional FTE per 100 children vs. outside-option wage (gross & AHC),
%   4. Three-way instructional lift (pay/retention, FTE/class-size, Master's credentialing),
%   5. Stage-weighted female educator pay-parity incidence (Educator_Female_Pay_Parity).
% Preserves legacy 14-column prefix and struct fields while appending 8 diagnostic columns.

    if nargin < 1 || isempty(Profile_Name), Profile_Name = 'NZ_Dunedin1972'; end
    if nargin < 2 || isempty(Write_CSV),    Write_CSV    = false;            end
    if nargin < 3,                          Out_Dir      = '';               end
    if nargin < 4 || isempty(Opts),         Opts         = struct();         end

    Out_Dir = Resolve_IGW_OutputDir(Out_Dir, Profile_Name);

    DataSpec  = Load_Empirical_Profile(Profile_Name);
    Reg_Names = DataSpec.Regions(:);
    N_reg     = DataSpec.N_reg;
    RT        = DataSpec.Reg_Table;

    w_base  = double(RT.w_base(:));
    Q_base  = double(RT.Q_base(:));
    w_m_SS1 = double(RT.w_mult_SS1(:));
    w_m_SS2 = double(RT.w_mult_SS2(:));
    Q_m_SS1 = double(RT.Q_mult_SS1(:));
    Q_m_SS2 = double(RT.Q_mult_SS2(:));

    Phases  = {'SS0', 'SS1', 'SS2'};
    n_ph    = numel(Phases);
    W_Mults = [ones(N_reg, 1), w_m_SS1, w_m_SS2];
    Q_Mults = [ones(N_reg, 1), Q_m_SS1, Q_m_SS2];

    W_reg_Mat        = w_base .* W_Mults;
    Q_reg_Mat        = Q_base .* Q_Mults;
    G1_Mat           = zeros(N_reg, n_ph);
    G2_Mat           = zeros(N_reg, n_ph);
    COL_Stipend      = zeros(N_reg, n_ph);
    W_Teach_kCurr    = zeros(N_reg, n_ph);
    W_Outside_kCurr  = zeros(N_reg, n_ph);
    Gross_Comp_Ratio = zeros(N_reg, n_ph);
    AHC_Comp_Ratio   = zeros(N_reg, n_ph);
    Kaiako_Defl      = zeros(N_reg, n_ph);
    Instr_Share      = zeros(N_reg, n_ph);
    Ovh_Share        = zeros(N_reg, n_ph);
    Spend_S1_kCurr   = zeros(N_reg, n_ph);
    Spend_S2_kCurr   = zeros(N_reg, n_ph);
    Spend_Tot_kCurr  = zeros(N_reg, n_ph);
    Salary_Tot_kCurr = zeros(N_reg, n_ph);
    Ovh_Tot_kCurr    = zeros(N_reg, n_ph);
    FTE_S1_Per100    = zeros(N_reg, n_ph);
    FTE_S2_Per100    = zeros(N_reg, n_ph);
    FTE_Tot_Per100   = zeros(N_reg, n_ph);
    Lift_Pay_Parity  = zeros(N_reg, n_ph);
    Lift_FTE_Intens  = zeros(N_reg, n_ph);
    Lift_Qual_Ped    = zeros(N_reg, n_ph);
    Total_Instr_Lift = zeros(N_reg, n_ph);
    Female_Pay_Par   = zeros(N_reg, n_ph);
    G1_Eff_Conv      = zeros(N_reg, n_ph);
    G2_Eff_Conv      = zeros(N_reg, n_ph);
    G1_Eff_Legacy    = zeros(N_reg, n_ph);
    G2_Eff_Legacy    = zeros(N_reg, n_ph);

    ref_fte_ss0 = [];
    for p = 1:n_ph
        P_ph = Configure_Model_Params(struct(), 3, 7, DataSpec, [], Phases{p});
        for k = 1:N_reg
            hh_k = ['HH_', Reg_Names{k}];
            fk_k = ['Firm_', Reg_Names{k}];
            P_ph.w_reg.(hh_k) = W_reg_Mat(k, p);
            P_ph.w_reg.(fk_k) = W_reg_Mat(k, p);
            P_ph.Q_reg.(hh_k) = Q_reg_Mat(k, p);
        end

        op_opts          = Opts;
        op_opts.PhaseIdx = p;
        if ~isfield(op_opts, 'Workforce_Budget_Mult') || isempty(op_opts.Workforce_Budget_Mult)
            op_opts.Workforce_Budget_Mult = 1.0;
        end
        if p > 1 && ~isempty(ref_fte_ss0) && (~isfield(op_opts, 'Ref_FTE_Per100_Vec') || isempty(op_opts.Ref_FTE_Per100_Vec))
            op_opts.Ref_FTE_Per100_Vec = ref_fte_ss0;
        end

        [~, Edu_ph] = Eval_Educator_Workforce_Operator(P_ph, op_opts);
        if p == 1
            ref_fte_ss0 = Edu_ph.FTE_Tot_Per100_Vec;
            if ~isfield(Opts, 'Ref_FTE_Per100_Vec') || isempty(Opts.Ref_FTE_Per100_Vec)
                op_opts.Ref_FTE_Per100_Vec = ref_fte_ss0;
                [~, Edu_ph] = Eval_Educator_Workforce_Operator(P_ph, op_opts);
            end
        end

        G1_Mat(:, p)           = Edu_ph.G1_Prog_Vec;
        G2_Mat(:, p)           = Edu_ph.G2_Prog_Vec;
        COL_Stipend(:, p)      = Edu_ph.COL_Stipend_Vec;
        W_Teach_kCurr(:, p)    = Edu_ph.W_Teach_kCurr_Vec;
        W_Outside_kCurr(:, p)  = Edu_ph.W_Outside_kCurr_Vec;
        Gross_Comp_Ratio(:, p) = Edu_ph.Comp_Ratio_Gross_Vec;
        AHC_Comp_Ratio(:, p)   = Edu_ph.Comp_Ratio_AHC_Vec;
        Kaiako_Defl(:, p)      = Edu_ph.Kaiako_Defl_Vec;
        Instr_Share(:, p)      = Edu_ph.Instr_Share_Vec;
        Ovh_Share(:, p)        = Edu_ph.Ovh_Share_Vec;
        Spend_S1_kCurr(:, p)   = Edu_ph.Spend_S1_kCurr_Vec;
        Spend_S2_kCurr(:, p)   = Edu_ph.Spend_S2_kCurr_Vec;
        Spend_Tot_kCurr(:, p)  = Edu_ph.Spend_Tot_kCurr_Vec;
        Salary_Tot_kCurr(:, p) = Edu_ph.Salary_Tot_kCurr_Vec;
        Ovh_Tot_kCurr(:, p)    = Edu_ph.Ovh_Tot_kCurr_Vec;
        FTE_S1_Per100(:, p)    = Edu_ph.FTE_S1_Per100_Vec;
        FTE_S2_Per100(:, p)    = Edu_ph.FTE_S2_Per100_Vec;
        FTE_Tot_Per100(:, p)   = Edu_ph.FTE_Tot_Per100_Vec;
        Lift_Pay_Parity(:, p)  = Edu_ph.Lift_Pay_Vec;
        Lift_FTE_Intens(:, p)  = Edu_ph.Lift_FTE_Vec;
        Lift_Qual_Ped(:, p)    = Edu_ph.Lift_Qual_Vec;
        Total_Instr_Lift(:, p) = Edu_ph.Total_Instructional_Lift_Vec;
        Female_Pay_Par(:, p)   = Edu_ph.Educator_Female_Pay_Parity_Vec;
        G1_Eff_Conv(:, p)      = Edu_ph.G1_Eff_Converted_Vec;
        G2_Eff_Conv(:, p)      = Edu_ph.G2_Eff_Converted_Vec;
        G1_Eff_Legacy(:, p)    = Edu_ph.G1_Eff_Legacy_Vec;
        G2_Eff_Legacy(:, p)    = Edu_ph.G2_Eff_Legacy_Vec;
    end

    csv_out = '';
    if Write_CSV
        csv_out = fullfile(Out_Dir, sprintf('Table26_Teacher_Wage_Vs_FTE_Intensity_%s.csv', DataSpec.Profile_ID));
        fid = fopen(csv_out, 'w');
        fprintf(fid, ['Phase,Region_ID,Currency_ISO,Q_Housing,Teacher_Salary_kCurr,COL_Stipend_Pct,', ...
                      'Gross_Edu_PerChild_kCurr,Direct_Salary_PerChild_kCurr,Site_Turnover_Ovh_kCurr,', ...
                      'Ovh_Share_Pct,Real_FTE_Per100_Children,Kaiako_Supply_Deflator,', ...
                      'G_ECE1_Eff_Converted,G_ECE2_Eff_Converted,', ...
                      'Outside_Wage_kCurr,Gross_Comp_Ratio,AHC_Comp_Ratio,', ...
                      'Lift_Pay_Parity,Lift_FTE_Intensity,Lift_Qual_Pedagogy,', ...
                      'Total_Instructional_Lift,Educator_Female_Pay_Parity\n']);
        c_iso = DataSpec.Monetary.Currency_ISO;
        for p = 1:n_ph
            for k = 1:N_reg
                fprintf(fid, ['%s,%s,%s,%.4f,%.3f,%.3f,%.4f,%.4f,%.4f,%.3f,%.4f,%.4f,%.5f,%.5f,', ...
                              '%.3f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f\n'], ...
                    Phases{p}, Reg_Names{k}, c_iso, Q_reg_Mat(k,p), W_Teach_kCurr(k,p), ...
                    100.0 * (COL_Stipend(k,p) - 1.0), Spend_Tot_kCurr(k,p), ...
                    Salary_Tot_kCurr(k,p), Ovh_Tot_kCurr(k,p), 100.0 * Ovh_Share(k,p), ...
                    FTE_Tot_Per100(k,p), Kaiako_Defl(k,p), G1_Eff_Conv(k,p), G2_Eff_Conv(k,p), ...
                    W_Outside_kCurr(k,p), Gross_Comp_Ratio(k,p), AHC_Comp_Ratio(k,p), ...
                    Lift_Pay_Parity(k,p), Lift_FTE_Intens(k,p), Lift_Qual_Ped(k,p), ...
                    Total_Instr_Lift(k,p), Female_Pay_Par(k,p));
            end
        end
        fclose(fid);
    end

    T_Edu = struct( ...
        'Profile',                    DataSpec.Profile_ID, ...
        'Currency_ISO',               DataSpec.Monetary.Currency_ISO, ...
        'Source_Anchor',              DataSpec.Educator_Workforce_Overlay.Source_Anchor, ...
        'Regions',                    {Reg_Names}, ...
        'Phases',                     {Phases}, ...
        'Q_reg_Mat',                  Q_reg_Mat, ...
        'W_reg_Mat',                  W_reg_Mat, ...
        'W_Teach_kNZD',               W_Teach_kCurr, ...
        'W_Teach_kCurr',              W_Teach_kCurr, ...
        'W_Outside_kCurr',            W_Outside_kCurr, ...
        'COL_Stipend',                COL_Stipend, ...
        'Gross_Comp_Ratio',           Gross_Comp_Ratio, ...
        'AHC_Comp_Ratio',             AHC_Comp_Ratio, ...
        'Spend_S1_kCurr',             Spend_S1_kCurr, ...
        'Spend_S2_kCurr',             Spend_S2_kCurr, ...
        'Spend_Tot_kNZD',             Spend_Tot_kCurr, ...
        'Spend_Tot_kCurr',            Spend_Tot_kCurr, ...
        'Salary_Tot_kNZD',            Salary_Tot_kCurr, ...
        'Salary_Tot_kCurr',           Salary_Tot_kCurr, ...
        'Ovh_Tot_kNZD',               Ovh_Tot_kCurr, ...
        'Ovh_Tot_kCurr',              Ovh_Tot_kCurr, ...
        'Instr_Share',                Instr_Share, ...
        'Ovh_Share',                  Ovh_Share, ...
        'FTE_S1_Per100',              FTE_S1_Per100, ...
        'FTE_S2_Per100',              FTE_S2_Per100, ...
        'FTE_Tot_Per100',             FTE_Tot_Per100, ...
        'Kaiako_Defl',                Kaiako_Defl, ...
        'Lift_Pay_Parity',            Lift_Pay_Parity, ...
        'Lift_FTE_Intensity',         Lift_FTE_Intens, ...
        'Lift_Qual_Pedagogy',         Lift_Qual_Ped, ...
        'Total_Instructional_Lift',   Total_Instr_Lift, ...
        'Educator_Female_Pay_Parity', Female_Pay_Par, ...
        'G1_Mat',                     G1_Mat, ...
        'G2_Mat',                     G2_Mat, ...
        'G1_Eff_Legacy',              G1_Eff_Legacy, ...
        'G2_Eff_Legacy',              G2_Eff_Legacy, ...
        'G1_Eff_Conv',                G1_Eff_Conv, ...
        'G2_Eff_Conv',                G2_Eff_Conv, ...
        'CSV_Path',                   csv_out);
end
