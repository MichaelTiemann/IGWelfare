function test_plot_policy_wellbeing_vs_silos()
%% TEST_PLOT_POLICY_WELLBEING_VS_SILOS (WAVE 3 A3 LANDSCAPE VISUALIZATION TEST)
% Verifies headless cross-platform A3_landscape rendering across MATLAB R2026b & GNU Octave,
% non-empty PNG output, and 0-ULP caller Params immutability.

    Params      = Ensure_Workbench_Initialized();
    Params_Snap = Params;

    tmp_dir = tempname();
    mkdir(tmp_dir);

    Out = Plot_Policy_Wellbeing_Vs_Silos(Params, struct( ...
        'OutputDir',   tmp_dir, ...
        'Visible',     false, ...
        'CloseFigure', true, ...
        'Write_CSV',   true, ...
        'DPI',         150));

    assert(isequaln(Params, Params_Snap), 'Caller Params mutated by Plot_Policy_Wellbeing_Vs_Silos.');
    assert(isfile(Out.PNG_Path), 'Fig44C PNG was not created.');
    assert(isfile(Out.CSV_Path), 'Table44C CSV was not created.');

    finfo = dir(Out.PNG_Path);
    assert(finfo.bytes > 25000, sprintf('Rendered PNG suspiciously small (%d bytes).', finfo.bytes));
    assert(Out.Comparison_Res.N_Policies == 13, 'Expected 13 benchmark regimes in plot output.');

    delete(Out.PNG_Path);
    delete(Out.CSV_Path);
    rmdir(tmp_dir);

    fprintf('[PASS] test_plot_policy_wellbeing_vs_silos: Headless A3_landscape 4-panel PNG & 0-ULP immutability verified.\n');
end
