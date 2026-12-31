import { create } from 'zustand';
import {
  ARMORS,
  CHARACTERS,
  HUD_PRESETS,
  THROWABLES,
  WEAPONS,
  createInitialSave,
  getLockBoxSlots,
} from '../data/catalog';
import { loadSave, persistSave } from '../db/persistence';
import {
  CameraPerspective,
  CharacterId,
  Difficulty,
  EmoteType,
  GameMode,
  GameSettings,
  HudButtonConfig,
  HudPreset,
  InventoryItem,
  LobbyModal,
  MailMessage,
  MatchHUDState,
  PlayerSaveData,
  RaidResult,
  SquadMember,
  ThrowableId,
  WeaponId,
} from '../types/game';

export const DEFAULT_HUD: MatchHUDState = {
  hp: 100,
  maxHp: 100,
  armor: 90,
  maxArmor: 90,
  stamina: 100,
  maxStamina: 100,
  stance: 'stand',
  peek: 0,
  perspective: 'TPP',
  isAds: false,
  flashlightOn: true,
  surfaceType: 'concrete',
  noiseRadius: 8,
  currentWeaponId: 'carbine_tac',
  ammoInMag: 30,
  reserveAmmo: 150,
  isReloading: false,
  reloadProgress: 0,
  activeThrowable: 'flare',
  throwableCounts: { flare: 2, frag: 2, emp: 2 },
  medkits: 3,
  selfInjectors: 1,
  isDbno: false,
  dbnoTimer: 45,
  skillCooldown: 0,
  skillMaxCooldown: 35,
  skillActiveTimer: 0,
  matchTimeRemaining: 900,
  earlyExtractOpen: false,
  terminalHacked: false,
  terminalProgress: 0,
  blastDoorAlarm: false,
  blastDoorTimer: 60,
  mainExtractOpen: false,
  extractProgress: 0,
  extractLabel: null,
  nearbyPrompt: null,
  zoneName: 'Zone A — Outer Rain Street',
  kills: 0,
  headshots: 0,
  damageDealt: 0,
  lootValue: 0,
  coresCollected: 0,
  backpack: [],
  maxBackpackSlots: 10,
  lockBox: [],
  maxLockBoxSlots: 4,
  encumbrance: 0,
  playerX: 0,
  playerZ: 0,
  playerYaw: 0,
  blips: [],
  hitMarker: 'none',
  alertStatus: 'clear',
  damageFlash: 0,
  pointerLocked: false,
  floatingDamages: [],
  pingedEnemiesUntil: 0,
  lootPingUntil: 0,
  focusBreathUntil: 0,
};

interface GameStoreState {
  initialized: boolean;
  screen: 'lobby' | 'playing' | 'result';
  mode: GameMode;
  difficulty: Difficulty;
  preferredPerspective: CameraPerspective;
  activeModal: LobbyModal;
  save: PlayerSaveData;
  squad: SquadMember[];
  roomCode: string | null;
  roomHostIp: string | null;
  roomMode: 'solo' | 'lan_host' | 'webrtc';
  quickChatLog: { sender: string; text: string; id: string }[];
  hud: MatchHUDState;
  raidResult: RaidResult | null;
  inventoryOpenInRaid: boolean;
  activeToast: string | null;

  init: () => Promise<void>;
  setScreen: (screen: 'lobby' | 'playing' | 'result') => void;
  setMode: (mode: GameMode) => void;
  setDifficulty: (diff: Difficulty) => void;
  setPreferredPerspective: (p: CameraPerspective) => void;
  setActiveModal: (modal: LobbyModal) => void;
  setInventoryOpenInRaid: (open: boolean) => void;
  showToast: (msg: string) => void;
  updateHud: (partial: Partial<MatchHUDState>) => void;
  setRaidResult: (result: RaidResult | null) => void;

  // Squad & Lobby actions
  triggerEmote: (emote: EmoteType) => void;
  sendQuickChat: (text: string) => void;
  hostLocalRoom: () => void;
  joinRoom: (pin: string) => void;
  leaveRoom: () => void;
  addSimTeammate: () => void;
  kickTeammate: (id: string) => void;
  toggleSelfReady: () => void;

