# ⚔️ ASHES OF VAELORIA — Game Design Document (GDD)

> **Master Design Document** | Engine: **Godot 4.x** | Platforms: **Android, iOS, PC (Multiplatform)** | Orientation: **Landscape (16:9 to 20:9)** | Repository: `github.com/anuark22/hashSlashGame`

---

## 1. Game Vision & Design Pillars

**Ashes of Vaeloria** is a **Dark Medieval Fantasy Pixel-Art Hack & Slash Action RPG** with **platforming and vertical exploration** elements. It blends the fast-paced, ability-driven combat of *Hades*, the expressive pixel art with *smear frames* and atmospheric 2D lighting of *Hyper Light Drifter* and *Katana Zero*, and the secret-filled dungeon crawling of *Hammerwatch* and *Dead Cells*.

### Core Design Pillars
1. **Tactile & Expressive Combat:** Attacks feature *hitstop*, subtle *screen shake*, directional *smear frames*, and animation canceling via *dash* or *jump*.
2. **4-Ability System + Combo-Charged Ultimate:** Inspired by *Hades*, each hero has 3 active skills plus 1 **Ultimate** charged by chaining combos and dealing damage (ranging from instant burst executions to temporary transformations).
3. **Platforming & Hidden Secrets:** While main combat takes place in 2.5D top-down/oblique arenas, maps include **simulated Z-axis jumping, elevated platforms, chasms, side-scrolling traversal segments, and destructible hidden walls** concealing relics, gold, and lore scrolls.
4. **Heroes with Soul & Tragedy:** 7 playable characters with distinct silhouettes, stats, animations, and backstories shaped by personal loss at the hands of the Demon King.
5. **Responsive Landscape Mobile-First & PC Ready:** Safe-area aware UI tested for wide 20:9 displays (e.g., Poco X6 Pro) and standard 16:9 screens, with full touch, keyboard/mouse, and gamepad support, plus **English & Spanish** localization.

---

## 2. Art Direction & Visual References

* **Pixel-Perfect Base Resolution:** `480x270` (`canvas_items` stretch with `expand` aspect ratio so 20:9 mobile screens show extra horizontal view with zero black bars).
* **Hybrid Perspective:** 2.5D oblique top-down combat arenas (*Hyper Light Drifter* / *Hammerwatch* / *Hades*) with **simulated Z-height** for jumping, elevated ledges, and destructible walls, paired with **2D side-scrolling platforming passages** (*Katana Zero*) for tower climbs and bridges.
* **Animation & Smear Frames:**
  * Every strike follows *anticipation → smear → follow-through → recovery*.
  * **Required animation states per hero:**
    1. `idle`
    2. `walk`
    3. `run` (with dust particles)
    4. `jump_start` / `jump_air` / `fall` / `land` (with dynamic ground shadow)
    5. `dash` (with colored afterimages)
    6. `attack_combo_1`, `attack_combo_2`, `attack_combo_3`
    7. `skill_1`, `skill_2`, `ultimate`
    8. `hurt` / `knockback`
    9. `death` / `victory_pose`
* **Lighting & HUD:** Dynamic `PointLight2D` sources on torches, enchanted weapons, and crystals; clean *Hades*-style HUD with pixel-art character portraits.

---

## 3. Main Lore & Story: *The Fall of Vaeloria*

### The World: Vaeloria
For centuries, the continent of **Vaeloria** thrived under the **Pact of the Seven Pillars**, an alliance of knightly orders, arcane circles, forest clans, and dwarven forges. Everything shattered on the **Night of the Crimson Eclipse**, when **Malakor, the Demon King of Ash**, broke the Abyssal Seal beneath the Obsidian Citadel.

Within a year, the Abyssal Tide swallowed the borderlands. Royal armies fell, cities burned or were corrupted by vile crystals, and hope nearly vanished.

