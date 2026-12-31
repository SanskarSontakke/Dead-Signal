import * as THREE from 'three';
import { SquadMember } from '../types/game';
import { buildCharacterRig, CharacterRig } from './models';

export class LobbySceneController {
  private container: HTMLElement;
  private renderer: THREE.WebGLRenderer;
  private scene: THREE.Scene;
  private camera: THREE.PerspectiveCamera;
  private stage: THREE.Group;
  private rigs: Map<string, { rig: CharacterRig; member: SquadMember; baseX: number; baseZ: number }> = new Map();
  private rafId = 0;
  private yaw = 0.25;
  private targetYaw = 0.25;
  private isDragging = false;
  private lastX = 0;
  private clock = new THREE.Clock();
  private disposed = false;

  constructor(container: HTMLElement) {
    this.container = container;
    this.renderer = new THREE.WebGLRenderer({ antialias: true, powerPreference: 'high-performance' });
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
    this.renderer.setSize(container.clientWidth || 1280, container.clientHeight || 720);
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    container.appendChild(this.renderer.domElement);

    this.scene = new THREE.Scene();
    this.scene.background = new THREE.Color('#0c1115');
    this.scene.fog = new THREE.FogExp2('#0c1115', 0.042);

    this.camera = new THREE.PerspectiveCamera(
      40,
      (container.clientWidth || 1280) / (container.clientHeight || 720),
      0.1,
      80
    );
    this.camera.position.set(0, 2.35, 6.2);
    this.camera.lookAt(0, 1.15, 0);

    // Lighting — Quarantine Platform moody cyan/amber contrast
    const hemi = new THREE.HemisphereLight('#8fb4cc', '#181c20', 0.72);
    this.scene.add(hemi);

    const key = new THREE.DirectionalLight('#f8fafc', 1.25);
    key.position.set(4, 7, 5);
    key.castShadow = true;
    key.shadow.mapSize.set(1024, 1024);
    this.scene.add(key);

    const rimAmber = new THREE.PointLight('#d49a2a', 14, 18, 1.5);
    rimAmber.position.set(-4.2, 3.2, -3.2);
    this.scene.add(rimAmber);

    const rimCyan = new THREE.PointLight('#38bdf8', 11, 16, 1.5);
    rimCyan.position.set(4.5, 2.8, -2.5);
    this.scene.add(rimCyan);

    this.stage = new THREE.Group();
    this.scene.add(this.stage);

    // Rotating diorama platform
    const platform = new THREE.Mesh(
      new THREE.CylinderGeometry(4.2, 4.5, 0.28, 32),
      new THREE.MeshLambertMaterial({ color: '#1b2228', flatShading: true })
    );
    platform.position.y = -0.14;
    platform.receiveShadow = true;
    this.stage.add(platform);

    const glowRing = new THREE.Mesh(
      new THREE.RingGeometry(3.85, 4.02, 48),
      new THREE.MeshBasicMaterial({ color: '#d49a2a', side: THREE.DoubleSide, transparent: true, opacity: 0.75 })
    );
    glowRing.rotation.x = -Math.PI / 2;
    glowRing.position.y = 0.015;
    this.stage.add(glowRing);

    // Background metro pillars & hazard blocks
    const pillarMat = new THREE.MeshLambertMaterial({ color: '#151a1f', flatShading: true });
    [-6.5, 0, 6.5].forEach((px, i) => {
      const p = new THREE.Mesh(new THREE.BoxGeometry(1.4, 7.5, 1.4), pillarMat);
      p.position.set(px, 3.6, -5.8 - (i === 1 ? 1.6 : 0));
      this.scene.add(p);
    });

    const hazardStrip = new THREE.Mesh(
      new THREE.BoxGeometry(15, 0.18, 0.12),
      new THREE.MeshBasicMaterial({ color: '#b45309' })
    );
    hazardStrip.position.set(0, 0.09, -5.0);
    this.scene.add(hazardStrip);

    // Distant floating embers/dust particles
    const count = 80;
    const positions = new Float32Array(count * 3);
    for (let i = 0; i < count; i++) {
      positions[i * 3] = (Math.random() - 0.5) * 18;
      positions[i * 3 + 1] = Math.random() * 6;
      positions[i * 3 + 2] = (Math.random() - 0.5) * 14 - 2;
    }
    const pGeo = new THREE.BufferGeometry();
    pGeo.setAttribute('position', new THREE.BufferAttribute(positions, 3));
    const dust = new THREE.Points(
      pGeo,
      new THREE.PointsMaterial({ color: '#94a3b8', size: 0.06, transparent: true, opacity: 0.45 })
    );
    this.scene.add(dust);

    // Drag to rotate diorama
    const dom = this.renderer.domElement;
    dom.addEventListener('pointerdown', this.onPointerDown);
    window.addEventListener('pointermove', this.onPointerMove);
    window.addEventListener('pointerup', this.onPointerUp);
    window.addEventListener('resize', this.onResize);

    this.loop();
  }

