import React, { useEffect, useRef, useState } from 'react';
import {
  Backpack,
  Eye,
  Flashlight,
  Heart,
  LogOut,
  Settings,
  Shield,
  Volume2,
  Zap,
} from 'lucide-react';
import { CHARACTERS, THROWABLES, WEAPONS } from '../data/catalog';
import { GameEngine } from '../engine/gameEngine';
import { useGameStore } from '../store/gameStore';
import { resolveTouchMode } from '../utils/device';
import { MobileControls } from './MobileControls';

function formatClock(sec: number): string {
  const s = Math.max(0, Math.floor(sec));
  const m = Math.floor(s / 60);
  const rem = s % 60;
  return `${String(m).padStart(2, '0')}:${String(rem).padStart(2, '0')}`;
}

export const MatchHUD: React.FC = () => {
  const mountRef = useRef<HTMLDivElement>(null);
  const engineRef = useRef<GameEngine | null>(null);

  const mode = useGameStore((s) => s.mode);
  const save = useGameStore((s) => s.save);
  const hud = useGameStore((s) => s.hud);
  const inventoryOpen = useGameStore((s) => s.inventoryOpenInRaid);
  const setInventoryOpen = useGameStore((s) => s.setInventoryOpenInRaid);
  const setScreen = useGameStore((s) => s.setScreen);
  const setActiveModal = useGameStore((s) => s.setActiveModal);

  const [isTouchMode, setIsTouchMode] = useState(() => resolveTouchMode(save.settings.inputMode || 'auto'));

  useEffect(() => {
    const update = () => setIsTouchMode(resolveTouchMode(save.settings.inputMode || 'auto'));
    update();
    window.addEventListener('resize', update);
    return () => window.removeEventListener('resize', update);
  }, [save.settings.inputMode]);

  const activeChar = CHARACTERS[save.selectedCharacter];
  const weaponDef = WEAPONS[hud.currentWeaponId];
  const suppressed = save.hasSuppressor || weaponDef.defaultSuppressed;
  const globalOp = save.settings.globalHudOpacity ?? 0.65;

  useEffect(() => {
    if (!mountRef.current) return;
    const engine = new GameEngine(mountRef.current, mode);
    engineRef.current = engine;
    return () => {
      engine.dispose();
      engineRef.current = null;
    };
  }, [mode]);

  const shortZone = hud.zoneName.split('—')[0].trim();
  const mapSize = isTouchMode ? 88 : 112;
  const mapHalf = mapSize / 2;
  const mapScale = isTouchMode ? 1.55 : 2.0;
  const ringPx = Math.min(mapSize - 8, Math.max(10, hud.noiseRadius * mapScale * 1.4));
  const headingDeg = Math.round((((-hud.playerYaw * 180) / Math.PI) % 360 + 360) % 360);

  return (
    <>
      <div ref={mountRef} className="canvas-layer" />
      {hud.damageFlash > 0.05 && (
        <div className="damage-flash" style={{ opacity: hud.damageFlash }} />
      )}

      {/* Multi-touch mobile overlay */}
      {isTouchMode && <MobileControls engineRef={engineRef} />}

      {/* Floating Damage Numbers */}
      <div style={{ position: 'absolute', inset: 0, pointerEvents: 'none', zIndex: 9 }}>
        {hud.floatingDamages.map((fd) => (
          <div
            key={fd.id}
            className="floating-dmg"
            style={{
              left: `${fd.screenX}%`,
              top: `${fd.screenY}%`,
              color: fd.weakPoint ? '#f0b643' : '#f1f5f9',
            }}
          >
            {fd.weakPoint ? `CRIT ${fd.amount}` : fd.amount}
          </div>
        ))}
      </div>

      {/* Reticle / Crosshair */}
      {!inventoryOpen && (
        <>
          <div
            className="crosshair"
            style={{
              transform: `translate(-50%, -50%) scale(${hud.isAds ? 0.62 : hud.stance === 'crouch' ? 0.84 : 1.0})`,
            }}
          >
            <div className="ch-line ch-top" />
            <div className="ch-line ch-bot" />
            <div className="ch-line ch-left" />
            <div className="ch-line ch-right" />
            <div className="ch-line ch-dot" />
          </div>
          {hud.hitMarker !== 'none' && (
            <div className={`hitmarker ${hud.hitMarker === 'kill' ? 'kill' : hud.hitMarker === 'weak' ? 'weak' : ''}`} />
          )}
        </>
      )}

      <div className="match-hud compact-hud" style={{ opacity: Math.max(0.28, globalOp + 0.12) }}>
        {/* TOP ROW */}
        <div className="hud-top">
          {/* Top-Left: Slim single strip */}
          <div className="hud-pill hud-slim-strip interactive">
            <span className="hud-zone">{shortZone}</span>
            <span className="hud-sep">|</span>
            <span className="tabular">{mode === 'training' ? 'RNG' : formatClock(hud.matchTimeRemaining)}</span>
            <span className="hud-sep">|</span>
            <span className="tabular">K:{hud.kills}</span>
            <span className="hud-sep">|</span>
            <span className="tabular">B:{hud.backpack.length}/{hud.maxBackpackSlots}</span>
            <span className="hud-sep">|</span>
            <span
              className="hud-status-dot"
              style={{
                background:
                  hud.alertStatus === 'combat'
                    ? '#ef4444'
                    : hud.alertStatus === 'suspicious'
                      ? '#f59e0b'
                      : '#34d399',
              }}
              title={hud.alertStatus.toUpperCase()}
            />
            <span style={{ fontSize: 9, fontWeight: 700, letterSpacing: '0.02em' }}>
              {hud.alertStatus === 'combat' ? 'CMBT' : hud.alertStatus === 'suspicious' ? 'ALRT' : 'CLR'}
            </span>
          </div>

          {/* Top-Center: Subtle heading / objective pill */}
          <div className="hud-pill hud-compass">
            {hud.extractLabel ? (
              <span className="emerald tabular">{hud.extractLabel} {(8 - hud.extractProgress).toFixed(1)}s</span>
            ) : hud.blastDoorAlarm ? (
              <span className="crimson tabular">HOLDOUT {hud.blastDoorTimer}s</span>
            ) : (
              <span className="tabular">{headingDeg}° · {hud.terminalHacked ? 'GO TO EXIT' : mode === 'training' ? 'RANGE 01' : 'SECTOR 04'}</span>
            )}
          </div>

          {/* Top-Right: Utility icons + Compact circular minimap */}
          <div style={{ display: 'flex', alignItems: 'flex-start', gap: 6 }}>
            <div style={{ display: 'flex', flexDirection: 'column', gap: 4 }} className="interactive">
              <div style={{ display: 'flex', gap: 4 }}>
                <button
                  id="hud-btn-perspective"
                  className="hud-icon-btn"
                  title="Toggle FPP / TPP"
                  aria-label="Toggle FPP/TPP"
                  onClick={() => engineRef.current?.togglePerspective()}
                >
                  <Eye size={13} />
                  <span style={{ fontSize: 8 }}>{hud.perspective[0]}</span>
                </button>
                <button
                  id="hud-btn-flashlight"
                  className={`hud-icon-btn ${hud.flashlightOn ? 'active-cyan' : ''}`}
                  title="Toggle Flashlight"
                  aria-label="Toggle Flashlight"
                  onClick={() => engineRef.current?.toggleFlashlight()}
                >
                  <Flashlight size={13} />
                </button>
              </div>
              <div style={{ display: 'flex', gap: 4 }}>
                <button
                  id="hud-btn-settings"
                  className="hud-icon-btn"
                  title="Settings"
                  aria-label="Settings"
                  onClick={() => setActiveModal('settings')}
                >
                  <Settings size={13} />
                </button>
                <button
                  id="hud-btn-exit"
                  className="hud-icon-btn"
                  title={mode === 'training' ? 'End Training' : 'Return to Lobby'}
                  aria-label={mode === 'training' ? 'End Training' : 'Return to Lobby'}
                  onClick={() => {
                    if (mode === 'training') engineRef.current?.extractFromTraining();
                    else setScreen('lobby');
                  }}
                >
                  <LogOut size={13} />
                </button>
              </div>
            </div>

            <div className="minimap-wrap" style={{ width: mapSize, height: mapSize }} aria-label="Tactical minimap">
              <div
                className={`acoustic-ring ${hud.noiseRadius >= 12 ? 'loud' : ''}`}
                style={{ width: ringPx, height: ringPx }}
              />
              <div className="minimap-player-dot" />
              {hud.blips.map((b) => {
                const dx = (b.x - hud.playerX) * mapScale;
                const dz = (b.z - hud.playerZ) * mapScale;
                if (Math.hypot(dx, dz) > mapHalf - 5) return null;
                const color =
                  b.type === 'enemy'
                    ? b.state === 'COMBAT'
                      ? '#ef4444'
                      : b.state === 'SUSPICIOUS'
                        ? '#facc15'
                        : '#f87171'
                    : b.type === 'drone'
                      ? '#f59e0b'
                      : b.type === 'extract_early'
                        ? '#38bdf8'
                        : b.type === 'extract_main'
                          ? '#34d399'
                          : b.type === 'terminal'
                            ? '#fbbf24'
                            : b.type === 'flare'
                              ? '#ff6b2c'
                              : '#a3b18a';
                return (
                  <div
                    key={b.id}
                    style={{
                      position: 'absolute',
                      left: mapHalf + dx,
                      top: mapHalf + dz,
                      width: b.type.startsWith('extract') || b.type === 'terminal' ? 8 : 5,
                      height: b.type.startsWith('extract') || b.type === 'terminal' ? 8 : 5,
                      borderRadius: b.type === 'loot' ? '1px' : '50%',
                      background: color,
                      transform: 'translate(-50%, -50%)',
                      fontSize: '7px',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      color: '#0b1014',
                      fontWeight: 700,
                    }}
                  >
                    {b.label || ''}
                  </div>
                );
              })}
              <div className="minimap-noise-badge tabular">
                <Volume2 size={8} />
                {hud.noiseRadius.toFixed(1)}m
              </div>
            </div>
          </div>
        </div>

        {/* Desktop interact prompt (touch uses context button) */}
        {!isTouchMode && hud.nearbyPrompt && (
          <button className="prompt-banner interactive" onClick={() => engineRef.current?.interact()}>
            {hud.nearbyPrompt}
          </button>
        )}

        {/* DBNO Overlay */}
        {hud.isDbno && (
          <div className="prompt-banner interactive" style={{ borderColor: '#ef4444', color: '#fecaca', bottom: 86 }}>
            DOWNED ({hud.dbnoTimer}s){' '}
            <button className="btn-primary" style={{ padding: '3px 8px', fontSize: 10 }} onClick={() => engineRef.current?.useMedkit()}>
              SELF-INJECT ({hud.selfInjectors})
            </button>
          </div>
        )}

        {/* BOTTOM ROW: Slim Centered Vitals + Borderless Weapon/Ammo Strip */}
        <div className="hud-bottom-compact">
          {/* Desktop only hint pill */}
          {!isTouchMode ? (
            <div className="hud-pill hud-kbm-hint">
              WASD · Click Aim/Fire · RMB ADS · Q/E Peek · C/Z Stance · R Reload · G Throw · T Skill · Tab Bag
            </div>
          ) : (
            <div />
          )}

          {/* Slim Bottom-Center Vitals Bar */}
          <div className="vitals-cluster interactive">
            <button className="hud-icon-btn" onClick={() => setInventoryOpen(!inventoryOpen)} aria-label="Backpack">
              <Backpack size={13} />
            </button>
            <div className="vitals-bars">
              <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 9 }} className="tabular">
                <span className="emerald" style={{ display: 'inline-flex', alignItems: 'center', gap: 2 }}>
                  <Heart size={8} /> {hud.hp}
                </span>
                <span className="cyan" style={{ display: 'inline-flex', alignItems: 'center', gap: 2 }}>
                  <Shield size={8} /> {hud.armor}
                </span>
              </div>
              <div className="bar-track" style={{ height: 4 }}>
                <div className="bar-fill" style={{ width: `${(hud.hp / hud.maxHp) * 100}%`, background: hud.hp < 35 ? '#ef4444' : '#34d399' }} />
              </div>
              <div className="bar-track" style={{ height: 3 }}>
                <div className="bar-fill" style={{ width: `${(hud.armor / Math.max(1, hud.maxArmor)) * 100}%`, background: '#38bdf8' }} />
              </div>
              <div className="bar-track" style={{ height: 2 }}>
                <div className="bar-fill" style={{ width: `${(hud.stamina / hud.maxStamina) * 100}%`, background: '#d49a2a' }} />
              </div>
            </div>
            <button className="hud-icon-btn" onClick={() => engineRef.current?.useMedkit()} aria-label="Medkit">
              <span style={{ fontSize: 9, fontWeight: 700 }} className="emerald">+{hud.medkits}</span>
            </button>
          </div>

          {/* Borderless Bottom-Right Weapon & Ammo Strip */}
          <div className="weapon-strip interactive">
            <div style={{ display: 'flex', alignItems: 'baseline', justifyContent: 'flex-end', gap: 5 }}>
              <span style={{ fontSize: 9, opacity: 0.7 }}>{suppressed ? 'SUP' : 'STD'}</span>
              <span style={{ fontSize: 11, fontWeight: 700, color: '#f0b643' }}>{weaponDef.shortName}</span>
            </div>
            <div className="tabular" style={{ fontSize: isTouchMode ? 15 : 18, fontWeight: 700, lineHeight: 1.05 }}>
              {hud.isReloading ? (
                <span className="amber" style={{ fontSize: 11 }}>RELOAD</span>
              ) : (
                <>
                  {hud.ammoInMag}
                  <span style={{ fontSize: 11, opacity: 0.65 }}>/{hud.reserveAmmo}</span>
                </>
              )}
            </div>
            <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 3, marginTop: 2 }}>
              <button className="weapon-chip" onClick={() => engineRef.current?.switchWeapon(save.selectedPrimary)}>1</button>
              <button className="weapon-chip" onClick={() => engineRef.current?.switchWeapon(save.selectedSecondary)}>2</button>
              {!isTouchMode && (
                <>
                  <button className="weapon-chip" onClick={() => engineRef.current?.throwActiveThrowable()}>
                    {THROWABLES[hud.activeThrowable].shortName[0]}{hud.throwableCounts[hud.activeThrowable]}
                  </button>
                  <button
                    className="weapon-chip"
                    style={{ borderColor: hud.skillCooldown === 0 ? activeChar.accentColor : undefined }}
                    onClick={() => engineRef.current?.activateSkill()}
                  >
                    <Zap size={9} />{hud.skillCooldown > 0 ? hud.skillCooldown : ''}
                  </button>
                </>
              )}
            </div>
          </div>
        </div>
      </div>

      {/* In-Raid Backpack / Lock Box Overlay */}
      {inventoryOpen && (
        <div
          style={{
            position: 'fixed',
            inset: 0,
            zIndex: 40,
            background: 'rgba(6, 10, 14, 0.78)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            padding: 12,
          }}
        >
          <div className="panel-glass" style={{ width: 'min(640px, 94vw)', maxHeight: '88dvh', overflowY: 'auto', padding: 14 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 10 }}>
              <h2 className="display amber" style={{ fontSize: '0.95rem' }}>
                RAID INVENTORY — LOCK BOX SAFE 100%
              </h2>
              <button className="btn-secondary" onClick={() => setInventoryOpen(false)}>CLOSE</button>
            </div>
            <div className="grid-2">
              <div className="card">
                <div className="display" style={{ fontSize: '0.78rem' }}>
                  BACKPACK — {hud.backpack.length}/{hud.maxBackpackSlots}
                </div>
                {hud.backpack.length === 0 && <div className="muted" style={{ fontSize: '0.74rem' }}>Empty</div>}
                {hud.backpack.map((it) => (
                  <div key={it.uid} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.74rem' }}>
                    <span>{it.name} <span className="muted">({it.valueCredits} Cr)</span></span>
                    <button className="btn-secondary" style={{ padding: '2px 6px', fontSize: '0.64rem' }} onClick={() => engineRef.current?.moveBackpackToLockBox(it.uid)}>
                      → LOCK
                    </button>
                  </div>
                ))}
              </div>
              <div className="card selected">
                <div className="display amber" style={{ fontSize: '0.78rem' }}>
                  LOCK BOX — {hud.lockBox.length}/{hud.maxLockBoxSlots}
                </div>
                {hud.lockBox.length === 0 && <div className="muted" style={{ fontSize: '0.74rem' }}>Empty</div>}
                {hud.lockBox.map((it) => (
                  <div key={it.uid} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.74rem' }}>
                    <span>{it.name}</span>
                    <button className="btn-secondary" style={{ padding: '2px 6px', fontSize: '0.64rem' }} onClick={() => engineRef.current?.moveLockBoxToBackpack(it.uid)}>
                      ← BAG
                    </button>
                  </div>
                ))}
              </div>
            </div>
          </div>
        </div>
      )}
    </>
  );
};
