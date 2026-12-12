// What the player has done, kept with Save: each level's nuggets (0 to 3; not there until it is cleared), its best
// score and whether its hidden Golden Turd was found, and which level to play next.
//
// Worlds are 1 to 6. In each, levels 0 to 14 are the fifteen levels, 15 the boss and 16 the bonus level.

namespace Progress
{
    const int Worlds = 6;
    const int Levels = 15;      // ordinary levels in a world
    const int Boss = 15;
    const int Bonus = 16;
    const int Slots = 17;       // levels, the boss and the bonus

    // The world names, from 1.
    string worldName(int world)
    {
        array<string> names = { "", "Bathroom Brawl", "Festival Portaloo Mayhem", "Do It In The Woods", "Down The Pipes",
                                "Number Two in Space", "The Royal Flush" };
        return world >= 1 && world <= Worlds ? names[uint(world)] : "";
    }

    // "1-1" to "1-15", "1-BOSS", "1-BONUS".
    string label(int world, int level)
    {
        if (level == Boss) return world + "-BOSS";
        if (level == Bonus) return world + "-BONUS";
        return world + "-" + (level + 1);
    }

    // Each world is kept in one save entry, "w1" to "w6" (the engine keeps only so many): a slot for each level,
    // separated by ";", each "nuggets,score,golden" with nuggets -1 if it has not been cleared.
    // The last read of each world, so the map can ask often without reading it again.
    array<string> readText(Worlds + 1);
    array<array<int>> readSlots(Worlds + 1);

    array<int> slotsOf(int world)
    {
        string text = Save::get("w" + world, "");
        if (readSlots[uint(world)].length() > 0 && readText[uint(world)] == text) return readSlots[uint(world)];
        array<int> all;
        uint at = 0;
        for (int l = 0; l < Slots; l++)
        {
            int n = -1, score = 0, golden = 0;
            int end = int(text.findFirst(";", at));
            string part = end < 0 ? text.substr(at) : text.substr(at, uint(end) - at);
            if (part.length() > 0)
            {
                int c1 = int(part.findFirst(","));
                int c2 = c1 < 0 ? -1 : int(part.findFirst(",", uint(c1) + 1));
                if (c1 >= 0 && c2 >= 0)
                {
                    n = parseInt(part.substr(0, uint(c1)));
                    score = parseInt(part.substr(uint(c1) + 1, uint(c2 - c1 - 1)));
                    golden = parseInt(part.substr(uint(c2) + 1));
                }
            }
            all.insertLast(n);
            all.insertLast(score);
            all.insertLast(golden);
            at = end < 0 ? text.length() : uint(end) + 1;
        }
        readText[uint(world)] = text;
        readSlots[uint(world)] = all;
        return all;
    }

    void keep(int world, const array<int> &in all)
    {
        string text = "";
        for (int l = 0; l < Slots; l++)
            text += (l > 0 ? ";" : "") + all[uint(l * 3)] + "," + all[uint(l * 3 + 1)] + "," + all[uint(l * 3 + 2)];
        Save::set("w" + world, text);
    }

    // 0 to 3, or -1 if it has not been cleared.
    int nuggets(int world, int level)
    {
        if (world < 1 || world > Worlds || level < 0 || level >= Slots) return -1;
        return slotsOf(world)[uint(level * 3)];
    }

    bool cleared(int world, int level)
    {
        return nuggets(world, level) >= 0;
    }

    int best(int world, int level)
    {
        if (world < 1 || world > Worlds || level < 0 || level >= Slots) return 0;
        return slotsOf(world)[uint(level * 3 + 1)];
    }

    bool foundGolden(int world, int level)
    {
        if (world < 1 || world > Worlds || level < 0 || level >= Slots) return false;
        return slotsOf(world)[uint(level * 3 + 2)] == 1;
    }

    // Kept only if better than before. Returns whether the score was a new best.
    bool record(int world, int level, int nuggetsWon, int score)
    {
        if (world < 1 || world > Worlds || level < 0 || level >= Slots) return false;
        array<int> all = slotsOf(world);
        uint i = uint(level * 3);
        if (nuggetsWon > all[i]) all[i] = nuggetsWon;
        bool better = score > all[i + 1];
        if (better) all[i + 1] = score;
        keep(world, all);
        return better;
    }

    void markGolden(int world, int level)
    {
        if (world < 1 || world > Worlds || level < 0 || level >= Slots) return;
        array<int> all = slotsOf(world);
        all[uint(level * 3 + 2)] = 1;
        keep(world, all);
    }

    // Forgets everything done in a world.
    void forget(int world)
    {
        Save::remove("w" + world);
    }

    // A world is open once the boss of the one before is beaten.
    bool worldOpen(int world)
    {
        if (world <= 1) return true;
        if (world > Worlds) return false;
        return cleared(world - 1, Boss);
    }

    // The first level of an open world is open; each other once the one before is cleared; the boss once all fifteen
    // are; the bonus once every Golden Turd in the world has been found.
    bool open(int world, int level)
    {
        if (!worldOpen(world)) return false;
        if (level == 0) return true;
        if (level < Levels) return cleared(world, level - 1);
        if (level == Boss) return cleared(world, Levels - 1);
        if (level == Bonus) return goldenCount(world) >= Levels;
        return false;
    }

    int goldenCount(int world)
    {
        int n = 0;
        for (int l = 0; l < Levels; l++) if (foundGolden(world, l)) n++;
        return n;
    }

    // Nuggets won in a world, and in all.
    int worldNuggets(int world)
    {
        int n = 0;
        for (int l = 0; l < Slots; l++) { int got = nuggets(world, l); n += got > 0 ? got : 0; }
        return n;
    }

    int totalNuggets()
    {
        int n = 0;
        for (int w = 1; w <= Worlds; w++) n += worldNuggets(w);
        return n;
    }

    int totalScore()
    {
        int n = 0;
        for (int w = 1; w <= Worlds; w++)
            for (int l = 0; l < Slots; l++) n += best(w, l);
        return n;
    }

    // Whether the whole game is done: Lord Flushington flushed.
    bool gameComplete()
    {
        return cleared(Worlds, Boss);
    }

    // The level the game screen is to play, set before going to it.
    void choose(int world, int level)
    {
        Save::set("playWorld", "" + world);
        Save::set("playLevel", "" + level);
    }

    int chosenWorld()
    {
        int w = parseInt(Save::get("playWorld", "1"));
        return w >= 1 && w <= Worlds ? w : 1;
    }

    int chosenLevel()
    {
        int l = parseInt(Save::get("playLevel", "0"));
        return l >= 0 && l < Slots ? l : 0;
    }

    // The next to play after this one, in order: the levels, then the boss, then the next world. The bonus comes
    // after the boss if it is open. -1 for the world when there is no more.
    void next(int world, int level, int &out toWorld, int &out toLevel)
    {
        toWorld = world;
        toLevel = level + 1;
        if (level == Boss && open(world, Bonus)) { toLevel = Bonus; return; }
        if (level >= Boss) { toWorld = world + 1; toLevel = 0; }
        if (toWorld > Worlds) toWorld = -1;
    }
}
