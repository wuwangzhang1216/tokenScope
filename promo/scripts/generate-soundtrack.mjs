import {mkdirSync, writeFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {dirname, resolve} from 'node:path';

const sampleRate = 48000;
const durationSeconds = 45;
const sampleCount = sampleRate * durationSeconds;
const left = new Float64Array(sampleCount);
const right = new Float64Array(sampleCount);

let seed = 0x5c0fe;
const random = () => {
  seed = (1664525 * seed + 1013904223) >>> 0;
  return seed / 0xffffffff;
};

const smooth = (x) => x * x * (3 - 2 * x);
const clamp01 = (x) => Math.max(0, Math.min(1, x));

const addTone = ({start, duration, frequency, gain, pan = 0, attack = 0.08, release = 0.5}) => {
  const first = Math.max(0, Math.floor(start * sampleRate));
  const last = Math.min(sampleCount, Math.ceil((start + duration) * sampleRate));
  let phase = 0;
  for (let i = first; i < last; i += 1) {
    const t = (i - first) / sampleRate;
    const a = smooth(clamp01(t / attack));
    const r = smooth(clamp01((duration - t) / release));
    const env = Math.min(a, r);
    const drift = 1 + 0.0015 * Math.sin(2 * Math.PI * 0.13 * t);
    phase += (2 * Math.PI * frequency * drift) / sampleRate;
    const fundamental = Math.sin(phase);
    const overtone = 0.22 * Math.sin(phase * 2.001 + 0.4);
    const sample = (fundamental + overtone) * gain * env;
    const l = Math.sqrt((1 - pan) * 0.5);
    const rPan = Math.sqrt((1 + pan) * 0.5);
    left[i] += sample * l;
    right[i] += sample * rPan;
  }
};

const addPad = (start, duration, notes, gain = 0.026) => {
  notes.forEach((frequency, index) => {
    addTone({
      start,
      duration,
      frequency,
      gain: gain / Math.sqrt(notes.length),
      pan: -0.58 + (index / Math.max(1, notes.length - 1)) * 1.16,
      attack: 1.2,
      release: 1.4,
    });
    addTone({
      start: start + 0.02,
      duration,
      frequency: frequency * 2,
      gain: gain * 0.16 / Math.sqrt(notes.length),
      pan: 0.58 - (index / Math.max(1, notes.length - 1)) * 1.16,
      attack: 1.7,
      release: 1.7,
    });
  });
};

const addPulse = (start, frequency, gain = 0.07) => {
  addTone({start, duration: 0.34, frequency, gain, attack: 0.006, release: 0.31, pan: 0});
  addTone({
    start,
    duration: 0.22,
    frequency: frequency * 2,
    gain: gain * 0.16,
    attack: 0.004,
    release: 0.2,
    pan: 0,
  });
};

const addGlass = (start, frequency, gain = 0.09, pan = 0) => {
  addTone({start, duration: 1.7, frequency, gain, pan, attack: 0.004, release: 1.55});
  addTone({
    start: start + 0.006,
    duration: 1.25,
    frequency: frequency * 2.72,
    gain: gain * 0.2,
    pan: -pan,
    attack: 0.003,
    release: 1.12,
  });
};

const addTick = (start, gain = 0.025, pan = 0) => {
  const first = Math.max(0, Math.floor(start * sampleRate));
  const length = Math.floor(0.035 * sampleRate);
  let filter = 0;
  for (let j = 0; j < length && first + j < sampleCount; j += 1) {
    const t = j / sampleRate;
    const env = Math.exp(-t * 145);
    const noise = random() * 2 - 1;
    filter += 0.34 * (noise - filter);
    const sample = filter * env * gain;
    left[first + j] += sample * Math.sqrt((1 - pan) * 0.5);
    right[first + j] += sample * Math.sqrt((1 + pan) * 0.5);
  }
};

const addWhoosh = (start, duration = 0.55, gain = 0.04, direction = 1) => {
  const first = Math.max(0, Math.floor(start * sampleRate));
  const last = Math.min(sampleCount, Math.ceil((start + duration) * sampleRate));
  let filterL = 0;
  let filterR = 0;
  for (let i = first; i < last; i += 1) {
    const p = (i - first) / Math.max(1, last - first - 1);
    const env = Math.sin(Math.PI * p) ** 1.4;
    const coefficient = 0.025 + 0.36 * (direction > 0 ? p : 1 - p) ** 1.8;
    filterL += coefficient * (random() * 2 - 1 - filterL);
    filterR += coefficient * (random() * 2 - 1 - filterR);
    left[i] += filterL * env * gain;
    right[i] += filterR * env * gain;
  }
};

// Slow harmonic bed: Dmaj9 → Bm9 → Gmaj7 → Aadd9, then a resolved D close.
const chords = [
  [73.42, 110, 146.83, 164.81, 220],
  [61.74, 92.5, 123.47, 146.83, 185],
  [49, 73.42, 98, 123.47, 146.83],
  [55, 82.41, 110, 123.47, 164.81],
  [73.42, 110, 146.83, 164.81, 220],
  [49, 73.42, 98, 123.47, 146.83],
];

for (let i = 0; i < chords.length; i += 1) {
  addPad(i * 7.5, 8.4, chords[i], i === 0 ? 0.023 : 0.028);
}

const beat = 60 / 108;
const bassRoots = [73.42, 61.74, 49, 55];
for (let t = 3.33, beatIndex = 0; t < 40.45; t += beat, beatIndex += 1) {
  const section = Math.floor(t / 7.5) % bassRoots.length;
  addPulse(t, bassRoots[section] / 2, beatIndex % 4 === 0 ? 0.068 : 0.045);
  if (beatIndex % 2 === 1) addTick(t + 0.005, 0.017, beatIndex % 4 === 1 ? -0.28 : 0.28);
}

const transitions = [4, 10, 16, 22, 27, 33, 38, 42];
transitions.forEach((time, index) => {
  addWhoosh(time - 0.28, index === 2 || index === 6 ? 0.72 : 0.5, index === 2 ? 0.048 : 0.032);
  addTick(time, 0.06, index % 2 === 0 ? -0.16 : 0.16);
});

addGlass(0.2, 293.66, 0.08, -0.22);
addGlass(0.74, 440, 0.06, 0.24);
addGlass(16.08, 369.99, 0.045, 0.12);
addGlass(38.08, 293.66, 0.04, -0.08);

// Four-note brand cadence aligned with the final card.
[
  [42.08, 293.66, -0.34],
  [42.58, 369.99, -0.1],
  [43.08, 440, 0.16],
  [43.58, 587.33, 0.36],
].forEach(([start, frequency, pan], index) => addGlass(start, frequency, 0.07 - index * 0.006, pan));

let peak = 0;
for (let i = 0; i < sampleCount; i += 1) {
  const fadeIn = smooth(clamp01(i / (sampleRate * 0.15)));
  const fadeOut = smooth(clamp01((sampleCount - 1 - i) / (sampleRate * 1.15)));
  left[i] = Math.tanh(left[i] * 1.3) * fadeIn * fadeOut;
  right[i] = Math.tanh(right[i] * 1.3) * fadeIn * fadeOut;
  peak = Math.max(peak, Math.abs(left[i]), Math.abs(right[i]));
}

const scale = peak > 0 ? 0.86 / peak : 1;
const bytesPerSample = 2;
const channelCount = 2;
const dataBytes = sampleCount * channelCount * bytesPerSample;
const wav = Buffer.alloc(44 + dataBytes);
wav.write('RIFF', 0);
wav.writeUInt32LE(36 + dataBytes, 4);
wav.write('WAVE', 8);
wav.write('fmt ', 12);
wav.writeUInt32LE(16, 16);
wav.writeUInt16LE(1, 20);
wav.writeUInt16LE(channelCount, 22);
wav.writeUInt32LE(sampleRate, 24);
wav.writeUInt32LE(sampleRate * channelCount * bytesPerSample, 28);
wav.writeUInt16LE(channelCount * bytesPerSample, 32);
wav.writeUInt16LE(bytesPerSample * 8, 34);
wav.write('data', 36);
wav.writeUInt32LE(dataBytes, 40);

for (let i = 0, offset = 44; i < sampleCount; i += 1) {
  const l = Math.max(-1, Math.min(1, left[i] * scale));
  const r = Math.max(-1, Math.min(1, right[i] * scale));
  wav.writeInt16LE(Math.round(l * 32767), offset);
  wav.writeInt16LE(Math.round(r * 32767), offset + 2);
  offset += 4;
}

const scriptDir = dirname(fileURLToPath(import.meta.url));
const outputDir = resolve(scriptDir, '../audio');
const output = resolve(outputDir, 'tokenScope-launch.wav');
mkdirSync(outputDir, {recursive: true});
writeFileSync(output, wav);
console.log(`Wrote ${output} (${durationSeconds}s, ${sampleRate}Hz stereo PCM)`);
