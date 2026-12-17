# 架构与边界

本文说明 v0.1 已实现的三端结构，以及 v0.2 之后要遵守的扩展边界。参考仓库取舍见 [reference-analysis.md](reference-analysis.md)。

## 1. 目标与形态

**目标**

- 为 EXEED 车主提供 Apple、Android、HarmonyOS 三个原生 App。
- 先接只读云端数据，再在可验证的前提下逐项开放写操作。
- 三端遵守同一份协议契约、字段命名与安全规则，同时保留各平台原生体验。
- 让 mock、云端和未来其他数据源可以互换，测试不依赖真实车辆。

**明确不做**

- 网页版、PWA、WebView 外壳、小程序、后端 BFF。
- BLE / UWB 数字钥匙、钥匙签发与近场认证。
- 摄像头实时视频流、录像与云端存储。
- 未验证的远程启动、发动机、空调等写操作。
- 多租户 SaaS、公开注册和云端账号体系。
- 把参考原型的设计接口或演示数字当作真实数据。

## 2. 系统上下文

```mermaid
flowchart TB
  subgraph Apple["apps/apple · SwiftUI / Swift"]
    AUI["视图与导航"] --> ACore["ExeedCore: 模型 + Provider"]
    ACore -. "v0.2 只读" .-> ACloud["EXEED 云端客户端"]
    ACloud -.-> AStore["Keychain"]
  end

  subgraph Android["apps/android · Kotlin / Compose"]
    DUI["视图与导航"] --> DCore["model + VehicleProvider"]
    DCore -. "v0.2 只读" .-> DCloud["EXEED 云端客户端"]
    DCloud -.-> DStore["Keystore / 加密偏好"]
  end

  subgraph Harmony["apps/harmony · ArkTS / ArkUI"]
    HUI["视图与导航"] --> HCore["model + VehicleProvider"]
    HCore -. "v0.2 只读" .-> HCloud["EXEED 云端客户端"]
    HCloud -.-> HStore["Asset Store Kit"]
  end

  Contract["protocol/ 契约与合成夹具"] -.-> ACore
  Contract -.-> DCore
  Contract -.-> HCore

  ACloud -.-> EApp["eApp 网关"]
  ACloud -.-> TSP["NTSP / TSP"]
  DCloud -.-> EApp
  DCloud -.-> TSP
  HCloud -.-> EApp
  HCloud -.-> TSP
```

系统中没有本项目自有的服务端。三端各自直接请求车厂云端，各自保存自己的会话；共享的是协议规范、测试样例和设计资产，而不是运行时代码。

## 3. v0.1 已实现结构

### 3.1 平台与职责

| 平台 | 工程位置 | UI | 核心层 | 数据来源 | 当前验证 |
| --- | --- | --- | --- | --- | --- |
| Apple | `apps/apple` | SwiftUI App 目标 `ExeedApp` | `ExeedCore` framework | `MockVehicleProvider` / 云端只读 Provider | GitHub Actions：XcodeGen、模拟器 XCTest 与 unsigned IPA 通过 |
| Android | `apps/android` | Jetpack Compose 单 Activity | `model/` + `data/` 包 | `MockVehicleProvider` / 云端只读 Provider | debug APK 与 33 项单元测试通过；模拟器运行验证 |
| HarmonyOS | `apps/harmony` | ArkUI 页面 `pages/Index` | `model/` + `data/` 目录 | `MockVehicleProvider` 与演示常量 / 云端只读 Provider | debug HAP 构建通过；未做模拟器 / 真机运行验证 |

三端都只有一个一级入口与六个底部 Tab：

`首页` · `控车` · `充电` · `报告` · `钥匙` · `安防`

首页与其余五个 Tab 读取同一份 `VehicleStatus` / `VehicleSummary`。首页渲染车辆概览；控车、充电、报告、钥匙、安防渲染当前只读字段、缺失值和接入进度，写操作以门禁说明标注。

### 3.2 Provider 契约

界面只依赖各平台的 Provider 抽象与规范模型，不直接接触协议细节。

Apple（`ExeedCore/Data/VehicleProvider.swift`）：

```swift
public protocol VehicleProvider: Sendable {
    var name: String { get }
    func listVehicles() -> [VehicleSummary]
    func getStatus(vehicleId: String) throws -> VehicleStatus
}
```

Android（`data/VehicleProvider.kt`）：

```kotlin
interface VehicleProvider {
    val name: String
    fun listVehicles(): List<VehicleSummary>
    fun getStatus(vehicleId: String): VehicleStatus
}
```

HarmonyOS（`data/MockVehicleProvider.ets`）：

