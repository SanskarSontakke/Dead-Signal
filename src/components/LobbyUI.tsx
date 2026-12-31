import React, { useEffect, useRef } from 'react';
import {
  Backpack,
  Coins,
  Cpu,
  Crosshair,
  Crown,
  FileText,
  Mail,
  MessageSquare,
  Radio,
  Settings,
  Shield,
  ShoppingBag,
  Sliders,
  Sparkles,
  UserPlus,
  Users,
  Wrench,
} from 'lucide-react';
import { audio } from '../audio/audioEngine';
import { CHARACTERS, WEAPONS } from '../data/catalog';
import { LobbySceneController } from '../engine/lobbyScene';
import { useGameStore } from '../store/gameStore';

export const LobbyUI: React.FC = () => {
  const mountRef = useRef<HTMLDivElement>(null);
  const sceneRef = useRef<LobbySceneController | null>(null);

  const save = useGameStore((s) => s.save);
  const squad = useGameStore((s) => s.squad);
  const mode = useGameStore((s) => s.mode);
  const difficulty = useGameStore((s) => s.difficulty);
  const preferredPerspective = useGameStore((s) => s.preferredPerspective);
  const roomCode = useGameStore((s) => s.roomCode);
  const quickChatLog = useGameStore((s) => s.quickChatLog);

  const setMode = useGameStore((s) => s.setMode);
  const setDifficulty = useGameStore((s) => s.setDifficulty);
  const setPreferredPerspective = useGameStore((s) => s.setPreferredPerspective);
  const setActiveModal = useGameStore((s) => s.setActiveModal);
  const setScreen = useGameStore((s) => s.setScreen);
  const triggerEmote = useGameStore((s) => s.triggerEmote);
  const sendQuickChat = useGameStore((s) => s.sendQuickChat);
  const addSimTeammate = useGameStore((s) => s.addSimTeammate);

  const unreadMail = save.mail.filter((m) => !m.read).length;
  const activeChar = CHARACTERS[save.selectedCharacter];
  const activePrimary = WEAPONS[save.selectedPrimary];

  useEffect(() => {
    if (!mountRef.current) return;
    const ctrl = new LobbySceneController(mountRef.current);
    sceneRef.current = ctrl;
    ctrl.syncSquad(squad, save.hasSuppressor, save.hasOptic);
    return () => {
      ctrl.dispose();
      sceneRef.current = null;
    };
  }, []);

  useEffect(() => {
    sceneRef.current?.syncSquad(squad, save.hasSuppressor, save.hasOptic);
  }, [squad, save.hasSuppressor, save.hasOptic]);

  const handleStart = () => {
    audio.unlock();
    audio.playSkillActivate();
    setScreen('playing');
  };

  return (
    <>
      <div ref={mountRef} className="canvas-layer" aria-label="3D Squad Lobby Stage" />
      <div className="vignette-overlay" />

      <div className="lobby-hud">
        {/* TOP ROW: Squad & Room (Left) + Profile, Currencies & Mail (Right) */}
        <header className="lobby-top">
          <div className="squad-bar panel-glass" style={{ padding: '10px 12px' }}>
            <div className="brand-row">
              <h1 className="brand-title">DEAD SIGNAL</h1>
              <span className="brand-sub">VERTICAL SLICE v1.0</span>
            </div>

            <div className="squad-slots">
              {squad.map((m) => (
                <div key={m.id} className="squad-slot" title={`${m.name} — ${CHARACTERS[m.characterId].name}`}>
                  <span className="squad-dot" style={{ background: m.accentColor }} />
                  {m.isHost && <Crown size={11} className="amber" />}
                  <span className="mono">{m.name}</span>
                  <span className="muted" style={{ fontSize: '0.62rem' }}>
                    {CHARACTERS[m.characterId].name}
                  </span>
                </div>
              ))}
            </div>

            <div className="squad-actions">
              <button
                id="btn-room-manager"
                className="pill-btn"
                onClick={() => {
                  audio.unlock();
                  audio.playUiClick();
                  setActiveModal('room');
                }}
              >
                <Radio size={13} className="cyan" />
                {roomCode ? `ROOM ${roomCode}` : 'HOST / JOIN LAN'}
              </button>
              {squad.length < 6 && (
                <button
                  id="btn-add-bot"
                  className="pill-btn"
                  onClick={() => {
                    audio.unlock();
                    audio.playUiClick();
                    addSimTeammate();
                  }}
                >
                  <UserPlus size={13} />
                  + SQUAD ({squad.length}/6)
                </button>
              )}
            </div>
          </div>

          <div className="profile-bar panel-glass">
            <div style={{ textAlign: 'right', marginRight: 4 }}>
              <div className="display" style={{ fontSize: '0.82rem', fontWeight: 700 }}>
                LVL {save.level} · {activeChar.name.toUpperCase()}
              </div>
              <div className="mono muted" style={{ fontSize: '0.66rem' }}>
                {activePrimary.shortName} · T{save.armorTier} ARMOR
              </div>
            </div>
            <div className="currency-chip" title="Signal Credits">
              <Coins size={13} className="amber" />
              <span>{save.credits.toLocaleString()}</span>
            </div>
            <div className="currency-chip" title="Research Cores">
              <Cpu size={13} className="cyan" />
              <span>{save.researchCores}</span>
            </div>
            <button
              id="btn-mail-inbox"
              className="mail-btn"
              aria-label="Mail Inbox"
              onClick={() => {
                audio.unlock();
                audio.playUiClick();
                setActiveModal('mail');
              }}
            >
              <Mail size={16} />
              {unreadMail > 0 && <span className="unread-dot" />}
            </button>
          </div>
        </header>

        {/* MIDDLE RAILS */}
        <div className="lobby-mid">
          {/* Left Rail: Mode & Match Config */}
          <aside className="left-rail panel-glass">
            <div className="rail-heading">Deployment Mode</div>
            <button
              id="mode-story"
              className={`mode-btn ${mode === 'story' ? 'active' : ''}`}
              onClick={() => {
                audio.playUiClick();
                setMode('story');
              }}
            >
              <div className="mode-btn-title">Story Operation</div>
              <div className="mode-btn-sub">Ch.1 · Sector 04 Holdout</div>
            </button>
            <button
              id="mode-scavenge"
              className={`mode-btn ${mode === 'scavenge' ? 'active' : ''}`}
              onClick={() => {
                audio.playUiClick();
                setMode('scavenge');
              }}
            >
              <div className="mode-btn-title">Free Scavenge</div>
              <div className="mode-btn-sub">Sector 04 Sandbox · Early Exit</div>
            </button>
            <button
              id="mode-training"
              className={`mode-btn ${mode === 'training' ? 'active' : ''}`}
              onClick={() => {
                audio.playUiClick();
                setMode('training');
              }}
            >
              <div className="mode-btn-title">Training Ground</div>
              <div className="mode-btn-sub">Targets, Sound Rings & Gear</div>
            </button>

            <div className="rail-heading" style={{ marginTop: 6 }}>Perspective</div>
            <div className="seg-row">
              <button
                id="pref-tpp"
                className={`seg-btn ${preferredPerspective === 'TPP' ? 'active' : ''}`}
                onClick={() => setPreferredPerspective('TPP')}
              >
                TPP
              </button>
              <button
                id="pref-fpp"
                className={`seg-btn ${preferredPerspective === 'FPP' ? 'active' : ''}`}
                onClick={() => setPreferredPerspective('FPP')}
              >
                FPP
              </button>
            </div>

            <div className="rail-heading" style={{ marginTop: 6 }}>Difficulty</div>
            <div className="seg-row">
              <button
                id="diff-standard"
                className={`seg-btn ${difficulty === 'standard' ? 'active-amber' : ''}`}
                onClick={() => setDifficulty('standard')}
              >
                STANDARD
              </button>
              <button
                id="diff-hardcore"
                className={`seg-btn ${difficulty === 'hardcore' ? 'active-amber' : ''}`}
                onClick={() => setDifficulty('hardcore')}
              >
                HARDCORE
              </button>
            </div>
          </aside>

          {/* Right Rail: Prep & Progression Tabs */}
          <nav className="right-rail" aria-label="Prep and progression">
            <button id="nav-loadout" className="nav-rail-btn" onClick={() => setActiveModal('loadout')}>
              <span className="nav-rail-left"><Backpack size={15} className="amber" /> Loadout &amp; Stash</span>
              <span className="mono muted" style={{ fontSize: '0.68rem' }}>{save.stash.length}</span>
            </button>
            <button id="nav-market" className="nav-rail-btn" onClick={() => setActiveModal('market')}>
              <span className="nav-rail-left"><ShoppingBag size={15} className="emerald" /> Black Market</span>
            </button>
            <button id="nav-workshop" className="nav-rail-btn" onClick={() => setActiveModal('workshop')}>
              <span className="nav-rail-left"><Wrench size={15} className="cyan" /> Workshop</span>
            </button>
            <button id="nav-characters" className="nav-rail-btn" onClick={() => setActiveModal('characters')}>
              <span className="nav-rail-left"><Users size={15} /> Operators</span>
              <span className="mono muted" style={{ fontSize: '0.68rem' }}>{save.unlockedCharacters.length}/6</span>
            </button>
            <button id="nav-command" className="nav-rail-btn" onClick={() => setActiveModal('command')}>
              <span className="nav-rail-left"><FileText size={15} className="amber" /> Command Post</span>
              <span className="mono muted" style={{ fontSize: '0.68rem' }}>{save.extractedLogs.length}/4</span>
            </button>
          </nav>
        </div>

        {/* BOTTOM ROW: START + Quick Chat (Left), Emotes & Settings (Right) */}
        <footer className="lobby-bottom">
          <div className="start-cluster">
            <button id="btn-start-match" className="start-btn" onClick={handleStart}>
              <span style={{ display: 'inline-flex', alignItems: 'center', gap: 10 }}>
                <Crosshair size={20} />
                {mode === 'training' ? 'ENTER TRAINING' : 'START MATCH'}
              </span>
            </button>

            <div className="quick-chat-strip panel-glass">
              <MessageSquare size={13} className="cyan" />
              <span className="mono">
                {quickChatLog[quickChatLog.length - 1]?.sender}: {quickChatLog[quickChatLog.length - 1]?.text}
              </span>
              <button
                className="pill-btn"
                style={{ padding: '2px 7px', fontSize: '0.65rem' }}
                onClick={() => sendQuickChat('Check Lock Box before deploy!')}
              >
                Ping
              </button>
            </div>
          </div>

          <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'flex-end', gap: 8 }}>
            <div className="emote-bar">
              <button className="pill-btn" onClick={() => triggerEmote('wave')}>
                <Sparkles size={12} className="amber" /> Wave
              </button>
              <button className="pill-btn" onClick={() => triggerEmote('salute')}>
                <Shield size={12} className="cyan" /> Salute
              </button>
              <button className="pill-btn" onClick={() => triggerEmote('ready')}>
                Ready Check
              </button>
            </div>

            <div style={{ display: 'flex', gap: 8 }}>
              <button id="btn-hud-editor" className="pill-btn" onClick={() => setActiveModal('hud_editor')}>
                <Sliders size={14} className="amber" />
                TOUCH LAYOUT
              </button>
              <button id="btn-settings" className="pill-btn" onClick={() => setActiveModal('settings')}>
                <Settings size={14} />
                SETTINGS
              </button>
            </div>
          </div>
        </footer>
      </div>
    </>
  );
};
