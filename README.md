# 风光互补 + 储能：上海电动车充电站 MATLAB/Simulink 模拟

## 科学问题 (Scientific Question)

**中文**：在上海一栋改造建筑的屋顶安装小型风机和光伏板，并配置蓄电池，该系统能否合理支撑一个本地电动车充电点？

**EN**: If we put a small wind turbine and some PV panels on the roof of a renovated building in Shanghai, plus a battery, can this system reasonably support a local EV charging point?

---

## 模型结构概览 / Model overview

| 部分 / Part | 内容 / Description |
|-------------|--------------------|
| **1. 输入数据 / Inputs** | 上海典型日风速曲线（约 2–4 m/s）、辐照度钟形曲线（中午峰值），**连续 3 天 (0–72 h)**。/ Typical Shanghai wind (2–4 m/s) and bell-shaped solar irradiance over 3 days (0–72 h). |
| **2. 风机模块 / Wind block** | \( P_{wind} = \frac{1}{2}\rho A v^3 C_p \)，含切入/切出限幅。/ Power law with cut-in and cut-out speeds. |
| **3. 光伏模块 / PV block** | \( P_{PV} = \eta A_{PV} G_t \)（效率×面积×辐照度）。/ Simple efficiency–area–irradiance model. |
| **4. 电池与负荷 / Battery & load** | SOC 积分器（0–100%），EV 日负荷约 20 kWh。/ SOC integrator (0–100%) with about 20 kWh/day EV load. |

---

## 文件说明

- `data_wind_solar_shanghai.m` — 生成风速、辐照度时间序列（供 Simulink From Workspace 或 MATLAB 仿真用）
- `run_hybrid_simulation.m` — **纯 MATLAB 仿真**（不打开 Simulink 即可运行）
- `build_simulink_hybrid.m` — 自动搭建 Simulink 模型（需 Simulink 许可）
- `README.md` — 本说明

---

## 快速运行（仅 MATLAB）

1. 在 MATLAB 中打开项目文件夹。
2. 运行：
   ```matlab
   run_hybrid_simulation
   ```
3. 查看生成的功率曲线与 SOC 曲线图（默认连续 3 天，0–72 小时）。

### 三天仿真图代表什么？(What does the 3-day plot show?)

- **中文**：第 1、3 天是晴天、风速中等；第 2 天是阴天、风小。图中 4 行分别是：
  1) 风速；2) 辐照度与光伏功率；3) 风机+光伏+负荷的功率平衡；4) 电池 SOC 随时间变化。
  结果显示：晴天有风时，SOC 上升或保持较高；连续阴天且风小，SOC 下降并靠近下限，需要电网补能。
- **EN**: Day 1 and 3 are sunny with moderate wind; day 2 is cloudy and calm. The four rows are:
  (1) wind speed; (2) solar irradiance and PV power; (3) power balance of wind + PV vs. load; (4) battery SOC over time.
  The result shows that on sunny and windy days SOC rises or stays high, while after a cloudy, low-wind day SOC drops towards the minimum and grid backup becomes necessary.

---

## 在 Simulink 中搭建的步骤（若不用自动脚本）

1. **准备数据**：在 MATLAB 命令窗口运行 `data_wind_solar_shanghai`，工作区会出现 `t`, `wind_speed`, `solar_irrad` 等。
2. **From Workspace**：用 `[t, wind_speed]` 和 `[t, solar_irrad]` 作为两个 From Workspace 的输入。
3. **风机**：用 MATLAB Function 块实现 \( P_{wind} = \frac{1}{2}\rho A v^3 C_p \) 及切入/切出。
4. **光伏**：Gain × 辐照度（或再用 MATLAB Function 计算 \( P_{PV} = \eta A_{PV} G_t \)）。
5. **电池**：用 Integrator，输入 = (P_wind + P_PV - P_load) / E_bat，饱和 0–1。
6. **负荷**：用预定义的日负荷曲线（From Workspace 或 Signal Builder）。

---

## 结论与讨论（可写进报告）

- **结论**：晴天且有一定风速时，风光发电常大于充电负荷，SOC 维持较高；连续阴天且风小时，SOC 下降，需依赖电网备份。
- **收获**：理解城市气候下风光的不确定性，以及储能与电网在可再生能源应用中的必要性。
- **改进方向**：接入真实风速/辐照观测数据；用更复杂的物理模型（如光伏等效电路、电池等效电路）替代简单数学关系。

---

## 依赖

- MATLAB R2016b 或更高（纯 MATLAB 仿真无需 Simulink）
- 若运行 `build_simulink_hybrid.m` 或手动搭 Simulink，需要 Simulink 许可
