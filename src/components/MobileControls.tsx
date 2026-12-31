import React, { useRef, useState } from 'react';
import {
  Crosshair,
  CornerUpLeft,
  CornerUpRight,
  Eye,
  Flame,
  Hand,
  RotateCw,
  Zap,
} from 'lucide-react';
import { GameEngine } from '../engine/gameEngine';
import { useGameStore } from '../store/gameStore';
import { HudButtonConfig } from '../types/game';

interface Props {
  engineRef: React.RefObject<GameEngine | null>;
}

interface JoystickState {
  active: boolean;
  pointerId: number | null;
  originX: number;
  originY: number;
  dx: number;
  dy: number;
  sprint: boolean;
}

const JOY_RADIUS = 46;

export const MobileControls: React.FC<Props> = ({ engineRef }) => {
  const save = useGameStore((s) => s.save);
  const hud = useGameStore((s) => s.hud);
  const inventoryOpen = useGameStore((s) => s.inventoryOpenInRaid);

  const globalOp = save.settings.globalHudOpacity ?? 0.65;
  const showLeftFire = save.settings.showLeftFire ?? true;
  const adsHold = save.settings.adsHoldMode ?? false;
  const peekHold = save.settings.peekHoldMode ?? false;

  const [joy, setJoy] = useState<JoystickState>({
    active: false,
    pointerId: null,
    originX: 0,
    originY: 0,
    dx: 0,
    dy: 0,
    sprint: false,
  });

  const lookPointerRef = useRef<{ id: number; x: number; y: number } | null>(null);
  const rightFireRef = useRef<{ id: number; x: number; y: number } | null>(null);
  const leftFireIdRef = useRef<number | null>(null);

  if (inventoryOpen) return null;

  const layoutMap = new Map<string, HudButtonConfig>();
  save.hudLayout.forEach((b) => layoutMap.set(b.id, b));

  const getBtnStyle = (id: string, fallbackX: number, fallbackY: number, baseSize = 46): React.CSSProperties => {
    const cfg = layoutMap.get(id);
    const x = cfg?.x ?? fallbackX;
    const y = cfg?.y ?? fallbackY;
    const scale = cfg?.scale ?? 1.0;
    const op = Math.max(0.12, (cfg?.opacity ?? 0.7) * globalOp);
    return {
      left: `${x}%`,
      top: `${y}%`,
      width: `${baseSize}px`,
      height: `${baseSize}px`,
      opacity: op,
      transform: `translate(-50%, -50%) scale(${scale})`,
    };
  };

  // Left-half dynamic floating virtual joystick
  const onLeftZoneDown = (e: React.PointerEvent<HTMLDivElement>) => {
    if (joy.pointerId !== null) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    setJoy({
      active: true,
      pointerId: e.pointerId,
      originX: e.clientX,
      originY: e.clientY,
      dx: 0,
      dy: 0,
      sprint: false,
    });
  };

  const onLeftZoneMove = (e: React.PointerEvent<HTMLDivElement>) => {
    if (joy.pointerId !== e.pointerId) return;
    const rawDx = e.clientX - joy.originX;
    const rawDy = e.clientY - joy.originY;
    const dist = Math.hypot(rawDx, rawDy);
    const clamped = Math.min(JOY_RADIUS, dist);
    const nx = dist > 0.01 ? (rawDx / dist) * clamped : 0;
    const ny = dist > 0.01 ? (rawDy / dist) * clamped : 0;
    const ratio = clamped / JOY_RADIUS;
    const isSprint = ratio > 0.85 && ny < -0.35 * JOY_RADIUS;

    setJoy((prev) => ({ ...prev, dx: nx, dy: ny, sprint: isSprint }));
    engineRef.current?.setTouchMove(nx / JOY_RADIUS, ny / JOY_RADIUS, isSprint);
  };

  const onLeftZoneUp = (e: React.PointerEvent<HTMLDivElement>) => {
    if (joy.pointerId !== e.pointerId) return;
    setJoy({
      active: false,
      pointerId: null,
      originX: 0,
      originY: 0,
      dx: 0,
      dy: 0,
      sprint: false,
    });
    engineRef.current?.setTouchMove(0, 0, false);
  };

  // Right-half smooth touch-look zone
  const onRightZoneDown = (e: React.PointerEvent<HTMLDivElement>) => {
    if (lookPointerRef.current) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    lookPointerRef.current = { id: e.pointerId, x: e.clientX, y: e.clientY };
  };

  const onRightZoneMove = (e: React.PointerEvent<HTMLDivElement>) => {
    if (!lookPointerRef.current || lookPointerRef.current.id !== e.pointerId) return;
    const dx = e.clientX - lookPointerRef.current.x;
    const dy = e.clientY - lookPointerRef.current.y;
    lookPointerRef.current.x = e.clientX;
    lookPointerRef.current.y = e.clientY;
    engineRef.current?.applyTouchLook(dx, dy);
  };

  const onRightZoneUp = (e: React.PointerEvent<HTMLDivElement>) => {
    if (lookPointerRef.current?.id === e.pointerId) {
      lookPointerRef.current = null;
    }
  };

  // Right Fire (supports aim-drag while shooting — BGMI standard!)
  const onRightFireDown = (e: React.PointerEvent<HTMLButtonElement>) => {
    e.stopPropagation();
    e.currentTarget.setPointerCapture(e.pointerId);
    rightFireRef.current = { id: e.pointerId, x: e.clientX, y: e.clientY };
    engineRef.current?.setTouchFire(true);
  };

  const onRightFireMove = (e: React.PointerEvent<HTMLButtonElement>) => {
    if (!rightFireRef.current || rightFireRef.current.id !== e.pointerId) return;
    const dx = e.clientX - rightFireRef.current.x;
    const dy = e.clientY - rightFireRef.current.y;
    rightFireRef.current.x = e.clientX;
    rightFireRef.current.y = e.clientY;
    engineRef.current?.applyTouchLook(dx, dy);
  };

  const onRightFireUp = (e: React.PointerEvent<HTMLButtonElement>) => {
    if (rightFireRef.current?.id === e.pointerId) {
      rightFireRef.current = null;
      if (leftFireIdRef.current === null) engineRef.current?.setTouchFire(false);
    }
  };

  // Left Fire (for 3/4-finger claw)
  const onLeftFireDown = (e: React.PointerEvent<HTMLButtonElement>) => {
    e.stopPropagation();
    e.currentTarget.setPointerCapture(e.pointerId);
    leftFireIdRef.current = e.pointerId;
    engineRef.current?.setTouchFire(true);
  };

  const onLeftFireUp = (e: React.PointerEvent<HTMLButtonElement>) => {
    if (leftFireIdRef.current === e.pointerId) {
      leftFireIdRef.current = null;
      if (!rightFireRef.current) engineRef.current?.setTouchFire(false);
    }
  };

  return (
    <div className="touch-layer" aria-label="Touch controls">
      {/* Left Movement Touch Zone */}
      <div
        id="touch-move-zone"
        className="touch-zone-left"
        onPointerDown={onLeftZoneDown}
        onPointerMove={onLeftZoneMove}
        onPointerUp={onLeftZoneUp}
        onPointerCancel={onLeftZoneUp}
      />

      {/* Right Look Touch Zone */}
      <div
        id="touch-look-zone"
        className="touch-zone-right"
        onPointerDown={onRightZoneDown}
        onPointerMove={onRightZoneMove}
        onPointerUp={onRightZoneUp}
        onPointerCancel={onRightZoneUp}
      />

      {/* Floating Virtual Joystick Visual */}
      {joy.active && (
        <div
          className="joystick-base"
          style={{
            left: joy.originX,
            top: joy.originY,
            opacity: Math.max(0.25, globalOp),
          }}
        >
          {joy.sprint && <div className="joystick-sprint-lock">SPRINT</div>}
          <div
            className="joystick-knob"
            style={{
              transform: `translate(${joy.dx}px, ${joy.dy}px)`,
            }}
          />
        </div>
      )}

      {/* Left Fire Button (Claw users) */}
      {showLeftFire && (
        <button
          id="touch-btn-fire-l"
          className="touch-btn touch-btn-fire"
          style={getBtnStyle('fire_l', 12, 29, 54)}
          onPointerDown={onLeftFireDown}
          onPointerUp={onLeftFireUp}
          onPointerCancel={onLeftFireUp}
          aria-label="Left Fire"
        >
          <Crosshair size={22} />
        </button>
      )}

      {/* Right Fire Button (Aim-drag capable) */}
      <button
        id="touch-btn-fire-r"
        className="touch-btn touch-btn-fire"
        style={getBtnStyle('fire_r', 87, 69, 60)}
        onPointerDown={onRightFireDown}
        onPointerMove={onRightFireMove}
        onPointerUp={onRightFireUp}
        onPointerCancel={onRightFireUp}
        aria-label="Fire"
      >
        <Crosshair size={25} />
      </button>

      {/* ADS */}
      <button
        id="touch-btn-ads"
        className={`touch-btn ${hud.isAds ? 'active' : ''}`}
        style={getBtnStyle('ads', 93, 49, 44)}
        onPointerDown={(e) => {
          e.stopPropagation();
          if (adsHold) engineRef.current?.setAds(true);
          else engineRef.current?.toggleAds();
        }}
        onPointerUp={() => {
          if (adsHold) engineRef.current?.setAds(false);
        }}
        onPointerCancel={() => {
          if (adsHold) engineRef.current?.setAds(false);
        }}
        aria-label="Aim Down Sights"
      >
        <Eye size={17} />
      </button>

      {/* Jump */}
      <button
        id="touch-btn-jump"
        className="touch-btn"
        style={getBtnStyle('jump', 94, 66, 38)}
        onPointerDown={(e) => {
          e.stopPropagation();
          engineRef.current?.jump();
        }}
        aria-label="Jump"
      >
        <span>JMP</span>
      </button>

      {/* Crouch */}
      <button
        id="touch-btn-crouch"
        className={`touch-btn ${hud.stance === 'crouch' ? 'active' : ''}`}
        style={getBtnStyle('crouch', 83, 86, 38)}
        onPointerDown={(e) => {
          e.stopPropagation();
          engineRef.current?.setStance(hud.stance === 'crouch' ? 'stand' : 'crouch');
        }}
        aria-label="Crouch"
      >
        <span>CRH</span>
      </button>

      {/* Prone */}
      <button
        id="touch-btn-prone"
        className={`touch-btn ${hud.stance === 'prone' ? 'active' : ''}`}
        style={getBtnStyle('prone', 75, 87, 36)}
        onPointerDown={(e) => {
          e.stopPropagation();
          engineRef.current?.setStance(hud.stance === 'prone' ? 'stand' : 'prone');
        }}
        aria-label="Prone"
      >
        <span>PRN</span>
      </button>

      {/* Reload */}
      <button
        id="touch-btn-reload"
        className="touch-btn"
        style={getBtnStyle('reload', 78, 65, 38)}
        onPointerDown={(e) => {
          e.stopPropagation();
          engineRef.current?.startReload();
        }}
        aria-label="Reload"
      >
        <RotateCw size={15} />
      </button>

      {/* Peek Left / Right */}
      <button
        id="touch-btn-peek-l"
        className={`touch-btn ${hud.peek === -1 ? 'active' : ''}`}
        style={getBtnStyle('peek_l', 79, 43, 36)}
        onPointerDown={(e) => {
          e.stopPropagation();
          if (peekHold) engineRef.current?.setPeekDirect(-1);
          else engineRef.current?.setPeek(-1);
        }}
        onPointerUp={() => {
          if (peekHold) engineRef.current?.setPeekDirect(0);
        }}
        onPointerCancel={() => {
          if (peekHold) engineRef.current?.setPeekDirect(0);
        }}
        aria-label="Peek Left"
      >
        <CornerUpLeft size={15} />
      </button>

      <button
        id="touch-btn-peek-r"
        className={`touch-btn ${hud.peek === 1 ? 'active' : ''}`}
        style={getBtnStyle('peek_r', 86, 43, 36)}
        onPointerDown={(e) => {
          e.stopPropagation();
          if (peekHold) engineRef.current?.setPeekDirect(1);
          else engineRef.current?.setPeek(1);
        }}
        onPointerUp={() => {
          if (peekHold) engineRef.current?.setPeekDirect(0);
        }}
        onPointerCancel={() => {
          if (peekHold) engineRef.current?.setPeekDirect(0);
        }}
        aria-label="Peek Right"
      >
        <CornerUpRight size={15} />
      </button>

      {/* Tactical Skill */}
      <button
        id="touch-btn-skill"
        className={`touch-btn ${hud.skillCooldown === 0 ? 'ready' : ''}`}
        style={getBtnStyle('skill', 72, 48, 38)}
        onPointerDown={(e) => {
          e.stopPropagation();
          engineRef.current?.activateSkill();
        }}
        aria-label="Tactical Skill"
      >
        {hud.skillCooldown > 0 ? <span>{hud.skillCooldown}</span> : <Zap size={15} />}
      </button>

      {/* Throwable */}
      <button
        id="touch-btn-throwable"
        className="touch-btn"
        style={getBtnStyle('throwable', 67, 86, 36)}
        onPointerDown={(e) => {
          e.stopPropagation();
          engineRef.current?.throwActiveThrowable();
        }}
        aria-label="Throw"
      >
        <Flame size={15} />
      </button>

      {/* Context-sensitive Interact / Loot Button */}
      {hud.nearbyPrompt && (
        <button
          id="touch-btn-interact"
          className="touch-btn active"
          style={{
            left: '62%',
            top: '56%',
            width: 'auto',
            minWidth: 62,
            height: 36,
            borderRadius: 18,
            padding: '0 12px',
            opacity: Math.max(0.5, globalOp),
            transform: 'translate(-50%, -50%)',
            gap: 4,
          }}
          onPointerDown={(e) => {
            e.stopPropagation();
            engineRef.current?.interact();
          }}
        >
          <Hand size={14} />
          <span>USE</span>
        </button>
      )}
    </div>
  );
};
