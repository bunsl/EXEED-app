# GitHub Actions 发布流程

`.github/workflows/release.yml` 是唯一发布工作流：

- 推送到 `main`：运行 Android 与 Apple 构建任务，不创建 Release。
- 推送 `v*` 标签：构建通过后自动创建或更新 GitHub Release。
- `workflow_dispatch`：手动运行构建任务；不创建 Release。

Android 与 Apple 任务并行，Release 任务在两处都成功后执行。HarmonyOS HAP 暂不在此工作流中构建，原因见下文。

## 已发布版本

- [v0.2.0](https://github.com/bunsl/EXEED-app/releases/tag/v0.2.0)（tag workflow run [49759283060](https://github.com/bunsl/EXEED-app/actions/runs/49759283060)）
- 该次运行 Android、Apple 与发布任务均成功，Release 资产包含：
  - `EXEED-0.2.0-android-debug.apk`（Android Debug 签名；`versionCode=2`, `versionName=0.2.0`）
  - `EXEED-0.2.0-android-release-unsigned.apk`
  - `EXEED-0.2.0-ios-unsigned.ipa`（`Info.plist` 版本 0.2.0/build 2，包含 `ExeedCore.framework`，无 `_CodeSignature`）
  - `SHA256SUMS-android.txt`、`SHA256SUMS-ios.txt`
- 本地下载后复核校验和与 Release 资产一致；`apksigner verify` 确认 debug APK 签名有效、release APK 未签名。
- Android release 未签名是因为该次运行没有配置 Android 签名 Secrets；debug APK 可直接安装，适合验证。配置四个签名 Secrets 后，后续标签会生成已签名的 `EXEED-<version>-android-release.apk`。
- 该版本发布时仓库尚未采用 PolyForm Noncommercial License 1.0.0，因此已发布的 v0.2.0 附件不含 `LICENSE`；当前工作流已会随新 Release 上传许可证全文。

## 触发发布

版本号需要先在三个平台同步（例如 `0.2.0` / `v0.2.0`），再提交并推送：

```bash
git add .github/workflows/release.yml apps/android/app/build.gradle.kts apps/apple/project.yml apps/harmony/AppScope/app.json5 docs
git commit -m "ci: build release artifacts on GitHub Actions"
git push origin main
git tag v0.2.0
git push origin v0.2.0
```

标签推送会再次运行完整构建，并在两个构建任务成功后调用 `gh release create`。重复运行同一标签时，工作流会用 `gh release upload --clobber` 更新资产并覆盖 Release 说明。

## 产物

| 平台 | Release 资产 | 说明 |
| --- | --- | --- |
| Android | `EXEED-<version>-android-debug.apk` | 调试签名，可直接安装，适合真机试用 |
| Android | `EXEED-<version>-android-release-unsigned.apk` | AGP 生成的未签名 release APK |
| Android | `EXEED-<version>-android-release.apk` | 仅在配置完整签名 Secrets 时生成并 `apksigner verify` |
| Apple | `EXEED-<version>-ios-unsigned.ipa` | macOS runner 上 XCTest 与 unsigned archive 构建通过后打包；安装前需要重签名 |
| 校验 | `SHA256SUMS-android.txt`、`SHA256SUMS-ios.txt` | 发布任务会再次执行 `sha256sum -c` |
| 通用 | `LICENSE` | 当前工作流运行所用提交的 PolyForm Noncommercial License 1.0.0 全文 |

工作流同时上传 Actions Artifacts（名称 `android-<ref>`、`apple-<ref>`），保留默认期限；GitHub Release 资产是正式发布产物。

## Secrets

仓库 Settings → Secrets and variables → Actions 中可选配置：

| Secret | 作用 |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Base64 编码的 release keystore |
| `ANDROID_KEYSTORE_PASSWORD` | keystore 密码 |
| `ANDROID_KEY_ALIAS` | key alias |
| `ANDROID_KEY_PASSWORD` | key 密码 |
| `EXEED_EAPP_APP_ID` | 写入 Android `BuildConfig` 与 Apple Info.plist |
| `EXEED_EAPP_SECRET` | 同上 |
| `EXEED_TSP_APP_ID` | 同上 |
| `EXEED_TSP_SECRET` | 同上 |
| `EXEED_EAPP_BASE_URL` | 可选，覆盖默认 eApp 网关 |
| `EXEED_TSP_BASE_URL` | 可选，覆盖默认 TSP 网关 |

四个 Android 签名 Secret 必须同时配置，否则任务只输出 unsigned APK。协议参数是客户端 app 级参数，注入后会进入 APK / IPA；请只在自己的私有构建或可接受该分发方式的仓库中配置。未配置时产物使用空协议配置，应用默认展示演示数据。

## Apple 任务

macOS runner 上执行：

1. `brew install xcodegen`，生成 `ExeedApp.xcodeproj`。
2. 动态选择一个可用的 iPhone 模拟器，运行 `ExeedCoreTests`（关闭代码签名）。
3. 以 `generic/platform=iOS` 归档 Release，使用 `CODE_SIGNING_ALLOWED=NO`。
4. 将 `ExeedApp.app` 放入 `Payload/` 并打成 unsigned IPA。

该 IPA 未签名，不能直接安装到设备；具有 Apple Developer 签名材料的用户需要自行重签名。当前工作流不处理 provisioning profile 或 App Store 上传。

## HarmonyOS 不包含在自动发布中的原因

GitHub 托管 runner 不包含 DevEco Studio / HarmonyOS Command Line Tools；华为命令行工具包需要登录后下载，公开仓库无法在 CI 中直接获取。仓库仍保留本地构建方式：

```powershell
$env:NODE_HOME = 'D:\Program Files\Huawei\DevEco Studio\tools\node'
$env:DEVECO_SDK_HOME = 'D:\Program Files\Huawei\DevEco Studio\sdk'
& 'D:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat' assembleHap --mode module -p module=entry -p product=default -p buildMode=debug --no-daemon
```

若以后提供可公开下载或可缓存的固定版本 HarmonyOS CLI 工具链，可在工作流中新增 `harmony` job；当前 Release 说明会明确列出“不包含 HAP”。

## 安全边界

- 工作流不打印 secret 值；签名 keystore 只写入 `$RUNNER_TEMP` 并在签名后删除。
- `contents: write` 权限仅用于 Release 发布；构建任务与发布任务分离。
- 协议参数与 token 分开管理：CI 只负责构建，不会注入用户 eApp token。
- unsigned 产物和 debug APK 在 Release 说明中明确标注，不冒充可发布的签名包。
