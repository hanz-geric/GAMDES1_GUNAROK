# GUNAROK — Ranked PvP, Hardcore Ladder, Prestige Skins & Online Overhaul

> **STATUS: PLANNING PHASE (NOT YET IMPLEMENTED)**  
> **Document Type:** Design & Architecture Specification (Pre-Implementation)  
> **Target Release:** Post-v6.8 Online & Ranked PvP Update  
> **Last Updated:** 2026-12-06  
> **Implementation Order:** Phase 1 (18 Online & Random Queue Prerequisite Fixes) → Phase 2 (Ranked Backend) → Phase 3 (Ranked Arena UI & Prestige Skins) → Phase 4 (Verification & GDD Sync)

---

## Executive Summary

This document defines the finalized **Planning Phase** blueprint to evolve Gunarok's online multiplayer into a full-fledged, replayable **Ranked PvP Fighting Game** while first closing all **18 audited Online & Random Queue reliability bugs**.

Key design pillars:
1. **Genuinely Hard-to-Reach Apex Ladder:** Forgiving onboarding in lower tiers transitioning into strict zero-inflation Elo at **Legend+**, with **GUNAROK** capped to **BOTH `3000+ RP` AND Top 10 Global** plus 7-day inactivity decay.
2. **Performance-Aware Match RP:** Itemized post-match RP rewarding **3–0 sweeps**, **100%-HP Perfect Rounds**, and **untouched 3–0 Flawless Games**, while softening razor-thin **3–2** losses.
3. **Global Top 100 & Per-Champion Top 100 + Weekly Numbered Badges (`#1`–`#100`):** Live leaderboards paired with an authoritative **Weekly Standing Snapshot** (Monday `00:00 UTC`) that stamps a player's exact standing number directly inside their Rank Crest during Lobby, Draft, VS Loading, In-Match HUD, and Result Screen.
4. **90-Day Quarterly Seasons & Prestige Skins:** Four 90-day seasons per year (no monthly burnout), structured soft resets, permanent career trophies, and **8 shader-powered Prestige Skins** synced online.
5. **Zero-Dependency Cloud Persistence:** Built directly into `server/ws_relay/server.js` (Node `>=18`) using **Upstash Redis REST API** on Render with automatic local JSON fallback for offline development.
6. **Hardened Against Exploits Upfront:** 11 red-teamed anti-cheat, anti-dodge, anti-boost, and Render-sleep-safe safeguards baked into the specification before a single line of ranked code is written.

---

## 1. Benchmark Inspiration

| Benchmark Game | Mechanic Adopted in Gunarok | Why It Strengthens the Ladder |
| :--- | :--- | :--- |
| **Valorant (RR Performance)** | Match-Dominance & Perfect Round RP (`3–2` close mitigation, `3–1`, `3–0` sweep, `3–0` Flawless Perfect Game) | Rewards decisive outplays and clean rounds while respecting razor-thin 5-round sets |
| **Street Fighter 6 (LP → Master MR)** | Two-stage economy: forgiving climb in Mortal/Gladiator → strict zero-inflation Elo from Legend upward (no streak inflation) | Eliminates sub-50% "time-grind" climbing; top ranks require winning against strong peers |
| **League of Legends / Valorant (Challenger / Radiant)** | Apex Rank Cap (`GUNAROK` = `3000+ RP` **AND** Top 10 Global) + 7-day inactivity decay in Demigod/GUNAROK | Makes the highest rank truly prestigious and requires active defense |
| **Mobile Legends (Hero Power & Quarterly Seasons)** | **90-Day Quarterly Seasons** (4/year) + **Per-Champion Power (`CP`) Top 100 Leaderboards** (`#1 LEONIDAS`, `#1 MUSASHI`) + Weekly Standing Badges | Gives players time to climb without monthly reset fatigue and creates 13 separate champion races |
| **Tekken 8 (Anti-Plugger & Promo Stakes)** | Server-verified rage-quit penalties (full 3–0 loss + `-15 RP` + escalating queue lockout) + same-opponent anti-boost decay | Kills Alt-F4 rank dodging and off-hours friend win-trading |

---

## 2. Dedicated Ranked Screen (`RANKED ARENA`)

Ranked PvP receives its own dedicated top-level entry on `MainMenu` (**`RANKED PVP`**), completely separate from the Casual / LAN / Room-Code `OnlineLobby`.

