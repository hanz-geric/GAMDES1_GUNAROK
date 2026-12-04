class_name PauseMenu
extends CanvasLayer
## AAA Tekken 8 Style In-Battle Pause Menu + Dedicated Per-Champion Command List:
## - Main Pause view: sleek uncluttered left editorial rail (Resume / Command List / Restart / Main Menu)
##   leaving the paused arena visible on the right (zero wall-of-text!)
## - Command List sub-menu: dedicated Tekken-style move table customized per champion currently
##   battling (switch between P1 & Opponent tabs with Left/Right, scroll moves with Up/Down,
##   color-coded hit-level pills, visual keycap chips, and live tactical detail bar!)

signal resume_chosen
signal restart_chosen
signal menu_chosen

const CHAMPION_MOVES := {
	&"leonidas": {
		"style": "SPARTAN HOPLITE  •  FOOTSIES & DEFENSIVE WALL",
		"ground": ["LONG DORY PIERCE", "MID", "[POKE / SPACER] Extended +30px bronze spear thrust with heavy pushback to lock down mid-screen."],
		"forward": ["ARMORED PHALANX RAM", "ARMOR", "[WALL-BOUNCE EXTENDER] 1-hit Super Armor shield-dome rush; bounces foes off corners for full follow-ups!"],
		"back": ["SHIELD COUNTER-STANCE", "DEF", "[COUNTER / REFLECT EXTENDER] Reflects projectiles back (+25% dmg) or stuns melee (28f) + triggers +18% Riposte & +4 HP!"],
		"air": ["METEOR SPEAR DROP", "AIR", "[ENDER / OTG] Blazing diagonal meteor spear dive that spikes foes into Hard Knockdown (hits OTG)."],
		"low": ["ANKLE SWEEP", "LOW", "[LOW / OTG ENDER] Floor-skimming bronze spear sweep that beats standing block and hits downed foes OTG."],
		"crush": ["SHIELD BASH", "CRUSH", "[GUARD-CRUSH EXTENDER] Heavy hoplon slam that shatters guard meter and opens huge punish windows."],
		"evade": ["HOPLITE STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Fast crouching sweep that scores a hard knockdown."],
		"feint": ["SHADOW STEP", "EVADE", "Phase-step dash through pressure to escape corners or bait whiffs."],
	},
	&"julius_caesar": {
		"style": "ROMAN IMPERATOR  •  PUPPET & SETPLAY",
		"ground": ["GLADIUS FLURRY", "MID", "[LINKER / PRESSURE] Rapid 2-hit crimson-gold slash flurry for tight blockstrings and Imperial Command stacks."],
		"forward": ["IMPERIAL THRUST", "CRUSH", "[GUARD-CRUSH EXTENDER] Fast forward dash-pierce that shatters blocking guards into 38f stagger!"],
		"back": ["REARGUARD LEGIONARY", "EVADE", "[OTG / SETPLAY EXTENDER] Backsteps + summons a marching shield Legionary that hits OTG (+6 Meter, -0.8s CD)!"],
		"air": ["EAGLE DIVE", "AIR", "[GROUND-BOUNCE EXTENDER] Descending imperial plunge that hits OTG and pops foes into a high Ground-Bounce!"],
		"low": ["LOW PRAETORIAN ASSIST", "LOW", "[LAUNCHER • COMBO EXTENDER] Low-charging Praetorian assist that hits OTG & launches standing blockers skyward!"],
		"crush": ["LEGION BREAKER", "CRUSH", "[GUARD-CRUSH EXTENDER] Commanding overhead strike that breaks defensive stances."],
		"evade": ["EVADE STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Crisp tripping cut for knockdown oki setups."],
		"feint": ["SHADOW STEP", "EVADE", "Phase-step dash through pressure to reposition cleanly."],
	},
	&"ragnar": {
		"style": "VIKING BERSERKER  •  HEAVY ARMORED GRAPPLER",
		"ground": ["SKJOLD AXE CLEAVE", "CRUSH", "[OVERHEAD • GUARD-CRUSH EXTENDER] Heavy Overhead axe smash that beats crouch block & shatters standing guard!"],
		"forward": ["ARMORED BERSERKER LARIAT", "ARMOR", "[ARMORED APPROACH / ENDER] 1-hit Super Armor whirling twin-axe rush that bulldozes pokes into Knockdown."],
		"back": ["SPINNING AXE TRAP", "EVADE", "[TRAP • COMBO EXTENDER] Plants a lingering 2.2s frost-steel spinning axe hazard on the floor to extend corner pressure!"],
		"air": ["VALKYRIE DROP", "AIR", "[GROUND-BOUNCE • COMBO EXTENDER] Launches skyward & slams into a frost shockwave that hits OTG and launches foes up!"],
		"low": ["TUNDRA QUAKE", "LOW", "[LAUNCHER • COMBO EXTENDER] Stationary floor frost eruption that hits low + OTG and launches into Berserker juggles!"],
		"crush": ["VIKING CRUSHER", "CRUSH", "[GUARD-CRUSH EXTENDER] Overhead axe smash built to shatter stubborn blocks."],
		"evade": ["EVADE STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Heavy low trip that sets up close-range command grab mixups."],
		"feint": ["SHADOW STEP", "EVADE", "Phase-step rush to slip past projectiles or escape corners."],
	},
	&"musashi": {
		"style": "DUAL-BLADE RONIN  •  WHIFF-PUNISHER & COUNTER",
		"ground": ["NITEN CROSS-SLASH", "MID", "[LINKER / COUNTER EXTENDER] Crisp 2-hit twin-blade slash; triggers a 34f Crumple Stun on Counter-Hit!"],
		"forward": ["FLASH IAIDO DRAW", "MID", "[WALL-BOUNCE EXTENDER] Blistering forward dash-cut whiff punisher that triggers Wall-Bounce in the corner!"],
		"back": ["WATER COUNTER-CUT", "DEF", "[CRUMPLE EXTENDER] Melee counter stance: blinks point-blank into 34f Crumple Stun (auto-cuts if unhit)!"],
		"air": ["SWALLOW DIVE", "AIR", "[ENDER / OTG] Fast diagonal twin-katana dive causing a Hard Knockdown (hits OTG)."],
		"low": ["LOW WAKIZASHI LIFT", "LOW", "[LAUNCHER • COMBO EXTENDER] Swift low blade lift that hits OTG and launches cleanly into aerial chases!"],
		"crush": ["VOID BREAKER", "CRUSH", "[GUARD-CRUSH EXTENDER] Focused two-handed blade break that cracks enemy guard."],
		"evade": ["EVADE STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Clean low ankle cut for knockdown pressure."],
		"feint": ["SHADOW STEP", "EVADE", "Instant phantom step to cross up or escape corner traps."],
	},
	&"lapu_lapu": {
		"style": "DATU OF MACTAN  •  AGILE RUSHDOWN & AIR-MIXUP",
		"ground": ["KAMPILAN WAVE", "MID", "[POKE / CONFIRM] Fast emerald-teal coastal crescent wave that controls mid-range and confirms into rushdown."],
		"forward": ["TIDAL DOUBLE-ARC RUSH", "MID", "[CORNER CARRY / LINKER] Blazing 2-hit advancing twin kampilan flurry with strong corner carry."],
		"back": ["BACKFLIP SLASH", "EVADE", "[EVASIVE RETREAT] Acrobatic 14f i-frame backflip launching a retreating coastal wave to peel pressure."],
		"air": ["DIVING CROSS-UP", "AIR", "[CROSS-UP / OTG ENDER] Fast angled dive that crosses over blockers into Hard Knockdown (+20% Mactan Defiance dmg!)."],
		"low": ["LOW REEF SWEEP", "LOW", "[LAUNCHER • COMBO EXTENDER] Low surging coastal wave that hits OTG & pops foes straight into aerial juggles!"],
		"crush": ["KALASAG BREAKER", "CRUSH", "Heavy shield-edge smash that breaks guards wide open."],
		"evade": ["EVADE STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["TIDAL SWEEP", "LOW", "Wide low blade sweep that trips foes into knockdown."],
		"feint": ["SHADOW STEP", "EVADE", "Swift island footwork phase-step through enemy pressure."],
	},
	&"crazy_horse": {
		"style": "LAKOTA WAR CHIEF  •  HIGH-SPEED CROSS-UP",
		"ground": ["PLAINS GALE CLUB", "MID", "[MID POKE / PUSHBACK] Brisk prairie wind war-club gust that controls spacing and chips guards."],
		"forward": ["SPIRIT CROSS-UP DASH", "EVADE", "[CROSS-UP • COMBO EXTENDER] Phases straight behind the opponent for a true Cross-Up strike (+16% Unbroken Wind dmg)!"],
		"back": ["EVASIVE WIND VAULT", "EVADE", "[EVASIVE MOBILITY] 14f i-frame wind-step leap back to escape traps and reset mid-range spacing."],
		"air": ["HAWK DIVE", "AIR", "[GROUND-BOUNCE EXTENDER] Steep downward tomahawk spike that hits OTG and triggers a high Ground-Bounce!"],
		"low": ["EARTH-SHAKER UPPERCUT", "LOW", "[LAUNCHER • COMBO EXTENDER] Stationary floor prairie-wind eruption that hits low + OTG & launches foes skyward!"],
		"crush": ["WAR CRY CRUSH", "CRUSH", "Fierce overhead tomahawk strike that shatters guard poise."],
		"evade": ["EVADE STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "Rapid crouching sweep to keep relentless momentum."],
		"feint": ["SHADOW STEP", "EVADE", "Wind-step phase dash to weave past traps and corners."],
	},
	&"simo_hayha": {
		"style": "THE WHITE DEATH  •  5-ROUND ZONER & SUOMI SMG",
		"ground": ["MOSIN SNIPER SHOT", "PROJ", "[-1 AMMO • ZONER] High-velocity rifle shot dealing up to +28% DEADEYE damage at full-screen range!"],
		"forward": ["ARCTIC PIERCER", "CRUSH", "[-1 AMMO • GUARD-CRUSH / ANTI-PROJ] Braced knee-slide firing an armor-piercing frost-gold round that pierces projectiles & Guard-Crushes blocks!"],
		"back": ["SUOMI SMG SLIDE", "EVADE", "[0 AMMO • EVADE PEEL] 12f i-frame snowy back-slide spraying 5 close-range SMG bursts! (Double-Tap ↓ to reload +2 ammo.)"],
		"air": ["AIMED AIR SNIPE", "AIR", "[-1 AMMO • AIR CONTROL] Smart-aimed mid-air rifle shot with recoil hover control (hits OTG)."],
		"low": ["PRONE SNOW SHOT", "LOW", "[-1 AMMO • LAUNCHER / OTG] Low-angled rifle shot that tags ankles, hits OTG, and launches advancing foes!"],
		"crush": ["RIFLE BUTT CRUSH", "CRUSH", "[GUARD-CRUSH EXTENDER] Heavy close-quarters stock slam that shatters stubborn blocks."],
		"evade": ["ARCTIC BACKFLIP", "EVADE", "[14F I-FRAME EVADE] Drops a frost-smoke pushback burst (Wall-Kick Vaults out of corners!)."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Quick tactical boot sweep to buy breathing room for a reload."],
		"feint": ["FROST DECOY ROLL", "EVADE", "[14F I-FRAME ROLL] Low snow-roll phase dash through attacks to reclaim sniper distance."],
	},
	&"nai_khanom_tom": {
		"style": "MUAY BORAN MASTER  •  POINT-BLANK CLINCH & COUNTER",
		"ground": ["TIGER ELBOW RUSH", "MID", "[PRESSURE / STARTER] Explosive 2-hit fiery Muay Boran elbow blitz built to ignite 4+ hit Eight Limbs Flow chains!"],
		"forward": ["ARMORED FLYING KNEE", "ARMOR", "[ARMOR • WALL-BOUNCE EXTENDER] 1-hit Super Armor lunging knee that powers through pokes and triggers Wall-Bounce!"],
		"back": ["SPINNING BACK-ELBOW", "EVADE", "[EVADE / COUNTER-HIT CRUMPLE] Fast 6f retreating spinning back-elbow (8f i-frames) that Crumple Stuns rushers on Counter-Hit (+4 HP, -0.5s CD)!"],
		"air": ["AXE HEEL DROP", "AIR", "[OVERHEAD / OTG ENDER] Fierce downward Muay Boran Overhead heel slam into Hard Knockdown (hits OTG)."],
		"low": ["LOW SHIN SWEEP", "LOW", "[LAUNCHER • COMBO EXTENDER] Wicked fast low shin sweep that hits OTG & launches into clinch/combo follow-ups!"],
		"crush": ["IRON ELBOW CRUSH", "CRUSH", "Crushing downward 12-to-6 elbow that fractures enemy guards."],
		"evade": ["EVADE STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "Snappy Thai foot sweep for relentless oki."],
		"feint": ["SHADOW STEP", "EVADE", "Lightning phase-step straight into point-blank Muay Boran range."],
	},
	&"zeus": {
		"style": "KING OF OLYMPUS  •  SOVEREIGN THUNDER",
		"ground": ["THUNDERBOLT STRIKE", "PROJ", "Divine lightning strike empowered by +14% Olympus Sovereign damage."],
		"forward": ["LIGHTNING BLINK", "MID", "Blinding thunder-speed rush across the battlefield."],
		"back": ["STORM BLINK", "EVADE", "Electrified back-blink that leaves crackling thunder in its wake."],
		"air": ["SKYBOLT DIVE", "AIR", "Plunging lightning spear crash from high above the clouds."],
		"low": ["GROUND ARC SURGE", "LOW", "Low-running arc of divine electricity that trips standing foes."],
		"crush": ["OLYMPUS WRATH", "CRUSH", "Overwhelming thunder-fist strike that shatters mortal guards."],
		"evade": ["EVADE STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "Crackling low sweep for divine corner pressure."],
		"feint": ["SHADOW STEP", "EVADE", "Thunder-phase dash through enemy offenses."],
	},
	&"thor": {
		"style": "GOD OF THUNDER  •  MJOLNIR",
		"ground": ["MJOLNIR SMASH", "MID", "Earth-shaking hammer blow with massive +18% Stormforged guard chip."],
		"forward": ["BIFROST HAMMER", "ARMOR", "Armored thunderous Mjolnir charge that crushes straight through attacks."],
		"back": ["STORM HAMMER", "EVADE", "Spinning hammer retreat that blasts pursuing enemies back."],
		"air": ["THUNDERCLAP DROP", "AIR", "Cataclysmic downward Mjolnir slam from mid-air."],
		"low": ["QUAKE HAMMER", "LOW", "Low seismic hammer swing that launches foes skyward."],
		"crush": ["ASGARD BREAKER", "CRUSH", "Guard-shattering blow that heals +4 HP via Stormforged!"],
		"evade": ["EVADE STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "Heavy low hammer sweep for knockdown control."],
		"feint": ["SHADOW STEP", "EVADE", "Bifrost phase-step to close distance in an instant."],
	},
	&"susanoo": {
		"style": "GOD OF STORMS  •  TEMPEST KATANA",
		"ground": ["TEMPEST WAVE", "MID", "Raging storm-blade slash that shaves 0.75s off other skill cooldowns."],
		"forward": ["TEMPEST FLASH", "MID", "Hurricane-speed forward draw slash across mid-screen."],
		"back": ["GALE RETREAT", "EVADE", "Cyclone backstep cut that slices rushdown cleanly."],
		"air": ["TYPHOON PLUNGE", "AIR", "Whirling aerial katana plunge that spikes foes down."],
		"low": ["SEA-FLOOR SLASH", "LOW", "Low surging storm cut that chains effortlessly into other skills."],
		"crush": ["STORM CRUSHER", "CRUSH", "Tempest-charged overhead cut that rips through guard."],
		"evade": ["EVADE STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "Razor low sweep for vortex pressure."],
		"feint": ["SHADOW STEP", "EVADE", "Gale phase-step to cross up or escape corners."],
	},
	&"anubis": {
		"style": "LORD OF DUAT  •  SOUL STAFF & CURSE",
		"ground": ["SOUL REAPER", "MID", "Cursed staff strike that siphons 14% unblocked damage back as HP!"],
		"forward": ["DUAT PHANTOM", "MID", "Spectral underworld lunge that steals life on hit."],
		"back": ["UNDERWORLD PHASE", "EVADE", "Ghostly back-phase strike that punishes approaches."],
		"air": ["JACKAL DIVE", "AIR", "Plunging obsidian staff strike from the air."],
		"low": ["TOMB SWEEP", "LOW", "Low cursed sand wave that pops foes upward while draining HP."],
		"crush": ["CURSE BREAKER", "CRUSH", "Shattering underworld blow that breaks enemy defense."],
		"evade": ["EVADE STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "Low staff sweep for hard knockdown setups."],
		"feint": ["SHADOW STEP", "EVADE", "Spectral phase-step through incoming strikes."],
		"ult": ["WEIGHING OF THE HEART", "ULT", "Judges the opponent on the Golden Scales of Ma'at before unleashing an underworld blast."],
	},
	&"dev_kei": {
		"style": "CRIMSON BRAWLER  •  CRIMSON IGNITION",
		"ground": ["CRIMSON PULSE", "PROJ", "Extends his hand to fire a razor-sharp Crimson blast that stuns foes for dash follow-ups."],
		"forward": ["CRIMSON RUSH", "ARMOR", "Armored Crimson forward lunge that rockets Kei across the stage as a combo finisher."],
		"back": ["CRIMSON RECOIL", "EVADE", "Fires a point-blank Crimson blast while rocketing Kei safely backward out of danger."],
		"air": ["CRIMSON METEOR", "AIR", "Fires a range-tracking Crimson blast from mid-air that catches rivals at any distance."],
		"low": ["CRIMSON ERUPTION", "LOW", "Slams the floor to erupt dark Crimson spikes and shattered stone that pop foes up for air combos."],
		"crush": ["CRIMSON BREAKER", "CRUSH", "Point-blank Crimson impact that shatters enemy guard meter on contact."],
		"ult": ["KING CRIMSON / CRIMSON ECLIPSE", "ULT", "1st press awakens KING CRIMSON for 10s (bar acts as timer); press 0 again for instant Crimson Eclipse detonation!"],
		"evade": ["CRIMSON STEP", "EVADE", "Swift Crimson-charged step evade that slips through pressure or wall-kicks out of corners."],
		"sweep": ["CRIMSON SLIDE", "LOW", "Hands-in-pockets low slide kick that sweeps standing foes off their feet."],
		"feint": ["CRIMSON FEINT", "EVADE", "Sudden Crimson flash-feint to bait and slip past incoming counters."],
	},
	&"dev_king": {
		"style": "THE CRIMSON STRIKER  •  RUSHDOWN BOXER",
		"ground": ["DEMPSEY FLURRY", "MID", "Rapid 4-hit weave barrage that links cleanly into heavy attacks or special cancels."],
		"forward": ["GAZELLE UPPERCUT", "LAUNCH", "Explosive step-in leaping uppercut that closes mid-range gaps and launches for air juggles."],
		"back": ["PEEK-A-BOO SLIP COUNTER", "EVADE", "10-frame invulnerable backward slip-step followed immediately by a sharp straight counter-punch."],
		"air": ["METEOR HOOK", "AIR", "Downward aerial hook strike that causes a ground bounce on airborne enemies."],
		"low": ["LIVER BLOW", "LOW", "Fast crouching body hook inflicting a crumple-stagger state."],
		"crush": ["CRIMSON BREAKER", "CRUSH", "Heavy boxing guard-crushing blow that shatters turtling blocks."],
		"ult": ["12-ROUND KNOCKOUT RUSH", "ULT", "Advancing 10-hit boxing combination ending in a slow-motion crimson haymaker with wall-bounce."],
		"evade": ["PEEK-A-BOO STEP", "EVADE", "High-tempo boxing slip step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW BODY SWEEP", "LOW", "Fast low strike to open up standing guards."],
		"feint": ["RHYTHM FEINT", "EVADE", "Quick shoulder feint to bait whiffs and punish."],
	},
	&"dev_kharl": {
		"style": "THE SPIN-MASTER  •  QTE RALLY ZONER",
		"ground": ["FOREHAND SMASH", "PROJ", "Smashes a fast, flat flaming ping-pong ball across the stage; builds Topspin Momentum."],
		"forward": ["UNLIMITED RALLY CHAIN", "QTE", "Launches a stun-lock starter ball! Hit timed WASD prompts on the Table Tennis Paddle meter to chain uncapped bouncing shots."],
		"back": ["BACKSPIN LOB", "LAUNCH", "Steps backward and chops a slow, high-arcing spin ball that pops rushing enemies upward."],
		"air": ["AERIAL DROP SHOT", "AIR", "Mid-air downward angled smash firing a flaming ball that bounces once off the floor."],
		"low": ["UNDER-TABLE SLICE", "LOW", "Low-skimming ping-pong slice running along the ground line that trips standing foes."],
		"crush": ["SPIN BREAKER", "CRUSH", "Blazing heavy paddle smash that shatters enemy guard."],
		"ult": ["DUAL-PADDLE INFERNO BARRAGE", "ULT", "Erupts an inferno flame pillar and launches 12 flaming ping-pong balls into a massive fiery smash!"],
		"evade": ["COURT STEP", "EVADE", "Quick table-tennis footwork evade that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SLICE", "LOW", "Low knockdown slice to open up standing guards."],
		"feint": ["SPIN FEINT", "EVADE", "Deceptive paddle feint to bait whiffs and punish."],
	},
	&"dev_jenny": {
		"style": "THE SHUTTLECOCK EMPRESS  •  AERIAL STRIKER",
		"ground": ["CLEAR DRIVE", "PROJ", "Piercing horizontal glowing shuttlecock that neutralizes weak opposing projectiles."],
		"forward": ["NET RUSH SMASH", "ARMOR", "Forward-leaping jump smash delivering a cyan floor shockwave that spikes targets downward."],
		"back": ["HAIRPIN DROP FEINT", "EVADE", "Graceful back-hop leaving a floating cyan shuttlecock trap in mid-air to intercept rushers."],
		"air": ["JUMP-SMASH ACE", "AIR", "High-altitude downward angled smash launching a high-velocity shuttlecock into the ground."],
		"low": ["LOW LIFT FLICK", "LAUNCH", "Crouching upward racket flick that launches adjacent opponents skyward."],
		"crush": ["ACE BREAKER", "CRUSH", "Crisp overhead racket smash that shatters blocking guards."],
		"ult": ["MATCH POINT: SKYFALL SHUTTLE STORM", "ULT", "Leaps skyward firing 6 steep-angled glowing shuttlecocks followed by a dive-smash shockwave!"],
		"evade": ["FEATHER STEP", "EVADE", "Agile cyan feather-trail step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["COURT SWEEP", "LOW", "Low racket sweep to knock standing guards off balance."],
		"feint": ["DROP FEINT", "EVADE", "Graceful court feint to bait whiffs and punish."],
	},
	&"dev_hans": {
		"style": "THE IRON PHYSIQUE  •  FULL-SCREEN FLEX BRUISER",
		"ground": ["FRONT DOUBLE BICEPS", "FLEX", "14-frame golden spotlight telegraph & full-screen flex shockwave at the opponent's coordinates."],
		"forward": ["MOST MUSCULAR QUAKE", "LAUNCH", "Hunches into a Most Muscular flex, erupting a heavy targeted shockwave that pops foes upward."],
		"back": ["LAT SPREAD DEFLECT", "ARMOR", "Lat flare stance granting 1 hit of Super Armor while generating a radial pushback shockwave."],
		"air": ["SKY VACUUM POSE", "AIR", "Mid-air bodybuilding pose that halts falling momentum and emits a full-screen downward flex wave."],
		"low": ["QUAD STOMP FLEX", "LOW", "Stomps and flexes quads, triggering a low-hitting golden flex burst at the target's feet."],
		"crush": ["IRON CRUSH", "CRUSH", "Massive golden bicep impact that shatters blocks."],
		"ult": ["MR. OLYMPIA: 5-POSE ROUTINE", "ULT", "Dims the stage to a golden spotlight for 4 consecutive flex shockwaves + stage-wide Most Muscular blast!"],
		"evade": ["POSE PIVOT", "EVADE", "Heavy pivot step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["CALF SWEEP", "LOW", "Low knockdown sweep to open up standing guards."],
		"feint": ["FLEX FEINT", "EVADE", "Sudden pose feint to bait whiffs and punish."],
	},
	&"magellan": {
		"style": "PORTUGUESE NAVIGATOR  •  HYBRID RAPIER & FLINTLOCK",
		"ground": ["FLINTLOCK SHOT", "PROJ", "[POKE / SPACER] Warm brass-gold gunpowder shot dealing +14% Armada Salvo damage at mid/long range."],
		"forward": ["RAPIER BLITZ", "MID", "[CORNER CARRY / LINKER] Fast 2-hit advancing gilded rapier flurry for tight pressure."],
		"back": ["BACK-HOP PISTOL", "EVADE", "[EVADE PEEL] 12f i-frame back-hop firing a brass shot (+6 Meter & -0.6s CDs on hit)!"],
		"air": ["RAPIER PLUNGE", "AIR", "[ENDER / OTG] Angled gilded rapier dive into Hard Knockdown (hits OTG)."],
		"low": ["DECK SWEEP", "LOW", "[LAUNCHER • COMBO EXTENDER] Low rapier trip + gunpowder pop that hits OTG & launches standing blockers!"],
		"crush": ["CONQUISTADOR BREAKER", "CRUSH", "[GUARD-CRUSH EXTENDER] Heavy gilded rapier pommel slam that shatters defensive blocks."],
		"evade": ["NAUTICAL STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Fast crouching boot-and-blade sweep for hard knockdowns."],
		"feint": ["SHADOW STEP", "EVADE", "Phase-step dash through pressure to reposition cleanly."],
	},
	&"genghis_khan": {
		"style": "GREAT KHAN OF THE STEPPE  •  ARMORED BRUISER",
		"ground": ["STEPPE BOW SHOT", "PROJ", "[MID POKE] Fast blazing Mongol war-bow arrow to control space and chip blocks."],
		"forward": ["ARMORED SABER CLEAVE", "ARMOR", "[ARMOR • WALL-BOUNCE EXTENDER] 1-hit Super Armor curved saber rush that powers through pokes into Wall-Bounce!"],
		"back": ["PARTHIAN BACK-HOP ARROW", "EVADE", "[EVADE PEEL] 12f i-frame retreating steppe-archer hop loosing a flaming counter-arrow."],
		"air": ["HAWK ARROW", "AIR", "[AIR CONTROL / OTG] Smart-aimed downward fiery steppe arrow with hover control (hits OTG)."],
		"low": ["LOW SABER SWEEP", "LOW", "[LAUNCHER • COMBO EXTENDER] Stationary crimson-bronze low slash that hits OTG & launches foes skyward!"],
		"crush": ["KHAN'S DECREE", "CRUSH", "[GUARD-CRUSH EXTENDER] Crushing two-handed overhead saber strike that shatters stubborn guards."],
		"evade": ["STEPPE SIDESTEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Heavy low saber sweep scoring a clean knockdown."],
		"feint": ["SHADOW STEP", "EVADE", "Phase-step rush to slip past projectiles or escape corners."],
	},
	&"sun_tzu": {
		"style": "GRAND STRATEGIST  •  TACTICIAN & COUNTER",
		"ground": ["JADE FAN GUST", "MID", "[SPACER / LINKER] Crisp emerald-jade war-fan wave with pushback (+8 Meter & -0.75s CDs on hit)."],
		"forward": ["GLIDING JIAN THRUST", "CRUSH", "[GUARD-CRUSH EXTENDER] Fast forward jian lunge that shatters stubborn blocks into 38f stagger!"],
		"back": ["EMPTY FORT COUNTER", "DEF", "[COUNTER • CRUMPLE EXTENDER] Counters melee & close projectiles into 34f Crumple Stun (auto-gusts if unhit)!"],
		"air": ["HOVERING FAN CUT", "AIR", "[GROUND-BOUNCE EXTENDER] Downward emerald-jade fan arc that hits OTG and triggers Ground-Bounce!"],
		"low": ["LOW SERPENT SWEEP", "LOW", "[LAUNCHER • COMBO EXTENDER] Stationary floor Taiji seal eruption that hits low + OTG & launches skyward!"],
		"crush": ["ART OF BREAKING", "CRUSH", "[GUARD-CRUSH EXTENDER] Calculated two-handed jian strike built to shatter defensive stances."],
		"evade": ["TACTICAL STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Crisp low jian trip for clean knockdown setups."],
		"feint": ["SHADOW STEP", "EVADE", "Phase-step feint to bait whiffs and punish."],
	},
	&"jack_the_ripper": {
		"style": "WHITECHAPEL PHANTOM  •  GLASS-CANNON ASSASSIN",
		"ground": ["THROWING SCALPEL", "PROJ", "[POKE / LINKER] Fast short-mid twin crimson-steel surgical blades to start 4+ hit bleed chains."],
		"forward": ["SHADOW-BLINK CROSS-UP", "EVADE", "[CROSS-UP • COMBO EXTENDER] Phases straight behind the opponent into a crimson X-carve (-0.6s CDs on hit)!"],
		"back": ["FOG BACKSTEP", "EVADE", "[EVADE MOBILITY] 14f i-frame gothic crimson-mist vanish to escape pressure cleanly."],
		"air": ["ROOFTOP PLUNGE", "AIR", "[ENDER / OTG] Steep twin-dagger crimson dive into Hard Knockdown (hits OTG)."],
		"low": ["LOW GUTTER SLIDE", "LOW", "[LAUNCHER • COMBO EXTENDER] Fast low-profile crimson carve that hits OTG & launches into air chases!"],
		"crush": ["RIPPER'S EDGE", "CRUSH", "[GUARD-CRUSH EXTENDER] Vicious overhead twin-blade cross-cut that shatters guard meter."],
		"evade": ["FOG STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Fast ankle-slicing low sweep for relentless knockdown pressure."],
		"feint": ["SHADOW STEP", "EVADE", "Phase-step dash through pressure to cross up or escape corners."],
	},
	&"joan_of_arc": {
		"style": "MAID OF ORLÉANS  •  HOLY VANGUARD (+22px)",
		"ground": ["RADIANT BLADE ARC", "MID", "[POKE / LINKER] Long-reach silver-steel & holy gold crescent slash (+4 HP on hit)."],
		"forward": ["ARMORED BANNER CHARGE", "ARMOR", "[ARMOR • WALL-BOUNCE EXTENDER] 1-hit Super Armor lance-banner rush that triggers Wall-Bounce!"],
		"back": ["GUARD RIPOSTE", "DEF", "[EVADE / +12 METER] 10f i-frame retreating holy shield-bash that grants +12 Super Meter!"],
		"air": ["SWORD DIVE", "AIR", "[GROUND-BOUNCE EXTENDER] Angled radiant holy plunge that hits OTG and triggers Ground-Bounce!"],
		"low": ["LOW BANNER SWEEP", "LOW", "[LAUNCHER • COMBO EXTENDER] Extended low polearm sweep that hits OTG & launches standing blockers!"],
		"crush": ["DIVINE JUDGMENT", "CRUSH", "[GUARD-CRUSH EXTENDER] Two-handed radiant overhead cleave that shatters stubborn blocks."],
		"evade": ["SAINT'S STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Disciplined low blade sweep for clean knockdown oki."],
		"feint": ["SHADOW STEP", "EVADE", "Phase-step dash through pressure to reposition cleanly."],
	},
	&"poseidon": {
		"style": "MYTHIC GOD OF THE SEAS  •  ABYSSAL GRAPPLER (+26px)",
		"ground": ["TRIDENT SURGE", "PROJ", "[GOD POKE / CHIP] Crushing abyssal sapphire-aquamarine trident wave (+15% dmg & +20% guard chip)."],
		"forward": ["ARMORED UNDERTOW RUSH", "ARMOR", "[ARMOR • GUARD-CRUSH EXTENDER] 1-hit Super Armor tidal trident charge that shatters stubborn blocks!"],
		"back": ["WHIRLPOOL RETREAT", "EVADE", "[TRAP • COMBO EXTENDER] Backsteps leaving a 2.0s stationary spinning Abyssal Whirlpool trap!"],
		"air": ["TIDAL TRIDENT DROP", "AIR", "[GROUND-BOUNCE • OTG] Heavy downward trident slam that hits OTG and triggers a high Ground-Bounce!"],
		"low": ["KRAKEN ERUPTION", "LOW", "[LAUNCHER • COMBO EXTENDER] Stationary abyssal floor Kraken geyser that hits low + OTG & launches skyward!"],
		"crush": ["TRIDENT BREAKER", "CRUSH", "[GUARD-CRUSH EXTENDER] Mythic overhead trident slam that shatters guard meter."],
		"evade": ["CURRENT STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Wide low trident sweep that scores a hard knockdown."],
		"feint": ["SHADOW STEP", "EVADE", "Phase-step surge through pressure to control stage space."],
	},
}

const BADGE_COLORS := {
	"ULT": Color(0.96, 0.72, 0.18),
	"QTE": Color(1.0, 0.42, 0.12),
	"LAUNCH": Color(0.98, 0.36, 0.46),
	"FLEX": Color(1.0, 0.84, 0.24),
	"ARMOR": Color(0.95, 0.54, 0.16),
	"CRUSH": Color(0.92, 0.24, 0.22),
	"LOW": Color(0.24, 0.74, 0.96),
	"AIR": Color(0.46, 0.76, 1.0),
	"EVADE": Color(0.28, 0.84, 0.56),
	"PROJ": Color(0.74, 0.46, 0.98),
	"MID": Color(0.78, 0.76, 0.72),
	"HIGH": Color(0.96, 0.42, 0.36),
	"THROW": Color(0.96, 0.56, 0.24),
	"DEF": Color(0.42, 0.86, 0.84),
}

var _in_movelist := false
var _main_cursor := 0
var _active_tab := 0 # 0 = P1 champion, 1 = Opponent champion
var _move_cursor := 0
var _fighters: Array[WarriorData] = []
var _move_entries: Array[Dictionary] = []

# Root layers
var _backdrop: PauseScrim
var _main_view: Control
var _movelist_view: Control

# Main Pause UI
var _main_blades: Array[PauseBlade] = []
var _p1_face: TextureRect
var _p2_face: TextureRect
var _matchup_lbl: Label
var _stage_lbl: Label

# Tekken Command List UI
var _tab_panels: Array[Panel] = []
var _tab_styles: Array[StyleBoxFlat] = []
var _tab_labels: Array[Label] = []
var _cl_portrait: TextureRect
var _cl_champ_name: Label
var _cl_champ_style: Label
var _cl_passive_name: Label
var _cl_passive_desc: Label
var _cl_scroll: ScrollContainer
var _cl_rows_box: VBoxContainer
var _cl_row_nodes: Array[MoveRow] = []
var _cl_detail_title: Label
var _cl_detail_desc: Label
var _cl_key_hint: Label

@onready var root: Control = $Root


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_backdrop()
	_build_main_pause_view()
	_build_command_list_view()


func _build_backdrop() -> void:
	_backdrop = PauseScrim.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_backdrop)


func _build_main_pause_view() -> void:
	_main_view = Control.new()
	_main_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_main_view)

	# Clean Tekken 8 left editorial rail (leaves paused arena breathing cleanly on the right!)
	var rail := ColorRect.new()
	rail.offset_left = 0.0
	rail.offset_right = 540.0
	rail.offset_top = 0.0
	rail.offset_bottom = 720.0
	rail.color = Color(0.025, 0.026, 0.040, 0.92)
	_main_view.add_child(rail)

	var edge := ColorRect.new()
	edge.offset_left = 540.0
	edge.offset_right = 543.0
	edge.offset_top = 0.0
	edge.offset_bottom = 720.0
	edge.color = Color(0.92, 0.72, 0.26, 0.72)
	_main_view.add_child(edge)

	var title := Label.new()
	title.offset_left = 52.0
	title.offset_right = 498.0
	title.offset_top = 70.0
	title.offset_bottom = 138.0
	title.text = "PAUSED"
	HudElements.apply_aaa_style(title, HudElements.kinetic_display(), 54, 11, Vector2(3, 4))
	HudElements.apply_metallic_sheen(title, Color(1.0, 0.99, 0.88), Color(1.0, 0.80, 0.26), Color(0.80, 0.42, 0.10), 1.6, 0.62, 0.0, 58.0)
	_main_view.add_child(title)

	# Live face-off strip (P1 vs Opponent portraits + stage)
	var mu_row := HBoxContainer.new()
	mu_row.offset_left = 52.0
	mu_row.offset_right = 496.0
	mu_row.offset_top = 154.0
	mu_row.offset_bottom = 214.0
	mu_row.add_theme_constant_override("separation", 12)
	_main_view.add_child(mu_row)

	_p1_face = _make_portrait_box(Color(0.32, 0.84, 1.0))
	_p2_face = _make_portrait_box(Color(1.0, 0.42, 0.22))
	var mid_meta := VBoxContainer.new()
	mid_meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_meta.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_meta.add_theme_constant_override("separation", 2)

	_matchup_lbl = Label.new()
	_matchup_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_matchup_lbl.clip_text = true
	_matchup_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	HudElements.apply_aaa_style(_matchup_lbl, HudElements.kinetic_name(), 14, 5, Vector2(1, 2))
	_matchup_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
	mid_meta.add_child(_matchup_lbl)

	_stage_lbl = Label.new()
	_stage_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_lbl.clip_text = true
	_stage_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	HudElements.apply_aaa_style(_stage_lbl, HudElements.studio_caps(), 10, 4, Vector2(1, 1))
	_stage_lbl.add_theme_color_override("font_color", Color(0.76, 0.74, 0.68))
	mid_meta.add_child(_stage_lbl)

	mu_row.add_child(_p1_face.get_parent())
	mu_row.add_child(mid_meta)
	mu_row.add_child(_p2_face.get_parent())

	# 4 clean Tekken slanted command blades (+ Training Dummy toggle in Training Lab!)
	var items := [
		["RESUME FIGHT", "RETURN TO THE BATTLEFIELD", false],
		["COMMAND LIST", "MOVE LIST FOR BOTH FIGHTERS", false],
		["RESTART MATCH", "RESET ROUNDS & METER", false],
		["MAIN MENU", "LEAVE MATCH & RETURN TO TITLE", true],
	]
	var y := 268.0
	for i in items.size():
		var item: Array = items[i]
		var blade := PauseBlade.new(String(item[0]), String(item[1]), bool(item[2]))
		blade.offset_left = 52.0
		blade.offset_right = 490.0
		blade.offset_top = y
		blade.offset_bottom = y + 66.0
		blade.gui_input.connect(_on_blade_gui_input.bind(i))
		blade.mouse_entered.connect(_set_main_cursor.bind(i, true))
		_main_view.add_child(blade)
		_main_blades.append(blade)
		y += 80.0

	var hint := Label.new()
	hint.offset_left = 52.0
	hint.offset_right = 516.0
	hint.offset_top = 668.0
	hint.offset_bottom = 696.0
	hint.clip_text = true
	hint.text = "UP/DOWN SELECT  •  ENTER CONFIRM  •  ESC RESUME"
	HudElements.apply_aaa_style(hint, HudElements.studio_caps(), 10, 4, Vector2(1, 1))
	hint.add_theme_color_override("font_color", Color(0.72, 0.70, 0.66))
	_main_view.add_child(hint)


func _build_command_list_view() -> void:
	# Dedicated Full-Screen Tekken 8 Style Per-Champion Command List
	_movelist_view = Control.new()
	_movelist_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_movelist_view.visible = false
	root.add_child(_movelist_view)

	var frame := Panel.new()
	frame.offset_left = 54.0
	frame.offset_right = 1226.0
	frame.offset_top = 34.0
	frame.offset_bottom = 686.0
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.025, 0.026, 0.038, 0.96)
	fsb.border_width_top = 3
	fsb.border_width_bottom = 2
	fsb.border_width_left = 1
	fsb.border_width_right = 1
	fsb.border_color = Color(0.90, 0.72, 0.28, 0.90)
	fsb.shadow_color = Color(0.0, 0.0, 0.0, 0.85)
	fsb.shadow_size = 24
	frame.add_theme_stylebox_override("panel", fsb)
	_movelist_view.add_child(frame)

	# Top Bar: Title + Fighter Switcher Tabs [P1 vs Opponent]
	var cl_title := Label.new()
	cl_title.offset_left = 28.0
	cl_title.offset_right = 420.0
	cl_title.offset_top = 14.0
	cl_title.offset_bottom = 58.0
	cl_title.text = "COMMAND LIST"
	HudElements.apply_aaa_style(cl_title, HudElements.kinetic_display(), 34, 9, Vector2(2, 3))
	HudElements.apply_metallic_sheen(cl_title, Color(1.0, 0.99, 0.88), Color(1.0, 0.80, 0.26), Color(0.78, 0.42, 0.10), 1.6, 0.56, 0.0, 38.0)
	frame.add_child(cl_title)

	var tab_row := HBoxContainer.new()
	tab_row.offset_left = 480.0
	tab_row.offset_right = 1148.0
	tab_row.offset_top = 16.0
	tab_row.offset_bottom = 54.0
	tab_row.alignment = BoxContainer.ALIGNMENT_END
	tab_row.add_theme_constant_override("separation", 10)
	frame.add_child(tab_row)

	for t in 2:
		var tp := Panel.new()
		tp.custom_minimum_size = Vector2(280.0, 38.0)
		var tsb := StyleBoxFlat.new()
		tsb.bg_color = Color(0.07, 0.075, 0.10, 0.95)
		tsb.border_width_bottom = 3
		tsb.border_color = Color(0.45, 0.40, 0.32, 0.7)
		tp.add_theme_stylebox_override("panel", tsb)
		tp.gui_input.connect(_on_tab_gui_input.bind(t))
		tab_row.add_child(tp)
		_tab_panels.append(tp)
		_tab_styles.append(tsb)

		var tl := Label.new()
		tl.set_anchors_preset(Control.PRESET_FULL_RECT)
		tl.offset_left = 10.0
		tl.offset_right = -10.0
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tl.clip_text = true
		tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		HudElements.apply_aaa_style(tl, HudElements.kinetic_name(), 13, 4, Vector2(1, 1))
		tp.add_child(tl)
		_tab_labels.append(tl)

	# Champion Profile + Passive Banner
	var prof_bg := ColorRect.new()
	prof_bg.offset_left = 24.0
	prof_bg.offset_right = 1148.0
	prof_bg.offset_top = 60.0
	prof_bg.offset_bottom = 166.0
	prof_bg.color = Color(0.055, 0.058, 0.082, 0.96)
	frame.add_child(prof_bg)

	# Revamped wide Cut-In Portrait Banner on the left beside the fighter's name!
	var cutin_card := Panel.new()
	cutin_card.offset_left = 32.0
	cutin_card.offset_top = 66.0
	cutin_card.offset_right = 198.0
	cutin_card.offset_bottom = 160.0
	var cutin_sb := StyleBoxFlat.new()
	cutin_sb.bg_color = Color(0.08, 0.085, 0.12, 1.0)
	cutin_sb.border_color = Color(0.96, 0.78, 0.28, 0.95)
	cutin_sb.set_border_width_all(2)
	cutin_sb.set_corner_radius_all(4)
	cutin_card.add_theme_stylebox_override("panel", cutin_sb)
	cutin_card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.add_child(cutin_card)

	_cl_portrait = TextureRect.new()
	_cl_portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cl_portrait.offset_left = 2.0
	_cl_portrait.offset_top = 2.0
	_cl_portrait.offset_right = -2.0
	_cl_portrait.offset_bottom = -2.0
	_cl_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cl_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cl_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cutin_card.add_child(_cl_portrait)

	_cl_champ_name = Label.new()
	_cl_champ_name.offset_left = 212.0
	_cl_champ_name.offset_right = 602.0
	_cl_champ_name.offset_top = 70.0
	_cl_champ_name.offset_bottom = 114.0
	_cl_champ_name.clip_text = true
	_cl_champ_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	HudElements.apply_aaa_style(_cl_champ_name, HudElements.kinetic_display(), 28, 7, Vector2(2, 3))
	HudElements.apply_metallic_sheen(_cl_champ_name, Color(1.0, 0.99, 0.90), Color(1.0, 0.84, 0.34), Color(0.80, 0.44, 0.12), 1.6, 0.54, 0.0, 34.0)
	frame.add_child(_cl_champ_name)

	_cl_champ_style = Label.new()
	_cl_champ_style.offset_left = 214.0
	_cl_champ_style.offset_right = 602.0
	_cl_champ_style.offset_top = 116.0
	_cl_champ_style.offset_bottom = 152.0
	_cl_champ_style.clip_text = true
	_cl_champ_style.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	HudElements.apply_aaa_style(_cl_champ_style, HudElements.studio_caps(), 11, 4, Vector2(1, 1))
	_cl_champ_style.add_theme_color_override("font_color", Color(0.84, 0.82, 0.76))
	frame.add_child(_cl_champ_style)

	# Right-side Signature Passive block
	var p_div := ColorRect.new()
	p_div.offset_left = 612.0
	p_div.offset_right = 615.0
	p_div.offset_top = 72.0
	p_div.offset_bottom = 154.0
	p_div.color = Color(0.92, 0.74, 0.28, 0.75)
	frame.add_child(p_div)

	_cl_passive_name = Label.new()
	_cl_passive_name.offset_left = 628.0
	_cl_passive_name.offset_right = 1136.0
	_cl_passive_name.offset_top = 68.0
	_cl_passive_name.offset_bottom = 92.0
	_cl_passive_name.clip_text = true
	_cl_passive_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	HudElements.apply_aaa_style(_cl_passive_name, HudElements.studio_caps(), 12, 4, Vector2(1, 1))
	_cl_passive_name.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	frame.add_child(_cl_passive_name)

	_cl_passive_desc = Label.new()
	_cl_passive_desc.offset_left = 628.0
	_cl_passive_desc.offset_right = 1136.0
	_cl_passive_desc.offset_top = 94.0
	_cl_passive_desc.offset_bottom = 158.0
	_cl_passive_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cl_passive_desc.clip_text = true
	HudElements.apply_aaa_style(_cl_passive_desc, HudElements.studio_caps(), 11, 3, Vector2(1, 1))
	_cl_passive_desc.add_theme_color_override("font_color", Color(0.88, 0.88, 0.92))
	frame.add_child(_cl_passive_desc)

	# Column Headers
	var hdr_bar := ColorRect.new()
	hdr_bar.offset_left = 24.0
	hdr_bar.offset_right = 1148.0
	hdr_bar.offset_top = 172.0
	hdr_bar.offset_bottom = 198.0
	hdr_bar.color = Color(0.08, 0.075, 0.10, 0.95)
	frame.add_child(hdr_bar)

	_add_col_header(frame, "MOVE NAME", 42.0, 440.0)
	_add_col_header(frame, "COMMAND INPUT", 476.0, 940.0)
	_add_col_header(frame, "TYPE", 980.0, 1118.0, HORIZONTAL_ALIGNMENT_RIGHT)

	# Scrollable Tekken Move Table
	_cl_scroll = ScrollContainer.new()
	_cl_scroll.offset_left = 24.0
	_cl_scroll.offset_right = 1148.0
	_cl_scroll.offset_top = 202.0
	_cl_scroll.offset_bottom = 528.0
	_cl_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(_cl_scroll)

	_cl_rows_box = VBoxContainer.new()
	_cl_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cl_rows_box.add_theme_constant_override("separation", 4)
	_cl_scroll.add_child(_cl_rows_box)

	# Bottom Live Move Detail Inspector (wrapped cleanly inside frame!)
	var det_bg := ColorRect.new()
	det_bg.offset_left = 24.0
	det_bg.offset_right = 1148.0
	det_bg.offset_top = 536.0
	det_bg.offset_bottom = 612.0
	det_bg.color = Color(0.055, 0.052, 0.072, 0.96)
	frame.add_child(det_bg)

	var det_accent := ColorRect.new()
	det_accent.offset_left = 24.0
	det_accent.offset_right = 29.0
	det_accent.offset_top = 536.0
	det_accent.offset_bottom = 612.0
	det_accent.color = Color(0.96, 0.78, 0.28, 1.0)
	frame.add_child(det_accent)

	_cl_detail_title = Label.new()
	_cl_detail_title.offset_left = 44.0
	_cl_detail_title.offset_right = 1132.0
	_cl_detail_title.offset_top = 540.0
	_cl_detail_title.offset_bottom = 566.0
	_cl_detail_title.clip_text = true
	_cl_detail_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	HudElements.apply_aaa_style(_cl_detail_title, HudElements.kinetic_name(), 15, 5, Vector2(1, 2))
	_cl_detail_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
	frame.add_child(_cl_detail_title)

	_cl_detail_desc = Label.new()
	_cl_detail_desc.offset_left = 44.0
	_cl_detail_desc.offset_right = 1132.0
	_cl_detail_desc.offset_top = 566.0
	_cl_detail_desc.offset_bottom = 608.0
	_cl_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cl_detail_desc.clip_text = true
	HudElements.apply_aaa_style(_cl_detail_desc, HudElements.studio_caps(), 11, 3, Vector2(1, 1))
	_cl_detail_desc.add_theme_color_override("font_color", Color(0.92, 0.92, 0.95))
	frame.add_child(_cl_detail_desc)

	_cl_key_hint = Label.new()
	_cl_key_hint.offset_left = 24.0
	_cl_key_hint.offset_right = 1148.0
	_cl_key_hint.offset_top = 618.0
	_cl_key_hint.offset_bottom = 644.0
	_cl_key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cl_key_hint.text = "UP / DOWN  BROWSE MOVES     •     LEFT / RIGHT  SWITCH FIGHTER     •     ESC / BACKSPACE  BACK TO PAUSE"
	HudElements.apply_aaa_style(_cl_key_hint, HudElements.studio_caps(), 11, 4, Vector2(1, 1))
	_cl_key_hint.add_theme_color_override("font_color", Color(0.76, 0.74, 0.68))
	frame.add_child(_cl_key_hint)


func _add_col_header(parent: Control, text: String, x1: float, x2: float, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var lbl := Label.new()
	lbl.offset_left = x1
	lbl.offset_right = x2
	lbl.offset_top = 158.0
	lbl.offset_bottom = 180.0
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = text
	HudElements.apply_aaa_style(lbl, HudElements.studio_caps(), 11, 3, Vector2(1, 1))
	lbl.add_theme_color_override("font_color", Color(0.72, 0.70, 0.66))
	parent.add_child(lbl)


func _make_portrait_box(border_col: Color, sz: float = 56.0) -> TextureRect:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(sz, sz)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.07, 0.10, 1.0)
	sb.set_border_width_all(2)
	sb.border_color = border_col
	frame.add_theme_stylebox_override("panel", sb)

	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(clip)

	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.offset_bottom = 10.0
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(tr)
	return tr


## Connected to Main.pause_pressed (GDD 8.5).
func open() -> void:
	_fighters.clear()
	var p1: WarriorData = GameState.picks[0]
	var opp: WarriorData = GameState.current_opponent()
	if p1 != null:
		_fighters.append(p1)
	if opp != null:
		_fighters.append(opp)

	if p1 != null and opp != null:
		_matchup_lbl.text = "%s  VS  %s" % [p1.display_name.to_upper(), opp.display_name.to_upper()]
		_p1_face.texture = p1.cutin_texture
		_p2_face.texture = opp.cutin_texture
		_p2_face.flip_h = true
	else:
		_matchup_lbl.text = "GUNAROK ARENA"
	_stage_lbl.text = GameState.match_label()

	_in_movelist = false
	_main_cursor = 0
	_active_tab = 0
	_main_view.visible = true
	_movelist_view.visible = false
	_refresh_training_blade()
	_set_main_cursor(0, false)

	visible = true
	_main_view.modulate.a = 0.0
	_main_view.position.x = -42.0
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_main_view, "modulate:a", 1.0, 0.16)
	tw.parallel().tween_property(_main_view, "position:x", 0.0, 0.20).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	AudioManager.play_sfx(&"ui_confirm")


func close() -> void:
	_in_movelist = false
	visible = false


func _open_command_list() -> void:
	_in_movelist = true
	_active_tab = 0
	_move_cursor = 0
	_main_view.visible = false
	_movelist_view.visible = true
	_populate_command_list()
	_movelist_view.modulate.a = 0.0
	_movelist_view.position.y = 18.0
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_movelist_view, "modulate:a", 1.0, 0.16)
	tw.parallel().tween_property(_movelist_view, "position:y", 0.0, 0.20).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	AudioManager.play_sfx(&"ui_confirm")


func _close_command_list() -> void:
	_in_movelist = false
	_movelist_view.visible = false
	_main_view.visible = true
	AudioManager.play_sfx(&"ui_back")


func _populate_command_list() -> void:
	# Update top fighter tabs
	for t in 2:
		var has_f := t < _fighters.size()
		_tab_panels[t].visible = has_f
		if has_f:
			var prefix := "P1" if t == 0 else ("CPU" if GameState.is_arcade() else "P2")
			_tab_labels[t].text = "[%s]  %s" % [prefix, _fighters[t].display_name.to_upper()]
			var active := (t == _active_tab)
			var accent := Color(0.32, 0.84, 1.0) if t == 0 else Color(1.0, 0.44, 0.22)
			_tab_styles[t].bg_color = Color(0.11, 0.115, 0.16, 1.0) if active else Color(0.05, 0.052, 0.072, 0.92)
			_tab_styles[t].border_color = accent if active else Color(0.35, 0.32, 0.28, 0.55)
			_tab_labels[t].add_theme_color_override("font_color", Color(1.0, 0.95, 0.82) if active else Color(0.68, 0.68, 0.72))

	if _fighters.is_empty():
		return
	var w: WarriorData = _fighters[clampi(_active_tab, 0, _fighters.size() - 1)]
	var use_p2_keys := (_active_tab == 1 and not GameState.is_arcade())
	var kit: Dictionary = CHAMPION_MOVES.get(w.id, CHAMPION_MOVES[&"leonidas"])
	var passive: Dictionary = Balance.CHAMPION_PASSIVES.get(w.id, {"name": "WARRIOR SPIRIT", "desc": "Balanced arena combatant."})

	_cl_portrait.texture = w.cutin_texture
	_cl_champ_name.text = w.display_name.to_upper()
	_cl_champ_style.text = "%s   •   %s" % [w.homeland.to_upper(), String(kit["style"])]
	_cl_passive_name.text = "PASSIVE  •  %s" % String(passive["name"])
	_cl_passive_desc.text = String(passive["desc"])

	# Button symbols tailored to P1 (WASD + U/I/O/P/0) or P2 Versus (Arrows + K/L/;/'/ENT)
	var k_l := "K" if use_p2_keys else "U"
	var k_h := "L" if use_p2_keys else "I"
	var k_s := ";" if use_p2_keys else "O"
	var k_b := "'" if use_p2_keys else "P"
	var k_u := "ENTER" if use_p2_keys else "P"

	# Build categorized Tekken 8 Move List for THIS champion!
	_move_entries.clear()
	_move_entries.append({"section": "ULTIMATE ART"})
	_move_entries.append({
		"name": w.special_name.to_upper(),
		"keys": [k_u],
		"badge": "ULT",
		"desc": "100% Super Meter. Unleashes %s's signature cinematic Ultimate Art! Press simultaneously against an enemy Ultimate to trigger an ULTIMATE CLASH!" % w.display_name,
	})

	_move_entries.append({"section": "SIGNATURE SKILLS  (5 DIRECTIONAL ARTS)"})
	var skill_defs := [
		["ground", [k_l, k_h]],
		["forward", ["→", k_l, k_h]],
		["back", ["←", k_l, k_h]],
		["air", ["AIR", k_l, k_h]],
		["low", ["↓", k_l, k_h]],
	]
	for sd: Array in skill_defs:
		var info: Array = kit[sd[0]]
		_move_entries.append({
			"name": String(info[0]),
			"keys": sd[1],
			"badge": String(info[1]),
			"desc": String(info[2]),
		})

	var g_info: Array = Balance.CHAMPION_GRABS.get(w.id, ["SIGNATURE GRAB", "Unblockable close-range command grab."])
	_move_entries.append({"section": "COMMAND GRABS  (5 DIRECTIONAL GRAPPLES • UNBLOCKABLE)"})
	_move_entries.append({
		"name": String(g_info[0]),
		"keys": [k_l, k_s],
		"badge": "THROW",
		"desc": String(g_info[1]),
	})
	_move_entries.append({
		"name": "ADVANCING RUSH GRAB",
		"keys": ["→", k_l, k_s],
		"badge": "ARMOR" if w.id in Balance.TRUE_GRAPPLERS else "THROW",
		"desc": "Lunging command grab to catch blockers from mid-close range (Super Armor for True Grapplers).",
	})
	_move_entries.append({
		"name": "CORNER SIDE-SWITCH THROW",
		"keys": ["←", k_l, k_s],
		"badge": "THROW",
		"desc": "Unblockable reversal throw that flips the opponent behind you to escape corner traps.",
	})
	_move_entries.append({
		"name": "GROUND-BOUNCE SLAM",
		"keys": ["↓", k_l, k_s],
		"badge": "LAUNCH",
		"desc": "Catches crouching blockers and slams them into a high ground-bounce for combo follow-ups.",
	})
	_move_entries.append({
		"name": "SKY-SNATCH AIR THROW",
		"keys": ["AIR", k_l, k_s],
		"badge": "AIR",
		"desc": "Snatches airborne opponents out of the sky to punish jump-ins and air-combo spammers.",
	})
	_move_entries.append({
		"name": "COMBO BURST / AIR ESCAPE",
		"keys": [k_l, k_h, k_s],
		"badge": "DEF",
		"desc": "Costs 50% Super Meter while in hitstun/juggled. Blows the attacker away and resets neutral! (Tap Jump or Back after 4+ air hits to Air-Tech free.)",
	})

	_move_entries.append({"section": "UNIQUE NORMALS & LAUNCHERS"})
	var c_info: Array = kit["crush"]
	var e_info: Array = kit.get("evade", ["EVADE STEP", "EVADE", "Quick evasive step."])
	var sw_info: Array = kit.get("sweep", ["LOW SWEEP", "LOW", "Low knockdown sweep."])
	var f_info: Array = kit.get("feint", ["SHADOW STEP", "EVADE", "Quick evasive feint."])
	_move_entries.append({"name": String(c_info[0]), "keys": ["→", k_s], "badge": String(c_info[1]), "desc": String(c_info[2])})
	_move_entries.append({"name": "SKY LAUNCHER", "keys": [k_h, k_s], "badge": "AIR", "desc": "High anime launcher — tap JUMP immediately on hit to Air-Chase into a full aerial juggle!"})
	_move_entries.append({"name": String(sw_info[0]), "keys": ["↓", k_s], "badge": String(sw_info[1]), "desc": String(sw_info[2])})
	_move_entries.append({"name": String(f_info[0]), "keys": [k_l, k_s], "badge": String(f_info[1]), "desc": String(f_info[2])})
	_move_entries.append({"name": String(e_info[0]) + " / WALL VAULT", "keys": ["←", k_s], "badge": String(e_info[1]), "desc": String(e_info[2])})

	_move_entries.append({"section": "CORE COMBAT & DEFENSE"})
	_move_entries.append({"name": "LIGHT STRIKE / CHAIN", "keys": [k_l], "badge": "HIGH", "desc": "Fast startup poke that cancels seamlessly into Heavy, Directional Skills, or Launchers."})
	_move_entries.append({"name": "HEAVY STRIKE", "keys": [k_h], "badge": "MID", "desc": "High-impact weapon strike; hold Forward or Crouch for directional heavy variants."})
	_move_entries.append({"name": "SEIZE THROW / TECH", "keys": [k_s], "badge": "THROW", "desc": "Breaks standing guard at point-blank range. Press simultaneously when grabbed to TECH!"})
	_move_entries.append({"name": "GUARD / JUST-GUARD PARRY", "keys": ["←"], "badge": "DEF", "desc": "Hold Back (or Down-Back for lows) to block. Tap Back right before impact (7f window) for a Just-Guard Perfect Parry!"})
	_move_entries.append({"name": "RUSH CANCEL / DASH", "keys": ["→", "→"], "badge": "EVADE", "desc": "Double-tap to Dash. Double-tap Forward on hit (25% Meter) for a Drive-Rush combo extension!"})
	if GameState.is_tag_team():
		var k_tag := "\\" if use_p2_keys else "Q"
		_move_entries.append({"name": "TAG TEAM SWITCH", "keys": [k_tag], "badge": "EVADE", "desc": "Tekken Tag switch! Calls in your next alive teammate mid-match while preserving each warrior's exact HP!"})

	# Rebuild UI rows cleanly
	for child in _cl_rows_box.get_children():
		child.queue_free()
	_cl_row_nodes.clear()

	var move_num := 0
	for entry in _move_entries:
		if entry.has("section"):
			var sec := Label.new()
			sec.custom_minimum_size = Vector2(0.0, 26.0)
			sec.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			sec.text = "  %s" % String(entry["section"])
			HudElements.apply_aaa_style(sec, HudElements.studio_caps(), 11, 3, Vector2(1, 1))
			sec.add_theme_color_override("font_color", Color(0.96, 0.78, 0.30))
			_cl_rows_box.add_child(sec)
		else:
			move_num += 1
			var row_idx := _cl_row_nodes.size()
			var row := MoveRow.new(move_num, entry, BADGE_COLORS.get(String(entry["badge"]), Color(0.75, 0.75, 0.75)))
			row.gui_input.connect(_on_move_row_clicked.bind(row_idx))
			_cl_rows_box.add_child(row)
			_cl_row_nodes.append(row)

	_move_cursor = 0
	_select_move_row(0, false)


func _select_move_row(idx: int, play_sfx: bool = true) -> void:
	if _cl_row_nodes.is_empty():
		return
	_move_cursor = clampi(idx, 0, _cl_row_nodes.size() - 1)
	for i in _cl_row_nodes.size():
		_cl_row_nodes[i].set_selected(i == _move_cursor)
	var cur := _cl_row_nodes[_move_cursor]
	_cl_detail_title.text = "%02d   %s   [%s]" % [cur.move_no, String(cur.data["name"]), String(cur.data["badge"])]
	_cl_detail_desc.text = String(cur.data["desc"])
	_cl_scroll.ensure_control_visible.call_deferred(cur)
	if play_sfx:
		AudioManager.play_sfx(&"ui_move", -6.0)


func _set_main_cursor(idx: int, play_sfx: bool = true) -> void:
	if idx == _main_cursor and play_sfx:
		return
	_main_cursor = wrapi(idx, 0, _main_blades.size())
	for i in _main_blades.size():
		_main_blades[i].set_focused(i == _main_cursor)
	if play_sfx and visible:
		AudioManager.play_sfx(&"ui_move")


func _refresh_training_blade() -> void:
	if _main_blades.size() < 3:
		return
	var b := _main_blades[2]
	if GameState.is_training():
		var names := ["STAND", "BLOCK ALL", "AUTO JUMP", "CPU FIGHT"]
		var d_name: String = names[clampi(GameState.training_dummy_mode, 0, names.size() - 1)]
		b.set_labels("DUMMY: %s" % d_name, "PRESS ENTER TO CYCLE DUMMY BEHAVIOR")
	else:
		b.set_labels("RESTART MATCH", "RESET ROUNDS & METER")


func _activate_main_item(idx: int) -> void:
	match idx:
		0:
			_on_resume_pressed()
		1:
			_open_command_list()
		2:
			if GameState.is_training():
				GameState.training_dummy_mode = (GameState.training_dummy_mode + 1) % 4
				AudioManager.play_sfx(&"ui_confirm")
				_refresh_training_blade()
				var hud_node := get_tree().root.find_child("HUD", true, false)
				if hud_node != null and hud_node.has_method(&"refresh_training_banner"):
					hud_node.call(&"refresh_training_banner")
			else:
				_on_restart_pressed()
		3:
			_on_menu_pressed()


func _on_blade_gui_input(event: InputEvent, idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_set_main_cursor(idx, false)
		_activate_main_item(idx)


func _on_tab_gui_input(event: InputEvent, tab: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if tab != _active_tab and tab < _fighters.size():
			_active_tab = tab
			AudioManager.play_sfx(&"ui_move")
			_populate_command_list()


func _on_move_row_clicked(event: InputEvent, row_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select_move_row(row_idx, true)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event.is_pressed() and not event.is_echo()):
		return
	if _in_movelist:
		if event.is_action_pressed(&"pause") or event.is_action_pressed(&"menu_back") or event.is_action_pressed(&"p1_block") or event.is_action_pressed(&"p2_block"):
			get_viewport().set_input_as_handled()
			_close_command_list()
		elif event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"p1_jump") or event.is_action_pressed(&"p2_jump"):
			get_viewport().set_input_as_handled()
			_select_move_row(_move_cursor - 1)
		elif event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"p1_crouch") or event.is_action_pressed(&"p2_crouch"):
			get_viewport().set_input_as_handled()
			_select_move_row(_move_cursor + 1)
		elif (event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"p1_left") or event.is_action_pressed(&"p2_left")
				or event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"p1_right") or event.is_action_pressed(&"p2_right")):
			if _fighters.size() > 1:
				get_viewport().set_input_as_handled()
				_active_tab = 1 - _active_tab
				AudioManager.play_sfx(&"ui_move")
				_populate_command_list()
		return

	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"menu_back"):
		get_viewport().set_input_as_handled()
		_on_resume_pressed()
	elif event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"p1_jump") or event.is_action_pressed(&"p2_jump"):
		get_viewport().set_input_as_handled()
		_set_main_cursor(_main_cursor - 1)
	elif event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"p1_crouch") or event.is_action_pressed(&"p2_crouch"):
		get_viewport().set_input_as_handled()
		_set_main_cursor(_main_cursor + 1)
	elif event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"p1_light") or event.is_action_pressed(&"p2_light"):
		get_viewport().set_input_as_handled()
		_activate_main_item(_main_cursor)


