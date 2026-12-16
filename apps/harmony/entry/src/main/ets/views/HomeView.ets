import { MOCK_STATUS } from '../data/MockVehicleProvider';
import {
  COLOR_ACCENT,
  COLOR_ACCENT_BLUE,
  COLOR_ACCENT_BLUE_SOFT,
  COLOR_ACCENT_BORDER,
  COLOR_ACCENT_SOFT,
  COLOR_HERO_TOP,
  COLOR_LINE,
  COLOR_NOTICE_BG,
  COLOR_ON_ACCENT,
  COLOR_SURFACE,
  COLOR_TEXT_MUTED,
  COLOR_TEXT_PRIMARY,
  COLOR_WARN,
  COLOR_WARN_BORDER,
  COLOR_WARN_SOFT
} from '../theme/Theme';
import { compactNumber, formatNumber, kpaToBar, relativeTime } from '../util/Format';

@Component
export struct HomeView {
  onOpenControl: () => void = () => {};

  private openWindowCount(): number {
    return [MOCK_STATUS.windows.frontLeft, MOCK_STATUS.windows.frontRight,
      MOCK_STATUS.windows.rearLeft, MOCK_STATUS.windows.rearRight]
      .filter((value: number) => value > 0).length;
  }

  private windowsText(): string {
    const count: number = this.openWindowCount();
    return count === 0 ? '车窗全关' : `${count} 扇车窗未关`;
  }

  private trunkClosed(): boolean {
    return MOCK_STATUS.doors.trunk === 'closed';
  }

  private chargingDetail(): string {
    if (MOCK_STATUS.charging.charging) {
      return '充电中';
    }
    return MOCK_STATUS.charging.plugged ? '已插枪 · 未充电' : '未插枪';
  }

  private climateDetail(): string {
    const setting: string = MOCK_STATUS.climate.on ? `风量 ${MOCK_STATUS.climate.fanLevel} 档` : '空调关闭';
    return `设定 ${compactNumber(MOCK_STATUS.climate.targetTempC)}°C · ${setting}`;
  }

  private pressureText(): string {
    if (MOCK_STATUS.tires.unit === 'kpa') {
      return `${kpaToBar(MOCK_STATUS.tires.fl)} bar`;
    }
    return `${compactNumber(MOCK_STATUS.tires.fl)} ${MOCK_STATUS.tires.unit}`;
  }

  private lockDetail(): string {
    return `${this.windowsText()} · ${this.trunkClosed() ? '后备箱已关' : '后备箱开启'}`;
  }

  private heroFooterText(): string {
    const fuel: string = MOCK_STATUS.battery.fuelPct !== undefined
      ? ` · 油量 ${MOCK_STATUS.battery.fuelPct}%`
      : '';
    return `车内 ${compactNumber(MOCK_STATUS.climate.cabinTempC)}°C · ` +
      `车外 ${compactNumber(MOCK_STATUS.climate.outsideTempC)}°C${fuel}`;
  }

  private locationMeta(): string {
    return `${MOCK_STATUS.location.parkingSpot} · 更新于 ${relativeTime(MOCK_STATUS.location.updatedAt)}`;
  }

  @Builder
  sourcePill() {
    Text('演示数据 · 云端只读接入见 v0.2')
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
  statusPill(text: string, good: boolean) {
    Text(text)
      .fontSize(11)
      .fontColor(good ? COLOR_ACCENT : COLOR_WARN)
      .textAlign(TextAlign.Center)
      .maxLines(1)
      .padding({ left: 4, right: 4, top: 8, bottom: 8 })
      .layoutWeight(1)
      .backgroundColor(good ? COLOR_ACCENT_SOFT : COLOR_WARN_SOFT)
      .border({ width: 1, color: good ? COLOR_ACCENT_BORDER : COLOR_WARN_BORDER })
      .borderRadius(100)
  }

  @Builder
  heroCard() {
    Column() {
      Row() {
        this.metric('CLTC 综合续航', formatNumber(MOCK_STATUS.battery.rangeTotalKm), 'km', false)
        Blank()
        this.metric('动力电池', MOCK_STATUS.battery.soc.toString(), '%', true)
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
          SymbolGlyph(MOCK_STATUS.doors.locked ? $r('sys.symbol.lock_fill') : $r('sys.symbol.lock_open_fill'))
            .fontSize(19)
            .fontColor([MOCK_STATUS.doors.locked ? COLOR_ON_ACCENT : '#2B1900'])
        }
        .width(42)
        .height(42)
        .borderRadius(21)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(MOCK_STATUS.doors.locked ? COLOR_ACCENT : COLOR_WARN)
        .accessibilityText(MOCK_STATUS.doors.locked ? '车辆已锁定' : '车辆未锁定')
      }
      .width('100%')
      .height(166)

      Row({ space: 7 }) {
        this.statusPill(MOCK_STATUS.doors.locked ? '已上锁' : '未上锁', MOCK_STATUS.doors.locked)
        this.statusPill(this.windowsText(), this.openWindowCount() === 0)
        this.statusPill(this.trunkClosed() ? '后备箱已关' : '后备箱开启', this.trunkClosed())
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
          formatNumber(MOCK_STATUS.battery.rangeEvKm),
          'km',
          this.chargingDetail()
        )
        this.statTile(
          $r('sys.symbol.thermometer_medium'),
          '车内温度',
          compactNumber(MOCK_STATUS.climate.cabinTempC),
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
          MOCK_STATUS.tires.warning ? '胎压告警，请检查' : '四轮胎压正常'
        )
        this.statTile(
          MOCK_STATUS.doors.locked ? $r('sys.symbol.lock_fill') : $r('sys.symbol.lock_open_fill'),
          '门锁状态',
          MOCK_STATUS.doors.locked ? '已锁定' : '未锁定',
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
        Text('示例位置')
          .fontSize(10)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT_MUTED)
          .letterSpacing(1)
        Text(MOCK_STATUS.location.address)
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
      Text('当前阶段只接通只读演示数据。写操作与未验证能力不会出现在可用入口里。')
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
