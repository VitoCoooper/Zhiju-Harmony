/*
 * 智居（MiHome Harmony）— HarmonyOS 7 / NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 VitoCoooper & upstream contributors
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { deviceInfo } from '@kit.BasicServicesKit';
import { uiMaterial } from '@kit.ArkUI';
import { hdsEffect, hdsMaterial } from '@kit.UIDesignKit';
import { HwColor, HwHomeCardDark, HwHomeCardLight, MijiaOverviewCard } from './DesignTokens';

/** 当前运行系统 API 是否 >= 20（支持 HDS 沉浸光感点光源与按压光影） */
export function isApi20OrAbove(): boolean {
  try {
    return deviceInfo.sdkApiVersion >= 20 && canIUse('SystemCapability.UIDesign.HDSComponent.Core');
  } catch (_err) {
    return false;
  }
}

/** 当前运行系统 API 是否 >= 23（支持 hdsMaterial 沉浸材质） */
export function isApi23OrAbove(): boolean {
  try {
    return deviceInfo.sdkApiVersion >= 23 && canIUse('SystemCapability.UIDesign.HDSComponent.Core');
  } catch (_err) {
    return false;
  }
}

/** 当前运行系统 API 是否 >= 26（HarmonyOS 7 原生 uiMaterial 系统沉浸材质） */
export function isApi26OrAbove(): boolean {
  try {
    return deviceInfo.sdkApiVersion >= 26;
  } catch (_err) {
    return false;
  }
}

/** 设备是否支持鸿蒙 7 (API 26) 原生 uiMaterial 沉浸系统材质 */
export function supportsApi26ImmersiveMaterial(): boolean {
  if (!isApi26OrAbove()) {
    return false;
  }
  try {
    return uiMaterial.isImmersiveMaterialSupported();
  } catch (_err) {
    return false;
  }
}

/** 设备是否支持鸿蒙 6.1+ / 7 沉浸玻璃材质 */
export function supportsImmersiveMaterial(): boolean {
  if (supportsApi26ImmersiveMaterial()) {
    return true;
  }
  if (!isApi23OrAbove()) {
    return false;
  }
  try {
    const types = hdsMaterial.getSystemMaterialTypes();
    return types.indexOf(hdsMaterial.MaterialType.IMMERSIVE) >= 0;
  } catch (_err) {
    return false;
  }
}

/** 获取当前设备鸿蒙系统材质状态说明（供外观设置页展示） */
export function describeSystemMaterialStatus(): string {
  if (supportsApi26ImmersiveMaterial()) {
    try {
      const info = uiMaterial.getMaterialInfo();
      const level = uiMaterial.getGlobalMaterialLevel();
      const levelName = level === uiMaterial.MaterialLevel.EXQUISITE
        ? '精致（EXQUISITE）'
        : (level === uiMaterial.MaterialLevel.GENTLE ? '柔和（GENTLE）' : '流畅（SMOOTH）');
      const stateName = info.state === uiMaterial.MaterialState.ENABLE ? '已全局启用' : '组件级启用';
      return `HarmonyOS 7 原生沉浸材质 · ${stateName} · ${levelName}`;
    } catch (_err) {
      return 'HarmonyOS 7 原生沉浸材质已就绪';
    }
  }
  if (supportsImmersiveMaterial()) {
    return 'HarmonyOS 6 沉浸玻璃材质已就绪';
  }
  return '标准磨砂材质模式';
}

/**
 * 构建 HarmonyOS 7 (API 26) 官方原生 uiMaterial.ImmersiveMaterial。
 * 自动接入系统级折射、光随指动 lightEffect 与液态玻璃形变 interactive，并随系统「沉浸光感」强度自适应。
 */
export function buildCardSystemMaterial(
  glassEnabled: boolean,
  immersiveLightEnabled: boolean,
  isDark: boolean,
  isAccent: boolean = false,
  interactive: boolean = false
): uiMaterial.Material | undefined {
  if (!glassEnabled || !supportsApi26ImmersiveMaterial()) {
    return undefined;
  }
  try {
    const tint: ResourceColor = isAccent
      ? (isDark ? '#6617426C' : '#55BCE6FF')
      : (isDark ? '#5C1A2430' : '#66FFFFFF');
    const lightOptions: uiMaterial.LightEffectOptions | null = immersiveLightEnabled
      ? { color: isDark ? '#9980C8FF' : '#CCFFFFFF' }
      : null;
    return new uiMaterial.ImmersiveMaterial({
      style: isDark ? uiMaterial.ImmersiveStyle.REGULAR : uiMaterial.ImmersiveStyle.THIN,
      materialColor: tint,
      applyShadow: true,
      interactive: interactive,
      lightEffect: lightOptions
    });
  } catch (_err) {
    return undefined;
  }
}

