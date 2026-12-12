// Angry Turds: the end of the game. Big Brown leaps onto Lord Flushington's handle and flushes him down his own
// whirlpool; the Turds climb onto the gold throne while fireworks go off and Grandpa Log waves his tiny hat from his
// bubbling spa; THE END drops in; the credits come off a toilet roll unrolling down the screen; and last, all the
// nuggets and points you won, counted up.
//
// Accept, Start, Space or a click skips on to the next part; at the end it goes back to the title. -- autoplay runs it
// through by itself, a little faster, and goes back to the title at the end.

#include "shared:noises.as"
#include "shared:art.as"
#include "shared:progress.as"

// A spark of a firework, a drop of water or a scrap of confetti.
class Spark
{
    Vec2 at, v;
    float life = 1, full = 1, size = 4, turn = 0, spin = 0;
    Color color;
    int kind = 0;           // 0 a firework's spark, 1 confetti, 2 water, 3 a rocket going up
}

class Kept
{
    string key;
    Texture@ picture;
    float w, h, pad;
}

class EndingScreen : Screen
{
    Font@ pixel = Assets::font("shared:font/chunky.fnt", 24);
    Font@ tiny = Assets::font("shared:font/chunky.fnt", 14);
    Sound@ song = Assets::sound("shared:music/ending.xm");

    float time = 0;
    int phase = 0;              // 0 the flush, 1 the throne, 2 the credits, 3 the totals
    float phaseTime = 0;
    bool autoplay = false;
    float leaving = -1;
    array<Spark@> sparks;
    float nextRocket = 0;
    bool flushed = false, splashed = false, landed = false;
    float shakeScreen = 0;
    int nuggetsWon = 0, scoreWon = 0, goldensFound = 0;
    float counted = 0;          // 0 to 1, the totals counting up
    float lastTick = 0;
    array<float> hopsDone(6);

    Samples@ flushing, fanfare, boing, pop, bang, coin, tick, noo, tuneA, tuneB;
    Voice music, music2;
    bool musicOn = false, ownTune = false;

    array<Kept@> kept;
    Texture@ backdrop;
    int budget = 0;

    void onEnter()
    {
        array<string>@ given = System::arguments;
        for (uint i = 0; i < given.length(); i++) autoplay = autoplay || given[i] == "autoplay";
        nuggetsWon = Progress::totalNuggets();
        scoreWon = Progress::totalScore();
        for (int w = 1; w <= Progress::Worlds; w++) goldensFound += Progress::goldenCount(w);
        Samples@ quiet = Samples(64);
        @flushing = @fanfare = @boing = @pop = @bang = @coin = @tick = @noo = @tuneA = @tuneB = quiet;
        start(Coroutine(this.makeSounds));
        Input::wantsPointer = true;
    }

    void makeSounds()
    {
        @flushing = Noises::file("flush"); nextUpdate();
        array<float> fanNotes = { 523.3f, 523.3f, 523.3f, 659.3f, 784, 659.3f, 784, 1046.5f };
        @fanfare = Noises::tune(fanNotes, 0.11f, 0.6f, 0.5f); nextUpdate();
        array<float> boingNotes = { 196, 262, 330 };
        @boing = Noises::tune(boingNotes, 0.03f, 0.08f, 0.3f); nextUpdate();
        @bang = Noises::file("thud_card"); nextUpdate();
        array<float> popNotes = { 1200, 1600 };
        @pop = Noises::tune(popNotes, 0.02f, 0.05f, 0.2f); nextUpdate();
        array<float> coinNotes = { 988, 1319 };
        @coin = Noises::tune(coinNotes, 0.07f, 0.3f, 0.5f); nextUpdate();
        array<float> tickNotes = { 1760 };
        @tick = Noises::tune(tickNotes, 0.02f, 0.025f, 0.25f); nextUpdate();
        @noo = Noises::file("eww3"); nextUpdate();
        if (!song.failed) return;
        // A victory march of its own, if the ending's music hasn't come.
        array<float> tune = { 523.3f, 659.3f, 784, 1046.5f, 784, 659.3f, 784, 784, 698.5f, 880, 1046.5f, 880, 784, 698.5f, 659.3f, 659.3f,
                              587.3f, 698.5f, 880, 1174.7f, 1046.5f, 880, 784, 698.5f, 659.3f, 784, 1046.5f, 784, 1046.5f, 1046.5f, 1046.5f, 1046.5f };
        @tuneA = Noises::tune(tune, 0.15f, 0.15f, 0.5f); nextUpdate();
        array<float> low = { 130.8f, 196, 130.8f, 196, 174.6f, 220, 130.8f, 196, 146.8f, 220, 196, 246.9f, 130.8f, 196, 130.8f, 130.8f };
        @tuneB = Noises::tune(low, 0.3f, 0.3f, 0.5f); nextUpdate();
        ownTune = true;
    }

    void updateMusic()
    {
        if (musicOn) return;
        if (song.ready && !song.failed) { music = song.playMusic(1.0f, 1.0f); musicOn = true; }
        else if (song.failed && ownTune && phase >= 1)
        {
            music = tuneA.play(0.3f, 0, 1, true);
            music2 = tuneB.play(0.35f, 0, 1, true);
            musicOn = true;
        }
    }

    // ------------------------------------------------------------------ the parts, in turn

    float CreditsSpeed = 75;    // pixels of paper a second

    float phaseLength(int p)
    {
        if (p == 0) return 5.0f;
        if (p == 1) return 7.5f;
        if (p == 2) return 0.7f + (creditsLength() + 820) / CreditsSpeed;
        return 1e9f;
    }

    void next()
    {
        phase++;
        phaseTime = 0;
        if (phase == 1) { fanfare.play(0.6f); nextRocket = 0.6f; }
        if (phase == 3) { coin.play(0.6f); counted = 0; }
    }

    void update(float dt)
    {
        time += dt;
        phaseTime += dt * (autoplay && phase == 2 ? 2.0f : 1.0f);
        shakeScreen = max(0.0f, shakeScreen - dt * 2.5f);
        updateMusic();
        updateSparks(dt);
        if (leaving >= 0)
        {
            leaving += dt / 1.0f;
            if (leaving >= 1) { music.stop(); music2.stop(); Screens::replace("title"); }
            return;
        }
        bool go = Input::pressed("accept") || Input::pressed("fire") || Input::keyPressed("Space") || Input::keyPressed("Enter")
               || Input::mousePressed(0);
        if (phase < 3 && phaseTime > phaseLength(phase)) next();
        else if (go && time > 0.5f)
        {
            if (phase < 3) { pop.play(0.5f); next(); }
            else if (counted < 1) counted = 1;
            else { coin.play(0.7f); flushing.play(0.7f); leaving = 0; }
        }
        if (autoplay && phase == 3 && phaseTime > 5) { flushing.play(0.7f); leaving = 0; }

        if (phase == 0) updateFlush();
        if (phase >= 1)
        {
            nextRocket -= dt;
            if (nextRocket <= 0 && phase <= 3)
            {
                launch();
                nextRocket = phase == 1 ? random(0.35f, 0.7f) : random(0.8f, 1.6f);
            }
        }
        if (phase == 1)
        {
            // A boing as each of the Turds lands on the throne.
            for (int i = 0; i < 5; i++)
            {
                float landAt = climbStart(i) + 1.4f;
                if (hopsDone[uint(i)] == 0 && phaseTime > landAt) { hopsDone[uint(i)] = 1; boing.play(0.4f, 0, 0.8f + 0.1f * float(i)); }
            }
        }
        if (phase == 3)
        {
            float was = counted;
            counted = min(1.0f, counted + dt / 2.2f);
            if (counted < 1 && time - lastTick > 0.06f) { tick.play(0.25f, 0, 0.8f + counted); lastTick = time; }
            if (was < 1 && counted >= 1) fanfare.play(0.5f);
        }
    }

