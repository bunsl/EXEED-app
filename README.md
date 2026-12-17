# 星途智控 · EXEED Control

[![Release](https://github.com/bunsl/EXEED-app/actions/workflows/release.yml/badge.svg)](https://github.com/bunsl/EXEED-app/actions/workflows/release.yml)

面向 EXEED 车主的 **Apple / Android / HarmonyOS 原生三端**。本项目不做网页版、PWA、WebView 外壳或后端服务：三端各自使用原生语言、原生界面和系统安全存储，共享一份语言无关的协议契约与合成测试数据。

当前处于 **v0.2 开发中**：v0.1 的三端原生骨架、首页、六个一级导航、演示数据链路和模块预览页已完成；v0.2 已加入三端协议核心、本机凭据导入与系统安全存储、原生网络 Provider、只读数据源切换，以及深色 / 白天 / 自动三套主题。当前 main 还将控车、充电、报告、钥匙、安防从计划占位补成只读模块数据页，并接入 EXEED-Ha 全部 119 个车况字段（73 confirmed + 46 待确认原始值）；云端刷新已改为首次加载与手动刷新，避免频繁请求唤醒车辆。默认展示演示数据；配置协议参数并导入 eApp token 后可切换到云端只读模式，车控写操作保持关闭。

> 非官方项目，与奇瑞、星途、雄狮无隶属关系。仅用于本人车辆或已获授权的账号。

| Android · 首页（演示数据） | Android · 控车只读数据页 | Android · 外观与数据源（v0.2） | Android · 自动主题白天（v0.2） |
| --- | --- | --- | --- |
| <img src="docs/images/android-home-v0.1.webp" width="260" alt="Android 模拟器截图：深色首页、车辆线稿、续航与状态摘要" /> | <img src="docs/images/android-control-readonly-v0.2.webp" width="260" alt="Android 模拟器截图：控车只读数据页，展示驾驶摘要、门锁、车窗、后备箱与车门状态" /> | <img src="docs/images/android-credentials-v0.2.webp" width="260" alt="Android 模拟器截图：连接与外观弹层，显示数据源、外观与数据刷新说明" /> | <img src="docs/images/android-light-v0.2.webp" width="260" alt="Android 模拟器截图：自动模式在白天渲染浅色主题首页" /> |

以上是 Android 模拟器实拍；Apple 与 HarmonyOS 的视觉和交互按同一套设计语言实现，当前环境没有生成它们的截图。

## 为什么采用“一套协议契约 + 三端原生”

- 参考 SDK `chery-cloud-sdk` 本身就提供 Swift、Kotlin、ArkTS 三端实现，与本项目目标平台一一对应。
- token 存储、安全区、状态栏、系统图标、后台刷新以及未来可能涉及的 BLE / UWB 能力，都依赖各平台原生 API。
- 不押注跨平台框架在 HarmonyOS NEXT 上的适配层；三端分别实现，代价是界面与测试需要维护三份。
- 不做后端意味着协议请求从设备直接发出，app 级协议参数会随客户端分发；用户 token 则只保存在系统安全存储中。这是与参考原生 SDK 相同的取舍，详见 [架构文档](docs/architecture.md)。

## 参考仓库结论

详细分析见 [reference-analysis.md](docs/reference-analysis.md)。

| 仓库 | 价值 | 本项目采用 | 边界 |
| --- | --- | --- | --- |
| [chery-cloud-sdk](https://github.com/q10283245/chery-cloud-sdk) | 非官方奇瑞云端协议 SDK（MIT），含 Swift / Kotlin / ArkTS 原生 SDK、协议目录、回执语义与离线向量 | 作为三端 SDK 分层与车控回执的范本：provider 边界、能力目录、`accepted` 不等于成功、结果不确定时不自动重发 | README 与 Python 部分当前不含 EXEED / 星途 eApp 适配；BLE 钥匙不在其公开范围；不直接当作 EXEED 云端实现 |
| [EXEED-Ha](https://github.com/hxxbcv/EXEED-Ha) | Home Assistant 只读集成，验证了 eApp + NTSP/TSP 车况链路、119 个车况字段与 token 刷新 | 作为 v0.2 三端云端只读适配器的协议参考：eApp / TSP 签名、`sdk_token` 换取、缓存快照与时间语义、未确认枚举保留 | 只读，无车控；首次认证依赖手动导入 eApp token；仅验证过有限车型；PolyForm Noncommercial 许可证，不复制源码 |
| [exeed_app](https://github.com/yingpwu/exeed_app) | 单文件 HTML 原型，含六个模块、49 路径 / 55 操作 / 22 schema 的设计稿 | 作为界面与功能信息架构参考：深色科技感、430px 手机节奏、线稿车辆、底部六栏、三套主题、清晰标注功能阶段 | 数据、控车、摄像头与报告都是模拟；接口文档不是车厂 API；仓库未声明许可证，不复制 HTML、CSS、脚本或图片 |

由此确定三条规则：

1. **只做原生 App**：v0.1 起不包含任何 Web 前端、PWA、WebView 或 BFF 代码。
2. **先只读、再写操作**：v0.2 做设备端云端只读 provider；v0.3 才逐动作开放写操作。
3. **原型不等于协议**：数字钥匙、摄像头、ADAS 报告等继续留在路线图，不用演示数据伪装成已实现。

## 平台现状

| 平台 | 技术栈 | v0.1 内容 | 本地验证 |
| --- | --- | --- | --- |
| Apple | Swift 5 语言模式、SwiftUI、iOS 17+、XcodeGen | SwiftUI 应用外壳 + `ExeedCore` framework + XCTest；同一套首页与只读模块页 | GitHub Actions macOS runner 执行 XcodeGen、模拟器 XCTest 与 unsigned IPA 构建；Windows 本地未直接运行 Xcode |
| Android | Kotlin 2.0.21、Jetpack Compose（BOM 2024.12.01）、AGP 8.7.2、minSdk 26、compileSdk / targetSdk 35 | 单 Activity、六个底部 Tab、Compose 首页、五个只读模块数据页、Provider 与单元测试 | `assembleDebug` 与 `testDebugUnitTest` 通过；模拟器验证首页、只读模块页、凭据存储、数据源切换与云端错误态 |
| HarmonyOS | ArkTS、ArkUI、HarmonyOS 6.0.1（API 21）、DevEco Studio 6.0.1、Hvigor 6.21.1 | 单 Ability、ArkUI 首页、六个底部 Tab、`SymbolGlyph` 系统图标、五个只读模块数据页与 Provider | `assembleHap` debug 构建通过，生成未签名 HAP；未执行真机 / 模拟器运行 |

三端共同点：

- 首页展示相同的合成数据：星途 ET5、综合续航 1,180 km、SOC 68%、已上锁 / 车窗全关 / 后备箱已关等。
- 六个一级导航：首页、控车、充电、报告、钥匙、安防；后五个页面展示当前只读模型中的真实字段、缺失/空状态和接入进度，写操作入口保持关闭，不存在可点击的假车控。
- Android 与 HarmonyOS 已声明网络权限；只有在用户配置协议参数、导入 token 并选择“云端只读”后才会发起请求，默认仍为演示数据。仓库不包含真实账号、VIN、位置、token 或协议参数，用户导入的 token 只保存在系统安全存储。
- 包标识暂用 `com.example.exeed`；正式签名与发布前需要替换。
- 三套主题：深色、白天与自动。自动模式在本地时间 06:00–18:00 使用浅色，其余时间使用深色；强调色按电量在青、蓝、琥珀之间切换。配色规则与实测对比度见 [themes.md](docs/themes.md)。

**v0.2.0：** 三端已加入协议核心（eApp / TSP 签名、token 规范化与 JWT `exp` 读取）、只读请求/响应客户端（车辆列表、`sdk_token` 换取、车况请求）、本机凭据导入、字段映射、原生 HTTP transport 与只读云端 Provider，以及“演示数据 / 云端只读”数据源切换、加载/错误状态、手动刷新、默认开启且可关闭的 60 秒自动刷新和三套主题。协议参数通过构建环境注入，见 [configuration.md](docs/configuration.md)。Android 32 项单元测试通过，模拟器验证了数据源切换、云端错误态、主题切换/持久化与刷新开关；Apple 在 GitHub Actions 的 macOS runner 上完成 XCTest 与 unsigned IPA 构建；HarmonyOS 仍为本地 ArkTS 编译与 HAP 构建，未上真机/模拟器。剩余主要是真实账号联调、Android/HarmonyOS 运行态补充验证。**发布后已按实车反馈移除自动轮询，避免频繁刷新唤醒车辆。**

v0.2.0 发布后，当前 main 已将三端除首页外的五个 Tab 从“路线图占位”改为只读模块数据页：

- **控车**：驾驶摘要（总里程、挡位、车速、高压系统状态、电量提醒）、门锁、车窗、后备箱、天窗、四门/前机舱、空调、前排与后排座椅、方向盘加热；轮胎区同时展示 bar 原字段、胎温、kPa 原始胎压和告警；
- **充电**：SOC 进度、纯电/综合续航、油量、电池温度、燃油原始续航与 CLTC/WLTC 续航口径、充电口状态、交流充电电流/电压与慢充功率、充电枪、充电功率、上限、本次充电、预计剩余、预约、SOH、循环次数与 12V 电压；
- **报告**：当前快照体检、数据来源与车辆数据时间/最后上报时间、累计里程、平均电耗/油耗、充电后与加油后统计、能量分配、能力接入进度、历史报告空状态，以及 46 个待确认字段的原始值分组；
- **钥匙**：门锁/在线/更新时间、VIN 后六位、车辆档案与数字钥匙未接入说明；
- **安防**：位置坐标/停车场/更新时间、车辆数据时间与最后上报时间、哨兵、电子围栏、告警、在线状态与告警时间线空状态。

三端采用同一套只读优先级：缺失字段显示 `--` / “未知 / 状态未知”，未接入能力显示空状态或接入进度；写操作继续以页内门禁说明标注，不出现可点击的假开关。页面数据全部来自当前 `VehicleStatus` / `VehicleSummary`，未新增云端写请求。

数据接入范围：EXEED-Ha 的 119 个车况字段全部有只读展示。其中 73 个 confirmed 字段进入语义映射（72 个原始键；`vin` 仅用于本地标识和尾号展示），46 个未确认字段以原始文本进入 `VehicleStatus.telemetry` 的 `pending*` 分组，并在报告页标注“语义与单位待确认”，不用于状态判断或派生计算。`VehicleStatus.telemetry` 固定输出 86 个字段（40 个已确认扩展字段 + 46 个待确认字段），`reportedAt` 单独对应原始 `time` 字段；字段口径见 [field-mapping.md](protocol/field-mapping.md)。

刷新策略：为避免车辆被频繁唤醒，三端已移除 60 秒自动轮询和自动刷新开关。云端车况只在应用首次加载、切换数据源或用户手动点击刷新时请求；切换页面、主题计时器、后台停留都不会触发车辆数据请求。应用级 `sdk_token` 只做内存缓存和到期前刷新，不构成车况轮询。

验证记录：Android 通过 `assembleDebug`、34 项单元测试和模拟器逐页检查；119 个字段接入（73 confirmed + 46 待确认原始值）通过 GitHub Actions [workflow run 49995622325](https://github.com/bunsl/EXEED-app/actions/runs/49995622325) 的 Android 构建与 Apple 模拟器 XCTest / unsigned IPA 构建；HarmonyOS 通过本地 ArkTS 编译与 debug HAP 打包。

## GitHub Actions 发布

`.github/workflows/release.yml` 在推送到 `main` 时构建验证 Android 与 Apple，在推送 `v*` 标签时发布 GitHub Release。Android 提供 debug APK 与 release APK（配置签名 Secrets 后生成签名包，否则为 unsigned）；Apple 在 macOS runner 上运行 XCTest 并生成 unsigned IPA。HarmonyOS HAP 暂不包含在 GitHub 自动构建中，原因、所需 Secrets 与手动触发方式见 [release.md](docs/release.md)。最近一次 119 字段接入验证见 workflow run 49995622325；完整产物见对应 Release。

当前已发布 [EXEED v0.2.0](https://github.com/bunsl/EXEED-app/releases/tag/v0.2.0)：包含 Android debug APK、unsigned release APK、iOS unsigned IPA 与校验和文件。

## 架构

```mermaid
flowchart TB
  subgraph Apple["Apple · SwiftUI / Swift"]
    AUI["视图与导航"] --> ACore["ExeedCore: 模型 + Provider"]
    ACore -. "v0.2" .-> ACloud["EXEED 云端只读客户端"]
    ACloud -.-> AStore["Keychain"]
  end

  subgraph Android["Android · Kotlin / Compose"]
    DUI["视图与导航"] --> DCore["model + VehicleProvider"]
    DCore -. "v0.2" .-> DCloud["EXEED 云端只读客户端"]
    DCloud -.-> DStore["Android Keystore (AES-GCM)"]
  end

  subgraph Harmony["HarmonyOS · ArkTS / ArkUI"]
    HUI["视图与导航"] --> HCore["model + VehicleProvider"]
    HCore -. "v0.2" .-> HCloud["EXEED 云端只读客户端"]
    HCloud -.-> HStore["Asset Store Kit"]
  end

  Contract["protocol/ 共享契约与合成夹具"] -.-> ACore
  Contract -.-> DCore
  Contract -.-> HCore

  ACloud -.-> EApp["eApp 网关"]
  ACloud -.-> TSP["NTSP / TSP"]
  DCloud -.-> EApp
  DCloud -.-> TSP
  HCloud -.-> EApp
  HCloud -.-> TSP
```

每端都保持 UI → 领域模型 / Provider 的单向依赖：

- **UI 层**（SwiftUI / Compose / ArkUI）只读取规范模型和调用 `VehicleProvider`。
- **Provider 层**定义车辆列表与状态读取契约；v0.1 只有 `MockVehicleProvider`。
- **协议适配层**在 v0.2 加入，负责 eApp / TSP 签名、token 刷新、字段归一化；它不依赖 UI。
- **共享契约**放在 `protocol/`，约束三端字段命名、时间与隐私语义，不共享运行时代码。

完整设计见 [architecture.md](docs/architecture.md)。

## 目录结构

```text
.
├─ apps/
│  ├─ apple/                  XcodeGen 配置、SwiftUI 应用、ExeedCore、XCTest
│  ├─ android/                Gradle 工程、Compose 应用、Provider、JUnit 测试
│  └─ harmony/                DevEco 工程、ArkTS 页面、Provider、资源
├─ protocol/                  共享只读契约与合成夹具
├─ design/                    自有车辆线稿、应用图标源文件与导出 PNG
├─ docs/                      参考分析、架构、路线图、Android 实拍
└─ .editorconfig / .gitignore
```

## 快速开始

### Android

要求 JDK 17、Android SDK 35，`ANDROID_HOME` 指向 SDK。

```powershell
cd apps/android
.\gradlew.bat :app:assembleDebug :app:testDebugUnitTest
```

APK：`apps/android/app/build/outputs/apk/debug/app-debug.apk`。也可以直接用 Android Studio 打开 `apps/android`。

### HarmonyOS

用 DevEco Studio 6.0.1 打开 `apps/harmony`，等待同步完成后选择 `entry` 运行。

命令行构建需要 JDK 17 的 `bin` 在 `PATH` 中（否则打包阶段会报 `spawn java ENOENT`），并设置 HarmonyOS SDK 路径：

```powershell
cd apps/harmony
$env:DEVECO_SDK_HOME = '<DevEco Studio 安装目录>\sdk'
$env:NODE_HOME = '<DevEco Studio 安装目录>\tools\node'
$env:Path = "$env:JAVA_HOME\bin;$env:Path"

& '<DevEco Studio 安装目录>\tools\hvigor\bin\hvigorw.bat' assembleHap `
  --mode module -p module=entry -p product=default -p buildMode=debug --no-daemon
```

未签名 HAP：`apps/harmony/entry/build/default/outputs/default/entry-default-unsigned.hap`。真机运行前在 DevEco Studio 中配置调试签名。

### Apple

需要 macOS 14+、Xcode 16+、[XcodeGen](https://github.com/yonaskolb/XcodeGen)（`brew install xcodegen`）。

```bash
cd apps/apple
xcodegen generate
open ExeedApp.xcodeproj
```

命令行构建与测试：

```bash
xcodebuild -project ExeedApp.xcodeproj -scheme ExeedApp \
  -destination 'platform=iOS Simulator,name=iPhone 16' build

xcodebuild -project ExeedApp.xcodeproj -scheme ExeedApp \
  -destination 'platform=iOS Simulator,name=iPhone 16' test
```

`.xcodeproj` 由 `project.yml` 生成，不提交到仓库。模拟器名称以本机 Xcode 可用设备为准。

## 路线图

完整验收标准与风险见 [roadmap.md](docs/roadmap.md)。

| 版本 | 目标 | 关键门槛 |
| --- | --- | --- |
| **v0.1** 已提交 | 三端原生骨架与演示数据 | 六页导航、统一视觉、三套 Provider、Android / HarmonyOS 构建、Android 模拟器截图、Apple 工程配置 |
| **v0.2** 进行中 | 三端设备端云端只读接入 | 独立实现 eApp / NTSP 签名；手动导入 eApp token 并保存在 Keychain / Android Keystore / HarmonyOS Asset Store Kit；统一字段映射（73 个 confirmed 语义映射 + 46 个待确认原始值）；三套主题补齐；云端首次加载与手动刷新（不自动轮询，避免唤醒车辆）；控车 / 充电 / 报告 / 钥匙 / 安防五个只读模块页 |
| **v0.3** | 受控写操作 | 动作能力目录、车型校验、异步回执、幂等键、结果未知状态、审计；未验证动作保持关闭；三端行为一致 |
| **v0.4** | 能量、行程与报告 | 只使用云端真实返回的数据；没有接口的模块继续留空并注明依赖 |
| **v0.5** | 发布加固 | App Store / Google Play / AppGallery 签名与隐私清单、后台刷新、离线只读快照、Deep Link、可选的桌面 Widget；发布说明与回滚流程 |

**延后或独立立项**：BLE / UWB 数字钥匙、千里眼视频流、ADAS 介入分析、多租户账号、未确认的 eApp 短信或密码登录。

## 安全与隐私约定

- 用户 token 只进入系统安全存储：Apple Keychain、Android Keystore（AES-GCM 加密后写入私有 SharedPreferences）、HarmonyOS Asset Store Kit；不写日志、不写入代码仓库。
- 完整 VIN、精确位置、手机号、协议签名与上游原始响应不进入日志或错误上报；界面默认只显示 VIN 后六位或完全不展示。
- app 级协议参数随客户端分发，按公开参考 SDK 的同类做法处理为可被逆向量取的配置，不作为用户凭据；仓库只放占位值与合成测试向量。
- 只读先行；写操作逐项验证，失败或超时保留原请求标识，不自动重试。演示数据与真实数据在界面和模型中都要可区分。
- 不提交真实抓包、账号信息、车辆位置和第三方受限源码。

## 共享资产与文档

- [共享协议契约](protocol/README.md) 与 [合成车辆状态](protocol/fixtures/demo-status.json)
- [参考仓库分析](docs/reference-analysis.md)
- [架构与边界](docs/architecture.md)
- [协议参数注入](docs/configuration.md)
- [里程碑路线图](docs/roadmap.md)
- 设计源文件：[车辆线稿（深色）](design/car-sketch-dark.svg)、[车辆线稿（浅色）](design/car-sketch-light.svg)、[应用图标](design/app-icon.svg)

## 许可

除另有说明外，本仓库中由作者编写的 Swift、Kotlin、ArkTS 源码、资源与文档采用 **PolyForm Noncommercial License 1.0.0**（SPDX：`PolyForm-Noncommercial-1.0.0`）。

- 许可证全文：[LICENSE](LICENSE)
- 官方文本与说明：<https://polyformproject.org/licenses/noncommercial/1.0.0>
- 本许可证仅授予非商业用途的版权与专利许可；商业使用不在授权范围内，需另行取得版权方许可。
- 第三方依赖与参考项目仍遵循各自许可证：`chery-cloud-sdk` 为 MIT，`EXEED-Ha` 为 PolyForm Noncommercial 1.0.0，`exeed_app` 未声明许可证。本仓库的 Swift、Kotlin、ArkTS、资源与文档为独立实现，不复制上述参考项目的源码；后续若引入第三方代码，需要在对应变更中写明来源、版本与许可证影响。