```ts
export interface VehicleProvider {
  name: string;
  listVehicles(): VehicleSummary[];
  getStatus(vehicleId: string): VehicleStatus;
}
```

三端的同步签名当前都只做本地内存 / 演示数据读取。v0.2 使用网络后，Apple 与 HarmonyOS 版本会改成异步接口；Android 的接口可改成 `suspend` 或返回 `Result`。这一变更由各端适配器和 UI 一起完成，不改变规范模型。

### 3.3 数据契约

共享说明与夹具见 [protocol/README.md](../protocol/README.md)。

- **车辆标识**：不透明 `vehicleId` + `vinSuffix`（VIN 后六位）。完整 VIN 不进入共享契约、界面、日志或错误上报。
- **状态分组**：`battery`、`doors`、`windows`、`sunroof`、`climate`、`tires`、`charging`、`location`、`security`、`capabilities`。
- **时间语义**：`lastSeenAt` 是车辆最后一次上报，`updatedAt` 是本次快照生成时间，必须分别展示。
- **数据来源**：`provider: "mock"`、`sample: true`、`readOnly: true` 标识 v0.1 演示数据。
- **缺失值**：可选字段缺失表示“接口未返回或当前不可用”，不用 `0` 或猜测值补全。
- **能力声明**：只列当前适配器已实现且该车可用的能力；协议目录中存在不代表实际可用。
- **共享边界**：`protocol/fixtures/` 是合成样例，三端当前各自在 provider 中写死同类演示数据；v0.2 增加解码与契约测试，保证三端与夹具一致。
- **云端映射**：`CloudMapper` 把 73 个 confirmed 字段映射到规范模型（72 个原始键，`vin` 仅尾号）；46 个未确认字段以原始文本进入 `TelemetryField` 的 `pending*` 分组，不进入强类型语义字段。`VehicleStatus.telemetry` 固定输出 86 个字段；规则见 [field-mapping.md](../protocol/field-mapping.md)。

### 3.4 界面与设计系统

- 视觉语言来自参考原型的深色座舱风格：深空黑背景、青绿 / 蓝色强调、细边卡片、大号等宽数字、底部胶囊导航。
- 车辆线稿与应用图标是本项目自有资产，源文件在 `design/`；各端使用同一份 PNG。
- Apple 使用 SF Symbols，Android 使用 Material Icons，HarmonyOS 使用系统 `SymbolGlyph`。
- v0.1 只实现深色主题；v0.2 已补齐深色 / 白天 / 自动三套主题，三端使用相同令牌与“电量 × 时段”规则，实测对比度见 [themes.md](themes.md)。
- 三端都显示数据源标签（“演示数据 · 未连接云端”或“云端数据 · 只读”）与页面尾部只读说明。
- 除首页外的控车、充电、报告、钥匙、安防五个模块读取当前 `VehicleStatus` / `VehicleSummary`：控车按驾驶摘要、车身、空调、后排座椅、轮胎温度分组；充电展示 SOC、续航口径（CLTC / WLTC / 原始燃油续航）、充电口与交流输入；报告展示平均能耗、补能后统计、能量分配、数据时间以及 46 个待确认字段的原始值分组。页面使用分组指标卡、详情行、电量进度条、能力接入进度与空状态；缺失字段显示“未知 / -- / 状态未知”，未接入能力不生成模拟数据。
- 写操作入口在页面内以门禁说明标注；不出现可点击的假开关。三端保持同一信息结构，平台图标与系统符号按各自规范实现。

### 3.5 平台工程约定

| 项 | Apple | Android | HarmonyOS |
| --- | --- | --- | --- |
| 构建配置 | `project.yml`（XcodeGen） | Gradle Kotlin DSL | `build-profile.json5` + `hvigorfile.ts` |
| 版本 / 工具 | iOS 17+、Swift 5 语言模式、Xcode 16+ | JDK 17、AGP 8.7.2、Kotlin 2.0.21、Gradle 8.9、Compose BOM 2024.12.01 | DevEco Studio 6.0.1、HarmonyOS 6.0.1(21)、Hvigor 6.21.x、modelVersion 6.0.1 |
| 最低系统 | iOS 17.0 | Android 8.0（API 26） | HarmonyOS 6.0.1（API 21） |
| 包标识占位 | `com.example.exeed` | `com.example.exeed` | `com.example.exeed` |
| 图标 / 资源 | Asset Catalog | `mipmap-*` + `drawable-nodpi` | `resources/base/media` |
| 单元测试 | XCTest（`ExeedCoreTests`） | JUnit 4（`app/src/test`） | 尚未添加 Hypium 测试 |
| 真实网络权限 | 系统默认（生产网关使用 HTTPS） | Manifest 已声明 `INTERNET` | `module.json5` 已声明 `ohos.permission.INTERNET` |

