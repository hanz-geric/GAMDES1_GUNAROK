# Gunarok — Round 3 Art Handoff: 3-Hit Light & Heavy Combo Variations

> **Goal:** Upgrade every champion's standing `Light (F)` and `Heavy (G)` from a single repeated swing into a true fighting-game **3-Hit Target Combo** (`F → F → F` and `G → G → G`) so mashing or chaining normals flows like *Street Fighter*, *Guilty Gear*, and *Samurai Shodown*!
>
> **How it plugs in:** Existing `light.png` and `heavy.png` already serve as **Hit 1** of each chain (`light_1` / `heavy_1`). You only need to generate **Hit 2** and **Hit 3** for Light & Heavy (**4 sheets per champion × 12 champions = 48 sheets total**).

---

## 1. File Naming, Frame Counts & Layouts (MUST Match Packer!)

Save all raw generator sheets under `art_source/sprites/sheets/<art_id>/` using these exact filenames, frame counts, and grid layouts so `tools/gunarok_sprites.swift` packs them automatically:

| Animation File | Role in 3-Hit Chain | Frames | Grid Layout | Aspect | Notes |
| :--- | :--- | :---: | :--- | :---: | :--- |
| `light.png` *(EXISTS)* | Light Hit 1 (opener jab/tap) | 4 | `2x2` | `4:3` | Already complete — do not overwrite |
| **`light_2.png`** *(NEW)* | Light Hit 2 (follow-up cross/reverse cut) | **4** | **`2x2`** | `4:3` | Faster bridge strike flowing out of Hit 1 |
| **`light_3.png`** *(NEW)* | Light Hit 3 (snappy combo ender / pushback hit) | **4** | **`2x2`** | `4:3` | Distinct finishing pose (kick, pommel, slash, thrust) |
| `heavy.png` *(EXISTS)* | Heavy Hit 1 (heavy opener cleave) | 6 | `3x2` | `16:9` | Already complete — do not overwrite |
| **`heavy_2.png`** *(NEW)* | Heavy Hit 2 (counter-angle follow-up smash) | **5** | **`3 top + 2 bottom`** | `16:9` | Opposite swing direction from Hit 1 (e.g. rising or backhand) |
| **`heavy_3.png`** *(NEW)* | Heavy Hit 3 (signature devastating 3rd-hit finisher) | **6** | **`3x2`** | `16:9` | Huge commitment wind-up → peak cleave/impale → dramatic follow-through |

> **Style Lock (Same as Rounds 1 & 2):**
> - 16-bit SNES fighting-game pixel art, chunky pixel blocks, ~16-color limited palette per champion, crisp black pixel outline, top-left lighting, **no anti-aliasing, no soft gradients, no borders, no grid lines, no text, no ground shadow, facing RIGHT in every frame**.
> - **Always attach the champion's approved reference** (`art_source/sprites/references/<art_id>_ref.png`) when generating!
> - **Keep weapon & costume 100% consistent** with the reference in every frame (no extra swords, no missing shields, no swapped weapons).
> - **No oversized FX blobs drawn into the sprite** (subtle tight 1–2px pixel blade smear on the peak impact frame is great; big elemental waves are handled by engine VFX).

---

## 2. Background Colors Per Champion (Exact Packer Rules)

| `art_id` | Champion | Background Color |
| :--- | :--- | :--- |
| `leonidas` | Leonidas | Flat solid light gray (`#C9C9C9`) |
| `caesar` | Julius Caesar | Flat solid light gray (`#C9C9C9`) |
| `ragnar` | Ragnar | Flat solid light gray (`#C9C9C9`) |
| `musashi` | Miyamoto Musashi | Flat solid light gray (`#C9C9C9`) |
| `lapulapu` | Lapu-Lapu | Flat solid light gray (`#C9C9C9`) |
| `crazyhorse` | Crazy Horse | Flat solid light gray (`#C9C9C9`) |
| `naikhanomtom` | Nai Khanom Tom | Flat solid light gray (`#C9C9C9`) |
| `thor` | Thor | Flat solid light gray (`#C9C9C9`) |
| `anubis` | Anubis | Flat solid light gray (`#C9C9C9`) |
| `susanoo` | Susanoo | Flat solid light gray (`#C9C9C9`) *(packer now has `protectWhiteRobes` so white kimono & steel blade stay 100% solid!)* |
| **`simo`** | **Simo Häyhä** | **Flat solid dark green (`#1E5A32`)** *(snow camo)* |
| **`zeus`** | **Zeus** | **Flat solid dark green (`#1E5A32`)** *(white toga)* |

