# 项目路线图

项目只交付 Apple、Android、HarmonyOS 三个原生 App。路线按“先可读、再可控、后洞察”推进；每个里程碑都必须能独立验收，不用演示数据替代缺失的真实能力。

> 当前进度：v0.1 已提交；v0.2 第一至十批已落地并完成三端构建验证（数据源切换、三套主题、五个只读模块数据页、EXEED-Ha 119 个字段接入与手动刷新）；剩余 Apple / HarmonyOS 运行环境验证、真实账号联调，以及尚无数据源的历史行程、驾驶评分与智驾能力。

## v0.1 — 原生三端骨架（已完成）

**目标**：建立三端能构建、能测试、能继续扩展的工程底座，并统一演示数据、设计和协议边界。

- [x] `apps/apple`：SwiftUI 应用 + `ExeedCore` framework + XCTest + XcodeGen `project.yml`
- [x] `apps/android`：Compose 单 Activity、六个底部 Tab、Provider、JUnit、Gradle 8.9 wrapper
- [x] `apps/harmony`：ArkUI 单 Ability、六个底部 Tab、Provider、系统 `SymbolGlyph` 图标、DevEco 6.0.1 配置
- [x] 共享模型：车辆摘要、电池、门窗、天窗、空调、胎压、充电、位置、安防
- [x] 自有设计资产：车辆线稿 SVG / PNG、应用图标、各端启动图标
- [x] 共享协议契约和合成夹具：`protocol/README.md`、`protocol/fixtures/*.json`
- [x] 三端一致的深色首页与五个功能预览页，明确标注“演示数据 / 只读 / 尚未启用”
- [x] Android：`assembleDebug`、`testDebugUnitTest` 通过；模拟器启动、Tab 切换与截图验证
- [x] HarmonyOS：`assembleHap` debug 构建通过，生成未签名 HAP
- [x] Apple：源码、资源与 XcodeGen 工程配置完成；待 macOS 上首次构建验证
- [x] 文档：README、参考仓库分析、架构、路线图

**验收证据**

- Android APK：`apps/android/app/build/outputs/apk/debug/app-debug.apk`；截图见 README。
- HarmonyOS HAP：`apps/harmony/entry/build/default/outputs/default/entry-default-unsigned.hap`。
- 三端 v0.1 都没有申请网络权限、没有真实云端请求、没有写接口。

**遗留**

- Apple 在 macOS / Xcode 上的首次生成、编译与测试。
- HarmonyOS 在 DevEco 模拟器或真机上的运行验证（需要调试签名）。
- HarmonyOS 本地单元测试尚未加入（可先等待协议层落地）。
- 白天与自动配色主题已在 v0.2 补齐，见 [themes.md](themes.md)。

## v0.2 — 三端设备端云端只读接入

**目标**：在本人账号与已授权车辆上，用真实云端数据替换 mock，同时保持写操作关闭。

**已完成的第一批（2026-12-16）**

- [x] 共享合成向量：`protocol/vectors/protocol-vectors.json`（eApp 签名、TSP 签名、JWT 过期与无 `exp` 样例）
- [x] Apple：`ExeedSigning`、`TokenTools` 与 `ProtocolCoreTests`
- [x] Android：`ExeedSigning`、`TokenTools`、`ExeedSigningTest`、`TokenToolsTest`；`testDebugUnitTest` 通过
- [x] HarmonyOS：`ExeedSigning`、`TokenTools`；ArkTS 编译与 HAP 构建通过
- [ ] Apple 测试在 macOS / Xcode 上执行
- [ ] HarmonyOS 协议工具运行测试（Hypium 或等价）

**已完成的第二批（2026-12-16）**

- [x] 三端顶部设置入口与“连接与凭据”弹层：粘贴 token、JWT / `exp` / 过期校验、保存状态与清除
- [x] Apple：`KeychainTokenStore`（Keychain generic password）
- [x] Android：`AndroidTokenStore`（Android Keystore AES-256-GCM 加密，密文 + IV 写入私有 SharedPreferences）
- [x] HarmonyOS：`AssetTokenStore`（Asset Store Kit，`DEVICE_FIRST_UNLOCKED`）
- [x] Android：`assembleDebug`、10 项 JUnit 通过；模拟器验证密文落盘、重启后读取、清除；截图加入 README
- [x] HarmonyOS：ArkTS 编译与 debug HAP 构建通过
- [ ] Apple：Keychain 与弹层在 macOS / Xcode 上首次编译、运行验证
- [ ] 三端凭据存储的自动化测试（Android Instrumentation、HarmonyOS Hypium、Apple 模拟器测试）