    void updateFlush()
    {
        float t = phaseTime;
        if (!landed && t > 1.55f) { landed = true; boing.play(0.5f); }
        if (!flushed && t > 1.65f) { flushed = true; flushing.play(0.9f); noo.play(0.6f, 0, 0.8f); shakeScreen = 0.6f; }
        if (!splashed && t > 3.6f)
        {
            splashed = true;
            bang.play(0.7f);
            shakeScreen = 1;
            for (int i = 0; i < 40; i++)
            {
                Spark s;
                s.at = Vec2(640 + random(-60, 60), 590);
                float a = random(200, 340) * 3.14159f / 180, speed = random(250, 700);
                s.v = Vec2(cos(a) * speed, sin(a) * speed);
                s.full = s.life = random(0.6f, 1.1f);
                s.kind = 2;
                s.size = random(4, 9);
                s.color = Color(0.55f, 0.85f, 1, 0.9f);
                sparks.insertLast(s);
            }
            confetti(640, 300, 60);
        }
    }

    // ------------------------------------------------------------------ fireworks and the like

    void launch()
    {
        Spark s;
        s.at = Vec2(random(160, 1120), 740);
        s.v = Vec2(random(-60, 60), -random(620, 820));
        s.full = s.life = random(0.75f, 1.0f);
        s.kind = 3;
        s.size = 4;
        s.color = Color(1, 0.9f, 0.6f);
        sparks.insertLast(s);
    }

    void burst(const Vec2 &in at)
    {
        array<Color> colors = { Art::Gold, Art::Plunger, Color(0.4f, 0.85f, 1), Color(0.5f, 1, 0.4f), Color(1, 0.5f, 0.9f), Art::Cream };
        Color a = colors[uint(random(0, 5.99f))], b = colors[uint(random(0, 5.99f))];
        int n = 34;
        for (int i = 0; i < n; i++)
        {
            Spark s;
            s.at = at;
            float ang = float(i) / float(n) * 6.2832f + random(-0.05f, 0.05f), speed = random(240, 380);
            s.v = Vec2(cos(ang) * speed, sin(ang) * speed);
            s.full = s.life = random(1.0f, 1.5f);
            s.kind = 0;
            s.size = random(3, 5);
            s.color = i % 2 == 0 ? a : b;
            sparks.insertLast(s);
        }
        bang.play(0.35f, (at.x - 640) / 640, random(0.8f, 1.3f));
    }

    void confetti(float x, float y, int n)
    {
        array<Color> colors = { Art::Gold, Art::Plunger, Color(0.4f, 0.85f, 1), Color(0.5f, 1, 0.4f), Color(1, 0.5f, 0.9f) };
        for (int i = 0; i < n; i++)
        {
            Spark s;
            s.at = Vec2(x, y);
            float a = random(0, 6.2832f), speed = random(150, 600);
            s.v = Vec2(cos(a) * speed, sin(a) * speed - 300);
            s.full = s.life = random(1.5f, 2.5f);
            s.kind = 1;
            s.size = random(6, 10);
            s.spin = random(-600, 600);
            s.color = colors[uint(i) % colors.length()];
            sparks.insertLast(s);
        }
    }

    void updateSparks(float dt)
    {
        for (int i = int(sparks.length()) - 1; i >= 0; i--)
        {
            Spark@ s = sparks[uint(i)];
            s.life -= dt;
            if (s.life <= 0)
            {
                if (s.kind == 3) burst(s.at);
                sparks.removeAt(uint(i));
                continue;
            }
            if (s.kind == 0) { s.v.y += 120 * dt; s.v = s.v * (1 - dt * 1.2f); }
            else if (s.kind == 1) { s.v.y += 500 * dt; s.v = s.v * (1 - dt * 2.5f); }
            else if (s.kind == 2) s.v.y += 1400 * dt;
            else s.v.y += 300 * dt;
            s.at += s.v * dt;
            s.turn += s.spin * dt;
        }
    }

    void drawSparks(Canvas@ c)
    {
        for (uint i = 0; i < sparks.length(); i++)
        {
            Spark@ s = sparks[i];
            float f = s.life / s.full;
            Color col = s.color;
            if (s.kind == 0)
            {
                col.a = min(1.0f, f * 1.5f);
                c.glow(s.at.x, s.at.y, s.size * 6, Color(col.r, col.g, col.b, col.a * 0.7f));
                c.rect(s.at.x - s.size * 0.6f, s.at.y - s.size * 0.6f, s.size * 1.2f, s.size * 1.2f, Color(1, 1, 1, col.a));
            }
            else if (s.kind == 1)
            {
                col.a = min(1.0f, f * 2);
                c.push();
                c.translate(s.at.x, s.at.y);
                c.rotate(s.turn);
                c.scale(1, abs(sin(s.turn * 0.04f)) + 0.15f);
                c.rect(-s.size * 0.5f, -s.size * 0.3f, s.size, s.size * 0.6f, col);
                c.pop();
            }
            else if (s.kind == 2)
            {
                col.a *= min(1.0f, f * 2);
                c.circle(s.at.x, s.at.y, s.size, col);
            }
            else
            {
                c.glow(s.at.x, s.at.y, 18, Color(1, 0.85f, 0.5f, 0.7f));
                c.line(s.at.x, s.at.y, s.at.x - s.v.x * 0.05f, s.at.y - s.v.y * 0.05f, 3, Color(1, 0.9f, 0.6f, 0.8f));
            }
        }
    }

    // ------------------------------------------------------------------ pictures kept

    Kept@ find(const string &in key)
    {
        for (uint i = 0; i < kept.length(); i++) if (kept[i].key == key) return kept[i];
        return null;
    }

    string colorKey(const Color &in c)
    {
        return int(c.r * 255) + "," + int(c.g * 255) + "," + int(c.b * 255) + "," + int(c.a * 255);
    }

    // Bubble letters, drawn once into a picture: they take many triangles, and a frame has room for only so many.
    void word(Canvas@ c, const string &in text, float x, float y, float size, const Color &in fill, const Color &in light, Align align = AlignLeft)
    {
        string key = text + "|" + size + "|" + colorKey(fill) + "|" + colorKey(light);
        Kept@ k = find(key);
        float wide = Art::lettersWidth(text, size);
        if (k is null)
        {
            int cost = int(text.length());
            if (cost > budget && budget < 30) return;
            budget -= cost;
            @k = Kept();
            k.key = key;
            k.pad = size * 0.35f;
            k.w = wide + k.pad * 2;
            k.h = size + k.pad * 2;
            uint pw = uint(ceil(min(2040.0f, k.w * 1.5f))), ph = uint(ceil(k.h * 1.5f));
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
            kept.insertLast(k);
        }
        if (k.picture is null) { Art::letters(c, text, x, y, size, fill, light, Art::Ink, align); return; }
        float left = align == AlignCenter ? x - wide * 0.5f : align == AlignRight ? x - wide : x;
        c.image(k.picture, left - k.pad, y - k.pad, k.w, k.h);
    }

