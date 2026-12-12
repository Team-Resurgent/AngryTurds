// Angry Turds: the prototype. Pull back the Y-fronts, let rip, and knock the Sanitation Squad off their bog roll.
//
// Mouse or touch: drag back from the turd in the sling, let go to fire, click again in flight for its trick.
// Keys or pad: move to pull back, Accept to fire, Accept in flight for the trick. R or Alternate starts again.
// C shows the colliders; D shows how hard things are hitting, for tuning.

#include "shared:noises.as"
#include "shared:art.as"
#include "shared:flies.as"
#include "shared:stuff.as"
#include "shared:props.as"
#include "shared:tricks.as"
#include "shared:squad.as"
#include "shared:progress.as"
#include "shared:backdrops.as"

const float Ground = 640;
const float Gravity = 1000;
const float MostPull = 120;
const float Power = 11.5f;

enum Mode { Hopping, Ready, Flying, Won, Lost }

class Turd
{
    Entity@ body;
    Kind kind;
    float radius;
    float still = 0;           // seconds it has hardly moved
    float flown = 0;
    bool tricked = false;
    bool resting = false;
    float flies = 0;           // a turd at rest gathers flies
    float stink = 0;
    float wobble = 0;          // squash after a hit, dying away
    float wobbleTime = 0;
    float wobbleAxis = 0;      // the way it was squashed, in degrees
    float lastHit = -1;
    float skid = 0;
    bool soft = false;         // a skin that squashes, drawn over its points
    int left1 = 0, right1 = 0, left2 = 0, right2 = 0;   // the points where its tiers meet, on each side
    float floatTime = 0;       // the Floater, bobbing up
    float turning = 0, turnWay = 0;   // the Boomerang, curving back
    float dashing = 0, skidTrail = 0; // Skidmark's dash
    bool stuck = false;        // Sticky Ricky, stuck to something
    float stuckFor = 0;
    int pierce = 0;            // Corny's kernels: how many more they go through
    bool heavy = false;        // the Mega Dump, after its trick
    bool thrownBack = false;   // caught by a Glove and thrown back
}

// A splat: a blob of poop with droplets round it, stuck to something (or to the wall behind, if `on` is null), and
// on the wall, drips that run down.
class Smear
{
    Entity@ on;
    Vec2 place;                // from what it is on, unturned; or in the world
    float turn;                // the way it splashed, in degrees, from what it is on
    array<Vec2> spots;         // droplets: across and along the splash
    array<float> sizes;
    array<float> drips;        // on the wall: where across each drip is
    array<float> dripLong;
    float grow = 0;            // 0 to 1 as it spreads out
    float age = 0;
    float size;
    bool wall = false;
}

// A chunk of poop thrown off by a hit, which bounces and leaves a splat where it stops.
class Chunk
{
    Entity@ body;
    float radius;
    float speed;
    float life;
}

class Block
{
    Entity@ body;
    Stuff stuff;
    float w, h;
    float health, most;
    float shade;
    bool fixed = false;        // stays where it is: shelves, walls, ledges, platforms
    bool round = false;
    bool golden = false;       // turned to gold by the Golden Turd
    bool thrown = false;       // a bath bomb Lord Flushington threw
    float slick = 0;           // seconds Skidmark's trail keeps it slippery
    Vec2 home;
    int look = 0;              // which kind of fixed piece: 0 a shelf, 1 a wall, 2 a ramp, 3 a grate, 4 a ledge, 5 a seesaw
}

class Enemy
{
    Entity@ body;
    Foe foe = Scrubbie;
    float radius = 22;
    float health = 1, most = 1;
    float hurt = 0;            // flashes when hit
    float blink;
    float look = 0;
    bool boss = false;
    bool armour = false;       // Sir Wipes-a-Lot, still in his rolls
    int catches = 0;           // a Glove: turds it has still to throw back
    float open = 0;            // a Glove's fingers, the croc's jaws
    float cloud = 0, cloudBack = 0;   // Madame Potpourri's cloud
    float full = 0;            // the croc's mouth
    float timer = 0, shown = 0;
    int phase = 0;
    bool flushing = false, escaped = false;
    Block@ valve;              // Captain Cistern's float valve
    float valveWas = 0;
    Zone@ zone;                // a Hand Dryer's blast
    bool on = true;
    float wet = 0;             // seconds under water
    bool spilt = false;
    bool byBlock = false;      // the last hit was by something falling on it
    Vec2 home;
}

class Bit                      // a scrap of what broke, falling
{
    Entity@ body;
    float w, h;
    Color color;
    float life;
}

class Popup
{
    string text;
    Vec2 at;
    float t = 0;
    Color color;
    float size;
}

class AngryTurds : Screen, Props, Tricks, Squad
{
    Font@ small = Assets::font("engine:freesans.sfn", 22);
    Font@ font = Assets::font("engine:freesans.sfn", 34);
    Font@ big = Assets::font("engine:freesans.sfn", 64);
    Font@ pixel = Assets::font("shared:font/chunky.fnt", 24);
    Font@ tiny = Assets::font("shared:font/chunky.fnt", 16);

    array<Samples@> farts, splats, ewws;
    Samples@ twang, creak, rollThud, cardThud, hardThud, glassThud, squeak, shatter, flushing, win, lose, pop, combo, tick, slam;
    float shown = 0;           // the score as the counter shows it, catching up
    float tickTime = 0;
    int koShot = 0;            // knocked out by this shot: a combo
    bool record = false;       // a new best this level
    float opened = 0;          // the iris opening on the level, 0 to 1
    float flash = 0;           // a white flash on a combo or a win
    Swarm swarm;               // flies, to whatever has landed

    int world = 1;             // 1 to 6
    int level = 0;             // 0 to 14, the boss 15, the bonus 16
    string levelName;
    Json@ levels;              // this world's levels, from its file
    array<Vec2> slicks;        // where Skidmark has dashed this frame
    Vec2 goldenAt;             // the hidden Golden Turd, if there is one
    bool goldenHere = false, goldenFound = false;
    float goldenTime = 0;
    Voice music;
    string playing;
    bool oneWorld = false;     // -- level w l: only that level, for checks
    array<Turd@> turds;        // flying and resting
    array<Kind> queue;         // still to come
    array<Block@> blocks;
    array<Enemy@> enemies;
    array<Bit@> bits;
    array<Smear@> smears;
    array<Chunk@> chunks;
    array<Popup@> popups;
    array<Vec2> trail, lastTrail;
    Entity@ floorBody;
    Mode mode = Hopping;
    float modeTime = 0, levelTime = 0, calm = 0, shake = 0, trailTime = 0;
    float right = 1500;        // the level's right edge
    Vec2 anchor(330, 505);     // where the pouch rests
    Vec2 pull;                 // from the anchor
    bool dragging = false;
    Vec2 cam, fitCam;
    float zoom = 1, fitZoom = 1;
    int score = 0, best = 0, nuggets = 0, mostScore = 1;
    int bonusLeft = 0;
    float bonusTime = 0;
    float hardest = 0;         // for tuning: the hardest hit lately
    bool showHits = false, wasC = false, wasD = false;
    bool autoplay = false;     // -- autoplay: aims and fires by itself, for checks and recordings
    Vec2 autoPull;
    bool aimed = false;
    float shotHardest = 0;

    void onEnter()
    {
        Scene::gravity = Vec2(0, Gravity);
        Scene::load("asset:scene.json");
        Input::wantsPointer = true;
        array<string>@ given = System::arguments;
        int startWorld = Progress::chosenWorld(), startLevel = Progress::chosenLevel();
        for (uint i = 0; i < given.length(); i++)
        {
            autoplay = autoplay || given[i] == "autoplay";
            if (given[i] == "nomusic") noMusic = true;
            // -- level 3 7: World 3's eighth level (levels from 1; 16 the boss, 17 the bonus).
            if (given[i] == "level" && i + 2 < given.length())
            {
                startWorld = parseInt(given[i + 1]);
                startLevel = parseInt(given[i + 2]) - 1;
                oneWorld = true;
            }
            if (given[i] == "tour") oneWorld = false;
        }
        // Silent until each is made: making them all at once is too much for one frame.
        Samples@ quiet = Samples(64);
        for (int i = 0; i < 7; i++) farts.insertLast(quiet);
        for (int i = 0; i < 3; i++) { splats.insertLast(quiet); ewws.insertLast(quiet); }
        @twang = @creak = @rollThud = @cardThud = @hardThud = @glassThud = @squeak = @shatter = @flushing = quiet;
        @win = @lose = @pop = @combo = @tick = @slam = quiet;
        start(Coroutine(this.makeSounds));
        load(startWorld, startLevel);
    }

    void makeSounds()
    {
        // The sounds made ahead of time, in shared/sounds; any that isn't there is made here, as it was before.
        Samples@ s;
        @s = Noises::file("twang"); @twang = s is null ? Noises::twang() : s; nextUpdate();
        @s = Noises::file("creak"); @creak = s is null ? Noises::creak() : s; nextUpdate();
        for (int i = 0; i < 6; i++)
        {
            @s = Noises::file("fart" + (i + 1));
            @farts[i] = s is null ? Noises::fart(random(55, 120), random(0.35f, 0.9f), float(i) / 5.0f) : s;
            nextUpdate();
        }
        @s = Noises::file("fart_long"); @farts[6] = s is null ? Noises::fart(42, 1.6f, 0.3f, 0.6f) : s; nextUpdate();
        for (int i = 0; i < 3; i++) { @s = Noises::file("splat" + (i + 1)); @splats[i] = s is null ? Noises::splat(float(i) * 0.5f) : s; nextUpdate(); }
        array<float> voices = { 620, 760, 540 };
        for (int i = 0; i < 3; i++) { @s = Noises::file("eww" + (i + 1)); @ewws[i] = s is null ? Noises::eww(voices[i]) : s; nextUpdate(); }
        @s = Noises::file("thud_roll"); @rollThud = s is null ? Noises::thud(900, 0) : s; nextUpdate();
        @s = Noises::file("thud_card"); @cardThud = s is null ? Noises::thud(2600, 1) : s; nextUpdate();
        @hardThud = Noises::file("thud_hard");
        @glassThud = Noises::file("thud_glass");
        @squeak = Noises::file("thud_squeak");
        @shatter = Noises::file("shatter");
        @flushing = Noises::flushed(); nextUpdate();
        array<float> cheer = { 523, 659, 784, 1047, 784, 1047 };
        array<float> sad = { 392, 370, 349, 330 };
        array<float> blip = { 900, 1500 };
        @win = Noises::tune(cheer, 0.11f, 0.5f);
        @lose = Noises::tune(sad, 0.4f, 1.1f, 0.3f);
        @s = Noises::file("pop"); @pop = s is null ? Noises::tune(blip, 0.04f, 0.06f, 0.25f) : s; nextUpdate();
        array<float> up = { 523, 659, 784, 1047, 1319 }, click = { 1800 }, thump = { 120, 90 };
        @combo = Noises::tune(up, 0.05f, 0.2f, 0.25f); nextUpdate();
        @tick = Noises::tune(click, 0.02f, 0.02f, 0.5f); nextUpdate();
        @slam = Noises::tune(thump, 0.04f, 0.12f, 0.5f); nextUpdate();
        @swarm.hum = Noises::fly();
    }

    // ---------------------------------------------------------------- building a level

    void clear()
    {
        for (uint i = 0; i < turds.length(); i++) turds[i].body.destroy();
        for (uint i = 0; i < blocks.length(); i++) blocks[i].body.destroy();
        for (uint i = 0; i < enemies.length(); i++) enemies[i].body.destroy();
        for (uint i = 0; i < bits.length(); i++) bits[i].body.destroy();
        if (floorBody !is null) floorBody.destroy();
        turds.resize(0);
        blocks.resize(0);
        enemies.resize(0);
        bits.resize(0);
        for (uint i = 0; i < chunks.length(); i++) chunks[i].body.destroy();
        chunks.resize(0);
        smears.resize(0);
        popups.resize(0);
        queue.resize(0);
        trail.resize(0);
        lastTrail.resize(0);
        Scene::clearParticles();
        swarm.clearAll();
    }

    void begin(int n)
    {
        load(world, n);
    }

    // The music for a world, or the boss's; changed only when it is another tune.
    // -- nomusic plays no music, for recording footage to put a soundtrack over.
    bool noMusic = false;
    void tune(const string &in name)
    {
        if (playing == name) return;
        playing = name;
        if (noMusic) return;
        music.stop(0.6f);
        @coming = Assets::sound("shared:music/" + name + ".xm");
    }

    // A track asked for by tune(), started once it has loaded.
    Sound@ coming;

    void startTune()
    {
        if (coming is null || !coming.ready) return;
        if (!coming.failed) music = coming.playMusic(1.0f, 0.8f);
        @coming = null;
    }

    Kind kindNamed(const string &in name)
    {
        if (name == "nuggets") return Nuggets;
        if (name == "skidmark") return Skidmark;
        if (name == "beanbomb") return BeanBomb;
        if (name == "sticky") return Sticky;
        if (name == "floater") return Floater;
        if (name == "corny") return Corny;
        if (name == "megadump") return MegaDump;
        if (name == "runny") return Runny;
        if (name == "rabbit") return Rabbit;
        if (name == "boomerang") return Boomerang;
        if (name == "golden") return Golden;
        return BigBrown;
    }

