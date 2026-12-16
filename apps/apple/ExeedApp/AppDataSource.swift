import ExeedCore
import Foundation

enum DataSourceMode: String {
    case demo
    case cloud

    static let defaultsKey = "exeed.dataSourceMode"
}

enum RefreshPreferences {
    static let autoRefreshKey = "exeed.autoRefresh"
}

struct VehicleContent {
    let vehicle: VehicleSummary
    let status: VehicleStatus
}
