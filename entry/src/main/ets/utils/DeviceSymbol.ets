// SPDX-License-Identifier: GPL-3.0-or-later

import { XiaomiDevice } from '../models/XiaomiHomeModels';
import { RoomDeviceEntry } from './RoomSummary';

const categories: Record<string, string> = {
  'light': 'light', 'lamp': 'light', 'ceiling': 'light',
  'camera': 'camera', 'ipc': 'camera', 'cctv': 'camera',
  'airp': 'purifier', 'airpurifier': 'purifier', 'purifier': 'purifier',
  'plug': 'plug', 'socket': 'plug', 'outlet': 'plug',
  'router': 'router', 'wifi': 'router', 'ap': 'router',
  'airc': 'ac', 'acpartner': 'ac', 'aircondition': 'ac', 'airconditioner': 'ac', 'airconditionoutlet': 'ac',
  'bulb': 'bulb',
  'lightstrip': 'strip', 'strip': 'strip',
  'desklamp': 'desk',
  'spotlight': 'spot', 'downlight': 'spot',
  'switch': 'switch', 'wallswitch': 'switch',
  'multiswitch': 'multi',
  'controller': 'panel', 'controlpanel': 'panel', 'panel': 'panel',
  'powerstrip': 'powerstrip',
  'fishbowl': 'fishbowl', 'fishtank': 'fishbowl',
  'curtain': 'curtain', 'motor': 'curtain',
  'lock': 'lock', 'doorlock': 'lock',
  'speaker': 'speaker', 'wifispeaker': 'speaker', 'sound': 'speaker', 'aiplayer': 'speaker',
  'fan': 'fan', 'venfan': 'fan', 'ceilingfan': 'fan',
  'humidifier': 'humidifier',
  'derh': 'dehumidifier', 'dehumidifier': 'dehumidifier',
  'airfresh': 'fresh', 'fresh': 'fresh',
  'heater': 'heater',
  'doorbell': 'doorbell', 'videodoorbell': 'doorbell', 'cateye': 'doorbell',
  'magnet': 'magnet', 'sensormagnet': 'magnet', 'magnetsensor': 'magnet',
  'motion': 'motion', 'sensormotion': 'motion', 'motionsensor': 'motion', 'sensoroccupy': 'motion', 'occupancysensor': 'motion',
  'sensorsmoke': 'smoke', 'smokesensor': 'smoke', 'smoke': 'smoke',
  'sensorgas': 'gas', 'sensornatgas': 'gas', 'gassensor': 'gas',
  'flood': 'flood', 'submersionsensor': 'flood',
  'sensorht': 'temp', 'temperaturehumiditysensor': 'temp', 'thermometer': 'temp',
  'sensor': 'sensor', 'senill': 'sensor', 'illuminationsensor': 'sensor',
  'airm': 'monitor', 'airmonitor': 'monitor',
  'airrtc': 'thermostat', 'thermostat': 'thermostat',
  'tv': 'tv', 'television': 'tv',
  'tvbox': 'tvbox',
  'projector': 'projector',
  'fridge': 'fridge', 'refrigerator': 'fridge',
  'washer': 'washer', 'washingmachine': 'washer',
  'vacuum': 'vacuum', 'robotcleaner': 'vacuum',
  'cleaner': 'cleaner', 'vacuumcleaner': 'cleaner',
  'mop': 'mop', 'moppingmachine': 'mop',
  'waterheater': 'waterheater',
  'waterpuri': 'water', 'waterpurifier': 'water',
  'ysj': 'dispenser', 'waterdispenser': 'dispenser',
  'cooker': 'cooker', 'ricecooker': 'cooker', 'precooker': 'cooker', 'pressurecooker': 'cooker',
  'hood': 'hood',
  'gateway': 'gateway', 'hub': 'gateway',
  'blegateway': 'bluetooth', 'bluetoothgateway': 'bluetooth',
  'remote': 'remote', 'remotecontrol': 'remote', 'ir': 'remote', 'irremote': 'remote',
  'airer': 'airer',
  'feeder': 'feeder', 'petfeeder': 'feeder',
  'petwaterer': 'petwater', 'petdrinkingfountain': 'petwater',
  'oven': 'oven',
  'microwave': 'microwave', 'microwaveoven': 'microwave',
  'dishwasher': 'dishwasher',
  'kettle': 'kettle', 'healthpot': 'kettle',
  'fryer': 'fryer', 'airfryer': 'fryer',
  'ihcooker': 'ih', 'inductioncooker': 'ih',
  'bhflight': 'bath', 'bathheater': 'bath',
  'toilet': 'toilet',
  'blanket': 'blanket', 'electricblanket': 'blanket',
  'diffuser': 'diffuser',
};

