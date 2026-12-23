/*
 * 鸿米家（miha）— HarmonyOS NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 鸿米家（miha）项目开发者
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { formBindingData, formProvider } from '@kit.FormKit';
import { ALL_HOMES_ID, XiaomiScene } from '../models/XiaomiHomeModels';
import { DevicePropertyParam } from '../controllers/DeviceTransport';
import { xiaomiDataService } from './XiaomiDataService';
import { switchState } from '../components/CapabilityRenderer';
import { REMOVED_KEY } from '../storage/DeviceRemovalStore';
import { Logger } from '../utils/Logger';
import {
  widgetWaterTemperature,
  StoredSensorProp,
  StoredSensorReading,
  mergeSensorReading,
  formatWidgetSensorSummary,
  parseFiniteSensorNumber,
  resolveWidgetDeviceSub
} from '../utils/WidgetSensorUtils';

const WIDGET_STORE_NAME = 'miha_widget_forms';
const WIDGET_FORMS_KEY = 'registered_forms_v1';
const SETTINGS_STORE_NAME = 'miha_settings';
const CACHE_STORE_NAME = 'xiaomi_home_cache';
const HOME_SNAPSHOT_KEY = 'home_snapshot_v1';
const FAVORITES_KEY = 'favorite_device_dids_v1';
const NAME_OVERRIDES_KEY = 'device_name_overrides_v1';
const QUICK_POWER_PROPS_KEY = 'quick_power_props_v2';
const QUICK_POWER_STATES_KEY = 'quick_power_states_v2';
const TEMPERATURE_FAHRENHEIT_KEY = 'temperatureFahrenheit';

export const WIDGET_PINNED_DIDS_KEY = 'widget_pinned_dids_v1';
export const WIDGET_PINNED_SCENES_KEY = 'widget_pinned_scenes_v1';
export const WIDGET_CACHED_SCENES_KEY = 'widget_cached_scenes_v1';
export const WIDGET_SENSOR_PROPS_KEY = 'widget_sensor_props_v1';
export const WIDGET_SENSOR_READINGS_KEY = 'widget_sensor_readings_v1';

export const FORM_NAME_HOME = 'home_widget';
export const FORM_NAME_SCENE = 'scene_widget';

/** ArkTS 卡片 2x2 尺寸枚举值为 2，2x4 为 3 */
export const FORM_DIMENSION_2X2 = 2;
export const FORM_DIMENSION_2X4 = 3;

export interface CachedWidgetScene {
  sceneId: string;
  homeId: string;
  name: string;
}

export interface WidgetPayload {
  homeName: string;
  onlineCount: number;
  totalCount: number;
  isCompact: boolean;
  dev1Did: string;
  dev1Name: string;
  dev1Sub: string;
  dev1CanToggle: boolean;
  dev1IsOn: boolean;
  dev1HasSensor: boolean;
  dev2Did: string;
  dev2Name: string;
  dev2Sub: string;
  dev2CanToggle: boolean;
  dev2IsOn: boolean;
  dev2HasSensor: boolean;
}

export interface SceneWidgetPayload {
  homeName: string;
  isCompact: boolean;
  statusText: string;
  s1Id: string;
  s1HomeId: string;
  s1Name: string;
  s2Id: string;
  s2HomeId: string;
  s2Name: string;
  s3Id: string;
  s3HomeId: string;
  s3Name: string;
  s4Id: string;
  s4HomeId: string;
  s4Name: string;
}

interface StoredFormEntry {
  formId: string;
  formName: string;
  dimension: number;
}

interface StoredQuickPowerProp {
  siid: number;
  piid: number;
  used: boolean;
}

export class WidgetSyncService {
  private static sensorRefreshInFlight: boolean = false;