    Stuff stuffNamed(const string &in name)
    {
        if (name == "card") return Card;
        if (name == "shelf") return Shelf;
        if (name == "soap") return Soap;
        if (name == "glass") return Glass;
        if (name == "porcelain") return Porcelain;
        if (name == "sponge") return Sponge;
        if (name == "plastic") return Plastic;
        if (name == "duck") return Duck;
        if (name == "bomb") return Bomb;
        if (name == "wood") return Wood;
        if (name == "gold") return Gold;
        if (name == "marble") return Marble;
        if (name == "metal") return Metal;
        if (name == "rock") return Rock;
        if (name == "cloth") return Cloth;
        if (name == "lantern") return Lantern;
        return Roll;
    }

    // A world's levels, read once from its file.
    Json@ worldFile(int w)
    {
        Json j;
        string error;
        if (!j.parse(Assets::read("shared:levels/world" + w + ".json"), error)) print("[error] world" + w + ".json: " + error);
        return j;
    }

    void load(int w, int n)
    {
        clear();
        clearProps();
        if (levels is null || world != w) @levels = worldFile(w);
        world = w;
        level = n;
        Json@ l = levels["levels"][uint(n)];
        if (l.isNull) { print("[error] no level " + Progress::label(w, n)); @l = levels["levels"][0]; }
        levelName = l["name"].text("?");
        score = 0;
        nuggets = 0;
        levelTime = 0;
        shown = 0;
        record = false;
        koShot = 0;
        bonusLeft = 0;
        opened = 0;
        best = Progress::best(world, level);
        Scene::timeScale = 1;
        @floorBody = Scene::spawn(Vec2(1500, Ground + 200));
        floorBody.box(12000, 400);
        floorBody.wall = true;
        floorBody.friction = 0.9f;
        right = float(l["right"].number(1500));
        gravityScale = float(l["gravity"].number(1));
        flipEvery = float(l["flip"].number(0));
        gravityOnAt = float(l["gravityOn"].number(-1));
        if (gravityOnAt >= 0) gravityScale = 0;
        darkness = float(l["dark"].number(0));
        ratEvery = float(l["rats"].number(0));
        if (l.has("bear")) bearX = float(l["bear"].number());
        if (l.has("wind")) wind = Vec2(float(l["wind"][0].number()), float(l["wind"][1].number()));
        applyGravity();
        Json@ given = l["turds"];
        for (uint i = 0; i < given.count; i++) queue.insertLast(kindNamed(given[i].text()));
        Json@ pieces = l["pieces"];
        for (uint i = 0; i < pieces.count; i++) piece(pieces[i]);
        goldenHere = l.has("golden");
        goldenFound = goldenHere && Progress::foundGolden(world, level);
        if (goldenHere) goldenAt = Vec2(float(l["golden"][0].number()), Ground - float(l["golden"][1].number()) - 16);
        if (l.has("rise"))
        {
            waterRise = float(l["rise"][0].number());
            waterTop = Ground - float(l["rise"][1].number());
            if (waterY > 1e8f) { waterY = Ground + 30; waterX0 = -1e9f; waterX1 = 1e9f; }
        }
        // Gravity off: the fort floats where it is until it is hit.
        if (gravityScale < 0.01f)
        {
            for (uint i = 0; i < blocks.length(); i++) if (!blocks[i].fixed) blocks[i].body.gravity = 0;
            for (uint i = 0; i < enemies.length(); i++) if (enemies[i].body.mass > 0) enemies[i].body.gravity = 0;
        }
        // Enough for every enemy, every block and two thirds of the turds left over.
        int loose = 0;
        for (uint i = 0; i < blocks.length(); i++) if (!blocks[i].fixed) loose++;
        mostScore = foesLeft() * 5000 + loose * 350 + int(queue.length() - 1) * 10000;
        if (mostScore < 10000) mostScore = 10000;
        float left = 60;
        zoom = fitZoom = 1280.0f / (right - left);
        cam = fitCam = Vec2((left + right) * 0.5f, Ground + 70 - 360 / zoom);
        tune(level == Progress::Boss ? "boss" : (world == 1 ? "bathroom" : world == 2 ? "festival" : world == 3 ? "woods" : world == 4 ? "sewer" : world == 5 ? "space" : "royal"));
        Progress::choose(world, level);
        print("level " + Progress::label(world, level) + " " + levelName + ": " + enemies.length() + " enemies, " + blocks.length() + " blocks, " + queue.length() + " turds");
        hop();
    }

    // The Squad still to beat: a Hand Dryer can't be, and doesn't count.
    int foesLeft()
    {
        int n = 0;
        for (uint i = 0; i < enemies.length(); i++) if (enemies[i].foe != Dryer) n++;
        return n;
    }

    float num(Json@ p, uint i, float otherwise = 0) { return float(p[i].number(otherwise)); }

    // One piece of a level: its kind, where across, how high its bottom is above the floor, and what else it needs.
    void piece(Json@ p)
    {
        string kind = p[0].text();
        float x = num(p, 1), y = num(p, 2);
        if (isFoe(kind)) { enemyOf(foeNamed(kind), x, y); return; }
        if (kind == "roll") block(x, y, 44, 56, Roll, true);
        else if (kind == "plank") block(x, y, num(p, 3, 190), 14, Card, true);
        else if (kind == "post") block(x, y, 14, num(p, 3, 110), Card, true);
        else if (kind == "box") block(x, y, num(p, 3, 60), num(p, 4, 50), Card, true);
        else if (kind == "block") { Block@ b = block(x, y, num(p, 3), num(p, 4), stuffNamed(p[5].text()), true); if (p.count > 6) b.body.rotation = num(p, 6); }
        else if (kind == "soap") block(x, y, 52, 24, Soap, true);
        else if (kind == "glass") block(x, y, num(p, 3, 60), num(p, 4, 60), Glass, true);
        else if (kind == "pane") block(x, y, 10, num(p, 3, 110), Glass, true);
        else if (kind == "bottle") block(x, y, 26, 56, Plastic, true);
        else if (kind == "sponge") block(x, y, num(p, 3, 50), num(p, 4, 40), Sponge, true);
        else if (kind == "porcelain") block(x, y, num(p, 3, 60), num(p, 4, 60), Porcelain, true);
        else if (kind == "marble") block(x, y, num(p, 3, 30), num(p, 4, 120), Marble, true);
        else if (kind == "gold") block(x, y, num(p, 3, 60), num(p, 4, 30), Gold, true);
        else if (kind == "metal") block(x, y, num(p, 3, 60), num(p, 4, 20), Metal, true);
        else if (kind == "log") block(x, y, num(p, 3, 150), 28, Wood, true);
        else if (kind == "cloth") block(x, y, num(p, 3, 120), num(p, 4, 80), Cloth, true);
        else if (kind == "duck") ball(x, y, 17, Duck);
        else if (kind == "bomb") ball(x, y, 15, Bomb);
        else if (kind == "rock") ball(x, y, num(p, 3, 22), Rock);
        else if (kind == "wheel") ball(x, y, num(p, 3, 26), Wood);
        else if (kind == "shelf") fixedBlock(x, y, num(p, 3, 170), 16, Shelf, 0);
        else if (kind == "wall") { Block@ b = fixedBlock(x, y, num(p, 3, 30), num(p, 4, 200), p.count > 5 ? stuffNamed(p[5].text()) : Shelf, 1); if (p.count > 6) b.body.rotation = num(p, 6); }
        else if (kind == "ramp") { Block@ b = fixedBlock(x, y, num(p, 3, 200), 16, Shelf, 2); b.body.rotation = num(p, 4, -20); }
        else if (kind == "grate")
        {
            Block@ b = fixedBlock(x, y, num(p, 3, 160), 12, Metal, 3);
            b.body.box(b.w, b.h, 1);
        }
        else if (kind == "lantern")
        {
            Block@ b = block(x, y, 22, 32, Lantern, true);
            Light light;
            @light.on = b;
            light.start = b.body.position;
            light.at = light.start;
            light.radius = num(p, 3, 260);
            light.color = Color(1, 0.8f, 0.45f);
            lights.insertLast(light);
        }
        else if (kind == "light")
        {
            Light light;
            light.at = Vec2(x, Ground - y);
            light.radius = num(p, 3, 300);
            light.color = p.count > 4 ? p[4].color(White) : Color(1, 0.75f, 0.4f);
            lights.insertLast(light);
        }
        else if (kind == "mud")
        {
            Zone z;
            z.kind = ZoneMud;
            z.x0 = x; z.x1 = y; z.y0 = Ground - 60; z.y1 = Ground + 20;
            zones.insertLast(z);
        }
        else if (kind == "water")
        {
            // The surface, how high above the floor, and from where to where across.
            waterY = Ground - num(p, 1);
            waterX0 = num(p, 2, -1e9f);
            waterX1 = num(p, 3, 1e9f);
        }
        else if (kind == "current" || kind == "vent")
        {
            Zone z;
            z.kind = kind == "current" ? ZoneCurrent : ZoneVent;
            z.x0 = x; z.x1 = y; z.y0 = Ground - num(p, 4); z.y1 = Ground - num(p, 3);
            z.push = Vec2(num(p, 5), num(p, 6));
            if (p.count > 8)
            {
                @z.toggle = fixedBlock(num(p, 7), num(p, 8), 30, 30, Metal, 6);
                z.toggle.health = z.toggle.most = 1000;
            }
            zones.insertLast(z);
        }
        else if (kind == "dryer")
        {
            // A Hand Dryer on the wall, and the blast down and across from it; a switch turns it off.
            Enemy@ e = enemyOf(Dryer, x, y);
            Zone z;
            z.kind = ZoneVent;
            z.x0 = x - 60; z.x1 = x + num(p, 3, 60); z.y0 = Ground - y; z.y1 = Ground;
            z.push = Vec2(num(p, 4, 0), num(p, 5, 2600));
            if (p.count > 7)
            {
                @z.toggle = fixedBlock(num(p, 6), num(p, 7), 30, 30, Metal, 6);
                z.toggle.health = z.toggle.most = 1000;
            }
            zones.insertLast(z);
            @e.zone = z;
        }
        else if (kind == "wind") wind = Vec2(x, y);
        else if (kind == "hang")
        {
            // Something hanging from a rope: an anchor on the ceiling, how long, and what.
            float len = num(p, 3, 150);
            string what = p[4].text();
            Hang h;
            h.anchor = Vec2(x, Ground - y);
            Entity@ thing;
            if (isFoe(what))
            {
                Enemy@ e = enemyOf(foeNamed(what), x, y - len - 40);
                @thing = e.body;
            }
            else
            {
                Block@ b = what == "bomb" || what == "duck" || what == "rock" ? ball(x, y - len - 30, what == "rock" ? 26.0f : 16.0f, stuffNamed(what))
                                                                            : block(x, y - len - num(p, 6, 30), num(p, 5, 60), num(p, 6, 30), stuffNamed(what), true);
                @thing = b.body;
            }
            Scene::rope(thing, null, thing.position, h.anchor, len);
            @h.thing = thing;
            hangs.insertLast(h);
        }
        else if (kind == "hinge")
        {
            // A board that turns on a pin: a door, a curtain, a gate, a painting.
            Block@ b = block(x, y, num(p, 3), num(p, 4), stuffNamed(p[5].text()), true);
            Vec2 pin(num(p, 6, x), Ground - num(p, 7, y + num(p, 4)));
            Scene::hinge(b.body, null, pin, num(p, 8, 0), num(p, 9, 0), num(p, 10, 0), num(p, 10, 0) != 0 ? 4000.0f : 0.0f);
        }
        else if (kind == "seesaw")
        {
            Block@ b = block(x, y + 40, num(p, 3, 260), 14, Wood, true);
            b.most = b.health = 1e9f;
            Block@ stand = fixedBlock(x, y, 24, 40, Metal, 4);
            Scene::hinge(b.body, null, Vec2(x, Ground - y - 47));
        }
        else if (kind == "mover")
        {
            Block@ b = fixedBlock(x, y, num(p, 3, 160), num(p, 4, 16), Shelf, 5);
            Mover m;
            @m.block = b;
            m.base = b.body.position;
            m.travel = Vec2(num(p, 5), -num(p, 6));
            m.period = num(p, 7, 4);
            m.phase = 0;
            movers.insertLast(m);
        }
        else if (kind == "pipe")
        {
            Pipe pipe;
            pipe.inAt = Vec2(x, Ground - y);
            pipe.outAt = Vec2(num(p, 3), Ground - num(p, 4));
            pipe.outVelocity = Vec2(num(p, 5), num(p, 6));
            pipes.insertLast(pipe);
        }
        else if (kind == "planet" || kind == "hole")
        {
            Pull pull;
            pull.at = Vec2(x, Ground - y);
            pull.size = num(p, 3, 60);
            pull.strength = num(p, 4, 1400);
            pull.radius = num(p, 5, 420);
            pull.eats = kind == "hole";
            pulls.insertLast(pull);
            if (!pull.eats)
            {
                Block@ b = fixedBlock(x, y - pull.size, pull.size * 2, pull.size * 2, Rock, 7);
                b.body.circle(pull.size);
                b.round = true;
            }
        }
        else if (kind == "airlock")
        {
            @airlockButton = fixedBlock(x, y, 34, 34, Metal, 6);
            airlockButton.health = airlockButton.most = 1000;
        }
        else if (kind == "valve")
        {
            // Captain Cistern's float valve: a ball on a rope from his tank; three good hits overflow him.
            Block@ b = ball(x, y, 20, Metal);
            b.health = b.most = 1e9f;
            Hang h;
            h.anchor = Vec2(x, Ground - y - num(p, 3, 140));
            Scene::rope(b.body, null, b.body.position, h.anchor, num(p, 3, 140));
            @h.thing = b.body;
            hangs.insertLast(h);
            for (uint i = 0; i < enemies.length(); i++)
                if (enemies[i].foe == Cistern) { @enemies[i].valve = b; enemies[i].valveWas = b.health; }
        }
        else print("[error] no such piece: " + kind);
    }

