import { FeatureTabData } from '../data/FeatureTabs';
import { MOCK_STATUS, MOCK_VEHICLE } from '../data/MockVehicleProvider';
import {
  ChargingSchedule,
  TelemetryField,
  VehicleStatus,
  VehicleSummary,
  WindowsState
} from '../model/Vehicle';
import { DARK_THEME, ThemePalette } from '../theme/Theme';
import { compactNumber, formatNumber, kpaToBar, relativeTime } from '../util/Format';

enum ValueTone {
  NORMAL = 'normal',
  MUTED = 'muted',
  ACCENT = 'accent',
  BLUE = 'blue',
  WARN = 'warn'
}

class MetricSpec {
  label: string;
  value: string;
  unit: string;
  tone: ValueTone;

  constructor(label: string, value: string, unit: string, tone: ValueTone) {
    this.label = label;
    this.value = value;
    this.unit = unit;
    this.tone = tone;
  }
}

class DetailSpec {
  label: string;
  value: string;
  tone: ValueTone;

  constructor(label: string, value: string, tone: ValueTone) {
    this.label = label;
    this.value = value;
    this.tone = tone;
  }
}

class CapabilitySpec {
  label: string;
  detail: string;
  available: boolean;

  constructor(label: string, detail: string, available: boolean) {
    this.label = label;
    this.detail = detail;
    this.available = available;
  }
}

function lockValueText(value: boolean | undefined): string {
  if (value === undefined) {
    return '未知';
  }
  return value ? '已锁定' : '未锁定';
}

function lockValueTone(value: boolean | undefined): ValueTone {
  if (value === undefined) {
    return ValueTone.MUTED;
  }
  return value ? ValueTone.ACCENT : ValueTone.WARN;
}

function boolValueText(value: boolean | undefined, trueText: string, falseText: string): string {
  if (value === undefined) {
    return '未知';
  }
  return value ? trueText : falseText;
}

function boolValueTone(value: boolean | undefined): ValueTone {
  if (value === undefined) {
    return ValueTone.MUTED;
  }
  return value ? ValueTone.ACCENT : ValueTone.NORMAL;
}

function warningValueTone(value: boolean | undefined): ValueTone {
  if (value === undefined) {
    return ValueTone.MUTED;
  }
  return value ? ValueTone.WARN : ValueTone.ACCENT;
}

function doorValueText(value: string | undefined): string {
  if (value === undefined) {
    return '未知';
  }
  if (value === 'closed') {
    return '关闭';
  }
  if (value === 'open') {
    return '开启';
  }
  return value;
}

function trunkValueText(value: string | undefined): string {
  if (value === undefined) {
    return '未知';
  }
  if (value === 'closed') {
    return '已关';
  }
  if (value === 'open') {
    return '开启';
  }
  return value;
}

function trunkValueTone(value: string | undefined): ValueTone {
  if (value === 'closed') {
    return ValueTone.ACCENT;
  }
  if (value === 'open') {
    return ValueTone.WARN;
  }
  return ValueTone.MUTED;
}

function percentValueText(value: number | undefined): string {
  if (value === undefined) {
    return '未知';
  }
  return `${value}%`;
}

function socValueText(value: number | undefined): string {
  if (value === undefined) {
    return '--';
  }
  return `${value}%`;
}

function numberValueText(value: number | undefined): string {
  if (value === undefined) {
    return '--';
  }
  return compactNumber(value);
}

function integerValueText(value: number | undefined): string {
  if (value === undefined) {
    return '--';
  }
  return formatNumber(value);
}

function plainNumberValueText(value: number | undefined): string {
  if (value === undefined) {
    return '--';
  }
  return `${value}`;
}

function optionalIntegerText(value: number | undefined): string {
  if (value === undefined) {
    return '未知';
  }
  return `${value}`;
}

function stringOr(value: string | undefined, fallback: string): string {
  if (value === undefined) {
    return fallback;
  }
  return value;
}

function numberWithUnitText(value: number | undefined, unit: string): string {
  if (value === undefined) {
    return '未知';
  }
  return `${value} ${unit}`;
}

function seatValueText(value: number | undefined): string {
  if (value === undefined) {
    return '未知';
  }
  if (value === 0) {
    return '关闭';
  }
  return `${value} 档`;
}

function tireValueText(value: number | undefined, unit: string): string {
  if (value === undefined) {
    return '--';
  }
  if (unit === 'kpa') {
    return kpaToBar(value);
  }
  return compactNumber(value);
}

function tireValueTone(value: number | undefined): ValueTone {
  return value === undefined ? ValueTone.MUTED : ValueTone.NORMAL;
}

function sunroofValueText(value: number | undefined): string {
  if (value === undefined) {
    return '未知';
  }
  if (value === 0) {
    return '关闭';
  }
  return `${value}%`;
}

function onlineValueText(value: boolean | undefined): string {
  if (value === undefined) {
    return '未知';
  }
  return value ? '在线' : '离线';
}

function onlineValueTone(value: boolean | undefined): ValueTone {
  if (value === undefined) {
    return ValueTone.MUTED;
  }
  return value ? ValueTone.ACCENT : ValueTone.WARN;
}

