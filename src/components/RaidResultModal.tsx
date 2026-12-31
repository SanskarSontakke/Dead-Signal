import React from 'react';
import { CheckCircle2, Coins, Cpu, ShieldAlert, Skull } from 'lucide-react';
import { useGameStore } from '../store/gameStore';

export const RaidResultModal: React.FC = () => {
  const result = useGameStore((s) => s.raidResult);
  const setScreen = useGameStore((s) => s.setScreen);
  const setActiveModal = useGameStore((s) => s.setActiveModal);

  if (!result) return null;

  return (
    <div
      style={{
        position: 'fixed',
        inset: 0,
        zIndex: 60,
        background: 'radial-gradient(circle at center, rgba(16, 24, 30, 0.94), rgba(5, 8, 12, 0.98))',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        padding: 20,
      }}
    >
      <div className="panel-glass" style={{ width: 'min(620px, 94vw)', padding: 24, borderColor: result.extracted ? '#34d399' : '#ef4444' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginBottom: 16 }}>
          {result.extracted ? (
            <CheckCircle2 size={32} className="emerald" />
          ) : (
            <Skull size={32} className="crimson" />
          )}
          <div>
            <h1 className="display" style={{ fontSize: '1.6rem', letterSpacing: '0.1em' }}>
              {result.mode === 'training'
                ? 'TRAINING COMPLETE'
                : result.extracted
                  ? 'EXTRACTION CONFIRMED'
                  : 'SIGNAL LOST — KIA'}
            </h1>
            <div className="mono muted" style={{ fontSize: '0.74rem' }}>
              {result.extractType.toUpperCase()} · {result.durationSec}s · {result.kills} KILLS ({result.headshots} CRIT)
            </div>
          </div>
        </div>

        <div className="grid-2" style={{ marginBottom: 16 }}>
          <div className="card">
            <div className="muted" style={{ fontSize: '0.7rem' }}>CREDITS EARNED</div>
            <div className="display amber" style={{ fontSize: '1.3rem', display: 'flex', alignItems: 'center', gap: 6 }}>
              <Coins size={18} /> +{result.creditsEarned}
            </div>
          </div>
          <div className="card">
            <div className="muted" style={{ fontSize: '0.7rem' }}>RESEARCH CORES</div>
            <div className="display cyan" style={{ fontSize: '1.3rem', display: 'flex', alignItems: 'center', gap: 6 }}>
              <Cpu size={18} /> +{result.coresEarned}
            </div>
          </div>
        </div>

        {!result.extracted && (
          <div className="card" style={{ marginBottom: 16, borderColor: 'rgba(212, 154, 42, 0.45)' }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 8, fontSize: '0.82rem' }}>
              <ShieldAlert size={16} className="amber" />
              <span>
                Lock Box items ({result.lockBoxItems.length}) survived 100%. Recovery Drone ({Math.round(result.recoveryChance * 100)}% roll) saved{' '}
                <strong>{result.recoveredItems.length}</strong> item(s) to your Mail Inbox.
              </span>
            </div>
          </div>
        )}

        <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end' }}>
          {result.recoveredItems.length > 0 && (
            <button
              className="btn-secondary"
              onClick={() => {
                setScreen('lobby');
                setActiveModal('mail');
              }}
            >
              OPEN MAIL INBOX
            </button>
          )}
          <button className="btn-primary" onClick={() => setScreen('lobby')}>
            RETURN TO LOBBY
          </button>
        </div>
      </div>
    </div>
  );
};
