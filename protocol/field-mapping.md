# EXEED 原始字段 → 规范模型映射

本文件记录 v0.2 云端只读 provider 的字段映射边界。三端实现：

- Apple：`apps/apple/ExeedCore/Data/CloudMapper.swift`
- Android：`apps/android/app/src/main/java/com/example/exeed/data/CloudMapper.kt`
- HarmonyOS：`apps/harmony/entry/src/main/ets/data/CloudMapper.ets`

## 原则

- 只映射参考集成中 `confirmed=True` 的字段。EXEED-Ha 的 119 个字段中，73 个 confirmed 字段全部纳入处理，46 个未确认字段不进入规范模型。
- 缺失、非法值、未确认字段保持 `nil` / `null` / `undefined`；UI 显示“--”“状态未知”或隐藏，不用 0、空字符串或演示值补齐。
- 原始响应仍保存在 `CloudSnapshot.raw` 中，供后续确认映射和诊断使用，不进入日志。
- 完整 VIN 只用于本地标识、接口请求和内部映射；对外 `VehicleSummary.id` 为带固定前缀的 SHA-256 截断，界面只显示 VIN 后六位。
- 原始 `systemDatetime` 是无时区字符串，按设备本地时区解释后转为 UTC ISO 8601（例如 `2026-12-06 22:23:38` 在 Asia/Shanghai 为 `2026-12-06T14:23:38Z`）。
- 综合续航 `rangeTotalKm` 在 EV 与燃油续航都存在时取两者之和；任一缺失时为空。

## 已确认映射

| 原始字段 | 规范字段 | 规则 |
| --- | --- | --- |
| `electricitySurplus` | `battery.soc` | 0–100 整数；越界为空 |
| `oilSurplus` | `battery.fuelPct` | 0–100 整数；越界为空 |
| `vcuElectricitymileage` | `battery.rangeEvKm` | 非负整数 |
| `vcuFuelMileage` | 综合续航的一部分 | 与 `vcuElectricitymileage` 同时存在时求和到 `battery.rangeTotalKm` |
| `doorLock` | `doors.locked` | `0` = 已锁定；`1` = 未锁定；其他为空 |
| `frontLeftDoor`、`frontRightDoor`、`backLeftDoor`、`backRightDoor` | `doors.frontLeft` / `frontRight` / `rearLeft` / `rearRight` | `0` = `closed`；`1` = `open`；其他为空 |
| `trunkDoor`、`hood` | `doors.trunk` / `hood` | 同上 |
| `airState` | `climate.on` | `0` = 开启；`1` = 关闭；其他为空 |
| `inCarTemperature` | `climate.cabinTempC` | 数值，单位 °C |
| `lAreaTemp` | `climate.targetTempC` | 主驾设定温度，数值 °C |
| `dSeatHeatingState`、`dSeatVentilateState` | `climate.seatHeatDriver`、`seatVentDriver` | 0–3 档；越界为空 |
| `pSeatHeatingState`、`pSeatVentilateState` | `climate.seatHeatPassenger`、`seatVentPassenger` | 0–3 档；越界为空 |
| `steerWheelHeatLevel` | `climate.wheelHeat` | 1–3 = true；4 = false；其他为空 |
| `leftFrontTyrekPa`、`rightFrontTyrekPa`、`leftRearTyrekPa`、`rightRearTyrekPa` | `tires.fl` / `fr` / `rl` / `rr` | 单位 kPa；0 或越界为空；`tires.unit = "kpa"` |
| `lFrontTyreCall`、`rFrontTyreCall`、`lRearTyreCall`、`rRearTyreCall` | `tires.warning`、`tires.warningWheel` | 任一为 `1` 时告警并记录轮位；全部为 `0` 时正常；部分缺失时为空 |
| `remainingCharge` | `charging.remainMinutes` | 剩余充电分钟数；0–100000 |
| `lat`、`lon` | `location.lat` / `lng` | 合法范围且不同时为 0 才写入；否则为空 |
| `online` | `online` | `0` = 离线；`1` = 在线；其他为空 |
| `systemDatetime` | `lastSeenAt` | 本地无时区时间 → UTC ISO；解析失败为空 |
| 抓取时刻 | `updatedAt` | 由 provider 生成 UTC ISO |

当坐标有效时，`location.updatedAt` 使用 `lastSeenAt`，`capabilities` 追加 `location.read`。

## 扩展 confirmed 字段（第 8 批）

前 32 个原始字段继续映射到 `VehicleStatus` 的强类型属性；其余 confirmed 字段以 `TelemetryField` 列表展示。每个字段固定为 `{ key, group, label, value, unit }`，`value` 为空时页面显示“未知”或“--”。分组只决定展示位置，不改变原始字段含义。

