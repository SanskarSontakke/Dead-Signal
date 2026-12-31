import * as THREE from 'three';
import { WEAPONS } from '../data/catalog';
import { EnemyType, WeaponId } from '../types/game';

function flatMat(color: string | number, emissive?: string | number, emissiveIntensity = 0.5) {
  return new THREE.MeshLambertMaterial({
    color,
    flatShading: true,
    ...(emissive !== undefined ? { emissive, emissiveIntensity } : {}),
  });
}

export function buildWeaponMesh(weaponId: WeaponId, withSuppressor = false, withOptic = false): THREE.Group {
  const def = WEAPONS[weaponId];
  const group = new THREE.Group();
  const dark = flatMat('#1c2227');
  const metal = flatMat(def.color);
  const accent = flatMat('#94a3b8');

  const bodyLen =
    weaponId === 'pistol_9mm'
      ? 0.28
      : weaponId === 'smg_compact'
        ? 0.44
        : weaponId === 'carbine_tac'
          ? 0.64
          : weaponId === 'shotgun_pump'
            ? 0.72
            : 0.88;
  const bodyH = weaponId === 'pistol_9mm' ? 0.08 : 0.11;

  const receiver = new THREE.Mesh(new THREE.BoxGeometry(0.065, bodyH, bodyLen * 0.65), metal);
  group.add(receiver);

  const barrel = new THREE.Mesh(
    new THREE.CylinderGeometry(0.018, 0.018, bodyLen * 0.55, 6),
    dark
  );
  barrel.rotation.x = Math.PI / 2;
  barrel.position.set(0, 0.015, -bodyLen * 0.45);
  group.add(barrel);

  const grip = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.14, 0.06), dark);
  grip.rotation.x = 0.22;
  grip.position.set(0, -0.09, 0.06);
  group.add(grip);

  if (weaponId !== 'pistol_9mm') {
    const stock = new THREE.Mesh(new THREE.BoxGeometry(0.055, 0.09, 0.22), dark);
    stock.position.set(0, -0.01, bodyLen * 0.36);
    group.add(stock);
  }

  if (weaponId === 'smg_compact' || weaponId === 'carbine_tac') {
    const mag = new THREE.Mesh(new THREE.BoxGeometry(0.042, 0.16, 0.065), dark);
    mag.rotation.x = -0.15;
    mag.position.set(0, -0.11, -0.06);
    group.add(mag);
  }

  if (withSuppressor || def.defaultSuppressed) {
    const sup = new THREE.Mesh(new THREE.CylinderGeometry(0.028, 0.028, 0.2, 7), flatMat('#2a3137'));
    sup.rotation.x = Math.PI / 2;
    sup.position.set(0, 0.015, -bodyLen * 0.72 - 0.06);
    group.add(sup);
  }

  if (withOptic || weaponId === 'marksman_bolt') {
    const isScope = weaponId === 'marksman_bolt';
    const optic = new THREE.Mesh(
      isScope ? new THREE.CylinderGeometry(0.032, 0.028, 0.22, 8) : new THREE.BoxGeometry(0.045, 0.045, 0.075),
      dark
    );
    if (isScope) optic.rotation.x = Math.PI / 2;
    optic.position.set(0, bodyH * 0.75, -0.02);
    group.add(optic);

    const lens = new THREE.Mesh(new THREE.BoxGeometry(0.026, 0.026, 0.01), flatMat('#38bdf8', '#38bdf8', 0.9));
    lens.position.set(0, bodyH * 0.75, isScope ? -0.13 : -0.055);
    group.add(lens);
  }

  const rail = new THREE.Mesh(new THREE.BoxGeometry(0.035, 0.012, bodyLen * 0.35), accent);
  rail.position.set(0, bodyH * 0.54, -0.04);
  group.add(rail);

  // Standardized muzzle socket
  const muzzle = new THREE.Object3D();
  muzzle.name = 'Socket_Muzzle';
  muzzle.position.set(0, 0.015, -bodyLen * 0.75);
  group.add(muzzle);

  return group;
}

export interface CharacterRig {
  root: THREE.Group;
  torso: THREE.Group;
  head: THREE.Group;
  armL: THREE.Group;
  armR: THREE.Group;
  legL: THREE.Mesh;
  legR: THREE.Mesh;
  weaponSocket: THREE.Group;
  setWeapon: (id: WeaponId, sup?: boolean, optic?: boolean) => void;
}

