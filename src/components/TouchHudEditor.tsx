import React, { useRef, useState } from 'react';
import { Copy, RotateCcw, Save, X } from 'lucide-react';
import { decodeLayoutCode, encodeLayoutCode, HUD_PRESETS } from '../data/catalog';
import { useGameStore } from '../store/gameStore';
import { HudButtonConfig, HudPreset } from '../types/game';

export const TouchHudEditor: React.FC = () => {
  const activeModal = useGameStore((s) => s.activeModal);
  const setActiveModal = useGameStore((s) => s.setActiveModal);
  const save = useGameStore((s) => s.save);
  const setHudLayout = useGameStore((s) => s.setHudLayout);
  const setHudPreset = useGameStore((s) => s.setHudPreset);
  const updateSettings = useGameStore((s) => s.updateSettings);
  const showToast = useGameStore((s) => s.showToast);

  const [draft, setDraft] = useState<HudButtonConfig[]>(() => save.hudLayout.map((b) => ({ ...b })));
  const [selectedId, setSelectedId] = useState<string>(draft[0]?.id || 'fire_r');
  const [codeInput, setCodeInput] = useState('');
  const draggingRef = useRef<string | null>(null);
  const canvasRef = useRef<HTMLDivElement>(null);

  if (activeModal !== 'hud_editor') return null;

  const selectedBtn = draft.find((b) => b.id === selectedId) || draft[0];
  const globalOp = save.settings.globalHudOpacity ?? 0.65;

  const handlePointerMove = (e: React.PointerEvent) => {
    if (!draggingRef.current || !canvasRef.current) return;
    const rect = canvasRef.current.getBoundingClientRect();
    const x = Math.max(5, Math.min(95, ((e.clientX - rect.left) / rect.width) * 100));
    const y = Math.max(8, Math.min(94, ((e.clientY - rect.top) / rect.height) * 100));
    setDraft((prev) => prev.map((b) => (b.id === draggingRef.current ? { ...b, x, y } : b)));
  };

  const applyPreset = (p: HudPreset) => {
    setHudPreset(p);
    setDraft(HUD_PRESETS[p].map((b) => ({ ...b })));
    showToast(`Loaded ${p.toUpperCase()} landscape preset`);
  };

  return (
    <div
      className="hud-editor-overlay"
      onPointerMove={handlePointerMove}
      onPointerUp={() => {
        draggingRef.current = null;
      }}
    >
      <div className="dialog-head" style={{ flexWrap: 'wrap', gap: 6, padding: '8px 12px' }}>
        <div className="display amber" style={{ fontSize: '0.88rem', fontWeight: 700 }}>
          TOUCH LAYOUT EDITOR
        </div>
        <div style={{ display: 'flex', gap: 5, flexWrap: 'wrap', alignItems: 'center' }}>
          {(['2finger', '3finger', '4finger'] as HudPreset[]).map((p) => (
            <button key={p} className="btn-secondary" style={{ padding: '4px 8px', fontSize: '0.68rem' }} onClick={() => applyPreset(p)}>
              {p === '2finger' ? '2-Finger' : p === '3finger' ? '3-Finger' : '4-Finger'}
            </button>
          ))}
          <button
            className="btn-secondary"
            style={{ padding: '4px 8px', fontSize: '0.68rem' }}
            onClick={() => updateSettings({ showLeftFire: !save.settings.showLeftFire })}
          >
            Left Fire: {save.settings.showLeftFire ? 'ON' : 'OFF'}
          </button>
          <button
            className="btn-secondary"
            style={{ padding: '4px 8px', fontSize: '0.68rem' }}
            onClick={() => {
              const code = encodeLayoutCode(draft);
              setCodeInput(code);
              navigator.clipboard?.writeText(code).catch(() => undefined);
              showToast('Layout Share Code copied');
            }}
          >
            <Copy size={11} /> CODE
          </button>
          <button
            className="btn-secondary"
            style={{ padding: '4px 8px', fontSize: '0.68rem' }}
            onClick={() => setDraft(HUD_PRESETS[save.hudPreset].map((b) => ({ ...b })))}
          >
            <RotateCcw size={11} /> RESET
          </button>
          <button
            className="btn-primary"
            style={{ padding: '4px 10px', fontSize: '0.68rem' }}
            onClick={() => {
              setHudLayout(draft);
              showToast('Touch Layout saved');
              setActiveModal(null);
            }}
          >
            <Save size={11} /> SAVE
          </button>
          <button
            className="btn-danger"
            style={{ padding: '4px 8px' }}
            aria-label="Close touch layout editor"
            onClick={() => setActiveModal(null)}
          >
            <X size={13} />
          </button>
        </div>
      </div>

      <div ref={canvasRef} className="hud-editor-canvas">
        {/* Safe reference guides for mobile minimap/vitals */}
        <div
          style={{
            position: 'absolute',
            top: 8,
            right: 12,
            width: 86,
            height: 86,
            borderRadius: '50%',
            border: '1px dashed rgba(148,163,184,0.35)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            fontSize: '0.6rem',
            color: 'rgba(148,163,184,0.6)',
            pointerEvents: 'none',
          }}
        >
          MAP
        </div>
        <div
          style={{
            position: 'absolute',
            bottom: 8,
            left: '50%',
            transform: 'translateX(-50%)',
            width: 175,
            height: 28,
            borderRadius: 6,
            border: '1px dashed rgba(148,163,184,0.35)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            fontSize: '0.6rem',
            color: 'rgba(148,163,184,0.6)',
            pointerEvents: 'none',
          }}
        >
          VITALS BAR
        </div>

        {draft
          .filter((btn) => btn.id !== 'fire_l' || save.settings.showLeftFire)
          .map((btn) => (
            <div
              key={btn.id}
              className={`hud-edit-btn ${btn.id === selectedId ? 'selected' : ''}`}
              style={{
                left: `${btn.x}%`,
                top: `${btn.y}%`,
                transform: `translate(-50%, -50%) scale(${btn.scale})`,
                opacity: Math.max(0.15, btn.opacity * globalOp),
              }}
              onPointerDown={(e) => {
                e.stopPropagation();
                setSelectedId(btn.id);
                draggingRef.current = btn.id;
              }}
            >
              {btn.label}
            </div>
          ))}
      </div>

      {selectedBtn && (
        <div
          className="panel-glass"
          style={{
            padding: '7px 12px',
            display: 'flex',
            alignItems: 'center',
            gap: 12,
            flexWrap: 'wrap',
            borderRadius: 0,
            fontSize: '0.68rem',
          }}
        >
          <strong className="display amber">{selectedBtn.label}</strong>
          <label style={{ display: 'flex', alignItems: 'center', gap: 5 }}>
            Size {Math.round(selectedBtn.scale * 100)}%
            <input
              type="range"
              min={0.6}
              max={1.6}
              step={0.05}
              value={Math.max(0.6, Math.min(1.6, selectedBtn.scale))}
              onChange={(e) =>
                setDraft((prev) =>
                  prev.map((b) => (b.id === selectedBtn.id ? { ...b, scale: Number(e.target.value) } : b))
                )
              }
            />
          </label>
          <label style={{ display: 'flex', alignItems: 'center', gap: 5 }}>
            Btn Opacity {Math.round(selectedBtn.opacity * 100)}%
            <input
              type="range"
              min={0.15}
              max={1.0}
              step={0.05}
              value={selectedBtn.opacity}
              onChange={(e) =>
                setDraft((prev) =>
                  prev.map((b) => (b.id === selectedBtn.id ? { ...b, opacity: Number(e.target.value) } : b))
                )
              }
            />
          </label>
          <label style={{ display: 'flex', alignItems: 'center', gap: 5 }}>
            Global HUD {Math.round(globalOp * 100)}%
            <input
              type="range"
              min={0.2}
              max={1.0}
              step={0.05}
              value={globalOp}
              onChange={(e) => updateSettings({ globalHudOpacity: Number(e.target.value) })}
            />
          </label>
          <div style={{ display: 'flex', gap: 4, marginLeft: 'auto' }}>
            <input
              type="text"
              placeholder="Paste DS-..."
              value={codeInput}
              onChange={(e) => setCodeInput(e.target.value)}
              style={{
                padding: '3px 6px',
                fontSize: '0.66rem',
                width: 110,
                background: '#0b1014',
                border: '1px solid var(--border-subtle)',
                color: '#f1f5f9',
                borderRadius: 4,
              }}
            />
            <button
              className="btn-secondary"
              style={{ padding: '3px 7px', fontSize: '0.66rem' }}
              onClick={() => {
                const decoded = decodeLayoutCode(codeInput);
                if (decoded) {
                  setDraft(decoded);
                  showToast('Layout imported!');
                } else {
                  showToast('Invalid layout code');
                }
              }}
            >
              APPLY
            </button>
          </div>
        </div>
      )}
    </div>
  );
};
