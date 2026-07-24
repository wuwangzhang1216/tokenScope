import {copyFileSync, existsSync, mkdirSync, rmSync, statSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {dirname, resolve} from 'node:path';

const scriptDir = dirname(fileURLToPath(import.meta.url));
const promoDir = resolve(scriptDir, '..');
const repoDir = resolve(promoDir, '..');
const publicDir = resolve(promoDir, 'public');

const assets = [
  ['launch/product-hunt/source/latest-light/tab-now.png', 'stills/monitor-light.png'],
  ['launch/product-hunt/source/latest-detail-dark/tab-now.png', 'stills/monitor-detail-dark.png'],
  ['launch/product-hunt/source/latest-squad-dark/tab-now.png', 'stills/squad-dark.png'],
  ['launch/product-hunt/source/latest-dark/tab-stats.png', 'stills/stats-dark.png'],
  ['launch/product-hunt/source/latest-light/tab-history.png', 'stills/history-light.png'],
  ['launch/product-hunt/source/latest-light/settings.png', 'stills/settings-light.png'],
  ['launch/product-hunt/source/latest-dark/settings.png', 'stills/settings-dark.png'],
  ['Sources/TokenScope/Resources/Inter-variable.ttf', 'fonts/Inter-variable.ttf'],
  ['assets/brand/tokenScope-logo-primary.svg', 'brand/tokenScope-logo-primary.svg'],
  ['assets/brand/tokenScope-logo-reverse.svg', 'brand/tokenScope-logo-reverse.svg'],
  ['assets/brand/tokenScope-icon-reverse.svg', 'brand/tokenScope-icon-reverse.svg'],
  ['promo/audio/tokenScope-launch.wav', 'audio/tokenScope-launch.wav'],
];

const missing = assets
  .map(([source]) => source)
  .filter((source) => !existsSync(resolve(repoDir, source)));

if (missing.length > 0) {
  throw new Error(
    `Missing promo assets:\n${missing.map((item) => `  - ${item}`).join('\n')}\n` +
      'Regenerate the latest Product Hunt source captures before rendering the film.',
  );
}

rmSync(publicDir, {recursive: true, force: true});
let totalBytes = 0;
for (const [source, destination] of assets) {
  const sourcePath = resolve(repoDir, source);
  const destinationPath = resolve(publicDir, destination);
  mkdirSync(dirname(destinationPath), {recursive: true});
  copyFileSync(sourcePath, destinationPath);
  totalBytes += statSync(destinationPath).size;
}

console.log(`Staged ${assets.length} assets (${(totalBytes / 1024 / 1024).toFixed(1)} MB) in ${publicDir}`);
