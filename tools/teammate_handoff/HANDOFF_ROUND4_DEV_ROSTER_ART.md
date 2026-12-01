# Gunarok — Round 4 Hand-off: Secret Dev Roster Sprites

**Branch:** `art/dev-roster-sprites` · **Commit:** `7994643` · pushed, no PR opened
**Covers:** King, Kharl, Jenny, Hans. **Kei is untouched.**

---

## 1. What landed

Four characters at **champion parity** — the same fidelity as the main roster,
not Kei's reduced format.

| Character | Atlas | Animations | Frames |
| :--- | :--- | :---: | :---: |
| `dev_king` | 1920×1920 | 36 | 144 |
| `dev_kharl` | 1920×1920 | 36 | 144 |
| `dev_jenny` | 1920×1920 | 36 | 144 |
| `dev_hans` | 1920×1920 | 36 | **148** |

16 files: four `sheet.png`, four `<id>_frames.tres`, four `cutin.png`, and the
four `data/warriors/<id>.tres` wired to them (following `dev_kei.tres`).

Derived from `leonidas_frames.tres`: 192×128 cells, 10 columns, 35 animations
with `ultimate` split into `ultimate_1` + `ultimate_2`, **no frame reuse**.

**No `.gd` changes.** Every `res://` reference was verified to resolve.

---

## 2. Hans — read this before touching his resource

### Two costume states, switched per frame

His tracksuit **bursts open on impact frames and re-forms by the end of the
animation**, so the rip lives inside the move rather than being a separate
character state. 17 animations burst-and-reform; `victory`, `ultimate_1` and
`ultimate_2` stay ripped throughout; the rest stay clothed.

### His knockdown and getup speeds are load-bearing

`_compute_sprite_speed_scale()` returns **1.0 for any non-ATTACK state**, so
these play at the speed declared in the resource and are *not* stretched to fit
the state window. Frames past the window are cut off.

| Animation | Frames | Speed | Window | Fits |
| :--- | :---: | :---: | :--- | :--- |
| `knockdown` | 6 | **12 fps** = 0.50 s | `KNOCKDOWN_FRAMES` 30 = 0.50 s | exactly |
| `getup` | 5 | **17 fps** = 0.29 s | `GETUP_FRAMES` 18 = 0.30 s | just |

**Lowering either speed truncates the animation**: the push-ups get cut short,
or he stands up without ever putting the jacket on. Those +4 frames are why he
is 148 rather than 144.

The sequence reads: knocked down → push-ups → **the push-ups split the jacket**
→ finishes bare-chested → `getup` pulls a fresh jacket on → back to the idle.
Tying the tear to his own exertion keeps the established rule that the suit only
fails when *he* does something, never from a hit he received.

**Quick-Rise / Back-Roll truncate the push-ups.** Intentional — a character who
only does press-ups when nobody rushes him is the better joke.

---

## 3. Character quirks

All animation-only; no code supports or requires them.

**Hans** — idles doing one-armed dumbbell curls with the other hand in his
pocket; walks with both hands pocketed; keeps them pocketed *while grabbed*;
reties a shoelace during `crouch_block`; presses opponents overhead in
`seize_throw` instead of throwing; `parried` has the recoil alone burst his
jacket with nothing touching him.

**Kharl** — a ping-pong ball runs through four animations: bounced in `idle`,
lost in `hitstun`, lands on him in `ko`, caught in `victory`.

**Jenny** — `parry` returns the attack with a racket flick rather than blocking.

**King** — `ko` has him push halfway up on one glove before dropping.

---

## 4. Known deviations

- **`dev_king` is `eff_h` 63** where the other four locked references are 65–69,
  so he reads very slightly smaller in a lineup. Accepted deliberately.
- **`dev_king` wears black boxing boots**, not the brown of his earlier
  candidates. Came in with the lighter-complexion re-roll and was accepted; it
  is consistent across all 36 of his animations.
- **Hans's red chest embroidery renders as an abstract red mark**, not
  lettering. Unavoidable at ~100 px tall.
- **Complexions:** King, Kharl and Jenny are light tan; Hans is warm
  medium-brown, kept distinct on request.

---

## 5. Open items for the game team

1. **Kei is now the odd one out.** He sits at **26 distinct drawings with heavy
   reuse** (85 frame refs across 37 animations) against these four at 144
   unique. His idle and walk are already fine; the gap is everywhere else.
   Bringing him to parity is ~144 drawings.
2. **Hans's persistent ripped state.** Right now the rip is per-animation. A
   real state — Ultimate leaves him burst for a few seconds, then he re-dresses
   when it expires — would follow the `kei_monster_frames` + `transform` pattern
   exactly, and would turn the costume gag into a mechanic. This is `fighter.gd`
   work, deliberately not attempted from the art side.
3. **`skill_forward` and `skill_back` have no animation on the human sheets.**
   The dev characters have five directional skills in code, but only
   `skill_ground`, `skill_air` and `skill_low` exist as animations — for the
   champions *and* for Kei's human form. `Balance.ATTACKS` currently falls
   `skill_forward` back to `heavy` and `skill_back` to `skill_ground`. Kei's
   **monster** sheet does define both. Worth confirming whether that fallback is
   intended before anyone draws 8 more sheets.

---

## 6. Tooling

The pipeline lives outside the repo in `Desktop\gunarok-dev-sprites\`, with the
engine imported in place from `Desktop\stick-animation-pipeline`.

| Script | Purpose |
| :--- | :--- |
| `make_parity_jobs.py` | builds the 148-job prompt set from the champion animation table |
| `run_strips.py` | generates sheets through Flow, resumable, skips finished work |
| `pack_dev_sheets.py` | splits, scales and packs into the 1920×1920 atlas, writes `frames.tres` |
| `copy_to_repo.py` | copies into this repo and wires the warrior resources |
| `references/*_ref.png` | the five locked character references (four characters, Hans ×2) |

**`tools/make_dev_frames.py` is obsolete — delete it.** It encodes the old
8-pose strip format that Kei used before V11 and no longer matches him;
`--check dev_kei` reports DIFFERS. `pack_dev_sheets.py` replaces it.

### Two things worth knowing if you regenerate anything

**Redraw, don't describe.** Tracksuit Hans would not render below an 18 px art
grid across seven attempts — explicit pixel counts, framing instructions, even
attaching an approved 15 px sprite as a scale sample all failed. What worked was
re-generating *from an existing sprite* with "change only the pose": grid 15 on
all four candidates, first try. Use that whenever a character is right in every
way except render quality.

**The gates are style checks, not quality checks.** `pixel_check` lift only
measures grid alignment — it rewards coarser art, and post-processing an image
onto the grid scores a perfect 15.00 while looking considerably worse. The
figure-count scan counts a racket head or an extended glove as a second figure.
Both were wrong in both directions during this round. Open the image.

---

## 7. Not done

**Nothing here has been verified running in Godot.** File-level checks pass —
references resolve, frame counts and atlas dimensions match the champions — but
nobody has watched the animations play. Worth opening the project, going to
Character Select, typing `husshusshuss` in 2P Versus or 3v3 Tag Team, and
checking each character, particularly that Hans's jacket visibly tears and
re-forms and that his knockdown and getup are not being cut short.