  // Meta progression actions
  selectCharacter: (id: CharacterId) => void;
  unlockCharacter: (id: CharacterId) => void;
  equipPrimary: (id: WeaponId) => void;
  equipSecondary: (id: WeaponId) => void;
  buyArmor: (tier: 1 | 2 | 3 | 4) => void;
  repairArmor: () => void;
  buyThrowable: (id: ThrowableId) => void;
  buyMedkit: () => void;
  buySelfInjector: () => void;
  sellStashItem: (uid: string) => void;
  moveItemToLockBox: (uid: string) => void;
  moveItemToStash: (uid: string) => void;
  upgradeWorkshop: (track: 'lockBoxLevel' | 'droneRank' | 'staminaRank' | 'weaponBenchRank') => void;
  toggleAttachment: (att: 'suppressor' | 'optic' | 'extMag') => void;
  claimMail: (mailId: string) => void;
  markMailRead: (mailId: string) => void;
  setHudPreset: (preset: HudPreset) => void;
  setHudLayout: (layout: HudButtonConfig[]) => void;
  updateSettings: (partial: Partial<GameSettings>) => void;
  replaceSave: (save: PlayerSaveData) => void;
  applyRaidOutcome: (result: RaidResult, remainingThrowables: Record<ThrowableId, number>, remainingMeds: number, remainingInjector: number, finalArmorDur: number) => void;
}

const SELF_ID = 'self';

function makeSelfMember(save: PlayerSaveData): SquadMember {
  const ch = CHARACTERS[save.selectedCharacter];
  return {
    id: SELF_ID,
    name: 'Operator-01',
    characterId: save.selectedCharacter,
    primaryWeapon: save.selectedPrimary,
    isHost: true,
    isSelf: true,
    ready: true,
    accentColor: ch.accentColor,
    emote: 'none',
  };
}