    // ------------------------------------------------------------------ drawing

    void draw(Canvas@ c)
    {
        c.design(1280, 720);
        budget = 30;
        c.push();
        if (shakeScreen > 0) c.translate(sin(time * 70) * 10 * shakeScreen, cos(time * 53) * 6 * shakeScreen);
        throneRoom(c);
        if (phase == 0) flushScene(c);
        else
        {
            throneScene(c);
            spa(c, 1050, 612);
        }
        drawSparks(c);
        if (phase >= 1) theEnd(c);
        if (phase == 2) credits(c);
        if (phase == 3) totals(c);
        c.pop();
        Art::vignette(c, 0.4f);
        if (phase < 3 && time > 1) skipHint(c);
        if (time < 0.4f) c.rect(0, 0, 1280, 720, Color(0.03f, 0.06f, 0.1f, 1 - time / 0.4f));
        if (leaving >= 0) swirl(c);
    }

    void skipHint(Canvas@ c)
    {
        string say = Input::usingPad ? "A  SKIP" : (Input::hasMouse ? "CLICK TO SKIP" : "ENTER  SKIP");
        Art::pixels(c, tiny, say, 1260, 694, Color(1, 1, 1, 0.55f), AlignRight, 1);
    }

    void swirl(Canvas@ c)
    {
        float t = leaving;
        for (int k = 0; k < 14; k++)
        {
            float a0 = time * 400 + float(k) * 360 / 14;
            c.arc(640, 360, 120 + float(k % 4) * 110 + t * 300, 20 + t * 40, a0, a0 + 70, Color(0.4f, 0.75f, 0.95f, 0.5f * t));
        }
        c.circle(640, 360, 1500 * t * t, Color(0.03f, 0.06f, 0.1f, t * t));
    }

    // Lord Flushington's throne room: drawn once into a picture, as it doesn't move.
    void throneRoom(Canvas@ c)
    {
        if (backdrop is null)
        {
            @backdrop = Assets::picture(1280, 720);
            c.push();
            if (backdrop !is null && c.beginPicture(backdrop, Color(0, 0, 0, 1)))
            {
                room(c);
                c.endPicture();
                budget = 0;
            }
            else @backdrop = null;
            c.pop();
            if (backdrop is null) { room(c); return; }
        }
        c.image(backdrop, 0, 0, 1280, 720);
        // Light from the windows, turning slowly.
        Art::sunburst(c, 640, 250, 900, 16, time * 4, Color(1, 0.9f, 0.6f, 0.08f), Color(1, 1, 1, 0));
    }

    void room(Canvas@ c)
    {
        c.gradient(0, 0, 1280, 600, Color(0.42f, 0.06f, 0.15f), Color(0.68f, 0.14f, 0.24f));
        for (int k = 0; k < 16; k++) c.rect(float(k) * 84 + 30, 0, 10, 600, Color(0.95f, 0.72f, 0.25f, 0.3f));
        // Drapes either side.
        for (int s = 0; s < 2; s++)
        {
            float x = s == 0 ? 0.0f : 1280.0f, dir = s == 0 ? 1.0f : -1.0f;
            array<Vec2> drape = { Vec2(x, 0), Vec2(x + dir * 230, 0), Vec2(x + dir * 120, 260), Vec2(x + dir * 60, 600), Vec2(x, 600) };
            c.polygonLine(drape, 8, Art::Ink);
            c.polygon(drape, Color(0.55f, 0.05f, 0.12f));
            for (int k = 1; k < 4; k++) c.line(x + dir * float(k) * 50, 0, x + dir * float(k) * 22, 600, 5, Color(0.4f, 0.02f, 0.08f));
            c.line(x + dir * 100, 250, x + dir * 20, 300, 10, Art::Gold);
        }
        // Columns.
        array<float> xs = { 260, 1020 };
        for (uint i = 0; i < xs.length(); i++)
        {
            float x = xs[i];
            c.roundRect(x - 34, 60, 68, 520, 6, Art::Ink);
            c.rect(x - 30, 64, 60, 512, Art::Gold);
            for (int k = 1; k < 5; k++) c.rect(x - 30 + float(k) * 12 - 1.5f, 64, 3, 512, Art::GoldDark);
            c.rect(x - 30, 64, 10, 512, Color(1, 0.95f, 0.6f, 0.5f));
            c.roundRect(x - 50, 40, 100, 30, 6, Art::Ink);
            c.roundRect(x - 46, 44, 92, 22, 5, Art::GoldLight);
            c.roundRect(x - 50, 560, 100, 30, 6, Art::Ink);
            c.roundRect(x - 46, 564, 92, 22, 5, Art::GoldLight);
        }
        // Portraits of Lord Flushington, slightly crooked.
        for (int s = 0; s < 2; s++)
        {
            float x = s == 0 ? 420.0f : 860.0f;
            c.push();
            c.translate(x, 180);
            c.rotate(s == 0 ? -4.0f : 3.0f);
            c.roundRect(-58, -72, 116, 144, 8, Art::Ink);
            c.roundRect(-54, -68, 108, 136, 6, Art::Gold);
            c.rect(-42, -56, 84, 112, Color(0.2f, 0.15f, 0.3f));
            lord(c, 0, 52, 0.28f, 0, 0, 0);
            c.pop();
        }
        // The floor: marble, and a red carpet up the middle.
        c.rect(0, 592, 1280, 128, Color(0.95f, 0.93f, 0.9f));
        for (int i = 0; i < 26; i++)
            for (int j = 0; j < 4; j++)
            {
                if ((i + j) % 2 != 0) continue;
                float y0 = 596 + float(j * j) * 6 + float(j) * 18, y1 = 596 + float((j + 1) * (j + 1)) * 6 + float(j + 1) * 18;
                float s0 = 1 + float(j) * 0.15f, s1 = 1 + float(j + 1) * 0.15f;
                array<Vec2> tile = { Vec2(640 + float(i - 13) * 60 * s0, y0), Vec2(640 + float(i - 12) * 60 * s0, y0),
                                     Vec2(640 + float(i - 12) * 60 * s1, y1), Vec2(640 + float(i - 13) * 60 * s1, y1) };
                c.polygon(tile, Color(0.3f, 0.2f, 0.35f));
            }
        array<Vec2> carpet = { Vec2(560, 596), Vec2(720, 596), Vec2(780, 720), Vec2(500, 720) };
        c.polygon(carpet, Color(0.78f, 0.08f, 0.14f));
        c.line(520, 720, 572, 596, 4, Art::Gold);
        c.line(760, 720, 708, 596, 4, Art::Gold);
        c.rect(0, 588, 1280, 8, Art::Ink);
        c.rect(0, 590, 1280, 3, Color(1, 0.85f, 0.5f));
    }

