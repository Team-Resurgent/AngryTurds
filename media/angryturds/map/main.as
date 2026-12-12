// Angry Turds: the world map. First the six worlds as cards on a carousel, each a little picture of where it is, with
// its toilet roll beside it unrolled a sheet per nugget; then, inside a world, its fifteen levels on a winding strip of
// bog roll, the boss at the end and the bonus level up in the corner. Big Brown hops from level to level as you choose.
//
// Worlds: left and right (or click a card, swipe, the wheel) to turn; accept or a click on the middle one to go in;
// cancel to the title. Levels: the arrows move between the buttons, accept or a click plays, cancel goes back to the
// worlds. The cursor is kept with Save as "mapWorld" and "mapLevel"; "mapInside" is 1 after a level is started from here,
// so that coming back opens that world's levels again, the cursor moved on to the next level if it was cleared.
//
// -- autoplay goes in and starts the first level still to clear after about three seconds. -- seed fills in some made-up
// progress to look at, and -- unseed forgets all of it; neither does anything otherwise.

#include "shared:noises.as"
#include "shared:art.as"
#include "shared:progress.as"

namespace MapData
{
    const array<string> Names = {
        "FIRST MOVEMENT", "ROLL CALL", "TISSUE ISSUE", "NUGGETS OF WISDOM", "SLIPPERY WHEN WET", "THE MEDICINE CABINET",
        "BATH TIME", "SKID ROW", "BRUSH WITH DEATH", "SPONGE BOB-BING", "HANGING BY A THREAD", "FIZZ BUZZ",
        "PORCELAIN THRONE", "THE SHOWER CURTAIN CALL", "PLUNGE INTO CHAOS",
        "SOMETHING IN THE AIR", "QUEUE JUMPERS", "MUD, GLORIOUS MUD", "DOOR'S LOCKED!", "GLOVE STORY", "STICK THE LANDING",
        "PINE FRESH", "MAIN STAGE", "WELLIES UP", "CROWD SURFING", "THE VIP LOO", "TENT CITY", "BIN THERE, DONE THAT",
        "THE BIG TIP", "ENCORE!",
        "FLOAT LIKE A BUTTERFLY", "LIGHTS OUT", "THE LONG DROP", "LOG JAM", "A-MAIZE-ING", "WIPE OUT", "LAKE PLACID",
        "SMORES WARS", "PITCHED BATTLE", "CANOE BELIEVE IT", "BEAR NECESSITIES", "UP THE CREEK", "TREEHOUSE THRONE",
        "RANGER DANGER", "CAMPFIRE STORIES",
        "MEGA MOVEMENT", "GO WITH THE FLOW", "U-BEND IT", "GRATE EXPECTATIONS", "RAT RACE", "THE BLOCKAGE",
        "VENT YOUR ANGER", "LEAKY PIPES", "FATBERG", "SLIME TIME", "WATERFALL", "PIPE DREAM", "RISING DAMP",
        "GRANDPA'S SPA", "FULL FLUSH",
        "HOUSTON, WE HAVE A POO-BLEM", "ZERO GRAVITY, ZERO DIGNITY", "AIRLOCK AND LOAD", "GRAVITY FLIPS", "SPACE JUNK",
        "BOOMERANG BUM-NUGGET", "ORBIT", "MOON UNIT", "DOCKING PROCEDURE", "SOLAR WIND", "THE BLACK HOLE", "SPACE WALK",
        "ASTEROID BELT", "RE-ENTRY", "LIFT OFF",
        "PALACE GATES", "THE GUARD CHANGES", "HALL OF MIRRORS", "THE CHANDELIER", "BALLROOM BLITZ", "BANQUET",
        "THE ROYAL BATHROOM", "THE MOAT", "CROWN JEWELS", "THE ROYAL GARDEN", "THE DUNGEON", "THE ROYAL PORTRAIT GALLERY",
        "THE THRONE ROOM", "THE GRAND STAIRCASE", "THE LAST WIPE" };
    const array<string> Bosses = { "CAPTAIN CISTERN", "MADAME POTPOURRI", "THE GRIZZLY PLUMBER", "SEWER CROC-O-CLEAN",
                                   "CAPTAIN ZERO-G", "LORD FLUSHINGTON" };
    const array<string> Bonuses = { "THE GOLDEN THRONE ROOM", "THE GOLD-PLATED PORTALOO", "GOLD RUSH LONG DROP",
                                    "THE GOLDEN FATBERG", "GOLD MOON LANDING", "THE SOLID GOLD FLUSH" };
    const array<string> Short = { "BATHROOM BRAWL", "FESTIVAL PORTALOO MAYHEM", "DO IT IN THE WOODS", "DOWN THE PIPES",
                                  "NUMBER TWO IN SPACE", "THE ROYAL FLUSH" };
}

// A bit of juice: a star, a scrap of confetti or a puff, flying and fading.
class Bit
{
    Vec2 at, v;
    float life = 1, full = 1, size = 6, spin = 0, turn = 0;
    Color color;
    int kind = 0;           // 0 a star, 1 confetti, 2 a puff
}

// Things drawn once into a picture and shown from it after: bubble lettering and small icons take many triangles,
// and a frame has room for only so many.
class Kept
{
    string key;
    Texture@ picture;
    float w, h, pad;
}

class MapScreen : Screen
{
    array<Kept@> kept;
    float Sharp = 1.5f;
    Texture@ backdrop;
    int backdropWorld = 0;
    int budget = 0;             // letters that may still be drawn into pictures this frame: too many at once and some are lost

    Kept@ find(const string &in key)
    {
        for (uint i = 0; i < kept.length(); i++) if (kept[i].key == key) return kept[i];
        return null;
    }

    void keep(Kept@ k)
    {
        kept.insertLast(k);
        if (kept.length() > 90) kept.removeAt(0);
    }

    string colorKey(const Color &in c)
    {
        return int(c.r * 255) + "," + int(c.g * 255) + "," + int(c.b * 255) + "," + int(c.a * 255);
    }

    // Bubble letters, as Art::letters draws them, from a picture made the first time.
    void word(Canvas@ c, const string &in text, float x, float y, float size, const Color &in fill, const Color &in light, Align align = AlignLeft)
    {
        string key = "w" + text + "|" + size + "|" + colorKey(fill) + "|" + colorKey(light);
        Kept@ k = find(key);
        float wide = Art::lettersWidth(text, size);
        if (k is null)
        {
            // Too much new this frame: it comes in the next.
            int cost = int(text.length());
            if (cost > budget && budget < 30) return;
            budget -= cost;
            @k = Kept();
            k.key = key;
            k.pad = size * 0.35f;
            k.w = wide + k.pad * 2;
            k.h = size + k.pad * 2;
            uint pw = uint(ceil(min(2040.0f, k.w * Sharp))), ph = uint(ceil(k.h * Sharp));
            @k.picture = Assets::picture(pw, ph);
            if (k.picture !is null)
            {
                c.push();
                if (c.beginPicture(k.picture, Color(0, 0, 0, 0)))
                {
                    c.scale(float(pw) / k.w, float(ph) / k.h);
                    Art::letters(c, text, k.pad, k.pad, size, fill, light, Art::Ink, AlignLeft);
                    c.endPicture();
                }
                else @k.picture = null;
                c.pop();
            }
            keep(k);
        }
        if (k.picture is null) { Art::letters(c, text, x, y, size, fill, light, Art::Ink, align); return; }
        float left = align == AlignCenter ? x - wide * 0.5f : align == AlignRight ? x - wide : x;
        c.image(k.picture, left - k.pad, y - k.pad, k.w, k.h);
    }

    // A small picture, drawn once at 32 across its middle: 0 a nugget, 1 a nugget's empty socket, 2 a golden turd,
    // 3 a padlock. Shown r across its middle at x, y.
    void icon(Canvas@ c, int which, float x, float y, float r)
    {
        string key = "i" + which;
        Kept@ k = find(key);
        if (k is null)
        {
            if (budget < 3) return;
            budget -= 3;
            @k = Kept();
            k.key = key;
            k.w = k.h = 96;
            @k.picture = Assets::picture(192, 192);
            if (k.picture !is null)
            {
                c.push();
                if (c.beginPicture(k.picture, Color(0, 0, 0, 0)))
                {
                    c.scale(2, 2);
                    drawIcon(c, which, 48, 48, 32);
                    c.endPicture();
                }
                else @k.picture = null;
                c.pop();
            }
            keep(k);
        }
        if (k.picture is null) { drawIcon(c, which, x, y, r); return; }
        float s = r / 32;
        c.image(k.picture, x - 48 * s, y - 48 * s, 96 * s, 96 * s);
    }

    void drawIcon(Canvas@ c, int which, float x, float y, float r)
    {
        if (which == 0) drawNugget(c, x, y, r, true);
        else if (which == 1) drawNugget(c, x, y, r, false);
        else if (which == 2) { c.push(); c.translate(x, y + r * 0.15f); Art::gold(c, r); c.pop(); }
        else drawPadlock(c, x, y, r * 1.6f);
    }

    Font@ pixel = Assets::font("shared:font/chunky.fnt", 24);
    Font@ tiny = Assets::font("shared:font/chunky.fnt", 14);
    Sound@ song = Assets::sound("shared:music/map.xm");

    float time = 0;
    int mode = 0;               // 0 the worlds, 1 a world's levels
    float modeTime = 0;
    int world = 1;              // the world chosen, 1 to 6
    float worldView = 1;        // where the carousel is turned to, easing after world
    int slot = 0;               // the level chosen, 0 to 16
    float iris = -1;            // between the worlds and the levels: 0 to 1 closing, 1 to 2 opening; below 0 not
    int irisTo = 0;
    float leaving = -1;         // flushed into the game, 0 to 1
    bool autoplay = false;
    int autoWorld = 1, autoSlot = 0;
    float shake = 0;            // a refusal: what was chosen shakes its head
    Vec2 tokenFrom, tokenTo;    // Big Brown, hopping between buttons
    float tokenT = 1, squash = 0;
    float tokenLook = 1;
    Vec2 lastMouse(-1, -1);
    float holdSwipe = 0;
    array<Bit@> bits;

    Samples@ blip, coin, deny, whoosh, flushing, pop, fanfare, tuneA, tuneB;
    Voice music, music2;
    bool musicOn = false, ownTune = false;

    // What has been done, read once.
    array<int> nugs, bests;
    array<bool> goldens, opens;
    array<int> pathOf;          // where along the path each level's button is
    array<Vec2> path;
    int totalNuggets = 0, totalScore = 0;

    void onEnter()
    {
        array<string>@ given = System::arguments;
        bool seed = false, unseed = false;
        for (uint i = 0; i < given.length(); i++)
        {
            autoplay = autoplay || given[i] == "autoplay";
            seed = seed || given[i] == "seed";
            unseed = unseed || given[i] == "unseed";
        }
        if (unseed) forget();
        if (seed) makeBelieve();
        readProgress();
        buildPath();

        // Back where the cursor was, or at the level last chosen.
        world = parseInt(Save::get("mapWorld", "" + Progress::chosenWorld()));
        slot = parseInt(Save::get("mapLevel", "" + Progress::chosenLevel()));
        if (world < 1 || world > Progress::Worlds || !Progress::worldOpen(world)) world = 1;
        if (slot < 0 || slot >= Progress::Slots) slot = 0;
        // Back from the level just played: straight into its world, on to the next level if that one was cleared.
        bool inside = Save::get("mapInside", "0") == "1";
        if (inside && world == Progress::chosenWorld() && slot == Progress::chosenLevel() && Progress::cleared(world, slot))
        {
            int toWorld = world, toLevel = slot;
            Progress::next(world, slot, toWorld, toLevel);
            if (toWorld == world && toLevel >= 0 && toLevel < Progress::Slots && Progress::open(world, toLevel)) slot = toLevel;
            else if (toWorld > world && Progress::worldOpen(toWorld)) { world = toWorld; slot = 0; inside = false; }
        }
        worldView = float(world);
        firstToPlay(autoWorld, autoSlot);
        if (autoplay) { world = autoWorld; worldView = float(world); inside = false; }
        if (inside) { mode = 1; backdropWorld = 0; }
        tokenFrom = tokenTo = slotPlace(slot);

        Samples@ quiet = Samples(64);
        @blip = @coin = @deny = @whoosh = @flushing = @pop = @fanfare = @tuneA = @tuneB = quiet;
        start(Coroutine(this.makeSounds));
        Input::wantsPointer = true;
    }

