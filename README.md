# GUNAROK

A 2D historical & mythological fighting game where history's greatest warriors clash across 10 arenas — and challenge the 5 Mythic Gods.  
**GAMDES1 — Game Design and Development**, BSCS IAC1, University of Baguio.  
**BOPAA Team:** Acejo, Asas, Bulong, Osian, Puguon.

---

## Controls (Default — Fully Remappable via `CONTROLS [F1]`)

| Action | Player 1 (Keyboard) | Player 2 (1-KB Shared) | Gamepad / Fightstick |
| --- | --- | --- | --- |
| Move / Dash (Double-Tap) | `A` / `D` | `←` / `→` | D-Pad / Left Stick |
| Jump / Crouch | `W` / `S` | `↑` / `↓` | D-Pad / Left Stick |
| Block / Just-Parry | Hold Back / Tap Back | Hold Back / Tap Back | Hold Back / Tap Back |
| Light Attack | `U` | `K` | `X` / Square |
| Heavy Attack | `I` | `L` | `Y` / Triangle |
| Seize / Grab / Throw Tech | `O` | `;` | `B` / Circle |
| Ultimate Art (100% Meter) | `P` | `Enter` | `RT` / R2 |
| Skill Macro (`L + H`) | `J` (or `U+I` + Direction) | `'` (or `K+L` + Direction) | `RB` / R1 |
| Burst Escape (`L + H + S`, 50% Meter) | `Space` | `/` | `LT` / L2 |
| 3v3 Tag Switch | `Q` | `\` | `LB` / L1 |
| Pause / Command List | `Esc` | `Esc` | `Start` |

> **Playing 2-Player on Two Separate Keyboards (Windows):** Run `tools/start_dual_keyboard_windows.bat` before or during the game. Both keyboards get their own independent layout and sync live with the in-game **Controls Menu (`F1`)**.

---

## Modes & Features

- **19 Playable Champions** (14 Historical Mortals + 5 Unlockable Mythic Gods): Leonidas, Julius Caesar, Ragnar, Miyamoto Musashi, Lapu-Lapu, Crazy Horse, Simo Häyhä, Nai Khanom Tom, Ferdinand Magellan, Genghis Khan, Sun Tzu, Jack the Ripper, Joan of Arc, Corporal Wojtek, plus Mythic Gods **Anubis, Susanoo, Poseidon, Thor, and Zeus** — each with unique signature passives, 5 directional skills, directional command grabs, Home-Turf stage bonuses, and cinema Ultimate Cut-Ins.
- **8 Game Modes:**
  - **Arcade:** 8-stage gauntlet (5 mortals → 2 God Sub-Bosses → Zeus) to unlock the Mythic Gods.
  - **Versus Mode:** Local 1v1 PvP or **1P vs CPU (Levels 1–10 PRO)** with custom stage select (`[TAB]` / `[Shift+TAB]`).
  - **3v3 Tag Battle:** Draft a 3-fighter squad with mid-match Active Tag-Cancels and bench health recovery.
  - **Online / LAN Multiplayer:** Rollback netcode over LAN or WebSocket room codes (`server/ws_relay/`).
  - **Tournament Mode:** Competitive draft bans, race-to-2–5 sets, gods & home turf disabled.
  - **God Rush:** 5 Mythic Gods back-to-back.
  - **Endless Survival:** Continuous-HP streak challenge.
  - **Training Lab:** Live hitboxes (`F1`), frame data (`F2`), input history (`F3`), instant reset (`R`), and 6 dummy modes.
- **Deterministic 60 Hz Combat Engine:** Real Guard Gauge & Guard Crush, Just-Parry & Projectile Parry, 5-tier cancel ladder, Burst Escape / Guard Reversal, Dual Ultimate Clashes, and Deterministic Match Replays.

---

## Project Structure

```
project.godot            Godot 4.7 (GL Compatibility, 1280x720)
icon.png                 Gunarok forged chrome & gold battle emblem
assets/                  Sprites, stages, audio (SFX/voices/BGM), fonts, UI
data/
  warriors/*.tres        Champion stats, sprite frames & cut-ins
  cpu_tiers/*.tres       Arcade ladder tiers + Versus Lv.9 Master & Lv.10 PRO AI
scenes/                  Main, Match, Fighter, Stages, Effects, UI screens
scripts/                 Autoloads (GameState, AudioManager, NetworkManager), Balance, UI
server/                  LAN & Online WebSocket rollback relay server
tools/                   Windows Dual-Keyboard Bridge (start_dual_keyboard_windows.bat)
GDD/                     Game Design Document & Future Roadmap (RANKED_PVP_PLAN.md)
```
