class AudioEngine {
  private ctx: AudioContext | null = null;
  private masterGain: GainNode | null = null;
  private volume = 0.65;
  private unlocked = false;

  public unlock() {
    if (this.unlocked && this.ctx) {
      if (this.ctx.state === 'suspended') {
        void this.ctx.resume();
      }
      return;
    }
    try {
      const AudioCtx = window.AudioContext || (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext;
      if (!AudioCtx) return;
      this.ctx = new AudioCtx();
      this.masterGain = this.ctx.createGain();
      this.masterGain.gain.value = this.volume;
      this.masterGain.connect(this.ctx.destination);
      this.unlocked = true;
    } catch {
      // Ignore audio errors in restricted environments
    }
  }

  public setVolume(v: number) {
    this.volume = Math.max(0, Math.min(1, v));
    if (this.masterGain && this.ctx) {
      this.masterGain.gain.setTargetAtTime(this.volume, this.ctx.currentTime, 0.03);
    }
  }

  private getReady(): { ctx: AudioContext; out: GainNode } | null {
    if (!this.ctx || !this.masterGain || this.ctx.state === 'suspended') return null;
    return { ctx: this.ctx, out: this.masterGain };
  }

  private noiseBuffer(ctx: AudioContext, duration = 0.25): AudioBuffer {
    const length = Math.max(1, Math.floor(ctx.sampleRate * duration));
    const buffer = ctx.createBuffer(1, length, ctx.sampleRate);
    const data = buffer.getChannelData(0);
    for (let i = 0; i < length; i++) {
      data[i] = Math.random() * 2 - 1;
    }
    return buffer;
  }

  public playUiClick() {
    const ready = this.getReady();
    if (!ready) return;
    const { ctx, out } = ready;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = 'triangle';
    osc.frequency.setValueAtTime(640, ctx.currentTime);
    osc.frequency.exponentialRampToValueAtTime(320, ctx.currentTime + 0.05);
    g.gain.setValueAtTime(0.08, ctx.currentTime);
    g.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + 0.06);
    osc.connect(g);
    g.connect(out);
    osc.start();
    osc.stop(ctx.currentTime + 0.06);
  }

  public playGunshot(suppressed: boolean, category: 'Sidearm' | 'SMG' | 'Rifle' | 'Shotgun' | 'Marksman') {
    const ready = this.getReady();
    if (!ready) return;
    const { ctx, out } = ready;
    const t = ctx.currentTime;

    const src = ctx.createBufferSource();
    src.buffer = this.noiseBuffer(ctx, suppressed ? 0.11 : 0.28);
    const filter = ctx.createBiquadFilter();
    filter.type = suppressed ? 'bandpass' : 'lowpass';
    filter.frequency.setValueAtTime(suppressed ? 1800 : category === 'Shotgun' ? 950 : 2400, t);
    filter.Q.value = suppressed ? 2.2 : 0.8;

    const g = ctx.createGain();
    const peak = suppressed ? 0.18 : category === 'Shotgun' || category === 'Marksman' ? 0.55 : 0.36;
    g.gain.setValueAtTime(peak, t);
    g.gain.exponentialRampToValueAtTime(0.001, t + (suppressed ? 0.09 : category === 'Shotgun' ? 0.26 : 0.18));

    src.connect(filter);
    filter.connect(g);
    g.connect(out);
    src.start(t);

    // Punchy low thump
    const osc = ctx.createOscillator();
    const og = ctx.createGain();
    osc.type = 'sine';
    const baseFreq = category === 'Shotgun' ? 130 : category === 'Marksman' ? 160 : 190;
    osc.frequency.setValueAtTime(suppressed ? 240 : baseFreq, t);
    osc.frequency.exponentialRampToValueAtTime(42, t + 0.09);
    og.gain.setValueAtTime(suppressed ? 0.12 : 0.32, t);
    og.gain.exponentialRampToValueAtTime(0.001, t + 0.1);
    osc.connect(og);
    og.connect(out);
    osc.start(t);
    osc.stop(t + 0.11);
  }

  public playFootstep(surface: 'concrete' | 'puddle', loudness: number) {
    const ready = this.getReady();
    if (!ready) return;
    const { ctx, out } = ready;
    const t = ctx.currentTime;
    const src = ctx.createBufferSource();
    src.buffer = this.noiseBuffer(ctx, surface === 'puddle' ? 0.16 : 0.09);
    const filter = ctx.createBiquadFilter();
    filter.type = surface === 'puddle' ? 'bandpass' : 'lowpass';
    filter.frequency.setValueAtTime(surface === 'puddle' ? 1600 : 420, t);
    filter.Q.value = surface === 'puddle' ? 1.5 : 0.7;

    const g = ctx.createGain();
    const peak = Math.min(0.24, 0.04 + loudness * 0.14);
    g.gain.setValueAtTime(peak, t);
    g.gain.exponentialRampToValueAtTime(0.001, t + (surface === 'puddle' ? 0.15 : 0.08));
    src.connect(filter);
    filter.connect(g);
    g.connect(out);
    src.start(t);
  }

