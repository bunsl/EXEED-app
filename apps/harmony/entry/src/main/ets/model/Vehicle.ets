export interface VehicleSummary {
  id: string;
  vinSuffix: string;
  brand: string;
  series?: string;
  trim?: string;
  modelYear?: number;
  powerType?: string;
  nickname?: string;
  role?: string;
  online?: boolean;
}

export interface BatteryState {
  soc?: number;
  rangeEvKm?: number;
  rangeTotalKm?: number;
  fuelPct?: number;
  sohPct?: number;
  cycles?: number;
  auxVoltage12v?: number;
  tempC?: number;
}

export interface DoorsState {
  locked?: boolean;
  childLock?: boolean;
  frontLeft?: string;
  frontRight?: string;
  rearLeft?: string;
  rearRight?: string;
  trunk?: string;
  hood?: string;
}

export interface WindowsState {
  frontLeft?: number;
  frontRight?: number;
  rearLeft?: number;
  rearRight?: number;
}

export interface SunroofState {
  openPct?: number;
  shadePct?: number;
}

export interface ClimateState {
  on?: boolean;
  targetTempC?: number;
  fanLevel?: number;
  mode?: string;
  defrost?: boolean;
  recirculation?: boolean;
  seatHeatDriver?: number;
  seatVentDriver?: number;
  seatHeatPassenger?: number;
  seatVentPassenger?: number;
  wheelHeat?: boolean;
  cabinTempC?: number;
  outsideTempC?: number;
}

export interface TiresState {
  unit: string;
  fl?: number;
  fr?: number;
  rl?: number;
  rr?: number;
  warning?: boolean;
  warningWheel?: string;
}

export interface ChargingSchedule {
  enabled: boolean;
  startTime: string;
  repeat: string;
}

export interface ChargingState {
  plugged?: boolean;
  charging?: boolean;
  powerKw?: number;
  limitPct?: number;
  sessionKwh?: number;
  remainMinutes?: number;
  schedule?: ChargingSchedule;
  batteryPreheat?: boolean;
}

export interface LocationState {
  lat?: number;
  lng?: number;
  address?: string;
  parkingSpot?: string;
  updatedAt?: string;
}

export interface SecurityState {
  sentryOn?: boolean;
  sentrySensitivity?: number;
  geofenceEnabled?: boolean;
  geofenceRadiusM?: number;
  alarmActive?: boolean;
}

export interface TelemetryField {
  key: string;
  group: string;
  label: string;
  value?: string;
  unit: string;
}

export interface VehicleStatus {
  vehicleId: string;
  provider: string;
  readOnly: boolean;
  sample: boolean;
  online?: boolean;
  lastSeenAt?: string;
  updatedAt: string;
  battery: BatteryState;
  doors: DoorsState;
  windows: WindowsState;
  sunroof: SunroofState;
  climate: ClimateState;
  tires: TiresState;
  charging: ChargingState;
  location: LocationState;
  security: SecurityState;
  capabilities: string[];
  reportedAt?: string;
  telemetry: TelemetryField[];
}
