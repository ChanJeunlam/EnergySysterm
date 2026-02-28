# 仿真结论与讨论（可写进报告）

## 科学问题 / Scientific question

**中文**：在上海一栋改造建筑屋顶布置小型风机 + 光伏 + 蓄电池，该系统能否合理支撑一个本地电动车充电点？

**EN**: If we install a small wind turbine, PV panels and a battery on the roof of a renovated building in Shanghai, can this hybrid system reasonably support a local EV charging point?

---

## 输入数据 / Input data

- **中文**：
  - 时间范围：连续 3 天，0–72 小时，步长 1 小时。
  - 风速：上海典型日曲线，约 2–4 m/s，午后略大。
  - 辐照度：钟形曲线，夜间为 0，中午约 850 W/m²；第二天设为阴天（×0.3）。
  - 负荷：EV 充电约 20 kWh/天，分布在 8:00–22:00。
- **EN**:
  - Time range: continuous 3 days, 0–72 h, 1-hour time step.
  - Wind: typical Shanghai daily pattern, ~2–4 m/s with slightly stronger winds in the afternoon.
  - Solar irradiance: bell-shaped curve, zero at night, ~850 W/m² at noon; day 2 is scaled by 0.3 to represent a cloudy day.
  - Load: about 20 kWh/day of EV charging, concentrated between 8:00 and 22:00.

---

## 主要模块 / Main model components

| 模块 / Block | 公式/实现 |
|--------------|-----------|
| 风机 / Wind turbine | \( P_{wind} = \frac{1}{2}\rho A v^3 C_p \)，切入 2.5 m/s，切出 12 m/s |
| 光伏 / PV array | \( P_{PV} = \eta A_{PV} G_t \)，η=0.18，A_PV=30 m² |
| 电池 / Battery | SOC 积分器，限幅 20%–100%，容量 50 kWh |
| 负荷 / Load | 日 20 kWh，时段内恒定功率 |

---

## 结论 / Conclusions (From the results)

- **中文**：
  - 晴天且有一定风速时，风光发电常大于充电负荷，电池 SOC 维持较高（如 60% 以上）。
  - 连续阴天且风小时，光伏与风电都偏小，SOC 逐渐下降；若不加电网，模型会触底（如 20% 限幅），说明需要电网作为备份。
  - 因此，在上海这类城市气候下，“储能 + 电网” 是让风光互补实用化的必要条件。
- **EN**:
  - On sunny days with some wind, wind + PV generation is often higher than the EV charging demand, so battery SOC stays high (around or above 60%).
  - After a cloudy, low-wind day, both wind and PV output are small, SOC gradually decreases and would hit the lower limit without grid support.
  - Therefore, under Shanghai-like urban climate conditions, combining **storage plus grid connection** is essential to make hybrid wind–solar systems practical.

---

## Discussion（收获与改进） / Discussion (What I learned and how to improve)

**中文·收获**

- 理解城市局地气候下风、光的不确定性。
- 体会简单数学建模（功率公式 + SOC 积分）如何回答“能不能支撑”这类概念问题。
- 认识到这是教学级、概念性模型，而非工程设计级模型。

**EN · Takeaways**

- I understood how variable wind and solar resources are in an urban climate like Shanghai.
- I learned how a simple mathematical model (power formulas + SOC integration) can answer a conceptual question like “can this system support an EV charger?”.
- I realized that this is a teaching-level conceptual model, not a full engineering design.

**中文·改进方向 / EN · Possible improvements**

1. **真实数据 / Real data**: use measured wind and irradiance from Shanghai weather stations instead of synthetic profiles.
2. **更复杂的物理模型 / More detailed physics models**:  
   - PV: equivalent-circuit models (single-/double-diode) with temperature effects;  
   - Battery: equivalent circuit including efficiency, internal resistance and ageing;  
   - Wind turbine: more detailed Cp(λ) curves, tower shadow, turbulence.
3. **经济性 / Economics**: study levelized cost of energy, time-of-use tariffs and on/off-grid operation strategies.

---

## 一句话总结 / One-sentence summary

**中文**：在 Simulink/MATLAB 中搭建了风光互补 + 储能的简化模型，用典型日风速与辐照度作为输入，得到“晴天有风时 SOC 高、阴天无风时需电网”的结论，并希望在未来用真实数据和更复杂的物理模型继续深化。

**EN**: I built a simplified hybrid wind–solar plus storage model in Simulink/MATLAB using typical wind and solar profiles, and found that sunny, windy days keep SOC high, whereas cloudy, calm periods require grid backup — a result I hope to refine in the future with real data and more detailed physics-based models.