  public playHitMarker(weak: boolean, kill: boolean) {
    const ready = this.getReady();
    if (!ready) return;
    const { ctx, out } = ready;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = weak ? 'square' : 'triangle';
    osc.frequency.setValueAtTime(kill ? 880 : weak ? 1240 : 520, t);
    osc.frequency.exponentialRampToValueAtTime(kill ? 420 : weak ? 740 : 280, t + (kill ? 0.14 : 0.06));
    g.gain.setValueAtTime(weak ? 0.12 : 0.08, t);
    g.gain.exponentialRampToValueAtTime(0.001, t + (kill ? 0.15 : 0.07));
    osc.connect(g);
    g.connect(out);
    osc.start(t);
    osc.stop(t + 0.16);
  }

  public playDroneLockChime() {
    const ready = this.getReady();
    if (!ready) return;
    const { ctx, out } = ready;
    const t = ctx.currentTime;
    for (let i = 0; i < 2; i++) {
      const osc = ctx.createOscillator();
      const g = ctx.createGain();
      osc.type = 'sawtooth';
      osc.frequency.setValueAtTime(980 + i * 260, t + i * 0.09);
      g.gain.setValueAtTime(0.07, t + i * 0.09);
      g.gain.exponentialRampToValueAtTime(0.001, t + i * 0.09 + 0.08);
      osc.connect(g);
      g.connect(out);
      osc.start(t + i * 0.09);
      osc.stop(t + i * 0.09 + 0.09);
    }
  }

  public playStalkerAlert() {
    const ready = this.getReady();
    if (!ready) return;
    const { ctx, out } = ready;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = 'sawtooth';
    osc.frequency.setValueAtTime(210, t);
    osc.frequency.exponentialRampToValueAtTime(68, t + 0.35);
    g.gain.setValueAtTime(0.14, t);
    g.gain.exponentialRampToValueAtTime(0.001, t + 0.38);
    osc.connect(g);
    g.connect(out);
    osc.start(t);
    osc.stop(t + 0.4);
  }

  public playEmpZap() {
    const ready = this.getReady();
    if (!ready) return;
    const { ctx, out } = ready;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = 'sawtooth';
    osc.frequency.setValueAtTime(1400, t);
    osc.frequency.exponentialRampToValueAtTime(110, t + 0.45);
    g.gain.setValueAtTime(0.2, t);
    g.gain.exponentialRampToValueAtTime(0.001, t + 0.48);
    osc.connect(g);
    g.connect(out);
    osc.start(t);
    osc.stop(t + 0.5);
  }

  public playExplosion() {
    const ready = this.getReady();
    if (!ready) return;
    const { ctx, out } = ready;
    const t = ctx.currentTime;
    const src = ctx.createBufferSource();
    src.buffer = this.noiseBuffer(ctx, 0.7);
    const filter = ctx.createBiquadFilter();
    filter.type = 'lowpass';
    filter.frequency.setValueAtTime(520, t);
    filter.frequency.exponentialRampToValueAtTime(80, t + 0.65);
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.55, t);
    g.gain.exponentialRampToValueAtTime(0.001, t + 0.68);
    src.connect(filter);
    filter.connect(g);
    g.connect(out);
    src.start(t);
  }

  public playAlarmBeep() {
    const ready = this.getReady();
    if (!ready) return;
    const { ctx, out } = ready;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = 'square';
    osc.frequency.setValueAtTime(520, t);
    osc.frequency.setValueAtTime(410, t + 0.18);
    g.gain.setValueAtTime(0.09, t);
    g.gain.exponentialRampToValueAtTime(0.001, t + 0.36);
    osc.connect(g);
    g.connect(out);
    osc.start(t);
    osc.stop(t + 0.38);
  }

  public playReload() {
    const ready = this.getReady();
    if (!ready) return;
    const { ctx, out } = ready;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = 'triangle';
    osc.frequency.setValueAtTime(360, t);
    osc.frequency.setValueAtTime(540, t + 0.12);
    g.gain.setValueAtTime(0.09, t);
    g.gain.exponentialRampToValueAtTime(0.001, t + 0.22);
    osc.connect(g);
    g.connect(out);
    osc.start(t);
    osc.stop(t + 0.24);
  }

  public playLootPickup() {
    const ready = this.getReady();
    if (!ready) return;
    const { ctx, out } = ready;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = 'sine';
    osc.frequency.setValueAtTime(520, t);
    osc.frequency.exponentialRampToValueAtTime(880, t + 0.14);
    g.gain.setValueAtTime(0.12, t);
    g.gain.exponentialRampToValueAtTime(0.001, t + 0.18);
    osc.connect(g);
    g.connect(out);
    osc.start(t);
    osc.stop(t + 0.2);
  }

  public playFlashlightToggle(on: boolean) {
    const ready = this.getReady();
    if (!ready) return;
    const { ctx, out } = ready;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = 'square';
    osc.frequency.setValueAtTime(on ? 880 : 520, t);
    g.gain.setValueAtTime(0.06, t);
    g.gain.exponentialRampToValueAtTime(0.001, t + 0.04);
    osc.connect(g);
    g.connect(out);
    osc.start(t);
    osc.stop(t + 0.05);
  }

  public playSkillActivate() {
    const ready = this.getReady();
    if (!ready) return;
    const { ctx, out } = ready;
    const t = ctx.currentTime;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = 'sine';
    osc.frequency.setValueAtTime(340, t);
    osc.frequency.exponentialRampToValueAtTime(920, t + 0.25);
    g.gain.setValueAtTime(0.12, t);
    g.gain.exponentialRampToValueAtTime(0.001, t + 0.3);
    osc.connect(g);
    g.connect(out);
    osc.start(t);
    osc.stop(t + 0.32);
  }
}

export const audio = new AudioEngine();
