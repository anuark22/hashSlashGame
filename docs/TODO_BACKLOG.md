# 📋 Ashes of Vaeloria — Production Backlog

Milestone-driven checklist tracking everything completed and pending across all phases.

---

## 🔧 Phase 0: Project Setup, Localization & Repository
- [x] Create Game Design Document (`docs/GDD.md`)
- [x] Create Production Backlog (`docs/TODO_BACKLOG.md`)
- [x] Create professional GitHub `README.md` (`anuark22`)
- [x] Initialize **Godot 4.x** project (`project.godot`) at `480x270` pixel-perfect with `expand` aspect for 20:9 (Poco X6 Pro) & 16:9 screens
- [x] Configure `.gitignore` for Godot 4
- [x] Initialize Git repository and push to `https://github.com/anuark22/hashSlashGame`
- [x] Implement **EN / ES Localization** (`TranslationServer` + system language auto-detect + Settings menu switcher)

---

## 🎮 Phase 1: Core Gameplay & Vertical Slice (First 3 Maps)

### 1.1 Core Systems & Components
- [x] `HealthComponent`, `HitboxComponent`, `HurtboxComponent`, `ComboSystem`
- [x] `BaseHero.gd` 2.5D movement + simulated Z-axis jump + 3-hit combo + Skill 1 + Dash + Ultimate
- [x] `SafeAreaContainer.gd` + `TouchControls.gd` (responsive mobile virtual joystick & ergonomic action buttons)
- [x] `HiddenWall.gd` destructible secret walls
- [x] `StateMachine.gd` & `State.gd` finite state machine for heroes/bosses
- [x] AudioManager (real CC0 SFX, wind/rain ambience, boss tension music + Reverb bus)

### 1.2 Hero Roster & Selection
- [x] Create `.tres` `HeroStats` presets for all 7 heroes (Kaelen, Lyra, Seraphina, Thrain, Sylvan, Valeria, Eldrin)
- [x] Build **Hero Selection Screen** (stats preview, tragic backstory & difficulty in EN/ES)
- [x] Animated 8-frame pixel-art hero sprite sheet (`hero_sheet.png` with idle, run, attack smear) + tiled biome floors & `TorchProp` 2D lights

### 1.3 Cinematics, UI & First 3 Maps
- [x] Intro Cinematic (*Night of the Crimson Eclipse*) with EN/ES dialogue
- [x] **Map 1 — Ruins of Oakhaven** (playable layout + 2 hidden walls + Lore Scroll) + Boss: *Vorlag, Butcher of Ash* (2 phases)
- [x] **Map 2 — Echoing Catacombs** + Boss: *Necromancer Vaelen*
- [x] **Map 3 — Iron Bastion** + Boss: *General Ignis, Hand of Malakor*

---

## 🛡️ Phase 2: Full Roster & Progression
- [x] Implement all 7 heroes' unique 4-ability kits (Kaelen, Lyra, Seraphina, Thrain, Sylvan, Valeria, Eldrin)
- [x] In-run **Relics / Boons** selection system (pick 1 of 3 Hades-style blessings)
- [x] Implement full **Difficulty Tiers** (*Apprentice, Warrior, Veteran, Abyss* including `boss_extra_patterns`)
- [x] **Sanctuary Upgrades Shop** (spend Souls on permanent Vitality, Might, Swiftness, Fortune ranks saved to `user://save.cfg`)

---

## 🔥 Phase 3: Final Biomes, Polish & Multiplatform Export
- [x] Final Biome (**Map 4 — The Obsidian Throne**) + 3-Phase Final Boss **Malakor, Demon King of Ash** + **Victory Screen**
- [x] Mobile performance optimization (`ObjectPool.gd` + `ArenaBounds.tscn` + `640x360` expand aspect for Poco X6 Pro)
- [ ] Export & test builds for **Android (APK/AAB)**, **iOS**, and **PC (Windows/Linux)** (see `docs/EXPORT_GUIDE.md`)