    // Sounds made a piece at a time, as each is a lot of sums.
    void makeSounds()
    {
        array<float> blipNotes = { 740 }, coinNotes = { 988, 1319 }, denyNotes = { 220, 165 }, upNotes = { 392, 523, 659, 784, 1047 };
        array<float> popNotes = { 523, 1047 }, fanNotes = { 523, 659, 784, 1047, 784, 1047 };
        @blip = Noises::tune(blipNotes, 0.04f, 0.05f, 0.25f); nextUpdate();
        @coin = Noises::tune(coinNotes, 0.07f, 0.3f, 0.5f); nextUpdate();
        @deny = Noises::tune(denyNotes, 0.1f, 0.18f, 0.3f); nextUpdate();
        @whoosh = Noises::tune(upNotes, 0.035f, 0.12f, 0.4f); nextUpdate();
        @pop = Noises::tune(popNotes, 0.03f, 0.06f, 0.2f); nextUpdate();
        @fanfare = Noises::tune(fanNotes, 0.08f, 0.35f, 0.5f); nextUpdate();
        @flushing = Noises::file("flush"); nextUpdate();
        // A strolling tune of its own, only wanted if the map's music hasn't come.
        if (!song.failed) return;
        array<float> tune = { 523.3f, 659.3f, 784, 659.3f, 698.5f, 880, 784, 0, 659.3f, 784, 1046.5f, 784, 880, 784, 659.3f, 0,
                              587.3f, 698.5f, 880, 698.5f, 784, 659.3f, 587.3f, 0, 523.3f, 587.3f, 659.3f, 587.3f, 523.3f, 392, 523.3f, 0 };
        for (uint i = 1; i < tune.length(); i++) if (tune[i] == 0) tune[i] = tune[i - 1];
        @tuneA = Noises::tune(tune, 0.16f, 0.16f, 0.25f); nextUpdate();
        array<float> low = { 130.8f, 196, 130.8f, 196, 174.6f, 220, 130.8f, 196, 146.8f, 220, 196, 246.9f, 130.8f, 196, 130.8f, 98 };
        @tuneB = Noises::tune(low, 0.32f, 0.32f, 0.5f); nextUpdate();
        ownTune = true;
    }

    // ------------------------------------------------------------------ progress

    void readProgress()
    {
        uint n = uint((Progress::Worlds + 1) * Progress::Slots);
        nugs.resize(n); bests.resize(n); goldens.resize(n); opens.resize(n);
        for (int w = 1; w <= Progress::Worlds; w++)
            for (int l = 0; l < Progress::Slots; l++)
            {
                uint k = uint(w * Progress::Slots + l);
                nugs[k] = Progress::nuggets(w, l);
                bests[k] = Progress::best(w, l);
                goldens[k] = Progress::foundGolden(w, l);
                opens[k] = Progress::open(w, l);
            }
        totalNuggets = Progress::totalNuggets();
        totalScore = Progress::totalScore();
    }

    int nug(int w, int l) { return nugs[uint(w * Progress::Slots + l)]; }
    bool isOpen(int w, int l) { return opens[uint(w * Progress::Slots + l)]; }
    bool golden(int w, int l) { return goldens[uint(w * Progress::Slots + l)]; }
    int bestOf(int w, int l) { return bests[uint(w * Progress::Slots + l)]; }

    int goldenCount(int w)
    {
        int n = 0;
        for (int l = 0; l < Progress::Levels; l++) if (golden(w, l)) n++;
        return n;
    }

    // The roll's nuggets: the fifteen levels and the boss, three each.
    int rollNuggets(int w)
    {
        int n = 0;
        for (int l = 0; l <= Progress::Boss; l++) n += nug(w, l) > 0 ? nug(w, l) : 0;
        return n;
    }

    int RollFull = 48;

    // The first level still to clear, in order; the one last chosen if all are.
    void firstToPlay(int &out w, int &out l)
    {
        for (int ww = 1; ww <= Progress::Worlds; ww++)
            for (int ll = 0; ll <= Progress::Bonus; ll++)
                if (isOpen(ww, ll) && nug(ww, ll) < 0) { w = ww; l = ll; return; }
        w = Progress::chosenWorld();
        l = Progress::chosenLevel();
    }

    // The next level to play in a world: the first open and not cleared; -1 if none.
    int nextIn(int w)
    {
        for (int l = 0; l <= Progress::Boss; l++) if (isOpen(w, l) && nug(w, l) < 0) return l;
        if (isOpen(w, Progress::Bonus) && nug(w, Progress::Bonus) < 0) return Progress::Bonus;
        return -1;
    }

    // -- seed: some made-up progress to look at: the first three worlds done (every Golden Turd found in the first),
    // and part of the fourth.
    void makeBelieve()
    {
        for (int w = 1; w <= 4; w++)
            for (int l = 0; l < Progress::Slots; l++)
            {
                if (w == 4 && l >= 9) break;
                if (l == Progress::Bonus && w != 1) continue;
                Progress::record(w, l, 1 + (l * 7 + w) % 3, 18000 + l * 3170 + w * 900);
                if (l < Progress::Levels && (w == 1 || (l + w) % 3 != 0)) Progress::markGolden(w, l);
            }
    }

    void forget()
    {
        for (int w = 1; w <= Progress::Worlds; w++) Progress::forget(w);
        Save::remove("mapWorld");
        Save::remove("mapLevel");
        Save::remove("mapInside");
    }

    // ------------------------------------------------------------------ the levels' places

    Vec2 slotPlace(int s)
    {
        if (s == Progress::Boss) return Vec2(1010, 440);
        if (s == Progress::Bonus) return Vec2(1010, 196);
        int row = s / 5, col = s % 5;
        if (row == 1) col = 4 - col;
        return Vec2(130 + float(col) * 170, 200 + float(row) * 145);
    }

    float slotRadius(int s)
    {
        return s == Progress::Boss ? 62.0f : s == Progress::Bonus ? 46.0f : 38.0f;
    }

    // The strip of bog roll from level 1 to the boss: rows joined by half circles, then a curve to the boss.
    void buildPath()
    {
        path.resize(0);
        for (int i = 0; i <= 20; i++) path.insertLast(Vec2(130 + float(i) * 34, 200));
        for (int i = 1; i < 12; i++) { float a = (-90 + float(i) * 15) * 3.14159f / 180; path.insertLast(Vec2(810 + cos(a) * 72.5f, 272.5f + sin(a) * 72.5f)); }
        for (int i = 0; i <= 20; i++) path.insertLast(Vec2(810 - float(i) * 34, 345));
        for (int i = 1; i < 12; i++) { float a = (270 - float(i) * 15) * 3.14159f / 180; path.insertLast(Vec2(130 + cos(a) * 72.5f, 417.5f + sin(a) * 72.5f)); }
        for (int i = 0; i <= 20; i++) path.insertLast(Vec2(130 + float(i) * 34, 490));
        Vec2 a(810, 490), m(940, 510), b(1010, 440);
        for (int i = 1; i <= 10; i++)
        {
            float t = float(i) / 10;
            path.insertLast(a * ((1 - t) * (1 - t)) + m * (2 * t * (1 - t)) + b * (t * t));
        }
        pathOf.resize(uint(Progress::Slots));
        for (int s = 0; s <= Progress::Boss; s++)
        {
            Vec2 p = slotPlace(s);
            float best = 1e9f;
            for (uint i = 0; i < path.length(); i++)
            {
                float d = (path[i] - p).length();
                if (d < best) { best = d; pathOf[uint(s)] = int(i); }
            }
        }
        pathOf[uint(Progress::Bonus)] = int(path.length()) - 1;
    }

    // ------------------------------------------------------------------ playing

    void update(float dt)
    {
        time += dt;
        modeTime += dt;
        shake = max(0.0f, shake - dt * 3);
        squash = max(0.0f, squash - dt * 5);
        worldView += (float(world) - worldView) * min(1.0f, dt * 10);
        if (tokenT < 1)
        {
            tokenT = min(1.0f, tokenT + dt / 0.28f);
            if (tokenT >= 1) { squash = 1; puff(tokenTo + Vec2(0, -slotRadius(slot) - 2), 5); }
        }
        updateBits(dt);
        updateMusic();

        if (leaving >= 0)
        {
            leaving += dt / 1.1f;
            if (leaving >= 1)
            {
                music.stop(); music2.stop();
                Screens::replace("main");
            }
            return;
        }
        if (iris >= 0)
        {
            iris += dt / 0.3f;
            if (iris >= 1 && mode != irisTo)
            {
                mode = irisTo;
                modeTime = 0;
                if (mode == 1) burst(Vec2(640, 360), 26, worldColor(world));
            }
            if (iris >= 2) iris = -1;
            return;
        }

        bool mouseMoved = Input::hasMouse && (Input::mouse - lastMouse).length() > 0.5f;
        lastMouse = Input::mouse;
        bool click = Input::mousePressed(0);
        bool go = Input::pressed("accept") || Input::pressed("fire") || Input::keyPressed("Space") || Input::keyPressed("Enter");
        bool back = Input::pressed("cancel") || Input::keyPressed("Escape") || Input::mousePressed(1);
        if (click && Input::hasMouse && backButton(Input::mouse)) back = true;

        if (mode == 0) updateWorlds(dt, go, back, click, mouseMoved);
        else updateLevels(dt, go, back, click, mouseMoved);
    }

    bool backButton(const Vec2 &in m)
    {
        return m.x >= 20 && m.x <= 150 && m.y >= 14 && m.y <= 70;
    }

    void updateWorlds(float dt, bool go, bool back, bool click, bool mouseMoved)
    {
        if (autoplay)
        {
            if (modeTime > 1.2f) enterWorld();
            return;
        }
        if (back && modeTime > 0.2f)
        {
            coin.play(0.4f);
            Save::set("mapWorld", "" + world);
            Save::set("mapInside", "0");
            music.stop(); music2.stop();
            Screens::replace("title");
            return;
        }
        int was = world;
        if (Input::repeated("left")) world--;
        if (Input::repeated("right")) world++;
        if (Input::wheel > 0 || Input::wheelAcross < 0) world--;
        if (Input::wheel < 0 || Input::wheelAcross > 0) world++;
        if (Input::swiped.x > 60) world--;
        if (Input::swiped.x < -60) world++;
        if (click)
        {
            Vec2 m = Input::mouse;
            if (m.x < 110 && m.y > 260 && m.y < 400) world--;
            else if (m.x > 1170 && m.y > 260 && m.y < 400) world++;
            else if (m.y > 170 && m.y < 500)
            {
                if (m.x > 410 && m.x < 870) go = true;
                else if (m.x <= 410) world--;
                else world++;
            }
        }
        world = world < 1 ? 1 : world > Progress::Worlds ? Progress::Worlds : world;
        if (world != was)
        {
            blip.play(0.45f, 0, 0.9f + 0.05f * float(world));
            Save::set("mapWorld", "" + world);
            return;
        }
        if (go && modeTime > 0.2f)
        {
            if (Progress::worldOpen(world)) enterWorld();
            else { deny.play(0.6f); shake = 1; }
        }
    }

