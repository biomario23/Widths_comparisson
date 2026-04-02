
% overlay_masks_centered( ...
% "C:\Users\Mario\Desktop\LP133_25um_Agar_v3\PIV_v2\Agarose 2%\no_01\segmented_rot_mid.tif", ...
% "C:\Users\Mario\Desktop\LP133_25um_Agar_v3\Z-stack_PIVsamp_v3_corrected\Agarose 2%\no_01\AP_max_projections\AP_proj_channel2_mask_corrected.tif" )


function overlay_masks_centered(path_mask1, path_mask2)

% Read masks
bw1 = imread(path_mask1);
bw2 = imread(path_mask2);

bw1 = logical(bw1);
bw2 = logical(bw2);

% Keep largest object (robustness)
bw1 = bwareafilt(bw1, 1);
bw2 = bwareafilt(bw2, 1);

% --- Compute centroids ---
s1 = regionprops(bw1, 'Centroid');
s2 = regionprops(bw2, 'Centroid');

c1 = s1.Centroid;
c2 = s2.Centroid;

% --- Create common canvas ---
sz1 = size(bw1);
sz2 = size(bw2);

canvas_size = max([sz1; sz2]) * 2; % generous padding

canvas1 = false(canvas_size);
canvas2 = false(canvas_size);

center = round(canvas_size / 2);

% --- Place mask 1 centered ---
offset1 = round(center - fliplr(c1));
[r1, c1_idx] = find(bw1);
r1_new = r1 + offset1(1);
c1_new = c1_idx + offset1(2);

valid = r1_new > 0 & r1_new <= canvas_size(1) & ...
        c1_new > 0 & c1_new <= canvas_size(2);

ind1 = sub2ind(canvas_size, r1_new(valid), c1_new(valid));
canvas1(ind1) = true;

% --- Place mask 2 centered ---
offset2 = round(center - fliplr(c2));
[r2, c2_idx] = find(bw2);
r2_new = r2 + offset2(1);
c2_new = c2_idx + offset2(2);

valid = r2_new > 0 & r2_new <= canvas_size(1) & ...
        c2_new > 0 & c2_new <= canvas_size(2);

ind2 = sub2ind(canvas_size, r2_new(valid), c2_new(valid));
canvas2(ind2) = true;

% ============================================================
% NOW crop (after canvases exist)
% ============================================================
combined = canvas1 | canvas2;

[r, c] = find(combined);

if ~isempty(r)
    pad = 10; % adjust padding here if needed

    rmin = max(min(r) - pad, 1);
    rmax = min(max(r) + pad, size(combined,1));
    cmin = max(min(c) - pad, 1);
    cmax = min(max(c) + pad, size(combined,2));

    canvas1 = canvas1(rmin:rmax, cmin:cmax);
    canvas2 = canvas2(rmin:rmax, cmin:cmax);
end

% ============================================================
% Color-blind friendly overlay (magenta + cyan)
% ============================================================
overlay = zeros([size(canvas1) 3]);

% Magenta (mask1)
overlay(:,:,1) = canvas1; % R
overlay(:,:,3) = canvas1; % B

% Cyan (mask2)
overlay(:,:,2) = canvas2; % G
overlay(:,:,3) = overlay(:,:,3) + canvas2; % B

overlay = min(overlay, 1);

figure
imshow(overlay)
title('Overlay (Magenta = RotMid, Cyan = AP mask, White = overlap)')


end