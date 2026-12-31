// SPDX-License-Identifier: GPL-3.0-or-later
import { describe, expect, it } from '@ohos/hypium';
import { deviceIconKey } from '../main/ets/utils/DeviceSymbol';
import { specs } from './compat/Specs';

export default function deviceSymbolTest() {
  describe('DeviceSymbol', () => {
    it('coversOfflineModels', 0, () => {
      for (const model of Object.keys(specs)) {
        const spec = JSON.parse(specs[model]) as Record<string, string>;
        expect(deviceIconKey(model, '', spec['type']) === 'generic' ? model : '').assertEqual('');
      }
    });
    it('distinguishesSharedCategories', 0, () => {
      expect(deviceIconKey('xiaomi.switch.w3', '客厅灯开关', '')).assertEqual('multi');
      expect(deviceIconKey('lumi.plug.v1', '风扇', '')).assertEqual('plug');
      expect(deviceIconKey('yeelink.light.strip6', '客厅灯', '')).assertEqual('strip');
      expect(deviceIconKey('xiaomi.gateway.hub1', '蓝牙网关', '')).assertEqual('bluetooth');
      expect(deviceIconKey('a.b.c', '客厅', 'urn:miot-spec-v2:device:water-purifier:1')).assertEqual('water');
      expect(deviceIconKey('cgllc.clock.dove', '时钟', 'urn:miot-spec-v2:device:temperature-humidity-sensor:1'))
        .assertEqual('temp');
      expect(deviceIconKey('zimi.powerstrip.v2', '插座', 'urn:miot-spec-v2:device:outlet:1')).assertEqual('powerstrip');
      expect(deviceIconKey('', '除湿机', '')).assertEqual('dehumidifier');
      expect(deviceIconKey('', '未知设备', '')).assertEqual('generic');
    });
  });
}
