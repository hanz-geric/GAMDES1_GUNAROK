# Sprite art hand-off, round 2 (REMAINING_ASSETS.md)

Generated 2026-11-29 against `tools/teammate_handoff/REMAINING_ASSETS.md`. Same
conventions as round 1 (`HANDOFF.md`): source art under `art_source/sprites/`, raw
generator sheets, not cut into game frames. Packing and game code stay with the
game team. Every image was checked by eye against its champion's reference;
defects found were regenerated (see "Audit").

## What is here

| priority | files | count |
|---|---|---|
| 1 Crazy Horse | `references/crazyhorse_ref.png`, `sheets/crazyhorse/*.png` (26 animations + `cutin.png`) | 28 |
| 2 Moving ultimates | `sheets/<id>/ultimate_1.png`, `ultimate_2.png` for leonidas, caesar, ragnar, simo, naikhanomtom, thor, susanoo, anubis (**replaces** the round-1 standing ultimates) | 16 |
| 3 Directionals | `sheets/<id>/{forward,back,jump}_{light,heavy}.png` for lapulapu, simo, zeus, musashi, caesar, ragnar, naikhanomtom, thor, susanoo, anubis, crazyhorse | 66 |
| 4 Stages | game-ready `assets/sprites/stages/stage_*.png` (1600x720, floor at y=620); generator originals in `art_source/sprites/stages/` | 7 + 7 |
| 5 FX | `fx/crazyhorse_spirit_charge.png`, `fx/naikhanomtom_tiger_aura.png`, `fx/leonidas_phalanx_spears.png` | 3 |
| 5 UI | `ui/lock_crest_pixel.png`, `ui/home_turf_badge.png` | 2 |

Leonidas directionals were **not** touched (the repo's own are kept), nor any file in
Christian's Phase-1 queue. `manifest.csv` has a row for every new file and updated
rows for the 16 ultimates. Exact prompts: `prompts/round2/`.

Code: `"crazyhorse": "crazy_horse"` added to `ART_TO_WARRIOR` (`tools/gunarok_sprites.swift`)
and `&"crazy_horse": "crazyhorse"` to `ART_ID_MAP` (`scenes/fighter/fighter.gd`). Nothing
was packed; `assets/sprites/champions/crazy_horse/` does not exist yet.

## Where this differs from REMAINING_ASSETS.md (on purpose)

- **Ultimates are 5 frames (3 top + 2 bottom, 16:9), not 4f 2x2.** `_step_ultimate_choreography()`
  steps on engine ticks (`_phase_frames`), not sprite frames, and the swift packer sizes
  the atlas from `byAnim["ultimate_1"].frames + byAnim["ultimate_2"].frames`, so 5 + 5 fits
  and matches the existing set.
- **Crazy Horse frame counts mirror the shipped champions'** per-animation counts.
- **FX are 2x2 sheets on pure black, not 1x4 strips.** Same as round 1; cut them into
  144x144 cells as you did for the round-1 `fx/`.
- **UI icons are full-size generator images on light gray** (emblem about 2/3 of the image
  height). Crop to the emblem's edges, key the gray, then scale to 64x64 / 48x48; both stay
  readable at size.
- **Susanoo stays on light gray** although the doc lists him as green: his approved
  reference and all his existing sheets are gray. Simo and zeus are on dark green `#1E5A32`.

## Things to know before packing

- **Crazy Horse reference** deviates from the written spec, kept by the art owner's choice:
  one dark-tipped feather (spec: a single white one), the club head renders as two stone
  lobes, moccasins are not beaded.
- **Backgrounds drift** between sheets (`#BDBDBD`-`#C9C9C9` on gray). Flat-fill or key with
  a tolerance before packing.
- **Stages:** each was scaled to 1600 wide (nearest-neighbour) and cropped so the line
  where floor meets back scenery sits on y=620, like `stage_1_ancient_arena`. 57-125 px of
  sky were lost per stage; on `stage_ayutthaya_ring` the stupa tips are clipped.
- Minor, accepted: effects in caesar and simo `ultimate_2` reach the image edge;
  naikhanomtom `ultimate_1` frame 3 is seen from behind (a spin); zeus `back_light`
  reads as a wind-up; ragnar `forward_light` frame 3 draws a double-bitted axe head;
  lapulapu's shield in his directionals is a flat dark board, not your taller slatted
  kalasag.
- `effects_drawn_in` is recorded for the ultimates; for directionals and Crazy Horse it
  says `not recorded`.

## Audit

Five sheets failed the eye audit and were regenerated: musashi `forward_heavy` and
`jump_heavy` (a third sword), thor `back_heavy` (a second hammer), crazyhorse `crouch`
and `crouch_block` (not low enough). All five pass now.
