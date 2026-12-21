/*
 * 鸿米家（miha）— HarmonyOS NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 鸿米家（miha）项目开发者
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { HwColor } from '../utils/DesignTokens';
import {
  buildCardPointLightEffect,
  buildCardSystemMaterial,
  cardBlurStyle,
  cardGlassBorderColor,
  cardGlassBorderWidth,
  deviceCardBackground
} from '../utils/SystemMaterial';

@Component
export struct HomeDeviceCard {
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
      if (this.iconUrl.length > 0 && !this.iconLoadFailed) {
        Image(this.iconUrl)
          .width(50)
          .height(50)
          .objectFit(ImageFit.Contain)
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

  build() {
    Stack({ alignContent: this.leftHandMode ? Alignment.TopStart : Alignment.TopEnd }) {
      Column() {
        Row() {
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
            .maxLines(1)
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
                  ? (this.isDarkMode ? '#FBBF24' : '#D97706')
                  : (this.isPowerOn ? (this.isDarkMode ? '#34D399' : '#059669') : this.textSecondaryColor))
              Circle().width(3).height(3).fill(this.textSecondaryColor).opacity(0.6)
            }
            Text(this.locationText.length > 0 ? this.locationText : '未分配房间')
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
      .systemMaterial(buildCardSystemMaterial(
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