  static saveSensorSnapshot(
    context: common.Context,
    propsPatch: Record<string, StoredSensorProp>,
    readingsPatch: Record<string, StoredSensorReading>
  ): void {
    try {
      const settingsPrefs = preferences.getPreferencesSync(context, { name: SETTINGS_STORE_NAME });
      const propKeys = Object.keys(propsPatch);
      const readingKeys = Object.keys(readingsPatch);
      if (propKeys.length === 0 && readingKeys.length === 0) {
        return;
      }
      let changed = false;
      if (propKeys.length > 0) {
        const mergedProps = WidgetSyncService.parseSensorProps(settingsPrefs.getSync(WIDGET_SENSOR_PROPS_KEY, ''));
        let propsChanged = false;
        for (let i = 0; i < propKeys.length; i++) {
          const did = propKeys[i];
          const incoming = propsPatch[did];
          const prev = mergedProps[did];
          if (prev === undefined ||
            prev.tempSiid !== incoming.tempSiid ||
            prev.tempPiid !== incoming.tempPiid ||
            prev.tempUnit !== incoming.tempUnit ||
            prev.humSiid !== incoming.humSiid ||
            prev.humPiid !== incoming.humPiid ||
            prev.humUnit !== incoming.humUnit) {
            mergedProps[did] = incoming;
            propsChanged = true;
          }
        }
        if (propsChanged) {
          settingsPrefs.putSync(WIDGET_SENSOR_PROPS_KEY, JSON.stringify(mergedProps));
          changed = true;
        }
      }
      if (readingKeys.length > 0) {
        const mergedReadings = WidgetSyncService.parseSensorReadings(settingsPrefs.getSync(WIDGET_SENSOR_READINGS_KEY, ''));
        for (const did of readingKeys) {
          mergedReadings[did] = mergeSensorReading(mergedReadings[did], readingsPatch[did]);
        }
        settingsPrefs.putSync(WIDGET_SENSOR_READINGS_KEY, JSON.stringify(mergedReadings));
        changed = true;
      }
      if (!changed) {
        return;
      }
      settingsPrefs.flush().catch((): void => {
      });
      WidgetSyncService.refreshAllWidgets(context);
    } catch (_err) {
    }
  }

  static getCachedSensorSummaries(context: common.Context): Record<string, string> {
    const result: Record<string, string> = {};
    try {
      const settingsPrefs = preferences.getPreferencesSync(context, { name: SETTINGS_STORE_NAME });
      const readings = WidgetSyncService.parseSensorReadings(settingsPrefs.getSync(WIDGET_SENSOR_READINGS_KEY, ''));
      const useFahrenheit = settingsPrefs.getSync(TEMPERATURE_FAHRENHEIT_KEY, false) === true;
      const dids = Object.keys(readings);
      for (let i = 0; i < dids.length; i++) {
        const did = dids[i];
        const summary = formatWidgetSensorSummary(readings[did], useFahrenheit);
        if (summary.length > 0) {
          result[did] = summary;
        }
      }
    } catch (_err) {
    }
    return result;
  }

  /** 拉取桌面卡片上展示的环境传感器（温度计/温湿度计等）最新温湿度并推送刷新 */
  static async refreshWidgetSensors(context: common.Context, formId: string = ''): Promise<void> {
    if (WidgetSyncService.sensorRefreshInFlight) {
      return;
    }
    WidgetSyncService.sensorRefreshInFlight = true;
    try {
      const settingsPrefs = preferences.getPreferencesSync(context, { name: SETTINGS_STORE_NAME });
      const sensorProps = WidgetSyncService.parseSensorProps(settingsPrefs.getSync(WIDGET_SENSOR_PROPS_KEY, ''));
      const targetFormIds: StoredFormEntry[] = formId.length > 0
        ? [WidgetSyncService.getFormEntry(context, formId)]
        : WidgetSyncService.loadForms(context);
      const targetDidSet = new Set<string>();
      for (let i = 0; i < targetFormIds.length; i++) {
        const entry = targetFormIds[i];
        if (entry.formName === FORM_NAME_SCENE) {
          continue;
        }
        const payload = WidgetSyncService.buildPayload(context, entry.dimension);
        if (payload.dev1Did.length > 0) {
          targetDidSet.add(payload.dev1Did);
        }
        if (payload.dev2Did.length > 0) {
          targetDidSet.add(payload.dev2Did);
        }
      }
      if (targetDidSet.size === 0) {
        return;
      }

      const devices = WidgetSyncService.loadCachedDevices(context);
      const targetDids = Array.from(targetDidSet).filter((did: string) => {
        const device = devices[did];
        if (!device || device['online'] !== true) return false;
        // 升级前添加的卡片可能尚未由首页建立传感器索引。
        const water = widgetWaterTemperature(String(device['model']));
        if (water) sensorProps[did] = { tempSiid: water.siid, tempPiid: water.piid, tempUnit: water.unit };
        return sensorProps[did] !== undefined;
      });
      if (!targetDids.length) return;
      const controller = await xiaomiDataService.getDeviceController();
      const readingsPatch: Record<string, StoredSensorReading> = {};
      let updated = false;

      for (let i = 0; i < targetDids.length; i++) {
        const did = targetDids[i];
        const prop = sensorProps[did];
        const params: DevicePropertyParam[] = [];
        const hasTemp = typeof prop.tempSiid === 'number' && typeof prop.tempPiid === 'number';
        const hasHum = typeof prop.humSiid === 'number' && typeof prop.humPiid === 'number';
        if (hasTemp) {
          params.push({ did: did, siid: prop.tempSiid as number, piid: prop.tempPiid as number });
        }
        if (hasHum) {
          params.push({ did: did, siid: prop.humSiid as number, piid: prop.humPiid as number });
        }
        if (params.length === 0) {
          continue;
        }
        try {
          const results = await controller.getProperties(did, params);
          let tempVal: number | undefined = undefined;
          let humVal: number | undefined = undefined;
          for (let j = 0; j < results.length; j++) {
            const item = results[j];
            if (hasTemp && item.siid === prop.tempSiid && item.piid === prop.tempPiid) {
              tempVal = parseFiniteSensorNumber(item.value);
            } else if (hasHum && item.siid === prop.humSiid && item.piid === prop.humPiid) {
              humVal = parseFiniteSensorNumber(item.value);
            }
          }
          if (tempVal !== undefined || humVal !== undefined) {
            readingsPatch[did] = {
              tempValue: tempVal,
              tempUnit: prop.tempUnit,
              humValue: humVal,
              humUnit: prop.humUnit,
              tempUpdatedAt: tempVal !== undefined ? Date.now() : undefined,
              humUpdatedAt: humVal !== undefined ? Date.now() : undefined
            };
            updated = true;
          }
        } catch (err) {
          const msg = err instanceof Error ? err.message : String(err);
          Logger.warn('widget sensor refresh failed did=%{public}s err=%{public}s', did, msg);
        }
      }

      if (updated) {
        WidgetSyncService.saveSensorSnapshot(context, {} as Record<string, StoredSensorProp>, readingsPatch);
      }
    } catch (err) {
      const msg = err instanceof Error ? err.message : String(err);
      Logger.warn('widget refreshWidgetSensors error err=%{public}s', msg);
    } finally {
      WidgetSyncService.sensorRefreshInFlight = false;
    }
  }

