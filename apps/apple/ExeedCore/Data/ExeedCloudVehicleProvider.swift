import Foundation

/// Read-only cloud provider. It keeps sdk_token in memory, refreshes it only
/// near expiry, and retries once when TSP reports an authentication failure.
public actor ExeedCloudVehicleProvider {
    private let eappToken: String
    private let client: ExeedCloudClient
    private let nowEpochSeconds: @Sendable () -> Int
    private let nowInstant: @Sendable () -> Date
    private let rawTimeZone: TimeZone
    private var session: SdkSession?
    private var vinById: [String: String] = [:]

    public init(
        eappToken: String,
        client: ExeedCloudClient,
        nowEpochSeconds: @escaping @Sendable () -> Int = { Int(Date().timeIntervalSince1970) },
        nowInstant: @escaping @Sendable () -> Date = { Date() },
        rawTimeZone: TimeZone = .current
    ) {
        self.eappToken = TokenTools.normalizeToken(eappToken)
        self.client = client
        self.nowEpochSeconds = nowEpochSeconds
        self.nowInstant = nowInstant
        self.rawTimeZone = rawTimeZone
    }

    public func listVehicles() async throws -> [VehicleSummary] {
        let records = try await client.fetchVehicles(eappToken: eappToken)
        var summaries: [VehicleSummary] = []
        vinById.removeAll()
        for record in records {
            let summary = CloudMapper.toVehicleSummary(record)
            summaries.append(summary)
            vinById[summary.id] = record.vin
        }
        return summaries
    }

    public func getStatus(vehicleId: String) async throws -> VehicleStatus {
        guard let vin = vinById[vehicleId] else {
            throw VehicleProviderError.vehicleNotFound
        }
        var activeSession = try await ensureSession()
        let snapshot: CloudSnapshot
        do {
            snapshot = try await client.fetchStatus(
                vin: vin,
                userId: activeSession.userId,
                sdkToken: activeSession.sdkToken
            )
        } catch let error as ProtocolError where error.kind == .auth {
            session = nil
            activeSession = try await ensureSession()
            snapshot = try await client.fetchStatus(
                vin: vin,
                userId: activeSession.userId,
                sdkToken: activeSession.sdkToken
            )
        } catch {
            throw error
        }
        return CloudMapper.toStatus(
            snapshot,
            vehicleId: vehicleId,
            updatedAt: nowInstant(),
            rawTimeZone: rawTimeZone
        )
    }

    private func ensureSession() async throws -> SdkSession {
        if let cached = session,
           !TokenTools.needsRefresh(cached.sdkToken, nowEpochSeconds: nowEpochSeconds()) {
            return cached
        }
        let refreshed = try await client.refreshSdkSession(eappToken: eappToken)
        session = refreshed
        return refreshed
    }
}