    // A block of some stuff, its bottom so high above the floor, its middle at x.
    Block@ block(float x, float y, float w, float h, Stuff stuff, bool loose)
    {
        Block b;
        @b.body = Scene::spawn(Vec2(x, Ground - y - h * 0.5f));
        b.body.box(w, h);
        b.w = w;
        b.h = h;
        b.stuff = stuff;
        b.shade = random(-0.04f, 0.04f);
        b.home = b.body.position;
        float tough = Stuffs::toughness(stuff);
        b.health = b.most = tough < 0 ? 1e9f : tough * clamp(sqrt(w * h / 2464.0f), 0.6f, 2.5f);
        b.body.friction = Stuffs::friction(stuff);
        b.body.bounce = Stuffs::bounce(stuff);
        if (loose)
        {
            b.body.gravity = 1;
            b.body.mass = max(0.12f, Stuffs::density(stuff) * w * h / 1000);
        }
        else
        {
            b.fixed = true;
            b.body.wall = true;
            b.health = b.most = 1e9f;
        }
        blocks.insertLast(b);
        return b;
    }

    Block@ fixedBlock(float x, float y, float w, float h, Stuff stuff, int look)
    {
        Block@ b = block(x, y, w, h, stuff, false);
        b.look = look;
        return b;
    }

    // A round one: a duck, a bath bomb, a rock, a wheel.
    Block@ ball(float x, float y, float r, Stuff stuff)
    {
        Block@ b = block(x, y, r * 2, r * 2, stuff, true);
        b.body.circle(r);
        b.round = true;
        b.body.mass = max(0.12f, Stuffs::density(stuff) * 3.14159f * r * r / 1000);
        return b;
    }

    void roll(float x, float y) { block(x, y, 44, 56, Roll, true); }
    void plank(float x, float y, float w) { block(x, y, w, 14, Card, true); }

    // ---------------------------------------------------------------- the sling

    Vec2 queuePlace(uint i)
    {
        return Vec2(250 - float(i) * 48, Ground - 20);
    }

    void hop()
    {
        mode = Hopping;
        modeTime = 0;
        pull = Vec2();
        dragging = false;
    }

    // How hard a hit by a turd counts: a soft one spreads its blow over a few frames as it squashes, so each of them
    // says less than a rigid one would.
    // Less what holds up its weight in a frame, so one lying still isn't hitting.
    float felt(Turd@ t, float impulse)
    {
        if (!t.soft) return impulse;
        float weight = (t.kind == Nugget || t.kind == Drop ? 1.0f : t.kind == MegaDump ? 12.0f : 3.0f) * Gravity / 60;
        return max(0.0f, impulse - weight * 2.5f) * 6;
    }

    // The swirl's outline, round from the bottom: three tiers, each narrower, and a tip that leans.
    array<Vec2>@ swirlOutline(float r)
    {
        array<Vec2> right = { Vec2(0, 0.95f), Vec2(0.6f, 0.88f), Vec2(1.0f, 0.66f), Vec2(1.08f, 0.42f), Vec2(0.97f, 0.22f),
                              Vec2(0.76f, 0.12f), Vec2(0.84f, -0.04f), Vec2(0.72f, -0.26f), Vec2(0.5f, -0.35f), Vec2(0.57f, -0.48f),
                              Vec2(0.44f, -0.66f), Vec2(0.26f, -0.8f), Vec2(0.2f, -1.12f) };
        array<Vec2> outline;
        for (uint i = 0; i < right.length(); i++) outline.insertLast(right[i] * r);
        for (int i = int(right.length()) - 2; i >= 1; i--) outline.insertLast(Vec2(-right[uint(i)].x * (i >= 11 ? 0.7f : 1.0f), right[uint(i)].y) * r);
        // Round the other way, as the skin wants: clockwise on the screen.
        outline.reverse();
        return outline;
    }

    // The point of a soft turd's skin nearest a place on it as it was made.
    int nearestPoint(const array<Vec2> &in points, const Vec2 &in place)
    {
        int best = 0;
        float near = 1e9f;
        for (uint i = 0; i < points.length(); i++)
        {
            float d = (points[i] - place).lengthSquared();
            if (d < near) { near = d; best = int(i); }
        }
        return best;
    }

    void fire()
    {
        Kind k = queue[0];
        queue.removeAt(0);
        Turd t;
        t.kind = k;
        t.radius = radiusOf(k);
        t.tricked = !hasTrick(k);
        makeBody(t, anchor + pull, pull * -Power);
        turds.insertLast(t);
        if (firstShotAt < 0) firstShotAt = levelTime;
        float speed = pull.length() / MostPull;
        twang.play(0.7f);
        // The longer the pull, the higher it goes. One in thirty is the Brown Note.
        if (random() < 1.0f / 30)
        {
            farts[farts.length() - 1].play(1, -0.5f, 1);
            popup("THE BROWN NOTE!", anchor + Vec2(0, -120), Color(1, 0.8f, 0.2f), 1.2f);
        }
        else
            farts[randomInt(0, farts.length() - 2)].play(0.9f, -0.5f, 0.75f + speed * 0.6f);
        Scene::burst("stink", anchor + pull, 8);
        koShot = 0;
        if (shotHardest > 0) print("hardest hit last shot: " + int(shotHardest));
        shotHardest = 0;
        lastTrail = trail;
        trail.resize(0);
        trailTime = 0;
        mode = Flying;
        modeTime = 0;
        pull = Vec2();
        aimed = false;
    }

    // ---------------------------------------------------------------- playing

    Vec2 toWorld(const Vec2 &in screen)
    {
        return cam + (screen - Vec2(640, 360)) / zoom;
    }

    void update(float dt)
    {
        startTune();
        modeTime += dt;
        levelTime += dt;
        shake = max(0.0f, shake - dt * 3);
        smellies(dt);
        hardest = max(0.0f, hardest - dt * 400);
        Vec2 mouse = toWorld(Input::mouse);
        bool click = Input::mousePressed(0);
        bool accept = Input::pressed("accept") || Input::pressed("fire");

        if (Input::keyPressed("R") || Input::pressed("alternate"))
        {
            begin(level);
            return;
        }
        if (Input::keyPressed("Escape") || Input::pressed("cancel"))
        {
            leave("map");
            return;
        }
        bool c = Input::key("C"), d = Input::key("D");
        if (c && !wasC) Scene::showShapes = !Scene::showShapes;
        if (d && !wasD) showHits = !showHits;
        wasC = c;
        wasD = d;

        if (mode == Hopping && modeTime > 0.45f)
        {
            if (queue.length() > 0)
            {
                mode = Ready;
                modeTime = 0;
            }
        }
        else if (mode == Ready)
        {
            // The mouse: grab near the pouch, pull, let go.
            if (click && mouse.distance(anchor + pull) < 90)
            {
                dragging = true;
                creak.play(0.5f);
            }
            if (dragging)
            {
                pull = mouse - anchor;
                if (pull.length() > MostPull) pull = pull.normalized() * MostPull;
                if (!Input::mouseDown(0))
                {
                    dragging = false;
                    if (pull.length() > 25) fire();
                    else pull = Vec2();
                }
            }
            else if (autoplay)
            {
                if (modeTime < 0.6f) { if (!aimed) { autoPull = solve(); aimed = true; } }
                else if (modeTime < 1.3f) pull = autoPull * smooth((modeTime - 0.6f) / 0.7f);
                else fire();
            }
            else
            {
                // Keys and pads: move pulls back, accept lets go.
                Vec2 move = Input::move;
                if (move.lengthSquared() > 0.01f)
                {
                    pull += move * 160 * dt;
                    if (pull.length() > MostPull) pull = pull.normalized() * MostPull;
                }
                if (accept && pull.length() > 25) fire();
            }
        }
        else if (mode == Flying)
        {
            if (click || accept || (autoplay && modeTime > autoTrick())) trick();
            follow(dt);
        }
        else if (mode == Won || mode == Lost)
        {
            if (bonusLeft > 0)
            {
                bonusTime -= dt;
                if (bonusTime <= 0)
                {
                    bonusLeft--;
                    bonusTime = 0.5f;
                    score += 10000;
                    flushing.play(0.5f, 0, random(0.9f, 1.2f));
                    Vec2 at = queuePlace(queue.length() - 1);
                    popup("+10000", at + Vec2(0, -50), Color(1, 0.9f, 0.4f), 1);
                    Scene::burst("sparkle", at, 20);
                    queue.removeLast();
                    if (bonusLeft == 0) finish();
                }
            }
            else if (modeTime > 1 && (click || accept || (autoplay && modeTime > 3)))
                onward();
        }

        props(dt);
        tricks(dt);
        squad(dt);
        bossHits();
        bossDone();
        golden(dt);
        squelch(dt);
        if (levelTime > 0.8f) hits();
        banging();
        for (uint i = 0; i < smears.length(); i++) { smears[i].age += dt; smears[i].grow = min(1.0f, smears[i].grow + dt * 9); }
        restless(dt);
        for (uint i = 0; i < popups.length(); i++)
        {
            popups[i].t += dt;
            popups[i].at.y -= 40 * dt;
        }
        // The counter catches the score up, ticking.
        if (shown < float(score))
        {
            shown = min(float(score), shown + max(60 * dt * 60, (float(score) - shown) * 6 * dt));
            tickTime -= dt;
            if (tickTime <= 0) { tick.play(0.12f); tickTime = 0.06f; }
        }
        else shown = float(score);
        opened = min(1.0f, opened + dt * 1.4f);
        flash = max(0.0f, flash - dt * 2.5f);
        for (int i = int(popups.length()) - 1; i >= 0; i--)
            if (popups[i].t > 1.4f) popups.removeAt(uint(i));
        for (int i = int(bits.length()) - 1; i >= 0; i--)
        {
            bits[i].life -= dt;
            if (bits[i].life <= 0)
            {
                bits[i].body.destroy();
                bits.removeAt(uint(i));
            }
        }
        judge(dt);
        camera(dt);
    }

    // The whole level while aiming; closer in, following the turd, while it flies.
    void camera(float dt)
    {
        Vec2 toCam = fitCam;
        float toZoom = fitZoom;
        Turd@ lead = null;
        for (uint i = 0; i < turds.length(); i++)
            if (!turds[i].resting) { @lead = turds[i]; break; }
        if (mode == Flying && lead !is null)
        {
            toZoom = fitZoom * 1.35f;
            float half = 640 / toZoom;
            float low = 60 + half, high = max(low, right - half);
            toCam = Vec2(clamp(lead.body.position.x + 120, low, high), Ground + 70 - 360 / toZoom);
            float top = toCam.y - 360 / toZoom;
            if (lead.body.position.y < top + 100) toCam.y = lead.body.position.y - 100 + 360 / toZoom;
        }
        float k = min(1.0f, dt * 3.5f);
        cam = cam + (toCam - cam) * k;
        zoom = zoom + (toZoom - zoom) * k;
    }

    // For autoplay: the pull whose path, ignoring what is in the way, passes nearest the nearest enemy.
    Vec2 solve()
    {
        Enemy@ target = null;
        for (uint i = 0; i < enemies.length(); i++)
            if (enemies[i].foe != Dryer && (target is null || enemies[i].body.position.x < target.body.position.x)) @target = enemies[i];
        if (target is null) return Vec2(-MostPull, 0);
        Vec2 goal = target.body.position + Vec2(random(-15, 15), random(-15, 5));
        if (target.foe == Cistern && target.valve !is null) goal = target.valve.body.position;
        if (target.foe == Croc) goal = target.body.position + Vec2(110, -10);
        if (target.foe == ZeroG) goal = target.body.position + Vec2(target.radius, 0);
        float g = gravityNow();
        Vec2 best = Vec2(-MostPull, 0);
        float bestMiss = 1e9f;
        for (int a = -80; a <= 15; a += 1)
            for (int strength = 70; strength <= 100; strength += 10)
            {
                Vec2 p = Vec2(-1, 0).rotated(float(a)) * MostPull * float(strength) / 100;
                Vec2 v = p * -Power, at = anchor + p;
                float miss = 1e9f;
                for (int k = 0; k < 160; k++)
                {
                    float t = float(k) * 0.02f;
                    Vec2 q = at + v * t + Vec2(0, 0.5f * g * t * t);
                    miss = min(miss, q.distance(goal));
                    if (q.y > Ground || q.y < Ground - 2000) break;
                }
                // Flatter shots first: a lob over is only for when nothing else reaches.
                miss += float(-a) * 0.3f;
                if (miss < bestMiss) { bestMiss = miss; best = p; }
            }
        print("aim at " + int(goal.x) + "," + int(goal.y) + ": pull " + int(best.x) + "," + int(best.y));
        return best;
    }

    // Watches the turds in flight: their trail, when they come to rest, and when they go off the edge.
    void follow(float dt)
    {
        trailTime += dt;
        Turd@ lead = null;
        for (uint i = 0; i < turds.length(); i++)
            if (!turds[i].resting) { @lead = turds[i]; break; }
        if (lead !is null && trailTime > 0.035f && lead.flown < 3)
        {
            trailTime = 0;
            trail.insertLast(lead.body.position);
        }
    }

