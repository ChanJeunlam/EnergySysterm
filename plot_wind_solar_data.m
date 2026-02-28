%% 单独查看“上海典型日”输入数据曲线 / Preview of input data
% 中文：画出 3 天 (0–72 h) 的风速、辐照度和 EV 负荷，检查数据是否合理。
% EN  : Plot 3 days (0–72 h) of wind, irradiance and EV load to visually check the input profiles.

clear; clc; close all

% 这里不需要函数自带的图，所以把 do_plot 设为 false，避免重复两张图
[t, wind_speed, solar_irrad, P_load] = data_wind_solar_shanghai(3, 1, false);
T_end = 3*24;  % 连续 3 天，共 72 小时

figure('Name', '上海典型日输入数据', 'Position', [80 60 750 560]);

subplot(3,1,1)
plot(t, wind_speed, 'b-', 'LineWidth', 1.2)
ylabel('风速 (m/s)')
grid on
title('风速 (午后略大，3 天 0–72 h)')
xlim([0 T_end])

subplot(3,1,2)
plot(t, solar_irrad, 'Color', [1 0.45 0], 'LineWidth', 1.2)
ylabel('辐照度 (W/m^2)')
grid on
title('辐照度 (第2天阴天，3 天 0–72 h)')
xlim([0 T_end])

subplot(3,1,3)
stairs(t, P_load, 'r-', 'LineWidth', 1)
ylabel('负荷 (kW)')
xlabel('时间 (h, 0–72)')
grid on
title('EV 充电负荷 (8:00-22:00, 共 3 天)')
xlim([0 T_end])

sgtitle('风光互补 + 储能 — 输入数据预览（连续 3 天, 0–72 h）')