`.xcodeproj` 不入库；它由 `xcodegen generate` 在 macOS 上生成。Android 的 Gradle wrapper、HarmonyOS 的 `oh-package-lock.json5` 等可复现构建所需的文件随源码保留（由 `.gitignore` 控制）。

## 4. 云端只读接入（v0.2 设计）

三端各自实现同一套只读流程，语义保持一致：

> 当前进展：三端已实现 eApp / TSP 签名、token 规范化、本机凭据导入与系统安全存储、只读客户端、确认字段的规范映射、原生 HTTP transport 与只读云端 Provider，并在 UI 中接入“演示数据 / 云端只读”切换、加载/错误状态、手动刷新和三套主题；除首页外的五个模块已补为只读模块数据页，EXEED-Ha 的 119 个车况字段均有只读展示（73 confirmed + 46 待确认原始值）。协议参数和 token 齐全时才会发起云端请求。为避免频繁刷新唤醒车辆，三端已关闭自动轮询，只保留首次加载与手动刷新。Android 本地模拟器已用个人账号完成一次云端只读取数；Apple / HarmonyOS 的真实账号运行态仍待验证。

1. **导入 eApp token。** 在 App 的受保护设置流程中粘贴 eApp token；客户端校验格式后保存。参考实现尚无闭环的星途短信登录入口，所以 v0.2 不假设可以自动登录。
2. **获取车辆。** 按 eApp 签名规则调用车辆列表接口；在本地维护 `vehicleId ↔ VIN` 映射，对外只展示脱敏信息。
3. **换取 sdk_token。** 用 eApp token 调用 SDK token 刷新接口，保存短期 token 与用户标识；以 JWT `exp` 计算刷新时机，不写死天数。
4. **读取车况。** 按 TSP / NTSP 签名规则调用状态接口；请求体里的 `data` 是 JSON 字符串，签名与头字段按上游要求构造。
5. **规范化映射。** 把 confirmed 原始字段映射到各端 `VehicleStatus` 与 `TelemetryField`；未确认字段只以原始值进入 `pending*` 分组并标注待确认，不猜测含义；缺失值保持为空并在页面显示未知。
6. **刷新与保活。** 根据 token 过期时间和上游要求刷新；认证失败转为“重新导入 token”状态，不做无限重试。

### 4.1 安全存储

| 平台 | 推荐存储 | 约束 |
| --- | --- | --- |
| Apple | Keychain generic password；`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` | 已实现 `KeychainTokenStore`；不写 UserDefaults、不进入日志 |
| Android | Android Keystore AES-256-GCM 密钥加密 token，密文与 IV 写入应用私有 SharedPreferences | 已实现 `AndroidTokenStore`；明文不落盘；`allowBackup=false` 已设置 |
| HarmonyOS | Asset Store Kit（`@kit.AssetStoreKit`），`DEVICE_FIRST_UNLOCKED` | 已实现 `AssetTokenStore`；不写明文 preferences；日志与错误上报脱敏 |

三端均已交付“连接与外观”入口：从顶部设置按钮打开，可粘贴 eApp token、校验 JWT 与过期时间、保存到系统安全存储并清除；同一弹层还提供“演示数据 / 云端只读”数据源选择、深色 / 白天 / 自动三套外观和数据刷新说明。云端选项在缺少协议参数或 token 时禁用。选择云端后会显示加载态，并在网络、认证或响应异常时显示错误态与“重试 / 打开凭据设置 / 使用演示数据”操作；成功时展示真实映射结果并提供手动刷新。Android 模拟器已验证凭据持久化、数据源切换、协议参数缺失态、云端网络错误态、回退演示数据、主题切换与重启持久化；Apple 已由 GitHub Actions macOS runner 执行 XCTest 并生成 unsigned IPA；HarmonyOS 通过编译与 HAP 构建，未在模拟器/真机运行。

### 4.2 App 级协议参数

参考 SDK 将 app 级协议参数编译进客户端。本项目沿用该形态，因此这些参数不应被视为秘密，也不应被当作安全边界；它们不是用户账号凭据。仓库只放占位配置与合成测试向量，真实取值通过构建环境注入：Android 使用环境变量写入 `BuildConfig`，Apple 使用 build settings 写入 `Info.plist`，HarmonyOS 读取被忽略的 `rawfile/protocol_config.json`。键名与步骤见 [configuration.md](configuration.md)。用户 token 仍是需要保护的敏感数据。