### Visual Direction & Layout
* **Atmosphere:** Full-bleed **Mythic Summit** panoramic sky, drifting golden embers, dark obsidian editorial framing (zero generic gray panels).
* **Center-Stage Live Showcase:** The player's equipped **Main Champion** rendered as a live animated 2× pixel-art fighter wearing their equipped **Ranked Prestige Skin**, flanked by a custom-drawn **Sculpted Octagonal Rank Crest Medallion** with an animated RP progress ring.
* **Top Identity Bar:** `[Rank Crest + Weekly # Badge] USERNAME • TIER & RP • SEASON 1 (90D) • ACCOUNT / EMAIL`.

### Ranked Ruleset (Strict Competitive Parity)
* **Mode:** **Tournament Draft ONLY** (`Race to 3` rounds, `2 bans` per player, 20-second true-octagonal Ban / Pick / Map timers).
* **Roster & Modifiers:** 13 Ranked-legal historical mortal champions only — **No Gods, No Dev fighters, No Home Turf buffs, No secret cheat codes**.
* **Netcode:** Automatic **RTT-based Auto-Delay** negotiated during match handshake (`<= 45ms → 1F`, `<= 95ms → 2F`, `<= 150ms → 3F`, `> 150ms → 4F`).
* **Casual Mode Retention:** Casual Random Queue retains 1v1, 3v3 Tag, and Casual Tournament; Guests without accounts can still freely play LAN, Room Codes, and Casual Queue.

### Five Dedicated Ranked Sub-Views
1. **`PLAY RANKED`** — Giant **`FIND RANKED TOURNAMENT`** CTA, live Ranked Queue player count, Relay status (`ONLINE` / `WAKING UP...`), RTT Auto-Delay badge, Placement Progress (`0/5` → `5/5`) or RP Progress Bar, Demotion Shield indicator, Active Streak, and Season Peak / All-Time Peak crests.
2. **`GLOBAL RANKS`** — **Top 100 Global** Highest-Ranked Warriors (`#1–#100`, Crest, Username, Main Champion, `W–L`, Winrate %, Peak Rank, RP) + pinned personal rank row (even outside Top 100) + highlighted **Top 10 GUNAROK Cutoff Line** + live **`WEEKLY BADGE SNAPSHOT IN Xd Xh`** countdown.
3. **`CHAMPION RANKS`** — Filterable **Per-Champion Top 100 Leaderboards** across all **13 Ranked-legal champions** ranked by Champion Power (`CP`), showing weekly **`#1–#100 <CHAMPION>`** standing badges.
4. **`MATCH HISTORY`** — Last 30 Ranked matches (`WIN / LOSS`, itemized `+RP / -RP`, `+CP / -CP`, Opponent Username + Rank Crest, Champion portraits, Bans, Scoreline `3–0 PERFECT` / `3–2`, Stage, UTC timestamp).
5. **`REWARDS & SKINS`** — Season Milestone Reward Track + interactive **Skin Wardrobe** to preview and equip unlocked Prestige Skins per champion.

---

## 3. Ranks, Placement Matches & Hardcore RP Economy

### A. 5 Placement Matches (Calibration)
* Every new account plays **5 Ranked Placement Matches** (`CALIBRATING 1/5` … `5/5`) starting at hidden `1000` MMR (`±90` per match).
* **Floor:** `850 RP` (**Mortal III**).
* **Hard Placement Ceiling:** `1500 RP` (**Centurion III**), even at `5–0` — every player must earn **Warlord → Legend → Demigod → GUNAROK** through real ranked matches.
* Ranked opponents matched against a calibrating player win/lose normal Elo RP calculated against the calibrating player's hidden MMR.

### B. 7 Major Tiers (19 Sub-Divisions)

| Tier | Rank Title | Divisions | RP Range | Base Equal W / L | Win-Streak Bonus | Demotion Shield | Inactivity Decay |
| :---: | :--- | :--- | :---: | :---: | :--- | :--- | :--- |
| 1 | **MORTAL** | III / II / I | `0 – 1199` | `+28 / -14` | Yes (`+5` / `+10`) | Yes (1 match) | None |
| 2 | **GLADIATOR** | III / II / I | `1200 – 1499` | `+26 / -18` | Yes (`+5` / `+10`) | Yes (1 match) | None |
| 3 | **CENTURION** | III / II / I | `1500 – 1799` | `+24 / -21` | Mild (`+4` at 4+ wins) | Yes (1 match) | None |
| 4 | **WARLORD** | III / II / I | `1800 – 2099` | `+22 / -22` | **None (Skill Filter)** | Yes (1 match) | None |
| 5 | **LEGEND** | III / II / I | `2100 – 2499` | `+20 / -24` | **None** | **None** | None |
| 6 | **DEMIGOD** | Prestige Tier | `2500 – 2999` | `+18 / -26` | **None** | **None** | **`-15 RP/day`** after 7d idle (floor `2500`) |
| 7 | **GUNAROK** | **Apex (Top 10)** | **`3000+ RP` & Top 10 Global** | `+16 / -28` (`±22` vs Gunarok) | **None** | **None** | **`-20 RP/day`** after 7d idle (floor `2900`) |

