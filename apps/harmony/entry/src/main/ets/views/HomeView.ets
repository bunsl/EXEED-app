import { MOCK_STATUS } from '../data/MockVehicleProvider';
import { VehicleStatus } from '../model/Vehicle';
import {
  COLOR_ACCENT,
  COLOR_ACCENT_BLUE,
  COLOR_ACCENT_BLUE_SOFT,
  COLOR_ACCENT_BORDER,
  COLOR_ACCENT_SOFT,
  COLOR_HERO_TOP,
  COLOR_LINE,
  COLOR_LINE_STRONG,
  COLOR_NOTICE_BG,
  COLOR_ON_ACCENT,
  COLOR_SURFACE,
  COLOR_SURFACE_HIGH,
  COLOR_TEXT_FAINT,
  COLOR_TEXT_MUTED,
  COLOR_TEXT_PRIMARY,
  COLOR_WARN,
  COLOR_WARN_BORDER,
  COLOR_WARN_SOFT
} from '../theme/Theme';
import { compactNumber, formatNumber, kpaToBar, relativeTime } from '../util/Format';

@Component
export struct HomeView {
  @Prop status: VehicleStatus = MOCK_STATUS;
  onOpenControl: () => void = () => {};

  private windowValues(): (number | undefined)[] {
    return [
      this.status.windows.frontLeft,
      this.status.windows.frontRight,
      this.status.windows.rearLeft,
      this.status.windows.rearRight
    ];
  }

  private windowsText(): string {
    const values: (number | undefined)[] = this.windowValues();
    let open: number = 0;
    for (let i = 0; i < values.length; i++) {
      const value: number | undefined = values[i];
      if (value === undefined) {
        return '车窗状态未知';
      }
      if (value > 0) {
        open++;
      }
    }
    return open === 0 ? '车窗全关' : `${open} 扇车窗未关`;
  }

  private windowsGood(): boolean | undefined {
    const text: string = this.windowsText();
    if (text === '车窗状态未知') {
      return undefined;
    }
    return text === '车窗全关';
  }

  private trunkClosed(): boolean | undefined {
    const value: string | undefined = this.status.doors.trunk;
    if (value === 'closed') {
      return true;
    }
    if (value === 'open') {
      return false;
    }
    return undefined;
  }

  private trunkText(): string {
    const closed: boolean | undefined = this.trunkClosed();
    if (closed === true) {
      return '后备箱已关';
    }
    if (closed === false) {
      return '后备箱开启';
    }
    return '后备箱未知';
  }

  private lockText(): string {
    const locked: boolean | undefined = this.status.doors.locked;
    if (locked === true) {
      return '已上锁';
    }
    if (locked === false) {
      return '未上锁';
    }
    return '门锁未知';
  }

  private lockValue(): string {
    const locked: boolean | undefined = this.status.doors.locked;
    if (locked === true) {
      return '已锁定';
    }
    if (locked === false) {
      return '未锁定';
    }
    return '状态未知';
  }

  private lockSymbol(): Resource {
    return this.status.doors.locked === false
      ? $r('sys.symbol.lock_open_fill')
      : $r('sys.symbol.lock_fill');
  }

  private lockBackground(): string {
    const locked: boolean | undefined = this.status.doors.locked;
    if (locked === true) {
      return COLOR_ACCENT;
    }
    if (locked === false) {
      return COLOR_WARN;
    }
    return COLOR_SURFACE_HIGH;
  }

  private lockTint(): string {
    const locked: boolean | undefined = this.status.doors.locked;
    if (locked === true) {
      return COLOR_ON_ACCENT;
    }
    if (locked === false) {
      return '#2B1900';
    }
    return COLOR_TEXT_MUTED;
  }

  private lockAccessibility(): string {
    const locked: boolean | undefined = this.status.doors.locked;
    if (locked === true) {
      return '车辆已锁定';
    }
    if (locked === false) {
      return '车辆未锁定';
    }
    return '门锁状态未知';
  }