  static registerForm(
    context: common.Context,
    formId: string,
    dimension: number,
    formName: string = FORM_NAME_HOME
  ): void {
    if (formId.length === 0) {
      return;
    }
    try {
      const entries = WidgetSyncService.loadForms(context);
      let updated = false;
      for (let i = 0; i < entries.length; i++) {
        if (entries[i].formId === formId) {
          entries[i].dimension = dimension;
          entries[i].formName = formName;
          updated = true;
          break;
        }
      }
      if (!updated) {
        entries.push({ formId: formId, formName: formName, dimension: dimension });
      }
      WidgetSyncService.saveForms(context, entries);
    } catch (_err) {
    }
  }

  static unregisterForm(context: common.Context, formId: string): void {
    if (formId.length === 0) {
      return;
    }
    try {
      const entries = WidgetSyncService.loadForms(context).filter(
        (item: StoredFormEntry): boolean => item.formId !== formId
      );
      WidgetSyncService.saveForms(context, entries);
    } catch (_err) {
    }
  }

  static getFormEntry(context: common.Context, formId: string): StoredFormEntry {
    try {
      const entries = WidgetSyncService.loadForms(context);
      for (let i = 0; i < entries.length; i++) {
        if (entries[i].formId === formId) {
          return entries[i];
        }
      }
    } catch (_err) {
    }
    return { formId: formId, formName: FORM_NAME_HOME, dimension: FORM_DIMENSION_2X4 };
  }

  /** 缓存当前家庭的手动场景列表，供桌面「快捷场景」卡片使用 */
  static cacheManualScenes(context: common.Context, scenes: XiaomiScene[]): void {
    try {
      const manual: CachedWidgetScene[] = [];
      for (let i = 0; i < scenes.length; i++) {
        if (scenes[i].type === 'manual' && scenes[i].sceneId.length > 0) {
          manual.push({
            sceneId: scenes[i].sceneId,
            homeId: scenes[i].homeId,
            name: scenes[i].name
          });
        }
      }
      const cachePrefs = preferences.getPreferencesSync(context, { name: CACHE_STORE_NAME });
      cachePrefs.putSync(WIDGET_CACHED_SCENES_KEY, JSON.stringify(manual));
      cachePrefs.flush().catch((): void => {
      });
      WidgetSyncService.refreshAllWidgets(context);
    } catch (_err) {
    }
  }

  static loadCachedManualScenes(context: common.Context): CachedWidgetScene[] {
    try {
      const cachePrefs = preferences.getPreferencesSync(context, { name: CACHE_STORE_NAME });
      const raw = cachePrefs.getSync(WIDGET_CACHED_SCENES_KEY, '');
      if (typeof raw !== 'string' || raw.length === 0) {
        return [];
      }
      const parsed = JSON.parse(raw) as Object;
      if (!(parsed instanceof Array)) {
        return [];
      }
      const list: CachedWidgetScene[] = [];
      for (let i = 0; i < parsed.length; i++) {
        const item = parsed[i] as Record<string, Object>;
        if (item !== undefined && typeof item['sceneId'] === 'string' && typeof item['name'] === 'string') {
          list.push({
            sceneId: item['sceneId'] as string,
            homeId: typeof item['homeId'] === 'string' ? (item['homeId'] as string) : '',
            name: item['name'] as string
          });
        }
      }
      return list;
    } catch (_err) {
      return [];
    }
  }