### The Gathering of the Damned
Neither kings nor undefeated legions answered the final call—only **seven broken survivors**, each scarred by a personal tragedy caused by Malakor and his Generals. Gathering at the last bastion—the **Sanctuary of the Pale Flame**—they swore to descend into the corrupted heart of Vaeloria, reclaim the Seal shards, and destroy the Demon King.

---

## 4. The 7 Playable Heroes

### Base Stat Ranges
* **HP:** 80 – 200 | **ATK:** 10 – 28 | **DEF:** 5 – 25 | **SPD:** 120 – 220 px/s | **CRIT:** 5% – 25%

---

### 1. Kaelen, Knight of Ash *(Vanguard / Greatsword)*
* **Backstory & Motivation:** Former commander of the Oakhaven Royal Guard. During the siege, his younger brother was possessed by a lesser demon, forcing Kaelen to strike him down to save fleeing civilians. He wields his brother's shattered blade reforged with meteoric iron, seeking redemption and peace for his family's soul.
* **Visuals:** Cracked dark-steel heavy armor, tattered crimson cape, glowing runic greatsword.
* **Stats:** HP `160` | ATK `20` | DEF `18` | SPD `150` | CRIT `10%`
* **4-Ability Kit:**
  1. **Basic — Iron Cleave (3-hit combo):** Two wide arcs followed by a heavy lunging thrust.
  2. **Skill 1 — Skullbreaker:** Short leap slam that shatters shields and stuns (`1.2s`).
  3. **Skill 2 (Mobility) — Bastion Charge:** Shield-bash dash granting brief invulnerability and knockback.
  4. **Ultimate (100 Fury) — Judgment of the Pale Flame:** *Burst + Buff (6s)*. Slams his sword to unleash a fiery shockwave; for 6s attacks launch fire waves with +35% damage.

### 2. Lyra, Shadow of the Crow *(Assassin / Twin Daggers)*
* **Backstory & Motivation:** An orphan raised by the Guild of Whispers in the slums of Solis. When demonic legions slaughtered her entire guild while holding an escape route for the city's children, Lyra swore to hunt Malakor's generals in the dark.
* **Visuals:** Slate-blue hood, long flowing scarf, curved violet-glowing twin daggers.
* **Stats:** HP `95` | ATK `16` | DEF `7` | SPD `210` | CRIT `25%`
* **4-Ability Kit:**
  1. **Basic — Steel Dance (4-hit rapid combo):** Fast narrow-cone slashes with high crit chance.
  2. **Skill 1 — Blade Rain:** Throws 5 daggers in a fan that inflict *Bleed*.
  3. **Skill 2 (Mobility) — Shadow Step:** Short blink behind the nearest enemy, leaving a smoke decoy.
  4. **Ultimate (100 Fury) — Eclipse of a Thousand Cuts:** *Instant Execution*. Becomes untargetable and delivers 8 guaranteed-crit slashes around the target.

### 3. Seraphina, the Starweaver *(Elemental Mage / Control)*
* **Backstory & Motivation:** Prodigy apprentice of the Astral Tower. When cultists sabotaged the tower's arcane crystals, her mentor sacrificed herself to contain the blast, leaving Seraphina's left arm crystallized with unstable starlight. She fights to keep the world's magic from being devoured by the Abyss.
* **Visuals:** Midnight-blue robes with gold trim, floating hat, glowing cyan crystal left arm, astral staff.
* **Stats:** HP `85` | ATK `24` | DEF `6` | SPD `165` | CRIT `12%`
* **4-Ability Kit:**
  1. **Basic — Astral Orbs:** Fires homing mid-range arcane bolts (3rd hit explodes in a small AoE).
  2. **Skill 1 — Frost Nova:** Summons an ice ring that detonates after `0.5s`, freezing/slowing (`50%`).
  3. **Skill 2 (Mobility) — Ethereal Blink:** Instant dash that crosses low obstacles and leaves damaging starlight.
  4. **Ultimate (100 Fury) — Firmament Storm:** *Channeling AoE (4s)*. Calls down arcane meteors around her while moving slowly.

