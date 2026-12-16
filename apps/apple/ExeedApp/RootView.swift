import SwiftUI
import ExeedCore

enum AppTab: String, CaseIterable, Identifiable {
    case home
    case control
    case energy
    case reports
    case keys
    case security

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home:
            return "首页"
        case .control:
            return "控车"
        case .energy:
            return "充电"
        case .reports:
            return "报告"
        case .keys:
            return "钥匙"
        case .security:
            return "安防"
        }
    }

    var iconName: String {
        switch self {
        case .home:
            return "house.fill"
        case .control:
            return "car.fill"
        case .energy:
            return "bolt.fill"
        case .reports:
            return "chart.bar.fill"
        case .keys:
            return "key.fill"
        case .security:
            return "shield.fill"
        }
    }
}

struct FeatureTab {
    let eyebrow: String
    let phase: String
    let description: String
    let items: [String]
}

extension AppTab {
    var feature: FeatureTab? {
        switch self {
        case .home:
            return nil
        case .control:
            return FeatureTab(
                eyebrow: "REMOTE CONTROL",
                phase: "v0.3",
                description: "门锁、车窗、空调等写操作在第一阶段保持关闭，等待协议与车型能力逐项验证。写操作启用后统一采用异步回执、幂等请求键和失败不自动重发机制。",
                items: [
                    "门锁与车窗：优先验证锁车、解锁和车窗状态，参数范围以车端回执为准。",
                    "空调与座椅：温度、风量和座椅档位需确认车型能力，不猜测默认参数。",
                    "场景编排：只组合已验证动作；批量执行逐条记录，避免竞态和重复下发。",
                    "执行回执：区分受理、执行中、成功、失败与结果未知，并保留原请求标识。",
                ]
            )
        case .energy:
            return FeatureTab(
                eyebrow: "CHARGING & ENERGY",
                phase: "v0.2 – v0.4",
                description: "先展示云端可读取的 SOC、续航、充电枪与充电状态，再逐步接入可控项和统计。未在真实接口中出现的数据不用估算值填充。",
                items: [
                    "状态读取：SOC、纯电 / 综合续航、油量、充电枪和充电状态。",
                    "充电控制：启停、上限与预约必须先完成协议和车型验证。",
                    "能耗与行程：仅在云端提供可用数据时展示。",
                    "电池健康：SOH、循环次数等字段只在接口稳定返回后展示。",
                ]
            )
        case .reports:
            return FeatureTab(
                eyebrow: "DRIVING INSIGHTS",
                phase: "v0.4+",
                description: "驾驶周报、智驾介入和路线能耗依赖云端历史数据。当前版本不提供模拟评分，也不把演示数字包装成真实报告。",
                items: [
                    "行程与能耗：接入真实行程接口后再生成周报和趋势。",
                    "驾驶行为：仅在具备事件级数据时计算，不伪造评分。",
                    "智驾介入：ADAS 数据需要额外协议验证，排在基础能力之后。",
                    "分享长图：先确认数据来源可信，再实现客户端导出。",
                ]
            )
        case .keys:
            return FeatureTab(
                eyebrow: "DIGITAL KEY",
                phase: "另行立项",
                description: "BLE / UWB 数字钥匙不属于当前云端协议 SDK 的范围，需要单独立项并完成安全评审。原型里的钥匙卡和分享流程不直接等同于可用的数字钥匙。",
                items: [
                    "云端授权记录：如果云端提供钥匙授权列表，可以先做只读展示。",
                    "临时钥匙分享：依赖车厂授权接口和安全设计，当前不纳入实现。",
                    "蓝牙 / UWB 控车：参考 SDK 明确不包含蓝牙钥匙实现。",
                    "安全边界：近场认证、钥匙签发与权限回收独立评估后再进入路线图。",
                ]
            )
        case .security:
            return FeatureTab(
                eyebrow: "SECURITY & LOCATION",
                phase: "v0.2",
                description: "先接入车辆位置、电子围栏和哨兵状态等可读字段。摄像头视频流依赖独立媒体通道，不纳入当前云端协议 SDK。",
                items: [
                    "位置与地址：经纬度逆地理编码、停车场信息与数据更新时间。",
                    "哨兵与围栏：状态只读；写操作等待协议和车型能力验证。",
                    "告警时间线：仅在能够获得真实事件时展示。",
                    "摄像头：取流、鉴权与媒体链路后续单独评估。",
                ]
            )
        }
    }
}

struct RootView: View {
    private let demoContent: VehicleContent
    private let protocolConfig: ExeedProtocolConfig?
    private let tokenStore = KeychainTokenStore()
    @State private var selectedTab: AppTab = .home
    @State private var savedToken: String?
    @State private var showSessionSheet = false
    @State private var mode: DataSourceMode
    @State private var cloudContent: VehicleContent?
    @State private var cloudLoading = false
    @State private var cloudError: String?
    @State private var loadRevision = 0
    @State private var autoRefresh: Bool
    @State private var themeMode: AppThemeMode

