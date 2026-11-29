# Gunarok Teammate Sprite Generation Handoff

Zero-conflict split so both teammates can generate in parallel without ever overwriting each other's sheets!

## Division of Work
* **Christian's Machine (Phase 1 — Weapon & Hallucination Fixes):**
  `lapulapu/grabbed`, `zeus` (`crouch_light`, `knockdown`, `ultimate_2`), `leonidas` (`seize`, `seize_throw`, `skill_low`), `caesar/seize_throw`, `ragnar/skill_low`, and `musashi` (14 core fix sheets).
* **Teammate's Machine (This Script — Dynamic Moving Ultimates + Directional Attacks):**
  * **Stage 1 (16 sheets — Top Priority):** Brand-new dynamic leaping/dashing/hovering `ultimate_1.png` & `ultimate_2.png` for `leonidas`, `caesar`, `ragnar`, `simo`, `naikhanomtom`, `thor`, `susanoo`, and `anubis` (matching their moving Ultimate choreography in `scenes/fighter/fighter.gd`).
  * **Stage 2 (60 sheets):** All 6 directional normals (`forward_light`, `back_light`, `jump_light`, `forward_heavy`, `back_heavy`, `jump_heavy`) for all remaining champions (`leonidas` is already complete and auto-skipped).

## How to Run (Copy-Paste Into Antigravity)
1. Pull the latest `main` branch:
   ```bash
   git pull origin main
   ```
2. Paste this single instruction into Antigravity inside `GAMDES1_GUNAROK`:
   > Run `tools/teammate_handoff/generate_dynamic_sheets.py` via `run_workflow`. Whenever a batch completes, repack all updated champions using `tools/gunarok_sprites.swift` (`/tmp/gunarok_sprites <champs>`), verify the updated sheets on dark charcoal (`#161822`), commit & push the new PNGs + `done.txt` + repacked atlases, and if `quota_hit=True` schedule a 5h 5m timer to automatically resume until complete.

## Manual Repack Command (macOS)
```bash
CLANG_MODULE_CACHE_PATH=/tmp/clang-cache swiftc -O -module-cache-path /tmp/swift-cache tools/gunarok_sprites.swift -o /tmp/gunarok_sprites
/tmp/gunarok_sprites leonidas caesar ragnar simo naikhanomtom thor susanoo anubis
```

*Every completed sheet is checkpointed automatically in `tools/teammate_handoff/done.txt`, so resuming after a 5-hour quota reset skips completed sheets automatically.*
