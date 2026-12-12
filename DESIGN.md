# Angry Turds — Game Design

> *"They flushed our home. Now we're coming back up the pipes."*

A slapstick physics catapult game made with Nexgen Redux 1.0.5. You launch angry, googly-eyed poops from a slingshot made of
stretched Y-fronts at the **Sanitation Squad**: smug cleaning products hiding in forts of bog roll, soap, porcelain and glass.
Every throw ends with a splat, a fart or something worse. It's toilet humour from top to bottom (pun intended): stupid,
cartoony and played for laughs. Not realistic and never actually gross, so the nearest thing to a rating is a PEGI 7 whoopee cushion.

---

## 1. The pitch in one breath

Pull back the pants. Aim. Let go with a **PFFFRRRT**. A turd sails across the bathroom, hits a tower of toilet rolls,
smears down the side of a soap brick, and tips a bleach bottle into the bath. One button sends the next poop. Short levels,
instant retries, three golden nuggets to earn on each, and a new kind of poop every few levels to keep it fresh.

## 2. Story (told in a 20 second comic, no text needed)

1. The Turd family live happily in the U-bend.
2. The Sanitation Squad arrive: Bleach Bottles, Toilet Brushes and the dreaded **Lord Flushington**, a gold-plated
   toilet with a crown for a lid.
3. **FLUSH.** Grandpa Log is swept away, waving a tiny hat.
4. The Turds climb back out of the pipes, very, very angry. Someone has to pay, and it's going to be messy.

Each world ends with a boss and a comic panel, and at the end Grandpa Log turns up alive in the sewer, running a spa.

---

## 3. The Turds (what you throw)

Every poop has a face, a voice (a different fart pitch), and an **ability**: tap or press A while it's flying. You unlock
them as you go through the worlds, and each level decides which ones you get and in what order. That running order *is*
the puzzle.

| # | Turd | Looks like | Ability (tap in flight) | What it's good against | Unlocked |
|---|---|---|---|---|---|
| 1 | **Big Brown** | The classic swirl, cross eyebrows | None. A solid, honest log | Toilet roll, cardboard | 1-1 |
| 2 | **The Nuggets** | Three little round pellets, very excited | Splits into three, fanned out | Lots of small enemies, glass panes | 1-4 |
| 3 | **Skidmark** | A thin streak with racing goggles | Dashes forward fast, leaving a brown skid trail that makes everything slippery | Soap, long glass runs | 1-8 |
| 4 | **The Bean Bomb** | A fat green-tinged one, cheeks puffed | Lets rip: a fart cloud that pushes everything away and makes enemies faint | Stone (porcelain), tall towers | 2-1 |
| 5 | **Sticky Ricky** | Shiny and sloppy, tongue out | Sticks to whatever it hits. Tap again and it goes off like a little bomb | Getting behind cover, wobbly towers | 2-6 |
| 6 | **The Floater** | A pale, smug little one with a lifebuoy | Won't sink. Tap and it bobs **upward**, then drops straight down | Enemies on high shelves, water levels | 3-1 |
| 7 | **Corny** | Studded with sweetcorn kernels | Shoots its kernels forwards like a shotgun; they go *through* soft things | Bog roll walls, sponges | 3-5 |
| 8 | **The Mega Dump** | Huge. Struggles to fit in the sling. Sweats | Nothing. It's just *enormous*, and it gets heavier mid-flight so it drops like a stone | Porcelain, the boss | 4-1 |
| 9 | **Runny Ronnie** | A puddle with eyes | Turns into a spray of brown liquid that leaks into gaps and fills containers | Enemies inside cups, jars and pipes | 4-8 |
| 10 | **Rabbit Droppings** | A swarm of ten tiny raisins | Pours out like a handful of gravel and rolls into every gap | Stairs, slopes, piles | 5-1 |
| 11 | **The Boomerang Bum-nugget** | A curved one wearing a tiny bandana | Turns back round on itself | Enemies behind the fort | 5-6 |
| ★ | **The Golden Turd** | Pure gold, sparkles, choir sings | Hits everything with 3× power and turns what it touches to gold (bonus points) | Anything. It's earned, not given | Collect 100 nuggets |

Personality is half the fun: each one has an idle animation in the queue (Big Brown cracks his knuckles, the Nuggets play
leapfrog, Mega Dump is out of breath, the Floater whistles) and a launch line (a **"Here I goooo!"** with a fart pitch to match).

