export type AppScreen = 'lobby' | 'playing' | 'result';
export type GameMode = 'story' | 'scavenge' | 'training';
export type Difficulty = 'standard' | 'hardcore';
export type CameraPerspective = 'TPP' | 'FPP';
export type Stance = 'prone' | 'crouch' | 'stand';
export type PeekDir = -1 | 0 | 1;
export type EmoteType = 'none' | 'wave' | 'salute' | 'ready';

export type WeaponId = 'pistol_9mm' | 'smg_compact' | 'carbine_tac' | 'shotgun_pump' | 'marksman_bolt';
export type ThrowableId = 'flare' | 'frag' | 'emp';
export type CharacterId = 'scout' | 'medic' | 'technician' | 'vanguard' | 'scavenger' | 'marksman';
export type EnemyType = 'echo_stalker' | 'tunnel_lurker' | 'patrol_drone';
export type AIState = 'PATROL' | 'SUSPICIOUS' | 'COMBAT' | 'SEARCH' | 'RETURN' | 'STUNNED' | 'DEAD';

export type LobbyModal =
  | null
  | 'loadout'
  | 'market'
  | 'workshop'
  | 'characters'
  | 'command'
  | 'mail'
  | 'room'
  | 'settings'
  | 'hud_editor';

export interface WeaponDef {
  id: WeaponId;
  name: string;
  shortName: string;
  category: 'Sidearm' | 'SMG' | 'Rifle' | 'Shotgun' | 'Marksman';
  damage: number;
  headshotMult: number;
  fireRateMs: number;
  magSize: number;
  reserveAmmo: number;
  reloadMs: number;
  noiseRadius: number;
  suppressedNoiseRadius: number;
  defaultSuppressed: boolean;
  adsFov: number;
  spreadHip: number;
  spreadAds: number;
  pellets: number;
  range: number;
  recoil: number;
  price: number;
  color: string;
  auto: boolean;
  unlockBenchRank?: number;
}

export interface ThrowableDef {
  id: ThrowableId;
  name: string;
  shortName: string;
  description: string;
  noiseRadius: number;
  damage: number;
  radius: number;
  durationSec: number;
  price: number;
  color: string;
}

export interface ArmorDef {
  tier: 1 | 2 | 3 | 4;
  name: string;
  mitigation: number;
  maxDurability: number;
  price: number;
  repairCostPerPoint: number;
  color: string;
}

export interface CharacterDef {
  id: CharacterId;
  name: string;
  roleTitle: string;
  accentColor: string;
  unlockCostCores: number;
  passiveName: string;
  passiveDesc: string;
  activeName: string;
  activeDesc: string;
  cooldownSec: number;
  noiseMult: number;
  reviveSec: number;
  bonusBagSlots: number;
  recoveryBonus: number;
  weakPointBonus: number;
  armorDurabilityMult: number;
  hackSpeedMult: number;
}

export type ItemKind = 'weapon' | 'salvage' | 'core' | 'med' | 'throwable' | 'log';

export interface InventoryItem {
  uid: string;
  templateId: string;
  name: string;
  kind: ItemKind;
  valueCredits: number;
  valueCores?: number;
  weight: number;
  rarity: 'common' | 'uncommon' | 'rare' | 'relic';
  ownerId?: string;
  quantity?: number;
  logText?: string;
}

export interface MailMessage {
  id: string;
  title: string;
  sender: string;
  timestamp: number;
  body: string;
  read: boolean;
  items: InventoryItem[];
  credits?: number;
}

export interface SquadMember {
  id: string;
  name: string;
  characterId: CharacterId;
  primaryWeapon: WeaponId;
  isHost: boolean;
  isSelf: boolean;
  ready: boolean;
  accentColor: string;
  emote: EmoteType;
}

export interface WorkshopLevels {
  lockBoxLevel: 1 | 2 | 3; // 1=2x2(4), 2=2x3(6), 3=3x3(9)
  droneRank: number; // 0..4 (+10% each)
  staminaRank: number; // 0..4 (+10% each)
  weaponBenchRank: number; // 0..3 (unlocks suppressor, optic, ext mag)
}

export interface HudButtonConfig {
  id: string;
  label: string;
  x: number; // percentage 0..100
  y: number; // percentage 0..100
  scale: number; // 0.5..2.0
  opacity: number; // 0.15..1.0
}

export type HudPreset = '2finger' | '3finger' | '4finger';

export type InputMode = 'auto' | 'touch' | 'kbm';
export type GyroMode = 'off' | 'ads' | 'always';

