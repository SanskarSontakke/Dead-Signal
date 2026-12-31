class_name GameCatalog
extends RefCounted

const WEAPONS: Dictionary = {
	"carbine_tac": {
		"id": "carbine_tac",
		"name": "TAC-556 Carbine",
		"short": "TAC-556",
		"category": "Rifle",
		"damage": 34.0,
		"headshot_mult": 2.0,
		"fire_rate": 0.125,
		"mag_size": 30,
		"reserve_ammo": 150,
		"reload_time": 1.85,
		"noise_radius": 44.0,
		"sup_noise_radius": 12.0,
		"default_suppressed": true,
		"ads_fov": 48.0,
		"spread_hip": 0.024,
		"spread_ads": 0.005,
		"pellets": 1,
		"range": 120.0,
		"recoil": 0.018,
		"auto": true,
		"price": 1500,
		"color": Color(0.28, 0.34, 0.30)
	},
	"smg_compact": {
		"id": "smg_compact",
		"name": "MP-9 Compact SMG",
		"short": "MP-9",
		"category": "SMG",
		"damage": 22.0,
		"headshot_mult": 2.0,
		"fire_rate": 0.088,
		"mag_size": 32,
		"reserve_ammo": 160,
		"reload_time": 1.55,
		"noise_radius": 40.0,
		"sup_noise_radius": 11.0,
		"default_suppressed": false,
		"ads_fov": 52.0,
		"spread_hip": 0.032,
		"spread_ads": 0.009,
		"pellets": 1,
		"range": 70.0,
		"recoil": 0.014,
		"auto": true,
		"price": 900,
		"color": Color(0.32, 0.38, 0.42)
	},
	"pistol_9mm": {
		"id": "pistol_9mm",
		"name": "S-9 Suppressed Pistol",
		"short": "S-9 SUP",
		"category": "Sidearm",
		"damage": 24.0,
		"headshot_mult": 2.0,
		"fire_rate": 0.21,
		"mag_size": 15,
		"reserve_ammo": 90,
		"reload_time": 1.25,
		"noise_radius": 34.0,
		"sup_noise_radius": 9.0,
		"default_suppressed": true,
		"ads_fov": 56.0,
		"spread_hip": 0.02,
		"spread_ads": 0.006,
		"pellets": 1,
		"range": 75.0,
		"recoil": 0.012,
		"auto": false,
		"price": 0,
		"color": Color(0.38, 0.43, 0.48)
	},
	"shotgun_pump": {
		"id": "shotgun_pump",
		"name": "M870 Tactical Shotgun",
		"short": "M870-P",
		"category": "Shotgun",
		"damage": 16.0,
		"headshot_mult": 1.75,
		"fire_rate": 0.72,
		"mag_size": 6,
		"reserve_ammo": 36,
		"reload_time": 2.2,
		"noise_radius": 56.0,
		"sup_noise_radius": 28.0,
		"default_suppressed": false,
		"ads_fov": 58.0,
		"spread_hip": 0.072,
		"spread_ads": 0.048,
		"pellets": 7,
		"range": 30.0,
		"recoil": 0.045,
		"auto": false,
		"price": 1200,
		"color": Color(0.34, 0.30, 0.27)
	},
	"marksman_bolt": {
		"id": "marksman_bolt",
		"name": "DMR-7 Marksman Rifle",
		"short": "DMR-7",
		"category": "Marksman",
		"damage": 84.0,
		"headshot_mult": 2.25,
		"fire_rate": 0.85,
		"mag_size": 5,
		"reserve_ammo": 30,
		"reload_time": 2.15,
		"noise_radius": 58.0,
		"sup_noise_radius": 16.0,
		"default_suppressed": false,
		"ads_fov": 30.0,
		"spread_hip": 0.042,
		"spread_ads": 0.002,
		"pellets": 1,
		"range": 150.0,
		"recoil": 0.052,
		"auto": false,
		"price": 2200,
		"color": Color(0.24, 0.29, 0.34)
	}
}

