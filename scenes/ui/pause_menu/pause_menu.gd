class_name PauseMenu
extends CanvasLayer
## AAA Tekken 8 Style In-Battle Pause Menu + Dedicated Per-Champion Command List:
## - Main Pause view: sleek uncluttered left editorial rail (Resume / Command List / Restart / Main Menu)
##   leaving the paused arena visible on the right (zero wall-of-text!)
## - Command List sub-menu: dedicated Tekken-style move table customized per champion currently
##   battling (switch between P1 & Opponent tabs with Left/Right, scroll moves with Up/Down,
##   color-coded hit-level pills, visual keycap chips, and live tactical detail bar!)

signal resume_chosen
signal resume_requested(side: int)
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
		"back": ["TIGER PHANTOM LUNGE", "EVADE", "[ANTI-ZONER GAP-CLOSER] 14f invulnerable Muay Boran forward slip-dash through projectiles into a Crumple-Stun elbow (+4 HP, -0.5s CD)!"],
		"air": ["AXE HEEL DROP", "AIR", "[OVERHEAD / OTG ENDER] Fierce downward Muay Boran Overhead heel slam into Hard Knockdown (hits OTG)."],
		"low": ["LOW SHIN SWEEP", "LOW", "[LAUNCHER • COMBO EXTENDER] Wicked fast low shin sweep that hits OTG & launches into clinch/combo follow-ups!"],
		"crush": ["IRON ELBOW CRUSH", "CRUSH", "Crushing downward 12-to-6 elbow that fractures enemy guards."],
		"evade": ["EVADE STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "Snappy Thai foot sweep for relentless oki."],
		"feint": ["SHADOW STEP", "EVADE", "Lightning phase-step straight into point-blank Muay Boran range."],
	},
	&"zeus": {
		"style": "MYTHIC GOD OF OLYMPUS  •  SKY ZONER",
		"ground": ["TWIN LIGHTNING BOLTS", "PROJ", "[GOD POKE / ZONER] Fires two blazing golden bolts (+16% Olympus Sovereign dmg)."],
		"forward": ["LIGHTNING BLINK-STRIKE", "EVADE", "[BLINK • WALL-BOUNCE EXTENDER] 8f i-frame golden flash lunge that triggers Wall-Bounce!"],
		"back": ["STORM RETREAT", "EVADE", "[EVADE PEEL] Retreats in golden static while firing a full-screen lightning bolt."],
		"air": ["AIR THUNDER BURST", "AIR", "[GROUND-BOUNCE • OTG] Radiant Olympian golden storm burst that hits OTG & triggers Ground-Bounce!"],
		"low": ["GROUND ELECTRICITY", "LOW", "[LAUNCHER • COMBO EXTENDER] Low surging voltage wave that hits OTG & launches foes skyward!"],
		"crush": ["OLYMPUS BREAKER", "CRUSH", "[GUARD-CRUSH EXTENDER] Heavy golden thunderbolt slam that shatters stubborn blocks."],
		"evade": ["STORM STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Low crackling sweep for clean knockdown spacing."],
		"feint": ["SHADOW STEP", "EVADE", "Phase-step blink through pressure to reclaim full-screen zoning."],
	},
	&"thor": {
		"style": "MYTHIC GOD OF THUNDER  •  HEAVY GRAPPLER",
		"ground": ["MJOLNIR THROW", "PROJ", "[GOD POKE / CHIP] Hurls spinning Mjolnir across the arena with +20% Stormforged guard chip!"],
		"forward": ["ARMORED STORM CHARGE", "ARMOR", "[ARMOR • GUARD-CRUSH EXTENDER] 1-hit Super Armor electric-blue thunder rush (+5 HP on Guard-Crush)!"],
		"back": ["HAMMER RETREAT", "EVADE", "[EVADE PEEL] Backsteps while hurling Mjolnir to punish reckless rushdown."],
		"air": ["AIR HAMMER DROP", "AIR", "[GROUND-BOUNCE • OTG] Heavy downward electric-blue Mjolnir slam that hits OTG & triggers Ground-Bounce!"],
		"low": ["THUNDER QUAKE", "LOW", "[LAUNCHER • COMBO EXTENDER] Stationary electric-blue thunder eruption that hits low + OTG & launches skyward!"],
		"crush": ["MJOLNIR CRUSHER", "CRUSH", "[GUARD-CRUSH EXTENDER] Overhead thunder-hammer slam that shatters guards (+5 HP)."],
		"evade": ["THUNDER STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Heavy low sweep setting up armored command grabs."],
		"feint": ["SHADOW STEP", "EVADE", "Phase-step surge through pressure to close into grapple range."],
	},
	&"susanoo": {
		"style": "MYTHIC GOD OF STORMS  •  JUGGLE GOD",
		"ground": ["KUSANAGI STORM WAVE", "PROJ", "[JUGGLE LINKER] Fast storm-cyan sword wave that shaves 0.75s off other skill CDs!"],
		"forward": ["ADVANCING STORM SLASH", "MID", "[WALL-BOUNCE EXTENDER] Blazing forward tempest-dragon slash that triggers Wall-Bounce!"],
		"back": ["GALE COUNTER-WAVE", "EVADE", "[EVADE PEEL] Retreats in storm wind while firing a slicing Kusanagi crescent."],
		"air": ["AERIAL TEMPEST", "AIR", "[GROUND-BOUNCE • OTG] Swirling cyan-indigo storm slash that hits OTG & triggers Ground-Bounce!"],
		"low": ["LOW SERPENT WAVE", "LOW", "[LAUNCHER • COMBO EXTENDER] Low surging sea-serpent wave that hits OTG & launches into air juggles!"],
		"crush": ["TEMPEST BREAKER", "CRUSH", "[GUARD-CRUSH EXTENDER] Heavy storm-infused overhead Kusanagi cleave that shatters guards."],
		"evade": ["GALE STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Crisp low katana trip for clean knockdown setups."],
		"feint": ["SHADOW STEP", "EVADE", "Instant wind-phase dash to extend pressure or escape corners."],
	},
	&"anubis": {
		"style": "MYTHIC GOD OF DUAT  •  TRAP & SOUL SIPHON",
		"ground": ["SPIRIT HAND PULL", "LAUNCH", "[PULL / LAUNCHER EXTENDER] Spectral amethyst hand that lifts foes & siphons 16% dmg as HP!"],
		"forward": ["ADVANCING DUAT CLAW", "CRUSH", "[GUARD-CRUSH EXTENDER] Forward amethyst-gold soul-claw lunge that shatters stubborn blocks!"],
		"back": ["SCALE GLYPH TRAP", "EVADE", "[TRAP • COMBO EXTENDER] Plants a lingering 2.2s stationary Golden Scale trap on the floor!"],
		"air": ["AIR SOUL DROP", "AIR", "[ENDER / OTG] Spectral underworld soul-flame plunge into Hard Knockdown (hits OTG + heals)."],
		"low": ["SANDS OF DUAT LIFT", "LOW", "[LAUNCHER • COMBO EXTENDER] Stationary amethyst-gold floor eruption that hits low + OTG & launches!"],
		"crush": ["JUDGMENT CRUSH", "CRUSH", "[GUARD-CRUSH EXTENDER] Heavy cursed staff slam that shatters defensive stances."],
		"evade": ["DUAT STEP", "EVADE", "Quick evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Low spectral staff sweep setting up Scale Glyph traps."],
		"feint": ["SHADOW STEP", "EVADE", "Underworld mist phase-step through enemy pressure."],
	},
	&"dev_king": {
		"style": "THE CRIMSON STRIKER  •  RUSHDOWN BOXER",
		"ground": ["4-HIT SPEED JAB FLURRY", "MID", "[COMBO LINKER] Rapid 4-hit advancing jab weave that links cleanly into heavy attacks or specials."],
		"forward": ["RISING UPPERCUT", "LAUNCH", "[LAUNCHER] Explosive step-in leaping uppercut closing mid-range gaps for air juggles."],
		"back": ["BOB-WEAVE SLIP COUNTER", "EVADE", "[EVADE COUNTER] 12f invulnerable slip-step + sharp straight counter (+5 Meter & -0.5s CDs)."],
		"air": ["DIVING HAMMER FIST", "AIR", "[COMBO EXTENDER] Downward aerial dive strike causing a Ground-Bounce on airborne foes."],
		"low": ["LOW LIVER BLOW", "LOW", "[OTG / CRUMPLE] Fast crouching body hook hitting OTG and inflicting crumple-stagger."],
		"crush": ["CRIMSON BREAKER", "CRUSH", "Heavy boxing guard-crushing blow that shatters turtling blocks."],
		"ult": ["KNOCKOUT DEMPSEY BARRAGE", "ULT", "Advancing 10-hit boxing combination ending in a Wall-Bounce crimson haymaker."],
		"evade": ["PEEK-A-BOO STEP", "EVADE", "High-tempo boxing slip step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW BODY SWEEP", "LOW", "Fast low strike to open up standing guards."],
		"feint": ["RHYTHM FEINT", "EVADE", "Quick shoulder feint to bait whiffs and punish."],
	},
	&"dev_kharl": {
		"style": "THE SPIN-MASTER  •  QTE RALLY ZONER",
		"ground": ["TOPSPIN RALLY BALL", "PROJ", "[POKE / STACK] Fast flat flaming topspin ball that builds Topspin Momentum speed stacks."],
		"forward": ["FOREHAND SMASH DASH", "QTE", "[QTE RALLY] Advancing paddle dash firing a stun-lock starter ball for Rhythm Rally Chains (time SPACE / Attack in the sweet spot!)."],
		"back": ["BACKSPIN LOB RETREAT", "LAUNCH", "[EVADE LAUNCH] 10f i-frame back-hop lobbing a high-arcing spin ball that launches rushers."],
		"air": ["AERIAL SPIKE", "AIR", "[COMBO EXTENDER] Downward angled smash bouncing off the floor with Ground-Bounce on air foes."],
		"low": ["LOW CHOP BOUNCE", "LOW", "[OTG / TRIP] Ground-skimming ping-pong slice hitting OTG and tripping standing guards."],
		"crush": ["SPIN BREAKER", "CRUSH", "Blazing heavy paddle smash that shatters enemy guard."],
		"ult": ["INFERNO CHAMPIONSHIP RALLY", "ULT", "Erupts an inferno pillar and fires 12 flaming ping-pong balls ending in a Wall-Bounce smash!"],
		"evade": ["COURT STEP", "EVADE", "Quick table-tennis footwork evade that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SLICE", "LOW", "Low knockdown slice to open up standing guards."],
		"feint": ["SPIN FEINT", "EVADE", "Deceptive paddle feint to bait whiffs and punish."],
	},
	&"dev_jenny": {
		"style": "THE SHUTTLECOCK EMPRESS  •  AERIAL ACE",
		"ground": ["SHUTTLECOCK DRIVE", "PROJ", "[ANTI-PROJ] Piercing glowing shuttlecock neutralizing opposing projectiles; scales with height."],
		"forward": ["FEATHER DASH CUT", "ARMOR", "[ARMORED CRUSH] 1-hit armored leaping dash smash with Guard-Crush shockwave on block."],
		"back": ["BACK-COURT CLEAR", "EVADE", "[EVADE TRAP] 10f i-frame back-hop leaving a floating mid-air shuttlecock trap."],
		"air": ["HIGH-ALTITUDE SMASH", "AIR", "[COMBO EXTENDER] Steep downward ace dealing up to +45% altitude damage + air Ground-Bounce."],
		"low": ["NET-DROP FLICK", "LAUNCH", "[OTG / LAUNCH] Fast crouching upward racket flick hitting OTG and launching foes skyward."],
		"crush": ["ACE BREAKER", "CRUSH", "Crisp overhead racket smash that shatters blocking guards."],
		"ult": ["SKYFALL SHUTTLE STORM", "ULT", "Leaps skyward firing 6 steep-angled homing shuttlecocks followed by a Grand Slam dive-smash court shockwave!"],
		"evade": ["FEATHER STEP", "EVADE", "Agile cyan feather-trail step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["COURT SWEEP", "LOW", "Low racket sweep to knock standing guards off balance."],
		"feint": ["DROP FEINT", "EVADE", "Graceful court feint to bait whiffs and punish."],
	},
	&"dev_hans": {
		"style": "THE IRON PHYSIQUE  •  FULL-SCREEN FLEX GRAPPLER",
		"ground": ["FRONT DOUBLE BICEPS WAVE", "FLEX", "[TARGETED FLEX] 14f golden spotlight telegraph & targeted flex wave stacking Peak Pump."],
		"forward": ["MOST MUSCULAR QUAKE", "LAUNCH", "[GUARD-CRUSH LAUNCH] Heavy targeted Most Muscular shockwave launching foes & crushing blocks."],
		"back": ["ARMORED LAT SPREAD", "ARMOR", "[ARMORED PEEL] 1-hit Super Armor lat flare releasing a Wall-Bounce radial pushback wave."],
		"air": ["SKY VACUUM POSE", "AIR", "[COMBO EXTENDER] Halts air fall & drops a targeted OTG / Ground-Bounce flex wave."],
		"low": ["QUAD STOMP", "LOW", "[OTG / LOW] Stomps and flexes quads for a low-hitting OTG golden burst at the target's feet."],
		"crush": ["IRON CRUSH", "CRUSH", "Massive golden bicep impact that shatters blocks."],
		"ult": ["MR. OLYMPIA: 5-POSE ROUTINE", "ULT", "Golden spotlight 5-pose flex sequence ending in a Guard-Crushing stage-wide Most Muscular blast!"],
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
		"forward": ["SHADOW-BLINK CROSS-UP", "EVADE", "[540px GAP-CLOSER • CROSS-UP] 12f i-frame shadow blink straight behind zoners into a crimson X-carve (-0.6s CDs on hit)!"],
		"back": ["FOG BACKSTEP", "EVADE", "[EVADE MOBILITY] 14f i-frame gothic crimson-mist vanish to escape pressure cleanly."],
		"air": ["ROOFTOP PLUNGE", "AIR", "[ENDER / OTG] Steep twin-dagger crimson dive into Hard Knockdown (hits OTG)."],
		"low": ["LOW GUTTER SLIDE", "LOW", "[ANTI-ZONER SLIDE • LAUNCHER] Blazing 10f i-frame low slide under projectiles that hits OTG & launches into air combos!"],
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
	&"wojtek": {
		"style": "22ND ARTILLERY SUPPLY BEAR  •  3-SHELL ORDNANCE GRAPPLER",
		"ground": ["100-LB HOWITZER LOB", "PROJ", "[-1 SHELL • DETONATING OTG] Lobs a spinning brass shell that explodes on impact/floor (armored during High Morale; shoulder-tackles if empty)."],
		"forward": ["URSINE MAUL RUSH", "ARMOR", "[ARMOR • WALL-BOUNCE EXTENDER] Armored grizzly sprint tearing through projectiles into twin claw arcs & Wall-Bounce!"],
		"back": ["FLAK SHELL UPPER-TOSS", "PROJ", "[-1 SHELL • ANTI-AIR LAUNCHER] Back-steps and fires a 45° exploding flak shell to snipe jump-ins (anti-air uppercut if empty)."],
		"air": ["CANNONBALL BARRAGE DROP", "AIR", "[GROUND-BOUNCE • OTG] 4f apex stall into a 1.5x meteor bear slam creating a ground-bounce crater (hits OTG)!"],
		"low": ["22ND SUPPLY RESUPPLY", "DEF", "[+2 SHELLS • +10 HP (10s CD)] Slams an ammo crate down (+2 Shells, +10 HP, 6s High Morale +12% dmg) with a close crate shockwave!"],
		"crush": ["AMMO-CRATE SMASH", "CRUSH", "[OVERHEAD • GUARD-CRUSH] Hoists a heavy Polish ammo crate overhead and smashes crouching blocks!"],
		"evade": ["ARTILLERY STEP", "EVADE", "Heavy bear sidestep that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW BEAR MAUL", "LOW", "[LOW / OTG] Low claw scoop that trips standing blockers into hard knockdown."],
		"feint": ["BEAR LUNGE FEINT", "EVADE", "Sudden charging bear feint to phase through pressure or bait whiffs."],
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
	&"dev_kei": {
		"style": "CRIMSON ECLIPSE  •  BOSS DEV HYBRID",
		"ground": ["ECLIPSE PULSE", "PROJ", "[POKE / PRESSURE] Unleashes a dark crimson energy blast controlling mid-to-full screen."],
		"forward": ["CRIMSON CLEAVE", "CRUSH", "[GUARD-CRUSH EXTENDER] Blistering advancing cleave that breaks blocks and carries to the corner."],
		"back": ["PHASE SHIFT", "EVADE", "[EVADE / REPOSITION] Invulnerable eclipse step escaping corner traps cleanly."],
		"air": ["ECLIPSE DROP", "AIR", "[GROUND-BOUNCE • OTG] Diving crimson slam triggering high aerial combo extensions."],
		"low": ["ABYSSAL SWEEP", "LOW", "[LAUNCHER • OTG] Low sweeping surge that hits OTG and pops blockers skyward."],
		"crush": ["CRIMSON BREAKER", "CRUSH", "[GUARD-CRUSH EXTENDER] Heavy overhead strike shattering stubborn guards."],
		"ult": ["KING CRIMSON", "ULT", "Awakens the Crimson Eclipse Monster Form (+50% dmg) and unleashes a cataclysmic full-screen barrage!"],
		"evade": ["ECLIPSE STEP", "EVADE", "Instantaneous evasive step that doubles as a Wall-Kick Vault when cornered."],
		"sweep": ["LOW SWEEP", "LOW", "[LOW / OTG] Crisp low sweep for relentless knockdown setups."],
		"feint": ["SHADOW STEP", "EVADE", "Dark crimson phase-step through pressure to bait whiffs."],
	},
}

# Strict Gunarok Palette (Gold / Crimson / Bone-Silver — ZERO random rainbow/blue!)
const BADGE_COLORS := {
	"ULT": Color(1.0, 0.86, 0.36),
	"QTE": Color(0.95, 0.70, 0.18),
	"LAUNCH": Color(0.95, 0.70, 0.18),
	"FLEX": Color(1.0, 0.86, 0.36),
	"ARMOR": Color(0.95, 0.70, 0.18),
	"CRUSH": Color(0.94, 0.28, 0.22),
	"LOW": Color(0.86, 0.84, 0.80),
	"AIR": Color(0.86, 0.84, 0.80),
	"EVADE": Color(0.82, 0.84, 0.88),
	"PROJ": Color(0.95, 0.70, 0.18),
	"MID": Color(0.86, 0.84, 0.80),
	"HIGH": Color(0.86, 0.84, 0.80),
	"THROW": Color(0.94, 0.28, 0.22),
	"DEF": Color(0.82, 0.84, 0.88),
}

const BADGE_ICONS := {
	"ULT": "★",
	"QTE": "✦",
	"LAUNCH": "▲",
	"FLEX": "★",
	"ARMOR": "◆",
	"CRUSH": "■",
	"LOW": "▼",
	"AIR": "▲",
	"EVADE": "»",
	"PROJ": "✦",
	"MID": "◆",
	"HIGH": "●",
	"THROW": "◈",
	"DEF": "◉",
}

var _in_movelist := false
var _controls_open := false
var _controls_menu: ControlsMenu = null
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
var _mu_strip: HBoxContainer
var _p1_face: TextureRect
var _p2_face: TextureRect
var _matchup_lbl: Label
var _stage_lbl: Label

# SFxT Command List UI
var _tab_blades: Array[FighterTabBlade] = []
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
	# Slick Tekken 8 / SF6 Left-Anchored Editorial Pause Screen (leaves the paused fight visible on the right!)
	_main_view = Control.new()
	_main_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(_main_view)

	var frame := PauseCenterFrame.new()
	frame.name = "PauseCenterFrame"
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_view.add_child(frame)

	# Quiet top kicker & stage/mode subtitle
	var kicker := Label.new()
	kicker.offset_left = 84.0; kicker.offset_right = 520.0
	kicker.offset_top = 68.0; kicker.offset_bottom = 88.0
	kicker.text = "MATCH PAUSED"
	SfxtUi.style_label(kicker, SfxtUi.font_header(), 12, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	_main_view.add_child(kicker)

	_stage_lbl = Label.new()
	_stage_lbl.offset_left = 84.0; _stage_lbl.offset_right = 560.0
	_stage_lbl.offset_top = 86.0; _stage_lbl.offset_bottom = 108.0
	_stage_lbl.clip_text = true
	_stage_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	SfxtUi.style_label(_stage_lbl, SfxtUi.font_meta(), 13, Color(0.78, 0.78, 0.80), 2, Vector2i(1, 1))
	_main_view.add_child(_stage_lbl)

	# Sharp Left-Aligned PAUSE Headline
	var title := Label.new()
	title.offset_left = 80.0; title.offset_right = 520.0
	title.offset_top = 108.0; title.offset_bottom = 176.0
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.text = "PAUSE"
	SfxtUi.style_label(title, SfxtUi.font_display(), 62, Color.WHITE, 5, Vector2i(3, 4))
	HudElements.apply_metallic_sheen(title, SfxtUi.CHROME_HI, SfxtUi.BONE, SfxtUi.CHROME_MID, 1.4, 0.45, 0.0, 60.0, 4.0)
	_main_view.add_child(title)

	# Sleek Machined Matchup Portrait Strip right beneath header rule:
	# [Portrait] [Champion Name]  VS  [Champion Name] [Portrait] (and 3-portrait clusters in 3v3!)
	_mu_strip = HBoxContainer.new()
	_mu_strip.offset_left = 84.0; _mu_strip.offset_right = 1140.0
	_mu_strip.offset_top = 192.0; _mu_strip.offset_bottom = 256.0
	_mu_strip.alignment = BoxContainer.ALIGNMENT_BEGIN
	_mu_strip.add_theme_constant_override("separation", 12)
	_main_view.add_child(_mu_strip)

	# Keep hidden references for clean compatibility
	_matchup_lbl = Label.new()
	_matchup_lbl.visible = false
	_main_view.add_child(_matchup_lbl)

	# 5 Slick Rail Commands (unified with Main Menu Tekken 8 / SF6 rail design!)
	var items := [
		["RESUME FIGHT", SfxtUi.GOLD],
		["COMMAND LIST", SfxtUi.GOLD],
		["CONTROLS", SfxtUi.GOLD],
		["RESTART MATCH", SfxtUi.GOLD],
		["MAIN MENU", SfxtUi.CRIMSON],
	]
	var y := 268.0
	for i in items.size():
		var item: Array = items[i]
		var blade := PauseBlade.new(String(item[0]), item[1] as Color)
		blade.offset_left = 84.0
		blade.offset_right = 474.0
		blade.offset_top = y
		blade.offset_bottom = y + 48.0
		blade.gui_input.connect(_on_blade_gui_input.bind(i))
		blade.mouse_entered.connect(_set_main_cursor.bind(i, true))
		_main_view.add_child(blade)
		_main_blades.append(blade)
		y += 56.0

	var hint := Label.new()
	hint.offset_left = 84.0; hint.offset_right = 820.0
	hint.offset_top = 672.0; hint.offset_bottom = 698.0
	hint.text = "[↑↓] SELECT   •   [ENTER / A] CONFIRM   •   [ESC / B] RESUME"
	SfxtUi.style_label(hint, SfxtUi.font_meta(), 13, Color(0.80, 0.80, 0.82), 2, Vector2i(1, 1))
	_main_view.add_child(hint)


func _build_command_list_view() -> void:
	# Clean, Spacious Console Tekken 8 / SF6 Command List (zero nested boxes, zero micro-text!)
	_movelist_view = Control.new()
	_movelist_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_movelist_view.visible = false
	root.add_child(_movelist_view)

	var bg := Control.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(func():
		var w := maxf(bg.size.x, 1280.0)
		var h := maxf(bg.size.y, 720.0)
		bg.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.030, 0.032, 0.044, 0.98))
		# Clean header horizontal divider (y=86)
		bg.draw_line(Vector2(48.0, 86.0), Vector2(w - 48.0, 86.0), Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.36), 1.2)
		# Sleek dark portrait studio card on left dossier (x=48..324, y=104..294)
		bg.draw_rect(Rect2(48.0, 104.0, 276.0, 190.0), Color(0.050, 0.052, 0.066, 0.96))
		bg.draw_rect(Rect2(48.0, 104.0, 276.0, 190.0), Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.20), false, 1.0)
		bg.draw_rect(Rect2(48.0, 291.0, 276.0, 3.0), SfxtUi.GOLD)
		# Subtle vertical divider between Fighter Dossier & Move List (x=348)
		bg.draw_line(Vector2(348.0, 104.0), Vector2(348.0, h - 54.0), Color(1.0, 1.0, 1.0, 0.10), 1.0)
		# Clean bottom move detail bar (x=368..w-48, y=574..664)
		bg.draw_rect(Rect2(368.0, 574.0, w - 416.0, 90.0), Color(0.048, 0.050, 0.064, 0.94))
		bg.draw_rect(Rect2(368.0, 574.0, 3.0, 90.0), SfxtUi.GOLD)
		bg.draw_line(Vector2(368.0, 574.0), Vector2(w - 48.0, 574.0), Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.18), 1.0)
		# Clean matte footer bar
		bg.draw_rect(Rect2(0.0, h - 42.0, w, 42.0), SfxtUi.INK)
		bg.draw_line(Vector2(0.0, h - 42.0), Vector2(w, h - 42.0), Color(1.0, 1.0, 1.0, 0.12), 1.0)
	)
	_movelist_view.add_child(bg)

	# --- TOP BAR: BACK BUTTON + COMMAND LIST + FIGHTER TABS ---
	var cl_back := Button.new()
	cl_back.offset_left = 48.0; cl_back.offset_right = 152.0
	cl_back.offset_top = 28.0; cl_back.offset_bottom = 68.0
	cl_back.text = "‹  BACK"
	cl_back.focus_mode = Control.FOCUS_NONE
	var b_norm := StyleBoxFlat.new()
	b_norm.bg_color = Color(0.07, 0.074, 0.092, 0.94)
	b_norm.set_border_width_all(1)
	b_norm.border_color = Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.36)
	var b_hov := StyleBoxFlat.new()
	b_hov.bg_color = Color(0.13, 0.12, 0.10, 0.98)
	b_hov.set_border_width_all(1)
	b_hov.border_color = SfxtUi.GOLD_HI
	cl_back.add_theme_stylebox_override("normal", b_norm)
	cl_back.add_theme_stylebox_override("hover", b_hov)
	cl_back.add_theme_stylebox_override("pressed", b_hov)
	cl_back.add_theme_font_override("font", SfxtUi.font_header())
	cl_back.add_theme_font_size_override("font_size", 14)
	cl_back.add_theme_color_override("font_color", SfxtUi.BONE)
	cl_back.add_theme_color_override("font_hover_color", SfxtUi.GOLD_HI)
	cl_back.pressed.connect(_close_command_list)
	_movelist_view.add_child(cl_back)

	var cl_title := Label.new()
	cl_title.offset_left = 172.0; cl_title.offset_right = 620.0
	cl_title.offset_top = 22.0; cl_title.offset_bottom = 76.0
	cl_title.text = "COMMAND LIST"
	SfxtUi.style_label(cl_title, SfxtUi.font_display(), 40, SfxtUi.BONE, 4, Vector2i(2, 3))
	_movelist_view.add_child(cl_title)

	for t in 2:
		var tb := FighterTabBlade.new(SfxtUi.GOLD if t == 0 else SfxtUi.CRIMSON)
		tb.offset_left = 748.0 + float(t) * 246.0
		tb.offset_right = tb.offset_left + 236.0
		tb.offset_top = 28.0; tb.offset_bottom = 70.0
		tb.clicked.connect(func():
			if t != _active_tab and t < _fighters.size():
				_active_tab = t
				AudioManager.play_sfx(&"ui_move")
				_populate_command_list()
		)
		_movelist_view.add_child(tb)
		_tab_blades.append(tb)

	# --- LEFT OPEN FIGHTER DOSSIER (x=48..324) ---
	var port_clip := Control.new()
	port_clip.offset_left = 50.0; port_clip.offset_right = 322.0
	port_clip.offset_top = 106.0; port_clip.offset_bottom = 291.0
	port_clip.clip_contents = true
	port_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_movelist_view.add_child(port_clip)

	_cl_portrait = TextureRect.new()
	_cl_portrait.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cl_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cl_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cl_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	port_clip.add_child(_cl_portrait)

	_cl_champ_name = Label.new()
	_cl_champ_name.offset_left = 48.0; _cl_champ_name.offset_right = 324.0
	_cl_champ_name.offset_top = 306.0; _cl_champ_name.offset_bottom = 350.0
	SfxtUi.style_label(_cl_champ_name, SfxtUi.font_display(), 32, SfxtUi.BONE, 4, Vector2i(2, 3))
	_movelist_view.add_child(_cl_champ_name)

	_cl_champ_style = Label.new()
	_cl_champ_style.offset_left = 48.0; _cl_champ_style.offset_right = 324.0
	_cl_champ_style.offset_top = 354.0; _cl_champ_style.offset_bottom = 400.0
	_cl_champ_style.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SfxtUi.style_label(_cl_champ_style, SfxtUi.font_header(), 12, SfxtUi.BONE_DIM, 2, Vector2i(1, 1))
	_movelist_view.add_child(_cl_champ_style)

	# Clean open Signature Passive section
	var pass_rule := ColorRect.new()
	pass_rule.offset_left = 48.0; pass_rule.offset_right = 112.0
	pass_rule.offset_top = 414.0; pass_rule.offset_bottom = 417.0
	pass_rule.color = SfxtUi.GOLD
	pass_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_movelist_view.add_child(pass_rule)

	_cl_passive_name = Label.new()
	_cl_passive_name.offset_left = 48.0; _cl_passive_name.offset_right = 324.0
	_cl_passive_name.offset_top = 428.0; _cl_passive_name.offset_bottom = 454.0
	_cl_passive_name.clip_text = true
	SfxtUi.style_label(_cl_passive_name, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	_movelist_view.add_child(_cl_passive_name)

	_cl_passive_desc = Label.new()
	_cl_passive_desc.offset_left = 48.0; _cl_passive_desc.offset_right = 324.0
	_cl_passive_desc.offset_top = 458.0; _cl_passive_desc.offset_bottom = 660.0
	_cl_passive_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SfxtUi.style_label(_cl_passive_desc, SfxtUi.font_meta(), 13, Color(0.86, 0.85, 0.82), 2, Vector2i(1, 1))
	_movelist_view.add_child(_cl_passive_desc)

	# --- RIGHT SPACIOUS MOVE LIST (x=368..1232, strictly aligned 3 columns, uncluttered!) ---
	var hdr_bar := Control.new()
	hdr_bar.offset_left = 368.0; hdr_bar.offset_right = 1232.0
	hdr_bar.offset_top = 98.0; hdr_bar.offset_bottom = 126.0
	hdr_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr_bar.draw.connect(func():
		hdr_bar.draw_line(Vector2(0.0, hdr_bar.size.y - 1.0), Vector2(hdr_bar.size.x, hdr_bar.size.y - 1.0), Color(1.0, 1.0, 1.0, 0.14), 1.0)
	)
	_movelist_view.add_child(hdr_bar)

	_add_col_header(hdr_bar, "MOVE", 18.0, 356.0)
	_add_col_header(hdr_bar, "COMMAND", 374.0, 696.0)
	_add_col_header(hdr_bar, "TYPE", 726.0, 836.0, HORIZONTAL_ALIGNMENT_CENTER)

	_cl_scroll = ScrollContainer.new()
	_cl_scroll.offset_left = 368.0; _cl_scroll.offset_right = 1232.0
	_cl_scroll.offset_top = 130.0; _cl_scroll.offset_bottom = 562.0
	_cl_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cl_scroll.focus_mode = Control.FOCUS_NONE
	_movelist_view.add_child(_cl_scroll)

	_cl_rows_box = VBoxContainer.new()
	_cl_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cl_rows_box.add_theme_constant_override("separation", 3)
	_cl_scroll.add_child(_cl_rows_box)

	# Clean framed bottom move detail area (x=384..1218, y=582..658)
	_cl_detail_title = Label.new()
	_cl_detail_title.offset_left = 384.0; _cl_detail_title.offset_right = 1218.0
	_cl_detail_title.offset_top = 582.0; _cl_detail_title.offset_bottom = 608.0
	_cl_detail_title.clip_text = true
	SfxtUi.style_label(_cl_detail_title, SfxtUi.font_display(), 21, SfxtUi.GOLD_HI, 3, Vector2i(1, 2))
	_movelist_view.add_child(_cl_detail_title)

	_cl_detail_desc = Label.new()
	_cl_detail_desc.offset_left = 384.0; _cl_detail_desc.offset_right = 1218.0
	_cl_detail_desc.offset_top = 610.0; _cl_detail_desc.offset_bottom = 660.0
	_cl_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	SfxtUi.style_label(_cl_detail_desc, SfxtUi.font_meta(), 14, SfxtUi.BONE, 2, Vector2i(1, 1))
	_movelist_view.add_child(_cl_detail_desc)

	_cl_key_hint = Label.new()
	_cl_key_hint.offset_left = 48.0; _cl_key_hint.offset_right = 1232.0
	_cl_key_hint.offset_top = 686.0; _cl_key_hint.offset_bottom = 714.0
	_cl_key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cl_key_hint.text = "[↑↓] BROWSE MOVES   •   [←→] SWITCH FIGHTER   •   [ESC / B] BACK"
	SfxtUi.style_label(_cl_key_hint, SfxtUi.font_meta(), 13, Color(0.84, 0.82, 0.78), 2, Vector2i(1, 1))
	_movelist_view.add_child(_cl_key_hint)


func _add_col_header(parent: Control, text: String, x1: float, x2: float, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var lbl := Label.new()
	lbl.offset_left = x1
	lbl.offset_right = x2
	lbl.offset_top = 0.0
	lbl.offset_bottom = 28.0
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = text
	SfxtUi.style_label(lbl, SfxtUi.font_header(), 13, SfxtUi.GOLD_HI, 2, Vector2i(1, 1))
	parent.add_child(lbl)


func _make_portrait_box(accent_col: Color, w_px: float = 54.0, h_px: float = 60.0, flip_x: bool = false, warrior: WarriorData = null) -> Control:
	## Authentic AAA machined dark-metal recessed portrait card (solid ink casing, recessed inner shadow,
	## face-focused crop, crisp top catchlight, and weighted bottom Gold/Crimson trim — ZERO AI wireframe!)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(w_px, h_px)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var casing := Control.new()
	casing.set_anchors_preset(Control.PRESET_FULL_RECT)
	casing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	casing.draw.connect(func():
		var w := casing.size.x
		var h := casing.size.y
		casing.draw_rect(Rect2(2.0, 3.0, w, h), Color(0.0, 0.0, 0.0, 0.62))
		casing.draw_rect(Rect2(0.0, 0.0, w, h), SfxtUi.INK)
		casing.draw_rect(Rect2(2.0, 2.0, w - 4.0, h - 4.0), Color(0.085, 0.088, 0.104, 1.0))
	)
	holder.add_child(casing)

	var clip := Control.new()
	clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	clip.offset_left = 2.0; clip.offset_top = 2.0; clip.offset_right = -2.0; clip.offset_bottom = -4.0
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(clip)

	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.offset_top = -3.0
	tr.offset_bottom = 16.0
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.flip_h = flip_x
	tr.texture = _portrait_tex_for(warrior)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(tr)

	var trim := Control.new()
	trim.set_anchors_preset(Control.PRESET_FULL_RECT)
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trim.draw.connect(func():
		var w := trim.size.x
		var h := trim.size.y
		# Recessed inner shadow along top & left/right
		trim.draw_rect(Rect2(2.0, 2.0, w - 4.0, 3.0), Color(0.0, 0.0, 0.0, 0.42))
		trim.draw_rect(Rect2(2.0, 2.0, 2.0, h - 6.0), Color(0.0, 0.0, 0.0, 0.28))
		trim.draw_rect(Rect2(w - 4.0, 2.0, 2.0, h - 6.0), Color(0.0, 0.0, 0.0, 0.28))
		# Quiet steel bezel + crisp top catchlight + weighted 3px bottom faction trim
		trim.draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.30), false, 1.0)
		trim.draw_line(Vector2(2.0, 1.5), Vector2(w - 2.0, 1.5), Color(1.0, 1.0, 1.0, 0.26), 1.0)
		trim.draw_rect(Rect2(0.0, h - 3.5, w, 3.5), accent_col)
	)
	holder.add_child(trim)
	return holder