    void enterWorld()
    {
        whoosh.play(0.55f);
        iris = 0;
        irisTo = 1;
        if (autoplay)
        {
            int target = autoWorld == world ? autoSlot : 0;
            slot = target >= Progress::Levels ? target : (target > 2 ? target - 2 : 0);
        }
        else
        {
            int saved = parseInt(Save::get("mapLevel", "-1"));
            int next = nextIn(world);
            slot = parseInt(Save::get("mapWorld", "0")) == world && saved >= 0 ? saved : (next >= 0 ? next : 0);
            if (slot < 0 || slot >= Progress::Slots) slot = 0;
        }
        tokenFrom = tokenTo = slotPlace(slot);
        tokenT = 1;
        Save::set("mapWorld", "" + world);
    }

    void updateLevels(float dt, bool go, bool back, bool click, bool mouseMoved)
    {
        if (autoplay)
        {
            // Hop along to the level to play, a button at a time, then go.
            int target = autoWorld == world ? autoSlot : 0;
            if (slot != target && tokenT >= 1 && modeTime > 0.5f)
            {
                int step = target > slot ? slot + 1 : slot - 1;
                if (target == Progress::Bonus) step = Progress::Bonus;
                choose(step);
            }
            if (slot == target && modeTime > 1.9f && tokenT >= 1) play();
            return;
        }
        if (back && modeTime > 0.15f)
        {
            pop.play(0.5f);
            iris = 0;
            irisTo = 0;
            Save::set("mapInside", "0");
            return;
        }
        Vec2 dir;
        if (Input::repeated("left")) dir = Vec2(-1, 0);
        else if (Input::repeated("right")) dir = Vec2(1, 0);
        else if (Input::repeated("up")) dir = Vec2(0, -1);
        else if (Input::repeated("down")) dir = Vec2(0, 1);
        if (dir.x != 0 || dir.y != 0)
        {
            int to = neighbour(slot, dir);
            if (to >= 0) choose(to);
        }
        Vec2 m = Input::mouse;
        int under = -1;
        for (int s = 0; s < Progress::Slots; s++)
            if ((slotPlace(s) - m).length() < slotRadius(s) + 10) under = s;
        if (mouseMoved && under >= 0 && under != slot) choose(under);
        if (click && Input::hasMouse)
        {
            // The arrows by the world's name.
            float half = Art::lettersWidth(MapData::Short[uint(world - 1)], 34) * 0.5f + 40;
            if (abs(m.y - 52) < 26 && abs(m.x - (640 - half)) < 26) { switchWorld(-1); return; }
            if (abs(m.y - 52) < 26 && abs(m.x - (640 + half)) < 26) { switchWorld(1); return; }
            if (under >= 0) { if (under != slot) choose(under); go = true; }
            if (m.x > 1000 && m.x < 1225 && m.y > 615 && m.y < 700) go = true;
        }
        if (go && modeTime > 0.15f)
        {
            if (isOpen(world, slot)) play();
            else { deny.play(0.6f); shake = 1; }
        }
    }

    void switchWorld(int by)
    {
        int to = world + by;
        if (to < 1 || to > Progress::Worlds || !Progress::worldOpen(to)) { deny.play(0.5f); shake = 1; return; }
        world = to;
        worldView = float(to);
        whoosh.play(0.4f);
        iris = 0;
        irisTo = 1;
        mode = 0;
        int next = nextIn(world);
        slot = next >= 0 ? next : 0;
        tokenFrom = tokenTo = slotPlace(slot);
        Save::set("mapWorld", "" + world);
    }

    // The button that way from this one: nearest along it, and not far off to the side.
    int neighbour(int from, const Vec2 &in dir)
    {
        Vec2 p = slotPlace(from);
        int best = -1;
        float bestScore = 1e9f;
        for (int s = 0; s < Progress::Slots; s++)
        {
            if (s == from) continue;
            Vec2 d = slotPlace(s) - p;
            float along = d.x * dir.x + d.y * dir.y;
            if (along < 20) continue;
            float side = abs(d.x * dir.y - d.y * dir.x);
            float score = along + side * 2.2f;
            if (score < bestScore) { bestScore = score; best = s; }
        }
        return best;
    }

    void choose(int s)
    {
        tokenFrom = tokenPlace();
        slot = s;
        tokenTo = slotPlace(s);
        tokenT = 0;
        if (tokenTo.x != tokenFrom.x) tokenLook = tokenTo.x > tokenFrom.x ? 1.0f : -1.0f;
        blip.play(0.4f, 0, isOpen(world, s) ? 1.0f + 0.03f * float(s % 5) : 0.7f);
        Save::set("mapWorld", "" + world);
        Save::set("mapLevel", "" + s);
    }

    void play()
    {
        Progress::choose(world, slot);
        Save::set("mapInside", "1");
        Save::set("mapWorld", "" + world);
        Save::set("mapLevel", "" + slot);
        fanfare.play(0.6f);
        flushing.play(0.8f);
        burst(slotPlace(slot), 40, Art::Gold);
        leaving = 0;
        if (musicOn) { music.fade(0, 0.9f); music2.fade(0, 0.9f); }
    }

    void updateMusic()
    {
        if (musicOn) return;
        if (song.ready && !song.failed)
        {
            music = song.playMusic(1.0f, 1.0f);
            musicOn = true;
        }
        else if (song.failed && ownTune)
        {
            music = tuneA.play(0.32f, 0, 1, true);
            music2 = tuneB.play(0.35f, 0, 1, true);
            musicOn = true;
        }
    }

    // ------------------------------------------------------------------ juice

    void burst(const Vec2 &in at, int count, const Color &in color)
    {
        for (int i = 0; i < count; i++)
        {
            Bit b;
            b.at = at;
            float a = random(0, 6.2832f), speed = random(150, 520);
            b.v = Vec2(cos(a) * speed, sin(a) * speed - 200);
            b.full = b.life = random(0.6f, 1.2f);
            b.kind = i % 3 == 0 ? 0 : 1;
            b.size = b.kind == 0 ? random(7, 13) : random(5, 9);
            b.spin = random(-500, 500);
            array<Color> colors = { Art::Gold, Art::Cream, Art::Plunger, color, Color(0.4f, 0.85f, 1) };
            b.color = b.kind == 0 ? Art::GoldLight : colors[uint(i) % colors.length()];
            bits.insertLast(b);
        }
    }

    void puff(const Vec2 &in at, int count)
    {
        for (int i = 0; i < count; i++)
        {
            Bit b;
            b.at = at + Vec2(random(-14, 14), 0);
            b.v = Vec2(random(-60, 60), random(-60, -10));
            b.full = b.life = random(0.3f, 0.5f);
            b.kind = 2;
            b.size = random(6, 11);
            b.color = Color(1, 1, 1, 0.7f);
            bits.insertLast(b);
        }
    }

    void updateBits(float dt)
    {
        for (int i = int(bits.length()) - 1; i >= 0; i--)
        {
            Bit@ b = bits[uint(i)];
            b.life -= dt;
            if (b.life <= 0) { bits.removeAt(uint(i)); continue; }
            if (b.kind != 2) b.v.y += 900 * dt;
            b.v = b.v * (1 - dt * (b.kind == 1 ? 1.6f : 0.6f));
            b.at += b.v * dt;
            b.turn += b.spin * dt;
        }
    }

    void drawBits(Canvas@ c)
    {
        for (uint i = 0; i < bits.length(); i++)
        {
            Bit@ b = bits[i];
            float f = b.life / b.full;
            Color col = b.color;
            col.a *= min(1.0f, f * 2);
            if (b.kind == 0) Art::sparkle(c, b.at.x, b.at.y, b.size * (0.5f + f * 0.5f), col);
            else if (b.kind == 1)
            {
                c.push();
                c.translate(b.at.x, b.at.y);
                c.rotate(b.turn);
                c.scale(1, abs(sin(b.turn * 0.05f)) + 0.2f);
                c.rect(-b.size * 0.5f, -b.size * 0.35f, b.size, b.size * 0.7f, col);
                c.pop();
            }
            else c.circle(b.at.x, b.at.y, b.size * (1.6f - f * 0.6f), col);
        }
    }

    Vec2 tokenPlace()
    {
        float t = smooth(tokenT);
        Vec2 p = tokenFrom + (tokenTo - tokenFrom) * t;
        return p;
    }

    // ------------------------------------------------------------------ drawing

    void draw(Canvas@ c)
    {
        c.design(1280, 720);
        budget = 30;
        c.push();
        if (leaving >= 0)
        {
            float t = leaving * leaving;
            Vec2 at = slotPlace(slot);
            c.rect(0, 0, 1280, 720, Color(0.05f, 0.12f, 0.2f));
            c.translate(at.x, at.y);
            c.rotate(t * 540);
            c.scale(1 - t * 0.98f, 1 - t * 0.98f);
            c.translate(-at.x, -at.y);
        }
        if (mode == 0) drawWorlds(c);
        else drawLevels(c);
        drawBits(c);
        c.pop();
        if (leaving >= 0) swirl(c);
        Art::vignette(c, 0.35f);
        if (iris >= 0) drawIris(c);
        if (time < 0.3f) c.rect(0, 0, 1280, 720, Color(0.03f, 0.06f, 0.1f, 1 - time / 0.3f));
    }

    void drawIris(Canvas@ c)
    {
        float t = iris < 1 ? 1 - smooth(iris) : smooth(iris - 1);
        float r = 30 + 820 * t;
        Vec2 at = iris < 1 && mode == 0 ? Vec2(640, 330) : Vec2(640, 360);
        if (iris < 1 && mode == 1) at = slotPlace(slot);
        c.mask();
        c.circle(at.x, at.y, r, White);
        c.masked(false);
        c.rect(0, 0, 1280, 720, Color(0.06f, 0.04f, 0.03f));
        c.unmask();
        c.ring(at.x, at.y, r, 10, Art::Ink);
        c.ring(at.x, at.y, r + 6, 4, Art::Gold);
    }

    void swirl(Canvas@ c)
    {
        float t = leaving;
        Vec2 at = slotPlace(slot);
        for (int k = 0; k < 14; k++)
        {
            float a0 = time * 400 + float(k) * 360 / 14;
            c.arc(at.x, at.y, 120 + float(k % 4) * 110 + t * 300, 20 + t * 40, a0, a0 + 70, Color(0.4f, 0.75f, 0.95f, 0.5f * t));
        }
        c.circle(at.x, at.y, 1500 * t * t, Color(0.03f, 0.06f, 0.1f, t * t));
    }

    // ------------------------------------------------------------------ the worlds

    Color worldColor(int w)
    {
        array<Color> colors = { Color(0.3f, 0.7f, 0.9f), Color(0.98f, 0.55f, 0.2f), Color(0.3f, 0.62f, 0.35f),
                                Color(0.55f, 0.8f, 0.15f), Color(0.6f, 0.45f, 0.95f), Color(0.88f, 0.2f, 0.3f) };
        return colors[uint(clamp(w, 1, 6) - 1)];
    }

    Color mix(const Color &in a, const Color &in b, float t)
    {
        return Color(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t);
    }

    Color skyTop(int w)
    {
        array<Color> colors = { Color(0.55f, 0.85f, 0.98f), Color(1, 0.62f, 0.38f), Color(0.1f, 0.14f, 0.32f),
                                Color(0.16f, 0.24f, 0.16f), Color(0.12f, 0.06f, 0.25f), Color(0.55f, 0.12f, 0.25f) };
        return colors[uint(clamp(w, 1, 6) - 1)];
    }

    Color skyBottom(int w)
    {
        array<Color> colors = { Color(0.85f, 0.97f, 1), Color(1, 0.85f, 0.5f), Color(0.25f, 0.3f, 0.55f),
                                Color(0.35f, 0.5f, 0.25f), Color(0.3f, 0.15f, 0.45f), Color(0.95f, 0.75f, 0.35f) };
        return colors[uint(clamp(w, 1, 6) - 1)];
    }

