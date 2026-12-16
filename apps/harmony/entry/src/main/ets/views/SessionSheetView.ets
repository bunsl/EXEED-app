import { DataSourceMode } from '../data/DataSourceMode';
import { TokenTools } from '../protocol/TokenTools';
import { AssetTokenStore } from '../security/AssetTokenStore';
import {
  COLOR_ACCENT,
  COLOR_ACCENT_SOFT,
  COLOR_LINE,
  COLOR_LINE_STRONG,
  COLOR_ON_ACCENT,
  COLOR_SURFACE,
  COLOR_SURFACE_LOW,
  COLOR_TEXT_FAINT,
  COLOR_TEXT_MUTED,
  COLOR_TEXT_PRIMARY,
  COLOR_WARN
} from '../theme/Theme';
import { formatEpochSeconds } from '../util/Format';

@Component
export struct SessionSheetView {
  @Prop savedToken: string = '';
  @Prop mode: DataSourceMode = DataSourceMode.DEMO;
  @Prop protocolConfigured: boolean = false;
  onDismiss: () => void = () => {};
  onSaved: (token: string) => void = (token: string) => {};
  onCleared: () => void = () => {};
  onSelectMode: (mode: DataSourceMode) => void = (mode: DataSourceMode) => {};
  @State input: string = '';
  @State message: string = '';
  @State isError: boolean = false;
  private readonly store: AssetTokenStore = new AssetTokenStore();

  private savedStatusText(): string {
    if (this.savedToken.length === 0) {
      return '需要导入后才能连接云端';
    }
    const expiry: number | null = TokenTools.jwtExpiryEpochSeconds(this.savedToken);
    if (expiry !== null) {
      return `token 到期时间约 ${formatEpochSeconds(expiry)}`;
    }
    return '已保存 token，到期时间未识别';
  }

  private cloudAvailable(): boolean {
    return this.savedToken.length > 0 && this.protocolConfigured;
  }

  private dataSourceHint(): string {
    if (!this.protocolConfigured) {
      return '云端只读需要 app 级协议参数；当前构建未配置。';
    }
    if (this.savedToken.length === 0) {
      return '保存有效 eApp token 后即可切换到云端只读。';
    }
    return '云端只读只读取车况；写操作保持关闭。';
  }

  private async saveToken(): Promise<void> {
    const normalized: string = TokenTools.normalizeToken(this.input);
    const expiry: number | null = TokenTools.jwtExpiryEpochSeconds(normalized);
    if (normalized.length === 0) {
      this.message = '请先粘贴 eApp token';
      this.isError = true;
      return;
    }
    if (normalized.split('.').length < 3 || expiry === null) {
      this.message = '未识别到完整 JWT 或 exp，请检查 token';
      this.isError = true;
      return;
    }
    if (expiry <= Math.floor(Date.now() / 1000)) {
      this.message = 'token 已过期，请重新从星途 App 获取';
      this.isError = true;
      return;
    }

    try {
      await this.store.saveToken(normalized);
      this.input = '';
      this.message = '已保存到系统安全存储';
      this.isError = false;
      this.onSaved(normalized);
    } catch {
      this.message = '保存失败，请稍后重试';
      this.isError = true;
    }
  }

  private async clearToken(): Promise<void> {
    try {
      await this.store.clearToken();
      this.message = '已清除本机保存的 token';
      this.isError = false;
      this.onCleared();
    } catch {
      this.message = '清除失败，请稍后重试';
      this.isError = true;
    }
  }