export interface GameSettings {
  graphics: 'low' | 'medium' | 'high';
  fpsCap: 30 | 60;
  masterVolume: number;
  sensitivity: number;
  adsSensitivity: number;
  gyroEnabled: boolean;
  gyroMode: GyroMode;
  gyroHipSensitivity: number;
  gyroAdsSensitivity: number;
  gyroInvertX: boolean;
  gyroInvertY: boolean;
  showTouchControls: boolean;
  inputMode: InputMode;
  globalHudOpacity: number; // 0.2..1.0
  showLeftFire: boolean;
  adsHoldMode: boolean;
  peekHoldMode: boolean;
}

export interface PlayerSaveData {
  version: number;
  level: number;
  xp: number;
  credits: number;
  researchCores: number;
  unlockedCharacters: CharacterId[];
  selectedCharacter: CharacterId;
  selectedPrimary: WeaponId;
  selectedSecondary: WeaponId;
  armorTier: 1 | 2 | 3 | 4;
  armorDurability: number;
  hasSuppressor: boolean;
  hasOptic: boolean;
  hasExtMag: boolean;
  stash: InventoryItem[];
  lockBox: InventoryItem[];
  mail: MailMessage[];
  extractedLogs: string[];
  workshop: WorkshopLevels;
  throwables: Record<ThrowableId, number>;
  medkits: number;
  selfInjector: number;
  hudPreset: HudPreset;
  hudLayout: HudButtonConfig[];
  settings: GameSettings;
  checksum?: string;
}

export interface MinimapBlip {
  id: string;
  x: number;
  z: number;
  type: 'enemy' | 'drone' | 'loot' | 'crate' | 'extract_early' | 'extract_main' | 'terminal' | 'flare' | 'teammate' | 'dummy';
  state?: AIState;
  label?: string;
  yaw?: number;
}

export interface FloatingDamage {
  id: string;
  amount: number;
  weakPoint: boolean;
  screenX: number;
  screenY: number;
  createdAt: number;
}

export interface MatchHUDState {
  hp: number;
  maxHp: number;
  armor: number;
  maxArmor: number;
  stamina: number;
  maxStamina: number;
  stance: Stance;
  peek: PeekDir;
  perspective: CameraPerspective;
  isAds: boolean;
  flashlightOn: boolean;
  surfaceType: 'concrete' | 'puddle';
  noiseRadius: number;
  currentWeaponId: WeaponId;
  ammoInMag: number;
  reserveAmmo: number;
  isReloading: boolean;
  reloadProgress: number;
  activeThrowable: ThrowableId;
  throwableCounts: Record<ThrowableId, number>;
  medkits: number;
  selfInjectors: number;
  isDbno: boolean;
  dbnoTimer: number;
  skillCooldown: number;
  skillMaxCooldown: number;
  skillActiveTimer: number;
  matchTimeRemaining: number;
  earlyExtractOpen: boolean;
  terminalHacked: boolean;
  terminalProgress: number;
  blastDoorAlarm: boolean;
  blastDoorTimer: number;
  mainExtractOpen: boolean;
  extractProgress: number; // 0..8
  extractLabel: string | null;
  nearbyPrompt: string | null;
  zoneName: string;
  kills: number;
  headshots: number;
  damageDealt: number;
  lootValue: number;
  coresCollected: number;
  backpack: InventoryItem[];
  maxBackpackSlots: number;
  lockBox: InventoryItem[];
  maxLockBoxSlots: number;
  encumbrance: number; // 0..1
  playerX: number;
  playerZ: number;
  playerYaw: number;
  blips: MinimapBlip[];
  hitMarker: 'none' | 'normal' | 'weak' | 'kill';
  alertStatus: 'clear' | 'suspicious' | 'combat';
  damageFlash: number;
  pointerLocked: boolean;
  floatingDamages: FloatingDamage[];
  pingedEnemiesUntil: number;
  lootPingUntil: number;
  focusBreathUntil: number;
}

export interface RaidResult {
  extracted: boolean;
  mode: GameMode;
  extractType: 'early' | 'main' | 'training' | 'kia';
  durationSec: number;
  kills: number;
  headshots: number;
  creditsEarned: number;
  coresEarned: number;
  keptItems: InventoryItem[];
  lockBoxItems: InventoryItem[];
  lostItems: InventoryItem[];
  recoveredItems: InventoryItem[];
  recoveryChance: number;
  newLogs: string[];
}