export function deviceIconKey(model: string, name: string, urn: string): string {
  const parts = model.toLowerCase().split('.');
  const type = (parts[1] || parts[0]).replace(/[-_]/g, '');
  const spec = (urn.split(':')[3] || '').replace(/[-_]/g, '').toLowerCase();
  const key = categories[type] || categories[spec] || categories[name.toLowerCase()];
  // 同一品类下，型号后缀和用户名称可区分具体外形。
  if (key === 'light') {
    const detail = (parts[2] || '') + name;
    if (/bulb|灯泡/.test(detail)) return 'bulb';
    if (/strip|灯带|灯条/.test(detail)) return 'strip';
    if (/desk|台灯|读写灯/.test(detail)) return 'desk';
    if (/spot|downlight|筒灯|射灯/.test(detail)) return 'spot';
  }
  if (key === 'switch' && /双|多键|[二两三四234][位键联路开]|^w[234]|^b[234]/.test((parts[2] || '') + name)) return 'multi';
  if (key === 'gateway' && /蓝牙|bluetooth/i.test(name)) return 'bluetooth';
  if (key === 'plug' && /排插|插排|插线板/.test(name)) return 'powerstrip';
  if (key && key !== 'sensor') return key;

  if (/宠物饮水/.test(name)) return 'petwater';
  if (/热水器/.test(name)) return 'waterheater';
  if (/净水/.test(name)) return 'water';
  if (/除湿/.test(name)) return 'dehumidifier';
  if (/蓝牙.*网关/.test(name)) return 'bluetooth';
  if (/电视盒|机顶盒/.test(name)) return 'tvbox';
  if (/洗碗/.test(name)) return 'dishwasher';
  if (/电磁炉/.test(name)) return 'ih';
  if (/浴霸/.test(name)) return 'bath';
  if (/烟雾|烟感/.test(name)) return 'smoke';
  if (/燃气|煤气/.test(name)) return 'gas';
  if (/人体|人在|存在传感/.test(name)) return 'motion';
  if (/门窗|门磁/.test(name)) return 'magnet';
  if (/温湿度|温度计|湿度计/.test(name)) return 'temp';
  if (/水浸|漏水/.test(name)) return 'flood';
  if (/门铃|猫眼/.test(name)) return 'doorbell';
  if (/排插|插排|插线板/.test(name)) return 'powerstrip';
  if (/[二两三四双多234]([位键联路开]|按钮).*开关|多键|双键|三键/.test(name)) return 'multi';
  if (/面板/.test(name)) return 'panel';
  if (/开关/.test(name)) return 'switch';
  if (/灯泡/.test(name)) return 'bulb';
  if (/灯带|灯条/.test(name)) return 'strip';
  if (/台灯|读写灯/.test(name)) return 'desk';
  if (/筒灯|射灯/.test(name)) return 'spot';
  if (/晾衣|晒衣/.test(name)) return 'airer';
  if (/喂食/.test(name)) return 'feeder';
  if (/遥控|红外发射/.test(name)) return 'remote';
  if (/门锁/.test(name)) return 'lock';
  if (/摄像|监控/.test(name)) return 'camera';
  if (/音箱|音响/.test(name)) return 'speaker';
  if (/窗帘/.test(name)) return 'curtain';
  if (/路由/.test(name)) return 'router';
  if (/空调/.test(name)) return 'ac';
  if (/风扇|电扇|循环扇|塔扇/.test(name)) return 'fan';
  if (/取暖|暖风|电暖/.test(name)) return 'heater';
  if (/空气监测|空气检测/.test(name)) return 'monitor';
  if (/加湿/.test(name)) return 'humidifier';
  if (/空气净化|净化器/.test(name)) return 'purifier';
  if (/插座/.test(name)) return 'plug';
  if (/鱼缸/.test(name)) return 'fishbowl';
  if (/新风/.test(name)) return 'fresh';
  if (/温控器/.test(name)) return 'thermostat';
  if (/电视/.test(name)) return 'tv';
  if (/投影/.test(name)) return 'projector';
  if (/冰箱/.test(name)) return 'fridge';
  if (/洗衣|烘干机/.test(name)) return 'washer';
  if (/扫地|扫拖/.test(name)) return 'vacuum';
  if (/吸尘/.test(name)) return 'cleaner';
  if (/洗地|拖地/.test(name)) return 'mop';
  if (/饮水/.test(name)) return 'dispenser';
  if (/电饭|压力锅/.test(name)) return 'cooker';
  if (/油烟机/.test(name)) return 'hood';
  if (/网关/.test(name)) return 'gateway';
  if (/烤箱/.test(name)) return 'oven';
  if (/微波/.test(name)) return 'microwave';
  if (/水壶|养生壶/.test(name)) return 'kettle';
  if (/炸锅/.test(name)) return 'fryer';
  if (/马桶/.test(name)) return 'toilet';
  if (/电热毯/.test(name)) return 'blanket';
  if (/香薰/.test(name)) return 'diffuser';
  if (/传感|感应/.test(name)) return 'sensor';
  if (/灯/.test(name)) return 'light';
  return key || 'generic';
}

