%% --- Build comparison table ---
comparison_table = table();

comparison_table.EmbryoNumber = data_table.EmbryoNumber;
comparison_table.Condition    = data_table.Condition;

comparison_table.widthMP_rotMask = lengths_table.widthMP_rotMask;
comparison_table.Width_channels  = data_table.Width_um_channels;

comparison_table.Width_diff  = comparison_table.widthMP_rotMask - comparison_table.Width_channels;
comparison_table.Width_ratio = comparison_table.widthMP_rotMask ./ comparison_table.Width_channels;

%% --- Scatter plot: widthMP_rotMask vs Width_channels ---
figure
conds = categorical(comparison_table.Condition);
cond_list = categories(conds);
colors = lines(numel(cond_list));

hold on
for c = 1:numel(cond_list)
    idx = conds == cond_list{c};
    scatter(comparison_table.Width_channels(idx), ...
            comparison_table.widthMP_rotMask(idx), ...
            50, colors(c,:), 'filled')
end

% 1:1 reference line
xlim_max = max(comparison_table.Width_channels)*1.1;
plot([0 xlim_max], [0 xlim_max], 'k--', 'LineWidth', 1.5);

xlabel('Width\_channels (\mum)')
ylabel('widthMP\_rotMask (\mum)')
title('Comparison of width measurements')
legend(cond_list, 'Location','best')
grid on
axis equal
hold off

%% --- Bland-Altman plot ---
figure
diffs = comparison_table.widthMP_rotMask - comparison_table.Width_channels;
means = (comparison_table.widthMP_rotMask + comparison_table.Width_channels)/2;

hold on
for c = 1:numel(cond_list)
    idx = conds == cond_list{c};
    scatter(means(idx), diffs(idx), 50, colors(c,:), 'filled')
end

% Mean difference and 95% limits
mean_diff = mean(diffs, 'omitnan');
std_diff  = std(diffs, 'omitnan');
yline(mean_diff, 'r', 'LineWidth', 1.5);                  % mean difference
yline(mean_diff + 1.96*std_diff, 'r--');                 % upper limit
yline(mean_diff - 1.96*std_diff, 'r--');                 % lower limit

xlabel('Mean Width (\mum)')
ylabel('Difference (rotMask - channels) (\mum)')
title('Bland-Altman comparison')
grid on
hold off

%% --- Summary statistics per condition ---
summary_table = table();

for c = 1:numel(cond_list)
    idx = conds == cond_list{c};
    diffs_c = diffs(idx);
    ratios_c = comparison_table.Width_ratio(idx);

    summary_table.Condition(c)       = cond_list(c);
    summary_table.MeanDiff(c)       = mean(diffs_c, 'omitnan');
    summary_table.StdDiff(c)        = std(diffs_c, 'omitnan');
    summary_table.MeanRatio(c)      = mean(ratios_c, 'omitnan');
    summary_table.StdRatio(c)       = std(ratios_c, 'omitnan');
end

disp('--- Summary statistics per condition ---')
disp(summary_table)


%% This part is to curate data, it's doing same plots labelled with numbers per sample.
% Scatter plot
figure
conds = categorical(comparison_table.Condition);
cond_list = categories(conds);
colors = lines(numel(cond_list));

embryo_nums = comparison_table.EmbryoNumber;
emb_num_clean = str2double(regexprep(string(embryo_nums), '\D', ''));

hold on
for c = 1:numel(cond_list)
    idx = conds == cond_list{c};

    x = comparison_table.Width_channels(idx);
    y = comparison_table.widthMP_rotMask(idx);
    emb = emb_num_clean(idx);

    scatter(x, y, 50, colors(c,:), 'filled')

    % Add embryo numbers
    text(x + 0.5, y, string(emb), ...
        'FontSize', 8, ...
        'Color', 'k')
end

% 1:1 reference line
xlim_max = max(comparison_table.Width_channels)*1.1;
plot([0 xlim_max], [0 xlim_max], 'k--', 'LineWidth', 1.5);

xlabel('Width\_channels (\mum)')
ylabel('widthMP\_rotMask (\mum)')
title('Comparison of width measurements')
legend(cond_list, 'Location','best')
grid on
axis equal
hold off


% Bland-Altman plot
figure
diffs = comparison_table.widthMP_rotMask - comparison_table.Width_channels;
means = (comparison_table.widthMP_rotMask + comparison_table.Width_channels)/2;

hold on
for c = 1:numel(cond_list)
    idx = conds == cond_list{c};

    x = means(idx);
    y = diffs(idx);
    emb = emb_num_clean(idx);

    scatter(x, y, 50, colors(c,:), 'filled')

    % Add embryo numbers
    text(x + 0.5, y, string(emb), ...
        'FontSize', 8, ...
        'Color', 'k')
end

% Mean difference and limits
mean_diff = mean(diffs, 'omitnan');
std_diff  = std(diffs, 'omitnan');

yline(mean_diff, 'r', 'LineWidth', 1.5);
yline(mean_diff + 1.96*std_diff, 'r--');
yline(mean_diff - 1.96*std_diff, 'r--');

xlabel('Mean Width (\mum)')
ylabel('Difference (rotMask - channels) (\mum)')
title('Bland-Altman comparison')
grid on
hold off
