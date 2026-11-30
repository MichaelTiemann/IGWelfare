function x = vfi_bar_xep(b, k)
M = numel(b);
if nargin < 2, k = 1; end
bk = b(k);
if ~isnumeric(bk) && isprop(bk, 'XEndPoints')
    x = double(bk.XEndPoints(:)');
    return;
end
ch = findobj(bk, 'type', 'patch');
if ~isempty(ch)
    xd = get(ch(1), 'XData');
    if size(xd, 1) == 4 && size(xd, 2) > 1
        x = mean(xd, 1);
        return;
    end
end
xd_base = double(get(bk, 'XData'));
xd_base = xd_base(:)';
if M > 1
    gw = min(0.8, M / (M + 1.5));
    x  = xd_base - gw/2 + (2*k - 1) * gw / (2*M);
else
    x  = xd_base;
end
end
