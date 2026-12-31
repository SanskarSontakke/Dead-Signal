export interface GyroSample {
  yawDelta: number;
  pitchDelta: number;
  rawAlpha: number;
  rawBeta: number;
  rawGamma: number;
  orientationAngle: number;
  source: 'motion' | 'orientation' | 'none';
}

export interface GyroSettings {
  gyroMode: 'off' | 'ads' | 'always';
  gyroHipSensitivity: number;
  gyroAdsSensitivity: number;
  gyroInvertX: boolean;
  gyroInvertY: boolean;
}

type GyroListener = (sample: GyroSample) => void;

const DEG_TO_RAD = Math.PI / 180;
const DEADZONE_DEG_S = 0.08;
const SMOOTHING = 0.35;

export function getScreenOrientationAngle(): number {
  if (typeof window === 'undefined') return 90;
  const angle = window.screen?.orientation?.angle;
  if (typeof angle === 'number') return ((angle % 360) + 360) % 360;
  const legacy = (window as unknown as { orientation?: number }).orientation;
  if (typeof legacy === 'number') return ((legacy % 360) + 360) % 360;
  return window.innerWidth >= window.innerHeight ? 90 : 0;
}

/**
 * Remaps device angular rates to natural camera yaw/pitch deltas for both
 * landscape-primary (90 deg) and landscape-secondary (270 deg / -90 deg).
 */
export function mapLandscapeRotation(
  alpha: number,
  beta: number,
  gamma: number,
  angle: number
): { yawRate: number; pitchRate: number } {
  const norm = ((angle % 360) + 360) % 360;
  if (norm === 270) {
    // Landscape secondary (phone rotated clockwise / USB left)
    return { yawRate: -alpha, pitchRate: -beta };
  }
  if (norm === 90) {
    // Landscape primary (phone rotated counter-clockwise / USB right)
    return { yawRate: alpha, pitchRate: beta };
  }
  // Portrait fallback
  return { yawRate: alpha, pitchRate: gamma };
}

class GyroscopeManager {
  private listening = false;
  private listeners = new Set<GyroListener>();
  private lastMotionTs = 0;
  private hasMotionData = false;
  private lastOrient: { alpha: number; beta: number; gamma: number } | null = null;
  private filtYaw = 0;
  private filtPitch = 0;
  private latestSample: GyroSample = {
    yawDelta: 0,
    pitchDelta: 0,
    rawAlpha: 0,
    rawBeta: 0,
    rawGamma: 0,
    orientationAngle: 90,
    source: 'none',
  };

  public isSupported(): boolean {
    if (typeof window === 'undefined') return false;
    return 'DeviceMotionEvent' in window || 'DeviceOrientationEvent' in window;
  }

  public requiresPermission(): boolean {
    if (typeof window === 'undefined') return false;
    const dm = window.DeviceMotionEvent as unknown as { requestPermission?: () => Promise<string> } | undefined;
    const doEvt = window.DeviceOrientationEvent as unknown as { requestPermission?: () => Promise<string> } | undefined;
    return typeof dm?.requestPermission === 'function' || typeof doEvt?.requestPermission === 'function';
  }

  public async requestPermission(): Promise<'granted' | 'denied' | 'unsupported'> {
    if (!this.isSupported()) return 'unsupported';
    try {
      const dm = window.DeviceMotionEvent as unknown as { requestPermission?: () => Promise<string> } | undefined;
      if (typeof dm?.requestPermission === 'function') {
        const res = await dm.requestPermission();
        if (res !== 'granted') return 'denied';
      }
      const doEvt = window.DeviceOrientationEvent as unknown as { requestPermission?: () => Promise<string> } | undefined;
      if (typeof doEvt?.requestPermission === 'function') {
        const res = await doEvt.requestPermission();
        if (res !== 'granted') return 'denied';
      }
      return 'granted';
    } catch {
      return 'denied';
    }
  }

  public calibrate() {
    this.lastOrient = null;
    this.filtYaw = 0;
    this.filtPitch = 0;
  }

  public getLatest(): GyroSample {
    return this.latestSample;
  }

