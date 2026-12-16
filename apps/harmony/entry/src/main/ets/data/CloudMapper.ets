import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';
import {
  BatteryState,
  ChargingState,
  ClimateState,
  DoorsState,
  LocationState,
  SecurityState,
  SunroofState,
  TiresState,
  VehicleStatus,
  VehicleSummary,
  WindowsState
} from '../model/Vehicle';
import { CloudSnapshot, CloudVehicleRecord } from '../protocol/ProtocolTypes';

type JsonObject = Record<string, Object | null>;

/**
 * Maps confirmed raw EXEED fields into the canonical read-only model.
 * Unconfirmed fields remain undefined instead of being guessed.
 */
export class CloudMapper {
  static async vehicleIdForVin(vin: string): Promise<string> {
    const md = cryptoFramework.createMd('SHA256');
    await md.update({ data: new util.TextEncoder().encodeInto('exeed:' + vin) });
    const digest: Uint8Array = (await md.digest()).data;
    let hex: string = '';
    for (let i = 0; i < 12 && i < digest.length; i++) {
      hex += digest[i].toString(16).padStart(2, '0');
    }
    return 'vin-' + hex;
  }

  static async toVehicleSummary(record: CloudVehicleRecord): Promise<VehicleSummary> {
    const id: string = await CloudMapper.vehicleIdForVin(record.vin);
    const vinSuffix: string = record.vin.length > 6
      ? record.vin.substring(record.vin.length - 6)
      : record.vin.substring(Math.max(0, record.vin.length - 2));
    const summary: VehicleSummary = {
      id: id,
      vinSuffix: vinSuffix,
      brand: 'EXEED'
    };
    return summary;
  }

  static toStatus(
    snapshot: CloudSnapshot,
    vehicleId: string,
    updatedAt: string = new Date().toISOString()
  ): VehicleStatus {
    const raw: JsonObject = snapshot.raw;
    const lastSeenAt: string | undefined = CloudMapper.parseTimestamp(CloudMapper.text(raw, 'systemDatetime'));
    const rangeEv: number | undefined = CloudMapper.intValue(raw, 'vcuElectricitymileage', 0, 10000000);
    const fuelRange: number | undefined = CloudMapper.intValue(raw, 'vcuFuelMileage', 0, 10000000);
    let rangeTotal: number | undefined = undefined;
    if (rangeEv !== undefined && fuelRange !== undefined) {
      rangeTotal = rangeEv + fuelRange;
    }

    let online: boolean | undefined = undefined;
    const onlineText: string | undefined = CloudMapper.text(raw, 'online');
    if (onlineText === '0') {
      online = false;
    } else if (onlineText === '1') {
      online = true;
    }

    const tireFlags: [string, boolean | undefined][] = [
      ['FL', CloudMapper.flag(raw, 'lFrontTyreCall')],
      ['FR', CloudMapper.flag(raw, 'rFrontTyreCall')],
      ['RL', CloudMapper.flag(raw, 'lRearTyreCall')],
      ['RR', CloudMapper.flag(raw, 'rRearTyreCall')]
    ];
    let knownTireFlags: number = 0;
    let tireWarning: boolean | undefined = undefined;
    let warningWheel: string | undefined = undefined;
    for (let i = 0; i < tireFlags.length; i++) {
      if (tireFlags[i][1] !== undefined) {
        knownTireFlags++;
      }
      if (tireFlags[i][1] === true) {
        tireWarning = true;
        if (warningWheel === undefined) {
          warningWheel = tireFlags[i][0];
        }
      }
    }
    if (tireWarning === undefined && knownTireFlags === tireFlags.length) {
      tireWarning = false;
    }

    const latitude: number | undefined = CloudMapper.coordinate(raw, 'lat', -90, 90);
    const longitude: number | undefined = CloudMapper.coordinate(raw, 'lon', -180, 180);
    const hasLocation: boolean = latitude !== undefined && longitude !== undefined &&
      !(latitude === 0 && longitude === 0);

    const capabilities: string[] = ['status.read'];
    if (hasLocation) {
      capabilities.push('location.read');
    }

    const battery: BatteryState = {
      soc: CloudMapper.intValue(raw, 'electricitySurplus', 0, 100),
      rangeEvKm: rangeEv,
      rangeTotalKm: rangeTotal,
      fuelPct: CloudMapper.intValue(raw, 'oilSurplus', 0, 100)
    };
    const doors: DoorsState = {
      locked: CloudMapper.lockState(raw),
      frontLeft: CloudMapper.doorState(raw, 'frontLeftDoor'),
      frontRight: CloudMapper.doorState(raw, 'frontRightDoor'),
      rearLeft: CloudMapper.doorState(raw, 'backLeftDoor'),
      rearRight: CloudMapper.doorState(raw, 'backRightDoor'),
      trunk: CloudMapper.doorState(raw, 'trunkDoor'),
      hood: CloudMapper.doorState(raw, 'hood')
    };
    const windows: WindowsState = {};
    const sunroof: SunroofState = {};
    const climate: ClimateState = {
      on: CloudMapper.airState(raw),
      targetTempC: CloudMapper.number(raw, 'lAreaTemp'),
      seatHeatDriver: CloudMapper.intValue(raw, 'dSeatHeatingState', 0, 3),
      seatVentDriver: CloudMapper.intValue(raw, 'dSeatVentilateState', 0, 3),
      seatHeatPassenger: CloudMapper.intValue(raw, 'pSeatHeatingState', 0, 3),
      seatVentPassenger: CloudMapper.intValue(raw, 'pSeatVentilateState', 0, 3),
      wheelHeat: CloudMapper.wheelHeat(raw),
      cabinTempC: CloudMapper.number(raw, 'inCarTemperature')
    };
    const tires: TiresState = {
      unit: 'kpa',
      fl: CloudMapper.tirePressure(raw, 'leftFrontTyrekPa'),
      fr: CloudMapper.tirePressure(raw, 'rightFrontTyrekPa'),
      rl: CloudMapper.tirePressure(raw, 'leftRearTyrekPa'),
      rr: CloudMapper.tirePressure(raw, 'rightRearTyrekPa'),
      warning: tireWarning,
      warningWheel: warningWheel
    };
    const charging: ChargingState = {
      remainMinutes: CloudMapper.intValue(raw, 'remainingCharge', 0, 100000)
    };
    const location: LocationState = {
      lat: hasLocation ? latitude : undefined,
      lng: hasLocation ? longitude : undefined,
      updatedAt: hasLocation ? lastSeenAt : undefined
    };
    const security: SecurityState = {};

    return {
      vehicleId: vehicleId,
      provider: 'cloud',
      readOnly: true,
      sample: false,
      online: online,
      lastSeenAt: lastSeenAt,
      updatedAt: updatedAt,
      battery: battery,
      doors: doors,
      windows: windows,
      sunroof: sunroof,
      climate: climate,
      tires: tires,
      charging: charging,
      location: location,
      security: security,
      capabilities: capabilities
    };
  }

