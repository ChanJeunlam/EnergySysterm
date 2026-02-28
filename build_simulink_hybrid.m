%% 自动搭建 Simulink 风光互补+储能模型 / Auto-build Simulink model
% 中文：自动在 Simulink 中搭建一个教学级的“风机 + 光伏 + 电池”模型，复现 3 天 (0–72 h) 仿真。
% EN  : Automatically build a teaching-level wind–solar–battery model in Simulink that matches the 3-day (0–72 h) MATLAB simulation.
% 运行前请先运行 data_wind_solar_shanghai 生成工作区数据。需要 Simulink 许可；若没有，请使用 run_hybrid_simulation.m 做纯 MATLAB 仿真。

function build_simulink_hybrid()
% 确保有数据
if evalin('base', 'exist(''t'', ''var'')') ~= 1
    [t, wind_speed, solar_irrad, P_load] = data_wind_solar_shanghai(3, 1);
    assignin('base', 't', t);
    assignin('base', 'wind_speed', wind_speed);
    assignin('base', 'solar_irrad', solar_irrad);
    assignin('base', 'P_load', P_load);
    assignin('base', 'wind_ts', [t, wind_speed]);
    assignin('base', 'solar_ts', [t, solar_irrad]);
    assignin('base', 'load_ts', [t, P_load*1000]); % W
end

modelName = 'Hybrid_Wind_Solar_Battery';
if bdIsLoaded(modelName)
    close_system(modelName, 0);
end
if exist([modelName '.slx'], 'file')
    delete([modelName '.slx']);
end

new_system(modelName);
open_system(modelName);

% 块位置 [x y w h]，Simulink 坐标
x0 = 50; dx = 120;

% ----- 输入 -----
add_block('simulink/Sources/From Workspace', [modelName '/WindSpeed'], ...
    'Position', [x0 60  x0+100 90], 'VariableName', 'wind_ts');
add_block('simulink/Sources/From Workspace', [modelName '/SolarIrrad'], ...
    'Position', [x0 140 x0+100 170], 'VariableName', 'solar_ts');
add_block('simulink/Sources/From Workspace', [modelName '/LoadPower'], ...
    'Position', [x0 220 x0+100 250], 'VariableName', 'load_ts');

% ----- 风机：Fcn 块 P = 0.5*rho*A*v^3*Cp，切入 2.5 切出 12 -----
add_block('simulink/User-Defined Functions/Fcn', [modelName '/WindPower'], ...
    'Position', [x0+dx 40 x0+dx+120 110], ...
    'Expr', '0.5*1.225*10*u^3*0.35*(u>=2.5)*(u<=12)');

% ----- 光伏：Gain * 辐照度 (eta*A_PV=0.18*30=5.4) -----
add_block('simulink/Math Operations/Gain', [modelName '/PVGain'], ...
    'Position', [x0+dx 130 x0+dx+60 190], 'Gain', '0.18*30');

% ----- 功率求和：P_wind + P_PV - P_load -----
add_block('simulink/Math Operations/Add', [modelName '/Sum1'], ...
    'Position', [x0+2*dx 80 x0+2*dx+40 120], 'Inputs', '++-');
add_block('simulink/Math Operations/Divide', [modelName '/DivEbat'], ...
    'Position', [x0+2*dx+60 75 x0+2*dx+110 125], 'Denominator', '50000');

% ----- 电池 SOC：Integrator 饱和 0.2~1 -----
add_block('simulink/Continuous/Integrator', [modelName '/SOC_Integrator'], ...
    'Position', [x0+3*dx 80 x0+3*dx+60 120], ...
    'InitialCondition', '0.6', 'LowerSaturationLimit', '0.2', 'UpperSaturationLimit', '1');

% ----- Scope / To Workspace -----
add_block('simulink/Sinks/Scope', [modelName '/Scope_SOC'], ...
    'Position', [x0+4*dx 70 x0+4*dx+80 130]);