### Turd balance (starting numbers to tune)

| Turd | Mass | Radius | Damage × | Notes |
|---|---|---|---|---|
| Big Brown | 3 | 22 | 1.0 | Middle of the road on everything |
| Nuggets | 1 each | 12 | 0.6 | Split ±12° |
| Skidmark | 2 | 18 (capsule) | 1.2 vs glass | Dash: speed × 2.2; the trail sets friction 0.05 for 6 s |
| Bean Bomb | 3 | 26 | 0.8 | Blast radius 160, push 9000 |
| Sticky Ricky | 2.5 | 20 | 0.8 | Bang radius 110 |
| Floater | 1.5 | 20 | 0.9 | Gravity 0.4; tap: gravity −0.6 for 0.6 s, then 3.0 |
| Corny | 2.5 | 22 | 1.0 | 6 kernels, pierce 2 soft blocks |
| Mega Dump | 12 | 38 | 1.5 vs porcelain | Mass × 3 on tap |
| Runny Ronnie | 0.2 × 30 | 6 | 0.3 each | Drops fill "cup" sensors |
| Rabbit Droppings | 0.4 × 10 | 9 | 0.5 | |
| Boomerang | 2 | 18 | 1.0 | Curves back over 0.8 s |

---

## 4. The Sanitation Squad (what you hit)

Enemies are cleaning things that have come to life, and they are *so* smug about it. They pull faces when a poop flies past,
gag when one lands nearby, and pass out (cartoon X eyes, a little "PFF" of air) when they're knocked out.

| Enemy | Looks like | Health | Behaviour |
|---|---|---|---|
| **Scrubbies** | Little toilet brushes | 1 | The ordinary enemy. Faint at almost any hit |
| **Bleach Boys** | Bottles with sunglasses | 2 | Spill when knocked over, which dissolves your turds that land in it (keep away from the puddles) |
| **Soap-on-a-Rope** | A bar of soap hanging on a rope | 2 | Swings. Slippery: things slide off it |
| **The Air Freshener Twins** | Pine-tree fresheners | 2 | Hang in pairs. When one is hit, it puffs a pine cloud that blows fart clouds away |
| **Sergeant Plunger** | A plunger in a helmet | 3 | Sucks onto walls. Hits that don't come in square-on bounce off his cup |
| **Rubber Glove Grabbers** | Pink gloves | 2 | Catch the first turd that touches them and throw it back. Hit them twice |
| **Sir Wipes-a-Lot** | A knight in toilet-roll armour | 4 | The armour soaks up the first hit, then unrolls everywhere |
| **The Hand Dryer** | A wall-mounted blower | Can't be hurt | Blows anything that passes it off course. Knock out its power switch |

### Bosses (end of each world)

| World | Boss | How to beat it |
|---|---|---|
| 1 | **Captain Cistern** | A cistern on stilts. Knock his float valve and he overflows and floods his own fort |
| 2 | **Madame Potpourri** | Floats in a scented cloud that blows ordinary turds back. Bean Bombs cut through it |
| 3 | **The Grizzly Plumber** | A bear in dungarees in the woods (yes, the bear does it in the woods; he's furious that you're doing it too) |
| 4 | **The Sewer Croc-o-Clean** | Swims; only open mouth is weak. Runny Ronnie fills it, then it burps |
| 5 | **Captain Zero-G** | A space toilet with a suction hose that pulls turds into orbit around it |
| 6 | **Lord Flushington** | Gold throne, crown lid. Three phases: flushes the lane, throws bath bombs, then tries to escape down his own pipe |

---

## 5. What forts are made of

Every material behaves and sounds different, so the player learns which poop goes where.

| Material | Looks like | Physics | Breaks into | Good thing to hit it with |
|---|---|---|---|---|
| **Bog roll** | Toilet rolls and paper | Light, soft, low bounce | Unrolls into streamers | Anything; Corny goes through |
| **Cardboard** | Roll tubes, tissue boxes | Light, quick to fall | Flattens | Anything |
| **Soap** | Pastel bars | Medium weight, **friction 0.02**: it slides | Breaks with bubbles | Skidmark |
| **Sponge** | Yellow and green | Very bouncy (0.8) | Squashes and springs back, *never* breaks | Go around it |
| **Plastic** | Bottles, the shampoo rack | Medium, hollow-sounding | Cracks | Nuggets, Bean Bomb |
| **Glass** | Shower screens, mirrors | Light, stiff | **Shatters** into real pieces | Nuggets, Skidmark |
| **Porcelain** | Tiles, sinks, toilet bowls | Heavy and hard | **Shatters** into chunks | Mega Dump, Bean Bomb |
| **Rubber duck** | Yes | Bounces, squeaks | Never breaks; just squeaks louder | Comedy |
| **TNT-equivalent: Bath Bombs** | Fizzing balls | — | Explode in a fizzy, rainbow foam cloud | Chain reactions |