    void drawWorlds(Canvas@ c)
    {
        int a = int(floor(worldView));
        if (a < 1) a = 1;
        if (a > 6) a = 6;
        int b = a < 6 ? a + 1 : 6;
        float f = worldView - floor(worldView);
        c.gradient(0, 0, 1280, 720, mix(skyTop(a), skyTop(b), f), mix(skyBottom(a), skyBottom(b), f));
        Color ray = mix(skyBottom(a), skyBottom(b), f);
        ray.a = 0.35f;
        Art::sunburst(c, 640, 330, 1100, 18, time * 5, ray, Color(1, 1, 1, 0));
        // Clouds of bubbles drifting up behind.
        for (int k = 0; k < 14; k++)
        {
            float u = fraction(time * 0.05f + float(k) * 0.137f);
            float x = fraction(float(k) * 0.381f) * 1280 + sin(time + float(k)) * 20;
            c.ring(x, 760 - u * 820, 8 + float(k % 4) * 5, 2.5f, Color(1, 1, 1, 0.35f * sin(u * 3.14159f)));
        }
        // The cards: far ones first.
        array<int> order;
        for (int w = 1; w <= 6; w++) order.insertLast(w);
        for (uint i = 0; i < order.length(); i++)
            for (uint j = i + 1; j < order.length(); j++)
                if (abs(float(order[j]) - worldView) > abs(float(order[i]) - worldView)) { int t = order[i]; order[i] = order[j]; order[j] = t; }
        for (uint i = 0; i < order.length(); i++)
        {
            int w = order[i];
            float d = float(w) - worldView;
            if (abs(d) > 1.6f) continue;
            float s = 1 - 0.32f * min(1.0f, abs(d));
            float x = 640 + d * 430 - (abs(d) > 1 ? d / abs(d) * (abs(d) - 1) * 150 : 0.0f);
            float bob = sin(time * 1.6f + float(w)) * 4;
            float wobble = w == world && shake > 0 ? sin(time * 60) * 10 * shake : 0.0f;
            card(c, w, x + wobble, 335 + bob + (1 - s) * 30, s, abs(d) < 0.5f);
        }
        // Arrows to turn.
        float pulse = 1 + 0.1f * sin(time * 6);
        if (world > 1) arrow(c, 62, 335, -1, pulse);
        if (world < 6) arrow(c, 1218, 335, 1, pulse);
        // Under the card: its name and how it's going.
        string name = MapData::Short[uint(world - 1)];
        float size = min(44.0f, 1000 / (Art::lettersWidth(name, 10) / 10));
        Color accent = worldColor(world);
        bool open = Progress::worldOpen(world);
        word(c, name, 640, 516, size, open ? Art::Cream : Color(0.7f, 0.72f, 0.78f), Color(1, 1, 1), AlignCenter);
        if (open)
        {
            float y = 578;
            string ns = rollNuggets(world) + "/" + RollFull;
            string gs = goldenCount(world) + "/15";
            float wN = pixel.measure(ns).x, wG = pixel.measure(gs).x;
            float total = 34 + wN + 50 + 34 + wG;
            float x = 640 - total * 0.5f;
            nugget(c, x + 12, y + 12, 13, true);
            Art::pixels(c, pixel, ns, x + 32, y, Art::Cream, AlignLeft, 2);
            icon(c, 2, x + 32 + wN + 50 + 14, y + 14, 13);
            Art::pixels(c, pixel, gs, x + 32 + wN + 50 + 34, y, Art::Gold, AlignLeft, 2);
        }
        else
            Art::pixels(c, pixel, "BEAT THE BOSS OF WORLD " + (world - 1), 640, 578, Color(1, 0.55f, 0.5f), AlignCenter, 2);
        // A dot for each world.
        for (int w = 1; w <= 6; w++)
        {
            float x = 640 + (float(w) - 3.5f) * 34;
            bool here = w == world;
            c.circle(x, 626, here ? 11.0f : 8.0f, Art::Ink);
            c.circle(x, 626, here ? 8.0f : 5.5f, here ? Art::Gold : (Progress::worldOpen(w) ? Art::Cream : Color(0.45f, 0.45f, 0.5f)));
        }
        // The button.
        string say = open ? (Input::usingPad ? "PRESS A" : (Input::hasMouse ? "CLICK TO GO IN" : "PRESS ENTER")) : "LOCKED";
        pill(c, 640, 674, say, open ? Color(0.2f, 0.6f, 0.25f) : Color(0.4f, 0.4f, 0.45f), open ? 1 + 0.05f * sin(time * 6) : 1.0f, 34);
        header(c, "CHOOSE A WORLD");
    }

    void arrow(Canvas@ c, float x, float y, float side, float pulse)
    {
        c.push();
        c.translate(x, y);
        c.scale(pulse * side, pulse);
        array<Vec2> outer = { Vec2(-22, -38), Vec2(26, 0), Vec2(-22, 38) };
        array<Vec2> inner = { Vec2(-15, -26), Vec2(15, 0), Vec2(-15, 26) };
        c.circle(0, 0, 44, Color(0, 0, 0, 0.25f));
        c.polygon(outer, Art::Ink);
        c.polygon(inner, Art::Cream);
        c.pop();
    }

    // A rounded button of words.
    void pill(Canvas@ c, float x, float y, const string &in say, const Color &in face, float pulse, float size)
    {
        float w = Art::lettersWidth(say, size) + 60;
        float h = size + 24;
        c.push();
        c.translate(x, y);
        c.scale(pulse, pulse);
        c.roundRect(-w * 0.5f + 4, -h * 0.5f + 6, w, h, h * 0.5f, Color(0, 0, 0, 0.3f));
        c.roundRect(-w * 0.5f - 4, -h * 0.5f - 4, w + 8, h + 8, h * 0.5f + 4, Art::Ink);
        c.roundRect(-w * 0.5f, -h * 0.5f, w, h, h * 0.5f, face);
        c.roundRect(-w * 0.5f + 10, -h * 0.5f + 4, w - 20, h * 0.36f, h * 0.18f, Color(1, 1, 1, 0.22f));
        word(c, say, 0, -size * 0.5f, size, Art::Cream, Color(1, 1, 1), AlignCenter);
        c.pop();
    }

    // The strip along the top: back, a title, and all the nuggets and score so far.
    void header(Canvas@ c, const string &in title)
    {
        c.gradient(0, 0, 1280, 86, Color(0.08f, 0.04f, 0.02f, 0.75f), Color(0.08f, 0.04f, 0.02f, 0.45f));
        c.rect(0, 84, 1280, 4, Art::Ink);
        // Back.
        bool hot = Input::hasMouse && backButton(Input::mouse);
        c.roundRect(22, 18, 128, 52, 26, Art::Ink);
        c.roundRect(25, 21, 122, 46, 23, hot ? Art::PlungerLight : Art::Plunger);
        c.roundRect(33, 24, 106, 14, 7, Color(1, 1, 1, 0.25f));
        array<Vec2> tri = { Vec2(52, 32), Vec2(52, 56), Vec2(36, 44) };
        c.polygon(tri, Art::Cream);
        word(c, "BACK", 98, 32, 24, Art::Cream, Color(1, 1, 1), AlignCenter);
        if (title.length() > 0) word(c, title, 640, 22, 40, Art::Gold, Art::GoldLight, AlignCenter);
        // The totals.
        string ns = "" + totalNuggets;
        nugget(c, 1258 - pixel.measure(ns).x - 26, 30, 13, true);
        Art::pixels(c, pixel, ns, 1258, 18, Art::Gold, AlignRight, 2);
        Art::pixels(c, tiny, "SCORE " + commas(totalScore), 1258, 54, Art::Cream, AlignRight, 2);
    }

    string commas(int n)
    {
        string digits = "" + n;
        string result = "";
        int count = 0;
        for (int i = int(digits.length()) - 1; i >= 0; i--)
        {
            result = digits.substr(uint(i), 1) + result;
            count++;
            if (count % 3 == 0 && i > 0) result = "," + result;
        }
        return result;
    }

    // A golden nugget, or the dark socket for one not yet won.
    void nugget(Canvas@ c, float x, float y, float r, bool won)
    {
        icon(c, won ? 0 : 1, x, y, r);
    }

    void drawNugget(Canvas@ c, float x, float y, float r, bool won)
    {
        if (!won)
        {
            c.circle(x, y, r + 2, Art::Ink);
            c.circle(x, y, r - 1, Color(0.18f, 0.12f, 0.1f));
            c.circle(x - r * 0.2f, y - r * 0.25f, r * 0.35f, Color(1, 1, 1, 0.08f));
            return;
        }
        array<Vec2> lump = { Vec2(x - r, y + r * 0.2f), Vec2(x - r * 0.75f, y - r * 0.6f), Vec2(x - r * 0.1f, y - r),
                             Vec2(x + r * 0.7f, y - r * 0.7f), Vec2(x + r, y + r * 0.1f), Vec2(x + r * 0.6f, y + r * 0.85f),
                             Vec2(x - r * 0.5f, y + r * 0.9f) };
        array<Vec2> edge;
        for (uint i = 0; i < lump.length(); i++)
        {
            Vec2 d = lump[i] - Vec2(x, y);
            edge.insertLast(lump[i] + d * (2.5f / r));
        }
        c.polygon(edge, Art::Ink);
        c.polygon(lump, Art::Gold);
        c.circle(x + r * 0.15f, y + r * 0.3f, r * 0.45f, Art::GoldDark);
        c.circle(x + r * 0.05f, y + r * 0.15f, r * 0.45f, Art::Gold);
        c.circle(x - r * 0.35f, y - r * 0.35f, r * 0.28f, Art::GoldLight);
    }

    void padlock(Canvas@ c, float x, float y, float s)
    {
        icon(c, 3, x, y, s / 1.6f);
    }

    void drawPadlock(Canvas@ c, float x, float y, float s)
    {
        c.arc(x, y - s * 0.3f, s * 0.38f, s * 0.24f, 180, 360, Art::Ink);
        c.arc(x, y - s * 0.3f, s * 0.38f, s * 0.12f, 180, 360, Color(0.75f, 0.78f, 0.82f));
        c.rect(x - s * 0.5f, y - s * 0.32f, s * 0.12f, s * 0.2f, Art::Ink);
        c.rect(x + s * 0.38f, y - s * 0.32f, s * 0.12f, s * 0.2f, Art::Ink);
        c.roundRect(x - s * 0.62f, y - s * 0.22f, s * 1.24f, s * 0.95f, s * 0.18f, Art::Ink);
        c.roundRect(x - s * 0.53f, y - s * 0.14f, s * 1.06f, s * 0.8f, s * 0.13f, Color(0.95f, 0.72f, 0.2f));
        c.roundRect(x - s * 0.45f, y - s * 0.1f, s * 0.9f, s * 0.18f, s * 0.08f, Color(1, 0.9f, 0.55f));
        c.circle(x, y + s * 0.22f, s * 0.13f, Art::Ink);
        c.rect(x - s * 0.05f, y + s * 0.22f, s * 0.1f, s * 0.26f, Art::Ink);
    }

