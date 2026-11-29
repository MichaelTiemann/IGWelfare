function test_Shapley_Owen_SuiteExample()
% TEST_SHAPLEY_OWEN_SUITEEXAMPLE
% Worked example on the suite's rationalized typed numbers (national SS2 long-run CE %, +15.80% headline,
% ~68.4%-69.6% isolated factors, ~30.4%-31.6% supermodular synergy wedges).
% Throws on the first failure and prints nothing on success. No toolboxes; MATLAB and Octave.

addpath(fileparts(fileparts(mfilename('fullpath'))));
tol = 1e-9;

L = [2.33; 1.48; 1.32; 2.15; 0.87; 0.14; 0.89; 1.88; 0.86; 2.97; 0.91];   % Raw_Nat_11, layers L01..L11 (sum = 15.80)
iso_rows = [1 2 4 5 6 9 10];   wedge_rows = [3 7 8 11];
Pop_Weights    = [0.160, 0.240, 0.259, 0.341];
SS2_Target_Reg = [13.150, 14.680, 15.720, 17.880];
SS2_Nat        = sum(SS2_Target_Reg .* Pop_Weights); % 15.8008

total = sum(L);
check(abs(total - 15.80) < tol, 'typed layers sum to 15.80');
check(abs(SS2_Nat - 15.80) < 5e-3 && abs(total - SS2_Nat) < 0.02, 'SS2_Nat is 15.80; typed layers within two-decimal rounding');
check(abs(sum(L(iso_rows)) - 10.80) < tol && abs(sum(L(wedge_rows)) - 5.00) < tol, 'iso 10.80 / wedges 5.00');
check(abs(sum(L(wedge_rows)) - (total - sum(L(iso_rows)))) < tol, 'wedge total = v(N) - sum of singletons');
check(abs(100 * sum(L(wedge_rows)) / total - 31.6456) < 1e-3, 'wedge share ~31.6%');

vg = [0, L(1), L(2), L(1) + L(2) + L(3)];
[pg, ig] = Shapley_Owen_Attribution(vg, 2);
check(abs(ig.interactions(1, 2) - L(3)) < tol, 'two-way interaction equals typed Wedge 1 (1.32)');
check(max(abs(pg - [L(1) + L(3) / 2; L(2) + L(3) / 2])) < tol, 'Shapley splits Wedge 1 equally');
check(abs(pg(1) - 2.99) < tol && abs(pg(2) - 2.14) < tol, 'Dual-Gate Shapley = [2.99 2.14]');

v_hc = L(1) + L(2) + L(3);                    % 5.13
v_sp = L(4) + L(5) + L(6) + L(7);             % 4.05
vb   = [0, v_hc, v_sp, v_hc + v_sp + L(8)];   % 11.06
[pb, ib] = Shapley_Owen_Attribution(vb, 2);
check(abs(ib.interactions(1, 2) - L(8)) < tol, 'two-way interaction equals typed Wedge 3 (1.88)');
check(abs(pb(1) - 6.07) < tol && abs(pb(2) - 4.99) < tol, 'Stack Shapley = [6.07 4.99]');

v3 = [0 4 6 14 0 6 9 18];
w_abc = [v3(4) - v3(2) - v3(3),  v3(8) - v3(4) - v3(5)];
w_cba = [v3(7) - v3(3) - v3(5),  v3(8) - v3(7) - v3(2)];
check(isequal(w_abc, [4 4]) && isequal(w_cba, [3 5]), 'staircase wedges differ by build order');
check(sum(w_abc) == sum(w_cba), 'but their total is order-invariant');

Raw_Mat_4x4 = [4.65 1.05 0.98 0.72; 1.05 3.15 0.62 0.38; 0.98 0.62 1.65 0.42; 0.72 0.38 0.42 1.55];
Mat         = Raw_Mat_4x4 * SS2_Nat / (trace(Raw_Mat_4x4) + sum(sum(triu(Raw_Mat_4x4, 1))));
off         = Mat - diag(diag(Mat));
v4          = quadratic_game(diag(Mat), Mat);
p4          = Shapley_Owen_Attribution(v4, 4);
check(max(abs(p4 - (diag(Mat) + 0.5 * sum(off, 2)))) < tol, '4x4: Shapley = diag + half of each wedge');
check(abs(sum(p4) - SS2_Nat) < tol, '4x4: Shapley sums to the national total');
p4o         = Shapley_Owen_Attribution(v4, 4, {[1 2], [3 4]});
check(max(abs(p4o - p4)) < tol, '4x4: pairwise game, so Owen == Shapley for any partition');
full_row    = diag(Mat) + sum(off, 2);
check(abs(sum(full_row) - (SS2_Nat + sum(sum(triu(off))))) < tol, '4x4: row totals count every wedge twice');

