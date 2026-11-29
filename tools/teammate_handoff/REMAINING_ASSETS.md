# Gunarok — Remaining Assets & Teammate Generation Checklist

> **Zero-Conflict Split:** Christian's machine has finished **Lapu-Lapu, Zeus, Leonidas, Caesar, and Ragnar (all 100%)** and only has the last **7 Musashi Phase-1 fixes** left (`musashi/crouch_heavy`, `seize_throw`, `victory`, `parry`, `hitstun`, `getup`, `ko`).
> **Do NOT regenerate those 7 files.** Everything below is 100% yours to generate in parallel!

---

## Global Art-Style Rules (Keep 100% Consistent Across All Assets)
* **Style:** 16-bit SNES fighting-game pixel art, chunky pixel blocks, ~16-color limited palette per character, crisp dark pixel outline, top-left lighting, **no anti-aliasing, no soft gradients, no borders, no text, no ground shadow**.
* **Character Sheet Background:**
  * Default champions: **Plain flat solid light gray (`#C9C9C9`)**
  * White-robed / snow-camo champions (`simo`, `zeus`, `susanoo`): **Plain flat solid dark green (`#1E5A32`)**
* **Output Paths:**
  * Character reference: `art_source/sprites/references/<id>_ref.png`
  * Character animation sheets: `art_source/sprites/sheets/<id>/<anim>.png`
  * Character cut-in bust (`700×500`, waist-up): `art_source/sprites/cutins/<id>_cutin.png` → packed to `assets/sprites/champions/<warrior_id>/cutin.png`
  * Stage panoramas (`1600×720` seamless 16-bit pixel art, floor line cleanly at `y = 620`): `assets/sprites/stages/stage_<name>.png`
* **Auto-Pack Command (macOS):**
  ```bash
  CLANG_MODULE_CACHE_PATH=/tmp/clang-cache swiftc -O -module-cache-path /tmp/swift-cache tools/gunarok_sprites.swift -o /tmp/gunarok_sprites
  /tmp/gunarok_sprites <champ_id>
  ```

---

## Priority 1 — CRAZY HORSE (Complete Character Design + Full Sprite Set)
`data/warriors/crazy_horse.tres` is already in the 8-Mortal roster (Damage 4 / Reach 2 / Speed 3, Weapon: `war_club`, Special: `Warrior's Charge`) but currently uses the placeholder rig because he has **0 art assets**.

### Locked Character Design Spec (`crazyhorse`)
> **Crazy Horse (Tȟašúŋke Witkó), Oglala Lakota war leader (19th century, Great Plains):**
> Lean, athletic muscular build, warm bronze-brown skin, long flowing straight black hair with a single white eagle feather tied at the back of his head (NO giant war bonnet), subtle white lightning streak war-paint across his cheek and chest, worn buckskin leggings with fringe, dark brown leather breechcloth & sash, beaded moccasins, holding a **Lakota stone-headed wooden war club with leather wrap & hanging eagle feathers** in his right hand in EVERY frame (left hand open/tactical, NO shield, NO rifle). Background: `#C9C9C9`.

### Crazy Horse Assets to Generate (28 total)
1. **Master Reference (Generate FIRST & lock before any sheet!):**
   * `art_source/sprites/references/crazyhorse_ref.png` — Side-view fighting stance facing right, full body, `#C9C9C9` bg, `1:1` aspect.
2. **Cut-In / Win Screen Bust (`700×500` waist-up, dynamic fierce pose with war club raised):**
   * `art_source/sprites/cutins/crazyhorse_cutin.png` (`4:3` or `7:5` aspect, `#C9C9C9` bg — zero cut-off head, waist anchored to bottom edge).
3. **Core Movement & Defense Sheets (13 sheets):**
   * `idle.png` (4f `2x2`, 4:3)
   * `walk.png` (6f `2x3`, 16:9)
   * `jump.png` (4f `2x2`, 4:3 — airborne leap)
   * `crouch.png` (2f `1x2`, 16:9)
   * `block.png` (2f `1x2`, 16:9 — bracing war club across chest)
   * `crouch_block.png` (2f `1x2`, 16:9)
   * `hitstun.png` (2f `1x2`, 16:9)
   * `knockdown.png` (4f `2x2`, 4:3 — knocked back → flat on ground on frame 4)
   * `getup.png` (3f `1x3`, 16:9)
   * `ko.png` (3f `1x3`, 16:9 — defeated lying flat on ground)
   * `victory.png` (4f `2x2`, 4:3 — raising war club skyward, hair & feather blowing in Plains wind)
   * `parry.png` (3f `1x3`, 16:9 — sharp war-club deflection)
   * `parry_fail.png` (2f `1x2`, 16:9) & `parried.png` (2f `1x2`, 16:9) & `grabbed.png` (2f `1x2`, 16:9)