    void restless(float dt)
    {
        bool anyMoving = false;
        for (int i = int(turds.length()) - 1; i >= 0; i--)
        {
            Turd@ t = turds[uint(i)];
            Vec2 at = t.body.position;
            if (at.y > Ground + 600 || at.x < -400 || at.x > right + 800)
            {
                t.body.destroy();
                turds.removeAt(uint(i));
                continue;
            }
            if (t.resting)
            {
                t.flies += dt;
                t.stink -= dt;
                if (t.stink <= 0)
                {
                    t.stink = random(0.3f, 0.7f);
                    Scene::burst("stink", at + Vec2(0, -t.radius), 1);
                }
                continue;
            }
            t.flown += dt;
            if (t.body.velocity.length() < 25 && abs(t.body.spin) < 60) t.still += dt;
            else t.still = 0;
            if (t.still > 0.8f || t.flown > 9)
                t.resting = true;
            else
                anyMoving = true;
        }
        if (mode == Flying && !anyMoving && modeTime > 0.5f)
        {
            calm += dt;
            if (calm > 0.6f)
            {
                calm = 0;
                if (foesLeft() > 0 && queue.length() > 0) hop();
                else mode = Hopping;      // judge() decides
            }
        }
        // Those that fell off the world.
        for (int i = int(enemies.length()) - 1; i >= 0; i--)
        {
            Vec2 at = enemies[uint(i)].body.position;
            if (at.y > Ground + 500 || at.x < -300 || at.x > right + 700) knockOut(uint(i));
        }
        for (int i = int(blocks.length()) - 1; i >= 0; i--)
        {
            Vec2 at = blocks[uint(i)].body.position;
            if (at.y > Ground + 500 || at.x > right + 700) smash(uint(i), at);
        }
    }

    // Whether everything has stopped moving, so the level can be judged.
    bool settled()
    {
        for (uint i = 0; i < turds.length(); i++)
            if (!turds[i].resting) return false;
        for (uint i = 0; i < blocks.length(); i++)
            if (blocks[i].stuff != Shelf && blocks[i].body.velocity.length() > 30) return false;
        for (uint i = 0; i < enemies.length(); i++)
            if (enemies[i].body.velocity.length() > 30) return false;
        return true;
    }

    void judge(float dt)
    {
        if (mode == Won || mode == Lost) return;
        bool escaped = false;
        for (uint i = 0; i < enemies.length(); i++) escaped = escaped || enemies[i].escaped;
        if (foesLeft() == 0)
        {
            calm += dt;
            if (calm > 1.4f && (settled() || calm > 4))
            {
                calm = 0;
                mode = Won;
                modeTime = 0;
                bonusLeft = int(queue.length());
                bonusTime = 0.8f;
                win.play(0.6f);
                flash = 0.6f;
                if (bonusLeft == 0) finish();
            }
        }
        else if ((queue.length() == 0 && mode == Hopping) || escaped)
        {
            calm += dt;
            if (calm > 1.5f && (settled() || calm > 5))
            {
                calm = 0;
                mode = Lost;
                modeTime = 0;
                print("level " + Progress::label(world, level) + " lost, " + foesLeft() + " left, score " + score);
                lose.play(0.6f);
            }
        }
    }

    void finish()
    {
        print("level " + Progress::label(world, level) + " won, score " + score + " of " + mostScore);
        nuggets = 1;
        if (float(score) >= float(mostScore) * 0.5f) nuggets = 2;
        if (float(score) >= float(mostScore) * 0.75f) nuggets = 3;
        if (score > best) { best = score; record = true; }
        Progress::record(world, level, nuggets, score);
        modeTime = 0;
    }

    // After the panel: on to the next level, or the map after a boss or the bonus, or the end after the last boss.
    void onward()
    {
        if (mode != Won) { begin(level); return; }
        if (world == Progress::Worlds && level == Progress::Boss) { leave("ending"); return; }
        int toWorld, toLevel;
        Progress::next(world, level, toWorld, toLevel);
        if (toWorld < 0) { leave("ending"); return; }
        if (oneWorld && autoplay) { load(world, level); return; }
        if (toWorld != world || level >= Progress::Boss) { Progress::choose(toWorld, toLevel); leave("map"); return; }
        load(toWorld, toLevel);
    }

    void leave(const string &in to)
    {
        music.stop(0.4f);
        Scene::timeScale = 1;
        Scene::gravity = Vec2(0, Gravity);
        clear();
        clearProps();
        Screens::replace(to);
    }

    // For autoplay: when to do the trick, as each kind wants.
    float autoTrick()
    {
        for (uint i = 0; i < turds.length(); i++)
        {
            Kind k = turds[i].kind;
            if (turds[i].tricked) continue;
            if (k == BeanBomb || k == Sticky || k == MegaDump) return 0.75f;
            if (k == Floater) return 0.4f;
            if (k == Boomerang) return 0.35f;
        }
        return 0.55f;
    }

    // The hidden Golden Turd: touch it with a turd to find it.
    void golden(float dt)
    {
        if (!goldenHere) return;
        goldenTime += dt;
        if (goldenFound) return;
        for (uint i = 0; i < turds.length(); i++)
            if (turds[i].body.position.distance(goldenAt) < turds[i].radius + 22)
            {
                goldenFound = true;
                Progress::markGolden(world, level);
                score += 5000;
                popup("GOLDEN TURD!", goldenAt + Vec2(0, -60), Art::Gold, 1.5f);
                Scene::burst("sparkle", goldenAt, 40);
                combo.play(0.7f, 0, 1.3f);
                flash = 0.5f;
                break;
            }
    }

    void drawGolden(Canvas@ c)
    {
        if (!goldenHere) return;
        float bob = sin(goldenTime * 3) * 4;
        if (goldenFound)
        {
            // Found before: just a faint outline where it was.
            c.alpha = 0.25f;
            Art::turd(c, goldenAt + Vec2(0, bob), 0, 16, Golden, 0, Vec2(1, 0), goldenTime);
            c.alpha = 1;
            return;
        }
        c.blend = BlendAdd;
        c.radial(goldenAt.x, goldenAt.y + bob, 46, 46, Color(0.5f, 0.4f, 0.1f), Color(0, 0, 0, 0));
        c.blend = BlendAlpha;
        Art::turd(c, goldenAt + Vec2(0, bob), sin(goldenTime * 2) * 8, 16, Golden, 1, Vec2(-1, 0), goldenTime);
        if (fraction(goldenTime * 0.7f) < 0.3f) Art::sparkle(c, goldenAt.x + 14, goldenAt.y - 18 + bob, 8, Art::GoldLight);
    }

    // ---------------------------------------------------------------- damage

    // Everything that can break, against everything else: the harder they pressed together, the more it hurts.
    void hits()
    {
        Vec2 at, normal;
        float impulse;
        for (int i = int(enemies.length()) - 1; i >= 0; i--)
        {
            if (uint(i) >= enemies.length()) continue;
            Enemy@ e = enemies[uint(i)];
            if (e.foe == Dryer) continue;
            float worst = 0;
            Vec2 where;
            Turd@ by = null;
            bool byBlock = false;
            for (uint k = 0; k < turds.length(); k++)
                if (Scene::contact(e.body, turds[k].body, at, normal, impulse))
                {
                    float f = felt(turds[k], impulse) * 1.4f * hitsAs(turds[k].kind);
                    if (f > worst) { worst = f; where = at; @by = turds[k]; byBlock = false; }
                }
            for (uint k = 0; k < blocks.length(); k++)
                if (Scene::contact(e.body, blocks[k].body, at, normal, impulse))
                {
                    float f = impulse * (Stuffs::density(blocks[k].stuff) > 1.2f ? 1.3f : 1.0f);
                    if (f > worst) { worst = f; where = at; @by = null; byBlock = !blocks[k].fixed; }
                }
            for (uint k = 0; k < enemies.length(); k++)
                if (k != uint(i) && Scene::contact(e.body, enemies[k].body, at, normal, impulse) && impulse > worst) { worst = impulse; where = at; @by = null; byBlock = false; }
            if (Scene::contact(e.body, floorBody, at, normal, impulse) && impulse > worst) { worst = impulse; where = at; @by = null; byBlock = false; }
            for (uint k = 0; k < rats.length(); k++)
                if (Scene::contact(e.body, rats[k].body, at, normal, impulse) && impulse + 200 > worst) { worst = impulse + 200; where = at; @by = null; }
            hardest = max(hardest, worst);
            shotHardest = max(shotHardest, worst);
            float damage = worst - 120;
            if (damage > 0)
            {
                e.byBlock = byBlock;
                hurtEnemy(e, damage, by !is null ? by.body.position : where, 0);
                if (e.health <= 0 && !e.boss) knockOut(uint(i));
                else if (e.health <= 0 && e.boss && e.foe != Cistern && e.foe != Croc) knockOut(uint(i));
                else if (damage > 60) ewws[randomInt(0, ewws.length() - 1)].play(0.35f, 0, random(1.1f, 1.3f));
            }
        }
        for (int i = int(blocks.length()) - 1; i >= 0; i--)
        {
            if (uint(i) >= blocks.length()) continue;
            Block@ b = blocks[uint(i)];
            if (b.fixed && b.most >= 1e8f) continue;
            float worst = 0;
            Vec2 where;
            Turd@ by = null;
            for (uint k = 0; k < turds.length(); k++)
                if (Scene::contact(b.body, turds[k].body, at, normal, impulse))
                {
                    Turd@ t = turds[k];
                    float f = felt(t, impulse) * 1.3f * hitsAs(t.kind);
                    if (t.kind == Golden && !b.golden && !b.fixed)
                    {
                        // The Golden Turd turns what it touches to gold.
                        b.golden = true;
                        score += 250;
                        popup("+250", b.body.position, Art::Gold, 0.7f);
                        Scene::burst("sparkle", b.body.position, 12);
                    }
                    // Corny's kernels go straight through paper, card and glass.
                    if (t.kind == Kernel && t.pierce > 0 && (b.stuff == Roll || b.stuff == Card || b.stuff == Cloth || b.stuff == Glass || b.stuff == Plastic))
                    {
                        t.pierce--;
                        f = 1e6f;
                    }
                    if (f > worst) { worst = f; where = at; @by = t; }
                }
            if (!b.fixed)
            {
                for (uint k = 0; k < blocks.length(); k++)
                    if (k != uint(i) && Scene::contact(b.body, blocks[k].body, at, normal, impulse) && impulse > worst) { worst = impulse; where = at; @by = null; }
                if (Scene::contact(b.body, floorBody, at, normal, impulse) && impulse > worst) { worst = impulse; where = at; @by = null; }
                for (uint k = 0; k < rats.length(); k++)
                    if (Scene::contact(b.body, rats[k].body, at, normal, impulse) && impulse + 150 > worst) { worst = impulse + 150; where = at; @by = null; }
            }
            hardest = max(hardest, worst);
            if (worst > 200 && worst < 1e5f) thud(b.stuff, worst);
            if (b.thrown && worst > 60) worst = 1e6f;
            float damage = worst - 150;
            if (damage > 0)
            {
                b.health -= damage;
                if (b.health <= 0) smash(uint(i), where);
            }
        }
    }

    // The sound of something of some stuff hitting something.
    void thud(Stuff s, float hard)
    {
        float loud = min(0.8f, hard / 1500);
        int k = Stuffs::thud(s);
        if (k == 0) rollThud.play(loud, 0, random(0.85f, 1.2f));
        else if (k == 1) cardThud.play(loud, 0, random(0.85f, 1.2f));
        else if (k == 2) { if (hardThud !is null) hardThud.play(loud, 0, random(0.85f, 1.15f)); else rollThud.play(loud, 0, random(0.5f, 0.65f)); }
        else if (k == 3) { if (glassThud !is null) glassThud.play(loud * 0.8f, 0, random(0.9f, 1.15f)); else cardThud.play(loud, 0, random(1.7f, 2.0f)); }
        else { if (squeak !is null) squeak.play(loud * 0.7f, 0, random(0.9f, 1.15f)); else pop.play(loud * 0.6f, 0, random(1.5f, 1.8f)); }
    }

    float lastSplat = 0;