    // ------------------------------------------------------------------ the flush

    // Lord Flushington: a gold-plated toilet with a crown for a lid, a monocle and a magnificent moustache. Drawn
    // standing at x, y (the bottom of his pedestal), s big. fear 0 to 1 makes him panic; handle turns his handle down.
    void lord(Canvas@ c, float x, float y, float s, float fear, float handle, float turn)
    {
        c.push();
        c.translate(x, y);
        c.scale(s, s);
        c.rotate(turn);
        // The pedestal and the bowl.
        array<Vec2> foot = { Vec2(-46, 0), Vec2(46, 0), Vec2(34, -70), Vec2(-34, -70) };
        c.polygonLine(foot, 8, Art::Ink);
        c.polygon(foot, Art::GoldDark);
        c.rect(-26, -66, 12, 62, Color(1, 0.9f, 0.5f, 0.5f));
        c.ellipse(0, -92, 100, 38, Art::Ink);
        c.ellipse(0, -92, 94, 32, Art::Gold);
        c.ellipse(0, -100, 82, 20, Art::GoldDark);
        c.ellipse(0, -100, 64, 13, Color(0.45f, 0.75f, 0.95f));
        c.arc(0, -92, 80, 6, 200, 250, Art::GoldLight);
        // The tank.
        c.roundRect(-74, -254, 148, 150, 16, Art::Ink);
        c.roundRect(-68, -248, 136, 138, 12, Art::Gold);
        c.rect(-60, -240, 14, 122, Color(1, 0.95f, 0.65f, 0.6f));
        c.roundRect(-68, -130, 136, 20, 8, Art::GoldDark);
        // The handle, on the right.
        c.push();
        c.translate(62, -224);
        c.rotate(handle * 35);
        c.roundRect(0, -7, 62, 14, 7, Art::Ink);
        c.roundRect(2, -4, 58, 8, 4, Color(0.85f, 0.85f, 0.9f));
        c.circle(62, 0, 12, Art::Ink);
        c.circle(62, 0, 9, Art::Plunger);
        c.pop();
        // The crown, for a lid.
        array<Vec2> crown = { Vec2(-78, -250), Vec2(-88, -318), Vec2(-44, -280), Vec2(0, -336), Vec2(44, -280), Vec2(88, -318), Vec2(78, -250) };
        c.polygonLine(crown, 9, Art::Ink);
        c.polygon(crown, Art::Gold);
        c.rect(-74, -268, 148, 16, Art::GoldDark);
        array<Color> gems = { Art::Plunger, Color(0.3f, 0.5f, 1), Color(0.3f, 0.85f, 0.4f) };
        for (int k = -1; k <= 1; k++)
        {
            c.circle(float(k) * 44, -260, 8, Art::Ink);
            c.circle(float(k) * 44, -260, 6, gems[uint(k + 1)]);
        }
        c.circle(0, -336, 9, Art::Ink);
        c.circle(0, -336, 6, Art::Plunger);
        c.circle(-88, -318, 7, Art::Ink);
        c.circle(88, -318, 7, Art::Ink);
        c.circle(-88, -318, 5, Art::GoldLight);
        c.circle(88, -318, 5, Art::GoldLight);
        // His face, on the tank.
        for (int side = -1; side <= 1; side += 2)
        {
            float ex = float(side) * 30, ey = -200;
            float big = 15 + fear * 6;
            c.circle(ex, ey, big + 3, Art::Ink);
            c.circle(ex, ey, big, White);
            c.circle(ex + (fear > 0.5f ? 0.0f : -3.0f), ey + (fear > 0.5f ? -2.0f : 1.0f), fear > 0.5f ? 4.0f : 7.0f, Black);
            if (fear < 0.5f)
                c.line(ex - float(side) * 22, ey - 28, ex + float(side) * 14, ey - 14, 7, Art::Ink);
            else
                c.line(ex - float(side) * 18, ey - 32, ex + float(side) * 14, ey - 38, 6, Art::Ink);
        }
        // A monocle, on its chain.
        c.ring(30, -200, 22 + fear * 6, 4, Art::Ink);
        c.ring(30, -200, 22 + fear * 6, 2, Art::GoldLight);
        c.line(50, -190, 58, -140, 2, Art::GoldDark);
        // The moustache: two great curls.
        for (int side = -1; side <= 1; side += 2)
        {
            float f = float(side);
            array<Vec2> tache = { Vec2(0, -172), Vec2(f * 22, -178), Vec2(f * 44, -172), Vec2(f * 58, -160), Vec2(f * 62, -146),
                                  Vec2(f * 54, -148), Vec2(f * 48, -158), Vec2(f * 34, -158), Vec2(f * 16, -160), Vec2(0, -158) };
            c.polygonLine(tache, 5, Art::Ink);
            c.polygon(tache, Color(0.85f, 0.82f, 0.78f));
            c.arc(f * 58, -152, 7, 3, f > 0 ? 270.0f : 90.0f, f > 0 ? 450.0f : 270.0f, Art::Ink);
        }
        // The mouth: a sneer, or a horrified O.
        if (fear > 0.5f)
        {
            c.ellipse(0, -138, 14, 14 * fear, Art::Ink);
            c.ellipse(0, -138, 10, 10 * fear, Color(0.4f, 0.05f, 0.05f));
        }
        else c.arc(0, -126, 14, 4, 200, 340, Art::Ink);
        c.pop();
    }