func _make_matchup_name_label(warrior: WarriorData, accent_col: Color, align_h: HorizontalAlignment, h_px: float = 60.0, font_px: int = 16) -> Label:
	var lbl := Label.new()
	lbl.custom_minimum_size = Vector2(0.0, h_px)
	lbl.horizontal_alignment = align_h
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = warrior.display_name.to_upper() if warrior != null else "FIGHTER"
	SfxtUi.style_label(lbl, SfxtUi.font_header(), font_px, SfxtUi.BONE.lerp(accent_col, 0.24), 3, Vector2i(1, 2))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _rebuild_pause_matchup_strip(p1: WarriorData, opp: WarriorData) -> void:
	if _mu_strip == null:
		return
	for ch in _mu_strip.get_children():
		ch.queue_free()

	var is_tag := GameState.is_tag_team() and GameState.team_picks.size() >= 2 and not (GameState.team_picks[0] as Array).is_empty() and not (GameState.team_picks[1] as Array).is_empty()
	_mu_strip.add_theme_constant_override("separation", 8 if is_tag else 12)

	if is_tag:
		var t1: Array = GameState.team_picks[0]
		var t2: Array = GameState.team_picks[1]
		for k in mini(t1.size(), 3):
			_mu_strip.add_child(_make_portrait_box(SfxtUi.GOLD, 44.0, 52.0, false, t1[k] as WarriorData))
		var p1_lead: WarriorData = p1 if p1 != null else (t1[0] as WarriorData)
		var p2_lead: WarriorData = opp if opp != null else (t2[0] as WarriorData)
		_mu_strip.add_child(_make_matchup_name_label(p1_lead, SfxtUi.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, 52.0, 14))
		var vs_l := Label.new()
		vs_l.custom_minimum_size = Vector2(36.0, 52.0)
		vs_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vs_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		vs_l.text = "VS"
		SfxtUi.style_label(vs_l, SfxtUi.font_display(), 24, Color.WHITE, 4, Vector2i(2, 2))
		HudElements.apply_metallic_sheen(vs_l, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.4, 0.55, 0.0, 24.0, 12.0)
		_mu_strip.add_child(vs_l)
		_mu_strip.add_child(_make_matchup_name_label(p2_lead, SfxtUi.CRIMSON_HI, HORIZONTAL_ALIGNMENT_RIGHT, 52.0, 14))
		for k in mini(t2.size(), 3):
			_mu_strip.add_child(_make_portrait_box(SfxtUi.CRIMSON, 44.0, 52.0, true, t2[k] as WarriorData))
	else:
		_mu_strip.add_child(_make_portrait_box(SfxtUi.GOLD, 56.0, 60.0, false, p1))
		_mu_strip.add_child(_make_matchup_name_label(p1, SfxtUi.GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT, 60.0, 16))
		var vs_l := Label.new()
		vs_l.custom_minimum_size = Vector2(40.0, 60.0)
		vs_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vs_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		vs_l.text = "VS"
		SfxtUi.style_label(vs_l, SfxtUi.font_display(), 26, Color.WHITE, 4, Vector2i(2, 2))
		HudElements.apply_metallic_sheen(vs_l, SfxtUi.CHROME_HI, SfxtUi.GOLD_HI, SfxtUi.GOLD_DEEP, 1.4, 0.55, 0.0, 26.0, 14.0)
		_mu_strip.add_child(vs_l)
		_mu_strip.add_child(_make_matchup_name_label(opp, SfxtUi.CRIMSON_HI, HORIZONTAL_ALIGNMENT_RIGHT, 60.0, 16))
		_mu_strip.add_child(_make_portrait_box(SfxtUi.CRIMSON, 56.0, 60.0, true, opp))


