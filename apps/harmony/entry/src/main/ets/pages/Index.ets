import { common } from '@kit.AbilityKit';
import { DataSourceMode } from '../data/DataSourceMode';
import { DataSourcePreferences } from '../data/DataSourcePreferences';
import { ExeedCloudVehicleProvider } from '../data/ExeedCloudVehicleProvider';
import { FEATURE_TABS } from '../data/FeatureTabs';
import { MOCK_STATUS, MOCK_VEHICLE } from '../data/MockVehicleProvider';
import { VehicleStatus, VehicleSummary } from '../model/Vehicle';
import { ExeedCloudClient } from '../protocol/ExeedCloudClient';
import { ProtocolConfigLoader } from '../protocol/ProtocolConfigLoader';
import {
  ExeedProtocolConfig,
  ProtocolError,
  ProtocolErrorKind
} from '../protocol/ProtocolTypes';
import { HttpProtocolTransport } from '../protocol/HttpProtocolTransport';
import { AssetTokenStore } from '../security/AssetTokenStore';
import { AppThemeMode, DARK_THEME, ThemePalette, currentMinuteOfDay, resolveThemePalette, themeModeFromStorage } from '../theme/Theme';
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
  @StorageProp('themePalette') palette: ThemePalette = DARK_THEME;
  @State activeTab: number = 0;
  @State savedToken: string = '';
  @State showSessionSheet: boolean = false;
  @State activeMode: DataSourceMode = DataSourceMode.DEMO;
  @State vehicle: VehicleSummary = MOCK_VEHICLE;
  @State status: VehicleStatus = MOCK_STATUS;
  @State protocolConfigured: boolean = false;
  @State cloudLoading: boolean = false;
  @State cloudError: string = '';
  @State cloudReady: boolean = false;
  @State autoRefresh: boolean = true;
  @State themeMode: AppThemeMode = AppThemeMode.AUTO;
  private readonly tokenStore: AssetTokenStore = new AssetTokenStore();
  private dataSourcePreferences: DataSourcePreferences | null = null;
  private protocolConfig: ExeedProtocolConfig | null = null;
  private pollTimer: number = -1;
  private themeTimer: number = -1;

  aboutToAppear(): void {
    this.startThemeTimer();
    this.initialize();
  }

  onBackPress(): boolean {
    if (this.showSessionSheet) {
      this.showSessionSheet = false;
      return true;
    }
    return false;
  }

  aboutToDisappear(): void {
    this.stopPolling();
    this.stopThemeTimer();
  }

  private async initialize(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    this.dataSourcePreferences = new DataSourcePreferences(context);
    const token: string | null = await this.tokenStore.loadToken();
    this.savedToken = token !== null ? token : '';
    this.protocolConfig = ProtocolConfigLoader.load(context);
    this.protocolConfigured = this.protocolConfig !== null;
    this.autoRefresh = this.dataSourcePreferences.getAutoRefresh();
    this.themeMode = themeModeFromStorage(this.dataSourcePreferences.getThemeMode());
    this.applyThemePalette();

    let stored: DataSourceMode = this.dataSourcePreferences.getMode();
    if (stored === DataSourceMode.CLOUD &&
      (this.savedToken.length === 0 || !this.protocolConfigured)) {
      stored = DataSourceMode.DEMO;
      this.dataSourcePreferences.setMode(DataSourceMode.DEMO);
    }
    if (stored === DataSourceMode.CLOUD) {
      this.activeMode = DataSourceMode.CLOUD;
      await this.loadCloud();
      this.startPolling();
    } else {
      this.activeMode = DataSourceMode.DEMO;
      this.applyDemoContent();
    }
  }

  private applyDemoContent(): void {
    this.vehicle = MOCK_VEHICLE;
    this.status = MOCK_STATUS;
    this.cloudLoading = false;
    this.cloudError = '';
    this.cloudReady = false;
    this.applyThemePalette();
  }

  private applyThemePalette(): void {
    const soc: number | undefined = this.status.battery.soc;
    const palette: ThemePalette = resolveThemePalette(
      this.themeMode,
      soc === undefined ? null : soc,
      currentMinuteOfDay()
    );
    AppStorage.setOrCreate('themePalette', palette);
  }

  private startThemeTimer(): void {
    this.stopThemeTimer();
    this.themeTimer = setInterval(() => {
      this.applyThemePalette();
    }, 60000);
  }

  private stopThemeTimer(): void {
    if (this.themeTimer !== -1) {
      clearInterval(this.themeTimer);
      this.themeTimer = -1;
    }
  }

  private selectMode(mode: DataSourceMode): void {
    if (mode === DataSourceMode.CLOUD) {
      if (this.savedToken.length === 0 || !this.protocolConfigured) {
        return;
      }
      this.activeMode = DataSourceMode.CLOUD;
      if (this.dataSourcePreferences !== null) {
        this.dataSourcePreferences.setMode(DataSourceMode.CLOUD);
      }
      this.loadCloud();
      this.startPolling();
    } else {
      this.activeMode = DataSourceMode.DEMO;
      if (this.dataSourcePreferences !== null) {
        this.dataSourcePreferences.setMode(DataSourceMode.DEMO);
      }
      this.applyDemoContent();
      this.stopPolling();
    }
  }

  private startPolling(): void {
    this.stopPolling();
    if (this.activeMode !== DataSourceMode.CLOUD || !this.autoRefresh) {
      return;
    }
    this.pollTimer = setInterval(() => {
      if (this.activeMode === DataSourceMode.CLOUD && this.autoRefresh && !this.cloudLoading) {
        this.loadCloud();
      }
    }, 60000);
  }

  private stopPolling(): void {
    if (this.pollTimer !== -1) {
      clearInterval(this.pollTimer);
      this.pollTimer = -1;
    }
  }

  private refreshCloud(): void {
    if (this.activeMode === DataSourceMode.CLOUD && this.cloudReady && !this.cloudLoading) {
      this.loadCloud();
    }
  }

  private async loadCloud(): Promise<void> {
    this.cloudLoading = true;
    this.cloudError = '';
    this.cloudReady = false;
    const token: string = this.savedToken;
    const config: ExeedProtocolConfig | null = this.protocolConfig;
    if (token.length === 0 || config === null) {
      this.cloudLoading = false;
      this.cloudError = '请先导入 eApp token 并配置协议参数。';
      return;
    }

    try {
      const client = new ExeedCloudClient(config, new HttpProtocolTransport());
      const provider = new ExeedCloudVehicleProvider(token, client);
      const vehicles: VehicleSummary[] = await provider.listVehicles();
      if (vehicles.length === 0) {
        this.cloudError = '账号下没有可用车辆。';
        return;
      }
      const summary: VehicleSummary = vehicles[0];
      const mapped: VehicleStatus = await provider.getStatus(summary.id);
      this.vehicle = summary;
      this.status = mapped;
      this.cloudReady = true;
      this.applyThemePalette();
    } catch (error) {
      this.cloudError = this.cloudErrorMessage(error as Object);
    } finally {
      this.cloudLoading = false;
    }
  }

  private cloudErrorMessage(error: Object): string {
    if (error instanceof ProtocolError) {
      if (error.kind === ProtocolErrorKind.AUTH) {
        return 'eApp token 已失效，请在凭据设置中重新导入。';
      }
      if (error.kind === ProtocolErrorKind.CONFIGURATION) {
        return '协议参数未配置。';
      }
      if (error.kind === ProtocolErrorKind.HTTP) {
        return '网络连接失败，请检查网络后重试。';
      }
      return '云端服务返回异常，请稍后重试。';
    }
    return '读取云端车况失败，请稍后重试。';
  }

  private shouldShowContent(): boolean {
    if (this.activeMode === DataSourceMode.DEMO) {
      return true;
    }
    return this.cloudReady && this.cloudError.length === 0;
  }

  private statusText(): string {
    const online: string = this.status.online === true
      ? '在线'
      : this.status.online === false ? '离线' : '状态未知';
    const lastSeenAt: string | undefined = this.status.lastSeenAt;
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
            .fontColor(this.palette.accent)
        }
        .width(38)
        .height(38)
        .borderRadius(13)
        .backgroundColor(this.palette.surface)
        .border({ width: 1, color: this.palette.accentBorder })
        .justifyContent(FlexAlign.Center)

        Column({ space: 2 }) {
          Text(this.vehicle.series !== undefined ? this.vehicle.series : 'EXEED 车辆')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.textPrimary)
            .maxLines(1)
          Row({ space: 6 }) {
            Row()
              .width(6)
              .height(6)
              .borderRadius(3)
              .backgroundColor(this.status.online === true ? this.palette.accent : this.palette.textFaint)
            Text(this.statusText())
              .fontSize(11.5)
              .fontColor(this.palette.textMuted)
              .maxLines(1)
            if (this.status.sample) {
              Text('演示')
                .fontSize(9.5)
                .fontColor(this.palette.textMuted)
                .padding({ left: 6, right: 6, top: 1, bottom: 1 })
                .border({ width: 1, color: this.palette.lineStrong })
                .borderRadius(100)
                .maxLines(1)
            }
          }
          .alignItems(VerticalAlign.Center)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        if (this.activeMode === DataSourceMode.CLOUD && this.cloudReady) {
          Row() {
            SymbolGlyph($r('sys.symbol.arrow_clockwise'))
              .fontSize(19)
              .fontColor([this.palette.textMuted])
          }
          .width(38)
          .height(38)
          .borderRadius(13)
          .backgroundColor(this.palette.surface)
          .border({ width: 1, color: this.palette.line })
          .justifyContent(FlexAlign.Center)
          .margin({ right: 8 })
          .onClick(() => {
            this.refreshCloud();
          })
        }

        Row() {
          SymbolGlyph($r('sys.symbol.gearshape_fill'))
            .fontSize(19)
            .fontColor([this.palette.textMuted])
        }
        .width(38)
        .height(38)
        .borderRadius(13)
        .backgroundColor(this.palette.surface)
        .border({ width: 1, color: this.palette.line })
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.showSessionSheet = true;
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .alignItems(VerticalAlign.Center)

      Divider()
        .color(this.palette.line)
    }
    .width('100%')
    .backgroundColor(this.palette.background)
  }

  @Builder
  bottomBar() {
    Column() {
      Divider()
        .color(this.palette.line)

      Row() {
        ForEach(TAB_LABELS, (label: string, index: number) => {
          Column({ space: 3 }) {
            SymbolGlyph(TAB_ICONS[index])
              .fontSize(20)
              .fontColor([this.activeTab === index ? this.palette.accent : this.palette.textFaint])
            Text(label)
              .fontSize(10)
              .fontWeight(this.activeTab === index ? FontWeight.Medium : FontWeight.Regular)
              .fontColor(this.activeTab === index ? this.palette.accent : this.palette.textFaint)
              .maxLines(1)
          }
          .layoutWeight(1)
          .padding({ top: 7, bottom: 7 })
          .borderRadius(16)
          .backgroundColor(this.activeTab === index ? this.palette.accentSoft : this.palette.transparent)
          .onClick(() => {
            this.activeTab = index;
          })
        }, (label: string, index: number) => `${index}-${label}`)
      }
      .width('100%')
      .padding(4)
      .margin({ left: 9, right: 9, top: 8, bottom: 8 })
      .borderRadius(22)
      .backgroundColor(this.palette.surface)
      .border({ width: 1, color: this.palette.lineStrong })
    }
    .width('100%')
    .padding({ bottom: 8 })
  }

  @Builder
  stateButton(text: string, primary: boolean, action: () => void) {
    Button(text, { type: ButtonType.Normal })
      .fontSize(12.5)
      .fontWeight(FontWeight.Medium)
      .fontColor(primary ? this.palette.onAccent : this.palette.textPrimary)
      .backgroundColor(primary ? this.palette.accent : this.palette.surface)
      .border({ width: 1, color: primary ? this.palette.accent : this.palette.lineStrong })
      .borderRadius(14)
      .height(46)
      .width('100%')
      .onClick(() => {
        action();
      })
  }

  @Builder
  cloudStateView() {
    Column({ space: 12 }) {
      Row() {
        Text('E')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontFamily('monospace')
          .fontColor(this.palette.accent)
      }
      .width(38)
      .height(38)
      .borderRadius(13)
      .backgroundColor(this.palette.surface)
      .border({ width: 1, color: this.palette.accentBorder })
      .justifyContent(FlexAlign.Center)

      Text(this.cloudLoading || this.cloudError.length === 0 ? '正在读取云端车况' : '云端只读数据未加载')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.palette.textPrimary)
        .textAlign(TextAlign.Center)
        .margin({ top: 6 })

      Text(this.cloudLoading || this.cloudError.length === 0
        ? '正在获取车辆列表与最新状态…'
        : this.cloudError)
        .fontSize(12.5)
        .lineHeight(19)
        .fontColor(this.palette.textMuted)
        .textAlign(TextAlign.Center)
        .width('100%')

      if (this.cloudLoading || this.cloudError.length === 0) {
        LoadingProgress()
          .width(28)
          .height(28)
          .color(this.palette.accent)
          .margin({ top: 8 })
      } else {
        Column({ space: 10 }) {
          this.stateButton('重试', true, () => {
            this.loadCloud();
          })
          this.stateButton('打开凭据设置', false, () => {
            this.showSessionSheet = true;
          })
          this.stateButton('使用演示数据', false, () => {
            this.selectMode(DataSourceMode.DEMO);
          })
        }
        .width('100%')
        .margin({ top: 8 })
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: 28, right: 28 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(this.palette.background)
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.shouldShowContent()) {
        Column() {
          this.topBar()

          Column() {
            if (this.activeTab === 0) {
              HomeView({
                status: this.status,
                onOpenControl: () => {
                  this.activeTab = 1;
                }
              })
            } else {
              FeatureView({
                tab: FEATURE_TABS[this.activeTab - 1],
                iconRes: TAB_ICONS[this.activeTab],
                vehicle: this.vehicle,
                status: this.status
              })
            }
          }
          .width('100%')
          .layoutWeight(1)

          this.bottomBar()
        }
        .width('100%')
        .height('100%')
        .backgroundColor(this.palette.background)
      } else {
        this.cloudStateView()
      }

      if (this.showSessionSheet) {
        SessionSheetView({
          savedToken: this.savedToken,
          mode: this.activeMode,
          protocolConfigured: this.protocolConfigured,
          onDismiss: () => {
            this.showSessionSheet = false;
          },
          onSelectMode: (mode: DataSourceMode) => {
            this.selectMode(mode);
          },
          autoRefresh: this.autoRefresh,
          onToggleAutoRefresh: (enabled: boolean) => {
            this.autoRefresh = enabled;
            if (this.dataSourcePreferences !== null) {
              this.dataSourcePreferences.setAutoRefresh(enabled);
            }
            this.startPolling();
          },
          themeMode: this.themeMode,
          onSelectTheme: (mode: AppThemeMode) => {
            this.themeMode = mode;
            if (this.dataSourcePreferences !== null) {
              this.dataSourcePreferences.setThemeMode(mode);
            }
            this.applyThemePalette();
          },
          onSaved: (token: string) => {
            this.savedToken = token;
            if (this.activeMode === DataSourceMode.CLOUD) {
              this.loadCloud();
            }
          },
          onCleared: () => {
            this.savedToken = '';
            if (this.activeMode === DataSourceMode.CLOUD) {
              this.selectMode(DataSourceMode.DEMO);
            }
          }
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