function remainingValueText(value: number | undefined): string {
  if (value === undefined) {
    return '未知';
  }
  if (value >= 60) {
    return `${Math.floor(value / 60)} 小时 ${value % 60} 分`;
  }
  return `${value} 分钟`;
}

function kwhValueText(value: number | undefined): string {
  if (value === undefined) {
    return '未知';
  }
  return `${compactNumber(value)} kWh`;
}

function chargingValueText(charging: boolean | undefined, plugged: boolean | undefined): string {
  if (charging === true) {
    return '充电中';
  }
  if (plugged === true) {
    return '已插枪 · 未充电';
  }
  if (plugged === false) {
    return '未插枪';
  }
  if (charging === false) {
    return '未充电';
  }
  return '状态未知';
}

function chargingValueTone(charging: boolean | undefined, plugged: boolean | undefined): ValueTone {
  if (charging === true) {
    return ValueTone.ACCENT;
  }
  if (charging === undefined && plugged === undefined) {
    return ValueTone.MUTED;
  }
  return ValueTone.NORMAL;
}

function alarmValueText(value: boolean | undefined): string {
  if (value === undefined) {
    return '未知';
  }
  return value ? '告警中' : '无告警';
}

function alarmValueTone(value: boolean | undefined): ValueTone {
  if (value === undefined) {
    return ValueTone.MUTED;
  }
  return value ? ValueTone.WARN : ValueTone.NORMAL;
}

function scheduleValueText(schedule: ChargingSchedule | undefined): string {
  if (schedule === undefined) {
    return '未知';
  }
  if (!schedule.enabled) {
    return '未启用';
  }
  return `${schedule.startTime} · ${schedule.repeat}`;
}

function relativeOr(value: string | undefined, fallback: string): string {
  if (value === undefined) {
    return fallback;
  }
  return relativeTime(value);
}

function windowsHaveUnknown(windows: WindowsState): boolean {
  return windows.frontLeft === undefined ||
    windows.frontRight === undefined ||
    windows.rearLeft === undefined ||
    windows.rearRight === undefined;
}

function openWindowCount(windows: WindowsState): number {
  let count: number = 0;
  if (windows.frontLeft !== undefined && windows.frontLeft > 0) {
    count++;
  }
  if (windows.frontRight !== undefined && windows.frontRight > 0) {
    count++;
  }
  if (windows.rearLeft !== undefined && windows.rearLeft > 0) {
    count++;
  }
  if (windows.rearRight !== undefined && windows.rearRight > 0) {
    count++;
  }
  return count;
}

function kpaText(value: number | undefined): string {
  if (value === undefined) {
    return '未知';
  }
  return `${compactNumber(value)} kPa`;
}

function telemetryMetrics(status: VehicleStatus, groups: string[]): MetricSpec[] {
  const metrics: MetricSpec[] = [];
  for (let i = 0; i < status.telemetry.length; i++) {
    const field: TelemetryField = status.telemetry[i];
    if (groups.indexOf(field.group) < 0) {
      continue;
    }
    const unit: string = field.unit;
    const value: string = field.value !== undefined
      ? field.value
      : (unit.length > 0 ? '--' : '未知');
    const tone: ValueTone = field.value !== undefined ? ValueTone.NORMAL : ValueTone.MUTED;
    metrics.push(new MetricSpec(field.label, value, unit, tone));
  }
  return metrics;
}

function telemetryDisplay(status: VehicleStatus, key: string): string {
  for (let i = 0; i < status.telemetry.length; i++) {
    const field: TelemetryField = status.telemetry[i];
    if (field.key === key) {
      if (field.value === undefined) {
        return field.unit.length > 0 ? '--' : '未知';
      }
      return field.unit.length > 0 ? `${field.value} ${field.unit}` : field.value;
    }
  }
  return '未知';
}

function telemetryDetails(status: VehicleStatus, groups: string[]): DetailSpec[] {
  const rows: DetailSpec[] = [];
  for (let i = 0; i < status.telemetry.length; i++) {
    const field: TelemetryField = status.telemetry[i];
    if (groups.indexOf(field.group) < 0) {
      continue;
    }
    const value: string = field.value !== undefined
      ? field.value
      : (field.unit.length > 0 ? '--' : '未知');
    const display: string = field.unit.length > 0 ? `${value} ${field.unit}` : value;
    const tone: ValueTone = field.value !== undefined ? ValueTone.NORMAL : ValueTone.MUTED;
    rows.push(new DetailSpec(field.label, display, tone));
  }
  return rows;
}

@Component
export struct FeatureView {
  @StorageProp('themePalette') palette: ThemePalette = DARK_THEME;
  @Require @Prop tab: FeatureTabData;
  @Require @Prop iconRes: Resource;
  @Prop status: VehicleStatus = MOCK_STATUS;
  @Prop vehicle: VehicleSummary = MOCK_VEHICLE;