func _portrait_tex_for(w: WarriorData) -> Texture2D:
	if w == null:
		return null
	if w.cutin_texture != null:
		return w.cutin_texture
	if w.sprite_frames != null and w.sprite_frames.has_animation(&"idle"):
		return w.sprite_frames.get_frame_texture(&"idle", 0)
	return null


## Connected to Main.pause_pressed (GDD 8.5).
func open() -> void:
	_fighters.clear()
	var p1: WarriorData = GameState.picks[0]
	var opp: WarriorData = GameState.current_opponent()
	# In 3v3 Tag Team, read the LIVE active fighters on screen instead of starting leads!
	var match_node := get_tree().root.find_child("Match", true, false)
	if match_node != null:
		var f1 := match_node.get("fighter1") as Fighter
		var f2 := match_node.get("fighter2") as Fighter
		if f1 != null and f1.data != null:
			p1 = f1.data
		if f2 != null and f2.data != null:
			opp = f2.data
	if p1 != null:
		_fighters.append(p1)
	if opp != null:
		_fighters.append(opp)

	_rebuild_pause_matchup_strip(p1, opp)
	_stage_lbl.text = GameState.match_label()
	if _main_blades.size() >= 4:
		_main_blades[3].set_title("LEAVE TO LOBBY" if GameState.is_online() else "RESTART MATCH")

	_in_movelist = false
	_main_cursor = 0
	_active_tab = 0
	_main_view.visible = true
	_movelist_view.visible = false
	set_tournament_resume_status("")
	_refresh_training_blade()
	_set_main_cursor(0, false)

	visible = true
	var pcf := _main_view.get_node_or_null("PauseCenterFrame") as PauseCenterFrame
	if pcf != null:
		pcf.trigger_open()
	_main_view.modulate.a = 0.0
	_main_view.position = Vector2(-24.0, 0.0)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_main_view, "modulate:a", 1.0, 0.16)
	tw.parallel().tween_property(_main_view, "position:x", 0.0, 0.20).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	AudioManager.play_sfx(&"ui_confirm")