add_block('simulink/Sinks/To Workspace', [modelName '/SOC_out'], ...
    'Position', [x0+4*dx 150 x0+4*dx+100 180], 'VariableName', 'SOC_sim', 'SaveFormat', 'Array');

% ----- 连线 -----
add_line(modelName, 'WindSpeed/1', 'WindPower/1');
add_line(modelName, 'SolarIrrad/1', 'PVGain/1');
add_line(modelName, 'WindPower/1', 'Sum1/1');
add_line(modelName, 'PVGain/1', 'Sum1/2');
add_line(modelName, 'LoadPower/1', 'Sum1/3');
add_line(modelName, 'Sum1/1', 'DivEbat/1');
add_line(modelName, 'DivEbat/1', 'SOC_Integrator/1');
add_line(modelName, 'SOC_Integrator/1', 'Scope_SOC/1');
add_line(modelName, 'SOC_Integrator/1', 'SOC_out/1');

% 仿真时间：默认连续 3 天，从 t=0 到 t=72 小时
set_param(modelName, 'StopTime', '72');  % 3 天 = 72 h
set_param(modelName, 'Solver', 'ode1');  % 固定步长
set_param(modelName, 'FixedStep', '3600'); % 1 小时 = 3600 s

save_system(modelName, [pwd '/' modelName '.slx']);
fprintf('Simulink 模型已生成: %s.slx\n', modelName);
fprintf('请在工作区先运行 data_wind_solar_shanghai 或本脚本以载入 wind_ts, solar_ts, load_ts，再点击 Run。\n');
end

% ----- 功率求和：P_wind + P_PV - P_load -----
add_block('simulink/Math Operations/Add', [modelName '/Sum1'], ...
    'Position', [x0+2*dx 80 x0+2*dx+40 120], 'Inputs', '++-');
add_block('simulink/Math Operations/Divide', [modelName '/DivEbat'], ...
    'Position', [x0+2*dx+60 75 x0+2*dx+110 125], 'Denominator', '50000*3600');

% ----- 电池 SOC：Integrator 饱和 0.2~1 -----
add_block('simulink/Continuous/Integrator', [modelName '/SOC_Integrator'], ...
    'Position', [x0+3*dx 80 x0+3*dx+60 120], ...
    'InitialCondition', '0.6', 'LowerSaturationLimit', '0.2', 'UpperSaturationLimit', '1');

% ----- Scope / To Workspace -----
add_block('simulink/Sinks/Scope', [modelName '/Scope_SOC'], ...
    'Position', [x0+4*dx 70 x0+4*dx+80 130]);
add_block('simulink/Sinks/To Workspace', [modelName '/SOC_out'], ...
    'Position', [x0+4*dx 150 x0+4*dx+100 180], 'VariableName', 'SOC_sim', 'SaveFormat', 'Array');

% ----- 连线 -----
add_line(modelName, 'WindSpeed/1', 'WindPower/1');
add_line(modelName, 'SolarIrrad/1', 'PVGain/1');
add_line(modelName, 'WindPower/1', 'Sum1/1');
add_line(modelName, 'PVGain/1', 'Sum1/2');
add_line(modelName, 'LoadPower/1', 'Sum1/3');
add_line(modelName, 'Sum1/1', 'DivEbat/1');
add_line(modelName, 'DivEbat/1', 'SOC_Integrator/1');
add_line(modelName, 'SOC_Integrator/1', 'Scope_SOC/1');
add_line(modelName, 'SOC_Integrator/1', 'SOC_out/1');

% 仿真时间
set_param(modelName, 'StopTime', '72');  % 3 天 = 72 h
set_param(modelName, 'Solver', 'ode1');  % 固定步长
set_param(modelName, 'FixedStep', '3600'); % 1 小时 = 3600 s

save_system(modelName, [pwd '/' modelName '.slx']);
fprintf('Simulink 模型已生成: %s.slx\n', modelName);
fprintf('请在工作区先运行 data_wind_solar_shanghai 或本脚本以载入 wind_ts, solar_ts, load_ts，再点击 Run。\n');
end