export function buildCharacterRig(accentHex: string, primaryWeapon: WeaponId, withSup = true, withOptic = true): CharacterRig {
  const root = new THREE.Group();
  const suitMat = flatMat('#2a3238');
  const vestMat = flatMat('#3a443c');
  const accentMat = flatMat(accentHex, accentHex, 0.25);
  const visorMat = flatMat('#111827', accentHex, 0.55);

  const legGeo = new THREE.BoxGeometry(0.2, 0.72, 0.22);
  const legL = new THREE.Mesh(legGeo, suitMat);
  legL.position.set(-0.14, 0.36, 0);
  legL.castShadow = true;
  root.add(legL);

  const legR = new THREE.Mesh(legGeo, suitMat);
  legR.position.set(0.14, 0.36, 0);
  legR.castShadow = true;
  root.add(legR);

  const torso = new THREE.Group();
  torso.position.set(0, 0.75, 0);
  root.add(torso);

  const chest = new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.58, 0.28), vestMat);
  chest.position.set(0, 0.29, 0);
  chest.castShadow = true;
  torso.add(chest);

  const accentStripe = new THREE.Mesh(new THREE.BoxGeometry(0.52, 0.08, 0.3), accentMat);
  accentStripe.position.set(0, 0.44, 0);
  torso.add(accentStripe);

  // Backpack (Socket_Backpack)
  const pack = new THREE.Mesh(new THREE.BoxGeometry(0.38, 0.44, 0.2), flatMat('#262b26'));
  pack.position.set(0, 0.3, 0.21);
  pack.castShadow = true;
  torso.add(pack);

  const packLight = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.04, 0.02), accentMat);
  packLight.position.set(0, 0.44, 0.315);
  torso.add(packLight);

  // Head
  const head = new THREE.Group();
  head.position.set(0, 0.64, 0);
  torso.add(head);

  const helmet = new THREE.Mesh(new THREE.BoxGeometry(0.3, 0.3, 0.32), suitMat);
  helmet.position.set(0, 0.14, 0);
  helmet.castShadow = true;
  head.add(helmet);

  const visor = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.09, 0.04), visorMat);
  visor.position.set(0, 0.15, -0.155);
  head.add(visor);

  const ear = new THREE.Mesh(new THREE.BoxGeometry(0.34, 0.06, 0.06), accentMat);
  ear.position.set(0, 0.22, 0);
  head.add(ear);

  // Arms
  const armL = new THREE.Group();
  armL.position.set(-0.33, 0.48, 0);
  torso.add(armL);
  const armLMesh = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.5, 0.16), suitMat);
  armLMesh.position.set(0, -0.2, 0);
  armL.add(armLMesh);

  const armR = new THREE.Group();
  armR.position.set(0.33, 0.48, 0);
  torso.add(armR);
  const armRMesh = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.5, 0.16), suitMat);
  armRMesh.position.set(0, -0.2, 0);
  armR.add(armRMesh);

  const weaponSocket = new THREE.Group();
  weaponSocket.name = 'Socket_Weapon_R';
  weaponSocket.position.set(0, -0.25, -0.32);
  armR.add(weaponSocket);

  const setWeapon = (id: WeaponId, s = true, o = true) => {
    while (weaponSocket.children.length > 0) {
      weaponSocket.remove(weaponSocket.children[0]);
    }
    weaponSocket.add(buildWeaponMesh(id, s, o));
  };

  setWeapon(primaryWeapon, withSup, withOptic);

  return { root, torso, head, armL, armR, legL, legR, weaponSocket, setWeapon };
}

export interface EnemyRig {
  root: THREE.Group;
  body: THREE.Group;
  coreMesh: THREE.Mesh;
  statusLight: THREE.Mesh;
  laserCone?: THREE.Mesh;
  limbL?: THREE.Mesh;
  limbR?: THREE.Mesh;
}