**已完成的第三批（2026-12-16）**

- [x] 三端协议传输抽象：`ProtocolTransport`、`ProtocolEnvironment`、`ProtocolError` 与可注入配置
- [x] 三端只读客户端：车辆列表、`sdk_token` 换取与过期读取、TSP 车况请求
- [x] 共享请求向量 `protocol/vectors/request-vectors.json` 与合成响应包 `protocol/fixtures/cloud-responses.json`
- [x] Android：读取共享夹具的 JUnit 测试通过（请求构造、签名、响应解析、认证/业务/格式/HTTP 错误）
- [x] HarmonyOS / Apple：实现与测试已加入，HarmonyOS 编译与 HAP 构建通过，Apple 待 macOS 运行
- [ ] 原生 HTTP transport 与三端云端只读 provider、字段映射、UI 数据源切换

**已完成的第四批（2026-12-16）**

- [x] 规范模型改为可空字段，缺失与未确认数据不再用演示值补齐
- [x] 三端 `CloudMapper`：确认字段映射、VIN 不透明 ID、VIN 尾号、时间解析、轮胎告警、坐标有效性
- [x] `protocol/field-mapping.md` 记录已确认字段与待确认原始字段清单
- [x] Android：`CloudMapperTest` 通过
- [x] Apple：`CloudMapperTests` 已加入，待 macOS 运行；HarmonyOS：映射实现通过 ArkTS 编译
- [ ] 原生 HTTP transport、云端 provider 与 UI 数据源切换

**已完成的第五批（2026-12-16）**

- [x] Android：`UrlConnectionProtocolTransport`、`ExeedCloudVehicleProvider`；`sdk_token` 内存缓存、到期前刷新、TSP 认证失败重试一次、非认证错误不重试
- [x] Android：`ProtocolConfigs` 从构建环境变量读取 `BuildConfig`；不提交协议参数
- [x] Apple：`URLSessionProtocolTransport`、`ExeedCloudVehicleProvider`、`ExeedProtocolConfigLoader`；`Info.plist` 占位注入
- [x] HarmonyOS：`HttpProtocolTransport`、`ExeedCloudVehicleProvider`、`ProtocolConfigLoader`；rawfile 配置示例与忽略规则
- [x] Android：Provider 与 transport 测试通过（含本地 HTTP 回环服务器）
- [x] 文档：`docs/configuration.md`
- [ ] Apple / HarmonyOS：本轮新增实现需在 macOS 与 DevEco 运行环境中验证
- [ ] 三端 UI 数据源切换、网络权限与错误/刷新状态

**已完成的第六批（2026-12-16）**

- [x] 三端“连接与凭据”弹层加入“演示数据 / 云端只读”切换；缺少 token 或协议参数时禁用云端选项
- [x] 三端加载态、错误态、重试、打开凭据设置、回退演示数据
- [x] 云端成功态展示映射后的车况并提供手动刷新
- [x] Android 与 HarmonyOS 声明网络权限；默认仍为演示数据
- [x] Android 模拟器验证协议参数缺失态、数据源切换、云端网络错误态与回退演示数据
- [x] Apple UI 数据源切换已随 GitHub Actions macOS XCTest 与 IPA 构建编译通过
- [ ] Apple 与 HarmonyOS 的 UI 数据源切换需在真机/模拟器运行验证
- [x] 默认 60 秒自动刷新与关闭开关（前台运行期间；第九批已按实车反馈移除自动轮询）
- [ ] 后台刷新策略

**已完成的第七批（2026-12-16）**

