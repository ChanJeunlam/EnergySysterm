# Simulink 手把手搭建步骤（风光互补+储能） / Step-by-step Simulink guide

本说明带你在 Simulink 里**从零**搭建一个简化的“风机 + 光伏 + 电池”模型，对应 `run_hybrid_simulation.m` 里面的**连续 3 天 (0–72 h)** 场景。

This guide shows how to build from scratch in Simulink the same 3‑day (0–72 h) hybrid wind–solar + battery model used in `run_hybrid_simulation.m`.

---

## 第一步：准备数据（在 MATLAB 命令窗口运行） / Step 1: Prepare input data in MATLAB

```matlab
[t, wind_speed, solar_irrad, P_load] = data_wind_solar_shanghai(3, 1);  % 连续 3 天 (0–72 h)
wind_ts = [t, wind_speed];
solar_ts = [t, solar_irrad];
load_ts = [t, P_load*1000];   % 负荷功率 W
```

**中文**：这样工作区里就有 `wind_ts`, `solar_ts`, `load_ts` 三个二维数组（第 1 列是时间 0–72 h，第 2 列是数值），后面可以直接接到 From Workspace 块。

**EN**: This creates three 2‑column arrays `wind_ts`, `solar_ts`, and `load_ts` in the base workspace (column 1 = time 0–72 h, column 2 = value). They will be used as inputs to the From Workspace blocks.

---

## 第二步：新建模型 / Step 2: Create a new model

- 打开 Simulink（命令窗口输入 `simulink`，或从 MATLAB 主界面新建 Simulink Model）。
- 保存为 `Hybrid_Wind_Solar_Battery.slx`。

**中文**：这是后面摆放所有风机、光伏、电池与 Scope 等模块的“画布”。

**EN**: This model will be the canvas where you place all wind, PV, battery, and Scope blocks described below.

---

## 第三步：添加输入块（From Workspace） / Step 3: Add input blocks

1. 从 **Sources** 库中拖入 **From Workspace**，共 3 个，分别命名：
   - `WindSpeed`，在 **Data** 中填 `wind_ts`；
   - `SolarIrrad`，在 **Data** 中填 `solar_ts`；
   - `LoadPower`，在 **Data** 中填 `load_ts`。
2. 每个 From Workspace 的 **Sample time** 建议设为 `1`（时间单位 = 小时），或设为 `-1` 让它自动按照第一列时间 `t = 0,1,...,72` 取样；这两种写法在本模型中效果相同。

**中文**：这三个输入信号依次代表“风速、辐照度、负荷功率”。在本模型中，我们把 Simulink 的时间单位直接当作“小时”，因此 Sample time 取 1（或 -1 自动跟随 `t = 0..72`）即可和向量 `t` 对齐。

**EN**: These three inputs represent wind speed, solar irradiance, and load power. Simulink uses seconds internally, so a sample time of 3600 s matches the 1‑hour spacing of the 0–72 h time vector.

---

## 第四步：风机功率块 / Step 4: Wind power block

**公式 / Formula**：

$$
P_{\text{wind}} = \tfrac{1}{2}\,\rho A v^3 C_p, \quad v_{\text{cut-in}} \le v \le v_{\text{cut-out}}.
$$

- 方法 A：使用 **User‑Defined Functions → Fcn** 模块：
  - 输入接 `WindSpeed` 的输出；
  - 在 **Expression** 中填：
    ```text
    0.5*1.225*10*u^3*0.35*(u>=2.5)*(u<=12)
    ```
  - 对应参数：空气密度 ρ=1.225 kg/m³，扫掠面积 A=10 m²，功率系数 Cp=0.35，切入风速 2.5 m/s，切出风速 12 m/s。
- 方法 B：使用 **MATLAB Function** 模块实现同样公式（可选）。

**EN (idea)**: The Fcn/MATLAB Function block converts wind speed `v` into wind power `P_wind` using the cubic power law and cut‑in / cut‑out limits.

---

## 第五步：光伏功率块 / Step 5: PV power block

**公式 / Formula**：

$$
P_{\text{PV}} = \eta\,A_{\text{PV}}\,G_t.
$$

- 从 **Math Operations** 库拖入 **Gain**，命名为 `PVGain`；
- 将 **Gain** 设为 `0.18*30`（效率 η=0.18，面积 A_PV=30 m²）；
- 将 `SolarIrrad` 的输出接到 `PVGain` 的输入；
- `PVGain` 的输出就是光伏功率 $P_{\text{PV}}$（单位 W）。

**EN**: The Gain block multiplies irradiance by efficiency and panel area to obtain PV power in watts.

---

## 第六步：功率平衡与电池 SOC / Step 6: Power balance and battery SOC

这一部分对应下面的数学关系：

- 净功率（电池看到的功率）：

$$
P_{\text{net}} = P_{\text{wind}} + P_{\text{PV}} - P_{\text{load}}.
$$

- 电池能量与 SOC 的关系：

$$
SOC = \frac{E_{\text{bat}}}{E_{\text{bat,max}}}, \quad \frac{dE_{\text{bat}}}{dt} = P_{\text{net}}.
$$

- 推出 SOC 的变化率：

$$
\frac{dSOC}{dt} = \frac{P_{\text{net}}}{E_{\text{bat,max}}}.
$$

在 Simulink 中依次实现为：

### 6.1 Add：求和得到净功率 / Add block (net power)

