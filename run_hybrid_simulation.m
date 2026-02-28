%% 风光互补 + 储能：纯 MATLAB 仿真（无需打开 Simulink）
% 中文：连续 3 天（0–72 h）模拟“上海屋顶风机 + 光伏 + 电池”是否能大致支撑一个 EV 充电点。
% EN : 3-day (0–72 h) MATLAB simulation of a hybrid wind–solar plus battery system supplying a local EV charging point.
% 模块 / Blocks：1) 输入数据  2) 风机  3) 光伏  4) 电池与负荷

clear; clc; close all

%% ========== 参数（默认连续模拟 3 天，0–72 小时） ==========
% 风机
rho = 1.225;        % 空气密度 kg/m³
A_wind = 10;        % 扫掠面积 m²（小型风机）
Cp = 0.35;          % 功率系数
v_cut_in = 2.5;     % 切入风速 m/s
v_cut_out = 12;     % 切出风速 m/s

% 光伏
eta_PV = 0.18;      % 组件效率
A_PV = 30;          % 屋顶光伏面积 m²

% 电池
E_bat_Wh = 50000;   % 电池容量 50 kWh
E_bat_J = E_bat_Wh * 3600;  % J
SOC_min = 0.2; SOC_max = 1.0;  % SOC 限幅 20%–100%
SOC_init = 0.6;     % 初始 SOC 60%

% 时间
days = 3;
dt_hr = 1;
dt_s = dt_hr * 3600;

%% ========== 1. 输入数据 ==========
[t, wind_speed, solar_irrad, P_load] = data_wind_solar_shanghai(days, dt_hr, false);
N = length(t);

%% ========== 2. 风机功率 P_wind = 0.5*rho*A*v^3*Cp ==========
P_wind = zeros(N, 1);
for i = 1:N
    v = wind_speed(i);
    if v < v_cut_in || v > v_cut_out
        P_wind(i) = 0;
    else
        P_wind(i) = 0.5 * rho * A_wind * v^3 * Cp;  % W
    end
end
P_wind_kW = P_wind / 1000;

%% ========== 3. 光伏功率 P_PV = eta * A_PV * G_t ==========
P_PV = eta_PV * A_PV * solar_irrad;   % W
P_PV_kW = P_PV / 1000;

%% ========== 4. 电池 SOC 积分 ==========
% d(SOC)/dt = (P_gen - P_load) / E_bat  （功率 W，E_bat J）
% 离散：SOC(k+1) = SOC(k) + (P_wind + P_PV - P_load)*dt / E_bat
P_load_W = P_load * 1000;   % kW -> W
P_gen = P_wind + P_PV;
P_net_W = P_gen - P_load_W;  % 净功率（正=充电，负=放电）

SOC = zeros(N, 1);
SOC(1) = SOC_init;
for k = 2:N
    dSOC = P_net_W(k-1) * dt_s / E_bat_J;
    SOC(k) = SOC(k-1) + dSOC;
    SOC(k) = max(SOC_min, min(SOC_max, SOC(k)));
end

% 电网补充：当 SOC 低于下限且负荷大于发电时，需要电网（本脚本仅记录缺口）
P_grid_kW = zeros(N, 1);
for k = 1:N
    if P_net_W(k) < 0 && SOC(k) <= SOC_min
        P_grid_kW(k) = -P_net_W(k) / 1000;  % 需要电网补充的功率 kW
    end
end

%% ========== 绘图 ==========
figure('Name', '风光互补+储能仿真', 'Position', [50 50 900 700])

subplot(4,1,1)
plot(t, wind_speed, 'b-', 'LineWidth', 1.2)
ylabel('风速 (m/s)')
xlabel('时间 (h, 0–72)')
xlim([0 days*24])
grid on
title('输入：风速（3 天）')

subplot(4,1,2)
yyaxis left
plot(t, solar_irrad, 'Color', [1 0.5 0], 'LineWidth', 1.2)
ylabel('辐照度 (W/m^2)')
yyaxis right
plot(t, P_PV_kW, 'g-', 'LineWidth', 1)
ylabel('P_{PV} (kW)')
xlabel('时间 (h, 0–72)')
xlim([0 days*24])
grid on
title('输入：辐照度 与 光伏功率（3 天）')

subplot(4,1,3)
plot(t, P_wind_kW, 'b-', t, P_PV_kW, 'g-', t, P_load, 'r-', 'LineWidth', 1)
legend('P_{wind}', 'P_{PV}', 'P_{load}')
ylabel('功率 (kW)')
xlabel('时间 (h, 0–72)')
xlim([0 days*24])
grid on
title('功率平衡（3 天）')

subplot(4,1,4)
plot(t, SOC*100, 'k-', 'LineWidth', 1.2)
hold on
yline(SOC_min*100, 'r--', 'SOC_{min}')
yline(SOC_max*100, 'b--', 'SOC_{max}')
ylabel('SOC (%)')
xlabel('时间 (h, 0–72)')
xlim([0 days*24])
grid on
title('电池荷电状态（3 天）')
ylim([0 105])

sgtitle('上海风光互补+储能 EV 充电站 — 连续 3 天 (0–72 h) 仿真')

% 保存图像为 PNG 方便报告插图 / Save figure as PNG for reports
png_name = 'hybrid_wind_solar_battery_3days.png';
saveas(gcf, png_name);

%% 结论输出（中英文对照）
fprintf('===== 仿真结论（中文） =====\n');
fprintf('模拟天数: %d 天, 步长 %g h\n', days, dt_hr);
fprintf('风机总发电: %.1f kWh\n', sum(P_wind_kW)*dt_hr);
fprintf('光伏总发电: %.1f kWh\n', sum(P_PV_kW)*dt_hr);
fprintf('负荷总用电: %.1f kWh\n', sum(P_load)*dt_hr);
fprintf('SOC 初始/最终: %.0f%% / %.0f%%\n', SOC(1)*100, SOC(end)*100);
fprintf('需要电网补充的时段数: %d (共 %.1f kWh)\n', sum(P_grid_kW>0), sum(P_grid_kW)*dt_hr);
fprintf('解释: 第 1、3 天为晴天且有一定风, SOC 升高或保持较高; 第 2 天为阴天+风小, SOC 下降并接近下限, 说明需要电网补能。\n');

fprintf('\n===== Simulation summary (EN) =====\n');
fprintf('Days simulated: %d, time step: %g h.\n', days, dt_hr);
fprintf('Total wind generation: %.1f kWh.\n', sum(P_wind_kW)*dt_hr);
fprintf('Total PV generation  : %.1f kWh.\n', sum(P_PV_kW)*dt_hr);
fprintf('Total EV load        : %.1f kWh.\n', sum(P_load)*dt_hr);
fprintf('SOC start / end      : %.0f%% / %.0f%%.\n', SOC(1)*100, SOC(end)*100);
fprintf('Interpretation: on sunny, moderately windy days (day 1 and 3), SOC rises or stays high; on the cloudy, low-wind day (day 2), SOC drops towards the lower limit, so grid backup is required.\n');
fprintf('Figure saved to PNG: %s\n', png_name);