    void flushScene(Canvas@ c)
    {
        float t = phaseTime;
        float floor = 592;
        Vec2 lordAt(660, floor);
        float s = 1.05f;
        // The whirlpool opens under him once flushed.
        float whirl = clamp((t - 1.65f) / 0.5f, 0, 1) * (1 - clamp((t - 3.8f) / 0.6f, 0, 1));
        if (whirl > 0)
        {
            c.ellipse(lordAt.x, floor + 6, 230 * whirl, 46 * whirl, Art::Ink);
            c.ellipse(lordAt.x, floor + 6, 222 * whirl, 40 * whirl, Color(0.2f, 0.5f, 0.8f));
            c.push();
            c.translate(lordAt.x, floor + 6);
            c.scale(1, 0.2f);
            for (int k = 0; k < 8; k++)
            {
                float a0 = -time * 500 + float(k) * 45;
                c.arc(0, 0, (40 + float(k) * 24) * whirl, 10, a0, a0 + 110, Color(0.6f, 0.9f, 1, 0.8f));
            }
            c.circle(0, 0, 34 * whirl, Color(0.03f, 0.08f, 0.15f));
            c.pop();
        }
        // Lord Flushington: blustering, then round and round and down.
        float down = clamp((t - 1.9f) / 1.8f, 0, 1);
        float fear = t > 1.65f ? 1.0f : 0.0f;
        float handle = t > 1.55f ? min(1.0f, (t - 1.55f) / 0.1f) : 0.0f;
        if (down < 1)
        {
            float shrink = 1 - down * down;
            float bluster = t < 1.6f ? sin(time * 8) * 3 : 0.0f;
            float spin = down * down * 900;
            c.ellipse(lordAt.x, floor + 4, 110 * s * shrink, 16 * shrink, Color(0, 0, 0, 0.3f));
            c.push();
            c.translate(lordAt.x, floor - 150 * s * shrink);
            c.scale(shrink, shrink);
            c.rotate(spin);
            lord(c, 0, 150 * s, s, fear, handle, bluster);
            c.pop();
            if (t > 1.65f && t < 3.4f)
            {
                float wob = sin(time * 30) * 4;
                word(c, "NOOOOO!", lordAt.x + 170 + wob, 200 - (t - 1.65f) * 40, 50, Color(0.75f, 0.85f, 1), Color(1, 1, 1), AlignCenter);
            }
            if (t < 1.4f)
            {
                // His speech: on a gold plate.
                float grow = smooth(clamp(t / 0.3f, 0, 1));
                c.push();
                c.translate(900, 150);
                c.scale(grow, grow);
                c.roundRect(-210, -40, 420, 80, 20, Art::Ink);
                c.roundRect(-205, -35, 410, 70, 16, Art::Cream);
                array<Vec2> tail = { Vec2(-120, 32), Vec2(-80, 32), Vec2(-150, 90) };
                c.polygon(tail, Art::Cream);
                Art::pixels(c, pixel, "HOW DARE YOU, YOU", 0, -26, Art::Plunger, AlignCenter, 2);
                Art::pixels(c, pixel, "FILTHY LITTLE TURDS!", 0, 2, Art::Plunger, AlignCenter, 2);
                c.pop();
            }
        }
        // Big Brown: leaps from the left onto the handle, then back down to watch.
        Vec2 start(250, floor), knob(lordAt.x + (62 + 62) * s, floor - 224 * s), after(420, floor);
        Vec2 at;
        float squash = 0, mood = 1;
        if (t < 0.9f) { at = start; squash = abs(sin(time * 10)) * 0.2f; }
        else if (t < 1.55f)
        {
            float u = (t - 0.9f) / 0.65f;
            at = start + (knob - start) * u;
            at.y -= sin(u * 3.14159f) * 260;
        }
        else if (t < 2.1f) { at = knob + Vec2(0, 30 * min(1.0f, (t - 1.55f) / 0.1f)); squash = t < 1.7f ? 0.4f : 0.0f; }
        else if (t < 2.7f)
        {
            float u = (t - 2.1f) / 0.6f;
            at = (knob + Vec2(0, 30)) + (after - (knob + Vec2(0, 30))) * u;
            at.y -= sin(u * 3.14159f) * 120;
        }
        else { at = after; mood = t > 3.6f ? 1.3f : 0.6f; squash = t < 2.85f ? 0.4f : 0.0f; }
        float r = 52;
        c.ellipse(at.x, min(floor, at.y) + 4, r * 0.9f, 12, Color(0, 0, 0, at.y < floor - 10 ? 0.15f : 0.3f));
        c.push();
        c.translate(at.x, at.y);
        c.scale(1 + squash * 0.3f, 1 - squash * 0.25f);
        Art::turd(c, Vec2(0, -r * 0.95f), t > 0.9f && t < 1.55f ? 20.0f : sin(time * 4) * 4, r, BigBrown, mood, Vec2(1, -0.2f), time);
        c.pop();
        // FLUSHED!
        if (t > 3.6f)
        {
            float u = clamp((t - 3.6f) / 0.35f, 0, 1);
            float pop = u < 1 ? 1.4f - 0.4f * u : 1 + 0.04f * sin(time * 6);
            Art::sunburst(c, 640, 300, 420 * u, 16, time * 30, Color(1, 0.95f, 0.6f, 0.5f), Color(1, 0.95f, 0.6f, 0));
            c.push();
            c.translate(640, 300);
            c.scale(pop, pop);
            c.rotate(-6 + sin(time * 3) * 3);
            word(c, "FLUSHED!", 0, -60, 120, Color(0.45f, 0.8f, 1), Color(0.85f, 0.97f, 1), AlignCenter);
            c.pop();
        }
    }

    // ------------------------------------------------------------------ the throne

    float climbStart(int i)
    {
        return 0.2f + float(i) * 0.55f;
    }

    void throneScene(Canvas@ c)
    {
        float x = 500, floor = 592;
        float rise = phase == 1 ? smooth(clamp(phaseTime / 0.5f, 0, 1)) : 1.0f;
        c.push();
        c.translate(x, floor);
        c.scale(0.86f, 0.86f);
        c.translate(-x, -floor);
        c.push();
        c.translate(x, floor + (1 - rise) * 500);
        throne(c);
        c.pop();
        // Who goes where: Big Brown on the seat, the Nuggets on the arms, a Nugget on top.
        array<Vec2> perches = { Vec2(x, floor - 170), Vec2(x - 150, floor - 250), Vec2(x + 150, floor - 250),
                                Vec2(x, floor - 506), Vec2(x - 250, floor) };
        array<float> sizes = { 66, 30, 22, 20, 40 };
        for (int i = 0; i < 5; i++)
        {
            float t = phase == 1 ? (phaseTime - climbStart(i)) / 1.4f : 2.0f;
            if (t < 0) continue;
            Vec2 perch = perches[uint(i)];
            Vec2 start(-80 - float(i) * 30, floor), base(x - 300 + float(i) * 10, floor);
            if (i == 4) base = perch;
            Vec2 at;
            float squash = 0;
            if (t < 0.55f)
            {
                float u = t / 0.55f;
                at = start + (base - start) * u;
                at.y -= abs(sin(u * 3.14159f * 3)) * 40;
            }
            else if (t < 1)
            {
                float u = (t - 0.55f) / 0.45f;
                at = base + (perch - base) * u;
                at.y -= sin(u * 3.14159f) * 160;
            }
            else
            {
                at = perch;
                squash = t < 1.2f ? sin((t - 1) / 0.2f * 3.14159f) : 0.0f;
                at.y -= abs(sin(time * 3 + float(i))) * 6;
            }
            float r = sizes[uint(i)];
            Kind kind = i == 0 || i == 4 ? BigBrown : i == 1 ? Nuggets : Nugget;
            float mood = t >= 1 ? (fraction(time * 0.5f + float(i) * 0.2f) < 0.5f ? 0.8f : 0.0f) : 1.0f;
            c.push();
            c.translate(at.x, at.y);
            c.scale(1 + squash * 0.25f, 1 - squash * 0.25f);
            float lift = kind == BigBrown ? r * 0.95f : kind == Nuggets ? r * 0.82f : r + 2;
            Art::turd(c, Vec2(0, -lift), sin(time * 4 + float(i)) * 6, r, kind, mood, Vec2(0, -1), time);
            c.pop();
        }
        c.pop();
    }

