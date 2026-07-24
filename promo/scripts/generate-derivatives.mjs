import {execFileSync} from 'node:child_process';
import {existsSync, statSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {dirname, resolve} from 'node:path';

const scriptDir = dirname(fileURLToPath(import.meta.url));
const repoDir = resolve(scriptDir, '..', '..');
const master = resolve(repoDir, 'demo/tokenScope-promo.mp4');
const cutdown = resolve(repoDir, 'demo/tokenScope-demo.mp4');
const gif = resolve(repoDir, 'demo/tokenScope-demo.gif');
const contactSheet = resolve(repoDir, 'demo/tokenScope-promo-contact-sheet.png');

if (!existsSync(master)) {
  throw new Error(`Missing master film: ${master}\nRun \`npm run render\` first.`);
}

const runFfmpeg = (args) =>
  execFileSync('ffmpeg', ['-hide_banner', '-loglevel', 'error', '-y', ...args], {
    stdio: 'inherit',
  });

runFfmpeg([
  '-ss',
  '4',
  '-i',
  master,
  '-t',
  '12',
  '-vf',
  'fade=t=out:st=11.5:d=0.5,format=yuv420p',
  '-af',
  'afade=t=out:st=11.5:d=0.5',
  '-c:v',
  'libx264',
  '-preset',
  'slow',
  '-crf',
  '16',
  '-c:a',
  'aac',
  '-b:a',
  '192k',
  '-movflags',
  '+faststart',
  '-colorspace',
  'bt709',
  '-color_primaries',
  'bt709',
  '-color_trc',
  'bt709',
  cutdown,
]);

runFfmpeg([
  '-i',
  cutdown,
  '-filter_complex',
  'fps=12,scale=900:-2:flags=lanczos,split[s0][s1];[s0]palettegen=max_colors=128:stats_mode=diff[p];[s1][p]paletteuse=dither=bayer:bayer_scale=3',
  '-loop',
  '0',
  gif,
]);

runFfmpeg([
  '-i',
  master,
  '-vf',
  'fps=1/5,scale=640:360:flags=lanczos,tile=3x3',
  '-frames:v',
  '1',
  contactSheet,
]);

for (const output of [cutdown, gif, contactSheet]) {
  console.log(
    `${output.replace(`${repoDir}/`, '')}\t${(statSync(output).size / 1024 / 1024).toFixed(1)} MB`,
  );
}