    // A world as a card: its picture in a frame, its roll of paper hanging off the side.
    void card(Canvas@ c, int w, float x, float y, float s, bool focus)
    {
        bool open = Progress::worldOpen(w);
        float W = 440, H = 300;
        c.push();
        c.translate(x, y);
        c.scale(s, s);
        if (focus)
        {
            c.glow(0, 0, 340, Color(1, 0.95f, 0.7f, 0.35f));
        }
        c.roundRect(-W * 0.5f + 8, -H * 0.5f + 14, W, H, 30, Color(0, 0, 0, 0.35f));
        c.roundRect(-W * 0.5f - 5, -H * 0.5f - 5, W + 10, H + 10, 32, Art::Ink);
        c.roundRect(-W * 0.5f, -H * 0.5f, W, H, 28, open ? worldColor(w) : Color(0.45f, 0.45f, 0.5f));
        c.roundRect(-W * 0.5f + 6, -H * 0.5f + 4, W - 12, 16, 8, Color(1, 1, 1, 0.25f));
        c.roundRect(-W * 0.5f + 12, -H * 0.5f + 12, W - 24, H - 24, 20, Art::Ink);
        c.mask();
        c.roundRect(-W * 0.5f + 15, -H * 0.5f + 15, W - 30, H - 30, 18, White);
        c.masked(true);
        c.push();
        c.translate(-W * 0.5f + 15, -H * 0.5f + 15);
        c.scale((W - 30) / 400, (W - 30) / 400);
        scene(c, w);
        c.pop();
        if (!open)
        {
            c.rect(-W * 0.5f, -H * 0.5f, W, H, Color(0.12f, 0.12f, 0.18f, 0.72f));
            // Chains across it.
            for (int k = 0; k < 2; k++)
            {
                float side = k == 0 ? 1.0f : -1.0f;
                c.line(-250, -side * 135, 250, side * 135, 16, Art::Ink);
                c.line(-250, -side * 135, 250, side * 135, 9, Color(0.55f, 0.57f, 0.62f));
                c.push();
                c.rotate(side * 28.4f);
                for (int i = -10; i <= 10; i++)
                    c.rect(float(i) * 27 - 8, -2, 16, 4, Color(0.85f, 0.87f, 0.92f));
                c.pop();
            }
        }
        c.gradient(-W * 0.5f, -H * 0.5f, W, H * 0.4f, Color(1, 1, 1, 0.12f), Color(1, 1, 1, 0));
        c.unmask();
        // Its number in a badge.
        c.circle(-W * 0.5f + 34, -H * 0.5f + 34, 30, Art::Ink);
        c.circle(-W * 0.5f + 34, -H * 0.5f + 34, 25, open ? Art::Gold : Color(0.6f, 0.6f, 0.65f));
        word(c, "" + w, -W * 0.5f + 34, -H * 0.5f + 19, 30, Art::Cream, Color(1, 1, 1), AlignCenter);
        if (!open)
        {
            float wob = w == world ? sin(time * 50) * 8 * shake : 0.0f;
            c.push();
            c.translate(wob, 0);
            c.rotate(sin(time * 2) * 4 + wob);
            padlock(c, 0, -10, 90);
            c.pop();
            Art::pixels(c, tiny, "BEAT THE BOSS OF WORLD " + (w - 1), 0, 92, Color(1, 0.8f, 0.75f), AlignCenter, 2);
        }
        else
        {
            float frac = float(min(rollNuggets(w), RollFull)) / float(RollFull);
            roll(c, W * 0.5f + 30, -H * 0.5f + 18, 0.75f, frac, false);
            if (Progress::cleared(w, Progress::Boss)) stamp(c, W * 0.5f - 80, H * 0.5f - 50);
            // Big Brown, ready, on top of the world in front.
            if (focus)
            {
                float hop = abs(sin(time * 4.5f)) * 22;
                float land = 1 - min(1.0f, abs(sin(time * 4.5f)) * 4);
                c.ellipse(-W * 0.5f + 110, -H * 0.5f - 2, 30 - hop * 0.3f, 6, Color(0, 0, 0, 0.3f));
                c.push();
                c.translate(-W * 0.5f + 110, -H * 0.5f - 2 - hop);
                c.scale(1 + land * 0.15f, 1 - land * 0.15f);
                Art::turd(c, Vec2(0, -30), sin(time * 3) * 5, 32, BigBrown, 0.6f, Vec2(1, 0.3f), time);
                c.pop();
            }
        }
        c.pop();
    }

    // "COMPLETE!" stamped across a corner.
    void stamp(Canvas@ c, float x, float y)
    {
        c.push();
        c.translate(x, y);
        c.rotate(-14);
        c.roundRect(-82, -22, 164, 44, 10, Art::Ink);
        c.roundRect(-77, -17, 154, 34, 7, Color(0.2f, 0.65f, 0.25f));
        word(c, "COMPLETE!", 0, -12, 24, Art::Cream, Color(1, 1, 1), AlignCenter);
        c.pop();
    }

    // The Unroll: a toilet roll on its holder, a sheet hanging from it the longer the more nuggets; the roll itself
    // thinner as it goes. Full, the world is done.
    void roll(Canvas@ c, float x, float y, float s, float frac, bool big)
    {
        float r = (40 - 20 * frac) * s;
        float length = (big ? 410.0f : 300.0f) * s * frac;
        float sheet = 56 * s;
        // The holder.
        c.roundRect(x - 50 * s, y - 10 * s, 100 * s, 20 * s, 10 * s, Art::Ink);
        c.roundRect(x - 46 * s, y - 6 * s, 92 * s, 12 * s, 6 * s, Color(0.8f, 0.82f, 0.86f));
        // The sheet, hanging down from the front of the roll with a little sway.
        float sway = sin(time * 1.7f) * 4 * s * frac;
        if (length > 2)
        {
            array<Vec2> paper = { Vec2(x - sheet * 0.5f, y + r * 0.6f), Vec2(x + sheet * 0.5f, y + r * 0.6f) };
            int teeth = 6;
            for (int i = 0; i <= teeth; i++)
            {
                float u = float(i) / float(teeth);
                float ex = x + sheet * 0.5f - u * sheet + sway;
                paper.insertLast(Vec2(ex, y + r * 0.6f + length + (i % 2 == 0 ? 0.0f : 5 * s)));
            }
            array<Vec2> edge;
            for (uint i = 0; i < paper.length(); i++) edge.insertLast(paper[i]);
            c.polygonLine(edge, 5 * s, Art::Ink);
            c.polygon(paper, Art::Cream);
            // Perforations, and a little pattern.
            for (float py = y + r * 0.6f + 34 * s; py < y + r * 0.6f + length - 6 * s; py += 34 * s)
            {
                float k = (py - y) / max(1.0f, length + r) * sway;
                for (int d = 0; d < 7; d++)
                    c.rect(x - sheet * 0.42f + float(d) * sheet * 0.13f + k, py, sheet * 0.07f, 2 * s, Color(0.7f, 0.65f, 0.55f));
                c.circle(x + k, py - 17 * s, 3.5f * s, Color(0.85f, 0.75f, 0.6f, 0.6f));
            }
        }
        // The roll.
        c.circle(x, y, r + 3 * s, Art::Ink);
        c.circle(x, y, r, Art::Cream);
        c.arc(x, y, r * 0.75f, 2 * s, 200, 290, Color(1, 1, 1));
        c.circle(x, y, 14 * s, Art::Ink);
        c.circle(x, y, 11 * s, Color(0.7f, 0.52f, 0.32f));
        c.circle(x, y, 5 * s, Color(0.3f, 0.2f, 0.12f));
        if (frac >= 1)
        {
            Art::sparkle(c, x + r + 10 * s, y + length * 0.3f, (10 + 6 * sin(time * 6)) * s, Color(1, 1, 0.8f));
            Art::sparkle(c, x - r - 6 * s, y + length * 0.7f, (8 + 5 * sin(time * 5 + 1)) * s, Color(1, 1, 0.8f));
        }
    }

    // ------------------------------------------------------------------ inside a world

    void drawLevels(Canvas@ c)
    {
        // The world, big and soft behind.
        if (backdropWorld != world)
        {
            backdropWorld = world;
            budget = 0;
            @backdrop = Assets::picture(1280, 720);
            c.push();
            if (backdrop !is null && c.beginPicture(backdrop, Color(0, 0, 0, 1)))
            {
                c.translate(0, -60);
                c.scale(3.2f, 3.2f);
                scene(c, world);
                c.endPicture();
            }
            else @backdrop = null;
            c.pop();
        }
        if (backdrop !is null) c.image(backdrop, 0, 0, 1280, 720);
        else
        {
            c.push();
            c.translate(0, -60);
            c.scale(3.2f, 3.2f);
            scene(c, world);
            c.pop();
        }
        c.blur(5);
        Color tint = skyTop(world);
        c.rect(0, 0, 1280, 720, Color(tint.r * 0.35f, tint.g * 0.35f, tint.b * 0.35f, 0.55f));
        int next = nextIn(world);
        drawPath(c, next);
        // The dotted way up to the bonus.
        Vec2 a = slotPlace(Progress::Boss), b = slotPlace(Progress::Bonus);
        bool bonusOpen = isOpen(world, Progress::Bonus);
        for (int i = 1; i < 9; i++)
        {
            float t = float(i) / 9;
            Vec2 p = a + (b - a) * t;
            c.circle(p.x, p.y, 6, Art::Ink);
            c.circle(p.x, p.y, 4, bonusOpen ? Art::Gold : Color(0.8f, 0.8f, 0.85f, 0.6f));
        }
        for (int s = 0; s < Progress::Slots; s++) button(c, s, s == next);
        drawToken(c);
        float frac = float(min(rollNuggets(world), RollFull)) / float(RollFull);
        roll(c, 1194, 130, 1, frac, true);
        float under = 130 + (40 - 20 * frac) * 0.6f + 410 * frac + 16;
        Art::pixels(c, tiny, rollNuggets(world) + "/" + RollFull, 1194, under, Art::Cream, AlignCenter, 2);
        if (frac >= 1) Art::pixels(c, tiny, "COMPLETE!", 1194, under + 20, Art::Gold, AlignCenter, 2);
        header(c, "");
        // The world's name, with arrows to the next.
        string name = MapData::Short[uint(world - 1)];
        Art::pixels(c, tiny, "WORLD " + world, 640, 6, Art::Gold, AlignCenter, 2);
        word(c, name, 640, 30, 34, Art::Cream, Color(1, 1, 1), AlignCenter);
        float half = Art::lettersWidth(name, 34) * 0.5f + 40;
        if (world > 1) smallArrow(c, 640 - half, 52, -1, Progress::worldOpen(world - 1));
        if (world < 6) smallArrow(c, 640 + half, 52, 1, Progress::worldOpen(world + 1));
        info(c);
    }

    void smallArrow(Canvas@ c, float x, float y, float side, bool open)
    {
        c.push();
        c.translate(x, y);
        c.scale(side, 1);
        array<Vec2> outer = { Vec2(-12, -18), Vec2(14, 0), Vec2(-12, 18) };
        array<Vec2> inner = { Vec2(-7, -10), Vec2(6, 0), Vec2(-7, 10) };
        c.polygon(outer, Art::Ink);
        c.polygon(inner, open ? Art::Cream : Color(0.5f, 0.5f, 0.55f));
        c.pop();
    }

    // The strip of bog roll the levels sit on; the part already travelled dotted with little nuggets.
    void drawPath(Canvas@ c, int next)
    {
        c.polyline(path, 34, Color(0, 0, 0, 0.25f));
        c.polyline(path, 30, Art::Ink);
        c.polyline(path, 23, Color(0.95f, 0.92f, 0.84f));
        // The perforations across it.
        for (uint i = 1; i + 1 < path.length(); i += 2)
        {
            Vec2 d = path[i + 1] - path[i - 1];
            float l = d.length();
            if (l < 0.01f) continue;
            Vec2 n(-d.y / l, d.x / l);
            for (int k = -2; k <= 2; k++)
            {
                Vec2 p = path[i] + n * (float(k) * 4.2f);
                c.rect(p.x - 1.2f, p.y - 1.2f, 2.4f, 2.4f, Color(0.65f, 0.6f, 0.5f));
            }
        }
        // How far you've got.
        int reached = !isOpen(world, 0) ? 0 : next < 0 || next == Progress::Bonus ? int(path.length()) - 1 : pathOf[uint(next)];
        // A brown stripe down the middle of the strip as far as you've got, like a... well.
        if (reached > 0)
        {
            array<Vec2> done;
            for (int i = 0; i <= reached; i++) done.insertLast(path[uint(i)]);
            c.polyline(done, 11, Art::PooDark);
            c.polyline(done, 7, Art::Poo);
        }
        // And footprints of little nuggets marching along it.
        float march = fraction(time * 0.8f) * 2;
        for (int i = 0; i + 2 < reached; i += 2)
        {
            Vec2 p = path[uint(i)] + (path[uint(i + 2)] - path[uint(i)]) * (march * 0.5f);
            bool clear = true;
            for (int s = 0; s <= Progress::Boss && clear; s++) if ((slotPlace(s) - p).length() < slotRadius(s) + 8) clear = false;
            if (!clear) continue;
            c.circle(p.x, p.y, 4, Art::Ink);
            c.circle(p.x, p.y, 2.6f, Art::PooLight);
        }
    }

