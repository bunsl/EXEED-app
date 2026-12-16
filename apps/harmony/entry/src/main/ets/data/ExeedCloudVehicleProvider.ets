import { VehicleStatus, VehicleSummary } from '../model/Vehicle';
import { CloudSnapshot, ProtocolError, ProtocolErrorKind, SdkSession } from '../protocol/ProtocolTypes';
import { ExeedCloudClient } from '../protocol/ExeedCloudClient';
import { TokenTools } from '../protocol/TokenTools';
import { CloudMapper } from './CloudMapper';

/**
 * Read-only cloud provider. It keeps sdk_token in memory, refreshes it only
 * near expiry, and retries once when TSP reports an authentication failure.
 */
export class ExeedCloudVehicleProvider {
  private readonly eappToken: string;
  private readonly client: ExeedCloudClient;
  private readonly nowEpochSeconds: () => number;
  private readonly vinById: Map<string, string> = new Map();
  private session: SdkSession | null = null;

  constructor(
    eappToken: string,
    client: ExeedCloudClient,
    nowEpochSeconds: () => number = () => Math.floor(Date.now() / 1000)
  ) {
    this.eappToken = TokenTools.normalizeToken(eappToken);
    this.client = client;
    this.nowEpochSeconds = nowEpochSeconds;
  }

  async listVehicles(): Promise<VehicleSummary[]> {
    const records = await this.client.fetchVehicles(this.eappToken);
    const summaries: VehicleSummary[] = [];
    this.vinById.clear();
    for (let i = 0; i < records.length; i++) {
      const summary: VehicleSummary = await CloudMapper.toVehicleSummary(records[i]);
      summaries.push(summary);
      this.vinById.set(summary.id, records[i].vin);
    }
    return summaries;
  }

  async getStatus(vehicleId: string): Promise<VehicleStatus> {
    const vin: string | undefined = this.vinById.get(vehicleId);
    if (vin === undefined) {
      throw new Error('Unknown cloud vehicle');
    }
    let activeSession: SdkSession = await this.ensureSession();
    let snapshot: CloudSnapshot;
    try {
      snapshot = await this.client.fetchStatus(vin, activeSession.userId, activeSession.sdkToken);
    } catch (error) {
      if (error instanceof ProtocolError && error.kind === ProtocolErrorKind.AUTH) {
        this.session = null;
        activeSession = await this.ensureSession();
        snapshot = await this.client.fetchStatus(vin, activeSession.userId, activeSession.sdkToken);
      } else if (error instanceof Error) {
        throw error;
      } else {
        throw new Error('TSP request failed');
      }
    }
    return CloudMapper.toStatus(snapshot, vehicleId, new Date().toISOString());
  }

  private async ensureSession(): Promise<SdkSession> {
    const cached: SdkSession | null = this.session;
    if (cached !== null && !TokenTools.needsRefresh(cached.sdkToken, this.nowEpochSeconds())) {
      return cached;
    }
    const refreshed: SdkSession = await this.client.refreshSdkSession(this.eappToken);
    this.session = refreshed;
    return refreshed;
  }
}