func close() -> void:
	_in_movelist = false
	if _controls_menu != null and is_instance_valid(_controls_menu):
		_controls_menu.queue_free()
	_controls_menu = null
	_controls_open = false
	if _main_view != null:
		_main_view.visible = true
	if _movelist_view != null:
		_movelist_view.visible = false
	set_tournament_resume_status("")
	visible = false


func set_tournament_resume_status(txt: String) -> void:
	var lbl := _main_view.get_node_or_null("TournamentResumeStatus") as Label
	if lbl == null:
		lbl = Label.new()
		lbl.name = "TournamentResumeStatus"
		lbl.offset_left = 220.0; lbl.offset_right = 1060.0
		lbl.offset_top = 602.0; lbl.offset_bottom = 634.0
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		SfxtUi.style_label(lbl, SfxtUi.font_header(), 14, SfxtUi.GOLD_HI, 4, Vector2i(2, 2))
		_main_view.add_child(lbl)
	lbl.text = txt
	lbl.visible = not txt.is_empty()


func _open_controls_menu() -> void:
	if _controls_open:
		return
	_controls_open = true
	AudioManager.play_sfx(&"ui_confirm")
	_main_view.visible = false
	var cm := ControlsMenu.new()
	_controls_menu = cm
	root.add_child(cm)
	cm.closed.connect(func():
		_controls_menu = null
		_controls_open = false
		_main_view.visible = true
	)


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
	# Update top fighter switcher blades
	for t in 2:
		var has_f := t < _fighters.size()
		_tab_blades[t].visible = has_f
		if has_f:
			var prefix := "P1" if t == 0 else ("CPU" if GameState.is_cpu_opponent() else "P2")
			_tab_blades[t].set_tab("[%s] %s" % [prefix, _fighters[t].display_name.to_upper()], t == _active_tab)

	if _fighters.is_empty():
		return
	var w: WarriorData = _fighters[clampi(_active_tab, 0, _fighters.size() - 1)]
	var use_p2_keys := (_active_tab == 1 and not GameState.is_cpu_opponent() and not GameState.is_online())
	if GameState.is_tournament() and GameState.tournament_swap_controls and not GameState.is_online():
		use_p2_keys = not use_p2_keys
	var kit: Dictionary = CHAMPION_MOVES.get(w.id, CHAMPION_MOVES[&"leonidas"])
	var passive: Dictionary = Balance.CHAMPION_PASSIVES.get(w.id, {"name": "WARRIOR SPIRIT", "desc": "Balanced arena combatant."})

	_cl_portrait.texture = w.cutin_texture
	SfxtUi.fit_text(_cl_champ_name, w.display_name.to_upper(), 274.0, 32, 18)
	_cl_champ_style.text = "%s  •  %s" % [w.homeland.to_upper(), String(kit["style"])]
	_cl_passive_name.text = "PASSIVE:  %s" % String(passive["name"]).to_upper()
	_cl_passive_desc.text = String(passive["desc"])

	# Dynamic button symbols pulled from user's live remapped GameState bindings
	var p_num := 2 if use_p2_keys else 1
	var k_l := GameState.get_action_key_label(p_num, &"light")
	var k_h := GameState.get_action_key_label(p_num, &"heavy")
	var k_s := GameState.get_action_key_label(p_num, &"seize")
	var k_u := GameState.get_action_key_label(p_num, &"ultimate")

	# Helper to append live speed-scaled Frame Data directly onto move descriptions!
	var ts := w.timing_scale()
	var fd_tag := func(atk_key: StringName) -> String:
		if not Balance.ATTACKS.has(atk_key):
			return ""
		var ai: Dictionary = Balance.ATTACKS[atk_key]
		var s_f := Balance.scale_frames(int(ai["startup"]), ts)
		var a_f := Balance.scale_frames(int(ai["active"]), ts)
		var r_f := Balance.scale_frames(int(ai["recovery"]), ts)
		var dmg := roundi(float(ai["base_damage"]) * (1.0 if bool(ai.get("flat_damage", false)) else w.damage_multiplier()))
		var cd_str := ""
		if Balance.SKILL_COOLDOWNS.has(atk_key):
			cd_str = "  |  CD %.1fs" % (float(Balance.SKILL_COOLDOWNS[atk_key]) / float(Balance.TICK_RATE))
		return "\n[Frame Data]  Startup %df  •  Active %df  •  Recovery %df  •  Base Dmg ~%d%s" % [s_f, a_f, r_f, dmg, cd_str]

	_move_entries.clear()
	_move_entries.append({"section": "ULTIMATE ART"})
	var ult_desc := "100%% Super Meter. Unleashes %s's signature cinematic Ultimate Art! Trigger simultaneously against an enemy Ultimate for an ULTIMATE CLASH!" % w.display_name
	if kit.has("ult"):
		ult_desc = String((kit["ult"] as Array)[2])
	_move_entries.append({
		"name": w.special_name.to_upper(),
		"keys": [k_u],
		"badge": "ULT",
		"desc": ult_desc + fd_tag.call(&"ultimate"),
	})

	_move_entries.append({"section": "SIGNATURE SKILLS  (5 DIRECTIONAL ARTS)"})
	var skill_defs := [
		["ground", [k_l, k_h], &"skill_ground"],
		["forward", ["→", k_l, k_h], &"skill_forward"],
		["back", ["←", k_l, k_h], &"skill_back"],
		["air", ["AIR", k_l, k_h], &"skill_air"],
		["low", ["↓", k_l, k_h], &"skill_low"],
	]
	for sd: Array in skill_defs:
		var info: Array = kit[sd[0]]
		_move_entries.append({
			"name": String(info[0]),
			"keys": sd[1],
			"badge": String(info[1]),
			"desc": String(info[2]) + fd_tag.call(sd[2]),
		})

	var g_info: Array = Balance.CHAMPION_GRABS.get(w.id, ["SIGNATURE GRAB", "Unblockable close-range command grab."])
	_move_entries.append({"section": "COMMAND GRABS  (5 DIRECTIONAL GRAPPLES • UNBLOCKABLE)"})
	_move_entries.append({
		"name": String(g_info[0]),
		"keys": [k_l, k_s],
		"badge": "THROW",
		"desc": String(g_info[1]) + fd_tag.call(&"grab_ground"),
	})
	var gf_info: Dictionary = GrappleCatalog.get_grab(w.id, &"grab_forward")
	var gb_info: Dictionary = GrappleCatalog.get_grab(w.id, &"grab_back")
	var gl_info: Dictionary = GrappleCatalog.get_grab(w.id, &"grab_low")
	var ga_info: Dictionary = GrappleCatalog.get_grab(w.id, &"grab_air")
	_move_entries.append({
		"name": String(gf_info.get("name", "ADVANCING RUSH GRAB")),
		"keys": ["→", k_l, k_s],
		"badge": "ARMOR" if w.id in Balance.TRUE_GRAPPLERS else "THROW",
		"desc": String(gf_info.get("desc", "Lunging command grab to catch blockers from mid-close range (Super Armor for True Grapplers).")) + fd_tag.call(&"grab_forward"),
	})
	_move_entries.append({
		"name": String(gb_info.get("name", "CORNER SIDE-SWITCH THROW")),
		"keys": ["←", k_l, k_s],
		"badge": "THROW",
		"desc": String(gb_info.get("desc", "Unblockable reversal throw that flips the opponent behind you to escape corner traps.")) + fd_tag.call(&"grab_back"),
	})
	_move_entries.append({
		"name": String(gl_info.get("name", "GROUND-BOUNCE SLAM")),
		"keys": ["↓", k_l, k_s],
		"badge": "LAUNCH",
		"desc": String(gl_info.get("desc", "Catches crouching blockers and slams them into a high ground-bounce for combo follow-ups.")) + fd_tag.call(&"grab_low"),
	})
	_move_entries.append({
		"name": String(ga_info.get("name", "SKY-SNATCH AIR THROW")),
		"keys": ["AIR", k_l, k_s],
		"badge": "AIR",
		"desc": String(ga_info.get("desc", "Snatches airborne opponents out of the sky to punish jump-ins and air-combo spammers.")) + fd_tag.call(&"grab_air"),
	})
	_move_entries.append({
		"name": "COMBO BURST / GUARD REVERSAL",
		"keys": [k_l, k_h, k_s],
		"badge": "DEF",
		"desc": "Costs 50% Super Meter (10s CD) while in 3+ hitstun or close blockstun. Blows the attacker away! (Tap Jump or Back after 4+ air hits to Air-Tech free.)",
	})

	_move_entries.append({"section": "UNIQUE NORMALS & LAUNCHERS"})
	var c_info: Array = kit["crush"]
	var e_info: Array = kit.get("evade", ["EVADE STEP", "EVADE", "Quick evasive step."])
	var sw_info: Array = kit.get("sweep", ["LOW SWEEP", "LOW", "Low knockdown sweep."])
	_move_entries.append({"name": String(c_info[0]) + " (OVERHEAD)", "keys": ["→", k_s], "badge": String(c_info[1]), "desc": String(c_info[2]) + " Hits OVERHEAD against crouch-blockers and deals massive Guard Gauge damage!" + fd_tag.call(&"forward_seize")})
	_move_entries.append({"name": "SKY LAUNCHER", "keys": [k_h, k_s], "badge": "AIR", "desc": "High anime launcher — tap JUMP immediately on hit to Air-Chase into a full aerial juggle!" + fd_tag.call(&"power_launcher")})
	_move_entries.append({"name": String(sw_info[0]), "keys": ["↓", k_s], "badge": String(sw_info[1]), "desc": String(sw_info[2]) + fd_tag.call(&"crouch_seize")})
	_move_entries.append({"name": String(e_info[0]) + " / WALL VAULT", "keys": ["←", k_s], "badge": String(e_info[1]), "desc": String(e_info[2]) + fd_tag.call(&"back_seize")})

	_move_entries.append({"section": "CORE COMBAT & DEFENSE"})
	_move_entries.append({"name": "LIGHT STRIKE / 3-HIT CHAIN", "keys": [k_l], "badge": "MID", "desc": "Fast startup poke that chains into Light 2/3, Heavy, Directional Skills, or Launchers." + fd_tag.call(&"light")})
	_move_entries.append({"name": "HEAVY STRIKE / 3-HIT CHAIN", "keys": [k_h], "badge": "MID", "desc": "High-impact weapon strike; hold Forward, Back (Anti-Air), or Crouch for directional variants." + fd_tag.call(&"heavy")})
	_move_entries.append({"name": "SEIZE THROW / TECH", "keys": [k_s], "badge": "THROW", "desc": "Fast techable hard-knockdown throw. Press simultaneously when grabbed to TECH!" + fd_tag.call(&"seize")})
	_move_entries.append({"name": "GUARD GAUGE / JUST-GUARD PARRY", "keys": ["←"], "badge": "DEF", "desc": "Hold Back (or Down-Back for lows) to guard. Watch your cyan Guard Gauge — emptying it triggers Guard Crush! Tap Back right before impact (7f window) to Just-Guard Parry melee & projectiles!"})
	_move_entries.append({"name": "RUSH CANCEL / DASH", "keys": ["→", "→"], "badge": "EVADE", "desc": "Double-tap to Dash (forward dash grazes projectiles!). Double-tap Forward on hit (20% Meter) for a Drive-Rush combo extension!"})
	if GameState.is_tag_team():
		var k_tag := GameState.get_action_key_label(p_num, &"tag")
		_move_entries.append({"name": "TAG SWITCH / ACTIVE TAG-CANCEL", "keys": [k_tag], "badge": "EVADE", "desc": "Swaps in your next teammate while benched teammates regenerate grey health & cool down skills. Press on HIT (25% Meter) for an Active Tag-Cancel combo extension!"})

	# Rebuild UI rows cleanly
	for child in _cl_rows_box.get_children():
		child.queue_free()
	_cl_row_nodes.clear()

	var move_num := 0
	for entry in _move_entries:
		if entry.has("section"):
			var sec_bar := SectionBanner.new(String(entry["section"]))
			_cl_rows_box.add_child(sec_bar)
		else:
			move_num += 1
			var row_idx := _cl_row_nodes.size()
			var row := MoveRow.new(move_num, entry, BADGE_COLORS.get(String(entry["badge"]), SfxtUi.CHROME_MID))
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
	_cl_detail_title.text = "%s   •   %s" % [String(cur.data["name"]), String(cur.data["badge"])]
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
	if _main_blades.size() < 4:
		return
	var b := _main_blades[3]
	if GameState.is_training():
		var names := ["STAND", "BLOCK ALL", "BLOCK 2ND", "AUTO JUMP", "AUTO TECH", "CPU FIGHT"]
		var d_name: String = names[clampi(GameState.training_dummy_mode, 0, names.size() - 1)]
		b.set_title("DUMMY: %s" % d_name)
	elif GameState.is_online():
		b.set_title("LEAVE TO LOBBY")
	else:
		b.set_title("RESTART MATCH")


