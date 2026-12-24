// SPDX-License-Identifier: GPL-3.0-or-later
import { describe, expect, it } from '@ohos/hypium';
import { parseMIoTSpecInstance } from '../../main/ets/models/MIotSpecModels';
import { parseXiaomiDevice } from '../../main/ets/models/XiaomiHomeModels';
import { buildServiceActions, buildServiceControls, findPrimaryPower, resolveServiceDisplayNames }
  from '../../main/ets/components/CapabilityRenderer';
import { isEnvironmentSensorDevice, widgetSensorTargets } from '../../main/ets/utils/WidgetSensorUtils';
import { specs } from './Specs';
import { expected } from './Expected';

interface RawProperty {
  iid: number;
  access?: string[];
}

interface RawAction {
  iid: number;
  in?: number[];
}

interface RawService {
  iid: number;
  properties?: RawProperty[];
  actions?: RawAction[];
}

function address(siid?: number, piid?: number): string {
  return siid === undefined ? '-' : `${siid}.${piid}`;
}

function checkModel(model: string): void {
  const raw = JSON.parse(specs[model]) as Record<string, Object>;
  const services = raw['services'] as RawService[];
  const spec = parseMIoTSpecInstance(raw);
  expect(spec.urn).assertEqual(raw['type']);
  expect(spec.name).assertEqual(spec.urn.split(':')[3]);
  expect(spec.services.length).assertEqual(services.length);
  const names = resolveServiceDisplayNames(spec.services);
  const controls: string[] = [];
  const actions: string[] = [];
  const powers: string[] = [];
  const readings: string[] = [];
  for (const service of spec.services) {
    const source = services.find(item => item.iid === service.iid)!;
    for (const control of buildServiceControls(service, names, model)) {
      expect(control.siid).assertEqual(source.iid);
      const property = source.properties!.find(item => item.iid === control.piid)!;
      const access = property.access ?? [];
      expect(control.readable).assertEqual(access.includes('read'));
      expect(control.writable).assertEqual(access.includes('write'));
      expect(control.readable || control.writable).assertTrue();
      const key = address(control.siid, control.piid);
      controls.push(key + ':' + control.type);
      if (control.isPower) {
        expect(control.writable).assertTrue();
        powers.push(key);
      }
      if (control.readable && !control.writable) readings.push(key);
    }
    for (const action of buildServiceActions(service, names)) {
      expect(action.siid).assertEqual(source.iid);
      const input = source.actions!.find(item => item.iid === action.aiid)!.in ?? [];
      expect(action.argumentPiids.join(',')).assertEqual(input.join(','));
      expect(action.arguments.map(arg => arg.piid).join(',')).assertEqual(input.join(','));
      actions.push(address(action.siid, action.aiid));
    }
  }
  if (model === 'lumi.remote.b286opcn01') {
    expect(spec.services.map(service => service.events.length).join(',')).assertEqual('0,4,3');
  } else {
    expect(controls.length + actions.length > 0).assertTrue();
  }
  const power = findPrimaryPower(spec);
  const device = parseXiaomiDevice({ 'model': model } as Record<string, Object>);
  const targets = widgetSensorTargets(model, spec, isEnvironmentSensorDevice(device) || !power);
  const temp = address(targets.temperature?.siid, targets.temperature?.piid);
  const humidity = address(targets.humidity?.siid, targets.humidity?.piid);
  if (temp !== '-') expect(readings.includes(temp)).assertTrue();
  if (humidity !== '-') expect(readings.includes(humidity)).assertTrue();
  const actual = [controls.join(',') || '-', actions.join(',') || '-', address(power?.siid, power?.piid),
    temp, humidity, powers.join(',') || '-'].join('|');
  expect(actual).assertEqual(expected[model]);
}

export default function deviceCompatibility() {
  describe('MIoTCompatibility', () => {
    it('modelCoverage', 0, () => {
      expect(Object.keys(specs).sort().join(',')).assertEqual(Object.keys(expected).sort().join(','));
      expect(Object.keys(specs).length >= 299).assertTrue();
      const categories = new Set<string>();
      for (const model of Object.keys(specs)) {
        const raw = JSON.parse(specs[model]) as Record<string, string>;
        categories.add(raw['type'].split(':')[3]);
      }
      expect(categories.size >= 60).assertTrue();
    });
    for (const model of Object.keys(specs)) {
      it(model.replace(/\./g, '_'), 0, () => {
        checkModel(model);
      });
    }
  });
}
