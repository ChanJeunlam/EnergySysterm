%% 风光互补 + 储能：上海典型日输入数据 / Input data for hybrid wind–solar + storage
% 中文：生成上海典型日的风速、辐照度和 EV 负荷时间序列，可用于 Simulink 的 From Workspace 或 run_hybrid_simulation.m。
% EN  : Generate typical Shanghai wind speed, solar irradiance and EV load time series for Simulink From Workspace or run_hybrid_simulation.m.
% 时间步长 1 小时，示例脚本默认连续模拟 3 天（共 72 小时：1 晴、1 阴、1 晴）。

function [t, wind_speed, solar_irrad, P_load] = data_wind_solar_shanghai(days, dt_hr, do_plot)
% [t, wind_speed, solar_irrad, P_load] = data_wind_solar_shanghai(days, dt_hr, do_plot)
%  days: 模拟天数，默认 3
%  dt_hr: 时间步长（小时），默认 1
%  do_plot: 是否画图，默认 true；设为 false 时不画图（例如被 run_hybrid_simulation 调用时）
% 输出均为列向量，与 t 等长

if nargin < 1, days = 3; end
if nargin < 2, dt_hr = 1; end
if nargin < 3, do_plot = true; end   % 默认画图，不需要图时传 false

t = (0 : dt_hr : (days*24 - dt_hr))';   % 时间向量（小时）
N = length(t);

%% 1. 风速曲线（上海：低风速，午后略大）
% 典型范围约 2–4 m/s，日变化：夜间略低，午后略高
v_base = 2.5;                           % 基础风速 m/s
v_amplitude = 0.8;                       % 日变化幅度
% 日周期：午后（约 14 点）最大
wind_speed = v_base + v_amplitude * sin(2*pi*(t - 14)/24);
wind_speed = max(1.5, min(5, wind_speed));  % 限制在 1.5–5 m/s

%% 2. 辐照度曲线（钟形：夜间为 0，中午峰值）
% 上海中等日照，峰值约 800–900 W/m²
G_peak = 850;   % W/m² 中午峰值
sunrise_hr = 6; sunset_hr = 18;         % 简化：6:00–18:00 有光
solar_irrad = zeros(N, 1);
for i = 1:N
    hr = mod(t(i), 24);
    if hr >= sunrise_hr && hr <= sunset_hr
        % 钟形：在 (sunrise+sunset)/2 处最大
        noon = (sunrise_hr + sunset_hr) / 2;
        sigma = (sunset_hr - sunrise_hr) / 4;  % 控制宽度
        solar_irrad(i) = G_peak * exp(-(hr - noon)^2 / (2*sigma^2));
    else
        solar_irrad(i) = 0;
    end
end

% 多日天气变化：第 2 天设为“阴天”（辐照度乘 0.3）
for i = 1:N
    if t(i) >= 24 && t(i) < 48
        solar_irrad(i) = solar_irrad(i) * 0.3;
    end
end

%% 3. 负荷曲线：EV 充电约 20 kWh/天，分布在可能充电的时段（如 8–22 点）
E_daily_kWh = 20;
P_load = zeros(N, 1);
% 负荷集中在 8–22 点，均匀分布在该时段
load_start_hr = 8; load_end_hr = 22;
load_hrs = load_end_hr - load_start_hr;
P_avg_kW = E_daily_kWh / load_hrs;      % 该时段平均功率 kW
for i = 1:N
    hr = mod(t(i), 24);
    if hr >= load_start_hr && hr < load_end_hr
        P_load(i) = P_avg_kW;           % 简化：恒定功率
    else
        P_load(i) = 0;
    end
end

%% 可选：输出为 Simulink From Workspace 格式（带时间戳的结构体）
% 在 Simulink 中可用：
%   wind_speed_ts = [t, wind_speed];
%   solar_irrad_ts = [t, solar_irrad];
%   P_load_ts = [t, P_load];
% 并在 From Workspace 的 Data 中填 wind_speed_ts 等，Time 留空（已含在首列）

if do_plot
    figure('Name', '上海典型日输入数据', 'Position', [100 100 700 500]);
    subplot(3,1,1)
    plot(t, wind_speed, 'b-o', 'MarkerSize', 3)
    ylabel('风速 (m/s)')
    grid on
    title('风速 (3 天, 0–72 h)')
    xlim([0 days*24])
    subplot(3,1,2)
    plot(t, solar_irrad, 'Color', [1 0.5 0], 'LineWidth', 1)
    ylabel('辐照度 (W/m^2)')
    grid on
    title('辐照度 (3 天, 0–72 h)')
    xlim([0 days*24])
    subplot(3,1,3)
    plot(t, P_load, 'r-', 'LineWidth', 1)
    ylabel('负荷 (kW)')
    xlabel('时间 (h, 0–72)')
    grid on
    title('EV 负荷 (3 天)')
    xlim([0 days*24])
    sgtitle('风光互补输入数据 (上海典型日，连续 3 天)')
end

end
