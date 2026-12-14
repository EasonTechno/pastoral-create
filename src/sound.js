// Each cue layers [instrument, MIDI key, gain, optional delay in milliseconds].
const CUES = {
  click:   [['wood', 79, .21], ['tick', 67, .1]],
  plant:   [['soil', 57, .24], ['bubble', 62, .31, 42]],
  harvest: [['leaves', 62, .23], ['pluck', 74, .28, 20], ['pluck', 81, .23, 100]],
  water:   [['stream', 60, .34], ['bubble', 72, .16, 55], ['bubble', 79, .13, 164], ['bubble', 76, .11, 301]],
  hoe:     [['wood', 47, .32], ['soil', 56, .38, 19], ['leaves', 54, .13, 65]],
  sell:    [['tick', 73, .18], ['bell', 83, .23], ['bell', 90, .16, 94]],
  craft:   [['wood', 64, .22], ['tick', 61, .23, 75], ['tick', 75, .16, 127], ['bell', 78, .2, 170]],
  build:   [['wood', 43, .38], ['soil', 53, .26], ['wood', 62, .26, 96], ['pluck', 69, .18, 118]],
  remove:  [['leaves', 51, .25], ['wood', 57, .29, 55], ['wood', 49, .27, 118]],
  open:    [['tick', 60, .16], ['pluck', 69, .22], ['pluck', 74, .19, 63]],
  reward:  [['pluck', 62, .24], ['pluck', 66, .23, 84], ['pluck', 69, .23, 168], ['bell', 74, .21, 257], ['bell', 81, .14, 416]],
  mine:    [['wood', 50, .28], ['tick', 55, .31], ['bell', 71, .16, 9], ['soil', 72, .2, 98]],
  error:   [['wood', 58, .29], ['wood', 53, .28, 116]],
  day:     [['flute', 74, .17], ['pluck', 66, .22], ['pluck', 69, .21, 160], ['bell', 78, .19, 322]],
  jump:    [['bounce', 60, .29], ['leaves', 67, .09]],
  step:    [['soil', 62, .14], ['wood', 40, .08]],
  chop:    [['wood', 49, .37], ['tick', 49, .24, 3], ['leaves', 65, .19, 42]],
  fish:    [['stream', 66, .26], ['bubble', 65, .26, 76], ['bubble', 74, .23, 173], ['bell', 81, .16, 277]],
};

// Two phrases in 6/8. First three pitches are the bass and broken chord.
// The melody enters on pulses 1, 4 and 6, with zeros for rests.
const BARS = [
  [50, 57, 64, 66, 69, 71], [47, 54, 62, 74,  0, 69],
  [43, 50, 59, 66, 64,  0], [45, 52, 61,  0, 62, 64],
  [50, 57, 66, 69, 71, 74], [42, 49, 57, 76, 74,  0],
  [43, 50, 59, 71, 69, 66], [45, 52, 59, 64,  0,  0],
  [47, 54, 62, 66,  0, 69], [43, 50, 59, 71, 74, 76],
  [50, 57, 66, 78, 76,  0], [45, 52, 61, 69,  0,  0],
  [43, 50, 59, 71, 66, 64], [47, 54, 62, 66, 69,  0],
  [45, 52, 59, 64,  0, 66], [50, 57, 66, 62,  0,  0],
];

const clamp = x => Math.max(0, Math.min(1, Number(x) || 0));
const { sin, exp, PI, random } = Math;
const TAU = 2 * PI;