---

## 6. Scoring: "Nuggets" and the Bristol Score

- **Damage points**: everything broken scores by material (10 bog roll to 100 porcelain) × a combo if it happened within
  half a second of the last thing breaking.
- **Enemy points**: 5,000 each.
- **Turds left over**: 10,000 each, counted out with a toilet flushing for each one. This is the big incentive to be clever.
- **Three Golden Nuggets** per level by score. Nuggets unlock worlds and the Golden Turd.
- **The Bristol Score.** The end screen grades the throw on a seven point scale shown as a very official-looking chart.
  Type 4 ("Smooth and perfect") is a three-nugget clear; Type 1 ("Hard work") a clear with no turds left;
  Type 7 ("Total liquid chaos") is a secret badge for winning with Runny Ronnie's spray alone.
- **The Hidden Golden Turd**: every level has one tucked away (behind a tile, on a top shelf, in the toilet bowl).
  Hit it for a bonus and a fanfare. Collect all of a world's for its bonus level.

## 7. What makes it addictive

1. **One more go.** A level is 30–90 seconds. Retry is one button and *instant*, without a loading screen or a confirm box.
2. **Near misses are announced.** "SO close!" with the score bar visibly a whisker short of the next nugget. If the last enemy
   is still wobbling, the camera waits and the music holds its breath. It goes slow-mo when it tips.
3. **Chain reactions.** Physics is fully simulated, so a lucky shot sets off a domino of rolls, soap and bath bombs that
   feels earned every time. The **Splat-Cam** replays the best chain of a level from the side, in slow motion.
4. **Variable rewards.** Golden turds, a random **"Brown Note"** (a rare super-launch, 1 in 30 shots, with an extra-long fart).
   Plus daily cosmetics.
5. **The Daily Dump.** One fresh level a day, the same for everyone, with a high score table. Streaks are counted in
   rolls of toilet paper on the menu (lose your streak, and the roll runs out).
6. **Mastery.** Each level has one "intended" turd order but rewards creative solutions. Three nuggets on every level is a
   real challenge.
7. **Cosmetics.** Hats (top hat, party hat, toilet seat), trails (glitter, flies, stink lines, a rainbow), and fart sounds
   (tuba, trumpet, duck, opera singer). All earned through play: no money and no ads.
8. **The Unroll.** A toilet roll on the level select unrolls a little more per nugget. Full roll = world complete.

---

## 8. The slingshot: "The Y-Fronts of Justice"

A catapult made of a toilet plunger on each side, with a pair of greying Y-fronts stretched between them as the band.

- **Mouse and touch:** drag back from the turd, release to fire. A dotted line of tiny flies shows the first part of the path
  (just the first third; the rest is skill). The previous shot's path stays faintly on screen.
- **Pad:** left stick aims, right trigger pulls back (how far = how hard), release fires. A taps the ability.
- **Sound:** the elastic creaks louder the further back it goes; release goes *THWANG*, then a fart that climbs in pitch
  with the speed.
- The camera eases from the sling to wherever the action is and pulls out to fit the whole fort while it settles.

---

## 9. Worlds and levels

Six worlds of 15 levels (90 in total), plus a boss level and a hidden bonus level each. A new turd, enemy or material
appears every three to four levels, so there is always something new. Details in [LEVELS.md](LEVELS.md).

| World | Name | Setting | Twist |
|---|---|---|---|
| 1 | **Bathroom Brawl** | A family bathroom: tiles, bath, shelves | The basics: bog roll, cardboard, soap, glass |
| 2 | **Festival Portaloo Mayhem** | A muddy festival, rows of portaloos | Mud slows anything that lands in it; portaloo doors swing on hinges; portaloos tip over |
| 3 | **Do It In The Woods** | A campsite at night | Darkness: things only light up near lanterns; tents fall on rope; the bear is watching |
| 4 | **Down The Pipes** | The sewers | Water flows; floating; currents; Runny Ronnie |
| 5 | **Number Two in Space** | A space station's zero-g toilet | Low and changing gravity; airlocks; turds that never stop |
| 6 | **The Royal Flush** | Lord Flushington's golden palace | Everything gold and porcelain; every enemy and trick at once |

