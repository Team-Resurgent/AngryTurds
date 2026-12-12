<h1 align="center">Angry Turds</h1>

<p align="center"><b>Pull back the Y-fronts, aim, and let rip: a slapstick slingshot game running natively on Nexgen Redux</b></p>

<p align="center">
  <a href="https://discord.gg/VcdSfajQGK"><img src="https://img.shields.io/badge/chat-on%20discord-7289da.svg?logo=discord" alt="Discord"></a>
</p>

<p align="center">
  <a href="https://ko-fi.com/J3J7L5UMN"><img src="https://ko-fi.com/img/githubbutton_sm.svg" alt="ko-fi"></a>
  <a href="https://www.patreon.com/teamresurgent"><img src="https://img.shields.io/badge/Patreon-F96854?style=for-the-badge&logo=patreon&logoColor=white" alt="Patreon"></a>
</p>

<p align="center">
  <a href="https://github.com/Team-Resurgent/AngryTurds/releases/latest"><img src="docs/screenshots/title.png" alt="The title screen: the Angry Turds logo over a sunburst, Big Brown bouncing, the Nuggets, a Scrubbie and the golden turd" width="80%"></a>
</p>

<p align="center">
  <img src="docs/screenshots/play.png" alt="A turd splatting into a fort of bog roll" width="39%">
  <img src="docs/screenshots/banner.png" alt="The level banner sweeping in" width="39%">
</p>

A work in progress. Fling soft, squelchy, furious poops from a slingshot made of Y-fronts at the Sanitation Squad and
their forts of bog roll, cardboard and shelves. Every turd is a soft body that squashes as it lands and splats what it
hits. The game has an arcade title screen with attract mode, combos, a score that counts up, golden nuggets and your
Bristol Score. It runs on [Nexgen Redux](https://github.com/Team-Resurgent/NexgenRedux) and uses its 2D soft bodies,
physics, particles and sound. Every sound (farts, splats, the twang, "Ewww!", glass smashing, the flush, the flies) is
synthesised from models of how the real thing makes it, by `tools/make_sounds.py`, with no recordings; the music is twelve original XM tracks, one for each world plus the map, the bosses and the
ending. The game and all its art are original.

**Download:** the [latest build](https://github.com/Team-Resurgent/AngryTurds/releases/latest) has versions for Windows, Linux, macOS, Android, the web, Xbox One and Series, and the original Xbox, with how to run each. On Windows, unzip and run `nexgen.exe`.

**The game:** six worlds (the Bathroom, the Festival, the Woods, the Sewer, Space and the Palace), each with 15 levels,
a boss and a golden bonus level: 102 levels in all. There are eleven turds with their own tricks, the whole Cleaning
Squad, seventeen materials, a world map that keeps your stars and golden turds, and an ending.
[DESIGN.md](DESIGN.md) has the design and [LEVELS.md](LEVELS.md) the levels.

## Playing

- **Mouse or touch:** drag the turd back in the pants and let go. Click in flight for its trick.
- **Controller:** push the stick to pull back, A (or the right trigger) to let rip, A in flight for the trick. X or the
  left trigger starts the level again, B goes back to the map.
- **Keys:** the arrows pull back, Space to let rip and for the trick, R to start again, Escape for the map.
- Knock out several of the Squad with one turd for a combo: a **double**, **triple** or **mega flush**.

## Running it from a clone

The scripts are in `media/angryturds`: `title` is the title screen, `map` the world map, `main` the game, `ending` the
ending, and `shared` the art, lettering, sounds, music and levels they share. The levels are written by
`tools/make_levels.py`, the music by `tools/make_music.py` and the sounds by `tools/make_sounds.py`; `tools/check_levels.py` plays every level headless. Run it with an unpacked Nexgen release or an engine build of the version in `NEXGEN_VERSION`:

    py -3 tools/run.py --nexgen <folder with nexgen.exe and media/engine> -- --dev

With `--dev` each script reloads as it is saved. With `-- autoplay` the game aims and fires by itself. To record a
video of that (needs ffmpeg):

    py -3 <NexgenRedux>/engine/tools/record/record.py run/nexgen.exe footage/auto.mp4 60 --play -- autoplay

In the game, C shows the colliders and D shows the hardest hit, for tuning. The bubble lettering is drawn from strokes
in `shared/letters.as`, which `tools/make_letters.py` makes.