  static buildScenePayload(
    context: common.Context,
    dimension: number = FORM_DIMENSION_2X4,
    statusText: string = ''
  ): SceneWidgetPayload {
    const isCompact = dimension === FORM_DIMENSION_2X2;
    let homeName = '快捷场景';
    const picked: CachedWidgetScene[] = [];
    try {
      const settingsPrefs = preferences.getPreferencesSync(context, { name: SETTINGS_STORE_NAME });
      const selectedNameRaw = settingsPrefs.getSync('selectedHomeName', '');
      if (typeof selectedNameRaw === 'string' && selectedNameRaw.length > 0) {
        homeName = `${selectedNameRaw} · 场景`;
      }
      const pinnedIds = WidgetSyncService.parseStringArray(settingsPrefs.getSync(WIDGET_PINNED_SCENES_KEY, ''));
      const cached = WidgetSyncService.loadCachedManualScenes(context);
      const added = new Set<string>();
      for (let i = 0; i < pinnedIds.length; i++) {
        const target = cached.find((s: CachedWidgetScene): boolean => s.sceneId === pinnedIds[i]);
        if (target !== undefined && !added.has(target.sceneId)) {
          picked.push(target);
          added.add(target.sceneId);
        }
      }
      for (let i = 0; i < cached.length; i++) {
        if (!added.has(cached[i].sceneId)) {
          picked.push(cached[i]);
          added.add(cached[i].sceneId);
        }
      }
    } catch (_err) {
    }
    const maxCount = isCompact ? 2 : 4;
    const s1 = picked.length > 0 ? picked[0] : undefined;
    const s2 = picked.length > 1 ? picked[1] : undefined;
    const s3 = maxCount > 2 && picked.length > 2 ? picked[2] : undefined;
    const s4 = maxCount > 3 && picked.length > 3 ? picked[3] : undefined;
    return {
      homeName: homeName,
      isCompact: isCompact,
      statusText: statusText,
      s1Id: s1 !== undefined ? s1.sceneId : '',
      s1HomeId: s1 !== undefined ? s1.homeId : '',
      s1Name: s1 !== undefined ? s1.name : '打开智居加载场景',
      s2Id: s2 !== undefined ? s2.sceneId : '',
      s2HomeId: s2 !== undefined ? s2.homeId : '',
      s2Name: s2 !== undefined ? s2.name : '',
      s3Id: s3 !== undefined ? s3.sceneId : '',
      s3HomeId: s3 !== undefined ? s3.homeId : '',
      s3Name: s3 !== undefined ? s3.name : '',
      s4Id: s4 !== undefined ? s4.sceneId : '',
      s4HomeId: s4 !== undefined ? s4.homeId : '',
      s4Name: s4 !== undefined ? s4.name : ''
    };
  }

