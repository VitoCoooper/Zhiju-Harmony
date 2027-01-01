// SPDX-License-Identifier: GPL-3.0-or-later

import { switchState } from '../components/CapabilityRenderer';
import { DeviceController } from '../controllers/DeviceController';

export async function setWidgetPower(controller: DeviceController, did: string, siid: number, piid: number,
  target: boolean): Promise<boolean | undefined> {
  try {
    const actual = await controller.setReadableSwitch(did, siid, piid, target);
    if (actual === target) return actual;
  } catch {
    // 回执可能丢失，不能再次下发开关指令。
  }
  // 云端可能在两次快速回读后仍返回旧值，稍后只再核对一次。
  await new Promise<void>((resolve) => { setTimeout(resolve, 1500); });
  return switchState(await controller.getProperty(did, siid, piid));
}

// 不同系统版本可能直接传参，也可能把卡片参数包装在 params 中。
export function widgetParams(params: Record<string, Object>): Record<string, Object> {
  const nested = params['params'];
  // 桌面会把 deviceDid 同时放在外层，message 的实际指令仍在 params 内。
  if (!nested || (params['action'] !== 'message' && (params['deviceDid'] || params['openTab'] !== undefined))) {
    return params;
  }
  const value = typeof nested === 'string' ? JSON.parse(nested) as Object : nested;
  return value && typeof value === 'object' ? value as Record<string, Object> : params;
}

export function widgetTab(params: Record<string, Object>): number {
  if (params['message'] === 'open_home') return 0;
  if (params['message'] === 'open_smart') return 1;
  const tab = params['openTab'];
  return typeof tab === 'number' && Number.isInteger(tab) && tab >= 0 && tab <= 3 ? tab : -1;
}
