import {
  BatteryState,
  ChargingSchedule,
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

export const DEMO_VEHICLE_ID: string = 'demo-et5';

export interface VehicleProvider {
  name: string;

  listVehicles(): VehicleSummary[];

  getStatus(vehicleId: string): VehicleStatus;
}

function isoSecondsAgo(seconds: number): string {
  return new Date(Date.now() - seconds * 1000).toISOString();
}

export function createDemoVehicle(): VehicleSummary {
  const vehicle: VehicleSummary = {
    id: DEMO_VEHICLE_ID,
    vinSuffix: 'T5DEMO',
    brand: 'EXEED',
    series: '星途 ET5',
    trim: '增程 Max 四驱',
    modelYear: 2026,
    powerType: 'EREV',
    nickname: '演示车辆',
    role: 'owner',
    online: true
  };
  return vehicle;
}

export function createDemoStatus(): VehicleStatus {
  const lastSeenAt: string = isoSecondsAgo(180);
  const battery: BatteryState = {
    soc: 68,
    rangeEvKm: 202,
    rangeTotalKm: 1180,
    fuelPct: 43,
    sohPct: 97.2,
    cycles: 214,
    auxVoltage12v: 12.6,
    tempC: 26
  };
  const doors: DoorsState = {
    locked: true,
    childLock: false,
    frontLeft: 'closed',
    frontRight: 'closed',
    rearLeft: 'closed',
    rearRight: 'closed',
    trunk: 'closed',
    hood: 'closed'
  };
  const windows: WindowsState = {
    frontLeft: 0,
    frontRight: 0,
    rearLeft: 0,
    rearRight: 0
  };
  const sunroof: SunroofState = {
    openPct: 0,
    shadePct: 0
  };
  const climate: ClimateState = {
    on: false,
    targetTempC: 24,
    fanLevel: 3,
    mode: 'face',
    defrost: false,
    recirculation: true,
    seatHeatDriver: 0,
    seatVentDriver: 0,
    seatHeatPassenger: 0,
    seatVentPassenger: 0,
    wheelHeat: false,
    cabinTempC: 29,
    outsideTempC: 24
  };
  const tires: TiresState = {
    unit: 'kpa',
    fl: 240,
    fr: 240,
    rl: 240,
    rr: 230,
    warning: false
  };
  const schedule: ChargingSchedule = {
    enabled: false,
    startTime: '23:30',
    repeat: 'daily'
  };
  const charging: ChargingState = {
    plugged: true,
    charging: false,
    powerKw: 0,
    limitPct: 90,
    sessionKwh: 18.4,
    schedule: schedule,
    batteryPreheat: false
  };
  const location: LocationState = {
    lat: 31,
    lng: 121,
    address: '示例市示例区示例路 1 号',
    parkingSpot: 'B2 · A-17',
    updatedAt: lastSeenAt
  };
  const security: SecurityState = {
    sentryOn: false,
    sentrySensitivity: 2,
    geofenceEnabled: false,
    geofenceRadiusM: 500,
    alarmActive: false
  };
  const status: VehicleStatus = {
    vehicleId: DEMO_VEHICLE_ID,
    provider: 'mock',
    readOnly: true,
    sample: true,
    online: true,
    lastSeenAt: lastSeenAt,
    updatedAt: isoSecondsAgo(20),
    battery: battery,
    doors: doors,
    windows: windows,
    sunroof: sunroof,
    climate: climate,
    tires: tires,
    charging: charging,
    location: location,
    security: security,
    capabilities: ['status.read', 'location.read']
  };
  return status;
}

export class MockVehicleProvider implements VehicleProvider {
  name: string = 'mock';

  listVehicles(): VehicleSummary[] {
    return [createDemoVehicle()];
  }

  getStatus(vehicleId: string): VehicleStatus {
    if (vehicleId !== DEMO_VEHICLE_ID) {
      throw new Error('Vehicle was not found.');
    }
    return createDemoStatus();
  }
}

export const MOCK_VEHICLE: VehicleSummary = createDemoVehicle();
export const MOCK_STATUS: VehicleStatus = createDemoStatus();
