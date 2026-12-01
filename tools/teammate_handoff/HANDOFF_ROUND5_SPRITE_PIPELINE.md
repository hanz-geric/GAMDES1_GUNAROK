# Round-5 hand-off — expansion roster, dev roster rework, and the 2x repack

Covers the six expansion characters, a rework of the four dev characters, and a
roster-wide resolution increase that is packed but **not usable until three
constants change in `fighter.gd`**.

Two things need a human decision before any of this lands. They are at the top
because nothing else matters until they are settled.

---

## Decision 1 — two different dev rosters now exist

**Resolved without overwriting anything: the live roster on `main` is
untouched, and the alternative is parked in
`art_source/sprites/alt_dev_roster_144frame/` with its own README and a
`.gdignore` so Godot ignores it. Nothing loads it. The choice is yours.**

The two are complete, finished and incompatible, conflicting on all eight files
(four `sheet.png`, four `frames.tres`).

**Do not let git merge the `frames.tres` files.** Attempting it produced a
resource that loads plausibly and is broken: 47 animations against a 16-cell
atlas, with 10 dangling `SubResource` references per character pointing at cells
that do not exist. Binary `sheet.png` conflicts loudly; the text resources merge
silently and wrongly. Always take one side whole.

| | `main` (yours) | `art/dev-roster-parity` (PR #4) |
| :--- | :--- | :--- |
| Unique frames | 16, reused ~7.4x | 144 (148 Hans), no reuse |
| Animations | 46 | 37 |
| Atlas | 1536x256 | 1920x1920 |
| King's design | regenerated, leaner build | the earlier approved design |
| Cut-ins | **fixed properly** (PNG + imports) | untouched |

**The cut-in fix on `main` is better and is not in the branch. Keep it either
way** — the branch never touches cut-ins, so it survives any merge.

On animation coverage: `main`'s 46 names exceed what any champion provides. All
twelve champions declare 35 and only `ultimate` from the extended set, and
`fighter.gd` resolves anything missing through a fallback chain (requested pose →
`walk` for dash → named fallback → `light`/`heavy` → `idle`). So 37 is not a
regression against the house standard — but 46 does give `dash`, `feint_step`,
`power_launcher` and the directional seizes their own entries instead of falling
back.

If the 144-frame art is wanted with the 46-animation coverage, the gap is smaller
than it looks: nine of the twelve extra animations can reuse frames that already
exist (`walk_back`/`dash`/`feint_step` from `walk`, `fall` from `jump`, the four
seize variants from `seize`, `ultimate` from its two halves). Only
`power_launcher`, `skill_back` and `skill_forward` need new art — **12 sheets
across the four characters**, not 48.

## Decision 2 — the 2x repack needs three constants changed

All 22 characters have been repacked at 384x256 cells (figure ~190px instead of
~95px) into `gunarok-sprites/packed_2x_roster/`, and verified. **Dropping those
in without the code change renders every fighter at double size.**

| Check | Result |
| :--- | :--- |
| Atlas | 3840x3840 for all 22, inside the 4096 limit |
| Keyed | RGBA, 82-92% transparent, same band as the champions |
| Unique cells | 144 (148 Hans); `ultimate` reuses its halves rather than duplicating |
| Empty or sparse cells | none |
| Loop flags and speeds | **match the source resources exactly, all 22** |

Rerun with `python pack_roster.py --cell 2 --out packed_2x_roster`, verify with
`python verify_2x.py`. Both are idempotent; `--cell 1` reproduces the current
geometry if the change is ever backed out.

```
scenes/fighter/fighter.tscn:13   scale = Vector2(2, 2)
scenes/fighter/fighter.gd:3405   var sx := 2.0 + _landing_squash * 0.16 + ...
scenes/fighter/fighter.gd:3409   var half_foot_y := 92.0 (Kei monster) else 60.0
```

**Recommended: derive these from the SpriteFrames' frame height rather than
hardcoding a new number.** Three reasons:

1. Characters can migrate one at a time instead of in a flag day.
2. It deletes Kei's `92.0` special case, which exists only because
   `dev_kei_monster` already uses 256x192 cells — the codebase has needed this
   for a while.
3. `dev_kei` has no source art in either sprite workspace, so he **cannot** be
   repacked and will stay at 192x128. With a derived scale he still renders at
   the correct on-screen size, just coarser. Ask Paul for his sources if that
   matters.

### Why bother

The source sheets carry ~415px figures; packing to 95px discards roughly 4x
linear detail. Below one pixel, nearest-neighbour sampling drops features
entirely — that is why Magellan's rapier rendered as a dotted line while every
champion's weapon stayed solid. 2x fixes that class of problem permanently and
still fits one 3840x3840 texture per character, inside the 4096 limit. VRAM goes
14MB to 59MB per character, ~118MB for two fighters.

**This changes the look** — finer pixels, less chunky-SNES — and it is all-or-
nothing, because a 190px character beside a 95px one is obvious. That is a
direction call, not a technical one.

---

## What is done

### Expansion roster — six characters, LIVE ON `main`

Magellan, Genghis Khan, Sun Tzu, Jack the Ripper, Joan of Arc, Poseidon.
Merged via PR #5. Each has a 1920x1920 RGBA atlas at champion parity (144
frames, 37 animations including the `ultimate` the code requests), a 700x500
RGBA cut-in, and `sprite_frames`/`cutin_texture` wired on its `WarriorData`.