  private chargingDetail(): string {
    const charging: boolean | undefined = this.status.charging.charging;
    const plugged: boolean | undefined = this.status.charging.plugged;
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
    return '充电状态未知';
  }

  private climateDetail(): string {
    const parts: string[] = [];
    const target: number | undefined = this.status.climate.targetTempC;
    if (target !== undefined) {
      parts.push(`设定 ${compactNumber(target)}°C`);
    }
    const on: boolean | undefined = this.status.climate.on;
    if (on === true) {
      const fan: number | undefined = this.status.climate.fanLevel;
      parts.push(fan !== undefined ? `风量 ${fan} 档` : '空调开启');
    } else if (on === false) {
      parts.push('空调关闭');
    }
    return parts.length === 0 ? '空调状态未知' : parts.join(' · ');
  }

  private pressureText(): string {
    const frontLeft: number | undefined = this.status.tires.fl;
    if (frontLeft === undefined) {
      return '--';
    }
    if (this.status.tires.unit === 'kpa') {
      return `${kpaToBar(frontLeft)} bar`;
    }
    return `${compactNumber(frontLeft)} ${this.status.tires.unit}`;
  }

  private tireDetail(): string {
    const warning: boolean | undefined = this.status.tires.warning;
    if (warning === true) {
      return '胎压告警，请检查';
    }
    if (warning === false) {
      return '四轮胎压正常';
    }
    return '胎压状态未知';
  }

  private lockDetail(): string {
    return `${this.windowsText()} · ${this.trunkText()}`;
  }

  private heroFooterText(): string {
    const parts: string[] = [];
    const cabin: number | undefined = this.status.climate.cabinTempC;
    if (cabin !== undefined) {
      parts.push(`车内 ${compactNumber(cabin)}°C`);
    }
    const outside: number | undefined = this.status.climate.outsideTempC;
    if (outside !== undefined) {
      parts.push(`车外 ${compactNumber(outside)}°C`);
    }
    const target: number | undefined = this.status.climate.targetTempC;
    if (target !== undefined) {
      parts.push(`设定 ${compactNumber(target)}°C`);
    }
    let text: string = parts.length === 0 ? '温控数据待接入' : parts.join(' · ');
    const fuel: number | undefined = this.status.battery.fuelPct;
    if (fuel !== undefined) {
      text += ` · 油量 ${fuel}%`;
    }
    return text;
  }

  private rangeTotalText(): string {
    const value: number | undefined = this.status.battery.rangeTotalKm;
    return value !== undefined ? formatNumber(value) : '--';
  }

  private rangeEvText(): string {
    const value: number | undefined = this.status.battery.rangeEvKm;
    return value !== undefined ? formatNumber(value) : '--';
  }

  private socText(): string {
    const value: number | undefined = this.status.battery.soc;
    return value !== undefined ? value.toString() : '--';
  }

  private cabinTempText(): string {
    const value: number | undefined = this.status.climate.cabinTempC;
    return value !== undefined ? compactNumber(value) : '--';
  }

  private locationAddress(): string {
    if (this.status.location.address !== undefined) {
      return this.status.location.address;
    }
    if (this.status.location.lat !== undefined && this.status.location.lng !== undefined) {
      return '位置已上报';
    }
    return '暂无位置数据';
  }

  private locationMeta(): string {
    const parts: string[] = [];
    const spot: string | undefined = this.status.location.parkingSpot;
    if (spot !== undefined && spot.length > 0) {
      parts.push(spot);
    }
    const updatedAt: string | undefined = this.status.location.updatedAt;
    if (updatedAt !== undefined) {
      parts.push(`更新于 ${relativeTime(updatedAt)}`);
    }
    return parts.length === 0 ? '等待位置数据' : parts.join(' · ');
  }

