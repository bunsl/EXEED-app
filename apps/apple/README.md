# EXEED Control · Apple

SwiftUI client for iPhone and iPad, iOS 17+.

## 当前状态

- v0.1 初始化：SwiftUI 外壳、六个底部 Tab、深色首页、演示数据与 5 个后续模块预览页。
- `ExeedCore` framework 提供领域模型、Provider 协议、`MockVehicleProvider` 与格式化函数。
- v0.2 第一批：`ExeedCore/Protocol/` 提供 eApp / TSP 签名与 token 元数据工具，`ProtocolCoreTests` 使用共享合成向量。
- v0.2 第二批：`ExeedCore/Security/TokenStore.swift` 中的 `KeychainTokenStore` 与 SwiftUI “连接与凭据”弹层，token 写入 Keychain。
- v0.2 第三批：`ExeedCloudClient` 与协议传输/环境抽象；使用共享请求向量与响应夹具的测试已在 GitHub Actions macOS XCTest 通过。
- v0.2 第四批：`ExeedCore/Data/CloudMapper.swift` 与 `CloudMapperTests`；规范模型改为可空字段，未确认字段当时保持为空（第十批起以原始值待确认展示）。
- v0.2 第五批：`URLSessionProtocolTransport`、`ExeedCloudVehicleProvider`、`ExeedProtocolConfigLoader`；协议参数由 build settings 写入 `Info.plist`，缺失时禁用云端模式。
- v0.2 第六批：SwiftUI 数据源切换、加载/错误/重试/回退演示与手动刷新；`CloudStateView` 与凭据弹层的数据源卡片。
- v0.2 第七批：`ThemeState.shared` 三套主题、`@Observable` 令牌、自动刷新开关（第九批已移除）；移除 Info.plist 强制 Dark，由主题驱动 `preferredColorScheme`。
- v0.2 第八批：控车、充电、报告、钥匙、安防从计划占位改为只读模块数据页；使用 `VehicleStatus` / `VehicleSummary` 展示真实字段、未知值、接入进度和写操作门禁；在 GitHub Actions macOS runner 上完成模拟器 XCTest 与 unsigned IPA 构建（[run 49962492403](https://github.com/bunsl/EXEED-app/actions/runs/49962492403)）。
- v0.2 第九批：按 EXEED-Ha confirmed 字段扩展到 73 个字段；新增 `TelemetryField` / `reportedAt` 模型与映射，控车、充电、报告页面展示驾驶、续航、能耗、胎温与后排座椅等扩展字段；同时移除自动刷新开关与 60 秒轮询，改为首次加载与手动刷新；GitHub Actions macOS 构建测试通过（[run 49970129152](https://github.com/bunsl/EXEED-app/actions/runs/49970129152)）。
- v0.2 第十批：剩余 46 个未确认字段以 `pending*` 分组接入为原始值，报告页增加 5 个待确认分组并将“数据接入进度”更新为 73 confirmed + 46 待确认；119 个字段均有只读展示；GitHub Actions macOS 构建测试通过（[run 49995622325](https://github.com/bunsl/EXEED-app/actions/runs/49995622325)）。
- 真实云端请求仅在注入协议参数并导入 token 后、由用户选择“云端只读”时发起；仓库不包含真实凭据。bundle id 使用 `com.example.exeed` 占位，正式签名前替换为自有标识。

## 工具链

- macOS 14+、Xcode 16+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)：`brew install xcodegen`
- iOS 17.0 deployment target（项目未包含签名证书或团队配置）

## 生成工程与构建

`project.yml` 是工程配置的单一来源，`.xcodeproj` 不提交。

```bash
cd apps/apple
xcodegen generate
xcodebuild -project ExeedApp.xcodeproj \
  -scheme ExeedApp \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  build
```

运行单元测试：

```bash
xcodebuild -project ExeedApp.xcodeproj \
  -scheme ExeedApp \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  test
```

也可以 `open ExeedApp.xcodeproj` 后在 Xcode 中运行。若模拟器名称不同，先在 Xcode 的 Devices and Simulators 中查看可用名称。

## 目录

```text
apps/apple/
├─ project.yml                XcodeGen 工程配置
├─ ExeedApp/                  SwiftUI 应用目标
│  ├─ Resources/Assets.xcassets
│  ├─ Info.plist
│  ├─ RootView.swift
│  ├─ Theme.swift
│  ├─ Components.swift
│  ├─ HomeView.swift
│  ├─ FeatureView.swift
│  └─ SessionSheet.swift
├─ ExeedCore/                 可复用核心 framework
│  ├─ Models/Vehicle.swift
│  ├─ Data/VehicleProvider.swift
│  ├─ Data/MockVehicleProvider.swift
│  ├─ Protocol/ExeedSigning.swift
│  ├─ Protocol/TokenTools.swift
│  ├─ Security/TokenStore.swift
│  └─ Util/VehicleFormatting.swift
└─ ExeedCoreTests/            XCTest 单元测试
```

## 下一步

1. GitHub Actions 的 macOS runner 已跑通 `xcodegen`、模拟器 XCTest 与 unsigned archive；下一步在真机/模拟器上验证 Keychain、凭据弹层、主题观察、数据源切换、手动刷新与网络错误态。
2. 接入日志脱敏并完成真实账号（opt-in）联调；确认 `@Observable ThemeState` 的跨视图刷新和 `.preferredColorScheme` 切换。
3. 评估 Widget 等系统能力；三套主题与 [docs/themes.md](../../docs/themes.md) 规则保持一致。

协议参数配置步骤见 [docs/configuration.md](../../docs/configuration.md)。