    void button(Canvas@ c, int s, bool isNext)
    {
        Vec2 p = slotPlace(s);
        float r = slotRadius(s);
        bool open = isOpen(world, s);
        int n = nug(world, s);
        bool chosen = s == slot;
        float pop = chosen ? 1.12f : 1.0f;
        if (isNext) pop *= 1 + 0.06f * sin(time * 7);
        float wob = chosen && shake > 0 ? sin(time * 60) * 7 * shake : 0.0f;
        // Each pops in on its own as the world opens.
        float appear = clamp((modeTime - 0.05f - float(s) * 0.03f) / 0.3f, 0, 1);
        if (appear <= 0) return;
        float back = appear < 1 ? 1 + sin(appear * 3.14159f) * 0.25f : 1.0f;
        c.push();
        c.translate(p.x + wob, p.y);
        c.scale(pop * back * appear, pop * back * appear);
        if (isNext)
        {
            float u = fraction(time * 1.2f);
            c.ring(0, 0, r + 8 + u * 26, 5, Color(1, 0.95f, 0.5f, 0.8f * (1 - u)));
            c.glow(0, 0, r * 1.9f, Color(1, 0.9f, 0.4f, 0.45f));
        }
        if (s == Progress::Boss) bossButton(c, r, open, n);
        else if (s == Progress::Bonus) bonusButton(c, r, open, n);
        else levelButton(c, s, r, open, n);
        if (chosen)
        {
            // A ring of dashes turning round it.
            for (int k = 0; k < 10; k++)
            {
                float a0 = time * 90 + float(k) * 36;
                c.arc(0, 0, r + 12, 7, a0, a0 + 20, Art::Ink);
                c.arc(0, 0, r + 12, 4, a0, a0 + 20, Color(1, 1, 1));
            }
        }
        c.pop();
    }

    void levelButton(Canvas@ c, int s, float r, bool open, int n)
    {
        Color face = n >= 0 ? worldColor(world) : open ? Art::Cream : Color(0.5f, 0.52f, 0.58f);
        Color rim = n >= 0 ? mix(worldColor(world), Art::Ink, 0.45f) : open ? Color(0.75f, 0.68f, 0.55f) : Color(0.32f, 0.33f, 0.38f);
        c.ellipse(4, r * 0.9f, r * 0.95f, r * 0.3f, Color(0, 0, 0, 0.3f));
        c.circle(0, 0, r + 4, Art::Ink);
        c.circle(0, 4, r, rim);
        c.circle(0, 0, r - 5, face);
        c.arc(0, 0, r - 12, 5, 200, 260, Color(1, 1, 1, 0.5f));
        if (open)
            word(c, "" + (s + 1), 0, -15, 30, n >= 0 ? Art::Cream : Art::Poo, Color(1, 1, 1), AlignCenter);
        else padlock(c, 0, -2, 30);
        // The nuggets won, in a little arc beneath.
        if (open)
            for (int k = 0; k < 3; k++)
            {
                float a = (90 + float(k - 1) * 34) * 3.14159f / 180;
                float nx = cos(a) * (r + 2), ny = sin(a) * (r + 2) + 2;
                nugget(c, nx, ny, k == 1 ? 10.0f : 9.0f, n > k);
            }
        if (golden(world, s))
        {
            c.push();
            c.translate(r * 0.78f, -r * 0.72f);
            c.rotate(sin(time * 3 + float(s)) * 10);
            icon(c, 2, 0, 0, 11);
            c.pop();
        }
    }

    void bossButton(Canvas@ c, float r, bool open, int n)
    {
        bool beaten = n >= 0;
        float rage = open && !beaten ? sin(time * 30) * 1.5f : 0.0f;
        c.translate(rage, 0);
        // Spikes.
        c.polygon(Art::star(0, 0, r + 26, r + 2, 14, time * 15), Art::Ink);
        c.polygon(Art::star(0, 0, r + 20, r - 2, 14, time * 15), open ? Color(0.85f, 0.15f, 0.12f) : Color(0.4f, 0.4f, 0.45f));
        c.circle(0, 0, r + 4, Art::Ink);
        c.circle(0, 4, r, open ? Color(0.35f, 0.06f, 0.08f) : Color(0.25f, 0.25f, 0.3f));
        c.circle(0, 0, r - 6, open ? Color(0.55f, 0.12f, 0.15f) : Color(0.38f, 0.38f, 0.42f));
        c.arc(0, 0, r - 14, 6, 200, 255, Color(1, 1, 1, 0.3f));
        if (world == 6)
        {
            array<Vec2> crown = { Vec2(-30, -r + 8), Vec2(-36, -r - 26), Vec2(-16, -r - 8), Vec2(0, -r - 32), Vec2(16, -r - 8),
                                  Vec2(36, -r - 26), Vec2(30, -r + 8) };
            c.polygonLine(crown, 6, Art::Ink);
            c.polygon(crown, Art::Gold);
        }
        // The face: furious, or seeing stars once beaten.
        for (int side = -1; side <= 1; side += 2)
        {
            float ex = float(side) * r * 0.36f, ey = -r * 0.12f;
            c.ellipse(ex, ey, r * 0.22f + 3, r * 0.17f + 3, Art::Ink);
            c.ellipse(ex, ey, r * 0.22f, r * 0.17f, open ? Color(1, 0.95f, 0.6f) : Color(0.75f, 0.75f, 0.78f));
            if (beaten) c.arc(ex, ey, r * 0.1f, 3, time * 400, time * 400 + 270, Art::Ink);
            else
            {
                c.circle(ex + (open ? sin(time * 2) * 3 : 0.0f), ey, r * 0.08f, open ? Color(0.8f, 0, 0) : Art::Ink);
                c.line(ex - float(side) * r * 0.3f, ey - r * 0.32f, ex + float(side) * r * 0.2f, ey - r * 0.12f, r * 0.12f, Art::Ink);
            }
        }
        // A mouth full of teeth.
        float mw = r * 0.55f, my = r * 0.32f;
        c.roundRect(-mw, my - r * 0.14f, mw * 2, r * 0.32f, r * 0.1f, Art::Ink);
        for (int k = 0; k < 6; k++)
        {
            float tx = -mw + 6 + float(k) * (mw * 2 - 12) / 6;
            array<Vec2> tooth = { Vec2(tx, my - r * 0.1f), Vec2(tx + (mw * 2 - 12) / 6, my - r * 0.1f), Vec2(tx + (mw * 2 - 12) / 12, my + r * 0.07f) };
            c.polygon(tooth, Art::Cream);
        }
        if (beaten)
        {
            // A plaster on the head.
            c.push();
            c.translate(r * 0.35f, -r * 0.55f);
            c.rotate(-30);
            c.roundRect(-20, -8, 40, 16, 6, Art::Ink);
            c.roundRect(-18, -6, 36, 12, 5, Color(0.95f, 0.75f, 0.6f));
            c.pop();
        }
        word(c, "BOSS", 0, r + 14, 26, open ? Art::Plunger : Color(0.6f, 0.6f, 0.65f), Art::PlungerLight, AlignCenter);
        if (!open) padlock(c, 0, 0, 40);
        if (beaten)
            for (int k = 0; k < 3; k++) nugget(c, float(k - 1) * 26, r + 58, 10, n > k);
    }

    void bonusButton(Canvas@ c, float r, bool open, int n)
    {
        if (open) Art::sunburst(c, 0, 0, r * 1.8f, 12, time * 30, Color(1, 0.95f, 0.6f, 0.4f), Color(1, 0.95f, 0.6f, 0));
        c.push();
        c.rotate(sin(time * 1.5f) * 8);
        c.polygon(Art::star(0, 4, r + 8, r * 0.55f, 5, 0), Color(0, 0, 0, 0.3f));
        c.polygon(Art::star(0, 0, r + 8, r * 0.55f + 4, 5, 0), Art::Ink);
        c.polygon(Art::star(0, 0, r + 2, r * 0.55f, 5, 0), open ? Art::Gold : Color(0.55f, 0.55f, 0.6f));
        c.polygon(Art::star(-3, -3, r * 0.6f, r * 0.3f, 5, 0), open ? Art::GoldLight : Color(0.68f, 0.68f, 0.72f));
        c.pop();
        if (open)
        {
            icon(c, 2, 0, 2 + sin(time * 3) * 3, 20);
            Art::sparkle(c, r * 0.7f, -r * 0.6f, 8 + 5 * sin(time * 6), Color(1, 1, 0.85f));
        }
        else padlock(c, 0, 0, 30);
        word(c, "BONUS", -r - 14, -12, 22, Art::Gold, Art::GoldLight, AlignRight);
        if (!open) Art::pixels(c, tiny, goldenCount(world) + "/15", 0, r + 10, Art::Gold, AlignCenter, 2);
        else if (n >= 0)
            for (int k = 0; k < 3; k++) nugget(c, float(k - 1) * 24, r + 22, 9, n > k);
    }

    void drawToken(Canvas@ c)
    {
        Vec2 p = tokenPlace();
        float hop = sin(tokenT * 3.14159f) * 60;
        float rFrom = tokenT < 0.5f ? 0.0f : 1.0f;
        float r = slotRadius(slot);
        float lift = r + 12 + (slot == Progress::Boss ? 26.0f : 0.0f) + (slot == Progress::Bonus ? 6.0f : 0.0f);
        float idle = tokenT >= 1 ? abs(sin(time * 4)) * 6 : 0.0f;
        float y = p.y - lift - hop - idle;
        if (leaving >= 0) y -= leaving * 120;
        float s = squash * squash;
        c.ellipse(p.x, p.y - lift + 4, 20 - hop * 0.1f, 5, Color(0, 0, 0, 0.3f));
        c.push();
        c.translate(p.x, y);
        c.scale(1 + s * 0.3f, 1 - s * 0.25f);
        float mood = tokenT < 1 || leaving >= 0 ? 1.0f : (isOpen(world, slot) ? 0.2f : -1.0f);
        Art::turd(c, Vec2(0, -26), tokenT < 1 ? tokenLook * 12 * sin(tokenT * 3.14159f) + rFrom * 0 : sin(time * 3) * 4, 28, BigBrown, mood, Vec2(tokenLook, 0.2f), time);
        c.pop();
    }