  static buildPayload(context: common.Context, dimension: number = FORM_DIMENSION_2X4): WidgetPayload {
    const isCompact = dimension === FORM_DIMENSION_2X2;
    const fallback: WidgetPayload = {
      homeName: '我的家庭',
      onlineCount: 0,
      totalCount: 0,
      isCompact: isCompact,
      dev1Did: '',
      dev1Name: '打开智居查看设备',
      dev1Sub: '点击进入应用',
      dev1CanToggle: false,
      dev1IsOn: false,
      dev1HasSensor: false,
      dev2Did: '',
      dev2Name: '',
      dev2Sub: '',
      dev2CanToggle: false,
      dev2IsOn: false,
      dev2HasSensor: false
    };
    try {
      const settingsPrefs = preferences.getPreferencesSync(context, { name: SETTINGS_STORE_NAME });
      const selectedHomeIdRaw = settingsPrefs.getSync('selectedHomeId', '');
      const selectedHomeId = typeof selectedHomeIdRaw === 'string' ? selectedHomeIdRaw : '';
      const selectedHomeNameRaw = settingsPrefs.getSync('selectedHomeName', '');
      const selectedHomeName = typeof selectedHomeNameRaw === 'string' ? selectedHomeNameRaw : '';
      const pinnedDids = WidgetSyncService.parseStringArray(settingsPrefs.getSync(WIDGET_PINNED_DIDS_KEY, ''));
      const favoriteDids = WidgetSyncService.parseStringArray(settingsPrefs.getSync(FAVORITES_KEY, ''));
      const nameOverrides = WidgetSyncService.parseStringMap(settingsPrefs.getSync(NAME_OVERRIDES_KEY, ''));
      const powerProps = WidgetSyncService.parseQuickPowerProps(settingsPrefs.getSync(QUICK_POWER_PROPS_KEY, ''));
      const powerStates = WidgetSyncService.parseQuickPowerStates(settingsPrefs.getSync(QUICK_POWER_STATES_KEY, ''));
      const sensorReadings = WidgetSyncService.parseSensorReadings(settingsPrefs.getSync(WIDGET_SENSOR_READINGS_KEY, ''));
      const useFahrenheit = settingsPrefs.getSync(TEMPERATURE_FAHRENHEIT_KEY, false) === true;

      const cachePrefs = preferences.getPreferencesSync(context, { name: CACHE_STORE_NAME });
      const raw = cachePrefs.getSync(HOME_SNAPSHOT_KEY, '');
      if (typeof raw !== 'string' || raw.length === 0) {
        if (selectedHomeName.length > 0) {
          fallback.homeName = selectedHomeName;
        }
        return fallback;
      }

      const snapshot = JSON.parse(raw) as Record<string, Object>;
      const homesRaw = snapshot['homesJson'];
      const devicesRaw = snapshot['devicesJson'];

      let homeName = selectedHomeName.length > 0 ? selectedHomeName : '我的家庭';
      let allowedDids: Set<string> | null = null;
      if (typeof homesRaw === 'string' && homesRaw.length > 0) {
        const homes = JSON.parse(homesRaw) as Array<Record<string, Object>>;
        if (Array.isArray(homes) && homes.length > 0) {
          if (selectedHomeId === ALL_HOMES_ID) {
            homeName = '全部家庭';
          } else {
            let targetHome: Record<string, Object> | null = null;
            if (selectedHomeId.length > 0) {
              for (let i = 0; i < homes.length; i++) {
                if (homes[i]['homeId'] === selectedHomeId) {
                  targetHome = homes[i];
                  break;
                }
              }
            }
            if (targetHome === null) {
              targetHome = homes[0];
            }
            if (typeof targetHome['name'] === 'string' && (targetHome['name'] as string).length > 0) {
              homeName = targetHome['name'] as string;
            }
            const didsRaw = targetHome['dids'];
            if (Array.isArray(didsRaw)) {
              allowedDids = new Set<string>();
              for (let i = 0; i < didsRaw.length; i++) {
                if (typeof didsRaw[i] === 'string') {
                  allowedDids.add(didsRaw[i] as string);
                }
              }
            }
          }
        }
      }

      let onlineCount = 0;
      let totalCount = 0;
      const pinnedList: Array<Record<string, Object>> = [];
      const favOnline: Array<Record<string, Object>> = [];
      const toggleableOnline: Array<Record<string, Object>> = [];
      const otherOnline: Array<Record<string, Object>> = [];
      if (typeof devicesRaw === 'string' && devicesRaw.length > 0) {
        const devicesMap = JSON.parse(devicesRaw) as Record<string, Record<string, Object>>;
        const hidden = new Set<string>(WidgetSyncService.parseStringArray(settingsPrefs.getSync(REMOVED_KEY, '')));
        // 按用户自选卡片设备顺序优先加入（即便设备暂离线也保留占位，方便知晓状态）
        const pinnedSet = new Set<string>();
        for (let i = 0; i < pinnedDids.length; i++) {
          const did = pinnedDids[i];
          const dev = devicesMap[did];
          if (dev !== undefined && !hidden.has(did)) {
            pinnedList.push(dev);
            pinnedSet.add(did);
          }
        }
        const keys = Object.keys(devicesMap);
        for (let i = 0; i < keys.length; i++) {
          const did = keys[i];
          const d = devicesMap[did];
          if (d === undefined || hidden.has(did)) {
            continue;
          }
          if (allowedDids !== null && allowedDids.size > 0 && !allowedDids.has(did)) {
            continue;
          }
          totalCount++;
          if (d['online'] === true) {
            onlineCount++;
            if (pinnedSet.has(did)) {
              continue;
            }
            const prop = powerProps[did];
            const canToggle = prop !== undefined && prop.used;
            if (favoriteDids.indexOf(did) >= 0) {
              favOnline.push(d);
            } else if (canToggle) {
              toggleableOnline.push(d);
            } else {
              otherOnline.push(d);
            }
          }
        }
      }

      const ordered: Array<Record<string, Object>> = [];
      for (let i = 0; i < pinnedList.length; i++) {
        ordered.push(pinnedList[i]);
      }
      for (let i = 0; i < favOnline.length; i++) {
        ordered.push(favOnline[i]);
      }
      for (let i = 0; i < toggleableOnline.length; i++) {
        ordered.push(toggleableOnline[i]);
      }
      for (let i = 0; i < otherOnline.length; i++) {
        ordered.push(otherOnline[i]);
      }

      const dev1 = ordered.length > 0 ? ordered[0] : undefined;
      const dev2 = !isCompact && ordered.length > 1 ? ordered[1] : undefined;

      const dev1Did = dev1 !== undefined && typeof dev1['did'] === 'string' ? (dev1['did'] as string) : '';
      const dev2Did = dev2 !== undefined && typeof dev2['did'] === 'string' ? (dev2['did'] as string) : '';
      const dev1Online = dev1 !== undefined && dev1['online'] === true;
      const dev2Online = dev2 !== undefined && dev2['online'] === true;
      const dev1Prop = dev1Did.length > 0 ? powerProps[dev1Did] : undefined;
      const dev2Prop = dev2Did.length > 0 ? powerProps[dev2Did] : undefined;
      const dev1CanToggle = dev1Online && dev1Prop !== undefined && dev1Prop.used;
      const dev2CanToggle = dev2Online && dev2Prop !== undefined && dev2Prop.used;
      const dev1State = dev1Online && dev1Did.length > 0 ? powerStates[dev1Did] : undefined;
      const dev2State = dev2Online && dev2Did.length > 0 ? powerStates[dev2Did] : undefined;
      const dev1SensorSummary = dev1Online && dev1Did.length > 0
        ? formatWidgetSensorSummary(sensorReadings[dev1Did], useFahrenheit) : '';
      const dev2SensorSummary = dev2Online && dev2Did.length > 0
        ? formatWidgetSensorSummary(sensorReadings[dev2Did], useFahrenheit) : '';

      return {
        homeName: homeName,
        onlineCount: onlineCount,
        totalCount: totalCount,
        isCompact: isCompact,
        dev1Did: dev1Did,
        dev1Name: WidgetSyncService.resolveDeviceName(dev1, nameOverrides, '暂无在线设备'),
        dev1Sub: WidgetSyncService.resolveDeviceSub(dev1, dev1State, dev1SensorSummary),
        dev1CanToggle: dev1CanToggle,
        dev1IsOn: dev1State === true,
        dev1HasSensor: dev1SensorSummary.length > 0,
        dev2Did: dev2Did,
        dev2Name: dev2 !== undefined ? WidgetSyncService.resolveDeviceName(dev2, nameOverrides, '') : '',
        dev2Sub: dev2 !== undefined ? WidgetSyncService.resolveDeviceSub(dev2, dev2State, dev2SensorSummary) : '',
        dev2CanToggle: dev2CanToggle,
        dev2IsOn: dev2State === true,
        dev2HasSensor: dev2SensorSummary.length > 0
      };
    } catch (_err) {
      return fallback;
    }
  }