H = [4.65 1.42 0.95 0.55 0.42 0.28 0.00; 1.42 1.15 0.57 0.25 0.08 0.04 0.00; 0.95 0.57 1.45 0.20 0.05 0.03 0.00; ...
     0.55 0.25 0.20 1.20 0.00 0.00 0.00; 0.42 0.08 0.05 0.00 1.45 1.10 0.00; 0.28 0.04 0.03 0.00 1.10 1.90 0.00; ...
     0.00 0.00 0.00 0.00 0.00 0.00 2.75];
check(isequal(H, H'), 'H_Comp is symmetric');
v7 = quadratic_game(diag(H), H);
p7 = Shapley_Owen_Attribution(v7, 7);
check(abs(sum(p7) - 20.49) < tol, '7x7: Shapley sums to 20.49');
check(max(abs(Shapley_Owen_Attribution(v7, 7, {1:4, 5:6, 7}) - p7)) < tol, '7x7: Owen(cohorts) == Shapley');

V = NaN(128, 1);
V(1)                 = 0;
iso                  = L([1 2 4 5 6 9 10]);
for k = 1:7, V(2^(k - 1) + 1) = iso(k); end
V(bitmask([1 2]) + 1)   = v_hc;
V(bitmask([3 4 5]) + 1) = v_sp;
V(bitmask(1:5) + 1)     = v_hc + v_sp + L(8);
V(bitmask(1:7) + 1)     = total;
known = find(~isnan(V)) - 1;
check(numel(known) == 12, '12 of 128 coalition values exist');
check(abs(V(bitmask(1:5) + 1) - 11.06) < tol, 'v({1..5}) = 11.06');

unions4 = {[1 2], [4 5], 3, [6 7]};
unions3 = {[1 2], [3 4 5], [6 7]};
stub = @(mask) 0;
[~, iS]  = Shapley_Owen_Attribution(stub, 7);
[~, iO4] = Shapley_Owen_Attribution(stub, 7, unions4);
[~, iO3] = Shapley_Owen_Attribution(stub, 7, unions3);
check(numel(iS.masks_needed) == 128 && sum(~ismember(iS.masks_needed, known)) == 116, 'Shapley: 116 new coalition runs');
check(numel(iO4.masks_needed) == 64 && sum(~ismember(iO4.masks_needed, known)) == 52, 'Owen, 4 coalitions: 52 new runs');
check(numel(iO3.masks_needed) == 48 && sum(~ismember(iO3.masks_needed, known)) == 36, 'Owen, 3 stacks: 36 new runs');
check(all(ismember(known, iO4.masks_needed)) && all(ismember(known, iO3.masks_needed)), 'all 12 existing values are reused');
check(fails_with(@() Shapley_Owen_Attribution(V, 7), 'Shapley_Owen_Attribution:missingValues'), 'partial lattice errors');
check(fails_with(@() Shapley_Owen_Attribution(V, 7, unions4), 'Shapley_Owen_Attribution:missingValues'), 'partial lattice errors (Owen)');
end

function v = quadratic_game(a, M)
n = numel(a);
v = zeros(2^n, 1);
for mask = 0:2^n - 1
    in = logical(bitget(mask, 1:n));
    v(mask + 1) = sum(a(in)) + sum(sum(triu(M(in, in), 1)));
end
end

function mk = bitmask(members)
mk = sum(2 .^ (members - 1));
end

function tf = fails_with(f, id)
tf = false;
try
    f();
catch err
    tf = strcmp(err.identifier, id);
end
end

function check(cond, msg)
if ~cond, error('test_Shapley_Owen_SuiteExample:failed', 'FAILED: %s', msg); end
end
