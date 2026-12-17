# 协议参数注入

v0.2 需要 app 级协议参数（eApp / TSP 的 appId 与 secret）才能访问云端。这些参数不是用户账号凭据，但也不应出现在仓库、日志或 Issue 中。三端都把空配置视为“云端模式未启用”，此时应用只展示演示数据。

用户自己的 eApp token 仍在应用内的“连接与凭据”弹层导入，写入各平台系统安全存储；不要把 token 放进构建配置。

## Android

在构建环境中提供 Gradle 可读取的环境变量，然后重新构建：

```powershell
$env:EXEED_EAPP_APP_ID = '<app-id>'
$env:EXEED_EAPP_SECRET = '<app-secret>'
$env:EXEED_TSP_APP_ID = '<tsp-app-id>'
$env:EXEED_TSP_SECRET = '<tsp-secret>'
# 可选：覆盖默认网关地址
$env:EXEED_EAPP_BASE_URL = 'https://<gateway>'
$env:EXEED_TSP_BASE_URL = 'https://<gateway>'

cd apps/android
.\gradlew.bat :app:assembleDebug
```

这些值由 `app/build.gradle.kts` 写入生成的 `BuildConfig`，再由 `ProtocolConfigs.fromBuildConfig()` 读取；它们不在受版本控制的文件中。清空这些环境变量后重新构建即可关闭云端配置。

## Apple

`ExeedApp/Info.plist` 使用以下 build setting 占位符，默认值为空，可在 Xcode 的 target Build Settings 或本地 xcconfig 中设置：

```text
EXEED_EAPP_APP_ID
EXEED_EAPP_SECRET
EXEED_TSP_APP_ID
EXEED_TSP_SECRET
EXEED_EAPP_BASE_URL
EXEED_TSP_BASE_URL
```

`ExeedProtocolConfigLoader.fromBundle()` 只在四项必填参数都非空时返回配置。`project.yml` 中的默认空值会进入生成的工程，但发布前应确认没有把真实值写进受版本控制的配置。

## HarmonyOS

把 `entry/src/main/resources/rawfile/protocol_config.example.json` 复制为同目录的 `protocol_config.json`，填入值后构建。真实的 `protocol_config.json` 已被 `.gitignore` 忽略：

```powershell
Copy-Item apps/harmony/entry/src/main/resources/rawfile/protocol_config.example.json `
  apps/harmony/entry/src/main/resources/rawfile/protocol_config.json
```

`ProtocolConfigLoader.load(context)` 使用 `resourceManager.getRawFileContentSync()` 读取；文件缺失或四项必填参数为空时返回 `null`。当前 HAP 构建和无界面运行验证不依赖该文件。

## 安全约束

- 只通过 HTTPS 网关访问；正式版本不配置明文 HTTP 网关。
- 不把真实 appId / secret、eApp token 或 `sdk_token` 写入仓库、日志、崩溃报告或测试夹具。
- 协议错误只展示稳定的错误类别与状态码；不要展示请求头、token 或完整 VIN。
- 无配置或无凭据时，云端只读开关不启用；应用回退到明确的演示数据状态，而不是伪造真实数据。

## 本地设置

- 数据源模式与主题选择保存在各平台普通偏好设置中；旧的自动刷新偏好不再读取，eApp token 仍只进入系统安全存储。
- 为避免频繁请求唤醒车辆，三端已移除自动刷新开关和 60 秒轮询；云端车况只在应用首次加载、切换数据源或手动点击刷新时请求，应用不运行时不做后台调度。
- 主题默认“自动”：设备本地时间 06:00–17:59 使用浅色，其余时间使用深色；强调色随电量变化。规则与对比度见 [themes.md](themes.md)。