---

## 10. The look and the sound

- **Look:** bright, round, cartoony 2D with thick outlines and big eyes. Turds are a warm chocolate-brown with a highlight:
  more "cute cake" than real. Fart clouds are a lurid cartoon green. Splats are drawn, not real.
- **Particles everywhere:** splats on every impact (brown blobs that stick a while), sparkly porcelain chips, unrolling paper
  streamers, soap bubbles, green fart puffs, flies that circle any turd that has stopped moving for 2 seconds.
- **Music:** jaunty tuba-and-kazoo XM tracks per world (an oom-pah bathroom polka, a festival stomp, a campfire banjo, sewer
  dub, space lounge, a pompous royal march). The music ducks under a big fart.
- **Sounds:** a library of farts (short squeak, wet one, tuba, the long one that won't stop), splats in three sizes,
  squeaks, porcelain crashes, toilet flushes, and the Squad's voices ("Eww!", "Gross!", "Not on the TILES!").

---

## 11. How Nexgen Redux does it

All of this is what the engine already does; no new engine features are needed to start.

| Game thing | Engine |
|---|---|
| Turds, blocks, enemies | Entities with `mass` and `friction`: rigid bodies, colliders `circle`, `box` and `polygon` |
| Levels | Scene files (`Scene::load`): groups, prefabs per material and enemy, particle styles, entities placed by hand |
| Ground, hills, bathtub curves | `chain` colliders |
| The slingshot band | `Scene::spring` from the turd to the sling while held, `unjoin` on release; or set `velocity` directly |
| Damage | `Scene::contact(a, b, at, normal, impulse)`: health goes down by impulse over a threshold per material |
| Glass and porcelain shattering | `engine:fracture.as` `shatter()`, pieces given a `lifetime` |
| Fart blast, Sticky Ricky's bang | `Scene::within(position, radius)` then `push()` away from the middle; `Scene::burst("fart", …)` |
| Sticky Ricky sticking | `Scene::weld(ricky, other, at)` on its first `onHit` |
| Floater, Mega Dump | Change `gravity` and `mass` in flight |
| Nuggets, kernels, rabbit droppings, Runny Ronnie | Spawn several small bodies at once from the parent's place and velocity |
| Soap on a rope, hanging fresheners, swinging doors, tents | `Scene::rope`, `Scene::hinge` (with limits) |
| Mud, water, currents | Sensors (colliders that only feel) that change `drag` and push |
| The woods at night | `Scene::ambient` dark, `light()` on lanterns and torches, occluders for shadows |
| Space world | `Scene::gravity` changed during a level |
| Camera follow and zoom | `Scene::camera(position, zoom)` |
| Splats, bubbles, paper, flies | Particle styles in the scene file, `Scene::burst`, `emit` |
| Music | XM per world |
| Farts and splats | WAVs, and `shared:sfx.as` for procedurally made squeaks so that each fart is a little different |
| Nuggets, streaks, cosmetics | `Save` |
| Daily Dump | A level made from today's date with `Random` from a seed |
| Platforms | Windows, Linux, macOS, Android (touch), original Xbox and Xbox 360 (pad) |

Physics budget: forts of up to about 60 bodies; with the 1500-particle limit on the original Xbox, splats cut down there.

---

## 12. Building it, in order

1. **Prototype (one screen):** the sling, Big Brown, bog roll and cardboard blocks, Scrubbies, damage by impulse, win and
   lose. Check that the throw *feels* good before anything else.
2. **Materials:** soap, glass and porcelain (shatter), sponge, bath bombs. Sounds per material.
3. **Turds 2–5** and their abilities.
4. **World 1** of 15 levels, nuggets and the score, the level select, saving.
5. **The juice:** particles, the splat-cam, slow motion, the end screen with the Bristol Score, music.
6. **Worlds 2–6,** one at a time, each with its new turds, enemies and gimmick.
7. **Daily Dump**, cosmetics, the comic panels, ports to the consoles and Android.

## 13. Being an original game

Angry Turds plays in the same *genre* as other slingshot physics games, but everything in it is its own: poops instead of
birds, cleaning products instead of animals, bathrooms instead of plains, its own characters, art, sounds, music,
abilities and levels. Nothing is to be copied from any other game's art, names, levels or sounds.
