# 共享协议契约

本目录存放 Apple、Android、HarmonyOS 三端共同遵守的协议约定与合成测试数据。三端各自使用 Swift、Kotlin、ArkTS 实现原生类型和网络层，不共享运行时代码，但共享字段命名与行为语义。

## 目录

```text
protocol/
├─ README.md
├─ field-mapping.md
├─ fixtures/
│  ├─ demo-vehicle.json       合成车辆摘要
│  ├─ demo-status.json        合成车辆状态
│  └─ cloud-responses.json    合成 eApp / TSP 响应包
└─ vectors/
   ├─ protocol-vectors.json   合成签名与 token 向量
   └─ request-vectors.json    合成 eApp / TSP 请求向量
```

## v0.1 约定

- **仅只读**：当前契约只覆盖车辆发现与车况快照；不定义写操作接口。
- **字段命名**：JSON 使用 camelCase，例如 `rangeTotalKm`、`auxVoltage12v`、`lastSeenAt`。
- **车辆标识**：对外只使用不透明 `vehicleId` 和 VIN 尾号 `vinSuffix`（后六位）。完整 VIN 不进入共享契约、日志或前端状态。
- **时间**：使用 UTC ISO 8601；`lastSeenAt` 沿用旧命名映射 `systemDatetime`（车辆数据时间），`reportedAt` 映射 `time`（车辆最后上报时间），`updatedAt` 表示本次快照生成时间，三者不可混用。
- **演示标记**：`provider: "mock"`、`sample: true`、`readOnly: true` 用于区分合成数据与未来的云端数据。
- **可选字段**：缺失表示“接口未返回或当前不可用”，不要用 `0` 或猜测值补全。
- **能力列表**：`capabilities` 只列当前 provider 已实现且该车可用的能力；v0.1 固定为 `["status.read", "location.read"]`。

## 现有类型

| 类型 | 关键字段 | 来源 |
| --- | --- | --- |
| 车辆摘要 | `id`、`vinSuffix`、`brand`、`series`、`trim`、`modelYear`、`powerType`、`nickname`、`role`、`online` | 车辆发现场景 |
| 电池 | `soc`、`rangeEvKm`、`rangeTotalKm`、`fuelPct`、`sohPct`、`cycles`、`auxVoltage12v`、`tempC` | EXEED-Ha 车况字段归一化后的稳定子集 |
| 门窗 / 天窗 | `doors.*`、`windows.*`、`sunroof.*` | 同上；车窗开度使用 0–100 |
| 空调 | `on`、`targetTempC`、`fanLevel`、`mode`、`seatHeat*`、`seatVent*`、`wheelHeat`、`cabinTempC`、`outsideTempC` | 同上；座椅档位 0–3 |
| 胎压 | `unit`、`fl`、`fr`、`rl`、`rr`、`warning`、`warningWheel` | 同上；单位以 `unit` 为准 |
| 充电 | `plugged`、`charging`、`powerKw`、`limitPct`、`sessionKwh`、`remainMinutes`、`schedule`、`batteryPreheat` | 同上；预约字段为应用层结构 |
| 位置 | `lat`、`lng`、`address`、`parkingSpot`、`updatedAt` | 同上；语义未确认时保留原值或空值 |
| 安防 | `sentryOn`、`sentrySensitivity`、`geofenceEnabled`、`geofenceRadiusM`、`alarmActive` | 同上；写操作不在当前契约中 |
| 扩展车况 | `telemetry`（`key` / `group` / `label` / `value` / `unit`）、`reportedAt` | EXEED-Ha 字段；confirmed 字段按语义映射，待确认字段以 `pending*` 分组透传原始值，缺失值为空 |

EXEED 原始字段（119 个，含重复口径、哨兵值和未确认枚举）到上述模型的映射表在 v0.2 落地。当前 73 个 confirmed 字段全部处理：72 个原始键映射到强类型属性或 `telemetry`，`vin` 仅用于本地标识和尾号；46 个未确认字段以原始值进入 `telemetry` 的 `pending*` 分组，不作为语义确认值使用。

正式映射表见 [field-mapping.md](field-mapping.md)：只映射 `confirmed=True` 字段，未确认或缺失字段保持为空，原始响应留在 `CloudSnapshot.raw`。

## 客户端对应位置

| 平台 | 类型与常量 | Provider 契约 |
| --- | --- | --- |
| Apple | `apps/apple/ExeedCore/Models/Vehicle.swift` | `apps/apple/ExeedCore/Data/VehicleProvider.swift` |
| Android | `apps/android/app/src/main/java/com/example/exeed/model/Vehicle.kt` | `.../data/VehicleProvider.kt` |
| HarmonyOS | `apps/harmony/entry/src/main/ets/model/Vehicle.ets` | `.../data/MockVehicleProvider.ets` |

## 协议签名与 token 工具（v0.2 第一批）

三端已经各自实现以下纯逻辑，并由 `protocol-vectors.json` 的合成向量约束：