### 4. Thrain, Hammer of the Forge *(Tank / Juggernaut)*
* **Backstory & Motivation:** Master smith of the Khaz-Dûn Mines. Demons enslaved his clan to forge abyssal weapons and collapsed the deep galleries when Thrain led a revolt. The sole survivor of his hall, he forged his runic hammer from his people's last sacred anvil.
* **Visuals:** Stocky dwarf, braided orange beard with iron rings, bronze-gold chestplate, massive two-handed runic hammer.
* **Stats:** HP `200` | ATK `26` | DEF `25` | SPD `125` | CRIT `8%`
* **4-Ability Kit:**
  1. **Basic — Seismic Smash (2-hit heavy combo):** Wide sweep + overhead crush with massive knockback.
  2. **Skill 1 — Stone Skin & Taunt:** Grants a `25%` Max HP shield and pulls nearby enemies.
  3. **Skill 2 (Mobility) — Battering Leap:** Heavy short leap that creates a ground fissure launching enemies.
  4. **Ultimate (100 Fury) — Volcano's Fury:** *Transformation (8s)*. Hammer ignites with magma; gains stun immunity, +40% attack speed, and lava fissures on every hit.

### 5. Sylvan, the Moss Guardian *(Ranger / Beast Hunter)*
* **Backstory & Motivation:** Ancient protector of the Emerald Wood. Abyssal corruption rotted his village's Mother Tree, twisting his kin and woodland beasts into abominations. Sylvan had to hunt down his own transformed brethren to grant them peace.
* **Visuals:** Leaf-and-bark cloak, carved wooden mask with glowing amber eyes, luminous elderwood bow.
* **Stats:** HP `105` | ATK `19` | DEF `9` | SPD `190` | CRIT `20%`
* **4-Ability Kit:**
  1. **Basic — Agile Shot (3-arrow combo):** Fires while strafing; the 3rd arrow pierces enemies.
  2. **Skill 1 — Grasping Roots:** Fires a ground arrow that sprouts vines, rooting enemies for `2s`.
  3. **Skill 2 (Mobility) — Evasive Roll:** Directional dodge roll that auto-fires a quick arrow at the nearest foe.
  4. **Ultimate (100 Fury) — Rising Sun Arrow:** *Charged Piercing Beam*. Fires a giant spirit beam across the arena, dealing massive damage and healing Sylvan for a % of damage dealt.

### 6. Valeria, the Blood Penitent *(Berserker / Chain Scythe)*
* **Backstory & Motivation:** Former inquisitor of the Dawn Order who uncovered her high prelates' secret pact with a Demon Duke. Betrayed, branded with cursed runes, and thrown into the execution pits, she survived by mastering the very dark magic meant to destroy her.
* **Visuals:** Crimson-and-black gothic armor, short white hair, massive chained scythe, blood-red aura at low HP.
* **Stats:** HP `135` | ATK `23` | DEF `11` | SPD `180` | CRIT `15%`
* **4-Ability Kit:**
  1. **Basic — Crimson Reaper (3-hit combo):** Wide 270° scythe sweeps for crowd control.
  2. **Skill 1 — Blood Pact:** Sacrifices `10%` current HP to empower her next 4 hits with `15%` lifesteal.
  3. **Skill 2 (Mobility) — Chain Hook:** Throws her chained scythe to pull herself toward an enemy or wall.
  4. **Ultimate (100 Fury) — Abyssal Harvest:** *AoE Whirlwind + Heal (3s)*. Spins spectral scythes that pull enemies in and restore HP per kill.