    void throne(Canvas@ c)
    {
        // Legs and the step.
        c.roundRect(-180, -24, 360, 30, 8, Art::Ink);
        c.roundRect(-176, -20, 352, 22, 6, Color(0.78f, 0.08f, 0.14f));
        c.rect(-140, -110, 24, 90, Art::Ink);
        c.rect(116, -110, 24, 90, Art::Ink);
        c.rect(-136, -106, 16, 86, Art::GoldDark);
        c.rect(120, -106, 16, 86, Art::GoldDark);
        // The back, with its velvet and its crown.
        c.roundRect(-124, -440, 248, 330, 30, Art::Ink);
        c.roundRect(-118, -434, 236, 318, 26, Art::Gold);
        c.roundRect(-92, -404, 184, 270, 18, Art::GoldDark);
        c.roundRect(-86, -398, 172, 258, 16, Color(0.7f, 0.08f, 0.16f));
        for (int k = 0; k < 4; k++)
            for (int j = 0; j < 5; j++)
                c.circle(-60 + float(k) * 40, -370 + float(j) * 52, 3, Color(1, 0.8f, 0.3f, 0.7f));
        array<Vec2> crown = { Vec2(-70, -432), Vec2(-80, -490), Vec2(-36, -460), Vec2(0, -510), Vec2(36, -460), Vec2(80, -490), Vec2(70, -432) };
        c.polygonLine(crown, 8, Art::Ink);
        c.polygon(crown, Art::Gold);
        c.circle(0, -470, 9, Art::Ink);
        c.circle(0, -470, 6, Art::Plunger);
        // The seat and the cushion.
        c.roundRect(-150, -172, 300, 70, 16, Art::Ink);
        c.roundRect(-144, -166, 288, 58, 12, Art::Gold);
        c.rect(-136, -160, 272, 10, Art::GoldLight);
        c.roundRect(-110, -186, 220, 30, 14, Art::Ink);
        c.roundRect(-106, -182, 212, 22, 11, Color(0.75f, 0.1f, 0.18f));
        // Arms, with gold balls.
        for (int s = -1; s <= 1; s += 2)
        {
            float ax = float(s) * 150;
            c.roundRect(ax - 32, -252, 64, 90, 14, Art::Ink);
            c.roundRect(ax - 27, -247, 54, 80, 10, Art::Gold);
            c.rect(ax - 22, -242, 10, 70, Art::GoldLight);
        }
        Art::sparkle(c, -90 + sin(time * 2) * 40, -420, 10 + 6 * sin(time * 6), Color(1, 1, 0.85f));
        Art::sparkle(c, 100, -200 + sin(time * 1.6f) * 30, 8 + 5 * sin(time * 5 + 1), Color(1, 1, 0.85f));
    }

    // Grandpa Log in his bubbling spa, waving his tiny hat.
    void spa(Canvas@ c, float x, float floor)
    {
        float rise = phase == 1 ? smooth(clamp((phaseTime - 0.6f) / 0.6f, 0, 1)) : 1.0f;
        c.push();
        c.translate(x + (1 - rise) * 500, floor);
        // Steam.
        for (int k = 0; k < 10; k++)
        {
            float u = fraction(time * 0.35f + float(k) * 0.1f);
            float sx = -110 + float(k % 5) * 55 + sin(u * 6 + float(k)) * 14;
            c.glow(sx, -140 - u * 220, 26 + u * 40, Color(1, 1, 1, 0.3f * sin(u * 3.14159f)));
        }
        // The tub's inside, Grandpa, then the front of the tub.
        c.ellipse(0, -132, 152, 34, Art::Ink);
        c.ellipse(0, -132, 144, 28, Color(0.35f, 0.22f, 0.12f));
        c.ellipse(0, -128, 132, 22, Color(0.45f, 0.78f, 0.9f));
        grandpa(c, -20, -150);
        c.ellipse(0, -126, 134, 16, Color(0.55f, 0.85f, 0.95f, 0.75f));
        for (int k = 0; k < 9; k++)
        {
            float u = fraction(time * 1.3f + float(k) * 0.37f);
            float bx = -110 + float(k) * 27 + sin(time * 2 + float(k)) * 5;
            c.circle(bx, -126 - u * 16, 4 + u * 5, Color(1, 1, 1, 0.8f * (1 - u)));
            c.ring(bx, -126 - u * 16, 4 + u * 5, 1.5f, Color(0.3f, 0.5f, 0.6f, 0.6f * (1 - u)));
        }
        c.roundRect(-150, -126, 300, 126, 14, Art::Ink);
        c.roundRect(-144, -122, 288, 116, 10, Color(0.62f, 0.4f, 0.22f));
        for (int k = 1; k < 8; k++) c.rect(-144 + float(k) * 36 - 1.5f, -122, 3, 116, Color(0.45f, 0.28f, 0.15f));
        for (int k = 0; k < 2; k++)
        {
            c.rect(-150, -100 + float(k) * 60, 300, 12, Art::Ink);
            c.rect(-146, -97 + float(k) * 60, 292, 6, Color(0.7f, 0.72f, 0.78f));
        }
        c.ellipse(0, -128, 150, 12, Art::Ink);
        c.ellipse(0, -128, 146, 8, Color(0.72f, 0.5f, 0.3f));
        // A rubber duck bobbing.
        float dy = sin(time * 2.4f) * 4;
        c.ellipse(80, -140 + dy, 18, 13, Art::Ink);
        c.ellipse(80, -140 + dy, 15, 10, Color(1, 0.85f, 0.15f));
        c.circle(92, -154 + dy, 11, Art::Ink);
        c.circle(92, -154 + dy, 8.5f, Color(1, 0.85f, 0.15f));
        c.polygon(Art::shape3(Vec2(99, -157 + dy), Vec2(110, -153 + dy), Vec2(99, -150 + dy)), Color(1, 0.5f, 0.1f));
        c.circle(94, -157 + dy, 2, Black);
        c.pop();
        // A sign.
        if (rise >= 1)
            Art::pixels(c, tiny, "GRANDPA'S SPA", x, floor - 82, Art::Cream, AlignCenter, 2);
    }

    void grandpa(Canvas@ c, float x, float y)
    {
        float r = 50;
        float bob = sin(time * 2) * 3;
        c.push();
        c.translate(x, y + bob);
        // His arm, waving the hat.
        float wave = sin(time * 6) * 25;
        float ax = r * 0.75f, ay = -r * 0.2f;
        float hx = ax + 40 + wave * 0.6f, hy = ay - 70 - abs(wave) * 0.3f;
        c.line(ax, ay, hx, hy + 8, 12, Art::Ink);
        c.line(ax, ay, hx, hy + 8, 7, Art::Poo);
        c.circle(hx, hy + 8, 9, Art::Ink);
        c.circle(hx, hy + 8, 6, Art::PooLight);
        c.push();
        c.translate(hx, hy);
        c.rotate(wave * 0.8f);
        tinyHat(c, 0, 0, 0.8f);
        c.pop();
        Art::turd(c, Vec2(0, -r * 0.6f), sin(time * 1.5f) * 4, r, BigBrown, 0, Vec2(-1, 0.2f), time);
        // Bushy white eyebrows, spectacles, and a walrus moustache.
        float fy = -r * 0.6f + r * 0.05f;
        for (int side = -1; side <= 1; side += 2)
        {
            float ex = float(side) * r * 0.36f * 0.85f, ey = fy - r * 0.1f * 0.85f;
            c.ellipse(ex, ey - r * 0.32f, r * 0.24f, r * 0.08f, Color(0.95f, 0.95f, 0.92f));
            c.ring(ex, ey, r * 0.3f, 3, Color(0.85f, 0.75f, 0.3f));
        }
        c.line(-r * 0.05f, fy - r * 0.08f, r * 0.05f, fy - r * 0.08f, 3, Color(0.85f, 0.75f, 0.3f));
        array<Vec2> tache = { Vec2(-r * 0.5f, fy + r * 0.48f), Vec2(-r * 0.38f, fy + r * 0.2f), Vec2(0, fy + r * 0.16f),
                              Vec2(r * 0.38f, fy + r * 0.2f), Vec2(r * 0.5f, fy + r * 0.48f), Vec2(r * 0.3f, fy + r * 0.4f),
                              Vec2(r * 0.15f, fy + r * 0.48f), Vec2(0, fy + r * 0.36f), Vec2(-r * 0.15f, fy + r * 0.48f),
                              Vec2(-r * 0.3f, fy + r * 0.4f) };
        c.polygonLine(tache, 4, Art::Ink);
        c.polygon(tache, Color(0.93f, 0.92f, 0.88f));
        c.pop();
    }

