import { FEATURE_TABS } from '../data/FeatureTabs';
import { MOCK_STATUS, MOCK_VEHICLE } from '../data/MockVehicleProvider';
import { AssetTokenStore } from '../security/AssetTokenStore';
import {
  COLOR_ACCENT,
  COLOR_ACCENT_BORDER,
  COLOR_ACCENT_SOFT,
  COLOR_BACKGROUND,
  COLOR_LINE,
  COLOR_LINE_STRONG,
  COLOR_SURFACE,
  COLOR_TEXT_FAINT,
  COLOR_TEXT_MUTED,
  COLOR_TEXT_PRIMARY,
  COLOR_TRANSPARENT
} from '../theme/Theme';
import { relativeTime } from '../util/Format';
import { FeatureView } from '../views/FeatureView';
import { HomeView } from '../views/HomeView';
import { SessionSheetView } from '../views/SessionSheetView';

const TAB_LABELS: string[] = ['首页', '控车', '充电', '报告', '钥匙', '安防'];
const TAB_ICONS: Resource[] = [
  $r('sys.symbol.house_fill'),
  $r('sys.symbol.car_fill'),
  $r('sys.symbol.bolt_fill'),
  $r('sys.symbol.reports'),
  $r('sys.symbol.key_fill'),
  $r('sys.symbol.checkmark_shield_fill')
];

@Entry
@Component
struct Index {
  @State activeTab: number = 0;
  @State savedToken: string = '';
  @State showSessionSheet: boolean = false;
  private readonly tokenStore: AssetTokenStore = new AssetTokenStore();

  aboutToAppear(): void {
    this.loadSavedToken();
  }

  onBackPress(): boolean {
    if (this.showSessionSheet) {
      this.showSessionSheet = false;
      return true;
    }
    return false;
  }

  private async loadSavedToken(): Promise<void> {
    const token: string | null = await this.tokenStore.loadToken();
    this.savedToken = token !== null ? token : '';
  }

  private statusText(): string {
    const online: string = MOCK_STATUS.online === true
      ? '在线'
      : MOCK_STATUS.online === false ? '离线' : '状态未知';
    const lastSeenAt: string | undefined = MOCK_STATUS.lastSeenAt;
    return lastSeenAt === undefined
      ? `${online} · 数据时间未知`
      : `${online} · 车辆数据 ${relativeTime(lastSeenAt)}`;
  }

  @Builder
  topBar() {
    Column() {
      Row({ space: 11 }) {
        Row() {
          Text('E')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontFamily('monospace')
            .fontColor(COLOR_ACCENT)
        }
        .width(38)
        .height(38)
        .borderRadius(13)
        .backgroundColor(COLOR_SURFACE)
        .border({ width: 1, color: COLOR_ACCENT_BORDER })
        .justifyContent(FlexAlign.Center)

        Column({ space: 2 }) {
          Text(MOCK_VEHICLE.series !== undefined ? MOCK_VEHICLE.series : 'EXEED 车辆')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(COLOR_TEXT_PRIMARY)
            .maxLines(1)
          Row({ space: 6 }) {
            Row()
              .width(6)
              .height(6)
              .borderRadius(3)
              .backgroundColor(MOCK_STATUS.online === true ? COLOR_ACCENT : COLOR_TEXT_FAINT)
            Text(this.statusText())
              .fontSize(11.5)
              .fontColor(COLOR_TEXT_MUTED)
              .maxLines(1)
            if (MOCK_STATUS.sample) {
              Text('演示')
                .fontSize(9.5)
                .fontColor(COLOR_TEXT_MUTED)
                .padding({ left: 6, right: 6, top: 1, bottom: 1 })
                .border({ width: 1, color: COLOR_LINE_STRONG })
                .borderRadius(100)
                .maxLines(1)
            }
          }
          .alignItems(VerticalAlign.Center)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Row() {
          SymbolGlyph($r('sys.symbol.gearshape_fill'))
            .fontSize(19)
            .fontColor([COLOR_TEXT_MUTED])
        }
        .width(38)
        .height(38)
        .borderRadius(13)
        .backgroundColor(COLOR_SURFACE)
        .border({ width: 1, color: COLOR_LINE })
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.showSessionSheet = true;
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .alignItems(VerticalAlign.Center)

      Divider()
        .color(COLOR_LINE)
    }
    .width('100%')
    .backgroundColor(COLOR_BACKGROUND)
  }

  @Builder
  bottomBar() {
    Column() {
      Divider()
        .color(COLOR_LINE)

      Row() {
        ForEach(TAB_LABELS, (label: string, index: number) => {
          Column({ space: 3 }) {
            SymbolGlyph(TAB_ICONS[index])
              .fontSize(20)
              .fontColor([this.activeTab === index ? COLOR_ACCENT : COLOR_TEXT_FAINT])
            Text(label)
              .fontSize(10)
              .fontWeight(this.activeTab === index ? FontWeight.Medium : FontWeight.Regular)
              .fontColor(this.activeTab === index ? COLOR_ACCENT : COLOR_TEXT_FAINT)
              .maxLines(1)
          }
          .layoutWeight(1)
          .padding({ top: 7, bottom: 7 })
          .borderRadius(16)
          .backgroundColor(this.activeTab === index ? COLOR_ACCENT_SOFT : COLOR_TRANSPARENT)
          .onClick(() => {
            this.activeTab = index;
          })
        }, (label: string, index: number) => `${index}-${label}`)
      }
      .width('100%')
      .padding(4)
      .margin({ left: 9, right: 9, top: 8, bottom: 8 })
      .borderRadius(22)
      .backgroundColor(COLOR_SURFACE)
      .border({ width: 1, color: COLOR_LINE_STRONG })
    }
    .width('100%')
    .padding({ bottom: 8 })
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Column() {
        this.topBar()

        Column() {
          if (this.activeTab === 0) {
            HomeView({
              status: MOCK_STATUS,
              onOpenControl: () => {
                this.activeTab = 1;
              }
            })
          } else {
            FeatureView({
              tab: FEATURE_TABS[this.activeTab - 1],
              iconRes: TAB_ICONS[this.activeTab]
            })
          }
        }
        .width('100%')
        .layoutWeight(1)

        this.bottomBar()
      }
      .width('100%')
      .height('100%')
      .backgroundColor(COLOR_BACKGROUND)

      if (this.showSessionSheet) {
        SessionSheetView({
          savedToken: this.savedToken,
          onDismiss: () => {
            this.showSessionSheet = false;
          },
          onSaved: (token: string) => {
            this.savedToken = token;
          },
          onCleared: () => {
            this.savedToken = '';
          }
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