  private static lockState(raw: JsonObject): boolean | undefined {
    const value: string | undefined = CloudMapper.text(raw, 'doorLock');
    if (value === '0') {
      return true;
    }
    if (value === '1') {
      return false;
    }
    return undefined;
  }

  private static airState(raw: JsonObject): boolean | undefined {
    const value: string | undefined = CloudMapper.text(raw, 'airState');
    if (value === '0') {
      return true;
    }
    if (value === '1') {
      return false;
    }
    return undefined;
  }

  private static wheelHeat(raw: JsonObject): boolean | undefined {
    const value: number | undefined = CloudMapper.intValue(raw, 'steerWheelHeatLevel', 0, 4);
    if (value === 1 || value === 2 || value === 3) {
      return true;
    }
    if (value === 4) {
      return false;
    }
    return undefined;
  }

  private static doorState(raw: JsonObject, key: string): string | undefined {
    const value: string | undefined = CloudMapper.text(raw, key);
    if (value === '0') {
      return 'closed';
    }
    if (value === '1') {
      return 'open';
    }
    return undefined;
  }

  private static flag(raw: JsonObject, key: string): boolean | undefined {
    const value: string | undefined = CloudMapper.text(raw, key);
    if (value === '0') {
      return false;
    }
    if (value === '1') {
      return true;
    }
    return undefined;
  }

  private static coordinate(raw: JsonObject, key: string, min: number, max: number): number | undefined {
    const value: number | undefined = CloudMapper.number(raw, key);
    if (value === undefined || value < min || value > max) {
      return undefined;
    }
    return value;
  }

  private static tirePressure(raw: JsonObject, key: string): number | undefined {
    const value: number | undefined = CloudMapper.number(raw, key);
    if (value === undefined || value <= 0 || value > 2000) {
      return undefined;
    }
    return value;
  }

  private static intValue(raw: JsonObject, key: string, min: number, max: number): number | undefined {
    const value: number | undefined = CloudMapper.number(raw, key);
    if (value === undefined || value < min || value > max) {
      return undefined;
    }
    return Math.trunc(value);
  }

  private static number(raw: JsonObject, key: string): number | undefined {
    const value: Object | null = raw[key];
    if (value === undefined || value === null) {
      return undefined;
    }
    if (typeof value === 'number') {
      return Number.isFinite(value) ? value : undefined;
    }
    if (typeof value === 'string') {
      const trimmed: string = value.trim();
      if (trimmed.length === 0) {
        return undefined;
      }
      const parsed: number = Number(trimmed);
      return Number.isFinite(parsed) ? parsed : undefined;
    }
    return undefined;
  }

  private static text(raw: JsonObject, key: string): string | undefined {
    const value: Object | null = raw[key];
    if (value === undefined || value === null) {
      return undefined;
    }
    if (typeof value === 'string') {
      const trimmed: string = value.trim();
      return trimmed.length > 0 ? trimmed : undefined;
    }
    if (typeof value === 'number' || typeof value === 'boolean') {
      return `${value}`;
    }
    return undefined;
  }

  private static parseTimestamp(value: string | undefined): string | undefined {
    if (value === undefined) {
      return undefined;
    }
    const trimmed: string = value.trim();
    if (trimmed.length === 0) {
      return undefined;
    }
    const normalized: string = trimmed.indexOf(' ') >= 0 ? trimmed.replace(' ', 'T') : trimmed;
    const date: Date = new Date(normalized);
    if (Number.isNaN(date.getTime())) {
      return undefined;
    }
    return date.toISOString();
  }
}
