# EXEED 原始字段 → 规范模型映射

本文件记录 v0.2 云端只读 provider 的字段映射边界。三端实现：

- Apple：`apps/apple/ExeedCore/Data/CloudMapper.swift`
- Android：`apps/android/app/src/main/java/com/example/exeed/data/CloudMapper.kt`
- HarmonyOS：`apps/harmony/entry/src/main/ets/data/CloudMapper.ets`

## 原则

- 只映射参考集成中 `confirmed=True` 的字段；未确认或被标记为重复口径的字段不进入规范模型。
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

## 暂不映射

以下字段在参考集成中未确认、语义不稳定或当前快照形状过于有限，规范模型保持为空：

- 所有车窗状态（`*WindowState`）与天窗 / 遮阳帘状态。
- `chargingGun`、`chargingGunDc`、`chargingFlag` 与充电功率 / 上限 / 会话 / 预约字段。
- `sentinelMode`、防盗与围栏相关字段。
- SOH、循环次数、12V 电压、电池温度、车外温度、空调风量 / 模式 / 除霜 / 内循环。
- `childLock`、位置地址、停车场等没有确认来源的字段。

后续只有在真实响应或独立验证确认语义后，才扩展这张表，并同步更新三端映射与测试。