  @Builder
  statusCard() {
    Row({ space: 10 }) {
      Row() {
        SymbolGlyph($r('sys.symbol.lock_fill'))
          .fontSize(18)
          .fontColor([COLOR_ACCENT])
      }
      .width(34)
      .height(34)
      .borderRadius(11)
      .backgroundColor(COLOR_ACCENT_SOFT)
      .justifyContent(FlexAlign.Center)

      Column({ space: 2 }) {
        Text(this.savedToken.length > 0 ? '已保存到系统安全存储' : '尚未保存 eApp token')
          .fontSize(12.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT_PRIMARY)
        Text(this.savedStatusText())
          .fontSize(11)
          .fontColor(COLOR_TEXT_MUTED)
          .maxLines(2)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (this.savedToken.length > 0) {
        Text('清除')
          .fontSize(11.5)
          .fontColor(COLOR_WARN)
          .padding(6)
          .onClick(() => {
            this.clearToken();
          })
      }
    }
    .width('100%')
    .padding(13)
    .borderRadius(16)
    .backgroundColor(COLOR_SURFACE)
    .border({ width: 1, color: COLOR_LINE })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  sourceOption(label: string, selected: boolean, enabled: boolean, action: () => void) {
    Text(label)
      .fontSize(11.5)
      .fontWeight(selected ? FontWeight.Medium : FontWeight.Regular)
      .fontColor(!enabled ? COLOR_TEXT_FAINT : selected ? COLOR_ACCENT : COLOR_TEXT_PRIMARY)
      .textAlign(TextAlign.Center)
      .layoutWeight(1)
      .padding({ top: 10, bottom: 10 })
      .borderRadius(12)
      .backgroundColor(selected ? COLOR_ACCENT_SOFT : COLOR_SURFACE)
      .border({ width: 1, color: selected ? COLOR_ACCENT : COLOR_LINE_STRONG })
      .onClick(() => {
        if (enabled) {
          action();
        }
      })
  }

  @Builder
  dataSourceCard() {
    Column({ space: 9 }) {
      Row() {
        Text('数据源')
          .fontSize(12.5)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT_PRIMARY)
          .layoutWeight(1)
        Text(this.protocolConfigured ? '协议参数已配置' : '协议参数未配置')
          .fontSize(10.5)
          .fontColor(this.protocolConfigured ? COLOR_ACCENT : COLOR_WARN)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: 8 }) {
        this.sourceOption('演示数据', this.mode === DataSourceMode.DEMO, true, () => {
          this.onSelectMode(DataSourceMode.DEMO);
          this.message = '已切换到演示数据';
          this.isError = false;
        })
        this.sourceOption('云端只读', this.mode === DataSourceMode.CLOUD, this.cloudAvailable(), () => {
          this.onSelectMode(DataSourceMode.CLOUD);
          this.message = '正在切换到云端只读数据';
          this.isError = false;
        })
      }
      .width('100%')

      Text(this.dataSourceHint())
        .fontSize(10.5)
        .lineHeight(15)
        .fontColor(COLOR_TEXT_MUTED)
        .width('100%')
    }
    .width('100%')
    .padding(13)
    .borderRadius(16)
    .backgroundColor(COLOR_SURFACE)
    .border({ width: 1, color: COLOR_LINE })
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#000000')
        .opacity(0.64)
        .onClick(() => {
          this.onDismiss();
        })

      Column({ space: 12 }) {
        Row()
          .width(38)
          .height(4)
          .borderRadius(2)
          .backgroundColor(COLOR_LINE_STRONG)

        Row() {
          Column({ space: 2 }) {
            Text('CREDENTIALS')
              .fontSize(10)
              .fontWeight(FontWeight.Medium)
              .letterSpacing(1.1)
              .fontColor(COLOR_TEXT_MUTED)
            Text('连接与凭据')
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_PRIMARY)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Row() {
            SymbolGlyph($r('sys.symbol.xmark'))
              .fontSize(18)
              .fontColor([COLOR_TEXT_MUTED])
          }
          .width(38)
          .height(38)
          .borderRadius(13)
          .backgroundColor(COLOR_SURFACE)
          .border({ width: 1, color: COLOR_LINE })
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.onDismiss();
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text('eApp token 只保存在本机系统安全存储中。保存后可在下方选择演示数据或云端只读；云端模式只读取车况，不启用写操作。')
          .fontSize(12)
          .lineHeight(19)
          .fontColor(COLOR_TEXT_MUTED)
          .width('100%')

        Scroll() {
          Column({ space: 12 }) {
            this.statusCard()
            this.dataSourceCard()

            TextInput({ placeholder: '粘贴 eApp token（eyJ...）', text: this.input })
              .type(InputType.Password)
              .showPasswordIcon(true)
              .fontSize(12)
              .fontFamily('monospace')
              .fontColor(COLOR_TEXT_PRIMARY)
              .placeholderColor(COLOR_TEXT_FAINT)
              .backgroundColor(COLOR_SURFACE)
              .borderRadius(14)
              .border({ width: 1, color: COLOR_LINE_STRONG })
              .padding({ left: 12, right: 12, top: 12, bottom: 12 })
              .height(52)
              .onChange((value: string) => {
                this.input = value;
                this.message = '';
              })

            if (this.message.length > 0) {
              Text(this.message)
                .fontSize(11.5)
                .fontColor(this.isError ? COLOR_WARN : COLOR_ACCENT)
                .width('100%')
            }

            Row({ space: 10 }) {
              Button('安全保存', { type: ButtonType.Normal })
                .fontSize(12.5)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_ON_ACCENT)
                .backgroundColor(COLOR_ACCENT)
                .borderRadius(14)
                .height(46)
                .layoutWeight(1)
                .onClick(() => {
                  this.saveToken();
                })

              Button('关闭', { type: ButtonType.Normal })
                .fontSize(12.5)
                .fontWeight(FontWeight.Medium)
                .fontColor(COLOR_TEXT_PRIMARY)
                .backgroundColor(COLOR_SURFACE)
                .border({ width: 1, color: COLOR_LINE_STRONG })
                .borderRadius(14)
                .height(46)
                .layoutWeight(1)
                .onClick(() => {
                  this.onDismiss();
                })
            }
            .width('100%')

            Text('只读阶段不会展示或记录完整 token。明文仅用于本地校验与换取 sdk_token；未配置协议参数时不会发起云端请求。')
              .fontSize(10.5)
              .lineHeight(16)
              .fontColor(COLOR_TEXT_FAINT)
              .width('100%')
          }
          .width('100%')
        }
        .scrollBar(BarState.Off)
        .constraintSize({ maxHeight: 520 })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 14, bottom: 14 })
      .backgroundColor(COLOR_SURFACE_LOW)
      .borderRadius({ topLeft: 26, topRight: 26 })
      .onClick(() => {})
    }
    .width('100%')
    .height('100%')
  }
}
