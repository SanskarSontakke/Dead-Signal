import Dexie, { type Table } from 'dexie';
import { createInitialSave } from '../data/catalog';
import { PlayerSaveData } from '../types/game';

interface SaveRow {
  id: string;
  data: PlayerSaveData;
  updatedAt: number;
}

class DeadSignalDB extends Dexie {
  saves!: Table<SaveRow, string>;

  constructor() {
    super('DeadSignalDB');
    this.version(1).stores({
      saves: 'id, updatedAt',
    });
  }
}

const db = new DeadSignalDB();
const SAVE_KEY = 'primary_profile';

export async function computeChecksum(data: PlayerSaveData): Promise<string> {
  const clone: PlayerSaveData = { ...data, checksum: undefined };
  const text = JSON.stringify(clone);
  try {
    const encoded = new TextEncoder().encode(text);
    const hashBuffer = await crypto.subtle.digest('SHA-256', encoded);
    return Array.from(new Uint8Array(hashBuffer))
      .map((b) => b.toString(16).padStart(2, '0'))
      .join('')
      .slice(0, 16);
  } catch {
    let h = 2166136261;
    for (let i = 0; i < text.length; i++) {
      h ^= text.charCodeAt(i);
      h = Math.imul(h, 16777619);
    }
    return (h >>> 0).toString(16).padStart(8, '0');
  }
}

export async function loadSave(): Promise<PlayerSaveData> {
  try {
    const row = await db.saves.get(SAVE_KEY);
    if (row?.data) {
      const base = createInitialSave();
      const loadedLayout = row.data.hudLayout;
      const hasNewButtons =
        Array.isArray(loadedLayout) &&
        loadedLayout.some((b) => b.id === 'throwable') &&
        loadedLayout.some((b) => b.id === 'jump');
      return {
        ...base,
        ...row.data,
        hudLayout: hasNewButtons ? loadedLayout : base.hudLayout,
        workshop: { ...base.workshop, ...(row.data.workshop || {}) },
        settings: { ...base.settings, ...(row.data.settings || {}) },
        throwables: { ...base.throwables, ...(row.data.throwables || {}) },
      };
    }
  } catch {
    // Fallback to localStorage if IndexedDB is blocked
    try {
      const raw = localStorage.getItem('dead_signal_save');
      if (raw) {
        return { ...createInitialSave(), ...JSON.parse(raw) };
      }
    } catch {
      // ignore
    }
  }
  const initial = createInitialSave();
  await persistSave(initial);
  return initial;
}

export async function persistSave(data: PlayerSaveData): Promise<void> {
  const withChecksum: PlayerSaveData = {
    ...data,
    checksum: await computeChecksum(data),
  };
  try {
    await db.saves.put({ id: SAVE_KEY, data: withChecksum, updatedAt: Date.now() });
  } catch {
    try {
      localStorage.setItem('dead_signal_save', JSON.stringify(withChecksum));
    } catch {
      // ignore
    }
  }
}

export async function exportSaveCode(data: PlayerSaveData): Promise<string> {
  const withChecksum = { ...data, checksum: await computeChecksum(data) };
  const json = JSON.stringify(withChecksum);
  const bytes = new TextEncoder().encode(json);
  let binary = '';
  bytes.forEach((b) => (binary += String.fromCharCode(b)));
  return 'DSAVE1:' + btoa(binary);
}

export async function importSaveCode(code: string): Promise<PlayerSaveData | null> {
  try {
    const clean = code.trim().replace(/^DSAVE1:/, '');
    const binary = atob(clean);
    const bytes = Uint8Array.from(binary, (c) => c.charCodeAt(0));
    const json = new TextDecoder().decode(bytes);
    const parsed = JSON.parse(json) as PlayerSaveData;
    if (!parsed || typeof parsed.credits !== 'number' || !parsed.selectedCharacter) {
      return null;
    }
    return { ...createInitialSave(), ...parsed };
  } catch {
    return null;
  }
}
