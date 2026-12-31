import * as THREE from 'three';
import { audio } from '../audio/audioEngine';
import {
  ARMORS,
  CHARACTERS,
  LOOT_TEMPLATES,
  THROWABLES,
  WEAPONS,
  getLockBoxSlots,
  getRecoveryChance,
} from '../data/catalog';
import { useGameStore } from '../store/gameStore';
import {
  AIState,
  CameraPerspective,
  EnemyType,
  FloatingDamage,
  GameMode,
  InventoryItem,
  MinimapBlip,
  PeekDir,
  RaidResult,
  Stance,
  ThrowableId,
  WeaponId,
} from '../types/game';
import { hasLineOfSight, raycastSphere, raycastWorld, resolveCircleAABB } from './collision';
import { gyro } from './gyroscope';
import { buildMap, LootSpawn, MapBuildResult } from './maps';
import { buildCharacterRig, buildEnemyMesh, buildLootCrate, buildTargetDummy, buildWeaponMesh, CharacterRig, EnemyRig } from './models';

interface EnemyEntity {
  id: string;
  type: EnemyType;
  rig: EnemyRig;
  x: number;
  y: number;
  z: number;
  yaw: number;
  hp: number;
  maxHp: number;
  state: AIState;
  patrolPoints: { x: number; z: number }[];
  patrolIndex: number;
  targetX: number;
  targetZ: number;
  searchTimer: number;
  stunTimer: number;
  lockTimer: number;
  attackCooldown: number;
  hearingMult: number;
  visionRange: number;
  moveSpeed: number;
}

interface DummyEntity {
  id: string;
  mesh: THREE.Group;
  baseX: number;
  x: number;
  z: number;
  moving: boolean;
  range: number;
  phase: number;
}

interface ActiveFlare {
  id: string;
  x: number;
  z: number;
  timer: number;
  noiseRadius: number;
  mesh: THREE.Mesh;
  light: THREE.PointLight;
}

interface TracerLine {
  mesh: THREE.Line;
  life: number;
}

export class GameEngine {
  private container: HTMLElement;
  private mode: GameMode;
  private renderer: THREE.WebGLRenderer;
  private scene: THREE.Scene;
  private camera: THREE.PerspectiveCamera;
  private fppGroup: THREE.Group;
  private fppWeaponMesh: THREE.Group | null = null;
  private flashlight: THREE.SpotLight;
  private flashlightTarget: THREE.Object3D;
  private playerRig: CharacterRig;
  private map: MapBuildResult;

  private enemies: EnemyEntity[] = [];
  private dummies: DummyEntity[] = [];
  private flares: ActiveFlare[] = [];
  private tracers: TracerLine[] = [];
  private deployableCoverMesh: THREE.Mesh | null = null;
  private deployableCoverTimer = 0;

  // Player state
  private px = 0;
  private pz = 0;
  private pyaw = 0;
  private ppitch = 0;
  private hp = 100;
  private maxHp = 100;
  private armor = 90;
  private maxArmor = 90;
  private stamina = 100;
  private maxStamina = 100;
  private stance: Stance = 'stand';
  private peek: PeekDir = 0;
  private perspective: CameraPerspective = 'TPP';
  private isAds = false;
  private flashlightOn = true;
  private surfaceType: 'concrete' | 'puddle' = 'concrete';
  private currentNoiseRadius = 8;

  private currentWeaponId: WeaponId;
  private secondaryWeaponId: WeaponId;
  private ammoMag: Record<WeaponId, number>;
  private ammoRes: Record<WeaponId, number>;
  private isReloading = false;
  private reloadTimer = 0;
  private fireCooldown = 0;
  private hasSuppressor: boolean;
  private hasOptic: boolean;
  private hasExtMag: boolean;
  private recoilKick = 0;

  private activeThrowable: ThrowableId = 'flare';
  private throwableCounts: Record<ThrowableId, number>;
  private medkits: number;
  private selfInjectors: number;
  private isDbno = false;
  private dbnoTimer = 45;

  private skillCooldown = 0;
  private skillMaxCooldown = 35;
  private skillActiveTimer = 0;
  private pingedEnemiesUntil = 0;
  private lootPingUntil = 0;
  private focusBreathUntil = 0;

  // Raid economy & timers
  private matchTimeRemaining = 900;
  private elapsedSec = 0;
  private earlyExtractOpen = false;
  private terminalHacked = false;
  private terminalProgress = 0;
  private blastDoorAlarm = false;
  private blastDoorTimer = 60;
  private alarmBeepTimer = 0;
  private mainExtractOpen = false;
  private extractProgress = 0;
  private extractLabel: string | null = null;
  private nearbyPrompt: string | null = null;

  private kills = 0;
  private headshots = 0;
  private damageDealt = 0;
  private backpack: InventoryItem[] = [];
  private maxBackpackSlots = 10;
  private lockBox: InventoryItem[] = [];
  private maxLockBoxSlots = 4;
  private newLogs: string[] = [];

  private hitMarker: 'none' | 'normal' | 'weak' | 'kill' = 'none';
  private hitMarkerTimer = 0;
  private damageFlash = 0;
  private floatingDamages: FloatingDamage[] = [];
  private stepTimer = 0;
  private footstepBurstTimer = 0;

  // Input state
  private keys = new Set<string>();
  private mouseDown = false;
  private pointerLocked = false;
  private dragLooking = false;
  private lastPointerX = 0;
  private lastPointerY = 0;
  private touchMoveX = 0;
  private touchMoveY = 0;
  private touchSprint = false;
  private touchFireHeld = false;
  private py = 0;
  private vy = 0;
  private unsubGyro: (() => void) | null = null;

  // Loop timers
  private rafId = 0;
  private lastFrame = 0;
  private aiTickAccum = 0;
  private hudSyncAccum = 0;
  private disposed = false;
  private finished = false;