  /** 从桌面「快捷场景」卡片直接执行手动场景并回显执行状态 */
  static async runSceneFromWidget(
    context: common.Context,
    sceneId: string,
    homeId: string,
    sceneName: string,
    formId: string
  ): Promise<void> {
    if (sceneId.length === 0) {
      return;
    }
    const entry = WidgetSyncService.getFormEntry(context, formId);
    const label = sceneName.length > 0 ? sceneName : '场景';
    const runningPayload = WidgetSyncService.buildScenePayload(context, entry.dimension, `正在执行「${label}」…`);
    formProvider.updateForm(formId, formBindingData.createFormBindingData(runningPayload)).catch((): void => {
    });
    try {
      await xiaomiDataService.runScene(sceneId, homeId);
      const okPayload = WidgetSyncService.buildScenePayload(context, entry.dimension, `已执行「${label}」`);
      formProvider.updateForm(formId, formBindingData.createFormBindingData(okPayload)).catch((): void => {
      });
    } catch (err) {
      const msg = err instanceof Error ? err.message : '执行失败';
      Logger.warn('widget runScene failed sceneId=%{public}s err=%{public}s', sceneId, msg);
      const failPayload = WidgetSyncService.buildScenePayload(context, entry.dimension, '执行失败，请重试');
      formProvider.updateForm(formId, formBindingData.createFormBindingData(failPayload)).catch((): void => {
      });
    }
  }

