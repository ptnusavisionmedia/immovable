'use strict';
// Membuat ulang klip radio dari radio-lines.js. Perlu: edge-tts (pip) dan ffmpeg di PATH, serta internet.
// Pakai: node tools/make-voice.cjs [kunci ...]
// Suara mentah disimpan di tools/voice-raw/ supaya filter bisa diubah tanpa mengunduh ulang
// (hapus folder itu bila naskah, laju, atau nada berubah).
const {execFileSync} = require('node:child_process');
const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');
const {lines} = require('../radio-lines.js');

const voice = 'id-ID-ArdiNeural';
const pitchOffset = -7; // Hz, sedikit lebih berat dari naskah.
const out = path.join(__dirname, '..', 'audio');
const rawDir = path.join(__dirname, 'voice-raw');
fs.mkdirSync(rawDir, {recursive: true});

const trim = 'silenceremove=start_periods=1:start_threshold=-48dB';
// Radio lapangan tua: pita sangat sempit, kompresi keras, distorsi, sinyal bergoyang,
// lalu dicampur desis statis dan kresek acak.
const graph = [
  '[0:a]' + [trim, 'areverse', trim, 'areverse',
    'highpass=f=430', 'highpass=f=430', 'lowpass=f=2700', 'lowpass=f=2700',
    'equalizer=f=1500:t=q:w=1.4:g=6',
    'acompressor=threshold=-26dB:ratio=8:attack=3:release=80:makeup=6',
    'volume=5', 'asoftclip=type=atan', 'volume=2.2', 'asoftclip=type=hard:threshold=0.8',
    'acrusher=bits=7:samples=2:mix=0.3:mode=log',
    'tremolo=f=0.6:d=0.22', 'tremolo=f=7:d=0.12',
    'lowpass=f=3000', 'volume=0.62',
    'adelay=180:all=1', 'apad=pad_dur=0.3'].join(',') + '[voice]',
  'anoisesrc=color=white:amplitude=0.5:sample_rate=22050,highpass=f=900,lowpass=f=3200,tremolo=f=2.3:d=0.5,volume=0.2[hiss]',
  "aevalsrc='if(gt(random(0)\\,0.9991)\\,random(1)*2-1\\,0)':sample_rate=22050,lowpass=f=3500,volume=0.75[crackle]",
  '[voice][hiss][crackle]amix=inputs=3:duration=first:normalize=0,alimiter=limit=0.89[out]'
].join(';');

const wanted = process.argv.slice(2);
const kept = new Set();
for (const [key, [text, rate, pitch]] of Object.entries(lines)) {
  if (wanted.length && !wanted.includes(key)) continue;
  const stamp = crypto.createHash('md5').update([text, rate, pitch, pitchOffset].join('|')).digest('hex').slice(0, 8);
  const raw = path.join(rawDir, key + '-' + stamp + '.mp3');
  kept.add(path.basename(raw));
  if (!fs.existsSync(raw)) {
    const hz = parseInt(pitch, 10) + pitchOffset;
    // Layanan suara sesekali memutus koneksi; coba lagi beberapa kali.
    for (let attempt = 1; ; attempt++) {
      try {
        execFileSync('edge-tts', ['--voice', voice, '--rate=' + rate, '--pitch=' + (hz < 0 ? hz : '+' + hz) + 'Hz', '--text', text, '--write-media', raw], {stdio: 'pipe', timeout: 30000});
        break;
      } catch (error) {
        fs.rmSync(raw, {force: true});
        if (attempt >= 5) throw new Error('edge-tts gagal untuk "' + key + '": ' + String(error.stderr || error.message).slice(-400));
      }
    }
  }
  execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', raw, '-filter_complex', graph, '-map', '[out]', '-ac', '1', '-ar', '22050', '-b:a', '56k', path.join(out, key + '.mp3')]);
  console.log('ok', key);
}
if (!wanted.length) {
  for (const name of fs.readdirSync(rawDir)) if (!kept.has(name)) fs.rmSync(path.join(rawDir, name));
  for (const name of fs.readdirSync(out)) if (name.endsWith('.mp3') && !lines[name.slice(0, -4)]) fs.rmSync(path.join(out, name));
}
