import ExeedCore
import Foundation

enum DataSourceMode: String {
    case demo
    case cloud

    static let defaultsKey = "exeed.dataSourceMode"
}

struct VehicleContent {
    let vehicle: VehicleSummary
    let status: VehicleStatus
}
