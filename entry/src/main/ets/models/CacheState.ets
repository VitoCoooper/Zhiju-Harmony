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

export enum DataSourceState {
  ONLINE = 'online',
  CACHED = 'cached',
  STALE = 'stale'
}

export function cacheNotice(state: DataSourceState): string {
  if (state === DataSourceState.STALE) return '刷新失败，缓存可能已过期';
  if (state === DataSourceState.CACHED) return '刷新失败，显示最近缓存';
  return '';
}

export interface XiaomiHomeSnapshot {
  state: DataSourceState;
  uid: string;
  homesJson: string;
  devicesJson: string;
  updatedAt: number;
}
