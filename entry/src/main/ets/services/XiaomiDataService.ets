/*
 * 鸿米家（miha）— HarmonyOS NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 鸿米家（miha）项目开发者
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { common } from '@kit.AbilityKit';
import { MIoTSpecInstance } from '../models/MIotSpecModels';
import { Logger } from '../utils/Logger';
import { XiaomiAuthError, XiaomiErrorCode } from '../models/XiaomiErrors';
import { ALL_HOMES_ID, XiaomiDevice, XiaomiHome, XiaomiScene, XiaomiUser } from '../models/XiaomiHomeModels';
import { MIoTSpecParser } from '../miot/MIoTSpecParser';
import { SecureAuthStorage } from '../storage/SecureAuthStorage';
import { DeviceController } from '../controllers/DeviceController';
import { DeviceEventBus } from '../events/DeviceEventBus';
import { CloudDeviceTransport } from '../controllers/CloudDeviceTransport';
import { XiaomiHomeSnapshot } from '../models/CacheState';
import { JsonCache } from '../storage/JsonCache';
import { XiaomiHomeRepository } from '../repositories/XiaomiHomeRepository';
import { XiaomiSpecRepository } from '../repositories/XiaomiSpecRepository';
import { MijiaApiClient, MijiaAuthData, MijiaConsumableItem, MijiaMessageItem } from '../cloud/MijiaApiClient';
import { TankTimerKind, TankPlanList, TankPlan, listTankPlans, changeTankPlan } from '../cloud/TankTimer';
import { sameMijiaSession, SecureMijiaAuthStorage } from '../storage/SecureMijiaAuthStorage';
import { MijiaDeviceTransport } from '../controllers/MijiaDeviceTransport';
import { MijiaSpecClient } from '../miot/MijiaSpecClient';
import { LanDeviceTransport } from '../lan/LanDeviceTransport';
import { LanDeviceSession } from '../models/LanDeviceSession';
import { WidgetSyncService } from './WidgetSyncService';

export async function verifySessionExpired(client: MijiaApiClient): Promise<boolean> {
  try {
    await client.getHomes();
    return false;
  } catch (err) {
    return err instanceof XiaomiAuthError && err.code === XiaomiErrorCode.AUTH_TOKEN_EXPIRED;
  }
}

export class XiaomiDataService {
  private static widgetClient: XiaomiDataService | null = null;

  // 桌面进程可跨越主应用的退出和换号，按安全存储中的会话隔离客户端和设备缓存。
  static async forWidget(): Promise<XiaomiDataService | null> {
    const auth = await SecureMijiaAuthStorage.load();
    const cached = XiaomiDataService.widgetClient;
    if (cached && sameMijiaSession(cached.mijiaAuth, auth)) return cached;
    cached?.homeRepository?.close();
    XiaomiDataService.widgetClient = null;
    if (!auth?.userId || !auth.serviceToken) return null;
    const client = new XiaomiDataService();
    client.mijiaAuth = auth;
    client.mijiaClient = new MijiaApiClient(auth);
    XiaomiDataService.widgetClient = client;
    return client;
  }

  async widgetSessionCurrent(): Promise<boolean> {
    return this.mijiaAuth !== null && this === XiaomiDataService.widgetClient &&
      await SecureMijiaAuthStorage.isCurrent(this.mijiaAuth);
  }

  private mijiaAuth: MijiaAuthData | null = null;
  private mijiaClient: MijiaApiClient | null = null;
  private homeRepository?: XiaomiHomeRepository;
  private readonly specParser: MIoTSpecParser = new MIoTSpecParser();
  private readonly mijiaSpecClient: MijiaSpecClient = new MijiaSpecClient();
  private readonly eventBus: DeviceEventBus = new DeviceEventBus();
  private readonly lanTransports: Map<string, LanDeviceTransport> = new Map();
  private readonly lanSessionSignatures: Map<string, string> = new Map();

  async ensureReady(): Promise<void> {
    if (this.mijiaClient !== null && this.mijiaAuth !== null) {
      return;
    }
    const stored = await SecureMijiaAuthStorage.load();
    if (stored === null) {
      throw new XiaomiAuthError(XiaomiErrorCode.AUTH_TOKEN_EXPIRED, 'not authenticated');
    }
    if (this.mijiaClient !== null) return;
    this.mijiaAuth = stored;
    this.mijiaClient = new MijiaApiClient(stored);
  }

  // 单个接口拒绝访问时，用家庭列表核对当前会话，不因断网或共享权限变化清除登录。
  async sessionExpired(): Promise<boolean> {
    const client = this.mijiaClient;
    if (!client) return this.mijiaAuth === null;
    const expired = await verifySessionExpired(client);
    return expired && this.mijiaClient === client;
  }

  async setMijiaAuth(auth: MijiaAuthData): Promise<void> {
    await SecureMijiaAuthStorage.save(auth);
    this.homeRepository?.close();
    this.homeRepository = undefined;
    this.mijiaAuth = auth;
    this.mijiaClient = new MijiaApiClient(auth);
  }

  async getMijiaAuth(): Promise<MijiaAuthData | null> {
    if (this.mijiaAuth !== null) {
      return this.mijiaAuth;
    }
    return SecureMijiaAuthStorage.load();
  }

  /**
   * UNVERIFIED: the current `sid=mijia` QR login flow does not expose a
   * verified Xiaomi account nickname/avatar endpoint. The upstream OAuth
   * profile endpoint requires an OAuth access token and client id, which this
   * login path intentionally does not use. Keep this method returning null
   * instead of fabricating a request URL or response.
   */
  async getUserProfile(): Promise<XiaomiUser | null> {
    return null;
  }

  async isAuthenticated(): Promise<boolean> {
    if (this.mijiaAuth !== null) return true;
    // 解锁后首次读取凭据可能暂时失败，只重试本地读取。
    try {
      await this.ensureReady();
    } catch (err) {
      if (err instanceof XiaomiAuthError) return false;
      await new Promise<void>(resolve => { setTimeout(resolve, 350); });
      await this.ensureReady();
    }
    return true;
  }

  async getHomes(): Promise<XiaomiHome[]> {
    await this.ensureReady();
    return this.mijiaClient!.getHomes();
  }

  async getDevices(homeIds?: string[]): Promise<Record<string, XiaomiDevice>> {
    await this.ensureReady();
    return this.mijiaClient!.getDevices(homeIds);
  }

  async getTankPlans(did: string, kind: TankTimerKind): Promise<TankPlanList> {
    await this.ensureReady();
    return listTankPlans(this.mijiaClient!, did, kind);
  }

  async updateTankPlan(did: string, previous: TankPlan | null, next: TankPlan | null, acknowledged: string): Promise<TankPlanList> {
    await this.ensureReady();
    return changeTankPlan(this.mijiaClient!, did, previous, next, acknowledged);
  }

  async getScenes(homeId: string): Promise<XiaomiScene[]> {
    await this.ensureReady();
    return this.mijiaClient!.getScenes(homeId);
  }

  async runScene(sceneId: string, homeId: string): Promise<Record<string, Object>> {
    await this.ensureReady();
    return this.mijiaClient!.runScene(sceneId, homeId);
  }

  async getDeviceSpec(urn: string): Promise<MIoTSpecInstance> {
    await this.ensureReady();
    return this.specParser.parse(urn);
  }

  async getDeviceSpecForDevice(device: XiaomiDevice): Promise<MIoTSpecInstance> {
    await this.ensureReady();
    const urn = device.urn.trim();
    if (urn.length > 0) {
      try {
        return await this.specParser.parse(urn);
      } catch (err) {
        if (!device.model) {
          throw err instanceof Error ? err : new Error('获取设备规格失败');
        }
      }
    }
    if (!device.model) {
      throw new Error('缺少设备型号，无法获取控制功能');
    }
    const spec = await this.mijiaSpecClient.getByModel(device.model);
    // 仅接受相同版本，避免把其他固件的属性编号用于当前设备。
    if (!spec.services.length || (urn && spec.urn !== urn)) {
      throw new Error('未找到匹配的设备规格');
    }
    return spec;
  }

  async getDeviceSpecForDeviceCached(device: XiaomiDevice, context: common.Context): Promise<MIoTSpecInstance> {
    await this.ensureReady();
    const repository = new XiaomiSpecRepository(this.specParser, new JsonCache(context));
    const key = device.urn.trim() || 'model:' + device.model;
    const cached = repository.readCache(key);
    if (cached !== null) {
      return cached;
    }
    try {
      const spec = await this.getDeviceSpecForDevice(device);
      repository.save(key, spec);
      return spec;
    } catch (err) {
      // 旧的型号页缓存没有动作参数，不能用于下发指令。
      const legacy = device.urn ? repository.readCache(key, true) : null;
      if (legacy !== null) {
        return legacy;
      }
      throw err instanceof Error ? err : new Error('获取设备规格失败');
    }
  }

  async getDeviceSpecCached(
    urn: string,
    context: common.UIAbilityContext,
    forceRefresh: boolean = false
  ): Promise<MIoTSpecInstance> {
    await this.ensureReady();
    const repository = new XiaomiSpecRepository(this.specParser, new JsonCache(context));
    return repository.get(urn, forceRefresh);
  }

  async getHomeSnapshot(
    context: common.Context,
    forceRefresh: boolean = false
  ): Promise<XiaomiHomeSnapshot> {
    await this.ensureReady();
    if (!this.homeRepository) {
      this.homeRepository = new XiaomiHomeRepository(this.mijiaClient!, new JsonCache(context));
    }
    const snapshot = await this.homeRepository.loadSnapshot(forceRefresh);
    WidgetSyncService.refreshAllWidgets(context);
    return snapshot;
  }

  recentDevice(did: string): XiaomiDevice | undefined {
    return this.homeRepository?.recentDevice(did);
  }

  async getDeviceController(device?: XiaomiDevice): Promise<DeviceController> {
    await this.ensureReady();
    const cloudTransport = new MijiaDeviceTransport(this.mijiaClient!);
    if (device !== undefined && device.token.length >= 32 && device.localIp.length > 0) {
      const session: LanDeviceSession = {
        did: device.did,
        address: device.localIp,
        port: 54321,
        tokenHex: device.token,
        keyHex: '',
        ivHex: ''
      };
      const signature = `${device.localIp}:${device.token}`;
      let lanTransport = this.lanTransports.get(device.did);
      if (lanTransport !== undefined && this.lanSessionSignatures.get(device.did) !== signature) {
        await lanTransport.close();
        lanTransport = undefined;
      }
      if (lanTransport === undefined) {
        lanTransport = new LanDeviceTransport();
        lanTransport.connect(session);
        this.lanTransports.set(device.did, lanTransport);
      } else {
        lanTransport.connect(session);
      }
      this.lanSessionSignatures.set(device.did, signature);
      const preferLan = AppStorage.get<boolean>('preferLanControl') === true;
      return new DeviceController(cloudTransport, this.eventBus, lanTransport, undefined, preferLan);
    }
    return new DeviceController(cloudTransport, this.eventBus);
  }

  async getDeviceStatistics(
    did: string,
    key: string,
    dataType: string,
    limit: number,
    timeStart: number,
    timeEnd: number
  ): Promise<Object[]> {
    await this.ensureReady();
    return this.mijiaClient!.getStatistics(did, key, dataType, limit, timeStart, timeEnd);
  }

  async checkCloudMessages(beginAt?: number): Promise<Record<string, Object>> {
    await this.ensureReady();
    return this.mijiaClient!.checkNewMsg(beginAt);
  }

  async getCloudMessageList(homeId: string): Promise<MijiaMessageItem[]> {
    await this.ensureReady();
    const client = this.mijiaClient!;
    if (homeId !== ALL_HOMES_ID) {
      return client.getMessageList(homeId);
    }
    const homes = await client.getHomes();
    const groups = await Promise.all(homes.map((home: XiaomiHome) => client.getMessageList(home.homeId)));
    const messages = new Map<string, MijiaMessageItem>();
    for (const group of groups) {
      for (const item of group) {
        messages.set(item.messageId, item);
      }
    }
    return Array.from(messages.values()).sort((a: MijiaMessageItem, b: MijiaMessageItem) => b.time - a.time);
  }

  async getConsumableItems(homeId: string): Promise<MijiaConsumableItem[]> {
    await this.ensureReady();
    const client = this.mijiaClient!;
    if (homeId !== ALL_HOMES_ID) {
      return client.getConsumableItems(homeId, await client.getHomeOwner(homeId));
    }
    const homes = await client.getHomes();
    const groups = await Promise.all(homes.map((home: XiaomiHome) => client.getConsumableItems(home.homeId, home.uid)));
    const devices = new Map<string, MijiaConsumableItem>();
    for (const group of groups) {
      for (const item of group) {
        devices.set(item.did, item);
      }
    }
    return Array.from(devices.values());
  }

  getEventBus(): DeviceEventBus {
    return this.eventBus;
  }

  async clearSession(): Promise<void> {
    this.homeRepository?.close();
    this.homeRepository = undefined;
    this.mijiaAuth = null;
    this.mijiaClient = null;
    const transports = Array.from(this.lanTransports.values());
    this.lanTransports.clear();
    this.lanSessionSignatures.clear();
    for (let i = 0; i < transports.length; i++) {
      try {
        await transports[i].close();
      } catch (err) {
      }
    }
    await SecureMijiaAuthStorage.clear();
  }
}

export const xiaomiDataService = new XiaomiDataService();