    // What each flying turd hit hardest in the last step: it squashes, splats on what it hit and on the wall behind,
    // and throws off chunks. Sliding along the floor it leaves skid marks.
    void squelch(float dt)
    {
        Vec2 at, normal;
        float impulse;
        for (uint i = 0; i < turds.length(); i++)
        {
            Turd@ t = turds[i];
            t.wobbleTime += dt;
            t.wobble = max(0.0f, t.wobble - dt * 1.6f);
            if (t.resting) continue;
            float worst = 0;
            Vec2 where, facing;
            Entity@ hit = null;
            for (uint k = 0; k < blocks.length(); k++)
                if (Scene::contact(t.body, blocks[k].body, at, normal, impulse) && felt(t, impulse) > worst) { worst = felt(t, impulse); where = at; facing = normal; @hit = blocks[k].body; }
            for (uint k = 0; k < enemies.length(); k++)
                if (Scene::contact(t.body, enemies[k].body, at, normal, impulse) && felt(t, impulse) > worst) { worst = felt(t, impulse); where = at; facing = normal; @hit = enemies[k].body; }
            bool onFloor = Scene::contact(t.body, floorBody, at, normal, impulse);
            if (onFloor && felt(t, impulse) > worst) { worst = felt(t, impulse); where = at; facing = normal; @hit = floorBody; }
            // Skid marks while it slides on the floor.
            Vec2 v = t.body.velocity;
            t.skid -= dt;
            if (onFloor && abs(v.x) > 80 && t.skid <= 0)
            {
                t.skid = 0.04f;
                smear(floorBody, Vec2(t.body.position.x, Ground), v.x > 0 ? 0.0f : 180.0f, t.radius * 0.35f, 0, true);
            }
            if (worst < 150 || levelTime - t.lastHit < 0.1f) continue;
            t.lastHit = levelTime;
            if (t.kind == Sticky && !t.stuck && !t.tricked && hit !is null)
            {
                t.stuck = true;
                Scene::weld(t.body, hit is floorBody ? null : hit, where);
                popup("STUCK!", where + Vec2(0, -40), Color(1, 0.7f, 0.4f), 0.9f);
            }
            float hard = clamp(worst / 2500, 0, 1);
            // Squashed flat along the way it hit, then wobbling back like a jelly.
            // A soft one dents where it hit, deeper the harder, and wobbles back of itself.
            if (t.soft) t.body.softPoke(where, facing * -(250 + 650 * hard), t.radius * 1.1f);
            t.wobble = 0.25f + 0.45f * hard;
            t.wobbleTime = 0;
            t.wobbleAxis = facing.angle();
            Vec2 splash = v.lengthSquared() > 1 ? v.normalized() : facing;
            // The splat on what it hit, and a splatter on the wall behind, bigger for a harder hit.
            smear(hit, where, splash.angle(), t.radius * (0.6f + 0.8f * hard), 2 + int(hard * 5), false);
            if (worst > 900)
                wallSplat(where - splash * 8, splash.angle(), t.radius * (0.45f + 0.7f * hard));
            // Chunks, flying off back and up, and a spray.
            int pieces = 2 + int(hard * 7);
            for (int k = 0; k < pieces; k++)
            {
                Vec2 throwing = (facing * -1).rotated(random(-70, 70)) * random(180, 520) * (0.6f + hard) + Vec2(0, -random(80, 260));
                chunk(where - facing * 6, throwing, random(3.5f, 7) * (t.kind == Nugget ? 0.7f : 1));
            }
            Scene::burst("splat", where, 10 + uint(hard * 30));
            Scene::burst("spray", where, 8 + uint(hard * 20));
            uint size = worst > 1500 ? 2 : worst > 600 ? 1 : 0;
            splats[size].play(0.55f + 0.2f * float(size), 0, random(0.85f, 1.15f));
            shake = max(shake, 0.12f + 0.3f * hard);
        }
        // Chunks that come to rest, or land hard, become splats.
        for (int i = int(chunks.length()) - 1; i >= 0; i--)
        {
            Chunk@ k = chunks[uint(i)];
            k.life -= dt;
            float speed = k.body.velocity.length();
            bool landed = k.speed - speed > 140 && k.life < 2.9f;
            k.speed = speed;
            Vec2 p = k.body.position;
            if (landed || k.life <= 0 || p.y > Ground + 300)
            {
                if (p.y < Ground + 30)
                {
                    Entity@ under = Scene::nearest(p, k.radius + 8, 0xFFFF, k.body);
                    if (under !is null && isChunk(under)) @under = null;
                    if (under is null && p.y > Ground - k.radius - 6) @under = floorBody;
                    if (under !is null) smear(under, p, random(0, 360), k.radius * 1.3f, 1, false);
                    if (random() < 0.3f && levelTime - lastSplat > 0.08f)
                    {
                        lastSplat = levelTime;
                        splats[0].play(0.18f, 0, random(1.4f, 1.9f));
                    }
                }
                k.body.destroy();
                chunks.removeAt(uint(i));
            }
        }
    }

    bool isChunk(Entity@ e)
    {
        for (uint i = 0; i < chunks.length(); i++)
            if (chunks[i].body is e) return true;
        return false;
    }

    void chunk(const Vec2 &in at, const Vec2 &in velocity, float radius)
    {
        if (chunks.length() > 60) return;
        Chunk k;
        @k.body = Scene::spawn(at);
        k.body.circle(radius);
        k.body.gravity = 1;
        k.body.mass = 0.04f;
        k.body.friction = 1;
        k.body.velocity = velocity;
        k.body.spin = random(-600, 600);
        k.radius = radius;
        k.speed = velocity.length();
        k.life = 3;
        chunks.insertLast(k);
    }

    // A splat stuck to something: it moves and turns with it. `along` is the way it splashed, in the world.
    void smear(Entity@ on, const Vec2 &in at, float along, float size, int droplets, bool streak)
    {
        if (on is null || !on.alive) return;
        Smear m;
        @m.on = on;
        m.place = (at - on.position).rotated(-on.rotation);
        m.turn = along - on.rotation;
        m.size = size;
        if (streak)
        {
            // A skid mark: long and thin.
            m.spots.insertLast(Vec2(0, 0));
            m.sizes.insertLast(-1);
        }
        else
        {
            for (int i = 0; i < droplets + 3; i++)
            {
                // Droplets thrown forward, along the splash, and out to the sides.
                float a = random(-80, 80) * 3.14159f / 180, far = random(0.6f, 1.6f);
                m.spots.insertLast(Vec2(cos(a) * far, sin(a) * far * 0.8f));
                m.sizes.insertLast(random(0.12f, 0.3f));
            }
        }
        m.grow = streak ? 1.0f : 0.0f;
        smears.insertLast(m);
        while (smears.length() > 90) smears.removeAt(0);
    }

    // A splatter on the bathroom wall behind: big, splashing the way it went, with drips running down.
    void wallSplat(const Vec2 &in at, float along, float size)
    {
        Smear m;
        m.place = at;
        m.turn = along;
        m.size = size;
        m.wall = true;
        for (int i = 0; i < 9; i++)
        {
            float a = random(-100, 100) * 3.14159f / 180, far = random(0.7f, 2.1f);
            m.spots.insertLast(Vec2(cos(a) * far, sin(a) * far * 0.7f));
            m.sizes.insertLast(random(0.08f, 0.28f));
        }
        for (int i = 0; i < randomInt(1, 3); i++)
        {
            m.drips.insertLast(random(-0.6f, 0.6f));
            m.dripLong.insertLast(random(0.8f, 2.2f));
        }
        smears.insertLast(m);
        while (smears.length() > 90) smears.removeAt(0);
    }

    void splatAt(const Vec2 &in at, float impulse)
    {
        if (levelTime - lastSplat < 0.12f) return;
        lastSplat = levelTime;
        uint size = impulse > 1500 ? 2 : impulse > 600 ? 1 : 0;
        splats[size].play(0.5f + 0.2f * float(size), 0, random(0.9f, 1.15f));
        Scene::burst("splat", at, 6 + size * 6);
        shake = max(shake, 0.15f + 0.15f * float(size));
        swarm.scare(at, 160 + 80 * float(size));
        if (size == 2 && Scene::slowing == 0) Scene::slow(0.05f);
    }

    void knockOut(uint i)
    {
        Enemy@ e = enemies[i];
        Vec2 at = e.body.position;
        e.body.destroy();
        enemies.removeAt(i);
        // Each more in one shot is worth more: a combo.
        koShot++;
        int points = 5000 * koShot;
        score += points;
        print("knocked out an enemy; " + foesLeft() + " left");
        if (e.boss)
        {
            popup("BOSS FLUSHED!", at + Vec2(0, -160), Art::Gold, 1.8f);
            score += 25000;
            flushing.play(1, 0, 0.8f);
        }
        popup("" + points, at + Vec2(0, -30), Color(0.55f, 0.85f, 1), 1.1f);
        if (koShot >= 2)
        {
            array<string> calls = { "", "", "DOUBLE FLUSH!", "TRIPLE FLUSH!", "MEGA FLUSH!" };
            popup(calls[koShot > 4 ? 4 : koShot], at + Vec2(0, -110), Art::Gold, 1.5f);
            combo.play(0.6f, 0, 1 + 0.12f * float(koShot - 2));
            flash = 0.5f;
            Scene::slow(0.1f);
            shake = max(shake, 0.7f);
        }
        Scene::burst("poof", at, 16);
        Scene::burst("stink", at, 10);
        swarm.scare(at, 260);
        // The last one: slow motion as it goes.
        if (foesLeft() == 0) Scene::slow(1.1f, 0.25f);
        ewws[randomInt(0, ewws.length() - 1)].play(0.6f, 0, random(1.4f, 1.7f));
        pop.play(0.4f);
        shake = max(shake, 0.4f);
        calm = 0;
    }

    void smash(uint i, Vec2 at)
    {
        Block@ b = blocks[i];
        Vec2 middle = b.body.position;
        Vec2 v = b.body.velocity;
        float turn = b.body.rotation;
        b.body.destroy();
        blocks.removeAt(i);
        int points = b.golden ? 1000 : Stuffs::points(b.stuff);
        score += points;
        popup("" + points, middle, b.golden ? Art::Gold : Color(1, 1, 1), 0.8f);
        Scene::burst(Stuffs::dust(b.stuff), middle, 22);
        if (b.golden) Scene::burst("sparkle", middle, 16);
        thud(b.stuff, 1100);
        if (Stuffs::shatters(b.stuff))
        {
            if (shatter !is null) shatter.play(0.6f, 0, random(0.9f, 1.15f));
            else cardThud.play(0.5f, 0, random(2.1f, 2.4f));
        }
        // A bath bomb goes off: next frame, so what it breaks isn't broken while this is still counting.
        if (b.stuff == Bomb) bangs.insertLast(middle);
        // Scraps: a few pieces that tumble and go; shards for what shatters.
        bool shards = Stuffs::shatters(b.stuff);
        int many = shards ? 6 : 4;
        if (bits.length() > 80) many = 1;
        for (int k = 0; k < many; k++)
        {
            Bit s;
            s.w = max(4.0f, b.w * random(0.2f, shards ? 0.35f : 0.5f));
            s.h = max(4.0f, b.h * random(0.2f, shards ? 0.35f : 0.5f));
            @s.body = Scene::spawn(middle + Vec2(random(-0.3f, 0.3f) * b.w, random(-0.3f, 0.3f) * b.h).rotated(turn));
            s.body.box(s.w, s.h);
            s.body.gravity = 1;
            s.body.mass = 0.1f;
            s.body.rotation = turn;
            s.body.velocity = v + Vec2(random(-150, 150), random(-250, -50)) * (shards ? 1.5f : 1.0f);
            s.body.spin = random(-300, 300);
            s.color = b.golden ? Art::Gold : Stuffs::scrap(b.stuff, b.shade);
            s.life = random(1.5f, 2.5f);
            bits.insertLast(s);
        }
    }

    array<Vec2> bangs;

    void banging()
    {
        array<Vec2> now = bangs;
        bangs.resize(0);
        for (uint i = 0; i < now.length(); i++)
        {
            blast(now[i], 140, 7500, 0.9f, false);
            splats[2].play(0.8f, 0, 1.3f);
            popup("FIZZ BANG!", now[i] + Vec2(0, -40), Color(0.8f, 0.6f, 1), 1);
        }
    }

    void popup(const string &in text, const Vec2 &in at, const Color &in color, float size)
    {
        Popup p;
        p.text = text;
        p.at = at;
        p.color = color;
        p.size = size;
        popups.insertLast(p);
    }

    // ---------------------------------------------------------------- drawing

