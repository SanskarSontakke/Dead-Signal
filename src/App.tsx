import React, { useEffect, useState } from 'react';
import { App as CapApp } from '@capacitor/app';
import { ScreenOrientation } from '@capacitor/screen-orientation';
import { StatusBar } from '@capacitor/status-bar';
import { Maximize2, RotateCw } from 'lucide-react';
import { audio } from './audio/audioEngine';
import { LobbyModals } from './components/LobbyModals';
import { LobbyUI } from './components/LobbyUI';
import { MatchHUD } from './components/MatchHUD';
import { RaidResultModal } from './components/RaidResultModal';
import { TouchHudEditor } from './components/TouchHudEditor';
import { useGameStore } from './store/gameStore';
import { isNativeApp, isStandaloneDisplay, isTouchPrimary } from './utils/device';

export const App: React.FC = () => {
  const init = useGameStore((s) => s.init);
  const screen = useGameStore((s) => s.screen);
  const activeToast = useGameStore((s) => s.activeToast);
  const masterVolume = useGameStore((s) => s.save.settings.masterVolume);

  const [isPortrait, setIsPortrait] = useState(
    () => typeof window !== 'undefined' && window.innerHeight > window.innerWidth + 20
  );
  const [showFullscreenPrompt, setShowFullscreenPrompt] = useState(false);

  useEffect(() => {
    void init();
  }, [init]);

  useEffect(() => {
    audio.setVolume(masterVolume);
  }, [masterVolume]);

  // Native Capacitor fullscreen, orientation lock & hardware back button
  useEffect(() => {
    if (!isNativeApp()) return;
    StatusBar.hide().catch(() => undefined);
    ScreenOrientation.lock({ orientation: 'landscape' }).catch(() => undefined);

    const handlePromise = CapApp.addListener('backButton', () => {
      const state = useGameStore.getState();
      if (state.activeModal) {
        state.setActiveModal(null);
      } else if (state.inventoryOpenInRaid) {
        state.setInventoryOpenInRaid(false);
      } else if (state.screen === 'playing') {
        state.setActiveModal('settings');
      } else if (state.screen === 'result') {
        state.setScreen('lobby');
      }
    });

    return () => {
      handlePromise.then((h) => h.remove()).catch(() => undefined);
    };
  }, []);

  // Browser portrait detection & fullscreen prompt
  useEffect(() => {
    const checkViewport = () => {
      setIsPortrait(window.innerHeight > window.innerWidth + 20);
      const isFs = Boolean(document.fullscreenElement);
      setShowFullscreenPrompt(isTouchPrimary() && !isStandaloneDisplay() && !isFs);
    };
    checkViewport();
    window.addEventListener('resize', checkViewport);
    document.addEventListener('fullscreenchange', checkViewport);
    return () => {
      window.removeEventListener('resize', checkViewport);
      document.removeEventListener('fullscreenchange', checkViewport);
    };
  }, []);

  const enterFullscreen = async () => {
    try {
      await document.documentElement.requestFullscreen?.();
      await (window.screen?.orientation as unknown as { lock?: (o: string) => Promise<void> })?.lock?.('landscape');
    } catch {
      // Ignore if blocked by browser policy
    } finally {
      setShowFullscreenPrompt(false);
    }
  };

  return (
    <main className="app-root">
      {screen === 'lobby' && (
        <>
          <LobbyUI />
          <LobbyModals />
          <TouchHudEditor />
        </>
      )}
      {screen === 'playing' && (
        <>
          <MatchHUD />
          <LobbyModals />
          <TouchHudEditor />
        </>
      )}
      {screen === 'result' && <RaidResultModal />}

      {/* Mobile Browser Fullscreen Prompt */}
      {showFullscreenPrompt && !isPortrait && (
        <button id="btn-enter-fullscreen" className="fullscreen-chip" onClick={enterFullscreen}>
          <Maximize2 size={12} /> Fullscreen
        </button>
      )}

      {/* Portrait Rotate Overlay (mobile browsers only) */}
      {isPortrait && isTouchPrimary() && (
        <div className="rotate-overlay" role="alert">
          <RotateCw size={40} className="amber" />
          <h2 className="display" style={{ fontSize: '1.25rem', letterSpacing: '0.08em' }}>
            ROTATE DEVICE TO LANDSCAPE
          </h2>
          <p className="muted" style={{ fontSize: '0.78rem', maxWidth: 260, textAlign: 'center' }}>
            Dead Signal is built for fullscreen landscape play.
          </p>
        </div>
      )}

      {activeToast && <div className="toast-banner" role="status">{activeToast}</div>}
    </main>
  );
};

export default App;
