// SPDX-License-Identifier: GPL-3.0-or-later
import { bundleManager, common, wantConstant } from '@kit.AbilityKit';
import { fileIo as fs, fileUri } from '@kit.CoreFileKit';
import { zlib } from '@kit.BasicServicesKit';

export function iconFile(context: common.Context): string {
  return context.filesDir + '/desktop-icon.png';
}

export async function iconInstalled(context: common.Context): Promise<boolean> {
  const path = iconFile(context);
  if (!fs.accessSync(path)) return false;
  const bytes = await context.resourceManager.getMediaContent($r('app.media.home_custom'));
  if ((await fs.stat(path)).size !== bytes.length) return false;
  const file = await fs.open(path, fs.OpenMode.READ_ONLY);
  try {
    const local = new Uint8Array(bytes.length);
    return await fs.read(file.fd, local.buffer) === bytes.length &&
      bytes.every((value: number, index: number) => value === local[index]);
  } finally {
    await fs.close(file);
  }
}

export async function applyPendingIcon(context: common.UIAbilityContext): Promise<void> {
  const pending = context.filesDir + '/desktop-icon.pending';
  try {
    if (!fs.accessSync(pending) || !await iconInstalled(context)) return;
    await fs.unlink(pending);
    await bundleManager.setAlternateIcon('custom');
  } catch (_err) {
    // 仍可在外观设置手动选择。
  }
}

// 本项目的未签名 HAP 使用 ZIP STORE。普通压缩即使设为 0 级也不能保证 abc 可直接映射。
async function packHap(root: string, hap: string): Promise<void> {
  const names = (await fs.listFile(root, { recursion: true }))
    .map(name => name.replace(/^\//, '')).filter(name => name !== '.pages.info');
  if (!names.includes('ets/modules.abc') || !names.includes('resources.index') ||
    !names.includes('resources/base/media/home_custom.png')) throw new Error('安装包不完整');
  const checksum = zlib.createChecksumSync();
  const directory: Uint8Array[] = [];
  const output = await fs.open(hap, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
  let offset = 0;
  try {
    for (const name of names) {
      const path = root + '/' + name;
      const stat = await fs.stat(path);
      if (stat.isDirectory()) continue;
      if (!/^[\x20-\x7e]+$/.test(name)) throw new Error('不支持的资源路径');
      const data = new ArrayBuffer(stat.size);
      const input = await fs.open(path, fs.OpenMode.READ_ONLY);
      try {
        if (stat.size && await fs.read(input.fd, data) !== stat.size) throw new Error('读取安装包失败');
      } finally {
        await fs.close(input);
      }
      const header = new DataView(new ArrayBuffer(30 + name.length));
      header.setUint32(0, 0x04034b50, true);
      header.setUint16(4, 20, true);
      header.setUint16(6, 0x800, true);
      header.setUint16(12, 33, true);
      header.setUint32(14, stat.size ? await checksum.crc32(0, data) : 0, true);
      header.setUint32(18, stat.size, true);
      header.setUint32(22, stat.size, true);
      header.setUint16(26, name.length, true);
      for (let i = 0; i < name.length; i++) header.setUint8(30 + i, name.charCodeAt(i));
      const record = new Uint8Array(46 + name.length);
      const view = new DataView(record.buffer);
      view.setUint32(0, 0x02014b50, true);
      view.setUint16(4, 20, true);
      record.set(new Uint8Array(header.buffer, 4, 26), 6);
      view.setUint32(42, offset, true);
      record.set(new Uint8Array(header.buffer, 30), 46);
      directory.push(record);
      if (await fs.write(output.fd, header.buffer) !== header.byteLength ||
        (stat.size && await fs.write(output.fd, data) !== stat.size)) throw new Error('写入安装包失败');
      offset += header.byteLength + stat.size;
    }
    const tail = new Uint8Array(directory.reduce((sum: number, item: Uint8Array) => sum + item.length, 22));
    let pos = 0;
    for (const item of directory) {
      tail.set(item, pos);
      pos += item.length;
    }
    const end = new DataView(tail.buffer, pos);
    end.setUint32(0, 0x06054b50, true);
    end.setUint16(8, directory.length, true);
    end.setUint16(10, directory.length, true);
    end.setUint32(12, pos, true);
    end.setUint32(16, offset, true);
    if (await fs.write(output.fd, tail.buffer) !== tail.length) throw new Error('写入目录失败');
  } finally {
    await fs.close(output);
  }
}

export async function installIcon(context: common.UIAbilityContext): Promise<void> {
  const root = context.cacheDir + '/icon-package';
  const hap = context.cacheDir + '/Zhiju-custom.hap';
  if (fs.accessSync(root)) await fs.rmdir(root);
  if (fs.accessSync(hap)) await fs.unlink(hap);
  await fs.mkdir(root);
  try {
    // 仅使用本应用的已安装包，不打包用户数据。
    await zlib.decompressFile(context.bundleCodeDir + '/entry.hap', root);
    const target = root + '/resources/base/media/home_custom.png';
    if (!fs.accessSync(target) || !fs.accessSync(root + '/module.json')) throw new Error('图标资源缺失');
    await fs.copyFile(iconFile(context), target);
    await packHap(root, hap);
  } finally {
    await fs.rmdir(root);
  }
  if ((await fs.stat(hap)).size < 1) throw new Error('生成安装包失败');
  const marker = await fs.open(context.filesDir + '/desktop-icon.pending', fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
  await fs.close(marker);
  await context.startAbility({
    bundleName: 'com.tonghongxiang.hapstore',
    abilityName: 'EntryAbility',
    action: 'ohos.want.action.viewData',
    entities: ['entity.system.default'],
    flags: wantConstant.Flags.FLAG_AUTH_READ_URI_PERMISSION,
    uri: fileUri.getUriFromPath(hap),
    type: 'openharmony.hap'
  });
}
