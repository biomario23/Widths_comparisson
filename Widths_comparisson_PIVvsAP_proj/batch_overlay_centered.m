% % To run the function write the next 2 lines in command window.
% output_root = "C:\Users\Mario\Desktop\LP133_25um_Agar_v3\Width_comparisson\Overlays";
% batch_overlay_centered(data_table, lengths_table, output_root);



%% These two steps must be run before the function. The tables are not unified and the directories created by condition column doesn't match the real folders. In the real folder I have eg. 25 Channels and in the condition column LP133 25Ch.
% % Map table conditions to folder names
% condition_map = containers.Map( ...
%     {'LP133 25Ch', 'LP133 Agarose'}, ...  % table Condition values
%     {'25 Channels', 'Agarose 2%'} ...    % actual folder names
% );




% 
% piv_root = "C:\Users\Mario\Desktop\LP133_25um_Agar_v3\PIV_v2";
% data_table.PIV_mask_path = strings(height(data_table),1);
% 
% for i = 1:height(data_table)
%     cond_table = string(data_table.Condition{i});
%     emb_num    = data_table.EmbryoNumber{i};
% 
%     % Map to actual folder
%     if isKey(condition_map, cond_table)
%         cond_folder = condition_map(cond_table);
%     else
%         warning('No folder mapping for condition %s', cond_table);
%         continue
%     end
% 
%     % Convert embryo number to folder format
%     if isnumeric(emb_num)
%         emb_folder = sprintf('no_%02d', emb_num);
%     else
%         emb_folder = string(emb_num);
%     end
% 
%     % Build full path
%     mask_path = fullfile(piv_root, cond_folder, emb_folder, 'segmented_rot_mid.tif');
% 
%     if isfile(mask_path)
%         data_table.PIV_mask_path(i) = string(mask_path);
%     else
%         warning('Mask not found for %s %s', cond_folder, emb_folder);
%     end
% end




%%

function batch_overlay_centered(data_table, lengths_table, output_root)

piv_root = "C:\Users\Mario\Desktop\LP133_25um_Agar_v3\PIV_v2";

if ~exist(output_root, 'dir')
    mkdir(output_root);
end

conds = unique(data_table.Condition);

for c = 1:numel(conds)

    cond_name = conds{c};
    cond_folder = fullfile(output_root, cond_name);

    if ~exist(cond_folder, 'dir')
        mkdir(cond_folder);
    end

    idx_cond = strcmp(data_table.Condition, cond_name);

    for i = find(idx_cond)'

        try
            % -------------------------------------------------
            % Build paths
            % -------------------------------------------------
            cond = data_table.Condition{i};
            emb  = data_table.EmbryoNumber{i};
            
            % Convert embryo number to folder format if numeric
            if isnumeric(emb)
                emb = sprintf('no_%02d', emb);
            end

            % PIV mask (mask1)
            % mask1_path = fullfile(piv_root, cond, emb, 'segmented_rot_mid.tif');
            % mask1_path = char(mask1_path); % <- ensure char for exist and imread
            mask1_path = char(data_table.PIV_mask_path{i});  % use the column that points to segmented_rot_mid.tif

            % AP mask (mask2)
            % mask2_path = char(data_table.Mask_path{i}); % <- ensure char
            mask2_path = char(data_table.Mask_path{i});      % AP mask

            % Check if masks exist
            if ~exist(mask1_path, 'file') || ~exist(mask2_path, 'file')
                warning('Missing masks for sample %s (%s)', cond, emb);
                continue;
            end

            % -------------------------------------------------
            % Generate overlay
            % -------------------------------------------------
            [overlay, IoU] = create_overlay_centered(mask1_path, mask2_path);

            % -------------------------------------------------
            % Save overlay
            % -------------------------------------------------
            name = sprintf('Overlay_%s_%s.tif', cond, emb);
            imwrite(im2uint8(overlay), fullfile(cond_folder, name));

            fprintf('Saved %s (IoU=%.3f)\n', name, IoU);

        catch ME
            warning('Error in sample %s (%s): %s', cond, emb, ME.message);
        end

    end
end

end








%% Helper function

function [overlay, IoU] = create_overlay_centered(path_mask1, path_mask2)

bw1 = logical(imread(path_mask1));
bw2 = logical(imread(path_mask2));

bw1 = bwareafilt(bw1, 1);
bw2 = bwareafilt(bw2, 1);

% Safety check
s1 = regionprops(bw1, 'Centroid');
s2 = regionprops(bw2, 'Centroid');

if isempty(s1) || isempty(s2)
    overlay = [];
    IoU = NaN;
    return
end