    void draw(Canvas@ c)
    {
        c.design(1280, 720);
        Vec2 jolt = Vec2(random(-1, 1), random(-1, 1)) * shake * 10 / zoom;
        Scene::camera(cam + jolt, zoom);
        c.push();
        c.translate(640, 360);
        c.scale(zoom, zoom);
        c.translate(-(cam.x + jolt.x), -(cam.y + jolt.y));
        Vec2 viewAt(cam.x - 720 / zoom, cam.y - 420 / zoom), viewSize(1440 / zoom, 840 / zoom);
        Backdrops::back(c, world, viewAt, viewSize, Ground, right, levelTime);
        propsBehind(c);
        drawGolden(c);
        for (uint i = 0; i < blocks.length(); i++)
            groundShadow(c, blocks[i].body.position.x, blocks[i].body.position.y + blocks[i].h * 0.5f, blocks[i].w * 0.6f);
        for (uint i = 0; i < enemies.length(); i++)
            groundShadow(c, enemies[i].body.position.x, enemies[i].body.position.y + enemies[i].radius, enemies[i].radius);
        for (uint i = 0; i < turds.length(); i++)
            groundShadow(c, turds[i].body.position.x, turds[i].body.position.y + turds[i].radius, turds[i].radius);
        toilet(c, 110);
        slingBack(c);
        for (uint i = 0; i < lastTrail.length(); i++)
            c.circle(lastTrail[i].x, lastTrail[i].y, 3, Color(0.3f, 0.18f, 0.08f, 0.18f));
        for (uint i = 0; i < trail.length(); i++)
            c.circle(trail[i].x, trail[i].y, i % 2 == 0 ? 4.0f : 2.5f, Color(0.35f, 0.2f, 0.08f, 0.5f));
        for (uint i = 0; i < smears.length(); i++) if (smears[i].wall) drawSmear(c, smears[i]);
        for (uint i = 0; i < blocks.length(); i++) drawBlock(c, blocks[i]);
        for (uint i = 0; i < bits.length(); i++)
        {
            Bit@ s = bits[i];
            c.push();
            c.translate(s.body.position.x, s.body.position.y);
            c.rotate(s.body.rotation);
            c.rect(-s.w * 0.5f, -s.h * 0.5f, s.w, s.h, fade(s.color, min(1.0f, s.life)));
            c.pop();
        }
        for (uint i = 0; i < enemies.length(); i++) drawEnemy(c, enemies[i]);
        for (int i = int(smears.length()) - 1; i >= 0; i--)
        {
            Smear@ m = smears[uint(i)];
            if (m.wall) continue;
            if (!m.on.alive) { smears.removeAt(uint(i)); continue; }
            drawSmear(c, m);
        }
        for (uint i = 0; i < chunks.length(); i++)
        {
            Chunk@ k = chunks[i];
            Vec2 p = k.body.position;
            c.circle(p.x, p.y, k.radius + 1.2f, Color(0.25f, 0.14f, 0.06f));
            c.circle(p.x, p.y, k.radius, Color(0.46f, 0.28f, 0.12f));
            c.circle(p.x - k.radius * 0.3f, p.y - k.radius * 0.3f, k.radius * 0.3f, Color(0.62f, 0.42f, 0.22f));
        }
        // The queue, waiting their turn, hopping on the spot.
        uint waiting = mode == Hopping || mode == Won || mode == Lost ? 0 : 1;
        for (uint i = waiting; i < queue.length(); i++)
        {
            Vec2 at = queuePlace(i - waiting);
            float r = radiusOf(queue[i]);
            float hopping = abs(sin(levelTime * 5 + float(i) * 1.7f)) * 8;
            drawTurd(c, Vec2(at.x, Ground - r - hopping), 0, r, queue[i], 0, Vec2(1, 0));
        }
        // The next one in the pouch, or on its way there.
        if (queue.length() > 0 && (mode == Ready || (mode == Hopping && foesLeft() > 0)))
        {
            float r = radiusOf(queue[0]);
            Vec2 at = pouchPlace();
            if (mode == Hopping)
            {
                float t = smooth(clamp(modeTime / 0.45f, 0, 1));
                Vec2 from = queuePlace(0);
                from.y = Ground - r;
                at = from.lerp(anchor + sag(), t) + Vec2(0, -sin(t * 3.14159f) * 120);
            }
            float p = pulled();
            c.push();
            c.translate(at.x, at.y);
            if (p > 0.01f)
            {
                // Squashed into the pants by the pull, as a spring is.
                c.rotate(pull.angle());
                c.scale(1 - 0.18f * p, 1 + 0.12f * p);
                c.rotate(-pull.angle());
            }
            Vec2 lookAt = p > 0.01f ? -pull : Vec2(1, -0.2f);
            drawTurd(c, Vec2(), lean(), r, queue[0], mode == Ready ? 1.01f + p : 0.0f, lookAt);
            c.pop();
            if (p > 0.6f)
            {
                // A drop of sweat.
                float drip = fraction(levelTime * 1.5f);
                Vec2 d = at + Vec2(-r * 0.75f, -r * 0.55f + drip * r * 0.6f);
                c.circle(d.x, d.y, 3.5f, Color(0.6f, 0.85f, 1, 1 - drip));
                c.circle(d.x, d.y - 3, 2, Color(0.6f, 0.85f, 1, 1 - drip));
            }
            if (mode == Ready && pull.length() > 25) aim(c, at);
        }
        for (uint i = 0; i < turds.length(); i++) drawFlying(c, turds[i]);
        slingFront(c);
        propsFront(c);
        Backdrops::front(c, world, viewAt, viewSize, Ground, right, levelTime);
        swarm.draw(c);
        c.pop();
        Scene::draw(c);
        propsDark(c);
        // Popups, in the world but drawn over the particles.
        for (uint i = 0; i < popups.length(); i++)
        {
            Popup@ p = popups[i];
            Vec2 s = Scene::toScreen(p.at);
            float a = clamp(2 - p.t * 1.5f, 0, 1);
            c.push();
            c.translate(s.x, s.y);
            float grow = p.size * (1 + 0.3f * max(0.0f, 0.15f - p.t) / 0.15f);
            // In with a bounce past its size, and back.
            float pop = p.t < 0.25f ? 0.4f + 0.9f * sin(p.t / 0.25f * 2.2f) : 1.0f;
            c.scale(grow * max(0.4f, pop), grow * max(0.4f, pop));
            Color light(min(1.0f, p.color.r + 0.35f), min(1.0f, p.color.g + 0.35f), min(1.0f, p.color.b + 0.35f), a);
            Art::letters(c, p.text, 0, -16, 32, fade(p.color, a), light, Color(Art::Ink.r, Art::Ink.g, Art::Ink.b, a), AlignCenter);
            c.pop();
        }
        hud(c);
    }

    // Corners, for a polygon.
    array<Vec2>@ shape(const Vec2 &in a, const Vec2 &in b, const Vec2 &in c)
    {
        array<Vec2> p = { a, b, c };
        return p;
    }
    array<Vec2>@ shape(const Vec2 &in a, const Vec2 &in b, const Vec2 &in c, const Vec2 &in d)
    {
        array<Vec2> p = { a, b, c, d };
        return p;
    }

    // A soft dark patch on the floor under what is near it, smaller and fainter the higher it is.
    void groundShadow(Canvas@ c, float x, float bottom, float w)
    {
        float up = Ground - bottom;
        if (up > 260 || up < -20) return;
        float k = 1 - max(0.0f, up) / 260;
        c.ellipse(x, Ground + 3, w * (0.6f + 0.4f * k), 6 * k + 2, Color(0.02f, 0.05f, 0.08f, 0.35f * k));
    }

    // A toilet seen from the side, facing the sling: the cistern against the wall, the lid up against it, the seat,
    // and the bowl curving down to its foot. Shaded from the window's side.
    void toilet(Canvas@ c, float x)
    {
        Color white(0.98f, 0.98f, 0.97f), shade(0.82f, 0.85f, 0.88f), edge(0.55f, 0.6f, 0.66f), dark(0.68f, 0.72f, 0.77f);
        float g = Ground, b = x - 70;
        // The pipe from the wall.
        c.rect(b - 30, g - 40, 40, 10, Color(0.75f, 0.77f, 0.8f));
        // The cistern, with its lid and handle.
        c.roundRect(b - 2, g - 252, 58, 136, 9, edge);
        c.roundRect(b, g - 250, 54, 132, 8, white);
        c.rect(b + 40, g - 246, 12, 124, shade);
        c.roundRect(b - 6, g - 258, 66, 14, 5, edge);
        c.roundRect(b - 4, g - 256, 62, 10, 4, white);
        c.roundRect(b + 50, g - 236, 22, 7, 3, Color(0.7f, 0.72f, 0.76f));
        c.circle(b + 52, g - 232, 5, Color(0.6f, 0.62f, 0.66f));
        // The bowl and its foot, in one outline.
        array<Vec2> bowl = {
            Vec2(b + 6, g - 118), Vec2(b + 150, g - 118), Vec2(b + 152, g - 108), Vec2(b + 146, g - 90), Vec2(b + 132, g - 70),
            Vec2(b + 112, g - 56), Vec2(b + 96, g - 48), Vec2(b + 98, g - 24), Vec2(b + 108, g - 6), Vec2(b + 110, g),
            Vec2(b + 30, g), Vec2(b + 34, g - 10), Vec2(b + 38, g - 34), Vec2(b + 30, g - 52), Vec2(b + 14, g - 72), Vec2(b + 6, g - 96) };
        array<Vec2> under = {
            Vec2(b + 112, g - 56), Vec2(b + 96, g - 48), Vec2(b + 98, g - 24), Vec2(b + 108, g - 6), Vec2(b + 110, g), Vec2(b + 84, g),
            Vec2(b + 80, g - 30), Vec2(b + 84, g - 50), Vec2(b + 110, g - 64) };
        c.polygon(bowl, white);
        c.polygon(under, shade);
        c.polygonLine(bowl, 3, edge);
        // A shine down the front of the bowl.
        c.line(b + 136, g - 100, b + 122, g - 78, 5, Color(1, 1, 1));
        c.line(b + 30, g - 92, b + 44, g - 70, 3, Color(0.88f, 0.9f, 0.92f));
        // The seat on the rim, and the lid up against the cistern.
        c.roundRect(b + 4, g - 128, 154, 12, 6, edge);
        c.roundRect(b + 6, g - 126, 150, 8, 4, Color(0.95f, 0.95f, 0.93f));
        c.roundRect(b + 52, g - 214, 15, 92, 6, edge);
        c.roundRect(b + 54, g - 212, 11, 88, 5, Color(0.95f, 0.95f, 0.93f));
        c.circle(b + 60, g - 126, 4, dark);
        // Something nasty still rising from it.
        for (int k = 0; k < 3; k++)
        {
            float t = fraction(levelTime * 0.4f + float(k) / 3.0f);
            float sway = sin(levelTime * 3 + float(k) * 2) * 6;
            c.line(b + 90 + float(k) * 18 + sway, g - 132 - t * 70, b + 94 + float(k) * 18 - sway, g - 150 - t * 70, 3, Color(0.55f, 0.75f, 0.2f, 0.5f * (1 - t)));
        }
    }

    // A plunger: a wooden handle and a red cup, here upside down as the sling's posts.
    void plunger(Canvas@ c, float x)
    {
        c.rect(x - 6, anchor.y - 5, 12, Ground - anchor.y, Color(0.72f, 0.5f, 0.28f));
        c.line(x - 3, anchor.y, x - 3, Ground, 2, Color(0.85f, 0.65f, 0.4f));
        c.arc(x, anchor.y - 2, 22, 22, 180, 360, Color(0.8f, 0.1f, 0.12f));
        c.ellipse(x, anchor.y - 2, 22, 6, Color(0.6f, 0.05f, 0.08f));
    }

    Vec2 postBack() { return Vec2(anchor.x + 22, anchor.y - 12); }
    Vec2 postFront() { return Vec2(anchor.x - 22, anchor.y - 12); }

    // How far the pull is, 0 to 1, and how the pouch leans: back from the way it will fire, a little.
    float pulled() { return mode == Ready ? pull.length() / MostPull : 0.0f; }
    float lean() { return pull.lengthSquared() > 25 ? clamp(deltaAngle(0, pull.angle() + 180), -60, 60) * 0.45f : 0.0f; }

    // An elastic band of the pants' waistband: white with a blue stripe, thinner as it stretches.
    void band(Canvas@ c, const Vec2 &in from, const Vec2 &in to, bool front)
    {
        float w = 7 - 3 * pulled();
        Color elastic = front ? Color(0.97f, 0.96f, 0.92f) : Color(0.85f, 0.84f, 0.8f);
        c.line(from.x, from.y, to.x, to.y, w + 2, Color(0.55f, 0.53f, 0.5f));
        c.line(from.x, from.y, to.x, to.y, w, elastic);
        c.line(from.x, from.y, to.x, to.y, w * 0.3f, Color(0.35f, 0.5f, 0.85f));
    }

    // Where the pants' sides are, for the bands to hold.
    Vec2 pantsSide(float side)
    {
        float r = queue.length() > 0 ? radiusOf(queue[0]) : 22;
        return pouchPlace() + Vec2(side * r * 1.15f, r * 0.45f).rotated(lean());
    }

    void slingBack(Canvas@ c)
    {
        plunger(c, anchor.x + 22);
        band(c, postBack(), pantsSide(1), false);
        // The seat of the pants, behind the turd that sits in it.
        float r = queue.length() > 0 ? radiusOf(queue[0]) : 22;
        c.push();
        Vec2 pouch = pouchPlace();
        c.translate(pouch.x, pouch.y);
        c.rotate(lean());
        array<Vec2> seat = { Vec2(-r * 1.15f, r * 0.35f), Vec2(r * 1.15f, r * 0.35f), Vec2(r * 1.05f, r * 0.95f), Vec2(r * 0.4f, r * 1.25f), Vec2(-r * 0.4f, r * 1.25f), Vec2(-r * 1.05f, r * 0.95f) };
        c.polygon(seat, Color(0.8f, 0.79f, 0.74f));
        c.polygonLine(seat, 2, Color(0.55f, 0.53f, 0.5f));
        c.pop();
    }

    // At rest the pants hang below the plungers' cups, where what sits in them is seen; pulled, they go with the pull.
    Vec2 sag() { return Vec2(0, 30) * (1 - clamp(pull.length() / 50, 0, 1)); }

    Vec2 pouchPlace()
    {
        if (mode == Ready && queue.length() > 0) return anchor + pull + sag();
        return anchor + sag();
    }

