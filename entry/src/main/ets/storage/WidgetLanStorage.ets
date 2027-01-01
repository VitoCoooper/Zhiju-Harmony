// SPDX-License-Identifier: GPL-3.0-or-later
import { BusinessError } from '@kit.BasicServicesKit';
import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { routerAddress, XiaomiDevice } from '../models/XiaomiHomeModels';

const encoder = new util.TextEncoder();
const group = encoder.encode('zhiju_widget_lan_v1');

export interface WidgetLanInfo {
  owner: string;
  address: string;
  token: string;
}

export function widgetLanInfo(device: XiaomiDevice, owner: string): WidgetLanInfo | undefined {
  const address = routerAddress(device.localIp) || routerAddress(device.reportedLocalIp ?? '');
  if (!owner || !address || !/^\d+$/.test(device.did) || !/^[a-fA-F0-9]{32}$/.test(device.token) ||
    /^0+$/.test(device.token)) return undefined;
  return { owner, address, token: device.token };
}

export class WidgetLanStorage {
  static async save(device: XiaomiDevice, owner: string, isCurrent: () => Promise<boolean>): Promise<void> {
    const info = widgetLanInfo(device, owner);
    if (!info || !await isCurrent()) return;
    const writeId = encoder.encode(util.generateRandomUUID());
    const attrs = new Map<asset.Tag, asset.Value>();
    attrs.set(asset.Tag.ALIAS, encoder.encode('widget_lan_' + device.did));
    attrs.set(asset.Tag.DATA_LABEL_NORMAL_1, group);
    attrs.set(asset.Tag.DATA_LABEL_NORMAL_2, writeId);
    attrs.set(asset.Tag.SECRET, encoder.encode(JSON.stringify(info)));
    attrs.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
    attrs.set(asset.Tag.SYNC_TYPE, asset.SyncType.NEVER);
    attrs.set(asset.Tag.CONFLICT_RESOLUTION, asset.ConflictResolution.OVERWRITE);
    await asset.add(attrs);
    // 退出可能与跨进程写入重叠，只撤销本次写入，不能删除新会话的记录。
    if (!await isCurrent().catch(() => false)) await clearWidgetLan(writeId);
  }

  static async load(did: string, owner: string): Promise<WidgetLanInfo | undefined> {
    const query = new Map<asset.Tag, asset.Value>();
    query.set(asset.Tag.ALIAS, encoder.encode('widget_lan_' + did));
    query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);
    try {
      const records = await asset.query(query);
      const secret = records[0]?.get(asset.Tag.SECRET);
      if (!(secret instanceof Uint8Array)) return undefined;
      const info = JSON.parse(new util.TextDecoder('utf-8').decode(secret)) as WidgetLanInfo;
      return owner && info.owner === owner ? info : undefined;
    } catch {
      return undefined;
    }
  }
}

export async function clearWidgetLan(writeId?: Uint8Array): Promise<void> {
  const query = new Map<asset.Tag, asset.Value>();
  query.set(asset.Tag.DATA_LABEL_NORMAL_1, group);
  if (writeId) query.set(asset.Tag.DATA_LABEL_NORMAL_2, writeId);
  try {
    await asset.remove(query);
  } catch (err) {
    if ((err as BusinessError).code !== asset.ErrorCode.NOT_FOUND) throw err as Error;
  }
}
