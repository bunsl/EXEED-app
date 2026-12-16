# EXEED Control · Android

Kotlin + Jetpack Compose client for Android 8.0+ (API 26+).

## 当前状态

- v0.1 初始化：单 Activity、深色界面、六个底部 Tab、首页演示数据和 5 个后续模块预览页。
- 数据来自本地 `MockVehicleProvider`；没有网络权限，也没有真实云端调用。
- 领域模型、Provider 接口和格式化函数已按 `../../protocol/` 的字段命名预留。
- v0.2 第一批：`protocol/ExeedSigning.kt` 与 `protocol/TokenTools.kt` 实现 eApp / TSP 签名、token 规范化与 JWT 过期读取，使用共享合成向量测试。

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
├─ ui/             Compose 页面、组件与主题
├─ ui/theme/       颜色令牌与 MaterialTheme
├─ util/           时间、数字、胎压格式化
└─ MainActivity.kt
```

## 下一步

1. 在 `data/` 增加 EXEED 云端只读 provider，保持 UI 不改。
2. 接入 Android Keystore / 加密偏好存储保存 eApp token，不写日志。
3. v0.2 增加白天 / 自动配色主题，与 Apple、Harmony 两端对齐。