c1 = s1.Centroid;
c2 = s2.Centroid;

% Canvas
sz1 = size(bw1);
sz2 = size(bw2);
canvas_size = max([sz1; sz2]) * 2;

canvas1 = false(canvas_size);
canvas2 = false(canvas_size);

center = round(canvas_size / 2);

% Place mask 1
offset1 = floor(center - fliplr(c1));
[r1, c1_idx] = find(bw1);
ind1 = sub2ind(canvas_size, r1 + offset1(1), c1_idx + offset1(2));
canvas1(ind1) = true;

% Place mask 2
offset2 = floor(center - fliplr(c2));
[r2, c2_idx] = find(bw2);
ind2 = sub2ind(canvas_size, r2 + offset2(1), c2_idx + offset2(2));
canvas2(ind2) = true;

% Crop
combined = canvas1 | canvas2;
[r, c] = find(combined);

pad = 10;
rmin = max(min(r)-pad,1); rmax = min(max(r)+pad, size(combined,1));
cmin = max(min(c)-pad,1); cmax = min(max(c)+pad, size(combined,2));

canvas1 = canvas1(rmin:rmax, cmin:cmax);
canvas2 = canvas2(rmin:rmax, cmin:cmax);

% Overlay (magenta + cyan)
overlay = zeros([size(canvas1) 3]);

overlay(:,:,1) = canvas1;
overlay(:,:,3) = canvas1;

overlay(:,:,2) = canvas2;
overlay(:,:,3) = overlay(:,:,3) + canvas2;

overlay = min(overlay, 1);

% IoU
intersection = nnz(canvas1 & canvas2);
union = nnz(canvas1 | canvas2);
IoU = intersection / union;

end



%% ---------- OLD FUNCTION ----------
% The problem in this function is the definition of paths. Because is the
% first version of the code the lengths_table and data_table have different
% paths one is ...DesktopDesktop\LP133_25um_Agar_v3\... and the other is ...Desktop/trial...
% This should be unified in the future if I run both codes from the same
% dataset folder.

% function batch_overlay_centered(data_table, lengths_table, output_root)
% 
% piv_root = "C:\Users\Mario\Desktop\LP133_25um_Agar_v3\PIV_v2";
% 
% if ~exist(output_root, 'dir')
%     mkdir(output_root);
% end
% 
% conds = unique(data_table.Condition);
% 
% for c = 1:numel(conds)
% 
%     cond_name = conds{c};
%     cond_folder = fullfile(output_root, cond_name);
% 
%     if ~exist(cond_folder, 'dir')
%         mkdir(cond_folder);
%     end
% 
%     idx_cond = strcmp(data_table.Condition, cond_name);
% 
%     for i = find(idx_cond)'
% 
%         try
%             % -------------------------------------------------
%             % Build paths (adapt to your structure)
%             % -------------------------------------------------
%             % base_path = data_table.movie_path_only{i};
%             % 
%             % mask1_path = fullfile(base_path, ...
%             %     'segmented_rot_mid.tif');
% 
%             % Get AP projection folder
%             ap_path = data_table.APproj_path{i};
%             ap_folder = fileparts(char(ap_path));
% 
%             % Go UP to sample folder (no_XX)
%             sample_folder = fileparts(fileparts(ap_folder));
% 
%             % Build path to PIV mask
%             % mask1_path = fullfile(sample_folder, 'segmented_rot_mid.tif');
%             cond = data_table.Condition{i};
%             emb  = data_table.EmbryoNumber{i};
% 
%             mask1_path = fullfile(piv_root, cond, emb, 'segmented_rot_mid.tif');
% 
%             % AP mask (already correct)
%             mask2_path = data_table.Mask_path{i}; % AP mask (already corrected if available)
% 
%             if ~exist(mask1_path, 'file') || ~exist(mask2_path, 'file')
%                 warning('Missing masks for sample %d', i);
%                 continue;
%             end
% 
%             % -------------------------------------------------
%             % Generate overlay (reuse your logic)
%             % -------------------------------------------------
%             [overlay, IoU] = create_overlay_centered(mask1_path, mask2_path);
% 
%             % -------------------------------------------------
%             % Save
%             % -------------------------------------------------
%             name = sprintf('Overlay_%s_%s.tif', ...
%                 data_table.Condition{i}, ...
%                 data_table.EmbryoNumber{i});
% 
%             imwrite(im2uint8(overlay), fullfile(cond_folder, name));
% 
%             fprintf('Saved %s (IoU=%.3f)\n', name, IoU);
% 
%         catch ME
%             warning('Error in sample %d: %s', i, ME.message);
%         end
% 
%     end
% end
% 
% end