func _on_resume_pressed() -> void:
	AudioManager.play_sfx(&"ui_back")
	resume_chosen.emit()


func _on_restart_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	restart_chosen.emit()


func _on_menu_pressed() -> void:
	AudioManager.play_sfx(&"ui_back")
	menu_chosen.emit()


class PauseScrim extends Control:
	var _time := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.015, 0.016, 0.026, 0.72))
		# Subtle slow diagonal cinema shimmer across paused backdrop
		var sx := fmod(_time * 48.0, w + 400.0) - 200.0
		draw_polygon(
			PackedVector2Array([Vector2(sx, 0.0), Vector2(sx + 120.0, 0.0), Vector2(sx - 160.0, h), Vector2(sx - 280.0, h)]),
			PackedColorArray([
				Color(1.0, 0.90, 0.62, 0.025), Color(1.0, 0.90, 0.62, 0.0),
				Color(1.0, 0.90, 0.62, 0.0), Color(1.0, 0.90, 0.62, 0.025),
			])
		)


class PauseBlade extends Control:
	var title_text := ""
	var sub_text := ""
	var is_danger := false
	var focused := false
	var _time := 0.0
	var _title_lbl: Label
	var _sub_lbl: Label
	var _slide_tw: Tween

	func _init(title: String, sub: String, danger: bool = false) -> void:
		title_text = title
		sub_text = sub
		is_danger = danger
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void:
		_title_lbl = Label.new()
		_title_lbl.offset_left = 20.0
		_title_lbl.offset_right = 408.0
		_title_lbl.offset_top = 7.0
		_title_lbl.offset_bottom = 41.0
		_title_lbl.clip_text = true
		_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_title_lbl.text = title_text
		HudElements.apply_aaa_style(_title_lbl, HudElements.kinetic_display(), 22, 6, Vector2(2, 2))
		_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_title_lbl)

		_sub_lbl = Label.new()
		_sub_lbl.offset_left = 22.0
		_sub_lbl.offset_right = 406.0
		_sub_lbl.offset_top = 42.0
		_sub_lbl.offset_bottom = 60.0
		_sub_lbl.clip_text = true
		_sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_sub_lbl.text = sub_text
		HudElements.apply_aaa_style(_sub_lbl, HudElements.studio_caps(), 10, 3, Vector2(1, 1))
		_sub_lbl.add_theme_color_override("font_color", Color(0.68, 0.66, 0.64))
		_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_sub_lbl)

	func set_labels(new_title: String, new_sub: String) -> void:
		title_text = new_title
		sub_text = new_sub
		if _title_lbl != null:
			_title_lbl.text = new_title
		if _sub_lbl != null:
			_sub_lbl.text = new_sub

	func set_focused(is_on: bool) -> void:
		focused = is_on
		if _slide_tw != null:
			_slide_tw.kill()
		_slide_tw = create_tween()
		_slide_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_slide_tw.tween_property(self, "offset_left", 68.0 if is_on else 52.0, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		_slide_tw.parallel().tween_property(self, "offset_right", 506.0 if is_on else 490.0, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		if is_on:
			_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
			HudElements.apply_metallic_sheen(_title_lbl, Color(1.0, 0.99, 0.88), Color(1.0, 0.82, 0.30), Color(0.82, 0.44, 0.12), 1.8, 0.55, 0.0, 28.0)
			_sub_lbl.add_theme_color_override("font_color", Color(0.95, 0.84, 0.50))
		else:
			_title_lbl.material = null
			_title_lbl.add_theme_color_override("font_color", Color(0.76, 0.75, 0.74))
			_sub_lbl.add_theme_color_override("font_color", Color(0.56, 0.55, 0.56))
		queue_redraw()

	func _process(delta: float) -> void:
		if focused and is_visible_in_tree():
			_time += delta
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var slant := 16.0
		var poly := PackedVector2Array([Vector2(0.0, 0.0), Vector2(w, 0.0), Vector2(w - slant, h), Vector2(0.0, h)])
		if focused:
			var accent := Color(0.88, 0.24, 0.18) if is_danger else Color(0.96, 0.76, 0.24)
			draw_polygon(poly, PackedColorArray([
				Color(0.11, 0.095, 0.085, 0.94), Color(0.05, 0.05, 0.07, 0.45),
				Color(0.05, 0.05, 0.07, 0.45), Color(0.11, 0.095, 0.085, 0.94),
			]))
			draw_colored_polygon(PackedVector2Array([Vector2(0.0, 0.0), Vector2(6.0, 0.0), Vector2(4.0, h), Vector2(0.0, h)]), accent)
			draw_line(Vector2(0.0, 1.0), Vector2(w, 1.0), Color(accent.r, accent.g, accent.b, 0.55), 1.4)
		else:
			draw_polygon(poly, PackedColorArray([
				Color(0.045, 0.046, 0.065, 0.62), Color(0.035, 0.036, 0.050, 0.16),
				Color(0.035, 0.036, 0.050, 0.16), Color(0.045, 0.046, 0.065, 0.62),
			]))
			draw_line(Vector2(0.0, 0.0), Vector2(0.0, h), Color(0.45, 0.40, 0.34, 0.45), 2.0)


class MoveRow extends Control:
	var move_no := 0
	var data: Dictionary = {}
	var badge_color := Color(0.8, 0.8, 0.8)
	var selected := false

	func _init(num: int, entry: Dictionary, b_col: Color) -> void:
		move_no = num
		data = entry
		badge_color = b_col
		custom_minimum_size = Vector2(0.0, 40.0)
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void:
		var num_lbl := Label.new()
		num_lbl.offset_left = 14.0
		num_lbl.offset_right = 46.0
		num_lbl.offset_top = 0.0
		num_lbl.offset_bottom = 40.0
		num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num_lbl.text = "%02d" % move_no
		HudElements.apply_aaa_style(num_lbl, HudElements.studio_caps(), 11, 3, Vector2(1, 1))
		num_lbl.add_theme_color_override("font_color", Color(0.62, 0.58, 0.50))
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(num_lbl)

		var name_lbl := Label.new()
		name_lbl.offset_left = 50.0
		name_lbl.offset_right = 444.0
		name_lbl.offset_top = 0.0
		name_lbl.offset_bottom = 40.0
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.text = String(data["name"])
		HudElements.apply_aaa_style(name_lbl, HudElements.kinetic_name(), 14, 4, Vector2(1, 1))
		name_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88))
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(name_lbl)

		# Visual Tekken-style Keycap Chips row
		var keys_box := HBoxContainer.new()
		keys_box.offset_left = 456.0
		keys_box.offset_right = 964.0
		keys_box.offset_top = 6.0
		keys_box.offset_bottom = 34.0
		keys_box.add_theme_constant_override("separation", 6)
		keys_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(keys_box)

		var keys: Array = data["keys"]
		for k_idx in keys.size():
			if k_idx > 0:
				var plus := Label.new()
				plus.text = "+"
				plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				HudElements.apply_aaa_style(plus, HudElements.studio_caps(), 12, 3, Vector2(1, 1))
				plus.add_theme_color_override("font_color", Color(0.72, 0.68, 0.60))
				keys_box.add_child(plus)
			var k_str := String(keys[k_idx])
			var chip := PanelContainer.new()
			chip.custom_minimum_size = Vector2(36.0 if k_str.length() <= 2 else 62.0, 26.0)
			var csb := StyleBoxFlat.new()
			var is_dir := k_str in ["→", "←", "↓", "AIR"]
			csb.bg_color = Color(0.14, 0.15, 0.22, 1.0) if is_dir else Color(0.22, 0.16, 0.08, 1.0)
			csb.set_border_width_all(1)
			csb.border_color = Color(0.54, 0.64, 0.84, 0.9) if is_dir else Color(0.94, 0.76, 0.30, 0.95)
			csb.set_corner_radius_all(3)
			csb.content_margin_left = 8.0
			csb.content_margin_right = 8.0
			chip.add_theme_stylebox_override("panel", csb)
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE

			var kl := Label.new()
			kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			kl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			kl.text = k_str
			HudElements.apply_aaa_style(kl, HudElements.studio_caps(), 12, 3, Vector2(1, 1))
			kl.add_theme_color_override("font_color", Color(0.90, 0.95, 1.0) if is_dir else Color(1.0, 0.92, 0.56))
			kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chip.add_child(kl)
			keys_box.add_child(chip)

		# Color-coded Tekken Property Badge Pill (ULT / ARMOR / LOW / AIR / CRUSH / EVADE / PROJ / MID)
		var pill := PanelContainer.new()
		pill.offset_left = 984.0
		pill.offset_right = 1090.0
		pill.offset_top = 7.0
		pill.offset_bottom = 33.0
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(badge_color.r * 0.28, badge_color.g * 0.28, badge_color.b * 0.28, 0.95)
		psb.set_border_width_all(1)
		psb.border_color = badge_color
		psb.set_corner_radius_all(2)
		pill.add_theme_stylebox_override("panel", psb)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pill)

		var bl := Label.new()
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bl.text = String(data["badge"])
		HudElements.apply_aaa_style(bl, HudElements.studio_caps(), 10, 3, Vector2(1, 1))
		bl.add_theme_color_override("font_color", badge_color.lerp(Color.WHITE, 0.35))
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(bl)

	func set_selected(is_on: bool) -> void:
		selected = is_on
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if selected:
			draw_rect(Rect2(0.0, 0.0, w, h), Color(0.14, 0.12, 0.10, 0.95))
			draw_rect(Rect2(0.0, 0.0, 5.0, h), Color(1.0, 0.82, 0.28, 1.0))
			draw_rect(Rect2(0.0, 0.0, w, h), Color(0.96, 0.78, 0.30, 0.65), false, 1.5)
		else:
			var alt := Color(0.052, 0.054, 0.074, 0.86) if (move_no % 2 == 0) else Color(0.038, 0.040, 0.056, 0.86)
			draw_rect(Rect2(0.0, 0.0, w, h), alt)