/**
 * 构建 HarmonyOS 7 (API 26) 胶囊按钮 / 场景条官方原生沉浸材质（支持交互形变与光感反馈）。
 */
export function buildPillSystemMaterial(
  glassEnabled: boolean,
  immersiveLightEnabled: boolean,
  isDark: boolean
): uiMaterial.Material | undefined {
  if (!glassEnabled || !supportsApi26ImmersiveMaterial()) {
    return undefined;
  }
  try {
    return new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.THIN,
      materialColor: isDark ? '#58202B38' : '#78FFFFFF',
      applyShadow: true,
      interactive: true,
      lightEffect: immersiveLightEnabled ? { color: isDark ? '#887CC8FF' : '#D0FFFFFF' } : null
    });
  } catch (_err) {
    return undefined;
  }
}

/**
 * 构建鸿蒙 6 兼容的点光源边缘特效；在 HarmonyOS 7 (API 26+) 启用了原生 uiMaterial 时自动让位避免重复叠加。
 */
export function buildCardPointLightEffect(enabled: boolean, isDark: boolean): VisualEffect | undefined {
  if (!enabled || supportsApi26ImmersiveMaterial() || !isApi20OrAbove()) {
    return undefined;
  }
  try {
    return new hdsEffect.HdsEffectBuilder()
      .pointLight({
        sourceType: hdsEffect.PointLightSourceType.SOFT,
        illuminatedType: hdsEffect.PointLightIlluminatedType.DEFAULT_FEATHERING_BORDER,
        options: {
          color: isDark ? '#558CC8FF' : '#80FFFFFF',
          intensity: isDark ? 0.7 : 0.65,
          bloom: 0.2
        }
      })
      .buildEffect();
  } catch (_err) {
    return undefined;
  }
}

/** 玻璃质感模式下的原生背板模糊样式（API 26 以下回退，API 26+ 交由原生 systemMaterial 接管） */
export function cardBlurStyle(glassEnabled: boolean, isDark: boolean): BlurStyle {
  if (!glassEnabled || supportsApi26ImmersiveMaterial()) {
    return BlurStyle.NONE;
  }
  return isDark ? BlurStyle.COMPONENT_REGULAR : BlurStyle.COMPONENT_THIN;
}

/** 设备卡片背景色：API 26+ 由 systemMaterial 接管，旧版保持通透磨砂 */
export function deviceCardBackground(
  glassEnabled: boolean,
  isDark: boolean,
  isAccent: boolean
): ResourceColor {
  if (!glassEnabled) {
    return isAccent ? HwColor.accentFill : (isDark ? HwHomeCardDark : HwHomeCardLight);
  }
  if (isAccent) {
    return isDark ? '#8C17426C' : '#9ED0ECFF';
  }
  return isDark ? '#781A2430' : '#7AFFFFFF';
}

/** 通用概览 / 场景 / 通知卡片背景色 */
export function surfaceCardBackground(glassEnabled: boolean, isDark: boolean): ResourceColor {
  if (!glassEnabled) {
    return MijiaOverviewCard;
  }
  return isDark ? '#781A2430' : '#7AFFFFFF';
}

/** 玻璃高光描边颜色 */
export function cardGlassBorderColor(glassEnabled: boolean, isDark: boolean): ResourceColor {
  if (!glassEnabled || supportsApi26ImmersiveMaterial()) {
    return Color.Transparent;
  }
  return isDark ? '#42FFFFFF' : '#B8FFFFFF';
}

/** 玻璃高光描边宽度 */
export function cardGlassBorderWidth(glassEnabled: boolean): number {
  return (glassEnabled && !supportsApi26ImmersiveMaterial()) ? 1 : 0;
}

/** 兼容既有导出 */
export class ImmersiveMaterialModifier implements AttributeModifier<CommonAttribute> {
  applyNormalAttribute(instance: CommonAttribute): void {
    if (supportsApi26ImmersiveMaterial()) {
      try {
        instance.systemMaterial(new uiMaterial.ImmersiveMaterial({
          style: uiMaterial.ImmersiveStyle.REGULAR,
          applyShadow: true
        }));
      } catch (_err) {
        instance.backgroundColor(Color.White);
      }
    } else {
      instance.backgroundColor(Color.White);
    }
  }
}

