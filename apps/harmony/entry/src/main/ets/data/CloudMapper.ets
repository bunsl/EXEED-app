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
  TelemetryField,
  TiresState,
  VehicleStatus,
  VehicleSummary,
  WindowsState
} from '../model/Vehicle';
import { CloudSnapshot, CloudVehicleRecord } from '../protocol/ProtocolTypes';
import { compactNumber, formatNumber } from '../util/Format';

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
    const reportedAt: string | undefined = CloudMapper.parseTimestamp(CloudMapper.text(raw, 'time'));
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
      capabilities: capabilities,
      reportedAt: reportedAt,
      telemetry: CloudMapper.extendedTelemetry(raw)
    };
  }

  private static extendedTelemetry(raw: JsonObject): TelemetryField[] {
    return [
      CloudMapper.numericField(raw, 'vcuFuelMileage', 'range', '燃油续航', 'km', 0, 10000000, true),
      CloudMapper.numericField(raw, 'vcuElectricitymileageCltc', 'range', '纯电续航·CLTC', 'km', 0, 10000000, true),
      CloudMapper.numericField(raw, 'vcuElectricitymileageWltc', 'range', '纯电续航·WLTC', 'km', 0, 10000000, true),
      CloudMapper.numericField(raw, 'vcuFuelMileageCltc', 'range', '燃油续航·CLTC', 'km', 0, 10000000, true),
      CloudMapper.numericField(raw, 'vcuFuelMileageWltc', 'range', '燃油续航·WLTC', 'km', 0, 10000000, true),

      CloudMapper.numericField(raw, 'odometer', 'drive', '总里程', 'km', 0, 10000000, true),
      CloudMapper.enumField(raw, 'gearState', 'drive', '挡位',
        [['10', 'P'], ['11', 'R'], ['13', 'D']], true),
      CloudMapper.numericField(raw, 'speedCar', 'drive', '车速', 'km/h', 0, 500),
      CloudMapper.enumField(raw, 'hVoltageState', 'drive', '高压系统状态', [['0', '断开'], ['1', '接通']]),
      CloudMapper.enumField(raw, 'electricityCall', 'drive', '电量提醒标记', [['0', '正常'], ['1', '有提醒']]),

      CloudMapper.enumField(raw, 'chargingCoverState', 'chargingInput', '充电口状态',
        [['0', '关闭'], ['1', '打开']]),
      CloudMapper.numericField(raw, 'acCurrent', 'chargingInput', '交流充电电流', 'A', 0, 2000),
      CloudMapper.numericField(raw, 'acVoltage', 'chargingInput', '交流充电电压', 'V', 0, 2000),
      {
        key: 'acPower',
        group: 'chargingInput',
        label: '慢充功率',
        value: CloudMapper.acPowerValue(raw),
        unit: 'kW'
      },

      CloudMapper.numericField(raw, 'averageElectricity', 'efficiency', '平均电耗', 'kWh/100km', 0, 1000),
      CloudMapper.numericField(raw, 'averageFuel', 'efficiency', '平均油耗', 'L/100km', 0, 1000),

      CloudMapper.numericField(raw, 'afterChargingMileage', 'sinceCharge', '充电后行驶里程', 'km', 0, 10000000, true),
      CloudMapper.numericField(raw, 'afterChargingAverageEnergy', 'sinceCharge', '充电后平均电耗', 'kWh/100km', 0, 1000),
      CloudMapper.numericField(raw, 'afterChargingAverageSpeed', 'sinceCharge', '充电后平均车速', 'km/h', 0, 500),

      CloudMapper.numericField(raw, 'afterAddOilMileage', 'sinceRefuel', '加油后行驶里程', 'km', 0, 10000000, true),
      CloudMapper.numericField(raw, 'afterAddOilAverageEnergy', 'sinceRefuel', '加油后平均能耗', 'L/100km', 0, 1000),
      CloudMapper.numericField(raw, 'afterAddOilAverageSpeed', 'sinceRefuel', '加油后平均车速', 'km/h', 0, 500),

      CloudMapper.numericField(raw, 'afterEnergyLowVoltageRate', 'energyBreakdown', '能量分配·低压', '%', 0, 100),
      CloudMapper.numericField(raw, 'afterEnergyOtherRate', 'energyBreakdown', '能量分配·其他', '%', 0, 100),
      CloudMapper.numericField(raw, 'afterEnergyThermalRate', 'energyBreakdown', '能量分配·空调', '%', 0, 100),
      CloudMapper.numericField(raw, 'afterEnergyTravelRate', 'energyBreakdown', '能量分配·行驶', '%', 0, 100),

      CloudMapper.numericField(raw, 'lFrontTyre', 'tireBar', '左前胎压', 'bar', 0.5, 100),
      CloudMapper.numericField(raw, 'rFrontTyre', 'tireBar', '右前胎压', 'bar', 0.5, 100),
      CloudMapper.numericField(raw, 'lRearTyre', 'tireBar', '左后胎压', 'bar', 0.5, 100),
      CloudMapper.numericField(raw, 'rRearTyre', 'tireBar', '右后胎压', 'bar', 0.5, 100),
      CloudMapper.numericField(raw, 'lFrontTyreTemp', 'tireTemp', '左前胎温', '°C', -50, 150),
      CloudMapper.numericField(raw, 'rFrontTyreTemp', 'tireTemp', '右前胎温', '°C', -50, 150),
      CloudMapper.numericField(raw, 'lRearTyreTemp', 'tireTemp', '左后胎温', '°C', -50, 150),
      CloudMapper.numericField(raw, 'rRearTyreTemp', 'tireTemp', '右后胎温', '°C', -50, 150),

      CloudMapper.seatField(raw, 'lSeatHeatingState2', '左后座椅加热'),
      CloudMapper.seatField(raw, 'lSeatVentilateState2', '左后座椅通风'),
      CloudMapper.seatField(raw, 'mSeatHeatingState2', '中排座椅加热'),
      CloudMapper.seatField(raw, 'mSeatVentilateState2', '中排座椅通风'),
      CloudMapper.seatField(raw, 'rSeatHeatingState2', '右后座椅加热'),
      CloudMapper.seatField(raw, 'rSeatVentilateState2', '右后座椅通风'),

      CloudMapper.rawField(raw, 'frontLeftWindowState', 'pendingBody', '左前车窗', ''),
      CloudMapper.rawField(raw, 'frontRightWindowState', 'pendingBody', '右前车窗', ''),
      CloudMapper.rawField(raw, 'backLeftWindowState', 'pendingBody', '左后车窗', ''),
      CloudMapper.rawField(raw, 'backRightWindowState', 'pendingBody', '右后车窗', ''),
      CloudMapper.rawField(raw, 'sunshadeOpening', 'pendingBody', '遮阳帘开度', '%'),
      CloudMapper.rawField(raw, 'sunshadeMoveState', 'pendingBody', '遮阳帘动作状态', ''),
      CloudMapper.rawField(raw, 'fWinHeatingState', 'pendingBody', '前风挡加热', ''),
      CloudMapper.rawField(raw, 'rWinHeatingState', 'pendingBody', '后风挡加热', ''),
      CloudMapper.rawField(raw, 'rearviewMirrorHeatingState', 'pendingBody', '后视镜加热', ''),
      CloudMapper.rawField(raw, 'frontTrunkState', 'pendingBody', '前备箱', ''),
      CloudMapper.rawField(raw, 'gloveBoxState', 'pendingBody', '手套箱', ''),
      CloudMapper.rawField(raw, 'trunkLock', 'pendingBody', '后备箱锁', ''),
      CloudMapper.rawField(raw, 'liftgateOperateState', 'pendingBody', '尾门动作状态', ''),
      CloudMapper.rawField(raw, 'carSpoilerState', 'pendingBody', '尾翼状态', ''),
      CloudMapper.rawField(raw, 'engineState', 'pendingBody', '发动机', ''),
      CloudMapper.rawField(raw, 'airPur', 'pendingBody', '空气净化', ''),

      CloudMapper.rawField(raw, 'chargingFlag', 'pendingCharging', '充电状态', ''),
      CloudMapper.rawField(raw, 'chargingGun', 'pendingCharging', '充电枪', ''),
      CloudMapper.rawField(raw, 'chargingGunDc', 'pendingCharging', '直流充电枪', ''),
      CloudMapper.rawField(raw, 'chargingStationCurrent', 'pendingCharging', '充电桩电流', 'A'),
      CloudMapper.rawField(raw, 'chargingStationVoltage', 'pendingCharging', '充电桩电压', 'V'),
      CloudMapper.rawField(raw, 'bmsState', 'pendingCharging', '电池状态', ''),
      CloudMapper.rawField(raw, 'totalVoltage', 'pendingCharging', '总电压', 'V'),
      CloudMapper.rawField(raw, 'totalCurrent', 'pendingCharging', '总电流', 'A'),
      CloudMapper.rawField(raw, 'batteryPackInsulation', 'pendingCharging', '电池包绝缘电阻', ''),

      CloudMapper.rawField(raw, 'averageElectricityNew', 'pendingEnergy', '平均电耗(原始精度)', 'kWh/100km'),
      CloudMapper.rawField(raw, 'averageFuelRev', 'pendingEnergy', '平均油耗(增程)', 'L/100km'),
      CloudMapper.rawField(raw, 'averageFuelRevNew', 'pendingEnergy', '平均油耗(增程,原始精度)', 'L/100km'),
      CloudMapper.rawField(raw, 'avgEnergyLoss', 'pendingEnergy', '平均能量损耗', 'kWh/100km'),
      CloudMapper.rawField(raw, 'comprehensiveMileage', 'pendingEnergy', '综合续航', 'km'),
      CloudMapper.rawField(raw, 'comprehensiveMileageCltc', 'pendingEnergy', '综合续航·CLTC', 'km'),
      CloudMapper.rawField(raw, 'comprehensiveMileageWltc', 'pendingEnergy', '综合续航·WLTC', 'km'),
      CloudMapper.rawField(raw, 'oilOdometer', 'pendingEnergy', '燃油里程', 'km'),
      CloudMapper.rawField(raw, 'electricitymileage', 'pendingEnergy', '纯电续航(旧口径)', 'km'),
      CloudMapper.rawField(raw, 'electricitymileageCltc', 'pendingEnergy', '纯电续航·CLTC(旧口径)', 'km'),
      CloudMapper.rawField(raw, 'electricitymileageWltc', 'pendingEnergy', '纯电续航·WLTC(旧口径)', 'km'),
      CloudMapper.rawField(raw, 'fuelMileage', 'pendingEnergy', '燃油续航(旧口径)', 'km'),
      CloudMapper.rawField(raw, 'fuelMileageCltc', 'pendingEnergy', '燃油续航·CLTC(旧口径)', 'km'),
      CloudMapper.rawField(raw, 'fuelMileageWltc', 'pendingEnergy', '燃油续航·WLTC(旧口径)', 'km'),

      CloudMapper.rawField(raw, 'carExecuteTime', 'pendingSystem', '指令执行时间', ''),
      CloudMapper.rawField(raw, 'carReadyId', 'pendingSystem', '车辆就绪ID', ''),
      CloudMapper.rawField(raw, 'carReadyStatus', 'pendingSystem', '车辆就绪状态', ''),
      CloudMapper.rawField(raw, 'conditionTypeFlag', 'pendingSystem', '车况类型标记', ''),
      CloudMapper.rawField(raw, 'powerOnCountingStatus', 'pendingSystem', '上电计时状态', ''),

      CloudMapper.rawField(raw, 'carAntiTheftState', 'pendingSecurity', '防盗状态', ''),
      CloudMapper.rawField(raw, 'sentinelMode', 'pendingSecurity', '哨兵模式', '')
    ];
  }

  private static seatField(raw: JsonObject, key: string, label: string): TelemetryField {
    return CloudMapper.enumField(raw, key, 'rearSeats', label,
      [['0', '关闭'], ['1', '一档'], ['2', '二档'], ['3', '三档']]);
  }

  private static enumField(
    raw: JsonObject,
    key: string,
    group: string,
    label: string,
    mappings: string[][],
    fallbackToRaw: boolean = false
  ): TelemetryField {
    const rawValue: string | undefined = CloudMapper.text(raw, key);
    let value: string | undefined = undefined;
    if (rawValue !== undefined) {
      for (let i = 0; i < mappings.length; i++) {
        if (mappings[i][0] === rawValue) {
          value = mappings[i][1];
          break;
        }
      }
      if (value === undefined && fallbackToRaw) {
        value = rawValue;
      }
    }
    return { key: key, group: group, label: label, value: value, unit: '' };
  }

  private static numericField(
    raw: JsonObject,
    key: string,
    group: string,
    label: string,
    unit: string,
    min: number,
    max: number,
    grouped: boolean = false
  ): TelemetryField {
    const value: number | undefined = CloudMapper.number(raw, key);
    let formatted: string | undefined = undefined;
    if (value !== undefined && value >= min && value <= max) {
      formatted = grouped ? CloudMapper.groupedNumber(value) : compactNumber(value);
    }
    return { key: key, group: group, label: label, value: formatted, unit: unit };
  }

  private static rawField(
    raw: JsonObject,
    key: string,
    group: string,
    label: string,
    unit: string
  ): TelemetryField {
    return {
      key: key,
      group: group,
      label: label,
      value: CloudMapper.text(raw, key),
      unit: unit
    };
  }

  private static groupedNumber(value: number): string {
    return value % 1 === 0 ? formatNumber(value) : compactNumber(value);
  }

  private static acPowerValue(raw: JsonObject): string | undefined {
    const current: number | undefined = CloudMapper.number(raw, 'acCurrent');
    const voltage: number | undefined = CloudMapper.number(raw, 'acVoltage');
    if (current !== undefined && voltage !== undefined &&
      current >= 0 && current <= 2000 && voltage >= 0 && voltage <= 2000) {
      const power: number = current <= 0 || voltage <= 0 ? 0 : current * voltage / 1000;
      return compactNumber(power);
    }
    const direct: number | undefined = CloudMapper.number(raw, 'acPower');
    if (direct !== undefined && direct >= 0 && direct <= 1000) {
      return compactNumber(direct);
    }
    return undefined;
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