  private toneColor(tone: ValueTone): string {
    if (tone === ValueTone.MUTED) {
      return this.palette.textMuted;
    }
    if (tone === ValueTone.ACCENT) {
      return this.palette.accent;
    }
    if (tone === ValueTone.BLUE) {
      return this.palette.accentBlue;
    }
    if (tone === ValueTone.WARN) {
      return this.palette.warn;
    }
    return this.palette.textPrimary;
  }

  private windowSummary(): string {
    if (windowsHaveUnknown(this.status.windows)) {
      return '未知';
    }
    const open: number = openWindowCount(this.status.windows);
    return open === 0 ? '全关' : `${open} 扇未关`;
  }

  private windowReportSummary(): string {
    if (windowsHaveUnknown(this.status.windows)) {
      return '状态未知';
    }
    const open: number = openWindowCount(this.status.windows);
    return open === 0 ? '车窗全关' : `${open} 扇车窗未关`;
  }

  private windowTone(): ValueTone {
    if (windowsHaveUnknown(this.status.windows)) {
      return ValueTone.MUTED;
    }
    return openWindowCount(this.status.windows) === 0 ? ValueTone.ACCENT : ValueTone.WARN;
  }

  private tireUnitLabel(): string {
    return this.status.tires.unit === 'kpa' ? 'bar' : this.status.tires.unit;
  }

  private hasCapability(name: string): boolean {
    return this.status.capabilities.indexOf(name) >= 0;
  }

  private hasCoordinates(): boolean {
    return this.status.location.lat !== undefined && this.status.location.lng !== undefined;
  }

  private coordinateText(): string {
    const lat: number | undefined = this.status.location.lat;
    const lng: number | undefined = this.status.location.lng;
    if (lat === undefined || lng === undefined) {
      return '未提供';
    }
    return `${lat.toFixed(4)}, ${lng.toFixed(4)}`;
  }

  private locationSubtitle(): string {
    const parking: string | undefined = this.status.location.parkingSpot;
    if (parking !== undefined) {
      return parking;
    }
    const updatedAt: string | undefined = this.status.location.updatedAt;
    if (updatedAt !== undefined) {
      return `更新于 ${relativeTime(updatedAt)}`;
    }
    return '只读位置';
  }

  private progressWidth(soc: number | undefined): string {
    if (soc === undefined) {
      return '0%';
    }
    const safe: number = Math.min(100, Math.max(0, soc));
    return `${safe}%`;
  }

