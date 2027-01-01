// SPDX-License-Identifier: GPL-3.0-or-later
import { XiaomiDevice } from '../models/XiaomiHomeModels';
import { HomeCard } from './HomeSwitch';

export function validLayout(value: string): string {
  return value === 'rooms' || value === 'scenes' ? value : 'classic';
}

export function useFloatingBar(style: string, layout: string): boolean {
  if (style === 'floating' || style === 'fixed') return style === 'floating';
  return layout === 'classic';
}

export function roomPhotoHeight(width: number, offset: number = 0): number {
  return Math.max(0, Math.min(152, width * 0.45) - Math.max(0, offset));
}

export function layoutTitle(layout: string): string {
  return layout === 'rooms' ? '房间列表' : (layout === 'scenes' ? '场景大卡' : '经典网格');
}

export function isTank(device: XiaomiDevice): boolean {
  return device.model.includes('.fishbowl.') || device.urn.includes(':device:fish-tank:');
}

export interface HomeSections {
  featured: HomeCard[];
  regular: HomeCard[];
  offline: HomeCard[];
  deviceCount: number;
  offlineCount: number;
}

export function homeSections(cards: HomeCard[], largeTank: boolean, groupOffline: boolean): HomeSections {
  const featured: HomeCard[] = [];
  const regular: HomeCard[] = [];
  const offline: HomeCard[] = [];
  const devices = new Set<string>();
  const offlineDevices = new Set<string>();
  for (const card of cards) {
    const device = card.device;
    devices.add(device.did);
    if (largeTank && isTank(device)) {
      featured.push(card);
    } else if (groupOffline && !device.online) {
      offline.push(card);
      offlineDevices.add(device.did);
    } else {
      regular.push(card);
    }
  }
  return { featured, regular, offline, deviceCount: devices.size, offlineCount: offlineDevices.size };
}

export function adjacentRoom(keys: string[], current: string, dx: number, dy: number): string {
  const index = keys.indexOf(current);
  if (index < 0 || Math.abs(dx) < 48 || Math.abs(dx) <= Math.abs(dy)) return '';
  return keys[index + (dx < 0 ? 1 : -1)] ?? '';
}