- [x] 三端共享深色 / 白天 / 自动三套主题令牌；自动模式按本地 06:00–18:00 与 SOC 选择明暗和强调色
- [x] “连接与外观”弹层加入主题选择与自动刷新开关；主题与开关状态持久化（自动刷新开关已在第九批移除）
- [x] Android 主题解析与对比度单元测试：32 项测试通过；模拟器验证自动浅色、深色切换、设置界面、重启持久化与开关状态保存
- [x] Android / HarmonyOS 编译与 HarmonyOS HAP 构建通过
- [x] 文档：[themes.md](themes.md)、截图与配置说明
- [x] Apple 主题与自动刷新已随 XCTest / unsigned IPA 在 GitHub Actions macOS runner 编译通过
- [ ] Apple 主题与自动刷新需在真机/模拟器观察运行表现
- [ ] HarmonyOS 主题需在 DevEco 运行环境验证
- [x] 第九批关闭 60 秒云端轮询，改为首次加载与手动刷新，避免频繁请求唤醒车辆

**已完成的第八批（2026-12-17）**

- [x] 三端将除首页外的控车、充电、报告、钥匙、安防从“路线图 / 计划能力”占位改为只读模块数据页
- [x] 三端页面直接读取当前 `VehicleStatus` / `VehicleSummary`：门锁 / 车窗 / 天窗 / 空调 / 胎压、SOC / 续航 / 充电 / 电池健康、当前快照与能力接入进度、车辆档案、位置与安全状态
- [x] 缺失字段显示“-- / 未知 / 状态未知”；未接入能力使用空状态或接入进度；写操作以门禁说明标注，不添加可点击的假开关
- [x] 三端统一数据源标签与只读说明，新增页内指标卡、详情行、电量进度条、空状态和能力接入卡片
- [x] Android：`assembleDebug`、32 项 `testDebugUnitTest` 通过；模拟器逐页验证，演示数据控车页截图已更新到 README
- [x] HarmonyOS：ArkTS 编译与 debug HAP 构建通过
- [x] Apple：GitHub Actions macOS runner 上的 XCTest 与 unsigned IPA 构建通过（[run 49962492403](https://github.com/bunsl/EXEED-app/actions/runs/49962492403)）
- [x] 文档：README、架构说明、三端 README 与 Android 截图更新

**已完成的第九批（2026-12-17）**

- [x] 将 EXEED-Ha 的 119 个车况字段处理范围扩展到全部 73 个 confirmed 字段：`CloudMapper` 引用 72 个 confirmed 原始键，`vin` 只用于本地标识与尾号展示，46 个未确认字段当时不映射（第十批已改为原始值待确认展示）
- [x] 三端新增 `TelemetryField` 与 `reportedAt` 模型：按 `range`、`drive`、`chargingInput`、`efficiency`、`sinceCharge`、`sinceRefuel`、`energyBreakdown`、`tireBar`、`tireTemp`、`rearSeats` 分组；无数据时仍输出字段并显示未知
- [x] 重新设计模块页：控车增加驾驶摘要、后排座椅、bar 胎压与胎温（保留 kPa 原始胎压）；充电增加原始/CLTC/WLTC 续航口径与充电口/交流输入；报告增加平均能耗、充电后/加油后统计、能量分配、最后上报时间与累计里程
- [x] 按实车反馈移除三端自动刷新开关和 60 秒云端轮询；云端数据只在首次加载、切换数据源或手动刷新时请求，避免频繁请求唤醒车辆
- [x] Android：`assembleDebug`、33 项 `testDebugUnitTest` 通过；模拟器验证扩展页面、真实云端数据、演示数据和手动刷新设置说明
- [x] HarmonyOS：ArkTS 编译与 debug HAP 构建通过
- [x] Apple：GitHub Actions macOS runner 上的 XCTest 与 unsigned IPA 构建通过（[run 49970129152](https://github.com/bunsl/EXEED-app/actions/runs/49970129152)）
- [x] 文档：字段映射、README、架构说明、路线图、三端 README、字段映射与 Android 截图更新

**已完成的第十批（2026-12-17）**

- [x] 三端将剩余 46 个未确认字段以原始文本接入 `TelemetryField`，分组为 `pendingBody`（16）、`pendingCharging`（9）、`pendingEnergy`（14）、`pendingSystem`（5）、`pendingSecurity`（2）；不翻译枚举、不做派生计算
- [x] `VehicleStatus.telemetry` 固定输出 86 个字段（40 个 confirmed 扩展字段 + 46 个待确认字段）；119 个 EXEED-Ha 字段均有只读展示
- [x] 报告页新增 5 个待确认原始值分组，并更新“数据接入进度”为 73 confirmed + 46 待确认；历史行程、驾驶行为评分、智驾仍明确标注缺少数据源
- [x] Android：34 项 `testDebugUnitTest` 通过，模拟器核对接入进度说明与待确认页面；`assembleDebug` 通过
- [x] HarmonyOS：ArkTS 编译与 debug HAP 构建通过
- [x] Apple：GitHub Actions macOS runner 上的 XCTest 与 unsigned IPA 构建通过（[run 49995622325](https://github.com/bunsl/EXEED-app/actions/runs/49995622325)）
- [x] 文档：字段映射、README、架构说明、三端 README 更新

**范围**

- 三端各自实现独立的 EXEED 协议模块与只读云端 provider；不引入后端，不共享运行时代码。
- 实现 eApp 请求签名、TSP / NTSP 状态签名、requestId / nonce / timestamp 生成与设备时钟偏差处理。
- 实现 eApp token 导入流程：设置页粘贴 → 格式校验 → 存入 Keychain / Android Keystore + 私有 SharedPreferences / HarmonyOS Asset Store Kit；错误提示不回显 token。
- 实现 token 生命周期：以 JWT `exp` 计算有效期；换取 `sdk_token`；到期前刷新；按实测需要保活；认证失败提示重新导入。
- 多车支持：服务端 VIN → 本地不透明 `id` 映射；界面只显示必要信息与 VIN 后六位。
- 规范状态映射：覆盖 EXEED-Ha 的 73 个 confirmed 字段；46 个未确认字段仅以原始值在待确认分组展示，缺失值保持为空；明确区分 `systemDatetime`、`time` 与抓取时刻。
- 网络与刷新：不自动轮询；仅首次加载、切换数据源与手动刷新时请求；明确显示 `lastSeenAt`、`reportedAt` 与 `updatedAt`；处理离线、超时、限流、认证失败。
- 三套主题补齐：深色、白天、电量 × 时段自动配色，三端使用相同令牌与规则。
- 隐私与安全：日志脱敏测试；网络抓包中不出现完整 VIN、token、签名、坐标、手机号；不在错误信息中泄漏请求头。
- 构建与 CI：最终确认 Apple 在 macOS runner 上可构建；Android 与协议检查可进入 CI；HarmonyOS 记录 DevEco 版本与本地构建步骤，探索可复现的 CI 环境。

**暂不包含**

- 账号密码或短信登录。参考材料尚未证明星途登录入口闭环，首版只支持导入 eApp token。
- 任何车控写接口。
- 数字钥匙、摄像头、ADAS。

**验收标准**

1. mock 与云端 provider 在三端都通过同一组字段和错误语义的契约测试；合成夹具与三端解码结果一致。
2. 使用合成向量验证 eApp 与 TSP 签名；真实联调测试由环境变量或本地开关显式开启，默认不运行。
3. 在真实账号上能读取车辆列表与一次车况快照；三端界面均显示云端数据源标记与正确的时间。
4. 检查日志、崩溃输出、抓包与错误信息，均不含完整 VIN、eApp token、`sdk_token`、协议密钥或签名。
5. token 过期、无效、上游超时、业务错误、无车辆账号均有可测试的处理路径。
6. 三端默认无写操作入口；只读状态在界面中明确可见。

**主要风险**

- 上游协议或风控变化；把端点、app 级参数与业务逻辑解耦，便于版本化更新。
- eApp token 有效期在参考文档中自相矛盾；只能以 JWT `exp` 和实际响应为准。
- 119 字段中有未确认语义；映射表需要逐项有来源和测试，不猜。
- 真实抓包与日志容易包含隐私数据；测试只用合成样本，不把真实响应提交到仓库。

## v0.3 — 受控写操作

**目标**：仅对经过验证的动作开放车控，并在三端建立不重复下发的回执链路。

**范围**

- 共享动作能力目录语义：动作名、参数 schema、范围、前置条件、车型、验证状态、风险等级。三端原生实现读取同一份契约。
- 三端执行器：同一时刻限制重复提交，记录本地审计事件，按动作和车辆限流。
- 异步命令模型：提交返回 `commandId` 与 `accepted`；轮询或事件通道获取最终状态；保留上游票据 / seq。
- 结果状态：`accepted`、`sent`、`succeeded`、`failed`、`timeout`、`unknown`；永不把“已受理”显示为“已执行”。
- 幂等键；网络中断或超时后只查询原请求，不自动重发。
- 客户端确认交互：解锁、车窗、尾门、空调等动作需要明确确认；失败时正确回退界面。
- 控车页面从功能预览切换为真实控件；未验证动作继续保持禁用或省略。
- 场景编排只在动作可验证后出现；每个子动作有独立结果。

**验收标准**

1. 只有列入“已验证”目录且当前车辆能力允许的动作能够提交；未知动作返回稳定错误类型。
2. 状态机与失败注入测试覆盖受理、成功、失败、超时、未知、重复请求、并发提交。
3. 任何代码路径都不会在网络错误后自动再次下发同一动作。
4. 本地审计可追溯车辆、动作、参数摘要、时间与结果，但不含完整凭据与位置。
5. 每个上线动作都有对应车型的验证记录与已知限制说明；三端行为一致。

**主要风险**

- `chery-cloud-sdk` 的控制语义不能直接证明 EXEED 支持同样动作。
- 参数范围、权限和车辆状态约束不清会导致误操作；先验证再开放。
- 参考材料包含车端拒绝动作的案例，必须把失败回执完整呈现。

## v0.4 — 能量、行程与报告

**目标**：在真实数据存在的前提下丰富“充电”和“报告”。

**范围**

- 充电状态、充电枪、功率、预约与上限的只读展示（若云端实际返回）。
- 如果协议和车型验证通过，再评估充电启停、上限、预约等写操作。
- 接入真实行程 / 能耗数据后生成周报；所有派生指标标注计算口径；生成可分享的本地报告。
- 位置与逆地理编码作为独立数据源，缺失时优雅降级。
- 驾驶报告、智驾介入、数字钥匙分享等模块继续按数据可得性评估，不强行排期。

**验收标准**

- 每个上线字段都能追溯到真实接口字段或明确标注的本地派生计算。
- 无数据时显示空态和原因，不显示模拟曲线或评分。
- 报告可导出为图片或 JSON，导出内容包含数据时间范围与来源。

## v0.5 — 发布加固

**目标**：从演示工程推进到可提交应用商店的三端版本。

- **Apple**：真实开发者团队与签名、App Privacy 清单、TestFlight、Widget / Live Activity 可行性、后台刷新策略。
- **Android**：release 签名、Play 数据安全表单、targetSdk 升级策略、基线配置 / 网络安全配置（如需要）、通知与后台任务。
- **HarmonyOS**：AppGallery Connect 配置、签名证书、隐私声明、后台任务与卡片能力。
- **三端共同**：
  - 正式 bundle id / 应用名 / 图标 / 启动页；
  - 本地化与无障碍检查；
  - 离线只读快照（仅缓存必要的脱敏数据）；
  - 安全测试：日志脱敏、凭据存储、TLS、依赖与许可证清单；
  - 发布说明、语义化版本、回滚与支持文档。

**验收标准**

- 真实账号的 token 只存在系统安全存储；清理数据后无残留。
- 三端都能在断网时展示最近只读快照与数据时间，写操作禁用。
- 三端 release 构建带正式签名并通过各自商店的预检。
- 安全清单与依赖清单可复核。

## 延后与独立立项

| 能力 | 原因 |
| --- | --- |
| BLE / UWB 数字钥匙、临时钥匙分享 | 需要独立的近场认证、钥匙签发与权限回收设计；云端 SDK 参考不包含实现 |
| 千里眼视频流、事件录像 | 独立媒体通道、鉴权、存储与隐私问题 |
| ADAS 介入分析、路线热点 | 依赖额外数据源和地图能力，当前没有真实数据证据 |
| 多租户 / 公开注册 | 不是当前个人车主工具的目标 |
| 自动账号登录（密码 / 短信） | 参考材料尚无已验证的星途登录闭环 |

## 发布前检查清单

- [ ] 三端都能在目标工具链上完成 debug / release 构建并通过测试。
- [ ] 新增字段与接口有契约测试和文档；敏感值未出现在快照、夹具、日志与截图中。
- [ ] 没有未验证的写操作进入可用目录。
- [ ] 第三方代码 / 资产有来源与许可证记录，许可证兼容性已复核。
- [ ] 数据源标识、数据时间和只读状态在界面上清晰可见。
- [ ] 新依赖的许可证与安全公告已检查。