They were wired *before* merging deliberately. The `expansion-roster` branch
registered the six but carried no art, and the atlases were not in git at all —
so merging it alone would have put six rig-rendered characters on `main` and
left a hand-off nobody else could finish, since the art existed on one machine.

**Poseidon's cut-in was regenerated during this.** It came back on a mottled
painted grey plate rather than a flat one: unkeyable, and the worst possible
backdrop for a white-haired character — his sheets already use green for that
reason. Caught on the visual check, not by any scan. The redo asks for a flat
green plate and keys cleanly. The other five converted straight from their
generated plates to 700x500 RGBA, figure at ~97% canvas height and
bottom-anchored, which is how every other cut-in in the game is framed.
`make_cutins.py` does that conversion.

### Dev roster rework — on `art/dev-roster-parity`, PR #4

Three real defects, all verified against the packed atlas rather than the source:

1. **Atlases were never keyed.** The packer composited onto an opaque
   `(203,203,203)` plate and wrote RGB, so all four fought inside a grey
   rectangle while every champion ships RGBA at ~90% transparent.
2. **Art crossed grid cut lines.** The packer splits on the grid first and trims
   second, and trimming cannot discard a neighbour's art — it trims *around* it.
   `dev_kharl/parry` frame 1 lost half its racket and frames 2 and 3 each carried
   a red fragment of it.
3. **Enclosed background pockets** (between arms and torso, inside a bent elbow)
   stayed opaque, leaving grey patches inside the figures' outlines.

Plus `ultimate`: the code calls `&"ultimate"` but these were generated as two
halves, so the ultimate fell through the fallback chain and never played its own
art.

---

## Tools

All in `C:\Users\Hanz Geric\Desktop\gunarok-sprites` unless noted.

| Tool | What it does |
| :--- | :--- |
| `recut.py` | Rebuilds a sheet so each figure sits alone in its cell, extracted **by its mask, not a bounding box**. Refuses sheets whose figures genuinely touch rather than producing something worse. |
| `pack_roster.py` | Repacks any character at any cell size (`--cell 2`). Reads the **shipped** `frames.tres` for animation names, counts, loop flags and speeds so nothing hand-tuned is re-derived. |
| `pack_expansion.py` | Expansion packer; keying, de-fringe, cell placement live here. |
| `pack_dev_sheets.py` | Dev packer (in `gunarok-dev-sprites`). |
| `make_cutins.py` | Converts a generated cut-in plate to the house standard: keyed, 700x500 RGBA, figure at ~97% height, bottom-anchored. |
| `check_frames.py` | Finds art cut by the image border or colliding with a neighbour. |
| `check_clipping.py` | Border-only scan, bottom edge excluded. |
| `verify_recut.py` | Confirms recut output has nothing on a cut line. |
| `verify_2x.py` | Checks a repack against the resource it came from: atlas size and keying, every region inside the atlas and holding art, and animation names, counts, loop flags and speeds unchanged. |
| `ref_survives.py` | Simulates the packer's downsample on a reference candidate and counts breaks in the weapon outline. Calibration: leonidas 19, musashi 41 both fine; magellan 63 dissolved. Aim under 40. |

