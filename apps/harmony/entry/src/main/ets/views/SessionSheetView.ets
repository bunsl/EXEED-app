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
  onDismiss: () => void = () => {};
  onSaved: (token: string) => void = (token: string) => {};
  onCleared: () => void = () => {};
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

        Text('token 只保存在本机系统安全存储中，用于后续接入 EXEED 云端只读接口。当前首页仍是演示数据，不会因为保存 token 而发起网络请求。')
          .fontSize(12)
          .lineHeight(19)
          .fontColor(COLOR_TEXT_MUTED)
          .width('100%')

        Scroll() {
          Column({ space: 12 }) {
            this.statusCard()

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

            Text('只读阶段不会展示或记录完整 token。明文仅用于本地校验与后续换取 sdk_token；网络请求尚未启用。')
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
