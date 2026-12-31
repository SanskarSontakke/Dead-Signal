class_name GameCatalog
extends RefCounted

const OPTIC_ORDER: Array[String] = ["iron", "red_dot", "holo", "2x", "3x", "4x", "6x", "8x"]

const OPTICS: Dictionary = {
	"iron": { "id": "iron", "name": "Iron Sights", "short": "IRON", "min_zoom": 1.0, "max_zoom": 1.0, "sens_key": "tpp_no_scope", "vignette": false },
	"red_dot": { "id": "red_dot", "name": "Red Dot Sight", "short": "RD", "min_zoom": 1.25, "max_zoom": 1.25, "sens_key": "red_dot", "vignette": false },
	"holo": { "id": "holo", "name": "Holographic Sight", "short": "HOLO", "min_zoom": 1.35, "max_zoom": 1.35, "sens_key": "red_dot", "vignette": false },
	"2x": { "id": "2x", "name": "2x Aimpoint", "short": "2X", "min_zoom": 2.0, "max_zoom": 2.0, "sens_key": "2x", "vignette": true },
	"3x": { "id": "3x", "name": "3x Tactical", "short": "3X", "min_zoom": 3.0, "max_zoom": 3.0, "sens_key": "3x", "vignette": true },
	"4x": { "id": "4x", "name": "4x ACOG BDC", "short": "4X", "min_zoom": 4.0, "max_zoom": 4.0, "sens_key": "4x", "vignette": true },
	"6x": { "id": "6x", "name": "6x Variable (3x-6x)", "short": "6X", "min_zoom": 3.0, "max_zoom": 6.0, "sens_key": "6x", "vignette": true },
	"8x": { "id": "8x", "name": "8x Sniper (4x-8x)", "short": "8X", "min_zoom": 4.0, "max_zoom": 8.0, "sens_key": "8x", "vignette": true }
}

