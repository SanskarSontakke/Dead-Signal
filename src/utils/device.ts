import { Capacitor } from '@capacitor/core';
import { InputMode } from '../types/game';

export function isNativeApp(): boolean {
  try {
    return Capacitor.isNativePlatform();
  } catch {
    return false;
  }
}

export function isTouchPrimary(): boolean {
  if (isNativeApp()) return true;
  if (typeof window === 'undefined') return false;
  const coarse = window.matchMedia?.('(pointer: coarse)').matches ?? false;
  const narrowLandscape = window.innerHeight <= 520 && window.innerWidth <= 1024;
  return coarse || narrowLandscape || navigator.maxTouchPoints > 0;
}

export function resolveTouchMode(inputMode: InputMode): boolean {
  if (inputMode === 'touch') return true;
  if (inputMode === 'kbm') return false;
  return isTouchPrimary();
}

export function isStandaloneDisplay(): boolean {
  if (isNativeApp()) return true;
  if (typeof window === 'undefined') return false;
  return (
    window.matchMedia?.('(display-mode: fullscreen)').matches ||
    window.matchMedia?.('(display-mode: standalone)').matches ||
    (window.navigator as unknown as { standalone?: boolean }).standalone === true
  );
}