export const useGameStore = create<GameStoreState>((set, get) => ({
  initialized: false,
  screen: 'lobby',
  mode: 'scavenge',
  difficulty: 'standard',
  preferredPerspective: 'TPP',
  activeModal: null,
  save: createInitialSave(),
  squad: [makeSelfMember(createInitialSave())],
  roomCode: null,
  roomHostIp: null,
  roomMode: 'solo',
  quickChatLog: [{ sender: 'Command', text: 'Sector 04 ready for deployment.', id: 'qc0' }],
  hud: { ...DEFAULT_HUD },
  raidResult: null,
  inventoryOpenInRaid: false,
  activeToast: null,

  init: async () => {
    const save = await loadSave();
    set({
      initialized: true,
      save,
      squad: [makeSelfMember(save)],
    });
  },

  setScreen: (screen) => set({ screen, inventoryOpenInRaid: false }),
  setMode: (mode) => set({ mode }),
  setDifficulty: (difficulty) => set({ difficulty }),
  setPreferredPerspective: (preferredPerspective) => set({ preferredPerspective }),
  setActiveModal: (activeModal) => set({ activeModal }),
  setInventoryOpenInRaid: (inventoryOpenInRaid) => set({ inventoryOpenInRaid }),
  showToast: (msg) => {
    set({ activeToast: msg });
    window.setTimeout(() => {
      if (get().activeToast === msg) set({ activeToast: null });
    }, 2800);
  },
  updateHud: (partial) => set((s) => ({ hud: { ...s.hud, ...partial } })),
  setRaidResult: (raidResult) => set({ raidResult }),

  triggerEmote: (emote) => {
    set((s) => ({
      squad: s.squad.map((m) => (m.isSelf ? { ...m, emote } : m)),
    }));
    if (emote !== 'none') {
      window.setTimeout(() => {
        set((s) => ({
          squad: s.squad.map((m) => (m.isSelf && m.emote === emote ? { ...m, emote: 'none' } : m)),
        }));
      }, 2200);
    }
  },

  sendQuickChat: (text) => {
    const entry = { sender: 'Operator-01', text, id: 'qc_' + Date.now() };
    set((s) => ({ quickChatLog: [...s.quickChatLog.slice(-5), entry] }));
  },

  hostLocalRoom: () => {
    const pin = String(Math.floor(1000 + Math.random() * 9000));
    set({
      roomCode: pin,
      roomHostIp: '192.168.43.1:8080',
      roomMode: 'lan_host',
    });
    get().showToast(`Local Room Hosted — PIN ${pin}`);
  },

  joinRoom: (pin) => {
    const clean = pin.trim() || '4082';
    set({
      roomCode: clean,
      roomHostIp: '192.168.43.1:8080',
      roomMode: 'webrtc',
    });
    get().showToast(`Connected to Room ${clean} (WebRTC LAN)`);
  },

  leaveRoom: () => {
    set((s) => ({
      roomCode: null,
      roomHostIp: null,
      roomMode: 'solo',
      squad: s.squad.filter((m) => m.isSelf),
    }));
  },

  addSimTeammate: () => {
    const s = get();
    if (s.squad.length >= 6) {
      s.showToast('Squad full (max 6 players)');
      return;
    }
    const pool: { name: string; ch: CharacterId; w: WeaponId }[] = [
      { name: 'Kestrel-2', ch: 'medic', w: 'smg_compact' },
      { name: 'Vex-3', ch: 'technician', w: 'carbine_tac' },
      { name: 'Rook-4', ch: 'vanguard', w: 'shotgun_pump' },
      { name: 'Magpie-5', ch: 'scavenger', w: 'smg_compact' },
      { name: 'Ghost-6', ch: 'marksman', w: 'marksman_bolt' },
    ];
    const pick = pool[(s.squad.length - 1) % pool.length];
    const ch = CHARACTERS[pick.ch];
    set({
      squad: [
        ...s.squad,
        {
          id: 'bot_' + Date.now() + '_' + s.squad.length,
          name: pick.name,
          characterId: pick.ch,
          primaryWeapon: pick.w,
          isHost: false,
          isSelf: false,
          ready: true,
          accentColor: ch.accentColor,
          emote: 'none',
        },
      ],
    });
    s.showToast(`${pick.name} joined squad (${s.squad.length + 1}/6)`);
  },

  kickTeammate: (id) => {
    set((s) => ({ squad: s.squad.filter((m) => m.id !== id || m.isSelf) }));
  },

  toggleSelfReady: () => {
    set((s) => ({
      squad: s.squad.map((m) => (m.isSelf ? { ...m, ready: !m.ready } : m)),
    }));
  },

  selectCharacter: (id) => {
    const s = get();
    if (!s.save.unlockedCharacters.includes(id)) return;
    const next = { ...s.save, selectedCharacter: id };
    set({
      save: next,
      squad: s.squad.map((m) =>
        m.isSelf ? { ...m, characterId: id, accentColor: CHARACTERS[id].accentColor } : m
      ),
    });
    void persistSave(next);
  },

  unlockCharacter: (id) => {
    const s = get();
    const cost = CHARACTERS[id].unlockCostCores;
    if (s.save.unlockedCharacters.includes(id) || s.save.researchCores < cost) {
      s.showToast('Not enough Research Cores');
      return;
    }
    const next: PlayerSaveData = {
      ...s.save,
      researchCores: s.save.researchCores - cost,
      unlockedCharacters: [...s.save.unlockedCharacters, id],
      selectedCharacter: id,
    };
    set({
      save: next,
      squad: s.squad.map((m) =>
        m.isSelf ? { ...m, characterId: id, accentColor: CHARACTERS[id].accentColor } : m
      ),
    });
    s.showToast(`Unlocked ${CHARACTERS[id].name}`);
    void persistSave(next);
  },

  equipPrimary: (id) => {
    const s = get();
    const next = { ...s.save, selectedPrimary: id };
    set({
      save: next,
      squad: s.squad.map((m) => (m.isSelf ? { ...m, primaryWeapon: id } : m)),
    });
    s.showToast(`Equipped ${WEAPONS[id].shortName}`);
    void persistSave(next);
  },

  equipSecondary: (id) => {
    const s = get();
    const next = { ...s.save, selectedSecondary: id };
    set({ save: next });
    void persistSave(next);
  },

  buyArmor: (tier) => {
    const s = get();
    const def = ARMORS[tier];
    if (s.save.credits < def.price) {
      s.showToast('Insufficient Signal Credits');
      return;
    }
    const next: PlayerSaveData = {
      ...s.save,
      credits: s.save.credits - def.price,
      armorTier: tier,
      armorDurability: Math.round(def.maxDurability * CHARACTERS[s.save.selectedCharacter].armorDurabilityMult),
    };
    set({ save: next });
    s.showToast(`Equipped ${def.name}`);
    void persistSave(next);
  },

  repairArmor: () => {
    const s = get();
    const def = ARMORS[s.save.armorTier];
    const maxDur = Math.round(def.maxDurability * CHARACTERS[s.save.selectedCharacter].armorDurabilityMult);
    const missing = Math.max(0, maxDur - s.save.armorDurability);
    const cost = missing * def.repairCostPerPoint;
    if (missing <= 0) return;
    if (s.save.credits < cost) {
      s.showToast('Insufficient credits to repair');
      return;
    }
    const next = { ...s.save, credits: s.save.credits - cost, armorDurability: maxDur };
    set({ save: next });
    s.showToast('Armor repaired to 100%');
    void persistSave(next);
  },

  buyThrowable: (id) => {
    const s = get();
    const def = THROWABLES[id];
    if (s.save.credits < def.price) {
      s.showToast('Insufficient Signal Credits');
      return;
    }
    const next: PlayerSaveData = {
      ...s.save,
      credits: s.save.credits - def.price,
      throwables: { ...s.save.throwables, [id]: (s.save.throwables[id] || 0) + 1 },
    };
    set({ save: next });
    s.showToast(`Bought ${def.name}`);
    void persistSave(next);
  },

  buyMedkit: () => {
    const s = get();
    if (s.save.credits < 180) {
      s.showToast('Insufficient Signal Credits');
      return;
    }
    const next = { ...s.save, credits: s.save.credits - 180, medkits: s.save.medkits + 1 };
    set({ save: next });
    s.showToast('Bought Field Medkit');
    void persistSave(next);
  },

  buySelfInjector: () => {
    const s = get();
    if (s.save.credits < 450) {
      s.showToast('Insufficient Signal Credits');
      return;
    }
    const next = { ...s.save, credits: s.save.credits - 450, selfInjector: s.save.selfInjector + 1 };
    set({ save: next });
    s.showToast('Bought Self-Injector');
    void persistSave(next);
  },

  sellStashItem: (uid) => {
    const s = get();
    const item = s.save.stash.find((i) => i.uid === uid);
    if (!item) return;
    const next: PlayerSaveData = {
      ...s.save,
      credits: s.save.credits + item.valueCredits,
      researchCores: s.save.researchCores + (item.valueCores || 0),
      stash: s.save.stash.filter((i) => i.uid !== uid),
    };
    set({ save: next });
    s.showToast(`Sold ${item.name} (+${item.valueCredits} Cr)`);
    void persistSave(next);
  },

  moveItemToLockBox: (uid) => {
    const s = get();
    const maxSlots = getLockBoxSlots(s.save.workshop.lockBoxLevel);
    if (s.save.lockBox.length >= maxSlots) {
      s.showToast('Lock Box full — upgrade in Workshop');
      return;
    }
    const item = s.save.stash.find((i) => i.uid === uid);
    if (!item) return;
    const next: PlayerSaveData = {
      ...s.save,
      stash: s.save.stash.filter((i) => i.uid !== uid),
      lockBox: [...s.save.lockBox, item],
    };
    set({ save: next });
    void persistSave(next);
  },

  moveItemToStash: (uid) => {
    const s = get();
    const item = s.save.lockBox.find((i) => i.uid === uid);
    if (!item) return;
    const next: PlayerSaveData = {
      ...s.save,
      lockBox: s.save.lockBox.filter((i) => i.uid !== uid),
      stash: [...s.save.stash, item],
    };
    set({ save: next });
    void persistSave(next);
  },

  upgradeWorkshop: (track) => {
    const s = get();
    const w = s.save.workshop;
    const coreCost =
      track === 'lockBoxLevel'
        ? w.lockBoxLevel === 1
          ? 3
          : 6
        : track === 'droneRank'
          ? 2 + w.droneRank * 2
          : track === 'staminaRank'
            ? 2 + w.staminaRank
            : 2 + w.weaponBenchRank * 2;
    const max = track === 'lockBoxLevel' || track === 'weaponBenchRank' ? 3 : 4;
    if (w[track] >= max) return;
    if (s.save.researchCores < coreCost) {
      s.showToast(`Need ${coreCost} Research Cores`);
      return;
    }
    const next: PlayerSaveData = {
      ...s.save,
      researchCores: s.save.researchCores - coreCost,
      workshop: { ...w, [track]: w[track] + 1 },
    };
    set({ save: next });
    s.showToast('Workshop upgrade complete');
    void persistSave(next);
  },

  toggleAttachment: (att) => {
    const s = get();
    const key = att === 'suppressor' ? 'hasSuppressor' : att === 'optic' ? 'hasOptic' : 'hasExtMag';
    const next = { ...s.save, [key]: !s.save[key] };
    set({ save: next });
    void persistSave(next);
  },

  claimMail: (mailId) => {
    const s = get();
    const msg = s.save.mail.find((m) => m.id === mailId);
    if (!msg) return;
    const next: PlayerSaveData = {
      ...s.save,
      credits: s.save.credits + (msg.credits || 0),
      stash: [...s.save.stash, ...msg.items],
      mail: s.save.mail.filter((m) => m.id !== mailId),
    };
    set({ save: next });
    s.showToast('Mail rewards claimed');
    void persistSave(next);
  },

  markMailRead: (mailId) => {
    const s = get();
    const next: PlayerSaveData = {
      ...s.save,
      mail: s.save.mail.map((m) => (m.id === mailId ? { ...m, read: true } : m)),
    };
    set({ save: next });
    void persistSave(next);
  },

  setHudPreset: (preset) => {
    const s = get();
    const next = {
      ...s.save,
      hudPreset: preset,
      hudLayout: HUD_PRESETS[preset].map((b) => ({ ...b })),
    };
    set({ save: next });
    void persistSave(next);
  },

  setHudLayout: (layout) => {
    const s = get();
    const next = { ...s.save, hudLayout: layout };
    set({ save: next });
    void persistSave(next);
  },

  updateSettings: (partial) => {
    const s = get();
    const next = { ...s.save, settings: { ...s.save.settings, ...partial } };
    set({ save: next });
    void persistSave(next);
  },

  replaceSave: (save) => {
    set({ save, squad: [makeSelfMember(save)] });
    void persistSave(save);
  },

  applyRaidOutcome: (result, remainingThrowables, remainingMeds, remainingInjector, finalArmorDur) => {
    const s = get();
    const newMail: MailMessage[] = [...s.save.mail];
    if (result.recoveredItems.length > 0) {
      newMail.unshift({
        id: 'mail_rec_' + Date.now(),
        title: `Recovery Drone Return (${result.recoveredItems.length} items)`,
        sender: 'Recovery Drone Network',
        timestamp: Date.now(),
        body: `Autonomous drone recovered ${result.recoveredItems.length} at-risk item(s) from Sector 04 (${Math.round(result.recoveryChance * 100)}% roll). Claim to transfer to your Stash.`,
        read: false,
        items: result.recoveredItems,
      });
    }

    const addedXp = result.extracted ? 120 + result.kills * 35 : 40 + result.kills * 20;
    const totalXp = s.save.xp + addedXp;
    const newLevel = 1 + Math.floor(totalXp / 300);

    const mergedLogs = Array.from(new Set([...s.save.extractedLogs, ...result.newLogs]));
    const next: PlayerSaveData = {
      ...s.save,
      xp: totalXp,
      level: newLevel,
      credits: s.save.credits + result.creditsEarned,
      researchCores: s.save.researchCores + result.coresEarned,
      stash: result.extracted ? [...s.save.stash, ...result.keptItems] : s.save.stash,
      lockBox: result.lockBoxItems,
      mail: newMail,
      extractedLogs: mergedLogs,
      throwables: result.mode === 'training' ? s.save.throwables : remainingThrowables,
      medkits: result.mode === 'training' ? s.save.medkits : remainingMeds,
      selfInjector: result.mode === 'training' ? s.save.selfInjector : remainingInjector,
      armorDurability: result.mode === 'training' ? s.save.armorDurability : Math.max(0, Math.round(finalArmorDur)),
    };
    set({ save: next, raidResult: result, screen: 'result' });
    void persistSave(next);
  },
}));