- eApp 签名：`apiCode`、`appId`、`randomstr`、`timestamp`、`transationid` 按 key 字典序拼成 `k=v&...`，追加 `&secretKey=<secret>`，SHA-256 后 Base64 大写。
- TSP 签名：`appId`、`data`（body 中的 JSON 字符串）、`requestId`、`version`、`secretKey`、`nonce`、`timestamp` 按固定顺序拼接，HMAC-SHA256 后 Base64 大写。
- token 规范化：去除首尾空白、引号与重复的 `Bearer` 前缀，保留原始 token 内容。
- token 过期读取：读取 JWT 第二段 payload 中的数字 `exp`（不验证签名）；`needsRefresh` 在 `exp` 缺失或进入刷新提前量时返回 true。

## 本机凭据导入与存储（v0.2 第二批）

三端都提供顶部设置入口和“连接与凭据”弹层：粘贴 eApp token 后校验三段 JWT、`exp` 与有效期，再写入各平台系统安全存储。输入与状态不写日志、不回显完整 token；是否发起云端请求取决于协议配置、已保存 token 和用户选择的数据源。

| 平台 | 安全存储 | 实现位置 |
| --- | --- | --- |
| Apple | Keychain generic password，`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` | `apps/apple/ExeedCore/Security/TokenStore.swift` |
| Android | Android Keystore AES-256-GCM；密文 + IV 写入私有 SharedPreferences | `apps/android/app/src/main/java/com/example/exeed/security/` |
| HarmonyOS | Asset Store Kit，`DEVICE_FIRST_UNLOCKED` | `apps/harmony/entry/src/main/ets/security/` |

## 只读请求与响应核心（v0.2 第三批）

三端各自实现 `ExeedCloudClient`，通过 `ProtocolTransport` 与 `ProtocolEnvironment` 注入网络层、时间与随机源：

- `fetchVehicles(eappToken)`：构造并签名车辆列表请求，解析列表或 `vehList` 对象。
- `refreshSdkSession(eappToken)`：换取 `sdk_token`、`sdk_refresh_token`、`userId` 等，并从 JWT 读取过期时间。
- `fetchStatus(vin, userId, sdkToken)`：构造 TSP / NTSP 车况请求，返回原始状态对象。
- 错误分类：`configuration`、`auth`、`api`、`http`、`invalidResponse`；认证失败与业务错误分开，错误信息不回显 token 或请求头。
- 共享请求向量：`protocol/vectors/request-vectors.json`；共享响应包：`protocol/fixtures/cloud-responses.json`。全部使用合成 appId、secret、token、VIN 与数据。

三端已接入实际 HTTP transport、`sdk_token` 内存缓存与只读 UI；演示数据仍保留为默认数据源，真实账号联调尚未完成。

| 平台 | 客户端实现 | 测试 |
| --- | --- | --- |
| Apple | `apps/apple/ExeedCore/Protocol/ProtocolTypes.swift`、`ExeedCloudClient.swift`、`SystemProtocolEnvironment.swift` | `ExeedCoreTests/ExeedCloudClientTests.swift`（GitHub Actions macOS XCTest 已通过） |
| Android | `apps/android/app/src/main/java/com/example/exeed/protocol/ProtocolTypes.kt`、`ExeedCloudClient.kt`、`SystemProtocolEnvironment.kt` | `app/src/test/java/com/example/exeed/ExeedCloudClientTest.kt`，读取共享夹具，JUnit 通过 |
| HarmonyOS | `apps/harmony/entry/src/main/ets/protocol/ProtocolTypes.ets`、`ExeedCloudClient.ets`、`SystemProtocolEnvironment.ets` | 随 ArkTS 编译与 HAP 构建验证 |

当前三端已实现原生 HTTP transport、`ExeedCloudVehicleProvider`（内存 `sdk_token` 缓存、到期前刷新、TSP 认证失败重试一次）以及 UI“演示数据 / 云端只读”切换、加载/错误态、手动刷新、前台 60 秒自动刷新和三套主题；后台刷新与运行环境验证仍待补齐。

签名向量使用测试专用 appId / secret，例如 `test-eapp-secret`、`test-tsp-secret`，不代表任何真实服务配置。向量与三端测试位置：

| 平台 | 实现 | 测试 |
| --- | --- | --- |
| Apple | `apps/apple/ExeedCore/Protocol/` | `apps/apple/ExeedCoreTests/ProtocolCoreTests.swift` |
| Android | `apps/android/app/src/main/java/com/example/exeed/protocol/` | `app/src/test/java/com/example/exeed/ExeedSigningTest.kt`、`TokenToolsTest.kt` |
| HarmonyOS | `apps/harmony/entry/src/main/ets/protocol/` | 尚无本地测试，随 ArkTS 编译验证 |

## v0.2 还需要补充的内容

1. 后台刷新与生命周期策略。
2. Apple 与 HarmonyOS 界面运行验证、真实账号联调；对其余 46 个已以原始值展示的未确认字段逐项验证后再提升为 confirmed 映射。
3. 日志脱敏与抓包验证的自动化检查。

## 安全规则

- 本目录与测试夹具只使用合成数据。
- `protocol/` 中不出现协议密钥、用户 token、完整 VIN、真实坐标、手机号或抓包原始响应。
- 三端日志、错误信息和测试失败输出遵守同样的脱敏规则。