---

## 3. Champion-by-Champion 3-Hit Choreography Spec (All 12 Champions)

Make Hit 1 → Hit 2 → Hit 3 read as **one continuous martial-arts flow** (different weapon angles & body silhouettes so no two hits look identical!).

### Mortal Champions (8)

| `art_id` | `light_2.png` (4f `2x2`) | `light_3.png` (4f `2x2`) | `heavy_2.png` (5f `3+2`) | `heavy_3.png` (6f `3x2`) |
| :--- | :--- | :--- | :--- | :--- |
| **`leonidas`** | Crisp bronze **hoplon shield bash** stepping forward (spear held back ready) | Fast **mid-high spear snap thrust** + front kick follow-through | **Rising underhand spear upward slash** lifting from hip to shoulder | **Full-extension Spartan impaling lunge** (body low, shield braced, spear thrust deep forward) |
| **`caesar`** | Quick **reverse backhand gladius cut** across the torso | Sharp **imperial pommel-strike / short gladius thrust** stepping in | **Low-to-high diagonal rising gladius cleave** (cape whipping back) | **Two-handed overhead Roman Conqueror execution chop** down to knee height |
| **`ragnar`** | Snappy **backhand bearded-axe hook** pulling across chest | Fierce **Viking headbutt / shoulder check** into short axe chop | **Low-to-high brutal rising axe uppercut** twisting torso upward | **Full spinning two-handed berserker overhead axe smash** slamming downward |
| **`musashi`** | Crisp **left-hand wakizashi reverse cross-cut** (right katana drawn back) | **Twin simultaneous scissor-cross slash** with both katanas | **Rising upward katana draw-slice** followed by left blade guard | **Niten Ichi-ryū X-Cross twin-blade execution cleave** (both blades sweeping in wide X) |
| **`lapulapu`** | Fast **kalasag wooden shield edge-bash** stepping inside | **Low-to-high rising kampilan snap-cut** | **Reverse horizontal spinning kampilan sweep** (wide arcing follow-through) | **Leaping overhead Datu kampilan cleave** crashing cleanly downward |
| **`crazyhorse`** | Snappy **open-palm strike + war-club backhand flick** | **Spinning low-mid war-club whip strike** | **Rising upward stone war-club uppercut** lunging off back foot | **Fierce leaping two-handed Plains war-club overhead smash** |
| **`simo`** | Quick **bayonet upward slash / barrel swipe** in CQC | Sharp **rifle-butt stock shove** driving opponent back for space | **Crouched braced snap-shot** (Mosin-Nagant shouldered tight, recoil kick) | **Standing kneeling-transition high-caliber bolt-action kill shot** (dramatic recoil + shell eject) |
| **`naikhanomtom`** | Crisp **Muay Boran lead elbow horizontal slash** | Fast **snapping roundhouse body kick** | **Spinning back-elbow / rising knee strike** surging forward | **Jumping Muay Boran axe-heel / flying double-knee finisher** |

### God Bosses (4)