### 4.3 刷新策略、新鲜度与错误

- 为避免频繁请求唤醒车辆，三端不自动轮询车况，也不提供自动刷新开关；云端数据只在应用首次加载、切换数据源或用户手动点击刷新时请求。应用不运行时不调度后台任务。
- `lastSeenAt` 与 `updatedAt` 分开展示；车辆离线、数据陈旧时明确标记，不把接口成功等同于实时数据。
- 上游超时、认证失败、限流与业务错误映射为稳定错误类型；只对明确的认证错误做一次 token 刷新后重试，不自动重试控制指令。
- 不支持的网络协议 / 车型能力明确报错或隐藏入口，不静默降级为猜测值。

### 4.4 协议事实参考

实现前必须以实测和上游响应校准，以下是高层要点，不包含密钥：

- eApp 请求包含排序后的参数串、appId、随机串、时间戳、交易号与签名；签名由 SHA-256 + Base64 大写构成。
- TSP / NTSP 车况请求使用 HMAC-SHA256；参与签名的字段包括 body 中的 `data` 字符串、`requestId`、`version`、`nonce`、`timestamp` 以及 app 级密钥。`userId` 与 `access_token` 在请求头中，不在签名串中。
- 两个上游对时间戳新鲜度敏感；设备时钟偏差需要校准或给出明确错误。
- 参考仓库对 eApp token 有效期的描述存在 30 天与约 2 年的冲突；实现只信任 JWT `exp` 和实际响应。
- 以上来自 EXEED-Ha 的只读验证；不同车型的兼容性仍需逐项确认。

## 5. 写操作设计护栏（v0.3）

写操作不是“把按钮打开”这么简单。进入 v0.3 前，三端需要共享同一套语义并分别实现：

1. **动作目录**：按动作记录所需参数、范围、前置条件、车型能力和验证状态。未验证的动作不出现在可调用目录中。
2. **车辆能力判断**：结合账号角色、车型、硬件配置和云端返回的能力字段；目录存在不代表硬件可用。
3. **异步命令模型**：
   - 提交后返回 `commandId` 与 `accepted`；
   - 通过轮询或事件通道获取最终状态；
   - 状态至少区分 `accepted`、`sent`、`succeeded`、`failed`、`timeout`、`unknown`。
4. **幂等与不自动重发**：每次写操作带唯一请求键；同一键只产生一个命令。网络中断或超时保留原请求标识与票据，不自动再次下发。
5. **危险动作确认**：解锁、车窗、尾门、空调等动作在客户端做明确确认；服务端仍是最终校验方。
6. **审计与限流**：本地记录动作、车辆、参数摘要、结果与时间；敏感字段与位置不写日志；按动作和车辆限制提交频率。
7. **回滚与对账**：UI 更新只能在有明确回执或状态补丁时生效，失败后回退；结果不确定时提示用户刷新车况。

这些护栏参考 chery-cloud-sdk 的回执语义与未验证动作显式开启设计，但具体 EXEED 动作与参数需独立验证。

## 6. 安全边界

| 边界 | 要求 |
| --- | --- |
| App → 上游 | 仅 HTTPS；系统 TLS 校验开启；不在第三方分析 SDK 中携带 token、VIN 或位置 |
| 凭据存储 | 系统安全存储；不写入代码仓库、日志、崩溃报告或备份的公开区域 |
| 车辆标识 | UI、日志与共享契约只使用不透明 `vehicleId` 与 VIN 尾号；完整 VIN 仅存在本地映射 |
| 写操作 | 能力校验、确认、幂等、限流、审计、不自动重发 |
| 发布 | 正式签名、隐私清单、最小权限、依赖与许可证审查 |
| 源码 | 不提交真实抓包、账号信息、完整 token、位置或第三方受限源码 |

## 7. 关键决策记录

| 编号 | 决策 | 理由与代价 |
| --- | --- | --- |
| ADR-001 | 只做 Apple / Android / HarmonyOS 原生 App | 需求明确；三端原生 SDK 与系统能力完整；代价是三套 UI、三套测试与发布流程 |
| ADR-002 | 不保留网页版、PWA、WebView 或 BFF | 形态纯粹、无自建服务端运维；代价是 app 级协议参数随客户端分发，可被逆向量取 |
| ADR-003 | v0.1 只读，写操作按动作验证后发布 | 优先建立能力、回执和审计护栏；代价是产品迭代速度较慢 |
| ADR-004 | 共享 `protocol/` 契约与夹具，各端原生实现 | 保证字段与安全语义一致，同时保留平台原生开发体验；代价是契约变更需要三端同步 |
| ADR-005 | UI 使用不透明 `vehicleId`，不展示完整 VIN | 降低日志、错误上报和截图中的敏感信息；代价是本地维护映射 |
| ADR-006 | 主题先交付深色，v0.2 补齐三套主题 | 已在 v0.2 补齐；规则与实测对比度见 [themes.md](themes.md) |
| ADR-007 | BLE / 摄像头 / ADAS 暂不纳入首个云端 SDK 版本 | 范围、安全与数据来源都应独立评估；代价是原型中的部分亮点延后 |
| ADR-008 | 不复制参考仓库源码与资产 | 许可证和来源可追溯；代价是部分实现需要独立重写 |

