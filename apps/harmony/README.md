# EXEED Control · HarmonyOS

ArkTS + ArkUI client for HarmonyOS NEXT / HarmonyOS 6.

## 当前状态

- v0.1 初始化：单 Ability、深色 UI、六个底部 Tab、首页演示数据与 5 个后续模块预览页。
- v0.1 阶段数据来自 `MockVehicleProvider` / 合成常量；v0.2 起声明网络权限并通过云端只读 Provider 请求车况。
- 使用系统符号（`SymbolGlyph`）和自有车辆线稿资源，无第三方 UI 依赖。
- v0.2 第一批：`protocol/ExeedSigning.ets` 与 `protocol/TokenTools.ets` 实现 eApp / TSP 签名、token 规范化与 JWT 过期读取；当前通过 ArkTS 编译验证，运行测试待补。
- v0.2 第二批：设置入口与“连接与凭据”弹层；token 写入 Asset Store Kit，支持清除与本机读取。
- v0.2 第三批：`ExeedCloudClient` 与可注入 transport / environment 的只读协议客户端；当前通过 ArkTS 编译验证，尚未接入真实网络与 UI。
- v0.2 第四批：`data/CloudMapper.ets` 将确认字段映射到可空规范模型；当前通过 ArkTS 编译验证。
- v0.2 第五批：`HttpProtocolTransport`、`ExeedCloudVehicleProvider`、`ProtocolConfigLoader`；协议参数从被忽略的 rawfile 文件读取，示例见 `resources/rawfile/protocol_config.example.json`。
- v0.2 第六批：数据源切换、加载/错误/重试/回退演示与手动刷新；`module.json5` 声明 `ohos.permission.INTERNET`。
- v0.2 第七批：`AppStorage('themePalette')` 三套主题、外观与自动刷新设置（第九批已移除自动轮询）；每分钟主题检查。
- v0.2 第八批：控车、充电、报告、钥匙、安防改为只读模块数据页；使用 `VehicleStatus` / `VehicleSummary` 展示真实字段、未知值、接入进度和写操作门禁；ArkTS 编译与 debug HAP 构建通过。
- v0.2 第九批：按 EXEED-Ha confirmed 字段扩展到 73 个字段；新增 `TelemetryField` / `reportedAt` 模型与映射，控车增加驾驶摘要、后排座椅、bar 胎压与胎温，充电增加续航口径与交流输入，报告增加平均能耗、补能后统计与能量分配；ArkTS 编译与 debug HAP 构建通过。
- v0.2 第十批：剩余 46 个未确认字段以 `pending*` 分组接入为原始值，报告页增加 5 个待确认分组并将“数据接入进度”更新为 73 confirmed + 46 待确认；119 个字段均有只读展示，ArkTS 编译与 debug HAP 构建通过。

## 工具链

- DevEco Studio 6.0.1（本机版本）或兼容的 HarmonyOS Command Line Tools
- HarmonyOS SDK API 21（HarmonyOS 6.0.1）
- Hvigor 6.21.x，`modelVersion` 6.0.1
- `compatibleSdkVersion` / `targetSdkVersion`: `6.0.1(21)`

## 构建

用 DevEco Studio 打开 `apps/harmony`，等待同步完成，选择 `entry` 模块后运行到模拟器或真机。

命令行构建（需要 `DEVECO_SDK_HOME` 指向 HarmonyOS SDK，`JAVA_HOME` 指向 JDK 17+，并将 JDK 的 `bin` 加入 `PATH`）：

```powershell
cd apps/harmony
$env:DEVECO_SDK_HOME = '<DevEco Studio 安装目录>\sdk'
$env:NODE_HOME = '<DevEco Studio 安装目录>\tools\node'
$env:Path = "$env:JAVA_HOME\bin;$env:Path"

& '<DevEco Studio 安装目录>\tools\hvigor\bin\hvigorw.bat' assembleHap `
  --mode module -p module=entry -p product=default -p buildMode=debug --no-daemon
```

输出位于 `entry/build/default/outputs/default/entry-default-unsigned.hap`。打包阶段需要 `java` 命令在 `PATH` 中，否则会出现 `spawn java ENOENT`。

真机运行需要自行配置调试签名；仓库不包含签名证书。

## 目录

```text
apps/harmony/
├─ AppScope/                    应用级名称、图标与配置
├─ entry/src/main/ets/
│  ├─ data/                     Provider 接口、Mock 数据、功能页文案
│  ├─ model/                    车辆摘要与状态模型
│  ├─ pages/Index.ets           一级入口、顶部栏与底部导航
│  ├─ protocol/                 请求签名与 token 工具（v0.2 进行中）
│  ├─ security/                 Asset Store Kit 封装的本机 token 存储
│  ├─ theme/                    颜色令牌
│  ├─ util/                     时间与数字格式化
│  ├─ views/                    HomeView、FeatureView、SessionSheetView
│  └─ entryability/             EntryAbility
├─ entry/src/main/resources/    字符串、颜色、页面表、图标与线稿
├─ build-profile.json5
├─ oh-package.json5
└─ hvigor/hvigor-config.json5
```

## 下一步

1. 在 DevEco 模拟器 / 真机上补齐调试签名，验证安全存储、网络、数据源切换、主题快照刷新与手动刷新行为。
2. 接入日志脱敏与真实账号（opt-in）联调；为协议与映射补充 Hypium 或等价单元测试。
3. 评估 Widget 等系统能力；三套主题与 [docs/themes.md](../../docs/themes.md) 规则保持一致。

协议参数配置步骤见 [docs/configuration.md](../../docs/configuration.md)。
