import { FeatureTabData } from '../data/FeatureTabs';
import { DARK_THEME, ThemePalette } from '../theme/Theme';

@Component
export struct FeatureView {
  @StorageProp('themePalette') palette: ThemePalette = DARK_THEME;
  @Require @Prop tab: FeatureTabData;
  @Require @Prop iconRes: Resource;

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
  planCard() {
    Column() {
      Row() {
        Column({ space: 2 }) {
          Text('ROADMAP')
            .fontSize(10)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.textMuted)
            .letterSpacing(1)
          Text('计划能力')
            .fontSize(15)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.palette.textPrimary)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text('尚未启用')
          .fontSize(10)
          .fontColor(this.palette.textMuted)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .border({ width: 1, color: this.palette.lineStrong })
          .borderRadius(100)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      ForEach(this.tab.items, (item: string, index: number) => {
        Column() {
          if (index > 0) {
            Divider()
              .color(this.palette.line)
          }
          Row({ space: 10 }) {
            SymbolGlyph($r('sys.symbol.ohos_circle'))
              .fontSize(16)
              .fontColor([this.palette.textFaint])
              .margin({ top: 2 })
            Text(item)
              .fontSize(12)
              .fontColor(this.palette.textMuted)
              .lineHeight(19)
              .layoutWeight(1)
          }
          .width('100%')
          .padding({ top: 11, bottom: 11 })
          .alignItems(VerticalAlign.Top)
        }
        .width('100%')
      }, (item: string) => item)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 15, bottom: 15 })
    .borderRadius(18)
    .backgroundColor(this.palette.surface)
    .border({ width: 1, color: this.palette.line })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  notice() {
    Row({ space: 8 }) {
      SymbolGlyph($r('sys.symbol.info_circle'))
        .fontSize(16)
        .fontColor([this.palette.accent])
        .margin({ top: 1 })
      Text('当前阶段只接通只读演示数据。写操作与未验证能力不会出现在可用入口里。')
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

  build() {
    Scroll() {
      Column({ space: 12 }) {
        this.headerCard()
        this.planCard()
        this.notice()
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 24 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
  }
}