const WEAPONS: Dictionary = {
	"m416": {
		"id": "m416", "name": "M416 (TAC-556)", "short": "M416", "class": "AR", "caliber": "5.56mm",
		"modes": ["AUTO", "SINGLE"], "damage": 41.0, "headshot_mult": 2.1, "fire_rate": 0.086,
		"mag_size": 30, "reserve_ammo": 180, "reload_time": 1.9, "velocity": 880.0, "drag": 0.08,
		"v_recoil": 0.017, "h_recoil": 0.008, "first_shot_mult": 1.25, "recovery": 11.0,
		"spread_hip": 0.028, "spread_ads": 0.003, "pellets": 1, "noise": 44.0, "sup_noise": 14.0,
		"default_suppressed": false, "audio": "ar_556", "action": "auto", "slot": "primary",
		"price": 1500, "color": Color(0.24, 0.27, 0.25)
	},
	"akm": {
		"id": "akm", "name": "AKM-762", "short": "AKM", "class": "AR", "caliber": "7.62mm",
		"modes": ["AUTO", "SINGLE"], "damage": 48.0, "headshot_mult": 2.1, "fire_rate": 0.10,
		"mag_size": 30, "reserve_ammo": 150, "reload_time": 2.1, "velocity": 715.0, "drag": 0.11,
		"v_recoil": 0.027, "h_recoil": 0.014, "first_shot_mult": 1.35, "recovery": 9.0,
		"spread_hip": 0.034, "spread_ads": 0.004, "pellets": 1, "noise": 48.0, "sup_noise": 16.0,
		"default_suppressed": false, "audio": "ar_762", "action": "auto", "slot": "primary",
		"price": 1600, "color": Color(0.28, 0.21, 0.15)
	},
	"scar_l": {
		"id": "scar_l", "name": "SCAR-L", "short": "SCAR-L", "class": "AR", "caliber": "5.56mm",
		"modes": ["AUTO", "SINGLE"], "damage": 41.0, "headshot_mult": 2.1, "fire_rate": 0.096,
		"mag_size": 30, "reserve_ammo": 180, "reload_time": 1.95, "velocity": 870.0, "drag": 0.08,
		"v_recoil": 0.015, "h_recoil": 0.007, "first_shot_mult": 1.18, "recovery": 12.0,
		"spread_hip": 0.026, "spread_ads": 0.003, "pellets": 1, "noise": 44.0, "sup_noise": 14.0,
		"default_suppressed": false, "audio": "ar_556", "action": "auto", "slot": "primary",
		"price": 1550, "color": Color(0.58, 0.50, 0.36)
	},
	"m16a4": {
		"id": "m16a4", "name": "M16A4", "short": "M16A4", "class": "AR", "caliber": "5.56mm",
		"modes": ["BURST", "SINGLE"], "damage": 43.0, "headshot_mult": 2.1, "fire_rate": 0.078,
		"mag_size": 30, "reserve_ammo": 180, "reload_time": 1.85, "velocity": 900.0, "drag": 0.07,
		"v_recoil": 0.019, "h_recoil": 0.006, "first_shot_mult": 1.2, "recovery": 11.5,
		"spread_hip": 0.030, "spread_ads": 0.0025, "pellets": 1, "noise": 45.0, "sup_noise": 14.0,
		"default_suppressed": false, "audio": "ar_556", "action": "burst", "slot": "primary",
		"price": 1400, "color": Color(0.20, 0.22, 0.24)
	},
	"ump45": {
		"id": "ump45", "name": "UMP-45", "short": "UMP-45", "class": "SMG", "caliber": ".45 ACP",
		"modes": ["AUTO", "BURST", "SINGLE"], "damage": 39.0, "headshot_mult": 1.85, "fire_rate": 0.092,
		"mag_size": 25, "reserve_ammo": 150, "reload_time": 1.6, "velocity": 380.0, "drag": 0.16,
		"v_recoil": 0.012, "h_recoil": 0.006, "first_shot_mult": 1.15, "recovery": 14.0,
		"spread_hip": 0.022, "spread_ads": 0.006, "pellets": 1, "noise": 36.0, "sup_noise": 10.0,
		"default_suppressed": true, "audio": "smg", "action": "auto", "slot": "primary",
		"price": 1000, "color": Color(0.23, 0.25, 0.28)
	},
	"vector": {
		"id": "vector", "name": "MP-9 / Vector", "short": "VECTOR", "class": "SMG", "caliber": "9mm",
		"modes": ["AUTO", "BURST", "SINGLE"], "damage": 31.0, "headshot_mult": 1.85, "fire_rate": 0.056,
		"mag_size": 28, "reserve_ammo": 180, "reload_time": 1.55, "velocity": 360.0, "drag": 0.18,
		"v_recoil": 0.013, "h_recoil": 0.009, "first_shot_mult": 1.12, "recovery": 14.5,
		"spread_hip": 0.024, "spread_ads": 0.007, "pellets": 1, "noise": 35.0, "sup_noise": 9.0,
		"default_suppressed": false, "audio": "smg", "action": "auto", "slot": "primary",
		"price": 1150, "color": Color(0.30, 0.34, 0.37)
	},
	"mini14": {
		"id": "mini14", "name": "Mini-14", "short": "MINI-14", "class": "DMR", "caliber": "5.56mm",
		"modes": ["SINGLE"], "damage": 48.0, "headshot_mult": 2.25, "fire_rate": 0.13,
		"mag_size": 20, "reserve_ammo": 100, "reload_time": 2.0, "velocity": 960.0, "drag": 0.05,
		"v_recoil": 0.022, "h_recoil": 0.006, "first_shot_mult": 1.1, "recovery": 12.0,
		"spread_hip": 0.036, "spread_ads": 0.002, "pellets": 1, "noise": 48.0, "sup_noise": 15.0,
		"default_suppressed": false, "audio": "ar_556", "action": "semi", "slot": "primary",
		"price": 1850, "color": Color(0.36, 0.38, 0.40)
	},
	"slr": {
		"id": "slr", "name": "SLR-762", "short": "SLR", "class": "DMR", "caliber": "7.62mm",
		"modes": ["SINGLE"], "damage": 58.0, "headshot_mult": 2.3, "fire_rate": 0.155,
		"mag_size": 10, "reserve_ammo": 80, "reload_time": 2.15, "velocity": 840.0, "drag": 0.07,
		"v_recoil": 0.034, "h_recoil": 0.011, "first_shot_mult": 1.15, "recovery": 9.5,
		"spread_hip": 0.042, "spread_ads": 0.002, "pellets": 1, "noise": 52.0, "sup_noise": 16.0,
		"default_suppressed": false, "audio": "ar_762", "action": "semi", "slot": "primary",
		"price": 2100, "color": Color(0.30, 0.28, 0.26)
	},
	"kar98k": {
		"id": "kar98k", "name": "Kar98k", "short": "KAR98K", "class": "SR", "caliber": "7.62mm",
		"modes": ["SINGLE"], "damage": 79.0, "headshot_mult": 2.5, "fire_rate": 1.15,
		"mag_size": 5, "reserve_ammo": 40, "reload_time": 2.45, "velocity": 790.0, "drag": 0.06,
		"v_recoil": 0.048, "h_recoil": 0.006, "first_shot_mult": 1.0, "recovery": 7.5,
		"spread_hip": 0.055, "spread_ads": 0.0008, "pellets": 1, "noise": 62.0, "sup_noise": 20.0,
		"default_suppressed": false, "audio": "sniper", "action": "bolt", "slot": "primary",
		"price": 2300, "color": Color(0.42, 0.27, 0.16)
	},
	"awm": {
		"id": "awm", "name": "AWM-300", "short": "AWM", "class": "SR", "caliber": ".300 Mag",
		"modes": ["SINGLE"], "damage": 120.0, "headshot_mult": 2.5, "fire_rate": 1.35,
		"mag_size": 5, "reserve_ammo": 25, "reload_time": 2.6, "velocity": 945.0, "drag": 0.04,
		"v_recoil": 0.058, "h_recoil": 0.005, "first_shot_mult": 1.0, "recovery": 7.0,
		"spread_hip": 0.06, "spread_ads": 0.0005, "pellets": 1, "noise": 70.0, "sup_noise": 22.0,
		"default_suppressed": false, "audio": "sniper", "action": "bolt", "slot": "primary",
		"price": 3400, "color": Color(0.32, 0.37, 0.24)
	},
	"m870": {
		"id": "m870", "name": "M870 Pump", "short": "M870", "class": "Shotgun", "caliber": "12 Gauge",
		"modes": ["SINGLE"], "damage": 18.0, "headshot_mult": 1.75, "fire_rate": 0.72,
		"mag_size": 6, "reserve_ammo": 36, "reload_time": 2.2, "velocity": 380.0, "drag": 0.26,
		"v_recoil": 0.052, "h_recoil": 0.015, "first_shot_mult": 1.0, "recovery": 8.5,
		"spread_hip": 0.068, "spread_ads": 0.046, "pellets": 8, "noise": 56.0, "sup_noise": 28.0,
		"default_suppressed": false, "audio": "shotgun", "action": "pump", "slot": "primary",
		"price": 1200, "color": Color(0.26, 0.24, 0.22)
	},
	"p18c": {
		"id": "p18c", "name": "P18C / S-9", "short": "P18C", "class": "Pistol", "caliber": "9mm",
		"modes": ["AUTO", "SINGLE"], "damage": 23.0, "headshot_mult": 2.0, "fire_rate": 0.065,
		"mag_size": 17, "reserve_ammo": 90, "reload_time": 1.35, "velocity": 375.0, "drag": 0.19,
		"v_recoil": 0.016, "h_recoil": 0.011, "first_shot_mult": 1.15, "recovery": 13.0,
		"spread_hip": 0.032, "spread_ads": 0.01, "pellets": 1, "noise": 34.0, "sup_noise": 9.0,
		"default_suppressed": true, "audio": "smg", "action": "auto", "slot": "pistol",
		"price": 0, "color": Color(0.28, 0.31, 0.35)
	}
}

