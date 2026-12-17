# 📜 PROJECT MANIFEST — Ashes of Vaeloria

> **Single Source of Truth for Context Persistence, Architecture, and Mandatory Testing & Auditing.**

---

## 1. Mandatory Testing & Audit Protocol

**RULE:** Every code, scene, resource, or localization change **MUST** pass the automated Godot headless audit suite before being committed or pushed.

### Audit Command (Windows PowerShell)
```powershell
Start-Process -FilePath "E:\Juegos instalados y programas\Godot\Godot_v4.7.2-stable_win64.exe" -ArgumentList '--headless --path "E:\Juegos instalados y programas\hashSlashGame" "res://tests/AuditRunner.tscn"' -Wait -PassThru -NoNewWindow
Get-Content "tests/audit_report.txt"
```
* **Pass Criterion:** Exit code `0` and `0 FAILED` in stdout (`[PASS]` for every check).
* **What `tests/AuditRunner.gd` Verifies:**
  1. All 7 Hero `.tres` presets (`kaelen`, `lyra`, `seraphina`, `thrain`, `sylvan`, `valeria`, `eldrin`) load with valid stats and localized EN/ES titles & backstories.
  2. `LocalizationManager` switches cleanly between `en` and `es` (`TranslationServer`).
  3. All 4 `DifficultyConfig` presets scale monotonically.
  4. `EquipmentData` percentage drop table produces `WEAPON`, `ARMOR`, and `ACCESSORY`, boss drops are `>= RARE`, and `GameManager.try_equip_loot()` equips/salvages properly.
  5. `BoonData` pool (`>= 6` blessings) registers in `GameManager.active_boons`.
  6. All 10 real CC0 audio assets (`forest_oakhaven.mp3`, `dungeon_catacombs.ogg`, `rain_bastion.ogg`, `forest_flute.ogg`, `boss_tension.ogg`, and 5 combat SFX) load as `AudioStream`.
  7. All 22 core `.tscn` scenes instantiate cleanly with zero broken paths or missing scripts.

---

## 2. Project Identity & Display Specs
* **Engine:** Godot 4.7.2 (`Forward Plus` / `mobile` renderer)
* **Base Viewport:** `640x360` (`canvas_items`, `expand` aspect, `Nearest` pixel-art filter)
* **Target Devices:** Android (tested for 20:9 Poco X6 Pro via `SafeAreaContainer.gd`), iOS, PC
* **Repository:** `https://github.com/anuark22/hashSlashGame` (`main`)

---

## 3. Autoloads (`project.godot`)
1. `LocalizationManager` (`scripts/core/LocalizationManager.gd`) — Auto-detects OS locale (`en`/`es`), loads `assets/localization/translations.csv`, persists to `user://settings.cfg`.
2. `AudioManager` (`scripts/core/AudioManager.gd`) — `Music`, `SFX`, `Ambience` (with Reverb in `default_bus_layout.tres`), pooled SFX players, looping music/ambience.
3. `GameManager` (`scripts/core/GameManager.gd`) — Selected `HeroStats`, `DifficultyConfig`, `equipped_weapon`, `equipped_armor`, `equipped_accessory`, `active_boons`, `souls`, and `touch_move_vector`.

---

## 4. Implemented Gameplay Systems
* **7 Playable Heroes:** Unique 4-ability kits in `scripts/player/BaseHero.gd` + `scripts/combat/Projectile.gd` + dash afterimages + simulated Z-axis jump.
* **10-Map Campaign (`2400px` traversal + dormant Bosses until `x >= 1660`):** `Map1_Oakhaven` (Vorlag) → `Map2_WhisperingMire` (Morwen) → `Map3_Catacombs` (Vaelen) → `Map4_SunkenCrypts` (Korgath) → `Map5_EmeraldBlight` (Thornmaw) → `Map6_ClockworkAbbey` (Chronos-Husk) → `Map7_MagmaForges` (Gorgar) → `Map8_Bastion` (Ignis) → `Map9_AshenRamparts` (Lady Vespera) → `Map10_Citadel` (Malakor) → `VictoryScreen.tscn`.
* **Progression & Loot:** Per-map Quests (`WeaponData` rewards), percentage-based `EquipmentData` drops (`LootDrop.tscn`), Hades-style 3-card `BoonSelect.tscn`, persistent Soul Upgrades (`UpgradeShop.tscn` saved to `user://save.cfg`), floating `DamageNumber.tscn`, `HiddenWall.tscn`, `SpikeHazard.tscn`, `PortalGate.tscn`, `GameOver.tscn`.
* **Architecture & Polish:** `TitleScreen.tscn` (Continue/New Game), `CheckpointShrine.tscn` (auto-save to `user://run_save.cfg`), ornate circular mobile icon `TouchControls.tscn`, lush Map 1 forest/houses/fireflies, `StateMachine.gd`, `ObjectPool.gd`, `ArenaBounds.tscn`, `TorchProp.tscn`, animated `hero_sheet.png`, and `docs/EXPORT_GUIDE.md`.
* **Documentation:** `README.md`, `docs/GDD.md`, `docs/TODO_BACKLOG.md`, `docs/EXPORT_GUIDE.md`, `assets/audio/README_AUDIO.md`.
