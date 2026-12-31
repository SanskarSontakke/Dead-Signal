# Dead Signal

A 3D tactical PvE extraction shooter vertical slice built with **React 19**, **TypeScript**, **Three.js (WebGL2)**, **Zustand**, **Dexie.js (IndexedDB)**, and the **Web Audio API**.

## Features
- **Live 3D Squad Lobby:** Rotatable Quarantine Platform diorama supporting 1–6 squad operators with emotes, LAN/WebRTC room PIN generator, and simulated co-op bots.
- **Dual Camera & Tactical Movement:** Instant **FPP / TPP** toggle (`V`), spring-arm camera collision, **ADS** (`RMB`), **Prone (`Z`) / Crouch (`C`) / Sprint (`Shift`) / Peek (`Q`/`E`)**, and **Flashlight discipline (`F`)**.
- **Stealth, Combat & AI (`10 Hz` FSM):** Real-time acoustic ring (`R_noise` with puddle `1.4x` multiplier), 5 weapon archetypes, 3 throwables (`Flare`, `Frag`, `EMP`), Armor Tiers 1–4, weak-point multipliers, and 3 AI archetypes (`Echo Stalker`, `Tunnel Lurker`, `Security Patrol Drone`).
- **Sector 04 Test Block & Training Ground:** Four interconnected zones (Outer Rain Street, Metro Concourse, Maintenance Vault, Blast Door Holdout) plus a Training Ground with static/moving targets and sound-radius floor rings.
- **Persistent Meta Progression:** IndexedDB save with SHA-256 checksum and Base64 export/import (`DSAVE1:`), Loadout & Stash, Lock Box (2×2 → 3×3), Black Market, Workshop, 6 Operators, Command Post logs, Recovery Drone Mail Inbox, and a Custom Touch Control Layout Editor (2/3/4-Finger Claw presets + share codes).

## Local Development
```bash
npm install
npm run dev
```

## Production Build
```bash
npm run build
npm run preview
```

## Deploy to Vercel
This repository is pre-configured with [`vercel.json`](vercel.json):
- **Framework Preset:** Vite
- **Build Command:** `npm run build`
- **Output Directory:** `dist`

Import `SanskarSontakke/Dead-Signal` on [Vercel](https://vercel.com/new) and deploy—no environment variables are required.