export const immersiveMaterialModifier: ImmersiveMaterialModifier = new ImmersiveMaterialModifier();

export class LegacyMaterialModifier implements AttributeModifier<CommonAttribute> {
  applyNormalAttribute(instance: CommonAttribute): void {
    instance.backgroundColor(Color.White);
  }
}

export const legacyMaterialModifier: LegacyMaterialModifier = new LegacyMaterialModifier();

/** 弹窗半模态（bindSheet）HarmonyOS 7 原生沉浸材质 */
export function sheetSystemMaterial(): uiMaterial.Material | undefined {
  const glass = AppStorage.get<boolean>('glassCardEnabled');
  if (glass === false || !supportsApi26ImmersiveMaterial()) {
    return undefined;
  }
  try {
    return new uiMaterial.ImmersiveMaterial({
      style: uiMaterial.ImmersiveStyle.THICK,
      applyShadow: true
    });
  } catch (_err) {
    return undefined;
  }
}

/**
 * 安全应用 HarmonyOS 7 (API 26) systemMaterial 的 AttributeModifier。
 * 在 HarmonyOS 5 / 6（API 12 ~ 25）上直接跳过 .systemMaterial() 调用，避免运行时报方法不存在。
 */
export class SafeSystemMaterialModifier implements AttributeModifier<CommonAttribute> {
  private material: uiMaterial.Material | undefined;

  constructor(material: uiMaterial.Material | undefined) {
    this.material = material;
  }

  applyNormalAttribute(instance: CommonAttribute): void {
    if (!isApi26OrAbove()) {
      return;
    }
    try {
      // API 26 上传入 undefined 才能移除已经应用的材质。
      instance.systemMaterial(this.material);
    } catch (_err) {
      // 低版本系统或设备不支持时静默降级为磨砂背景
    }
  }
}

// 背景、模糊和边框在旧系统也要应用，原生材质继续由父类按版本处理。
export class SurfaceCardModifier extends SafeSystemMaterialModifier {
  private glass: boolean;
  private dark: boolean;

  constructor(glass: boolean, light: boolean, dark: boolean, interactive: boolean = false) {
    super(buildCardSystemMaterial(glass, light, dark, false, interactive));
    this.glass = glass;
    this.dark = dark;
  }

  applyNormalAttribute(instance: CommonAttribute): void {
    instance.backgroundColor(surfaceCardBackground(this.glass, this.dark))
      .backgroundBlurStyle(cardBlurStyle(this.glass, this.dark))
      .border({
        width: cardGlassBorderWidth(this.glass),
        color: cardGlassBorderColor(this.glass, this.dark)
      });
    super.applyNormalAttribute(instance);
  }
}

export function cardMaterialModifier(
  glassEnabled: boolean,
  immersiveLightEnabled: boolean,
  isDark: boolean,
  isAccent: boolean = false,
  interactive: boolean = false
): AttributeModifier<CommonAttribute> {
  return new SafeSystemMaterialModifier(
    buildCardSystemMaterial(glassEnabled, immersiveLightEnabled, isDark, isAccent, interactive)
  );
}

export function pillMaterialModifier(
  glassEnabled: boolean,
  immersiveLightEnabled: boolean,
  isDark: boolean
): AttributeModifier<CommonAttribute> {
  return new SafeSystemMaterialModifier(
    buildPillSystemMaterial(glassEnabled, immersiveLightEnabled, isDark)
  );
}

export function safeMaterialModifier(material: uiMaterial.Material | undefined): AttributeModifier<CommonAttribute> {
  return new SafeSystemMaterialModifier(material);
}

export function sheetBlurStyle(): BlurStyle | undefined {
  if (supportsApi26ImmersiveMaterial()) {
    return undefined;
  }
  const glass = AppStorage.get<boolean>('glassCardEnabled');
  return glass === true ? BlurStyle.Thick : undefined;
}

/** 子页面与标签页顶部导航栏通透沉浸背景（有壁纸/预设时完全透明无边界，与首页完全一致） */
export function headerBarBackground(isDark: boolean, hasCustomBg: boolean): ResourceColor {
  if (hasCustomBg) {
    return Color.Transparent;
  }
  return isDark ? HwColor.backgroundDark : HwColor.background;
}

export function headerBarBlurStyle(_isDark: boolean): BlurStyle {
  return BlurStyle.NONE;
}