  public subscribe(fn: GyroListener): () => void {
    this.listeners.add(fn);
    this.ensureListening();
    return () => {
      this.listeners.delete(fn);
      if (this.listeners.size === 0) this.stopListening();
    };
  }

  private ensureListening() {
    if (this.listening || typeof window === 'undefined') return;
    this.listening = true;
    this.lastMotionTs = performance.now();
    window.addEventListener('devicemotion', this.onDeviceMotion, { passive: true });
    window.addEventListener('deviceorientation', this.onDeviceOrientation, { passive: true });
  }

  private stopListening() {
    if (!this.listening || typeof window === 'undefined') return;
    this.listening = false;
    window.removeEventListener('devicemotion', this.onDeviceMotion);
    window.removeEventListener('deviceorientation', this.onDeviceOrientation);
    this.hasMotionData = false;
    this.lastOrient = null;
  }

  private emit(sample: GyroSample) {
    this.latestSample = sample;
    this.listeners.forEach((fn) => fn(sample));
  }

  private onDeviceMotion = (e: DeviceMotionEvent) => {
    const rr = e.rotationRate;
    if (!rr || (rr.alpha === null && rr.beta === null && rr.gamma === null)) return;

    this.hasMotionData = true;
    const now = performance.now();
    const dt = Math.min(0.05, Math.max(0.004, (now - this.lastMotionTs) / 1000));
    this.lastMotionTs = now;

    const alpha = rr.alpha ?? 0;
    const beta = rr.beta ?? 0;
    const gamma = rr.gamma ?? 0;
    const angle = getScreenOrientationAngle();
    const mapped = mapLandscapeRotation(alpha, beta, gamma, angle);

    const rawYaw = Math.abs(mapped.yawRate) < DEADZONE_DEG_S ? 0 : mapped.yawRate;
    const rawPitch = Math.abs(mapped.pitchRate) < DEADZONE_DEG_S ? 0 : mapped.pitchRate;

    this.filtYaw += (rawYaw - this.filtYaw) * SMOOTHING;
    this.filtPitch += (rawPitch - this.filtPitch) * SMOOTHING;

    this.emit({
      yawDelta: this.filtYaw * DEG_TO_RAD * dt,
      pitchDelta: this.filtPitch * DEG_TO_RAD * dt,
      rawAlpha: alpha,
      rawBeta: beta,
      rawGamma: gamma,
      orientationAngle: angle,
      source: 'motion',
    });
  };

  private onDeviceOrientation = (e: DeviceOrientationEvent) => {
    // Only use orientation delta fallback if DeviceMotion rotationRate is unavailable
    if (this.hasMotionData) return;
    if (e.alpha === null || e.beta === null || e.gamma === null) return;

    const angle = getScreenOrientationAngle();
    if (!this.lastOrient) {
      this.lastOrient = { alpha: e.alpha, beta: e.beta, gamma: e.gamma };
      return;
    }

    const wrapDelta = (cur: number, prev: number) => {
      let d = cur - prev;
      if (d > 180) d -= 360;
      if (d < -180) d += 360;
      return d;
    };

    const dAlpha = wrapDelta(e.alpha, this.lastOrient.alpha);
    const dBeta = wrapDelta(e.beta, this.lastOrient.beta);
    const dGamma = wrapDelta(e.gamma, this.lastOrient.gamma);
    this.lastOrient = { alpha: e.alpha, beta: e.beta, gamma: e.gamma };

    const mapped = mapLandscapeRotation(dAlpha, dBeta, dGamma, angle);
    const y = Math.abs(mapped.yawRate) < 0.05 ? 0 : mapped.yawRate;
    const p = Math.abs(mapped.pitchRate) < 0.05 ? 0 : mapped.pitchRate;

    this.filtYaw += (y - this.filtYaw) * SMOOTHING;
    this.filtPitch += (p - this.filtPitch) * SMOOTHING;

    this.emit({
      yawDelta: this.filtYaw * DEG_TO_RAD,
      pitchDelta: this.filtPitch * DEG_TO_RAD,
      rawAlpha: e.alpha,
      rawBeta: e.beta,
      rawGamma: e.gamma,
      orientationAngle: angle,
      source: 'orientation',
    });
  };
}

export const gyro = new GyroscopeManager();