4. **Attacks, Skills & Moving Ultimate (11 sheets):**
   * `light.png` (4f `2x2`) — fast war-club jab / palm strike
   * `heavy.png` (5f `2x3`) — heavy sweeping war-club smash
   * `crouch_light.png` (3f `1x3`) — low sweeping club tap
   * `crouch_heavy.png` (4f `2x2`) — low leg-sweeping war-club swing
   * `seize.png` (3f `1x3`) & `seize_throw.png` (4f `2x2`) — fierce close grapple & slam
   * `skill_ground.png` (5f `2x3`) — **Plains Gale Strike**: rushing forward wind-charged club strike
   * `skill_air.png` (5f `2x3`) — **Hawk Dive Smash**: mid-air plunging war-club slam
   * `skill_low.png` (5f `2x3`) — **Earth-Shaker Uppercut**: low sweeping lift that pops enemies skyward (combo extender!)
   * `ultimate_1.png` (4f `2x2`) — **Warrior's Charge Part 1**: blazing low crouched sprint burst surrounded by Plains wind streaks
   * `ultimate_2.png` (4f `2x2`) — **Warrior's Charge Part 2**: soaring mid-air war-club uppercut → devastating meteor finisher slam!

> *Note:* Once `crazyhorse` PNGs are ready, add `"crazyhorse": "crazy_horse"` to `ART_TO_WARRIOR` in `tools/gunarok_sprites.swift` and `ART_ID_MAP` in `scenes/fighter/fighter.gd`, then run `/tmp/gunarok_sprites crazyhorse`!

---

## Priority 2 — DYNAMIC MOVING ULTIMATES (16 Sheets — Script Ready!)
Already automated in **`tools/teammate_handoff/generate_dynamic_sheets.py` (Stage 1)**!
Replaces static standing Ultimate poses with leaping, dashing, hovering, and meteor-slamming frames synced to `_step_ultimate_choreography()` in `scenes/fighter/fighter.gd`:

| Champion | `ultimate_1.png` (4f `2x2`) | `ultimate_2.png` (4f `2x2`) |
| :--- | :--- | :--- |
| **Leonidas** | Armored Spartan Phalanx charge sprint | Mid-air leaping bronze spear meteor slam |
| **Julius Caesar** | Advancing Imperial Command + forward leap | Landing finishing gladius conqueror cleave |
| **Ragnar** | Berserker charge slash → leaping axe rip | Valhalla Sky-Breaker overhead slam |
| **Simo Häyhä** | Upright tactical arctic backward vault | Braced crouched White Death recoil kill-shot |
| **Nai Khanom Tom** | 3-beat advancing Muay Boran blitz rush | Soaring Flying Tiger-Knee sky finisher |
| **Thor** | Skyward Thunder-God leap spinning Mjolnir | Diving Mjolnir meteor hammer slam |
| **Susanoo** | Storm-flash iaido dash → rising gale ascent | Aerial two-handed Kusanagi tempest cleave |
| **Anubis** | Eerie Underworld mid-air spectral hover | Phantom diagonal phase-lunge judgment cleave |

*(Lapu-Lapu's `ultimate_1`/`ultimate_2` are already done; Zeus `ultimate_2` & Musashi `ultimate_1`/`ultimate_2` are in Christian's Phase-1 queue.)*

---

## Priority 3 — DIRECTIONAL COMBAT SHEETS (60 + 6 = 66 Sheets — Script Ready!)
Already automated in **`tools/teammate_handoff/generate_dynamic_sheets.py` (Stage 2)**!
6 dedicated directional normal sheets per champion (`forward_light`, `back_light`, `jump_light`, `forward_heavy`, `back_heavy`, `jump_heavy`):
* **Already Done:** `leonidas` (6/6)
* **Remaining 10 Existing Champions (60 sheets):** `lapulapu`, `simo`, `zeus`, `musashi`, `caesar`, `ragnar`, `naikhanomtom`, `thor`, `susanoo`, `anubis`
* **Crazy Horse (6 sheets after Priority 1):** `forward_light`, `back_light`, `jump_light`, `forward_heavy`, `back_heavy`, `jump_heavy`

---

## Priority 4 — NEW REGIONAL MAPS + MAP ADVANTAGE SYSTEM (6 New Stages)
Currently only 3 stages exist in `assets/sprites/stages/` (`stage_1_ancient_arena.png`, `stage_2_battlefield.png`, `stage_3_mythic_summit.png`).
Every new map must be **`1600×720` (or `16:9` wide upscaled cleanly), 16-bit SNES pixel art, flat fighting floor aligned cleanly at `y = 620` (bottom ~100px = walkable ground plane), dramatic parallax-friendly background, ZERO characters drawn inside the stage!**