func _activate_main_item(idx: int) -> void:
	match idx:
		0:
			_on_resume_pressed()
		1:
			_open_command_list()
		2:
			_open_controls_menu()
		3:
			if GameState.is_training():
				GameState.training_dummy_mode = (GameState.training_dummy_mode + 1) % 6
				AudioManager.play_sfx(&"ui_confirm")
				_refresh_training_blade()
				var hud_node := get_tree().root.find_child("HUD", true, false)
				if hud_node != null and hud_node.has_method(&"refresh_training_banner"):
					hud_node.call(&"refresh_training_banner")
			else:
				_on_restart_pressed()
		4:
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


func _is_back_event(event: InputEvent) -> bool:
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"menu_back") or event.is_action_pressed(&"ui_cancel"):
		return true
	if event is InputEventKey and (event as InputEventKey).keycode in [KEY_ESCAPE, KEY_BACKSPACE]:
		return true
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index in [JOY_BUTTON_B, JOY_BUTTON_BACK]:
		return true
	return false


func _input(event: InputEvent) -> void:
	if not visible or _controls_open or not (event.is_pressed() and not event.is_echo()):
		return
	if _in_movelist:
		if _is_back_event(event) or event.is_action_pressed(&"p1_block") or event.is_action_pressed(&"p2_block"):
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

	if GameState.is_tournament():
		var is_esc := event.is_action_pressed(&"pause") or (event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE)
		var is_p2_back := (event is InputEventKey and (event as InputEventKey).keycode in [KEY_BACKSPACE, KEY_BACKSLASH])
		var is_pad_start := (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START)
		if is_esc or is_p2_back or is_pad_start:
			get_viewport().set_input_as_handled()
			if GameState.is_online():
				if is_esc or is_pad_start:
					AudioManager.play_sfx(&"ui_confirm")
					resume_requested.emit(-1)
			else:
				var ctrl_slot := 0
				if is_pad_start:
					var dev := (event as InputEventJoypadButton).device
					var p2_dev := GameState.joy_device_for_player(2)
					ctrl_slot = 1 if (p2_dev >= 0 and dev == p2_dev) else 0
				elif is_p2_back:
					ctrl_slot = 1
				var side := (1 - ctrl_slot) if GameState.tournament_swap_controls else ctrl_slot
				AudioManager.play_sfx(&"ui_confirm")
				resume_requested.emit(side)
			return
	if _is_back_event(event):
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
		if _main_cursor == 0 and GameState.is_tournament() and not GameState.is_online():
			var c_slot := 1 if event.is_action_pressed(&"p2_light") else 0
			var s_side := (1 - c_slot) if GameState.tournament_swap_controls else c_slot
			AudioManager.play_sfx(&"ui_confirm")
			resume_requested.emit(s_side)
		else:
			_activate_main_item(_main_cursor)


