<div align="center">

<img src="yorunge-savunmasi/icon.svg" alt="ORBIT CORE Icon" width="112" height="112" />

# ORBIT CORE

**A Hybrid-Casual Roguelite 2D Vertical Arcade Space Shooter built with Godot 4.7+ & Statically Typed GDScript 2.0**

[![Godot Engine](https://img.shields.io/badge/Godot-4.7%2B-478CBF?style=for-the-badge&logo=godotengine&logoColor=white)](https://godotengine.org/)
[![GDScript](https://img.shields.io/badge/GDScript_2.0-Statically_Typed-2B6CB0?style=for-the-badge)](https://docs.godotengine.org/)
[![Platform](https://img.shields.io/badge/Platform-Android_(9%3A16_Portrait)-3DDC84?style=for-the-badge&logo=android&logoColor=white)](yorunge-savunmasi/export_presets.cfg)
[![Audio](https://img.shields.io/badge/Audio-100%25_Procedural_PCM-FF2E88?style=for-the-badge)](yorunge-savunmasi/autoload/AudioManager.gd)
[![Localization](https://img.shields.io/badge/Localization-EN_%7C_TR-FFD166?style=for-the-badge)](yorunge-savunmasi/scripts/Localization.gd)

</div>

---

## Overview

**ORBIT CORE** is a mobile-first vertical space shooter designed around crisp one-handed playability, high-contrast retro-neon visuals, and deep roguelite replayability. Players glide freely across the arena using responsive `1:1` relative touch dragging (or `WASD` / Arrow keys on desktop) while their starfighter automatically fires class-specific weapons upward against escalating enemy waves, orbital anomalies, and multi-phase bosses.

The project is engineered from the ground up with clean, decoupled software architecture—featuring **zero external audio files** (all 21 SFX & adaptive synth tracks are synthesized in real-time PCM), **100% statically typed GDScript 2.0**, offline live-ops systems, and a production-ready mobile monetization layer.

---

## Key Engineering Highlights

- **Strict Static Typing & Clean Architecture:** **27 GDScript 2.0 modules** and **8 scenes** structured around 4 ordered Autoload singletons (`SaveManager` → `AudioManager` → `AdManager` → `GameManager`) communicating through typed signals with zero circular dependencies.
- **100% Procedural Audio & Haptics Engine (`AudioManager.gd`):** Synthesizes **21 16-bit PCM `AudioStreamWAV` streams** at startup—**19 retro-neon SFX** played through an 18-channel rate-limited pool plus **2 adaptive synth pulse layers** (bass & arpeggio) whose BPM dynamically scales with wave number, Boss encounters, and Overdrive mode—paired with throttled Android haptics (`Input.vibrate_handheld`).
- **Hybrid Pixel-Art + Procedural HDR Rendering:** Pairs a 16-bit retro-neon 9-slice pixel-art UI kit (`38` lossless PNGs, frosted-glass blur shader, `Orbitron` & `Exo 2` typography) and evolving starfighter sprites (`25` sprites across 5 classes × 5 tiers) with real-time `_draw()` vector/HDR neon rendering for enemies, projectiles, lightning arcs, shockwaves, and particle bursts.
- **Offline Live-Ops & Meta-Progression:** Deterministic date/week-hashed **Daily Missions & Streak Bonuses**, Monday-aligned **Weekly Mutator Challenges**, **Class Mastery Milestones**, and a **Threat & Synergy Codex** backed by backward-compatible JSON persistence (`user://save_data.json`).
- **Mobile Production Polish & Monetization Layer:** Adaptive `1080x1920` (`canvas_items` / `expand`) portrait layout, notched-display `safe_area` margins across HUD and scrollable modals, Android background auto-pause/save (`NOTIFICATION_APPLICATION_PAUSED`), custom back-navigation handling, and an AdMob-ready `AdManager` abstraction covering **9 Rewarded Ad placements**, frequency-capped Interstitials, and `Remove Ads`.

---

## Gameplay & Features

### 5 Playable Spacecraft Classes
Each starfighter features **5 visual evolution tiers** (`assets/ships/`), a unique primary weapon mechanic, a class passive ability, and **3 Class Mastery milestones** (`100` / `350` / `800` kills) that unlock permanent golden weapon trails:

| Class | Primary Weapon | Passive Ability |
| :--- | :--- | :--- |
| **Neon Cyan** | **Pulse Blaster** — High-speed parallel & tight-spread neon laser bolts | **Aegis Shield** — Grants 1 hit-blocking shield charge each wave |
| **Solar Flare** | **Solar Scatter** — 5+ pellet plasma shotgun fan with heavy knockback | **Thermal Aura** — Periodically burns enemies near the spacecraft |
| **Void Plasma** | **Void Glaive** — Piercing boomerang energy discs with Ricochet support | **Gravity Well** — Slows nearby enemies by 25% |
| **Emerald Pulse** | **Bio-Mortar** — Explosive AoE plasma spheres (132 px splash radius) | **Nano-Regen** — Continuously regenerates spacecraft hull HP |
| **Cyber Gold** | **Sovereign Rail** — Instant piercing lightning lance + chain bounces | **Gold Overcharge** — +35% magnet range & bonus Overdrive charge |

### Roguelite Progression & Combat Systems
- **10 Upgrade Cards + 3 Synergy Evolutions:** Draft from 3 weighted cards after every wave (`Multi-Shot`, `Rapid Fire`, `Heavy Core`, `Ricochet`, `Piercing Laser`, `Orbital Drone`, `Frost Nova`, `Crit Overdrive`, `Magnet Field`, `Nano Repair`). Upgrading paired cards to Lv.2 unlocks prismatic **Weapon Evolutions**:
  - **Prism Lance** (`Multi-Shot` + `Piercing Laser`)
  - **Cryo Satellites** (`Orbital Drone` + `Frost Nova`)
  - **Storm Chain** (`Ricochet` + `Crit Overdrive`)
- **5 Enemy Archetypes & Boss Fights:** `Swarm`, `Tank`, `Splitter` (splits into 2 `Mini-Splitters`), `Orbiter`, and the multi-phase **Boss (`ORBITAL DREADNOUGHT`)** with 4 breakable orbital armor plates and minion summons.
- **In-Run Orbital Anomalies (Wave 4+):** Dynamic ~9-second arena events—**Meteor Shower** (shootable `CrystalMeteor` asteroids), **Solar Storm** (`+22%` fire rate & `+40%` projectile speed), and **EMP Field** (chain lightning slow & shock).
- **High-Agency Combat Loops:** Charged **Overdrive Plasma Beam**, **No-Hit Kill Streak Multiplier** (`x1.5` / `x2.0` / `x3.0`), **Supply Comet** flybys, **Post-Boss Tactical Supply Pod** (Shield Charge, Full Hull Repair, or Next Wave 2x Crystals), and **Run Build Recap** on Game Over.
- **Bilingual Live Localization (EN / TR):** Instant runtime language switching across all menus, HUDs, cards, missions, and codex entries via [Localization.gd](yorunge-savunmasi/scripts/Localization.gd).

---

## System Architecture

```mermaid
flowchart LR
    subgraph Autoloads["Autoload Singletons (Load Order)"]
        SM["SaveManager\n(JSON Persistence & Live-Ops)"]
        AM["AudioManager\n(21 Procedural WAVs & Haptics)"]
        AD["AdManager\n(Rewarded / Interstitial Mock SDK)"]
        GM["GameManager\n(State Machine & Combat Stats)"]
    end

    subgraph World["Main.tscn — World (PROCESS_MODE_PAUSABLE)"]
        BG["SpaceBackground"]
        AN["OrbitalAnomalyLayer"]
        CO["Core (Player Spacecraft)"]
        WM["WaveManager"]
        EN["Enemy / Boss / Comet / Meteor"]
        PR["Projectile & Crystal"]
        FX["EffectsManager (Hitstop, Shake, Particles)"]
    end

    subgraph UI["Main.tscn — UI CanvasLayer (PROCESS_MODE_ALWAYS)"]
        HUD["HUD (Wave, Score, Streak, HP, Aegis, Overdrive)"]
        MOD["Modals (Upgrades, Supply Pod, Missions/Codex, Skins, Settings)"]
    end

    SM --> GM
    GM <--> CO
    GM <--> WM
    CO --> PR
    WM --> EN
    GM --> FX
    GM --> AM
    UI <--> GM
    UI <--> SM
    UI <--> AD
```

---

## Project Structure

```text
orbit-core/
├── README.md                          # Project showcase & technical documentation
├── PROJECT.md                         # Full architecture, rules & coding standards
├── TODAY.md                           # Active daily engineering checklist
├── IDEAS.md                           # Feature backlog & implemented roadmap log
└── yorunge-savunmasi/                 # Godot 4.7+ project root (res://)
    ├── project.godot                  # Engine, viewport (1080x1920), input & autoload config
    ├── export_presets.cfg             # Android arm64-v8a release configuration
    ├── assets/
    │   ├── ui/                        # 38 lossless 9-slice pixel-art UI textures & icons
    │   ├── ships/                     # 25 evolving starfighter sprites (5 classes × 5 tiers)
    │   ├── icons/                     # Android launcher & adaptive icons
    │   └── bg/                        # Main menu deep-space nebula art
    ├── fonts/                         # Orbitron (display) & Exo 2 (body)
    ├── autoload/                      # SaveManager, AudioManager, AdManager, GameManager
    ├── scenes/                        # 8 scenes (Main, Core, Enemy, Projectile, Crystal, etc.)
    └── scripts/                       # 23 gameplay, UI, shader, database & localization scripts
```

---

## Getting Started

### Prerequisites
- **Godot Engine 4.7+** (Standard Edition)

### Run Locally
1. Clone the repository:
   ```bash
   git clone https://github.com/Muhammet-dg/orbit-core.git
   ```
2. Open Godot Engine → **Import** → select `yorunge-savunmasi/project.godot`.
3. Press **F5** to launch (`540x960` desktop preview window with touch emulation enabled; supports both mouse drag and `WASD` / Arrow keys).

### Headless Verification
Verify scene loading, static typing, and script compilation via CLI:
```bash
godot --headless --path ./yorunge-savunmasi --quit-after 10
```

### Android Build
Pre-configured in [export_presets.cfg](yorunge-savunmasi/export_presets.cfg) with package ID `com.orbitcore.defense`, `arm64-v8a`, immersive fullscreen mode, adaptive launcher icons, and `VIBRATE` permission.

---

## Documentation

- **[PROJECT.md](PROJECT.md)** — Detailed architecture specification, gameplay math, visual rules, and GDScript 2.0 standards.
- **[IDEAS.md](IDEAS.md)** — Historical log of implemented features (#1–#12) and upcoming roadmap concepts.

---

## Author

Developed by **Muhammet** — [@Muhammet-dg](https://github.com/Muhammet-dg)
