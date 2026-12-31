/*
 * 鸿米家（miha）— HarmonyOS NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 鸿米家（miha）项目开发者
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { LengthMetrics, uiAppearance } from '@kit.ArkUI';
import { bundleManager, common, ConfigurationConstant } from '@kit.AbilityKit';
import { iconFile, iconInstalled, installIcon } from '../services/CustomIcon';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo as fs, picker } from '@kit.CoreFileKit';
import { text } from '@kit.ArkGraphics2D';
import { HwColor, HwRadius, HwSpace, MijiaOverviewCardText, MijiaOverviewCardValue } from '../utils/DesignTokens';
import { loadCustomFonts, resolveAppFontFamily } from '../utils/CustomFonts';
import { IconCircleButton } from '../components/IconCircleButton';
import { AppBackground, WALLPAPER_PRESETS, WallpaperPresetOption } from '../components/AppBackground';
import { HOME_LAYOUTS, saveHomeWallpaper } from '../storage/HomeWallpaperStore';
import { HOME_WALLPAPERS, HomeWallpaperOption } from '../utils/HomeWallpaper';
import { layoutTitle } from '../utils/HomeLayout';
import { AppSettingsStore } from '../storage/AppSettingsStore';
import { FeedbackLogService } from '../services/FeedbackLogService';
import { Haptic } from '../utils/Haptic';
import {
  cardBlurStyle,
  cardGlassBorderColor,
  cardGlassBorderWidth,
  cardMaterialModifier,
  describeSystemMaterialStatus,
  headerBarBackground,
  headerBarBlurStyle,
  surfaceCardBackground
} from '../utils/SystemMaterial';

@Entry
@Component
struct AppearanceSettingsPage {
  private appFontFamily(content: string): string {
    return resolveAppFontFamily(content, this.fontMode, this.fontFamilyZh, this.fontFamilyEn);
  }
  @StorageProp('statusBarHeight') statusBarHeight: number = 0;
  @StorageProp('isDarkMode') isDarkMode: boolean = false;
  @StorageLink('backgroundImage') wallpaperImage: string = '';
  @StorageLink('wallpaperPreset') wallpaperPreset: string = '';
  @StorageLink('wallpaperBlur') wallpaperBlur: number = 24;
  @StorageLink('wallpaperDim') wallpaperDim: number = 38;
  @StorageLink('autoMultiColumn') autoMultiColumn: boolean = false;
  @StorageLink('fontMode') fontMode: string = 'system';
  @StorageLink('fontFamilyEn') fontFamilyEn: string = 'system';
  @StorageLink('fontFamilyZh') fontFamilyZh: string = 'system';
  @StorageLink('fontSizeMode') fontSizeMode: string = 'system';
  @StorageLink('fontSizeValue') fontSizeValue: number = 16;
  @StorageLink('fontWeightMode') fontWeightMode: string = 'system';
  @StorageLink('fontWeightValue') fontWeightValue: number = 400;
  @StorageProp('homeWallpapers') homeWallpapers: Record<string, string> = {};
  @State private editingLayout: string = 'classic';
  @StorageProp('homeLayout') @Watch('syncEditingLayout') homeLayout: string = 'classic';

  private syncEditingLayout(): void {
    this.editingLayout = this.homeLayout;
  }
  @StorageLink('cardsFromTop') cardsFromTop: boolean = true;
  @StorageLink('glassCardEnabled') glassCardEnabled: boolean = true;
  @StorageLink('immersiveLightEnabled') immersiveLightEnabled: boolean = true;
  @StorageLink('customFonts') customFonts: string[] = [];
  @State appIcon: string = '';
  @State themeMode: number = AppSettingsStore.getNumber('themeMode', ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
  @State hasAlternateIcons: boolean = false;
  @State savedIcon: string = '';
  @State customInstalled: boolean = false;
  @State changingIcon: boolean = false;
  @State backgroundMessage: string = '';
  @State fontMessage: string = '';
  @State availableFonts: string[] = [];

  aboutToAppear(): void {
    FeedbackLogService.setCurrentPage('外观设置页');
    this.editingLayout = this.homeLayout;
    this.loadCustomFonts();
    this.refreshAvailableFonts();
    this.applyFontSizeScale();
  }

  onPageShow(): void {
    this.refreshAvailableFonts();
    this.readAppIcon();
  }

  private changeTheme(mode: ConfigurationConstant.ColorMode): void {
    if (mode === this.themeMode) return;
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    try {
      AppSettingsStore.setNumber('themeMode', mode);
      context.getApplicationContext().setColorMode(mode);
      this.themeMode = mode;
    } catch (_err) {
      AppSettingsStore.setNumber('themeMode', this.themeMode);
      this.getUIContext().getPromptAction().showToast({ message: '深色模式切换失败' });
    }
  }

  @Builder
  themeOption(label: string, mode: ConfigurationConstant.ColorMode) {
    Text(label).layoutWeight(1).height(40).fontSize(14).textAlign(TextAlign.Center)
      .fontColor(this.themeMode === mode ? HwColor.accentText : HwColor.textSecondary)
      .borderRadius(10).backgroundColor(this.themeMode === mode ? HwColor.accentFill : Color.Transparent)
      .accessibilityText(label + (this.themeMode === mode ? '，已选' : ''))
      .onClick(() => this.changeTheme(mode))
  }

  private async readAppIcon(): Promise<void> {
    if (typeof bundleManager.getAlternateIcons !== 'function' ||
      typeof bundleManager.setAlternateIcon !== 'function') return;
    try {
      const icons = await bundleManager.getAlternateIcons();
      this.appIcon = icons.find(icon => icon.enabled)?.iconName ?? '';
      this.hasAlternateIcons = icons.length > 0;
    } catch (_err) {
      this.hasAlternateIcons = false;
      return;
    }
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.savedIcon = fs.accessSync(iconFile(context)) ? 'file://' + iconFile(context) : '';
      this.customInstalled = this.savedIcon.length > 0 && await iconInstalled(context);
    } catch (_err) {
      this.customInstalled = false;
    }
  }

  private async changeAppIcon(name: string): Promise<void> {
    if (this.changingIcon || this.appIcon === name) return;
    this.changingIcon = true;
    try {
      await bundleManager.setAlternateIcon(name);
      await this.readAppIcon();
    } catch (_err) {
      this.getUIContext().getPromptAction().showToast({ message: '桌面图标更换失败，请稍后重试' });
    } finally {
      this.changingIcon = false;
    }
  }

  @Builder
  appIconOption(name: string, label: string, icon: ResourceStr) {
    Column({ space: 6 }) {
      if (name === 'album') {
        Stack() {
          SymbolGlyph($r('sys.symbol.plus')).fontSize(24).fontColor([HwColor.accentText])
        }
        .width('85%').constraintSize({ maxWidth: 58 }).aspectRatio(1).borderRadius('23%')
        .backgroundColor(HwColor.accentFill)
      } else {
        Image(icon).width('85%').constraintSize({ maxWidth: 58 }).aspectRatio(1).borderRadius('23%')
          .objectFit(ImageFit.Cover).clip(true)
      }
      Text(this.appIcon === name ? '✓ ' + label : label)
        .fontSize(13).fontColor(this.appIcon === name ? HwColor.accentText : HwColor.textPrimary)
    }
    .padding({ top: 8, bottom: 8 })
    .layoutWeight(1)
    .borderRadius(14)
    .backgroundColor(this.appIcon === name ? HwColor.accentFill : Color.Transparent)
    .accessibilityGroup(true)
    .accessibilityText(name === 'album' ? '从相册选择桌面图标' : name === 'reuse' ? '重新签装上次图标' :
      label + (this.appIcon === name ? '，当前图标' : '，设为桌面图标'))
    .enabled(!this.changingIcon)
    .onClick(() => {
      if (name === 'album') this.pickBackgroundImage('icon');
      else if (name === 'reuse') this.reuseIcon();
      else this.changeAppIcon(name);
    })
  }

  private async reuseIcon(): Promise<void> {
    if (this.changingIcon) return;
    this.changingIcon = true;
    try {
      await installIcon(this.getUIContext().getHostContext() as common.UIAbilityContext);
    } catch (_err) {
      this.getUIContext().getPromptAction().showToast({ message: '无法签装，请检查轻启是否已安装' });
    } finally {
      this.changingIcon = false;
    }
  }

  private fontDir(): string {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    return `${context.filesDir}/custom_fonts`;
  }

  loadCustomFonts(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    loadCustomFonts(context.filesDir, this.customFonts);
  }

  async refreshAvailableFonts(): Promise<void> {
    const names: string[] = [];
    for (let i = 0; i < this.customFonts.length; i++) {
      const fileName = this.customFonts[i];
      const alias = fileName.substring(0, fileName.length - 4);
      if (names.indexOf(alias) < 0) {
        names.push(alias);
      }
    }
    try {
      const systemFonts = await text.getSystemFontFullNamesByType(text.SystemFontType.ALL);
      for (let i = 0; i < systemFonts.length; i++) {
        const family = systemFonts[i];
        if (names.indexOf(family) < 0) {
          names.push(family);
        }
      }
    } catch (err) {
    }
    this.availableFonts = names;
  }

  async pickBackgroundImage(layout: string = ''): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const imagePicker = new photoAccessHelper.PhotoViewPicker();
      const result = await imagePicker.select({
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1
      });
      if (result.photoUris.length === 0) {
        return;
      }
      const sourceUri = result.photoUris[0];
      const tempPath = `${context.cacheDir}/background_source`;
      let cropUri = sourceUri;
      try {
        try {
          fs.unlinkSync(tempPath);
        } catch (ignored) {
        }
        await fs.copyFile(sourceUri, tempPath);
        cropUri = `file://${tempPath}`;
      } catch (copyErr) {
        // Keep the picker URI when the sandbox copy is unavailable.
      }
      this.getUIContext().getRouter().pushUrl({
        url: 'pages/BackgroundCropPage',
        params: { sourceUri: cropUri, layout: layout }
      });
    } catch (err) {
      if (layout === 'icon') {
        this.getUIContext().getPromptAction().showToast({ message: '选择图片失败' });
      } else {
        this.backgroundMessage = '选择图片失败';
      }
    }
  }

  clearBackground(): void {
    this.wallpaperImage = '';
    this.wallpaperPreset = '';
    AppSettingsStore.delete('backgroundImage');
    AppSettingsStore.delete('wallpaperPreset');
    this.backgroundMessage = '已恢复默认纯净背景';
  }

  private selectWallpaperPreset(presetId: string): void {
    Haptic.soft();
    this.wallpaperPreset = presetId;
    AppSettingsStore.setString('wallpaperPreset', presetId);
    if (presetId.length === 0 && this.wallpaperImage.length > 0) {
      // 用户选择「纯净」时同时清空自定义照片，回到纯净默认背景
      this.wallpaperImage = '';
      AppSettingsStore.delete('backgroundImage');
    }
    this.backgroundMessage = '';
  }

  private updateWallpaperBlur(value: number): void {
    const rounded = Math.round(value);
    this.wallpaperBlur = rounded;
    AppSettingsStore.setNumber('wallpaperBlur', rounded);
  }

  private updateWallpaperDim(value: number): void {
    const rounded = Math.round(value);
    this.wallpaperDim = rounded;
    AppSettingsStore.setNumber('wallpaperDim', rounded);
  }

  private hasCustomBackground(): boolean {
    return this.wallpaperPreset.length > 0 || this.wallpaperImage.length > 0;
  }

  private presetSelected(presetId: string): boolean {
    if (presetId.length === 0) {
      return this.wallpaperPreset.length === 0 && this.wallpaperImage.length === 0;
    }
    return this.wallpaperPreset === presetId;
  }

  @Builder
  sectionTitle(title: string) {
    Text(title)
      .fontFamily(this.appFontFamily(title))
      .fontSize(12)
      .fontWeight(FontWeight.Medium)
      .fontColor(HwColor.textSecondary)
      .width('100%')
      .padding({ left: 6, top: 6 })
  }

  @Builder
  homeWallpaperTile(preset: HomeWallpaperOption) {
    Stack({ alignContent: Alignment.BottomStart }) {
      if (preset.image) {
        Image(this.isDarkMode && preset.night ? preset.night : preset.image).width('100%').height('100%').objectFit(ImageFit.Cover).accessibilityLevel('no')
      } else {
        Column().width('100%').height('100%')
          .linearGradient({ angle: 145, colors: [['#648FB5', 0], ['#365777', 1]] })
        SymbolGlyph($r('sys.symbol.arrow_counterclockwise')).fontSize(18).fontColor([Color.White])
          .position({ x: 10, y: 10 })
      }
      Text(preset.title)
        .width('100%').fontSize(12).fontColor(Color.White).fontWeight(FontWeight.Medium)
        .padding({ left: 9, top: 16, bottom: 7 })
        .linearGradient({ angle: 180, colors: [['#00051624', 0], ['#BA051624', 1]] })
      if ((this.homeWallpapers[this.editingLayout] || '') === preset.id) {
        Stack() {
          SymbolGlyph($r('sys.symbol.checkmark')).fontSize(11).fontColor([Color.White])
        }.width(19).height(19).borderRadius(10).backgroundColor('#008AF2')
        .position({ x: '100%', y: 6 }).markAnchor({ x: 25, y: 0 })
      }
    }
    .width('31.6%').aspectRatio(1.36).borderRadius(12).clip(true)
    .border({ width: 2, color: (this.homeWallpapers[this.editingLayout] || '') === preset.id ?
      HwColor.primary : Color.Transparent })
    .accessibilityText(preset.title + ((this.homeWallpapers[this.editingLayout] || '') === preset.id ? '，已选' : ''))
    .onClick(() => {
      Haptic.soft();
      saveHomeWallpaper(this.getUIContext().getHostContext()!.filesDir, this.editingLayout, preset.id);
      this.backgroundMessage = '';
    })
  }

  @Builder
  homeWallpaperCard() {
    Column({ space: 12 }) {
      Row({ space: 3 }) {
        ForEach(HOME_LAYOUTS, (layout: string) => {
          Text(layoutTitle(layout)).layoutWeight(1).height(36)
            .fontSize(14).textAlign(TextAlign.Center).maxLines(1)
            .fontColor(this.editingLayout === layout ? HwColor.accentText : HwColor.textSecondary)
            .fontWeight(this.editingLayout === layout ? FontWeight.Medium : FontWeight.Normal)
            .borderRadius(10).backgroundColor(this.editingLayout === layout ? HwColor.surface : Color.Transparent)
            .onClick(() => { this.editingLayout = layout; })
        }, (layout: string) => layout)
      }.width('100%').padding(3).borderRadius(12).backgroundColor(this.isDarkMode ? '#36000000' : '#0B1C4165')
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween, space: { cross: LengthMetrics.vp(7) } }) {
        ForEach(HOME_WALLPAPERS, (preset: HomeWallpaperOption) => {
          this.homeWallpaperTile(preset)
        }, (preset: HomeWallpaperOption) => preset.id || 'default')
      }.width('100%')
      Button() {
        Row({ space: 8 }) {
          if (this.homeWallpapers[this.editingLayout]?.startsWith('file://')) {
            Image(this.homeWallpapers[this.editingLayout]).width(32).height(26).objectFit(ImageFit.Cover).borderRadius(5)
            Text('更换照片').fontSize(14).fontColor(HwColor.accentText)
          } else {
            Image($r('app.media.ic_settings_wallpaper')).width(17).height(17).objectFit(ImageFit.Contain)
            Text('从相册选图').fontSize(14).fontColor(HwColor.accentText)
          }
        }
      }.width('100%').height(44).borderRadius(12).backgroundColor(HwColor.accentFill)
      .onClick(() => this.pickBackgroundImage(this.editingLayout))
    }
    .width('100%').padding(14).borderRadius(HwRadius.card)
    .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
  }

  @Builder
  backgroundStudioCard() {
    Column({ space: 16 }) {
      Row({ space: 8 }) {
        Text('氛围背景')
          .fontFamily(this.appFontFamily('氛围背景'))
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(HwColor.textPrimary)
          .layoutWeight(1)
        Text(this.wallpaperPreset.length > 0
          ? '内置氛围'
          : (this.wallpaperImage.length > 0 ? '自定义照片' : '纯净默认'))
          .fontSize(12)
          .fontColor(HwColor.textSecondary)
      }
      .width('100%')

      Row({ space: 8 }) {
        ForEach(WALLPAPER_PRESETS, (preset: WallpaperPresetOption) => {
          Column({ space: 6 }) {
            Stack({ alignContent: Alignment.Center }) {
              Column()
                .width('100%')
                .height(48)
                .borderRadius(12)
                .linearGradient({
                  angle: 160,
                  colors: this.isDarkMode ? preset.darkColors : preset.lightColors
                })
                .border({
                  width: this.presetSelected(preset.id) ? 2 : 1,
                  color: this.presetSelected(preset.id)
                    ? HwColor.primary
                    : (this.isDarkMode ? '#33FFFFFF' : '#1F000000')
                })
              if (this.presetSelected(preset.id)) {
                Stack({ alignContent: Alignment.Center }) {
                  SymbolGlyph($r('sys.symbol.checkmark'))
                    .fontSize(11)
                    .fontColor([Color.White])
                }
                .width(18)
                .height(18)
                .borderRadius(9)
                .backgroundColor(HwColor.primary)
              }
            }
            .width('100%')
            Text(preset.label)
              .fontSize(11)
              .fontWeight(this.presetSelected(preset.id) ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(this.presetSelected(preset.id) ? HwColor.primary : HwColor.textSecondary)
              .maxLines(1)
          }
          .layoutWeight(1)
          .onClick(() => {
            this.selectWallpaperPreset(preset.id);
          })
        }, (preset: WallpaperPresetOption) => preset.id || 'pure')
      }
      .width('100%')

      Row({ space: 10 }) {
        Button() {
          Row({ space: 6 }) {
            Image($r('app.media.ic_settings_wallpaper'))
              .width(16)
              .height(16)
              .objectFit(ImageFit.Contain)
            Text(this.wallpaperImage.length > 0 ? '更换照片' : '从相册选图')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(HwColor.accentText)
          }
        }
        .layoutWeight(1)
        .height(40)
        .borderRadius(12)
        .backgroundColor(HwColor.accentFill)
        .enabled(!this.autoMultiColumn)
        .onClick(() => {
          this.pickBackgroundImage();
        })

        if (this.hasCustomBackground()) {
          Button('恢复纯净')
            .height(40)
            .padding({ left: 16, right: 16 })
            .borderRadius(12)
            .fontSize(13)
            .fontColor(HwColor.textSecondary)
            .backgroundColor(this.isDarkMode ? '#26FFFFFF' : '#14000000')
            .enabled(!this.autoMultiColumn)
            .onClick(() => {
              this.showClearBackgroundDialog();
            })
        }
      }
      .width('100%')

      if (this.wallpaperImage.length > 0 && this.wallpaperPreset.length === 0) {
        Column({ space: 12 }) {
          Divider().color(this.isDarkMode ? '#22FFFFFF' : '#14000000')

          Column({ space: 4 }) {
            Row() {
              Text('背景虚化')
                .fontSize(13)
                .fontColor(HwColor.textPrimary)
                .layoutWeight(1)
              Text(`${Math.round(this.wallpaperBlur)}`)
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(HwColor.primary)
            }
            .width('100%')
            Slider({
              value: this.wallpaperBlur,
              min: 0,
              max: 60,
              step: 2,
              style: SliderStyle.InSet
            })
              .width('100%')
              .selectedColor(HwColor.primary)
              .onChange((val: number) => {
                this.updateWallpaperBlur(val);
              })
          }
          .width('100%')

          Column({ space: 4 }) {
            Row() {
              Text('柔雾蒙版')
                .fontSize(13)
                .fontColor(HwColor.textPrimary)
                .layoutWeight(1)
              Text(`${Math.round(this.wallpaperDim)}%`)
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(HwColor.primary)
            }
            .width('100%')
            Slider({
              value: this.wallpaperDim,
              min: 0,
              max: 80,
              step: 2,
              style: SliderStyle.InSet
            })
              .width('100%')
              .selectedColor(HwColor.primary)
              .onChange((val: number) => {
                this.updateWallpaperDim(val);
              })
          }
          .width('100%')
        }
        .width('100%')
      }

      if (this.autoMultiColumn) {
        Text('自动多栏开启时暂不支持自定义背景')
          .fontSize(12)
          .fontColor(HwColor.textSecondary)
      }
    }
    .width('100%')
    .padding(HwSpace.lg)
    .borderRadius(HwRadius.card)
    .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
    .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
    .border({
      width: cardGlassBorderWidth(this.glassCardEnabled),
      color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
    })
    .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
    .opacity(this.autoMultiColumn ? 0.55 : 1)
    .clip(true)
  }

  showClearBackgroundDialog(): void {
    this.getUIContext().showAlertDialog({
      title: '清空背景',
      message: '确定要清空当前自定义背景吗？清空后无法恢复。',
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '清空',
        fontColor: HwColor.danger,
        action: () => {
          this.clearBackground();
        }
      }
    });
  }

  async uploadFont(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      const documentPicker = new picker.DocumentViewPicker(context);
      const result = await documentPicker.select({
        maxSelectNumber: 1,
        fileSuffixFilters: ['.ttf', '.otf']
      });
      if (result.length === 0) {
        return;
      }
      const sourceUri = result[0];
      let srcFile: fs.File | undefined = undefined;
      let fileName = '';
      try {
        srcFile = fs.openSync(sourceUri, fs.OpenMode.READ_ONLY);
        fileName = srcFile.name;
      } catch (openErr) {
        this.fontMessage = '无法读取所选字体文件';
        return;
      }
      if (fileName.length === 0) {
        try {
          const rawName = sourceUri.split('/').pop() ?? '';
          fileName = decodeURIComponent(rawName);
        } catch (nameErr) {
          this.fontMessage = '无法识别字体文件名';
          return;
        }
      }
      if (srcFile === undefined) {
        this.fontMessage = '无法读取所选字体文件';
        return;
      }
      const lowerName = fileName.toLowerCase();
      if (!lowerName.endsWith('.ttf') && !lowerName.endsWith('.otf')) {
        fs.closeSync(srcFile);
        this.fontMessage = '仅支持 ttf / otf 字体文件';
        return;
      }
      const dir = this.fontDir();
      if (!fs.accessSync(dir)) {
        fs.mkdirSync(dir);
      }
      const ext = lowerName.endsWith('.ttf') ? '.ttf' : '.otf';
      const base = fileName.substring(0, fileName.length - 4);
      let targetName = fileName;
      let index = 1;
      while (fs.accessSync(`${dir}/${targetName}`)) {
        targetName = `${base}_${index}${ext}`;
        index++;
      }
      const targetPath = `${dir}/${targetName}`;
      const dstFile = fs.openSync(targetPath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC);
      try {
        const buffer = new ArrayBuffer(1024 * 1024);
        while (true) {
          const readLen = fs.readSync(srcFile.fd, buffer);
          if (readLen <= 0) {
            break;
          }
          fs.writeSync(dstFile.fd, buffer, { length: readLen });
        }
      } finally {
        fs.closeSync(dstFile);
        fs.closeSync(srcFile);
      }
      const alias = targetName.substring(0, targetName.length - 4);
      try {
        text.FontCollection.getGlobalInstance().loadFontSyncWithCheck(alias, `file://${targetPath}`);
      } catch (verifyErr) {
        try {
          fs.unlinkSync(targetPath);
        } catch (ignored) {
        }
        this.fontMessage = '字体文件无效，请上传有效的 ttf / otf 文件';
        return;
      }
      const nextFonts: string[] = this.customFonts.slice();
      nextFonts.push(targetName);
      this.customFonts = nextFonts;
      AppSettingsStore.setStringArray('customFonts', nextFonts);
      this.refreshAvailableFonts();
      this.fontMessage = '字体上传成功';
    } catch (err) {
      this.fontMessage = '上传字体失败';
    }
  }

  setFontMode(mode: string): void {
    this.fontMode = mode;
    AppSettingsStore.setString('fontMode', mode);
  }

  setFontFamily(isEnglish: boolean, family: string): void {
    if (isEnglish) {
      this.fontFamilyEn = family;
      AppSettingsStore.setString('fontFamilyEn', family);
    } else {
      this.fontFamilyZh = family;
      AppSettingsStore.setString('fontFamilyZh', family);
    }
  }

  setFontSizeMode(mode: string): void {
    this.fontSizeMode = mode;
    AppSettingsStore.setString('fontSizeMode', mode);
    this.applyFontSizeScale();
  }

  setFontWeightMode(mode: string): void {
    this.fontWeightMode = mode;
    AppSettingsStore.setString('fontWeightMode', mode);
  }

  onFontSizeChange(value: number): void {
    const rounded = Math.round(value);
    this.fontSizeValue = rounded;
    AppSettingsStore.setNumber('fontSizeValue', rounded);
    this.applyFontSizeScale();
  }

  onFontWeightChange(value: number): void {
    const weight = Math.round(value / 100) * 100;
    this.fontWeightValue = weight;
    AppSettingsStore.setNumber('fontWeightValue', weight);
  }

  private applyFontSizeScale(): void {
    try {
      const appContext = (this.getUIContext().getHostContext() as common.UIAbilityContext).getApplicationContext();
      let scale: number = 1;
      if (this.fontSizeMode === 'custom') {
        scale = this.fontSizeValue / 16;
      } else {
        scale = uiAppearance.getFontScale();
      }
      appContext.setFontSizeScale(scale);
    } catch (err) {
    }
  }

  private appFontWeight(): number {
    return this.fontWeightMode === 'custom' ? this.fontWeightValue : 400;
  }

  fontModeMenu(): MenuElement[] {
    return [
      {
        value: '跟随系统',
        action: () => {
          this.setFontMode('system');
        }
      },
      {
        value: '自定义字体',
        action: () => {
          this.setFontMode('custom');
        }
      }
    ];
  }

  fontFamilyMenu(isEnglish: boolean): MenuElement[] {
    const items: MenuElement[] = [
      {
        value: '跟随系统',
        action: () => {
          this.setFontFamily(isEnglish, 'system');
        }
      }
    ];
    for (let i = 0; i < this.availableFonts.length; i++) {
      const family = this.availableFonts[i];
      items.push({
        value: family,
        action: () => {
          this.setFontFamily(isEnglish, family);
        }
      });
    }
    return items;
  }

  fontSizeModeMenu(): MenuElement[] {
    return [
      {
        value: '跟随系统',
        action: () => {
          this.setFontSizeMode('system');
        }
      },
      {
        value: '自定义',
        action: () => {
          this.setFontSizeMode('custom');
        }
      }
    ];
  }

  fontWeightModeMenu(): MenuElement[] {
    return [
      {
        value: '跟随系统',
        action: () => {
          this.setFontWeightMode('system');
        }
      },
      {
        value: '自定义',
        action: () => {
          this.setFontWeightMode('custom');
        }
      }
    ];
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      AppBackground()
      Column() {
        Scroll() {
          Column({ space: 0 }) {
            Blank().height(56 + this.statusBarHeight)
            Column({ space: 12 }) {
              if (this.backgroundMessage.length > 0) {
                Text(this.backgroundMessage)
                  .fontFamily(this.appFontFamily(this.backgroundMessage))
                  .fontWeight(this.appFontWeight())
                  .fontSize(13)
                  .fontColor(HwColor.primary)
                  .width('100%')
                  .padding({ left: 4, right: 4 })
              }
              if (this.fontMessage.length > 0) {
                Text(this.fontMessage)
                  .fontFamily(this.appFontFamily(this.fontMessage))
                  .fontWeight(this.appFontWeight())
                  .fontSize(13)
                  .fontColor(HwColor.primary)
                  .width('100%')
                  .padding({ left: 4, right: 4 })
              }

            this.sectionTitle('深色模式')
            Row({ space: 3 }) {
              this.themeOption('跟随系统', ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET)
              this.themeOption('始终浅色', ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT)
              this.themeOption('始终深色', ConfigurationConstant.ColorMode.COLOR_MODE_DARK)
            }.width('100%').padding(4).borderRadius(HwRadius.card)
            .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))

            Row({ space: 8 }) {
              Text('首页布局')
                .fontFamily(this.appFontFamily('首页布局'))
                .fontSize(16).fontColor(HwColor.textPrimary).layoutWeight(1)
              Text(layoutTitle(this.homeLayout)).fontSize(14).fontColor(HwColor.textSecondary)
              SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(14).fontColor([HwColor.textSecondary])
            }
            .width('100%').padding(HwSpace.lg).borderRadius(HwRadius.card)
            .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
            .onClick(() => {
              this.getUIContext().getRouter().pushUrl({ url: 'pages/HomeLayoutPage' });
            })

            this.sectionTitle('首页背景')
            this.homeWallpaperCard()

            this.sectionTitle('应用背景')
            this.backgroundStudioCard()

            this.sectionTitle('材质与布局')

            Row({ space: 12 }) {
              Column({ space: 4 }) {
                Text('鸿蒙沉浸玻璃材质')
                  .fontFamily(this.appFontFamily('鸿蒙沉浸玻璃材质'))
                  .fontWeight(this.appFontWeight())
                  .fontSize(15)
                  .fontColor(HwColor.textPrimary)
                Text(describeSystemMaterialStatus())
                  .fontFamily(this.appFontFamily(describeSystemMaterialStatus()))
                  .fontWeight(this.appFontWeight())
                  .fontSize(12)
                  .fontColor(MijiaOverviewCardText)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.glassCardEnabled })
                .selectedColor(HwColor.primary)
                .onChange((isOn: boolean) => {
                  this.glassCardEnabled = isOn;
                  AppSettingsStore.setBoolean('glassCardEnabled', isOn);
                  FeedbackLogService.recordOperation('SETTING', isOn ? '开启玻璃质感卡片' : '关闭玻璃质感卡片');
                })
            }
            .width('100%')
            .padding(HwSpace.lg)
            .borderRadius(HwRadius.card)
            .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
            .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
            .border({
              width: cardGlassBorderWidth(this.glassCardEnabled),
              color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
            })
            .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
            .clip(true)

            Row({ space: 12 }) {
              Column({ space: 4 }) {
                Text('沉浸光感交互反馈')
                  .fontFamily(this.appFontFamily('沉浸光感交互反馈'))
                  .fontWeight(this.appFontWeight())
                  .fontSize(15)
                  .fontColor(HwColor.textPrimary)
                Text('触摸卡片与控件时触发 HarmonyOS 7 原生光随指动、形变与边缘点光源')
                  .fontFamily(this.appFontFamily('触摸卡片与控件时触发 HarmonyOS 7 原生光随指动、形变与边缘点光源'))
                  .fontWeight(this.appFontWeight())
                  .fontSize(12)
                  .fontColor(MijiaOverviewCardText)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.immersiveLightEnabled })
                .selectedColor(HwColor.primary)
                .onChange((isOn: boolean) => {
                  this.immersiveLightEnabled = isOn;
                  AppSettingsStore.setBoolean('immersiveLightEnabled', isOn);
                  FeedbackLogService.recordOperation('SETTING', isOn ? '开启沉浸光感交互' : '关闭沉浸光感交互');
                })
            }
            .width('100%')
            .padding(HwSpace.lg)
            .borderRadius(HwRadius.card)
            .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
            .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
            .border({
              width: cardGlassBorderWidth(this.glassCardEnabled),
              color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
            })
            .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
            .clip(true)

            Row({ space: 12 }) {
              Column({ space: 4 }) {
                Text('所有页面卡片从顶部开始排列')
                  .fontFamily(this.appFontFamily('所有页面卡片从顶部开始排列'))
                  .fontWeight(this.appFontWeight())
                  .fontSize(15)
                  .fontColor(HwColor.textPrimary)
                Text('开启后首页、设备详情、信息、我的、房间等页面内容从顶部开始排列')
                  .fontFamily(this.appFontFamily('开启后首页、设备详情、信息、我的、房间等页面内容从顶部开始排列'))
                  .fontWeight(this.appFontWeight())
                  .fontSize(12)
                  .fontColor(MijiaOverviewCardText)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Toggle({ type: ToggleType.Switch, isOn: this.cardsFromTop })
                .selectedColor(HwColor.primary)
                .onChange((isOn: boolean) => {
                  this.cardsFromTop = isOn;
                  AppSettingsStore.setBoolean('cardsFromTop', isOn);
                })
            }
            .width('100%')
            .padding(HwSpace.lg)
            .borderRadius(HwRadius.card)
            .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
            .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
            .border({
              width: cardGlassBorderWidth(this.glassCardEnabled),
              color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
            })
            .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
            .clip(true)

            if (this.hasAlternateIcons) {
              this.sectionTitle('桌面图标')
              Column() {
                Row({ space: 4 }) {
                  this.appIconOption('', '默认', $r('app.media.home_mark'))
                  this.appIconOption('night', '夜蓝', $r('app.media.home_night'))
                  this.appIconOption('mint', '薄荷', $r('app.media.home_mint'))
                  this.appIconOption('sunset', '落日', $r('app.media.home_sunset'))
                }
                Row({ space: 4 }) {
                  this.appIconOption('switch_blue', '开关蓝', $r('app.media.home_switch_blue'))
                  this.appIconOption('switch_night', '开关夜', $r('app.media.home_switch_night'))
                  this.appIconOption('switch_mint', '开关绿', $r('app.media.home_switch_mint'))
                  this.appIconOption('switch_sunset', '开关橙', $r('app.media.home_switch_sunset'))
                }
                Row({ space: 4 }) {
                  this.appIconOption('zj_blue', 'ZJ蓝', $r('app.media.home_zj_blue'))
                  this.appIconOption('zj_night', 'ZJ夜', $r('app.media.home_zj_night'))
                  this.appIconOption('zj_mint', 'ZJ绿', $r('app.media.home_zj_mint'))
                  this.appIconOption('zj_sunset', 'ZJ橙', $r('app.media.home_zj_sunset'))
                }
                Row({ space: 4 }) {
                  if (this.customInstalled) {
                    this.appIconOption('custom', '自定义', $r('app.media.home_custom'))
                  } else if (this.savedIcon.length > 0) {
                    this.appIconOption('reuse', '重新签装', this.savedIcon)
                  }
                  this.appIconOption('album', '从相册选', '')
                  if (!this.customInstalled && !this.savedIcon) {
                    Blank().layoutWeight(1)
                  }
                  Blank().layoutWeight(1)
                  Blank().layoutWeight(1)
                }.width('100%').enabled(!this.changingIcon)
                Text('轻启将自动打开安装包。请沿用原签名，签名不符请取消，勿卸载。')
                  .fontSize(12).fontColor(HwColor.textSecondary).padding(8)
              }
              .width('100%').padding(8).borderRadius(HwRadius.card)
              .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
            }

            this.sectionTitle('字体')

            Row({ space: 12 }) {
              Column({ space: 4 }) {
                Text('更换字体')
                    .fontFamily(this.appFontFamily('更换字体'))
                    .fontWeight(this.appFontWeight())
                    .fontSize(15)
                    .fontColor(HwColor.textPrimary)
                  Text(this.fontMode === 'custom' ? '自定义字体' : '跟随系统')
                    .fontFamily(this.appFontFamily(this.fontMode === 'custom' ? '自定义字体' : '跟随系统'))
                    .fontWeight(this.appFontWeight())
                    .fontSize(12)
                    .fontColor(MijiaOverviewCardText)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                SymbolGlyph($r('sys.symbol.chevron_right'))
                  .fontSize(16)
                  .fontColor([MijiaOverviewCardText])
              }
              .width('100%')
              .padding(HwSpace.lg)
              .borderRadius(HwRadius.card)
              .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
              .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
              .border({
                width: cardGlassBorderWidth(this.glassCardEnabled),
                color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
              })
              .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
              .clip(true)
              .bindMenu(this.fontModeMenu())

              if (this.fontMode === 'custom') {
                Row({ space: 12 }) {
                  Column({ space: 4 }) {
                    Text('英文/数字字体')
                      .fontFamily(this.appFontFamily('英文/数字字体'))
                      .fontWeight(this.appFontWeight())
                      .fontSize(15)
                      .fontColor(HwColor.textPrimary)
                    Text(this.fontFamilyEn === 'system' ? '跟随系统' : this.fontFamilyEn)
                      .fontFamily(this.appFontFamily(this.fontFamilyEn === 'system' ? '跟随系统' : this.fontFamilyEn))
                      .fontWeight(this.appFontWeight())
                      .fontSize(12)
                      .fontColor(MijiaOverviewCardText)
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  SymbolGlyph($r('sys.symbol.chevron_right'))
                    .fontSize(16)
                    .fontColor([MijiaOverviewCardText])
                }
                .width('100%')
                .padding(HwSpace.lg)
                .borderRadius(HwRadius.card)
                .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
              .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
              .border({
                width: cardGlassBorderWidth(this.glassCardEnabled),
                color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
              })
              .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
                .clip(true)
                .bindMenu(this.fontFamilyMenu(true))

                Row({ space: 12 }) {
                  Column({ space: 4 }) {
                    Text('中文字体')
                      .fontFamily(this.appFontFamily('中文字体'))
                      .fontWeight(this.appFontWeight())
                      .fontSize(15)
                      .fontColor(HwColor.textPrimary)
                    Text(this.fontFamilyZh === 'system' ? '跟随系统' : this.fontFamilyZh)
                      .fontFamily(this.appFontFamily(this.fontFamilyZh === 'system' ? '跟随系统' : this.fontFamilyZh))
                      .fontWeight(this.appFontWeight())
                      .fontSize(12)
                      .fontColor(MijiaOverviewCardText)
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  SymbolGlyph($r('sys.symbol.chevron_right'))
                    .fontSize(16)
                    .fontColor([MijiaOverviewCardText])
                }
                .width('100%')
                .padding(HwSpace.lg)
                .borderRadius(HwRadius.card)
                .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
              .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
              .border({
                width: cardGlassBorderWidth(this.glassCardEnabled),
                color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
              })
              .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
                .clip(true)
                .bindMenu(this.fontFamilyMenu(false))

                Row({ space: 12 }) {
                  Column({ space: 4 }) {
                    Text('上传字体')
                      .fontFamily(this.appFontFamily('上传字体'))
                      .fontWeight(this.appFontWeight())
                      .fontSize(15)
                      .fontColor(HwColor.textPrimary)
                    Text(`支持 ttf / otf，已上传 ${this.customFonts.length} 个`)
                      .fontFamily(this.appFontFamily(`支持 ttf / otf，已上传 ${this.customFonts.length} 个`))
                      .fontWeight(this.appFontWeight())
                      .fontSize(12)
                      .fontColor(MijiaOverviewCardText)
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  SymbolGlyph($r('sys.symbol.plus'))
                    .fontSize(18)
                    .fontColor([MijiaOverviewCardValue])
                }
                .width('100%')
                .padding(HwSpace.lg)
                .borderRadius(HwRadius.card)
                .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
              .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
              .border({
                width: cardGlassBorderWidth(this.glassCardEnabled),
                color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
              })
              .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
                .clip(true)
                .onClick(() => {
                  this.uploadFont();
                })
              }

              if (this.customFonts.length > 0) {
                Row({ space: 12 }) {
                  Column({ space: 4 }) {
                    Text('管理字体')
                      .fontFamily(this.appFontFamily('管理字体'))
                      .fontWeight(this.appFontWeight())
                      .fontSize(15)
                      .fontColor(HwColor.textPrimary)
                    Text(`改名、删除已上传的 ${this.customFonts.length} 个字体`)
                      .fontFamily(this.appFontFamily(`改名、删除已上传的 ${this.customFonts.length} 个字体`))
                      .fontWeight(this.appFontWeight())
                      .fontSize(12)
                      .fontColor(MijiaOverviewCardText)
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  SymbolGlyph($r('sys.symbol.chevron_right'))
                    .fontSize(16)
                    .fontColor([MijiaOverviewCardText])
                }
                .width('100%')
                .padding(HwSpace.lg)
                .borderRadius(HwRadius.card)
                .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
              .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
              .border({
                width: cardGlassBorderWidth(this.glassCardEnabled),
                color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
              })
              .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
                .clip(true)
                .onClick(() => {
                  this.getUIContext().getRouter().pushUrl({ url: 'pages/FontManagePage' });
                })
              }

              Row({ space: 12 }) {
                Column({ space: 4 }) {
                  Text('字体大小')
                    .fontFamily(this.appFontFamily('字体大小'))
                    .fontWeight(this.appFontWeight())
                    .fontSize(15)
                    .fontColor(HwColor.textPrimary)
                  Text(this.fontSizeMode === 'custom' ? `自定义(${this.fontSizeValue})` : '跟随系统')
                    .fontFamily(this.appFontFamily(this.fontSizeMode === 'custom' ? `自定义(${this.fontSizeValue})` : '跟随系统'))
                    .fontWeight(this.appFontWeight())
                    .fontSize(12)
                    .fontColor(MijiaOverviewCardText)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                SymbolGlyph($r('sys.symbol.chevron_right'))
                  .fontSize(16)
                  .fontColor([MijiaOverviewCardText])
              }
              .width('100%')
              .padding(HwSpace.lg)
              .borderRadius(HwRadius.card)
              .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
              .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
              .border({
                width: cardGlassBorderWidth(this.glassCardEnabled),
                color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
              })
              .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
              .clip(true)
              .bindMenu(this.fontSizeModeMenu())

              if (this.fontSizeMode === 'custom') {
                Row({ space: 12 }) {
                  Text('字体大小')
                    .fontFamily(this.appFontFamily('字体大小'))
                    .fontWeight(this.appFontWeight())
                    .fontSize(15)
                    .fontColor(HwColor.textPrimary)
                  Slider({
                    value: this.fontSizeValue,
                    min: 12,
                    max: 28,
                    step: 1,
                    style: SliderStyle.OutSet
                  })
                    .layoutWeight(1)
                    .showSteps(true)
                    .onChange((value: number) => {
                      this.onFontSizeChange(value);
                    })
                  Text(`${this.fontSizeValue}`)
                    .fontFamily(this.appFontFamily(`${this.fontSizeValue}`))
                    .fontWeight(this.appFontWeight())
                    .fontSize(14)
                    .fontColor(MijiaOverviewCardText)
                }
                .width('100%')
                .padding(HwSpace.lg)
                .borderRadius(HwRadius.card)
                .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
              .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
              .border({
                width: cardGlassBorderWidth(this.glassCardEnabled),
                color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
              })
              .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
                .clip(true)
              }

              Row({ space: 12 }) {
                Column({ space: 4 }) {
                  Text('字体粗细')
                    .fontFamily(this.appFontFamily('字体粗细'))
                    .fontWeight(this.appFontWeight())
                    .fontSize(15)
                    .fontColor(HwColor.textPrimary)
                  Text(this.fontWeightMode === 'custom' ? `自定义(${this.fontWeightValue})` : '跟随系统')
                    .fontFamily(this.appFontFamily(this.fontWeightMode === 'custom' ? `自定义(${this.fontWeightValue})` : '跟随系统'))
                    .fontWeight(this.appFontWeight())
                    .fontSize(12)
                    .fontColor(MijiaOverviewCardText)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                SymbolGlyph($r('sys.symbol.chevron_right'))
                  .fontSize(16)
                  .fontColor([MijiaOverviewCardText])
              }
              .width('100%')
              .padding(HwSpace.lg)
              .borderRadius(HwRadius.card)
              .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
              .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
              .border({
                width: cardGlassBorderWidth(this.glassCardEnabled),
                color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
              })
              .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
              .clip(true)
              .bindMenu(this.fontWeightModeMenu())

              if (this.fontWeightMode === 'custom') {
                Row({ space: 12 }) {
                  Text('字体粗细')
                    .fontFamily(this.appFontFamily('字体粗细'))
                    .fontWeight(this.appFontWeight())
                    .fontSize(15)
                    .fontColor(HwColor.textPrimary)
                  Slider({
                    value: this.fontWeightValue,
                    min: 100,
                    max: 900,
                    step: 100,
                    style: SliderStyle.OutSet
                  })
                    .layoutWeight(1)
                    .showSteps(true)
                    .onChange((value: number) => {
                      this.onFontWeightChange(value);
                    })
                  Text(`${this.fontWeightValue}`)
                    .fontFamily(this.appFontFamily(`${this.fontWeightValue}`))
                    .fontWeight(this.appFontWeight())
                    .fontSize(14)
                    .fontColor(MijiaOverviewCardText)
                }
                .width('100%')
                .padding(HwSpace.lg)
                .borderRadius(HwRadius.card)
                .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
              .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
              .border({
                width: cardGlassBorderWidth(this.glassCardEnabled),
                color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
              })
              .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
                .clip(true)
              }

            }
            .width('100%')
            .padding({ left: HwSpace.lg, right: HwSpace.lg, top: HwSpace.md, bottom: HwSpace.xl + 24 })
          }
          .width('100%')
        }
        .width('100%')
        .height('100%')
        .align(Alignment.TopStart)
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Color.Transparent)

      Row() {
        IconCircleButton({
          symbol: $r('sys.symbol.chevron_left'),
          buttonSize: 40,
          iconSize: 20,
          onAction: () => {
            this.getUIContext().getRouter().back();
          }
        })
        Text('外观设置')
          .fontFamily(this.appFontFamily('外观设置'))
          .fontWeight(this.appFontWeight())
          .margin({ left: HwSpace.md })
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(HwColor.textPrimary)
        Blank()
      }
      .width('100%')
      .height(56 + this.statusBarHeight)
      .padding({ left: 16, right: 16, top: this.statusBarHeight })
      .backgroundColor(headerBarBackground(this.isDarkMode, this.hasCustomBackground()))
      .backgroundBlurStyle(headerBarBlurStyle(this.isDarkMode))
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.isDarkMode ? HwColor.backgroundDark : HwColor.background)
    .expandSafeArea([SafeAreaType.SYSTEM], [SafeAreaEdge.TOP, SafeAreaEdge.BOTTOM])
    .keyboardShortcut(FunctionKey.ESC, [], () => {
      this.getUIContext().getRouter().back();
    })
  }
}