  @Builder
  headerCard() {
    Column() {
      Row() {
        Row() {
          SymbolGlyph(this.iconRes)
            .fontSize(24)
            .fontColor([this.palette.accent])
        }
        .width(46)
        .height(46)
        .borderRadius(15)
        .backgroundColor(this.palette.accentSoft)
        .border({ width: 1, color: this.palette.accentBorder })
        .justifyContent(FlexAlign.Center)

        Column({ space: 2 }) {
          Text(this.tab.eyebrow)
            .fontSize(10)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.textMuted)
            .letterSpacing(1)
          Text(this.tab.title)
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.palette.textPrimary)
        }
        .alignItems(HorizontalAlign.Start)
        .margin({ left: 12 })
        .layoutWeight(1)

        Text(this.tab.phase)
          .fontSize(9.5)
          .fontFamily('monospace')
          .fontColor(this.palette.accent)
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .backgroundColor(this.palette.accentSoft)
          .border({ width: 1, color: this.palette.accentBorder })
          .borderRadius(100)
          .maxLines(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(this.tab.description)
        .fontSize(12.5)
        .fontColor(this.palette.textMuted)
        .lineHeight(21)
        .margin({ top: 14 })
    }
    .width('100%')
    .padding(18)
    .borderRadius(24)
    .backgroundColor(this.palette.surface)
    .border({ width: 1, color: this.palette.line })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  sourcePill() {
    Text(this.status.sample ? '演示数据 · 未连接云端' : '云端数据 · 只读')
      .fontSize(10.5)
      .fontColor(this.palette.accent)
      .padding({ left: 10, right: 10, top: 4, bottom: 4 })
      .backgroundColor(this.palette.accentSoft)
      .border({ width: 1, color: this.palette.accentBorder })
      .borderRadius(100)
  }

  @Builder
  notice() {
    Row({ space: 8 }) {
      SymbolGlyph($r('sys.symbol.info_circle'))
        .fontSize(16)
        .fontColor([this.palette.accent])
        .margin({ top: 1 })
      Text('当前阶段只开放只读车况；未确认字段显示为未知，写操作与未验证能力保持关闭。')
        .fontSize(11)
        .fontColor(this.palette.textMuted)
        .lineHeight(17)
        .layoutWeight(1)
    }
    .width('100%')
    .padding(12)
    .borderRadius(14)
    .backgroundColor(this.palette.noticeBg)
    .border({ width: 1, color: this.palette.accentBorder })
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  sectionTitle(title: string, subtitle: string) {
    Column({ space: 2 }) {
      Text(title)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.palette.textPrimary)
      if (subtitle.length > 0) {
        Text(subtitle)
          .fontSize(11)
          .fontColor(this.palette.textMuted)
          .lineHeight(16)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  metricTile(metric: MetricSpec) {
    Column() {
      Text(metric.label)
        .fontSize(11)
        .fontColor(this.palette.textMuted)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Row() {
        Text(metric.value)
          .fontSize(21)
          .fontWeight(FontWeight.Bold)
          .fontFamily('monospace')
          .fontColor(this.toneColor(metric.tone))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (metric.unit.length > 0) {
          Text(metric.unit)
            .fontSize(10.5)
            .fontColor(this.palette.textMuted)
            .margin({ left: 4 })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)
    }
    .width('48.5%')
    .height(88)
    .padding(13)
    .borderRadius(18)
    .backgroundColor(this.palette.surface)
    .border({ width: 1, color: this.palette.line })
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.SpaceBetween)
    .margin({ bottom: 10 })
  }

  @Builder
  metricGrid(metrics: MetricSpec[]) {
    Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween, alignItems: ItemAlign.Start }) {
      ForEach(metrics, (metric: MetricSpec) => {
        this.metricTile(metric)
      }, (metric: MetricSpec) => metric.label)
    }
    .width('100%')
  }

  @Builder
  detailsCard(rows: DetailSpec[]) {
    Column() {
      ForEach(rows, (row: DetailSpec, index: number) => {
        Column() {
          if (index > 0) {
            Divider()
              .color(this.palette.line)
          }
          Row() {
            Text(row.label)
              .fontSize(11.5)
              .fontColor(this.palette.textMuted)
              .layoutWeight(1)
            Text(row.value)
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.toneColor(row.tone))
              .textAlign(TextAlign.End)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1.25)
              .margin({ left: 12 })
          }
          .width('100%')
          .padding({ top: 11, bottom: 11 })
          .alignItems(VerticalAlign.Top)
        }
        .width('100%')
      }, (row: DetailSpec) => row.label)
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 2, bottom: 2 })
    .borderRadius(18)
    .backgroundColor(this.palette.surface)
    .border({ width: 1, color: this.palette.line })
  }

  @Builder
  capabilityCard(items: CapabilitySpec[]) {
    Column() {
      ForEach(items, (item: CapabilitySpec, index: number) => {
        Column() {
          if (index > 0) {
            Divider()
              .color(this.palette.line)
          }
          Row({ space: 10 }) {
            Text(item.available ? '✓' : '○')
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(item.available ? this.palette.accent : this.palette.textFaint)
              .width(18)
              .margin({ top: 1 })
            Column({ space: 2 }) {
              Text(item.label)
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.palette.textPrimary)
              Text(item.detail)
                .fontSize(10.5)
                .fontColor(this.palette.textMuted)
                .lineHeight(15)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          .padding({ top: 11, bottom: 11 })
          .alignItems(VerticalAlign.Top)
        }
        .width('100%')
      }, (item: CapabilitySpec) => item.label)
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 2, bottom: 2 })
    .borderRadius(18)
    .backgroundColor(this.palette.surface)
    .border({ width: 1, color: this.palette.line })
  }

  @Builder
  emptyPanel(icon: Resource, title: string, message: string) {
    Row({ space: 11 }) {
      Row() {
        SymbolGlyph(icon)
          .fontSize(18)
          .fontColor([this.palette.accent])
      }
      .width(34)
      .height(34)
      .borderRadius(11)
      .backgroundColor(this.palette.accentSoft)
      .justifyContent(FlexAlign.Center)

      Column({ space: 3 }) {
        Text(title)
          .fontSize(12.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.palette.textPrimary)
        Text(message)
          .fontSize(11)
          .fontColor(this.palette.textMuted)
          .lineHeight(17)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding(14)
    .borderRadius(18)
    .backgroundColor(this.palette.noticeBg)
    .border({ width: 1, color: this.palette.accentBorder })
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  gatePanel(text: string) {
    Row({ space: 9 }) {
      SymbolGlyph($r('sys.symbol.lock_fill'))
        .fontSize(15)
        .fontColor([this.palette.textMuted])
        .margin({ top: 1 })
      Text(text)
        .fontSize(11)
        .fontColor(this.palette.textMuted)
        .lineHeight(17)
        .layoutWeight(1)
    }
    .width('100%')
    .padding(13)
    .borderRadius(16)
    .backgroundColor(this.palette.surface)
    .border({ width: 1, color: this.palette.line })
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  chargeProgressCard(soc: number | undefined) {
    Column() {
      Row() {
        Column({ space: 3 }) {
          Text('POWER BATTERY')
            .fontSize(10)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.textMuted)
            .letterSpacing(1)
          Text('动力电池')
            .fontSize(12.5)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.textPrimary)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text(socValueText(soc))
          .fontSize(30)
          .fontWeight(FontWeight.Bold)
          .fontFamily('monospace')
          .fontColor(soc === undefined ? this.palette.textMuted : this.palette.textPrimary)
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)

      Stack({ alignContent: Alignment.Start }) {
        Row() {
        }
        .width('100%')
        .height(9)
        .borderRadius(50)
        .backgroundColor(this.palette.surfaceHigh)

        if (soc !== undefined && soc > 0) {
          Row() {
          }
          .width(this.progressWidth(soc))
          .height(9)
          .borderRadius(50)
          .backgroundColor(this.palette.accent)
        }
      }
      .width('100%')
      .height(9)
      .margin({ top: 12 })

      Text(soc === undefined ? 'SOC 未提供' : `剩余电量 ${soc}%`)
        .fontSize(10.5)
        .fontColor(this.palette.textMuted)
        .margin({ top: 7 })
    }
    .width('100%')
    .padding(14)
    .borderRadius(18)
    .backgroundColor(this.palette.surface)
    .border({ width: 1, color: this.palette.line })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  controlPage() {
    Column({ space: 18 }) {
      Column({ space: 9 }) {
        this.sectionTitle('驾驶与里程', '总里程、挡位、车速与高压状态来自已确认的只读字段。')
        this.metricGrid(telemetryMetrics(this.status, ['drive']))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('车身状态', '')
        this.metricGrid([
          new MetricSpec('门锁', lockValueText(this.status.doors.locked), '', lockValueTone(this.status.doors.locked)),
          new MetricSpec('车窗', this.windowSummary(), '', this.windowTone()),
          new MetricSpec('后备箱', trunkValueText(this.status.doors.trunk), '', trunkValueTone(this.status.doors.trunk)),
          new MetricSpec(
            '天窗',
            sunroofValueText(this.status.sunroof.openPct),
            '',
            this.status.sunroof.openPct === undefined ? ValueTone.MUTED : ValueTone.NORMAL
          )
        ])
        this.detailsCard([
          new DetailSpec('左前门', doorValueText(this.status.doors.frontLeft), ValueTone.NORMAL),
          new DetailSpec('右前门', doorValueText(this.status.doors.frontRight), ValueTone.NORMAL),
          new DetailSpec('左后门', doorValueText(this.status.doors.rearLeft), ValueTone.NORMAL),
          new DetailSpec('右后门', doorValueText(this.status.doors.rearRight), ValueTone.NORMAL),
          new DetailSpec('前机舱', doorValueText(this.status.doors.hood), ValueTone.NORMAL),
          new DetailSpec('儿童锁', boolValueText(this.status.doors.childLock, '已启用', '未启用'), ValueTone.NORMAL),
          new DetailSpec('天窗遮阳帘', percentValueText(this.status.sunroof.shadePct), ValueTone.NORMAL)
        ])
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('空调与舒适', '')
        this.metricGrid([
          new MetricSpec('空调', boolValueText(this.status.climate.on, '开启', '关闭'), '', boolValueTone(this.status.climate.on)),
          new MetricSpec('设定温度', numberValueText(this.status.climate.targetTempC), '°C',
            this.status.climate.targetTempC === undefined ? ValueTone.MUTED : ValueTone.NORMAL),
          new MetricSpec('车内温度', numberValueText(this.status.climate.cabinTempC), '°C',
            this.status.climate.cabinTempC === undefined ? ValueTone.MUTED : ValueTone.NORMAL),
          new MetricSpec('车外温度', numberValueText(this.status.climate.outsideTempC), '°C',
            this.status.climate.outsideTempC === undefined ? ValueTone.MUTED : ValueTone.NORMAL)
        ])
        this.detailsCard([
          new DetailSpec('风量', numberWithUnitText(this.status.climate.fanLevel, '档'), ValueTone.NORMAL),
          new DetailSpec('模式', stringOr(this.status.climate.mode, '未知'), ValueTone.NORMAL),
          new DetailSpec('前挡除雾', boolValueText(this.status.climate.defrost, '开启', '关闭'), ValueTone.NORMAL),
          new DetailSpec('内循环', boolValueText(this.status.climate.recirculation, '开启', '关闭'), ValueTone.NORMAL),
          new DetailSpec('主驾座椅加热', seatValueText(this.status.climate.seatHeatDriver), ValueTone.NORMAL),
          new DetailSpec('主驾座椅通风', seatValueText(this.status.climate.seatVentDriver), ValueTone.NORMAL),
          new DetailSpec('副驾座椅加热', seatValueText(this.status.climate.seatHeatPassenger), ValueTone.NORMAL),
          new DetailSpec('副驾座椅通风', seatValueText(this.status.climate.seatVentPassenger), ValueTone.NORMAL),
          new DetailSpec('方向盘加热', boolValueText(this.status.climate.wheelHeat, '开启', '关闭'), ValueTone.NORMAL)
        ])
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('后排与中排座椅', '')
        this.metricGrid(telemetryMetrics(this.status, ['rearSeats']))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('轮胎与温度', 'bar 原字段与胎温；下方同时展示 kPa 原始胎压。')
        this.metricGrid(telemetryMetrics(this.status, ['tireBar', 'tireTemp']))
        this.detailsCard([
          new DetailSpec('胎压状态', boolValueText(this.status.tires.warning, '胎压告警', '正常'),
            warningValueTone(this.status.tires.warning)),
          new DetailSpec('告警车轮', stringOr(this.status.tires.warningWheel, '未知'), ValueTone.NORMAL),
          new DetailSpec('左前 kPa', kpaText(this.status.tires.fl), ValueTone.NORMAL),
          new DetailSpec('右前 kPa', kpaText(this.status.tires.fr), ValueTone.NORMAL),
          new DetailSpec('左后 kPa', kpaText(this.status.tires.rl), ValueTone.NORMAL),
          new DetailSpec('右后 kPa', kpaText(this.status.tires.rr), ValueTone.NORMAL)
        ])
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      this.gatePanel('锁车、解锁、车窗、空调和座椅等写操作尚未启用；本页只展示云端返回的只读状态。')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  chargingPage() {
    Column({ space: 18 }) {
      Column({ space: 9 }) {
        this.sectionTitle('电量与续航', '')
        this.chargeProgressCard(this.status.battery.soc)
        this.metricGrid([
          new MetricSpec('纯电续航', integerValueText(this.status.battery.rangeEvKm), 'km',
            this.status.battery.rangeEvKm === undefined ? ValueTone.MUTED : ValueTone.NORMAL),
          new MetricSpec('综合续航', integerValueText(this.status.battery.rangeTotalKm), 'km',
            this.status.battery.rangeTotalKm === undefined ? ValueTone.MUTED : ValueTone.NORMAL),
          new MetricSpec('油量', plainNumberValueText(this.status.battery.fuelPct), '%',
            this.status.battery.fuelPct === undefined ? ValueTone.MUTED : ValueTone.NORMAL),
          new MetricSpec('电池温度', numberValueText(this.status.battery.tempC), '°C',
            this.status.battery.tempC === undefined ? ValueTone.MUTED : ValueTone.NORMAL)
        ])
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('续航口径', '燃油原始续航，以及纯电 / 燃油的 CLTC、WLTC 口径。')
        this.metricGrid(telemetryMetrics(this.status, ['range']))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('充电口与交流输入', '充电口状态、交流电流电压与慢充功率。')
        this.metricGrid(telemetryMetrics(this.status, ['chargingInput']))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('充电状态', '')
        this.metricGrid([
          new MetricSpec('充电枪', boolValueText(this.status.charging.plugged, '已插枪', '未插枪'), '',
            boolValueTone(this.status.charging.plugged)),
          new MetricSpec('充电', boolValueText(this.status.charging.charging, '充电中', '未充电'), '',
            boolValueTone(this.status.charging.charging)),
          new MetricSpec('充电功率', numberValueText(this.status.charging.powerKw), 'kW',
            this.status.charging.powerKw === undefined ? ValueTone.MUTED : ValueTone.NORMAL),
          new MetricSpec('充电上限', plainNumberValueText(this.status.charging.limitPct), '%',
            this.status.charging.limitPct === undefined ? ValueTone.MUTED : ValueTone.NORMAL)
        ])
        this.detailsCard([
          new DetailSpec('本次充电', kwhValueText(this.status.charging.sessionKwh), ValueTone.NORMAL),
          new DetailSpec('预计剩余', remainingValueText(this.status.charging.remainMinutes), ValueTone.NORMAL),
          new DetailSpec('电池预热', boolValueText(this.status.charging.batteryPreheat, '开启', '关闭'), ValueTone.NORMAL),
          new DetailSpec('充电预约', scheduleValueText(this.status.charging.schedule), ValueTone.NORMAL)
        ])
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('电池健康', '')
        this.metricGrid([
          new MetricSpec('SOH', numberValueText(this.status.battery.sohPct), '%',
            this.status.battery.sohPct === undefined ? ValueTone.MUTED : ValueTone.NORMAL),
          new MetricSpec('循环次数', plainNumberValueText(this.status.battery.cycles), '次',
            this.status.battery.cycles === undefined ? ValueTone.MUTED : ValueTone.NORMAL),
          new MetricSpec('12V 电压', numberValueText(this.status.battery.auxVoltage12v), 'V',
            this.status.battery.auxVoltage12v === undefined ? ValueTone.MUTED : ValueTone.NORMAL),
          new MetricSpec(
            '充电状态',
            chargingValueText(this.status.charging.charging, this.status.charging.plugged),
            '',
            chargingValueTone(this.status.charging.charging, this.status.charging.plugged)
          )
        ])
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      this.gatePanel('充电启停、上限、预约和电池预热等写操作尚未启用；本页只展示云端返回的充电状态。')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  reportPage() {
    Column({ space: 18 }) {
      Column({ space: 9 }) {
        this.sectionTitle('当前快照', '基于本次车辆数据生成的只读体检，不包含历史行程评分。')
        this.metricGrid([
          new MetricSpec(
            '动力电池',
            plainNumberValueText(this.status.battery.soc),
            '%',
            this.status.battery.soc === undefined
              ? ValueTone.MUTED
              : (this.status.battery.soc < 20 ? ValueTone.WARN : ValueTone.NORMAL)
          ),
          new MetricSpec('纯电续航', integerValueText(this.status.battery.rangeEvKm), 'km',
            this.status.battery.rangeEvKm === undefined ? ValueTone.MUTED : ValueTone.NORMAL),
          new MetricSpec('胎压', boolValueText(this.status.tires.warning, '告警', '正常'), '',
            warningValueTone(this.status.tires.warning)),
          new MetricSpec('门锁', lockValueText(this.status.doors.locked), '',
            lockValueTone(this.status.doors.locked))
        ])
        this.detailsCard([
          new DetailSpec('车窗', this.windowReportSummary(), ValueTone.NORMAL),
          new DetailSpec('充电', chargingValueText(this.status.charging.charging, this.status.charging.plugged),
            ValueTone.NORMAL),
          new DetailSpec('数据来源', this.status.sample ? '演示数据' : '云端只读', ValueTone.NORMAL),
          new DetailSpec('数据更新时间', relativeTime(this.status.updatedAt), ValueTone.NORMAL),
          new DetailSpec('车辆数据时间', relativeOr(this.status.lastSeenAt, '未提供'), ValueTone.NORMAL),
          new DetailSpec('最后上报时间', relativeOr(this.status.reportedAt, '未提供'), ValueTone.NORMAL),
          new DetailSpec('累计里程', telemetryDisplay(this.status, 'odometer'), ValueTone.NORMAL)
        ])
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('平均能耗', '')
        this.metricGrid(telemetryMetrics(this.status, ['efficiency']))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('充电后统计', '')
        this.metricGrid(telemetryMetrics(this.status, ['sinceCharge']))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('加油后统计', '')
        this.metricGrid(telemetryMetrics(this.status, ['sinceRefuel']))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('能量分配', '最近一段行程的能量分配占比。')
        this.metricGrid(telemetryMetrics(this.status, ['energyBreakdown']))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('数据接入进度',
          'EXEED-Ha 的 119 个字段均有只读展示：73 个 confirmed，46 个待确认原始值。')
        this.capabilityCard([
          new CapabilitySpec('实时车况', '电池、门锁、空调、胎压等只读字段', this.hasCapability('status.read')),
          new CapabilitySpec('车辆定位', '经纬度至少一个可用时开放', this.hasCapability('location.read')),
          new CapabilitySpec('扩展车况字段', '73 个 confirmed 字段（72 个原始键映射 + VIN 尾号）',
            this.status.telemetry.length > 0),
          new CapabilitySpec('待确认原始字段', '46 个未确认字段仅展示原始值，语义与单位待验证',
            this.status.telemetry.some((field: TelemetryField) => field.group.startsWith('pending'))),
          new CapabilitySpec('历史行程', '暂无历史行程接口；当前仅展示充电后、加油后统计', false),
          new CapabilitySpec('驾驶行为评分', '缺少事件级数据，不生成评分', false),
          new CapabilitySpec('智驾介入分析', 'ADAS 数据需要额外协议验证', false)
        ])
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('历史报告', '')
        this.emptyPanel(
          $r('sys.symbol.reports'),
          '历史报告尚未接入',
          '当前只展示本次云端快照与已采集统计。历史行程接口尚未接入，不生成周报、驾驶评分或智驾分析。'
        )
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('待确认·车身与热管理', '仅展示云端原始值；语义与单位待确认。')
        this.detailsCard(telemetryDetails(this.status, ['pendingBody']))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('待确认·充电与电池', '仅展示云端原始值；不用于充电状态判断。')
        this.detailsCard(telemetryDetails(this.status, ['pendingCharging']))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('待确认·能耗与续航', '仅展示云端原始值；不替代已确认的续航与能耗字段。')
        this.detailsCard(telemetryDetails(this.status, ['pendingEnergy']))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('待确认·系统', '仅展示云端原始值；语义待确认。')
        this.detailsCard(telemetryDetails(this.status, ['pendingSystem']))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('待确认·安防', '仅展示云端原始值；语义待确认。')
        this.detailsCard(telemetryDetails(this.status, ['pendingSecurity']))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  keyPage() {
    Column({ space: 18 }) {
      Column({ space: 9 }) {
        this.sectionTitle('车辆访问', '')
        this.metricGrid([
          new MetricSpec('门锁', lockValueText(this.status.doors.locked), '',
            lockValueTone(this.status.doors.locked)),
          new MetricSpec('在线状态', onlineValueText(this.status.online), '',
            onlineValueTone(this.status.online)),
          new MetricSpec('数据更新时间', relativeTime(this.status.updatedAt), '', ValueTone.NORMAL),
          new MetricSpec('VIN 后六位', this.vehicle.vinSuffix, '', ValueTone.NORMAL)
        ])
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('车辆档案', '')
        this.detailsCard([
          new DetailSpec('品牌', this.vehicle.brand, ValueTone.NORMAL),
          new DetailSpec('车系', stringOr(this.vehicle.series, '未知'), ValueTone.NORMAL),
          new DetailSpec('配置', stringOr(this.vehicle.trim, '未知'), ValueTone.NORMAL),
          new DetailSpec('年款', optionalIntegerText(this.vehicle.modelYear), ValueTone.NORMAL),
          new DetailSpec('动力类型', stringOr(this.vehicle.powerType, '未知'), ValueTone.NORMAL),
          new DetailSpec('昵称', stringOr(this.vehicle.nickname, '未设置'), ValueTone.NORMAL),
          new DetailSpec('账号角色', stringOr(this.vehicle.role, '未知'), ValueTone.NORMAL)
        ])
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('数字钥匙', '')
        this.emptyPanel(
          $r('sys.symbol.key_fill'),
          '数字钥匙尚未接入',
          '当前云端协议 SDK 不包含 BLE / UWB 数字钥匙、临时分享和授权回收；钥匙卡与分享流程不会以模拟按钮出现。'
        )
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      this.gatePanel('门锁写操作、数字钥匙分享和靠近解锁保持关闭。')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  securityPage() {
    Column({ space: 18 }) {
      Column({ space: 9 }) {
        this.sectionTitle('车辆位置', '')
        if (this.hasCoordinates()) {
          Row({ space: 12 }) {
            Row() {
              SymbolGlyph($r('sys.symbol.location_north_up_right_fill'))
                .fontSize(20)
                .fontColor([this.palette.accentBlue])
            }
            .width(38)
            .height(38)
            .borderRadius(12)
            .backgroundColor(this.palette.accentBlueSoft)
            .justifyContent(FlexAlign.Center)

            Column({ space: 2 }) {
              Text(stringOr(this.status.location.address, '位置已上报'))
                .fontSize(12.5)
                .fontWeight(FontWeight.Medium)
                .fontColor(this.palette.textPrimary)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(this.locationSubtitle())
                .fontSize(11)
                .fontColor(this.palette.textMuted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
          .padding(13)
          .borderRadius(18)
          .backgroundColor(this.palette.surface)
          .border({ width: 1, color: this.palette.line })
          .alignItems(VerticalAlign.Center)

          this.detailsCard([
            new DetailSpec('坐标', this.coordinateText(), ValueTone.NORMAL),
            new DetailSpec('停车场', stringOr(this.status.location.parkingSpot, '未知'), ValueTone.NORMAL),
            new DetailSpec('位置更新时间', relativeOr(this.status.location.updatedAt, '未提供'), ValueTone.NORMAL)
          ])
        } else {
          this.emptyPanel(
            $r('sys.symbol.location_north_up_right_fill'),
            '暂无位置数据',
            '当前快照没有返回经纬度。位置字段只在云端提供坐标时显示，不会用估算位置填充。'
          )
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('安全状态', '')
        this.metricGrid([
          new MetricSpec('哨兵模式', boolValueText(this.status.security.sentryOn, '开启', '关闭'), '',
            boolValueTone(this.status.security.sentryOn)),
          new MetricSpec('电子围栏', boolValueText(this.status.security.geofenceEnabled, '开启', '关闭'), '',
            boolValueTone(this.status.security.geofenceEnabled)),
          new MetricSpec('告警', alarmValueText(this.status.security.alarmActive), '',
            alarmValueTone(this.status.security.alarmActive)),
          new MetricSpec('在线状态', onlineValueText(this.status.online), '',
            onlineValueTone(this.status.online))
        ])
        this.detailsCard([
          new DetailSpec('哨兵灵敏度', numberWithUnitText(this.status.security.sentrySensitivity, '级'), ValueTone.NORMAL),
          new DetailSpec('围栏半径', numberWithUnitText(this.status.security.geofenceRadiusM, 'm'), ValueTone.NORMAL),
          new DetailSpec('车辆数据时间', relativeOr(this.status.lastSeenAt, '未提供'), ValueTone.NORMAL),
          new DetailSpec('最后上报时间', relativeOr(this.status.reportedAt, '未提供'), ValueTone.NORMAL),
          new DetailSpec('数据更新时间', relativeTime(this.status.updatedAt), ValueTone.NORMAL)
        ])
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('接入进度', '')
        this.capabilityCard([
          new CapabilitySpec('车辆定位', '由 status capability 控制显示', this.hasCapability('location.read')),
          new CapabilitySpec('哨兵与围栏', '只读字段；当前快照未返回时显示未知',
            this.status.security.sentryOn !== undefined || this.status.security.geofenceEnabled !== undefined),
          new CapabilitySpec('告警时间线', '历史事件接口尚未接入', false),
          new CapabilitySpec('摄像头', '独立媒体通道，不纳入当前云端协议', false)
        ])
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 9 }) {
        this.sectionTitle('告警时间线', '')
        this.emptyPanel(
          $r('sys.symbol.checkmark_shield_fill'),
          '告警时间线尚未接入',
          '当前页面只展示现有安全字段；历史告警、哨兵事件和摄像头视频等待后续接口。'
        )
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      this.gatePanel('哨兵模式、电子围栏和告警处理等写操作保持关闭；本页不提供假开关。')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Scroll() {
      Column({ space: 12 }) {
        Row() {
          this.sourcePill()
        }
        .width('100%')

        this.headerCard()

        if (this.tab.title === '控车') {
          this.controlPage()
        } else if (this.tab.title === '充电') {
          this.chargingPage()
        } else if (this.tab.title === '报告') {
          this.reportPage()
        } else if (this.tab.title === '钥匙') {
          this.keyPage()
        } else if (this.tab.title === '安防') {
          this.securityPage()
        }

        this.notice()
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 14, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }
}