// Synthesize a short mono sample once per instrument. Repeated tools, footsteps
// and musical notes only need a pitched buffer source and a gain envelope.
function instrument(ctx, name) {
  let low = 0, high = 0;
  function noise(a, b) {
    const x = 2 * random() - 1;
    low += a * (x - low);
    high += b * (x - high);
    return low - high;
  }
  function render(root, length, attack, wave, rate = 24000) {
    const omega = TAU * 440 * 2 ** ((root - 69) / 12);
    const buffer = ctx.createBuffer(1, Math.ceil(rate * length), rate);
    const data = buffer.getChannelData(0);
    for (let i = 0; i < data.length; i++) {
      const t = i / rate;
      data[i] = wave(t, omega * t) * Math.min(1, t / attack, (length - t) / .025);
    }
    return { root, buffer };
  }
  switch (name) {
    case 'wood':
      return render(60, .18, .001, (t, p) =>
        .77 * sin(p) * exp(-32*t) + .36 * sin(2.67*p) * exp(-75*t) + noise(.8, .14) * exp(-145*t));
    case 'tick':
      return render(60, .073, .0006, (t, p) =>
        (.42 * sin(6.24*p) + noise(.94, .25)) * exp(-75*t));
    case 'soil':
      return render(60, .19, .005, t => 3.7 * noise(.18, .022) * exp(-22*t));
    case 'leaves':
      return render(60, .33, .022, t => noise(.82, .29) * (1 + .4 * sin(83*t)) * exp(-10*t));
    case 'stream':
      return render(60, .56, .035, t =>
        1.7 * noise(.45, .115) * (.8 + .2 * sin(57*t)) * (1 - t/.56));
    case 'bubble':
      return render(67, .21, .002, (t, p) => sin(1.54*p - 64.5 * (1 - exp(-47*t))) * exp(-24*t));
    case 'bounce':
      return render(60, .245, .009, (t, p) => .8 * sin(p * (.7 + 2.2*t)) * exp(-14*t));
    case 'pluck':
      return render(67, 1.32, .003, (t, p) => {
        const a = p + .34 * (1 - exp(-90*t));
        return .68 * sin(a) * exp(-4.3*t) + .26 * sin(2.002*a) * exp(-8*t)
          + .12 * sin(3.008*a) * exp(-15*t) + .19 * noise(.8, .12) * exp(-115*t);
      });
    case 'bell':
      return render(81, 1.66, .004, (t, p) =>
        (.65 * sin(p) + .13 * sin(1.003*p)) * exp(-3.7*t)
        + .17 * sin(2.76*p) * exp(-8*t) + .08 * sin(4.09*p) * exp(-16*t));
    case 'bass':
      return render(47, 2.22, .035, (t, p) =>
        (.65 * sin(p) + .25 * sin(2*p) + .1 * sin(3*p)) * exp(-2.15*t));
    case 'flute':
      return render(72, 1.21, .115, (t, p) => {
        const a = p + .29 * sin(29*t);
        return (.72 * sin(a) + .11 * sin(2*a) + .10 * noise(.3, .04)) * (.5 + .5 * sin(3.5*t));
      });
    case 'breeze':
      return render(60, 6, .15, t => 1.7 * noise(.102, .024) * sin(PI*t/6) ** 2 * (.78 + .22 * sin(3*t)), 12000);
    case 'bird':
      return render(60, .175, .01, t =>
        sin(TAU * t * (1790 + t * (5400 - 27100*t))) * sin(PI*t/.175) ** 2);
    case 'cricket':
      return render(60, .48, .02, t =>
        sin(TAU * 3610*t) * Math.max(0, sin(TAU * 23*t)) ** 2 * sin(PI*t/.48));
  }
}

export class Soundscape {
  constructor() {
    this.volume = .65;
    this.music = true;
    this.night = 0;
    this.samples = new Map();
    this.last = new Map();
    this.pulse = 0;
    this.next = 0;
    this.wind = .6;
    this.wildlife = 2;
    this._visibility = () => {
      if (document.hidden) this.ctx.suspend().catch(() => {});
      else this.ctx.resume().catch(() => {});
      this._sync();
    };
  }

  // Call directly in the pointer or keyboard gesture, including after an iOS interruption.
  unlock() {
    if (typeof window === 'undefined' || document.hidden) return;
    const Audio = window.AudioContext || window.webkitAudioContext;
    if (!Audio) return;
    const first = !this.ctx;
    if (first) {
      try { this.ctx = new Audio(); } catch { return; }
      const ctx = this.ctx;
      this.master = ctx.createGain();
      this.master.gain.value = this.volume;
      this.master.connect(ctx.destination);
      this.score = ctx.createGain();
      this.score.gain.value = this.music ? 1 : 0;
      this.score.connect(this.master);
      const echo = ctx.createDelay(.2), send = ctx.createGain();
      echo.delayTime.value = .147;
      send.gain.value = .105;
      this.score.connect(echo);
      echo.connect(send);
      send.connect(this.master);
      ctx.onstatechange = () => this._sync();
      document.addEventListener('visibilitychange', this._visibility);
    }
    const ctx = this.ctx;
    if (first || ctx.state !== 'running') {
      ctx.resume().catch(() => {});
      const silent = ctx.createBufferSource();
      silent.buffer = ctx.createBuffer(1, 1, ctx.sampleRate);
      silent.connect(ctx.destination);
      silent.start();
      this._sync();
    }
  }

  setVolume(v) {
    this.volume = clamp(v);
    if (!this.ctx) return;
    this.master.gain.setTargetAtTime(this.volume, this.ctx.currentTime, .016);
    this._sync();
  }

