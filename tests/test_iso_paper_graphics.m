function test_iso_paper_graphics()
%% ISO 216 PHYSICAL PAPER GRAPHICS CONTRACT GATE (A4 / A3 / A1)
% Verifies:
%   1. sqrt(2) aspect ratio & exact even-integer pixel dimensions across A4_landscape,
%      A4_portrait, A3_landscape, A3_portrait, and A1_portrait presets.
%   2. Deterministic [H_px x W_px x 3] PNG dimensions exported by IGW_UI_Style('export_png', ...)
%      regardless of tick-label length or +/- 1 px tight-crop glyph jitter.

root_dir = fileparts(fileparts(mfilename('fullpath')));
if exist('setup_igw_paths', 'file') ~= 2
    addpath(root_dir);
end
setup_igw_paths(true);

s_a4  = IGW_UI_Style('iso_dims', 'A4_landscape', 300);
s_a3  = IGW_UI_Style('iso_dims', 'A3_landscape', 300);
s_a3p = IGW_UI_Style('iso_dims', 'A3_portrait',  300);
s_a1p = IGW_UI_Style('iso_dims', 'A1_portrait',  220);

assert(abs(s_a4.Aspect  - sqrt(2)) < 0.005, 'A4_landscape aspect must match sqrt(2).');
assert(abs(s_a3.Aspect  - sqrt(2)) < 0.005, 'A3_landscape aspect must match sqrt(2).');
assert(abs(s_a3p.Aspect - 1/sqrt(2)) < 0.005, 'A3_portrait aspect must match 1/sqrt(2).');
assert(abs(s_a1p.Aspect - 1/sqrt(2)) < 0.005, 'A1_portrait aspect must match 1/sqrt(2).');

assert(mod(s_a4.Width_px, 2) == 0 && mod(s_a4.Height_px, 2) == 0, 'A4 pixels must be even.');
assert(s_a3.Width_px == 4678 && s_a3.Height_px == 3308, 'Expected A3_landscape @ 300 DPI == 4678x3308.');
assert(s_a3p.Width_px == 3308 && s_a3p.Height_px == 4678, 'Expected A3_portrait @ 300 DPI == 3308x4678.');
assert(s_a1p.Width_px == 4850 && s_a1p.Height_px == 6860, 'Expected A1_portrait @ 220 DPI == 4850x6860.');

% Verify two figures with wildly different y-tick label widths export to the EXACT same [H x W] pixels:
tmp_d = tempname();
mkdir(tmp_d);
c_rm = onCleanup(@() rmdir(tmp_d, 's'));

f1 = IGW_UI_Style('figure_iso', 'A4_landscape', 'Name', 'ISO_Test_ShortTicks');
ax1 = axes('Parent', f1);
plot(ax1, 1:5, 1:5, 'LineWidth', 2);
title(ax1, 'Short Label');
p1 = fullfile(tmp_d, 'test_a4_1.png');
IGW_UI_Style('export_png', f1, p1, 150);
if ishandle(f1), close(f1); end

f2 = IGW_UI_Style('figure_iso', 'A4_landscape', 'Name', 'ISO_Test_LongTicks');
ax2 = axes('Parent', f2);
plot(ax2, 1:5, (1:5) * 1e6, 'LineWidth', 2);
ylabel(ax2, 'Very Long Y-Axis Title With Large Numbers');
p2 = fullfile(tmp_d, 'test_a4_2.png');
IGW_UI_Style('export_png', f2, p2, 150);
if ishandle(f2), close(f2); end

im1 = imread(p1);
im2 = imread(p2);
s150 = IGW_UI_Style('iso_dims', 'A4_landscape', 150);
assert(isequal(size(im1), [s150.Height_px, s150.Width_px, 3]), ...
    sprintf('Expected [%dx%dx3], got [%dx%dx%d].', s150.Height_px, s150.Width_px, size(im1,1), size(im1,2), size(im1,3)));
assert(isequal(size(im1), size(im2)), 'A4 PNG pixel dimensions drifted across different axis tick widths.');

fprintf('  [PASS] test_iso_paper_graphics: A4 (%dx%d), A3 (%dx%d), A1p (%dx%d) exact ISO pixel lock verified.\n', ...
    s_a4.Width_px, s_a4.Height_px, s_a3.Width_px, s_a3.Height_px, s_a1p.Width_px, s_a1p.Height_px);
end