const WEAPON_ORDER: Array[String] = [
	"carbine_tac", "smg_compact", "pistol_9mm", "shotgun_pump", "marksman_bolt"
]

const ARMORS: Dictionary = {
	1: { "tier": 1, "name": "T1 Improvised", "mitigation": 0.20, "max_dur": 60.0, "price": 300, "color": Color(0.54, 0.56, 0.58) },
	2: { "tier": 2, "name": "T2 Tactical", "mitigation": 0.35, "max_dur": 90.0, "price": 950, "color": Color(0.36, 0.48, 0.41) },
	3: { "tier": 3, "name": "T3 Military", "mitigation": 0.50, "max_dur": 125.0, "price": 2100, "color": Color(0.27, 0.44, 0.55) },
	4: { "tier": 4, "name": "T4 Prototype", "mitigation": 0.65, "max_dur": 165.0, "price": 4200, "color": Color(0.96, 0.65, 0.14) }
}

const THROWABLES: Dictionary = {
	"flare": { "id": "flare", "name": "Distraction Flare", "short": "FLARE", "noise_radius": 26.0, "damage": 0.0, "radius": 26.0, "duration": 10.0, "price": 120, "color": Color(1.0, 0.42, 0.17) },
	"frag": { "id": "frag", "name": "Frag Grenade", "short": "FRAG", "noise_radius": 48.0, "damage": 140.0, "radius": 8.5, "duration": 1.2, "price": 250, "color": Color(0.45, 0.51, 0.38) },
	"emp": { "id": "emp", "name": "EMP Grenade", "short": "EMP", "noise_radius": 18.0, "damage": 45.0, "radius": 12.0, "duration": 6.0, "price": 300, "color": Color(0.13, 0.83, 0.93) }
}

const CHARACTERS: Dictionary = {
	"scout": {
		"id": "scout", "name": "Scout", "title": "Recon Specialist",
		"accent": Color(0.13, 0.83, 0.93), "primary_suit": Color(0.16, 0.21, 0.26), "vest": Color(0.24, 0.29, 0.31),
		"unlock_cores": 0, "passive": "-25% footstep noise", "active": "Acoustic Pulse (35s)",
		"cooldown": 35.0, "noise_mult": 0.75, "revive_sec": 6.0, "bonus_slots": 0, "recovery_bonus": 0.0,
		"weak_bonus": 0.0, "armor_mult": 1.0, "hack_mult": 1.0
	},
	"medic": {
		"id": "medic", "name": "Medic", "title": "Field Surgeon",
		"accent": Color(0.06, 0.73, 0.51), "primary_suit": Color(0.18, 0.23, 0.24), "vest": Color(0.26, 0.31, 0.29),
		"unlock_cores": 4, "passive": "3.5s revive & faster medkits", "active": "Stim Injector +40 HP (45s)",
		"cooldown": 45.0, "noise_mult": 1.0, "revive_sec": 3.5, "bonus_slots": 0, "recovery_bonus": 0.0,
		"weak_bonus": 0.0, "armor_mult": 1.0, "hack_mult": 1.0
	},
	"technician": {
		"id": "technician", "name": "Technician", "title": "Systems Breacher",
		"accent": Color(0.96, 0.65, 0.14), "primary_suit": Color(0.19, 0.20, 0.22), "vest": Color(0.32, 0.28, 0.22),
		"unlock_cores": 5, "passive": "+40% terminal hack speed", "active": "Jammer Pulse stuns drones (40s)",
		"cooldown": 40.0, "noise_mult": 1.0, "revive_sec": 6.0, "bonus_slots": 0, "recovery_bonus": 0.0,
		"weak_bonus": 0.0, "armor_mult": 1.0, "hack_mult": 1.4
	},
	"vanguard": {
		"id": "vanguard", "name": "Vanguard", "title": "Heavy Breacher",
		"accent": Color(0.80, 0.84, 0.88), "primary_suit": Color(0.15, 0.18, 0.21), "vest": Color(0.28, 0.30, 0.34),
		"unlock_cores": 6, "passive": "+15% armor dur, low crouch recoil", "active": "Deployable Cover (50s)",
		"cooldown": 50.0, "noise_mult": 1.05, "revive_sec": 6.0, "bonus_slots": 0, "recovery_bonus": 0.0,
		"weak_bonus": 0.0, "armor_mult": 1.15, "hack_mult": 1.0
	},
	"scavenger": {
		"id": "scavenger", "name": "Scavenger", "title": "Salvage Runner",
		"accent": Color(0.64, 0.69, 0.54), "primary_suit": Color(0.22, 0.22, 0.19), "vest": Color(0.32, 0.30, 0.24),
		"unlock_cores": 5, "passive": "+4 Bag slots & +15% recovery", "active": "Loot Ping 25m (30s)",
		"cooldown": 30.0, "noise_mult": 0.95, "revive_sec": 6.0, "bonus_slots": 4, "recovery_bonus": 0.15,
		"weak_bonus": 0.0, "armor_mult": 1.0, "hack_mult": 1.0
	},
	"marksman": {
		"id": "marksman", "name": "Marksman", "title": "Overwatch Sniper",
		"accent": Color(0.94, 0.27, 0.27), "primary_suit": Color(0.17, 0.17, 0.19), "vest": Color(0.26, 0.22, 0.22),
		"unlock_cores": 7, "passive": "+15% weak-point DMR damage", "active": "Focus Breath zero sway (30s)",
		"cooldown": 30.0, "noise_mult": 1.0, "revive_sec": 6.0, "bonus_slots": 0, "recovery_bonus": 0.0,
		"weak_bonus": 0.15, "armor_mult": 1.0, "hack_mult": 1.0
	}
}