func _on_resume_pressed() -> void:
	if GameState.is_tournament():
		AudioManager.play_sfx(&"ui_confirm")
		resume_requested.emit(-1)
		return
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
		# Left-weighted dark atmospheric veil (keeps the paused battle visible on the right!)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(w, 0.0), Vector2(w, h), Vector2(0.0, h)]),
			PackedColorArray([
				Color(0.018, 0.020, 0.028, 0.90), Color(0.018, 0.020, 0.028, 0.42),
				Color(0.014, 0.015, 0.022, 0.50), Color(0.014, 0.015, 0.022, 0.94),
			])
		)


class PauseCenterFrame extends Control:
	var _open_t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS

	func trigger_open() -> void:
		_open_t = 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_open_t += delta
		queue_redraw()

	func _draw() -> void:
		var p := ease(clampf(_open_t * 5.5, 0.0, 1.0), 0.25)
		# Crisp expanding Gold-to-Silver horizontal header underline beneath PAUSE
		var rule_w := 380.0 * p
		draw_polygon(
			PackedVector2Array([Vector2(84.0, 182.0), Vector2(84.0 + rule_w, 182.0), Vector2(84.0 + rule_w, 184.0), Vector2(84.0, 184.0)]),
			PackedColorArray([SfxtUi.GOLD_HI, Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.0), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.0), SfxtUi.GOLD])
		)
		# Quiet 1px architectural brushed-silver rail guiding the 5 Pause commands
		draw_line(Vector2(84.0, 270.0), Vector2(84.0, 270.0 + 276.0 * p), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.22), 1.0)


