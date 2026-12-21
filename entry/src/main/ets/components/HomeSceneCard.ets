/*
 * 鸿米家（miha）— HarmonyOS NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 鸿米家（miha）项目开发者
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { HwColor, HwSpace, MijiaOverviewCardPressed, MijiaOverviewCardText, MijiaOverviewCardValue } from '../utils/DesignTokens';
import { IconCircleButton } from './IconCircleButton';
import {
  buildCardPointLightEffect,
  buildCardSystemMaterial,
  cardBlurStyle,
  cardGlassBorderColor,
  cardGlassBorderWidth,
  surfaceCardBackground
} from '../utils/SystemMaterial';

@Component
export struct HomeLocalSceneCard {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop titleFontFamily: string = '';
  @Prop subtitleFontFamily: string = '';
  @Prop actionFontFamily: string = '';
  @Prop baseFontWeight: number = 400;
  @Prop isDarkMode: boolean = false;
  @Prop glassCardEnabled: boolean = true;
  @Prop immersiveLightEnabled: boolean = true;
  @Prop leftHandMode: boolean = false;
  onDelete: () => void = () => {};
  onRun: () => void = () => {};

  @Builder
  runPill() {
    Row({ space: 4 }) {
      Text('执行')
        .fontFamily(this.actionFontFamily)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(HwColor.accentText)
    }
    .height(44)
    .padding({ left: 16, right: 16 })
    .borderRadius(22)
    .backgroundColor(HwColor.accentFill)
    .alignItems(VerticalAlign.Center)
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.onRun();
    })
  }

  build() {
    Row({ space: 12 }) {
      if (this.leftHandMode) {
        this.runPill()
      } else {
        Image($r('app.media.ic_tab_home_on'))
          .width(22)
          .height(22)
          .objectFit(ImageFit.Contain)
      }
      Column({ space: 4 }) {
        Text(this.title)
          .fontFamily(this.titleFontFamily)
          .fontWeight(this.baseFontWeight)
          .fontSize(15)
          .fontColor(HwColor.textPrimary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.subtitle)
          .fontFamily(this.subtitleFontFamily)
          .fontWeight(this.baseFontWeight)
          .fontSize(12)
          .fontColor(MijiaOverviewCardText)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      IconCircleButton({
        symbol: $r('sys.symbol.trash'),
        buttonSize: 32,
        iconSize: 16,
        tint: MijiaOverviewCardText,
        onAction: () => {
          this.onDelete();
        }
      })
      if (!this.leftHandMode) {
        this.runPill()
      }
    }
    .width('100%')
    .padding(HwSpace.lg)
    .borderRadius(20)
    .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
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
      false,
      true
    ))
    .animation({ duration: 240, curve: Curve.EaseInOut })
    .stateStyles({
      pressed: {
        .backgroundColor(MijiaOverviewCardPressed)
      },
      normal: {
        .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
      }
    })
  }
}

@Component
export struct HomeCloudSceneCard {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop titleFontFamily: string = '';
  @Prop subtitleFontFamily: string = '';
  @Prop actionFontFamily: string = '';
  @Prop baseFontWeight: number = 400;
  @Prop isDarkMode: boolean = false;
  @Prop glassCardEnabled: boolean = true;
  @Prop immersiveLightEnabled: boolean = true;
  @Prop leftHandMode: boolean = false;
  onRun: () => void = () => {};

  @Builder
  runPill() {
    Row({ space: 4 }) {
      Text('执行')
        .fontFamily(this.actionFontFamily)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor(HwColor.accentText)
    }
    .height(44)
    .padding({ left: 16, right: 16 })
    .borderRadius(22)
    .backgroundColor(HwColor.accentFill)
    .alignItems(VerticalAlign.Center)
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Row({ space: 14 }) {
      if (this.leftHandMode) {
        this.runPill()
      } else {
        Stack({ alignContent: Alignment.Center }) {
          Image($r('app.media.ic_scene_bolt'))
            .width(20)
            .height(20)
            .objectFit(ImageFit.Contain)
        }
        .width(38)
        .height(38)
        .borderRadius(12)
        .backgroundColor(HwColor.accentFill)
      }

      Column({ space: 3 }) {
        Text(this.title)
          .fontFamily(this.titleFontFamily)
          .fontWeight(FontWeight.Medium)
          .fontSize(15)
          .fontColor(HwColor.textPrimary)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.subtitle)
          .fontFamily(this.subtitleFontFamily)
          .fontWeight(this.baseFontWeight)
          .fontSize(12)
          .fontColor(HwColor.textSecondary)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (this.leftHandMode) {
        Stack({ alignContent: Alignment.Center }) {
          Image($r('app.media.ic_scene_bolt'))
            .width(20)
            .height(20)
            .objectFit(ImageFit.Contain)
        }
        .width(38)
        .height(38)
        .borderRadius(12)
        .backgroundColor(HwColor.accentFill)
      } else {
        this.runPill()
      }
    }
    .width('100%')
    .padding(HwSpace.lg)
    .borderRadius(20)
    .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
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
      false,
      true
    ))
    .animation({ duration: 240, curve: Curve.EaseInOut })
    .stateStyles({
      pressed: {
        .backgroundColor(MijiaOverviewCardPressed)
      },
      normal: {
        .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
      }
    })
    .onClick(() => {
      this.onRun();
    })
  }
}