> **Why Reaching GUNAROK Is Truly Hard:**
> * At **Warlord (`1800+`)**, streak inflation disappears completely.
> * At **Legend (`2100–2499`)**, equal losses cost more than wins (`-24` vs `+20`) and Demotion Shields are removed — requiring **>55% winrate** to climb.
> * At **Demigod (`2500–2999`)**, climbing to `3000 RP` requires **~60% winrate** against top opponents while staying active to avoid decay.
> * **GUNAROK** is evaluated live from `(rp >= 3000 && live_global_rank <= 10)`. If `#11` overtakes your RP, you drop back to **Demigod** immediately until you reclaim a Top 10 seat.

### C. Match-Performance RP Formula (Itemized on `ResultScreen`)

Every completed Ranked set (`Race to 3`) calculates and displays an itemized breakdown across **4 verified components**:

```text
Total_RP_Delta = Base_Elo_RP + Scoreline_Modifier + Perfect_Round_Bonus + Streak_Bonus
```

1. **Base Elo RP:** Tier-calibrated base win/loss adjusted by opponent RP gap — beating a higher-ranked rival grants up to **`+16 RP` Upset Bonus**; losing to a significantly lower rival adds up to **`-14 RP`** penalty.
2. **Scoreline Dominance Modifier:**
   * **`3–2` Close Nail-Biter:** Winner `+0`; **Loser `+4 RP` Close-Fight Mitigation**.
   * **`3–1` Solid Victory:** Winner `+2 RP`; Loser `+0`.
   * **`3–0` Clean Sweep:** Winner **`+6 RP`**; Loser **`-3 RP`**.
3. **Perfect Round & Flawless Game Bonus (100% HP Remaining on a Won Round):**
   * **Per Perfect Round Won:** **`+4 RP`** per perfect round (up to `+12 RP`).
   * **Untouched `3–0` PERFECT GAME (3/3 Perfect Rounds):** Extra **`+6 RP` FLAWLESS GODSLAYER BONUS** (`+18 RP` total performance bonus + special badge in Match History).
   * *Apex Scaling:* At **Legend / Demigod / GUNAROK**, performance bonuses scale to **`0.5×`** so Elo skill remains the primary climb driver while clean 3–0s and Perfects still matter.
4. **Win-Streak Bonus (Lower Tiers Only):**
   * Mortal & Gladiator: `+5 RP` (3–4 win streak), `+10 RP` (5+ win streak).
   * Centurion: `+4 RP` (4+ win streak).
   * Warlord / Legend / Demigod / GUNAROK: `0`.

### D. Matchmaking (SBMM) Window
* `0–15s`: `±200 RP`
* `15–35s`: `±450 RP`
* `35s+`: Open Ranked pool (with full Elo upset/underdog scaling)

---

## 4. Global Top 100, Per-Champion Leaderboards & Weekly Numbered Badges

### A. Global Top 100 & Per-Champion Top 100 (`CP`)
* **Global Top 100 (`lb:global`):** Ranked by `RP`, tie-broken by `Winrate %` → `Total Wins`. Shows Top 100 globally plus the viewer's pinned standing if outside Top 100.
* **Per-Champion Top 100 (`lb:champ:<champion_id>`):** Tracks all **13 Ranked-legal historical champions**.
  * Starts at `1000 CP` per champion.
  * Base delta: `+28 W / -20 L` multiplied by **Lobby Rank Multiplier** (`0.85×` Mortal → `1.00×` Centurion → `1.20×` Warlord/Legend → `1.45×` Demigod/GUNAROK), plus `+6 CP` for 3–0 sweeps and `+4 CP` per Perfect round. High-tier lobbies outweigh low-tier farming so `#1 LEONIDAS` represents genuine top-level mastery.
  * **Entry Minimum:** Players appear on `lb:champ:<id>` only after **3+ Ranked matches** on that champion (prevents 0-game `1000 CP` noise).