export function buildEnemyMesh(type: EnemyType): EnemyRig {
  const root = new THREE.Group();
  const body = new THREE.Group();
  root.add(body);

  if (type === 'echo_stalker') {
    const shell = flatMat('#1b1d21');
    const crim = flatMat('#dc2626', '#ef4444', 0.8);

    const torso = new THREE.Mesh(new THREE.ConeGeometry(0.42, 1.35, 6), shell);
    torso.position.set(0, 1.0, 0);
    torso.rotation.x = 0.18;
    torso.castShadow = true;
    body.add(torso);

    const head = new THREE.Mesh(new THREE.DodecahedronGeometry(0.28, 0), shell);
    head.position.set(0, 1.62, -0.18);
    body.add(head);

    // Acoustic crests (blind hunter)
    const crest = new THREE.Mesh(new THREE.BoxGeometry(0.54, 0.08, 0.16), crim);
    crest.position.set(0, 1.72, -0.22);
    body.add(crest);

    const coreMesh = new THREE.Mesh(new THREE.OctahedronGeometry(0.18, 0), crim);
    coreMesh.position.set(0, 1.15, -0.28);
    body.add(coreMesh);

    const limbL = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.9, 0.16), shell);
    limbL.position.set(-0.42, 0.72, -0.12);
    limbL.rotation.x = -0.35;
    body.add(limbL);

    const limbR = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.9, 0.16), shell);
    limbR.position.set(0.42, 0.72, -0.12);
    limbR.rotation.x = -0.35;
    body.add(limbR);

    const statusLight = new THREE.Mesh(new THREE.SphereGeometry(0.08, 6, 6), flatMat('#475569', '#475569', 0.3));
    statusLight.position.set(0, 2.08, 0);
    root.add(statusLight);

    return { root, body, coreMesh, statusLight, limbL, limbR };
  }

  if (type === 'tunnel_lurker') {
    const shell = flatMat('#23202a');
    const amber = flatMat('#f97316', '#f97316', 0.85);

    const crouchBody = new THREE.Mesh(new THREE.BoxGeometry(0.75, 0.65, 0.95), shell);
    crouchBody.position.set(0, 0.62, 0);
    crouchBody.castShadow = true;
    body.add(crouchBody);

    const spine = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.3, 0.7), amber);
    spine.position.set(0, 0.98, 0.08);
    body.add(spine);

    const head = new THREE.Mesh(new THREE.BoxGeometry(0.4, 0.32, 0.44), shell);
    head.position.set(0, 0.85, -0.58);
    body.add(head);

    const coreMesh = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.12, 0.06), amber);
    coreMesh.position.set(0, 0.88, -0.81);
    body.add(coreMesh);

    const limbL = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.72, 0.2), shell);
    limbL.position.set(-0.46, 0.42, -0.2);
    body.add(limbL);

    const limbR = new THREE.Mesh(new THREE.BoxGeometry(0.18, 0.72, 0.2), shell);
    limbR.position.set(0.46, 0.42, -0.2);
    body.add(limbR);

    const statusLight = new THREE.Mesh(new THREE.SphereGeometry(0.08, 6, 6), flatMat('#475569', '#475569', 0.3));
    statusLight.position.set(0, 1.48, 0);
    root.add(statusLight);

    return { root, body, coreMesh, statusLight, limbL, limbR };
  }

  // Security Patrol Drone
  const armor = flatMat('#9ca3af');
  const dark = flatMat('#334155');
  const coreMat = flatMat('#f59e0b', '#f59e0b', 1.0);

  const hull = new THREE.Mesh(new THREE.OctahedronGeometry(0.58, 1), armor);
  hull.scale.set(1.2, 0.68, 1.15);
  hull.position.set(0, 2.0, 0);
  hull.castShadow = true;
  body.add(hull);

  const ring = new THREE.Mesh(new THREE.TorusGeometry(0.68, 0.08, 6, 12), dark);
  ring.rotation.x = Math.PI / 2;
  ring.position.set(0, 2.0, 0);
  body.add(ring);

  // Glowing power core weak-point on rear & center
  const coreMesh = new THREE.Mesh(new THREE.SphereGeometry(0.24, 8, 8), coreMat);
  coreMesh.position.set(0, 2.0, 0.56);
  body.add(coreMesh);

  // Sweeping amber/red laser vision cone
  const coneGeo = new THREE.ConeGeometry(4.2, 16, 12, 1, true);
  coneGeo.translate(0, -8, 0);
  coneGeo.rotateX(Math.PI / 2);
  const coneMat = new THREE.MeshBasicMaterial({
    color: '#f59e0b',
    transparent: true,
    opacity: 0.14,
    side: THREE.DoubleSide,
    depthWrite: false,
  });
  const laserCone = new THREE.Mesh(coneGeo, coneMat);
  laserCone.position.set(0, 1.95, -0.5);
  body.add(laserCone);

  const statusLight = new THREE.Mesh(new THREE.SphereGeometry(0.11, 6, 6), flatMat('#f59e0b', '#f59e0b', 0.9));
  statusLight.position.set(0, 2.75, 0);
  root.add(statusLight);

  return { root, body, coreMesh, statusLight, laserCone };
}

export function buildLootCrate(isRelic = false): THREE.Group {
  const g = new THREE.Group();
  const base = new THREE.Mesh(
    new THREE.BoxGeometry(0.95, 0.56, 0.65),
    flatMat(isRelic ? '#3f4f5c' : '#4a5143')
  );
  base.position.y = 0.28;
  base.castShadow = true;
  g.add(base);

  const trim = new THREE.Mesh(
    new THREE.BoxGeometry(0.98, 0.08, 0.68),
    flatMat(isRelic ? '#38bdf8' : '#d49a2a', isRelic ? '#38bdf8' : '#d49a2a', 0.65)
  );
  trim.position.y = 0.54;
  g.add(trim);
  return g;
}

export function buildTargetDummy(isMoving = false): THREE.Group {
  const g = new THREE.Group();
  const stand = new THREE.Mesh(new THREE.BoxGeometry(0.6, 0.1, 0.6), flatMat('#2a3137'));
  stand.position.y = 0.05;
  g.add(stand);

  const pole = new THREE.Mesh(new THREE.BoxGeometry(0.1, 1.0, 0.1), flatMat('#475569'));
  pole.position.y = 0.55;
  g.add(pole);

  const torso = new THREE.Mesh(
    new THREE.BoxGeometry(0.55, 0.72, 0.22),
    flatMat(isMoving ? '#b45309' : '#64748b')
  );
  torso.position.y = 1.25;
  torso.castShadow = true;
  g.add(torso);

  const head = new THREE.Mesh(
    new THREE.BoxGeometry(0.28, 0.28, 0.24),
    flatMat('#ef4444', '#ef4444', 0.35)
  );
  head.position.y = 1.78;
  g.add(head);

  return g;
}
