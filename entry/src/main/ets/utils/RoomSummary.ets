// SPDX-License-Identifier: GPL-3.0-or-later
import { XiaomiDevice, XiaomiHome } from '../models/XiaomiHomeModels';
import { UserRoom } from '../storage/RoomStore';

export function roomTitle(room: UserRoom): string {
  return room.floor ? room.floor + '楼 ' + room.name : room.name;
}

export function deviceRoom(device: XiaomiDevice, rooms: UserRoom[]): UserRoom | undefined {
  return rooms.find(room => (!room.homeId || room.homeId === device.homeId) && room.dids.includes(device.did));
}

// 本地归属优先，云端设备列表常缺 room_name，需从同一家庭的房间成员反查。
export function resolvedRooms(homes: XiaomiHome[], local: UserRoom[], devices: (XiaomiDevice | RoomDeviceEntry)[]): UserRoom[] {
  const rooms = local.slice();
  for (const home of homes) {
    const assigned = new Set<string>();
    for (const item of local) {
      if (!item.homeId || item.homeId === home.homeId) item.dids.forEach(did => { assigned.add(did); });
    }
    const cloud: UserRoom[] = [];
    for (const room of home.roomList) {
      if (local.some(item => item.id === room.roomId && item.homeId === home.homeId)) continue;
      cloud.push({ id: room.roomId, name: room.name, floor: '', homeId: home.homeId, homeName: home.name,
        dids: room.dids.filter(did => !assigned.has(did)) });
    }
    for (const room of cloud) room.dids.forEach(did => { assigned.add(did); });
    for (const device of devices) {
      if (device.homeId !== home.homeId || assigned.has(device.did)) continue;
      const match = cloud.find(room => !!device.roomId && room.id === device.roomId) ??
        cloud.find(room => !!device.roomName && room.name === device.roomName);
      if (match) match.dids.push(device.did);
    }
    for (const room of cloud) rooms.push(room);
  }
  return rooms;
}

export function deviceRoomName(device: XiaomiDevice, rooms: UserRoom[]): string {
  const room = deviceRoom(device, rooms);
  return room ? roomTitle(room) : device.roomName;
}

// 快照按 did 唯一。首次匹配后移出，保留房间顺序和未分组设备的原始顺序。
export function sortDevicesByRoom(devices: XiaomiDevice[], rooms: UserRoom[]): XiaomiDevice[] {
  const pending = new Map<string, XiaomiDevice>();
  for (const device of devices) pending.set(device.did, device);
  const result: XiaomiDevice[] = [];
  const onlineFirst = (a: XiaomiDevice, b: XiaomiDevice): number => Number(b.online) - Number(a.online);
  for (const room of rooms) {
    const group: XiaomiDevice[] = [];
    for (const did of room.dids) {
      const device = pending.get(did);
      if (device && (!room.homeId || room.homeId === device.homeId)) {
        group.push(device);
        pending.delete(did);
      }
    }
    for (const device of group.sort(onlineFirst)) result.push(device);
  }
  return result.concat(Array.from(pending.values()).sort(onlineFirst));
}

export interface RoomDeviceEntry {
  model: string;
  urn?: string;
  roomId?: string;
  roomName?: string;
  did: string;
  name: string;
  online: boolean;
  location: string;
  homeId: string;
}

export function filterRooms(rooms: UserRoom[], devices: RoomDeviceEntry[], keyword: string): UserRoom[] {
  const query = keyword.trim().toLowerCase();
  if (!query) return rooms;
  const matches = new Set(devices.filter(device => device.name.toLowerCase().includes(query)).map(device => device.did));
  return rooms.filter(room => `${room.homeName} ${room.floor ? room.floor + '楼' : ''} ${room.name}`.toLowerCase().includes(query) ||
    room.dids.some(did => matches.has(did)));
}

export function roomSummary(rooms: UserRoom[], devices: RoomDeviceEntry[]): string {
  const ids = new Set<string>();
  for (const room of rooms) {
    for (const did of room.dids) ids.add(did);
  }
  const listed = devices.filter(device => ids.has(device.did));
  return `${rooms.length} 个房间 · ${listed.length} 台已分配 · ${listed.filter(device => device.online).length} 台在线`;
}
