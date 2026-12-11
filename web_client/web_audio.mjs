// Lightweight WebAudio output for AudioEvent records emitted by BrowserClient.
// Lazily opens AudioContext on user gesture and stays silent/error-free in headless browsers.

export function createWebAudio() {
  let ctx = null;
  let noiseBuf = null;
  let eventsObserved = 0;
  let eventsPlayed = 0;

  function ensureContext() {
    if (ctx) return ctx;
    const AudioCtx = globalThis.AudioContext || globalThis.webkitAudioContext;
    if (!AudioCtx) return null;
    try {
      ctx = new AudioCtx();
      const len = Math.floor(ctx.sampleRate * 0.25);
      noiseBuf = ctx.createBuffer(1, len, ctx.sampleRate);
      const data = noiseBuf.getChannelData(0);
      let s = 0x52414d53;
      for (let i = 0; i < len; i++) {
        s = (Math.imul(s, 1664525) + 1013904223) >>> 0;
        data[i] = (s / 0xffffffff) * 2 - 1;
      }
    } catch {
      ctx = null;
    }
    return ctx;
  }

  function unlock() {
    const c = ensureContext();
    if (c && c.state === 'suspended') {
      c.resume().catch(() => {});
    }
  }

  function spatialGainPan(pos, camera) {
    if (!pos || !camera?.pos_m) return { gain: 1.0, pan: 0.0 };
    const dx = pos.x - camera.pos_m.x;
    const dy = pos.y - camera.pos_m.y;
    const dz = pos.z - camera.pos_m.z;
    const dist = Math.hypot(dx, dy, dz);
    const gain = 1.0 / (1.0 + dist * 0.08);
    if (dist < 0.05) return { gain: 1.0, pan: 0.0 };
    // Forward is (cos(yaw), 0, sin(yaw)); right is (-sin(yaw), 0, cos(yaw)).
    const sy = Math.sin(camera.yaw_rad || 0);
    const cy = Math.cos(camera.yaw_rad || 0);
    const rightDot = (-sy * dx + cy * dz) / dist;
    return { gain: Math.min(1.0, gain), pan: Math.max(-1.0, Math.min(1.0, rightDot)) };
  }

  function burst({ freq = 180, endFreq = 55, dur = 0.09, gain = 0.22, pan = 0, noise = 0.6, type = 'triangle' }) {
    if (!ctx || ctx.state !== 'running') return false;
    const t = ctx.currentTime;
    const out = ctx.createGain();
    out.gain.setValueAtTime(Math.max(0.0001, gain), t);
    out.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    if (typeof ctx.createStereoPanner === 'function') {
      const p = ctx.createStereoPanner();
      p.pan.setValueAtTime(pan, t);
      out.connect(p);
      p.connect(ctx.destination);
    } else {
      out.connect(ctx.destination);
    }

    if (freq > 0) {
      const osc = ctx.createOscillator();
      osc.type = type;
      osc.frequency.setValueAtTime(freq, t);
      osc.frequency.exponentialRampToValueAtTime(Math.max(20, endFreq), t + dur);
      osc.connect(out);
      osc.start(t);
      osc.stop(t + dur + 0.01);
    }
    if (noise > 0 && noiseBuf) {
      const src = ctx.createBufferSource();
      src.buffer = noiseBuf;
      const ng = ctx.createGain();
      ng.gain.setValueAtTime(noise, t);
      src.connect(ng);
      ng.connect(out);
      src.start(t);
      src.stop(t + Math.min(dur, 0.24));
    }
    return true;
  }

  function playEvent(ev, camera) {
    eventsObserved++;
    if (!ctx || ctx.state !== 'running') return;
    let played = false;
    switch (ev.tag) {
      case 'EvLocalShot':
        played = burst({ freq: 210, endFreq: 48, dur: 0.11, gain: 0.26, pan: 0, noise: 0.75 });
        break;
      case 'EvRemoteShot': {
        const { gain, pan } = spatialGainPan(ev.values?.[2], camera);
        played = burst({ freq: 190, endFreq: 55, dur: 0.09, gain: 0.18 * gain, pan, noise: 0.65 });
        break;
      }
      case 'EvExplosion': {
        const { gain, pan } = spatialGainPan(ev.values?.[1], camera);
        played = burst({ freq: 90, endFreq: 24, dur: 0.35, gain: 0.35 * gain, pan, noise: 0.9, type: 'sawtooth' });
        break;
      }
      case 'EvDryFire':
        played = burst({ freq: 1200, endFreq: 600, dur: 0.03, gain: 0.12, pan: 0, noise: 0.2, type: 'square' });
        break;
      case 'EvReload': {
        const { gain, pan } = spatialGainPan(ev.values?.[2], camera);
        played = burst({ freq: 520, endFreq: 320, dur: 0.06, gain: 0.1 * gain, pan, noise: 0.25 });
        break;
      }
      case 'EvFootstep': {
        const { gain, pan } = spatialGainPan(ev.values?.[2], camera);
        played = burst({ freq: 110, endFreq: 45, dur: 0.045, gain: 0.07 * gain, pan, noise: 0.3 });
        break;
      }
      case 'EvHitConfirm': {
        const [, kill] = ev.values || [];
        played = burst({ freq: kill ? 1320 : 880, endFreq: kill ? 1760 : 660, dur: 0.055, gain: 0.16, pan: 0, noise: 0 });
        break;
      }
      case 'EvImpact': {
        const { gain, pan } = spatialGainPan(ev.value?.pos, camera);
        played = burst({ freq: 420, endFreq: 140, dur: 0.05, gain: 0.12 * gain, pan, noise: 0.5 });
        break;
      }
      case 'EvGlassBreak': {
        const { gain, pan } = spatialGainPan(ev.value?.origin, camera);
        played = burst({ freq: 2400, endFreq: 900, dur: 0.14, gain: 0.16 * gain, pan, noise: 0.7, type: 'square' });
        break;
      }
      case 'EvVoxelCollapse': {
        const { gain, pan } = spatialGainPan(ev.values?.[0], camera);
        played = burst({ freq: 120, endFreq: 38, dur: 0.2, gain: 0.2 * gain, pan, noise: 0.8 });
        break;
      }
      case 'EvNearMiss': {
        const { gain, pan } = spatialGainPan(ev.values?.[0], camera);
        played = burst({ freq: 1600, endFreq: 400, dur: 0.07, gain: 0.14 * gain, pan, noise: 0.4 });
        break;
      }
      case 'EvFlagState':
        played = burst({ freq: 660, endFreq: 880, dur: 0.12, gain: 0.12, pan: 0, noise: 0, type: 'sine' });
        break;
      case 'EvVault':
      case 'EvRepair': {
        const pos = ev.tag === 'EvVault' ? ev.values?.[1] : ev.values?.[0];
        const { gain, pan } = spatialGainPan(pos, camera);
        played = burst({ freq: 300, endFreq: 180, dur: 0.05, gain: 0.08 * gain, pan, noise: 0.3 });
        break;
      }
      default:
        break;
    }
    if (played) eventsPlayed++;
  }

  return {
    unlock,
    playEvents(events, camera) {
      if (!events?.length) return;
      for (const ev of events) playEvent(ev, camera);
    },
    stats() {
      return {
        state: ctx ? ctx.state : 'uninitialized',
        eventsObserved,
        eventsPlayed,
      };
    },
    close() {
      if (ctx) {
        const old = ctx;
        ctx = null;
        old.close().catch(() => {});
      }
    },
  };
}