| 分组 | 原始字段 | 页面标签 / 单位 | 说明 |
| --- | --- | --- | --- |
| `range` | `vcuFuelMileage`、`vcuElectricitymileageCltc`、`vcuElectricitymileageWltc`、`vcuFuelMileageCltc`、`vcuFuelMileageWltc` | 燃油续航、纯电续航·CLTC、纯电续航·WLTC、燃油续航·CLTC、燃油续航·WLTC / km | `vcuFuelMileage` 此前只参与综合续航求和，现在单独显示 |
| `drive` | `odometer`、`gearState`、`speedCar`、`hVoltageState`、`electricityCall` | 总里程 km、挡位、车速 km/h、高压系统状态、电量提醒标记 | `gearState` 10=P、11=R、13=D，其他值保留；`hVoltageState` 0=断开 1=接通；`electricityCall` 0=正常 1=有提醒 |
| `chargingInput` | `chargingCoverState`、`acCurrent`、`acVoltage`、`acPower` | 充电口状态、交流充电电流 A、交流充电电压 V、慢充功率 kW | `chargingCoverState` 0=关闭 1=打开；`acPower` 优先按 `acCurrent × acVoltage ÷ 1000` 计算，缺少电流或电压时回退到直接的 `acPower` 字段 |
| `efficiency` | `averageElectricity`、`averageFuel` | 平均电耗 kWh/100km、平均油耗 L/100km | 只读统计 |
| `sinceCharge` | `afterChargingMileage`、`afterChargingAverageEnergy`、`afterChargingAverageSpeed` | 充电后行驶里程 km、充电后平均电耗 kWh/100km、充电后平均车速 km/h | 只读统计 |
| `sinceRefuel` | `afterAddOilMileage`、`afterAddOilAverageEnergy`、`afterAddOilAverageSpeed` | 加油后行驶里程 km、加油后平均能耗 L/100km、加油后平均车速 km/h | 只读统计 |
| `energyBreakdown` | `afterEnergyLowVoltageRate`、`afterEnergyOtherRate`、`afterEnergyThermalRate`、`afterEnergyTravelRate` | 能量分配·低压、能量分配·其他、能量分配·空调、能量分配·行驶 / % | 只读统计 |
| `tireBar` | `lFrontTyre`、`rFrontTyre`、`lRearTyre`、`rRearTyre` | 左前/右前/左后/右后胎压 / bar | 与 `leftFrontTyrekPa` 等 kPa 字段并存，展示时明确区分口径 |
| `tireTemp` | `lFrontTyreTemp`、`rFrontTyreTemp`、`lRearTyreTemp`、`rRearTyreTemp` | 左前/右前/左后/右后胎温 / °C | 只读 |
| `rearSeats` | `lSeatHeatingState2`、`lSeatVentilateState2`、`mSeatHeatingState2`、`mSeatVentilateState2`、`rSeatHeatingState2`、`rSeatVentilateState2` | 左后/中排/右后座椅加热、通风 | 0=关闭，1/2/3=一/二/三档 |

另外两个 confirmed 字段：

- `time` → `VehicleStatus.reportedAt`，页面标签为“最后上报时间”，与 `systemDatetime` 派生的 `lastSeenAt`（“车辆数据时间”）分开显示。
- `vin` → 只用于本地标识和 `VehicleSummary.vinSuffix`；完整 VIN 不进入页面、不进入日志、不进入 `TelemetryField`。

当前覆盖统计：`CloudMapper` 引用 72 个 confirmed 原始键，`vin` 通过车辆列表做内部标识并只展示尾号；因此 73 个 confirmed 字段全部有处理。46 个未确认字段保持不映射。

页面放置：

- 控车：`drive`、车身、空调、`rearSeats`、`tireBar` + `tireTemp`，并补充 kPa 原始胎压和告警车轮；
- 充电：`range`、`chargingInput`、充电状态与电池健康；
- 报告：当前快照、`efficiency`、`sinceCharge`、`sinceRefuel`、`energyBreakdown` 与数据接入进度；
- 钥匙：车辆访问、车辆档案、VIN 后六位与数字钥匙空状态；
- 安防：位置、安全状态与两个时间字段。

## 暂不映射

剩余 46 个字段在参考集成中未确认（`confirmed=False` 或未标记 confirmed），语义不稳定或当前快照形状过于有限，规范模型保持为空。其中 6 个旧口径续航字段还被参考集默认禁用。当前包括：

- 所有车窗状态（`*WindowState`）与天窗 / 遮阳帘状态。
- `chargingGun`、`chargingGunDc`、`chargingFlag` 与充电功率 / 上限 / 会话 / 预约字段。
- `sentinelMode`、防盗与围栏相关字段。
- SOH、循环次数、12V 电压、电池温度、车外温度、空调风量 / 模式 / 除霜 / 内循环。
- `childLock`、位置地址、停车场等没有确认来源的字段。
- 充电桩数据、电池包绝缘、尾翼 / 尾门动作、车辆就绪状态、车况类型标记、计费与时间提醒类未确认字段。

后续只有在真实响应或独立验证确认语义后，才扩展这张表，并同步更新三端映射与测试。
