import React, { useEffect, useRef } from 'react';
import {
  Backpack,
  Crosshair,
  Eye,
  Flashlight,
  Heart,
  LogOut,
  Shield,
  Volume2,
  Zap,
} from 'lucide-react';
import { CHARACTERS, THROWABLES, WEAPONS } from '../data/catalog';
import { GameEngine } from '../engine/gameEngine';
import { useGameStore } from '../store/gameStore';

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

  const activeChar = CHARACTERS[save.selectedCharacter];
  const weaponDef = WEAPONS[hud.currentWeaponId];
  const suppressed = save.hasSuppressor || weaponDef.defaultSuppressed;

  useEffect(() => {
    if (!mountRef.current) return;
    const engine = new GameEngine(mountRef.current, mode);
    engineRef.current = engine;
    return () => {
      engine.dispose();
      engineRef.current = null;
    };
  }, [mode]);

  const mapScale = 2.6; // pixels per meter on minimap
  const ringPx = Math.min(136, Math.max(12, hud.noiseRadius * mapScale * 1.4));

  return (
    <>
      <div ref={mountRef} className="canvas-layer" />
      {hud.damageFlash > 0.05 && (
        <div className="damage-flash" style={{ opacity: hud.damageFlash }} />
      )}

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
          <div className="crosshair" style={{ transform: `translate(-50%, -50%) scale(${hud.isAds ? 0.65 : hud.stance === 'crouch' ? 0.85 : 1.05})` }}>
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

      <div className="match-hud">
        {/* TOP ROW: Objective / Zone (Left) + Minimap w/ Acoustic Ring (Right) */}
        <div className="hud-top">
          <div className="panel-glass interactive" style={{ padding: '8px 12px', minWidth: 220 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 10 }}>
              <span className="display amber" style={{ fontSize: '0.82rem', fontWeight: 700 }}>
                {hud.zoneName}
              </span>
              <span className="mono" style={{ fontSize: '0.78rem' }}>
                {mode === 'training' ? 'RANGE' : formatClock(hud.matchTimeRemaining)}
              </span>
            </div>
            <div style={{ display: 'flex', gap: 10, marginTop: 4, fontSize: '0.68rem' }} className="mono muted">
              <span>KILLS: <strong style={{ color: '#f1f5f9' }}>{hud.kills}</strong></span>
              <span>BAG: <strong style={{ color: '#f1f5f9' }}>{hud.backpack.length}/{hud.maxBackpackSlots}</strong></span>
              <span>
                {hud.alertStatus === 'combat' ? (
                  <strong className="crimson">COMBAT</strong>
                ) : hud.alertStatus === 'suspicious' ? (
                  <strong className="amber">ALERT</strong>
                ) : (
                  <strong className="emerald">CLEAR</strong>
                )}
              </span>
            </div>
            {hud.blastDoorAlarm && (
              <div className="crimson mono" style={{ fontSize: '0.74rem', marginTop: 4, fontWeight: 700 }}>
                BLAST DOOR HOLDOUT: {hud.blastDoorTimer}s
              </div>
            )}
            {hud.extractLabel && (
              <div className="emerald mono" style={{ fontSize: '0.74rem', marginTop: 4, fontWeight: 700 }}>
                {hud.extractLabel}: {(8 - hud.extractProgress).toFixed(1)}s
              </div>
            )}
            <div style={{ display: 'flex', gap: 6, marginTop: 8 }}>
              <button
                id="hud-btn-perspective"
                className="pill-btn"
                style={{ padding: '3px 8px', fontSize: '0.66rem' }}
                onClick={() => engineRef.current?.togglePerspective()}
              >
                <Eye size={11} /> {hud.perspective} (V)
              </button>
              <button
                id="hud-btn-flashlight"
                className="pill-btn"
                style={{ padding: '3px 8px', fontSize: '0.66rem', borderColor: hud.flashlightOn ? '#38bdf8' : undefined }}
                onClick={() => engineRef.current?.toggleFlashlight()}
              >
                <Flashlight size={11} className={hud.flashlightOn ? 'cyan' : 'muted'} /> {hud.flashlightOn ? 'ON' : 'OFF'} (F)
              </button>
              <button
                id="hud-btn-exit"
                className="pill-btn"
                style={{ padding: '3px 8px', fontSize: '0.66rem' }}
                onClick={() => {
                  if (mode === 'training') engineRef.current?.extractFromTraining();
                  else setScreen('lobby');
                }}
              >
                <LogOut size={11} /> {mode === 'training' ? 'END' : 'LOBBY'}
              </button>
            </div>
          </div>

          {/* Minimap + Live Acoustic Ring */}
          <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'flex-end', gap: 6 }}>
            <div className="minimap-wrap" aria-label="Tactical minimap">
              <div
                className={`acoustic-ring ${hud.noiseRadius >= 12 ? 'loud' : ''}`}
                style={{ width: ringPx, height: ringPx }}
              />
              {/* Player center marker */}
              <div
                style={{
                  position: 'absolute',
                  top: '50%',
                  left: '50%',
                  width: 8,
                  height: 8,
                  borderRadius: '50%',
                  background: '#38bdf8',
                  transform: 'translate(-50%, -50%)',
                  zIndex: 4,
                }}
              />
              {hud.blips.map((b) => {
                const dx = (b.x - hud.playerX) * mapScale;
                const dz = (b.z - hud.playerZ) * mapScale;
                const dist = Math.hypot(dx, dz);
                if (dist > 68) return null;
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
                      left: 74 + dx,
                      top: 74 + dz,
                      width: b.type.startsWith('extract') || b.type === 'terminal' ? 10 : 6,
                      height: b.type.startsWith('extract') || b.type === 'terminal' ? 10 : 6,
                      borderRadius: b.type === 'loot' ? '1px' : '50%',
                      background: color,
                      transform: 'translate(-50%, -50%)',
                      fontSize: '0.52rem',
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
            </div>
            <div className="panel-glass mono" style={{ padding: '3px 8px', fontSize: '0.66rem', display: 'flex', alignItems: 'center', gap: 6 }}>
              <Volume2 size={11} className={hud.noiseRadius >= 12 ? 'amber' : 'cyan'} />
              <span>{hud.noiseRadius.toFixed(1)}m</span>
              <span className="muted">({hud.surfaceType.toUpperCase()})</span>
            </div>
          </div>
        </div>

        {/* Interactive Prompt */}
        {hud.nearbyPrompt && (
          <button
            className="prompt-banner interactive"
            onClick={() => engineRef.current?.interact()}
          >
            {hud.nearbyPrompt}
          </button>
        )}

        {/* DBNO Overlay */}
        {hud.isDbno && (
          <div className="prompt-banner interactive" style={{ borderColor: '#ef4444', color: '#fecaca', bottom: 185 }}>
            DOWNED ({hud.dbnoTimer}s) —{' '}
            <button className="btn-primary" onClick={() => engineRef.current?.useMedkit()}>
              USE SELF-INJECTOR ({hud.selfInjectors})
            </button>
          </div>
        )}

        {/* BOTTOM ROW: Vitals & Stance (Left) + Controls hint (Center) + Weapon & Skills (Right) */}
        <div className="hud-bottom">
          {/* Vitals */}
          <div className="panel-glass interactive" style={{ padding: '10px 12px', width: 250 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '0.72rem' }} className="mono">
              <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}>
                <Heart size={12} className="emerald" /> HP {hud.hp}/{hud.maxHp}
              </span>
              <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}>
                <Shield size={12} className="cyan" /> {hud.armor}/{hud.maxArmor}
              </span>
            </div>
            <div className="bar-track" style={{ marginTop: 4 }}>
              <div className="bar-fill" style={{ width: `${(hud.hp / hud.maxHp) * 100}%`, background: hud.hp < 35 ? '#ef4444' : '#34d399' }} />
            </div>
            <div className="bar-track" style={{ marginTop: 4, height: 5 }}>
              <div className="bar-fill" style={{ width: `${(hud.armor / Math.max(1, hud.maxArmor)) * 100}%`, background: '#38bdf8' }} />
            </div>
            <div className="bar-track" style={{ marginTop: 4, height: 4 }}>
              <div className="bar-fill" style={{ width: `${(hud.stamina / hud.maxStamina) * 100}%`, background: '#d49a2a' }} />
            </div>
            <div style={{ display: 'flex', gap: 5, marginTop: 8 }}>
              <button className="seg-btn" style={{ padding: '3px 6px', fontSize: '0.64rem' }} onClick={() => engineRef.current?.setStance(hud.stance === 'crouch' ? 'stand' : 'crouch')}>
                {hud.stance === 'crouch' ? '● CROUCH' : 'CROUCH (C)'}
              </button>
              <button className="seg-btn" style={{ padding: '3px 6px', fontSize: '0.64rem' }} onClick={() => engineRef.current?.setStance(hud.stance === 'prone' ? 'stand' : 'prone')}>
                {hud.stance === 'prone' ? '● PRONE' : 'PRONE (Z)'}
              </button>
              <button className="seg-btn" style={{ padding: '3px 6px', fontSize: '0.64rem' }} onClick={() => setInventoryOpen(!inventoryOpen)}>
                <Backpack size={11} /> BAG
              </button>
            </div>
          </div>

          {/* Center quick controls hint */}
          <div className="panel-glass mono muted" style={{ padding: '4px 10px', fontSize: '0.64rem', display: 'flex', gap: 10 }}>
            <span>WASD Move</span>
            <span>Click/Drag Aim+Fire</span>
            <span>RMB ADS</span>
            <span>Q/E Peek</span>
            <span>R Reload</span>
            <span>G Throw</span>
            <span>T Skill</span>
            <span>Tab Bag</span>
          </div>

          {/* Weapon, Throwables & Skill */}
          <div className="panel-glass interactive" style={{ padding: '10px 12px', minWidth: 250, textAlign: 'right' }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: 10 }}>
              <span className="mono muted" style={{ fontSize: '0.64rem' }}>
                {suppressed ? 'SUPPRESSED' : 'UNSUPPRESSED'}
              </span>
              <span className="display amber" style={{ fontSize: '0.92rem', fontWeight: 700 }}>
                {weaponDef.shortName}
              </span>
            </div>
            <div className="display" style={{ fontSize: '1.65rem', fontWeight: 700, lineHeight: 1.1 }}>
              {hud.isReloading ? (
                <span className="amber" style={{ fontSize: '1rem' }}>RELOADING...</span>
              ) : (
                <>
                  <span>{hud.ammoInMag}</span>
                  <span className="muted" style={{ fontSize: '1rem' }}> / {hud.reserveAmmo}</span>
                </>
              )}
            </div>
            <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 5, marginTop: 6 }}>
              <button className="pill-btn" style={{ padding: '3px 7px', fontSize: '0.64rem' }} onClick={() => engineRef.current?.switchWeapon(save.selectedPrimary)}>
                1
              </button>
              <button className="pill-btn" style={{ padding: '3px 7px', fontSize: '0.64rem' }} onClick={() => engineRef.current?.switchWeapon(save.selectedSecondary)}>
                2
              </button>
              <button className="pill-btn" style={{ padding: '3px 7px', fontSize: '0.64rem' }} onClick={() => engineRef.current?.throwActiveThrowable()}>
                {THROWABLES[hud.activeThrowable].shortName} ({hud.throwableCounts[hud.activeThrowable]})
              </button>
              <button className="pill-btn" style={{ padding: '3px 7px', fontSize: '0.64rem' }} onClick={() => engineRef.current?.useMedkit()}>
                MED ({hud.medkits})
              </button>
              <button
                className="pill-btn"
                style={{ padding: '3px 8px', fontSize: '0.64rem', borderColor: hud.skillCooldown === 0 ? activeChar.accentColor : undefined }}
                onClick={() => engineRef.current?.activateSkill()}
              >
                <Zap size={11} /> {hud.skillCooldown > 0 ? `${hud.skillCooldown}s` : 'SKILL (T)'}
              </button>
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
            padding: 16,
          }}
        >
          <div className="panel-glass" style={{ width: 'min(700px, 94vw)', padding: 18 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 }}>
              <h2 className="display amber" style={{ fontSize: '1.1rem' }}>
                RAID INVENTORY — LOCK BOX SURVIVES KIA 100%
              </h2>
              <button className="btn-secondary" onClick={() => setInventoryOpen(false)}>CLOSE (TAB)</button>
            </div>
            <div className="grid-2">
              <div className="card">
                <div className="display" style={{ fontSize: '0.85rem' }}>
                  BACKPACK (AT-RISK) — {hud.backpack.length}/{hud.maxBackpackSlots}
                </div>
                {hud.backpack.length === 0 && <div className="muted" style={{ fontSize: '0.78rem' }}>Empty</div>}
                {hud.backpack.map((it) => (
                  <div key={it.uid} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.76rem' }}>
                    <span>{it.name} <span className="muted">({it.valueCredits} Cr)</span></span>
                    <button className="btn-secondary" style={{ padding: '3px 7px', fontSize: '0.66rem' }} onClick={() => engineRef.current?.moveBackpackToLockBox(it.uid)}>
                      → LOCK BOX
                    </button>
                  </div>
                ))}
              </div>
              <div className="card selected">
                <div className="display amber" style={{ fontSize: '0.85rem' }}>
                  LOCK BOX (SAFE) — {hud.lockBox.length}/{hud.maxLockBoxSlots}
                </div>
                {hud.lockBox.length === 0 && <div className="muted" style={{ fontSize: '0.78rem' }}>Empty</div>}
                {hud.lockBox.map((it) => (
                  <div key={it.uid} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.76rem' }}>
                    <span>{it.name}</span>
                    <button className="btn-secondary" style={{ padding: '3px 7px', fontSize: '0.66rem' }} onClick={() => engineRef.current?.moveLockBoxToBackpack(it.uid)}>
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