  /** 从桌面卡片直接切换设备电源，并同步更新本地持久化状态和所有卡片 */
  static async toggleDeviceFromWidget(context: common.Context, did: string, formId: string): Promise<void> {
    if (did.length === 0) {
      return;
    }
    try {
      const settingsPrefs = preferences.getPreferencesSync(context, { name: SETTINGS_STORE_NAME });
      const powerProps = WidgetSyncService.parseQuickPowerProps(settingsPrefs.getSync(QUICK_POWER_PROPS_KEY, ''));
      const powerStates = WidgetSyncService.parseQuickPowerStates(settingsPrefs.getSync(QUICK_POWER_STATES_KEY, ''));
      const prop = powerProps[did];
      if (!prop?.used || WidgetSyncService.parseStringArray(settingsPrefs.getSync(REMOVED_KEY, '')).includes(did)) {
        WidgetSyncService.updateSingleForm(context, formId);
        return;
      }

      const controller = await xiaomiDataService.getDeviceController();
      let current: boolean | undefined = powerStates[did];
      if (current === undefined) {
        const live = await controller.getProperty(did, prop.siid, prop.piid);
        current = switchState(live);
      }
      if (current === undefined || WidgetSyncService.parseStringArray(settingsPrefs.getSync(REMOVED_KEY, '')).includes(did)) {
        WidgetSyncService.updateSingleForm(context, formId);
        return;
      }
      const nextState = !current;

      // 乐观更新卡片显示，再下发指令，失败时回滚
      const optimistic = WidgetSyncService.cloneBoolMap(powerStates);
      optimistic[did] = nextState;
      WidgetSyncService.savePowerStates(settingsPrefs, optimistic);
      WidgetSyncService.refreshAllWidgets(context);

      try {
        await controller.setProperty(did, prop.siid, prop.piid, nextState);
      } catch (err) {
        const msg = err instanceof Error ? err.message : String(err);
        Logger.warn('widget toggle failed did=%{public}s err=%{public}s', did, msg);
        WidgetSyncService.savePowerStates(settingsPrefs, powerStates);
        WidgetSyncService.refreshAllWidgets(context);
      }
    } catch (err) {
      const msg = err instanceof Error ? err.message : String(err);
      Logger.warn('widget toggle error did=%{public}s err=%{public}s', did, msg);
      WidgetSyncService.updateSingleForm(context, formId);
    }
  }

  static updateSingleForm(context: common.Context, formId: string): void {
    const entry = WidgetSyncService.getFormEntry(context, formId);
    if (entry.formName === FORM_NAME_SCENE) {
      const sceneData = WidgetSyncService.buildScenePayload(context, entry.dimension);
      formProvider.updateForm(formId, formBindingData.createFormBindingData(sceneData)).catch((): void => {
      });
      return;
    }
    const data = WidgetSyncService.buildPayload(context, entry.dimension);
    formProvider.updateForm(formId, formBindingData.createFormBindingData(data)).catch((): void => {
    });
  }

  static refreshAllWidgets(context: common.Context): void {
    try {
      const entries = WidgetSyncService.loadForms(context);
      if (entries.length === 0) {
        return;
      }
      for (let i = 0; i < entries.length; i++) {
        const entry = entries[i];
        if (entry.formName === FORM_NAME_SCENE) {
          const scenePayload = WidgetSyncService.buildScenePayload(context, entry.dimension);
          formProvider.updateForm(entry.formId, formBindingData.createFormBindingData(scenePayload))
            .catch((): void => {
            });
        } else {
          const payload = WidgetSyncService.buildPayload(context, entry.dimension);
          formProvider.updateForm(entry.formId, formBindingData.createFormBindingData(payload))
            .catch((): void => {
            });
        }
      }
    } catch (_err) {
    }
  }

  private static resolveDeviceName(
    device: Record<string, Object> | undefined,
    overrides: Record<string, string>,
    emptyFallback: string
  ): string {
    if (device === undefined) {
      return emptyFallback;
    }
    const did = typeof device['did'] === 'string' ? (device['did'] as string) : '';
    if (did.length > 0) {
      const custom = overrides[did];
      if (custom !== undefined && custom.length > 0) {
        return custom;
      }
    }
    if (typeof device['name'] === 'string' && (device['name'] as string).length > 0) {
      return device['name'] as string;
    }
    return emptyFallback;
  }

  private static resolveDeviceSub(
    device: Record<string, Object> | undefined,
    powerOn: boolean | undefined,
    sensorSummary: string
  ): string {
    if (device === undefined) {
      return '点击打开智居';
    }
    const room = typeof device['roomName'] === 'string' ? (device['roomName'] as string) : '';
    return resolveWidgetDeviceSub(device['online'] === true, room, powerOn, sensorSummary);
  }

