/*
 * 鸿米家（miha）— HarmonyOS NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 鸿米家（miha）项目开发者
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { Haptic } from '../utils/Haptic';

export type LuminousSliderKind = 'brightness' | 'colorTemp' | 'default';

/**
 * 鸿蒙原生 ArkUI 胶囊滑块（SliderStyle.InSet + 原生 LinearGradient + 原生手势与触感反馈）。
 */
@Component
export struct LuminousParticleSlider {
  @Prop value: number = 0;
  @Prop min: number = 0;
  @Prop max: number = 100;
  @Prop step: number = 1;
  @Prop sliderEnabled: boolean = true;
  @Prop isDarkMode: boolean = false;
  @Prop kind: LuminousSliderKind = 'default';
  @Prop compactMode: boolean = false;

  @State private activeValue: number | undefined = undefined;
  private lastHapticBucket: number = -1;

  onPreview: (value: number) => void = () => {};
  onCommit: (value: number) => void = () => {};

  private trackHeight(): number {
    return this.compactMode ? 36 : 42;
  }

  private currentValue(): number {
    const raw = this.activeValue !== undefined ? this.activeValue : this.value;
    return Math.max(this.min, Math.min(this.max, raw));
  }

  private maybeHaptic(val: number): void {
    const span = Math.max(1, this.max - this.min);
    const bucket = Math.round(((val - this.min) / span) * 20);
    if (bucket !== this.lastHapticBucket) {
      this.lastHapticBucket = bucket;
      Haptic.soft();
    }
  }

  private sliderTrackColor(): ResourceColor | LinearGradient {
    if (this.kind === 'colorTemp') {
      return new LinearGradient([
        { color: this.isDarkMode ? '#66FF9B3D' : '#CCFFB66B', offset: 0.0 },
        { color: this.isDarkMode ? '#44FFEAC2' : '#CCFFF4DC', offset: 0.5 },
        { color: this.isDarkMode ? '#665CC8FF' : '#CC9BD8FF', offset: 1.0 }
      ]);
    }
    return this.isDarkMode ? '#293545' : '#E5EDF5';
  }

  private sliderSelectedColor(): ResourceColor | LinearGradient {
    if (this.kind === 'brightness') {
      return new LinearGradient([
        { color: '#FF9422', offset: 0.0 },
        { color: '#FFC33E', offset: 0.6 },
        { color: '#FFE585', offset: 1.0 }
      ]);
    }
    if (this.kind === 'colorTemp') {
      return new LinearGradient([
        { color: '#99FF9B3D', offset: 0.0 },
        { color: '#99FFE8B8', offset: 0.5 },
        { color: '#9964C8FF', offset: 1.0 }
      ]);
    }
    return new LinearGradient([
      { color: '#0A59F7', offset: 0.0 },
      { color: '#2998FF', offset: 0.6 },
      { color: '#6AD4FF', offset: 1.0 }
    ]);
  }

  private handleSliderChange(val: number, mode: SliderChangeMode): void {
    const clamped = Math.max(this.min, Math.min(this.max, val));
    if (mode === SliderChangeMode.Begin) {
      this.activeValue = clamped;
      this.lastHapticBucket = -1;
      this.maybeHaptic(clamped);
      this.onPreview(clamped);
    } else if (mode === SliderChangeMode.Moving) {
      this.activeValue = clamped;
      this.maybeHaptic(clamped);
      this.onPreview(clamped);
    } else if (mode === SliderChangeMode.Click || mode === SliderChangeMode.End) {
      this.activeValue = undefined;
      this.maybeHaptic(clamped);
      this.onCommit(clamped);
    }
  }

  build() {
    Slider({
      value: this.currentValue(),
      min: this.min,
      max: this.max,
      step: this.step > 0 ? this.step : 1,
      style: SliderStyle.InSet
    })
      .width('100%')
      .height(this.trackHeight())
      .trackThickness(this.trackHeight())
      .trackBorderRadius(this.trackHeight() / 2)
      .selectedBorderRadius(this.trackHeight() / 2)
      .trackColor(this.sliderTrackColor())
      .selectedColor(this.sliderSelectedColor())
      .blockColor('#FFFFFF')
      .blockSize({
        width: this.trackHeight() - 8,
        height: this.trackHeight() - 8
      })
      .blockBorderColor(this.kind === 'brightness' ? '#26FF9E22' : '#1F0A59F7')
      .blockBorderWidth(1)
      // 按下就跳值会把起点在滑轨上的纵向滚动当成一次设备控制。
      .sliderInteractionMode(SliderInteraction.SLIDE_AND_CLICK_UP)
      .enabled(this.sliderEnabled)
      .opacity(this.sliderEnabled ? 1 : 0.45)
      .onChange((val: number, mode: SliderChangeMode) => {
        this.handleSliderChange(val, mode);
      })
  }
}