const CHARACTER_ORDER: Array[String] = [
	"scout", "medic", "technician", "vanguard", "scavenger", "marksman"
]

const LOOT_TEMPLATES: Array[Dictionary] = [
	{ "template_id": "relay_chip", "name": "Signal Relay Chip", "kind": "salvage", "value": 220, "cores": 0, "rarity": "common" },
	{ "template_id": "copper_coil", "name": "Transit Copper Coil", "kind": "salvage", "value": 180, "cores": 0, "rarity": "common" },
	{ "template_id": "optic_lens", "name": "Encrypted Optic Lens", "kind": "salvage", "value": 420, "cores": 0, "rarity": "uncommon" },
	{ "template_id": "blackbox", "name": "Metro Black Box", "kind": "salvage", "value": 680, "cores": 0, "rarity": "rare" },
	{ "template_id": "research_core", "name": "Research Core", "kind": "core", "value": 500, "cores": 2, "rarity": "relic" },
	{ "template_id": "med_pack", "name": "Field Medkit", "kind": "med", "value": 150, "cores": 0, "rarity": "common" }
]

const COMMAND_LOGS: Array[Dictionary] = [
	{ "id": "log_01", "code": "DS-04-A", "title": "Acoustic Collapse — Day 0", "excerpt": "Every siren across the harbor spiked to 190 dB for eleven seconds. Then the rain kept falling, and nothing answered the radio." },
	{ "id": "log_02", "code": "DS-04-B", "title": "Echo Stalker Field Note", "excerpt": "Optic nerves calcified shut. Do not sprint on flooded tile. Toss a flare behind a pillar and slip past with your lamp off." },
	{ "id": "log_03", "code": "DS-04-C", "title": "Vault Override Protocol", "excerpt": "Patrol Drones shrug off frontal hits. Target the glowing rear power core (2x) or disable their bus with an EMP grenade." },
	{ "id": "log_04", "code": "DS-04-D", "title": "Blast Door Holdout", "excerpt": "The bulkhead siren wakes every stalker in the block. Hold for 60 seconds. Pack your Lock Box before pulling the lever." }
]
