# Cyber Proposal — Creative Direction Bible

> **Purpose of this document:** Give the whole team one shared emotional compass, sensory contrast, and aesthetic vocabulary — **without** micromanaging how you illustrate, animate, juice, write, or build your corner of the game.  
> If an idea makes a scene funnier, punchier, or makes the HCI lesson hit harder in the gut, **take it and run.**

---

## 1. North Star & Emotional Spine

**The core fantasy:**  
*Today is proposal day.* Somewhere in Cairo, your girlfriend's family is straightening the salon cushions, setting out glasses, and waiting for you to walk through that door. You are sitting under the buzzing fluorescent glow of an Egyptian cyber café, scrambling through back-to-back paid arcade/puzzle gigs so you can afford an outfit that won't embarrass either of you — all while the clock keeps ticking.

**The emotional spine:**  
- **Warm, earnest Cairo hustle** collides with **razor-sharp deep-space arcade focus**.
- Nothing here should feel like a dry university HCI lecture. The player should never read a paragraph explaining *"Visibility of system status"* or *"Hick's law."* Instead, they should **feel confident when design cares about them, and viscerally feel the betrayal when that care is stripped away.**
- Comedy comes from sincere stakes treated seriously: a starfighter pilot saving civilian pods so he can afford clean sneakers and a box of basbousa before meeting his future in-laws.

---

## 2. Two Worlds, One Heartbeat (Macro Contrast)

The game lives in the collision between two radically different visual and emotional temperatures. Pushing the contrast between them makes *both* worlds twice as memorable:

### World A — The Analog World (Warm, Human, Cluttered, Egyptian)
*Scenes: Opening Phone Call, Cyber Café Hub, Outfit Hunt Shop, Family Salon Ending.*
- **Temperature & Texture:** Warm tungsten, CRT phosphor spill, neon street reflections, plastic chairs, tangled Ethernet cables, mint tea glasses, cluttered fabric racks, ornate living-room curtains.
- **Energy:** Lived-in, slightly chaotic, tactile, witty, affectionate. Things look touched by real people.
- **Pacing:** Breathing room, anticipation, comedic timing, social pressure.

### World B — Inside the Monitor (Deep-Space, Kinetic, Crystal-Clear)
*Scenes: All 6 SCAMPER Paid-Gig Minigames.*
- **Temperature & Texture:** Deep cosmic dark behind crisp, glowing silhouettes. Every pixel in the arena earns its keep.
- **Energy:** Hypnotic, electric, immediate. When the player leans into the monitor, clutter vanishes so pure cause-and-effect takes center stage.
- **Pacing:** Tight, reactive, rhythmic — designed to teach an HCI principle in 40 to 90 seconds through muscle memory alone.

**Why this contrast matters:**  
Stepping out of a cramped, noisy cyber café straight into a clean cobalt-and-amber cosmos makes the minigames feel snappy and hyper-readable — and stepping back out of the monitor into a chaotic Cairo clothes shop or a quiet family living room lands the comedy and stakes immediately.

---

## 3. Visual Grammar as Shared Freedom (Not Handcuffs)

In a 6–7 person project, the worst bottleneck is everyone inventing conflicting visual languages from scratch, forcing the player to re-learn what red, teal, or dotted lines mean every minute.

Our solution is **semantic freedom**: lock *what* 8 visual anchors mean (from [GDD.md](GDD.md)), and leave *how* you draw, shade, animate, or stylize them completely open to you.

