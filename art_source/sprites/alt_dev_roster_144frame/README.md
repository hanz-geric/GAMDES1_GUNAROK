# Alternative dev roster — 144 unique frames

**This is parked art, not live art. Nothing loads it.** The `.gdignore` beside
this file keeps Godot from importing it.

It is a complete, finished alternative to the dev roster currently in
`assets/sprites/champions/`. Both versions are valid; they make opposite
trade-offs, and the choice belongs to whoever owns the dev roster.

| | Live (`assets/sprites/champions/`) | Parked (here) |
| :--- | :--- | :--- |
| Unique frames | 16, reused ~7.4x | 144 (148 Hans), no reuse |
| Animations | 46 | 37 |
| Atlas | 1536x256 | 1920x1920 |
| King's design | regenerated, leaner build | the earlier approved design |
| Cut-ins | **fixed — PNG + repaired imports** | not included |

## Why this exists

The live version was rewritten while the parked one was being produced. They
conflict on all eight files, so rather than overwrite finished work, both are
kept and the decision is left open.

## What the parked version gives you

Three defects fixed that the live version still has, all verified against the
packed atlas rather than the source art:

1. **Keyed background.** The old packer composited onto an opaque
   `(203,203,203)` plate and wrote RGB, so the dev four rendered inside a grey
   rectangle while every champion ships RGBA at ~90% transparent. (The live
   version may have since fixed this independently — check before assuming.)
2. **No cut-line bleed.** The packer splits on the grid first and trims second,
   and trimming cannot discard a neighbour's art, it trims *around* it. In
   `dev_kharl/parry` frame 1 lost half its racket and frames 2 and 3 each
   carried a red fragment of it.
3. **`ultimate` plays.** `fighter.gd` requests `&"ultimate"`; these sheets are
   generated as two halves, so without an entry under that name the ultimate
   fell through the fallback chain to `light`/`idle`.

## What it costs you

Nine fewer animations: `dash`, `fall`, `walk_back`, `feint_step`,
`power_launcher`, `skill_forward`, `skill_back` and the four directional
seizes are not declared here. **Nothing breaks** — `fighter.gd` resolves missing
animations through a fallback chain (requested pose → `walk` for dash → named
fallback → `light`/`heavy` → `idle`), which is how all twelve champions ship
with 35 animations. But those moves lose their dedicated entries.

Closing that gap is cheaper than it looks: nine of the twelve can reuse frames
that already exist here (`walk_back`/`dash`/`feint_step` from `walk`, `fall`
from `jump`, the four seize variants from `seize`, `ultimate` from its halves).
Only `power_launcher`, `skill_back` and `skill_forward` need new art — **12
sheets across the four characters.**

## To adopt it

Per character, copy both files over the live ones:

```
art_source/sprites/alt_dev_roster_144frame/<id>/sheet.png
art_source/sprites/alt_dev_roster_144frame/<id>/<id>_frames.tres
        -> assets/sprites/champions/<id>/
```

The `.tres` already points at `res://assets/sprites/champions/<id>/sheet.png`,
so it is correct once moved into place. It can be done per character; they are
independent.

**Do not keep the cut-ins from this set — there are none.** The live cut-in fix
(JPEG converted to real PNG, `.import` files repaired) is better and is
unaffected by swapping the atlas.

## Warning: do not let git merge these resources

A text merge of the two `frames.tres` files produces something that loads
plausibly and is broken. Merging them produced 47 animations against a 16-cell
atlas, with 10 dangling `SubResource` references per character pointing at cells
that do not exist. Always take one side whole.

## Provenance

Branch `art/dev-roster-parity`, PR #4. Source sheets are in
`gunarok-dev-sprites/sprites/`, packed with `pack_dev_sheets.py` after
`recut.py`. See `tools/teammate_handoff/HANDOFF_ROUND5_SPRITE_PIPELINE.md`.
