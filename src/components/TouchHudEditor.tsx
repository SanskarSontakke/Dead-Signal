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
  const showToast = useGameStore((s) => s.showToast);

  const [draft, setDraft] = useState<HudButtonConfig[]>(() => save.hudLayout.map((b) => ({ ...b })));
  const [selectedId, setSelectedId] = useState<string>(draft[0]?.id || 'fire_r');
  const [codeInput, setCodeInput] = useState('');
  const draggingRef = useRef<string | null>(null);
  const canvasRef = useRef<HTMLDivElement>(null);

  if (activeModal !== 'hud_editor') return null;

  const selectedBtn = draft.find((b) => b.id === selectedId) || draft[0];

  const handlePointerMove = (e: React.PointerEvent) => {
    if (!draggingRef.current || !canvasRef.current) return;
    const rect = canvasRef.current.getBoundingClientRect();
    const x = Math.max(5, Math.min(95, ((e.clientX - rect.left) / rect.width) * 100));
    const y = Math.max(5, Math.min(95, ((e.clientY - rect.top) / rect.height) * 100));
    setDraft((prev) => prev.map((b) => (b.id === draggingRef.current ? { ...b, x, y } : b)));
  };

  const applyPreset = (p: HudPreset) => {
    setHudPreset(p);
    setDraft(HUD_PRESETS[p].map((b) => ({ ...b })));
    showToast(`Loaded ${p.toUpperCase()} preset`);
  };

  return (
    <div
      className="hud-editor-overlay"
      onPointerMove={handlePointerMove}
      onPointerUp={() => {
        draggingRef.current = null;
      }}
    >
      <div className="dialog-head" style={{ flexWrap: 'wrap', gap: 10 }}>
        <div className="display amber" style={{ fontSize: '1.05rem', fontWeight: 700 }}>
          CUSTOM TOUCH LAYOUT EDITOR
        </div>
        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap' }}>
          {(['2finger', '3finger', '4finger'] as HudPreset[]).map((p) => (
            <button key={p} className="btn-secondary" onClick={() => applyPreset(p)}>
              {p === '2finger' ? '2-Finger Thumb' : p === '3finger' ? '3-Finger Claw' : '4-Finger Claw'}
            </button>
          ))}
          <button
            className="btn-secondary"
            onClick={() => {
              const code = encodeLayoutCode(draft);
              setCodeInput(code);
              navigator.clipboard?.writeText(code).catch(() => undefined);
              showToast('Layout Share Code generated & copied');
            }}
          >
            <Copy size={12} /> SHARE CODE
          </button>
          <button
            className="btn-secondary"
            onClick={() => setDraft(HUD_PRESETS[save.hudPreset].map((b) => ({ ...b })))}
          >
            <RotateCcw size={12} /> RESET
          </button>
          <button
            className="btn-primary"
            onClick={() => {
              setHudLayout(draft);
              showToast('Custom Touch Layout saved');
              setActiveModal(null);
            }}
          >
            <Save size={12} /> SAVE
          </button>
          <button className="btn-danger" aria-label="Close touch layout editor" onClick={() => setActiveModal(null)}>
            <X size={14} />
          </button>
        </div>
      </div>

      <div ref={canvasRef} className="hud-editor-canvas">
        {draft.map((btn) => (
          <div
            key={btn.id}
            className={`hud-edit-btn ${btn.id === selectedId ? 'selected' : ''}`}
            style={{
              left: `${btn.x}%`,
              top: `${btn.y}%`,
              transform: `translate(-50%, -50%) scale(${btn.scale})`,
              opacity: btn.opacity,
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
            padding: '10px 18px',
            display: 'flex',
            alignItems: 'center',
            gap: 18,
            flexWrap: 'wrap',
            borderRadius: 0,
          }}
        >
          <strong className="display amber">{selectedBtn.label}</strong>
          <label className="mono" style={{ fontSize: '0.72rem', display: 'flex', alignItems: 'center', gap: 6 }}>
            Scale ({Math.round(selectedBtn.scale * 100)}%)
            <input
              type="range"
              min={0.5}
              max={2.0}
              step={0.05}
              value={selectedBtn.scale}
              onChange={(e) =>
                setDraft((prev) => prev.map((b) => (b.id === selectedBtn.id ? { ...b, scale: Number(e.target.value) } : b)))
              }
            />
          </label>
          <label className="mono" style={{ fontSize: '0.72rem', display: 'flex', alignItems: 'center', gap: 6 }}>
            Opacity ({Math.round(selectedBtn.opacity * 100)}%)
            <input
              type="range"
              min={0.15}
              max={1.0}
              step={0.05}
              value={selectedBtn.opacity}
              onChange={(e) =>
                setDraft((prev) => prev.map((b) => (b.id === selectedBtn.id ? { ...b, opacity: Number(e.target.value) } : b)))
              }
            />
          </label>
          <div style={{ display: 'flex', gap: 6, marginLeft: 'auto' }}>
            <input
              type="text"
              placeholder="Paste DS-... share code"
              value={codeInput}
              onChange={(e) => setCodeInput(e.target.value)}
              style={{
                padding: '5px 8px',
                fontSize: '0.7rem',
                background: '#0b1014',
                border: '1px solid var(--border-subtle)',
                color: '#f1f5f9',
                borderRadius: 4,
              }}
            />
            <button
              className="btn-secondary"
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