    void slingFront(Canvas@ c)
    {
        plunger(c, anchor.x - 22);
        // The front of the Y-fronts, over the turd's bottom: a waistband, a panel and the Y seam.
        float r = queue.length() > 0 ? radiusOf(queue[0]) : 22;
        Vec2 pouch = pouchPlace();
        c.push();
        c.translate(pouch.x, pouch.y);
        c.rotate(lean());
        array<Vec2> front = { Vec2(-r * 1.2f, r * 0.5f), Vec2(r * 1.2f, r * 0.5f), Vec2(r * 1.0f, r * 1.0f), Vec2(r * 0.35f, r * 1.3f), Vec2(0, r * 1.1f), Vec2(-r * 0.35f, r * 1.3f), Vec2(-r * 1.0f, r * 1.0f) };
        c.polygon(front, Color(0.98f, 0.97f, 0.94f));
        c.polygonLine(front, 2, Color(0.62f, 0.6f, 0.56f));
        c.roundRect(-r * 1.25f, r * 0.42f, r * 2.5f, r * 0.24f, r * 0.1f, Color(0.97f, 0.96f, 0.92f));
        c.line(-r * 1.2f, r * 0.54f, r * 1.2f, r * 0.54f, r * 0.08f, Color(0.35f, 0.5f, 0.85f));
        c.line(-r * 0.35f, r * 0.68f, 0, r * 0.92f, 2, Color(0.7f, 0.68f, 0.62f));
        c.line(r * 0.35f, r * 0.68f, 0, r * 0.92f, 2, Color(0.7f, 0.68f, 0.62f));
        c.line(0, r * 0.92f, 0, r * 1.1f, 2, Color(0.7f, 0.68f, 0.62f));
        c.pop();
        band(c, postFront(), pantsSide(-1), true);
    }

    // The first part of where it will go: flies, in a dotted line.
    void aim(Canvas@ c, const Vec2 &in from)
    {
        Vec2 v = pull * -Power;
        for (int i = 1; i <= 9; i++)
        {
            float t = float(i) * 0.05f;
            Vec2 p = from + v * t + Vec2(0, 0.5f * gravityNow() * t * t);
            float a = 1 - float(i) / 11.0f;
            c.circle(p.x, p.y, 3.5f, Color(0.15f, 0.15f, 0.15f, a));
            float flap = sin(levelTime * 60 + float(i)) * 2;
            c.ellipse(p.x - 3, p.y - 3 - flap, 3, 2, Color(1, 1, 1, a * 0.6f));
            c.ellipse(p.x + 3, p.y - 3 + flap, 3, 2, Color(1, 1, 1, a * 0.6f));
        }
    }

    void drawSmear(Canvas@ c, Smear@ m)
    {
        // On the wall behind it is fainter, soaked in, so it reads as behind what is in front.
        Color dark(0.3f, 0.17f, 0.07f, m.wall ? 0.55f : 1), wet(0.45f, 0.27f, 0.11f, m.wall ? 0.5f : 1), shine(0.68f, 0.48f, 0.27f, m.wall ? 0.35f : 0.8f);
        c.push();
        if (m.on !is null)
        {
            c.translate(m.on.position.x, m.on.position.y);
            c.rotate(m.on.rotation);
        }
        c.translate(m.place.x, m.place.y);
        // Drips first, straight down the wall, however it splashed.
        float s = m.size * (0.4f + 0.6f * m.grow);
        for (uint i = 0; i < m.drips.length(); i++)
        {
            float x = m.drips[i] * s;
            float down = s * m.dripLong[i] * min(1.0f, m.age / 3);
            // A thin run, thinner as it goes, ending in a drop.
            float w = s * 0.07f + 0.8f;
            c.line(x, 0, x, down * 0.6f, w * 1.6f, dark);
            c.line(x, down * 0.6f, x, down, w, dark);
            c.circle(x, down, w * 1.4f, dark);
        }
        c.rotate(m.turn);
        if (m.sizes.length() > 0 && m.sizes[0] < 0)
        {
            // A skid mark.
            c.ellipse(0, -1, s * 2.2f, s * 0.35f, Color(0.32f, 0.18f, 0.08f, 0.55f));
            c.pop();
            return;
        }
        for (uint i = 0; i < m.spots.length(); i++)
            c.circle(m.spots[i].x * s, m.spots[i].y * s, m.sizes[i] * s + 1.5f, dark);
        c.ellipse(0, 0, s * 0.85f + 1.5f, s * 0.6f + 1.5f, dark);
        for (uint i = 0; i < m.spots.length(); i++)
        {
            Vec2 p = m.spots[i] * s;
            c.circle(p.x, p.y, m.sizes[i] * s, wet);
            // A smear back to the middle from the nearer droplets.
            if (m.spots[i].length() < 1.2f) c.line(0, 0, p.x, p.y, m.sizes[i] * s * 1.4f, wet);
        }
        c.ellipse(0, 0, s * 0.85f, s * 0.6f, wet);
        c.ellipse(-s * 0.25f, -s * 0.2f, s * 0.28f, s * 0.13f, shine);
        c.pop();
    }

    // What the flies come to: each turd that has stopped, and the biggest splats up the wall, where they settle.
    void smellies(float dt)
    {
        swarm.clearPlaces();
        swarm.enterFrom = cam + Vec2(-660 / zoom, -160 / zoom);
        swarm.viewAt = cam - Vec2(640, 360) / zoom;
        swarm.viewSize = Vec2(1280, 720) / zoom;
        for (uint i = 0; i < turds.length(); i++)
        {
            Turd@ t = turds[i];
            if (!t.resting) continue;
            swarm.place(t.body.position + Vec2(0, -t.radius * 0.6f), t.kind == Nugget ? 1.0f : 2.5f);
        }
        int walls = 0;
        for (int i = int(smears.length()) - 1; i >= 0 && walls < 3; i--)
        {
            Smear@ m = smears[uint(i)];
            if (!m.wall || m.age < 1.5f || m.size < 18) continue;
            swarm.place(m.place, 1);
            walls++;
        }
        swarm.update(dt);
    }

    void drawFlying(Canvas@ c, Turd@ t)
    {
        Vec2 at = t.body.position;
        if (t.soft && t.body.isSoft)
        {
            drawSoftTurd(c, t);
            return;
        }
        // Stretched along the way it flies; squashed where it hit, wobbling back.
        Vec2 v = t.body.velocity;
        float stretch = t.resting ? 0.0f : clamp(v.length() / 4000, 0, 0.22f);
        float squash = t.wobble * cos(t.wobbleTime * 26);
        c.push();
        c.translate(at.x, at.y);
        if (stretch > 0.01f)
        {
            c.rotate(v.angle());
            c.scale(1 + stretch, 1 - stretch * 0.6f);
            c.rotate(-v.angle());
        }
        if (abs(squash) > 0.01f)
        {
            c.rotate(t.wobbleAxis);
            c.scale(1 - squash * 0.6f, 1 + squash * 0.5f);
            c.rotate(-t.wobbleAxis);
        }
        drawTurd(c, Vec2(), t.body.rotation, t.radius, t.kind, t.resting ? -1 : 1, v);
        c.pop();
    }

    // A soft turd, over its skin as it is now: the outline, the tiers bent with it, a shine, and a face that squashes
    // as it does.
    void drawSoftTurd(Canvas@ c, Turd@ t)
    {
        array<Vec2>@ skin = t.body.softPoints();
        uint n = skin.length();
        if (n < 3) return;
        Color dark(0.28f, 0.16f, 0.07f), body(0.48f, 0.29f, 0.13f), light(0.62f, 0.4f, 0.2f), shade(0.4f, 0.23f, 0.1f);
        Vec2 v = t.body.velocity;
        float mood = t.resting ? -1.0f : 1.0f;
        if (t.kind == Runny) { body = Color(0.6f, 0.4f, 0.18f); light = Color(0.78f, 0.58f, 0.32f); }
        c.polygon(skin, body);
        if (t.kind == Nugget || t.kind == Runny || !t.soft || t.left1 == t.right1)
        {
            c.polygonLine(skin, 2.5f, dark);
            Vec2 mid = t.body.position;
            float r = t.radius;
            // How squashed it is: across the skin through the middle.
            c.push();
            c.translate(mid.x, mid.y);
            c.rotate(t.body.rotation);
            c.circle(-r * 0.3f, -r * 0.35f, r * 0.25f, light);
            face(c, Vec2(), r, mood, v, t.body.rotation);
            c.pop();
            return;
        }
        // The tiers: a fold from one side to the other, sagging as the skin does.
        for (int k = 0; k < 2; k++)
        {
            Vec2 a = skin[uint(k == 0 ? t.left1 : t.left2)], b = skin[uint(k == 0 ? t.right1 : t.right2)];
            Vec2 across = b - a;
            Vec2 down = across.perpendicular() * -0.22f;
            if (down.y < 0) down = down * -1;
            array<Vec2> fold;
            for (int s = 0; s <= 8; s++)
            {
                float f = float(s) / 8;
                fold.insertLast(a + across * f + down * (4 * f * (1 - f)));
            }
            c.polyline(fold, 3.5f, dark);
            // Its shine, just below.
            array<Vec2> shine;
            for (int s = 2; s <= 4; s++)
            {
                float f = float(s) / 8;
                shine.insertLast(a + across * f + down * (4 * f * (1 - f)) + Vec2(0, 4));
            }
            c.polyline(shine, 2, light);
        }
        c.polygonLine(skin, 3, dark);
        // The face, between the bottom tier's fold and the next, turned and stretched as they are.
        Vec2 a = skin[uint(t.left1)], b = skin[uint(t.right1)];
        Vec2 across = b - a;
        float wide = max(0.05f, across.length() / (1.52f * t.radius));
        Vec2 up = across.perpendicular();
        if (up.y > 0) up = up * -1;
        Vec2 middle = (a + b) * 0.5f + up.normalized() * (-0.36f * t.radius);
        c.push();
        c.translate(middle.x, middle.y);
        c.rotate(across.angle());
        c.scale(clamp(wide, 0.7f, 1.4f), clamp(1 / wide, 0.7f, 1.4f));
        face(c, Vec2(), t.radius * 0.85f, mood, v, across.angle());
        c.pop();
        // A highlight on the top tier.
        Vec2 top = skin[uint(t.left2)] * 0.6f + skin[uint(t.right2)] * 0.4f + up.normalized() * (t.radius * 0.2f);
        c.ellipse(top.x, top.y, t.radius * 0.14f, t.radius * 0.08f, light);
    }

    void drawTurd(Canvas@ c, const Vec2 &in at, float rotation, float r, Kind kind, float mood, const Vec2 &in look)
    {
        Art::turd(c, at, rotation, r, kind, mood, look, levelTime);
    }

    void face(Canvas@ c, const Vec2 &in at, float r, float mood, const Vec2 &in look, float rotation)
    {
        Art::face(c, at, r, mood, look, rotation, levelTime);
    }

    void drawBlock(Canvas@ c, Block@ b)
    {
        if (b.look == 7) return;      // a planet: drawn with the props
        c.push();
        c.translate(b.body.position.x, b.body.position.y);
        c.rotate(b.body.rotation);
        float w = b.w, h = b.h, x = -w * 0.5f, y = -h * 0.5f;
        if (b.fixed && b.look == 3)
        {
            // A grate: bars that small things fall between.
            c.rect(x - 2.5f, y - 2.5f, w + 5, h + 5, Art::Ink);
            c.rect(x, y, w, h, Color(0.3f, 0.32f, 0.35f));
            for (float j = x + 6; j < x + w - 3; j += 12) c.rect(j, y + 2, 5, h - 4, Color(0.05f, 0.08f, 0.06f));
        }
        else if (b.fixed && b.look == 6)
        {
            // A switch: a red button on a plate; pressed in once it has been hit.
            bool pressed = b.health < b.most;
            c.roundRect(x - 3, y - 3, w + 6, h + 6, 6, Art::Ink);
            c.roundRect(x, y, w, h, 5, Color(0.6f, 0.62f, 0.66f));
            c.circle(0, 0, w * 0.32f + 2, Art::Ink);
            c.circle(0, pressed ? 2.0f : 0.0f, w * 0.32f, pressed ? Color(0.3f, 0.8f, 0.3f) : Art::Plunger);
            if (!pressed && fraction(levelTime) < 0.5f) c.circle(-w * 0.1f, -w * 0.1f, w * 0.1f, Color(1, 1, 1, 0.7f));
        }
        else if (b.fixed && b.look == 4)
        {
            c.polygon(Art::shape3(Vec2(0, y), Vec2(w * 0.5f + 2, y + h), Vec2(-w * 0.5f - 2, y + h)), Art::Ink);
            c.polygon(Art::shape3(Vec2(0, y + 4), Vec2(w * 0.5f - 2, y + h - 2), Vec2(-w * 0.5f + 2, y + h - 2)), Color(0.6f, 0.62f, 0.66f));
        }
        else if (b.round)
            Stuffs::draw(c, b.stuff, w, h, true, 1 - b.health / b.most, b.shade, levelTime, world, b.golden);
        else
        {
            float worn = b.most < 1e8f ? 1 - b.health / b.most : 0.0f;
            Stuffs::draw(c, b.stuff, w, h, false, worn, b.shade, levelTime, world, b.golden);
        }
        c.pop();
    }

