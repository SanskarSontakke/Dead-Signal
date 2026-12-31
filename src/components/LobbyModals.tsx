import React, { useEffect, useRef, useState } from 'react';
import { Lock, Radio, ShieldCheck, X } from 'lucide-react';
import {
  ARMORS,
  CHARACTER_LIST,
  COMMAND_POST_LOGS,
  THROWABLES,
  WEAPON_LIST,
  getLockBoxSlots,
  getRecoveryChance,
} from '../data/catalog';
import { exportSaveCode, importSaveCode } from '../db/persistence';
import { gyro, GyroSample } from '../engine/gyroscope';
import { useGameStore } from '../store/gameStore';
import { GyroMode, InputMode, ThrowableId } from '../types/game';

export const LobbyModals: React.FC = () => {
  const dialogRef = useRef<HTMLDialogElement>(null);
  const activeModal = useGameStore((s) => s.activeModal);
  const setActiveModal = useGameStore((s) => s.setActiveModal);
  const save = useGameStore((s) => s.save);
  const roomCode = useGameStore((s) => s.roomCode);
  const roomHostIp = useGameStore((s) => s.roomHostIp);
  const squad = useGameStore((s) => s.squad);

  const store = useGameStore();
  const [joinPin, setJoinPin] = useState('');
  const [saveCodeText, setSaveCodeText] = useState('');
  const [gyroSample, setGyroSample] = useState<GyroSample>(() => gyro.getLatest());

  useEffect(() => {
    if (activeModal !== 'settings') return;
    return gyro.subscribe((s) => setGyroSample(s));
  }, [activeModal]);

  const isDialogModal = activeModal !== null && activeModal !== 'hud_editor';

  useEffect(() => {
    const d = dialogRef.current;
    if (!d) return;
    if (isDialogModal) {
      if (!d.open) d.showModal();
    } else if (d.open) {
      d.close();
    }
  }, [isDialogModal]);

  useEffect(() => {
    const d = dialogRef.current;
    if (!d) return;
    const onClose = () => {
      d.returnValue = '';
      if (useGameStore.getState().activeModal !== 'hud_editor') {
        useGameStore.getState().setActiveModal(null);
      }
    };
    d.addEventListener('close', onClose);
    return () => d.removeEventListener('close', onClose);
  }, []);

  if (!isDialogModal) {
    return <dialog ref={dialogRef} className="tac-dialog" aria-labelledby="tac-modal-title" />;
  }

  const titleMap: Record<string, string> = {
    loadout: 'Loadout & Home Stash',
    market: 'Black Market Exchange',
    workshop: 'Workshop & Permanent Upgrades',
    characters: 'Operators & Tactical Roles',
    command: 'Command Post — Extracted Logs',
    mail: 'Mail Inbox — Recovery Returns',
    room: 'Local Squad Room (LAN / WebRTC)',
    settings: 'Settings & Save Transfer',
  };

  const maxLock = getLockBoxSlots(save.workshop.lockBoxLevel);
  const recChance = Math.round(getRecoveryChance(save.workshop.droneRank, save.selectedCharacter) * 100);
  const armorDef = ARMORS[save.armorTier];

  return (
    <dialog ref={dialogRef} className="tac-dialog" aria-labelledby="tac-modal-title">
      <div className="dialog-head">
        <h1 id="tac-modal-title" className="dialog-title">{titleMap[activeModal] || 'Panel'}</h1>
        <button className="btn-secondary" onClick={() => setActiveModal(null)} aria-label="Close modal">
          <X size={16} />
        </button>
      </div>

      <div className="dialog-body">
        {activeModal === 'loadout' && (
          <>
            <div className="grid-2">
              <div className="card">
                <div className="display amber" style={{ fontSize: '0.86rem' }}>PRIMARY WEAPONS</div>
                {WEAPON_LIST.map((w) => {
                  const selected = save.selectedPrimary === w.id;
                  return (
                    <div key={w.id} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.78rem' }}>
                      <div>
                        <strong>{w.name}</strong>
                        <div className="muted mono" style={{ fontSize: '0.66rem' }}>
                          DMG {w.damage} · MAG {w.magSize} · {w.category}
                        </div>
                      </div>
                      <button
                        className={selected ? 'btn-primary' : 'btn-secondary'}
                        onClick={() => store.equipPrimary(w.id)}
                      >
                        {selected ? 'EQUIPPED' : 'EQUIP'}
                      </button>
                    </div>
                  );
                })}
                <div style={{ display: 'flex', gap: 6, marginTop: 6, flexWrap: 'wrap' }}>
                  <button className={`seg-btn ${save.hasSuppressor ? 'active' : ''}`} onClick={() => store.toggleAttachment('suppressor')}>
                    Suppressor {save.hasSuppressor ? 'ON' : 'OFF'}
                  </button>
                  <button className={`seg-btn ${save.hasOptic ? 'active' : ''}`} onClick={() => store.toggleAttachment('optic')}>
                    Red-Dot {save.hasOptic ? 'ON' : 'OFF'}
                  </button>
                  <button className={`seg-btn ${save.hasExtMag ? 'active' : ''}`} onClick={() => store.toggleAttachment('extMag')}>
                    Ext Mag {save.hasExtMag ? 'ON' : 'OFF'}
                  </button>
                </div>
              </div>

              <div className="card selected">
                <div className="display amber" style={{ fontSize: '0.86rem', display: 'flex', alignItems: 'center', gap: 6 }}>
                  <Lock size={14} /> LOCK BOX ({save.lockBox.length}/{maxLock}) — SAFE 100%
                </div>
                {save.lockBox.length === 0 && <div className="muted" style={{ fontSize: '0.76rem' }}>No items stored.</div>}
                {save.lockBox.map((it) => (
                  <div key={it.uid} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.76rem' }}>
                    <span>{it.name}</span>
                    <button className="btn-secondary" style={{ padding: '3px 8px' }} onClick={() => store.moveItemToStash(it.uid)}>
                      → STASH
                    </button>
                  </div>
                ))}
                <div className="display" style={{ fontSize: '0.82rem', marginTop: 10 }}>
                  HOME STASH ({save.stash.length})
                </div>
                {save.stash.length === 0 && <div className="muted" style={{ fontSize: '0.76rem' }}>Stash empty.</div>}
                {save.stash.map((it) => (
                  <div key={it.uid} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.76rem', gap: 6 }}>
                    <span>{it.name} <span className="muted">({it.valueCredits} Cr)</span></span>
                    <div style={{ display: 'flex', gap: 4 }}>
                      <button className="btn-secondary" style={{ padding: '2px 6px', fontSize: '0.66rem' }} onClick={() => store.moveItemToLockBox(it.uid)}>
                        LOCK
                      </button>
                      <button className="btn-danger" style={{ padding: '2px 6px', fontSize: '0.66rem' }} onClick={() => store.sellStashItem(it.uid)}>
                        SELL
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            </div>
          </>
        )}

        {activeModal === 'market' && (
          <>
            <div className="card">
              <div className="display amber" style={{ fontSize: '0.86rem' }}>ARMOR TIERS</div>
              <div className="grid-2">
                {([1, 2, 3, 4] as const).map((tier) => {
                  const a = ARMORS[tier];
                  return (
                    <div key={tier} className={`card ${save.armorTier === tier ? 'selected' : ''}`}>
                      <div style={{ display: 'flex', justifyContent: 'space-between' }}>
                        <strong>{a.name}</strong>
                        <span className="mono cyan">{Math.round(a.mitigation * 100)}% MIT</span>
                      </div>
                      <div className="mono muted" style={{ fontSize: '0.68rem' }}>Durability {a.maxDurability}</div>
                      <button className="btn-primary" onClick={() => store.buyArmor(tier)}>
                        {save.armorTier === tier ? 'EQUIPPED' : `BUY · ${a.price} Cr`}
                      </button>
                    </div>
                  );
                })}
              </div>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginTop: 6 }}>
                <span className="mono" style={{ fontSize: '0.76rem' }}>
                  Current Armor Durability: {save.armorDurability}/{armorDef.maxDurability}
                </span>
                <button className="btn-secondary" onClick={() => store.repairArmor()}>REPAIR ARMOR</button>
              </div>
            </div>

            <div className="grid-3">
              {(Object.keys(THROWABLES) as ThrowableId[]).map((id) => {
                const t = THROWABLES[id];
                return (
                  <div key={id} className="card">
                    <strong>{t.name}</strong>
                    <div className="muted" style={{ fontSize: '0.72rem' }}>{t.description}</div>
                    <div className="mono" style={{ fontSize: '0.72rem' }}>Owned: {save.throwables[id] || 0}</div>
                    <button className="btn-primary" onClick={() => store.buyThrowable(id)}>
                      BUY · {t.price} Cr
                    </button>
                  </div>
                );
              })}
              <div className="card">
                <strong>Field Medkit</strong>
                <div className="muted" style={{ fontSize: '0.72rem' }}>Restores 55 HP during raids.</div>
                <div className="mono" style={{ fontSize: '0.72rem' }}>Owned: {save.medkits}</div>
                <button className="btn-primary" onClick={() => store.buyMedkit()}>BUY · 180 Cr</button>
              </div>
              <div className="card">
                <strong>Self-Injector (Solo)</strong>
                <div className="muted" style={{ fontSize: '0.72rem' }}>Single-use self-revive when downed (DBNO).</div>
                <div className="mono" style={{ fontSize: '0.72rem' }}>Owned: {save.selfInjector}</div>
                <button className="btn-primary" onClick={() => store.buySelfInjector()}>BUY · 450 Cr</button>
              </div>
            </div>
          </>
        )}

        {activeModal === 'workshop' && (
          <div className="grid-2">
            <div className="card">
              <div className="display amber">LOCK BOX EXPANSION</div>
              <div className="mono" style={{ fontSize: '0.78rem' }}>Level {save.workshop.lockBoxLevel}/3 ({maxLock} safe slots)</div>
              <div className="muted" style={{ fontSize: '0.74rem' }}>Expands protected grid from 2x2 → 2x3 → 3x3.</div>
              <button className="btn-primary" disabled={save.workshop.lockBoxLevel >= 3} onClick={() => store.upgradeWorkshop('lockBoxLevel')}>
                {save.workshop.lockBoxLevel >= 3 ? 'MAXED' : `UPGRADE (${save.workshop.lockBoxLevel === 1 ? 3 : 6} Cores)`}
              </button>
            </div>
            <div className="card">
              <div className="display cyan">RECOVERY DRONE NETWORK</div>
              <div className="mono" style={{ fontSize: '0.78rem' }}>Rank {save.workshop.droneRank}/4 ({recChance}% chance)</div>
              <div className="muted" style={{ fontSize: '0.74rem' }}>+10% recovery chance per rank (cap 75%).</div>
              <button className="btn-primary" disabled={save.workshop.droneRank >= 4} onClick={() => store.upgradeWorkshop('droneRank')}>
                {save.workshop.droneRank >= 4 ? 'MAXED' : `UPGRADE (${2 + save.workshop.droneRank * 2} Cores)`}
              </button>
            </div>
            <div className="card">
              <div className="display emerald">STAMINA &amp; CARRY WEIGHT</div>
              <div className="mono" style={{ fontSize: '0.78rem' }}>Rank {save.workshop.staminaRank}/4 (+{save.workshop.staminaRank * 10}% Max Stamina)</div>
              <div className="muted" style={{ fontSize: '0.74rem' }}>Reduces encumbrance sprint drain in raids.</div>
              <button className="btn-primary" disabled={save.workshop.staminaRank >= 4} onClick={() => store.upgradeWorkshop('staminaRank')}>
                {save.workshop.staminaRank >= 4 ? 'MAXED' : `UPGRADE (${2 + save.workshop.staminaRank} Cores)`}
              </button>
            </div>
            <div className="card">
              <div className="display">WEAPON BENCH</div>
              <div className="mono" style={{ fontSize: '0.78rem' }}>Rank {save.workshop.weaponBenchRank}/3</div>
              <div className="muted" style={{ fontSize: '0.74rem' }}>Unlocks suppressors, red-dot optics, and extended magazines.</div>
              <button className="btn-primary" disabled={save.workshop.weaponBenchRank >= 3} onClick={() => store.upgradeWorkshop('weaponBenchRank')}>
                {save.workshop.weaponBenchRank >= 3 ? 'MAXED' : `UPGRADE (${2 + save.workshop.weaponBenchRank * 2} Cores)`}
              </button>
            </div>
          </div>
        )}

        {activeModal === 'characters' && (
          <div className="grid-3">
            {CHARACTER_LIST.map((ch) => {
              const unlocked = save.unlockedCharacters.includes(ch.id);
              const selected = save.selectedCharacter === ch.id;
              return (
                <div key={ch.id} className={`card ${selected ? 'selected' : ''}`}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                    <strong className="display" style={{ color: ch.accentColor, fontSize: '1rem' }}>{ch.name}</strong>
                    <span className="mono muted" style={{ fontSize: '0.64rem' }}>{ch.roleTitle}</span>
                  </div>
                  <div style={{ fontSize: '0.73rem' }}>
                    <strong>Passive:</strong> {ch.passiveName} — <span className="muted">{ch.passiveDesc}</span>
                  </div>
                  <div style={{ fontSize: '0.73rem' }}>
                    <strong>Active ({ch.cooldownSec}s):</strong> {ch.activeName} — <span className="muted">{ch.activeDesc}</span>
                  </div>
                  {unlocked ? (
                    <button className={selected ? 'btn-primary' : 'btn-secondary'} onClick={() => store.selectCharacter(ch.id)}>
                      {selected ? 'SELECTED' : 'SELECT'}
                    </button>
                  ) : (
                    <button className="btn-primary" onClick={() => store.unlockCharacter(ch.id)}>
                      UNLOCK · {ch.unlockCostCores} CORES
                    </button>
                  )}
                </div>
              );
            })}
          </div>
        )}

        {activeModal === 'command' && (
          <div className="grid-2">
            {COMMAND_POST_LOGS.map((log) => {
              const found = save.extractedLogs.includes(log.id);
              return (
                <div key={log.id} className={`card ${found ? 'selected' : ''}`}>
                  <div style={{ display: 'flex', justifyContent: 'space-between' }}>
                    <span className="mono amber" style={{ fontSize: '0.7rem' }}>{log.code}</span>
                    <span className="mono muted" style={{ fontSize: '0.66rem' }}>{found ? 'DECRYPTED' : 'LOCKED'}</span>
                  </div>
                  <strong className="display">{log.title}</strong>
                  <div className="muted" style={{ fontSize: '0.7rem' }}>{log.zone}</div>
                  <p style={{ fontSize: '0.78rem', lineHeight: 1.45, color: found ? '#e2e8f0' : '#64748b' }}>
                    {found ? log.excerpt : 'Extract a crate in this zone to recover the terminal recording.'}
                  </p>
                </div>
              );
            })}
          </div>
        )}

        {activeModal === 'mail' && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
            {save.mail.length === 0 && <div className="muted">Inbox empty.</div>}
            {save.mail.map((m) => (
              <div key={m.id} className={`card ${!m.read ? 'selected' : ''}`}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <strong className="display">{m.title}</strong>
                  <span className="mono muted" style={{ fontSize: '0.68rem' }}>{m.sender}</span>
                </div>
                <p style={{ fontSize: '0.78rem', color: '#cbd5e1' }}>{m.body}</p>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <span className="mono amber" style={{ fontSize: '0.72rem' }}>
                    {m.credits ? `+${m.credits} Cr ` : ''}
                    {m.items.length > 0 ? `+${m.items.length} item(s)` : ''}
                  </span>
                  <button className="btn-primary" onClick={() => store.claimMail(m.id)}>CLAIM</button>
                </div>
              </div>
            ))}
          </div>
        )}

        {activeModal === 'room' && (
          <div className="grid-2">
            <div className="card selected">
              <div className="display cyan" style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                <Radio size={15} /> HOST LOCAL LAN ROOM
              </div>
              <p className="muted" style={{ fontSize: '0.76rem' }}>
                In Android APK builds, an embedded HTTP + WebSocket server hosts friends offline over Wi-Fi Hotspot. Browser mode supports WebRTC P2P signaling.
              </p>
              {roomCode ? (
                <div className="mono" style={{ background: '#0b1014', padding: 10, borderRadius: 4, border: '1px solid #38bdf8' }}>
                  <div>ROOM PIN: <strong className="amber">{roomCode}</strong></div>
                  <div>LOCAL URL: <strong>http://{roomHostIp}</strong></div>
                  <div>SQUAD: {squad.length}/6 connected</div>
                </div>
              ) : null}
              <div style={{ display: 'flex', gap: 8 }}>
                <button className="btn-primary" onClick={() => store.hostLocalRoom()}>
                  {roomCode ? 'REGENERATE PIN' : 'HOST ROOM'}
                </button>
                {roomCode && <button className="btn-danger" onClick={() => store.leaveRoom()}>CLOSE</button>}
              </div>
            </div>

            <div className="card">
              <div className="display amber">JOIN ROOM (PIN / IP)</div>
              <input
                type="text"
                placeholder="Enter 4-digit PIN (e.g. 4082)"
                value={joinPin}
                onChange={(e) => setJoinPin(e.target.value)}
                style={{
                  padding: '8px 10px',
                  background: '#0b1014',
                  border: '1px solid var(--border-subtle)',
                  borderRadius: 4,
                  color: '#f1f5f9',
                }}
              />
              <button className="btn-secondary" onClick={() => store.joinRoom(joinPin)}>CONNECT (WEBRTC LAN)</button>
              <button className="btn-secondary" onClick={() => store.addSimTeammate()}>
                + ADD SIMULATED CO-OP BOT ({squad.length}/6)
              </button>
            </div>
          </div>
        )}

        {activeModal === 'settings' && (
          <div className="grid-2">
            <div className="card">
              <div className="display amber">GRAPHICS, INPUT &amp; HUD</div>
              <label style={{ fontSize: '0.76rem', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                Graphics Quality
                <select
                  value={save.settings.graphics}
                  onChange={(e) => store.updateSettings({ graphics: e.target.value as 'low' | 'medium' | 'high' })}
                  style={{ background: '#0b1014', color: '#f1f5f9', border: '1px solid var(--border-subtle)', padding: '2px 6px' }}
                >
                  <option value="low">Low (30-60 FPS)</option>
                  <option value="medium">Medium</option>
                  <option value="high">High</option>
                </select>
              </label>
              <label style={{ fontSize: '0.76rem', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                Input Mode
                <select
                  id="setting-input-mode"
                  value={save.settings.inputMode || 'auto'}
                  onChange={(e) => store.updateSettings({ inputMode: e.target.value as InputMode })}
                  style={{ background: '#0b1014', color: '#f1f5f9', border: '1px solid var(--border-subtle)', padding: '2px 6px' }}
                >
                  <option value="auto">Auto Detect</option>
                  <option value="touch">Touch (Mobile)</option>
                  <option value="kbm">Keyboard + Mouse</option>
                </select>
              </label>
              <label style={{ fontSize: '0.74rem', display: 'flex', flexDirection: 'column', gap: 2 }}>
                Global HUD Opacity ({Math.round((save.settings.globalHudOpacity ?? 0.65) * 100)}%)
                <input
                  id="setting-hud-opacity"
                  type="range"
                  min={0.2}
                  max={1.0}
                  step={0.05}
                  value={save.settings.globalHudOpacity ?? 0.65}
                  onChange={(e) => store.updateSettings({ globalHudOpacity: Number(e.target.value) })}
                />
              </label>
              <label style={{ fontSize: '0.74rem', display: 'flex', flexDirection: 'column', gap: 2 }}>
                Camera Sensitivity ({save.settings.sensitivity.toFixed(1)}x)
                <input
                  type="range"
                  min={0.4}
                  max={2.4}
                  step={0.1}
                  value={save.settings.sensitivity}
                  onChange={(e) => store.updateSettings({ sensitivity: Number(e.target.value) })}
                />
              </label>
              <label style={{ fontSize: '0.74rem', display: 'flex', flexDirection: 'column', gap: 2 }}>
                ADS Sensitivity ({save.settings.adsSensitivity.toFixed(2)}x)
                <input
                  type="range"
                  min={0.2}
                  max={1.8}
                  step={0.05}
                  value={save.settings.adsSensitivity}
                  onChange={(e) => store.updateSettings({ adsSensitivity: Number(e.target.value) })}
                />
              </label>
              <label style={{ fontSize: '0.74rem', display: 'flex', flexDirection: 'column', gap: 2 }}>
                Master Volume ({Math.round(save.settings.masterVolume * 100)}%)
                <input
                  type="range"
                  min={0}
                  max={1}
                  step={0.05}
                  value={save.settings.masterVolume}
                  onChange={(e) => store.updateSettings({ masterVolume: Number(e.target.value) })}
                />
              </label>
              <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
                <button
                  className={`seg-btn ${save.settings.showLeftFire ? 'active' : ''}`}
                  onClick={() => store.updateSettings({ showLeftFire: !save.settings.showLeftFire })}
                >
                  Left Fire: {save.settings.showLeftFire ? 'ON' : 'OFF'}
                </button>
                <button
                  className={`seg-btn ${save.settings.adsHoldMode ? 'active' : ''}`}
                  onClick={() => store.updateSettings({ adsHoldMode: !save.settings.adsHoldMode })}
                >
                  ADS: {save.settings.adsHoldMode ? 'HOLD' : 'TAP'}
                </button>
                <button
                  className={`seg-btn ${save.settings.peekHoldMode ? 'active' : ''}`}
                  onClick={() => store.updateSettings({ peekHoldMode: !save.settings.peekHoldMode })}
                >
                  Peek: {save.settings.peekHoldMode ? 'HOLD' : 'TAP'}
                </button>
              </div>
              <button className="btn-secondary" onClick={() => setActiveModal('hud_editor')}>
                OPEN CUSTOM TOUCH LAYOUT EDITOR
              </button>
            </div>

            <div className="card">
              <div className="display cyan">GYROSCOPE AIMING</div>
              <div className="seg-row" style={{ gridTemplateColumns: '1fr 1fr 1fr' }}>
                {(['off', 'ads', 'always'] as GyroMode[]).map((gm) => (
                  <button
                    key={gm}
                    id={`gyro-mode-${gm}`}
                    className={`seg-btn ${(save.settings.gyroMode || 'off') === gm ? 'active' : ''}`}
                    onClick={() => store.updateSettings({ gyroMode: gm, gyroEnabled: gm !== 'off' })}
                  >
                    {gm === 'off' ? 'OFF' : gm === 'ads' ? 'ADS ONLY' : 'ALWAYS ON'}
                  </button>
                ))}
              </div>
              <label style={{ fontSize: '0.74rem', display: 'flex', flexDirection: 'column', gap: 2 }}>
                Gyro Hip-Fire ({(save.settings.gyroHipSensitivity ?? 1.0).toFixed(1)}x)
                <input
                  type="range"
                  min={0.2}
                  max={3.0}
                  step={0.1}
                  value={save.settings.gyroHipSensitivity ?? 1.0}
                  onChange={(e) => store.updateSettings({ gyroHipSensitivity: Number(e.target.value) })}
                />
              </label>
              <label style={{ fontSize: '0.74rem', display: 'flex', flexDirection: 'column', gap: 2 }}>
                Gyro ADS ({(save.settings.gyroAdsSensitivity ?? 0.75).toFixed(1)}x)
                <input
                  type="range"
                  min={0.2}
                  max={3.0}
                  step={0.1}
                  value={save.settings.gyroAdsSensitivity ?? 0.75}
                  onChange={(e) => store.updateSettings({ gyroAdsSensitivity: Number(e.target.value) })}
                />
              </label>
              <div style={{ display: 'flex', gap: 6 }}>
                <button
                  className={`seg-btn ${save.settings.gyroInvertX ? 'active-amber' : ''}`}
                  style={{ flex: 1 }}
                  onClick={() => store.updateSettings({ gyroInvertX: !save.settings.gyroInvertX })}
                >
                  Invert X: {save.settings.gyroInvertX ? 'ON' : 'OFF'}
                </button>
                <button
                  className={`seg-btn ${save.settings.gyroInvertY ? 'active-amber' : ''}`}
                  style={{ flex: 1 }}
                  onClick={() => store.updateSettings({ gyroInvertY: !save.settings.gyroInvertY })}
                >
                  Invert Y: {save.settings.gyroInvertY ? 'ON' : 'OFF'}
                </button>
              </div>
              <div className="mono" style={{ fontSize: '0.66rem', background: '#0b1014', padding: '6px 8px', borderRadius: 4, border: '1px solid var(--border-subtle)' }}>
                <div>SRC: {gyroSample.source.toUpperCase()} · ANGLE: {gyroSample.orientationAngle}°</div>
                <div>α:{gyroSample.rawAlpha.toFixed(1)} β:{gyroSample.rawBeta.toFixed(1)} γ:{gyroSample.rawGamma.toFixed(1)}</div>
              </div>
              <div style={{ display: 'flex', gap: 6 }}>
                <button
                  className="btn-secondary"
                  style={{ flex: 1 }}
                  onClick={async () => {
                    const res = await gyro.requestPermission();
                    store.showToast(res === 'granted' ? 'Gyroscope enabled!' : res === 'unsupported' ? 'Gyro not supported on this device' : 'Gyro permission denied');
                  }}
                >
                  ENABLE / PERMISSION
                </button>
                <button
                  className="btn-secondary"
                  onClick={() => {
                    gyro.calibrate();
                    store.showToast('Gyro calibrated');
                  }}
                >
                  CALIBRATE
                </button>
              </div>
            </div>

            <div className="card">
              <div className="display cyan" style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                <ShieldCheck size={15} /> SAVE TRANSFER CODE (SHA-256)
              </div>
              <textarea
                rows={4}
                placeholder="Click Export or paste a DSAVE1:... code here"
                value={saveCodeText}
                onChange={(e) => setSaveCodeText(e.target.value)}
                style={{
                  background: '#0b1014',
                  color: '#f1f5f9',
                  border: '1px solid var(--border-subtle)',
                  borderRadius: 4,
                  padding: 8,
                  fontSize: '0.7rem',
                  fontFamily: 'var(--font-mono)',
                }}
              />
              <div style={{ display: 'flex', gap: 8 }}>
                <button
                  className="btn-primary"
                  onClick={async () => {
                    const code = await exportSaveCode(save);
                    setSaveCodeText(code);
                    store.showToast('Save code generated!');
                  }}
                >
                  EXPORT CODE
                </button>
                <button
                  className="btn-secondary"
                  onClick={async () => {
                    const imported = await importSaveCode(saveCodeText);
                    if (imported) {
                      store.replaceSave(imported);
                      store.showToast('Save imported successfully!');
                    } else {
                      store.showToast('Invalid save code');
                    }
                  }}
                >
                  IMPORT CODE
                </button>
              </div>
            </div>
          </div>
        )}
      </div>
    </dialog>
  );
};
