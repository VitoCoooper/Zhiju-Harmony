// SPDX-License-Identifier: GPL-3.0-or-later
import { preferences } from '@kit.ArkData';
import { fileIo as fs } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { common } from '@kit.AbilityKit';

// 独立存储，避免账号资料进入设置导出包。
export function profileStore(context: common.UIAbilityContext): preferences.Preferences {
  return preferences.getPreferencesSync(context, { name: 'local_profiles' });
}

export async function saveAvatar(dir: string, uri: string): Promise<string> {
  const file = await fs.open(uri, fs.OpenMode.READ_ONLY);
  const path = dir + '/avatar_' + Date.now() + '.jpg';
  try {
    const source = image.createImageSource(file.fd);
    const packer = image.createImagePacker();
    let pixels: image.PixelMap | undefined;
    try {
      const info = await source.getImageInfo();
      const scale = Math.min(1, 768 / Math.max(info.size.width, info.size.height));
      pixels = await source.createPixelMap({ desiredSize: {
        width: Math.max(1, Math.round(info.size.width * scale)), height: Math.max(1, Math.round(info.size.height * scale))
      } });
      const data = await packer.packToData(pixels, { format: 'image/jpeg', quality: 90 });
      const output = await fs.open(path, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY);
      try {
        if (await fs.write(output.fd, data) !== data.byteLength) throw new Error('头像写入失败');
      } finally {
        await fs.close(output);
      }
      return 'file://' + path;
    } finally {
      await pixels?.release();
      await source.release();
      await packer.release();
    }
  } catch (err) {
    removeAvatar(dir, 'file://' + path);
    throw err as Error;
  } finally {
    await fs.close(file);
  }
}

export function removeAvatar(dir: string, uri: string): void {
  const prefix = 'file://' + dir + '/';
  if (!uri.startsWith(prefix) || !/^avatar_\d+\.jpg$/.test(uri.slice(prefix.length))) return;
  try { fs.unlinkSync(uri.slice(7)); } catch (_err) {}
}
