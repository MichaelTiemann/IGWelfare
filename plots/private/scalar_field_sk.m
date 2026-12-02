function val = scalar_field_sk(S, fname, default_val)
if ~isstruct(S) || ~isfield(S, fname) || isempty(S.(fname))
    val = default_val;
    return;
end
raw = S.(fname);
if isstruct(raw)
    fn_r  = fieldnames(raw);
    hh_fn = fn_r(strncmp(fn_r, 'HH_', 3));
    if ~isempty(hh_fn)
        vals = cellfun(@(f) double(raw.(f)(1)), hh_fn);
    else
        vals = cellfun(@(f) double(raw.(f)(1)), fn_r);
    end
    val = mean(vals);
else
    val = double(raw(1));
end
end