    void tinyHat(Canvas@ c, float x, float y, float s)
    {
        c.roundRect(x - 26 * s, y - 4 * s, 52 * s, 10 * s, 5 * s, Art::Ink);
        c.roundRect(x - 23 * s, y - 2 * s, 46 * s, 6 * s, 3 * s, Color(0.2f, 0.18f, 0.2f));
        c.roundRect(x - 16 * s, y - 34 * s, 32 * s, 34 * s, 4 * s, Art::Ink);
        c.roundRect(x - 13 * s, y - 31 * s, 26 * s, 30 * s, 3 * s, Color(0.22f, 0.2f, 0.24f));
        c.rect(x - 13 * s, y - 10 * s, 26 * s, 6 * s, Art::Plunger);
    }

    // THE END, dropping in a letter at a time.
    void theEnd(Canvas@ c)
    {
        string text = "THE END";
        float size = phase == 1 ? 100.0f : 70.0f;
        float y = phase == 1 ? 26.0f : 20.0f;
        float since = phase == 1 ? phaseTime - 3.2f : 10.0f;
        if (since < 0) return;
        float along = 640 - Art::lettersWidth(text, size) * 0.5f;
        if (phase == 1 && since < 0.6f) Art::sunburst(c, 640, y + size * 0.5f, 500 * since / 0.6f, 16, time * 20, Color(1, 0.95f, 0.6f, 0.4f), Color(1, 1, 1, 0));
        for (uint i = 0; i < text.length(); i++)
        {
            string ch = text.substr(i, 1);
            float t = clamp((since - float(i) * 0.08f) / 0.45f, 0, 1);
            if (ch != " " && t > 0)
            {
                float fall = t < 0.7f ? 1 - (t / 0.7f) * (t / 0.7f) : -0.12f * sin((t - 0.7f) / 0.3f * 3.14159f);
                float bob = sin(time * 3 - float(i) * 0.6f) * 4;
                c.push();
                float cx = along + Art::advance(ch) * size / 20;
                c.translate(cx, y + size);
                c.rotate(sin(time * 2.2f + float(i)) * 3);
                c.translate(-cx, -(y + size));
                word(c, ch, along, y - fall * 600 + bob, size, Art::Gold, Art::GoldLight, AlignLeft);
                c.pop();
                if (phase == 1 && t >= 1 && hopsDone[5] == 0 && i == text.length() - 1) { hopsDone[5] = 1; confetti(640, 140, 70); fanfare.play(0.5f); }
            }
            along += Art::advance(ch) * size / 10;
        }
    }

    // ------------------------------------------------------------------ the credits, on a toilet roll

    array<string>@ creditLines()
    {
        array<string> lines = {
            "#ANGRY TURDS", "", "A FLUSHWORKS PRODUCTION", "", "MADE WITH", "*NEXGEN REDUX", "", "", "GAME DESIGN, CODE,",
            "ART AND MUSIC", "*TEAM RESURGENT", "", "", "CHIEF PLUMBER", "*BIG BROWN", "", "HEAD OF WIPES", "*SIR WIPES-A-LOT", "",
            "DIRECTOR OF SMELLS", "*BEAN BOMB", "", "STUNT DOUBLES", "*THE NUGGETS", "", "FLUSH CONSULTANT", "*CAPTAIN CISTERN", "",
            "SPLAT TECHNICIAN", "*SKIDMARK", "", "FLY WRANGLER", "*BUZZ ALDRIN-BOWL", "", "CATERING", "*CORNY", "",
            "SPA MANAGEMENT", "*GRANDPA LOG", "", "VILLAIN", "*LORD FLUSHINGTON", "(NOW DOWN THE PIPES)", "", "",
            "NO SCRUBBIES WERE HARMED", "IN THE MAKING OF THIS GAME.", "WELL, A FEW.", "", "", "PLEASE WASH YOUR HANDS.", "", "", "",
            "#THANKS FOR", "#PLAYING!" };
        // The paper comes down, so what comes off first is lowest: each block is turned over to read top to bottom.
        array<string> shown;
        array<string> block;
        for (uint i = 0; i <= lines.length(); i++)
        {
            if (i == lines.length() || lines[i].length() == 0)
            {
                for (int k = int(block.length()) - 1; k >= 0; k--) shown.insertLast(block[uint(k)]);
                block.resize(0);
                if (i < lines.length()) shown.insertLast("");
            }
            else block.insertLast(lines[i]);
        }
        return shown;
    }

    float lineHeight(const string &in line)
    {
        if (line.length() == 0) return 22;
        if (line[0] == 35) return 66;     // #: big
        if (line[0] == 42) return 40;     // *: a name
        return 30;
    }

    float creditsLength()
    {
        array<string>@ lines = creditLines();
        float h = 0;
        for (uint i = 0; i < lines.length(); i++) h += lineHeight(lines[i]);
        return h;
    }

