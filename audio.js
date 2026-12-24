/* Audio for the closed turret. All ambience and mechanical sounds run locally. */
(() => {
  'use strict';

  const assetBase = document.currentScript?.src || document.baseURI;

  class TurretAudio {
    constructor() {
      this.volume = 0.72;
      this.muted = false;
      this.paused = false;
      this.unlocked = false;
      this.context = null;
      this.activeSounds = new Set();
      this.message = null;
      this.playback = null;
      this.speechVersion = 0;
      this.hiss = null;
      this.traverse = null;
      this.elevate = null;
    }

    unlock() {
      this.unlocked = true;
      if (!this.context) {
        const Context = window.AudioContext || window.webkitAudioContext;
        if (Context) {
          try {
            this.context = new Context();
            this.buildRoom();
          } catch {
            // Local radio clips and captions work independently of Web Audio.
            this.context = null;
          }
        }
      }
      this.mix();
      if (this.message && !this.playback) this.playMessage();
    }

    buildRoom() {
      const ctx = this.context;
      this.master = ctx.createGain();
      this.master.gain.value = 0;
      const compressor = ctx.createDynamicsCompressor();
      compressor.threshold.value = -12;
      compressor.ratio.value = 4;
      this.master.connect(compressor).connect(ctx.destination);
      this.room = ctx.createGain();
      this.room.connect(this.master);

      this.noise = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate);
      const samples = this.noise.getChannelData(0);
      for (let i = 0; i < samples.length; i++) samples[i] = 2 * Math.random() - 1;
      const air = ctx.createBufferSource();
      air.buffer = this.noise;
      air.loop = true;
      const grille = ctx.createBiquadFilter();
      grille.type = 'bandpass';
      grille.frequency.value = 335;
      grille.Q.value = 0.55;
      const airGain = ctx.createGain();
      airGain.gain.value = 0.049;
      air.connect(grille).connect(airGain).connect(this.room);
      air.start();
      const vent = ctx.createOscillator();
      vent.type = 'sine';
      vent.frequency.value = 76;
      const ventGain = ctx.createGain();
      ventGain.gain.value = 0.032;
      vent.connect(ventGain).connect(this.room);
      vent.start();
      this.effects = ctx.createGain();
      this.effects.connect(this.master);
      // Desis kanal: hanya terbuka selama pengamat bicara.
      const static_ = ctx.createBufferSource();
      static_.buffer = this.noise;
      static_.loop = true;
      const band = ctx.createBiquadFilter();
      band.type = 'bandpass';
      band.frequency.value = 2100;
      band.Q.value = 0.8;
      this.hiss = ctx.createGain();
      this.hiss.gain.value = 0;
      static_.connect(band).connect(this.hiss).connect(this.master);
      static_.start();
      // Penggerak turret: puluhan ton baja di atas cincin gigi. Dua lapis terpisah.
      const layer = () => { const g = ctx.createGain(); g.gain.value = 0; g.connect(this.master); return g; };
      const tone = (type, frequency, cutoff, level, out) => {
        const osc = ctx.createOscillator(); osc.type = type; osc.frequency.value = frequency;
        const low = ctx.createBiquadFilter(); low.type = 'lowpass'; low.frequency.value = cutoff;
        const gain = ctx.createGain(); gain.gain.value = level;
        osc.connect(low).connect(gain).connect(out); osc.start();
      };
      // Gerinda gigi: derau sempit yang dipotong-potong oleh ketukan gigi.
      const grind = (center, teeth, level, out) => {
        const src = ctx.createBufferSource(); src.buffer = this.noise; src.loop = true;
        const band = ctx.createBiquadFilter(); band.type = 'bandpass'; band.frequency.value = center; band.Q.value = 1.3;
        const gate = ctx.createGain(); gate.gain.value = level * .55;
        const lfo = ctx.createOscillator(); lfo.type = 'square'; lfo.frequency.value = teeth;
        const depth = ctx.createGain(); depth.gain.value = level * .45;
        lfo.connect(depth).connect(gate.gain);
        src.connect(band).connect(gate).connect(out); src.start(); lfo.start();
      };
      this.traverse = layer();
      tone('sawtooth', 33, 190, .9, this.traverse);
      tone('sawtooth', 49.5, 240, .55, this.traverse);
      tone('sine', 26, 120, 1, this.traverse);
      grind(150, 8.5, 1.6, this.traverse);
      grind(620, 17, .5, this.traverse);
      this.elevate = layer();
      tone('sawtooth', 66, 380, .7, this.elevate);
      tone('triangle', 133, 520, .45, this.elevate);
      tone('sine', 318, 900, .12, this.elevate);
      grind(260, 13, 1.1, this.elevate);
    }

    get audible() {
      return this.unlocked && !this.muted && !this.paused && this.volume > 0;
    }

    mix() {
      if (!this.context) return;
      const ctx = this.context;
      this.master.gain.setTargetAtTime(this.audible ? this.volume : 0, ctx.currentTime, 0.018);
      const shouldPlay = this.audible;
      if (this.changingContext || shouldPlay === (ctx.state === 'running')) return;
      this.changingContext = true;
      const transition = shouldPlay ? ctx.resume() : ctx.suspend();
      transition.catch(() => {}).finally(() => {
        this.changingContext = false;
        if (shouldPlay !== this.audible) this.mix();
      });
    }

    setVolume(value) {
      const volume = Number(value);
      if (!Number.isFinite(volume)) return;
      const wasAudible = this.audible;
      this.volume = Math.min(1, Math.max(0, volume));
      this.updatePlayback(wasAudible);
    }

    setMuted(value) {
      const wasAudible = this.audible;
      this.muted = Boolean(value);
      this.updatePlayback(wasAudible);
    }

    setPaused(value) {
      const wasAudible = this.audible;
      this.paused = Boolean(value);
      this.updatePlayback(wasAudible);
    }

    updatePlayback(wasAudible) {
      this.mix();
      if (!this.audible && wasAudible) this.interruptVoice();
      if (this.audible && !wasAudible && this.message) this.playMessage();
      if (this.playback) this.playback.volume = this.volume;
    }

    duck(active) {
      if (!this.context) return;
      const now = this.context.currentTime;
      this.room.gain.setTargetAtTime(active ? 0.22 : 1, now, 0.075);
      this.hiss.gain.setTargetAtTime(active ? 0.021 : 0, now, 0.04);
    }

    motor(traverse, elevate) {
      if (!this.context) return;
      const now = this.context.currentTime;
      this.traverse.gain.setTargetAtTime(traverse ? 0.34 : 0, now, traverse ? 0.16 : 0.1);
      this.elevate.gain.setTargetAtTime(elevate ? 0.2 : 0, now, elevate ? 0.12 : 0.08);
    }

    /* Satu pesan = beberapa klip berurutan. Pesan yang terpotong diputar lagi dari awal. */
    speak(keys) {
      this.stopVoice();
      if (!keys?.length) return;
      this.message = [...keys];
      if (this.audible) this.playMessage();
    }

    // Satu elemen Audio per klip, diunduh sebelum dibutuhkan; klip berikutnya sudah siap saat yang sekarang selesai.
    warm(key) {
      this.clips ??= new Map();
      let clip = this.clips.get(key);
      if (!clip) {
        clip = new Audio();
        clip.preload = 'auto';
        clip.src = new URL('audio/' + key + '.mp3', assetBase).href;
        this.clips.set(key, clip);
      }
      return clip;
    }

    // Unduh seluruh naskah sedikit demi sedikit saat permainan sedang diam.
    warmAll(keys) {
      if (this.warming) return;
      this.warming = true;
      let index = 0;
      const step = () => {
        for (let n = 0; n < 5 && index < keys.length; n++) this.warm(keys[index++]);
        if (index < keys.length) setTimeout(step, 400);
      };
      setTimeout(step, 2500);
    }

    playMessage() {
      const keys = this.message;
      if (!keys || !this.audible) return;
      const version = ++this.speechVersion;
      let index = 0;
      keys.forEach(key => this.warm(key));
      const finish = () => {
        this.playback = null;
        this.message = null;
        this.duck(false);
        this.effect('squelch');
      };
      const next = () => {
        if (version !== this.speechVersion) return;
        if (index >= keys.length) return finish();
        const clip = this.warm(keys[index++]);
        try { clip.currentTime = 0; } catch { /* Belum siap, mulai dari awal. */ }
        let done = false;
        const advance = () => { if (!done) { done = true; next(); } };
        this.playback = clip;
        clip.volume = this.volume;
        clip.onended = clip.onerror = advance;
        clip.play().catch(advance);
      };
      this.duck(true);
      this.effect('squelch');
      next();
    }

    interruptVoice() {
      ++this.speechVersion;
      if (this.playback) {
        this.playback.onended = this.playback.onerror = null;
        this.playback.pause();
        this.playback = null;
      }
      this.duck(false);
    }

    stopVoice() {
      this.interruptVoice();
      this.message = null;
    }

    effect(name) {
      if (!this.audible || !this.context) return;
      if (name === 'clunk') {
        this.pulse('noise', 900, 110, 0.17, 0.42);
        this.pulse('sine', 92, 38, 0.24, 0.5);
      } else if (name === 'settle') {
        this.pulse('sine', 72, 28, 0.42, 0.55);
        this.pulse('noise', 420, 80, 0.3, 0.3);
        this.pulse('triangle', 300, 110, 0.09, 0.12, 0.13);
      } else if (name === 'squelch') {
        this.pulse('noise', 3200, 1400, 0.09, 0.075);
      } else if (name === 'tick') {
        this.pulse('triangle', 620, 300, 0.028, 0.032);
      } else if (name === 'ram') {
        this.pulse('noise', 700, 160, 0.24, 0.24);
        this.pulse('sine', 150, 62, 0.2, 0.24, 0.12);
      } else if (name === 'click') {
        this.pulse('triangle', 950, 210, 0.05, 0.045);
      } else if (name === 'latch') {
        this.pulse('noise', 1900, 510, 0.085, 0.19);
        this.pulse('triangle', 480, 165, 0.09, 0.095, 0.045);
      } else if (name === 'return') {
        this.pulse('noise', 550, 920, 0.22, 0.10);
        this.pulse('triangle', 275, 110, 0.12, 0.09, 0.16);
      } else if (name === 'ring') {
        this.pulse('sine', 665, 628, 0.16, 0.082);
        this.pulse('sine', 840, 820, 0.14, 0.068, 0.185);
        this.pulse('noise', 2450, 960, 0.11, 0.06, 0.32);
      } else if (name === 'shot') {
        this.pulse('noise', 1900, 105, 0.57, 0.74);
        this.pulse('sine', 125, 38, 0.87, 0.56);
        this.pulse('noise', 510, 180, 0.61, 0.26, 0.11);
        this.pulse('triangle', 260, 79, 0.34, 0.13, 0.17);
      }
    }

    pulse(type, frequency, endFrequency, duration, volume, delay = 0) {
      const ctx = this.context;
      const start = ctx.currentTime + delay;
      const end = start + duration;
      const envelope = ctx.createGain();
      envelope.gain.setValueAtTime(0.0001, start);
      envelope.gain.exponentialRampToValueAtTime(volume, start + 0.008);
      envelope.gain.exponentialRampToValueAtTime(0.0001, end);
      envelope.connect(this.effects);
      let source;
      let filter;
      let pitch;
      if (type === 'noise') {
        source = ctx.createBufferSource();
        source.buffer = this.noise;
        filter = ctx.createBiquadFilter();
        filter.type = 'lowpass';
        source.connect(filter).connect(envelope);
        pitch = filter.frequency;
      } else {
        source = ctx.createOscillator();
        source.type = type;
        source.connect(envelope);
        pitch = source.frequency;
      }
      pitch.setValueAtTime(frequency, start);
      pitch.exponentialRampToValueAtTime(endFrequency, end);
      this.activeSounds.add(source);
      source.onended = () => {
        source.disconnect();
        filter?.disconnect();
        envelope.disconnect();
        this.activeSounds.delete(source);
      };
      source.start(start);
      source.stop(end + 0.01);
    }

    reset() {
      this.stopVoice();
      this.motor(false);
      for (const source of this.activeSounds) {
        try { source.stop(); } catch { /* Already ended. */ }
      }
      this.activeSounds.clear();
    }
  }

  window.TurretAudio = TurretAudio;
})();
