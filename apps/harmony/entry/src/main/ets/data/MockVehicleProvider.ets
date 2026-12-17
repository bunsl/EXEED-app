import {
  BatteryState,
  ChargingSchedule,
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
    capabilities: ['status.read', 'location.read'],
    reportedAt: isoSecondsAgo(95),
    telemetry: demoTelemetry()
  };
  return status;
}

function demoTelemetry(): TelemetryField[] {
  return [
    demoField('vcuFuelMileage', 'range', '燃油续航', '978', 'km'),
    demoField('vcuElectricitymileageCltc', 'range', '纯电续航·CLTC', '210', 'km'),
    demoField('vcuElectricitymileageWltc', 'range', '纯电续航·WLTC', '175', 'km'),
    demoField('vcuFuelMileageCltc', 'range', '燃油续航·CLTC', '1,020', 'km'),
    demoField('vcuFuelMileageWltc', 'range', '燃油续航·WLTC', '890', 'km'),
    demoField('odometer', 'drive', '总里程', '28,540', 'km'),
    demoField('gearState', 'drive', '挡位', 'P', ''),
    demoField('speedCar', 'drive', '车速', '0', 'km/h'),
    demoField('hVoltageState', 'drive', '高压系统状态', '接通', ''),
    demoField('electricityCall', 'drive', '电量提醒标记', '正常', ''),
    demoField('chargingCoverState', 'chargingInput', '充电口状态', '打开', ''),
    demoField('acCurrent', 'chargingInput', '交流充电电流', '16', 'A'),
    demoField('acVoltage', 'chargingInput', '交流充电电压', '220', 'V'),
    demoField('acPower', 'chargingInput', '慢充功率', '3.5', 'kW'),
    demoField('averageElectricity', 'efficiency', '平均电耗', '16.8', 'kWh/100km'),
    demoField('averageFuel', 'efficiency', '平均油耗', '6.4', 'L/100km'),
    demoField('afterChargingMileage', 'sinceCharge', '充电后行驶里程', '186', 'km'),
    demoField('afterChargingAverageEnergy', 'sinceCharge', '充电后平均电耗', '15.9', 'kWh/100km'),
    demoField('afterChargingAverageSpeed', 'sinceCharge', '充电后平均车速', '38', 'km/h'),
    demoField('afterAddOilMileage', 'sinceRefuel', '加油后行驶里程', '642', 'km'),
    demoField('afterAddOilAverageEnergy', 'sinceRefuel', '加油后平均能耗', '6.8', 'L/100km'),
    demoField('afterAddOilAverageSpeed', 'sinceRefuel', '加油后平均车速', '55', 'km/h'),
    demoField('afterEnergyLowVoltageRate', 'energyBreakdown', '能量分配·低压', '8', '%'),
    demoField('afterEnergyOtherRate', 'energyBreakdown', '能量分配·其他', '5', '%'),
    demoField('afterEnergyThermalRate', 'energyBreakdown', '能量分配·空调', '18', '%'),
    demoField('afterEnergyTravelRate', 'energyBreakdown', '能量分配·行驶', '69', '%'),
    demoField('lFrontTyre', 'tireBar', '左前胎压', '2.4', 'bar'),
    demoField('rFrontTyre', 'tireBar', '右前胎压', '2.4', 'bar'),
    demoField('lRearTyre', 'tireBar', '左后胎压', '2.4', 'bar'),
    demoField('rRearTyre', 'tireBar', '右后胎压', '2.3', 'bar'),
    demoField('lFrontTyreTemp', 'tireTemp', '左前胎温', '31', '°C'),
    demoField('rFrontTyreTemp', 'tireTemp', '右前胎温', '32', '°C'),
    demoField('lRearTyreTemp', 'tireTemp', '左后胎温', '30', '°C'),
    demoField('rRearTyreTemp', 'tireTemp', '右后胎温', '31', '°C'),
    demoField('lSeatHeatingState2', 'rearSeats', '左后座椅加热', '关闭', ''),
    demoField('lSeatVentilateState2', 'rearSeats', '左后座椅通风', '一档', ''),
    demoField('mSeatHeatingState2', 'rearSeats', '中排座椅加热', '关闭', ''),
    demoField('mSeatVentilateState2', 'rearSeats', '中排座椅通风', '二档', ''),
    demoField('rSeatHeatingState2', 'rearSeats', '右后座椅加热', '一档', ''),
    demoField('rSeatVentilateState2', 'rearSeats', '右后座椅通风', '关闭', ''),
    demoField('frontLeftWindowState', 'pendingBody', '左前车窗', '0', ''),
    demoField('frontRightWindowState', 'pendingBody', '右前车窗', '0', ''),
    demoField('backLeftWindowState', 'pendingBody', '左后车窗', '0', ''),
    demoField('backRightWindowState', 'pendingBody', '右后车窗', '0', ''),
    demoField('sunshadeOpening', 'pendingBody', '遮阳帘开度', '0', '%'),
    demoField('sunshadeMoveState', 'pendingBody', '遮阳帘动作状态', '0', ''),
    demoField('fWinHeatingState', 'pendingBody', '前风挡加热', '0', ''),
    demoField('rWinHeatingState', 'pendingBody', '后风挡加热', '0', ''),
    demoField('rearviewMirrorHeatingState', 'pendingBody', '后视镜加热', '0', ''),
    demoField('frontTrunkState', 'pendingBody', '前备箱', '0', ''),
    demoField('gloveBoxState', 'pendingBody', '手套箱', '0', ''),
    demoField('trunkLock', 'pendingBody', '后备箱锁', '0', ''),
    demoField('liftgateOperateState', 'pendingBody', '尾门动作状态', '0', ''),
    demoField('carSpoilerState', 'pendingBody', '尾翼状态', '0', ''),
    demoField('engineState', 'pendingBody', '发动机', '0', ''),
    demoField('airPur', 'pendingBody', '空气净化', '0', ''),
    demoField('chargingFlag', 'pendingCharging', '充电状态', '0', ''),
    demoField('chargingGun', 'pendingCharging', '充电枪', '1', ''),
    demoField('chargingGunDc', 'pendingCharging', '直流充电枪', '0', ''),
    demoField('chargingStationCurrent', 'pendingCharging', '充电桩电流', '0', 'A'),
    demoField('chargingStationVoltage', 'pendingCharging', '充电桩电压', '0', 'V'),
    demoField('bmsState', 'pendingCharging', '电池状态', '0', ''),
    demoField('totalVoltage', 'pendingCharging', '总电压', '398.4', 'V'),
    demoField('totalCurrent', 'pendingCharging', '总电流', '12.6', 'A'),
    demoField('batteryPackInsulation', 'pendingCharging', '电池包绝缘电阻', '0', ''),
    demoField('averageElectricityNew', 'pendingEnergy', '平均电耗(原始精度)', '16.82', 'kWh/100km'),
    demoField('averageFuelRev', 'pendingEnergy', '平均油耗(增程)', '6.4', 'L/100km'),
    demoField('averageFuelRevNew', 'pendingEnergy', '平均油耗(增程,原始精度)', '6.38', 'L/100km'),
    demoField('avgEnergyLoss', 'pendingEnergy', '平均能量损耗', '0.8', 'kWh/100km'),
    demoField('comprehensiveMileage', 'pendingEnergy', '综合续航', '1180', 'km'),
    demoField('comprehensiveMileageCltc', 'pendingEnergy', '综合续航·CLTC', '1230', 'km'),
    demoField('comprehensiveMileageWltc', 'pendingEnergy', '综合续航·WLTC', '1105', 'km'),
    demoField('oilOdometer', 'pendingEnergy', '燃油里程', '2100', 'km'),
    demoField('electricitymileage', 'pendingEnergy', '纯电续航(旧口径)', '202', 'km'),
    demoField('electricitymileageCltc', 'pendingEnergy', '纯电续航·CLTC(旧口径)', '210', 'km'),
    demoField('electricitymileageWltc', 'pendingEnergy', '纯电续航·WLTC(旧口径)', '175', 'km'),
    demoField('fuelMileage', 'pendingEnergy', '燃油续航(旧口径)', '978', 'km'),
    demoField('fuelMileageCltc', 'pendingEnergy', '燃油续航·CLTC(旧口径)', '1020', 'km'),
    demoField('fuelMileageWltc', 'pendingEnergy', '燃油续航·WLTC(旧口径)', '890', 'km'),
    demoField('carExecuteTime', 'pendingSystem', '指令执行时间', '0', ''),
    demoField('carReadyId', 'pendingSystem', '车辆就绪ID', '0', ''),
    demoField('carReadyStatus', 'pendingSystem', '车辆就绪状态', '0', ''),
    demoField('conditionTypeFlag', 'pendingSystem', '车况类型标记', '0', ''),
    demoField('powerOnCountingStatus', 'pendingSystem', '上电计时状态', '0', ''),
    demoField('carAntiTheftState', 'pendingSecurity', '防盗状态', '0', ''),
    demoField('sentinelMode', 'pendingSecurity', '哨兵模式', '0', '')
  ];
}

function demoField(
  key: string,
  group: string,
  label: string,
  value: string,
  unit: string
): TelemetryField {
  return { key: key, group: group, label: label, value: value, unit: unit };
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