class PauseBlade extends Control:
	var title_text := ""
	var accent := SfxtUi.GOLD
	var focused := false
	var _anim_t := 0.0
	var _title_lbl: Label
	var _slide_tw: Tween

	func _init(title: String, acc: Color) -> void:
		title_text = title
		accent = acc
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void:
		_title_lbl = Label.new()
		_title_lbl.offset_left = 18.0; _title_lbl.offset_right = 388.0
		_title_lbl.offset_top = 0.0; _title_lbl.offset_bottom = 48.0
		_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_title_lbl.clip_text = true
		_title_lbl.text = title_text
		SfxtUi.style_label(_title_lbl, SfxtUi.font_display(), 26, Color(0.84, 0.83, 0.80, 0.78), 4, Vector2i(2, 3))
		_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_title_lbl)

	func set_title(new_title: String) -> void:
		title_text = new_title
		if _title_lbl != null:
			_title_lbl.text = new_title

	func set_focused(is_on: bool) -> void:
		focused = is_on
		if is_on:
			_anim_t = 0.0
		if _slide_tw != null:
			_slide_tw.kill()
		if _title_lbl != null:
			_slide_tw = create_tween()
			_slide_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			_slide_tw.tween_property(_title_lbl, "offset_left", 28.0 if is_on else 18.0, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			var is_danger := (accent == SfxtUi.CRIMSON)
			if is_on:
				_title_lbl.add_theme_color_override("font_color", SfxtUi.CRIMSON_HI.lerp(Color.WHITE, 0.45) if is_danger else Color(1.0, 0.99, 0.96))
				_title_lbl.add_theme_font_size_override("font_size", 32)
			else:
				_title_lbl.add_theme_color_override("font_color", Color(0.84, 0.83, 0.80, 0.74))
				_title_lbl.add_theme_font_size_override("font_size", 26)
		queue_redraw()

	func _process(delta: float) -> void:
		if focused and is_visible_in_tree():
			_anim_t += delta
			queue_redraw()

	func _draw() -> void:
		if not focused:
			return
		var w := size.x
		var h := size.y
		var hi := SfxtUi.CRIMSON_HI if accent == SfxtUi.CRIMSON else SfxtUi.GOLD_HI
		var p := ease(clampf(_anim_t * 7.5, 0.0, 1.0), 0.25)
		var reach := w * (0.28 + 0.72 * p)

		# Sleek right-fading obsidian glass highlight strip (matches Main Menu DNA!)
		var c_l := Color(0.045, 0.046, 0.060, 0.86).lerp(accent, 0.14)
		var c_r := Color(0.045, 0.046, 0.060, 0.0)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 2.0), Vector2(reach, 2.0), Vector2(reach - 18.0, h - 2.0), Vector2(0.0, h - 2.0)]),
			PackedColorArray([c_l, c_r, c_r, c_l])
		)
		var sheen_t := _anim_t * 2.8
		if sheen_t < 1.0:
			var sx := lerpf(4.0, reach * 0.78, sheen_t)
			var sa := sin(sheen_t * PI) * 0.20
			draw_polygon(
				PackedVector2Array([Vector2(sx, 2.0), Vector2(sx + 38.0, 2.0), Vector2(sx + 24.0, h - 2.0), Vector2(sx - 14.0, h - 2.0)]),
				PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, sa), Color(1, 1, 1, sa), Color(1, 1, 1, 0)])
			)
		var pulse := 0.5 + 0.5 * sin(_anim_t * 4.5)
		draw_rect(Rect2(0.0, 2.0, 4.0, h - 4.0), accent.lerp(hi, 0.40 + 0.25 * pulse))
		draw_polygon(
			PackedVector2Array([Vector2(0.0, 2.0), Vector2(reach * 0.85, 2.0), Vector2(reach * 0.85, 3.2), Vector2(0.0, 3.2)]),
			PackedColorArray([Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.55), Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(SfxtUi.CHROME_HI.r, SfxtUi.CHROME_HI.g, SfxtUi.CHROME_HI.b, 0.55)])
		)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, h - 3.2), Vector2(reach * 0.75, h - 3.2), Vector2(reach * 0.75, h - 2.0), Vector2(0.0, h - 2.0)]),
			PackedColorArray([Color(accent.r, accent.g, accent.b, 0.75), Color(accent.r, accent.g, accent.b, 0), Color(accent.r, accent.g, accent.b, 0), Color(accent.r, accent.g, accent.b, 0.75)])
		)


class FighterTabBlade extends Control:
	signal clicked
	var _accent := SfxtUi.GOLD
	var _active := false
	var _lbl: Label

	func _init(acc: Color) -> void:
		_accent = acc
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void:
		_lbl = Label.new()
		_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		_lbl.offset_left = 10.0; _lbl.offset_right = -10.0
		_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl.clip_text = true
		_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		SfxtUi.style_label(_lbl, SfxtUi.font_header(), 14, SfxtUi.BONE, 3, Vector2i(1, 2))
		_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_lbl)

	func set_tab(txt: String, on: bool) -> void:
		_active = on
		_lbl.text = txt
		_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90) if on else Color(0.62, 0.64, 0.70))
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var poly := SfxtUi.chamfer_rect(1.0, 1.0, w - 2.0, h - 2.0, 7.0)
		if _active:
			SfxtUi.draw_poly_grad_v(self, poly, Color(0.14, 0.145, 0.17, 0.96), Color(0.055, 0.058, 0.075, 0.98))
			SfxtUi.draw_poly_outline(self, poly, _accent.lerp(SfxtUi.CHROME_HI, 0.35), 1.6)
			draw_rect(Rect2(8.0, h - 4.0, w - 16.0, 3.0), _accent)
		else:
			SfxtUi.draw_poly_grad_v(self, poly, Color(0.08, 0.084, 0.10, 0.78), Color(0.045, 0.048, 0.06, 0.78))
			SfxtUi.draw_poly_outline(self, poly, Color(0.45, 0.46, 0.50, 0.34), 1.0)


class SectionBanner extends Control:
	var _title := ""

	func _init(title: String) -> void:
		_title = title
		custom_minimum_size = Vector2(0.0, 44.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _draw() -> void:
		var w := size.x
		var h := size.y
		# Clean breathing space above + sleek dark editorial category strip
		draw_rect(Rect2(0.0, 14.0, w - 4.0, h - 16.0), Color(0.068, 0.070, 0.088, 0.92))
		draw_rect(Rect2(0.0, 14.0, 4.0, h - 16.0), SfxtUi.GOLD)
		draw_line(Vector2(0.0, h - 2.0), Vector2(w - 4.0, h - 2.0), Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.34), 1.0)
		draw_string(SfxtUi.font_header(), Vector2(16.0, h - 9.0), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, SfxtUi.GOLD_HI)