    void credits(Canvas@ c)
    {
        float t = phaseTime;
        float fade = clamp(t / 0.6f, 0, 1);
        c.rect(0, 0, 1280, 720, Color(0.05f, 0.03f, 0.06f, 0.45f * fade));
        float drop = smooth(clamp(t / 0.5f, 0, 1));
        float rx = 640, ry = -120 + 270 * drop + (t < 0.7f ? sin(clamp((t - 0.5f) / 0.2f, 0, 1) * 3.14159f) * 12 : 0.0f);
        float unrolled = max(0.0f, t - 0.7f) * CreditsSpeed;
        float sheetW = 440;
        float top = ry + 30;
        float rollR = 62 - min(20.0f, unrolled / 160);
        // The paper, coming off the roll and down the screen.
        float bottom = min(760.0f, top + unrolled);
        if (bottom > top)
        {
            c.rect(rx - sheetW * 0.5f + 10, top, sheetW, bottom - top, Color(0, 0, 0, 0.3f));
            c.rect(rx - sheetW * 0.5f - 4, top, sheetW + 8, bottom - top, Art::Ink);
            c.rect(rx - sheetW * 0.5f, top, sheetW, bottom - top, Art::Cream);
            // Quilting, and the perforations, moving with the paper.
            float offset = fraction(unrolled / 90) * 90;
            for (float py = top + offset - 90; py < bottom; py += 90)
            {
                if (py > top)
                    for (int d = 0; d < 16; d++) c.rect(rx - sheetW * 0.5f + 8 + float(d) * 27, py, 14, 3, Color(0.8f, 0.75f, 0.65f));
                for (int k = 0; k < 6; k++)
                {
                    float qy = py + 45;
                    if (qy > top && qy < bottom) c.circle(rx - sheetW * 0.5f + 40 + float(k) * 72, qy, 4, Color(0.92f, 0.86f, 0.75f));
                }
            }
            c.gradient(rx - sheetW * 0.5f, top, sheetW, 40, Color(0.5f, 0.4f, 0.3f, 0.35f), Color(0.5f, 0.4f, 0.3f, 0));
            // The words on it: the first came off first, so is furthest down.
            c.clip(rx - sheetW * 0.5f, top, sheetW, bottom - top);
            array<string>@ lines = creditLines();
            float d = 60;
            for (uint i = 0; i < lines.length(); i++)
            {
                string line = lines[i];
                float h = lineHeight(line);
                float y = top + unrolled - d - h;
                d += h;
                if (y > 760 || y < top - 80 || line.length() == 0) continue;
                if (line[0] == 35)
                    word(c, line.substr(1), rx, y + 6, 48, Art::Poo, Art::PooLight, AlignCenter);
                else if (line[0] == 42)
                    c.text(pixel, line.substr(1), rx, y + 6, Art::Plunger, AlignCenter);
                else
                    c.text(tiny, line, rx, y + 6, Color(0.35f, 0.25f, 0.18f), AlignCenter);
            }
            c.noClip();
        }
        // The roll, on its holder, turning.
        c.roundRect(rx - sheetW * 0.5f - 60, ry - 14, sheetW + 120, 28, 14, Art::Ink);
        c.roundRect(rx - sheetW * 0.5f - 56, ry - 10, sheetW + 112, 20, 10, Color(0.8f, 0.82f, 0.86f));
        c.roundRect(rx - sheetW * 0.5f - 6, ry - rollR - 4, sheetW + 12, rollR * 2 + 8, rollR * 0.4f, Art::Ink);
        c.roundRect(rx - sheetW * 0.5f, ry - rollR, sheetW, rollR * 2, rollR * 0.35f, Art::Cream);
        c.gradient(rx - sheetW * 0.5f, ry - rollR, sheetW, rollR, Color(1, 1, 1, 0.5f), Color(1, 1, 1, 0));
        c.gradient(rx - sheetW * 0.5f, ry, sheetW, rollR, Color(0.6f, 0.5f, 0.4f, 0), Color(0.6f, 0.5f, 0.4f, 0.35f));
        float turn = unrolled / rollR;
        for (int k = 0; k < 5; k++)
        {
            float a = turn + float(k) * 1.2566f;
            float yy = ry - cos(a) * rollR * 0.9f;
            if (sin(a) > 0) c.rect(rx - sheetW * 0.5f + 6, yy - 1, sheetW - 12, 2, Color(0.8f, 0.75f, 0.65f, 0.6f));
        }
        c.ellipse(rx - sheetW * 0.5f, ry, 16, rollR, Art::Ink);
        c.ellipse(rx - sheetW * 0.5f, ry, 12, rollR - 4, Color(0.93f, 0.9f, 0.82f));
        c.ellipse(rx - sheetW * 0.5f, ry, 6, 22, Color(0.6f, 0.45f, 0.28f));
    }

    // ------------------------------------------------------------------ the totals

    void totals(Canvas@ c)
    {
        float t = phaseTime;
        c.rect(0, 0, 1280, 720, Color(0.05f, 0.03f, 0.06f, 0.5f));
        float grow = t < 0.4f ? 1 + sin(t / 0.4f * 3.14159f) * 0.15f : 1.0f;
        float show = clamp(t / 0.3f, 0, 1);
        c.push();
        c.translate(640, 380);
        c.scale(grow * show, grow * show);
        Art::panel(c, -330, -200, 660, 400, Color(0.22f, 0.12f, 0.3f), Color(0.55f, 0.3f, 0.6f));
        word(c, "YOUR FINAL HAUL", 0, -180, 44, Art::Gold, Art::GoldLight, AlignCenter);
        float e = smooth(counted);
        int n = int(float(nuggetsWon) * e + 0.5f), sc = int(float(scoreWon) * e + 0.5f), g = int(float(goldensFound) * e + 0.5f);
        int maxN = Progress::Worlds * Progress::Slots * 3, maxG = Progress::Worlds * Progress::Levels;
        row(c, -90, 0, "NUGGETS", n + " / " + maxN);
        row(c, -20, 2, "GOLDEN TURDS", g + " / " + maxG);
        row(c, 50, -1, "SCORE", commas(sc));
        if (counted >= 1)
        {
            string rank = nuggetsWon >= maxN ? "SUPREME STINKER!" : nuggetsWon >= maxN * 2 / 3 ? "ROYAL FLUSHER!" : nuggetsWon >= maxN / 3 ? "SEASONED STOOL!" : "PLUCKY POOPER!";
            float u = clamp((t - 2.5f) / 0.3f, 0, 1);
            c.push();
            c.translate(0, 132);
            c.scale(u > 0 ? 1 + (1 - u) * 0.6f : 0.0f, u > 0 ? 1 + (1 - u) * 0.6f : 0.0f);
            c.rotate(-4);
            word(c, rank, 0, -20, 40, Color(0.5f, 1, 0.45f), Color(0.85f, 1, 0.8f), AlignCenter);
            c.pop();
        }
        c.pop();
        if (counted >= 1 && t > 2.6f)
        {
            float pulse = 1 + 0.06f * sin(time * 6);
            string say = Input::usingPad ? "PRESS START" : (Input::hasMouse ? "CLICK TO CONTINUE" : "PRESS ENTER");
            float w = Art::lettersWidth(say, 36) + 64;
            c.push();
            c.translate(640, 652);
            c.scale(pulse, pulse);
            c.roundRect(-w * 0.5f - 4, -32, w + 8, 64, 32, Art::Ink);
            c.roundRect(-w * 0.5f, -28, w, 56, 28, Art::Plunger);
            c.roundRect(-w * 0.5f + 10, -24, w - 20, 20, 10, Color(1, 1, 1, 0.22f));
            word(c, say, 0, -18, 36, Art::Cream, Color(1, 1, 1), AlignCenter);
            c.pop();
        }
    }

    // One line of the haul: an icon (0 a nugget, 2 a golden turd, -1 none), a name and a number.
    void row(Canvas@ c, float y, int icon, const string &in name, const string &in value)
    {
        if (icon == 0)
        {
            c.circle(-250, y + 14, 15, Art::Ink);
            c.circle(-250, y + 14, 12, Art::Gold);
            c.circle(-254, y + 10, 4, Art::GoldLight);
        }
        else if (icon == 2)
        {
            c.push();
            c.translate(-250, y + 18);
            Art::gold(c, 15);
            c.pop();
        }
        Art::pixels(c, pixel, name, -220, y + 2, Art::Cream, AlignLeft, 2);
        Art::pixels(c, pixel, value, 280, y + 2, Art::Gold, AlignRight, 2);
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
}