    init() {
        let provider = MockVehicleProvider()
        guard let vehicle = provider.listVehicles().first,
              let status = try? provider.getStatus(vehicleId: vehicle.id) else {
            fatalError("Mock vehicle data is not configured.")
        }
        demoContent = VehicleContent(vehicle: vehicle, status: status)

        let config = ExeedProtocolConfigLoader.fromBundle()
        protocolConfig = config
        let token = try? KeychainTokenStore().loadToken()
        _savedToken = State(initialValue: token)

        let stored = DataSourceMode(
            rawValue: UserDefaults.standard.string(forKey: DataSourceMode.defaultsKey) ?? ""
        ) ?? .demo
        let initialMode: DataSourceMode = (stored == .cloud && config != nil && token != nil)
            ? .cloud
            : .demo
        _mode = State(initialValue: initialMode)
        let refreshSetting = UserDefaults.standard.object(forKey: RefreshPreferences.autoRefreshKey) as? Bool
        _autoRefresh = State(initialValue: refreshSetting ?? true)
        let storedTheme = AppThemeMode(
            rawValue: UserDefaults.standard.string(forKey: AppThemeMode.defaultsKey) ?? ""
        ) ?? .auto
        _themeMode = State(initialValue: storedTheme)
        ThemeState.shared.mode = storedTheme
        ThemeState.shared.batterySoc = demoContent.status.battery.soc
    }

    private var protocolConfigured: Bool {
        protocolConfig != nil
    }

    private var activeContent: VehicleContent? {
        mode == .demo ? demoContent : cloudContent
    }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            if let content = activeContent {
                VStack(spacing: 0) {
                    TopBarView(
                        vehicle: content.vehicle,
                        status: content.status,
                        onOpenSettings: { showSessionSheet = true },
                        onRefresh: mode == .cloud ? { loadRevision += 1 } : nil
                    )

                    Group {
                        if let feature = selectedTab.feature {
                            FeatureView(tab: selectedTab, feature: feature)
                        } else {
                            HomeView(
                                status: content.status,
                                onOpenControl: { selectedTab = .control }
                            )
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    BottomBarView(selectedTab: $selectedTab)
                }
            } else {
                CloudStateView(
                    isLoading: cloudLoading || cloudError == nil,
                    message: cloudError,
                    onRetry: { loadRevision += 1 },
                    onOpenSettings: { showSessionSheet = true },
                    onUseDemo: { selectMode(.demo) }
                )
            }
        }
        .task(id: loadRevision) { await loadData() }
        .task(id: "\(mode.rawValue)-\(autoRefresh)") {
            guard mode == .cloud, autoRefresh else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 60_000_000_000)
                if Task.isCancelled { break }
                loadRevision += 1
            }
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 60_000_000_000)
                if Task.isCancelled { break }
                ThemeState.shared.refreshMinute()
            }
        }
        .onAppear {
            ThemeState.shared.mode = themeMode
            ThemeState.shared.batterySoc = activeContent?.status.battery.soc
        }
        .onChange(of: mode) { _, _ in loadRevision += 1 }
        .onChange(of: savedToken) { _, newValue in
            if newValue == nil && mode == .cloud {
                selectMode(.demo)
            }
            loadRevision += 1
        }
        .onChange(of: themeMode) { _, newMode in
            ThemeState.shared.mode = newMode
        }
        .onChange(of: activeContent?.status.battery.soc) { _, soc in
            ThemeState.shared.batterySoc = soc
        }
        .sheet(isPresented: $showSessionSheet) {
            SessionSheet(
                store: tokenStore,
                savedToken: $savedToken,
                mode: mode,
                protocolConfigured: protocolConfigured,
                autoRefresh: autoRefresh,
                themeMode: themeMode,
                onSelectMode: { selectMode($0) },
                onToggleAutoRefresh: { enabled in
                    autoRefresh = enabled
                    UserDefaults.standard.set(enabled, forKey: RefreshPreferences.autoRefreshKey)
                },
                onSelectTheme: { mode in
                    themeMode = mode
                    UserDefaults.standard.set(mode.rawValue, forKey: AppThemeMode.defaultsKey)
                    ThemeState.shared.mode = mode
                }
            )
        }
        .preferredColorScheme(Theme.isDark ? .dark : .light)
    }

    @MainActor
    private func loadData() async {
        guard mode == .cloud else {
            cloudContent = nil
            cloudLoading = false
            cloudError = nil
            return
        }
        guard let token = savedToken, let config = protocolConfig else {
            selectMode(.demo)
            cloudContent = nil
            cloudLoading = false
            cloudError = nil
            return
        }

        cloudLoading = true
        cloudError = nil
        cloudContent = nil
        do {
            let client = ExeedCloudClient(
                config: config,
                transport: URLSessionProtocolTransport()
            )
            let provider = ExeedCloudVehicleProvider(eappToken: token, client: client)
            let vehicles = try await provider.listVehicles()
            guard let vehicle = vehicles.first else {
                throw VehicleProviderError.vehicleNotFound
            }
            let status = try await provider.getStatus(vehicleId: vehicle.id)
            cloudContent = VehicleContent(vehicle: vehicle, status: status)
        } catch is CancellationError {
            return
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            cloudError = cloudErrorMessage(error)
        }
        cloudLoading = false
    }

    private func selectMode(_ newMode: DataSourceMode) {
        if newMode == .cloud {
            guard savedToken != nil && protocolConfig != nil else { return }
        }
        mode = newMode
        UserDefaults.standard.set(newMode.rawValue, forKey: DataSourceMode.defaultsKey)
    }

    private func cloudErrorMessage(_ error: Error) -> String {
        if let error = error as? ProtocolError {
            switch error.kind {
            case .auth:
                return "eApp token 已失效，请在凭据设置中重新导入。"
            case .configuration:
                return "协议参数未配置。"
            default:
                return "云端服务返回异常，请稍后重试。"
            }
        }
        if error is URLError {
            return "网络连接失败，请检查网络后重试。"
        }
        if let error = error as? VehicleProviderError, error == .vehicleNotFound {
            return "账号下没有可用车辆。"
        }
        return "读取云端车况失败，请稍后重试。"
    }
}