    // The panel at the bottom: which level, its name, its best, and PLAY.
    void info(Canvas@ c)
    {
        float y0 = 608;
        Art::panel(c, 30, y0, 1220, 100, Color(0.2f, 0.12f, 0.08f), mix(worldColor(world), Art::Ink, 0.25f));
        bool open = isOpen(world, slot);
        int n = nug(world, slot);
        string label = Progress::label(world, slot);
        string name = slot == Progress::Boss ? MapData::Bosses[uint(world - 1)] : slot == Progress::Bonus ? MapData::Bonuses[uint(world - 1)]
                    : MapData::Names[uint((world - 1) * 15 + slot)];
        Color labelColor = slot == Progress::Boss ? Art::Plunger : slot == Progress::Bonus ? Art::Gold : worldColor(world);
        float lw = Art::lettersWidth(label, 40);
        word(c, label, 60, y0 + 28, 40, labelColor, Color(1, 1, 1), AlignLeft);
        float nx = 60 + lw + 28;
        float avail = 960 - nx;
        float size = min(30.0f, avail / max(1.0f, Art::lettersWidth(name, 10) / 10));
        word(c, name, nx, y0 + 22, size, Art::Cream, Color(1, 1, 1), AlignLeft);
        string line;
        if (!open)
        {
            if (slot == Progress::Bonus) line = "FIND ALL 15 GOLDEN TURDS:  " + goldenCount(world) + "/15 GOLDEN TURDS";
            else if (slot == Progress::Boss) line = "CLEAR ALL 15 LEVELS TO FACE THE BOSS";
            else if (slot == 0) line = "BEAT THE BOSS OF WORLD " + (world - 1) + " FIRST";
            else line = "CLEAR " + Progress::label(world, slot - 1) + " FIRST";
            Art::pixels(c, tiny, line, nx, y0 + 64, Color(1, 0.6f, 0.55f), AlignLeft, 2);
        }
        else
        {
            line = n >= 0 ? "BEST " + commas(bestOf(world, slot)) : (slot == Progress::Boss ? "HERE BE BIG TROUBLE" : "NOT CLEARED YET");
            Art::pixels(c, tiny, line, nx, y0 + 64, Art::Cream, AlignLeft, 2);
            float x = nx + tiny.measure(line).x + 34;
            for (int k = 0; k < 3; k++) nugget(c, x + float(k) * 26, y0 + 71, 9, n > k);
            if (slot < Progress::Levels)
            {
                bool g = golden(world, slot);
                if (!g) c.alpha = 0.35f;
                icon(c, 2, x + 100, y0 + 72, 11);
                c.alpha = 1;
                Art::pixels(c, tiny, g ? "FOUND!" : "HIDDEN", x + 118, y0 + 64, g ? Art::Gold : Color(0.7f, 0.65f, 0.6f), AlignLeft, 2);
            }
        }
        // Play.
        bool hot = Input::hasMouse && Input::mouse.x > 1000 && Input::mouse.x < 1225 && Input::mouse.y > 615 && Input::mouse.y < 700;
        float pulse = open ? 1 + 0.05f * sin(time * 6) + (hot ? 0.05f : 0.0f) : 1.0f;
        pill(c, 1112, y0 + 50, open ? "PLAY!" : "LOCKED", open ? (slot == Progress::Boss ? Art::Plunger : Color(0.2f, 0.62f, 0.25f)) : Color(0.4f, 0.4f, 0.45f), pulse, 32);
        string hint = Input::usingPad ? "A PLAY   B BACK" : (Input::hasMouse ? "CLICK A LEVEL TO PLAY" : "ARROWS MOVE   ENTER PLAY   ESC BACK");
        Art::pixels(c, tiny, hint, 1112, y0 - 22, Color(1, 1, 1, 0.75f), AlignCenter, 1);
    }

    // ------------------------------------------------------------------ the six places, each in 400 by 300

    void scene(Canvas@ c, int w)
    {
        if (w == 1) bathroom(c);
        else if (w == 2) festival(c);
        else if (w == 3) woods(c);
        else if (w == 4) sewer(c);
        else if (w == 5) space(c);
        else palace(c);
    }

    void box(Canvas@ c, float x, float y, float w, float h, float r, const Color &in color)
    {
        c.roundRect(x - 3, y - 3, w + 6, h + 6, r + 3, Art::Ink);
        c.roundRect(x, y, w, h, r, color);
    }

    void blob(Canvas@ c, float x, float y, float rx, float ry, const Color &in color)
    {
        c.ellipse(x, y, rx + 3, ry + 3, Art::Ink);
        c.ellipse(x, y, rx, ry, color);
    }

    void toiletRoll(Canvas@ c, float x, float y, float r)
    {
        c.roundRect(x - r - 2, y - r * 1.1f - 2, r * 2 + 4, r * 2.2f + 4, r * 0.4f, Art::Ink);
        c.roundRect(x - r, y - r * 1.1f, r * 2, r * 2.2f, r * 0.35f, Art::Cream);
        c.ellipse(x, y - r * 1.1f, r, r * 0.35f, Color(0.92f, 0.88f, 0.8f));
        c.ellipse(x, y - r * 1.1f, r * 0.35f, r * 0.14f, Color(0.6f, 0.45f, 0.3f));
    }

    void bathroom(Canvas@ c)
    {
        c.rect(0, 0, 400, 300, Art::Tile);
        for (int i = 0; i <= 16; i++) c.rect(float(i) * 25 - 1, 0, 2, 215, Art::TileDark);
        for (int i = 0; i <= 9; i++) c.rect(0, float(i) * 25 - 1, 400, 2, Art::TileDark);
        // A window, a sunny sky through it.
        box(c, 36, 28, 90, 74, 6, Color(0.6f, 0.88f, 1));
        c.circle(100, 48, 12, Color(1, 0.95f, 0.6f));
        c.rect(79, 28, 4, 74, Art::Ink);
        c.rect(36, 63, 90, 4, Art::Ink);
        // The floor.
        c.rect(0, 213, 400, 87, Color(0.92f, 0.92f, 0.95f));
        for (int i = 0; i < 16; i++)
            for (int j = 0; j < 4; j++)
                if ((i + j) % 2 == 0) c.rect(float(i) * 25, 215 + float(j) * 22, 25, 22, Color(0.25f, 0.35f, 0.5f));
        c.rect(0, 210, 400, 5, Art::Ink);
        // The bath, foaming.
        box(c, 268, 150, 132, 70, 20, White);
        c.rect(268, 150, 132, 10, Color(0.85f, 0.92f, 0.98f));
        for (int k = 0; k < 9; k++)
        {
            float bx = 278 + float(k) * 15, by = 146 - abs(sin(time * 2 + float(k))) * 6;
            c.circle(bx, by, 11, Art::Ink);
            c.circle(bx, by, 9, Color(1, 1, 1));
        }
        // A rubber duck.
        float dy = sin(time * 2.5f) * 3;
        blob(c, 330, 132 + dy, 13, 10, Color(1, 0.85f, 0.15f));
        blob(c, 340, 120 + dy, 8, 8, Color(1, 0.85f, 0.15f));
        c.polygon(Art::shape3(Vec2(346, 118 + dy), Vec2(356, 121 + dy), Vec2(346, 124 + dy)), Color(1, 0.5f, 0.1f));
        c.circle(342, 117 + dy, 1.8f, Black);
        // The toilet.
        box(c, 165, 100, 66, 56, 8, White);
        c.rect(171, 104, 54, 8, Color(0.85f, 0.9f, 0.95f));
        c.roundRect(186, 92, 24, 8, 3, Color(0.75f, 0.78f, 0.82f));
        array<Vec2> base = { Vec2(178, 180), Vec2(218, 180), Vec2(212, 214), Vec2(184, 214) };
        c.polygonLine(base, 6, Art::Ink);
        c.polygon(base, White);
        blob(c, 198, 170, 50, 18, White);
        c.ellipse(198, 166, 38, 10, Color(0.55f, 0.8f, 0.95f));
        // Rolls stacked by it.
        toiletRoll(c, 60, 196, 13);
        toiletRoll(c, 90, 196, 13);
        toiletRoll(c, 75, 168, 13);
    }

    void festival(Canvas@ c)
    {
        c.gradient(0, 0, 400, 220, Color(0.98f, 0.55f, 0.35f), Color(1, 0.82f, 0.5f));
        c.circle(320, 120, 40, Color(1, 0.95f, 0.65f, 0.8f));
        // The main stage far off, lights sweeping.
        box(c, 10, 90, 120, 90, 4, Color(0.25f, 0.18f, 0.3f));
        for (int k = 0; k < 3; k++)
        {
            float a = sin(time * 1.3f + float(k) * 2) * 25;
            c.push();
            c.translate(30 + float(k) * 40, 96);
            c.rotate(a);
            array<Vec2> beam = { Vec2(-4, 0), Vec2(4, 0), Vec2(40, 160), Vec2(-40, 160) };
            c.polygon(beam, Color(1, 1, 0.7f, 0.25f));
            c.pop();
        }
        // The crowd.
        for (int k = 0; k < 22; k++)
        {
            float x = float(k) * 19, jump = abs(sin(time * 4 + float(k) * 1.7f)) * 5;
            c.circle(x, 196 - jump, 10, Color(0.35f, 0.2f, 0.35f));
            c.rect(x - 9, 196 - jump, 18, 30, Color(0.35f, 0.2f, 0.35f));
        }
        // Bunting.
        array<Vec2> line;
        for (int i = 0; i <= 20; i++) { float u = float(i) / 20; line.insertLast(Vec2(u * 400, 20 + sin(u * 3.14159f) * 26)); }
        c.polyline(line, 2.5f, Art::Ink);
        array<Color> flags = { Art::Plunger, Art::Gold, Color(0.3f, 0.6f, 0.95f), Color(0.3f, 0.8f, 0.4f) };
        for (int i = 0; i < 20; i++)
        {
            Vec2 a = line[uint(i)], b = line[uint(i + 1)];
            Vec2 m = (a + b) * 0.5f + Vec2(0, 18 + sin(time * 3 + float(i)) * 2);
            c.polygon(Art::shape3(a, b, m), flags[uint(i) % 4]);
        }
        // The mud, and its puddles.
        c.rect(0, 214, 400, 86, Color(0.45f, 0.3f, 0.15f));
        c.rect(0, 210, 400, 6, Art::Ink);
        c.ellipse(80, 260, 50, 10, Color(0.32f, 0.2f, 0.1f));
        c.ellipse(300, 280, 70, 12, Color(0.32f, 0.2f, 0.1f));
        c.ellipse(290, 277, 30, 3, Color(0.6f, 0.45f, 0.3f));
        // Portaloos: one tipping.
        array<Color> loos = { Color(0.2f, 0.5f, 0.9f), Color(0.25f, 0.7f, 0.35f), Color(0.2f, 0.5f, 0.9f) };
        for (int k = 0; k < 3; k++)
        {
            c.push();
            c.translate(170 + float(k) * 70, 214);
            if (k == 2) c.rotate(10 + sin(time * 2) * 3);
            box(c, -26, -104, 52, 104, 4, loos[uint(k)]);
            box(c, -30, -114, 60, 14, 6, mix(loos[uint(k)], Color(1, 1, 1), 0.3f));
            c.rect(-18, -86, 36, 82, mix(loos[uint(k)], Art::Ink, 0.15f));
            c.circle(0, -72, 7, Art::Ink);
            c.circle(3, -74, 6, mix(loos[uint(k)], Art::Ink, 0.15f));
            c.circle(12, -44, 3, Art::Ink);
            c.pop();
        }
    }

    void pine(Canvas@ c, float x, float y, float h, const Color &in color)
    {
        for (int k = 0; k < 3; k++)
        {
            float top = y - h + float(k) * h * 0.28f, w = h * (0.25f + float(k) * 0.1f);
            c.polygon(Art::shape3(Vec2(x, top), Vec2(x + w, top + h * 0.42f), Vec2(x - w, top + h * 0.42f)), color);
        }
        c.rect(x - 3, y - h * 0.15f, 6, h * 0.15f, Color(0.15f, 0.1f, 0.08f));
    }