| Semantic Anchor | Visual Signature | Invariant Meaning | Your Creative Freedom |
| --- | --- | --- | --- |
| **The Vanguard** | Cobalt-blue starfighter | You | Sprite silhouette, thruster personality, squash/tilt/trail style, ship character |
| **Void Warden & Drones** | Jagged, crimson eyes | Danger, obstruction, penalty | Boss/drone anatomy, flicker/glitch motion, shield visual language |
| **Egyptian Pounds (EGP)** | Bi-metallic gold-and-silver 1 EGP coins | Score & spendable money | Metallic gleam, float bobbing, pickup sparkle & coin chime |
| **Civilian Pods** | Rounded, white | Protect — never shoot | Friendly silhouettes, gentle thrusters, distressed blink when endangered |
| **Rule Cells** | Dark cell vs. Teal charged cell | Langton's ant rule (dark=right, teal=left, flips) | Grid line subtlety, flip ripple/pulse, charge glow texture |
| **Ghost Route** | Dotted cobalt line | Predicted future path | Dash rhythm, fade tail, subtle anticipation shimmer |
| **Zone Tiles** | Grey stripes (`lane`), Green chevrons (`rush`), Purple arrows (`push`), Magenta frame (`mirror`) | Movement rule shifts inside | Pattern animation, edge glow, kinetic motion inside the tile |
| **Arena** | Dark deep-space grid | Play space | Parallax stars, scanlines, subtle CRT curvature, vignette mood |

**Bottom line:** As long as a tired player looking at a screenshot for half a second instantly knows *"that blue ship is me, those crimson jagged shapes hurt, that gold-and-silver coin pays me EGP, and that rounded white pod is innocent,"* you can push the visual personality as far as you want.

---

## 4. The Emotional Rhythm of Teaching HCI

Every single minigame tells the exact same dramatic mini-story **without text explanations**:

1. **Beat 1 — Empowerment ("Oh, I've got this!")**  
   You open with clean, generous HCI design. The player feels smart, rhythmic, and in control. They build trust in the system.
2. **Beat 2 — Disruption / Deprivation ("Wait — why did it just do that?!")**  
   Without changing the rules unfairly behind their back, the game degrades or removes that single HCI pillar. Suddenly the player fumbles, second-guesses, hesitates, or gets betrayed by their own muscle memory.