  constructor(container: HTMLElement, mode: GameMode) {
    this.container = container;
    this.mode = mode;

    const store = useGameStore.getState();
    const save = store.save;
    const ch = CHARACTERS[save.selectedCharacter];
    const armorDef = ARMORS[save.armorTier];

    this.perspective = store.preferredPerspective;
    this.currentWeaponId = save.selectedPrimary;
    this.secondaryWeaponId = save.selectedSecondary;
    this.hasSuppressor = save.hasSuppressor;
    this.hasOptic = save.hasOptic;
    this.hasExtMag = save.hasExtMag;

    this.maxArmor = Math.round(armorDef.maxDurability * ch.armorDurabilityMult);
    this.armor = Math.min(this.maxArmor, save.armorDurability || this.maxArmor);
    this.maxStamina = Math.round(100 * (1 + save.workshop.staminaRank * 0.1));
    this.stamina = this.maxStamina;
    this.skillMaxCooldown = ch.cooldownSec;

    this.maxBackpackSlots = 10 + ch.bonusBagSlots;
    this.maxLockBoxSlots = getLockBoxSlots(save.workshop.lockBoxLevel);
    this.lockBox = [...save.lockBox];
    this.throwableCounts = { ...save.throwables };
    this.medkits = save.medkits;
    this.selfInjectors = save.selfInjector;

    const extMult = this.hasExtMag ? 1.25 : 1.0;
    this.ammoMag = {
      pistol_9mm: Math.round(WEAPONS.pistol_9mm.magSize * extMult),
      smg_compact: Math.round(WEAPONS.smg_compact.magSize * extMult),
      carbine_tac: Math.round(WEAPONS.carbine_tac.magSize * extMult),
      shotgun_pump: Math.round(WEAPONS.shotgun_pump.magSize * extMult),
      marksman_bolt: Math.round(WEAPONS.marksman_bolt.magSize * extMult),
    };
    this.ammoRes = {
      pistol_9mm: mode === 'training' ? 999 : WEAPONS.pistol_9mm.reserveAmmo,
      smg_compact: mode === 'training' ? 999 : WEAPONS.smg_compact.reserveAmmo,
      carbine_tac: mode === 'training' ? 999 : WEAPONS.carbine_tac.reserveAmmo,
      shotgun_pump: mode === 'training' ? 999 : WEAPONS.shotgun_pump.reserveAmmo,
      marksman_bolt: mode === 'training' ? 999 : WEAPONS.marksman_bolt.reserveAmmo,
    };

    this.renderer = new THREE.WebGLRenderer({ antialias: true, powerPreference: 'high-performance' });
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, save.settings.graphics === 'low' ? 1 : 1.75));
    this.renderer.setSize(container.clientWidth || 1280, container.clientHeight || 720);
    this.renderer.shadowMap.enabled = save.settings.graphics !== 'low';
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    container.appendChild(this.renderer.domElement);

    this.scene = new THREE.Scene();
    this.camera = new THREE.PerspectiveCamera(
      75,
      (container.clientWidth || 1280) / (container.clientHeight || 720),
      0.08,
      200
    );
    this.scene.add(this.camera);

    // Subtle ambient + moonlight
    const hemi = new THREE.HemisphereLight('#64748b', '#111827', mode === 'training' ? 0.9 : 0.42);
    this.scene.add(hemi);
    const moon = new THREE.DirectionalLight('#94a3b8', mode === 'training' ? 0.85 : 0.4);
    moon.position.set(22, 48, 30);
    this.scene.add(moon);

    // Player flashlight (SpotLight)
    this.flashlight = new THREE.SpotLight('#e2f1ff', 28, 34, Math.PI * 0.24, 0.42, 1.25);
    this.flashlight.position.set(0.18, -0.08, -0.2);
    this.flashlightTarget = new THREE.Object3D();
    this.flashlightTarget.position.set(0, -0.1, -10);
    this.camera.add(this.flashlight);
    this.camera.add(this.flashlightTarget);
    this.flashlight.target = this.flashlightTarget;

    // FPP Viewmodel group attached to camera
    this.fppGroup = new THREE.Group();
    this.camera.add(this.fppGroup);
    this.rebuildFppWeapon();

    // Build map
    this.map = buildMap(this.scene, mode);
    this.px = this.map.playerSpawn.x;
    this.pz = this.map.playerSpawn.z;
    this.pyaw = this.map.playerSpawn.yaw;

    // Player TPP rig
    this.playerRig = buildCharacterRig(ch.accentColor, this.currentWeaponId, this.hasSuppressor, this.hasOptic);
    this.playerRig.root.position.set(this.px, 0, this.pz);
    this.scene.add(this.playerRig.root);

    // Populate loot crates
    this.map.lootSpawns.forEach((ls) => {
      const mesh = buildLootCrate(ls.isRelic);
      mesh.position.set(ls.x, 0, ls.z);
      this.scene.add(mesh);
      ls.mesh = mesh;
    });

    // Populate training dummies
    this.map.dummySpawns.forEach((ds) => {
      const mesh = buildTargetDummy(ds.moving);
      mesh.position.set(ds.x, 0, ds.z);
      this.scene.add(mesh);
      this.dummies.push({
        id: ds.id,
        mesh,
        baseX: ds.x,
        x: ds.x,
        z: ds.z,
        moving: ds.moving,
        range: ds.range || 5,
        phase: Math.random() * Math.PI * 2,
      });
    });

    // Populate enemies with dynamic squad scaling
    const squadN = Math.max(1, Math.min(6, store.squad.length));
    const countMult = 1 + 0.45 * (squadN - 1);
    const hpMult = 1 + 0.55 * (squadN - 1);
    const diffMult = store.difficulty === 'hardcore' ? 1.35 : 1.0;

    if (mode !== 'training') {
      this.map.enemySpawns.forEach((sp) => {
        this.spawnEnemy(sp.id, sp.type, sp.x, sp.z, sp.patrolPoints, hpMult * diffMult);
      });
      // Extra scaled stalkers for larger squads
      const extraCount = Math.max(0, Math.floor((countMult - 1) * 2));
      for (let i = 0; i < extraCount; i++) {
        this.spawnEnemy(
          `es_scale_${i}`,
          'echo_stalker',
          -14 + i * 12,
          -18,
          [
            { x: -14 + i * 12, z: -18 },
            { x: -10 + i * 10, z: 6 },
          ],
          hpMult * diffMult
        );
      }
    }

    // Bind events
    this.bindEvents();
    this.lastFrame = performance.now();
    this.pushHudState();
    this.loop(this.lastFrame);
  }

  private spawnEnemy(
    id: string,
    type: EnemyType,
    x: number,
    z: number,
    patrolPoints: { x: number; z: number }[],
    hpMult: number
  ) {
    const rig = buildEnemyMesh(type);
    rig.root.position.set(x, 0, z);
    this.scene.add(rig.root);

    const baseHp = type === 'patrol_drone' ? 180 : type === 'tunnel_lurker' ? 115 : 130;
    const entity: EnemyEntity = {
      id,
      type,
      rig,
      x,
      y: type === 'patrol_drone' ? 2.0 : 0,
      z,
      yaw: 0,
      hp: Math.round(baseHp * hpMult),
      maxHp: Math.round(baseHp * hpMult),
      state: 'PATROL',
      patrolPoints,
      patrolIndex: 0,
      targetX: x,
      targetZ: z,
      searchTimer: 0,
      stunTimer: 0,
      lockTimer: 0,
      attackCooldown: 0,
      hearingMult: type === 'echo_stalker' ? 1.6 : type === 'tunnel_lurker' ? 1.0 : 0.45,
      visionRange: type === 'echo_stalker' ? 3.5 : type === 'tunnel_lurker' ? 14 : 18,
      moveSpeed: type === 'echo_stalker' ? 5.6 : type === 'tunnel_lurker' ? 5.0 : 3.4,
    };
    this.enemies.push(entity);
  }

  private rebuildFppWeapon() {
    if (this.fppWeaponMesh) {
      this.fppGroup.remove(this.fppWeaponMesh);
    }
    this.fppWeaponMesh = buildWeaponMesh(this.currentWeaponId, this.hasSuppressor, this.hasOptic);
    this.fppWeaponMesh.position.set(0.24, -0.22, -0.42);
    this.fppGroup.add(this.fppWeaponMesh);
  }

  private bindEvents() {
    window.addEventListener('keydown', this.onKeyDown);
    window.addEventListener('keyup', this.onKeyUp);
    window.addEventListener('resize', this.onResize);
    document.addEventListener('pointerlockchange', this.onPointerLockChange);
    const dom = this.renderer.domElement;
    dom.addEventListener('pointerdown', this.onCanvasPointerDown);
    window.addEventListener('pointermove', this.onPointerMove);
    window.addEventListener('pointerup', this.onPointerUp);
    dom.addEventListener('contextmenu', this.onContextMenu);

    this.unsubGyro = gyro.subscribe((sample) => {
      if (useGameStore.getState().inventoryOpenInRaid) return;
      const settings = useGameStore.getState().save.settings;
      const mode = settings.gyroMode || (settings.gyroEnabled ? 'always' : 'off');
      if (mode === 'off') return;
      if (mode === 'ads' && !this.isAds) return;
      const sens = this.isAds ? (settings.gyroAdsSensitivity ?? 0.75) : (settings.gyroHipSensitivity ?? 1.0);
      const sx = settings.gyroInvertX ? -1 : 1;
      const sy = settings.gyroInvertY ? -1 : 1;
      this.pyaw += sample.yawDelta * sens * sx;
      this.ppitch = Math.max(-1.1, Math.min(1.1, this.ppitch + sample.pitchDelta * sens * sy));
    });
  }

  private onContextMenu = (e: MouseEvent) => e.preventDefault();

  private onResize = () => {
    if (this.disposed) return;
    const w = this.container.clientWidth || window.innerWidth;
    const h = this.container.clientHeight || window.innerHeight;
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(w, h);
  };

  private onPointerLockChange = () => {
    this.pointerLocked = document.pointerLockElement === this.renderer.domElement;
  };

  private onCanvasPointerDown = (e: PointerEvent) => {
    audio.unlock();
    if (useGameStore.getState().inventoryOpenInRaid) return;
    if (e.button === 2) {
      this.isAds = true;
      return;
    }
    if (e.button === 0) {
      this.dragLooking = true;
      this.lastPointerX = e.clientX;
      this.lastPointerY = e.clientY;
      this.mouseDown = true;
      // Attempt pointer lock on desktop clicks if not touch
      if (e.pointerType === 'mouse' && !this.pointerLocked) {
        try {
          this.renderer.domElement.requestPointerLock?.();
        } catch {
          // fallback to drag-look seamlessly
        }
      }
      this.tryShoot();
    }
  };

  private onPointerMove = (e: PointerEvent) => {
    if (useGameStore.getState().inventoryOpenInRaid) return;
    const settings = useGameStore.getState().save.settings;
    const sens = 0.0024 * settings.sensitivity * (this.isAds ? settings.adsSensitivity : 1.0);
    if (this.pointerLocked) {
      this.pyaw -= e.movementX * sens;
      this.ppitch = Math.max(-1.1, Math.min(1.1, this.ppitch - e.movementY * sens));
    } else if (this.dragLooking) {
      const dx = e.clientX - this.lastPointerX;
      const dy = e.clientY - this.lastPointerY;
      this.lastPointerX = e.clientX;
      this.lastPointerY = e.clientY;
      this.pyaw -= dx * sens * 1.4;
      this.ppitch = Math.max(-1.1, Math.min(1.1, this.ppitch - dy * sens * 1.4));
    }
  };

  private onPointerUp = (e: PointerEvent) => {
    if (e.button === 2) this.isAds = false;
    if (e.button === 0) {
      this.mouseDown = false;
      this.dragLooking = false;
    }
  };

  private onKeyDown = (e: KeyboardEvent) => {
    const code = e.code;
    this.keys.add(code);
    audio.unlock();
    if (useGameStore.getState().inventoryOpenInRaid && code !== 'Tab' && code !== 'KeyB' && code !== 'Escape') {
      return;
    }

    if (code === 'KeyV') this.togglePerspective();
    else if (code === 'KeyC') this.setStance(this.stance === 'crouch' ? 'stand' : 'crouch');
    else if (code === 'KeyZ') this.setStance(this.stance === 'prone' ? 'stand' : 'prone');
    else if (code === 'KeyF') this.toggleFlashlight();
    else if (code === 'KeyR') this.startReload();
    else if (code === 'KeyG') this.throwActiveThrowable();
    else if (code === 'KeyH') this.useMedkit();
    else if (code === 'KeyT') this.activateSkill();
    else if (code === 'KeyE' && this.nearbyPrompt) this.interact();
    else if (code === 'KeyQ') this.peek = this.peek === -1 ? 0 : -1;
    else if (code === 'KeyE' && !this.nearbyPrompt) this.peek = this.peek === 1 ? 0 : 1;
    else if (code === 'Digit1') this.switchWeapon(useGameStore.getState().save.selectedPrimary);
    else if (code === 'Digit2') this.switchWeapon(this.secondaryWeaponId);
    else if (code === 'Digit3') this.activeThrowable = 'flare';
    else if (code === 'Digit4') this.activeThrowable = 'frag';
    else if (code === 'Digit5') this.activeThrowable = 'emp';
    else if (code === 'Tab' || code === 'KeyB') {
      e.preventDefault();
      const s = useGameStore.getState();
      if (!s.inventoryOpenInRaid && document.pointerLockElement) document.exitPointerLock();
      s.setInventoryOpenInRaid(!s.inventoryOpenInRaid);
    }
  };

  private onKeyUp = (e: KeyboardEvent) => {
    this.keys.delete(e.code);
  };

  // === Public controls for HUD buttons ===
  public togglePerspective() {
    this.perspective = this.perspective === 'TPP' ? 'FPP' : 'TPP';
    useGameStore.getState().setPreferredPerspective(this.perspective);
  }

  public setStance(s: Stance) {
    this.stance = s;
  }

  public setPeek(dir: PeekDir) {
    this.peek = this.peek === dir ? 0 : dir;
  }

  public setPeekDirect(dir: PeekDir) {
    this.peek = dir;
  }

  public setAds(active: boolean) {
    this.isAds = active;
  }

  public toggleAds() {
    this.isAds = !this.isAds;
  }

  public jump() {
    if (this.py <= 0.02 && !this.isDbno) {
      this.stance = 'stand';
      this.vy = 5.4;
      audio.playFootstep(this.surfaceType, 0.7);
      this.emitNoise(this.px, this.pz, 10);
    }
  }

  public toggleFlashlight() {
    this.flashlightOn = !this.flashlightOn;
    audio.playFlashlightToggle(this.flashlightOn);
  }

  public switchWeapon(id: WeaponId) {
    if (this.currentWeaponId === id) return;
    this.currentWeaponId = id;
    this.isReloading = false;
    this.reloadTimer = 0;
    this.rebuildFppWeapon();
    this.playerRig.setWeapon(id, this.hasSuppressor, this.hasOptic);
    audio.playReload();
  }

  public setTouchMove(x: number, y: number, sprint = false) {
    this.touchMoveX = x;
    this.touchMoveY = y;
    this.touchSprint = sprint;
  }

  public applyTouchLook(dx: number, dy: number) {
    if (useGameStore.getState().inventoryOpenInRaid) return;
    const settings = useGameStore.getState().save.settings;
    const sens = 0.0036 * settings.sensitivity * (this.isAds ? settings.adsSensitivity : 1.0);
    this.pyaw -= dx * sens;
    this.ppitch = Math.max(-1.1, Math.min(1.1, this.ppitch - dy * sens));
  }

  public setTouchFire(held: boolean) {
    this.touchFireHeld = held;
    if (held) this.tryShoot();
  }

  public startReload() {
    const def = WEAPONS[this.currentWeaponId];
    const maxMag = Math.round(def.magSize * (this.hasExtMag ? 1.25 : 1.0));
    if (this.isReloading || this.ammoMag[this.currentWeaponId] >= maxMag || this.ammoRes[this.currentWeaponId] <= 0) {
      return;
    }
    this.isReloading = true;
    this.reloadTimer = def.reloadMs / 1000;
    audio.playReload();
  }

  public useMedkit() {
    if (this.isDbno && this.selfInjectors > 0) {
      this.selfInjectors--;
      this.isDbno = false;
      this.hp = 45;
      useGameStore.getState().showToast('Self-Injector used — Back in action!');
      audio.playSkillActivate();
      return;
    }
    if (this.medkits <= 0 || this.hp >= this.maxHp) return;
    this.medkits--;
    this.hp = Math.min(this.maxHp, this.hp + 55);
    audio.playLootPickup();
    useGameStore.getState().showToast('Medkit applied (+55 HP)');
  }

  public activateSkill() {
    if (this.skillCooldown > 0) return;
    const ch = CHARACTERS[useGameStore.getState().save.selectedCharacter];
    this.skillCooldown = ch.cooldownSec;
    audio.playSkillActivate();
    const now = performance.now();

    if (ch.id === 'scout') {
      this.pingedEnemiesUntil = now + 4500;
      useGameStore.getState().showToast('Acoustic Pulse active (4s)');
    } else if (ch.id === 'medic') {
      this.hp = Math.min(this.maxHp, this.hp + 40);
      useGameStore.getState().showToast('Stim Injector (+40 HP)');
    } else if (ch.id === 'technician') {
      this.enemies.forEach((en) => {
        if (en.type === 'patrol_drone' && Math.hypot(en.x - this.px, en.z - this.pz) <= 18) {
          en.stunTimer = 4.5;
          en.state = 'STUNNED';
        }
      });
      audio.playEmpZap();
      useGameStore.getState().showToast('Jammer Pulse stunned nearby drones');
    } else if (ch.id === 'vanguard') {
      if (this.deployableCoverMesh) this.scene.remove(this.deployableCoverMesh);
      const mesh = new THREE.Mesh(
        new THREE.BoxGeometry(2.6, 1.15, 0.45),
        new THREE.MeshLambertMaterial({ color: '#64748b', flatShading: true })
      );
      mesh.position.set(this.px - Math.sin(this.pyaw) * 2.2, 0.58, this.pz - Math.cos(this.pyaw) * 2.2);
      mesh.rotation.y = this.pyaw;
      this.scene.add(mesh);
      this.deployableCoverMesh = mesh;
      this.deployableCoverTimer = 20;
      useGameStore.getState().showToast('Deployable Cover placed (20s)');
    } else if (ch.id === 'scavenger') {
      this.lootPingUntil = now + 7000;
      useGameStore.getState().showToast('Loot Ping active (25m)');
    } else if (ch.id === 'marksman') {
      this.focusBreathUntil = now + 6000;
      this.skillActiveTimer = 6;
      useGameStore.getState().showToast('Focus Breath — Zero sway (6s)');
    }
  }

  public throwActiveThrowable() {
    const id = this.activeThrowable;
    if (this.mode !== 'training' && (this.throwableCounts[id] || 0) <= 0) {
      useGameStore.getState().showToast(`No ${THROWABLES[id].shortName} left`);
      return;
    }
    if (this.mode !== 'training') {
      this.throwableCounts[id]--;
    }
    const def = THROWABLES[id];
    const tx = this.px - Math.sin(this.pyaw) * 14;
    const tz = this.pz - Math.cos(this.pyaw) * 14;
    const clamped = resolveCircleAABB(tx, tz, 0.4, 1.0, this.map.colliders, this.map.worldHalf);

    if (id === 'flare') {
      const mesh = new THREE.Mesh(
        new THREE.SphereGeometry(0.18, 8, 8),
        new THREE.MeshBasicMaterial({ color: '#ff6b2c' })
      );
      mesh.position.set(clamped.x, 0.2, clamped.z);
      this.scene.add(mesh);
      const light = new THREE.PointLight('#ff6b2c', 22, 22, 1.4);
      light.position.set(clamped.x, 1.2, clamped.z);
      this.scene.add(light);
      this.flares.push({ id: 'flare_' + Date.now(), x: clamped.x, z: clamped.z, timer: def.durationSec, noiseRadius: def.noiseRadius, mesh, light });
      this.emitNoise(clamped.x, clamped.z, def.noiseRadius);
      audio.playFlashlightToggle(true);
      useGameStore.getState().showToast('Distraction Flare deployed (25m lure)');
    } else if (id === 'frag') {
      audio.playExplosion();
      this.emitNoise(clamped.x, clamped.z, def.noiseRadius);
      this.enemies.forEach((en) => {
        if (en.state === 'DEAD') return;
        const d = Math.hypot(en.x - clamped.x, en.z - clamped.z);
        if (d <= def.radius) {
          const dmg = Math.round(def.damage * (1 - d / (def.radius * 1.2)));
          this.damageEnemy(en, dmg, false, en.x, en.y + 1, en.z);
        }
      });
      useGameStore.getState().showToast('Frag Grenade detonated!');
    } else if (id === 'emp') {
      audio.playEmpZap();
      this.emitNoise(clamped.x, clamped.z, def.noiseRadius);
      this.enemies.forEach((en) => {
        if (en.state === 'DEAD') return;
        const d = Math.hypot(en.x - clamped.x, en.z - clamped.z);
        if (d <= def.radius && en.type === 'patrol_drone') {
          en.stunTimer = def.durationSec;
          en.state = 'STUNNED';
          this.damageEnemy(en, def.damage, true, en.x, en.y + 1, en.z);
        }
      });
      useGameStore.getState().showToast('EMP Pulse — Drones disabled (6s)');
    }
  }

  public interact() {
    // Check terminal hack
    if (!this.terminalHacked && Math.hypot(this.px - this.map.terminal.x, this.pz - this.map.terminal.z) < 3.4) {
      const ch = CHARACTERS[useGameStore.getState().save.selectedCharacter];
      this.terminalProgress = Math.min(1, this.terminalProgress + 0.35 * ch.hackSpeedMult);
      audio.playUiClick();
      if (this.terminalProgress >= 1) {
        this.terminalHacked = true;
        if (this.map.terminal.screenMesh) {
          (this.map.terminal.screenMesh.material as THREE.MeshLambertMaterial).color.set('#34d399');
          (this.map.terminal.screenMesh.material as THREE.MeshLambertMaterial).emissive.set('#34d399');
        }
        useGameStore.getState().showToast('Vault Terminal hacked! Proceed to Zone D Blast Door.');
      }
      return;
    }

    // Check Blast Door holdout lever
    if (
      !this.blastDoorAlarm &&
      !this.mainExtractOpen &&
      Math.hypot(this.px - this.map.mainExtract.x, this.pz - this.map.mainExtract.z) < 6.0
    ) {
      this.blastDoorAlarm = true;
      this.blastDoorTimer = 60;
      this.emitNoise(this.map.mainExtract.x, this.map.mainExtract.z, 75);
      audio.playAlarmBeep();
      // Spawn holdout wave
      for (let i = 0; i < 3; i++) {
        this.spawnEnemy(
          `wave_${Date.now()}_${i}`,
          'echo_stalker',
          18 + i * 10,
          -20,
          [{ x: this.map.mainExtract.x, z: this.map.mainExtract.z }],
          1.0
        );
      }
      useGameStore.getState().showToast('ALERT: Blast Door siren triggered! Hold 60s!');
      return;
    }

    // Check Loot Crates
    for (const ls of this.map.lootSpawns) {
      if (ls.opened) continue;
      if (Math.hypot(this.px - ls.x, this.pz - ls.z) < 3.2) {
        this.openLootCrate(ls);
        return;
      }
    }
  }

  private openLootCrate(ls: LootSpawn) {
    ls.opened = true;
    if (ls.mesh) this.scene.remove(ls.mesh);
    audio.playLootPickup();

    const pool = ls.isRelic
      ? LOOT_TEMPLATES.filter((t) => t.rarity === 'relic' || t.rarity === 'rare')
      : LOOT_TEMPLATES.filter((t) => t.rarity !== 'relic');
    const tpl = pool[Math.floor(Math.random() * pool.length)];
    const item: InventoryItem = {
      ...tpl,
      uid: 'item_' + Date.now() + '_' + Math.random().toString(36).slice(2, 6),
    };

    if (ls.logId && !this.newLogs.includes(ls.logId)) {
      this.newLogs.push(ls.logId);
    }

    if (item.kind === 'med') {
      this.medkits++;
      useGameStore.getState().showToast('Picked up Field Medkit');
    } else if (this.backpack.length < this.maxBackpackSlots) {
      this.backpack.push(item);
      useGameStore.getState().showToast(`Looted ${item.name} (${item.valueCredits} Cr)`);
    } else if (this.lockBox.length < this.maxLockBoxSlots) {
      this.lockBox.push(item);
      useGameStore.getState().showToast(`Backpack full — stored ${item.name} in Lock Box`);
    } else {
      useGameStore.getState().showToast('Backpack & Lock Box full!');
    }
  }

  public moveBackpackToLockBox(uid: string) {
    if (this.lockBox.length >= this.maxLockBoxSlots) return;
    const item = this.backpack.find((i) => i.uid === uid);
    if (!item) return;
    this.backpack = this.backpack.filter((i) => i.uid !== uid);
    this.lockBox.push(item);
    this.pushHudState();
  }

  public moveLockBoxToBackpack(uid: string) {
    if (this.backpack.length >= this.maxBackpackSlots) return;
    const item = this.lockBox.find((i) => i.uid === uid);
    if (!item) return;
    this.lockBox = this.lockBox.filter((i) => i.uid !== uid);
    this.backpack.push(item);
    this.pushHudState();
  }

  public extractFromTraining() {
    if (this.finished) return;
    this.finished = true;
    if (document.pointerLockElement) document.exitPointerLock();
    const res: RaidResult = {
      extracted: true,
      mode: 'training',
      extractType: 'training',
      durationSec: Math.round(this.elapsedSec),
      kills: this.kills,
      headshots: this.headshots,
      creditsEarned: 0,
      coresEarned: 0,
      keptItems: [],
      lockBoxItems: this.lockBox,
      lostItems: [],
      recoveredItems: [],
      recoveryChance: getRecoveryChance(useGameStore.getState().save.workshop.droneRank, useGameStore.getState().save.selectedCharacter),
      newLogs: [],
    };
    useGameStore.getState().applyRaidOutcome(res, this.throwableCounts, this.medkits, this.selfInjectors, this.armor);
  }

  private tryShoot() {
    if (this.isDbno || this.isReloading || this.fireCooldown > 0) return;
    const def = WEAPONS[this.currentWeaponId];
    if (this.ammoMag[this.currentWeaponId] <= 0) {
      this.startReload();
      return;
    }

    this.ammoMag[this.currentWeaponId]--;
    this.fireCooldown = def.fireRateMs / 1000;
    const suppressed = this.hasSuppressor || def.defaultSuppressed;
    audio.playGunshot(suppressed, def.category);

    const gunshotNoise = suppressed ? def.suppressedNoiseRadius : def.noiseRadius;
    this.currentNoiseRadius = Math.max(this.currentNoiseRadius, gunshotNoise);
    this.emitNoise(this.px, this.pz, gunshotNoise);

    // Recoil kick
    const ch = CHARACTERS[useGameStore.getState().save.selectedCharacter];
    const crouchRecoil = this.stance === 'crouch' && ch.id === 'vanguard' ? 0.65 : this.stance === 'crouch' ? 0.8 : 1.0;
    this.recoilKick = Math.min(0.18, this.recoilKick + def.recoil * crouchRecoil);
    this.ppitch = Math.min(1.1, this.ppitch + def.recoil * 0.28 * crouchRecoil);

    const focusActive = performance.now() < this.focusBreathUntil;
    const spreadBase = this.isAds ? def.spreadAds : def.spreadHip;
    const stanceSpread = this.stance === 'crouch' ? 0.75 : this.stance === 'prone' ? 0.58 : 1.0;
    const spread = focusActive ? spreadBase * 0.25 : spreadBase * stanceSpread;

    const camOrigin = new THREE.Vector3();
    const camDir = new THREE.Vector3();
    this.camera.getWorldPosition(camOrigin);
    this.camera.getWorldDirection(camDir);

    let hitSomething = false;
    let hitWeak = false;
    let hitKill = false;

    for (let p = 0; p < def.pellets; p++) {
      const dir = camDir.clone();
      dir.x += (Math.random() - 0.5) * spread * 2;
      dir.y += (Math.random() - 0.5) * spread * 2;
      dir.z += (Math.random() - 0.5) * spread * 2;
      dir.normalize();

      const wallHit = raycastWorld(camOrigin.x, camOrigin.y, camOrigin.z, dir.x, dir.y, dir.z, def.range, this.map.colliders);
      let maxT = wallHit ? wallHit.t : def.range;

      // Check training dummies
      let bestDummy: { dummy: DummyEntity; t: number; weak: boolean } | null = null;
      for (const d of this.dummies) {
        const tHead = raycastSphere(camOrigin.x, camOrigin.y, camOrigin.z, dir.x, dir.y, dir.z, d.x, 1.78, d.z, 0.24, maxT);
        if (tHead !== null && (!bestDummy || tHead < bestDummy.t)) {
          bestDummy = { dummy: d, t: tHead, weak: true };
          maxT = tHead;
        }
        const tBody = raycastSphere(camOrigin.x, camOrigin.y, camOrigin.z, dir.x, dir.y, dir.z, d.x, 1.25, d.z, 0.42, maxT);
        if (tBody !== null && (!bestDummy || tBody < bestDummy.t)) {
          bestDummy = { dummy: d, t: tBody, weak: false };
          maxT = tBody;
        }
      }

      // Check enemies
      let bestEnemy: { enemy: EnemyEntity; t: number; weak: boolean } | null = null;
      for (const en of this.enemies) {
        if (en.state === 'DEAD') continue;
        const headY = en.type === 'patrol_drone' ? 2.0 : en.type === 'tunnel_lurker' ? 0.9 : 1.65;
        const bodyY = en.type === 'patrol_drone' ? 2.0 : en.type === 'tunnel_lurker' ? 0.65 : 1.05;
        const coreOffX = en.type === 'patrol_drone' ? Math.sin(en.yaw) * 0.56 : 0;
        const coreOffZ = en.type === 'patrol_drone' ? Math.cos(en.yaw) * 0.56 : 0;

        const tWeak = raycastSphere(
          camOrigin.x, camOrigin.y, camOrigin.z,
          dir.x, dir.y, dir.z,
          en.x + coreOffX, headY, en.z + coreOffZ,
          en.type === 'patrol_drone' ? 0.32 : 0.3,
          maxT
        );
        if (tWeak !== null && (!bestEnemy || tWeak < bestEnemy.t)) {
          bestEnemy = { enemy: en, t: tWeak, weak: true };
          maxT = tWeak;
          bestDummy = null;
        } else {
          const tBody = raycastSphere(
            camOrigin.x, camOrigin.y, camOrigin.z,
            dir.x, dir.y, dir.z,
            en.x, bodyY, en.z,
            en.type === 'patrol_drone' ? 0.68 : 0.52,
            maxT
          );
          if (tBody !== null && (!bestEnemy || tBody < bestEnemy.t)) {
            bestEnemy = { enemy: en, t: tBody, weak: false };
            maxT = tBody;
            bestDummy = null;
          }
        }
      }

      const endPos = camOrigin.clone().addScaledVector(dir, maxT);
      if (p === 0) {
        const startPos = camOrigin.clone().add(new THREE.Vector3(0, -0.1, 0)).addScaledVector(dir, 0.8);
        this.spawnTracer(startPos, endPos, suppressed ? '#38bdf8' : '#fbbf24');
      }

      if (bestEnemy) {
        const en = bestEnemy.enemy;
        const weakBonus = bestEnemy.weak ? def.headshotMult + (def.category === 'Marksman' ? ch.weakPointBonus : 0) : 1.0;
        const droneArmorMit = en.type === 'patrol_drone' && !bestEnemy.weak ? 0.5 : 1.0;
        const dmg = Math.round(def.damage * weakBonus * droneArmorMit);
        const killed = this.damageEnemy(en, dmg, bestEnemy.weak, endPos.x, endPos.y, endPos.z);
        hitSomething = true;
        hitWeak = hitWeak || bestEnemy.weak;
        hitKill = hitKill || killed;
      } else if (bestDummy) {
        const dmg = Math.round(def.damage * (bestDummy.weak ? def.headshotMult : 1.0));
        this.damageDealt += dmg;
        this.spawnFloatingDamage(dmg, bestDummy.weak, endPos.x, endPos.y, endPos.z);
        hitSomething = true;
        hitWeak = hitWeak || bestDummy.weak;
      }
    }

    if (hitSomething) {
      this.hitMarker = hitKill ? 'kill' : hitWeak ? 'weak' : 'normal';
      this.hitMarkerTimer = 0.2;
      audio.playHitMarker(hitWeak, hitKill);
    }
  }

  private damageEnemy(en: EnemyEntity, amount: number, weak: boolean, wx: number, wy: number, wz: number): boolean {
    if (en.state === 'DEAD') return false;
    en.hp -= amount;
    this.damageDealt += amount;
    this.spawnFloatingDamage(amount, weak, wx, wy, wz);

    if (en.hp <= 0) {
      en.state = 'DEAD';
      this.kills++;
      if (weak) this.headshots++;
      this.scene.remove(en.rig.root);
      return true;
    }

    if (en.state !== 'STUNNED') {
      en.state = 'COMBAT';
      en.targetX = this.px;
      en.targetZ = this.pz;
      en.searchTimer = 12;
      // Tunnel Lurker briefly retreats around corners if wounded below 45%
      if (en.type === 'tunnel_lurker' && en.hp < en.maxHp * 0.45) {
        en.targetX = en.x + (en.x - this.px) * 0.6;
        en.targetZ = en.z + (en.z - this.pz) * 0.6;
      }
    }
    return false;
  }

  private spawnTracer(start: THREE.Vector3, end: THREE.Vector3, color: string) {
    const geo = new THREE.BufferGeometry().setFromPoints([start, end]);
    const mat = new THREE.LineBasicMaterial({ color, transparent: true, opacity: 0.78 });
    const line = new THREE.Line(geo, mat);
    this.scene.add(line);
    this.tracers.push({ mesh: line, life: 0.065 });
  }

  private spawnFloatingDamage(amount: number, weakPoint: boolean, wx: number, wy: number, wz: number) {
    const proj = new THREE.Vector3(wx, wy, wz).project(this.camera);
    if (proj.z > 1) return;
    const screenX = (proj.x * 0.5 + 0.5) * 100;
    const screenY = (-proj.y * 0.5 + 0.5) * 100;
    this.floatingDamages.push({
      id: 'fd_' + Math.random().toString(36).slice(2, 8),
      amount,
      weakPoint,
      screenX: Math.max(10, Math.min(90, screenX + (Math.random() - 0.5) * 3)),
      screenY: Math.max(10, Math.min(90, screenY)),
      createdAt: performance.now(),
    });
    if (this.floatingDamages.length > 8) this.floatingDamages.shift();
  }

  private emitNoise(nx: number, nz: number, radius: number) {
    if (radius < 4) return;
    for (const en of this.enemies) {
      if (en.state === 'DEAD' || en.state === 'STUNNED') continue;
      const dist = Math.hypot(en.x - nx, en.z - nz);
      if (dist <= radius * en.hearingMult) {
        en.targetX = nx;
        en.targetZ = nz;
        if (en.state === 'PATROL' || en.state === 'RETURN' || en.state === 'SEARCH') {
          en.state = 'SUSPICIOUS';
          en.searchTimer = 12;
          if (en.type === 'echo_stalker') audio.playStalkerAlert();
        }
      }
    }
  }

  private updateAI(dt: number) {
    const now = performance.now();
    for (const en of this.enemies) {
      if (en.state === 'DEAD') continue;

      if (en.stunTimer > 0) {
        en.stunTimer -= dt;
        en.state = 'STUNNED';
        (en.rig.statusLight.material as THREE.MeshLambertMaterial).emissive.set('#38bdf8');
        if (en.rig.laserCone) en.rig.laserCone.visible = false;
        if (en.stunTimer <= 0) {
          en.state = 'SEARCH';
          en.searchTimer = 6;
          if (en.rig.laserCone) en.rig.laserCone.visible = true;
        }
        continue;
      }

      const dx = this.px - en.x;
      const dz = this.pz - en.z;
      const distToPlayer = Math.hypot(dx, dz);

      // Visual Detection (Flashlight OFF reduces enemy visual detection by 65%)
      const flashMult = this.flashlightOn ? 1.0 : 0.35;
      const stanceVisMult = this.stance === 'prone' ? 0.55 : this.stance === 'crouch' ? 0.8 : 1.0;
      const effVision = en.visionRange * flashMult * stanceVisMult;
      const canSee =
        distToPlayer <= effVision &&
        hasLineOfSight(en.x, en.type === 'patrol_drone' ? 2.0 : 1.2, en.z, this.px, 1.1, this.pz, this.map.colliders);

      if (canSee) {
        if (en.type === 'patrol_drone' && en.state !== 'COMBAT') {
          en.lockTimer += dt;
          if (en.lockTimer >= 1.2) {
            en.state = 'COMBAT';
            en.targetX = this.px;
            en.targetZ = this.pz;
            en.searchTimer = 12;
            audio.playDroneLockChime();
            // Alert nearby enemies within 15m
            this.enemies.forEach((ally) => {
              if (ally.id !== en.id && ally.state !== 'DEAD' && Math.hypot(ally.x - en.x, ally.z - en.z) <= 15) {
                ally.state = 'SUSPICIOUS';
                ally.targetX = this.px;
                ally.targetZ = this.pz;
              }
            });
          }
        } else {
          en.state = 'COMBAT';
          en.targetX = this.px;
          en.targetZ = this.pz;
          en.searchTimer = 12;
        }
      } else {
        en.lockTimer = Math.max(0, en.lockTimer - dt);
      }

      // Check active flares (Echo Stalkers prioritize flares!)
      if (en.type === 'echo_stalker') {
        for (const fl of this.flares) {
          if (Math.hypot(en.x - fl.x, en.z - fl.z) <= fl.noiseRadius * en.hearingMult) {
            en.targetX = fl.x;
            en.targetZ = fl.z;
            if (en.state !== 'COMBAT' || distToPlayer > 7) {
              en.state = 'SUSPICIOUS';
            }
          }
        }
      }

      // FSM Movement
      let destX = en.x;
      let destZ = en.z;
      let speed = en.moveSpeed * 0.55;

      if (en.state === 'PATROL') {
        const pt = en.patrolPoints[en.patrolIndex % en.patrolPoints.length];
        destX = pt.x;
        destZ = pt.z;
        if (Math.hypot(destX - en.x, destZ - en.z) < 1.2) {
          en.patrolIndex = (en.patrolIndex + 1) % en.patrolPoints.length;
        }
        (en.rig.statusLight.material as THREE.MeshLambertMaterial).emissive.set('#475569');
      } else if (en.state === 'SUSPICIOUS') {
        destX = en.targetX;
        destZ = en.targetZ;
        speed = en.moveSpeed * 0.85;
        en.searchTimer -= dt;
        if (Math.hypot(destX - en.x, destZ - en.z) < 1.6 || en.searchTimer <= 0) {
          en.state = 'SEARCH';
          en.searchTimer = 12;
        }
        (en.rig.statusLight.material as THREE.MeshLambertMaterial).emissive.set('#f59e0b');
      } else if (en.state === 'COMBAT') {
        destX = en.targetX;
        destZ = en.targetZ;
        speed = en.moveSpeed * 1.15;
        en.searchTimer -= dt;
        if (!canSee && en.searchTimer <= 0) {
          en.state = 'SEARCH';
          en.searchTimer = 12;
        }
        (en.rig.statusLight.material as THREE.MeshLambertMaterial).emissive.set('#ef4444');
      } else if (en.state === 'SEARCH') {
        en.searchTimer -= dt;
        en.yaw += dt * 1.4;
        if (en.searchTimer <= 0) en.state = 'PATROL';
        (en.rig.statusLight.material as THREE.MeshLambertMaterial).emissive.set('#facc15');
      }

      if (en.state !== 'SEARCH') {
        const mdx = destX - en.x;
        const mdz = destZ - en.z;
        const mdist = Math.hypot(mdx, mdz);
        if (mdist > 0.6) {
          const step = Math.min(mdist, speed * dt);
          const nx = en.x + (mdx / mdist) * step;
          const nz = en.z + (mdz / mdist) * step;
          const res = resolveCircleAABB(nx, nz, 0.5, 1.5, this.map.colliders, this.map.worldHalf);
          en.x = res.x;
          en.z = res.z;
          en.yaw = Math.atan2(-mdx, -mdz);
        }
      }

      en.rig.root.position.set(en.x, 0, en.z);
      en.rig.root.rotation.y = en.yaw;
      if (en.rig.laserCone) {
        const mat = en.rig.laserCone.material as THREE.MeshBasicMaterial;
        mat.color.set(en.state === 'COMBAT' ? '#ef4444' : en.state === 'SUSPICIOUS' ? '#f97316' : '#f59e0b');
        mat.opacity = en.state === 'COMBAT' ? 0.24 : 0.14;
      }

      // Enemy attacks
      en.attackCooldown = Math.max(0, en.attackCooldown - dt);
      const attackRange = en.type === 'patrol_drone' ? 14 : 2.3;
      if (en.state === 'COMBAT' && distToPlayer <= attackRange && en.attackCooldown <= 0 && !this.isDbno) {
        if (en.type === 'patrol_drone' && canSee) {
          en.attackCooldown = 1.1;
          this.applyDamageToPlayer(14);
          this.spawnTracer(new THREE.Vector3(en.x, 2.0, en.z), new THREE.Vector3(this.px, 1.1, this.pz), '#ef4444');
        } else if (en.type !== 'patrol_drone') {
          en.attackCooldown = 1.0;
          this.applyDamageToPlayer(en.type === 'echo_stalker' ? 22 : 18);
          audio.playStalkerAlert();
        }
      }

      // Animate bob / limbs
      if (en.type === 'patrol_drone') {
        en.rig.body.position.y = Math.sin(now * 0.004 + en.x) * 0.14;
      } else if (en.rig.limbL && en.rig.limbR) {
        const swing = en.state === 'COMBAT' ? Math.sin(now * 0.014) * 0.45 : Math.sin(now * 0.005) * 0.2;
        en.rig.limbL.rotation.x = -0.35 + swing;
        en.rig.limbR.rotation.x = -0.35 - swing;
      }
    }
  }

  private applyDamageToPlayer(rawDamage: number) {
    if (this.mode === 'training') return;
    const tier = useGameStore.getState().save.armorTier;
    const mitigation = this.armor > 0 ? ARMORS[tier].mitigation : 0;
    const finalDmg = Math.max(3, Math.round(rawDamage * (1 - mitigation)));
    if (this.armor > 0) {
      this.armor = Math.max(0, this.armor - Math.round(rawDamage * 0.45));
    }
    this.hp = Math.max(0, this.hp - finalDmg);
    this.damageFlash = 0.75;

    if (this.hp <= 0) {
      if (!this.isDbno && this.selfInjectors > 0) {
        this.isDbno = true;
        this.dbnoTimer = 45;
        useGameStore.getState().showToast('DOWNED! Press H or tap Self-Injector to revive!');
      } else {
        this.finishRaid(false, 'kia');
      }
    }
  }

  private finishRaid(extracted: boolean, extractType: 'early' | 'main' | 'training' | 'kia') {
    if (this.finished) return;
    this.finished = true;
    if (document.pointerLockElement) document.exitPointerLock();

    const save = useGameStore.getState().save;
    const recoveryChance = getRecoveryChance(save.workshop.droneRank, save.selectedCharacter);

    let creditsEarned = 0;
    let coresEarned = 0;
    const keptItems: InventoryItem[] = [];
    const lostItems: InventoryItem[] = [];
    const recoveredItems: InventoryItem[] = [];

    if (extracted) {
      this.backpack.forEach((it) => {
        keptItems.push(it);
        if (it.valueCores) coresEarned += it.valueCores;
      });
      creditsEarned = 180 + this.kills * 45 + (extractType === 'main' ? 350 : 120);
      coresEarned += extractType === 'main' ? 2 : 1;
    } else {
      // KIA: Lock Box survives 100%, backpack rolls Recovery Drone probability
      this.backpack.forEach((it) => {
        if (Math.random() <= recoveryChance) {
          recoveredItems.push(it);
        } else {
          lostItems.push(it);
        }
      });
      creditsEarned = Math.round(this.kills * 25);
    }

    const res: RaidResult = {
      extracted,
      mode: this.mode,
      extractType,
      durationSec: Math.round(this.elapsedSec),
      kills: this.kills,
      headshots: this.headshots,
      creditsEarned,
      coresEarned,
      keptItems,
      lockBoxItems: this.lockBox,
      lostItems,
      recoveredItems,
      recoveryChance,
      newLogs: this.newLogs,
    };
    useGameStore.getState().applyRaidOutcome(res, this.throwableCounts, this.medkits, this.selfInjectors, this.armor);
  }

  private loop = (now: number) => {
    if (this.disposed || this.finished) return;
    this.rafId = requestAnimationFrame(this.loop);
    const dt = Math.min(0.05, (now - this.lastFrame) / 1000);
    this.lastFrame = now;
    this.elapsedSec += dt;

    const invOpen = useGameStore.getState().inventoryOpenInRaid;
    const ch = CHARACTERS[useGameStore.getState().save.selectedCharacter];

    // Timers
    if (this.fireCooldown > 0) this.fireCooldown -= dt;
    if (this.skillCooldown > 0) this.skillCooldown = Math.max(0, this.skillCooldown - dt);
    if (this.skillActiveTimer > 0) this.skillActiveTimer = Math.max(0, this.skillActiveTimer - dt);
    if (this.hitMarkerTimer > 0) {
      this.hitMarkerTimer -= dt;
      if (this.hitMarkerTimer <= 0) this.hitMarker = 'none';
    }
    if (this.damageFlash > 0) this.damageFlash = Math.max(0, this.damageFlash - dt * 2.2);
    this.recoilKick = Math.max(0, this.recoilKick - dt * 0.45);

    if (this.deployableCoverTimer > 0) {
      this.deployableCoverTimer -= dt;
      if (this.deployableCoverTimer <= 0 && this.deployableCoverMesh) {
        this.scene.remove(this.deployableCoverMesh);
        this.deployableCoverMesh = null;
      }
    }

    if (this.isDbno) {
      this.dbnoTimer -= dt;
      if (this.dbnoTimer <= 0) {
        this.finishRaid(false, 'kia');
        return;
      }
    }

    // Match timer & Extraction Gates
    if (this.mode !== 'training') {
      this.matchTimeRemaining = Math.max(0, this.matchTimeRemaining - dt);
      if (this.matchTimeRemaining <= 0) {
        this.finishRaid(false, 'kia');
        return;
      }
      // Early extraction opens immediately in Free Scavenge or after 45s in Story for fast testing
      if (this.mode === 'scavenge' || this.elapsedSec >= 45) {
        this.earlyExtractOpen = true;
      }
      if (this.blastDoorAlarm) {
        this.blastDoorTimer = Math.max(0, this.blastDoorTimer - dt);
        this.alarmBeepTimer -= dt;
        if (this.alarmBeepTimer <= 0) {
          this.alarmBeepTimer = 2.0;
          audio.playAlarmBeep();
        }
        if (this.blastDoorTimer <= 0) {
          this.blastDoorAlarm = false;
          this.mainExtractOpen = true;
          if (this.map.mainExtract.doorMesh) {
            this.map.mainExtract.doorMesh.position.y = 6.8;
          }
          if (this.map.mainExtract.beacon) {
            (this.map.mainExtract.beacon.material as THREE.MeshBasicMaterial).color.set('#34d399');
          }
          useGameStore.getState().showToast('BLAST DOOR OPEN! Enter Extraction Zone for 8s!');
        }
      }
    }

    // Reloading
    if (this.isReloading) {
      this.reloadTimer -= dt;
      if (this.reloadTimer <= 0) {
        this.isReloading = false;
        const def = WEAPONS[this.currentWeaponId];
        const maxMag = Math.round(def.magSize * (this.hasExtMag ? 1.25 : 1.0));
        const needed = maxMag - this.ammoMag[this.currentWeaponId];
        const take = Math.min(needed, this.ammoRes[this.currentWeaponId]);
        this.ammoMag[this.currentWeaponId] += take;
        if (this.mode !== 'training') {
          this.ammoRes[this.currentWeaponId] -= take;
        }
      }
    }

    // Continuous auto-fire
    const def = WEAPONS[this.currentWeaponId];
    if (!invOpen && (this.mouseDown || this.touchFireHeld) && def.auto) {
      this.tryShoot();
    }

    // Movement
    let fwd = 0;
    let strafe = 0;
    if (!invOpen) {
      if (this.keys.has('KeyW') || this.keys.has('ArrowUp')) fwd += 1;
      if (this.keys.has('KeyS') || this.keys.has('ArrowDown')) fwd -= 1;
      if (this.keys.has('KeyD') || this.keys.has('ArrowRight')) strafe += 1;
      if (this.keys.has('KeyA') || this.keys.has('ArrowLeft')) strafe -= 1;
      fwd += -this.touchMoveY;
      strafe += this.touchMoveX;
    }

    const moving = Math.hypot(fwd, strafe) > 0.08;
    const encumbrance = Math.min(1, this.backpack.length / Math.max(1, this.maxBackpackSlots));
    const wantSprint = (this.keys.has('ShiftLeft') || this.keys.has('ShiftRight')) && fwd > 0.1 && this.stance === 'stand' && !this.isAds && !this.isDbno;
    const isSprinting = wantSprint && this.stamina > 2;

    if (isSprinting && moving) {
      this.stamina = Math.max(0, this.stamina - (15 + encumbrance * 5) * dt);
    } else {
      this.stamina = Math.min(this.maxStamina, this.stamina + 14 * dt);
    }

    const stanceSpeed =
      this.isDbno ? 0.25 : this.stance === 'prone' ? 0.25 : this.stance === 'crouch' ? 0.5 : isSprinting ? 1.55 * (1 - encumbrance * 0.15) : 1.0;
    const peekSpeed = this.peek !== 0 ? 0.72 : 1.0;
    const speed = 5.4 * stanceSpeed * peekSpeed;

    if (moving) {
      const len = Math.max(1, Math.hypot(fwd, strafe));
      const nf = fwd / len;
      const ns = strafe / len;
      const mx = (-Math.sin(this.pyaw) * nf + Math.cos(this.pyaw) * ns) * speed * dt;
      const mz = (-Math.cos(this.pyaw) * nf - Math.sin(this.pyaw) * ns) * speed * dt;
      const res = resolveCircleAABB(this.px + mx, this.pz + mz, 0.42, 1.5, this.map.colliders, this.map.worldHalf);
      this.px = res.x;
      this.pz = res.z;
    }

    // Check puddle surface
    let inPuddle = false;
    for (const p of this.map.puddles) {
      const ex = (this.px - p.x) / p.rx;
      const ez = (this.pz - p.z) / p.rz;
      if (ex * ex + ez * ez <= 1.0) {
        inPuddle = true;
        break;
      }
    }
    this.surfaceType = inPuddle ? 'puddle' : 'concrete';

    // Acoustic Ring Formula: R_noise = R_base * M_surface * M_role
    const rBase = !moving ? 1.0 : this.stance === 'prone' ? 1.5 : this.stance === 'crouch' ? 3.0 : isSprinting ? 18.0 : 8.0;
    const surfaceMult = this.surfaceType === 'puddle' ? 1.4 : 1.0;
    const targetNoise = rBase * surfaceMult * ch.noiseMult;
    this.currentNoiseRadius = Math.max(targetNoise, this.currentNoiseRadius - dt * 18);

    if (moving) {
      this.stepTimer -= dt;
      this.footstepBurstTimer -= dt;
      if (this.stepTimer <= 0) {
        this.stepTimer = isSprinting ? 0.28 : this.stance === 'crouch' ? 0.56 : 0.42;
        audio.playFootstep(this.surfaceType, this.currentNoiseRadius / 20);
      }
      if (this.footstepBurstTimer <= 0) {
        this.footstepBurstTimer = 0.25;
        this.emitNoise(this.px, this.pz, targetNoise);
      }
    }

    // Prompts & Extraction Zones
    this.nearbyPrompt = null;
    if (!this.terminalHacked && Math.hypot(this.px - this.map.terminal.x, this.pz - this.map.terminal.z) < 3.4) {
      this.nearbyPrompt = 'Press E — Hack Vault Terminal';
    } else if (!this.blastDoorAlarm && !this.mainExtractOpen && Math.hypot(this.px - this.map.mainExtract.x, this.pz - this.map.mainExtract.z) < 6.0) {
      this.nearbyPrompt = this.terminalHacked ? 'Press E — Trigger Blast Door (60s Holdout)' : 'Press E — Force Blast Door (60s Holdout)';
    } else {
      for (const ls of this.map.lootSpawns) {
        if (!ls.opened && Math.hypot(this.px - ls.x, this.pz - ls.z) < 3.2) {
          this.nearbyPrompt = `Press E — Open ${ls.isRelic ? 'Relic Vault Crate' : 'Supply Crate'}`;
          break;
        }
      }
    }

    this.extractLabel = null;
    if (this.mode !== 'training') {
      const inEarly = this.earlyExtractOpen && Math.hypot(this.px - this.map.earlyExtract.x, this.pz - this.map.earlyExtract.z) <= this.map.earlyExtract.radius;
      const inMain = this.mainExtractOpen && Math.hypot(this.px - this.map.mainExtract.x, this.pz - this.map.mainExtract.z) <= this.map.mainExtract.radius;
      if (inMain) {
        this.extractLabel = 'MAIN EXTRACTION';
        this.extractProgress += dt;
        if (this.extractProgress >= 8) {
          this.finishRaid(true, 'main');
          return;
        }
      } else if (inEarly) {
        this.extractLabel = 'EARLY EXTRACTION';
        this.extractProgress += dt;
        if (this.extractProgress >= 8) {
          this.finishRaid(true, 'early');
          return;
        }
      } else {
        this.extractProgress = 0;
      }
    }

    // Update camera (Dual FPP / TPP with spring-arm wall collision & mobile landscape framing)
    const eyeY = (this.isDbno ? 0.6 : this.stance === 'prone' ? 0.52 : this.stance === 'crouch' ? 1.12 : 1.62) + this.py;
    const aspectBoost = Math.max(0, (this.camera.aspect - 1.78) * 6);
    const targetFov = this.isAds ? def.adsFov : Math.min(84, 72 + aspectBoost);
    this.camera.fov += (targetFov - this.camera.fov) * Math.min(1, dt * 12);
    this.camera.updateProjectionMatrix();

    const peekOffset = this.peek * 0.55;
    const rightX = Math.cos(this.pyaw);
    const rightZ = -Math.sin(this.pyaw);
    const fwdX = -Math.sin(this.pyaw);
    const fwdZ = -Math.cos(this.pyaw);

    if (this.perspective === 'FPP' || this.isAds) {
      this.camera.position.set(this.px + rightX * peekOffset, eyeY, this.pz + rightZ * peekOffset);
      this.playerRig.root.visible = false;
      this.fppGroup.visible = true;
      if (this.fppWeaponMesh) {
        this.fppWeaponMesh.position.set(
          this.isAds ? 0 : 0.24,
          this.isAds ? -0.15 : -0.22,
          -0.42 + this.recoilKick
        );
      }
    } else {
      this.playerRig.root.visible = true;
      this.fppGroup.visible = false;
      // Offset right so operator sits in the lower-left third above the slim vitals bar
      const shoulderSide = this.peek === -1 ? -0.68 : 0.68;
      const idealDist = 3.05;
      const idealX = this.px + rightX * shoulderSide - fwdX * idealDist;
      const idealY = eyeY + 0.52 - this.ppitch * 0.95;
      const idealZ = this.pz + rightZ * shoulderSide - fwdZ * idealDist;

      const ddx = idealX - this.px;
      const ddy = idealY - eyeY;
      const ddz = idealZ - this.pz;
      const dlen = Math.hypot(ddx, ddy, ddz) || 1;
      const camHit = raycastWorld(
        this.px,
        eyeY,
        this.pz,
        ddx / dlen,
        ddy / dlen,
        ddz / dlen,
        dlen,
        this.map.colliders
      );
      if (camHit) {
        this.camera.position.set(
          camHit.x - ddx * 0.08,
          Math.max(0.55, camHit.y),
          camHit.z - ddz * 0.08
        );
      } else {
        this.camera.position.set(idealX, Math.max(0.75, idealY), idealZ);
      }
    }

    this.camera.rotation.order = 'YXZ';
    this.camera.rotation.y = this.pyaw;
    this.camera.rotation.x = this.ppitch + (this.perspective === 'TPP' && !this.isAds ? -0.06 : 0);
    this.camera.rotation.z = -this.peek * 0.12;

    this.flashlight.intensity = this.flashlightOn ? 32 : 0;

    // Update player TPP mesh
    this.playerRig.root.position.set(this.px, this.py, this.pz);
    this.playerRig.root.rotation.y = this.pyaw;
    this.playerRig.torso.rotation.z = -this.peek * 0.36;
    this.playerRig.torso.position.y = this.stance === 'prone' ? 0.25 : this.stance === 'crouch' ? 0.52 : 0.75;
    this.playerRig.legL.rotation.x = moving ? Math.sin(now * 0.011) * 0.45 : 0;
    this.playerRig.legR.rotation.x = moving ? -Math.sin(now * 0.011) * 0.45 : 0;

    // Update dummies
    for (const d of this.dummies) {
      if (d.moving) {
        d.x = d.baseX + Math.sin(now * 0.0014 + d.phase) * d.range;
        d.mesh.position.x = d.x;
      }
    }

    // Update flares
    for (let i = this.flares.length - 1; i >= 0; i--) {
      const fl = this.flares[i];
      fl.timer -= dt;
      fl.light.intensity = 18 + Math.sin(now * 0.03) * 6;
      if (fl.timer <= 0) {
        this.scene.remove(fl.mesh);
        this.scene.remove(fl.light);
        this.flares.splice(i, 1);
      }
    }

    // Update tracers
    for (let i = this.tracers.length - 1; i >= 0; i--) {
      this.tracers[i].life -= dt;
      if (this.tracers[i].life <= 0) {
        this.scene.remove(this.tracers[i].mesh);
        this.tracers.splice(i, 1);
      }
    }

    // Prune old floating damages
    this.floatingDamages = this.floatingDamages.filter((fd) => now - fd.createdAt < 750);

    // 10 Hz AI Tick
    this.aiTickAccum += dt;
    if (this.aiTickAccum >= 0.1) {
      this.updateAI(this.aiTickAccum);
      this.aiTickAccum = 0;
    }

    // 20 Hz HUD sync to Zustand
    this.hudSyncAccum += dt;
    if (this.hudSyncAccum >= 0.05) {
      this.pushHudState();
      this.hudSyncAccum = 0;
    }

    this.renderer.render(this.scene, this.camera);
  };

  private getZoneName(): string {
    if (this.mode === 'training') return 'Training Ground — Range 01';
    if (this.pz >= 17) return 'Zone A — Outer Rain Street';
    if (this.pz >= -16) return 'Zone B — Metro Concourse';
    if (this.px < 0) return 'Zone C — Maintenance Vault';
    return 'Zone D — Blast Door Holdout';
  }

  private pushHudState() {
    const now = performance.now();
    const blips: MinimapBlip[] = [];
    const pingAll = now < this.pingedEnemiesUntil;
    const pingLoot = now < this.lootPingUntil;

    let alertStatus: 'clear' | 'suspicious' | 'combat' = 'clear';
    for (const en of this.enemies) {
      if (en.state === 'DEAD') continue;
      if (en.state === 'COMBAT') alertStatus = 'combat';
      else if (en.state === 'SUSPICIOUS' && alertStatus === 'clear') alertStatus = 'suspicious';
      const dist = Math.hypot(en.x - this.px, en.z - this.pz);
      if (pingAll || dist <= 26 || en.state === 'COMBAT' || en.state === 'SUSPICIOUS') {
        blips.push({
          id: en.id,
          x: en.x,
          z: en.z,
          type: en.type === 'patrol_drone' ? 'drone' : 'enemy',
          state: en.state,
          yaw: en.yaw,
        });
      }
    }

    for (const ls of this.map.lootSpawns) {
      if (ls.opened) continue;
      if (pingLoot || Math.hypot(ls.x - this.px, ls.z - this.pz) <= 22) {
        blips.push({ id: ls.id, x: ls.x, z: ls.z, type: 'loot' });
      }
    }
    for (const fl of this.flares) {
      blips.push({ id: fl.id, x: fl.x, z: fl.z, type: 'flare' });
    }
    if (this.mode !== 'training') {
      blips.push({ id: 'ex_e', x: this.map.earlyExtract.x, z: this.map.earlyExtract.z, type: 'extract_early', label: 'E' });
      blips.push({ id: 'ex_m', x: this.map.mainExtract.x, z: this.map.mainExtract.z, type: 'extract_main', label: 'M' });
      if (!this.terminalHacked) {
        blips.push({ id: 'term', x: this.map.terminal.x, z: this.map.terminal.z, type: 'terminal', label: 'T' });
      }
    } else {
      for (const d of this.dummies) {
        blips.push({ id: d.id, x: d.x, z: d.z, type: 'dummy' });
      }
    }

    const def = WEAPONS[this.currentWeaponId];
    const lootValue = this.backpack.reduce((acc, i) => acc + i.valueCredits, 0);
    const coresCollected = this.backpack.reduce((acc, i) => acc + (i.valueCores || 0), 0);

    useGameStore.getState().updateHud({
      hp: Math.round(this.hp),
      maxHp: this.maxHp,
      armor: Math.round(this.armor),
      maxArmor: this.maxArmor,
      stamina: Math.round(this.stamina),
      maxStamina: this.maxStamina,
      stance: this.stance,
      peek: this.peek,
      perspective: this.perspective,
      isAds: this.isAds,
      flashlightOn: this.flashlightOn,
      surfaceType: this.surfaceType,
      noiseRadius: Math.round(this.currentNoiseRadius * 10) / 10,
      currentWeaponId: this.currentWeaponId,
      ammoInMag: this.ammoMag[this.currentWeaponId],
      reserveAmmo: this.ammoRes[this.currentWeaponId],
      isReloading: this.isReloading,
      reloadProgress: this.isReloading ? Math.max(0, 1 - this.reloadTimer / (def.reloadMs / 1000)) : 0,
      activeThrowable: this.activeThrowable,
      throwableCounts: { ...this.throwableCounts },
      medkits: this.medkits,
      selfInjectors: this.selfInjectors,
      isDbno: this.isDbno,
      dbnoTimer: Math.ceil(this.dbnoTimer),
      skillCooldown: Math.ceil(this.skillCooldown),
      skillMaxCooldown: this.skillMaxCooldown,
      skillActiveTimer: this.skillActiveTimer,
      matchTimeRemaining: Math.ceil(this.matchTimeRemaining),
      earlyExtractOpen: this.earlyExtractOpen,
      terminalHacked: this.terminalHacked,
      terminalProgress: this.terminalProgress,
      blastDoorAlarm: this.blastDoorAlarm,
      blastDoorTimer: Math.ceil(this.blastDoorTimer),
      mainExtractOpen: this.mainExtractOpen,
      extractProgress: this.extractProgress,
      extractLabel: this.extractLabel,
      nearbyPrompt: this.nearbyPrompt,
      zoneName: this.getZoneName(),
      kills: this.kills,
      headshots: this.headshots,
      damageDealt: this.damageDealt,
      lootValue,
      coresCollected,
      backpack: [...this.backpack],
      maxBackpackSlots: this.maxBackpackSlots,
      lockBox: [...this.lockBox],
      maxLockBoxSlots: this.maxLockBoxSlots,
      encumbrance: Math.min(1, this.backpack.length / Math.max(1, this.maxBackpackSlots)),
      playerX: this.px,
      playerZ: this.pz,
      playerYaw: this.pyaw,
      blips,
      hitMarker: this.hitMarker,
      alertStatus,
      damageFlash: this.damageFlash,
      pointerLocked: this.pointerLocked,
      floatingDamages: [...this.floatingDamages],
      pingedEnemiesUntil: this.pingedEnemiesUntil,
      lootPingUntil: this.lootPingUntil,
      focusBreathUntil: this.focusBreathUntil,
    });
  }

  public dispose() {
    this.disposed = true;
    cancelAnimationFrame(this.rafId);
    window.removeEventListener('keydown', this.onKeyDown);
    window.removeEventListener('keyup', this.onKeyUp);
    window.removeEventListener('resize', this.onResize);
    document.removeEventListener('pointerlockchange', this.onPointerLockChange);
    const dom = this.renderer.domElement;
    dom.removeEventListener('pointerdown', this.onCanvasPointerDown);
    window.removeEventListener('pointermove', this.onPointerMove);
    window.removeEventListener('pointerup', this.onPointerUp);
    dom.removeEventListener('contextmenu', this.onContextMenu);
    this.unsubGyro?.();
    this.unsubGyro = null;
    if (document.pointerLockElement === dom) document.exitPointerLock();
    this.renderer.dispose();
    if (dom.parentNode === this.container) {
      this.container.removeChild(dom);
    }
  }
}
