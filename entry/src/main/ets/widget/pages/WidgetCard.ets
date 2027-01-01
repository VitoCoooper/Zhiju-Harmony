/*
 * 鸿米家（miha）— HarmonyOS NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 鸿米家（miha）项目开发者
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

const widgetStorage = new LocalStorage();

interface DeviceTile {
  did: string;
  name: string;
  sub: string;
  photo: string;
  lit: boolean;
  canToggle: boolean;
  pending: boolean;
  known: boolean;
  isOn: boolean;
  hasSensor: boolean;
}

@Entry(widgetStorage)
@Component
struct WidgetCard {
  @LocalStorageProp('homeName') homeName: string = '我的家庭';
  @LocalStorageProp('onlineCount') onlineCount: number = 0;
  @LocalStorageProp('totalCount') totalCount: number = 0;
  @LocalStorageProp('isCompact') isCompact: boolean = false;
  @LocalStorageProp('dev1Lit') dev1Lit: boolean = false;
  @LocalStorageProp('dev1Photo') dev1Photo: string = '';
  @LocalStorageProp('dev2Lit') dev2Lit: boolean = false;
  @LocalStorageProp('dev2Photo') dev2Photo: string = '';
  @LocalStorageProp('dev1Did') dev1Did: string = '';
  @LocalStorageProp('dev1Name') dev1Name: string = '打开智居';
  @LocalStorageProp('dev1Sub') dev1Sub: string = '点击查看设备';
  @LocalStorageProp('dev1CanToggle') dev1CanToggle: boolean = false;
  @LocalStorageProp('dev1Pending') dev1Pending: boolean = false;
  @LocalStorageProp('dev1Known') dev1Known: boolean = false;
  @LocalStorageProp('dev1IsOn') dev1IsOn: boolean = false;
  @LocalStorageProp('dev1HasSensor') dev1HasSensor: boolean = false;
  @LocalStorageProp('sensorTemp') sensorTemp: string = '';
  @LocalStorageProp('sensorHum') sensorHum: string = '';
  @LocalStorageProp('sensorTime') sensorTime: string = '';
  @LocalStorageProp('dev2Did') dev2Did: string = '';
  @LocalStorageProp('dev2Name') dev2Name: string = '';
  @LocalStorageProp('dev2Sub') dev2Sub: string = '';
  @LocalStorageProp('dev2CanToggle') dev2CanToggle: boolean = false;
  @LocalStorageProp('dev2Pending') dev2Pending: boolean = false;
  @LocalStorageProp('dev2Known') dev2Known: boolean = false;
  @LocalStorageProp('dev2IsOn') dev2IsOn: boolean = false;
  @LocalStorageProp('dev2HasSensor') dev2HasSensor: boolean = false;

  private openApp(deviceDid: string): void {
    if (deviceDid.length > 0) {
      postCardAction(this, {
        action: 'router',
        abilityName: 'EntryAbility',
        params: {
          message: 'open_device',
          deviceDid: deviceDid
        }
      });
    } else {
      postCardAction(this, {
        action: 'router',
        abilityName: 'EntryAbility',
        params: {
          message: 'open_home'
        }
      });
    }
  }

  private requestRefresh(): void {
    postCardAction(this, {
      action: 'message',
      params: {
        action: 'refresh'
      }
    });
  }

  private toggleDevice(deviceDid: string, known: boolean, isOn: boolean): void {
    if (deviceDid.length === 0) {
      return;
    }
    postCardAction(this, {
      action: 'message',
      params: {
        action: 'toggle',
        target: known ? (isOn ? '0' : '1') : '',
        deviceDid: deviceDid
      }
    });
  }

  private subDotColor(isOn: boolean, canToggle: boolean, hasSensor: boolean): string {
    if (isOn) {
      return '#10B981';
    }
    if (!canToggle && hasSensor) {
      return '#0EA5E9';
    }
    return '#94A3B8';
  }

  private subTextColor(isOn: boolean, canToggle: boolean, hasSensor: boolean): Resource {
    if (isOn) {
      return $r('app.color.widget_on');
    }
    if (!canToggle && hasSensor) {
      return $r('app.color.widget_reading');
    }
    return $r('app.color.widget_secondary');
  }

  private subFontWeight(isOn: boolean, canToggle: boolean, hasSensor: boolean): FontWeight {
    return (isOn || (!canToggle && hasSensor)) ? FontWeight.Medium : FontWeight.Normal;
  }

  @Builder
  deviceTile($$: DeviceTile) {
    Column() {
      // 开关和详情各自命中，开关的父容器不处理跳转。
      Row() {
        Text($$.name)
          .fontSize(13).fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.zhiju_text_primary'))
          .maxLines(this.isCompact ? 2 : 1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .height($$.canToggle ? 44 : 28)
          .onClick(() => { this.openApp($$.did); })
        if ($$.canToggle) {
          Button({ type: ButtonType.Normal }) {
            Row() {
              if ($$.known) {
                Row()
                  .width(16).height(16).borderRadius(8).backgroundColor(Color.White)
                  .translate({ x: $$.isOn ? 7 : -7 })
                  .animation({ duration: 140, curve: Curve.EaseOut })
              } else {
                Text('—').fontSize(11).fontColor($r('app.color.widget_switch_label'))
              }
            }
            .width(36).height(22).borderRadius(11).padding(3)
            .justifyContent(FlexAlign.Center)
            .backgroundColor($$.isOn ? '#0A59F7' : $r('app.color.widget_switch_off'))
            .animation({ duration: 140, curve: Curve.EaseOut })
          }
          .width(44).height(44).padding(0).borderRadius(12).backgroundColor(Color.Transparent)
          .accessibilityText($$.name + '，' + $$.sub + '，切换电源')
          .enabled(!$$.pending)
          .stateStyles({
            pressed: { .scale({ x: 0.9, y: 0.9 }).opacity(0.8) },
            normal: { .scale({ x: 1, y: 1 }).opacity(1) }
          })
          .animation({ duration: 80, curve: Curve.EaseOut })
          .onClick(() => { this.toggleDevice($$.did, $$.known, $$.isOn); })
        }
      }
      .width('100%').padding({ left: 10, right: 4 })

      Column({ space: 4 }) {
        if ($$.photo.length > 0) {
          Image('memory://' + $$.photo)
            .width('100%').layoutWeight(1).objectFit(ImageFit.Contain)
            .autoResize(false).interpolation(ImageInterpolation.Medium).accessibilityLevel('no')
        }
        Row({ space: 4 }) {
          Row().width(6).height(6).borderRadius(3)
            .backgroundColor(this.subDotColor(!$$.pending && $$.isOn, $$.canToggle, $$.hasSensor))
          Text($$.sub)
            .fontSize(11)
            .fontWeight(this.subFontWeight(!$$.pending && $$.isOn, $$.canToggle, $$.hasSensor))
            .fontColor(this.subTextColor(!$$.pending && $$.isOn, $$.canToggle, $$.hasSensor))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)
        }
        .width('100%')
      }
      .width('100%').layoutWeight(1).padding({ left: 10, right: 10, bottom: 10 })
      .justifyContent(FlexAlign.End)
      .onClick(() => { this.openApp($$.did); })
    }
    .layoutWeight(1).height('100%').borderRadius(14)
    .backgroundColor($r('app.color.widget_tile'))
    .radialGradient({
      center: ['50%', '57%'], radius: 38,
      colors: [[$$.lit ? '#50FFF3D9' : Color.Transparent, 0], ['#00FFF3D9', 1]]
    })
    .border({ width: 1, color: $r('app.color.widget_border') })
  }

  @Builder
  sensorTile(did: string, name: string, reading: string, photo: string) {
    Column({ space: 4 }) {
      Row({ space: 5 }) {
        if (photo) {
          Image('memory://' + photo).width(22).height(22).objectFit(ImageFit.Contain)
          .autoResize(false).interpolation(ImageInterpolation.Medium).accessibilityLevel('no')
        }
        Text(name)
          .fontSize(12).fontColor($r('app.color.widget_sensor_name')).maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
      }.width('100%')
      Text(reading)
        .maxFontSize(22).minFontSize(12).maxLines(2)
        .fontWeight(FontWeight.Bold).fontColor($r('app.color.widget_sensor_value')).layoutWeight(1)
    }
    .alignItems(HorizontalAlign.Start)
    .height('100%').layoutWeight(1).padding(10).borderRadius(14)
    .backgroundColor($r('app.color.widget_tile'))
    .onClick(() => { this.openApp(did); })
  }

  build() {
    Column({ space: this.isCompact ? 8 : 10 }) {
      Row({ space: 6 }) {
        Image($r('app.media.home_mark'))
          .width(18)
          .height(18)
          .borderRadius(5)
          .objectFit(ImageFit.Cover)
          .interpolation(ImageInterpolation.Medium)
          .onClick(() => { this.openApp(''); })

        Text(this.homeName)
          .fontSize(this.isCompact ? 13 : 15)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .onClick(() => { this.openApp(''); })

        Text(this.isCompact ? `${this.onlineCount}/${this.totalCount}` : `${this.onlineCount}/${this.totalCount} 在线`)
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .padding({ left: 7, right: 7, top: 3, bottom: 3 })
          .borderRadius(10)
          .backgroundColor('#33FFFFFF')
          .accessibilityText('刷新卡片')
          .responseRegion({ x: -6, y: -6, width: '125%', height: 32 })
          .onClick(() => {
            this.requestRefresh();
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (!this.isCompact && this.dev1HasSensor && this.dev2HasSensor && !this.dev1CanToggle && !this.dev2CanToggle) {
        Row({ space: 8 }) {
          this.sensorTile(this.dev1Did, this.dev1Name, this.dev1Sub, this.dev1Photo)
          this.sensorTile(this.dev2Did, this.dev2Name, this.dev2Sub, this.dev2Photo)
        }.width('100%').layoutWeight(1)
      } else if (this.isCompact && !this.dev1CanToggle && this.dev1HasSensor) {
        Column({ space: 2 }) {
          Row({ space: 5 }) {
            if (this.dev1Photo) {
              Image('memory://' + this.dev1Photo).width(22).height(22).objectFit(ImageFit.Contain)
                .autoResize(false).interpolation(ImageInterpolation.Medium).accessibilityLevel('no')
            }
            Text(this.dev1Name)
              .fontSize(12)
              .fontColor($r('app.color.widget_sensor_name'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
          }.width('100%')
          Text(this.sensorTemp || this.sensorHum)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.widget_sensor_value'))
            .maxFontSize(28)
            .minFontSize(14)
            .maxLines(1)
            .layoutWeight(1)
          if (this.sensorHum && this.sensorTemp) {
            Text('湿度  ' + this.sensorHum)
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.widget_humidity'))
          }
          Text(this.sensorTime + ' 更新')
            .maxLines(1)
            .fontSize(10)
            .fontColor($r('app.color.widget_time'))
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 10, right: 8, top: 7, bottom: 7 })
        .borderRadius(14)
        .backgroundColor($r('app.color.widget_sensor_tile'))
        .alignItems(HorizontalAlign.Start)
        .onClick(() => { this.openApp(this.dev1Did); })
      } else {
        Row({ space: 8 }) {
          this.deviceTile({
            did: this.dev1Did, name: this.dev1Name, sub: this.dev1Sub, photo: this.dev1Photo,
            lit: this.dev1Lit, canToggle: this.dev1CanToggle, known: this.dev1Known,
            isOn: this.dev1IsOn, pending: this.dev1Pending, hasSensor: this.dev1HasSensor
          })
          if (!this.isCompact && this.dev2Name.length > 0) {
            this.deviceTile({
              did: this.dev2Did, name: this.dev2Name, sub: this.dev2Sub, photo: this.dev2Photo,
              lit: this.dev2Lit, canToggle: this.dev2CanToggle, known: this.dev2Known,
              isOn: this.dev2IsOn, pending: this.dev2Pending, hasSensor: this.dev2HasSensor
            })
          }
        }
        .width('100%')
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
    .padding(this.isCompact ? 12 : 14)
    .linearGradient({
      angle: 145,
      colors: [
        [$r('app.color.widget_home_start'), 0.0],
        [$r('app.color.widget_home_mid'), 0.65],
        [$r('app.color.widget_home_end'), 1.0]
      ]
    })
  }
}