  private onPointerDown = (e: PointerEvent) => {
    this.isDragging = true;
    this.lastX = e.clientX;
  };

  private onPointerMove = (e: PointerEvent) => {
    if (!this.isDragging) return;
    const dx = e.clientX - this.lastX;
    this.lastX = e.clientX;
    this.targetYaw += dx * 0.008;
  };

  private onPointerUp = () => {
    this.isDragging = false;
  };

  private onResize = () => {
    if (this.disposed) return;
    const w = this.container.clientWidth || window.innerWidth;
    const h = this.container.clientHeight || window.innerHeight;
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(w, h);
  };

  public syncSquad(squad: SquadMember[], hasSup: boolean, hasOptic: boolean) {
    const activeIds = new Set(squad.map((m) => m.id));
    for (const [id, entry] of this.rigs.entries()) {
      if (!activeIds.has(id)) {
        this.stage.remove(entry.rig.root);
        this.rigs.delete(id);
      }
    }

    const slots: [number, number][] = [
      [0, 0.35],
      [-1.35, -0.35],
      [1.35, -0.35],
      [-2.45, -1.1],
      [2.45, -1.1],
      [0, -1.75],
    ];

    squad.slice(0, 6).forEach((member, idx) => {
      const [bx, bz] = slots[idx] || [0, -1];
      const existing = this.rigs.get(member.id);
      if (existing && existing.member.characterId === member.characterId && existing.member.primaryWeapon === member.primaryWeapon) {
        existing.member = member;
        existing.baseX = bx;
        existing.baseZ = bz;
        existing.rig.root.position.set(bx, 0, bz);
      } else {
        if (existing) {
          this.stage.remove(existing.rig.root);
        }
        const rig = buildCharacterRig(member.accentColor, member.primaryWeapon, hasSup, hasOptic);
        rig.root.position.set(bx, 0, bz);
        rig.root.rotation.y = Math.PI + (bx === 0 ? 0 : bx < 0 ? -0.18 : 0.18);
        this.stage.add(rig.root);
        this.rigs.set(member.id, { rig, member, baseX: bx, baseZ: bz });
      }
    });
  }

  private loop = () => {
    if (this.disposed) return;
    this.rafId = requestAnimationFrame(this.loop);
    const t = this.clock.getElapsedTime();

    this.yaw += (this.targetYaw - this.yaw) * 0.08;
    this.stage.rotation.y = this.yaw;

    for (const entry of this.rigs.values()) {
      const { rig, member } = entry;
      const breath = Math.sin(t * 2.1 + entry.baseX) * 0.015;
      rig.torso.position.y = 0.75 + breath;

      // Emote animations
      if (member.emote === 'wave') {
        rig.armL.rotation.z = 2.4 + Math.sin(t * 10) * 0.35;
        rig.armL.rotation.x = 0.2;
      } else if (member.emote === 'salute') {
        rig.armL.rotation.z = 2.2;
        rig.armL.rotation.x = -0.8;
      } else if (member.emote === 'ready') {
        rig.armR.rotation.x = -0.85 + Math.sin(t * 6) * 0.1;
        rig.armL.rotation.z = -0.3;
      } else {
        rig.armL.rotation.z = 0.08;
        rig.armL.rotation.x = -0.25;
        rig.armR.rotation.x = -0.45 + Math.sin(t * 1.8) * 0.03;
      }
    }

    this.renderer.render(this.scene, this.camera);
  };

  public dispose() {
    this.disposed = true;
    cancelAnimationFrame(this.rafId);
    const dom = this.renderer.domElement;
    dom.removeEventListener('pointerdown', this.onPointerDown);
    window.removeEventListener('pointermove', this.onPointerMove);
    window.removeEventListener('pointerup', this.onPointerUp);
    window.removeEventListener('resize', this.onResize);
    this.renderer.dispose();
    if (dom.parentNode === this.container) {
      this.container.removeChild(dom);
    }
  }
}