### Map Advantage Buff Roster (Each Champion Gets a Home-Turf Map!)
| Stage File (`assets/sprites/stages/`) | Stage Name | Visual Direction (16-Bit Pixel Art) | Home-Turf Buffed Champion(s) | Planned Map Buff |
| :--- | :--- | :--- | :--- | :--- |
| `stage_1_ancient_arena.png` *(EXISTS)* | **Ancient Arena** | Sunlit marble colosseum & spear banners | **Leonidas**, **Julius Caesar** | `+8% Damage` & armored poise |
| `stage_3_mythic_summit.png` *(EXISTS)* | **Mythic Summit** | Storm-lit Olympus marble peaks | **Zeus** | `+12% Meter Gain` |
| `stage_mactan_shore.png` *(NEW)* | **Mactan Shoreline** | Dawn Philippine sandy beach, crashing turquoise waves, wooden outrigger balangay silhouettes, tropical palms & torches | **Lapu-Lapu** | `+8% Walk/Dash Speed` & `+10% Meter` |
| `stage_winter_forest.png` *(NEW)* | **Karelian Snowfields** | Twilight snowy Finnish pine forest, drifting snow flurries, frozen lake & misty moonlit pines | **Simo Häyhä** | `+8% Long-Range Shot Damage` & faster evade |
| `stage_viking_fjord.png` *(NEW)* | **Kattegat Fjord** | Torch-lit rocky Norse longship harbor, snow-capped fjord cliffs, aurora sky & wooden pier floor | **Ragnar**, **Thor** | `+8% Heavy/Skill Damage` & Rage triggers at `30% HP` |
| `stage_kyoto_shrine.png` *(NEW)* | **Ganryūjima Shrine** | Sunset red torii gate, swaying bamboo grove, stone lantern courtyard & drifting cherry petals | **Miyamoto Musashi**, **Susanoo** | `-15% Skill Cooldowns` & `+6% Speed` |
| `stage_great_plains.png` *(NEW)* | **Black Hills Plains** | Golden-hour sweeping Great Plains canyon, dramatic red-orange mesa clouds, tall prairie grass & packed earth floor | **Crazy Horse** | `+10% Dash Speed` & `+8% Damage` |
| `stage_ayutthaya_ring.png` *(NEW)* | **Ayutthaya Temple Ring** | Candlelit ancient Thai brick temple courtyard, golden stupa silhouettes, woven fighting mat & festival banners | **Nai Khanom Tom** | `+12% Combo Meter Gain` & `+6% Speed` |
| `stage_duat_temple.png` *(NEW)* | **Halls of Duat** | Monumental obsidian-and-gold Egyptian temple, glowing violet braziers, jackal statues & sandstone floor | **Anubis** | `+12% Meter Gain` & `+6% Skill Damage` |

*(Once the stage PNGs are pushed, we wire them into `GameState.STAGES`, `scenes/stages/`, and apply the Home-Turf Buff + `"HOME TURF"` HUD tag automatically in `fighter.gd` & `hud.gd`!)*

---

## Priority 5 — Extra Polish Assets ("Other Extra Shi")
Generate these after Priorities 1–4 if time & quota allow:
1. **Champion-Specific FX Sprite Sheets (`assets/sprites/fx/`, 4f `1x4` horizontal strip, `144×144` cells, black background for additive blend):**
   * `crazyhorse_spirit_charge.png` — Sweeping spectral white-gold mustang/wind shockwave for Crazy Horse's `Warrior's Charge` Ultimate!
   * `naikhanomtom_tiger_aura.png` — Blazing golden Muay Boran tiger-head impact burst for Nai's `Ten Champions Flurry` finisher!
   * `leonidas_phalanx_spears.png` — Glowing bronze-gold phalanx spear volley streak for Leonidas's `Phalanx Charge`!
2. **Optional `skill_forward` & `skill_back` Custom Sheets (22 sheets):**
   * Currently reuse `heavy`/`skill_ground` + VFX — only generate if Priorities 1–4 are 100% finished.
3. **Stage Select Thumbnails & UI Emblems (`assets/sprites/ui/`):**
   * `lock_crest_pixel.png` (`64×64`, forged bronze padlock/seal for locked God Boss cards in Character Select)
   * `home_turf_badge.png` (`48×48`, antique gold laurel/banner emblem shown when a fighter has Map Advantage)

---

## Quick Start for Teammate (Copy-Paste Into Antigravity)
1. `git pull origin main`
2. Paste into Antigravity inside `GAMDES1_GUNAROK`:
   > Read `tools/teammate_handoff/REMAINING_ASSETS.md`. Start by running `tools/teammate_handoff/generate_dynamic_sheets.py` via `run_workflow` (Stage 1 Moving Ultimates first, then Stage 2 Directional Attacks), OR generate Crazy Horse + the 7 new Regional Maps listed in `REMAINING_ASSETS.md`. Repack any updated champions with `tools/gunarok_sprites.swift`, visually verify on dark charcoal `#161822`, and commit & push when each batch finishes.