### B. Weekly Standing Snapshot & Numbered Badges (`#1`–`#100`)
* **Live Race + Weekly Lock-In:**
  * Live standings (`lb:global` and `lb:champ:<id>`) update immediately after every Ranked match.
  * **Every 7 days** (every Monday `00:00 UTC`, evaluated lazily via UTC `week_id` so Render sleep never misses a cycle, plus a protected admin trigger for demos), the server captures an authoritative **Weekly Standing Snapshot**:
    * `weekly:global_top100` (Global `#1`–`#100`)
    * `weekly:champ_top100:<id>` (Champion `#1`–`#100` per champion)
  * Each qualifying player's **Numbered Standing Badge (`#1`–`#100`)** refreshes for the new week (or clears if they fell out of Top 100).
* **Synced & Displayed Whenever Facing a Top 100 Player:**
  * Sent automatically inside `hello` / `goto_t_setup` / `launch` network payloads so opponents immediately see the standing number embedded inside the player's Rank Crest across:
    1. **Ranked Arena / Lobby**
    2. **Tournament Draft & Character Select**
    3. **VS Loading Screen** (full callout banner, e.g. `GLOBAL #3  •  #1 MUSASHI`)
    4. **In-Match HUD** (compact `26×26px` numbered crest beside the fighter's name)
    5. **Result Screen**
* **Weekly Badge Prestige Visuals:**
  * **`#1`:** Blazing radiant gold-white crown badge (`#1`).
  * **`#2 – #10` (Apex Top 10):** Molten crimson-gold sovereign badge (`#2`..`#10`).
  * **`#11 – #50`:** Gleaming imperial gold numbered badge (`#11`..`#50`).
  * **`#51 – #100`:** Brushed silver-steel numbered badge (`#51`..`#100`).

---

## 5. Quarterly Seasons (90 Days), Soft Resets & Prestige Skins

### A. 90-Day Quarterly Seasons (4 Seasons/Year)
* Each Season runs **90 days** (e.g., **Season 1: Age of Legends**), tracked via `season:meta` in Upstash Redis (with a protected admin rollover endpoint for testing/demos).
* **End-of-Season Soft Reset Table:**

| End-of-Season Tier | New Season Starting RP | New Starting Rank |
| :--- | :---: | :--- |
| **GUNAROK (`3000+` & Top 10)** | `2000 RP` | **WARLORD I** |
| **DEMIGOD (`2500–2999`)** | `1800 RP` | **WARLORD III** |
| **LEGEND (`2100–2499`)** | `1600 RP` | **CENTURION II** |
| **WARLORD (`1800–2099`)** | `1500 RP` | **CENTURION III** |
| **CENTURION (`1500–1799`)** | `1300 RP` | **GLADIATOR II** |
| **GLADIATOR (`1200–1499`)** | `1100 RP` | **MORTAL I** |
| **MORTAL (`< 1200`)** | `1000 RP` | **MORTAL II** |

* **Champion Power Soft Reset:** `new_CP = round(1000 + (old_CP - 1000) * 0.5)`.
* **Permanent Forever (Never Reset):** All-Time Peak Rank, Season Trophy Badges (`S1 LEGEND`, `S1 GUNAROK`), Lifetime `W–L`, and **all Unlocked Prestige Skins & Titles**.

### B. Unlockable Prestige Skins (Upgraded `scenes/fighter/fighter_sprite.gdshader`)
All 8 skins are implemented by upgrading the existing `fighter_sprite.gdshader` (`alt_palette`, `alt_tint`, `aura_intensity`, `aura_color`, sheen/rim modes — zero new `.gdshader` files required), equipped per champion in **Rewards & Skins**, synced online via `p1_skin` / `p2_skin` in `launch`, and usable across Local/Casual modes as well.

| Skin ID | Skin Name | Unlock Requirement | Visual Identity |
| :---: | :--- | :--- | :--- |
| `0` | **Classic** | Default | Original pixel-art warrior palette |
| `1` | **Gladiator Steel** | Season Peak **Gladiator** (`1200 RP`) | Brushed silver-steel armor + crisp icy-cyan trim |
| `2` | **Gilded Centurion** | Season Peak **Centurion** (`1500 RP`) | Royal imperial gold & ivory palette + metallic gold sheen |
| `3` | **Bloodforged Warlord** | Season Peak **Warlord** (`1800 RP`) | Dark obsidian armor + molten crimson weapon/edge glow |
| `4` | **Celestial Legend** | Season Peak **Legend** (`2100 RP`) | Astral sapphire-violet palette + animated prismatic highlight |
| `5` | **Ascendant Demigod** | Season Peak **Demigod** (`2500 RP`) | Radiant ivory-and-gold divine palette + persistent golden aura |
| `6` | **Gunarok Eternal** | Season Peak **GUNAROK** (`3000+ RP` & Top 10, Season Exclusive) | Void-obsidian & liquid-gold/crimson animated sheen + God-Slayer aura + `S1 GUNAROK` Title |
| `7` | **Champion Sovereign** | **`1600+ CP` AND `10+` Ranked wins** on that champion (or Top 10 Global on that champion) | Exclusive sovereign metallic aura + live `#N <CHAMPION>` title for that warrior |

---

## 6. Accounts, Recovery & Persistence Architecture

### A. Account & Recovery Flow
* **Registration / Login:** Username + password hashed with per-user salt via Node's built-in `crypto.scryptSync`.
* **Auto-Login Session:** Signed HMAC-SHA256 bearer token stored locally in `user://gunarok_net.cfg`, bound to a per-account `token_version` integer for instant revocation on password reset or dual-login kick.
* **Dual Password Recovery Paths:**
  1. **Optional Email Binding:** Bind during registration or in Profile; **"FORGOT PASSWORD"** sends a 6-digit code (15-minute expiry) via the **Resend HTTPS API** (`fetch()`, zero npm dependencies) when `RESEND_API_KEY` is configured on Render.
  2. **8-Character Backup Recovery Code:** Generated once at account creation and shown to the user so password recovery still works even without an external email API key.

### B. Storage Adapter (`server/ws_relay/server.js`)
* **Production (Render Free Tier):** Uses **Upstash Redis REST API** via environment variables `UPSTASH_REDIS_REST_URL` and `UPSTASH_REDIS_REST_TOKEN` (pure Node 18 `fetch()`, zero npm packages).
* **Local Development Fallback:** Automatically switches to `server/ws_relay/data/ranked_db.json` when Redis env vars are absent.

### C. Planned Redis Key Schema & API Surface

| Redis Key | Type | Purpose |
| :--- | :--- | :--- |
| `user:<username_lower>` | JSON String | Auth hash/salt, `token_version`, optional email, backup code hash, current RP/MMR/placements, `demotion_shield`, `streak`, `last_ranked_at`, `peak_rp`, `all_time_peak_rp`, `dispute_count`, `suspended_until`, `unlocked_skins`, `equipped_skins`, `season_trophies`, `champ_stats` |
| `lb:global` | Sorted Set (ZSET) | Live Global Ranked leaderboard (score = composite `RP + winrate_tiebreak`) |
| `lb:champ:<champ_id>` | Sorted Set (ZSET) | Live Per-Champion leaderboard (`>= 3` Ranked matches required) |
| `weekly:global_top100` | JSON String | Cached Monday `00:00 UTC` snapshot (`week_id`, `entries[1..100]`, `by_user` map) |
| `weekly:champ_top100:<champ_id>` | JSON String | Cached weekly Top 100 snapshot per champion |
| `history:<username_lower>` | List (capped 30) | Last 30 Ranked match records with itemized RP/CP deltas |
| `match:<match_id>` | JSON String (TTL 1h) | Active match binding, draft state, settlement reports, dispute status |
| `season:meta` | JSON String | `season_id`, `season_name`, `start_at`, `end_at` (90d), `last_weekly_id` |

Planned HTTP Endpoints (hosted on `server/ws_relay/server.js` alongside `/health`):
* `POST /api/auth/register`, `POST /api/auth/login`, `POST /api/auth/logout`, `GET /api/auth/me`
* `POST /api/auth/bind-email`, `POST /api/auth/forgot`, `POST /api/auth/reset`
* `GET /api/ranked/profile/:username`
* `GET /api/ranked/leaderboard/global` (30s RAM cache, Top 100 + viewer row + weekly countdown)
* `GET /api/ranked/leaderboard/champion/:champ_id` (30s RAM cache, Top 100 + viewer row)
* `GET /api/ranked/history` (authenticated last 30 matches)
* `POST /api/ranked/equip-skin` (validates ownership before saving)
* `POST /api/ranked/report` (dual-client match result settlement)
* `POST /api/admin/snapshot-weekly` & `POST /api/admin/rollover-season` (protected by `ADMIN_SECRET` header)

---

## 7. Deep-Dive Hardening & Anti-Exploit Safeguards (11 Holes Closed)

1. **Dual-Report Settlement & Anti-Dispute Dodging:** Both clients submit `match_id`, `winner_slot`, `p1_rounds`, `p2_rounds`, `perfect_rounds`, `sim_frame`, and deterministic final `match_hash`.
   * *8-second settlement window:* If the loser closes the game right at K.O., the surviving peer's report settles cleanly (without uncorroborated perfect bonus).
   * *Disagreement tracking:* Conflicting winner reports mark the match `DISPUTED` and increment both accounts' hidden `dispute_count` — reaching `>= 3` disputes within 10 matches triggers an automatic **24-hour Ranked suspension**.
   * *Sanity bounds:* Server rejects `perfect_rounds > rounds_won`, `rounds_won > 3`, duplicate `match_id`, or `< 12s` non-forfeit matches.
2. **Draft Dodging Penalty (Ban/Pick Screen Alt-F4):** `match_id` binds as soon as Ranked Tournament Draft opens (not when Round 1 starts).
   * Dodging during **Draft / Ban / Pick / Map Select** = **`-10 RP` Dodge Penalty + escalating 2-min → 10-min queue lockout**, while the innocent opponent gets **priority instant re-queue** (0 RP lost, no free win for win-traders).
   * Dodging **mid-match** = **Full 3–0 Loss RP + `-15 RP` Abandon Penalty**; remaining player receives full **Win RP**.
3. **Anti-Self-Boost & Same-IP Farming:**
   * Dual-login on the same username immediately kicks the older session.
   * Same-IP matchmaking is blocked in production Ranked (`ALLOW_SAME_IP_RANKED=false` default; `true` allowed for local QA).
   * Same-opponent diminishing returns: RP gains scale `100% → 70% → 35% → 0%` within 2 hours, capped at 3 RP-eligible matches against the same rival per 24 hours.
4. **Live `GUNAROK` Tier vs. Weekly Locked Standing Badge (`#1`–`#100`):**
   * `GUNAROK` tier updates immediately from `(rp >= 3000 && live_global_rank <= 10)`.
   * Numbered Standing Badges (`#1`–`#100`) lock on the **Monday `00:00 UTC` Weekly Snapshot**, eliminating distracting mid-week number flicker while creating a clear weekly race.
5. **Render Free-Tier Sleep-Safe Lazy Timers:**
   * Render free tier sleeps after 15 min idle, so `setInterval()` is never trusted for scheduled jobs.
   * Weekly snapshots (`week_id`), 7-day Demigod/GUNAROK decay (`last_ranked_at`), and 90-day season resets (`season.end_at`) all evaluate **lazily against UTC timestamps** on incoming requests.
6. **No Demotion Shield Bouncing:** Demotion Shield (`1` match) is granted ONLY on upward crossing into a higher Major Tier (`old_major_tier < new_major_tier`), capped at `1`, and disabled entirely in Legend / Demigod / GUNAROK.
7. **Placement Calibration Integrity:** Hidden `1000` MMR, `850 RP` floor, `1500 RP` hard ceiling (`Centurion III`) even on `5–0`, with standard Elo settlement for ranked opponents.
8. **Per-Champion Minimums:** `3+` Ranked matches required to appear on `lb:champ:<id>`; `1600+ CP` AND `10+` Ranked wins required to unlock **Champion Sovereign Skin**.
9. **Upstash Redis Free-Tier Command Budget Protection:** Upstash `/pipeline` batching + **30-second in-memory RAM cache** for Global & Per-Champion Top 100 queries + single-key cached `weekly:global_top100` keeps usage well under 5% of Upstash's 500k/mo free tier.
10. **Auth Rate-Limiting & Instant Token Revocation:** Rate-limit failed logins/resets (`5` attempts / 15 min per IP/account), increment `token_version` on password reset to invalidate old tokens immediately, and ship both Email 6-digit recovery and Backup Recovery Code fallback.
11. **Mirror-Match Skin Readability & Clean In-Match HUD:** If both fighters pick the same champion *and* equip the same Prestige Skin, Fighter 2 automatically receives a distinct mirror hue/crimson rim so silhouettes stay readable; in-match Top 100 badges remain compact (`26×26px`) beside names while full crests shine on Draft and VS Loading screens.

---

## 8. Phase 1 Prerequisite: All 18 Audited Online & Random Queue Fixes

Before implementing Ranked PvP, **Phase 1** resolves all 18 verified bugs from the Online & Random Queue audit so Ranked matches run on a rock-solid netcode and relay foundation:

| # | Severity | Issue Summary | Target Files | Planned Fix |
| :---: | :---: | :--- | :--- | :--- |
| 1 | **P0** | Round 1 starts behind VS loading screen (`m_ready` fires during `Match._ready()` before VS overlay exits) | `scenes/main/main.gd`, `scenes/match/match.gd`, `scripts/autoload/network_manager.gd` | Gate `start_match_rollback()` / `"m_ready"` until `play_vs_loading_hold_and_exit()` finishes inside `GameState.begin_active_match()`; sync/disable online VS skip |
| 2 | **P0** | Ghost/half-open sockets stuck at head of Random Queue (`server.js` never pings or evicts dead queued clients) | `server/ws_relay/server.js` | Track `client.lastActive`, send RFC 6455 WS Pings every 10s, evict silent queued sockets >25s, add Match-Found ready handshake with automatic front-of-queue re-queue on peer timeout |
| 3 | **P0** | Command-grab kinetic beat damage omitted from rollback snapshots (`Kind.VISUAL_ONLY` skipped in `export_state()`) | `scenes/match/match.gd`, `scenes/match/projectile.gd`, `scenes/fighter/fighter.gd` | Serialize kinetic-damage beat actors (`kinetic_beat_damage > 0.0`) in `export_state()`/`import_state()` or drive deterministic grab beat damage inside `Fighter._process_seize_throw()` |
| 4 | **P0** | `PKT_STATE_SYNC` can exceed 64 KB WS frame cap, drop on UDP, and re-desync while Host keeps stepping | `scripts/autoload/network_manager.gd`, `server/ws_relay/server.js` | Raise `MAX_FRAME_LEN` to 256 KB, ZSTD-compress `PKT_STATE_SYNC`, add short `resync_ack` barrier and retain client input bundles `>= sf` |
| 5 | **P0** | `ROP_PEER_LEFT` / disconnect leaves `online_active` & `room_code` stale, stranding kicked player in a dead room | `scripts/autoload/network_manager.gd`, `scenes/main/main.gd`, `scenes/ui/online_lobby/online_lobby.gd` | Call full `disconnect_session(false)` on Guest/RQ disconnect, pass `last_disconnect_reason` banner to lobby, add one-click **RE-QUEUE** CTA |
| 6 | **P0** | Local secret codes (`0926` / `Husshusshuss`) mutate `_cards` indices on one side only, breaking Online picks | `scenes/ui/character_select/character_select.gd` | Disable local-only cheat mutations in Online mode and transmit `warrior.id` (`StringName`) instead of raw `_cards` array indices |
| 7 | **P1** | WebSocket jitter triggers erratic per-frame GGPO clock-drift skips (micro-stutters) | `scripts/net/rollback_session.gd`, `scripts/autoload/network_manager.gd` | Replace raw per-frame `frame_advantage` with a 12-frame EMA smoothed average and trigger skip only at `>= 2.5` frames with cooldown `6` |
| 8 | **P1** | Random Queue blindly forces first waiter's manual `input_delay` onto a stranger regardless of ping | `scenes/ui/online_lobby/online_lobby.gd`, `scripts/autoload/network_manager.gd` | Exchange 3 rapid RTT pings during match-found handshake and auto-select optimal `input_delay` (`1F–4F`), plus `"AUTO"` option on Lobby delay strip |
| 9 | **P1** | Render Free-Tier cold start (15–45s) hits only after clicking Queue, and hard-aborts at 35s | `scenes/ui/online_lobby/online_lobby.gd`, `scripts/autoload/network_manager.gd` | Fire silent `HTTPRequest` to `/health` on lobby open, display `RELAY: ONLINE / WAKING UP...` status pill, add 1-time retry up to 50s |
| 10 | **P1** | AFK soft-locks in Random Queue Tournament Setup (no ready timer) and Online 1v1/3v3 CharSelect (no pick timer) | `scenes/ui/tournament_setup/tournament_setup.gd`, `scenes/ui/character_select/character_select.gd` | Add 10s auto-ready countdown in RQ Tournament Setup; add 30s (1v1) / 45s (3v3) pick timer with random auto-pick on timeout |
| 11 | **P1** | Phantom `"K.O.!"` banner & SFX on mispredicted rollback frames | `scenes/match/match.gd`, `scenes/ui/hud/match_hud.gd` | Guard `_on_round_ended` VFX/audio during `is_rollback_resim` and clear transient KO banners if rollback restores `RoundManager.Phase.LIVE` |
| 12 | **P1** | Result Screen `back_cs` races with Host `rematch_go`, ignores `TOURNAMENT`, and lacks `"FIND NEW OPPONENT"` | `scenes/ui/result_screen/result_screen.gd`, `scripts/autoload/network_manager.gd` | Add `"FIND NEW OPPONENT"` CTA for Random Queue, route `back_cs` cleanly respecting `TOURNAMENT`, and lock buttons once transition starts |
| 13 | **P2** | `server.js` protocol hardening gaps (unbounded `fragChunks`, `"GN99"` collision overwrite, unvalidated mode byte, no live queue counts) | `server/ws_relay/server.js` | Cap fragmented frame buffer, return `ROOM_ERROR` on code exhaustion, allowlist queue modes, broadcast live per-mode queue counts |
| 14 | **P2** | Online Client can click Stage carousel arrows locally out of sync and sees misleading Host controls | `scenes/ui/character_select/character_select.gd` | Lock stage arrow/card clicks for non-Host clients and show `"WAITING FOR HOST TO CHOOSE BATTLEFIELD (20S)..."` |
| 15 | **P2** | Late `hello` usernames remain `"OPPONENT"` after leaving `OnlineLobby` | `scenes/ui/tournament_setup/tournament_setup.gd`, `scenes/ui/character_select/character_select.gd` | Connect `remote_name_updated` in both screens and include both usernames in `goto_cs` / `goto_t_setup` payloads |
| 16 | **P2** | `Match._physics_process` walks the full scene tree via `find_child("PauseMenu")` every 60 Hz frame online | `scenes/match/match.gd` | Cache `_pause_menu` once in `Match._ready()` |
| 17 | **P2** | Online Tournament pause flag can stick on match end; no clean Leave/Forfeit prompt mid-draft | `scenes/main/main.gd`, `scenes/ui/character_select/character_select.gd` | Always clear `tournament_paused` on `match_ended` and add a Leave/Forfeit confirmation modal during Online Draft |
| 18 | **P2** | UDP relay `_seen_ctrl_seqs` hard-clear at 256 entries can accept stale duplicate packets | `scripts/autoload/network_manager.gd` | Replace wholesale clear with a sliding window evicting only sequence numbers older than `seq - 128` |

---

## 9. Phased Implementation Roadmap

1. **Phase 1 — Online & Random Queue Reliability Overhaul (18 Fixes):**
   * Relay hardening (`server/ws_relay/server.js`), rollback determinism & resync compression, VS loading barrier, RTT Auto-Delay, `/health` pre-warming, AFK timers, disconnect recovery, `warrior_id` draft sync, and Result Screen transitions.
2. **Phase 2 — Hardcore Ranked PvP Backend (`server/ws_relay/server.js`):**
   * Upstash Redis REST adapter + local JSON fallback, Accounts + Email/Backup Recovery, 5 Placements, 7-tier/19-division RP + Match-Performance engine, Apex `GUNAROK` Top 10 & lazy 7-day decay, Per-Champion `CP`, Weekly Standing Snapshots (`#1`–`#100`), 90-Day Quarterly Season rollover, and all 11 anti-exploit safeguards.
3. **Phase 3 — Dedicated Ranked Arena UI, Prestige Skins & Weekly Badges (Godot Client):**
   * Upgrade `scenes/fighter/fighter_sprite.gdshader` + `scenes/fighter/fighter.gd` with all 8 Prestige Skins (online-synced + mirror distinction).
   * Add **`RANKED PVP`** on `MainMenu` leading to the full-screen **Ranked Arena** (`PLAY RANKED`, `GLOBAL RANKS`, `CHAMPION RANKS`, `MATCH HISTORY`, `REWARDS & SKINS`, Account/Recovery Modal).
   * Add Sculpted Octagonal Rank Crests with embedded **Weekly Top 100 Standing Numbers (`#1`–`#100`)** & `#N <CHAMPION>` Titles across Lobby, Draft, VS Loading, In-Match HUD, and Result Screen.
   * Add deterministic `perfect_rounds` tracking in `RoundManager`, plus **Itemized Performance RP Breakdown + `RANK UP!` Fanfare + Season Recap Modal** on `ResultScreen`.
4. **Phase 4 — Verification, GDD Finalization & Deployment:**
   * Automated Node.js unit/integration tests for Ranked RP, placement, decay, weekly snapshots, season rollover, dispute/dodge handling, and Redis/JSON fallback.
   * Godot 4.7.2 headless verification across all scenes & scripts.
   * Update `GDD/BOPAA_GAMDES1_Midterm.docx` and configure Render environment variables (`UPSTASH_REDIS_REST_URL`, `UPSTASH_REDIS_REST_TOKEN`, `AUTH_SECRET`, `ADMIN_SECRET`, optional `RESEND_API_KEY`).

---

*End of Planning Phase Specification.*
