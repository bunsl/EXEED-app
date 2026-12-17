# EXEED Control · Android

Kotlin + Jetpack Compose client for Android 8.0+ (API 26+).

## 当前状态

- v0.1 初始化：单 Activity、深色界面、六个底部 Tab、首页演示数据和 5 个后续模块预览页。
- v0.1 阶段数据来自本地 `MockVehicleProvider`；v0.2 起可注入协议参数并通过云端只读 Provider 请求车况，网络权限只用于只读数据。
- 领域模型、Provider 接口和格式化函数已按 `../../protocol/` 的字段命名预留。
- v0.2 第一批：`protocol/ExeedSigning.kt` 与 `protocol/TokenTools.kt` 实现 eApp / TSP 签名、token 规范化与 JWT 过期读取，使用共享合成向量测试。
- v0.2 第二批：顶部设置入口打开“连接与凭据”弹层；token 经 Keystore AES-256-GCM 加密后存入私有 SharedPreferences，支持重启读取和清除。
- v0.2 第三批：`ExeedCloudClient` 与可注入 transport / environment 的只读协议客户端；车辆列表、`sdk_token` 换取与 TSP 车况请求由共享合成夹具测试，尚未接入真实网络与 UI。
- v0.2 第四批：`data/CloudMapper.kt` 把确认字段映射到可空规范模型；未确认字段（车窗、充电枪、哨兵等）当时保持为空，VIN 使用不可逆标识与尾号（第十批起以原始值待确认展示）。
- v0.2 第五批：`UrlConnectionProtocolTransport`、`ExeedCloudVehicleProvider` 与 `ProtocolConfigs`；协议参数由环境变量写入 `BuildConfig`，Provider 负责 `sdk_token` 缓存/刷新和认证失败重试一次。
- v0.2 第六批：数据源切换到“云端只读”，加入加载/错误/重试/回退演示与手动刷新；Manifest 声明 `INTERNET`，仍仅在配置与 token 齐全且用户选择云端后请求网络。
- v0.2 第七批：深色 / 白天 / 自动三套主题、系统栏明暗同步、外观设置；云端模式前台每 60 秒自动刷新，可关闭（第九批已移除自动轮询）；主题解析与对比度单元测试共 5 项。
- v0.2 第八批：控车、充电、报告、钥匙、安防从计划占位改为只读模块数据页；使用 `VehicleStatus` / `VehicleSummary` 展示真实字段、未知值、数据接入进度和写操作门禁；`assembleDebug`、`testDebugUnitTest` 及模拟器逐页验证通过。
- v0.2 第九批：按 EXEED-Ha confirmed 字段扩展到 73 个字段；新增 `TelemetryField` / `reportedAt` 模型与映射，控车增加驾驶摘要、后排座椅、bar 胎压与胎温，充电增加续航口径与交流输入，报告增加平均能耗、补能后统计与能量分配；同时移除自动刷新开关与 60 秒轮询，改为首次加载与手动刷新；33 项单元测试通过，模拟器验证扩展页面和真实云端数据。
- v0.2 第十批：剩余 46 个未确认字段以 `pending*` 分组接入为原始值，报告页增加 5 个待确认分组并将“数据接入进度”更新为 73 confirmed + 46 待确认；119 个字段均有只读展示，34 项单元测试通过。

## 工具链

- JDK 17
- Android SDK 35（`ANDROID_HOME` 指向 SDK）
- Gradle 8.9 wrapper
- Android Gradle Plugin 8.7.2
- Kotlin 2.0.21，Compose BOM 2024.12.01

## 构建与测试

```powershell
# 在 apps/android 目录
.\gradlew.bat :app:assembleDebug
.\gradlew.bat :app:testDebugUnitTest
```

APK 输出：`app/build/outputs/apk/debug/app-debug.apk`。

## 目录

```text
app/src/main/java/com/example/exeed/
├─ data/          VehicleProvider 接口与 MockVehicleProvider
├─ model/         车辆摘要与状态模型
├─ protocol/       请求签名与 token 工具（v0.2 进行中）
├─ security/       Android Keystore 封装的本机 token 存储
├─ ui/             Compose 页面、组件与主题
├─ ui/theme/       颜色令牌与 MaterialTheme
├─ util/           时间、数字、胎压格式化
└─ MainActivity.kt
```

## 下一步

1. 补 Instrumentation 测试覆盖安全存储、数据源切换、主题与手动刷新；确认页面切换和主题计时器不会触发云端请求。
2. 接入日志脱敏与真实 `lastSeenAt` / `reportedAt` / `updatedAt` 新鲜度核验，确认认证失败后的重试不会泄漏凭据。
3. v0.2 后续评估 Widget 等系统能力；三套主题与 [docs/themes.md](../../docs/themes.md) 规则保持一致。

协议参数配置步骤见 [docs/configuration.md](../../docs/configuration.md)。
