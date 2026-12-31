import * as THREE from 'three';
import { EnemyType, GameMode } from '../types/game';
import { AABB, PuddleZone } from './collision';

export interface LootSpawn {
  id: string;
  x: number;
  z: number;
  isRelic: boolean;
  opened: boolean;
  mesh?: THREE.Group;
  logId?: string;
}

export interface EnemySpawn {
  id: string;
  type: EnemyType;
  x: number;
  z: number;
  patrolPoints: { x: number; z: number }[];
}

export interface DummySpawn {
  id: string;
  x: number;
  z: number;
  moving: boolean;
  range?: number;
}

export interface MapBuildResult {
  colliders: AABB[];
  puddles: PuddleZone[];
  lootSpawns: LootSpawn[];
  enemySpawns: EnemySpawn[];
  dummySpawns: DummySpawn[];
  playerSpawn: { x: number; z: number; yaw: number };
  earlyExtract: { x: number; z: number; radius: number; beacon?: THREE.Mesh };
  mainExtract: { x: number; z: number; radius: number; beacon?: THREE.Mesh; doorMesh?: THREE.Mesh };
  terminal: { x: number; z: number; screenMesh?: THREE.Mesh };
  worldHalf: number;
}

function addBox(
  scene: THREE.Scene,
  colliders: AABB[],
  x: number,
  y: number,
  z: number,
  w: number,
  h: number,
  d: number,
  color: string | number,
  collide = true,
  emissive?: string | number,
  emissiveIntensity = 0.4
): THREE.Mesh {
  const mat = new THREE.MeshLambertMaterial({
    color,
    flatShading: true,
    ...(emissive !== undefined ? { emissive, emissiveIntensity } : {}),
  });
  const mesh = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat);
  mesh.position.set(x, y, z);
  mesh.receiveShadow = true;
  mesh.castShadow = h > 0.6;
  scene.add(mesh);
  if (collide) {
    colliders.push({
      minX: x - w / 2,
      maxX: x + w / 2,
      minY: y - h / 2,
      maxY: y + h / 2,
      minZ: z - d / 2,
      maxZ: z + d / 2,
    });
  }
  return mesh;
}

function addPuddle(scene: THREE.Scene, puddles: PuddleZone[], x: number, z: number, rx: number, rz: number) {
  const mesh = new THREE.Mesh(
    new THREE.CircleGeometry(1, 16),
    new THREE.MeshLambertMaterial({ color: '#1b3142', transparent: true, opacity: 0.72 })
  );
  mesh.rotation.x = -Math.PI / 2;
  mesh.scale.set(rx, rz, 1);
  mesh.position.set(x, 0.03, z);
  scene.add(mesh);
  puddles.push({ x, z, rx, rz });
}

function addEmergencyLight(scene: THREE.Scene, x: number, y: number, z: number, color: string | number, intensity = 6, distance = 22) {
  const bulb = new THREE.Mesh(
    new THREE.BoxGeometry(0.45, 0.14, 0.18),
    new THREE.MeshBasicMaterial({ color })
  );
  bulb.position.set(x, y, z);
  scene.add(bulb);
  const pl = new THREE.PointLight(color, intensity, distance, 1.4);
  pl.position.set(x, y - 0.35, z);
  scene.add(pl);
}