  @Builder
  sourcePill() {
    Text(this.status.sample ? '演示数据 · 云端只读接入见 v0.2' : '云端数据 · 只读')
      .fontSize(10.5)
      .fontColor(COLOR_ACCENT)
      .padding({ left: 10, right: 10, top: 4, bottom: 4 })
      .backgroundColor(COLOR_ACCENT_SOFT)
      .border({ width: 1, color: COLOR_ACCENT_BORDER })
      .borderRadius(100)
  }

  @Builder
  metric(label: string, value: string, unit: string, alignEnd: boolean) {
    Column({ space: 5 }) {
      Text(label)
        .fontSize(10)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLOR_TEXT_MUTED)
        .letterSpacing(1)
      Row() {
        Text(value)
          .fontSize(38)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
          .fontFamily('monospace')
        Text(unit)
          .fontSize(12)
          .fontColor(COLOR_TEXT_MUTED)
          .margin({ left: 5, bottom: 5 })
      }
      .alignItems(VerticalAlign.Bottom)
    }
    .alignItems(alignEnd ? HorizontalAlign.End : HorizontalAlign.Start)
  }

  @Builder
  statusPill(text: string, good: boolean | undefined) {
    Text(text)
      .fontSize(11)
      .fontColor(good === true ? COLOR_ACCENT : good === false ? COLOR_WARN : COLOR_TEXT_MUTED)
      .textAlign(TextAlign.Center)
      .maxLines(1)
      .padding({ left: 4, right: 4, top: 8, bottom: 8 })
      .layoutWeight(1)
      .backgroundColor(good === true ? COLOR_ACCENT_SOFT : good === false ? COLOR_WARN_SOFT : COLOR_SURFACE_HIGH)
      .border({
        width: 1,
        color: good === true ? COLOR_ACCENT_BORDER : good === false ? COLOR_WARN_BORDER : COLOR_LINE_STRONG
      })
      .borderRadius(100)
  }

  @Builder
  heroCard() {
    Column() {
      Row() {
        this.metric('综合续航', this.rangeTotalText(), 'km', false)
        Blank()
        this.metric('动力电池', this.socText(), '%', true)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Stack({ alignContent: Alignment.Center }) {
        Image($r('app.media.car_sketch'))
          .width('100%')
          .height(158)
          .objectFit(ImageFit.Contain)
          .accessibilityText('车辆侧面线稿示意图')

        Row() {
          SymbolGlyph(this.lockSymbol())
            .fontSize(19)
            .fontColor([this.lockTint()])
        }
        .width(42)
        .height(42)
        .borderRadius(21)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.lockBackground())
        .accessibilityText(this.lockAccessibility())
      }
      .width('100%')
      .height(166)

      Row({ space: 7 }) {
        this.statusPill(this.lockText(), this.status.doors.locked)
        this.statusPill(this.windowsText(), this.windowsGood())
        this.statusPill(this.trunkText(), this.trunkClosed())
      }
      .width('100%')

      Divider()
        .color(COLOR_LINE)
        .margin({ top: 12 })

      Row() {
        Text(this.heroFooterText())
          .fontSize(11)
          .fontColor(COLOR_TEXT_MUTED)
          .lineHeight(16)
          .layoutWeight(1)

        Text('控车面板 >')
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_ACCENT)
          .padding({ left: 4, right: 4, top: 8, bottom: 8 })
          .onClick(() => {
            this.onOpenControl();
          })
      }
      .width('100%')
      .margin({ top: 2 })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(16)
    .borderRadius(24)
    .backgroundColor(COLOR_HERO_TOP)
    .border({ width: 1, color: COLOR_ACCENT_BORDER })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  statTile(symbol: Resource, label: string, value: string, unit: string, detail: string) {
    Column() {
      Row() {
        Row() {
          SymbolGlyph(symbol)
            .fontSize(16)
            .fontColor([COLOR_ACCENT])
        }
        .width(28)
        .height(28)
        .borderRadius(9)
        .backgroundColor(COLOR_ACCENT_SOFT)
        .justifyContent(FlexAlign.Center)

        Text(label)
          .fontSize(11.5)
          .fontColor(COLOR_TEXT_MUTED)
          .maxLines(1)
          .margin({ left: 8 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row() {
        Text(value)
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
          .fontFamily('monospace')
        if (unit !== '') {
          Text(unit)
            .fontSize(11)
            .fontColor(COLOR_TEXT_MUTED)
            .margin({ left: 3, bottom: 3 })
        }
      }
      .width('100%')
      .margin({ top: 12 })
      .alignItems(VerticalAlign.Bottom)

      Text(detail)
        .fontSize(11)
        .fontColor(COLOR_TEXT_MUTED)
        .lineHeight(15)
        .maxLines(2)
        .margin({ top: 5 })
    }
    .layoutWeight(1)
    .padding(13)
    .borderRadius(18)
    .backgroundColor(COLOR_SURFACE)
    .border({ width: 1, color: COLOR_LINE })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  summaryGrid() {
    Column({ space: 10 }) {
      Row({ space: 10 }) {
        this.statTile(
          $r('sys.symbol.battery_bolt_fill'),
          '纯电续航',
          this.rangeEvText(),
          'km',
          this.chargingDetail()
        )
        this.statTile(
          $r('sys.symbol.thermometer_medium'),
          '车内温度',
          this.cabinTempText(),
          '°C',
          this.climateDetail()
        )
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Row({ space: 10 }) {
        this.statTile(
          $r('sys.symbol.car_fill'),
          '四轮胎压',
          this.pressureText(),
          '',
          this.tireDetail()
        )
        this.statTile(
          this.lockSymbol(),
          '门锁状态',
          this.lockValue(),
          '',
          this.lockDetail()
        )
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
  }

  @Builder
  locationCard() {
    Row({ space: 12 }) {
      Row() {
        SymbolGlyph($r('sys.symbol.location_north_up_right_fill'))
          .fontSize(19)
          .fontColor([COLOR_ACCENT_BLUE])
      }
      .width(38)
      .height(38)
      .borderRadius(12)
      .backgroundColor(COLOR_ACCENT_BLUE_SOFT)
      .justifyContent(FlexAlign.Center)

      Column({ space: 2 }) {
        Text(this.status.sample ? '示例位置' : '车辆位置')
          .fontSize(10)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT_MUTED)
          .letterSpacing(1)
        Text(this.locationAddress())
          .fontSize(12.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT_PRIMARY)
          .maxLines(1)
        Text(this.locationMeta())
          .fontSize(11)
          .fontColor(COLOR_TEXT_MUTED)
          .maxLines(1)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding(13)
    .borderRadius(18)
    .backgroundColor(COLOR_SURFACE)
    .border({ width: 1, color: COLOR_LINE })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  notice() {
    Row({ space: 8 }) {
      SymbolGlyph($r('sys.symbol.info_circle'))
        .fontSize(16)
        .fontColor([COLOR_ACCENT])
        .margin({ top: 1 })
      Text(this.status.sample
        ? '当前阶段只接通只读演示数据。写操作与未验证能力不会出现在可用入口里。'
        : '当前为云端只读数据。写操作与未验证能力不会出现在可用入口里。')
        .fontSize(11)
        .fontColor(COLOR_TEXT_MUTED)
        .lineHeight(17)
        .layoutWeight(1)
    }
    .width('100%')
    .padding(12)
    .borderRadius(14)
    .backgroundColor(COLOR_NOTICE_BG)
    .border({ width: 1, color: COLOR_ACCENT_BORDER })
    .alignItems(VerticalAlign.Top)
  }

  build() {
    Scroll() {
      Column({ space: 12 }) {
        Row() {
          this.sourcePill()
        }
        .width('100%')

        this.heroCard()
        this.summaryGrid()
        this.locationCard()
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
