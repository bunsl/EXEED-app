import Foundation

public enum VehicleProviderError: Error, Equatable, Sendable {
    case vehicleNotFound
}

/// Boundary between the SwiftUI layer and any vehicle data source.
///
/// v0.1 ships only ``MockVehicleProvider``. A read-only EXEED cloud client
/// will implement this protocol without changing the view layer.
public protocol VehicleProvider: Sendable {
    var name: String { get }

    func listVehicles() -> [VehicleSummary]

    func getStatus(vehicleId: String) throws -> VehicleStatus
}

public enum DemoData {
    public static let vehicleId = "demo-et5"
}
