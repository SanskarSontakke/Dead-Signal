import React, { useEffect } from 'react';
import { audio } from './audio/audioEngine';
import { LobbyModals } from './components/LobbyModals';
import { LobbyUI } from './components/LobbyUI';
import { MatchHUD } from './components/MatchHUD';
import { RaidResultModal } from './components/RaidResultModal';
import { TouchHudEditor } from './components/TouchHudEditor';
import { useGameStore } from './store/gameStore';

export const App: React.FC = () => {
  const init = useGameStore((s) => s.init);
  const screen = useGameStore((s) => s.screen);
  const activeToast = useGameStore((s) => s.activeToast);
  const masterVolume = useGameStore((s) => s.save.settings.masterVolume);

  useEffect(() => {
    void init();
  }, [init]);

  useEffect(() => {
    audio.setVolume(masterVolume);
  }, [masterVolume]);

  return (
    <main className="app-root">
      {screen === 'lobby' && (
        <>
          <LobbyUI />
          <LobbyModals />
          <TouchHudEditor />
        </>
      )}
      {screen === 'playing' && <MatchHUD />}
      {screen === 'result' && <RaidResultModal />}
      {activeToast && <div className="toast-banner" role="status">{activeToast}</div>}
    </main>
  );
};

export default App;
