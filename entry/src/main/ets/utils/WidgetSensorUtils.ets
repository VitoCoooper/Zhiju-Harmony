/*
 * 鸿米家（miha）— HarmonyOS NEXT native Xiaomi Home / MIoT control client.
 *
 * Copyright (C) 2026 鸿米家（miha）项目开发者
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { InfoSpecProperty } from '../models/HomePageModels';
import { celsiusToFahrenheit, isCelsiusUnit } from './TemperatureDisplay';

// M100 的 2.4 是实测水温，9.4 和 9.5 是提醒阈值。
export function widgetWaterTemperature(model: string): InfoSpecProperty | null {
  if (model !== 'hfjh.fishbowl.m100') return null;
  return { siid: 2, piid: 4, unit: 'celsius' };
}

export interface StoredSensorProp {
  tempSiid?: number;
  tempPiid?: number;
  tempUnit?: string;
  humSiid?: number;
  humPiid?: number;
  humUnit?: string;
}

export interface StoredSensorReading {
  tempValue?: number;
  tempUnit?: string;
  humValue?: number;
  humUnit?: string;
  tempUpdatedAt?: number;
  humUpdatedAt?: number;
}

const SENSOR_TTL_MS = 60 * 60 * 1000;

function fresh(at: number | undefined, now: number): boolean {
  return typeof at === 'number' && at <= now && now - at < SENSOR_TTL_MS;
}

export function mergeSensorReading(prev: StoredSensorReading | undefined, incoming: StoredSensorReading): StoredSensorReading {
  const temp = incoming.tempValue !== undefined && (incoming.tempUpdatedAt ?? 0) >= (prev?.tempUpdatedAt ?? 0);
  const hum = incoming.humValue !== undefined && (incoming.humUpdatedAt ?? 0) >= (prev?.humUpdatedAt ?? 0);
  return {
    tempValue: temp ? incoming.tempValue : prev?.tempValue,
    tempUnit: temp ? incoming.tempUnit : prev?.tempUnit,
    tempUpdatedAt: temp ? incoming.tempUpdatedAt : prev?.tempUpdatedAt,
    humValue: hum ? incoming.humValue : prev?.humValue,
    humUnit: hum ? incoming.humUnit : prev?.humUnit,
    humUpdatedAt: hum ? incoming.humUpdatedAt : prev?.humUpdatedAt
  };
}

/** 将 MIoT 返回的属性值安全解析为有限数字，避免 null / '' / boolean 被 Number() 转成 0 */
export function parseFiniteSensorNumber(raw: Object | undefined | null): number | undefined {
  if (raw === undefined || raw === null) {
    return undefined;
  }
  if (typeof raw === 'boolean') {
    return undefined;
  }
  if (typeof raw === 'number') {
    return Number.isFinite(raw) ? raw : undefined;
  }
  if (typeof raw === 'string') {
    const trimmed = raw.trim();
    if (trimmed.length === 0) {
      return undefined;
    }
    const parsed = Number(trimmed);
    return Number.isFinite(parsed) ? parsed : undefined;
  }
  return undefined;
}

function normalizeSensorUnit(unit: string, isTemperature: boolean): string {
  const key = unit.trim().toLowerCase();
  if (key.length === 0) {
    return isTemperature ? '°C' : '%';
  }
  if (isCelsiusUnit(key)) {
    return '°C';
  }
  if (key === 'fahrenheit' || key === '°f' || key === 'f' ||
    key === 'degree fahrenheit' || key === 'degrees fahrenheit') {
    return '°F';
  }
  if (key === 'percentage' || key === 'percent' || key === '%') {
    return '%';
  }
  return unit.trim();
}

export function formatWidgetSensorValue(
  value: number,
  unit: string,
  useFahrenheit: boolean,
  isTemperature: boolean
): string {
  if (!Number.isFinite(value)) {
    return '';
  }
  let displayValue = value;
  let displayUnit = unit;
  if (isTemperature && useFahrenheit && isCelsiusUnit(unit)) {
    displayValue = celsiusToFahrenheit(value);
    displayUnit = 'fahrenheit';
  }
  const rounded = Math.round(displayValue * 10) / 10;
  const numText = Number.isInteger(rounded) ? String(rounded) : rounded.toFixed(1);
  return `${numText}${normalizeSensorUnit(displayUnit, isTemperature)}`;
}

export function formatWidgetSensorSummary(
  reading: StoredSensorReading | undefined,
  useFahrenheit: boolean,
  now: number = Date.now()
): string {
  if (reading === undefined) {
    return '';
  }
  const parts: string[] = [];
  if (fresh(reading.tempUpdatedAt, now) && typeof reading.tempValue === 'number' && Number.isFinite(reading.tempValue)) {
    const tempText = formatWidgetSensorValue(reading.tempValue, reading.tempUnit ?? '', useFahrenheit, true);
    if (tempText.length > 0) {
      parts.push(tempText);
    }
  }
  if (fresh(reading.humUpdatedAt, now) && typeof reading.humValue === 'number' && Number.isFinite(reading.humValue)) {
    const humText = formatWidgetSensorValue(reading.humValue, reading.humUnit ?? '', useFahrenheit, false);
    if (humText.length > 0) {
      parts.push(humText);
    }
  }
  return parts.join(' · ');
}

export function resolveWidgetDeviceSub(
  online: boolean,
  roomName: string,
  powerOn: boolean | undefined,
  sensorSummary: string
): string {
  if (!online) {
    return roomName.length > 0 ? `离线 · ${roomName}` : '离线';
  }
  if (powerOn !== undefined) {
    const stateText = powerOn ? '已开启' : '已关闭';
    if (sensorSummary.length > 0) {
      return `${stateText} · ${sensorSummary}`;
    }
    return roomName.length > 0 ? `${stateText} · ${roomName}` : stateText;
  }
  if (sensorSummary.length > 0) {
    return sensorSummary;
  }
  return roomName.length > 0 ? roomName : '在线';
}