### 7. Eldrin, the Wandering Chronomancer *(Martial Monk)*
* **Backstory & Motivation:** Monk of the Hourglass Monastery, keepers of the temporal flow. When Malakor fractured time in the Citadel, Eldrin was trapped in a loop watching his brothers die a hundred times before escaping. His hair turned white overnight, but he now bends split-seconds to strike before foes can blink.
* **Visuals:** Purple-and-gold monk robes, hourglass gauntlets, golden afterimage echoes.
* **Stats:** HP `120` | ATK `18` | DEF `13` | SPD `200` | CRIT `18%`
* **4-Ability Kit:**
  1. **Basic — Echo Fists (4-hit combo):** Rapid martial strikes that leave a temporal echo repeating the final hit `0.3s` later.
  2. **Skill 1 — Time Distortion:** Creates a slow-field (`-60%` enemy & projectile speed) for `3s`.
  3. **Skill 2 (Mobility) — Temporal Dash:** 2-charge dash that cleanses minor debuffs.
  4. **Ultimate (100 Fury) — Infinite Paradox:** *Time Stop (3.5s)*. Freezes enemies (slows bosses by 85%) and accumulates all damage dealt into a delayed detonation mark.

---

## 5. Combat, Platforming & Hidden Walls

* **Ultimate & Combo Gauge:** Every hit increments the combo counter (`4s` decay timer) and fills the Ultimate bar (`0% → 100%`), which persists between rooms.
* **Active Jumping (Simulated Z-Axis):** Dodge ground shockwaves, reach elevated platforms, and cross chasms.
* **Destructible Hidden Walls:** Subtle visual hints (wall cracks, discolored bricks, particle drafts). Hitting them with heavy attacks or skills breaks them open to reveal **Legendary Relics**, **Lore Scrolls**, **Healing Altars**, or **Soul Chests**.

---

## 6. Difficulty Levels

| Tier | Name | Enemy Modifiers | Extra Mechanics | Rewards |
| :--- | :--- | :--- | :--- | :--- |
| **1** | **Apprentice (Story)** | HP `80%`, DMG `75%` | Clearer hidden-wall hints; 1 revive per map | `1.0x` Souls |
| **2** | **Warrior (Standard)** | HP `100%`, DMG `100%` | Balanced core experience | `1.25x` Souls |
| **3** | **Veteran (Nightmare)** | HP `140%`, DMG `135%`, +15% ATK SPD | Bosses gain extra Phase 2 patterns | `1.6x` Souls + Rare Drops |
| **4** | **Abyss (Malakor)** | HP `200%`, DMG `175%`, frequent Elites | Active hazards, no auto-heal between rooms | `2.2x` Souls + Cosmetics |

---

## 7. Phase 1 Maps (First 3 Biomes)

1. **The Ruins of Oakhaven:** Burned forest village under the Crimson Eclipse. 5 combat rooms + 1 broken-bridge platforming room + 2 hidden walls. **Boss:** *Vorlag, Butcher of Ash* (2-phase ogre/demon with seismic axe leaps and fire spin).
2. **The Echoing Catacombs:** Damp stone dungeon with spectral green torches, spike pits, and floating platforms. 6 rooms + 3 hidden walls. **Boss:** *Necromancer Vaelen* (skeleton summons, cross-beams, and 3 shield crystals).
3. **The Iron Bastion:** Rain-soaked gothic fortress with parallax towers and vertical wall climbs. 7 rooms + 3 hidden walls. **Boss:** *General Ignis, Hand of Malakor* (fast melee duels + fiery spear rain).

---

## 8. Localization (EN / ES) & Technical Architecture

* **Localization:** Built with Godot's `TranslationServer`. Auto-detects `OS.get_locale_language()` (`es` or `en`, defaulting to `en`), persists user choice in `user://settings.cfg`, and allows live switching from the in-game Settings menu.
* **Folder Structure:** `docs/`, `assets/` (`sprites/`, `audio/`, `fonts/`, `localization/`), `scenes/` (`core/`, `player/`, `enemies/`, `maps/`, `interactables/`, `ui/`), `scripts/` (`components/`, `resources/`, `core/`, `player/`, `enemies/`, `interactables/`, `ui/`).