export function buildMap(scene: THREE.Scene, mode: GameMode): MapBuildResult {
  const colliders: AABB[] = [];
  const puddles: PuddleZone[] = [];
  const lootSpawns: LootSpawn[] = [];
  const enemySpawns: EnemySpawn[] = [];
  const dummySpawns: DummySpawn[] = [];

  if (mode === 'training') {
    // Training Ground: Clean tactical firing range + sound-radius floor lane
    scene.background = new THREE.Color('#13191e');
    scene.fog = new THREE.Fog('#13191e', 45, 130);

    const floor = new THREE.Mesh(
      new THREE.PlaneGeometry(84, 84),
      new THREE.MeshLambertMaterial({ color: '#262d32' })
    );
    floor.rotation.x = -Math.PI / 2;
    floor.receiveShadow = true;
    scene.add(floor);

    // Painted lane markings
    for (let i = -3; i <= 3; i++) {
      addBox(scene, colliders, i * 6, 0.02, -6, 0.15, 0.02, 34, '#475569', false);
    }
    // Distance lines (10m, 20m, 30m)
    [10, 20, 30].forEach((d, idx) => {
      addBox(scene, colliders, 0, 0.025, 10 - d, 42, 0.02, 0.2, idx === 1 ? '#d49a2a' : '#64748b', false);
    });

    // Sound-radius visual test rings around (14, 12)
    [
      { r: 3, color: '#34d399' },
      { r: 8, color: '#38bdf8' },
      { r: 18, color: '#f59e0b' },
    ].forEach(({ r, color }) => {
      const ring = new THREE.Mesh(
        new THREE.RingGeometry(r - 0.12, r, 40),
        new THREE.MeshBasicMaterial({ color, side: THREE.DoubleSide, transparent: true, opacity: 0.55 })
      );
      ring.rotation.x = -Math.PI / 2;
      ring.position.set(-14, 0.04, 10);
      scene.add(ring);
    });

    // Puddle test patch
    addPuddle(scene, puddles, -14, 4, 4.5, 3.2);

    // Perimeter walls
    addBox(scene, colliders, 0, 2.5, -36, 76, 5, 1.5, '#1e2429');
    addBox(scene, colliders, 0, 2.5, 36, 76, 5, 1.5, '#1e2429');
    addBox(scene, colliders, -38, 2.5, 0, 1.5, 5, 74, '#1e2429');
    addBox(scene, colliders, 38, 2.5, 0, 1.5, 5, 74, '#1e2429');

    // Low cover barriers for peek/crouch/prone tests
    addBox(scene, colliders, -4, 0.55, 8, 3.6, 1.1, 0.7, '#475569');
    addBox(scene, colliders, 4, 0.85, 8, 3.2, 1.7, 0.7, '#3f4d45');
    addBox(scene, colliders, 0, 0.35, 14, 4.2, 0.7, 0.7, '#57534e');

    // Static and moving target dummies
    dummySpawns.push(
      { id: 'd1', x: -6, z: -2, moving: false },
      { id: 'd2', x: 0, z: -8, moving: false },
      { id: 'd3', x: 6, z: -14, moving: false },
      { id: 'd4', x: -4, z: -18, moving: true, range: 6 },
      { id: 'd5', x: 4, z: -24, moving: true, range: 8 }
    );

    // Demo extract beacon
    const beacon = new THREE.Mesh(
      new THREE.CylinderGeometry(3.2, 3.2, 0.14, 24),
      new THREE.MeshBasicMaterial({ color: '#34d399', transparent: true, opacity: 0.45 })
    );
    beacon.position.set(18, 0.08, 18);
    scene.add(beacon);

    addEmergencyLight(scene, 0, 6, 8, '#dbeafe', 12, 48);
    addEmergencyLight(scene, 0, 6, -16, '#fef3c7', 12, 48);
    addEmergencyLight(scene, -16, 5, 8, '#38bdf8', 7, 26);

    return {
      colliders,
      puddles,
      lootSpawns: [],
      enemySpawns: [],
      dummySpawns,
      playerSpawn: { x: 0, z: 22, yaw: 0 },
      earlyExtract: { x: 18, z: 18, radius: 3.5, beacon },
      mainExtract: { x: 18, z: 18, radius: 3.5 },
      terminal: { x: 999, z: 999 },
      worldHalf: 36,
    };
  }

  // ===== SECTOR 04 TEST BLOCK (~140m x 140m) =====
  scene.background = new THREE.Color('#131b24');
  scene.fog = new THREE.FogExp2('#131b24', 0.0095);

  const ground = new THREE.Mesh(
    new THREE.PlaneGeometry(144, 144),
    new THREE.MeshLambertMaterial({ color: '#272f36' })
  );
  ground.rotation.x = -Math.PI / 2;
  ground.receiveShadow = true;
  scene.add(ground);

  // Subtle floor tint patches for each zone
  // Zone A (South): Rain Street asphalt
  addBox(scene, colliders, 0, 0.01, 40, 128, 0.02, 52, '#22272c', false);
  // Zone B (Center): Metro Concourse dark tile
  addBox(scene, colliders, 0, 0.015, 0, 128, 0.02, 34, '#181c20', false);
  // Zone C (West-North): Sealed Maintenance Vault sterile grey-white
  addBox(scene, colliders, -34, 0.02, -38, 60, 0.02, 48, '#374147', false);
  // Zone D (East-North): Blast Door Holdout industrial concrete
  addBox(scene, colliders, 34, 0.02, -38, 60, 0.02, 48, '#282523', false);

  // Outer Perimeter Walls
  addBox(scene, colliders, 0, 3.5, -66, 136, 7, 2, '#14181c');
  addBox(scene, colliders, 0, 3.5, 66, 136, 7, 2, '#14181c');
  addBox(scene, colliders, -66, 3.5, 0, 2, 7, 134, '#14181c');
  addBox(scene, colliders, 66, 3.5, 0, 2, 7, 134, '#14181c');

  // --- ZONE A: Outer Rain Street (Spawn & Early Extract) ---
  // Stalled low-poly vehicles for FPP/TPP peek testing
  const carPositions = [
    { x: -12, z: 42, w: 2.3, d: 4.8, c: '#3d4f5c' },
    { x: 10, z: 36, w: 4.8, d: 2.3, c: '#543c38' },
    { x: -24, z: 30, w: 2.4, d: 5.0, c: '#475044' },
    { x: 26, z: 44, w: 2.3, d: 4.6, c: '#42474f' },
    { x: 0, z: 26, w: 4.6, d: 2.2, c: '#3b4249' },
  ];
  carPositions.forEach((car) => {
    addBox(scene, colliders, car.x, 0.72, car.z, car.w, 1.44, car.d, car.c);
    addBox(scene, colliders, car.x, 1.65, car.z, car.w * 0.75, 0.55, car.d * 0.58, '#23282e', false);
  });

  // Puddles (loud surface audio multiplier 1.4x)
  addPuddle(scene, puddles, -4, 46, 5.5, 3.6);
  addPuddle(scene, puddles, 14, 48, 4.8, 3.0);
  addPuddle(scene, puddles, -18, 36, 4.2, 3.2);
  addPuddle(scene, puddles, 2, 12, 6.0, 3.0);

  // Early Extraction Gate (Zone A West)
  const earlyBeacon = new THREE.Mesh(
    new THREE.CylinderGeometry(3.8, 3.8, 0.14, 24),
    new THREE.MeshBasicMaterial({ color: '#38bdf8', transparent: true, opacity: 0.42 })
  );
  earlyBeacon.position.set(-48, 0.08, 48);
  scene.add(earlyBeacon);
  addBox(scene, colliders, -48, 2.2, 53.5, 6.5, 4.4, 0.8, '#2c3e50');
  addEmergencyLight(scene, -48, 4.5, 51, '#38bdf8', 7, 22);

  // Street lamps (clear moonlight silhouettes in Zone A even with flashlight OFF)
  addEmergencyLight(scene, 0, 6.2, 52, '#cfe6ff', 14, 42);
  addEmergencyLight(scene, 18, 5.8, 32, '#f59e0b', 10, 32);
  addEmergencyLight(scene, -24, 5.8, 24, '#cbd5e1', 9, 30);

  // --- ZONE B: Metro Concourse & Dark Service Tunnel ---
  // Separating walls with 3 wide doorway openings
  addBox(scene, colliders, -44, 2.6, 17, 42, 5.2, 1.5, '#24292e');
  addBox(scene, colliders, 0, 2.6, 17, 26, 5.2, 1.5, '#24292e');
  addBox(scene, colliders, 44, 2.6, 17, 42, 5.2, 1.5, '#24292e');

  // Concourse pillars (stealth cover & echo acoustic hall)
  [-36, -18, 0, 18, 36].forEach((px) => {
    addBox(scene, colliders, px, 2.6, 2, 2.6, 5.2, 2.6, '#2e343a');
  });

  // Subtle emissive floor guide strips in dark Metro Concourse for orientation
  [-18, 18].forEach((gx) => {
    addBox(scene, colliders, gx, 0.03, 10, 0.16, 0.02, 14, '#d97706', false, '#f59e0b', 0.65);
  });
  addBox(scene, colliders, 0, 0.03, -6, 30, 0.02, 0.14, '#991b1b', false, '#ef4444', 0.45);

  // Tunnel alcove walls for Tunnel Lurkers
  addBox(scene, colliders, -28, 2.2, -6, 1.4, 4.4, 12, '#1f2429');
  addBox(scene, colliders, 26, 2.2, -6, 1.4, 4.4, 12, '#1f2429');

  // Dim emergency lights in dark Metro Concourse
  addEmergencyLight(scene, -16, 4.8, 2, '#dc2626', 4.5, 20);
  addEmergencyLight(scene, 16, 4.8, 2, '#dc2626', 4.5, 20);
  addEmergencyLight(scene, 0, 4.8, -8, '#b45309', 3.5, 18);

  // Dividing wall between Metro and North Wings (Vault / Holdout)
  addBox(scene, colliders, -50, 2.8, -16, 28, 5.6, 1.5, '#333b42');
  addBox(scene, colliders, 0, 2.8, -16, 36, 5.6, 1.5, '#333b42');
  addBox(scene, colliders, 50, 2.8, -16, 28, 5.6, 1.5, '#333b42');

  // Center bulkhead separating Zone C (Vault) and Zone D (Holdout)
  addBox(scene, colliders, 0, 3.0, -34, 1.8, 6.0, 20, '#374151');
  addBox(scene, colliders, 0, 3.0, -58, 1.8, 6.0, 14, '#374151');

  // --- ZONE C: Sealed Maintenance Vault (Robot Test Wing) ---
  addBox(scene, colliders, -30, 1.2, -36, 4.5, 2.4, 4.5, '#64748b');
  addBox(scene, colliders, -48, 1.2, -30, 3.5, 2.4, 6.5, '#52606d');
  addBox(scene, colliders, -22, 0.7, -50, 6.5, 1.4, 1.5, '#6b7280');

  // Hackable Terminal
  const termX = -38;
  const termZ = -52;
  addBox(scene, colliders, termX, 0.9, termZ, 1.4, 1.8, 1.0, '#1f2937');
  const terminalScreen = addBox(scene, colliders, termX, 1.45, termZ + 0.52, 1.1, 0.65, 0.08, '#f59e0b', false, '#f59e0b', 0.95);
  addEmergencyLight(scene, -36, 5.2, -36, '#e2e8f0', 9, 32);
  addEmergencyLight(scene, termX, 4.8, termZ + 2, '#f59e0b', 7, 24);

  // --- ZONE D: Blast Door Holdout (Main Extract) ---
  addBox(scene, colliders, 26, 0.65, -34, 6.5, 1.3, 1.2, '#475569');
  addBox(scene, colliders, 44, 0.65, -36, 5.5, 1.3, 1.2, '#475569');
  addBox(scene, colliders, 34, 0.65, -45, 7.0, 1.3, 1.2, '#57534e');

  const mainX = 38;
  const mainZ = -56;
  const doorMesh = addBox(scene, colliders, mainX, 2.6, mainZ - 3.5, 9.5, 5.2, 1.2, '#b91c1c', true, '#7f1d1d', 0.35);
  const mainBeacon = new THREE.Mesh(
    new THREE.CylinderGeometry(4.5, 4.5, 0.14, 24),
    new THREE.MeshBasicMaterial({ color: '#ef4444', transparent: true, opacity: 0.38 })
  );
  mainBeacon.position.set(mainX, 0.08, mainZ);
  scene.add(mainBeacon);
  addEmergencyLight(scene, mainX, 5.4, mainZ + 2, '#ef4444', 8, 28);
  addEmergencyLight(scene, 24, 5.2, -38, '#f59e0b', 6, 24);

  // Loot Spawns across all 4 zones
  lootSpawns.push(
    { id: 'loot_a1', x: -16, z: 46, isRelic: false, opened: false },
    { id: 'loot_a2', x: 18, z: 40, isRelic: false, opened: false, logId: 'log_01' },
    { id: 'loot_b1', x: -24, z: 4, isRelic: false, opened: false, logId: 'log_02' },
    { id: 'loot_b2', x: 22, z: -2, isRelic: false, opened: false },
    { id: 'loot_b3', x: 2, z: -10, isRelic: true, opened: false },
    { id: 'loot_c1', x: -46, z: -48, isRelic: true, opened: false, logId: 'log_03' },
    { id: 'loot_c2', x: -22, z: -44, isRelic: true, opened: false },
    { id: 'loot_d1', x: 46, z: -28, isRelic: false, opened: false, logId: 'log_04' },
    { id: 'loot_d2', x: 24, z: -50, isRelic: true, opened: false }
  );

  // Enemy Spawns (scaled dynamically by squad size in gameEngine)
  enemySpawns.push(
    {
      id: 'es_1',
      type: 'echo_stalker',
      x: -10,
      z: 6,
      patrolPoints: [
        { x: -12, z: 8 },
        { x: 12, z: 8 },
        { x: 8, z: -8 },
      ],
    },
    {
      id: 'es_2',
      type: 'echo_stalker',
      x: 16,
      z: -4,
      patrolPoints: [
        { x: 18, z: 6 },
        { x: 10, z: -10 },
        { x: -6, z: -6 },
      ],
    },
    {
      id: 'tl_1',
      type: 'tunnel_lurker',
      x: -33,
      z: -2,
      patrolPoints: [
        { x: -33, z: -2 },
        { x: -33, z: 10 },
      ],
    },
    {
      id: 'tl_2',
      type: 'tunnel_lurker',
      x: 32,
      z: -4,
      patrolPoints: [
        { x: 32, z: -4 },
        { x: 32, z: 8 },
      ],
    },
    {
      id: 'pd_1',
      type: 'patrol_drone',
      x: -24,
      z: -28,
      patrolPoints: [
        { x: -20, z: -26 },
        { x: -42, z: -26 },
        { x: -42, z: -44 },
        { x: -20, z: -44 },
      ],
    },
    {
      id: 'pd_2',
      type: 'patrol_drone',
      x: -46,
      z: -46,
      patrolPoints: [
        { x: -46, z: -48 },
        { x: -20, z: -48 },
        { x: -20, z: -32 },
      ],
    },
    {
      id: 'es_3',
      type: 'echo_stalker',
      x: 34,
      z: -28,
      patrolPoints: [
        { x: 24, z: -26 },
        { x: 48, z: -26 },
        { x: 48, z: -42 },
      ],
    }
  );

  return {
    colliders,
    puddles,
    lootSpawns,
    enemySpawns,
    dummySpawns,
    playerSpawn: { x: 0, z: 54, yaw: 0 },
    earlyExtract: { x: -48, z: 48, radius: 4.0, beacon: earlyBeacon },
    mainExtract: { x: mainX, z: mainZ, radius: 4.5, beacon: mainBeacon, doorMesh },
    terminal: { x: termX, z: termZ, screenMesh: terminalScreen },
    worldHalf: 65,
  };
}
