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
}

extension AppTab {
    var feature: FeatureTab? {
        switch self {
        case .home:
            return nil
        case .control:
            return FeatureTab(
                eyebrow: "VEHICLE STATUS",
                phase: "只读",
                description: "查看门锁、车窗、空调与胎压的当前状态。锁车、解锁、温控等写操作等待协议与车型能力验证。"
            )
        case .energy:
            return FeatureTab(
                eyebrow: "CHARGING & ENERGY",
                phase: "只读",
                description: "当前电量、续航、油量与充电状态。充电启停、上限和预约保持关闭；未返回的字段显示为未知。"
            )
        case .reports:
            return FeatureTab(
                eyebrow: "DRIVING SNAPSHOT",
                phase: "快照",
                description: "基于当前云端快照的车辆体检。历史行程、驾驶行为与智驾报告尚未接入，不生成模拟评分。"
            )
        case .keys:
            return FeatureTab(
                eyebrow: "VEHICLE ACCESS",
                phase: "只读",
                description: "当前车辆访问状态与车辆档案。数字钥匙、蓝牙 / UWB 控车和临时分享尚未纳入当前协议。"
            )
        case .security:
            return FeatureTab(
                eyebrow: "SECURITY & LOCATION",
                eyebrow: "SECURITY & LOCATION",
                phase: "只读",
                description: "当前车辆位置与安全状态。哨兵、电子围栏、告警时间线和摄像头等待接口验证。"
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
                            FeatureView(
                                tab: selectedTab,
                                feature: feature,
                                vehicle: content.vehicle,
                                status: content.status
                            )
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