const WEAPON_ORDER: Array[String] = [
	"m416", "akm", "scar_l", "m16a4", "ump45", "vector", "mini14", "slr", "kar98k", "awm", "m870", "p18c"
]

const PRIMARY_ORDER: Array[String] = [
	"m416", "akm", "scar_l", "m16a4", "ump45", "vector", "mini14", "slr", "kar98k", "awm", "m870"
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
	"smoke": { "id": "smoke", "name": "Smoke Grenade", "short": "SMOKE", "noise_radius": 12.0, "damage": 0.0, "radius": 8.0, "duration": 14.0, "price": 150, "color": Color(0.75, 0.80, 0.84) },
	"emp": { "id": "emp", "name": "EMP Grenade", "short": "EMP", "noise_radius": 18.0, "damage": 45.0, "radius": 12.0, "duration": 6.0, "price": 300, "color": Color(0.13, 0.83, 0.93) }
}

const THROWABLE_ORDER: Array[String] = ["frag", "smoke", "flare", "emp"]

const CHARACTERS: Dictionary = {
	"scout": {
		"id": "scout", "name": "Scout", "title": "Recon Specialist",
		"accent": Color(0.13, 0.83, 0.93), "primary_suit": Color(0.18, 0.23, 0.28), "vest": Color(0.26, 0.31, 0.33),
		"unlock_cores": 0, "passive": "-25% footstep noise", "active": "Acoustic Pulse (35s)",
		"cooldown": 35.0, "noise_mult": 0.75, "revive_sec": 6.0, "bonus_slots": 0, "recovery_bonus": 0.0,
		"weak_bonus": 0.0, "armor_mult": 1.0, "hack_mult": 1.0
	},
	"medic": {
		"id": "medic", "name": "Medic", "title": "Field Surgeon",
		"accent": Color(0.06, 0.73, 0.51), "primary_suit": Color(0.18, 0.24, 0.25), "vest": Color(0.27, 0.33, 0.30),
		"unlock_cores": 4, "passive": "3.5s revive & faster medkits", "active": "Stim Injector +40 HP (45s)",
		"cooldown": 45.0, "noise_mult": 1.0, "revive_sec": 3.5, "bonus_slots": 0, "recovery_bonus": 0.0,
		"weak_bonus": 0.0, "armor_mult": 1.0, "hack_mult": 1.0
	},
	"technician": {
		"id": "technician", "name": "Technician", "title": "Systems Breacher",
		"accent": Color(0.96, 0.65, 0.14), "primary_suit": Color(0.20, 0.21, 0.24), "vest": Color(0.34, 0.29, 0.22),
		"unlock_cores": 5, "passive": "+40% terminal hack speed", "active": "Jammer Pulse stuns drones (40s)",
		"cooldown": 40.0, "noise_mult": 1.0, "revive_sec": 6.0, "bonus_slots": 0, "recovery_bonus": 0.0,
		"weak_bonus": 0.0, "armor_mult": 1.0, "hack_mult": 1.4
	},
	"vanguard": {
		"id": "vanguard", "name": "Vanguard", "title": "Heavy Breacher",
		"accent": Color(0.80, 0.84, 0.88), "primary_suit": Color(0.16, 0.19, 0.22), "vest": Color(0.29, 0.31, 0.35),
		"unlock_cores": 6, "passive": "+15% armor dur, low crouch recoil", "active": "Deployable Cover (50s)",
		"cooldown": 50.0, "noise_mult": 1.05, "revive_sec": 6.0, "bonus_slots": 0, "recovery_bonus": 0.0,
		"weak_bonus": 0.0, "armor_mult": 1.15, "hack_mult": 1.0
	},
	"scavenger": {
		"id": "scavenger", "name": "Scavenger", "title": "Salvage Runner",
		"accent": Color(0.64, 0.69, 0.54), "primary_suit": Color(0.23, 0.23, 0.19), "vest": Color(0.34, 0.31, 0.25),
		"unlock_cores": 5, "passive": "+4 Bag slots & +15% recovery", "active": "Loot Ping 25m (30s)",
		"cooldown": 30.0, "noise_mult": 0.95, "revive_sec": 6.0, "bonus_slots": 4, "recovery_bonus": 0.15,
		"weak_bonus": 0.0, "armor_mult": 1.0, "hack_mult": 1.0
	},
	"marksman": {
		"id": "marksman", "name": "Marksman", "title": "Overwatch Sniper",
		"accent": Color(0.94, 0.27, 0.27), "primary_suit": Color(0.18, 0.18, 0.20), "vest": Color(0.27, 0.23, 0.22),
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

static func normalize_weapon_id(id: String) -> String:
	if WEAPONS.has(id):
		return id
	match id:
		"carbine_tac": return "m416"
		"smg_compact": return "vector"
		"pistol_9mm": return "p18c"
		"shotgun_pump": return "m870"
		"marksman_bolt": return "awm"
	return "m416"

static func get_reticle_color(name: String) -> Color:
	match name:
		"Red": return Color(1.0, 0.22, 0.22)
		"Green": return Color(0.18, 0.96, 0.42)
		"Cyan": return Color(0.13, 0.88, 0.98)
		"Yellow": return Color(1.0, 0.88, 0.16)
		_: return Color(0.97, 0.98, 1.0)