    void woods(Canvas@ c)
    {
        c.gradient(0, 0, 400, 240, Color(0.05f, 0.07f, 0.2f), Color(0.15f, 0.2f, 0.4f));
        for (int k = 0; k < 30; k++)
        {
            float x = fraction(float(k) * 0.618f) * 400, y = fraction(float(k) * 0.377f) * 140;
            float tw = 0.5f + 0.5f * sin(time * 3 + float(k));
            c.rect(x - 1, y - 1, 1.6f + tw, 1.6f + tw, Color(1, 1, 0.9f, 0.5f + tw * 0.5f));
        }
        c.glow(300, 60, 70, Color(0.9f, 0.95f, 1, 0.3f));
        c.circle(300, 60, 28, Color(0.98f, 0.97f, 0.88f));
        c.circle(290, 52, 6, Color(0.85f, 0.85f, 0.78f));
        c.circle(308, 70, 4, Color(0.85f, 0.85f, 0.78f));
        for (int k = 0; k < 9; k++) pine(c, float(k) * 50 + 10, 200, 90 + float(k % 3) * 25, Color(0.08f, 0.16f, 0.14f));
        // The lake.
        c.rect(0, 200, 400, 100, Color(0.08f, 0.12f, 0.22f));
        c.ellipse(300, 235, 24, 4, Color(0.9f, 0.9f, 0.8f, 0.5f + 0.2f * sin(time * 2)));
        c.ellipse(300, 250, 14, 2.5f, Color(0.9f, 0.9f, 0.8f, 0.3f));
        // The bank, and the long drop on it.
        array<Vec2> bank = { Vec2(0, 220), Vec2(220, 210), Vec2(260, 300), Vec2(0, 300) };
        c.polygon(bank, Color(0.12f, 0.2f, 0.12f));
        for (int k = 0; k < 5; k++) pine(c, 20 + float(k) * 44, 250 + float(k % 2) * 20, 70 + float(k % 2) * 30, Color(0.05f, 0.11f, 0.09f));
        box(c, 140, 150, 50, 68, 3, Color(0.45f, 0.3f, 0.18f));
        array<Vec2> roof = { Vec2(132, 152), Vec2(165, 132), Vec2(198, 152) };
        c.polygonLine(roof, 6, Art::Ink);
        c.polygon(roof, Color(0.35f, 0.22f, 0.14f));
        c.circle(165, 168, 6, Color(1, 0.9f, 0.5f));
        c.circle(168, 166, 5, Color(0.45f, 0.3f, 0.18f));
        // The campfire, flickering.
        c.glow(90, 240, 90, Color(1, 0.6f, 0.2f, 0.45f));
        c.line(70, 256, 110, 246, 8, Color(0.3f, 0.18f, 0.1f));
        c.line(70, 246, 110, 256, 8, Color(0.35f, 0.2f, 0.12f));
        for (int k = 0; k < 3; k++)
        {
            float h = 30 + 10 * sin(time * 9 + float(k) * 2);
            float x = 82 + float(k) * 8;
            array<Color> flame = { Color(1, 0.35f, 0.1f), Color(1, 0.65f, 0.15f), Color(1, 0.95f, 0.5f) };
            c.polygon(Art::shape3(Vec2(x - 12 + float(k) * 3, 250), Vec2(x + 12 - float(k) * 3, 250), Vec2(x + sin(time * 7 + float(k)) * 4, 250 - h + float(k) * 7)), flame[uint(k)]);
        }
    }

    void sewer(Canvas@ c)
    {
        c.rect(0, 0, 400, 300, Color(0.28f, 0.2f, 0.17f));
        for (int row = 0; row < 14; row++)
            for (int k = 0; k < 10; k++)
            {
                float x = float(k) * 44 + (row % 2 == 0 ? 0.0f : 22.0f) - 22, y = float(row) * 22;
                c.rect(x + 2, y + 2, 40, 18, Color(0.38f, 0.27f, 0.22f));
            }
        // The tunnel.
        c.ellipse(200, 210, 150, 150, Art::Ink);
        c.ellipse(200, 210, 140, 140, Color(0.08f, 0.1f, 0.07f));
        c.ellipse(200, 230, 90, 80, Color(0.04f, 0.05f, 0.04f));
        // Eyes in the dark.
        float blink = fraction(time * 0.4f) < 0.06f ? 0.2f : 1.0f;
        c.ellipse(170, 170, 4, 3 * blink, Color(1, 0.2f, 0.15f));
        c.ellipse(184, 170, 4, 3 * blink, Color(1, 0.2f, 0.15f));
        // Pipes, dripping slime.
        box(c, -10, 60, 110, 26, 4, Color(0.45f, 0.55f, 0.5f));
        box(c, 90, 52, 22, 42, 4, Color(0.55f, 0.65f, 0.6f));
        box(c, 300, 30, 110, 26, 4, Color(0.45f, 0.55f, 0.5f));
        box(c, 288, 22, 22, 42, 4, Color(0.55f, 0.65f, 0.6f));
        float drip = fraction(time * 0.8f);
        c.circle(104, 98 + drip * 120, 5, Color(0.6f, 0.95f, 0.2f));
        c.glow(104, 98 + drip * 120, 16, Color(0.6f, 1, 0.2f, 0.5f));
        // The water, flowing.
        c.rect(0, 232, 400, 68, Color(0.3f, 0.45f, 0.15f));
        c.rect(0, 228, 400, 5, Art::Ink);
        for (int k = 0; k < 3; k++)
        {
            array<Vec2> wave;
            for (int i = 0; i <= 20; i++)
            {
                float x = float(i) * 20;
                wave.insertLast(Vec2(x, 246 + float(k) * 18 + sin(x * 0.05f - time * 3 + float(k)) * 3));
            }
            c.polyline(wave, 3, Color(0.55f, 0.8f, 0.25f, 0.6f));
        }
        // Glowing slime on the walls.
        c.glow(40, 200, 40, Color(0.5f, 1, 0.2f, 0.4f));
        c.glow(360, 180, 50, Color(0.5f, 1, 0.2f, 0.35f));
        // A floating turd going by.
        float tx = fraction(time * 0.06f) * 480 - 40;
        Art::turd(c, Vec2(tx, 236 + sin(time * 3) * 3), sin(time * 2) * 8, 14, BigBrown, 0, Vec2(1, 0), time);
    }

    void space(Canvas@ c)
    {
        c.gradient(0, 0, 400, 300, Color(0.03f, 0.02f, 0.1f), Color(0.18f, 0.08f, 0.3f));
        for (int k = 0; k < 50; k++)
        {
            float x = fraction(float(k) * 0.618f + time * 0.004f) * 400, y = fraction(float(k) * 0.271f) * 300;
            float tw = 0.5f + 0.5f * sin(time * 2 + float(k) * 3);
            c.rect(x - 1, y - 1, 1.4f + tw * 1.4f, 1.4f + tw * 1.4f, Color(1, 1, 1, 0.4f + tw * 0.6f));
        }
        // The Earth.
        c.glow(320, 270, 150, Color(0.4f, 0.7f, 1, 0.35f));
        c.circle(320, 270, 112, Art::Ink);
        c.circle(320, 270, 108, Color(0.2f, 0.45f, 0.9f));
        c.ellipse(290, 220, 40, 22, Color(0.3f, 0.7f, 0.3f));
        c.ellipse(350, 250, 30, 40, Color(0.3f, 0.7f, 0.3f));
        c.ellipse(270, 290, 30, 16, Color(0.3f, 0.7f, 0.3f));
        c.ellipse(300, 200, 50, 8, Color(1, 1, 1, 0.6f));
        // The station.
        c.push();
        c.translate(130, 110);
        c.rotate(sin(time * 0.5f) * 4);
        for (int s = -1; s <= 1; s += 2)
        {
            box(c, float(s) * 70 - 30, -18, 60, 36, 2, Color(0.2f, 0.3f, 0.7f));
            for (int k = 1; k < 4; k++) c.rect(float(s) * 70 - 30 + float(k) * 15, -18, 2, 36, Color(0.5f, 0.6f, 0.9f));
            c.rect(float(s) * 70 - 30, -1, 60, 2, Color(0.5f, 0.6f, 0.9f));
        }
        c.rect(-45, -3, 90, 6, Art::Ink);
        box(c, -36, -28, 72, 56, 16, Color(0.85f, 0.85f, 0.9f));
        for (int k = -1; k <= 1; k++)
        {
            c.circle(float(k) * 20, 0, 8, Art::Ink);
            c.circle(float(k) * 20, 0, 6, Color(0.5f, 0.85f, 1));
        }
        c.pop();
        // A turd in a fishbowl helmet, drifting.
        float dx = 250 + sin(time * 0.7f) * 40, dy = 90 + sin(time * 1.1f) * 20;
        Art::turd(c, Vec2(dx, dy), time * 30, 16, BigBrown, 1, Vec2(-1, 0), time);
        c.circle(dx, dy - 2, 26, Color(0.7f, 0.9f, 1, 0.25f));
        c.ring(dx, dy - 2, 26, 3, Color(0.85f, 0.95f, 1, 0.8f));
        c.arc(dx, dy - 2, 20, 3, 200, 250, Color(1, 1, 1, 0.9f));
    }

    void palace(Canvas@ c)
    {
        c.gradient(0, 0, 400, 220, Color(0.5f, 0.08f, 0.18f), Color(0.7f, 0.15f, 0.25f));
        for (int k = 0; k < 10; k++) c.rect(float(k) * 44 + 18, 0, 6, 215, Color(0.95f, 0.75f, 0.25f, 0.35f));
        // Columns.
        for (int s = 0; s < 2; s++)
        {
            float x = s == 0 ? 28.0f : 340.0f;
            box(c, x, 30, 34, 185, 2, Art::Gold);
            for (int k = 1; k < 4; k++) c.rect(x + float(k) * 8.5f - 1, 30, 2, 185, Art::GoldDark);
            box(c, x - 8, 20, 50, 14, 3, Art::GoldLight);
            box(c, x - 8, 206, 50, 12, 3, Art::GoldLight);
        }
        // A chandelier, swinging a little.
        c.push();
        c.translate(200, 0);
        c.rotate(sin(time * 1.2f) * 4);
        c.line(0, 0, 0, 40, 3, Art::Ink);
        c.arc(0, 40, 50, 6, 20, 160, Art::Ink);
        c.arc(0, 40, 50, 3, 20, 160, Art::Gold);
        for (int k = 0; k < 5; k++)
        {
            float a = (20 + float(k) * 35) * 3.14159f / 180;
            float x = cos(a) * 50, y = 40 + sin(a) * 50;
            c.rect(x - 2, y - 14, 4, 12, Art::Cream);
            c.glow(x, y - 18, 12, Color(1, 0.9f, 0.5f, 0.7f));
            c.circle(x, y - 17, 2.5f, Color(1, 0.95f, 0.6f));
        }
        c.pop();
        // The floor: marble squares, and the red carpet to the throne.
        c.rect(0, 214, 400, 86, Color(0.95f, 0.93f, 0.9f));
        for (int i = 0; i < 10; i++)
            for (int j = 0; j < 4; j++)
                if ((i + j) % 2 == 0) c.rect(float(i) * 40, 214 + float(j) * 22, 40, 22, Color(0.3f, 0.2f, 0.35f));
        c.rect(0, 210, 400, 5, Art::Ink);
        array<Vec2> carpet = { Vec2(175, 214), Vec2(225, 214), Vec2(260, 300), Vec2(140, 300) };
        c.polygon(carpet, Color(0.8f, 0.1f, 0.15f));
        c.line(158, 300, 186, 214, 3, Art::Gold);
        c.line(242, 300, 214, 214, 3, Art::Gold);
        // The golden throne: a gold toilet with a crown.
        box(c, 172, 110, 56, 56, 8, Art::Gold);
        c.rect(178, 116, 44, 8, Art::GoldLight);
        array<Vec2> crown = { Vec2(178, 112), Vec2(172, 86), Vec2(188, 100), Vec2(200, 80), Vec2(212, 100), Vec2(228, 86), Vec2(222, 112) };
        c.polygonLine(crown, 5, Art::Ink);
        c.polygon(crown, Art::Gold);
        c.circle(200, 98, 4, Art::Plunger);
        array<Vec2> base = { Vec2(184, 184), Vec2(216, 184), Vec2(212, 214), Vec2(188, 214) };
        c.polygonLine(base, 6, Art::Ink);
        c.polygon(base, Art::GoldDark);
        blob(c, 200, 176, 42, 15, Art::Gold);
        c.ellipse(200, 172, 30, 8, Art::GoldDark);
        Art::sparkle(c, 180 + sin(time * 2) * 20, 130, 7 + 4 * sin(time * 6), Color(1, 1, 0.85f));
    }
}