class MoveRow extends Control:
	var move_no := 0
	var data: Dictionary = {}
	var badge_color := SfxtUi.CHROME_MID
	var selected := false
	var _anim_t := 0.0
	var _name_lbl: Label

	func _init(num: int, entry: Dictionary, b_col: Color) -> void:
		move_no = num
		data = entry
		badge_color = b_col
		custom_minimum_size = Vector2(0.0, 42.0)
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _ready() -> void:
		_name_lbl = Label.new()
		_name_lbl.offset_left = 18.0; _name_lbl.offset_right = 358.0
		_name_lbl.offset_top = 0.0; _name_lbl.offset_bottom = 42.0
		_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_name_lbl.clip_text = true
		_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_name_lbl.text = String(data["name"])
		SfxtUi.style_label(_name_lbl, SfxtUi.font_header(), 14, SfxtUi.BONE, 2, Vector2i(1, 1))
		_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_name_lbl)

	func set_selected(is_on: bool) -> void:
		selected = is_on
		if is_on:
			_anim_t = 0.0
		if _name_lbl != null:
			_name_lbl.add_theme_color_override("font_color", Color.WHITE if is_on else SfxtUi.BONE)
		queue_redraw()

	func _process(delta: float) -> void:
		if selected and is_visible_in_tree():
			_anim_t += delta
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if selected:
			var pulse := 0.5 + 0.5 * sin(_anim_t * 5.0)
			# Clean sleek AAA editorial highlight strip (left gold spear + subtle dark-gold gradient wash!)
			draw_polygon(
				PackedVector2Array([Vector2(0.0, 1.0), Vector2(w - 4.0, 1.0), Vector2(w - 4.0, h - 1.0), Vector2(0.0, h - 1.0)]),
				PackedColorArray([
					Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.16 + 0.05 * pulse),
					Color(0.08, 0.082, 0.10, 0.40),
					Color(0.08, 0.082, 0.10, 0.40),
					Color(SfxtUi.GOLD.r, SfxtUi.GOLD.g, SfxtUi.GOLD.b, 0.16 + 0.05 * pulse),
				])
			)
			draw_rect(Rect2(0.0, 1.0, 4.0, h - 2.0), SfxtUi.GOLD_HI)
			draw_line(Vector2(0.0, 1.0), Vector2(w - 4.0, 1.0), Color(SfxtUi.GOLD_HI.r, SfxtUi.GOLD_HI.g, SfxtUi.GOLD_HI.b, 0.42), 1.0)
			draw_line(Vector2(0.0, h - 1.0), Vector2(w - 4.0, h - 1.0), Color(SfxtUi.GOLD_HI.r, SfxtUi.GOLD_HI.g, SfxtUi.GOLD_HI.b, 0.42), 1.0)
		else:
			draw_line(Vector2(0.0, h - 1.0), Vector2(w - 4.0, h - 1.0), Color(1.0, 1.0, 1.0, 0.07), 1.0)

		# Strictly aligned COMMAND column (x=374..678)
		var cx := 374.0
		var keys: Array = data.get("keys", [])
		var f := SfxtUi.font_header()
		for k_idx in keys.size():
			if k_idx > 0:
				draw_string(f, Vector2(cx + 1.0, h * 0.5 + 4.5), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SfxtUi.BONE_DIM)
				cx += 13.0
			var k_str := String(keys[k_idx])
			var is_dir := k_str in ["→", "←", "↓", "AIR"]
			if is_dir:
				var rad := 12.0
				SfxtUi.draw_dir_badge(self, Vector2(cx + rad, h * 0.5), rad, k_str)
				cx += rad * 2.0 + 6.0
			else:
				var kw := maxf(30.0, float(k_str.length()) * 9.0 + 14.0)
				SfxtUi.draw_bevel_keycap(self, Rect2(cx, 8.0, kw, 26.0), k_str, SfxtUi.GOLD, selected, false, 12)
				cx += kw + 6.0

		# Strictly aligned TYPE Machined Emblem Box with custom-drawn vector weapon/icon + crisp label!
		var btxt := String(data.get("badge", ""))
		var box_w := 104.0
		var box_h := 26.0
		var box_x := minf(w - 14.0, 836.0) - box_w
		var box_y := (h - box_h) * 0.5
		var col := badge_color.lerp(Color.WHITE, 0.22 if selected else 0.0)
		# Solid dark ink outer casing + matte gunmetal interior + subtle recessed top highlight (ZERO AI glow!)
		draw_rect(Rect2(box_x, box_y, box_w, box_h), SfxtUi.INK)
		draw_rect(Rect2(box_x + 1.0, box_y + 1.0, box_w - 2.0, box_h - 2.0), Color(0.088, 0.090, 0.112, 0.98) if selected else Color(0.062, 0.064, 0.080, 0.96))
		draw_rect(Rect2(box_x + 1.0, box_y + 1.0, 26.0, box_h - 2.0), Color(0.042, 0.044, 0.056, 0.98))
		draw_line(Vector2(box_x + 27.0, box_y + 2.0), Vector2(box_x + 27.0, box_y + box_h - 2.0), Color(SfxtUi.CHROME_MID.r, SfxtUi.CHROME_MID.g, SfxtUi.CHROME_MID.b, 0.24), 1.0)
		draw_rect(Rect2(box_x + 1.0, box_y + 1.0, box_w - 2.0, box_h - 2.0), Color(col.r, col.g, col.b, 0.68 if selected else 0.36), false, 1.0)
		draw_line(Vector2(box_x + 2.0, box_y + 1.5), Vector2(box_x + box_w - 2.0, box_y + 1.5), Color(1.0, 1.0, 1.0, 0.20 if selected else 0.10), 1.0)

		# Custom hand-crafted vector emblem inside left icon well (center = box_x + 14, box_y + 13)
		_draw_type_emblem(Vector2(box_x + 14.0, box_y + box_h * 0.5), btxt, col)

		var bsz := f.get_string_size(btxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		var text_area_x := box_x + 28.0
		var text_area_w := box_w - 30.0
		draw_string(f, Vector2(text_area_x + (text_area_w - bsz.x) * 0.5, box_y + box_h * 0.5 + 4.0), btxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)


	func _draw_type_emblem(c: Vector2, kind: String, col: Color) -> void:
		var hi := col.lerp(Color.WHITE, 0.40)
		match kind:
			"MID", "HIGH":
				# Crisp Angled Broadsword (blade + crossguard + hilt)
				var blade := PackedVector2Array([
					c + Vector2(6.5, -6.5), c + Vector2(3.2, -5.8),
					c + Vector2(-3.5, 0.8), c + Vector2(-0.8, 3.5),
					c + Vector2(5.8, -3.2),
				])
				draw_colored_polygon(blade, hi)
				draw_line(c + Vector2(-4.5, -1.5), c + Vector2(1.5, 4.5), col, 2.2, true)
				draw_line(c + Vector2(-2.2, 2.2), c + Vector2(-6.2, 6.2), col, 2.0, true)
			"CRUSH":
				# Chiseled Cracked Stone Boulder (stone hexagon + sharp fracture line)
				var stone := PackedVector2Array([
					c + Vector2(-3.5, -6.5), c + Vector2(4.0, -6.0),
					c + Vector2(7.0, -0.5), c + Vector2(4.5, 6.0),
					c + Vector2(-3.0, 6.5), c + Vector2(-6.8, 1.0),
				])
				draw_colored_polygon(stone, col)
				draw_polyline(PackedVector2Array([
					c + Vector2(1.5, -6.0), c + Vector2(-1.2, -1.0),
					c + Vector2(2.0, 1.5), c + Vector2(-1.0, 6.0),
				]), SfxtUi.INK, 1.8, true)
			"ARMOR", "DEF":
				# Heraldic Kite Shield (heater crest + central steel ridge)
				var shield := PackedVector2Array([
					c + Vector2(-5.5, -6.0), c + Vector2(5.5, -6.0),
					c + Vector2(5.5, 0.5), c + Vector2(0.0, 7.0),
					c + Vector2(-5.5, 0.5),
				])
				draw_colored_polygon(shield, col)
				draw_line(c + Vector2(0.0, -5.0), c + Vector2(0.0, 5.2), SfxtUi.INK, 1.4, true)
				draw_line(c + Vector2(-4.0, -1.5), c + Vector2(4.0, -1.5), hi, 1.4, true)
			"PROJ":
				# Feathered Flying Arrow (diagonal shaft + sharp broadhead + fletching)
				draw_line(c + Vector2(-5.5, 5.5), c + Vector2(4.5, -4.5), col, 1.8, true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(6.8, -6.8), c + Vector2(1.0, -5.5), c + Vector2(5.5, -1.0),
				]), hi)
				draw_line(c + Vector2(-5.5, 5.5), c + Vector2(-6.8, 2.2), col, 1.4, true)
				draw_line(c + Vector2(-5.5, 5.5), c + Vector2(-2.2, 6.8), col, 1.4, true)
			"LOW":
				# Sharp Downward Sweep Spear-Arrow
				draw_line(c + Vector2(0.0, -6.0), c + Vector2(0.0, 3.0), col, 2.0, true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0.0, 6.8), c + Vector2(-5.2, 1.0), c + Vector2(5.2, 1.0),
				]), hi)
			"AIR", "LAUNCH":
				# Sharp Upward Rising Launch Arrow
				draw_line(c + Vector2(0.0, 6.0), c + Vector2(0.0, -3.0), col, 2.0, true)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0.0, -6.8), c + Vector2(-5.2, -1.0), c + Vector2(5.2, -1.0),
				]), hi)
			"THROW":
				# Interlocking Grapple Gauntlet / Clamp
				draw_polyline(PackedVector2Array([
					c + Vector2(-2.0, -5.5), c + Vector2(-6.2, -2.5),
					c + Vector2(-6.2, 2.5), c + Vector2(-2.0, 5.5),
				]), hi, 2.0, true)
				draw_polyline(PackedVector2Array([
					c + Vector2(2.0, -5.5), c + Vector2(6.2, -2.5),
					c + Vector2(6.2, 2.5), c + Vector2(2.0, 5.5),
				]), col, 2.0, true)
				draw_circle(c, 2.2, hi)
			"EVADE":
				# Swift Twin Kinetic Dash Chevrons
				draw_polyline(PackedVector2Array([
					c + Vector2(-5.8, -4.8), c + Vector2(-1.2, 0.0), c + Vector2(-5.8, 4.8),
				]), col, 1.8, true)
				draw_polyline(PackedVector2Array([
					c + Vector2(0.4, -4.8), c + Vector2(5.2, 0.0), c + Vector2(0.4, 4.8),
				]), hi, 2.0, true)
			"QTE":
				# Sharp Lightning Bolt
				var bolt := PackedVector2Array([
					c + Vector2(2.2, -6.8), c + Vector2(-4.5, 0.5), c + Vector2(-0.5, 0.5),
					c + Vector2(-2.2, 6.8), c + Vector2(4.5, -0.5), c + Vector2(0.5, -0.5),
				])
				draw_colored_polygon(bolt, hi)
			_:
				# ULT / FLEX: Crisp 5-Point Forged Star Crest
				var pts := PackedVector2Array()
				for k in 10:
					var ang := -PI * 0.5 + float(k) * PI / 5.0
					var r := 6.8 if (k % 2 == 0) else 2.8
					pts.append(c + Vector2(cos(ang), sin(ang)) * r)
				draw_colored_polygon(pts, hi)