    // A Scrubby: a toilet brush with a smug face, its handle up.
    void drawEnemy(Canvas@ c, Enemy@ e)
    {
        e.blink -= 1.0f / 60;
        if (e.blink < -0.12f) e.blink = random(1.5f, 4);
        e.hurt = max(0.0f, e.hurt - 1.0f / 60);
        // Scared when a turd flies near.
        float fear = 0;
        Vec2 at = e.body.position;
        Vec2 toward;
        for (uint i = 0; i < turds.length(); i++)
            if (!turds[i].resting)
            {
                float d = turds[i].body.position.distance(at);
                if (d < 300) { fear = max(fear, 1 - d / 300); toward = turds[i].body.position - at; }
            }
        if (mode == Ready && toward.lengthSquared() == 0) toward = anchor - at;
        if (e.foe != Scrubbie)
        {
            drawSquad(c, e, fear, toward);
            return;
        }
        float r = e.radius;
        c.push();
        c.translate(at.x, at.y);
        c.rotate(e.body.rotation);
        // The handle.
        c.line(0, -r * 0.6f, r * 0.5f, -r * 2.3f, 8, Color(0.2f, 0.45f, 0.85f));
        c.circle(r * 0.52f, -r * 2.35f, 6, Color(0.15f, 0.35f, 0.75f));
        // Bristles all round the head.
        Color bristle = e.hurt > 0 ? Color(1, 0.6f, 0.6f) : Color(0.86f, 0.95f, 1);
        for (int k = 0; k < 24; k++)
        {
            float a = float(k) * 15 * 3.14159f / 180;
            c.line(cos(a) * r * 0.6f, sin(a) * r * 0.6f, cos(a) * (r + 3), sin(a) * (r + 3), 3, Color(0.6f, 0.75f, 0.85f));
        }
        c.circle(0, 0, r * 0.85f, bristle);
        // The face: half-shut eyes, a smirk; wide eyes and an O when frightened; bruises as it is hurt.
        float worn = 1 - e.health / e.most;
        if (worn > 0.3f) c.circle(r * 0.3f, r * 0.25f, r * 0.2f, Color(0.6f, 0.45f, 0.8f, 0.5f));
        Vec2 eye = toward.lengthSquared() > 1 ? toward.normalized().rotated(-e.body.rotation) * 2.5f : Vec2();
        for (int side = -1; side <= 1; side += 2)
        {
            float ex = float(side) * r * 0.32f, ey = -r * 0.15f;
            c.circle(ex, ey, r * 0.24f, White);
            c.circle(ex + eye.x, ey + eye.y, r * 0.11f, Black);
            float lid = e.blink < 0 ? 1.0f : fear > 0.2f ? 0.0f : 0.45f;
            if (lid > 0) c.rect(ex - r * 0.26f, ey - r * 0.26f, r * 0.52f, r * 0.5f * lid, bristle);
            c.line(ex - r * 0.22f, ey - r * 0.32f - fear * 4, ex + r * 0.22f, ey - r * 0.3f - fear * 4 - float(side) * (1 - fear) * 3, 2.5f, Color(0.3f, 0.4f, 0.5f));
        }
        if (fear > 0.2f)
            c.ellipse(0, r * 0.42f, r * 0.14f, r * 0.12f + fear * r * 0.12f, Color(0.35f, 0.1f, 0.15f));
        else
            c.arc(r * 0.05f, r * 0.2f, r * 0.3f, 2.5f, 20, 110, Color(0.3f, 0.4f, 0.5f));
        c.pop();
    }

    string sixDigits(int n)
    {
        string d = "" + n;
        while (d.length() < 6) d = "0" + d;
        return d;
    }

    void hud(Canvas@ c)
    {
        // The arcade's line along the top: your score counting up, the best, which level.
        if (fraction(levelTime * 1.6f) < 0.6f || mode != Ready) Art::pixels(c, pixel, "1UP", 24, 12, Color(1, 0.3f, 0.25f), AlignLeft, 2);
        Art::letters(c, sixDigits(int(shown)), 22, 40, 30, Art::Cream, Color(1, 1, 1), Art::Ink, AlignLeft);
        Art::pixels(c, pixel, "HI-SCORE", 640, 12, Color(1, 0.3f, 0.25f), AlignCenter, 2);
        Art::pixels(c, pixel, sixDigits(best > int(shown) ? best : int(shown)), 640, 40, Art::Cream, AlignCenter, 2);
        Art::pixels(c, pixel, "WORLD " + Progress::label(world, level), 1256, 12, Art::Gold, AlignRight, 2);
        Art::pixels(c, tiny, upper(levelName), 1256, 42, Art::Cream, AlignRight, 2);
        banner(c);
        if (mode == Ready && world == 1 && level == 0 && queue.length() == 3 && levelTime > 2.6f && fraction(levelTime) < 0.7f)
            Art::pixels(c, pixel, Input::usingPad ? "PULL BACK WITH THE STICK, A TO LET RIP" : "DRAG THE TURD BACK AND LET GO", 640, 680, Art::Cream, AlignCenter, 2);
        // Until a level has been beaten, a reminder to use each turd's trick.
        if (mode == Flying && best == 0 && !autoplay)
            for (uint i = 0; i < turds.length(); i++)
                if (!turds[i].tricked && turds[i].flown > 0.15f && fraction(levelTime * 3) < 0.6f)
                {
                    Art::pixels(c, pixel, Input::usingPad ? "PRESS A FOR ITS TRICK!" : "CLICK NOW FOR ITS TRICK!", 640, 680, Art::Gold, AlignCenter, 2);
                    break;
                }
        if (mode != Won && mode != Lost) bossBar(c);
        if (showHits)
            c.text(small, "Hardest hit: " + int(hardest), 20, 90, Color(0.6f, 0.1f, 0.1f));
        if ((mode == Won || mode == Lost) && bonusLeft == 0 && modeTime > 0.3f)
            panel(c);
        Art::vignette(c, 0.3f);
        if (flash > 0) c.rect(0, 0, 1280, 720, Color(1, 1, 0.92f, flash * 0.6f));
        // The iris opening on a level.
        if (opened < 1)
        {
            float r = 40 + opened * opened * 900;
            c.ring(640, 400, r + 1000, 2000, Color(0.03f, 0.05f, 0.08f));
        }
    }

    string upper(const string &in text)
    {
        string big = text;
        for (uint i = 0; i < big.length(); i++)
            if (big[i] >= 97 && big[i] <= 122) big[i] = big[i] - 32;
        return big;
    }

    // The level's name on a banner that sweeps in and out, then LET RIP!
    void banner(Canvas@ c)
    {
        float t = levelTime;
        if (t > 2.8f || mode == Won || mode == Lost) return;
        if (t < 1.9f)
        {
            float x = t < 0.35f ? (1 - smooth(t / 0.35f)) * -1400 : t > 1.6f ? smooth((t - 1.6f) / 0.3f) * 1400 : 0.0f;
            c.push();
            c.translate(640 + x, 300);
            c.rotate(-3);
            c.rect(-900, -80, 1800, 160, Art::Ink);
            c.rect(-900, -72, 1800, 144, Art::Plunger);
            c.rect(-900, -72, 1800, 20, Color(1, 1, 1, 0.18f));
            c.rect(-900, 52, 1800, 20, Color(0, 0, 0, 0.15f));
            Art::pixels(c, pixel, "WORLD " + Progress::label(world, level), 0, -62, Art::Cream, AlignCenter, 2);
            Art::letters(c, upper(levelName), 0, -26, levelName.length() > 18 ? 44.0f : 58.0f, Art::Gold, Art::GoldLight, Art::Ink, AlignCenter, 0.3f, t, 0);
            c.pop();
        }
        else
        {
            float u = (t - 1.9f) / 0.9f;
            float s = u < 0.3f ? 0.3f + 0.9f * sin(u / 0.3f * 2.2f) : 1.0f;
            float a = clamp((1 - u) * 3, 0, 1);
            c.push();
            c.translate(640, 330);
            c.scale(s, s);
            c.rotate(-4);
            Art::letters(c, "LET RIP!", 0, -40, 80, Color(1, 0.35f, 0.2f, a), Color(1, 0.75f, 0.5f, a), Color(Art::Ink.r, Art::Ink.g, Art::Ink.b, a), AlignCenter);
            c.pop();
        }
    }

    void panel(Canvas@ c)
    {
        float t = smooth(clamp(modeTime / 0.35f, 0, 1));
        bool won = mode == Won;
        c.rect(0, 0, 1280, 720, Color(0.05f, 0.03f, 0.08f, 0.45f * t));
        if (won)
        {
            c.alpha = t * 0.5f;
            Art::sunburst(c, 640, 360, 900, 18, modeTime * 20, Color(1, 0.9f, 0.5f, 0.35f), Color(1, 0.9f, 0.5f, 0));
            c.alpha = 1;
        }
        c.push();
        c.translate(640, 370);
        float s = 0.6f + 0.4f * t + (t < 1 ? 0.08f * sin(t * 3.14159f) : 0);
        c.scale(s, s);
        c.alpha = t;
        Art::panel(c, -310, -230, 620, 460, won ? Color(0.3f, 0.17f, 0.1f) : Color(0.22f, 0.12f, 0.16f), won ? Color(0.85f, 0.6f, 0.15f) : Color(0.6f, 0.3f, 0.3f));
        if (won)
            Art::letters(c, "FLUSHED!", 0, -268, 76, Art::Gold, Art::GoldLight, Art::Ink, AlignCenter, 0.35f, modeTime, 2);
        else
            Art::letters(c, "STILL CLOGGED", 0, -258, 56, Color(1, 0.45f, 0.35f), Color(1, 0.75f, 0.65f), Art::Ink, AlignCenter, 0.2f, modeTime, 2);
        if (won)
        {
            // Golden nuggets, slammed in one by one.
            for (int i = 0; i < 3; i++)
            {
                float when = 0.45f + float(i) * 0.35f;
                float show = clamp((modeTime - when) / 0.18f, 0, 1);
                bool got = i < nuggets;
                c.push();
                c.translate(float(i - 1) * 110, -100 - (i == 1 ? 18 : 0));
                c.circle(0, 0, 42, Color(0, 0, 0, 0.3f));
                c.ring(0, 0, 42, 3, Color(0, 0, 0, 0.35f));
                if (got && show > 0)
                {
                    float big = 1 + 1.6f * (1 - show);
                    c.scale(big * (i == 1 ? 1.2f : 1.0f), big * (i == 1 ? 1.2f : 1.0f));
                    Art::sunburst(c, 0, 0, 60, 10, modeTime * 60, Color(1, 1, 0.6f, 0.4f), Color(1, 1, 0.6f, 0));
                    Art::gold(c, 28);
                    if (show >= 1 && modeTime - when < 0.3f) Art::sparkle(c, 24, -30, 16, Color(1, 1, 0.8f));
                }
                c.pop();
                if (got && modeTime - when > 0.18f && modeTime - when - 1.0f / 60 <= 0.18f) { slam.play(0.6f); shake = 0.25f; }
            }
        }
        if (!won)
        {
            // Big Brown, dazed, a lump on its head.
            Art::turd(c, Vec2(0, -128 + sin(modeTime * 3) * 4), sin(modeTime * 2) * 6, 46, BigBrown, -1, Vec2(), modeTime);
            for (int k = 0; k < 3; k++)
            {
                float a = modeTime * 3 + float(k) * 2.1f;
                Art::sparkle(c, cos(a) * 60, -190 + sin(a) * 12, 9, Art::Gold);
            }
        }
        float y = won ? -10.0f : -50.0f;
        Art::pixels(c, pixel, "SCORE", 0, y, Color(1, 0.4f, 0.3f), AlignCenter, 2);
        float counted = float(score) * clamp((modeTime - 0.3f) / 1.2f, 0, 1);
        Art::letters(c, sixDigits(int(counted)), 0, y + 30, 54, Art::Cream, Color(1, 1, 1), Art::Ink, AlignCenter);
        if (record && won && modeTime > 1.6f && fraction(modeTime * 3) < 0.65f)
            Art::pixels(c, pixel, "NEW RECORD!", 0, y + 94, Color(0.5f, 1, 0.4f), AlignCenter, 2);
        array<string> bristol = { "TYPE 1: CONSTIPATED. TRY AGAIN", "TYPE 2: HARD WORK", "TYPE 3: PRETTY SOLID", "TYPE 4: SMOOTH AND PERFECT" };
        uint type = won ? uint(nuggets) : 0;
        Art::pixels(c, tiny, "BRISTOL SCORE", 0, y + 128, Color(0.85f, 0.75f, 0.6f), AlignCenter, 2);
        Art::pixels(c, pixel, bristol[type], 0, y + 152, Art::Gold, AlignCenter, 2);
        if (modeTime > 1.2f)
        {
            string say = won ? (world == Progress::Worlds && level == Progress::Boss ? "THE END" : level >= Progress::Boss ? "TO THE MAP" : "NEXT LEVEL") : "TRY AGAIN";
            float w = Art::lettersWidth(say, 34) + 60;
            float pulse = 1 + 0.05f * sin(modeTime * 6);
            c.push();
            c.translate(0, 196);
            c.scale(pulse, pulse);
            c.roundRect(-w * 0.5f - 4, -30, w + 8, 60, 30, Art::Ink);
            c.roundRect(-w * 0.5f, -26, w, 52, 26, won ? Color(0.2f, 0.6f, 0.25f) : Art::Plunger);
            c.roundRect(-w * 0.5f + 10, -22, w - 20, 18, 9, Color(1, 1, 1, 0.22f));
            Art::letters(c, say, 0, -17, 34, Art::Cream, Color(1, 1, 1), Art::Ink, AlignCenter);
            c.pop();
            Art::pixels(c, tiny, Input::usingPad ? "X: AGAIN    B: MAP" : "R: AGAIN    ESC: MAP", 0, 236, Color(1, 1, 1, 0.6f), AlignCenter, 2);
            if (goldenHere && goldenFound) Art::pixels(c, tiny, "GOLDEN TURD FOUND", 0, -168, Art::Gold, AlignCenter, 2);
        }
        c.pop();
    }

    // A golden turd, for the nuggets.
    void drawGold(Canvas@ c)
    {
        Art::gold(c, 26);
    }
}