  setMusic(on) {
    this.music = !!on;
    if (this.ctx) this.score.gain.setTargetAtTime(this.music ? 1 : 0, this.ctx.currentTime, .065);
  }

  setNight(v) { this.night = clamp(v); }

  _sync() {
    const run = this.ctx?.state === 'running' && !document.hidden && this.volume > 0;
    if (run && !this.timer) {
      this.timer = setInterval(() => this._schedule(), 150);
      this._schedule();
    } else if (!run && this.timer) {
      clearInterval(this.timer);
      this.timer = null;
    }
  }

  _voice(name, key, level, time, bus = this.master, pan = 0) {
    const ctx = this.ctx;
    if (!this.samples.has(name)) this.samples.set(name, instrument(ctx, name));
    const { root, buffer } = this.samples.get(name);
    const source = ctx.createBufferSource(), gain = ctx.createGain();
    source.buffer = buffer;
    source.playbackRate.value = 2 ** ((key - root) / 12);
    gain.gain.value = level;
    source.connect(gain);
    const stereo = pan && ctx.createStereoPanner ? ctx.createStereoPanner() : null;
    if (stereo) {
      stereo.pan.value = pan;
      gain.connect(stereo);
      stereo.connect(bus);
    } else gain.connect(bus);
    source.onended = () => {
      source.disconnect();
      gain.disconnect();
      stereo?.disconnect();
    };
    source.start(time);
  }

  play(id) {
    if (!this.ctx || !this.volume || document.hidden || !Array.isArray(CUES[id])) return;
    const t = this.ctx.currentTime;
    const cooldown = id === 'step' ? .19 : id === 'click' ? .03 : .08;
    if (t - (this.last.get(id) ?? -1) < cooldown) return;
    this.last.set(id, t);
    const detune = (random() - .5) * (id === 'step' ? 4 : .5);
    for (const [name, key, level, delay = 0] of CUES[id]) {
      this._voice(name, key + detune, level, t + delay / 1000);
    }
  }

  _schedule() {
    const now = this.ctx.currentTime, night = this.night;
    if (now >= this.wind) {
      this._voice('breeze', 58 + random()*4, .085 - night*.03, now, this.master, random() - .5);
      this.wind = now + 4 + random()*3;
    }
    if (now >= this.wildlife) {
      const dark = random() < night, pan = (random() - .5)*1.35;
      const key = 57 + random()*5;
      if (dark) {
        this._voice('cricket', key, .013, now, this.master, pan);
        this._voice('cricket', key, .009, now + .62, this.master, pan);
      } else {
        this._voice('bird', key, .021, now, this.master, pan);
        this._voice('bird', key + 3, .017, now + .205, this.master, pan);
      }
      this.wildlife = now + (dark ? 3 : 7) + random()*8;
    }
    if (!this.music) return;
    // Keep beat timing on the audio clock. Skip lost time after a long stall.
    if (this.next < now) this.next = now + .05;
    while (this.next < now + .36) {
      const pulse = this.pulse % 6, bar = Math.floor(this.pulse / 6);
      const notes = BARS[bar % BARS.length];
      const time = this.next;
      if (pulse === 0) this._voice('bass', notes[0], .118, time, this.score);
      if (pulse === 2 || pulse === 4) {
        this._voice('pluck', notes[pulse / 2], .075, time, this.score, -.29);
      }
      const lead = pulse === 0 ? notes[3] : pulse === 3 ? notes[4] : pulse === 5 ? notes[5] : 0;
      if (lead) {
        const held = pulse === 0 && (bar % 4 === 1 || bar % 4 === 3);
        const voice = held && (bar >= BARS.length || night > .45) ? 'flute' : 'pluck';
        this._voice(voice, lead, (.12 - night*.032) * (pulse === 5 ? .76 : 1), time, this.score, .19);
        if (pulse === 0 && bar % 4 === 0) this._voice('bell', lead + 12, .036, time, this.score, .37);
      }
      this.next += .348 + .052 * night;
      this.pulse = (this.pulse + 1) % (12 * BARS.length);
    }
  }

  dispose() {
    if (!this.ctx) return;
    document.removeEventListener('visibilitychange', this._visibility);
    clearInterval(this.timer);
    this.ctx.onstatechange = null;
    this.ctx.close().catch(() => {});
    this.timer = this.ctx = this.master = this.score = null;
    this.samples.clear();
    this.last.clear();
    this.next = this.pulse = 0;
    this.wind = .6;
    this.wildlife = 2;
  }
}