  private static loadCachedDevices(context: common.Context): Record<string, Record<string, Object>> {
    try {
      const cachePrefs = preferences.getPreferencesSync(context, { name: CACHE_STORE_NAME });
      const raw = cachePrefs.getSync(HOME_SNAPSHOT_KEY, '');
      if (typeof raw !== 'string' || !raw) return {};
      const snapshot = JSON.parse(raw) as Record<string, Object>;
      const devices = snapshot['devicesJson'];
      if (typeof devices === 'string' && devices) return JSON.parse(devices) as Record<string, Record<string, Object>>;
    } catch (_err) {
    }
    return {};
  }

  private static loadForms(context: common.Context): StoredFormEntry[] {
    const prefs = preferences.getPreferencesSync(context, { name: WIDGET_STORE_NAME });
    const raw = prefs.getSync(WIDGET_FORMS_KEY, '');
    if (typeof raw !== 'string' || raw.length === 0) {
      return [];
    }
    try {
      const parsed = JSON.parse(raw) as Object;
      if (!(parsed instanceof Array)) {
        return [];
      }
      const list: StoredFormEntry[] = [];
      for (let i = 0; i < parsed.length; i++) {
        const item = parsed[i] as Record<string, Object>;
        if (item !== undefined && typeof item['formId'] === 'string' && (item['formId'] as string).length > 0) {
          const dim = typeof item['dimension'] === 'number' ? (item['dimension'] as number) : FORM_DIMENSION_2X4;
          const name = typeof item['formName'] === 'string' && (item['formName'] as string).length > 0
            ? (item['formName'] as string) : FORM_NAME_HOME;
          list.push({ formId: item['formId'] as string, formName: name, dimension: dim });
        }
      }
      return list;
    } catch (_err) {
      return [];
    }
  }

  private static saveForms(context: common.Context, entries: StoredFormEntry[]): void {
    const prefs = preferences.getPreferencesSync(context, { name: WIDGET_STORE_NAME });
    prefs.putSync(WIDGET_FORMS_KEY, JSON.stringify(entries));
    prefs.flush().catch((): void => {
    });
  }

  private static savePowerStates(prefs: preferences.Preferences, states: Record<string, boolean>): void {
    prefs.putSync(QUICK_POWER_STATES_KEY, JSON.stringify(states));
    prefs.flush().catch((): void => {
    });
  }

  private static cloneBoolMap(src: Record<string, boolean>): Record<string, boolean> {
    const copy: Record<string, boolean> = {};
    const keys = Object.keys(src);
    for (let i = 0; i < keys.length; i++) {
      copy[keys[i]] = src[keys[i]];
    }
    return copy;
  }

  private static parseQuickPowerProps(raw: Object): Record<string, StoredQuickPowerProp> {
    if (typeof raw !== 'string' || raw.length === 0) {
      return {} as Record<string, StoredQuickPowerProp>;
    }
    try {
      return JSON.parse(raw) as Record<string, StoredQuickPowerProp>;
    } catch (_err) {
      return {} as Record<string, StoredQuickPowerProp>;
    }
  }

  private static parseQuickPowerStates(raw: Object): Record<string, boolean> {
    if (typeof raw !== 'string' || raw.length === 0) {
      return {} as Record<string, boolean>;
    }
    try {
      return JSON.parse(raw) as Record<string, boolean>;
    } catch (_err) {
      return {} as Record<string, boolean>;
    }
  }

  private static parseSensorProps(raw: Object): Record<string, StoredSensorProp> {
    if (typeof raw !== 'string' || raw.length === 0) {
      return {} as Record<string, StoredSensorProp>;
    }
    try {
      return JSON.parse(raw) as Record<string, StoredSensorProp>;
    } catch (_err) {
      return {} as Record<string, StoredSensorProp>;
    }
  }

  private static parseSensorReadings(raw: Object): Record<string, StoredSensorReading> {
    if (typeof raw !== 'string' || raw.length === 0) {
      return {} as Record<string, StoredSensorReading>;
    }
    try {
      return JSON.parse(raw) as Record<string, StoredSensorReading>;
    } catch (_err) {
      return {} as Record<string, StoredSensorReading>;
    }
  }

  private static parseStringArray(raw: Object): string[] {
    if (typeof raw !== 'string' || raw.length === 0) {
      return [];
    }
    try {
      const parsed = JSON.parse(raw) as Object;
      if (parsed instanceof Array) {
        return parsed.map((item: Object): string => String(item));
      }
    } catch (_err) {
    }
    return [];
  }

  private static parseStringMap(raw: Object): Record<string, string> {
    if (typeof raw !== 'string' || raw.length === 0) {
      return {} as Record<string, string>;
    }
    try {
      return JSON.parse(raw) as Record<string, string>;
    } catch (_err) {
      return {} as Record<string, string>;
    }
  }
}