export function deviceSymbol(device: XiaomiDevice | RoomDeviceEntry): Resource {
  if (device.did.startsWith('miwifi.')) return $r('app.media.ic_dev_router');
  switch (deviceIconKey(device.model, device.name, device.urn ?? '')) {
    case 'light': return $r('app.media.ic_dev_light');
    case 'camera': return $r('app.media.ic_dev_camera');
    case 'purifier': return $r('app.media.ic_dev_purifier');
    case 'plug': return $r('app.media.ic_dev_plug');
    case 'router': return $r('app.media.ic_dev_router');
    case 'ac': return $r('app.media.ic_dev_ac');
    case 'bulb': return $r('app.media.ic_dev_bulb');
    case 'strip': return $r('app.media.ic_dev_strip');
    case 'desk': return $r('app.media.ic_dev_desk');
    case 'spot': return $r('app.media.ic_dev_spot');
    case 'switch': return $r('app.media.ic_dev_switch');
    case 'multi': return $r('app.media.ic_dev_multi');
    case 'panel': return $r('app.media.ic_dev_panel');
    case 'powerstrip': return $r('app.media.ic_dev_powerstrip');
    case 'fishbowl': return $r('app.media.ic_dev_fishbowl');
    case 'curtain': return $r('app.media.ic_dev_curtain');
    case 'lock': return $r('app.media.ic_dev_lock');
    case 'speaker': return $r('app.media.ic_dev_speaker');
    case 'fan': return $r('app.media.ic_dev_fan');
    case 'humidifier': return $r('app.media.ic_dev_humidifier');
    case 'dehumidifier': return $r('app.media.ic_dev_dehumidifier');
    case 'fresh': return $r('app.media.ic_dev_fresh');
    case 'heater': return $r('app.media.ic_dev_heater');
    case 'doorbell': return $r('app.media.ic_dev_doorbell');
    case 'magnet': return $r('app.media.ic_dev_magnet');
    case 'motion': return $r('app.media.ic_dev_motion');
    case 'smoke': return $r('app.media.ic_dev_smoke');
    case 'gas': return $r('app.media.ic_dev_gas');
    case 'flood': return $r('app.media.ic_dev_flood');
    case 'temp': return $r('app.media.ic_dev_temp');
    case 'sensor': return $r('app.media.ic_dev_sensor');
    case 'monitor': return $r('app.media.ic_dev_monitor');
    case 'thermostat': return $r('app.media.ic_dev_thermostat');
    case 'tv': return $r('app.media.ic_dev_tv');
    case 'tvbox': return $r('app.media.ic_dev_tvbox');
    case 'projector': return $r('app.media.ic_dev_projector');
    case 'fridge': return $r('app.media.ic_dev_fridge');
    case 'washer': return $r('app.media.ic_dev_washer');
    case 'vacuum': return $r('app.media.ic_dev_vacuum');
    case 'cleaner': return $r('app.media.ic_dev_cleaner');
    case 'mop': return $r('app.media.ic_dev_mop');
    case 'waterheater': return $r('app.media.ic_dev_waterheater');
    case 'water': return $r('app.media.ic_dev_water');
    case 'dispenser': return $r('app.media.ic_dev_dispenser');
    case 'cooker': return $r('app.media.ic_dev_cooker');
    case 'hood': return $r('app.media.ic_dev_hood');
    case 'gateway': return $r('app.media.ic_dev_gateway');
    case 'bluetooth': return $r('app.media.ic_dev_bluetooth');
    case 'remote': return $r('app.media.ic_dev_remote');
    case 'airer': return $r('app.media.ic_dev_airer');
    case 'feeder': return $r('app.media.ic_dev_feeder');
    case 'petwater': return $r('app.media.ic_dev_petwater');
    case 'oven': return $r('app.media.ic_dev_oven');
    case 'microwave': return $r('app.media.ic_dev_microwave');
    case 'dishwasher': return $r('app.media.ic_dev_dishwasher');
    case 'kettle': return $r('app.media.ic_dev_kettle');
    case 'fryer': return $r('app.media.ic_dev_fryer');
    case 'ih': return $r('app.media.ic_dev_ih');
    case 'bath': return $r('app.media.ic_dev_bath');
    case 'toilet': return $r('app.media.ic_dev_toilet');
    case 'blanket': return $r('app.media.ic_dev_blanket');
    case 'diffuser': return $r('app.media.ic_dev_diffuser');
    default: return $r('app.media.ic_dev_generic');
  }
}
