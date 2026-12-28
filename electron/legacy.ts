import { app } from 'electron';
import * as fs from 'fs';
import * as path from 'path';

/**
 * Upgrade path from releases before 0.3.0, which shipped under another name
 * and therefore used other folders. These two constants (and their
 * counterparts in build/installer.nsh) exist only to find what the old
 * version left behind; nothing new is ever written under these names.
 */
const LEGACY_DATA_DIR = 'Zirtola Shot';
const LEGACY_UPDATER_CACHE = 'zirtola-shot-updater';

/** Carry settings over on the first run. Must run before getSettings(). */
export function migrateLegacySettings(): void {
  const target = path.join(app.getPath('userData'), 'settings.json');
  const source = path.join(app.getPath('appData'), LEGACY_DATA_DIR, 'settings.json');
  try {
    if (fs.existsSync(target) || !fs.existsSync(source)) return;
    fs.mkdirSync(path.dirname(target), { recursive: true });
    fs.copyFileSync(source, target);
  } catch (err) {
    console.error('Settings migration failed:', err);
  }
}

/**
 * Drop the old updater's download cache (stale installers, ~100 MB each).
 * Best effort: right after an update the installer may still be running from
 * this folder, in which case the next launch finishes the job.
 */
export function removeLegacyUpdaterCache(): void {
  const localAppData = process.env.LOCALAPPDATA;
  if (!app.isPackaged || !localAppData) return;
  fs.rm(path.join(localAppData, LEGACY_UPDATER_CACHE), { recursive: true, force: true }, () => {});
}