### Why mask extraction, not cropping

In `dev_kharl/parry` figure 1 spans x38–502 and figure 2 starts at x476 — the
bounding boxes **overlap**, so no straight vertical cut separates them. Any
rectangular crop takes a sliver of the neighbour. This is also why three rounds
of prompt rewrites and a one-frame-per-image regeneration all failed: the problem
was the cut, not the art.

### Where recut can go wrong, and the guard

Recut groups figures into rows by the largest vertical gap between component
centroids. On a sheet whose art spreads oddly that split lands wrong: on
`anubis/ultimate_1` it piled every figure into the top row and left the bottom
two cells blank, which reached the packed atlas as two empty frames.

`pack_roster.py` now treats a near-empty cell as proof the recut is untrustworthy
for that sheet and falls back to the raw grid — which is what the 1x pack always
used, so the result is never worse than before. The lesson generalises: **a
cleverer step needs a cheap check that it did not make things worse, and a plain
fallback when it did.**

---

## Known defects still open

| Item | Notes |
| :--- | :--- |
| `sun_tzu` jian | Renders as a plain tan rod, not a bladed sword. Reference-level, so consistent across all 36 sheets. Needs a re-lock and regeneration, as Magellan did. |
| `poseidon/ultimate_1` | Grazes the top border by 7px. Cosmetic. |
| `poseidon/knockdown` | Grazes the right border by 1px. Cosmetic. |
| `poseidon/parry` frame 2 | A pale green motion arc beside the trident, though the prompt asks for no energy effects. Small. |
| `dev_kei` | No source art in either workspace; cannot be repacked. |

---

## Source art — archived

`art_source/sprites/sheets/` now holds all 22 characters (817 sheets), and
`art_source/sprites/references/` all 22 locked references. The Round-3 to
Round-5 material was added in `3b48de5`, verified byte-identical to the
originals by hash.

What is still only on one machine is intermediates — `_raw`, `sprites_recut`,
`_review`, the packed atlases and the 2x repack — and all of it is reproducible
from what is archived, in roughly twenty minutes:

```
python recut.py --jobs sprites/expansion_prompts.json --key champion --write
python pack_expansion.py
python pack_roster.py --cell 2 --out packed_2x_roster   # the 2x repack
```

The rejected sets under `sprites/_rejected/` are also local only. They are kept
deliberately (nothing generated is ever deleted) but are not needed to rebuild
anything.

---

## Nothing has been verified in the engine

Godot is not installed on the machine this was done on. Every check is
file-level: pixel counts, atlas regions, resource paths, transparency. No one has
seen these characters move. Specifically unverified: Hans's tracksuit-rip timing,
the custom knockdown/getup speeds, and how the 2x scale feels in a match.

**Do this before shipping either roster.**

---

## Lessons worth keeping

**Look at the top-scoring item before acting on a scan.** Three separate metrics
in this round were wrong in ways that drove real work:

- A clipping scan counted figures standing on the cell floor and art crossing
  interior cell lines as defects, reporting "382 clipped frames across 46
  sheets". The true figure was 6 sheets, 1–15px. Two prompt rewrites and a
  structural redesign were spent chasing it.
- A "single-pixel columns" metric said Magellan got *worse* after his reference
  was fixed. It was counting the plume tip and a holstered weapon pulled into the
  measured band by a changed pose. The blade was plainly fixed by eye.
- The figure-count scan cannot see two figures that touch, because a 9x9 closing
  merges them — which is exactly how four sheets with opponents drawn in them
  shipped.

**Frame-to-frame continuity only exists within a single generation.** Generating
one frame per image and assembling them produces unrelated poses, not an
animation. Tried and reverted.

**"Slim" in a prompt means slim.** Magellan's reference said *"ONE slim steel
rapier"* and got a 2px blade that became 0.52px once packed. Weapons must be
specified as thick and blocky, with the reason stated — a blade too thin
disappears when the sprite is scaled down.
