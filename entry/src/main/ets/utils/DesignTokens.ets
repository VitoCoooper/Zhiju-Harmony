/*
 * 鸿米家（miha）— HarmonyOS NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 鸿米家（miha）项目开发者
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

/**
 * 米家官方浅蓝白主题色板
 * - 页面背景：浅蓝
 * - 卡片：白色 / 深灰概览卡
 * - 顶栏：深蓝渐变
 */

export interface HwColorPalette {
  primary: ResourceColor;
  solid: string;
  accentText: ResourceColor;
  accentFill: ResourceColor;
  background: ResourceColor;
  backgroundDark: string;
  surface: ResourceColor;
  textPrimary: ResourceColor;
  textSecondary: ResourceColor;
  danger: string;
  online: string;
}

export const HwSurfaceLight: string = '#FFFFFF';
export const HwSurfaceDark: string = '#1C232B';
export const HwHomeCardLight: string = '#DEFFFFFF';
export const HwHomeCardDark: string = '#CC1C2632';

export const HwColor: HwColorPalette = {
  primary: $r('app.color.zhiju_primary'),
  solid: '#0675A6',
  accentText: $r('app.color.zhiju_accent_text'),
  accentFill: $r('app.color.zhiju_accent_fill'),
  background: $r('app.color.zhiju_background'),
  backgroundDark: '#11161C',
  surface: $r('app.color.zhiju_surface'),
  textPrimary: $r('app.color.zhiju_text_primary'),
  textSecondary: $r('app.color.zhiju_text_secondary'),
  danger: '#E5484D',
  online: '#19A7E8'
};

/** 首页顶栏与天空渐变 */
export const MijiaHeaderGradient: string[] = ['#4A8CC7', '#6BA9DB', '#93C4E8'];
export const MijiaHeaderGradientDark: string[] = ['#0E1E30', '#13273D', '#111923'];

// 用系统资源在原页面切换配色，避免缓存的文本和弹窗继续使用旧色值。
export const MijiaOverviewCard: ResourceColor = HwColor.surface;
export const MijiaOverviewCardPressed: ResourceColor = $r('app.color.zhiju_pressed');
export const MijiaOverviewCardText: ResourceColor = HwColor.textPrimary;
export const MijiaOverviewCardValue: ResourceColor = HwColor.primary;
export const MijiaDarkSubText: ResourceColor = HwColor.textSecondary;
export const MijiaSheetBackground: ResourceColor = $r('app.color.zhiju_sheet');

export const MijiaSkyGradient: string[] = MijiaHeaderGradient;
export const MijiaDarkCard: ResourceColor = MijiaOverviewCard;
export const MijiaDarkCardPressed: ResourceColor = MijiaOverviewCardPressed;
export const MijiaDarkCardText: ResourceColor = MijiaOverviewCardText;
export const MijiaDarkCardSub: string = '#A0AAB8';
export const MijiaDarkCardIcon: ResourceColor = MijiaOverviewCardValue;
export const MijiaWhiteCard: string = '#FFFFFF';
export const MijiaWhiteCardText: string = '#1A1A1A';
export const MijiaWhiteCardSub: string = '#7A8089';
export const MijiaOnButton: string = HwColor.online;
export const MijiaOffButton: string = '#4A5666';
export const MijiaTabBar: string = '#1A2D44';
export const MijiaTabBarActive: string = '#FFFFFF';
export const MijiaTabBarInactive: string = '#7A8493';
export const MijiaRoomPill: string = '#FFFFFF';
export const MijiaRoomPillActive: string = '#FFFFFF';
export const MijiaRoomPillText: string = '#FFFFFF';
export const MijiaRoomPillTextActive: string = '#2A4A6E';

export interface HwRadiusScale {
  card: number;
  control: number;
  pill: number;
  small: number;
  large: number;
}

export const HwRadius: HwRadiusScale = {
  card: 18,
  control: 14,
  pill: 999,
  small: 10,
  large: 22
};

export interface HwSpaceScale {
  xs: number;
  sm: number;
  md: number;
  lg: number;
  xl: number;
}

export const HwSpace: HwSpaceScale = {
  xs: 4,
  sm: 8,
  md: 12,
  lg: 16,
  xl: 24
};

export interface HwGlassCardPalette {
  surface: ResourceColor;
  border: string;
}

export const HwGlassCardColor: HwGlassCardPalette = {
  surface: $r('app.color.zhiju_glass'),
  border: '#1A3379B7'
};