3. **Beat 3 — Realization & Relief (Where Applicable)**  
   In games that restore the good design at the end (like *Ripple Fire* or *Frequency Overload*), the relief feels *physical* — their aim snaps back, their shoulders drop. In games that push deprivation to the finish (like *Autopilot Route*, *Color Code*, *Deadman's Lane*, *Rewind Run*), the contrast between Beat 1 and Beat 2 lingers as the punchline.

> **Golden Rule:** Never explain the joke or the rubric principle mid-gameplay. Let the player feel foolish, frustrated, or relieved *first* — the presentation connects the dots afterward.

---

## 5. Creative Mood & Open Playgrounds by Space

*Every bullet under "Open sparks" is an invitation, not a requirement. Keep what excites you, mutate it, or invent something sharper.*

### A. Opening Phone Call & Egyptian Cyber Café Hub
- **Mood:** Late-afternoon urgency tinged with affection. The buzzing glow of CRT monitors, someone's half-finished shai, a ceiling fan spinning lazily while your pulse races.
- **The Phone Call:** Her voice sets the emotional stakes right away — warm, maybe teasing, maybe slightly impatient depending on whether you say **9 PM (Relaxed)**, **7 PM (Normal)**, or **5 PM (Rush)**. The timer isn't an arbitrary difficulty slider; it's literally how much time you bought yourself on the phone.
- **Open sparks to explore:**
  - Patrons in the café can each have tiny, memorable personalities or absurd gig requests (someone needs a bugged navigation AI debugged, another needs traffic cleared).
  - Subtle passage-of-time ambience as the global clock ticks closer to your promised arrival time.

### B. The 6 SCAMPER Paid Gigs

#### 1. Autopilot Route — *Substitute* (*Visibility of system status*)
- **Emotional arc:** Zen master planning → blind-corner anxiety.
- **Sensory feel:** Like plotting billiard bank shots in zero gravity. When the 20-step Ghost Route is bright and long, you feel like a strategist; when it shrinks to 5 steps, every flip feels like stepping into fog.
- **Open sparks:** Subtle "forecast radar" flicker as the horizon shortens; satisfying mechanical *click* when charging a teal cell into the path just before the ship arrives.

#### 2. Ripple Fire — *Combine* (*Feedback*)
- **Emotional arc:** Crisp arcade rhythm → uncanny disconnection → euphoric snap-back.
- **Sensory feel:** Every shot matters twice — hit a Warden and feel the punch, miss and watch the grid ripple under the enemy's feet. When the `0.5s` delay hits, the whole world feels underwater; when feedback mutes, you doubt whether your shots even left the barrel; when instant feedback returns on the final wave, it feels like putting on glasses.
- **Open sparks:** Let hit-stop, screen nudge, muzzle spark, and crisp audio sell Beat 1 *so well* that taking them away in Beat 2 feels jarring without changing a single hitbox.

#### 3. Color Code — *Adapt* (*Consistency*)
- **Emotional arc:** Flow-state speedrun → comedic betrayal.
- **Sensory feel:** High-velocity arcade racing across color-coded sectors (`lane`, `rush`, `push`, `mirror`). You train the player's reflexes to trust green = speed and purple = shove. Then the corrupted sector flips them — and the player launches themselves straight into trouble because their hands reacted faster than their brain.
- **Open sparks:** Visual glitchiness or eerie static around the corrupted sector boundary so it *looks* subtly wrong, while still keeping the betrayal sharp and undeniable.

#### 4. Frequency Overload — *Modify* (*Simplicity / Hick's law*)
- **Emotional arc:** Snappy duality → cognitive panic → sweet relief.
- **Sensory feel:** Starts like a clean two-button rhythm dance. As keys balloon `2 → 4 → 8`, the screen and fingers get crowded, shields blur together, and reaction time visibly stalls. Then **Simplify** hits and collapses the noise back to 2 context-smart keys — turning panic back into flow.
- **Open sparks:** Make the 8-key clutter feel visibly overwhelming (crowded legend, noisy shield palette) so the collapse back to 2 keys feels like clearing a messy desk with one sweep of your arm.

#### 5. Deadman's Lane — *Eliminate* (*Error prevention*)
- **Emotional arc:** Effortless confidence → helpless dread.
- **Sensory feel:** Because there is no fire button, the Vanguard's auto-cannon feels relentless and dangerous. Inside grey-striped `lane` tiles, you feel safe — the system physically won't let you drift into a civilian pod's line of fire. Once lanes thin out and vanish, every slight movement risks tragedy, proving why guardrails beat warning labels.
- **Open sparks:** Let the auto-fire pulse feel steady and mechanical (a machine that doesn't know friend from foe), making the protective `lane` rails feel comforting rather than restrictive.

#### 6. Rewind Run — *Reverse* (*User control and freedom*)
- **Emotional arc:** Fearless experimentation → tightrope paralysis.
- **Sensory feel:** With unlimited undo, the player tries wild paths and laughs off collisions by zipping backwards step by step along the reversible ant trail. As rewinds shrink (`Unlimited → 3 → 1 → 0`), every cell charge becomes heavy and nerve-wracking.
- **Open sparks:** Crisp tape-rewind visual/audio zip when reversing steps so undo feels playful and instantaneous rather than punishing.

### C. Outfit Hunt — *Put to other use* (*Recognition over recall*)
- **Mood:** Maximalist, comedic sensory contrast after the clean space grids — like walking into an overflowing downtown Cairo clothes shop at 6:45 PM where mannequins wear sunglasses, racks overflow, and a velvet bow tie hides next to a dusty PlayStation controller or tea kettle.
- **The Sherlock Feeling:** Warm spotlight/clutter density inspired by Frogwares' *Sherlock Holmes*, repurposed into frantic last-minute groom shopping. Looking at silhouettes on the panel should make your eyes dart across the room and go *"Aha, there are the flip-flops!"*
- **Comedic Spectrum of Style:**
  - **Formal (Lawful):** Crisp suit energy — trying desperately to impress Baba.
  - **Smart Casual (Neutral):** Blazer + jeans + clean sneakers — modern, balanced, slightly improvised.
  - **Wild (Chaotic):** Shorts, flip-flops, gaming jersey — *"I came straight from the cyber café and I regret nothing."*
  - **Optional Box of Sweets:** The classic Egyptian social cheat code — small detail, huge cultural truth.
- **Open sparks:** Put funny red-herring junk in the shop clutter; make the hero's live dressing preview look genuinely proud (or ridiculous) when mixing Formal top with Chaotic bottoms.

### D. Family Ending — *3×3 Alignment Reactions*
- **Mood:** Egyptian family salon sitcom warmth. Plastic-wrapped sofa or patterned cushions, curious aunts/uncles, Baba sizing you up in half a second, Mama clocking whether you brought sweets.
- **The 3×3 Tonal Compass** *(writer & illustrator own every line and joke)*:
  - **Order Axis (What they see first):**  
    - *Lawful (Formal):* Respectful effort, looks the part.  
    - *Neutral (Smart casual):* Passable, casual charm, slightly underdressed or relaxed.  
    - *Chaotic (Wild):* Pure shock, *"Did he just walk in wearing a jersey and shibshib?"*
  - **Moral Axis (Did you actually deliver on your gigs?):**  
    - *Good (≥75% EGP):* You worked honestly, earned properly, and carry real confidence.  
    - *Neutral (40–74%):* You scraped by — visibly tired, cutting corners, making it work.  
    - *Evil (<40%):* In the story, failed gigs mean you pocketed patrons' money without delivering — shady, sweaty energy even if you bought nice clothes (or catastrophic energy if you showed up in flip-flops *and* broke).
- **Open sparks:** Even two crisp lines of dialogue + one expressive portrait pose per cell can feel iconic if Baba's eyebrow, Mama's expression, and your girlfriend's reaction tell the whole story at a glance. And if he brought the sweets box, let that single extra line land like comedy gold.

---

## 6. Audio & Game Feel Philosophy

- **Two Soundscapes, One Contrast:**  
  - *Outside the monitor:* ambient hum, mouse clicks, street/shop warmth, gentle phone ring, living-room murmurs.  
  - *Inside the monitor:* clean, tactile synth/arcade feedback — crisp clicks on cell flips, metallic coin chimes on Egyptian Pounds, sharp warning ticks when time runs low.
- **Feedback Is Gameplay:** Never bury an important action in silence *except* when a minigame (like *Ripple Fire*) deliberately weaponizes silence or lag to teach why feedback matters.
- **Juice Serves Clarity:** Screen shake, hit flashes, and particle bursts should celebrate success or signal danger without obscuring the grid or hiding a civilian pod.

---

## 7. The Only 3 Guardrails & Explicit Autonomy Charter

### The Only 3 Guardrails
1. **Protect the 8 Semantic Meanings:** Keep player cobalt, danger crimson, gold-and-silver EGP coins, civilian white, dark/teal ant cells, dotted cobalt ghost lines, and the 4 zone tile families visually unambiguous across scenes.
2. **Keep Rubric Chrome Intact:** Every playable scene respects `Esc` pause, clean `ConfirmDialog` prompts for destructive/early-exit actions, and visible status on `SharedHUD`.
3. **Zero Text Walls:** Aim for frame-1 clarity. Show rules visually and experientially; let players learn by playing for 5 seconds rather than reading instructions.

### What Is Completely Yours (Autonomy Charter)
- **Visual style & rendering:** Pixel art, crisp vector/polygon shapes, shaders, hand-drawn portraits, CRT filters — pick whatever looks great and ships cleanly inside your team's schedule.
- **Humor, writing & Egyptian flavor:** Inside jokes, Franco/Arabic-English flavor, patron banter, shop junk gags, and all 9 family reactions belong 100% to whoever writes and illustrates them.
- **Level pacing & feel tuning:** Wave timings, projectile speeds, grid layout puzzles, and audio personality inside your own minigame folder are yours to tune with playtesters.
- **Surprise us:** If you find a clever visual gag or mechanical twist that fits your SCAMPER lens and makes playtesters laugh or gasp *"ohhh, THAT'S why the HCI rule exists!"* — **ship it.**
