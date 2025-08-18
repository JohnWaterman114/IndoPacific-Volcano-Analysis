% 裁剪每周SO2数据并评估数据缺失情况
%
% 功能:
% 1. 遍历存储周平均SO2数据的HDF5文件。
% 2. 根据指定的经纬度范围裁剪数据。
% 3. 统计每个裁剪区域内NaN值的数量和比例。
% 4. 将统计结果保存为CSV文件。

clc;
clear;
close all;


inputDir = 'D:\Study\project\Volcano\so2\weekly'; 

outputCsvFile = 'D:\Study\project\Volcano\so2\weekly\weekly_data_quality_assessment.csv';

% ROI
lon_range = [88, 152]; 
lat_range = [-22, 22]; 

fprintf('--- SO2dataQA_Analyse ---\n');
fprintf('input: %s\n', inputDir);
fprintf('region: lon [%.2f, %.2f], lat [%.2f, %.2f]\n', lon_range(1), lon_range(2), lat_range(1), lat_range(2));

% ---查找所有.h5文件 ---
filePattern = fullfile(inputDir, 'weekly_SO2_*.h5');
fileList = dir(filePattern);
numFiles = length(fileList);

if numFiles == 0
    error('error, no file fund in: %s', inputDir);
end
fprintf(' %d he5 files。\n', numFiles);

% --- 初始化结果存储 ---
results = cell(numFiles, 4); 

% --- 循环处理每个文件 ---
fprintf('start...\n');
tic; 


for i = 1:numFiles
    filename = fullfile(inputDir, fileList(i).name);
    
    try
        
        lon = h5read(filename, '/lon');
        lat = h5read(filename, '/lat');
        
        % 读取原始SO2数据
        so2_data = h5read(filename, '/SO2/WeeklyMean');
      
        % 找到研究区域的索引
        lon_indices = find(lon >= lon_range(1) & lon <= lon_range(2));
        lat_indices = find(lat >= lat_range(1) & lat <= lat_range(2));


        if isempty(lon_indices) || isempty(lat_indices)
            warning(' %s lon\lat error。', fileList(i).name);
            continue;
        end
        
        % 裁剪SO2数据 
        regional_so2 = so2_data(lon_indices, lat_indices);
        
        % 统计NaN值
        total_pixels_in_roi = numel(regional_so2);
        nan_count = sum(isnan(regional_so2), 'all');
        nan_percentage = (nan_count / total_pixels_in_roi) * 100;
        
        % 存储结果
        results(i, :) = {fileList(i).name, total_pixels_in_roi, nan_count, nan_percentage};
        
        % 打印实时进度
        if mod(i, 100) == 0 || i == numFiles
            fprintf(' %d / %d done...\n', i, numFiles);
        end
        
    catch ME
        fprintf(' %s error: %s\n', fileList(i).name, ME.message);
        % 打印更详细的错误信息以帮助调试
        fprintf('error at %d row: %s\n', ME.stack(1).line, ME.stack(1).name);
    end
end

toc; % 结束计时并显示耗时

% --- 5. 保存结果到CSV文件 ---
fprintf('saving CSV...\n');

try
    % 过滤掉可能因错误而产生的空行
    valid_results = results(~cellfun('isempty', results(:,1)), :);
    
    % 将cell array转换为table
    resultTable = cell2table(valid_results, 'VariableNames', {'Filename', 'TotalPixels_in_ROI', 'NaN_Count', 'NaN_Percentage'});
    
    % 写入CSV文件
    writetable(resultTable, outputCsvFile);
    
    fprintf('--- succuss ---\n');
    % 计算并显示总体统计信息
    if ~isempty(valid_results)
        all_nan_percentages = cell2mat(valid_results(:, 4));
        avg_nan_percentage = mean(all_nan_percentages, 'omitnan');
        fprintf('Total successfully processed files: %d\n', size(valid_results, 1));
        fprintf('Average NaN percentage across all weekly data: %.2f%%\n', avg_nan_percentage);
    else
        fprintf('No files were successfully processed.\n');
    end
    fprintf('saved to: %s\n', outputCsvFile);
    
catch ME
    fprintf('Error saving CSV file: %s\n', ME.message);
end