| `art_id` | `light_2.png` (4f `2x2`) | `light_3.png` (4f `2x2`) | `heavy_2.png` (5f `3+2`) | `heavy_3.png` (6f `3x2`) |
| :--- | :--- | :--- | :--- | :--- |
| **`zeus`** | **Backhand open-palm thunder slap** crackling with gold | **Two-finger / forward bolt jab** pointing thunderbolt like a lance | **Wide rising upward thunderbolt sweep** lifting skyward | **Overhead double-handed Olympian thunderbolt slam** driving straight down |
| **`thor`** | Short **Mjolnir reverse backhand hammer check** | Heavy **front-boot kick into short Mjolnir hook** | **Rising Mjolnir golf-swing uppercut** launching upward | **Full two-handed overhead Ragnarok hammer smash** crashing downward |
| **`susanoo`** | **Reverse backhand Kusanagi draw-cut** (white kimono flowing) | **Quick storm-palm thrust + low katana flick** | **Low-to-high rising tempest katana uppercut** | **Wide two-handed overhead Storm-God Kusanagi execution cleave** |
| **`anubis`** | **Reverse crook/staff butt-end sweep** | **Open spectral claw-swipe** with free hand | **Rising diagonal golden staff-blade cleave** | **Overhead two-handed Underworld judgment staff slam** |

---

## 4. Copy-Paste Prompt Template (Gemini / Image Generator)

Attach `art_source/sprites/references/<art_id>_ref.png` and fill in the bracketed fields:

```text
Using the attached character reference image for exact design, proportions, colors, costume, and weapon consistency:

Generate a 16-bit SNES fighting-game pixel art sprite sheet of [CHAMPION NAME] performing [ANIMATION NAME: e.g., Light Attack Hit 2 — <choreography from table above>].

CRITICAL LAYOUT & STYLE RULES:
- Exact layout: [4 frames in a 2x2 grid (4:3 aspect) | 5 frames: 3 on top row + 2 on bottom row (16:9 aspect) | 6 frames in a 3x2 grid (16:9 aspect)], reading left-to-right, top-to-bottom.
- Frame progression: Frame 1 = swift transition/wind-up from previous strike, middle frames = peak dynamic impact extension, final frame = crisp combat follow-through/recovery.
- Character MUST face RIGHT in EVERY single frame, consistent scale/height across all frames, feet grounded cleanly on the same invisible baseline.
- Background: 100% flat solid [light gray #C9C9C9 | dark green #1E5A32 for simo/zeus].
- Art style: Authentic 16-bit SNES arcade fighting-game pixel art, chunky crisp pixels, sharp black pixel outline, top-left shading, limited ~16-color palette matching the reference EXACTLY.
- STRICTLY NO grid lines, NO borders, NO text, NO numbers, NO ground shadows, NO anti-aliasing, NO extra/missing weapons, NO giant glowing background effects.
```

---

## 5. Manifest & Handoff Delivery Checklist

When pushing PR #4 (`art/round3-combos`), please:
1. Place all PNGs in `art_source/sprites/sheets/<art_id>/{light_2,light_3,heavy_2,heavy_3}.png`.
2. Append the new rows to `art_source/sprites/manifest.csv` using the exact existing schema:
   ```csv
   sheets/<art_id>/light_2.png,<art_id>,light_2,4,2x2,light gray,not recorded
   sheets/<art_id>/light_3.png,<art_id>,light_3,4,2x2,light gray,not recorded
   sheets/<art_id>/heavy_2.png,<art_id>,heavy_2,5,3 top + 2 bottom,light gray,not recorded
   sheets/<art_id>/heavy_3.png,<art_id>,heavy_3,6,3x2,light gray,not recorded
   ```
   *(Use `dark green` in column 6 for `simo` and `zeus`.)*
3. **Do NOT run packing or edit `.gd` files** (keep the same super-clean Round-2 split — game team will update `tools/gunarok_sprites.swift`, pack all 12 atlases, verify on `#161822`, and wire the 3-hit `F→F→F` / `G→G→G` combo chains & hit-frame timings in `fighter.gd` & `balance.gd`!).
4. *(Optional priority order if generating in batches)*:
   - **Batch A (Core 4 Showcase):** `leonidas`, `ragnar`, `musashi`, `crazyhorse`
   - **Batch B (Remaining 4 Mortals):** `caesar`, `lapulapu`, `simo`, `naikhanomtom`
   - **Batch C (4 God Bosses):** `zeus`, `thor`, `susanoo`, `anubis`
