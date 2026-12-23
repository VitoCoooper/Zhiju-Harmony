/*
 * 鸿米家（miha）— HarmonyOS NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 鸿米家（miha）项目开发者
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { common } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import {
  HwColor,
  HwRadius,
  HwSpace,
  MijiaOverviewCard,
  MijiaOverviewCardText
} from '../utils/DesignTokens';
import { AppBackground } from '../components/AppBackground';
import { IconCircleButton } from '../components/IconCircleButton';
import { AppSettingsStore } from '../storage/AppSettingsStore';
import { DeviceRemovalStore } from '../storage/DeviceRemovalStore';
import { DeviceOverrideStore } from '../storage/DeviceOverrideStore';
import { FeedbackLogService } from '../services/FeedbackLogService';
import { xiaomiDataService } from '../services/XiaomiDataService';
import {
  CachedWidgetScene,
  WIDGET_PINNED_DIDS_KEY,
  WIDGET_PINNED_SCENES_KEY,
  WidgetSyncService
} from '../services/WidgetSyncService';
import { XiaomiDevice } from '../models/XiaomiHomeModels';
import { resolveAppFontFamily } from '../utils/CustomFonts';
import { Haptic } from '../utils/Haptic';
import {
  cardBlurStyle,
  cardGlassBorderColor,
  cardGlassBorderWidth,
  cardMaterialModifier,
  surfaceCardBackground
} from '../utils/SystemMaterial';

@Entry
@Component
struct WidgetManagePage {
  @StorageLink('fontMode') fontMode: string = 'system';
  @StorageLink('fontFamilyEn') fontFamilyEn: string = 'system';
  @StorageLink('fontFamilyZh') fontFamilyZh: string = 'system';
  @StorageLink('fontWeightMode') fontWeightMode: string = 'system';
  @StorageLink('fontWeightValue') fontWeightValue: number = 400;
  @StorageProp('statusBarHeight') statusBarHeight: number = 0;
  @StorageProp('navigationBarHeight') navigationBarHeight: number = 0;
  @StorageProp('isDarkMode') isDarkMode: boolean = false;
  @StorageLink('glassCardEnabled') glassCardEnabled: boolean = true;
  @StorageLink('immersiveLightEnabled') immersiveLightEnabled: boolean = true;

  @State devices: XiaomiDevice[] = [];
  @State scenes: CachedWidgetScene[] = [];
  @State pinnedDids: string[] = [];
  @State pinnedScenes: string[] = [];
  @State nameOverrides: Record<string, string> = {};
  @State sensorSummaries: Record<string, string> = {};
  @State loading: boolean = true;

  private appFontFamily(content: string): string {
    return resolveAppFontFamily(content, this.fontMode, this.fontFamilyZh, this.fontFamilyEn);
  }

  private appFontWeight(): number {
    return this.fontWeightMode === 'custom' ? this.fontWeightValue : 400;
  }

  aboutToAppear(): void {
    FeedbackLogService.setCurrentPage('桌面卡片与小艺指令');
    const hidden = new Set<string>(DeviceRemovalStore.load());
    this.pinnedDids = AppSettingsStore.getStringArray(WIDGET_PINNED_DIDS_KEY, []).filter((did: string) => !hidden.has(did));
    this.pinnedScenes = AppSettingsStore.getStringArray(WIDGET_PINNED_SCENES_KEY, []);
    this.nameOverrides = DeviceOverrideStore.loadNameOverrides();
    this.loadChoices();
  }

  private async loadChoices(): Promise<void> {
    this.loading = true;
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.scenes = WidgetSyncService.loadCachedManualScenes(context);
    this.sensorSummaries = WidgetSyncService.getCachedSensorSummaries(context);
    try {
      const snapshot = await xiaomiDataService.getHomeSnapshot(context, false);
      const map = JSON.parse(snapshot.devicesJson || '{}') as Record<string, XiaomiDevice>;
      const list = DeviceRemovalStore.filter(Object.values(map));
      list.sort((a: XiaomiDevice, b: XiaomiDevice): number => {
        if (a.online !== b.online) {
          return a.online ? -1 : 1;
        }
        return this.deviceName(a).localeCompare(this.deviceName(b));
      });
      this.devices = list;
    } catch (_err) {
      this.devices = [];
    } finally {
      this.loading = false;
    }
  }

  private deviceStatusText(device: XiaomiDevice): string {
    if (!device.online) {
      return '离线';
    }
    const summary = this.sensorSummaries[device.did] ?? '';
    return summary.length > 0 ? `在线 · ${summary}` : '在线';
  }

  private deviceName(device: XiaomiDevice): string {
    const custom = this.nameOverrides[device.did];
    return custom !== undefined && custom.length > 0 ? custom : device.name;
  }

  private togglePinnedDevice(did: string): void {
    Haptic.soft();
    const next = this.pinnedDids.slice();
    const idx = next.indexOf(did);
    if (idx >= 0) {
      next.splice(idx, 1);
    } else {
      if (next.length >= 2) {
        this.showToast('设备卡片最多固定 2 台常用设备');
        return;
      }
      next.push(did);
    }
    this.pinnedDids = next;
    AppSettingsStore.setStringArray(WIDGET_PINNED_DIDS_KEY, next);
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    WidgetSyncService.refreshAllWidgets(context);
    WidgetSyncService.refreshWidgetSensors(context).then(() => {
      this.sensorSummaries = WidgetSyncService.getCachedSensorSummaries(context);
    });
  }

  private togglePinnedScene(sceneId: string): void {
    Haptic.soft();
    const next = this.pinnedScenes.slice();
    const idx = next.indexOf(sceneId);
    if (idx >= 0) {
      next.splice(idx, 1);
    } else {
      if (next.length >= 4) {
        this.showToast('场景卡片最多固定 4 个手动场景');
        return;
      }
      next.push(sceneId);
    }
    this.pinnedScenes = next;
    AppSettingsStore.setStringArray(WIDGET_PINNED_SCENES_KEY, next);
    WidgetSyncService.refreshAllWidgets(this.getUIContext().getHostContext() as common.UIAbilityContext);
  }

  private resetPinned(): void {
    Haptic.soft();
    this.pinnedDids = [];
    this.pinnedScenes = [];
    AppSettingsStore.setStringArray(WIDGET_PINNED_DIDS_KEY, []);
    AppSettingsStore.setStringArray(WIDGET_PINNED_SCENES_KEY, []);
    WidgetSyncService.refreshAllWidgets(this.getUIContext().getHostContext() as common.UIAbilityContext);
    this.showToast('已恢复卡片自动推荐');
  }

  private copyShortcutUri(uri: string, label: string): void {
    Haptic.soft();
    try {
      const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, uri);
      pasteboard.getSystemPasteboard().setData(data).then((): void => {
        this.showToast(`已复制「${label}」指令，可粘贴到小艺或 NFC 贴纸`);
      }).catch((): void => {
        this.showToast('复制失败，请重试');
      });
    } catch (_err) {
      this.showToast('复制失败，请重试');
    }
  }

  private showToast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (_err) {
    }
  }

  @Builder
  sectionTitle(title: string, subtitle: string) {
    Column({ space: 3 }) {
      Text(title)
        .fontFamily(this.appFontFamily(title))
        .fontWeight(FontWeight.Bold)
        .fontSize(15)
        .fontColor(HwColor.textPrimary)
      Text(subtitle)
        .fontFamily(this.appFontFamily(subtitle))
        .fontWeight(this.appFontWeight())
        .fontSize(12)
        .fontColor(MijiaOverviewCardText)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ left: 4, right: 4, top: 8, bottom: 2 })
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      AppBackground()
      Column() {
        Scroll() {
          Column({ space: 12 }) {
            Blank().height(56 + this.statusBarHeight)

            // 顶部快捷操作栏
            Row({ space: 10 }) {
              Button('刷新所有桌面卡片')
                .layoutWeight(1)
                .height(42)
                .fontSize(14)
                .fontColor(Color.White)
                .backgroundColor(HwColor.primary)
                .borderRadius(21)
                .onClick(() => {
                  Haptic.soft();
                  WidgetSyncService.refreshAllWidgets(this.getUIContext().getHostContext() as common.UIAbilityContext);
                  this.showToast('已推送刷新所有桌面卡片');
                })

              Button('恢复自动推荐')
                .height(42)
                .padding({ left: 16, right: 16 })
                .fontSize(13)
                .fontColor(HwColor.textPrimary)
                .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
                .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
                .border({
                  width: cardGlassBorderWidth(this.glassCardEnabled),
                  color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
                })
                .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
                .borderRadius(21)
                .onClick(() => {
                  this.resetPinned();
                })
            }
            .width('100%')

            // 设备卡片固定设备
            this.sectionTitle(
              `设备卡片固定设备（${this.pinnedDids.length}/2）`,
              '未选择时自动优先展示收藏与在线可开关设备；长按桌面可添加「智居家庭概览」卡片'
            )

            if (this.loading) {
              Text('加载设备中…')
                .fontSize(13)
                .fontColor(MijiaOverviewCardText)
                .padding(12)
            } else if (this.devices.length === 0) {
              Text('暂无可用设备，请先返回首页刷新')
                .fontSize(13)
                .fontColor(MijiaOverviewCardText)
                .padding(12)
            } else {
              Column({ space: 8 }) {
                ForEach(this.devices, (device: XiaomiDevice) => {
                  Row({ space: 10 }) {
                    Column({ space: 2 }) {
                      Text(this.deviceName(device))
                        .fontFamily(this.appFontFamily(this.deviceName(device)))
                        .fontWeight(FontWeight.Medium)
                        .fontSize(14)
                        .fontColor(HwColor.textPrimary)
                        .maxLines(1)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                      Text(this.deviceStatusText(device))
                        .fontSize(11)
                        .fontColor(device.online ? HwColor.primary : MijiaOverviewCardText)
                    }
                    .alignItems(HorizontalAlign.Start)
                    .layoutWeight(1)

                    Text('复制指令')
                      .fontSize(11)
                      .fontColor(HwColor.primary)
                      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                      .borderRadius(12)
                      .backgroundColor(HwColor.accentFill)
                      .onClick(() => {
                        this.copyShortcutUri(
                          `zhiju://device?did=${encodeURIComponent(device.did)}&power=toggle`,
                          `开关 ${this.deviceName(device)}`
                        );
                      })

                    Checkbox()
                      .select(this.pinnedDids.includes(device.did))
                      .selectedColor(HwColor.primary)
                      .onClick(() => {
                        this.togglePinnedDevice(device.did);
                      })
                  }
                  .width('100%')
                  .padding({ left: 14, right: 12, top: 10, bottom: 10 })
                  .borderRadius(HwRadius.card)
                  .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
                .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
                .border({
                  width: cardGlassBorderWidth(this.glassCardEnabled),
                  color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
                })
                .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
                  .alignItems(VerticalAlign.Center)
                }, (device: XiaomiDevice) => device.did)
              }
              .width('100%')
            }

            // 快捷场景卡片固定场景
            this.sectionTitle(
              `快捷场景卡片（${this.pinnedScenes.length}/4）`,
              '长按桌面添加「智居快捷场景」卡片即可在桌面一键执行；支持复制指令绑定小艺或 NFC 贴纸'
            )

            if (this.scenes.length === 0) {
              Text('暂未缓存手动场景，请先进入「智能」页刷新一次')
                .fontSize(13)
                .fontColor(MijiaOverviewCardText)
                .padding(12)
            } else {
              Column({ space: 8 }) {
                ForEach(this.scenes, (scene: CachedWidgetScene) => {
                  Row({ space: 10 }) {
                    Text(scene.name)
                      .fontFamily(this.appFontFamily(scene.name))
                      .fontWeight(FontWeight.Medium)
                      .fontSize(14)
                      .fontColor(HwColor.textPrimary)
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                      .layoutWeight(1)

                    Text('复制指令')
                      .fontSize(11)
                      .fontColor(HwColor.primary)
                      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                      .borderRadius(12)
                      .backgroundColor(HwColor.accentFill)
                      .onClick(() => {
                        this.copyShortcutUri(
                          `zhiju://scene?id=${encodeURIComponent(scene.sceneId)}`,
                          scene.name
                        );
                      })

                    Checkbox()
                      .select(this.pinnedScenes.includes(scene.sceneId))
                      .selectedColor(HwColor.primary)
                      .onClick(() => {
                        this.togglePinnedScene(scene.sceneId);
                      })
                  }
                  .width('100%')
                  .padding({ left: 14, right: 12, top: 10, bottom: 10 })
                  .borderRadius(HwRadius.card)
                  .backgroundColor(surfaceCardBackground(this.glassCardEnabled, this.isDarkMode))
                .backgroundBlurStyle(cardBlurStyle(this.glassCardEnabled, this.isDarkMode))
                .border({
                  width: cardGlassBorderWidth(this.glassCardEnabled),
                  color: cardGlassBorderColor(this.glassCardEnabled, this.isDarkMode)
                })
                .attributeModifier(cardMaterialModifier(this.glassCardEnabled, this.immersiveLightEnabled, this.isDarkMode, false, false))
                  .alignItems(VerticalAlign.Center)
                }, (scene: CachedWidgetScene) => scene.sceneId)
              }
              .width('100%')
            }

            // 常用小艺 / NFC 系统指令
            this.sectionTitle('常用小艺 / NFC 快捷指令', '复制到系统「快捷指令」或 NFC 标签，一碰即可触发')
            Row({ space: 10 }) {
              Button('复制「一键关灯」')
                .layoutWeight(1)
                .height(40)
                .fontSize(13)
                .fontColor(HwColor.accentText)
                .backgroundColor(HwColor.accentFill)
                .borderRadius(20)
                .onClick(() => {
                  this.copyShortcutUri('zhiju://lights-off', '一键关灯');
                })
              Button('复制「打开智能页」')
                .layoutWeight(1)
                .height(40)
                .fontSize(13)
                .fontColor(HwColor.accentText)
                .backgroundColor(HwColor.accentFill)
                .borderRadius(20)
                .onClick(() => {
                  this.copyShortcutUri('zhiju://smart', '打开智能页');
                })
            }
            .width('100%')

            Blank().height(24 + this.navigationBarHeight)
          }
          .width('100%')
          .padding({ left: HwSpace.lg, right: HwSpace.lg })
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
      .width('100%')
      .height('100%')

      // 顶部悬浮返回栏
      Row({ space: 12 }) {
        IconCircleButton({
          symbol: $r('sys.symbol.chevron_left'),
          buttonSize: 40,
          iconSize: 20,
          onAction: () => {
            this.getUIContext().getRouter().back();
          }
        })
        Text('桌面卡片与小艺指令')
          .fontFamily(this.appFontFamily('桌面卡片与小艺指令'))
          .fontWeight(FontWeight.Bold)
          .fontSize(20)
          .fontColor(HwColor.textPrimary)
      }
      .width('100%')
      .height(56 + this.statusBarHeight)
      .padding({ left: HwSpace.lg, right: HwSpace.lg, top: this.statusBarHeight })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .height('100%')
  }
}
