/*
 * 鸿米家（miha）— HarmonyOS NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 鸿米家（miha）项目开发者
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { RouterStatus, routerSpeeds } from '../utils/RouterStatus';
import { HwColor } from '../utils/DesignTokens';
import {
  buildCardPointLightEffect,
  cardBlurStyle,
  cardGlassBorderColor,
  cardGlassBorderWidth,
  cardMaterialModifier,
  deviceCardBackground
} from '../utils/SystemMaterial';

@Component
export struct HomeDeviceCard {
  @Prop appearance: string = 'classic';
  @Prop router: boolean = false;
  @Prop isLight: boolean = false;
  @Prop routerReading: RouterStatus | undefined = undefined;
  @Prop displayName: string = '';
  @Prop locationText: string = '未分配房间';
  @Prop statusText: string = '';
  @Prop showStatus: boolean = false;
  @Prop @Watch('onIconUrlChange') iconUrl: string = '';
  @Prop fallbackIcon: Resource = $r('app.media.ic_dev_generic');
  @Prop online: boolean = false;
  @Prop isFavorite: boolean = false;
  @Prop hasQuickSwitch: boolean = false;
  @Prop isPowerKnown: boolean = false;
  @Prop isPowerOn: boolean = false;
  @Prop isPending: boolean = false;
  @Prop isDarkMode: boolean = false;
  @Prop glassCardEnabled: boolean = true;
  @Prop immersiveLightEnabled: boolean = true;
  @Prop leftHandMode: boolean = false;
  @Prop nameFontFamily: string = '';
  @Prop textPrimaryColor: ResourceColor = HwColor.textPrimary;
  @Prop textSecondaryColor: ResourceColor = HwColor.textSecondary;
  @State private iconLoadFailed: boolean = false;
  onOpen: () => void = () => {};
  onToggle: () => void = () => {};

  onIconUrlChange(): void {
    this.iconLoadFailed = false;
  }

  @Builder
  deviceIconBlock() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.isLight) {
        Column()
          .width(58).height(58)
          .radialGradient({
            center: ['50%', '53%'], radius: 29,
            colors: [['#50FFF3D9', 0], ['#00FFF3D9', 1]]
          })
          .opacity(this.online && this.isPowerKnown && this.isPowerOn ? 1 : 0)
          .animation({ duration: 240, curve: Curve.EaseOut })
          .accessibilityLevel('no')
      }
      if (this.iconUrl.length > 0 && !this.iconLoadFailed) {
        Image(this.iconUrl)
          .width(50)
          .height(50)
          .objectFit(ImageFit.Contain)
          .autoResize(false).interpolation(ImageInterpolation.High)
          .opacity(this.online ? 1 : 0.45)
          .accessibilityLevel('no')
          .onError(() => {
            this.iconLoadFailed = true;
          })
      } else {
        Image(this.fallbackIcon)
          .width(46)
          .height(46)
          .objectFit(ImageFit.Contain)
          .opacity(this.online ? 1 : 0.48)
          .accessibilityLevel('no')
      }
    }
    .width(50)
    .height(50)
  }

  @Builder
  routerCount() {
    Text(this.routerReading?.count + ' 台在线')
      .fontSize(12)
      .fontColor(this.textSecondaryColor)
      .margin({ top: 5 })
  }

  build() {
    if (this.appearance === 'tank') {
      this.tankCard()
    } else if (this.appearance === 'rooms' || this.appearance === 'scenes') {
      this.deviceRow()
    } else {
      this.classicCard()
    }
  }

  @Builder
  rowPower() {
    Button({ type: ButtonType.Capsule }) {
      if (this.isPending) {
        LoadingProgress().width(21).height(21).color(HwColor.primary)
      } else if (this.appearance === 'rooms' && this.isPowerKnown) {
        Row() {
          Row().width(22).height(22).borderRadius(11).backgroundColor(Color.White)
        }
        .width(48).height(28).padding(3).borderRadius(14)
        .justifyContent(this.isPowerOn ? FlexAlign.End : FlexAlign.Start)
        .backgroundColor(this.isPowerOn ? HwColor.primary : (this.isDarkMode ? '#526273' : '#CDD2D8'))
      } else {
        Stack() {
          SymbolGlyph(this.isPowerKnown ? $r('sys.symbol.power') : $r('sys.symbol.arrow_counterclockwise'))
            .fontSize(21)
            .fontColor([this.isPowerOn && this.isPowerKnown || this.isDarkMode ? Color.White : HwColor.textPrimary])
        }
        .width(this.appearance === 'tank' ? 42 : 38).aspectRatio(1).borderRadius(24)
        .backgroundColor(this.isPowerOn && this.isPowerKnown ? '#00BAFA' :
          (this.isDarkMode ? '#435367' : '#E3EBF3'))
      }
    }
    .width(48).height(48).padding(0).backgroundColor(Color.Transparent)
    .enabled(!this.isPending)
    .accessibilityText(this.displayName + '，' + this.statusText + (this.isPowerKnown ? '，切换电源' : '，刷新状态'))
    .onClick(() => this.onToggle())
  }

  @Builder
  tankCard() {
    Stack({ alignContent: Alignment.BottomStart }) {
      Image(this.isDarkMode ? $r('app.media.zhiju_tank') : $r('app.media.zhiju_tank_day'))
        .width('100%').height('100%').objectFit(ImageFit.Cover)
        .opacity(this.online ? 1 : 0.5).accessibilityLevel('no')
      Column({ space: 6 }) {
        Text(this.displayName)
          .fontFamily(this.nameFontFamily).fontColor(this.isDarkMode ? Color.White : '#103E49').fontWeight(FontWeight.Bold)
          .maxFontSize(19).minFontSize(14).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        Row({ space: 5 }) {
          Row().width(6).height(6).borderRadius(3).backgroundColor(this.online ? '#51E8D4' : '#FBBF24')
          Text(this.showStatus ? this.statusText : '在线')
            .fontSize(13).fontColor(this.online ? (this.isDarkMode ? '#8BF8EA' : '#00665E') : (this.isDarkMode ? '#FBBF24' : '#884800'))
          if (this.isFavorite) {
            SymbolGlyph($r('sys.symbol.star_fill')).fontSize(12).fontColor(['#F5A623'])
          }
        }
      }
      .width('100%').height('100%').alignItems(HorizontalAlign.Start)
      .padding({ top: 21, left: 20, right: '50%' })
      .linearGradient({ angle: 90, colors: this.isDarkMode
        ? [['#A6001828', 0], ['#55001828', 0.42], ['#00001828', 0.64]]
        : [['#CCEDFFFF', 0], ['#88EDFFFF', 0.42], ['#00EDFFFF', 0.64]] })
      .onClick(() => this.onOpen())

      if (this.hasQuickSwitch) {
        Row() {
          this.rowPower()
        }.margin({ left: 17, bottom: 19 })
      }
    }
    .width('100%').aspectRatio(2.4).constraintSize({ minHeight: 152, maxHeight: 260 })
    .borderRadius(16).clip(true).backgroundColor(this.isDarkMode ? '#061B2A' : '#E2FAFA')
  }

  @Builder
  routerLink() {
    Row({ space: 2 }) {
      Text('局域网管理').fontSize(13).fontColor(this.isDarkMode ? '#42C9FB' : HwColor.accentText)
      SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(12)
        .fontColor([this.isDarkMode ? '#42C9FB' : HwColor.accentText])
    }
  }

  @Builder
  deviceRow() {
    Row({ space: 10 }) {
      if (this.hasQuickSwitch && this.leftHandMode) {
        this.rowPower()
      }
      Row({ space: this.appearance === 'scenes' ? 24 : 18 }) {
        this.deviceIconBlock()
        Column({ space: 5 }) {
          Row({ space: 4 }) {
            Text(this.displayName + (this.router && !this.displayName.includes('路由') ? ' · 路由器' : ''))
              .fontFamily(this.nameFontFamily).fontWeight(FontWeight.Medium).fontSize(16)
              .fontColor(this.online ? this.textPrimaryColor : this.textSecondaryColor)
              .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).flexShrink(1)
            if (this.isFavorite) {
              SymbolGlyph($r('sys.symbol.star_fill')).fontSize(12).fontColor(['#F5A623'])
            }
          }
          if (this.appearance === 'scenes' && this.router) {
            this.routerLink()
          } else if (this.appearance === 'scenes' && this.showStatus) {
            Row({ space: 6 }) {
              Row().width(6).height(6).borderRadius(3)
                .backgroundColor(!this.online ? '#FBBF24' : (this.isPowerOn ? '#21DABC' : '#92A1B2'))
              Text(this.statusText).fontSize(13).fontColor(this.textSecondaryColor)
                .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).flexShrink(1)
            }
          } else {
            Text() {
              if (this.showStatus) {
                Span(this.statusText + ' · ')
                  .fontColor(this.online && this.isPowerOn ? HwColor.accentText : this.textSecondaryColor)
              }
              Span((this.routerReading && routerSpeeds(this.routerReading)) || this.locationText)
            }.fontSize(13).fontColor(this.textSecondaryColor).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
        if (this.router && this.appearance !== 'scenes') {
          this.routerLink()
        }
      }
      .layoutWeight(1).constraintSize({ minHeight: this.appearance === 'scenes' ? 79 : 74 })
      .padding({ top: 10, bottom: 10 })
      .onClick(() => this.onOpen())
      if (this.hasQuickSwitch && !this.leftHandMode) {
        this.rowPower()
      }
    }
    .padding({ left: this.appearance === 'scenes' ? 21 : 5, right: 10 }).width('100%')
  }

  @Builder
  classicCard() {
    Stack({ alignContent: this.leftHandMode ? Alignment.TopStart : Alignment.TopEnd }) {
      Column() {
        Row() {
          if (this.routerReading?.count !== undefined && this.leftHandMode) {
            this.routerCount()
          }
          if (this.leftHandMode) {
            if (this.hasQuickSwitch) {
              Blank().width(44)
            }
            if (this.isFavorite) {
              SymbolGlyph($r('sys.symbol.star_fill'))
                .fontSize(13)
                .fontColor(['#F5A623'])
                .margin({ left: 6 })
            }
            Blank().layoutWeight(1)
            this.deviceIconBlock()
          } else {
            this.deviceIconBlock()
            Blank().layoutWeight(1)
            if (this.routerReading?.count !== undefined) {
              this.routerCount()
            }
            if (this.isFavorite) {
              SymbolGlyph($r('sys.symbol.star_fill'))
                .fontSize(13)
                .fontColor(['#F5A623'])
                .margin({ right: 6 })
            }
            if (this.hasQuickSwitch) {
              Blank().width(44)
            }
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
        .animation({ duration: 240, curve: Curve.EaseInOut })

        Blank().height(12)

        Column({ space: 4 }) {
          Text(this.displayName)
            .fontFamily(this.nameFontFamily)
            .fontWeight(FontWeight.Medium)
            .fontSize(15)
            .fontColor(this.online ? this.textPrimaryColor : this.textSecondaryColor)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Row({ space: 5 }) {
            if (this.showStatus) {
              Circle()
                .width(6)
                .height(6)
                .fill(!this.online
                  ? '#F59E0B'
                  : (this.isPowerOn ? '#10B981' : (this.isDarkMode ? '#64748B' : '#94A3B8')))
              Text(this.statusText)
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(!this.online
                  ? (this.isDarkMode ? '#FBBF24' : '#975009')
                  : (this.isPowerOn ? (this.isDarkMode ? '#34D399' : '#047454') : this.textSecondaryColor))
              Circle().width(3).height(3).fill(this.textSecondaryColor).opacity(0.6)
            }
            Text((this.routerReading && routerSpeeds(this.routerReading)) || this.locationText || '未分配房间')
              .minFontSize(9)
              .maxFontSize(12)
              .fontSize(12)
              .fontColor(this.textSecondaryColor)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .constraintSize({ minHeight: 138 })
      .padding(16)
      .borderRadius(20)
      .backgroundColor(deviceCardBackground(
        this.glassCardEnabled,
        this.isDarkMode,
        this.online && this.hasQuickSwitch && this.isPowerOn
      ))
      .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
      .border({
        width: cardGlassBorderWidth(this.glassCardEnabled),
        color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
      })
      .visualEffect(buildCardPointLightEffect(this.immersiveLightEnabled, this.isDarkMode))
      .attributeModifier(cardMaterialModifier(
        this.glassCardEnabled,
        this.immersiveLightEnabled,
        this.isDarkMode,
        this.online && this.hasQuickSwitch && this.isPowerOn,
        true
      ))
      .stateStyles({
        pressed: {
          .opacity(0.84)
        },
        normal: {
          .opacity(1)
        }
      })
      .onClick(() => {
        this.onOpen();
      })

      if (this.hasQuickSwitch) {
        Button({ type: ButtonType.Circle }) {
          if (this.isPending) {
            LoadingProgress().width(22).height(22).color(HwColor.primary)
          } else {
            SymbolGlyph(this.isPowerKnown ? $r('sys.symbol.power') : $r('sys.symbol.arrow_counterclockwise'))
              .fontSize(20)
              .fontColor([this.isPowerOn
                ? Color.White : (this.isDarkMode ? '#CBD9E4' : '#4A5568')])
          }
        }
        .width(36)
        .height(36)
        .responseRegion({ x: -4, y: -4, width: 44, height: 44 })
        .margin(this.leftHandMode ? { top: 16, left: 16 } : { top: 16, right: 16 })
        .backgroundColor(this.isPowerOn && !this.isPending
          ? HwColor.primary : (this.isDarkMode ? '#2C3A48' : '#D9E5F0'))
        .animation({ duration: 240, curve: Curve.EaseInOut })
        .accessibilityText(this.displayName + '，' + this.statusText +
          (this.isPowerKnown ? '，切换电源' : '，刷新状态'))
        .onClick(() => {
          this.onToggle();
        })
      }
    }
    .width('100%')
  }
}
