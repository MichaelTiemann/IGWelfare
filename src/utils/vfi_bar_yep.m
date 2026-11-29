function y = vfi_bar_yep(b, k)
if nargin >= 2
    bk = b(k);
else
    bk = b;
end
if isnumeric(bk)
    y = get(bk, 'YData');
elseif isprop(bk, 'YEndPoints')
    y = bk.YEndPoints;
else
    y = get(bk, 'YData');
end
y = double(y(:)');
end