## 8. 验证与失败模式

| 失败模式 / 验证项 | 现状 / 计划 |
| --- | --- |
| Android 构建与测试 | 已通过：`assembleDebug`、34 项 `testDebugUnitTest`；模拟器验证首页、扩展后的五个只读模块页、数据接入进度与待确认原始字段分组、凭据存储、数据源切换、云端错误态及主题切换/持久化；自动轮询已移除 |
| HarmonyOS 构建 | 已通过：debug `assembleHap`，生成未签名 HAP；五个只读模块页通过 ArkTS 编译与 HAP 打包；尚未运行到模拟器 / 真机 |
| Apple 构建 | GitHub Actions `macos-15` runner 已通过 XcodeGen、模拟器 XCTest 与 unsigned archive/IPA 构建；119 个字段接入与待确认原始值的代码已在 run 49995622325 通过；Windows 本地未直接运行 Xcode |
| 只读模块页面 | 三端已把五个非首页 Tab 改为当前模型的只读数据页；EXEED-Ha 的 119 个字段均有只读展示（73 confirmed + 46 待确认原始值，VIN 仅尾号），报告页提供 5 个待确认原始值分组；Android 模拟器验证扩展页面、真实云端数据与接入进度说明，HarmonyOS ArkTS 编译与 HAP 打包通过，Apple GitHub Actions（run 49995622325）通过；自动轮询已关闭，仅首次加载与手动刷新 |
| 协议签名与 token 工具 | 三端已实现并共享合成向量；Android JUnit 通过、HarmonyOS 编译通过、Apple XCTest 已在 GitHub Actions macOS runner 通过 |
| 本机凭据导入与存储 | 三端已实现；Android 模拟器验证导入、Keystore 密文落盘、重启读取、清除；HarmonyOS 编译通过；Apple 已随 XCTest 在 macOS runner 编译通过，Keychain 运行时待真机/模拟器验证 |
| 主题与刷新策略 | Android 调色板与对比度测试通过，模拟器验证浅色 / 深色 / 自动主题与持久化；三端已移除自动刷新开关和 60 秒轮询，只保留首次加载与手动刷新，避免唤醒车辆 |
| 真实云端接入 | v0.2 代码与 UI 已接入；Android 本地模拟器在本地注入应用级协议参数并导入个人账号 token 后，成功读取云端只读车况（凭据不入库）；Apple / HarmonyOS 的真实账号运行态仍待验证 |
| token 过期 / 无效 | 导入阶段拒绝非 JWT / 无 `exp` / 已过期 token；TSP 认证失败时自动换取一次 `sdk_token` 并重试，仍失败则提示重新导入；eApp token 失效不自动循环 |
| 数据陈旧或车辆离线 | v0.2 设计：显示上报时间与离线状态，不伪造实时刷新 |
| 写操作结果不确定 | v0.3 设计：保留原请求与票据，只查询原请求，不自动重发 |

测试策略：

- Apple：`ExeedCoreTests` 覆盖演示数据、格式化、签名向量、token 规范化、协议客户端、字段映射与待确认原始字段；已在 GitHub Actions 的 macOS runner 通过 XcodeGen、模拟器 XCTest 和 unsigned archive 构建。
- Android：JUnit 覆盖演示 provider 的契约字段、时间派生与未知车辆错误，时间 / 数字 / 胎压格式化，签名向量、token 规范化、协议客户端、字段映射、扩展 confirmed 字段与 46 个待确认原始字段、云端 Provider、transport 与主题解析/对比度；系统安全存储、数据源切换与主题通过模拟器手工验证，Instrumentation 自动化待补。
- HarmonyOS：当前依赖 ArkTS 编译与 HAP 打包；协议工具与 Asset Store 封装已实现，运行测试待加入 Hypium 或等价框架。
- 三端共同：以 `protocol/fixtures/` 为基准补契约测试；真实账号测试显式 opt-in，不进入默认 CI。