1. 拖入 **Math Operations → Add**，在参数中将 **Inputs** 设为 `++-`；
2. 连接方式：
   - 第 1 个 “+” 输入：风机功率 `P_wind`；
   - 第 2 个 “+” 输入：光伏功率 `P_PV`；
   - “−” 输入：负荷功率 `P_load`；
3. Add 的输出信号即为上面的 $P_{\text{net}}$（单位 W）。
   - $P_{\text{net}} > 0$：电池在充电；
   - $P_{\text{net}} < 0$：电池在放电。

### 6.2 Gain："除以电池容量" 得到 dSOC/dt / Gain block for 1/E_bat

为了避免复杂的 Divide 设置，这里推荐使用简单的 **Gain**：

1. 从 **Math Operations → Gain** 拖入一个模块，命名为 `Gain_1_over_Ebat`；
2. 将 Add 的输出（$P_{\text{net}}$）接到这个 Gain 的输入；
3. 在参数中设置 **Gain** 为：

```text
1/50000
```

这与 `run_hybrid_simulation.m` 中的离散更新公式严格对应：

$
SOC_{k+1} = SOC_k + \frac{P_{\text{net},k}}{50000}.
$

这里 50 000 表示“50 kWh 的电池容量”，用 Wh 作为能量单位，这样 Simulink 中得到的 SOC 变化幅度会与脚本几乎一致。

**中文**：可以把这个 Gain 理解成“把净功率除以 50 kWh”，输出就是每个小时 SOC 的增减量（dSOC/dt 的近似值）。

**EN**: You can think of this Gain as dividing the net power by 50 kWh (in Wh units); this matches the discrete SOC update in `run_hybrid_simulation.m` and reproduces a similar SOC variation.

### 6.3 Integrator：积分得到 SOC(t) / Integrator to get SOC(t)

1. 从 **Continuous** 库拖入一个 **Integrator** 模块，命名为 `SOC_Integrator`；
2. 将 `Gain_1_over_Ebat` 的输出（$dSOC/dt$）接到 Integrator 的输入；
3. 在 Integrator 参数中设置：
   - **Initial condition** = `0.6`（初始 SOC = 60%）；
   - 勾选 “Limit output”（或在后面接 Saturation），并设定：
     - **Lower saturation limit** = `0.2`；
     - **Upper saturation limit** = `1`；
4. Integrator 的输出信号就是 SOC(t)，在 0.2–1 之间，可分别接到 **Scope** 和 **To Workspace**。

离散直观理解（对应 `run_hybrid_simulation.m` 中的 for 循环）：

$
SOC_{k+1} = SOC_k + \frac{P_{\text{net},k}\,\Delta t}{E_{\text{bat,max}}},
$

其中 $\Delta t = 1\,\text{h}$，Simulink 中用 3600 s 表示。Integrator 在连续时间里自动完成这一“累加”过程。


---

## 第七步：观察结果 / Step 7: Inspect results

- 将 `SOC_Integrator` 的输出接到 **Sinks → Scope**，仿真后在 Scope 中观察 0–72 h 的 SOC 曲线；
- 若需要在 MATLAB 中进一步处理数据，再接一个 **To Workspace** 模块，变量名设为 `SOC_sim`，保存格式选 **Array**。

**中文**：仿真结束后，你会看到晴天有风的两天 SOC 上升或保持较高，而阴天无风那一天 SOC 明显下降，这和 `run_hybrid_simulation` 里的结果一致。

**EN**: After the run you should see SOC rise or stay high on the two sunny, moderately windy days and drop on the cloudy, low‑wind day, consistent with `run_hybrid_simulation`.

---

## 第八步：仿真设置 / Step 8: Simulation settings

- **Stop time**：`72`（连续 3 天，从 0 到 72 小时）；
- **Solver**：选择 **Fixed-step**、`ode1`；
- **Fixed step size**：`1`（时间单位 = 小时，每一步走 1 小时）。

**中文**：在本模型中我们把 Simulink 的时间单位看作“小时”，因此 `Stop time = 72` 表示从 0 h 跑到 72 h，`Fixed step size = 1` 表示每一步 1 小时。

**EN**: In this model we treat the Simulink time unit as hours, so `Stop time = 72` means 0–72 h and a fixed step size of 1 means 1 hour per step.

---

## 框图结构小结 / Block-diagram overview

```text
[WindSpeed]  →  [Fcn / MATLAB Fcn]  →  P_wind  ┐
[SolarIrrad] →  [Gain 5.4]          →  P_PV    ├→ [Add ++-] → P_net → [Gain 1/E_bat] → dSOC/dt → [Integrator 0.2–1] → SOC → Scope / To Workspace
[LoadPower]  ───────────────────────→  P_load  ┘
```

**中文**：这就是一个“教学级”的风光互补 + 储能 Simulink 模型：输入是 3 天 (0–72 h) 的风速、辐照度和负荷时间序列，经过功率计算、净功率求和以及“除以电池容量 + 积分”后，得到电池 SOC(t) 的变化，用来回答“这个系统能不能大致支撑本地 EV 充电桩？”这样的科学问题。

**EN**: This block diagram summarizes a teaching‑level hybrid wind–solar plus storage model in Simulink: 3 days (0–72 h) of wind, irradiance, and load are converted to powers, combined into net power, scaled by battery energy, and integrated to obtain SOC(t), which helps answer whether the system can roughly support a local EV charging point.
